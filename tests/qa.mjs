/**
 * Teste da página no navegador. Rode com o site no ar:
 *   npm run build && npm start      (em um terminal)
 *   npm test                        (em outro)
 * Para testar outro endereço: URL=https://... npm test
 */
import { createRequire } from "node:module";
import { execSync } from "node:child_process";

const require = createRequire(import.meta.url);
let playwright;
try {
  playwright = require("playwright");
} catch {
  try {
    playwright = require(`${execSync("npm root -g").toString().trim()}/playwright`);
  } catch {
    console.error("Playwright não encontrado. Instale com: npm i -D playwright && npx playwright install chromium");
    process.exit(2);
  }
}
const { chromium, devices } = playwright;
const URL_ = process.env.URL ?? "http://localhost:3000";
const MESSAGE =
  "Olá! Conheci a Guila Web pelo site e gostaria de saber como vocês podem ajudar minha empresa.";

let failures = 0;
const check = (name, ok, detail = "") => {
  if (!ok) failures++;
  console.log(`${ok ? "ok   " : "FALHA"} ${name}${detail !== "" ? `  [${detail}]` : ""}`);
};

const browser = await chromium.launch();

async function open(options, { path = "", wait = 2600 } = {}) {
  const context = await browser.newContext(options);
  const page = await context.newPage();
  const errors = [];
  page.on("console", (m) => m.type() === "error" && errors.push(m.text()));
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("response", (r) => r.status() >= 400 && errors.push(`${r.status()} ${r.url()}`));
  await page.goto(URL_ + path, { waitUntil: "load" });
  await page.waitForTimeout(wait);
  return { page, context, errors };
}

async function walk(page) {
  const { height, view } = await page.evaluate(() => ({
    height: document.documentElement.scrollHeight,
    view: innerHeight,
  }));
  for (let y = 0; y < height; y += view * 0.7) {
    await page.evaluate((v) => window.scrollTo({ top: v, behavior: "instant" }), y);
    await page.waitForTimeout(110);
  }
  await page.waitForTimeout(1200);
}

async function widths() {
  await Promise.all(
    [320, 360, 390, 768, 1024, 1280, 1920].map(async (width) => {
      const touch = width < 1024;
      const { page, context, errors } = await open({
        viewport: { width, height: touch ? 780 : 800 },
        hasTouch: touch,
        isMobile: touch,
      });
      await walk(page);
      const r = await page.evaluate(() => {
        window.scrollTo(9999, scrollY);
        const cut = [...document.querySelectorAll("h1, h2, h3, .cta, details p")]
          .filter((e) => !e.closest(".rail") && !e.closest("[aria-hidden=true]"))
          .filter((e) => {
            const b = e.getBoundingClientRect();
            return b.width && (b.right > innerWidth + 1 || b.left < -1 || e.scrollWidth > e.clientWidth + 2);
          })
          .map((e) => e.textContent.slice(0, 30));
        return { doc: document.documentElement.scrollWidth, x: scrollX, cut };
      });
      check(`${width}px sem rolagem lateral`, r.doc <= width && r.x === 0, `${r.doc}`);
      check(`${width}px sem texto cortado`, r.cut.length === 0, r.cut.join(" | "));
      check(`${width}px sem erros no console`, errors.length === 0, errors.join(" | ").slice(0, 300));
      await context.close();
    }),
  );
}

