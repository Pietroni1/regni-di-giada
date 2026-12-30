#!/usr/bin/env python3
"""La tavola degli stemmi delle casate (shared/casata.js): ventiquattro figure, otto cornici e gli otto campi che ci stanno dentro, disegnati da formule. Tutto bianco su trasparente: le tinte
le mette chi li usa (godot/script/stemma.gd, godot/shader/vessillo.gdshader).

    python3 tools/godot/stemmi.py                    scrive godot/texture/stemmi.png (poi tools/banco/importa.sh)
    python3 tools/godot/stemmi.py --foglio foto.png [--solo 3,4,12]      un foglio per guardarli, coi numeri

La tavola ha otto colonne e cinque righe da 256 punti: tre righe di figure nell'ordine di FIGURE_STEMMA, una di cornici e una di campi nell'ordine di SCUDI_STEMMA. Le figure sono nostre, nel
genere degli stemmi di famiglia giapponesi (una forma sola, piena, che si legge da lontano): nessuna è lo stemma di una famiglia vera. Una figura nuova va IN CODA, qui e nei dati.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, "..", "..", "godot", "texture", "stemmi.png")
LATO, FITTO = 256, 3
_g = (np.arange(LATO * FITTO) + 0.5) / (LATO * FITTO) * 2 - 1
X, Y = np.meshgrid(_g, -_g)
P = np.pi
su = lambda a: (np.cos(a), np.sin(a))          # noqa: E731


# ------------------------------------------------------------------ le forme: ognuna è una distanza, negativa dentro
def disco(cx, cy, r, x=X, y=Y):
    return np.hypot(x - cx, y - cy) - r


def ovale(cx, cy, rx, ry, x=X, y=Y, gira=0.0):
    c, s = np.cos(gira), np.sin(gira); u, v = (x - cx) * c + (y - cy) * s, -(x - cx) * s + (y - cy) * c; k = np.hypot(u / rx, v / ry)
    return (k - 1) * min(rx, ry)


def tratto(a, b, ra, rb=None, x=X, y=Y):
    rb = ra if rb is None else rb; dx, dy = b[0] - a[0], b[1] - a[1]; t = np.clip(((x - a[0]) * dx + (y - a[1]) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
    return np.hypot(x - a[0] - t * dx, y - a[1] - t * dy) - (ra + (rb - ra) * t)


def curva(punti, n=10):
    p = np.array(punti, float); p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]]); out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]; out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-2]])


def pennello(punti, larghi, n=10, x=X, y=Y):
    """Una pennellata lungo una curva: la larghezza cambia da un punto all'altro."""
    c = curva([list(p) + [w] for p, w in zip(punti, larghi)], n); d = np.full(x.shape, 9.0)
    for a, b in zip(c[:-1], c[1:]):
        d = np.minimum(d, tratto(a[:2], b[:2], max(a[2], 0.001), max(b[2], 0.001), x, y))
    return d


def poligono(punti, x=X, y=Y):
    p = np.array(punti, float); d = np.full(x.shape, 9.0); s = np.ones(x.shape)
    for i in range(len(p)):
        a, b = p[i], p[i - 1]; ex, ey = b - a; wx, wy = x - a[0], y - a[1]; t = np.clip((wx * ex + wy * ey) / max(ex * ex + ey * ey, 1e-12), 0, 1)
        d = np.minimum(d, np.hypot(wx - ex * t, wy - ey * t)); c1, c2, c3 = y >= a[1], y < b[1], ex * wy > ey * wx; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * d


def arco(cx, cy, r, w, a0, a1, x=X, y=Y):
    a = np.linspace(a0, a1, 40); d = np.full(x.shape, 9.0)
    for p, q in zip(a[:-1], a[1:]):
        d = np.minimum(d, tratto((cx + r * np.cos(p), cy + r * np.sin(p)), (cx + r * np.cos(q), cy + r * np.sin(q)), w, w, x, y))
    return d


def foglia(a, b, w, x=X, y=Y):
    """Un petalo o una foglia: a punta da tutte e due le parti, da a a b, larga w."""
    dx, dy = b[0] - a[0], b[1] - a[1]; l = np.hypot(dx, dy); u, v = ((x - a[0]) * dx + (y - a[1]) * dy) / l - l / 2, np.abs(-(x - a[0]) * dy + (y - a[1]) * dx) / l
    h = l / 2; r = (h * h + w * w / 4) / w if w > 0 else 9; return np.hypot(u, v + (r - w / 2)) - r


def gira(a, x=X, y=Y):
    c, s = np.cos(a), np.sin(a); return x * c + y * s, -x * s + y * c


def e(*d):
    r = d[0]
    for q in d[1:]:
        r = np.minimum(r, q)
    return r


def senza(a, *b):
    for q in b:
        a = np.maximum(a, -q)
    return a


def davanti(sotto, sopra, stacco=0.035):
    """Una forma davanti a un'altra: attorno le resta un filo di vuoto."""
    return np.minimum(np.maximum(sotto, -(sopra - stacco)), sopra)


