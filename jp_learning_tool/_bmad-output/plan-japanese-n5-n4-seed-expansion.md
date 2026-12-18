---
title: 'Split Japanese Course Seeds (N5/N4) & Expand to Minna no Nihongo Parity with KanjiVG Strokes'
type: feature
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: '860f22681b67b3e01c3fde915be000abae6c3646'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: ['quick']
review_loop_iteration: 0
context:
  - pubspec.yaml
  - lib/core/db/seed_loader.dart
  - lib/core/kanji/kanji_stroke_service.dart
  - assets/data/kanji_strokes.json
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Japanese N5 (lessons 1–25) and N4 (lessons 26–50) in `assets/data/curriculum_seed.json` currently contain only sample data (151 vocab, 96 grammar, 61 kanji total) and `assets/data/kanji_strokes.json` has only 61 entries, leaving the curriculum far below *Minna no Nihongo* I & II coverage.

**Approach:** Split Japanese course data into `assets/data/curriculum_ja_n5.json` and `assets/data/curriculum_ja_n4.json`, expand all 50 lessons to *Minna no Nihongo* I & II quantities with original Vietnamese explanations and examples, synchronize KanjiVG stroke data for every Kanji into `assets/data/kanji_strokes.json`, and update `SeedLoader`, `pubspec.yaml`, and tests.

**Success Signal:** `SeedLoader.seedFromAssetIfNeeded()` seeds 25 N5 and 25 N4 lessons with Minna-scale vocab (35–55/lesson), grammar (5–7/lesson), and kanji (4–8/lesson), 100% of seeded Kanji have valid normalized strokes in `kanji_strokes.json`, and `flutter test` passes.

## Boundaries & Constraints

**Always:**
- Keep the Drift DB schema unchanged (`schemaVersion` stays `5`).
- Author original Vietnamese explanations and example sentences aligned to *Minna no Nihongo* I (N5, lessons 1–25) and II (N4, lessons 26–50) topics.
- Track per-course seed versions in `AppMetadata` (`seed_version:ja_n5`, `seed_version:ja_n4`, `seed_version:en_b1`, `seed_version:en_b2`) and preserve existing `LessonProgress` via `insertOnConflictUpdate`.
- Ensure 100% of `kanji[].character` entries in both Japanese seed files exist in `assets/data/kanji_strokes.json` with normalized `[0..1]` stroke coordinates (`KanjiVG (CC BY-SA 3.0)`).

**Never:**
- Do not copy copyrighted *Minna no Nihongo* textbook prose or example sentences verbatim.
- Do not leave `curriculum_seed.json` registered in `pubspec.yaml` or `SeedLoader.defaultAssetPaths`.
- Do not modify the 4 existing uncommitted UI files (`app_theme.dart`, `home_screen.dart`, `lesson_detail_screen.dart`, `kanji_writing_sheet.dart`).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | Multi-file seeding | Fresh DB + `SeedLoader(db).seedFromAssetIfNeeded()` | Seeds 25 `N5`, 25 `N4`, 14 `B1`, and 14 `B2` lessons with full vocab/grammar/kanji/kaiwa | Transaction rollback on malformed JSON |
| REQ-02 | Upgrade from v5 seed | DB has `seed_version = "5"` in `AppMetadata` | `seed_version:ja_n5` and `seed_version:ja_n4` are absent, so N5 & N4 upsert without losing `LessonProgress` | `insertOnConflictUpdate` preserves progress |
| REQ-03 | Kanji stroke coverage | `KanjiStrokeService.ensureLoaded()` | Every Kanji character in `curriculum_ja_n5.json` and `curriculum_ja_n4.json` resolves to a non-empty `List<List<Offset>>` | Missing character fails validation test |

</frozen-after-approval>

## Code Map

- `assets/data/curriculum_seed.json` -- Legacy combined Japanese seed (`version: "5"`, 50 lessons); split into `curriculum_ja_n5.json` and `curriculum_ja_n4.json` and remove.
- `assets/data/curriculum_ja_n5.json` -- New N5 seed (`n5_01`–`n5_25`), matching `SeedLoader` JSON schema (`version`, `lessons[]`).
- `assets/data/curriculum_ja_n4.json` -- New N4 seed (`n4_01`–`n4_25`), matching `SeedLoader` JSON schema.
- `assets/data/kanji_strokes.json` -- KanjiVG normalized `[0..1]` stroke paths (`{"attribution": "KanjiVG (CC BY-SA 3.0)", "strokes": {...}}`).
- `lib/core/db/seed_loader.dart` -- Update `defaultAssetPaths` and `_assetVersionKeys` (`seed_version:ja_n5`, `seed_version:ja_n4`); keep `seedFromJsonString` working for single-file tests.
- `pubspec.yaml` -- Replace `assets/data/curriculum_seed.json` with `assets/data/curriculum_ja_n5.json` and `assets/data/curriculum_ja_n4.json`.
- `test/widget_test.dart`, `test/course_onboarding_test.dart`, `test/display_settings_test.dart`, `test/english_course_test.dart`, `test/home_lesson_status_test.dart`, `test/lesson_section_completion_test.dart` -- Update references from `curriculum_seed.json` and exact sample-count assertions (`vocab.length == 4`, `seed_version == '5'`, etc.) to match split files and expanded counts.

