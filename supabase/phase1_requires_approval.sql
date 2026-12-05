-- Phase 1 SQL Operations Requiring Explicit User Approval (ALTER / RLS / Trigger DELETE)
-- Review and run in Supabase SQL Editor when ready:

-- 1. Enable RLS + self-read policy on username_change_history
alter table public.username_change_history enable row level security;

drop policy if exists "Users read own handle history" on public.username_change_history;
create policy "Users read own handle history"
  on public.username_change_history for select
  using (auth.uid() = user_id);

grant select on public.username_change_history to authenticated;

-- 2. Default "Approve followers manually" to ON for all new accounts
alter table public.profiles
  alter column require_follow_approval set default true;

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
  v_year text := trim(coalesce(new.raw_user_meta_data->>'year', ''));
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

  v_college_name := coalesce(v_college_name, v_input_college, 'Campus Student');

  if v_year not in ('1st', '2nd', '3rd', '4th', 'Alumni') then
    v_year := '1st';
  end if;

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
    v_year,
    v_gender,
    'unverified',
    false,
    null,
    true
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

-- 3. Clean up buddy_requests as well as follows when a user blocks another user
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

  delete from public.buddy_requests br
  where (br.sender_id = new.blocker_id and br.receiver_id = new.blocked_id)
     or (br.sender_id = new.blocked_id and br.receiver_id = new.blocker_id);

  return new;
end;
$$;
