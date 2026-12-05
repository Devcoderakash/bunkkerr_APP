-- Phase 3 — Plans & Campus Community Migration
-- Creates Plans, Join Requests, Plan Group Chat, Event Submissions & Reminders,
-- Hackathon Team Finder, Crews, and Privacy-first Circle Manual Check-ins.

-- ============================================================================
-- 1. TABLES & INDEXES
-- ============================================================================

create table if not exists public.meetup_plans (
  id uuid primary key default gen_random_uuid(),
  host_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 3 and 80),
  category text not null check (category in (
    'cafe_food', 'movies', 'city_explore', 'events',
    'hackathons', 'study', 'sports_gaming', 'other'
  )),
  description text not null check (char_length(trim(description)) between 1 and 200),
  venue_name text not null check (char_length(trim(venue_name)) between 2 and 100),
  area text not null check (char_length(trim(area)) between 2 and 80),
  plan_date date not null,
  plan_time text not null check (char_length(trim(plan_time)) between 2 and 30),
  starts_at timestamptz not null,
  max_participants integer not null default 4 check (max_participants between 2 and 8),
  cost_estimate text not null default 'Free' check (char_length(trim(cost_estimate)) <= 40),
  is_free boolean not null default true,
  audience text not null default 'college' check (audience in ('college', 'followers', 'buddies', 'girls_only')),
  branch_filter text check (branch_filter is null or char_length(trim(branch_filter)) <= 80),
  year_filter text check (year_filter is null or year_filter in ('1st', '2nd', '3rd', '4th', 'Alumni')),
  require_approval boolean not null default true,
  status text not null default 'open' check (status in ('open', 'full', 'cancelled', 'completed', 'expired')),
  created_at timestamptz not null default now()
);

create index if not exists idx_meetup_plans_status_starts
  on public.meetup_plans(status, starts_at asc);

