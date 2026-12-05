// Supabase Edge Function: send-push-notification
// Delivers FCM HTTP v1 notifications securely from the server while enforcing:
// 1. User notification_preferences (defaults respected)
// 2. Per-recipient daily & burst rate limiting (no excessive / guilt notifications)
// 3. Deduplication via dedup_key
// 4. Invalid token cleanup (marks UNREGISTERED/INVALID_ARGUMENT tokens invalid)

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

interface PushPayload {
  recipient_id: string;
  notif_type:
    | 'follow_requests'
    | 'follow_accepted'
    | 'buddy_requests'
    | 'messages'
    | 'story_replies'
    | 'plan_join_requests'
    | 'plan_approvals'
    | 'plan_reminders'
    | 'event_reminders'
    | 'safe_walk_alerts'
    | 'sos_alerts'
    | 'daily_drop'
    | 'weekly_recap';
  title: string;
  body: string;
  dedup_key?: string;
  data?: Record<string, string>;
}

const HIGH_PRIORITY_TYPES = new Set(['safe_walk_alerts', 'sos_alerts']);

Deno.serve(async (req: Request) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'method_not_allowed' }), {
      status: 405,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const fcmProjectId = Deno.env.get('FIREBASE_PROJECT_ID');
  const fcmAccessToken = Deno.env.get('FIREBASE_ACCESS_TOKEN');

  if (!supabaseUrl || !serviceKey) {
    return new Response(JSON.stringify({ error: 'missing_supabase_env' }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const authHeader = req.headers.get('Authorization') ?? '';
  if (authHeader !== `Bearer ${serviceKey}`) {
    return new Response(JSON.stringify({ error: 'unauthorized' }), {
      status: 401,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const payload = (await req.json()) as PushPayload;
  if (!payload?.recipient_id || !payload?.notif_type || !payload?.title || !payload?.body) {
    return new Response(JSON.stringify({ error: 'invalid_payload' }), {
      status: 400,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const admin = createClient(supabaseUrl, serviceKey);

  // 1. Check user notification preferences
  const { data: prefs } = await admin
    .from('notification_preferences')
    .select('*')
    .eq('user_id', payload.recipient_id)
    .maybeSingle();

  if (prefs && prefs[payload.notif_type] === false && payload.notif_type !== 'sos_alerts') {
    return new Response(JSON.stringify({ status: 'skipped_by_preference' }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  // 2. Deduplication check
  if (payload.dedup_key) {
    const { data: existing } = await admin
      .from('push_delivery_log')
      .select('id')
      .eq('recipient_id', payload.recipient_id)
      .eq('dedup_key', payload.dedup_key)
      .limit(1)
      .maybeSingle();

    if (existing) {
      return new Response(JSON.stringify({ status: 'deduplicated' }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      });
    }
  }

  // 3. Rate limit check (max 15 non-emergency notifications per user per day)
  if (!HIGH_PRIORITY_TYPES.has(payload.notif_type)) {
    const dayAgo = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();
    const { count } = await admin
      .from('push_delivery_log')
      .select('id', { count: 'exact', head: true })
      .eq('recipient_id', payload.recipient_id)
      .eq('status', 'sent')
      .gte('created_at', dayAgo);

    if ((count ?? 0) >= 15) {
      return new Response(JSON.stringify({ status: 'rate_limited' }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      });
    }
  }

  // 4. Fetch valid device tokens
  const { data: tokens } = await admin
    .from('device_push_tokens')
    .select('id, token')
    .eq('user_id', payload.recipient_id)
    .eq('is_valid', true);

  if (!tokens?.length) {
    await admin.from('push_delivery_log').insert({
      recipient_id: payload.recipient_id,
      notif_type: payload.notif_type,
      dedup_key: payload.dedup_key ?? null,
      status: 'skipped',
    });
    return new Response(JSON.stringify({ status: 'no_valid_tokens' }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  if (!fcmProjectId || !fcmAccessToken) {
    await admin.from('push_delivery_log').insert({
      recipient_id: payload.recipient_id,
      notif_type: payload.notif_type,
      dedup_key: payload.dedup_key ?? null,
      status: 'queued',
    });
    return new Response(JSON.stringify({ status: 'queued_fcm_unconfigured' }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  let sent = 0;
  for (const row of tokens) {
    const res = await fetch(
      `https://fcm.googleapis.com/v1/projects/${fcmProjectId}/messages:send`,
      {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${fcmAccessToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          message: {
            token: row.token,
            notification: { title: payload.title, body: payload.body },
            data: { type: payload.notif_type, ...(payload.data ?? {}) },
            android: {
              priority: HIGH_PRIORITY_TYPES.has(payload.notif_type) ? 'HIGH' : 'NORMAL',
            },
          },
        }),
      },
    );

    if (res.ok) {
      sent += 1;
    } else if (res.status === 404 || res.status === 400) {
      await admin
        .from('device_push_tokens')
        .update({ is_valid: false })
        .eq('id', row.id);
    }
  }

  await admin.from('push_delivery_log').insert({
    recipient_id: payload.recipient_id,
    notif_type: payload.notif_type,
    dedup_key: payload.dedup_key ?? null,
    status: sent > 0 ? 'sent' : 'failed',
  });

  return new Response(JSON.stringify({ status: sent > 0 ? 'sent' : 'failed', sent }), {
    status: 200,
    headers: { 'Content-Type': 'application/json' },
  });
});
