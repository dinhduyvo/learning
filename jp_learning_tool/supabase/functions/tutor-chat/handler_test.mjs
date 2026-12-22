import test from "node:test";
import assert from "node:assert/strict";
import { handleTutorChat } from "./handler.ts";

function makeValidBody(overrides = {}) {
  return {
    client_turn_id: "turn-1",
    lesson: {
      id: "n5_01",
      level: "N5",
      title: "Bài 1: Tự giới thiệu",
      vocab: [
        { w: "私", r: "わたし", m: "Tôi" },
        { w: "学生", r: "がくせい", m: "Học sinh" },
      ],
      grammar: [
        { p: "N1はN2です", m: "N1 là N2" },
      ],
    },
    scenario: {
      situation_vi: "Gặp bạn mới ở lớp tiếng Nhật",
      expected_line: "わたしは がくせいです。",
      partner_next_line: "そうですか。よろしくおねがいします。",
    },
    summary: "đã qua dòng 1",
    history: [
      { role: "tutor", text: "はじめまして。おなまえは？" },
      { role: "learner", text: "わたしは ミンです。" },
    ],
    utterance: "わたしが がくせいです",
    ...overrides,
  };
}

function makeRequest(body, headers = {}) {
  const raw = typeof body === "string" ? body : JSON.stringify(body);
  return new Request("https://example.supabase.co/functions/v1/tutor-chat", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: "Bearer valid-jwt-token",
      ...headers,
    },
    body: raw,
  });
}

function makeGeminiSuccessResponse(payload, inputTokens = 1180, outputTokens = 140) {
  return new Response(
    JSON.stringify({
      candidates: [
        {
          content: {
            parts: [{ text: JSON.stringify(payload) }],
          },
        },
      ],
      usageMetadata: {
        promptTokenCount: inputTokens,
        candidatesTokenCount: outputTokens,
      },
    }),
    { status: 200, headers: { "Content-Type": "application/json" } },
  );
}

const BASE_ENV = {
  GEMINI_API_KEY: "secret-gemini-key-do-not-leak",
  GEMINI_MODEL: "gemini-4-hydrogen",
  SUPABASE_URL: "https://proj.supabase.co",
  SUPABASE_ANON_KEY: "anon-key",
};

test("REQ-02a: missing Authorization header returns 401 without calling Gemini", async () => {
  let geminiCalled = false;
  const req = new Request("https://example.supabase.co/functions/v1/tutor-chat", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(makeValidBody()),
  });

  const res = await handleTutorChat(req, {
    env: BASE_ENV,
    fetchFn: async () => {
      geminiCalled = true;
      throw new Error("should not call fetch");
    },
    log: () => {},
  });

  assert.equal(res.status, 401);
  const data = await res.json();
  assert.equal(data.error.code, "unauthorized");
  assert.equal(geminiCalled, false);
});

test("REQ-02a: invalid JWT via Supabase auth/v1/user returns 401 without calling Gemini", async () => {
  const calls = [];
  const res = await handleTutorChat(makeRequest(makeValidBody(), { Authorization: "Bearer bad-jwt" }), {
    env: BASE_ENV,
    fetchFn: async (url) => {
      calls.push(String(url));
      return new Response(JSON.stringify({ message: "invalid" }), { status: 401 });
    },
    log: () => {},
  });

  assert.equal(res.status, 401);
  const data = await res.json();
  assert.equal(data.error.code, "unauthorized");
  assert.equal(calls.length, 1);
  assert.match(calls[0], /\/auth\/v1\/user$/);
});

test("REQ-02: checkQuota returning false returns 429 quota_exceeded without calling Gemini", async () => {
  let quotaCheckedUser = null;
  let geminiCalled = false;

  const res = await handleTutorChat(makeRequest(makeValidBody()), {
    env: BASE_ENV,
    verifyJwt: async () => "user-123",
    checkQuota: async (userId) => {
      quotaCheckedUser = userId;
      return false;
    },
    fetchFn: async () => {
      geminiCalled = true;
      throw new Error("should not call Gemini");
    },
    log: () => {},
  });

  assert.equal(quotaCheckedUser, "user-123");
  assert.equal(res.status, 429);
  const data = await res.json();
  assert.equal(data.error.code, "quota_exceeded");
  assert.equal(geminiCalled, false);
});

