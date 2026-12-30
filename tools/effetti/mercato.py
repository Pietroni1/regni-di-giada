#!/usr/bin/env python3
"""I banchi del Mercato delle Lanterne (godot/script/banco_mercato.gd): un carretto a mano con le sue ruote, il telo che gli fa da tetto e il fagotto legato di quando non c'è nessuno.
I mercanti girano, perciò il carretto è uguale nei tre regni.

    python3 tools/effetti/mercato.py                                scrive godot/modelli/mercato.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/mercato.py --solo carretto --foto cartella      l'anteprima (le stesse opzioni di oggetti.py)

Come il bottino e gli stendardi: scolpiti a un terzo del vero (nel gioco stanno a scala 3), tre materie a pezzo coi colori dei vertici di sempre; i colori stanno in banco_mercato.gd, RICETTE.
Assi come nel gioco: y in alto, chi compra sta verso +z. Le misure qui sotto sono quelle vere, in metri.
"""
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from bottino import _di, _fai, _lamina  # noqa: E402
from oggetti import principale  # noqa: E402
from scolpisci import V, anello, capsula, ellissoide, fondi, giro, scatola, unisci  # noqa: E402
from statue import consuma, rumore  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "mercato.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "mercato.json")
K = 3.0
PIANO = 0.93          # l'altezza del banco: lo stesso numero sta in banco_mercato.gd
GRADINO = 1.17        # il gradino di dietro


def _asse(p, c, mezzo, gira=None, seme=0):
    """Un'asse: gli spigoli consumati, la superficie appena mossa per il lungo."""
    d = scatola(p, c, mezzo, 0.006, gira)
    return d + 0.0045 * (rumore(p * V(2.2, 14, 14) if mezzo[0] >= max(mezzo[1:]) else p * V(14, 2.2, 14), 1.0, 60 + seme) - 0.5)


def _presso(p, mn, mx, f, lontano=0.35):
    """La formula solo dove serve: altrove, la distanza dal riquadro (sta larga, mai stretta)."""
    q = np.maximum(np.maximum(V(*mn) - p, p - V(*mx)), 0); via = np.linalg.norm(q, axis=1); m = via < 0.06; d = via + 0.05
    if m.any():
        d[m] = f(p[m])
    return d


