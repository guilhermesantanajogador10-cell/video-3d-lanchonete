"""Regrava as aulas com o Chatterbox português do Brasil (licença MIT, sem custo).

Preparar:  pip install chatterbox-tts faster-whisper lameenc "setuptools<80"
           baixe ResembleAI/Chatterbox-Multilingual-pt-br e ResembleAI/chatterbox (HF_HUB_DISABLE_XET=1)
Usar:      node ferramentas/falas.js > falas.json
           python ferramentas/narrar_chat.py falas.json PASTA_DE_TRABALHO [aula ...]
Pode ser interrompido: cada frase pronta fica na pasta de trabalho, e a aula pronta não é refeita.
Frases duvidosas vão para PASTA_DE_TRABALHO/conferir.txt; todas as notas, para notas.txt.
"""
import difflib, hashlib, json, multiprocessing, re, sys, time
from pathlib import Path
import numpy as np

AQUI = Path(__file__).resolve().parent
sys.path[:0] = [str(AQUI), str(AQUI / "vozes")]
from narrar import VOZ, falar, junta, vinheta

SR = 24000
MOTOR = "chat1"  # mude para forçar a regravação de tudo
KBPS = 64
TENTATIVAS = 4
BOM = .93
REFS = {"f": "ref_mulher.wav", "m": "ref_homem.wav"}

# Ajustes sobre o dicionário do narrar.py, que foi afinado para o Kokoro.
# Grafias escolhidas testando de 2 a 5 opções por palavra, com transcrição e reconhecimento de fonemas.
TROCA = [("agá tê ême éle", "agá tê eme éle"), ("Djáva Script", "Java Script"), ("sáites", "saites"), ("sáite", "saitchi"),
         ("Uóts ép", "uatsápi"), ("dizáin", "design"), ("Dráiv", "dráivi"), ("prômptes", "prômpitis"), ("prômpte", "prômpiti"),
         ("Miúz", "Miuse"), ("Clôd", "Clode"), ("quizzes", "cuízes"), ("quiz", "cuís"), ("Quiz", "Cuís"), ("Tchét gê pê tê", "chate gepetê"), ("IMG", "i eme gê"), ("onláin", "on láine"),
         ("clientes", "clientchis"), ("cliente", "clientchi"), ("pede", "pédji"), ("adiciona", "adjiciona"), ("pedido", "pidjido"), ("depois", "dipois")]
# palavra comum também no começo da frase
TROCA += [(a.capitalize(), b.capitalize()) for a, b in TROCA[-6:]]
_troca = [(re.compile(r"(?<!\w)" + re.escape(a) + r"(?!\w)"), b) for a, b in TROCA]


# Números antes de palavra feminina: o motor lê "1 pergunta" como "um pergunta".
FEM = (r"(?:aulas?|perguntas?|páginas?|linhas?|frases?|opç(?:ão|ões)|legendas?|vez(?:es)?|escolhas?|peças?|rodadas?|janelas?|horas?|batatas?|dor(?:es)?|semanas?|mensage(?:m|ns)"
       r"|image(?:m|ns)|propostas?|revis(?:ão|ões)|combinaç(?:ão|ões)|fontes?|famílias?|seç(?:ão|ões)|objeç(?:ão|ões)|aberturas?|conversas?|coisas?|cores|fotos?|etapas?|ideias?|versões)")
CENT = {"2": "duzentas", "3": "trezentas", "4": "quatrocentas", "5": "quinhentas", "6": "seiscentas", "7": "setecentas", "8": "oitocentas", "9": "novecentas"}
DEZ = {"2": "vinte", "3": "trinta", "4": "quarenta", "5": "cinquenta", "6": "sessenta", "7": "setenta", "8": "oitenta", "9": "noventa"}
UM = {"1": "uma", "2": "duas"}
NOME = "zero um dois três quatro cinco seis sete oito nove".split()
EXT = {"png": "pê ene gê", "jpg": "jota pê gê", "svg": "ésse vê gê"}