# ------------------------------------------------------------------ le figure
def onde():
    d = np.full(X.shape, 9.0)
    for k in range(3):
        x, y = gira(2 * P * k / 3); t = np.linspace(0, 1, 26); a = 0.35 + 3.7 * t; r = 0.80 - 0.60 * t ** 0.85; w = 0.012 + 0.175 * np.sin(P * np.clip(t * 0.93 + 0.02, 0, 1)) ** 0.75
        q = np.full(X.shape, 9.0)
        for i in range(25):
            q = np.minimum(q, tratto((r[i] * np.cos(a[i]), r[i] * np.sin(a[i])), (r[i + 1] * np.cos(a[i + 1]), r[i + 1] * np.sin(a[i + 1])), w[i], w[i + 1], x, y))
        q = senza(q, pennello([(0.70 * np.cos(b), 0.70 * np.sin(b)) for b in np.linspace(0.75, 2.2, 6)], [0.006, 0.020, 0.024, 0.022, 0.016, 0.004], 5, x, y)); d = davanti(d, q, 0.040)
    return d


def gru():
    ala = np.full(X.shape, 9.0); q = (-0.06, -0.10)
    for i, a in enumerate(np.linspace(158, 74, 8)):
        l = 0.98 - 0.10 * abs(i - 4.5) ** 1.15 * 0.55; c, s = su(np.radians(a)); f = foglia(q, (q[0] + l * c, q[1] + l * s), 0.20); ala = davanti(ala, f, 0.018)
    dietro = np.full(X.shape, 9.0); z = (0.06, -0.12)
    for i, a in enumerate(np.linspace(-14, 62, 7)):
        c, s = su(np.radians(a)); l = 0.70 + 0.07 * i; dietro = davanti(dietro, foglia(z, (z[0] + l * c * 0.86, z[1] + l * s), 0.17), 0.018)
    corpo = pennello([(-0.50, -0.42), (-0.22, -0.28), (0.06, -0.20), (0.24, -0.22), (0.38, -0.36), (0.54, -0.42), (0.66, -0.37)], [0.02, 0.10, 0.135, 0.075, 0.042, 0.040, 0.052], 8)
    corpo = e(corpo, tratto((0.68, -0.37), (0.92, -0.45), 0.034, 0.002), pennello([(-0.42, -0.40), (-0.66, -0.56), (-0.92, -0.62)], [0.030, 0.020, 0.012], 6), pennello([(-0.38, -0.44), (-0.58, -0.66), (-0.82, -0.78)], [0.030, 0.020, 0.012], 6))
    return senza(davanti(davanti(dietro, ala, 0.03), corpo, 0.035), disco(0.67, -0.36, 0.016))


def carpa():
    a = np.radians(np.linspace(118, -128, 9)); r = np.array([0.50, 0.53, 0.55, 0.56, 0.56, 0.55, 0.53, 0.52, 0.54]); pt = [(r[i] * np.cos(a[i]) - 0.04, r[i] * np.sin(a[i])) for i in range(9)]
    corpo = pennello(pt, [0.115, 0.205, 0.250, 0.255, 0.235, 0.195, 0.145, 0.090, 0.050], 8)
    coda = e(foglia(pt[-1], (-0.86, -0.10), 0.20), foglia(pt[-1], (-0.66, -0.80), 0.20), foglia(pt[-1], (-0.88, -0.42), 0.12)); pinne = e(foglia((0.62, 0.42), (0.92, 0.74), 0.20), foglia((0.74, 0.02), (0.98, 0.14), 0.16), foglia((0.20, 0.32), (-0.02, -0.02), 0.19), foglia((0.30, -0.24), (0.02, -0.24), 0.14))
    d = davanti(e(coda, pinne), corpo, 0.03)
    for k in range(5):          # le scaglie: archetti vuoti lungo il corpo
        for s in (-1, 0, 1):
            b = np.radians(62 - 34 * k - 8 * abs(s)); rr = 0.55 + 0.135 * s; c = (rr * np.cos(b) - 0.04, rr * np.sin(b)); d = senza(d, arco(c[0], c[1], 0.080, 0.0125, b - P / 2 - 1.15, b - P / 2 + 1.15))
    d = senza(d, disco(-0.13, 0.575, 0.034), arco(-0.04, 0.0, 0.55, 0.014, np.radians(76), np.radians(76.1)))
    return e(d, pennello([(-0.32, 0.50), (-0.46, 0.44), (-0.52, 0.30)], [0.020, 0.015, 0.006], 6), pennello([(-0.30, 0.56), (-0.48, 0.60), (-0.62, 0.52)], [0.020, 0.015, 0.006], 6))


