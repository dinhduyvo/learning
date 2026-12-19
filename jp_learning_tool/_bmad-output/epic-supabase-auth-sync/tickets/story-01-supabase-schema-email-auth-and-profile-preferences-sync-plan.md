---
title: 'Supabase schema, email auth, and profile preferences sync'
type: feature
ticket: '1'
created: '2026-12-19'
status: built
baseline_revision: '9114998f313bd3a18c0de55055bc3854434ba8c3'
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
  - lib/repositories/auth_repository.dart
  - lib/features/auth/auth_screen.dart
  - lib/core/settings/display_settings.dart
  - lib/main.dart
  - pubspec.yaml
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Traces:** REQ-01, REQ-02, REQ-02a, REQ-03, REQ-04, INV-1, INV-2, INV-3, OKR-3

**Problem:** `jp_learning_tool` uses local-only SHA-256 authentication and device-local SQLite/`SharedPreferences`, so reinstalling or switching devices wipes user accounts, target level, and display preferences.

**Approach:** Provision the 4 user-owned tables, triggers, indexes, and RLS policies on Supabase `English-Learning` (`ljvleavmgfiaafhcmrvf`, `ap-southeast-1`), upgrade Drift from schema v5 to v6 with a clean local cutover, and switch `AuthRepository`, `AuthScreen`, `DisplaySettingsController`, and theme persistence to Supabase Email + Password auth with synced `profiles` preferences.

## Boundaries & Constraints

**Always:**
- **INV-1 (Local-first UI):** Flutter screens and repositories read and write Drift SQLite/`SharedPreferences` directly; network failure never blocks or crashes local state updates.
- **INV-2 (Strict tenant isolation):** All 4 Postgres tables enable RLS scoped `TO authenticated` using `(select auth.uid()) = id` (`profiles`) or `(select auth.uid()) = user_id` (`lesson_progress`, `srs_cards`, `item_mastery`), with `UPDATE` policies including both `USING` and `WITH CHECK`.
- **INV-3 (No client-side secrets):** Load only `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` via `--dart-define`; never embed `service_role` in client code.
- Keep the 7 curriculum tables, `SeedLoader` JSON seeding, `DisplaySettingsScope` widget API, and `AuthScreen` visual layout/theme intact.

**Never:**
- Do not implement `lesson_progress`, `srs_cards`, or `item_mastery` cloud delta sync (`SyncService`) — deferred to Story 02 (`2`).
- Do not implement pre-logout 3-second dirty check dialog or 401 expired-session recovery banner — deferred to Story 03 (`3`).
- Do not migrate legacy local SHA-256 accounts; do not sync the 7 curriculum tables or Kaiwa audio files; do not require email confirmation on signup.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|---|---|---|---|---|
| REQ-01 | Supabase schema & advisors | Apply migration to `ljvleavmgfiaafhcmrvf` | 4 tables, composite indexes, `private.handle_new_user()`, `public.handle_sync_timestamps()`, and RLS active; `get_advisors` returns 0 RLS/index errors | Fix any advisor lint before finishing |
| REQ-02 | Valid email signup | Email, password (`>= 6` chars), display name on `AuthScreen` | User created in `auth.users`, `profiles` row auto-inserted, local `Users` cached, app enters onboarding | No error expected |
| REQ-02a | Auth rejection / offline | Invalid password, duplicate email, or network timeout | Inline Vietnamese error banner shown; app stays on `AuthScreen` | Map `AuthException` / network error to Vietnamese message |
| REQ-03 | Drift v5 to v6 upgrade | Existing v5 SQLite DB with legacy `users` and progress rows | Legacy `Users`, `LessonProgress`, `SrsCards`, `ItemMastery` rows cleared; new `Users` profile/sync columns and `isDirty`/`deletedAt` columns exist | Foreign keys respected during table rebuild |
| REQ-04 / OKR-3 | Profile & prefs sync | Update `target_level`, `theme_mode`, `show_reading`, `show_meaning_vi`, then clear local storage & log in | Local stores updated immediately; `profiles` synced to Supabase; fresh login restores all profile & display settings | Keep `Users.isDirty = true` locally on network failure |

