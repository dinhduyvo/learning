---
id: 4
type: story
title: "Màn hình TutorScreen, luồng hội thoại chữ + TTS và cờ tính năng"
parent: epic-ai-lesson-tutor
covers: [REQ-08, REQ-09, REQ-10]
okrs: [OKR-1, OKR-2]
invariants: [INV-2, INV-3, INV-4, INV-5]
context:
  - _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md
  - jp_learning_tool/lib/features/curriculum/lesson_detail_screen.dart
  - jp_learning_tool/lib/features/curriculum/widgets/kaiwa_sheet.dart
  - jp_learning_tool/lib/core/audio/japanese_tts_service.dart
after: [3]
refined: true
hitl: false
risk: medium
---

# Màn hình TutorScreen, luồng hội thoại chữ + TTS và cờ tính năng

## Description

Hoàn thiện lát cắt giao diện và điều phối hội thoại dọc đầu cuối (`P3a`) không phụ thuộc STT: thêm nút "Luyện với Tutor" có cờ `--dart-define=TUTOR_ENABLED=true` trên `LessonDetailScreen`, xây dựng `TutorScreen` và `TutorController` hỗ trợ hội thoại kịch bản kaiwa + hỏi tự do bằng chữ, hiển thị `reading`, `translation_vi`, `CorrectionCard`, đọc `JapaneseTtsService`, xử lý lỗi/offline an toàn và ghi log đo độ trễ `OKR-1`/`OKR-2`.

## Requirements

- **REQ-08 — Điểm vào Tutor có cờ tính năng:** WHEN `--dart-define=TUTOR_ENABLED=true` và bài học có `language == 'ja'` cấp N5 hoặc N4, `LessonDetailScreen` phải hiển thị nút "Luyện với Tutor"; IF cờ tắt hoặc bài là tiếng Anh B1/B2, THEN nút phải bị ẩn.
- **REQ-09 — Luồng hội thoại kịch bản và tự do:** WHEN mở `TutorScreen`, `TutorController` phải khởi tạo hoặc khôi phục `TutorSession` từ Drift (mặc định người học nhận vai nhân vật nói thứ hai trong `KaiwaLines`, tutor đọc lời nhân vật còn lại bằng `speakWithGender`), cho phép gõ/sửa câu gửi đi và chuyển sang hội thoại tự do khi hết kịch bản hoặc khi người học hỏi tự do (`OQ-4`).
- **REQ-09a — Hiển thị phản hồi có cấu trúc và TTS:** WHEN nhận phản hồi hợp lệ (`lookup`, `script` hoặc `ai`), `TutorScreen` phải hiển thị bong bóng trả lời có dòng `reading` hiragana bên dưới, `translation_vi`, `CorrectionCard` (câu sai, câu đúng, giải thích tiếng Việt khi `corrections` khác rỗng), gắn nhãn "Tutor (AI)" cho lượt `source == 'ai'`, đọc `reply_ja` qua `JapaneseTtsService` và hỗ trợ nút "Bắt đầu lại" xóa lượt trong session.
- **REQ-10 — Xử lý lỗi mạng/API/TTS không chặn bài học (`INV-3`):** IF người học gửi lượt `ai` khi offline, hết phiên `401`, lỗi `429`/`502`/`504`, hoặc thiếu giọng TTS tiếng Nhật, THEN `TutorScreen` phải lưu lượt lỗi (`source = 'error'`), hiển thị thông báo tiếng Việt kèm nút thử lại (dùng lại `client_turn_id`) hoặc nhắc đăng nhập lại (401) mà vẫn giữ `lookup`/`script` chạy bình thường và không ảnh hưởng `LessonDetailScreen`.
- **REQ-10a (OKR-1, OKR-2) — Ghi log đo độ trễ cục bộ:** WHEN một lượt hội thoại hoàn tất đến lúc TTS bắt đầu đọc, `TutorController` phải ghi `debugPrint` thời gian router, gọi Edge Function và tổng độ trễ đến TTS để đo `OKR-1` và `OKR-2`, đồng thời lưu `source`, `inputTokens`, `outputTokens` vào `TutorTurns`.

## Invariants & Boundaries

- Binding invariants: `INV-2` (Chỉ gửi chữ), `INV-3` (Tutor không chặn bài học), `INV-4` (Đầu ra AI có cấu trúc), `INV-5` (Lịch sử chỉ cục bộ).
- Must not change: `KaiwaSheet` hiện có và các tab học từ vựng/ngữ pháp/kanji/đọc hiểu trên `LessonDetailScreen` giữ nguyên hành vi.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-08 | Mở `LessonDetailScreen` cho bài N5 với `TUTOR_ENABLED=true` vs `false`, và bài tiếng Anh B1 với `true` | Chỉ bài `ja` N5/N4 khi bật cờ mới hiện nút "Luyện với Tutor" | Widget test |
| REQ-09 / REQ-09a | Gửi 1 câu tra cứu, 1 câu khớp kịch bản và 1 câu sai ngữ pháp qua `TutorController` (mock gateway + test hook `JapaneseTtsService`) | Lượt lưu vào Drift; lượt AI có nhãn "Tutor (AI)", dòng `reading`, `translation_vi` và `CorrectionCard`; TTS được gọi với `reply_ja`; bấm "Bắt đầu lại" xóa lượt | Widget & controller test |
| REQ-10 (INV-3) | Giả lập offline, HTTP `401`, HTTP `502` và thiếu giọng TTS `ja` | Hiện đúng thông báo lỗi và nút retry dùng lại cùng `client_turn_id`; `lookup`/`script` vẫn chạy khi offline; quay lại `LessonDetailScreen` bình thường | Widget & controller test |
| REQ-10a (OKR-1, OKR-2) | Chạy 1 lượt local và 1 lượt AI thật trên app | Log `debugPrint` in đủ mốc thời gian (local ≤ 500 ms, AI đến TTS ≤ 3 s) và `TutorTurns` ghi đủ `source` + token | Manual / integration check |

Verify: Chạy app với `--dart-define=TUTOR_ENABLED=true`, mở một bài N5, bấm "Luyện với Tutor", gửi câu tra cứu local, câu kịch bản và câu tự do có lỗi: thấy thẻ sửa lỗi, nghe TTS đọc, thử tắt mạng thấy thông báo lỗi kèm nút retry rồi bấm "Bắt đầu lại" sạch lịch sử.

## References

- parent — _bmad-output/epic-ai-lesson-tutor/epic-ai-lesson-tutor.md, section Requirements
- architecture — _bmad-output/epic-ai-lesson-tutor/solution-design-ai-lesson-tutor/solution-design-ai-lesson-tutor.md, sections Proposed solution, Integration and data flows, Operational and security posture, Rollout and risks

## Notes

- Assumption: [ASSUMPTION: `reading` hiển thị thành một dòng hiragana dưới câu trả lời thay vì furigana gắn từng chữ kanji, và người học mặc định nhận vai nhân vật nói thứ hai trong `KaiwaLines` theo mục Assumptions của solution design.]
- Assumption: [ASSUMPTION: Ô nhập chữ + nút gửi trong `TutorScreen` được thiết kế sẵn chỗ gắn nút mic và banner tải model để `S5` lắp ghép không phải viết lại layout.]
