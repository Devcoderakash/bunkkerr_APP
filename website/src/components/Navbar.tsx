import { Download, Menu, X } from 'lucide-react';
import { useEffect, useState } from 'react';
import { LAUNCH_STATUS, NAV_LINKS } from '../data/bunkkerrsData';

interface NavbarProps {
  onComingSoonClick?: () => void;
}

export function Navbar(_props: NavbarProps) {
  const [mobileOpen, setMobileOpen] = useState(false);
  const [activeId, setActiveId] = useState('home');
  const [logoFailed, setLogoFailed] = useState(false);

  useEffect(() => {
    const sections = NAV_LINKS.map((item) => document.getElementById(item.id)).filter(
      (el): el is HTMLElement => el !== null,
    );
    if (sections.length === 0) return;

    const observer = new IntersectionObserver(
      (entries) => {
        for (const entry of entries) {
          if (entry.isIntersecting) {
            setActiveId(entry.target.id);
          }
        }
      },
      { rootMargin: '-32% 0px -52% 0px', threshold: 0.05 },
    );

    for (const section of sections) {
      observer.observe(section);
    }
    return () => observer.disconnect();
  }, []);

  useEffect(() => {
    if (!mobileOpen) return;
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setMobileOpen(false);
    };
    window.addEventListener('keydown', onKeyDown);
    return () => window.removeEventListener('keydown', onKeyDown);
  }, [mobileOpen]);

  return (
    <header className="sticky top-0 z-40 pt-2.5 pb-2 sm:pt-3">
      <div className="mx-auto max-w-7xl px-3.5 sm:px-6 lg:px-8">
        <div className="glass-surface app-nav-shadow flex items-center justify-between gap-2.5 rounded-full px-3.5 py-2 sm:gap-3 sm:px-5">
          <a
            href="#home"
            className="flex shrink-0 items-center gap-2.5 rounded-full focus:outline-none focus-visible:ring-2 focus-visible:ring-[#6842F5]"
          >
            {logoFailed ? (
              <span className="flex h-9 w-9 items-center justify-center rounded-[11px] bg-gradient-to-br from-[#28165A] via-[#6842F5] to-[#EC4899] font-[Space_Grotesk,Poppins] text-base font-extrabold text-white ring-1 ring-white/80 shadow-md shadow-[#6842F5]/25">
                b✦
              </span>
            ) : (
              <img
                src="/images/app_logo.png?v=2"
                alt="Bunkkerrs logo"
                onError={() => setLogoFailed(true)}
                className="h-9 w-9 rounded-[11px] object-cover ring-1 ring-white/80 shadow-md shadow-[#6842F5]/25"
              />
            )}
            <span className="font-[Space_Grotesk,Poppins] text-lg font-extrabold tracking-tight text-[#24143F] sm:text-xl">
              bunkkerrs
            </span>
          </a>

          <nav
            aria-label="Primary navigation"
            className="hidden items-center gap-1 lg:flex"
          >
            {NAV_LINKS.map((item) => {
              const isActive = activeId === item.id;
              return (
                <a
                  key={item.href}
                  href={item.href}
                  className={`whitespace-nowrap rounded-full px-4 py-2 text-sm font-semibold transition-colors duration-200 ${
                    isActive
                      ? 'bg-[#EEE9FF] text-[#6842F5]'
                      : 'text-[#6B6687] hover:bg-[#F8F6FF] hover:text-[#24143F]'
                  }`}
                >
                  {item.label}
                </a>
              );
            })}
          </nav>

          <div className="flex items-center gap-2">
            <div className="hidden md:block">
              <a
                href={LAUNCH_STATUS.apkDownloadUrl}
                download={LAUNCH_STATUS.apkFileName}
                className="app-glow-button inline-flex min-h-10 items-center gap-2 whitespace-nowrap rounded-full px-5 py-2.5 text-sm font-semibold text-white transition-transform duration-200 hover:-translate-y-0.5 focus:outline-none focus-visible:ring-2 focus-visible:ring-[#6842F5]"
              >
                <Download className="h-4 w-4 shrink-0" aria-hidden="true" />
                <span>{LAUNCH_STATUS.navCtaLabel}</span>
              </a>
            </div>

            <button
              type="button"
              aria-label={mobileOpen ? 'Close navigation menu' : 'Open navigation menu'}
              aria-expanded={mobileOpen}
              onClick={() => setMobileOpen((prev) => !prev)}
              className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-full bg-[#EEE9FF] text-[#24143F] transition-colors hover:bg-[#D9D0FF] lg:hidden"
            >
              {mobileOpen ? <X className="h-5 w-5" /> : <Menu className="h-5 w-5" />}
            </button>
          </div>
        </div>

        {mobileOpen && (
          <div className="liquid-prism-card mt-2 rounded-[28px] p-4 lg:hidden">
            <nav aria-label="Mobile navigation" className="flex flex-col gap-1">
              {NAV_LINKS.map((item) => {
                const isActive = activeId === item.id;
                return (
                  <a
                    key={item.href}
                    href={item.href}
                    onClick={() => setMobileOpen(false)}
                    className={`min-h-11 flex items-center rounded-2xl px-4 py-2.5 text-sm font-semibold transition-colors ${
                      isActive
                        ? 'bg-[#EEE9FF] text-[#6842F5]'
                        : 'text-[#24143F] hover:bg-[#F8F6FF] hover:text-[#6842F5]'
                    }`}
                  >
                    {item.label}
                  </a>
                );
              })}
              <a
                href={LAUNCH_STATUS.apkDownloadUrl}
                download={LAUNCH_STATUS.apkFileName}
                onClick={() => setMobileOpen(false)}
                className="app-glow-button mt-2 inline-flex min-h-12 w-full items-center justify-center gap-2 rounded-full px-5 py-3 text-sm font-semibold text-white md:hidden"
              >
                <Download className="h-4 w-4 shrink-0" aria-hidden="true" />
                <span>{LAUNCH_STATUS.navCtaLabel}</span>
              </a>
            </nav>
          </div>
        )}
      </div>
    </header>
  );
}