</frozen-after-approval>

## Code Map

- `pubspec.yaml` -- Add `supabase_flutter: ^2.18.5` (and `mocktail` dev dependency if needed for unit tests); remove `crypto` from auth flow.
- `lib/core/db/tables.dart` -- Update `Users` (drop `username`/`passwordHash`/`salt`, add `email`, `needsOnboarding`, `themeMode`, `showReading`, `showMeaningVi`, `updatedAt`, `isDirty`); add `isDirty` and `deletedAt` to `LessonProgress`, `SrsCards`, `ItemMastery`. Leave 7 curriculum tables untouched.
- `lib/core/db/app_database.dart` + `app_database.g.dart` -- Bump `schemaVersion => 6`, implement `from < 6` clean-cutover migration (recreate/clear user tables with `PRAGMA foreign_keys`), regenerate Drift code via `build_runner`.
- `lib/core/session/session_service.dart` -- Retain onboarding/local cache helpers or align with Supabase user ID as non-authoritative local cache.
- `lib/repositories/auth_repository.dart` -- Replace SHA-256 auth with Supabase Email + Password (`signUp`, `signInWithPassword`, `signOut`), cache/sync `profiles` row in Drift `Users`, and expose `syncProfilePreferences(...)` / `updateTargetLevel(...)` / `completeCourseOnboarding(...)`.
- `lib/features/auth/auth_screen.dart` -- Replace `'Tên đăng nhập'` with email input (`TextInputType.emailAddress`, email validation), map Supabase auth/network errors to inline Vietnamese messages, keep existing card/ambient/theme-toggle UI.
- `lib/core/settings/display_settings.dart` -- Add `applyRemoteSettings(showReading, showMeaningVi)` and optional profile-sync callback so toggles persist to `SharedPreferences` and sync `profiles`.
- `lib/main.dart` -- Initialize `Supabase.initialize` from `String.fromEnvironment('SUPABASE_URL')` and `SUPABASE_PUBLISHABLE_KEY` (when configured), restore `profiles` preferences (`themeMode`, `DisplaySettingsController`) on login/startup, and wire theme/display changes to profile sync.
- `test/widget_test.dart`, `test/english_course_test.dart`, `test/course_onboarding_test.dart`, and other tests calling `authRepo.register(...)` -- Update to `email:` signature / test auth helper; add v5->v6 migration, `AuthScreen` error, and profile sync tests.

## Tasks & Acceptance

**Execution:**
- [x] Supabase MCP (`ljvleavmgfiaafhcmrvf`) -- Apply Postgres migration for `profiles`, `lesson_progress`, `srs_cards`, `item_mastery`, composite indexes, `private.handle_new_user()`, `public.handle_sync_timestamps()`, and RLS policies; verify `get_advisors` returns 0 errors -- REQ-01, INV-2.
- [x] `pubspec.yaml` -- Add `supabase_flutter: ^2.18.5` (and `mocktail` in `dev_dependencies`) and run `flutter pub get` -- REQ-02.
- [x] `lib/core/db/tables.dart`, `lib/core/db/app_database.dart`, `lib/core/db/app_database.g.dart` -- Update `Users`, `LessonProgress`, `SrsCards`, `ItemMastery` for schema v6, implement `from < 6` clean-cutover migration, and run `dart run build_runner build --delete-conflicting-outputs` -- REQ-03.
- [x] `lib/repositories/auth_repository.dart`, `lib/core/session/session_service.dart` -- Refactor `AuthRepository` to Supabase Email + Password + `profiles` fetch/upsert into Drift `Users`, with Vietnamese `AuthException` mapping and `isDirty` fallback -- REQ-02, REQ-02a, REQ-04, INV-1.
- [x] `lib/features/auth/auth_screen.dart` -- Switch username field to email (`keyboardType: TextInputType.emailAddress`, `@` validation, min 6-char password) and display inline Vietnamese errors -- REQ-02, REQ-02a.
- [x] `lib/core/settings/display_settings.dart`, `lib/main.dart` -- Wire `Supabase.initialize` (`--dart-define`), restore `themeMode` and `DisplaySettingsController` from `profiles` on login, and push profile/display updates -- REQ-04, INV-1, INV-3, OKR-3.
- [x] `test/` -- Update existing `authRepo.register` callers for email-based `User`, add Drift `v5 -> v6` migration test, `AuthScreen` invalid-login/duplicate-email widget tests, and `profiles` preference sync/restore unit tests -- REQ-02a, REQ-03, REQ-04.

