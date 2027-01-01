#!/usr/bin/env python3
"""Le serpi nello stile antico: teste, mascelle e le cose che portano addosso. Il corpo, che è un tubo che si piega, lo fa il client (godot/script/serpi.gd).

    python3 tools/effetti/creature_serpi.py                                       scrive godot/modelli/creature_serpi.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/creature_serpi.py --solo duna_testa --foto cartella      l'anteprima di quelle dette
    python3 tools/effetti/creature_serpi.py --solo duna_testa --dentro             la rifà dentro il file, senza toccare le altre

Cinque teste, cinque bestie: la vipera cornuta delle dune; lo Sputabraci, tozzo e bruciato, con gli sfiati nelle guance; il cobra con la corona d'ossa come i raggi dell'eclissi; la serpe del
Lago, che è un'anguilla annegata coi denti ad ago; il serpente del santuario, vecchio, legato con la corda di paglia.
Misure in metri, a serpe di taglia 1. Testa: l'origine dove finisce il collo, il davanti verso +z. Mascella: l'origine sulla cerniera.
Materie: la prima è la pelle, la seconda (G = 0) osso e corno, la terza (A = 0) gli occhi e ciò che arde.
"""
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from bottino import _colori, _cordone, _fai, _griglia, _normali, _posa, _tornio  # noqa: E402
from oggetti import _verso, principale  # noqa: E402
from rada import insieme5  # noqa: E402
from scolpisci import V, anello, capsula, catena, curva, ellissoide, giro, scatola  # noqa: E402
from statue import Pezzi, consuma, liscio, rumore, scaglie, specchia  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "creature_serpi.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "creature_serpi.json")
T = 2 * np.pi


def _testa(f, mn, mx, tri=3400, passo=0.0056):
    return _fai(f, mn, mx, passo, tri, luce=(0.014, 0.040, 0.10), largo=0.016, intera=30, colori=0.45)


def _corno(s, q, punti, raggi, anelli=150.0, k=0.006, altro=1):
    """Un corno con gli anelli della crescita."""
    d = catena(q, *curva(punti, raggi, 5)); a, b = V(*punti[0]), V(*punti[-1]); u = _verso(b - a)
    s.piu(d - 0.0016 * np.cos((q - a) @ u * anelli), k, altro); return s


