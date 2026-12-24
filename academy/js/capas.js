// Capas e aberturas das 13 temporadas. Cada uma tem fundo, desenho e movimento próprios.
{
const P = '#07080c', A = '#1f4bff', B = '#fff', C = '#8fa8ff', M = '#1535b8';
const seq = (n, f) => Array.from({ length: n }, (_, i) => f(i)).join('');
const pol = (cx, cy, r, a) => [cx + r * Math.cos(a), cy + r * Math.sin(a)].map(n => n.toFixed(1)).join(' ');
const D = [null,
// 1 fachada com toldo e celular
[P, `<rect y="142" width="320" height="38" fill="${M}"/><rect x="70" y="44" width="180" height="98" fill="${A}"/><rect x="84" y="80" width="84" height="62" fill="${P}"/><rect x="182" y="80" width="54" height="40" fill="${B}" class="pisca"/>
${seq(9, i => `<path d="M${62 + i * 22} 52h22v18a11 11 0 0 1-22 0z" fill="${i % 2 ? A : B}" class="cai" style="--d:${i * .06}s"/>`)}<rect x="62" y="46" width="198" height="8" fill="${B}"/>
<g class="sobe"><rect x="104" y="66" width="46" height="88" rx="8" fill="${B}"/><rect x="109" y="75" width="36" height="66" fill="${A}"/><path class="traco" pathLength="1" d="M116 100l8 9 14-19" fill="none" stroke="${B}" stroke-width="5"/></g>`],
// 2 formas sobrepostas
[A, `<g class="gira"><rect x="106" y="36" width="108" height="108" fill="${P}"/></g><circle class="vai" cx="116" cy="92" r="48" fill="${B}"/><path class="vem" d="M212 40l56 102H156z" fill="${C}"/><path d="M0 164h320" stroke="${B}" stroke-width="2"/>${seq(17, i => `<path d="M${i * 20} 164v${i % 4 ? 5 : 11}" stroke="${B}"/>`)}`],
// 3 construção de monograma
[B, `<g fill="none" stroke="${C}" stroke-width="1">${seq(9, i => `<path d="M${i * 40} 0v180M0 ${i * 40 - 10}h320"/>`)}</g><g fill="none" stroke="${A}" stroke-width="1.4">${[[136, 90, 52], [184, 90, 52], [160, 90, 26], [160, 90, 78]].map(([x, y, r], i) => `<circle class="traco" pathLength="1" style="--d:${i * .25}s" cx="${x}" cy="${y}" r="${r}"/>`).join('')}</g><path class="traco" pathLength="1" style="--d:1s" d="M178 58a40 40 0 1 0 0 64V92h-30" fill="none" stroke="${P}" stroke-width="16"/>`],
// 4 diafragma
[P, `<circle cx="160" cy="90" r="82" fill="${A}"/><g class="gira">${seq(8, i => { const a = i * Math.PI / 4; return `<path d="M${pol(160, 90, 82, a)}L${pol(160, 90, 82, a + .8)}L${pol(160, 90, 34, a + 1.25)}z" fill="${i % 2 ? P : M}" stroke="${B}" stroke-width="1"/>`; })}</g><circle class="pulsa" cx="160" cy="90" r="25" fill="${B}"/><path d="M20 30V14h22M300 30V14h-22M20 150v16h22M300 150v16h-22" fill="none" stroke="${B}" stroke-width="3"/>`],
// 5 linha do tempo
[A, `${[[24, 92, B], [122, 60, P], [188, 108, C]].map(([x, w, c], i) => `<rect class="vai" style="--d:${i * .15}s" x="${x}" y="44" width="${w}" height="40" rx="4" fill="${c}"/>`).join('')}<path d="M24 118${seq(68, i => `v${-(4 + 12 * Math.abs(Math.sin(i * .9) * Math.cos(i * .31))).toFixed(1)}m0 ${(8 + 24 * Math.abs(Math.sin(i * .9) * Math.cos(i * .31))).toFixed(1)}v${-(4 + 12 * Math.abs(Math.sin(i * .9) * Math.cos(i * .31))).toFixed(1)}m4 0`)}" stroke="${B}" stroke-width="2" fill="none"/><g class="corre"><path d="M40 28v124" stroke="${P}" stroke-width="3"/><path d="M31 20h18v9l-9 9-9-9z" fill="${P}"/></g>`],
// 6 telas empilhadas
[B, `${[[C, 0], [A, 1], [P, 2]].map(([c, i]) => `<g class="sobe" style="--d:${i * .2}s"><g transform="translate(${84 + i * 38} ${24 + i * 12})"><rect width="76" height="120" rx="9" fill="${c}"/><rect x="9" y="12" width="58" height="34" fill="${B}" opacity=".9"/><path d="M9 58h48M9 70h36" stroke="${B}" stroke-width="5"/><rect x="9" y="90" width="58" height="16" rx="8" fill="${B}"/></g></g>`).join('')}<path class="toque" d="M232 128l22 9-9 4-4 9z" fill="${A}" stroke="${B}" stroke-width="2"/>`],
// 7 navegador e código
[P, `<rect x="42" y="24" width="236" height="132" rx="8" fill="${A}"/><rect x="42" y="44" width="236" height="112" fill="${B}"/><circle cx="55" cy="34" r="3.5" fill="${B}"/><circle cx="67" cy="34" r="3.5" fill="${B}"/><path d="M56 62l-9 9 9 9" fill="none"/>${[[60, 60, 70, P], [76, 76, 96, A], [92, 92, 62, C], [92, 108, 110, P], [76, 124, 48, A], [60, 140, 40, P]].map(([x, y, w, c], i) => `<path class="traco" pathLength="1" style="--d:${i * .22}s" d="M${x} ${y}h${w}" stroke="${c}" stroke-width="7"/>`).join('')}<rect class="cursor" x="236" y="133" width="4" height="14" fill="${A}"/>`],
// 8 ondas de contexto
[A, `${seq(5, i => `<circle class="onda" style="--d:${i * .5}s" cx="160" cy="90" r="${26 + i * 22}" fill="none" stroke="${B}" stroke-width="2"/>`)}<rect x="104" y="70" width="112" height="40" rx="8" fill="${P}"/><path d="M118 90h48" stroke="${B}" stroke-width="6"/><rect class="cursor" x="174" y="80" width="5" height="20" fill="${C}"/>`],
// 9 megafone
[B, `<g class="treme"><path d="M66 72l84-38v112L66 108z" fill="${A}"/><rect x="44" y="70" width="26" height="40" rx="6" fill="${P}"/><path d="M74 110l10 38h20l-9-29z" fill="${P}"/></g>${seq(4, i => `<path class="onda2" style="--d:${i * .22}s" d="M${170 + i * 26} ${66 - i * 13}q${18 + i * 6} ${24 + i * 13} 0 ${48 + i * 26}" fill="none" stroke="${i % 2 ? P : A}" stroke-width="8"/>`)}`],
// 10 barras e linha
[P, `${[34, 52, 44, 76, 66, 98, 118].map((h, i) => `<rect class="cresce" style="--d:${i * .1}s" x="${40 + i * 35}" y="${152 - h}" width="24" height="${h}" fill="${i === 6 ? B : A}"/>`).join('')}<path class="traco" pathLength="1" style="--d:.7s" d="M52 110L87 92l35 8 35-34 35 9 35-34 35-20" fill="none" stroke="${C}" stroke-width="4"/><path d="M28 152h264" stroke="${B}" stroke-width="2"/>`],
// 11 conversa
[A, `<g class="vai"><path d="M40 32h136a10 10 0 0 1 10 10v44a10 10 0 0 1-10 10H78l-22 20V96H40a10 10 0 0 1-10-10V42a10 10 0 0 1 10-10z" fill="${B}"/><path d="M50 54h104M50 72h66" stroke="${A}" stroke-width="7"/></g><g class="vem" style="--d:.4s"><path d="M150 84h128a10 10 0 0 1 10 10v40a10 10 0 0 1-10 10h-14v18l-20-18h-94a10 10 0 0 1-10-10V94a10 10 0 0 1 10-10z" fill="${P}"/>${[0, 1, 2].map(i => `<circle class="pulsa" style="--d:${i * .2}s" cx="${190 + i * 24}" cy="114" r="7" fill="${B}"/>`).join('')}</g>`],
// 12 moedas e folha
[B, `<g class="sobe"><rect x="176" y="22" width="96" height="136" fill="${P}"/><path d="M190 44h68M190 62h68M190 80h44" stroke="${B}" stroke-width="5"/><path class="traco" pathLength="1" style="--d:.9s" d="M192 128c12-22 14 14 24-4s12 10 34-4" fill="none" stroke="${C}" stroke-width="4"/></g>${[4, 7, 5].map((n, k) => seq(n, i => `<g class="cai" style="--d:${(k * 3 + i) * .07}s"><rect x="${36 + k * 44}" y="${144 - i * 13}" width="38" height="11" rx="5" fill="${i % 2 ? C : A}"/></g>`)).join('')}`],
// 13 rua iluminada
[P, `${[[10, 70, 46], [56, 44, 40], [96, 84, 52], [148, 30, 44], [192, 62, 50], [242, 48, 38], [280, 78, 40]].map(([x, y, w], i) => `<rect x="${x}" y="${y}" width="${w - 3}" height="${180 - y}" fill="${i % 3 === 1 ? B : i % 2 ? M : A}"/>${seq(Math.floor((150 - y) / 22), r => `<rect class="pisca" style="--d:${(i * .3 + r * .4).toFixed(1)}s" x="${x + 7}" y="${y + 10 + r * 22}" width="10" height="11" fill="${i % 3 === 1 ? A : B}"/><rect class="pisca" style="--d:${(i * .2 + r * .7).toFixed(1)}s" x="${x + w - 20}" y="${y + 10 + r * 22}" width="10" height="11" fill="${i % 3 === 1 ? P : B}"/>`)}`).join('')}<circle cx="284" cy="30" r="14" fill="${B}"/>`]
];
window.capa = (s, viva = false, extra = '') => `<svg class="capa ${viva ? 'viva' : ''}" viewBox="0 0 320 180" preserveAspectRatio="xMidYMid slice" aria-hidden="true" ${extra}><rect width="320" height="180" fill="${D[s][0]}"/>${D[s][1]}</svg>`;
window.capaFundo = s => D[s][0];

// A rua da página inicial: 13 lojas, uma por temporada. As janelas acendem conforme as aulas concluídas.
window.rua = prog => {
  const L = [[0, 0, 74], [74, 14, 62], [136, -6, 78], [214, 10, 66], [280, -2, 80], [18, 96, 70], [88, 84, 64], [152, 100, 76], [228, 88, 60], [288, 98, 72], [0, 190, 112], [112, 180, 122], [234, 188, 126]];
  const corpo = L.map(([x, y0, w], i) => {
    const s = i + 1, p = prog[s] || 0, chao = i < 5 ? 142 : i < 10 ? 238 : 350, y = 58 + y0, h = chao - y, cor = [A, M, '#0f2275'][(i * 2 + (i > 4 ? 1 : 0)) % 3];
    const cols = Math.max(2, Math.floor((w - 12) / 18)), rows = Math.max(1, Math.floor((h - 46) / 20)), n = cols * rows, ac = Math.round(p * n);
    const gap = (w - cols * 11) / (cols + 1);
    let jan = '';
    for (let k = 0; k < n; k++) jan += `<rect x="${(x + gap + (k % cols) * (11 + gap)).toFixed(1)}" y="${y + 9 + Math.floor(k / cols) * 20}" width="11" height="12" fill="${k < ac ? '#fff' : P}" ${k < ac ? '' : 'opacity=".55"'}/>`;
    const pt = chao - 30, on = p >= 1;
    return `<a href="#t${s}" aria-label="Temporada ${s}: ${TEMPS[s].t}, ${Math.round(p * 100)}% concluída"><rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${cor}"/><rect x="${x}" y="${y}" width="${w}" height="3" fill="${C}" opacity=".5"/>${jan}
<rect x="${x + 5}" y="${pt}" width="${w - 10}" height="30" fill="${on ? '#fff' : P}"/>${Array.from({ length: Math.floor((w - 6) / 10) }, (_, k) => `<path d="M${x + 3 + k * 10} ${pt - 4}h10v7a5 5 0 0 1-10 0z" fill="${k % 2 ? C : '#fff'}"/>`).join('')}<text x="${x + w / 2}" y="${pt + 23}" text-anchor="middle" fill="${on ? A : '#fff'}" font-size="15" font-weight="800">${s}</text></a>`;
  });
  return `<svg class="rua" viewBox="0 0 360 366" role="group" aria-label="Rua com 13 lojas, uma por temporada">
<circle cx="306" cy="26" r="13" fill="#fff"/>${[[30, 20], [92, 36], [150, 14], [214, 30], [258, 12], [342, 44], [60, 46]].map(([x, y], i) => `<circle class="pisca" style="--d:${i * .6}s" cx="${x}" cy="${y}" r="1.3" fill="#fff"/>`).join('')}
${corpo.slice(0, 5).join('')}<rect y="142" width="360" height="4" fill="${P}"/>${corpo.slice(5, 10).join('')}<rect y="238" width="360" height="4" fill="${P}"/>${corpo.slice(10).join('')}<rect y="350" width="360" height="16" fill="${C}"/><path d="M8 358h344" stroke="#fff" stroke-width="2" stroke-dasharray="14 10"/></svg>`;
};
}
