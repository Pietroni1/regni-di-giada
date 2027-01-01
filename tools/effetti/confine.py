#!/usr/bin/env python3
"""Le cose dei tre incontri prima del 30 (note/incontri.md; godot/script/incontri_confine.gd), scolpite: godot/modelli/confine.glb.

    python3 tools/effetti/confine.py [--solo spauracchio_testa_1 --foto CARTELLA --viste=0:6,40:10 --dist 1.2]

Gli spauracchi: la croce di pali, la giacca strappata (la stessa formula di quello che sta nei campi, oggetti.py) e sei teste di sacco con la faccia dipinta: il nonno coi baffi, la zia col fazzoletto, il
bambino, lo zio arrabbiato, la nonna, e una lasciata a metà. Ogni testa è a parte: si gira, prende una raffica, si stacca. Poi le cose del campo (covoni, rastrelliere, i fasci di bambù dietro cui stanno gli
arcieri), i tre cocci col viso (le facce sono quelle che il Generale porta sulla schiena, capo_generale.py) e il campanello dei lacci. Attrezzi e materie di borgo.py; metri veri, y in alto, davanti verso +z."""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
import oggetti as O  # noqa: E402
from borgo import ARGILLA, LACCA, LEGNO, ORO, PAGLIA, PIETRA, STOFFA, TAVOLA, Mucchio, al_vento, asse, corda, pietra, principale, scolpito, telo, tornito, tronco, unisci  # noqa: E402
from fantoccio import _faccia, _sacco, anello, fili, segno  # noqa: E402
from scolpisci import V, ellissoide, fondi  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "../../godot/modelli/confine.glb")
DATI = os.path.join(QUI, "../../godot/dati/confine.json")
ROSSO, BIANCO, SACCO, INDACO, CHINA = 0.0, 0.25, 0.5, 0.75, 1.0          # le cinque stoffe (i colori li dà incontri_confine.gd)


# ------------------------------------------------------------------ lo spauracchio
def croce():
    M = Mucchio(); rng = np.random.default_rng(97)
    M += tronco([(0.03, -0.40, 0.0), (0.0, 0.45, 0.02), (-0.02, 1.25, -0.02), (0.0, 1.95, 0.0), (0.0, 2.24, 0.0)], [0.058, 0.052, 0.047, 0.042, 0.034], 21, 9, 0.24, 0.12, ("niente", "punta"))
    M += tronco(O.SPAVENTA_BRACCIA, [0.030, 0.036, 0.038, 0.036, 0.030], 22, 8, 0.24, 0.12, ("taglio", "taglio"))
    M += anello((0.0, 1.915, 0.0), 0.062, 0.011, 23, 4, a=0.6)
    M += anello((0.0, 1.385, 0.0), 0.196, 0.0135, 24, 2, schiaccia=(1.18, 0.78), a=0.55)                                                          # la cinta di corda, col capo che pende
    M += corda([(0.035, 1.39, 0.165), (0.050, 1.33, 0.185), (0.060, 1.20, 0.195), (0.052, 1.04, 0.205)], 0.0125, 25, 6, 0.08, PAGLIA, 0.55)
    for c, d, n, l, ap, r in (((-0.74, 1.79, 0.01), (-1, -0.35, 0.1), 40, 0.27, 0.28, (0.02, 0.06, 0.05)), ((0.74, 1.95, 0.02), (1, -0.25, 0.1), 38, 0.25, 0.28, (0.02, 0.06, 0.05)),
                              ((0.0, 2.02, 0.05), (0, 0.15, 1), 26, 0.17, 0.5, (0.06, 0.02, 0.02)), ((0.16, 1.17, 0.18), (0.12, -0.75, 0.75), 30, 0.19, 0.24, (0.03, 0.03, 0.02)),
                              ((-0.13, 1.56, -0.13), (-0.10, -0.75, -0.75), 24, 0.17, 0.24, (0.03, 0.03, 0.02)), ((0.0, 0.96, 0.02), (0.1, -1, 0.2), 54, 0.30, 0.30, (0.17, 0.05, 0.12))):
        M += fili(c, d, n, l, ap, 300 + n, 0.012, r, 0.55)
    for k, g in enumerate((20, 95, 170, 240, 310)):                                                                                              # i sassi che lo tengono su
        t = np.sort(rng.uniform(0, 2 * np.pi, 9) * 0.35 + np.linspace(0, 2 * np.pi, 10)[:-1]); r = rng.uniform(0.10, 0.15) * rng.uniform(0.85, 1.12, 9); q = V(np.cos(np.radians(g)), 0, np.sin(np.radians(g))) * rng.uniform(0.17, 0.24)
        M += pietra(np.stack([np.cos(t) * r * 1.15, np.sin(t) * r], 1), rng.uniform(0.10, 0.16), 0.035, 30 + k, PIETRA, rng.uniform(0.1, 0.6), 0.02, 0.0).posa(q + V(0, 0.07, 0), (rng.uniform(-9, 9), rng.uniform(0, 360), rng.uniform(-9, 9)))
    return M.finisci(0.03, parla="croce", lungo=3.0)


