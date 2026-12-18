---
title: 'Global Display Toggles for Reading and Vietnamese Meaning'
type: feature
ticket: ''
created: '2026-12-18'
status: built
baseline_revision: '65bfb755e85dad6f9aca5f43d842f72525b99df9'
route: full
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

**Problem:** Learners currently cannot globally hide Japanese readings (phiên âm: hiragana/katakana readings, onyomi/kunyomi) or Vietnamese meanings across lessons and study sheets, except for a single local front-card reading toggle in `VocabFlashcardSheet`.

**Approach:** Add a global `DisplaySettingsController` (`ChangeNotifier` persisted via `SharedPreferences`) and a compact reusable pair of `IconButton` toggles placed in `AppBar.actions` (`HomeScreen`, `LessonDetailScreen`) and study sheet header rows (`VocabFlashcardSheet`, `KanjiFlashcardSheet`, `KanjiWritingSheet`, `KaiwaSheet`) so learners can toggle reading and Vietnamese meaning anywhere without taking space from learning content.

**Success Signal:** Toggling either global icon button immediately shows/hides all corresponding readings or Vietnamese meanings across every lesson tab and study modal sheet, and the preference persists across app restarts.

## Boundaries & Constraints

**Always:**
- Both settings default to `true` (visible) when no saved preference exists.
- Toggling either button updates all mounted screens and sheets immediately via a single shared `DisplaySettingsController` (no stale per-screen copies).
- Place the 2 icon buttons only in existing header/action bars (`AppBar.actions` and modal sheet header `Row`s) so zero vertical/content space is taken from cards, lists, or canvases.
- Persist preferences using `SharedPreferences` (already a dependency).

**Never:**
- Do not add a new Drift SQLite table or bump `AppDatabase.schemaVersion`.
- Do not alter `AuthScreen` (no learning content there).
- Do not hide Japanese target text (`VocabItem.word`, `VocabItem.exampleJp`, `GrammarPoint.pattern`, `GrammarPoint.exampleJp`, `KanjiItem.character`, `KaiwaLine.textJp`).

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | Default first launch | No `SharedPreferences` keys saved | `showReading == true`, `showMeaningVi == true`; all readings & Vietnamese meanings visible | Fallback to `true` on read error |
| REQ-02 | Toggle reading off | Tap reading `IconButton` | `showReading` becomes `false`, persisted; `VocabItem.reading`, `KanjiItem.onyomi`/`kunyomi`, `KaiwaLine.reading` hidden | Keep in-memory state if disk write fails |
| REQ-03 | Toggle meaning off | Tap meaning `IconButton` | `showMeaningVi` becomes `false`, persisted; `VocabItem.meaning`/`exampleVi`, `GrammarPoint.explanation`/`exampleVi`, `KanjiItem.meaning`, `KaiwaLine.meaningVi` hidden | Keep in-memory state if disk write fails |
| REQ-04 | Cross-screen sync | Toggle in `LessonDetailScreen` or modal sheet | Underlying `LessonDetailScreen` and `HomeScreen` reflect the new state immediately | N/A |
| REQ-05 | Kanji writing prompt both off | `showReading == false` and `showMeaningVi == false` in `KanjiWritingSheet` | Show a compact fallback hint text in `_KanjiPromptCard` so the prompt is not an empty box | N/A |

</frozen-after-approval>

## Code Map

