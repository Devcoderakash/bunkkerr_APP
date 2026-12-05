import {
  ArrowRight,
  Calendar,
  Download,
  GraduationCap,
  MessageCircle,
  ShieldCheck,
  Sparkles,
  Zap,
} from 'lucide-react';
import { motion } from 'framer-motion';
import { useState } from 'react';
import { LivePhonePreview } from '../components/LivePhonePreview';
import { LAUNCH_STATUS, type PreviewScreenId } from '../data/bunkkerrsData';

const HERO_TABS: ReadonlyArray<{
  id: PreviewScreenId;
  emoji: string;
  label: string;
}> = [
  { id: 'splash', emoji: '✨', label: 'Splash' },
  { id: 'home', emoji: '🪩', label: 'Home' },
  { id: 'plans', emoji: '🧭', label: 'Plans & Crews' },
  { id: 'aura', emoji: '🔥', label: 'Aura & Kudos' },
  { id: 'matches', emoji: '🦋', label: 'Matches' },
  { id: 'events', emoji: '👾', label: 'Events' },
  { id: 'chats', emoji: '💬', label: 'Chats' },
];

interface HeroSectionProps {
  onComingSoonClick: () => void;
}

export function HeroSection(_props: HeroSectionProps) {
  const [heroScreen, setHeroScreen] = useState<PreviewScreenId>('home');
  const secondaryScreen: PreviewScreenId =
    heroScreen === 'splash' ? 'home' : heroScreen === 'plans' ? 'chats' : 'splash';
  return (
    <section
      id="home"
      className="relative overflow-hidden pb-14 pt-4 sm:pb-24 sm:pt-10 lg:pt-12"
    >
      {/* Organic asymmetrical ambient background blobs */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute -right-24 top-0 h-[300px] w-[300px] rounded-full bg-[#D9D0FF]/55 blur-3xl sm:h-[420px] sm:w-[420px] lg:h-[560px] lg:w-[560px]"
      />
      <div
        aria-hidden="true"
        className="pointer-events-none absolute -left-24 bottom-8 h-[220px] w-[220px] rounded-full bg-[#FFE58F]/30 blur-3xl sm:h-[280px] sm:w-[280px]"
      />

      <div className="relative mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="grid items-center gap-10 lg:grid-cols-12 lg:gap-6">
          {/* Expressive Oversized Editorial Typography Column */}
          <motion.div
            initial={{ opacity: 0, y: 18 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.45 }}
            className="relative z-20 min-w-0 lg:col-span-6"
          >
            <div className="inline-flex items-center gap-2 rounded-full bg-[#EEE9FF] px-3.5 py-1.5 text-[10px] font-bold uppercase tracking-[0.15em] text-[#6842F5] sm:px-4 sm:text-[11px] sm:tracking-[0.17em]">
              <span className="h-2 w-2 rounded-full bg-[#FFAD9E]" aria-hidden="true" />
              <span>Skip class. Not the people.</span>
            </div>

            <h1 className="mt-4 font-[Poppins] text-[clamp(1.85rem,8.4vw,2.65rem)] font-extrabold leading-[0.98] tracking-[-0.04em] text-[#24143F] sm:mt-5 sm:text-[3.75rem] lg:text-[4.35rem]">
              <span className="block">COLLEGE LIFE.</span>
              <span className="block text-[#5B3CE8]">BUT MAKE IT</span>
              <span className="relative mt-1 inline-block max-w-full">
                <span
                  aria-hidden="true"
                  className="absolute inset-x-0 bottom-0.5 -z-10 h-3.5 -rotate-1 rounded-full bg-[#FFE58F] sm:bottom-1 sm:h-5"
                />
                <span className="text-[#24143F]">UNFORGETTABLE.</span>
              </span>
            </h1>

            <p className="mt-5 max-w-lg text-[15px] font-medium leading-relaxed text-[#6B6687] sm:mt-6 sm:text-lg">
              Now crafted in signature Liquid Glass UI — verify your student ID,
              set daily vibes &amp; Daily Drops, form Crews (3–6), ask verified
              seniors, join live campus events, and get Snapchat-style heads-up
              pop-ups with Safe Walk protection built in.
            </p>

            <div className="mt-7 flex flex-col gap-3 sm:mt-8 sm:flex-row sm:items-center">
              <a
                href="#features"
                className="app-glow-button inline-flex min-h-[52px] w-full items-center justify-center gap-2.5 whitespace-nowrap rounded-full px-6 py-3.5 text-[15px] font-bold text-white transition-all duration-200 hover:-translate-y-0.5 hover:opacity-95 focus:outline-none focus-visible:ring-2 focus-visible:ring-[#6842F5] focus-visible:ring-offset-2 sm:min-h-[54px] sm:w-auto sm:px-7"
              >
                <span>Explore Bunkkerrs</span>
                <ArrowRight className="h-4 w-4" aria-hidden="true" />
              </a>

              <a
                href={LAUNCH_STATUS.apkDownloadUrl}
                download={LAUNCH_STATUS.apkFileName}
                className="liquid-prism-card inline-flex min-h-[52px] w-full items-center justify-center gap-2.5 whitespace-nowrap rounded-full px-6 py-3.5 text-[15px] font-bold text-[#24143F] transition-all duration-200 hover:-translate-y-0.5 hover:bg-[#FFE58F] focus:outline-none focus-visible:ring-2 focus-visible:ring-[#6842F5] sm:min-h-[54px] sm:w-auto"
              >
                <Download className="h-4 w-4 text-[#6842F5]" aria-hidden="true" />
                <span>Download APK ({LAUNCH_STATUS.apkSizeShort})</span>
              </a>
            </div>

            {/* Highlight feature chips */}
            <div className="mt-6 flex flex-wrap items-center gap-2 text-[11px] font-bold text-[#24143F] sm:mt-7 sm:text-xs">
              <span className="glass-surface inline-flex items-center gap-1.5 rounded-full px-3 py-1.5 sm:px-3.5">
                <Sparkles className="h-3.5 w-3.5 text-[#6842F5]" aria-hidden="true" />
                Liquid Glass UI
              </span>
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#FFE58F] px-3 py-1.5 sm:px-3.5">
                <ShieldCheck className="h-3.5 w-3.5 text-[#5B3CE8]" aria-hidden="true" />
                Crews (3–6) &amp; Safe Walk
              </span>
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#FFAD9E]/45 px-3 py-1.5 sm:px-3.5">
                <GraduationCap className="h-3.5 w-3.5 text-[#24143F]" aria-hidden="true" />
                Ask a Senior &amp; Live Events
              </span>
              <span className="rounded-full bg-[#D9D0FF]/80 px-3 py-1.5 sm:px-3.5">
                Heads-up Chime + Streaks
              </span>
            </div>
          </motion.div>

          {/* Asymmetrical Layered Smartphone Showcase */}
          <motion.div
            initial={{ opacity: 0, y: 22 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.55, delay: 0.08 }}
            className="relative mx-auto w-full max-w-xl min-w-0 lg:col-span-6"
          >
            {/* Sculpted Obsidian-Violet Gen-Z Liquid Glass stage */}
            <div className="obsidian-stage relative overflow-hidden rounded-[30px] border border-white/15 px-3 pb-7 pt-8 shadow-2xl sm:overflow-visible sm:rounded-[42px] sm:px-8 sm:pb-10 sm:pt-12">
              <div
                aria-hidden="true"
                className="pointer-events-none absolute -right-3 -top-3 h-16 w-16 rounded-full bg-[#FFE58F] opacity-90 sm:-right-5 sm:-top-5 sm:h-24 sm:w-24"
              />
              <div
                aria-hidden="true"
                className="pointer-events-none absolute -bottom-3 -left-3 h-14 w-14 rounded-[20px] rotate-12 bg-[#FFAD9E]/90 sm:-bottom-4 sm:-left-4 sm:h-20 sm:w-20 sm:rounded-[24px]"
              />

              <div className="relative z-10 flex items-center justify-center">
                {/* Primary Interactive Screen */}
                <motion.div
                  animate={{ y: [0, -6, 0] }}
                  transition={{
                    duration: 5.5,
                    repeat: Infinity,
                    ease: 'easeInOut',
                  }}
                  className="relative z-20 w-[56%] max-w-[215px] shrink-0 -rotate-2 sm:w-auto sm:max-w-[255px]"
                >
                  <LivePhonePreview
                    screen={heroScreen}
                    className="phone-elevation max-w-full sm:max-w-[255px]"
                  />
                </motion.div>

                {/* Overlapping Secondary Screen */}
                <motion.div
                  animate={{ y: [0, 6, 0] }}
                  transition={{
                    duration: 6.2,
                    repeat: Infinity,
                    ease: 'easeInOut',
                  }}
                  className="relative z-10 -ml-9 mt-10 w-[47%] max-w-[178px] shrink-0 rotate-3 sm:-ml-14 sm:mt-14 sm:w-auto sm:max-w-[212px]"
                >
                  <LivePhonePreview
                    screen={secondaryScreen}
                    className="phone-elevation max-w-full sm:max-w-[212px]"
                  />
                </motion.div>
              </div>

              {/* Interactive Live Preview Pill Switcher */}
              <div className="relative z-30 mt-5 flex flex-wrap items-center justify-center gap-1.5">
                {HERO_TABS.map((tab) => {
                  const isActive = tab.id === heroScreen;
                  return (
                    <button
                      key={tab.id}
                      type="button"
                      onClick={() => setHeroScreen(tab.id)}
                      className={`inline-flex items-center gap-1 rounded-full px-3 py-1.5 text-[11px] font-bold transition-all duration-150 ${
                        isActive
                          ? 'bg-[#FFE58F] text-[#24143F] shadow-sm'
                          : 'border border-white/15 bg-white/10 text-white/85 hover:bg-white/20'
                      }`}
                    >
                      <span>{tab.emoji}</span>
                      <span>{tab.label}</span>
                    </button>
                  );
                })}
              </div>

              {/* Floating Editorial Annotations */}
              <div className="glass-surface app-nav-shadow absolute -left-2 top-6 z-30 hidden items-center gap-2 rounded-full px-3 py-1.5 text-xs font-extrabold text-[#24143F] -rotate-3 sm:flex">
                <img
                  src="/images/app_logo.png?v=2"
                  alt=""
                  className="h-5 w-5 rounded-md object-cover"
                />
                New b✦ Logo + Splash
              </div>

              <div className="glass-surface app-nav-shadow absolute -right-3 bottom-24 z-30 hidden items-center gap-2 rounded-full px-3.5 py-2 text-xs font-bold text-[#24143F] rotate-2 sm:flex">
                <Calendar className="h-3.5 w-3.5 text-[#6842F5]" aria-hidden="true" />
                Crews (3–6) &amp; Events 🪩
              </div>

              <div className="app-nav-shadow absolute -left-4 bottom-24 z-30 hidden items-center gap-2 rounded-full bg-[#FFAD9E] px-3.5 py-2 text-xs font-extrabold text-[#24143F] -rotate-2 sm:flex">
                <Zap className="h-3.5 w-3.5 text-[#24143F]" aria-hidden="true" />
                Safe Walk + SOS Shield
              </div>

              <div className="glass-surface app-nav-shadow absolute right-8 -top-3 z-30 hidden items-center gap-2 rounded-full px-3.5 py-2 text-xs font-bold text-[#6842F5] sm:flex">
                <MessageCircle className="h-3.5 w-3.5" aria-hidden="true" />
                Heads-up Pop-up 🔔
              </div>
            </div>

            {/* Clean mobile annotation strip */}
            <div className="mt-4 flex flex-wrap justify-center gap-2 sm:hidden">
              <span className="glass-surface rounded-full px-3 py-1.5 text-xs font-bold text-[#24143F]">
                Liquid Glass UI
              </span>
              <span className="rounded-full bg-[#FFE58F] px-3 py-1.5 text-xs font-bold text-[#24143F]">
                Crews &amp; Plans
              </span>
              <span className="rounded-full bg-[#EEE9FF] px-3 py-1.5 text-xs font-bold text-[#6842F5]">
                Safe Walk &amp; Streaks
              </span>
            </div>
          </motion.div>
        </div>
      </div>
    </section>
  );
}
