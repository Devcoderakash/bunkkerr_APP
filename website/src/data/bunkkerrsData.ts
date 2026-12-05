export const LAUNCH_STATUS = {
  appName: 'Bunkkerrs',
  tagline: 'Skip class. Not the people.',
  apkDownloadUrl: 'https://3bntyfmwlow2t3zk.public.blob.vercel-storage.com/Bunkkerrs.apk',
  apkFileName: 'Bunkkerrs.apk',
  apkSizeShort: '69 MB',
  apkSizeLabel: 'Android APK • 69 MB',
  ctaLabel: 'DOWNLOAD ANDROID APK',
  navCtaLabel: 'Download APK',
  modalTitle: 'Install Bunkkerrs on Android',
  modalBody:
    'Download the official Bunkkerrs Android release APK directly (69 MB). If Android asks, enable "Install unknown apps" once for your browser to complete setup.',
  bannerHeadlineTop: 'YOUR CAMPUS.',
  bannerHeadlineMid: 'YOUR PEOPLE.',
  bannerHeadlineBottom: 'YOUR NEXT CHAPTER.',
  bannerSupport:
    'Sign up with any personal or college email, verify your student ID once, claim your @handle, and turn every free hour into real campus connections.',
} as const;

export interface NavItem {
  id: string;
  label: string;
  href: string;
}

export const NAV_LINKS: NavItem[] = [
  { id: 'home', label: 'Home', href: '#home' },
  { id: 'features', label: 'Features', href: '#features' },
  { id: 'app-preview', label: 'App Preview', href: '#app-preview' },
  { id: 'about', label: 'About', href: '#about' },
  { id: 'faq', label: 'FAQ', href: '#faq' },
];

export interface DailyPlanOption {
  id: 'bunk' | 'study' | 'canteen' | 'chill' | 'library';
  name: string;
  vibeLabel: string;
  emoji: string;
  sampleNote: string;
  accentBg: string;
  accentText: string;
}

export const DAILY_PLANS: DailyPlanOption[] = [
  {
    id: 'bunk',
    name: 'Bunk',
    vibeLabel: 'Skipping class',
    emoji: '🛹',
    sampleNote: 'Free till 3 PM around campus — down for chai or a walk.',
    accentBg: '#FFE58F',
    accentText: '#24143F',
  },
  {
    id: 'study',
    name: 'Study',
    vibeLabel: 'Locking in',
    emoji: '🎧',
    sampleNote: 'DSA & OS sprint in Block B reading room. Accountability buddy?',
    accentBg: '#D9D0FF',
    accentText: '#24143F',
  },
  {
    id: 'canteen',
    name: 'Canteen',
    vibeLabel: 'Snack run',
    emoji: '🧋',
    sampleNote: 'Cold coffee & maggi run between lectures at the main canteen.',
    accentBg: '#FFAD9E',
    accentText: '#24143F',
  },
  {
    id: 'chill',
    name: 'Chill',
    vibeLabel: 'Just vibes',
    emoji: '🪩',
    sampleNote: 'Sitting on the central lawn with music — pull up anytime.',
    accentBg: '#A88BFF',
    accentText: '#FFFFFF',
  },
  {
    id: 'library',
    name: 'Library',
    vibeLabel: 'Quiet hours',
    emoji: '🕯️',
    sampleNote: 'Library 2nd floor silent zone till evening. Lo-fi focus mode.',
    accentBg: '#EEE9FF',
    accentText: '#24143F',
  },
];

export const OPEN_JAM_EXAMPLES = [
  {
    title: 'DSA grind, Library 2nd floor',
    time: 'Now • 4:30 PM',
    spots: '3 spots left',
    avatars: ['✨', '👾', '🎧'],
  },
  {
    title: 'Iced coffee & UI critique',
    time: '5:00 PM • Main Canteen',
    spots: '4 spots left',
    avatars: ['🧋', '🦋'],
  },
  {
    title: 'Sunset acoustic jam on the quad',
    time: '6:15 PM • Central Lawn',
    spots: '5 spots left',
    avatars: ['🎧', '🌙', '🪩'],
  },
];

export const CAMPUS_KUDOS_ITEMS = [
  { emoji: '🔥', label: 'Legend', tagline: 'Came through big time', tone: '#FFE58F' },
  { emoji: '🛟', label: 'Saved Me', tagline: 'Clutch rescue on campus', tone: '#D9D0FF' },
  { emoji: '📝', label: 'Great Notes', tagline: 'Exam-saving study material', tone: '#FFAD9E' },
  { emoji: '✨', label: 'Great Company', tagline: 'Easygoing, zero awkwardness', tone: '#E2FAEE' },
  { emoji: '🎓', label: 'Helpful Senior', tagline: 'Warm guidance & honest advice', tone: '#EEE9FF' },
] as const;

