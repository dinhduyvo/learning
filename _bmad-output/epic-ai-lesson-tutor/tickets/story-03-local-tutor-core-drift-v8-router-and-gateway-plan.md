---
title: 'Lõi Tutor cục bộ: Drift v8, TutorRouter, bộ ngữ cảnh và SupabaseTutorGateway'
type: feature
ticket: '3'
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
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
  - jp_learning_tool/lib/core/db/tables.dart
  - jp_learning_tool/lib/core/db/app_database.dart
  - jp_learning_tool/lib/repositories/auth_repository.dart
  - jp_learning_tool/lib/core/sync/sync_service.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-05, REQ-05a, REQ-06, REQ-06a, REQ-07, REQ-07a, INV-2, INV-4, INV-5, OKR-2, OKR-4, OKR-5

**Problem:** Ứng dụng chưa có tầng dữ liệu và logic cục bộ cho AI Tutor (`TutorSessions`, `TutorTurns`, chuẩn hóa kana, bộ định tuyến `TutorRouter`, dựng gói ngữ cảnh/tóm tắt và gateway gọi `tutor-chat`), nên chưa thể lưu lịch sử hội thoại trên máy, xử lý tra cứu/kịch bản không tốn token hay kết nối an toàn với Edge Function ở Story 4.

**Approach:** Nâng cấp Drift từ v7 lên v8 với 2 bảng cục bộ `TutorSessions` và `TutorTurns` (xóa khi logout, không sync), triển khai `KanaNormalizer`, `TutorRouter`, `LessonContextBuilder`, `TutorSummaryBuilder`, `TutorRepository` và `SupabaseTutorGateway` (timeout 10 s, kiểm schema, ánh xạ lỗi) kèm bộ unit test xác định.

## Boundaries & Constraints

**Always:**
- **INV-2 — Chỉ gửi chữ:** `LessonContextBuilder`, `TutorSummaryBuilder` và `SupabaseTutorGateway` chỉ đóng gói và gửi dữ liệu chữ.
- **INV-4 — Đầu ra AI có cấu trúc:** `SupabaseTutorGateway` chỉ trả thành công khi JSON phản hồi có đủ `reply_ja`, `reading`, `translation_vi`, `corrections[]`; JSON sai schema phải ném lỗi có cấu trúc.
- **INV-5 — Lịch sử chỉ cục bộ:** `TutorSessions` và `TutorTurns` không đồng bộ qua `SyncService` và `AuthRepository.logout()` phải xóa `TutorTurns` rồi `TutorSessions` trước `Users` trong cùng transaction.
- **OKR-2 & OKR-4 — Local ≤ 500 ms, 0 lần gọi AI thừa:** Câu `lookup` và `script` (`score ≥ 0.90`) xử lý hoàn toàn tại máy.

**Never:**
- Không sửa `SyncService` hoặc 4 bảng đồng bộ Supabase, không sửa 7 bảng giáo trình tĩnh hay `SeedLoader`.
- Không triển khai UI `TutorScreen` / `TutorController` (thuộc `S4`) hay `SttService` / `SttModelManager` (thuộc `S5`).
- Không tự ý chạy `git commit` hoặc `git push`.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-05 | Migration Drift v7 → v8 & CRUD | DB v7 mở lên v8; `TutorRepository` tạo session, thêm turns, "Bắt đầu lại" | Bảng `TutorSessions` (unique `userId, lessonId`), `TutorTurns` (unique `sessionId, turnIndex`) tồn tại; "Bắt đầu lại" xóa turns & reset cursor | Ném ngoại lệ nếu vi phạm unique constraint |
| REQ-05a | Logout với `PRAGMA foreign_keys = ON` | Session + turns tồn tại khi gọi `AuthRepository.logout()` | `TutorTurns`, `TutorSessions` và `Users` đều rỗng trong 1 transaction | Không ném lỗi FK |
| REQ-06 | Định tuyến `TutorRouter` (OKR-2, OKR-4) | Câu hỏi tra cứu khớp bài; câu kịch bản `≥ 0.90`; `0.50–0.89`; `< 0.50` | `lookup` trả từ Drift; `script` `≥ 0.90` khen + tăng cursor (≤ 500 ms, 0 AI); `0.50–0.89` → `ai` kèm `expected_line`; `< 0.50` → `ai` tự do | Hỏi mục ngoài bài → chuyển `ai` |
| REQ-06a | Giữ nguyên `scenarioCursor` khi hỏi tự do | Đang ở `scenarioCursor = k`, learner gửi `lookup` hoặc `ai` tự do | `scenarioCursor` vẫn là `k` | Không tự tăng cursor |
| REQ-07 | Dựng ngữ cảnh & tóm tắt (OKR-5) | Bài có > 40 vocab, > 8 grammar, > 6 history turns | Cắt đúng `≤ 40` vocab, `≤ 8` grammar, `≤ 6` history, `summary ≤ 400` ký tự | Không vượt ngưỡng server |
| REQ-07a | `SupabaseTutorGateway` | Mock `functions.invoke('tutor-chat')`: 200 hợp lệ, JSON sai schema, `400/401/429/502/504`, timeout > 10 s, lỗi mạng | 200 hợp lệ parse thành `TutorChatResponse`; các trường hợp lỗi ném `TutorGatewayException` đúng mã | Không crash |

