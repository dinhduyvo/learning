---
title: 'Vocab Mastery Filter & Home Course Selector Deduplication'
type: feature
ticket: ''
created: '2026-12-20'
status: built
baseline_revision: '1af542bc2b9604b7d257193fbfff1c5abb039004'
route: oneshot
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** In `LessonDetailScreen`, the vocabulary list shows all words without a filter for mastered ("Đã thuộc") vs unmastered ("Chưa thuộc") vs all ("Tất cả") items, and in `HomeScreen`, the course display and switcher is duplicated in both the AppBar subtitle (`Đang học: <course>`) and the `_ProgressHeroCard` top-left pill (`<course>`).

**Approach:** Add a compact vocab mastery filter (`Tất cả` / `Chưa thuộc` / `Đã thuộc`) on the right side of `_LessonSummaryBanner` in `lib/features/curriculum/lesson_detail_screen.dart` to filter the vocabulary list in-place without adding vertical height, and remove the duplicate course-switcher pill from `_ProgressHeroCard` in `lib/features/curriculum/home_screen.dart` while keeping the AppBar course switcher.

</frozen-after-approval>

## Implementation Notes

Selected `oneshot` route: the change is a small, localized UI polish (~70–90 lines across 2 screen files and existing widget tests) with low risk.

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick`): 0 findings.

## Verification

**Commands:**
- `flutter test test/story_05_home_dashboard_test.dart test/english_course_test.dart test/lesson_section_completion_test.dart` -- expected: all tests pass.
- `flutter analyze lib/features/curriculum/home_screen.dart lib/features/curriculum/lesson_detail_screen.dart` -- expected: no analyzer issues.
