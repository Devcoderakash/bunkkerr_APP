-- Phase 2 — Social Experience Migration
-- Adds 24h text stories, views, reactions, story-reply metadata,
-- current vibe + vibe history, server-side Vibe Match recommendations,
-- real-data counts RPCs, and story/user moderation + banned terms management.

-- ============================================================================
-- 1. TABLES & INDEXES
-- ============================================================================

create table if not exists public.stories (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references public.profiles(id) on delete cascade,
  text text not null check (char_length(trim(text)) between 1 and 200),
  gradient_id text not null default 'violet_pulse'
    check (gradient_id in ('violet_pulse', 'sunset_peach', 'ocean_sky', 'mint_glow', 'berry_rose', 'midnight_ink')),
  mood_tag text not null
    check (mood_tag in ('Locked In', 'Bored', 'Hungry', 'Missing Class', 'Weekend Mode', 'Exploring', 'Chilling')),
  audience text not null default 'college'
    check (audience in ('college', 'followers', 'buddies', 'girls_only')),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours'),
  is_hidden boolean not null default false,
  hidden_reason text
);

create index if not exists idx_stories_active_feed
  on public.stories(expires_at desc, created_at desc)
  where is_hidden = false;

create index if not exists idx_stories_author_created
  on public.stories(author_id, created_at desc);

create table if not exists public.story_views (
  story_id uuid not null references public.stories(id) on delete cascade,
  viewer_id uuid not null references public.profiles(id) on delete cascade,
  viewed_at timestamptz not null default now(),
  primary key (story_id, viewer_id)
);

create index if not exists idx_story_views_viewer
  on public.story_views(viewer_id, viewed_at desc);

create table if not exists public.story_reactions (
  story_id uuid not null references public.stories(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  emoji text not null check (emoji in ('❤️', '😂', '🔥', '😭', '👀', '💜')),
  updated_at timestamptz not null default now(),
  primary key (story_id, user_id)
);

create table if not exists public.story_reply_metadata (
  message_id uuid primary key references public.messages(id) on delete cascade,
  story_id uuid references public.stories(id) on delete set null,
  story_author_id uuid references public.profiles(id) on delete set null,
  story_text text not null,
  story_mood text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.user_vibes (
  user_id uuid primary key references public.profiles(id) on delete cascade,
  vibe_key text not null
    check (vibe_key in ('studying', 'chilling', 'exploring', 'hungry', 'bored', 'looking_for_company')),
  note text check (note is null or char_length(trim(note)) <= 100),
  updated_at timestamptz not null default now()
);

create table if not exists public.vibe_history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  vibe_key text not null
    check (vibe_key in ('studying', 'chilling', 'exploring', 'hungry', 'bored', 'looking_for_company')),
  note text,
  created_at timestamptz not null default now()
);

create index if not exists idx_vibe_history_user_created
  on public.vibe_history(user_id, created_at desc);

create table if not exists public.moderation_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  target_type text not null check (target_type in ('story', 'user')),
  target_id uuid not null,
  reason text not null default '' check (char_length(reason) <= 200),
  status text not null default 'pending' check (status in ('pending', 'dismissed', 'action_taken')),
  reviewed_by uuid references public.profiles(id) on delete set null,
  reviewed_at timestamptz,
  moderator_note text,
  created_at timestamptz not null default now(),
  unique (reporter_id, target_type, target_id)
);

create index if not exists idx_moderation_reports_status_created
  on public.moderation_reports(status, created_at desc);

-- ============================================================================
-- 2. LOCK DOWN DIRECT TABLE ACCESS (ENABLE RLS + RESTRICTIVE GRANTS)
-- ============================================================================

alter table public.stories enable row level security;
alter table public.story_views enable row level security;
alter table public.story_reactions enable row level security;
alter table public.story_reply_metadata enable row level security;
alter table public.user_vibes enable row level security;
alter table public.vibe_history enable row level security;
alter table public.moderation_reports enable row level security;

-- Lock raw tables behind SECURITY DEFINER RPCs for strict audience/expiry/anti-abuse checks,
-- while granting safe self/participant SELECT where needed.
revoke all on public.stories from public, anon, authenticated;
revoke all on public.story_views from public, anon, authenticated;
revoke all on public.story_reactions from public, anon, authenticated;
revoke all on public.story_reply_metadata from public, anon, authenticated;
revoke all on public.user_vibes from public, anon, authenticated;
revoke all on public.vibe_history from public, anon, authenticated;
revoke all on public.moderation_reports from public, anon, authenticated;

