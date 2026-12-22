---
type: epic
title: "Supabase Auth & Multi-Device Offline-First Sync"
okrs: [OKR-1, OKR-2, OKR-3]
invariants: [INV-1, INV-2, INV-3, INV-4]
sources:
  - _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md
companions:
  - _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md
after: []
refined: true
risk: medium
---

# Supabase Auth & Multi-Device Offline-First Sync

## Description

Replaces local-only SHA-256 authentication with Supabase Auth (Email + Password) and adds offline-first bidirectional delta sync across 4 user-owned tables (`profiles`, `lesson_progress`, `srs_cards`, `item_mastery`) on the Singapore (`ap-southeast-1`) Supabase project `English-Learning` (`ljvleavmgfiaafhcmrvf`), grounded in [solution-design-supabase-sync.md](solution-design-supabase-sync/solution-design-supabase-sync.md).

## Outcome

Learners on Android and iOS keep their account, study progress, SRS review schedules, favorites, and display preferences across reinstalls and multiple devices while studying offline without latency.

## OKRs

| ID | Measure | Baseline | Passable | Good | Excellent | How Measured | Owning Stories |
| --- | --- | --- | --- | --- | --- | --- | --- |
| OKR-1 | Offline study UI write latency (p95) | Local SQLite only (no sync) | <= 50 ms | <= 16 ms | <= 8 ms | Local repository write timing in tests/logs | S2 |
| OKR-2 | Delta sync batch duration (<= 50 rows, 4G) | N/A (no cloud sync) | <= 2 s | <= 800 ms | <= 400 ms | `SyncService` batch duration log (ms) | S2 |
| OKR-3 | Reinstall & multi-device data recovery | 0% (full reset on reinstall) | 100% of synced tables | 100% + prefs restored | 100% + conflict-free undo | Fresh-install login integration test | S1, S2 |

## Invariants

- **INV-1 — Local-first UI:** Flutter screens and repositories shall read and write Drift SQLite directly without waiting on network calls.
- **INV-2 — Strict tenant isolation:** Supabase Postgres shall enforce Row Level Security on all 4 user tables using `(select auth.uid())`.
- **INV-3 — No client-side secrets:** The Flutter app shall load only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` via `--dart-define` and never embed `service_role`.
- **INV-4 — Curriculum ID stability:** Synced `lesson_id` and `item_id` values shall match the deterministic IDs seeded from `assets/data/*.json`.

## Requirements

- **REQ-01 — Supabase schema and RLS:** The Supabase `English-Learning` (`ljvleavmgfiaafhcmrvf`, `ap-southeast-1`) database shall provision `profiles`, `lesson_progress`, `srs_cards`, and `item_mastery` with RLS, composite indexes, auto-profile trigger, and LWW timestamp trigger.
- **REQ-02 — Email authentication:** WHEN a user submits email and password on `AuthScreen`, `AuthRepository` shall authenticate via Supabase Auth without requiring email confirmation.
- **REQ-03 — Clean local cutover:** WHEN Drift upgrades from schema v5 to v6, `AppDatabase` shall clear legacy local user rows and add sync columns (`isDirty`, `deletedAt`, profile preference fields).
- **REQ-04 — Profile and preferences sync:** WHEN a user logs in or updates profile or display settings, the app shall persist locally and sync `profiles` with Supabase.
- **REQ-05 — Local-first study mutation:** WHEN a user updates lesson progress, item mastery, favorites, or SRS reviews, `StudyRepository` shall write Drift with UTC `updatedAt` and `isDirty = true` within 50 ms (OKR-1).
- **REQ-06 — Soft-delete SRS undo:** WHEN `StudyRepository.restoreSrsCard` undoes a newly created card, `StudyRepository` shall set `deletedAt` and `isDirty = true` instead of hard-deleting the row.
- **REQ-07 — Bidirectional delta sync:** WHEN sync triggers on login, startup, resume, or mutation, `SyncService` shall push `isDirty` rows and pull server deltas (OKR-2, OKR-3).
- **REQ-08 (OKR-2) — Sync telemetry:** WHEN a sync cycle completes, `SyncService` shall log batch duration in milliseconds, pushed row count, pulled row count, and error code if failed.
- **REQ-09 — Offline logout safety:** IF a 3-second pre-logout push fails with pending `isDirty` rows, THEN the app shall require confirmation before clearing local data.
- **REQ-10 — Expired session recovery:** IF Supabase returns an authentication error (`401`) during sync, THEN `SyncService` shall pause sync and display a re-login prompt without deleting local `isDirty` rows.

## Story Coverage Matrix

| Story | Chunky Vertical Slice | Requirements Covered | Binding Invariants | OKRs Moved |
| --- | --- | --- | --- | --- |
| **S1** | Supabase Schema, Email Auth & Profile Preferences Sync | REQ-01, REQ-02, REQ-03, REQ-04 | INV-1, INV-2, INV-3 | OKR-3 |
| **S2** | Offline-First Study Delta Sync & Reinstall Recovery | REQ-05, REQ-06, REQ-07, REQ-08 | INV-1, INV-2, INV-4 | OKR-1, OKR-2, OKR-3 |
| **S3** | Offline Logout Safety, Session Expiry Recovery & Multi-Device QA | REQ-09, REQ-10 | INV-1, INV-2, INV-3 | OKR-2, OKR-3 |

## Done when

- Supabase `English-Learning` (`ljvleavmgfiaafhcmrvf`, `ap-southeast-1`) passes `get_advisors` with zero RLS or missing-index security/performance errors (`INV-2`).
- Fresh reinstall + email login restores 100% of profile settings, lesson progress, SRS cards, and favorites (`OKR-3`).
- Offline study writes complete locally in <= 50 ms (`OKR-1`) and delta sync completes in <= 2 s (`OKR-2`) once reconnected.
- Two-device offline edit, SRS undo soft-delete, offline logout warning, and expired-session recovery pass automated verification.

## Boundaries

- Non-goal: No migration of legacy local-only SHA-256 accounts; users register fresh with email and password.
- Non-goal: No cloud sync for the 7 static curriculum tables (`Lessons`, `VocabItems`, `GrammarPoints`, `KanjiItems`, `KaiwaLines`, `ReadingPassages`, `ReadingQuestions`).
- Non-goal: No cloud sync for local Kaiwa voice recording files.
- Non-goal: No OAuth (Google/Apple) or Web Drift WASM adapter in this epic (repository seam keeps Web migration isolated to `AppDatabase.open()`).

## References

- architecture — _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md, sections Proposed solution, Integration and data flows, Operational and security posture

## Notes

- Decision (2026-12-19): User deleted the initial `eu-west-1` project and recreated `English-Learning` in Singapore (`ap-southeast-1`, `ljvleavmgfiaafhcmrvf`); Phase 1 targets `ljvleavmgfiaafhcmrvf` directly with no region migration needed.
- Decision (2026-12-19): Email confirmation stays disabled for initial onboarding; re-enabling Confirm Email + Turnstile CAPTCHA and Supabase Pro upgrade are tracked as pre-public-marketing hardening.
- Decision (2026-12-19): Approved 3-story sequential vertical slice (`S1 -> S2 -> S3`), skipped separate UX pass (keep existing UI patterns for email auth, logout warning dialog, and session banner), and moved `solution-design-supabase-sync/` into this epic folder.
