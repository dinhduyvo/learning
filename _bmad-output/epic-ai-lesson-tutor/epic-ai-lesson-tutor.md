---
type: epic
title: "AI Tutor theo bài học (local-first, Gemini khi cần)"
okrs: [OKR-1, OKR-2, OKR-3, OKR-4, OKR-5]
invariants: [INV-1, INV-2, INV-3, INV-4, INV-5]
sources:
  - _bmad-output/brief-ai-lesson-tutor/brief-ai-lesson-tutor.md
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
companions:
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
after: []
refined: true
risk: high
---

# AI Tutor theo bài học (local-first, Gemini khi cần)

## Description

Bổ sung màn hình `TutorScreen` vào từng bài học tiếng Nhật N5/N4 trong `jp_learning_tool` theo kiến trúc local-first: nhận giọng nói trên máy (`sherpa_onnx` + SenseVoice, dự phòng `speech_to_text` của OS), tra cứu bài học từ Drift DB và so khớp kịch bản kaiwa qua `TutorRouter`, chỉ gửi câu tự do dạng chữ qua Supabase Edge Function `tutor-chat` tới Gemini (`gemini-4-hydrogen`) ép JSON schema, hiển thị kèm dòng `reading`, `translation_vi`, `CorrectionCard`, đọc bằng `JapaneseTtsService` và lưu lịch sử cục bộ trong Drift v8, căn cứ theo [brief-ai-lesson-tutor.md](../brief-ai-lesson-tutor/brief-ai-lesson-tutor.md) và [solution-design-ai-lesson-tutor.md](solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md).

## Outcome

Người học tiếng Nhật N5/N4 luyện hội thoại giọng nói bám sát từ vựng, ngữ pháp và kịch bản kaiwa của từng bài học, nhận phản hồi sửa lỗi tiếng Việt có cấu trúc trong ≤ 3 giây với chi phí tối thiểu (< \$1/tháng) nhờ xử lý tối đa trên máy.

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-1 | Độ trễ một lượt AI (từ lúc bấm Gửi đến lúc TTS bắt đầu đọc) | N/A (chưa có tutor) | ≤ 3 s p90 | ≤ 2 s p90 | ≤ 1.5 s p90 [ASSUMPTION] | `debugPrint` timing tại `TutorController` (SC-5) | S4, S5 |
| OKR-2 | Độ trễ một lượt local (tra cứu hoặc khớp kịch bản) | N/A | ≤ 500 ms | ≤ 200 ms | ≤ 100 ms [ASSUMPTION] | Unit test `TutorRouter` + log `TutorController` (SC-4) | S3, S4, S5 |
| OKR-3 | Tỷ lệ giữ lỗi trong transcript (spike STT, câu cố ý sai) | Chưa đo | ≥ 70 % | ≥ 85 % | ≥ 90 % [ASSUMPTION] | Bộ 20 câu cố ý sai trên máy thật trong spike P0 (SC-1) | S1 |
| OKR-4 | Không gọi AI thừa (câu tra cứu và khớp kịch bản) | N/A | 0 lần gọi Gemini | 0 lần gọi Gemini | 0 lần gọi Gemini | Unit test `TutorRouter` + kiểm đếm `TutorTurns.source` (SC-4) | S3, S5 |
| OKR-5 | Token mỗi lượt AI | N/A | ≤ 2 500 input / ≤ 400 output | ≤ 1 500 / ≤ 300 | ≤ 1 200 / ≤ 200 [ASSUMPTION] | `usage` trong phản hồi `tutor-chat` và cột `TutorTurns` (AI-1) | S2, S3, S5 |

## Invariants

- **INV-1 — Key chỉ ở server:** `GEMINI_API_KEY` chỉ tồn tại trong Supabase secrets và ứng dụng Flutter tuyệt đối không chứa key này.
- **INV-2 — Chỉ gửi chữ:** Ứng dụng không gửi audio ra khỏi máy; Edge Function `tutor-chat` chỉ chấp nhận dữ liệu chữ.
- **INV-3 — Tutor không chặn bài học:** Nếu STT, mạng hoặc Gemini gặp lỗi, `TutorScreen` chỉ hiển thị lỗi cục bộ mà không làm hỏng `LessonDetailScreen` hay luồng học khác.
- **INV-4 — Đầu ra AI có cấu trúc:** `tutor-chat` chỉ trả về JSON hợp lệ theo schema `{reply_ja, reading, translation_vi, corrections[]}`; JSON sai được xem là lỗi và không đưa lên UI.
- **INV-5 — Lịch sử chỉ cục bộ:** `TutorSessions` và `TutorTurns` không đồng bộ qua `SyncService` và bị xóa hoàn toàn khi đăng xuất.

