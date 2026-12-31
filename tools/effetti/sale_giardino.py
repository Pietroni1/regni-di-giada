#!/usr/bin/env python3
"""Il Giardino della Luna Sommersa, scolpito. La luna è caduta nello stagno e si è rotta, e i giardinieri ne hanno piantato i pezzi: sotto tutto quello che cresce c'è una scheggia di luna,
e ogni lume del giardino è una di quelle. In fondo Lian la sta rimettendo insieme.

    OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 python3 tools/effetti/sale_giardino.py                  scrive godot/modelli/sale_giardino.glb (poi tools/banco/importa.sh)
    … --solo siepe_gobba,pilastro_a --foto cartella      l'anteprima di quelle dette            … --solo siepe_gobba --dentro      le rifà dentro il file, senza toccare le altre

I volumi sono campi di distanza (`Forma`, in sale_attrezzi.py) snelliti; foglie, fronde, petali e ferri sottili sono reti fatte a mano. Assi: y in alto, il pavimento a y = 0; un pezzo da muro ha
il davanti verso +z e z = 0 è il filo del muro (chi cammina si ferma lì davanti: sotto i 2,2 metri niente sporge più di 35 centimetri). Metri veri.

Colori dei vertici (li legge godot/shader/giardino.gdshaderinc): R quanta luce arriva nelle pieghe, G quanto si muove al vento, B spigolo (sulle foglie: la tinta), A la materia / 15.
UV: metri / 16 sulle cose che hanno un verso (fronde, foglie: di lato e per il lungo, da 0 a 1). UV2: x un numero a caso, y = 1 le foglie e i petali veri (sennò la foglia è quella della pelle dipinta).
"""
import argparse, json, os, struct, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from sale_giardino_attrezzi import *  # noqa: E402,F401,F403
from sale_giardino_attrezzi import _radici, _giro  # noqa: E402
import sale_giardino_ali as ALI  # noqa: E402
import sale_giardino_serra as SERRA  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "sale_giardino.glb")
CAMPATA = 6.6                       # un modulo di siepe e di zoccolo, fra un pilastro e l'altro (in gioco si stira di poco)


# ------------------------------------------------------------------ la siepe: il muro del giardino
def _bozze(seme, forte=1.0):
    return lambda p: forte * (0.115 * (rumore(p, 1.55, seme) - 0.5) + 0.075 * (rumore(p, 4.1, seme + 3) - 0.5))


def _corpo_siepe(F, seme, cima=5.05):
    b = _bozze(seme); F.sca((0, (1.02 + cima) / 2, -0.34), (3.62, (cima - 1.02) / 2, 0.44), 0.30, m=FOGLIA, onda=b)
    F.cap((-3.7, 1.50, 0.0), (3.7, 1.50, 0.0), 0.31, 0.31, 0.14, FOGLIA, onda=_bozze(seme + 5, 0.55))                       # il bordo basso, potato tondo sopra lo zoccolo
    return b


def _siepe_gobba(F):
    b = _corpo_siepe(F, 3); F.ell((0, 4.45, -0.36), (2.45, 2.35, 0.46), 0.30, FOGLIA, onda=b)
    F.piu(lambda p: np.hypot(np.hypot(p[:, 0], p[:, 1] - 3.78) - 1.66, (p[:, 2] - 0.06)) - 0.15, (0, 3.78, 0), 1.9, 0.10, FOGLIA, onda=_bozze(8, 0.35))              # il cordone che le gira attorno
    F.ell((0, 3.78, 0.02), (1.36, 1.36, 0.74), 0.05, FOGLIA, onda=_bozze(9, 0.5))


def _siepe_onda(F):
    b = _corpo_siepe(F, 21, 4.70)
    def onda_(p):                                                                                                              # un'onda che monta da sinistra e si frange a destra
        x, y = p[:, 0], p[:, 1]; dorso = 4.50 + 1.95 * liscio(-3.4, 1.2, x); d = np.maximum(np.maximum(y - dorso, 4.2 - y), np.maximum(-3.6 - x, x - 1.75 - 0.9 * liscio(5.4, 4.4, y))); d = np.maximum(d, 0.98 - np.hypot(x - 2.42, (y - 5.28))); q = 0.18
        h = np.abs(p[:, 2] + 0.34) - 0.44; e = d * 0.85; return np.linalg.norm(np.maximum(np.stack([e + q, h + q], 1), 0), axis=1) + np.minimum(np.maximum(e + q, h + q), 0) - q
    F.piu(onda_, (0, 5.4, -0.34), 4.2, 0.12, FOGLIA, onda=b); F.cur([(0.7, 6.08, -0.34), (1.45, 6.24, -0.34), (2.05, 6.12, -0.33), (2.45, 5.80, -0.31), (2.55, 5.48, -0.30)], [0.40, 0.36, 0.29, 0.20, 0.10], 0.10, FOGLIA, onda=_bozze(23, 0.4))
    for i, (y0, q) in enumerate(((2.15, 0.25), (3.05, 0.27), (3.95, 0.28), (4.85, 0.24))):
        x = np.linspace(-3.7, 3.7 if i < 3 else 1.2, 9); F.cur([(a, y0 + 0.30 * np.sin(a * 0.95 + i * 0.5) + 0.10 * a * (0.55 + 0.2 * i) + (0.10 * max(a + 1.5, 0) ** 1.3 if i == 3 else 0.0), 0.02) for a in x], [q * (0.72 + 0.28 * np.sin(a * 0.95 + 1.2 + i * 0.5)) for a in x], 0.07, FOGLIA, onda=_bozze(30 + i, 0.4))


def _siepe_falce(F):
    b = _corpo_siepe(F, 41, 4.95)
    for s in (-1, 1):
        F.ell((1.72 * s, 4.55, -0.35), (1.50, 1.42, 0.45), 0.25, FOGLIA, onda=b)
    F.ell((0, 5.62, -0.32), (0.50, 0.50, 0.46), 0.04, FOGLIA, onda=_bozze(44, 0.35))                                          # una luna piccola, potata in cima
    def falce(p):
        x, y = p[:, 0] * 0.94 + (p[:, 1] - 3.55) * 0.34, (p[:, 1] - 3.55) * 0.94 - p[:, 0] * 0.34
        d2 = np.maximum(np.hypot(x, y) - 1.42, 1.18 - np.hypot(x - 0.62, y)); h = np.abs(p[:, 2] + 0.05) - 0.44; q = 0.17
        return np.linalg.norm(np.maximum(np.stack([d2 + q, h + q], 1), 0), axis=1) + np.minimum(np.maximum(d2 + q, h + q), 0) - q
    F.piu(falce, (0, 3.55, 0), 1.75, 0.04, FOGLIA, onda=_bozze(47, 0.35))


def _siepe_oculo(F):
    b = _corpo_siepe(F, 61); F.ell((0, 4.35, -0.35), (2.75, 2.30, 0.46), 0.30, FOGLIA, onda=b); o = (0, 3.62, -0.3)
    F.meno(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 3.62) - 1.36, np.abs(p[:, 2] + 0.3) - 1.4), o, 2.1, 0.10)
    def anello(p):                                                                                                             # dodici conci di pietra, uno scheggiato
        a = np.arctan2(p[:, 1] - 3.62, p[:, 0]); i = np.floor(a / (np.pi / 6)); u = np.abs(a / (np.pi / 6) - i - 0.5); r = np.hypot(p[:, 0], p[:, 1] - 3.62); d = np.maximum(np.abs(r - 1.33) - 0.155, np.abs(p[:, 2] + 0.30) - 0.56 - 0.018 * np.sin(i * 7.0))
        return np.maximum(d, (u - 0.5) * (np.pi / 6) * r + 0.012) - 0.020 + 0.03 * np.clip(rumore(p, 3.1, 66) - 0.62, 0, 1)
    F.piu(anello, o, 1.75, 0.0, PIETRA)


def siepe(quale, seme, cimasa):
    """Una campata: la massa potata, e sopra le foglie vere, fitte dove la si vede contro il cielo. `cimasa(x)`: niente."""
    fa = {"gobba": _siepe_gobba, "onda": _siepe_onda, "falce": _siepe_falce, "oculo": _siepe_oculo}[quale]; mn, mx = (-3.42, 1.02, -0.95), (3.42, 7.05, 1.0)
    q = scolpita(fa, mn, mx, 0.085, 2300, cavo=1.1, luce=(0.05, 0.14, 0.34), butta=lambda c: (c[:, 2] < -0.70) & (c[:, 1] < 4.3) | (np.abs(c[:, 0]) > 3.42))
    P = Pezzo().pelle(q); solo = [q[0], q[1], q[2], q[3][q[2][q[3][:, 0]] == FOGLIA]]
    cima, n1 = sulla_pelle(solo, 330, seme, lambda c, n: np.clip(n[:, 1], 0, 1) ** 1.5 * (c[:, 1] > 1.9) + 0.02); foglie(P, cima - n1 * 0.02, n1 * 0.8 + V(0, 0.45, 0) + np.random.default_rng(seme).normal(0, 0.65, cima.shape), 0.165, 0.46, seme + 1)
    resto, n2 = sulla_pelle(solo, 230, seme + 5, lambda c, n: (n[:, 2] > -0.3) * (0.4 + 0.6 * (c[:, 1] < 2.0))); foglie(P, resto - n2 * 0.02, n2 * 0.55 + V(0, -0.25, 0) + np.random.default_rng(seme + 5).normal(0, 0.60, resto.shape), 0.13, 0.46, seme + 6)
    return P


