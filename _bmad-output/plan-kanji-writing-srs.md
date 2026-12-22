---
title: 'Kanji Writing Practice & SRS Review'
type: feature
ticket: ''
created: '2026-12-17'
status: built
baseline_revision: 'NO_VCS'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: ['quick']
review_loop_iteration: 0
context:
  - lib/core/db/tables.dart
  - lib/repositories/study_repository.dart
  - lib/features/curriculum/widgets/vocab_flashcard_sheet.dart
  - lib/features/curriculum/lesson_detail_screen.dart
  - lib/features/curriculum/home_screen.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Learners can currently only view a static Kanji grid in each lesson and cannot practice writing Kanji or review Kanji via SRS (`SrsCards` with `itemType = 'kanji'` is unused).

**Approach:** Add an offline freehand Kanji writing practice sheet (Phase 1 of the hybrid model: prompt with meaning/readings/stroke count, Genkouyoushi drawing canvas with undo/clear/optional trace hint, reveal-and-compare, and 4-level SRS rating updating `SrsCards` with `itemType = 'kanji'`), launched from both the lesson Kanji tab and a due-Kanji review entry on the home screen.

**Success signal:** A learner can open Kanji writing from a lesson's Kanji tab or from due Kanji on Home, draw strokes, reveal the target Kanji, rate recall (Quên/Khó/Tốt/Dễ), and see `SrsCards` (`itemType = 'kanji'`) persisted and due counts updated.

## Boundaries & Constraints

**Always:**
- Persist every Kanji writing review to `SrsCards` with `itemType = 'kanji'` via `StudyRepository.recordSrsReview`.
- Keep all drawing, comparison, and SRS scheduling 100% offline using existing Drift/SQLite tables (no schema migration).
- Reuse `AppPalette` and `Theme.of(context).colorScheme` for light/dark theme parity and existing SM-2 quality mapping (`1, 3, 4, 5`).

**Never:**
- Do not add automated stroke-order validation or bundle KanjiVG SVG datasets in this Phase 1 MVP (deferred to Phase 2).
- Do not modify `KanjiItems` or `SrsCards` table schemas.
- Do not break existing `VocabFlashcardSheet` behavior or `LessonDetailScreen` vocab flashcard flows.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | Lesson Kanji writing launch | Lesson has >= 1 `KanjiItem` | Tab 3 shows launch card; opens `KanjiWritingSheet` with lesson Kanji list | Empty `kanji` list hides launch card and shows empty state |
| REQ-02 | Canvas draw, undo, clear, trace hint | User drags pointer on canvas, taps Undo/Clear/Hint | Smooth strokes render on Genkouyoushi grid; Undo removes last stroke; Clear empties strokes; Hint toggles faint `kanji.character` guide | Empty canvas on Reveal is allowed (self-check) |
| REQ-03 | Reveal & SRS rating | User taps "Xem đáp án", then taps `Quên(1)` / `Khó(3)` / `Tốt(4)` / `Dễ(5)` | Target Kanji reveals; rating calls `recordSrsReview(itemType: 'kanji')` and advances to next card or completion summary | Repository errors caught/surfaced without crashing sheet |
| REQ-04 | Home due Kanji review | User has >= 1 due `SrsCards` row (`itemType = 'kanji'`, `nextReviewAt <= now`) | `HomeScreen` displays due Kanji count/action; tapping opens `KanjiWritingSheet` with due `KanjiItem`s and refreshes counts on close | When 0 due Kanji, home action shows caught-up state / disabled |

</frozen-after-approval>

## Code Map

- `lib/core/db/tables.dart` -- `KanjiItems` (`id`, `lessonId`, `character`, `onyomi`, `kunyomi`, `meaning`, `strokes`) & `SrsCards` (`userId`, `itemType`, `itemId`, SM-2 fields, `nextReviewAt`). Do not modify.
- `lib/repositories/study_repository.dart` -- `recordSrsReview`, `getDueSrsCount(userId)`. Add `getDueKanjiItems(userId)` (or `getDueSrsCards` + join with `kanjiItems`) and `getDueKanjiCount(userId)` without breaking `getDueSrsCount`.
- `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` -- Reference pattern for modal sheet header, progress bar, completion summary, and 4 `_SrsRatingButton`s (`1, 3, 4, 5`).
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- New modal bottom sheet + `CustomPainter` Genkouyoushi drawing canvas.
- `lib/features/curriculum/lesson_detail_screen.dart` -- Tab 3 Kanji grid (L167–186); add launch card for Kanji writing when `detail.kanji.isNotEmpty`.
- `lib/features/curriculum/home_screen.dart` -- `_loadData()` (L58–74) & `_ProgressHeroCard` / Kanji review CTA; wire due Kanji review launch and refresh on close.
- `test/widget_test.dart` -- Existing in-memory Drift + `SeedLoader` test suite.

