---
title: 'Màn hình TutorScreen, luồng hội thoại chữ + TTS và cờ tính năng'
type: feature
ticket: '4'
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
  - jp_learning_tool/lib/features/curriculum/lesson_detail_screen.dart
  - jp_learning_tool/lib/features/curriculum/widgets/kaiwa_sheet.dart
  - jp_learning_tool/lib/core/audio/japanese_tts_service.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-08, REQ-09, REQ-09a, REQ-10, REQ-10a, INV-2, INV-3, INV-4, INV-5, OKR-1, OKR-2

**Problem:** Sau Story 3 đã có tầng dữ liệu và router cục bộ, nhưng người học chưa có điểm vào trên `LessonDetailScreen` hay màn hình `TutorScreen` để luyện hội thoại kịch bản/tự do bằng chữ, xem thẻ sửa lỗi, nghe TTS, thử lại khi lỗi mạng và đo độ trễ cục bộ.

**Approach:** Thêm nút "Luyện với Tutor" ẩn sau `--dart-define=TUTOR_ENABLED=true` (chỉ hiện cho bài `ja` N5/N4) trên `LessonDetailScreen`; xây dựng `TutorController`, `TutorScreen` và `CorrectionCard` (chừa sẵn slot nút mic + banner model cho `S5`), nối `TutorRepository` + `TutorRouter` + `SupabaseTutorGateway` + `JapaneseTtsService` và ghi log độ trễ `OKR-1`/`OKR-2`.

## Boundaries & Constraints

**Always:**
- **INV-2 — Chỉ gửi chữ:** `TutorController` chỉ gửi chuỗi transcript/gõ tay lên `TutorGateway`.
- **INV-3 — Tutor không chặn bài học:** Mọi lỗi offline, `401`, `429`/`502`/`504` hoặc thiếu giọng TTS tiếng Nhật đều chỉ hiển thị thông báo cục bộ kèm nút thử lại (dùng lại `client_turn_id`) hoặc tiếp tục bằng chữ, không làm hỏng `LessonDetailScreen`.
- **INV-4 — Đầu ra AI có cấu trúc:** UI chỉ hiển thị phản hồi hợp lệ đã qua `TutorGateway`, gắn nhãn "Tutor (AI)" cho lượt `source == 'ai'`.
- **INV-5 — Lịch sử chỉ cục bộ:** Mọi lượt hội thoại lưu qua `TutorRepository` trong Drift v8.

**Never:**
- Không sửa hành vi `KaiwaSheet` hay các tab học từ vựng/ngữ pháp/kanji/đọc hiểu hiện có trên `LessonDetailScreen`.
- Không cài đặt STT (`sherpa_onnx`, `speech_to_text`, `SttService`, `SttModelManager`) trong story này (thuộc `S5`).
- Không tự ý chạy `git commit` hoặc `git push`.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-08 | Cờ tính năng `TUTOR_ENABLED` | Bài `ja` N5/N4 với cờ `true` vs `false`; bài `en` B1 với cờ `true` | Chỉ bài `ja` N5/N4 khi bật cờ mới hiển thị nút "Luyện với Tutor" | Ẩn nút khi tắt cờ hoặc không phải `ja` N5/N4 |
| REQ-09 | Khởi tạo & hội thoại kịch bản/tự do | Mở `TutorScreen` bài có `KaiwaLines`; gửi câu tra cứu, câu khớp kịch bản, câu hỏi tự do | Mặc định learner là nhân vật nói thứ 2; tutor đọc lời nhân vật kia bằng `speakWithGender`; hết kịch bản chuyển tự do | Bài không có `KaiwaLines` bắt đầu ngay ở chế độ tự do |
| REQ-09a | Phản hồi có cấu trúc, TTS & Reset | Nhận phản hồi `lookup`/`script`/`ai` có `corrections[]`; bấm "Bắt đầu lại" | Hiện dòng `reading`, `translation_vi`, `CorrectionCard`, nhãn "Tutor (AI)" nếu `ai`; gọi TTS đọc `reply_ja`; reset xóa turns | Nếu `corrections` rỗng, không hiện `CorrectionCard` |
| REQ-10 | Lỗi mạng / 401 / 502 / thiếu TTS | Offline hoặc gateway ném `401`/`502`/`504`; hoặc `speak` trả `false` | Lưu lượt lỗi (`source = 'error'`), hiện nút thử lại giữ nguyên `client_turn_id`, hoặc nhắc đăng nhập lại (`401`); `lookup`/`script` vẫn chạy | Không crash, không chặn quay lại `LessonDetailScreen` |
| REQ-10a | Telemetry độ trễ cục bộ | Hoàn tất 1 lượt local và 1 lượt AI đến lúc TTS bắt đầu | Ghi `debugPrint` thời gian router, gateway và tổng độ trễ đến TTS; lưu `source`, `inputTokens`, `outputTokens` vào `TutorTurns` | Không log nội dung nhạy cảm |

</frozen-after-approval>

## Code Map