def veste():
    """La giacca infilata sulla croce: la tinta è di chi la portava."""
    f = lambda p: (O.giacca_strappata(p), {"m": np.full(len(p), STOFFA), "a": np.full(len(p), INDACO)})
    M = Mucchio(); M += scolpito(f, (-0.82, 0.66, -0.38), (0.82, 2.12, 0.38), 0.0105, 6200, luce=(0.012, 0.035, 0.10), largo=0.05, intera=120, seme=40)
    return M.finisci(0.03, terra=False, parla="veste", lungo=3.0)


def cappello():
    """Il cappello di paglia dei campi: largo, a punta, con la falda mangiata. L'origine è dove poggia sulla testa."""
    a = np.linspace(0, 2 * np.pi, 40); onda = lambda g, y: 0.007 * np.cos(3 * g + 1) + 0.004 * np.sin(g * 31) * np.clip((0.12 - y) / 0.15, 0, 1)
    M = Mucchio(); M += tornito([(0.395, -0.050), (0.402, -0.044), (0.300, 0.022), (0.200, 0.085), (0.100, 0.150), (0.030, 0.198), (0.0, 0.206)], 36, 50, PAGLIA, [0.55, 0.4, 0.15, 0.35, 0.1, 0.4, 0.7], 0.004, onda=onda)
    sotto = tornito([(0.0, 0.180), (0.095, 0.130), (0.195, 0.066), (0.295, 0.004), (0.390, -0.056)], 28, 51, PAGLIA, [0.9, 0.9, 0.9, 0.85, 0.8], 0.004, onda=onda, k=0.55); sotto.f = sotto.f[:, ::-1]; M += sotto          # si vede da sotto, ed è più scuro
    for r, y in ((0.345, -0.010), (0.248, 0.052), (0.150, 0.115)):                                                                               # i giri di cucitura
        M += corda(np.stack([np.sin(a) * r, np.full(40, y + 0.006), np.cos(a) * r], 1), 0.0045, 52, 4, 0.16, STOFFA, CHINA)
    for k, g in enumerate((0.5, 1.5, 2.9, 4.0, 5.3)):
        M += fili((np.sin(g) * 0.385, -0.048, np.cos(g) * 0.385), (np.sin(g), -0.35, np.cos(g)), 9, 0.13, 0.25, 54 + k, 0.011, (0.05, 0.006, 0.05), 0.4)
    M += fili((0.0, 0.195, 0.0), (0.1, 1, -0.1), 14, 0.12, 0.35, 60, 0.011, (0.02, 0.01, 0.02), 0.3)
    return M.finisci(0.02, terra=False, parla="cappello", lungo=2.0)


def _cerchio(x, y, r, s=0.0, stira=1.0):
    return [(x + np.sin(g) * r * (1 + 0.06 * np.sin(3 * g + s)), y + np.cos(g) * r * stira) for g in np.linspace(0.3, 2 * np.pi + 0.15, 13)]


def _due(punti, largo, colore=CHINA, seme=0):
    """La stessa pennellata di qua e di là del naso (la mano non le fa mai uguali)."""
    return [segno(punti, largo, colore, seme), segno([(-x * 0.985 + 0.002, y + 0.002) for x, y in punti], largo * 1.05, colore, seme + 500)]


def _davanti(x, y, fuori=0.0):
    p, n = _faccia(np.array([x], float), np.array([y], float)); return p[0] + n[0] * fuori


def _fazzoletto(taglio, colore, seme, spesso=0.010, passo=0.011):
    """Una stoffa tirata sul sacco, aperta davanti dove c'è la faccia: `taglio(x, y)` è negativo dove la pelle resta scoperta."""
    def f(p):
        x, y, z = p.T; d = np.abs(_sacco(p) - 0.006 - 0.004 * np.sin(x * 46 + 5 * y) * liscio(0.05, 0.2, np.abs(x))) - spesso; via = np.where(z > 0, -taglio(x, y), -9.0)
        return np.maximum(np.maximum(d, via), 0.075 - y), {"m": np.full(len(p), STOFFA), "a": np.full(len(p), colore)}
    return scolpito(f, (-0.25, 0.04, -0.24), (0.25, 0.45, 0.25), passo, 1500, luce=(0.012, 0.03, 0.08), seme=seme)


