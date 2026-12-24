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