export const AURA_EARN_RULES = [
  { action: 'Confirmed Meetup ("We met")', points: '+20 Aura' },
  { action: 'Verified Event Attendance', points: '+15 Aura' },
  { action: 'Daily Vibe Check-in', points: '+5 Aura' },
  { action: 'Helpful Q&A Upvote', points: '+5 Aura' },
  { action: '24h Story Participation', points: '+4 Aura' },
] as const;

export const CAMPUS_PULSE_ITEMS = [
  { label: 'Skipping class', tag: 'Bunk', color: '#FFE58F' },
  { label: 'Locking in', tag: 'Study', color: '#D9D0FF' },
  { label: 'Snack run', tag: 'Canteen', color: '#FFAD9E' },
  { label: 'Just vibes', tag: 'Chill', color: '#A88BFF' },
  { label: 'Quiet hours', tag: 'Library', color: '#EEE9FF' },
];

export interface SeniorTopicShowcase {
  id: string;
  label: string;
  question: string;
  answerPreview: string;
  seniorTag: string;
  badgeColor: string;
}

export const SENIOR_TOPIC_SHOWCASE: SeniorTopicShowcase[] = [
  {
    id: 'placements',
    label: 'Placements',
    question: 'How should 3rd-year students split time between DSA and projects?',
    answerPreview:
      'Keep 60% on core Striver/NeetCode patterns and 40% on two deployed projects you can explain end-to-end.',
    seniorTag: '4th Year Mentor • CSE',
    badgeColor: '#FFE58F',
  },
  {
    id: 'dsa',
    label: 'DSA & Coding',
    question: 'Best roadmap to break out of easy LeetCode questions?',
    answerPreview:
      'Group problems by pattern (sliding window, trees, graphs, DP) for 2 weeks each before mixing timed sets.',
    seniorTag: 'Alumni Mentor • SWE',
    badgeColor: '#D9D0FF',
  },
  {
    id: 'hackathons',
    label: 'Hackathons',
    question: 'How do first-timers ship a working demo in 24 hours?',
    answerPreview:
      'Lock the problem statement in hour 1, build one crisp end-to-end user flow first, and leave polish for hour 18.',
    seniorTag: 'Final Year • Hackathon Lead',
    badgeColor: '#FFAD9E',
  },
  {
    id: 'internships',
    label: 'Internships',
    question: 'Do cold emails or campus referrals actually convert for summer roles?',
    answerPreview:
      'Yes—pair a tight 4-line note with a live link to something you shipped rather than a generic resume PDF.',
    seniorTag: '4th Year Mentor • ECE',
    badgeColor: '#A88BFF',
  },
  {
    id: 'exams',
    label: 'Exams & Life',
    question: 'How to balance end-sem prep with club work and attendance?',
    answerPreview:
      'Solve the past 3 years of unit papers early and save group library sprints on Bunkkerrs for tricky subjects.',
    seniorTag: '3rd Year Mentor • IT',
    badgeColor: '#EEE9FF',
  },
];

export interface StepItem {
  number: string;
  title: string;
  description: string;
  accent: string;
}

export const HOW_IT_WORKS_STEPS: StepItem[] = [
  {
    number: '01',
    title: 'SIGN UP WITH ANY EMAIL',
    description:
      'Register with Gmail or your college email, pick your campus & year, and confirm your account in seconds.',
    accent: '#FFE58F',
  },
  {
    number: '02',
    title: 'VERIFY ID & CLAIM @HANDLE',
    description:
      'Upload your college ID card once for moderation review (auto-purged after 30 days) and pick your unique @handle.',
    accent: '#FFAD9E',
  },
  {
    number: '03',
    title: 'PLANS, CREWS & SAFETY',
    description:
      'Create Cafe or Study plans, join Crews of 3–6, ask seniors, earn Aura streaks, and stay safe with Safe Walk & SOS.',
    accent: '#D9D0FF',
  },
];

export type PreviewScreenId =
  | 'splash'
  | 'home'
  | 'plans'
  | 'aura'
  | 'verify'
  | 'seniors'
  | 'matches'
  | 'events'
  | 'chats'
  | 'profile';

export interface ScreenshotItem {
  id: PreviewScreenId;
  title: string;
  tabLabel: string;
  caption: string;
  imageSrc: string;
}