def _testa(k, segni, altro=()):
    M = Mucchio(); M += scolpito(lambda p: (_sacco(p), {"m": np.full(len(p), STOFFA), "a": np.full(len(p), SACCO)}), (-0.24, -0.07, -0.24), (0.24, 0.43, 0.24), 0.013, 1700, luce=(0.012, 0.03, 0.08), seme=500 + k)
    M += anello((0, 0.030, 0), 0.080, 0.011, 501 + k, 3, a=0.6); M += fili((0, -0.02, 0), (0, -1, 0.1), 22, 0.15, 0.4, 510 + k, 0.011, (0.05, 0.01, 0.05), 0.2)
    for s in segni:
        M += s
    M.conta("faccia")
    for a in altro:
        M += a
    return M.finisci(0.02, terra=False, parla="testa_%d" % k, lungo=2.0)


def nonno():
    s = _due([(-0.104, 0.222), (-0.070, 0.250), (-0.034, 0.226)], 0.017, seme=1) + _due([(-0.128, 0.268), (-0.085, 0.302), (-0.028, 0.284)], 0.026, seme=2)          # gli occhi che ridono, le sopracciglia
    s += _due([(-0.118, 0.238), (-0.142, 0.252)], 0.007, seme=3) + _due([(-0.118, 0.222), (-0.145, 0.220)], 0.007, seme=4)
    s += [segno([(-0.070, 0.326), (0.0, 0.334), (0.070, 0.326)], 0.008, CHINA, 5), segno([(-0.052, 0.347), (0.0, 0.354), (0.052, 0.347)], 0.007, CHINA, 6)]
    s += [segno([(0.0, 0.238), (0.020, 0.198), (0.0, 0.184), (-0.018, 0.192)], 0.013, CHINA, 7), segno([(-0.040, 0.104), (0.0, 0.092), (0.040, 0.104)], 0.013, CHINA, 8)]
    s += _due([(-0.008, 0.166), (-0.055, 0.168), (-0.100, 0.136), (-0.122, 0.092)], 0.026, seme=9)
    baffi = []          # e i baffi veri, di crine nero, che spuntano dal dipinto
    for l in (-1, 1):
        for x, q in ((0.030, 20), (0.072, 18), (0.104, 14)):
            b = fili(_davanti(l * x, 0.160 - 0.25 * (x - 0.03), 0.004), (l * 0.85, -0.55, 0.42), q, 0.17, 0.16, 600 + q + 40 * (l > 0), 0.0075, (0.016, 0.010, 0.004), 0.95)
            b.m[:] = STOFFA; b.a[:] = CHINA; baffi.append(b)
    b = fili(_davanti(0.0, 0.062, 0.0), (0, -1, 0.5), 20, 0.15, 0.14, 640, 0.0075, (0.020, 0.006, 0.006), 0.3); b.m[:] = STOFFA; b.a[:] = BIANCO
    return _testa(1, s, baffi + [b])


def zia():
    s = _due([(-0.106, 0.232), (-0.070, 0.212), (-0.034, 0.230)], 0.014, seme=11) + _due([(-0.108, 0.286), (-0.070, 0.304), (-0.032, 0.290)], 0.010, seme=12)
    for k, (a, b) in enumerate((((-0.104, 0.230), (-0.122, 0.214)), ((-0.088, 0.220), (-0.098, 0.200)), ((-0.068, 0.212), (-0.070, 0.192)))):
        s += _due([a, b], 0.0075, seme=13 + k)
    s += [segno([(-0.008, 0.196), (0.003, 0.185), (0.014, 0.195)], 0.009, CHINA, 17)]
    s += _due(_cerchio(-0.103, 0.158, 0.011), 0.022, ROSSO, 18)
    s += [segno([(-0.036, 0.122), (-0.014, 0.137), (0.0, 0.128), (0.014, 0.137), (0.036, 0.122)], 0.016, ROSSO, 20), segno([(-0.032, 0.119), (0.0, 0.101), (0.032, 0.119)], 0.019, ROSSO, 21), segno([(-0.040, 0.120), (0.0, 0.116), (0.040, 0.120)], 0.005, CHINA, 22)]
    s += [segno([(0.064, 0.108), (0.068, 0.106)], 0.013, CHINA, 23)] + _due([(-0.004, 0.338), (-0.066, 0.318), (-0.128, 0.256)], 0.034, CHINA, 24)          # il neo, i capelli divisi in mezzo
    faz = _fazzoletto(lambda x, y: np.hypot(x / 0.145, (y - 0.205) / 0.128) - 1 + np.where(y < 0.16, 0.10, 0.0), INDACO, 700)
    pois = []
    rng = np.random.default_rng(8)
    for k in range(13):
        x = rng.uniform(-0.15, 0.15); y = 0.352 + rng.uniform(-0.01, 0.035) - 0.55 * max(0, abs(x) - 0.07); pois.append(segno([(x - 0.002, y), (x + 0.004, y)], 0.016, BIANCO, 30 + k).posa((0, 0.012, 0.015)))
    nodo = [tornito([(0.0, -0.022), (0.026, -0.012), (0.030, 0.006), (0.0, 0.022)], 9, 701, STOFFA, INDACO, 0.1).posa((0.0, 0.052, 0.128), (70, 0, 0))]
    for l, g in ((-1, 26), (1, -30)):
        t = np.linspace(0, 1, 6)[:, None]; u = np.linspace(-0.5, 0.5, 3)[None]; X = u * (0.030 + 0.050 * t); Y = -t * 0.17; Z = 0.030 * np.sin(np.pi * t * 0.8)
        nodo.append(al_vento(telo(np.stack([X, np.broadcast_to(Y, X.shape), np.broadcast_to(Z, X.shape)], -1), 702 + l, 0.004, STOFFA, INDACO).posa((l * 0.012, 0.050, 0.140), (-8, 0, g))))
    return _testa(2, s, [faz] + pois + nodo)


