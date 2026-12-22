---
title: '04 — Mobile touch targets, Furigana legibility, and 360px responsive fixes'
type: refactor
ticket: '4'
created: '2026-12-19'
status: built
baseline_revision: '2db29a213737f6049eecb264ed1fafa66d82331a'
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

**Traces:** REQ-13, REQ-14, REQ-14a, REQ-15, REQ-15a, INV-1, INV-2, INV-3, OKR-2

**Problem:** High-frequency study controls (`JapaneseAudioButton`, `DisplayToggleButtons`, `FavoriteIconButton`, Kanji brush, and Lesson tabs) measure 28–42dp, `FuriganaText` renders 9.5px ruby text without `ExcludeSemantics` or `Semantics` on custom controls, and 360x640 viewports at 1.3x font scale trigger horizontal overflows and Kanji grid/canvas clipping.

**Approach:** Enforce >= 48x48dp tap targets across all study controls and Lesson tabs, raise `FuriganaText` ruby floor to 11px with `ExcludeSemantics` and `Semantics` labels/states on custom interactive widgets, wrap/flex overflowing rows on Home and Kaiwa, and scale Kanji grid extent for 1.3x text while clamping only the Kanji writing canvas glyph.

## Boundaries & Constraints

**Always:**
- `INV-1` — Every interactive study control shall maintain at least a 48x48dp tap target on mobile viewports.
- `INV-2` — Every study button, badge, and text label shall achieve at least 4.5:1 contrast in Light and Dark modes.
- `INV-3` — Mobile screens at 360x640px and up to 1.3x system text scale shall render with zero RenderFlex overflow errors.

**Never:**
- Do not pursue formal WCAG AAA certification or desktop keyboard-only traversal overhaul.
- Do not modify SQLite schema, SRS scheduling math, or curriculum seed data.
- Do not implement Story 5 (`ref: 5` — Home dashboard declutter, SRS launcher badge, filter chip text labels, CEFR greeting) or Story 6 (`ref: 6` — removing `onDoubleTap` / summary banner, Kanji 96x96 hero, Grammar example filtering, Kaiwa auto-scroll/Replay/Skip).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-13 | Study touch targets | Render `JapaneseAudioButton`, `DisplayToggleButtons`, `FavoriteIconButton`, Kanji brush, Lesson tabs, mastery/filter/hero pills | Every control tap box measures >= 48x48dp via `getSize` | Visual icon size stays compact inside 48dp hit box |
| REQ-14 | Furigana ruby floor | Render `FuriganaText` on 14px sentence (or with smaller `furiganaStyle`) | Ruby font size >= 11px | Clamps caller `furiganaStyle.fontSize` up to 11px |
| REQ-14a | Screen-reader semantics | Inspect Semantics tree of `FuriganaText` and custom `InkWell`/`GestureDetector` study controls | Ruby text wrapped in `ExcludeSemantics` (base word read once); custom controls expose `button`/`toggled`/`selected`/`enabled`/`label` | No duplicate ruby announcement |
| REQ-15 | 360px horizontal layout | Render Home (`_FavoriteReviewCard`, Hero), `KaiwaSheet` status/completion rows, `KanjiWritingSheet` toolbar at 360x640 | Controls wrap or flex cleanly with zero `RenderFlex` overflow | Ellipsis or wrap on long speaker/course names |
| REQ-15a | 1.3x font scale | Pump all screens & sheets on 360x640 with `TextScaler.linear(1.3)` | Zero `FlutterError` overflow or Kanji grid clipping; only `_GenkouyoushiCanvas` glyph clamps `textScaler` | Study cards/heroes remain scalable |

</frozen-after-approval>

## Code Map

