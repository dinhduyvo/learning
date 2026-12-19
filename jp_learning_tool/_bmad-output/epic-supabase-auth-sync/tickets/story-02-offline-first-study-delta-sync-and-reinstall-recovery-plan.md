---
title: 'Offline-first study delta sync and reinstall recovery'
type: feature
ticket: '2'
created: '2026-12-20'
status: built
baseline_revision: '451d5c120d1f7efb27cad062512010552df4201f'
route: full
route_source: auto
risk: medium
review: quick
review_source: pinned
lenses_ran: [quick]
review_loop_iteration: 0
context:
  - _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md
  - lib/core/db/tables.dart
  - lib/core/db/app_database.dart
  - lib/repositories/study_repository.dart
  - lib/main.dart
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-05, REQ-06, REQ-06a, REQ-07, REQ-07a, REQ-08, INV-1, INV-2, INV-4, OKR-1, OKR-2, OKR-3

**Problem:** `StudyRepository` currently writes only to local Drift SQLite without `isDirty` tracking or UTC `updatedAt`, hard-deletes undone SRS cards (preventing cross-device undo sync), and has no `SyncService` to push/pull `lesson_progress`, `srs_cards`, and `item_mastery` with Supabase.

**Approach:** Update `StudyRepository` to record UTC `updatedAt`, `isDirty = true`, soft-delete `deletedAt` on `restoreSrsCard(previous: null)`, and filter `deletedAt IS NULL` on active queries; implement `SyncService` with a testable `SyncGateway` for single-flight bidirectional delta sync and telemetry; and wire startup, login, `AppLifecycleState.resumed`, and debounced mutation triggers in `lib/main.dart`.

## Boundaries & Constraints

**Always:**
- **INV-1 (Local-first UI):** Study mutations read/write Drift SQLite directly within <= 50 ms (`OKR-1`); network failures never block or crash study actions.
- **INV-2 (Strict tenant isolation):** All pushed/pulled rows scope to the authenticated `user_id` and respect Supabase RLS.
- **INV-4 (Curriculum ID stability):** `lesson_id` and `item_id` values synced match deterministic IDs seeded from `assets/data/*.json`.
- Preserve existing SM-2 scheduling math in `StudyRepository.recordSrsReview` and all local curriculum queries.

**Never:**
- Do not implement pre-logout 3-second dirty check dialog, 401 expired-session recovery banner, or manual "Sync now" UI button — deferred to Story 03 (`3`).
- Do not sync the 7 static curriculum tables or local Kaiwa audio files.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|---|---|---|---|---|
| REQ-05 / OKR-1 | Local-first study mutation | Complete vocab, toggle favorite, update lesson progress, or review SRS card offline | Drift row written in <= 50 ms with UTC `updatedAt`, `isDirty = true`, `deletedAt = null` | No error expected |
| REQ-06 / REQ-06a | Soft-delete SRS undo | Create SRS card then call `restoreSrsCard(previous: null)` | Row retained with `deletedAt != null`, `isDirty = true`, excluded from due counts and active queries | No error expected |
| REQ-07 / OKR-2 / OKR-3 | Bidirectional delta sync & reinstall | Reconnect after offline study; then clear local DB and log in | Dirty rows pushed (`isDirty = false`) and remote deltas pulled in <= 2 s; fresh login restores 100% of progress, favorites, and undone cards | LWW skips overwriting newer dirty local rows |
| REQ-07a | Offline / socket failure | `SyncService.syncAll()` while gateway throws `SocketException` | No crash; `isDirty` remains `true`; next online sync pushes pending rows | Log `errorCode`, retain cursor |
| REQ-08 / OKR-2 | Sync telemetry | Complete one sync cycle (success or failure) | Structured log / `SyncResult` records duration (ms), pushed count, pulled count, and error code | Capture error code on failure |

</frozen-after-approval>

## Code Map

- `lib/repositories/study_repository.dart` -- All study mutations (`upsertLessonProgress`, `setItemMastery`, `setItemFavorite`, `recordSrsReview`, `restoreSrsCard`) and read queries (`getProgressMap`, `getLessonSectionStatus`, `getFavoriteVocabItems`, `getFavoriteKanjiItems`, `getSrsCard`, `getDueSrsCount`, `getDueVocabItems`, `getDueKanjiItems`, `getDueKanjiCount`). Add `VoidCallback? onDataMutated`.
- `lib/core/sync/sync_service.dart` -- New file: `SyncGateway` interface, `SupabaseSyncGateway`, `SyncResult`, and `SyncService` (single-flight lock, 2s debounced `scheduleSync`, push dirty rows, delta pull via `AppMetadata` cursor `last_synced_at_<userId>`, LWW merge, telemetry logging).
- `lib/core/db/tables.dart` & `lib/core/db/app_database.dart` -- Already have `isDirty`, `deletedAt`, and `AppMetadata` from Story 01 (v6); no schema change needed.
- `lib/main.dart` -- Instantiate `SyncService`, wire `studyRepository.onDataMutated = () => syncService.scheduleSync(userId)`, trigger `syncAll` on startup, `_handleAuthenticated`, and `AppLifecycleState.resumed` via `WidgetsBindingObserver`.
- `test/study_repository_sync_test.dart`, `test/sync_service_test.dart` -- New unit & integration tests covering REQ-05 through REQ-08, OKR-1, OKR-2, OKR-3.

