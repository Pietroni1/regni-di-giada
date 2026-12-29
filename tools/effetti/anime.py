#!/usr/bin/env python3
"""Le cose che le anime delle armi leggendarie portano nel mondo (godot/script/anime.gd; progetto: note/anime.md).

- serpe: la vipera di Madre delle Serpi. Nasce diritta lungo -z (la testa nell'origine, verso +z), lunga 1; la piega fx_serpe mentre striscia;
- airone: ad ali aperte, il collo raccolto, il becco verso +z, le zampe tese dietro. Le ali le muove fx_uccello (spalla a 9 cm, polso a 61);
- gru: la gru di carta, tutta facce piane; ali con lo stesso shader, che non hanno polso;
- luna: raggio 1, coi crateri scavati davvero; maglia: l'anello della catena che la tiene;
- ramo: un ramo di ciliegio alto due metri e mezzo che si piega verso +x; cresce dal piede alle punte (fx_ramo) e poi fiorisce;
- specchio_1…3: schegge di specchio di giada, con lo spigolo molato;
- piastra, piastra_brace: un petalo del braciere di bronzo della Fornace Chiusa, a un metro dall'asse, e la brace che si vede dalle feritoie;
- stella: la Stella che resta appesa, con la punta lunga in giù;
- foglia, freccia, piuma: l'acero dell'Autunno Fermo, la sua freccia, le penne dell'airone (questi, e la maglia, hanno nei vertici il loro colore vero: fx_pieno).

    python3 tools/effetti/anime.py [--solo serpe,luna] [--foto cartella]        scrive godot/modelli/anime.glb (poi tools/banco/importa.sh)

Colori dei vertici: R = quanta luce arriva, G = 0 quello che brilla (occhi, brace; nel ramo: quando cresce, da 0 il piede a 1 le punte), B = l'altro colore del pezzo.
"""
import argparse, os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, catena, curva, ellissoide, fondi, giro, scrivi_glb, togli  # noqa: E402
from statue import Pezzi, foto, rumore, scolpisci, specchia  # noqa: E402
from corvi import Tela, cala, lungo, unisci  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "anime.glb")


def normali(p, f):
    nf = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); n = np.zeros_like(p)
    for k in range(3):
        np.add.at(n, f[:, k], nf)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def piane(facce, fuori=None):
    """Facce piane, ognuna coi suoi vertici: [(punti, luce, b)]. Un poligono qualsiasi si apre a ventaglio. `fuori`: da che punto devono guardare via."""
    p, n, c, f = [], [], [], []
    for punti, luce, b in facce:
        q = np.array(punti, float); m = np.cross(q[1] - q[0], q[2] - q[0]); m = m / max(np.linalg.norm(m), 1e-12)
        if fuori is not None and m @ (q.mean(0) - V(*fuori)) < 0:
            q, m = q[::-1], -m
        i = len(p); p += list(q); n += [m] * len(q); c += [(luce, 1.0, b, 1.0)] * len(q); f += [(i, i + k, i + k + 1) for k in range(1, len(q) - 1)]
    return np.array(p), np.array(n), np.array(c, float), np.array(f)


def tubo(punti, raggi, lati=7, t0=0.0, t1=1.0, luce=0.8, b=0.0):
    """Un tubo lungo una spezzata; in G quanto si è avanti, da t0 a t1."""
    q = np.array(punti, float); d = np.gradient(q, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); su = np.where(np.abs(d[:1, 1:2]) < 0.9, V(0, 1, 0), V(1, 0, 0))[0]
    p, c = [], []
    for k in range(len(q)):
        su = su - d[k] * (su @ d[k]); su /= np.linalg.norm(su); l = np.cross(d[k], su)
        for j in range(lati):
            a = 2 * np.pi * j / lati; p.append(q[k] + (su * np.cos(a) + l * np.sin(a)) * raggi[k]); c.append((luce * (0.72 + 0.28 * np.cos(a * 3 + k)), t0 + (t1 - t0) * k / (len(q) - 1), b, 1.0))
    f = []
    for k in range(len(q) - 1):
        for j in range(lati):
            a, e = k * lati + j, k * lati + (j + 1) % lati; f += [(a, e, e + lati), (a, e + lati, a + lati)]
    p, f = np.array(p), np.array(f); n = normali(p, f)
    centro = np.repeat(q, lati, 0)
    if ((p - centro) * n).sum() < 0:
        f = f[:, ::-1]; n = -n
    return p, n, np.array(c), f