create policy "Participants read story reply metadata"
  on public.story_reply_metadata for select
  using (
    exists (
      select 1
      from public.messages m
      join public.conversations c on c.id = m.conversation_id
      where m.id = story_reply_metadata.message_id
        and auth.uid() in (c.user_a, c.user_b)
    )
  );
grant select on public.story_reply_metadata to authenticated;

create policy "Users read own vibe"
  on public.user_vibes for select
  using (auth.uid() = user_id);
grant select, delete on public.user_vibes to authenticated;

create policy "Users delete own active vibe"
  on public.user_vibes for delete
  using (auth.uid() = user_id);

create policy "Users read own vibe history"
  on public.vibe_history for select
  using (auth.uid() = user_id);
grant select on public.vibe_history to authenticated;

create policy "Users delete own story reaction"
  on public.story_reactions for delete
  using (auth.uid() = user_id);
grant select, delete on public.story_reactions to authenticated;

create policy "Admins manage banned terms"
  on public.banned_terms for all
  using (public.is_admin())
  with check (public.is_admin());
grant select, insert, delete on public.banned_terms to authenticated;

-- Baseline banned terms for moderation safety (only inserts if missing).
insert into public.banned_terms (term)
values
  ('fuck'),
  ('shit'),
  ('bitch'),
  ('asshole'),
  ('bastard'),
  ('chutiya'),
  ('madarchod'),
  ('bhenchod'),
  ('harami'),
  ('kamina'),
  ('kill yourself'),
  ('kys'),
  ('nude'),
  ('nudes'),
  ('send pics'),
  ('whatsapp me'),
  ('telegram me')
on conflict (term) do nothing;

-- ============================================================================
-- 3. AUTHORIZATION & AUDIENCE HELPER
-- ============================================================================

create or replace function public.can_view_story(p_viewer_id uuid, p_story_id uuid)
returns boolean
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_story record;
  v_viewer_college text;
  v_author_college text;
  v_viewer_verified boolean;
  v_author_verified boolean;
