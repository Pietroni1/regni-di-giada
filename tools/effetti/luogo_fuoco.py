#!/usr/bin/env python3
"""I fuochi per riposare (Blocco 36): godot/modelli/luogo_fuoco.glb. Il falò vero (cerchio di sassi anneriti, ceppi arsi a capanna, un letto di brace) e le cose di chi ci si è fermato: il tronco spianato per
sedersi, la coperta arrotolata, la cuccuma sul sasso caldo, il ramo storto con la lanterna. Li usano il Fuoco delle Tre Pietre (coi tre vecchi di luogo_vecchi.py), il Fuoco del Barcaiolo e il Bivacco.

    python3 tools/effetti/luogo_fuoco.py [--solo fuoco_falo --foto CARTELLA --viste=20:22 --ore gn] [--dentro]      # poi tools/banco/importa.sh

Attrezzi e materie sono quelli di borgo.py; metri veri, y in alto. Il falò sta nell'origine, largo 95 centimetri di raggio (Fuoco.falo lo ingrandisce).
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (ARGILLA, CARBONE, FERRO, FOGLIA, LACCA, LEGNO, LUCE, ORO, PAGLIA, PIETRA, STOFFA, TAVOLA, Mucchio, Pezzo, al_vento, annota, asse, corda, griglia, penna, pietra, principale, ruota, scolpito, segui, telo,  # noqa: E402
                   tornito, tronco, unisci, verso)
from fantoccio import anello as anello_, fili  # noqa: E402
from scolpisci import V, ellissoide, fondi  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "../../godot/modelli/luogo_fuoco.glb")
DATI = os.path.join(QUI, "../../godot/dati/luogo_fuoco.json")


def sasso(r, alto, seme, a=0.4, stira=1.25, m=PIETRA):
    """Un sasso tondo da cerchio di fuoco: il contorno mai uguale, i canti consumati."""
    rng = np.random.default_rng(seme + 60); n = 9; t = np.linspace(0, 2 * np.pi, n + 1)[:-1] + rng.uniform(-0.18, 0.18, n); q = r * rng.uniform(0.84, 1.12, n)
    return pietra(np.stack([np.cos(t) * q * stira, np.sin(t) * q], 1), alto, r * 0.42, seme, m, a, r * 0.16, 0.05)


def braciere_di_sassi():
    """Il falò spento a metà e riacceso cento volte. Le fiamme, il fumo e la luce li mette Fuoco.falo."""
    M = Mucchio(); rng = np.random.default_rng(3)
    # il letto di cenere e brace: un mucchio basso, coi grumi
    ra = np.array([0.0, 0.14, 0.28, 0.42, 0.56, 0.70, 0.84, 0.98]); g = np.linspace(0, 2 * np.pi, 27); R, G = np.meshgrid(ra, g, indexing="ij"); P = np.stack([R * np.sin(G), 0 * R, R * np.cos(G)], -1); q = P.reshape(-1, 3)
    h = 0.17 * liscio(0.90, 0.10, R) + 0.075 * (rumore(q, 5.5, 4).reshape(R.shape) - 0.45) * liscio(0.98, 0.7, R) - 0.03 * (R > 0.9); P[..., 1] = h; P[:, -1] = P[:, 0]
    caldo = np.clip(1.15 * liscio(0.72, 0.18, R) * (0.35 + 1.1 * rumore(q, 7.0, 9).reshape(R.shape)), 0, 1); M += griglia(P, m=CARBONE, a=caldo.reshape(-1), s=0.31).orienta(V(0, 1, 0))
    for k in range(34):                                                                    # i tizzoni
        t, d = rng.uniform(0, 2 * np.pi), 0.10 + 0.56 * np.sqrt(rng.random()); r = rng.uniform(0.028, 0.062); arde = np.clip(1.1 - d * 1.3 + rng.uniform(-0.2, 0.3), 0, 1); y = 0.17 * float(liscio(0.90, 0.10, np.array([d]))[0])
        M += asse((r * 1.5, r * 0.7, r * 0.85), 100 + k, r * 0.4, 0.010, CARBONE, arde).posa((np.sin(t) * d, y + 0.015, np.cos(t) * d), tuple(rng.uniform(0, 360, 3) * V(0.12, 1, 0.12)))
    M.conta("brace")
    # il cerchio: tredici sassi, uno scivolato fuori, dentro anneriti
    for k in range(13):
        t = 2 * np.pi * k / 13 + rng.uniform(-0.05, 0.05); r = rng.uniform(0.165, 0.225); al = rng.uniform(0.20, 0.33); d = 0.95 + rng.uniform(-0.03, 0.05) + (0.24 if k == 9 else 0.0); inclina = rng.uniform(4, 15) * (-1 if k != 9 else 1.6)
        M += sasso(r, al, 200 + k, rng.uniform(0.05, 0.75)).posa((0, 0, 0), (0, rng.uniform(-22, 22), 0)).posa((np.sin(t) * d, -0.03, np.cos(t) * d), verso(V(np.sin(t), 0, np.cos(t))) @ ruota((inclina, 0, 0)))
        if k % 3 == 0:
            M += sasso(r * 0.55, al * 0.52, 230 + k, rng.uniform(0.3, 0.9)).posa((np.sin(t + 0.23) * (d + 0.24), -0.02, np.cos(t + 0.23) * (d + 0.24)), (0, rng.uniform(0, 360), 0))
    M.conta("sassi")
    # i ceppi a capanna, arsi in punta; due sono crollati, e uno è appena stato messo
    for k, (t, da, su, r) in enumerate(((0.25, 0.66, 1.06, 0.088), (1.42, 0.62, 1.14, 0.075), (2.70, 0.68, 0.98, 0.094), (3.95, 0.64, 1.10, 0.080), (5.20, 0.67, 1.02, 0.085))):
        a = V(np.sin(t) * da, 0.05, np.cos(t) * da); b = V(np.sin(t + 0.5) * -0.07, su, np.cos(t + 0.5) * -0.07); m = (a + b) / 2 + V(np.sin(t + 1.6), 0.2, np.cos(t + 1.6)) * 0.035
        M += tronco([a, m, b], [r, r * 0.92, r * 0.52], 300 + k, 9, 0.17, 0.16, ("taglio", "rotto"), 0.92)
        c = (a * 0.45 + b * 0.55); M += tronco([c - (b - a) * 0.10, c + (b - a) * 0.16], [r * 0.93, r * 0.80], 320 + k, 9, 0.09, 0.10, ("niente", "niente"), 1.0, CARBONE).copia(a=0.85)            # dove la brace lo sta mangiando
    M += tronco([(0.62, 0.13, 0.50), (0.12, 0.20, 0.10), (-0.36, 0.17, -0.26)], [0.080, 0.078, 0.062], 340, 9, 0.17, 0.12, ("taglio", "rotto"), 0.85); M += tronco([(-0.70, 0.12, 0.34), (-0.18, 0.24, 0.02), (0.34, 0.19, -0.32)], [0.072, 0.072, 0.058], 341, 9, 0.17, 0.12, ("taglio", "rotto"), 0.88)
    M += tronco([(-0.30, 0.10, 1.34), (-0.12, 0.30, 0.86), (0.04, 0.42, 0.30)], [0.070, 0.074, 0.064], 342, 9, 0.2, 0.12, ("taglio", "rotto"), 0.25)
    M.lume((0, 0.55, 0), 3.4, 2.6, 0.25); M.lume((0, 0.95, 0), 4.2, 1.6, 0.4); M.conta("ceppi"); return M.finisci(0.05, parla="falò", lungo=3.0)


def panca():
    """Il tronco di chi si siede: spianato con l'accetta, lucido in mezzo, coi nomi intagliati; su un capo la coperta piegata."""
    M = Mucchio(); M += tronco([(-0.98, 0.31, 0.02), (0.0, 0.335, 0.0), (0.98, 0.30, -0.02)], [0.235, 0.225, 0.240], 11, 15, 0.22, 0.06, ("taglio", "taglio"), 0.0, schiaccia=1.12)
    L = np.linspace(-0.88, 0.88, 13); W = np.linspace(-1, 1, 5); X, Z = np.meshgrid(L, W, indexing="ij"); largo = 0.185 * (1 - 0.10 * (X / 0.9) ** 2) * (1 + 0.05 * np.sin(X * 9)); P = np.stack([X, 0.566 - 0.022 * np.exp(-((X - 0.1) / 0.45) ** 2) - 0.010 * np.abs(Z) ** 3 + 0.004 * np.sin(X * 23 + Z), Z * largo], -1)
    M += griglia(P, uv=np.stack([Z * largo + 3, X + 21], -1), m=TAVOLA, a=0.12, s=0.42).orienta(V(0, 1, 0))
    for x in (-0.62, 0.60):                                                                # i due ceppi che lo tengono
        M += tronco([(x, 0.10, -0.33), (x + 0.02, 0.10, 0.34)], [0.115, 0.108], 20 + int(x * 10), 9, 0.3, 0.10, ("taglio", "taglio"), 0.0)
    for k, (x, l, g) in enumerate(((-0.62, 0.10, 20), (-0.55, 0.08, -35), (-0.44, 0.11, 8), (0.38, 0.09, -12), (0.46, 0.10, 40), (0.55, 0.07, 0))):          # le tacche di chi è passato
        M += asse((0.006, 0.002, l / 2), 30 + k, 0.001, 0.0, TAVOLA, 0.98).posa((x, 0.5675 - 0.022 * np.exp(-((x - 0.1) / 0.45) ** 2), 0.02), (0, g, 0))
    # la coperta piegata in quattro
    for k in range(3):
        u = np.linspace(-0.17, 0.17, 6); v = np.linspace(-0.27, 0.27, 9); U, W2 = np.meshgrid(u, v, indexing="ij"); giu = 0.16 * np.clip(np.abs(W2) - 0.19, 0, 1) ** 1.2 * 6; y = 0.585 + 0.026 * k - giu * (1 - 0.12 * k) + 0.006 * np.sin(U * 21 + k * 2 + W2 * 7)
        M += telo(np.stack([0.70 + U * (1 - 0.05 * k) + 0.01 * k, y, W2 * (1 - 0.03 * k)], -1), 40 + k, 0.020, STOFFA, (0.75, 0.0, 0.75)[k])
    # il muschio e tre funghi sul capo in ombra
    for k, (x, z, h) in enumerate(((-0.93, 0.21, 0.10), (-0.86, 0.25, 0.075), (-0.98, 0.17, 0.060))):
        M += tornito([(0.012, 0.0), (0.010, h * 0.7), (0.012, h * 0.86)], 7, 50 + k, STOFFA, 0.5, 0.05).posa((x, 0.30, z)); M += tornito([(0.0, h * 0.80), (h * 0.42, h * 0.82), (h * 0.44, h * 0.92), (h * 0.28, h * 1.10), (0.0, h * 1.18)], 10, 53 + k, STOFFA, 0.0, 0.05).posa((x, 0.30, z), (6 * k, 0, 8 - 9 * k))
    M += fili((-0.55, 0.02, 0.24), (0, 1, 0.3), 22, 0.22, 0.32, 60, 0.014, (0.30, 0.0, 0.05), 0.4).copia(m=FOGLIA, a=0.3); M += fili((0.45, 0.02, -0.26), (0, 1, -0.3), 18, 0.20, 0.32, 61, 0.014, (0.40, 0.0, 0.05), 0.4).copia(m=FOGLIA, a=0.2)
    return M.finisci(0.04, parla="panca", lungo=3.0)





