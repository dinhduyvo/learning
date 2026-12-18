---
title: 'Multi-Language Support: English Courses (CEFR B1/B2) & Reading Quiz'
type: feature
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: 'e971714bb542f85dff633d8ac018bcdbf9276716'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran:
  - quick
review_loop_iteration: 0
context:
  - lib/core/db/tables.dart
  - lib/core/db/app_database.dart
  - lib/core/db/seed_loader.dart
  - lib/repositories/curriculum_repository.dart
  - lib/repositories/study_repository.dart
  - lib/features/curriculum/home_screen.dart
  - lib/features/curriculum/lesson_detail_screen.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The app is hard-coded for Japanese (`N5`/`N4`) across its database schema, seed data, TTS service, home course switcher, and 4-tab lesson detail view (Vocab, Grammar, Kanji, Kaiwa), preventing users from studying English.

**Approach:** Extend the data model and UI to support multiple languages (`ja` and `en`), add English CEFR `B1` and `B2` sample courses aligned with *Destination B1/B2* unit topics (original passages, no IPA/phonetics), allow switching between Japanese and English in `_CourseSwitcherSheet`, and render 4 English lesson tabs (Từ vựng, Ngữ pháp, Hội thoại, Đọc with reading comprehension quiz, scoring, and completion tracking).

**Success Signal:** A user can switch between Japanese (`N5`/`N4`) and English (`B1`/`B2`) in `_CourseSwitcherSheet`, study English lessons across 4 tabs (Từ vựng, Ngữ pháp, Hội thoại, Đọc), complete a Reading quiz with persisted score and lesson completion, and use Japanese courses without regression.

## Boundaries & Constraints

**Always:**
- Keep existing Japanese (`ja`) N5/N4 lessons, 4-tab layout (Từ vựng, Ngữ pháp, Kanji, Kaiwa), Furigana rendering, Kanji writing/SRS, and `ja-JP` TTS working without regression.
- For `language == 'en'`, render exactly 4 tabs: `Từ vựng`, `Ngữ pháp`, `Hội thoại`, `Đọc` — omit Kanji, Furigana, and phonetic/IPA fields.
- Author original English dialogues, reading passages, and comprehension questions aligned with *Destination B1/B2* unit themes/grammar rather than copying copyrighted textbook text verbatim.
- Preserve offline-first local SQLite storage with a safe `schemaVersion` 4 -> 5 migration for existing users.

**Never:**
- Do not break `JapaneseTtsService.instance.speak(...)` backwards compatibility for existing callers/tests.
- Do not add phonetic/IPA columns or UI for English vocabulary.
- Do not seed A1, A2, or C1 lesson content yet (only support CEFR `A1–C1` ordering/metadata while seeding `B1` and `B2` samples).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | DB v4 -> v5 migration | Existing v4 SQLite DB opened with v5 | `lessons.language` defaults `'ja'`; `lesson_progress.reading_done` defaults `false`; `reading_passages` and `reading_questions` tables created; seed version updated and B1/B2 lessons inserted | Transaction rollback on error; foreign keys preserved |
| REQ-02 | Switch language in Course Switcher | Tap course selector in `HomeScreen`; pick `B1` or `B2` | `_CourseSwitcherSheet` groups courses by language (`Tiếng Nhật`, `Tiếng Anh`) and orders levels (`N5–N1`, `A1–C1`); selecting `B1` filters `_lessons` to `en` + `B1` and hides Kanji-only review cards | Empty level shows empty state without crash |
| REQ-03 | English 4-tab LessonDetail | Open a `language == 'en'` lesson | Tabs show `Từ vựng`, `Ngữ pháp`, `Hội thoại`, `Đọc`; no `FuriganaText` or Kanji UI; audio buttons speak `en-US` | Empty reading passage shows `_EmptyTabState` |
| REQ-04 | Reading quiz submit & completion | User answers all questions in `Đọc` tab and taps Submit | Score (`0–100`%) saved to `LessonProgress.quizScore`, `readingDone = true`; if Vocab, Grammar, and Hội thoại are also done, lesson auto-completes (`completed`) | Submit disabled until all questions answered; retake resets selection |
| INV-01 | Japanese lesson unaffected | Open a `language == 'ja'` lesson | Tabs remain `Từ vựng`, `Ngữ pháp`, `Kanji`, `Kaiwa`; completion ignores `readingDone` | Existing v1-v4 tests pass unchanged |