def arquivos(t):
    """Nomes de arquivo e de pasta, versões e datas, do jeito que uma pessoa leria."""
    t = re.sub(r"cortecerto|CorteCerto", "Corte Certo", re.sub(r"guilaweb|GuilaWeb", "Guila Web", t))
    t = t.replace("atelie27", "ateliê 27").replace("Referencias", "Referências")
    t = re.sub(r"\.*…?\.+(png|jpg|svg)\b", lambda m: " ponto " + EXT[m[1]], t)
    t = re.sub(r"(\d{4})-(\d\d)-(\d\d)", r", \1, \2, \3,", t)
    t = re.sub(r"(Guila Web)/", r"\1, ", t)
    t = re.sub(r"\b0(\d)-([\w ]+?)-(\w+)/?", lambda m: f"zero {NOME[int(m[1])]}, {m[2]} {m[3]}, ", t)
    t = re.sub(r"\b0(\d)-", lambda m: f"zero {NOME[int(m[1])]}, ", t)
    t = re.sub(r"(\w)/(?=[,.\s]|$)", r"\1", t)
    t = t.replace("_", " ")
    t = re.sub(r"\bv(\d+)\b", r"vê \1", t)
    t = re.sub(r"-(final\d?|bécape|backup)\b", r" \1", t)
    return re.sub(r"\s*,(\s*,)+\s*|\s+,\s*", ", ", re.sub(r",\s*([.;:!?])", r"\1", t))


def dizer(t):
    t = falar(re.sub(r"([:;.!?])\s+-\s", r"\1 ", arquivos(t)))
    t = re.sub(r"\s-\s", ", ", re.sub(r"\s?[→/]\s", ", ", t))
    t = re.sub(r"\bSeg a Sex\b", "Segunda a sexta", t)
    t = re.sub(r"\b000 reais", "zero reais", t)
    t = re.sub(r"\b(DA|DE|DO|WEB)\b", lambda m: "Web" if m[1] == "WEB" else m[1].lower(), t)
    t = re.sub(r"\b1 (segundo|minuto|hora|dia)s\b", r"1 \1", t).replace("1 reais", "1 real") if re.search(r"(?<![\d.,])1 (segundos|minutos|horas|dias|reais)", t) else t
    t = re.sub(r"(?<![\d.,])([12]) (?=" + FEM + r"\b)", lambda m: UM[m[1]] + " ", t)
    t = re.sub(r"(?<![\d.,])([12]) a (\d+) (?=" + FEM + r"\b)", lambda m: UM[m[1]] + " a " + m[2] + " ", t)
    t = re.sub(r"(?<![\d.,])([2-9])([12]) (?=" + FEM + r"\b)", lambda m: f"{DEZ[m[1]]} e {UM[m[2]]} ", t)
    t = re.sub(r"(?<![\d.,])([2-9])00 (?=" + FEM + r"\b)", lambda m: CENT[m[1]] + " ", t)
    for a, b in _troca:
        t = a.sub(b, t)
    return re.sub(r"\s+", " ", t).strip()


def limpa(t):
    return re.sub(r"[^\w ]", " ", t.lower()).split()


def igual(ouvido, *alvos):
    o = "".join(limpa(ouvido))
    return max(difflib.SequenceMatcher(None, "".join(limpa(a)), o, autojunk=False).ratio() for a in alvos)


def fim_errado(ouvido, *alvos):
    """Pega palavra a mais ou a menos no fim, que quase não muda a nota de uma frase longa."""
    o = "".join(limpa(ouvido))[-9:]
    return max(difflib.SequenceMatcher(None, "".join(limpa(a))[-9:], o, autojunk=False).ratio() for a in alvos) < .6


def pausa(txt, ultima):
    """Respiro depois da frase: maior no fim da cena e depois de pergunta, menor depois de frase curta."""
    if ultima:
        return .9
    p = .6 if txt.rstrip().endswith("?") else .32 if len(txt) < 35 else .45
    return p + (int(hashlib.md5(txt.encode()).hexdigest(), 16) % 9 - 4) / 100


def apara(x):
    """Tira o silêncio das pontas com folga, para não cortar a última palavra, e iguala o volume."""
    k = np.where(np.abs(x) > .012 * max(.05, np.abs(x).max()))[0]
    if not len(k):
        return x
    x = x[max(0, k[0] - int(.05 * SR)):k[-1] + int(.18 * SR)].copy()
    q = min(len(x), int(.03 * SR))
    x[-q:] *= np.linspace(1, 0, q)
    forte = x[np.abs(x) > .02]
    return x * (.09 / max(.01, float(np.sqrt(np.mean(forte ** 2))))) if len(forte) else x


def ouvinte(fio):
    """Transcritor em processo próprio: no mesmo processo ele deixa o gerador 60% mais lento (os dois disputam os fios do OpenMP).
    Só trabalha enquanto o gerador espera."""
    from faster_whisper import WhisperModel
    W = WhisperModel("turbo", device="cpu", compute_type="int8", cpu_threads=4)
    fio.send("pronto")
    while True:
        try:
            x = fio.recv()
        except EOFError:
            return
        fio.send("".join(q.text for q in W.transcribe(x, language="pt", beam_size=1)[0]))


