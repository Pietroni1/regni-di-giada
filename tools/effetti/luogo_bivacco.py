#!/usr/bin/env python3
"""Il Bivacco dei Senza Strada (Blocco 36): godot/modelli/luogo_bivacco.glb. Si erano fermati per una notte, tanto tempo fa. Le ruote del carro hanno messo radici, una ha fatto i fiori. Le tende sono bandiere dei tre regni cucite
insieme: chi sta qui non è più di nessuno. I cartelli li hanno piallati, le scarpe le hanno appese all'ingresso, e la strada, che non serviva più, l'hanno arrotolata accanto al fuoco come un tappeto.

    python3 tools/effetti/luogo_bivacco.py [--solo bivacco_tenda_a --foto CARTELLA --viste=30:12] [--dentro]      # poi tools/banco/importa.sh

Attrezzi e materie sono quelli di borgo.py; metri veri, y in alto, il davanti verso +z. `bivacco_strada` è distesa lungo z (0 = il capo verso il fuoco): la arrotola lo shader (`rotolo` in borgo.gdshader), con gli stessi conti di
`arrotola` qui sotto. Annotati: `appese` (dove pende un paio di scarpe), `fumo`, `nido`.
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (CARBONE, CARTA, FERRO, FOGLIA, LEGNO, LUCE, PAGLIA, PIETRA, RAME, SELCIATO, STOFFA, TAVOLA, Mucchio, Pezzo, al_vento, annota, asse, assesta, celle, corda, griglia, pietra, principale, ritaglia, scolpito, selci,  # noqa: E402
                   semi_sparsi, telo, tono, tornito, tronco)
from scolpisci import V, capsula, ellissoide, fondi  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "../../godot/modelli/luogo_bivacco.glb")
DATI = os.path.join(QUI, "../../godot/dati/luogo_bivacco.json")
LUNGA, LARGA, STRATO, ANIMA = 7.4, 2.2, 0.075, 0.10     # la strada: gli ultimi due valgono anche in borgo.gdshader
VARCO = 7.2                                             # fra i due pali d'entrata
ROSSO, OCRA, PANNA, PETROLIO, INDACO = 0.0, 0.25, 0.5, 0.75, 1.0


# ------------------------------------------------------------------ mattoni
def fiore(P, N, r, a, cuore, seme):
    """Fiori a cinque petali, tutti in un pezzo: dove, verso dove guardano, quanto grandi, che stoffa."""
    rng = np.random.default_rng(seme); es = []
    for p, n in zip(P, N):
        n = V(*n) / np.linalg.norm(n); x = np.cross(n, V(0.3, 1, 0.2)); x /= np.linalg.norm(x); y = np.cross(n, x); g0 = rng.uniform(0, 6.28); R = r * rng.uniform(0.8, 1.2); q, f = [], []
        for i in range(5):
            g = g0 + i * 2 * np.pi / 5; d, t = x * np.cos(g) + y * np.sin(g), y * np.cos(g) - x * np.sin(g); o = len(q); q += [p + d * R * 0.12, p + d * R * 0.62 + t * R * 0.40 + n * R * 0.16, p + d * R * 1.02 + n * R * 0.26, p + d * R * 0.62 - t * R * 0.40 + n * R * 0.16]; f += [(o, o + 1, o + 2), (o, o + 2, o + 3)]
        q, f = np.array(q), np.array(f); m = len(q); nn = np.tile(n, (m, 1)); k = np.tile([0.45, 0.95, 1.0, 0.95], 5)
        es.append(Pezzo(np.concatenate([q, q - nn * 0.001]), np.concatenate([f, (f + m)[:, ::-1]]), np.concatenate([q[:, :2], q[:, :2]]) * 3, m=STOFFA, a=np.tile(np.tile([cuore, a, a, a], 5), 2), b=0.3, k=np.concatenate([k, k * 0.7]), s=rng.random(), n=np.concatenate([nn, -nn])))
    return borgo.unisci(es)


def foglie(P, D, lungo, largo, seme, a=(0.05, 0.40)):
    """Foglie a cuore o a lancia: ognuna due triangoli per faccia, piegati sulla costola."""
    rng = np.random.default_rng(seme); P, D = np.asarray(P, float), np.asarray(D, float); n = len(P); D = D / np.linalg.norm(D, axis=1)[:, None]; N = np.cross(D, np.cross(V(0, 1, 0)[None], D) + rng.normal(0, 0.25, (n, 3))); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-6)[:, None]; N *= np.where(N[:, 1:2] < 0, -1, 1); W = np.cross(N, D)
    L, l = (lungo * rng.uniform(0.75, 1.2, n))[:, None], (largo * rng.uniform(0.8, 1.15, n))[:, None]; q = np.stack([P, P + D * L * 0.38 + W * l * 0.5 + N * l * 0.2, P + D * L * 0.38 - W * l * 0.5 + N * l * 0.2, P + D * L - N * l * 0.15], 1).reshape(-1, 3); i = np.arange(n)[:, None] * 4; f = np.concatenate([i + [0, 1, 3], i + [0, 3, 2]])
    uv = np.tile([[0, 0], [0.1, 0.08], [-0.1, 0.08], [0, 0.2]], (n, 1)); nn = np.repeat(N, 4, 0); A = np.repeat(rng.uniform(*a, n), 4); return Pezzo(np.concatenate([q, q - nn * 0.0015]), np.concatenate([f, (f + 4 * n)[:, ::-1]]), np.concatenate([uv, uv]), m=FOGLIA, a=np.concatenate([A, A]), b=0.6, k=np.concatenate([np.full(4 * n, 1.0), np.full(4 * n, 0.7)]), s=rng.random(), n=np.concatenate([nn, -nn]))


def punti_su(M, a, b, n, seme, quanto=0.012):
    """I punti grossi di chi cuce senza saper cucire: n fili corti di traverso alla cucitura da `a` a `b` (curva di punti (3) e verso (3))."""
    rng = np.random.default_rng(seme)
    for t in (np.arange(n) + 0.5) / n:
        p, d = a(t), b(t); l = 0.045 * rng.uniform(0.7, 1.4); M += tronco([p - d * l, p + V(0, quanto, 0) * 0, p + d * l], [0.006, 0.0075, 0.006], seme + int(t * 1000), 3, 0.2, 0.0, ("niente", "niente"), 0.0, PAGLIA).copia(a=0.2)


# ------------------------------------------------------------------ la strada
def distesa(larga, lunga, seme, frange=True, erba=9):
    """Un pezzo di strada lastricata con la terra dei giunti, il rovescio di stuoia, la cimosa e le frange: come se l'avessero tessuta. Lungo z, da 0 a `lunga`."""
    M = Mucchio(); rng = np.random.default_rng(seme); w = larga / 2 - 0.045; bordo = np.array([(-w, 0.03), (w, 0.03), (w, lunga - 0.03), (-w, lunga - 0.03)]); fila = [(s * (w - 0.075 + rng.uniform(-0.008, 0.008)), z) for s in (-1, 1) for z in np.arange(0.10, lunga, 0.27) + (0.08 if s > 0 else 0)]
    dentro = semi_sparsi(lambda x, z: (abs(x) < w - 0.20) & (z > 0.08) & (z < lunga - 0.08), (-w, 0.0), (w, lunga), 0.285, seme, fila, 0.19); fuori = [(s * (2 * w - w + 0.075), z) for s in (-1, 1) for z in np.arange(0.10, lunga, 0.27)]; semi = np.array(fila + list(map(tuple, dentro)) + fuori); lib = np.array([False] * len(fila) + [True] * len(dentro) + [False] * len(fuori)); semi = assesta(semi, lib)
    C, H, T = [], [], []
    for i, c in enumerate(celle(semi, 0.026)):
        if c is None or i >= len(fila) + len(dentro): continue
        c = ritaglia(c, bordo)
        if c is None or np.ptp(c, 0).min() < 0.07: continue
        solco = 0.007 * np.exp(-((abs(c[:, 0].mean()) - 0.55) / 0.16) ** 2) if larga > 1.5 else 0.0                                                             # le ruote ci sono passate per anni
        C.append(c); H.append(0.050 - solco + rng.uniform(-0.004, 0.004)); T.append(tono(3 if i < len(fila) else rng.choice([0, 0, 0, 1, 1, 2, 4], p=[0.2, 0.2, 0.17, 0.17, 0.1, 0.12, 0.04])))
    M += selci(C, H, T, seme, 0.024, 0.012); n = int(lunga / 0.11) + 1; z, x = np.linspace(0, lunga, n), np.linspace(-larga / 2, larga / 2, 5); X, Z = np.meshgrid(x, z); P = np.stack([X, 0 * X + 0.026, Z], -1); M += griglia(P, np.stack([X, Z + SELCIATO], -1), m=CARBONE, a=0.0, k=0.8).orienta(V(0, 1, 0))
    M += griglia(np.stack([X, 0 * X, Z], -1), np.stack([X * 1.0, Z], -1), m=PAGLIA, a=0.35, k=0.85, b=0.2).orienta(V(0, -1, 0))                              # il rovescio: una stuoia
    for s in (-1, 1): M += corda([(s * larga / 2, 0.014, q) for q in np.linspace(0, lunga, n)], 0.017, seme + 3 + s, 5, 0.12, PAGLIA, 0.25)
    if frange:
        for capo, v in ((0.0, -1), (lunga, 1)):
            for i in range(int(larga / 0.085)):
                xx = -larga / 2 + 0.04 + i * 0.085; l = rng.uniform(0.11, 0.17); M += tronco([(xx, 0.012, capo), (xx + rng.uniform(-0.012, 0.012), 0.010, capo + v * l * 0.5), (xx + rng.uniform(-0.03, 0.03), 0.006, capo + v * l)], [0.011, 0.013, 0.004], seme + 50 + i, 3, 0.2, 0.0, ("niente", "niente"), 0.0, PAGLIA).copia(a=0.2)
    P, D = [], []
    for i in range(erba):                                                                 # nei giunti ci cresce ancora l'erba
        c = V(rng.uniform(-w, w) * 0.9, 0.028, rng.uniform(0.2, lunga - 0.2))
        for j in range(5): P.append(c + V(rng.uniform(-0.03, 0.03), 0, rng.uniform(-0.03, 0.03))); D.append(V(rng.uniform(-0.6, 0.6), 1.0, rng.uniform(-0.6, 0.6)))
    if P: M += foglie(P, D, 0.055, 0.012, seme + 7, (0.05, 0.30))
    return M


