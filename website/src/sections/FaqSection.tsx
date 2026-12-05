import { Minus, Plus } from 'lucide-react';
import { useState } from 'react';
import { FAQ_ITEMS } from '../data/bunkkerrsData';

export function FaqSection() {
  const [openIndex, setOpenIndex] = useState<number | null>(0);

  return (
    <section id="faq" className="bg-[#F8F6FF] py-14 sm:py-24">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="grid gap-10 lg:grid-cols-12 lg:gap-12">
          <div className="lg:col-span-5">
            <span className="inline-block text-[11px] font-bold uppercase tracking-[0.22em] text-[#6842F5]">
              FAQ
            </span>
            <h2 className="mt-3 font-[Poppins] text-[1.85rem] font-extrabold leading-[1.06] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              Got questions?
              <br />
              <span className="text-[#6842F5]">Quick answers.</span>
            </h2>
            <p className="mt-4 max-w-sm text-sm leading-relaxed text-[#6B6687] sm:text-base">
              Everything you need to know about Bunkkerrs, student safety,
              direct Android APK install, and upcoming iOS support.
            </p>
          </div>

          {/* Open typographic hairline accordion (no boxed card repetition) */}
          <div className="divide-y divide-[#D9D0FF] border-y border-[#D9D0FF] lg:col-span-7">
            {FAQ_ITEMS.map((item, index) => {
              const isOpen = openIndex === index;
              return (
                <div key={item.question}>
                  <button
                    type="button"
                    aria-expanded={isOpen}
                    onClick={() => setOpenIndex(isOpen ? null : index)}
                    className="flex w-full items-center justify-between gap-4 py-5 text-left transition-colors hover:text-[#6842F5]"
                  >
                    <span className="font-[Poppins] text-base font-bold text-[#24143F] sm:text-lg">
                      {item.question}
                    </span>
                    <span
                      className={`inline-flex h-9 w-9 shrink-0 items-center justify-center rounded-full transition-colors ${
                        isOpen
                          ? 'bg-[#6842F5] text-white'
                          : 'bg-[#EEE9FF] text-[#6842F5]'
                      }`}
                    >
                      {isOpen ? (
                        <Minus className="h-4 w-4" aria-hidden="true" />
                      ) : (
                        <Plus className="h-4 w-4" aria-hidden="true" />
                      )}
                    </span>
                  </button>
                  {isOpen && (
                    <div className="pb-5 pr-2 text-sm leading-relaxed text-[#6B6687] sm:pr-8 sm:text-base">
                      {item.answer}
                    </div>
                  )}
                </div>
              );
            })}
          </div>
        </div>
      </div>
    </section>
  );
}
