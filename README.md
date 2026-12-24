# Guila Web Academy 2.0

Escola digital em português: 13 temporadas, 178 episódios, 13 laboratórios, 6 projetos. Feita para celular.

- `academy/`: o site. HTML, CSS e JavaScript puros, sem instalação.
- `ferramentas/`: conteúdo-fonte e programas que montam as aulas e geram a narração.
- `docs/REGISTRO.md`: o que está pronto, em desenvolvimento e pendente.
- `docs/MATRIZ.md`: de onde veio cada aula.

## Abrir no computador

```
cd academy
python3 -m http.server 8000
```

Depois abra `http://localhost:8000`. Abrir o arquivo direto, com dois cliques, não funciona: o navegador bloqueia a leitura das aulas.

## Como são as videoaulas

Cada episódio é uma animação montada na tela, em sincronia com um arquivo de narração. Não é MP4. Isso permite parar a aula e mexer na mesma tela que a professora usa, mantém a imagem nítida em qualquer celular e gasta poucos dados.

A voz é o Kokoro-82M, um modelo aberto (licença Apache 2.0), gratuito, rodando em computador comum. Quando um episódio não tem narração gravada, o player usa a voz do aparelho. Se não houver voz em português, segue com legendas e animação, e avisa isso na tela.

## Mudar uma aula

1. Aulas herdadas: `ferramentas/base/tN.json`. Aulas novas: `ferramentas/conteudo/novas1.js` e `novas2.js`. Episódios com direção especial: `ferramentas/conteudo/roteiros.js`.
2. Monte: `node ferramentas/montar.js`. Ele para com erro se faltar módulo ou se um link quebrar.
3. Refaça a narração do que mudou:

```
python3 -m venv voz && voz/bin/pip install kokoro-onnx soundfile lameenc numpy
# baixe kokoro-v1.0.onnx e voices-v1.0.bin em github.com/thewh1teagle/kokoro-onnx (releases) para a pasta MODELO
node ferramentas/falas.js > falas.json
voz/bin/python ferramentas/narrar.py falas.json MODELO 4
```

Só os episódios com texto alterado são gerados de novo. A pronúncia de termos técnicos fica no dicionário `DIZ` de `narrar.py`.

## Desenhos animados das aulas

Na Temporada 1, as cenas que eram só texto têm um desenho que se move junto com a frase. São SVGs escritos no próprio código, sem biblioteca.

- `academy/js/pecas.js`: as peças (celular, pasta, loja, pessoa, balão) e o motor. O desenho é calculado a partir da frase e do ponto dela em que o áudio está, então pular para qualquer lugar mostra o estado certo. Com as animações desligadas, aparece o estado final.
- `academy/js/anima1.js`: o que acontece em cada cena de cada aula da Temporada 1. Para outra temporada, crie `animaN.js` e some o número em `COM_ANIMA`, no `video.js`.

Cada aula guarda em `h` o código do texto para o qual foi desenhada. Se o texto mudar, a aula volta a mostrar só a frase animada, sem erro. `node ferramentas/registro.js` avisa quando isso acontece: confira os desenhos e atualize o código.

## Privacidade

O repositório é público. Os cursos originais e `ferramentas/privado.json` têm dados pessoais e não entram aqui. O progresso do aluno fica no aparelho ou, dentro do Claude, na conta de quem usa.
