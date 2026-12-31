#!/usr/bin/env python3
"""La Passerella delle Lucciole (Blocco 36): godot/modelli/luogo_ponte.glb. Il ponte è vivo: i pali erano rami di salice appena tagliati, piantati nel fondo, e hanno messo radici. In cima sono tornati a buttare, e ricadono
sull'acqua. Il corrimano è intrecciato coi loro rami. Ai quattro capi pendono cestini di vimini a goccia, aperti da una parte, col letto di muschio: sono le camere da letto delle lucciole.

    python3 tools/effetti/luogo_ponte.py [--solo ponte_culla --foto CARTELLA --viste=0:6 --ore gn] [--dentro]      # poi tools/banco/importa.sh

Attrezzi e materie sono quelli di borgo.py; metri veri, y in alto. L'impalcato sta nelle coordinate del luogo (il ponte corre lungo x; `quota` è quella su cui cammina il server); i salici hanno l'origine al filo delle assi e il
fuori verso +z. Annotati: `appigli` (dove pende una fronda), `culla` (dove si appende il cestino), `letto` (dove dormono le lucciole).
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (CARBONE, FOGLIA, LEGNO, PAGLIA, STOFFA, TAVOLA, Mucchio, Pezzo, al_vento, annota, asse, corda, griglia, pietra, principale, scolpito, telo, tornito, tronco)  # noqa: E402
from scolpisci import V, capsula, ellissoide, fondi  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "../../godot/modelli/luogo_ponte.glb")
DATI = os.path.join(QUI, "../../godot/dati/luogo_ponte.json")
LUNGO, LARGO = 19.0, 3.4                                # shared/luoghi.js, `ponte`
PALI = [-9.1 + 3.05 * i for i in range(7)]              # a che punto stanno i salici, da una parte e dall'altra
FIANCO = LARGO / 2 + 0.10


def quota(x):
    return 1.0 + 0.35 * np.cos(np.pi * x / LUNGO)


# ------------------------------------------------------------------ l'impalcato e il corrimano
def impalcato():
    """Quarantuno assi consumate in mezzo da chi passa, due rifatte da poco (il legno è ancora chiaro), una che manca; sotto, due travi storte; ai lati i rami di salice intrecciati fra un palo e l'altro. E la canna di uno che pesca,
    appoggiata al corrimano, coi sandali lì accanto: è andato a bagnarsi i piedi."""
    M = Mucchio(); rng = np.random.default_rng(910); passo = LUNGO / 41
    for k in range(41):
        x = -LUNGO / 2 + passo * (k + 0.5)
        if k == 27: continue                                                               # quella che manca
        nuova = k in (12, 30); incl = np.degrees(np.arctan(-0.35 * np.pi / LUNGO * np.sin(np.pi * x / LUNGO))); la = LARGO / 2 + rng.uniform(-0.05, 0.13); q = asse((passo / 2 - rng.uniform(0.012, 0.026), 0.042, la), 911 + k, 0.012, 0.012, TAVOLA, 0.03 if nuova else rng.uniform(0.45, 0.95), rotta=1 if k in (5, 34) else None)
        if not nuova: q = q.copia(p=q.p - np.stack([0 * q.p[:, 0], 0.020 * np.exp(-(q.p[:, 2] / 0.75) ** 2) * (q.p[:, 1] > 0), 0 * q.p[:, 0]], 1))
        M += q.posa((x, float(quota(x)) - 0.045 + rng.uniform(-0.006, 0.006), rng.uniform(-0.04, 0.04)), (0, rng.uniform(-1.6, 1.6), incl + rng.uniform(-0.8, 0.8)))
    for l in (-1, 1):
        xs = np.linspace(-9.6, 9.6, 9); M += tronco([(x, float(quota(x)) - 0.21 + 0.03 * np.sin(i * 2.1 + l), l * (1.22 + 0.05 * np.sin(i * 1.3))) for i, x in enumerate(xs)], [0.125 + 0.015 * np.sin(i * 1.9) for i in range(9)], 960 + l, 8, 0.45, 0.10, ("taglio", "taglio"))
        for i in range(6):                                                                 # i rami intrecciati: tre per volta, a due altezze, che girano uno sull'altro e passano dietro ai pali
            a, b = PALI[i], PALI[i + 1]
            for h, r in ((0.93, 0.024), (0.50, 0.017)):
                for f in range(3 if h > 0.6 else 2):
                    t = np.linspace(-0.045, 1.045, 14); g = 2 * np.pi * (1.5 * t + f / 3) + i; x = a + (b - a) * t; giu = -0.075 * np.sin(np.pi * np.clip(t, 0, 1)) * (1.25 if (i + f) % 3 == 0 else 0.8); m_ = 0.035 + 0.012 * np.sin(i + f)
                    M += tronco(np.stack([x, quota(x) + h + giu + m_ * np.sin(g), l * (FIANCO + 0.02) + m_ * np.cos(g)], 1), [r * (1.1 - 0.35 * u) for u in np.linspace(0, 1, 14)], 970 + i * 10 + f + 5 * l + int(h * 10), 4, 0.24, 0.05, ("punta", "punta"))
    # la canna, il filo, il galleggiante
    x0 = -2.35; y0 = float(quota(x0)); M += tronco([(x0 - 0.35, y0 + 0.02, 1.10), (x0 - 0.05, y0 + 0.96, 1.84), (x0 + 0.35, y0 + 1.86, 2.80), (x0 + 0.85, y0 + 2.30, 3.95)], [0.020, 0.017, 0.011, 0.005], 1010, 5, 0.35, 0.03, ("taglio", "punta"))
    M += tronco([(x0 + 0.85, y0 + 2.30, 3.95), (x0 + 0.95, y0 + 1.0, 4.05), (x0 + 1.02, -0.02, 4.12)], [0.0035] * 3, 1011, 3, 0.9, 0.0, ("niente", "niente"), 0.0, PAGLIA).copia(a=0.1); M += tornito([(0.0, -0.05), (0.022, -0.03), (0.030, 0.0), (0.020, 0.04), (0.005, 0.10), (0.0, 0.105)], 7, 1012, STOFFA, [0.5, 0.5, 0.5, 0.0, 0.0, 0.0], 0.0).posa((x0 + 1.02, -0.045, 4.12), (12, 0, 9))
    for l, g in ((-1, 14), (1, -9)):                                                       # i sandali di paglia
        t = np.linspace(0, 2 * np.pi, 15); so = np.stack([0.048 * np.sin(t) * (1 + 0.18 * np.cos(t)), 0.13 * np.cos(t)], 1); c = V(x0 + 0.42 + 0.085 * l, y0 + 0.003, 1.22 + 0.03 * l); M += pietra(so, 0.020, 0.006, 1015 + l, PAGLIA, 0.55, 0.004, 0.0).posa(c, (0, g, 0)); M += corda([(-0.045, 0.02, -0.02), (-0.030, 0.045, 0.02), (0.0, 0.028, 0.075), (0.030, 0.045, 0.02), (0.045, 0.02, -0.02)], 0.006, 1017 + l, 4, 0.05, STOFFA, 0.05).posa(c, (0, g, 0))
    return M.finisci(0.09, parla="impalcato", lungo=5.0, terra=False)


# ------------------------------------------------------------------ i salici
def getto(M, da, verso, lungo, r, seme, cade, appigli, quanti):
    """Un ramo buttato dalla testa del salice: sale, si piega dal suo stesso peso. Lungo il ramo si annotano gli appigli delle fronde."""
    d = V(*verso) / np.linalg.norm(verso); t = np.linspace(0, 1, 7)[:, None]; P = V(*da) + d * lungo * t + V(0, 1, 0) * (0.30 * lungo * np.sin(np.pi * t * 0.62) - cade * t ** 2.4); M += tronco(P, [r * (1 - 0.80 * u) for u in t[:, 0]], seme, 4, 0.24, 0.05, ("niente", "punta"))
    for u in np.linspace(0.42, 1.0, quanti):
        i = min(int(u * 6), 5); f = u * 6 - i; appigli.append(tuple(P[i] * (1 - f) + P[i + 1] * f))


def salice(quale):
    """Un palo che ha ripreso a vivere: il fusto piantato nel fondo con le sue radici nuove, la testa gonfia dove l'hanno tagliato tante volte, i getti che ricadono verso l'acqua (+z). `porta` (3): quelli ai capi, più vecchi e più alti."""
    porta = quale == 3; seme = 1030 + 40 * quale; rng = np.random.default_rng(seme); M = Mucchio(); alto, r = (2.62, 0.185) if porta else ((1.22, 0.125), (1.08, 0.115), (1.34, 0.130))[quale]; st = rng.uniform(-0.05, 0.05, 4)
    M += tronco([(st[0], -2.45, st[1] - 0.05), (st[1] * 0.6, -1.0, -0.02), (0, 0, 0), (st[2] * 0.7, alto * 0.55, 0.015), (0.0, alto, 0.0)], [r * 1.30, r * 1.16, r, r * 0.94, r * 1.05], seme, 10 if porta else 8, 0.26, 0.13, ("niente", "niente"))
    j = r / 0.12; te = [(r * 0.90, alto - 0.44 * j), (r * 1.06, alto - 0.30 * j), (r * 1.34, alto - 0.14 * j), (r * 1.50, alto), (r * 1.22, alto + 0.11 * j), (r * 0.55, alto + 0.16 * j), (0.0, alto + 0.17 * j)]; M += tornito(te, 10, seme + 1, LEGNO, 0.35, 0.05, onda=lambda g, y: r * (0.20 * np.maximum(0, np.cos(g * 3 + quale)) ** 2 + 0.12 * np.cos(g * 7 + 1.3)) * liscio(alto - 0.42 * j, alto - 0.08, y))
    for k in range(3 if porta else 2):                                                     # le radici: scendono nell'acqua e si aprono
        g = 2 * np.pi * (k + 0.3) / (3 if porta else 2) + rng.uniform(-0.4, 0.4); s, c = np.sin(g), np.cos(g); y0 = -0.55 - 0.15 * k; M += tronco([(s * r * 0.8, y0, c * r * 0.8), (s * 0.30, y0 - 0.32, c * 0.30), (s * 0.46, y0 - 0.95, c * 0.46), (s * 0.70, y0 - 1.55, c * 0.70)], [r * 0.42, r * 0.36, r * 0.26, 0.012], seme + 5 + k, 5, 0.30, 0.12, ("niente", "punta"))
    app = []; n = 13 if porta else 7
    for k in range(n):
        if porta: g = 2 * np.pi * k / n + rng.uniform(-0.2, 0.2); lu, sa, ca = rng.uniform(1.25, 1.85), rng.uniform(0.75, 1.25), rng.uniform(0.75, 1.15)
        else: g = np.radians(-100 + 200 * (k + 0.5) / n + rng.uniform(-9, 9)); lu, sa, ca = rng.uniform(0.72, 1.12), rng.uniform(1.0, 1.7), rng.uniform(0.45, 0.80)
        s, c = np.sin(g), np.cos(g); getto(M, (s * r * 1.0, alto + 0.04, c * r * 1.0), (s, sa, c), lu, r * (0.20 if porta else 0.22), seme + 12 + k, ca, app, 3 if porta else 2)
    nome = "ponte_salice_%s" % "abcp"[quale]; annota("appigli", nome, *app)
    if porta:                                                                              # il ramo grosso che regge il cestino, verso l'interno del ponte e un po' in fuori
        P = [(0.0, alto - 0.10, 0.0), (0.18, alto + 0.10, -0.10), (0.44, alto + 0.10, -0.22), (0.62, alto - 0.04, -0.30)]; M += tronco(P, [0.055, 0.045, 0.036, 0.026], seme + 60, 6, 0.2, 0.10, ("niente", "taglio")); c = V(0.57, alto - 0.03, -0.275); t = np.linspace(0, 2 * np.pi, 9); M += corda(np.stack([0 * t + c[0], c[1] + 0.042 * np.cos(t), c[2] + 0.042 * np.sin(t)], 1), 0.009, seme + 61, 4, 0.10, PAGLIA, 0.3); annota("culla", nome, tuple(c + V(0, -0.04, 0)))
    return M.finisci(0.05, parla=nome, lungo=3.0, terra=False)


def foglioline(P, D, N, lunghi, larghi, a, seme):
    """Tante foglie strette, ognuna un foglio piegato lungo la costola: base, verso, dritto, misure, tinta."""
    n = len(P); D = D / np.linalg.norm(D, axis=1)[:, None]; N = N - D * (N * D).sum(1)[:, None]; N /= np.maximum(np.linalg.norm(N, axis=1), 1e-6)[:, None]; W = np.cross(N, D); L, l = lunghi[:, None], larghi[:, None]; q = np.stack([P, P + D * L * 0.42 + W * l * 0.5 + N * l * 0.18, P + D * L * 0.42 - W * l * 0.5 + N * l * 0.18, P + D * L], 1).reshape(-1, 3)
    i = np.arange(n)[:, None] * 4; f = np.concatenate([i + [0, 1, 2], i + [1, 3, 2]]); uv = np.tile([[0, 0], [0.5, 0.4], [-0.5, 0.4], [0, 1.0]], (n, 1)) * 0.2; nn = np.repeat(N, 4, 0); A = np.repeat(a, 4) + np.tile([-0.06, 0, 0, 0.10], n); s = np.random.default_rng(seme).random()
    return Pezzo(np.concatenate([q, q - nn * 0.0015]), np.concatenate([f, (f + 4 * n)[:, ::-1]]), np.concatenate([uv, uv]), m=FOGLIA, a=np.clip(np.concatenate([A, A]), 0, 1), b=0.6, k=np.concatenate([np.full(4 * n, 1.0), np.full(4 * n, 0.72)]), s=s, n=np.concatenate([nn, -nn]))


def fronda(quale):
    """Una fronda di salice che pende dal suo appiglio: il filo sottile e le foglie strette, a due a due, che si fanno più piccole e più chiare in fondo."""
    seme = 1210 + quale; rng = np.random.default_rng(seme); L, n = ((1.05, 20), (1.55, 28), (0.70, 14))[quale]; t = np.linspace(0, 1, 6)[:, None]; P = np.concatenate([0.10 * np.sin(t * 1.7) * (1 - 0.4 * t), -L * t, 0.05 * np.sin(t * 3.1 + quale)], 1); M = Mucchio(); M += tronco(P, [0.0060, 0.0055, 0.0050, 0.0042, 0.0032, 0.0020], seme, 3, 0.5, 0.0, ("niente", "niente"), 0.0, FOGLIA).copia(a=0.30)
    u = (np.arange(n) + 0.7) / n; i = np.minimum((u * 5).astype(int), 4); f = (u * 5 - i)[:, None]; B = P[i] * (1 - f) + P[i + 1] * f; g = np.pi * np.arange(n) + rng.normal(0, 0.45, n) + quale; F = np.stack([np.sin(g), 0 * g, np.cos(g)], 1)
    M += foglioline(B, F * 0.62 + V(0, -1, 0), F * 0.8 + V(0, 0.7, 0) + rng.normal(0, 0.15, (n, 3)), 0.150 * (1.1 - 0.42 * u) * rng.uniform(0.85, 1.15, n), 0.026 * (1.1 - 0.35 * u), np.clip(0.10 + 0.26 * u + rng.normal(0, 0.05, n), 0, 0.46), seme); return M.finisci(0.03, parla="fronda", lungo=0.5, terra=False)


# ------------------------------------------------------------------ la culla delle lucciole, la soglia
def culla():
    """Il cestino a goccia: vimini vero, che va su e giù; la bocca tonda da una parte (+z), il letto di muschio, il manico col nastro. L'origine è dove si appende."""
    M = Mucchio(); H = 0.52
    ys = np.linspace(-H, -0.022, 25); R = np.interp(ys, [-H, -0.50, -0.45, -0.36, -0.27, -0.18, -0.10, -0.05, 0.0], [0.05, 0.088, 0.138, 0.176, 0.180, 0.148, 0.088, 0.044, 0.024]); fila = np.arange(25); c = V(0, -0.285, 0.165); boc = V(0.100, 0.112, 0.16)
    def vimini(d, lati=30): return lambda g, y: d + 0.0088 * np.where(np.round((np.asarray(y) + H) / (ys[1] - ys[0])).astype(int) % 2, 1, -1) * np.cos(np.asarray(g) * lati / 2)
    for d, m_ in ((0.0, 1), (-0.010, -1)):                                                 # il di fuori e il di dentro: due per ogni stecca, una fila sì e una no
        q = tornito(np.stack([R, ys], 1), 30, 1232, PAGLIA, 0.26 + 0.20 * (fila % 2) + (0.0 if m_ > 0 else 0.35), 0.012, onda=vimini(d)); mez = q.p[q.f].mean(1); tiene = (((mez - c) / boc) ** 2).sum(1) > 1.0; q.f = q.f[tiene]
        if m_ < 0: q.f = q.f[:, ::-1]; q.n = -q.n
        M += q
    t = np.linspace(0, 2 * np.pi, 21); O = np.stack([boc[0] * np.cos(t), c[1] + boc[1] * np.sin(t), 0 * t], 1); O[:, 2] = np.sqrt(np.maximum(np.interp(O[:, 1], ys, R) ** 2 - O[:, 0] ** 2, 0.0)) + 0.002; M += corda(O, 0.0125, 1229, 5, 0.04, PAGLIA, 0.42)
    M += tornito([(0.05, -0.488), (0.102, -0.445), (0.146, -0.380), (0.105, -0.356), (0.050, -0.374), (0.0, -0.368)], 14, 1230, FOGLIA, [0.05, 0.05, 0.22, 0.16, 0.30, 0.20], 0.06, onda=lambda g, y: 0.007 * np.sin(np.asarray(g) * 5) + 0.005 * np.sin(np.asarray(g) * 9 + 1.0))
    M += corda([(0, -0.03, 0), (0.004, 0.0, 0.003), (0, 0.045, 0)], 0.010, 1233, 5, 0.05, PAGLIA, 0.25); t = np.linspace(0, 2 * np.pi, 9)
    for k in range(2): M += corda(np.stack([0.030 * np.cos(t), -0.050 - 0.014 * k + 0 * t, 0.030 * np.sin(t)], 1), 0.0075, 1234 + k, 4, 0.04, STOFFA, 0.02)
    for l, g in ((0.34, 0.35), (0.25, -0.75)):                                             # i capi del nastro: scavalcano la pancia del cestino e pendono di fuori
        t = np.linspace(0, 1, 7)[:, None]; u = np.linspace(-0.5, 0.5, 2)[None]; fuo = 0.036 + 0.165 * np.minimum(t * 2.2, 1) ** 0.8; X = fuo * np.cos(g) - u * 0.026 * np.sin(g); Z = -fuo * np.sin(g) - u * 0.026 * np.cos(g); M += al_vento(telo(np.stack([X, np.broadcast_to(-0.052 - l * t ** 1.5, X.shape), Z], -1), 1240 + int(l * 100), 0.002, STOFFA, 0.02), 0.12)
    annota("letto", "ponte_culla", (0.0, -0.315, 0.02)); return M.finisci(0.02, parla="culla", lungo=0.8, terra=False)


def soglia():
    """I tre lastroni dove si sale sul ponte, lisciati dai piedi. Lungo z, come le assi."""
    M = Mucchio(); rng = np.random.default_rng(1250); z = -1.62
    for k, w in enumerate((1.02, 1.18, 0.96)):
        t = np.linspace(0, 2 * np.pi, 13)[:-1]; e = 0.62; c = np.stack([0.40 * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** e, w / 2 * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** e], 1) * rng.uniform(0.94, 1.03, (12, 1)); M += pietra(c + V(rng.uniform(-0.05, 0.05), z + w / 2), 0.11 + 0.02 * k % 0.03, 0.040, 1251 + k, a=float(rng.uniform(0.2, 0.6)), bomba=0.02, giu=0.25, passo=0.2); z += w + 0.05
    return M.finisci(0.05, parla="soglia", lungo=1.5)


FORME = {"ponte_impalcato": impalcato, **{"ponte_salice_%s" % "abcp"[i]: (lambda i=i: salice(i)) for i in range(4)}, **{"ponte_fronda_%s" % "abc"[i]: (lambda i=i: fronda(i)) for i in range(3)}, "ponte_culla": culla, "ponte_soglia": soglia}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
