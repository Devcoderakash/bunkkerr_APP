interface PhoneMockupProps {
  src: string;
  alt: string;
  className?: string;
  priority?: boolean;
}

export function PhoneMockup({
  src,
  alt,
  className = '',
  priority = false,
}: PhoneMockupProps) {
  return (
    <div
      className={`relative mx-auto w-full max-w-[285px] rounded-[28px] border-[5px] border-[#14112B] bg-[#14112B] p-1 sm:rounded-[40px] sm:border-[7px] sm:p-1.5 ${className}`}
    >
      <div
        aria-hidden="true"
        className="pointer-events-none absolute left-1/2 top-2 z-20 h-3 w-14 -translate-x-1/2 rounded-full bg-[#14112B] sm:top-3 sm:h-4 sm:w-20"
      />
      <div className="relative aspect-[9/19.2] w-full overflow-hidden rounded-[22px] bg-[#F8F6FF] sm:rounded-[32px]">
        <img
          src={src}
          alt={alt}
          loading="eager"
          fetchPriority={priority ? 'high' : 'auto'}
          decoding="async"
          className="h-full w-full object-cover object-top"
        />
      </div>
    </div>
  );
}
