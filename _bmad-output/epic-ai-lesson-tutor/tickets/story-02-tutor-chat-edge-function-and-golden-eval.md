---
id: 2
type: story
title: "Edge Function tutor-chat và bộ golden eval Gemini"
parent: epic-ai-lesson-tutor
covers: [REQ-02, REQ-03, REQ-04]
okrs: [OKR-5]
invariants: [INV-1, INV-2, INV-4]
context:
  - _bmad-output/brief-ai-lesson-tutor/brief-ai-lesson-tutor.md
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
after: [1]
refined: true
hitl: true
risk: medium
---

# Edge Function tutor-chat và bộ golden eval Gemini

## Description

Triển khai Supabase Edge Function `tutor-chat` (`P1`) giữ `GEMINI_API_KEY` và `GEMINI_MODEL` (`gemini-4-hydrogen`) phía server, thực thi hợp đồng chỉ chữ với JSON schema chặt chẽ và bộ golden eval 20 câu N5 để bảo đảm chất lượng sửa lỗi trước khi nối vào ứng dụng. Tác giả nạp secrets (`GEMINI_API_KEY` và `GEMINI_MODEL=gemini-4-hydrogen`) lên Supabase trước khi deploy.

## Requirements

- **REQ-02 — Xác thực JWT và `checkQuota`:** WHEN `tutor-chat` nhận yêu cầu `POST /functions/v1/tutor-chat`, function phải xác thực JWT, lấy `userId` từ JWT và gọi `checkQuota(userId)` (no-op ở v1).
- **REQ-02a — Từ chối JWT không hợp lệ:** IF yêu cầu thiếu JWT hoặc JWT hết hạn, THEN `tutor-chat` phải trả HTTP `401` với `{error: {code: "unauthorized", message_vi}}`.
- **REQ-02b — Kiểm soát giới hạn payload chỉ chữ:** IF body > 16 KB, `utterance` > 300 ký tự, `history` > 6 lượt (hoặc lượt > 300 ký tự), `vocab` > 40, `grammar` > 8, `summary` > 400 ký tự hoặc sai schema, THEN `tutor-chat` phải trả HTTP `400` với `code: "invalid_request"`.
- **REQ-03 — Gọi Gemini ép JSON schema:** WHEN payload hợp lệ, `tutor-chat` phải dựng system prompt phía server (bó cấp độ bài học, tối đa 2 câu ngắn, kết thúc bằng câu hỏi, sửa lỗi bằng tiếng Việt) và gọi Gemini `generateContent` với `responseMimeType: "application/json"`, `responseSchema`, `maxOutputTokens: 400`.
- **REQ-03a — Retry JSON sai và ánh xạ lỗi upstream:** IF Gemini trả JSON sai schema, timeout quá 8 s hoặc trả 429, THEN `tutor-chat` phải retry tối đa 1 lần cho lỗi JSON rồi trả tương ứng `502 (upstream_invalid)`, `504 (upstream_timeout)` hoặc `429 (upstream_rate_limited)`.
- **REQ-04 (OKR-5) — Telemetry server và golden eval:** WHEN hoàn tất xử lý một lượt, `tutor-chat` phải log `user_id`, `input_tokens`, `output_tokens`, độ trễ Gemini và mã lỗi (tuyệt đối không log nội dung câu); script `eval/` 20 câu N5 (10 sai, 10 đúng) phải đạt ≥ 90 % chính xác và nằm trong ngưỡng `OKR-5`.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Key chỉ ở server), `INV-2` (Chỉ gửi chữ), `INV-4` (Đầu ra AI có cấu trúc).
- Must not change: Không lưu trạng thái hội thoại lên Supabase Postgres, không sửa đổi các migration đồng bộ hiện có trong `jp_learning_tool/supabase/migrations/`.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-02a | Gọi `tutor-chat` không có header `Authorization` hoặc JWT sai | HTTP `401`, `error.code == "unauthorized"`, có `message_vi` | Deno / curl test |
| REQ-02b | Gửi `utterance` 301 ký tự, `history` 7 lượt, `vocab` 41 mục hoặc body > 16 KB | HTTP `400`, `error.code == "invalid_request"`, không gọi Gemini | Deno unit/integration test |
| REQ-03 | Gửi yêu cầu N5 hợp lệ kèm JWT thật | HTTP `200` chứa đủ `reply_ja`, `reading`, `translation_vi`, `corrections[]`, `usage`, `model` | Integration test tới function đã deploy |
| REQ-03a | Mock Gemini trả JSON vỡ 2 lần liên tiếp / quá 8 s / 429 | Retry đúng 1 lần cho JSON vỡ; trả đúng mã `502` / `504` / `429` theo bảng lỗi | Deno unit test |
| REQ-04 (OKR-5) | Chạy script `supabase/functions/tutor-chat/eval/` trên 20 câu N5 | ≥ 90 % câu sai có `corrections` khác rỗng và câu đúng có `corrections` rỗng; `input_tokens ≤ 2500`, `output_tokens ≤ 400`; log server không chứa nội dung `utterance` | Golden eval script + kiểm log Supabase |

Verify: Sau khi nạp `GEMINI_API_KEY` và `GEMINI_MODEL` vào Supabase secrets và deploy `tutor-chat`, chạy bộ test kiểm tra `401`/`400`/`200` cùng script golden eval 20 câu N5 đạt ≥ 90 % chính xác.

## References

- parent — _bmad-output/epic-ai-lesson-tutor/epic-ai-lesson-tutor.md, section Requirements
- architecture — _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md, sections Integration and data flows, Operational and security posture, Cost and effort

## Notes

- HITL step: Tác giả đặt secrets `GEMINI_API_KEY` và `GEMINI_MODEL=gemini-4-hydrogen` bằng Supabase CLI/Dashboard trước khi deploy `tutor-chat`.
- Assumption: [ASSUMPTION: `temperature` mặc định là `0.6` và ngưỡng đạt golden eval là `≥ 90 %` theo solution design; có thể điều chỉnh lại sau khi chạy eval lần đầu.]
- Decision (2026-12-22): **OQ-2** đã chốt model `GEMINI_MODEL = gemini-4-hydrogen` (đơn giá thực tế có thể kiểm tra thêm trên trang giá Google nếu cần).