- `lib/core/settings/display_settings.dart` -- New `DisplaySettingsController` (`ChangeNotifier`) + `DisplaySettingsScope` (`InheritedNotifier`) + `DisplayToggleButtons` widget (`Row` of 2 compact `IconButton`s with tooltips and active/inactive styling).
- `lib/main.dart` -- Initialize `DisplaySettingsController` before `runApp` and wrap `MaterialApp` in `DisplaySettingsScope`.
- `lib/features/curriculum/home_screen.dart` -- Add `DisplayToggleButtons()` into `AppBar.actions` (lines 175–189) before theme/logout buttons.
- `lib/features/curriculum/lesson_detail_screen.dart` -- Add `actions: const [DisplayToggleButtons()]` to `AppBar` (lines 215–231); read `DisplaySettingsScope.of(context)` in `_VocabCard` (L573–706), `_GrammarCard` (L708–794), `_KanjiGridCard` (L796–885), and `_KaiwaPreviewCard` (L916–1013).
- `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` -- Replace local `_showReadingOnFront` (L33, L141–154) with `DisplayToggleButtons()` in header; gate `reading` (front & back) on `showReading` and `meaning` / `exampleVi` on `showMeaningVi`.
- `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- Add `DisplayToggleButtons()` to sheet header; gate `meaning` and `onyomi`/`kunyomi` on back card.
- `lib/features/curriculum/widgets/kanji_writing_sheet.dart` -- Add `DisplayToggleButtons()` to sheet header; gate `meaning` and `onyomi`/`kunyomi` in `_KanjiPromptCard` (L555–626) with fallback when both are off.
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Add `DisplayToggleButtons()` to sheet header; gate `line.reading` and `line.meaningVi` in `_KaiwaLineTile` (L629–742).

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/settings/display_settings.dart` -- Create `DisplaySettingsController` (with `SharedPreferences` load/save, `showReading`, `showMeaningVi`, `toggleReading()`, `toggleMeaningVi()`), `DisplaySettingsScope` (`InheritedNotifier`), and `DisplayToggleButtons` (2 compact `IconButton`s with Vietnamese tooltips) -- centralizes global state, persistence, and header UI without touching learning content space.
- [x] `lib/main.dart` -- Load `DisplaySettingsController` in `main()` and wrap `MaterialApp` with `DisplaySettingsScope` -- makes settings reactive across all routes and modal sheets.
- [x] `lib/features/curriculum/home_screen.dart` -- Add `DisplayToggleButtons()` to `AppBar.actions` -- gives users one-tap access from the home screen.
- [x] `lib/features/curriculum/lesson_detail_screen.dart` -- Add `DisplayToggleButtons()` to `AppBar.actions` and conditionally render reading/meaning fields in `_VocabCard`, `_GrammarCard`, `_KanjiGridCard`, and `_KaiwaPreviewCard` -- hides/shows phiên âm and nghĩa tiếng Việt across all 4 lesson tabs.
- [x] `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart` & `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart` -- Add `DisplayToggleButtons()` to headers, remove redundant `_showReadingOnFront` in `VocabFlashcardSheet`, and apply `showReading`/`showMeaningVi` to card faces -- keeps flashcard study consistent with global settings.
- [x] `lib/features/curriculum/widgets/kanji_writing_sheet.dart` & `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Add `DisplayToggleButtons()` to headers and apply `showReading`/`showMeaningVi` in `_KanjiPromptCard` (with both-off fallback) and `_KaiwaLineTile` -- completes coverage across all study sheets.
- [x] `test/display_settings_test.dart` -- Add unit & widget tests covering `DisplaySettingsController` persistence/defaults, `DisplayToggleButtons` toggling, and visibility behavior in `LessonDetailScreen` cards / study sheets -- verifies all I/O Matrix cases.

**Acceptance Criteria:**
- REQ-01: WHEN the app starts with no stored display preferences, the system shall display both readings and Vietnamese meanings across all lesson tabs and study sheets.
- REQ-02: WHEN the user taps the reading toggle `IconButton` on any screen or study sheet, the system shall immediately toggle reading visibility everywhere and persist the choice.
- REQ-03: WHEN the user taps the Vietnamese meaning toggle `IconButton` on any screen or study sheet, the system shall immediately toggle Vietnamese meaning visibility everywhere and persist the choice.

## Implementation Notes

## Plan Change Log

## Review Triage Log

- **Pass 1 (`quick`):** 0 high / 0 medium / 0 low / 0 false / 0 maybe-false — No findings.

## Design Notes

- **Icons & Visual State:** Use `Icons.translate_rounded` (or `Icons.subtitles_outlined` / `Icons.record_voice_over_outlined` for reading and `Icons.translate_rounded` for Vietnamese meaning) with clear active vs. muted state (e.g., `colorScheme.primary` when ON, `colorScheme.onSurfaceVariant` with `opacity` or `Icons.*_off` when OFF) and concise Vietnamese tooltips (`'Ẩn/Hiện phiên âm'`, `'Ẩn/Hiện nghĩa tiếng Việt'`).
- **Scope Access:** Using `InheritedNotifier<DisplaySettingsController>` (`DisplaySettingsScope.of(context)`) avoids threading callbacks through `Navigator.push` and `showModalBottomSheet`, and automatically rebuilds listening widgets when either flag changes.

## Verification

**Commands:**
- `flutter analyze` -- expected: 0 issues.
- `flutter test test/display_settings_test.dart` -- expected: all tests pass.
- `flutter test` -- expected: full test suite passes.
