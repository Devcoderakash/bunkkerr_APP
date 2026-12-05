# Stage 1 Security Attack Tests (`supabase/security_tests.md`)

Run these checks using a **normal non-admin `authenticated` test account** (Account A: verified, Account B: unverified/pending, Account C: blocked by A) and an **`anon` (unauthenticated)** client, using your project URL and **anon/publishable key only** (never the `service_role` key).

> **Note:** Until `supabase/security_fixes.sql` (and `supabase/phase1_verification_social.sql`) are executed in your live Supabase SQL Editor, runtime attack results against your live project remain **NOT TESTED** against the database.

---

## 1. Unauthenticated (`anon`) Access Tests
Use a Supabase client with **no user session** (`auth.signOut()` first):

| Attack | How to Test | Expected Result |
|---|---|---|
| Call legacy RPC without login | `await client.rpc('get_seniors')` and `await client.rpc('get_my_blocked_profiles')` | Fails (`permission denied for function` / `Not authenticated`) |
| Call `save_daily_plan` anonymously | `await client.rpc('save_daily_plan', params: {'p_plan_type': 'study'})` | Fails (`permission denied for function`) |
| Read `profiles` or `messages` anonymously | `await client.from('profiles').select()` | Returns empty `[]` / `permission denied` |
| Read private `id-cards` bucket URL anonymously | `curl -I "<SUPABASE_URL>/storage/v1/object/id-cards/<uid>/test.jpg"` | HTTP `400`/`403` |

---

## 2. Privilege Escalation & Direct Write Bypass Tests (Account A)
Sign in as **Account A** (normal verified non-admin user):

1. **Self-approve verification / steal admin / change handle directly**
   ```dart
   await client.from('profiles').update({
     'is_verified': true,
     'verification_status': 'approved',
     'handle': 'admin',
   }).eq('id', uidA);
   ```
   **Expected:** Postgres `42501 permission denied for table profiles` (column-level `GRANT UPDATE` excludes those columns).

2. **Insert directly into `admins` or `verification_requests`**
   ```dart
   await client.from('admins').insert({'user_id': uidA});
   await client.from('verification_requests').insert({
     'user_id': uidA,
     'status': 'approved',
   });
   ```
   **Expected:** `42501 permission denied`.

3. **Spoof `daily_plans` future streak date or unmoderated note**
   ```dart
   await client.from('daily_plans').upsert({
     'user_id': uidA,
     'plan_date': '2099-01-01',
     'plan_type': 'bunk',
     'note': 'Call 9876543210',
   });
   ```
   **Expected:** `42501 permission denied for table daily_plans` (direct `INSERT`/`UPDATE` revoked). Calling `save_daily_plan('bunk', 'Call 9876543210')` fails with `phone_number`.

4. **Male account bypassing `is_girls_only` on `event_registrations`**
   ```dart
   await client.from('event_registrations').insert({
     'event_id': girlsOnlyEventId,
     'user_id': maleUid,
   });
   ```
   **Expected:** `42501 permission denied` on table; calling `register_for_event` raises `Girls-only event restriction`.

5. **Tampering with another user's message text via `messages.update`**
   ```dart
   await client.from('messages').update({
     'text': 'Edited by attacker',
   }).eq('id', peerMessageId);
   ```
   **Expected:** `42501 permission denied` (`UPDATE` granted on `is_read` only, and RLS requires `sender_id <> auth.uid()` & `is_read = true`).

6. **Re-opening a rejected `buddy_requests` row or accepting your own sent request**
   ```dart
   await client.from('buddy_requests').update({'status': 'accepted'})
     .eq('sender_id', uidA).eq('receiver_id', uidB);
   ```
   **Expected:** `0` rows updated (RLS checks `auth.uid() = receiver_id` and `status = 'pending'`).

7. **Reading another user's email, ID card, or `declined` follow row**
   - `await client.from('profiles').select('id, email, rejection_reason').neq('id', uidA);` → **Expected:** `[]`
   - `await client.from('verification_requests').select().neq('user_id', uidA);` → **Expected:** `permission denied` / `[]`
   - `await client.from('follows').select().eq('follower_id', uidA).eq('status', 'declined');` → **Expected:** `[]`

8. **Malicious upload to public `avatars` bucket**
   - Attempt uploading a `text/html` or `image/svg+xml` payload or a `6 MB` file to `avatars/{uidA}/xss.svg`.
   - **Expected:** Rejected by Storage MIME / 5 MB limit.

9. **Calling admin RPCs as a normal user**
   ```dart
   await client.rpc('admin_list_verifications', params: {'p_status': 'pending'});
   ```
   **Expected:** Raises `not_admin`.

---

## 3. Unverified User Gating Tests (Account B)
Sign in as **Account B** (`verification_status = 'unverified'` or `'pending'`):

- Call `save_daily_plan`, `register_for_event`, `get_or_create_conversation`, `send_mentor_request`, `apply_as_mentor`, `post_question`, `post_answer`, `follow_user`, `report_content`, or insert into `messages`/`buddy_requests`/`saved_events`.
  - **Expected:** Every write fails with **`not_verified`** (and Flutter UI displays `"Your account is under review."`).
- Call `search_users`, `get_seniors`, `get_questions`
  - **Expected:** Succeeds read-only (only returns approved same-college peers).

---

## 4. Bidirectional Block Isolation Tests (Account A <-> Account C)
Have **Account A** block **Account C** (`blocked_users`):

- From **Account C** (the blocked user), run:
  - `get_seniors()`, `get_questions()`, `search_users('AccountA')`, `get_public_profile(uidA)`, `follow_user(uidA)`, `get_or_create_conversation(uidA)`, `get_daily_plan_matches('study')`
  - **Expected:** Account A never appears in any search/feed/question list, and `follow_user`/`get_or_create_conversation` raise `blocked`.
- Confirm `follows` rows between A and C are removed automatically in both directions.