def arrotola(p, lunga, rotolo):
    """Quel che sta oltre lunga - rotolo si avvolge come un tappeto: strati spessi STRATO attorno a un'anima vuota. È lo stesso conto di borgo.gdshader."""
    p = np.array(p, float); dove = lunga - rotolo; u = p[:, 2] - dove; q = STRATO / np.pi; R = np.sqrt(ANIMA ** 2 + rotolo * q); r = np.sqrt(ANIMA ** 2 + np.maximum(lunga - p[:, 2], 0) * q); g = (R - r) * 2 / q; h = r - p[:, 1]; su = u > 0
    p[su, 2] = (dove + h * np.sin(g))[su]; p[su, 1] = (R - h * np.cos(g))[su]; return p


def strada():
    return distesa(LARGA, LUNGA, 2200).finisci(0.05, terra=False, parla="strada", lungo=4.0)


# ------------------------------------------------------------------ il carro
def una_ruota(seme, R=0.62, rotti=()):
    """Una ruota da carro, coricata attorno a z: quarti di legno, cerchione di ferro mangiato, razze, mozzo."""
    M = Mucchio(); rng = np.random.default_rng(seme); a = R - 0.085; M += tornito([(a, -0.036), (R, -0.036), (R, 0.036), (a, 0.036), (a, -0.036)], 22, seme, TAVOLA, 0.75, 0.004).posa((0, 0, 0), (90, 0, 0)); M += tornito([(R - 0.002, -0.030), (R + 0.014, -0.030), (R + 0.014, 0.030), (R - 0.002, 0.030)], 22, seme + 1, FERRO, 0.6, 0.003).posa((0, 0, 0), (90, 0, 0))
    for i in range(10):
        if i in rotti: continue
        g = 36 * i + rng.uniform(-1.5, 1.5); M += asse((0.021, 0.028, (a - 0.05) / 2), seme + 5 + i, 0.009, 0.004, TAVOLA, rng.uniform(0.5, 0.9)).posa((0, 0, 0), (0, 0, 0)).copia().piega(lambda p: p + V(0, 0, 0.06 + (a - 0.05) / 2)).posa((0, 0, 0), (0, 0, 0)).piega(lambda p, g=np.radians(g): np.stack([p[:, 2] * np.cos(g) - p[:, 0] * np.sin(g), p[:, 2] * np.sin(g) + p[:, 0] * np.cos(g), p[:, 1]], 1))
    M += tornito([(0.0, -0.13), (0.062, -0.13), (0.075, -0.09), (0.098, -0.045), (0.098, 0.045), (0.075, 0.09), (0.062, 0.13), (0.0, 0.13)], 12, seme + 2, TAVOLA, 0.6, 0.01).posa((0, 0, 0), (90, 0, 0)); return M


