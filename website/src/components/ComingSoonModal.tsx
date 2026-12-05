import { Download, Sparkles, X } from 'lucide-react';
import { useEffect } from 'react';
import { LAUNCH_STATUS } from '../data/bunkkerrsData';

interface ComingSoonModalProps {
  open: boolean;
  onClose: () => void;
}

export function ComingSoonModal({ open, onClose }: ComingSoonModalProps) {
  useEffect(() => {
    if (!open) return;
    const handleKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', handleKey);
    return () => window.removeEventListener('keydown', handleKey);
  }, [open, onClose]);

  if (!open) return null;

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="coming-soon-title"
      className="fixed inset-0 z-50 flex items-center justify-center bg-[#14112B]/45 p-4"
      onClick={onClose}
    >
      <div
        className="app-nav-shadow relative max-h-[90dvh] w-full max-w-md overflow-y-auto rounded-[28px] bg-white p-6 sm:p-8"
        onClick={(e) => e.stopPropagation()}
      >
        <button
          type="button"
          aria-label="Close notification"
          onClick={onClose}
          className="absolute right-5 top-5 inline-flex h-9 w-9 items-center justify-center rounded-full bg-[#F5F3FC] text-[#6B6687] transition-colors hover:bg-[#F1EDFF] hover:text-[#6842F5]"
        >
          <X className="h-4 w-4" />
        </button>

        <div className="mx-auto flex h-16 w-16 items-center justify-center rounded-[20px] border border-white/80 bg-[#0D0820] p-1.5 shadow-lg shadow-[#6842F5]/25">
          <img
            src="/images/app_logo.png?v=2"
            alt="Bunkkerrs app logo"
            className="h-full w-full rounded-[14px] object-cover"
          />
        </div>

        <div className="mt-4 text-center">
          <span className="inline-flex items-center gap-1.5 rounded-full bg-[#EEE9FF] px-3 py-1 text-xs font-semibold text-[#6842F5]">
            <Sparkles className="h-3.5 w-3.5" aria-hidden="true" />
            Official Android APK • Live Now
          </span>

          <h3
            id="coming-soon-title"
            className="mt-3 font-[Poppins] text-xl font-bold text-[#14112B] sm:text-2xl"
          >
            {LAUNCH_STATUS.modalTitle}
          </h3>

          <p className="mt-2 text-sm leading-relaxed text-[#6B6687] sm:text-base">
            {LAUNCH_STATUS.modalBody}
          </p>
        </div>

        <div className="mt-6 flex flex-col gap-2.5">
          <a
            href={LAUNCH_STATUS.apkDownloadUrl}
            download={LAUNCH_STATUS.apkFileName}
            onClick={onClose}
            className="app-glow-button inline-flex min-h-[48px] w-full items-center justify-center gap-2 rounded-[24px] px-6 py-3 text-sm font-semibold text-white transition-opacity hover:opacity-95"
          >
            <Download className="h-4 w-4" aria-hidden="true" />
            Download Bunkkerrs.apk ({LAUNCH_STATUS.apkSizeShort})
          </a>
        </div>
      </div>
    </div>
  );
}
