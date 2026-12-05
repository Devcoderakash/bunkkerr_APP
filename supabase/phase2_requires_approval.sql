-- Phase 2 SQL Operations Requiring Explicit User Approval
-- Includes existing-table alterations, seeded demo cleanup / count alignment, and Phase 1 pending items.
-- Review and execute manually in Supabase SQL Editor:

-- 1. [Carried over from Phase 1] Enable RLS + self-read policy on username_change_history
alter table public.username_change_history enable row level security;

drop policy if exists "Users read own handle history" on public.username_change_history;
create policy "Users read own handle history"
  on public.username_change_history for select
  using (auth.uid() = user_id);

grant select on public.username_change_history to authenticated;

-- 2. [Carried over from Phase 1] Default "Approve followers manually" to ON for new accounts
alter table public.profiles
  alter column require_follow_approval set default true;

-- 3. Align public.events.registered_count with real rows in public.event_registrations
-- (Removes pre-seeded placeholder registration numbers 84 / 412 / 156 / 62)
update public.events e
set registered_count = (
  select count(*)::int
  from public.event_registrations er
  where er.event_id = e.id
);

-- 4. Remove pre-seeded demo Open Jams without real student participants (optional — uncomment to clear)
-- delete from public.open_jams
-- where id in (
--   '0b5d63f8-65bb-4216-928c-fb730550d419',
--   '458be11c-c329-4a50-b505-551040a1c2e5',
--   'fd50ab99-12bd-4936-90ff-a1bd91c4b0b7'
-- );

-- 5. Extend legacy public.content_reports constraint to accept 'story' and 'user' alongside Phase 2 moderation_reports
alter table public.content_reports
  drop constraint if exists content_reports_target_type_check;

alter table public.content_reports
  add constraint content_reports_target_type_check
  check (target_type in ('question', 'answer', 'mentor', 'story', 'user'));
