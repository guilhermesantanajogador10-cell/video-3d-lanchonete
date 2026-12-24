import glob, os
os.environ.setdefault("TQDM_DISABLE", "1")
import torch
from pathlib import Path
from comum import *
from safetensors.torch import load_file
from chatterbox.mtl_tts import *
H = (os.environ.get("HF_HUB_CACHE") or str(Path.home() / ".cache/huggingface/hub")) + "/"
REF_SEG = 5  # segundos da referência usados na etapa final: metade do padrão, mais rápido
BF = os.environ.get("BF", "1") == "1"
def carrega():
    P = Path(glob.glob(H + "models--ResembleAI--Chatterbox-Multilingual-pt-br/snapshots/*")[0]); B = Path(glob.glob(H + "models--ResembleAI--chatterbox/snapshots/*")[0])
    ve = VoiceEncoder(); ve.load_state_dict(torch.load(B / "ve.pt", map_location="cpu", weights_only=True)); ve.eval()
    st = load_file(P / "t3_pt_br.safetensors"); c = T3Config.multilingual(); c.text_tokens_dict_size = st["text_emb.weight"].shape[0]
    t3 = T3(c); t3.load_state_dict(st); del st; t3.eval()
    s3 = S3Gen(); s3.load_state_dict(load_file(P / "s3gen_v3.safetensors"), strict=False); s3.eval()
    def bf(f):
        def g(*a, **k):
            with torch.autocast("cpu", torch.bfloat16, enabled=BF): r = f(*a, **k)
            return tuple(x.float() if torch.is_tensor(x) and x.is_floating_point() else x for x in r) if isinstance(r, tuple) else r.float() if r.is_floating_point() else r
        return g
    if BF: t3.tfmr.to(torch.bfloat16)  # evita converter os pesos a cada passo
    ChatterboxMultilingualTTS.DEC_COND_LEN = REF_SEG * S3GEN_SR
    t3.inference = bf(t3.inference); s3.flow_inference = bf(s3.flow_inference)
    return ChatterboxMultilingualTTS(t3, s3, ve, MTLTokenizer(str(P / "grapheme_mtl_merged_expanded_v1.json")), "cpu")
def voz(m, r, e=.5): m.prepare_conditionals(S + "ref/" + r, exaggeration=e)
def fala(m, x, s, temp=.7, cfg=.5):
    # a biblioteca pendura ganchos novos a cada frase e não tira: sem isto a gravação longa vai ficando lenta
    for c in m.t3.tfmr.layers: c.self_attn._forward_hooks.clear()
    torch.manual_seed(s)
    return m.generate(x, "pt", exaggeration=.5, cfg_weight=cfg, temperature=temp).float().numpy().squeeze()
