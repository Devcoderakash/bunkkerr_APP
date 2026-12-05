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
