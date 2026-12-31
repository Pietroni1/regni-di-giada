#!/usr/bin/env python3
"""La polena dell'ammiraglia sopra la porta dell'Approdo delle Nebbie (godot/script/villaggio_drago.gd): un drago di legno e rame con le fauci aperte. Fra i denti gli hanno messo la lanterna, e da allora
chi arriva sa dov'è la riva.

    python3 tools/effetti/polena.py                               scrive godot/modelli/polena.glb (poi tools/banco/importa.sh)
    … --solo testa --foto CARTELLA [--viste=0:-12,40:-8]          l'anteprima, senza scrivere niente

A grandezza vera: tre metri dalla nuca al naso, y in alto, il muso verso +z, l'origine dove si attacca al collo. Quattro forme, perché ognuna prende la sua materia (Cantiere.scolpito): `testa`, `avorio`
(denti e corna), `criniera`, `rotta` (la polena vecchia dell'altarino: un corno solo, qualche dente, consumata). Dei colori conta R, quanta luce arriva.
"""
import argparse, os, pickle, subprocess, sys, time
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from scolpisci import V, capsula, catena, curva, ellissoide, giro, scrivi_glb  # noqa: E402
from statue import Pezzi, consuma, foto, specchia  # noqa: E402
from rada import scolpisci_fine  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "polena.glb")
OCCHIO = (0.50, 0.53, 0.98)                  # dove sta l'occhio di vetro (lo mette villaggio_drago.gd)
LANTERNA = (0.0, -0.62, 1.86)                # … e la lanterna


def _sopra(p, q, s):
    """Il cranio e la mascella di sopra."""
    s.piu(ellissoide(p, (0, 0.24, 0.16), (0.68, 0.58, 0.80)))
    s.piu(capsula(p, V(0, -0.38, -0.95), V(0, 0.02, -0.05), 0.62, 0.62), 0.12)                                                  # l'attacco del collo
    s.piu(ellissoide(q, (0.50, -0.05, 0.36), (0.28, 0.42, 0.50)), 0.10)                                                         # le ganasce
    s.piu(catena(p, *curva([(0, 0.24, 0.55), (0, 0.18, 1.20), (0, 0.17, 1.85), (0, 0.20, 2.22)], [0.60, 0.50, 0.46, 0.46], 4), schiaccia=(1.0, 1.45, 1.0)), 0.10)      # il muso, lungo e piatto
    s.piu(catena(p, *curva([(0, 0.62, 0.60), (0, 0.50, 1.10), (0, 0.44, 1.70), (0, 0.50, 2.16)], [0.15, 0.13, 0.12, 0.14], 4)), 0.09)                                  # il dorso del naso
    s.piu(ellissoide(p, (0, 0.34, 2.34), (0.46, 0.24, 0.28)), 0.07)
    s.piu(ellissoide(q, (0.30, 0.34, 2.46), (0.21, 0.145, 0.19)), 0.07); s.meno(ellissoide(q, (0.33, 0.27, 2.62), (0.10, 0.055, 0.13), giro(2, -24)), 0.025)              # le froge: due tagli sotto l'ala del naso
    s.piu(catena(p, *curva([(0, 0.50, 2.10), (0, 0.60, 2.36), (0, 0.44, 2.58)], [0.13, 0.15, 0.10], 4)), 0.06)                                                          # la punta del naso
    s.piu(catena(q, *curva([(0.47, 0.40, 2.30), (0.60, 0.54, 2.06), (0.62, 0.74, 1.80)], [0.09, 0.07, 0.02], 4)), 0.03)                                                 # la fiamma dietro la frogia
    for z in (1.12, 1.38, 1.62, 1.86): s.piu(catena(q, [(0.0, 0.60 - 0.05 * z, z), (0.24, 0.53 - 0.05 * z, z - 0.10), (0.45, 0.28, z - 0.22)], [0.070, 0.062, 0.030]), 0.035)      # il naso arricciato
    # il labbro: sale dove il muso si arriccia, sopra i denti lunghi
    s.piu(catena(q, *curva([(0.0, 0.06, 2.62), (0.26, 0.05, 2.54), (0.45, 0.10, 2.22), (0.50, 0.17, 1.80), (0.52, 0.02, 1.30), (0.62, -0.16, 0.82), (0.74, -0.10, 0.50)], [0.105, 0.105, 0.105, 0.095, 0.095, 0.10, 0.06], 5)), 0.045)
    s.meno(ellissoide(p, (0, -0.20, 1.55), (0.34, 0.24, 1.00)), 0.05)                                                           # il palato
    # le orbite, e sopra il sopracciglio che si alza all'indietro come una fiamma
    s.piu(ellissoide(q, (0.50, 0.52, 0.80), (0.30, 0.28, 0.30)), 0.10); s.meno(ellissoide(q, (0.52, 0.53, 1.08), (0.27, 0.185, 0.22), giro(1, 24)), 0.03)
    s.piu(catena(q, *curva([(0.10, 0.58, 1.34), (0.32, 0.74, 1.20), (0.66, 0.90, 0.92), (0.98, 1.10, 0.48), (1.14, 1.50, 0.16)], [0.12, 0.17, 0.18, 0.13, 0.02], 5)), 0.045)
    s.piu(catena(q, *curva([(0.70, 0.62, 0.72), (1.00, 0.70, 0.34), (1.28, 0.94, 0.02)], [0.13, 0.10, 0.015], 5)), 0.04)
    s.piu(catena(q, *curva([(0.28, 0.36, 1.30), (0.54, 0.30, 1.20), (0.78, 0.40, 0.92)], [0.06, 0.08, 0.05], 4)), 0.04)          # la palpebra di sotto
    s.piu(catena(p, *curva([(0, 0.80, 0.55), (0, 0.92, 0.12), (0, 0.80, -0.42)], [0.13, 0.17, 0.12], 4)), 0.08)                 # la cresta


