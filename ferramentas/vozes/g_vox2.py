# uso: g_vox.py f.wav m.wav
import torch, time, sys
from comum import *; from refk_txt import R2
from voxcpm import VoxCPM
torch.set_num_threads(4)
m = VoxCPM.from_pretrained("openbmb/VoxCPM2", load_denoiser=False, optimize=False, device="cpu")
sr = m.tts_model.sample_rate
for g, r in zip("fm", sys.argv[1:3]):
    torch.manual_seed(7); ps = []; t = time.time(); r = S + r
    for x in FALAS:
        ps.append(m.generate(text=x, prompt_wav_path=r, prompt_text=R2, reference_wav_path=r, cfg_value=2.0, inference_timesteps=10))
    grava(f"vk_{g}", ps, sr, {"seg": time.time() - t})
