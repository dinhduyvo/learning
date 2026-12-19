---
id: 6
type: story
title: "06 — Lesson detail and micro-UX polish"
parent: epic-ux-audit-remediation
covers: [REQ-18]
okrs: [OKR-3]
invariants: [INV-1, INV-2, INV-3]
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
after: [2, 3]
refined: true
hitl: false
risk: low
---

# 06 — Lesson detail and micro-UX polish

## Description

Replace hidden double-tap mastery gestures with explicit check controls, tighten Lesson Detail layout and Kanji legibility, filter Grammar extra examples to the active pattern, and polish Kaiwa Roleplay and display toggle micro-UX.

## Requirements

- **REQ-18 (OKR-3) — Explicit mastery check control:** Lesson Vocab, Grammar, and Kanji cards shall replace `onDoubleTap` with a visible mastery toggle button so single taps open details immediately.
- **REQ-18a — Compact lesson metadata strip:** `LessonDetailScreen` shall replace the bulky summary card above Vocabulary with a slim inline metadata strip.
- **REQ-18b — Readable Kanji frames and TTS:** `KanjiDetailSheet` shall render a 96x96 hero frame (56px glyph) and speak the target reading instead of raw Kanji.
- **REQ-18c — Pattern-matched grammar examples:** `GrammarDetailSheet` shall display only extra examples matching the active grammar pattern and respect `showMeaningVi` on explanations.
- **REQ-18d — Kaiwa Roleplay turn controls:** `KaiwaSheet` Roleplay shall replace the mic icon, auto-scroll to active turns, and show Replay and Skip on machine turns.
- **REQ-18e — Clear display toggles and copy:** `DisplayToggleButtons` shall distinguish active and inactive states visually while unifying all UI labels on `"Flashcard"` terminology.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Touch target minimum), `INV-2` (Text contrast floor), `INV-3` (Zero layout overflow).
- Must not change: Lesson section completion math, English Reading quiz scoring, or full-screen practice routes from Story 3.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-18 | Single-tap Vocab/Grammar/Kanji card; tap visible mastery toggle | Detail sheet opens with zero 300ms delay; mastery state toggles visibly | Widget test |
| REQ-18b / REQ-18c | Open Kanji Detail and Grammar Detail with `showMeaningVi: false` | 96x96 Kanji box; TTS speaks reading; only pattern-matching examples shown | Widget test |
| REQ-18d | Run multi-turn Kaiwa Roleplay past viewport fold | List auto-scrolls to active turn; machine turn exposes Replay and Skip | Widget test |
| REQ-18e | Toggle Furigana and Meaning buttons; inspect Flashcard labels | Clear on/off icon distinction; uniform `"Flashcard"` copy across screens | Widget test |

Verify: Open a Japanese lesson, tap cards to verify instant detail opening, check visible mastery toggles, open Grammar Detail to confirm relevant examples, and run a full Kaiwa Roleplay session with auto-scroll.

## References

- parent — _bmad-output/epic-ux-audit-remediation/epic-ux-audit-remediation.md, section Requirements
- ux-audit — _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md, section UX-6