def dipinta(forma, c0, c1=None, c2=None):
    """Il colore vero al posto della luce: `c0`, che passa a `c1` e a `c2` col canale B; la luce di prima (R) lo scurisce."""
    b = forma[2][:, 2:3]; c = np.tile(V(*c0), (len(b), 1))
    if c1 is not None:
        c = np.where(b < 0.5, c + (V(*c1) - c) * b * 2, V(*c1) + (V(*(c2 or c1)) - V(*c1)) * (b * 2 - 1))
    return forma[0], forma[1], np.hstack([np.clip(c * (0.35 + 0.65 * forma[2][:, :1]), 0, 1), np.ones((len(b), 1))]), forma[3]


def con_uv(forma, uv=None, uv2=None):
    n = len(forma[0]); uv = np.zeros((n, 2)) if uv is None else uv
    return forma[:4] + ((uv,) if uv2 is None else (uv, uv2))


def unisci_uv(*forme):
    esce = [[] for _ in forme[0]]; quanti = 0
    for x in forme:
        for i, a in enumerate(x):
            esce[i].append(a + quanti if i == 3 else a)
        quanti += len(x[0])
    return tuple(np.vstack(a) for a in esce)


# ------------------------------------------------------------------ la serpe
SERPE = 2.6          # la testa è scolpita a grandezza vera, per una serpe lunga così


def _testa_serpe(p):
    q = specchia(p); s = Pezzi()
    s.piu(ellissoide(p, (0, 0.034, 0.085), (0.052, 0.033, 0.085)))
    s.piu(ellissoide(p, (0, 0.029, 0.170), (0.036, 0.023, 0.052)), 0.02)
    s.piu(ellissoide(q, (0.044, 0.018, 0.045), (0.034, 0.029, 0.055)), 0.022)                       # le ghiandole del veleno: da qui la testa a triangolo
    s.piu(catena(p, [(0, 0.022, 0.03), (0, 0.012, -0.05)], [0.040, 0.034], 0.02), 0.03)
    s.piu(catena(q, *curva([(0.030, 0.052, 0.165), (0.044, 0.060, 0.125), (0.046, 0.050, 0.075)], [0.007, 0.011, 0.006], 4), 0.004), 0.006)          # il sopracciglio
    m = (p - V(0, 0.004, 0.02)) @ giro(0, 17) + V(0, 0.004, 0.02); mq = specchia(m)                   # la mandibola, aperta
    s.piu(ellissoide(m, (0, -0.010, 0.100), (0.040, 0.013, 0.086)), 0.004)
    s.piu(ellissoide(mq, (0.033, -0.006, 0.050), (0.024, 0.016, 0.044)), 0.012)
    for z, l in ((0.198, 0.040), (0.182, 0.024)):
        s.piu(catena(q, *curva([(0.018, 0.012, z), (0.019, 0.012 - l * 0.55, z + 0.004), (0.017, 0.012 - l, z - 0.004)], [0.0065, 0.0045, 0.0015], 3), 0.001), 0.002)
    s.piu(ellissoide(q, (0.0475, 0.040, 0.118), (0.0085, 0.0115, 0.0135)), 0.0, 1.0)
    s.meno = None
    return s.fine()


def serpe():
    n, lati = 96, 18
    t = np.linspace(0, 1, n) ** 1.05
    r = np.interp(t, [0, 0.03, 0.08, 0.20, 0.42, 0.62, 0.80, 0.93, 1.0], [0.0128, 0.0128, 0.0150, 0.0235, 0.0290, 0.0262, 0.0165, 0.0062, 0.0014])
    T, A = np.meshgrid(t, np.linspace(0, 1, lati + 1), indexing="ij"); an = A * 2 * np.pi
    R = r[:, None]; co, si = np.cos(an), np.sin(an)
    x = R * si * 1.10; y = R * np.where(co > 0, co * 0.98, co * 0.72) + 0.006 * np.exp(-(T / 0.05) ** 2)          # il ventre è piatto; il collo sale nella testa
    p = np.stack([x, y, -T + 0.004], -1).reshape(-1, 3); i = np.arange(n * (lati + 1)).reshape(n, lati + 1)
    a, b, c, d = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(); f = np.vstack([np.stack([a, b, c], 1), np.stack([a, c, d], 1)]); m = normali(p, f)
    if (m * np.stack([si, co, 0 * co], -1).reshape(-1, 3)).sum() < 0:
        f = f[:, ::-1]; m = -m
    m[i[:, 0]] = m[i[:, -1]] = (m[i[:, 0]] + m[i[:, -1]]) / 2
    col = np.stack([0.55 + 0.45 * np.clip(co * 0.5 + 0.6, 0, 1), 0 * co + 1, 0 * co, 0 * co + 1], -1).reshape(-1, 4)
    corpo = (p, m, col, f, np.stack([A, T], -1).reshape(-1, 2))
    te = cala(_testa_serpe, (-0.11, -0.075, -0.10), (0.11, 0.09, 0.25), 0.0046, 2100); q = te[0] / SERPE
    testa = (q, te[1], te[2], te[3], np.stack([0.5 - 0.5 * np.clip(q[:, 1] * 60, -1, 1), np.full(len(q), -0.01)], -1))
    L = Tela(); g = lambda x, y, z: L.punto(x / SERPE, y / SERPE, z / SERPE, 1.0)          # la lingua
    a0, a1, b0, b1, f0, f1 = g(-0.006, 0.002, 0.16), g(0.006, 0.002, 0.16), g(-0.005, -0.004, 0.26), g(0.005, -0.004, 0.26), g(-0.026, 0.004, 0.330), g(0.026, 0.004, 0.330)
    L.f += [(a0, a1, b1), (a0, b1, b0), (b0, b1, f0), (b0, b1, f1)]; li = L.fine(False); li[2][:, 2] = 1.0
    return unisci_uv(corpo, testa, con_uv(li, np.full((len(li[0]), 2), -0.02)))