test("REQ-02b: rejects body > 16 KB and all schema/limit violations with 400", async () => {
  const bigUtterance = "あ".repeat(100);
  const oversizedBody = makeValidBody({
    summary: "x".repeat(300),
    lesson: {
      id: "n5_01",
      level: "N5",
      title: "T".repeat(17000),
      vocab: [],
      grammar: [],
    },
    utterance: bigUtterance,
  });

  const invalidCases = [
    ["body > 16 KB", oversizedBody],
    ["utterance > 300", makeValidBody({ utterance: "あ".repeat(301) })],
    ["utterance empty", makeValidBody({ utterance: "   " })],
    [
      "history > 6",
      makeValidBody({
        history: Array.from({ length: 7 }, (_, i) => ({
          role: i % 2 === 0 ? "learner" : "tutor",
          text: "はい",
        })),
      }),
    ],
    [
      "history item > 300",
      makeValidBody({
        history: [{ role: "learner", text: "あ".repeat(301) }],
      }),
    ],
    [
      "vocab > 40",
      makeValidBody({
        lesson: {
          ...makeValidBody().lesson,
          vocab: Array.from({ length: 41 }, (_, i) => ({
            w: `w${i}`,
            r: `r${i}`,
            m: `m${i}`,
          })),
        },
      }),
    ],
    [
      "grammar > 8",
      makeValidBody({
        lesson: {
          ...makeValidBody().lesson,
          grammar: Array.from({ length: 9 }, (_, i) => ({
            p: `p${i}`,
            m: `m${i}`,
          })),
        },
      }),
    ],
    ["summary > 400", makeValidBody({ summary: "s".repeat(401) })],
    ["invalid JSON", "{not-json"],
  ];

  for (const [label, body] of invalidCases) {
    let geminiCalled = false;
    const res = await handleTutorChat(makeRequest(body), {
      env: BASE_ENV,
      verifyJwt: async () => "user-123",
      fetchFn: async () => {
        geminiCalled = true;
        throw new Error("should not call Gemini");
      },
      log: () => {},
    });
    assert.equal(res.status, 400, `Expected 400 for ${label}`);
    const data = await res.json();
    assert.equal(data.error.code, "invalid_request", `Expected invalid_request for ${label}`);
    assert.equal(geminiCalled, false, `Gemini must not be called for ${label}`);
  }
});

test("REQ-03 & REQ-04: valid request calls Gemini with schema/maxOutputTokens and logs telemetry without utterance", async () => {
  let capturedUrl = "";
  let capturedInit = null;
  const logs = [];

  const geminiPayload = {
    reply_ja: "そうですか。がくせいですね。どこの がっこうですか。",
    reading: "そうですか。がくせいですね。どこの がっこうですか。",
    translation_vi: "Vậy à. Bạn là học sinh nhỉ. Bạn học trường nào vậy?",
    corrections: [
      {
        wrong: "わたしが がくせいです",
        right: "わたしは がくせいです",
        explanation_vi: "Giới thiệu bản thân dùng trợ từ は, không dùng が.",
      },
    ],
  };

  const res = await handleTutorChat(makeRequest(makeValidBody()), {
    env: BASE_ENV,
    verifyJwt: async () => "user-abc",
    fetchFn: async (url, init) => {
      capturedUrl = String(url);
      capturedInit = init;
      return makeGeminiSuccessResponse(geminiPayload, 1180, 140);
    },
    log: (entry) => logs.push(entry),
  });

  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(data.reply_ja, geminiPayload.reply_ja);
  assert.equal(data.reading, geminiPayload.reading);
  assert.equal(data.translation_vi, geminiPayload.translation_vi);
  assert.equal(data.corrections.length, 1);
  assert.deepEqual(data.usage, { input_tokens: 1180, output_tokens: 140 });
  assert.equal(data.model, "gemini-4-hydrogen");

  assert.match(capturedUrl, /models\/gemini-4-hydrogen:generateContent$/);
  assert.equal(capturedInit.headers["x-goog-api-key"], BASE_ENV.GEMINI_API_KEY);
  const sentBody = JSON.parse(capturedInit.body);
  assert.equal(sentBody.generationConfig.responseMimeType, "application/json");
  assert.equal(sentBody.generationConfig.maxOutputTokens, 1024);
  assert.equal(sentBody.generationConfig.temperature, 0.6);
  assert.ok(sentBody.generationConfig.responseSchema);
  assert.match(sentBody.systemInstruction.parts[0].text, /N5/);
  assert.equal(sentBody.contents.length, 3);

  assert.equal(logs.length, 1);
  const logStr = JSON.stringify(logs[0]);
  assert.equal(logs[0].user_id, "user-abc");
  assert.equal(logs[0].input_tokens, 1180);
  assert.equal(logs[0].output_tokens, 140);
  assert.equal(logs[0].error_code, null);
  assert.equal(logStr.includes("わたしが がくせいです"), false);
  assert.equal(logStr.includes(BASE_ENV.GEMINI_API_KEY), false);
});

