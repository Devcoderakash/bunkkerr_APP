# Connecting Bunkkerrs to Your Supabase Project

Bunkkerrs already uses `supabase_flutter` for Authentication, Postgres, RPCs, and Realtime Chat. By default (when no keys are supplied), it runs in local demo mode. Passing your Supabase project keys enables the live backend automatically.

## 1. Create Your Supabase Project
1. Sign in at [supabase.com](https://supabase.com) and create a new project.
2. Open **SQL Editor → New Query**, paste the full contents of [supabase/schema.sql](supabase/schema.sql), and click **Run**.
3. Go to **Authentication → Providers → Email** and confirm Email signup is enabled (you can disable *Confirm email* during development for instant login after signup).

## 2. Grab Your Project Credentials
Go to **Project Settings → API** and copy:
- **Project URL** (`SUPABASE_URL`, e.g. `https://xyzcompany.supabase.co`)
- **anon / public key** (`SUPABASE_ANON_KEY`)

## 3. Run or Build With Supabase Enabled
Pass both values with `--dart-define`:

```bash
flutter run -d macos \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

Release Android APK with live Supabase:

```bash
flutter build apk --release \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

Without `--dart-define`, the app automatically falls back to the in-memory dummy services so UI testing works anytime.
