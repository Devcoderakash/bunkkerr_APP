-- ============================================================================
-- Bunkkerrs "Ask a Senior" Feature — Clean Rollback Script
-- ============================================================================
-- Removes ONLY the tables, functions, trigger, and realtime entry added by
-- supabase/senior_feature.sql. Leaves existing core tables untouched.
-- ============================================================================

-- 1. Remove mentor_requests from supabase_realtime publication (if added)
do $$
begin
  if exists (
    select 1
    from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'mentor_requests'
  ) then
    alter publication supabase_realtime drop table public.mentor_requests;
  end if;
end $$;

-- 2. Drop moderation trigger & policies
drop trigger if exists on_content_report_inserted on public.content_reports;
drop policy if exists "Users read own mentor profile" on public.mentor_profiles;
drop policy if exists "Users read own mentor requests" on public.mentor_requests;

-- 3. Drop Ask a Senior RPCs & helper functions
drop function if exists public.handle_content_report_threshold();
drop function if exists public.report_content(text, uuid, text);
drop function if exists public.toggle_vote(text, uuid);
drop function if exists public.get_answers(uuid);
drop function if exists public.post_answer(uuid, text);
drop function if exists public.get_questions(text, uuid);
drop function if exists public.post_question(text, text, text);
drop function if exists public.update_mentor_availability(boolean, text);
drop function if exists public.apply_as_mentor(text, text[], text, text);
drop function if exists public.get_my_requests();
drop function if exists public.respond_mentor_request(uuid, boolean);
drop function if exists public.send_mentor_request(uuid, text);
drop function if exists public.get_senior(uuid);
drop function if exists public.get_seniors(text, boolean, text);
drop function if exists public.assert_clean_text(text);
drop function if exists public.is_female(uuid);
drop function if exists public.is_blocked_between(uuid, uuid);

-- 4. Drop feature tables (children before parents)
drop table if exists public.content_reports;
drop table if exists public.answer_votes;
drop table if exists public.question_votes;
drop table if exists public.answers;
drop table if exists public.questions;
drop table if exists public.mentor_requests;
drop table if exists public.mentor_profiles;
drop table if exists public.banned_terms;

-- 5. Remove Alumni year check constraint if added by senior_feature.sql
alter table public.profiles drop constraint if exists profiles_year_check;
