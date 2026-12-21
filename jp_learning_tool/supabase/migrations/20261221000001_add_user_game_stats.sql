-- Per-user game stats (XP, daily streak, daily quest tracking)
create table public.user_game_stats (
  id uuid primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  xp integer not null default 0,
  current_streak integer not null default 0,
  longest_streak integer not null default 0,
  last_played_date text,
  daily_quest_date text,
  client_updated_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  deleted_at timestamptz,
  unique (user_id)
);

-- Composite index covering both RLS (user_id) and delta pull (updated_at)
create index user_game_stats_user_updated_idx on public.user_game_stats (user_id, updated_at);

-- Sync timestamp trigger (LWW + server-cursor)
create trigger user_game_stats_sync_timestamps
  before insert or update on public.user_game_stats
  for each row execute function public.handle_sync_timestamps();

-- Enable RLS
alter table public.user_game_stats enable row level security;

-- RLS policies: user_game_stats (uses user_id)
create policy "Users select own user_game_stats"
  on public.user_game_stats for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users insert own user_game_stats"
  on public.user_game_stats for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users update own user_game_stats"
  on public.user_game_stats for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users delete own user_game_stats"
  on public.user_game_stats for delete to authenticated
  using ((select auth.uid()) = user_id);