# ------------------------------------------------------------------ lo zoccolo
def _conci(F, seme, buco=None, m=PIETRA):
    """Due corsi di pietre squadrate a mano, col toro tondo sopra."""
    caso = np.random.default_rng(seme); F.sca((0, 0.50, -0.42), (3.6, 0.52, 0.52), 0.02, m=m)
    for corso, (y0, y1, quanti) in enumerate(((-0.40, 0.47, 6), (0.485, 0.945, 7))):
        x = -3.62; larghi = caso.uniform(0.75, 1.3, quanti); larghi *= 7.24 / larghi.sum()
        for l in larghi:
            c = V(x + l / 2, (y0 + y1) / 2, -0.10); f = 0.285 + caso.uniform(-0.035, 0.03) - 0.02 * corso; sporge = lambda p, s=caso.integers(1, 90): 0.030 * (rumore(p, 2.6, int(s)) - 0.5) + 0.016 * (rumore(p, 7.0, int(s) + 1) - 0.5)
            if buco is None or not (buco[0] < c[0] < buco[1]) or corso == 0 and buco[2]:
                F.sca(c, (l / 2 - 0.013, (y1 - y0) / 2 - 0.010, f + 0.10), 0.045, 0.0, m, gira=giro(1, caso.normal(0, 0.9)) @ giro(2, caso.normal(0, 0.5)), onda=sporge)
            x += l
    x = -3.62; tratti = caso.uniform(1.2, 2.0, 5); tratti *= 7.24 / tratti.sum()
    for l in tratti:                                                                                                              # la cimasa: un toro consumato, a tratti
        onda = lambda p, s=int(caso.integers(1, 90)): 0.028 * (rumore(p, 2.1, s) - 0.5) + 0.05 * np.minimum(rumore(p, 3.7, s + 1) - 0.30, 0)
        F.sca((x + l / 2, 1.07, -0.24), (l / 2 - 0.010, 0.105, 0.555), 0.085, 0.0, m, gira=giro(2, caso.normal(0, 0.35)), onda=onda); x += l


def zoccolo(seme):
    mn, mx = (-3.42, -0.24, -0.30), (3.42, 1.30, 0.50); fa = lambda F: _conci(F, seme); q = scolpita(fa, mn, mx, 0.050, 1500, cavo=0.5, terra=0.0, butta=lambda c: (c[:, 2] < -0.05) & (c[:, 1] < 1.0) | (np.abs(c[:, 0]) > 3.42)); P = Pezzo().pelle(q); caso = np.random.default_rng(seme)
    # qualche felce ai piedi e l'edera che scavalca la cimasa
    for x in caso.uniform(-3.0, 3.0, 5):
        k = int(caso.integers(5, 9)); g = np.linspace(-1.2, 1.2, k) + caso.normal(0, 0.15, k); foglie(P, np.stack([x + 0.04 * g, np.full(k, 0.02), np.full(k, 0.24)], 1), np.stack([np.sin(g), np.full(k, 0.75), np.full(k, 0.30)], 1), 0.30, 0.22, int(seme + x * 10 + 50), arriccia=0.45)
    return P


def zoccolo_luna(seme=77):
    """Dove il muro ha una scheggia murata: i conci le stanno attorno come possono, la siepe la stringe con le radici, e ci sono i fiori."""
    mn, mx = (-3.42, -0.24, -0.62), (3.42, 2.05, 0.60); G = giro(2, -16) @ giro(0, 12)
    def luna_(F):
        scheggia(F, (0.10, 0.62, -0.62), 0.98, [((0.25, 1.0, 0.10), 0.86), ((-1.0, 0.35, 0.0), 0.62), ((0.9, -0.15, 0.1), 0.70), ((0.35, -1.0, 0.3), 0.55), ((0.55, 0.75, 0.75), 0.80)], [((-0.15, 0.15, 1.0), 0.20), ((0.25, -0.15, 1.0), 0.13), ((-0.35, 0.50, 0.9), 0.11), ((0.05, -0.38, 1.0), 0.10), ((0.12, 0.42, 1), 0.07)], G, 0.17, seme)
    def fa(F):
        _conci(F, seme, (-0.85, 1.05, False)); F.meno(lambda p: np.linalg.norm((p - V(0.1, 0.72, 0.0)) / V(0.98, 0.98, 1.4), axis=1) - 0.92, (0.1, 0.72, 0), 1.5, 0.05); luna_(F)
    q = scolpita(fa, mn, mx, 0.042, 2600, cavo=0.5, terra=0.0, butta=lambda c: (c[:, 2] < -0.05) & (c[:, 1] < 0.95) & (np.abs(c[:, 0] - 0.1) > 1.0) | (c[:, 2] < -0.50) | (np.abs(c[:, 0]) > 3.42)); P = Pezzo().pelle(q)
    _radici(P, [[(-0.95, 1.75, 0.05), (-0.62, 1.52, 0.22), (-0.42, 1.10, 0.33), (-0.50, 0.62, 0.36), (-0.36, 0.22, 0.36), (-0.52, -0.02, 0.34)], [(0.98, 1.70, 0.08), (0.80, 1.38, 0.24), (0.66, 0.92, 0.34), (0.74, 0.50, 0.33), (0.60, 0.02, 0.32)],
                 [(0.15, 1.78, 0.10), (0.18, 1.50, 0.24), (0.04, 1.22, 0.34), (0.12, 0.98, 0.37), (-0.10, 0.74, 0.39), (-0.04, 0.60, 0.385)], [(-0.42, 1.10, 0.33), (-0.18, 0.96, 0.375), (-0.02, 0.80, 0.385)]], seme, 0.052)
    caso = np.random.default_rng(seme); k = 15; a = caso.uniform(0.15, np.pi - 0.15, k); dove = np.stack([0.1 + np.cos(a) * caso.uniform(0.82, 1.25, k), 0.70 + np.sin(a) * caso.uniform(0.75, 1.05, k), caso.uniform(0.26, 0.34, k)], 1); fiori(P, dove, np.stack([np.cos(a) * 0.4, 0.25 + 0.3 * np.sin(a), np.full(k, 1.0)], 1) + caso.normal(0, 0.2, (k, 3)), 0.125, seme)
    foglie(P, dove[caso.integers(0, k, 46)] + caso.normal(0, 0.08, (46, 3)) * V(1, 1, 0.3), caso.normal(0, 0.8, (46, 3)) + V(0, 0, 0.5), 0.15, 0.62, seme + 2)
    return P


# ------------------------------------------------------------------ il pilastro
def _tetto(F, y, a, b, alto, m=PIETRA, z=0.06):
    """Il cappello: quattro falde curve con gli angoli che si alzano, come i tetti dei padiglioni."""
    def f(p):
        x, w = np.abs(p[:, 0]), np.abs(p[:, 2] - z); h = p[:, 1] - y; t = np.maximum(x / a, w / b); ang = np.clip(np.minimum(x / a, w / b), 0, 1.2) ** 3; su = 0.17 * ang * t ** 2; giu = alto * np.clip(1 - t, 0, 1) ** 1.55
        return np.maximum(np.maximum(h - giu - su - 0.045, -(h - su * 0.95) - 0.05 + 0.03 * np.clip(1 - t, 0, 1)), np.maximum(x - a, w - b)) * 0.72
    F.piu(f, (0, y + alto / 2, z), np.hypot(a, b) + alto, 0.0, m)


def _fusto(F, seme):
    n = lambda f, s=0: (lambda p: f * (rumore(p, 2.3, seme + s) - 0.5) + f * 0.5 * (rumore(p, 6.5, seme + s + 1) - 0.5)); z = 0.06
    F.sca((0, 0.17, z), (0.56, 0.24, 0.40), 0.05, m=PIETRA, onda=n(0.03)); F.sca((0, 0.50, z), (0.50, 0.12, 0.36), 0.07, m=PIETRA, onda=n(0.02, 5))
    def corpo(p):                                                                                                                   # gli spigoli tagliati, e un poco più stretto in alto
        t = np.clip((p[:, 1] - 0.6) / 5.0, 0, 1); a, b = 0.405 - 0.045 * t, 0.300 - 0.03 * t; x, w = np.abs(p[:, 0]), np.abs(p[:, 2] - z); d = np.maximum(np.maximum(x - a, w - b), (x - a + w - b) * 0.7071 + 0.055); return np.maximum(d, np.abs(p[:, 1] - 3.05) - 2.55) - 0.012
    F.piu(corpo, (0, 3.05, z), 2.75, 0.0, PIETRA, onda=n(0.028, 9))
    for y in (1.55, 3.10, 4.55):                                                                                                   # le giunture dei tamburi
        F.meno(lambda p, y=y: np.abs(p[:, 1] - y - 0.02 * np.sin(p[:, 0] * 5 + y)) - 0.014, (0, y, z), 0.6, 0.012)
    F.sca((0, 5.68, z), (0.47, 0.10, 0.36), 0.05, m=PIETRA, onda=n(0.018, 13)); F.sca((0, 5.86, z), (0.54, 0.09, 0.42), 0.05, m=PIETRA, onda=n(0.018, 17))
    # lo specchio incavato sul davanti, e dentro le fasi della luna, dall'alto in basso: piena, gobba, mezza, falce, niente
    F.meno(lambda p: np.linalg.norm(np.maximum(np.abs(p - V(0, 3.62, 0.395)) - V(0.20, 1.55, 0.085), 0), axis=1) - 0.02, (0, 3.62, 0.395), 1.7, 0.02)
    for i, q in enumerate((1.0, 0.45, 0.0, -0.45, -1.0)):
        y = 4.82 - i * 0.60
        def luna_(p, y=y, q=q):
            x, w = p[:, 0], p[:, 1] - y; r = np.hypot(x, w); lit = x - q * np.sqrt(np.maximum(0.155 ** 2 - w * w, 0)); g = np.maximum(r - 0.155, lit) if q < 0.99 else r - 0.155; return np.maximum(g, np.abs(p[:, 2] - 0.315) - 0.045) - 0.010
        F.piu(lambda p, y=y: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 1] - y) - 0.168) - 0.012, np.abs(p[:, 2] - 0.30) - 0.035), (0, y, 0.31), 0.22, 0.0, PIETRA)
        if q > -0.99:
            F.piu(luna_, (0, y, 0.315), 0.22, 0.0, LUNA)


