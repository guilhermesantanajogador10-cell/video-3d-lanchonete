"""Gera a narração das aulas com o Kokoro (voz neural de código aberto, licença Apache 2.0, sem custo).

Preparar (uma vez):  pip install kokoro-onnx lameenc
                     baixe kokoro-v1.0.onnx e voices-v1.0.bin em github.com/thewh1teagle/kokoro-onnx (releases)
Usar:                node ferramentas/falas.js > falas.json
                     python ferramentas/narrar.py falas.json PASTA_DO_MODELO [processos] [prioridade máxima] [parte/total]
Só refaz as aulas cujo roteiro mudou. Prioridades: 0 abertura das temporadas, 1 aulas novas, 2 demais.
"""
import json, os, re, sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np

RAIZ = Path(__file__).resolve().parent.parent
VOZ = RAIZ / "academy/voz"
SR = 24000
# Como se fala. A legenda continua com a grafia certa.
DIZ = {
 "Claude Code": "Clôd Côud", "Claude": "Clôd", "ChatGPT": "Tchét gê pê tê", "Muse": "Miúz", "GitHub": "Guít Rãb", "Git": "Guít", "Vercel": "Vercél", "Supabase": "Supabêis",
 "JavaScript": "Djáva Script", "WordPress": "Uôrd Préss", "WhatsApp": "Uóts ép", "CapCut": "Quép Cât", "YouTube": "Iutúbi", "Google": "Gúgou", "iFood": "Ai Fúd", "Linktree": "Línqui Tri", "Drive": "Dráiv", "Facebook": "Fêis búqui",
 "HTML": "agá tê ême éle", "CSS": "cê ésse ésse", "HTTPS": "agá tê tê pê ésse", "SEO": "ésse é ó", "IAs": "i ás", "IA": "i á", "UX": "iú écs", "UI": "iú ái", "CTR": "cê tê érre", "CPM": "cê pê ême", "CPC": "cê pê cê", "CPA": "cê pê á", "ROAS": "rôas", "CTA": "cê tê á",
 "RLS": "érre éle ésse", "PNG": "pê ene gê", "SVG": "ésse vê gê", "PDF": "pê dê éfe", "JPG": "jota pê gê", "DNS": "dê ene ésse", "CPF": "cê pê éfe", "CNPJ": "cê ene pê jota", "SFX": "efeitos sonoros", "RGB": "érre gê bê", "CMYK": "cê ême ípsilon cá", "HEX": "héx", "LGPD": "éle gê pê dê", "MEI": "mêi", "SPIN": "spin", "KPI": "cá pê i",
 "design system": "dizáin sístem", "motion design": "môuchan dizáin", "landing page": "lêndin pêidj", "one page": "uân pêidj", "follow-up": "fólou âp", "designers": "dizáiners", "designer": "dizáiner", "design": "dizáin", "sites": "sáites", "site": "sáite", "layouts": "leiáutes", "layout": "leiáute", "briefings": "brífins", "briefing": "brífin",
 "feed": "fíd", "Reels": "Ríus", "Reel": "Ríu", "Stories": "Stóris", "stories": "stóris", "Story": "Stóri", "story": "stóri", "prompts": "prômptes", "prompt": "prômpte", "backup": "bécape", "online": "onláin", "marketing": "márquetin", "copywriting": "cópi ráitin", "copy": "cópi", "headline": "réd láin", "wireframes": "uáir frêimes", "wireframe": "uáir frêime", "keyframes": "quí frêimes", "keyframe": "quí frêime",
 "storytelling": "stóri télin", "storyboard": "stóri bórde", "rapport": "rapór", "deploy": "deplói", "commit": "cômit", "branch": "brântch", "mobile": "mobáil", "drop": "dróp", "timeline": "táim láin", "branding": "brêndin", "rebranding": "ribrêndin", "tokens": "tôuquens", "token": "tôuquen", "skills": "squíus", "skill": "squíu", "px": "píxels", "app": "épe", "apps": "épes", "software": "sóft uér", "hashtags": "réxi tégues", "stand-up": "istênd âp",
}
_diz = re.compile(r"(?<![\w-])(" + "|".join(sorted(map(re.escape, DIZ), key=len, reverse=True)) + r")(?![\w])")
_min = {k.lower(): v for k, v in DIZ.items() if k.islower()}


