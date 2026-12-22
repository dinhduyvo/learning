---
title: "UX Audit — JP Learning Tool"
template: ux-audit
label: "UX Audit"
version: 1.0.0
category: ux-audit
status: final
created: "2026-12-19"
updated: "2026-12-19"
sources:
  - lib/main.dart
  - lib/core/theme/app_theme.dart
  - lib/core/settings/display_settings.dart
  - lib/core/widgets/furigana_text.dart
  - lib/core/widgets/japanese_audio_button.dart
  - lib/features/auth/auth_screen.dart
  - lib/features/curriculum/course_onboarding_screen.dart
  - lib/features/curriculum/home_screen.dart
  - lib/features/curriculum/lesson_detail_screen.dart
  - lib/features/curriculum/widgets/vocab_detail_sheet.dart
  - lib/features/curriculum/widgets/vocab_flashcard_sheet.dart
  - lib/features/curriculum/widgets/grammar_detail_sheet.dart
  - lib/features/curriculum/widgets/kanji_detail_sheet.dart
  - lib/features/curriculum/widgets/kanji_flashcard_sheet.dart
  - lib/features/curriculum/widgets/kanji_writing_sheet.dart
  - lib/features/curriculum/widgets/kaiwa_sheet.dart
---

# UX Audit — JP Learning Tool

## Table of Contents

