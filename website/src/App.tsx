import { MotionConfig } from 'framer-motion';
import { lazy, Suspense, useState } from 'react';
import { ComingSoonModal } from './components/ComingSoonModal';
import { Footer } from './components/Footer';
import { Navbar } from './components/Navbar';
import { VibeTickerBand } from './components/VibeTickerBand';
import { AboutSection } from './sections/AboutSection';
import { AppPreviewSection } from './sections/AppPreviewSection';
import { DownloadCtaSection } from './sections/DownloadCtaSection';
import { FaqSection } from './sections/FaqSection';
import { FeaturesSection } from './sections/FeaturesSection';
import { HeroSection } from './sections/HeroSection';
import { HowItWorksSection } from './sections/HowItWorksSection';

const AdminPage = lazy(() =>
  import('./pages/AdminPage').then((m) => ({ default: m.AdminPage })),
);
const InvitePage = lazy(() =>
  import('./pages/InvitePage').then((m) => ({ default: m.InvitePage })),
);

export function App() {
  const [comingSoonOpen, setComingSoonOpen] = useState(false);
  const openComingSoon = () => setComingSoonOpen(true);

  const normalizedPath =
    typeof window !== 'undefined'
      ? window.location.pathname.replace(/\/+$/, '').toLowerCase()
      : '';

  if (normalizedPath === '/admin') {
    return (
      <MotionConfig reducedMotion="user">
        <Suspense
          fallback={
            <div className="flex min-h-screen items-center justify-center bg-[#F8F6FF] text-sm font-medium text-[#24143F]/70">
              Loading admin console...
            </div>
          }
        >
          <AdminPage />
        </Suspense>
      </MotionConfig>
    );
  }

  if (normalizedPath === '/invite') {
    return (
      <MotionConfig reducedMotion="user">
        <Suspense
          fallback={
            <div className="flex min-h-screen items-center justify-center bg-[#F8F6FF] text-sm font-medium text-[#24143F]/70">
              Loading invite...
            </div>
          }
        >
          <InvitePage onComingSoonClick={openComingSoon} />
        </Suspense>
        <ComingSoonModal
          open={comingSoonOpen}
          onClose={() => setComingSoonOpen(false)}
        />
      </MotionConfig>
    );
  }

  return (
    <MotionConfig reducedMotion="user">
      <div className="min-h-screen bg-[#F8F6FF] text-[#24143F]">
        <Navbar onComingSoonClick={openComingSoon} />
        <main>
          <HeroSection onComingSoonClick={openComingSoon} />
          <VibeTickerBand />
          <AboutSection />
          <FeaturesSection />
          <AppPreviewSection />
          <HowItWorksSection />
          <DownloadCtaSection onComingSoonClick={openComingSoon} />
          <FaqSection />
        </main>
        <Footer />
        <ComingSoonModal
          open={comingSoonOpen}
          onClose={() => setComingSoonOpen(false)}
        />
      </div>
    </MotionConfig>
  );
}

export default App;
