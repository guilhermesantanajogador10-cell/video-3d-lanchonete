import json, subprocess, os, shutil, soundfile as sf
from comum import S
from mede import frases
P = S + "pag/"
def mp3(src, dst, k, extra=[]):
    subprocess.run(["ffmpeg", "-v", "error", "-y", *extra, "-i", src, "-af", "loudnorm=I=-17:TP=-1.5:LRA=11", "-ar", "24000", "-ac", "1", "-b:a", k, dst], check=True)
    return round(float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", dst], capture_output=True, text=True).stdout), 2)
t0 = json.load(open("/home/user/video-3d-lanchonete/academy/dados/voz.json"))["h4-7"]["t"][2:8]
b = 8.90; v = [{"id": "hoje", "g": "Mulher", "a": "hoje.mp3", "hoje": 1, "t": [[max(0, round(x - b, 2)), round(y - b, 2)] for x, y in t0]}]
subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "8.90", "-to", "35.80", "-i", "/home/user/video-3d-lanchonete/academy/voz/h4-7.mp3", "-c:a", "copy", P + "hoje.mp3"], check=True)
v[0]["dur"] = 26.9
def conserta():
    import numpy as np
    from comum import PAUSAS
    for g, k, t in (("f", 2, ESC[0]), ("m", 0, ESC[1])):
        fr, x, sr = frases(f"{S}out/vk_{g}.wav"); y, _ = sf.read(f"{S}tk/vox_{g}_{k}_{t}.wav"); q = np.where(np.abs(y) > .01 * np.abs(y).max())[0]; y = y[max(0, q[0] - 1500):q[-1] + 5000]
        z = []
        for i, (a, c) in enumerate(fr): z += [y if i == k else x[int(a * sr):int(c * sr)], np.zeros(int(PAUSAS[i] * sr))]
        sf.write(f"{S}out/vz_{g}.wav", np.concatenate(z), sr)
import sys; ESC = [int(v) for v in sys.argv[1:3]]; conserta()
def par(e):
    r = []
    for g, n in (("f", "Mulher"), ("m", "Homem")):
        fr, _, _ = frases((f"{S}out/vz_{g}.wav" if e == "vox" else f"{S}out/final_{e}_{g}.wav")); assert len(fr) == 6, (e, g, len(fr))
        r.append({"id": e + g, "g": n, "a": f"{e}_{g}.mp3", "dur": mp3((f"{S}out/vz_{g}.wav" if e == "vox" else f"{S}out/final_{e}_{g}.wav"), f"{P}{e}_{g}.mp3", "64k"), "t": [[round(a, 2), round(c + .25, 2)] for a, c in fr]})
    return r
D = [
 {"n": "Qwen3-TTS", "d": "Licença Apache 2.0: livre, inclusive para uso comercial. Foi a mais estável: em 60 gravações, só trocou ou pulou uma palavrinha em algumas. O sotaque brasileiro ficou bem marcado no homem e mais leve na mulher.", "v": par("qwen"), "h": 20, "ht": "Cerca de 20 horas"},
 {"c": "Chatterbox", "n": "Chatterbox português do Brasil", "d": "Licença MIT: livre, inclusive para uso comercial. Fala mais devagar e às vezes faz pausa fora de lugar. Em cerca de 1 a cada 3 gravações sobrou som ou trocou palavra, então é preciso repetir e conferir. Põe uma marca inaudível que identifica voz de computador.", "v": par("chat"), "h": 65, "ht": "Cerca de 65 horas"},
 {"n": "VoxCPM2", "d": "Licença Apache 2.0: livre, inclusive para uso comercial. O homem teve o sotaque brasileiro mais marcado na medição. Engoliu a última palavra em 2 de 12 gravações, que refiz. É o mais lento para gravar.", "v": par("vox"), "h": 115, "ht": "Cerca de 115 horas"},
 {"c": "Voz de hoje", "n": "Voz de hoje, para comparar", "d": "Kokoro em 32 kbps, como está na escola agora. As vozes novas estão em 64 kbps.", "v": v},
]
F = ["Um cliente pede um site. Você pensa logo no programa que sabe usar. Cuidado.", "A pergunta não é o que eu sei fazer. É o que esse negócio consegue manter depois que eu for embora.", "Começo só com o HTML. É feio, mas dá para ler. O conteúdo está todo aqui.", "Ligo o CSS. Mesmas palavras, outra aparência.", "Toco no botão e nada acontece. Aparência não é comportamento.", "Com o JavaScript, o toque adiciona o pedido."]
s = open(S + "pag/index.html").read() if not os.path.exists(S + "base.html") else open(S + "base.html").read()
if not os.path.exists(S + "base.html"): open(S + "base.html", "w").write(s)
nota = "As horas são de computador ligado, sem custo, já contando a conferência e as repetições. São estimativas feitas a partir deste trecho. Todas as vozes são sintéticas: nenhuma copia uma pessoa real."
s = s.replace("/*DADOS*/[]", json.dumps(D, ensure_ascii=False)).replace("/*FALAS*/[]", json.dumps(F, ensure_ascii=False)).replace("/*NOTA*/''", json.dumps(nota, ensure_ascii=False))
open(P + "index.html", "w").write(s)