def monte():
    m = poligono([(-0.95, -0.36), (-0.52, 0.30), (-0.36, 0.08), (0.0, 0.88), (0.36, 0.08), (0.52, 0.30), (0.95, -0.36)])
    neve = lambda cx, cy, l, h: poligono([(cx - l * 1.5, cy - h), (cx - l * 0.75, cy - h * 0.62), (cx - l * 0.30, cy - h * 1.12), (cx + l * 0.10, cy - h * 0.66), (cx + l * 0.55, cy - h * 1.08), (cx + l * 1.5, cy - h * 0.60), (cx + l * 1.5, cy - h * 0.60 + 0.055), (cx + l * 0.55, cy - h * 1.08 + 0.075), (cx + l * 0.10, cy - h * 0.66 + 0.070), (cx - l * 0.30, cy - h * 1.12 + 0.075), (cx - l * 0.75, cy - h * 0.62 + 0.065), (cx - l * 1.5, cy - h + 0.055)])          # noqa: E731
    d = senza(m, neve(0.0, 0.88, 0.19, 0.46), neve(-0.52, 0.30, 0.13, 0.27), neve(0.52, 0.30, 0.13, 0.27)); t = np.linspace(-0.92, 0.92, 13)
    for k, y0 in enumerate((-0.52, -0.70)):
        l = 0.92 - 0.20 * k; d = e(d, pennello([(x * l / 0.92, y0 + 0.045 * np.cos(x * 9.8 + k * P)) for x in t], [0.012] + [0.042] * 11 + [0.012], 5))
    return d


def luna():
    d = senza(disco(-0.06, 0.0, 0.88), disco(0.30, 0.13, 0.70))
    for k, (x, y, r) in enumerate(((0.30, 0.20, 0.155), (0.62, -0.22, 0.085), (0.20, -0.24, 0.070))):
        d = e(d, pennello([(x, y), (x, y + r * 0.8), (x, y + r * 2.4)], [r, r * 0.80, 0.003], 8))
    return d


def fiamma():
    d = e(pennello([(0.02, -0.72), (-0.30, -0.30), (-0.16, 0.18), (0.16, 0.44), (0.02, 0.94)], [0.10, 0.34, 0.30, 0.16, 0.004], 10), pennello([(0.10, -0.66), (0.42, -0.34), (0.44, 0.06), (0.62, 0.36)], [0.12, 0.26, 0.15, 0.004], 8), pennello([(-0.12, -0.62), (-0.56, -0.40), (-0.66, 0.02), (-0.50, 0.40)], [0.10, 0.20, 0.12, 0.004], 8), disco(0.02, -0.52, 0.36))
    dentro = pennello([(0.04, -0.70), (-0.12, -0.40), (0.02, -0.08), (0.12, 0.20)], [0.05, 0.150, 0.095, 0.004], 9)
    d = senza(d, dentro); return e(d, pennello([(0.05, -0.70), (-0.01, -0.52), (0.04, -0.30)], [0.03, 0.062, 0.004], 7))


def loto():
    d = np.full(X.shape, 9.0); b = (0.0, -0.52)
    for a, l, w in ((8, 0.95, 0.34), (172, 0.95, 0.34), (34, 1.06, 0.40), (146, 1.06, 0.40), (62, 1.20, 0.44), (118, 1.20, 0.44), (90, 1.34, 0.50)):
        c, s = su(np.radians(a)); q = foglia((b[0] - 0.05 * c, b[1] - 0.05 * s), (b[0] + l * c, b[1] + l * s * 0.98), w); d = davanti(d, q, 0.030)
        d = senza(d, tratto((b[0] + 0.30 * l * c, b[1] + 0.30 * l * s), (b[0] + 0.70 * l * c, b[1] + 0.70 * l * s), 0.013, 0.003))
    for k, l in enumerate((0.80, 0.52)):
        y0 = -0.66 - 0.135 * k; d = e(d, pennello([(-l, y0 + 0.03), (-l * 0.5, y0 - 0.03), (0, y0 + 0.01), (l * 0.5, y0 - 0.03), (l, y0 + 0.03)], [0.008, 0.036, 0.040, 0.036, 0.008], 7))
    return d


def lanterna():
    corpo = ovale(0, 0.04, 0.56, 0.56); corpo = np.maximum(corpo, np.abs(Y - 0.04) - 0.47)
    for k in range(-3, 4):
        y0 = 0.04 + 0.132 * k; corpo = senza(corpo, pennello([(-0.62, y0 + 0.030), (0, y0 - 0.026), (0.62, y0 + 0.030)], [0.0145] * 3, 8))
    d = e(corpo, np.maximum(np.abs(X) - 0.34, np.abs(Y - 0.575) - 0.050), np.maximum(np.abs(X) - 0.34, np.abs(Y + 0.495) - 0.050), np.maximum(np.abs(X) - 0.20, np.abs(Y - 0.655) - 0.030), senza(disco(0, 0.79, 0.110), disco(0, 0.79, 0.062)))
    d = senza(d, disco(0, 0.045, 0.265)); d = e(d, foglia((0.0, -0.17), (0.0, 0.27), 0.205), pennello([(0.0, -0.17), (0.09, -0.07), (0.115, 0.05)], [0.02, 0.045, 0.004], 6), pennello([(0.0, -0.17), (-0.09, -0.07), (-0.115, 0.05)], [0.02, 0.045, 0.004], 6))
    for k in range(-2, 3):
        d = e(d, tratto((0.045 * k, -0.585), (0.075 * k, -0.90 + 0.02 * abs(k)), 0.018, 0.013))
    return e(d, np.maximum(np.abs(X) - 0.125, np.abs(Y + 0.60) - 0.026))


