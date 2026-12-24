"""Publica cada aula gravada (mp3, json e voz.json) enquanto a fila grava. Nunca força o envio.

Uso: python3 ferramentas/vozes/publica.py --trab PASTA --ramo RAMO [--rodape ARQUIVO]
Só entra no commit arquivo de narração; o resto da pasta pode estar sendo editado por outra pessoa.
Se o remoto estiver na frente, busca e junta com merge normal. Falha de rede: tenta de novo, com espera crescente.
Termina quando tudo foi publicado, ou quando a fila parou e não resta nada para enviar.
"""
import argparse, fcntl, json, subprocess, sys, time
from pathlib import Path

p = argparse.ArgumentParser()
p.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[2])
p.add_argument("--trab", type=Path, required=True)
p.add_argument("--ramo", required=True)
p.add_argument("--rodape", type=Path, help="texto para o fim de cada mensagem de commit")
p.add_argument("--motor", default="chat1")
p.add_argument("--passo", type=float, default=60)
p.add_argument("--descanso", type=float, default=15, help="idade mínima do arquivo, em segundos")
p.add_argument("--teimosia", type=float, default=6 * 3600, help="segundos insistindo depois que a fila parou")
o = p.parse_args()
VOZ, INDICE = o.repo / "academy/voz", "academy/dados/voz.json"
FIM = "\n\n" + o.rodape.read_text(encoding="utf8").strip() + "\n" if o.rodape else "\n"
MSG = o.trab / "mensagem.txt"


def diz(*x):
    print(time.strftime("%d/%m %H:%M:%S"), *x, flush=True)


def git(*a):
    try:
        return subprocess.run(["git", "-C", str(o.repo), *a], capture_output=True, text=True, timeout=600)
    except subprocess.TimeoutExpired:
        return subprocess.CompletedProcess(a, 124, "", "tempo esgotado")


def livre(nome, segura=False):
    f = open(o.trab / nome, "a")
    try:
        fcntl.flock(f, (fcntl.LOCK_EX if segura else fcntl.LOCK_SH) | fcntl.LOCK_NB)
    except OSError:
        f.close()
        return None
    if not segura:
        f.close()
    return f


def pronta(a):
    try:
        d = json.loads((VOZ / f"{a['id']}.json").read_text())
        return d if d["v"] == o.motor and d["h"] == a["h"] and len(d["t"]) == len(a["falas"]) else None
    except (OSError, ValueError, KeyError):
        return None


def inteira(a, d, z):
    """O mp3 abre e tem a duração que a página espera, e ninguém está escrevendo nele."""
    mp3 = VOZ / f"{a['id']}.mp3"
    if z.get(a["id"]) != d["t"][-1][1] or time.time() - (VOZ / f"{a['id']}.json").stat().st_mtime < o.descanso:
        return False
    q = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(mp3)], capture_output=True, text=True)
    return abs(float(q.stdout or 0) - z[a["id"]]) < 1.5


def comita(aulas):
    sujos = git("status", "--porcelain", "--", "academy/voz").stdout.split()
    certas = {a["id"]: d for a in aulas if (d := pronta(a))}
    z = json.loads((o.repo / INDICE).read_text())
    novas = [a["id"] for a in aulas if a["id"] in certas and any(f"academy/voz/{a['id']}.{e}" in sujos for e in ("mp3", "json")) and inteira(a, certas[a["id"]], z)]
    if novas:
        arq = [f"academy/voz/{i}.{e}" for i in novas for e in ("mp3", "json")] + [INDICE]
        MSG.write_text(f"Narração regravada com a voz nova: {', '.join(novas)} ({len(certas)} de {len(aulas)})" + FIM, encoding="utf8")
        git("add", "--", *arq)
        c = git("commit", "--only", "-F", str(MSG), "--", *arq)
        diz("commit", novas, c.returncode, c.stderr.strip()[-200:])
        if c.returncode:
            raise RuntimeError("commit não saiu")
    return len(certas) == len(aulas)


