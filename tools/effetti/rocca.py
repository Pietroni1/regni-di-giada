#!/usr/bin/env python3
"""Il teschio della Bestia sopra la porta della Rocca dei Bambù (godot/script/villaggio_tigre.gd): una tigre dai denti a sciabola, morta prima che ci fosse qualcuno a darle un nome.

    python3 tools/effetti/rocca.py                                scrive godot/modelli/rocca.glb (poi tools/banco/importa.sh)
    … --solo cranio --foto CARTELLA [--viste=0:4,35:6]            l'anteprima, senza scrivere niente

Lungo un metro, y in alto, il muso verso +z, l'origine nel mezzo del cranio: lo si ingrandisce nel gioco. Va a Cantiere.scolpito, che gli dà la materia; dei colori conta R, quanta luce arriva.
"""
import argparse, os, pickle, subprocess, sys, time
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from scolpisci import V, capsula, catena, curva, ellissoide, giro, scrivi_glb  # noqa: E402
from statue import Pezzi, foto, specchia  # noqa: E402
from rada import scolpisci_fine  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "rocca.glb")


def _cranio(p):
    q = specchia(p); s = Pezzi(); storta = giro(1, 16) @ giro(2, 20)
    s.piu(ellissoide(p, (0, 0.105, -0.24), (0.178, 0.152, 0.250)))                                                             # la scatola
    s.piu(ellissoide(p, (0, 0.150, 0.060), (0.196, 0.122, 0.175)), 0.050)                                                      # la fronte: alta quanto le orbite, sennò da sotto quelle sembrano due orecchie
    s.piu(ellissoide(p, (0, 0.050, 0.090), (0.278, 0.118, 0.160)), 0.050)                                                      # la faccia, larga da zigomo a zigomo; le orbite si scavano dopo
    s.piu(catena(p, *curva([(0, 0.232, 0.04), (0, 0.262, -0.18), (0, 0.262, -0.38), (0, 0.190, -0.55)], [0.020, 0.034, 0.036, 0.022], 5), schiaccia=(0.6, 1.0, 1.0)), 0.050)   # la cresta
    s.piu(ellissoide(p, (0, 0.012, 0.270), (0.172, 0.108, 0.180)), 0.045)                                                      # il muso, corto e largo
    s.piu(ellissoide(p, (0, -0.036, 0.385), (0.146, 0.062, 0.090)), 0.035)
    s.piu(catena(p, *curva([(0, 0.200, 0.12), (0, 0.160, 0.25), (0, 0.104, 0.385)], [0.080, 0.066, 0.054], 4)), 0.026)          # il ponte
    s.piu(ellissoide(q, (0.126, -0.020, 0.372), (0.062, 0.080, 0.074)), 0.026)                                                 # le radici dei canini
    s.piu(catena(q, *curva([(0.196, -0.052, 0.215), (0.290, -0.040, 0.120), (0.352, -0.022, -0.040), (0.324, -0.010, -0.220), (0.190, 0.004, -0.340)], [0.066, 0.076, 0.066, 0.056, 0.046], 6), schiaccia=(1.25, 0.86, 1.0)), 0.034)     # gli zigomi, che vanno indietro larghi come un manico
    # le orbite: due conche storte, col lato di fuori più alto; il ciglio le copre da sopra e scende verso il naso
    s.meno(ellissoide(q, (0.168, 0.062, 0.268), (0.098, 0.066, 0.180), storta), 0.008)
    s.piu(catena(q, *curva([(0.040, 0.120, 0.310), (0.115, 0.142, 0.282), (0.200, 0.170, 0.212), (0.272, 0.138, 0.110), (0.300, 0.050, 0.060)], [0.036, 0.040, 0.044, 0.038, 0.030], 5)), 0.036)
    s.piu(ellissoide(q, (0.120, -0.070, -0.300), (0.056, 0.058, 0.070)), 0.024)                                                # le bolle dell'orecchio
    s.meno(ellissoide(p, (0, 0.040, 0.470), (0.070, 0.058, 0.120)), 0.010); s.meno(ellissoide(q, (0.036, 0.006, 0.470), (0.036, 0.040, 0.100)), 0.010)      # il naso: un cuore a rovescio
    s.piu(capsula(p, V(0, 0.080, 0.405), V(0, -0.026, 0.424), 0.009, 0.009), 0.004)
    s.meno(ellissoide(q, (0.250, 0.070, -0.150), (0.060, 0.150, 0.130)), 0.018)                                                # dietro gli zigomi
    s.meno(ellissoide(q, (0.176, -0.022, 0.340), (0.016, 0.016, 0.040)), 0.006)                                                # il foro sotto l'orbita
    s.meno(ellissoide(p, (0, -0.140, 0.150), (0.110, 0.066, 0.250)), 0.016)                                                    # il palato
    # i denti: le sciabole escono da un orlo d'osso più largo di loro, gli incisivi, e dietro quelli che tagliano
    s.meno(catena(q, *giro_attorno((0.132, -0.092, 0.392), 0.058), schiaccia=(1.0, 1.0, 1.0)), 0.006)
    s.piu(catena(q, *curva([(0.126, -0.040, 0.382), (0.140, -0.170, 0.440), (0.146, -0.300, 0.440), (0.138, -0.440, 0.380)], [0.046, 0.043, 0.030, 0.005], 7), schiaccia=(0.84, 1.0, 1.0)), 0.004)
    for x, l in ((0.017, 0.060), (0.049, 0.070), (0.079, 0.082)): s.piu(catena(q, [(x, -0.070, 0.440), (x, -0.074 - l, 0.452)], [0.018, 0.005]), 0.004)
    for z, l in ((0.270, 0.070), (0.190, 0.095), (0.105, 0.080)): s.piu(catena(q, [(0.140, -0.060, z), (0.146, -0.070 - l, z - 0.012)], [0.038, 0.006], schiaccia=(0.55, 1.0, 1.0)), 0.006)
    # le crepe, e un pezzo che manca sopra l'occhio sinistro
    s.meno(catena(p, [(0.030, 0.290, 0.020), (0.066, 0.262, 0.120), (0.036, 0.236, 0.205), (0.072, 0.180, 0.300)], [0.008, 0.012, 0.010, 0.002]), 0.004)
    s.meno(catena(p, [(-0.120, 0.270, -0.300), (-0.145, 0.225, -0.170), (-0.110, 0.240, -0.060)], [0.013, 0.011, 0.002]), 0.004)
    s.meno(ellissoide(p, (-0.232, 0.212, 0.200), (0.046, 0.034, 0.050)), 0.006)
    return s


