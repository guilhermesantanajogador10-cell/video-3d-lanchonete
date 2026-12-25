/**
 * Configuração comercial. Para trocar o número, mude só `whatsapp`.
 *
 * O WhatsApp mostra a conta como "+55 71 9183-9726". Contas antigas do DDD 71
 * são registradas no WhatsApp sem o nono dígito, então o link usa exatamente
 * os dígitos que o próprio aplicativo exibe: 55 (Brasil) + 71 (DDD) + 91839726.
 */
export const site = {
  name: "Guila Web",
  whatsapp: "557191839726",
  whatsappLabel: "+55 71 9183-9726",
  message:
    "Olá! Conheci a Guila Web pelo site e gostaria de saber como vocês podem ajudar minha empresa.",
  instagram: "https://www.instagram.com/guilaweb/",
  instagramLabel: "@guilaweb",
  title: "Guila Web | Sites que facilitam o atendimento da sua empresa",
  description:
    "Sites, cardápios digitais, catálogos, agendamento e lojas virtuais para empresas que hoje dependem só do Instagram e do WhatsApp. Peça seu orçamento.",
};

export const whatsappUrl = `https://wa.me/${site.whatsapp}?text=${encodeURIComponent(site.message)}`;

export const siteUrl =
  process.env.NEXT_PUBLIC_SITE_URL ??
  (process.env.VERCEL_PROJECT_PRODUCTION_URL
    ? `https://${process.env.VERCEL_PROJECT_PRODUCTION_URL}`
    : "http://localhost:3000");
