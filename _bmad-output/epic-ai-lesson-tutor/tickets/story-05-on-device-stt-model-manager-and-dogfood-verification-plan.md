---
title: 'STT trên máy (SttService, SttModelManager) và kiểm chứng dogfood'
type: feature
ticket: '5'
created: '2026-12-22'
status: built
baseline_revision: '617fb43d90ab77f0beadd82c8e6b81400bd67aed'
route: full
route_source: auto
risk: high
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
  - jp_learning_tool/pubspec.yaml
  - jp_learning_tool/lib/core/audio/japanese_tts_service.dart
  - jp_learning_tool/lib/core/audio/kaiwa_recorder_service.dart
  - jp_learning_tool/android/app/src/main/AndroidManifest.xml
  - jp_learning_tool/ios/Runner/Info.plist
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-11, REQ-12, REQ-13, REQ-13a, REQ-14, INV-2, INV-3, INV-5, OKR-1, OKR-2, OKR-4, OKR-5

**Problem:** `TutorScreen` mới hỗ trợ nhập chữ; chưa có lớp STT trên máy (`sherpa_onnx` SenseVoice int8 + fallback `speech_to_text` OS), quản lý tải/xác thực SHA-256/xóa model (`SttModelManager`), nút mic + sửa transcript trên UI và khai báo quyền Android/iOS.

**Approach:** Bổ sung `sherpa_onnx`, `speech_to_text`, `crypto`, `http`, `archive` vào `pubspec.yaml`; triển khai `SttEngine`, `SenseVoiceSttEngine` (stream PCM16 16 kHz trong RAM, giải mã trên `Isolate`), `OsSttEngine`, `SttService`, `SttModelManager`; nối nút mic, banner tiến độ tải model vào `TutorScreen` và nút xóa model vào `_ProfileSettingsSheet` (`home_screen.dart`); cập nhật `AndroidManifest.xml` & `Info.plist`; viết unit/widget test và để sẵn checklist dogfood P4 (`OQ-7`).

## Boundaries & Constraints

**Always:**
- **INV-2 — Chỉ gửi chữ:** `SenseVoiceSttEngine` thu PCM16 16 kHz mono trong bộ nhớ (`List<int>`/`Uint8List`) và giải mã trên `Isolate`, tuyệt đối không ghi file audio hay gửi audio ra mạng.
- **INV-3 — Tutor không chặn bài học:** Tải model lỗi, sai SHA-256 hoặc từ chối quyền mic chỉ xóa file tạm, giữ `OsSttEngine` hoặc cho gõ tay (`source = 'typed'`).
- **INV-5 — Lịch sử chỉ cục bộ:** Giữ nguyên cơ chế không sync của `TutorSessions`/`TutorTurns`.
- Dừng `JapaneseTtsService` trước khi bắt đầu thu âm; không đóng gói model (~230 MB) vào APK/IPA (`OQ-3`).

**Never:**
- Không làm hỏng `KaiwaRecorderService` đang dùng gói `record`.
- Không tự ý chạy `git commit` hoặc `git push`.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-11 | Thu âm & fallback STT | Bấm mic khi TTS đang đọc: (1) model sẵn sàng; (2) SenseVoice lỗi | Dừng TTS; (1) trả `SttResult(text, 'stt_sensevoice')`; (2) fallback trả `stt_os`; đổ vào ô sửa transcript | Nếu cả hai lỗi, giữ ô gõ tay (`typed`) |
| REQ-12 | Tải, SHA-256 & xóa model | Mở Tutor lần đầu chưa có model → tải xong → xóa trong cài đặt | Hiện banner tiến độ + vẫn dùng `OsSttEngine`; kiểm SHA-256, đổi tên nguyên tử, lưu `AppMetadata.stt_model_version`; xóa giải phóng file & metadata | Không đóng gói model trong APK |
| REQ-13 | Lỗi tải / SHA-256 sai / từ chối mic | SHA-256 sai, rớt mạng, hoặc từ chối quyền mic | Xóa file tạm `.part`, hiện nút tải lại thủ công, không crash; từ chối mic vẫn gõ gửi được | Không chặn màn hình |
| REQ-13a | Quyền Android & iOS | Kiểm tra `AndroidManifest.xml` và `Info.plist` | Có `RECORD_AUDIO`, `<queries>` `RecognitionService` và `NSSpeechRecognitionUsageDescription` | Đạt static check |

</frozen-after-approval>

## Code Map

- `jp_learning_tool/pubspec.yaml` -- Thêm `sherpa_onnx: ^2.0.4`, `speech_to_text: ^7.5.0`, `crypto: ^3.0.8`, `http: ^1.7.0`, `archive: ^4.7.1`.
- `jp_learning_tool/android/app/src/main/AndroidManifest.xml` -- Thêm `<queries>` cho `android.speech.RecognitionService` (`RECORD_AUDIO` đã có).
- `jp_learning_tool/ios/Runner/Info.plist` -- Thêm `NSSpeechRecognitionUsageDescription`.
- `jp_learning_tool/lib/core/stt/` -- Thư mục mới: `stt_engine.dart`, `sense_voice_stt_engine.dart`, `os_stt_engine.dart`, `stt_service.dart`, `stt_model_manager.dart`.
- `jp_learning_tool/lib/features/tutor/tutor_controller.dart` & `tutor_screen.dart` -- Tích hợp `SttService` & `SttModelManager` vào `topBannerSlot` và `trailingMicSlot`, cho sửa transcript trước khi gửi và giữ `source` (`stt_sensevoice` / `stt_os` / `typed`).
- `jp_learning_tool/lib/features/curriculum/home_screen.dart` -- Thêm mục "Xóa model nhận giọng nói" trong `_ProfileSettingsSheet` (lines 2132–2290).

