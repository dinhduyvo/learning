---
title: 'Split Course Seed JSONs & Expand English B1/B2 to 14 Lessons Each'
type: feature
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: 'e971714bb542f85dff633d8ac018bcdbf9276716'
route: full
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran:
  - quick
review_loop_iteration: 0
context:
  - pubspec.yaml
  - lib/core/db/seed_loader.dart
  - assets/data/curriculum_seed.json
  - test/english_course_test.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** English `B1` and `B2` courses currently contain only 3 sample lessons each inside the shared `curriculum_seed.json`, making the curriculum incomplete and the single seed file hard to maintain.

**Approach:** Split course seeds into separate JSON files per course (`curriculum_seed.json` for Japanese `N5`/`N4`, `curriculum_en_b1.json` for English `B1`, and `curriculum_en_b2.json` for English `B2`), expand `B1` and `B2` to 14 Destination-aligned lessons each (original content, no IPA), and update `SeedLoader` + `pubspec.yaml` to load all course seed files with per-file version tracking.

**Success Signal:** `SeedLoader.seedFromAssetIfNeeded()` seeds 50 Japanese lessons (`N5`/`N4`), 14 English `B1` lessons (`b1_01`–`b1_14`), and 14 English `B2` lessons (`b2_01`–`b2_14`), each English lesson having vocab (no IPA), grammar, dialogue, and a reading passage with 3 comprehension questions.

## Boundaries & Constraints

**Always:**
- Keep `assets/data/curriculum_seed.json` containing only the 50 Japanese `N5`/`N4` lessons (remove the 6 temporary English lessons from it) so existing single-file tests (`widget_test.dart`, `display_settings_test.dart`, `home_lesson_status_test.dart`, `lesson_section_completion_test.dart`) continue to work via `seedFromJsonString`.
- Author 14 original `B1` units (`b1_01`–`b1_14`) and 14 original `B2` units (`b2_01`–`b2_14`) aligned with *Destination B1* and *Destination B2* topic modules (vocab with `reading: ""`, grammar, 4-line `kaiwa`, reading passage + `translationVi` + 3 multiple-choice `questions`).
- Track seed versions per course file in `AppMetadata` when loading multiple seed files so updating one course file does not get skipped by another course's version.

**Never:**
- Do not change the Drift DB schema (`schemaVersion` stays `5`).
- Do not copy copyrighted *Destination B1/B2* passages verbatim.
- Do not add phonetic/IPA fields to English vocabulary.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | Multi-file asset seeding | Fresh DB + `SeedLoader(db).seedFromAssetIfNeeded()` | Seeds 50 `ja` lessons, 14 `en` `B1` lessons (`1..14`), and 14 `en` `B2` lessons (`1..14`) | Transaction rollback on malformed JSON |
| REQ-02 | Upgrade from single-file v4 seed | DB already has `seed_version = "4"` (3 B1 + 3 B2); app runs `seedFromAssetIfNeeded()` | Per-course keys (`seed_version:en_b1`, `seed_version:en_b2`) are missing, so `B1` and `B2` expand to 14 lessons each while existing `LessonProgress` is preserved | `insertOnConflictUpdate` preserves user progress |
| REQ-03 | Legacy single-file test | Test calls `seedFromJsonString(curriculum_seed.json)` | Seeds 50 Japanese lessons and writes `seed_version` without requiring English files | No error expected |

</frozen-after-approval>

## Code Map

- `pubspec.yaml` -- Register `assets/data/curriculum_en_b1.json` and `assets/data/curriculum_en_b2.json` under `flutter.assets`.
- `assets/data/curriculum_seed.json` -- Remove `b1_01..b1_03` and `b2_01..b2_03` so it holds only the 50 Japanese lessons; bump `version` to `"5"`.
- `assets/data/curriculum_en_b1.json` -- New course seed file with 14 `B1` lessons (`b1_01`–`b1_14`, Destination B1 modules).
- `assets/data/curriculum_en_b2.json` -- New course seed file with 14 `B2` lessons (`b2_01`–`b2_14`, Destination B2 modules).
- `lib/core/db/seed_loader.dart` -- Support `defaultAssetPaths` list and `seedFromJsonStrings(Map<String, String> keyedJsons)` with per-course `AppMetadata` keys (`seed_version`, `seed_version:en_b1`, `seed_version:en_b2`), keeping `seedFromJsonString(String)` intact.
- `test/english_course_test.dart` -- Update seed loading to include `curriculum_en_b1.json` and `curriculum_en_b2.json`; assert 14 `B1` and 14 `B2` lessons, each with vocab, grammar, kaiwa, reading passage, and 3 questions, plus upgrade from v4.

## Tasks & Acceptance

**Execution:**
- [x] `assets/data/curriculum_seed.json`, `assets/data/curriculum_en_b1.json`, `assets/data/curriculum_en_b2.json`, `pubspec.yaml` -- Remove English lessons from `curriculum_seed.json` (bump to `"5"`), create `curriculum_en_b1.json` (14 B1 units) and `curriculum_en_b2.json` (14 B2 units) with original Destination-aligned content, and register both assets in `pubspec.yaml` -- Separates course seeds and completes B1/B2 coverage.
- [x] `lib/core/db/seed_loader.dart` -- Update `seedFromAssetIfNeeded` to load all 3 bundled course JSONs via a `seedFromJsonStrings` helper with per-course version keys while keeping `seedFromJsonString` backwards-compatible -- Ensures all courses seed and upgrade cleanly.
- [x] `test/english_course_test.dart` -- Update tests to load the split seed files and verify 14 B1 + 14 B2 lessons, reading quizzes, and v4 -> v5 seed upgrade -- Verifies REQ-01, REQ-02, REQ-03.

**Acceptance Criteria:**
- REQ-01: WHEN `SeedLoader.seedFromAssetIfNeeded()` runs on a fresh database, the system shall seed 50 Japanese lessons (`N5`/`N4`), 14 `B1` lessons, and 14 `B2` lessons.
- REQ-02: WHEN a database previously seeded with `"4"` runs `seedFromAssetIfNeeded()`, the system shall upsert all 14 `B1` and 14 `B2` lessons without losing existing `LessonProgress`.
- REQ-03: WHEN tests call `seedFromJsonString` with `curriculum_seed.json`, the system shall seed the 50 Japanese lessons without regression.

## Implementation Notes

## Plan Change Log

## Review Triage Log

Pass 1 (`quick`): 0 high, 0 medium, 0 low, 1 false, 0 maybe-false.
- `assets/data/curriculum_seed.json` omitted from filtered diff: **false**. Verified in working tree (`git diff --stat -- assets/data/curriculum_seed.json`: `-884/+2`, `"version": "5"`, 0 English lessons remaining) and all tests in `test/english_course_test.dart` pass.

## Verification

**Commands:**
- `flutter analyze` -- expected: 0 issues
- `flutter test test/english_course_test.dart test/lesson_section_completion_test.dart` -- expected: all tests pass
