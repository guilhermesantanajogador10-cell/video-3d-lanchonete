# referências com o Kokoro: vozes brasileiras sintéticas, som limpo
import os, soundfile as sf
from comum import S
from kokoro_onnx import Kokoro
os.makedirs(S + "ref3", exist_ok=True)
R2 = "Bom dia, gente! De repente o cliente pede um site de presente, e a gente entende que é urgente. Antigamente isso era difícil. Hoje o atendimento é diferente, é de verdade, para todo tipo de gente."
R1 = "Oi, tudo bem? Hoje a gente vai conversar com calma sobre um assunto que parece difícil, mas que fica simples quando alguém explica do jeito certo. Pega um café e vem comigo."
k = Kokoro(S + "kok/kokoro-v1.0.onnx", S + "kok/voices-v1.0.bin")
for v in ("pf_dora", "pm_alex", "pm_santa"):
    for n, t in (("a", R1), ("b", R2)):
        x, sr = k.create(t.replace("site", "sáite"), voice=v, speed=1.0, lang="pt-br"); sf.write(f"{S}ref3/{v}_{n}.wav", x, sr); print(v, n, len(x) / sr)
