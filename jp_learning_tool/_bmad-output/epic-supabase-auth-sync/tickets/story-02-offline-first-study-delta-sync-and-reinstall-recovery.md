---
id: 2
type: story
title: "Offline-first study delta sync and reinstall recovery"
parent: epic-supabase-auth-sync
covers: [REQ-05, REQ-06, REQ-07, REQ-08]
okrs: [OKR-1, OKR-2, OKR-3]
invariants: [INV-1, INV-2, INV-4]
context:
  - _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md
  - lib/core/db/tables.dart
  - lib/core/db/app_database.dart
  - lib/repositories/study_repository.dart
  - lib/main.dart
after: [1]
refined: true
hitl: false
risk: medium
---

# Offline-first study delta sync and reinstall recovery

## Description

Implements `SyncService` for bidirectional offline-first delta sync across `lesson_progress`, `srs_cards`, and `item_mastery`, converts SRS undo into soft-delete, and wires lifecycle sync hooks and OKR-2 telemetry into the app.

## Requirements

- **REQ-05 (OKR-1) — Local-first study mutation:** WHEN a user updates lesson progress, mastery, favorites, or SRS cards, `StudyRepository` shall write Drift with UTC `updatedAt` and `isDirty = true` within 50 ms.
- **REQ-06 — Soft-delete SRS undo:** WHEN `StudyRepository.restoreSrsCard` undoes a newly created card, `StudyRepository` shall set `deletedAt` and `isDirty = true` instead of hard-deleting.
- **REQ-06a — Active row filtering:** WHILE querying study progress, mastery, favorites, or due SRS cards, `StudyRepository` shall exclude rows where `deletedAt` is not null.
- **REQ-07 (OKR-2, OKR-3) — Bidirectional delta sync:** WHEN sync triggers on login, startup, resume, or debounced mutation, `SyncService` shall push `isDirty` rows and pull server deltas under a single-flight lock.
- **REQ-07a — Offline fault tolerance:** IF network fails during sync, THEN `SyncService` shall retain `isDirty = true` and retry on the next resume or mutation.
- **REQ-08 (OKR-2) — Sync telemetry:** WHEN a sync cycle finishes, `SyncService` shall log batch duration in milliseconds, pushed count, pulled count, and error code if failed.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Local-first UI), `INV-2` (Strict tenant isolation), `INV-4` (Curriculum ID stability).
- Must not change: SM-2 scheduling math in `StudyRepository.recordSrsReview` and local curriculum queries remain unchanged.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-05 (OKR-1) | Complete vocab, toggle favorite, review SRS card offline | Local Drift writes complete in <= 50 ms with `isDirty = true` | Unit test with timing check |
| REQ-06, REQ-06a | Create SRS card then call `restoreSrsCard(previous: null)` | Row stays with `deletedAt != null`, `isDirty = true`, excluded from due counts | Unit test |
| REQ-07 (OKR-2, OKR-3) | Reconnect after offline study; then fresh-install login | Dirty rows push & pull in <= 2 s; fresh login restores 100% of progress | Integration test |
| REQ-07a | Trigger sync while Supabase client throws socket error | No crash; `isDirty` remains `true`; next online sync succeeds | Unit test with mock client |
| REQ-08 (OKR-2) | Complete one online sync batch | Log entry contains duration (ms), pushed count, pulled count | Unit test |

Verify: Study a lesson offline (mark vocab done, favorite kanji, review and undo an SRS card), reconnect to sync, clear local app storage, log in again, and confirm all progress, favorites, and undone card state match exactly.

## References

- parent — _bmad-output/epic-supabase-auth-sync/epic-supabase-auth-sync.md, section Requirements
- architecture — _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md, sections Proposed solution, Integration and data flows