- [Executive scorecard](#executive-scorecard) — overall verdict, dimension scores, top blockers, next slice
- [Audit scope and baseline](#audit-scope-and-baseline) — mobile-first Store bar, pragmatic accessibility, 11 surfaces
- [Usability and task clarity](#usability-and-task-clarity) — bottom-sheet traps, hidden gestures, SRS flow friction
- [Visual hierarchy and craft](#visual-hierarchy-and-craft) — Washi palette upgrade, container sizing table, contrast defects
- [State and edge coverage](#state-and-edge-coverage) — 8-surface state matrix, empty crashes, silent TTS, DB errors
- [Accessibility and keyboard](#accessibility-and-keyboard) — sub-48dp targets, 9.5px Furigana, dynamic text scaling
- [Responsive and consistency](#responsive-and-consistency) — 360px overflows, cross-sheet drift, shared widget kit
- [Remediation backlog](#remediation-backlog) — 6 sequenced `bmad-build` slices (`UX-1`–`UX-6`)

## Executive scorecard

- **Overall UX verdict:** **`Friction` (Not Store-ready yet)** — Core Japanese/English study loops work end-to-end offline, but empty-list crashes, silent TTS failures, full-focus practice sessions trapped in dismissible bottom sheets, monotonous Indigo-on-slate styling, cramped study containers, and 360px overflow traps block App Store / Google Play readiness.

| Dimension | Score | Primary driver |
|---|---|---|
| Usability and task clarity | `Friction` | Practice sessions trapped in dismissible sheets; hidden double-tap mastery; premature/irreversible SRS ratings |
| Visual hierarchy and craft | `Friction` | Monotonous Indigo palette; fixed `240px` flashcard & `154px` split Kanji canvas; 2.28:1–3.30:1 white-on-accent contrast |
| State and edge coverage | `Broken` | Empty-list `RangeError` crashes in flashcards; silent TTS failures; uncaught DB loads & double-tap SRS races |
| Accessibility and keyboard | `Friction` | 28–42dp touch targets on audio/brush/SRS controls; `9.5px` Furigana; fixed-height clipping at 1.2×–1.5× font scale |
| Responsive and consistency | `Friction` | 360px/375px horizontal overflows in Kanji/Kaiwa/Favorites; 7 sheets with divergent heights, headers, and duplicated buttons |
| **Overall readiness** | **`Friction`** | **Address `UX-1` through `UX-4` before public Store release** |

- **Top three high-impact user blockers:**
  1. **Silent TTS & runtime crashes (`UX-1`):** Missing voice packs fail silently and empty flashcard lists crash with `RangeError`.
  2. **Practice sessions trapped in dismissible sheets & cramped ergonomics (`UX-3`):** Downward Kanji strokes can dismiss the sheet and lose progress; fixed `240px` flashcards clip back content; `154px` split Kanji canvas and 40dp SRS buttons cramp thumb study.
  3. **Monotonous surfaces, failing contrast & 7-sheet drift (`UX-2`):** Cold Indigo-everywhere palette, 2.28–3.30:1 white-on-accent buttons, and inconsistent sheet chrome make the app feel unfinished.
- **First remediation slice to build next:** **`UX-1` — Runtime stability, error recovery & TTS feedback** (eliminates crashes, infinite spinners, and silent audio failures), followed immediately by **`UX-2`** (warm Washi palette + contrast + shared study component kit) and **`UX-3`** (full-screen practice sessions & ergonomic sizing).

## Audit scope and baseline

- **Stakes & bar:** Public launch quality (initial personal use, targeting App Store & Google Play release — rigorous mobile-first bar).
- **Target platform:** Mobile-first (Android & iOS), built with Flutter (Material 3).
- **Primary user concerns:**
  1. Color palette feels monotonous, yet must stay calm and restrained (not overly colorful).
  2. Uncertainty about whether core learning UX flows follow mobile best practices.
  3. Layout polish and visual professionalism need elevation.
  4. Container and component sizing is not optimized for ergonomic, comfortable study use.
- **Accessibility posture (recommended):** Pragmatic mobile accessibility for language learners — minimum 48×48dp touch targets on repeated study actions, ≥ 4.5:1 contrast for dense Japanese/Furigana/English text in Light & Dark modes, resilient system font scaling, clear audio/TTS playing and error feedback, and basic Semantics labels on icon-only controls (skipping formal WCAG AAA / desktop keyboard-only certification).
- **Governing design baseline:** None (`DESIGN.md`, `EXPERIENCE.md`, and `branding/` do not exist). Current implicit theme lives in [`lib/core/theme/app_theme.dart`](../../lib/core/theme/app_theme.dart) (*Wabi-Sabi Indigo & Sakura*, Light & Dark).
- **Surfaces in scope (11 UI surfaces + 2 shared widgets):**
  - Core screens: [`auth_screen.dart`](../../lib/features/auth/auth_screen.dart), [`course_onboarding_screen.dart`](../../lib/features/curriculum/course_onboarding_screen.dart), [`home_screen.dart`](../../lib/features/curriculum/home_screen.dart), [`lesson_detail_screen.dart`](../../lib/features/curriculum/lesson_detail_screen.dart)
  - Study sheets: [`vocab_detail_sheet.dart`](../../lib/features/curriculum/widgets/vocab_detail_sheet.dart), [`vocab_flashcard_sheet.dart`](../../lib/features/curriculum/widgets/vocab_flashcard_sheet.dart), [`grammar_detail_sheet.dart`](../../lib/features/curriculum/widgets/grammar_detail_sheet.dart), [`kanji_detail_sheet.dart`](../../lib/features/curriculum/widgets/kanji_detail_sheet.dart), [`kanji_flashcard_sheet.dart`](../../lib/features/curriculum/widgets/kanji_flashcard_sheet.dart), [`kanji_writing_sheet.dart`](../../lib/features/curriculum/widgets/kanji_writing_sheet.dart), [`kaiwa_sheet.dart`](../../lib/features/curriculum/widgets/kaiwa_sheet.dart)
  - Shared widgets: [`furigana_text.dart`](../../lib/core/widgets/furigana_text.dart), [`japanese_audio_button.dart`](../../lib/core/widgets/japanese_audio_button.dart)
- **Primary user tasks evaluated:**
  1. First-time sign-up & course selection (JLPT / CEFR).
  2. Returning to Home, resuming next lesson, switching courses, or launching SRS / Favorite review.
  3. Studying a lesson across tabs (Vocabulary, Grammar, Kanji / Reading, Kaiwa) and marking mastery.
  4. Active recall & practice inside modal sheets (Flashcards, Kanji stroke writing, Kaiwa roleplay).

## Usability and task clarity

**Score: `Friction`** — The core curriculum-to-practice loop works end-to-end, but heavy active-study flows trapped in dismissible bottom sheets, hidden mastery gestures, irreversible SRS ratings, and misleading cues create avoidable friction below App Store / Google Play launch quality.

### Key findings
1. **Active study sessions trapped in dismissible bottom sheets (High):**
   - `kanji_writing_sheet.dart:210-532`, `vocab_flashcard_sheet.dart:132-316`, `kanji_flashcard_sheet.dart:128-181`, and `kaiwa_sheet.dart:257-350` open via `showModalBottomSheet` (`lesson_detail_screen.dart:231-351`) with default `enableDrag: true` and `isDismissible: true` and no exit confirmation. Downward Kanji strokes starting slightly outside the canvas border or stray swipes can dismiss the sheet and discard in-progress SRS session state (`_currentIndex`, `_reviewedCount`).
   - *Best practice:* Keep detail previews (`vocab_detail_sheet`, `grammar_detail_sheet`, `kanji_detail_sheet`) as bottom sheets, but promote full-focus practice sessions (Flashcards, Kanji Writing, Kaiwa Roleplay) to dedicated full-screen routes with an explicit close button and mid-session exit confirmation.
2. **Hidden double-tap mastery gesture slows taps and lacks discoverability (High):**
   - `_VocabCard` (`lesson_detail_screen.dart:1174`), `_GrammarCard` (`lesson_detail_screen.dart:1298`), and `_KanjiGridCard` (`lesson_detail_screen.dart:1435`) bind `onDoubleTap: onToggleDone` with no visible checkbox or hint. On mobile, double-tap is undiscoverable and introduces a ~300ms tap-disambiguation delay on every single tap to open detail sheets.
3. **SRS & active-recall flow gaps in Flashcards and Kanji Writing (High):**
   - **Premature rating:** `vocab_flashcard_sheet.dart:293-315` and `kanji_flashcard_sheet.dart:294-312` keep `"Chưa thuộc"` and `"Đã thuộc"` active while `_isFlipped == false`, enabling accidental blind ratings.
   - **No Undo / Previous:** `vocab_flashcard_sheet.dart:94-113`, `kanji_flashcard_sheet.dart:91-110`, and `kanji_writing_sheet.dart:141-184` are strictly forward-only; one mis-tap commits SRS immediately with no recovery.
   - **No failure path in Kanji Writing SRS:** `kanji_writing_sheet.dart:495-513` only offers `"Viết lại"` (resets canvas without logging failure) and `"Đã thuộc"` (`_rateCard(5)`). Learners cannot record `"Chưa thuộc"` (`quality: 1`) and advance. `"Bỏ qua & xem đáp án"` (`kanji_writing_sheet.dart:398-406`) also mislabels a reveal action as "Skip".
   - **Missing affordances:** Flashcard back views (`vocab_flashcard_sheet.dart:437-549`, `kanji_flashcard_sheet.dart:375-433`) omit a flip-back cue; `kanji_flashcard_sheet.dart:315-434` omits an audio button.
4. **Home screen navigation & affordance friction (Medium):**
   - **Dead SRS badge:** `_ProgressHeroCard` (`home_screen.dart:683-715`) displays `"Cần ôn: X thẻ"` in high-contrast Sakura pill styling that looks clickable, yet has no tap handler (and Home provides no general due-vocab SRS review launcher, only due Kanji writing).
   - **Icon-only status filters:** `home_screen.dart:421-469, 1027-1086` show only icon + count; `Tooltip` requires long-press on mobile, forcing learners to guess filter meanings.
   - **Split course-switcher mental model & wrong greeting:** Tapping `"Đang học: JLPT N5"` with a tune icon in the AppBar (`home_screen.dart:338-352`) opens Profile Settings instead of Course Switcher (which sits on the Hero pill at `home_screen.dart:643-681`), and the greeting is hardcoded to `'こんにちは, ...'` (`home_screen.dart:332`) even on English CEFR courses.
5. **Misleading micro-UX in Grammar, Kaiwa Roleplay, and Display Toggles (Medium):**
   - `grammar_detail_sheet.dart:32-54`: `_collectExtraExamples()` grabs the first 3 Kaiwa/Vocab sentences without verifying they illustrate `point.pattern`.
   - `kaiwa_sheet.dart:611-703`: Roleplay uses `Icons.mic_none_rounded` (`kaiwa_sheet.dart:648`) suggesting voice recording when it is manual read-aloud, lacks auto-scroll to `_roleplayIndex`, and offers no Replay/Skip on machine turns.
   - `display_settings.dart:89-109`: `Icons.subtitles_outlined` is an unclear metaphor for Furigana/reading, and `Icons.translate_rounded` uses the same glyph for on/off (relying only on `0.45` alpha dimming).
   - `kanji_detail_sheet.dart:307-311`: Audio button speaks raw single glyph `kanji.character`, yielding unpredictable TTS readings instead of the target reading.

## Visual hierarchy and craft

**Score: `Friction`** — The Material 3 base is clean, but monotonous Indigo-on-cool-slate surfaces, poorly proportioned study containers, crowded above-the-fold stacking on Home/Lesson screens, and broken white-on-accent contrast fall short of App Store / Google Play polish.

### Key findings
1. **Monotonous palette & undifferentiated surface hierarchy (High):**
   - `app_theme.dart:8-33`: Although `AppPalette` declares 4 accents, nearly every interactive surface (tabs, reading badges, grammar boxes, kanji frames, buttons, hero gradient) defaults to `indigo`/`indigoSoft` over cool blue-slate surfaces (`#F4F6FB`, `#EAEFF7`, `#DDE4F0`), producing a flat, clinical look.
   - `vocab_detail_sheet.dart:99-107, 245-253`, `grammar_detail_sheet.dart:122-130, 336-343`, `kanji_detail_sheet.dart:164-172, 487-493`: Hero word blocks and secondary example blocks reuse the exact same `primary` 6%–10% tint with 1px borders, flattening focal hierarchy.
   - *Restrained color upgrade direction:* Move Light mode to warm Washi neutrals (e.g., `#FAF9F6` canvas, `#FFFFFF` cards, `#E7E5E4` borders) and assign calm semantic roles — **Indigo** for primary actions/navigation, **Deep Matcha** (darkened for contrast) for mastery, **Warm Amber** for in-progress & reading highlights, **Soft Sakura** strictly for SRS-due & favorites, and **Slate-Teal** for grammar/dialogue distinction — keeping ≤ 2 accents active per screen.
2. **Container & component sizing mismatched to study ergonomics (High):**
   - | Surface / Component | Current sizing (`file:line`) | Ergonomic problem | Recommended mobile target |
     |---|---|---|---|
     | Vocab flashcard | Fixed `height: 240` (`vocab_flashcard_sheet.dart:357, 451`) | Back content (word + reading + meaning + Furigana example) clips/overflows 192px inner height | Flexible **50–58% viewport height** (`minHeight: 320`) with internal scroll for long examples |
     | SRS rating buttons | ~40–42dp custom `InkWell` (`vocab_flashcard_sheet.dart:563`, `kanji_flashcard_sheet.dart:485`, `kanji_writing_sheet.dart:1076`) | Cramped thumb target for the #1 repeated study action; missing `Material` splash clipping | **52–56dp** height, full-width thumb-zone `FilledButton`/`OutlinedButton` pair |
     | Kanji writing canvas | `screenHeight * 0.43` (`kanji_writing_sheet.dart:320-350`); side-by-side reveal shrinks to ~154px | Pushes toolbar/CTA below fold on 667–740px phones; 154px split view is too tiny for 15+ stroke inspection | Full-screen layout with **260–300px** square canvas; overlay reference strokes on top instead of shrinking 50% |
     | Kanji hero & grid cards | `78×78` (`kanji_detail_sheet.dart:249`); `72×72` in fixed `mainAxisExtent: 224` (`lesson_detail_screen.dart:702, 1480`) | Complex Kanji feel cramped; single-line `ellipsis` truncates multi-reading On/Kun | `96×96` hero frame (`56px` glyph); intrinsic/flexible grid height with 2-line reading wrap |
     | Lesson summary banner | Full card for 2 small pills (`lesson_detail_screen.dart:1025-1096`) | Consumes ~80px above Vocab tab with low information density | Compact inline metadata chip row in AppBar subtitle or slim 36px strip |
3. **Hardcoded `Colors.white` text on bright/soft accents failing contrast (High):**
   - `vocab_detail_sheet.dart:351-354`, `grammar_detail_sheet.dart:293-296`, `kanji_detail_sheet.dart:451-454`: `Colors.white` on `AppPalette.matchaSoft` (`#22C55E`, **2.28:1** in dark mode) and `AppPalette.matcha` (`#16A34A`, **3.30:1** in light mode) — both fail 4.5:1 AA.
   - `kaiwa_sheet.dart:484-490`: Selected `ChoiceChip` places `Colors.white` on `AppPalette.indigoSoft` (**2.98:1**) and `AppPalette.sakuraSoft` (**2.77:1**).
   - `kanji_writing_sheet.dart:1213`: Hardcoded `Colors.white` stroke numbers on `#818CF8` (**2.98:1**).
4. **Above-the-fold crowding & flat card craft (Medium):**
   - `home_screen.dart:364-475`: Hero card + Due Kanji card + Favorites card + Search bar + 4 Filter chips stack ~520–620px vertically, pushing the lesson list almost off-screen on standard phones.
   - `app_theme.dart:106-114`: Global `elevation: 0` + identical `18px` radius + `1px` border gives primary CTAs, lesson rows, and passive info cards identical visual weight.
   - `app_theme.dart:175-199`: No dedicated CJK/study typography scale (e.g., relaxed line-height `1.5–1.6` for Japanese + Furigana vs crisp Latin UI labels).

## State and edge coverage

**Score: `Broken`** — Local-first offline storage works well in the happy path, but empty-list crashes in flashcards, silent TTS failures, uncaught DB load exceptions, and unguarded async SRS double-taps create real runtime and trust failures for a Store release.

### Surface state coverage matrix
*(App is local-first SQLite + on-device TTS; "Offline / Audio" tracks local TTS/asset availability, and "Auth / Session" tracks unauthenticated/reset states.)*

| Surface | Cold load | Empty state | Validation / DB error | Partial / hidden data | Offline / TTS audio | Auth / Session |
|---|---|---|---|---|---|---|
| **Auth** (`auth_screen.dart`) | Clean form | N/A | Catches `AuthException`; misses unexpected DB errors (`:61`) | Trimming handled in repo | N/A | Login/Register works |
| **Course Onboarding** (`course_onboarding_screen.dart`) | Spinner (`:218`) | Handled (`:243`) | Load & save errors handled (`:59, 82`) | Handles missing JA/EN groups | N/A | Requires `user` |
| **Home** (`home_screen.dart`) | Spinner (`:474`) | Filter empty card (`:479`) | **No `try/catch` in `_loadData()` (`:61-86`)** -> stuck spinner | Handles 0 lessons/0 due | N/A | Logout works; theme mode not persisted (`main.dart:69, 86-94`) |
| **Lesson Detail** (`lesson_detail_screen.dart`) | Spinner (`:404`) | `_EmptyTabState` on all tabs | **No `try/catch` in `_load()` (`:54-71`)** -> stuck spinner | Handles missing reading/kanji | **Silent TTS swallow (`:382-390`)** | Guarded by Home |
| **Detail Sheets** (`vocab/grammar/kanji_detail_sheet.dart`) | `kanji_detail_sheet` **flashes empty before async examples load (`:49-59, 335`)** | Handled (except flash) | **No `_isSaving` or `try/catch` on mastery toggle** | `grammar_detail_sheet:191` ignores `showMeaningVi` & empty check | **Stateless audio button, silent TTS failure** (`japanese_audio_button.dart:34`) | N/A |
| **Flashcard Sheets** (`vocab/kanji_flashcard_sheet.dart`) | Immediate | **Crashes (`RangeError` / `/0`) if list empty** (`vocab:243`, `kanji:231`) | **No `_isSubmitting` guard or `try/catch`**; optimistic favorite never reverts | **Blank/identical back** when `showMeaningVi` & `showReading` both off | Stateless audio (Vocab); missing audio (Kanji) | N/A |
| **Kanji Writing** (`kanji_writing_sheet.dart`) | **No loading state for `KanjiStrokeService.ensureLoaded()` (`:45-48`)** | Handled | Silent failure if stroke asset fails; no error toast on SRS save | Shows hint when reading+meaning hidden (`:552`) | N/A | N/A |
| **Kaiwa Sheet** (`kaiwa_sheet.dart`) | Immediate | **Missing empty state** (`:356, 442`); buttons silently no-op | Swallows TTS errors (`:108, 139, 224`) | Handles 1-speaker gracefully | **Auto-advances roleplay even when TTS fails** | N/A |

### Highest-impact defects to fix
1. **Guard empty lists in Flashcards & Kaiwa (Critical):** Add explicit empty-state UI before indexing `vocab[0]` / `kanji[0]` (`vocab_flashcard_sheet.dart:243`, `kanji_flashcard_sheet.dart:231`, `kaiwa_sheet.dart:356`).
2. **Surface TTS playing state & missing-voice error feedback (High):** Make `JapaneseAudioButton` stateful (show active/playing indicator) and return a structured result from `JapaneseTtsService` so missing Japanese/English voice packs display an actionable SnackBar instead of failing silently.
3. **Wrap DB loads and async SRS/mastery writes in `try/catch` + in-flight locks (High):** Prevent infinite loading spinners on `HomeScreen` / `LessonDetailScreen`, prevent double-tap SRS writes in flashcards, and revert optimistic favorite toggles on error.
4. **Fix `ThemeMode.system` first-tap toggle bug & persist theme choice (Medium):** Inspect `Theme.of(context).brightness` when toggling in `main.dart:86-94` and store the user's choice in `SharedPreferences`.

## Accessibility and keyboard

**Score: `Friction`** — Evaluated against the agreed **Pragmatic Mobile Accessibility** bar (skipping formal WCAG AAA / desktop keyboard-only certification). Sub-48dp high-frequency touch targets, 9.5px Furigana, failing accent contrast, and fixed-height clipping under system font scaling directly hurt comfortable mobile study.

### Key findings
1. **High-frequency study touch targets below 48×48dp (High):**
   - `japanese_audio_button.dart:27-29`: Hardcoded `minWidth: 32, minHeight: 32` (`padding: 4`, `VisualDensity.compact`) -> **32×32dp** across all 5 study surfaces.
   - `lesson_detail_screen.dart:1449-1459`: Quick-write brush `IconButton` on `_KanjiGridCard` sets `minWidth: 28, minHeight: 28` (**28×28dp**), prone to accidental card taps.
   - `display_settings.dart:89-108` & `vocab_flashcard_sheet.dart:335-343` / `kanji_flashcard_sheet.dart:457-465`: Global display toggles and favorite icons use `VisualDensity.compact` (~36–40dp) crowded near sheet Close buttons.
   - `vocab_flashcard_sheet.dart:563-582`, `kanji_flashcard_sheet.dart:485-516`, `kanji_writing_sheet.dart:1076-1097`: Custom SRS buttons measure ~40–42dp tall.
   - `lesson_detail_screen.dart:459-467`: Tab bar container fixes `height: 42` (`Tab(height: 36)`), under Material's 48dp target height.
2. **Tiny study typography & contrast drops (High):**
   - `furigana_text.dart:207`: `math.max(9.5, baseFontSize * 0.62)` yields **9.5px** Furigana on 14–15px sentences (`vocab_flashcard_sheet.dart:511`, `kanji_detail_sheet.dart:538`); raise floor to **≥ 11px** for mobile legibility.
   - `kanji_writing_sheet.dart:1214`: **8.5px–10px** stroke numbers with `Colors.white` on `#818CF8` (**2.98:1** dark mode).
   - `display_settings.dart:83`: Inactive toggle uses `onSurfaceVariant.withValues(alpha: 0.45)` (< 3:1 UI component contrast).
   - `kanji_writing_sheet.dart:356-370`: `AppPalette.amber` (`#D97706`) small text on amber-tinted background (~3.1:1 in light mode, below 4.5:1), alongside the `Colors.white` on `matcha`/`matchaSoft`/`indigoSoft`/`sakuraSoft` buttons (2.28:1–3.30:1).
3. **Dynamic Text Scaling (iOS Dynamic Type / Android Font Size) clipping (High):**
   - `vocab_flashcard_sheet.dart:357, 451`: Fixed `height: 240` overflows vertically at ≥ 1.2× font scale.
   - `kanji_detail_sheet.dart:249-269`: Fixed `78×78` box with `44px` Kanji clips at ≥ 1.5× scale.
   - `kanji_writing_sheet.dart:822, 892`: `fontSize: size * 0.65` inside fixed `size × size` `ClipRRect` scales with `textScaler` and clips large glyphs (clamp `MediaQuery.noTextScaling` on the canvas glyph only).
   - `lesson_detail_screen.dart:706`: Fixed `mainAxisExtent: 224` on Kanji `SliverGrid` clips readings at ≥ 1.25× scale.
4. **Basic Semantics & screen-reader hygiene (Medium):**
   - `furigana_text.dart:213-244`: `WidgetSpan(Column([Text(reading), Text(surface)]))` causes TalkBack/VoiceOver to double-read every Kanji word; wrap ruby text in `ExcludeSemantics`.
   - `vocab_flashcard_sheet.dart:260, 563`, `kanji_flashcard_sheet.dart:257, 485`, `kanji_writing_sheet.dart:775, 1076`: Bare `GestureDetector` / `InkWell` / canvas lack `Semantics(button: true, label: ...)`.
   - `display_settings.dart:89-108`: Add `Semantics(toggled: ...)` and state-specific tooltips (`'Ẩn cách đọc'` vs `'Hiện cách đọc'`).

## Responsive and consistency

**Score: `Friction`** — Multiple 360px/375px mobile overflow traps and heavy visual drift across the 7 study sheets (from lacking shared UI primitives and a `DESIGN.md` contract) are the primary reason the app feels unpolished.

### Key findings
1. **360px / 375px mobile overflow risks (High):**
   - `kanji_writing_sheet.dart:371-395`: Three `OutlinedButton.icon` buttons (`"Hoàn tác"`, `"Xóa"`, `"Ẩn gợi ý"`) in a non-wrapping `Row` with theme `horizontal: 18` padding (`app_theme.dart:145`) overflow 360px–375px phones.
   - `kaiwa_sheet.dart:578-606`: Roleplay status badge (`'Lượt X / Y • Vai: $_selectedCharacter'`) lacks `Flexible` before `Spacer()` + `'Làm lại'`, overflowing on long character names.
   - `kaiwa_sheet.dart:538-555`: Completion `Row` (`'Đổi vai'` + `'Nhập vai lại'`) lacks `Expanded`/`Wrap`, overflowing at > 1.15× font scale on 360px width.
   - `home_screen.dart:890-942`: `_FavoriteReviewCard` places icon + title/subtitle + a `Wrap` of 2 `OutlinedButton`s (`Từ vựng (X)`, `Kanji (Y)`) in one horizontal `Row`, squeezing the title column on 360px phones (stack buttons cleanly below header).
   - `vocab_flashcard_sheet.dart:132-316` & `kanji_flashcard_sheet.dart:128-181`: Non-scrollable root `Column(mainAxisSize: MainAxisSize.min)` overflows vertically in landscape or larger font scales.
   - `kaiwa_sheet.dart:273-299`: `DisplayToggleButtons` + Close button consume ~128px of the header row, squeezing `"Luyện hội thoại Kaiwa"` into ~192px on 360px screens.
2. **Cross-sheet structural & visual drift across the 7 sheets (High):**
   - **Heights:** `0.85` (`vocab_detail_sheet.dart:38`), `0.88` (`kanji_detail_sheet.dart:102`), `0.92` (`grammar_detail_sheet.dart:66`), `maxHeight: 0.88` (`kaiwa_sheet.dart:256`), intrinsic `min` (`vocab/kanji_flashcard_sheet.dart`, `kanji_writing_sheet.dart`).
   - **Headers & dividers:** Detail sheets use `LTRB(20, 12, 12, 8)` + `Divider(height: 1)` + `titleMedium`; Flashcard/Writing use `LTRB(20, 12, 20, 24)` + no divider; Kaiwa uses `LTRB(20, 12, 20, 20)` + `titleLarge`.
   - **Flashcard surfaces & radii:** `vocab_flashcard_sheet.dart:355` uses `Card` (radius `18`, fixed `height: 240`) vs `kanji_flashcard_sheet.dart:321` raw `Container` (radius `24`, `minHeight: 240`, `AppPalette.indigo` back tint).
   - **Duplicated widgets:** Three divergent SRS button implementations (`vocab_flashcard_sheet.dart:552`, `kanji_flashcard_sheet.dart:474`, `kanji_writing_sheet.dart:1066` with differing colors, radii `12` vs `14`, and border alphas `0.38` vs `0.45`), duplicated Favorite button widgets (`vocab_flashcard_sheet.dart:320` vs `kanji_flashcard_sheet.dart:437`), and 3 inconsistent completion card layouts.
3. **Copy & component-kit hygiene (Medium):**
   - Mixed terminology: `"Flash card"` (`lesson_detail_screen.dart:676`) vs `"Luyện Flashcard SRS"` (`lesson_detail_screen.dart:1138`) vs `"Thẻ từ vựng yêu thích"` (`home_screen.dart:206`).
   - `lib/core/widgets/` contains only 2 shared widgets; extracting a small shared kit (`StudySheetHeader`, `SrsActionBar`, `StatusBadge`, `StudySessionScaffold`) will eliminate drift immediately.

## Remediation backlog

Each slice is bounded for direct execution via `bmad-build` (or slicing by Sofia) and ordered by user impact.

### UX-1 — Runtime stability, error recovery & TTS feedback (`Critical`)
- **Target surfaces/files:** `lib/core/widgets/japanese_audio_button.dart`, `lib/core/audio/japanese_tts_service.dart`, `lib/main.dart`, `lib/features/curriculum/home_screen.dart`, `lib/features/curriculum/lesson_detail_screen.dart`, `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart`, `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart`, `lib/features/curriculum/widgets/kaiwa_sheet.dart`, `lib/features/curriculum/widgets/kanji_detail_sheet.dart`, `lib/features/curriculum/widgets/kanji_writing_sheet.dart`
- **Fix:** Guard empty lists in Flashcards and Kaiwa with explicit empty-state UI; wrap DB loads in `HomeScreen` and `LessonDetailScreen` with `try/catch` + retry button; add `_isSubmitting` / `_isSaving` locks and optimistic rollback on SRS/favorite/mastery writes; add loading/error state for `KanjiDetailSheet` extra examples and `KanjiStrokeService`; make `JapaneseAudioButton` stateful (playing spinner/pulse) and surface a SnackBar when TTS fails or lacks a voice pack; fix `_toggleTheme()` when starting in `ThemeMode.system` dark and persist theme choice in `SharedPreferences`.
- **Verification check:** Open Flashcards/Kaiwa with 0 items (no crash); simulate DB and TTS exceptions (retry UI / SnackBar shown); rapid double-tap SRS rating logs once; toggle theme from system dark mode switches to light on tap 1 and persists across restart.

### UX-2 — Warm Wabi-Sabi palette, contrast fixes & shared study kit (`High`)
- **Target surfaces/files:** `lib/core/theme/app_theme.dart`, new shared primitives under `lib/core/widgets/` (`study_sheet_header.dart`, `srs_action_bar.dart`, `status_badge.dart`, `study_session_scaffold.dart`), plus all 7 sheet files in `lib/features/curriculum/widgets/`
- **Fix:** Shift Light mode surfaces to warm Washi neutrals (`#FAF9F6` scaffold, `#FFFFFF` elevated cards with subtle elevation/border hierarchy, `#E7E5E4` warm borders) and assign restrained semantic accents (Indigo navigation/CTA, darkened Matcha ≥ 4.5:1 mastery, warm Amber in-progress/reading, soft Sakura SRS-due/favorites, Slate-Teal grammar/dialogue); replace all hardcoded `Colors.white`-on-light-accent buttons (`matcha`, `matchaSoft`, `indigoSoft`, `sakuraSoft`) with contrast-verified `on*` foregrounds (≥ 4.5:1); unify the 7 sheets onto shared header, badge, completion card, and 52–56dp `SrsActionBar` primitives.
- **Verification check:** All primary/status buttons achieve ≥ 4.5:1 contrast in Light and Dark modes; all detail sheets share identical header padding, divider, and corner radius; no duplicated `_SrsRatingButton` / `_FavoriteIconButton` classes remain.

### UX-3 — Full-screen practice sessions & SRS flow ergonomics (`High`)
- **Target surfaces/files:** `lib/features/curriculum/lesson_detail_screen.dart`, `lib/features/curriculum/widgets/vocab_flashcard_sheet.dart`, `lib/features/curriculum/widgets/kanji_flashcard_sheet.dart`, `lib/features/curriculum/widgets/kanji_writing_sheet.dart`, `lib/features/curriculum/widgets/kaiwa_sheet.dart`
- **Fix:** Promote Flashcards, Kanji Writing, and Kaiwa Roleplay to full-screen routes (`Navigator.push`) with explicit close + mid-session exit confirmation (keeping detail previews as bottom sheets); disable/hide SRS rating until `_isFlipped == true` and add Previous/Undo; add `"Chưa thuộc"` (`quality: 1`) failure option to Kanji Writing and rename `"Bỏ qua & xem đáp án"` to `"Xem đáp án"`; resize Vocab Flashcard to flexible 50–58% viewport height with internal scroll; keep Kanji Writing canvas at 260–300px and overlay reference strokes instead of shrinking side-by-side to 154px; add flip-back cue and Kanji flashcard audio button; show notice when both reading and meaning toggles are off.
- **Verification check:** Downward strokes on Kanji canvas never dismiss the session; rating before flip is blocked; Undo restores previous card; Vocab flashcard back with long example never overflows on 375×667 viewport.

### UX-4 — Mobile touch targets, Furigana legibility & 360px responsive fixes (`High`)
- **Target surfaces/files:** `lib/core/widgets/japanese_audio_button.dart`, `lib/core/widgets/furigana_text.dart`, `lib/core/settings/display_settings.dart`, `lib/features/curriculum/lesson_detail_screen.dart`, `lib/features/curriculum/home_screen.dart`, `lib/features/curriculum/widgets/kanji_detail_sheet.dart`, `lib/features/curriculum/widgets/kanji_writing_sheet.dart`, `lib/features/curriculum/widgets/kaiwa_sheet.dart`
- **Fix:** Raise touch targets to ≥ 48×48dp on `JapaneseAudioButton`, Kanji quick-write brush, `DisplayToggleButtons`, favorite icons, and Lesson tabs; raise `FuriganaText` minimum font size from `9.5px` to `11px` and wrap ruby text in `ExcludeSemantics`; wrap Kanji Writing toolbar, Kaiwa status/completion rows, and Home `_FavoriteReviewCard` buttons so nothing overflows at 360px width; remove fixed-height clipping at 1.3×–1.5× system font scale (clamping `textScaler` only on the Kanji writing canvas glyph); add `Semantics(button: true / toggled: ...)` on custom interactive elements.
- **Verification check:** Zero `RenderFlex overflow` warnings on 360×640 viewport at 1.0× and 1.3× system font scale across all screens; all primary study taps measure ≥ 48×48dp in Flutter Inspector.

### UX-5 — Home dashboard declutter & navigation alignment (`Medium`)
- **Target surfaces/files:** `lib/features/curriculum/home_screen.dart`
- **Fix:** Compact Hero + Review action cards so the first 1–2 lessons appear above the fold on mobile; wire the Hero `"Cần ôn: X thẻ"` badge to launch a due-vocab SRS review session; add short visible text labels to the 4 status filter chips; align AppBar course indicator to open Course Switcher (moving profile/settings to a clear avatar/settings button); localize greeting (`Hello,` on English CEFR courses vs `こんにちは,` on Japanese JLPT courses).
- **Verification check:** Lesson 01 is visible above the fold on 390×844 viewport; tapping due SRS badge opens review; switching to CEFR A1 updates greeting to English.

### UX-6 — Lesson detail & micro-UX polish (`Medium`)
- **Target surfaces/files:** `lib/features/curriculum/lesson_detail_screen.dart`, `lib/features/curriculum/widgets/grammar_detail_sheet.dart`, `lib/features/curriculum/widgets/kaiwa_sheet.dart`, `lib/features/curriculum/widgets/kanji_detail_sheet.dart`, `lib/core/settings/display_settings.dart`
- **Fix:** Replace hidden `onDoubleTap` mastery with an explicit visible check control (removing the 300ms single-tap lag); replace bulky `_LessonSummaryBanner` with a slim metadata strip; enlarge Kanji detail hero to `96×96` (`56px` glyph) and allow 2-line On/Kun wrap in `_KanjiGridCard`; filter `GrammarDetailSheet` extra examples to only include sentences matching `point.pattern` (and respect `showMeaningVi`); replace misleading mic icon in Kaiwa Roleplay with a speaking/prompt icon, add `ScrollController` auto-scroll to active turn, and add Replay/Skip on machine turns; clarify `DisplayToggleButtons` icons/labels and unify `"Flashcard"` terminology; speak target reading instead of raw single Kanji glyph in `KanjiDetailSheet`.
- **Verification check:** Single-tap on Vocab/Grammar/Kanji cards opens detail immediately without 300ms delay; Grammar extra examples only show matching sentences; Kaiwa Roleplay auto-scrolls on every turn.
