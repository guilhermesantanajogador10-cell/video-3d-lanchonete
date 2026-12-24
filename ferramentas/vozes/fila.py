"""Grava todas as aulas que faltam, na ordem das temporadas, e religa o gravador se ele cair.

Uso: python3 ferramentas/vozes/fila.py --trab PASTA --python VENV/bin/python
Uma instância por pasta de trabalho: a trava fica com a fila e com o gravador, então nunca há dois gravando.
Volta sozinho depois de queda, travamento ou saída com erro, esperando cada vez mais. Para quando não adianta insistir.
Saída: 0 tudo gravado; 1 desistiu ou deixou aula para trás; 2 já há uma fila rodando.
"""
import argparse, fcntl, json, os, signal, subprocess, sys, time
from pathlib import Path

p = argparse.ArgumentParser()
p.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[2])
p.add_argument("--trab", type=Path, required=True, help="frases prontas (.npy), falas.json, travas e registros")
p.add_argument("--python", default=sys.executable, help="python do ambiente com o Chatterbox")
p.add_argument("--gravador", type=Path, help="padrão: ferramentas/narrar_chat.py")
p.add_argument("--motor", default="chat1", help="o mesmo MOTOR do narrar_chat.py")
p.add_argument("--espera", type=float, default=30, help="segundos antes da 1ª volta; dobra a cada falha, até 15 min")
p.add_argument("--falhas", type=int, default=4, help="falhas seguidas sem nenhuma frase nova até pular a aula")
p.add_argument("--voltas", type=int, default=60, help="limite total de religadas")
p.add_argument("--parado", type=float, default=2400, help="segundos sem frase nova para considerar travado")
p.add_argument("--passo", type=float, default=5)
o = p.parse_args()
o.trab.mkdir(parents=True, exist_ok=True)
VOZ, FALAS = o.repo / "academy/voz", o.trab / "falas.json"
gravador = o.gravador or o.repo / "ferramentas/narrar_chat.py"
filho = None


def diz(*x):
    print(time.strftime("%d/%m %H:%M:%S"), *x, flush=True)


def trava():
    f = open(o.trab / "fila.lock", "a")
    for _ in range(10):  # o publicador testa a trava por um instante
        try:
            fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
            return f
        except OSError:
            time.sleep(.3)
    diz("já há uma fila ou um gravador nesta pasta")
    sys.exit(2)


def falas():
    """Refaz falas.json com os textos de agora. Se o texto estiver pela metade, fica com o anterior."""
    r = subprocess.run(["node", str(o.repo / "ferramentas/falas.js")], capture_output=True, text=True)
    try:
        novo = json.loads(r.stdout)
        if r.returncode or not novo:
            raise ValueError(r.stderr[-200:])
        tmp = FALAS.with_suffix(".tmp")
        tmp.write_text(r.stdout, encoding="utf8")
        tmp.replace(FALAS)
    except ValueError as e:
        diz("falas.js falhou, uso o falas.json que existe:", e)
    return json.loads(FALAS.read_text(encoding="utf8"))


def pronta(a):
    try:
        d = json.loads((VOZ / f"{a['id']}.json").read_text())
        return d["h"] == a["h"] and d["v"] == o.motor
    except (OSError, ValueError, KeyError):
        return False


def frases():
    return sum(1 for _ in o.trab.glob("*.npy"))


def para(*_):
    if filho and filho.poll() is None:
        os.killpg(filho.pid, signal.SIGTERM)
    diz("parado a pedido")
    sys.exit(143)


def grava(ids):
    global filho
    with open(o.trab / "grava.log", "a") as log:
        filho = subprocess.Popen([o.python, str(gravador), str(FALAS), str(o.trab), *ids], stdin=subprocess.DEVNULL,
                                 stdout=log, stderr=log, start_new_session=True, pass_fds=(tranca.fileno(),))
    n, t = frases(), time.time()
    while filho.poll() is None:
        time.sleep(o.passo)
        if frases() != n:
            n, t = frases(), time.time()
        elif time.time() - t > o.parado:
            diz("gravador travado, encerro")
            os.killpg(filho.pid, signal.SIGKILL)
            filho.wait()
    return filho.returncode


tranca = trava()
signal.signal(signal.SIGTERM, para)
signal.signal(signal.SIGINT, para)
puladas, falhas, voltas = [], 0, 0
while True:
    falta = [a for a in falas() if not pronta(a)]
    fila = [a for a in falta if a["id"] not in puladas]
    if not fila:
        diz("fim da fila;", f"faltaram {[a['id'] for a in falta]}" if falta else "todas as aulas gravadas")
        sys.exit(1 if falta else 0)
    s = min(a["s"] for a in fila)
    vez = sorted((a for a in fila if a["s"] == s), key=lambda a: a["prio"])  # a ordem do gravador
    antes = (frases(), len(falta))
    diz(f"temporada {s}: {len(vez)} aulas; no total faltam {len(falta)}")
    cod = grava([a["id"] for a in vez])
    sobrou = [a for a in vez if not pronta(a)]
    if cod == 0 and not sobrou:
        falhas = 0
        continue
    voltas += 1
    falhas = 1 if frases() > antes[0] or len(sobrou) < len(vez) else falhas + 1
    diz(f"gravador saiu com {cod}; falha {falhas} sem avanço; religada {voltas} de {o.voltas}")
    if voltas >= o.voltas or falhas >= 2 * o.falhas:
        diz("desisto; veja grava.log")
        sys.exit(1)
    if falhas == o.falhas and sobrou:
        puladas.append(sobrou[0]["id"])
        diz("pulo a aula", sobrou[0]["id"])
    time.sleep(min(o.espera * 2 ** (falhas - 1), 900))