def carretto():
    def f(q):
        p = q * K; x, y, z = p.T; ax = np.abs(x); s = np.stack([ax, y, z], 1); az = np.abs(z); w = np.stack([ax, y, az], 1); L = np.full(len(p), 9.0)
        # il piano: quattro assi non tutte uguali, e sotto il telaio
        for k, cz in enumerate((-0.345, -0.115, 0.115, 0.345)):
            L = np.minimum(L, _asse(p, (0.018 * (-1) ** k, PIANO - 0.024 + 0.004 * (k % 2), cz), (1.300 + 0.018 * (k % 3), 0.024, 0.1125), giro(1, 0.35 * (-1) ** k), k))
        L = np.minimum(L, _asse(w, (0, 0.835, 0.375), (1.255, 0.048, 0.040), None, 9)); L = np.minimum(L, scatola(s, (1.10, 0.830, 0), (0.042, 0.042, 0.42), 0.006)); L = np.minimum(L, scatola(p, (0, 0.830, 0), (0.05, 0.040, 0.42), 0.006))
        # la sponda davanti, coi sapechi intagliati fra due onde
        sp = _asse(p, (0, 0.700, 0.452), (1.275, 0.150, 0.021), None, 12); u = (x + 0.19) % 0.38 - 0.19; v = y - 0.700; r = np.hypot(u, v)
        solco = np.minimum(np.abs(r - 0.094) - 0.010, np.minimum(np.abs(np.maximum(np.abs(u), np.abs(v)) - 0.032) - 0.008, np.maximum(np.abs(np.hypot((x % 0.095) - 0.0475, np.abs(v) - 0.150) - 0.036) - 0.006, 0.108 - np.abs(v))))
        sp = np.maximum(sp, -np.maximum(solco, 0.459 - z)); L = np.minimum(L, sp)
        # le gambe, i montanti, le travi del tetto
        for cx, cz, su in ((1.175, 0.365, 2.24), (1.175, -0.395, 2.47)):
            L = np.minimum(L, capsula(s, V(cx, 0.72, cz), V(cx, su, cz), 0.034, 0.030)); L = np.minimum(L, capsula(s, V(cx - 0.02, 0.82, cz * 0.9), V(cx + 0.05, 0.02, cz * 1.05), 0.034, 0.028))
        L = np.minimum(L, capsula(p, V(-1.40, 2.235, 0.365), V(1.40, 2.250, 0.365), 0.030, 0.026)); L = np.minimum(L, capsula(p, V(-1.40, 2.470, -0.395), V(1.40, 2.455, -0.395), 0.030, 0.026))
        for c in (0.0, 1.175):
            L = np.minimum(L, capsula(s, V(c, 2.535, -0.52), V(c, 2.105, 0.90), 0.022, 0.018))
        # il gradino di dietro, dove stanno le cose che si vogliono far vedere
        L = np.minimum(L, _asse(p, (0, GRADINO - 0.018, -0.285), (1.12, 0.018, 0.145), None, 15)); L = np.minimum(L, scatola(s, (0.78, PIANO + 0.11, -0.285), (0.022, 0.115, 0.125), 0.005)); L = np.minimum(L, _asse(p, (0, 1.40, -0.405), (1.14, 0.040, 0.014), None, 16))
        # le stanghe: chi lo tira ci sta in mezzo
        for a, b, ra, rb in ((V(1.10, 0.815, 0.335), V(1.62, 0.835, 0.315), 0.036, 0.032), (V(1.62, 0.835, 0.315), V(1.92, 0.93, 0.285), 0.032, 0.027), (V(1.92, 0.93, 0.285), V(2.03, 1.04, 0.270), 0.027, 0.029)):
            L = np.minimum(L, capsula(np.stack([x, y, az], 1), a, b, ra, rb))
        L = np.minimum(L, capsula(p, V(1.80, 0.885, -0.30), V(1.80, 0.885, 0.30), 0.024, 0.024))
        # le due ruote sull'asse di mezzo
        R = np.stack([x, y - 0.435, az - 0.292], 1); rr = np.hypot(R[:, 0], R[:, 1]); an = np.arctan2(R[:, 0], R[:, 1]); m = (np.abs(R[:, 2]) < 0.16) & (rr < 0.60); ru = np.full(len(p), 9.0); fe = np.full(len(p), 9.0)
        if m.any():
            q_, r_, a_, z_ = R[m], rr[m], an[m], np.abs(R[m, 2]); g = np.hypot(np.maximum(np.abs(r_ - 0.375) - 0.030, 0), np.maximum(z_ - 0.022, 0)) - 0.008; ga = np.abs(((a_ + 0.2) / (np.pi / 3) + 0.5) % 1 - 0.5) * (np.pi / 3) * r_; g = np.maximum(g, 0.006 - ga)
            b = ((a_ / (np.pi / 5) + 0.5) % 1 - 0.5) * (np.pi / 5); ragg = np.maximum(np.hypot(r_ * np.sin(b), z_) - (0.0225 - 0.012 * np.clip(r_ / 0.38, 0, 1)), np.maximum(r_ - 0.36, 0.05 - r_)); moz = np.maximum(r_ - 0.066 + 0.02 * np.clip(z_ / 0.075, 0, 1), z_ - 0.075)
            ru[m] = np.minimum(np.minimum(g, ragg), moz); fe[m] = np.minimum(np.hypot(np.maximum(np.abs(r_ - 0.4185) - 0.0035, 0), np.maximum(z_ - 0.027, 0)) - 0.0060, np.maximum(np.abs(r_ - 0.060) - 0.009, np.abs(z_ - 0.052) - 0.010))
        L = np.minimum(L, np.minimum(ru, np.maximum(np.hypot(x, y - 0.435) - 0.030, az - 0.42)))
        L = consuma(L, p, 0.004, 5, 7)
        # il ferro: fasce agli angoli, uncini, e la stadera appesa al montante di sinistra
        F = fe; F = np.minimum(F, np.maximum(scatola(s, (1.215, PIANO - 0.022, 0), (0.028, 0.034, 0.468), 0.004), 0.36 - az)); F = np.minimum(F, np.maximum(np.maximum(np.hypot(ax - 1.175, z - 0.365) - 0.042, 0.02), np.abs(np.abs(y - 0.86) - 0.0) - 0.022))
        st = V(-0.96, 2.215, 0.52)
        def stadera(p):
            x, y, z = p.T; d = capsula(p, st + V(0, 0, -0.155), st + V(0, -0.02, 0), 0.009, 0.007); d = np.minimum(d, capsula(p, st, st + V(0, -0.16, 0), 0.0055, 0.0055)); c = st + V(0, -0.17, 0); d = np.minimum(d, capsula(p, c + V(-0.20, 0.028, 0), c + V(0.13, -0.018, 0), 0.0085, 0.0105))
            pi = c + V(0.115, -0.335, 0)
            for a in range(3):
                g = 2 * np.pi * a / 3 + 0.4; d = np.minimum(d, capsula(p, c + V(0.115, -0.018, 0), pi + V(0.098 * np.cos(g), 0.012, 0.098 * np.sin(g)), 0.0050, 0.0050))
            e = np.linalg.norm((p - pi - V(0, 0.10, 0)) * V(1, 1, 1), axis=1); d = np.minimum(d, np.maximum(np.abs(e - 0.148) - 0.0050, y - pi[1] - 0.012)); d = np.minimum(d, ellissoide(p, c + V(-0.135, -0.080, 0), (0.030, 0.040, 0.030))); return np.minimum(d, capsula(p, c + V(-0.135, 0.020, 0), c + V(-0.135, -0.05, 0), 0.0050, 0.0050))
        F = np.minimum(F, _presso(p, (-1.22, 1.62, 0.33), (-0.72, 2.25, 0.68), stadera))
        # le legature di corda dove i pali si incrociano
        C = np.full(len(p), 9.0)
        for cx, cy, cz in ((1.175, 2.240, 0.365), (1.175, 2.460, -0.395)):
            for k in range(4):
                C = np.minimum(C, anello(s, (cx, cy - 0.036 + 0.022 * k, cz), 1, 0.040, 0.0095))
            C = np.minimum(C, anello(s, (cx - 0.045, cy, cz), 0, 0.038, 0.0095)); C = np.minimum(C, anello(s, (cx + 0.045, cy, cz), 0, 0.038, 0.0095))
        d, o = _di((L, 0), (F, 1), (C, 2)); return d / K, o
    return _fai(f, (-0.480, -0.004, -0.180), (0.695, 0.860, 0.318), 0.0044, 15000, luce=(0.012, 0.035, 0.11), intera=60)


