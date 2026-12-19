---
type: epic
title: "UX Audit Remediation — Store-Ready Mobile UI"
okrs: [OKR-1, OKR-2, OKR-3]
invariants: [INV-1, INV-2, INV-3, INV-4]
sources:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
companions:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
after: []
refined: true
risk: high
---

# UX Audit Remediation — Store-Ready Mobile UI

## Description

Remediate all critical runtime stability defects, visual hierarchy and contrast gaps, bottom-sheet practice ergonomics, mobile touch-target/overflow issues, and micro-UX friction identified in the finalized [UX Audit](../ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md) so JP Learning Tool reaches App Store and Google Play launch quality on Android and iOS.

## Outcome

Mobile learners study Japanese (JLPT) and English (CEFR) without crashes, silent audio failures, cramped containers, or layout overflows in a cohesive, calm Warm Wabi-Sabi interface ready for public Store release.

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-1 | Runtime & TTS reliability | Empty-list crashes, silent TTS, uncaught DB loads | 0 empty crashes; retry UI on DB fail | 0 crashes; TTS SnackBar; persistent theme | 100% widget test coverage on error/empty paths | Widget tests & simulated error runs | S1 |
| OKR-2 | Mobile ergonomics & visual craft | 5/5 audit dimensions at Friction/Broken | 0 Broken; >=4.5:1 contrast; 48dp targets | Zero 360px/1.3x overflow; full-screen practice | Verified on Android & iOS in Light & Dark | Flutter Inspector & 360x640 layout checks | S2, S3, S4 |
| OKR-3 | Study flow clarity | Lessons below fold; dead SRS badge; hidden double-tap | Lesson 01 above fold; visible mastery check | Tappable SRS review; Kaiwa auto-scroll | Zero tap lag & unified Flashcard copy | End-to-end walkthrough on 390x844 | S5, S6 |

## Invariants

- **INV-1 — Touch target minimum:** Every interactive study control shall maintain at least a 48x48dp tap target on mobile viewports.
- **INV-2 — Text contrast floor:** Every study button, badge, and text label shall achieve at least 4.5:1 contrast in Light and Dark modes.
- **INV-3 — Zero layout overflow:** Mobile screens at 360x640px and up to 1.3x system text scale shall render with zero RenderFlex overflow errors.
- **INV-4 — No silent runtime failure:** IF a database query, stroke asset load, or TTS call fails, THEN the app shall display visible recovery feedback.

## Requirements

