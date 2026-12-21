---
title: "Solution Design: Supabase Auth & Multi-Device Offline-First Sync"
template: solution-design
version: 1.0.0
status: final
created: "2026-12-19"
updated: "2026-12-19"
sources:
  - lib/core/db/tables.dart
  - lib/core/db/app_database.dart
  - lib/repositories/auth_repository.dart
  - lib/repositories/study_repository.dart
  - lib/core/session/session_service.dart
  - lib/core/settings/display_settings.dart
  - lib/features/auth/auth_screen.dart
  - lib/main.dart
  - pubspec.yaml
---

# Solution Design: Supabase Auth & Multi-Device Offline-First Sync

## Table of Contents

- [Executive summary](#executive-summary)
- [Problem and constraints](#problem-and-constraints)
- [Options considered](#options-considered)
- [Proposed solution](#proposed-solution)
- [Integration and data flows](#integration-and-data-flows)
- [Operational and security posture](#operational-and-security-posture)
- [Rollout and risks](#rollout-and-risks)
- [Cost and effort](#cost-and-effort)
- [Open questions](#open-questions)

## Executive summary

**Problem:** `jp_learning_tool` currently stores user accounts, study progress, SRS review state, favorites, and display preferences only in local SQLite (`jp_learning_tool.sqlite`) and `SharedPreferences`. Reinstalling the app or switching devices wipes all user data, blocking public launch across Android, iOS, and future Web clients.

**Recommended design:** Keep Drift SQLite as the offline-first local store for instant UI reads/writes, replace local SHA-256 authentication with **Supabase Auth (Email + Password)** via `supabase_flutter` (`^2.18.5`), and add a lightweight bidirectional **Delta Sync** layer for the 4 user-owned tables (`profiles`, `lesson_progress`, `srs_cards`, `item_mastery`) hosted on a Supabase Postgres 17 project in **Singapore (`ap-southeast-1`)** (replacing the initial empty `English-Learning` instance in `eu-west-1` to minimize APAC latency). The 7 static curriculum tables remain bundled and locally seeded from `assets/data/*.json`.

**Why it beats alternatives:** Compared to third-party sync engines (PowerSync/Brick), a ~350-line Dart delta sync over 4 low-write tables avoids extra cloud dependencies and codegen weight while preserving full offline study. Compared to online-only queries, it eliminates network latency during flashcards and SRS reviews and guarantees uninterrupted offline study.

**Key trade-offs & risks accepted:**
- Clean cutover with no migration of legacy local-only accounts (users register fresh with email + password).
- Email confirmation is temporarily disabled for frictionless onboarding, mitigated by Supabase Auth rate limits now and re-enabling Confirm Email + Turnstile CAPTCHA before broad public marketing.
- Last-Write-Wins (LWW) conflict resolution using `client_updated_at` with server-assigned `updated_at` cursors.

**Decision status:** Approved by Project Owner; ready for Phase 1 provisioning (`ap-southeast-1`) and implementation.

## Problem and constraints

### Business & Technical Driver
- **Trigger:** Reinstalling the app or installing on a second device resets accounts and all learning progress because data lives exclusively in device-local storage ([app_database.dart](../../lib/core/db/app_database.dart), [session_service.dart](../../lib/core/session/session_service.dart), [display_settings.dart](../../lib/core/settings/display_settings.dart)).
- **Stakes:** Preparing for **public launch** to external users on **Android and iOS**, with **Web** planned as a follow-up platform.
- **Target Backend:** Supabase Postgres 17 project in **Singapore (`ap-southeast-1`)** to minimize RTT (~30–60 ms) for Vietnam/APAC users (replacing the initial empty `English-Learning` project `amdptzanefavbvxsdwaw` created in `eu-west-1`).

### Scope & Non-Goals
- **In scope:**
  - Replace local SHA-256 auth ([auth_repository.dart](../../lib/repositories/auth_repository.dart)) with Supabase Auth (Email + Password, email confirmation temporarily disabled).
  - Sync 4 user-owned entities: `profiles` (including `display_name`, `target_level`, `needs_onboarding`, `theme_mode`, `show_reading`, `show_meaning_vi`), `lesson_progress`, `srs_cards`, and `item_mastery`.
  - Offline-first study with automatic delta push/pull on login, app resume, and manual sync trigger.
- **Explicit non-goals:**
  - **No legacy local account migration:** Existing local SQLite accounts are not migrated to Supabase; users start fresh with email + password.
  - **No curriculum cloud sync:** The 7 curriculum tables (`Lessons`, `VocabItems`, `GrammarPoints`, `KanjiItems`, `KaiwaLines`, `ReadingPassages`, `ReadingQuestions`) continue to be seeded locally from `assets/data/*.json` via `SeedLoader`.
  - **No audio file sync:** Local Kaiwa voice recordings stay device-local.
  - **No OAuth / social login** in this phase (can be added later on top of Supabase Auth without schema changes).
  - **No Web Drift adapter implementation** in this phase (architecture keeps storage behind repositories so `drift_flutter` + WASM can drop in when Web ships).

### Binding Objectives & Invariants
| ID | Handle | Bound / Rule |
| --- | --- | --- |
| **OKR-1** | **Offline study responsiveness** | Passable: `<= 50 ms` local UI write latency (p95); Good: `<= 16 ms`. Zero network calls on the UI hot path. |
| **OKR-2** | **Delta sync latency** | Passable: `<= 2 s` for a typical session delta (`<= 50` rows) over 4G; Good: `<= 800 ms` (targeting `ap-southeast-1` from APAC). |
| **OKR-3** | **Reinstall recovery** | 100% of synced user progress, SRS cards, favorites, and display preferences restore on fresh install after login. |
| **INV-1** | **Local-first UI** | Widgets and repositories shall read and write Drift SQLite directly; network failure shall never block or crash study actions. |
| **INV-2** | **Strict tenant isolation** | Every user-owned Postgres table shall enable RLS and restrict `SELECT`/`INSERT`/`UPDATE`/`DELETE` to `authenticated` rows where `(select auth.uid()) = user_id` (or `id` for `profiles`). |
| **INV-3** | **No client-side secrets** | The Flutter app shall embed only `SUPABASE_URL` and the public `SUPABASE_PUBLISHABLE_KEY` via `--dart-define`; `service_role` keys shall never enter client code. |
| **INV-4** | **Curriculum ID stability** | `lesson_id` and `item_id` values synced to Supabase shall match the deterministic IDs seeded from `assets/data/*.json`. |

## Options considered

### 1. Authentication Strategy
| Option | Strengths | Costs & risks | OKR/INV fit |
| --- | --- | --- | --- |
| **A. Supabase Auth — Email + Password (Chosen)** | Standard JWT sessions, native RLS integration, built-in rate limiting, password reset ready, easy future upgrade to Google/Apple OAuth. Removes custom password hashing ([auth_repository.dart](../../lib/repositories/auth_repository.dart)). | Requires updating [auth_screen.dart](../../lib/features/auth/auth_screen.dart) from `username` to `email`. Temporarily disabling email confirmation requires rate-limit guardrails. | Satisfies INV-2, INV-3 |
| **B. Supabase Auth — Synthetic Email (`username@app.local`)** | Keeps current `username` input field with full RLS. | No real password recovery email; awkward migration path for public launch. | Weak for public launch |
| **C. Status quo (Local SHA-256) + custom Postgres `users` table** | Zero changes to auth UI. | Cannot leverage `auth.uid()` RLS safely; exposes password hashes or requires a custom backend auth server. | Violates INV-2 |

### 2. Sync Architecture
| Option | Strengths | Costs & risks | OKR/INV fit |
| --- | --- | --- | --- |
| **A. Drift Local-First + Lightweight Delta Sync via `supabase_flutter` (Chosen)** | Preserves instant offline UX; only 4 small tables with low write volume; ~350 lines of Dart; zero extra cloud vendors; simple debugging. | Must implement `is_dirty` tracking, `deleted_at` soft-delete (for `restoreSrsCard`), and LWW trigger in Postgres. | Satisfies OKR-1, OKR-2, OKR-3, INV-1 |
| **B. Managed Sync Engine (PowerSync / ElectricSQL / Brick)** | Automatic bidirectional sync and realtime streaming out of the box. | Adds an external sync service (cost + ops) or heavy codegen layer (Brick) disproportionate to 4 small tables. | Over-engineered for current scale |
| **C. Online-Only Supabase Queries (Drop local user tables)** | Minimal client code; single source of truth on server. | Breaks completely offline; every flashcard/SRS tap blocks on network RTT. | Violates OKR-1, INV-1 |

## Proposed solution

### Component Architecture & Trust Boundaries

```mermaid
flowchart LR
  subgraph Client["Flutter App (Android / iOS / Future Web)"]
    UI["Screens & Widgets\n(AuthScreen, Home, Lesson, Study)"]
    DS["DisplaySettingsController\n& ThemeMode"]
    AR["AuthRepository"]
    SR["StudyRepository"]
    SYNC["SyncService\n(Push Dirty + Pull Delta)"]
    DB[("Drift SQLite\n(4 User Tables + 7 Curriculum Tables)")]
    SP[("SharedPreferences\n(Theme/Display Cache)")]
  end

  subgraph Supabase["Supabase Project (ap-southeast-1)"]
    AUTH["Supabase Auth\n(Email + Password JWT)"]
    API["PostgREST API\n(RLS Enforced)"]
    PG[("Postgres 17.12\nprofiles, lesson_progress,\nsrs_cards, item_mastery")]
  end

  UI --> AR
  UI --> SR
  UI --> DS
  AR --> DB
  SR --> DB
  DS --> SP
  DS --> SYNC
  AR -->|"signUp / signIn / signOut"| AUTH
  SR -->|"notify dirty"| SYNC
  SYNC -->|"read dirty / merge pull"| DB
  SYNC -->|"upsert & delta select (JWT)"| API
  API --> PG
  AUTH -.->|"after insert trigger"| PG
```

### Data Ownership & Schema Contracts

#### 1. Supabase Postgres Schema (`public` on Singapore `ap-southeast-1` project)

All timestamps use `timestamptz` (UTC). Two timestamp columns separate **conflict ordering** from **delta cursoring**:
- `client_updated_at`: UTC timestamp written by the client at mutation time (used for LWW comparison).
- `updated_at`: Server-assigned `now()` set by trigger on every accepted write (used strictly for monotonic `updated_at > last_synced_at` delta pulls, eliminating client clock-skew gaps).

```sql
-- Shared LWW + server-cursor trigger function
create or replace function public.handle_sync_timestamps()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'UPDATE' and new.client_updated_at < old.client_updated_at then
    -- Stale offline write: keep newer server state unchanged
    return old;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

-- 1. User profiles + synced display/theme preferences
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  target_level text not null default 'N5' check (target_level in ('N5', 'N4', 'B1', 'B2')),
  needs_onboarding boolean not null default true,
  theme_mode text not null default 'system' check (theme_mode in ('system', 'light', 'dark')),
  show_reading boolean not null default true,
  show_meaning_vi boolean not null default true,
  client_updated_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);

-- 2. Lesson progress
create table public.lesson_progress (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  lesson_id text not null,
  status text not null default 'not_started' check (status in ('not_started', 'in_progress', 'completed')),
  quiz_score smallint check (quiz_score between 0 and 100),
  kaiwa_done boolean not null default false,
  reading_done boolean not null default false,
  client_updated_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (user_id, lesson_id)
);

-- 3. Spaced repetition cards (SM-2)
create table public.srs_cards (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  item_type text not null check (item_type in ('vocab', 'grammar', 'kanji')),
  item_id text not null,
  ease_factor double precision not null default 2.5,
  interval_days integer not null default 0,
  repetitions integer not null default 0,
  next_review_at timestamptz not null,
  client_updated_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (user_id, item_type, item_id)
);

-- 4. Per-item mastery & favorites
create table public.item_mastery (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  item_type text not null check (item_type in ('vocab', 'grammar', 'kanji')),
  item_id text not null,
  is_done boolean not null default false,
  is_favorite boolean not null default false,
  client_updated_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (user_id, item_type, item_id)
);

-- Composite indexes covering both RLS (user_id) and delta pull (updated_at)
create index lesson_progress_user_updated_idx on public.lesson_progress (user_id, updated_at);
create index srs_cards_user_updated_idx on public.srs_cards (user_id, updated_at);
create index item_mastery_user_updated_idx on public.item_mastery (user_id, updated_at);
```

- **Auto-profile trigger:** An `AFTER INSERT ON auth.users` trigger (`private.handle_new_user()`, `SECURITY DEFINER`, `set search_path = ''`, execute revoked from `PUBLIC`/`anon`/`authenticated`) inserts the initial `public.profiles` row using `new.raw_user_meta_data->>'display_name'`.
- **Sync triggers:** Attach `BEFORE INSERT OR UPDATE` trigger `public.handle_sync_timestamps()` to all 4 tables.

#### 2. Local Drift Schema Migration (`schemaVersion: 5 -> 6`)
In [tables.dart](../../lib/core/db/tables.dart) and [app_database.dart](../../lib/core/db/app_database.dart):
- **`Users` table (local profile cache):** Drop `username`, `passwordHash`, `salt`; add `email` (`TextColumn`), `needsOnboarding` (`BoolColumn`, default `true`), `themeMode` (`TextColumn`, default `'system'`), `showReading` (`BoolColumn`, default `true`), `showMeaningVi` (`BoolColumn`, default `true`), `updatedAt` (`DateTimeColumn`), `isDirty` (`BoolColumn`, default `false`). On `from < 6`, clear legacy local `Users`, `LessonProgress`, `SrsCards`, `ItemMastery` rows (per clean-cutover decision).
- **`LessonProgress`, `SrsCards`, `ItemMastery`:** Add `isDirty` (`BoolColumn`, default `false`) and `deletedAt` (`DateTimeColumn`, nullable).
- **Soft-delete for Undo:** `StudyRepository.restoreSrsCard(previous: null)` updates `deletedAt = DateTime.now().toUtc()` and `isDirty = true` instead of hard-deleting; all read queries add `deletedAt.isNull()`.
- **Sync cursor:** Store `last_synced_at_<userId>` (ISO-8601 UTC string) in `AppMetadata`.

#### 3. Verified Package & Platform Plan
- Add `supabase_flutter: ^2.18.5` (verified latest stable on pub.dev) to [pubspec.yaml](../../pubspec.yaml).
- Keep `crypto` removed from auth flow once local SHA-256 is retired.
- **Future Web readiness:** All sync and repository logic depends only on `AppDatabase` and `SupabaseClient`. When Web is enabled later, only `AppDatabase.open()` in [app_database.dart](../../lib/core/db/app_database.dart) needs to switch from `NativeDatabase` to `drift_flutter` (WASM/OPFS).

## Integration and data flows

### 1. Login / Fresh Install Full Pull & Offline Study Delta Sync

```mermaid
sequenceDiagram
  autonumber
  actor User
  participant App as Flutter UI / Repos
  participant Drift as Drift SQLite
  participant Sync as SyncService
  participant Supa as Supabase Auth & PostgREST

  Note over User,Supa: Flow A: Fresh Install Login (Full Pull)
  User->>App: Sign in (email, password)
  App->>Supa: auth.signInWithPassword()
  Supa-->>App: Session (JWT + user.id)
  App->>Sync: syncAll(userId)
  Sync->>Supa: SELECT profiles, lesson_progress, srs_cards, item_mastery (cursor = null)
  Supa-->>Sync: All user rows + max(updated_at)
  Sync->>Drift: Transaction upsert rows (isDirty = false) + save cursor
  Sync->>App: Apply theme_mode & DisplaySettings from profile
  App-->>User: Render HomeScreen with restored progress

  Note over User,Supa: Flow B: Offline Study Write & Background Push
  User->>App: Complete vocab / review SRS card / toggle theme
  App->>Drift: Local write (client_updated_at = UTC now, isDirty = true)
  App-->>User: Instant UI update (<= 16 ms)
  App->>Sync: scheduleSync() (debounced 2s)
  alt Network available
    Sync->>Drift: Query rows WHERE isDirty = true
    Sync->>Supa: Upsert batch (onConflict: user_id, lesson_id / item_type, item_id)
    Supa-->>Sync: 200 OK (trigger enforces LWW & sets server updated_at)
    Sync->>Drift: Mark pushed rows isDirty = false
    Sync->>Supa: Delta Pull WHERE updated_at > last_synced_at
    Supa-->>Sync: Remote changes from other devices
    Sync->>Drift: Merge remote rows (skip if local row isDirty with newer client_updated_at) + update cursor
  else Offline / Timeout
    Sync-->>App: Keep isDirty = true; retry on next app resume or connectivity change
  end
```

### 2. Sync Triggers & Lifecycle Rules
- **Triggers:**
  1. Immediately after `signIn` / `signUp`.
  2. On app startup if an active Supabase session exists (non-blocking after local UI renders).
  3. On `AppLifecycleState.resumed`.
  4. Debounced (2 seconds) after any local mutation in `StudyRepository`, `AuthRepository.updateTargetLevel`, `DisplaySettingsController`, or theme toggle.
  5. Manual "Sync now" action in user/settings menu (optional UI hook).
- **Concurrency & Idempotency:** `SyncService` uses a single-flight lock (`_isSyncing` + `_pendingResync` flag) so overlapping triggers coalesce cleanly. Every upsert uses the natural composite unique key (`user_id, lesson_id` or `user_id, item_type, item_id`), making retries 100% idempotent.
- **Logout Flow:** On logout, attempt a best-effort push (3-second timeout) of any `isDirty` rows, then call `supabase.auth.signOut()`, clear `SessionService`, and wipe user-scoped local rows (`Users`, `LessonProgress`, `SrsCards`, `ItemMastery`, and sync cursor) so another account logging in on the same device starts clean.

## Operational and security posture

### Authentication & Authorization (RLS)
- **RLS enabled on all 4 tables.** Every policy is scoped `TO authenticated` and wraps `auth.uid()` in `(select auth.uid())` for per-statement query plan caching (per Supabase Postgres best practices). Note: `profiles` matches `(select auth.uid()) = id`, whereas `lesson_progress`, `srs_cards`, and `item_mastery` match `(select auth.uid()) = user_id`:
  ```sql
  -- Example for profiles (uses id)
  alter table public.profiles enable row level security;

  create policy "Users select own profile"
    on public.profiles for select to authenticated
    using ((select auth.uid()) = id);

  create policy "Users update own profile"
    on public.profiles for update to authenticated
    using ((select auth.uid()) = id)
    with check ((select auth.uid()) = id);

  -- Example for lesson_progress (same pattern for srs_cards, item_mastery using user_id)
  alter table public.lesson_progress enable row level security;

  create policy "Users select own lesson_progress"
    on public.lesson_progress for select to authenticated
    using ((select auth.uid()) = user_id);

  create policy "Users insert own lesson_progress"
    on public.lesson_progress for insert to authenticated
    with check ((select auth.uid()) = user_id);

  create policy "Users update own lesson_progress"
    on public.lesson_progress for update to authenticated
    using ((select auth.uid()) = user_id)
    with check ((select auth.uid()) = user_id);

  create policy "Users delete own lesson_progress"
    on public.lesson_progress for delete to authenticated
    using ((select auth.uid()) = user_id);
  ```
- **Session Persistence:** `supabase_flutter` persists and refreshes JWTs securely using platform storage; `SessionService` no longer stores a raw `current_user_id` as the auth authority.
- **Configuration & Secrets:** Inject `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` via `--dart-define` (or `--dart-define-from-file=.env.json`, gitignored). Never commit keys or ship `service_role`.

### Failure Isolation & Observability
- **Network outage / Supabase downtime:** Local Drift reads/writes continue unaffected (INV-1). Failed sync cycles log structured errors and retain `isDirty = true` with exponential backoff (capped at 60 s) until next resume/write.
- **Expired refresh token (`AuthException` 401):** `SyncService` pauses sync and surfaces a non-destructive banner prompting re-login without deleting local `isDirty` rows.
- **Verification & OKR Telemetry Hooks:**
  - Run Supabase `get_advisors` (security + performance lints) after applying migrations to verify RLS coverage and index usage.
  - Record sync batch duration (ms), pushed/pulled row counts, and error codes in `SyncService` debug/telemetry logs to verify **OKR-2** (`<= 2 s` delta sync).

## Rollout and risks

### Phased Rollout
1. **Phase 1 — Supabase Backend (`ap-southeast-1`):** Provision new Supabase project in **Singapore (`ap-southeast-1`)** (and retire/delete the unused `eu-west-1` `English-Learning` instance), apply Postgres migration (4 tables, triggers, indexes, RLS policies), configure Auth settings (disable email confirmation, verify Auth rate limits), and verify with Supabase security advisors.
2. **Phase 2 — Flutter Auth & Local Schema v6:** Add `supabase_flutter`, migrate Drift v5 → v6, refactor `AuthRepository` and `AuthScreen` to Email + Password, bind `DisplaySettingsController` & `theme_mode` to profile cache.
3. **Phase 3 — Sync Engine & Multi-Device QA:** Implement `SyncService` (push + delta pull + soft-delete undo), wire lifecycle hooks in [main.dart](../../lib/main.dart), and test: (a) fresh reinstall restore, (b) two devices editing different lessons offline then reconnecting, (c) SRS undo sync.
4. **Phase 4 — Pre-Public-Launch Hardening:** Re-enable Confirm Email + CAPTCHA (Cloudflare Turnstile) and evaluate Supabase Pro upgrade (daily backups, no 7-day auto-pause) before public store release.

### Top Technical Risks & Mitigations
| ID | Risk | Impact | Mitigation |
| --- | --- | --- | --- |
| **R-1** | **Email confirmation disabled at public launch** allows bot signups or typos locking out real email owners | High | Keep Supabase Auth signup rate limits enabled now; re-enable Confirm Email + Turnstile CAPTCHA before wide public marketing. |
| **R-2** | **Device clock skew** causes an older edit from a fast clock to beat a newer edit in LWW | Low | Only affects same-item concurrent edits across two offline devices; `updated_at` pull cursor uses server `now()` so rows are never missed. |
| **R-3** | **Logout with unsynced offline rows** could drop local edits if wiped immediately | Medium | Attempt 3 s push before logout; if still offline with dirty rows, warn the user before wiping local data. |
| **R-4** | **Free Tier 7-day inactivity pause** during pre-launch quiet periods | Low | Upgrade to Supabase Pro (\$25/month) before public store launch for always-on availability and daily backups. |

### Rollback Strategy
- Since legacy local accounts are not migrated and the `ap-southeast-1` project starts clean, rollback during development/beta is reverting the client release or dropping the 4 `public.*` tables via a down migration.

### Sign-Off
| Approver | Area | Status |
| --- | --- | --- |
| Project Owner (User) | Architecture, Schema, Sync Contract & Rollout | Approved |

## Cost and effort

### Implementation Effort (solo developer with AI-assisted coding)
- **Supabase SQL migration + RLS + Auth config:** ~0.5 day
- **Drift v6 schema + `AuthRepository` / `AuthScreen` (Email + Password):** ~1 day
- **`SyncService` (push/pull/LWW/soft-delete) + `DisplaySettings`/Theme sync wiring:** ~1–1.5 days
- **Unit/integration tests & two-device QA:** ~1 day
- **Total:** ~3.5–4 days.

### Infrastructure Cost
- **Supabase Free Tier (`ap-southeast-1`):** \$0/month up to 500 MB database, 50,000 MAU, 5 GB egress. Each active learner's 4 synced tables occupy ~50–150 KB, so Free Tier comfortably supports several thousand active users.
- **Scale trigger:** Upgrade to Supabase Pro (\$25/month) once approaching 500 MB DB, pausing risk (Free Tier pauses after 7 days of zero traffic), or needing daily automated backups for public launch.

## Open questions

1. **Logout khi đang offline có dữ liệu chưa sync:** Xác nhận UX cảnh báo trước khi xóa dữ liệu local nếu push thất bại khi đăng xuất. (Owner: Project Owner, Needed by: Phase 3)
2. **Thời điểm bật lại Email Confirmation & Supabase Pro:** Chốt mốc thời gian bật lại Confirm Email + Turnstile CAPTCHA và nâng cấp Pro tier trước khi mở đăng ký rộng rãi công khai. (Owner: Project Owner, Needed by: Phase 4)
