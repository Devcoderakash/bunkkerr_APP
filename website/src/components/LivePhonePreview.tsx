import {
  ArrowUpRight,
  BadgeCheck,
  Bell,
  Calendar,
  Compass,
  Flame,
  Home,
  Lock,
  MessageCircle,
  Plus,
  Search,
  ShieldCheck,
  ThumbsUp,
  User,
  Users,
} from 'lucide-react';
import type { PreviewScreenId } from '../data/bunkkerrsData';

export interface PreviewVibeOverride {
  emoji: string;
  name: string;
  vibeLabel: string;
  sampleNote: string;
}

interface LivePhonePreviewProps {
  screen: PreviewScreenId;
  className?: string;
  vibeOverride?: PreviewVibeOverride;
}

function GlassBottomDock({
  active,
}: {
  active: 'home' | 'plans' | 'events' | 'chats' | 'profile';
}) {
  const items = [
    { id: 'home', icon: Home, label: 'Home' },
    { id: 'plans', icon: Compass, label: 'Plans' },
    { id: 'events', icon: Calendar, label: 'Events' },
    { id: 'chats', icon: MessageCircle, label: 'Chats' },
    { id: 'profile', icon: User, label: 'Profile' },
  ] as const;

  return (
    <div className="glass-dark-dock mx-2 mb-2 flex items-center justify-between rounded-full px-1.5 py-1.5 shadow-lg">
      {items.map((item) => {
        const Icon = item.icon;
        const isOn = item.id === active;
        return (
          <div
            key={item.id}
            className="flex flex-1 flex-col items-center gap-0.5 py-0.5"
          >
            <span
              className={`flex h-5.5 w-6.5 items-center justify-center rounded-full ${
                isOn ? 'bg-white text-[#14112B] shadow-sm' : 'text-white/70'
              }`}
            >
              <Icon className="h-2.5 w-2.5" />
            </span>
            <span
              className={`text-[6.5px] font-semibold ${
                isOn ? 'text-white' : 'text-white/65'
              }`}
            >
              {item.label}
            </span>
          </div>
        );
      })}
    </div>
  );
}

