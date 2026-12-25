import type { StaticImageData } from "next/image";
import maiaLaptop from "@/public/mockups/maia-laptop.webp";
import maiaPhone from "@/public/mockups/maia-phone.webp";
import simaoLaptop from "@/public/mockups/simao-laptop.webp";
import simaoPhone from "@/public/mockups/simao-phone.webp";
import supremoLaptop from "@/public/mockups/supremo-laptop.webp";
import supremoPhone from "@/public/mockups/supremo-phone.webp";

export type Project = {
  slug: string;
  name: string;
  /** Selo visível no painel: separa trabalho publicado de estudo. */
  status: string;
  text: string;
  alt: string;
  /** Fundo do painel, sempre dentro da paleta da marca. */
  tone: "coal" | "paper";
  laptop: StaticImageData;
  phone: StaticImageData;
};

export const projects: Project[] = [
  {
    slug: "supremo",
    name: "Supremo Imports",
    status: "Site publicado",
    text: "Loja de roupas em Salvador. Vídeo da loja na abertura, coleções organizadas e a compra levando direto para o WhatsApp.",
    alt: "Site da Supremo Imports aberto em um notebook e em um celular",
    tone: "coal",
    laptop: supremoLaptop,
    phone: supremoPhone,
  },
  {
    slug: "maia",
    name: "Maia Lanches",
    status: "Projeto conceitual",
    text: "Cardápio digital para lanchonete. O cliente escolhe, vê o total e envia o pedido pronto, sem perguntar preço.",
    alt: "Cardápio digital conceitual da Maia Lanches em um notebook e em um celular",
    tone: "paper",
    laptop: maiaLaptop,
    phone: maiaPhone,
  },
  {
    slug: "simao",
    name: "Simão Barber Shop",
    status: "Demonstração para barbearia",
    text: "Serviços com duração e valor, galeria e agendamento em etapas. A barbearia atualiza tudo por um painel próprio.",
    alt: "Site de demonstração da Simão Barber Shop em um notebook e em um celular",
    tone: "coal",
    laptop: simaoLaptop,
    phone: simaoPhone,
  },
];