def _pilastro(F, seme, lume):
    _fusto(F, seme); _tetto(F, 6.02, 0.74, 0.60, 0.46)
    if lume:                                                                                                                      # quattro petali di pietra tengono la scheggia
        for i in range(4):
            a = np.pi / 4 + i * np.pi / 2; c, s = np.cos(a), np.sin(a); F.cur([(0.10 * c, 6.36, 0.06 + 0.10 * s), (0.25 * c, 6.50, 0.06 + 0.25 * s), (0.27 * c, 6.72, 0.06 + 0.27 * s), (0.17 * c, 6.90, 0.06 + 0.17 * s)], [0.085, 0.075, 0.055, 0.022], 0.03, PIETRA)
        F.sca((0, 6.40, 0.06), (0.17, 0.09, 0.17), 0.05, 0.03, PIETRA)
        scheggia(F, (0.0, 6.80, 0.06), 0.30, [((0.7, 0.8, 0.25), 0.155), ((-0.45, 0.9, -0.5), 0.20), ((0.1, -1, 0.1), 0.20), ((-0.85, 0.1, 0.55), 0.20)], [((-0.2, 0.3, 1), 0.085), ((0.35, -0.2, 1), 0.06), ((-0.9, 0.1, 0.1), 0.08), ((0.2, 0.1, -1), 0.09), ((1, 0, 0.1), 0.07)], None, 0.20, seme)
    else:                                                                                                                         # la palla di pietra con una conca: la luna spenta
        F.sca((0, 6.42, 0.06), (0.15, 0.10, 0.15), 0.05, 0.03, PIETRA); o = V(0, 6.70, 0.06)
        F.piu(lambda p: np.linalg.norm(p - o, axis=1) - 0.225 + 0.05 * (1 - liscio(0.2, 1.0, np.linalg.norm(p - o - V(0.10, 0.10, 0.18), axis=1) / 0.13)) + 0.035 * (1 - liscio(0.2, 1.0, np.linalg.norm(p - o - V(-0.16, -0.03, 0.15), axis=1) / 0.08)), o, 0.27, 0.0, LUNA)


def pilastro(lume, seme):
    mn, mx = (-0.80, -0.30, -0.58), (0.80, 7.25, 0.70); fa = lambda F: _pilastro(F, seme, lume)
    q = scolpita(fa, mn, mx, 0.036, 2700 if lume else 2300, cavo=0.45, terra=0.0, luce=(0.015, 0.05, 0.12), butta=lambda c: (c[:, 2] < -0.16) & (c[:, 1] < 5.3)); P = Pezzo().pelle(q); caso = np.random.default_rng(seme)
    # un tralcio che si arrampica su un lato
    t = np.linspace(0, 1, 12); s = -1 if lume else 1; filo = np.stack([s * (0.41 + 0.03 * np.sin(t * 9)), 1.1 + t * 3.3, 0.18 + 0.15 * np.sin(t * 5 + 1)], 1); q = tubo(filo, np.linspace(0.028, 0.010, 12), CORTECCIA, 4, 1); P.rete(q[0], q[1], CORTECCIA, q[3], 0.8)
    k = 64; i = caso.random(k) ** 0.8 * 11; a = np.stack([np.interp(i, np.arange(12), filo[:, j]) for j in range(3)], 1) + caso.normal(0, 0.05, (k, 3)); foglie(P, a, caso.normal(0, 0.6, (k, 3)) + V(s * 0.7, -0.2, 0.5), 0.145, 0.70, seme + 3)
    return P


# ------------------------------------------------------------------ la porta a luna
R_PORTA, Y_PORTA = 3.6, 2.0         # il cerchio: a terra il varco resta largo sei metri (in gioco si ingrandisce per quelli da otto)


def _porta(F):
    o = V(0, Y_PORTA, -0.22); r1, r2 = R_PORTA, R_PORTA + 0.66
    def cerchio(p):
        x, y = p[:, 0], p[:, 1] - Y_PORTA; r = np.hypot(x, y); a = np.arctan2(x, y); passo = np.pi / 14; i = np.floor(a / passo + 0.5); u = np.abs(a / passo - i); caso = np.sin(i * 12.9898) * 43758.5; caso = caso - np.floor(caso)
        z = np.abs(p[:, 2] + 0.22) - 0.55 - 0.03 * (caso - 0.5); d = np.maximum(np.maximum(r1 - r, r - r2 - 0.05 * (caso - 0.5)), z); d = np.maximum(d, (u - 0.5) * passo * r + 0.013)
        return np.where(d > 0.10, d, d - 0.030 + 0.020 * (rumore(p, 2.6, 5) - 0.5) + 0.014 * (rumore(p, 7.3, 6) - 0.5)) * 0.92
    F.piu(cerchio, o, r2 + 0.7, 0.0, PIETRA)
    # il cordone tondo sull'orlo di dentro e quello di fuori
    F.piu(lambda p: np.hypot(np.hypot(p[:, 0], p[:, 1] - Y_PORTA) - (r1 + 0.03), np.minimum(np.abs(p[:, 2] - 0.30), np.abs(p[:, 2] + 0.74))) - 0.060, o, r2 + 0.6, 0.02, PIETRA)
    # le nove lune: piena in cima, e da una parte e dall'altra cala
    for i in range(-4, 5):
        a = i * 2 * np.pi / 14; c = V(np.sin(a) * (r1 + 0.36), Y_PORTA + np.cos(a) * (r1 + 0.36), 0.335); R = 0.235 if i == 0 else 0.185; q = {0: 1.0, 1: 0.5, 2: 0.0, 3: -0.5, 4: -0.82}[abs(i)] ; s = 1 if i >= 0 else -1
        F.meno(lambda p, c=c, R=R: np.maximum(np.hypot(p[:, 0] - c[0], p[:, 1] - c[1]) - R - 0.035, np.abs(p[:, 2] - c[2]) - 0.055) - 0.008, c, R + 0.1, 0.01)
        def luna_(p, c=c, R=R, q=q, s=s):
            x, w = (p[:, 0] - c[0]) * s, p[:, 1] - c[1]; r = np.hypot(x, w); g = r - R if q > 0.99 else np.maximum(r - R, x - q * np.sqrt(np.maximum(R * R - w * w, 0))); gonfia = 0.055 * np.sqrt(np.clip(1 - (r / R) ** 2, 0, 1)); return np.maximum(g, np.abs(p[:, 2] - c[2] + 0.045) - 0.018 - gonfia) - 0.010
        F.piu(luna_, c, R + 0.08, 0.0, LUNA)


def porta():
    mn, mx = (-4.55, -0.32, -0.95), (4.55, 6.62, 0.62); q = scolpita(_porta, mn, mx, 0.052, 5200, cavo=0.6, terra=0.0); P = Pezzo().pelle(q); caso = np.random.default_rng(4)
    # l'edera che cala dalla siepe sull'orlo di fuori
    for a0, a1, k in ((-1.25, -0.55, 90), (0.75, 1.35, 70)):
        a = caso.uniform(a0, a1, k); r = R_PORTA + 0.70 + caso.uniform(-0.36, 0.16, k) * (0.4 + 0.6 * caso.random(k)); foglie(P, np.stack([np.sin(a) * r, Y_PORTA + np.cos(a) * r, caso.uniform(0.24, 0.40, k)], 1), caso.normal(0, 0.55, (k, 3)) + V(0, -0.5, 0.6), 0.17, 0.72, 90 + k)
    return P


# ------------------------------------------------------------------ i pini di fuori
def fronda(P, da, verso, lunga, larga, cade=0.35, alza=0.10, fette=2, piega=0.30, caso=0.5, tondo=0.55, buio=(0.35, 1.0)):
    """Un ramo d'abete: una striscia piegata a spiovente lungo la nervatura, che prima sale e poi si piega. I rametti e gli aghi li ritaglia lo shader (UV: di traverso, per il lungo; UV2.x: quanto è
    lunga rispetto a quanto è larga)."""
    v = V(verso[0], 0, verso[2]); v = v / np.linalg.norm(v); lato = V(-v[2], 0, v[0]); t = np.linspace(0, 1, fette + 1); asse = V(*da) + v[None] * (t * lunga)[:, None] + V(0, 1, 0)[None] * ((alza * t - cade * t * t) * lunga)[:, None]
    dy = alza - 2 * cade * t; su = np.stack([-dy * v[0], np.ones_like(t), -dy * v[2]], 1); su /= np.linalg.norm(su, axis=1, keepdims=True); w = larga * 0.5 * (1.0 - 0.25 * t); p, n, uv, pie = [], [], [], []
    for s in (-1, 0, 1):
        p.append(asse + lato[None] * (s * w)[:, None] - su * (abs(s) * w * piega)[:, None]); n.append(su * (1 - tondo) + v[None] * tondo * 0.6 + lato[None] * s * 0.45 + V(0, 0.25, 0)); uv.append(np.stack([np.full(len(t), s * 0.5 + 0.5), t], 1)); pie.append(buio[0] + (buio[1] - buio[0]) * np.minimum(t * 1.15 + 0.10 * abs(s), 1))
    k = fette + 1; f = []
    for c in range(2):
        for i in range(fette):
            a, b, d, e = c * k + i, (c + 1) * k + i, c * k + i + 1, (c + 1) * k + i + 1; f += [(a, b, e), (a, e, d)]
    P.rete(np.concatenate(p), np.concatenate(n), FOGLIA, f, np.concatenate(pie), np.tile(t, 3), caso, np.concatenate(uv), min(lunga / larga / 6.0, 1.0), 1.0)