def corvo():
    d = np.full(X.shape, 9.0)
    for s in (-1, 1):
        x = X * s; ala = np.full(X.shape, 9.0)
        for i, a in enumerate((-46, -28, -10, 8, 25, 41)):
            c, q = su(np.radians(a)); l = (0.62, 0.74, 0.84, 0.90, 0.92, 0.88)[i]; ala = davanti(ala, foglia((0.10, 0.10), (0.10 + l * c, 0.10 + l * q), 0.205, x), 0.020)
        ala = e(ala, pennello([(0.05, 0.16), (0.34, 0.42), (0.66, 0.62), (0.80, 0.72)], [0.10, 0.10, 0.055, 0.008], 7, x)); d = davanti(d, ala, 0.02)
    corpo = e(ovale(0, -0.05, 0.165, 0.36), disco(0.0, 0.40, 0.135), foglia((0.02, 0.44), (0.36, 0.40), 0.125))
    for a, l in ((-118, 0.62), (-62, 0.62), (-104, 0.72), (-76, 0.72), (-90, 0.76)):
        c, q = su(np.radians(a)); corpo = davanti(corpo, foglia((0, -0.18), (l * c, -0.18 + l * q), 0.15), 0.014)
    return senza(davanti(d, corpo, 0.035), disco(0.045, 0.435, 0.028))


def volpe():
    x = np.abs(X); f = poligono([(0, 0.36), (0.20, 0.40), (0.56, 0.92), (0.66, 0.30), (0.80, -0.06), (0.52, -0.22), (0.26, -0.52), (0.0, -0.86)] + [], x)
    f = np.where(X >= 0, poligono([(-0.4, 0.36), (0.0, 0.36), (0.20, 0.40), (0.56, 0.92), (0.66, 0.30), (0.80, -0.06), (0.52, -0.22), (0.26, -0.52), (0.0, -0.86), (-0.4, -0.86)]), 0) + np.where(X < 0, poligono([(-0.4, 0.36), (0.0, 0.36), (0.20, 0.40), (0.56, 0.92), (0.66, 0.30), (0.80, -0.06), (0.52, -0.22), (0.26, -0.52), (0.0, -0.86), (-0.4, -0.86)], -X), 0)
    f = senza(f, poligono([(0.36, 0.44), (0.53, 0.72), (0.57, 0.36)], x), foglia((0.13, -0.10), (0.52, 0.13), 0.120, x), tratto((0.30, -0.36), (0.60, -0.16), 0.016, 0.006, x), tratto((0.0, -0.36), (0.0, 0.0), 0.020, 0.003, x))
    f = senza(f, foglia((0.0, 0.10), (0.0, 0.34), 0.10), foglia((0.05, 0.12), (0.15, 0.30), 0.065, x)); return e(senza(f, ovale(0, -0.62, 0.150, 0.095)), ovale(0, -0.655, 0.098, 0.062))


def artigli():
    d = np.full(X.shape, 9.0)
    for k, (dx, l) in enumerate(((-0.46, 0.80), (0.0, 1.0), (0.46, 0.80))):
        d = e(d, pennello([(dx + 0.26 * l, 0.88 * l), (dx + 0.10 * l, 0.40 * l), (dx - 0.02, -0.10 * l), (dx - 0.20 * l, -0.90 * l)], [0.006, 0.105, 0.120, 0.004], 10))
        d = e(d, foglia((dx + 0.02 * l + 0.10, 0.18 * l), (dx + 0.30 * l * 0.7 + 0.04, 0.02 * l), 0.055), foglia((dx - 0.08, -0.26 * l), (dx - 0.26, -0.34 * l), 0.050))
    return d


def serpe():
    t = np.linspace(0, 1, 34); a = -2.2 + 9.3 * t; r = 0.13 + 0.62 * t ** 0.92; w = 0.018 + 0.108 * np.sin(np.clip(t * 1.10, 0, 1) * P * 0.62) ** 0.9; d = np.full(X.shape, 9.0)
    pt = np.stack([r * np.cos(a), r * np.sin(a)], 1)
    for i in range(33):
        d = np.minimum(d, tratto(pt[i], pt[i + 1], w[i], w[i + 1]))
    for i in range(9, 32, 2):          # le macchie sulla schiena
        v = pt[i + 1] - pt[i - 1]; v /= np.hypot(*v); d = senza(d, foglia(pt[i] - v * 0.052, pt[i] + v * 0.052, 0.062))
    v = pt[-1] - pt[-3]; v /= np.hypot(*v); n = np.array([-v[1], v[0]]); h = pt[-1] + v * 0.10; testa = e(tratto(h - v * 0.07, h + v * 0.10, 0.155, 0.085), foglia(h + v * 0.02 + n * 0.07, h - v * 0.28 + n * 0.25, 0.10), foglia(h + v * 0.02 - n * 0.07, h - v * 0.28 - n * 0.25, 0.10))
    d = davanti(d, testa, 0.022); d = senza(d, foglia(h + n * 0.045, h + v * 0.075 + n * 0.060, 0.040), foglia(h - n * 0.045, h + v * 0.075 - n * 0.060, 0.040)); q = h + v * 0.17
    return e(d, tratto(q, q + v * 0.10, 0.013), tratto(q + v * 0.10, q + v * 0.18 + n * 0.06, 0.012, 0.003), tratto(q + v * 0.10, q + v * 0.18 - n * 0.06, 0.012, 0.003))