def _sotto(p, q, s):
    """La mandibola, spalancata."""
    s.piu(catena(q, *curva([(0.52, -0.18, 0.22), (0.50, -0.66, 0.72), (0.42, -1.05, 1.32), (0.24, -1.30, 1.82), (0.0, -1.36, 1.98)], [0.25, 0.21, 0.18, 0.175, 0.18], 5)), 0.06)
    s.piu(ellissoide(p, (0, -0.86, 1.02), (0.42, 0.11, 0.86), giro(0, 34)), 0.06)
    s.piu(ellissoide(p, (0, -1.42, 1.86), (0.25, 0.17, 0.22)), 0.06)
    s.piu(catena(p, *curva([(0, -0.62, 0.70), (0, -0.98, 1.22), (0, -1.14, 1.72), (0, -1.12, 2.10), (0, -0.92, 2.34)], [0.20, 0.19, 0.16, 0.11, 0.03], 5), schiaccia=(0.8, 1.5, 1.0)), 0.03)     # la lingua, che esce


def _testa(p):
    q = specchia(p); s = Pezzi(); _sopra(p, q, s); _sotto(p, q, s)
    s.piu(catena(q, *curva([(0.66, -0.30, 0.30), (0.96, -0.36, 0.02), (1.20, -0.20, -0.26)], [0.15, 0.10, 0.015], 5)), 0.05)       # la pinna sotto l'orecchio
    return s


def _buche(p):
    """Quanto un punto sta dentro le orbite, le froge e la gola (0 fuori, 1 in fondo): lì non arriva luce, e da lontano devono essere buchi neri."""
    q = specchia(p); o = ellissoide(q, (0.52, 0.53, 1.06), (0.27, 0.175, 0.24), giro(1, 24)); n = ellissoide(q, (0.33, 0.27, 2.62), (0.10, 0.055, 0.14), giro(2, -24)); g = ellissoide(p, (0, -0.42, 0.95), (0.40, 0.44, 1.05))
    return np.clip(np.maximum.reduce([-o / 0.05, -n / 0.03, -g / 0.12]), 0, 1)


def testa():
    p, n, c, fac = scolpisci_fine(lambda p: _testa(p).fine(), (-1.40, -1.75, -1.75), (1.40, 1.60, 2.90), 0.042, triangoli=3800, luce=(0.09, 0.24, 0.50))
    c[:, 0] *= 1.0 - 0.90 * _buche(p); return p, n, c, fac


def _dente(q, s, a, b, r):
    """Un dente appena curvo, dalla gengiva `a` alla punta `b`."""
    a, b = V(*a), V(*b); m = (a + b) / 2 + V(0, 0, 0.05 * np.linalg.norm(b - a)); s.piu(catena(q, [tuple(a), tuple(m), tuple(b)], [r, r * 0.74, r * 0.10]), 0.0)


