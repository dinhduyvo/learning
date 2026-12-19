---
title: 'Study UX Improvements: Kanji 1-10 Scoring, No Exit Confirm, Mastered Filter'
type: feature
ticket: ''
created: '2026-12-20'
status: built
baseline_revision: 'e3e0a3510369939d9827b4db6e0203dc768df250'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Kanji writing lacks quantitative stroke-quality feedback (1–10 score), exiting study sessions (Kanji writing, Flashcards, Kaiwa) triggers an unnecessary confirmation dialog, and Lesson Flashcards/Kanji writing include already-mastered items by default.

**Approach:** Extend `KanjiStrokeService` to return normalized stroke accuracy so `KanjiWritingSheet` computes and displays a transient 1–10 score upon completion; remove `showStudyExitDialog` confirmations across Kanji writing, Vocab/Kanji flashcards, and Kaiwa while preserving audio cleanup; and filter out mastered items by default in lesson study sessions with an in-screen toggle to include them.

## Boundaries & Constraints

**Always:**
- Keep per-stroke validation and immediate rejection of incorrect strokes in `KanjiStrokeService.evaluateStroke` (Approach A).
- Compute the 1–10 Kanji writing score purely in-memory for the current attempt and reset it on retry or character switch (no DB persistence).
- Preserve `_cleanupSessionAudio()` when closing `KaiwaSheet` without the exit confirmation dialog.
- Keep Home SRS due review and Home Favorites sessions unfiltered (`masteredIds` not passed there).
- When opening `KanjiWritingSheet` for a specific mastered Kanji from `KanjiDetailSheet`, include it by default so the sheet does not open empty.

**Never:**
- Do not modify `showStudyExitDialog` callers outside the study sheets or alter SRS scheduling/DB schemas.
- Do not dynamically remove an item from the active session list mid-session when the user marks it mastered (only rebuild the active list on init, toggle change, or restart).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| KANJI-SCORE-01 | Accurate Kanji completion | All strokes match reference, 0 mistakes, no hint | Score 8–10 (int 1..10) shown in completion banner | If reference strokes missing, hide score |
| KANJI-SCORE-02 | Completion with mistakes/hint | Strokes match after >=1 wrong stroke or hint enabled | Score penalized (>=1, <=10) and displayed | Clamped to `[1, 10]` |
| EXIT-01 | Close study sheet mid-session | Tap close/back during active Kanji, Flashcard, or Kaiwa | Pops immediately without confirmation dialog | Kaiwa cleans up audio on pop |
| FILTER-01 | Lesson has unmastered + mastered items | `masteredIds` non-empty, some unmastered | Active list excludes `masteredIds` by default; toggle off | Toggle on rebuilds full list |
| FILTER-02 | All lesson items mastered | `masteredIds` covers 100% of items | Shows all-mastered empty state + button to include mastered | No blank/broken card |
| FILTER-03 | Practice single mastered Kanji | `includeMasteredByDefault: true` from `KanjiDetailSheet` | Sheet opens with that Kanji ready to write | Normal behavior |

</frozen-after-approval>

## Code Map

