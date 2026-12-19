---
title: 'Record & Play Back User Voice in Kaiwa Roleplay Mode'
type: feature
ticket: ''
created: '2026-12-19'
status: built
baseline_revision: 'a3832ec36a525a387335e5041800393f06d17cab'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - lib/features/curriculum/widgets/kaiwa_sheet.dart
  - lib/core/audio/japanese_tts_service.dart
  - pubspec.yaml
  - ios/Runner/Info.plist
  - android/app/src/main/AndroidManifest.xml
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** In `KaiwaSheet` Roleplay mode (`Nhập vai`), the app plays other characters' lines via TTS and pauses on the user's turns, but does not record the user's spoken voice so they cannot listen back and self-check their pronunciation or pacing afterward.

**Approach:** Add a lightweight audio recording & playback service (`record` + `audioplayers`), configure iOS/Android microphone permissions, and integrate manual turn-based voice recording and session-scoped playback into `KaiwaSheet` Roleplay mode (per-turn replay + full-dialogue replay on completion).

**Decisions:**
- **Recording trigger (Manual):** On user turns (`Đến lượt bạn`), provide an explicit `Ghi âm` / `Dừng` button (plus re-record) instead of auto-recording; the user can still tap `Đã đọc / Tiếp tục` with or without recording.
- **Storage scope (Session-scoped):** Store recordings in temporary files for the active `KaiwaSheet` session only (no Drift DB changes); clean up temp files on `Làm lại`, mode switch, or sheet exit.

**Success signal:** During a `KaiwaSheet` Roleplay session, the user's spoken turns are recorded and can be played back individually or in sequence after the turn/session, while mic-denied or TTS-error cases degrade gracefully without blocking roleplay progression.

## Boundaries & Constraints

**Always:**
- Preserve existing `KaiwaSheet` Study Mode (`Học hội thoại`) and Roleplay tap-to-advance (`Đã đọc / Tiếp tục`) flow even if microphone permission is denied or recording fails.
- Stop any active recording and audio playback on `dispose()`, mode switch, `_resetRoleplay()`, and exit confirmation.
- Provide `@visibleForTesting` hooks on the recording/playback service (matching `JapaneseTtsService`) so all existing and new widget tests run without platform channels.
- Match `AppPalette` / `Theme.of(context)` and existing 48dp touch-target accessibility standards.

**Never:**
- Add speech-to-text (STT), pronunciation scoring, or cloud upload of user audio.
- Break existing `KaiwaSheet` tests or `JapaneseTtsService` contracts.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REC-01 | User turn manual record | User taps `Ghi âm` on their turn and mic permission is granted | Recording captures user audio to a temp file; UI shows active recording state and `Dừng` button | If start fails, show non-blocking notice and keep `Đã đọc / Tiếp tục` enabled |
| REC-02 | Stop or advance turn | User taps `Dừng` or taps `Đã đọc / Tiếp tục` while recording | Active recording finalizes and attaches audio path to that `lineOrder` | Empty/failed file is not attached; turn still advances |
| REC-03 | Playback & full replay | User taps play on a recorded turn or `Nghe lại hội thoại` on completion | Recorded audio plays back (or full dialogue alternates machine TTS & user recordings) | Show SnackBar if playback fails; reset playing state |
| REC-04 | Permission denied | User denies microphone permission when tapping `Ghi âm` | Roleplay continues normally without recording; clear message shown | Never crash or block `Đã đọc / Tiếp tục` |
| REC-05 | Cleanup on exit/reset | User switches mode, taps `Làm lại`, or closes `KaiwaSheet` | Active recording/playback stops immediately and session temp recordings are deleted | Swallow file-delete errors cleanly |

</frozen-after-approval>

## Code Map

