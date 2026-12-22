import {
  buildSystemPrompt,
  GEMINI_GENERATION_CONFIG,
  type LessonInput,
  type ScenarioInput,
} from "./prompt.ts";

export const MAX_BODY_BYTES = 16 * 1024;
export const MAX_UTTERANCE_CHARS = 300;
export const MAX_HISTORY_ITEMS = 6;
export const MAX_HISTORY_TEXT_CHARS = 300;
export const MAX_VOCAB_ITEMS = 40;
export const MAX_GRAMMAR_ITEMS = 8;
export const MAX_SUMMARY_CHARS = 400;
export const DEFAULT_GEMINI_TIMEOUT_MS = 8000;
export const DEFAULT_GEMINI_MODEL = "gemini-4-hydrogen";

export interface HistoryItemInput {
  role: "learner" | "tutor";
  text: string;
}

export interface TutorChatRequest {
  client_turn_id?: string;
  lesson: LessonInput;
  scenario?: ScenarioInput;
  summary?: string;
  history?: HistoryItemInput[];
  utterance: string;
}

export interface CorrectionItem {
  wrong: string;
  right: string;
  explanation_vi: string;
}

export interface GeminiTutorPayload {
  reply_ja: string;
  reading: string;
  translation_vi: string;
  corrections: CorrectionItem[];
}

export interface TelemetryEvent {
  event: "tutor_chat";
  user_id: string | null;
  status: number;
  input_tokens: number;
  output_tokens: number;
  latency_ms: number;
  error_code: string | null;
  model: string;
  upstream_status?: number;
  upstream_error?: string;
  finish_reason?: string;
}

export interface TutorChatEnv {
  GEMINI_API_KEY?: string;
  GEMINI_MODEL?: string;
  SUPABASE_URL?: string;
  SUPABASE_ANON_KEY?: string;
}

export interface TutorChatDeps {
  env?: TutorChatEnv;
  fetchFn?: typeof fetch;
  verifyJwt?: (token: string) => Promise<string | null>;
  checkQuota?: (userId: string) => Promise<boolean>;
  log?: (entry: TelemetryEvent) => void;
  timeoutMs?: number;
  now?: () => number;
}

const CORS_HEADERS: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...CORS_HEADERS,
      "Content-Type": "application/json",
    },
  });
}