def campana():
    prof = [(0.0, 0.56), (0.18, 0.55), (0.33, 0.46), (0.41, 0.30), (0.45, 0.0), (0.49, -0.42), (0.60, -0.72), (0.60, -0.82), (0.0, -0.82)]; tutto = prof + [(-x, y) for x, y in prof[::-1][1:-1]]
    d = poligono(tutto); x = np.abs(X)
    for y0 in (0.33, -0.20, -0.62):
        d = senza(d, np.abs(Y - y0) - 0.0155)
    for i in range(3):
        for j in range(3):
            d = senza(d, disco(0.105 + 0.108 * i, 0.215 - 0.125 * j, 0.034, x))
    d = senza(d, senza(disco(0, -0.41, 0.140), disco(0, -0.41, 0.098)), foglia((0, -0.47), (0, -0.35), 0.07), np.maximum(np.abs(X) - 0.0135, np.abs(Y - 0.065) - 0.26))
    return e(d, senza(ovale(0, 0.70, 0.185, 0.165), ovale(0, 0.70, 0.105, 0.085), Y * -1 + 0.50), tratto((-0.17, 0.60), (0.17, 0.60), 0.040))


def maschera():
    def viso(x, y):
        f = ovale(0, 0.08, 0.60, 0.80, x, y); f = np.maximum(f, ovale(0, -0.10, 0.66, 0.78, x, y)); ax = np.abs(x)
        f = senza(f, foglia((0.10, 0.10), (0.46, 0.20), 0.150, ax, y), pennello([(0.09, 0.36), (0.26, 0.45), (0.46, 0.37)], [0.012, 0.036, 0.006], 6, ax, y), pennello([(0.0, 0.18), (0.035, -0.12), (0.075, -0.20), (0.0, -0.235)], [0.004, 0.012, 0.016, 0.010], 6, ax, y))
        return senza(f, pennello([(0.0, -0.45), (0.13, -0.425), (0.25, -0.36)], [0.052, 0.046, 0.006], 6, ax, y), ovale(0.0, 0.62, 0.050, 0.070, x, y))
    z = [(0.10, 1.2), (0.02, 0.66), (0.16, 0.44), (0.00, 0.20), (0.14, -0.02), (0.02, -0.30), (0.16, -0.52), (0.04, -1.2)]; destra = poligono(z + [(1.5, -1.2), (1.5, 1.2)])
    a = np.maximum(viso(X + 0.045, Y - 0.015), -destra + 0.020); x, y = gira(-0.10, X - 0.085, Y + 0.055); b = np.maximum(viso(x, y), -poligono(z + [(1.5, -1.2), (1.5, 1.2)], x, y) * -1 + 0.020)
    return e(a, b)


def spade():
    def una(x, y):
        lama = pennello([(-0.32, -0.36), (0.05, 0.06), (0.40, 0.52), (0.64, 0.94)], [0.062, 0.066, 0.060, 0.003], 10, x, y); lama = senza(lama, pennello([(-0.22, -0.23), (0.10, 0.145), (0.40, 0.56)], [0.004, 0.0105, 0.003], 8, x, y))
        g = tratto((-0.46, -0.27), (-0.23, -0.47), 0.050, 0.050, x, y); man = pennello([(-0.38, -0.43), (-0.56, -0.64), (-0.72, -0.84)], [0.058, 0.055, 0.060], 6, x, y)
        for k in range(4):
            c = (-0.45 - 0.075 * k, -0.515 - 0.090 * k); man = senza(man, foglia((c[0] - 0.040, c[1]), (c[0] + 0.040, c[1]), 0.040, x, y))
        return e(senza(lama, g - 0.025), g, senza(man, g - 0.025))
    return davanti(una(X, Y), una(-X, Y), 0.038)


def ventagli():
    d = np.full(X.shape, 9.0)
    for k in range(3):
        x, y = gira(2 * P * k / 3); y = y - 0.10; r, a = np.hypot(x, y), np.arctan2(x, y); f = np.maximum(np.maximum(r - 0.80, 0.36 - r), (np.abs(a) - 0.92) * r); passo = 0.92 * 2 / 7; f = np.maximum(f, 0.013 - np.abs((np.mod(a / passo + 0.5, 1) - 0.5)) * passo * r)
        orlo = 0.80 - 0.055 * np.abs(np.mod(a / passo, 1) - 0.5) * 2; f = np.maximum(f, r - orlo); st = np.maximum(np.maximum(r - 0.36, 0.02 - r), (np.abs(np.mod(a / passo + 0.5, 1) - 0.5) * passo * r - 0.0175)); st = np.maximum(st, (np.abs(a) - 0.80) * r); f = e(f, st, disco(0, 0.0, 0.058, x, y)); f = senza(f, np.abs(r - 0.66) - 0.012)
        d = davanti(d, f, 0.02)
    return d