def fagotto():
    """Le cose di chi si è fermato: il giaciglio arrotolato a metà, la sacca con la ciotola legata, il bastone da viaggio."""
    M = Mucchio(); t = np.linspace(0, 1, 34); passo = 0.018                                    # la stuoia: distesa per un metro e mezzo, poi una chiocciola
    piatta = [(x, 0.026 + 0.006 * np.sin(x * 9)) for x in np.linspace(0.95, -0.52, 12)]; ro = 0.150; giri = [(-0.56 - ro * np.sin(a) * (1 - a / 26), 0.026 + ro - ro * np.cos(a) * (1 - a / 26) - 0.0) for a in np.linspace(0.15, 5 * np.pi, 34)]
    q = np.array(piatta + giri); W = np.linspace(-0.36, 0.36, 7); P = np.stack([np.repeat(q[:, :1], 7, 1), np.repeat(q[:, 1:], 7, 1) + 0.004 * np.sin(W * 25)[None], np.repeat(W[None], len(q), 0) * (1 + 0.02 * np.sin(np.arange(len(q)))[:, None])], -1)
    M += telo(P, 5, 0.014, PAGLIA, 0.35); Q = P[1:10].copy(); Q[..., 1] += 0.020; Q[..., 2] *= 0.88; Q[..., 1] += 0.010 * np.sin(Q[..., 0] * 13 + Q[..., 2] * 8); M += telo(Q, 6, 0.012, STOFFA, 0.75)
    for z in (-0.20, 0.20):
        a = np.linspace(0, 2 * np.pi, 15); M += corda([(-0.56 + 0.166 * np.sin(k), 0.176 + 0.166 * np.cos(k), z) for k in a], 0.008, 7, 5, 0.06, STOFFA, 0.0)
    f = lambda p: (fondi(fondi(ellissoide(p, (0, 0.20, 0), (0.235, 0.215, 0.195)), ellissoide(p, (0.03, 0.40, 0), (0.105, 0.10, 0.095)), 0.07), ellissoide(p, (0.04, 0.52, 0), (0.135, 0.045, 0.120)), 0.03) - 0.013 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 9 + 3 * p[:, 1]) * liscio(0.12, 0.42, p[:, 1]), {"m": STOFFA, "a": np.full(len(p), 0.5)})
    M += scolpito(f, (-0.30, -0.03, -0.27), (0.30, 0.62, 0.27), 0.016, 1300, luce=(0.02, 0.05, 0.12)).posa((0.62, 0.02, -0.62), (0, 30, 6)); a = np.linspace(0, 2 * np.pi, 13); M += corda([(0.045 + 0.108 * np.sin(k), 0.455, 0.100 * np.cos(k)) for k in a], 0.011, 9, 5, 0.06, STOFFA, 0.0).posa((0.62, 0.02, -0.62), (0, 30, 6))
    M += tornito([(0.030, 0.0), (0.055, 0.012), (0.090, 0.055), (0.096, 0.070), (0.086, 0.070), (0.055, 0.026), (0.0, 0.022)], 14, 10, TAVOLA, 0.35, 0.03).posa((0.86, 0.23, -0.47), (68, 38, 0))
    M += tronco([(0.30, 0.03, -0.86), (0.92, 0.20, -0.78), (1.36, 0.40, -0.72)], [0.026, 0.030, 0.036], 12, 8, 0.16, 0.16, ("taglio", "taglio"), 0.0); M += corda([(1.30, 0.40, -0.70), (1.33, 0.24, -0.62), (1.27, 0.12, -0.60)], 0.007, 13, 5, 0.06, STOFFA, 0.0)
    return M.finisci(0.035, parla="fagotto", lungo=2.5)


