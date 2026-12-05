-- Phase 4: Engagement, Safety, Notifications, Admin Moderation & Hardening
-- Safe additive migration (no destructive table drops or bulk deletes).

-- ============================================================================
-- 1. TABLES & INDEXES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.aura_ledger (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  action_key text NOT NULL CHECK (action_key IN (
    'daily_vibe',
    'confirmed_meetup',
    'helpful_answer_upvote',
    'received_kudos',
    'verified_event',
    'story_participation'
  )),
  points integer NOT NULL CHECK (points > 0 AND points <= 50),
  reference_id text,
  awarded_date date NOT NULL DEFAULT (now() AT TIME ZONE 'Asia/Kolkata')::date,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_aura_ledger_user_date
  ON public.aura_ledger (user_id, awarded_date DESC, created_at DESC);

CREATE UNIQUE INDEX IF NOT EXISTS idx_aura_ledger_unique_ref
  ON public.aura_ledger (user_id, action_key, reference_id)
  WHERE reference_id IS NOT NULL;

CREATE TABLE IF NOT EXISTS public.user_engagement_prefs (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  show_aura_number boolean NOT NULL DEFAULT true,
  streak_recovery_used_month text,
  streak_recovered_dates date[] NOT NULL DEFAULT '{}'::date[],
  timezone_offset_minutes integer NOT NULL DEFAULT 330,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.kudos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  sender_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  receiver_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  kudos_type text NOT NULL CHECK (kudos_type IN (
    'legend',
    'saved_me',
    'great_notes',
    'great_company',
    'helpful_senior'
  )),
  note text NOT NULL DEFAULT '' CHECK (char_length(note) <= 160),
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (sender_id <> receiver_id)
);

CREATE INDEX IF NOT EXISTS idx_kudos_receiver_created
  ON public.kudos (receiver_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_kudos_sender_created
  ON public.kudos (sender_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.daily_drops (
  drop_date date PRIMARY KEY,
  prompt_text text NOT NULL CHECK (char_length(trim(prompt_text)) BETWEEN 5 AND 180),
  category text NOT NULL DEFAULT 'campus',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.daily_drop_responses (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  drop_date date NOT NULL REFERENCES public.daily_drops(drop_date) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  response_text text NOT NULL CHECK (char_length(trim(response_text)) BETWEEN 2 AND 200),
  is_anonymous boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (drop_date, user_id)
);

CREATE INDEX IF NOT EXISTS idx_daily_drop_responses_user
  ON public.daily_drop_responses (user_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.safe_walks (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  walker_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  trusted_buddy_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  destination text NOT NULL CHECK (char_length(trim(destination)) BETWEEN 2 AND 140),
  expected_arrival_at timestamptz NOT NULL,
  status text NOT NULL DEFAULT 'active' CHECK (status IN (
    'active',
    'arrived',
    'missed_alert_sent',
    'cancelled',
    'reviewed'
  )),
  alert_sent_at timestamptz,
  completed_at timestamptz,
  moderator_note text,
  created_at timestamptz NOT NULL DEFAULT now(),
  CHECK (walker_id <> trusted_buddy_id)
);

CREATE INDEX IF NOT EXISTS idx_safe_walks_walker_status
  ON public.safe_walks (walker_id, status, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_safe_walks_buddy_status
  ON public.safe_walks (trusted_buddy_id, status, created_at DESC);

CREATE TABLE IF NOT EXISTS public.sos_trusted_contacts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  contact_user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  contact_name text NOT NULL CHECK (char_length(trim(contact_name)) BETWEEN 2 AND 80),
  contact_phone text CHECK (contact_phone IS NULL OR char_length(trim(contact_phone)) BETWEEN 7 AND 24),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_sos_trusted_contacts_user
  ON public.sos_trusted_contacts (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_sos_trusted_contacts_peer
  ON public.sos_trusted_contacts (contact_user_id);

CREATE TABLE IF NOT EXISTS public.sos_alerts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'active' CHECK (status IN (
    'active',
    'cancelled',
    'resolved',
    'reviewed'
  )),
  share_location boolean NOT NULL DEFAULT false,
  latitude double precision,
  longitude double precision,
  note text NOT NULL DEFAULT '' CHECK (char_length(note) <= 200),
  notified_contact_ids uuid[] NOT NULL DEFAULT '{}'::uuid[],
  triggered_at timestamptz NOT NULL DEFAULT now(),
  resolved_at timestamptz,
  moderator_note text
);

CREATE INDEX IF NOT EXISTS idx_sos_alerts_user_triggered
  ON public.sos_alerts (user_id, triggered_at DESC);

CREATE TABLE IF NOT EXISTS public.notification_preferences (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  follow_requests boolean NOT NULL DEFAULT true,
  follow_accepted boolean NOT NULL DEFAULT true,
  buddy_requests boolean NOT NULL DEFAULT true,
  messages boolean NOT NULL DEFAULT true,
  story_replies boolean NOT NULL DEFAULT true,
  plan_join_requests boolean NOT NULL DEFAULT true,
  plan_approvals boolean NOT NULL DEFAULT true,
  plan_reminders boolean NOT NULL DEFAULT true,
  event_reminders boolean NOT NULL DEFAULT true,
  safe_walk_alerts boolean NOT NULL DEFAULT true,
  sos_alerts boolean NOT NULL DEFAULT true,
  daily_drop boolean NOT NULL DEFAULT false,
  weekly_recap boolean NOT NULL DEFAULT true,
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.device_push_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  token text NOT NULL CHECK (char_length(trim(token)) BETWEEN 16 AND 512),
  platform text NOT NULL DEFAULT 'android' CHECK (platform IN ('android', 'ios', 'web')),
  is_valid boolean NOT NULL DEFAULT true,
  last_seen_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, token)
);

CREATE INDEX IF NOT EXISTS idx_device_push_tokens_user_valid
  ON public.device_push_tokens (user_id, is_valid);

CREATE TABLE IF NOT EXISTS public.push_delivery_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  notif_type text NOT NULL,
  dedup_key text,
  status text NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'sent', 'skipped', 'failed')),
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_push_delivery_log_recipient_created
  ON public.push_delivery_log (recipient_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.banned_users (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  reason text NOT NULL DEFAULT 'Violation of campus community guidelines',
  banned_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_banned_users_created
  ON public.banned_users (created_at DESC);

-- ============================================================================
-- 2. RLS & DIRECT PRIVILEGE HARDENING
-- ============================================================================

ALTER TABLE public.aura_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_engagement_prefs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.kudos ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_drops ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_drop_responses ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.safe_walks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sos_trusted_contacts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sos_alerts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_preferences ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.device_push_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.push_delivery_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.banned_users ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE
  public.aura_ledger,
  public.user_engagement_prefs,
  public.kudos,
  public.daily_drops,
  public.daily_drop_responses,
  public.safe_walks,
  public.sos_trusted_contacts,
  public.sos_alerts,
  public.notification_preferences,
  public.device_push_tokens,
  public.push_delivery_log,
  public.banned_users
FROM anon, authenticated;

GRANT SELECT, INSERT, UPDATE ON TABLE public.notification_preferences TO authenticated;
DROP POLICY IF EXISTS "Users manage own notification prefs" ON public.notification_preferences;
CREATE POLICY "Users manage own notification prefs"
  ON public.notification_preferences
  FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

GRANT SELECT, INSERT, UPDATE ON TABLE public.user_engagement_prefs TO authenticated;
DROP POLICY IF EXISTS "Users manage own engagement prefs" ON public.user_engagement_prefs;
CREATE POLICY "Users manage own engagement prefs"
  ON public.user_engagement_prefs
  FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

GRANT SELECT ON TABLE public.aura_ledger TO authenticated;
DROP POLICY IF EXISTS "Users read own aura ledger" ON public.aura_ledger;
CREATE POLICY "Users read own aura ledger"
  ON public.aura_ledger
  FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid()));

GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.device_push_tokens TO authenticated;
DROP POLICY IF EXISTS "Users manage own push tokens" ON public.device_push_tokens;
CREATE POLICY "Users manage own push tokens"
  ON public.device_push_tokens
  FOR ALL TO authenticated
  USING (user_id = (SELECT auth.uid()))
  WITH CHECK (user_id = (SELECT auth.uid()));

-- ============================================================================
-- 3. SECURITY & INDEX OPTIMIZATIONS ON EXISTING OBJECTS (NON-DESTRUCTIVE)
-- ============================================================================

ALTER FUNCTION public._assert_public_venue(text, text) SET search_path = public;
REVOKE EXECUTE ON FUNCTION public.can_view_meetup_plan(uuid, uuid) FROM public, anon;

CREATE INDEX IF NOT EXISTS idx_blocked_users_blocked_id ON public.blocked_users (blocked_id);
CREATE INDEX IF NOT EXISTS idx_buddy_requests_receiver_id ON public.buddy_requests (receiver_id);
CREATE INDEX IF NOT EXISTS idx_conversations_user_b ON public.conversations (user_b);
CREATE INDEX IF NOT EXISTS idx_event_registrations_user_id ON public.event_registrations (user_id);
CREATE INDEX IF NOT EXISTS idx_event_reminders_user_id ON public.event_reminders (user_id);
CREATE INDEX IF NOT EXISTS idx_saved_events_user_id ON public.saved_events (user_id);
CREATE INDEX IF NOT EXISTS idx_messages_conversation_id ON public.messages (conversation_id, sent_at DESC);
CREATE INDEX IF NOT EXISTS idx_messages_sender_id ON public.messages (sender_id);
CREATE INDEX IF NOT EXISTS idx_jam_participants_user_id ON public.jam_participants (user_id);
CREATE INDEX IF NOT EXISTS idx_meetup_plans_host_id ON public.meetup_plans (host_id);
CREATE INDEX IF NOT EXISTS idx_plan_messages_sender_id ON public.plan_messages (sender_id);
CREATE INDEX IF NOT EXISTS idx_crew_members_user_id ON public.crew_members (user_id);
CREATE INDEX IF NOT EXISTS idx_crew_messages_sender_id ON public.crew_messages (sender_id);
CREATE INDEX IF NOT EXISTS idx_crews_creator_id ON public.crews (creator_id);
CREATE INDEX IF NOT EXISTS idx_circle_checkins_crew_id ON public.circle_checkins (crew_id);
CREATE INDEX IF NOT EXISTS idx_checkin_join_pings_sender_id ON public.checkin_join_pings (sender_id);
CREATE INDEX IF NOT EXISTS idx_event_submissions_submitter_id ON public.event_submissions (submitter_id);
CREATE INDEX IF NOT EXISTS idx_hackathon_team_requests_creator_id ON public.hackathon_team_requests (creator_id);
CREATE INDEX IF NOT EXISTS idx_hackathon_team_joins_applicant_id ON public.hackathon_team_joins (applicant_id);
CREATE INDEX IF NOT EXISTS idx_story_reactions_user_id ON public.story_reactions (user_id);
CREATE INDEX IF NOT EXISTS idx_story_reply_metadata_story_id ON public.story_reply_metadata (story_id);
CREATE INDEX IF NOT EXISTS idx_story_reply_metadata_author_id ON public.story_reply_metadata (story_author_id);
CREATE INDEX IF NOT EXISTS idx_answers_author_id ON public.answers (author_id);
CREATE INDEX IF NOT EXISTS idx_questions_author_id ON public.questions (author_id);

-- Applied server-side via Supabase migrations:
-- 1) phase4_engagement_safety_tables (tables, RLS, security & FK index fixes)
-- 2) phase4_engagement_rpcs (_grant_aura_internal, _compute_campus_title, record_verified_aura_event,
--    get_my_aura_summary, get_user_aura_and_kudos, set_aura_visibility, send_kudos,
--    get_my_streaks, recover_vibe_streak, get_weekly_leaderboards,
--    get_today_daily_drop, submit_daily_drop_response, get_weekly_recap)
-- 3) phase4_safety_admin_rpcs (start_safe_walk, complete_safe_walk, get_safe_walk_state,
--    upsert_sos_trusted_contact, remove_sos_trusted_contact, trigger_sos_alert,
--    resolve_sos_alert, get_sos_state, get_notification_preferences,
--    update_notification_preferences, register_push_token, unregister_push_token,
--    admin_get_platform_analytics, admin_list_users, admin_set_user_ban,
--    admin_list_stories_mod, admin_hide_story, admin_list_plans_mod,
--    admin_update_plan_status, admin_list_mentors, admin_review_mentor,
--    admin_list_safety_incidents, admin_resolve_safety_incident)
