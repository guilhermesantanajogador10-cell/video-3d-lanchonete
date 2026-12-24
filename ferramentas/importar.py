"""Importa os dois cursos originais para ferramentas/base/tNN.json. Depois rode: node ferramentas/montar.js

Uso: python3 ferramentas/importar.py CURSO_V2.md CURSO.html
Os arquivos originais têm dados pessoais e por isso NÃO ficam no repositório.
"""
import json, re, sys, pathlib
import markdown
from bs4 import BeautifulSoup
from perguntas import P as PERGUNTAS

RAIZ = pathlib.Path(__file__).resolve().parent.parent
NOMES = ["Fundamentos digitais", "Design gráfico", "Logos e identidade visual", "Fotografia e edição de imagens",
         "Edição de vídeo e motion design", "UI e UX Design", "Desenvolvimento de sites", "Inteligência artificial e automação",
         "Marketing digital", "Publicidade e métricas", "Prospecção, comunicação e vendas", "Administração de agência",
         "Projetos profissionais"]

# aula de origem -> (temporada, módulo, demonstração). A ordem da lista é a ordem de estudo.
MAPA = [
 # Temporada 1
 (1, "Como estudar", ["v0-1:fluxo-projeto", "v0-2:revisao", "v0-3:contexto", "v0-4:pastas", "h1-2:pastas", "v0-5:revisao"]),
 (1, "O negócio", ["v1-1:zap", "v1-2:fluxo-cliente", "v1-3:fluxo-agencia", "v1-4:funil", "v1-5:vendas", "h1-1:fluxo-projeto"]),
 # Temporada 2
 (2, "Fundamentos visuais", ["v2-1:hier", "h2-1:hier", "h2-4:comp"]),
 (2, "Cor e letra", ["v2-2:cor", "h2-2:cor", "v2-3:tipo", "h2-3:tipo"]),
 (2, "Olhar crítico", ["h2-6:avaliador"]),
 # Temporada 3
 (3, "Pesquisa e briefing", ["h1-3:briefing", "v2-4:briefing", "h1-4:comp", "h1-5:contexto"]),
 (3, "Criação do símbolo", ["h3-1:logo", "h3-2:logo", "h3-3:logo", "v2-5:logo", "h3-4:logo", "h3-5:logo", "h3-6:tipo", "h3-7:logo"]),
 (3, "Identidade e entrega", ["h3-8:cor", "v2-6:avaliador", "h3-9:pastas", "h3-10:avaliador", "h3-11:avaliador"]),
 # Temporada 4
 (4, "Captura", ["h2-5:luz"]),
 # Temporada 5
 (5, "Roteiro e retenção", ["v4-1:retencao", "h6-1:retencao", "h6-2:video"]),
 (5, "Gravação e corte", ["v4-2:luz", "h6-3:luz", "v4-3:video", "h6-4:video", "h6-5:jl"]),
 (5, "Texto, som e acabamento", ["h6-6:safe", "v4-4:jl", "h6-7:jl", "h6-8:retoque"]),
 (5, "Publicação e cliente", ["v4-5:retencao", "v4-6:video", "v4-7:anim", "h6-9:fluxo-agencia"]),
 # Temporada 6
 (6, "Estrutura da experiência", ["h4-1:wire", "v3-3:wire", "h4-5:comp"]),
 # Temporada 7
 (7, "Escolhas técnicas", ["h4-7:camadas", "v3-2:camadas", "v3-1:fluxo-dominio"]),
 (7, "Construção", ["h4-3:html", "v3-7:html", "v3-4:zap", "h4-6:zap", "v3-5:retoque"]),
 (7, "Publicar e entregar", ["v3-6:fluxo-git", "h5-1:avaliador", "h5-2:fluxo-dominio", "h5-3:fluxo-dominio", "h5-4:html", "h5-5:fluxo-agencia"]),
 # Temporada 8
 (8, "Método com IA", ["v10-1:fluxo-ia", "v10-2:prompt", "h4-4:prompt"]),
 (8, "Biblioteca e revisão", ["v10-3:prompt", "v10-4:prompt", "v10-5:contexto", "v10-6:banco"]),
 # Temporada 9
 (9, "Copywriting", ["v5-1:contexto", "v5-2:retencao", "h4-2:contexto", "v5-3:wire", "v5-4:zap", "v5-5:safe", "v5-6:avaliador"]),
 (9, "Vitrine e conteúdo", ["v6-1:hier", "h7-2:hier", "v6-2:retencao", "h7-1:fluxo-projeto", "h7-3:comp", "h7-4:contexto"]),
 (9, "Busca local e ritmo", ["v6-3:fluxo-cliente", "h7-5:fluxo-cliente", "v6-4:fluxo-cliente", "v6-5:revisao", "v6-6:funil"]),
 # Temporada 10
 (10, "Antes de anunciar", ["v7-1:funil", "h8-1:funil", "h8-2:metricas", "v7-2:funil"]),
 (10, "Montar a campanha", ["v7-3:metricas", "v7-4:safe", "h8-3:ab", "v7-5:metricas"]),
 (10, "Ler e decidir", ["v7-6:metricas", "h8-4:metricas"]),
 # Temporada 11
 (11, "Encontrar e abordar", ["v8-1:avaliador", "h9-1:avaliador", "v8-2:vendas", "h9-2:vendas"]),
 (11, "Descobrir e apresentar", ["v8-3:briefing", "h9-3:briefing", "v8-4:vendas", "h9-4:vendas"]),
 (11, "Proposta e continuidade", ["v8-5:preco", "v8-6:vendas", "h9-5:vendas", "v8-7:vendas", "h9-6:caixa", "v8-8:vendas"]),
 # Temporada 12
 (12, "Preço", ["v9-1:preco", "h10-1:preco", "v9-2:preco", "h10-2:preco", "v9-3:preco", "h10-3:preco"]),
 (12, "Acordos", ["v9-4:caixa", "h10-4:fluxo-agencia", "v11-3:fluxo-agencia", "v11-4:fluxo-agencia"]),
 (12, "Dinheiro e formalização", ["v9-5:caixa", "h10-6:caixa", "v9-6:fluxo-agencia", "h10-5:fluxo-agencia"]),
 (12, "Entrega e suporte", ["v11-5:pastas", "v11-6:caixa"]),
 # Temporada 13
 (13, "Portfólio", ["v11-1:avaliador", "v11-2:hier", "h11-1:fluxo-projeto", "h11-2:avaliador"]),
 (13, "Plano de execução", ["v12-1:revisao", "h11-3:revisao", "v12-2:avaliador", "h11-4:fluxo-ia"]),
]