def _cranio(p, lungo=0.46, largo=0.150, muso=0.058, alto=0.080, ghiandole=0.064, ciglio=0.021, occhio=(0.098, 0.050, 0.232), sguardo=0.019, denti=5, zanna=0.085, placche=20, seme=0, rotta=False):
    """La parte di sopra, aperta sotto dove sta la bocca."""
    q = specchia(p); x, y, z = p.T; s = Pezzi(); l = lungo
    s.piu(ellissoide(p, (0, 0.004, -0.020), (0.118, 0.090, 0.130)))                                                # la nuca, dove finisce il collo
    s.piu(ellissoide(q, (largo * 0.66, -0.006, 0.070), (ghiandole, 0.060, 0.130)), 0.040)                            # le ghiandole: la testa a triangolo
    s.piu(ellissoide(p, (0, 0.026, 0.130), (largo * 0.72, alto * 0.80, 0.160)), 0.045)                               # la volta
    s.piu(catena(p, *curva([(0, 0.022, 0.190), (0, 0.016, l * 0.74), (0, 0.002, l * 0.92)], [0.084, 0.068, muso], 4), 0.0, (1.0, 1.25, 1.0)), 0.035)
    # le creste dal naso alla nuca: fanno tetto sugli occhi, e lo sguardo resta in ombra
    s.piu(catena(q, *curva([(0.020, 0.030, l * 0.94), (0.050, 0.050, l * 0.74), (0.088, 0.080, 0.238), (0.118, 0.076, 0.150), (0.118, 0.046, 0.040)], [0.009, 0.014, ciglio, ciglio * 0.85, 0.009], 4)), 0.012)
    s.meno(ellissoide(p, (0, 0.100, 0.230), (0.036, 0.030, 0.110)), 0.020)                                           # fra le creste la fronte è scavata
    an = np.arctan2(x, y + 0.045)
    s.d = s.d - 0.0058 * scaglie(0.60 - z, an, 0.036, placche) * liscio(-0.03, 0.02, y + 0.02)                       # le placche
    # la bocca: sotto è tagliata, e dentro c'è il palato
    boc = -0.020 - 0.030 * liscio(0.22, 0.0, z) + 0.010 * liscio(0.30, l, z)
    s.meno(np.maximum(y - boc, -0.005 - z), 0.006)
    s.meno(ellissoide(p, (0, -0.034, l * 0.50), (largo * 0.50, 0.040, l * 0.40)), 0.008)
    s.piu(ellissoide(q, (largo * 0.34, -0.002, l * 0.60), (largo * 0.27, 0.030, l * 0.27)), 0.028)                     # i fianchi del muso, sopra il labbro
    fianco = lambda zz: np.interp(zz / l, [0.10, 0.28, 0.52, 0.76, 0.90, 0.97], [largo * 0.96, largo * 0.84, largo * 0.62, largo * 0.46, largo * 0.31, largo * 0.13])
    for i in range(10):                                                                                              # il labbro, a scudetti
        u = (i + 0.5) / 10.0; zz = l * (0.965 - 0.87 * u); c = (fianco(zz), -0.004 - 0.030 * liscio(0.22, 0.0, zz), zz)
        s.piu(ellissoide(q, c, (0.0135, 0.0165, 0.0270), giro(1, 12 + 62 * (1 - u) ** 2)), 0.010)
    # l'occhio in fondo alla sua buca, con la fessura
    o = V(*occhio); g = sguardo
    s.meno(ellissoide(q, tuple(o), (g * 1.25, g * 1.05, g * 1.75)), 0.006)
    s.piu(ellissoide(q, tuple(o - V(0.014, 0.002, 0.002)), (g * 1.02, g * 0.86, g * 1.30)), 0.0, 2)
    s.meno(capsula(q, o + V(0.008, g, -0.001), o + V(0.008, -g, -0.001), 0.0036, 0.0036), 0.001, 0)
    s.meno(ellissoide(q, (0.024, 0.014, l * 0.965), (0.007, 0.006, 0.010)), 0.004)                                   # le narici
    s.d = consuma(s.d, p, 0.0055, 26.0, seme, 0.004)
    # i denti: le due zanne del veleno e quelli piccoli
    for lato in (1, -1):
        m = 0.30 if (rotta and lato < 0) else 1.0; w = p * V(lato, 1, 1)
        s.piu(catena(w, *curva([(0.036, -0.006, l * 0.855), (0.040, -0.014 - zanna * 0.52 * m, l * 0.875), (0.037, -0.014 - zanna * m, l * 0.835)], [0.0155, 0.0115 if m == 1 else 0.012, 0.0030 if m == 1 else 0.009], 5)), 0.003, 1)
    for i in range(denti):
        u = (i + 1.0) / (denti + 1.0); zz = l * 0.80 - l * 0.56 * u; c = V(fianco(zz) * 0.90, -0.014 - 0.020 * u, zz)
        s.piu(capsula(q, c, c + V(0.000, -0.030 - 0.008 * np.sin(i * 2.7), -0.006), 0.0085, 0.0020), 0.002, 1)
    return s