## Tasks & Acceptance

**Execution:**
- [x] `lib/repositories/study_repository.dart` -- Add `getDueKanjiItems(String userId)` (joining `SrsCards` where `itemType == 'kanji'` and `nextReviewAt <= now` with `KanjiItems`) and `getDueKanjiCount(String userId)` -- Enables HomeScreen due-Kanji review without schema changes.
- [x] `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- Create `KanjiWritingSheet` with Genkouyoushi `CustomPainter` canvas (stroke list `List<List<Offset>>`, undo, clear, trace-hint toggle), prompt (meaning, On/Kun, stroke count), reveal toggle, and 4 SRS rating buttons calling `recordSrsReview(itemType: 'kanji')` -- Delivers core Phase 1 hybrid writing + SRS experience.
- [x] `lib/features/curriculum/lesson_detail_screen.dart` -- Add a Kanji writing launch card above the Kanji grid in Tab 3 (and/or launch action) opening `KanjiWritingSheet` with `detail.kanji` -- Connects lesson study to Kanji writing.
- [x] `lib/features/curriculum/home_screen.dart` -- Load due Kanji items/count in `_loadData()` and add a tappable "Ôn viết Kanji" action when due Kanji > 0 (or caught-up indicator), refreshing `_loadData()` after sheet closes -- Enables cross-lesson SRS Kanji review from Home.
- [x] `test/widget_test.dart` -- Add unit/widget tests covering `recordSrsReview(itemType: 'kanji')`, `getDueKanjiItems` (due vs future `nextReviewAt`), and `KanjiWritingSheet` reveal + SRS rating flow -- Verifies I/O matrix and prevents regressions.

**Acceptance Criteria:**
- REQ-01: WHEN a lesson has Kanji items, the system shall display a Kanji writing launch control in Tab 3 that opens `KanjiWritingSheet` for that lesson's Kanji.
- REQ-02: WHEN the learner draws on the Genkouyoushi canvas, the system shall render strokes in real time and support Undo, Clear, and toggling a faint trace hint.
- REQ-03: WHEN the learner taps "Xem đáp án" and selects a recall rating, the system shall persist the SM-2 update to `SrsCards` with `itemType = 'kanji'` and advance to the next Kanji or completion summary.
- REQ-04: WHEN the learner has due Kanji SRS cards, the system shall show the due count on `HomeScreen` and allow launching `KanjiWritingSheet` for those due items, refreshing counts upon completion.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (`quick`)
Counts: `high: 0`, `medium: 2`, `low: 0`, `false: 0`, `maybe-false: 0`

| Finding | Verdict | Route | Evidence |
|---------|---------|-------|----------|
| `kanji_writing_sheet.dart:132,481-491` vertical strokes hijacked by `SingleChildScrollView` | `medium` | `patch` | Verified: `GestureDetector(onPanStart, onPanUpdate)` inside `SingleChildScrollView` competes in gesture arena with `VerticalDragGestureRecognizer` when sheet overflows vertically. |
| `kanji_writing_sheet.dart:481-491,666-671` single-tap dot strokes ignored | `medium` | `patch` | Verified: `onPanStart` does not fire for taps `< kTouchSlop`, leaving `_StrokePainter`'s `stroke.length == 1` circle branch unreachable on tap. |

## Design Notes

- **Shared SRS rating UI**: `VocabFlashcardSheet` has `_SrsRatingButton` (`Quên: 1`, `Khó: 3`, `Tốt: 4`, `Dễ: 5`). Keep `KanjiWritingSheet` self-contained or extract a small shared `SrsRatingRow` widget if clean, without altering `VocabFlashcardSheet` behavior.
- **Canvas stroke representation**: Store `List<List<Offset>>` in widget state, clipped to the square Genkouyoushi box (`AspectRatio(1)`), and render via `CustomPainter` with `StrokeCap.round` and `StrokeJoin.round` so strokes look natural and Undo simply pops the last stroke.
- **Phase 2 readiness**: Keep `KanjiWritingSheet` modular so a future stroke-order animation overlay can plug into the canvas stack without rewriting SRS or repository logic.

## Verification

**Commands:**
- `flutter analyze` -- expected: No issues found.
- `flutter test` -- expected: All unit and widget tests pass.

**Manual checks (if no CLI):**
- Open a lesson with Kanji (e.g., N5 Lesson 1), launch Kanji writing from Tab 3, draw/undo/clear/toggle hint, reveal answer, rate SRS, and verify HomeScreen reflects due Kanji when `nextReviewAt <= now`.
