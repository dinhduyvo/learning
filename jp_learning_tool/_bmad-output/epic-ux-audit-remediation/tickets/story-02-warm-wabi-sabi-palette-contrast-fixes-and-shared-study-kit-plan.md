---
title: '02 — Warm Wabi-Sabi palette, contrast fixes, and shared study kit'
type: refactor
ticket: '2'
created: '2026-12-19'
status: built
baseline_revision: '75307f3fa5d8c7e1cff04bb10360404b7a561af0'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-06, REQ-06a, REQ-07, REQ-08, REQ-08a, INV-2, OKR-2

**Problem:** The Light theme uses a monotonous cool-slate/Indigo-everywhere palette with flat surface hierarchy, multiple mastery/chip/stroke-order buttons fail >= 4.5:1 contrast, and the seven study sheets duplicate headers, SRS buttons, favorite buttons, status badges, and completion cards without `Material` splash clipping.

**Approach:** Upgrade Light mode to warm Washi neutrals with semantic Indigo/Matcha/Amber/Sakura/Slate-Teal accents and surface hierarchy, replace hardcoded `Colors.white` / low-contrast accent foregrounds with >= 4.5:1 pairs in Light and Dark modes, and extract a shared study UI kit (`StudySheetHeader`, `SrsActionBar`, `StatusBadge`, `StudyCompletionCard`, `FavoriteIconButton`) used across all seven study surfaces.

## Boundaries & Constraints

**Always:** `INV-2` — Text contrast floor: every study button, badge, and text label shall achieve at least 4.5:1 contrast in Light and Dark modes. Preserve existing Dark mode Sumi Ink legibility and Story 1 theme switching/persistence (`REQ-05`).

**Never:**
- Do not modify SQLite schema, SRS scheduling intervals, or curriculum seed data.
- Do not implement Story 3 (`ref: 3` — full-screen practice routes, flip-gated SRS, Kanji failure path, flashcard/canvas resizing), Story 4 (`ref: 4` — 48dp touch targets on audio/brush/toggles/tabs, 11px Furigana, 360px overflow), Story 5 (`ref: 5` — Home declutter), or Story 6 (`ref: 6` — Lesson detail micro-UX).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-06 | Light palette tokens | Render `AppTheme.lightTheme` | Canvas `#FAF9F6`, card `#FFFFFF`, border `#E7E5E4`, semantic accents defined | No error expected |
| REQ-06a | Surface hierarchy | Render interactive card vs passive info block | Distinct elevation/border/surface tone separation | No error expected |
| REQ-07 / INV-2 | Accent & button contrast | Mastery buttons, Kaiwa chips, stroke numbers, badges in Light & Dark | Computed WCAG contrast ratio >= 4.5:1 for every pair | Contrast unit test fails if < 4.5:1 |
| REQ-08 | Shared study kit | Render all 7 study sheets | Uniform `StudySheetHeader`, 52–56dp `SrsActionBar`, `StatusBadge`, `StudyCompletionCard` | Zero duplicate private SRS/Favorite widgets |
| REQ-08a | Splash clipping | Tap `SrsActionBar` or custom interactive study button | `InkWell` is enclosed in a `Material` with matching `borderRadius` | No unclipped ink bleed |

</frozen-after-approval>

## Code Map