def ramo():
    """Il ramo storto piantato da chi è passato di qui: in punta ci si appende la lanterna, e chi vuole ci lega una striscia."""
    M = Mucchio(); M += tronco([(0, -0.35, 0), (0.03, 0.6, 0.02), (-0.05, 1.45, 0.0), (0.06, 2.12, 0.01), (0.36, 2.50, 0.0), (0.72, 2.52, -0.02), (0.92, 2.42, -0.02)], [0.070, 0.060, 0.052, 0.045, 0.036, 0.026, 0.014], 21, 10, 0.17, 0.16, ("niente", "punta"), 0.0)
    M += tronco([(-0.04, 1.50, 0.0), (-0.26, 1.86, 0.06), (-0.30, 2.16, 0.10)], [0.036, 0.026, 0.010], 22, 8, 0.15, 0.16, ("niente", "rotto"), 0.0); M += tronco([(0.02, 1.98, 0.0), (0.10, 2.20, -0.14), (0.09, 2.44, -0.20)], [0.026, 0.018, 0.007], 23, 7, 0.14, 0.12, ("niente", "punta"), 0.0)
    for k, (g, d, r) in enumerate(((20, 0.16, 0.13), (140, 0.18, 0.15), (260, 0.15, 0.12))):   # i sassi che lo rincalzano
        M += sasso(r, 0.15, 24 + k, 0.2 + 0.3 * k).posa((np.sin(np.radians(g)) * d, -0.03, np.cos(np.radians(g)) * d), (0, g, 0))
    for k, (x, y, z, l, a) in enumerate(((-0.285, 2.05, 0.09, 0.42, 0.0), (-0.24, 1.84, 0.05, 0.34, 0.75), (0.30, 2.45, 0.0, 0.46, 0.5), (0.50, 2.52, -0.01, 0.38, 0.25), (0.095, 2.35, -0.18, 0.36, 1.0))):
        t = np.linspace(0, 1, 6)[:, None]; u = np.linspace(-0.5, 0.5, 3)[None]; X = u * 0.034 * (1 - 0.2 * t); M += al_vento(telo(np.stack([X + 0.02 * np.sin(t * 4 + k), np.broadcast_to(-t * l, X.shape), np.broadcast_to(0.03 * np.sin(t * 5 + k * 2), X.shape)], -1), 30 + k, 0.004, STOFFA, a).posa((x, y, z), (0, 35 * k, 0)))
    annota("punta", "fuoco_ramo", (0.90, 2.41, -0.02)); M.lume((0.90, 1.95, -0.02), 3.0, 1.2, 0.12); return M.finisci(0.035, parla="ramo", lungo=2.5)