def radica(M, c, R, seme, fiorisce):
    """La ruota che ha attecchito: dal cerchio scendono radici che entrano in terra; in cima, se `fiorisce`, è diventata un ciliegio piccolo."""
    rng = np.random.default_rng(seme)
    for i in range(6):
        g = np.radians(-90 + (i - 2.5) * 21 + rng.uniform(-6, 6)); a = c + V(np.cos(g) * R, np.sin(g) * R, 0); v = V(np.cos(g) * 1.6 + rng.uniform(-0.3, 0.3), 0, rng.uniform(-0.8, 0.8)); M += tronco([a + V(0, 0.10, 0), a + V(0, 0.01, 0) + v * 0.05, V(a[0] + v[0] * 0.22, 0.045, a[2] + v[2] * 0.25), V(a[0] + v[0] * 0.42, -0.05, a[2] + v[2] * 0.5)], [0.036, 0.040, 0.030, 0.012], seme + i, 6, 0.12, 0.16, ("niente", "punta"))
    if not fiorisce: return
    P, N, F, D = [], [], [], []
    for i in range(7):
        g = np.radians(90 + (i - 3) * 23 + rng.uniform(-6, 6)); a = c + V(np.cos(g) * (R - 0.02), np.sin(g) * (R - 0.02), 0); d = V(np.cos(g) * 0.8, 0.9 + 0.3 * np.sin(g), np.sign(c[2]) * rng.uniform(0.05, 0.75)); d /= np.linalg.norm(d); l = rng.uniform(0.55, 1.05); q = [a, a + d * l * 0.35 + V(0, 0.02, 0), a + d * l * 0.7 + V(rng.uniform(-0.1, 0.1), 0.06, rng.uniform(-0.1, 0.1)), a + d * l + V(rng.uniform(-0.16, 0.16), 0.02, rng.uniform(-0.16, 0.16))]; M += tronco(q, [0.030, 0.023, 0.015, 0.006], seme + 20 + i, 5, 0.12, 0.14, ("niente", "punta"))
        for j in range(3):
            b = V(*q[1 + j % 2]) * (1 - 0.3 * j) + V(*q[2 + j % 2]) * 0.3 * j; e = d + rng.normal(0, 0.55, 3); e /= np.linalg.norm(e); f = b + e * rng.uniform(0.20, 0.36); M += tronco([b, (b + f) / 2 + V(0, 0.015, 0), f], [0.012, 0.008, 0.003], seme + 60 + i * 3 + j, 3, 0.2, 0.1, ("niente", "punta")); q.append(f)
        for f in q[2:]:
            for j in range(4): e = rng.normal(0, 1, 3) + V(0, 0.5, 0); e /= np.linalg.norm(e); P.append(V(*f) + e * rng.uniform(0.02, 0.07)); N.append(e)
            F.append(f); D.append(rng.normal(0, 1, 3) + V(0, -0.3, 0))
    M += fiore(P, N, 0.055, 0.90, 0.02, seme + 90); M += foglie(F, D, 0.075, 0.034, seme + 91, (0.20, 0.45))


def carro():
    """Lungo x, il timone verso +x. Quattro ruote radicate, quella davanti a destra è fiorita; sul telone il muschio e un nido; dalla sponda di dietro sporgono le strade che non usano più."""
    M = Mucchio(); rng = np.random.default_rng(2300); H = 0.98
    for i in range(7): M += asse((1.72, 0.030, 0.105), 2301 + i, 0.010, 0.012, TAVOLA, rng.uniform(0.6, 1.0)).posa((rng.uniform(-0.03, 0.03), H, -0.66 + 0.22 * i), (rng.uniform(-0.6, 0.6), 0, 0))
    for z in (-0.50, 0.50): M += asse((1.60, 0.065, 0.050), 2310 + int(z * 10), 0.012, 0.01, TAVOLA, 0.9).posa((0, H - 0.09, z))
    for z in (-0.76, 0.76):
        for k in range(2): M += asse((1.72, 0.095, 0.020), 2315 + k + int(z * 10), 0.010, 0.010, TAVOLA, rng.uniform(0.55, 0.95)).posa((0, H + 0.14 + 0.215 * k, z * 1.03), (rng.uniform(-3, 3), 0, rng.uniform(-0.5, 0.5)))
        for x in (-1.55, -0.55, 0.50, 1.55): M += asse((0.030, 0.29, 0.026), 2320 + int(x * 9), 0.008, 0.004, TAVOLA, 0.85).posa((x, H + 0.21, z * 1.085), (0, 0, rng.uniform(-2, 2)))
    ru = [(1.12, 0.93, False), (-1.12, 0.93, False), (1.12, -0.93, False), (-1.12, -0.93, True)]
    for i, (x, z, fio) in enumerate(ru):
        c = V(x, 0.57, z); M += (q := una_ruota(2330 + 20 * i, 0.60, (3,) if i == 2 else ())) and [p.posa(c, (0, rng.uniform(-3, 3), rng.uniform(0, 30))) for p in q.pezzi]; radica(M, c, 0.60, 2420 + 100 * i, fio)
    for x in (-1.12, 1.12): M += tronco([(x, 0.57, -0.96), (x, 0.57, 0.96)], [0.042, 0.042], 2410 + int(x), 7, 0.5, 0.04, ("taglio", "taglio"))
    # il timone è a terra, e il convolvolo se lo prende
    for z in (-0.24, 0.24): M += tronco([(1.60, H - 0.16, z), (2.05, 0.42, z * 1.1), (2.72, 0.06, z * 0.8)], [0.050, 0.046, 0.034], 2412 + int(z * 10), 7, 0.25, 0.09, ("niente", "taglio"))
    M += asse((0.022, 0.030, 0.36), 2416, 0.008, 0.006, TAVOLA, 0.7).posa((2.42, 0.22, 0), (0, 0, -30))
    # le centine e il telone, che si affloscia fra l'una e l'altra
    xs = [-1.55, -0.78, 0.0, 0.78, 1.50]; arco = lambda g, r=1.0: V(0, H + 0.36 + 1.28 * r * np.sin(g) ** 0.8, 0.79 * r * np.cos(g) * (1 + 0.14 * np.sin(g)))
    for i, x in enumerate(xs): M += tronco([V(x, 0, 0) + arco(max(1e-3, g)) for g in np.linspace(0, np.pi - 1e-3, 9)], [0.022] * 9, 2425 + i, 5, 0.3, 0.05, ("niente", "niente"))
    toppe = [PANNA, PANNA, ROSSO, PANNA, PANNA]; cu = np.linspace(-1.72, 1.62, 5)
    for k in range(4):
        u, g = np.linspace(cu[k], cu[k + 1] + 0.03, 7), np.linspace(0.10, np.pi - 0.10, 15); U, G = np.meshgrid(u, g); pancia = np.array([min(abs(q - x) for x in xs) for q in u]) / 0.39; r = 1.035 - 0.055 * np.clip(pancia, 0, 1)[None] * np.sin(G) ** 0.5 + 0.012 * np.sin(U * 9 + G * 4); P = np.stack([U, H + 0.36 + 1.28 * r * np.sin(G) ** 0.8, 0.79 * r * np.cos(G) * (1 + 0.14 * np.sin(G))], -1); P[0, :, 1] -= 0.10 + 0.05 * np.sin(u * 6); P[-1, :, 1] -= 0.09 + 0.05 * np.sin(u * 5 + 1); M += telo(P, 2430 + k, 0.014, STOFFA, toppe[k], np.clip(pancia, 0, 1)[None] * 0.3 + 0 * U)
        if k: x = cu[k]; punti_su(M, lambda t, x=x: V(x, 0, 0) + arco(0.25 + t * (np.pi - 0.5), 1.055), lambda t: V(1, 0, 0), 15, 2440 + 40 * k)
    # il nido, in cima, con tre uova
    c = V(0.42, H + 0.36 + 1.29, 0.10); M += tornito([(0.0, -0.03), (0.13, -0.02), (0.185, 0.05), (0.165, 0.10), (0.125, 0.075), (0.09, 0.02), (0.0, 0.0)], 12, 2560, PAGLIA, [0.5, 0.5, 0.35, 0.2, 0.4, 0.6, 0.6], 0.06, onda=lambda g, y: 0.014 * np.sin(np.asarray(g) * 9 + np.asarray(y) * 60)).posa(c, (0, 0, 6))
    for i in range(9): g = rng.uniform(0, 6.28); M += tronco([c + V(0.15 * np.sin(g), 0.05, 0.15 * np.cos(g)), c + V(0.24 * np.sin(g + 0.7), 0.04 + rng.uniform(0, 0.05), 0.24 * np.cos(g + 0.7))], [0.006, 0.003], 2565 + i, 3, 0.3, 0.0, ("niente", "punta"), 0.0, PAGLIA)
    for i in range(3): g = i * 2.1 + 0.4; M += tornito([(0.0, -0.036), (0.024, -0.026), (0.030, 0.0), (0.021, 0.027), (0.0, 0.042)], 8, 2575 + i, STOFFA, PETROLIO, 0.0).posa(c + V(0.042 * np.sin(g), 0.045, 0.042 * np.cos(g)), (60, 40 * i, 20))
    annota("nido", "bivacco_carro", tuple(c + V(0, 0.08, 0)))
    # le strade di scorta, sulla sponda di dietro: una lastricata e una di terra battuta con l'erba in mezzo
    for l, lu, z, x, giro, se in ((1.10, 4.2, -0.02, -1.52, 0, 2600), (0.90, 2.6, -0.74, -1.66, 2, 2640)):
        for p in distesa(l, lu, se, True, 4).pezzi: M += p.piega(lambda w, lu=lu: arrotola(w, lu, lu - 0.02)).posa((x, H + 0.034, z), (0, giro, 0))
    return M.finisci(0.07, parla="carro", lungo=3.0)