</frozen-after-approval>

## Code Map

- `jp_learning_tool/lib/core/db/tables.dart` -- Thêm `TutorSessions` và `TutorTurns` cuối file (theo mẫu `LessonProgress`/`KaiwaLines`).
- `jp_learning_tool/lib/core/db/app_database.dart` -- Đăng ký `TutorSessions`, `TutorTurns` vào `@DriftDatabase`, nâng `schemaVersion => 8`, thêm `if (from < 8)` trong `onUpgrade`, chạy `build_runner` sinh `app_database.g.dart`.
- `jp_learning_tool/lib/repositories/auth_repository.dart` -- Trong `logout()` (lines 443–451), xóa `_db.tutorTurns` rồi `_db.tutorSessions` trước `_db.users`.
- `jp_learning_tool/lib/core/sync/sync_service.dart` -- Chỉ đọc kiểm chứng không đụng bảng tutor (`INV-5`).
- `jp_learning_tool/lib/features/tutor/logic/` -- Thư mục mới: `kana_normalizer.dart`, `tutor_router.dart`, `lesson_context_builder.dart`, `tutor_summary_builder.dart`.
- `jp_learning_tool/lib/features/tutor/data/` -- Thư mục mới: `tutor_gateway.dart` (`TutorGateway`, `SupabaseTutorGateway`, `TutorChatRequestDto`, `TutorChatResponseDto`, `TutorGatewayException`).
- `jp_learning_tool/lib/repositories/tutor_repository.dart` -- CRUD `TutorSessions`/`TutorTurns` và `resetSession`.

## Tasks & Acceptance

