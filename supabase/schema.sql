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

-- Host a new Open Jam cleanly with server-side validation and auto-join.
create or replace function public.create_open_jam(
  p_title text,
  p_time_label text,
  p_spots_left int default 4
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_title text := btrim(coalesce(p_title, ''));
  v_time_label text := btrim(coalesce(p_time_label, ''));
  v_spots int := coalesce(p_spots_left, 4);
  v_avatar text;
  v_jam_id uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if char_length(v_title) < 3 or char_length(v_title) > 80 then
    raise exception 'invalid_title';
  end if;

  if char_length(v_time_label) < 3 or char_length(v_time_label) > 60 then
    raise exception 'invalid_time_label';
  end if;

  if v_spots < 1 or v_spots > 20 then
    raise exception 'invalid_spots';
  end if;

  select coalesce(emoji_avatar, '🪩')
  into v_avatar
  from public.profiles
  where id = v_uid;

  insert into public.open_jams (
    title,
    time_label,
    spots_left,
    participant_avatars
  )
  values (
    v_title,
    v_time_label,
    v_spots,
    array[coalesce(v_avatar, '🪩')]
  )
  returning id into v_jam_id;

  insert into public.jam_participants (jam_id, user_id)
  values (v_jam_id, v_uid);

  return v_jam_id;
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
revoke all on function public.create_open_jam(text, text, int) from public, anon;
grant execute on function public.create_open_jam(text, text, int) to authenticated;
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