</frozen-after-approval>

## Code Map

- `lib/core/db/tables.dart` -- Add `language` (`'ja'` default) to `Lessons`; add `readingDone` (`false` default) to `LessonProgress`; add `ReadingPassages` and `ReadingQuestions` tables.
- `lib/core/db/app_database.dart` + `app_database.g.dart` -- Bump `schemaVersion` 4 -> 5; add `from < 5` migration; regenerate Drift code via `build_runner`.
- `lib/core/db/seed_loader.dart` + `assets/data/curriculum_seed.json` -- Bump seed `version` to `"4"`; parse optional `language` (default `'ja'`) and `reading` object (`title`, `passage`, `translationVi`, `questions[]`); add Destination-aligned `B1` (3 units) and `B2` (3 units) sample lessons.
- `lib/repositories/curriculum_repository.dart` -- Include `reading` (`ReadingPassage?` + `List<ReadingQuestion>`) in `LessonDetailData`.
- `lib/repositories/study_repository.dart` -- Extend `LessonSectionStatus` with `hasReading`, `readingDone`, `quizScore`; add `submitReadingQuiz(...)`; branch `_syncLessonCompletion` by `lesson.language` (`en` requires vocab+grammar+kaiwa+reading; `ja` keeps vocab+grammar+kanji+kaiwa).
- `lib/core/audio/japanese_tts_service.dart` + `lib/core/widgets/japanese_audio_button.dart` -- Add `languageCode` parameter (default `'ja-JP'`) to `speak`, `speakWithGender`, and `JapaneseAudioButton` so English lessons use `'en-US'`.
- `lib/features/curriculum/home_screen.dart` -- Update `_CourseSwitcherSheet` to group/order `Tiếng Nhật` (`N5–N1`) and `Tiếng Anh` (`A1–C1`); hide Kanji review/favorite cards when viewing an English course.
- `lib/features/curriculum/lesson_detail_screen.dart` + `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Branch 4th/3rd tabs by `detail.lesson.language == 'en'`; skip `FuriganaText` and pass `'en-US'` TTS for English; add `_ReadingTab` widget with passage audio, translation toggle, and interactive quiz.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/db/tables.dart`, `lib/core/db/app_database.dart`, `lib/core/db/app_database.g.dart` -- Add `Lessons.language`, `LessonProgress.readingDone`, `ReadingPassages`, `ReadingQuestions`, bump `schemaVersion` to 5 with `from < 5` migration, and run `build_runner` -- Enables multi-language storage and reading comprehension persistence.
- [x] `assets/data/curriculum_seed.json`, `lib/core/db/seed_loader.dart` -- Bump seed version to `"4"`, support `language` and `reading` blocks in `SeedLoader`, and add 3 `B1` + 3 `B2` Destination-aligned sample lessons (vocab without IPA, grammar, dialogue, reading + quiz) -- Provides realistic B1/B2 sample courses.
- [x] `lib/repositories/curriculum_repository.dart`, `lib/repositories/study_repository.dart` -- Load `ReadingPassage` + `ReadingQuestion`s in `LessonDetailData`; add `submitReadingQuiz` and language-aware `_syncLessonCompletion` in `StudyRepository` -- Connects reading quiz scoring to lesson completion.
- [x] `lib/core/audio/japanese_tts_service.dart`, `lib/core/widgets/japanese_audio_button.dart`, `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Parameterize `languageCode` (default `'ja-JP'`) in TTS service, audio button, and `KaiwaSheet` -- Enables English `en-US` pronunciation without breaking Japanese callers.
- [x] `lib/features/curriculum/home_screen.dart` -- Group `_CourseSwitcherSheet` by language (`Tiếng Nhật` / `Tiếng Anh` with CEFR `A1–C1` ordering) and hide Kanji-only review sections on English courses -- Lets users switch cleanly between Japanese and English.
- [x] `lib/features/curriculum/lesson_detail_screen.dart` -- Render English 4-tab layout (`Từ vựng`, `Ngữ pháp`, `Hội thoại`, `Đọc`), disable Furigana and pass `'en-US'` for `en` lessons, and implement `_ReadingTab` with quiz, score display, and retake -- Delivers the full English lesson experience.
- [x] `test/english_course_test.dart` -- Unit and widget tests covering v4->v5 migration, B1/B2 seeding, `_CourseSwitcherSheet` switching, English 4-tab rendering, and Reading quiz scoring/auto-completion -- Verifies all I/O matrix edge cases.

**Acceptance Criteria:**
- REQ-01: WHEN an existing v4 database is opened, the system shall migrate to v5 preserving all Japanese progress and seed `B1`/`B2` English lessons.
- REQ-02: WHEN the user opens `_CourseSwitcherSheet` in `HomeScreen` and selects `B1` or `B2`, the system shall display only lessons for that English level and hide Kanji-specific review cards.
- REQ-03: WHEN the user opens an English lesson, `LessonDetailScreen` shall display 4 tabs (`Từ vựng`, `Ngữ pháp`, `Hội thoại`, `Đọc`) without Furigana or phonetic IPA, using `en-US` TTS.
- REQ-04: WHEN the user submits all answers in the `Đọc` quiz, the system shall persist `quizScore` (0–100) and `readingDone = true` and mark the lesson `completed` if all other English sections are done.
- INV-01: WHEN the user studies a Japanese lesson (`language == 'ja'`), all existing 4 tabs (with Kanji), Furigana, and `ja-JP` TTS shall behave identically to v4.

## Implementation Notes

## Plan Change Log

## Review Triage Log

Pass 1 (`quick`): 0 high, 2 medium, 2 low, 0 false, 0 maybe-false.
- `lib/features/curriculum/home_screen.dart` (`_openFavoriteVocabReview`): **medium -> patch**. `VocabFlashcardSheet` was opened without `languageCode` (defaulting to `'ja-JP'`) and without filtering `_favoriteVocab` to the active course language, causing English favorite vocab to use Japanese TTS and `FuriganaText`.
- `lib/features/curriculum/home_screen.dart` (AppBar & `_ProfileSettingsSheet` target label): **low -> patch**. Hard-coded `'Mục tiêu: JLPT ...'` instead of formatting CEFR levels consistently with `_ProgressHeroCard` and `_CourseSwitcherSheet`.
- `lib/features/curriculum/lesson_detail_screen.dart` (`_ReadingTab`): **low -> patch**. When `ReadingPassage` has 0 `ReadingQuestions`, no UI button existed to mark `readingDone = true`.
- `lib/core/audio/japanese_tts_service.dart` (`speak`, `speakWithGender`): **medium -> patch**. After `setVoice` selects a Japanese voice, switching to `'en-US'` only called `setLanguage` without selecting an English voice, risking sticky Japanese voice on `flutter_tts` backends.

## Design Notes

- **Reading tables**: `ReadingPassages` (`id`, `lessonId` FK, `title`, `content`, `translationVi`) and `ReadingQuestions` (`id`, `passageId` FK, `questionOrder` int, `question`, `optionsJson` text-encoded JSON list of 4 strings, `correctIndex` int, `explanationVi` text) keep the schema normalized without extra join tables.
- **TtsService compatibility**: Keep `JapaneseTtsService` class name and default `'ja-JP'` parameters (`speak(String text, {String languageCode = 'ja-JP'})`) so existing tests and callers require zero edits while `en-US` works via `flutter_tts`.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: exits 0, updates `app_database.g.dart`
- `flutter analyze` -- expected: 0 issues
- `flutter test` -- expected: all existing tests plus `test/english_course_test.dart` pass
