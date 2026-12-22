---
id: 3
type: story
title: "Lõi Tutor cục bộ: Drift v8, TutorRouter, bộ ngữ cảnh và SupabaseTutorGateway"
parent: epic-ai-lesson-tutor
covers: [REQ-05, REQ-06, REQ-07]
okrs: [OKR-2, OKR-4, OKR-5]
invariants: [INV-2, INV-4, INV-5]
context:
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
  - jp_learning_tool/lib/core/db/tables.dart
  - jp_learning_tool/lib/core/db/app_database.dart
  - jp_learning_tool/lib/repositories/auth_repository.dart
  - jp_learning_tool/lib/core/sync/sync_service.dart
after: [2]
refined: true
hitl: false
risk: medium
---

# Lõi Tutor cục bộ: Drift v8, TutorRouter, bộ ngữ cảnh và SupabaseTutorGateway

## Description

Xây dựng toàn bộ tầng dữ liệu và logic cục bộ của AI Tutor (`P2`): nâng cấp Drift từ schema v7 lên v8 với `TutorSessions` và `TutorTurns` chỉ lưu cục bộ (không sync, xóa sạch khi logout), triển khai `KanaNormalizer`, `TutorRouter`, `LessonContextBuilder`, `TutorSummaryBuilder`, `TutorRepository` và `SupabaseTutorGateway` kèm bộ unit test xác định.

## Requirements

- **REQ-05 — Migration Drift v7 → v8:** WHEN `AppDatabase` mở cơ sở dữ liệu ở phiên bản `< 8`, migration phải tạo bảng `TutorSessions` (unique `(userId, lessonId)`) và `TutorTurns` (unique `(sessionId, turnIndex)`) đúng định nghĩa solution design.
- **REQ-05a — Xóa dữ liệu Tutor khi đăng xuất:** WHEN `AuthRepository.logout()` chạy, transaction phải xóa `TutorTurns` rồi `TutorSessions` trước khi xóa `Users` để không vi phạm `PRAGMA foreign_keys = ON` (`INV-5`).
- **REQ-06 (OKR-2, OKR-4) — Chuẩn hóa kana và định tuyến `TutorRouter`:** WHEN `TutorRouter` nhận câu nói/gõ kèm dữ liệu bài học, router phải xử lý theo thứ tự ưu tiên: (1) `lookup` khi khớp mẫu hỏi và khớp chính xác mục từ vựng/ngữ pháp/kanji của bài sau `KanaNormalizer`; (2) `script` khi đang có dòng kaiwa chờ và `score ≥ 0.90` (hoàn thành ≤ 500 ms với 0 lần gọi Gemini); (3) `ai` kèm `expected_line` khi `0.50 ≤ score < 0.90`; (4) `ai` tự do khi `< 0.50` hoặc không khớp luật trên.
- **REQ-06a — Bảo toàn con trỏ kịch bản khi hỏi tự do:** WHEN câu người học không khớp dòng kịch bản đang chờ (`lookup` hoặc `ai` tự do), `TutorRouter` và `TutorRepository` phải giữ nguyên `scenarioCursor` để người học quay lại kịch bản được (`OQ-4`).
- **REQ-07 (OKR-5) — Dựng gói ngữ cảnh và tóm tắt cục bộ:** WHEN lượt được định tuyến `ai`, `LessonContextBuilder` phải đóng gói tối đa 40 từ vựng, 8 mẫu ngữ pháp và dòng kịch bản đang chờ; `TutorSummaryBuilder` phải tạo tóm tắt cục bộ ≤ 400 ký tự gồm dòng kaiwa đã qua, tối đa 3 lỗi lặp nhiều nhất và từ đã dùng (chỉ chữ, `INV-2`).
- **REQ-07a — `TutorGateway` và ánh xạ lỗi:** WHEN `SupabaseTutorGateway` gọi `supabase.functions.invoke('tutor-chat')` với timeout 10 s, gateway phải kiểm tra phản hồi JSON hợp lệ (`INV-4`) và ánh xạ các mã `400`, `401`, `429`, `502`, `504`, timeout và lỗi mạng sang kiểu lỗi có cấu trúc.

## Invariants & Boundaries

- Binding invariants: `INV-2` (Chỉ gửi chữ), `INV-4` (Đầu ra AI có cấu trúc), `INV-5` (Lịch sử chỉ cục bộ).
- Must not change: `SyncService` và 4 bảng đồng bộ Supabase không thay đổi; 7 bảng giáo trình tĩnh và `SeedLoader` giữ nguyên.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-05 | Mở Drift in-memory DB ở v7 và chạy `onUpgrade` lên v8 | 2 bảng `TutorSessions`, `TutorTurns` tồn tại với đủ cột và unique keys; CRUD qua `TutorRepository` và "Bắt đầu lại" hoạt động đúng | Drift migration unit test |
| REQ-05a (INV-5) | Tạo session + turns rồi gọi `AuthRepository.logout()` với `PRAGMA foreign_keys = ON` | `TutorTurns`, `TutorSessions` và `Users` đều rỗng, không ném lỗi FK; `SyncService` không truy cập 2 bảng mới | Unit test `AuthRepository` |
| REQ-06 (OKR-2, OKR-4) | Chạy bộ test gồm câu tra cứu tiếng Nhật/Việt, câu kịch bản khớp (≥ 0.90), câu gần đúng (0.50–0.89), câu tự do (< 0.50) | Câu tra cứu và kịch bản khớp trả về `lookup`/`script` trong ≤ 500 ms với 0 lần gọi gateway; câu gần đúng gửi kèm `expected_line`; `KanaNormalizer` xử lý NFKC, katakana→hiragana và kanji bài học | Unit test `KanaNormalizer` + `TutorRouter` |
| REQ-07 (OKR-5) | Dựng request cho bài có > 40 từ vựng, > 8 ngữ pháp và lịch sử dài | Request tuân thủ đúng giới hạn `≤ 40` vocab, `≤ 8` grammar, `≤ 6` history, `summary ≤ 400` ký tự | Unit test `LessonContextBuilder` + `TutorSummaryBuilder` |
| REQ-07a | Mock `SupabaseTutorGateway` trả 200 hợp lệ, JSON sai schema, 400, 401, 429, 502, 504 và timeout > 10 s | JSON hợp lệ parse thành công; các trường hợp lỗi ánh xạ đúng mã lỗi tương ứng mà không crash | Unit test với `mocktail` |

Verify: Chạy `flutter test` cho toàn bộ unit test của Drift v8, `AuthRepository.logout()`, `KanaNormalizer`, `TutorRouter`, `LessonContextBuilder`, `TutorSummaryBuilder`, `TutorRepository` và `SupabaseTutorGateway` đều xanh.

## References

- parent — _bmad-output/epic-ai-lesson-tutor/epic-ai-lesson-tutor.md, section Requirements
- architecture — _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md, sections Proposed solution, Integration and data flows

## Notes

- Assumption: [ASSUMPTION: Vị trí file code tuân theo cấu trúc hiện có `lib/features/tutor/logic/`, `lib/features/tutor/data/` và `lib/repositories/tutor_repository.dart`; ngưỡng `0.90`/`0.50` được định nghĩa dưới dạng hằng số cấu hình để dễ chỉnh ở `S5` (`OQ-7`).]