create table if not exists public.plan_join_requests (
  plan_id uuid not null references public.meetup_plans(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  message text not null default '' check (char_length(message) <= 200),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined', 'left', 'removed')),
  checked_in_at timestamptz,
  confirmed_met boolean not null default false,
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  primary key (plan_id, user_id)
);

create index if not exists idx_plan_join_requests_user
  on public.plan_join_requests(user_id, status);

create table if not exists public.plan_messages (
  id uuid primary key default gen_random_uuid(),
  plan_id uuid not null references public.meetup_plans(id) on delete cascade,
  sender_id uuid references public.profiles(id) on delete set null,
  sender_name text not null default 'System',
  kind text not null default 'user' check (kind in ('user', 'system')),
  text text not null check (char_length(trim(text)) between 1 and 1000),
  sent_at timestamptz not null default now()
);

create index if not exists idx_plan_messages_plan_sent
  on public.plan_messages(plan_id, sent_at asc);

create table if not exists public.event_submissions (
  id uuid primary key default gen_random_uuid(),
  submitter_id uuid not null references public.profiles(id) on delete cascade,
  title text not null check (char_length(trim(title)) between 3 and 120),
  description text not null check (char_length(trim(description)) between 10 and 1000),
  category text not null check (category in (
    'college', 'city', 'hackathon', 'workshop', 'competition', 'festival'
  )),
  venue text not null check (char_length(trim(venue)) between 2 and 140),
  date_time timestamptz not null,
  organizer text not null check (char_length(trim(organizer)) between 2 and 100),
  registration_url text check (registration_url is null or char_length(trim(registration_url)) <= 400),
  poster_url text check (poster_url is null or char_length(trim(poster_url)) <= 400),
  is_free boolean not null default true,
  price integer not null default 0 check (price >= 0),
  is_girls_only boolean not null default false,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected')),
  reviewed_by uuid references public.profiles(id) on delete set null,
  reviewed_at timestamptz,
  rejection_reason text,
  created_at timestamptz not null default now()
);

create index if not exists idx_event_submissions_status_date
  on public.event_submissions(status, date_time asc);

create table if not exists public.event_reminders (
  event_key text not null,
  user_id uuid not null references public.profiles(id) on delete cascade,
  remind_at timestamptz not null default now(),
  created_at timestamptz not null default now(),
  primary key (event_key, user_id)
);

create table if not exists public.hackathon_team_requests (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references public.profiles(id) on delete cascade,
  hackathon_name text not null check (char_length(trim(hackathon_name)) between 3 and 100),
  skills_needed text[] not null default '{}'::text[],
  team_size integer not null default 4 check (team_size between 2 and 8),
  description text not null check (char_length(trim(description)) between 5 and 300),
  contact_method text not null default 'Bunkkerrs Chat' check (char_length(trim(contact_method)) between 2 and 100),
  status text not null default 'open' check (status in ('open', 'closed')),
  created_at timestamptz not null default now()
);

create index if not exists idx_hackathon_team_requests_status
  on public.hackathon_team_requests(status, created_at desc);

create table if not exists public.hackathon_team_joins (
  request_id uuid not null references public.hackathon_team_requests(id) on delete cascade,
  applicant_id uuid not null references public.profiles(id) on delete cascade,
  note text not null default '' check (char_length(note) <= 200),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  responded_at timestamptz,
  primary key (request_id, applicant_id)
);

create table if not exists public.crews (
  id uuid primary key default gen_random_uuid(),
  creator_id uuid not null references public.profiles(id) on delete cascade,
  name text not null check (char_length(trim(name)) between 2 and 50),
  avatar_emoji text not null default '🪩',
  weekly_challenge text not null default 'Meet up on campus at least once this week',
  challenge_progress integer not null default 0 check (challenge_progress >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.crew_members (
  crew_id uuid not null references public.crews(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'member' check (role in ('owner', 'member')),
  status text not null default 'invited' check (status in ('invited', 'accepted', 'declined')),
  joined_at timestamptz not null default now(),
  primary key (crew_id, user_id)
);

create table if not exists public.crew_messages (
  id uuid primary key default gen_random_uuid(),
  crew_id uuid not null references public.crews(id) on delete cascade,
  sender_id uuid references public.profiles(id) on delete set null,
  sender_name text not null default 'System',
  kind text not null default 'user' check (kind in ('user', 'system')),
  text text not null check (char_length(trim(text)) between 1 and 1000),
  sent_at timestamptz not null default now()
);

create index if not exists idx_crew_messages_crew_sent
  on public.crew_messages(crew_id, sent_at asc);

create table if not exists public.circle_checkins (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  location_type text not null check (location_type in ('library', 'canteen', 'classroom', 'ground', 'hostel', 'other')),
  note text check (note is null or char_length(trim(note)) <= 100),
  visibility text not null default 'nobody' check (visibility in ('nobody', 'buddies', 'crew')),
  crew_id uuid references public.crews(id) on delete set null,
  ghost_mode boolean not null default false,
  expires_at timestamptz not null,
  updated_at timestamptz not null default now()
);

create table if not exists public.checkin_join_pings (
  id uuid primary key default gen_random_uuid(),
  checkin_user_id uuid not null references public.profiles(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  message text not null default 'Join me?' check (char_length(trim(message)) between 1 and 140),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  unique (checkin_user_id, sender_id)
);

-- ============================================================================
-- 2. RLS & DIRECT PRIVILEGE LOCKDOWN
-- ============================================================================

alter table public.meetup_plans enable row level security;
alter table public.plan_join_requests enable row level security;
alter table public.plan_messages enable row level security;
alter table public.event_submissions enable row level security;
alter table public.event_reminders enable row level security;
alter table public.hackathon_team_requests enable row level security;
alter table public.hackathon_team_joins enable row level security;
alter table public.crews enable row level security;
alter table public.crew_members enable row level security;
alter table public.crew_messages enable row level security;
alter table public.circle_checkins enable row level security;
alter table public.checkin_join_pings enable row level security;

revoke all on public.meetup_plans from public, anon, authenticated;
revoke all on public.plan_join_requests from public, anon, authenticated;
revoke all on public.plan_messages from public, anon, authenticated;
revoke all on public.event_submissions from public, anon, authenticated;
revoke all on public.event_reminders from public, anon, authenticated;
revoke all on public.hackathon_team_requests from public, anon, authenticated;
revoke all on public.hackathon_team_joins from public, anon, authenticated;
revoke all on public.crews from public, anon, authenticated;
revoke all on public.crew_members from public, anon, authenticated;
revoke all on public.crew_messages from public, anon, authenticated;
revoke all on public.circle_checkins from public, anon, authenticated;
revoke all on public.checkin_join_pings from public, anon, authenticated;

-- Allow own reminders toggle & own check-in removal cleanly via RLS alongside RPCs
create policy "Users manage own event reminders"
  on public.event_reminders for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);
grant select, insert, delete on public.event_reminders to authenticated;

create policy "Users manage own circle checkin"
  on public.circle_checkins for select
  using (auth.uid() = user_id);
create policy "Users delete own circle checkin"
  on public.circle_checkins for delete
  using (auth.uid() = user_id);
grant select, delete on public.circle_checkins to authenticated;