def bambino():
    s = _due(_cerchio(-0.066, 0.232, 0.036), 0.012, seme=40) + _due([(-0.068, 0.236), (-0.058, 0.226), (-0.066, 0.222)], 0.030, seme=41) + _due([(-0.056, 0.244), (-0.053, 0.243)], 0.011, BIANCO, 42)
    s += _due([(-0.096, 0.300), (-0.068, 0.309), (-0.042, 0.300)], 0.012, seme=43) + _due([(-0.008, 0.190), (-0.005, 0.188)], 0.010, seme=44)
    s += [segno([(-0.084, 0.152), (-0.056, 0.104), (0.0, 0.080), (0.056, 0.104), (0.084, 0.152)], 0.014, CHINA, 45), segno([(-0.084, 0.152), (0.0, 0.143), (0.084, 0.152)], 0.011, CHINA, 46)]
    s += [segno([(-0.040, 0.104), (0.0, 0.098), (0.040, 0.104)], 0.022, ROSSO, 47), segno([(0.016, 0.139), (0.016, 0.124)], 0.024, BIANCO, 48), segno([(0.003, 0.140), (0.004, 0.122), (0.028, 0.121), (0.030, 0.140)], 0.006, CHINA, 49)]          # un dente solo: l'altro gli è caduto
    s += _due(_cerchio(-0.126, 0.176, 0.012), 0.018, ROSSO, 50)
    for k, (x, y) in enumerate(((-0.100, 0.196), (-0.112, 0.206), (-0.092, 0.184))):
        s += _due([(x, y), (x + 0.002, y)], 0.006, seme=51 + k)
    c = fili((0.0, 0.392, -0.02), (0.0, 1, -0.15), 40, 0.17, 0.22, 740, 0.008, (0.020, 0.01, 0.020), 0.7); c.m[:] = STOFFA; c.a[:] = CHINA
    f = fili((0.0, 0.345, 0.135), (0.0, -0.75, 0.75), 30, 0.085, 0.16, 742, 0.008, (0.085, 0.006, 0.02), 0.2); f.m[:] = STOFFA; f.a[:] = CHINA          # il ciuffo legato col filo rosso, e la frangia
    return _testa(3, s, [c, f, anello((0.0, 0.412, -0.022), 0.024, 0.008, 741, 3, m=STOFFA, a=ROSSO)])