def abete(alto, largo, palchi, per_palco, seme, storto=0.02, nudo=0.12, fette=2, rotto=None, cade=0.55):
    """Un abete vecchio: palchi di rami che spiovono, lunghi e corti a caso, con i vuoti dove il ramo si è schiantato. `rotto`: a che altezza (0…1) si è spezzato."""
    P = Pezzo(); caso = np.random.default_rng(seme); piede = caso.uniform(-1, 1, 2) * storto * alto; asse = lambda t: V(piede[0] * t * t, alto * t, piede[1] * t * t); fine = 1.0 if rotto is None else rotto; fitto = fette > 1
    t = np.linspace(0, fine, 6 if fitto else 4); q = tubo([asse(x) - V(0, 0.4 * (x == 0), 0) for x in t], alto * 0.022 * (1.10 - t) + 0.015, CORTECCIA, 5 if fitto else 3, 1, 0.6); P.rete(q[0], q[1], CORTECCIA, q[3], 0.5, 0.0, 0.4, vera=1.0)
    for i in range(palchi):
        x = nudo + (0.975 - nudo) * (i / (palchi - 1)) ** 0.88
        if x > fine - 0.03:
            break
        raggio = largo * (1 - x) ** 0.80 * caso.uniform(0.78, 1.20) + 0.24; quanti = max(3, int(round(per_palco * (0.50 + 0.50 * (1 - x))))); g0 = caso.random() * 6.28
        for j in range(quanti):
            if caso.random() < (0.07 if rotto is None else 0.25):
                continue
            g = g0 + (j + caso.uniform(-0.25, 0.25)) * 2 * np.pi / quanti; l = raggio * caso.uniform(0.70, 1.25); su = 0.10 + 0.45 * x ** 3
            fronda(P, asse(x) + V(0, caso.uniform(-0.16, 0.16), 0), (np.cos(g), 0, np.sin(g)), l, l * caso.uniform(0.72, 0.92), (cade * caso.uniform(0.75, 1.3) + 0.10) if fitto else cade * 1.25, su, fette, 0.42, caso.random())
    if rotto is not None:                                                                                                      # lo schianto: schegge in piedi, e la cima che pende da un lato
        for j in range(4):
            g = j * 1.7; a = asse(rotto); q = tubo([a - V(0, 0.3, 0), a + V(np.cos(g) * 0.10, caso.uniform(0.35, 1.0), np.sin(g) * 0.10)], [0.12, 0.012], CORTECCIA, 3, 1); P.rete(q[0], q[1], CORTECCIA, q[3], 0.8, 0.0, 0.8, vera=1.0)
        a = asse(rotto) + V(0.15, -0.1, 0); b = a + V(largo * 0.75, -alto * 0.16, 0.4); q = tubo([a, (a + b) / 2 + V(0, 0.35, 0), b], [0.15, 0.11, 0.03], CORTECCIA, 4, 1); P.rete(q[0], q[1], CORTECCIA, q[3], 0.6, 0.0, 0.4, vera=1.0)
        for j in range(9):
            u = 0.25 + 0.08 * j; g = caso.random() * 6.28; fronda(P, a + (b - a) * u + V(0, 0.2, 0), (np.cos(g) + 0.6, 0, np.sin(g)), largo * 0.36, largo * 0.28, 0.8, 0.0, fette, 0.3, caso.random())
    return P


def pino_nuvola(tronco, nuvole, seme, r=0.22):
    """Un pino storto, con le chiome a nuvole piatte: `tronco` i punti, `nuvole` [(dove, raggio, spessore)]. Ogni nuvola è una rosa di rami che s'incurvano in giù all'orlo."""
    P = Pezzo(); caso = np.random.default_rng(seme); q = tubo(tronco, np.linspace(r, r * 0.35, len(tronco)), CORTECCIA, 6, 2, 0.7); P.rete(q[0], q[1], CORTECCIA, q[3], 0.6, 0.0, 0.4, vera=1.0); T = np.array(tronco, float)
    for c, R, sp in nuvole:
        c = V(*c); i = int(np.argmin(np.linalg.norm(T - c, axis=1) + np.maximum(T[:, 1] - c[1], 0) * 2)); a = T[i]; m = (a + c) / 2 + V(0, 0.15 * R, 0); q = tubo([a, m, c - V(0, 0.05, 0)], [r * 0.45, r * 0.30, r * 0.14], CORTECCIA, 4, 1); P.rete(q[0], q[1], CORTECCIA, q[3], 0.5, 0.0, 0.4, vera=1.0)
        for giri, (quanti, da, l, su, cade) in enumerate(((9, 0.12, 1.0, 0.16, 0.42), (7, 0.05, 0.74, 0.42, 0.55), (5, 0.0, 0.46, 0.75, 0.75))):
            g0 = caso.random() * 6.28
            for j in range(quanti):
                g = g0 + (j + caso.uniform(-0.2, 0.2)) * 2 * np.pi / quanti; e = V(np.cos(g), 0, np.sin(g)); L = R * l * caso.uniform(0.82, 1.18); fronda(P, c + e * R * da + V(0, sp * 0.5 * giri, 0), e, L, L * 0.72, cade, su, 2, 0.30, caso.random(), 0.45, (0.30 + 0.2 * giri, 1.0))
    return P


def tondo(alto, raggio, mucchi, per_mucchio, seme, fette=1):
    """Un albero largo, dalla chioma tonda a mucchi: fra tanti pini rompe la fila."""
    P = Pezzo(); caso = np.random.default_rng(seme); c = V(caso.normal(0, 0.3), alto - raggio * 0.80, caso.normal(0, 0.3)); lati = 5 if fette > 1 else 3
    def legno(q, r):
        q = tubo(q, r, CORTECCIA, lati, 1, 0.6); P.rete(q[0], q[1], CORTECCIA, q[3], 0.5, 0.0, 0.4, vera=1.0)
    legno([(0, -0.4, 0), (c[0] * 0.3 + 0.2, c[1] * 0.45, c[2] * 0.3), c - V(0, raggio * 0.35, 0)], [alto * 0.040, alto * 0.030, alto * 0.018])
    for i in range(mucchi):
        y = 1 - 1.62 * (i + 0.5) / mucchi; g = i * 2.39996 + seme; e = V(np.sqrt(max(1 - y * y, 0)) * np.cos(g), y * 0.78, np.sqrt(max(1 - y * y, 0)) * np.sin(g)); m = c + e * raggio * caso.uniform(0.52, 0.80); k = raggio * caso.uniform(0.44, 0.62)
        if i % 3 == 0:
            legno([c - V(0, raggio * 0.35, 0), m], [alto * 0.014, alto * 0.005])
        g0 = caso.random() * 6.28
        for j in range(per_mucchio):
            a = g0 + (j + caso.uniform(-0.2, 0.2)) * 2 * np.pi / per_mucchio; v = V(np.cos(a), 0, np.sin(a)) + e * V(0.6, 0, 0.6); fronda(P, m + V(0, k * 0.34, 0), v, k * caso.uniform(0.9, 1.25), k * 1.05, 0.95, 0.10, fette, 0.35, caso.random(), 0.45, (0.42 + 0.25 * max(y, 0), 1.0))
    return P


# ------------------------------------------------------------------ le schegge grandi, nel bosco
def caduta(quale):
    """Un pezzo di luna grande come una casa, piantato nel bosco: nessuno è mai andato a raccoglierlo. Uno è rimasto una falce, l'altro mezza luna."""
    if quale == "a":
        fa = lambda F: scheggia(F, (0, 3.6, 0), 6.2, [((0.15, 0.25, -1.0), 2.9)], [((-0.80, 0.10, 0.62), 1.35), ((-0.45, 0.62, 0.62), 1.0), ((-0.62, -0.30, 0.75), 1.1), ((-0.95, 0.42, 0.25), 0.9), ((-0.30, 0.90, 0.30), 0.75), ((-0.52, 0.28, 0.85), 0.62), ((-0.20, -0.40, 0.92), 0.95), ((-0.75, 0.62, 0.40), 0.5), ((-0.95, 0.0, 0.1), 0.8)], giro(2, -10), 0.13, 5, morso=((3.05, 1.35, 1.1), 4.75))
        return scolpita(fa, (-6.6, -0.7, -3.4), (4.6, 10.2, 6.6), 0.17, 3400, cavo=2.0, luce=(0.1, 0.3, 0.8), terra=0.0)
    fa = lambda F: scheggia(F, (0, 0.9, 0), 4.6, [((0.42, 1.0, 0.18), 1.75), ((0.2, 0.0, -1.0), 2.4)], [((-0.35, 0.15, 1.0), 1.15), ((0.30, 0.10, 1.0), 0.85), ((-0.80, 0.30, 0.55), 0.9), ((0.75, 0.02, 0.7), 0.95), ((0.02, 0.32, 1.0), 0.45), ((-0.10, -0.15, 1), 0.55), ((-0.62, -0.05, 0.8), 0.5), ((1.0, 0.1, 0.05), 0.8)], None, 0.15, 11)
    return scolpita(fa, (-4.9, -0.6, -2.9), (4.9, 4.9, 5.0), 0.13, 2400, cavo=1.4, luce=(0.06, 0.2, 0.5), terra=0.0)


# ------------------------------------------------------------------ la Fonte: tre mani di pietra che tengono il pezzo più grande
def _mano(F):
    """Una mano aperta a coppa, il palmo verso il mezzo della fontana. Misure sue: z in fuori, y in alto, il pollice verso +x."""
    n = lambda f, s: (lambda p: f * (rumore(p, 4.3, s) - 0.5) + f * 0.5 * (rumore(p, 9.0, s + 1) - 0.5)); G = giro(0, 40)
    F.cur([(0, 0.10, 0.36), (0, 0.55, 0.42), (0.01, 0.95, 0.60), (0.01, 1.18, 0.78)], [0.33, 0.27, 0.235, 0.25], 0.0, PIETRA, onda=n(0.02, 3), sch=(0.86, 1, 1.0))
    F.sca((0.0, 1.40, 0.98), (0.44, 0.36, 0.115), 0.10, 0.16, PIETRA, gira=G, onda=n(0.025, 5)); F.ell((0.27, 1.27, 0.80), (0.17, 0.27, 0.15), 0.09, PIETRA, gira=G); F.ell((-0.29, 1.30, 0.84), (0.13, 0.27, 0.13), 0.09, PIETRA, gira=G)
    for x, l, a in ((-0.355, 0.80, -0.16), (-0.125, 0.98, -0.05), (0.115, 1.05, 0.05), (0.345, 0.94, 0.17)):                         # quattro dita, che si chiudono piano
        q = [(x, 1.62, 1.17), (x + a * 0.30, 1.62 + 0.34 * l, 1.17 + 0.30 * l), (x + a * 0.55, 1.62 + 0.72 * l, 1.17 + 0.42 * l), (x + a * 0.62, 1.62 + 1.05 * l, 1.17 + 0.33 * l)]; r = [0.120, 0.112, 0.096, 0.066]
        F.cur(q, r, 0.055, PIETRA, onda=n(0.010, 9))
        for i in (1, 2):                                                                                                           # le nocche, e la piega dietro
            F.ell(q[i], (r[i] * 1.10, r[i] * 0.72, r[i] * 1.12), 0.05, PIETRA)
    F.cur([(0.34, 1.16, 0.74), (0.57, 1.42, 0.86), (0.70, 1.76, 0.94), (0.68, 2.08, 0.90)], [0.150, 0.130, 0.112, 0.072], 0.10, PIETRA, onda=n(0.012, 15))
    # il polsino: la manica di pietra, a pieghe, che esce dall'acqua
    def manica(p):
        a = np.arctan2(p[:, 0], p[:, 2] - 0.42); y = p[:, 1]; R = 0.40 + 0.16 * np.clip(0.62 - y, 0, 1) + 0.035 * np.sin(a * 7 + y * 3.0) * liscio(0.80, 0.30, y); return np.maximum(np.hypot(p[:, 0] * 0.9, p[:, 2] - 0.40 - 0.05 * y) - R - 0.045, y - 0.74 - 0.05 * np.sin(a * 3)) * 0.8
    F.piu(manica, (0, 0.35, 0.42), 0.95, 0.02, PIETRA)


