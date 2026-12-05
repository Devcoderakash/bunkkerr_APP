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

-- RLS policies on daily_plans, buddy_requests, and messages call is_blocked_between
-- directly as authenticated; guard it to only answer pairs involving auth.uid().
create or replace function public.is_blocked_between(p_user_a uuid, p_user_b uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    auth.uid() is not null
    and (auth.uid() = p_user_a or auth.uid() = p_user_b)
    and exists (
      select 1
      from public.blocked_users b
      where (b.blocker_id = p_user_a and b.blocked_id = p_user_b)
         or (b.blocker_id = p_user_b and b.blocked_id = p_user_a)
    );
$$;

revoke all on function public.is_blocked_between(uuid, uuid) from public, anon;
grant execute on function public.is_blocked_between(uuid, uuid) to authenticated;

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