- `pubspec.yaml` -- Add `record` and `audioplayers` dependencies for cross-platform audio capture and playback.
- `ios/Runner/Info.plist` -- Add `NSMicrophoneUsageDescription` for iOS microphone permission prompt.
- `android/app/src/main/AndroidManifest.xml` -- Add `RECORD_AUDIO` permission for Android microphone capture.
- `lib/core/audio/kaiwa_recorder_service.dart` -- New singleton service (following `lib/core/audio/japanese_tts_service.dart` pattern) wrapping `AudioRecorder` + `AudioPlayer`, temp-file path generation via `path_provider`, permission check, cleanup, and `@visibleForTesting` overrides.
- `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Integrate recording state per user turn, recording controls in the "Đến lượt bạn" panel, per-turn playback button on recorded `_KaiwaLineTile`s, and completion-card replay support; reuse `StudyCompletionCard` (`lib/core/widgets/study_completion_card.dart`) or wrap it with replay actions.
- `test/kaiwa_recording_test.dart` -- Unit and widget tests covering `REC-01` through `REC-05` and full-dialogue replay.

## Tasks & Acceptance

**Execution:**
- [x] `pubspec.yaml`, `ios/Runner/Info.plist`, `android/app/src/main/AndroidManifest.xml` -- Add `record` and `audioplayers` packages and declare microphone permissions -- Enable native audio capture and playback on iOS/Android.
- [x] `lib/core/audio/kaiwa_recorder_service.dart` -- Implement `KaiwaRecorderService` with record/stop/play/stopPlay/cleanup and `@visibleForTesting` hooks -- Decouple platform audio plugins from UI and keep tests deterministic.
- [x] `lib/features/curriculum/widgets/kaiwa_sheet.dart` -- Wire roleplay turn recording, per-line playback controls, completion replay, and lifecycle cleanup -- Deliver user-facing recording and playback in Roleplay mode.
- [x] `test/kaiwa_recording_test.dart` -- Add unit & widget tests for `REC-01`..`REC-05` and verify existing `KaiwaSheet` tests remain green -- Ensure reliability and no regressions.

**Acceptance Criteria:**
- REC-01: WHEN the user taps `Ghi âm` on their Roleplay turn with microphone permission granted, the system shall record the user's voice and display an active recording indicator with a `Dừng` control.
- REC-03: WHEN the user taps playback on a recorded turn or `Nghe lại hội thoại` on the Roleplay completion screen, the system shall play back the recorded audio and allow stopping it.
- REC-04: WHEN microphone permission is denied or recording fails, the system shall notify the user without blocking Roleplay progression.

## Implementation Notes

## Plan Change Log

## Review Triage Log

- Pass 1 (`quick`): 0 high, 2 medium, 0 low, 0 false, 0 maybe-false.
  - `lib/features/curriculum/widgets/kaiwa_sheet.dart:342-506` — verdict: `medium`, route: `patch`. Verified: `_startTurnRecording` only checks `mounted` after `hasPermission()`/`startRecording()` awaits (missing session/turn/mode token check), and `_stopTurnRecording` returns immediately when `_isRecordingBusy` is true instead of awaiting an in-flight stop.
  - `lib/features/curriculum/widgets/kaiwa_sheet.dart:110-116,268-281` — verdict: `medium`, route: `patch`. Verified: `_startRoleplay()` calls `_cleanupSessionAudio()` unawaited before `_processCurrentRoleplayTurn()`, allowing `JapaneseTtsService.instance.stop()` in cleanup to race with turn 0 TTS.

## Design Notes

- **Service abstraction matching `JapaneseTtsService`:** Keep `record` and `audioplayers` isolated inside `KaiwaRecorderService.instance` with `@visibleForTesting` overrides (`hasPermissionOverride`, `startRecordingOverride`, `stopRecordingOverride`, `playOverride`, `stopPlaybackOverride`) so widget tests never touch platform channels.
- **Audio session coordination:** Always `await JapaneseTtsService.instance.stop()` before starting recording or playing user audio, and stop user playback before starting TTS, so TTS and audio playback/recording never overlap.

## Verification

**Commands:**
- `flutter analyze` -- expected: 0 issues.
- `flutter test test/kaiwa_recording_test.dart test/widget_test.dart test/story_01_stability_test.dart test/story_03_practice_sessions_test.dart` -- expected: all tests pass.
