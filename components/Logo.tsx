/** Monograma da Guila Web, vetorizado a partir da foto de perfil do WhatsApp. */
export const G_TOP =
  "M412 155H965L835 304H412C329 304 262 371 262 450C262 525 329 585 404 585H612C575 670 510 723 420 723H345C205 723 97 605 97 460C97 290 235 155 412 155Z";
export const G_BOTTOM =
  "M489 397H831V643C831 790 710 907 560 907H127L270 762H485C575 762 648 705 648 625V526H489Z";
export const G_VIEWBOX = "90 148 882 766";

export function Mark({ className, title }: { className?: string; title?: string }) {
  return (
    <svg
      viewBox={G_VIEWBOX}
      className={className}
      fill="currentColor"
      role={title ? "img" : undefined}
      aria-label={title}
      aria-hidden={title ? undefined : true}
    >
      <path data-g="top" d={G_TOP} />
      <path data-g="bottom" d={G_BOTTOM} />
    </svg>
  );
}
