---
id: 3
type: story
title: "03 — Full-screen practice sessions and SRS flow ergonomics"
parent: epic-ux-audit-remediation
covers: [REQ-09, REQ-10, REQ-11, REQ-12]
okrs: [OKR-2]
invariants: [INV-1, INV-3]
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
after: [2]
refined: true
hitl: false
risk: high
---

# 03 — Full-screen practice sessions and SRS flow ergonomics

## Description

Move heavy focus sessions (Flashcards, Kanji Writing, and Kaiwa Roleplay) out of dismissible bottom sheets into full-screen routes with safe exit confirmation, flip-gated SRS with Undo, a Kanji failure option, and comfortable card and canvas sizing.

## Requirements

- **REQ-09 (OKR-2) — Full-screen focus routes:** WHEN a learner starts Flashcards, Kanji Writing, or Kaiwa Roleplay, the app shall open a full-screen route instead of a dismissible bottom sheet.
- **REQ-09a — Mid-session exit confirmation:** WHEN a learner taps Close or Back mid-session with recorded progress, the session shall prompt for exit confirmation.
- **REQ-10 — Flip-gated SRS rating:** WHILE a flashcard is unflipped, the screen shall disable SRS rating buttons.
- **REQ-10a — SRS Undo recovery:** WHEN a learner submits an SRS rating, the session shall provide an Undo action that restores the previous card.
- **REQ-10b — Flashcard back affordances:** The flashcard back shall show a flip-back cue, Kanji audio button, and a hidden-display notice when reading and meaning are off.
- **REQ-11 — Kanji writing failure path:** WHEN a learner reveals a Kanji writing answer, the screen shall offer `"Chưa thuộc"` (`quality: 1`), `"Viết lại"`, and `"Đã thuộc"` (`quality: 5`).
- **REQ-11a — Accurate reveal label:** BEFORE a Kanji answer is revealed, the reveal button shall display `"Xem đáp án"` instead of `"Bỏ qua & xem đáp án"`.
- **REQ-12 — Breathable Vocab flashcard sizing:** The Vocab flashcard shall occupy 50–58% viewport height with internal scrolling for long examples.
- **REQ-12a — Overlay Kanji comparison:** WHEN a learner reveals a Kanji writing answer, the canvas shall overlay semi-transparent reference strokes on a 260–300px square canvas.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Touch target minimum), `INV-3` (Zero layout overflow).
- Must not change: Detail previews (Vocab, Grammar, Kanji detail) remain modal bottom sheets; SRS SM-2 calculation rules stay unchanged.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-09 / REQ-09a | Launch Flashcards, Kanji Writing, Kaiwa Roleplay; drag downward; tap Close mid-session | Full-screen route never swipe-dismisses; confirmation dialog appears mid-session | Widget test |
| REQ-10 / REQ-10a | Attempt rating before flip; flip, rate, tap Undo | Rating disabled before flip; Undo returns to previous card | Widget test |
| REQ-11 / REQ-11a | Reveal Kanji writing answer and tap `"Chưa thuộc"` | Records SRS failure (`quality: 1`) and advances to next Kanji | Widget test |
| REQ-12 / REQ-12a | Render Vocab flashcard with long example and revealed Kanji on 375x667 | Card scrolls cleanly with zero overflow; Kanji canvas stays >= 260px with overlay toggle | Widget test |

Verify: Complete a Vocab Flashcard, Kanji Writing, and Kaiwa Roleplay session on a 375x667 mobile simulator and confirm smooth strokes, flip-gated ratings, Undo, and zero accidental dismissal.

## References

- parent — _bmad-output/epic-ux-audit-remediation/epic-ux-audit-remediation.md, section Requirements
- ux-audit — _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md, section UX-3

## Notes

- High-risk extra check: Verify `StudyRepository` SRS persistence and `HomeScreen` due-count refresh after Undo and Kanji `quality: 1` ratings.