# ------------------------------------------------------------------ gli uccelli
def _airone(p):
    q = specchia(p); s = Pezzi()
    s.piu(catena(p, *curva([(0, 0.010, -0.330), (0, 0.004, -0.190), (0, -0.012, 0.020), (0, 0.000, 0.190), (0, 0.004, 0.260)], [0.018, 0.064, 0.094, 0.070, 0.046], 5), 0.03))
    s.piu(catena(p, *curva([(0, 0.004, 0.250), (0, -0.055, 0.345), (0, -0.022, 0.445), (0, 0.058, 0.500), (0, 0.092, 0.575)], [0.044, 0.032, 0.026, 0.026, 0.030], 6), 0.02), 0.03)
    s.piu(ellissoide(p, (0, 0.096, 0.605), (0.031, 0.030, 0.052)), 0.02)
    s.piu(catena(p, *curva([(0, 0.094, 0.640), (0, 0.086, 0.760), (0, 0.070, 0.900)], [0.0185, 0.0125, 0.003], 4), 0.004, (1.35, 1, 1)), 0.010)
    s.piu(catena(q, *curva([(0.012, 0.118, 0.590), (0.018, 0.126, 0.480), (0.024, 0.098, 0.340)], [0.010, 0.0085, 0.003], 5), 0.004), 0.006)          # le due penne del ciuffo
    s.piu(catena(q, *curva([(0.022, -0.050, 0.265), (0.030, -0.110, 0.330), (0.018, -0.150, 0.420)], [0.020, 0.012, 0.003], 4), 0.004), 0.012)          # quelle del petto
    s.piu(catena(q, *curva([(0.030, -0.040, -0.160), (0.034, -0.030, -0.420), (0.032, -0.044, -0.720)], [0.024, 0.0095, 0.008], 5), 0.006), 0.014)      # le zampe tese
    for dx, dy in ((-0.030, 0.0), (0.0, -0.012), (0.030, 0.0)):
        s.piu(catena(q, [(0.032, -0.044, -0.715), (0.032 + dx, -0.050 + dy, -0.830)], [0.0085, 0.003], 0.003), 0.004)
    s.piu(ellissoide(q, (0.026, 0.104, 0.622), (0.008, 0.0085, 0.0095)), 0.0, 1.0)
    return s.fine()


