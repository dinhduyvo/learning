---
title: 'Fix Kanji Writing Canvas Size & Touch/Stylus Input'
type: bugfix
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: '0715ba5e5dbb5a6fab646dac38c5d22918c5c455'
route: oneshot
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: ['quick']
review_loop_iteration: 0
context:
  - lib/features/curriculum/widgets/kanji_writing_sheet.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** In `KanjiWritingSheet`, `_GenkouyoushiCanvas` is fixed at `210x210` (too small for comfortable finger/S-pen writing) and uses a raw `Listener` without active-pointer tracking, gesture-arena claiming, or palm/multi-pointer filtering, causing accidental straight lines between resting hand/palm and S-pen or on initial touch/scroll.

**Approach:** Make `_GenkouyoushiCanvas` (and `_KanjiAnswerCard`) larger and responsive to available sheet width, and replace the raw multi-pointer `Listener` with single-pointer, gesture-owning stroke capture that ignores extra pointers/palm touches and prevents the outer `SingleChildScrollView` from scrolling during a stroke.

**Success signal:** The writing canvas fills a comfortable responsive size (up to ~300–320px), only draws the exact path of the active touch/stylus pointer without spurious straight lines from palm/secondary touches or scroll, and widget tests + `flutter analyze` pass.

</frozen-after-approval>

## Implementation Notes

- Oneshot route selected: estimated change is under 100 lines across `lib/features/curriculum/widgets/kanji_writing_sheet.dart` and widget tests.
- Updated `lib/features/curriculum/widgets/kanji_writing_sheet.dart`: made `_GenkouyoushiCanvas` responsive (`min(maxWidth, screenHeight * 0.43)` clamped to `220..330`, with proportional hint/answer font sizing) and converted `_GenkouyoushiCanvas` to a `StatefulWidget` with `RawGestureDetector(EagerGestureRecognizer)` + single active pointer tracking + stylus palm rejection + `event.down` guard.
- Added widget test in `test/widget_test.dart` verifying larger canvas size and palm+stylus pointer isolation.
- Verified with `flutter analyze` (0 issues) and `flutter test` (12/12 passed).

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick` lens): 0 high, 1 medium, 1 low, 0 false, 0 maybe-false.
  - Finding 1 (`medium`, patched): `_GenkouyoushiCanvasState` did not clear `_activePointerId`/`_activePointerKind` in `didUpdateWidget` when `enabled` became `false` or `character` changed, risking permanent input lockout if a pointer was held during reveal. Added `didUpdateWidget` reset.
  - Finding 2 (`low`, patched): `maxCanvas.clamp(220.0, 330.0)` could overflow if `constraints.maxWidth < 220.0`. Changed to `math.min(constraints.maxWidth, (screenHeight * 0.43).clamp(220.0, 330.0))`.

## Verification

**Commands:**
- `flutter analyze lib/features/curriculum/widgets/kanji_writing_sheet.dart test/widget_test.dart` -- expected: No issues found
- `flutter test` -- expected: All tests pass