# Notas de correção exibidas dentro da aula (conflitos e fatos revistos em 24/12/2026).
NOTAS = {
 "v4-1": "Os dois cursos divergiam aqui. Este diz para cortar a cada 2 a 4 segundos; o outro mostra que ritmo é variação. Use 2 a 4 segundos como ponto de partida e deixe o plano mais importante respirar.",
 "v9-2": "Os R$ 250 desta aula servem só para treinar a fórmula. O próprio curso cita faixas de mercado bem maiores para logo, site e Reel. Faça a sua conta no laboratório antes de falar um valor.",
 "h10-2": "Faixas consultadas em dezembro de 2026 em guias de terceiros. São referência, não tabela oficial.",
 "h5-2": "Conferido em 24/12/2026: os termos da Vercel limitam o plano Hobby a uso pessoal ou não comercial. Para site de cliente, use plano pago ou outro serviço.",
 "v3-6": "Se publicar pela Vercel, lembre que o plano Hobby é só para uso pessoal ou não comercial. Projeto conceito de estudo cabe nele; site de cliente pagante, não.",
 "h11-3": "Este plano de 30 dias é a versão intensiva. O plano de 60 dias da aula anterior é o recomendado para quem estuda e trabalha.",
 "h2-2": "O roxo citado é o da identidade original da Guila Web. A Academy usa preto, azul e branco; o raciocínio de contraste é o mesmo.",
}

# As trocas que tiram dados pessoais ficam em ferramentas/privado.json, fora do repositório (.gitignore):
# {"trocas": [["regex", "texto novo"]], "escola": [["regex", "texto novo"]], "conferir": ["palavra que não pode sobrar"]}
_arq = pathlib.Path(__file__).with_name("privado.json")
if not _arq.exists(): sys.exit("Crie ferramentas/privado.json antes de importar: o repositório é público.")
PRIVADO = json.loads(_arq.read_text(encoding="utf-8"))
TROCAS = PRIVADO["trocas"] + [(r"[\U0001F300-\U0001FAFF\u2B50\u26A0\u2705\u274C]\uFE0F?", "")]
ESCOLA = PRIVADO["escola"]