def airone():
    corpo = cala(_airone, (-0.13, -0.19, -0.88), (0.13, 0.16, 0.94), 0.0115, 1500); corpo[2][:, 2] = np.clip((corpo[0][:, 2] - 0.645) / 0.03, 0, 1)          # il becco
    corpo[2][:, 2] = np.maximum(corpo[2][:, 2], np.clip((-0.36 - corpo[0][:, 2]) / 0.06, 0, 1))
    t = Tela()
    davanti, dietro = [(0.060, 0.170), (0.32, 0.250), (0.60, 0.310), (0.84, 0.250)], [(0.060, -0.200), (0.34, -0.235), (0.60, -0.205), (0.76, -0.110)]
    righe = []
    for i in range(10):
        a, b = lungo(davanti, i / 9), lungo(dietro, i / 9); su = 0.020 * np.sin(np.pi * i / 9)
        righe.append([t.punto(*(lambda q: (q[0], su + h, q[1]))(a + (b - a) * k), l) for k, h, l in ((0.0, 0.0, 0.62), (0.16, 0.030, 0.95), (0.55, 0.026, 1.0), (1.0, -0.006, 0.60))])
    for r, q in zip(righe, righe[1:]):
        for k in range(3):
            t.f += [(r[k], q[k], q[k + 1]), (r[k], q[k + 1], r[k + 1])]
    for fila, quante, l, w in ((0.62, 11, 0.120, 0.052), (0.92, 12, 0.150, 0.056)):                  # copritrici e secondarie
        for k in range(quante):
            u = (k + 0.5) / quante; a = lungo(davanti, u); b = lungo(dietro, u); r = a + (b - a) * fila
            t.penna(r + (0, 0.05), r + (0.018 + 0.03 * u, -l - 0.05 * u * (1 if fila > 0.8 else 0.3)), w, 0.030 if fila < 0.8 else 0.012, 0.018 if fila < 0.8 else -0.012, (0.7, 0.9, 1.0) if fila < 0.8 else (0.55, 0.75, 0.95), 0.78)
    quanti = len(t.p); maestre = [(1.270, 0.190), (1.370, 0.080), (1.392, -0.050), (1.340, -0.180), (1.235, -0.282), (1.100, -0.338), (0.960, -0.345)]
    for k, a in enumerate(maestre):
        b = np.array((0.80, 0.235)) + (np.array((0.70, -0.090)) - np.array((0.80, 0.235))) * k / 6; t.penna(b, a, 0.054, 0.014 - 0.003 * k, 0.075 - 0.010 * k, (0.6, 0.8, 1.0), 0.60)
    ali = t.fine(); k = len(t.p); ali[2][quanti:k, 2] = ali[2][k + quanti:, 2] = np.tile([0.0, 0.0, 0.55, 0.55, 1.0], 7)          # le punte scure
    coda = Tela()
    for j in range(4):
        coda.penna((0.014 * j, -0.250), (0.052 * j + 0.005, -0.560 + 0.012 * j * j), 0.044, 0.006 - 0.003 * j, -0.008, largo=0.80)
    return unisci(corpo, ali, coda.fine())


def gru():
    F, B, T, K, L = (0, 0.045, 0.300), (0, 0.045, -0.300), (0, 0.170, 0.0), (0, -0.170, 0.0), (0.150, 0.010, 0.0)
    m = lambda q: (-q[0], q[1], q[2])
    mezza = [([F, T, L], 0.92, 0), ([T, B, L], 0.80, 0), ([F, L, K], 0.62, 0), ([L, B, K], 0.52, 0)]
    # l'ala: due facce lungo la piega, e il lembo che sporge sotto (rosso, com'è la carta dall'altra parte)
    rf, rb, rm, pt, me = (0.030, 0.115, 0.235), (0.030, 0.115, -0.235), (0.050, 0.150, 0.0), (1.0, 0.250, -0.150), (0.55, 0.215, -0.020)
    mezza += [([rf, rm, me], 1.0, 0), ([rf, me, pt], 0.95, 0), ([rm, rb, me], 0.80, 0), ([rb, pt, me], 0.72, 0), ([(0.10, 0.104, -0.215), (0.95, 0.236, -0.165), (0.62, 0.180, -0.215)], 0.8, 1)]
    # il collo e la coda: due lame piegate a tetto
    for z, (qx, qy, qz), l in ((0.19, (0, 0.590, 0.640), 1.0), (-0.19, (0, 0.560, -0.700), 0.86)):
        r0, r1, basso = (0.062, 0.030, z), (0, 0.150, z * 0.80), (0, -0.020, z * 1.55); q = (qx, qy, qz)
        mezza += [([r0, r1, q], l, 0), ([basso, r0, q], l * 0.70, 0)]
    mezza += [([(0.0, 0.590, 0.640), (0.028, 0.530, 0.660), (0, 0.470, 0.900)], 0.95, 1), ([(0.028, 0.530, 0.660), (0.0, 0.490, 0.610), (0, 0.470, 0.900)], 0.7, 1)]
    return piane(mezza + [([m(q) for q in punti][::-1], l * 0.94, b) for punti, l, b in mezza])