def _tela(u, v):
    """La superficie del telo: u da un fianco all'altro, v da dietro in avanti e poi giù per la balza. Fra una centina e l'altra fa la pancia."""
    x = (u - 0.5) * 2.92; k = np.clip(v / 0.80, 0, 1); g = np.clip((v - 0.80) / 0.20, 0, 1); z = -0.56 + 1.50 * k; pancia = 0.060 * np.sin(np.pi * k) * (1 - np.abs(np.cos(np.pi * (x + 1.175) / 1.175)) ** 0.7) * (np.abs(x) < 1.22)
    y = 2.590 - 0.455 * k - pancia + 0.012 * np.sin(9 * x + 4 * k); balza = 0.175 + 0.085 * np.abs(np.sin(np.pi * u * 12)) ** 0.75; y = y - balza * g; z = z + 0.030 * np.sin(np.pi * np.clip(g, 0, 1) * 0.5) + 0.018 * np.sin(13 * x) * g
    y = y - 0.10 * np.clip((np.abs(x) - 1.30) / 0.16, 0, 1) ** 1.5; return np.stack([x / K, y / K, z / K], 0)


def tenda():
    """Dodici strisce di due colori, ognuna una lamina sua: così il confine fra un colore e l'altro è netto."""
    pezzi = []
    for k in range(12):
        def punto(u, v, k=k):
            t = _tela((k + u) / 12, v); return t[0], t[1], t[2]
        pezzi.append(_lamina(punto, 6, 26, 0.0040, sopra=k % 2, sotto=k % 2, luce=lambda u, v: 0.78 + 0.22 * np.clip(1 - np.abs(v - 0.5), 0, 1)))
    return unisci(*[tuple(x[:4]) + tuple(x[4:]) for x in pezzi]) if len(pezzi[0]) == 4 else _insieme(pezzi)