## Tasks & Acceptance

**Execution:**
- [x] `assets/data/curriculum_ja_n5.json` -- Create N5 course seed (25 lessons, `n5_01`–`n5_25`), expanding each lesson to 35–55 vocab, 5–7 grammar, and 4–5 kanji (100–125 total N5 kanji) with original Vietnamese explanations/examples and existing kaiwa -- Achieves *Minna no Nihongo I* coverage.
- [x] `assets/data/curriculum_ja_n4.json` -- Create N4 course seed (25 lessons, `n4_01`–`n4_25`), expanding each lesson to 35–55 vocab, 5–7 grammar, and 7–9 kanji (180–225 total N4 kanji) with original Vietnamese explanations/examples and existing kaiwa -- Achieves *Minna no Nihongo II* coverage.
- [x] `assets/data/kanji_strokes.json` -- Fetch/extract normalized `[0..1]` stroke coordinates from KanjiVG (CC BY-SA 3.0) for all new N5 and N4 kanji characters while preserving existing 61 entries -- Ensures 100% Kanji writing support (REQ-03).
- [x] `assets/data/curriculum_seed.json`, `pubspec.yaml`, `lib/core/db/seed_loader.dart` -- Remove `curriculum_seed.json`, register `curriculum_ja_n5.json` and `curriculum_ja_n4.json` in `pubspec.yaml`, and update `SeedLoader.defaultAssetPaths` and `_assetVersionKeys` (`seed_version:ja_n5`, `seed_version:ja_n4`) -- Enables independent per-course seeding and v5 upgrade (REQ-01, REQ-02).
- [x] `test/widget_test.dart`, `test/course_onboarding_test.dart`, `test/display_settings_test.dart`, `test/english_course_test.dart`, `test/home_lesson_status_test.dart`, `test/lesson_section_completion_test.dart`, `test/japanese_seed_validation_test.dart` -- Update existing tests to load `curriculum_ja_n5.json` / `curriculum_ja_n4.json` and add validation tests verifying lesson/vocab/grammar/kanji quantities, unique IDs, non-empty fields, v5 upgrade preservation, and 100% KanjiVG stroke coverage -- Verifies REQ-01, REQ-02, REQ-03.

**Acceptance Criteria:**
- REQ-01: WHEN `SeedLoader.seedFromAssetIfNeeded()` runs on a fresh DB, the system shall seed 25 `N5` lessons, 25 `N4` lessons, 14 `B1` lessons, and 14 `B2` lessons.
- REQ-02: WHEN a DB previously seeded with `seed_version = "5"` runs `seedFromAssetIfNeeded()`, the system shall upsert all 50 Japanese lessons and write `seed_version:ja_n5` and `seed_version:ja_n4` without losing `LessonProgress`.
- REQ-03: WHEN `KanjiStrokeService.ensureLoaded()` runs, every Kanji character in `curriculum_ja_n5.json` and `curriculum_ja_n4.json` shall have at least 1 stroke in `kanji_strokes.json`.

## Implementation Notes

## Plan Change Log

## Review Triage Log

- Pass 1 (quick): 0 high, 2 medium, 0 low, 0 false, 0 maybe-false.
  - `assets/data/curriculum_ja_n4.json` (`n4_43_v01` / `n4_43_v10`): **medium** -> **patch** — Verified `n4_43_v01` has `"word": "落ちます"` with `"exampleJp": "ボタンが取れそうです。"` while `n4_43_v10` also has `"落ちます"`.
  - `assets/data/curriculum_ja_n4.json` (`n4_49_v03` / `n4_49_v18`): **medium** -> **patch** — Verified `n4_49_v03` and `n4_49_v18` both define `"word": "ご覧になります"` (`"ごらんになります"`).

## Design Notes

- Author N5 and N4 lessons in batches of 5 lessons via Python generator/validator scripts (kept in scratch/temp, not committed) so each batch is checked for unique IDs, valid readings, and target counts before writing the final JSONs.
- For KanjiVG strokes, download official KanjiVG SVG files for missing Unicode codepoints (or KanjiVG release archive), parse `<path d="...">` into sampled `[x, y]` points normalized by KanjiVG's `109x109` viewBox (`x/109.0, y/109.0`), matching existing entries in `kanji_strokes.json`.

## Verification

**Commands:**
- `flutter test` -- expected: all unit and widget tests pass including `test/japanese_seed_validation_test.dart` and `test/english_course_test.dart`.
- `flutter analyze` -- expected: 0 errors, 0 new warnings.
