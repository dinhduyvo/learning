---
title: 'Add Kaiwa Study & Roleplay Practice to All 50 Lessons'
type: feature
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: 'ef93eb087458ab99b28deeda8997d77855e70c43'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - lib/core/db/tables.dart
  - lib/core/db/app_database.dart
  - lib/core/db/seed_loader.dart
  - lib/core/audio/japanese_tts_service.dart
  - lib/features/curriculum/lesson_detail_screen.dart
  - assets/data/curriculum_seed.json
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Lessons currently cover vocabulary, grammar, and kanji, but lack contextual speaking practice (Kaiwa) where learners can study dialogues and practice roleplay.

**Approach:** Add a Kaiwa dialogue (2–3 characters with gender metadata and ordered lines) to all 50 lessons in `curriculum_seed.json`, persist them in Drift, add a `Kaiwa` tab in `LessonDetailScreen`, and provide a dual-mode `KaiwaPracticeSheet` supporting Study Mode (read + listen) and Roleplay Mode (user picks a character, reads their own turns aloud and taps to advance, while TTS reads other characters using gender-matched voice or pitch fallback).

**Success signal:** Every lesson in N5 and N4 displays a Kaiwa tab with dialogue lines; Study Mode plays lines via TTS, and Roleplay Mode lets the user select a role, auto-plays machine turns with male/female voice differentiation, and pauses on user turns until tapped.

## Boundaries & Constraints

**Always:**
- Preserve existing `LessonProgress` and `SrsCards` rows on DB upgrade and seed version bump (`"2"` -> `"3"`).
- Preserve `JapaneseTtsService.speak(String text)` and `speakerOverride` test contract for existing callers (`JapaneseAudioButton`).
- Use manual tap-to-advance on the user's roleplay turns (no microphone or STT).
- Match `AppPalette` / `Theme.of(context)` and existing modal sheet conventions (`VocabFlashcardSheet`).

**Never:**
- Add speech-to-text, audio recording, or microphone permissions.
- Break existing 3 tabs (`Từ vựng`, `Ngữ pháp`, `Kanji`) or `LessonDetailScreen` completion status persistence.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| KAIWA-01 | Seed & DB migration | Existing v1 DB upgrades to v2; seed v2 bumps to v3 | `KaiwaLines` table created via `onUpgrade`; all 50 lessons seeded with Kaiwa lines; user progress preserved | Transaction rolls back on malformed JSON |
| KAIWA-02 | Study Mode playback | User taps Play All or single line in Study Mode | Lines highlight sequentially while TTS speaks each line in character's gender voice | Stop button halts TTS immediately |
| KAIWA-03 | Roleplay machine turn | Active line belongs to non-selected character | TTS speaks line with character gender (`male`/`female`), then auto-advances to next line | If TTS fails/errors, log/ignore and still advance |
| KAIWA-04 | Roleplay user turn | Active line belongs to selected character | Playback pauses; prompt shows "Đến lượt bạn" with optional JP/VI hint toggle and "Đã đọc / Tiếp tục" button | Tapping advance moves to next turn or completion |
| KAIWA-05 | Voice fallback | Device has 0 or 1 `ja-JP` voice | `JapaneseTtsService` falls back to default voice + pitch adjustment (`male` ~0.88, `female` ~1.12) | Swallows platform voice-query errors cleanly |

</frozen-after-approval>

## Code Map

