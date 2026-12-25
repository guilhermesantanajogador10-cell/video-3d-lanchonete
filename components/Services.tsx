import { services } from "@/lib/content";
import { whatsappUrl } from "@/lib/site";
import { Arrow } from "./Cta";

export function Services() {
  return (
    <section id="solucoes" aria-labelledby="solucoes-t" className="pt-28 pb-24 lg:pt-44 lg:pb-40">
      <div className="gutter mb-14 lg:mb-24 lg:pl-[25vw]">
        <h2
          id="solucoes-t"
          data-rise
          className="max-w-[18ch] font-serif text-[clamp(2.5rem,10vw,3.8rem)] leading-[1] font-light tracking-[-0.025em] italic lg:text-[5.6vw]"
        >
          Cada empresa perde venda em um ponto. Construímos para o seu.
        </h2>
      </div>
      <ul className="border-b border-line">
        {services.map((s) => (
          <li key={s.name}>
            <a
              href={whatsappUrl}
              target="_blank"
              rel="noopener noreferrer"
              className="service gutter grid grid-cols-[1fr_auto] items-center gap-x-6 gap-y-2 py-6 lg:grid-cols-[1.55fr_1fr_auto] lg:gap-x-12 lg:py-7"
            >
              <h3 className="wide text-[clamp(1.45rem,6vw,2.1rem)] leading-[1.06] font-semibold lg:text-[2.7vw]">
                {s.name}
              </h3>
              <p className="col-start-1 max-w-[34ch] text-ash lg:col-start-2">{s.text}</p>
              <Arrow className="col-start-2 row-span-2 row-start-1 w-7 text-ash lg:col-start-3 lg:row-span-1 lg:w-9" />
              <span className="sr-only">Falar sobre isso no WhatsApp</span>
            </a>
          </li>
        ))}
      </ul>
    </section>
  );
}