def teschio():
    x = np.abs(X); d = e(ovale(0, 0.24, 0.62, 0.60), poligono([(-0.42, 0.1), (0.42, 0.1), (0.40, -0.34), (0.33, -0.44), (-0.33, -0.44), (-0.40, -0.34)]), np.maximum(ovale(0, -0.52, 0.34, 0.34), -0.80 - Y)); d = e(d, ovale(0.44, -0.02, 0.18, 0.22, x))
    d = senza(d, ovale(0.255, 0.055, 0.175, 0.165, x, Y, 0.25), poligono([(0.0, -0.06), (0.095, -0.25), (0.030, -0.235), (-0.030, -0.235), (-0.095, -0.25)]), pennello([(-0.36, -0.475), (0, -0.505), (0.36, -0.475)], [0.012, 0.0165, 0.012], 7))
    for k in range(4):
        d = senza(d, tratto((0.078 * k, -0.36), (0.074 * k, -0.68 + 0.02 * k), 0.0125, 0.0105, x))
    return senza(d, pennello([(0.20, 0.78), (0.13, 0.62), (0.21, 0.54), (0.14, 0.40)], [0.016, 0.014, 0.012, 0.003], 5))


def bambu():
    d = np.full(X.shape, 9.0); n = (0.0, 0.30)
    for a, l, w in ((-158, 0.90, 0.25), (-22, 0.90, 0.25), (-128, 1.02, 0.28), (-52, 1.02, 0.28), (-90, 1.12, 0.30)):
        c, s = su(np.radians(a)); q = foglia((n[0] + 0.05 * c, n[1] + 0.05 * s), (n[0] + l * c, n[1] + l * s), w); q = senza(q, tratto((n[0] + 0.16 * c, n[1] + 0.16 * s), (n[0] + 0.80 * l * c, n[1] + 0.80 * l * s), 0.014, 0.003)); d = davanti(d, q, 0.028)
    for a, l in ((38, 0.66), (142, 0.66)):
        c, s = su(np.radians(a)); d = davanti(d, senza(foglia((n[0] + 0.05 * c, n[1] + 0.05 * s), (n[0] + l * c, n[1] + l * s), 0.19), tratto((n[0] + 0.14 * c, n[1] + 0.14 * s), (n[0] + 0.5 * l * c, n[1] + 0.5 * l * s), 0.011, 0.003)), 0.025)
    st = e(tratto((0, 0.34), (0, 0.60), 0.052), tratto((0, 0.66), (0, 0.90), 0.052)); return davanti(davanti(d, st, 0.02), senza(disco(0, 0.30, 0.095), disco(0, 0.30, 0.042)), 0.02)


def nodo():
    t = np.linspace(0, 2 * P, 121); px, py, pz = (np.sin(t) + 2 * np.sin(2 * t)) / 3.25, (np.cos(t) - 2 * np.cos(2 * t)) / 3.25 + 0.02, -np.sin(3 * t); d = np.full(X.shape, 9.0); ordine = np.argsort((pz[:-1] + pz[1:]))
    x, y = gira(0.0)
    for i in ordine:
        q = tratto((px[i], py[i]), (px[i + 1], py[i + 1]), 0.118, 0.118, x, y); v = np.array([px[i + 1] - px[i], py[i + 1] - py[i]]); u = ((x - px[i]) * v[0] + (y - py[i]) * v[1]) / (v @ v)
        largo = np.where((u > -0.2) & (u < 1.2), q - 0.038, 9.0); d = np.minimum(np.where(largo < 0, np.maximum(d, -largo), d), q)
    solco = np.full(X.shape, 9.0)
    for i in range(120):
        if pz[i] > -0.35:
            solco = np.minimum(solco, tratto((px[i], py[i]), (px[i + 1], py[i + 1]), 0.017, 0.017, x, y))
    return senza(d, solco)


def occhio():
    f = foglia((-0.80, 0.0), (0.80, 0.0), 0.78); d = senza(f, f + 0.075); iride = np.maximum(senza(disco(0, 0, 0.285), senza(disco(0, 0, 0.215), disco(0, 0, 0.140))), f + 0.02); d = e(d, senza(iride, disco(0.05, 0.06, 0.042)))
    for a in np.linspace(24, 156, 7):
        c, s = su(np.radians(a)); r0 = 0.50 + 0.16 * abs(c) ** 1.5; l = 0.36 - 0.10 * abs(c)
        for g in (1, -1):
            d = e(d, foglia((r0 * c * 1.05, g * r0 * s * 0.98), ((r0 + l) * c * 1.05, g * (r0 + l) * s), 0.105 if g > 0 else 0.080))
    return d


