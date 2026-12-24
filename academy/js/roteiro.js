// Transforma uma aula em roteiro de vídeo: lista de cenas { v: visual, a: dados, f: [falas], z: 'm' para a segunda voz, cap: capítulo }.
// O mesmo arquivo roda no navegador e em ferramentas/falas.js, que prepara a narração. Mudou aqui, gere a voz de novo.
{
const ent = { '&lt;': '<', '&gt;': '>', '&amp;': '&', '&quot;': '"', '&nbsp;': ' ', '&#39;': "'" };
const limpa = h => String(h).replace(/<br\s*\/?>/g, '. ').replace(/<[^>]+>/g, '').replace(/&[#\w]+;/g, e => ent[e] || ' ').replace(/[\u{1F000}-\u{1FFFF}\u2600-\u27BF\uFE0F]/gu, '').replace(/\s*:?\s*https?:\/\/[^\s)]+/g, '').replace(/\s*\((?:ver |veja )?(?:n?as? )?(?:Aulas?|Módulos?|M[óo]d\.)[^)]*\)/gi, '').replace(/\s*\(link acima\)/g, '').replace(/\s*→\s*/g, ', ').replace(/\s+([,.;:])/g, '$1').replace(/([?!.]),/g, '$1').replace(/\s+/g, ' ').trim();
const frases = window.frases = t => { const r = []; for (let f of limpa(t).split(/(?<=[.!?…]["”)]?)\s+(?=["“(]?[A-ZÀ-Ú0-9])/)) { f = f.trim(); if (!/[a-zà-ú0-9]/i.test(f)) continue; if (f.length > 230) { let b = ''; for (const p of f.split(/(?<=[;:,])\s+/)) { if ((b + p).length > 190 && b) { r.push(b.trim()); b = ''; } b += p + ' '; } if (b.trim()) r.push(b.trim()); } else r.push(f); } return r; };
const curto = (h, n = 9) => { const b = h.match(/^\s*(?:<\w+>)?\s*<(?:b|strong)>(.*?)<\/(?:b|strong)>/); const t = limpa(b ? b[1] : h).replace(/[:.]$/, ''); const w = t.split(' '); if (w.length <= n) return t; const c = t.match(/^(.{14,72}?)(?:[.,;:]\s|\s\()/); return c && c[1].split(' ').length <= n + 4 ? c[1] : w.slice(0, n).join(' ').replace(/\s+(?:a|o|e|de|da|do|em|na|no|para|com|que|um|uma|ou)$/i, '') + '…'; };
const min = t => { t = limpa(t); return /^[A-ZÀ-Ú]{2}/.test(t) ? t : t[0].toLowerCase() + t.slice(1); };
const chaves = h => [...String(h).matchAll(/<(?:b|strong)>(.*?)<\/(?:b|strong)>/g)].map(m => limpa(m[1]).replace(/[:.]$/, ''));
const itens = h => [...String(h).matchAll(/<li>([\s\S]*?)<\/li>/g)].map(m => m[1]);
const ponto = t => /[.!?…]["”)]?$/.test(t) ? t : t.replace(/[:;,]$/, '') + '.';

// Blocos de HTML em cenas
const blocos = (h, cap) => { const r = []; let tit = '';
  for (const m of String(h).matchAll(/<(p|ul|ol|pre|h3|h4|div|blockquote)\b([^>]*)>([\s\S]*?)<\/\1>/g)) { const [, tag, at, x] = m;
    if (/nota|rola/.test(at)) { if (/rola/.test(at)) r.push({ v: 'fala', a: { t: tit }, f: ['A tabela completa deste ponto está no material da aula.'], cap }); continue; }
    if (tag === 'h3' || tag === 'h4') { tit = limpa(x); continue; }
    if (tag === 'pre') { r.push({ v: 'cod', a: { c: x.replace(/<[^>]+>/g, '').replace(/&[#\w]+;/g, e => ent[e] || ' ').trim(), t: tit }, f: ['Observe este trecho na tela. Ele também está no material da aula.'], cap }); continue; }
    if (tag === 'ul' || tag === 'ol') { const li = itens(x); for (let i = 0; i < li.length; i += 6) { const g = li.slice(i, i + 6); r.push({ v: 'lista', a: { t: tit, i: g.map(y => curto(y)) }, f: g.map(y => ponto(limpa(y))), cap }); } tit = ''; continue; }
    const t1 = x.match(/^\s*<(?:b|strong)>([^<]{4,90})<\/(?:b|strong)>\s*(?:\n|<br)/); if (t1) tit = limpa(t1[1]);
    const corpo = t1 ? x.replace(t1[0], '') : x, f = frases(corpo.replace(/\n/g, ' ')); if (f.length) r.push({ v: 'fala', a: { t: tit, k: chaves(corpo) }, f: t1 ? [ponto(tit), ...f] : f, cap });
    if (!t1) tit = ''; }
  if (!r.length && limpa(h)) r.push({ v: 'fala', a: {}, f: frases(h), cap });
  return r; };

window.compilar = (a, s, ep) => {
  const D = window.DEMOS, T = window.TEMPS[s], p = a.p || {}, r = [], add = (v, d, f, cap, z) => { f = f.filter(Boolean); if (f.length || v === 'pausa') r.push({ v, a: d, f, cap, z }); };
  add('capa', { s, ep, t: a.t }, [`Temporada ${s}, ${min(T.t)}. Episódio ${ep}.`, ponto(a.t)], 'Abertura');
  if (a.cenas) r.push(...a.cenas.map(c => c.v === 'tour' ? { v: 'demo', a: { id: c.id }, f: D[c.id].tour.map(t => t[0]), cap: c.cap } : c));
  else {
    const pq = a.pq || p.porque; if (pq) add('fala', { k: chaves(pq) }, frases(pq), 'Abertura');
    const ob = limpa(a.obj || p.obj || ''); if (ob) add('tit', { t: 'Neste episódio', d: ob }, ['Neste episódio, você vai ' + min(ob)], 'Abertura');
    r.push(...blocos(a.exp || p.explica || '', 'Explicação'));
  }
  const d = D[a.demo], jaTem = a.cenas?.some(c => c.v === 'tour' || (c.v === 'demo'));
  if (d && !jaTem) add('demo', { id: a.demo }, d.tour.map(t => t[0]), 'Demonstração');
  if (d) add('pausa', { tipo: 'lab', id: a.demo }, ['Agora é com você. Mexa na mesma tela que acabei de usar. Quando terminar, toque em continuar.'], 'Sua vez');
  if (a.exemplos) add('lista', { t: 'Na prática', i: a.exemplos.map(x => curto(x, 11)) }, a.exemplos.map(x => ponto(limpa(x))), 'Exemplos', 'm'); else if (p.exemplo) r.push(...blocos(p.exemplo, 'Exemplos').map(c => ({ ...c, z: 'm' })));
  if (a.errado) add('comp', { e: limpa(a.errado), c: limpa(a.certo), p: limpa(a.porq) }, ['Compare. Este é o caminho que dá problema.', 'E este é o caminho profissional.', limpa(a.porq)], 'Certo e errado'); else if (p.erro) r.push(...blocos(p.erro, 'Certo e errado'));
  const ps = a.passos || itens(p.passos || ''); for (let i = 0; i < ps.length; i += 5) { const g = ps.slice(i, i + 5); add('passos', { t: 'Passo a passo', n: i, i: g.map(x => curto(x, 12)) }, g.map((x, k) => (i + k ? '' : 'Faça assim. ') + ponto(limpa(x))), 'Passo a passo'); }
  if (a.acomp) add('pausa', { tipo: 'ex' }, ['Hora do exercício. ' + ponto(limpa(a.acomp.enun)) + ' Eu corrijo com você logo depois.'], 'Exercício');
  const com = a.com || T.mods[a.m]?.[0]; if (com) add('fala', { t: 'No trabalho' }, frases(com), 'No trabalho', 'm');
  if (a.resumo) add('lista', { t: 'Para guardar', i: a.resumo.map(x => limpa(x).replace(/\.$/, '')) }, a.resumo.map(limpa), 'Resumo');
  add('capa', { s, ep, t: 'Agora pratique', fim: 1 }, [a.nova ? 'Faça o desafio e depois a avaliação. É assim que esta aula vira habilidade.' : 'Faça a prática e depois a avaliação. É assim que esta aula vira habilidade.'], 'Final');
  return r;
};
window.assinatura = r => { let h = 5381; for (const c of r) for (const f of c.f) for (const x of (c.z || '') + f) h = (h * 33 ^ x.codePointAt(0)) >>> 0; return h.toString(36); };
}