def giro_attorno(c, r, n=9):
    """Un anello coricato attorno a c: il solco dove il dente esce dall'osso."""
    a = np.linspace(0, 2 * np.pi, n); return [(c[0] + r * np.sin(t), c[1] + 0.012 * np.cos(t), c[2] + r * np.cos(t)) for t in a], [0.009] * n


def _buche(p):
    """Quanto un punto sta dentro le orbite e il naso (0 fuori, 1 in fondo): lì non arriva luce, e da lontano devono essere buchi neri."""
    q = specchia(p); o = ellissoide(q, (0.168, 0.060, 0.240), (0.122, 0.088, 0.225), giro(1, 16) @ giro(2, 20)); n = ellissoide(p, (0, 0.030, 0.460), (0.090, 0.082, 0.150))      # poco più grandi delle conche scavate in _cranio
    return np.clip(np.maximum(-o / 0.020, -n / 0.018), 0, 1)


def cranio():
    p, n, c, fac = scolpisci_fine(lambda p: _cranio(p).fine(), (-0.44, -0.48, -0.64), (0.44, 0.34, 0.56), 0.0125, triangoli=5200, luce=(0.03, 0.08, 0.17))
    c[:, 0] *= 1.0 - 0.94 * _buche(p); return p, n, c, fac


def _vertebra(p):
    q = specchia(p); s = Pezzi()
    s.piu(ellissoide(p, (0, 0, 0), (0.150, 0.130, 0.155))); s.meno(ellissoide(p, (0, 0, 0.200), (0.110, 0.095, 0.070)), 0.020); s.meno(ellissoide(p, (0, 0, -0.200), (0.110, 0.095, 0.070)), 0.020)
    s.piu(catena(p, *curva([(0, 0.090, 0.000), (0, 0.270, -0.040), (0, 0.460, -0.150)], [0.060, 0.046, 0.020], 4), schiaccia=(0.55, 1.0, 1.3)), 0.040)          # la spina
    s.piu(catena(q, *curva([(0.090, 0.050, 0.000), (0.250, 0.060, -0.030), (0.330, 0.010, -0.050)], [0.056, 0.044, 0.030], 4), schiaccia=(1.0, 0.8, 1.2)), 0.030)   # le ali
    return s


def vertebra(): return scolpisci_fine(lambda p: _vertebra(p).fine(), (-0.40, -0.20, -0.26), (0.40, 0.52, 0.24), 0.019, triangoli=300, luce=(0.03, 0.07, 0.14))


FORME = {"cranio": cranio, "vertebra": vertebra}


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--viste", default="0:0,38:-6,90:4"); a.add_argument("--lato", type=int, default=360); a.add_argument("--una", default=""); a.add_argument("--tieni", default="")
    o = a.parse_args(); tieni = o.tieni or os.path.join(os.path.expanduser("~"), ".cache", "regni", "rocca"); os.makedirs(tieni, exist_ok=True)
    if o.una:
        t0 = time.time(); forma = FORME[o.una](); pickle.dump(forma, open(os.path.join(tieni, o.una + ".pkl"), "wb")); p = forma[0]
        print("%-10s %6d vertici %6d triangoli  da %s a %s  %4.0f s" % (o.una, len(p), len(forma[3]), np.round(p.min(0), 2).tolist(), np.round(p.max(0), 2).tolist(), time.time() - t0), flush=True)
        if o.foto: foto(o.foto, o.una, forma, lato=o.lato, viste=tuple(tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")))
        return
    nomi = [n for n in o.solo.split(",") if n] or list(FORME)
    vivi = [subprocess.Popen([sys.executable, os.path.abspath(__file__), "--una", n, "--tieni", tieni] + (["--foto", o.foto, "--viste=" + o.viste, "--lato", str(o.lato)] if o.foto else [])) for n in nomi]
    if sum(v.wait() != 0 for v in vivi): sys.exit("qualche forma non è riuscita")
    if not o.solo:
        forme = {n: pickle.load(open(os.path.join(tieni, n + ".pkl"), "rb")) for n in FORME}; scrivi_glb(USCITA, forme); print("scritto", os.path.normpath(USCITA), os.path.getsize(USCITA) // 1024, "KB")


if __name__ == "__main__":
    main()
