"""Sintetiza todos os sons do jogo em um arquivo so e anota onde cada um comeca.

Nada aqui vem de gravacao ou biblioteca: e ruido filtrado e ondas calculadas.
Um arquivo unico significa um unico envio e um unico ID no Roblox.

Uso, na pasta do projeto:  python3 tools/sounds.py   (precisa de numpy e soundfile)
Gera: assets/aurabreak-sons.ogg e src/client/SoundPack.luau
"""
import numpy as np
import soundfile as sf

RATE = 44100
GAP = 0.25  # silencio entre sons: folga para o arredondamento do tocador
rng = np.random.default_rng(7)


def time(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds):
    return rng.uniform(-1, 1, int(seconds * RATE))


def sweep(points, seconds):
    """Curva em escala logaritmica passando por (tempo de 0 a 1, valor)."""
    x, y = zip(*points)
    return np.exp(np.interp(np.linspace(0, 1, int(seconds * RATE)), x, np.log(y)))


def band(signal, center, q):
    """Filtro passa-faixa de estado variavel, com o centro mudando no tempo."""
    g = np.tan(np.pi * np.clip(np.broadcast_to(center, signal.shape), 20, RATE * 0.45) / RATE)
    k = 1 / q
    low = mid = 0.0
    out = np.empty_like(signal)
    for i, (x, gi) in enumerate(zip(signal.tolist(), g.tolist())):
        v = (mid + gi * (x - low)) / (1 + gi * (gi + k))
        u = low + gi * v
        mid, low = 2 * v - mid, 2 * u - low
        out[i] = v * k
    return out


def tone(frequency, seconds, harmonics=(1.0,)):
    phase = 2 * np.pi * np.cumsum(np.broadcast_to(frequency, int(seconds * RATE))) / RATE
    return sum(a * np.sin(phase * (n + 1)) for n, a in enumerate(harmonics))


def decay(seconds, speed, attack=0.002):
    t = time(seconds)
    return np.minimum(1, t / attack) * np.exp(-speed * t)


def swell(seconds, peak, power=1.6):
    """Sobe ate peak (0 a 1) e desce."""
    x = np.linspace(0, 1, int(seconds * RATE))
    return np.where(x < peak, x / peak, (1 - x) / (1 - peak)) ** power


def drive(signal, amount):
    return np.tanh(signal * amount)


def mix(seconds, *layers):
    """Camadas (inicio em segundos, sinal)."""
    out = np.zeros(int(seconds * RATE))
    for start, signal in layers:
        a = int(start * RATE)
        signal = signal[: max(0, len(out) - a)].copy()
        n = min(len(signal), int(0.025 * RATE))  # nenhuma camada acaba de repente
        signal[-n:] *= np.linspace(1, 0, n)
        out[a : a + len(signal)] += signal
    return out


def whoosh(seconds, low, high, q=1.4, peak=0.45):
    return band(noise(seconds), sweep([(0, low), (peak, high), (1, low)], seconds), q) * swell(seconds, peak)


def thump(seconds, start, end, speed):
    """Pancada grave. Os harmonicos sao o que o alto-falante do celular consegue tocar."""
    return tone(end + (start - end) * np.exp(-28 * time(seconds)), seconds, (0.8, 0.6, 0.45, 0.25)) * decay(seconds, speed)


def crack(seconds, center, speed, q=0.8):
    return band(noise(seconds), center, q) * decay(seconds, speed, 0.0008)


def shimmer(seconds, notes, speed):
    t = time(seconds)
    return sum(np.sin(2 * np.pi * f * t + i) * np.exp(-speed * (1 + 0.3 * i) * t) for i, f in enumerate(notes))


def rumble(seconds, center, q=1.2):
    return band(noise(seconds), center, q)


def swing(low, high):
    return whoosh(0.20, low, high)


def hit(pitch, snap):
    return drive(mix(0.24, (0, 1.1 * thump(0.24, 210 * pitch, 72 * pitch, 20)), (0, 1.3 * crack(0.12, snap, 42)),
                     (0.004, 0.7 * crack(0.16, 640 * pitch, 26))), 1.8)


def heavy_hit():
    return drive(mix(0.62, (0, 1.1 * thump(0.62, 190, 66, 9)), (0, 1.9 * crack(0.18, 2600, 30)),
                     (0.008, 2.0 * crack(0.4, 520, 11)), (0.03, 1.2 * rumble(0.55, 210) * decay(0.55, 7))), 2.0)


def block():
    return mix(0.30, (0, 0.5 * shimmer(0.30, (1180, 1770, 2630), 16)), (0, crack(0.1, 3200, 50)), (0, 0.8 * thump(0.2, 260, 150, 24)))