async function content() {
  const { page, context } = await open({ viewport: { width: 1440, height: 900 } });
  const r = await page.evaluate(() => ({
    lang: document.documentElement.lang,
    title: document.title,
    description: document.querySelector('meta[name="description"]')?.content ?? "",
    canonical: document.querySelector('link[rel="canonical"]')?.href,
    og: document.querySelector('meta[property="og:image"]')?.content,
    h1: [...document.querySelectorAll("h1")].map((e) => e.textContent.replace(/\s+/g, " ").trim()),
    levels: [...document.querySelectorAll("h1,h2,h3,h4")].map((e) => Number(e.tagName[1])),
    ld: [...document.querySelectorAll('script[type="application/ld+json"]')].map((e) => JSON.parse(e.textContent)),
    noAlt: [...document.images].filter((i) => !i.hasAttribute("alt")).length,
    links: [...document.links].map((a) => ({ href: a.href, raw: a.getAttribute("href"), text: a.textContent.trim() })),
    broken: [...document.links]
      .map((a) => a.getAttribute("href"))
      .filter((h) => h.startsWith("#") && !document.getElementById(h.slice(1))),
  }));
  check("idioma pt-BR", r.lang === "pt-BR");
  check(
    "um único h1 com o texto pedido",
    r.h1.length === 1 &&
      r.h1[0] === "Enquanto sua empresa espera mensagens, seus concorrentes podem estar vendendo.",
    r.h1.join(" / "),
  );
  check("títulos sem pular nível", r.levels.every((l, i) => i === 0 || l - r.levels[i - 1] <= 1));
  check("title e description", r.title.length <= 65 && r.description.length > 70 && r.description.length <= 160, `${r.title.length}/${r.description.length}`);
  check("canonical e imagem de compartilhamento", Boolean(r.canonical && r.og), r.canonical);
  check("dados estruturados válidos", r.ld.length === 1 && r.ld[0]["@graph"].length === 2);
  check("todas as imagens com alt", r.noAlt === 0);
  check("âncoras apontam para seções existentes", r.broken.length === 0, r.broken.join(","));
  const wa = r.links.filter((l) => l.href.includes("wa.me"));
  const good = wa.filter((l) => {
    const u = new URL(l.href);
    return /^\/55\d{10,11}$/.test(u.pathname) && u.searchParams.get("text") === MESSAGE;
  });
  check("links de WhatsApp com número internacional e mensagem", wa.length >= 5 && good.length === wa.length, `${good.length}/${wa.length}`);
  check("nenhum link vazio", r.links.every((l) => l.raw && l.raw !== "#"));
  for (const p of ["/robots.txt", "/sitemap.xml", "/opengraph-image", "/icon.svg"]) {
    const res = await context.request.get(URL_ + p);
    check(`${p} responde`, res.status() === 200, res.headers()["content-type"]);
  }
  await context.close();
}

async function interaction() {
  const { page, context } = await open({ viewport: { width: 1440, height: 900 } });

  for (const id of ["solucoes", "projetos", "processo", "duvidas"]) {
    const link = page.locator(`header nav a[href="#${id}"]`);
    if (!(await link.count())) {
      check(`menu #${id}`, false, "link ausente");
      continue;
    }
    await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
    await page.waitForTimeout(500);
    await link.click();
    await page.waitForTimeout(2300);
    const top = await page.evaluate((i) => document.getElementById(i).getBoundingClientRect().top, id);
    check(`menu leva até #${id}`, Math.abs(top) < 120, Math.round(top));
  }

  const second = page.locator("#duvidas details").nth(1);
  await second.locator("summary").focus();
  await page.keyboard.press("Enter");
  await page.waitForTimeout(700);
  check("dúvida abre pelo teclado", (await second.getAttribute("open")) !== null && (await second.locator("p").isVisible()));
  await page.locator("#duvidas details").nth(2).locator("summary").click();
  await page.waitForTimeout(600);
  check("abrir outra dúvida fecha a anterior", (await second.getAttribute("open")) === null);

  // Trilho horizontal: no fim da seção, o último painel está na tela.
  const rail = await page.evaluate(async () => {
    const reel = document.querySelector("[data-reel]");
    const top = reel.getBoundingClientRect().top + scrollY;
    window.scrollTo({ top: top + reel.offsetHeight - innerHeight, behavior: "instant" });
    await new Promise((r) => setTimeout(r, 1200));
    return reel.querySelector(".rail > li:last-child").getBoundingClientRect().right - innerWidth;
  });
  check("trilho de projetos chega ao último painel", Math.abs(rail) < 6, Math.round(rail));

  await page.evaluate(() => window.scrollTo({ top: 0, behavior: "instant" }));
  await page.waitForTimeout(400);
  await page.locator("[data-reel] .cta").focus();
  await page.waitForTimeout(1600);
  const box = await page.locator("[data-reel] .cta").boundingBox();
  check("foco por teclado traz o botão do portfólio para a tela", box && box.x >= 0 && box.x + box.width <= 1440 && box.y >= 0 && box.y < 900, JSON.stringify(box));

  const popup = context.waitForEvent("page", { timeout: 5000 }).catch(() => null);
  await page.locator("[data-reel] .cta").click();
  check("botão abre o WhatsApp em nova aba", Boolean(await popup));
  await context.close();
}

async function mobileRail() {
  const { page, context } = await open({ ...devices["Pixel 5"] });
  const r = await page.evaluate(async () => {
    const rail = document.querySelector(".rail");
    rail.scrollIntoView({ behavior: "instant" });
    rail.scrollTo({ left: 99999, behavior: "instant" });
    await new Promise((f) => setTimeout(f, 500));
    const small = [...document.querySelectorAll("a, summary")]
      .filter((e) => e.offsetParent && !e.textContent.includes("Pular"))
      .filter((e) => e.getBoundingClientRect().height < 40)
      .map((e) => e.textContent.trim());
    return { moved: rail.scrollLeft, max: rail.scrollWidth - rail.clientWidth, small };
  });
  check("celular: projetos deslizam para o lado", r.moved > 500 && Math.abs(r.moved - r.max) < 4, `${r.moved}/${r.max}`);
  check("celular: áreas de toque com 40px ou mais", r.small.length === 0, r.small.join(" | "));
  await context.close();
}

