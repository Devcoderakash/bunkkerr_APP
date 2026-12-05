-- ============================================================================
-- Bunkkerrs FINAL ALL-IN-ONE SUPABASE SETUP + SECURITY HARDENING
-- ============================================================================
-- Run this ENTIRE file once in a NEW Supabase SQL Editor tab.
-- Includes in strict dependency order:
--   PART 1: Core Schema + Column Repair (schema.sql)
--   PART 2: Ask a Senior + Column Repair (senior_feature.sql)
--   PART 3: Phase 1 Verification, Handles, Search & Follow Graph
--           (supports normal personal emails like Gmail as well as college domains)
--   PART 4: Stage 1 Security Review Fixes (security_fixes.sql)
--
-- Safe & idempotent (zero DROP TABLE / TRUNCATE / DELETE without WHERE).
-- AFTER running this file, only run admin_setup.sql (with your email).
-- ============================================================================

-- >>>>>>>>>>>>>>>> PART 1: CORE SCHEMA >>>>>>>>>>>>>>>>
-- Bunkkerrs Supabase Postgres Schema, RLS Policies, RPCs, Realtime & Seed Data
-- Safe & idempotent: repeatable without deleting existing production data.
-- Run this entire script in your Supabase project's SQL Editor.

create extension if not exists pgcrypto;

-- 1. Student profiles
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  email text not null,
  college text not null,
  year text not null default '1st',
  gender text,
  is_verified boolean not null default false,
  bio text not null default '',
  emoji_avatar text not null default '😎',
  interests text[] not null default '{}',
  streak_days int not null default 0,
  bonus_streak_days int not null default 0,
  last_quest_date date,
  last_plan_date date,
  avatar_url text,
  created_at timestamptz not null default now()
);

alter table public.profiles
  add column if not exists last_plan_date date;

-- 2. Daily plans ("Today's vibe")
create table if not exists public.daily_plans (
  user_id uuid not null references public.profiles(id) on delete cascade,
  plan_date date not null default current_date,
  plan_type text not null check (plan_type in ('bunk', 'study', 'canteen', 'chill', 'library')),
  note text,
  created_at timestamptz not null default now(),
  primary key (user_id, plan_date)
);

-- 3. Buddy requests (pending / accepted / rejected)
create table if not exists public.buddy_requests (
  sender_id uuid not null references public.profiles(id) on delete cascade,
  receiver_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'accepted', 'rejected')),
  created_at timestamptz not null default now(),
  primary key (sender_id, receiver_id),
  check (sender_id <> receiver_id)
);

alter table public.buddy_requests
  add column if not exists status text not null default 'pending';

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'buddy_requests_status_check'
      and conrelid = 'public.buddy_requests'::regclass
  ) then
    alter table public.buddy_requests
      add constraint buddy_requests_status_check
      check (status in ('pending', 'accepted', 'rejected'));
  end if;
end $$;

-- 4. Blocked users
create table if not exists public.blocked_users (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

-- 5. Campus events
create table if not exists public.events (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text not null,
  category text not null check (category in ('hackathon', 'fest', 'workshop', 'club', 'sports', 'other')),
  organizer text not null,
  venue text not null,
  date_time timestamptz not null,
  is_online boolean not null default false,
  is_free boolean not null default true,
  price int not null default 0,
  registered_count int not null default 0,
  is_girls_only boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.event_registrations (
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (event_id, user_id)
);

create table if not exists public.saved_events (
  event_id uuid not null references public.events(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (event_id, user_id)
);

-- 6. Chats & Messages
create table if not exists public.conversations (
  id uuid primary key default gen_random_uuid(),
  user_a uuid not null references public.profiles(id) on delete cascade,
  user_b uuid not null references public.profiles(id) on delete cascade,
  last_message text not null default '',
  last_message_at timestamptz not null default now(),
  check (user_a < user_b),
  unique (user_a, user_b)
);

create table if not exists public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  text text not null,
  sent_at timestamptz not null default now(),
  is_read boolean not null default false
);

-- 7. Open jams
create table if not exists public.open_jams (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  time_label text not null,
  spots_left int not null default 4,
  participant_avatars text[] not null default '{}',
  created_at timestamptz not null default now()
);

create table if not exists public.jam_participants (
  jam_id uuid not null references public.open_jams(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (jam_id, user_id)
);

-- ============================================================================
-- SCHEMA COLUMN REPAIR (safe/idempotent for pre-existing live tables)
-- ============================================================================
alter table public.profiles
  add column if not exists name text not null default '',
  add column if not exists email text not null default '',
  add column if not exists college text not null default '',
  add column if not exists year text not null default '1st',
  add column if not exists gender text,
  add column if not exists is_verified boolean not null default false,
  add column if not exists bio text not null default '',
  add column if not exists emoji_avatar text not null default '😎',
  add column if not exists interests text[] not null default '{}',
  add column if not exists streak_days int not null default 0,
  add column if not exists bonus_streak_days int not null default 0,
  add column if not exists last_quest_date date,
  add column if not exists last_plan_date date,
  add column if not exists avatar_url text,
  add column if not exists created_at timestamptz not null default now();

alter table public.daily_plans
  add column if not exists plan_date date not null default current_date,
  add column if not exists plan_type text not null default 'chill',
  add column if not exists note text,
  add column if not exists created_at timestamptz not null default now();

alter table public.buddy_requests
  add column if not exists status text not null default 'pending',
  add column if not exists created_at timestamptz not null default now();

alter table public.blocked_users
  add column if not exists created_at timestamptz not null default now();

alter table public.events
  add column if not exists title text not null default '',
  add column if not exists description text not null default '',
  add column if not exists category text not null default 'other',
  add column if not exists organizer text not null default '',
  add column if not exists venue text not null default '',
  add column if not exists date_time timestamptz not null default now(),
  add column if not exists is_online boolean not null default false,
  add column if not exists is_free boolean not null default true,
  add column if not exists price int not null default 0,
  add column if not exists registered_count int not null default 0,
  add column if not exists is_girls_only boolean not null default false,
  add column if not exists created_at timestamptz not null default now();

alter table public.event_registrations
  add column if not exists created_at timestamptz not null default now();

alter table public.saved_events
  add column if not exists created_at timestamptz not null default now();

alter table public.conversations
  add column if not exists last_message text not null default '',
  add column if not exists last_message_at timestamptz not null default now();

alter table public.messages
  add column if not exists sent_at timestamptz not null default now(),
  add column if not exists is_read boolean not null default false;

alter table public.open_jams
  add column if not exists title text not null default '',
  add column if not exists time_label text not null default '',
  add column if not exists spots_left int not null default 4,
  add column if not exists participant_avatars text[] not null default '{}',
  add column if not exists created_at timestamptz not null default now();

alter table public.jam_participants
  add column if not exists created_at timestamptz not null default now();


-- Keep conversations.last_message synced automatically on message insert.
create or replace function public.handle_new_message()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.conversations
  set last_message = new.text,
      last_message_at = new.sent_at
  where id = new.conversation_id;
  return new;
end;
$$;

drop trigger if exists on_message_inserted on public.messages;
create trigger on_message_inserted
  after insert on public.messages
  for each row execute function public.handle_new_message();

-- Auto-create profile row from auth metadata if signup inserts auth.users first.
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, name, email, college, year, gender)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)),
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'college', 'Campus'),
    coalesce(new.raw_user_meta_data->>'year', '1st'),
    nullif(new.raw_user_meta_data->>'gender', '')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_auth_user();

-- Atomic daily plan save + daily streak update.
create or replace function public.save_daily_plan(p_plan_type text, p_note text default null)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_streak int := 1;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;

  insert into public.daily_plans (user_id, plan_date, plan_type, note)
  values (v_uid, current_date, p_plan_type, nullif(trim(coalesce(p_note, '')), ''))
  on conflict (user_id, plan_date) do update
    set plan_type = excluded.plan_type,
        note = excluded.note;

  update public.profiles
  set streak_days = case
        when last_plan_date = current_date then streak_days
        when last_plan_date = current_date - 1 then streak_days + 1
        else 1
      end,
      last_plan_date = current_date
  where id = v_uid
  returning streak_days into v_streak;

  return coalesce(v_streak, 1);
end;
$$;

-- Atomic event registration & cancellation RPCs.
create or replace function public.register_for_event(p_event_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_girls_only boolean;
  v_gender text;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;

  select is_girls_only into v_girls_only from public.events where id = p_event_id;
  if v_girls_only is null then raise exception 'Event not found'; end if;

  if v_girls_only then
    select gender into v_gender from public.profiles where id = v_uid;
    if lower(coalesce(v_gender, '')) <> 'female' then
      raise exception 'Girls-only event restriction';
    end if;
  end if;

  insert into public.event_registrations (event_id, user_id)
  values (p_event_id, v_uid)
  on conflict do nothing;

  if found then
    update public.events
    set registered_count = registered_count + 1
    where id = p_event_id;
  end if;
end;
$$;

create or replace function public.cancel_event_registration(p_event_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;

  delete from public.event_registrations
  where event_id = p_event_id and user_id = v_uid;

  if found then
    update public.events
    set registered_count = greatest(0, registered_count - 1)
    where id = p_event_id;
  end if;
end;
$$;

-- Atomic conversation lookup/creation for ordered (user_a, user_b), enforcing block safety.
create or replace function public.get_or_create_conversation(p_other_user_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_a uuid;
  v_b uuid;
  v_conv_id uuid;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if v_uid = p_other_user_id then raise exception 'Cannot chat with self'; end if;

  if exists (
    select 1 from public.blocked_users b
    where (b.blocker_id = v_uid and b.blocked_id = p_other_user_id)
       or (b.blocker_id = p_other_user_id and b.blocked_id = v_uid)
  ) then
    raise exception 'Blocked user restriction';
  end if;

  if v_uid < p_other_user_id then
    v_a := v_uid; v_b := p_other_user_id;
  else
    v_a := p_other_user_id; v_b := v_uid;
  end if;

  select id into v_conv_id from public.conversations
  where user_a = v_a and user_b = v_b;

  if v_conv_id is null then
    insert into public.conversations (user_a, user_b)
    values (v_a, v_b)
    on conflict (user_a, user_b) do update set user_a = excluded.user_a
    returning id into v_conv_id;
  end if;

  return v_conv_id;
end;
$$;

-- Atomic daily quest completion RPC.
create or replace function public.complete_daily_quest()
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_bonus int;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;

  update public.profiles
  set bonus_streak_days = case
        when last_quest_date = current_date then bonus_streak_days
        else bonus_streak_days + 1
      end,
      last_quest_date = current_date
  where id = v_uid
  returning bonus_streak_days into v_bonus;

  return coalesce(v_bonus, 0);
end;
$$;

-- Atomic jam join toggle RPC.
create or replace function public.toggle_jam_join(p_jam_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_avatar text;
  v_joined boolean;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  select emoji_avatar into v_avatar from public.profiles where id = v_uid;

  if exists (select 1 from public.jam_participants where jam_id = p_jam_id and user_id = v_uid) then
    delete from public.jam_participants where jam_id = p_jam_id and user_id = v_uid;
    update public.open_jams
    set spots_left = spots_left + 1,
        participant_avatars = array_remove(participant_avatars, coalesce(v_avatar, '😎'))
    where id = p_jam_id;
    v_joined := false;
  else
    insert into public.jam_participants (jam_id, user_id) values (p_jam_id, v_uid);
    update public.open_jams
    set spots_left = greatest(0, spots_left - 1),
        participant_avatars = array_append(participant_avatars, coalesce(v_avatar, '😎'))
    where id = p_jam_id;
    v_joined := true;
  end if;

  return v_joined;
end;
$$;

-- Safe RPC for Blocked Users screen (returns only users the caller blocked, never users who blocked the caller).
create or replace function public.get_my_blocked_profiles()
returns table (
  id uuid,
  name text,
  college text,
  year text,
  gender text,
  bio text,
  emoji_avatar text,
  is_verified boolean,
  interests text[]
)
language sql
security definer
set search_path = public
as $$
  select p.id, p.name, p.college, p.year, p.gender, p.bio, p.emoji_avatar, p.is_verified, p.interests
  from public.blocked_users b
  join public.profiles p on p.id = b.blocked_id
  where b.blocker_id = auth.uid()
  order by b.created_at desc;
$$;

-- Enable Row Level Security across all tables.
alter table public.profiles enable row level security;
alter table public.daily_plans enable row level security;
alter table public.buddy_requests enable row level security;
alter table public.blocked_users enable row level security;
alter table public.events enable row level security;
alter table public.event_registrations enable row level security;
alter table public.saved_events enable row level security;
alter table public.conversations enable row level security;
alter table public.messages enable row level security;
alter table public.open_jams enable row level security;
alter table public.jam_participants enable row level security;

-- RLS Policies (all idempotent via DROP POLICY IF EXISTS)
drop policy if exists "Profiles readable by signed-in non-blocked users" on public.profiles;
create policy "Profiles readable by signed-in non-blocked users"
  on public.profiles for select
  using (
    auth.uid() is not null
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = auth.uid() and b.blocked_id = id)
         or (b.blocker_id = id and b.blocked_id = auth.uid())
    )
  );

drop policy if exists "Users insert own profile" on public.profiles;
create policy "Users insert own profile"
  on public.profiles for insert
  with check (auth.uid() = id);

drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile"
  on public.profiles for update
  using (auth.uid() = id)
  with check (auth.uid() = id);

drop policy if exists "Daily plans readable for non-blocked students" on public.daily_plans;
create policy "Daily plans readable for non-blocked students"
  on public.daily_plans for select
  using (
    auth.uid() is not null
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = auth.uid() and b.blocked_id = user_id)
         or (b.blocker_id = user_id and b.blocked_id = auth.uid())
    )
  );

drop policy if exists "Users manage own daily plan" on public.daily_plans;
create policy "Users manage own daily plan"
  on public.daily_plans for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users read own buddy requests" on public.buddy_requests;
create policy "Users read own buddy requests"
  on public.buddy_requests for select
  using (
    (auth.uid() = sender_id or auth.uid() = receiver_id)
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = sender_id and b.blocked_id = receiver_id)
         or (b.blocker_id = receiver_id and b.blocked_id = sender_id)
    )
  );

drop policy if exists "Users send buddy requests" on public.buddy_requests;
create policy "Users send buddy requests"
  on public.buddy_requests for insert
  with check (
    auth.uid() = sender_id
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = sender_id and b.blocked_id = receiver_id)
         or (b.blocker_id = receiver_id and b.blocked_id = sender_id)
    )
  );

drop policy if exists "Receivers update buddy request status" on public.buddy_requests;
create policy "Receivers update buddy request status"
  on public.buddy_requests for update
  using (
    auth.uid() = receiver_id
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = sender_id and b.blocked_id = receiver_id)
         or (b.blocker_id = receiver_id and b.blocked_id = sender_id)
    )
  )
  with check (auth.uid() = receiver_id and status in ('accepted', 'rejected', 'pending'));

drop policy if exists "Participants delete buddy requests" on public.buddy_requests;
create policy "Participants delete buddy requests"
  on public.buddy_requests for delete
  using (auth.uid() = sender_id or auth.uid() = receiver_id);

drop policy if exists "Users manage own blocked users" on public.blocked_users;
create policy "Users manage own blocked users"
  on public.blocked_users for all
  using (auth.uid() = blocker_id)
  with check (auth.uid() = blocker_id);

drop policy if exists "Events enforce girls-only visibility" on public.events;
create policy "Events enforce girls-only visibility"
  on public.events for select
  using (
    auth.uid() is not null
    and (
      not is_girls_only
      or exists (
        select 1 from public.profiles p
        where p.id = auth.uid() and lower(coalesce(p.gender, '')) = 'female'
      )
    )
  );

drop policy if exists "Users manage own event registrations" on public.event_registrations;
create policy "Users manage own event registrations"
  on public.event_registrations for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users manage own saved events" on public.saved_events;
create policy "Users manage own saved events"
  on public.saved_events for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Participants read conversations" on public.conversations;
create policy "Participants read conversations"
  on public.conversations for select
  using (
    (auth.uid() = user_a or auth.uid() = user_b)
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = user_a and b.blocked_id = user_b)
         or (b.blocker_id = user_b and b.blocked_id = user_a)
    )
  );

drop policy if exists "Participants delete conversations" on public.conversations;
create policy "Participants delete conversations"
  on public.conversations for delete
  using (auth.uid() = user_a or auth.uid() = user_b);

drop policy if exists "Participants read messages" on public.messages;
create policy "Participants read messages"
  on public.messages for select
  using (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.user_a = auth.uid() or c.user_b = auth.uid())
        and not exists (
          select 1 from public.blocked_users b
          where (b.blocker_id = c.user_a and b.blocked_id = c.user_b)
             or (b.blocker_id = c.user_b and b.blocked_id = c.user_a)
        )
    )
  );

drop policy if exists "Participants send messages" on public.messages;
create policy "Participants send messages"
  on public.messages for insert
  with check (
    sender_id = auth.uid()
    and exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.user_a = auth.uid() or c.user_b = auth.uid())
        and not exists (
          select 1 from public.blocked_users b
          where (b.blocker_id = c.user_a and b.blocked_id = c.user_b)
             or (b.blocker_id = c.user_b and b.blocked_id = c.user_a)
        )
    )
  );

