import time, os, soundfile as sf
import motor_chat as M
from comum import *
from refk_txt import abr
import torch; torch.set_num_threads(4); os.makedirs(S + "tk", exist_ok=True)
m = M.carrega()
for g, r in (("f", "../ref3/pf_dora_b.wav"), ("m", "../ref3/pm_santa_b.wav")):
    M.voz(m, r)
    for s in range(3):
        t = time.time(); d = 0
        for k, x in enumerate(FALAS):
            y = M.fala(m, abr(x).replace("mantêr", "manter"), 200 + s, temp=.6); d += len(y) / m.sr
            sf.write(f"{S}tk/chat_{g}_{k}_{s}.wav", y, m.sr)
        print("TK chat", g, s, round(time.time() - t), "s, audio", round(d, 1), flush=True)
