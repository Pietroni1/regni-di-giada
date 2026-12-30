#!/usr/bin/env python3
"""Le parti dure degli stendardi delle casate (godot/script/vessillo.gd): la punta col ciuffo, la traversa coi suoi anelli, l'asta, lo zoccolo di pietra e la staffa della sella. La stoffa è uno
shader (vessillo.gdshader), lo stemma una tavola (tools/godot/stemmi.py).

    python3 tools/effetti/vessillo.py                                scrive godot/modelli/vessillo.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/vessillo.py --solo puntale --foto cartella      l'anteprima (le stesse opzioni di oggetti.py)

Scolpite a un terzo del vero, come il bottino e i cofani: nel gioco si mettono a scala 3. Tre materie a pezzo coi colori dei vertici di sempre; i colori stanno in vessillo.gd, RICETTE.
Assi come nel gioco: y in alto, il davanti verso +z. L'asta va da y = 0 a y = 1 (la si stira alla sua misura), la punta e la traversa hanno lo zero dove toccano l'asta.
"""
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from bottino import _cordone, _di, _fai, _nappa  # noqa: E402
from oggetti import principale  # noqa: E402
from scolpisci import V, anello, capsula, catena, ellissoide, fondi, scatola  # noqa: E402
from statue import consuma, rumore  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "vessillo.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "vessillo.json")
T = 2 * np.pi


def puntale():
    """Una lama a foglia fra due mezzelune, il collare d'ottone, e sotto il ciuffo di crine rosso."""
    def f(p):
        x, y, z = p.T; ax = np.abs(x); r = np.hypot(x, z); an = np.arctan2(z, x)
        k = np.clip((y - 0.052) / 0.118, 0, 1); largo = 0.0215 * np.sin(np.pi * np.clip(0.16 + 0.84 * k, 0, 1)) ** 0.8
        lama = np.maximum(np.maximum(ax + np.abs(z) * 3.4 - largo, y - 0.171), 0.046 - y) * 0.42
        luna = np.maximum(np.maximum(np.hypot(ax - 0.0, y - 0.092) - 0.050, 0.037 - np.hypot(x, y - 0.104)), np.abs(z) - 0.0052); luna = np.maximum(luna, y - 0.098)
        ott = np.minimum(np.maximum(r - (0.0135 + 0.0030 * np.cos(np.clip((y - 0.030) / 0.030, -1, 1) * np.pi)), np.abs(y - 0.026) - 0.027), np.minimum(anello(p, (0, 0.004, 0), 1, 0.0135, 0.0052), anello(p, (0, 0.047, 0), 1, 0.0120, 0.0046)))
        c = np.clip((0.004 - y) / 0.075, 0, 1); crine = np.maximum(np.maximum(r - (0.0135 + 0.0230 * c ** 0.7) * (1 + 0.10 * np.cos(an * 13 + 9 * c) + 0.05 * np.cos(an * 29)), y - 0.002), -0.072 + 0.010 * np.cos(an * 7) - y) * 0.7
        return _di((np.minimum(lama, luna), 0), (ott, 1), (crine, 2))
    return _fai(f, (-0.060, -0.085, -0.050), (0.060, 0.178, 0.050), 0.0030, 3600, luce=(0.005, 0.015, 0.04))


def traversa():
    """Larga un metro e trenta: legno scuro, i capi arrotolati a nuvola, cinque anelli da cui pende il telo, un cordone che scende dall'asta e due nappe."""
    def f(p):
        x, y, z = p.T; ax = np.abs(x); s = np.stack([ax, y, z], 1)
        leg = capsula(s, V(0, 0, 0.018), V(0.196, 0, 0.018), 0.0098, 0.0088); leg = np.minimum(leg, np.maximum(np.hypot(y, z - 0.018) - 0.0125, np.abs(np.abs(ax - 0.10) - 0.062) - 0.0055))
        a = np.linspace(-0.6, 4.6, 12); ric = catena(s, [(0.212 + 0.0165 * (1 - i / 13) * np.cos(q) * 1.0, 0.0135 + 0.0165 * (1 - i / 13) * np.sin(q - 1.0), 0.018) for i, q in enumerate(a)], [0.0082 - 0.0004 * i for i in range(12)], 0.003)
        ott = np.minimum(ric, ellissoide(s, (0.2105, 0.0135, 0.018), (0.0065, 0.0065, 0.0095))); ott = np.minimum(ott, np.maximum(np.hypot(y, z - 0.018) - 0.0118, np.abs(ax - 0.192) - 0.0060))
        for c in (0.0, 0.0875, 0.175):
            ott = np.minimum(ott, anello(s, (c, -0.0105, 0.018), 0, 0.0170, 0.0030))
        ott = np.minimum(ott, np.maximum(np.maximum(np.hypot(x, z) - 0.0205, 0.0140 - np.hypot(x, z)), np.abs(y) - 0.0135))
        cor = _cordone(s, [(0.004, 0.066, 0.012), (0.060, 0.050, 0.019), (0.120, 0.026, 0.024), (0.176, 0.009, 0.024)], 0.0040); cor = np.minimum(cor, _nappa(s, (0.2105, -0.006, 0.020), (0.06, -1, 0.0), 0.062, 0.0098))
        return _di((consuma(leg, p, 0.0008, 60, 2), 0), (ott, 1), (cor, 2))
    return _fai(f, (-0.245, -0.080, -0.030), (0.245, 0.078, 0.045), 0.0033, 5200, luce=(0.005, 0.015, 0.04))


