import { X } from 'lucide-react';
import { useState } from 'react';
import { LAUNCH_STATUS, NAV_LINKS } from '../data/bunkkerrsData';

type InfoTopic = 'privacy' | 'terms' | 'contact' | null;

const INFO_CONTENT: Record<
  Exclude<InfoTopic, null>,
  { title: string; body: string[] }
> = {
  privacy: {
    title: 'Privacy Policy (Draft — Subject to Legal Review)',
    body: [
      'Bunkkerrs collects only the profile details you provide during signup or profile editing (name, email, college, academic year, gender preference, @handle, bio, emoji avatar, and selected interests). You may sign up with either a personal email or a college email.',
      'During one-time student verification, your enrollment number and ID card photo are stored privately (not publicly readable), used solely by moderators to confirm campus membership, and flagged for purge 30 days after review.',
      'Your blocked-user list, same-college visibility, and Follow Approval privacy settings are enforced server-side with Row-Level Security. Never share private phone numbers, hostel room numbers, or home addresses inside chats or Q&A.',
    ],
  },
  terms: {
    title: 'Terms & Conditions (Draft — Subject to Legal Review)',
    body: [
      'Bunkkerrs is built for verified college community connection. Harassment, fake IDs, impersonation, or spam is prohibited and may result in content hiding or account removal.',
      'Ask a Senior guidance and campus events are provided by community members and organizers; Girls-only event and matching visibility controls apply based on profile gender selection.',
      'Bunkkerrs for Android distributes the verified release APK directly from our official website.',
    ],
  },
  contact: {
    title: 'Contact Us',
    body: [
      'Questions about Bunkkerrs Android install, student verification, or campus safety controls? Download Bunkkerrs directly from this page, or open any student profile, group plan, or chat screen in the app to use the built-in Report & Safety Hub options.',
    ],
  },
};

export function Footer() {
  const [topic, setTopic] = useState<InfoTopic>(null);

  return (
    <>
      <footer className="bg-[#24143F] pb-12 pt-16 text-white">
        <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
          <div className="flex flex-col justify-between gap-10 md:flex-row md:items-start">
            <div className="max-w-sm">
              <div className="flex items-center gap-3">
                <img
                  src="/images/app_logo.png?v=2"
                  alt="Bunkkerrs logo"
                  className="h-10 w-10 rounded-[12px] object-cover"
                />
                <span className="font-[Poppins] text-2xl font-extrabold tracking-tight text-white">
                  bunkkerrs
                </span>
              </div>
              <p className="mt-4 text-sm leading-relaxed text-[#D9D0FF]">
                Skip class. Not the people. ID-verified student plans, Open
                Jams, Ask a Senior Q&amp;A, events, and real-time campus chats.
              </p>
            </div>

            <div className="grid grid-cols-2 gap-10 sm:gap-16">
              <div>
                <h3 className="text-[11px] font-bold uppercase tracking-[0.2em] text-[#FFE58F]">
                  Navigate
                </h3>
                <ul className="mt-4 space-y-2.5">
                  {NAV_LINKS.map((item) => (
                    <li key={item.href}>
                      <a
                        href={item.href}
                        className="text-sm text-[#D9D0FF] transition-colors hover:text-white"
                      >
                        {item.label}
                      </a>
                    </li>
                  ))}
                </ul>
              </div>

              <div>
                <h3 className="text-[11px] font-bold uppercase tracking-[0.2em] text-[#FFAD9E]">
                  Legal &amp; Support
                </h3>
                <ul className="mt-4 space-y-2.5">
                  <li>
                    <button
                      type="button"
                      onClick={() => setTopic('privacy')}
                      className="py-0.5 text-left text-sm text-[#D9D0FF] transition-colors hover:text-white"
                    >
                      Privacy Policy
                    </button>
                  </li>
                  <li>
                    <button
                      type="button"
                      onClick={() => setTopic('terms')}
                      className="py-0.5 text-left text-sm text-[#D9D0FF] transition-colors hover:text-white"
                    >
                      Terms &amp; Conditions
                    </button>
                  </li>
                  <li>
                    <button
                      type="button"
                      onClick={() => setTopic('contact')}
                      className="py-0.5 text-left text-sm text-[#D9D0FF] transition-colors hover:text-white"
                    >
                      Contact Us
                    </button>
                  </li>
                </ul>
              </div>
            </div>
          </div>

          <div className="mt-14 flex flex-col items-start justify-between gap-4 border-t border-white/12 pt-7 text-xs text-[#D9D0FF] sm:flex-row sm:items-center">
            <p>
              © {new Date().getFullYear()} Bunkkerrs • Made for the college
              community
            </p>
            <a
              href={LAUNCH_STATUS.apkDownloadUrl}
              download={LAUNCH_STATUS.apkFileName}
              className="rounded-full bg-[#FFE58F] px-3.5 py-1 text-[11px] font-extrabold tracking-wide text-[#24143F] transition hover:bg-white"
            >
              {LAUNCH_STATUS.ctaLabel}
            </a>
          </div>
        </div>
      </footer>

      {topic && (
        <div
          role="dialog"
          aria-modal="true"
          aria-labelledby="footer-dialog-title"
          className="fixed inset-0 z-50 flex items-center justify-center bg-[#24143F]/55 p-4"
          onClick={() => setTopic(null)}
        >
          <div
            className="app-nav-shadow max-h-[90dvh] w-full max-w-lg overflow-y-auto rounded-[28px] bg-white p-6 text-[#24143F] sm:p-7"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between gap-4">
              <h3
                id="footer-dialog-title"
                className="font-[Poppins] text-xl font-bold text-[#24143F]"
              >
                {INFO_CONTENT[topic].title}
              </h3>
              <button
                type="button"
                aria-label="Close dialog"
                onClick={() => setTopic(null)}
                className="inline-flex h-9 w-9 items-center justify-center rounded-full bg-[#EEE9FF] text-[#6842F5] hover:bg-[#D9D0FF]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
            <div className="mt-4 space-y-3 text-sm leading-relaxed text-[#6B6687]">
              {INFO_CONTENT[topic].body.map((paragraph) => (
                <p key={paragraph}>{paragraph}</p>
              ))}
            </div>
          </div>
        </div>
      )}
    </>
  );
}
