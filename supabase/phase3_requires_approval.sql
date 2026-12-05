-- Phase 3 SQL Operations Requiring Explicit User Approval
-- Review and run in Supabase SQL Editor:

-- 1. Extend public.events category check to support all Phase 3 event categories natively
alter table public.events
  drop constraint if exists events_category_check;

alter table public.events
  add constraint events_category_check
  check (category in (
    'hackathon', 'fest', 'workshop', 'club', 'sports', 'other',
    'college', 'city', 'competition', 'festival'
  ));

-- 2. Note: Pending Phase 1 & Phase 2 SQL items remain in supabase/phase2_requires_approval.sql
-- (public.username_change_history RLS, profiles.require_follow_approval default, events count sync).
