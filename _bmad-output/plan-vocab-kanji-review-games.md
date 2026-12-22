---
title: 'Vocab & Kanji Review Games with Daily Streak'
type: feature
ticket: ''
created: '2026-12-21'
status: built
baseline_revision: 'eae05575c3307d2787b49a4d5298fe62e6245272'
route: full
route_source: auto
risk: medium
review: 'quick'
review_source: 'pinned'
lenses_ran: [quick]
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The app only offers static flashcard/detail sheets (`VocabFlashcardSheet`, `KanjiFlashcardSheet`, `KanjiWritingSheet`) and has no daily habit loop (streak, XP, daily quest), causing review sessions to feel repetitive and reducing daily return motivation.

**Approach:** Add a cross-language (`ja` and `en`) review game hub with **2 MVP mini-games** (**Match Pairs** and **Speed Blitz**) plus a **Daily Quest & Streak/XP loop**, reusing `VocabItems`, `KanjiItems` (for `ja`), and `SrsCards` (read-only). Persist `user_game_stats` (XP, current/longest streak, last played & daily quest dates) in Drift (`schemaVersion = 7`) and sync via `SyncService` + Supabase. Success signal: a user on either a Japanese (`N5`/`N4`) or English (`B1`/`B2`) course can complete a Daily Quest or free-play round in Match Pairs or Speed Blitz, earn XP, and see their streak update and sync.

## Boundaries & Constraints

**Always:**
- Support both Japanese (`language == 'ja'`) and English (`language == 'en'`) courses using `Lessons.language` and active `targetLevel`, hiding Kanji-only options when `language == 'en'`.
- Keep `SrsCards` read-only from games: prioritize due `SrsCards` when building Daily Quest decks, but never mutate `SrsCards` intervals/ease from game answers.
- Persist `UserGameStats` in Drift (`schemaVersion = 7`) and sync via `SyncGateway` / `SyncService` + Supabase migration (`public.user_game_stats` with RLS + LWW trigger).
- Reuse `StudySheetHeader`, `showStudyExitDialog`, `StudyCompletionCard`, `JapaneseAudioButton` (`'en-US'` or `'ja-JP'`), `AppPalette`/`AppTheme`, and 48dp minimum touch targets.
- Fallback to other items in the same `level` (then same `language`) when a lesson has fewer items than a round requires (e.g. < 4 choices or < 6 pairs).

**Never:**
- Do not include Word/Reading Builder in this MVP.
- Do not alter existing `lesson_progress`, `srs_cards`, or `item_mastery` sync semantics, `lib/main.dart` auth/onboarding wiring, or `LessonDetailScreen` 4-tab structure.

## I/O & Edge-Case Matrix

| ID | Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----|----------|--------------|---------------------------|----------------|
| REQ-01 | Daily Quest streak increment | `dailyQuestDate != today`, `lastPlayedDate == yesterday` | `currentStreak += 1`, `longestStreak = max(...)`, `xp += earned`, `isDirty = true` | If `dailyQuestDate == today`, award XP only without incrementing streak |
| REQ-02 | Streak reset on missed day | `lastPlayedDate` is >= 2 local days before today | `currentStreak = 1`, `dailyQuestDate = today`, `xp += earned` | Uses local calendar date string `yyyy-MM-dd` |
| REQ-03 | Language filtering (`ja` vs `en`) | Active course is `en` (`B1`/`B2`) | Only `en` `VocabItems` appear; Kanji mode is hidden | If active `level` has 0 items, show empty-state with return action |
| REQ-04 | Small lesson distractor fallback | Lesson has 2 vocab items; Speed Blitz needs 4 options | Fills remaining distractors from same `level` (then same `language`) | If total distinct meanings in `language` < 4, cap choices to available items |
| REQ-05 | Exit mid-game | User taps close during active round | Calls `showStudyExitDialog`; exits only on confirm | Does not award XP or Daily Quest completion on early exit |
| REQ-06 | Offline sync LWW merge | Local `user_game_stats` is dirty; server row also exists | `SyncService` pushes dirty row and merges deltas by `updatedAt` LWW | Update `SyncGateway` test fakes so existing sync tests pass |

</frozen-after-approval>

## Code Map

- `lib/core/db/tables.dart` -- Add `UserGameStats` table (`id`, `userId` unique, `xp`, `currentStreak`, `longestStreak`, `lastPlayedDate`, `dailyQuestDate`, `updatedAt`, `isDirty`, `deletedAt`).
- `lib/core/db/app_database.dart` & `app_database.g.dart` -- Bump `schemaVersion` from `6` to `7`, add `UserGameStats` to `@DriftDatabase(tables: [...])`, add `from < 7` migration, regenerate `.g.dart` via `dart run build_runner build`.
- `supabase/migrations/20261221000001_add_user_game_stats.sql` -- Mirror `20261219000001_init_user_sync_schema.sql` pattern for `public.user_game_stats` (RLS + `handle_sync_timestamps` trigger + index).
- `lib/core/sync/sync_service.dart` -- Extend `SyncGateway`, `SupabaseSyncGateway`, `hasDirtyRows`, and `_syncOnce` push/pull/merge for `user_game_stats`.
- `lib/repositories/game_repository.dart` -- New repository: Daily Quest & lesson/level deck builder (prioritizing due `SrsCards`, distractor fallback), plus `getStats(userId)` and `recordGameResult(...)` (triggers `onDataMutated`).
- `lib/features/games/game_hub_sheet.dart` -- Launcher sheet/screen for Daily Quest, Match Pairs, and Speed Blitz (Vocab `ja`/`en`, Kanji `ja`).
- `lib/features/games/match_pairs_screen.dart` -- Match Pairs 4×2 / 5×2 grid game with combo, timer, `StudySheetHeader`, `showStudyExitDialog`, `StudyCompletionCard`.
- `lib/features/games/speed_blitz_screen.dart` -- Speed Blitz 60s 4-choice timed quiz with combo multiplier, audio button, `StudySheetHeader`, `StudyCompletionCard`.
- `lib/features/curriculum/home_screen.dart` -- Add Daily Streak / XP & Game Hub card; wire `GameRepository` + `SyncService` refresh.
- `lib/features/curriculum/lesson_detail_screen.dart` -- Add "Chơi game ôn tập" quick-launch button in Vocab/Kanji tabs.
- `test/sync_service_test.dart`, `test/story_03_sync_safety_test.dart`, `test/study_repository_sync_test.dart` -- Update `SyncGateway` test fakes if they implement `SyncGateway` directly.

