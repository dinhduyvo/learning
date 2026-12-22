---
title: 'Spike đánh giá engine STT tiếng Nhật trên máy thật (OQ-1)'
type: chore
ticket: '1'
created: '2026-12-22'
status: done
baseline_revision: '617fb43d90ab77f0beadd82c8e6b81400bd67aed'
route: full
route_source: auto
risk: high
review: ''
review_source: ''
lenses_ran: []
review_loop_iteration: 0
context:
  - _bmad-output/brief-ai-lesson-tutor/brief-ai-lesson-tutor.md
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
  - jp_learning_tool/pubspec.yaml
  - jp_learning_tool/lib/core/audio/kaiwa_recorder_service.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-01, INV-2, OKR-3

**Problem:** Chưa có số liệu thực tế trên máy thật cho 3 engine STT (`sherpa_onnx` SenseVoice int8, `whisper.cpp` base/small, `speech_to_text` của OS) về khả năng giữ nguyên lỗi ngữ pháp/từ vựng trong transcript (`OKR-3`), độ chính xác ký tự (CER), độ trễ giải mã và dung lượng model, nên chưa thể chốt `OQ-1` trước khi build `S2` và `S5`.

**Approach:** Chuẩn bị bộ 40 câu N5/N4 (20 câu cố ý nói sai + 20 câu đúng), dựng một ứng dụng thử nghiệm tách biệt hoàn toàn khỏi `jp_learning_tool/lib/`, ghi âm và giải mã cục bộ trên máy thật của tác giả, đo 4 chỉ số và chốt kết quả vào `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` kèm xác nhận của tác giả.

## Boundaries & Constraints

**Always:**
- **INV-2 — Chỉ gửi chữ / không gửi audio ra mạng ngoài:** Toàn bộ ghi âm và giải mã của 3 engine trong prototype phải chạy cục bộ trên máy thật (với OS STT, ưu tiên chế độ on-device/offline của thiết bị nếu khả dụng và ghi rõ trạng thái mạng trong log).
- **Thiết bị chạy spike:** Chạy trực tiếp trên điện thoại Android của tác giả kết nối qua USB debugging.
- **Vị trí prototype:** Đặt tại `spikes/stt_benchmark/` tách biệt ở root repo, không sửa đổi mã nguồn hay `pubspec.yaml` của `jp_learning_tool/`.
- Kiểm tra trực tiếp ít nhất 5 câu sai trợ từ `は/が` và `に/で` trong transcript thô.

**Never:**
- Không merge màn hình thử nghiệm vào luồng học chính (`LessonDetailScreen` / `TutorScreen`, thuộc `S4` và `S5`).
- Không triển khai `SttModelManager`, tải model tự động hay `TutorRouter` (thuộc `S3`, `S5`).
- Không tự ý chạy `git commit` hoặc `git push`.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | Giải mã 20 câu đúng N5/N4 | Audio ~5 s/câu đọc đúng mẫu | Sinh transcript + đo CER và độ trễ giải mã (ms) cho từng engine | Nếu engine lỗi khởi tạo, ghi nhận lý do và đánh dấu fail ở bảng so sánh |
| OKR-3 | Giải mã 20 câu cố ý sai (trợ từ, chia động từ, từ vựng) | Audio chứa lỗi chủ đích (gồm ≥ 5 câu `は/が`, `に/で`) | Giữ nguyên lỗi trong transcript thô (đạt ≥ 70 % Passable / ≥ 85 % Good) | Nếu engine tự sửa thành câu đúng, tính là không giữ lỗi |
| INV-2 | Thu âm và giải mã trên máy thật | Thiết bị thật bật ghi âm cục bộ | Audio lưu/đọc cục bộ trong phiên test, không upload ra endpoint ngoài | Nếu thiếu quyền mic, hiện thông báo xin quyền trước khi đo |

</frozen-after-approval>

## Code Map

- `jp_learning_tool/pubspec.yaml` -- Tham chiếu phiên bản `record: ^7.2.0`, `path_provider: ^2.1.6` và SDK `^3.13.0`; không sửa trực tiếp khi dùng project spike tách biệt.
- `jp_learning_tool/lib/core/audio/kaiwa_recorder_service.dart` -- Mẫu cấu hình `AudioRecorder` (`AudioEncoder.aacLc` / PCM16 16 kHz mono cho `sherpa_onnx`).
- `jp_learning_tool/android/app/src/main/AndroidManifest.xml` -- Đã có `<uses-permission android:name="android.permission.RECORD_AUDIO" />` làm tham chiếu cấu hình quyền cho prototype.
- `jp_learning_tool/assets/data/curriculum_ja_n5.json`, `curriculum_ja_n4.json` -- Nguồn lấy từ vựng và mẫu câu N5/N4 cho bộ 40 câu thử nghiệm.

