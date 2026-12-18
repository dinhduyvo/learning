---
title: 'Lesson Section Completion Tracking & Auto Lesson Status'
type: feature
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: 'e09246abb8c37efe175bf01f07ea6ccd3ddff827'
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
  - lib/repositories/study_repository.dart
  - lib/features/curriculum/lesson_detail_screen.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** `LessonProgress` only tracks a manual whole-lesson status (`not_started`, `in_progress`, `completed`), with no way to track completion of individual lesson sections (Từ vựng, Ngữ pháp, Kanji, Kaiwa).

**Approach:** Add per-user manual completion tracking for each Vocab item ("Đã thuộc"), Grammar point ("Đã hiểu"), Kanji item ("Đã thuộc"), and Kaiwa section ("Đã xong"), and automatically synchronize `LessonProgress.status` between `in_progress` and `completed` based on all four sections.

**Success Signal:** Marking all items in Vocab, Grammar, Kanji, and Kaiwa (with empty sections defaulting to done) automatically sets `LessonProgress.status` to `'completed'`, and unmarking any item reverts it to `'in_progress'`.

## Boundaries & Constraints

**Always:**
- Manual mastery for Vocab/Kanji is independent of `SrsCards` SM-2 review state.
- Empty sections (0 items in Vocab, Grammar, Kanji, or Kaiwa for a lesson) default to completed (`true`).
- `LessonProgress.status` continues to use `'not_started' | 'in_progress' | 'completed'` so `HomeScreen` filters and stats remain intact.
- DB schema upgrade from v2 to v3 is additive and preserves existing `lesson_progress` and `srs_cards` rows.

**Never:**
- Do not auto-mark Vocab or Kanji as mastered from SRS `repetitions` or `intervalDays`.
- Do not keep the manual whole-lesson `'completed'` toggle button in `LessonDetailScreen` where it would conflict with automatic 4-section status.
- Do not hand-edit `lib/core/db/app_database.g.dart`; always regenerate with `build_runner`.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | Vocab section completion | All `VocabItems` of lesson marked `isDone = true` for `userId` | `isVocabDone == true` (`doneCount == totalCount`) | No error expected |
| REQ-02 | Grammar section completion | All `GrammarPoints` of lesson marked `isDone = true` for `userId` | `isGrammarDone == true` (`doneCount == totalCount`) | No error expected |
| REQ-03 | Kanji section completion | All `KanjiItems` of lesson marked `isDone = true` for `userId` | `isKanjiDone == true` (`doneCount == totalCount`) | No error expected |
| REQ-04 | Kaiwa section completion | `LessonProgress.kaiwaDone` toggled `true` for `(userId, lessonId)` | `isKaiwaDone == true` | No error expected |
| REQ-05 | Auto-complete & revert | 4th section becomes done; then 1 item is unmarked | `LessonProgress.status` becomes `'completed'`, then reverts to `'in_progress'` | Preserve `quizScore` and `kaiwaDone` |
| INV-1 | Empty section default | Lesson has 0 `KanjiItems` or 0 `KaiwaLines` | Empty section reports `isDone == true` without requiring user action | No error expected |
| INV-2 | SRS independence | User toggles Vocab/Kanji `"Đã thuộc"` | `SrsCards` table rows remain unchanged | No error expected |

</frozen-after-approval>

## Code Map

