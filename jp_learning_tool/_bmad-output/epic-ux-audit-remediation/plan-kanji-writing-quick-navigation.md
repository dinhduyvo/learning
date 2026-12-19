---
title: 'Kanji writing quick navigation'
type: feature
ticket: ''
created: '2026-12-19'
status: built
baseline_revision: '9c897b526c2fd7aeafb6a0be13b43946c558cacf'
route: oneshot
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran:
  - quick
review_loop_iteration: 0
context:
  - lib/features/curriculum/widgets/kanji_writing_sheet.dart
  - lib/features/curriculum/lesson_detail_screen.dart
  - test/kanji_detail_sheet_test.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Tapping the brush icon on a Kanji card or "Luyện viết chữ này" in `KanjiDetailSheet` opens `KanjiWritingSheet` with only that single Kanji (`[kanji]`), forcing the user to close the sheet and pick another word after finishing one; `KanjiWritingSheet` also lacks quick Previous/Next buttons to move between Kanji without rating SRS.

**Approach:** Pass the full lesson Kanji list with `initialIndex` when opening `KanjiWritingSheet` from a specific Kanji, and add Previous/Next navigation buttons inside `KanjiWritingSheet` when multiple Kanji are present. Success signal: opening practice from any Kanji starts on that character within `1 / N` (e.g., `2 / N`), Previous/Next buttons switch characters cleanly without closing the sheet, and existing + new widget tests pass.

</frozen-after-approval>

## Implementation Notes

Selected `oneshot` route because the change is localized to 3 files (`kanji_writing_sheet.dart`, `lesson_detail_screen.dart`, and widget tests) and under ~100 lines of straightforward UI state and parameter wiring.

Implemented:
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart`: added `initialIndex` (clamped in `initState`), extracted `_resetCanvasState()`, added `_goToKanji(int index)`, and added `Chữ trước` / `Chữ tiếp theo` 48x48 `IconButton`s flanking the progress counter when `widget.kanji.length > 1`.
- `lib/features/curriculum/lesson_detail_screen.dart`: updated `_openKanjiWriting` to accept `initialIndex`, and updated both `KanjiDetailSheet.onPracticeWriting` and `_KanjiGridCard.onPracticeWriting` to pass `detail.kanji` starting at the selected Kanji's index.
- `test/kanji_detail_sheet_test.dart`: updated assertions for opening the full lesson list at `initialIndex` and added assertions for `Chữ tiếp theo` / `Chữ trước` navigation.

## Plan Change Log

## Review Triage Log

## Verification

**Commands:**
- `flutter test test/kanji_detail_sheet_test.dart test/story_02_theme_and_kit_test.dart test/story_03_practice_sessions_test.dart test/story_04_responsive_and_a1y_test.dart` -- expected: all 23 tests pass with 0 failures
