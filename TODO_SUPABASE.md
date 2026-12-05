# Supabase Integration Status

All core services run against live Supabase when `SupabaseConfig.isEnabled` is true (configured via `--dart-define=SUPABASE_URL=...` and `--dart-define=SUPABASE_ANON_KEY=...`, with project defaults compiled cleanly).

## Implemented Services & Database Mapping

- **`SupabaseConfig`** (`lib/services/supabase_config.dart`): Initializes `supabase_flutter` from `--dart-define` credentials and manages session state.
- **`SupabaseAuthService`** (`lib/services/auth_service.dart`): `signInWithPassword`, `signUp` (including `"1st"`, `"2nd"`, `"3rd"`, `"4th"`, `"Alumni"` years) + `profiles` upsert, OTP confirmation, session restoration (`AuthService.restoreCurrentUser`), and `signOut` cleanup.
- **`SupabaseProfileService`** (`lib/services/profile_service.dart`): Reads and updates student profile fields in `public.profiles` (supports `"1st"`–`"4th"` & `"Alumni"`), plus avatar uploads in Storage `avatars`.
- **`SupabasePlanService`** (`lib/services/plan_service.dart`): Upserts, fetches, and clears today's plan in `public.daily_plans` scoped by `(user_id, plan_date)`.
- **`SupabaseMatchService`** (`lib/services/match_service.dart`): Queries same-day same-plan students (`daily_plans` joined with `profiles`, excluding blocked users via RLS + enforcing `girlsOnly` filter), syncs live plan counts, and upserts `public.buddy_requests`.
- **`SupabaseBlockService`** (`lib/services/block_service.dart`): Persists blocks in `public.blocked_users`, removes blocked user conversations, and loads blocked profiles via `get_my_blocked_profiles` RPC.
- **`SupabaseChatService`** (`lib/services/chat_service.dart`): Loads `conversations` + `messages`, creates rooms via `get_or_create_conversation` RPC, subscribes to Supabase Realtime `postgres_changes` on `messages` & `conversations`, and updates `is_read`.
- **`SupabaseEventService`** (`lib/services/event_service.dart`): Queries `public.events` (enforcing `is_girls_only` via RLS), calls `register_for_event` / `cancel_event_registration` RPCs, and toggles `public.saved_events`.
- **`SupabaseCampusFeedService`** (`lib/services/campus_feed_service.dart`): Completes daily quests via `complete_daily_quest` RPC and loads/toggles `public.open_jams` via `toggle_jam_join` RPC.
- **`SeniorService`** (`lib/services/senior_service.dart`): Runs **Ask a Senior** purely on Supabase without dummy data — reading own `mentor_profiles` row via RLS, invoking `SECURITY DEFINER` RPCs (`get_seniors`, `get_senior`, `send_mentor_request`, `respond_mentor_request`, `get_my_requests`, `apply_as_mentor`, `update_mentor_availability`, `post_question`, `get_questions`, `post_answer`, `get_answers`, `toggle_vote`, `report_content`), and subscribing to live Realtime `postgres_changes` on `public.mentor_requests`.
- **`SocialService`, `StoryService`, `VibeService`** (`lib/services/social_service.dart`, `story_service.dart`, `vibe_service.dart`): Bunkkerrs ID (`@handle`), approval-based follow requests, search, 24h stories with owner-only viewer lists, active vibes, and server-scored Vibe Match suggestions.
- **`MeetupPlanService`, `CommunityService`** (`lib/services/meetup_plan_service.dart`, `community_service.dart`): Verified campus/city meetup plans, closed group chat, hackathon team finder, crews (3–6 members), privacy-first check-ins (no GPS), and organizer event submissions.
- **`EngagementService`, `SafetyService`** (`lib/services/engagement_service.dart`, `safety_service.dart`): Server-calculated Aura ledger & anti-farming caps, Campus Titles, Kudos (`Legend`, `Saved Me`, `Great Notes`, `Great Company`, `Helpful Senior`), timezone-aware Streaks (+ monthly recovery), Friends & Crews weekly leaderboards, Daily Drop, Weekly Recap, Safe Walk, SOS trusted contacts & explicit location alerts, Notification Preferences, and `send-push-notification` Edge Function (`supabase/functions/send-push-notification/index.ts`).

## SQL Setup Files

- Core platform schema: [`supabase/schema.sql`](supabase/schema.sql)
- Ask a Senior schema, RPCs, moderation trigger, RLS & Realtime (run Block 1 -> Block 2 -> Block 3): [`supabase/senior_feature.sql`](supabase/senior_feature.sql)
- Phase 1–4 incremental SQL & approval scripts: [`supabase/phase1_social_foundation_gaps.sql`](supabase/phase1_social_foundation_gaps.sql), [`supabase/phase2_social_experience.sql`](supabase/phase2_social_experience.sql), [`supabase/phase3_plans_community.sql`](supabase/phase3_plans_community.sql), [`supabase/phase4_engagement_safety.sql`](supabase/phase4_engagement_safety.sql), [`supabase/phase2_requires_approval.sql`](supabase/phase2_requires_approval.sql), [`supabase/phase3_requires_approval.sql`](supabase/phase3_requires_approval.sql), [`supabase/phase4_requires_approval.sql`](supabase/phase4_requires_approval.sql)
- Clean Ask a Senior rollback script: [`supabase/senior_feature_rollback.sql`](supabase/senior_feature_rollback.sql)
- Admin mentor approval & `banned_terms` SQL examples: [`supabase/approve_mentor.sql`](supabase/approve_mentor.sql)
- Setup guide: [`SUPABASE_SETUP.md`](SUPABASE_SETUP.md)
