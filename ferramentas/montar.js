// Junta as aulas novas (ferramentas/conteudo) às herdadas (ferramentas/base) e gera academy/dados e docs/MATRIZ.md.
// Uso: node ferramentas/montar.js
const fs = require('fs'), path = require('path');
const raiz = path.join(__dirname, '..');
global.window = {};
for (const f of ['ferramentas/conteudo/novas1.js', 'ferramentas/conteudo/novas2.js', 'ferramentas/conteudo/roteiros.js', 'academy/js/escola.js'])
  (0, eval)(fs.readFileSync(path.join(raiz, f), 'utf8'));
const { NOVAS, TEMPS, REFS, DIR } = window;
const indice = [], prompts = [], linhas = [];
const usados = new Set();
// "Aula 9.2" e "Módulo 9" são números dos cursos antigos: viram o título da aula e a temporada de hoje.
const onde = {}; for (let s = 1; s <= 13; s++) for (const a of JSON.parse(fs.readFileSync(path.join(raiz, `ferramentas/base/t${s}.json`), 'utf8'))) onde[a.id] = { s, t: a.t };
const renumera = (x, c, tx) => {
  if (typeof x === 'string') return x
    .replace(/(Módulo \d+, )?\b[Aa]ula (\d+)\.(\d+)\b/g, (m, _, a, b) => { const id = `${c}${a}-${b}`, o = onde[id]; return !o ? m : tx ? `aula “${o.t}”` : `aula <a href="#${id}">${o.t}</a>`; })
    .replace(/ \((\d+)\.(\d+)\)/g, (m, a, b) => onde[`${c}${a}-${b}`] ? '' : m)
    .replace(/\b([DdNn]?[OoAa]s? )?[Mm]ódulo (\d+)\b(?!\s*:)/g, (m, art, a) => { const o = c === 'v' && a === '2' ? { s: 3 } : onde[`${c}${a}-1`]; return o ? (/^d/i.test(art || '') ? 'da ' : /^n/i.test(art || '') ? 'na ' : art ? (/^[OA]/.test(art) ? 'A ' : 'a ') : '') + 'Temporada ' + o.s : m; });
  if (Array.isArray(x)) return x.map(y => renumera(y, c, tx));
  if (x && typeof x === 'object') return Object.fromEntries(Object.entries(x).map(([k, v]) => [k, ['id', 'm', 't', 'demo', 'org'].includes(k) ? v : renumera(v, c, tx || k === 'quiz' || k === 'prompts')]));
  return x;
};
fs.mkdirSync(path.join(raiz, 'academy/dados'), { recursive: true });
for (let s = 1; s <= 13; s++) {
  const base = JSON.parse(fs.readFileSync(path.join(raiz, `ferramentas/base/t${s}.json`), 'utf8'));
  const novas = NOVAS.filter(n => n.s === s).map(n => {
    const { s: _, quiz, ...r } = n;
    return { ...r, nova: 1, quiz: quiz.map(([q, o, c, p]) => ({ q, o, c, p })) };
  });
  const ordem = Object.keys(TEMPS[s].mods);
  const todas = [...base.map(a => renumera(a, a.id[0])), ...novas].map(a => DIR[a.id] ? { ...a, ...DIR[a.id] } : a);
  todas.forEach(a => delete DIR[a.id]);
  for (const a of todas) if (!ordem.includes(a.m)) throw Error(`módulo sem cadastro: T${s} ${a.m} (${a.id})`);
  todas.sort((a, b) => ordem.indexOf(a.m) - ordem.indexOf(b.m)); // estável: mantém a ordem dentro do módulo
  fs.writeFileSync(path.join(raiz, `academy/dados/t${s}.json`), '[\n' + todas.map(a => JSON.stringify(a)).join(',\n') + '\n]\n');
  todas.forEach(a => {
    if (usados.has(a.id)) throw Error('id repetido ' + a.id);
    usados.add(a.id);
    const min = a.min || Math.max(8, Math.round(JSON.stringify(a.p || a).length / 900) + 6);
    indice.push({ id: a.id, s, m: a.m, t: a.t, min, demo: a.demo, n: a.nova || 0, d: a.cenas ? 1 : 0 });
    (a.prompts || []).forEach(p => prompts.push({ a: a.id, s, t: a.t, p }));
    linhas.push(`| ${a.org || 'Aula nova'} | T${s} | ${a.m} | ${a.id} | ${a.t} |${a.nota ? ' ' + String(a.nota).replace(/<[^>]+>/g, '').replace(/\|/g, '/') : ''} |`);
  });
}
if (Object.keys(DIR).length) throw Error('roteiro sem aula: ' + Object.keys(DIR));
const linha = a => '[\n' + a.map(x => JSON.stringify(x)).join(',\n') + '\n]\n';
fs.writeFileSync(path.join(raiz, 'academy/dados/indice.json'), linha(indice));
fs.writeFileSync(path.join(raiz, 'academy/dados/prompts.json'), linha(prompts));
for (const p of window.CASOS_ETAPAS) for (const l of p[2]) if (!l.startsWith('lab-') && !usados.has(l)) throw Error('link quebrado em projeto: ' + l);
const nn = NOVAS.length, nb = indice.length - nn;
fs.writeFileSync(path.join(raiz, 'docs/MATRIZ.md'), `# Matriz: cursos originais → Guila Web Academy 2.0

Gerado por \`ferramentas/montar.js\`. Total: ${indice.length} aulas (${nb} herdadas e ${nn} novas).

Materiais recebidos: Curso v2 completo (76 aulas) e Super Curso em HTML (68 aulas). O índice é o começo do próprio Curso v2, então são dois cursos distintos. O curso v1 e as capturas de tela citados no pedido não chegaram.

## Assuntos repetidos nos dois cursos

As duas versões foram mantidas em sequência no mesmo módulo: o v2 traz o passo a passo, e o HTML traz a versão curta com critério de pronto. São eles: hierarquia, cor, tipografia, briefing, símbolo, manual, gancho e roteiro, corte, legenda, som, bio, prospecção, SPIN, objeções, proposta, preço, contrato e portfólio.

## Lacunas encontradas e aulas criadas

${TEMPS.map((t, s) => s ? `- **T${s} ${t.t}:** ${NOVAS.filter(n => n.s === s).map(n => n.t).join('; ')}` : '').filter(Boolean).join('\n')}

## Aula por aula

| Origem | Temporada | Módulo | Código | Aula | Correção aplicada |
|---|---|---|---|---|---|
${linhas.join('\n')}
`);
console.log(`ok: ${indice.length} aulas, ${prompts.length} prompts, ${REFS.length} referências`);
