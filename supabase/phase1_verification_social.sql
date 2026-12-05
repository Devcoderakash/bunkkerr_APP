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
