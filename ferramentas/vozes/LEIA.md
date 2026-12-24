# Teste de vozes (Etapa 1)

Página de comparação: `docs/vozes/index.html` (sirva a pasta com `python3 -m http.server`).

Trecho: aula `h4-7`, frases 3 a 8. Máquina do teste: 4 núcleos, 15 GB, sem placa de vídeo.

| Motor | Modelo | Licença | Segundos para gravar o trecho | Regravar 178 aulas (estimativa) |
|---|---|---|---|---|
| Qwen3-TTS | `Qwen/Qwen3-TTS-12Hz-1.7B-Base` | Apache 2.0 | 48, em lote de 12 frases | 20 h |
| Chatterbox pt-BR | `ResembleAI/Chatterbox-Multilingual-pt-br` | MIT | 138 | 65 h |
| VoxCPM2 | `openbmb/VoxCPM2` | Apache 2.0 | 290 | 115 h |

Conta: 550 minutos de hoje dividem em 1.231 trechos de 26,8 s, vezes o tempo do trecho, mais uma folga para conferir e repetir (Qwen 20%, Chatterbox 35%, VoxCPM2 15%).

## O que foi aprendido

- Sem uma boa referência, os três puxam para o português de Portugal ("cliente" sem o "tchi"). A saída foi usar como referência a voz sintética do Kokoro, que é brasileira: `ref_mulher.wav` (pf_dora) e `ref_homem.wav` (pm_santa). O texto delas está em `refk_txt.py`.
- O Chatterbox ainda precisa da escrita falada para algumas palavras (`abr` em `refk_txt.py`). O Qwen e o VoxCPM2 não.
- Siglas: "agá tê eme éle", "cê ésse ésse", "Java Script". O dicionário `DIZ` atual foi feito para o Kokoro e precisa de revisão para outro motor.
- O sotaque foi medido por um programa que reconhece fonemas (`sotaque.py`), e o texto por transcrição (`escolhe.py`). Falta o ouvido humano.
- VoxCPM2 precisa de `torch==2.8.0`. Se o Hugging Face falhar, use `HF_HUB_DISABLE_XET=1`.
- Os programas são de teste: a pasta de trabalho está na constante `S` de `comum.py`.

## Gravação com o Chatterbox pt-BR (`ferramentas/narrar_chat.py`)

- A voz feminina usa `ref_mulher.wav` e a masculina, `ref_homem.wav`.
- As grafias de `TROCA` foram escolhidas testando de 2 a 5 opções por palavra, com transcrição e fonemas. Exemplos: "uatsápi", "saitchi", "cuís" (quiz), "prômpiti", "chate gepetê".
- Número antes de palavra feminina vai por extenso ("uma pergunta"); senão o motor lê "um pergunta". Nomes de arquivo, versões e datas têm leitura própria.
- O transcritor roda em outro processo. No mesmo processo, a gravação fica cerca de 60% mais lenta.
- A biblioteca acumula ganchos a cada frase; `motor_chat.py` limpa antes de gravar.
- Usar 5 segundos da referência na etapa final, em vez de 10, deixa a gravação mais rápida. A semelhança com a referência caiu de 0,95 para 0,93 na frase longa do teste.

## Gravar tudo e retomar em outra máquina

`fila.py` grava as aulas que faltam na ordem das temporadas e religa o gravador se ele cair ou travar, com espera crescente e limite. `publica.py` envia cada aula pronta: só arquivos de narração, sem forçar. As aulas já enviadas não são refeitas; uma máquina nova perde só as frases da aula que estava no meio.

Precisa de Python 3.12, `uv`, Node, `ffprobe` (pacote ffmpeg), uns 8 GB de memória livre e 15 GB de disco. Na raiz do repositório, no ramo certo:

```bash
T=$HOME/narracao; mkdir -p "$T"
uv venv --python 3.12 "$T/vc"
uv pip install --python "$T/vc/bin/python" -r ferramentas/vozes/requisitos_chat.txt
export HF_HUB_DISABLE_XET=1
"$T/vc/bin/hf" download ResembleAI/Chatterbox-Multilingual-pt-br --revision b3952f18bc2eaa72b9bd7c17d2c4653bcad4770d t3_pt_br.safetensors s3gen_v3.safetensors grapheme_mtl_merged_expanded_v1.json
"$T/vc/bin/hf" download ResembleAI/chatterbox --revision 5bb1f6ee58e50c3b8d408bc82a6d3740c2db6e18 ve.pt
"$T/vc/bin/hf" download mobiuslabsgmbh/faster-whisper-large-v3-turbo
bash ferramentas/vozes/inicia.sh "$T/trab" "$T/vc/bin/python" "$(git branch --show-current)"
```

- O último comando pode ser repetido quando quiser: uma trava impede dois gravadores ao mesmo tempo. Se a máquina reiniciar, basta ele. O 4º argumento, opcional, é um arquivo com o texto do fim das mensagens de commit.
- Acompanhar: `fila.log`, `publica.log` e `grava.log` na pasta de trabalho. Frases a ouvir com atenção: `conferir.txt`.
- Parar: `pkill -TERM -f vozes/fila.py`. O publicador envia o que falta e sai sozinho.
- Se o texto de uma aula mudar, ela volta para a fila na próxima temporada processada.
- Se o remoto tiver conflito com a narração, o publicador avisa em `publica.log` e espera; ele não resolve sozinho.
