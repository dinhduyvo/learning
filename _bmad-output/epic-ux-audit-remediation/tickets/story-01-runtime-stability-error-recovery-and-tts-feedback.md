---
id: 1
type: story
title: "01 — Runtime stability, error recovery, and TTS feedback"
parent: epic-ux-audit-remediation
covers: [REQ-01, REQ-02, REQ-03, REQ-04, REQ-05]
okrs: [OKR-1]
invariants: [INV-4]
context:
  - _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md
after: []
refined: true
hitl: false
risk: high
---

# 01 — Runtime stability, error recovery, and TTS feedback

## Description

Eliminate runtime crashes, silent TTS failures, infinite database loading spinners, and double-tap SRS races across all study screens, and persist Light/Dark theme selection across app restarts.

## Requirements

- **REQ-01 (OKR-1) — Empty-list study guard:** IF a flashcard or Kaiwa session receives zero items, THEN the session shall display an empty-state view instead of indexing items.
- **REQ-02 — Database error recovery:** IF loading lessons or lesson details throws a database error, THEN the screen shall display an error message with a retry button.
- **REQ-03 — Async write locking:** WHILE an SRS rating, favorite toggle, or mastery write is in flight, the screen shall ignore duplicate taps.
- **REQ-03a — Optimistic rollback on failure:** IF an SRS, favorite, or mastery write fails, THEN the screen shall revert local state and show an error SnackBar.
- **REQ-04 (OKR-1) — Audio playback and error feedback:** WHEN a learner taps an audio button, the button shall display a playing indicator until speech finishes.
- **REQ-04a (OKR-1) — Missing TTS voice feedback:** IF TTS playback fails or lacks the language voice pack, THEN the app shall show an error SnackBar.
- **REQ-04b — Async study asset loading:** WHILE extra Kanji examples or stroke-order assets load, the sheet shall show a loading indicator instead of an empty message.
- **REQ-05 — Theme toggle persistence:** WHEN a learner toggles the theme from system Dark mode, the app shall switch to Light immediately and persist the choice.

## Invariants & Boundaries

- Binding invariants: `INV-4` (No silent runtime failure).
- Must not change: Existing local SQLite schema, SRS scheduling intervals, and curriculum seed data.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-01 | Open Vocab Flashcard, Kanji Flashcard, or Kaiwa with `[]` | Empty-state message shown; zero `RangeError` or `/0` crash | Widget test |
| REQ-02 | Throw exception from lesson/detail repository load | Error view with Retry button shown; Retry reloads data | Widget test |
| REQ-03 / REQ-03a | Rapidly double-tap SRS rating or fail favorite write | Repository called once; failed favorite reverts icon + shows SnackBar | Widget test |
| REQ-04 / REQ-04a | Tap audio button on valid text and on simulated TTS error | Playing state visible while speaking; error SnackBar shown on failure | Widget test |
| REQ-05 | Start app in system Dark mode, tap theme toggle, restart app | Switches to Light on tap 1; stays Light after restart | Widget test |

Verify: Launch the app in system Dark mode, toggle to Light and restart, simulate an empty flashcard list and a TTS error, and confirm zero crashes with clear recovery UI.

## References

- parent — _bmad-output/epic-ux-audit-remediation/epic-ux-audit-remediation.md, section Requirements
- ux-audit — _bmad-output/ux-audit-jp-learning-tool/ux-audit-jp-learning-tool.md, section UX-1

## Notes

- High-risk extra check: Run full `flutter test` suite plus manual smoke test on Android/iOS simulator with TTS unavailable to confirm Kaiwa playback stops cleanly instead of advancing silently.