def zio():
    s = _due(_cerchio(-0.066, 0.226, 0.030), 0.012, seme=60) + _due([(-0.056, 0.224), (-0.053, 0.222)], 0.015, seme=61) + _due([(-0.146, 0.306), (-0.088, 0.296), (-0.020, 0.254)], 0.032, seme=62)
    s += [segno([(-0.010, 0.264), (-0.013, 0.292)], 0.008, CHINA, 63), segno([(0.011, 0.264), (0.014, 0.290)], 0.008, CHINA, 64), segno([(-0.004, 0.238), (0.026, 0.190), (0.0, 0.174), (-0.026, 0.186)], 0.015, CHINA, 65)]
    s += [segno([(-0.084, 0.092), (-0.064, 0.140), (0.0, 0.148), (0.064, 0.140), (0.084, 0.092)], 0.015, CHINA, 66), segno([(-0.084, 0.092), (0.0, 0.082), (0.084, 0.092)], 0.013, CHINA, 67), segno([(-0.070, 0.114), (0.0, 0.114), (0.070, 0.114)], 0.006, CHINA, 68)]
    s += [segno([(x, 0.140 - 0.10 * abs(x)), (x, 0.088)], 0.0055, CHINA, 70 + k) for k, x in enumerate((-0.048, -0.024, 0.0, 0.024, 0.048))]
    s += [segno([(0.096, 0.222), (0.124, 0.150)], 0.010, ROSSO, 76)] + [segno([(x - 0.012, y - 0.003), (x + 0.012, y + 0.004)], 0.006, ROSSO, 77 + k) for k, (x, y) in enumerate(((0.102, 0.206), (0.111, 0.186), (0.119, 0.166)))]
    rng = np.random.default_rng(3)
    for k in range(16):          # la barba di tre giorni
        x = rng.uniform(-0.12, 0.12); y = 0.066 + 0.75 * max(0.0, abs(x) - 0.05) + rng.uniform(-0.004, 0.012); s.append(segno([(x, y), (x + 0.003, y - 0.010)], 0.005, CHINA, 90 + k))
    g = np.linspace(0, 2 * np.pi, 37); r = lambda g: 1 + 0.02 * np.sin(3 * g); fascia = [corda(np.stack([np.sin(g) * 0.166 * r(g), 0.318 + 0.014 * np.cos(g) + d, np.cos(g) * 0.158 * r(g)], 1), 0.019, 750 + k, 7, 0.045, STOFFA, BIANCO) for k, d in enumerate((0.0, 0.020))]
    for k, (a, b) in enumerate((((0.16, 0.33, 0.03), (0.235, 0.385, 0.06)), ((0.16, 0.33, 0.03), (0.245, 0.315, 0.05)))):
        fascia.append(corda([a, tuple((V(*a) + V(*b)) / 2 + V(0, 0.01, 0)), b], 0.017, 755 + k, 7, 0.045, STOFFA, BIANCO))
    return _testa(4, s, fascia)


def nonna():
    s = _due([(-0.102, 0.226), (-0.068, 0.234), (-0.034, 0.224)], 0.013, seme=100) + _due([(-0.108, 0.208), (-0.070, 0.195), (-0.036, 0.206)], 0.007, seme=101) + _due([(-0.110, 0.194), (-0.070, 0.179), (-0.036, 0.191)], 0.006, seme=102)
    s += _due([(-0.118, 0.232), (-0.146, 0.248)], 0.006, seme=103) + _due([(-0.118, 0.220), (-0.148, 0.218)], 0.006, seme=104) + _due([(-0.076, 0.302), (-0.054, 0.306)], 0.030, seme=105)          # le sopracciglia rasate e ridipinte in cima, come usava
    s += [segno([(-0.076, 0.134), (0.0, 0.098), (0.076, 0.134)], 0.014, CHINA, 106), segno([(-0.018, 0.112), (-0.017, 0.090)], 0.020, BIANCO, 107), segno([(-0.030, 0.110), (-0.028, 0.086), (-0.007, 0.085), (-0.006, 0.106)], 0.006, CHINA, 108)]
    s += _due([(-0.086, 0.148), (-0.102, 0.122), (-0.098, 0.096)], 0.007, seme=109) + [segno([(-0.006, 0.204), (0.008, 0.184), (-0.008, 0.180)], 0.009, CHINA, 110), segno([(-0.050, 0.338), (0.0, 0.343), (0.050, 0.338)], 0.006, CHINA, 111)]
    s += _due(_cerchio(-0.104, 0.160, 0.009), 0.016, ROSSO, 112)
    cap = _fazzoletto(lambda x, y: np.maximum((y - 0.338 + 1.5 * np.maximum(np.abs(x) - 0.03, 0) ** 1.15), np.abs(x) - 0.150), BIANCO, 760, 0.012)
    croc = scolpito(lambda p: (ellissoide(p, (0, 0.425, -0.035), (0.082, 0.058, 0.078)) + 0.005 * np.sin(np.arctan2(p[:, 0], p[:, 2] + 0.035) * 9 + p[:, 1] * 60), {"m": np.full(len(p), STOFFA), "a": np.full(len(p), BIANCO)}), (-0.10, 0.35, -0.13), (0.10, 0.50, 0.06), 0.010, 420, luce=(0.01, 0.03, 0.06), seme=761)
    spillo = [tronco([(-0.20, 0.445, -0.06), (0.0, 0.432, -0.035), (0.19, 0.420, -0.01)], [0.008, 0.009, 0.007], 762, 6, 0.1, 0.0, ("taglio", "taglio")), tornito([(0.0, -0.020), (0.018, -0.008), (0.018, 0.008), (0.0, 0.020)], 8, 763, LACCA, 0.1, 0.0).posa((-0.205, 0.446, -0.061))]
    return _testa(5, s, [cap, croc] + spillo)


