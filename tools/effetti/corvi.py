#!/usr/bin/env python3
"""Corvi e pipistrelli (corvi.gd): prima erano triangoli neri, ora si riconoscono anche contro la luna.

- posato: il corvo sul ramo, gobbo, con le ali chiuse a penne lunghe, la barba di penne sotto il becco e gli artigli che stringono;
- volo: il corvo ad ali aperte, con le sette penne maestre staccate come dita e la coda a ventaglio;
- pipistrello: la membrana tesa fra le dita, con l'orlo a festoni e le orecchie.

    python3 tools/effetti/corvi.py [--foto cartella]        scrive godot/modelli/corvi.glb (poi tools/banco/importa.sh)

Il becco guarda +z, y in alto. Le ali le muove lo shader (godot/shader/corvo.gdshader), che le piega in due punti: a 5 cm e a 39 cm dal corpo. Colori dei vertici:
R = quanta luce arriva fra le penne, G = 0 l'occhio, B = spigoli. Si vedono sempre da almeno dieci metri (poi volano via): pochi triangoli bastano.
"""
import argparse, os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, catena, curva, ellissoide, scrivi_glb  # noqa: E402
from statue import Pezzi, foto, scolpisci, specchia  # noqa: E402
from rocce import intera  # noqa: E402
from rada import snellisci  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "corvi.glb")


def cala(f, mn, mx, passo, quanti):
    p, n, c, fac = intera(scolpisci(f, mn, mx, passo), 0.0)[:4]
    tieni, facce = snellisci(p, n, c, fac, quanti)
    return p[tieni], n[tieni], c[tieni], facce


def _posato(p):
    q = specchia(p); s = Pezzi()
    s.piu(catena(p, *curva([(0, 0.112, -0.165), (0, 0.150, -0.055), (0, 0.205, 0.060), (0, 0.285, 0.098), (0, 0.338, 0.122)], [0.036, 0.080, 0.086, 0.056, 0.050], 5), 0.03))
    s.piu(ellissoide(p, (0, 0.342, 0.128), (0.043, 0.042, 0.058)), 0.02)
    # il becco, grosso e curvo, con le setole alla radice
    s.piu(catena(p, *curva([(0, 0.345, 0.165), (0, 0.347, 0.215), (0, 0.330, 0.268), (0, 0.312, 0.284)], [0.029, 0.024, 0.013, 0.004], 4), 0.004, (1.25, 1, 1)), 0.008)
    s.piu(catena(p, *curva([(0, 0.322, 0.165), (0, 0.316, 0.210), (0, 0.308, 0.246)], [0.022, 0.014, 0.004], 4), 0.004, (1.25, 1, 1)), 0.004)
    # la barba: penne appuntite che scendono dalla gola
    for x, y, z, l in ((0.0, 0.306, 0.158, 0.080), (0.024, 0.306, 0.146, 0.078), (0.042, 0.302, 0.122, 0.080), (0.013, 0.270, 0.158, 0.082), (0.036, 0.264, 0.146, 0.080), (0.056, 0.262, 0.112, 0.084)):
        s.piu(catena(q, *curva([(x, y, z - 0.010), (x * 1.12, y - l * 0.42, z + 0.014), (x * 1.25, y - l, z + 0.030)], [0.019, 0.016, 0.003], 3), 0.003), 0.004)
    # le ali chiuse: le copritrici a scaglie, poi sei penne lunghe che si incrociano sulla coda
    for k in range(6):
        a, m, b = (0.070 - 0.002 * k, 0.232 - 0.020 * k, 0.050 - 0.020 * k), (0.094 - 0.003 * k, 0.184 - 0.020 * k, -0.075), (0.024 + 0.008 * k, 0.130 - 0.013 * k, -0.300 + 0.034 * k)
        s.piu(catena(q, *curva([a, m, b], [0.022, 0.025, 0.004], 5), 0.003, (1.7, 1, 1)), 0.004)
    for r in range(2):
        for k in range(4):
            s.piu(ellissoide(q, (0.088 + 0.004 * r, 0.226 - 0.028 * k - 0.004 * r, 0.036 - 0.052 * r - 0.012 * k), (0.018, 0.021, 0.040)), 0.004)
    # la coda a cuneo
    for x in (0.0, 0.017, 0.033):
        s.piu(catena(q, [(x * 0.6, 0.118, -0.140), (x, 0.074, -0.270), (x * 1.35, 0.036, -0.372 + x * 0.9)], [0.020, 0.021, 0.006], 0.004, (1, 1.9, 1)), 0.004)
    # le zampe
    s.piu(catena(q, [(0.034, 0.100, 0.010), (0.040, 0.056, -0.010), (0.041, 0.012, 0.008)], [0.024, 0.011, 0.009], 0.006), 0.012)
    for dx, dz in ((0.0, 0.050), (0.022, 0.040), (-0.020, 0.042), (0.002, -0.036)):
        s.piu(catena(q, *curva([(0.041, 0.010, 0.008), (0.041 + dx * 0.6, 0.014, 0.008 + dz * 0.6), (0.041 + dx, -0.004, 0.008 + dz)], [0.008, 0.007, 0.002], 3), 0.002), 0.003)
    s.piu(ellissoide(q, (0.0385, 0.352, 0.150), (0.008, 0.0095, 0.0095)), 0.0, 1.0)
    return s.fine()