# ------------------------------------------------------------------ le tende
def tenda(quale):
    """Una canadese fatta con tre bandiere: aperta davanti (+z). Le strisce sono larghe un braccio e cucite coi punti grossi; le toppe coprono gli stemmi."""
    seme = 2700 + 100 * quale; rng = np.random.default_rng(seme); M = Mucchio(); col = [(ROSSO, OCRA, INDACO), (PETROLIO, ROSSO, OCRA), (OCRA, INDACO, ROSSO)][quale]; W, Zd, Zf = 1.72, -1.52, 1.50; alto = lambda z: 1.98 + 0.17 * (z - Zd) / (Zf - Zd) - 0.07 * np.sin(np.pi * (z - Zd) / (Zf - Zd))
    def lato(s, u, z): return np.stack([s * (W * u ** 1.0 + 0.02), alto(z) * (1 - u) + 0.05 * u - 0.10 * np.sin(np.pi * u) * (0.6 + 0.4 * np.sin(np.pi * (z - Zd) / (Zf - Zd))) + 0.010 * np.sin(z * 7 + u * 5), z + 0 * u], -1)
    cu = np.linspace(Zd, Zf, 4)
    for s in (-1, 1):
        for k in range(3):
            z, u = np.linspace(cu[k], cu[k + 1] + 0.03, 6), np.linspace(0, 1, 9); Z, U = np.meshgrid(z, u); P = lato(s, U, Z); P[-1, :, 0] += s * 0.03 * np.sin(z * 11); M += telo(P if s > 0 else P[:, ::-1], seme + k + (5 if s > 0 else 0), 0.012, STOFFA, col[k] if s > 0 else col[(k + 1) % 3], np.sin(np.pi * U) * 0.15)
            if k: punti_su(M, lambda t, s=s, x=cu[k]: lato(s, np.array(0.06 + 0.88 * t), np.array(x + 0.015)) + V(s * 0.012, 0.010, 0), lambda t: V(0, 0, 1), 13, seme + 20 + 10 * k + (40 if s > 0 else 0))
        for k in range(2):                                                                 # le toppe, dove c'erano gli stemmi
            z0, u0 = cu[k] + rng.uniform(0.35, 0.6), rng.uniform(0.32, 0.55); a, b = rng.uniform(0.17, 0.25), rng.uniform(0.10, 0.14); Z, U = np.meshgrid(np.linspace(z0 - a, z0 + a, 4), np.linspace(u0 - b, u0 + b, 4)); P = lato(s, U, Z) + V(s * 0.014, 0.012, 0); M += telo(P if s > 0 else P[:, ::-1], seme + 60 + k, 0.006, STOFFA, col[(k + 2) % 3] if s > 0 else col[k], np.full((4, 4), 0.35))
            for (zz, uu, ver) in ((z0 - a, u0, V(0, 0, 1)), (z0 + a, u0, V(0, 0, 1)), (z0, u0 - b, V(s * 0.7, -0.7, 0)), (z0, u0 + b, V(s * 0.7, -0.7, 0))): p = lato(s, np.array(uu), np.array(zz)) + V(s * 0.02, 0.018, 0); M += tronco([p - ver * 0.05, p + ver * 0.05], [0.006, 0.006], seme + 70 + k, 3, 0.2, 0.0, ("niente", "niente"), 0.0, PAGLIA)
        for z in (Zd, -0.5, 0.5, Zf):                                                      # i tiranti e i picchetti
            a = lato(s, np.array(0.93), np.array(z)); b = V(s * (W + 0.42), 0.03, z * 1.12); M += corda([a, (a + b) / 2 - V(0, 0.015, 0), b], 0.007, seme + 80 + int(z * 3), 3, 0.3, PAGLIA, 0.3); M += tronco([b + V(s * 0.05, 0.14, 0), b - V(s * 0.03, 0.12, 0)], [0.018, 0.010], seme + 84 + int(z * 3), 5, 0.3, 0.05, ("taglio", "punta"))
    # il fondo chiuso, e davanti un lembo legato su e uno che si muove
    u, t = np.linspace(-1, 1, 7), np.linspace(0, 1, 7); U, T = np.meshgrid(u, t); P = np.stack([U * W * T + 0.0, alto(Zd) * (1 - T) + 0.05 * T, Zd - 0.06 * np.sin(np.pi * T) * (1 - U ** 2)], -1); M += telo(P[:, ::-1], seme + 90, 0.012, STOFFA, col[1])
    t = np.linspace(0, 1, 8)[:, None]; u = np.linspace(0, 1, 5)[None]; P = np.stack([0.06 + (0.50 * t ** 0.8 + 0.42 * u * t) * 1.02, alto(Zf) * (1 - t) - 0.04 + 0.10 * t + 0 * u, Zf + 0.02 + 0.07 * np.sin(t * 5 + u * 4) * t], -1); M += al_vento(telo(P, seme + 91, 0.010, STOFFA, col[2]), 0.35)
    q = [lato(-1, np.array(x), np.array(Zf)) + V(0.05, -0.01, 0.05) for x in (0.10, 0.38, 0.66, 0.94)]; M += tronco(q, [0.05, 0.075, 0.080, 0.055], seme + 92, 7, 0.14, 0.10, ("taglio", "taglio"), 0.0, STOFFA).copia(a=col[0])
    for x in (0.30, 0.62): p = lato(-1, np.array(x), np.array(Zf)) + V(0.05, -0.01, 0.05); g = np.linspace(0, 2 * np.pi, 8); M += corda(np.stack([p[0] + 0.085 * np.cos(g), p[1] + 0.060 * np.cos(g), p[2] + 0.088 * np.sin(g)], 1), 0.008, seme + 93, 3, 0.1, PAGLIA, 0.2)
    for z, s in ((Zf + 0.05, 1), (Zd - 0.05, 1)):                                          # i pali incrociati ai due capi, e il colmo
        for v in (-1, 1): M += tronco([(v * (W + 0.02), -0.12, z), (0.02 * v, alto(z) - 0.02, z + 0.03 * v), (-v * 0.24, alto(z) + 0.27, z + 0.05 * v)], [0.040, 0.034, 0.024], seme + 95 + v, 7, 0.30, 0.10, ("niente", "taglio"))
        g = np.linspace(0, 4 * np.pi, 15); M += corda(np.stack([0.062 * np.cos(g), alto(z) + 0.005 + 0.018 * np.sin(g * 0.5) + 0.012 * g / 6, z + 0.062 * np.sin(g)], 1), 0.010, seme + 97, 4, 0.08, PAGLIA, 0.25)
    M += tronco([(0, alto(Zd) - 0.035, Zd - 0.18), (0, alto(0.0) - 0.035, 0), (0, alto(Zf) - 0.035, Zf + 0.20)], [0.030, 0.032, 0.028], seme + 98, 6, 0.4, 0.06, ("taglio", "taglio"))
    # dentro: il pagliericcio con la coperta tirata, il cuscino schiacciato
    X, Z = np.meshgrid(np.linspace(-1.05, -0.30, 6), np.linspace(-1.25, 0.65, 10)); M += telo(np.stack([X, 0.13 + 0.030 * np.sin(X * 9 + Z * 3) * np.sin(Z * 4) - 0.11 * (np.abs((X + 0.675) / 0.375) ** 6), Z], -1)[::-1], seme + 99, 0.02, STOFFA, col[2]); M += asse((0.25, 0.055, 0.13), seme + 101, 0.045, 0.03, PAGLIA, 0.2).copia(m=STOFFA, a=PANNA).posa((-0.68, 0.19, -1.02), (0, 6, 0))
    return M.finisci(0.05, parla="tenda", lungo=2.5)