async function fallbacks() {
  const still = await open({ viewport: { width: 1440, height: 900 }, reducedMotion: "reduce" });
  await walk(still.page);
  const a = await still.page.evaluate(() => {
    const on = document.querySelector(".shift-layer--on");
    return {
      intro: getComputedStyle(document.querySelector(".intro")).display,
      stacked: getComputedStyle(on).position === "relative" && getComputedStyle(on).clipPath === "none",
      rail: getComputedStyle(document.querySelector(".rail")).overflowX,
      width: document.documentElement.scrollWidth,
    };
  });
  check("movimento reduzido: sem abertura, blocos empilhados", a.intro === "none" && a.stacked && a.rail === "auto" && a.width <= 1440, JSON.stringify(a));
  await still.context.close();

  const bare = await open({ viewport: { width: 390, height: 780 }, javaScriptEnabled: false });
  const visible = await bare.page.locator("h1, #projetos-t, .cta >> visible=true").count();
  check("sem JavaScript: conteúdo e botões visíveis", visible >= 6 && !(await bare.page.locator(".intro").isVisible()), visible);
  await bare.context.close();
}

async function a11y() {
  const axe = require.resolve("axe-core");
  for (const [name, options] of [
    ["computador", { viewport: { width: 1440, height: 900 }, reducedMotion: "reduce" }],
    ["celular", { ...devices["Pixel 5"], reducedMotion: "reduce" }],
  ]) {
    const { page, context } = await open(options);
    await page.addScriptTag({ path: axe });
    const v = await page.evaluate(async () => {
      document.querySelectorAll("details").forEach((d) => (d.name = "") || (d.open = true));
      const res = await window.axe.run(document, {
        runOnly: ["wcag2a", "wcag2aa", "wcag21aa", "wcag22aa", "best-practice"],
      });
      return res.violations.map((x) => `${x.id}: ${x.nodes.map((n) => n.target.join(" ")).slice(0, 3).join(", ")}`);
    });
    check(`acessibilidade (axe) no ${name}`, v.length === 0, v.join(" || "));
    await context.close();
  }
}

async function performance_() {
  const context = await browser.newContext({ ...devices["Pixel 5"] });
  const page = await context.newPage();
  const cdp = await context.newCDPSession(page);
  await cdp.send("Network.emulateNetworkConditions", {
    offline: false,
    latency: 150,
    downloadThroughput: (1.6 * 1024 * 1024) / 8,
    uploadThroughput: (750 * 1024) / 8,
  });
  await cdp.send("Emulation.setCPUThrottlingRate", { rate: 4 });
  await page.addInitScript(() => {
    window.__m = { lcp: 0, cls: 0, long: 0 };
    new PerformanceObserver((l) => l.getEntries().forEach((e) => (window.__m.lcp = e.startTime))).observe({ type: "largest-contentful-paint", buffered: true });
    new PerformanceObserver((l) => l.getEntries().forEach((e) => !e.hadRecentInput && (window.__m.cls += e.value))).observe({ type: "layout-shift", buffered: true });
    new PerformanceObserver((l) => l.getEntries().forEach((e) => (window.__m.long += Math.max(0, e.duration - 50)))).observe({ type: "longtask", buffered: true });
  });
  await page.goto(URL_, { waitUntil: "load" });
  await page.waitForTimeout(4000);
  const start = await page.evaluate(() => {
    const kb = (f) => Math.round(performance.getEntriesByType("resource").filter(f).reduce((s, e) => s + e.transferSize, 0) / 1024);
    return { ...window.__m, js: kb((e) => e.name.includes(".js")), total: kb(() => true) };
  });
  await walk(page);
  const cls = await page.evaluate(() => window.__m.cls);
  check("4G lento + celular 4x mais lento: LCP até 4 s (inclui a abertura)", start.lcp < 4000, `${Math.round(start.lcp)} ms`);
  check("layout estável (CLS até 0,1)", cls < 0.1, cls.toFixed(3));
  console.log(`info  JS ${start.js} KB, total inicial ${start.total} KB, bloqueio ${Math.round(start.long)} ms`);
  await context.close();
}

await widths();
await Promise.all([content(), interaction(), mobileRail(), fallbacks(), a11y()]);
await performance_();
await browser.close();
console.log(failures ? `\n${failures} falha(s)` : "\nTudo certo");
process.exit(failures ? 1 : 0);