def _vasca(P):
    """La vasca, a mano: un gradino di pietre, il muretto a petali, il bordo tondo."""
    for i in range(22):
        blocco(P, (2.84 * np.pi / 22 - 0.012, 0.115, 0.33), PIETRA, (0, 0.02, 0), None, 0.035, i, 0.010, (3, 1, 1), attorno(2.84, i * 2 * np.pi / 22 + 0.1), lambda p: 0.55 + 0.45 * liscio(2.60, 2.95, np.hypot(p[:, 0], p[:, 2])), (i * 0.37) % 1)
    foglia = lambda A: np.abs(np.cos(A * 10)); petali_ = lambda q, A, J: q * (1 + (np.array([0.020, 0.034, 0.034, 0.018, 0.0])[J] * (foglia(A) ** 0.55 - 0.45)))[:, None] ** V(1, 0, 1)
    _giro(P, [(2.62, 0.08), (2.70, 0.20), (2.70, 0.34), (2.62, 0.47), (2.56, 0.53)], 120, PIETRA, lambda A, J: np.array([0.45, 0.75, 0.9, 0.8, 0.5])[J] * (0.45 + 0.55 * liscio(0.05, 0.45, foglia(A))), 0.5, 0.3, petali_)
    t = np.linspace(-0.62, 1.42, 10) * np.pi; onda = lambda q, A, J: q + V(0, 1, 0) * (0.012 * np.sin(A * 7 + 1) + 0.010 * np.sin(A * 17))[:, None] * (np.sin(t[J]) > 0)[:, None]
    _giro(P, np.stack([2.53 + 0.235 * np.cos(t), 0.64 + 0.135 * np.sin(t)], 1), 64, PIETRA, np.interp(np.sin(t), [-1, 0.2, 1], [0.35, 0.8, 1.0]), 0.5, 0.7, onda)
    _giro(P, [(2.36, 0.05), (2.36, 0.58)], 48, PIETRA, [0.25, 0.5], 0.5, 0.3, None, True); _giro(P, [(0.02, 0.05), (2.36, 0.05)], 24, PIETRA, [0.3, 0.2], 0.5, 0.3, None, True)


def fontana():
    def fa(F):
        for i in range(3):
            F.metti(_mano, (giro(1, 120 * i), (0, 0.0, 0), 1.0), (0, 1.35, 0.85), 1.75, 0.03)
        scheggia(F, (0.0, 1.62, 0.0), 1.30, [((0.8, 0.75, 0.35), 0.62), ((-0.75, 0.55, 0.55), 0.78), ((0.2, -1, 0.0), 0.55), ((0.55, -0.1, 1.0), 0.66), ((-0.95, -0.3, -0.1), 0.85)], [((-0.25, 0.45, -1.0), 0.30), ((0.28, 0.25, -1.0), 0.21), ((0.02, 0.80, -0.62), 0.24), ((-0.10, 0.12, -1.0), 0.13), ((0.52, 0.55, -0.7), 0.15), ((-0.60, 0.60, -0.5), 0.17), ((0.12, 0.55, -1), 0.10)], None, 0.15, 31)
    q = scolpita(fa, (-1.9, 0.10, -1.9), (1.9, 3.3, 1.9), 0.052, 11500, cavo=0.9, luce=(0.03, 0.08, 0.2), terra=0.47); P = Pezzo().pelle(q); _vasca(P); return P


def fontana_acqua():
    """L'acqua: ferma nella vasca (G = 0) e nella coppa delle mani, che cade fra una mano e l'altra (G = 1, UV di lato e in giù)."""
    P = Pezzo()
    for R, y, giri, dentro in ((2.40, 0.47, 5, 0.0), (1.30, 1.93, 3, 0.0)):
        k = 48; a = np.arange(k) / k * 2 * np.pi; r = np.linspace(0, 1, giri + 1)[1:] * R; p = [(0, y, 0)] + [(np.cos(t) * q, y - 0.02 * (q > R * 0.98), np.sin(t) * q) for q in r for t in a]; f = [(0, 1 + (i + 1) % k, 1 + i) for i in range(k)]
        for g in range(giri - 1):
            for i in range(k):
                q, w = 1 + g * k + i, 1 + g * k + (i + 1) % k; f += [(q, w, w + k), (q, w + k, q + k)]
        p = np.array(p, float); P.rete(p, np.tile(V(0, 1, 0), (len(p), 1)), VETRO, f, 1.0, 0.0, np.clip(np.hypot(p[:, 0], p[:, 2]) / 2.4, 0, 1), np.stack([p[:, 0] / 6 + 0.5, p[:, 2] / 6 + 0.5], 1), 0.5, 0.0)
    for i in range(3):
        a = np.pi / 2 + np.pi + i * 2 * np.pi / 3; e = V(np.cos(a), 0, np.sin(a)); l = V(-np.sin(a), 0, np.cos(a)); t = np.linspace(0, 1, 9); r = 1.05 + 0.10 * np.minimum(t * 6, 1) + 0.80 * np.clip(t - 0.10, 0, 1) ** 0.62; y = 1.945 - 0.015 * np.minimum(t * 6, 1) - 1.47 * np.clip(t - 0.12, 0, 1) ** 1.35 / 0.88 ** 1.35; w = 0.44 - 0.10 * t + 0.10 * t ** 3; m = 7
        u = np.linspace(-1, 1, m); p = np.stack([e * r[j] + V(0, y[j], 0) + l * u[k] * w[j] + e * 0.10 * (1 - u[k] ** 2) * t[j] for j in range(9) for k in range(m)]); n = np.stack([e * (0.3 + 0.7 * min(t[j] * 3, 1)) + V(0, 1 - 0.8 * min(t[j] * 3, 1), 0) + l * u[k] * 0.5 for j in range(9) for k in range(m)]); f = []
        for j in range(8):
            for k in range(m - 1):
                q = j * m + k; f += [(q, q + 1, q + m + 1), (q, q + m + 1, q + m)]
        P.rete(p, n, VETRO, f, 1.0, 1.0, 0.5, np.stack([np.tile((u + 1) / 2, 9), np.repeat(t, m)], 1), 0.5, 0.0)
    return P


# ------------------------------------------------------------------ la lanterna di pietra, con una scheggia dentro
def _lanterna(F):
    n = lambda f, s: (lambda p: f * (rumore(p, 3.6, s) - 0.5) + f * 0.5 * (rumore(p, 9.0, s + 1) - 0.5))
    def esa(p, r, y0, y1, tondo=0.02):                                                                                             # un prisma a sei lati
        x, z, y = np.abs(p[:, 0]), np.abs(p[:, 2]), p[:, 1]; d = np.maximum(x * 0.8660 + z * 0.5, z) - r; w = np.stack([d + tondo, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2 + tondo], 1); return np.linalg.norm(np.maximum(w, 0), axis=1) + np.minimum(w.max(1), 0) - tondo
    F.piu(lambda p: esa(p, 0.52, -0.1, 0.18, 0.05), (0, 0.04, 0), 0.7, 0.0, PIETRA, onda=n(0.03, 1)); F.piu(lambda p: esa(p, 0.40, 0.16, 0.30, 0.05), (0, 0.23, 0), 0.55, 0.0, PIETRA, onda=n(0.02, 3))
    F.piu(lambda p: esa(p, 0.185 + 0.05 * np.abs(p[:, 1] - 0.72) ** 1.5, 0.28, 1.12, 0.03), (0, 0.7, 0), 0.6, 0.02, PIETRA, onda=n(0.018, 5)); F.piu(lambda p: np.hypot(np.hypot(p[:, 0], p[:, 2]) - 0.20, p[:, 1] - 0.70) - 0.045, (0, 0.7, 0), 0.3, 0.02, PIETRA)
    F.piu(lambda p: esa(p, 0.46, 1.10, 1.24, 0.05), (0, 1.17, 0), 0.6, 0.0, PIETRA, onda=n(0.02, 7))
    F.piu(lambda p: np.maximum(esa(p, 0.375, 1.22, 1.78, 0.02), -esa(p, 0.285, 1.27, 1.74, 0.02)), (0, 1.5, 0), 0.6, 0.0, PIETRA, onda=n(0.012, 9))
    for i in range(3):                                                                                                             # le finestre: tonde, una per lato
        a = np.radians(60 * i + 0.0); e = V(np.sin(a), 0, np.cos(a)); l = V(np.cos(a), 0, -np.sin(a)); F.meno(lambda p, l=l: np.hypot(p @ l, p[:, 1] - 1.50) - 0.165, (0, 1.5, 0), 0.62, 0.015)
    def tetto(p):
        x, z, y = np.abs(p[:, 0]), np.abs(p[:, 2]), p[:, 1]; d = np.maximum(x * 0.8660 + z * 0.5, z); r = np.hypot(p[:, 0], p[:, 2]); t = np.clip(d / 0.66, 0, 1.3); ang = np.clip((r - d) / 0.10, 0, 1); su = 0.10 * ang * t ** 3; h = y - 1.80; return np.maximum(np.maximum(d - 0.66, h - 0.30 * np.clip(1 - t, 0, 1) ** 1.4 - su - 0.05), -(h - su) - 0.02) * 0.75
    F.piu(tetto, (0, 1.95, 0), 0.95, 0.0, PIETRA, onda=n(0.015, 11)); F.ell((0, 2.18, 0), (0.11, 0.075, 0.11), 0.02, PIETRA); F.ell((0, 2.31, 0), (0.075, 0.105, 0.075), 0.015, PIETRA)
    scheggia(F, (0, 1.40, 0), 0.20, [((0.6, 0.8, 0.3), 0.12), ((-0.6, 0.7, -0.4), 0.13), ((0, -1, 0), 0.16)], [((0, 0.2, 1), 0.07), ((-1, 0.1, 0), 0.06), ((1, -0.2, 0.2), 0.06), ((0.1, 0, -1), 0.07)], None, 0.22, 8)


