---
title: '03 — Full-screen practice sessions and SRS flow ergonomics'
type: feature
ticket: '3'
created: '2026-12-19'
status: built
baseline_revision: '61d9796e448c37d03716c9be130afd51e00088f0'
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

**Traces:** REQ-09, REQ-09a, REQ-10, REQ-10a, REQ-10b, REQ-11, REQ-11a, REQ-12, REQ-12a, INV-1, INV-3, OKR-2

**Problem:** Heavy focus sessions (Flashcards, Kanji Writing, Kaiwa Roleplay) run inside swipe-dismissible bottom sheets with no exit confirmation, allow blind SRS ratings before flipping without Undo, lack a Kanji Writing `"Chưa thuộc"` failure path, and cramp study content in a fixed 240px flashcard or 154px side-by-side revealed Kanji canvas.

**Approach:** Promote Flashcards, Kanji Writing, and Kaiwa Roleplay to full-screen `Scaffold` routes with `PopScope` exit confirmation, gate SRS buttons on `_isFlipped` with `StudyRepository` snapshot Undo, add `"Chưa thuộc"` (`quality: 1`) and `"Xem đáp án"` to Kanji Writing, resize Vocab flashcards to 50–58% viewport height with internal scrolling, and keep the revealed Kanji canvas at 260–300px with toggleable semi-transparent reference stroke overlays.

## Boundaries & Constraints

**Always:**
- `INV-1` — Every interactive study control shall maintain at least a 48x48dp tap target on mobile viewports.
- `INV-3` — Mobile screens at 360x640px and up to 1.3x system text scale shall render with zero RenderFlex overflow errors.
- Detail previews (`VocabDetailSheet`, `GrammarDetailSheet`, `KanjiDetailSheet`) remain modal bottom sheets.
- SRS SM-2 calculation rules in `StudyRepository.recordSrsReview` stay unchanged.

**Never:**
- Do not modify SQLite schema or curriculum seed data.
- Do not implement Story 4 (`ref: 4` — 48dp touch targets on `JapaneseAudioButton`/brush/toggles/tabs, 11px `FuriganaText`, 360px overflow in `HomeScreen`/detail sheets), Story 5 (`ref: 5` — Home declutter), or Story 6 (`ref: 6` — Lesson detail micro-UX).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-09 | Full-screen launch | Start Flashcards, Kanji Writing, or Kaiwa Roleplay from Lesson Detail or Home | Opens full-screen `MaterialPageRoute` (`Scaffold`); downward drag does not dismiss | Empty-list guard still renders empty state |
| REQ-09a | Mid-session exit | Tap Close or Back when progress > 0 (`_reviewedCount > 0`, active strokes, or active roleplay) | Shows confirmation dialog (`Tiếp tục` / `Thoát`); pops only on confirm | Pops immediately when 0 progress or finished |
| REQ-10 | Flip-gated SRS | Flashcard `_isFlipped == false` | `SrsActionBar` disables `'Chưa thuộc'` and `'Đã thuộc'` (`onTap: null`) | Taps ignored until card flips |
| REQ-10a | SRS Undo | Submit SRS rating, then tap `'Hoàn tác'` | Restores previous `SrsCard` in `StudyRepository`, reverts mastery if changed, returns to previous card | Error banner if DB restore fails |
| REQ-10b | Flashcard back | Flip Vocab or Kanji card; both reading & meaning off | Shows flip-back cue; Kanji back shows `JapaneseAudioButton`; shows hidden-display notice when both toggles off | Fallback to `item.character` if readings empty |
| REQ-11 / REQ-11a | Kanji failure & reveal | Before reveal; after reveal tap `'Chưa thuộc'` | Reveal button says `'Xem đáp án'`; revealed bar offers `'Chưa thuộc'` (`quality: 1`), `'Viết lại'`, `'Đã thuộc'` (`quality: 5`) | `_isSubmitting` prevents double-tap; error banner on DB fail |
| REQ-12 | Vocab card sizing | Render Vocab flashcard with long example on 375x667 | Card occupies 50–58% viewport height (`clamp(320, 440)`) with internal `SingleChildScrollView` and zero overflow | Outer `SingleChildScrollView` prevents screen overflow |
| REQ-12a | Kanji overlay reveal | Reveal Kanji writing answer on 375x667 | Canvas stays 260–300px square with semi-transparent reference strokes overlaid + toggle button | Handles missing stroke asset with faded glyph overlay |

