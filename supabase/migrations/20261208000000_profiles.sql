-- ShuttleSense: player profiles (plan §8 `users`, adapted to Supabase Auth).
-- Supabase keeps credentials in auth.users; app data lives in public.profiles,
-- one row per auth user, created automatically on sign-up.

create table public.profiles (
  id            uuid primary key references auth.users (id) on delete cascade,
  display_name  text not null default '',
  handedness    text not null default 'right'
                check (handedness in ('left', 'right')),
  height_cm     numeric(5, 1)
                check (height_cm is null or height_cm between 100 and 250),
  skill_level   text not null default 'beginner'
                check (skill_level in ('beginner', 'club', 'coach')),
  speed_unit    text not null default 'kmh'
                check (speed_unit in ('kmh', 'mph')),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

comment on table public.profiles is
  'One row per auth user. skill_level picks the tab bar (plan §2.1).';

-- Row-level security: a user can only see and edit their own profile.
alter table public.profiles enable row level security;

create policy "profiles: read own"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

create policy "profiles: update own"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- No insert/delete policies: rows are created by the trigger below and
-- removed by the cascade when the auth user is deleted.

-- Keep updated_at current.
create function public.touch_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

create trigger profiles_touch_updated_at
  before update on public.profiles
  for each row execute function public.touch_updated_at();

-- Create the profile when a user signs up. The app passes the Player Setup
-- answers as user metadata; anything invalid falls back to a safe default
-- so a bad value can never block sign-up.
create function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  height numeric;
begin
  begin
    height := nullif(meta ->> 'height_cm', '')::numeric;
    if height is not null and (height < 100 or height > 250) then
      height := null;
    end if;
  exception when others then
    height := null;
  end;

  insert into public.profiles (id, display_name, handedness, height_cm, skill_level)
  values (
    new.id,
    left(coalesce(meta ->> 'display_name', ''), 80),
    case when meta ->> 'handedness' in ('left', 'right')
         then meta ->> 'handedness' else 'right' end,
    height,
    case when meta ->> 'skill_level' in ('beginner', 'club', 'coach')
         then meta ->> 'skill_level' else 'beginner' end
  );
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