**Execution:**
- [x] `jp_learning_tool/lib/core/db/tables.dart`, `app_database.dart`, `app_database.g.dart` -- Thêm `TutorSessions`, `TutorTurns`, nâng Drift v7 → v8 và chạy `dart run build_runner build --delete-conflicting-outputs` -- tạo hạ tầng lưu trữ cục bộ `INV-5`.
- [x] `jp_learning_tool/lib/repositories/auth_repository.dart` -- Xóa `tutorTurns` rồi `tutorSessions` trước `users` trong `logout()` -- bảo đảm `PRAGMA foreign_keys = ON` và `INV-5`.
- [x] `jp_learning_tool/lib/features/tutor/logic/kana_normalizer.dart` -- Cài đặt chuẩn hóa tiếng Nhật (NFKC/full-width, katakana → hiragana, bỏ dấu câu/khoảng trắng, đổi kanji → kana theo map từ vựng bài) và hàm Levenshtein similarity -- nền tảng cho `TutorRouter`.
- [x] `jp_learning_tool/lib/features/tutor/logic/tutor_router.dart` -- Cài đặt `TutorRouter` thuần túy với các hằng ngưỡng `0.90`/`0.50`, luật `lookup` (JP/VI), `script` và `ai` kèm `expected_line`, giữ nguyên `scenarioCursor` khi hỏi tự do (`REQ-06`, `REQ-06a`).
- [x] `jp_learning_tool/lib/features/tutor/logic/lesson_context_builder.dart` & `tutor_summary_builder.dart` -- Cài đặt đóng gói ngữ cảnh `≤ 40` vocab, `≤ 8` grammar, `≤ 6` history và tóm tắt cục bộ `≤ 400` ký tự (`REQ-07`).
- [x] `jp_learning_tool/lib/repositories/tutor_repository.dart` & `jp_learning_tool/lib/features/tutor/data/tutor_gateway.dart` -- Cài đặt `TutorRepository` (CRUD session/turns, reset) và `SupabaseTutorGateway` (timeout 10 s, kiểm JSON schema `INV-4`, ánh xạ lỗi `400/401/429/502/504`/mạng).
- [x] `jp_learning_tool/test/tutor/` -- Viết đầy đủ unit test cho Drift v7→v8 migration, `AuthRepository.logout()`, `KanaNormalizer`, `TutorRouter` (kèm kiểm thời gian ≤ 500 ms), `LessonContextBuilder`, `TutorSummaryBuilder`, `TutorRepository` và `SupabaseTutorGateway` với `mocktail`.

**Acceptance Criteria:**
- REQ-05: WHEN mở DB v7 lên v8 và gọi `AuthRepository.logout()`, `TutorSessions`/`TutorTurns` shall được tạo đúng schema và xóa sạch trước `Users` mà không lỗi FK.
- REQ-06: WHEN `TutorRouter` nhận câu tra cứu khớp bài hoặc câu kịch bản `≥ 0.90`, router shall trả kết quả local trong ≤ 500 ms với 0 lần gọi gateway và giữ nguyên `scenarioCursor` khi hỏi tự do.
- REQ-07: WHEN dựng request và gọi `SupabaseTutorGateway`, gói gửi shall tuân thủ giới hạn `≤ 40/8/6/400` và gateway shall parse JSON hợp lệ hoặc ánh xạ đúng mã lỗi `400/401/429/502/504`/timeout/network.

## Implementation Notes

- 2026-12-22: Đã nâng cấp Drift v7 → v8 (`TutorSessions`, `TutorTurns`), cập nhật `AuthRepository.logout()`, cài đặt `KanaNormalizer`, `TutorRouter`, `LessonContextBuilder`, `TutorSummaryBuilder`, `TutorRepository`, `SupabaseTutorGateway` và 5 file test trong `test/tutor/`. `build_runner` (94 outputs), `flutter analyze` (`No issues found!`), và `flutter test test/tutor/ test/story_03_sync_safety_test.dart test/sync_service_test.dart` (37/37 pass) đều xanh.

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick`): 0 high, 1 medium, 0 low (`patch`).
  - `tutor_gateway.dart` (`_mapErrorStatus`): dùng ép kiểu `as String?` cho `code` và `message_vi` có thể ném `TypeError` khi gateway/relay trả kiểu không phải chuỗi → **verdict: medium / route: patch**, sửa sang kiểm tra `is String` an toàn và thêm unit test.

## Design Notes

- `KanaNormalizer` xử lý full-width ASCII/kana (NFKC tương đương cho khối tiếng Nhật thông dụng), katakana `ァ–ヶ` → hiragana `ぁ–ゖ`, bỏ dấu câu/khoảng trắng, và thay thế từ kanji dài nhất trước từ map `word → reading` của bài học.
- `SupabaseTutorGateway` nhận hàm/client `invoke` có thể inject (hoặc `SupabaseClient`) để unit test bằng `mocktail` chạy không cần khởi tạo `Supabase.instance`.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` (trong `jp_learning_tool/`) -- expected: sinh `app_database.g.dart` không lỗi.
- `flutter analyze` (trong `jp_learning_tool/`) -- expected: `No issues found!`
- `flutter test test/tutor/ test/story_03_sync_safety_test.dart test/sync_service_test.dart` (trong `jp_learning_tool/`) -- expected: tất cả unit test đều pass.