def falar(t):
    t = re.sub(r"(WhatsApp)\s*\[seu WhatsApp\]", r"\1", t)
    t = re.sub(r"\[R\$ ?X+\]", "tantos reais", t)
    t = re.sub(r"\[[XN]\]\s?(horas)", r"tantas \1", t)
    t = re.sub(r"\[[XN]\]", "tantos", t)
    t = re.sub(r"\[([^\]]+)\]", r"\1", t)
    t = re.sub(r'(\w)=""', r"\1 vazio", t)
    t = re.sub(r"</(\w+)>", r" fecha \1 ", t); t = re.sub(r"<(\w+)[^>]*>", r" abre \1 ", t)
    t = re.sub(r"/(m[êe]s|semana|dia|hora|ano)\b", r" por \1", t)
    t = re.sub(r"(\w)\.(png|jpg|svg|pdf|html|css|webp)\b", r"\1 ponto \2", t)
    t = re.sub(r"\s>\s", " em vez de ", t)
    t = re.sub(r"R\$\s?(\d[\d.]*),(\d\d)", lambda m: f"{m[1]} reais e {int(m[2])} centavos", t)
    t = re.sub(r"\b0 reais e (\d+)", r"\1", t)
    t = re.sub(r"R\$\s?(\d+(?:\.\d{3})*(?:\s?mil)?)", r"\1 reais", t)
    t = re.sub(r"(\d)\.(\d{3})\b", r"\1\2", t)
    t = re.sub(r"(\d+)\s?[-–]\s?(\d+)", r"\1 a \2", t)
    t = re.sub(r"\b(\d{1,2})h(\d{2})\b", r"\1 horas e \2", t)
    t = re.sub(r"\b(\d+)\s?h\b", r"\1 horas", t)
    t = re.sub(r"\b(\d+)\s?s\b", r"\1 segundos", t)
    t = re.sub(r"\b(\d+)\s?min\b", r"\1 minutos", t)
    t = re.sub(r"(\d+):(\d+)\b", r"\1 por \2", t)
    t = re.sub(r"\b(\d+)\s?x\s?(\d+)\b", r"\1 por \2", t)
    for a, b in ((r"\s?%", " por cento"), (r"\s?÷\s?", " dividido por "), (r"\s?×\s?", " vezes "), (r"\s=\s(?=R\$|\d)", " dá "), (r"\s=\s", " é "), (r"\s\+\s", " mais "), (r"\s&\s", " e "), (r"(?<=\w)/(?=\w)", " ou "), (r"\sx\s", " ou "), (r"[<>{}#*_|`]", " "), (r"\s[—–]\s", ", "), (r"\.\.\.", "…")):
        t = re.sub(a, b, t)
    t = _diz.sub(lambda m: DIZ[m[1]], t)
    t = re.sub(r"\b[A-ZÀ-Ú]{4,}\b", lambda m: m[0].capitalize(), t)
    t = re.sub(r"\b(" + "|".join(sorted(map(re.escape, _min), key=len, reverse=True)) + r")\b", lambda m: _min[m[0].lower()], t, flags=re.I)
    return re.sub(r"\s+", " ", t).strip()