test("REQ-03a: retries once when Gemini returns broken JSON then succeeds", async () => {
  let attempts = 0;
  const validPayload = {
    reply_ja: "いいですね。なんじに おきますか。",
    reading: "いいですね。なんじに おきますか。",
    translation_vi: "Hay quá. Bạn dậy lúc mấy giờ?",
    corrections: [],
  };

  const res = await handleTutorChat(makeRequest(makeValidBody()), {
    env: BASE_ENV,
    verifyJwt: async () => "user-abc",
    fetchFn: async () => {
      attempts += 1;
      if (attempts === 1) {
        return new Response(
          JSON.stringify({
            candidates: [{ content: { parts: [{ text: "{broken json" }] } }],
          }),
          { status: 200, headers: { "Content-Type": "application/json" } },
        );
      }
      return makeGeminiSuccessResponse(validPayload, 1000, 90);
    },
    log: () => {},
  });

  assert.equal(attempts, 2);
  assert.equal(res.status, 200);
  const data = await res.json();
  assert.equal(data.reply_ja, validPayload.reply_ja);
});

test("REQ-03a: returns 502 upstream_invalid when Gemini returns invalid schema twice", async () => {
  let attempts = 0;
  const res = await handleTutorChat(makeRequest(makeValidBody()), {
    env: BASE_ENV,
    verifyJwt: async () => "user-abc",
    fetchFn: async () => {
      attempts += 1;
      return makeGeminiSuccessResponse({ reply_ja: "ok" }); // missing required fields
    },
    log: () => {},
  });

  assert.equal(attempts, 2);
  assert.equal(res.status, 502);
  const data = await res.json();
  assert.equal(data.error.code, "upstream_invalid");
});

test("REQ-03a: returns 504 upstream_timeout when Gemini exceeds timeout", async () => {
  const res = await handleTutorChat(makeRequest(makeValidBody()), {
    env: BASE_ENV,
    verifyJwt: async () => "user-abc",
    timeoutMs: 25,
    fetchFn: async (_url, init) => {
      return await new Promise((_resolve, reject) => {
        init.signal.addEventListener("abort", () => {
          const err = new Error("Aborted");
          err.name = "AbortError";
          reject(err);
        });
      });
    },
    log: () => {},
  });

  assert.equal(res.status, 504);
  const data = await res.json();
  assert.equal(data.error.code, "upstream_timeout");
});

test("REQ-03a: returns 429 upstream_rate_limited when Gemini returns HTTP 429", async () => {
  const res = await handleTutorChat(makeRequest(makeValidBody()), {
    env: BASE_ENV,
    verifyJwt: async () => "user-abc",
    fetchFn: async () => new Response("rate limited", { status: 429 }),
    log: () => {},
  });

  assert.equal(res.status, 429);
  const data = await res.json();
  assert.equal(data.error.code, "upstream_rate_limited");
});