def tuono():
    """Tre folgori da un tamburo: larghe dove partono, a punta dove arrivano."""
    d = np.full(X.shape, 9.0); z = [(-0.085, 0.24), (0.120, 0.24), (0.055, 0.46), (0.215, 0.46), (-0.045, 0.98), (0.015, 0.60), (-0.150, 0.60)]
    for k in range(3):
        x, y = gira(2 * P * k / 3); d = e(d, poligono(z, x, y))
        for g in (-1, 1):          # e le nuvole fra una e l'altra: due riccioli
            u, v = gira(2 * P * k / 3 + P / 3); d = e(d, pennello([(0.0, 0.40), (0.17 * g, 0.46), (0.27 * g, 0.62), (0.15 * g, 0.72), (0.085 * g, 0.61)], [0.050, 0.060, 0.052, 0.036, 0.012], 7, u, v))
    return e(d, senza(disco(0, 0, 0.235), senza(disco(0, 0, 0.175), disco(0, 0, 0.135))))


def ciliegio():
    d = np.full(X.shape, 9.0)
    for k in range(5):
        x, y = gira(2 * P * k / 5); p = np.maximum(np.maximum(ovale(0.0, 0.52, 0.335, 0.385, x, y), ovale(0, 0.40, 0.40, 0.54, x, y)), -foglia((0, 1.10), (0, 0.74), 0.24, x, y)); p = senza(p, tratto((0, 0.24), (0, 0.56), 0.014, 0.006, x, y), tratto((0.055, 0.24), (0.14, 0.50), 0.012, 0.005, np.abs(x), y), disco(0, 0.585, 0.026, x, y), disco(0.150, 0.530, 0.024, np.abs(x), y)); d = davanti(d, p, 0.030)
    return davanti(d, senza(disco(0, 0, 0.115), disco(0, 0, 0.050)), 0.030)


def frecce():
    def una(x, y):
        f = np.maximum(np.abs(x) - 0.030, np.abs(y) - 0.70); f = e(f, poligono([(0.0, 0.98), (0.115, 0.60), (0.036, 0.655), (-0.036, 0.655), (-0.115, 0.60)], x, y)); ax = np.abs(x)
        for k in range(4):
            y0 = -0.42 - 0.115 * k; f = e(f, poligono([(0.042, y0), (0.160, y0 - 0.115), (0.160, y0 - 0.205), (0.042, y0 - 0.090)], ax, y))
        return f
    d = una(X, Y)
    for a in (0.80, -0.80):
        x, y = gira(a); d = davanti(d, una(x, y), 0.036)
    lega = e(tratto((-0.17, 0.035), (0.17, 0.035), 0.030), tratto((-0.17, -0.05), (0.17, -0.05), 0.030)); return davanti(d, lega, 0.018)


def lupo():
    P1 = [(-0.4, 0.42), (0.0, 0.42), (0.17, 0.50), (0.40, 0.95), (0.56, 0.52), (0.60, 0.30), (0.88, 0.22), (0.70, 0.02), (0.92, -0.16), (0.66, -0.26), (0.76, -0.50), (0.46, -0.46), (0.36, -0.66), (0.24, -0.62), (0.18, -0.86), (0.0, -0.92), (-0.4, -0.92)]
    f = np.where(X >= 0, poligono(P1), poligono(P1, -X)); x = np.abs(X)
    f = senza(f, poligono([(0.30, 0.52), (0.40, 0.76), (0.47, 0.50)], x), foglia((0.13, 0.04), (0.44, 0.22), 0.105, x), pennello([(0.10, 0.18), (0.13, -0.18), (0.24, -0.38), (0.22, -0.54)], [0.004, 0.018, 0.018, 0.004], 7, x), tratto((0.36, -0.10), (0.60, -0.02), 0.015, 0.004, x), tratto((0.36, -0.26), (0.54, -0.30), 0.015, 0.004, x), foglia((0.0, 0.10), (0.0, 0.40), 0.075), foglia((0.045, 0.22), (0.145, 0.42), 0.060, x))
    muso = poligono([(-0.105, -0.44), (0.105, -0.44), (0.065, -0.55), (0.0, -0.585), (-0.065, -0.55)]); f = davanti(f, muso, 0.030); return senza(f, tratto((0, -0.60), (0, -0.70), 0.014), pennello([(0.0, -0.70), (0.09, -0.735), (0.16, -0.69)], [0.016, 0.017, 0.004], 5, x))


FIGURE = [onde, gru, carpa, monte, luna, fiamma, loto, lanterna, corvo, volpe, artigli, serpe, campana, maschera, spade, ventagli, teschio, bambu, nodo, occhio, tuono, ciliegio, frecce, lupo]


# ------------------------------------------------------------------ gli scudi: (cornice, campo)
def _contorno(f, dentro, w):
    return np.abs(f + dentro) - w