**Acceptance Criteria:**
- REQ-01: WHEN `get_advisors` runs on `ljvleavmgfiaafhcmrvf`, it shall report zero RLS or missing-index security/performance errors across all 4 tables.
- REQ-02: WHEN a user submits a valid email and password on `AuthScreen`, `AuthRepository` shall authenticate via Supabase Auth without requiring email confirmation and cache the `profiles` row in Drift `Users`.
- REQ-04: WHEN a user updates `target_level`, `theme_mode`, `show_reading`, or `show_meaning_vi`, the app shall persist locally immediately and upsert `profiles` in Supabase so a subsequent login on a clean store restores those exact settings.

## Implementation Notes

## Plan Change Log

## Review Triage Log

### Pass 1 (`quick`)
- Verdict counts: `high`: 0, `medium`: 2, `low`: 2, `false`: 0, `maybe-false`: 0
1. `lib/repositories/auth_repository.dart` (`login` & `_cacheProfileInDrift`): **medium** → **patch**. Verified that `_cacheProfileInDrift` falls back to `'system'`/`true`/`true` and forces `isDirty = false` even when `profile == null` or `existingLocal.isDirty == true`.
2. `lib/main.dart` (`main` startup theme): **low** → **patch**. Verified that `if (currentUser.themeMode != 'system')` leaves stale `SharedPreferences` theme when profile `themeMode` is `'system'`.
3. `lib/features/auth/auth_screen.dart` (`_submit` catch `AuthException`): **low** → **rejected**. Verified missing `if (mounted)` guard, but `AuthScreen` is root `MaterialApp.home` and unmounting mid-request is unlikely in normal use, and the fix adds a guard.
4. `lib/repositories/auth_repository.dart` (`syncProfilePreferences` clearing `isDirty`): **medium** → **patch**. Verified that `isDirty: false` is written without matching `updatedAt.equals(now)`, so an earlier overlapping call can clear `isDirty` for a newer failed write.

## Design Notes

- **Testable `AuthRepository` seam:** Inject an optional `SupabaseClient?` (or lightweight auth/profile gateway interface) into `AuthRepository` so production uses `Supabase.instance.client` while unit/widget tests can inject a fake without network calls.
- **v5 -> v6 Drift migration:** Because `LessonProgress`, `SrsCards`, and `ItemMastery` reference `Users.id` with `PRAGMA foreign_keys = ON`, clear child tables before `Users` (or drop and recreate the 4 user tables via `m.deleteTable` + `m.createTable`) inside `from < 6` so legacy rows are cleanly wiped and new columns/constraints apply cleanly.
- **`--dart-define` safety:** Read `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` via `const String.fromEnvironment(...)` in `lib/main.dart`. Only call `Supabase.initialize` when both are non-empty so headless widget tests that pump `JpLearningApp` without `--dart-define` do not crash.

## Verification

**Commands:**
- `flutter analyze` -- expected: zero errors or warnings introduced.
- `flutter test` -- expected: all unit and widget tests pass, including v5->v6 migration, `AuthScreen` error feedback, and profile preference sync tests.

**Manual checks (if no CLI):**
- Inspect `get_advisors` output on `ljvleavmgfiaafhcmrvf` (security + performance) for zero RLS/index issues.
- Run app with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`, register with email + password, complete onboarding, toggle dark mode and reading visibility, clear app storage, log in again, and confirm settings restore.