def _mandibola(p, lungo=0.40, largo=0.128, denti=5, ago=0.030, gola=0.030, seme=3, sporge=0.0):
    """La mascella: due rami che si uniscono davanti, il fondo di pelle molle, i denti."""
    q = specchia(p); x, y, z = p.T; s = Pezzi(); l = lungo
    s.piu(catena(q, *curva([(largo * 0.86, 0.006, -0.020), (largo * 0.90, -0.014, l * 0.26), (largo * 0.60, -0.022, l * 0.66), (0.0, -0.018 + sporge, l * 0.97)], [0.026, 0.033, 0.026, 0.021], 5)))
    s.piu(ellissoide(p, (0, -0.026, l * 0.44), (largo * 0.72, gola, l * 0.50)), 0.020)
    s.meno(ellissoide(p, (0, 0.014, l * 0.44), (largo * 0.56, 0.034, l * 0.43)), 0.008)
    an = np.arctan2(x, -(y - 0.02)); s.d = s.d - 0.0046 * scaglie(0.60 - z, an, 0.040, 15) * liscio(0.0, -0.016, y)
    s.d = consuma(s.d, p, 0.005, 28.0, seme, 0.003)
    for i in range(denti):
        u = (i + 0.35) / denti; a = u * np.pi * 0.5; c = V(np.sin(a) * largo * 0.80, 0.000 + sporge * (1 - u), l * (0.94 - 0.70 * u ** 1.3)); h = ago * (1.0 + 0.35 * np.sin(i * 3.1 + 1))
        s.piu(catena(q, *curva([tuple(c), tuple(c + V(0.002, h * 0.55, 0.003)), tuple(c + V(-0.002, h, -0.004))], [0.0088, 0.0058, 0.0016], 4)), 0.002, 1)
    return s


# ------------------------------------------------------------------ la vipera cornuta delle dune
def duna_testa():
    def f(p):
        q = specchia(p); s = _cranio(p, 0.46, 0.160, 0.054, 0.072, 0.070, 0.023, seme=1)
        _corno(s, q, [(0.094, 0.082, 0.205), (0.118, 0.128, 0.190), (0.134, 0.190, 0.140), (0.128, 0.246, 0.060)], [0.024, 0.020, 0.013, 0.003])
        for y, z, lu in ((-0.004, 0.075, 0.058), (0.018, 0.020, 0.064), (0.034, -0.040, 0.050)):                      # le spine dietro le guance
            _corno(s, q, [(0.142, y, z), (0.142 + lu * 0.62, y + 0.006, z - lu * 0.45), (0.142 + lu * 0.90, y + 0.020, z - lu)], [0.016, 0.010, 0.002])
        _corno(s, p, [(0, 0.044, 0.398), (0, 0.072, 0.408), (0, 0.094, 0.398)], [0.014, 0.008, 0.002])
        return s.fine()
    return _testa(f, (-0.235, -0.135, -0.175), (0.235, 0.275, 0.500), 3600)


def duna_mascella():
    return _testa(lambda p: _mandibola(p, 0.405, 0.136).fine(), (-0.175, -0.085, -0.065), (0.175, 0.065, 0.450), 1300)


def duna_sonaglio():
    """La coda: sette ditali d'osso infilati uno nell'altro; l'ultimo è il sonaglio di bronzo di un pellegrino, che la serpe si è tenuto."""
    def f(p):
        s = Pezzi(); x, y, z = p.T; r = np.hypot(x, y)
        for i in range(6):
            c = -0.030 * i; g = 0.040 * (1.0 - 0.055 * i)
            s.piu(ellissoide(p, (0, 0, c), (g, g * 0.84, 0.0215)), 0.002, 1); s.piu(np.hypot(r - g * 0.92, z - c - 0.004) - 0.0045, 0.002, 1)
        s.d = consuma(s.d, p, 0.004, 60.0, 4)
        b = V(0, 0, -0.222); s.piu(np.abs(np.linalg.norm(p - b, axis=1) - 0.050) - 0.0046, 0.0); s.piu(np.hypot(np.hypot(x, y) - 0.0505, z - b[2]) - 0.0062, 0.002)
        s.meno(np.maximum(np.abs(x) - 0.0055, np.maximum(z - b[2] + 0.010, 0)), 0.001); s.piu(np.linalg.norm(p - b - V(0, -0.02, -0.01), axis=1) - 0.016, 0.0)
        return s.fine()
    return _fai(f, (-0.062, -0.062, -0.285), (0.062, 0.062, 0.035), 0.0042, 900, luce=(0.008, 0.02, 0.05))


