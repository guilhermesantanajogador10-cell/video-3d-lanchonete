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