- **REQ-01 (OKR-1) — Empty-list study guard:** IF a flashcard or Kaiwa session receives zero items, THEN the session shall display an empty-state view instead of indexing items.
- **REQ-02 — Database error recovery:** IF loading lessons or lesson details throws a database error, THEN the screen shall display an error message with a retry button.
- **REQ-03 — Async write locking:** WHILE an SRS rating, favorite toggle, or mastery write is in flight, the screen shall ignore duplicate taps.
- **REQ-04 (OKR-1) — Audio playback and error feedback:** WHEN a learner taps an audio button, the button shall show a playing state and display a SnackBar if TTS fails.
- **REQ-05 — Theme toggle persistence:** WHEN a learner toggles the theme from system Dark mode, the app shall switch to Light immediately and persist the choice.
- **REQ-06 — Warm Wabi-Sabi light palette:** The Light theme shall use warm Washi surfaces (`#FAF9F6`, `#FFFFFF`, `#E7E5E4`) with semantic Indigo, Matcha, Amber, Sakura, and Slate-Teal accents.
- **REQ-07 (OKR-2) — Accessible button contrast:** Every mastery, chip, and stroke-order button shall use foreground colors meeting 4.5:1 contrast in Light and Dark modes.
- **REQ-08 — Shared study UI kit:** All seven study surfaces shall reuse shared `StudySheetHeader`, `SrsActionBar` (52–56dp), `StatusBadge`, and completion card widgets.
- **REQ-09 (OKR-2) — Full-screen focus routes:** WHEN a learner starts Flashcards, Kanji Writing, or Kaiwa Roleplay, the app shall open a full-screen route with exit confirmation.
- **REQ-10 — Flip-gated SRS with Undo:** WHILE a flashcard is unflipped, the screen shall disable SRS rating buttons, and offer an Undo control after rating.
- **REQ-11 — Kanji writing failure path:** WHEN a learner reveals a Kanji writing answer, the screen shall offer `"Chưa thuộc"` (`quality: 1`), `"Viết lại"`, and `"Đã thuộc"` (`quality: 5`).
- **REQ-12 — Ergonomic flashcard and Kanji sizing:** The app shall size Vocab flashcards to 50–58% viewport height with scrolling and overlay Kanji reference strokes on a 260–300px canvas.
- **REQ-13 (OKR-2) — Minimum 48dp study targets:** The app shall size audio buttons, Kanji brush icons, display toggles, favorite icons, and Lesson tabs to at least 48x48dp.
- **REQ-14 — Furigana legibility and Semantics:** `FuriganaText` shall render ruby text at 11px minimum with `ExcludeSemantics`, exposing `Semantics` labels on custom interactive controls.
- **REQ-15 (OKR-2) — Zero 360px overflow and text scaling:** Kanji toolbars, Kaiwa headers, Favorite cards, and study grids shall wrap or scroll cleanly at 360px width and 1.3x font scale.
- **REQ-16 (OKR-3) — Above-the-fold Home and SRS launcher:** `HomeScreen` shall display Lesson 01 above the fold on 390x844px, launch due-vocab SRS review from the badge, and label filters.
- **REQ-17 — Course switcher and localized greeting:** `HomeScreen` shall open Course Switcher from the active-course header and display an English greeting on CEFR courses.
- **REQ-18 (OKR-3) — Explicit mastery and micro-UX fixes:** Lesson cards shall replace `onDoubleTap` with a visible check button, filter Grammar examples by pattern, and auto-scroll Kaiwa Roleplay.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Runtime stability, error recovery & TTS feedback (`UX-1`) | REQ-01, REQ-02, REQ-03, REQ-04, REQ-05 | INV-4 | OKR-1 |
| **S2** | Warm Wabi-Sabi palette, contrast fixes & shared study kit (`UX-2`) | REQ-06, REQ-07, REQ-08 | INV-2 | OKR-2 |
| **S3** | Full-screen practice sessions & SRS flow ergonomics (`UX-3`) | REQ-09, REQ-10, REQ-11, REQ-12 | INV-1, INV-3 | OKR-2 |
| **S4** | Mobile touch targets, Furigana legibility & 360px responsive fixes (`UX-4`) | REQ-13, REQ-14, REQ-15 | INV-1, INV-2, INV-3 | OKR-2 |
| **S5** | Home dashboard declutter & navigation alignment (`UX-5`) | REQ-16, REQ-17 | INV-1, INV-3 | OKR-3 |
| **S6** | Lesson detail & micro-UX polish (`UX-6`) | REQ-18 | INV-1, INV-2, INV-3 | OKR-3 |

## Done when

- Zero empty-list crashes, uncaught DB load errors, or silent TTS failures occur across all 11 UI surfaces (`OKR-1`, `INV-4`).
- All study buttons, badges, and text meet >= 4.5:1 contrast in Light and Dark modes, and all primary study targets measure >= 48x48dp (`OKR-2`, `INV-1`, `INV-2`).
- Zero `RenderFlex overflow` warnings occur on 360x640px viewports at 1.0x and 1.3x system font scale across all screens (`OKR-2`, `INV-3`).
- Flashcards, Kanji Writing, and Kaiwa Roleplay run in full-screen routes with flip-gated SRS, Undo, and overlay Kanji inspection (`OKR-2`).
- Lesson 01 renders above the fold on 390x844px Home, due-vocab SRS launches from the Hero badge, and lesson cards use visible mastery checks (`OKR-3`).

## Boundaries

- Non-goal: Formal WCAG AAA legal certification or desktop keyboard-only navigation overhaul.
- Non-goal: Backend cloud sync, remote user accounts, or database schema migrations.
- Non-goal: Speech-to-text (STT) voice grading in Kaiwa Roleplay (remains manual read-aloud with clear prompt icon).

## References

- ux-audit — _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md, section Remediation backlog

## Notes

- Decision (2026-12-19): Stakes set to public launch (App Store & Google Play) with Pragmatic Mobile Accessibility posture.
- Decision (2026-12-19): Adopted Warm Wabi-Sabi light palette, full-screen practice routes, and 6-slice remediation sequence (`UX-1`–`UX-6`).
- Decision (2026-12-19): User approved epic scope, 6-story breakdown in build order, and direct story refinement from UX Audit without separate `prd-epic` or `ux-epic`.