def charge(seconds, base):
    """Sobe ate o disparo: o pico fica no fim."""
    rise = sweep([(0, base), (1, base * 3.2)], seconds)
    t = time(seconds)
    flutter = 0.65 + 0.35 * np.sin(2 * np.pi * np.cumsum(sweep([(0, 9), (1, 34)], seconds)) / RATE)
    body = tone(rise, seconds, (1, 0.5, 0.3)) * 0.5 + tone(rise * 1.007, seconds, (1, 0.4)) * 0.4
    air = band(noise(seconds), rise * 9, 3) * 1.4
    envelope = (t / seconds) ** 1.4 * np.minimum(1, (seconds - t) / 0.02)
    return (body + air) * flutter * envelope


def beam(seconds, base):
    t = time(seconds)
    wobble = base * (1 + 0.03 * np.sin(2 * np.pi * 23 * t))
    core = drive(tone(wobble, seconds, (1, 0.7, 0.5, 0.35, 0.25)) + tone(wobble * 1.011, seconds, (0.8, 0.5, 0.4)), 1.4)
    air = band(noise(seconds), sweep([(0, 3800), (0.15, 1900), (1, 1400)], seconds), 1.1) * 1.5
    envelope = np.minimum(1, t / 0.006) * np.minimum(1, (seconds - t) / (seconds * 0.22)) * (1 + 0.8 * np.exp(-14 * t))
    return (core * 0.55 + air + 0.7 * rumble(seconds, base * 0.9)) * envelope


def explosion(seconds, depth):
    fall = sweep([(0, 2800), (0.15, 950), (1, 220)], seconds)
    return drive(mix(seconds, (0, 1.0 * thump(seconds, 170, depth, 5)), (0, 1.7 * crack(0.14, 3000, 34)),
                     (0, 3.0 * band(noise(seconds), fall, 0.8) * decay(seconds, 3.6, 0.004))), 1.8)


def dragon():
    """Rugido: duas vozes graves moduladas e sopro; tudo sintetico."""
    seconds = 1.0
    t = time(seconds)
    pitch = sweep([(0, 95), (0.3, 190), (0.6, 150), (1, 62)], seconds)
    growl = tone(pitch, seconds, (1, 0.8, 0.7, 0.5, 0.4, 0.3)) * (0.6 + 0.4 * np.sin(2 * np.pi * 37 * t))
    throat = band(drive(growl + 0.5 * noise(seconds), 1.8), sweep([(0, 420), (0.35, 1150), (1, 380)], seconds), 2.2)
    return (throat * 1.6 + 0.6 * whoosh(seconds, 260, 1500, 1.0, 0.35)) * swell(seconds, 0.3, 0.8)


def awaken():
    """Recolhe por 0,38 s, silencia um instante e abre. Mesmo tempo da animacao."""
    gather = charge(0.36, 70)
    t = time(1.5)
    choir = shimmer(1.5, (262, 393, 524, 786), 1.5) * np.minimum(1, t / 0.08)
    return mix(1.9, (0, gather), (0.38, explosion(1.3, 56)), (0.40, 0.28 * choir))


def rise():
    return mix(0.55, (0, 1.2 * whoosh(0.5, 300, 2600, 1.2, 0.6)), (0, 0.8 * thump(0.3, 190, 90, 12)))


def vanish():
    up = tone(sweep([(0, 420), (1, 2600)], 0.16), 0.16, (1, 0.3)) * swell(0.16, 0.7, 1.2)
    return mix(0.28, (0, 0.5 * up), (0, band(noise(0.22), sweep([(0, 900), (0.7, 6000), (1, 2500)], 0.22), 2) * swell(0.22, 0.6) * 1.5))


def counter():
    return mix(0.75, (0, 0.55 * shimmer(0.75, (880, 1320, 1975, 2640), 6)), (0, 1.2 * crack(0.15, 4200, 36)), (0, 1.2 * thump(0.4, 240, 64, 10)))


def stance():
    t = time(0.6)
    return shimmer(0.6, (523, 784, 1046), 5) * np.minimum(1, t / 0.05)


def loop(signal, fade=0.4):
    """Cruza o fim com o comeco, para repetir sem estalo."""
    n = int(fade * RATE)
    ramp = np.sqrt(np.linspace(0, 1, n))
    head = signal[:n] * ramp + signal[-n:] * ramp[::-1]
    return np.concatenate([head, signal[n:-n]])


def wind():
    seconds = 3.4
    t = time(seconds)
    return loop(band(noise(seconds), 620 + 190 * np.sin(2 * np.pi * 0.7 * t), 0.8) + 0.6 * rumble(seconds, 180))