def a_meta():
    """Quella che stavano dipingendo: un occhio solo, finito bene. L'altro è appena cominciato, e cola."""
    s = [segno(_cerchio(-0.066, 0.226, 0.038), 0.013, CHINA, 120), segno(_cerchio(-0.064, 0.226, 0.012), 0.020, CHINA, 121), segno([(-0.054, 0.240), (-0.051, 0.239)], 0.011, BIANCO, 122), segno([(-0.124, 0.276), (-0.080, 0.300), (-0.026, 0.282)], 0.021, CHINA, 123)]
    s += [segno([(-0.104, 0.244), (-0.126, 0.258)], 0.008, CHINA, 124), segno([(-0.096, 0.256), (-0.112, 0.274)], 0.008, CHINA, 125), segno([(0.036, 0.244), (0.056, 0.264), (0.082, 0.262), (0.100, 0.240)], 0.014, CHINA, 126)]
    s += [segno([(0.100, 0.242), (0.103, 0.190), (0.101, 0.128)], 0.007, CHINA, 127), segno([(0.064, 0.262), (0.066, 0.222)], 0.005, CHINA, 128), segno([(-0.060, 0.190), (-0.060, 0.150)], 0.005, CHINA, 129)]
    return _testa(0, s, [fili((0, 0.385, 0), (0, 1, 0), 34, 0.17, 0.30, 770, 0.012, (0.05, 0.02, 0.05), 0.5)])


def ceppo():
    """Dove la dipingevano: un ceppo, la ciotola della china, il pennello ancora bagnato di traverso, due cocci di tinta."""
    M = Mucchio(); M += tronco([(0, -0.20, 0), (0.01, 0.30, 0), (0.0, 0.58, 0.0)], [0.36, 0.27, 0.262], 800, 15, 0.14, 0.14, ("niente", "taglio"))
    for k, g in enumerate((30, 110, 200, 290)):
        q = V(np.cos(np.radians(g)), 0, np.sin(np.radians(g))); M += tronco([q * 0.20 + V(0, 0.18, 0), q * 0.36 + V(0, 0.05, 0), q * 0.58 + V(0, -0.10, 0)], [0.10, 0.075, 0.03], 801 + k, 8, 0.14, 0.15, ("niente", "punta"))
    c = V(0.155, 0.575, 0.085); M += [tornito([(0.050, 0.0), (0.075, 0.012), (0.098, 0.055), (0.100, 0.070), (0.090, 0.070), (0.074, 0.040), (0.0, 0.036)], 16, 810, ARGILLA, 0.75, 0.03).posa(c), tornito([(0.082, 0.0), (0.0, 0.002)], 14, 811, STOFFA, CHINA, 0.0).posa(c + V(0, 0.046, 0))]
    M += [tronco([c + V(-0.10, 0.075, 0.03), c + V(0.02, 0.088, -0.01), c + V(0.17, 0.102, -0.055)], [0.009, 0.011, 0.008], 812, 7, 0.07, 0.0, ("niente", "taglio")), tornito([(0.0, 0.0), (0.013, 0.02), (0.016, 0.05), (0.008, 0.070)], 8, 813, STOFFA, CHINA, 0.0).posa(c + V(-0.165, 0.060, 0.048), (0, 0, -62))]
    M += [tornito([(0.030, 0.0), (0.050, 0.020), (0.052, 0.034), (0.045, 0.034), (0.0, 0.022)], 12, 814, ARGILLA, 0.3, 0.05).posa((-0.15, 0.58, 0.12)), tornito([(0.043, 0.0), (0.0, 0.001)], 10, 815, STOFFA, ROSSO, 0.0).posa((-0.15, 0.608, 0.12))]
    M += tronco([(0, 0.55, -0.03), (0, 0.86, -0.03)], [0.030, 0.024], 816, 8, 0.2, 0.08, ("niente", "punta"))          # il piolo su cui è infilata
    return M.finisci(0.03, parla="ceppo", lungo=3.0)


