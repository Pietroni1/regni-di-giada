#!/usr/bin/env python3
"""Fiori e foglie che pendono, fatti di carte: ogni carta porta un riquadro di foglie.png (tools/antico/foglie.py), com'è per le chiome degli alberi, e le disegna fioritura.gdshader. Li usano l'Albero delle
campanelle (luogo_suonatori.py) e il glicine della fonte (luogo_fonte.py). Prima ogni petalo erano due triangoli: da vicino girandole di carta, e un grappolo pesava quindici volte tanto.

Una forma: punti, normali, colori (R = quanto è in luce), facce, UV. Metri veri, y in alto, l'origine dove il grappolo si attacca.
"""
import numpy as np

FIORI, AGHI, ACERO, LUNGHE = (0.0, 0.0), (0.5, 0.0), (0.0, 0.5), (0.5, 0.5)          # il riquadro di foglie.png
ORO = np.pi * (1 + 5 ** 0.5)


def _v(*a): return np.array(a, float)


class Carte:
    def __init__(self): self.P, self.N, self.K, self.F, self.U = [], [], [], [], []

    def metti(self, c, largo, giu, normale, specie=FIORI, tono=1.0, specchio=False, tondo=0.55):
        """`c` il mezzo, `largo` e `giu` i due mezzi lati: il dipinto sta col suo sotto verso `giu`. Le normali si aprono a ventaglio attorno a `normale` (`tondo`: quanto), così un ciuffo prende luce come una cosa tonda."""
        c, w, d, n = (np.asarray(x, float) for x in (c, largo, giu, normale)); o = len(self.P) * 4; u0, v0 = specie
        angoli = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        self.P.append([c + w * a + d * b for a, b in angoli]); q = np.array([n + tondo * (w * a + d * b) / max(np.linalg.norm(w), 1e-6) for a, b in angoli]); self.N.append(q / np.linalg.norm(q, axis=1)[:, None])
        self.K.append([[tono, tono, tono, 1.0]] * 4); self.U.append([[u0 + 0.25 + 0.25 * (-a if specchio else a), v0 + 0.25 + 0.25 * b] for a, b in angoli]); self.F.append([[o, o + 1, o + 2], [o, o + 2, o + 3]])

    def chiudi(self):
        P, N, F = np.vstack(self.P), np.vstack(self.N), np.vstack(self.F); fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); giu = (fn * N[F].mean(1)).sum(1) < 0; F[giu] = F[giu][:, ::-1]
        return P, N, np.clip(np.vstack(self.K), 0, 1), F, np.vstack(self.U)


def grappolo(seme, lungo, raggio, giri, appunta=0.35, specie=FIORI):
    """Una massa di fiori che pende: un manicotto di carte a ogni giro, sfalsate come le tegole, più fitte in cima; nel mezzo una carta in ombra, che fra un fiore e l'altro non si veda il cielo."""
    caso = np.random.default_rng(seme); T = Carte()
    for i in range(giri):
        t = (i + 0.5) / giri; r = raggio * np.sin(np.pi * np.clip(t * 0.80 + 0.17, 0, 1)) ** 0.6 * (1 - appunta * t ** 1.3); h = max(r * 1.12, lungo / giri * 0.66); y = -0.03 - lungo * t * 0.94
        for j in range(4):
            g = np.pi / 2 * j + np.pi / 4 * i + caso.uniform(-0.28, 0.28); e = _v(np.sin(g), 0, np.cos(g)); w = _v(np.cos(g), 0, -np.sin(g)); s = h * caso.uniform(0.92, 1.12); giu = _v(0, -1, 0) + e * caso.uniform(0.02, 0.26)
            T.metti(e * r * 0.52 + _v(0, y + caso.uniform(-0.03, 0.03), 0), w * s, giu / np.linalg.norm(giu) * s, e + _v(0, 0.25, 0), specie, caso.uniform(0.78, 1.0) * (1 - 0.16 * t), caso.random() < 0.5)
        g = ORO * i; w = _v(np.cos(g), 0, -np.sin(g)); T.metti(_v(0, y, 0), w * h * 0.80, _v(0, -1, 0) * h * 0.95, _v(np.sin(g), 0.2, np.cos(g)), specie, 0.40, i % 2 == 0)
    return T.chiudi()


def fronda(seme, raggi=5, lungo=0.62):
    """Le foglie attorno a un nodo del ramo: un giro di fronde che si aprono e ricadono, e sotto un secondo giro più corto, in ombra."""
    caso = np.random.default_rng(seme); T = Carte()
    for giro, (cade, misura, tono) in enumerate([(0.42, 1.0, 1.0), (1.25, 0.80, 0.68)]):
        for k in range(raggi):
            g = 2 * np.pi * (k + 0.5 * giro) / raggi + caso.uniform(-0.25, 0.25); e = _v(np.sin(g), 0, np.cos(g)); w = _v(np.cos(g), 0, -np.sin(g)); giu = e - _v(0, cade * caso.uniform(0.8, 1.2), 0); giu /= np.linalg.norm(giu); s = lungo * misura * caso.uniform(0.50, 0.62)
            T.metti(giu * s * 0.62 + _v(0, 0.05, 0), (w + _v(0, caso.uniform(-0.2, 0.2), 0)) * s, giu * s, _v(0, 1, 0) + e * 0.5, LUNGHE, tono * caso.uniform(0.82, 1.0), caso.random() < 0.5)
    return T.chiudi()
