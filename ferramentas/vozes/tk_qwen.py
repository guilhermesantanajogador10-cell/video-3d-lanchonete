import glob, torch, time, os, soundfile as sf
from comum import *
from refk_txt import R2, abr
from qwen_tts import Qwen3TTSModel
torch.set_num_threads(4); os.makedirs(S + "tk", exist_ok=True)
m = Qwen3TTSModel.from_pretrained(glob.glob("/root/.cache/huggingface/hub/models--Qwen--Qwen3-TTS-12Hz-1.7B-Base/snapshots/*")[0], device_map="cpu", dtype=torch.bfloat16)
for g, r, n in (("f", "ref3/pf_dora_b.wav", 3), ("m", "ref3/pm_santa_b.wav", 2)):
    p = m.create_voice_clone_prompt(ref_audio=S + r, ref_text=R2)
    for b in range(n):
        torch.manual_seed(100 + b); t = time.time(); tx = FALAS + ([abr(x) for x in FALAS] if g == "f" and b else FALAS)
        w, sr = m.generate_voice_clone(text=tx, language=["Portuguese"] * 12, voice_clone_prompt=p, max_new_tokens=120)
        for k, x in enumerate(w): sf.write(f"{S}tk/qwen_{g}_{k % 6}_{b * 2 + k // 6}.wav", x, sr)
        print("TK qwen", g, b, round(time.time() - t), "s", flush=True)