# ------------------------------------------------------------------ lo Sputabraci
def brace_testa():
    def f(p):
        q = specchia(p); s = _cranio(p, 0.43, 0.172, 0.074, 0.092, 0.078, 0.027, (0.112, 0.058, 0.220), 0.018, 4, 0.070, 16, 7, True); x, y, z = p.T
        for i in range(4):                                                                                            # gli sfiati nelle guance: dentro si vede il fuoco
            c = V(0.150 - 0.006 * i, 0.016, 0.145 - 0.046 * i); s.meno(capsula(q, c + V(0.030, 0.026, 0.010), c + V(0.012, -0.032, -0.006), 0.0090, 0.0070), 0.003, 2)
        for i, (zz, h, inc) in enumerate(((0.245, 0.040, 0.3), (0.175, 0.072, 0.5), (0.095, 0.094, 0.7), (0.005, 0.088, 0.9), (-0.075, 0.060, 1.0))):     # la cresta: schegge di crosta
            a = V(0.006 * (-1) ** i, 0.070 - 0.028 * max(0.0, 0.10 - zz) / 0.10, zz); b = a + V(0.010 * (-1) ** i, h, -h * inc)
            w = (p - a) @ giro(0, 0); d = capsula(w * V(1.9, 1, 1), V(0, 0, 0), (b - a) * V(1.9, 1, 1), 0.030, 0.004) * 0.75; s.piu(np.maximum(d, -0.06 - y), 0.006, 1)
        _corno(s, p, [(0.128, 0.070, 0.150), (0.172, 0.104, 0.110), (0.206, 0.160, 0.050), (0.204, 0.214, -0.010)], [0.027, 0.022, 0.014, 0.003], 120)         # un corno intero…
        d = catena(p, *curva([(-0.128, 0.070, 0.150), (-0.166, 0.100, 0.116), (-0.190, 0.130, 0.085)], [0.027, 0.023, 0.019], 5)); s.piu(np.maximum(d, (p @ _verso((-0.5, 0.75, -0.45))) - 0.118 + 0.012 * np.cos(x * 190) * np.cos(z * 210)), 0.006, 1)   # … e uno rotto
        return s.fine()
    return _testa(f, (-0.245, -0.120, -0.205), (0.245, 0.250, 0.490), 3200)


def brace_mascella():
    return _testa(lambda p: _mandibola(p, 0.385, 0.150, 4, 0.034, 0.036, 9).fine(), (-0.195, -0.100, -0.070), (0.195, 0.070, 0.430), 1000)


def brace_gola():
    """Il sacco sotto la gola: pelle tesa fra le pieghe, e dove si assottiglia traspare la brace."""
    def f(p):
        x, y, z = p.T; an = np.arctan2(x, -y); k = np.cos(z * 120.0 + 1.3 * np.cos(an * 2.0)); d = ellissoide(p, (0, 0, 0), (0.118, 0.088, 0.150)) - 0.0070 * k + 0.004 * (rumore(p, 42.0, 3) - 0.5)
        arde = (k < -0.52) & (np.abs(an) < 1.9) & (rumore(p, 30.0, 8) > 0.30); return d, {"gemma": np.zeros(len(p)), "rupe": arde * 1.0, "resta": np.ones(len(p))}
    return _testa(f, (-0.140, -0.110, -0.175), (0.140, 0.110, 0.175), 800, 0.0052)




def _appeso(p, alto, fuori):
    """Chi pende dal collo: lungo il collo «in giù» è -z e «in fuori», sul davanti della serpe dritta, è -y. Qui si torna a y in alto e z in fuori."""
    return np.stack([p[:, 0], p[:, 2] - alto, -p[:, 1] - fuori], 1)