# ------------------------------------------------------------------ la Terrazza dell'Eclissi
def _colonna(F, alta, intera, seme):
    """Colonna di pietra di luna, scanalata; base a petali. Chi è intera regge una falce coricata con la sua scheggia; le altre sono spezzate."""
    n = lambda f, s: (lambda p: f * (rumore(p, 1.9, seme + s) - 0.5) + f * 0.6 * (rumore(p, 5.5, seme + s + 1) - 0.5))
    F.sca((0, 0.10, 0), (1.08, 0.22, 1.08), 0.05, m=PIETRA, onda=n(0.03, 1))
    def base_(p):                                                                                                                  # sedici petali rovesciati
        r = np.hypot(p[:, 0], p[:, 2]); a = np.arctan2(p[:, 2], p[:, 0]); y = p[:, 1]; u = np.abs((a * 8 / np.pi) % 1 - 0.5) * 2; R = 1.02 - 0.30 * liscio(0.30, 0.80, y) - 0.10 * u ** 2 * liscio(0.85, 0.35, y); return np.maximum(r - R, np.abs(y - 0.54) - 0.27) * 0.7
    F.piu(base_, (0, 0.55, 0), 1.2, 0.03, PIETRA); F.ane((0, 0.86, 0), 1, 0.70, 0.085, 0.02, PIETRA)
    def fusto(p):
        r = np.hypot(p[:, 0], p[:, 2]); a = np.arctan2(p[:, 2], p[:, 0]); y = p[:, 1]; t = np.clip(y / 7.5, 0, 1); R = 0.735 - 0.115 * t ** 1.4 + 0.02 * np.sin(np.pi * t); sc = 0.045 * np.abs(np.cos(a * 8)) ** 0.7; d = r - R + 0.045 - sc
        cima = alta if intera else alta + 0.55 * (rumore(p * V(1, 0, 1), 1.7, seme + 20) - 0.5) + 0.35 * p[:, 0] * np.cos(seme) + 0.25 * p[:, 2] * np.sin(seme) + 0.16 * np.abs(rumore(p, 4.0, seme + 21) - 0.5); d = np.maximum(d, y - cima)
        for q in (2.35, 3.9, 5.45):
            d = np.maximum(d, 0.012 - np.abs(y - q - 0.03 * np.sin(a + q)))
        return np.maximum(d, 0.7 - y) * 0.9
    F.piu(fusto, (0, alta / 2, 0), alta / 2 + 1.0, 0.02, PIETRA, onda=n(0.035, 5))
    for i in range(3):                                                                                                             # le schegge saltate via
        a = seme * 1.7 + i * 2.2; y = 1.4 + (i * 1.9 + seme) % max(alta - 2.0, 0.8); F.meno(lambda p, a=a, y=y: np.linalg.norm((p - V(np.cos(a) * 0.86, y, np.sin(a) * 0.86)) / V(1, 1.5, 1), axis=1) - 0.24 - 0.08 * rumore(p, 5.0, seme + i), (np.cos(a) * 0.86, y, np.sin(a) * 0.86), 0.55, 0.02)
    if intera:
        F.ane((0, alta - 0.12, 0), 1, 0.66, 0.075, 0.02, PIETRA); F.sca((0, alta + 0.12, 0), (0.86, 0.13, 0.86), 0.05, 0.02, PIETRA, onda=n(0.02, 9)); o = V(0, alta + 1.12, 0)
        F.piu(lambda p: np.maximum(np.maximum(np.linalg.norm((p - o) * V(1, 1, 1.9), axis=1) - 0.95, 0.80 - np.linalg.norm((p - o - V(0, 0.34, 0)) * V(1, 1, 0.8), axis=1)), -9) * 0.6, o, 1.05, 0.03, LUNA)
        scheggia(F, (0, alta + 1.16, 0), 0.36, [((0.7, 0.8, 0.25), 0.18), ((-0.45, 0.9, -0.5), 0.22), ((0.1, -1, 0.1), 0.26)], [((-0.2, 0.3, 1), 0.11), ((0.35, -0.2, 1), 0.08), ((-0.9, 0.1, 0.1), 0.10), ((0.2, 0.1, -1), 0.12)], None, 0.20, seme)


def colonna(alta, intera, seme, rocchio=False):
    def fa(F):
        _colonna(F, alta, intera, seme)
        if rocchio:                                                                                                                # il pezzo caduto, che si appoggia al piede
            G = giro(1, 25) @ giro(2, 90); o = V(1.75, 0.60, 0.25)
            def f(p):
                w = (p - o) @ G; r = np.hypot(w[:, 0], w[:, 2]); a = np.arctan2(w[:, 2], w[:, 0]); d = r - 0.62 - 0.045 * np.abs(np.cos(a * 8)) ** 0.7; return np.maximum(d, np.abs(w[:, 1] + 0.1 * (rumore(p, 2.0, seme + 50) - 0.5)) - 0.55) * 0.9
            F.piu(f, o, 1.05, 0.0, PIETRA, onda=lambda p: 0.03 * (rumore(p, 2.2, seme + 51) - 0.5))
    alto = alta + (1.95 if intera else 0.9); q = scolpita(fa, (-1.25, -0.26, -1.25), (2.6 if rocchio else 1.25, alto, 1.25), 0.058, 4200, cavo=0.6, terra=0.0); return Pezzo().pelle(q)


def _pezzi_porta():
    """Come si è rotta: ventidue pezzi (i centri, lo scarto e la pendenza di ognuno). L'ultimo non si è ritrovato."""
    caso = np.random.default_rng(9); c = [V(1.9, 2.1)]
    while len(c) < 21:
        q = caso.uniform(-5.0, 5.0, 2)
        if np.hypot(*q) < 4.9 and min(np.hypot(*(q - w)) for w in c) > 1.55:
            c.append(q)
        elif caso.random() < 0.002:
            break
    c = np.array(c); return c, caso.uniform(-0.09, 0.09, len(c)), caso.uniform(-0.035, 0.035, (len(c), 2))


def _porta_luna_grande(F):
    """La Porta della Luna: i pezzi ritrovati, rimessi al loro posto e saldati con l'oro. Ne manca uno. Il centro è a sette metri, il raggio cinque; il davanti (verso +z) guarda la sala."""
    o = V(0, 7.0, 0); C, scarto, china = _pezzi_porta(); conche = [((-1.9, 1.3), 1.05), ((0.2, -1.6), 1.25), ((-2.7, -1.7), 0.75), ((2.6, -0.6), 0.85), ((-0.3, 3.3), 0.80), ((-3.6, 0.2), 0.50), ((1.4, -3.5), 0.65), ((-1.2, -3.6), 0.50), ((3.5, 1.4), 0.45), ((0.5, 0.7), 0.55), ((-2.6, 3.0), 0.45), ((3.0, -2.6), 0.40)]
    def disco(p, quale):
        x = p[:, :2] - o[:2]; storto = x + 0.22 * np.stack([rumore(p * V(1, 1, 0), 0.9, 70) - 0.5, rumore(p * V(1, 1, 0) + 9, 0.9, 71) - 0.5], 1) * 2; D = np.linalg.norm(storto[:, None] - C[None], axis=2); i = np.argsort(D, axis=1)[:, :2]; a, b = D[np.arange(len(p)), i[:, 0]], D[np.arange(len(p)), i[:, 1]]; j = i[:, 0]
        seam = (b * b - a * a) / (2 * np.maximum(np.linalg.norm(C[i[:, 1]] - C[j], axis=1), 0.1)); r = np.linalg.norm(x, axis=1); manca = j == 0
        if quale == "oro":                                                                                                         # il cordone d'oro sulle rotture (anche attorno al vuoto)
            z = 0.30 + 0.09 * np.clip(1 - (r / 5.0) ** 2, 0, 1) * 2; d = np.hypot(seam, np.abs(p[:, 2]) - z + 0.03) - 0.055 - 0.022 * (rumore(p, 2.6, 75) - 0.5); return np.maximum(d, r - 5.0)
        gonfia = 0.30 + 0.18 * np.clip(1 - (r / 5.0) ** 2, 0, 1); z = np.abs(p[:, 2] - scarto[j] - (x - C[j]) @ np.ones(2) * 0 - np.einsum("ij,ij->i", x - C[j], china[j])); fondo = np.zeros(len(p))
        for (cx, cy), R in conche:
            e = np.hypot(x[:, 0] - cx, x[:, 1] - cy) / R; fondo += R * (0.17 * (1 - liscio(0.25, 1.0, e)) - 0.06 * np.exp(-((e - 1.06) / 0.17) ** 2))
        d = np.maximum(np.maximum(z - gonfia + fondo * (p[:, 2] > 0) + 0.02 * (rumore(p, 2.4, 77) - 0.5), r - 5.0), 0.035 - seam); return np.where(manca, np.maximum(d, 0.25), d)
    F.piu(lambda p: disco(p, "luna"), o, 5.15, 0.0, LUNA); F.piu(lambda p: disco(p, "oro"), o, 5.15, 0.0, ORO)