def _avorio(p):
    q = specchia(p); s = Pezzi()
    for z, x, l, r in ((2.44, 0.12, 0.20, 0.058), (2.40, 0.27, 0.24, 0.064), (2.18, 0.44, 0.62, 0.115), (1.90, 0.47, 0.26, 0.070), (1.68, 0.48, 0.30, 0.075), (1.44, 0.49, 0.28, 0.072), (1.20, 0.51, 0.24, 0.066), (0.98, 0.54, 0.20, 0.060)):
        y = 0.02 if z > 2.0 else 0.06 - 0.16 * max(0.0, 1.5 - z); _dente(q, s, (x, y, z), (x * 0.96, y - l, z + 0.02), r)
    for t, l, r in ((0.98, 0.17, 0.052), (0.80, 0.52, 0.100), (0.62, 0.22, 0.062), (0.46, 0.24, 0.064), (0.30, 0.20, 0.058)):
        c = curva([(0.50, -0.66, 0.72), (0.42, -1.05, 1.32), (0.24, -1.30, 1.82), (0.0, -1.36, 1.98)], [1, 1, 1, 1], 10)[0]; a = V(*c[int(t * (len(c) - 1))]); a = a + V(-0.02 if t < 0.95 else 0.09, 0.12, 0.0); _dente(q, s, a, a + V(0.0, l * 0.92, l * 0.40), r)
    # le corna: vanno indietro, poi tornano su, con un ramo
    s.piu(catena(q, *curva([(0.34, 0.66, 0.16), (0.48, 1.10, -0.10), (0.66, 1.46, -0.52), (0.98, 1.86, -0.78), (1.20, 2.30, -0.72)], [0.19, 0.155, 0.125, 0.085, 0.012], 6)), 0.0)
    s.piu(catena(q, *curva([(0.62, 1.38, -0.42), (0.98, 1.48, -0.30), (1.28, 1.76, -0.16)], [0.10, 0.075, 0.012], 5)), 0.04)
    for t in (0.10, 0.22, 0.34): c = curva([(0.34, 0.66, 0.16), (0.48, 1.10, -0.10), (0.66, 1.46, -0.52)], [1, 1, 1], 10)[0]; a = c[int(t * 2 * (len(c) - 1))]; s.piu(ellissoide(q, a, (0.205 - 0.12 * t, 0.045, 0.205 - 0.12 * t), giro(0, -32)), 0.03)       # gli anelli alla radice
    return s


def avorio(): return scolpisci_fine(lambda p: _avorio(p).fine(), (-1.40, -1.60, -1.00), (1.40, 2.45, 2.70), 0.036, triangoli=1700, luce=(0.05, 0.12, 0.25))


def _ciocca(q, s, punti, raggi, k=0.0):
    """Una ciocca intagliata: piatta, col filo in mezzo."""
    c, r = curva(punti, raggi, 6); s.piu(catena(q, c, r), k)


def _criniera(p):
    """Onde di legno attorno alla testa: viste da davanti fanno una raggiera, di fianco corrono via col vento."""
    q = specchia(p); s = Pezzi()
    for a, l, r, z in ((-1.18, 1.30, 0.17, -0.10), (-0.72, 1.55, 0.19, -0.02), (-0.28, 1.72, 0.20, -0.12), (0.16, 1.74, 0.20, -0.22), (0.58, 1.70, 0.19, -0.32), (0.98, 1.60, 0.18, -0.40), (1.36, 1.46, 0.17, -0.50)):
        x, y = np.cos(a), np.sin(a); t = V(-y, x, 0) * 0.20
        _ciocca(q, s, [(0.44 * x, 0.05 + 0.44 * y, z + 0.20), tuple(V(0.86 * x, 0.05 + 0.86 * y, z - 0.10) - t * 0.7), tuple(V(l * 0.80 * x, 0.05 + l * 0.80 * y, z - 0.62) + t * 0.2), tuple(V(l * x, 0.05 + l * y, z - 1.02) + t * 1.8)], [r, r * 1.06, r * 0.72, 0.015])
        _ciocca(q, s, [(0.40 * x, 0.05 + 0.40 * y, z - 0.10), tuple(V(0.74 * x, 0.05 + 0.74 * y, z - 0.52) + t * 0.8), tuple(V(l * 0.72 * x, 0.05 + l * 0.72 * y, z - 1.16) + t * 1.7)], [r * 0.9, r * 0.86, 0.015])
    # la barba sotto il mento e lungo la mandibola
    for x, z, l, r in ((0.0, 1.72, 1.02, 0.15), (0.20, 1.50, 0.84, 0.13), (0.36, 1.14, 0.70, 0.13), (0.46, 0.74, 0.62, 0.13)):
        y = -1.44 if z > 1.6 else -1.38 + 0.62 * (1.5 - z); _ciocca(q, s, [(x, y + 0.10, z), (x * 1.15, y - l * 0.42, z + 0.04), (x * 1.28 + 0.02, y - l * 0.80, z - 0.14), (x * 1.2, y - l, z - 0.40)], [r, r * 0.92, r * 0.56, 0.012])
    return s


def criniera(): return scolpisci_fine(lambda p: _criniera(p).fine(), (-2.05, -2.70, -2.00), (2.05, 2.05, 2.05), 0.044, triangoli=2300, luce=(0.10, 0.26, 0.52))


