# duração de cada frase (pelos silêncios exatos entre elas) e maior pausa interna
import sys, numpy as np, soundfile as sf
from comum import *
def frases(f):
    x, sr = sf.read(f); z = x == 0; r = []; a = 0; i = 0
    ini = []
    while i < len(x):
        if z[i]:
            j = i
            while j < len(x) and z[j]: j += 1
            if j - i > .3 * sr: r.append((a / sr, i / sr)); a = j
            i = j
        else: i += 1
    return r, x, sr
if __name__ == "__main__":
    for f in sys.argv[1:]:
        r, x, sr = frases(f)
        print(f)
        for (a, b), t in zip(r, FALAS):
            y = x[int(a * sr):int(b * sr)]; h = int(.02 * sr); e = np.array([np.sqrt((y[k:k + h] ** 2).mean()) for k in range(0, len(y) - h, h)]); q = e < .04 * e.max(); m = c = 0
            for v in q: c = c + 1 if v else 0; m = max(m, c)
            print("  %.1fs  %.1f letras/s  pausa interna %.2fs" % (b - a, len(t) / (b - a), m * .02), t[:40])
