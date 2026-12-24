# escolhe a melhor tomada de cada frase: texto certo, ritmo normal, sotaque. escolhe.py qwen chat vox
import sys, glob, re, difflib, os, json
import librosa, numpy as np, soundfile as sf
from comum import *
from sotaque import fon
from faster_whisper import WhisperModel
W = WhisperModel("Systran/faster-whisper-large-v3", device="cpu", compute_type="int8", cpu_threads=4)
def lim(t):
    t = t.lower()
    for a, b in (("agá tê eme éle", "html"), ("cê ésse ésse", "css"), ("java script", "javascript"), ("c-s-s", "css"), ("pra ", "para ")): t = t.replace(a, b)
    return re.sub(r"[^\wà-ú ]", "", t).split()
for eng in sys.argv[1:]:
    for g in "fm":
        ps = []; tot = 0
        for k, tx in enumerate(FALAS):
            best = None
            for f in sorted(glob.glob(f"{S}tk/{eng}_{g}_{k}_*.wav")):
                x, _ = librosa.load(f, sr=16000)
                s, _i = W.transcribe(x, language="pt", beam_size=1, word_timestamps=True)
                ws = [w for q in s for w in (q.words or [])]; t = "".join(w.word for w in ws)
                r = difflib.SequenceMatcher(None, lim(tx), lim(t)).ratio(); fim = ws[-1].end if ws else 0
                x = x[:int((fim + .35) * 16000)]; y, _t = librosa.effects.trim(x, top_db=38); d = len(y) / 16000
                sobra = _t[1] / 16000 - fim; v = len(tx) / d
                _, n, p = fon(x)
                nota = 6 * r + min(p, 3) * .6 - max(0, sobra - .5) * .3 - max(0, 11 - v) * .5 - max(0, v - 18) * .4 - max(0, _t[0] / 16000 - .5)
                print(f"  {eng}_{g}_{k} {f[-5]} texto {r:.2f} sotaque {p:.1f} ritmo {v:.1f} sobra {sobra:.2f} nota {nota:.2f}", t[:110] if r < 1 else "", flush=True)
                if best is None or nota > best[0]: best = (nota, f, fim)
            print("->", best[1][-14:]); x, sr = sf.read(best[1]); n = min(len(x), int((best[2] + .35) * sr)); x = x[:n].copy(); q = int(.12 * sr); x[-q:] *= np.linspace(1, 0, q); ps.append(x)
        grava(f"final_{eng}_{g}", ps, sr, {"seg": 0})