- `lib/core/db/tables.dart` -- Add `ItemMastery` table (`userId`, `itemType`, `itemId`, `isDone`, `updatedAt`, unique `{userId, itemType, itemId}`) and `kaiwaDone` boolean column on `LessonProgress`.
- `lib/core/db/app_database.dart` -- Register `ItemMastery`, bump `schemaVersion => 3`, add `if (from < 3)` migration (`createTable(itemMastery)` + `addColumn(lessonProgress, lessonProgress.kaiwaDone)`).
- `lib/core/db/app_database.g.dart` -- Regenerate via `dart run build_runner build --delete-conflicting-outputs`.
- `lib/repositories/study_repository.dart` -- Add `LessonSectionStatus`, `getLessonSectionStatus`, `setItemMastery`, `setKaiwaDone`, and `_syncLessonCompletion`. Keep `upsertLessonProgress` preserving `quizScore` and `kaiwaDone`.
- `lib/features/curriculum/lesson_detail_screen.dart` -- Load `LessonSectionStatus` in `_load`, add section completion chips in `_LessonSummaryBanner`/tabs, add `"Đã thuộc"`/`"Đã hiểu"`/`"Đã xong"` toggles on `_VocabCard`, `_GrammarCard`, `_KanjiGridCard`, and Kaiwa action row, and remove manual bottom completion toggle.
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Add optional `isKaiwaDone` and `onToggleKaiwaDone` callback so Kaiwa can also be marked done inside the sheet without breaking existing callers.
- `lib/features/curriculum/home_screen.dart` -- Reuse existing `_openLesson` + `_loadData()` on pop; no changes expected unless needed.
- `test/lesson_section_completion_test.dart` -- Unit, migration (v2 -> v3), and widget tests for section completion and auto-sync.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/db/tables.dart` & `lib/core/db/app_database.dart` & `lib/core/db/app_database.g.dart` -- Add `ItemMastery` table, `LessonProgress.kaiwaDone` column, v3 migration, and regenerate Drift code -- Persists per-user section and item completion state.
- [x] `lib/repositories/study_repository.dart` -- Implement `LessonSectionStatus`, `getLessonSectionStatus`, `setItemMastery`, `setKaiwaDone`, and `_syncLessonCompletion` -- Centralizes section progress and automatic lesson completion.
- [x] `lib/features/curriculum/lesson_detail_screen.dart` & `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Wire section status display, item/section toggle buttons, and remove manual bottom lesson-complete button -- Exposes all four section completion controls directly on the lesson screen.
- [x] `test/lesson_section_completion_test.dart` -- Add DB migration v2->v3, `StudyRepository` auto-sync/edge-case, and `LessonDetailScreen` widget tests -- Verifies all I/O matrix rows and regressions.

**Acceptance Criteria:**
- REQ-01: WHEN all vocabulary items in a lesson are marked `"Đã thuộc"`, the system shall display the Vocab section as completed with `doneCount == totalCount`.
- REQ-02: WHEN all grammar points in a lesson are marked `"Đã hiểu"`, the system shall display the Grammar section as completed with `doneCount == totalCount`.
- REQ-03: WHEN all Kanji items in a lesson are marked `"Đã thuộc"`, the system shall display the Kanji section as completed with `doneCount == totalCount`.
- REQ-04: WHEN Kaiwa is marked `"Đã xong"`, the system shall display the Kaiwa section as completed.
- REQ-05: WHEN all four sections are completed, the system shall automatically set `LessonProgress.status` to `'completed'` (reflected in `HomeScreen` on return); WHEN any item/section is unmarked so at least one section is incomplete, the system shall revert `LessonProgress.status` to `'in_progress'`.

## Implementation Notes

## Plan Change Log

## Review Triage Log

- **Pass 1 (`quick`)**: high=0, medium=0, low=0, false=0, maybe-false=0 — No unmet requirements, broken rules, or bugs found.

## Design Notes

- **Kaiwa storage:** Adding `kaiwaDone` (`BoolColumn`, default `false`) to `LessonProgress` avoids a separate single-purpose table since `LessonProgress` is already keyed by `{userId, lessonId}`.
- **Item mastery storage:** A single `ItemMastery` table keyed by `{userId, itemType, itemId}` (`itemType`: `'vocab' | 'grammar' | 'kanji'`) handles all three item-level sections uniformly without modifying read-only curriculum tables.
- **Auto-sync safety:** `_syncLessonCompletion` updates `LessonProgress.status` using `upsertLessonProgress` (which preserves `quizScore` and `kaiwaDone`), only transitioning to `'completed'` when `allSectionsDone` is true, and to `'in_progress'` when false.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: exits 0 and updates `lib/core/db/app_database.g.dart`
- `flutter analyze` -- expected: no errors
- `flutter test test/lesson_section_completion_test.dart test/home_lesson_status_test.dart test/widget_test.dart` -- expected: all tests pass