export const APP_SCREENSHOTS: ScreenshotItem[] = [
  {
    id: 'splash',
    title: 'Gen-Z Liquid Glass Splash',
    tabLabel: 'Splash',
    caption:
      'Obsidian-violet aura canvas, smoked Liquid Glass prism frame housing the new crystal "b✦" emblem, orbital chrome rings & floating mood stickers.',
    imageSrc: '/images/app_logo.png',
  },
  {
    id: 'home',
    title: 'Home, Daily Drop & Aura',
    tabLabel: 'Home & Vibes',
    caption:
      'Liquid Glass Bento cards, 24h Campus Stories, Daily Drop prompts, timezone-synced Streaks & Campus Pulse.',
    imageSrc: '/screenshots/screen-home.png',
  },
  {
    id: 'plans',
    title: 'Plans, Crews (3–6) & Check-ins',
    tabLabel: 'Plans & Crews',
    caption:
      'Browse Cafe, Movie & City meetups, form Crews of 3–6 buddies, post Circle Check-ins & chat inside plan groups.',
    imageSrc: '/screenshots/screen-home.png',
  },
  {
    id: 'aura',
    title: 'Campus Aura, Streaks & Kudos',
    tabLabel: 'Aura & Kudos',
    caption:
      'Earn Aura points & Campus Titles from real meetups, keep IST Streaks alive with 1 Monthly Recovery Pass, send 5 Kudos badges & view Weekly Recaps.',
    imageSrc: '/screenshots/screen-profile.png',
  },
  {
    id: 'verify',
    title: 'Verify ID + @Handle',
    tabLabel: 'Verify ID',
    caption:
      'Sign up with any email (Primary-Inbox OTP), verify your college ID once (30-day auto-purge), and claim your @handle.',
    imageSrc: '/screenshots/screen-profile.png',
  },
  {
    id: 'seniors',
    title: 'Ask a Senior',
    tabLabel: 'Ask a Senior',
    caption:
      'Topic-filtered campus Q&A on Placements, DSA, Hackathons & Exams plus 1-on-1 verified senior mentoring.',
    imageSrc: '/screenshots/screen-matches.png',
  },
  {
    id: 'matches',
    title: 'Verified Matches',
    tabLabel: 'Matches',
    caption:
      'Meet same-college peers on the exact same vibe, search by @handle, and toggle Girls-only mode.',
    imageSrc: '/screenshots/screen-matches.png',
  },
  {
    id: 'events',
    title: 'Live Campus Events',
    tabLabel: 'Events',
    caption:
      'Admin-curated & student-submitted hackathons, fests & workshops synced live with 1-tap RSVP and Girls-only controls.',
    imageSrc: '/screenshots/screen-events.png',
  },
  {
    id: 'chats',
    title: 'Chats & Heads-Up Chime',
    tabLabel: 'Chats',
    caption:
      'Realtime 1-on-1 & plan group chats with native Android heads-up pop-up alerts and Bunkkerrs signature pop chime.',
    imageSrc: '/screenshots/screen-chats.png',
  },
  {
    id: 'profile',
    title: 'Safety Hub, Aura & Invite',
    tabLabel: 'Profile & Safety',
    caption:
      'Aura leaderboards, monthly Streak Recovery Pass, Safe Walk ETA tracking, SOS alerts & direct friend Invite links.',
    imageSrc: '/screenshots/screen-profile.png',
  },
];

export interface FaqItem {
  question: string;
  answer: string;
}

export const FAQ_ITEMS: FaqItem[] = [
  {
    question: 'Do I need an official .edu or .ac.in college email to sign up?',
    answer:
      'No! You can register with any normal personal email (like Gmail or Outlook) as well as college email. Simply enter your college name at signup and verify with your student ID card.',
  },
  {
    question: 'How does Student ID verification keep campuses safe?',
    answer:
      'Every student uploads a photo of their college ID card and enrollment number once so moderators can verify real campus membership. Your ID photo stays in private storage and is automatically queued for purge 30 days after review.',
  },
  {
    question: 'What is Ask a Senior?',
    answer:
      'Ask a Senior connects you with verified upperclassmen and alumni from your college. Browse topic Q&A on placements, DSA, hackathons, internships, and exams, or send a 1-on-1 mentorship request to open a private chat.',
  },
  {
    question: 'What safety, Safe Walk & notification features are built in?',
    answer:
      'Matches, plans, and Q&A are college-scoped with Row-Level Security. Female accounts default to Follow Approval ON and Girls-only event/plan toggles, Safe Walk tracks live ETA check-ins with a trusted buddy, SOS alerts notify trusted contacts, and Android heads-up alerts play Bunkkerrs custom pop chime.',
  },
  {
    question: 'Is Bunkkerrs free and where can I download Android?',
    answer:
      'Yes, Bunkkerrs is free for students. Tap "Download APK" anywhere on this website to download Bunkkerrs.apk (69 MB) directly onto your Android phone and install in seconds. iOS is coming soon.',
  },
];