def frase(m, W, M, txt, saida, duvidas, aula):
    """Grava até a transcrição bater com o texto; fica com a melhor tentativa."""
    import librosa
    fala_, melhor = dizer(txt), None
    for s in range(TENTATIVAS):
        x = np.asarray(M.fala(m, fala_, 200 + s, temp=.6), np.float32)
        W.send(librosa.resample(x, orig_sr=SR, target_sr=16000))
        ouvido = W.recv()
        y = apara(x)
        ritmo = len(fala_) / max(.1, len(y) / SR)
        nota = igual(ouvido, txt, falar(txt), fala_) - .03 * max(0, 9 - ritmo) - .03 * max(0, ritmo - 21) - .08 * fim_errado(ouvido, txt, falar(txt), fala_)
        if melhor is None or nota > melhor[0]:
            melhor = (nota, y, ouvido)
        if nota >= BOM:
            break
    with open(duvidas.with_name("notas.txt"), "a", encoding="utf8") as f:
        f.write(f"{aula}\t{melhor[0]:.2f}\t{s + 1}\t{fala_}\t{melhor[2].strip()}\n")
    if melhor[0] < BOM:
        with open(duvidas, "a", encoding="utf8") as f:
            f.write(f"{aula}\t{melhor[0]:.2f}\t{txt}\t{melhor[2].strip()}\n")
    tmp = saida.with_suffix(".tmp.npy")
    np.save(tmp, melhor[1].astype(np.float32))
    tmp.replace(saida)


def monta(a, arquivos):
    import lameenc
    partes, tempos, pos, ini = [vinheta(a["s"])], [], 1.9, 0.0
    for (txt, _, ultima), arq in zip(a["falas"], arquivos):
        x = np.load(arq)
        p = np.zeros(int(SR * pausa(txt, ultima)), np.float32)
        partes += [x, p]
        pos += (len(x) + len(p)) / SR
        tempos.append([round(ini, 2), round(pos, 2)])
        ini = pos
    x = np.concatenate(partes)
    x = np.clip(x / max(.01, np.abs(x).max()) * .89, -1, 1)
    e = lameenc.Encoder()
    e.set_bit_rate(KBPS); e.set_in_sample_rate(SR); e.set_channels(1); e.set_quality(2); e.silence()
    (VOZ / f"{a['id']}.mp3").write_bytes(bytes(e.encode((x * 32767).astype(np.int16).tobytes()) + e.flush()))
    (VOZ / f"{a['id']}.json").write_text(json.dumps({"h": a["h"], "v": MOTOR, "t": tempos}, separators=(",", ":")))
    return pos


def pronta(a):
    f = VOZ / f"{a['id']}.json"
    d = json.loads(f.read_text()) if f.exists() else {}
    return d.get("h") == a["h"] and d.get("v") == MOTOR


if __name__ == "__main__":
    aulas = json.load(open(sys.argv[1], encoding="utf8"))
    pasta = Path(sys.argv[2]); pasta.mkdir(parents=True, exist_ok=True)
    so = set(sys.argv[3:])
    fila = sorted((a for a in aulas if not pronta(a) and (not so or a["id"] in so)), key=lambda a: (a["prio"], a["s"]))
    print("na fila:", len(fila), flush=True)
    if fila:
        import motor_chat as M
        c = multiprocessing.get_context("spawn")
        W, la = c.Pipe()
        c.Process(target=ouvinte, args=(la,), daemon=True).start()
        la.close(); W.recv()
        m = M.carrega()
        if m.sr != SR:
            raise SystemExit(f"o motor grava em {m.sr} Hz, esperado {SR}")
    for n, a in enumerate(fila):
        t = time.time()
        arq = [pasta / (hashlib.md5(f"{MOTOR}|{v}|{dizer(x)}".encode()).hexdigest() + ".npy") for x, v, _ in a["falas"]]
        for g in "fm":  # troca de voz só uma vez por aula
            falta = [(x, f) for (x, v, _), f in zip(a["falas"], arq) if (v == "m") == (g == "m") and not f.exists()]
            if falta:
                m.prepare_conditionals(str(AQUI / "vozes" / REFS[g]), exaggeration=.5)
            for x, f in falta:
                if not f.exists():
                    frase(m, W, M, x, f, pasta / "conferir.txt", a["id"])
        d = monta(a, arq)
        print(n + 1, a["id"], round(d / 60, 1), "min de aula,", round((time.time() - t) / 60, 1), "min gravando", flush=True)
        junta(aulas)
    print("aulas com narração válida:", junta(aulas))
