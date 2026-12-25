import { steps } from "@/lib/content";
import { G_BOTTOM, G_TOP, G_VIEWBOX } from "./Logo";

/** Fundo branco. O "G" é desenhado conforme as quatro etapas passam. */
export function Process() {
  return (
    <section
      id="processo"
      aria-labelledby="processo-t"
      className="on-white gutter bg-paper py-24 text-ink lg:py-40"
      data-process
    >
      <div className="grid gap-x-[6vw] lg:grid-cols-12">
        <div className="lg:col-span-5">
          <div className="lg:sticky lg:top-28">
            <h2
              id="processo-t"
              data-rise
              className="wide text-[clamp(2.2rem,8.6vw,3.2rem)] leading-[1] font-bold lg:text-[4.2vw]"
            >
              Da primeira conversa ao site no ar.
            </h2>
            <svg
              viewBox={G_VIEWBOX}
              aria-hidden
              className="mt-10 w-[46%] overflow-visible text-volt lg:mt-16 lg:w-[72%]"
            >
              <g fill="currentColor" data-fill>
                <path d={G_TOP} />
                <path d={G_BOTTOM} />
              </g>
              <g fill="none" stroke="currentColor" strokeWidth="5" data-draw>
                <path pathLength={1} d={G_TOP} />
                <path pathLength={1} d={G_BOTTOM} />
              </g>
            </svg>
          </div>
        </div>
        <ol className="mt-14 lg:col-span-7 lg:mt-0">
          {steps.map((s, i) => (
            <li
              key={s.name}
              className="grid grid-cols-[3.2rem_1fr] gap-x-4 border-t-2 border-ink py-8 lg:min-h-[44svh] lg:grid-cols-[8rem_1fr] lg:py-10"
            >
              <span
                aria-hidden
                className="font-serif text-[3rem] leading-[0.8] font-light text-volt italic lg:text-[6.4rem]"
              >
                {i + 1}
              </span>
              <div>
                <h3 className="wide text-[1.45rem] leading-[1.1] font-semibold lg:text-[2.3vw]">{s.name}</h3>
                <p className="mt-3 max-w-[36ch] text-[1.08rem] text-[#3b3b42] lg:mt-5 lg:text-[1.2rem]">
                  {s.text}
                </p>
              </div>
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}