def asta():
    """Da 0 a 1: si stira in altezza. Lacca nera con gli anelli d'ottone ai quarti, il piede ferrato."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); leg = np.maximum(r - (0.0145 - 0.0030 * y), np.abs(y - 0.5) - 0.5); ott = np.maximum(r - 0.0172, y - 0.035)
        ott = np.maximum(ott, -y)
        for h in (0.25, 0.5, 0.75, 0.985):
            ott = np.minimum(ott, np.maximum(r - 0.0165, np.abs(y - h) - 0.0060))
        return _di((leg, 0), (ott, 1))
    return _fai(f, (-0.026, -0.008, -0.026), (0.026, 1.008, 0.026), 0.0042, 1500, luce=(0.005, 0.015, 0.04))


def zoccolo():
    """La pietra che tiene l'asta: un tronco di piramide coi riccioli di nuvola sulle quattro facce, sbeccato, il muschio in basso."""
    def f(p):
        x, y, z = p.T; ax, az = np.abs(x), np.abs(z); k = 1 - 0.30 * np.clip(y / 0.150, 0, 1); q = np.stack([x / k, y, z / k], 1); fac = np.maximum(ax, az) / k; u = np.where(ax > az, z, x) / k
        b = scatola(q, (0, 0.075, 0), (0.128, 0.075, 0.128), 0.010); b = np.minimum(b, scatola(p, (0, 0.012, 0), (0.150, 0.020, 0.150), 0.006)); b = np.minimum(b, scatola(p, (0, 0.152, 0), (0.098, 0.012, 0.098), 0.006))
        v = y - 0.078; ric = np.full(len(p), 9.0)
        for s in (-1, 1):
            w = np.hypot(u - 0.044 * s, v + 0.004); a = np.arctan2(v + 0.004, (u - 0.044 * s) * s); ric = np.minimum(ric, np.abs(np.mod(w - 0.0052 * a, 0.0165) - 0.00825) - 0.0024 + np.maximum(w - 0.036, 0) * 3)
        ric = np.minimum(ric, np.maximum(np.abs(v + 0.044) - 0.0026, np.abs(u) - 0.098)); b = np.maximum(b, -np.maximum(ric, 0.1215 - fac))
        b = consuma(b, p, 0.0045, 11, 5, 0.004); b = np.maximum(b, -np.maximum(np.hypot(x, z) - 0.0195, 0.10 - y))
        mus = np.maximum(b - 0.0022, -(0.55 - rumore(p, 22, 3)) * 0.02 + np.maximum(y - 0.055 * rumore(p, 9, 8) * 1.6, 0) * 0.6)
        ott = np.maximum(np.maximum(np.hypot(x, z) - 0.030, 0.0190 - np.hypot(x, z)), np.abs(y - 0.166) - 0.0085)
        return _di((b, 0), (ott, 1), (mus, 2))
    return _fai(f, (-0.165, -0.012, -0.165), (0.165, 0.180, 0.165), 0.0052, 3800, luce=(0.008, 0.025, 0.08))


def staffa():
    """Quello che tiene l'asta dietro la sella: un bicchiere di cuoio cerchiato, con due cinghie."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); cuo = np.maximum(np.maximum(r - 0.0235, 0.0155 - r), np.abs(y - 0.040) - 0.040); cuo = np.minimum(cuo, np.maximum(r - 0.0235, np.abs(y - 0.003) - 0.004))
        cuo = np.minimum(cuo, scatola(p, (0, 0.022, 0.034), (0.013, 0.0052, 0.026), 0.003)); cuo = np.minimum(cuo, scatola(p, (0, 0.060, 0.030), (0.013, 0.0052, 0.022), 0.003))
        ott = np.minimum(np.maximum(np.maximum(r - 0.0262, 0.0190 - r), np.abs(np.abs(y - 0.041) - 0.034) - 0.0042), np.minimum(ellissoide(p, (0, 0.022, 0.050), (0.0070, 0.0085, 0.0070)), ellissoide(p, (0, 0.060, 0.044), (0.0070, 0.0085, 0.0070))))
        return _di((cuo, 0), (ott, 1))
    return _fai(f, (-0.034, -0.010, -0.034), (0.034, 0.090, 0.070), 0.0032, 1400, luce=(0.005, 0.015, 0.04))


FORME = {"puntale": puntale, "traversa": traversa, "asta": asta, "zoccolo": zoccolo, "staffa": staffa}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, tuple(FORME))
    if os.path.exists(DATI):
        os.remove(DATI)          # niente punti annotati: non servono