# ------------------------------------------------------------------ la luna, la catena, la stella
def luna():
    n, m = 88, 46; rng = np.random.default_rng(11)
    A, B = np.meshgrid(np.linspace(0, 2 * np.pi, n + 1), np.linspace(0, np.pi, m + 1), indexing="ij")
    d = np.stack([np.sin(B) * np.sin(A), np.cos(B), np.sin(B) * np.cos(A)], -1).reshape(-1, 3); h = np.zeros(len(d)); luce = np.ones(len(d))
    mari = np.clip(rumore(d * 1.6 + 4.0, 1.0, 3) * 1.6 - 0.05, 0, 1); luce -= 0.36 * mari; h -= 0.012 * mari
    for k in range(64):
        c = rng.normal(size=3); c /= np.linalg.norm(c); r = 0.05 + 0.30 * rng.random() ** 3.2; a = np.arccos(np.clip(d @ c, -1, 1)) / r
        conca = np.where(a < 1, (a * a - 1) * 0.85, 0) + np.where(a < 0.22, (1 - a / 0.22) * 0.42 * (r > 0.12), 0); orlo = np.exp(-((a - 1.04) / 0.17) ** 2) * 0.62
        h += r * 0.17 * (conca + orlo); luce += np.where(a < 1, -0.17, 0) + orlo * 0.24
        if r > 0.17:                                   # i raggi di polvere chiara attorno ai crateri grandi
            su = np.cross(c, (0.3, 0.8, 0.5)); su /= np.linalg.norm(su); an = np.arctan2(d @ np.cross(c, su), d @ su); luce += 0.17 * np.clip(np.cos(an * 7 + k) + np.cos(an * 11), 0, 1) * np.exp(-np.maximum(a - 1, 0) * 0.9) * (a > 1)
    p = d * (1 + h)[:, None]; i = np.arange((n + 1) * (m + 1)).reshape(n + 1, m + 1)
    a, b, c, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel(); f = np.vstack([np.stack([a, c, b], 1), np.stack([a, e, c], 1)]); nn = normali(p, f)
    if (nn * d).sum() < 0:
        f = f[:, ::-1]; nn = -nn
    nn[i[0]] = nn[i[-1]] = (nn[i[0]] + nn[i[-1]]) / 2; nn[i[:, 0]] = (0, 1, 0); nn[i[:, -1]] = (0, -1, 0)
    return p, nn, np.stack([np.clip(luce, 0.2, 1), np.ones(len(d)), mari, np.ones(len(d))], 1), f


def maglia():
    a = np.linspace(0, 2 * np.pi, 15)[:-1]; q = np.stack([0.30 * np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.8, 0.52 * np.sin(a), 0 * a], 1); q = np.vstack([q, q[:1]])
    return dipinta(tubo(q, [0.095] * len(q), 6, 1.0, 1.0, 0.9), (0.70, 0.77, 0.95))


