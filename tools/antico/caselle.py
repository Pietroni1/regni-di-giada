#!/usr/bin/env python3
"""Le caselle degli oggetti (borsa, barra, botteghe): ferro battuto con dentro lo smalto della rarità, il fondo è un pozzo scuro col suo colore appena acceso.

    python3 tools/antico/caselle.py uscita.png          le sei in fila, per guardarle

Le mette in coda al foglio delle icone `tools/godot/icone_oggetti.py`: 0-4 comune, pregiato, raro, epico, leggendario; 5 la casella vuota. Le disegna `IconeOggetti.disegna`, con l'oggetto sopra.
La rarità si legge due volte: dal colore e dalla cornice (le borchie dall'epico, i cantonali d'oro sul leggendario), per chi i colori li distingue male.
"""
import sys

import numpy as np
from PIL import Image

L = 128
SMUSSO = 9.0
FERRO = np.array([0.215, 0.190, 0.165])
ORO = np.array([0.74, 0.53, 0.22])
# smalto della cornice, colore in fondo al pozzo
GRADI = [None, ([0.27, 0.56, 0.20], [0.055, 0.150, 0.045]), ([0.21, 0.41, 0.80], [0.040, 0.100, 0.230]), ([0.52, 0.25, 0.77], [0.140, 0.055, 0.230]), ([0.93, 0.44, 0.08], [0.290, 0.120, 0.025]), None]


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def nube(caso, passo):
    """Rumore dolce a macchie di `passo` punti."""
    n = L // passo + 2
    g = caso.random((n, n))
    y, x = np.mgrid[0:L, 0:L] / passo
    i, j = y.astype(int), x.astype(int)
    u, v = y - i, x - j
    u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    return (g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u


def dentro(x, y, m):
    """Quanti punti si è dentro la casella dagli angoli tagliati, ristretta di `m`."""
    ax, ay = np.abs(x - L / 2 + 0.5), np.abs(y - L / 2 + 0.5)
    h = L / 2 - m
    return np.minimum(np.minimum(h - ax, h - ay), (2 * h - SMUSSO * 0.8 - ax - ay) * 0.7071)


def quadretti(q, lato):
    """Fermato su quadretti di `lato` punti."""
    n = L // lato
    return np.kron(q[:n * lato, :n * lato].reshape(n, lato, n, lato).mean((1, 3)), np.ones((lato, lato)))


def casella(grado):
    caso = np.random.default_rng(90 + grado)
    y, x = np.mgrid[0:L, 0:L].astype(float)
    d = dentro(x, y, 2.0)
    macchie = 0.55 * nube(caso, 16) + 0.30 * nube(caso, 8) + 0.15 * nube(caso, 4)
    grana = quadretti(caso.random((L, L)), 2)
    # il pozzo: pietra scura, più nera agli orli, e in basso il colore della rarità come una brace coperta
    pietra = quadretti(macchie, 4) * 0.7 + grana * 0.3
    r = np.hypot((x - 63.5) / 60, (y - 74) / 62)
    fondo = np.array([0.062, 0.052, 0.045])[None, None] * (0.62 + 0.80 * pietra)[..., None]
    if GRADI[grado]:
        lume = quadretti(np.clip(1.15 - r, 0, 1) ** 1.3 * (0.72 + 0.56 * macchie), 2)
        lume = np.floor(lume * 9 + 0.5) / 9
        fondo = fondo + np.array(GRADI[grado][1])[None, None] * lume[..., None]
    else:
        fondo = fondo + np.array([0.070, 0.062, 0.054])[None, None] * quadretti(np.clip(1.1 - r, 0, 1) ** 1.3, 2)[..., None]
    fondo *= (0.30 + 0.70 * liscio(9, 26, d))[..., None]
    if grado == 5:                           # vuota: solo l'incavo, col filo di ferro
        fondo *= 0.62
    # la cornice di ferro: luce sul filo in alto a sinistra, ombra in basso, tacche
    largo = 11.0 if grado < 5 else 5.0
    corr = np.clip(d / largo, 0, 1)
    tondo = np.sin(corr * np.pi)
    verso = np.where(np.minimum(x, y) < np.minimum(L - 1 - x, L - 1 - y), 1.0, -1.0) * np.where(corr < 0.5, 1.0, -1.0)
    ferro = FERRO[None, None] * (0.50 + 0.55 * tondo + 0.26 * verso * (1 - tondo) + 0.85 * (quadretti(macchie, 2) - 0.5) + 0.30 * (grana - 0.5))[..., None]
    ruggine = liscio(0.55, 0.70, quadretti(nube(caso, 8) * 0.7 + 0.3 * caso.random((L, L)), 2))
    if grado == 5:
        ferro *= 0.62
    ferro = ferro * (1 - 0.6 * ruggine[..., None]) + np.array([0.155, 0.072, 0.030])[None, None] * (0.6 * ruggine)[..., None]
    out = np.where((d < largo)[..., None], ferro, fondo)
    if GRADI[grado]:
        # lo smalto nel solco: dove è saltato si vede il ferro
        a, b = 2.6, 8.4
        solco = (d > a) & (d < b)
        filo = np.clip((d - a) / (b - a), 0, 1)
        rotto = liscio(0.67, 0.71, quadretti(0.75 * nube(caso, 8) + 0.25 * caso.random((L, L)), 2))
        sm = np.array(GRADI[grado][0])[None, None] * (0.62 + 0.40 * np.sin(filo * np.pi) + 0.22 * (y < L / 2) * (filo < 0.5) + 0.50 * (quadretti(macchie, 2) - 0.5))[..., None]
        sm = sm * (1 - rotto[..., None] * 0.92) + ferro * 0.6 * rotto[..., None]
        out = np.where(solco[..., None], sm, out)
        out = np.where(((np.abs(d - a) < 0.7) | (np.abs(d - b) < 0.7))[..., None], out * 0.42, out)
    out = np.where((np.abs(d - largo) < 1.2)[..., None], out * 0.30, out)
    # borchie agli angoli dall'epico, cantonali d'oro sul leggendario
    ax, ay = np.minimum(x, L - 1 - x), np.minimum(y, L - 1 - y)
    if grado == 4:
        lun = np.minimum(ax, ay) < 9.0
        canto = lun & (np.maximum(ax, ay) < 31) & (d > 0.8)
        l_ = 0.62 + 0.55 * np.sin(np.clip(np.minimum(ax, ay) / 9.0, 0, 1) * np.pi) + 0.55 * (quadretti(macchie, 2) - 0.5) + 0.18 * (y < L / 2)
        out = np.where(canto[..., None], ORO[None, None] * l_[..., None], out)
        out = np.where((lun & (np.abs(np.maximum(ax, ay) - 31) < 1.2) & (d > 0.8))[..., None], out * 0.25, out)
    if grado in (3, 4):
        q = np.abs(ax - 11.5) + np.abs(ay - 11.5)
        out = np.where((q < 9.5)[..., None], np.array([0.03, 0.022, 0.018])[None, None], out)
        luce = 0.75 + 0.50 * np.clip((11.5 - ay + 11.5 - ax) / 9.0 * np.where((x < L / 2) & (y < L / 2), 1.0, 0.4), -0.6, 1)
        out = np.where((q < 7.4)[..., None], (ORO if grado == 3 else np.array([1.0, 0.82, 0.46]))[None, None] * luce[..., None], out)
    # pochi toni
    out = np.clip(out, 0, 1)
    lu = np.maximum(out @ np.array([0.30, 0.55, 0.15]), 1e-3)
    out = np.clip(out * (np.maximum(np.round(lu ** 0.75 * 26), 0.7) / 26)[..., None] ** (1 / 0.75) / lu[..., None], 0, 1)
    alfa = np.clip(d + 0.5, 0, 1)
    # il filo nero di fuori
    out = np.where((d < 1.6)[..., None], out * 0.22, out)
    return Image.fromarray((np.dstack([out, alfa]) * 255 + 0.5).astype(np.uint8), 'RGBA')


if __name__ == '__main__':
    tutte = Image.new('RGBA', (L * 6, L))
    for g in range(6):
        tutte.paste(casella(g), (g * L, 0))
    tutte.save(sys.argv[1])
