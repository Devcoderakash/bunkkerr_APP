import { Download } from 'lucide-react';
import { motion } from 'framer-motion';
import { LivePhonePreview } from '../components/LivePhonePreview';
import { LAUNCH_STATUS } from '../data/bunkkerrsData';

interface DownloadCtaSectionProps {
  onComingSoonClick: () => void;
}

export function DownloadCtaSection({
  onComingSoonClick,
}: DownloadCtaSectionProps) {
  return (
    <section
      id="download"
      className="brand-gradient relative overflow-hidden py-14 text-white sm:py-24"
    >
      {/* Faded campus illustration from the Flutter app */}
      <div
        aria-hidden="true"
        className="app-hero-art-mask pointer-events-none absolute inset-y-0 right-0 hidden w-96 opacity-20 lg:block"
      >
        <img
          src="/images/hero_students.jpg"
          alt=""
          className="h-full w-full object-cover"
        />
      </div>

      {/* Organic Warm Yellow & Peach Coral editorial accents */}
      <div
        aria-hidden="true"
        className="pointer-events-none absolute -left-16 -top-16 h-64 w-64 rounded-full bg-[#A88BFF]/35 blur-3xl"
      />

      <div className="relative z-10 mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="grid items-center gap-12 lg:grid-cols-12">
          <motion.div
            initial={{ opacity: 0, y: 18 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true, amount: 0.25 }}
            transition={{ duration: 0.45 }}
            className="lg:col-span-7"
          >
            <div className="inline-flex items-center gap-2.5 rounded-full border border-white/25 bg-[#0D0820]/55 px-4 py-2 text-xs font-bold uppercase tracking-[0.16em] text-[#FFE58F] backdrop-blur-md">
              <img
                src="/images/app_logo.png?v=2"
                alt=""
                className="h-5 w-5 rounded-md object-cover"
              />
              <span>Live on Android • Direct APK</span>
            </div>

            <h2 className="mt-5 font-[Poppins] text-[2rem] font-extrabold leading-[0.98] tracking-[-0.03em] text-white sm:mt-6 sm:text-5xl lg:text-[3.75rem]">
              <span className="block">{LAUNCH_STATUS.bannerHeadlineTop}</span>
              <span className="block text-[#FFE58F]">
                {LAUNCH_STATUS.bannerHeadlineMid}
              </span>
              <span className="block">{LAUNCH_STATUS.bannerHeadlineBottom}</span>
            </h2>

            <p className="mt-5 max-w-xl text-base leading-relaxed text-[#EEE9FF] sm:mt-6 sm:text-lg">
              {LAUNCH_STATUS.bannerSupport}
            </p>

            <div className="mt-7 flex flex-col items-center gap-3.5 sm:mt-8 sm:flex-row sm:items-center sm:gap-4">
              <a
                href={LAUNCH_STATUS.apkDownloadUrl}
                download={LAUNCH_STATUS.apkFileName}
                className="inline-flex min-h-[54px] w-full items-center justify-center gap-3 whitespace-nowrap rounded-full bg-[#FFE58F] px-6 py-3.5 text-sm font-extrabold tracking-wide text-[#24143F] shadow-xl shadow-[#24143F]/25 transition-all duration-200 hover:-translate-y-0.5 hover:bg-white focus:outline-none focus-visible:ring-2 focus-visible:ring-white sm:min-h-[56px] sm:w-auto sm:px-7 sm:text-[15px]"
              >
                <Download className="h-4 w-4 shrink-0" aria-hidden="true" />
                <span>{LAUNCH_STATUS.ctaLabel}</span>
              </a>

              <button
                type="button"
                onClick={onComingSoonClick}
                className="text-xs font-semibold uppercase tracking-[0.16em] text-[#FFE58F] underline underline-offset-4 transition hover:text-white"
              >
                {LAUNCH_STATUS.apkSizeShort} • Install Guide
              </button>
            </div>
          </motion.div>

          <motion.div
            initial={{ opacity: 0, y: 20 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true, amount: 0.25 }}
            transition={{ duration: 0.45, delay: 0.08 }}
            className="flex justify-center lg:col-span-5"
          >
            <LivePhonePreview
              screen="home"
              className="phone-elevation max-w-[215px] rotate-2 sm:max-w-[265px]"
            />
          </motion.div>
        </div>
      </div>
    </section>
  );
}
