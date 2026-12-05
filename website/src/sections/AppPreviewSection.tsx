import { ChevronLeft, ChevronRight } from 'lucide-react';
import { useRef, useState } from 'react';
import { LivePhonePreview } from '../components/LivePhonePreview';
import { APP_SCREENSHOTS } from '../data/bunkkerrsData';

export function AppPreviewSection() {
  const [activeIndex, setActiveIndex] = useState(0);
  const trackRef = useRef<HTMLDivElement>(null);
  const scrollLockUntilRef = useRef(0);

  const selectScreen = (index: number) => {
    const clamped = Math.max(0, Math.min(index, APP_SCREENSHOTS.length - 1));
    setActiveIndex(clamped);
    const track = trackRef.current;
    if (!track) return;
    scrollLockUntilRef.current = Date.now() + 500;
    const card = track.children.item(clamped) as HTMLElement | null;
    card?.scrollIntoView({
      behavior: 'smooth',
      inline: 'center',
      block: 'nearest',
    });
  };

  const handleTrackScroll = () => {
    if (Date.now() < scrollLockUntilRef.current) return;
    const track = trackRef.current;
    if (!track) return;
    const center = track.scrollLeft + track.clientWidth / 2;
    let closestIdx = activeIndex;
    let minDistance = Number.POSITIVE_INFINITY;
    for (let i = 0; i < track.children.length; i += 1) {
      const child = track.children.item(i) as HTMLElement | null;
      if (!child) continue;
      const childCenter = child.offsetLeft + child.offsetWidth / 2;
      const distance = Math.abs(childCenter - center);
      if (distance < minDistance) {
        minDistance = distance;
        closestIdx = i;
      }
    }
    if (closestIdx !== activeIndex) {
      setActiveIndex(closestIdx);
    }
  };

  const activeScreen = APP_SCREENSHOTS[activeIndex];

  return (
    <section
      id="app-preview"
      className="obsidian-stage relative overflow-hidden py-14 text-white sm:py-24"
    >
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="flex flex-col items-start justify-between gap-5 md:flex-row md:items-end">
          <div className="max-w-2xl">
            <span className="inline-block rounded-full bg-[#FFE58F] px-3.5 py-1 text-[11px] font-extrabold uppercase tracking-[0.18em] text-[#24143F]">
              Product Showcase
            </span>
            <h2 className="mt-4 font-[Poppins] text-[1.85rem] font-extrabold leading-[1.06] tracking-[-0.03em] text-white sm:text-5xl">
              See the actual app.
              <br />
              <span className="text-[#A88BFF]">Screen by screen.</span>
            </h2>
          </div>

          <div className="flex items-center gap-2.5 self-end md:self-auto">
            <span className="mr-1 text-xs font-bold tracking-wider text-[#D9D0FF] sm:hidden">
              {activeIndex + 1} / {APP_SCREENSHOTS.length}
            </span>
            <button
              type="button"
              aria-label="Previous app screen"
              onClick={() => selectScreen(activeIndex - 1)}
              disabled={activeIndex === 0}
              className="inline-flex h-10 w-10 items-center justify-center rounded-full bg-white/12 text-white transition-colors hover:bg-white/25 disabled:cursor-not-allowed disabled:opacity-35 sm:h-12 sm:w-12"
            >
              <ChevronLeft className="h-5 w-5" />
            </button>
            <button
              type="button"
              aria-label="Next app screen"
              onClick={() => selectScreen(activeIndex + 1)}
              disabled={activeIndex === APP_SCREENSHOTS.length - 1}
              className="inline-flex h-10 w-10 items-center justify-center rounded-full bg-white/12 text-white transition-colors hover:bg-white/25 disabled:cursor-not-allowed disabled:opacity-35 sm:h-12 sm:w-12"
            >
              <ChevronRight className="h-5 w-5" />
            </button>
          </div>
        </div>

        {/* Interactive Screen Switcher + Live Caption */}
        <div className="mt-6 flex flex-col gap-3.5 sm:mt-8 lg:flex-row lg:items-center lg:justify-between">
          <div
            role="tablist"
            aria-label="Bunkkerrs app screens"
            className="no-scrollbar inline-flex max-w-full gap-1 overflow-x-auto rounded-full bg-white/10 p-1.5 sm:gap-1.5"
          >
            {APP_SCREENSHOTS.map((screen, index) => {
              const isActive = index === activeIndex;
              return (
                <button
                  key={screen.id}
                  role="tab"
                  type="button"
                  aria-selected={isActive}
                  onClick={() => selectScreen(index)}
                  className={`shrink-0 rounded-full px-3.5 py-2 text-xs font-bold transition-all duration-200 sm:px-4 sm:text-sm ${
                    isActive
                      ? 'bg-[#FFE58F] text-[#24143F]'
                      : 'text-[#D9D0FF] hover:bg-white/10 hover:text-white'
                  }`}
                >
                  {screen.title}
                </button>
              );
            })}
          </div>

          <p className="text-sm font-medium text-[#D9D0FF] lg:max-w-md lg:text-right">
            {activeScreen.caption}
          </p>
        </div>

        {/* Unboxed Horizontal Smartphone Gallery */}
        <div
          ref={trackRef}
          onScroll={handleTrackScroll}
          className="no-scrollbar mt-8 flex snap-x snap-mandatory items-start gap-5 overflow-x-auto px-[12vw] pb-6 pt-4 sm:mt-10 sm:gap-10 sm:px-0"
        >
          {APP_SCREENSHOTS.map((screen, index) => {
            const isActive = index === activeIndex;
            return (
              <div
                key={screen.id}
                onClick={() => selectScreen(index)}
                className={`w-[215px] shrink-0 snap-center cursor-pointer transition-all duration-300 sm:w-[275px] ${
                  isActive
                    ? 'scale-[1.03] opacity-100'
                    : 'scale-95 opacity-65 hover:opacity-90'
                }`}
              >
                <LivePhonePreview
                  screen={screen.id}
                  className={`phone-elevation ${
                    isActive ? 'ring-4 ring-[#FFE58F]/70' : ''
                  }`}
                />
                <div className="mt-5 text-center">
                  <h3 className="font-[Poppins] text-base font-bold text-white">
                    {screen.title}
                  </h3>
                  <p className="mt-1 text-xs leading-relaxed text-[#D9D0FF]">
                    {screen.caption}
                  </p>
                </div>
              </div>
            );
          })}
        </div>

        <div className="mt-2 flex justify-center gap-2" aria-hidden="true">
          {APP_SCREENSHOTS.map((screen, index) => (
            <button
              key={screen.id}
              type="button"
              tabIndex={-1}
              onClick={() => selectScreen(index)}
              className={`h-2 rounded-full transition-all duration-200 ${
                index === activeIndex
                  ? 'w-7 bg-[#FFE58F]'
                  : 'w-2 bg-white/30 hover:bg-white/55'
              }`}
            />
          ))}
        </div>
      </div>
    </section>
  );
}
