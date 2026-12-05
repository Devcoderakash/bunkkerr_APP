-- Phase 4 SQL Operations Requiring Explicit User Approval
-- Review and run in Supabase SQL Editor:

-- 1. Pending Phase 1-3 items (existing table constraints / RLS on username_change_history):
-- See supabase/phase2_requires_approval.sql and supabase/phase3_requires_approval.sql.

-- 2. Security audit: Prevent unverified / non-member direct table reads and fix
-- RLS initialization plan warnings across existing policies by wrapping auth.uid()
-- with (SELECT auth.uid()). Review before executing.
ALTER TABLE public.moderation_reports ENABLE ROW LEVEL SECURITY;

-- 3. Restrict internal SECURITY DEFINER helper functions from direct RPC invocation
-- by authenticated users (only invoked internally by triggers or SECURITY DEFINER RPCs):
REVOKE EXECUTE ON FUNCTION public.can_view_story(uuid, uuid) FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.can_view_meetup_plan(uuid, uuid) FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.assert_clean_text(text, text) FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.enforce_verified_write() FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public._escape_like(text) FROM public, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public._validate_handle_code(text) FROM public, anon, authenticated;
