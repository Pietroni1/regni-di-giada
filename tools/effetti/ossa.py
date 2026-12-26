#!/usr/bin/env python3
"""Le ossa: tutto quello che al Negromante e al Mietitore serve di morto. Un teschio d'uomo e uno di corvo, la gabbia delle costole, il bacino, un osso lungo, una
mano, una costola sola, una vertebra. Ci si fanno le armi, gli ornamenti delle armature (tools/blender/antiche.py), i proiettili, i servi e il Signore delle Ossa.

    python3 tools/effetti/ossa.py                                 scrive godot/modelli/ossa.glb (poi tools/banco/importa.sh)
    … --solo teschio --foto CARTELLA [--viste=0:4,35:6]           l'anteprima di quelle dette, senza scrivere niente

Metri veri d'uomo (un teschio è alto 24 cm), y in alto, davanti verso +z. Colori dei vertici: R quanta luce arriva nelle cavità, G = 0 il fuoco dentro (orbite), B spigoli.
"""
import argparse, os, pickle, subprocess, sys, time
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from scolpisci import V, capsula, catena, curva, ellissoide, fondi, giro, scatola, scrivi_glb, togli  # noqa: E402
from statue import Pezzi, foto, specchia  # noqa: E402
from rada import scolpisci_fine  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "ossa.glb")


def _teschio(p, bocca=0.0):
    """Il davanti verso +z, l'origine nel mezzo del cranio. `bocca`: di quanto è aperta (urla)."""
    x, y, z = p.T; q = specchia(p); s = Pezzi()
    s.piu(ellissoide(p, (0, 0.034, -0.016), (0.071, 0.074, 0.090)))
    s.piu(ellissoide(p, (0, 0.022, 0.036), (0.060, 0.056, 0.050)), 0.030)                                         # la fronte
    s.piu(catena(q, *curva([(0.000, 0.012, 0.080), (0.030, 0.026, 0.084), (0.060, 0.018, 0.058), (0.069, -0.002, 0.036)], [0.012, 0.016, 0.013, 0.010], 4)), 0.012)      # le arcate, aggrottate
    s.piu(catena(q, *curva([(0.028, -0.042, 0.078), (0.054, -0.040, 0.064), (0.069, -0.028, 0.034), (0.069, -0.016, -0.006)], [0.015, 0.015, 0.010, 0.008], 4)), 0.012)    # gli zigomi
    s.piu(ellissoide(p, (0, -0.056, 0.050), (0.044, 0.036, 0.042)), 0.018)                                         # il mascellare
    s.piu(capsula(p, V(0, 0.014, 0.084), V(0, -0.010, 0.096), 0.010, 0.006), 0.008)                                # il ponte del naso
    # le cavità
    s.meno(ellissoide(q, (0.0325, -0.006, 0.080), (0.0255, 0.0215, 0.036), giro(2, -16)), 0.005)
    s.meno(ellissoide(q, (0.031, -0.005, 0.050), (0.019, 0.017, 0.024)), 0.005)
    s.meno(catena(q, [(0.0035, -0.020, 0.100), (0.0085, -0.040, 0.098)], [0.0050, 0.0100]), 0.003)
    s.meno(ellissoide(q, (0.090, 0.000, 0.028), (0.020, 0.034, 0.034)), 0.012)                                     # le tempie
    s.meno(ellissoide(q, (0.062, -0.066, 0.046), (0.016, 0.018, 0.030)), 0.008)                                    # sotto gli zigomi
    # i denti di sopra
    for i in range(4):
        a = (i + 0.5) * 0.30; c = V(np.sin(a) * 0.038, -0.088, 0.046 + np.cos(a) * 0.044)
        s.piu(capsula(q, c + V(0, 0.012, 0), c + V(0, -0.008, 0.002), 0.0064, 0.0050), 0.0012)
    # la mandibola, che si apre girando attorno alla sua cerniera
    b = bocca
    s.piu(catena(q, *curva([(0.064, -0.030, -0.004), (0.061, -0.078 - b * 0.4, 0.000), (0.048, -0.112 - b * 0.8, 0.034), (0.020, -0.124 - b, 0.076), (0.0, -0.126 - b, 0.082)], [0.013, 0.018, 0.018, 0.018, 0.018], 5), schiaccia=(1.25, 1.0, 1.0)), 0.006)
    for i in range(4):
        a = (i + 0.5) * 0.30; c = V(np.sin(a) * 0.034, -0.106 - b, 0.042 + np.cos(a) * 0.042)
        s.piu(capsula(q, c + V(0, -0.010, 0), c + V(0, 0.006, 0.001), 0.0064, 0.0048), 0.0012)
    # il fuoco in fondo alle orbite
    s.piu(ellissoide(q, (0.031, -0.004, 0.044), (0.013, 0.012, 0.010)), 0.0, 1)
    # una crepa sulla fronte
    s.meno(catena(p, [(0.020, 0.112, 0.030), (0.030, 0.088, 0.064), (0.022, 0.070, 0.074), (0.034, 0.050, 0.076)], [0.0028, 0.0034, 0.0026, 0.001]), 0.002)
    return s


