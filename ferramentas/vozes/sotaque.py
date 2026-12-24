# mede sotaque brasileiro: quantos "tchi/dji" aparecem. sotaque.py arquivos.wav
import os, sys, re, json
import librosa, numpy as np, torch
from huggingface_hub import hf_hub_download
from transformers import Wav2Vec2ForCTC, Wav2Vec2FeatureExtractor
R = "facebook/wav2vec2-lv-60-espeak-cv-ft"
voc = {v: k for k, v in json.load(open(hf_hub_download(R, "vocab.json"))).items()}
fe = Wav2Vec2FeatureExtractor(sampling_rate=16000); ph = Wav2Vec2ForCTC.from_pretrained(R).eval()
ch = [i for i, k in voc.items() if k.startswith(("tʃ", "dʒ", "tɕ", "dʑ"))]; tt = [i for i, k in voc.items() if k in ("t", "d", "tʰ", "ð")]
def fon(x):
    fs = []; p = 0.
    with torch.inference_mode():
        for a in range(0, len(x), 160000):
            y = x[a:a + 160000]
            if len(y) < 4000: continue
            L = ph(fe(y, sampling_rate=16000, return_tensors="pt").input_values).logits[0].softmax(-1)
            i = L.argmax(-1).tolist(); fs += [voc[k] for n, k in enumerate(i) if k > 3 and (n == 0 or i[n - 1] != k)]
            c = L[:, ch].sum(-1).numpy(); p += float(sum(c[k] for k in range(1, len(c) - 1) if c[k] >= c[k - 1] and c[k] > c[k + 1]))
    s = "".join(fs)
    return s, len(re.findall("tʃ|dʒ|tɕ|dʑ", s)), p
if __name__ == "__main__":
    for f in sys.argv[1:]:
        x, _ = librosa.load(f, sr=16000); s, n, p = fon(x)
        f0 = librosa.yin(x, fmin=65, fmax=400, sr=16000)
        print(os.path.basename(f), "%.1fs" % (len(x) / 16000), "tchi/dji:", n, "força %.1f" % p, "tom %.0f" % np.median(f0), s, flush=True)
