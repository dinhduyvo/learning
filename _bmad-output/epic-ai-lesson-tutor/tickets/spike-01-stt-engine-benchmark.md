---
id: 1
type: spike
title: "Spike đánh giá engine STT tiếng Nhật trên máy thật (OQ-1)"
parent: epic-ai-lesson-tutor
covers: [REQ-01]
okrs: [OKR-3]
invariants: [INV-2]
context:
  - _bmad-output/brief-ai-lesson-tutor/brief-ai-lesson-tutor.md
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
  - jp_learning_tool/pubspec.yaml
  - jp_learning_tool/lib/core/audio/kaiwa_recorder_service.dart
after: []
refined: true
hitl: true
risk: high
---

# Spike đánh giá engine STT tiếng Nhật trên máy thật (OQ-1)

## Description

Giải quyết câu hỏi mở `OQ-1` về việc chọn engine STT trên máy (`sherpa_onnx` SenseVoice int8, `whisper.cpp` base/small, hay `speech_to_text` của OS) sao cho giữ nguyên lỗi ngữ pháp/từ vựng mà người học cố ý nói sai thay vì tự động sửa thành câu đúng (`R-1`, `SC-1`, `OKR-3`). Kết quả spike này chặn toàn bộ lộ trình xây dựng (`S2` theo cổng `P0 → P1` và trực tiếp chặn `S5` triển khai `SttService`). Tác giả trực tiếp đọc bộ mẫu trên máy thật và ký duyệt quyết định chọn engine.

## Approach

1. Chuẩn bị bộ dữ liệu gồm 20 câu cố ý nói sai (trợ từ, chia động từ, dùng sai từ) và 20 câu đúng lấy từ bài N5/N4.
2. Dựng màn hình thử nghiệm độc lập (không merge vào luồng học chính) chạy 3 engine: SenseVoice int8, whisper.cpp (base/small) và OS STT.
3. Ghi âm và giải mã toàn bộ 40 câu trên máy thật của tác giả, đảm bảo audio không rời khỏi máy (`INV-2`).
4. Đo 4 chỉ số cho từng engine: tỷ lệ giữ lỗi (`OKR-3`), CER trên 20 câu đúng, độ trễ giải mã câu ~5 s và dung lượng model.
5. Đối chiếu tiêu chí qua cổng (`OKR-3` ≥ 70 % Passable / ≥ 85 % Good, CER ≤ 15 %, giải mã ≤ 1 s) trong khung thời gian 0.5–1 ngày.
6. Ghi decision record ngắn chốt engine chính (hoặc phương án cập nhật thiết kế nếu SenseVoice không đạt) để tác giả xác nhận.

## Acceptance Criteria

1. **Bảng so sánh 3 ứng viên (REQ-01, OKR-3):** Ghi đầy đủ 4 chỉ số (`OKR-3`, CER câu đúng, độ trễ giải mã, dung lượng model) cho SenseVoice int8, whisper.cpp và OS STT trên cùng 40 câu N5/N4.
   Verify: `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` chứa bảng số liệu đầy đủ và danh sách 40 câu thử nghiệm.
2. **Prototype chạy trên máy thật (INV-2):** Chạy giải mã 3 engine trên máy thật của tác giả mà không gửi audio ra mạng ngoài.
   Verify: Log kết quả chạy trên thiết bị thật đính kèm trong `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` và mã thử nghiệm tách biệt khỏi nhánh chính.
3. **Decision record có tiêu chí qua cổng (OQ-1, OQ-7):** Ghi rõ engine được chọn, lý do, tiêu chí đạt/không đạt và mọi điều chỉnh cần thiết cho `S5` (nếu đổi khỏi SenseVoice).
   Verify: `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` ghi rõ quyết định để `S2` và `S5` dẫn chiếu.
4. **Xác nhận của chủ dự án (HITL):** Tác giả xem bảng đo và xác nhận đồng ý đi tiếp sang `S2` và `S5`.
   Verify: Dòng `Decision:` có ngày được ghi vào mục Notes của `epic-ai-lesson-tutor.md` và `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md`.

## References

- parent — _bmad-output/epic-ai-lesson-tutor/epic-ai-lesson-tutor.md, section Requirements
- brief — _bmad-output/brief-ai-lesson-tutor/brief-ai-lesson-tutor.md, sections Success criteria, Open questions
- architecture — _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md, sections Options considered, Rollout and risks, Open questions

## Notes

- Risk reason (high): Nếu chọn sai engine STT tự sửa câu sai của người học (`R-1`), tính năng sửa lỗi cốt lõi (`SC-3`) mất tác dụng. Kiểm tra bổ sung: kiểm tra trực tiếp ít nhất 5 câu sai trợ từ `は/が` và `に/で` trong transcript thô.
- Assumption: [ASSUMPTION: File kết quả spike được đặt tại `_bmad-output/epic-ai-lesson-tutor/decision-stt-spike.md` và không sửa đổi mã nguồn ứng dụng chính trong `jp_learning_tool/lib/`.]
- Open question: **OQ-7:** Các ngưỡng tiêu chí qua cổng (`OKR-3` ≥ 70 %, CER ≤ 15 %, giải mã ≤ 1 s) là giả định ban đầu và sẽ được xác nhận hoặc điều chỉnh trong decision record sau khi có số đo thực tế.