def stella():
    facce = []; r = 0.150
    punte = [((0, -1, 0), 1.0), ((0, 1, 0), 0.66)] + [((np.sin(a), 0, np.cos(a)), 0.52) for a in np.arange(4) * np.pi / 2] + [((np.sin(a) * 0.8, y, np.cos(a) * 0.8), 0.30) for a in (np.arange(4) + 0.5) * np.pi / 2 for y in (-0.62, 0.62)]
    for d, l in punte:
        d = V(*d); d /= np.linalg.norm(d); u = np.cross(d, (0.0, 0.0, 1.0) if abs(d[2]) < 0.9 else (1.0, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u); k = r * (1.0 if l > 0.4 else 0.62)
        base = [d * r * 0.35 + (u * np.cos(a) + w * np.sin(a)) * k for a in (np.arange(4) + 0.5 * (l < 0.4)) * np.pi / 2]
        facce += [([base[j], base[(j + 1) % 4], d * l], (1.0, 0.66, 0.86, 0.55)[j], 0) for j in range(4)]
    return piane(facce, (0, 0, 0))


# ------------------------------------------------------------------ il ciliegio
def ramo():
    rng = np.random.default_rng(23); pezzi, fiori = [], []
    def legno(punti, raggi, t0, t1, n):
        q, r = curva(punti, raggi, n); f = tubo(q, np.array(r) * (1 + 0.16 * rng.uniform(-1, 1, len(r))), 7 if raggi[0] > 0.03 else 5, t0, t1, 0.75); k = len(f[0])
        pezzi.append(con_uv(f, np.stack([np.zeros(k), np.zeros(k)], 1), np.zeros((k, 2)))); return np.array(q), np.linspace(t0, t1, len(q))
    tronco, tt = legno([(0, -0.25, 0), (0.07, 0.30, 0.03), (-0.10, 0.78, 0.07), (-0.20, 1.24, 0.0), (-0.06, 1.70, -0.07), (0.20, 2.08, -0.05), (0.56, 2.34, 0.02), (0.92, 2.42, 0.06)],
                       [0.085, 0.066, 0.056, 0.049, 0.040, 0.030, 0.019, 0.007], 0.0, 0.62, 4)
    verso = [(-0.8, 0.5, 0.4), (0.5, 0.8, 0.5), (-0.5, 0.7, -0.6), (0.9, 0.25, -0.5), (-0.7, 0.8, 0.3), (0.7, 0.4, 0.75), (0.1, 1.0, -0.6), (0.9, -0.15, 0.5), (0.6, 0.75, -0.6), (0.8, -0.4, -0.3), (0.7, 0.4, 0.5)]
    for k, v in enumerate(verso):
        i = int(len(tronco) * (0.24 + 0.70 * k / len(verso))); a = tronco[i]; v = V(*v); v /= np.linalg.norm(v); l = 0.56 - 0.020 * k + 0.14 * rng.random(); storto = rng.normal(size=3) * 0.10
        q, t = legno([a, a + v * l * 0.38 + storto * 0.6 + (0, 0.03, 0), a + v * l * 0.72 - storto * 0.5 + (0, 0.02, 0), a + v * l + (0, -0.05, 0)], [0.021, 0.014, 0.009, 0.004], tt[i], tt[i] + 0.26, 3)
        for j in range(2, len(q), 1):
            for _ in range(2 if j > 4 else 1):
                fiori.append((q[j] + rng.normal(size=3) * 0.040, t[j]))
        for j in (4, 7):                                       # i rametti
            w = v + rng.normal(size=3) * 0.8; w /= np.linalg.norm(w); g = l * 0.38; z, tz = legno([q[j], q[j] + w * g * 0.5 + (0, 0.02, 0), q[j] + w * g], [0.007, 0.005, 0.002], t[j], t[j] + 0.09, 2)
            fiori += [(z[-1] + rng.normal(size=3) * 0.018, tz[-1]), (z[len(z) // 2] + rng.normal(size=3) * 0.03, tz[len(z) // 2]), (z[-2] + rng.normal(size=3) * 0.035, tz[-2])]
    P, N, C, F, U, W = [], [], [], [], [], []
    for c, t in fiori:                                          # cinque petali a cucchiaio, e il cuore
        asse = rng.normal(size=3) + (0, 0.35, 0); asse /= np.linalg.norm(asse); u = np.cross(asse, (0.31, 0.2, 0.93)); u /= np.linalg.norm(u); w = np.cross(asse, u); r = rng.uniform(0.050, 0.078); tinta = rng.uniform(0.72, 1.0)
        for k in range(5):
            a = 2 * np.pi * (k + rng.uniform(-0.08, 0.08)) / 5; e = u * np.cos(a) + w * np.sin(a); l = np.cross(asse, e); o = len(P)
            for x, y, h, lu in ((0.06, 0.0, 0.05, 0.55), (0.62, 0.40, 0.20, 0.92), (0.62, -0.40, 0.20, 0.92), (1.0, 0.17, 0.34, 1.0), (1.0, -0.17, 0.34, 1.0), (0.86, 0.0, 0.26, 0.86)):
                q = (e * x + l * y + asse * h) * r; P.append(c + q); N.append((asse * 0.8 - e * 0.35 + l * y * 0.4)); C.append((lu * tinta, min(t + 0.10 + 0.08 * tinta, 1.0), 1.0, 1.0)); U.append((x, q[0])); W.append((q[1], q[2]))
            F += [(o, o + 1, o + 5), (o, o + 5, o + 2), (o + 1, o + 3, o + 5), (o + 5, o + 4, o + 2)]
    N = np.array(N); N /= np.linalg.norm(N, axis=1, keepdims=True)
    return unisci_uv(*pezzi, (np.array(P), N, np.array(C), np.array(F), np.array(U), np.array(W)))


# ------------------------------------------------------------------ lo specchio, la fornace
def specchio(seme):
    rng = np.random.default_rng(seme); sagome = {1: [(-0.05, -0.50), (0.13, -0.30), (0.17, 0.02), (0.09, 0.34), (-0.01, 0.50), (-0.13, 0.20), (-0.15, -0.16)], 2: [(0.02, -0.44), (0.18, -0.16), (0.14, 0.18), (0.02, 0.44), (-0.12, 0.26), (-0.17, -0.10)],
              3: [(0.0, -0.36), (0.14, -0.20), (0.20, 0.10), (0.04, 0.36), (-0.14, 0.22), (-0.13, -0.12)]}[seme]
    q = np.array(sagome, float); s, m = 0.020, 0.80; c = q.mean(0); dentro = c + (q - c) * m; facce = []
    for z, verso in ((s, 1), (-s, -1)):
        facce.append(([(x, y, z) for x, y in (dentro if verso > 0 else dentro[::-1])], 0.92 if verso > 0 else 0.80, 0))
        for k in range(len(q)):                                # lo spigolo molato
            j = (k + 1) % len(q); a = [(*dentro[k], z), (*q[k], 0), (*q[j], 0), (*dentro[j], z)]; facce.append((a if verso > 0 else a[::-1], rng.uniform(0.55, 1.0), 1))
    return piane(facce)


R_PIASTRA = 1.0


def _piastra_misure(p):
    a = np.arctan2(p[:, 0], p[:, 2]); r = np.hypot(p[:, 0], p[:, 2]); u = a * R_PIASTRA; y = p[:, 1]
    svasa = R_PIASTRA + 0.20 * np.clip(y / 0.7, 0, 1.3) ** 1.6                                         # si apre in alto, come un calice
    largo = np.interp(y, [-0.02, 0.05, 0.20, 0.38, 0.52, 0.64, 0.74, 0.80], [0.20, 0.27, 0.335, 0.325, 0.265, 0.165, 0.060, 0.0])
    return u, y, r - svasa, np.abs(u) - largo


def _piastra(p):
    u, y, w, fuori = _piastra_misure(p); f2 = np.maximum(fuori * 0.80, -y); s = Pezzi()
    d = np.maximum(np.abs(w) - 0.016, f2)
    for x0, y0, hx, hy in ((0.0, 0.34, 0.030, 0.190), (0.145, 0.27, 0.026, 0.140), (-0.145, 0.27, 0.026, 0.140)):          # le feritoie, a goccia di fiamma
        t = np.clip((y - y0) / hy, -1, 1); d = togli(d, np.maximum(np.abs(u - x0) - hx * np.sqrt(np.maximum(1 - t * t, 0)) * (1 - 0.45 * t) + 0.004, np.abs(y - y0) - hy), 0.010)
    s.piu(d)
    s.piu(np.hypot(np.maximum(np.abs(f2 + 0.022) - 0.006, 0), np.abs(w - 0.012)) - 0.017, 0.008)                               # il cordone sull'orlo
    # le nuvole a ricciolo, sotto e ai lati
    q = np.stack([np.abs(u), y, w - 0.018], 1)
    for cx, cy, r0, giri, da, sp in ((0.232, 0.130, 0.066, 1.15, 1.2, 0.0170), (0.088, 0.560, 0.050, 1.05, 3.6, 0.0140)):
        t = np.linspace(0, 1, 13); a = da + giri * 2 * np.pi * t; k = r0 * (1 - 0.82 * t); s.piu(catena(q, np.stack([cx + k * np.cos(a), cy + k * np.sin(a), 0 * a], 1), list(sp - 0.004 * t), 0.004), 0.004)
    s.piu(catena(q, [(0.0, 0.055, 0.0), (0.150, 0.050, 0.0)], [0.017, 0.010], 0.0), 0.004)
    d, *resto = s.fine(); return (np.maximum(d, y - 0.785),) + tuple(resto)


def piastra():
    return cala(_piastra, (-0.45, -0.06, 0.86), (0.45, 0.86, 1.34), 0.0115, 2300)


def piastra_brace():
    p, c = [], []; righe = np.linspace(0.02, 0.70, 9); m = 9
    for y in righe:
        l = np.interp(y, [-0.02, 0.05, 0.20, 0.38, 0.52, 0.64, 0.74], [0.17, 0.24, 0.30, 0.29, 0.23, 0.13, 0.03])
        for k in range(m):
            a = l * (2 * k / (m - 1) - 1) / R_PIASTRA; r = R_PIASTRA + 0.20 * (y / 0.7) ** 1.6 - 0.040; p.append((np.sin(a) * r, y, np.cos(a) * r)); c.append((1.0, 0.0, 1 - y / 0.7, 1.0))
    f = [q for i in range(len(righe) - 1) for k in range(m - 1) for q in ((i * m + k, i * m + k + 1, (i + 1) * m + k + 1), (i * m + k, (i + 1) * m + k + 1, (i + 1) * m + k))]
    p, f = np.array(p), np.array(f); n = normali(p, f); return p, n, np.array(c), f


# ------------------------------------------------------------------ l'autunno e le piume
def foglia():
    """Una foglia d'acero larga 1: cinque punte coi dentini, piegata lungo la nervatura."""
    mezza = [(0.0, 1.0), (0.055, 0.80), (0.125, 0.78), (0.115, 0.60), (0.19, 0.46), (0.36, 0.66), (0.40, 0.55), (0.56, 0.56), (0.44, 0.36), (0.40, 0.24), (0.60, 0.16), (0.50, 0.10), (0.56, -0.02), (0.32, 0.0), (0.20, -0.06), (0.24, -0.16), (0.06, -0.10), (0.012, -0.06)]
    p, c = [(0, 0, 0.10)], [(0.62, 1, 0, 1)]
    for x, y in mezza + [(-x, y) for x, y in mezza[1:]][::-1]:
        p.append((x, 0.16 * abs(x) - 0.10 * y * y, y - 0.0)); c.append((0.72 + 0.28 * min(1, np.hypot(x, y)), 1, min(1, np.hypot(x, y)), 1))
    n = len(p) - 1; f = [(0, 1 + k, 1 + (k + 1) % n) for k in range(n)]; p, f = np.array(p, float), np.array(f)
    gambo = dipinta(tubo([(0, 0.0, -0.05), (0.02, -0.02, -0.24), (0.05, -0.06, -0.42)], [0.016, 0.013, 0.018], 4, luce=0.9), (0.55, 0.16, 0.05)); m = normali(p, f)
    return unisci(dipinta((p, m * np.sign(m[:, 1:2] + 1e-9), np.array(c, float), f), (1.0, 0.66, 0.12), (1.0, 0.22, 0.03), (0.72, 0.03, 0.03)), gambo)


def freccia():
    """Una freccia lunga un metro, con la punta nell'origine verso -y e tre foglie d'acero al posto delle penne."""
    asta = tubo([(0, 0.05, 0), (0, 0.5, 0), (0, 0.98, 0)], [0.011, 0.012, 0.011], 6, luce=0.8); asta[2][:, 1] = 1; punta = piane([([(np.sin(a) * 0.030, 0.085, np.cos(a) * 0.030), (np.sin(a + 1.5708) * 0.030, 0.085, np.cos(a + 1.5708) * 0.030), (0, -0.04, 0)], 0.6 + 0.4 * (k % 2), 0.0)
        for k, a in enumerate(np.arange(4) * np.pi / 2)], (0, 0.06, 0)); fo = foglia(); esce = [asta, punta]
    asta, punta = dipinta(asta, (0.36, 0.20, 0.10)), dipinta(punta, (0.80, 0.84, 0.92)); esce = [asta, punta]
    for k in range(3):
        a = 2 * np.pi * k / 3; q = fo[0] * 0.150; q = np.stack([q[:, 1], q[:, 2] * -0.95 + 0.86, q[:, 0] + 0.075], 1); g = giro(1, np.degrees(a)); m = fo[1]; c = fo[2]
        esce.append((q @ g.T, np.stack([m[:, 1], -m[:, 2], m[:, 0]], 1) @ g.T, c, fo[3]))
    return unisci(*esce)


def piuma():
    n = 9; p, c, f = [], [], []
    for k in range(n):
        t = k / (n - 1); w = 0.115 * np.sin(np.pi * min(1, 0.08 + t * 0.94)) ** 0.7 * (1 - 0.35 * t); z = t - 0.5; y = 0.10 * (t - 0.5) ** 2 * 4 * 0.6
        for x, l in ((-w, 0.8), (0, 1.0), (w * 0.72, 0.9)):
            p.append((x + 0.05 * t * t, y + 0.10 * abs(x), z)); c.append((l, 1, t, 1))
        if k:
            o = 3 * k; f += [(o - 3, o - 2, o + 1), (o - 3, o + 1, o), (o - 2, o - 1, o + 2), (o - 2, o + 2, o + 1)]
    p, f = np.array(p, float), np.array(f); m = normali(p, f); return dipinta((p, m * np.sign(m[:, 1:2] + 1e-9), np.array(c, float), f), (1.0, 1.0, 1.0), (0.86, 0.93, 1.0), (0.52, 0.68, 1.0))


FORME = {"serpe": serpe, "airone": airone, "gru": gru, "luna": luna, "maglia": maglia, "stella": stella, "ramo": ramo, "specchio_1": lambda: specchio(1), "specchio_2": lambda: specchio(2), "specchio_3": lambda: specchio(3),
         "piastra": piastra, "piastra_brace": piastra_brace, "foglia": foglia, "freccia": freccia, "piuma": piuma}


def main():
    a = argparse.ArgumentParser(); a.add_argument("--foto", default=""); a.add_argument("--solo", default=""); a.add_argument("--uscita", default=USCITA); o = a.parse_args(); fatte = {}
    for nome in [x for x in o.solo.split(",") if x] or list(FORME):
        fatte[nome] = FORME[nome](); p = fatte[nome][0]
        print("%-14s %5d triangoli  da %s a %s" % (nome, len(fatte[nome][3]), np.round(p.min(0), 2), np.round(p.max(0), 2)), flush=True)
        if o.foto:
            foto(o.foto, nome, fatte[nome][:4], 420, {"serpe": ((60, 30), (20, 15), (90, 5)), "airone": ((25, 50), (0, 88), (120, 15)), "gru": ((35, 30), (0, 80), (100, 10)), "piastra": ((15, 8), (50, 20), (180, 5)), "foglia": ((0, 88), (30, 40), (90, 10))}.get(nome, ((25, 12), (100, 10), (205, 24))), (168, 160, 170))
    if not o.solo:
        scrivi_glb(o.uscita, fatte)
        print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB")


if __name__ == "__main__":
    main()