def limpar(txt, escola=False):
    for a, b in TROCAS: txt = re.sub(a, b, txt)
    if escola:
        for a, b in ESCOLA: txt = re.sub(a, b, txt)
    return txt

def md(t):
    t = re.sub(r"(?<=[.!?]) (1[0-9]|2[0-9])\.\s+(?=[A-Z])", r"\n\1. ", t)
    t = re.sub(r"^(\s*)- \[ \] ", r"\1- ", t, flags=re.M)
    t = re.sub(r"([^\n])\n(\s*(?:[-*]|\d+\.) )", lambda m: m[0] if re.match(r"\s*(?:[-*]|\d+\.) ", m[0].split("\n")[0][-1:] or "") else m[1] + "\n" + m[2], t)
    # listas coladas no parágrafo anterior precisam de linha em branco
    saida, dentro = [], False
    for l in t.split("\n"):
        if l.startswith("```"): dentro = not dentro
        item = re.match(r"\s*(?:[-*]|\d+\.) ", l) or l.startswith("|")
        if saida and item and not dentro:
            ant = saida[-1]
            if ant.strip() and not re.match(r"\s*(?:[-*]|\d+\.) |\s{2,}|\|", ant): saida.append("")
        saida.append(l)
    t = re.sub(r"^#{1,6} ", "#### ", "\n".join(saida), flags=re.M)
    h = markdown.markdown(t, extensions=["tables", "fenced_code", "sane_lists"])
    h = h.replace("<h4>", "<h3>").replace("</h4>", "</h3>").replace("<table>", '<div class="rola"><table>').replace("</table>", "</table></div>")
    h = re.sub(r'(?<!["=>])(https?://[^\s<)]+[^\s<).,;])', r'<a href="\1">\1</a>', re.sub(r"<hr\s*/?>", "", h))
    # não criar link dentro de código
    return re.sub(r"<(pre|code)>([\s\S]*?)</\1>", lambda m: f"<{m[1]}>" + re.sub(r"</?a[^>]*>", "", m[2]) + f"</{m[1]}>", re.sub(r"<code class=\"[^\"]*\">", "<code>", h)).strip()

CHAVES = [("obj", r"objetivo"), ("porque", r"por que importa"), ("passos", r"passo a passo"), ("exemplo", r"exemplo salvador|exemplo de salvador"),
          ("erro", r"erro comum"), ("pratica", r"exerc[ií]cio"), ("prompt", r"prompt"), ("quiz", r"mini-?quiz"), ("criterio", r"você aprendeu quando"),
          ("explica", r"explicação")]

def quiz_v2(t):
    p = re.split(r"\*\*Gabarito:?\*\*:?", t, maxsplit=1)
    if len(p) < 2: return []
    resp = {int(n): r.strip() for n, r in re.findall(r"(?:^|[\s,.])([1-9])\s*[-.–)]\s*([\s\S]*?)(?=(?:[\s,.])[1-9]\s*[-.–)]\s*\S|$)", " " + p[1].strip().rstrip("-").strip())}
    out = []
    for n, q in re.findall(r"^(\d)\.\s+([\s\S]*?)(?=^\d\.\s|\Z)", p[0], flags=re.M):
        q = re.sub(r"\s+", " ", q).strip()
        partes = re.split(r"\s(?=[a-d]\)\s)", q)
        r = re.sub(r"\s+", " ", resp.get(int(n), "")).strip(" .,")
        if not r: continue
        limpa = lambda s: re.sub(r"[*`]", "", s).strip()
        if len(partes) > 2 and re.match(r"[a-dA-D]\b", r):
            c = "abcd".index(r[0].lower())
            por = limpa(re.sub(r"^[a-dA-D]\W*", "", r))
            out.append({"q": limpa(partes[0]), "o": [limpa(x[2:]).rstrip(".") for x in partes[1:]], "c": c, "p": por[:1].upper() + por[1:]})
        else:
            out.append({"q": limpa(q), "r": limpa(r[:1].upper() + r[1:]) + "."})
    return out