begin
  if p_viewer_id is null or p_story_id is null then
    return false;
  end if;

  select s.id, s.author_id, s.audience, s.expires_at, s.is_hidden
  into v_story
  from public.stories s
  where s.id = p_story_id;

  if not found then
    return false;
  end if;

  if v_story.expires_at <= now() then
    return false;
  end if;

  -- Author can still see own non-expired story even if under moderation review; others cannot if hidden.
  if v_story.author_id = p_viewer_id then
    return exists (
      select 1 from public.profiles p
      where p.id = p_viewer_id
        and p.verification_status = 'approved'
        and p.is_verified = true
    );
  end if;

  if v_story.is_hidden then
    return false;
  end if;

  if public.is_blocked_between(p_viewer_id, v_story.author_id) then
    return false;
  end if;

  select
    (p.verification_status = 'approved' and p.is_verified = true),
    coalesce(nullif(trim(p.college_normalized), ''), regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g'))
  into v_viewer_verified, v_viewer_college
  from public.profiles p
  where p.id = p_viewer_id;

  select
    (p.verification_status = 'approved' and p.is_verified = true),
    coalesce(nullif(trim(p.college_normalized), ''), regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g'))
  into v_author_verified, v_author_college
  from public.profiles p
  where p.id = v_story.author_id;

  if not coalesce(v_viewer_verified, false) or not coalesce(v_author_verified, false) then
    return false;
  end if;

  if v_viewer_college is null or v_author_college is null or v_viewer_college <> v_author_college then
    return false;
  end if;

  if v_story.audience = 'college' then
    return true;
  elsif v_story.audience = 'followers' then
    return exists (
      select 1
      from public.follows f
      where f.follower_id = p_viewer_id
        and f.following_id = v_story.author_id
        and f.status = 'accepted'
    );
  elsif v_story.audience = 'buddies' then
    return exists (
      select 1
      from public.buddy_requests br
      where br.status = 'accepted'
        and (
          (br.sender_id = p_viewer_id and br.receiver_id = v_story.author_id)
          or (br.sender_id = v_story.author_id and br.receiver_id = p_viewer_id)
        )
    );
  elsif v_story.audience = 'girls_only' then
    return public.is_female(p_viewer_id) and public.is_female(v_story.author_id);
  end if;

  return false;
end;
$$;

revoke all on function public.can_view_story(uuid, uuid) from public, anon;
grant execute on function public.can_view_story(uuid, uuid) to authenticated;

-- ============================================================================
-- 4. STORIES RPCs
-- ============================================================================

create or replace function public.create_story(
  p_text text,
  p_gradient_id text default 'violet_pulse',
  p_mood_tag text default 'Chilling',
  p_audience text default 'college'
)
returns table(
  id uuid,
  author_id uuid,
  text text,
  gradient_id text,
  mood_tag text,
  audience text,
  created_at timestamptz,
  expires_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_text text := trim(regexp_replace(coalesce(p_text, ''), '\s+', ' ', 'g'));
  v_grad text := trim(coalesce(p_gradient_id, 'violet_pulse'));
  v_mood text := trim(coalesce(p_mood_tag, 'Chilling'));
  v_aud text := trim(coalesce(p_audience, 'college'));
  v_today_count int;
  v_row public.stories%rowtype;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if char_length(v_text) < 1 or char_length(v_text) > 200 then
    raise exception 'invalid_story_text';
  end if;

  if v_grad not in ('violet_pulse', 'sunset_peach', 'ocean_sky', 'mint_glow', 'berry_rose', 'midnight_ink') then
    raise exception 'invalid_gradient';
  end if;

  if v_mood not in ('Locked In', 'Bored', 'Hungry', 'Missing Class', 'Weekend Mode', 'Exploring', 'Chilling') then
    raise exception 'invalid_mood';
  end if;

  if v_aud not in ('college', 'followers', 'buddies', 'girls_only') then
    raise exception 'invalid_audience';
  end if;

  if v_aud = 'girls_only' and not public.is_female(v_uid) then
    raise exception 'girls_only_ineligible';
  end if;

  perform public.assert_clean_text(v_text);

  select count(*)::int
  into v_today_count
  from public.stories s
  where s.author_id = v_uid
    and s.created_at >= date_trunc('day', now() at time zone 'utc') at time zone 'utc';

  if v_today_count >= 5 then
    raise exception 'story_daily_limit';
  end if;

  if exists (
    select 1
    from public.stories s
    where s.author_id = v_uid
      and s.created_at >= now() - interval '10 minutes'
      and lower(trim(s.text)) = lower(v_text)
  ) then
    raise exception 'duplicate_story';
  end if;

  insert into public.stories (author_id, text, gradient_id, mood_tag, audience, created_at, expires_at)
  values (v_uid, v_text, v_grad, v_mood, v_aud, now(), now() + interval '24 hours')
  returning * into v_row;

  return query
  select
    v_row.id,
    v_row.author_id,
    v_row.text,
    v_row.gradient_id,
    v_row.mood_tag,
    v_row.audience,
    v_row.created_at,
    v_row.expires_at;
end;
$$;

revoke all on function public.create_story(text, text, text, text) from public, anon;
grant execute on function public.create_story(text, text, text, text) to authenticated;

create or replace function public.delete_story(p_story_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_updated uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  update public.stories
  set expires_at = now() - interval '1 second',
      is_hidden = true,
      hidden_reason = 'deleted_by_author'
  where id = p_story_id
    and author_id = v_uid
  returning id into v_updated;

  if v_updated is null then
    raise exception 'story_not_found';
  end if;
end;
$$;

revoke all on function public.delete_story(uuid) from public, anon;
grant execute on function public.delete_story(uuid) to authenticated;

create or replace function public.get_story_feed(p_author_id uuid default null)
returns table(
  id uuid,
  author_id uuid,
  author_name text,
  author_handle text,
  author_emoji text,
  author_avatar_url text,
  author_college text,
  author_year text,
  author_verified boolean,
  text text,
  gradient_id text,
  mood_tag text,
  audience text,
  created_at timestamptz,
  expires_at timestamptz,
  has_viewed boolean,
  my_reaction text,
  view_count integer,
  reaction_counts jsonb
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

  if not public.is_verified() then
    return;
  end if;

  return query
  select
    s.id,
    s.author_id,
    p.name as author_name,
    p.handle as author_handle,
    p.emoji_avatar as author_emoji,
    p.avatar_url as author_avatar_url,
    p.college as author_college,
    p.year as author_year,
    (p.verification_status = 'approved' and p.is_verified = true) as author_verified,
    s.text,
    s.gradient_id,
    s.mood_tag,
    s.audience,
    s.created_at,
    s.expires_at,
    (
      s.author_id = v_uid
      or exists (
        select 1 from public.story_views sv
        where sv.story_id = s.id and sv.viewer_id = v_uid
      )
    ) as has_viewed,
    (
      select sr.emoji
      from public.story_reactions sr
      where sr.story_id = s.id and sr.user_id = v_uid
      limit 1
    ) as my_reaction,
    -- Never expose view counts to anyone other than the story author.
    case
      when s.author_id = v_uid then (
        select count(*)::int
        from public.story_views sv
        join public.profiles vp on vp.id = sv.viewer_id
        where sv.story_id = s.id
          and not public.is_blocked_between(v_uid, sv.viewer_id)
          and vp.verification_status = 'approved'
          and vp.is_verified = true
      )
      else 0
    end as view_count,
    coalesce((
      select jsonb_object_agg(agg.emoji, agg.cnt)
      from (
        select sr.emoji, count(*)::int as cnt
        from public.story_reactions sr
        where sr.story_id = s.id
          and not public.is_blocked_between(v_uid, sr.user_id)
        group by sr.emoji
      ) agg
    ), '{}'::jsonb) as reaction_counts
  from public.stories s
  join public.profiles p on p.id = s.author_id
  where (p_author_id is null or s.author_id = p_author_id)
    and public.can_view_story(v_uid, s.id)
  order by s.created_at asc;
end;
$$;

revoke all on function public.get_story_feed(uuid) from public, anon;
grant execute on function public.get_story_feed(uuid) to authenticated;

create or replace function public.record_story_view(p_story_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_author uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.can_view_story(v_uid, p_story_id) then
    raise exception 'story_unavailable';
  end if;

  select author_id into v_author from public.stories where id = p_story_id;
  if v_author is null or v_author = v_uid then
    return;
  end if;

  insert into public.story_views (story_id, viewer_id, viewed_at)
  values (p_story_id, v_uid, now())
  on conflict (story_id, viewer_id) do nothing;
end;
$$;

revoke all on function public.record_story_view(uuid) from public, anon;
grant execute on function public.record_story_view(uuid) to authenticated;

create or replace function public.get_story_viewers(p_story_id uuid)
returns table(
  viewer_id uuid,
  name text,
  handle text,
  emoji_avatar text,
  avatar_url text,
  reaction_emoji text,
  viewed_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_author uuid;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  select s.author_id into v_author
  from public.stories s
  where s.id = p_story_id
    and s.expires_at > now();

  if v_author is null then
    raise exception 'story_not_found';
  end if;

  if v_author <> v_uid then
    raise exception 'forbidden';
  end if;

  return query
  select
    p.id as viewer_id,
    p.name,
    p.handle,
    p.emoji_avatar,
    p.avatar_url,
    (
      select sr.emoji
      from public.story_reactions sr
      where sr.story_id = p_story_id and sr.user_id = p.id
      limit 1
    ) as reaction_emoji,
    sv.viewed_at
  from public.story_views sv
  join public.profiles p on p.id = sv.viewer_id
  where sv.story_id = p_story_id
    and p.verification_status = 'approved'
    and p.is_verified = true
    and not public.is_blocked_between(v_uid, p.id)
  order by sv.viewed_at desc;
end;
$$;

revoke all on function public.get_story_viewers(uuid) from public, anon;
grant execute on function public.get_story_viewers(uuid) to authenticated;

create or replace function public.react_to_story(
  p_story_id uuid,
  p_emoji text
)
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_emoji text := trim(coalesce(p_emoji, ''));
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.can_view_story(v_uid, p_story_id) then
    raise exception 'story_unavailable';
  end if;

  if v_emoji not in ('❤️', '😂', '🔥', '😭', '👀', '💜') then
    raise exception 'invalid_reaction';
  end if;

  insert into public.story_reactions (story_id, user_id, emoji, updated_at)
  values (p_story_id, v_uid, v_emoji, now())
  on conflict (story_id, user_id) do update
    set emoji = excluded.emoji,
        updated_at = now();

  return v_emoji;
end;
$$;

revoke all on function public.react_to_story(uuid, text) from public, anon;
grant execute on function public.react_to_story(uuid, text) to authenticated;

create or replace function public.reply_to_story(
  p_story_id uuid,
  p_text text
)
returns table(
  conversation_id uuid,
  message_id uuid,
  sent_at timestamptz,
  story_text text,
  story_mood text
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_clean text := trim(coalesce(p_text, ''));
  v_story record;
  v_conv_id uuid;
  v_msg_id uuid;
  v_sent_at timestamptz;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if char_length(v_clean) < 1 or char_length(v_clean) > 2000 then
    raise exception 'invalid_message';
  end if;

  if not public.can_view_story(v_uid, p_story_id) then
    raise exception 'story_unavailable';
  end if;

  select s.id, s.author_id, s.text, s.mood_tag
  into v_story
  from public.stories s
  where s.id = p_story_id;

  if v_story.author_id = v_uid then
    raise exception 'cannot_reply_own_story';
  end if;

  perform public.assert_clean_text(v_clean);

  v_conv_id := public.get_or_create_conversation(v_story.author_id);

  insert into public.messages (conversation_id, sender_id, text)
  values (v_conv_id, v_uid, v_clean)
  returning id, public.messages.sent_at into v_msg_id, v_sent_at;

  insert into public.story_reply_metadata (
    message_id,
    story_id,
    story_author_id,
    story_text,
    story_mood
  )
  values (
    v_msg_id,
    v_story.id,
    v_story.author_id,
    v_story.text,
    v_story.mood_tag
  );

  return query
  select v_conv_id, v_msg_id, v_sent_at, v_story.text, v_story.mood_tag;
end;
$$;

revoke all on function public.reply_to_story(uuid, text) from public, anon;
grant execute on function public.reply_to_story(uuid, text) to authenticated;

-- ============================================================================
-- 5. VIBE SYSTEM & VIBE MATCH RPCs
-- ============================================================================

create or replace function public.get_my_vibe()
returns table(
  vibe_key text,
  note text,
  updated_at timestamptz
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
  select uv.vibe_key, uv.note, uv.updated_at
  from public.user_vibes uv
  where uv.user_id = v_uid;
end;
$$;

revoke all on function public.get_my_vibe() from public, anon;
grant execute on function public.get_my_vibe() to authenticated;

create or replace function public.set_my_vibe(
  p_vibe_key text,
  p_note text default null
)
returns table(
  vibe_key text,
  note text,
  updated_at timestamptz
)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_vibe text := lower(trim(coalesce(p_vibe_key, '')));
  v_note text := nullif(trim(coalesce(p_note, '')), '');
  v_ts timestamptz := now();
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if v_vibe not in ('studying', 'chilling', 'exploring', 'hungry', 'bored', 'looking_for_company') then
    raise exception 'invalid_vibe';
  end if;

  if v_note is not null then
    if char_length(v_note) > 100 then
      raise exception 'invalid_note';
    end if;
    perform public.assert_clean_text(v_note);
  end if;

  insert into public.user_vibes (user_id, vibe_key, note, updated_at)
  values (v_uid, v_vibe, v_note, v_ts)
  on conflict (user_id) do update
    set vibe_key = excluded.vibe_key,
        note = excluded.note,
        updated_at = excluded.updated_at;

  insert into public.vibe_history (user_id, vibe_key, note, created_at)
  values (v_uid, v_vibe, v_note, v_ts);

  return query select v_vibe, v_note, v_ts;
end;
$$;

revoke all on function public.set_my_vibe(text, text) from public, anon;
grant execute on function public.set_my_vibe(text, text) to authenticated;

create or replace function public.clear_my_vibe()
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

  delete from public.user_vibes
  where user_id = v_uid;
end;
$$;

revoke all on function public.clear_my_vibe() from public, anon;
grant execute on function public.clear_my_vibe() to authenticated;

create or replace function public.get_vibe_matches(
  p_girls_only boolean default false,
  p_limit integer default 20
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
  current_vibe text,
  vibe_note text,
  mutual_count integer,
  shared_interests text[],
  match_reasons text[],
  match_score integer
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_me record;
  v_my_college text;
  v_my_vibe text;
  v_limit int := greatest(1, least(coalesce(p_limit, 20), 40));
  v_verified_peers int;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    return;
  end if;

  if p_girls_only and not public.is_female(v_uid) then
    raise exception 'girls_only_ineligible';
  end if;

  select
    p.id,
    p.college,
    coalesce(nullif(trim(p.college_normalized), ''), regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')) as college_norm,
    p.branch,
    p.year,
    coalesce(p.interests, '{}'::text[]) as interests
  into v_me
  from public.profiles p
  where p.id = v_uid;

  if not found or v_me.college_norm is null then
    return;
  end if;

  v_my_college := v_me.college_norm;

  select uv.vibe_key into v_my_vibe
  from public.user_vibes uv
  where uv.user_id = v_uid;

  -- Require meaningful real campus context: verified peer pool or shared activity signals.
  select count(*)::int
  into v_verified_peers
  from public.profiles p
  where p.id <> v_uid
    and p.verification_status = 'approved'
    and p.is_verified = true
    and not public.is_blocked_between(v_uid, p.id);

  if v_verified_peers = 0 then
    return;
  end if;

  return query
  with candidates as (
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
      uv.vibe_key as current_vibe,
      uv.note as vibe_note,
      coalesce((
        select array_agg(distinct i order by i)
        from unnest(coalesce(p.interests, '{}'::text[])) i
        where exists (
          select 1 from unnest(v_me.interests) mi
          where lower(trim(mi)) = lower(trim(i))
        )
      ), '{}'::text[]) as shared_interests_arr,
      (
        coalesce(nullif(trim(p.college_normalized), ''), regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')) = v_my_college
      ) as same_college,
      (
        v_me.branch is not null and p.branch is not null
        and lower(trim(v_me.branch)) = lower(trim(p.branch))
      ) as same_branch,
      (v_me.year = p.year) as same_year,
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
      ), 0) as mutual_cnt,
      coalesce((
        select array_agg(e.title order by e.date_time asc)
        from public.event_registrations r1
        join public.event_registrations r2 on r2.event_id = r1.event_id and r2.user_id = p.id
        join public.events e on e.id = r1.event_id
        where r1.user_id = v_uid
      ), '{}'::text[]) as shared_events_arr,
      exists (
        select 1
        from public.vibe_history vh1
        join public.vibe_history vh2
          on vh2.vibe_key = vh1.vibe_key
         and vh2.user_id = p.id
         and vh2.created_at >= now() - interval '7 days'
        where vh1.user_id = v_uid
          and vh1.created_at >= now() - interval '7 days'
      ) as shared_recent_vibe
    from public.profiles p
    left join public.user_vibes uv on uv.user_id = p.id
    where p.id <> v_uid
      and p.verification_status = 'approved'
      and p.is_verified = true
      and not public.is_blocked_between(v_uid, p.id)
      and not exists (
        select 1
        from public.follows f
        where f.follower_id = v_uid
          and f.following_id = p.id
          and f.status = 'accepted'
      )
      and (not p_girls_only or public.is_female(p.id))
  ),
  scored as (
    select
      c.*,
      (
        array_remove(array[
          case
            when array_length(c.shared_interests_arr, 1) >= 2 then
              'You both love ' || c.shared_interests_arr[1] || ' & ' || c.shared_interests_arr[2]
            when array_length(c.shared_interests_arr, 1) = 1 then
              'You both are interested in ' || c.shared_interests_arr[1]
            else null
          end,
          case
            when v_my_vibe is not null and c.current_vibe = v_my_vibe then
              'Both on "' || replace(initcap(replace(c.current_vibe, '_', ' ')), 'Looking For Company', 'Looking for company') || '" vibe right now'
            when c.shared_recent_vibe then
              'Matched similar vibes recently'
            else null
          end,
          case
            when array_length(c.shared_events_arr, 1) >= 1 then
              'Both registered for ' || c.shared_events_arr[1]
            else null
          end,
          case
            when c.mutual_cnt > 0 then
              c.mutual_cnt || ' mutual follower' || case when c.mutual_cnt = 1 then '' else 's' end
            else null
          end,
          case
            when c.same_college and c.same_branch and c.same_year then
              'Same college, branch & ' || c.year || ' year'
            when c.same_college and c.same_branch then
              'Same college & ' || c.branch || ' branch'
            when c.same_college and c.same_year then
              'Same college & ' || c.year || ' year'
            else null
          end
        ], null)
      ) as reasons,
      (
        coalesce(array_length(c.shared_interests_arr, 1), 0) * 20
        + case when v_my_vibe is not null and c.current_vibe = v_my_vibe then 25 else 0 end
        + case when c.shared_recent_vibe then 10 else 0 end
        + coalesce(array_length(c.shared_events_arr, 1), 0) * 20
        + least(c.mutual_cnt, 5) * 12
        + case when c.same_college and c.same_branch then 15 else 0 end
        + case when c.same_college and c.same_year then 10 else 0 end
      )::int as score
    from candidates c
    where c.same_college
       or array_length(c.shared_interests_arr, 1) >= 1
       or array_length(c.shared_events_arr, 1) >= 1
       or c.mutual_cnt >= 1
  )
  select
    s.id,
    s.handle,
    s.name,
    s.emoji_avatar,
    s.avatar_url,
    s.college,
    s.year,
    s.branch,
    s.is_verified,
    s.current_vibe,
    s.vibe_note,
    s.mutual_cnt,
    s.shared_interests_arr,
    s.reasons,
    s.score
  from scored s
  where array_length(s.reasons, 1) >= 1
    and s.score > 0
  order by s.score desc, s.mutual_cnt desc, lower(s.name) asc
  limit v_limit;
end;
$$;

revoke all on function public.get_vibe_matches(boolean, integer) from public, anon;
grant execute on function public.get_vibe_matches(boolean, integer) to authenticated;

-- ============================================================================
-- 6. REAL DATA COUNTS HELPERS
-- ============================================================================

create or replace function public.get_daily_plan_counts()
returns table(
  plan_type text,
  student_count integer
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

  if not public.is_verified() then
    return;
  end if;

  select coalesce(nullif(trim(p.college_normalized), ''), regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g'))
  into v_my_college
  from public.profiles p
  where p.id = v_uid;

  return query
  select dp.plan_type, count(*)::int as student_count
  from public.daily_plans dp
  join public.profiles p on p.id = dp.user_id
  where dp.plan_date = current_date
    and dp.user_id <> v_uid
    and p.verification_status = 'approved'
    and p.is_verified = true
    and not public.is_blocked_between(v_uid, dp.user_id)
    and (
      v_my_college is null
      or coalesce(nullif(trim(p.college_normalized), ''), regexp_replace(lower(trim(p.college)), '\s+', ' ', 'g')) = v_my_college
    )
  group by dp.plan_type;
end;
$$;

revoke all on function public.get_daily_plan_counts() from public, anon;
grant execute on function public.get_daily_plan_counts() to authenticated;

create or replace function public.get_event_real_counts()
returns table(
  event_id uuid,
  real_count integer
)
language sql
stable
security definer
set search_path = public
as $$
  select e.id as event_id, count(er.user_id)::int as real_count
  from public.events e
  left join public.event_registrations er on er.event_id = e.id
  group by e.id;
$$;

revoke all on function public.get_event_real_counts() from public, anon;
grant execute on function public.get_event_real_counts() to authenticated;

-- ============================================================================
-- 7. MODERATION & REPORTING RPCs (STORY + USER + ADMIN REVIEW)
-- ============================================================================

create or replace function public.submit_moderation_report(
  p_target_type text,
  p_target_id uuid,
  p_reason text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_type text := lower(trim(coalesce(p_target_type, '')));
  v_reason text := left(trim(coalesce(p_reason, '')), 200);
  v_owner uuid;
  v_recent_count int;
  v_distinct_trusted_reporters int;
begin
  if v_uid is null then
    raise exception 'Not authenticated';
  end if;

  if not public.is_verified() then
    raise exception 'not_verified';
  end if;

  if v_type not in ('story', 'user') or p_target_id is null then
    raise exception 'invalid_report_type';
  end if;

  if v_type = 'story' then
    select s.author_id into v_owner
    from public.stories s
    where s.id = p_target_id;
  else
    select p.id into v_owner
    from public.profiles p
    where p.id = p_target_id
      and p.verification_status = 'approved'
      and p.is_verified = true;
  end if;

  if v_owner is null then
    raise exception 'target_not_found';
  end if;

  if v_owner = v_uid then
    raise exception 'invalid_target';
  end if;

  if char_length(v_reason) > 0 then
    perform public.assert_clean_text(v_reason);
  end if;

  select count(*)::int
  into v_recent_count
  from public.moderation_reports mr
  where mr.reporter_id = v_uid
    and mr.created_at >= now() - interval '24 hours';

  if v_recent_count >= 10 then
    raise exception 'rate_limited';
  end if;

  insert into public.moderation_reports (reporter_id, target_type, target_id, reason)
  values (v_uid, v_type, p_target_id, v_reason)
  on conflict (reporter_id, target_type, target_id) do nothing;

  -- Safeguard against brigading/report abuse:
  -- Only temporarily hide a story (pending moderator review) when >= 3 distinct verified accounts
  -- older than 24 hours report it. Never automatically suspend or ban users on report count alone.
  if v_type = 'story' then
    select count(distinct mr.reporter_id)::int
    into v_distinct_trusted_reporters
    from public.moderation_reports mr
    join public.profiles rp on rp.id = mr.reporter_id
    where mr.target_type = 'story'
      and mr.target_id = p_target_id
      and mr.status = 'pending'
      and rp.verification_status = 'approved'
      and rp.is_verified = true
      and rp.created_at <= now() - interval '24 hours';

    if v_distinct_trusted_reporters >= 3 then
      update public.stories
      set is_hidden = true,
          hidden_reason = 'pending_review'
      where id = p_target_id
        and is_hidden = false;
    end if;
  end if;
end;
$$;

revoke all on function public.submit_moderation_report(text, uuid, text) from public, anon;
grant execute on function public.submit_moderation_report(text, uuid, text) to authenticated;

create or replace function public.admin_list_moderation_reports(
  p_status text default 'pending'
)
returns table(
  id uuid,
  target_type text,
  target_id uuid,
  reason text,
  status text,
  created_at timestamptz,
  reviewed_at timestamptz,
  moderator_note text,
  reporter_name text,
  reporter_handle text,
  target_name text,
  target_handle text,
  story_text text,
  story_hidden boolean,
  report_count integer
)
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_status text := lower(trim(coalesce(p_status, 'pending')));
begin
  if not public.is_admin() then
    raise exception 'not_admin';
  end if;

  return query
  select
    mr.id,
    mr.target_type,
    mr.target_id,
    mr.reason,
    mr.status,
    mr.created_at,
    mr.reviewed_at,
    mr.moderator_note,
    rp.name as reporter_name,
    rp.handle as reporter_handle,
    coalesce(tp.name, sp.name, 'Removed content') as target_name,
    coalesce(tp.handle, sp.handle) as target_handle,
    st.text as story_text,
    coalesce(st.is_hidden, false) as story_hidden,
    (
      select count(distinct mr2.reporter_id)::int
      from public.moderation_reports mr2
      where mr2.target_type = mr.target_type
        and mr2.target_id = mr.target_id
    ) as report_count
  from public.moderation_reports mr
  join public.profiles rp on rp.id = mr.reporter_id
  left join public.profiles tp on mr.target_type = 'user' and tp.id = mr.target_id
  left join public.stories st on mr.target_type = 'story' and st.id = mr.target_id
  left join public.profiles sp on sp.id = st.author_id
  where v_status = 'all' or mr.status = v_status
  order by mr.created_at desc
  limit 100;
end;
$$;

revoke all on function public.admin_list_moderation_reports(text) from public, anon;
grant execute on function public.admin_list_moderation_reports(text) to authenticated;

create or replace function public.admin_review_moderation_report(
  p_report_id uuid,
  p_action text,
  p_note text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_action text := lower(trim(coalesce(p_action, '')));
  v_note text := left(trim(coalesce(p_note, '')), 240);
  v_rep public.moderation_reports%rowtype;
begin
  if not public.is_admin() then
    raise exception 'not_admin';
  end if;

  if v_action not in ('dismiss', 'hide_story', 'action_taken') then
    raise exception 'invalid_action';
  end if;

  select * into v_rep
  from public.moderation_reports
  where id = p_report_id;

  if not found then
    raise exception 'report_not_found';
  end if;

  if v_rep.target_type = 'story' then
    if v_action = 'dismiss' then
      update public.stories
      set is_hidden = false,
          hidden_reason = null
      where id = v_rep.target_id;
    elsif v_action = 'hide_story' then
      update public.stories
      set is_hidden = true,
          hidden_reason = 'moderator_hidden'
      where id = v_rep.target_id;
    end if;
  end if;

  update public.moderation_reports
  set status = case when v_action = 'dismiss' then 'dismissed' else 'action_taken' end,
      reviewed_by = v_uid,
      reviewed_at = now(),
      moderator_note = nullif(v_note, '')
  where target_type = v_rep.target_type
    and target_id = v_rep.target_id
    and status = 'pending';
end;
$$;

revoke all on function public.admin_review_moderation_report(uuid, text, text) from public, anon;
grant execute on function public.admin_review_moderation_report(uuid, text, text) to authenticated;

create or replace function public.admin_list_banned_terms()
returns table(term text)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then
    raise exception 'not_admin';
  end if;

  return query
  select bt.term
  from public.banned_terms bt
  order by lower(bt.term) asc;
end;
$$;

revoke all on function public.admin_list_banned_terms() from public, anon;
grant execute on function public.admin_list_banned_terms() to authenticated;

create or replace function public.admin_manage_banned_term(
  p_term text,
  p_add boolean default true
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_term text := lower(trim(coalesce(p_term, '')));
begin
  if not public.is_admin() then
    raise exception 'not_admin';
  end if;

  if char_length(v_term) < 2 or char_length(v_term) > 60 then
    raise exception 'invalid_term';
  end if;

  if p_add then
    insert into public.banned_terms (term)
    values (v_term)
    on conflict (term) do nothing;
  else
    delete from public.banned_terms
    where lower(trim(term)) = v_term;
  end if;
end;
$$;

revoke all on function public.admin_manage_banned_term(text, boolean) from public, anon;
grant execute on function public.admin_manage_banned_term(text, boolean) to authenticated;