## Requirements

- **REQ-01 (OKR-3) — Spike đánh giá STT (P0 / OQ-1):** Khi chạy spike P0 trên 20 câu cố ý sai và 20 câu đúng N5/N4 trên máy thật, nhóm thử nghiệm phải so sánh SenseVoice int8, whisper.cpp và OS STT theo OKR-3 (≥ 70 %), CER ≤ 15 % và độ trễ giải mã ≤ 1 s rồi ghi decision record.
- **REQ-02 — Xác thực và giới hạn payload `tutor-chat`:** Khi nhận `POST /functions/v1/tutor-chat`, Edge Function phải xác thực JWT, lấy `userId` từ JWT, kiểm tra payload (body ≤ 16 KB, `utterance` ≤ 300, `history` ≤ 6 lượt, `vocab` ≤ 40, `grammar` ≤ 8, `summary` ≤ 400 ký tự) và gọi `checkQuota(userId)` (no-op ở v1).
- **REQ-03 — Gọi Gemini (`gemini-4-hydrogen`) ép JSON schema:** Khi xử lý yêu cầu hợp lệ, `tutor-chat` phải gọi Gemini bằng `GEMINI_API_KEY` và `GEMINI_MODEL` (`gemini-4-hydrogen`) với `responseSchema` và `maxOutputTokens: 400`, retry tối đa 1 lần khi JSON sai và trả mã lỗi chuẩn `400/401/429/502/504`.
- **REQ-04 (OKR-5) — Golden eval và telemetry phía server:** Khi deploy hoặc thay đổi prompt/`GEMINI_MODEL`, script `supabase/functions/tutor-chat/eval/` phải đạt ≥ 90 % trên 20 câu N5 và Edge Function phải log `user_id`, token, độ trễ, mã lỗi mà không log nội dung câu.
- **REQ-05 — Schema Drift v8 và dọn dữ liệu khi logout:** Khi nâng cấp Drift từ v7 lên v8, `AppDatabase` phải tạo bảng cục bộ `TutorSessions` và `TutorTurns`, còn `AuthRepository.logout()` phải xóa `TutorTurns` rồi `TutorSessions` trước `Users`.
- **REQ-06 (OKR-2, OKR-4) — Định tuyến `TutorRouter` và chuẩn hóa kana:** Khi nhận câu của người học, `TutorRouter` và `KanaNormalizer` phải trả lời `lookup` từ Drift hoặc khớp `script` (`score ≥ 0.90`) trong ≤ 500 ms với 0 lần gọi Gemini, và đẩy `0.50 ≤ score < 0.90` (kèm `expected_line`) hoặc `< 0.50` sang `ai`.
- **REQ-07 — Dựng gói ngữ cảnh, tóm tắt cục bộ và `SupabaseTutorGateway`:** Khi định tuyến `ai`, `LessonContextBuilder` và `TutorSummaryBuilder` phải dựng gói chỉ chữ đúng giới hạn server và `SupabaseTutorGateway` phải gọi `tutor-chat` với timeout 10 s, ánh xạ đầy đủ mã lỗi HTTP.
- **REQ-08 — Điểm vào Tutor có cờ tính năng:** Khi `--dart-define=TUTOR_ENABLED=true` và bài học là `language == 'ja'` cấp N5/N4, `LessonDetailScreen` phải hiện nút "Luyện với Tutor"; khi tắt cờ thì nút bị ẩn.
- **REQ-09 — Hội thoại kịch bản/tự do, thẻ lỗi và TTS:** Khi người học gửi câu trong `TutorScreen`, `TutorController` phải lưu lượt vào Drift, hiển thị câu trả lời kèm dòng `reading`, `translation_vi`, `CorrectionCard`, nhãn "Tutor (AI)" cho lượt AI, hỗ trợ "Bắt đầu lại" và đọc `reply_ja` qua `JapaneseTtsService`.
- **REQ-10 (OKR-1, OKR-2) — Đường lỗi mạng/offline/TTS và đo độ trễ cục bộ:** Nếu offline, `tutor-chat` lỗi hoặc thiếu giọng TTS tiếng Nhật, `TutorScreen` phải hiện thông báo kèm nút thử lại (dùng lại `client_turn_id`) mà không chặn bài học, đồng thời ghi `debugPrint` thời gian từng bước.
- **REQ-11 — STT trên máy và fallback OS STT:** Khi bấm mic, `SttService` phải dừng TTS/audio đang phát, dùng engine đã chốt từ spike (mặc định `SenseVoiceSttEngine` thu PCM16 16 kHz mono trong bộ nhớ và giải mã trên `Isolate`), tự fallback sang `OsSttEngine` khi lỗi và luôn cho sửa transcript trước khi gửi.
- **REQ-12 — Tải và quản lý model STT:** Khi mở `TutorScreen` lần đầu chưa có model, `SttModelManager` phải tải model có thanh tiến độ (dùng OS STT trong lúc chờ), kiểm tra SHA-256, đổi tên nguyên tử, lưu `stt_model_version` trong `AppMetadata` và cho xóa model trong cài đặt.
- **REQ-13 — Xử lý lỗi tải model và từ chối quyền mic:** Nếu tải model lỗi, sai SHA-256 hoặc bị từ chối quyền mic/nhận giọng nói, ứng dụng phải xóa file tạm, giữ OS STT hoặc cho gõ trực tiếp (`source = 'typed'`).
- **REQ-14 (OKR-1, OKR-2, OKR-4, OKR-5) — Dogfood và chốt ngưỡng (P4 / OQ-7):** Sau khi hoàn tất P3, người dùng thực hiện dogfood 2–3 tuần để kiểm chứng SC-2..5, độ trễ p90, lượng token/lượt và chốt lại ngưỡng router (`0.90`/`0.50`) cùng prompt nếu cần.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Spike đánh giá engine STT tiếng Nhật trên máy thật (P0 / OQ-1) | REQ-01 | INV-2 | OKR-3 |
| **S2** | Edge Function `tutor-chat` và bộ golden eval Gemini (P1) | REQ-02, REQ-03, REQ-04 | INV-1, INV-2, INV-4 | OKR-5 |
| **S3** | Lõi Tutor cục bộ: Drift v8, `TutorRouter`, bộ ngữ cảnh và `SupabaseTutorGateway` (P2) | REQ-05, REQ-06, REQ-07 | INV-2, INV-4, INV-5 | OKR-2, OKR-4, OKR-5 |
| **S4** | Màn hình `TutorScreen`, luồng hội thoại chữ + TTS và cờ tính năng (P3a) | REQ-08, REQ-09, REQ-10 | INV-2, INV-3, INV-4, INV-5 | OKR-1, OKR-2 |
| **S5** | STT trên máy (`SttService`, `SttModelManager`) và kiểm chứng dogfood (P3b + P4) | REQ-11, REQ-12, REQ-13, REQ-14 | INV-2, INV-3, INV-5 | OKR-1, OKR-2, OKR-4, OKR-5 |