def ler_v2(caminho):
    linhas = open(caminho, encoding="utf8").read()
    marc = list(re.finditer(r"^#{1,2} aula (\d+)\.(\d+)\s*[—–-]\s*(.+)$", linhas, flags=re.M | re.I))
    aulas = {}
    for i, m in enumerate(marc):
        fim = marc[i + 1].start() if i + 1 < len(marc) else len(linhas)
        corpo = linhas[m.end():fim]
        corte = re.search(r"^#{1,2} (?:Fechamento|Apêndice|SUPER CURSO|Super Curso|Módulo \d|O PLANO)", corpo, flags=re.M)
        if corte and m[1] != "12": corpo = corpo[:corte.start()]
        mm, a = int(m[1]), int(m[2])
        corpo = limpar(corpo, mm in (0, 12))
        nivel = "##" if re.search(r"^## Objetivo", corpo, flags=re.M) else "###"
        partes, atual = {}, None
        for b in re.split(rf"^(?={nivel} )", corpo, flags=re.M):
            cab = b.split("\n", 1)[0].lstrip("# ").strip()
            if not b.startswith(nivel + " "): continue
            k = next((k for k, rx in CHAVES if re.search(rx, cab, re.I)), None)
            txt = b.split("\n", 1)[1] if "\n" in b else ""
            if k is None: k, txt = "explica", "### " + cab + "\n" + txt
            partes[k] = (partes.get(k, "") + "\n\n" + txt).strip()
        q = quiz_v2(partes.pop("quiz", ""))
        pr = partes.get("prompt", "")
        blocos = re.findall(r"```\w*\n([\s\S]*?)```", pr)
        aulas[f"v{mm}-{a}"] = {"t": limpar(re.sub(r"\s+", " ", m[3]).strip(), mm in (0, 12)), "org": f"Curso v2, aula {mm}.{a}",
                               "p": {k: md(v) for k, v in partes.items() if v.strip() and k != "prompt"}, "prompts": [x.strip() for x in blocos], "quiz": q}
    return aulas

def ler_html(caminho):
    sopa = BeautifulSoup(limpar(open(caminho, encoding="utf8").read()), "html.parser")
    aulas, provas = {}, {}
    for s in sopa.select("section.aula"):
        idh = "h" + s["id"][1:]
        h3 = s.find("h3"); h3.small.extract(); titulo = h3.get_text(" ", strip=True); h3.extract()
        for x in s.select(".demo, button.ok, .conexao, svg"): x.decompose()
        prompts = []
        for f in s.select("figure.copy, .copy"):
            leg = f.find("figcaption"); pre = f.find("pre")
            if not pre: continue
            nome = re.sub(r"\s*Copiar\s*$", "", leg.get_text(" ", strip=True)) if leg else "Modelo"
            if nome.lower().startswith("prompt"): prompts.append(pre.get_text())
            novo = sopa.new_tag("p"); st = sopa.new_tag("strong"); st.string = nome; novo.append(st)
            f.replace_with(novo); np = sopa.new_tag("pre"); np.string = pre.get_text(); novo.insert_after(np)
        for f in s.select("figure"):
            if not f.get_text(strip=True): f.decompose()
        for a in s.select("a[href^='#m']"): a["href"] = "#h" + a["href"][2:]
        sec = {"erro": "", "pratica": "", "exemplo": ""}
        for cls, k in (("erro", "erro"), ("pratica", "pratica"), ("exemplo", "exemplo")):
            for x in s.select("aside." + cls):
                h4 = x.find("h4"); cab = h4.get_text(" ", strip=True) if h4 else ""
                if h4: h4.extract()
                sec[k] += (f"<h3>{cab}</h3>" if k == "exemplo" or (k == "pratica" and "(" in cab) else "") + x.decode_contents()
                x.extract()
        for x in s.select("table"):
            x.attrs = {}; w = x.parent
            if w.name == "div": w["class"] = "rola"
            else: x.wrap(sopa.new_tag("div", attrs={"class": "rola"}))
        for x in s.select("h4"): x.name = "h3"
        for x in s.find_all(True):
            for at in list(x.attrs):
                if at not in ("href", "class") or (at == "class" and "rola" not in x["class"]): del x[at]
        crit = re.search(r"<p><strong>Pronto quando:</strong>([\s\S]*?)</p>", sec["pratica"])
        p = {"explica": s.decode_contents(), **{k: v for k, v in sec.items() if v}}
        if crit: p["criterio"] = "<p>Pronto quando:" + crit[1] + "</p>"; p["pratica"] = p["pratica"].replace(crit[0], "")
        n = s["id"][1:].replace("-", ".")
        p = {k: re.sub(r"\n\s*\n+", "\n", re.sub(r"</?em>", "", v)).strip() for k, v in p.items()}
        aulas[idh] = {"t": titulo, "org": f"Curso HTML, aula {n}", "p": p, "prompts": [x.strip() for x in prompts], "quiz": []}
    for art in sopa.select("article.mod"):
        qs = []
        for q in art.select(".quiz .q"):
            bs = q.select("button")
            qs.append({"q": q.find("p").get_text(strip=True), "o": [b.get_text(strip=True) for b in bs],
                       "c": next(i for i, b in enumerate(bs) if b.has_attr("data-c")), "p": q.select_one(".why").get_text(strip=True)})
        provas[int(art["id"][1:])] = qs
    return aulas, provas

