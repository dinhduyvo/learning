---
id: 5
type: story
title: "STT trên máy (SttService, SttModelManager) và kiểm chứng dogfood"
parent: epic-ai-lesson-tutor
covers: [REQ-11, REQ-12, REQ-13, REQ-14]
okrs: [OKR-1, OKR-2, OKR-4, OKR-5]
invariants: [INV-2, INV-3, INV-5]
context:
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
  - jp_learning_tool/pubspec.yaml
  - jp_learning_tool/lib/core/audio/japanese_tts_service.dart
  - jp_learning_tool/lib/core/audio/kaiwa_recorder_service.dart
  - jp_learning_tool/android/app/src/main/AndroidManifest.xml
  - jp_learning_tool/ios/Runner/Info.plist
after: [1, 4]
refined: true
hitl: true
risk: high
---

# STT trên máy (SttService, SttModelManager) và kiểm chứng dogfood

## Description

Tích hợp lớp nhận giọng nói trên máy (`P3b`) theo engine đã chốt từ spike `S1` (`SttEngine`, `SenseVoiceSttEngine` hoặc engine thay thế được duyệt, `OsSttEngine` fallback, `SttService`, `SttModelManager`), nối nút mic + sửa transcript vào `TutorScreen`, bổ sung quyền Android/iOS và hoàn tất giai đoạn dogfood 2–3 tuần (`P4`) để xác nhận `OKR-1..5`, `SC-2..5` và chốt ngưỡng router (`OQ-7`). Tác giả chốt nguồn host model (`OQ-5`) và trực tiếp sử dụng trên máy thật.

## Requirements

- **REQ-11 — Nhận giọng nói trên máy và fallback OS STT:** WHEN người học bấm mic trong `TutorScreen`, `SttService` phải dừng `JapaneseTtsService` và audio đang phát trước khi thu âm, chạy engine đã chốt từ `S1` (mặc định `SenseVoiceSttEngine` thu stream PCM16 16 kHz mono trong bộ nhớ và giải mã trên `Isolate`, không ghi file audio và không gửi audio ra ngoài — `INV-2`), tự động chuyển sang `OsSttEngine` (`ja-JP`) khi model chưa sẵn sàng hoặc lỗi, và đổ kết quả vào ô transcript cho người học sửa trước khi gửi.
- **REQ-12 — Tải, xác thực SHA-256 và xóa model STT (`OQ-3`, `R-2`):** WHEN người học mở `TutorScreen` lần đầu mà chưa có model STT cục bộ, `SttModelManager` phải tải model về thư mục application support có hiển thị banner tiến độ ("Đang tải model nhận giọng nói (x %)") trong khi vẫn dùng `OsSttEngine`, kiểm tra SHA-256, đổi tên nguyên tử, lưu `stt_model_version` trong `AppMetadata`, và cung cấp tùy chọn xóa model trong cài đặt.
- **REQ-13 — Phục hồi lỗi tải model và từ chối quyền mic (`INV-3`):** IF tải model thất bại, SHA-256 không khớp hoặc người học từ chối quyền microphone/nhận giọng nói, THEN ứng dụng phải xóa file tạm, giữ `OsSttEngine` (cho phép bấm tải lại thủ công) hoặc cho gõ trực tiếp vào ô transcript (`source = 'typed'`) mà không làm lỗi màn hình.
- **REQ-13a — Quyền hệ điều hành cho STT:** Ứng dụng phải khai báo đủ quyền Android (`RECORD_AUDIO` và `<queries>` cho `RecognitionService`) và iOS (`NSSpeechRecognitionUsageDescription`).
- **REQ-14 (OKR-1, OKR-2, OKR-4, OKR-5) — Kiểm chứng dogfood và chốt ngưỡng (`P4` / `OQ-7`):** WHEN hoàn tất triển khai STT, tác giả sử dụng Tutor cho ít nhất 1 bài học/tuần trong 2–3 tuần (`SC-2`), tổng hợp số đo `OKR-1` (≤ 3 s p90), `OKR-2` (≤ 500 ms), `OKR-4` (0 gọi thừa), `OKR-5` (≤ 2 500 / ≤ 400 token), cập nhật ngưỡng router (`0.90`/`0.50`) hoặc prompt nếu cần, và chạy lại bộ golden eval `S2` nếu có sửa prompt.

## Invariants & Boundaries

