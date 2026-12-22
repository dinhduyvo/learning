---
title: 'Edge Function tutor-chat và bộ golden eval Gemini'
type: feature
ticket: '2'
created: '2026-12-22'
status: built
baseline_revision: '617fb43d90ab77f0beadd82c8e6b81400bd67aed'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - _bmad-output/brief-ai-lesson-tutor/brief-ai-lesson-tutor.md
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-02, REQ-02a, REQ-02b, REQ-03, REQ-03a, REQ-04, INV-1, INV-2, INV-4, OKR-5

**Problem:** Ứng dụng chưa có backend trung gian bảo mật để gọi Gemini (`gemini-4-hydrogen`), nên không thể giữ `GEMINI_API_KEY` ngoài app (`INV-1`), kiểm soát kích thước payload chỉ chữ (`INV-2`), ép đầu ra JSON có cấu trúc (`INV-4`) hay đo chất lượng sửa lỗi qua bộ golden eval (`OKR-5`).

**Approach:** Triển khai Supabase Edge Function `tutor-chat` (stateless, xác thực JWT, kiểm giới hạn payload, chừa sẵn `checkQuota(userId)` no-op, gọi Gemini `generateContent` với `responseSchema` và `maxOutputTokens: 1024` [renegotiated with owner 2026-12-22 to avoid MAX_TOKENS with internal thinking; `OKR-5` `output_tokens ≤ 400` unchanged], retry tối đa 1 lần khi JSON lỗi, log telemetry không chứa nội dung câu) cùng bộ unit test và script golden eval 20 câu N5.

## Boundaries & Constraints

**Always:**
- **INV-1 — Key chỉ ở server:** `GEMINI_API_KEY` và `GEMINI_MODEL` (`gemini-4-hydrogen`) chỉ đọc từ biến môi trường / Supabase secrets, không xuất hiện trong repo hay app Flutter.
- **INV-2 — Chỉ gửi chữ:** `tutor-chat` chỉ chấp nhận JSON chữ theo schema hợp đồng, không nhận audio.
- **INV-4 — Đầu ra AI có cấu trúc:** Chỉ trả HTTP `200` khi đầu ra Gemini khớp `{reply_ja, reading, translation_vi, corrections[]}`; sai sau 1 lần retry phải trả `502 (upstream_invalid)`.
- **Không log nội dung câu:** Telemetry server chỉ ghi `user_id`, `input_tokens`, `output_tokens`, độ trễ Gemini và mã lỗi.

**Never:**
- Không lưu trạng thái hội thoại lên Supabase Postgres (`INV-5`).
- Không sửa các migration đồng bộ hiện có trong `jp_learning_tool/supabase/migrations/`.
- Không triển khai phía Flutter (`SupabaseTutorGateway`, `TutorRouter`, `TutorScreen` thuộc `S3`–`S5`).
- Không tự ý chạy `git commit` hoặc `git push`.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-02 | Yêu cầu hợp lệ kèm JWT | `POST` có `Authorization: Bearer <JWT>` hợp lệ, payload đúng giới hạn | Lấy `userId` từ JWT, gọi `checkQuota(userId)` (trả `true`), xử lý tiếp | Nếu `checkQuota` trả `false`, trả `429 (quota_exceeded)` |
| REQ-02a | Thiếu hoặc sai JWT | Thiếu header `Authorization` hoặc JWT không hợp lệ / hết hạn | Từ chối xử lý, không gọi Gemini | Trả `401` với `{error: {code: "unauthorized", message_vi}}` |
| REQ-02b | Vượt giới hạn hoặc sai schema | Body > 16 KB, `utterance` > 300, `history` > 6 (hoặc lượt > 300), `vocab` > 40, `grammar` > 8, `summary` > 400 | Từ chối ngay, không gọi Gemini | Trả `400` với `{error: {code: "invalid_request", message_vi}}` |
| REQ-03 | Gọi Gemini thành công | Payload N5 hợp lệ + mock/live Gemini trả JSON hợp lệ | Trả `200` gồm `reply_ja`, `reading`, `translation_vi`, `corrections[]`, `usage`, `model` | Không lỗi |
| REQ-03a | Lỗi upstream Gemini | Gemini trả JSON vỡ 1 lần rồi đúng; hoặc vỡ 2 lần; hoặc timeout > 8 s; hoặc HTTP 429 | Retry đúng 1 lần nếu JSON vỡ; lần 2 vẫn vỡ trả `502` | `502 (upstream_invalid)`, `504 (upstream_timeout)`, `429 (upstream_rate_limited)` |
| REQ-04 | Telemetry & Golden eval 20 câu N5 | 10 câu sai chủ đích + 10 câu đúng chạy qua `eval/` | ≥ 90 % câu sai có `corrections` khác rỗng & câu đúng có `corrections` rỗng; `input_tokens ≤ 2500`, `output_tokens ≤ 400` | Báo chi tiết câu fail; log không chứa `utterance` |