# perguntas do curso HTML (por módulo, na ordem) -> aula em que fazem mais sentido
QH = {3: ["h3-4", "h3-11", "h3-10"], 11: ["h11-1", "h11-2"], 1: ["h1-3", "h1-4"], 2: ["h2-2", "h2-4"], 4: ["h4-3", "h4-4"], 5: ["h5-2", "h5-3"], 6: ["h6-5", "h6-7", "h6-4"],
      7: ["h7-1", "h7-5"], 8: ["h8-4", "h8-1"], 9: ["h9-2", "h9-5"], 10: ["h10-4", "h10-5"]}

def main():
    v2 = ler_v2(sys.argv[1]); ht, provas = ler_html(sys.argv[2])
    todas = {**v2, **ht}
    for m, qs in provas.items():
        alvo = QH.get(m, [])
        ult = [k for k in ht if k.startswith(f"h{m}-")]
        for i, q in enumerate(qs): todas[alvo[i] if i < len(alvo) else ult[min(i, len(ult) - 1)]]["quiz"].append(q)
    for k, qs in PERGUNTAS.items():
        todas[k]["quiz"] += [{"q": q, "o": o, "c": c, "p": p} for q, o, c, p in qs]
    print("mod 3 e 11:", [q["q"] for q in provas[3] + provas[11]])
    temp = {i: [] for i in range(1, 14)}; usados = set()
    for t, mod, itens in MAPA:
        for it in itens:
            k, demo = it.split(":")
            a = {"id": k, "m": mod, "demo": demo, **todas[k]}
            if k in NOTAS: a["nota"] = NOTAS[k]
            temp[t].append(a); usados.add(k)
    falta = set(todas) - usados
    assert not falta, f"aulas sem destino: {sorted(falta)}"
    indice = []
    for t, aulas in temp.items():
        (RAIZ / f"ferramentas/base/t{t}.json").write_text(json.dumps(aulas, ensure_ascii=False, indent=0), encoding="utf8")
        for a in aulas:
            txt = BeautifulSoup(" ".join(a["p"].values()), "html.parser").get_text(" ")
            indice.append({"id": a["id"], "s": t, "m": a["m"], "t": a["t"], "min": max(5, round(len(txt.split()) / 130) + 4), "org": a["org"], "nq": len(a["quiz"])})
    print("aulas:", len(indice), "| v2:", len(v2), "| html:", len(ht))
    print("sem quiz:", sum(1 for x in indice if not x["nq"]), "| perguntas:", sum(x["nq"] for x in indice))
    for k, a in v2.items():
        f = {"obj", "porque", "explica", "passos", "exemplo", "erro", "pratica", "criterio"} - set(a["p"])
        if f or len(a["quiz"]) < 3 or not a["prompts"]: print(k, "falta:", f, "quiz", len(a["quiz"]), "prompts", len(a["prompts"]))
    bruto = json.dumps(todas, ensure_ascii=False)
    for rx in PRIVADO["conferir"]:
        print(rx, len(re.findall(rx, bruto, re.I)))

main()