def teschio(passo=0.0044, triangoli=3400, bocca=0.0):
    return scolpisci_fine(lambda p: _teschio(p, bocca).fine(), (-0.10, -0.23, -0.13), (0.10, 0.135, 0.14), passo, triangoli=triangoli, luce=(0.006, 0.016, 0.034))


def teschio_corvo():
    """Mezzo metro di becco: è quello delle falci. La nuca all'origine, il becco verso +z, un poco in giù."""
    def f(p):
        q = specchia(p); s = Pezzi()
        s.piu(ellissoide(p, (0, 0.020, 0.000), (0.060, 0.062, 0.080)))
        s.piu(catena(p, *curva([(0, 0.018, 0.050), (0, 0.016, 0.130), (0, -0.002, 0.230), (0, -0.040, 0.330), (0, -0.092, 0.396)], [0.046, 0.034, 0.028, 0.018, 0.003], 6), schiaccia=(1.35, 1.0, 1.0)), 0.026)
        s.piu(catena(p, *curva([(0, -0.034, 0.010), (0, -0.040, 0.120), (0, -0.058, 0.230), (0, -0.092, 0.310)], [0.022, 0.018, 0.013, 0.003], 5), schiaccia=(1.2, 1.0, 1.0)), 0.004)
        s.meno(ellissoide(q, (0.050, 0.020, 0.040), (0.030, 0.026, 0.030)), 0.008)
        s.meno(capsula(q, V(0.022, 0.024, 0.115), V(0.017, 0.010, 0.180), 0.010, 0.005), 0.006)
        s.piu(ellissoide(q, (0.028, 0.020, 0.040), (0.014, 0.013, 0.013)), 0.0, 1)
        return s.fine()
    return scolpisci_fine(f, (-0.09, -0.12, -0.10), (0.09, 0.10, 0.42), 0.0056, triangoli=1600, luce=(0.006, 0.016, 0.034))


def gabbia():
    """Costole, sterno, spina dorsale e clavicole. L'origine in mezzo al petto; alta 58 cm con la spina."""
    def f(p):
        q = specchia(p); s = Pezzi()
        for i in range(9):                                                                                          # la spina, un nodo per vertebra
            y = 0.24 - i * 0.066; z = -0.105 + 0.030 * np.sin((i - 1) * 0.42)
            s.piu(ellissoide(p, (0, y, z), (0.028, 0.031, 0.027)), 0.004); s.piu(ellissoide(p, (0, y - 0.033, z + 0.002), (0.021, 0.014, 0.020)), 0.004); s.piu(capsula(p, V(0, y, z), V(0, y - 0.018, z - 0.052), 0.012, 0.006), 0.006)
        s.piu(catena(p, *curva([(0, 0.150, 0.100), (0, 0.060, 0.142), (0, -0.040, 0.150)], [0.020, 0.018, 0.010], 5), schiaccia=(0.7, 1.0, 1.4)), 0.004)
        for i, (y, l, f0) in enumerate(((0.185, 0.115, 0.100), (0.130, 0.150, 0.126), (0.075, 0.168, 0.142), (0.018, 0.172, 0.148), (-0.042, 0.166, 0.120), (-0.104, 0.148, 0.050))):
            fine = (0.012, y - 0.052, f0) if i < 5 else (0.120, y - 0.052, f0)
            s.piu(catena(q, *curva([(0.012, y, -0.100), (l * 0.80, y + 0.008, -0.096), (l, y - 0.018, -0.004), (l * 0.74, y - 0.046, f0 * 0.76), fine], [0.0125, 0.0135, 0.0130, 0.0115, 0.0095], 6), schiaccia=(1.0, 0.82, 1.0)), 0.004)
        s.piu(catena(q, *curva([(0.018, 0.168, 0.098), (0.090, 0.196, 0.082), (0.180, 0.214, 0.010)], [0.012, 0.011, 0.014], 5)), 0.004)
        s.piu(ellissoide(q, (0.125, 0.100, -0.122), (0.058, 0.086, 0.012), giro(1, 16)), 0.006)                     # le scapole
        return s.fine()
    return scolpisci_fine(f, (-0.22, -0.36, -0.20), (0.22, 0.29, 0.19), 0.0088, triangoli=6200, luce=(0.010, 0.030, 0.070))


