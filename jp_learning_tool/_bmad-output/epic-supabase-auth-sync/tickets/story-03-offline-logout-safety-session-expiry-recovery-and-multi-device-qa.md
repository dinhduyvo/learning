---
id: 3
type: story
title: "Offline logout safety, session expiry recovery, and multi-device QA"
parent: epic-supabase-auth-sync
covers: [REQ-09, REQ-10]
okrs: [OKR-2, OKR-3]
invariants: [INV-1, INV-2, INV-3]
context:
  - _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md
  - lib/repositories/auth_repository.dart
  - lib/core/session/session_service.dart
  - lib/features/curriculum/home_screen.dart
  - lib/main.dart
after: [2]
refined: true
hitl: false
risk: low
---

# Offline logout safety, session expiry recovery, and multi-device QA

## Description

Protects unsynced offline edits during logout and expired-session (`401`) events, exposes a manual Sync Now action on existing UI, and adds automated multi-device conflict and reinstall recovery tests.

## Requirements

- **REQ-09 — Offline logout safety:** IF a 3-second pre-logout push fails with pending `isDirty` rows, THEN the app shall require confirmation before clearing local data.
- **REQ-09a — Clean logout wipe:** WHEN logout proceeds after push succeeds or confirmation is accepted, `AuthRepository` shall sign out Supabase and clear local user tables.
- **REQ-10 — Expired session recovery:** IF Supabase returns `401` during sync, THEN `SyncService` shall pause sync and show a re-login prompt without deleting `isDirty` rows.
- **REQ-10a — Manual sync trigger:** WHEN the user taps "Sync now" in `HomeScreen`, `SyncService` shall run an immediate sync cycle and display completion or error feedback.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Local-first UI), `INV-2` (Strict tenant isolation), `INV-3` (No client-side secrets).
- Must not change: Existing `HomeScreen` layout hierarchy and navigation structure remain intact; dialog and banner match the existing Material 3 theme.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-09 | Tap logout while offline with `isDirty = true` rows | 3 s push times out; confirmation dialog warns before wiping local rows | Widget + unit test |
| REQ-09a | Confirm logout (or logout while online) | Supabase signed out; local user tables and sync cursor cleared | Unit test |
| REQ-10 | Mock `401` auth error during `SyncService.syncAll()` | Sync pauses; re-login banner appears; local `isDirty` rows remain intact | Widget + unit test |
| REQ-10a | Tap "Sync now" while online and while offline | Online shows synced confirmation; offline shows non-blocking error snackbar | Widget test |
| OKR-3 QA | Simulated Device A & B offline edits merged via LWW | Newer `client_updated_at` wins; both devices converge after pull | Integration test |

Verify: Edit a lesson offline, tap logout, confirm the unsynced-data warning appears and cancelling preserves edits; simulate a 401 expiry and confirm local edits survive re-login; run `flutter test` with all sync and multi-device tests passing.

## References

- parent — _bmad-output/epic-supabase-auth-sync/epic-supabase-auth-sync.md, section Requirements
- architecture — _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md, sections Integration and data flows, Operational and security posture, Rollout and risks
