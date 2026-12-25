import Image from "next/image";
import { without, withSite } from "@/lib/content";

function PhoneWaiting() {
  const messages = [
    { t: "Oi! Vocês têm cardápio?", h: "19:02" },
    { t: "Qual o valor do x-tudo?", h: "19:03" },
    { t: "Entrega no meu bairro?", h: "19:09" },
    { t: "Tem alguém aí?", h: "19:31" },
    { t: "Deixa pra lá, já pedi em outro lugar.", h: "19:48" },
  ];
  return (
    <div className="phone">
      <div className="phone-screen flex flex-col bg-[#101013] text-white">
        <div className="flex items-center gap-[3cqw] bg-[#1b1b20] px-[5cqw] pt-[9cqw] pb-[4cqw]">
          <span className="size-[9cqw] shrink-0 bg-[#3a3a42] [clip-path:circle(50%)]" />
          <span className="font-semibold">Cliente</span>
          <span data-badge className="ml-auto text-[3.6cqw] text-ash">
            sem resposta
          </span>
        </div>
        <div className="flex flex-1 flex-col justify-end gap-[2.6cqw] p-[4cqw]">
          {messages.map((m) => (
            <p
              data-msg
              key={m.t}
              className="w-fit max-w-[94%] rounded-[3cqw] rounded-tl-none bg-[#26262c] px-[4cqw] py-[3cqw] text-[6cqw]"
            >
              {m.t} <span className="ml-[1cqw] text-[4cqw] text-ash">{m.h}</span>
            </p>
          ))}
        </div>
        <div className="m-[4cqw] mt-0 h-[10cqw] rounded-full bg-[#1b1b20]" />
      </div>
    </div>
  );
}

function PhoneSelling() {
  const items = [
    { n: "X-tudo", p: "R$ 24", img: "/mockups/food-xtudo.webp" },
    { n: "Smash duplo", p: "R$ 22", img: "/mockups/food-smash.webp" },
    { n: "Batata com cheddar", p: "R$ 18", img: "/mockups/food-batata.webp" },
    { n: "Açaí 500 ml", p: "R$ 16", img: "/mockups/food-acai.webp" },
  ];
  return (
    <div className="phone">
      <div className="phone-screen flex flex-col bg-white text-black">
        <div className="px-[5cqw] pt-[10cqw] pb-[3cqw]">
          <p className="wide text-[7.4cqw] leading-none font-bold">Cardápio</p>
          <p className="mt-[1.6cqw] text-[3.8cqw] text-[#55555e]">Aberto agora. Monte seu pedido.</p>
        </div>
        <ul className="flex-1 px-[5cqw]">
          {items.map((it) => (
            <li
              data-item
              key={it.n}
              className="flex items-center gap-[3.4cqw] border-t border-[#dcdce0] py-[2.7cqw]"
            >
              <Image src={it.img} alt="" width={120} height={120} className="size-[21cqw] object-cover" />
              <span className="flex-1 text-[5.3cqw] leading-tight font-semibold">
                {it.n}
                <span className="block font-normal text-[#55555e]">{it.p}</span>
              </span>
              <span
                aria-hidden
                className="grid size-[8cqw] place-items-center bg-volt text-[5.4cqw] leading-none text-white"
              >
                +
              </span>
            </li>
          ))}
        </ul>
        <div data-order className="bg-volt px-[5cqw] pt-[4cqw] pb-[7cqw] text-white">
          <p className="flex justify-between">
            <span>2 itens</span>
            <span className="font-semibold">R$ 42</span>
          </p>
          <p className="mt-[2.6cqw] bg-white py-[3cqw] text-center font-semibold text-volt">
            Enviar pelo WhatsApp
          </p>
        </div>
      </div>
    </div>
  );
}

function Layer({
  title,
  list,
  phone,
  on,
}: {
  title: string;
  list: string[];
  phone: React.ReactNode;
  on?: boolean;
}) {
  return (
    <div className={`shift-layer ${on ? "shift-layer--on bg-volt" : "bg-coal"}`}>
      <div className="gutter mx-auto grid h-full grid-cols-[auto_1fr] content-center items-center gap-x-5 gap-y-8 py-16 lg:grid-cols-[1.25fr_auto_1fr] lg:gap-[5vw]">
        <h3
          className={
            on
              ? "wide col-span-2 text-[clamp(2.4rem,11vw,4rem)] leading-[0.92] font-bold lg:col-span-1 lg:text-[7.2vw]"
              : "col-span-2 font-serif text-[clamp(2.7rem,12.4vw,4.4rem)] leading-[0.92] font-light tracking-[-0.03em] italic lg:col-span-1 lg:text-[8.4vw]"
          }
        >
          Empresa <br />
          {title}
        </h3>
        <div className="w-[min(47vw,29svh)] lg:w-[min(23vw,40svh)]" aria-hidden>
          {phone}
        </div>
        <ul className="grid content-start text-[1.02rem] lg:text-[1.3rem] lg:leading-snug">
          {list.map((item) => (
            <li
              key={item}
              data-line={on ? "on" : "off"}
              className={`border-t py-4 leading-snug lg:py-5 ${on ? "border-white/50" : "border-line text-[#c9c9d0]"}`}
            >
              {item}
            </li>
          ))}
        </ul>
      </div>
    </div>
  );
}

export function Shift() {
  return (
    <section aria-labelledby="mudanca">
      <div className="gutter grid gap-8 pt-28 pb-20 lg:grid-cols-12 lg:pt-44 lg:pb-32">
        <h2
          id="mudanca"
          data-rise
          className="wide text-[clamp(2rem,7.6vw,3rem)] leading-[1.02] font-semibold lg:col-span-8 lg:text-[4.3vw]"
        >
          O cliente se interessa no Instagram. Depois, fica esperando no WhatsApp.
        </h2>
        <p className="max-w-[30rem] text-[1.1rem] text-[#d4d4da] lg:col-span-4 lg:col-start-9 lg:self-end">
          Preço, horário, endereço, cardápio: as mesmas perguntas chegam todo dia. Um site responde
          por você e leva o cliente ao WhatsApp já sabendo o que quer.
        </p>
      </div>
      <div className="shift" data-shift>
        <div className="shift-stage">
          <Layer title="sem site" list={without} phone={<PhoneWaiting />} />
          <Layer title="com site" list={withSite} phone={<PhoneSelling />} on />
        </div>
      </div>
      <p className="gutter pt-4 text-sm text-ash">
        Telas ilustrativas. Conversas, produtos e preços são exemplos.
      </p>
    </section>
  );
}