def remoto():
    r = git("ls-remote", "origin", f"refs/heads/{o.ramo}")
    if r.returncode:
        raise RuntimeError("rede: " + r.stderr.strip()[-200:])
    return (r.stdout.split() or [""])[0]


def envia():
    """Devolve True quando o remoto já tem o HEAD daqui."""
    aqui = git("rev-parse", "HEAD").stdout.strip()
    la = remoto()
    if la == aqui:
        return True
    if la and git("merge-base", "--is-ancestor", la, "HEAD").returncode:
        f = git("fetch", "origin", o.ramo)
        if f.returncode:
            raise RuntimeError("fetch: " + f.stderr.strip()[-200:])
        # Confere antes: um merge que falha restaura a pasta e pode desfazer o que alguém gravou naquele instante.
        t = git("merge-tree", "--write-tree", "HEAD", la)
        if t.returncode:
            raise RuntimeError("conflito com o remoto, precisa de uma pessoa: " + t.stdout[-300:])
        if git("diff", "--cached", "--quiet").returncode:
            raise RuntimeError("há arquivo no palco (git add) de outra pessoa; o merge espera")
        mudam = set(git("diff", "--name-only", "-z", "HEAD", t.stdout.split()[0]).stdout.split("\0")) - {""}
        sujos = set((git("diff", "--name-only", "-z").stdout + git("ls-files", "-o", "-z").stdout).split("\0"))
        if mudam & sujos:
            raise RuntimeError(f"o remoto muda arquivos em edição aqui; o merge espera: {sorted(mudam & sujos)[:5]}")
        MSG.write_text("Junta as mudanças do remoto com a narração nova" + FIM, encoding="utf8")
        m = git("merge", "-F", str(MSG), la)
        diz("merge do remoto", la[:7], m.returncode, (m.stdout + m.stderr).strip()[-200:] if m.returncode else "")
        if m.returncode:
            # só desfaz o merge que este programa começou
            if git("rev-parse", "-q", "--verify", "MERGE_HEAD").stdout.strip() == la:
                git("merge", "--abort")
            raise RuntimeError("merge não passou; nada foi forçado")
    e = git("push", "origin", f"HEAD:refs/heads/{o.ramo}")
    aqui, la = git("rev-parse", "HEAD").stdout.strip(), remoto()
    diz("push", e.returncode, "remoto", la[:7], "igual" if la == aqui else "DIFERENTE " + e.stderr.strip()[-200:])
    if la != aqui:
        raise RuntimeError("push não chegou")
    return True


def ciclo():
    if git("branch", "--show-current").stdout.strip() != o.ramo:
        raise RuntimeError("ramo errado, espero")
    if git("rev-parse", "-q", "--verify", "MERGE_HEAD").stdout.strip():
        raise RuntimeError("há um merge de outra pessoa em andamento, espero")
    tudo = comita(json.loads((o.trab / "falas.json").read_text(encoding="utf8")))
    return envia() and tudo


eu = livre("publica.lock", segura=True)
if not eu:
    diz("já há um publicador nesta pasta")
    sys.exit(2)
diz("vigiando")
erros, parou = 0, None
while True:
    viva = livre("fila.lock") is None  # antes do ciclo, para não perder a última aula
    try:
        if ciclo():
            diz("tudo publicado")
            sys.exit(0)
        erros = 0
    except Exception as e:  # rede, trava do git, arquivo pela metade: tenta de novo
        erros += 1
        diz("erro", erros, e)
    if viva:
        parou = None
    else:
        parou = parou or time.time()
        # duas voltas sem erro bastam: uma pode pegar arquivo recente demais
        if (not erros and time.time() - parou > o.passo + o.descanso) or time.time() - parou > o.teimosia:
            diz("a fila parou;", "falta enviar" if erros else "nada mais a enviar")
            sys.exit(1 if erros else 0)
    time.sleep(o.passo * min(10, 2 ** max(0, erros - 1)))
