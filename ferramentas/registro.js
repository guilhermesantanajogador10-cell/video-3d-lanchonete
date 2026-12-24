// Gera docs/REGISTRO.md com números reais. Uso: node ferramentas/registro.js
const fs = require('fs'), r = f => JSON.parse(fs.readFileSync(__dirname + '/../academy/dados/' + f)), I = r('indice.json'), V = r('voz.json');
global.window = {}; (0, eval)(fs.readFileSync(__dirname + '/../academy/js/escola.js', 'utf8'));
const seg = a => V[a.id]?.t ? V[a.id].t.at(-1)[1] : V[a.id] || 0, linhas = [];
for (let s = 1; s < 14; s++) { const l = I.filter(a => a.s === s), g = l.filter(a => V[a.id]); linhas.push(`| ${s} | ${window.TEMPS[s].t} | ${l.length} | ${l.filter(a => a.n).length} | ${g.length} | ${Math.round(g.reduce((n, a) => n + seg(a), 0) / 60)} min |`); }
const g = I.filter(a => V[a.id]).length, tot = Math.round(I.reduce((n, a) => n + seg(a), 0) / 60);
fs.writeFileSync(__dirname + '/../docs/REGISTRO.md', `# Registro das etapas

Atualizado por \`node ferramentas/registro.js\`.

| Etapa | Situação | Observação |
|---|---|---|
| 1. Unificar os cursos e fazer a matriz | Concluída | ${I.filter(a => !a.n).length} aulas herdadas e ${I.filter(a => a.n).length} novas. Leitura por amostras e por estrutura, não linha por linha |
| 2. Estrutura das 13 temporadas | Concluída | Módulos, episódios, avaliação e estudo de caso em todas |
| 3. Identidade visual e capas | Concluída | 13 capas animadas próprias e rua da página inicial |
| 4. Sistema de videoaulas | Concluída | Tocar, pausar, buscar, velocidade, legenda, tela cheia, capítulos, pausa para exercício, retomada |
| 5. Narração gravada | ${g === I.length ? 'Concluída' : 'Em desenvolvimento'} | ${g} de ${I.length} episódios, ${tot} minutos. ${g === I.length ? '' : 'Os demais usam a voz do aparelho'} |
| 6. Direção especial, cena a cena | Em desenvolvimento | ${I.filter(a => a.d).length} de ${I.length} episódios (o primeiro de cada temporada). Nos outros a cena é montada a partir do roteiro |
| 7. Laboratórios e simuladores | Concluída | 13 laboratórios e 41 demonstrações interativas |
| 8. Avaliação, recuperação e revisão | Concluída | Mínimo de 70%, outra explicação ao errar, revisão em 3, 7 e 21 dias |
| 9. Área do aluno | Concluída | Progresso, anotações, favoritos, busca, biblioteca, projetos, portfólio, conquistas |
| 10. Testes | Concluída para esta versão | Navegador automático em 360, 375 e 1280 px. Falta teste em celular real |

## Narração por temporada

| Nº | Temporada | Episódios | Novos | Narrados | Duração |
|---|---|---|---|---|---|
${linhas.join('\n')}

## Pendências

- Ouvir a narração com ouvido humano. Ela foi conferida por amostras, com um programa que transcreve fala.
- Gravação de tela de aplicativos reais (CapCut, Canva). Hoje a demonstração é uma simulação própria.
- Direção especial nos outros episódios.
- Assistir aos vídeos externos indicados. Só título e link foram conferidos.
- Aula em arquivo MP4.
- Os prints e as anotações citados no pedido não foram recebidos.
`);
console.log(g, 'narradas,', tot, 'min');
