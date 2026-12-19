---
title: '05 — Home dashboard declutter and navigation alignment'
type: feature
ticket: '5'
created: '2026-12-19'
status: built
baseline_revision: '0557dc547e4d279999b7e59af493b933066ee465'
route: full
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-16, REQ-16a, REQ-16b, REQ-17, REQ-17a, INV-1, INV-3, OKR-3

**Problem:** On mobile, `HomeScreen`'s tall hero and summary cards push Lesson 01 below the fold, the Hero `"Cần ôn: X thẻ"` badge is non-interactive, the four status filter chips show icons and counts without visible labels, and the header's active course indicator opens Profile Settings while displaying `こんにちは,` even on English CEFR courses.

**Approach:** Compact the Hero, Due Kanji, and Favorites cards so Lesson 01 fits above the fold on 390x844px; wire the `"Cần ôn: X thẻ"` badge to launch due-vocabulary SRS review via a new `StudyRepository.getDueVocabItems` query; add concise Vietnamese labels to all four filter chips with zero overflow; split the header into an avatar/settings trigger and a course-switcher trigger; and localize the header greeting to `Hello,` for English CEFR courses.

## Boundaries & Constraints

**Always:**
- `INV-1`: Every interactive study/navigation control on `HomeScreen` (course switcher pill/header, due SRS badge, filter chips, profile/settings button) shall maintain at least a 48x48dp tap target.
- `INV-3`: Zero `RenderFlex overflow` warnings on 360x640px viewports and up to 1.3x system text scale.
- Preserve course switching persistence (`updateTargetLevel`), all `_ProfileSettingsSheet` options, due Kanji review behavior, and favorite review behavior.

**Never:**
- Do not modify SQLite schema, SRS scheduling intervals, or curriculum seed data.
- Do not implement Story 6 (`ref: 6` — `LessonDetailScreen` visible mastery check, Grammar example filtering, Kaiwa auto-scroll).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-16 | Above-the-fold Lesson 01 | Render `HomeScreen` on 390x844px with due Kanji & Favorites present | Lesson 01 card is visible in viewport without scrolling | Compact spacing only; no hidden cards |
| REQ-16a | Tappable due SRS badge | Tap `"Cần ôn: X thẻ"` with due vocab items | Opens `VocabFlashcardSheet` with due vocab items; reloads on return | If 0 due vocab & due Kanji > 0, open due Kanji |
| REQ-16b | Labeled status filters | Inspect 4 status filter chips at 360px & 1.3x scale | Visible labels (`Tất cả`, `Đang học`, `Hoàn thành`, `Chưa học`) + counts | Horizontal scroll / wrap prevents overflow (`INV-3`) |
| REQ-17 | Header course switcher | Tap active course indicator (`Đang học: ...`) in AppBar | Opens `_CourseSwitcherSheet`; avatar/settings button opens `_ProfileSettingsSheet` | Both targets >= 48x48dp (`INV-1`) |
| REQ-17a | Localized greeting | Switch between JLPT (e.g. N5) and CEFR (e.g. A1/B1) | Greeting is `こんにちは, <name>` for JLPT and `Hello, <name>` for CEFR | Falls back to `_CourseSwitcherSheet._cefrOrder` check |

</frozen-after-approval>

## Code Map

- `lib/repositories/study_repository.dart` -- `getDueSrsCount` (L545–553), `getDueKanjiItems` (L556–571). Add `getDueVocabItems(String userId)` joining `vocabItems` + `srsCards` (`itemType == 'vocab'`, `nextReviewAt <= now`).
- `lib/features/curriculum/home_screen.dart`:
  - `_loadData` (L74–98) & review launchers (L165–227) -- Load `_dueVocab` alongside `_dueKanji`; add `_openDueVocabReview()` launching `VocabFlashcardSheet` (reuse `_openFavoriteVocabReview` pattern).
  - `AppBar` (L314–376) -- Separate `CircleAvatar` / settings button (`_openProfileSettings`, >= 48x48dp) from the greeting + `'Đang học: ...'` course indicator (`_openCourseSwitcher`, >= 48x48dp); localize greeting via `_isEnglishCourse`.
  - `_ProgressHeroCard` (L603–948) -- Compact vertical padding/gaps/typography so Lesson 01 renders above the fold on 390x844px; wrap `"Cần ôn: $dueSrsCount thẻ"` badge in `Material` + `InkWell` (>= 48dp height or hit target) calling `onTapDueSrs`.
  - `_FavoriteReviewCard` (L950–1024) & `_DueKanjiReviewCard` (L1026–1142) -- Compact vertical margins/padding to preserve above-the-fold Lesson 01 budget while keeping 48dp buttons and `'Ôn viết Kanji (N chữ đến hạn)'` text intact.
  - Filter chips (`L448–498`, `_FilterChipItem` L1178–1234) -- Render visible label + count (`Tất cả`, `Đang học`, `Hoàn thành`, `Chưa học`) with `SingleChildScrollView(scrollDirection: Axis.horizontal)` or responsive sizing so 360px at 1.3x scale has zero overflow; keep tooltips (`'$label ($count)'`) and icons intact for existing tests.
- `test/home_lesson_status_test.dart`, `test/english_course_test.dart`, `test/story_03_practice_sessions_test.dart`, `test/widget_test.dart` -- Existing tests asserting filter tooltips/icons, `'Đang học: ...'`, `'Ôn viết Kanji (1 chữ đến hạn)'`, and `'Cần ôn: 1 thẻ'`. Keep compatible.

## Tasks & Acceptance