# ------------------------------------------------------------------ l'ingresso
def filo():
    """La corda fra i due pali, coi punti dove pendono le scarpe. Lungo x, i capi a quota zero: così dondola attorno alla retta che li unisce."""
    M = Mucchio(); y = lambda x: -0.52 * (1 - (2 * x / VARCO) ** 2); xs = np.linspace(-VARCO / 2, VARCO / 2, 19); M += corda([(x, y(x), 0) for x in xs], 0.015, 2801, 5, 0.3, PAGLIA, 0.35); q = [-3.05, -2.62, -2.24, -1.78, -1.36, -0.95, -0.50, -0.08, 0.36, 0.80, 1.22, 1.66, 2.10, 2.50, 2.98]; annota("appese", "bivacco_filo", *[(x, y(x), 0) for x in q]); return M.finisci(0.05, terra=False, parla="filo", lungo=2.0)


def scarpe(quale):
    """Un paio di scarpe consumate, legate fra loro per i lacci e gettate sulla corda. L'origine è dove il laccio passa sulla corda."""
    seme = 2820 + 10 * quale; M = Mucchio(); rng = np.random.default_rng(seme)
    for l, giu, g in ((-1, 0.27, 12), (1, 0.36, -20)):
        c = V(0.055 * l, -giu, 0.012 * l)
        if quale == 0:                                                                     # sandali di paglia, uno senza un laccio
            t = np.linspace(0, 2 * np.pi, 15); so = np.stack([0.045 * np.sin(t) * (1 + 0.18 * np.cos(t)), 0.125 * np.cos(t)], 1); M += pietra(so, 0.018, 0.006, seme + l, PAGLIA, 0.5, 0.004, 0.0).posa(c + V(0, -0.12, 0), (78, g, 0)); M += corda([c + V(-0.04, -0.09, 0.0), c + V(0.0, -0.13, 0.05), c + V(0.04, -0.09, 0.0)], 0.006, seme + 3 + l, 4, 0.05, STOFFA, ROSSO)
        else:                                                                              # stivaletti: di cuoio i grandi, di stoffa ricamata quelli di un bambino
            z = 1.0 if quale == 1 else 0.62
            def f(p, c=c, z=z, l=l):
                q = (p - c) / z; q = np.stack([q[:, 0], q[:, 1] + 0.10, q[:, 2]], 1); gam = capsula(q, V(0, 0.10, 0), V(0, -0.05, 0.004), 0.050, 0.043); pie = fondi(capsula(q, V(0, -0.085, -0.012), V(0.0, -0.095, 0.105), 0.043, 0.035), gam, 0.03); boc = capsula(q, V(0, 0.20, 0), V(0, 0.06, 0), 0.043, 0.036); d = np.maximum(pie, -boc); d = np.maximum(d, q[:, 1] - 0.105 - 0.012 * np.sin(q[:, 2] * 60)); suo = np.maximum(pie - 0.007, q[:, 1] + 0.118); d = np.minimum(d, np.maximum(suo, -0.135 - q[:, 1])); return d * z, {"m": np.where(suo < pie - 0.001, CARBONE if quale == 1 else PAGLIA, STOFFA), "a": np.where(q[:, 1] > 0.085, PANNA, OCRA if quale == 1 else ROSSO)}
            M += scolpito(f, tuple(c + V(-0.07, -0.26, -0.08) * z), tuple(c + V(0.07, 0.03, 0.17) * z), 0.0062 * (0.8 + 0.2 * z), 460 if quale == 1 else 330, luce=(0.01, 0.03, 0.07), largo=0.02, seme=seme).piega(lambda p, c=c, g=np.radians(g * 2): c + np.stack([(p - c)[:, 0] * np.cos(g) + (p - c)[:, 2] * np.sin(g), (p - c)[:, 1], (p - c)[:, 2] * np.cos(g) - (p - c)[:, 0] * np.sin(g)], 1))
        M += corda([(0.004 * l, 0.012, 0), (0.030 * l, -giu * 0.5, 0.004), tuple(c + V(-0.015 * l, 0.012, 0.0))], 0.0045, seme + 6 + l, 3, 0.2, PAGLIA, 0.25)
    return M.finisci(0.02, terra=False, parla="scarpe", lungo=0.6)


