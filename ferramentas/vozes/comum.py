S = "/tmp/claude-0/s/736741052216/scratchpad/"
# Trecho real da aula h4-7 (Temporada 7, episódio 1). Mesma escrita falada para todos os motores novos.
FALAS = [
 "Um cliente pede um site. Você pensa logo no programa que sabe usar. Cuidado.",
 "A pergunta não é o que eu sei fazer. É o que esse negócio consegue manter depois que eu for embora.",
 "Começo só com o agá tê eme éle. É feio, mas dá para ler. O conteúdo está todo aqui.",
 "Ligo o cê ésse ésse. Mesmas palavras, outra aparência.",
 "Toco no botão e nada acontece. Aparência não é comportamento.",
 "Com o Java Script, o toque adiciona o pedido.",
]
PAUSAS = [.55, .8, .5, .5, .55, .4]
REF = "Oi, tudo bem? Hoje a gente vai conversar com calma sobre um assunto que parece difícil, mas que fica simples quando alguém explica do jeito certo. Pega um café e vem comigo."
def grava(nome, partes, sr, info):
    import numpy as np, json, soundfile as sf
    out = []
    for x, p in zip(partes, PAUSAS):
        x = np.asarray(x, np.float32).squeeze()
        # tira silêncio das pontas
        k = np.where(np.abs(x) > .012 * max(.05, np.abs(x).max()))[0]
        if len(k): x = x[max(0, k[0] - int(.04 * sr)):k[-1] + int(.12 * sr)]
        out += [x, np.zeros(int(sr * p), np.float32)]
    x = np.concatenate(out)
    info["dur"] = len(x) / sr
    info["rtf"] = info["seg"] / info["dur"]
    sf.write(S + "out/" + nome + ".wav", x, sr)
    json.dump(info, open(S + "out/" + nome + ".json", "w"))
    print(nome, info, flush=True)