- `lib/core/widgets/japanese_audio_button.dart` -- `_JapaneseAudioButtonState.build` (L60–86): `IconButton` constrained to `32x32` with `VisualDensity.compact`; lacks `Semantics`.
- `lib/core/widgets/furigana_text.dart` -- `FuriganaText.build` (L186–245): `rubyStyle` uses `math.max(9.5, baseFontSize * 0.62)` (L209); ruby `Text(seg.reading!)` (L227) lacks `ExcludeSemantics`.
- `lib/core/settings/display_settings.dart` -- `DisplayToggleButtons.build` (L79–110): two `IconButton`s use `VisualDensity.compact` (<48dp) and lack `Semantics(toggled: ...)`.
- `lib/core/widgets/favorite_icon_button.dart` -- `FavoriteIconButton.build` (L16–30): `IconButton` uses `VisualDensity.compact` (<48dp) and lacks `Semantics(toggled: isFavorite)`.
- `lib/core/widgets/srs_action_bar.dart` -- `_SrsActionButton.build` (L67–114): custom `Material`+`InkWell` (minHeight 54) lacks `Semantics(button: true, enabled: enabled, label: option.label)`.
- `lib/core/widgets/status_badge.dart` -- `StatusBadge.build` (L36–51): `Row(mainAxisSize: MainAxisSize.min)` without `Flexible` on `Text` risks overflow at 1.3x.
- `lib/features/curriculum/home_screen.dart` -- `AppBar` title `InkWell` (L316–365), `_ProgressHeroCard` pill/percent rows (L677–773, L832–877), `_FavoriteReviewCard` `Row`+`Wrap` (L888–950), `_FilterChipItem` (L1068–1095), `_DueKanjiReviewCard` (L1264–1318), `_LessonCard` (L1411–1492), `_CourseSwitcherSheet` (L1554–1640): <48dp pills/chips, 360px overflow in `_FavoriteReviewCard`/Hero, missing `Semantics`.
- `lib/features/curriculum/lesson_detail_screen.dart` -- `AppBar.bottom` `Tab(height: 36)` (L483–530, L945–990), Kanji `SliverGrid` `mainAxisExtent: 224` (L760–766), `_MasteryToggleChip` (L1018–1060), `_KanjiGridCard` brush `28x28` (L1584–1600), `_FlashcardLaunchCard`/`_VocabCard`/`_GrammarCard`/`_KanjiGridCard`/`_KaiwaChatBubble`/`_ReadingTab` options: <48dp tabs/brush/chips, 1.3x grid clipping, missing `Semantics`.
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- Toolbar buttons (L455–481), `_GenkouyoushiCanvas` (L840–945): toolbar buttons default <48dp height; fallback glyph `Text` (L906–921, L933–945) lacks `TextScaler.noScaling`; canvas lacks `Semantics`.
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- `"Đã xong"` / `"Làm lại"` / `"Ẩn/Hiện gợi ý"` buttons (L369–395, L581–585, L644–654), roleplay status `Row` (L560–587), `_KaiwaLineTile` (L771–857): <48dp button heights, 360px status `Row` overflow, missing `Semantics`.
- `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` (L395) & `kanji_flashcard_sheet.dart` (L405) -- `GestureDetector(onTap: _toggleFlip)` lacks `Semantics(button: true, ...)`.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/widgets/japanese_audio_button.dart`, `lib/core/settings/display_settings.dart`, `lib/core/widgets/favorite_icon_button.dart`, `lib/core/widgets/srs_action_bar.dart`, `lib/core/widgets/status_badge.dart` -- Enforce `minWidth: 48, minHeight: 48` on audio/display/favorite `IconButton`s, add `Semantics` (`button`, `toggled`, `enabled`, `label`) on audio/display/favorite/`_SrsActionButton`, and wrap `StatusBadge` text in `Flexible` -- satisfies REQ-13, REQ-14a, REQ-15a, INV-1.
- [x] `lib/core/widgets/furigana_text.dart` -- Raise minimum ruby font size to `11.0` (including clamping `furiganaStyle.fontSize`), wrap ruby `Text` in `ExcludeSemantics`, and expose unified `Semantics(label: text)` -- satisfies REQ-14, REQ-14a.
- [x] `lib/features/curriculum/home_screen.dart` -- Stack `_FavoriteReviewCard` button `Wrap` below header `Row`, wrap Hero top/percent/AppBar rows in `Flexible`/`Wrap`, enforce >= 48dp on course switcher pill and `_FilterChipItem`, and add `Semantics` on custom `InkWell` controls -- satisfies REQ-13, REQ-14a, REQ-15, REQ-15a, INV-1, INV-3.
- [x] `lib/features/curriculum/lesson_detail_screen.dart` -- Raise `Tab(height: 48)` (and `AppBar.bottom` `PreferredSize`), Kanji brush `IconButton` to `48x48`, and `_MasteryToggleChip` to `minHeight: 48`; scale Kanji `SliverGrid` `mainAxisExtent` with `MediaQuery.textScalerOf(context)` to prevent 1.3x clipping; add `Semantics` on custom interactive cards/chips/options -- satisfies REQ-13, REQ-14a, REQ-15a, INV-1, INV-3.
- [x] `lib/features/curriculum/widgets/kanji_writing_sheet.dart`, `kaiwa_sheet.dart`, `vocab_flashcard_sheet.dart`, `kanji_flashcard_sheet.dart` -- Ensure `minimumSize: Size(48, 48)` on toolbar/roleplay buttons, wrap `KaiwaSheet` roleplay status `Row` with `Flexible` + ellipsis, clamp `textScaler: TextScaler.noScaling` only on `_GenkouyoushiCanvas` glyph `Text`, and add `Semantics` on flip cards/canvas/dialogue tiles -- satisfies REQ-13, REQ-14a, REQ-15, REQ-15a, INV-1, INV-3.
- [x] `test/story_04_responsive_and_a11y_test.dart` -- Add widget tests verifying >= 48x48dp `getSize` on all required controls, `FuriganaText` >= 11px ruby + single-read `Semantics`, `Semantics` states on custom controls, and zero `FlutterError` overflows across Home, Lesson Detail, Flashcards, Kanji Writing, and Kaiwa on 360x640 at `textScaler` `1.0` and `1.3`; run `flutter test` + `flutter analyze` -- verifies REQ-13..REQ-15a, OKR-2, INV-1, INV-3.

**Acceptance Criteria:**
- REQ-13 / INV-1: WHEN inspecting rendered sizes of audio, Kanji brush, display toggle, favorite, and Lesson tab widgets, every tap box shall measure >= 48x48dp.
- REQ-14 / REQ-14a: WHEN rendering `FuriganaText` on a 14px sentence and inspecting the Semantics tree, ruby font size shall be >= 11px, ruby text shall be wrapped in `ExcludeSemantics`, and custom interactive controls shall expose `Semantics` labels/states.
- REQ-15 / REQ-15a / INV-3: WHEN pumping all screens and study sheets on a 360x640 viewport at `textScaler` `1.0` and `1.3`, zero `RenderFlex` overflow or clipping errors shall occur while only the Kanji writing canvas glyph clamps `textScaler`.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (quick) — 0 high, 1 medium, 1 low, 0 false, 0 maybe-false
- `lib/core/settings/display_settings.dart:88-121`, `lib/core/widgets/favorite_icon_button.dart:21-36` (`excludeSemantics: true` on `Semantics` wrapping `IconButton`): `medium` | `patch` — Verified `excludeSemantics: true` without `onTap` discards `IconButton`'s `SemanticsAction.tap`, blocking TalkBack/VoiceOver activation (`REQ-14a`). Patched via step-03 implementer to remove `excludeSemantics: true` (or merge `toggled` with `IconButton`'s own `Semantics`).
- `test/story_04_responsive_and_a1y_test.dart:498-514` (missing `TextScaler.noScaling` assertion on `_GenkouyoushiCanvas` glyph): `low` | `patch` — Verified test only asserted `titleText.textScaler == isNull` and did not assert `TextScaler.noScaling` on the canvas glyph `Text` (`REQ-15a`). Patched via step-03 implementer.

## Design Notes

- **48dp Hit Targets Without Visual Bloat (`REQ-13`):** Keep icon sizes (`20–22dp`) intact while setting `constraints: const BoxConstraints(minWidth: 48, minHeight: 48)` (and removing `VisualDensity.compact`) on `IconButton`s, `Tab(height: 48)` on Lesson tabs, and `minimumSize: const Size(48, 48)` on compact `TextButton`/`OutlinedButton` controls.
- **Furigana Semantics (`REQ-14a`):** Wrap `Text(seg.reading!)` in `ExcludeSemantics` inside `WidgetSpan` and wrap the `Text.rich` in `Semantics(label: text, excludeSemantics: true)` only if `Text.rich` would otherwise split words across `WidgetSpan` boundaries; if `excludeSemantics: true` is used on the parent, the screen reader reads the full Japanese sentence cleanly once.
- **1.3x Kanji Grid Scaling (`REQ-15a`):** Compute `final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 2.0);` for `SliverGridDelegateWithMaxCrossAxisExtent(mainAxisExtent: 224 + (textScale > 1.0 ? (textScale - 1.0) * 140 : 0) + 16)` (accounting for the taller 48dp brush row) so grid cards expand cleanly without clamping card text.

## Verification

**Commands:**
- `flutter test` -- expected: all existing tests and `test/story_04_responsive_and_a11y_test.dart` pass with 0 failures.
- `flutter analyze` -- expected: 0 analyzer errors or warnings.

**Manual checks (if no CLI):**
- Run on a 360x640 mobile simulator at 1.3x system font scale and walk through Home, Lesson Detail, Flashcards, Kanji Writing, and Kaiwa with zero overflow or clipped text.