- Binding invariants: `INV-2` (Chỉ gửi chữ — PCM chỉ ở RAM rồi hủy), `INV-3` (Tutor không chặn bài học), `INV-5` (Lịch sử chỉ cục bộ).
- Must not change: Không đóng gói file model STT (~230 MB) vào APK/IPA (`OQ-3`); không làm hỏng `KaiwaRecorderService` đang dùng gói `record`.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-11 | Bấm mic khi TTS đang đọc; nói câu tiếng Nhật (1) khi model sẵn sàng, (2) giả lập SenseVoice ném lỗi | TTS dừng ngay; (1) trả `SttResult(text, stt_sensevoice)` từ `Isolate`, không có file audio tạo ra; (2) tự fallback `stt_os`; transcript sửa được trước khi gửi | Unit test `SttService` (test hook) + test trên máy thật |
| REQ-12 | Mở `TutorScreen` lần đầu chưa có model; tải xong; vào cài đặt bấm xóa model | Hiện banner tiến độ + vẫn nói được qua OS STT; sau tải xác thực SHA-256 khớp, ghi `AppMetadata.stt_model_version`; xóa model giải phóng dung lượng sạch | Unit test `SttModelManager` + test trên máy thật |
| REQ-13 | Giả lập SHA-256 sai / rớt mạng lúc tải / từ chối quyền mic | File tạm bị xóa, có nút tải lại, không crash; khi từ chối quyền mic vẫn gõ và gửi bình thường (`source = 'typed'`) | Unit & widget test + manual test |
| REQ-13a | Kiểm tra `AndroidManifest.xml` và `Info.plist` + build Android/iOS | Đủ khai báo `RECORD_AUDIO`, `<queries>` `RecognitionService` và `NSSpeechRecognitionUsageDescription` | Static check + build test |
| REQ-14 (OKR-1..5) | Tổng kết dữ liệu `TutorTurns` và log sau dogfood 2–3 tuần | Đạt `OKR-1` ≤ 3 s p90, `OKR-2` ≤ 500 ms, `OKR-4` = 0 gọi thừa, `OKR-5` trong ngưỡng; ghi nhận quyết định chốt ngưỡng `0.90`/`0.50` vào `epic-ai-lesson-tutor.md` Notes | Dogfood checklist & log review |

Verify: Cài bản build bật `TUTOR_ENABLED=true` lên máy thật, mở Tutor lần đầu quan sát tải model có tiến độ và fallback OS STT, sau khi tải xong bấm mic nói câu tiếng Nhật có lỗi, sửa transcript nếu cần, nghe tutor sửa lỗi và đọc lại, thử xóa model trong cài đặt, rồi hoàn tất checklist dogfood 2–3 tuần.

## References

- parent — _bmad-output/epic-ai-lesson-tutor/epic-ai-lesson-tutor.md, section Requirements
- architecture — _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md, sections Proposed solution, Integration and data flows, Rollout and risks, Open questions

## Notes

- Risk reason (high): Tích hợp FFI native (`sherpa_onnx` trên `Isolate`), tải file lớn (~230 MB) và tương tác phần cứng mic/audio dễ phát sinh crash hoặc giữ tài nguyên trên máy thật (`R-2`). Kiểm tra bổ sung: kiểm tra lặp 10 lượt mic + TTS liên tiếp và chuyển qua lại `KaiwaSheet` để chắc chắn không khóa mic hay rò rỉ bộ nhớ.
- HITL step: Tác giả chốt nguồn tải model STT (`OQ-5`: GitHub release `k2-fsa/sherpa-onnx` hay Supabase Storage) trước khi code `SttModelManager`, và thực hiện dogfood 2–3 tuần (`P4`) trên máy thật để chốt `OQ-7`.
- Open question: **OQ-5:** URL tải model và xác nhận giấy phép phân phối cần tác giả chốt trước khi triển khai `SttModelManager`.
- Open question: **OQ-7:** Ngưỡng router `0.90`/`0.50` và tiêu chí độ trễ/chất lượng sẽ được chốt lại sau giai đoạn dogfood này.
- Assumption: [ASSUMPTION: Nếu spike `S1` quyết định đổi từ SenseVoice sang `whisper.cpp` hoặc OS STT, `S5` sẽ được cập nhật lại qua `REPLAN` để triển khai đúng engine đã chọn trên cùng interface `SttEngine`.]