</frozen-after-approval>

## Code Map

- `lib/repositories/study_repository.dart` -- `recordSrsReview` (L427–481), `getDueSrsCount` (L483–491), `getDueKanjiItems` (L494–507): add `getSrsCard` / `restoreSrsCard` snapshot helpers so Undo restores or deletes the prior `SrsCard` row without changing SM-2 math.
- `lib/core/widgets/study_sheet_header.dart` -- `StudySheetHeader` (L6–81): add `isFullScreen` (hides drag handle) and use `onClose ?? () => Navigator.of(context).maybePop()` so `PopScope` intercepts close taps.
- `lib/features/curriculum/lesson_detail_screen.dart` -- `_openFlashcards` (L313–334), `_openKanjiWriting` (L366–384), `_openKanjiFlashcards` (L386–407), `_openKaiwa` (L409–432): switch from `showModalBottomSheet` to `Navigator.of(context).push(MaterialPageRoute(...))`; keep `VocabDetailSheet`, `GrammarDetailSheet`, `KanjiDetailSheet` as `showModalBottomSheet`.
- `lib/features/curriculum/home_screen.dart` -- `_openDueKanjiReview` (L180–198), `_openFavoriteVocabReview` (L211–245), `_openFavoriteKanjiReview` (L247–279): switch to `await Navigator.of(context).push(MaterialPageRoute(...))` and keep `await _loadData()` on return so due counts refresh after Undo and `quality: 1`.
- `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` -- `_VocabFlashcardSheetState` (L47–301), `_FlashcardFront` (L310–399), `_FlashcardBack` (L404–539): wrap in `PopScope` + `Scaffold`, gate `SrsActionBar` on `_isFlipped`, add Undo history stack (`_lastUndo`), size card to 50–58% viewport height with internal `SingleChildScrollView`, add flip-back cue and hidden-display notice.
- `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- `_KanjiFlashcardSheetState` (L40–300), `_buildBackCard` (L365–435): wrap in `PopScope` + `Scaffold`, gate `SrsActionBar` on `_isFlipped`, add Undo (`_lastUndo`), add `JapaneseAudioButton`, flip-back cue, and hidden-display notice on back.
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- `_KanjiWritingSheetState` (L32–554), `_GenkouyoushiCanvas` (L654–890): wrap in `PopScope` + `Scaffold`, rename reveal CTA to `'Xem đáp án'`, replace side-by-side reveal with 260–300px overlay canvas + overlay toggle, add `'Chưa thuộc'` (`quality: 1`) alongside `'Viết lại'` and `'Đã thuộc'` (`quality: 5`).
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- `_KaiwaSheetState` (L44–384): wrap in `PopScope` + `Scaffold` (remove `maxHeight: 0.88` constraint), prompt exit confirmation when `_roleplayStarted && !_roleplayFinished`.

## Tasks & Acceptance

**Execution:**
- [x] `lib/repositories/study_repository.dart` -- Add `getSrsCard` and `restoreSrsCard` helpers for reversible SRS Undo without altering SM-2 calculation -- enables REQ-10a and Home due-count accuracy.
- [x] `lib/core/widgets/study_sheet_header.dart` -- Add `isFullScreen` flag (omits drag handle) and route default `onClose` through `maybePop()` -- supports REQ-09, REQ-09a across full-screen sessions.
- [x] `lib/features/curriculum/lesson_detail_screen.dart` & `lib/features/curriculum/home_screen.dart` -- Launch Flashcards, Kanji Writing, and Kaiwa Roleplay via `Navigator.push(MaterialPageRoute(...))` instead of `showModalBottomSheet`, preserving `await _loadData()` on Home -- satisfies REQ-09.
- [x] `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` & `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- Add `PopScope` + `Scaffold` exit confirmation, flip-gated `SrsActionBar`, `StudyRepository` Undo action, 50–58% viewport-height scrollable Vocab card, Kanji audio button, flip-back cue, and hidden-display notice -- satisfies REQ-09, REQ-09a, REQ-10, REQ-10a, REQ-10b, REQ-12, INV-1, INV-3.
- [x] `lib/features/curriculum/widgets/kanji_writing_sheet.dart` & `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Add `PopScope` + `Scaffold` exit confirmation; in Kanji Writing rename reveal button to `'Xem đáp án'`, keep canvas 260–300px with overlay reference strokes + toggle, and offer `'Chưa thuộc'` (`quality: 1`), `'Viết lại'`, `'Đã thuộc'` (`quality: 5`) -- satisfies REQ-09, REQ-09a, REQ-11, REQ-11a, REQ-12a, INV-1, INV-3.
- [x] `test/story_03_practice_sessions_test.dart` -- Add widget & repository tests covering full-screen non-dismissible routes, mid-session exit dialog, flip-gated SRS + Undo with `StudyRepository` & `HomeScreen` due-count refresh, Kanji `'Xem đáp án'` + `'Chưa thuộc'` (`quality: 1`), 375x667 Vocab flashcard scroll, and >= 260px Kanji overlay canvas; run `flutter test` + `flutter analyze` -- verifies REQ-09..REQ-12a, OKR-2, INV-1, INV-3.

**Acceptance Criteria:**
- REQ-09 / REQ-09a: WHEN a learner launches Flashcards, Kanji Writing, or Kaiwa Roleplay, the app shall push a full-screen route that never swipe-dismisses and prompts for confirmation when exiting mid-session with recorded progress.
- REQ-10 / REQ-10a / REQ-10b: WHILE unflipped, SRS rating buttons shall be disabled; AFTER rating, an Undo action shall restore the previous card and SRS state; the back shall show a flip-back cue, Kanji audio, and a notice when reading and meaning are both hidden.
- REQ-11 / REQ-11a / REQ-12 / REQ-12a: BEFORE reveal, Kanji Writing shall show `'Xem đáp án'`; AFTER reveal, it shall overlay reference strokes on a 260–300px canvas and offer `'Chưa thuộc'` (`quality: 1`), `'Viết lại'`, and `'Đã thuộc'` (`quality: 5`); Vocab flashcards shall size to 50–58% viewport height with zero overflow at 375x667.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (quick) — 0 high, 0 medium, 0 low, 0 false, 0 maybe-false
- No findings reported; all acceptance criteria (`REQ-09`–`REQ-12a`), invariants (`INV-1`, `INV-3`), and boundaries verified by inspection.

## Design Notes

- **Exit Confirmation (`PopScope`):** Each full-screen practice widget wraps its `Scaffold` in `PopScope(canPop: !_hasRecordedProgress, onPopInvokedWithResult: (didPop, _) async { if (!didPop) ... })` and passes `isFullScreen: true` to `StudySheetHeader` (`onClose: () => Navigator.of(context).maybePop()`). Existing widget tests that pump the sheet directly inside a `MaterialApp` continue to work because each sheet provides its own `Scaffold`.
- **Reversible SRS Undo (`StudyRepository`):** Before calling `recordSrsReview`, flashcard state captures `previousSrs = await studyRepository.getSrsCard(...)` and `wasMastered`. Tapping `'Hoàn tác'` restores `previousSrs` (or deletes the newly inserted row if `null`) via `restoreSrsCard`, reverts `onToggleMastered` if it changed, decrements `_reviewedCount`, and sets `_currentIndex` back with `_isFlipped = false`.

## Verification

**Commands:**
- `flutter test` -- expected: all existing tests and `test/story_03_practice_sessions_test.dart` pass with 0 failures.
- `flutter analyze` -- expected: 0 analyzer errors or warnings.

**Manual checks (if no CLI):**
- Complete a Vocab Flashcard, Kanji Writing, and Kaiwa Roleplay session on a 375x667 mobile simulator and verify smooth strokes, flip-gated ratings, Undo, due-count refresh on Home, and zero accidental dismissal.
