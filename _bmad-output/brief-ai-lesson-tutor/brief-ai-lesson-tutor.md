---
title: "AI Tutor theo bài học (local-first, Gemini khi cần)"
template: brief
label: "Product Brief"
version: 1.4.0
status: draft
created: "2026-12-22"
updated: "2026-12-22"
mode: fast
handoff: "Winston (solution design) → Sofia (epic + stories), recommended defaults, headless"
stakes: personal
sources:
  - jp_learning_tool/pubspec.yaml
  - jp_learning_tool/lib/core/audio/kaiwa_recorder_service.dart
  - jp_learning_tool/lib/core/audio/japanese_tts_service.dart
  - jp_learning_tool/lib/features/curriculum/widgets/kaiwa_sheet.dart
---

# AI Tutor theo bài học (local-first, Gemini khi cần)

## Executive summary

Thêm một AI tutor vào từng bài học của `jp_learning_tool`. Tutor trò chuyện với người học bằng giọng nói về đúng nội dung bài đang học (từ vựng, ngữ pháp, kaiwa) và sửa lỗi ngữ pháp, từ vựng ngay trong lúc nói chuyện.

Mọi việc máy làm được thì làm trên máy: nhận giọng nói thành chữ, đọc câu trả lời, tra cứu dữ liệu bài học, so câu với kịch bản kaiwa. Gemini chỉ được gọi khi cần hiểu và trả lời câu tự do, và chỉ nhận chữ (không nhận audio), kèm một gói ngữ cảnh bài học được thu gọn. Nhờ vậy mỗi lượt hỏi chỉ tốn ít token, mà vẫn có một người nói chuyện thật thay vì chỉ lặp lại kịch bản.

Bản đầu chỉ dành cho chính tác giả dùng. Kiến trúc vẫn đi qua backend (Supabase Edge Function) ngay từ đầu, để sau này mở cho người khác dùng mà không phải làm lại.

## Problem

Hiện app có Kaiwa Roleplay: người học đọc theo kịch bản, ghi âm lại rồi tự nghe. App không phản hồi lại, không có cách nói khác kịch bản, và không ai chỉ ra câu vừa nói sai ngữ pháp hay dùng sai từ ở đâu. Người học có kiến thức của bài nhưng không có chỗ để dùng thử kiến thức đó trong một cuộc hội thoại thật.

Gọi thẳng một LLM giọng nói (ví dụ Live API, gửi audio) thì làm được, nhưng tốn hơn gửi chữ rất nhiều lần, và tốn cả ở những bước máy tự làm được.

## Solution

Trong mỗi bài học có thêm nút **"Luyện với Tutor"**. Một luồng hội thoại diễn ra như sau:

```mermaid
flowchart LR
  A["Người học nói"] --> B["STT trên máy → chữ"]
  B --> C["Hiện transcript, cho sửa nhanh"]
  C --> D{"Bộ định tuyến trên máy"}
  D -->|"Tra từ / ngữ pháp / kanji"| E["Trả lời từ Drift DB"]
  D -->|"Khớp câu kịch bản kaiwa"| F["So khớp kana trên máy"]
  D -->|"Câu tự do / cần sửa lỗi"| G["Edge Function → Gemini (chỉ chữ)"]
  G --> H["JSON: trả lời + lỗi sai + gợi ý"]
  E --> I["Hiển thị + flutter_tts đọc"]
  F --> I
  H --> I
```

Phân chia local và AI:

| Việc | Ở đâu | Cách làm |
|---|---|---|
| **LOC-1 — Nhận giọng nói** | Máy | `sherpa_onnx` + SenseVoice (offline, nhanh, có VAD); `speech_to_text` của OS làm phương án dự phòng. [ASSUMPTION: SenseVoice cho transcript sát lời người học hơn, vì model không tự sửa câu nhiều như Whisper hay OS; cần spike để xác nhận] |
| **LOC-2 — Đọc câu trả lời** | Máy | `flutter_tts` (đã có) |
| **LOC-3 — Tra cứu bài học** | Máy | Truy vấn Drift DB: từ vựng, ngữ pháp, kanji của bài |
| **LOC-4 — Chấm câu kịch bản** | Máy | Chuẩn hóa về kana rồi so gần đúng với câu kaiwa mẫu |
| **LOC-5 — Định tuyến** | Máy | Dùng luật để quyết định có cần gọi AI hay không |
| **LOC-6 — Bộ nhớ hội thoại** | Máy | Lưu trong Drift; chỉ gửi N lượt gần nhất kèm bản tóm tắt ngắn |
| **AI-1 — Hội thoại và sửa lỗi** | Gemini | Chỉ gửi chữ, dùng model `gemini-4-hydrogen`, ép đầu ra theo JSON schema, đặt `maxOutputTokens` |

