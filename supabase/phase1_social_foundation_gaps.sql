-- Phase 1 Social Foundation — Applied SQL Migration
-- Creates handle audit table, updated set_handle audit logging, outgoing follow requests, and categorized search.

create table if not exists public.username_change_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  old_handle text,
  new_handle text not null,
  changed_at timestamptz not null default now()
);

create index if not exists idx_username_change_history_user_changed
  on public.username_change_history(user_id, changed_at desc);

revoke all on public.username_change_history from public, anon, authenticated;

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

  -- First handle set is free; subsequent changes once every 14 days.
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

  insert into public.username_change_history (user_id, old_handle, new_handle)
  values (v_uid, v_old_handle, v_norm);

  return v_norm;
end;
$$;

create or replace function public.get_outgoing_follow_requests()
returns table(
  following_id uuid,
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
    f.following_id,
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
  join public.profiles p on p.id = f.following_id
  where f.follower_id = v_uid
    and f.status = 'pending'
    and p.verification_status = 'approved'
    and p.is_verified = true
    and not public.is_blocked_between(v_uid, f.following_id)
  order by f.created_at desc
  limit 50;
end;
$$;

revoke all on function public.get_outgoing_follow_requests() from public, anon;
grant execute on function public.get_outgoing_follow_requests() to authenticated;

create or replace function public.search_users_v2(
  p_query text,
  p_category text default 'all'
)
returns table(
  id uuid,
  handle text,
  name text,
  emoji_avatar text,
  avatar_url text,
  college text,
  year text,
  branch text,
  is_verified boolean,
  follow_state text,
  follows_me boolean,
  mutual_count integer,
  is_senior boolean
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_my_college text;
  v_raw text := trim(coalesce(p_query, ''));
  v_cat text := lower(trim(coalesce(p_category, 'all')));
  v_handle_q text;
  v_name_q text;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if char_length(v_raw) = 0 and v_cat <> 'seniors' then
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
    ), 'none') as follow_state,
    exists (
      select 1
      from public.follows f
      where f.follower_id = p.id
        and f.following_id = v_uid
        and f.status = 'accepted'
    ) as follows_me,
    coalesce((
      select count(*)::int
      from public.follows f1
      join public.follows f2
        on f2.follower_id = f1.following_id
       and f2.following_id = p.id
       and f2.status = 'accepted'
      join public.profiles mp on mp.id = f1.following_id
      where f1.follower_id = v_uid
        and f1.status = 'accepted'
        and mp.verification_status = 'approved'
        and mp.is_verified = true
        and not public.is_blocked_between(v_uid, mp.id)
    ), 0) as mutual_count,
    exists (
      select 1
      from public.mentor_profiles mp
      where mp.user_id = p.id
        and mp.status = 'approved'
    ) as is_senior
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
      v_cat <> 'seniors'
      or exists (
        select 1
        from public.mentor_profiles mp
        where mp.user_id = p.id
          and mp.status = 'approved'
      )
    )
    and (
      char_length(v_raw) = 0
      or (
        v_cat = 'handles'
        and char_length(v_handle_q) > 0
        and p.handle is not null
        and lower(p.handle) like '%' || v_handle_q || '%' escape '\'
      )
      or (
        v_cat = 'names'
        and lower(p.name) like '%' || v_name_q || '%' escape '\'
      )
      or (
        v_cat not in ('handles', 'names')
        and (
          (char_length(v_handle_q) > 0 and p.handle is not null and lower(p.handle) like '%' || v_handle_q || '%' escape '\')
          or lower(p.name) like '%' || v_name_q || '%' escape '\'
          or (p.branch is not null and lower(p.branch) like '%' || v_name_q || '%' escape '\')
        )
      )
    )
  order by
    case when char_length(v_handle_q) > 0 and p.handle is not null and lower(p.handle) like v_handle_q || '%' escape '\' then 0 else 1 end asc,
    case when char_length(v_name_q) > 0 and lower(p.name) like v_name_q || '%' escape '\' then 0 else 1 end asc,
    lower(p.name) asc,
    p.id asc
  limit 20;
end;
$$;

revoke all on function public.search_users_v2(text, text) from public, anon;
grant execute on function public.search_users_v2(text, text) to authenticated;