- `jp_learning_tool/lib/main.dart` & `home_screen.dart` -- Khởi tạo `TutorRepository` (từ `AppDatabase`) và `TutorGateway` (khi Supabase bật), truyền xuống `LessonDetailScreen` (optional để không phá test cũ).
- `jp_learning_tool/lib/features/curriculum/lesson_detail_screen.dart` -- Thêm `const bool.fromEnvironment('TUTOR_ENABLED')` + tham số optional `tutorEnabled`, `tutorRepository`, `tutorGateway`; thêm nút "Luyện với Tutor" trong `_buildDialogueTab` cho bài `language == 'ja'` và `level == 'N5' || level == 'N4'`.
- `jp_learning_tool/lib/core/audio/japanese_tts_service.dart` -- Tái sử dụng `speak`, `speakWithGender`, `stop` (`bool` trả về cho biết có giọng `ja` hay không).
- `jp_learning_tool/lib/features/tutor/tutor_controller.dart` -- `ChangeNotifier` quản lý session, lượt hội thoại, định tuyến `TutorRouter`, gọi `TutorGateway`, TTS, retry với `client_turn_id`, `debugPrint` độ trễ.
- `jp_learning_tool/lib/features/tutor/tutor_screen.dart` & `widgets/correction_card.dart` -- Giao diện chat, bong bóng có `reading`/`translation_vi`, nhãn "Tutor (AI)", `CorrectionCard`, nút "Bắt đầu lại", ô nhập chữ + nút gửi (chừa slot `trailingMicSlot` và `topBannerSlot` cho `S5`).

## Tasks & Acceptance

**Execution:**
- [x] `jp_learning_tool/lib/features/tutor/tutor_controller.dart` -- Cài đặt `TutorController` (`loadOrStart`, `sendText`, `retryTurn`, `resetConversation`) nối `TutorRepository`, `TutorRouter`, `LessonContextBuilder`, `TutorSummaryBuilder`, `TutorGateway`, `JapaneseTtsService` và `debugPrint` độ trễ `OKR-1`/`OKR-2`.
- [x] `jp_learning_tool/lib/features/tutor/widgets/correction_card.dart` & `tutor_screen.dart` -- Xây dựng `CorrectionCard` và `TutorScreen` (bong bóng hội thoại, dòng `reading` hiragana, `translation_vi`, nhãn "Tutor (AI)", thẻ lỗi + nút thử lại, nút "Bắt đầu lại", ô nhập + gửi chừa sẵn slot cho `S5`).
- [x] `jp_learning_tool/lib/features/curriculum/lesson_detail_screen.dart`, `home_screen.dart`, `main.dart` -- Gắn nút "Luyện với Tutor" có cờ `TUTOR_ENABLED` cho bài `ja` N5/N4 và nối `TutorRepository` + `SupabaseTutorGateway`.
- [x] `jp_learning_tool/test/tutor/tutor_controller_and_screen_test.dart` -- Viết widget & controller test kiểm chứng `REQ-08`, `REQ-09`, `REQ-09a`, `REQ-10`, `REQ-10a` (dùng `mocktail` cho `TutorGateway` và test hook `JapaneseTtsService`).

**Acceptance Criteria:**
- REQ-08: WHEN `TUTOR_ENABLED=true` và bài học là `ja` N5/N4, `LessonDetailScreen` shall hiển thị nút "Luyện với Tutor" và ẩn nút khi cờ tắt hoặc bài `en`.
- REQ-09: WHEN người học gửi câu tra cứu, kịch bản hoặc tự do trong `TutorScreen`, `TutorController` shall lưu lượt vào Drift, hiển thị `reading`/`translation_vi`/`CorrectionCard` + nhãn "Tutor (AI)" và đọc `reply_ja` qua `JapaneseTtsService`.
- REQ-10: WHEN gặp lỗi offline/`401`/`502`/thiếu TTS, `TutorScreen` shall hiển thị thông báo tiếng Việt + nút thử lại giữ nguyên `client_turn_id` mà không chặn `lookup`/`script` hoặc `LessonDetailScreen`.

## Implementation Notes

- 2026-12-22: Đã triển khai `TutorController`, `CorrectionCard`, `TutorScreen`, gắn nút "Luyện với Tutor" với cờ `TUTOR_ENABLED` trên `LessonDetailScreen`, nối từ `main.dart`/`HomeScreen`, và viết widget/controller tests trong `test/tutor/tutor_controller_and_screen_test.dart`. `flutter analyze` không lỗi và `flutter test test/tutor/` đạt 34/34 pass.

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick`): 0 high, 1 medium, 2 low (`patch`).
  - `tutor_controller.dart` (`_speak`, `_speakWithGender`): chưa kiểm `_disposed` trước khi phát TTS sau `await` → **verdict: medium / route: patch**.
  - `tutor_controller.dart` (`speakTurn`): xóa `_ttsNotice = null` nhưng không gọi `_safeNotify()` khi phát lại thành công → **verdict: low / route: patch**.
  - `tutor_controller.dart` (`resetConversation`): bổ sung `|| _isLoading` vào guard → **verdict: low / route: patch**.

## Verification

**Commands:**
- `flutter analyze` (trong `jp_learning_tool/`) -- expected: `No issues found!`
- `flutter test test/tutor/` (trong `jp_learning_tool/`) -- expected: tất cả test đều pass.