function errorResponse(
  status: number,
  code: string,
  messageVi: string,
): Response {
  return jsonResponse(status, {
    error: {
      code,
      message_vi: messageVi,
    },
  });
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isNonEmptyString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function validateRequestPayload(raw: unknown): TutorChatRequest | null {
  if (!isPlainObject(raw)) return null;

  if (
    typeof raw.utterance !== "string" ||
    raw.utterance.trim().length === 0 ||
    raw.utterance.length > MAX_UTTERANCE_CHARS
  ) {
    return null;
  }

  if (
    raw.client_turn_id !== undefined &&
    typeof raw.client_turn_id !== "string"
  ) {
    return null;
  }

  if (raw.summary !== undefined) {
    if (
      typeof raw.summary !== "string" ||
      raw.summary.length > MAX_SUMMARY_CHARS
    ) {
      return null;
    }
  }

  if (!isPlainObject(raw.lesson)) return null;
  const lesson = raw.lesson;
  if (
    !isNonEmptyString(lesson.id) ||
    !isNonEmptyString(lesson.level) ||
    typeof lesson.title !== "string"
  ) {
    return null;
  }

  if (!Array.isArray(lesson.vocab) || lesson.vocab.length > MAX_VOCAB_ITEMS) {
    return null;
  }
  for (const item of lesson.vocab) {
    if (
      !isPlainObject(item) ||
      typeof item.w !== "string" ||
      typeof item.r !== "string" ||
      typeof item.m !== "string"
    ) {
      return null;
    }
  }

  if (
    !Array.isArray(lesson.grammar) ||
    lesson.grammar.length > MAX_GRAMMAR_ITEMS
  ) {
    return null;
  }
  for (const item of lesson.grammar) {
    if (
      !isPlainObject(item) ||
      typeof item.p !== "string" ||
      typeof item.m !== "string"
    ) {
      return null;
    }
  }

  if (raw.history !== undefined) {
    if (!Array.isArray(raw.history) || raw.history.length > MAX_HISTORY_ITEMS) {
      return null;
    }
    for (const turn of raw.history) {
      if (
        !isPlainObject(turn) ||
        (turn.role !== "learner" && turn.role !== "tutor") ||
        typeof turn.text !== "string" ||
        turn.text.length > MAX_HISTORY_TEXT_CHARS
      ) {
        return null;
      }
    }
  }

  if (raw.scenario !== undefined) {
    if (!isPlainObject(raw.scenario)) return null;
    const sc = raw.scenario;
    if (
      (sc.situation_vi !== undefined && typeof sc.situation_vi !== "string") ||
      (sc.expected_line !== undefined &&
        typeof sc.expected_line !== "string") ||
      (sc.partner_next_line !== undefined &&
        typeof sc.partner_next_line !== "string")
    ) {
      return null;
    }
  }

  return raw as unknown as TutorChatRequest;
}

function validateGeminiPayload(raw: unknown): GeminiTutorPayload | null {
  if (!isPlainObject(raw)) return null;
  if (
    !isNonEmptyString(raw.reply_ja) ||
    typeof raw.reading !== "string" ||
    typeof raw.translation_vi !== "string" ||
    !Array.isArray(raw.corrections)
  ) {
    return null;
  }

  for (const corr of raw.corrections) {
    if (
      !isPlainObject(corr) ||
      typeof corr.wrong !== "string" ||
      typeof corr.right !== "string" ||
      typeof corr.explanation_vi !== "string"
    ) {
      return null;
    }
  }

  return {
    reply_ja: raw.reply_ja,
    reading: raw.reading,
    translation_vi: raw.translation_vi,
    corrections: raw.corrections as CorrectionItem[],
  };
}

async function defaultVerifyJwt(
  token: string,
  env: TutorChatEnv,
  fetchFn: typeof fetch,
): Promise<string | null> {
  if (!env.SUPABASE_URL || !env.SUPABASE_ANON_KEY) {
    return null;
  }
  const url = `${env.SUPABASE_URL.replace(/\/+$/, "")}/auth/v1/user`;
  try {
    const res = await fetchFn(url, {
      method: "GET",
      headers: {
        apikey: env.SUPABASE_ANON_KEY,
        Authorization: `Bearer ${token}`,
      },
    });
    if (!res.ok) return null;
    const data = await res.json();
    if (isPlainObject(data) && isNonEmptyString(data.id)) {
      return data.id;
    }
    return null;
  } catch {
    return null;
  }
}

async function defaultCheckQuota(_userId: string): Promise<boolean> {
  return true;
}

interface GeminiAttemptResult {
  ok: true;
  payload: GeminiTutorPayload;
  inputTokens: number;
  outputTokens: number;
}

interface GeminiAttemptError {
  ok: false;
  retryable: boolean;
  status: number;
  code: string;
  messageVi: string;
  upstreamStatus?: number;
  upstreamError?: string;
  finishReason?: string;
}

async function callGeminiOnce(
  params: {
    apiKey: string;
    model: string;
    systemPrompt: string;
    request: TutorChatRequest;
    fetchFn: typeof fetch;
    timeoutMs: number;
  },
): Promise<GeminiAttemptResult | GeminiAttemptError> {
  const endpoint =
    `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(params.model)}:generateContent`;

  const contents = [
    ...(params.request.history ?? []).map((turn) => ({
      role: turn.role === "learner" ? "user" : "model",
      parts: [{ text: turn.text }],
    })),
    {
      role: "user",
      parts: [{ text: params.request.utterance }],
    },
  ];

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), params.timeoutMs);

  let res: Response;
  try {
    res = await params.fetchFn(endpoint, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        "x-goog-api-key": params.apiKey,
      },
      body: JSON.stringify({
        systemInstruction: {
          parts: [{ text: params.systemPrompt }],
        },
        contents,
        generationConfig: GEMINI_GENERATION_CONFIG,
      }),
      signal: controller.signal,
    });
  } catch (err) {
    clearTimeout(timer);
    if (err instanceof Error && err.name === "AbortError") {
      return {
        ok: false,
        retryable: false,
        status: 504,
        code: "upstream_timeout",
        messageVi: "AI phản hồi quá lâu. Vui lòng thử lại.",
      };
    }
    return {
      ok: false,
      retryable: false,
      status: 502,
      code: "upstream_invalid",
      messageVi: "Không thể kết nối AI. Vui lòng thử lại.",
    };
  } finally {
    clearTimeout(timer);
  }

  if (res.status === 429) {
    return {
      ok: false,
      retryable: false,
      status: 429,
      code: "upstream_rate_limited",
      messageVi: "Hệ thống AI đang bận. Vui lòng thử lại sau.",
    };
  }

  if (!res.ok) {
    let upstreamError: string | undefined;
    try {
      const errText = await res.text();
      upstreamError = errText.slice(0, 200);
    } catch {
      upstreamError = undefined;
    }
    return {
      ok: false,
      retryable: false,
      status: 502,
      code: "upstream_invalid",
      messageVi: "AI gặp sự cố khi xử lý. Vui lòng thử lại.",
      upstreamStatus: res.status,
      upstreamError,
    };
  }

  let bodyJson: unknown;
  try {
    bodyJson = await res.json();
  } catch {
    return {
      ok: false,
      retryable: true,
      status: 502,
      code: "upstream_invalid",
      messageVi: "AI trả về dữ liệu không hợp lệ. Vui lòng thử lại.",
      upstreamStatus: res.status,
    };
  }

  if (!isPlainObject(bodyJson) || !Array.isArray(bodyJson.candidates)) {
    return {
      ok: false,
      retryable: true,
      status: 502,
      code: "upstream_invalid",
      messageVi: "AI trả về dữ liệu không hợp lệ. Vui lòng thử lại.",
      upstreamStatus: res.status,
    };
  }

  const candidate = bodyJson.candidates[0];
  const finishReason = isPlainObject(candidate) &&
      typeof candidate.finishReason === "string"
    ? candidate.finishReason
    : undefined;
  const parts = isPlainObject(candidate) &&
      isPlainObject(candidate.content) &&
      Array.isArray(candidate.content.parts)
    ? candidate.content.parts
    : null;

  const rawText = parts
    ?.filter((p): p is { text: string; thought?: boolean } =>
      isPlainObject(p) && p.thought !== true && typeof p.text === "string"
    )
    .map((p) => p.text)
    .join("");

  if (!rawText) {
    return {
      ok: false,
      retryable: true,
      status: 502,
      code: "upstream_invalid",
      messageVi: "AI trả về dữ liệu không hợp lệ. Vui lòng thử lại.",
      upstreamStatus: res.status,
      finishReason,
    };
  }

  let parsedPayload: unknown;
  try {
    parsedPayload = JSON.parse(rawText);
  } catch {
    return {
      ok: false,
      retryable: true,
      status: 502,
      code: "upstream_invalid",
      messageVi: "AI trả về dữ liệu không hợp lệ. Vui lòng thử lại.",
      upstreamStatus: res.status,
      finishReason,
    };
  }

  const validated = validateGeminiPayload(parsedPayload);
  if (!validated) {
    return {
      ok: false,
      retryable: true,
      status: 502,
      code: "upstream_invalid",
      messageVi: "AI trả về dữ liệu không đúng cấu trúc. Vui lòng thử lại.",
      upstreamStatus: res.status,
      finishReason,
    };
  }

  const usage = isPlainObject(bodyJson.usageMetadata)
    ? bodyJson.usageMetadata
    : {};
  const inputTokens = typeof usage.promptTokenCount === "number"
    ? usage.promptTokenCount
    : 0;
  const outputTokens = typeof usage.candidatesTokenCount === "number"
    ? usage.candidatesTokenCount
    : 0;

  return {
    ok: true,
    payload: validated,
    inputTokens,
    outputTokens,
  };
}