## Tasks & Acceptance

**Execution:**
- [x] `lib/core/db/tables.dart`, `lib/core/db/app_database.dart`, `supabase/migrations/20261221000001_add_user_game_stats.sql` -- Add `UserGameStats` Drift table (v7 migration + `build_runner`) and Supabase SQL migration -- Enables synced streak & XP persistence.
- [x] `lib/core/sync/sync_service.dart` (and sync test fakes) -- Add `user_game_stats` push/pull/merge to `SyncGateway`, `SupabaseSyncGateway`, and `SyncService` -- Keeps streak/XP synced across devices.
- [x] `lib/repositories/game_repository.dart` -- Implement deck generation (due `SrsCards` priority, `ja`/`en` filtering, distractor fallback) and streak/XP update logic -- Separates game logic from UI.
- [x] `lib/features/games/match_pairs_screen.dart` & `lib/features/games/speed_blitz_screen.dart` -- Implement Match Pairs and Speed Blitz full-screen game UIs reusing shared study widgets -- Delivers the 2 core review games.
- [x] `lib/features/games/game_hub_sheet.dart`, `lib/features/curriculum/home_screen.dart`, `lib/features/curriculum/lesson_detail_screen.dart`, `lib/main.dart` -- Wire `GameRepository` into app/home/lesson screens and add Daily Streak/Quest card + Game Hub -- Surfaces daily retention loop and lesson entry points.
- [x] `test/game_repository_test.dart` & `test/game_screens_test.dart` -- Unit tests for REQ-01..REQ-06 and widget tests for Match Pairs, Speed Blitz, and `ja`/`en` filtering -- Verifies all edge cases and UI flows.

**Acceptance Criteria:**
- REQ-01: WHEN a user completes a Daily Quest round, the system shall increment `currentStreak` (at most once per local calendar day), add earned XP, mark `isDirty = true`, and schedule sync.
- REQ-03: WHEN the active course language is `'en'`, the system shall exclude Kanji game modes and serve only English vocabulary items.
- REQ-04: WHEN a lesson has fewer distinct items than needed for a round, the system shall draw distractors/pairs from the same `level` (then `language`) without duplicates.

## Implementation Notes

- Applied 4 quick-review patches: synchronous `_finishing` guard in `MatchPairsScreen` and `SpeedBlitzScreen`, unconditional `_loadData()` on `GameHubSheet` dismissal in `HomeScreen`, empty-state return when active `level` has 0 items in `GameRepository._loadOrderedPool`, and unique-meaning enforcement in `GameRepository.buildDeck`.

## Plan Change Log

## Review Triage Log

Pass 1 (`quick`): 0 high, 3 medium, 1 low, 0 false, 0 maybe-false.

| Finding | Verdict | Route | Evidence |
|---|---|---|---|
| `_finishRound` sets `_completed = true` only after async `recordGameResult` (`speed_blitz_screen.dart`, `match_pairs_screen.dart`) | `medium` | `patch` | Verified: concurrent timer/tap during `await` can re-enter `_finishRound` and double-award XP or show exit dialog while saving. |
| `HomeScreen._openGameHub` only reloads when `showModalBottomSheet` returns `true` (`home_screen.dart`, `game_hub_sheet.dart`) | `medium` | `patch` | Verified: dismissing `GameHubSheet` via scrim/swipe/back returns `null`, leaving `HomeScreen` streak/XP stale. |
| `_loadOrderedPool` falls back to `tier2` even when active `level` has 0 items (`game_repository.dart`) | `medium` | `patch` | Verified: violates REQ-03 ("If active `level` has 0 items, show empty-state with return action"). |
| `buildDeck` second pass allows duplicate `meaning` values that break `leftId == rightId` in `MatchPairsScreen` (`game_repository.dart`) | `low` | `patch` | Verified: if distinct meanings < `limit`, two right-column tiles show identical text and tapping the other scores a mistake. |

## Design Notes

- **Match Pairs:** 4–5 pairs per round (8–10 tiles), tap-to-match `word`/`character` with `meaning`. Wrong match flashes briefly and resets combo; completing all pairs awards base XP + time/combo bonus.
- **Speed Blitz:** 60-second countdown, 1 prompt (`word`/`character`) + 4 `meaning` options, streak combo multiplier (`1x`..`3x`). Tapping an option gives immediate color feedback and advances automatically.
- **Sync:** `UserGameStats` uses `userId` as unique key (1 row per user) so `upsertUserGameStats` uses `onConflict: 'user_id'`.

## Verification

**Commands:**
- `dart run build_runner build --delete-conflicting-outputs` -- expected: regenerates `app_database.g.dart` cleanly.
- `flutter test test/game_repository_test.dart test/game_screens_test.dart test/sync_service_test.dart` -- expected: all tests pass.
- `flutter analyze` -- expected: zero errors or warnings in modified/added files.
