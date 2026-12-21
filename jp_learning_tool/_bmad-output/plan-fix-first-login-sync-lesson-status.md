---
title: 'Refresh lesson list status after initial login sync completes'
type: bugfix
ticket: ''
created: '2026-12-21'
status: built
baseline_revision: '2edaa69bd867b2134b2ecebccdc30568054b064d'
route: oneshot
route_source: auto
risk: low
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - lib/core/sync/sync_service.dart
  - lib/features/curriculum/home_screen.dart
  - lib/main.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** On first login, `HomeScreen` mounts and loads lesson progress from Drift before `SyncService.syncAll()` finishes pulling remote `lesson_progress`, `srs_cards`, and `item_mastery` rows in the background, leaving the lesson list showing stale (`not_started`) statuses until the user manually refreshes or reloads the app.

**Approach:** Expose a pull-completion notification from `SyncService` when remote rows are merged into Drift, and subscribe to it in `HomeScreen` so `_loadData()` automatically refreshes the course lesson list and progress indicators without requiring an app reload.

</frozen-after-approval>

## Implementation Notes

- Routed to `oneshot`: localized fix across `lib/core/sync/sync_service.dart` and `lib/features/curriculum/home_screen.dart` plus a targeted widget/unit test (estimated < 100 lines).
- Added `SyncService.pulledDataVersion` (`ValueNotifier<int>`) incremented in `_syncOnce` when `!isStale() && pulledCount > 0`, and disposed in `SyncService.dispose()`.
- Subscribed `HomeScreen` to `widget.syncService?.pulledDataVersion` (in `initState`, `didUpdateWidget`, `dispose`) to re-run `_loadData()`, with `_loadGeneration` guard to prevent stale async responses from overwriting newer loads.
- Added widget test in `test/home_lesson_status_test.dart` verifying `HomeScreen` updates lesson status automatically after `syncAll` pulls remote progress.
- Patched `_syncOnce` in `lib/core/sync/sync_service.dart` to require `errorCode == null` before incrementing `pulledDataVersion`.

## Plan Change Log

## Review Triage Log

- **medium (patch):** `lib/core/sync/sync_service.dart` (`_syncOnce`) incremented `pulledDataVersion` on `pulledCount > 0` without checking `errorCode == null` (transaction could roll back after `pulledCount` was computed). Patched to `if (errorCode == null && pulledCount > 0)`.

## Verification

**Commands:**
- `flutter test test/home_lesson_status_test.dart test/sync_service_test.dart test/story_01_supabase_auth_sync_test.dart` -- expected: all tests pass
