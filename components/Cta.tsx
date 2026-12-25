import { whatsappUrl } from "@/lib/site";

export function Arrow({ className = "w-5" }: { className?: string }) {
  return (
    <svg viewBox="0 0 24 14" className={`${className} shrink-0`} fill="none" stroke="currentColor" strokeWidth="2" aria-hidden>
      <path d="M0 7h22M16 1l6 6-6 6" />
    </svg>
  );
}

type Props = {
  children: React.ReactNode;
  small?: boolean;
  invert?: boolean;
  className?: string;
};

/** Todo botão principal leva para a mesma conversa no WhatsApp. */
export function Cta({ children, small, invert, className = "" }: Props) {
  return (
    <a
      href={whatsappUrl}
      target="_blank"
      rel="noopener noreferrer"
      data-magnetic
      className={`cta ${small ? "cta--sm" : ""} ${invert ? "cta--invert" : ""} ${className}`}
    >
      {children}
      {!small && <Arrow />}
      <span className="sr-only"> (abre o WhatsApp)</span>
    </a>
  );
}
