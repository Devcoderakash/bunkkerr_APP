import {
  ArrowUpRight,
  BadgeCheck,
  CalendarDays,
  CheckCircle2,
  Flame,
  GraduationCap,
  Lock,
  MessageCircle,
  ShieldCheck,
  Users,
} from 'lucide-react';
import { motion } from 'framer-motion';
import { useState } from 'react';
import { LivePhonePreview } from '../components/LivePhonePreview';
import {
  AURA_EARN_RULES,
  CAMPUS_KUDOS_ITEMS,
  CAMPUS_PULSE_ITEMS,
  DAILY_PLANS,
  OPEN_JAM_EXAMPLES,
  SENIOR_TOPIC_SHOWCASE,
} from '../data/bunkkerrsData';

export function FeaturesSection() {
  const [selectedPlanIdx, setSelectedPlanIdx] = useState(0);
  const [selectedTopicIdx, setSelectedTopicIdx] = useState(0);
  const activePlan = DAILY_PLANS[selectedPlanIdx];
  const activeSeniorTopic = SENIOR_TOPIC_SHOWCASE[selectedTopicIdx];

  return (
    <section id="features" className="relative overflow-hidden py-14 sm:py-24">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        {/* Editorial Section Opener */}
        <div className="max-w-3xl">
          <span className="inline-block text-[11px] font-bold uppercase tracking-[0.22em] text-[#6842F5]">
            Inside Bunkkerrs
          </span>
          <h2 className="mt-3 font-[Poppins] text-[1.85rem] font-extrabold leading-[1.06] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
            Everything new in Bunkkerrs — wrapped in Liquid Glass.
          </h2>
        </div>

        {/* FEATURE 1: Daily Plans — Interactive Lavender Mist Chapter */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="bento-lavender relative mt-10 grid items-center gap-8 overflow-hidden rounded-[28px] px-5 py-8 shadow-sm sm:mt-12 sm:gap-10 sm:rounded-[38px] sm:px-12 sm:py-14 lg:grid-cols-12"
        >
          <div className="min-w-0 lg:col-span-7">
            <span className="inline-block rounded-full bg-[#FFE58F] px-3.5 py-1 text-[11px] font-extrabold uppercase tracking-[0.16em] text-[#24143F]">
              01 • Daily Plans
            </span>
            <h3 className="mt-4 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              FREE HOUR?
              <br />
              <span className="text-[#6842F5]">MAKE IT COUNT.</span>
            </h3>
            <p className="mt-4 max-w-lg text-base leading-relaxed text-[#6B6687]">
              Tap your mood for the day—no long bios required. Pick a plan,
              drop an optional note, and immediately see who else is on the same
              wavelength.
            </p>

            {/* Interactive 5 Plans Selector */}
            <div className="mt-6 flex flex-wrap gap-2">
              {DAILY_PLANS.map((plan, index) => {
                const isSelected = index === selectedPlanIdx;
                return (
                  <button
                    key={plan.id}
                    type="button"
                    onClick={() => setSelectedPlanIdx(index)}
                    className={`inline-flex min-h-[44px] items-center gap-2 rounded-full px-4 py-2 text-xs font-bold transition-all duration-200 sm:text-sm ${
                      isSelected
                        ? 'brand-gradient text-white shadow-md shadow-[#6842F5]/25'
                        : 'bg-white text-[#24143F] hover:bg-[#D9D0FF]/60'
                    }`}
                  >
                    <span>{plan.emoji}</span>
                    <span>{plan.name}</span>
                  </button>
                );
              })}
            </div>

            {/* Live Selected Plan Preview Strip */}
            <div className="glass-surface mt-5 flex flex-col gap-2 rounded-[24px] p-4 sm:flex-row sm:items-center sm:justify-between">
              <div>
                <p className="text-xs font-bold uppercase tracking-wider text-[#6842F5]">
                  {activePlan.name} • {activePlan.vibeLabel}
                </p>
                <p className="mt-1 text-sm font-medium text-[#24143F]">
                  &ldquo;{activePlan.sampleNote}&rdquo;
                </p>
              </div>
              <span
                style={{
                  backgroundColor: activePlan.accentBg,
                  color: activePlan.accentText,
                }}
                className="inline-flex shrink-0 items-center gap-1 self-start rounded-full px-3 py-1 text-xs font-extrabold sm:self-center"
              >
                Live Vibe <ArrowUpRight className="h-3.5 w-3.5" aria-hidden="true" />
              </span>
            </div>
          </div>

          <div className="relative flex justify-center lg:col-span-5">
            <div
              aria-hidden="true"
              className="absolute inset-4 rounded-full bg-[#D9D0FF]/70 blur-2xl"
            />
            <LivePhonePreview
              screen="home"
              vibeOverride={{
                emoji: activePlan.emoji,
                name: activePlan.name,
                vibeLabel: activePlan.vibeLabel,
                sampleNote: activePlan.sampleNote,
              }}
              className="phone-elevation relative z-10 max-w-[215px] rotate-2 sm:max-w-[255px]"
            />
          </div>
        </motion.div>

        {/* NEW FEATURE BAND: Plans Tab — Crews (3–6) & Circle Check-ins */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="glass-surface mt-12 grid items-center gap-8 rounded-[28px] px-5 py-8 sm:mt-16 sm:gap-10 sm:rounded-[38px] sm:px-12 sm:py-14 lg:grid-cols-12"
        >
          <div className="min-w-0 lg:col-span-7">
            <span className="inline-flex items-center gap-2 rounded-full bg-[#FFE58F] px-3.5 py-1 text-[11px] font-extrabold uppercase tracking-[0.16em] text-[#24143F]">
              New • Plans Tab &amp; Crews (3–6)
            </span>
            <h3 className="mt-4 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              CREATE PLANS.
              <br />
              <span className="text-[#6842F5]">BUILD YOUR CREW.</span>
            </h3>
            <p className="mt-4 max-w-xl text-base leading-relaxed text-[#6B6687]">
              Post cafe runs, movie plans, study sprints, or city walks — invite
              buddies, form permanent Crews of 3–6 students, drop Circle Check-ins,
              and coordinate directly inside built-in Group Plan Chats.
            </p>
            <div className="mt-6 flex flex-wrap gap-2.5 text-xs font-bold">
              <span className="rounded-full bg-[#EEE9FF] px-4 py-2 text-[#6842F5]">
                🚀 Crews (3–6) &amp; Hackathon Teams
              </span>
              <span className="rounded-full bg-[#FFE58F] px-4 py-2 text-[#24143F]">
                💬 Group Plan Chats
              </span>
              <span className="rounded-full bg-[#FCE9F3] px-4 py-2 text-[#BE185D]">
                💗 Girls-Only Meetup Toggle
              </span>
              <span className="rounded-full bg-[#E2FAEE] px-4 py-2 text-[#065F46]">
                📍 Circle Check-in Feed
              </span>
            </div>
          </div>
          <div className="relative flex justify-center lg:col-span-5">
            <LivePhonePreview
              screen="plans"
              className="phone-elevation relative z-10 max-w-[215px] rotate-2 sm:max-w-[255px]"
            />
          </div>
        </motion.div>

        {/* NEW FEATURE BAND: Campus Aura, IST Streaks (+ Recovery Pass) & Campus Kudos */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="obsidian-stage mt-12 grid items-center gap-8 overflow-hidden rounded-[28px] border border-white/15 px-5 py-8 text-white shadow-2xl sm:mt-16 sm:gap-10 sm:rounded-[38px] sm:px-12 sm:py-14 lg:grid-cols-12"
        >
          <div className="min-w-0 lg:col-span-7">
            <span className="inline-flex items-center gap-2 rounded-full border border-white/20 bg-white/10 px-3.5 py-1 text-[11px] font-extrabold uppercase tracking-[0.16em] text-[#D8FF3E]">
              <Flame className="h-3.5 w-3.5" aria-hidden="true" />
              New • Campus Aura, Streaks &amp; Kudos
            </span>
            <h3 className="mt-4 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-white sm:text-5xl">
              EARN REAL AURA.
              <br />
              <span className="text-[#FFE58F]">SEND CAMPUS KUDOS.</span>
            </h3>
            <p className="mt-4 max-w-xl text-base leading-relaxed text-[#D9D0FF]">
              No fake likes — Campus Aura is server-computed from real college
              life: daily vibes, confirmed meetups, events, stories, and helpful
              Q&amp;A. Unlock Campus Titles (with a privacy toggle to hide your
              number), keep IST streaks alive with a Monthly Recovery Pass, and
              send 5 peer Kudos badges.
            </p>

            {/* How Aura Works */}
            <div className="mt-6 grid grid-cols-1 gap-2 sm:grid-cols-2">
              {AURA_EARN_RULES.map((rule) => (
                <div
                  key={rule.action}
                  className="flex items-center justify-between gap-2 rounded-2xl border border-white/14 bg-white/8 px-3.5 py-2.5 text-xs"
                >
                  <span className="font-semibold text-white/90">{rule.action}</span>
                  <span className="shrink-0 rounded-full bg-[#D8FF3E] px-2 py-0.5 text-[11px] font-extrabold text-[#14112B]">
                    {rule.points}
                  </span>
                </div>
              ))}
              <div className="flex items-center justify-between gap-2 rounded-2xl border border-[#FFE58F]/35 bg-[#FFE58F]/15 px-3.5 py-2.5 text-xs">
                <span className="font-semibold text-[#FFE58F]">
                  Monthly Streak Recovery + Weekly Recap
                </span>
                <span className="shrink-0 rounded-full bg-[#FFE58F] px-2 py-0.5 text-[11px] font-extrabold text-[#24143F]">
                  1 / mo
                </span>
              </div>
            </div>

            {/* 5 Campus Kudos Badges */}
            <div className="mt-6">
              <p className="text-[11px] font-bold uppercase tracking-[0.16em] text-white/75">
                5 Peer-Recognized Campus Kudos Badges
              </p>
              <div className="mt-2.5 flex flex-wrap gap-2">
                {CAMPUS_KUDOS_ITEMS.map((kudos) => (
                  <span
                    key={kudos.label}
                    className="inline-flex items-center gap-1.5 rounded-full border border-white/20 bg-white/10 px-3 py-1.5 text-xs font-bold text-white"
                    title={kudos.tagline}
                  >
                    <span>{kudos.emoji}</span>
                    <span>{kudos.label}</span>
                  </span>
                ))}
              </div>
            </div>
          </div>

          <div className="relative flex justify-center lg:col-span-5">
            <LivePhonePreview
              screen="aura"
              className="phone-elevation relative z-10 max-w-[215px] -rotate-2 sm:max-w-[255px]"
            />
          </div>
        </motion.div>

        {/* FEATURE 2: Find Your Buddies — Unboxed Asymmetrical Split */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="mt-16 grid items-center gap-10 sm:mt-20 sm:gap-12 lg:grid-cols-12"
        >
          <div className="relative order-2 flex justify-center lg:order-1 lg:col-span-5">
            <div
              aria-hidden="true"
              className="absolute left-1/2 top-1/2 h-56 w-56 -translate-x-1/2 -translate-y-1/2 rounded-full bg-[#D9D0FF]/65 sm:h-80 sm:w-80"
            />
            <LivePhonePreview
              screen="matches"
              className="phone-elevation relative z-10 max-w-[215px] -rotate-2 sm:max-w-[255px]"
            />

            {/* Overlapping Gen-Z Emoji Avatar Cluster inspired by the app */}
            <div className="glass-surface app-nav-shadow absolute -bottom-2 right-1 z-20 flex items-center gap-2 rounded-full px-3 py-1.5 sm:-bottom-3 sm:right-4 sm:px-4 sm:py-2">
              <div className="flex -space-x-2">
                {['🪩', '🦋', '🎧', '🧋'].map((emoji) => (
                  <span
                    key={emoji}
                    className="flex h-7 w-7 items-center justify-center rounded-full border-2 border-white bg-[#EEE9FF] text-xs sm:h-8 sm:w-8 sm:text-sm"
                  >
                    {emoji}
                  </span>
                ))}
              </div>
              <span className="text-[11px] font-bold text-[#24143F] sm:text-xs">
                Matched by Vibe
              </span>
            </div>
          </div>

          <div className="order-1 min-w-0 lg:order-2 lg:col-span-7 lg:pl-6">
            <span className="inline-flex items-center gap-2 text-[11px] font-bold uppercase tracking-[0.22em] text-[#6842F5]">
              <Users className="h-4 w-4" aria-hidden="true" />
              02 • Verified Buddies &amp; @Handles
            </span>
            <h3 className="mt-3 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              REAL STUDENTS ONLY.
              <br />
              <span className="text-[#6842F5]">YOUR COLLEGE, YOUR CREW.</span>
            </h3>
            <p className="mt-5 max-w-xl text-base leading-relaxed text-[#6B6687] sm:text-lg">
              Sign up with any normal email, verify your student ID card once,
              and claim your unique <span className="font-semibold text-[#24143F]">@handle</span>.
              Search verified peers in your own college, match by vibe, and
              control who follows you with built-in Follow Approval.
            </p>
            <div className="mt-7 flex flex-wrap gap-2.5 text-xs font-bold">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#EEE9FF] px-4 py-2 text-[#6842F5]">
                <BadgeCheck className="h-3.5 w-3.5" aria-hidden="true" />
                ID-Verified Campus Only
              </span>
              <span className="rounded-full bg-[#FFE58F] px-4 py-2 text-[#24143F]">
                Unique @Handle Search
              </span>
              <span className="rounded-full bg-[#FFAD9E]/45 px-4 py-2 text-[#24143F]">
                Follow Approval &amp; Girls-Only Toggle
              </span>
            </div>
          </div>
        </motion.div>
      </div>

      {/* FEATURES 3 & 4: Full-Bleed Deep Plum Editorial Band (Open Jams + Campus Pulse) */}
      <div className="plum-gradient relative mt-16 py-14 text-white sm:mt-24 sm:py-24">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
          <div className="grid gap-12 lg:grid-cols-12 lg:gap-12">
            {/* Feature 3 — Open Jams */}
            <motion.div
              initial={{ opacity: 0, y: 18 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true, amount: 0.2 }}
              transition={{ duration: 0.45 }}
              className="min-w-0 lg:col-span-6"
            >
              <span className="inline-flex items-center gap-2 rounded-full bg-[#FFAD9E] px-3.5 py-1 text-[11px] font-extrabold uppercase tracking-[0.16em] text-[#24143F]">
                <Flame className="h-3.5 w-3.5" aria-hidden="true" />
                03 • Open Jams
              </span>
              <h3 className="mt-4 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-white sm:text-4xl lg:text-[2.75rem]">
                GOOD PLANS START
                <br />
                <span className="text-[#FFE58F]">SPONTANEOUSLY.</span>
              </h3>
              <p className="mt-4 max-w-lg text-sm leading-relaxed text-[#D9D0FF] sm:text-base">
                Spot live study grinds, iced-coffee UI critiques, or evening
                lawn jams happening across campus—see who is there and join with
                a single tap.
              </p>

              {/* Dynamic Staggered Jam Strips */}
              <div className="mt-7 space-y-3">
                {OPEN_JAM_EXAMPLES.map((jam, idx) => (
                  <div
                    key={jam.title}
                    className={`flex items-center justify-between gap-3 rounded-[20px] bg-white/10 px-4 py-3.5 backdrop-blur-xs transition-transform duration-200 hover:translate-x-1 sm:gap-4 sm:rounded-[22px] sm:px-5 sm:py-4 ${
                      idx === 1 ? 'sm:ml-6 bg-white/14' : ''
                    }`}
                  >
                    <div className="min-w-0 flex-1">
                      <p className="font-[Poppins] text-sm font-bold text-white sm:text-base">
                        {jam.title}
                      </p>
                      <p className="mt-0.5 text-xs text-[#D9D0FF]">
                        {jam.time} • <span className="text-[#FFE58F]">{jam.spots}</span>
                      </p>
                    </div>
                    <div className="flex shrink-0 -space-x-1.5">
                      {jam.avatars.map((avatar) => (
                        <span
                          key={avatar}
                          className="flex h-8 w-8 items-center justify-center rounded-full border-2 border-[#24143F] bg-[#EEE9FF] text-sm"
                        >
                          {avatar}
                        </span>
                      ))}
                    </div>
                  </div>
                ))}
              </div>
            </motion.div>

            {/* Feature 4 — Campus Pulse */}
            <motion.div
              initial={{ opacity: 0, y: 18 }}
              whileInView={{ opacity: 1, y: 0 }}
              viewport={{ once: true, amount: 0.2 }}
              transition={{ duration: 0.45, delay: 0.08 }}
              className="flex flex-col justify-between lg:col-span-6 lg:border-l lg:border-white/15 lg:pl-12"
            >
              <div>
                <span className="inline-flex items-center gap-2 rounded-full bg-[#A88BFF]/25 px-3.5 py-1 text-[11px] font-extrabold uppercase tracking-[0.16em] text-[#FFE58F]">
                  <span className="h-2 w-2 rounded-full bg-[#FFE58F]" />
                  04 • Campus Pulse
                </span>
                <h3 className="mt-4 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-white sm:text-4xl lg:text-[2.75rem]">
                  KNOW WHAT&apos;S
                  <br />
                  <span className="text-[#A88BFF]">HAPPENING.</span>
                </h3>
                <p className="mt-4 max-w-lg text-sm leading-relaxed text-[#D9D0FF] sm:text-base">
                  Check live plan momentum across campus—from who is locking in
                  for exams to who is hanging at the canteen—and jump straight
                  into matching students or complete your Daily Quest.
                </p>
              </div>

              <div className="mt-7 grid grid-cols-2 gap-2.5 sm:gap-3">
                {CAMPUS_PULSE_ITEMS.map((pulse) => (
                  <div
                    key={pulse.tag}
                    className="flex items-center justify-between gap-2 rounded-[16px] bg-white/8 px-3.5 py-2.5 sm:rounded-[18px] sm:px-4 sm:py-3"
                  >
                    <div className="min-w-0">
                      <p className="text-[11px] font-bold uppercase tracking-wider text-[#D9D0FF] sm:text-xs">
                        {pulse.tag}
                      </p>
                      <p className="truncate font-[Poppins] text-xs font-bold text-white sm:text-sm">
                        {pulse.label}
                      </p>
                    </div>
                    <span
                      style={{ backgroundColor: pulse.color }}
                      className="h-2.5 w-2.5 shrink-0 rounded-full sm:h-3 sm:w-3"
                    />
                  </div>
                ))}
                <div className="flex items-center justify-between gap-2 rounded-[16px] bg-[#FFE58F] px-3.5 py-2.5 text-[#24143F] sm:rounded-[18px] sm:px-4 sm:py-3">
                  <div className="min-w-0">
                    <p className="text-[10px] font-extrabold uppercase tracking-wider sm:text-[11px]">
                      Daily Drop &amp; Aura
                    </p>
                    <p className="truncate font-[Poppins] text-xs font-bold sm:text-sm">
                      IST Streaks + Pass
                    </p>
                  </div>
                  <CheckCircle2 className="h-4 w-4 shrink-0 sm:h-5 sm:w-5" aria-hidden="true" />
                </div>
              </div>
            </motion.div>
          </div>
        </div>
      </div>

      {/* FEATURES 5, ASK A SENIOR & 6 */}
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        {/* NEW Feature — Ask a Senior (Mentors & Campus Q&A) */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="mt-16 grid items-center gap-8 rounded-[28px] bg-[#EEE9FF] px-5 py-8 sm:mt-24 sm:gap-10 sm:rounded-[38px] sm:px-12 sm:py-14 lg:grid-cols-12"
        >
          <div className="min-w-0 lg:col-span-6">
            <span className="inline-flex items-center gap-2 rounded-full bg-[#FFE58F] px-3.5 py-1 text-[11px] font-extrabold uppercase tracking-[0.16em] text-[#24143F]">
              <GraduationCap className="h-3.5 w-3.5" aria-hidden="true" />
              New • Ask a Senior
            </span>
            <h3 className="mt-4 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              REAL ADVICE FROM
              <br />
              <span className="text-[#6842F5]">YOUR OWN SENIORS.</span>
            </h3>
            <p className="mt-4 max-w-xl text-base leading-relaxed text-[#6B6687]">
              Skip random generic internet advice. Ask questions to verified
              upperclassmen &amp; alumni from your own college, upvote helpful
              answers, or request a 1-on-1 mentorship chat.
            </p>

            {/* Interactive Topic Filter Pills */}
            <div className="mt-6 flex flex-wrap gap-2">
              {SENIOR_TOPIC_SHOWCASE.map((topic, index) => {
                const isSelected = index === selectedTopicIdx;
                return (
                  <button
                    key={topic.id}
                    type="button"
                    onClick={() => setSelectedTopicIdx(index)}
                    className={`inline-flex min-h-[44px] items-center rounded-full px-4 py-2 text-xs font-bold transition-all duration-200 sm:text-sm ${
                      isSelected
                        ? 'bg-[#24143F] text-white shadow-md'
                        : 'bg-white text-[#24143F] hover:bg-[#D9D0FF]/60'
                    }`}
                  >
                    {topic.label}
                  </button>
                );
              })}
            </div>
          </div>

          <div className="lg:col-span-6">
            <div className="liquid-prism-card rounded-[28px] p-6 sm:p-7">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <span
                  style={{ backgroundColor: activeSeniorTopic.badgeColor }}
                  className="rounded-full px-3 py-1 text-[11px] font-extrabold uppercase tracking-wider text-[#24143F]"
                >
                  {activeSeniorTopic.label}
                </span>
                <span className="text-xs font-semibold text-[#6842F5]">
                  Same-College Q&amp;A
                </span>
              </div>
              <h4 className="mt-4 font-[Poppins] text-lg font-bold leading-snug text-[#24143F] sm:text-xl">
                {activeSeniorTopic.question}
              </h4>
              <div className="mt-4 rounded-2xl bg-[#F8F6FF] p-4">
                <p className="text-xs font-bold uppercase tracking-wider text-[#6842F5]">
                  {activeSeniorTopic.seniorTag}
                </p>
                <p className="mt-1.5 text-sm leading-relaxed text-[#24143F]/85">
                  &ldquo;{activeSeniorTopic.answerPreview}&rdquo;
                </p>
              </div>
              <div className="mt-4 flex flex-wrap items-center justify-between gap-2 text-xs font-semibold text-[#6B6687]">
                <span>1-on-1 Mentor Requests</span>
                <span>Auto-moderated &amp; Spam Protected</span>
              </div>
            </div>
          </div>
        </motion.div>

        {/* Feature 5 — College Events */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="mt-16 grid items-center gap-10 sm:mt-22 sm:gap-12 lg:grid-cols-12"
        >
          <div className="min-w-0 lg:col-span-7">
            <span className="inline-flex items-center gap-2 text-[11px] font-bold uppercase tracking-[0.22em] text-[#6842F5]">
              <CalendarDays className="h-4 w-4" aria-hidden="true" />
              05 • College Events
            </span>
            <h3 className="mt-3 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              MORE THAN JUST
              <br />
              <span className="text-[#6842F5]">ATTENDING CLASSES.</span>
            </h3>
            <p className="mt-5 max-w-xl text-base leading-relaxed text-[#6B6687] sm:text-lg">
              Search hackathons, fests, workshops, and club meetups in seconds.
              Save events to My Events, track registrations cleanly, and respect
              Girls-only meetup spaces automatically.
            </p>

            <div className="mt-7 flex flex-wrap gap-2.5 text-xs font-bold text-[#24143F]">
              <span className="rounded-full bg-[#EEE9FF] px-4 py-2 text-[#6842F5]">
                Hackathons &amp; Workshops
              </span>
              <span className="rounded-full bg-[#FFE58F] px-4 py-2">
                Cultural Fests
              </span>
              <span className="rounded-full bg-[#FFAD9E]/45 px-4 py-2">
                1-Tap Register &amp; Bookmark
              </span>
            </div>
          </div>

          <div className="relative flex justify-center lg:col-span-5">
            <div
              aria-hidden="true"
              className="absolute inset-x-8 top-6 bottom-3 rounded-[30px] bg-[#FFAD9E]/35 -rotate-3 sm:inset-x-4 sm:top-8 sm:bottom-4 sm:rounded-[38px]"
            />
            <LivePhonePreview
              screen="events"
              className="phone-elevation relative z-10 max-w-[215px] rotate-2 sm:max-w-[255px]"
            />
          </div>
        </motion.div>

        {/* Feature 6 — Real-Time Chats & Safety */}
        <motion.div
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true, amount: 0.2 }}
          transition={{ duration: 0.45 }}
          className="glass-surface app-soft-shadow mt-16 grid items-center gap-10 rounded-[28px] px-5 py-8 sm:mt-24 sm:gap-12 sm:rounded-[38px] sm:px-12 sm:py-14 lg:grid-cols-12"
        >
          <div className="relative flex items-center justify-center lg:col-span-6">
            <div className="w-[54%] max-w-[195px] shrink-0 -rotate-2 sm:w-auto sm:max-w-[240px]">
              <LivePhonePreview
                screen="chats"
                className="phone-elevation relative z-20 max-w-full sm:max-w-[240px]"
              />
            </div>
            <div className="-ml-8 mt-8 w-[44%] max-w-[160px] shrink-0 rotate-3 sm:-ml-12 sm:mt-12 sm:w-auto sm:max-w-[192px]">
              <LivePhonePreview
                screen="profile"
                className="phone-elevation max-w-full sm:max-w-[192px]"
              />
            </div>
          </div>

          <div className="min-w-0 lg:col-span-6">
            <span className="inline-flex items-center gap-2 text-[11px] font-bold uppercase tracking-[0.22em] text-[#6842F5]">
              <MessageCircle className="h-4 w-4" aria-hidden="true" />
              06 • Real-Time Chats &amp; Safety
            </span>
            <h3 className="mt-3 font-[Poppins] text-[1.75rem] font-extrabold leading-[1.04] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              FROM STRANGERS
              <br />
              <span className="text-[#6842F5]">TO CAMPUS FRIENDS.</span>
            </h3>
            <p className="mt-5 text-base leading-relaxed text-[#6B6687]">
              Move straight from a match into live 1-on-1 conversations with
              instant message updates, unread badges, and built-in student
              protection so every chat stays comfortable.
            </p>

            <div className="mt-6 flex flex-col gap-3">
              <div className="flex items-start gap-3 rounded-[20px] bg-[#F8F6FF] p-4">
                <MessageCircle className="mt-0.5 h-5 w-5 shrink-0 text-[#6842F5]" />
                <p className="text-sm font-medium text-[#24143F]">
                  Realtime chats &amp; plan groups with Snapchat-style Android
                  heads-up pop-ups, custom pop chime, and Invite Friends links.
                </p>
              </div>
              <div className="flex items-start gap-3 rounded-[20px] bg-[#EEE9FF] p-4">
                <ShieldCheck className="mt-0.5 h-5 w-5 shrink-0 text-[#6842F5]" />
                <p className="text-sm font-medium text-[#24143F]">
                  Dedicated Safety Hub with live Safe Walk ETA tracking, one-tap
                  SOS alerts to trusted buddies, Follow Approval, and Block &amp; Report.
                </p>
              </div>
              <div className="flex items-start gap-3 rounded-[20px] bg-[#FFE58F]/45 p-4">
                <Lock className="mt-0.5 h-5 w-5 shrink-0 text-[#24143F]" />
                <p className="text-sm font-medium text-[#24143F]">
                  24h Stories, Aura &amp; Kudos leaderboards with Monthly Streak
                  Recovery Pass, plus 30-day automatic ID photo purge.
                </p>
              </div>
            </div>
          </div>
        </motion.div>
      </div>
    </section>
  );
}