drop policy if exists "Participants mark messages read" on public.messages;
create policy "Participants mark messages read"
  on public.messages for update
  using (
    exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.user_a = auth.uid() or c.user_b = auth.uid())
    )
  );

drop policy if exists "Open jams readable by signed-in users" on public.open_jams;
create policy "Open jams readable by signed-in users"
  on public.open_jams for select
  using (auth.uid() is not null);

drop policy if exists "Users read own jam joins" on public.jam_participants;
create policy "Users read own jam joins"
  on public.jam_participants for select
  using (auth.uid() = user_id);

-- Idempotent Realtime publications for Chats
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;

  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'conversations'
  ) then
    alter publication supabase_realtime add table public.conversations;
  end if;
end $$;

-- Explicit Postgres table & RPC grants required for PostgREST authenticated role
grant usage on schema public to anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.daily_plans to authenticated;
grant select, insert, update, delete on public.buddy_requests to authenticated;
grant select, insert, delete on public.blocked_users to authenticated;
grant select on public.events to authenticated;
grant select, insert, delete on public.event_registrations to authenticated;
grant select, insert, delete on public.saved_events to authenticated;
grant select, delete on public.conversations to authenticated;
grant select, insert, update on public.messages to authenticated;
grant select on public.open_jams to authenticated;
grant select on public.jam_participants to authenticated;
grant usage, select on all sequences in schema public to authenticated;

grant execute on function public.save_daily_plan(text, text) to authenticated;
grant execute on function public.register_for_event(uuid) to authenticated;
grant execute on function public.cancel_event_registration(uuid) to authenticated;
grant execute on function public.get_or_create_conversation(uuid) to authenticated;
grant execute on function public.complete_daily_quest() to authenticated;
grant execute on function public.toggle_jam_join(uuid) to authenticated;
grant execute on function public.get_my_blocked_profiles() to authenticated;

-- Seed initial campus events & open jams (only if tables are empty)
insert into public.events (title, description, category, organizer, venue, date_time, is_online, is_free, price, registered_count, is_girls_only)
select * from (
  values
    ('Smart India Hackathon Prep Jam', 'Team formation, problem statement brainstorming, and pitch deck review with past winners.', 'hackathon', 'Coding Club', 'Innovation Lab, Block B', now() + interval '2 days', false, true, 0, 84, false),
    ('Udaan ''26 Cultural Fest Night', 'Indie bands, DJ set, food stalls, and glow-stick vibes all evening.', 'fest', 'Student Council', 'Main Campus Grounds', now() + interval '5 days', false, false, 199, 412, false),
    ('Flutter Zero-to-App Workshop', 'Build and ship your first Flutter UI in 2 hours. Beginners welcome.', 'workshop', 'GDSC Campus', 'Zoom Live', now() + interval '3 days', true, true, 0, 156, false),
    ('Women-in-Tech Chai & Code Meetup', 'Safe, supportive hangout for female coders to share internship prep tips and collabs.', 'club', 'SheCodes Circle', 'Seminar Hall 2', now() + interval '4 days', false, true, 0, 62, true)
) as v(title, description, category, organizer, venue, date_time, is_online, is_free, price, registered_count, is_girls_only)
where not exists (select 1 from public.events);

insert into public.open_jams (title, time_label, spots_left, participant_avatars)
select * from (
  values
    ('DSA grind, Library 2nd floor', 'Now • 4:30 PM', 3, array['✨', '💻', '📖']),
    ('Iced coffee & UI critique', '5:00 PM • Main Canteen', 4, array['☕', '🌈']),
    ('Sunset acoustic jam on the quad', '6:15 PM • Central Lawn', 5, array['🎧', '🌙', '🦋'])
) as v(title, time_label, spots_left, participant_avatars)
where not exists (select 1 from public.open_jams);


-- ============================================================
-- Incremental schema upgrades (safe to re-run on live DB)
-- ============================================================
alter table public.profiles add column if not exists avatar_url text;
alter table public.profiles alter column streak_days set default 0;
update public.profiles
set streak_days = 0
where last_plan_date is null and streak_days > 0;

-- Optional public avatar bucket for uploaded profile photos.
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true)
on conflict (id) do nothing;

drop policy if exists "Avatar images are publicly readable" on storage.objects;
create policy "Avatar images are publicly readable"
  on storage.objects for select
  using (bucket_id = 'avatars');

drop policy if exists "Users upload own avatar image" on storage.objects;
create policy "Users upload own avatar image"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users update own avatar image" on storage.objects;
create policy "Users update own avatar image"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  )
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Users delete own avatar image" on storage.objects;
create policy "Users delete own avatar image"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- >>>>>>>>>>>>>>>> PART 2: ASK A SENIOR >>>>>>>>>>>>>>>>
-- ============================================================================
-- Bunkkerrs "Ask a Senior" Feature — Supabase Schema, Security Definer RPCs & RLS
-- ============================================================================
-- INSTRUCTIONS:
-- Run BLOCK 1, then BLOCK 2, then BLOCK 3 in order in the Supabase SQL Editor.
-- Safe to re-run without destructive statements (uses IF NOT EXISTS,
-- CREATE OR REPLACE FUNCTION, and DROP POLICY IF EXISTS).
-- ============================================================================


-- ============================================================================
-- BLOCK 1: TABLES, CONSTRAINTS & INDEXES
-- ============================================================================

-- Ensure profiles.year accepts 'Alumni' wherever year is validated.
do $$
begin
  if exists (
    select 1
    from pg_constraint
    where conname = 'profiles_year_check'
      and conrelid = 'public.profiles'::regclass
  ) then
    alter table public.profiles drop constraint profiles_year_check;
  end if;

  if not exists (
    select 1
    from public.profiles
    where year not in ('1st', '2nd', '3rd', '4th', 'Alumni')
  ) then
    alter table public.profiles
      add constraint profiles_year_check
      check (year in ('1st', '2nd', '3rd', '4th', 'Alumni'));
  end if;
end $$;

-- 1. Mentor profiles (moderated status; users can apply & read their own row)
create table if not exists public.mentor_profiles (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  branch text not null check (char_length(trim(branch)) between 1 and 60),
  topics text[] not null check (
    coalesce(array_length(topics, 1), 0) between 1 and 4
    and topics <@ array[
      'placements',
      'coding',
      'dsa',
      'hackathons',
      'exams',
      'internships',
      'collegeLife',
      'higherStudies'
    ]::text[]
  ),
  bio text not null check (char_length(trim(bio)) between 1 and 150),
  availability text not null check (char_length(trim(availability)) between 1 and 60),
  is_available_now boolean not null default false,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  created_at timestamptz not null default now(),
  approved_at timestamptz
);

-- 2. Mentor 1-on-1 chat requests (linked to conversations when accepted)
create table if not exists public.mentor_requests (
  id uuid primary key default gen_random_uuid(),
  junior_id uuid not null references public.profiles(id) on delete cascade,
  mentor_id uuid not null references public.profiles(id) on delete cascade,
  message text not null check (char_length(trim(message)) between 1 and 150),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined')),
  conversation_id uuid references public.conversations(id) on delete set null,
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  check (junior_id <> mentor_id),
  unique (junior_id, mentor_id)
);

-- 3. Campus Q&A questions
create table if not exists public.questions (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  topic text not null check (
    topic in (
      'placements',
      'coding',
      'dsa',
      'hackathons',
      'exams',
      'internships',
      'collegeLife',
      'higherStudies'
    )
  ),
  title text not null check (char_length(trim(title)) between 5 and 80),
  body text not null default '' check (char_length(body) <= 400),
  is_hidden boolean not null default false,
  created_at timestamptz not null default now()
);

-- 4. Campus Q&A answers (from approved mentors)
create table if not exists public.answers (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.questions(id) on delete cascade,
  author_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(trim(body)) between 1 and 1000),
  is_hidden boolean not null default false,
  created_at timestamptz not null default now()
);

-- 5. Question upvotes
create table if not exists public.question_votes (
  user_id uuid not null references public.profiles(id) on delete cascade,
  question_id uuid not null references public.questions(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, question_id)
);

-- 6. Answer upvotes
create table if not exists public.answer_votes (
  user_id uuid not null references public.profiles(id) on delete cascade,
  answer_id uuid not null references public.answers(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, answer_id)
);

-- 7. Content reports (auto-hides questions/answers after 3 distinct reporters)
create table if not exists public.content_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('question', 'answer', 'mentor')),
  target_id uuid not null,
  reason text not null default '' check (char_length(reason) <= 200),
  created_at timestamptz not null default now(),
  unique (reporter_id, target_type, target_id)
);

-- 8. Server-side banned words list (populate rows in SQL Editor)
create table if not exists public.banned_terms (
  term text primary key
);

-- ============================================================================
-- ASK-A-SENIOR COLUMN REPAIR (safe/idempotent for pre-existing live tables)
-- ============================================================================
alter table public.mentor_profiles
  add column if not exists branch text not null default 'Campus',
  add column if not exists topics text[] not null default array['collegeLife']::text[],
  add column if not exists bio text not null default '',
  add column if not exists availability text not null default 'Weekdays',
  add column if not exists is_available_now boolean not null default false,
  add column if not exists status text not null default 'pending',
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists approved_at timestamptz;

alter table public.mentor_requests
  add column if not exists message text not null default '',
  add column if not exists status text not null default 'pending',
  add column if not exists conversation_id uuid references public.conversations(id) on delete set null,
  add column if not exists created_at timestamptz not null default now(),
  add column if not exists responded_at timestamptz;

alter table public.questions
  add column if not exists topic text not null default 'collegeLife',
  add column if not exists title text not null default '',
  add column if not exists body text not null default '',
  add column if not exists is_hidden boolean not null default false,
  add column if not exists created_at timestamptz not null default now();

alter table public.answers
  add column if not exists body text not null default '',
  add column if not exists is_hidden boolean not null default false,
  add column if not exists created_at timestamptz not null default now();

alter table public.question_votes
  add column if not exists created_at timestamptz not null default now();

alter table public.answer_votes
  add column if not exists created_at timestamptz not null default now();

alter table public.content_reports
  add column if not exists reason text not null default '',
  add column if not exists created_at timestamptz not null default now();


-- Helpful query indexes
create index if not exists idx_mentor_profiles_status_available
  on public.mentor_profiles (status, is_available_now desc);

create index if not exists idx_mentor_requests_junior_created
  on public.mentor_requests (junior_id, created_at desc);

create index if not exists idx_mentor_requests_mentor_status
  on public.mentor_requests (mentor_id, status, created_at desc);

create index if not exists idx_questions_visible_created
  on public.questions (is_hidden, topic, created_at desc);

create index if not exists idx_answers_question_visible
  on public.answers (question_id, is_hidden, created_at asc);

create index if not exists idx_content_reports_target
  on public.content_reports (target_type, target_id);

-- Enable Row Level Security across all feature tables
alter table public.mentor_profiles enable row level security;
alter table public.mentor_requests enable row level security;
alter table public.questions enable row level security;
alter table public.answers enable row level security;
alter table public.question_votes enable row level security;
alter table public.answer_votes enable row level security;
alter table public.content_reports enable row level security;
alter table public.banned_terms enable row level security;


-- ============================================================================
-- BLOCK 2: INTERNAL HELPERS, TRIGGER & SECURITY DEFINER RPCs
-- ============================================================================

-- Internal helper: bidirectional block check using existing public.blocked_users table
create or replace function public.is_blocked_between(p_user_a uuid, p_user_b uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.blocked_users b
    where (b.blocker_id = p_user_a and b.blocked_id = p_user_b)
       or (b.blocker_id = p_user_b and b.blocked_id = p_user_a)
  );
$$;

-- Internal helper: true when the given user's profile gender is Female
create or replace function public.is_female(p_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = p_user_id
      and lower(coalesce(p.gender, '')) = 'female'
  );
$$;

-- Internal helper: raises 'phone_number' or 'disrespectful' if unsafe text is found
create or replace function public.assert_clean_text(p_text text)
returns void
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_input text := coalesce(p_text, '');
  v_match text[];
  v_digits text;
begin
  -- Check for 10+ digit phone numbers (allowing spaces, dots, dashes, parens, leading +)
  for v_match in
    select regexp_matches(v_input, '(\+?[0-9][0-9\s\.\-\(\)]{8,}[0-9])', 'g')
  loop
    v_digits := regexp_replace(v_match[1], '[^0-9]', '', 'g');
    if char_length(v_digits) >= 10 then
      raise exception 'phone_number';
    end if;
  end loop;

  -- Check case-insensitively against banned_terms table
  if exists (
    select 1
    from public.banned_terms bt
    where char_length(trim(bt.term)) > 0
      and position(lower(trim(bt.term)) in lower(v_input)) > 0
  ) then
    raise exception 'disrespectful';
  end if;
end;
$$;

