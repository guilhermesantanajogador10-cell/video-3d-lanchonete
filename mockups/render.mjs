/**
 * Gera as imagens de public/mockups.
 *   node mockups/render.mjs            só renderiza os aparelhos em 3D
 *   node mockups/render.mjs --screens  fotografa os sites de novo antes de renderizar
 *   ... --only=hero-laptop             renderiza um arquivo só
 * Precisa do Playwright com Chromium instalado na máquina.
 */
import { createServer } from "node:http";
import { readFile, mkdir } from "node:fs/promises";
import { createRequire } from "node:module";
import path from "node:path";
import sharp from "sharp";

const require = createRequire(import.meta.url);
const { chromium } = require("playwright");
const root = path.resolve(import.meta.dirname, "..");
const out = path.join(root, "public/mockups");
const screens = path.join(root, "mockups/screens");
await mkdir(out, { recursive: true });
await mkdir(screens, { recursive: true });

const types = { ".html": "text/html", ".js": "text/javascript", ".png": "image/png", ".jpg": "image/jpeg" };
const server = createServer(async (q, a) => {
  try {
    const f = path.join(root, decodeURIComponent(new URL(q.url, "http://x").pathname));
    a.setHeader("content-type", types[path.extname(f)] ?? "application/octet-stream");
    a.end(await readFile(f));
  } catch {
    a.statusCode = 404;
    a.end();
  }
}).listen(0);
await new Promise((r) => server.once("listening", r));
const base = `http://localhost:${server.address().port}`;
const browser = await chromium.launch({ args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });

if (process.argv.includes("--screens")) {
  const shots = [
    ["supremo", "https://supremo-site.vercel.app", "#0a0806"],
    ["simao", "https://simao-barber-shop.vercel.app", "#0a0908"],
    ["maia", `${base}/mockups/maia.html`, "#ffc414"],
  ];
  await Promise.all(
    shots.map(async ([name, url, bar]) => {
      const d = await browser.newPage({ viewport: { width: 1440, height: 900 }, deviceScaleFactor: 1.5 });
      const m = await browser.newPage({ viewport: { width: 390, height: 794 }, deviceScaleFactor: 2.5, isMobile: true, hasTouch: true });
      await Promise.all([d, m].map((p) => p.goto(url, { waitUntil: "load" })));
      await d.waitForTimeout(name === "maia" ? 1200 : 7000);
      await d.screenshot({ path: `${screens}/${name}-desktop.jpg`, quality: 92 });
      const shot = await m.screenshot();
      // Faixa da barra de status, onde fica a câmera do aparelho.
      await sharp(shot).extend({ top: 125, background: bar }).jpeg({ quality: 92 }).toFile(`${screens}/${name}-phone.jpg`);
    }),
  );
}

const L = (site) => ({ kind: "laptop", url: `/mockups/screens/${site}-desktop.jpg`, w: 1800, h: 1300 });
const P = (site) => ({ kind: "phone", url: `/mockups/screens/${site}-phone.jpg`, w: 700, h: 1400 });
const jobs = {
  "hero-laptop": { ...L("supremo"), rot: [0, -0.52, 0], cam: [0, 2.0, 8.4], look: [0, 0.86, 0] },
  "hero-phone": { ...P("maia"), rot: [-0.06, 0.42, 0.06], cam: [0, 0, 4.7] },
  "supremo-laptop": { ...L("supremo"), rot: [0, -0.34, 0], cam: [0, 1.9, 8.4], look: [0, 0.86, 0] },
  "supremo-phone": { ...P("supremo"), rot: [-0.04, 0.4, 0.04], cam: [0, 0, 4.7] },
  "maia-laptop": { ...L("maia"), rot: [0, 0.3, 0], cam: [0, 2.3, 8.4], look: [0, 0.84, 0] },
  "maia-phone": { ...P("maia"), rot: [-0.05, -0.34, -0.05], cam: [0, 0, 4.7] },
  "simao-laptop": { ...L("simao"), rot: [0, -0.24, 0], cam: [0, 1.5, 8.4], look: [0, 0.9, 0] },
  "simao-phone": { ...P("simao"), rot: [-0.04, 0.46, 0.05], cam: [0, 0, 4.7] },
};

const only = process.argv.find((a) => a.startsWith("--only="))?.slice(7);
for (const [name, job] of Object.entries(jobs)) {
  if (only && !name.includes(only)) continue;
  const page = await browser.newPage();
  page.on("pageerror", (e) => console.error(e.message));
  await page.goto(`${base}/mockups/scene.html`);
  await page.waitForFunction("window.ready");
  const data = await page.evaluate((j) => window.shoot(j), job);
  const png = Buffer.from(data.split(",")[1], "base64");
  // Renderizado no dobro e reduzido: bordas limpas sem serrilhado.
  const tight = await sharp(png).trim({ threshold: 1 }).toBuffer();
  await sharp(tight).resize({ width: job.kind === "laptop" ? 1800 : 620 }).webp({ quality: 86, alphaQuality: 90 }).toFile(`${out}/${name}.webp`);
  console.log("ok", name);
  await page.close();
}

await browser.close();
server.close();
