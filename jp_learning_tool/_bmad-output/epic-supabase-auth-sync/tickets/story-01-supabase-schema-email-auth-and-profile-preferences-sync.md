---
id: 1
type: story
title: "Supabase schema, email auth, and profile preferences sync"
parent: epic-supabase-auth-sync
covers: [REQ-01, REQ-02, REQ-03, REQ-04]
okrs: [OKR-3]
invariants: [INV-1, INV-2, INV-3]
context:
  - _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md
  - lib/core/db/tables.dart
  - lib/core/db/app_database.dart
  - lib/repositories/auth_repository.dart
  - lib/features/auth/auth_screen.dart
  - lib/core/settings/display_settings.dart
  - lib/main.dart
  - pubspec.yaml
after: []
refined: true
hitl: false
risk: medium
---

# Supabase schema, email auth, and profile preferences sync

## Description

Provisions the 4 Postgres tables, triggers, indexes, and RLS policies on `English-Learning` (`ap-southeast-1`), upgrades Drift to schema v6 with a clean cutover, and switches `AuthScreen` and `AuthRepository` to Supabase Email + Password with synced profile and display preferences.

## Requirements

- **REQ-01 — Supabase schema and RLS:** The Supabase `English-Learning` (`ljvleavmgfiaafhcmrvf`) database shall provision `profiles`, `lesson_progress`, `srs_cards`, and `item_mastery` with RLS, composite indexes, and sync triggers.
- **REQ-02 — Email authentication:** WHEN a user submits email and password on `AuthScreen`, `AuthRepository` shall authenticate via Supabase Auth without requiring email confirmation.
- **REQ-02a — Auth failure feedback:** IF Supabase Auth rejects credentials or network fails during sign-in, THEN `AuthScreen` shall display an inline Vietnamese error message.
- **REQ-03 — Clean local cutover:** WHEN Drift upgrades from schema v5 to v6, `AppDatabase` shall clear legacy local user rows and add sync columns.
- **REQ-04 — Profile and preferences sync:** WHEN a user logs in or updates profile or display settings, the app shall persist locally and sync `profiles` with Supabase.

## Invariants & Boundaries

- Binding invariants: `INV-1` (Local-first UI), `INV-2` (Strict tenant isolation), `INV-3` (No client-side secrets).
- Must not change: The 7 curriculum tables and `SeedLoader` JSON seeding flow remain untouched; existing `AuthScreen` visual style stays consistent.

## Verification

| Case / ID | Input / Condition | Expected Observable Output | Check Method |
| --- | --- | --- | --- |
| REQ-01 | Apply Postgres migration on `ljvleavmgfiaafhcmrvf` | 4 tables, triggers, composite indexes, and RLS active; `get_advisors` returns 0 RLS/index errors | Supabase MCP `get_advisors` |
| REQ-02 | Valid email + password signup on `AuthScreen` | Account created in `auth.users`, `profiles` row auto-inserted, user enters onboarding | Integration / manual test |
| REQ-02a | Invalid password or duplicate email | Inline Vietnamese error shown; app stays on `AuthScreen` | Widget test |
| REQ-03 | Open Drift DB at v5 and upgrade to v6 | Legacy `Users`/progress rows cleared; `isDirty`, `deletedAt`, and profile columns exist | Drift migration unit test |
| REQ-04 (OKR-3) | Change `target_level`, dark mode, `showReading`, then reinstall & log in | Restored `target_level`, theme mode, and display toggles match prior session | Fresh-install test |

Verify: Register with email + password, complete onboarding, toggle dark mode and reading visibility, clear local app storage, log in again, and confirm all profile settings restore while `get_advisors` reports zero RLS errors.

## References

- parent — _bmad-output/epic-supabase-auth-sync/epic-supabase-auth-sync.md, section Requirements
- architecture — _bmad-output/epic-supabase-auth-sync/solution-design-supabase-sync/solution-design-supabase-sync.md, sections Proposed solution, Operational and security posture