- `lib/core/kanji/kanji_stroke_service.dart` -- `StrokeMatchResult` & `evaluateStroke`: add `double? accuracy` (`0.0..1.0`) computed from `dStart`, `dEnd`, `cosSim`, `meanDist` (or dot distance).
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- Track per-stroke accuracies, `_mistakeCount`, `_usedHint`; compute 1–10 score on completion; remove `PopScope` exit dialog; add `masteredIds` & `includeMasteredByDefault`, filter list + toggle UI + all-mastered state.
- `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- Remove `PopScope` exit dialog; filter `widget.kanji` by `masteredIds` with in-screen toggle + all-mastered state.
- `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` -- Remove `PopScope` exit dialog; filter `widget.vocab` by `masteredIds` with in-screen toggle + all-mastered state.
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Remove `showStudyExitDialog` from `PopScope`; pop directly and run `_cleanupSessionAudio()`.
- `lib/features/curriculum/lesson_detail_screen.dart` -- Pass `masteredIds` (and `includeMasteredByDefault` for single mastered Kanji) to `KanjiWritingSheet`.
- `test/story_03_practice_sessions_test.dart` -- Update exit-dialog assertions (lines 299–347) to verify immediate exit without dialog; add tests for mastered filtering.
- `test/widget_test.dart` -- Add unit tests for `KanjiStrokeService.evaluateStroke` accuracy & Kanji 1–10 scoring.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/kanji/kanji_stroke_service.dart` -- Add `accuracy` (`0.0..1.0`) to `StrokeMatchResult` and compute it in `evaluateStroke` -- Enables quantitative 1–10 scoring without breaking existing boolean `isMatch`.
- [x] `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- Add 1–10 score calculation/display, remove exit confirm `PopScope`, and add `masteredIds` filtering with toggle -- Delivers scoring, instant exit, and mastered filtering in Kanji writing.
- [x] `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- Remove exit confirm `PopScope` and add mastered-item filtering with toggle -- Delivers instant exit and mastered filtering in Kanji flashcards.
- [x] `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` -- Remove exit confirm `PopScope` and add mastered-item filtering with toggle -- Delivers instant exit and mastered filtering in Vocab flashcards.
- [x] `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Remove exit confirm dialog while keeping `_cleanupSessionAudio()` on pop -- Delivers instant exit in Kaiwa safely.
- [x] `lib/features/curriculum/lesson_detail_screen.dart` -- Pass `masteredIds` and `includeMasteredByDefault` to `KanjiWritingSheet` -- Connects lesson mastery state to Kanji writing.
- [x] `test/story_03_practice_sessions_test.dart` and `test/widget_test.dart` -- Update exit tests and add tests for 1–10 scoring, immediate exit, and mastered filter toggle -- Verifies all I/O matrix cases.

**Acceptance Criteria:**
- KANJI-SCORE: WHEN a user finishes all reference strokes of a Kanji, the system shall display a score from 1 to 10 reflecting geometric stroke accuracy, mistakes, and hint usage, and reset it on retry or navigation.
- EXIT: WHEN a user closes or navigates back from Kanji writing, Vocab flashcard, Kanji flashcard, or Kaiwa, the system shall exit immediately without showing an exit confirmation dialog.
- FILTER: WHEN opening Vocab flashcard, Kanji flashcard, or Kanji writing from a lesson, the system shall exclude mastered items by default and provide an in-screen toggle to include them.

## Implementation Notes

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick`): 0 high / 0 medium / 0 low / 0 false / 0 maybe-false — No findings; all ACs, invariants, and I/O matrix cases verified.

## Design Notes

- **Scoring formula (1–10):** For each matched stroke, `evaluateStroke` returns `accuracy` in `0.0..1.0` (1.0 = exact match; penalized linearly by `dStart`, `dEnd`, `meanDist`, and `1 - cosSim`). Upon completing all strokes, `raw = avgAccuracy * 10 - mistakeCount * 0.5 - (usedHint ? 1.5 : 0.0)`, rounded and clamped to `1..10`.
- **Mastered filter placement:** Show a compact `FilterChip` / `SwitchListTile` ("Bao gồm từ đã thuộc (N)") only when the source list contains at least one item in `widget.masteredIds`, keeping Home SRS due/favorites clean. When all items are mastered and `_includeMastered` is false, render an empty-state card with a primary button to turn on "Bao gồm từ đã thuộc".
- **Kaiwa exit:** Removing `PopScope` confirmation in `KaiwaSheet` requires calling `_cleanupSessionAudio()` in `dispose()` or `onPopInvokedWithResult` when `canPop: true` so active TTS/recording stops cleanly.

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found.
- `flutter test test/story_03_practice_sessions_test.dart test/widget_test.dart test/kaiwa_recording_test.dart` -- expected: All tests pass.
