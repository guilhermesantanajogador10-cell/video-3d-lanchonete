import { nav } from "@/lib/content";
import { site, whatsappUrl } from "@/lib/site";
import { Cta } from "./Cta";
import { Mark } from "./Logo";

export function Closing() {
  return (
    <section
      aria-labelledby="fim-t"
      className="gutter relative flex min-h-[92svh] flex-col justify-end overflow-clip bg-volt py-16 lg:py-20"
    >
      <div
        aria-hidden
        data-drift="14"
        className="absolute top-[-4%] right-[-34%] w-[125%] text-ink lg:text-paper sm:right-[-14%] sm:w-[80%] lg:top-[-12%] lg:right-[-9vw] lg:w-[58vw]"
      >
        <Mark className="w-full" />
      </div>
      <div className="relative">
        <h2
          id="fim-t"
          data-rise
          className="wide text-[clamp(3rem,13.4vw,6rem)] leading-[0.9] font-bold lg:max-w-[7ch] lg:text-[9.4vw]"
        >
          Sua empresa merece ir além.
        </h2>
        <Cta invert className="mt-10">
          Solicitar meu orçamento
        </Cta>
      </div>
    </section>
  );
}

export function Footer() {
  return (
    <footer className="gutter grid gap-10 py-14 text-[0.98rem] sm:grid-cols-2 lg:grid-cols-[1fr_auto_auto] lg:gap-24">
      <div className="flex items-center gap-4 self-start">
        <Mark className="h-10 w-auto" title="Guila Web" />
        <span className="wide text-xl font-semibold">Guila Web</span>
      </div>
      <nav aria-label="Rodapé" className="grid justify-items-start">
        {nav.map((n) => (
          <a key={n.href} href={n.href} className="navlink">
            {n.label}
          </a>
        ))}
      </nav>
      <div className="grid content-start justify-items-start">
        <a href={whatsappUrl} target="_blank" rel="noopener noreferrer" className="navlink">
          WhatsApp {site.whatsappLabel}
        </a>
        <a href={site.instagram} target="_blank" rel="noopener noreferrer" className="navlink">
          Instagram {site.instagramLabel}
        </a>
      </div>
    </footer>
  );
}