def lanterna():
    """Quella appesa al ramo e alla poppa della barca: un pezzo a sé, che dondola dal suo gancio (l'origine)."""
    from villaggio_fenice import lume_carta
    M = Mucchio(); M += corda([(0, 0, 0), (0, -0.20, 0)], 0.007, 1, 5, 0.1); M += unisci(lume_carta(0.150, 4)).posa((0, -0.43, 0)); return M.finisci(0.03, togli=False, parla="lanterna", lungo=1.5)


def cappello():
    """Un cappello di paglia da uomo, posato su una testa tre volte più grossa."""
    M = Mucchio(); on = lambda g, y: 0.0035 * np.sin(y * 260) + 0.004 * np.sin(g * 11 + y * 30); M += tornito([(0.335, 0.0), (0.300, 0.030), (0.215, 0.092), (0.125, 0.160), (0.050, 0.212), (0.0, 0.225), (0.045, 0.200), (0.120, 0.146), (0.210, 0.078), (0.330, -0.006)], 34, 3, PAGLIA, [0.9, 0.35, 0.15, 0.2, 0.45, 0.6, 0.9, 0.9, 0.9, 0.9], 0.03, onda=on)
    for r, y in ((0.327, 0.002), (0.222, 0.091), (0.128, 0.161)):
        g = np.linspace(0, 2 * np.pi, 27); M += corda([(r * np.sin(k), y + 0.006 + 0.003 * np.sin(k * 5), r * np.cos(k)) for k in g], 0.0065, int(r * 100), 5, 0.05, PAGLIA, 0.7)
    rng = np.random.default_rng(8)
    for k in range(26):
        g = rng.uniform(0, 2 * np.pi); M += fili((0.325 * np.sin(g), 0.0, 0.325 * np.cos(g)), (np.sin(g), -0.25, np.cos(g)), 1, 0.09, 0.20, 70 + k, 0.008, cade=0.3)
    for l in (-1, 1):                                                                       # i lacci, che pendono
        M += corda([(l * 0.20, 0.062, 0.05), (l * 0.245, -0.12, 0.09), (l * 0.235, -0.30, 0.10 + 0.02 * l)], 0.006, 80 + l, 5, 0.06, STOFFA, 0.0)
    return M.finisci(0.02, togli=False, parla="cappello", lungo=1.2)


def tazza():
    """La ciotola di tè su una pietra piatta: ne trova una davanti ciascuno dei tre, e qualcuno la tiene piena."""
    M = Mucchio(); M += sasso(0.21, 0.10, 5, 0.15, 1.3); c = V(0.01, 0.112, 0.0)
    M += tornito([(0.034, 0.0), (0.038, 0.008), (0.062, 0.022), (0.082, 0.056), (0.086, 0.080), (0.077, 0.080), (0.066, 0.050), (0.0, 0.040)], 18, 6, ARGILLA, [0.9, 0.9, 0.25, 0.1, 0.3, 0.3, 0.8, 0.9], 0.025).posa(c)
    M += tornito([(0.0745, 0.0), (0.0, 0.0012)], 14, 7, TAVOLA, 0.98, 0.0).posa(c + V(0, 0.066, 0)); return M.finisci(0.02, parla="tazza", lungo=1.2)


def cuccuma():
    """La cuccuma di ferro sul sasso caldo, col becco verso le tazze e il manico ad arco."""
    M = Mucchio(); M += sasso(0.24, 0.16, 8, 0.7, 1.15); c = V(0, 0.175, 0)
    bo = lambda g, y: 0.0035 * np.sin(g * 14) * np.sin(y * 95); M += tornito([(0.095, 0.0), (0.150, 0.030), (0.172, 0.085), (0.160, 0.140), (0.110, 0.182), (0.070, 0.190), (0.070, 0.198), (0.040, 0.212), (0.0, 0.214)], 22, 9, FERRO, 0.35, 0.012, onda=bo).posa(c)
    M += tornito([(0.010, 0.212), (0.022, 0.226), (0.018, 0.244), (0.0, 0.250)], 9, 10, ORO, 0.6, 0.03).posa(c); M += tronco([c + V(0.140, 0.075, 0), c + V(0.215, 0.115, 0), c + V(0.245, 0.185, 0)], [0.034, 0.022, 0.017], 11, 9, 0.05, 0.0, ("niente", "niente"), 0.0, FERRO)
    t = np.linspace(0, np.pi, 11); M += tronco([c + V(0, 0.150 + 0.190 * np.sin(k), 0.128 * np.cos(k)) for k in t], [0.0095] * 11, 12, 6, 0.05, 0.0, ("niente", "niente"), 0.0, FERRO); M += tronco([c + V(0, 0.337, -0.045), c + V(0, 0.343, 0.0), c + V(0, 0.337, 0.045)], [0.016, 0.018, 0.016], 13, 8, 0.03, 0.05, ("taglio", "taglio"))
    annota("becco", "fuoco_cuccuma", tuple(c + V(0.255, 0.205, 0))); return M.finisci(0.02, parla="cuccuma", lungo=1.2)