</frozen-after-approval>

## Code Map

- `jp_learning_tool/supabase/migrations/` -- Chỉ chứa 2 migration sync hiện có; giữ nguyên không sửa.
- `jp_learning_tool/supabase/functions/tutor-chat/` -- Thư mục mới cho Edge Function (`index.ts`, `handler.ts`, `prompt.ts`, `handler_test.ts`) và bộ golden eval (`eval/golden_n5.json`, `eval/run_eval.mjs`).

## Tasks & Acceptance

**Execution:**
- [x] `jp_learning_tool/supabase/functions/tutor-chat/prompt.ts` -- Xây dựng `buildSystemPrompt(lesson, scenario, summary)` và hằng số `GEMINI_RESPONSE_SCHEMA` (`responseMimeType: "application/json"`, `maxOutputTokens: 1024`, `temperature: 0.6`, `thinkingBudget: 0`) -- tách biệt logic prompt/schema để dễ test và bảo trì.
- [x] `jp_learning_tool/supabase/functions/tutor-chat/handler.ts` -- Cài đặt `handleTutorChat(req, deps)` gồm: kiểm kích thước body ≤ 16 KB, xác thực JWT qua Supabase Auth (`userId`), `checkQuota(userId)` no-op seam, validate giới hạn payload (`utterance`, `history`, `vocab`, `grammar`, `summary`), gọi Gemini REST `generateContent` timeout 8 s với retry 1 lần khi JSON sai schema, ánh xạ lỗi `400/401/429/502/504`, và log telemetry không chứa `utterance` -- cho phép inject mock `fetch`/`verifyJwt` trong unit test.
- [x] `jp_learning_tool/supabase/functions/tutor-chat/index.ts` -- Entrypoint `Deno.serve` đọc `GEMINI_API_KEY`, `GEMINI_MODEL` (mặc định `gemini-4-hydrogen`), `SUPABASE_URL`, `SUPABASE_ANON_KEY` từ `Deno.env` và gọi `handleTutorChat`.
- [x] `jp_learning_tool/supabase/functions/tutor-chat/handler_test.mjs` -- Bộ unit test chạy trên Node.js (`node --test`) kiểm chứng đầy đủ các kịch bản `REQ-02`, `REQ-02a`, `REQ-02b`, `REQ-03`, `REQ-03a` và telemetry không lộ `utterance` (dùng mock `fetch` và mock JWT verifier).
- [x] `jp_learning_tool/supabase/functions/tutor-chat/eval/` -- Tạo `golden_n5.json` (20 câu N5: 10 sai, 10 đúng) và `run_eval.mjs` gọi endpoint `tutor-chat` đã deploy kèm JWT thật, kiểm tra tỷ lệ ≥ 90 % và ngưỡng token `OKR-5`.
- [x] Triển khai & xác thực HITL -- Nạp secrets (`GEMINI_API_KEY`, `GEMINI_MODEL=gemini-4-hydrogen`), deploy `tutor-chat` lên Supabase project, chạy smoke test `401`/`400`/`200` và `eval/run_eval.mjs`.

