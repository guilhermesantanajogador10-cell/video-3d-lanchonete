import re
R2 = "Bom dia, gente! De repente o cliente pede um site de presente, e a gente entende que é urgente. Antigamente isso era difícil. Hoje o atendimento é diferente, é de verdade, para todo tipo de gente."
T = [("cliente", "clientchi"), ("site", "saitchi"), ("pede", "pédji"), ("adiciona", "adjiciona"), ("pedido", "pidjido"), ("depois", "dipois"), ("manter", "mantêr")]
def abr(x):
    for a, b in T: x = re.sub(r"\b" + a + r"\b", b, x)
    return x