def _anello_grande(P):
    """L'anello che la tiene: ventotto conci come i giorni della luna, e su ognuno la sua faccia: piena in cima, niente in fondo."""
    o = (0, 7.0, 0)
    for i in range(28):
        g = i * 2 * np.pi / 28; mappa = attorno(5.5, g, "muro", o); caso = np.sin(i * 12.9898) * 43758.5; caso -= np.floor(caso)
        blocco(P, (5.5 * np.pi / 28 - 0.014, 0.45 + 0.05 * (caso - 0.4), 0.60 + 0.06 * (caso - 0.5)), PIETRA, (0, 0.02 * (caso - 0.5), 0), None, 0.055, i + 50, 0.022, (3, 1, 1), mappa, 0.95, caso)
        z = 0.60 + 0.06 * (caso - 0.5); R = 0.285; k = 18; a = np.arange(k) * 2 * np.pi / k; giro_ = lambda x, y, h: mappa(np.stack([x, y, np.full(len(x), h)], 1))
        p = np.concatenate([giro_(np.zeros(1), np.zeros(1), z - 0.01), giro_(np.cos(a) * R * 1.16, np.sin(a) * R * 1.16, z + 0.012)]); P.rete(p, np.tile(V(0, 0, 1), (k + 1, 1)), PIETRA, [(0, 1 + j, 1 + (j + 1) % k) for j in range(k)], 0.10, 0.0, 0.5)                    # l'incavo scuro
        tubi = giro_(np.cos(np.append(a, a[0])) * R * 1.18, np.sin(np.append(a, a[0])) * R * 1.18, z + 0.012); P.filo(tubi, np.full(k + 1, 0.034), PIETRA, 5, 1, 0.9)
        fase = np.cos(g); y = np.linspace(-1, 1, 11) * R * 0.98; m_ = np.sqrt(np.maximum(R * R - y * y, 0)); s_ = 1.0 if i <= 14 else -1.0
        if i != 14:                                                                                                                # la parte accesa: dal terminatore al bordo
            x0, x1 = -m_ * fase * s_, m_ * s_; mezzo_ = (x0 + x1) / 2; p = np.concatenate([giro_(x0, y, z + 0.022), giro_(mezzo_, y, z + 0.022 + 0.05 * np.abs(x1 - x0) / (2 * R)), giro_(x1, y, z + 0.022)]); f = []
            for j in range(10):
                for c in range(2):
                    q, w = c * 11 + j, (c + 1) * 11 + j; t = [(q, w, w + 1), (q, w + 1, q + 1)]; f += t if s_ > 0 else [u[::-1] for u in t]
            verso = np.concatenate([np.tile(V(-0.3 * s_, 0, 1), (11, 1)), np.tile(V(0, 0, 1), (11, 1)), np.tile(V(0.3 * s_, 0, 1), (11, 1))]); P.rete(p, verso, LUNA, f, 1.0, 0.0, 0.92)
    for r, h in ((5.045, 0.50), (5.97, 0.47)):                                                                                     # due cordoni, dentro e fuori
        a = np.linspace(0, 2 * np.pi, 73); P.filo(np.stack([np.sin(a) * r, 7 + np.cos(a) * r, np.full(73, h)], 1), np.full(73, 0.075), PIETRA, 6, 1, 0.85)


def _voluta():
    """La voluta che sale di fianco alla Porta: un'onda che si arriccia."""
    fa = lambda F: F.cur([(5.45, 0.10, 0.0), (6.05, 1.0, 0.0), (5.80, 2.0, 0.0), (5.78, 3.0, 0.0), (6.20, 3.75, 0.0), (6.72, 3.62, 0.0), (6.70, 3.18, 0.0), (6.42, 3.22, 0.0)], [0.50, 0.46, 0.40, 0.33, 0.25, 0.18, 0.12, 0.08], 0.0, PIETRA, n=5, sch=(1, 1, 1.35), onda=lambda p: 0.03 * (rumore(p, 2.4, 85) - 0.5) + 0.035 * np.abs(np.sin(p[:, 2] * 9)))
    return Pezzo().pelle(scolpita(fa, (4.8, -0.28, -0.85), (7.1, 4.2, 0.85), 0.062, 1500, cavo=0.5, terra=0.0))


def porta_grande():
    q = scolpita(_porta_luna_grande, (-5.2, 1.8, -0.75), (5.2, 12.2, 0.75), 0.080, 10500, cavo=0.9, luce=(0.04, 0.12, 0.3), butta=lambda c: (c[:, 2] < -0.30) & (np.hypot(c[:, 0], c[:, 1] - 7) < 4.6)); P = Pezzo().pelle(q); _anello_grande(P)
    for s in (-1, 1):                                                                                                              # le spalle: due corsi di pietre che lo reggono
        for i, (x, y, m_) in enumerate((((3.35, 0.42, (0.58, 0.44, 0.98))), (4.55, 0.42, (0.60, 0.44, 1.0)), (3.95, 1.30, (0.62, 0.42, 0.92)), (5.05, 1.30, (0.46, 0.42, 0.90)), (4.75, 2.10, (0.66, 0.36, 0.82)))):
            blocco(P, m_, PIETRA, (x * s, y, 0), giro(1, (i * 37 % 5 - 2) * 0.7), 0.06, i + 70 + 9 * s, 0.022, piega=lambda p: 0.55 + 0.45 * liscio(0.0, 0.5, p[:, 1]), caso=(i * 0.31) % 1)
    v = _voluta(); P.metti(v); w = _voluta().specchio(); P.metti(w); return P


def gradini():
    """I gradini davanti alla Porta: tre, bassi, consumati nel mezzo dove si sale."""
    P = Pezzo()
    for i, (largo, fondo, y, quanti) in enumerate(((9.0, 4.4, 0.15, 10), (7.4, 3.2, 0.30, 9), (5.9, 2.1, 0.45, 7))):
        w = np.random.default_rng(i + 3).uniform(0.8, 1.25, quanti); w *= 2 * largo / w.sum(); x = -largo
        def mappa(p, fondo=fondo, largo=largo):                                                                                    # l'orlo gira appena, e in mezzo è consumato
            u = p[:, 0]; t = p[:, 2] / fondo; return np.stack([u, p[:, 1] - 0.075 * np.exp(-(u / 1.6) ** 2) * liscio(0.45, 1.0, t), p[:, 2] - 0.72 * (u / largo) ** 2 * t], 1)
        for j, l in enumerate(w):
            blocco(P, (l / 2 - 0.011, 0.5 * (y + 0.10), fondo / 2 + 0.1), PIETRA, (x + l / 2, y - 0.5 * (y + 0.10), fondo / 2 - 0.1), None, 0.035, i * 20 + j, 0.010, (3, 1, 4), mappa, lambda p, fondo=fondo: 0.70 + 0.30 * liscio(0.0, 0.10, p[:, 1]), (j * 0.41 + i * 0.2) % 1); x += l
    return P


def scala_bambu():
    """La scala di chi ripara la luna: due canne e undici pioli legati con la corda. Alta otto metri e mezzo, in piedi lungo y."""
    P = Pezzo()
    for s in (-1, 1):
        t = np.linspace(0, 8.6, 18); q = tubo([(s * (0.34 - 0.012 * y), y, 0.02 * np.sin(y * 0.9)) for y in t], [0.058 if i % 2 else 0.050 for i in range(18)], LEGNO, 6, 1); P.rete(q[0], q[1], LEGNO, q[3], 0.9, 0.0, 0.5)
    for i in range(11):
        y = 0.55 + i * 0.74; w = 0.34 - 0.012 * y; q = tubo([(-w - 0.10, y, 0.05), (w + 0.10, y + 0.02 * (-1) ** i, 0.05)], [0.036, 0.036], LEGNO, 5, 1); P.rete(q[0], q[1], LEGNO, q[3], 0.9, 0.0, 0.6)
    return P


def _frammento(seme, r):
    """Un pezzo di luna piccolo, di quelli che si trovano sotto le radici."""
    caso = np.random.default_rng(seme); v = caso.normal(0, 1, (4, 3)); tagli = [(tuple(v[0] + V(0, 0.8, 0)), 0.35 * r), (tuple(v[1] - V(0, 0.4, 0.3)), 0.45 * r), (tuple(v[2]), 0.62 * r), ((0.1, -1, 0), 0.40 * r)]; conche = [(tuple(caso.normal(0, 1, 3)), r * caso.uniform(0.16, 0.34)) for _ in range(9)]
    q = scolpita(lambda F: scheggia(F, (0, 0, 0), r, tagli, conche, None, 0.19, seme), (-r * 1.05,) * 3, (r * 1.05,) * 3, r / 17, 620, cavo=r * 0.5, luce=(r * 0.03, r * 0.1, r * 0.25)); return Pezzo().pelle(q)


def _lanterna_():
    q = scolpita(_lanterna, (-0.72, -0.24, -0.72), (0.72, 2.46, 0.72), 0.030, 2600, cavo=0.35, luce=(0.012, 0.04, 0.1), terra=0.0); return Pezzo().pelle(q)


FORME = {
    **ALI.FORME, **SERRA.FORME,
    "siepe_gobba": lambda: siepe("gobba", 100, None), "siepe_onda": lambda: siepe("onda", 200, None), "siepe_falce": lambda: siepe("falce", 300, None), "siepe_oculo": lambda: siepe("oculo", 400, None),
    "siepe_onda_s": lambda: siepe("onda", 250, None).specchio(), "siepe_falce_s": lambda: siepe("falce", 350, None).specchio(),
    "zoccolo_a": lambda: zoccolo(12), "zoccolo_b": lambda: zoccolo(37), "zoccolo_luna": zoccolo_luna, "pilastro_a": lambda: pilastro(True, 7), "pilastro_b": lambda: pilastro(False, 19), "porta_luna": porta,
    "pino_1": lambda: abete(13.5, 3.0, 15, 7, 1), "pino_2": lambda: abete(10.5, 3.2, 12, 7, 2, 0.05), "pino_3": lambda: abete(16.0, 2.6, 18, 6, 3, 0.03, 0.18), "pino_4": lambda: abete(7.0, 2.2, 9, 7, 4, 0.03, 0.05),
    "pino_rotto": lambda: abete(14.0, 2.9, 15, 7, 5, 0.04, 0.14, rotto=0.66),
    "tondo_1": lambda: tondo(9.4, 3.9, 15, 7, 3, 2), "tondo_2": lambda: tondo(7.6, 3.1, 12, 7, 8, 2), "tondo_l": lambda: tondo(10.2, 4.1, 13, 5, 5), "pino_rotto_l": lambda: abete(15.0, 3.0, 13, 6, 11, 0.04, 0.16, 1, rotto=0.62), "pino_nudo": lambda: abete(12.5, 2.4, 9, 4, 21, 0.06, 0.40, 1, cade=0.25),
    "pino_1l": lambda: abete(13.5, 3.1, 14, 6, 1, 0.02, 0.22, 1), "pino_2l": lambda: abete(10.8, 3.2, 11, 6, 2, 0.05, 0.22, 1), "pino_3l": lambda: abete(16.0, 2.8, 16, 5, 3, 0.03, 0.25, 1),
    "pino_nuvola_1": lambda: pino_nuvola([(0, -0.4, 0), (0.15, 2.0, 0.1), (0.9, 4.2, 0.2), (0.5, 6.3, 0), (-0.7, 7.9, -0.2), (-0.5, 9.3, 0)], [((3.0, 6.0, 0.6), 1.9, 0.5), ((-2.4, 7.1, -0.5), 1.8, 0.5), ((0.6, 7.9, 1.8), 1.5, 0.4), ((-0.9, 9.6, 0.1), 2.0, 0.6), ((0.6, 7.6, -2.0), 1.4, 0.4)], 21),
    "pino_nuvola_2": lambda: pino_nuvola([(0, -0.4, 0), (-0.3, 1.8, 0), (-1.3, 3.8, 0.3), (-2.8, 5.4, 0.4), (-3.3, 7.4, 0.2)], [((-0.2, 5.0, -0.8), 1.7, 0.45), ((-4.9, 6.1, 0.9), 1.6, 0.45), ((-3.0, 8.1, 0.2), 2.3, 0.6), ((-1.4, 6.6, 1.5), 1.4, 0.4)], 22, 0.25),
    "fontana": fontana, "fontana_acqua": fontana_acqua, "lanterna_pietra": _lanterna_, "colonna_intera": lambda: colonna(6.2, True, 3), "colonna_rotta": lambda: colonna(4.6, False, 5), "colonna_bassa": lambda: colonna(2.7, False, 8, True),
    "porta_grande": porta_grande, "gradini": gradini, "scala_bambu": scala_bambu, "frammento_1": lambda: _frammento(3, 0.5), "frammento_2": lambda: _frammento(6, 0.5), "frammento_3": lambda: _frammento(14, 0.5),
    "luna_caduta_a": lambda: Pezzo().pelle(caduta("a")), "luna_caduta_b": lambda: Pezzo().pelle(caduta("b")),
}