def _fuso(p):
    q = specchia(p); s = Pezzi()
    s.piu(catena(p, *curva([(0, 0.004, -0.215), (0, 0.0, -0.110), (0, -0.006, 0.020), (0, 0.006, 0.125), (0, 0.020, 0.195)], [0.020, 0.050, 0.066, 0.052, 0.042], 5), 0.02))
    s.piu(catena(p, *curva([(0, 0.022, 0.215), (0, 0.020, 0.262), (0, 0.004, 0.318)], [0.026, 0.019, 0.004], 4), 0.004), 0.010)
    s.piu(ellissoide(q, (0.030, 0.034, 0.215), (0.010, 0.009, 0.009)), 0.0, 1.0)
    return s.fine()


def _topo(p):
    q = specchia(p); s = Pezzi()
    s.piu(catena(p, *curva([(0, 0.0, -0.150), (0, 0.0, -0.030), (0, 0.010, 0.080), (0, 0.020, 0.140)], [0.018, 0.056, 0.058, 0.044], 5), 0.02))
    s.piu(catena(p, [(0, 0.012, 0.165), (0, 0.008, 0.195)], [0.024, 0.014], 0.01), 0.012)
    s.piu(catena(q, [(0.026, 0.045, 0.135), (0.042, 0.090, 0.128), (0.050, 0.128, 0.112)], [0.022, 0.016, 0.003], 0.006, (1, 1, 1.8)), 0.008)
    s.piu(ellissoide(q, (0.022, 0.028, 0.176), (0.008, 0.008, 0.008)), 0.0, 1.0)
    return s.fine()


class Tela:
    """Ali e code: triangoli messi a mano, con la normale in su e la luce dei vertici."""
    def __init__(self):
        self.p, self.c, self.f = [], [], []

    def punto(self, x, y, z, luce=1.0):
        self.p.append((x, y, z)); self.c.append((luce, 1.0, 0.0, 1.0)); return len(self.p) - 1

    def penna(self, da, a, mezza, y0=0.0, y1=0.0, luce=(0.45, 0.8, 1.0), largo=0.62):
        """Una penna lunga da `da` ad `a` (x, z): stretta alla radice, larga a `largo`, appuntita."""
        da, a = np.array(da, float), np.array(a, float); d = (a - da) / np.linalg.norm(a - da); l = np.array([-d[1], d[0]]); m = da + (a - da) * largo; ym = y0 + (y1 - y0) * largo * largo
        q = [self.punto(da[0] - l[0] * mezza * 0.7, y0, da[1] - l[1] * mezza * 0.7, luce[0]), self.punto(da[0] + l[0] * mezza * 0.7, y0, da[1] + l[1] * mezza * 0.7, luce[0]),
             self.punto(m[0] - l[0] * mezza, ym, m[1] - l[1] * mezza, luce[1]), self.punto(m[0] + l[0] * mezza, ym - 0.004, m[1] + l[1] * mezza, luce[1] * 0.8), self.punto(a[0], y1, a[1], luce[2])]
        self.f += [(q[0], q[1], q[3]), (q[0], q[3], q[2]), (q[2], q[3], q[4])]

    def fine(self, specchiata=True):
        p, c, f = np.array(self.p, float), np.array(self.c, float), np.array(self.f, int)
        nf = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); giu = nf[:, 1] < 0; f[giu] = f[giu][:, ::-1]; nf[giu] *= -1
        n = np.zeros_like(p)
        for k in range(3):
            np.add.at(n, f[:, k], nf)
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        if specchiata:
            m = V(-1, 1, 1); f = np.vstack([f, f[:, ::-1] + len(p)]); p, n, c = np.vstack([p, p * m]), np.vstack([n, n * m]), np.vstack([c, c])
        return p, n, c, f


def unisci(*forme):
    esce = [[], [], [], []]; quanti = 0
    for p, n, c, f in forme:
        for a, b in zip(esce, (p, n, c, f + quanti)):
            a.append(b)
        quanti += len(p)
    return tuple(np.vstack(a) for a in esce)


def lungo(punti, t):
    """Il punto a `t` (0…1) lungo una spezzata."""
    q = np.array(punti, float); u = t * (len(q) - 1); i = min(int(u), len(q) - 2)
    return q[i] + (q[i + 1] - q[i]) * (u - i)


