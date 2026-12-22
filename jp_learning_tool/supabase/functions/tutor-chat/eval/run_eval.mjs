import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const GOLDEN_PATH = path.join(__dirname, "golden_n5.json");
const MAX_INPUT_TOKENS = 2500;
const MAX_OUTPUT_TOKENS = 400;
const MIN_PASS_RATE = 0.9;
const DELAY_MS = Number(process.env.EVAL_DELAY_MS ?? "1500");

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function resolveAuth() {
  const supabaseUrl = process.env.SUPABASE_URL?.replace(/\/+$/, "");
  const tutorChatUrl = process.env.TUTOR_CHAT_URL ||
    (supabaseUrl ? `${supabaseUrl}/functions/v1/tutor-chat` : "");

  if (!tutorChatUrl) {
    throw new Error(
      "Missing TUTOR_CHAT_URL or SUPABASE_URL environment variable.",
    );
  }

  let jwt = process.env.SUPABASE_JWT;
  if (!jwt) {
    const anonKey = process.env.SUPABASE_ANON_KEY;
    const email = process.env.SUPABASE_TEST_EMAIL;
    const password = process.env.SUPABASE_TEST_PASSWORD;
    if (!supabaseUrl || !anonKey || !email || !password) {
      throw new Error(
        "Provide SUPABASE_JWT, or (SUPABASE_URL + SUPABASE_ANON_KEY + SUPABASE_TEST_EMAIL + SUPABASE_TEST_PASSWORD).",
      );
    }
    const authRes = await fetch(
      `${supabaseUrl}/auth/v1/token?grant_type=password`,
      {
        method: "POST",
        headers: {
          apikey: anonKey,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({ email, password }),
      },
    );
    if (!authRes.ok) {
      throw new Error(`Supabase Auth sign-in failed: HTTP ${authRes.status}`);
    }
    const authJson = await authRes.json();
    jwt = authJson.access_token;
    if (!jwt) {
      throw new Error("Supabase Auth response missing access_token.");
    }
  }

  return { tutorChatUrl, jwt };
}

async function main() {
  const { tutorChatUrl, jwt } = await resolveAuth();
  const golden = JSON.parse(fs.readFileSync(GOLDEN_PATH, "utf8"));
  const cases = golden.cases;

  let passed = 0;
  let tokenViolations = 0;
  let maxInputTokens = 0;
  let maxOutputTokens = 0;
  const failures = [];

  for (let i = 0; i < cases.length; i += 1) {
    const item = cases[i];
    if (i > 0 && DELAY_MS > 0) {
      await sleep(DELAY_MS);
    }
    const lesson = golden.lessons[item.lesson_id];
    const body = {
      client_turn_id: `eval-${item.id}`,
      lesson,
      utterance: item.utterance,
    };

    let res = await fetch(tutorChatUrl, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${jwt}`,
      },
      body: JSON.stringify(body),
    });

    if (res.status === 429) {
      await sleep(5000);
      res = await fetch(tutorChatUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${jwt}`,
        },
        body: JSON.stringify(body),
      });
    }

    if (res.status !== 200) {
      const errText = await res.text();
      failures.push({
        id: item.id,
        reason: `HTTP ${res.status}: ${errText}`,
      });
      console.log(`[FAIL] ${item.id} -> HTTP ${res.status}`);
      continue;
    }

    const data = await res.json();
    const inTok = data.usage?.input_tokens ?? 0;
    const outTok = data.usage?.output_tokens ?? 0;
    maxInputTokens = Math.max(maxInputTokens, inTok);
    maxOutputTokens = Math.max(maxOutputTokens, outTok);

    const tokenOk = inTok <= MAX_INPUT_TOKENS && outTok <= MAX_OUTPUT_TOKENS;
    if (!tokenOk) {
      tokenViolations += 1;
    }

    const hasCorrection = Array.isArray(data.corrections) &&
      data.corrections.length > 0;
    const accuracyOk = item.expected_has_error ? hasCorrection : !hasCorrection;

    if (accuracyOk && tokenOk) {
      passed += 1;
      console.log(
        `[PASS] ${item.id} (in=${inTok}, out=${outTok}, corrections=${data.corrections.length})`,
      );
    } else {
      const reasonParts = [];
      if (!accuracyOk) {
        reasonParts.push(
          `expected_has_error=${item.expected_has_error}, got corrections=${JSON.stringify(data.corrections)}`,
        );
      }
      if (!tokenOk) {
        reasonParts.push(
          `OKR-5 token limit exceeded (in=${inTok}/${MAX_INPUT_TOKENS}, out=${outTok}/${MAX_OUTPUT_TOKENS})`,
        );
      }
      failures.push({ id: item.id, reason: reasonParts.join("; ") });
      console.log(`[FAIL] ${item.id} -> ${reasonParts.join("; ")}`);
    }
  }

  const rate = cases.length > 0 ? passed / cases.length : 0;
  console.log("\n=== Golden Eval Summary ===");
  console.log(
    `Passed: ${passed}/${cases.length} (${(rate * 100).toFixed(1)}%) | Required: >= ${(MIN_PASS_RATE * 100).toFixed(0)}%`,
  );
  console.log(
    `Max tokens: input=${maxInputTokens}/${MAX_INPUT_TOKENS}, output=${maxOutputTokens}/${MAX_OUTPUT_TOKENS} | Token violations: ${tokenViolations}`,
  );

  if (failures.length > 0) {
    console.log("\nFailed cases:");
    for (const f of failures) {
      console.log(`- ${f.id}: ${f.reason}`);
    }
  }

  if (rate < MIN_PASS_RATE || tokenViolations > 0) {
    process.exitCode = 1;
  }
}

main().catch((err) => {
  console.error(err);
  process.exitCode = 1;
});