## Tasks & Acceptance

**Execution:**
- [x] `lib/repositories/study_repository.dart` -- Set UTC `updatedAt`, `isDirty = true`, `deletedAt = null` on active mutations; convert `restoreSrsCard(previous: null)` to soft-delete (`deletedAt != null`, `isDirty = true`); filter `deletedAt.isNull()` on all active read queries; add `VoidCallback? onDataMutated` hook -- REQ-05, REQ-06, REQ-06a, OKR-1.
- [x] `lib/core/sync/sync_service.dart` -- Implement `SyncGateway`, `SupabaseSyncGateway`, `SyncResult`, and `SyncService` with single-flight coalescing lock, 2s debounce, dirty-row push (`onConflict` composite keys), `AppMetadata` cursor delta pull, LWW merge, offline fault tolerance, and telemetry logging -- REQ-07, REQ-07a, REQ-08, INV-1, INV-2, INV-4, OKR-2, OKR-3.
- [x] `lib/main.dart` -- Wire `SyncService` into `_JpLearningAppState` for startup, login, `AppLifecycleState.resumed`, and `StudyRepository.onDataMutated` -- REQ-07, INV-1.
- [x] `test/study_repository_sync_test.dart`, `test/sync_service_test.dart` -- Add tests for <= 50 ms local write + `isDirty`, soft-delete undo + active query exclusion, offline fault tolerance, telemetry output, LWW conflict resolution, and fresh-install recovery -- REQ-05, REQ-06, REQ-06a, REQ-07, REQ-07a, REQ-08, OKR-1, OKR-2, OKR-3.

**Acceptance Criteria:**
- REQ-05: WHEN a user updates lesson progress, mastery, favorites, or SRS cards, `StudyRepository` shall write Drift with UTC `updatedAt` and `isDirty = true` within <= 50 ms.
- REQ-06: WHEN `StudyRepository.restoreSrsCard(previous: null)` is called, the row shall remain in `SrsCards` with non-null `deletedAt` and `isDirty = true`, and shall be excluded from due counts and active queries.
- REQ-07: WHEN `SyncService.syncAll(userId)` runs after offline mutations or on a clean database, it shall push all `isDirty` rows, pull remote deltas since `last_synced_at_<userId>`, merge via LWW, and log duration (ms), pushed count, and pulled count.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (`quick`)
- Verdict counts: `high`: 0, `medium`: 3, `low`: 1, `false`: 0, `maybe-false`: 0
1. `lib/core/sync/sync_service.dart` (`_syncOnce` same-second `updatedAt` truncation): **medium** -> **patch**. Verified Drift stores `DateTimeColumn` in Unix seconds; a concurrent edit in the same second during an in-flight push would have `isDirty` cleared. Track a monotonic mutation generation counter incremented on `scheduleSync` so `isDirty` is not cleared if a local mutation occurred during push.
2. `lib/core/sync/sync_service.dart` (`_mergeLessonProgress`, `_mergeSrsCard`, `_mergeItemMastery` tie handling): **medium** -> **patch**. Verified `isAfter` overwrites dirty local rows on same-second ties; use `!local.updatedAt.toUtc().isBefore(clientUpdatedAt)`.
3. `lib/core/sync/sync_service.dart` + `lib/main.dart` (coalesced `syncAll` return & logout debounce cancel): **medium** -> **patch**. Verified coalesced `syncAll` returns `0/0/0` early and `onLoggedOut` leaves `_debounceTimer` active. Expose `cancelPendingSync()` called on logout, and await/return the active sync future when coalescing.
4. `test/sync_service_test.dart` (LWW pull-protection test): **low** -> **patch**. Verified `FakeSyncGateway` overwrote the server row during push before pull ran; update test so the pull-side LWW guard is genuinely exercised.

## Design Notes

- **`SyncGateway` seam:** Mirror `AuthGateway` in `auth_repository.dart` so `SyncService` uses `SupabaseSyncGateway` in production and an in-memory fake in `test/sync_service_test.dart` (enabling deterministic offline, LWW, and fresh-install recovery tests).
- **Race-safe `isDirty` clearing:** When marking pushed rows clean, update `isDirty = false` with `.where((t) => t.id.equals(row.id) & t.updatedAt.equals(row.updatedAt))` so concurrent local edits made during an in-flight push remain dirty for the next cycle.
- **Re-activating soft-deleted rows:** `recordSrsReview`, `upsertLessonProgress`, `setItemMastery`, and `setItemFavorite` must query existing rows *without* `deletedAt.isNull()` so re-creating a previously undone row updates the existing `(userId, ...)` row with `deletedAt = null` instead of violating the unique constraint.

## Verification

**Commands:**
- `flutter analyze` -- expected: zero errors or warnings.
- `flutter test` -- expected: all existing and new Story 02 tests pass.