def bacino():
    def f(p):
        q = specchia(p); s = Pezzi()
        s.piu(ellissoide(p, (0, 0.030, -0.060), (0.045, 0.062, 0.030)))
        s.piu(ellissoide(q, (0.088, 0.040, -0.016), (0.030, 0.078, 0.076), giro(2, -28)), 0.020)
        s.meno(ellissoide(q, (0.070, 0.082, 0.034), (0.060, 0.060, 0.060)), 0.012)
        s.piu(catena(q, *curva([(0.100, 0.000, 0.020), (0.070, -0.040, 0.052), (0.0, -0.030, 0.070)], [0.022, 0.018, 0.016], 5)), 0.012)
        s.piu(ellissoide(q, (0.098, -0.020, 0.000), (0.026, 0.026, 0.026)), 0.012)
        return s.fine()
    return scolpisci_fine(f, (-0.16, -0.10, -0.12), (0.16, 0.16, 0.12), 0.0085, triangoli=1500, luce=(0.008, 0.024, 0.05))


def osso():
    """Un osso lungo, lungo uno: dall'origine in giù (-y). Chi lo usa lo allunga e lo ingrossa."""
    def f(p):
        q = specchia(p); s = Pezzi()
        s.piu(catena(p, *curva([(0, -0.06, 0), (0.006, -0.30, 0.004), (0.004, -0.66, 0.004), (0, -0.94, 0)], [0.046, 0.030, 0.029, 0.044], 6)))
        s.piu(ellissoide(q, (0.032, -0.036, 0.0), (0.040, 0.046, 0.042)), 0.030); s.piu(ellissoide(q, (0.034, -0.962, 0.004), (0.038, 0.040, 0.044)), 0.030)
        return s.fine()
    return scolpisci_fine(f, (-0.09, -1.03, -0.07), (0.09, 0.04, 0.07), 0.013, triangoli=560, luce=(0.010, 0.03, 0.06))


def mano():
    """Una mano destra di sole ossa, ad artiglio: il polso all'origine, le dita verso +y, il palmo verso +z, il pollice a +x. Alta 23 cm."""
    def f(p):
        s = Pezzi(); s.piu(ellissoide(p, (0, 0.012, 0), (0.030, 0.020, 0.018)))
        for i, (x, l, a) in enumerate(((0.030, 0.94, -10), (0.010, 1.04, -2), (-0.011, 0.98, 6), (-0.031, 0.78, 16))):
            r = np.radians(a); v = V(-np.sin(r), np.cos(r), 0); base = V(x * 0.6, 0.026, 0); n = base + v * 0.076
            via = [base, n, n + (v * 0.92 + V(0, 0, 0.38)) * 0.052 * l, n + (v * 0.92 + V(0, 0, 0.38)) * 0.052 * l + (v * 0.60 + V(0, 0, 0.80)) * 0.036 * l, n + (v * 0.92 + V(0, 0, 0.38)) * 0.052 * l + (v * 0.60 + V(0, 0, 0.80)) * 0.036 * l + (v * 0.16 + V(0, 0, 0.98)) * 0.030 * l]
            for j in range(4):
                s.piu(capsula(p, via[j], via[j + 1], 0.0062, 0.0056 if j < 3 else 0.0022), 0.003)
            for j in (1, 2, 3):
                s.piu(np.linalg.norm(p - via[j], axis=1) - 0.0088, 0.004)
        pol = [V(0.018, 0.018, 0.004), V(0.052, 0.050, 0.016), V(0.070, 0.082, 0.032), V(0.070, 0.106, 0.052)]
        for j in range(3):
            s.piu(capsula(p, pol[j], pol[j + 1], 0.0072, 0.0066 if j < 2 else 0.0024), 0.003)
        for j in (1, 2):
            s.piu(np.linalg.norm(p - pol[j], axis=1) - 0.0098, 0.004)
        s.piu(capsula(p, V(0.010, 0.0, 0.0), V(0.011, -0.030, 0.0), 0.012, 0.010), 0.004); s.piu(capsula(p, V(-0.012, 0.0, 0.0), V(-0.010, -0.030, 0.0), 0.010, 0.008), 0.004)
        return s.fine()
    return scolpisci_fine(f, (-0.075, -0.048, -0.035), (0.095, 0.235, 0.125), 0.0040, triangoli=2200, luce=(0.004, 0.010, 0.022))


