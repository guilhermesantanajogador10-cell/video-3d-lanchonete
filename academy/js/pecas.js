// Peças e motor das animações próprias das aulas. O player carrega este arquivo só quando a temporada tem animações (js/animaN.js).
// Cada desenho é uma função que devolve SVG (quadro de 320 x 240). O tempo é "frase + progresso": 1.5 é o meio da segunda frase.
// O estado depende só desse número. Por isso pular para qualquer ponto, voltar ou trocar a gravação nunca desenha errado.
{
const A = 'var(--a)', B = 'var(--b)', C = 'var(--c)', M = 'var(--m)', P = 'var(--p)', S = 'var(--s)', L = 'var(--l)', N = 'var(--no)';
let reg, T; // registro do desenho em montagem e duração das frases
const z = n => +n.toFixed(2), seg = t => { const i = Math.min(T.length - 1, Math.floor(t)); let s = 0; for (let k = 0; k < i; k++) s += T[k]; return s + (t - i) * T[i]; };
const saida = k => 1 - (1 - k) ** 3, suave = k => k < .5 ? 4 * k ** 3 : 1 - (2 - 2 * k) ** 3 / 2, mola = k => 1 + 2.2 * (k - 1) ** 3 + 1.2 * (k - 1) ** 2;
const ZERO = { x: 0, y: 0, s: 1, sx: 1, sy: 1, r: 0, o: 1, l: 1 };

/* Motor */
// an(conteúdo, estado inicial, [quando, novo estado, segundos, atraso], ...). "quando" pode ser [início, fim], para seguir a fala.
const an = (c, de, ...tw) => { const n = reg.length, q = { ...ZERO, ...de }, ps = [];
  for (const [t, para, d = .6, at = 0] of tw) { if (Array.isArray(t)) { ps.push([seg(t[0]), seg(t[1]), para, suave]); continue; } const a = seg(t) + at, fim = seg(Math.floor(t) + 1); ps.push([a, Math.max(a + .02, Math.min(a + d, fim - .02)), para, 's' in para && !(para.s < 1) && !('x' in para) ? mola : saida]); }
  reg.push(u => { const t = seg(u), e = { ...q }; for (const [a, b, para, f] of ps) { if (t <= a) break; const k = f(Math.min(1, (t - a) / (b - a))); for (const p in para) e[p] += (para[p] - e[p]) * k; } return e; });
  return `<g data-k="${n}">${c}</g>`; };
const ap = (t, c, dy = 10) => an(c, { o: 0, y: dy }, [t, { o: 1, y: 0 }, .5]);                    // aparece
const pop = (t, c) => { const m = c.match(/^<g transform="translate\((\S+) (\S+?)\)/), p = an(m ? g(-m[1], -m[2], c) : c, { s: 0 }, [t, { s: 1 }, .55]); return m ? g(m[1], m[2], p) : p; }; // salta do próprio centro
const some = (t, c, o = 0) => an(c, {}, [t, { o }, .4]);                                             // apaga
const ve = (a, b, c) => { const n = reg.length; reg.push(u => ({ v: u > a && u <= b })); return `<g data-k="${n}">${c}</g>`; }; // existe só entre dois momentos
const cena = (a, b, c) => ve(a, b, an(c, { y: 12 }, [a, { y: 0 }, .45]));                            // troca de quadro dentro da mesma cena
const tr = (d, t0, t1, cor = B, w = 4, e = '') => an(`<path d="${d}" pathLength="1" stroke-dasharray="1 1" fill="none" stroke="${cor}" stroke-width="${w}" ${e}/>`, { l: 0 }, [[t0, t1], { l: 1 }]); // risca
const dg = (x, y, str, t0, t1, s = 15, f = B, o = {}) => { const n = reg.length, ln = str.split('|'), tot = str.length - ln.length + 1; reg.push(u => ({ n: Math.round(Math.max(0, Math.min(1, (u - t0) / (t1 - t0))) * tot), ln })); return `<text data-k="${n}" x="${x}" y="${y}" font-size="${s}" fill="${f}" font-weight="${o.w || 600}" text-anchor="${o.a || 'start'}">${ln.map((_, i) => `<tspan x="${x}" dy="${i ? s * 1.22 : 0}"></tspan>`).join('')}</text>`; }; // digita
const barra = (x, y, w, h, f, de, ...tw) => g(x, y, an(rt(0, 0, w, h, f), { sx: de }, ...tw.map(([t, v, d]) => [t, { sx: v }, d]))); // cresce para o lado
const coluna = (x, y, w, h, f, de, ...tw) => g(x, y, an(rt(0, -h, w, h, f), { sy: de }, ...tw.map(([t, v, d]) => [t, { sy: v }, d]))); // cresce para cima
window.Palco = (svg, fn, durs) => { reg = []; T = durs; const D = durs; svg.innerHTML = fn(); const nos = [], regs = reg; svg.querySelectorAll('[data-k]').forEach(e => nos[e.dataset.k] = e); const ant = [];
  return u => { T = D; regs.forEach((f, i) => { const e = nos[i], q = f(u); if (!e) return; const a = ant[i] ||= {};
    if ('v' in q) { if (a.v !== q.v) e.style.display = (a.v = q.v) ? '' : 'none'; return; }
    if ('ln' in q) { if (a.n === q.n) return; a.n = q.n; let r = q.n; q.ln.forEach((s, k) => { e.children[k].textContent = s.slice(0, Math.max(0, r)); r -= s.length; }); return; }
    const m = `translate(${z(q.x)} ${z(q.y)})${q.r ? ` rotate(${z(q.r)})` : ''}${q.s * q.sx !== 1 || q.s * q.sy !== 1 ? ` scale(${z(q.s * q.sx)} ${z(q.s * q.sy)})` : ''}`, o = z(q.l < 1 && q.l <= 0 ? 0 : q.o);
    if (a.m !== m) e.setAttribute('transform', a.m = m); if (a.o !== o) e.setAttribute('opacity', a.o = o);
    if (q.l !== a.l && (q.l < 1 || a.l !== undefined)) { a.l = q.l; if (e.firstChild.setAttribute) e.firstChild.setAttribute('stroke-dashoffset', z(1 - q.l)); } }); }; };

/* Formas simples. As peças são desenhadas em volta do ponto 0,0 e colocadas com g(x, y, peça, escala) */
const g = (x, y, c, s = 1, r = 0) => `<g transform="translate(${x} ${y})${r ? ` rotate(${r})` : ''}${s !== 1 ? ` scale(${s})` : ''}">${c}</g>`;
const rt = (x, y, w, h, f, rx = 0, e = '') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rx}" fill="${f}" ${e}/>`;
const ci = (x, y, r, f, e = '') => `<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${e}/>`;
const pa = (d, f = B, e = '') => `<path d="${d}" fill="${f}" ${e}/>`;
const li = (d, f = B, w = 4, e = '') => `<path d="${d}" fill="none" stroke="${f}" stroke-width="${w}" ${e}/>`;
const tx = (x, y, str, s = 15, f = B, o = {}) => { const l = String(str).split('|'), y0 = y - (l.length - 1) * s * .59; return `<text font-size="${s}" fill="${f}" font-weight="${o.w || 700}" text-anchor="${o.a || 'middle'}" ${o.e || ''}>${l.map((t, i) => `<tspan x="${x}" y="${z(y0 + i * s * 1.18 + s * .35)}">${t}</tspan>`).join('')}</text>`; };
const caixa = (w, h, f, c = '', rx = 6, e = '') => rt(-w / 2, -h / 2, w, h, f, rx, e) + c;
const seta = (x1, y1, x2, y2, t0, t1, cor = C, w = 4) => { const a = Math.atan2(y2 - y1, x2 - x1), k = (d, r) => `${z(x2 + r * Math.cos(a + d))} ${z(y2 + r * Math.sin(a + d))}`; return tr(`M${x1} ${y1}L${x2} ${y2}`, t0, t1, cor, w) + ap(t0 + (t1 - t0) * .8, pa(`M${k(0, w * 1.2)}L${k(2.5, w * 2.6)}L${k(-2.5, w * 2.6)}z`, cor), 0); };

/* Aparelhos e telas */
const cel = (c = '', w = 112, h = 210, f = B) => rt(-w / 2 - 3, -h / 2 - 3, w + 6, h + 6, L, 17) + rt(-w / 2, -h / 2, w, h, P, 14) + `<svg x="${-w / 2 + 6}" y="${-h / 2 + 14}" width="${w - 12}" height="${h - 24}" overflow="hidden">${rt(0, 0, w - 12, h - 24, f)}${c}</svg>` + rt(-14, -h / 2 + 5, 28, 4, L, 2);
const jan = (c = '', w = 200, h = 140, url = '') => rt(-w / 2, -h / 2, w, h, B, 8) + rt(-w / 2, -h / 2, w, 24, C, 8) + rt(-w / 2, -h / 2 + 14, w, 10, C) + [0, 1, 2].map(i => ci(-w / 2 + 13 + i * 11, -h / 2 + 12, 3.4, P)).join('') + (url ? tx(-w / 2 + 48, -h / 2 + 12, url, 13, P, { a: 'start', w: 600 }) : '') + `<svg x="${-w / 2}" y="${-h / 2 + 24}" width="${w}" height="${h - 24}" overflow="hidden">${c}</svg>`;
const linhas = (x, y, w, n, f = L, h = 6, p = 13) => Array.from({ length: n }, (_, i) => rt(x, y + i * p, i === n - 1 ? w * .6 : w, h, f, 3)).join('');
const foto = (w = 64, h = 48, a = A, b = B) => `<svg x="${-w / 2}" y="${-h / 2}" width="${w}" height="${h}" viewBox="0 0 64 48" preserveAspectRatio="xMidYMid slice">${rt(0, 0, 64, 48, a)}${ci(47, 13, 6, b)}${pa('M0 48V36l17-17 15 16 9-9 23 22z', b)}</svg>`;
const bal = (str, o = {}) => { const { w = 130, f = B, t = P, s = 15, lado = -1, h = 16 + str.split('|').length * s * 1.2 } = o, x = lado * (w / 2 - 20); return rt(-w / 2, -h / 2, w, h, f, 10) + pa(`M${x - 9} ${h / 2 - 1}h18l${lado * 10 - 9} 14z`, f) + tx(0, 0, str, s, t); };
const bot = (str, w = 90, f = A, t = B, s = 14, h = 28) => caixa(w, h, f, tx(0, 0, str, s, t), h / 2);

/* Gente e lugares */
const pes = (o = {}) => { const { c = B, r = A, m = 1 } = o; return pa('M-28 30V18A18 18 0 0 1-10 0h20a18 18 0 0 1 18 18v12z', r) + (o.av ? pa('M-13 0h4v9h18V0h4v30h-26z', o.av) : '') + ci(0, -20, 16, c) + (o.bone ? pa('M-17-28a17 14 0 0 1 34 0h9v4h-43z', o.bone) : '') + ci(-5.5, -20, 2, P) + ci(5.5, -20, 2, P) + (m === null ? '' : boca(m)); };
const boca = m => li(m > 0 ? 'M-6-13q6 6 12 0' : m < 0 ? 'M-6-9q6-6 12 0' : 'M-6-11h12', P, 2.4);
const voce = (m = 1) => pes({ c: C, r: A, m });               // você: camisa azul
const cli = (m = 1) => pes({ c: B, r: M, m });                // quem compra
const dono = (m = 1) => pes({ c: B, r: L, av: A, m });        // dono do comércio, de avental
const tes = (f = B, w = 4) => li('M-13 15L9-17M13 15L-9-17', f, w, 'stroke-linecap="round"') + ci(-14, 17, 6, 'none', `stroke="${f}" stroke-width="${w}"`) + ci(14, 17, 6, 'none', `stroke="${f}" stroke-width="${w}"`);
const logo = (r = 26, f = A, t = B) => ci(0, 0, r, f) + g(0, 0, tes(t, 4.4), r / 34);  // marca da Corte Certo
const loja = (o = {}) => { const { w = 120, n = '', p = A, t = B, ac = 1 } = o, h = 78, k = 6, u = w / k; return rt(-w / 2 + 5, -h / 2, w - 10, h, p) + (n ? rt(-w / 2 + 5, -h / 2 - 20, w - 10, 22, P, 3, `stroke="${L}" stroke-width="1.5"`) + tx(0, -h / 2 - 9, n, 13, B) : '') + Array.from({ length: k }, (_, i) => pa(`M${z(-w / 2 + i * u)}${-h / 2} h${z(u)}v15a${z(u / 2)} ${z(u / 2)} 0 0 1-${z(u)} 0z`, i % 2 ? C : t)).join('') + rt(-w / 2 + 14, -4, w * .42, 28, ac ? B : P) + rt(w / 2 - 14 - w * .24, -6, w * .24, h / 2 + 6, ac ? C : P); };
const poste = () => rt(-8, -30, 16, 60, B, 4) + [0, 1, 2].map(i => pa(`M-8 ${-14 + i * 18}l16-10v9l-16 10z`, i % 2 ? M : A)).join('') + rt(-10, -36, 20, 8, C, 3) + rt(-10, 28, 20, 8, C, 3);
const escola = () => rt(-46, -10, 92, 44, A) + pa('M-20-10L0-32l20 22v44h-40z', C) + rt(-7, 12, 14, 22, P) + li('M0-32v-20', B, 3) + pa('M1-52h18l-5 6 5 6H1z') + ci(0, -8, 6, B) + [-38, -27, 25, 34].map(x => rt(x - 1, 2, 8, 12, B)).join('');

/* Objetos */
const pasta = (n = '', f = A, w = 96, h = 62, t = B, s = 14) => pa(`M${-w / 2} ${-h / 2 - 9}h${w * .38}l8 9h${w * .62 - 8}v${h}h${-w}z`, f) + rt(-w / 2, -h / 2 + 5, w, 2, P, 0, 'opacity=".3"') + tx(0, 4, n, s, t);
const arq = (k = 'txt', w = 52, h = 64) => pa(`M${-w / 2} ${-h / 2}h${w - 14}l14 14v${h - 14}h${-w}z`, B) + pa(`M${w / 2 - 14} ${-h / 2}v14h14z`, C) + (k === 'img' ? g(0, 6, foto(w - 14, h - 34)) : w < 50 && k !== 'txt' && k !== 'x' ? g(0, 0, k === 'vid' ? ci(0, 5, 13, A) + pa('M-4-2v14l11-7z') : k === 'cod' ? li('M-8-4l-8 9 8 9M8-4l8 9-8 9', A, 4) : g(0, 6, logo(16)), w / 56) : k === 'vid' ? ci(0, 5, 13, A) + pa('M-4-2v14l11-7z') : k === 'cod' ? li('M-8-4l-8 9 8 9M8-4l8 9-8 9', A, 4) : k === 'logo' ? g(0, 6, logo(16)) : linhas(-w / 2 + 8, -h / 2 + 22, w - 16, 3, k === 'x' ? N : A, 5, 11));
const ok = (r = 16, f = A, t = B) => ci(0, 0, r, f) + li(`M${-r * .45} ${r * .02}l${r * .33} ${r * .35}L${r * .5}${-r * .38}`, t, r * .22);
const xis = (r = 16, f = N, t = P) => ci(0, 0, r, f) + li(`M${-r * .38}${-r * .38}L${r * .38} ${r * .38}M${r * .38}${-r * .38}L${-r * .38} ${r * .38}`, t, r * .22);
const lupa = (f = B, r = 20) => ci(0, 0, r, 'none', `stroke="${f}" stroke-width="6"`) + li(`M${r * .8} ${r * .8}l${r * .85} ${r * .85}`, f, 9, 'stroke-linecap="round"');
const pino = (f = A, d = B) => pa('M0 24C-8 10-17 4-17-8a17 17 0 0 1 34 0C17 4 8 10 0 24z', f) + ci(0, -8, 7, d);
const rel = (r = 34, ...tw) => ci(0, 0, r, B) + ci(0, 0, r, 'none', `stroke="${C}" stroke-width="5"`) + [0, 90, 180, 270].map(a => g(0, 0, rt(-1.5, -r + 6, 3, 7, P), 1, a)).join('') + li(`M0 0L${r * .4} ${r * .1}`, P, 5) + an(li(`M0 4V${-r * .62}`, A, 5), { r: 0 }, ...tw) + ci(0, 0, 4, P);
const lua = (f = B) => pa('M8-20a21 21 0 1 0 12 30A17 17 0 0 1 8-20z', f), sol = (f = B) => ci(0, 0, 11, f) + Array.from({ length: 8 }, (_, i) => g(0, 0, rt(-2, -22, 4, 7, f), 1, i * 45)).join('');
const livro = (f = A) => pa('M-30-18q16-7 30 3 14-10 30-3v36q-16-7-30 3-14-10-30-3z', f) + li('M0-15v36', B, 3) + li('M-22-7q8-2 15 2M-22 3q8-2 15 2M22-7q-8-2-15 2M22 3q-8-2-15 2', B, 2.6);
const cab = (f = C) => pa('M-24 34V20C-34 10-34-34 4-34c26 0 30 20 28 30l6 12-8 3c0 12-2 15-14 14v9z', f); // cabeça de perfil
const lamp = (f = B) => pa('M-9 12C-9 4-17 0-17-11a17 17 0 0 1 34 0C17 0 9 4 9 12z', f) + rt(-8, 15, 16, 4, C, 2) + rt(-6, 21, 12, 4, C, 2);
const lixo = (f = C) => pa('M-18-14h36l-4 40h-28z', f) + rt(-22, -22, 44, 6, f, 2) + rt(-7, -28, 14, 6, f, 2) + li('M-7-6l1 24M7-6l-1 24', P, 3);
const nota = (tt, c = '', w = 200, h = 176) => rt(-w / 2, -h / 2, w, h, B, 6) + rt(-w / 2, -h / 2, w, 32, A, 6) + rt(-w / 2, -h / 2 + 20, w, 12, A) + tx(-w / 2 + 12, -h / 2 + 16, tt, 14, B, { a: 'start' }) + `<g transform="translate(${-w / 2} ${-h / 2 + 32})">${c}</g>`; // app de notas
const mao = () => pa('M-5-16a5 5 0 0 1 10 0V0l12 3q6 2 5 8l-3 15H-5L-15 8q-2-5 3-6l7 4z', B, `stroke="${P}" stroke-width="2.5"`);
const toque = (x, y, t) => g(x, y, an(ci(0, 0, 16, 'none', `stroke="${C}" stroke-width="5"`), { o: 0, s: .2 }, [t, { o: 1, x: 0, s: 1 }, .3], [t, { o: 0, x: 0, s: 1.6 }, .4, .35])); // dedo encostou aqui
const dedo = (de, ...tw) => an(g(5, 16, mao()), { x: de[0], y: de[1] }, ...tw.map(([t, x, y, d = .8]) => [t, { x, y }, d]));
const alvo = (r = 34) => ci(0, 0, r, A) + ci(0, 0, r * .68, B) + ci(0, 0, r * .36, A);
const escudo = (f = A) => pa('M0-34l28 10v18C28 14 16 26 0 34-16 26-28 14-28-6v-18z', f) + li('M-12-1l9 10L13-11', B, 6);
const cadeado = (f = A) => li('M-12-4v-10a12 12 0 0 1 24 0v10', C, 6) + rt(-19, -5, 38, 30, f, 4) + ci(0, 7, 4.5, B) + rt(-2, 8, 4, 10, B);
const nuvem = (f = A) => pa('M-30 20a17 17 0 0 1-2-33A24 24 0 0 1 14-20a20 20 0 0 1 18 40z', f);
const moeda = (f = B, t = A, s = '$') => ci(0, 0, 17, f) + ci(0, 0, 12.5, 'none', `stroke="${t}" stroke-width="2"`) + tx(0, 0, s, 15, t);
const estrelas = (n = 5, f = A, s = 1) => Array.from({ length: n }, (_, i) => g((i - (n - 1) / 2) * 17 * s, 0, pa('M0-8l2.4 5 5.6.7-4.1 3.8 1 5.5L0 4.3-4.9 7l1-5.5L-8-2.3l5.6-.7z', f), s)).join('');
const sino = (f = B) => pa('M-18 12q5-5 5-16a13 13 0 0 1 26 0q0 11 5 16z', f) + ci(0, 17, 5, f) + rt(-2, -22, 4, 6, f);
const fone = (f = B) => pa('M-13-17l8-3 6 12-6 5q4 8 11 11l5-6 12 6-3 8q-3 4-9 3C-6 16-15 3-17-9q0-5 4-8z', f); // telefone: botão de conversa
const zap = (r = 20, f = A, t = B) => ci(0, 0, r, f) + pa(`M${-r * .95} ${r * .95}l${r * .2}${-r * .75} ${r * .5} ${r * .55}z`, f) + g(-1, 0, fone(t), r / 30);
const ia = (n = '', f = A) => rt(-22, -18, 44, 36, f, 10) + li('M0-18v-9', f, 4) + ci(0, -29, 4, f) + ci(-9, -3, 4.5, B) + ci(9, -3, 4.5, B) + li('M-8 9h16', B, 3.5) + (n ? tx(0, 31, n, 14, B) : ''); // assistente
const camera = (f = A) => rt(-32, -17, 64, 42, f, 6) + rt(-12, -25, 24, 10, f, 3) + ci(0, 4, 13, B) + ci(0, 4, 7, f);
const claquete = (f = A) => rt(-30, -10, 60, 38, f, 3) + pa('M-10-1v20l18-10z') + g(-30, -12, rt(0, -11, 60, 11, B) + [0, 1, 2].map(i => pa(`M${6 + i * 20}-11h9l-7 11h-9z`, P)).join(''), 1, -8);
const cal = (cor, w = 210, cel = 26) => `<g>${['S', 'T', 'Q', 'Q', 'S', 'S', 'D'].map((d, i) => tx((i - 3) * 30, -14, d, 14, C) + g((i - 3) * 30, 12, caixa(cel, cel, cor(i) || S, '', 4))).join('')}</g>`; // semana
const fio = (n, x0, x1, y, t = []) => tr(`M${x0} ${y}H${x1}`, t[0] ?? 0, t[1] ?? .6, A, 5);
Object.assign(window, { ANIMA: window.ANIMA || {} });
window.PECAS = { A, B, C, M, P, S, L, N, an, ap, pop, some, ve, cena, tr, dg, barra, coluna, g, rt, ci, pa, li, tx, caixa, seta, cel, jan, linhas, foto, bal, bot, pes, boca, voce, cli, dono, tes, logo, loja, poste, escola, pasta, arq, ok, xis, lupa, pino, rel, lua, sol, livro, cab, lamp, lixo, nota, mao, toque, dedo, alvo, escudo, cadeado, nuvem, moeda, estrelas, sino, fone, zap, ia, camera, claquete, cal, fio };
}
