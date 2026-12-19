---
title: 'Offline logout safety, session expiry recovery, and multi-device QA'
type: feature
ticket: '3'
created: '2026-12-20'
status: built
baseline_revision: '451d5c120d1f7efb27cad062512010552df4201f'
route: full
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md
  - lib/repositories/auth_repository.dart
  - lib/core/session/session_service.dart
  - lib/core/sync/sync_service.dart
  - lib/features/curriculum/home_screen.dart
  - lib/main.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-09, REQ-09a, REQ-10, REQ-10a, INV-1, INV-2, INV-3, OKR-2, OKR-3

**Problem:** Currently `AuthRepository.logout()` signs out without checking for unsynced `isDirty` rows or clearing local user tables, `SyncService` does not pause on `401` expired-session errors or expose a re-login prompt, and `HomeScreen` lacks a manual "Đồng bộ ngay" ("Sync now") trigger.

**Approach:** Add dirty-row inspection and a 3-second `pushBeforeLogout` check to `SyncService`, wipe local user tables and sync cursors in `AuthRepository.logout()`, pause sync and expose a `sessionExpired` notifier on `401` errors in `SyncService`, wire the logout warning dialog, `401` re-login banner/dialog, and "Đồng bộ ngay" action into `HomeScreen` and `lib/main.dart`, and add full widget + multi-device LWW QA tests.

## Boundaries & Constraints

**Always:**
- **INV-1 (Local-first UI):** Sync failures, `401` expiry, and offline logout checks never crash or discard local `isDirty` rows without explicit user confirmation.
- **INV-2 (Strict tenant isolation):** Logout clears `Users`, `LessonProgress`, `SrsCards`, `ItemMastery`, and `last_synced_at_*` cursors so a subsequent user on the device starts clean.
- **INV-3 (No client-side secrets):** No secrets or `service_role` keys in client code.
- Keep existing `HomeScreen` layout hierarchy and navigation structure intact; dialog, banner, and snackbars follow the existing Material 3 theme.

**Never:**
- Never silently delete `isDirty` rows on `401` session expiry.
- Never auto-commit or push git changes.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|---|---|---|---|---|
| REQ-09 | Offline logout with dirty rows | Tap logout while offline with `isDirty = true` rows | 3s push fails/times out; confirmation dialog warns before wiping local rows; cancelling keeps edits | Keep user logged in locally on cancel |
| REQ-09a | Clean logout wipe | Confirm logout or logout after push succeeds | Supabase signed out; `Users`, `LessonProgress`, `SrsCards`, `ItemMastery`, and `last_synced_at_*` cleared | Allow local wipe even if `signOut()` throws offline |
| REQ-10 | Expired session (`401`) | Gateway throws `401` `AuthException` during `syncAll` | Sync pauses (`sessionExpired = true`); re-login banner shown on `HomeScreen`; `isDirty` rows preserved; re-auth resumes sync | Do not clear `isDirty` or advance cursor |
| REQ-10a | Manual sync trigger | Tap "Đồng bộ ngay" while online vs offline | Online shows synced `SnackBar` with counts; offline shows non-blocking error `SnackBar` | Non-blocking feedback only |
| OKR-3 QA | Multi-device LWW convergence | Simulated Device A & B offline edits merged via LWW | Newer `client_updated_at` wins; both devices converge identically after pull | Conflict resolved deterministically |

</frozen-after-approval>

## Code Map

