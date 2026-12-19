---
id: 4
type: story
title: "04 — Mobile touch targets, Furigana legibility, and 360px responsive fixes"
parent: epic-ux-audit-remediation
covers: [REQ-13, REQ-14, REQ-15]
okrs: [OKR-2]
invariants: [INV-1, INV-2, INV-3]
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
after: [2, 3]
refined: true
hitl: false
risk: medium
---

# 04 — Mobile touch targets, Furigana legibility, and 360px responsive fixes

## Description

Enforce 48x48dp touch targets across all high-frequency study controls, raise Furigana legibility with clean screen-reader semantics, and eliminate layout overflows at 360px width and 1.3x system text scale.

## Requirements

- **REQ-13 (OKR-2) — Minimum 48dp study targets:** The app shall size audio buttons, Kanji brush icons, display toggles, favorite icons, and Lesson tabs to at least 48x48dp.
- **REQ-14 — Furigana legibility floor:** `FuriganaText` shall render ruby reading text at 11px minimum font size.
- **REQ-14a — Clean screen-reader semantics:** `FuriganaText` shall wrap ruby text in `ExcludeSemantics` while exposing `Semantics` labels and states on custom interactive controls.
- **REQ-15 (OKR-2) — Zero 360px horizontal overflow:** Kanji toolbars, Kaiwa status and completion rows, and Home Favorite cards shall wrap or stack without overflowing 360px width.
- **REQ-15a — Dynamic text scaling resilience:** Study cards, Kanji grids, and detail heroes shall avoid clipping at 1.3x font scale while clamping only the canvas glyph.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Touch target minimum), `INV-2` (Text contrast floor), `INV-3` (Zero layout overflow).
- Must not change: Formal WCAG AAA certification and desktop keyboard-only traversal remain out of scope.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-13 | Inspect rendered sizes of audio, Kanji brush, display toggle, favorite, and tab widgets | Every control tap box measures >= 48x48dp | Widget test (`getSize`) |
| REQ-14 / REQ-14a | Render `FuriganaText` on 14px sentence and inspect Semantics tree | Ruby font size >= 11px; TalkBack/Semantics reads base word once | Widget test |
| REQ-15 / REQ-15a | Pump all screens on 360x640 viewport at `textScaler: 1.0` and `1.3` | Zero `FlutterError` RenderFlex overflow exceptions | Widget test |

Verify: Run the app on a 360x640 mobile viewport at 1.3x system font scale and walk through Home, Lesson Detail, Flashcards, Kanji Writing, and Kaiwa with zero overflow or clipped text.

## References

- parent — _bmad-output/epic-ux-audit-remediation/epic-ux-audit-remediation.md, section Requirements
- ux-audit — _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md, section UX-4
