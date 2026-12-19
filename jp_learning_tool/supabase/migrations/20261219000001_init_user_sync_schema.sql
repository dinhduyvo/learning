-- Private schema for security definer triggers
create schema if not exists private;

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

-- Sync timestamp triggers on all 4 tables
create trigger profiles_sync_timestamps
  before insert or update on public.profiles
  for each row execute function public.handle_sync_timestamps();

create trigger lesson_progress_sync_timestamps
  before insert or update on public.lesson_progress
  for each row execute function public.handle_sync_timestamps();

create trigger srs_cards_sync_timestamps
  before insert or update on public.srs_cards
  for each row execute function public.handle_sync_timestamps();

create trigger item_mastery_sync_timestamps
  before insert or update on public.item_mastery
  for each row execute function public.handle_sync_timestamps();

-- Auto-create profile when a new auth.users row is inserted
create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(
      nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''),
      split_part(coalesce(new.email, ''), '@', 1)
    )
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke all on function private.handle_new_user() from public, anon, authenticated;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();

-- Enable RLS on all 4 tables
alter table public.profiles enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.srs_cards enable row level security;
alter table public.item_mastery enable row level security;

-- RLS policies: profiles (uses id)
create policy "Users select own profile"
  on public.profiles for select to authenticated
  using ((select auth.uid()) = id);

create policy "Users insert own profile"
  on public.profiles for insert to authenticated
  with check ((select auth.uid()) = id);

create policy "Users update own profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- RLS policies: lesson_progress (uses user_id)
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

-- RLS policies: srs_cards (uses user_id)
create policy "Users select own srs_cards"
  on public.srs_cards for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users insert own srs_cards"
  on public.srs_cards for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users update own srs_cards"
  on public.srs_cards for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users delete own srs_cards"
  on public.srs_cards for delete to authenticated
  using ((select auth.uid()) = user_id);

-- RLS policies: item_mastery (uses user_id)
create policy "Users select own item_mastery"
  on public.item_mastery for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users insert own item_mastery"
  on public.item_mastery for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users update own item_mastery"
  on public.item_mastery for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users delete own item_mastery"
  on public.item_mastery for delete to authenticated
  using ((select auth.uid()) = user_id);
