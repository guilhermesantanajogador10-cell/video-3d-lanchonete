import { nav } from "@/lib/content";
import { Cta } from "./Cta";
import { Mark } from "./Logo";

export function Header() {
  return (
    <header
      data-header
      className="gutter fixed inset-x-0 top-0 z-50 flex h-16 items-center justify-between transition-[background-color,transform] duration-500 md:h-20 data-[solid=true]:bg-ink data-[hidden=true]:-translate-y-full focus-within:!translate-y-0"
    >
      <a href="#inicio" className="flex min-h-11 items-center gap-3" aria-label="Guila Web, voltar ao início">
        <Mark className="h-7 w-auto md:h-8" />
        <span className="wide text-[1.05rem] font-semibold">Guila Web</span>
      </a>
      <nav aria-label="Principal" className="hidden gap-9 text-[0.95rem] lg:flex">
        {nav.map((item) => (
          <a key={item.href} href={item.href} className="navlink">
            {item.label}
          </a>
        ))}
      </nav>
      <Cta small>
        <span className="sm:hidden">WhatsApp</span>
        <span className="hidden sm:inline">Falar no WhatsApp</span>
      </Cta>
    </header>
  );
}
