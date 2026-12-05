import { motion } from 'framer-motion';
import { HOW_IT_WORKS_STEPS } from '../data/bunkkerrsData';

export function HowItWorksSection() {
  return (
    <section className="relative overflow-hidden bg-[#F8F6FF] py-14 sm:py-24">
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="flex flex-col justify-between gap-4 md:flex-row md:items-end">
          <div>
            <span className="inline-block text-[11px] font-bold uppercase tracking-[0.22em] text-[#6842F5]">
              How It Works
            </span>
            <h2 className="mt-3 font-[Poppins] text-[1.85rem] font-extrabold leading-[1.06] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              Three steps to better campus days.
            </h2>
          </div>
          <p className="max-w-sm text-sm text-[#6B6687] sm:text-base">
            Designed so you can go from opening the app to meeting buddies in
            under a minute.
          </p>
        </div>

        {/* Flowing Editorial Timeline with Oversized Numbers & Dashed Curve */}
        <div className="relative mt-14">
          <svg
            aria-hidden="true"
            viewBox="0 0 1000 90"
            fill="none"
            className="pointer-events-none absolute left-10 right-10 top-6 hidden h-20 w-[calc(100%-5rem)] md:block"
            preserveAspectRatio="none"
          >
            <path
              d="M 20 55 Q 260 5, 500 50 T 980 42"
              stroke="#D9D0FF"
              strokeWidth="3"
              strokeDasharray="8 8"
            />
          </svg>

          <div className="grid grid-cols-1 gap-10 md:grid-cols-3 md:gap-8">
            {HOW_IT_WORKS_STEPS.map((step, index) => (
              <motion.div
                key={step.number}
                initial={{ opacity: 0, y: 16 }}
                whileInView={{ opacity: 1, y: 0 }}
                viewport={{ once: true, amount: 0.25 }}
                transition={{ duration: 0.4, delay: index * 0.08 }}
                className={`relative border-l-2 border-[#D9D0FF] pl-6 md:border-l-0 md:pl-0 ${
                  index === 1 ? 'md:mt-8' : ''
                }`}
              >
                <div className="relative inline-flex items-baseline gap-3">
                  <span
                    style={{ backgroundColor: step.accent }}
                    className="inline-flex h-14 w-14 items-center justify-center rounded-[20px] font-[Poppins] text-2xl font-extrabold text-[#24143F] shadow-sm"
                  >
                    {step.number}
                  </span>
                </div>

                <h3 className="mt-6 font-[Poppins] text-xl font-extrabold tracking-tight text-[#24143F] sm:text-2xl">
                  {step.title}
                </h3>
                <p className="mt-2.5 max-w-xs text-sm leading-relaxed text-[#6B6687] sm:text-base">
                  {step.description}
                </p>
              </motion.div>
            ))}
          </div>
        </div>
      </div>
    </section>
  );
}
