---
title: '01 — Runtime stability, error recovery, and TTS feedback'
type: bugfix
ticket: '1'
created: '2026-12-19'
status: built
baseline_revision: '342d56b2ec861469ebbd4aee3e332db631003a3f'
route: full
route_source: auto
risk: high
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-01, REQ-02, REQ-03, REQ-03a, REQ-04, REQ-04a, REQ-04b, REQ-05, INV-4, OKR-1

**Problem:** Empty flashcard/Kaiwa lists crash or render broken controls, DB load failures leave infinite spinners, unguarded SRS/favorite/mastery writes allow double-taps and silent failures, TTS errors/missing voices fail silently without playing feedback, async Kanji assets lack loading states, and theme toggling from system Dark mode takes two taps and does not persist across restarts.

**Approach:** Add empty-state guards, `try/catch` DB error+retry views, async write locks with optimistic rollback + error SnackBars, stateful TTS playing/error feedback, async Kanji loading indicators, and `SharedPreferences`-backed theme persistence across the affected study screens and core services.

## Boundaries & Constraints

**Always:** `INV-4` — No silent runtime failure: IF a database query, stroke asset load, or TTS call fails, THEN the app shall display visible recovery feedback.

**Never:**
- Do not modify existing local SQLite schema, SRS scheduling intervals, or curriculum seed data.
- Do not implement Warm Wabi-Sabi palette/shared kit (Story 2), full-screen practice routes/flip-gating (Story 3), 48dp touch targets/360px layout (Story 4), Home declutter (Story 5), or Lesson detail micro-UX (Story 6).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | Empty study list | `VocabFlashcardSheet([])`, `KanjiFlashcardSheet([])`, or `KaiwaSheet(lines: [])` | Empty-state message shown; no `RangeError` or `/ 0` | Graceful empty UI |
| REQ-02 | DB load failure | `HomeScreen` or `LessonDetailScreen` repository load throws | Loading stops; error message + Retry button shown; Retry reloads | `try/catch` sets error state |
| REQ-03 | Double-tap write | Rapidly double-tap SRS rating, favorite, or mastery button | In-flight lock ignores 2nd tap; repository called once | `_isSubmitting` / `_isSaving` lock |
| REQ-03a | Write failure rollback | SRS, favorite, or mastery callback/repo throws | Local UI state reverts to pre-tap value + error `SnackBar` shown | Rollback + `SnackBar` |
| REQ-04 | Audio playback | Tap `JapaneseAudioButton` on valid text | Playing indicator visible while `speak()` is in flight, then resets | Resets on completion |
| REQ-04a | TTS failure / missing voice | `speak()` or `speakWithGender()` throws or lacks voice pack | Playing state clears; Kaiwa playback stops cleanly; error `SnackBar` shown | Visible `SnackBar` |
| REQ-04b | Async Kanji assets | `KanjiDetailSheet` extra examples or `KanjiStrokeService` loading/failing | Loading indicator while in flight; error/empty state after settle | Loading + error fallback |
| REQ-05 | Theme toggle & restart | System Dark mode -> tap theme toggle -> restart app | Switches to `ThemeMode.light` on 1st tap; persists as Light on restart | `SharedPreferences` fallback to `system` |

</frozen-after-approval>

## Code Map

