import Image from "next/image";
import laptop from "@/public/mockups/hero-laptop.webp";
import phone from "@/public/mockups/hero-phone.webp";
import { Cta } from "./Cta";
import { Mark } from "./Logo";

const i = (n: number) => ({ "--i": n }) as React.CSSProperties;

export function Hero() {
  return (
    <section
      id="inicio"
      className="hero gutter relative flex min-h-svh flex-col overflow-clip pt-24 lg:justify-end lg:pt-28 lg:pb-14"
    >
      {/* O "G" da marca em escala de cenário, atrás dos aparelhos. */}
      <div
        aria-hidden
        className="slab pointer-events-none absolute right-[-38%] bottom-[-13%] w-[118%] text-volt sm:right-[-20%] sm:w-[84%] lg:top-[55%] lg:right-[-12vw] lg:bottom-auto lg:w-[66vw] lg:-translate-y-1/2"
      >
        <Mark className="w-full overflow-visible" />
      </div>

      <div className="relative z-10 max-w-[62rem]">
        <h1 className="text-[clamp(2.3rem,9.6vw,3.6rem)] leading-[0.98] lg:text-[clamp(3.2rem,min(5.5vw,9.4svh),6.6rem)]">
          <span className="mask font-serif font-light italic tracking-[-0.02em]">
            <span style={i(0)}>Enquanto sua empresa</span>
          </span>{" "}
          <span className="mask font-serif font-light italic tracking-[-0.02em]">
            <span style={i(1)}>espera mensagens,</span>
          </span>{" "}
          <span className="wide mt-[0.14em] block text-[0.89em] leading-none font-bold lg:text-[1em] lg:leading-[inherit]">
            <span className="mask">
              <span style={i(2)}>seus concorrentes</span>
            </span>{" "}
            <span className="mask">
              <span style={i(3)}>podem estar</span>
            </span>{" "}
            <span className="mask">
              <span style={i(4)}>vendendo.</span>
            </span>
          </span>
        </h1>
        <div className="fade mt-7 max-w-[31rem] lg:mt-9">
          <p className="text-[1.08rem] leading-normal lg:text-[1.2rem]">
            Criamos experiências digitais que apresentam sua empresa, facilitam o atendimento e
            transformam interesse em oportunidades de venda.
          </p>
          <Cta className="mt-7">Quero transformar meu negócio</Cta>
        </div>
      </div>

      <div className="relative mt-6 h-[78vw] max-h-[34rem] sm:h-[60vw] lg:pointer-events-none lg:absolute lg:inset-y-0 lg:right-0 lg:mt-0 lg:h-auto lg:max-h-none lg:w-[56vw]">
        <div
          data-drift="-6"
          className="absolute top-0 right-[-16%] w-[104%] sm:right-[-4%] sm:w-[82%] lg:top-[21%] lg:right-[-15vw] lg:w-[54vw]"
        >
          <div className="device" style={i(1)}>
            <Image
              src={laptop}
              alt="Notebook com o site da loja Supremo Imports aberto"
              priority
              sizes="(min-width:1024px) 56vw, 104vw"
              className="h-auto w-full"
            />
          </div>
        </div>
        <div
          data-drift="-22"
          className="absolute top-[20%] left-[-1%] w-[34%] sm:left-[8%] sm:w-[25%] lg:top-[45%] lg:left-[17vw] lg:w-[min(13vw,25svh)]"
        >
          <div className="device" style={i(3)}>
            <Image
              src={phone}
              alt="Celular com o cardápio digital conceitual da Maia Lanches"
              priority
              sizes="(min-width:1024px) 14vw, 34vw"
              className="h-auto w-full"
            />
          </div>
        </div>
      </div>
    </section>
  );
}
