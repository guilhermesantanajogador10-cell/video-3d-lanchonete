// Extrai as falas de cada aula para a narração. Uso: node ferramentas/falas.js > falas.json
const fs = require('fs'), path = require('path');
global.window = global;
const js = f => (0, eval)(fs.readFileSync(path.join(__dirname, '../academy/js', f), 'utf8'));
['escola.js', 'demos.js', 'labs.js', 'roteiro.js'].forEach(js);
const sai = [];
for (let s = 1; s <= 13; s++) {
  const aulas = JSON.parse(fs.readFileSync(path.join(__dirname, `../academy/dados/t${s}.json`), 'utf8'));
  aulas.forEach((a, i) => {
    const r = compilar(a, s, i + 1);
    sai.push({ id: a.id, s, h: assinatura(r), prio: a.cenas ? 0 : a.nova ? 1 : 2, falas: r.flatMap((c, ci) => c.f.map((t, k) => [t, c.z || 'f', k === c.f.length - 1 ? 1 : 0])) });
  });
}
process.stdout.write(JSON.stringify(sai));