def brace_collare():
    """Un collare di ferro: qualcuno l'ha tenuta alla catena di una fornace, e la catena è rotta."""
    def f(p):
        x, y, z = p.T; s = Pezzi(); r = np.hypot(x, y / 0.92)
        s.piu(np.maximum(np.abs(r - 0.152) - 0.0085, np.abs(z) - 0.030) - 0.002 + 0.0014 * np.cos(z * 260))
        for i in range(7):
            a = T * i / 7 + 0.3; s.piu(np.linalg.norm(p - V(np.cos(a) * 0.162, np.sin(a) * 0.162 * 0.92, 0), axis=1) - 0.0105, 0.002)
        def maglia(c, g, apre=0.0):
            q = (p - V(*c)) @ g; u = np.maximum(np.abs(q[:, 1]) - 0.018, 0); d = np.hypot(np.hypot(q[:, 0], u) - 0.019, q[:, 2]) - 0.0068
            return np.maximum(d, -(q[:, 1] + 0.012)) if apre else d
        p0 = p; p = _appeso(p, 0.0, 0.168); s.piu(anello(p, (0, 0.000, 0), 2, 0.022, 0.0068), 0.002)
        for c, g, ap in (((0.000, -0.046, 0.004), giro(1, 90), 0), ((0.006, -0.103, 0.010), giro(2, 9), 0), ((0.016, -0.159, 0.006), giro(1, 84) @ giro(2, 12), 0), ((0.026, -0.209, 0.004), giro(2, 18), 1)):
            s.piu(maglia(c, g, ap))
        p = p0
        s.d = consuma(s.d, p, 0.0035, 48.0, 6, 0.003); return s.fine()
    return _fai(f, (-0.185, -0.215, -0.265), (0.185, 0.180, 0.055), 0.0046, 1000, luce=(0.008, 0.02, 0.05))


# ------------------------------------------------------------------ il Cobra dell'Eclissi
def eclissi_testa():
    def f(p):
        q = specchia(p); s = _cranio(p, 0.49, 0.140, 0.050, 0.082, 0.058, 0.025, (0.092, 0.052, 0.240), 0.019, 5, 0.105, 18, 12); x, y, z = p.T
        for k in range(-4, 5):                                                                                         # la corona: spine d'osso come i raggi attorno al sole coperto
            a = k * 0.36; h = (0.215 if k % 2 == 0 else 0.150) * (1.0 - 0.05 * abs(k)); b = V(np.sin(a) * 0.104, 0.022 + np.cos(a) * 0.062, 0.030 - 0.010 * abs(k)); v = V(np.sin(a) * 0.92, 0.10 + np.cos(a) * 0.95, -0.62); v = v / np.linalg.norm(v)
            _corno(s, p, [tuple(b), tuple(b + v * h * 0.45 + V(0, 0.004, -0.010)), tuple(b + v * h + V(0, 0.018, 0.012))], [0.0185, 0.0125, 0.0022], 170)
        s.piu(catena(q, *curva([(0.000, 0.088, 0.060), (0.060, 0.074, 0.058), (0.108, 0.036, 0.040), (0.126, -0.010, 0.020)], [0.016, 0.016, 0.014, 0.010], 5)), 0.006, 1)        # l'osso da cui nascono
        _corno(s, p, [(0, 0.052, 0.372), (0, 0.078, 0.360), (0, 0.096, 0.330)], [0.015, 0.010, 0.002])
        return s.fine()
    return _testa(f, (-0.335, -0.155, -0.235), (0.335, 0.360, 0.530), 4600)


def eclissi_mascella():
    return _testa(lambda p: _mandibola(p, 0.430, 0.118, 5, 0.032, 0.028, 13).fine(), (-0.155, -0.085, -0.065), (0.155, 0.065, 0.475), 1300)