def _rotta(p):
    q = specchia(p); s = Pezzi(); _sopra(p, q, s); _sotto(p, q, s)
    s.piu(catena(q, *curva([(0.66, -0.30, 0.30), (0.96, -0.36, 0.02), (1.20, -0.20, -0.26)], [0.15, 0.10, 0.015], 5)), 0.05)
    s.piu(catena(p, *curva([(0.34, 0.66, 0.16), (0.48, 1.10, -0.10), (0.66, 1.46, -0.52), (0.98, 1.86, -0.78)], [0.19, 0.155, 0.125, 0.03], 6)), 0.03); s.piu(catena(p, [(-0.34, 0.66, 0.16), (-0.44, 0.96, -0.04)], [0.19, 0.16]), 0.03)       # un corno c'è, l'altro è un moncone
    for z, x, l, r in ((2.40, 0.27, 0.20, 0.064), (2.18, 0.44, 0.50, 0.115), (1.68, 0.48, 0.24, 0.075), (1.20, 0.51, 0.20, 0.066)): _dente(p if z < 2.0 else q, s, (x, 0.04, z), (x, 0.04 - l, z + 0.02), r)
    _dente(q, s, (0.30, -1.10, 1.62), (0.29, -0.66, 1.80), 0.105)
    s.d = consuma(s.d, p, 0.05, 2.2, 4, 0.10); return s


def _uno_solo(p, n, c, fac):
    """Il pezzo più grande e basta: consumando il legno restano briciole che galleggiano."""
    fac = np.asarray(fac); di = np.arange(len(p))
    while True:
        m = di[fac].min(1); nuovo = di.copy()
        for k in range(3): np.minimum.at(nuovo, fac[:, k], m)
        if (nuovo == di).all(): break
        di = nuovo
    v, quanti = np.unique(di, return_counts=True); si = di == v[quanti.argmax()]; nome = np.cumsum(si) - 1
    return p[si], n[si], c[si], nome[fac[si[fac].all(1)]]


def rotta():
    p, n, c, fac = scolpisci_fine(lambda p: _rotta(p).fine(), (-1.40, -1.75, -1.75), (1.40, 2.10, 2.90), 0.055, triangoli=2000, luce=(0.09, 0.24, 0.50))
    c[:, 0] *= 1.0 - 0.90 * _buche(p); return _uno_solo(p, n, c, fac)


FORME = {"testa": testa, "avorio": avorio, "criniera": criniera, "rotta": rotta}


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--viste", default="0:-12,40:-8,90:0"); a.add_argument("--lato", type=int, default=420); a.add_argument("--una", default=""); a.add_argument("--tieni", default="")
    o = a.parse_args(); tieni = o.tieni or os.path.join(os.path.expanduser("~"), ".cache", "regni", "polena"); os.makedirs(tieni, exist_ok=True)
    if o.una:
        t0 = time.time(); forma = FORME[o.una](); pickle.dump(forma, open(os.path.join(tieni, o.una + ".pkl"), "wb")); p = forma[0]
        print("%-10s %6d vertici %6d triangoli  da %s a %s  %4.0f s" % (o.una, len(p), len(forma[3]), np.round(p.min(0), 2).tolist(), np.round(p.max(0), 2).tolist(), time.time() - t0), flush=True)
        if o.foto: foto(o.foto, o.una, forma, lato=o.lato, viste=tuple(tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")))
        return
    nomi = [n for n in o.solo.split(",") if n] or list(FORME)
    vivi = [subprocess.Popen([sys.executable, os.path.abspath(__file__), "--una", n, "--tieni", tieni] + (["--foto", o.foto, "--viste=" + o.viste, "--lato", str(o.lato)] if o.foto else [])) for n in nomi]
    if sum(v.wait() != 0 for v in vivi): sys.exit("qualche forma non è riuscita")
    if o.foto and len(nomi) > 1:                                                       # l'anteprima di tutta la testa montata
        ff = [pickle.load(open(os.path.join(tieni, n + ".pkl"), "rb")) for n in ("testa", "avorio", "criniera")]; k = np.cumsum([0] + [len(f[0]) for f in ff]); insieme = tuple(np.concatenate([f[j] for f in ff]) for j in range(3)) + (np.concatenate([f[3] + k[i] for i, f in enumerate(ff)]),)
        foto(o.foto, "insieme", insieme, lato=o.lato, viste=tuple(tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")))
    if not o.solo:
        forme = {n: pickle.load(open(os.path.join(tieni, n + ".pkl"), "rb")) for n in FORME}; scrivi_glb(USCITA, forme); print("scritto", os.path.normpath(USCITA), os.path.getsize(USCITA) // 1024, "KB")


if __name__ == "__main__":
    main()