export function LivePhonePreview({
  screen,
  className = '',
  vibeOverride,
}: LivePhonePreviewProps) {
  const activeEmoji = vibeOverride?.emoji ?? '🛹';
  const activeVibeName = vibeOverride?.name ?? 'Skipping Class';
  const activeNote =
    vibeOverride?.sampleNote ?? 'Free after 2nd lecture, canteen chai?';

  return (
    <div
      className={`relative mx-auto w-full max-w-[265px] rounded-[34px] border-[6px] border-[#14112B] bg-[#14112B] p-1.5 ${className}`}
    >
      {/* Dynamic Island */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute left-1/2 top-2.5 z-20 h-3.5 w-16 -translate-x-1/2 rounded-full bg-[#14112B]"
      />

      {/* Screen Canvas */}
      <div
        className={`relative flex aspect-[9/19.2] w-full flex-col justify-between overflow-hidden rounded-[26px] ${
          screen === 'splash'
            ? 'bg-[#090617] text-white'
            : 'bg-gradient-to-br from-[#FAF8FF] via-[#F2ECFF] to-[#FFF1E6] text-[#14112B]'
        }`}
      >
        {screen === 'splash' ? (
          <div className="obsidian-stage relative flex flex-1 flex-col justify-between overflow-hidden px-3.5 pt-2.5 pb-4 text-white">
            {/* Orbital geometric wireframes framing the center stage */}
            <div
              aria-hidden="true"
              className="pointer-events-none absolute left-1/2 top-[43%] h-44 w-44 -translate-x-1/2 -translate-y-1/2 rounded-full border border-white/10"
            />
            <div
              aria-hidden="true"
              className="pointer-events-none absolute left-1/2 top-[43%] h-60 w-60 -translate-x-1/2 -translate-y-1/2 rounded-full border border-[#A88BFF]/15"
            />

            {/* Status bar */}
            <div className="relative z-10 flex items-center justify-between px-0.5 text-[9px] font-bold text-white/90">
              <span>6:21</span>
              <span className="text-[8px] font-semibold text-white/75">5G • 94%</span>
            </div>

            {/* Top frosted badge */}
            <div className="relative z-10 flex justify-center pt-1.5">
              <span className="inline-flex items-center gap-1.5 rounded-full border border-white/18 bg-white/8 px-2.5 py-1 text-[6.8px] font-extrabold tracking-[0.14em] text-white/90 backdrop-blur-md">
                <span className="h-1.5 w-1.5 rounded-full bg-[#D8FF3E] shadow-[0_0_6px_#D8FF3E]" />
                CAMPUS SOCIAL OS
              </span>
            </div>

            {/* Smoked prism stage + floating stickers */}
            <div className="relative z-10 flex flex-col items-center justify-center py-2">
              <div className="relative flex items-center justify-center">
                {/* Ambient glow behind logo prism */}
                <div
                  aria-hidden="true"
                  className="pointer-events-none absolute h-24 w-24 rounded-full bg-[#7C5CFF]/45 blur-xl"
                />

                {/* Tilted floating mood stickers */}
                <span className="absolute -left-7 -top-2 z-20 -rotate-6 rounded-full border border-white/25 bg-[#1B1237]/90 px-2 py-0.5 text-[6.5px] font-extrabold text-white shadow-md backdrop-blur-md">
                  🪩 free hour
                </span>
                <span className="absolute -right-7 -bottom-2 z-20 rotate-6 rounded-full border border-white/25 bg-[#1B1237]/90 px-2 py-0.5 text-[6.5px] font-extrabold text-white shadow-md backdrop-blur-md">
                  ⚡ crews 3–6
                </span>

                {/* Smoked Liquid Glass pedestal holding the b✦ icon */}
                <div className="relative rounded-[24px] border border-white/25 bg-gradient-to-br from-white/16 to-white/6 p-2 shadow-2xl backdrop-blur-md">
                  <div className="pointer-events-none absolute inset-x-3 top-0 h-[1.5px] bg-gradient-to-r from-transparent via-white/75 to-transparent" />
                  <img
                    src="/images/app_logo.png"
                    alt="Bunkkerrs Gen-Z Liquid Glass Logo"
                    className="h-20 w-20 rounded-[18px] object-cover shadow-inner"
                  />
                </div>
              </div>

              <p className="chrome-text-gradient mt-4 font-[Space_Grotesk,Poppins] text-[22px] font-extrabold leading-none tracking-[-0.04em]">
                bunkkerrs
              </p>
              <p className="mt-1 text-[8px] font-semibold text-white/78">
                Skip class. Not the people.
              </p>

              <div className="mt-2.5 flex flex-wrap justify-center gap-1">
                {['Daily Drops', 'ID Verified', 'Safe Walk'].map((tag) => (
                  <span
                    key={tag}
                    className="rounded-full border border-white/15 bg-white/8 px-1.5 py-0.5 text-[6px] font-bold text-white/80"
                  >
                    {tag}
                  </span>
                ))}
              </div>
            </div>

            {/* Shimmer loader + footer */}
            <div className="relative z-10 flex flex-col items-center gap-1.5 px-4">
              <div className="relative h-1 w-full overflow-hidden rounded-full bg-white/14">
                <div className="splash-shimmer-fill h-full w-1/2 rounded-full bg-gradient-to-r from-[#A88BFF] via-[#D8FF3E] to-[#FF75B5]" />
              </div>
              <span className="text-[6.5px] font-semibold tracking-wide text-white/55">
                Made for Campus ✦
              </span>
            </div>
          </div>
        ) : (
          <>
        {/* Ambient aurora orbs inside phone */}
        <div
          aria-hidden="true"
          className="pointer-events-none absolute -left-8 -top-8 h-28 w-28 rounded-full bg-[#D9D0FF]/75 blur-xl"
        />
        <div
          aria-hidden="true"
          className="pointer-events-none absolute -right-6 top-24 h-24 w-24 rounded-full bg-[#FFD8BA]/60 blur-xl"
        />

        {/* Status Bar */}
        <div className="relative z-10 flex items-center justify-between px-4 pt-2.5 text-[9px] font-bold text-[#24143F]">
          <span>6:21</span>
          <span className="text-[8px] font-semibold text-[#5D577A]">5G • 94%</span>
        </div>

        {/* Full-Height Body (edge-to-edge density matching Flutter app) */}
        <div className="relative z-10 flex flex-1 flex-col justify-between gap-1.5 overflow-hidden px-3 py-1.5">
          {screen === 'home' && (
            <>
              {/* Header + WeekStrip */}
              <div className="space-y-1.5">
                <div className="flex items-center justify-between">
                  <div>
                    <p className="text-[7px] font-bold tracking-wider text-[#6842F5]">
                      FRI • CAMPUS LIVE
                    </p>
                    <p className="font-[Poppins] text-[12px] font-extrabold leading-tight">
                      Hey, Kabir 🪩
                    </p>
                  </div>
                  <span className="glass-surface inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-[8px] font-bold text-[#C2410C]">
                    <Flame className="h-2.5 w-2.5" /> 5d • Daily Drop
                  </span>
                </div>

                <div className="flex items-center justify-between rounded-full bg-white/70 px-2 py-1 text-[7px] font-bold text-[#5D577A]">
                  {['M', 'T', 'W', 'T', 'F', 'S', 'S'].map((day, idx) => (
                    <span
                      key={`${day}-${idx}`}
                      className={`flex h-4 w-4 items-center justify-center rounded-full ${
                        idx === 4
                          ? 'bg-[#6842F5] text-white shadow-xs'
                          : ''
                      }`}
                    >
                      {day}
                    </span>
                  ))}
                </div>
              </div>

              {/* Hero Luminous Gradient Card */}
              <div className="rounded-[17px] border border-white/45 bg-gradient-to-br from-[#5B3CE8] via-[#7B61FF] to-[#9D4EDD] p-2.5 text-white shadow-md">
                <div className="flex items-start justify-between gap-1.5">
                  <div className="min-w-0">
                    <span className="inline-block rounded-full border border-white/30 bg-white/15 px-1.5 py-0.5 text-[7px] font-bold">
                      Today&apos;s vibe • {activeVibeName}
                    </span>
                    <p className="mt-1 truncate text-[8px] text-white/90">
                      &ldquo;{activeNote}&rdquo;
                    </p>
                  </div>
                  <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-xl bg-gradient-to-br from-[#FFB870] to-[#FF7A90] text-xs shadow">
                    {activeEmoji}
                  </span>
                </div>
                <div className="mt-1.5 flex gap-1 text-[7.5px] font-bold">
                  <span className="rounded-full bg-white px-2 py-0.5 text-[#14112B]">
                    🛹 Bunk
                  </span>
                  <span className="rounded-full border border-white/35 bg-white/15 px-2 py-0.5">
                    🎧 Study
                  </span>
                  <span className="rounded-full border border-white/35 bg-white/15 px-2 py-0.5">
                    🧋 Canteen
                  </span>
                </div>
              </div>

              {/* 2-col Pastel Bento */}
              <div className="grid grid-cols-2 gap-1.5">
                <div className="bento-peach rounded-[14px] p-2">
                  <div className="flex items-center justify-between">
                    <span className="text-xs">⚡</span>
                    <span className="rounded-full bg-white/85 px-1.5 py-0.5 text-[6.5px] font-bold text-[#C2410C]">
                      +1 streak
                    </span>
                  </div>
                  <p className="mt-1 text-[9px] font-extrabold">Daily quest</p>
                  <p className="text-[7px] text-[#5D577A]">Say hi to 1 peer</p>
                </div>
                <div className="bento-mint rounded-[14px] p-2">
                  <div className="flex items-center justify-between">
                    <span className="text-xs">🦋</span>
                    <span className="flex h-4 w-4 items-center justify-center rounded-full bg-white text-[#15803D]">
                      <ArrowUpRight className="h-2.5 w-2.5" />
                    </span>
                  </div>
                  <p className="mt-1 text-[9px] font-extrabold">Free hour?</p>
                  <p className="text-[7px] font-bold text-[#15803D]">
                    6 buddies online
                  </p>
                </div>
              </div>

              {/* Campus Pulse Live */}
              <div className="glass-surface rounded-[13px] px-2.5 py-1.5">
                <div className="flex items-center justify-between">
                  <span className="text-[8px] font-extrabold">Campus pulse</span>
                  <span className="inline-flex items-center gap-1 text-[7px] font-bold text-[#15803D]">
                    <span className="h-1.5 w-1.5 rounded-full bg-[#10B981]" />
                    Live
                  </span>
                </div>
                <div className="mt-1 flex gap-1 text-[7px] font-semibold">
                  <span className="rounded-full bg-[#EEE9FF] px-2 py-0.5 text-[#5B3CE8]">
                    🛹 4 skipping
                  </span>
                  <span className="rounded-full bg-[#FCE9F3] px-2 py-0.5 text-[#BE185D]">
                    🧋 5 canteen
                  </span>
                </div>
              </div>

              {/* Open Jams + Create Jam */}
              <div className="bento-lavender rounded-[14px] p-2">
                <div className="flex items-center justify-between">
                  <span className="text-[8.5px] font-extrabold">Open jams</span>
                  <span className="inline-flex items-center gap-0.5 rounded-full bg-[#6842F5] px-1.5 py-0.5 text-[6.5px] font-bold text-white">
                    <Plus className="h-2 w-2" /> Create jam
                  </span>
                </div>
                <div className="mt-1.5 flex items-center justify-between rounded-xl bg-white/80 px-2 py-1.5">
                  <div className="min-w-0">
                    <p className="truncate text-[8px] font-extrabold">
                      👾 DSA &amp; coffee grind
                    </p>
                    <p className="text-[6.5px] text-[#5D577A]">
                      Now • 3 spots left
                    </p>
                  </div>
                  <span className="rounded-full bg-[#14112B] px-2 py-0.5 text-[6.5px] font-bold text-white">
                    Join
                  </span>
                </div>
              </div>
            </>
          )}

          {screen === 'plans' && (
            <>
              <div className="flex items-center justify-between">
                <div>
                  <p className="font-[Poppins] text-[12px] font-extrabold">
                    Plans &amp; Crews
                  </p>
                  <p className="text-[7px] text-[#5D577A]">
                    Meetups, study jams &amp; check-ins
                  </p>
                </div>
                <span className="inline-flex items-center gap-0.5 rounded-full bg-[#6842F5] px-2 py-1 text-[7px] font-bold text-white shadow-sm">
                  <Plus className="h-2.5 w-2.5" /> Create plan
                </span>
              </div>

              <div className="flex gap-1 text-[6.8px] font-bold">
                <span className="glass-surface rounded-full px-2 py-0.5 text-[#5B3CE8]">
                  🚀 Crews (3–6)
                </span>
                <span className="glass-surface rounded-full px-2 py-0.5 text-[#24143F]">
                  🤝 Buddies
                </span>
                <span className="glass-surface rounded-full px-2 py-0.5 text-[#24143F]">
                  📍 Check-in
                </span>
              </div>

              <div className="flex gap-1 text-[6.5px] font-bold">
                <span className="rounded-full bg-[#14112B] px-2 py-0.5 text-white">
                  All
                </span>
                <span className="glass-surface rounded-full px-2 py-0.5 text-[#24143F]">
                  🧋 Cafe
                </span>
                <span className="glass-surface rounded-full px-2 py-0.5 text-[#24143F]">
                  🎬 Movies
                </span>
                <span className="glass-surface rounded-full px-2 py-0.5 text-[#BE185D]">
                  💗 Girls-Only
                </span>
              </div>

              <div className="bento-lavender rounded-[15px] p-2.5">
                <div className="flex items-center justify-between text-[7px] font-bold text-[#6842F5]">
                  <span>🧋 CAFE / FOOD</span>
                  <span className="rounded-full bg-white/85 px-1.5 py-0.5 text-[6.5px] text-[#15803D]">
                    3/5 joined
                  </span>
                </div>
                <p className="mt-1 font-[Poppins] text-[9.5px] font-extrabold text-[#14112B]">
                  Cold Coffee &amp; Project Sprint
                </p>
                <p className="mt-0.5 text-[7px] text-[#5D577A]">
                  Today • 5:00 PM • Campus Cafe
                </p>
                <div className="mt-1.5 flex items-center justify-between">
                  <span className="text-[7px] font-semibold text-[#5D577A]">
                    Host: Ananya V.
                  </span>
                  <span className="rounded-full bg-[#14112B] px-2.5 py-0.5 text-[7px] font-bold text-white">
                    Plan Chat
                  </span>
                </div>
              </div>

              <div className="bento-peach rounded-[14px] p-2">
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-1.5">
                    <Users className="h-3 w-3 text-[#C2410C]" />
                    <span className="text-[8px] font-extrabold">
                      Weekend Hackathon Crew
                    </span>
                  </div>
                  <span className="rounded-full bg-white/85 px-1.5 py-0.5 text-[6.5px] font-bold text-[#C2410C]">
                    4 seats
                  </span>
                </div>
                <p className="mt-0.5 text-[6.8px] text-[#5D577A]">
                  Need 1 Flutter + 1 UI designer
                </p>
              </div>
            </>
          )}

          {screen === 'aura' && (
            <>
              <div className="flex items-center justify-between">
                <div>
                  <p className="font-[Poppins] text-[11.5px] font-extrabold">
                    Campus Aura &amp; Streaks
                  </p>
                  <p className="text-[6.8px] text-[#5D577A]">
                    Real activity • Privacy toggle
                  </p>
                </div>
                <span className="rounded-full bg-[#EEE9FF] px-2 py-0.5 text-[6.8px] font-bold text-[#6842F5]">
                  Weekly Recap ↗
                </span>
              </div>

              <div className="obsidian-stage rounded-[15px] p-2.5 text-white shadow-md">
                <div className="flex items-center justify-between">
                  <span className="rounded-full border border-white/20 bg-white/10 px-2 py-0.5 text-[6.5px] font-bold text-[#D8FF3E]">
                    🧭 Explorer Title
                  </span>
                  <span className="text-[6.5px] font-semibold text-white/75">
                    Score: Visible
                  </span>
                </div>
                <div className="mt-1.5 flex items-baseline justify-between">
                  <p className="font-[Poppins] text-base font-extrabold leading-none">
                    245 <span className="text-[8px] font-semibold text-white/80">Aura</span>
                  </p>
                  <span className="text-[6.5px] font-bold text-[#FFE58F]">
                    +45 this week
                  </span>
                </div>
              </div>

              <div className="bento-peach flex items-center justify-between rounded-[14px] p-2">
                <div>
                  <p className="text-[8.5px] font-extrabold text-[#14112B]">
                    🔥 7-Day IST Vibe Streak
                  </p>
                  <p className="text-[6.5px] text-[#5D577A]">
                    1 Monthly Recovery Pass Ready
                  </p>
                </div>
                <span className="rounded-full bg-white/90 px-2 py-0.5 text-[6.5px] font-bold text-[#C2410C]">
                  Active
                </span>
              </div>

              <div className="glass-surface rounded-[14px] p-2">
                <p className="text-[7.5px] font-extrabold text-[#24143F]">
                  Campus Kudos Received
                </p>
                <div className="mt-1 flex flex-wrap gap-1 text-[6.3px] font-bold">
                  <span className="rounded-full bg-[#FFE58F] px-1.5 py-0.5">🔥 Legend • 4</span>
                  <span className="rounded-full bg-[#EEE9FF] px-1.5 py-0.5 text-[#5B3CE8]">🛟 Saved Me • 2</span>
                  <span className="rounded-full bg-[#FCE9F3] px-1.5 py-0.5 text-[#BE185D]">📝 Notes • 5</span>
                  <span className="rounded-full bg-[#E2FAEE] px-1.5 py-0.5 text-[#065F46]">✨ Company • 6</span>
                </div>
              </div>

              <div className="bento-lavender flex items-center justify-between rounded-[12px] px-2.5 py-1.5 text-[7px] font-bold">
                <span>🏆 Friends Board: #1 @kabir_cs</span>
                <span className="text-[#6842F5]">Crews ↗</span>
              </div>
            </>
          )}

          {screen === 'verify' && (
            <>
              <div className="flex items-center justify-between">
                <span className="rounded-full bg-[#EEE9FF] px-2 py-0.5 text-[7.5px] font-bold text-[#6842F5]">
                  Step 2 of 3 • Verified Access
                </span>
                <ShieldCheck className="h-3.5 w-3.5 text-[#15803D]" />
              </div>

              <div className="glass-surface rounded-[16px] p-2.5">
                <div className="flex items-center justify-between">
                  <p className="font-[Poppins] text-[11px] font-extrabold">
                    Verify Student ID
                  </p>
                  <span className="rounded-full bg-[#E8FBF1] px-1.5 py-0.5 text-[6.5px] font-bold text-[#15803D]">
                    Any Email OK
                  </span>
                </div>
                <p className="mt-0.5 text-[7.5px] text-[#5D577A]">
                  Sign up with Gmail or campus email, verify once.
                </p>
                <div className="mt-2 rounded-xl border border-dashed border-[#A88BFF] bg-white/80 p-2 text-center">
                  <p className="text-sm">🪪</p>
                  <p className="text-[8px] font-extrabold text-[#6842F5]">
                    ID Card Ready • 0201CS221045
                  </p>
                  <p className="text-[6.5px] text-[#5D577A]">
                    Stored in private encrypted bucket
                  </p>
                </div>
              </div>

              <div className="bento-lavender rounded-[15px] p-2.5">
                <p className="text-[7px] font-bold uppercase tracking-wider text-[#6842F5]">
                  Claim Your Unique Handle
                </p>
                <div className="mt-1 flex items-center justify-between rounded-xl bg-white/90 px-2.5 py-1.5">
                  <span className="font-mono text-[9.5px] font-bold text-[#24143F]">
                    @kabir_cs
                  </span>
                  <span className="inline-flex items-center gap-0.5 text-[7.5px] font-bold text-[#15803D]">
                    <BadgeCheck className="h-3 w-3" /> Available
                  </span>
                </div>
              </div>

              <div className="bento-mint flex items-center justify-between rounded-[14px] p-2.5">
                <div>
                  <p className="text-[8.5px] font-extrabold text-[#065F46]">
                    30-Day Photo Auto-Purge
                  </p>
                  <p className="text-[7px] text-[#5D577A]">
                    ID image permanently deleted after review
                  </p>
                </div>
                <Lock className="h-3.5 w-3.5 shrink-0 text-[#15803D]" />
              </div>

              <div className="rounded-full bg-[#6842F5] py-2 text-center text-[8.5px] font-extrabold text-white shadow-md">
                Submit &amp; Unlock Campus ✓
              </div>
            </>
          )}

          {screen === 'seniors' && (
            <>
              <div className="flex items-center justify-between">
                <p className="font-[Poppins] text-[12px] font-extrabold">
                  Ask a Senior 💎
                </p>
                <span className="rounded-full bg-[#FFE58F] px-2 py-0.5 text-[7px] font-extrabold">
                  Same College
                </span>
              </div>

              <div className="flex gap-1 overflow-hidden text-[7px] font-bold">
                <span className="rounded-full bg-[#14112B] px-2 py-1 text-white">
                  💎 Placements
                </span>
                <span className="rounded-full bg-white/85 px-2 py-1">⚡ DSA</span>
                <span className="rounded-full bg-white/85 px-2 py-1">🪩 Hackathons</span>
              </div>

              <div className="glass-surface rounded-[15px] p-2.5">
                <div className="flex items-start justify-between gap-2">
                  <p className="text-[8.5px] font-extrabold leading-snug">
                    How to balance DSA &amp; full-stack projects in 3rd year?
                  </p>
                  <span className="inline-flex shrink-0 items-center gap-0.5 rounded-full bg-[#EEE9FF] px-1.5 py-0.5 text-[7px] font-bold text-[#6842F5]">
                    <ThumbsUp className="h-2.5 w-2.5" /> 42
                  </span>
                </div>
                <div className="mt-1.5 rounded-xl bg-[#EEE9FF]/85 p-2">
                  <p className="text-[7px] font-bold text-[#6842F5]">
                    Ananya • 4th Year CSE ✓
                  </p>
                  <p className="mt-0.5 text-[7px] leading-relaxed text-[#24143F]/85">
                    60% core DSA patterns + 2 live end-to-end projects you can demo cleanly.
                  </p>
                </div>
              </div>

              <div className="bento-peach rounded-[14px] p-2">
                <div className="flex items-center justify-between">
                  <p className="text-[8px] font-extrabold">
                    Off-campus resume checklist?
                  </p>
                  <span className="rounded-full bg-white/80 px-1.5 py-0.5 text-[6.5px] font-bold text-[#C2410C]">
                    ▲ 29 • 3 answers
                  </span>
                </div>
              </div>

              <div className="bento-mint rounded-[14px] p-2">
                <div className="flex items-center justify-between">
                  <div>
                    <p className="text-[8.5px] font-extrabold">
                      1-on-1 Verified Mentors
                    </p>
                    <p className="text-[7px] text-[#5D577A]">
                      Rohan (SIH Winner) • Meera (SDE)
                    </p>
                  </div>
                  <span className="rounded-full bg-[#15803D] px-2 py-0.5 text-[7px] font-bold text-white">
                    Ask ↗
                  </span>
                </div>
              </div>
            </>
          )}

          {screen === 'matches' && (
            <>
              <div className="flex items-center justify-between">
                <div>
                  <p className="font-[Poppins] text-[11.5px] font-extrabold">
                    People on your vibe
                  </p>
                  <p className="text-[7px] font-semibold text-[#6842F5]">
                    🛹 Skipping class • 4 students
                  </p>
                </div>
                <span className="rounded-full bg-[#FCE9F3] px-2 py-0.5 text-[7px] font-bold text-[#BE185D]">
                  🦋 Girls-only
                </span>
              </div>

              <div className="glass-surface flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[7.5px] text-[#5D577A]">
                <Search className="h-2.5 w-2.5" />
                <span>Search @handle, vibe or interest...</span>
              </div>

              <div className="grid grid-cols-2 gap-1.5">
                {[
                  { emoji: '🦋', name: 'Riya', handle: '@riya_ec', note: 'Canteen boba?', tone: 'bento-lavender' },
                  { emoji: '🎧', name: 'Kabir', handle: '@kabir_dev', note: 'DSA chill sprint', tone: 'bento-peach' },
                  { emoji: '🧋', name: 'Ishita', handle: '@ishita_ui', note: 'After 3rd lec', tone: 'bento-mint' },
                  { emoji: '👾', name: 'Dev', handle: '@dev_ml', note: 'Hackathon team?', tone: 'bento-lavender' },
                ].map((m) => (
                  <div key={m.handle} className={`${m.tone} rounded-[14px] p-1.5 text-center`}>
                    <div className="mx-auto flex h-7 w-7 items-center justify-center rounded-xl bg-white text-xs shadow-xs">
                      {m.emoji}
                    </div>
                    <p className="mt-0.5 flex items-center justify-center gap-0.5 text-[8.5px] font-extrabold">
                      {m.name} <BadgeCheck className="h-2.5 w-2.5 text-[#6842F5]" />
                    </p>
                    <p className="text-[6.5px] font-semibold text-[#6842F5]">
                      {m.handle}
                    </p>
                    <p className="truncate text-[6.5px] text-[#5D577A]">{m.note}</p>
                    <span className="mt-1 block rounded-full bg-[#14112B] py-0.5 text-[6.5px] font-bold text-white">
                      Send buddy request
                    </span>
                  </div>
                ))}
              </div>

              <div className="glass-surface flex items-center justify-center gap-1 rounded-full py-1 text-[7px] font-bold text-[#5D577A]">
                <ShieldCheck className="h-2.5 w-2.5 text-[#15803D]" />
                <span>Keep it friendly &amp; respectful</span>
              </div>
            </>
          )}

          {screen === 'events' && (
            <>
              <div className="flex items-center justify-between">
                <p className="font-[Poppins] text-[12.5px] font-extrabold">
                  Events 🪩
                </p>
                <span className="rounded-full bg-[#EEE9FF] px-2 py-0.5 text-[7px] font-bold text-[#6842F5]">
                  All • My Events
                </span>
              </div>

              <div className="glass-surface flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[7.5px] text-[#5D577A]">
                <Search className="h-2.5 w-2.5" />
                <span>Search hackathons, fests &amp; clubs...</span>
              </div>

              <div className="flex gap-1 overflow-hidden text-[7px] font-bold">
                <span className="rounded-full bg-[#14112B] px-2 py-0.5 text-white">
                  All
                </span>
                <span className="rounded-full bg-white/85 px-2 py-0.5">
                  👾 Hackathon
                </span>
                <span className="rounded-full bg-white/85 px-2 py-0.5">
                  🪩 Fest
                </span>
              </div>

              <div className="space-y-1.5">
                {[
                  { emoji: '👾', title: 'Smart India Hackathon Jam', tag: 'Free • 84 going', tone: 'bento-lavender' },
                  { emoji: '🪩', title: 'Udaan Cultural Night', tag: 'Main Quad • 412 going', tone: 'bento-peach' },
                  { emoji: '🦋', title: 'Women-in-Tech Chai', tag: 'Girls-Only • 62 going', tone: 'bento-mint' },
                  { emoji: '⚡', title: 'Flutter Zero-to-App', tag: 'Workshop • 156 going', tone: 'glass-surface' },
                ].map((ev) => (
                  <div
                    key={ev.title}
                    className={`${ev.tone} flex items-center justify-between rounded-[13px] p-2`}
                  >
                    <div className="flex min-w-0 items-center gap-2">
                      <span className="flex h-6 w-6 shrink-0 items-center justify-center rounded-lg bg-white/90 text-xs">
                        {ev.emoji}
                      </span>
                      <div className="min-w-0">
                        <p className="truncate text-[8px] font-extrabold">
                          {ev.title}
                        </p>
                        <p className="text-[6.5px] font-semibold text-[#5D577A]">
                          {ev.tag}
                        </p>
                      </div>
                    </div>
                    <ArrowUpRight className="h-3 w-3 shrink-0 text-[#6842F5]" />
                  </div>
                ))}
              </div>
            </>
          )}

          {screen === 'chats' && (
            <>
              <div className="flex items-center justify-between">
                <p className="font-[Poppins] text-[12.5px] font-extrabold">Chats</p>
                <span className="rounded-full bg-[#EEE9FF] px-2 py-0.5 text-[7px] font-bold text-[#6842F5]">
                  Realtime • 3 unread
                </span>
              </div>

              <div className="space-y-1.5">
                {[
                  { emoji: '🦋', name: 'Ananya Verma', msg: 'See you outside library ✨', unread: '2' },
                  { emoji: '🎧', name: 'Kabir Mehta', msg: 'DSA sprint starts at 4:30!', unread: '1' },
                  { emoji: '🧋', name: 'Ishita Sen', msg: 'Iced coffee run?', unread: '' },
                  { emoji: '🪩', name: 'Priya Nair', msg: 'Bringing guitar to the lawn', unread: '' },
                ].map((c) => (
                  <div
                    key={c.name}
                    className="glass-surface flex items-center justify-between rounded-[14px] p-1.5"
                  >
                    <div className="flex min-w-0 items-center gap-2">
                      <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-[#EEE9FF] text-xs">
                        {c.emoji}
                      </span>
                      <div className="min-w-0">
                        <p className="flex items-center gap-0.5 text-[8px] font-extrabold">
                          {c.name}{' '}
                          <BadgeCheck className="h-2.5 w-2.5 text-[#6842F5]" />
                        </p>
                        <p className="truncate text-[7px] text-[#5D577A]">
                          {c.msg}
                        </p>
                      </div>
                    </div>
                    {c.unread && (
                      <span className="flex h-4 w-4 shrink-0 items-center justify-center rounded-full bg-[#6842F5] text-[6.5px] font-bold text-white">
                        {c.unread}
                      </span>
                    )}
                  </div>
                ))}
              </div>

              <div className="bento-lavender space-y-1 rounded-[14px] p-2">
                <div className="flex justify-start">
                  <span className="rounded-xl bg-white px-2 py-1 text-[7px] font-semibold">
                    Meet outside Block B in 5? 🧋
                  </span>
                </div>
                <div className="flex justify-end">
                  <span className="rounded-xl bg-[#6842F5] px-2 py-1 text-[7px] font-semibold text-white">
                    On my way!! 🛹
                  </span>
                </div>
              </div>
            </>
          )}

          {screen === 'profile' && (
            <>
              <div className="glass-surface rounded-[16px] p-2.5 text-center">
                <div className="mx-auto flex h-10 w-10 items-center justify-center rounded-full border-2 border-[#6842F5] bg-[#EEE9FF] text-base">
                  🪩
                </div>
                <p className="mt-1 font-[Poppins] text-[10.5px] font-extrabold">
                  Kabir Verma
                </p>
                <p className="text-[7px] font-bold text-[#6842F5]">
                  @kabir_cs • Verified ✓
                </p>
              </div>

              <div className="grid grid-cols-3 gap-1.5 text-center">
                <div className="bento-peach rounded-xl py-1.5">
                  <p className="text-[9.5px] font-extrabold">5d 🔥</p>
                  <p className="text-[6.5px] text-[#5D577A]">Streak</p>
                </div>
                <div className="bento-lavender rounded-xl py-1.5">
                  <p className="text-[9.5px] font-extrabold">18</p>
                  <p className="text-[6.5px] text-[#5D577A]">Buddies</p>
                </div>
                <div className="bento-mint rounded-xl py-1.5">
                  <p className="text-[9.5px] font-extrabold">3</p>
                  <p className="text-[6.5px] text-[#5D577A]">Jams</p>
                </div>
              </div>

              <div className="flex flex-wrap gap-1 text-[6.5px] font-bold">
                {['UI/UX', 'Cold Coffee', 'DSA', 'Hackathons'].map((tag) => (
                  <span
                    key={tag}
                    className="rounded-full bg-white/85 px-2 py-0.5 text-[#24143F]"
                  >
                    {tag}
                  </span>
                ))}
              </div>

              <div className="bento-lavender flex items-center justify-between rounded-[12px] p-2">
                <div className="flex items-center gap-1.5">
                  <ShieldCheck className="h-3 w-3 text-[#6842F5]" />
                  <span className="text-[7.5px] font-bold">
                    Safety Hub • Safe Walk
                  </span>
                </div>
                <span className="rounded-full bg-[#15803D] px-2 py-0.5 text-[6.5px] font-bold text-white">
                  SOS Ready
                </span>
              </div>

              <div className="bento-peach flex items-center justify-between rounded-[12px] p-2">
                <div className="flex items-center gap-1.5">
                  <Bell className="h-3 w-3 text-[#C2410C]" />
                  <span className="text-[7.5px] font-bold">
                    Pop-ups &amp; Aura Invite
                  </span>
                </div>
                <span className="rounded-full bg-white px-2 py-0.5 text-[6.5px] font-bold text-[#6842F5]">
                  /invite
                </span>
              </div>
            </>
          )}
        </div>

        {/* Floating Liquid Glass 5-Tab Dock */}
        <GlassBottomDock
          active={
            screen === 'plans'
              ? 'plans'
              : screen === 'events'
                ? 'events'
                : screen === 'chats'
                  ? 'chats'
                  : screen === 'profile' || screen === 'verify'
                    ? 'profile'
                    : 'home'
          }
        />
          </>
        )}
      </div>
    </div>
  );
}
