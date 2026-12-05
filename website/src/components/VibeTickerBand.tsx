const ITEMS = [
  'LIQUID GLASS UI',
  'CREWS (3–6)',
  'DAILY DROP',
  'AURA & STREAKS',
  'CIRCLE CHECK-IN',
  'ASK A SENIOR',
  'OPEN JAMS',
  'LIVE EVENTS',
  'SAFE WALK & SOS',
  'HEADS-UP CHIME',
  'VERIFIED @HANDLES',
  'INVITE FRIENDS',
];

export function VibeTickerBand() {
  const repeated = [...ITEMS, ...ITEMS];

  return (
    <div
      aria-hidden="true"
      className="relative overflow-hidden bg-[#24143F] py-4 text-white"
    >
      <div className="editorial-marquee items-center gap-6">
        {repeated.map((label, idx) => (
          <div key={`${label}-${idx}`} className="flex shrink-0 items-center gap-6">
            <span className="font-[Poppins] text-sm font-extrabold uppercase tracking-[0.18em] text-white sm:text-base">
              {label}
            </span>
            <span
              className={`h-2.5 w-2.5 rounded-full ${
                idx % 3 === 0
                  ? 'bg-[#FFE58F]'
                  : idx % 3 === 1
                    ? 'bg-[#FFAD9E]'
                    : 'bg-[#A88BFF]'
              }`}
            />
          </div>
        ))}
      </div>
    </div>
  );
}
