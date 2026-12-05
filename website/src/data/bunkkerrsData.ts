export const LAUNCH_STATUS = {
  appName: 'Bunkkerrs',
  tagline: 'Skip class. Not the people.',
  ctaLabel: 'ANDROID APP — COMING SOON',
  navCtaLabel: 'Android Coming Soon',
  modalTitle: 'Something exciting is on the way!',
  modalBody:
    'Bunkkerrs for Android is finishing closed-beta polish and launching soon. Stay tuned!',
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
    title: 'VIBE, ASK & CONNECT',
    description:
      'Share daily vibes, join Open Jams, ask verified seniors for guidance, and chat safely inside your college.',
    accent: '#D9D0FF',
  },
];

export type PreviewScreenId =
  | 'home'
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
    id: 'home',
    title: 'Home & Vibes',
    tabLabel: 'Home & Vibes',
    caption:
      "Frosted Glass + Gen-Z Vibes (🛹 🎧 🧋 🪩 🕯️), Daily Quest streaks, Campus Pulse, and Open Jams.",
    imageSrc: '/screenshots/screen-home.png',
  },
  {
    id: 'verify',
    title: 'Verify ID + @Handle',
    tabLabel: 'Verify ID',
    caption:
      'Sign up with any email, upload your college ID once (auto-purged after 30 days), and claim your @handle.',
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
    title: 'Campus Events',
    tabLabel: 'Events',
    caption:
      'Explore campus hackathons, fests, and workshops, bookmark favorites, and register in one tap.',
    imageSrc: '/screenshots/screen-events.png',
  },
  {
    id: 'chats',
    title: 'Realtime Chats',
    tabLabel: 'Chats',
    caption:
      'Move from match or mentorship request into live 1-on-1 conversations with block & report controls.',
    imageSrc: '/screenshots/screen-chats.png',
  },
  {
    id: 'profile',
    title: 'Profile & Safety',
    tabLabel: 'Profile',
    caption:
      'Customize your @handle, Gen-Z emoji avatar, Follow Approval privacy, streaks, and safety settings.',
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
    question: 'What safety and privacy controls are built in?',
    answer:
      'Matches, search, daily plans, and Q&A are scoped to your college and enforce server-side Row-Level Security. You can block or report users anytime, Female accounts default to Follow Approval ON, and Girls-only matching and events stay exclusive.',
  },
  {
    question: 'Is Bunkkerrs free and when does Android launch?',
    answer:
      'Yes, Bunkkerrs is built to be free for students. The Android build is currently wrapping up closed-beta checks—tap "Android Coming Soon" anytime for launch readiness. iOS is not available yet.',
  },
];