Gói gửi lên Gemini mỗi lượt gồm: system prompt cố định (vai tutor, trình độ N5/N4, quy tắc sửa lỗi), danh sách từ vựng và mẫu ngữ pháp của bài ở dạng thu gọn, các lượt hội thoại gần nhất và câu mới của người học. Đầu ra gồm `reply_ja`, `reading`, `translation_vi` và `corrections[]` (câu sai, câu đúng, giải thích ngắn).

## What makes it different

- So với Kaiwa Roleplay hiện có: tutor trả lời lại thật và sửa lỗi, không chỉ ghi âm để tự nghe.
- So với chatbot chung như Gemini app hay ChatGPT voice: tutor bám đúng từ vựng và ngữ pháp của bài đang học, không vượt trình độ, và lỗi được hiển thị có cấu trúc.
- So với gửi audio lên LLM: STT, TTS và tra cứu đều làm trên máy, chỉ gửi chữ, nên mỗi lượt rẻ hơn nhiều lần.

## Who it serves

Tác giả app là người Việt học tiếng Nhật trình độ N5–N4, học theo từng bài trong app. Họ muốn sau mỗi bài được nói thử bằng chính từ và mẫu câu vừa học với một người đối thoại kiên nhẫn, được chỉ ra chỗ sai và giải thích bằng tiếng Việt.

Về sau: người học khác dùng app, có thể học cả tiếng Anh vì app có khóa B1/B2.

## Success criteria

- **SC-1 — Transcript dùng được:** spike STT cho thấy engine được chọn giữ lại phần lớn lỗi người học cố ý nói sai, ví dụ trợ từ hoặc chia động từ, thay vì tự sửa thành câu đúng. [ASSUMPTION: ngưỡng cụ thể sẽ chốt sau spike]
- **SC-2 — Có tutor là thấy khác:** tác giả tự dùng tutor cho ít nhất một bài mỗi tuần trong vài tuần đầu. [ASSUMPTION]
- **SC-3 — Lỗi được bắt:** khi người học nói sai ngữ pháp hoặc từ vựng của bài, tutor chỉ ra lỗi và đưa câu đúng.
- **SC-4 — Không gọi AI thừa:** câu hỏi tra cứu và câu khớp kịch bản được trả lời mà không gọi Gemini.
- **SC-5 — Độ trễ chấp nhận được:** thời gian từ lúc ngừng nói đến lúc tutor bắt đầu đọc không làm đứt mạch hội thoại. [ASSUMPTION: khoảng ≤ 3 giây]

## Scope

**Trong v1**
- Màn hình Tutor gắn với từng bài học tiếng Nhật N5/N4.
- STT trên máy (sherpa-onnx SenseVoice, dự phòng bằng OS STT), cho sửa transcript trước khi gửi.
- Bộ định tuyến bằng luật, tra cứu Drift DB và so khớp câu kaiwa.
- Supabase Edge Function giữ Gemini key và gọi model `gemini-4-hydrogen` với JSON schema.
- Hiển thị câu trả lời có furigana, bản dịch tiếng Việt, thẻ lỗi sai; đọc câu trả lời bằng `flutter_tts`.
- Lưu lịch sử hội thoại theo bài học trên máy.

**Ngoài v1**
- Chấm phát âm (mục tiêu c), vì cần một hướng kỹ thuật khác.
- Gửi audio lên AI, dùng Gemini Live hoặc voice-to-voice.
- Quản lý quota, gói trả phí, giới hạn theo từng user (tác giả đã đặt hạn mức ở phía API).
- Tutor cho khóa tiếng Anh.
- LLM chạy trên máy (Gemini Nano), vì chỉ hỗ trợ một số máy.

## Vision

Khi mở cho nhiều người dùng: thêm giới hạn theo user ở Edge Function, cho tutor đọc lịch sử SRS để ưu tiên luyện những từ người học hay quên, mở rộng sang khóa tiếng Anh, và có thể thêm chấm phát âm như một module riêng.

## Open questions

- **OQ-1 — Chọn STT:** sherpa-onnx SenseVoice, Whisper (whisper.cpp) hay OS STT? Cách quyết: spike khoảng 20 câu cố ý nói sai và 20 câu đúng, đo trên máy thật của tác giả. Làm trước khi build.
- **OQ-2 — Model và giá:** *Đã chốt model:* `gemini-4-hydrogen` (đặt qua secret `GEMINI_MODEL`). Đơn giá token chính thức của `gemini-4-hydrogen` cần kiểm tra lại trên trang giá Google nếu cần ước lượng chi phí chính xác.
- **OQ-3 — Dung lượng model STT:** *Đã chốt (theo đề xuất):* tải model về khi mở Tutor lần đầu, không đóng gói vào APK; dùng OS STT trong lúc model chưa tải xong.
- **OQ-4 — Chế độ hội thoại:** *Đã chốt (theo đề xuất):* cả hai. Mặc định tutor dẫn dắt theo tình huống của bài, người học có thể hỏi tự do bất cứ lúc nào.
