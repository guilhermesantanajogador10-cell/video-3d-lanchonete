# Guila Web

Página de vendas da Guila Web. Next.js, TypeScript, Tailwind CSS, GSAP (ScrollTrigger) e Lenis.

## Rodar no computador

```bash
npm install
npm run dev        # http://localhost:3000
```

Versão final: `npm run build` e depois `npm start`.

## O que você mais vai mudar

| O quê | Onde |
| --- | --- |
| Número e mensagem do WhatsApp, Instagram | `lib/site.ts` |
| Textos de serviços, processo e dúvidas | `lib/content.ts` |
| Projetos do portfólio e a etiqueta de cada um | `lib/projects.ts` |
| Cores e fontes | começo de `app/globals.css` e `app/layout.tsx` |

O link do WhatsApp usa os dígitos que o aplicativo mostra (`55 71 9183-9726`), sem o nono dígito.
Toque no botão uma vez pelo celular antes de publicar. Se não abrir a conversa certa, troque
`whatsapp` por `5571991839726`.

## Projetos

- **Supremo Imports:** site publicado, fotografado no ar.
- **Simão Barber Shop:** demonstração. O site ainda tem valores de exemplo.
- **Maia Lanches:** projeto conceitual, feito para esta página (`mockups/maia.html`). As fotos de
  comida foram geradas por IA.

Para refazer as imagens dos aparelhos: `npm run mockups` (precisa do Playwright). As capturas ficam
em `mockups/screens` e o resultado em `public/mockups`.

## Testes

```bash
npm run typecheck
npm run build && npm start     # em um terminal
npm test                       # em outro
```

`npm test` abre a página de 320 a 1920 px e confere rolagem lateral, textos cortados, links, menu,
dúvidas, portfólio, teclado, acessibilidade (axe), movimento reduzido, sem JavaScript e velocidade.
Para testar outro endereço: `URL=https://... npm test`.

## Publicar

Funciona na Vercel sem configuração. Com domínio próprio, crie a variável `NEXT_PUBLIC_SITE_URL`
com o endereço completo (`https://...`) para o Google e a imagem de compartilhamento usarem o
endereço certo.