def palo():
    """Uno dei due pali dell'entrata: storto, coi sassi al piede, il braccio per la lanterna. La corda si lega a 3,3 metri."""
    M = Mucchio(); M += tronco([(0.03, -0.3, 0), (0.0, 0.8, 0.02), (0.05, 2.0, -0.01), (0.0, 3.3, 0.0), (-0.02, 3.62, 0.02)], [0.115, 0.100, 0.085, 0.070, 0.058], 2860, 9, 0.28, 0.14, ("niente", "taglio")); M += tronco([(0.0, 3.05, 0), (-0.32, 3.16, 0.02), (-0.66, 3.05, 0.0)], [0.040, 0.034, 0.022], 2861, 6, 0.2, 0.12, ("niente", "taglio")); g = np.linspace(0, 6 * np.pi, 22)
    M += corda(np.stack([0.085 * np.cos(g), 3.24 + 0.006 * g, 0.085 * np.sin(g)], 1), 0.012, 2862, 4, 0.1, PAGLIA, 0.3); rng = np.random.default_rng(2863)
    for i in range(6): a = i * 1.05 + rng.uniform(-0.2, 0.2); t = np.linspace(0, 2 * np.pi, 9)[:-1]; r = rng.uniform(0.09, 0.15); M += pietra(np.stack([r * np.cos(t) * rng.uniform(0.8, 1.2, 8), r * np.sin(t) * rng.uniform(0.8, 1.2, 8)], 1), rng.uniform(0.08, 0.16), 0.04, 2864 + i, a=float(rng.uniform(0.2, 0.7)), bomba=0.03, giu=0.1).posa((0.24 * np.cos(a), 0.0, 0.24 * np.sin(a)), (rng.uniform(-8, 8), 0, rng.uniform(-8, 8)))
    annota("gancio", "bivacco_palo", (-0.62, 3.02, 0.0)); return M.finisci(0.06, parla="palo", lungo=2.0)


def elmo():
    """Un elmo capovolto, appeso per i lacci, con una candela dentro: la lanterna del Bivacco. L'origine è il gancio."""
    M = Mucchio(); y0 = -0.62
    M += tornito([(0.0, y0), (0.030, y0 + 0.006), (0.085, y0 + 0.035), (0.135, y0 + 0.095), (0.152, y0 + 0.155), (0.156, y0 + 0.180), (0.215, y0 + 0.205), (0.222, y0 + 0.213), (0.214, y0 + 0.219), (0.150, y0 + 0.196), (0.142, y0 + 0.155), (0.124, y0 + 0.098), (0.075, y0 + 0.045), (0.0, y0 + 0.020)], 18, 2900, FERRO, [0.2, 0.2, 0.3, 0.3, 0.4, 0.5, 0.2, 0.1, 0.2, 0.5, 0.6, 0.7, 0.8, 0.8], 0.012, onda=lambda g, y: 0.005 * np.cos(np.asarray(g) * 8) * (np.asarray(y) < y0 + 0.17))
    M += tornito([(0.0, y0 - 0.075), (0.010, y0 - 0.060), (0.024, y0 - 0.020), (0.030, y0 + 0.006)], 8, 2901, RAME, 0.3, 0.0); M += tornito([(0.155, y0 + 0.150), (0.163, y0 + 0.156), (0.163, y0 + 0.172), (0.156, y0 + 0.178)], 18, 2902, RAME, 0.5, 0.0)
    for i in range(3): g = i * 2.094 + 0.5; s, c = np.sin(g), np.cos(g); M += corda([(0.200 * s, y0 + 0.212, 0.200 * c), (0.10 * s, -0.20, 0.10 * c), (0.0, 0.0, 0.0)], 0.006, 2904 + i, 4, 0.2, PAGLIA, 0.3)
    M += tornito([(0.0, y0 + 0.03), (0.042, y0 + 0.03), (0.040, y0 + 0.135), (0.030, y0 + 0.150), (0.0, y0 + 0.146)], 9, 2908, CARTA, 0.1, 0.03, onda=lambda g, y: 0.004 * np.sin(np.asarray(g) * 5)).copia(m=STOFFA, a=PANNA); M += tornito([(0.0, y0 + 0.150), (0.013, y0 + 0.172), (0.011, y0 + 0.200), (0.0, y0 + 0.250)], 7, 2909, LUCE, 0.75, 0.0); M.lume((0, y0 + 0.19, 0), 0.05, 1.0, 0.8); return M.finisci(0.03, terra=False, parla="elmo", lungo=0.8)


# ------------------------------------------------------------------ i cartelli
def freccia(M, y, gradi, lungo, seme, nuova, storta=0.0):
    """Un cartello di legno a punta, senza niente scritto: ci è passata la pialla."""
    w = 0.085; c = np.array([(-0.10, -w), (lungo - 0.11, -w * 1.03), (lungo, 0.0), (lungo - 0.11, w), (-0.10, w * 0.96), (-0.085, 0.01)])
    for v in (1, -1): q = pietra(c * V(1, v, 0)[:2], 0.013, 0.007, seme, TAVOLA, 0.04 if nuova else 0.62, 0.0, 0.0); q.uv = q.uv[:, ::-1]; M += q.posa((0, 0, 0), (90 * v, 0, 0)).posa((0, 0, 0.073)).posa((0, y, 0), (0, gradi, storta))          # il dritto e il rovescio
    for x in (0.0, 0.05): M += tornito([(0.0, 0.012), (0.010, 0.010), (0.012, 0.0)], 6, seme + 1, FERRO, 0.6, 0.0).posa((x, 0, 0), (90, 0, 0)).posa((0, 0, 0.076)).posa((0, y, 0), (0, gradi, storta))


def cartelli(quale):
    """Il palo coi cartelli piallati. Tre gruppi, che il vento gira ognuno per conto suo; il palo è a parte."""
    M = Mucchio(); rng = np.random.default_rng(2950 + quale)
    for i in range(4): freccia(M, 1.18 + 0.150 * (3 * i + quale) + rng.uniform(-0.02, 0.02), 137.5 * (3 * i + quale) + rng.uniform(-12, 12), rng.uniform(0.62, 0.92), 2951 + 10 * quale + 3 * i, rng.random() < 0.65, rng.uniform(-7, 7))
    return M.finisci(0.03, terra=False, parla="cartelli", lungo=1.2)


def cartelli_palo():
    M = Mucchio(); M += tronco([(0.0, -0.3, 0.0), (0.0, 1.2, 0.0), (0.0, 2.95, 0.0), (0.02, 3.12, 0.01)], [0.075, 0.052, 0.046, 0.020], 2990, 8, 0.3, 0.05, ("niente", "punta")); rng = np.random.default_rng(2991)
    for i in range(16):                                                                    # i trucioli ai piedi
        g, d = rng.uniform(0, 6.28), rng.uniform(0.12, 0.62); t = np.linspace(0, rng.uniform(3, 7), 7)[:, None]; r = 0.022; P = np.stack([np.concatenate([r * np.cos(t), r * np.cos(t)], 1), np.concatenate([r + r * np.sin(t), r + r * np.sin(t)], 1), np.concatenate([t * 0.010, t * 0.010 + 0.024], 1)], -1); M += telo(P, 2992 + i, 0.001, TAVOLA, 0.02).posa((d * np.cos(g), 0.012, d * np.sin(g)), (0, rng.uniform(0, 360), 0))
    return M.finisci(0.04, parla="palo", lungo=1.5)