-- List up to 50 approved mentors excluding self and blocked users
create or replace function public.get_seniors(
  p_topic text default null,
  p_female_only boolean default false,
  p_query text default null
)
returns table (
  user_id uuid,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  branch text,
  year text,
  gender text,
  bio text,
  topics text[],
  is_verified boolean,
  helped_count int,
  availability text,
  is_available_now boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_topic text := nullif(trim(coalesce(p_topic, '')), '');
  v_query text := nullif(trim(coalesce(p_query, '')), '');
  v_apply_female_only boolean := coalesce(p_female_only, false) and public.is_female(v_uid);
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  return query
  select
    mp.user_id,
    p.name,
    p.emoji_avatar,
    p.avatar_url,
    p.college,
    mp.branch,
    p.year,
    p.gender,
    mp.bio,
    mp.topics,
    (p.is_verified or mp.status = 'approved') as is_verified,
    coalesce((
      select count(*)::int
      from public.mentor_requests mr
      where mr.mentor_id = mp.user_id
        and mr.status = 'accepted'
    ), 0) as helped_count,
    mp.availability,
    mp.is_available_now
  from public.mentor_profiles mp
  join public.profiles p on p.id = mp.user_id
  where mp.status = 'approved'
    and mp.user_id <> v_uid
    and not public.is_blocked_between(v_uid, mp.user_id)
    and (v_topic is null or mp.topics @> array[v_topic]::text[])
    and (not v_apply_female_only or public.is_female(mp.user_id))
    and (
      v_query is null
      or p.name ilike '%' || v_query || '%'
      or mp.branch ilike '%' || v_query || '%'
      or p.college ilike '%' || v_query || '%'
      or array_to_string(mp.topics, ' ') ilike '%' || v_query || '%'
    )
  order by mp.is_available_now desc, helped_count desc, p.name asc
  limit 50;
end;
$$;

-- Fetch a single approved mentor profile excluding blocked users
create or replace function public.get_senior(p_id uuid)
returns table (
  user_id uuid,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  branch text,
  year text,
  gender text,
  bio text,
  topics text[],
  is_verified boolean,
  helped_count int,
  availability text,
  is_available_now boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  return query
  select
    mp.user_id,
    p.name,
    p.emoji_avatar,
    p.avatar_url,
    p.college,
    mp.branch,
    p.year,
    p.gender,
    mp.bio,
    mp.topics,
    (p.is_verified or mp.status = 'approved') as is_verified,
    coalesce((
      select count(*)::int
      from public.mentor_requests mr
      where mr.mentor_id = mp.user_id
        and mr.status = 'accepted'
    ), 0) as helped_count,
    mp.availability,
    mp.is_available_now
  from public.mentor_profiles mp
  join public.profiles p on p.id = mp.user_id
  where mp.user_id = p_id
    and mp.status = 'approved'
    and not public.is_blocked_between(v_uid, mp.user_id);
end;
$$;

-- Send a 1-on-1 request to an approved mentor (rate limit 5 per 24h, clean text, block check)
create or replace function public.send_mentor_request(
  p_mentor uuid,
  p_message text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_message text := trim(coalesce(p_message, ''));
  v_recent_count int;
  v_request_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_mentor is null or p_mentor = v_uid then
    raise exception 'invalid_target';
  end if;

  if public.is_blocked_between(v_uid, p_mentor) then
    raise exception 'blocked';
  end if;

  if not exists (
    select 1
    from public.mentor_profiles mp
    where mp.user_id = p_mentor
      and mp.status = 'approved'
  ) then
    raise exception 'not_a_mentor';
  end if;

  if char_length(v_message) < 1 or char_length(v_message) > 150 then
    raise exception 'invalid_message';
  end if;

  perform public.assert_clean_text(v_message);

  select count(*)::int
  into v_recent_count
  from public.mentor_requests mr
  where mr.junior_id = v_uid
    and mr.created_at >= now() - interval '24 hours';

  if v_recent_count >= 5 then
    raise exception 'rate_limited';
  end if;

  insert into public.mentor_requests (junior_id, mentor_id, message)
  values (v_uid, p_mentor, v_message)
  returning id into v_request_id;

  return v_request_id;
end;
$$;

-- Mentor accepts or declines a pending request with row-level lock & ordered conversation creation
create or replace function public.respond_mentor_request(
  p_id uuid,
  p_accept boolean
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.mentor_requests%rowtype;
  v_a uuid;
  v_b uuid;
  v_conv_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select *
  into v_req
  from public.mentor_requests
  where id = p_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;

  if v_req.mentor_id <> v_uid then
    raise exception 'not_authorized';
  end if;

  if v_req.status <> 'pending' then
    if v_req.status = 'accepted' and p_accept then
      return v_req.conversation_id;
    end if;
    raise exception 'already_responded';
  end if;

  if public.is_blocked_between(v_req.junior_id, v_req.mentor_id) then
    raise exception 'blocked';
  end if;

  if p_accept then
    if v_req.junior_id < v_req.mentor_id then
      v_a := v_req.junior_id;
      v_b := v_req.mentor_id;
    else
      v_a := v_req.mentor_id;
      v_b := v_req.junior_id;
    end if;

    select c.id
    into v_conv_id
    from public.conversations c
    where c.user_a = v_a
      and c.user_b = v_b;

    if v_conv_id is null then
      insert into public.conversations (user_a, user_b)
      values (v_a, v_b)
      on conflict (user_a, user_b) do update set user_a = excluded.user_a
      returning id into v_conv_id;
    end if;

    update public.mentor_requests
    set status = 'accepted',
        conversation_id = v_conv_id,
        responded_at = now()
    where id = p_id;

    return v_conv_id;
  else
    update public.mentor_requests
    set status = 'declined',
        responded_at = now()
    where id = p_id;

    return null;
  end if;
end;
$$;

-- Fetch my outgoing and incoming mentor requests, excluding blocked users
create or replace function public.get_my_requests()
returns table (
  id uuid,
  junior_id uuid,
  mentor_id uuid,
  other_user_id uuid,
  other_name text,
  other_emoji text,
  other_avatar_url text,
  other_year text,
  message text,
  status text,
  conversation_id uuid,
  direction text,
  created_at timestamptz,
  responded_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  return query
  select
    mr.id,
    mr.junior_id,
    mr.mentor_id,
    other_p.id as other_user_id,
    other_p.name as other_name,
    other_p.emoji_avatar as other_emoji,
    other_p.avatar_url as other_avatar_url,
    other_p.year as other_year,
    mr.message,
    mr.status,
    mr.conversation_id,
    case
      when mr.junior_id = v_uid then 'outgoing'
      else 'incoming'
    end as direction,
    mr.created_at,
    mr.responded_at
  from public.mentor_requests mr
  join public.profiles other_p
    on other_p.id = case
      when mr.junior_id = v_uid then mr.mentor_id
      else mr.junior_id
    end
  where (mr.junior_id = v_uid or mr.mentor_id = v_uid)
    and not public.is_blocked_between(mr.junior_id, mr.mentor_id)
  order by mr.created_at desc;
end;
$$;

-- Apply to become a mentor (3rd, 4th, or Alumni only; cannot self-approve)
create or replace function public.apply_as_mentor(
  p_branch text,
  p_topics text[],
  p_bio text,
  p_availability text
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_year text;
  v_branch text := trim(coalesce(p_branch, ''));
  v_bio text := trim(coalesce(p_bio, ''));
  v_avail text := trim(coalesce(p_availability, ''));
  v_status text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select p.year into v_year from public.profiles p where p.id = v_uid;
  if lower(trim(coalesce(v_year, ''))) not in ('3rd', '4th', 'alumni') then
    raise exception 'not_eligible';
  end if;

  if char_length(v_branch) < 1 or char_length(v_branch) > 60 then
    raise exception 'invalid_branch';
  end if;
  if char_length(v_bio) < 1 or char_length(v_bio) > 150 then
    raise exception 'invalid_bio';
  end if;
  if char_length(v_avail) < 1 or char_length(v_avail) > 60 then
    raise exception 'invalid_availability';
  end if;
  if coalesce(array_length(p_topics, 1), 0) not between 1 and 4 then
    raise exception 'invalid_topics';
  end if;

  perform public.assert_clean_text(v_bio);
  perform public.assert_clean_text(v_branch);
  perform public.assert_clean_text(v_avail);

  insert into public.mentor_profiles (
    user_id,
    branch,
    topics,
    bio,
    availability,
    status
  )
  values (
    v_uid,
    v_branch,
    p_topics,
    v_bio,
    v_avail,
    'pending'
  )
  on conflict (user_id) do update
    set branch = excluded.branch,
        topics = excluded.topics,
        bio = excluded.bio,
        availability = excluded.availability,
        status = case
          when public.mentor_profiles.status = 'approved' then 'approved'
          else 'pending'
        end
  returning status into v_status;

  return v_status;
end;
$$;

-- Approved mentors update their own availability flag & window
create or replace function public.update_mentor_availability(
  p_available_now boolean,
  p_availability text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_avail text := nullif(trim(coalesce(p_availability, '')), '');
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if v_avail is not null then
    if char_length(v_avail) > 60 then
      raise exception 'invalid_availability';
    end if;
    perform public.assert_clean_text(v_avail);
  end if;

  update public.mentor_profiles
  set is_available_now = coalesce(p_available_now, false),
      availability = coalesce(v_avail, availability)
  where user_id = v_uid
    and status = 'approved';

  if not found then
    raise exception 'not_a_mentor';
  end if;
end;
$$;

-- Post a new campus Q&A question (clean text check + max 5 per rolling day)
create or replace function public.post_question(
  p_topic text,
  p_title text,
  p_body text default ''
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_title text := trim(coalesce(p_title, ''));
  v_body text := trim(coalesce(p_body, ''));
  v_recent_count int;
  v_question_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if char_length(v_title) < 5 or char_length(v_title) > 80 then
    raise exception 'invalid_title';
  end if;
  if char_length(v_body) > 400 then
    raise exception 'invalid_body';
  end if;

  perform public.assert_clean_text(v_title);
  perform public.assert_clean_text(v_body);

  select count(*)::int
  into v_recent_count
  from public.questions q
  where q.author_id = v_uid
    and q.created_at >= now() - interval '24 hours';

  if v_recent_count >= 5 then
    raise exception 'rate_limited';
  end if;

  insert into public.questions (author_id, topic, title, body)
  values (v_uid, p_topic, v_title, v_body)
  returning id into v_question_id;

  return v_question_id;
end;
$$;

-- List visible questions (or single question by p_id) excluding blocked authors
create or replace function public.get_questions(
  p_topic text default null,
  p_id uuid default null
)
returns table (
  id uuid,
  author_id uuid,
  author_name text,
  author_emoji text,
  topic text,
  title text,
  body text,
  created_at timestamptz,
  upvotes_count int,
  answers_count int,
  is_upvoted boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_topic text := nullif(trim(coalesce(p_topic, '')), '');
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  return query
  select
    q.id,
    q.author_id,
    p.name as author_name,
    p.emoji_avatar as author_emoji,
    q.topic,
    q.title,
    q.body,
    q.created_at,
    coalesce((
      select count(*)::int
      from public.question_votes qv
      where qv.question_id = q.id
    ), 0) as upvotes_count,
    coalesce((
      select count(*)::int
      from public.answers a
      where a.question_id = q.id
        and a.is_hidden = false
        and not public.is_blocked_between(v_uid, a.author_id)
    ), 0) as answers_count,
    exists (
      select 1
      from public.question_votes qv
      where qv.question_id = q.id
        and qv.user_id = v_uid
    ) as is_upvoted
  from public.questions q
  join public.profiles p on p.id = q.author_id
  where q.is_hidden = false
    and not public.is_blocked_between(v_uid, q.author_id)
    and (v_topic is null or q.topic = v_topic)
    and (p_id is null or q.id = p_id)
  order by q.created_at desc
  limit 50;
end;
$$;

-- Approved mentors post an answer to a visible question (clean text & block checks)
create or replace function public.post_answer(
  p_question uuid,
  p_body text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_body text := trim(coalesce(p_body, ''));
  v_question_author uuid;
  v_answer_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not exists (
    select 1
    from public.mentor_profiles mp
    where mp.user_id = v_uid
      and mp.status = 'approved'
  ) then
    raise exception 'not_a_mentor';
  end if;

  select q.author_id
  into v_question_author
  from public.questions q
  where q.id = p_question
    and q.is_hidden = false;

  if v_question_author is null then
    raise exception 'question_not_found';
  end if;

  if public.is_blocked_between(v_uid, v_question_author) then
    raise exception 'blocked';
  end if;

  if char_length(v_body) < 1 or char_length(v_body) > 1000 then
    raise exception 'invalid_body';
  end if;

  perform public.assert_clean_text(v_body);

  insert into public.answers (question_id, author_id, body)
  values (p_question, v_uid, v_body)
  returning id into v_answer_id;

  return v_answer_id;
end;
$$;

-- Get visible answers for a question, excluding blocked authors, ordered by upvotes desc
create or replace function public.get_answers(p_question uuid)
returns table (
  id uuid,
  question_id uuid,
  author_id uuid,
  mentor_name text,
  mentor_emoji text,
  mentor_avatar_url text,
  mentor_college text,
  mentor_branch text,
  mentor_year text,
  mentor_gender text,
  mentor_bio text,
  mentor_topics text[],
  mentor_is_verified boolean,
  mentor_helped_count int,
  mentor_availability text,
  mentor_is_available_now boolean,
  body text,
  created_at timestamptz,
  upvotes_count int,
  is_upvoted boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  return query
  select
    a.id,
    a.question_id,
    a.author_id,
    p.name as mentor_name,
    p.emoji_avatar as mentor_emoji,
    p.avatar_url as mentor_avatar_url,
    p.college as mentor_college,
    coalesce(mp.branch, 'Campus') as mentor_branch,
    p.year as mentor_year,
    p.gender as mentor_gender,
    coalesce(mp.bio, p.bio) as mentor_bio,
    coalesce(mp.topics, array[]::text[]) as mentor_topics,
    (p.is_verified or coalesce(mp.status, '') = 'approved') as mentor_is_verified,
    coalesce((
      select count(*)::int
      from public.mentor_requests mr
      where mr.mentor_id = a.author_id
        and mr.status = 'accepted'
    ), 0) as mentor_helped_count,
    coalesce(mp.availability, 'Weekdays') as mentor_availability,
    coalesce(mp.is_available_now, false) as mentor_is_available_now,
    a.body,
    a.created_at,
    coalesce((
      select count(*)::int
      from public.answer_votes av
      where av.answer_id = a.id
    ), 0) as upvotes_count,
    exists (
      select 1
      from public.answer_votes av
      where av.answer_id = a.id
        and av.user_id = v_uid
    ) as is_upvoted
  from public.answers a
  join public.questions q on q.id = a.question_id
  join public.profiles p on p.id = a.author_id
  left join public.mentor_profiles mp on mp.user_id = a.author_id
  where a.question_id = p_question
    and a.is_hidden = false
    and q.is_hidden = false
    and not public.is_blocked_between(v_uid, a.author_id)
  order by upvotes_count desc, a.created_at asc;
end;
$$;

-- Toggle upvote on a question or answer
create or replace function public.toggle_vote(
  p_type text,
  p_id uuid
)
returns table (
  upvotes_count int,
  is_upvoted boolean
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_author uuid;
  v_now_upvoted boolean;
  v_count int;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_type = 'question' then
    select q.author_id
    into v_author
    from public.questions q
    where q.id = p_id and q.is_hidden = false;

    if v_author is null then
      raise exception 'question_not_found';
    end if;
    if public.is_blocked_between(v_uid, v_author) then
      raise exception 'blocked';
    end if;

    delete from public.question_votes
    where user_id = v_uid and question_id = p_id;

    if found then
      v_now_upvoted := false;
    else
      insert into public.question_votes (user_id, question_id)
      values (v_uid, p_id)
      on conflict do nothing;
      v_now_upvoted := true;
    end if;

    select count(*)::int
    into v_count
    from public.question_votes
    where question_id = p_id;

    return query select v_count, v_now_upvoted;
  elsif p_type = 'answer' then
    select a.author_id
    into v_author
    from public.answers a
    where a.id = p_id and a.is_hidden = false;

    if v_author is null then
      raise exception 'answer_not_found';
    end if;
    if public.is_blocked_between(v_uid, v_author) then
      raise exception 'blocked';
    end if;

    delete from public.answer_votes
    where user_id = v_uid and answer_id = p_id;

    if found then
      v_now_upvoted := false;
    else
      insert into public.answer_votes (user_id, answer_id)
      values (v_uid, p_id)
      on conflict do nothing;
      v_now_upvoted := true;
    end if;

    select count(*)::int
    into v_count
    from public.answer_votes
    where answer_id = p_id;

    return query select v_count, v_now_upvoted;
  else
    raise exception 'invalid_vote_type';
  end if;
end;
$$;

-- Submit a content report (ignores duplicates per reporter + target)
create or replace function public.report_content(
  p_type text,
  p_id uuid,
  p_reason text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_reason text := left(trim(coalesce(p_reason, '')), 200);
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_type not in ('question', 'answer', 'mentor') then
    raise exception 'invalid_report_type';
  end if;

  insert into public.content_reports (reporter_id, target_type, target_id, reason)
  values (v_uid, p_type, p_id, v_reason)
  on conflict (reporter_id, target_type, target_id) do nothing;
end;
$$;

-- Moderation trigger: auto-hide question or answer once 3+ distinct users report it
create or replace function public.handle_content_report_threshold()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_report_count int;
begin
  if new.target_type in ('question', 'answer') then
    select count(distinct cr.reporter_id)::int
    into v_report_count
    from public.content_reports cr
    where cr.target_type = new.target_type
      and cr.target_id = new.target_id;

    if v_report_count >= 3 then
      if new.target_type = 'question' then
        update public.questions
        set is_hidden = true
        where id = new.target_id;
      elsif new.target_type = 'answer' then
        update public.answers
        set is_hidden = true
        where id = new.target_id;
      end if;
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists on_content_report_inserted on public.content_reports;
create trigger on_content_report_inserted
  after insert on public.content_reports
  for each row execute function public.handle_content_report_threshold();


-- ============================================================================
-- BLOCK 3: RLS POLICIES, GRANTS & REALTIME
-- ============================================================================

-- Direct client table access:
-- Users ONLY read their own mentor_profiles row and their own mentor_requests rows.
-- Every other table & all writes happen exclusively via SECURITY DEFINER RPCs.
drop policy if exists "Users read own mentor profile" on public.mentor_profiles;
create policy "Users read own mentor profile"
  on public.mentor_profiles for select
  using (auth.uid() = user_id);

drop policy if exists "Users read own mentor requests" on public.mentor_requests;
create policy "Users read own mentor requests"
  on public.mentor_requests for select
  using (auth.uid() = junior_id or auth.uid() = mentor_id);

-- Revoke all default table privileges from public/anon/authenticated, then grant minimal SELECT only
revoke all on public.mentor_profiles from public, anon, authenticated;
revoke all on public.mentor_requests from public, anon, authenticated;
revoke all on public.questions from public, anon, authenticated;
revoke all on public.answers from public, anon, authenticated;
revoke all on public.question_votes from public, anon, authenticated;
revoke all on public.answer_votes from public, anon, authenticated;
revoke all on public.content_reports from public, anon, authenticated;
revoke all on public.banned_terms from public, anon, authenticated;

grant select on public.mentor_profiles to authenticated;
grant select on public.mentor_requests to authenticated;

-- Revoke function execution from public/anon; internal helpers also revoked from authenticated
revoke all on function public.is_blocked_between(uuid, uuid) from public, anon, authenticated;
revoke all on function public.is_female(uuid) from public, anon, authenticated;
revoke all on function public.assert_clean_text(text) from public, anon, authenticated;
revoke all on function public.handle_content_report_threshold() from public, anon, authenticated;

revoke all on function public.get_seniors(text, boolean, text) from public, anon;
revoke all on function public.get_senior(uuid) from public, anon;
revoke all on function public.send_mentor_request(uuid, text) from public, anon;
revoke all on function public.respond_mentor_request(uuid, boolean) from public, anon;
revoke all on function public.get_my_requests() from public, anon;
revoke all on function public.apply_as_mentor(text, text[], text, text) from public, anon;
revoke all on function public.update_mentor_availability(boolean, text) from public, anon;
revoke all on function public.post_question(text, text, text) from public, anon;
revoke all on function public.get_questions(text, uuid) from public, anon;
revoke all on function public.post_answer(uuid, text) from public, anon;
revoke all on function public.get_answers(uuid) from public, anon;
revoke all on function public.toggle_vote(text, uuid) from public, anon;
revoke all on function public.report_content(text, uuid, text) from public, anon;

-- Grant execute strictly to authenticated on the client RPCs
grant execute on function public.get_seniors(text, boolean, text) to authenticated;
grant execute on function public.get_senior(uuid) to authenticated;
grant execute on function public.send_mentor_request(uuid, text) to authenticated;
grant execute on function public.respond_mentor_request(uuid, boolean) to authenticated;
grant execute on function public.get_my_requests() to authenticated;
grant execute on function public.apply_as_mentor(text, text[], text, text) to authenticated;
grant execute on function public.update_mentor_availability(boolean, text) to authenticated;
grant execute on function public.post_question(text, text, text) to authenticated;
grant execute on function public.get_questions(text, uuid) to authenticated;
grant execute on function public.post_answer(uuid, text) to authenticated;
grant execute on function public.get_answers(uuid) to authenticated;
grant execute on function public.toggle_vote(text, uuid) to authenticated;
grant execute on function public.report_content(text, uuid, text) to authenticated;

-- Idempotently add mentor_requests to supabase_realtime publication
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'mentor_requests'
  ) then
    alter publication supabase_realtime add table public.mentor_requests;
  end if;
end $$;

-- >>>>>>>>>>>>>>>> PART 3: PHASE 1 VERIFICATION & SOCIAL >>>>>>>>>>>>>>>>
-- ============================================================================
-- Bunkkerrs Phase 1: Student Verification, Bunkkerrs ID, Search & Follow Social
-- ============================================================================
-- WORKFLOW NOTES:
--   * Prerequisites: ensure latest supabase/schema.sql and supabase/senior_feature.sql
--     have been run first.
--   * Idempotent & non-destructive (no DROP TABLE, TRUNCATE, DELETE w/o WHERE).
--   * Run blocks strictly in order: Block 1 -> Block 2 -> Block 3 -> Block 4.
--   * Reuses existing public.profiles, public.blocked_users, public.conversations,
--     public.messages, mentor_profiles/requests, questions/answers, and helpers
--     (is_blocked_between, is_female, assert_clean_text).
--   * OPTIONAL: If you want specific official college domains auto-mapped to
--     a canonical college name, insert them into public.college_domains.
--     Students can also sign up with normal emails (Gmail, etc.) using their
--     entered college name.
-- ============================================================================


-- ============================================================================
-- 1. TABLES AND COLUMNS
-- ============================================================================

-- 1.1 Supported college email domains
create table if not exists public.college_domains (
  domain text primary key
    check (
      domain = lower(trim(domain))
      and char_length(domain) between 3 and 120
      and position('.' in domain) > 0
      and domain !~ '\s'
    ),
  college_name text not null
    check (char_length(trim(college_name)) between 2 and 120),
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

alter table public.college_domains enable row level security;

-- Example insert (uncomment, customize lowercase domains, and run after Block 1):
-- insert into public.college_domains (domain, college_name, is_active) values
--   ('iiitm.ac.in', 'ABV-IIITM Gwalior', true),
--   ('iitb.ac.in', 'IIT Bombay', true)
-- on conflict (domain) do update
--   set college_name = excluded.college_name,
--       is_active = excluded.is_active;

-- 1.2 Admin accounts (managed strictly via SQL Editor; see supabase/admin_setup.sql)
create table if not exists public.admins (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.admins enable row level security;

-- 1.3 Extend existing public.profiles with verification, handle & social columns
alter table public.profiles
  add column if not exists verification_status text not null default 'unverified';

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'profiles_verification_status_check'
      and conrelid = 'public.profiles'::regclass
  ) then
    alter table public.profiles
      add constraint profiles_verification_status_check
      check (verification_status in ('unverified', 'pending', 'approved', 'rejected'));
  end if;
end $$;

alter table public.profiles
  add column if not exists avatar_url text,
  add column if not exists last_plan_date date,
  add column if not exists verified_at timestamptz,
  add column if not exists rejection_reason text,
  add column if not exists handle text,
  add column if not exists handle_changed_at timestamptz,
  add column if not exists require_follow_approval boolean,
  add column if not exists college_normalized text,
  add column if not exists branch text;

-- Safe idempotent backfill for existing profiles:
-- Default TRUE for Female users, FALSE for everyone else (only where null).
update public.profiles
set require_follow_approval = (lower(trim(coalesce(gender, ''))) = 'female')
where require_follow_approval is null;

alter table public.profiles
  alter column require_follow_approval set default false,
  alter column require_follow_approval set not null;

-- Backfill college_normalized where missing so same-college lookups work for existing rows.
update public.profiles
set college_normalized = regexp_replace(lower(trim(college)), '\s+', ' ', 'g')
where college_normalized is null
  and char_length(trim(coalesce(college, ''))) > 0;

do $$
begin
  if not exists (
    select 1
    from pg_constraint
    where conname = 'profiles_handle_format_check'
      and conrelid = 'public.profiles'::regclass
  ) then
    alter table public.profiles
      add constraint profiles_handle_format_check
      check (
        handle is null or (
          handle = lower(handle)
          and char_length(handle) between 3 and 20
          and handle ~ '^[a-z0-9][a-z0-9._]*[a-z0-9]$'
          and position('..' in handle) = 0
        )
      );
  end if;

  if not exists (
    select 1
    from pg_constraint
    where conname = 'profiles_branch_length_check'
      and conrelid = 'public.profiles'::regclass
  ) then
    alter table public.profiles
      add constraint profiles_branch_length_check
      check (branch is null or char_length(trim(branch)) <= 80);
  end if;
end $$;

create unique index if not exists idx_profiles_handle_lower_unique
  on public.profiles (lower(handle))
  where handle is not null;

create index if not exists idx_profiles_verified_college_handle
  on public.profiles (college_normalized, handle)
  where verification_status = 'approved' and is_verified = true;

create index if not exists idx_profiles_verified_college_name
  on public.profiles (college_normalized, lower(name))
  where verification_status = 'approved' and is_verified = true;

-- 1.4 Student verification requests (ID photo + enrollment uniqueness per college)
create table if not exists public.verification_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  college_normalized text not null
    check (char_length(trim(college_normalized)) > 0),
  enrollment_raw text not null
    check (char_length(trim(enrollment_raw)) between 5 and 20),
  enrollment_normalized text not null
    check (
      char_length(enrollment_normalized) between 5 and 20
      and enrollment_normalized ~ '^[A-Z0-9/-]+$'
    ),
  id_card_path text not null
    check (char_length(trim(id_card_path)) between 10 and 300),
  status text not null default 'pending'
    check (status in ('pending', 'approved', 'rejected')),
  rejection_reason text
    check (
      rejection_reason is null
      or char_length(trim(rejection_reason)) between 3 and 200
    ),
  reviewed_by uuid references public.profiles(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  photo_purged_at timestamptz
);

create unique index if not exists idx_verification_unique_active_enrollment
  on public.verification_requests (college_normalized, enrollment_normalized)
  where status in ('pending', 'approved');

create unique index if not exists idx_verification_one_pending_per_user
  on public.verification_requests (user_id)
  where status = 'pending';

create index if not exists idx_verification_user_created
  on public.verification_requests (user_id, created_at desc);

create index if not exists idx_verification_status_created
  on public.verification_requests (status, created_at asc, id asc);

create index if not exists idx_verification_enrollment_lookup
  on public.verification_requests (college_normalized, enrollment_normalized);

alter table public.verification_requests enable row level security;

-- 1.5 Follow graph (pending / accepted / declined for 7-day cooldown)
create table if not exists public.follows (
  follower_id uuid not null references public.profiles(id) on delete cascade,
  following_id uuid not null references public.profiles(id) on delete cascade,
  status text not null default 'pending'
    check (status in ('pending', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  primary key (follower_id, following_id),
  check (follower_id <> following_id)
);

create index if not exists idx_follows_following_status_created
  on public.follows (following_id, status, created_at desc, follower_id);

create index if not exists idx_follows_follower_status_created
  on public.follows (follower_id, status, created_at desc, following_id);

create index if not exists idx_follows_follower_created
  on public.follows (follower_id, created_at desc);

alter table public.follows enable row level security;

-- 1.6 Internal search rate-limit log (no client access; SECURITY DEFINER only)
create table if not exists public.search_rate_limits (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

create index if not exists idx_search_rate_limits_user_time
  on public.search_rate_limits (user_id, created_at desc);

alter table public.search_rate_limits enable row level security;


-- ============================================================================
-- 2. FUNCTIONS (HELPERS, VERIFICATION, ADMIN, HANDLES, SEARCH, FOLLOW)
-- ============================================================================

-- 2.1 Admin & verification status helpers
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.admins a
    where a.user_id = auth.uid()
  );
$$;

create or replace function public.is_verified()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.verification_status = 'approved'
      and p.is_verified = true
  );
$$;

-- Internal helper: LIKE wildcard escaper (revoked from clients)
create or replace function public._escape_like(p_input text)
returns text
language sql
immutable
security definer
set search_path = public
as $$
  select replace(replace(replace(coalesce(p_input, ''), '\', '\\'), '%', '\%'), '_', '\_');
$$;

-- Internal helper: validates Bunkkerrs ID format & reserved words, returning error code or NULL
create or replace function public._validate_handle_code(p_handle text)
returns text
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_norm text := lower(trim(regexp_replace(coalesce(p_handle, ''), '^@+', '')));
begin
  if char_length(v_norm) < 3 or char_length(v_norm) > 20 then
    return 'handle_invalid';
  end if;

  if v_norm !~ '^[a-z0-9][a-z0-9._]*[a-z0-9]$' or position('..' in v_norm) > 0 then
    return 'handle_invalid';
  end if;

  if v_norm = any (array[
    'admin', 'admins', 'administrator', 'bunkkerrs', 'bunkkerr',
    'support', 'help', 'official', 'moderator', 'moderators', 'mod',
    'staff', 'team', 'null', 'undefined', 'system', 'root', 'owner',
    'verified', 'security', 'privacy', 'terms', 'about', 'api', 'auth',
    'login', 'signup', 'search', 'settings', 'profile', 'profiles',
    'anonymous', 'anon', 'everyone', 'here', 'me', 'you', 'test'
  ]) then
    return 'handle_invalid';
  end if;

  perform public.assert_clean_text(v_norm);
  return null;
exception
  when others then
    if position('phone_number' in lower(sqlerrm)) > 0 then
      return 'phone_number';
    end if;
    if position('disrespectful' in lower(sqlerrm)) > 0 then
      return 'disrespectful';
    end if;
    return 'handle_invalid';
end;
$$;

-- Internal helper: enforces verification before table-policy writes so clients get 'not_verified'
create or replace function public.enforce_verified_write()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is not null and not public.is_verified() then
    raise exception 'not_verified';
  end if;
  return new;
end;
$$;

-- 2.2 Verification RPCs (student)
create or replace function public.submit_verification(
  p_enrollment text,
  p_id_card_path text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_prof public.profiles%rowtype;
  v_college_norm text;
  v_domain text;
  v_college_name text;
  v_raw text := trim(coalesce(p_enrollment, ''));
  v_norm text;
  v_path text := trim(coalesce(p_id_card_path, ''));
  v_recent_count int;
  v_request_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select *
  into v_prof
  from public.profiles p
  where p.id = v_uid
  for update;

  if not found then
    raise exception 'profile_not_found';
  end if;

  if v_prof.verification_status = 'approved' and v_prof.is_verified = true then
    raise exception 'already_verified';
  end if;

  if v_prof.verification_status = 'pending' and exists (
    select 1
    from public.verification_requests vr
    where vr.user_id = v_uid
      and vr.status = 'pending'
  ) then
    raise exception 'already_pending';
  end if;

  v_college_norm := nullif(trim(coalesce(v_prof.college_normalized, '')), '');
  if v_college_norm is null then
    v_domain := lower(split_part(trim(coalesce(v_prof.email, '')), '@', 2));
    select cd.college_name
    into v_college_name
    from public.college_domains cd
    where cd.domain = v_domain
      and cd.is_active = true;

    if v_college_name is not null then
      v_college_norm := regexp_replace(lower(trim(v_college_name)), '\s+', ' ', 'g');
    else
      v_college_norm := nullif(
        regexp_replace(lower(trim(coalesce(v_prof.college, ''))), '\s+', ' ', 'g'),
        ''
      );
    end if;
  end if;

  if v_college_norm is null then
    raise exception 'college_not_supported';
  end if;

  -- Storage path must belong to caller's own uid folder and avoid traversal
  if char_length(v_path) < 40
     or char_length(v_path) > 300
     or position('..' in v_path) > 0
     or v_path !~* ('^' || v_uid::text || '/[A-Za-z0-9._-]+\.(jpg|jpeg|png|webp|heic)$') then
    raise exception 'invalid_id_card_path';
  end if;

  if char_length(v_raw) < 5 or char_length(v_raw) > 20 or v_raw !~ '^[A-Za-z0-9/\-\s]+$' then
    raise exception 'invalid_enrollment';
  end if;

  v_norm := regexp_replace(upper(v_raw), '\s+', '', 'g');
  if char_length(v_norm) < 5 or char_length(v_norm) > 20 or v_norm !~ '^[A-Z0-9/-]+$' then
    raise exception 'invalid_enrollment';
  end if;

  select count(*)::int
  into v_recent_count
  from public.verification_requests vr
  where vr.user_id = v_uid
    and vr.created_at >= now() - interval '24 hours';

  if v_recent_count >= 3 then
    raise exception 'rate_limited';
  end if;

  if exists (
    select 1
    from public.verification_requests vr
    where vr.college_normalized = v_college_norm
      and vr.enrollment_normalized = v_norm
      and vr.status in ('pending', 'approved')
  ) then
    raise exception 'enrollment_taken';
  end if;

  begin
    insert into public.verification_requests (
      user_id,
      college_normalized,
      enrollment_raw,
      enrollment_normalized,
      id_card_path,
      status
    )
    values (
      v_uid,
      v_college_norm,
      v_raw,
      v_norm,
      v_path,
      'pending'
    )
    returning id into v_request_id;
  exception
    when unique_violation then
      if exists (
        select 1
        from public.verification_requests vr
        where vr.user_id = v_uid
          and vr.status = 'pending'
      ) then
        raise exception 'already_pending';
      end if;
      raise exception 'enrollment_taken';
  end;

  update public.profiles
  set verification_status = 'pending',
      is_verified = false,
      rejection_reason = null,
      college_normalized = coalesce(college_normalized, v_college_norm)
  where id = v_uid;

  return v_request_id;
end;
$$;

create or replace function public.get_my_verification()
returns table (
  status text,
  rejection_reason text,
  submitted_at timestamptz,
  verified_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  return query
  select
    p.verification_status as status,
    coalesce(p.rejection_reason, latest.rejection_reason) as rejection_reason,
    latest.created_at as submitted_at,
    p.verified_at as verified_at
  from public.profiles p
  left join lateral (
    select vr.created_at, vr.rejection_reason
    from public.verification_requests vr
    where vr.user_id = p.id
    order by vr.created_at desc
    limit 1
  ) latest on true
  where p.id = v_uid;
end;
$$;

-- 2.3 Admin verification & 30-day photo purge RPCs
create or replace function public.admin_list_verifications(
  p_status text default 'pending',
  p_cursor timestamptz default null
)
returns table (
  id uuid,
  user_id uuid,
  name text,
  handle text,
  email text,
  college text,
  year text,
  branch text,
  enrollment_raw text,
  id_card_path text,
  status text,
  rejection_reason text,
  created_at timestamptz,
  reviewed_at timestamptz,
  duplicate_suspect boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_status text := coalesce(nullif(lower(trim(coalesce(p_status, ''))), ''), 'pending');
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_admin() then
    raise exception 'not_admin';
  end if;

  if v_status not in ('pending', 'approved', 'rejected', 'all') then
    raise exception 'invalid_status';
  end if;

  return query
  select
    vr.id,
    vr.user_id,
    p.name,
    p.handle,
    p.email,
    p.college,
    p.year,
    p.branch,
    vr.enrollment_raw,
    vr.id_card_path,
    vr.status,
    vr.rejection_reason,
    vr.created_at,
    vr.reviewed_at,
    exists (
      select 1
      from public.verification_requests dup
      where dup.id <> vr.id
        and dup.college_normalized = vr.college_normalized
        and dup.enrollment_normalized = vr.enrollment_normalized
    ) as duplicate_suspect
  from public.verification_requests vr
  join public.profiles p on p.id = vr.user_id
  where (v_status = 'all' or vr.status = v_status)
    and (p_cursor is null or vr.created_at > p_cursor)
  order by
    case when vr.status = 'pending' then 0 else 1 end asc,
    vr.created_at asc,
    vr.id asc
  limit 50;
end;
$$;

create or replace function public.admin_review_verification(
  p_request_id uuid,
  p_approve boolean,
  p_reason text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.verification_requests%rowtype;
  v_reason text := trim(coalesce(p_reason, ''));
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_admin() then
    raise exception 'not_admin';
  end if;

  select *
  into v_req
  from public.verification_requests vr
  where vr.id = p_request_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;

  if v_req.status <> 'pending' then
    raise exception 'already_reviewed';
  end if;

  if coalesce(p_approve, false) then
    update public.verification_requests
    set status = 'approved',
        rejection_reason = null,
        reviewed_by = v_uid,
        reviewed_at = now()
    where id = p_request_id;

    update public.profiles
    set verification_status = 'approved',
        is_verified = true,
        verified_at = now(),
        rejection_reason = null,
        college_normalized = coalesce(college_normalized, v_req.college_normalized)
    where id = v_req.user_id;
  else
    if char_length(v_reason) < 3 or char_length(v_reason) > 200 then
      raise exception 'invalid_reason';
    end if;

    update public.verification_requests
    set status = 'rejected',
        rejection_reason = v_reason,
        reviewed_by = v_uid,
        reviewed_at = now()
    where id = p_request_id;

    update public.profiles
    set verification_status = 'rejected',
        is_verified = false,
        rejection_reason = v_reason
    where id = v_req.user_id;
  end if;
end;
$$;

create or replace function public.admin_list_purgeable_photos()
returns table (
  id uuid,
  user_id uuid,
  name text,
  status text,
  id_card_path text,
  reviewed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_admin() then
    raise exception 'not_admin';
  end if;

  return query
  select
    vr.id,
    vr.user_id,
    p.name,
    vr.status,
    vr.id_card_path,
    vr.reviewed_at
  from public.verification_requests vr
  join public.profiles p on p.id = vr.user_id
  where vr.reviewed_at is not null
    and vr.reviewed_at <= now() - interval '30 days'
    and vr.photo_purged_at is null
    and vr.status in ('approved', 'rejected')
  order by vr.reviewed_at asc
  limit 200;
end;
$$;

create or replace function public.admin_mark_photo_purged(p_request_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_admin() then
    raise exception 'not_admin';
  end if;

  update public.verification_requests
  set photo_purged_at = now()
  where id = p_request_id
    and reviewed_at is not null
    and photo_purged_at is null;

  if not found then
    raise exception 'request_not_found';
  end if;
end;
$$;

-- 2.4 Bunkkerrs ID (Handle) RPCs
create or replace function public.check_handle_available(p_handle text)
returns table (
  available boolean,
  normalized text,
  reason text
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_norm text := lower(trim(regexp_replace(coalesce(p_handle, ''), '^@+', '')));
  v_err text;
  v_taken boolean;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  v_err := public._validate_handle_code(v_norm);
  if v_err is not null then
    return query select false, v_norm, v_err;
    return;
  end if;

  select exists (
    select 1
    from public.profiles p
    where p.handle is not null
      and lower(p.handle) = v_norm
      and p.id <> v_uid
  ) into v_taken;

  if v_taken then
    return query select false, v_norm, 'handle_taken'::text;
  else
    return query select true, v_norm, null::text;
  end if;
end;
$$;

create or replace function public.set_handle(p_handle text)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_norm text := lower(trim(regexp_replace(coalesce(p_handle, ''), '^@+', '')));
  v_err text;
  v_old_handle text;
  v_changed_at timestamptz;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  v_err := public._validate_handle_code(v_norm);
  if v_err is not null then
    raise exception '%', v_err;
  end if;

  select p.handle, p.handle_changed_at
  into v_old_handle, v_changed_at
  from public.profiles p
  where p.id = v_uid
  for update;

  if not found then
    raise exception 'profile_not_found';
  end if;

  if v_old_handle is not null and lower(v_old_handle) = v_norm then
    return v_norm;
  end if;

  -- First set is free; subsequent changes limited to once every 14 days
  if v_old_handle is not null
     and v_changed_at is not null
     and v_changed_at > now() - interval '14 days' then
    raise exception 'handle_cooldown';
  end if;

  if exists (
    select 1
    from public.profiles p
    where p.handle is not null
      and lower(p.handle) = v_norm
      and p.id <> v_uid
  ) then
    raise exception 'handle_taken';
  end if;

  begin
    update public.profiles
    set handle = v_norm,
        handle_changed_at = now()
    where id = v_uid;
  exception
    when unique_violation then
      raise exception 'handle_taken';
  end;

  return v_norm;
end;
$$;

create or replace function public.suggest_handles()
returns text[]
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_name text;
  v_clean text;
  v_parts text[];
  v_first text;
  v_last text;
  v_base text;
  v_candidates text[] := '{}';
  v_results text[] := '{}';
  v_cand text;
  v_suffix int := 1;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select p.name into v_name from public.profiles p where p.id = v_uid;
  v_clean := trim(regexp_replace(lower(coalesce(v_name, '')), '[^a-z0-9\s]+', '', 'g'));
  v_parts := regexp_split_to_array(v_clean, '\s+');
  v_first := coalesce(nullif(v_parts[1], ''), 'bunkker');
  v_last := case when array_length(v_parts, 1) >= 2 then nullif(v_parts[2], '') else null end;

  if char_length(v_first) < 3 then
    v_first := rpad(v_first, 3, 'x');
  end if;
  v_base := left(v_first, 14);

  if v_last is not null then
    v_candidates := array[
      left(v_first || '.' || v_last, 20),
      left(v_first || '_' || v_last, 20),
      left(v_first || left(v_last, 3), 20),
      left(v_base || '_01', 20),
      left(v_base || '.campus', 20),
      left(v_base || '_24', 20)
    ];
  else
    v_candidates := array[
      v_base,
      left(v_base || '_01', 20),
      left(v_base || '.campus', 20),
      left(v_base || '_24', 20),
      left(v_base || '_' || substr(replace(v_uid::text, '-', ''), 1, 3), 20)
    ];
  end if;

  foreach v_cand in array v_candidates loop
    exit when array_length(v_results, 1) >= 3;
    if v_cand is not null
       and not (v_cand = any (v_results))
       and public._validate_handle_code(v_cand) is null
       and not exists (
         select 1
         from public.profiles p
         where p.handle is not null and lower(p.handle) = v_cand
       ) then
      v_results := array_append(v_results, v_cand);
    end if;
  end loop;

  while coalesce(array_length(v_results, 1), 0) < 3 and v_suffix <= 200 loop
    v_cand := left(v_base, 15) || '_' || lpad(v_suffix::text, 2, '0');
    if not (v_cand = any (v_results))
       and public._validate_handle_code(v_cand) is null
       and not exists (
         select 1
         from public.profiles p
         where p.handle is not null and lower(p.handle) = v_cand
       ) then
      v_results := array_append(v_results, v_cand);
    end if;
    v_suffix := v_suffix + 1;
  end loop;

  return v_results;
end;
$$;

-- 2.5 Same-college approved student search (60 queries/minute rate-limited)
create or replace function public.search_users(p_query text)
returns table (
  id uuid,
  handle text,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  year text,
  branch text,
  is_verified boolean,
  follow_state text
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_college text;
  v_raw text := trim(coalesce(p_query, ''));
  v_handle_q text;
  v_name_q text;
  v_recent_calls int;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select count(*)::int
  into v_recent_calls
  from public.search_rate_limits s
  where s.user_id = v_uid
    and s.created_at >= now() - interval '1 minute';

  if v_recent_calls >= 60 then
    raise exception 'rate_limited';
  end if;

  insert into public.search_rate_limits (user_id) values (v_uid);

  delete from public.search_rate_limits
  where user_id = v_uid
    and created_at < now() - interval '5 minutes';

  if char_length(v_raw) = 0 then
    return;
  end if;

  select coalesce(
    nullif(trim(p.college_normalized), ''),
    nullif(regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g'), '')
  )
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  if v_my_college is null then
    return;
  end if;

  v_handle_q := public._escape_like(regexp_replace(lower(v_raw), '^@+', ''));
  v_name_q := public._escape_like(lower(v_raw));

  return query
  select
    p.id,
    p.handle,
    p.name,
    p.emoji_avatar,
    p.avatar_url,
    p.college,
    p.year,
    p.branch,
    (p.verification_status = 'approved' and p.is_verified = true) as is_verified,
    coalesce((
      select case
        when f.status = 'accepted' then 'following'
        when f.status = 'pending' then 'requested'
        else 'none'
      end
      from public.follows f
      where f.follower_id = v_uid
        and f.following_id = p.id
    ), 'none') as follow_state
  from public.profiles p
  where p.id <> v_uid
    and p.verification_status = 'approved'
    and p.is_verified = true
    and coalesce(
      nullif(trim(p.college_normalized), ''),
      regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')
    ) = v_my_college
    and not public.is_blocked_between(v_uid, p.id)
    and (
      (char_length(v_handle_q) > 0 and p.handle is not null and lower(p.handle) like v_handle_q || '%' escape '\')
      or lower(p.name) like '%' || v_name_q || '%' escape '\'
    )
  order by
    case when char_length(v_handle_q) > 0 and p.handle is not null and lower(p.handle) like v_handle_q || '%' escape '\' then 0 else 1 end asc,
    case when lower(p.name) like v_name_q || '%' escape '\' then 0 else 1 end asc,
    lower(p.name) asc,
    p.id asc
  limit 20;
end;
$$;

-- 2.6 Follow graph & public profile RPCs
create or replace function public.follow_user(p_id uuid)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_target public.profiles%rowtype;
  v_existing public.follows%rowtype;
  v_recent_count int;
  v_next_status text;
  v_responded_at timestamptz;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if p_id is null or p_id = v_uid then
    raise exception 'invalid_target';
  end if;

  if public.is_blocked_between(v_uid, p_id) then
    raise exception 'blocked';
  end if;

  select *
  into v_target
  from public.profiles p
  where p.id = p_id;

  if not found or v_target.verification_status <> 'approved' or not v_target.is_verified then
    raise exception 'not_verified';
  end if;

  select *
  into v_existing
  from public.follows f
  where f.follower_id = v_uid
    and f.following_id = p_id
  for update;

  if found then
    if v_existing.status = 'accepted' then
      return 'accepted';
    end if;
    if v_existing.status = 'pending' then
      return 'pending';
    end if;
    if v_existing.status = 'declined'
       and coalesce(v_existing.responded_at, v_existing.created_at) > now() - interval '7 days' then
      raise exception 'request_cooldown';
    end if;
  end if;

  select count(*)::int
  into v_recent_count
  from public.follows f
  where f.follower_id = v_uid
    and f.created_at >= now() - interval '24 hours'
    and f.following_id <> p_id;

  if v_recent_count >= 50 then
    raise exception 'rate_limited';
  end if;

  v_next_status := case
    when coalesce(v_target.require_follow_approval, false) then 'pending'
    else 'accepted'
  end;
  v_responded_at := case when v_next_status = 'accepted' then now() else null end;

  insert into public.follows (follower_id, following_id, status, created_at, responded_at)
  values (v_uid, p_id, v_next_status, now(), v_responded_at)
  on conflict (follower_id, following_id) do update
    set status = excluded.status,
        created_at = excluded.created_at,
        responded_at = excluded.responded_at;

  return v_next_status;
end;
$$;

create or replace function public.cancel_follow_request(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  delete from public.follows f
  where f.follower_id = v_uid
    and f.following_id = p_id
    and f.status = 'pending';
end;
$$;

create or replace function public.unfollow_user(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  -- Intentionally ignores 'declined' rows so cooldown cannot be bypassed
  delete from public.follows f
  where f.follower_id = v_uid
    and f.following_id = p_id
    and f.status in ('accepted', 'pending');
end;
$$;

create or replace function public.respond_follow_request(
  p_id uuid,
  p_accept boolean
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_row public.follows%rowtype;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if p_id is null or p_id = v_uid then
    raise exception 'invalid_target';
  end if;

  if public.is_blocked_between(v_uid, p_id) then
    raise exception 'blocked';
  end if;

  select *
  into v_row
  from public.follows f
  where f.follower_id = p_id
    and f.following_id = v_uid
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;

  if v_row.status <> 'pending' then
    if v_row.status = 'accepted' and coalesce(p_accept, false) then
      return 'accepted';
    end if;
    raise exception 'already_responded';
  end if;

  if coalesce(p_accept, false) then
    update public.follows
    set status = 'accepted',
        responded_at = now()
    where follower_id = p_id
      and following_id = v_uid;
    return 'accepted';
  else
    update public.follows
    set status = 'declined',
        responded_at = now()
    where follower_id = p_id
      and following_id = v_uid;
    return 'declined';
  end if;
end;
$$;

create or replace function public.remove_follower(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  delete from public.follows f
  where f.follower_id = p_id
    and f.following_id = v_uid
    and f.status in ('accepted', 'pending');
end;
$$;

create or replace function public.set_follow_approval(p_required boolean)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_val boolean := coalesce(p_required, false);
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  update public.profiles
  set require_follow_approval = v_val
  where id = v_uid;

  return v_val;
end;
$$;

create or replace function public.get_public_profile(p_id uuid)
returns table (
  id uuid,
  name text,
  handle text,
  emoji_avatar text,
  avatar_url text,
  college text,
  year text,
  branch text,
  bio text,
  interests text[],
  is_verified boolean,
  followers_count int,
  following_count int,
  my_follow_state text,
  follows_me boolean,
  is_buddy boolean,
  mutual_followers jsonb
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_college text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_id <> v_uid and public.is_blocked_between(v_uid, p_id) then
    return;
  end if;

  select coalesce(
    nullif(trim(p.college_normalized), ''),
    nullif(regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g'), '')
  )
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  return query
  select
    t.id,
    t.name,
    t.handle,
    t.emoji_avatar,
    t.avatar_url,
    t.college,
    t.year,
    t.branch,
    t.bio,
    t.interests,
    (t.verification_status = 'approved' and t.is_verified = true) as is_verified,
    coalesce((
      select count(*)::int
      from public.follows f
      join public.profiles fp on fp.id = f.follower_id
      where f.following_id = t.id
        and f.status = 'accepted'
        and fp.verification_status = 'approved'
        and fp.is_verified = true
        and not public.is_blocked_between(v_uid, fp.id)
    ), 0) as followers_count,
    coalesce((
      select count(*)::int
      from public.follows f
      join public.profiles fp on fp.id = f.following_id
      where f.follower_id = t.id
        and f.status = 'accepted'
        and fp.verification_status = 'approved'
        and fp.is_verified = true
        and not public.is_blocked_between(v_uid, fp.id)
    ), 0) as following_count,
    case
      when t.id = v_uid then 'self'
      else coalesce((
        select case
          when f.status = 'accepted' then 'following'
          when f.status = 'pending' then 'requested'
          else 'none'
        end
        from public.follows f
        where f.follower_id = v_uid
          and f.following_id = t.id
      ), 'none')
    end as my_follow_state,
    case
      when t.id = v_uid then false
      else exists (
        select 1
        from public.follows f
        where f.follower_id = t.id
          and f.following_id = v_uid
          and f.status = 'accepted'
      )
    end as follows_me,
    case
      when t.id = v_uid then false
      else exists (
        select 1
        from public.buddy_requests br
        where br.status = 'accepted'
          and (
            (br.sender_id = v_uid and br.receiver_id = t.id)
            or (br.sender_id = t.id and br.receiver_id = v_uid)
          )
      )
    end as is_buddy,
    case
      when t.id = v_uid then '[]'::jsonb
      else coalesce((
        select jsonb_agg(sub.obj)
        from (
          select jsonb_build_object(
            'id', mp.id,
            'name', mp.name,
            'handle', mp.handle,
            'emoji_avatar', mp.emoji_avatar,
            'avatar_url', mp.avatar_url
          ) as obj
          from public.follows f1
          join public.follows f2
            on f2.follower_id = f1.following_id
           and f2.following_id = t.id
           and f2.status = 'accepted'
          join public.profiles mp on mp.id = f1.following_id
          where f1.follower_id = v_uid
            and f1.status = 'accepted'
            and mp.verification_status = 'approved'
            and mp.is_verified = true
            and not public.is_blocked_between(v_uid, mp.id)
          order by lower(mp.name) asc
          limit 3
        ) sub
      ), '[]'::jsonb)
    end as mutual_followers
  from public.profiles t
  where t.id = p_id
    and (
      t.id = v_uid
      or (
        t.verification_status = 'approved'
        and t.is_verified = true
        and v_my_college is not null
        and coalesce(
          nullif(trim(t.college_normalized), ''),
          regexp_replace(lower(trim(t.college)), '\s+', ' ', 'g')
        ) = v_my_college
      )
    );
end;
$$;

create or replace function public.get_followers(
  p_id uuid,
  p_cursor timestamptz default null
)
returns table (
  id uuid,
  handle text,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  year text,
  branch text,
  is_verified boolean,
  my_follow_state text,
  followed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_college text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_id <> v_uid and public.is_blocked_between(v_uid, p_id) then
    return;
  end if;

  select coalesce(
    nullif(trim(p.college_normalized), ''),
    nullif(regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g'), '')
  )
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  if p_id <> v_uid and not exists (
    select 1
    from public.profiles tp
    where tp.id = p_id
      and tp.verification_status = 'approved'
      and tp.is_verified = true
      and v_my_college is not null
      and coalesce(
        nullif(trim(tp.college_normalized), ''),
        regexp_replace(lower(trim(tp.college)), '\s+', ' ', 'g')
      ) = v_my_college
  ) then
    return;
  end if;

  return query
  select
    p.id,
    p.handle,
    p.name,
    p.emoji_avatar,
    p.avatar_url,
    p.college,
    p.year,
    p.branch,
    (p.verification_status = 'approved' and p.is_verified = true) as is_verified,
    case
      when p.id = v_uid then 'self'
      else coalesce((
        select case
          when f2.status = 'accepted' then 'following'
          when f2.status = 'pending' then 'requested'
          else 'none'
        end
        from public.follows f2
        where f2.follower_id = v_uid
          and f2.following_id = p.id
      ), 'none')
    end as my_follow_state,
    f.created_at as followed_at
  from public.follows f
  join public.profiles p on p.id = f.follower_id
  where f.following_id = p_id
    and f.status = 'accepted'
    and p.verification_status = 'approved'
    and p.is_verified = true
    and not public.is_blocked_between(v_uid, p.id)
    and (p_cursor is null or f.created_at < p_cursor)
  order by f.created_at desc, p.id asc
  limit 30;
end;
$$;

create or replace function public.get_following(
  p_id uuid,
  p_cursor timestamptz default null
)
returns table (
  id uuid,
  handle text,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  year text,
  branch text,
  is_verified boolean,
  my_follow_state text,
  followed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_college text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_id <> v_uid and public.is_blocked_between(v_uid, p_id) then
    return;
  end if;

  select coalesce(
    nullif(trim(p.college_normalized), ''),
    nullif(regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g'), '')
  )
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  if p_id <> v_uid and not exists (
    select 1
    from public.profiles tp
    where tp.id = p_id
      and tp.verification_status = 'approved'
      and tp.is_verified = true
      and v_my_college is not null
      and coalesce(
        nullif(trim(tp.college_normalized), ''),
        regexp_replace(lower(trim(tp.college)), '\s+', ' ', 'g')
      ) = v_my_college
  ) then
    return;
  end if;

  return query
  select
    p.id,
    p.handle,
    p.name,
    p.emoji_avatar,
    p.avatar_url,
    p.college,
    p.year,
    p.branch,
    (p.verification_status = 'approved' and p.is_verified = true) as is_verified,
    case
      when p.id = v_uid then 'self'
      else coalesce((
        select case
          when f2.status = 'accepted' then 'following'
          when f2.status = 'pending' then 'requested'
          else 'none'
        end
        from public.follows f2
        where f2.follower_id = v_uid
          and f2.following_id = p.id
      ), 'none')
    end as my_follow_state,
    f.created_at as followed_at
  from public.follows f
  join public.profiles p on p.id = f.following_id
  where f.follower_id = p_id
    and f.status = 'accepted'
    and p.verification_status = 'approved'
    and p.is_verified = true
    and not public.is_blocked_between(v_uid, p.id)
    and (p_cursor is null or f.created_at < p_cursor)
  order by f.created_at desc, p.id asc
  limit 30;
end;
$$;

create or replace function public.get_follow_requests()
returns table (
  follower_id uuid,
  handle text,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  year text,
  branch text,
  is_verified boolean,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  return query
  select
    f.follower_id,
    p.handle,
    p.name,
    p.emoji_avatar,
    p.avatar_url,
    p.college,
    p.year,
    p.branch,
    (p.verification_status = 'approved' and p.is_verified = true) as is_verified,
    f.created_at
  from public.follows f
  join public.profiles p on p.id = f.follower_id
  where f.following_id = v_uid
    and f.status = 'pending'
    and not public.is_blocked_between(v_uid, f.follower_id)
  order by f.created_at desc
  limit 50;
end;
$$;

-- 2.7 Safe cross-user profile lookup helpers (so clients never SELECT other users' email)
create or replace function public.get_public_profiles_by_ids(p_ids uuid[])
returns table (
  id uuid,
  handle text,
  name text,
  college text,
  year text,
  branch text,
  gender text,
  bio text,
  emoji_avatar text,
  avatar_url text,
  is_verified boolean,
  interests text[]
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if p_ids is null or coalesce(array_length(p_ids, 1), 0) = 0 then
    return;
  end if;

  return query
  select
    p.id,
    p.handle,
    p.name,
    p.college,
    p.year,
    p.branch,
    p.gender,
    p.bio,
    p.emoji_avatar,
    p.avatar_url,
    (p.verification_status = 'approved' and p.is_verified = true) as is_verified,
    p.interests
  from public.profiles p
  where p.id = any (p_ids)
    and (p.id = v_uid or not public.is_blocked_between(v_uid, p.id))
  limit 100;
end;
$$;

create or replace function public.get_daily_plan_matches(p_plan_type text)
returns table (
  id uuid,
  handle text,
  name text,
  college text,
  year text,
  branch text,
  gender text,
  bio text,
  emoji_avatar text,
  avatar_url text,
  is_verified boolean,
  interests text[],
  plan_type text,
  plan_note text
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  return query
  select
    p.id,
    p.handle,
    p.name,
    p.college,
    p.year,
    p.branch,
    p.gender,
    p.bio,
    p.emoji_avatar,
    p.avatar_url,
    (p.verification_status = 'approved' and p.is_verified = true) as is_verified,
    p.interests,
    dp.plan_type,
    dp.note as plan_note
  from public.daily_plans dp
  join public.profiles p on p.id = dp.user_id
  where dp.plan_date = current_date
    and dp.plan_type = p_plan_type
    and dp.user_id <> v_uid
    and not public.is_blocked_between(v_uid, dp.user_id)
  order by dp.created_at desc
  limit 100;
end;
$$;


-- ============================================================================
-- 3. RLS, COLUMN GRANTS, PRIVATE STORAGE BUCKET & REALTIME
-- ============================================================================

-- 3.1 RLS policies for new tables
drop policy if exists "Authenticated read active college domains" on public.college_domains;
create policy "Authenticated read active college domains"
  on public.college_domains for select
  using (auth.uid() is not null and is_active = true);

drop policy if exists "Admins check own admin row" on public.admins;
create policy "Admins check own admin row"
  on public.admins for select
  using (auth.uid() = user_id);

drop policy if exists "Owners and admins read verification requests" on public.verification_requests;
create policy "Owners and admins read verification requests"
  on public.verification_requests for select
  using (auth.uid() = user_id or public.is_admin());

drop policy if exists "Users read own follow rows" on public.follows;
create policy "Users read own follow rows"
  on public.follows for select
  using (auth.uid() = follower_id or auth.uid() = following_id);

-- 3.2 Lock down table privileges & enforce column-level UPDATE grants on profiles
revoke all on public.college_domains from public, anon, authenticated;
grant select (domain, college_name, is_active) on public.college_domains to authenticated;

revoke all on public.admins from public, anon, authenticated;
revoke all on public.search_rate_limits from public, anon, authenticated;

revoke all on public.verification_requests from public, anon, authenticated;
grant select (id, user_id, college_normalized, status, rejection_reason, created_at, reviewed_at)
  on public.verification_requests to authenticated;

revoke all on public.follows from public, anon, authenticated;
grant select on public.follows to authenticated;

-- Users can ONLY read their own profile via RLS (see Block 4) and update ONLY safe profile fields.
-- Verification status, is_verified, handle, college, email & follow approval are function-only writes.
revoke insert, update, delete on public.profiles from public, anon, authenticated;
revoke select on public.profiles from public, anon;
grant select on public.profiles to authenticated;
grant update (name, year, gender, bio, emoji_avatar, interests, avatar_url, branch)
  on public.profiles to authenticated;

-- 3.3 Function execute privileges: revoke all from public/anon; grant only to authenticated
revoke all on function public._escape_like(text) from public, anon, authenticated;
revoke all on function public._validate_handle_code(text) from public, anon, authenticated;
revoke all on function public.enforce_verified_write() from public, anon, authenticated;

revoke all on function public.is_admin() from public, anon;
revoke all on function public.is_verified() from public, anon;
revoke all on function public.submit_verification(text, text) from public, anon;
revoke all on function public.get_my_verification() from public, anon;
revoke all on function public.admin_list_verifications(text, timestamptz) from public, anon;
revoke all on function public.admin_review_verification(uuid, boolean, text) from public, anon;
revoke all on function public.admin_list_purgeable_photos() from public, anon;
revoke all on function public.admin_mark_photo_purged(uuid) from public, anon;
revoke all on function public.check_handle_available(text) from public, anon;
revoke all on function public.set_handle(text) from public, anon;
revoke all on function public.suggest_handles() from public, anon;
revoke all on function public.search_users(text) from public, anon;
revoke all on function public.follow_user(uuid) from public, anon;
revoke all on function public.cancel_follow_request(uuid) from public, anon;
revoke all on function public.unfollow_user(uuid) from public, anon;
revoke all on function public.respond_follow_request(uuid, boolean) from public, anon;
revoke all on function public.remove_follower(uuid) from public, anon;
revoke all on function public.set_follow_approval(boolean) from public, anon;
revoke all on function public.get_public_profile(uuid) from public, anon;
revoke all on function public.get_followers(uuid, timestamptz) from public, anon;
revoke all on function public.get_following(uuid, timestamptz) from public, anon;
revoke all on function public.get_follow_requests() from public, anon;
revoke all on function public.get_public_profiles_by_ids(uuid[]) from public, anon;
revoke all on function public.get_daily_plan_matches(text) from public, anon;

grant execute on function public.is_admin() to authenticated;
grant execute on function public.is_verified() to authenticated;
grant execute on function public.submit_verification(text, text) to authenticated;
grant execute on function public.get_my_verification() to authenticated;
grant execute on function public.admin_list_verifications(text, timestamptz) to authenticated;
grant execute on function public.admin_review_verification(uuid, boolean, text) to authenticated;
grant execute on function public.admin_list_purgeable_photos() to authenticated;
grant execute on function public.admin_mark_photo_purged(uuid) to authenticated;
grant execute on function public.check_handle_available(text) to authenticated;
grant execute on function public.set_handle(text) to authenticated;
grant execute on function public.suggest_handles() to authenticated;
grant execute on function public.search_users(text) to authenticated;
grant execute on function public.follow_user(uuid) to authenticated;
grant execute on function public.cancel_follow_request(uuid) to authenticated;
grant execute on function public.unfollow_user(uuid) to authenticated;
grant execute on function public.respond_follow_request(uuid, boolean) to authenticated;
grant execute on function public.remove_follower(uuid) to authenticated;
grant execute on function public.set_follow_approval(boolean) to authenticated;
grant execute on function public.get_public_profile(uuid) to authenticated;
grant execute on function public.get_followers(uuid, timestamptz) to authenticated;
grant execute on function public.get_following(uuid, timestamptz) to authenticated;
grant execute on function public.get_follow_requests() to authenticated;
grant execute on function public.get_public_profiles_by_ids(uuid[]) to authenticated;
grant execute on function public.get_daily_plan_matches(text) to authenticated;

-- 3.4 Private Storage Bucket 'id-cards' (5 MB max, image MIME types only)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'id-cards',
  'id-cards',
  false,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Users upload own id card photo" on storage.objects;
create policy "Users upload own id card photo"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'id-cards'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

drop policy if exists "Owners and admins read id card photos" on storage.objects;
create policy "Owners and admins read id card photos"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'id-cards'
    and (
      (storage.foldername(name))[1] = auth.uid()::text
      or public.is_admin()
    )
  );

-- Only admins may remove purged ID card photos (>30 days maintenance)
drop policy if exists "Admins delete purged id card photos" on storage.objects;
create policy "Admins delete purged id card photos"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'id-cards'
    and public.is_admin()
  );

-- 3.5 Idempotent Realtime publications for follows & profiles
do $$
begin
  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'follows'
  ) then
    alter publication supabase_realtime add table public.follows;
  end if;

  if not exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'profiles'
  ) then
    alter publication supabase_realtime add table public.profiles;
  end if;
end $$;


-- ============================================================================
-- 4. CHANGES TO EXISTING FUNCTIONS
-- ============================================================================
-- Every modification to pre-existing functions, triggers & policies is isolated
-- here with comments explaining what changed so you can review it separately.
-- ============================================================================

-- CHANGE 1: handle_new_auth_user()
-- What changed:
--   * Allows BOTH college emails (if active in public.college_domains) AND normal
--     personal emails (Gmail, Outlook, etc.) using the college entered at signup.
--   * Computes college & college_normalized cleanly into profiles.
--   * Sets verification_status = 'unverified', is_verified = false, handle = null.
--   * Sets require_follow_approval = true when gender is 'Female', false otherwise.
create or replace function public.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_domain text := lower(split_part(trim(coalesce(new.email, '')), '@', 2));
  v_college_name text;
  v_input_college text := nullif(
    regexp_replace(trim(coalesce(new.raw_user_meta_data->>'college', '')), '\s+', ' ', 'g'),
    ''
  );
  v_gender text := nullif(trim(coalesce(new.raw_user_meta_data->>'gender', '')), '');
  v_name text := coalesce(
    nullif(trim(coalesce(new.raw_user_meta_data->>'name', '')), ''),
    split_part(coalesce(new.email, ''), '@', 1)
  );
begin
  if v_domain <> '' then
    select cd.college_name
    into v_college_name
    from public.college_domains cd
    where cd.domain = v_domain
      and cd.is_active = true;
  end if;

  -- Normal/personal emails (Gmail, Outlook, etc.) fall back to the college name
  -- entered during signup so college_domains is completely optional.
  v_college_name := coalesce(v_college_name, v_input_college, 'Campus Student');

  insert into public.profiles (
    id,
    name,
    email,
    college,
    college_normalized,
    year,
    gender,
    verification_status,
    is_verified,
    handle,
    require_follow_approval
  )
  values (
    new.id,
    v_name,
    coalesce(new.email, ''),
    v_college_name,
    regexp_replace(lower(trim(v_college_name)), '\s+', ' ', 'g'),
    coalesce(nullif(trim(coalesce(new.raw_user_meta_data->>'year', '')), ''), '1st'),
    v_gender,
    'unverified',
    false,
    null,
    (lower(coalesce(v_gender, '')) = 'female')
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

-- CHANGE 2: Existing core write RPCs from schema.sql
-- What changed:
--   * Added `if not public.is_verified() then raise exception 'not_verified'; end if;`
--     at the start of save_daily_plan, register_for_event, cancel_event_registration,
--     get_or_create_conversation, complete_daily_quest, and toggle_jam_join.

create or replace function public.save_daily_plan(p_plan_type text, p_note text default null)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_streak int := 1;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;

  insert into public.daily_plans (user_id, plan_date, plan_type, note)
  values (v_uid, current_date, p_plan_type, nullif(trim(coalesce(p_note, '')), ''))
  on conflict (user_id, plan_date) do update
    set plan_type = excluded.plan_type,
        note = excluded.note;

  update public.profiles
  set streak_days = case
        when last_plan_date = current_date then streak_days
        when last_plan_date = current_date - 1 then streak_days + 1
        else 1
      end,
      last_plan_date = current_date
  where id = v_uid
  returning streak_days into v_streak;

  return coalesce(v_streak, 1);
end;
$$;

create or replace function public.register_for_event(p_event_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_girls_only boolean;
  v_gender text;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;

  select is_girls_only into v_girls_only from public.events where id = p_event_id;
  if v_girls_only is null then raise exception 'Event not found'; end if;

  if v_girls_only then
    select gender into v_gender from public.profiles where id = v_uid;
    if lower(coalesce(v_gender, '')) <> 'female' then
      raise exception 'Girls-only event restriction';
    end if;
  end if;

  insert into public.event_registrations (event_id, user_id)
  values (p_event_id, v_uid)
  on conflict do nothing;

  if found then
    update public.events
    set registered_count = registered_count + 1
    where id = p_event_id;
  end if;
end;
$$;

create or replace function public.cancel_event_registration(p_event_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;

  delete from public.event_registrations
  where event_id = p_event_id and user_id = v_uid;

  if found then
    update public.events
    set registered_count = greatest(0, registered_count - 1)
    where id = p_event_id;
  end if;
end;
$$;

create or replace function public.get_or_create_conversation(p_other_user_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_a uuid;
  v_b uuid;
  v_conv_id uuid;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;
  if v_uid = p_other_user_id then raise exception 'Cannot chat with self'; end if;

  if exists (
    select 1 from public.blocked_users b
    where (b.blocker_id = v_uid and b.blocked_id = p_other_user_id)
       or (b.blocker_id = p_other_user_id and b.blocked_id = v_uid)
  ) then
    raise exception 'Blocked user restriction';
  end if;

  if v_uid < p_other_user_id then
    v_a := v_uid; v_b := p_other_user_id;
  else
    v_a := p_other_user_id; v_b := v_uid;
  end if;

  select id into v_conv_id from public.conversations
  where user_a = v_a and user_b = v_b;

  if v_conv_id is null then
    insert into public.conversations (user_a, user_b)
    values (v_a, v_b)
    on conflict (user_a, user_b) do update set user_a = excluded.user_a
    returning id into v_conv_id;
  end if;

  return v_conv_id;
end;
$$;

create or replace function public.complete_daily_quest()
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_bonus int;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;

  update public.profiles
  set bonus_streak_days = case
        when last_quest_date = current_date then bonus_streak_days
        else bonus_streak_days + 1
      end,
      last_quest_date = current_date
  where id = v_uid
  returning bonus_streak_days into v_bonus;

  return coalesce(v_bonus, 0);
end;
$$;

create or replace function public.toggle_jam_join(p_jam_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_avatar text;
  v_joined boolean;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;

  select emoji_avatar into v_avatar from public.profiles where id = v_uid;

  if exists (select 1 from public.jam_participants where jam_id = p_jam_id and user_id = v_uid) then
    delete from public.jam_participants where jam_id = p_jam_id and user_id = v_uid;
    update public.open_jams
    set spots_left = spots_left + 1,
        participant_avatars = array_remove(participant_avatars, coalesce(v_avatar, '😎'))
    where id = p_jam_id;
    v_joined := false;
  else
    insert into public.jam_participants (jam_id, user_id) values (p_jam_id, v_uid);
    update public.open_jams
    set spots_left = greatest(0, spots_left - 1),
        participant_avatars = array_append(participant_avatars, coalesce(v_avatar, '😎'))
    where id = p_jam_id;
    v_joined := true;
  end if;

  return v_joined;
end;
$$;

-- CHANGE 3: Existing "Ask a Senior" write RPCs from senior_feature.sql
-- What changed:
--   * Added `if not public.is_verified() then raise exception 'not_verified'; end if;`
--     to send_mentor_request, respond_mentor_request, apply_as_mentor,
--     update_mentor_availability, post_question, post_answer, and toggle_vote.
--   * Read-only functions (get_seniors, get_senior, get_questions, get_answers,
--     get_my_requests) intentionally left unlocked so unverified users can browse.

create or replace function public.send_mentor_request(
  p_mentor uuid,
  p_message text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_message text := trim(coalesce(p_message, ''));
  v_recent_count int;
  v_request_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if p_mentor is null or p_mentor = v_uid then
    raise exception 'invalid_target';
  end if;

  if public.is_blocked_between(v_uid, p_mentor) then
    raise exception 'blocked';
  end if;

  if not exists (
    select 1
    from public.mentor_profiles mp
    where mp.user_id = p_mentor
      and mp.status = 'approved'
  ) then
    raise exception 'not_a_mentor';
  end if;

  if char_length(v_message) < 1 or char_length(v_message) > 150 then
    raise exception 'invalid_message';
  end if;

  perform public.assert_clean_text(v_message);

  select count(*)::int
  into v_recent_count
  from public.mentor_requests mr
  where mr.junior_id = v_uid
    and mr.created_at >= now() - interval '24 hours';

  if v_recent_count >= 5 then
    raise exception 'rate_limited';
  end if;

  insert into public.mentor_requests (junior_id, mentor_id, message)
  values (v_uid, p_mentor, v_message)
  returning id into v_request_id;

  return v_request_id;
end;
$$;

create or replace function public.respond_mentor_request(
  p_id uuid,
  p_accept boolean
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_req public.mentor_requests%rowtype;
  v_a uuid;
  v_b uuid;
  v_conv_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  select *
  into v_req
  from public.mentor_requests
  where id = p_id
  for update;

  if not found then
    raise exception 'request_not_found';
  end if;

  if v_req.mentor_id <> v_uid then
    raise exception 'not_authorized';
  end if;

  if v_req.status <> 'pending' then
    if v_req.status = 'accepted' and p_accept then
      return v_req.conversation_id;
    end if;
    raise exception 'already_responded';
  end if;

  if public.is_blocked_between(v_req.junior_id, v_req.mentor_id) then
    raise exception 'blocked';
  end if;

  if p_accept then
    if v_req.junior_id < v_req.mentor_id then
      v_a := v_req.junior_id;
      v_b := v_req.mentor_id;
    else
      v_a := v_req.mentor_id;
      v_b := v_req.junior_id;
    end if;

    select c.id
    into v_conv_id
    from public.conversations c
    where c.user_a = v_a
      and c.user_b = v_b;

    if v_conv_id is null then
      insert into public.conversations (user_a, user_b)
      values (v_a, v_b)
      on conflict (user_a, user_b) do update set user_a = excluded.user_a
      returning id into v_conv_id;
    end if;

    update public.mentor_requests
    set status = 'accepted',
        conversation_id = v_conv_id,
        responded_at = now()
    where id = p_id;

    return v_conv_id;
  else
    update public.mentor_requests
    set status = 'declined',
        responded_at = now()
    where id = p_id;

    return null;
  end if;
end;
$$;

create or replace function public.apply_as_mentor(
  p_branch text,
  p_topics text[],
  p_bio text,
  p_availability text
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_year text;
  v_branch text := trim(coalesce(p_branch, ''));
  v_bio text := trim(coalesce(p_bio, ''));
  v_avail text := trim(coalesce(p_availability, ''));
  v_status text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  select p.year into v_year from public.profiles p where p.id = v_uid;
  if lower(trim(coalesce(v_year, ''))) not in ('3rd', '4th', 'alumni') then
    raise exception 'not_eligible';
  end if;

  if char_length(v_branch) < 1 or char_length(v_branch) > 60 then
    raise exception 'invalid_branch';
  end if;
  if char_length(v_bio) < 1 or char_length(v_bio) > 150 then
    raise exception 'invalid_bio';
  end if;
  if char_length(v_avail) < 1 or char_length(v_avail) > 60 then
    raise exception 'invalid_availability';
  end if;
  if coalesce(array_length(p_topics, 1), 0) not between 1 and 4 then
    raise exception 'invalid_topics';
  end if;

  perform public.assert_clean_text(v_bio);
  perform public.assert_clean_text(v_branch);
  perform public.assert_clean_text(v_avail);

  insert into public.mentor_profiles (
    user_id,
    branch,
    topics,
    bio,
    availability,
    status
  )
  values (
    v_uid,
    v_branch,
    p_topics,
    v_bio,
    v_avail,
    'pending'
  )
  on conflict (user_id) do update
    set branch = excluded.branch,
        topics = excluded.topics,
        bio = excluded.bio,
        availability = excluded.availability,
        status = case
          when public.mentor_profiles.status = 'approved' then 'approved'
          else 'pending'
        end
  returning status into v_status;

  return v_status;
end;
$$;

create or replace function public.update_mentor_availability(
  p_available_now boolean,
  p_availability text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_avail text := nullif(trim(coalesce(p_availability, '')), '');
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if v_avail is not null then
    if char_length(v_avail) > 60 then
      raise exception 'invalid_availability';
    end if;
    perform public.assert_clean_text(v_avail);
  end if;

  update public.mentor_profiles
  set is_available_now = coalesce(p_available_now, false),
      availability = coalesce(v_avail, availability)
  where user_id = v_uid
    and status = 'approved';

  if not found then
    raise exception 'not_a_mentor';
  end if;
end;
$$;

create or replace function public.post_question(
  p_topic text,
  p_title text,
  p_body text default ''
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_title text := trim(coalesce(p_title, ''));
  v_body text := trim(coalesce(p_body, ''));
  v_recent_count int;
  v_question_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if char_length(v_title) < 5 or char_length(v_title) > 80 then
    raise exception 'invalid_title';
  end if;
  if char_length(v_body) > 400 then
    raise exception 'invalid_body';
  end if;

  perform public.assert_clean_text(v_title);
  perform public.assert_clean_text(v_body);

  select count(*)::int
  into v_recent_count
  from public.questions q
  where q.author_id = v_uid
    and q.created_at >= now() - interval '24 hours';

  if v_recent_count >= 5 then
    raise exception 'rate_limited';
  end if;

  insert into public.questions (author_id, topic, title, body)
  values (v_uid, p_topic, v_title, v_body)
  returning id into v_question_id;

  return v_question_id;
end;
$$;

create or replace function public.post_answer(
  p_question uuid,
  p_body text
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_body text := trim(coalesce(p_body, ''));
  v_question_author uuid;
  v_answer_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if not exists (
    select 1
    from public.mentor_profiles mp
    where mp.user_id = v_uid
      and mp.status = 'approved'
  ) then
    raise exception 'not_a_mentor';
  end if;

  select q.author_id
  into v_question_author
  from public.questions q
  where q.id = p_question
    and q.is_hidden = false;

  if v_question_author is null then
    raise exception 'question_not_found';
  end if;

  if public.is_blocked_between(v_uid, v_question_author) then
    raise exception 'blocked';
  end if;

  if char_length(v_body) < 1 or char_length(v_body) > 1000 then
    raise exception 'invalid_body';
  end if;

  perform public.assert_clean_text(v_body);

  insert into public.answers (question_id, author_id, body)
  values (p_question, v_uid, v_body)
  returning id into v_answer_id;

  return v_answer_id;
end;
$$;

create or replace function public.toggle_vote(
  p_type text,
  p_id uuid
)
returns table (
  upvotes_count int,
  is_upvoted boolean
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_author uuid;
  v_now_upvoted boolean;
  v_count int;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if p_type = 'question' then
    select q.author_id
    into v_author
    from public.questions q
    where q.id = p_id and q.is_hidden = false;

    if v_author is null then
      raise exception 'question_not_found';
    end if;
    if public.is_blocked_between(v_uid, v_author) then
      raise exception 'blocked';
    end if;

    delete from public.question_votes
    where user_id = v_uid and question_id = p_id;

    if found then
      v_now_upvoted := false;
    else
      insert into public.question_votes (user_id, question_id)
      values (v_uid, p_id)
      on conflict do nothing;
      v_now_upvoted := true;
    end if;

    select count(*)::int
    into v_count
    from public.question_votes
    where question_id = p_id;

    return query select v_count, v_now_upvoted;
  elsif p_type = 'answer' then
    select a.author_id
    into v_author
    from public.answers a
    where a.id = p_id and a.is_hidden = false;

    if v_author is null then
      raise exception 'answer_not_found';
    end if;
    if public.is_blocked_between(v_uid, v_author) then
      raise exception 'blocked';
    end if;

    delete from public.answer_votes
    where user_id = v_uid and answer_id = p_id;

    if found then
      v_now_upvoted := false;
    else
      insert into public.answer_votes (user_id, answer_id)
      values (v_uid, p_id)
      on conflict do nothing;
      v_now_upvoted := true;
    end if;

    select count(*)::int
    into v_count
    from public.answer_votes
    where answer_id = p_id;

    return query select v_count, v_now_upvoted;
  else
    raise exception 'invalid_vote_type';
  end if;
end;
$$;

-- CHANGE 4: Existing RLS policies & table-write triggers in schema.sql
-- What changed:
--   * profiles SELECT narrowed from signed-in peers to owner or admin only
--     ("Users read own profile or admin reads all") so email/rejection_reason
--     are never directly queryable on other users. Cross-user profile reads use
--     SECURITY DEFINER RPCs (get_public_profile, search_users, get_followers,
--     get_following, get_public_profiles_by_ids, get_daily_plan_matches).
--   * Added `public.is_verified()` enforcement on direct client writes for:
--       - public.messages INSERT ("Participants send messages")
--       - public.buddy_requests INSERT & UPDATE ("Users send buddy requests",
--         "Receivers update buddy request status")
--       - public.daily_plans INSERT/UPDATE ("Users write own daily plan")
--       - public.saved_events INSERT/UPDATE ("Users save events")
--       - public.event_registrations INSERT/UPDATE ("Users write own event registrations")
--   * Added BEFORE INSERT/UPDATE triggers calling enforce_verified_write() on
--     those tables so clients reliably receive 'not_verified' instead of raw 42501.

drop policy if exists "Profiles readable by signed-in non-blocked users" on public.profiles;
drop policy if exists "Users read own profile or admin reads all" on public.profiles;
create policy "Users read own profile or admin reads all"
  on public.profiles for select
  using (auth.uid() = id or public.is_admin());

drop policy if exists "Users insert own profile" on public.profiles;

drop policy if exists "Participants send messages" on public.messages;
create policy "Participants send messages"
  on public.messages for insert
  with check (
    sender_id = auth.uid()
    and public.is_verified()
    and exists (
      select 1 from public.conversations c
      where c.id = conversation_id
        and (c.user_a = auth.uid() or c.user_b = auth.uid())
        and not exists (
          select 1 from public.blocked_users b
          where (b.blocker_id = c.user_a and b.blocked_id = c.user_b)
             or (b.blocker_id = c.user_b and b.blocked_id = c.user_a)
        )
    )
  );

drop policy if exists "Users send buddy requests" on public.buddy_requests;
create policy "Users send buddy requests"
  on public.buddy_requests for insert
  with check (
    auth.uid() = sender_id
    and public.is_verified()
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = sender_id and b.blocked_id = receiver_id)
         or (b.blocker_id = receiver_id and b.blocked_id = sender_id)
    )
  );

drop policy if exists "Receivers update buddy request status" on public.buddy_requests;
create policy "Receivers update buddy request status"
  on public.buddy_requests for update
  using (
    auth.uid() = receiver_id
    and public.is_verified()
    and not exists (
      select 1 from public.blocked_users b
      where (b.blocker_id = sender_id and b.blocked_id = receiver_id)
         or (b.blocker_id = receiver_id and b.blocked_id = sender_id)
    )
  )
  with check (
    auth.uid() = receiver_id
    and public.is_verified()
    and status in ('accepted', 'rejected', 'pending')
  );

drop policy if exists "Users manage own daily plan" on public.daily_plans;
drop policy if exists "Users write own daily plan" on public.daily_plans;
create policy "Users write own daily plan"
  on public.daily_plans for insert
  with check (auth.uid() = user_id and public.is_verified());

drop policy if exists "Users update own daily plan" on public.daily_plans;
create policy "Users update own daily plan"
  on public.daily_plans for update
  using (auth.uid() = user_id and public.is_verified())
  with check (auth.uid() = user_id and public.is_verified());

drop policy if exists "Users delete own daily plan" on public.daily_plans;
create policy "Users delete own daily plan"
  on public.daily_plans for delete
  using (auth.uid() = user_id);

drop policy if exists "Users manage own saved events" on public.saved_events;
drop policy if exists "Users read own saved events" on public.saved_events;
create policy "Users read own saved events"
  on public.saved_events for select
  using (auth.uid() = user_id);

drop policy if exists "Users save own events" on public.saved_events;
create policy "Users save own events"
  on public.saved_events for insert
  with check (auth.uid() = user_id and public.is_verified());

drop policy if exists "Users remove own saved events" on public.saved_events;
create policy "Users remove own saved events"
  on public.saved_events for delete
  using (auth.uid() = user_id and public.is_verified());

drop policy if exists "Users manage own event registrations" on public.event_registrations;
drop policy if exists "Users read own event registrations" on public.event_registrations;
create policy "Users read own event registrations"
  on public.event_registrations for select
  using (auth.uid() = user_id);

drop policy if exists "Users write own event registrations" on public.event_registrations;
create policy "Users write own event registrations"
  on public.event_registrations for insert
  with check (auth.uid() = user_id and public.is_verified());

drop policy if exists "Users delete own event registrations" on public.event_registrations;
create policy "Users delete own event registrations"
  on public.event_registrations for delete
  using (auth.uid() = user_id and public.is_verified());

-- Trigger-level enforcement so table inserts from unverified clients emit 'not_verified'
drop trigger if exists trg_messages_require_verified on public.messages;
create trigger trg_messages_require_verified
  before insert on public.messages
  for each row execute function public.enforce_verified_write();

drop trigger if exists trg_buddy_requests_require_verified on public.buddy_requests;
create trigger trg_buddy_requests_require_verified
  before insert or update on public.buddy_requests
  for each row execute function public.enforce_verified_write();

drop trigger if exists trg_daily_plans_require_verified on public.daily_plans;
create trigger trg_daily_plans_require_verified
  before insert or update on public.daily_plans
  for each row execute function public.enforce_verified_write();

drop trigger if exists trg_saved_events_require_verified on public.saved_events;
create trigger trg_saved_events_require_verified
  before insert on public.saved_events
  for each row execute function public.enforce_verified_write();

-- CHANGE 5: Block trigger on public.blocked_users
-- What changed:
--   * Added handle_blocked_user_cleanup() + trigger on public.blocked_users so
--     blocking removes follow rows between blocker and blocked in both directions.
create or replace function public.handle_blocked_user_cleanup()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.follows f
  where (f.follower_id = new.blocker_id and f.following_id = new.blocked_id)
     or (f.follower_id = new.blocked_id and f.following_id = new.blocker_id);
  return new;
end;
$$;

revoke all on function public.handle_blocked_user_cleanup() from public, anon, authenticated;

drop trigger if exists on_blocked_user_cleanup_follows on public.blocked_users;
create trigger on_blocked_user_cleanup_follows
  after insert on public.blocked_users
  for each row execute function public.handle_blocked_user_cleanup();

-- >>>>>>>>>>>>>>>> PART 4: STAGE 1 SECURITY FIXES >>>>>>>>>>>>>>>>
-- ============================================================================
-- Bunkkerrs Stage 1 Security Review Fixes
-- ============================================================================
-- Run in Supabase SQL Editor AFTER schema.sql, senior_feature.sql, and
-- phase1_verification_social.sql.
-- Safe, idempotent, zero destructive statements (no DROP TABLE / TRUNCATE /
-- DELETE without WHERE).
-- ============================================================================

-- ============================================================================
-- 1. REVOKE DEFAULT PUBLIC/ANON EXECUTE ON schema.sql & TRIGGER FUNCTIONS
-- ============================================================================
-- PostgreSQL grants EXECUTE to PUBLIC by default on CREATE FUNCTION.
-- Revoke from public/anon everywhere; trigger functions get NO client grants.

revoke all on function public.handle_new_message() from public, anon, authenticated;
revoke all on function public.handle_new_auth_user() from public, anon, authenticated;
revoke all on function public.handle_content_report_threshold() from public, anon, authenticated;

revoke all on function public.save_daily_plan(text, text) from public, anon;
revoke all on function public.register_for_event(uuid) from public, anon;
revoke all on function public.cancel_event_registration(uuid) from public, anon;
revoke all on function public.get_or_create_conversation(uuid) from public, anon;
revoke all on function public.complete_daily_quest() from public, anon;
revoke all on function public.toggle_jam_join(uuid) from public, anon;
revoke all on function public.get_my_blocked_profiles() from public, anon;

grant execute on function public.save_daily_plan(text, text) to authenticated;
grant execute on function public.register_for_event(uuid) to authenticated;
grant execute on function public.cancel_event_registration(uuid) to authenticated;
grant execute on function public.get_or_create_conversation(uuid) to authenticated;
grant execute on function public.complete_daily_quest() to authenticated;
grant execute on function public.toggle_jam_join(uuid) to authenticated;
grant execute on function public.get_my_blocked_profiles() to authenticated;


-- ============================================================================
-- 2. CLOSE DIRECT TABLE WRITE BYPASSES (daily_plans, event_registrations,
--    messages, buddy_requests, follows)
-- ============================================================================

-- 2.1 public.daily_plans: prevent arbitrary plan_date insertion & unmoderated notes.
-- Writes must go through save_daily_plan(); only deleting today's own plan is kept.
revoke insert, update on public.daily_plans from public, anon, authenticated;
grant select, delete on public.daily_plans to authenticated;

drop policy if exists "Daily plans readable for non-blocked students" on public.daily_plans;
create policy "Daily plans readable for same-college non-blocked students"
  on public.daily_plans for select
  using (
    auth.uid() is not null
    and (
      auth.uid() = user_id
      or (
        not public.is_blocked_between(auth.uid(), user_id)
        and exists (
          select 1
          from public.profiles me
          join public.profiles peer on peer.id = user_id
          where me.id = auth.uid()
            and peer.verification_status = 'approved'
            and peer.is_verified = true
            and coalesce(
              nullif(trim(me.college_normalized), ''),
              regexp_replace(lower(trim(me.college)), '\s+', ' ', 'g')
            ) = coalesce(
              nullif(trim(peer.college_normalized), ''),
              regexp_replace(lower(trim(peer.college)), '\s+', ' ', 'g')
            )
        )
      )
    )
  );

drop policy if exists "Users write own daily plan" on public.daily_plans;
drop policy if exists "Users update own daily plan" on public.daily_plans;
drop policy if exists "Users delete own daily plan" on public.daily_plans;
create policy "Users delete own today daily plan"
  on public.daily_plans for delete
  using (
    auth.uid() = user_id
    and public.is_verified()
    and plan_date = current_date
  );

-- Enforce clean note & length limit in save_daily_plan
create or replace function public.save_daily_plan(p_plan_type text, p_note text default null)
returns int
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_note text := nullif(trim(coalesce(p_note, '')), '');
  v_streak int := 1;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;

  if v_note is not null then
    if char_length(v_note) > 140 then
      raise exception 'invalid_note';
    end if;
    perform public.assert_clean_text(v_note);
  end if;

  insert into public.daily_plans (user_id, plan_date, plan_type, note)
  values (v_uid, current_date, p_plan_type, v_note)
  on conflict (user_id, plan_date) do update
    set plan_type = excluded.plan_type,
        note = excluded.note;

  update public.profiles
  set streak_days = case
        when last_plan_date = current_date then streak_days
        when last_plan_date = current_date - 1 then streak_days + 1
        else 1
      end,
      last_plan_date = current_date
  where id = v_uid
  returning streak_days into v_streak;

  return coalesce(v_streak, 1);
end;
$$;

-- 2.2 public.event_registrations: prevent direct INSERT/DELETE bypass of
-- is_girls_only and registered_count; require register_for_event / cancel_event_registration.
revoke insert, update, delete on public.event_registrations from public, anon, authenticated;
grant select on public.event_registrations to authenticated;

-- 2.3 public.messages: prevent participants from modifying message text/sender_id.
-- Only allow updating is_read on messages sent BY the other participant.
revoke update on public.messages from public, anon, authenticated;
grant update (is_read) on public.messages to authenticated;

drop policy if exists "Participants mark messages read" on public.messages;
create policy "Participants mark received messages read"
  on public.messages for update
  using (
    sender_id <> auth.uid()
    and exists (
      select 1
      from public.conversations c
      where c.id = conversation_id
        and (c.user_a = auth.uid() or c.user_b = auth.uid())
        and not public.is_blocked_between(c.user_a, c.user_b)
    )
  )
  with check (
    sender_id <> auth.uid()
    and is_read = true
  );

-- Validate direct message text length & safety on insert
create or replace function public.validate_message_insert()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_clean text := trim(coalesce(new.text, ''));
begin
  if char_length(v_clean) < 1 or char_length(v_clean) > 2000 then
    raise exception 'invalid_message';
  end if;
  new.text := v_clean;
  return new;
end;
$$;

revoke all on function public.validate_message_insert() from public, anon, authenticated;

drop trigger if exists trg_messages_validate_insert on public.messages;
create trigger trg_messages_validate_insert
  before insert on public.messages
  for each row execute function public.validate_message_insert();

-- Ensure get_or_create_conversation verifies target user is also approved
create or replace function public.get_or_create_conversation(p_other_user_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_a uuid;
  v_b uuid;
  v_conv_id uuid;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;
  if p_other_user_id is null or v_uid = p_other_user_id then
    raise exception 'Cannot chat with self';
  end if;

  if public.is_blocked_between(v_uid, p_other_user_id) then
    raise exception 'blocked';
  end if;

  if not exists (
    select 1
    from public.profiles p
    where p.id = p_other_user_id
      and p.verification_status = 'approved'
      and p.is_verified = true
  ) then
    raise exception 'not_verified';
  end if;

  if v_uid < p_other_user_id then
    v_a := v_uid; v_b := p_other_user_id;
  else
    v_a := p_other_user_id; v_b := v_uid;
  end if;

  select id into v_conv_id from public.conversations
  where user_a = v_a and user_b = v_b;

  if v_conv_id is null then
    insert into public.conversations (user_a, user_b)
    values (v_a, v_b)
    on conflict (user_a, user_b) do update set user_a = excluded.user_a
    returning id into v_conv_id;
  end if;

  return v_conv_id;
end;
$$;

-- 2.4 public.buddy_requests: lock status transitions & require verified peers
revoke update on public.buddy_requests from public, anon, authenticated;
grant update (status) on public.buddy_requests to authenticated;

drop policy if exists "Users send buddy requests" on public.buddy_requests;
create policy "Users send buddy requests"
  on public.buddy_requests for insert
  with check (
    auth.uid() = sender_id
    and sender_id <> receiver_id
    and status = 'pending'
    and public.is_verified()
    and not public.is_blocked_between(sender_id, receiver_id)
    and exists (
      select 1
      from public.profiles pr
      where pr.id = receiver_id
        and pr.verification_status = 'approved'
        and pr.is_verified = true
    )
  );

drop policy if exists "Receivers update buddy request status" on public.buddy_requests;
create policy "Receivers update buddy request status"
  on public.buddy_requests for update
  using (
    auth.uid() = receiver_id
    and status = 'pending'
    and public.is_verified()
    and not public.is_blocked_between(sender_id, receiver_id)
  )
  with check (
    auth.uid() = receiver_id
    and public.is_verified()
    and status in ('accepted', 'rejected')
  );

-- 2.5 public.follows: do not let requester query declined rows directly
drop policy if exists "Users read own follow rows" on public.follows;
create policy "Users read own follow rows"
  on public.follows for select
  using (
    (auth.uid() = following_id and status <> 'declined')
    or (auth.uid() = follower_id and status in ('pending', 'accepted'))
  );


-- ============================================================================
-- 3. STORAGE HARDENING ('avatars' MIME & size caps; 'id-cards' stays private)
-- ============================================================================

update storage.buckets
set file_size_limit = 5242880,
    allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif']
where id = 'avatars';


-- ============================================================================
-- 4. RPC HARDENING (toggle_jam_join concurrency/capacity, report_content
--    verified/existence/rate-limit, same-college Senior Q&A scoping)
-- ============================================================================

create or replace function public.toggle_jam_join(p_jam_id uuid)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_avatar text;
  v_spots int;
  v_joined boolean;
begin
  if v_uid is null then raise exception 'Not authenticated'; end if;
  if not public.is_verified() then raise exception 'not_verified'; end if;

  select spots_left
  into v_spots
  from public.open_jams
  where id = p_jam_id
  for update;

  if not found then
    raise exception 'jam_not_found';
  end if;

  select emoji_avatar into v_avatar from public.profiles where id = v_uid;

  if exists (select 1 from public.jam_participants where jam_id = p_jam_id and user_id = v_uid) then
    delete from public.jam_participants where jam_id = p_jam_id and user_id = v_uid;
    update public.open_jams
    set spots_left = spots_left + 1,
        participant_avatars = (
          select coalesce(array_agg(coalesce(p.emoji_avatar, '😎')), '{}')
          from public.jam_participants jp
          join public.profiles p on p.id = jp.user_id
          where jp.jam_id = p_jam_id
        )
    where id = p_jam_id;
    v_joined := false;
  else
    if coalesce(v_spots, 0) <= 0 then
      raise exception 'jam_full';
    end if;
    insert into public.jam_participants (jam_id, user_id) values (p_jam_id, v_uid);
    update public.open_jams
    set spots_left = spots_left - 1,
        participant_avatars = (
          select coalesce(array_agg(coalesce(p.emoji_avatar, '😎')), '{}')
          from public.jam_participants jp
          join public.profiles p on p.id = jp.user_id
          where jp.jam_id = p_jam_id
        )
    where id = p_jam_id;
    v_joined := true;
  end if;

  return v_joined;
end;
$$;

create or replace function public.report_content(
  p_type text,
  p_id uuid,
  p_reason text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_reason text := left(trim(coalesce(p_reason, '')), 200);
  v_author uuid;
  v_recent_count int;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if p_type not in ('question', 'answer', 'mentor') then
    raise exception 'invalid_report_type';
  end if;

  if p_id is null then
    raise exception 'invalid_target';
  end if;

  if p_type = 'question' then
    select q.author_id into v_author from public.questions q where q.id = p_id;
  elsif p_type = 'answer' then
    select a.author_id into v_author from public.answers a where a.id = p_id;
  else
    select mp.user_id into v_author from public.mentor_profiles mp where mp.user_id = p_id;
  end if;

  if v_author is null then
    raise exception 'target_not_found';
  end if;

  if v_author = v_uid then
    raise exception 'invalid_target';
  end if;

  if char_length(v_reason) > 0 then
    perform public.assert_clean_text(v_reason);
  end if;

  select count(*)::int
  into v_recent_count
  from public.content_reports cr
  where cr.reporter_id = v_uid
    and cr.created_at >= now() - interval '24 hours';

  if v_recent_count >= 20 then
    raise exception 'rate_limited';
  end if;

  insert into public.content_reports (reporter_id, target_type, target_id, reason)
  values (v_uid, p_type, p_id, v_reason)
  on conflict (reporter_id, target_type, target_id) do nothing;
end;
$$;

-- Scope get_seniors, get_senior, get_questions, and get_answers to same college
create or replace function public.get_seniors(
  p_topic text default null,
  p_female_only boolean default false,
  p_query text default null
)
returns table (
  user_id uuid,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  branch text,
  year text,
  gender text,
  bio text,
  topics text[],
  is_verified boolean,
  helped_count int,
  availability text,
  is_available_now boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_caller_is_female boolean;
  v_my_college text;
  v_topic text := nullif(trim(coalesce(p_topic, '')), '');
  v_query text := nullif(lower(trim(coalesce(p_query, ''))), '');
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  v_caller_is_female := public.is_female(v_uid);
  select coalesce(
    nullif(trim(p.college_normalized), ''),
    regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')
  )
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  return query
  select
    mp.user_id,
    p.name,
    p.emoji_avatar,
    p.avatar_url,
    p.college,
    mp.branch,
    p.year,
    p.gender,
    mp.bio,
    mp.topics,
    (p.verification_status = 'approved' and p.is_verified = true) as is_verified,
    coalesce((
      select count(*)::int
      from public.mentor_requests mr
      where mr.mentor_id = mp.user_id
        and mr.status = 'accepted'
    ), 0) as helped_count,
    mp.availability,
    mp.is_available_now
  from public.mentor_profiles mp
  join public.profiles p on p.id = mp.user_id
  where mp.status = 'approved'
    and mp.user_id <> v_uid
    and p.verification_status = 'approved'
    and p.is_verified = true
    and coalesce(
      nullif(trim(p.college_normalized), ''),
      regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')
    ) = v_my_college
    and not public.is_blocked_between(v_uid, mp.user_id)
    and (v_topic is null or v_topic = any (mp.topics))
    and (
      not coalesce(p_female_only, false)
      or not v_caller_is_female
      or lower(coalesce(p.gender, '')) = 'female'
    )
    and (
      v_query is null
      or position(v_query in lower(p.name)) > 0
      or position(v_query in lower(mp.branch)) > 0
      or position(v_query in lower(mp.bio)) > 0
      or exists (
        select 1
        from unnest(mp.topics) as t(topic_name)
        where position(v_query in lower(t.topic_name)) > 0
      )
    )
  order by mp.is_available_now desc, helped_count desc, p.name asc
  limit 50;
end;
$$;

create or replace function public.get_senior(p_id uuid)
returns table (
  user_id uuid,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  branch text,
  year text,
  gender text,
  bio text,
  topics text[],
  is_verified boolean,
  helped_count int,
  availability text,
  is_available_now boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_college text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select coalesce(
    nullif(trim(p.college_normalized), ''),
    regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')
  )
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  return query
  select
    mp.user_id,
    p.name,
    p.emoji_avatar,
    p.avatar_url,
    p.college,
    mp.branch,
    p.year,
    p.gender,
    mp.bio,
    mp.topics,
    (p.verification_status = 'approved' and p.is_verified = true) as is_verified,
    coalesce((
      select count(*)::int
      from public.mentor_requests mr
      where mr.mentor_id = mp.user_id
        and mr.status = 'accepted'
    ), 0) as helped_count,
    mp.availability,
    mp.is_available_now
  from public.mentor_profiles mp
  join public.profiles p on p.id = mp.user_id
  where mp.user_id = p_id
    and mp.status = 'approved'
    and p.verification_status = 'approved'
    and p.is_verified = true
    and coalesce(
      nullif(trim(p.college_normalized), ''),
      regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')
    ) = v_my_college
    and not public.is_blocked_between(v_uid, mp.user_id);
end;
$$;

create or replace function public.get_questions(
  p_topic text default null,
  p_id uuid default null
)
returns table (
  id uuid,
  author_id uuid,
  author_name text,
  author_emoji text,
  topic text,
  title text,
  body text,
  created_at timestamptz,
  upvotes_count int,
  answers_count int,
  is_upvoted boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_college text;
  v_topic text := nullif(trim(coalesce(p_topic, '')), '');
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select coalesce(
    nullif(trim(p.college_normalized), ''),
    regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')
  )
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  return query
  select
    q.id,
    q.author_id,
    p.name as author_name,
    p.emoji_avatar as author_emoji,
    q.topic,
    q.title,
    q.body,
    q.created_at,
    coalesce((
      select count(*)::int
      from public.question_votes qv
      where qv.question_id = q.id
    ), 0) as upvotes_count,
    coalesce((
      select count(*)::int
      from public.answers a
      where a.question_id = q.id
        and a.is_hidden = false
        and not public.is_blocked_between(v_uid, a.author_id)
    ), 0) as answers_count,
    exists (
      select 1
      from public.question_votes qv
      where qv.question_id = q.id
        and qv.user_id = v_uid
    ) as is_upvoted
  from public.questions q
  join public.profiles p on p.id = q.author_id
  where q.is_hidden = false
    and coalesce(
      nullif(trim(p.college_normalized), ''),
      regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')
    ) = v_my_college
    and (p_id is null or q.id = p_id)
    and (v_topic is null or q.topic = v_topic)
    and not public.is_blocked_between(v_uid, q.author_id)
  order by q.created_at desc
  limit 40;
end;
$$;

create or replace function public.get_answers(p_question uuid)
returns table (
  id uuid,
  question_id uuid,
  author_id uuid,
  mentor_name text,
  mentor_emoji text,
  mentor_avatar_url text,
  mentor_college text,
  mentor_branch text,
  mentor_year text,
  mentor_gender text,
  mentor_bio text,
  mentor_topics text[],
  mentor_is_verified boolean,
  mentor_helped_count int,
  mentor_availability text,
  mentor_is_available_now boolean,
  body text,
  created_at timestamptz,
  upvotes_count int,
  is_upvoted boolean
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_college text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select coalesce(
    nullif(trim(p.college_normalized), ''),
    regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')
  )
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  return query
  select
    a.id,
    a.question_id,
    a.author_id,
    p.name as mentor_name,
    p.emoji_avatar as mentor_emoji,
    p.avatar_url as mentor_avatar_url,
    p.college as mentor_college,
    coalesce(mp.branch, 'Campus') as mentor_branch,
    p.year as mentor_year,
    p.gender as mentor_gender,
    coalesce(mp.bio, p.bio) as mentor_bio,
    coalesce(mp.topics, array[]::text[]) as mentor_topics,
    (p.verification_status = 'approved' and p.is_verified = true and coalesce(mp.status, '') = 'approved') as mentor_is_verified,
    coalesce((
      select count(*)::int
      from public.mentor_requests mr
      where mr.mentor_id = a.author_id
        and mr.status = 'accepted'
    ), 0) as mentor_helped_count,
    coalesce(mp.availability, 'Weekdays') as mentor_availability,
    coalesce(mp.is_available_now, false) as mentor_is_available_now,
    a.body,
    a.created_at,
    coalesce((
      select count(*)::int
      from public.answer_votes av
      where av.answer_id = a.id
    ), 0) as upvotes_count,
    exists (
      select 1
      from public.answer_votes av
      where av.answer_id = a.id
        and av.user_id = v_uid
    ) as is_upvoted
  from public.answers a
  join public.questions q on q.id = a.question_id
  join public.profiles q_author on q_author.id = q.author_id
  join public.profiles p on p.id = a.author_id
  left join public.mentor_profiles mp on mp.user_id = a.author_id
  where a.question_id = p_question
    and a.is_hidden = false
    and q.is_hidden = false
    and coalesce(
      nullif(trim(q_author.college_normalized), ''),
      regexp_replace(lower(trim(q_author.college)), '\s+', ' ', 'g')
    ) = v_my_college
    and not public.is_blocked_between(v_uid, q.author_id)
    and not public.is_blocked_between(v_uid, a.author_id)
  order by upvotes_count desc, a.created_at asc;
end;
$$;
