import { faq } from "@/lib/content";

export function Faq() {
  return (
    <section id="duvidas" aria-labelledby="duvidas-t" className="gutter py-28 lg:py-44">
      <div className="grid gap-12 lg:grid-cols-12">
        <h2
          id="duvidas-t"
          data-rise
          className="font-serif text-[clamp(2.7rem,11vw,4rem)] leading-[0.98] font-light tracking-[-0.025em] italic lg:col-span-4 lg:text-[4.8vw]"
        >
          Antes de você perguntar
        </h2>
        <div className="faq lg:col-span-8">
          {faq.map((f) => (
            <details key={f.q} name="duvidas" className="border-t border-line last:border-b">
              <summary className="flex items-center justify-between gap-6 py-6 lg:py-7">
                <h3 className="text-[1.25rem] leading-snug font-medium lg:text-[1.65rem]">{f.q}</h3>
                <svg viewBox="0 0 20 20" className="w-5 shrink-0" stroke="currentColor" strokeWidth="2" aria-hidden>
                  <path d="M0 10h20" />
                  <path className="bar bar-v origin-center" d="M10 0v20" />
                </svg>
              </summary>
              <p className="max-w-[58ch] pb-8 text-[1.08rem] text-[#c9c9d0]">{f.a}</p>
            </details>
          ))}
        </div>
      </div>
    </section>
  );
}