# ------------------------------------------------------------------ attorno al fuoco
def lancia(M, a, b, seme, punta=True, r=0.017):
    a, b = V(*a), V(*b); d = (b - a) / np.linalg.norm(b - a); M += tronco([a, (a + b) / 2 + V(0.006, 0, 0.006), b], [r, r * 0.95, r * 0.85], seme, 6, 0.5, 0.04, ("taglio", "taglio"))
    if punta: q = tornito([(0.0, -0.02), (0.016, 0.0), (0.014, 0.05), (0.030, 0.085), (0.020, 0.17), (0.0, 0.27)], 6, seme + 1, FERRO, 0.35, 0.0, schiaccia=(1.0, 0.36)); y = d; x = np.cross(y, V(0, 0, 1)); x /= np.linalg.norm(x); z = np.cross(x, y); R = np.stack([x, y, z], 1); q.p = q.p @ R.T + b; q.n = q.n @ R.T; M += q


def pentola():
    """Tre lance legate in cima, e lo scudo martellato a conca che fa da pentola: la borchia è rimasta in fondo. Sotto, due braci."""
    M = Mucchio(); rng = np.random.default_rng(3000)
    for i in range(3): g = i * 2.094 + 0.3; s, c = np.sin(g), np.cos(g); lancia(M, (0.56 * s, 0.0, 0.56 * c), (-0.10 * s, 2.12, -0.10 * c), 3001 + 2 * i, True)
    g = np.linspace(0, 8 * np.pi, 26); M += corda(np.stack([0.055 * np.cos(g), 1.74 + 0.004 * g, 0.055 * np.sin(g)], 1), 0.011, 3010, 4, 0.08, PAGLIA, 0.25); y0 = 0.52
    M += tornito([(0.0, y0 - 0.05), (0.045, y0 - 0.045), (0.070, y0 - 0.015), (0.080, y0), (0.24, y0 + 0.045), (0.36, y0 + 0.14), (0.405, y0 + 0.235), (0.420, y0 + 0.245), (0.410, y0 + 0.260), (0.350, y0 + 0.16), (0.23, y0 + 0.065), (0.0, y0 + 0.03)], 20, 3011, FERRO, [0.1, 0.1, 0.2, 0.7, 0.8, 0.6, 0.3, 0.1, 0.1, 0.5, 0.6, 0.6], 0.012, onda=lambda g, y: 0.007 * np.sin(np.asarray(g) * 7 + np.asarray(y) * 30)); M += tornito([(0.0, 0.0), (0.075, 0.0), (0.079, 0.012), (0.075, 0.018)], 12, 3012, RAME, 0.4, 0.0).posa((0, y0 - 0.012, 0), (180, 0, 0))
    M += tornito([(0.0, y0 + 0.168), (0.18, y0 + 0.166), (0.352, y0 + 0.162)], 20, 3013, PAGLIA, 0.55, 0.0)                                                                                 # la zuppa
    for i in range(7): g, d = rng.uniform(0, 6.28), rng.uniform(0.05, 0.27); M += tornito([(0.0, 0.0), (0.030, 0.006), (0.022, 0.020), (0.0, 0.026)], 6, 3014 + i, STOFFA, float(rng.choice([OCRA, PANNA, ROSSO])), 0.05).posa((d * np.cos(g), y0 + 0.158, d * np.sin(g)), (rng.uniform(-20, 20), 0, rng.uniform(-20, 20)))
    for i in range(3): g = i * 2.094 + 1.2; s, c = np.sin(g), np.cos(g); M += corda([(0.405 * s, y0 + 0.248, 0.405 * c), (0.16 * s, 1.22, 0.16 * c), (0.0, 1.76, 0.0)], 0.0075, 3022 + i, 4, 0.2, FERRO, 0.4)
    M += tronco([(0.18, y0 + 0.12, 0.10), (0.36, y0 + 0.40, 0.22), (0.47, y0 + 0.62, 0.29)], [0.012, 0.011, 0.013], 3026, 5, 0.3, 0.03, ("niente", "taglio"))
    for i in range(6): g = i * 1.047 + rng.uniform(-0.2, 0.2); M += tronco([(0.30 * np.sin(g), 0.03, 0.30 * np.cos(g)), (0.05 * np.sin(g + 0.4), 0.10, 0.05 * np.cos(g + 0.4))], [0.034, 0.028], 3030 + i, 6, 0.12, 0.12, ("taglio", "punta"), 0.95)
    for i in range(9): g, d = rng.uniform(0, 6.28), rng.uniform(0.0, 0.22); M += tornito([(0.0, 0.0), (0.040, 0.012), (0.030, 0.040), (0.0, 0.052)], 6, 3040 + i, CARBONE, 0.9, 0.12).posa((d * np.sin(g), 0.01, d * np.cos(g)), (rng.uniform(-30, 30), 0, 0))
    M.lume((0, 0.12, 0), 0.24, 0.9, 0.9); annota("fumo", "bivacco_pentola", (0, y0 + 0.20, 0)); return M.finisci(0.04, parla="pentola", lungo=1.5)


def panni():
    """La rastrelliera delle armi: adesso ci si stendono i panni. Una camicia rattoppata, un paio di calzoni, due calze diverse; una spada fa da molletta."""
    M = Mucchio(); rng = np.random.default_rng(3100); H = 1.52
    for x in (-0.86, 0.86):
        for z in (-1, 1): M += tronco([(x + 0.03 * z, -0.08, 0.36 * z), (x, H - 0.02, 0.03 * z), (x - 0.02 * z, H + 0.16, -0.05 * z)], [0.034, 0.030, 0.022], 3101 + z + int(x * 3), 6, 0.3, 0.08, ("niente", "taglio"))
    M += tronco([(-1.12, H + 0.02, 0), (0.0, H - 0.015, 0), (1.12, H + 0.03, 0)], [0.026, 0.028, 0.024], 3108, 6, 0.3, 0.06, ("taglio", "taglio"))
    def panno(x0, x1, giu, col, seme, stringe=lambda t: 1.0 + 0 * t, vento=0.05):
        t, u = np.linspace(0, 1, 8)[:, None], np.linspace(0, 1, 6)[None]; m = (x0 + x1) / 2; X = m + (x0 + (x1 - x0) * u - m) * stringe(t); return al_vento(telo(np.stack([X, H + 0.012 - giu * t + 0 * u, 0.034 + 0.022 * np.sin(u * 9 + t * 3) * t], -1), seme, 0.007, STOFFA, col), vento)
    M += panno(-0.72, -0.18, 0.74, PANNA, 3110, lambda t: 1.0 + 0.10 * np.abs(t - 0.4))
    for s, x in ((-1, -0.80), (1, -0.10)):                                                 # le maniche
        t, u = np.linspace(0, 1, 6)[:, None], np.linspace(0, 1, 3)[None]; M += al_vento(telo(np.stack([x + (u - 0.5) * (0.17 - 0.05 * t) + s * 0.06 * t, H + 0.01 - 0.56 * t + 0 * u, 0.045 + 0.02 * np.sin(t * 5)+ 0 * u], -1), 3112 + s, 0.007, STOFFA, PANNA), 0.05)
    X, Y = np.meshgrid(np.linspace(-0.56, -0.40, 3), np.linspace(H - 0.34, H - 0.50, 3)); M += telo(np.stack([X, Y, 0 * X + 0.062], -1), 3114, 0.004, STOFFA, PETROLIO)
    for l in (0, 1): M += panno(0.10 + 0.21 * l, 0.30 + 0.21 * l, 0.86, INDACO, 3116 + l, lambda t: 1.0 - 0.18 * t)
    for x, c, l in ((0.66, ROSSO, 0.34), (0.80, OCRA, 0.40)): M += panno(x - 0.05, x + 0.05, l, c, 3120 + int(x * 10), lambda t: 1.0 + 0.3 * (t > 0.75))
    M += asse((0.022, 0.42, 0.005), 3130, 0.003, 0.0, FERRO, 0.35).posa((0.0, H - 0.14, 0.075), (4, 0, 3)); M += asse((0.075, 0.012, 0.014), 3131, 0.004, 0.0, RAME, 0.4).posa((-0.015, H + 0.27, 0.10), (0, 0, 3)); M += tronco([(-0.017, H + 0.28, 0.10), (-0.026, H + 0.44, 0.112)], [0.014, 0.013], 3132, 6, 0.3, 0.0, ("taglio", "taglio"), 0.0, STOFFA).copia(a=ROSSO); return M.finisci(0.04, parla="panni", lungo=1.5)


