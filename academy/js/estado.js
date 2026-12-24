// Progresso do aluno: pares chave -> { v: valor, t: quando }. Guarda no aparelho e, dentro do Claude, na conta (documento privado).
// Chaves: a.<aula>, x.<campo de texto>, fav.<aula>, prova.<n>, proj.<id>.<etapa>, lab.<id>, sim.<perfil>, cfg.<ajuste>, ult, hist
window.G = (() => {
  const CH = 'gwa2'; let S = {}, tm, nuvem = null, sujo = false, ouvintes = [], sit = 'Salvo neste aparelho';
  try { S = JSON.parse(localStorage.getItem(CH)) || {}; } catch { }
  const local = () => { try { localStorage.setItem(CH, JSON.stringify(S)); return true; } catch { sit = 'Este navegador não deixou salvar. Copie seu código de progresso em Você.'; return false; } };
  const mescla = o => { let m = false; for (const [k, n] of Object.entries(o || {})) { if (!n || typeof n.t !== 'number') continue; const a = S[k]; if (!a || n.t > a.t) { if (a && k.startsWith('a.') && a.v.f && !n.v.f) n.v = { ...n.v, f: a.v.f, n: a.v.n }; S[k] = n; m = true; } } return m; };
  const parte = tx => JSON.stringify(Object.fromEntries(Object.entries(S).filter(([k]) => k.startsWith('x.') === tx)));
  const envia = async () => { if (!nuvem || !sujo) return; sujo = false; try { await puxa(); for (const [n, d] of Object.entries(nuvem)) await d.set({ json: parte(n === 'textos') }); sit = 'Salvo na sua conta e neste aparelho'; } catch { sujo = true; sit = 'Salvo neste aparelho. A cópia na conta será tentada de novo.'; setTimeout(envia, 30000); } avisa(); };
  const puxa = async () => { let m = false; for (const d of Object.values(nuvem)) { const s = await d.get(); if (s.metadata?.fromCache) throw Error('sem resposta da conta'); if (s.exists) m = mescla(JSON.parse(s.data().json)) || m; } if (m) local(); return m; };
  const avisa = () => ouvintes.forEach(f => f());
  const g = {
    get: (k, d) => S[k] ? S[k].v : d,
    set(k, v) { S[k] = { v, t: Date.now() }; sujo = true; local(); clearTimeout(tm); tm = setTimeout(envia, 2500); },
    txt: k => S['x.' + k]?.v || '',
    chaves: p => Object.keys(S).filter(k => k.startsWith(p)),
    log(t, id) { g.set('hist', [{ t, id, d: Date.now() }, ...g.get('hist', [])].slice(0, 80)); },
    exporta: () => JSON.stringify(S), importa(j) { const o = JSON.parse(j); if (typeof o !== 'object' || Array.isArray(o)) throw 0; const ok = Object.entries(o).filter(([, v]) => v && typeof v.t === 'number' && 'v' in v); if (!ok.length) throw 0; mescla(Object.fromEntries(ok)); sujo = true; local(); envia(); },
    situacao: () => sit, ouvir: f => ouvintes.push(f),
    async conecta() { try { if (!window.claude?.use) return; const db = await claude.use('db'), us = await claude.use('user'); if (!db || !us) return; const id = await us.id(); if (!id) return; nuvem = { estado: db.doc(`data/users/${id}/estado`), textos: db.doc(`data/users/${id}/textos`) }; const m = await puxa(); sit = 'Salvo na sua conta e neste aparelho'; if (Object.keys(S).length) sujo = true; envia(); if (m) ouvintes.forEach(f => f(true)); else avisa(); } catch { sit = 'Salvo neste aparelho'; } }
  };
  addEventListener('visibilitychange', () => document.hidden && envia());
  return g;
})();
