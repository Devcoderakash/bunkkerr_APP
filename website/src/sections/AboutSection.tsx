import { motion } from 'framer-motion';

export function AboutSection() {
  return (
    <section
      id="about"
      className="relative overflow-hidden bg-[#EEE9FF]/55 py-14 sm:py-24"
    >
      <div className="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8">
        <div className="grid items-center gap-10 lg:grid-cols-12 lg:gap-14">
          {/* Asymmetrical Layered Visuals */}
          <motion.div
            initial={{ opacity: 0, y: 18 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true, amount: 0.25 }}
            transition={{ duration: 0.45 }}
            className="relative lg:col-span-5"
          >
            <div className="relative mx-auto max-w-[330px] px-2 sm:max-w-md sm:px-0">
              <div
                aria-hidden="true"
                className="absolute -left-1 -top-2.5 h-full w-full rounded-[30px] bg-[#D9D0FF] sm:-left-4 sm:-top-4 sm:rounded-[36px]"
              />
              <div className="relative overflow-hidden rounded-[30px] bg-[#5B3CE8] shadow-xl sm:rounded-[36px]">
                <img
                  src="/images/hero_students.jpg"
                  alt="College students connecting on campus with Bunkkerrs"
                  loading="lazy"
                  className="aspect-[4/4.2] w-full object-cover"
                />
              </div>

              {/* Layered secondary artwork inset */}
              <div className="app-nav-shadow absolute -bottom-4 right-0 w-28 overflow-hidden rounded-[20px] border-4 border-[#F8F6FF] bg-white sm:-bottom-6 sm:-right-6 sm:w-44 sm:rounded-[24px]">
                <img
                  src="/images/login_student.jpg"
                  alt="Bunkkerrs student life illustration"
                  loading="lazy"
                  className="aspect-square w-full object-cover"
                />
              </div>

              {/* Warm sticker tag */}
              <div className="app-soft-shadow absolute -top-2 right-2 rounded-full bg-[#FFE58F] px-3 py-1 text-[11px] font-extrabold uppercase tracking-wider text-[#24143F] rotate-2 sm:-top-3 sm:right-6 sm:px-4 sm:py-1.5 sm:text-xs">
                Skip class. Not the people.
              </div>
            </div>
          </motion.div>

          {/* Editorial Copy Spread */}
          <motion.div
            initial={{ opacity: 0, y: 18 }}
            whileInView={{ opacity: 1, y: 0 }}
            viewport={{ once: true, amount: 0.25 }}
            transition={{ duration: 0.45, delay: 0.08 }}
            className="pt-6 sm:pt-4 lg:col-span-7 lg:pt-0"
          >
            <span className="inline-block text-[11px] font-bold uppercase tracking-[0.22em] text-[#6842F5]">
              Why Bunkkerrs Exists
            </span>

            <h2 className="mt-4 font-[Poppins] text-3xl font-extrabold leading-[1.06] tracking-[-0.03em] text-[#24143F] sm:text-5xl">
              Built for the hours{' '}
              <span className="text-[#6842F5]">between classes.</span>
            </h2>

            <p className="mt-6 max-w-2xl text-base leading-relaxed text-[#6B6687] sm:text-lg">
              College happens in the gaps—between lectures, outside the library,
              or over an unplanned iced coffee at the canteen. Bunkkerrs turns
              those free hours into trusted campus connections through ID-verified
              profiles, daily vibes, Open Jams, Ask a Senior Q&amp;A, and live
              student chats.
            </p>

            <div className="mt-8 grid grid-cols-1 gap-4 border-t border-[#D9D0FF] pt-7 sm:grid-cols-3">
              <div>
                <p className="font-[Poppins] text-sm font-bold text-[#24143F]">
                  Any Email + ID Verified
                </p>
                <p className="mt-1 text-xs leading-relaxed text-[#6B6687]">
                  Sign up with Gmail or college mail, then verify once with your
                  student ID card.
                </p>
              </div>
              <div>
                <p className="font-[Poppins] text-sm font-bold text-[#24143F]">
                  Vibes, Jams &amp; Seniors
                </p>
                <p className="mt-1 text-xs leading-relaxed text-[#6B6687]">
                  Explore live jams, fests, hackathons, and Ask a Senior guidance
                  within your college.
                </p>
              </div>
              <div>
                <p className="font-[Poppins] text-sm font-bold text-[#24143F]">
                  Privacy &amp; Safety First
                </p>
                <p className="mt-1 text-xs leading-relaxed text-[#6B6687]">
                  30-day ID photo purge, Follow Approval for Female students,
                  Girls-only spaces, and Block &amp; Report.
                </p>
              </div>
            </div>
          </motion.div>
        </div>
      </div>
    </section>
  );
}