def eclissi_disco():
    """Il disco dell'eclissi: ferro nero in mezzo, la corona di bronzo a lingue, e la brace nella fessura fra i due. Quattro chiodi lo tengono alla membrana."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, y); a = np.arctan2(y, x); s = Pezzi(); n = 13
        s.piu(np.maximum(r - 0.118, np.abs(z + 0.10 * (r / 0.118) ** 2 * 0.10) - 0.012) - 0.002 + 0.0022 * rumore(p, 40.0, 2), 0.0, 1)                                                    # il sole coperto
        s.piu(np.hypot(r - 0.126, z - 0.001) - 0.0085, 0.0, 2)                                                                                                                   # la brace
        ling = 0.5 + 0.5 * np.cos(a * n + 0.9 * np.sin(a * 3)); bordo = 0.150 + 0.052 * ling ** 2.2 * (0.75 + 0.35 * np.cos(a * 2 + 1))
        s.piu(np.maximum(np.maximum(r - bordo, 0.133 - r) * 0.8, np.abs(z) - 0.0075) - 0.0015, 0.0)
        s.piu(np.hypot(r - 0.139, z - 0.006) - 0.0055, 0.002)
        for i in range(4):
            b = T * i / 4 + 0.62; c = V(np.cos(b) * 0.150, np.sin(b) * 0.150, 0.008); s.piu(ellissoide(p, tuple(c), (0.0135, 0.0135, 0.0095)), 0.001); s.piu(capsula(p, c, c - V(0, 0, 0.05), 0.005, 0.002), 0.001)
        s.d = consuma(s.d, p, 0.003, 50.0, 3); return s.fine()
    return _fai(f, (-0.225, -0.225, -0.055), (0.225, 0.225, 0.035), 0.0044, 2200, luce=(0.008, 0.02, 0.05))


# ------------------------------------------------------------------ la Serpe del Lago
def lago_testa():
    def f(p):
        q = specchia(p); s = _cranio(p, 0.60, 0.112, 0.040, 0.070, 0.050, 0.012, (0.082, 0.034, 0.275), 0.021, 9, 0.052, 22, 17); x, y, z = p.T
        for i in range(4):                                                                                              # le branchie
            s.meno(catena(q, *curva([(0.086 + 0.012 * i, 0.060 - 0.006 * i, 0.055 - 0.040 * i), (0.122, 0.010, 0.030 - 0.040 * i), (0.104, -0.044, 0.050 - 0.040 * i)], [0.0045, 0.0075, 0.0050], 5)), 0.003)
        for i in range(7):                                                                                              # denti ad ago, storti, che escono dal labbro
            u = (i + 0.5) / 7.0; c = V(0.030 + 0.062 * u ** 0.7, -0.008 - 0.012 * u, 0.560 - 0.40 * u); h = 0.046 + 0.022 * np.sin(i * 2.3 + 1)
            s.piu(catena(q, *curva([tuple(c), tuple(c + V(0.010, -h * 0.5, 0.004)), tuple(c + V(0.006, -h, 0.000))], [0.0078, 0.0052, 0.0015], 4)), 0.002, 1)
        for i in range(5):
            _corno(s, p, [(0, 0.078 - 0.006 * i, 0.215 - 0.085 * i), (0, 0.112 - 0.006 * i, 0.180 - 0.085 * i), (0, 0.126 - 0.006 * i, 0.135 - 0.085 * i)], [0.015, 0.009, 0.002], 200)
        return s.fine()
    return _testa(f, (-0.190, -0.130, -0.245), (0.190, 0.165, 0.660), 3800)


def lago_mascella():
    return _testa(lambda p: _mandibola(p, 0.590, 0.092, 9, 0.050, 0.030, 19, 0.012).fine(), (-0.130, -0.085, -0.065), (0.130, 0.100, 0.640), 1500)


# ------------------------------------------------------------------ il Serpente del Sonno Leggero
def sacra_testa():
    def f(p):
        q = specchia(p); s = _cranio(p, 0.50, 0.148, 0.060, 0.084, 0.062, 0.029, (0.100, 0.046, 0.245), 0.017, 4, 0.078, 14, 23, True); x, y, z = p.T
        for i in range(3):                                                                                              # le palpebre di chi dorme da secoli, a pieghe
            s.piu(catena(q, *curva([(0.078, 0.066 + 0.007 * i, 0.295), (0.110, 0.070 + 0.008 * i, 0.245), (0.118, 0.056 + 0.008 * i, 0.190)], [0.005, 0.0075, 0.005], 5)), 0.003)
        for dx, h in ((0.040, 0.115), (0.082, 0.150)):                                                                   # le corna consumate, due per lato, all'indietro
            _corno(s, q, [(dx, 0.084 - dx * 0.2, 0.060), (dx * 1.25, 0.118, 0.010), (dx * 1.5, 0.136, -0.060), (dx * 1.62, 0.128, -0.060 - h)], [0.021, 0.018, 0.013, 0.004], 120)
        s.piu(catena(q, *curva([(0.030, -0.010, 0.470), (0.060, -0.030, 0.500), (0.085, -0.074, 0.490), (0.092, -0.130, 0.455)], [0.0110, 0.0100, 0.0075, 0.0030], 5)), 0.003)      # i barbigli
        return s.fine()
    return _testa(f, (-0.200, -0.170, -0.260), (0.200, 0.180, 0.560), 4200)


def sacra_mascella():
    def f(p):
        s = _mandibola(p, 0.435, 0.124, 4, 0.026, 0.032, 29); q = specchia(p)
        for a, b, c in ((0.0, 0.085, 0.385), (0.040, 0.070, 0.350), (0.066, 0.055, 0.300)):                              # la barba: tre ciuffi di pelle dura
            s.piu(catena(q, *curva([(a, -0.030, c), (a * 1.05, -0.030 - b * 0.5, c - 0.010), (a * 1.1, -0.030 - b, c - 0.040)], [0.016, 0.011, 0.002], 5)), 0.006)
        return s.fine()
    return _testa(f, (-0.165, -0.145, -0.065), (0.165, 0.065, 0.480), 1500)


def _ritorta(centro, raggio, giri, passi, capi=3):
    """Una corda a tre capi lungo un anello (centro(a) → punto, a da 0 a 2π). Ogni fila di vertici segue il suo capo, perciò i solchi restano netti con pochi triangoli."""
    a = np.linspace(0, T, passi + 1); c = np.array([centro(x) for x in a]); t = np.gradient(c, axis=0); t[0] = t[-1] = c[1] - c[-2]; t /= np.linalg.norm(t, axis=1, keepdims=True)
    fuori = c * V(1, 1, 0); fuori -= t * np.einsum("ij,ij->i", fuori, t)[:, None]; fuori /= np.linalg.norm(fuori, axis=1, keepdims=True); lato = np.cross(t, fuori); n = capi * 4; col = np.arange(n + 1)
    fi = a[:, None] * giri + col[None] * T / n; lobo = np.array([0.76, 0.98, 1.08, 0.98])[col % 4]; g = 1 + 0.05 * np.sin(a[:, None] * 7 + col[None]); g[-1] = g[0]
    P = c[:, None] + (fuori[:, None] * np.cos(fi)[..., None] + lato[:, None] * np.sin(fi)[..., None]) * (raggio * lobo[None] * g)[..., None]; Q = fuori[:, None] * np.cos(fi)[..., None] + lato[:, None] * np.sin(fi)[..., None]
    C = _colori(P.shape[0] * P.shape[1]).reshape(P.shape[:2] + (4,)); C[..., 0] = np.array([0.22, 0.72, 1.0, 0.72])[col % 4][None]; return _griglia(P, Q, C)


def sacra_corda():
    """La corda di paglia dei santuari attorno al collo: chi l'ha legata voleva che continuasse a dormire. Due nappe, e lo specchio annerito che ci pendeva."""
    def f(p):
        s = Pezzi(); p = _appeso(p, 0.140, 0.140)
        for dx, lu in ((-0.128, 0.135), (0.128, 0.150)):
            a = V(dx, -0.125, -0.012); q = p - a; t = -q[:, 1]; rr = np.hypot(q[:, 0], q[:, 2] - 0.02 * np.clip(t, 0, 1)); an = np.arctan2(q[:, 0], q[:, 2]); k = np.clip(t / lu, 0, 1)
            s.piu(np.maximum(np.maximum(rr - (0.018 + 0.026 * k ** 0.6) * (1 + 0.12 * np.cos(an * 7 + k * 4)), t - lu * (1 - 0.10 * np.cos(an * 5))), -t) * 0.8, 0.004); s.piu(anello(p, (dx, -0.158, -0.008), 1, 0.024, 0.0075), 0.002)
        c = V(0, -0.262, 0.034); w = (p - c) @ giro(0, -6); r = np.hypot(w[:, 0], w[:, 1])      # lo specchio di bronzo
        d = np.maximum(r - 0.104, np.abs(w[:, 2]) - 0.0085) - 0.002; d = np.minimum(d, np.hypot(r - 0.098, w[:, 2] - 0.006) - 0.0105)
        for i in range(8):
            b = T * i / 8; d = np.minimum(d, np.linalg.norm(w - V(np.sin(b) * 0.072, np.cos(b) * 0.072, 0.008), axis=1) - 0.0105)
        d = np.minimum(d, np.hypot(r - 0.047, w[:, 2] - 0.007) - 0.0062); d = np.minimum(d, ellissoide(w, (0, 0, 0.006), (0.022, 0.022, 0.016)))
        crepa = catena(w, [(-0.020, 0.110, 0.008), (0.006, 0.060, 0.010), (-0.014, 0.020, 0.010), (0.030, -0.030, 0.010), (0.022, -0.112, 0.008)], [0.0040] * 5); d = np.maximum(d, -crepa)
        s.piu(d, 0.0, 1); s.piu(catena(p, [(-0.030, -0.130, 0.020), (-0.012, -0.156, 0.034), (0.0, -0.162, 0.036), (0.012, -0.156, 0.034), (0.030, -0.130, 0.020)], [0.0080] * 5), 0.002)
        return s.fine()
    return insieme5(_ritorta(lambda a: V(np.cos(a) * 0.172, np.sin(a) * 0.154, 0.014 * np.cos(a * 2)), 0.036, 9, 72), _fai(f, (-0.190, -0.235, -0.250), (0.190, 0.010, 0.060), 0.0048, 1700, luce=(0.010, 0.03, 0.07)))