- `lib/core/theme/app_theme.dart` -- `AppPalette` (L4–33), `AppTheme.lightTheme`/`darkTheme` (L38–76), `_buildTheme` (L78–214): cool-slate Light tokens, missing `onPrimary`/`onSecondary` & semantic accent foregrounds, flat `CardThemeData(elevation: 0)`.
- `lib/core/widgets/` -- Add `study_sheet_header.dart`, `srs_action_bar.dart`, `status_badge.dart`, `study_completion_card.dart` (plus `FavoriteIconButton`); keep `furigana_text.dart` & `japanese_audio_button.dart` sizing untouched (Story 4).
- `lib/features/curriculum/widgets/vocab_detail_sheet.dart` -- Header (L73–121), header/example tints (L135–138, L301–304), status pill (L142–181), `Colors.white` on `matcha` button (L379–383).
- `lib/features/curriculum/widgets/grammar_detail_sheet.dart` -- Header (L97–145), pattern card tint (L161–164), status pill (L164–205), `Colors.white` on `matcha` button (L318–322).
- `lib/features/curriculum/widgets/kanji_detail_sheet.dart` -- Header (L143–191), header tint (L207–210), status pill (L210–251), `Colors.white` on `matcha` button (L472–476).
- `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` -- Header (L172–218), completion card (L254–302), SRS bar (L354–385), `_FavoriteIconButton` (L390–413), `_SrsRatingButton` without `Material` (L659–694).
- `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- Header (L174–215), `_buildFinishedCard` (L257–299), SRS bar (L382–403), `_KanjiFavoriteIconButton` (L534–557), `_RateButton` without `Material` (L559–597).
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- Header (L238–281), SRS bar (L572–596), `_CompletionSummary` (L1093–1147), `_KanjiSrsRatingButton` without `Material` (L1149–1184), `_StrokeOrderHintPainter` `Colors.white` stroke numbers (L1285–1301).
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Header (`titleLarge`, L312–358), `ChoiceChip` `Colors.white` selected text (L540–556), roleplay completion view (L626–667), semantic Dialogue tint.
- `lib/features/curriculum/home_screen.dart` (L1091–1104, L1483–1495), `lesson_detail_screen.dart` (L1229–1248, L1642–1645, L2102, L2319), `course_onboarding_screen.dart` (L207, L308–319), `auth_screen.dart` (L308) -- Hardcoded `Colors.white` on `primary`/`secondary` in Dark mode & uniform `primary` block tints.
- `test/` -- Existing tests (`vocab_detail_sheet_test.dart`, `kanji_detail_sheet_test.dart`, `display_settings_test.dart`, `story_01_stability_test.dart`, `widget_test.dart`) use `AppTheme.lightTheme` and assert sheet titles/buttons.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/theme/app_theme.dart` -- Shift Light palette to warm Washi (`#FAF9F6`, `#FFFFFF`, `#E7E5E4`, `#1C1917`, `#57534E`), add `slateTeal` + contrast-verified `on*` / semantic accent tokens (`matcha` `#15803D`, `amber` `#B45309`, `slateTeal` `#0F766E` in Light; `#0F1117` foregrounds on Dark soft accents), set explicit `onPrimary`/`onSecondary` on `ColorScheme`, and add subtle elevation/border separation between interactive cards and passive containers -- satisfies REQ-06, REQ-06a, REQ-07, INV-2.
- [x] `lib/core/widgets/study_sheet_header.dart`, `lib/core/widgets/srs_action_bar.dart`, `lib/core/widgets/status_badge.dart`, `lib/core/widgets/study_completion_card.dart` -- Create shared study UI primitives: `StudySheetHeader` (uniform handle, padding, `titleMedium` w800, subtitle, `DisplayToggleButtons` + Close, optional divider), `SrsActionBar` (52–56dp buttons wrapped in `Material` for clean splash clipping), `StatusBadge` (unified mastery pill), `StudyCompletionCard`, and `FavoriteIconButton` -- satisfies REQ-08, REQ-08a.
- [x] `lib/features/curriculum/widgets/vocab_detail_sheet.dart`, `grammar_detail_sheet.dart`, `kanji_detail_sheet.dart` -- Adopt `StudySheetHeader` + `StatusBadge`, differentiate hero cards from passive explanation/example containers using semantic tones (Amber/Slate-Teal/neutral Washi), and fix `"Đã thuộc"`/`"Đã hiểu"` `FilledButton` foreground contrast in Light & Dark -- satisfies REQ-06a, REQ-07, REQ-08, INV-2.
- [x] `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart`, `kanji_flashcard_sheet.dart`, `kanji_writing_sheet.dart`, `kaiwa_sheet.dart` -- Adopt `StudySheetHeader`, 52–56dp `SrsActionBar`, `StudyCompletionCard`, and `FavoriteIconButton` (removing duplicate private widgets); fix `KaiwaSheet` `ChoiceChip` selected foreground and `_StrokeOrderHintPainter` stroke number contrast in Light & Dark -- satisfies REQ-07, REQ-08, REQ-08a, INV-2.
- [x] `lib/features/curriculum/home_screen.dart`, `lesson_detail_screen.dart`, `course_onboarding_screen.dart`, `auth_screen.dart` -- Replace hardcoded `Colors.white` on `primary`/`secondary` badges, icons, and button spinners with `colors.onPrimary` / `colors.onSecondary` and apply semantic accent roles on lesson/reading blocks -- satisfies REQ-06, REQ-06a, REQ-07, INV-2.
- [x] `test/story_02_theme_and_kit_test.dart` -- Add unit/widget tests verifying Light Washi tokens, >= 4.5:1 contrast ratios across all Light & Dark semantic pairs, `StudySheetHeader`/`SrsActionBar` (52–56dp + `Material` ancestor)/`StatusBadge`/`StudyCompletionCard` adoption across all 7 sheets, and run `flutter test` + `flutter analyze` -- verifies REQ-06, REQ-07, REQ-08, REQ-08a, OKR-2, INV-2.