def aura():
    seconds = 2.4
    t = time(seconds)
    hum = tone(88.0, seconds, (0.4, 0.8, 0.6, 0.4)) + tone(88.5, seconds, (0.3, 0.7, 0.4))
    return loop(hum * 0.4 * (0.8 + 0.2 * np.sin(2 * np.pi * 3 * t)) + 0.9 * band(noise(seconds), 2600 + 700 * np.sin(2 * np.pi * 1.5 * t), 3))


def volley():
    """Um disparo por acerto da Bullet Storm: oito, a cada 0,09 s; o ultimo e maior."""
    def zap(seconds, top, low):
        fall = tone(sweep([(0, top), (1, low)], seconds), seconds, (1, 0.5, 0.3)) * decay(seconds, 26)
        return 0.7 * fall + 1.1 * crack(seconds, 2800, 40) + 0.5 * thump(seconds, 210, 110, 24)
    shots = [(0.02 + i * 0.09, zap(0.12, 1500 + 130 * (i % 3), 330)) for i in range(7)]
    return drive(mix(0.98, *shots, (0.65, 1.3 * zap(0.32, 1250, 170))), 1.5)


def shell():
    return drive(mix(0.55, (0, 1.2 * thump(0.45, 210, 64, 9)), (0, 1.3 * crack(0.12, 2400, 32)), (0, 1.1 * beam(0.40, 96))), 1.3)


def verdict():
    """Fio que engrossa: sobe ate a coluna cair, 0,42 s depois."""
    t = time(0.42)
    note = tone(sweep([(0, 330), (1, 1320)], 0.42), 0.42, (1, 0.4)) * (t / 0.42) ** 1.5
    return note * 0.5 + 0.8 * charge(0.42, 130)


def implode():
    """Energia entrando. Dura o maior recolhimento; nos menores, o disparo corta."""
    t = time(0.78)
    pull = band(noise(0.78), sweep([(0, 500), (1, 3200)], 0.78), 1.6) * (0.35 + 0.65 * t / 0.78)
    hum = tone(sweep([(0, 58), (1, 150)], 0.78), 0.78, (1, 0.7, 0.5)) * (0.4 + 0.6 * t / 0.78)
    return (1.5 * pull + 0.6 * hum) * np.minimum(1, t / 0.05) * np.minimum(1, (0.78 - t) / 0.02)


def sphere():
    t = time(0.70)
    pulse = 0.7 + 0.3 * np.sin(2 * np.pi * 11 * t)
    return mix(0.70, (0, beam(0.70, 64) * pulse), (0, 0.9 * thump(0.4, 170, 58, 9)))


def squeeze():
    return drive(mix(0.26, (0, thump(0.24, 170, 80, 18)), (0, 1.1 * crack(0.2, 900, 22)), (0.03, 0.7 * crack(0.12, 2100, 40))), 1.7)


def crash(seconds, depth):
    """Pancada no piso: mais grave e com pedra caindo depois."""
    rocks = [(0.10 + 0.07 * i, (0.5 - 0.07 * i) * crack(0.12, 700 + 240 * (i % 3), 34)) for i in range(5)]
    return drive(mix(seconds, (0, 1.3 * thump(seconds, 150, depth, 7)), (0, 1.8 * crack(0.3, 480, 12)), *rocks), 1.9)


def blast():
    return mix(0.40, (0, beam(0.40, 104)), (0, 0.9 * whoosh(0.38, 300, 2400, 0.9, 0.3)))


def roar():
    """Duas ondas, como os dois acertos: 0 e 0,20 s."""
    seconds = 1.0
    t = time(seconds)
    pitch = sweep([(0, 120), (0.22, 165), (0.5, 120), (1, 58)], seconds)
    growl = tone(pitch, seconds, (1, 0.9, 0.8, 0.6, 0.5, 0.4)) * (0.55 + 0.45 * np.sin(2 * np.pi * 29 * t))
    throat = band(drive(growl + 0.7 * noise(seconds), 2.0), sweep([(0, 520), (0.25, 980), (1, 300)], seconds), 1.8)
    voice = throat * 1.7 * np.minimum(1, t / 0.02) * np.minimum(1, (seconds - t) / 0.35)
    return drive(mix(seconds, (0, voice), (0, 0.8 * thump(0.3, 150, 62, 12)), (0.20, 1.1 * thump(0.5, 140, 52, 8))), 1.3)


def eruption():
    """Cinco colunas, a cada 0,18 s, sobre um tremor."""
    booms = [(i * 0.18, (0.8 + 0.1 * i) * explosion(0.34, 70 - 4 * i)) for i in range(5)]
    return mix(1.0, (0, 0.9 * rumble(1.0, 130)), *booms)