def frisia():
    """Un cavallo di frisia fatto con le lance di tre eserciti, spezzate e legate in croce attorno a un tronco. Il convolvolo se l'è preso."""
    M = Mucchio(); rng = np.random.default_rng(3200); M += tronco([(-1.62, 0.58, 0), (-0.5, 0.62, 0.02), (0.6, 0.60, -0.02), (1.62, 0.63, 0)], [0.085, 0.092, 0.088, 0.075], 3201, 9, 0.3, 0.14, ("taglio", "taglio"))
    for i in range(8):
        x = -1.40 + 0.40 * i; z = 1 if i % 2 else -1; a, b = V(x + rng.uniform(-0.05, 0.05), -0.05, 0.48 * z), V(x + rng.uniform(-0.12, 0.12), 1.18 + rng.uniform(-0.14, 0.12), -0.50 * z); rotta = i in (2, 5)
        if rotta: b = a + (b - a) * 0.80
        lancia(M, a, b, 3210 + 3 * i, not rotta, 0.019)
        if rotta: d = (b - a) / np.linalg.norm(b - a); M += borgo.schegge(b, d, V(1, 0, 0), 0.02, 5, 3240 + i, 0.1)
        g = np.linspace(0, 3 * np.pi, 11); M += corda(np.stack([x + 0.03 * np.sin(g * 0.5), 0.60 + 0.105 * np.cos(g), 0.105 * np.sin(g)], 1), 0.009, 3250 + i, 3, 0.1, STOFFA, [ROSSO, OCRA, INDACO][i % 3])
    t = np.linspace(0, 1, 34); g = t * 2 * np.pi * 4.5 + 0.6; r = 0.115 + 0.05 * np.sin(t * 23); v = np.stack([-1.55 + 2.9 * t, 0.60 + r * np.cos(g), r * np.sin(g)], 1); v[0] = (-1.62, -0.05, 0.22); v[1] = (-1.58, 0.30, 0.18); M += tronco(v, [0.011] * 33 + [0.004], 3260, 4, 0.2, 0.05, ("niente", "punta"))
    P = v[2:] + rng.normal(0, 0.03, (32, 3)); n = P - np.stack([P[:, 0], 0 * P[:, 0] + 0.60, 0 * P[:, 0]], 1); D = n + rng.normal(0, 0.05, n.shape) + V(0, 0.03, 0); M += foglie(np.concatenate([P, P + rng.normal(0, 0.05, P.shape)]), np.concatenate([D, D + rng.normal(0, 0.08, D.shape)]), 0.115, 0.095, 3261, (0.05, 0.36))
    for i in range(0, 32, 3): d = n[i] + V(0, 0.06, 0); d /= np.linalg.norm(d); q = tornito([(0.0, 0.0), (0.007, 0.012), (0.012, 0.045), (0.040, 0.070), (0.036, 0.071), (0.0, 0.020)], 8, 3265 + i, STOFFA, PANNA, 0.0); y = d; x = np.cross(y, V(0.2, 0.1, 1)); x /= np.linalg.norm(x); z = np.cross(x, y); R = np.stack([x, y, z], 1); q.p = q.p @ R.T + P[i] + d * 0.03; q.n = q.n @ R.T; M += q
    return M.finisci(0.05, parla="frisia", lungo=2.0)


def stendardo():
    """L'asta alta dei Senza Strada: uno stendardo bianco, senza niente sopra."""
    M = Mucchio(); M += tronco([(0, -0.3, 0), (0.03, 2.0, 0.01), (0.0, 4.2, 0.0), (0.02, 6.25, 0.0)], [0.085, 0.072, 0.058, 0.036], 3300, 8, 0.4, 0.07, ("niente", "punta")); M += tronco([(-0.10, 5.92, 0.05), (1.30, 5.98, 0.05)], [0.026, 0.020], 3301, 6, 0.4, 0.05, ("taglio", "taglio"))
    t, u = np.linspace(0, 1, 16)[:, None], np.linspace(0, 1, 7)[None]; sf = 0.20 * np.abs(np.sin(u * 7.3 + 1.0)) + 0.10 * np.sin(u * 17); P = np.stack([0.08 + 1.12 * u + 0.02 * np.sin(t * 9), 5.95 - (3.7 - sf) * t, 0.075 + 0.05 * np.sin(u * 5 + t * 4) * t], -1); M += al_vento(telo(P, 3302, 0.010, STOFFA, PANNA), 0.4)
    for i in range(6): x = 0.12 + 0.21 * i; g = np.linspace(0, 2 * np.pi, 7); M += corda(np.stack([x + 0 * g, 5.955 + 0.036 * np.cos(g), 0.055 + 0.036 * np.sin(g)], 1), 0.007, 3310 + i, 3, 0.1, PAGLIA, 0.25)
    annota("cima", "bivacco_stendardo", (0.02, 6.28, 0.0)); return M.finisci(0.05, parla="stendardo", lungo=2.5)


FORME = {"bivacco_strada": strada, "bivacco_carro": carro, "bivacco_tenda_a": lambda: tenda(0), "bivacco_tenda_b": lambda: tenda(1), "bivacco_tenda_c": lambda: tenda(2), "bivacco_filo": filo, "bivacco_scarpe_a": lambda: scarpe(0), "bivacco_scarpe_b": lambda: scarpe(1), "bivacco_scarpe_c": lambda: scarpe(2),
         "bivacco_palo": palo, "bivacco_elmo": elmo, "bivacco_cartelli_a": lambda: cartelli(0), "bivacco_cartelli_b": lambda: cartelli(1), "bivacco_cartelli_c": lambda: cartelli(2), "bivacco_cartelli_palo": cartelli_palo, "bivacco_pentola": pentola, "bivacco_panni": panni, "bivacco_frisia": frisia, "bivacco_stendardo": stendardo}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