## Done when

- Spike P0 hoàn tất với decision record chọn engine STT đạt OKR-3 Passable (≥ 70 % giữ lỗi, CER ≤ 15 %, giải mã ≤ 1 s) hoặc phương án thay thế đã duyệt (`OQ-1`).
- Edge Function `tutor-chat` hoạt động với `GEMINI_API_KEY`/`GEMINI_MODEL` ở Supabase secrets (`INV-1`), chỉ nhận chữ (`INV-2`), ép JSON schema (`INV-4`) và đạt ≥ 90 % trên bộ golden eval 20 câu N5 (`OKR-5`).
- Bộ unit test `TutorRouter`, `KanaNormalizer`, Drift v8 và `AuthRepository.logout()` đạt 0 lần gọi Gemini cho câu tra cứu/kịch bản (`OKR-4`), xử lý local ≤ 500 ms (`OKR-2`) và xóa sạch bảng tutor khi logout (`INV-5`).
- `TutorScreen` chạy trọn luồng từ nút "Luyện với Tutor" (có cờ `TUTOR_ENABLED`), hỗ trợ kịch bản kaiwa + hỏi tự do, hiển thị `CorrectionCard`, đọc TTS, ghi âm STT kèm fallback OS STT và tải/xóa model có kiểm SHA-256 (`INV-3`).
- Dogfood 2–3 tuần xác nhận độ trễ lượt AI ≤ 3 s p90 (`OKR-1`), token ≤ 2 500 input / ≤ 400 output (`OKR-5`), và chốt ngưỡng router (`OQ-7`).

## Boundaries