def scudi():
    ang, r = np.arctan2(Y, X), np.hypot(X, Y); out = []
    f = disco(0, 0, 0.955); out.append((_contorno(f, 0.075, 0.021), f))
    out.append((_contorno(f, 0.085, 0.056), f))
    f = (np.abs(X) + np.abs(Y) - 0.965) / np.sqrt(2); out.append((e(_contorno(f, 0.070, 0.020), _contorno(f, 0.132, 0.0085)), f))
    h = np.maximum(np.abs(X), np.abs(X) * 0.5 + np.abs(Y) * 0.8660) - 0.845; f = np.maximum(np.abs(Y) * 0.8660 + np.abs(X) * 0.5, np.abs(X)) - 0.845; out.append((e(_contorno(h, 0.060, 0.022), _contorno(h, 0.130, 0.0095)), f))
    q = np.maximum(np.maximum(np.abs(X), np.abs(Y)) - 0.86, -np.hypot(np.abs(X) - 0.86, np.abs(Y) - 0.86) + 0.215); out.append((_contorno(q, 0.075, 0.021), q))
    f = r - (0.845 + 0.105 * np.abs(np.cos(ang * 4)) ** 0.72); out.append((_contorno(f, 0.085, 0.022), f))
    t = np.linspace(0, 1, 15); lato = [(0.80 * (1 - k ** 2.1) ** 0.90, 0.06 - 1.00 * k) for k in t]; alto = [(x, 0.80 + 0.060 * np.cos(x * 7.85)) for x in np.linspace(-0.80, 0.80, 23)]
    sc = poligono(alto + [(0.80, 0.4)] + lato + [(-x, y) for x, y in lato[::-1][1:]] + [(-0.80, 0.4)]); out.append((_contorno(sc, 0.080, 0.022), sc))
    raggi = np.abs(np.mod(ang / (2 * P) * 16 + 0.5, 1) - 0.5) * 2; f = r - (0.77 + 0.195 * (1 - raggi) ** 1.05); out.append((e(_contorno(r - 0.73, 0.0, 0.021), np.maximum(np.maximum(r - (0.77 + 0.195 * (1 - raggi) ** 1.05) + 0.045, 0.795 - r), (raggi - 0.62) * 0.2)), f))
    return out


def macchia(d):
    """Da distanza a copertura, sfumata su un punto e mezzo della misura finale."""
    a = np.clip(0.5 - d / (2.0 / LATO) / 1.3, 0, 1).reshape(LATO, FITTO, LATO, FITTO).mean((1, 3)); return a


def main():
    solo = [int(v) for v in sys.argv[sys.argv.index("--solo") + 1].split(",")] if "--solo" in sys.argv else None
    celle = {}
    for i, f in enumerate(FIGURE):
        if solo is None or i in solo:
            celle[i] = macchia(f())
    for i, (c, k) in enumerate(scudi()):
        celle[24 + i] = macchia(c); celle[32 + i] = macchia(k)
    if "--foglio" in sys.argv:
        dove = sys.argv[sys.argv.index("--foglio") + 1]; quali = solo or list(range(24)); col = 6 if solo is None else min(len(solo), 4); l = 250 if solo is None else 420; tinte = [((163, 32, 28), (217, 166, 60)), ((34, 48, 92), (233, 223, 198)), ((23, 20, 26), (217, 80, 42)), ((35, 80, 61), (246, 244, 238))]
        t = Image.new("RGB", (l * col, l * -(-len(quali) // col)), (62, 52, 46)); q = ImageDraw.Draw(t)
        for n, i in enumerate(quali):
            s = i % 8; a, b = tinte[(i // 2) % 4]; campo, cor = celle[32 + s], celle[24 + s]; fig = Image.fromarray((celle[i] * 255).astype(np.uint8)).resize((l, l), Image.LANCZOS)
            m = Image.new("RGB", (l, l), (62, 52, 46)); m.paste(a, (0, 0), Image.fromarray((campo * 255).astype(np.uint8)).resize((l, l), Image.LANCZOS)); m.paste(b, (0, 0), Image.fromarray((cor * 255).astype(np.uint8)).resize((l, l), Image.LANCZOS))
            k = int(l * GRANDI[s][0]); m.paste(b, ((l - k) // 2, (l - k) // 2 - int(l * GRANDI[s][1])), fig.resize((k, k), Image.LANCZOS)); t.paste(m, (n % col * l, n // col * l)); q.text((n % col * l + 5, n // col * l + 3), str(i), fill=(255, 240, 160))
        t.save(dove); print(dove, t.size); return
    tav = np.zeros((LATO * 5, LATO * 8), np.uint8)
    for i, c in celle.items():
        tav[i // 8 * LATO:(i // 8 + 1) * LATO, i % 8 * LATO:(i % 8 + 1) * LATO] = np.round(c * 255).astype(np.uint8)
    im = Image.merge("LA", (Image.new("L", (LATO * 8, LATO * 5), 255), Image.fromarray(tav))); im.save(USCITA, optimize=True); print("scritto", os.path.normpath(USCITA), im.size, os.path.getsize(USCITA) // 1024, "KB")


# quanto è grande la figura dentro ogni scudo, e di quanto sale (le stesse di stemma.gd)
GRANDI = [(0.70, 0.0), (0.66, 0.0), (0.56, 0.0), (0.62, 0.0), (0.68, 0.0), (0.66, 0.0), (0.62, 0.03), (0.58, 0.0)]

if __name__ == "__main__":
    main()
