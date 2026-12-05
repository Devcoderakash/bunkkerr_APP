# Bunkkerrs — Campus Social OS

> **Skip class. Not the people.**  
> A Gen-Z **Liquid Glass** campus social app built with **Flutter + Supabase** (Android & iOS) and a companion **React + Tailwind + Vercel** landing & admin web app.

- **Live Website & Direct Android APK:** [website-five-beige-12.vercel.app](https://website-five-beige-12.vercel.app)
- **Direct APK Download:** [Bunkkerrs.apk](https://3bntyfmwlow2t3zk.public.blob.vercel-storage.com/Bunkkerrs.apk)

---

## Key App Features

### 1. Identity, Onboarding & Campus Verification
- **Gen-Z Obsidian Liquid Glass Splash & 3-Step Onboarding:** Built around the `"b✦"` crystal-chrome emblem.
- **Any-Email Sign Up + Primary-Inbox OTP:** Register with Gmail, Outlook, or any college email (`6-digit` verification code).
- **One-Time Student ID Verification:** Upload college ID card & enrollment number once for moderator approval (ID photos are stored in a private bucket and queued for auto-purge 30 days after review).
- **Unique `@handle`:** Claim and search verified peers across your college by `@handle`.

### 2. Daily Plans, Campus Pulse & 24h Stories
- **5 Daily Vibes:** `Bunk` (Skipping class), `Study` (Locking in), `Canteen` (Snack run), `Chill` (Just vibes), `Library` (Quiet hours) with optional notes.
- **Open Jams & Campus Pulse:** Live snapshot of what your campus is doing right now and 1-tap joinable spontaneous jams.
- **24-Hour Campus Stories:** Photo/emoji campus stories with quick replies and owner-only viewer lists.

### 3. Campus Aura, Streaks, Kudos & Weekly Recap
- **Campus Aura & Titles:** Server-computed reputation ledger (`get_my_aura_summary` / `record_verified_aura_event`) earned from real campus activity — daily vibe check-ins (`+5`), confirmed meetups (`+20`), helpful Q&A upvotes (`+5`), verified event attendance (`+15`), receiving Kudos, and story participation (`+4`) — unlocking Campus Titles (e.g., *Backbencher*, *Explorer*, etc.), with an optional privacy toggle to hide your numeric score while keeping your title.
- **Timezone-Synced Streaks & Monthly Recovery Pass:** IST-aligned daily vibe streaks plus **1 Streak Recovery Pass per month** so one busy exam day doesn't erase your streak.
- **Campus Kudos:** Send 5 peer-recognition badges to buddies (`🔥 Legend`, `🛟 Saved Me`, `📝 Great Notes`, `✨ Great Company`, `🎓 Helpful Senior`).
- **Leaderboards & Weekly Recap:** Friends & Crews weekly Aura boards plus a shareable Sunday Weekly Recap card.
- **Daily Drop:** Daily campus prompt where you can reply anonymously or publicly and browse same-college responses.

### 4. Plans, Crews (3–6), Hackathon Teams & Circle Check-ins
- **Plans Tab:** Browse and create Cafe, Movie, Study, City, and Girls-Only meetups with built-in **Group Plan Chats**.
- **Crews (3–6) & Hackathon Teams:** Form tight 3–6 student Crews, manage invites/members, or recruit teammates for hackathons.
- **Circle Check-ins:** Lightweight live check-in pings with your close campus circle.

### 5. Ask a Senior, Matches, Events & Realtime Chats
- **Ask a Senior:** Topic-filtered college Q&A (`Placements`, `DSA & Coding`, `Hackathons`, `Internships`, `Exams & Life`) + 1-on-1 verified senior mentorship requests.
- **Verified Matches & Vibe Match:** Discover same-college students on the same vibe, filter with **Girls-only mode**, and manage follow approval requests.
- **Live Campus Events:** Admin-curated and student-submitted fests, workshops, and hackathons with 1-tap RSVP and bookmarking.
- **Realtime Chats & Native Android Alerts:** 1-on-1 and Plan Group chats with unread badges, floating in-app notification bar, and Android heads-up notifications (`bunkkerrs_alerts_v2` channel + custom `bunkkerrs_chime` sound).

### 6. Safety Hub, Safe Walk & SOS
- **Safe Walk:** Live ETA walk check-in timer shared with a trusted buddy.
- **SOS Alert:** One-tap emergency alert to trusted campus contacts with live resolve tracking.
- **Privacy Controls:** Follow Approval (defaults ON for female accounts), Block & Report moderation, and Invite Friends referral links (`/invite`).

---

## Repository Structure

```text
├── lib/
│   ├── main.dart                  # App entry point & global theme/provider wiring
│   ├── models/                    # Strongly typed domain models (AppUser, Engagement, Safety, Plans, etc.)
│   ├── screens/                   # LiquidScaffold-backed Flutter screens
│   ├── services/                  # Supabase RPC/Realtime services, Auth, Engagement, Safety & Android alert bridge
│   ├── theme/                     # AppColors, AppTheme (Space Grotesk + Plus Jakarta Sans), AppStrings
│   └── widgets/                   # Design system (GlassCard, AuroraBackground, LiquidScaffold, InkButton, Home cards)
├── test/                          # Flutter widget & service unit tests (50 tests)
├── android/ & ios/                # Native Android (Kotlin heads-up notification channel + R8 rules) & iOS Runner
├── supabase/                      # SQL schema, RLS migrations, approval-gated SQL & Edge Functions
├── website/                       # Vite + React + TypeScript + Tailwind v4 landing page, /invite & /admin console
└── env.example.json               # Template for --dart-define-from-file environment keys
```

---

## Local Development

### Prerequisites
- Flutter SDK (`^3.12.1` Dart SDK)
- Node.js `20+` (for `website/`)
- Android Studio / SDK (for APK builds) & Xcode (for iOS Simulator / device builds)

### 1. Configure Environment
Copy `env.example.json` to `env.local.json` (gitignored) and fill in your Supabase URL & anon/publishable key:
```bash
cp env.example.json env.local.json
```

### 2. Run Static Analysis & Tests
```bash
flutter analyze --no-pub
flutter test --no-pub
```

### 3. Run on iOS Simulator or Android Device
```bash
flutter run --dart-define-from-file=env.local.json
```

### 4. Build Release Android APK
Place your release keystore credentials in `android/key.properties` (gitignored), then run:
```bash
flutter build apk --release --dart-define-from-file=env.local.json
```
Output APK: `build/app/outputs/flutter-apk/app-release.apk`

### 5. Run & Build the Website (`website/`)
```bash
cd website
npm install
npm run dev       # Local Vite dev server
npm run build     # TypeScript check + production bundle
```

---

## Supabase & Security Notes
- Row-Level Security (RLS) scopes matches, plans, stories, Q&A, and chats to verified same-college members.
- Review and run operator SQL scripts in `supabase/` as needed (`phase2_requires_approval.sql`, `phase3_requires_approval.sql`, `phase4_requires_approval.sql`).
- Never commit `env.local.json`, `website/.env.local`, `android/key.properties`, or `*.jks`/`*.keystore` files.
