import { ArrowLeft, Download, ShieldCheck, Sparkles, Users } from 'lucide-react';
import { Footer } from '../components/Footer';
import { Navbar } from '../components/Navbar';
import { LAUNCH_STATUS } from '../data/bunkkerrsData';

interface InvitePageProps {
  onComingSoonClick: () => void;
}

export function InvitePage({ onComingSoonClick }: InvitePageProps) {
  const params =
    typeof window !== 'undefined' ? new URLSearchParams(window.location.search) : null;
  const rawRef = params?.get('ref')?.trim() ?? '';
  const refHandle = rawRef.replace(/^@+/, '').slice(0, 24);
  const college = params?.get('college')?.trim().slice(0, 80) ?? '';

  return (
    <div className="min-h-screen bg-[#F8F6FF] text-[#24143F]">
      <Navbar onComingSoonClick={onComingSoonClick} />
      <main className="mx-auto max-w-4xl px-4 pt-28 pb-20 sm:px-6">
        <div className="mb-6">
          <a
            href="/"
            className="inline-flex items-center gap-1.5 rounded-full border border-[#D9D0FF] bg-white/80 px-3.5 py-1.5 text-xs font-semibold text-[#24143F] hover:bg-white"
          >
            <ArrowLeft className="h-3.5 w-3.5" />
            Back to Bunkkerrs Home
          </a>
        </div>

        <section className="liquid-prism-card relative overflow-hidden rounded-[2rem] border border-[#D9D0FF] p-7 shadow-xl sm:p-10">
          <div className="flex flex-wrap items-center gap-3">
            <img
              src="/images/app_logo.png?v=2"
              alt="Bunkkerrs logo"
              className="h-11 w-11 rounded-[14px] object-cover ring-1 ring-white/80 shadow-md shadow-[#6842F5]/20"
            />
            <div className="inline-flex items-center gap-2 rounded-full bg-[#EEE9FF] px-3.5 py-1 text-xs font-bold text-[#6842F5]">
              <Sparkles className="h-3.5 w-3.5" />
              Your campus. Your people. Your plans.
            </div>
          </div>

          <h1 className="mt-4 font-['Poppins'] text-3xl font-extrabold tracking-tight text-[#24143F] sm:text-4xl">
            {refHandle
              ? `@${refHandle} invited you to Bunkkerrs`
              : 'You’re invited to Bunkkerrs'}
          </h1>

          <p className="mt-3 max-w-2xl text-base text-[#24143F]/75">
            {college
              ? `Join verified students from ${college} to set daily campus vibes, discover real meetup plans, form crews, and connect safely.`
              : 'Connect with verified students on your campus — share vibes, join cafe & study meetups, find hackathon teammates, and build real friendships.'}
          </p>

          <div className="mt-7 flex flex-wrap gap-3">
            <a
              href={LAUNCH_STATUS.apkDownloadUrl}
              download={LAUNCH_STATUS.apkFileName}
              className="inline-flex min-h-[48px] items-center gap-2 rounded-2xl bg-[#24143F] px-6 py-3 text-sm font-bold text-white shadow-lg transition hover:bg-[#38215f]"
            >
              <Download className="h-4 w-4" />
              Download Bunkkerrs APK ({LAUNCH_STATUS.apkSizeShort})
            </a>
            <a
              href="/"
              className="inline-flex min-h-[48px] items-center gap-2 rounded-2xl border border-[#D9D0FF] bg-white px-6 py-3 text-sm font-bold text-[#24143F] transition hover:bg-[#EEE9FF]"
            >
              Explore Features
            </a>
          </div>

          <div className="mt-8 grid gap-4 sm:grid-cols-2">
            <div className="rounded-2xl border border-[#D9D0FF]/80 bg-white/75 p-4">
              <div className="flex items-center gap-2 font-bold text-[#24143F]">
                <ShieldCheck className="h-4 w-4 text-[#6842F5]" />
                Verified Students Only
              </div>
              <p className="mt-1 text-xs text-[#24143F]/70">
                Student ID verification, approval-based follow requests, and Safe Walk built for real campuses.
              </p>
            </div>
            <div className="rounded-2xl border border-[#D9D0FF]/80 bg-white/75 p-4">
              <div className="flex items-center gap-2 font-bold text-[#24143F]">
                <Users className="h-4 w-4 text-[#6842F5]" />
                Real Plans & Crews
              </div>
              <p className="mt-1 text-xs text-[#24143F]/70">
                Coffee catchups, study sprints, hackathon teams, events, and Sunday recaps with friends.
              </p>
            </div>
          </div>
        </section>
      </main>
      <Footer />
    </div>
  );
}