- `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` -- `VocabFlashcardSheet` (L15, L59-112, L222-250): missing empty-list guard, no write lock, unguarded optimistic `_favoriteIds` mutation.
- `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- `KanjiFlashcardSheet` (L14, L57-112, L178, L239-240): missing empty-list guard, no write lock, unguarded optimistic `_favoriteIds` mutation.
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- `KaiwaSheet` (L47-220, L324-369): needs empty-state UI when `lines.isEmpty`, TTS error `SnackBar` + clean stop, and async-safe Kaiwa done toggle.
- `lib/features/curriculum/home_screen.dart` -- `HomeScreen` (L59-81, L116, L408-412): `_loadData()` lacks `try/catch` + error/retry UI.
- `lib/features/curriculum/lesson_detail_screen.dart` -- `LessonDetailScreen` (L45-172, L331-394, L1666, L1824-1828): `_load()` lacks `try/catch` + retry UI; write handlers lack locks/rollback/`SnackBar`; Kaiwa playback swallows TTS errors.
- `lib/features/curriculum/widgets/vocab_detail_sheet.dart` (L336-359), `lib/features/curriculum/widgets/grammar_detail_sheet.dart` (L348-371) -- mastery toggle lacks write lock, `try/catch`, and `SnackBar`.
- `lib/core/audio/japanese_tts_service.dart` -- `JapaneseTtsService` (L21-29, L66-89, L156-236): swallows errors and voice-load failures; needs `Future<bool>` or error propagation + voice-pack check.
- `lib/core/widgets/japanese_audio_button.dart` -- `JapaneseAudioButton` (L6-39): `StatelessWidget` with no playing indicator or error `SnackBar`.
- `lib/features/curriculum/widgets/kanji_detail_sheet.dart` -- `_KanjiDetailSheetState` (L46-56, L341-353, L560-584): needs `_isLoadingExtra` indicator + error state, and mastery write lock/`SnackBar`.
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- `_KanjiWritingSheetState` (L44-55, L75, L139-179, L304): needs stroke loading/error indicator and `SnackBar` on SRS failure.
- `lib/main.dart` & `lib/features/curriculum/course_onboarding_screen.dart` -- `_JpLearningAppState` (L68, L88-96) & `course_onboarding_screen.dart` (L149): persist `ThemeMode` in `SharedPreferences` and resolve effective brightness when toggling from `ThemeMode.system`.
- `test/` -- Existing `widget_test.dart`, `kanji_detail_sheet_test.dart`, `vocab_detail_sheet_test.dart`, `display_settings_test.dart` (patterns: `SharedPreferences.setMockInitialValues`, `NativeDatabase.memory()`, TTS overrides).

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/audio/japanese_tts_service.dart` & `lib/core/widgets/japanese_audio_button.dart` -- Return playback success/error from `JapaneseTtsService` (checking platform result and voice-pack availability while preserving test overrides) and convert `JapaneseAudioButton` to `StatefulWidget` with playing indicator + error `SnackBar` -- satisfies REQ-04, REQ-04a, INV-4.
- [x] `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` & `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- Add empty-list UI guard, `_isSubmitting` write locks on SRS/favorite actions, and `try/catch` optimistic rollback + error `SnackBar` -- satisfies REQ-01, REQ-03, REQ-03a, INV-4.
- [x] `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Add empty-state UI when `lines.isEmpty`, surface TTS error `SnackBar` while stopping auto-play/roleplay cleanly, and guard Kaiwa-done toggle against failures -- satisfies REQ-01, REQ-03a, REQ-04a, INV-4.
- [x] `lib/features/curriculum/home_screen.dart` & `lib/features/curriculum/lesson_detail_screen.dart` -- Wrap `_loadData()` and `_load()` in `try/catch` with error + Retry UI; add per-action write locks, rollback (including `_ReadingTab`), and `SnackBar` on write/TTS failures -- satisfies REQ-02, REQ-03, REQ-03a, REQ-04a, INV-4.
- [x] `lib/features/curriculum/widgets/kanji_detail_sheet.dart`, `lib/features/curriculum/widgets/kanji_writing_sheet.dart`, `lib/features/curriculum/widgets/vocab_detail_sheet.dart`, `lib/features/curriculum/widgets/grammar_detail_sheet.dart` -- Add loading/error indicators for async Kanji examples & stroke assets, and write locks + `try/catch` + `SnackBar` on mastery/SRS writes -- satisfies REQ-03, REQ-03a, REQ-04b, INV-4.
- [x] `lib/main.dart` & `lib/features/curriculum/course_onboarding_screen.dart` -- Persist `ThemeMode` in `SharedPreferences`, fix `_toggleTheme()` when starting from `ThemeMode.system` dark, and align onboarding icon check with `Theme.of(context).brightness` -- satisfies REQ-05.
- [x] `test/story_01_stability_test.dart` (and/or existing test files) -- Add widget tests covering all I/O Matrix cases (REQ-01..REQ-05) and run full `flutter test` -- verifies OKR-1 and INV-4.

**Acceptance Criteria:**
- REQ-01: WHEN `VocabFlashcardSheet`, `KanjiFlashcardSheet`, or `KaiwaSheet` receives an empty list, the screen shall render an empty-state message without indexing items or dividing by zero.
- REQ-02: IF `HomeScreen` or `LessonDetailScreen` database loading throws an exception, THEN the screen shall clear its loading spinner and render an error message with a working Retry button.
- REQ-03 / REQ-03a: WHILE an SRS, favorite, or mastery write is in flight, duplicate taps shall be ignored; IF the write throws, THEN local UI state shall revert and an error `SnackBar` shall appear.
- REQ-04 / REQ-04a: WHEN an audio button is tapped, a playing indicator shall show until speech completes; IF TTS fails or lacks a voice pack, THEN an error `SnackBar` shall appear and Kaiwa playback shall stop cleanly.
- REQ-04b: WHILE extra Kanji examples or stroke-order assets are loading, the sheet shall show a loading indicator instead of an empty-state message.
- REQ-05: WHEN the app starts in system Dark mode and the user taps the theme toggle once, the app shall switch to Light mode immediately and remain Light after restart.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (quick) — 0 high, 1 medium, 0 low, 0 false, 0 maybe-false
- `lib/features/curriculum/lesson_detail_screen.dart:2174-2177` (`_ReadingTab.build` no-quiz `'Đánh dấu đã đọc'`): `medium` | `patch` — Verified that `onPressed` calls `widget.onSubmitQuiz(100)` directly without `_isSubmitting` or `try/catch` + `SnackBar`. Patched via step-03 implementer.

## Design Notes

- **TTS error propagation:** `JapaneseTtsService.speak()` and `speakWithGender()` should return `Future<bool>` (or throw a typed error) and avoid swallowing exceptions when `speakerOverride` / `languageSpeakerOverride` / `genderSpeakerOverride` throws, so existing test hooks can simulate TTS failures directly.
- **Theme persistence:** Load saved `ThemeMode` from `SharedPreferences` (`'theme_mode'`) in `main()` before `runApp()` (matching `DisplaySettingsController` pattern) and resolve `ThemeMode.system` using `PlatformDispatcher.instance.platformBrightness` inside `_toggleTheme()` so tap 1 from system Dark switches to `ThemeMode.light`.

## Verification

**Commands:**
- `flutter test` -- expected: all existing and new Story 01 widget/unit tests pass with 0 failures.
- `flutter analyze` -- expected: no new analyzer errors or warnings.

**Manual checks (if no CLI):**
- Smoke test on Android/iOS simulator: launch in system Dark mode, tap theme toggle once -> Light immediately, restart -> stays Light; simulate TTS unavailable in Kaiwa -> playback stops cleanly with SnackBar.
