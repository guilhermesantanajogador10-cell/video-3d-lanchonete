import Image from "next/image";
import { projects } from "@/lib/projects";
import { Cta } from "./Cta";

export function Portfolio() {
  return (
    <section id="projetos" aria-labelledby="projetos-t" className="reel" data-reel>
      <div className="reel-stage">
        <ul className="rail flex h-[88svh] min-h-[36rem] max-lg:max-h-[50rem] lg:h-svh" tabIndex={0} aria-label="Projetos, role para o lado">
          <li className="gutter flex w-[86vw] shrink-0 flex-col justify-between bg-volt pt-20 pb-10 lg:w-[46vw] lg:pt-32 lg:pb-14">
            <h2
              id="projetos-t"
              className="wide text-[clamp(3rem,14vw,4.6rem)] leading-[0.88] font-bold lg:text-[7.4vw]"
            >
              Projetos
            </h2>
            <div>
              <p className="max-w-[26ch] font-serif text-[1.6rem] leading-[1.12] font-light italic lg:text-[2.4vw]">
                Uma lanchonete, uma loja de roupas e uma barbearia não vendem do mesmo jeito.
              </p>
              <p className="mt-6 lg:hidden">Deslize para o lado</p>
            </div>
          </li>
          {projects.map((p) => (
            <li
              key={p.slug}
              className={`relative flex w-[92vw] shrink-0 flex-col overflow-clip lg:w-[86vw] lg:flex-row lg:items-end ${
                p.tone === "paper" ? "on-white bg-paper text-ink" : "bg-coal"
              }`}
            >
              <div className="relative min-h-0 flex-1 lg:absolute lg:inset-0">
                <div
                  data-glide="7"
                  className="absolute top-[12%] left-[2%] w-[112%] lg:top-1/2 lg:left-[25%] lg:w-[min(70%,112svh)] lg:-translate-y-[50%]"
                >
                  <Image
                    src={p.laptop}
                    alt={p.alt}
                    sizes="(min-width:1024px) 62vw, 104vw"
                    className="h-auto w-full"
                  />
                </div>
                <div
                  data-glide="38"
                  className="absolute bottom-[1%] left-[8%] w-[31%] lg:top-[24%] lg:bottom-auto lg:left-[24%] lg:w-[min(17%,28svh)]"
                >
                  <Image
                    src={p.phone}
                    alt=""
                    sizes="(min-width:1024px) 16vw, 30vw"
                    className="h-auto w-full"
                  />
                </div>
              </div>
              <div className="gutter relative z-10 pt-2 pb-9 lg:flex lg:h-full lg:w-[27vw] lg:flex-col lg:justify-between lg:pt-32 lg:pb-14">
                <p className="mb-3 w-fit bg-volt px-2.5 py-1 text-[0.85rem] font-semibold text-paper lg:mb-0">
                  {p.status}
                </p>
                <div>
                  <h3 className="wide text-[clamp(1.9rem,8.4vw,2.6rem)] leading-[0.95] font-bold lg:text-[3.3vw]">
                    {p.name}
                  </h3>
                  <p className="mt-3 max-w-[34ch] text-[1.02rem] lg:mt-5 lg:text-[1.1rem]">{p.text}</p>
                </div>
              </div>
            </li>
          ))}
          <li className="gutter flex w-[86vw] shrink-0 flex-col justify-center gap-9 bg-ink lg:w-[48vw]">
            <p className="font-serif text-[clamp(2.4rem,10vw,3.6rem)] leading-[1] font-light italic lg:text-[5vw]">
              O próximo pode ser o da sua empresa.
            </p>
            <Cta className="self-start">Quero transformar meu negócio</Cta>
          </li>
        </ul>
      </div>
    </section>
  );
}