def volo():
    t = Tela()
    davanti, dietro = [(0.040, 0.105), (0.20, 0.140), (0.36, 0.190), (0.52, 0.158)], [(0.040, -0.110), (0.20, -0.135), (0.36, -0.125), (0.47, -0.075)]
    righe = []
    for i in range(7):
        a, b = lungo(davanti, i / 6), lungo(dietro, i / 6); m = a + (b - a) * 0.42; su = 0.012 * np.sin(np.pi * i / 6)
        righe.append((t.punto(a[0], su, a[1], 0.55), t.punto(m[0], su + 0.024, m[1], 1.0), t.punto(b[0], su - 0.004, b[1], 0.50)))
    for r, q in zip(righe, righe[1:]):
        for k in range(2):
            t.f += [(r[k], q[k], q[k + 1]), (r[k], q[k + 1], r[k + 1])]
    for k in range(8):                                                 # le penne secondarie
        a = lungo(dietro, (k + 0.4) / 8.4); t.penna(a + (0, 0.045), a + (0.010 + 0.003 * k, -0.052 - 0.006 * k), 0.036, 0.004, -0.008 - 0.001 * k, largo=0.80)
    maestre = [(0.80, 0.085), (0.875, 0.010), (0.872, -0.080), (0.815, -0.165), (0.725, -0.222), (0.620, -0.246), (0.520, -0.232)]
    for k, a in enumerate(maestre):
        b = np.array((0.500, 0.150)) + (np.array((0.420, -0.070)) - np.array((0.500, 0.150))) * k / 6
        t.penna(b, a, 0.036, 0.008 - 0.002 * k, 0.045 - 0.006 * k, (0.5, 0.75, 1.0), 0.60)
    coda = Tela()
    for k in range(4):
        coda.penna((0.010 * k, -0.170), (0.044 * k + 0.004, -0.440 + 0.020 * k * k * 0.5), 0.034, 0.002 - 0.003 * k, -0.006, largo=0.80)
    return unisci(cala(_fuso, (-0.10, -0.10, -0.26), (0.10, 0.10, 0.35), 0.0085, 300), t.fine(), coda.fine())


def pipistrello():
    t = Tela(); W = np.array((0.300, 0.170))                            # il polso
    dita = [(0.800, 0.020), (0.690, -0.170), (0.480, -0.235), (0.270, -0.215)]; fianco = (0.030, -0.140); spalla = (0.030, 0.075); gomito = (0.165, 0.060)
    w = t.punto(W[0], 0.030, W[1], 0.6); g = t.punto(gomito[0], 0.020, gomito[1], 0.6); s = t.punto(spalla[0], 0.0, spalla[1], 0.4); f = t.punto(fianco[0], 0.0, fianco[1], 0.4)
    punte = [t.punto(a[0], 0.0, a[1], 0.7) for a in dita]
    def festone(a, b, verso, quanto):
        """L'orlo della membrana rientra fra un dito e l'altro."""
        m = (np.array(a) + np.array(b)) * 0.5; m = m + (np.array(verso) - m) * quanto; return t.punto(m[0], 0.018, m[1], 1.0)
    pancia = [t.punto(*(lambda a: (a[0], 0.034, a[1]))(W + (np.array(d) - W) * 0.55), 0.55) for d in dita]
    for k in range(3):
        o = festone(dita[k], dita[k + 1], W, 0.30); m = (np.array(dita[k]) + np.array(dita[k + 1])) * 0.5; c = W + (m - W) * 0.42; c = t.punto(c[0], 0.010, c[1], 1.0)
        t.f += [(w, pancia[k], c), (w, c, pancia[k + 1]), (pancia[k], o, c), (c, o, pancia[k + 1]), (pancia[k], punte[k], o), (o, punte[k + 1], pancia[k + 1])]
    o = festone(dita[3], fianco, gomito, 0.34); t.f += [(w, pancia[3], g), (g, pancia[3], o), (pancia[3], punte[3], o), (g, o, f), (g, f, s), (w, g, s)]
    t.penna(W, W + (0.030, 0.070), 0.010, 0.030, 0.045, (0.4, 0.4, 0.4))                      # l'unghia del pollice
    return unisci(cala(_topo, (-0.09, -0.08, -0.19), (0.09, 0.15, 0.23), 0.0085, 260), t.fine())


FORME = {"posato": lambda: cala(_posato, (-0.13, -0.02, -0.40), (0.13, 0.41, 0.31), 0.0055, 1700), "volo": volo, "pipistrello": pipistrello}


def main():
    a = argparse.ArgumentParser(); a.add_argument("--foto", default=""); a.add_argument("--uscita", default=USCITA); o = a.parse_args(); fatte = {}
    for nome, f in FORME.items():
        fatte[nome] = f(); p = fatte[nome][0]
        print("%-12s %5d triangoli  da %s a %s" % (nome, len(fatte[nome][3]), np.round(p.min(0), 2), np.round(p.max(0), 2)), flush=True)
        if o.foto:
            foto(o.foto, "corvo_" + nome, fatte[nome], 520, ((30, 14), (90, 6), (205, 24)) if nome == "posato" else ((25, 50), (0, 88), (200, 20)), (120, 124, 146))
    scrivi_glb(o.uscita, fatte)
    print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB")


if __name__ == "__main__":
    main()