def pesce(lungo, seme, m=ARGILLA, a=0.55):
    """Un pesce da spiedo, disteso lungo y con la coda in su: il corpo, le pinne, la coda aperta."""
    f = lambda p: (np.minimum(ellissoide(p, (0, 0, 0), (lungo * 0.105, lungo * 0.40, lungo * 0.165)), ellissoide(p, (0, lungo * 0.36, 0), (lungo * 0.035, lungo * 0.10, lungo * 0.07))) - 0.0022 * np.sin(p[:, 1] * 260 / 1.0) * np.sin(p[:, 2] * 210), {"m": m, "a": np.clip(a + 0.35 * (p[:, 2] / (lungo * 0.165)), 0, 1)})
    r = [scolpito(f, V(-0.16, -0.46, -0.22) * lungo, V(0.16, 0.50, 0.22) * lungo, lungo * 0.040, 420, luce=(0.01, 0.03, 0.06), seme=seme)]
    for l in (-1, 1):                                                                      # la coda e le due pinne sul dorso: lamelle
        P = np.array([[(0, lungo * 0.42, 0), (0.004, lungo * 0.44, l * lungo * 0.02)], [(0, lungo * 0.55, l * lungo * 0.03), (0.004, lungo * 0.62, l * lungo * 0.17)]]); r.append(telo(P, seme + l, 0.004, m, a))
    P = np.array([[(0, -lungo * 0.10, -lungo * 0.15), (0, lungo * 0.02, -lungo * 0.235), (0, lungo * 0.18, -lungo * 0.12)], [(0, -lungo * 0.10, -lungo * 0.13), (0, lungo * 0.02, -lungo * 0.13), (0, lungo * 0.18, -lungo * 0.08)]]); r.append(telo(P, seme + 5, 0.004, m, a)); return unisci(r)


def spiedi():
    """Tre pesci sugli stecchi, piantati storti attorno al fuoco: uno è già mangiato fino alla lisca. L'origine è il fuoco; stanno dalla parte di +z."""
    M = Mucchio()
    for k, (g, incl, l) in enumerate(((-27, 17, 0.34), (-6, 23, 0.38), (16, 15, 0.31))):
        c = V(np.sin(np.radians(g)) * 1.46, 0, np.cos(np.radians(g)) * 1.46); R = ruota((-incl, g, 5 - 4 * k)); M += tronco([(0, -0.08, 0), (0.004, 0.45, 0.004), (0, 0.98, 0)], [0.0125, 0.011, 0.008], 60 + k, 6, 0.2, 0.05, ("niente", "punta")).posa(c, R)
        if k < 2:
            M += pesce(l, 64 + k).posa((0, 0, 0), (0, 74 - 40 * k, 0)).posa(c + R @ V(0, 0.66, 0), R)
        else:                                                                              # la lisca, con la testa
            for j in range(7):
                M += corda([(0, 0.52 + j * 0.038, -0.050 + 0.004 * j), (0.0, 0.535 + j * 0.038, 0), (0, 0.52 + j * 0.038, 0.050 - 0.004 * j)], 0.0036, 70 + j, 4, 0.05, STOFFA, 0.5).posa(c, R)
            M += pesce(0.19, 80).posa((0, 0, 0), (0, 60, 180)).posa(c + R @ V(0, 0.47, 0), R)
    return M.finisci(0.02, parla="spiedi", lungo=1.5)