- `lib/core/sync/sync_service.dart` -- Add `ValueNotifier<bool> sessionExpired`, `hasDirtyRows(userId)`, `pushBeforeLogout(userId, timeout: 3s)`, `clearSessionExpired()`, pause `syncAll`/`scheduleSync` when `sessionExpired.value == true`, and detect `401` (`AuthException` or `PostgrestException`).
- `lib/repositories/auth_repository.dart` -- Update `logout()` to clear `Users`, `LessonProgress`, `SrsCards`, `ItemMastery`, and `last_synced_at_%` metadata in a Drift transaction (child tables before `Users` to respect foreign keys).
- `lib/features/curriculum/home_screen.dart` -- Accept optional `SyncService? syncService`, listen to `syncService.sessionExpired` to show a Material 3 re-login banner + in-place password re-auth dialog, add "Đồng bộ ngay" action (AppBar icon + `_ProfileSettingsSheet` tile) with online/offline `SnackBar`, and guard `_logout()` with 3s `pushBeforeLogout` + confirmation `AlertDialog`.
- `lib/main.dart` -- Pass `syncService` to `HomeScreen`.
- `test/story_03_sync_safety_test.dart` -- Widget, unit, and multi-device LWW integration tests covering REQ-09, REQ-09a, REQ-10, REQ-10a, and OKR-3 QA.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/sync/sync_service.dart` -- Add `sessionExpired` `ValueNotifier<bool>`, `hasDirtyRows`, `pushBeforeLogout` (3s timeout), `clearSessionExpired`, and `401` pause handling -- REQ-09, REQ-10.
- [x] `lib/repositories/auth_repository.dart` -- Wipe local user tables (`itemMastery`, `srsCards`, `lessonProgress`, `users`) and `last_synced_at_%` cursors in `logout()` -- REQ-09a, INV-2.
- [x] `lib/features/curriculum/home_screen.dart`, `lib/main.dart` -- Wire `syncService` into `HomeScreen`; add offline-logout confirmation dialog, `401` re-login banner & in-place re-auth dialog, and "Đồng bộ ngay" trigger with online/offline feedback -- REQ-09, REQ-10, REQ-10a, INV-1.
- [x] `test/story_03_sync_safety_test.dart` -- Add tests for offline logout warning/cancel/confirm, clean logout wipe, `401` pause + re-login recovery, "Đồng bộ ngay" online/offline feedback, and Device A + B LWW convergence -- REQ-09, REQ-09a, REQ-10, REQ-10a, OKR-3.

**Acceptance Criteria:**
- REQ-09: IF a 3-second pre-logout push fails while `isDirty` rows exist, `HomeScreen` shall show a confirmation dialog before clearing local data and preserve edits if cancelled.
- REQ-09a: WHEN logout proceeds, `AuthRepository.logout()` shall sign out Supabase and clear local user tables and sync cursors.
- REQ-10: IF Supabase returns `401` during sync, `SyncService` shall pause sync, preserve `isDirty` rows, and `HomeScreen` shall display a re-login prompt.
- REQ-10a: WHEN the user taps "Đồng bộ ngay" in `HomeScreen`, `SyncService` shall run an immediate sync and show completion or error feedback.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (`quick`)
- Verdict counts: `high`: 1, `medium`: 3, `low`: 0, `false`: 0, `maybe-false`: 0
1. `lib/core/sync/sync_service.dart` (`cancelPendingSync`, `_syncOnce` post-logout write race): **high** -> **patch**. Verified `pushBeforeLogout` timeout leaves `_syncOnce` in flight; if user confirms wipe, `_syncOnce` could write rows or `last_synced_at` cursor after `Users` is wiped. Add `_syncGeneration` incremented in `cancelPendingSync()`/`dispose()` and abort DB writes/cursor updates in `_syncOnce` if `_syncGeneration` changed.
2. `lib/features/curriculum/home_screen.dart` (`_ReLoginDialog`, `_showReLoginDialog`): **medium** -> **patch**. Verified `_ReLoginDialog` popped `true` regardless of `SyncResult.isSuccess`. Return `SyncResult?` / `isSuccess` from `_ReLoginDialog` and show appropriate feedback when post-relogin sync fails.
3. `lib/features/curriculum/home_screen.dart` (`_logout` re-entrancy): **medium** -> **patch**. Verified no `_isLoggingOut` guard during 3s `pushBeforeLogout`. Add `_isLoggingOut` guard in `_HomeScreenState._logout()`.
4. `lib/core/sync/sync_service.dart` (`dispose` vs in-flight `_syncOnce`): **medium** -> **patch**. Verified `dispose()` disposes `sessionExpired` without `_disposed` flag. Add `_disposed` check before mutating `sessionExpired` or calling `onSyncComplete`.

## Design Notes

- **In-place re-login on `401`:** When `sessionExpired` is true and the user taps "Đăng nhập lại" on the `HomeScreen` banner, show a password dialog for `widget.user.email` calling `authRepository.login(email, password)`, then `syncService.clearSessionExpired()` and `syncService.syncAll(user.id)` so `isDirty` rows are never wiped.
- **Foreign-key safe wipe in `AuthRepository.logout()`:** Delete `itemMastery`, `srsCards`, `lessonProgress`, then `users`, plus `appMetadata` keys starting with `last_synced_at_`, inside `_db.transaction(...)`.

## Verification

**Commands:**
- `flutter analyze` -- expected: zero errors or warnings.
- `flutter test test/story_03_sync_safety_test.dart test/sync_service_test.dart test/study_repository_sync_test.dart test/story_01_supabase_auth_sync_test.dart` -- expected: all tests pass.