**Execution:**
- [x] `lib/repositories/study_repository.dart` -- Add `getDueVocabItems(String userId)` returning due `VocabItem`s ordered by earliest `nextReviewAt` -- enables due-vocab SRS review launch from Home.
- [x] `lib/features/curriculum/home_screen.dart` -- (1) Compact `_ProgressHeroCard`, `_DueKanjiReviewCard`, and `_FavoriteReviewCard` spacing/padding so Lesson 01 is visible above the fold on 390x844px; (2) load `_dueVocab` and wire `"Cần ôn: X thẻ"` badge to launch `VocabFlashcardSheet` (falling back to due Kanji if only Kanji is due); (3) add concise visible labels to all 4 `_FilterChipItem` chips in a zero-overflow layout; (4) split AppBar into a 48dp profile/settings button and a 48dp active-course button opening `_CourseSwitcherSheet`, with `Hello,` greeting on CEFR courses -- satisfies REQ-16, REQ-16a, REQ-16b, REQ-17, REQ-17a, INV-1, INV-3.
- [x] `test/story_05_home_dashboard_test.dart` -- Add widget tests for 390x844 above-the-fold Lesson 01 (with due Kanji + Favorites), tapping `"Cần ôn: X thẻ"` to launch due-vocab `VocabFlashcardSheet`, 4 labeled filter chips at 360px & 1.3x scale, AppBar course switcher vs profile settings separation, and `Hello,` greeting on CEFR A1 -- verifies REQ-16, REQ-16a, REQ-16b, REQ-17, REQ-17a, OKR-3, INV-1, INV-3.

**Acceptance Criteria:**
- REQ-16 (OKR-3): WHEN `HomeScreen` renders on a 390x844px viewport with due Kanji and Favorites cards present, the Lesson 01 card shall be visible on screen without scrolling.
- REQ-16a (OKR-3): WHEN a learner taps the Hero `"Cần ôn: X thẻ"` badge with due vocabulary items, `HomeScreen` shall open `VocabFlashcardSheet` with those due items and refresh counts upon return.
- REQ-16b: WHEN inspecting the four lesson status filter chips, each chip shall display a visible Vietnamese label (`Tất cả`, `Đang học`, `Hoàn thành`, `Chưa học`) and count with >= 48dp tap target and zero overflow at 360px / 1.3x scale.
- REQ-17 / REQ-17a: WHEN a learner taps `'Đang học: ...'` in the Home AppBar, `_CourseSwitcherSheet` shall open; tapping the profile avatar/settings button shall open `_ProfileSettingsSheet`; and WHILE an English CEFR course is active, the greeting shall display `Hello, <name>` instead of `こんにちは, <name>`.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (quick) — 0 high, 2 medium, 0 low, 0 false, 0 maybe-false
- `lib/features/curriculum/home_screen.dart:185-220` (`_openDueSrsReview`): `medium` | `patch` — Verified `_openDueSrsReview` passes `_isEnglishCourse ? 'en-US' : 'ja-JP'` to `VocabFlashcardSheet` for unfiltered `_dueVocab` and falls back to `_openDueKanjiReview()` even when `_isEnglishCourse` is `true`. Patched via step-03 implementer to filter `_dueVocab` by active course language (`_courseDueVocab`, falling back to `_dueVocab` with inferred language if needed) and guard the Kanji fallback with `!_isEnglishCourse`.
- `lib/features/curriculum/home_screen.dart:1532, 1559` (`_CourseSwitcherSheet.build`): `medium` | `patch` — Verified `SingleChildScrollView` wraps `Column(mainAxisSize: MainAxisSize.min, ...)` containing `Flexible(child: ListView.separated(shrinkWrap: true, ...))`, creating nested scrollables and a `Flexible` inside unbounded constraints. Patched via step-03 implementer to restore `Padding` in `_CourseSwitcherSheet.build`.

## Design Notes

- **Above-the-fold 390x844px budget:** AppBar (~56px) + top padding (12px) + compact `_ProgressHeroCard` (~205px: tighter `14px` padding, `28px` percent text, `10px` gaps, compact next-lesson row) + compact `_DueKanjiReviewCard` (~68px) + compact `_FavoriteReviewCard` (~68px) + filter chips (~52px) + `"Danh sách bài học"` header (~36px) leaves ~220px+ above the fold for Lesson 01 (`~100px`) on an 844px screen (~730px body height).
- **Due SRS badge touch target (`INV-1`):** Wrap the `"Cần ôn: $dueSrsCount thẻ"` badge in `Material` + `InkWell` with `ConstrainedBox(minWidth: 48, minHeight: 48)` (or `MaterialTapTargetSize.padded` / `InkWell` inside a 48dp-tall `Wrap` row) so it visually stays a compact pill while meeting the 48dp hit target.
- **Filter chip overflow (`INV-3`):** With visible labels (`Tất cả`, `Đang học`, `Hoàn thành`, `Chưa học`) + counts, 4 equal `Expanded` chips in 360px at 1.3x text scale would overflow. Place the 4 chips in a horizontal `SingleChildScrollView` (`Row` with `8px` spacing), keeping each chip `minHeight: 48` and `minWidth: 48`.

## Verification

**Commands:**
- `flutter test test/story_05_home_dashboard_test.dart test/home_lesson_status_test.dart test/english_course_test.dart test/story_03_practice_sessions_test.dart test/story_04_responsive_and_a1y_test.dart test/widget_test.dart` -- expected: all tests pass with 0 failures.
- `flutter analyze` -- expected: 0 analyzer errors or warnings.