**Acceptance Criteria:**
- REQ-06 / REQ-06a: WHEN Light mode renders Home, Lesson Detail, and study sheets, the canvas shall use `#FAF9F6`, interactive cards `#FFFFFF` with `#E7E5E4` border/elevation separation, and passive info blocks distinct muted/semantic tones.
- REQ-07 / INV-2: WHEN computing WCAG contrast for every mastery button, `ChoiceChip`, SRS button, badge, and stroke-order number in Light and Dark modes, every foreground/background pair shall achieve >= 4.5:1.
- REQ-08 / REQ-08a: WHEN inspecting all 7 study surfaces, each shall use `StudySheetHeader`, 52–56dp `Material`-wrapped `SrsActionBar` (where SRS applies), `StatusBadge` (where mastery status applies), and `StudyCompletionCard` (where session completion applies) with zero duplicate private SRS/Favorite widgets.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (quick) — 0 high, 2 medium, 0 low, 0 false, 0 maybe-false
- `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart:185-196`, `kanji_flashcard_sheet.dart:182-193`, `kanji_writing_sheet.dart:236-247`, `kaiwa_sheet.dart:316-327` (`StudySheetHeader` outer padding): `medium` | `patch` — Verified `StudySheetHeader` already applies `fromLTRB(20, 12, 12, 8)`, so wrapping it in outer `fromLTRB(20, 0, 20, ...)` doubles horizontal padding to `40px`/`32px`. Patched via step-03 implementer.
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart:425-448, 501-534`, `kaiwa_sheet.dart:354-366` (Light-mode `0.14` alpha banner/button tint): `medium` | `patch` — Verified `0.14` alpha tint over Light Washi lowers `amber`/`matcha` contrast below 4.5:1 (`INV-2`). Patched via step-03 implementer to use `isDark ? 0.14 : 0.08`.

## Design Notes

- **Semantic Contrast Helper (`AppPalette`):** Add `slateTeal = Color(0xFF0F766E)` / `slateTealSoft = Color(0xFF2DD4BF)`, darken Light `matcha` (`#15803D`) and `amber` (`#B45309`) for >= 4.5:1 white-text contrast, and expose `AppPalette.onAccent(Color bg)` (returning `Colors.white` or `darkBg` `#0F1117` based on luminance / `ThemeData.estimateBrightnessForColor`) so Dark soft accents (`#818CF8`, `#FB7185`, `#22C55E`, `#F59E0B`, `#2DD4BF`) always pair with `#0F1117` (> 6:1 contrast).
- **Surface Hierarchy (`REQ-06a`):** Set `CardThemeData(elevation: 0.5, shadowColor: Color(0x141C1917), ...)` in Light mode (`elevation: 0` in Dark) so interactive cards lift subtly off `#FAF9F6`, while passive explanation/meaning containers use `surfaceContainerLow` (`#F4F1EA` Light / `#222633` Dark) with no elevation.
- **Shared Kit Consolidation (`REQ-08`):** Placing `StudySheetHeader`, `SrsActionBar` (`minHeight: 54`, `Material` + `InkWell`), `StatusBadge`, `StudyCompletionCard`, and `FavoriteIconButton` in `lib/core/widgets/` removes 3 divergent SRS button classes, 2 favorite button classes, and 3 completion card implementations while keeping existing Vietnamese labels and callbacks intact for Story 1 & existing tests.

## Verification

**Commands:**
- `flutter test` -- expected: all existing tests and `test/story_02_theme_and_kit_test.dart` pass with 0 failures.
- `flutter analyze` -- expected: 0 analyzer errors or warnings.

**Manual checks (if no CLI):**
- Toggle Light and Dark modes across Home, Lesson Detail, and all 7 study sheets to confirm Warm Washi `#FAF9F6` hierarchy, >= 4.5:1 button legibility, and uniform sheet headers/ripples.