- Non-goal: Không chấm phát âm (cần pipeline kỹ thuật riêng).
- Non-goal: Không gửi audio lên LLM, không dùng Gemini Live hay voice-to-voice (`INV-2`).
- Non-goal: Không triển khai quota theo từng user hay gói trả phí trong v1 (chỉ để sẵn hàm `checkQuota(userId)` no-op ở `tutor-chat`).
- Non-goal: Không hỗ trợ khóa tiếng Anh B1/B2 trong v1 (chỉ bật cho bài `language == 'ja'` N5/N4).
- Non-goal: Không chạy LLM trên máy (Gemini Nano), không streaming phản hồi, không sync lịch sử tutor lên Supabase (`INV-5`).
- Touch point: `SyncService` — không thay đổi, tuyệt đối không đăng ký `TutorSessions`/`TutorTurns`; owner: `epic-supabase-auth-sync`.
- Touch point: `AuthRepository.logout()` — thêm bước xóa `TutorTurns` và `TutorSessions` trước `Users` trong cùng transaction; owner: `epic-ai-lesson-tutor`.

## References

- brief — _bmad-output/brief-ai-lesson-tutor/brief-ai-lesson-tutor.md, sections Solution, Success criteria, Scope, Open questions
- architecture — _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md, sections Problem and constraints, Proposed solution, Integration and data flows, Operational and security posture, Rollout and risks

## Notes

- Decision (2026-12-22): Áp dụng phân rã dọc 5 ticket theo thứ tự phụ thuộc `S1 (Spike P0) → S2 (Edge Function P1) → S3 (Local Core P2) → S4 (TutorScreen + TTS P3a) → S5 (On-device STT + Model Manager + Dogfood P3b/P4)`; `S1` đóng vai trò cổng cho cả `S2` (theo OQ-1 "Cần trước: P1") và `S5` (triển khai STT).
- Decision (2026-12-22): `OQ-3` (tải model lần đầu mở Tutor, dùng OS STT trong lúc chờ) và `OQ-4` (mặc định dẫn theo kịch bản kaiwa, cho hỏi tự do bất cứ lúc nào) đã chốt trong brief; giữ nguyên `brief-ai-lesson-tutor/` ở vị trí hiện tại trong chế độ headless.
- Decision (2026-12-22): **OQ-1 (Chọn STT):** Chủ dự án quyết định bỏ qua benchmark 40 câu trên máy thật để đi nhanh; chốt mặc định `sherpa_onnx` SenseVoice int8 + fallback `speech_to_text` OS, giảm rủi ro `R-1` bằng ô sửa transcript trước khi gửi và kiểm chứng thực tế khi dogfood ở `S5`. (`S1` đóng theo quyết định này để mở cổng `S2`.)
- Decision (2026-12-22): **OQ-2 (Model Gemini):** Đã chốt `GEMINI_MODEL = gemini-4-hydrogen` theo quyết định của tác giả (vẫn lưu qua Supabase secret để đổi được không cần deploy lại; đơn giá thực tế kiểm tra thêm khi cần).
- Open question: **OQ-5 (Nguồn tải và giấy phép model SenseVoice):** quyết định tải từ GitHub release `k2-fsa/sherpa-onnx` hay self-host trên Supabase Storage, và xác nhận giấy phép trước khi mở công khai. Owner: tác giả. Cần trước: `S5`.
- Open question: **OQ-6 (Chính sách dữ liệu Gemini API):** rà soát điều khoản huấn luyện dữ liệu của gói đang dùng trước khi mở cho người dùng khác. Owner: tác giả. Cần trước: mở rộng người dùng sau v1.
- Open question: **OQ-7 (Ngưỡng router và tiêu chí spike):** các ngưỡng `0.90`/`0.50`, CER ≤ 15 %, OKR-3 ≥ 70 % là giả định ban đầu, cần chốt sau `S1` và dogfood `S5`. Owner: tác giả. Cần trước: đóng `S5`.
- Assumption: [ASSUMPTION: Mức Excellent của OKR-1 (≤ 1.5 s), OKR-2 (≤ 100 ms), OKR-3 (≥ 90 %), OKR-5 (≤ 1 200 / ≤ 200) được điền theo thang tiến triển hợp lý từ cột Passable/Good của solution design vì bảng gốc chỉ định nghĩa Passable và Good.]
- Assumption: [ASSUMPTION: Do `stakes: personal` và brief + solution design đã chốt đầy đủ phạm vi và luồng màn hình, bỏ qua bước `prd-epic` và `ux-epic` riêng để tiến thẳng sang cắt story.]