# ------------------------------------------------------------------ il campo
def covone():
    """Un mucchio di paglia di miglio attorno a un palo, legato in cima."""
    M = Mucchio(); righe = lambda g, y: 0.018 * (np.sin(g * 27 + 2.1 * np.sin(g * 3) + y * 2.0) + 0.6 * np.sin(g * 15 + 1.3))
    M += tornito([(0.70, -0.10), (0.78, 0.05), (0.74, 0.40), (0.60, 0.80), (0.42, 1.18), (0.22, 1.48), (0.13, 1.60), (0.19, 1.74), (0.10, 1.80)], 30, 820, PAGLIA, [0.8, 0.4, 0.15, 0.3, 0.1, 0.35, 0.8, 0.2, 0.6], 0.05, onda=righe)
    M += anello((0, 1.60, 0), 0.145, 0.016, 821, 4, a=0.6); M += tronco([(0, 1.5, 0), (0.02, 2.15, 0.01)], [0.035, 0.026], 822, 7, 0.25, 0.1, ("niente", "taglio"))
    M += fili((0, 1.76, 0), (0, 1, 0), 54, 0.34, 0.42, 823, 0.014, (0.10, 0.02, 0.10), 1.0)
    for k in range(18):
        g = 2 * np.pi * k / 18; M += fili((np.sin(g) * 0.76, 0.10, np.cos(g) * 0.76), (np.sin(g) * 0.9, -0.6, np.cos(g) * 0.9), 5, 0.36, 0.25, 830 + k, 0.014, (0.05, 0.06, 0.05), 0.4)
    return M.finisci(0.03, parla="covone", lungo=3.0)


def rastrelliera():
    """Dove asciuga il miglio: un palo lungo su tre forcelle, e i mazzi a cavallo."""
    M = Mucchio(); M += tronco([(-2.15, 1.50, 0.0), (0.0, 1.46, 0.02), (2.15, 1.52, 0.0)], [0.040, 0.045, 0.038], 850, 8, 0.3, 0.12, ("taglio", "taglio"))
    for k, x in enumerate((-1.95, 0.02, 1.95)):
        for l in (-1, 1):
            M += tronco([(x + 0.10 * l, -0.25, l * 0.46), (x, 1.44, l * 0.045), (x - 0.03 * l, 1.78, -l * 0.07)], [0.036, 0.032, 0.026], 852 + 2 * k + (l > 0), 7, 0.3, 0.12, ("niente", "taglio"))
        M += anello((x, 1.48, 0.0), 0.070, 0.011, 860 + k, 4, a=0.6)
    rng = np.random.default_rng(4); x = -1.78
    while x < 1.80:
        if abs(x - 0.02) > 0.12:
            for l in (-1, 1):
                lungo = rng.uniform(0.62, 0.80); apre = rng.uniform(0.15, 0.24); f = tornito([(0.030, 0.0), (0.062, -0.05), (0.060, -0.16), (0.085, -0.40), (0.115, -lungo), (0.05, -lungo - 0.01)], 9, int(x * 90) + 900 + l, PAGLIA, [0.5, 0.2, 0.75, 0.25, 0.1, 0.5], 0.05)
                M += f.posa((x, 1.50, l * 0.045), (-l * np.degrees(apre), 0, rng.uniform(-7, 7)))
                M += fili((x, 1.50 - lungo * 0.97, l * (0.05 + lungo * apre)), (0, -1, l * 0.25), 7, 0.22, 0.28, int(x * 50) + 990 + l, 0.013, (0.07, 0.01, 0.04), 0.3)
        x += rng.uniform(0.185, 0.235)
    return M.finisci(0.03, parla="rastrelliera", lungo=3.0)


def fascina():
    """Il riparo degli arcieri: un fascio di bambù legato in tre giri, appoggiato a una forcella."""
    M = Mucchio(); rng = np.random.default_rng(6); R = borgo.ruota((-17, 0, 0))
    for k, (x, z) in enumerate(((-0.19, 0.0), (-0.065, 0.02), (0.065, 0.02), (0.19, 0.0), (-0.13, -0.11), (0.0, -0.10), (0.13, -0.11))):
        h = rng.uniform(1.16, 1.34); r = rng.uniform(0.052, 0.064); nodi = [(r * 0.9, -0.10)]
        for j in range(5):
            y = h * (j + 1) / 5; nodi += [(r, y - 0.030), (r * 1.10, y - 0.008), (r * 0.94, y + 0.008)] if j < 4 else [(r, y), (r * 0.72, y), (r * 0.70, y - 0.06), (0.0, y - 0.06)]
        M += tornito(nodi, 8, 950 + k, TAVOLA, rng.uniform(0.0, 0.35), 0.02).posa(R @ V(x, 0, z), R)
    for j, y in enumerate((0.24, 0.66, 1.02)):
        M += anello((0, 0, 0), 0.200, 0.012, 960 + j, 3, schiaccia=(1.28, 0.78), a=0.6).posa(R @ V(0, y, -0.045), R)
    M += [tronco([(0.24, -0.15, -0.78), (0.02, 0.95, -0.46)], [0.034, 0.028], 965, 7, 0.25, 0.12, ("niente", "taglio")), tronco([(-0.24, -0.15, -0.78), (-0.02, 0.95, -0.46)], [0.034, 0.028], 966, 7, 0.25, 0.12, ("niente", "taglio"))]
    return M.finisci(0.03, parla="fascina", lungo=3.0)