def sacra_carte():
    """Le carte a saetta dei santuari, appese alla corda ai lati dello specchio (UV.y: 0 dove sono legate, 1 in fondo)."""
    pezzi = []
    for an, lu, v in ((-0.92, 0.30, 1), (-1.50, 0.25, 1), (0.92, 0.28, -1), (1.50, 0.27, -1)):
        fuori, lato = V(np.sin(an), -np.cos(an), 0), V(np.cos(an), np.sin(an), 0); base = V(np.sin(an) * 0.172, -np.cos(an) * 0.154, 0); n = 4; h = lu / n; w = 0.064
        for k in range(n):
            P = []
            for giu, sposta in ((0.0, 0.0), (1.0, 0.5)):          # ogni falda scende di traverso, e quella dopo riparte indietro di mezza larghezza: una saetta
                y = (k + giu) * h * (0.94 if giu else 1.0)
                P.append([base + lato * v * ((m + sposta - 0.75) * w) + fuori * (0.040 + 0.16 * y + 0.012 * (1 if (k + giu) % 2 else -1)) + V(0, 0, -0.022 - y - 0.016 * m) for m in (0.0, 1.0)])
            P = np.array(P); g = _griglia(P, np.repeat(fuori[None], 4, 0).reshape(2, 2, 3), _colori(4).reshape(2, 2, 4)); g[2][:, 0] = [1.0, 1.0, 0.72, 0.72]
            pezzi.append((g[0], g[1], g[2], g[3], np.array([[0.0, k / n], [1.0, k / n], [0.0, (k + 1) / n * 0.98], [1.0, (k + 1) / n * 0.98]])))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ per tutte
def lingua():
    def f(p):
        q = specchia(p); d = np.minimum(catena(p, [(0, 0, -0.02), (0, 0.004, 0.10), (0, 0.0, 0.190)], [0.0115, 0.0100, 0.0085], 0.002, (1, 1.6, 1)), catena(q, *curva([(0.0, 0.0, 0.185), (0.012, 0.004, 0.235), (0.034, 0.016, 0.285)], [0.0085, 0.0070, 0.0025], 4)))
        return d, {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return _fai(f, (-0.055, -0.025, -0.045), (0.055, 0.035, 0.300), 0.0040, 180, luce=(0.006, 0.015, 0.04))


FORME = {n: g for n, g in list(globals().items()) if callable(g) and getattr(g, "__module__", "") == __name__ and not n.startswith("_")}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, tuple(FORME))