export async function handleTutorChat(
  req: Request,
  deps: TutorChatDeps = {},
): Promise<Response> {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }

  const now = deps.now ?? (() => Date.now());
  const startMs = now();
  const env = deps.env ?? {};
  const fetchFn = deps.fetchFn ?? fetch;
  const log = deps.log ?? ((entry: TelemetryEvent) => console.log(JSON.stringify(entry)));
  const model = isNonEmptyString(env.GEMINI_MODEL)
    ? env.GEMINI_MODEL.trim()
    : DEFAULT_GEMINI_MODEL;

  let userId: string | null = null;
  const emitLog = (
    status: number,
    errorCode: string | null,
    inputTokens = 0,
    outputTokens = 0,
    extra?: { upstreamStatus?: number; upstreamError?: string; finishReason?: string },
  ) => {
    log({
      event: "tutor_chat",
      user_id: userId,
      status,
      input_tokens: inputTokens,
      output_tokens: outputTokens,
      latency_ms: Math.max(0, now() - startMs),
      error_code: errorCode,
      model,
      ...(extra?.upstreamStatus !== undefined
        ? { upstream_status: extra.upstreamStatus }
        : {}),
      ...(extra?.upstreamError !== undefined
        ? { upstream_error: extra.upstreamError }
        : {}),
      ...(extra?.finishReason !== undefined
        ? { finish_reason: extra.finishReason }
        : {}),
    });
  };

  if (req.method !== "POST") {
    emitLog(405, "method_not_allowed");
    return errorResponse(405, "method_not_allowed", "Phương thức không được hỗ trợ.");
  }

  // 1. Verify JWT (REQ-02, REQ-02a)
  const authHeader = req.headers.get("authorization") ?? req.headers.get("Authorization");
  const match = authHeader?.match(/^Bearer\s+(.+)$/i);
  const jwt = match?.[1]?.trim();
  if (!jwt) {
    emitLog(401, "unauthorized");
    return errorResponse(
      401,
      "unauthorized",
      "Thiếu thông tin đăng nhập. Vui lòng đăng nhập lại.",
    );
  }

  const verifyJwt = deps.verifyJwt ??
    ((token: string) => defaultVerifyJwt(token, env, fetchFn));
  userId = await verifyJwt(jwt);
  if (!userId) {
    emitLog(401, "unauthorized");
    return errorResponse(
      401,
      "unauthorized",
      "Phiên đăng nhập không hợp lệ hoặc đã hết hạn.",
    );
  }

  // 2. Check quota seam (REQ-02)
  const checkQuota = deps.checkQuota ?? defaultCheckQuota;
  const quotaOk = await checkQuota(userId);
  if (!quotaOk) {
    emitLog(429, "quota_exceeded");
    return errorResponse(
      429,
      "quota_exceeded",
      "Bạn đã hết lượt sử dụng. Vui lòng thử lại sau.",
    );
  }

  // 3. Check body size <= 16 KB (REQ-02b)
  const contentLengthHeader = req.headers.get("content-length");
  if (contentLengthHeader) {
    const declaredLen = Number(contentLengthHeader);
    if (Number.isFinite(declaredLen) && declaredLen > MAX_BODY_BYTES) {
      emitLog(400, "invalid_request");
      return errorResponse(
        400,
        "invalid_request",
        "Yêu cầu vượt quá kích thước cho phép (16 KB).",
      );
    }
  }

  let rawBodyText: string;
  try {
    rawBodyText = await req.text();
  } catch {
    emitLog(400, "invalid_request");
    return errorResponse(400, "invalid_request", "Không thể đọc nội dung yêu cầu.");
  }

  if (new TextEncoder().encode(rawBodyText).length > MAX_BODY_BYTES) {
    emitLog(400, "invalid_request");
    return errorResponse(
      400,
      "invalid_request",
      "Yêu cầu vượt quá kích thước cho phép (16 KB).",
    );
  }

  let rawJson: unknown;
  try {
    rawJson = JSON.parse(rawBodyText);
  } catch {
    emitLog(400, "invalid_request");
    return errorResponse(400, "invalid_request", "Dữ liệu JSON không hợp lệ.");
  }

  const parsedRequest = validateRequestPayload(rawJson);
  if (!parsedRequest) {
    emitLog(400, "invalid_request");
    return errorResponse(
      400,
      "invalid_request",
      "Dữ liệu gửi lên không đúng định dạng hoặc vượt quá giới hạn.",
    );
  }

  // 4. Verify GEMINI_API_KEY is configured (INV-1)
  if (!isNonEmptyString(env.GEMINI_API_KEY)) {
    emitLog(502, "upstream_invalid");
    return errorResponse(
      502,
      "upstream_invalid",
      "Dịch vụ AI chưa được cấu hình.",
    );
  }

  // 5. Call Gemini generateContent with 1 retry on invalid JSON/schema (REQ-03, REQ-03a)
  const systemPrompt = buildSystemPrompt(
    parsedRequest.lesson,
    parsedRequest.scenario,
    parsedRequest.summary,
  );
  const timeoutMs = deps.timeoutMs ?? DEFAULT_GEMINI_TIMEOUT_MS;

  let result = await callGeminiOnce({
    apiKey: env.GEMINI_API_KEY,
    model,
    systemPrompt,
    request: parsedRequest,
    fetchFn,
    timeoutMs,
  });

  if (!result.ok && result.retryable) {
    result = await callGeminiOnce({
      apiKey: env.GEMINI_API_KEY,
      model,
      systemPrompt,
      request: parsedRequest,
      fetchFn,
      timeoutMs,
    });
  }

  if (!result.ok) {
    emitLog(result.status, result.code, 0, 0, {
      upstreamStatus: result.upstreamStatus,
      upstreamError: result.upstreamError,
      finishReason: result.finishReason,
    });
    return errorResponse(result.status, result.code, result.messageVi);
  }

  emitLog(200, null, result.inputTokens, result.outputTokens);
  return jsonResponse(200, {
    ...result.payload,
    usage: {
      input_tokens: result.inputTokens,
      output_tokens: result.outputTokens,
    },
    model,
  });
}