# Nome -> variantes. Golpes repetidos tem mais de uma para nao soar mecanico.
SOUNDS = {
    "Swing": [swing(420, 2100), swing(380, 1800), swing(480, 2500)],
    "HeavySwing": [whoosh(0.34, 180, 1250, 1.1), whoosh(0.34, 160, 1080, 1.1)],
    "Hit": [hit(1.0, 2300), hit(1.1, 2700), hit(0.92, 2000)],
    "HeavyHit": [heavy_hit(), heavy_hit()],
    "Block": [block()],
    "Dash": [whoosh(0.30, 300, 1700, 0.9, 0.25)],
    "Burst": [mix(0.4, (0, whoosh(0.38, 220, 1900, 0.9, 0.2)), (0, 0.8 * thump(0.3, 150, 60, 13)))],
    "Rise": [rise()],
    "Vanish": [vanish()],
    "Charge": [charge(0.45, 90)],
    "GreatCharge": [charge(0.68, 62)],
    "Beam": [beam(0.60, 118)],
    "GreatBeam": [beam(1.10, 78)],
    "BeamBurst": [explosion(0.8, 68)],
    "GreatBeamBurst": [explosion(1.4, 52)],
    "Dragon": [dragon()],
    "Counter": [counter()],
    "Stance": [stance()],
    "Awaken": [awaken()],
    "TakeOff": [mix(0.55, (0, whoosh(0.5, 200, 1500, 0.9, 0.25)), (0, thump(0.35, 150, 72, 11)))],
    "Land": [mix(0.35, (0, thump(0.3, 150, 74, 14)), (0, 1.5 * crack(0.25, 600, 18)))],
    "Wind": [wind()],
    "Aura": [aura()],
    # Fase 7. Sempre no fim: quem ja enviou o pacote conserva os trechos de antes.
    "Volley": [volley()],
    "Shell": [shell()],
    "Verdict": [verdict()],
    "Pillar": [explosion(1.1, 50)],
    "Implode": [implode()],
    "Nova": [explosion(1.2, 46)],
    "Sphere": [sphere()],
    "SphereBurst": [explosion(1.5, 48)],
    "Squeeze": [squeeze(), squeeze()],
    "Crash": [crash(0.7, 58)],
    "GreatCrash": [crash(1.1, 46)],
    "Blast": [blast()],
    "BlastBurst": [explosion(0.8, 74)],
    "Roar": [roar()],
    "Eruption": [eruption()],
}
LOOPS = {"Wind", "Aura"}
# O Vorbis passa um pouco do pico, e mais nos estouros: eles saem com folga maior.
PEAK = {
    "HeavyHit": 0.64, "BeamBurst": 0.54, "GreatBeamBurst": 0.58,
    "Pillar": 0.56, "Nova": 0.56, "SphereBurst": 0.58, "Crash": 0.62, "GreatCrash": 0.60, "BlastBurst": 0.54, "Eruption": 0.60,
}


def main():
    cursor, pieces, lines = GAP, [np.zeros(int(GAP * RATE))], []
    for name, variants in SOUNDS.items():
        regions = []
        for signal in variants:
            signal = signal / np.max(np.abs(signal)) * PEAK.get(name, 0.75)
            if name not in LOOPS:  # a ponta zerada evita estalo
                n = int(0.006 * RATE)
                signal[-n:] *= np.linspace(1, 0, n)
            seconds = len(signal) / RATE
            regions.append(f"{{ {cursor:.4f}, {cursor + seconds:.4f} }}")
            pieces += [signal, np.zeros(int(GAP * RATE))]
            cursor += seconds + int(GAP * RATE) / RATE
        lines.append(f"\t{name} = {{ {', '.join(regions)} }},")
    sf.write("assets/aurabreak-sons.ogg", np.concatenate(pieces).astype(np.float32), RATE, format="OGG", subtype="VORBIS")
    header = (
        "--!strict\n-- GERADO por tools/sounds.py. Não edite: rode o script de novo.\n"
        "-- Começo e fim, em segundos, de cada som em assets/aurabreak-sons.ogg. Mais de um\n"
        "-- trecho no mesmo nome são variações.\n\n"
    )
    with open("src/client/SoundPack.luau", "w", encoding="utf-8") as file:
        file.write(header + "local SoundPack: { [string]: { { number } } } = {\n" + "\n".join(lines) + "\n}\n\nreturn SoundPack\n")
    print(f"{len(SOUNDS)} sons, {cursor:.1f} s")


if __name__ == "__main__":
    main()