# ------------------------------------------------------------------ i cocci col viso
VISO = 0.300                                            # quanto è alta la faccia, in metri


def _viso(umore, seme):
    """Un viso staccato da un'armatura d'argilla: un guscio sottile, con gli occhi e la bocca aperti e l'orlo rotto."""
    from capo_generale import _faccia as volto
    def f(p):
        w = p / VISO; x, y, z = w.T; d, buchi = volto(w, umore); g = np.arctan2(x, y); ang = np.stack([np.sin(g) * 2, np.cos(g) * 2, 0 * g + seme], 1)
        orlo = np.hypot(x / 0.385, (y - 0.01) / 0.535) - 1.0 + 0.13 * (rumore(ang, 2.2, seme) - 0.35) + 0.05 * rumore(ang, 9.0, seme + 1); guscio = np.maximum(np.maximum(d, -(d + 0.115)), np.maximum(orlo * 0.38, -0.13 - z))
        guscio = np.maximum(guscio, -buchi); crepa = np.abs(x - 0.13 - 0.35 * (y - 0.2) + 0.05 * np.sin(y * 21) + 0.03 * np.sin(y * 57)) - 0.006 - 0.016 * np.clip((y - 0.12) / 0.4, 0, 1); guscio = np.maximum(guscio, -np.maximum(crepa, 0.10 - y))
        return (guscio + 0.008 * (rumore(w, 13.0, seme + 2) - 0.5)) * VISO * 0.9, {"m": np.full(len(p), PIETRA), "a": np.clip(0.15 + 0.5 * (d < -0.06) + 0.35 * (rumore(w, 5.0, seme + 3) - 0.4), 0, 1)}
    M = Mucchio(); M += scolpito(f, (-0.14, -0.19, -0.06), (0.14, 0.19, 0.14), 0.0048, 3600, luce=(0.006, 0.02, 0.05), largo=0.02, intera=60, seme=seme)
    return M.finisci(0.02, terra=False, parla="viso_" + umore, lungo=2.0)


def campanello():
    """Un campanellino di bronzo a sonaglio, appeso per l'occhiello (l'origine)."""
    M = Mucchio(); r = 0.062; M += tornito([(0.0, -0.022 - 2 * r), (0.022, -0.020 - 1.95 * r), (r * 0.80, -0.022 - 1.60 * r), (r * 1.0, -0.022 - 1.10 * r), (r * 1.06, -0.022 - 1.0 * r), (r * 1.0, -0.022 - 0.90 * r), (r * 0.78, -0.022 - 0.38 * r), (0.020, -0.022), (0.0, -0.020)], 16, 980, ORO, [0.9, 0.7, 0.4, 0.3, 0.1, 0.3, 0.3, 0.5, 0.5], 0.01)
    M += asse((0.006, r * 0.42, r * 1.02), 981, 0.002, 0.0, STOFFA, CHINA).posa((0, -0.030 - 1.62 * r, 0)); t = np.linspace(0, 2 * np.pi, 11); M += corda(np.stack([np.sin(t) * 0.017, np.cos(t) * 0.017 - 0.012, 0 * t], 1), 0.0055, 982, 6, 0.02, ORO, 0.5)
    return M.finisci(0.02, terra=False, parla="campanello", lungo=2.0)


FORME = {"spauracchio_croce": croce, "spauracchio_veste": veste, "spauracchio_cappello": cappello, "spauracchio_testa_1": nonno, "spauracchio_testa_2": zia, "spauracchio_testa_3": bambino, "spauracchio_testa_4": zio,
         "spauracchio_testa_5": nonna, "spauracchio_testa_0": a_meta, "ceppo_pittore": ceppo, "covone": covone, "rastrelliera": rastrelliera, "fascina": fascina, "viso_1": lambda: _viso("sonno", 1), "viso_2": lambda: _viso("riso", 2),
         "viso_3": lambda: _viso("pianto", 3), "campanello": campanello}
borgo.INTERE.update(n for n in FORME if "testa" in n or n in ("campanello", "ceppo_pittore"))

if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