def barca():
    """La barca del barcaiolo, in secca da tanto: la prua è un airone, un fianco è sfondato (dalla parte del fuoco, -z), dentro ci è cresciuta l'erba e un'anatra ci ha fatto il nido: per questo
    nessuno l'ha più messa in acqua. All'albero c'è la rete ad asciugare, che da lontano pare una vela. Lunga 4 metri e mezzo lungo x, la prua verso +x."""
    B = []; rng = np.random.default_rng(12); L = 2.25; mezza = lambda u: 0.80 * np.maximum(1 - np.abs(u) ** 2.7, 0) ** 0.85; orlo = lambda u: 0.74 + 0.34 * np.abs(u) ** 2.4 + 0.20 * np.maximum(u, 0) ** 3; chiglia = lambda u: 0.03 + 0.46 * np.abs(u) ** 3.2

    def punto(u, v, l, fuori=0.0):
        y = chiglia(u) + (orlo(u) - chiglia(u)) * v; z = (mezza(u) + fuori * 1.0) * np.sin(np.pi / 2 * np.clip(v, 0, 1.2) ** 0.58); return np.stack([u * L * (1 + 0.05 * (v - 0.5) * np.abs(u)), y, l * z], -1)

    n = 5                                                                                  # il fasciame: cinque corsi per fianco, ognuno accavallato su quello di sotto
    for l in (-1, 1):
        for j in range(n):
            tratti = [(-1.0, 1.0)]
            if l < 0 and j > 0:                                                   # il fianco sfondato
                tratti = [(-1.0, (-0.14, -0.38, -0.24, -0.33)[j - 1]), ((0.20, 0.30, 0.17, 0.27)[j - 1], 1.0)]
            for i, (da, a) in enumerate(tratti):
                q = max(4, int(15 * (a - da) / 2)); u = np.linspace(da, a, q); v0, v1 = j / n - (0.035 if j else 0), (j + 1) / n; V_ = np.array([v0, v0 + 0.012, (v0 + v1) / 2, v1]); U, W = np.meshgrid(u, V_, indexing="ij"); storto = 0.010 * np.sin(U * 7 + j * 2.1 + l)
                rotto = (0.0 if len(tratti) == 1 else 1.0); capo = (-1 if i == 0 else 0); denti = rng.uniform(-0.075, 0.075, 4) * rotto
                if rotto: U = U.copy(); U[capo] += denti
                F = punto(U, W, l, 0.024 + storto) + np.array([0, 0, 1.0]) * l * np.array([-0.022, 0.010, 0.004, -0.010])[None, :, None]; D = punto(U, W, l, -0.012 + storto); uv = np.stack([W * 0.9 + j * 1.7 + (l > 0) * 9, U * L + 30 + j * 3.3], -1); t = float(rng.uniform(0.05, 0.55))
                B.append(griglia(F, uv=uv, m=TAVOLA, a=t, s=float(rng.random())).orienta(lambda c, l=l: np.stack([0 * c[:, 0], c[:, 1] - 0.9, c[:, 2]], 1))); B.append(griglia(D, uv=uv, m=TAVOLA, a=t * 0.8, k=0.62, s=float(rng.random())).orienta(lambda c: np.stack([0 * c[:, 0], 0.9 - c[:, 1], -c[:, 2]], 1)))
                if rotto:                                                                  # lo spessore del legno rotto, più chiaro
                    a0, b0 = F[capo], D[capo]; B.append(griglia(np.stack([a0, b0]), m=TAVOLA, a=0.98, s=0.4).orienta(V(1.0 if i == 0 else -1.0, 0, 0)))
        for da, a, capi in (((-0.985, 0.985, ("taglio", "taglio")),) if l > 0 else ((-0.985, -0.27, ("taglio", "rotto")), (0.20, 0.985, ("rotto", "taglio")))):                                 # il bordo
            u = np.linspace(da, a, 13 if l > 0 else 8); B.append(tronco(punto(u, np.full(len(u), 1.0), l, 0.012), [0.040] * len(u), 30 + l + int(da * 9), 7, 0.30, 0.05, capi, m=LEGNO, schiaccia=1.15))
    for u in (-0.72, -0.45, -0.18, 0.09, 0.36, 0.63):                                      # le coste
        for l in (-1, 1):
            v = np.linspace(0.0, 0.97 if (l > 0 or u not in (-0.18, 0.09)) else (0.50 if u < 0 else 0.84), 6); B.append(tronco(punto(np.full(6, u), v, l, -0.055) + np.array([0, 1.0, 0]) * (0.075 * (1 - v[:, None]) ** 2 + 0.012), [0.032] * 6, 40 + int(u * 10) + l, 6, 0.2, 0.06, ("niente", "rotto" if l < 0 and u in (-0.18, 0.09) else "taglio"), m=LEGNO))
    B.append(tronco([(-2.24, 0.60, 0), (-1.9, 0.17, 0), (-1.0, 0.0, 0), (0, -0.03, 0), (1.0, 0.0, 0), (1.9, 0.17, 0), (2.26, 0.72, 0)], [0.050] * 7, 55, 7, 0.35, 0.05, ("taglio", "taglio"), m=LEGNO))
    for u, w in ((-0.52, 0.0), (0.46, 6.0)):                                               # le panche
        B.append(asse((mezza(np.array(u)) - 0.075, 0.020, 0.12), 60 + int(u * 10), 0.010, 0.006, TAVOLA, 0.35).posa((u * L, 0.62, 0), (0, 90 + w * 0.3, 0)))
    # la poppa: il dritto, l'anello con la corda, e il cappello di chi se n'è andato si appende qui (POSATOI)
    B.append(tronco([(-2.20, 0.55, 0), (-2.34, 1.05, 0), (-2.36, 1.52, 0)], [0.062, 0.055, 0.046], 61, 8, 0.2, 0.06, ("niente", "taglio"), m=LEGNO))
    # l'airone di prua: il collo a S, le piume incise, il ciuffo che gli scende sulla nuca, il becco lungo
    collo = np.array([(2.16, 0.62), (2.52, 1.02), (2.62, 1.42), (2.38, 1.78), (2.34, 2.12), (2.56, 2.38), (2.74, 2.40)]); rr = np.array([0.165, 0.165, 0.135, 0.105, 0.080, 0.078, 0.086])
    def airone(p):
        d = np.full(len(p), 9.0); lungo_ = np.zeros(len(p)); q = p[:, :2]; s0 = 0.0
        for i in range(len(collo) - 1):
            a, b = collo[i], collo[i + 1]; e = b - a; t = np.clip(((q - a) @ e) / (e @ e), 0, 1); c = a + t[:, None] * e; r = rr[i] + (rr[i + 1] - rr[i]) * t; x = np.sqrt(((q - c) ** 2).sum(1) + (p[:, 2] * 1.18) ** 2) - r; lungo_ = np.where(x < d, s0 + t * np.linalg.norm(e), lungo_); s0 += np.linalg.norm(e); d = fondi(d, x, 0.05)
        ang = np.arctan2(p[:, 2], q[:, 0] - np.interp(q[:, 1], collo[:, 1], collo[:, 0])); fila = lungo_ * 5.2; g = np.abs((ang * 1.75) % 1.0 - 0.5) * 2; piume = (fila + 0.95 * g ** 1.4 + 0.5 * (np.floor(ang * 1.75) % 2)) % 1.0; d = d - (0.017 * piume - 0.017 * liscio(0.90, 1.0, piume) + 0.004 * np.cos(ang * 21) * liscio(0.15, 0.7, piume)) * liscio(1.55, 0.9, lungo_) - 0.0035 * np.cos(ang * 13 + 2 * lungo_) * liscio(0.9, 1.4, lungo_)
        becco = ellissoide(p, (2.98, 2.335, 0), (0.235, 0.036, 0.034)); taglio_ = np.abs(q[:, 1] - 2.338 + 0.02 * (q[:, 0] - 2.9)) ; becco = becco + 0.009 * liscio(0.010, 0.0, taglio_) * liscio(2.80, 2.86, q[:, 0]); testa = ellissoide(p, (2.70, 2.405, 0), (0.125, 0.092, 0.080)); d = fondi(d, testa, 0.04)
        ciglio = ellissoide(p, (2.735, 2.440, 0), (0.070, 0.022, 0.082)); d = fondi(d, ciglio, 0.012); occhio = ellissoide(np.stack([p[:, 0], p[:, 1], np.abs(p[:, 2])], 1), (2.745, 2.412, 0.066), (0.021, 0.019, 0.016)); tutto = np.minimum(np.minimum(fondi(d, becco, 0.020), d), occhio)
        m = np.where(occhio < np.minimum(d, becco) + 0.002, ORO, np.where((becco < d + 0.004) & (q[:, 0] > 2.80), LACCA, TAVOLA)); return tutto, {"m": m, "a": np.where(m == TAVOLA, 0.22 + 0.45 * liscio(0.55, 0.0, piume) * liscio(1.55, 0.9, lungo_), 0.5)}
    B.append(scolpito(airone, (1.95, 0.42, -0.24), (3.26, 2.56, 0.24), 0.0155, 5200, luce=(0.02, 0.05, 0.12), seme=3))
    for k, (dx, dy, w) in enumerate(((-0.40, -0.16, 0.0), (-0.34, -0.30, 0.05), (-0.36, -0.24, -0.05))):          # il ciuffo
        B.append(segui(penna(0.46, 0.055, 90 + k, 7, 0.012, 0.15, 0.5, 0.35, m=TAVOLA, a=(0.35, 0.7), sotto=True), [(2.64, 2.47, w * 0.4), (2.64 + dx * 0.5, 2.50 + dy * 0.25, w * 0.8), (2.64 + dx, 2.47 + dy, w * 1.4)], (0, 1, 0)))
    # l'albero corto, con l'antenna messa per il lungo, e la rete ad asciugare
    B.append(tronco([(-0.38, 0.05, 0), (-0.37, 1.6, 0.01), (-0.35, 3.22, 0.0)], [0.062, 0.054, 0.040], 95, 9, 0.35, 0.05, ("taglio", "taglio"))); B.append(tronco([(-1.72, 2.74, 0.07), (-0.36, 2.92, 0.075), (1.06, 3.02, 0.07)], [0.024, 0.032, 0.022], 96, 7, 0.3, 0.08, ("taglio", "taglio"))); B.append(unisci([corda([(-0.37 + 0.062 * np.sin(t), 2.92 + 0.03 * k + 0.01 * np.sin(2 * t), 0.02 + 0.078 * np.cos(t)) for t in np.linspace(0, 2 * np.pi, 9)], 0.010, 97 + k, 5, 0.08) for k in (-1, 0, 1)]))
    def rete(i, j):                                                                        # i lungo l'antenna (0-1), j verso il basso (0-1): festoni in alto, l'orlo di sotto coi sugheri
        x = -1.62 + 2.58 * i; y = 2.755 + 0.27 * i * 1.0 - 0.055 * np.sin(np.pi * ((i * 5) % 1.0)) * (1 - j); giu = 1.52 - 0.34 * np.sin(np.pi * i * 1.15) + 0.10 * np.sin(i * 17); return V(x * (1 - 0.06 * j) + 0.03 * np.sin(j * 5 + i * 9), y - j * giu, 0.075 + 0.16 * np.sin(np.pi * j) * np.sin(np.pi * i) + 0.03 * np.sin(i * 23) * j)
    giri, righe = 17, 9
    for d in (-1, 1):
        for k in range(-righe if d > 0 else 0, giri if d > 0 else giri + righe):
            pp = [rete((k + d * r) / giri, r / righe) for r in range(righe + 1) if 0 <= k + d * r <= giri and not (5 < k + d * r < 8.5 and 4 < r < 7.5)]
            if len(pp) > 1: B.append(corda(pp, 0.0058, 110 + k * 2 + d, 3, 0.4, PAGLIA, 0.55))
    B.append(corda([rete(i, 1.0) for i in np.linspace(0, 1, 14)], 0.012, 170, 5, 0.12, PAGLIA, 0.8)); B.append(corda([rete(i, 0.0) + V(0, 0.01, 0) for i in np.linspace(0, 1, 21)], 0.009, 171, 5, 0.12, PAGLIA, 0.8))
    for k in range(8):
        B.append(tornito([(0.0, -0.032), (0.026, -0.026), (0.034, 0.0), (0.026, 0.026), (0.0, 0.032)], 8, 172 + k, TAVOLA, 0.75, 0.08).posa(rete((k + 0.4) / 8, 1.0) - V(0, 0.012, 0), (90, 20 * k, 0)))
    for k, x in enumerate((-1.55, 0.98)):
        t = np.linspace(0, 1, 6)[:, None]; w = np.linspace(-0.5, 0.5, 3)[None]; X = w * 0.05 * (1 - 0.3 * t); B.append(al_vento(telo(np.stack([X + 0.03 * np.sin(t * 4 + k), np.broadcast_to(-t * 0.55, X.shape), np.broadcast_to(0.03 * np.sin(t * 5), X.shape)], -1), 180 + k, 0.004, STOFFA, 0.75 * k).posa((x, 2.80 + 0.2 * k, 0.07), (0, 60 * k, 0))))
    # il nido dell'anatra, a prua, e l'erba che è cresciuta dentro
    c = V(1.32, 0.46, 0.05)
    for k in range(30):
        g = 2 * np.pi * k / 30; B.append(fili(tuple(c + V(np.sin(g) * 0.20, 0.03 * np.sin(k * 3), np.cos(g) * 0.18)), (np.cos(g), 0.35, -np.sin(g)), 3, 0.24, 0.35, 200 + k, 0.012, (0.03, 0.03, 0.03), 0.5))
    for k, (x, z) in enumerate(((-0.05, 0.03), (0.055, 0.055), (0.03, -0.06), (-0.055, -0.055))):
        B.append(tornito([(0.0, -0.050), (0.030, -0.036), (0.041, -0.004), (0.034, 0.032), (0.016, 0.054), (0.0, 0.058)], 11, 240 + k, STOFFA, 0.5, 0.0).posa(c + V(x, 0.055, z), (70, 80 * k, 0)))
    for k in range(17):
        u = rng.uniform(-0.62, 0.34); z = rng.uniform(-0.75, 0.5) * mezza(np.array(u)) * 0.8; B.append(fili((u * L, 0.16 + 0.12 * abs(z), z), (0.05, 1, -0.15), 9, 0.62 if k % 4 else 0.95, 0.17, 260 + k, 0.017, (0.10, 0.02, 0.08), 0.35).copia(m=FOGLIA, a=float(rng.uniform(0.1, 0.6))))
    M = Mucchio(); M += unisci(B).posa((0, 0.10, 0.02), (-11.5, 0, 0)); M.conta("barca")
    # a terra: i sassi che la tengono, l'erba lungo la chiglia, il remo, il palo con la cima
    for k, (x, z, r) in enumerate(((-1.15, -0.62, 0.20), (0.75, -0.68, 0.17), (1.5, 0.30, 0.19), (-0.4, 0.62, 0.22), (-1.6, 0.35, 0.16))):
        M += sasso(r, 0.24, 280 + k, 0.15 + 0.16 * k).posa((x, -0.04, z), (0, 70 * k, 0))
    for k in range(16):
        x = rng.uniform(-2.0, 2.1); z = rng.choice([-1, 1]) * rng.uniform(0.30, 0.62); M += fili((x, 0.0, z), (0.0, 1, 0.12 * np.sign(z)), 8, 0.40, 0.24, 300 + k, 0.016, (0.12, 0.0, 0.05), 0.4).copia(m=FOGLIA, a=float(rng.uniform(0.0, 0.5)))
    M += tronco([(-1.55, 0.06, -1.02), (-0.2, 0.42, -0.98), (0.95, 0.82, -0.86)], [0.022, 0.024, 0.026], 320, 7, 0.3, 0.04, ("niente", "taglio"), m=TAVOLA); M += asse((0.075, 0.012, 0.34), 321, 0.008, 0.004, TAVOLA, 0.55).posa((-1.86, 0.02, -1.03), verso(V(-1.35, -0.34, -0.04)) @ ruota((0, 0, 14)))
    M += tronco([(-2.95, -0.30, -0.72), (-2.98, 0.30, -0.74), (-3.02, 0.62, -0.75)], [0.060, 0.058, 0.055], 322, 8, 0.2, 0.08, ("niente", "taglio")); M += corda([(-2.36, 1.12, -0.26), (-2.55, 0.62, -0.44), (-2.80, 0.42, -0.62), (-2.97, 0.46, -0.735)], 0.014, 323, 6, 0.10); M += anello_((-2.985, 0.45, -0.74), 0.066, 0.013, 324)
    R = ruota((-11.5, 0, 0)); fuori = lambda q: tuple(R @ V(*q) + V(0, 0.10, 0.02)); annota("punta", "fuoco_barca", fuori((-1.66, 2.72, 0.07))); annota("cappello", "fuoco_barca", fuori((-2.36, 1.54, 0.0))); annota("posatoi", "fuoco_barca", fuori((0.98, 3.06, 0.07)))
    M.lume(fuori((-1.66, 2.25, 0.05)), 3.4, 1.3, 0.12); return M.finisci(0.045, parla="barca", lungo=4.0)


FORME = {"fuoco_falo": braciere_di_sassi, "fuoco_panca": panca, "fuoco_fagotto": fagotto, "fuoco_ramo": ramo, "fuoco_lanterna": lanterna, "fuoco_cappello": cappello, "fuoco_tazza": tazza, "fuoco_cuccuma": cuccuma, "fuoco_spiedi": spiedi, "fuoco_barca": barca}
if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