# ------------------------------------------------------------------ il file
def scrivi(dove, forme):
    """Come quello di sale_attrezzi, con le UV e le UV2 di qui (tutte fra 0 e 1, a sedici e a otto bit)."""
    buf = bytearray(); viste = []; acc = []; mesh = []; nodi = []
    def metti(dati, tipo, comp, bersaglio, limiti=None, normale=False, salto=0):
        while len(buf) % 4:
            buf.append(0)
        b = dati.tobytes(); viste.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), "target": bersaglio, **({"byteStride": salto} if salto else {})}); buf.extend(b)
        a = {"bufferView": len(viste) - 1, "componentType": comp, "count": len(dati) if dati.ndim > 1 else dati.size, "type": tipo}
        if limiti is not None:
            a["min"], a["max"] = [[float(x) for x in q] for q in limiti]
        if normale:
            a["normalized"] = True
        acc.append(a); return len(acc) - 1
    for nome, (p, n, c, uv, uv2, f) in forme.items():
        pf = p.astype("<f4"); assert len(p) < 65535, nome
        attr = {"POSITION": metti(pf, "VEC3", 5126, 34962, (pf.min(0), pf.max(0))), "NORMAL": metti(np.round(np.clip(np.concatenate([n, 0 * n[:, :1]], 1), -1, 1) * 32767).astype("<i2"), "VEC3", 5122, 34962, None, True, 8),
                "COLOR_0": metti(np.round(np.clip(c, 0, 1) * 255).astype(np.uint8), "VEC4", 5121, 34962, None, True), "TEXCOORD_0": metti(np.round(np.clip(uv, 0, 1) * 65535).astype("<u2"), "VEC2", 5123, 34962, None, True),
                "TEXCOORD_1": metti(np.round(np.clip(np.concatenate([uv2, 0 * uv2], 1), 0, 1) * 255).astype(np.uint8), "VEC2", 5121, 34962, None, True, 4)}
        mesh.append({"name": nome, "primitives": [{"attributes": attr, "indices": metti(f.reshape(-1).astype("<u2"), "SCALAR", 5123, 34963)}]}); nodi.append({"name": nome, "mesh": len(mesh) - 1})
    while len(buf) % 4:
        buf.append(0)
    j = json.dumps({"asset": {"version": "2.0", "generator": "sale_giardino.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodi)))}], "nodes": nodi, "meshes": mesh, "accessors": acc, "bufferViews": viste, "buffers": [{"byteLength": len(buf)}]}, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    with open(dove + ".nuovo", "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(buf))); fh.write(struct.pack("<II", len(j), 0x4E4F534A) + j); fh.write(struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
    os.replace(dove + ".nuovo", dove)


TINTE = np.array(((.55, .54, .64), (.80, .79, .84), (1, .95, 1), (.85, .65, .25), (.30, .23, .20), (.16, .34, .28), (.95, .92, 1), (.42, .30, .22), (.16, .16, .2), (.9, .92, .98), (.6, .85, .9), (.2, .4, .22), (.8, .8, .85), (.2, .75, .7), (.3, .95, .85), (.6, .4, .9)))


def _foto(cartella, nome, q, viste, misura=(620, 720), quanti=2600000):
    """L'anteprima alla buona: la forma seminata di punti, coi colori delle materie, una luce di studio e il buio delle pieghe. Le fronde hanno già i loro denti."""
    from PIL import Image
    p, n, c, uv, uv2, f = q; caso = np.random.default_rng(1); a, e1, e2 = p[f[:, 0]], p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]; area = np.linalg.norm(np.cross(e1, e2), axis=1); i = caso.choice(len(f), quanti, p=area / area.sum()); r, s = np.sqrt(caso.random(quanti)), caso.random(quanti); w = np.stack([1 - r, r * (1 - s), r * s], 1)
    di = lambda x: sum(x[f[i, k]] * w[:, k:k + 1] for k in range(3)); P, N, C, U, U2 = di(p), di(n), di(c), di(uv), di(uv2); m = np.round(C[:, 3] * 15).astype(int); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); W, H = misura[0] * 2, misura[1] * 2; tela = []
    vera = (U2[:, 1] > 0.5) & (m == FOGLIA) & nome.startswith("pino"); x = np.abs(U[:, 0] * 2 - 1); d = np.abs((U[:, 1] * 9 - x * 0.9) % 1 - 0.5) * 2; largo = np.clip(U[:, 1] / 0.16, 0, 1) ** 0.6 * (1 - U[:, 1]) ** 0.55 * 1.15; tieni = ~vera | (x < largo * (0.45 + 0.55 * d)); P, N, C, m, U, U2 = P[tieni], N[tieni], C[tieni], m[tieni], U[tieni], U2[tieni]
    T = TINTE[m] * (0.25 + 0.75 * liscio(0.05, 0.85, C[:, :1])) * (1 + 0.35 * np.clip(C[:, 2:3] * 1.6 - 0.7, 0, 1))
    if (m == COCCIO).any():                                                                                                        # la porcellana col suo disegno, il vetro con la sua tinta
        im_ = np.asarray(Image.open(os.path.join(os.path.dirname(USCITA), "..", "texture", "giardino_cobalto.png")), float) / 255; k_ = len(im_); d_ = (m == COCCIO) & (U2[:, 1] > 0.5); t_ = im_[(U[d_, 1] % 1 * k_).astype(int) % k_, (U[d_, 0] % 1 * k_).astype(int) % k_]
        T[d_] = (V(0.80, 0.82, 0.88) * (1 - t_[:, :1]) + V(0.10, 0.18, 0.52) * t_[:, :1]) * (1 - t_[:, 1:2]) + V(0.85, 0.65, 0.25) * t_[:, 1:2]; T[d_] *= 0.25 + 0.75 * liscio(0.05, 0.85, C[d_, :1])
    d_ = m == VETRO; T[d_] = np.array([(1.0, 0.45, 0.62), (0.70, 0.50, 1.0), (0.35, 0.92, 0.95), (1.0, 0.74, 0.36), (0.30, 0.78, 0.52)])[np.clip((U2[d_, 0] * 5).astype(int), 0, 4)] * (0.35 + 0.65 * C[d_, :1])
    for occhio, mira in viste:
        o = V(*occhio); g = V(*mira) - o; dist = np.linalg.norm(g); g /= dist; ds = np.cross(g, V(0, 1, 0)); ds /= np.linalg.norm(ds); up = np.cross(ds, g); L = up * 0.75 - g * 0.45 - ds * 0.55; L /= np.linalg.norm(L); NN = N * np.where((N @ g) > 0.2, -1, 1)[:, None]; l = 0.20 + 0.95 * np.clip(NN @ L, 0, 1); r = P - o; z = r @ g; k = H / 2 / np.tan(np.radians(20))
        X = (W / 2 + r @ ds / z * k).astype(int); Y = (H / 2 - r @ up / z * k).astype(int); ok = (X >= 0) & (X < W) & (Y >= 0) & (Y < H); j = np.argsort(-z[ok]); im = np.full((H * W, 3), 0.05); im[(Y[ok] * W + X[ok])[j]] = (T * l[:, None])[ok][j]; tela.append(Image.fromarray((np.clip(im.reshape(H, W, 3), 0, 1) ** (1 / 1.5) * 255).astype(np.uint8)).resize(misura, Image.LANCZOS))
    o = Image.new("RGB", (misura[0] * len(tela), misura[1])); [o.paste(t, (k * misura[0], 0)) for k, t in enumerate(tela)]; os.makedirs(cartella, exist_ok=True); o.save(os.path.join(cartella, nome + ".png"))


if __name__ == "__main__":
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--dentro", action="store_true"); a.add_argument("--uscita", default=USCITA); o = a.parse_args(); import time
    quali = [k for k in FORME if not o.solo or any(k == s or (s.endswith("*") and k.startswith(s[:-1])) for s in o.solo.split(","))]; fatte = {}
    for k in quali:
        t = time.time(); P = FORME[k](); fatte[k] = P.tutto(); q = fatte[k]; print("%-16s %5d triangoli %5d punti  %s … %s  %.1f s" % (k, len(q[5]), len(q[0]), np.round(q[0].min(0), 2), np.round(q[0].max(0), 2), time.time() - t), flush=True)
        if o.foto:
            mn, mx = q[0].min(0), q[0].max(0); c = (mn + mx) / 2; d = np.linalg.norm(mx - mn) * 1.25; _foto(o.foto, k, q, [(c + V(0.25, 0.10, 1.0) * d, c), (c + V(-0.85, 0.30, 0.55) * d, c)])
    if o.dentro and os.path.exists(o.uscita):
        vecchie = leggi(o.uscita); vecchie.update(fatte); fatte = {k: vecchie[k] for k in FORME if k in vecchie}
    if o.dentro or not o.solo:
        scrivi(o.uscita, fatte); print(len(fatte), "forme,", os.path.getsize(o.uscita) // 1024, "KB,", sum(len(q[5]) for q in fatte.values()), "triangoli")
