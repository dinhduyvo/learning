---
title: "Solution Design: AI Tutor theo bài học (local-first, Gemini khi cần)"
template: solution-design
version: 1.0.0
status: final
created: "2026-12-22"
updated: "2026-12-22"
stakes: personal
mode: headless
sources:
  - _bmad-output/brief-ai-lesson-tutor/brief-ai-lesson-tutor.md
  - _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md
  - jp_learning_tool/pubspec.yaml
  - jp_learning_tool/lib/core/audio/japanese_tts_service.dart
  - jp_learning_tool/lib/core/audio/kaiwa_recorder_service.dart
  - jp_learning_tool/lib/core/db/tables.dart
  - jp_learning_tool/lib/core/db/app_database.dart
  - jp_learning_tool/lib/features/curriculum/lesson_detail_screen.dart
  - jp_learning_tool/lib/features/curriculum/widgets/kaiwa_sheet.dart
  - jp_learning_tool/lib/core/sync/sync_service.dart
  - jp_learning_tool/lib/repositories/auth_repository.dart
  - jp_learning_tool/supabase/migrations/
---

# Solution Design: AI Tutor theo bài học (local-first, Gemini khi cần)

## Table of Contents

- [Executive summary](#executive-summary) — quyết định, đánh đổi, chi phí
- [Problem and constraints](#problem-and-constraints) — OKR, bất biến, phạm vi
- [Options considered](#options-considered) — đường AI, STT, nơi giữ key
- [Proposed solution](#proposed-solution) — thành phần, Drift v8, router, Edge Function
- [Integration and data flows](#integration-and-data-flows) — luồng một lượt, hợp đồng `tutor-chat`, lỗi
- [Operational and security posture](#operational-and-security-posture) — key, ranh giới AI, eval
- [Rollout and risks](#rollout-and-risks) — spike STT trước, các phase, rủi ro
- [Cost and effort](#cost-and-effort) — token/lượt, công sức
- [Open questions](#open-questions)
- [Assumptions](#assumptions)

## Executive summary

**Vấn đề:** Kaiwa Roleplay hiện chỉ cho đọc theo kịch bản, ghi âm và tự nghe ([kaiwa_sheet.dart](../../../jp_learning_tool/lib/features/curriculum/widgets/kaiwa_sheet.dart)). Không có người đối thoại, không có ai sửa lỗi. Gửi audio thẳng lên LLM thì làm được nhưng đắt và tốn cả ở các bước máy tự làm được ([brief](../../brief-ai-lesson-tutor/brief-ai-lesson-tutor.md)).

**Thiết kế đề xuất:** Màn hình `TutorScreen` mở từ mỗi bài N5/N4. Mỗi lượt chạy theo chuỗi: STT trên máy (`sherpa_onnx` + SenseVoice, dự phòng `speech_to_text` của OS) → người học sửa transcript → `TutorRouter` trên máy. Router trả lời tra cứu từ Drift và chấm câu kịch bản kaiwa bằng so khớp kana. Chỉ câu tự do mới đi qua Supabase Edge Function `tutor-chat`, function này giữ Gemini key và gọi model `gemini-4-hydrogen`, chỉ gửi chữ, ép JSON schema. Câu trả lời được hiển thị kèm cách đọc, bản dịch tiếng Việt và thẻ lỗi, rồi đọc bằng `JapaneseTtsService` đang có. Lịch sử lưu cục bộ trong 2 bảng Drift mới (schema v7 → v8), không sync.

**Vì sao thắng các phương án khác:** Rẻ hơn Gemini Live/audio nhiều lần. An toàn hơn gọi Gemini thẳng từ app vì key không nằm trong APK. Không thêm vendor như Firebase AI Logic vì app đã có Supabase Auth và JWT. Có người đối thoại thật, khác với chỉ mở rộng Kaiwa Roleplay.

**Đánh đổi chấp nhận:** Lần mở Tutor đầu tiên phải tải model STT khoảng 230 MB *(giả định)*. Router bằng luật sẽ có lúc đẩy nhầm sang AI hoặc giữ nhầm ở máy. Câu tự do cần mạng. Chưa có quota theo user, nhưng đã chừa sẵn chỗ cắm.

**Chi phí:** khoảng \$0.001 mỗi lượt AI, tức dưới \$1/tháng khi một người dùng *(giả định)*. Công sức khoảng 4–5 ngày sau spike STT.

**Quyết định cần:** chủ dự án duyệt để bắt đầu bằng **spike STT (OQ-1)**. Spike phải qua tiêu chí ở [Rollout](#rollout-and-risks) thì mới build tiếp.

## Problem and constraints

### Bối cảnh

- Người dùng duy nhất của v1 là tác giả: người Việt học tiếng Nhật N5/N4, học theo từng bài trong app.
- Dữ liệu bài học (`Lessons`, `VocabItems`, `GrammarPoints`, `KanjiItems`, `KaiwaLines`) chỉ có cục bộ, được seed từ `assets/data/*.json`, và không có trên Supabase ([tables.dart](../../../jp_learning_tool/lib/core/db/tables.dart)). Vì vậy app phải tự dựng ngữ cảnh bài học để gửi đi.
- App đã có: `flutter_tts` qua `JapaneseTtsService` (chọn giọng ja-JP, có test hook), `record` qua `KaiwaRecorderService`, `supabase_flutter` có phiên JWT, Drift `schemaVersion => 7` ([app_database.dart](../../../jp_learning_tool/lib/core/db/app_database.dart)).
- Thiết kế này tuân theo các bất biến của [solution design Supabase sync](../../epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md): **UI local-first (sync INV-1)** và **không có secret trong app (sync INV-3)**.

### Mục tiêu đo được

| ID | Tên | Passable | Good | Nguồn |
|---|---|---|---|---|
| **OKR-1** | **Độ trễ một lượt AI** (từ lúc bấm Gửi đến lúc TTS bắt đầu đọc) | ≤ 3 s p90 | ≤ 2 s p90 | SC-5 |
| **OKR-2** | **Độ trễ một lượt local** (tra cứu hoặc khớp kịch bản) | ≤ 500 ms | ≤ 200 ms | SC-4 |
| **OKR-3** | **Giữ lỗi trong transcript** (spike STT, câu cố ý sai) | ≥ 70 % lỗi còn nguyên | ≥ 85 % | SC-1 *(giả định)* |
| **OKR-4** | **Không gọi AI thừa** (câu tra cứu hoặc khớp kịch bản trong bộ test router) | 0 lần gọi Gemini | 0 lần gọi Gemini | SC-4 |
| **OKR-5** | **Token mỗi lượt AI** | ≤ 2 500 input / ≤ 400 output | ≤ 1 500 / ≤ 300 | brief AI-1 |

### Bất biến

- **INV-1 — Key chỉ ở server:** Gemini API key chỉ nằm trong Supabase secret `GEMINI_API_KEY`. App không bao giờ chứa key này.
- **INV-2 — Chỉ gửi chữ:** App không gửi audio ra khỏi máy. Edge Function chỉ nhận chữ.
- **INV-3 — Tutor không chặn bài học:** Lỗi STT, lỗi mạng hay lỗi Gemini chỉ hiển thị trong `TutorScreen`. Các lỗi này không làm hỏng `LessonDetailScreen` hay luồng học khác (mở rộng sync INV-1).
- **INV-4 — Đầu ra AI có cấu trúc:** `tutor-chat` chỉ trả về JSON hợp lệ theo schema `{reply_ja, reading, translation_vi, corrections[]}`. JSON sai được xem là lỗi, không đưa vào UI.
- **INV-5 — Lịch sử chỉ cục bộ:** Các bảng `TutorSessions` và `TutorTurns` không sync và bị xóa khi logout.

### Phạm vi

- **Trong v1:** `TutorScreen` cho bài `language == 'ja'` cấp N5/N4. STT trên máy có fallback, cho sửa transcript. `TutorRouter`. Edge Function `tutor-chat`. Hiển thị reply, reading, bản dịch và thẻ lỗi. TTS đọc reply. Lịch sử theo bài.
- **Ngoài v1:** chấm phát âm, gửi audio hay Gemini Live, quota theo user (chỉ chừa chỗ cắm), tutor tiếng Anh B1/B2, LLM trên máy, sync lịch sử tutor, streaming câu trả lời.

## Options considered

### 1. Đường đi của phần "hiểu và trả lời"

| Phương án | Điểm mạnh | Chi phí và rủi ro | Hợp OKR/INV |
|---|---|---|---|
| **A. Router trên máy + Gemini chỉ chữ qua Edge Function (chọn)** | Rẻ nhất mỗi lượt. Câu tra cứu và câu kịch bản chạy offline. Prompt nằm ở server nên sửa không cần phát hành app. Dùng lại JWT Supabase. | Phải viết router và bộ chuẩn hóa kana. Thêm một hop mạng (app → Edge → Gemini). | Đạt OKR-1..5, INV-1..5 |
| **B. Gọi Gemini thẳng từ app (key trong `--dart-define`)** | Ít thành phần nhất, độ trễ thấp hơn một hop. | Key nằm trong APK, ai cũng trích ra được. Muốn mở cho người khác thì phải làm lại. | Vi phạm INV-1 và sync INV-3 |
| **C. Gemini Live / gửi audio (voice-to-voice)** | Hội thoại tự nhiên nhất, không cần STT trên máy, có thể nghe được phát âm. | Mỗi lượt đắt hơn nhiều lần. Trả tiền cho cả bước máy tự làm được. Brief đã loại. | Vi phạm INV-2 và OKR-5 |
| **D. Firebase AI Logic (client SDK + App Check)** | Không phải viết backend, key do Google giữ. | Thêm một project Firebase và một SDK song song với Supabase. App Check thêm cấu hình. Quota theo user phải làm ở chỗ khác. | Đạt INV-1, nhưng lệch hạ tầng hiện có |
| **E. Không làm gì / chỉ thêm chấm câu kịch bản local vào Kaiwa Roleplay** | Không tốn tiền, không cần mạng. | Không có câu trả lời tự do, không sửa lỗi ngoài kịch bản. Không giải quyết vấn đề trong brief. | Không đạt SC-3 |

**Chọn A:** chỉ A vừa giữ được key ở server vừa dùng lại hạ tầng Supabase đang chạy. Phương án tốt thứ hai là D. D có lý nếu app chuyển sang Firebase, nhưng hiện app đã dựa hoàn toàn vào Supabase Auth.

### 2. Engine STT (đã chốt hướng, spike để xác nhận — OQ-1)

| Phương án | Điểm mạnh | Chi phí và rủi ro |
|---|---|---|
| **`sherpa_onnx` + SenseVoice (chọn mặc định)** | Offline, nhanh, đa ngôn ngữ có `ja`. *(giả định)* | Model khoảng 230 MB phải tải về. Chạy qua FFI nên phải đẩy sang isolate. |
| **whisper.cpp (Whisper small/base)** | Độ chính xác tiếng Nhật tốt, cộng đồng lớn. | Có xu hướng "làm đẹp" câu, tức sửa luôn lỗi người học. Chậm hơn trên máy yếu. |
| **`speech_to_text` (OS)** | Không phải tải gì, sẵn trên Android và iOS. | Tự sửa câu mạnh. Trên Android thường cần mạng. Làm fallback. |

Interface `SttEngine` giúp đổi engine sau spike mà không chạm vào router hay UI.

## Proposed solution

### Thành phần và ranh giới tin cậy

```mermaid
flowchart LR
  subgraph App["Flutter app (máy người học)"]
    LDS["LessonDetailScreen\nnút 'Luyện với Tutor'"]
    TS["TutorScreen + TutorController"]
    STT["SttService\nSenseVoiceSttEngine | OsSttEngine"]
    MM["SttModelManager\ntải + kiểm SHA-256"]
    RT["TutorRouter\nlookup / script / ai"]
    KN["KanaNormalizer"]
    CB["LessonContextBuilder\n+ TutorSummaryBuilder"]
    REPO["TutorRepository"]
    TTS["JapaneseTtsService (có sẵn)"]
    GW["SupabaseTutorGateway\nfunctions.invoke"]
    DB[("Drift v8\nbài học + TutorSessions/TutorTurns")]
  end
  subgraph Supa["Supabase"]
    EF["Edge Function tutor-chat\nverify JWT, prompt, schema, quota seam"]
    SEC[("Secret GEMINI_API_KEY, GEMINI_MODEL")]
  end
  GEM["Gemini API\n(gemini-4-hydrogen)"]

  LDS --> TS
  TS --> STT
  STT --> MM
  TS --> RT
  RT --> KN
  RT --> DB
  TS --> CB
  CB --> DB
  TS --> REPO
  REPO --> DB
  TS --> TTS
  RT -->|"chỉ khi route = ai"| GW
  GW -->|"HTTPS + JWT, chỉ chữ"| EF
  EF --> SEC
  EF -->|"generateContent, JSON schema"| GEM
```

### Trách nhiệm từng thành phần

| Thành phần | Vị trí *(giả định)* | Trách nhiệm |
|---|---|---|
| `SttEngine` (interface) | `lib/core/stt/` | Gồm `isReady`, `start()`, `stop()` trả về `SttResult(text, engine)`. Có test hook giống `JapaneseTtsService`. |
| `SenseVoiceSttEngine` | `lib/core/stt/` | Thu PCM16 16 kHz mono bằng `record` (stream), giải mã bằng `OfflineRecognizer` của `sherpa_onnx` (`language: 'ja'`) trong một `Isolate`. |
| `OsSttEngine` | `lib/core/stt/` | Dùng `speech_to_text` với `localeId: 'ja-JP'`. Đây là fallback. |
| `SttService` | `lib/core/stt/` | Chọn SenseVoice khi model đã sẵn sàng, nếu không thì dùng OS. Khi SenseVoice báo lỗi thì chuyển sang OS cho lượt đó. Dừng TTS và phát lại audio trước khi nghe. |
| `SttModelManager` | `lib/core/stt/` | Tải model khi mở Tutor lần đầu (OQ-3), có tiến độ, kiểm SHA-256, đổi tên nguyên tử vào thư mục application support. Lưu trạng thái trong `AppMetadata` (`stt_model_version`). |
| `KanaNormalizer` | `lib/features/tutor/logic/` | NFKC, katakana → hiragana, bỏ dấu câu và khoảng trắng. Đổi kanji → kana bằng bảng `word → reading` của từ vựng trong bài. |
| `TutorRouter` | `lib/features/tutor/logic/` | Hàm thuần, xác định, trả về `RouteDecision.lookup / script / ai` kèm dữ liệu. Có unit test đầy đủ. |
| `LessonContextBuilder` | `lib/features/tutor/logic/` | Dựng gói ngữ cảnh thu gọn: tối đa 40 từ, 8 mẫu ngữ pháp, câu kịch bản đang chờ. |
| `TutorSummaryBuilder` | `lib/features/tutor/logic/` | Tạo tóm tắt cục bộ, không dùng AI: các dòng kaiwa đã qua, 3 lỗi lặp nhiều nhất, từ của bài đã dùng. Tối đa 400 ký tự. |
| `TutorRepository` | `lib/repositories/` | CRUD `TutorSessions` và `TutorTurns`, "Bắt đầu lại" (xóa lượt của session). |
| `TutorGateway` / `SupabaseTutorGateway` | `lib/features/tutor/data/` | Gọi `supabase.functions.invoke('tutor-chat')`, timeout 10 s, ánh xạ lỗi. Tách interface để test bằng `mocktail`. |
| `TutorScreen` / `TutorController` | `lib/features/tutor/` | Máy trạng thái của một lượt. Bong bóng hội thoại có reading, `CorrectionCard`, ô sửa transcript, nút mic. |
| `tutor-chat` | `jp_learning_tool/supabase/functions/tutor-chat/index.ts` | Kiểm JWT, kiểm và cắt đầu vào, dựng system prompt, gọi Gemini, kiểm JSON, gọi `checkQuota(userId)` (no-op ở v1). |

### Chế độ hội thoại (OQ-4 đã chốt)

- **Kịch bản (mặc định):** người học nhận vai một nhân vật trong `KaiwaLines` của bài. Mặc định là nhân vật nói thứ hai *(giả định)*. Tutor đọc lời nhân vật còn lại bằng `speakWithGender`. Ở mỗi lượt người học, `TutorRouter` so câu nói với dòng kịch bản đang chờ. Hết kịch bản thì tutor chuyển sang hội thoại tự do quanh tình huống của bài, qua Gemini.
- **Hỏi tự do bất cứ lúc nào:** câu nào không khớp kịch bản sẽ đi theo luật tra cứu hoặc sang AI. Con trỏ kịch bản giữ nguyên để người học quay lại được.

### Luật định tuyến (`TutorRouter`)

Router xét theo thứ tự, gặp luật đầu tiên khớp thì dừng:

1. **Tra cứu (`lookup`):** câu khớp mẫu hỏi, ví dụ `〜って何ですか`, `〜はどういう意味`, `〜の読み方`, hoặc `nghĩa là gì`, `đọc thế nào` khi người học gõ tiếng Việt. Đối tượng hỏi phải khớp chính xác (sau `KanaNormalizer`) một từ vựng, mẫu ngữ pháp hoặc kanji **của bài**. Khi đó router trả lời bằng template từ Drift. Câu hỏi không khớp mục nào của bài sẽ chuyển sang `ai`.
2. **Kịch bản (`script`):** chỉ áp dụng khi đang có dòng chờ. Điểm `score = max(sim(norm(transcript), norm(line.reading)), sim(transcript, line.textJp))`, trong đó `sim` = 1 − Levenshtein/độ dài lớn hơn.
   - `score ≥ 0.90`: đúng. Router khen ngắn ở máy rồi tutor đọc dòng kế tiếp.
   - `score < 0.90` nhưng `≥ 0.50`: gần đúng nhưng có lỗi. Router chuyển sang `ai` kèm `expected_line` để Gemini chỉ lỗi.
   - `< 0.50`: xem là câu tự do, chuyển sang `ai`.
   - Hai ngưỡng sẽ chỉnh sau dogfood *(giả định)*.
3. **Mặc định:** `ai`.

Mỗi quyết định được lưu vào `TutorTurns.source` để đo OKR-4.

### Thay đổi schema Drift (v7 → v8)

Thêm vào [tables.dart](../../../jp_learning_tool/lib/core/db/tables.dart), đăng ký trong `@DriftDatabase`. Bước `if (from < 8)` trong `onUpgrade` gọi `m.createTable` cho 2 bảng.

```dart
/// Một phiên tutor cho mỗi (user, lesson). Chỉ cục bộ, không sync (INV-5).
class TutorSessions extends Table {
  TextColumn get id => text()();                       // uuid v4
  TextColumn get userId => text().references(Users, #id)();
  TextColumn get lessonId => text().references(Lessons, #id)();
  TextColumn get learnerSpeaker => text()();           // KaiwaLines.speakerName người học nhận vai
  IntColumn get scenarioCursor => integer().withDefault(const Constant(0))(); // lineOrder đang chờ
  TextColumn get summary => text().withDefault(const Constant(''))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {id};
  @override
  List<Set<Column>> get uniqueKeys => [{userId, lessonId}];
}

/// Từng lượt hội thoại.
class TutorTurns extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().references(TutorSessions, #id)();
  IntColumn get turnIndex => integer()();
  TextColumn get role => text()();                     // 'learner' | 'tutor'
  TextColumn get source => text()();                   // 'stt_sensevoice' | 'stt_os' | 'typed' | 'lookup' | 'script' | 'ai' | 'error'
  TextColumn get textJp => text()();
  TextColumn get reading => text().withDefault(const Constant(''))();
  TextColumn get translationVi => text().withDefault(const Constant(''))();
  TextColumn get correctionsJson => text().withDefault(const Constant('[]'))();
  IntColumn get inputTokens => integer().nullable()();
  IntColumn get outputTokens => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  @override
  Set<Column> get primaryKey => {id};
  @override
  List<Set<Column>> get uniqueKeys => [{sessionId, turnIndex}];
}
```

- `AuthRepository.logout()` ([auth_repository.dart](../../../jp_learning_tool/lib/repositories/auth_repository.dart)) xóa `TutorTurns` rồi `TutorSessions` trong cùng transaction, **trước** khi xóa `Users`, vì `PRAGMA foreign_keys = ON`.
- `SyncService` không thay đổi.

### Gói phụ thuộc mới

| Gói | Mục đích | Ghi chú |
|---|---|---|
| `sherpa_onnx` | STT SenseVoice offline | khoảng `^1.13.x` *(giả định)*; pin bản mới nhất trên pub.dev lúc build |
| `speech_to_text` | Fallback STT của OS | khoảng `^7.x` *(giả định)*; pin lúc build |
| `crypto` | SHA-256 kiểm model đã tải | gói nhỏ |
| `http` | Tải model có tiến độ | đã có gián tiếp qua `supabase_flutter`, thêm trực tiếp |

`record` (stream PCM), `flutter_tts`, `uuid`, `supabase_flutter` đã có trong [pubspec.yaml](../../../jp_learning_tool/pubspec.yaml). Cần thêm quyền: Android `RECORD_AUDIO` (đã có cho Kaiwa *(giả định)*) và `<queries>` cho `RecognitionService`. iOS cần `NSSpeechRecognitionUsageDescription`.

## Integration and data flows

### Một lượt hội thoại (happy path và lỗi)

```mermaid
sequenceDiagram
  autonumber
  actor L as Người học
  participant UI as TutorScreen/Controller
  participant STT as SttService
  participant R as TutorRouter
  participant DB as Drift
  participant EF as Edge tutor-chat
  participant G as Gemini
  participant T as JapaneseTtsService

  L->>UI: Bấm mic, nói, bấm dừng
  UI->>T: stop()
  UI->>STT: start() / stop()
  STT-->>UI: SttResult(text, engine)
  UI-->>L: Hiện transcript (sửa được)
  L->>UI: Gửi
  UI->>DB: Lưu lượt learner
  UI->>R: route(text, lessonData, session)
  alt lookup / script khớp
    R-->>UI: Câu trả lời local
  else ai
    UI->>EF: POST {lesson_context, summary, history[≤6], utterance} + JWT
    EF->>EF: verify JWT, validate, checkQuota (no-op)
    EF->>G: generateContent (responseSchema, maxOutputTokens)
    G-->>EF: JSON
    EF->>EF: parse + validate schema (retry 1 lần nếu sai)
    EF-->>UI: 200 {reply_ja, reading, translation_vi, corrections[], usage}
  end
  UI->>DB: Lưu lượt tutor + cập nhật summary/cursor
  UI-->>L: Bong bóng + thẻ lỗi
  UI->>T: speak(reply_ja)
```

### Hợp đồng `POST /functions/v1/tutor-chat`

**Request** (header `Authorization: Bearer <JWT>` do `supabase_flutter` tự gắn):

```json
{
  "client_turn_id": "uuid",
  "lesson": { "id": "ja_n5_01", "level": "N5", "title": "...",
              "vocab": [{"w": "学生", "r": "がくせい", "m": "học sinh"}],
              "grammar": [{"p": "N1はN2です", "m": "N1 là N2"}] },
  "scenario": { "situation_vi": "...", "expected_line": "わたしは がくせいです。", "partner_next_line": "..." },
  "summary": "đã qua dòng 1–3; lỗi lặp: は/が",
  "history": [{"role": "learner", "text": "..."}, {"role": "tutor", "text": "..."}],
  "utterance": "わたしが がくせいです"
}
```

Giới hạn do server kiểm (trả `400` nếu vượt):

| Trường | Giới hạn |
|---|---|
| `utterance` | ≤ 300 ký tự |
| `history` | ≤ 6 lượt, mỗi lượt ≤ 300 ký tự |
| `lesson.vocab` | ≤ 40 mục |
| `lesson.grammar` | ≤ 8 mục |
| `summary` | ≤ 400 ký tự |
| Cả body | ≤ 16 KB |

`scenario` có thể vắng.

**Response 200:**

```json
{
  "reply_ja": "そうですか。がくせいですね。",
  "reading": "そうですか。がくせいですね。",
  "translation_vi": "Vậy à. Bạn là học sinh nhỉ.",
  "corrections": [{ "wrong": "わたしが がくせいです", "right": "わたしは がくせいです",
                    "explanation_vi": "Giới thiệu bản thân dùng は (chủ đề), không dùng が." }],
  "usage": { "input_tokens": 1180, "output_tokens": 140 },
  "model": "<giá trị GEMINI_MODEL>"
}
```

**Lỗi** có dạng `{ "error": { "code": "...", "message_vi": "..." } }`:

| HTTP | `code` | Ý nghĩa | App xử lý |
|---|---|---|---|
| 400 | `invalid_request` | Vượt giới hạn hoặc sai schema đầu vào | Báo lỗi, không retry |
| 401 | `unauthorized` | JWT thiếu hoặc hết hạn | Nhắc đăng nhập lại |
| 429 | `quota_exceeded` / `upstream_rate_limited` | Chỗ cắm quota, hoặc Gemini 429 | "Thử lại sau", nút retry |
| 502 | `upstream_invalid` | Gemini lỗi, hoặc JSON vẫn sai sau 1 lần retry | Nút retry |
| 504 | `upstream_timeout` | Gemini quá 8 s | Nút retry |

**Hành vi Edge Function:**

- Thứ tự xử lý: `verify_jwt` bật (mặc định) → `checkQuota(userId)` (v1 trả `true`) → dựng system prompt server-side → gọi REST `generateContent`.
- Cấu hình gọi: `responseMimeType: application/json`, `responseSchema`, `maxOutputTokens: 400`, `temperature` khoảng 0.6 *(giả định)*.
- System prompt gồm: vai tutor thân thiện; chỉ dùng từ và ngữ pháp ≤ cấp bài; reply tối đa 2 câu ngắn; sửa lỗi ngữ pháp và từ vựng, giải thích bằng tiếng Việt; `corrections` rỗng khi câu đúng; luôn kết thúc bằng một câu hỏi để giữ mạch hội thoại.
- Tên model đọc từ secret `GEMINI_MODEL` (mặc định v1: `gemini-4-hydrogen`), nên đổi model không cần deploy lại code (OQ-2).

**Idempotency và nhất quán:**

- Function là stateless và không lưu gì.
- App chỉ retry khi người học bấm nút. Lượt learner đã lưu trước khi gọi, lượt tutor chỉ lưu khi thành công. Một lượt lỗi được lưu với `source = 'error'` để hiển thị nút retry. Lần retry dùng lại `client_turn_id`.

### Đường lỗi phía máy

| Tình huống | Hành vi |
|---|---|
| Model SenseVoice chưa tải hoặc đang tải | Dùng `OsSttEngine`, có banner nhỏ "Đang tải model nhận giọng nói (x %)". |
| Tải model lỗi hoặc SHA-256 sai | Xóa file tạm, giữ OS STT, cho tải lại thủ công. |
| Không có quyền mic | Vẫn cho gõ trực tiếp vào ô transcript (`source = 'typed'`). |
| Offline | `lookup` và `script` vẫn chạy. Lượt `ai` hiện "Câu này cần mạng" kèm nút retry (INV-3). |
| TTS không có giọng ja | Dùng lại thông báo lỗi TTS như `KaiwaSheet`. Hội thoại vẫn tiếp tục bằng chữ. |

## Operational and security posture

- **Auth:** chỉ người dùng đã đăng nhập Supabase mới gọi được `tutor-chat` (kiểm JWT). Function lấy `userId` từ JWT, không tin trường do client gửi.
- **Secrets (INV-1):** `GEMINI_API_KEY` và `GEMINI_MODEL` đặt bằng Supabase secrets, không có trong repo hay app. Hạn mức chi tiêu đặt ở phía Google (tác giả đã đặt theo brief). Key rò rỉ thì xoay vòng ở server, không phải phát hành app.
- **Dữ liệu và riêng tư:** chỉ chữ transcript, ngữ cảnh bài và tóm tắt rời máy (INV-2). Audio không bao giờ được lưu ra file khi chạy SenseVoice: PCM nằm trong bộ nhớ rồi bị bỏ. Lịch sử chỉ ở máy (INV-5). Gemini API gói miễn phí có thể dùng dữ liệu để cải thiện model (xem OQ-6).
- **Ranh giới xác định và xác suất:**
  - Phần xác định: STT, router, tra cứu, chấm kịch bản, tóm tắt.
  - Phần xác suất: chỉ `reply_ja`, `reading`, `translation_vi`, `corrections`. Các trường này luôn được gắn nhãn "Tutor (AI)" trong UI.
  - Khi không có AI, lookup và script vẫn chạy.
  - Không có tool, retrieval hay hành động phía server, nên prompt injection chỉ làm hỏng câu trả lời của chính người gửi. Schema và giới hạn độ dài chặn đầu ra quá cỡ.
- **Eval và regression:**
  - `TutorRouter` và `KanaNormalizer` có unit test xác định, gồm bộ câu tra cứu và câu kịch bản cho OKR-4.
  - Bộ golden khoảng 20 câu (10 câu sai có chủ đích, 10 câu đúng) lấy từ bài N5. Script `supabase/functions/tutor-chat/eval/` gọi function thật. Ngưỡng đạt: câu sai có `corrections` khác rỗng; câu đúng có `corrections` rỗng ở ≥ 90 % số câu *(giả định)*.
  - Chạy lại bộ golden mỗi lần đổi prompt hoặc `GEMINI_MODEL`.
- **Telemetry cho OKR (cục bộ, không gửi đi):**
  - `TutorTurns` lưu `source`, `inputTokens`, `outputTokens`.
  - Controller ghi `debugPrint` thời gian STT, router, gọi function và tới lúc TTS bắt đầu, để đo OKR-1/2.
  - Edge Function log `user_id`, số token, độ trễ Gemini và mã lỗi, không log nội dung câu.
- **Gánh vận hành mới:** một Edge Function, hai secret, một bộ eval chạy tay. Không có SLO chính thức ở v1 (dùng cá nhân).

## Rollout and risks

### Các phase

```mermaid
flowchart LR
  P0["P0 Spike STT (OQ-1)\nđạt OKR-3?"] -->|đạt| P1["P1 Edge Function\n+ prompt + golden eval"]
  P0 -->|không đạt| P0b["Thử whisper.cpp\nhoặc OS; cập nhật design"]
  P1 --> P2["P2 Drift v8 + Router\n+ Repository + unit test"]
  P2 --> P3["P3 TutorScreen + STT\n+ tải model"]
  P3 --> P4["P4 Dogfood 2–3 tuần\nchỉnh ngưỡng router"]
```

1. **P0 — Spike STT (làm đầu tiên, OQ-1):**
   - Làm một màn thử riêng, không merge vào luồng chính.
   - Bộ dữ liệu: 20 câu cố ý sai (trợ từ, chia động từ, từ sai) và 20 câu đúng, lấy từ bài N5/N4.
   - Ba engine: SenseVoice int8, Whisper (base/small qua whisper.cpp), OS STT. Đo trên máy thật của tác giả.
   - Chỉ số: tỷ lệ giữ lỗi (OKR-3), CER trên câu đúng, độ trễ giải mã một câu khoảng 5 s, dung lượng model.
   - Tiêu chí qua: SenseVoice đạt OKR-3 Passable, CER ≤ 15 %, giải mã ≤ 1 s *(giả định)*.
   - Kết quả ghi thành một decision record ngắn.
2. **P1 — Edge Function:** viết `tutor-chat`, đặt secrets, deploy, chạy golden eval.
3. **P2 — Lõi cục bộ:** migration Drift v8, `KanaNormalizer`, `TutorRouter`, `LessonContextBuilder`, `TutorSummaryBuilder`, `TutorRepository`, sửa xóa dữ liệu khi logout.
4. **P3 — UI và STT:** `TutorScreen`, `SttService` kèm fallback, `SttModelManager`, nút trong `LessonDetailScreen`.
5. **P4 — Dogfood:** đo SC-2..5, chỉnh ngưỡng router và prompt.

**Cờ tính năng:** `--dart-define=TUTOR_ENABLED=true`. Khi tắt, nút "Luyện với Tutor" bị ẩn.

**Rollback:** tắt cờ (nút ẩn). Hai bảng Drift mới vô hại nếu để lại. Undeploy `tutor-chat` hoặc xóa secret sẽ chặn mọi lượt AI ngay.

### Rủi ro chính

| ID | Rủi ro | Mức | Giảm thiểu |
|---|---|---|---|
| **R-1** | STT tự sửa câu sai, tutor không thấy lỗi để sửa | Cao | Spike P0 trước khi build. Cho sửa transcript. Interface `SttEngine` để đổi engine. |
| **R-2** | Model khoảng 230 MB tải lâu hoặc tốn dung lượng | Trung bình | Chỉ tải khi mở Tutor lần đầu. OS STT dùng trong lúc chờ. Cho xóa model trong cài đặt *(giả định)*. |
| **R-3** | Router so kana sai vì transcript có kanji ngoài từ vựng bài | Trung bình | So cả với `textJp` gốc. Rơi về `ai` khi điểm thấp (đắt hơn nhưng vẫn đúng). Chỉnh ngưỡng ở P4. |
| **R-4** | Gemini trả câu vượt trình độ hoặc sửa sai | Trung bình | Prompt bó cấp độ, golden eval, `maxOutputTokens`. UI gắn nhãn AI. |
| **R-5** | Độ trễ vượt 3 s (cold start Edge Function, mạng yếu) | Trung bình | Prompt gọn, không streaming ở v1. Đo ở P4. Nếu vượt thì cân nhắc streaming hoặc làm ấm function. |
| **R-6** | Tên hoặc giá model `gemini-4-hydrogen` thay đổi | Thấp | `GEMINI_MODEL` là secret. Kiểm lại đơn giá chính thức khi cần (OQ-2). |

### Phê duyệt

| Approver | Area | Status |
|---|---|---|
| Chủ dự án (tác giả) | Kiến trúc, hợp đồng `tutor-chat`, schema Drift v8, kế hoạch spike | Chờ duyệt |

## Cost and effort

### Chi phí vận hành

- **Token mỗi lượt AI:** khoảng 1 200–1 800 input (prompt + ngữ cảnh bài + 6 lượt + tóm tắt) và ≤ 400 output (thường 100–200) *(giả định)*.
- **Giá (chưa kiểm tra, theo brief):** khoảng \$0.25–0.30 cho 1M token input, \$1.5–2.5 cho 1M token output. Một lượt tốn khoảng \$0.0005 + \$0.0005 ≈ **\$0.001**. Với 100–200 lượt AI mỗi tuần, chi phí là **< \$1/tháng** [ASSUMPTION; OQ-2].
- **Supabase:** Edge Functions nằm trong gói Free (giới hạn số lần gọi mỗi tháng lớn hơn nhiều so với nhu cầu cá nhân) *(giả định)*.
- **Chốt chi tiêu cứng:** hạn mức ở Google Cloud (đã đặt), `maxOutputTokens`, giới hạn kích thước request. Không có vòng lặp agent, mỗi lượt gọi Gemini tối đa 2 lần (1 retry khi JSON sai).

### Công sức (một dev, có AI hỗ trợ)

| Hạng mục | Ước lượng |
|---|---|
| P0 Spike STT | 0.5–1 ngày |
| P1 Edge Function + prompt + golden eval | 0.5–1 ngày |
| P2 Drift v8 + router + chuẩn hóa kana + repository + test | khoảng 1 ngày |
| P3 TutorScreen + STT + tải model | 1.5–2 ngày |
| P4 Dogfood và chỉnh | rải rác 2–3 tuần |
| **Tổng build** | **khoảng 4–5 ngày** sau spike |

Không phụ thuộc đội khác.

## Open questions

1. **OQ-1 — Chọn STT:** chạy spike P0 để xác nhận SenseVoice hoặc chuyển sang whisper.cpp hay OS. *Owner:* tác giả. *Cần trước:* P1.
2. **OQ-2 — Model và giá Gemini:** *Đã chốt model:* `GEMINI_MODEL = gemini-4-hydrogen` (theo quyết định của tác giả). Chỉ còn kiểm tra lại đơn giá token chính thức của `gemini-4-hydrogen` nếu cần ước lượng ngân sách chính xác. *Owner:* tác giả. *Cần trước:* P1 (đặt secret).
3. **OQ-5 — Nguồn tải và giấy phép model SenseVoice:** tải trực tiếp từ GitHub release của k2-fsa/sherpa-onnx hay tự host trên Supabase Storage. Cũng cần xác nhận giấy phép model trước khi mở cho người khác dùng. *Owner:* tác giả. *Cần trước:* P3 (giấy phép: trước khi phát hành công khai).
4. **OQ-6 — Chính sách dữ liệu của Gemini API:** gói đang dùng (free hay paid) có dùng nội dung gửi lên để huấn luyện không. Chấp nhận được cho dùng cá nhân, phải xem lại trước khi mở cho người khác. *Owner:* tác giả. *Cần trước:* khi mở rộng người dùng.
5. **OQ-7 — Ngưỡng router và tiêu chí spike:** các con số 0.90/0.50, CER ≤ 15 %, OKR-3 ≥ 70 % đều là giả định. Chốt lại sau P0 và P4. *Owner:* tác giả. *Cần trước:* cuối P4.

## Assumptions

- **Tiêu chí spike và giữ lỗi (OKR-3, P0):** ngưỡng ≥ 70 % / ≥ 85 % giữ lỗi, CER ≤ 15 %, giải mã ≤ 1 s cho câu 5 s.
- **SenseVoice (Options §2):** ít tự sửa câu sai hơn Whisper và OS STT. Spike sẽ kiểm chứng.
- **Dung lượng model (Executive summary, R-2):** model SenseVoice int8 khoảng 230 MB.
- **Phiên bản gói (Gói phụ thuộc mới):** `sherpa_onnx` khoảng `^1.13.x`, `speech_to_text` khoảng `^7.x`. Pin bản mới nhất trên pub.dev lúc build.
- **Quyền Android (Gói phụ thuộc mới):** `RECORD_AUDIO` đã khai báo cho Kaiwa recorder.
- **Vị trí thư mục code (Trách nhiệm từng thành phần):** theo cấu trúc `lib/core`, `lib/features`, `lib/repositories` hiện có.
- **Vai người học (Chế độ hội thoại):** mặc định nhận vai nhân vật nói thứ hai trong kaiwa.
- **Ngưỡng router (Luật định tuyến):** 0.90 là khớp, 0.50 là gần đúng.
- **Cấu hình Gemini (hợp đồng `tutor-chat`):** `temperature` khoảng 0.6. Ngưỡng golden eval ≥ 90 %.
- **Cho xóa model trong cài đặt (R-2).**
- **Token và giá (Cost and effort):** 1 200–1 800 input / ≤ 400 output mỗi lượt. Giá theo brief, chưa kiểm tra. Hạn mức Edge Functions gói Free đủ dùng.
- **Reading (UI):** `reading` hiển thị thành một dòng hiragana dưới câu trả lời, không phải furigana gắn từng kanji.
