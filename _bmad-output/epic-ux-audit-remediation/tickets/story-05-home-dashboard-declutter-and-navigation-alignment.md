---
id: 5
type: story
title: "05 — Home dashboard declutter and navigation alignment"
parent: epic-ux-audit-remediation
covers: [REQ-16, REQ-17]
okrs: [OKR-3]
invariants: [INV-1, INV-3]
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
after: [2]
refined: true
hitl: false
risk: low
---

# 05 — Home dashboard declutter and navigation alignment

## Description

Streamline the Home dashboard so learners see their lesson list immediately on mobile, can tap the due SRS badge to launch vocabulary review, read clear status filter labels, and experience consistent course-switching and localized greetings.

## Requirements

- **REQ-16 (OKR-3) — Above-the-fold Home lessons:** `HomeScreen` shall compact top summary blocks so Lesson 01 renders above the fold on a 390x844px mobile viewport.
- **REQ-16a (OKR-3) — Tappable due SRS launcher:** WHEN a learner taps the Hero `"Cần ôn: X thẻ"` badge, `HomeScreen` shall launch a due-vocabulary SRS review session.
- **REQ-16b — Labeled status filters:** `HomeScreen` shall display concise visible text labels alongside counts on all four lesson status filter chips.
- **REQ-17 — Aligned course switcher header:** WHEN a learner taps the active course indicator in the Home header, `HomeScreen` shall open Course Switcher rather than Profile Settings.
- **REQ-17a — Localized course greeting:** WHILE an English CEFR course is active, `HomeScreen` shall display an English greeting (`Hello,`) instead of `こんにちは,`.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Touch target minimum), `INV-3` (Zero layout overflow).
- Must not change: Course switching persistence (`updateTargetLevel`), profile settings options, and favorite review behavior.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-16 | Render `HomeScreen` on 390x844px with due Kanji and Favorites present | Lesson 01 card is visible without scrolling | Widget test |
| REQ-16a | Tap `"Cần ôn: X thẻ"` badge with due vocabulary items | Opens due-vocabulary flashcard review session | Widget test |
| REQ-16b | Inspect 4 status filter chips | Each chip renders visible Vietnamese label + count with zero overflow | Widget test |
| REQ-17 / REQ-17a | Tap active course header; switch to CEFR A1 | Opens Course Switcher; greeting changes from `こんにちは,` to `Hello,` | Widget test |

Verify: Open Home on a 390x844 mobile simulator, confirm Lesson 01 is immediately visible, tap the due SRS badge to review, and switch to CEFR A1 to verify the English greeting.

## References

- parent — _bmad-output/epic-ux-audit-remediation/epic-ux-audit-remediation.md, section Requirements
- ux-audit — _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md, section UX-5
