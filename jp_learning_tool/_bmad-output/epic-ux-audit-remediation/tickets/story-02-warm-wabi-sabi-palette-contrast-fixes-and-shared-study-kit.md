---
id: 2
type: story
title: "02 — Warm Wabi-Sabi palette, contrast fixes, and shared study kit"
parent: epic-ux-audit-remediation
covers: [REQ-06, REQ-07, REQ-08]
okrs: [OKR-2]
invariants: [INV-2]
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
after: [1]
refined: true
hitl: false
risk: medium
---

# 02 — Warm Wabi-Sabi palette, contrast fixes, and shared study kit

## Description

Replace the monotonous cool-slate palette with Warm Wabi-Sabi neutrals and semantic study accents, fix all sub-4.5:1 button contrast failures, and unify all seven study surfaces onto shared UI primitives.

## Requirements

- **REQ-06 — Warm Wabi-Sabi light palette:** The Light theme shall use warm Washi surfaces (`#FAF9F6`, `#FFFFFF`, `#E7E5E4`) with semantic Indigo, Matcha, Amber, Sakura, and Slate-Teal accents.
- **REQ-06a — Surface hierarchy separation:** The theme shall distinguish primary interactive cards from passive info containers through elevation, border, or surface tone contrast.
- **REQ-07 (OKR-2) — Accessible button contrast:** Every mastery, chip, and stroke-order button shall use foreground colors meeting 4.5:1 contrast in Light and Dark modes.
- **REQ-08 — Shared study UI kit:** All seven study surfaces shall reuse shared `StudySheetHeader`, `SrsActionBar` (52–56dp), `StatusBadge`, and completion card widgets.
- **REQ-08a — Clean splash clipping:** Every custom interactive study button shall render inside a `Material` surface so touch ripples clip cleanly to its border radius.

## Invariants & Boundaries

- Binding invariants: `INV-2` (Text contrast floor).
- Must not change: Existing Dark mode Sumi Ink legibility or Light/Dark theme switching behavior established in Story 1.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-06 | Render Home, Lesson Detail, and Detail Sheets in Light mode | Warm Washi `#FAF9F6` canvas, `#FFFFFF` cards, semantic role accents | Visual inspection & theme unit test |
| REQ-07 | Measure contrast of mastery buttons, Kaiwa chips, stroke badges in Light & Dark | All foreground/background pairs achieve >= 4.5:1 ratio | Contrast calculation test |
| REQ-08 | Inspect all 7 study surfaces | Uniform header padding/divider/typography, single 52–56dp `SrsActionBar`, zero duplicated SRS/Favorite widgets | Widget test & code check |

Verify: Toggle Light and Dark modes across Home, Lesson Detail, and all seven study surfaces to confirm warm visual hierarchy, crisp 4.5:1 button readability, and consistent sheet headers.

## References

- parent — _bmad-output/epic-ux-audit-remediation/epic-ux-audit-remediation.md, section Requirements
- ux-audit — _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md, section UX-2
