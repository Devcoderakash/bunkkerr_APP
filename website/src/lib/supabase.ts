import { createClient, type SupabaseClient } from '@supabase/supabase-js';

const rawUrl = (import.meta.env.VITE_SUPABASE_URL ?? '').trim();
const rawKey = (import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY ?? '').trim();

const isValidHttpsUrl =
  rawUrl.startsWith('https://') && rawUrl.length > 'https://'.length;

export const isSupabaseConfigured = isValidHttpsUrl && rawKey.length > 0;

// Public client publishable key only via environment variables (never hardcoded in source).
export const supabase: SupabaseClient | null = isSupabaseConfigured
  ? createClient(rawUrl, rawKey, {
      auth: {
        persistSession: true,
        autoRefreshToken: true,
      },
    })
  : null;