## Tasks & Acceptance

**Execution:**
- [x] `jp_learning_tool/pubspec.yaml`, `AndroidManifest.xml`, `Info.plist` -- Thêm dependencies STT (`sherpa_onnx`, `speech_to_text`, `crypto`, `http`, `archive`) và khai báo quyền `RecognitionService` / `NSSpeechRecognitionUsageDescription` (`REQ-13a`).
- [x] `jp_learning_tool/lib/core/stt/stt_model_manager.dart` -- Cài đặt `SttModelManager` (tải model từ `SttModelSpec` có tiến độ, kiểm SHA-256, giải nén/đổi tên nguyên tử, lưu `AppMetadata.stt_model_version`, xóa file tạm khi lỗi, `deleteModel()`, hỗ trợ test hook).
- [x] `jp_learning_tool/lib/core/stt/stt_engine.dart`, `sense_voice_stt_engine.dart`, `os_stt_engine.dart`, `stt_service.dart` -- Cài đặt `SttEngine`, `SenseVoiceSttEngine` (stream PCM16 16 kHz trong RAM + `Isolate`), `OsSttEngine` (`ja-JP`) và `SttService` (dừng TTS trước khi nghe, fallback tự động sang OS STT khi lỗi).
- [x] `jp_learning_tool/lib/features/tutor/tutor_controller.dart`, `tutor_screen.dart`, `home_screen.dart` -- Gắn nút mic + sửa transcript + banner tải model vào `TutorScreen`, giữ `source` chính xác, và thêm nút xóa model trong `_ProfileSettingsSheet`.
- [x] `jp_learning_tool/test/tutor/stt_service_and_model_manager_test.dart` -- Viết unit & widget test cho `SttService` (dừng TTS, `stt_sensevoice`, fallback `stt_os`), `SttModelManager` (tiến độ, SHA-256 khớp/lỗi xóa file tạm, xóa model), quyền mic bị từ chối và `TutorScreen` mic flow.

**Acceptance Criteria:**
- REQ-11: WHEN người học bấm mic, `SttService` shall dừng `JapaneseTtsService`, giải mã qua `SenseVoiceSttEngine` trong `Isolate` (không ghi file audio) hoặc fallback `OsSttEngine` khi lỗi, và đổ kết quả vào ô sửa transcript.
- REQ-12: WHEN mở `TutorScreen` chưa có model, `SttModelManager` shall tải có tiến độ, kiểm SHA-256, ghi `AppMetadata.stt_model_version` và cho phép xóa model trong cài đặt.
- REQ-13: WHEN tải model lỗi, sai SHA-256 hoặc từ chối mic, hệ thống shall xóa file tạm và cho phép dùng `OsSttEngine` hoặc gõ tay (`source = 'typed'`) không crash.

## Implementation Notes

- 2026-12-22: Đã thêm dependencies STT vào `pubspec.yaml`, khai báo quyền Android/iOS (`REQ-13a`), cài đặt `SttModelManager`, `SttEngine`, `SenseVoiceSttEngine` (PCM16 16 kHz trong RAM + `Isolate`), `OsSttEngine`, `SttService`, tích hợp nút mic + sửa transcript + banner tải model vào `TutorScreen`, thêm nút xóa model vào `_ProfileSettingsSheet` (`home_screen.dart`), và viết 11 test mới trong `test/tutor/stt_service_and_model_manager_test.dart`. `flutter analyze` không lỗi và toàn bộ `test/tutor/` + `test/kaiwa_recording_test.dart` (52/52) đều pass. Phần dogfood `REQ-14` (`P4`, 2–3 tuần sử dụng thực tế để chốt `OQ-7` và xác nhận SHA-256 release `OQ-5`) là bước HITL sau build.

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick`): 0 high, 2 medium (`patch`), 1 (`defer` — đã có trong `OQ-5`).
  - `stt_model_manager.dart` (`initialize` vs `ensureDownloaded`): `initialize()` có thể ghi đè `_status = notDownloaded` khi đang tải → **verdict: medium / route: patch**, đã thêm guard `_inFlightDownload != null || _status == SttModelStatus.downloading`.
  - `stt_service.dart` (`_preferOsFallback`): lỗi `stop()` làm khóa vĩnh viễn SenseVoice cho các lượt sau → **verdict: medium / route: patch**, đã bỏ `_preferOsFallback` để mỗi lượt thử SenseVoice nếu sẵn sàng và fallback per-turn.
  - `stt_model_manager.dart` (`_defaultSttModelSha256 == ''`): chưa pin SHA-256 mặc định khi build chưa truyền `--dart-define=STT_MODEL_SHA256` → **route: defer (`OQ-5`)**, cần chốt trước dogfood.

## Design Notes

- `SttModelSpec` mặc định trỏ tới release `k2-fsa/sherpa-onnx` (`sherpa-onnx-sense-voice-zh-en-ja-ko-yue-int8-2024-07-17.tar.bz2`), có thể cấu hình URL/SHA-256 qua `--dart-define` hoặc constructor để chốt trước dogfood (`OQ-5`).

## Verification

**Commands:**
- `flutter analyze` (trong `jp_learning_tool/`) -- expected: `No issues found!`
- `flutter test test/tutor/ test/kaiwa_recording_test.dart` (trong `jp_learning_tool/`) -- expected: tất cả test đều pass, `KaiwaRecorderService` không bị ảnh hưởng.