def _insieme(pezzi):
    from bottino import insieme5
    return insieme5(*pezzi)


def involto():
    """Quando non c'è nessuno: la roba del mercante sotto un telo grezzo, legata con tre giri di corda. Un lembo pende davanti."""
    def f(q):
        p = q * K; x, y, z = p.T; ax = np.abs(x)
        gob = np.minimum(ellissoide(p, (-0.52, 1.05, -0.02), (0.52, 0.27, 0.34)), fondi(ellissoide(p, (0.20, 1.03, 0.0), (0.46, 0.22, 0.33)), ellissoide(p, (0.70, 1.08, -0.04), (0.34, 0.24, 0.29)), 0.10))
        gob = fondi(gob, scatola(p, (0.02, PIANO + 0.035, 0.0), (1.10, 0.045, 0.385), 0.03), 0.09); pie = 0.017 * np.sin(17 * x + 5 * z + 6 * rumore(p, 2.2, 3)) * np.clip((1.30 - y) / 0.3, 0.15, 1) + 0.022 * (rumore(p, 4.5, 5) - 0.5)
        for cx in (-0.72, -0.12, 0.55):          # dove passa la corda si stringe
            gob = gob + 0.030 * np.exp(-((x - cx) / 0.045) ** 2)
        gob = gob + pie; gob = np.maximum(gob, PIANO - 0.004 - y)
        orlo = 0.66 + 0.05 * np.sin(5 * x) + 0.03 * np.sin(17 * x); lem = np.maximum(np.maximum(np.abs(z - 0.497 - 0.012 * np.sin(21 * x) * np.clip((0.95 - y) * 3, 0, 1)) - 0.011, np.abs(x + 0.18) - 0.62 - 0.05 * np.sin(9 * y)), np.maximum(orlo - y, y - PIANO - 0.012)) * 0.8
        lem = np.minimum(lem, np.maximum(np.maximum(np.abs(y - PIANO - 0.010) - 0.011, np.abs(x + 0.18) - 0.62), np.maximum(0.33 - z, z - 0.505))); tela = np.minimum(gob * 0.85, lem)
        cor = np.full(len(p), 9.0)
        for k, cx in enumerate((-0.72, -0.12, 0.55)):
            t = x - cx - 0.03 * np.sin(4 * z + k); c = np.hypot(t, gob - 0.030 + 0.012) - 0.0125 * (1 + 0.14 * np.cos(60 * (z + y) + 3 * np.arctan2(t, gob))); cor = np.minimum(cor, np.maximum(c, PIANO - y))
        nodo = ellissoide(p, (-0.12, 1.255, 0.085), (0.045, 0.030, 0.036)); cor = np.minimum(cor, nodo)
        for g in (-1, 1):
            cor = np.minimum(cor, capsula(p, V(-0.12, 1.255, 0.09), V(-0.12 + 0.10 * g, 1.205, 0.215), 0.011, 0.009))
        d, o = _di((tela, 0), (cor, 1)); return d / K, o
    return _fai(f, (-0.385, 0.205, -0.140), (0.385, 0.455, 0.180), 0.0038, 5000, luce=(0.010, 0.03, 0.09))


FORME = {"carretto": carretto, "tenda": tenda, "involto": involto}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, tuple(FORME))
    if os.path.exists(DATI):
        os.remove(DATI)          # niente punti annotati: non servono