- `lib/core/db/tables.dart` -- Add `KaiwaLines` table (`id`, `lessonId` FK, `lineOrder`, `speakerName`, `speakerGender`, `textJp`, `reading`, `meaningVi`).
- `lib/core/db/app_database.dart` & `app_database.g.dart` -- Register `KaiwaLines`, bump `schemaVersion` 1 -> 2, add `onUpgrade` (`m.createTable(kaiwaLines)`).
- `lib/core/db/seed_loader.dart` -- Parse `kaiwa` array per lesson and upsert into `kaiwaLines` inside `seedFromJsonString`.
- `assets/data/curriculum_seed.json` -- Bump `"version"` `"2"` -> `"3"` and add `"kaiwa"` dialogue (4–6 turns, 2–3 named characters with `male`/`female` gender) to all 50 lessons.
- `lib/repositories/curriculum_repository.dart` -- Add `List<KaiwaLine> kaiwa` to `LessonDetailData` and query `kaiwaLines` ordered by `lineOrder` in `getLessonDetail`.
- `lib/core/audio/japanese_tts_service.dart` -- Add `speakWithGender(String text, {required String gender})`, `stop()`, completion awaiting (`awaitSpeakCompletion(true)`), and `getVoices` caching with pitch fallback.
- `lib/features/curriculum/lesson_detail_screen.dart` -- Expand `DefaultTabController` from 3 to 4 tabs (`Từ vựng`, `Ngữ pháp`, `Kanji`, `Kaiwa`) with study/roleplay launch card and dialogue preview.
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- New modal bottom sheet with Study Mode and Roleplay Mode (character picker, turn-by-turn TTS/manual advance, hint toggle, completion state).
- `test/widget_test.dart` -- Add tests for seed v3 Kaiwa counts, DB v1->v2 migration, `JapaneseTtsService` gender/stop behavior, and `KaiwaSheet` study/roleplay UI flows.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/db/tables.dart`, `lib/core/db/app_database.dart`, `lib/core/db/app_database.g.dart` -- Add `KaiwaLines` table, bump `schemaVersion` to 2 with `onUpgrade`, and regenerate Drift code -- Persist per-lesson dialogue turns cleanly without losing user data.
- [x] `lib/core/db/seed_loader.dart`, `lib/repositories/curriculum_repository.dart` -- Upsert `kaiwa` items in `SeedLoader` and load ordered `kaiwa` lines in `LessonDetailData` -- Expose Kaiwa data to UI and tests.
- [x] `assets/data/curriculum_seed.json` -- Bump `"version"` to `"3"` and add `"kaiwa"` dialogues (4–6 lines, `speakerName`, `speakerGender`, `textJp`, `reading`, `meaningVi`) to all 50 lessons -- Provide complete N5/N4 speaking content.
- [x] `lib/core/audio/japanese_tts_service.dart` -- Add `stop()`, `awaitSpeakCompletion`, `speakWithGender`, and `ja-JP` male/female voice selection with pitch fallback -- Enable sequential machine turns with gender differentiation.
- [x] `lib/features/curriculum/widgets/kaiwa_sheet.dart`, `lib/features/curriculum/lesson_detail_screen.dart` -- Add `Kaiwa` tab and `KaiwaSheet` supporting Study Mode and Roleplay Mode -- Deliver user-facing study and roleplay experience.
- [x] `test/widget_test.dart` -- Add unit and widget tests covering I/O matrix KAIWA-01 through KAIWA-05 -- Verify migration, seeding, TTS gender/fallback, and UI modes.

**Acceptance Criteria:**
- AC-01: WHEN `LessonDetailScreen` loads any of the 50 seeded lessons, the system shall display a 4th `Kaiwa` tab showing the lesson's dialogue lines and a button to launch practice.
- AC-02: WHEN the user opens `KaiwaSheet` in Study Mode and taps Play All or an individual line, the system shall highlight the active line and speak it using the character's gender voice/pitch.
- AC-03: WHEN the user selects a character in Roleplay Mode and starts, the system shall auto-speak non-user turns and pause on user turns until the user taps "Đã đọc / Tiếp tục".

## Implementation Notes

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick`): 0 high, 1 medium, 0 low, 0 false, 0 maybe-false.
  - `lib/core/audio/japanese_tts_service.dart:102-117` — verdict: `medium`, route: `patch`. Verified: `_maleTokens` contains `'male'` and `name.contains(token)` runs before the `female` check, so `'ja-jp-female'.contains('male')` misclassifies a female voice as `male`.

## Design Notes

- **Flat `KaiwaLines` table vs. separate `KaiwaCharacters` table:** Storing `speakerName` and `speakerGender` (`'male' | 'female'`) directly on each `KaiwaLines` row avoids an extra join table while keeping character extraction trivial (`lines.map((l) => (l.speakerName, l.speakerGender)).toSet()`).
- **Voice selection & pitch fallback:** Query `getVoices` once on init; match `locale` starting with `ja` and heuristic name/gender tokens (e.g. `male`/`otoko`/`ichiro`/`keita` vs `female`/`onna`/`haruka`/`ayumi`/`nanami`). If distinct male/female voices aren't found, keep default `ja-JP` voice and set pitch (`0.88` for male, `1.12` for female), resetting to `1.0` for `speak(text)`.
- **Testability:** Extend `JapaneseTtsService` with `@visibleForTesting Future<void> Function(String text, String gender)? genderSpeakerOverride` (falling back to `speakerOverride` if set) so widget tests verify roleplay turn sequencing without platform channels.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: regenerates `app_database.g.dart` with 0 errors.
- `flutter analyze` -- expected: 0 issues.
- `flutter test` -- expected: all existing and new Kaiwa tests pass.