**Acceptance Criteria:**
- REQ-02: WHEN `tutor-chat` nhận request hợp lệ, function shall xác thực JWT để lấy `userId` và gọi `checkQuota(userId)` trước khi gọi Gemini.
- REQ-03: WHEN gọi Gemini `generateContent`, function shall sử dụng `GEMINI_API_KEY` + `GEMINI_MODEL` từ server env với `responseSchema` và `maxOutputTokens: 1024` (đã thống nhất với chủ dự án để tránh `MAX_TOKENS`, vẫn giữ `OKR-5` `output_tokens ≤ 400`).
- REQ-04: WHEN chạy `eval/run_eval.mjs` trên 20 câu N5 tới function đã deploy, kết quả shall đạt ≥ 90 % và `input_tokens ≤ 2500`, `output_tokens ≤ 400`.

## Implementation Notes

- 2026-12-22: Đã triển khai `prompt.ts`, `handler.ts`, `index.ts`, `handler_test.mjs` và bộ golden eval (`eval/golden_n5.json`, `eval/run_eval.mjs`). Chạy `node --test jp_learning_tool/supabase/functions/tutor-chat/handler_test.mjs` đạt 9/9 test pass. Khi chạy golden eval thực tế với `gemini-4-hydrogen`, `maxOutputTokens: 400` bị chạm `finish_reason: MAX_TOKENS` do model tính cả token suy nghĩ nội bộ, nên đã nâng `maxOutputTokens: 1024` (với `thinkingBudget: 0` và ép `explanation_vi` ≤ 15 từ); deploy `tutor-chat` v7 (`ACTIVE`, `verify_jwt: true`) lên `ljvleavmgfiaafhcmrvf`. Chạy `eval/run_eval.mjs` đạt **19/20 (95.0%)**, `input_tokens` tối đa `799/2500`, `output_tokens` tối đa `147/400` (`Token violations: 0`).

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick`): 0 high, 0 medium, 1 low (`intent_gap` đã được chủ dự án xác nhận).
  - `prompt.ts` & `handler_test.mjs`: `maxOutputTokens: 1024` lệch với `400` trong spec ban đầu → **verdict: low / resolved with owner**, đã cập nhật spec sang `1024` (giữ `OKR-5` `output_tokens ≤ 400`, thực tế đo tối đa `147`).

## Design Notes

- Tách `handler.ts` khỏi `index.ts` (inject `fetchFn`, `verifyJwtFn`, `env`) để chạy unit test xác định ngay trên môi trường hiện có (`node v22` / `deno test`) mà không cần Docker/Deno local khi chưa cài.
- `checkQuota(userId)` trả `Promise<boolean>` (`true` ở v1) để gắn quota per-user về sau chỉ bằng cách sửa 1 hàm.
- `verifyJwt` gọi `GET ${SUPABASE_URL}/auth/v1/user` với `apikey: SUPABASE_ANON_KEY` và `Authorization: Bearer <jwt>` của caller — chuẩn xác thực JWT đáng tin cậy trong Supabase Edge Functions mà không cần chia sẻ JWT secret thủ công.

## Verification

**Commands:**
- `node --test jp_learning_tool/supabase/functions/tutor-chat/handler_test.mjs` -- expected: tất cả test case `REQ-02`, `REQ-02a`, `REQ-02b`, `REQ-03`, `REQ-03a`, telemetry đều pass.
- `node jp_learning_tool/supabase/functions/tutor-chat/eval/run_eval.mjs` (sau khi nạp secrets và deploy) -- expected: đạt ≥ 90 % (≥ 18/20 câu) và thỏa `OKR-5`.

**Manual checks (if no CLI):**
- Kiểm tra log Edge Function trên Supabase chỉ chứa `user_id`, token, độ trễ, mã lỗi; không chứa `utterance`.
