-- ============================================================================
-- Bunkkerrs Phase 1: Clean Rollback Script
-- ============================================================================
-- Removes ONLY what supabase/phase1_verification_social.sql added and restores
-- the pre-Phase-1 existing functions, triggers, and RLS policies.
-- Leaves core tables (profiles, blocked_users, conversations, messages, etc.) intact.
-- ============================================================================

-- 1. Remove Phase 1 realtime table publications (if present)
do $$
begin
  if exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'follows'
  ) then
    alter publication supabase_realtime drop table public.follows;
  end if;

  if exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'profiles'
  ) then
    alter publication supabase_realtime drop table public.profiles;
  end if;
end $$;

-- 2. Drop Phase 1 triggers on existing tables
drop trigger if exists on_blocked_user_cleanup_follows on public.blocked_users;
drop trigger if exists trg_messages_require_verified on public.messages;
drop trigger if exists trg_buddy_requests_require_verified on public.buddy_requests;
drop trigger if exists trg_daily_plans_require_verified on public.daily_plans;
drop trigger if exists trg_saved_events_require_verified on public.saved_events;

-- 3. Drop Phase 1 storage policies for 'id-cards' bucket
drop policy if exists "Users upload own id card photo" on storage.objects;
drop policy if exists "Owners and admins read id card photos" on storage.objects;
drop policy if exists "Admins delete purged id card photos" on storage.objects;
-- Note: Empty the 'id-cards' bucket manually in Storage UI before deleting it if desired:
-- delete from storage.buckets where id = 'id-cards';

-- 4. Restore original core RLS policies & profile table grants from schema.sql
drop policy if exists "Users read own profile or admin reads all" on public.profiles;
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

grant select, insert, update on public.profiles to authenticated;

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

drop policy if exists "Users write own daily plan" on public.daily_plans;
drop policy if exists "Users update own daily plan" on public.daily_plans;
drop policy if exists "Users delete own daily plan" on public.daily_plans;
drop policy if exists "Users manage own daily plan" on public.daily_plans;
create policy "Users manage own daily plan"
  on public.daily_plans for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users read own saved events" on public.saved_events;
drop policy if exists "Users save own events" on public.saved_events;
drop policy if exists "Users remove own saved events" on public.saved_events;
drop policy if exists "Users manage own saved events" on public.saved_events;
create policy "Users manage own saved events"
  on public.saved_events for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists "Users read own event registrations" on public.event_registrations;
drop policy if exists "Users write own event registrations" on public.event_registrations;
drop policy if exists "Users delete own event registrations" on public.event_registrations;
drop policy if exists "Users manage own event registrations" on public.event_registrations;
create policy "Users manage own event registrations"
  on public.event_registrations for all
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- 5. Restore original Block 4 functions without verification gating / college check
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

-- 6. Drop Phase 1 functions
drop function if exists public.handle_blocked_user_cleanup();
drop function if exists public.enforce_verified_write();
drop function if exists public.get_daily_plan_matches(text);
drop function if exists public.get_public_profiles_by_ids(uuid[]);
drop function if exists public.get_follow_requests();
drop function if exists public.get_following(uuid, timestamptz);
drop function if exists public.get_followers(uuid, timestamptz);
drop function if exists public.get_public_profile(uuid);
drop function if exists public.set_follow_approval(boolean);
drop function if exists public.remove_follower(uuid);
drop function if exists public.respond_follow_request(uuid, boolean);
drop function if exists public.unfollow_user(uuid);
drop function if exists public.cancel_follow_request(uuid);
drop function if exists public.follow_user(uuid);
drop function if exists public.search_users(text);
drop function if exists public.suggest_handles();
drop function if exists public.set_handle(text);
drop function if exists public.check_handle_available(text);
drop function if exists public.admin_mark_photo_purged(uuid);
drop function if exists public.admin_list_purgeable_photos();
drop function if exists public.admin_review_verification(uuid, boolean, text);
drop function if exists public.admin_list_verifications(text, timestamptz);
drop function if exists public.get_my_verification();
drop function if exists public.submit_verification(text, text);
drop function if exists public._validate_handle_code(text);
drop function if exists public._escape_like(text);
drop function if exists public.is_verified();
drop function if exists public.is_admin();

-- 7. Drop Phase 1 tables (children before parents)
drop table if exists public.search_rate_limits;
drop table if exists public.follows;
drop table if exists public.verification_requests;
drop table if exists public.admins;
drop table if exists public.college_domains;

-- 8. Drop Phase 1 indexes, constraints & columns on public.profiles
drop index if exists public.idx_profiles_verified_college_name;
drop index if exists public.idx_profiles_verified_college_handle;
drop index if exists public.idx_profiles_handle_lower_unique;

alter table public.profiles drop constraint if exists profiles_branch_length_check;
alter table public.profiles drop constraint if exists profiles_handle_format_check;
alter table public.profiles drop constraint if exists profiles_verification_status_check;

alter table public.profiles
  drop column if exists branch,
  drop column if exists college_normalized,
  drop column if exists require_follow_approval,
  drop column if exists handle_changed_at,
  drop column if exists handle,
  drop column if exists rejection_reason,
  drop column if exists verified_at,
  drop column if exists verification_status;