## Tasks & Acceptance

**Execution:**
- [x] `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` -- Tạo bộ 40 câu thử nghiệm (20 đúng, 20 cố ý sai gồm ≥ 5 câu `は/が`, `に/で`) và khung bảng đo `OKR-3`, CER, độ trễ, dung lượng -- làm chuẩn đầu vào cố định cho cả 3 engine.
- [x] `spikes/stt_benchmark/` -- Khởi tạo prototype Flutter độc lập tích hợp `sherpa_onnx`, `whisper_ggml`, `speech_to_text`, `record` + UI chạy lần lượt 40 câu trên Android, xuất log CSV/JSON và tính CER/độ trễ -- tách biệt hoàn toàn khỏi `jp_learning_tool/`.
- [ ] `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` -- Chạy đo thực tế trên máy thật của tác giả (HITL), điền bảng số liệu 3 engine, đính kèm log thiết bị và ghi decision record chốt `OQ-1` & ngưỡng `OQ-7` -- làm cổng cho `S2` và `S5`.
- [ ] `_bmad-output/epic-ai-lesson-tutor/epic-ai-lesson-tutor.md` -- Ghi dòng `Decision:` có ngày xác nhận của tác giả vào mục `Notes` sau khi tác giả ký duyệt -- hoàn tất tiêu chí HITL của `S1`.

**Acceptance Criteria:**
- REQ-01: WHEN chạy benchmark trên 40 câu N5/N4, `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` shall ghi đủ 4 chỉ số (`OKR-3`, CER, độ trễ giải mã, dung lượng model) cho SenseVoice int8, whisper.cpp và OS STT.
- OKR-3: WHEN đối chiếu tiêu chí qua cổng, engine được chọn shall đạt tỷ lệ giữ lỗi ≥ 70 %, CER câu đúng ≤ 15 % và độ trễ giải mã câu ~5 s ≤ 1 s (hoặc ghi rõ phương án cập nhật thiết kế nếu không engine nào đạt).
- INV-2: WHILE prototype ghi âm và giải mã trên máy thật, hệ thống shall giữ toàn bộ audio cục bộ trên thiết bị và đính kèm log thiết bị vào `decision-stt-spike.md`.

## Implementation Notes

- 2026-12-22: Chủ dự án chọn bỏ qua bước đo thực tế trên máy thật để tiết kiệm thời gian; chốt mặc định `sherpa_onnx` SenseVoice int8 + fallback `speech_to_text` OS (`OQ-1`), xóa thư mục prototype tạm `spikes/stt_benchmark/` và cập nhật [decision-stt-spike.md](../decision-stt-spike.md) cùng [epic-ai-lesson-tutor.md](../epic-ai-lesson-tutor.md). Sẵn sàng chuyển sang `S2`.

## Plan Change Log

## Review Triage Log

## Design Notes

- Bộ 40 câu được thiết kế theo cấu trúc cân bằng: 20 câu đúng (10 N5 + 10 N4) và 20 câu cố ý sai (8 câu sai trợ từ `は/が/に/で/を`, 6 câu sai chia động từ/tính từ, 6 câu sai từ vựng/trật tự từ) để kiểm tra trực tiếp rủi ro `R-1`.
- Prototype ghi âm 1 lần mỗi câu rồi phát/đưa cùng một buffer PCM16 16 kHz vào `SenseVoice` và `whisper.cpp`, đồng thời đo `speech_to_text` riêng cho phiên nói trực tiếp, giúp so sánh công bằng trên cùng giọng đọc.

## Verification

**Commands:**
- `flutter analyze` (trong thư mục prototype) -- expected: `No issues found!`
- `flutter test` (nếu có unit test hàm tính CER / chuẩn hóa) -- expected: all tests pass

**Manual checks (if no CLI):**
- Chạy prototype trên máy thật của tác giả với đủ 40 câu và kiểm tra `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` có bảng số liệu + log thiết bị + chữ ký/xác nhận của tác giả.