def costola():
    """Una costola sola, grande: nasce all'origine e sale curvando, alta uno, la punta verso +z. Zanna, gabbia, lancia."""
    def f(p):
        s = Pezzi(); pp, rr = curva([(0, -0.04, -0.02), (0, 0.26, -0.115), (0, 0.58, -0.105), (0, 0.85, 0.060), (0, 1.0, 0.270)], [0.066, 0.054, 0.046, 0.030, 0.003], 7)
        s.piu(catena(p, pp, rr, 0.0, (1.25, 1.0, 1.0))); s.piu(ellissoide(p, (0, -0.02, -0.02), (0.082, 0.052, 0.088)), 0.03)
        s.meno(catena(p, *curva([(0, 0.20, -0.196), (0, 0.55, -0.188), (0, 0.80, -0.052)], [0.018, 0.018, 0.006], 5)), 0.012)
        return s.fine()
    return scolpisci_fine(f, (-0.10, -0.09, -0.21), (0.10, 1.03, 0.32), 0.0145, triangoli=700, luce=(0.012, 0.03, 0.07))


def vertebra():
    def f(p):
        q = specchia(p); s = Pezzi(); s.piu(ellissoide(p, (0, 0, 0.010), (0.042, 0.030, 0.036)))
        s.piu(capsula(p, V(0, 0, -0.010), V(0, -0.012, -0.088), 0.017, 0.006), 0.010); s.piu(capsula(q, V(0.016, 0, -0.012), V(0.078, 0.010, -0.034), 0.014, 0.006), 0.010)
        s.meno(ellissoide(q, (0.050, 0.0, 0.016), (0.012, 0.020, 0.030)), 0.008)
        return s.fine()
    return scolpisci_fine(f, (-0.095, -0.045, -0.105), (0.095, 0.045, 0.06), 0.0062, triangoli=520, luce=(0.005, 0.014, 0.03))


FORME = {"teschio": teschio, "teschio_rado": lambda: teschio(0.0066, 1000, 0.0), "teschio_urlo": lambda: teschio(0.0044, 3400, 0.040), "teschio_corvo": teschio_corvo, "gabbia": gabbia, "bacino": bacino, "osso": osso, "mano": mano,
         "costola": costola, "vertebra": vertebra}


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--viste", default="0:4,38:8,90:4"); a.add_argument("--lato", type=int, default=360); a.add_argument("--una", default="", help=argparse.SUPPRESS); a.add_argument("--tieni", default="")
    o = a.parse_args(); tieni = o.tieni or os.path.join(os.path.expanduser("~"), ".cache", "regni", "ossa"); os.makedirs(tieni, exist_ok=True)
    if o.una:
        t0 = time.time(); forma = FORME[o.una](); pickle.dump(forma, open(os.path.join(tieni, o.una + ".pkl"), "wb")); p = forma[0]
        print("%-14s %6d vertici %6d triangoli  da %s a %s  %4.0f s" % (o.una, len(p), len(forma[3]), np.round(p.min(0), 2).tolist(), np.round(p.max(0), 2).tolist(), time.time() - t0), flush=True)
        if o.foto:
            foto(o.foto, o.una, forma, lato=o.lato, viste=tuple(tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")))
        return
    nomi = [n for n in o.solo.split(",") if n] or list(FORME); vivi = [subprocess.Popen([sys.executable, os.path.abspath(__file__), "--una", n, "--tieni", tieni] + (["--foto", o.foto, "--viste=" + o.viste, "--lato", str(o.lato)] if o.foto else [])) for n in nomi]
    if sum(v.wait() != 0 for v in vivi):
        sys.exit("qualche forma non è riuscita")
    if not o.solo:
        forme = {n: pickle.load(open(os.path.join(tieni, n + ".pkl"), "rb")) for n in FORME}; scrivi_glb(USCITA, forme); print("scritto", os.path.normpath(USCITA), os.path.getsize(USCITA) // 1024, "KB,", sum(len(x[3]) for x in forme.values()), "triangoli")


if __name__ == "__main__":
    main()