def vinheta(s):
    """Assinatura sonora da temporada: quatro notas, cada temporada com seu desenho."""
    escala = [0, 2, 4, 7, 9, 12, 14, 16]
    base = 196 * 2 ** (((s * 5) % 12) / 12)
    notas = [escala[(s * k + k * k) % 8] for k in range(1, 4)] + [12]
    n = int(SR * 1.9)
    x = np.zeros(n, np.float32)
    for i, g in enumerate(notas):
        a = int(SR * .17 * i)
        t = np.arange(n - a) / SR
        f = base * 2 ** (g / 12)
        env = np.exp(-t * 3.2) * np.minimum(1, t * 90)
        x[a:] += (np.sin(2 * np.pi * f * t) + .35 * np.sin(4 * np.pi * f * t) * np.exp(-t * 4)).astype(np.float32) * env * .13
    return x * np.minimum(1, np.linspace(6, 0, n))


K = None


def inicia(pasta, fios):
    global K
    import onnxruntime as ort
    from kokoro_onnx import Kokoro
    o = ort.SessionOptions()
    o.intra_op_num_threads = fios
    K = Kokoro.from_session(ort.InferenceSession(pasta + "/kokoro-v1.0.onnx", o, providers=["CPUExecutionProvider"]), pasta + "/voices-v1.0.bin")


def aula(a):
    import lameenc
    partes, tempos, pos = [vinheta(a["s"])], [], 1.9
    ini = 0.0
    for txt, voz, ultima in a["falas"]:
        x, _ = K.create(falar(txt), voice="pm_alex" if voz == "m" else "pf_dora", speed=1.0, lang="pt-br")
        x = np.asarray(x, np.float32)
        p = np.zeros(int(SR * (.75 if ultima else .34)), np.float32)
        partes += [x, p]
        pos += (len(x) + len(p)) / SR
        tempos.append([round(ini, 2), round(pos, 2)])
        ini = pos
    x = np.concatenate(partes)
    x = np.clip(x / max(.01, np.abs(x).max()) * .89, -1, 1)
    e = lameenc.Encoder()
    e.set_bit_rate(32); e.set_in_sample_rate(SR); e.set_channels(1); e.set_quality(2); e.silence()
    dados = bytes(e.encode((x * 32767).astype(np.int16).tobytes()) + e.flush())
    (VOZ / f"{a['id']}.mp3").write_bytes(dados)
    (VOZ / f"{a['id']}.json").write_text(json.dumps({"h": a["h"], "t": tempos}, separators=(",", ":")))
    return a["id"], pos


def junta(aulas):
    v = {a["id"]: a["h"] for a in aulas}
    r = {}
    for f in sorted(VOZ.glob("*.json")):
        d = json.loads(f.read_text())
        if v.get(f.stem) == d["h"] and f.with_suffix(".mp3").exists():
            r[f.stem] = d["t"][-1][1]  # só a duração; os tempos ficam em voz/<aula>.json
    f = RAIZ / "academy/dados/voz.json"
    tmp = f.with_suffix(".tmp")
    tmp.write_text("{\n" + ",\n".join(f'"{k}":' + json.dumps(d, separators=(",", ":")) for k, d in r.items()) + "\n}\n")
    tmp.replace(f)
    return len(r)


if __name__ == "__main__":
    aulas = json.load(open(sys.argv[1], encoding="utf8"))
    VOZ.mkdir(parents=True, exist_ok=True)
    if len(sys.argv) > 2:
        n = int(sys.argv[3]) if len(sys.argv) > 3 else 2
        pmax = int(sys.argv[4]) if len(sys.argv) > 4 else 2
        def pronta(a):
            f = VOZ / f"{a['id']}.json"
            return f.exists() and json.loads(f.read_text())["h"] == a["h"]
        fila = sorted((a for a in aulas if a["prio"] <= pmax and not pronta(a)), key=lambda a: a["prio"])
        print("na fila:", len(fila), flush=True)
        with Pool(n, inicia, (sys.argv[2], max(1, (os.cpu_count() or 2) // n))) as pool:
            for i, (k, d) in enumerate(pool.imap_unordered(aula, fila)):
                print(i + 1, k, round(d / 60, 1), "min", flush=True)
    print("aulas com narração válida:", junta(aulas))
