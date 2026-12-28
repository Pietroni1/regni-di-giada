"""Le icone delle tecniche, delle auree e degli effetti: i pezzi veri del gioco (armi, figure nel colpo, destrieri, draghi di luce) dentro una pittura fatta coi numeri.

    tools/banco/scena.sh foto_tecniche pezzi                                     # ritrae i pezzi: $BANCO/foto/pezzi/<id>.png
    python3 tools/godot/icone_tecniche.py $BANCO/foto/pezzi                     # scrive godot/texture/icone_tecniche.png e godot/dati/icone_tecniche.json
    tools/banco/importa.sh
    [--solo squarcio,eclissi] [--prova foglio.png]                               # solo alcune, in un foglio grande da guardare
    --solo rugiada,fonte_giada --aggiungi                                        # solo quelle, messe nel foglio che c'è già (niente pezzi da rifare)

Ogni icona è una funzione che dipinge su una `Tela` (`pittura.py`): il fondo ha il colore del tema, e la figura è quella che si vede in gioco quando la tecnica parte.
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pittura import *          # noqa: E402,F403

RADICE = Path(__file__).resolve().parents[2]
LATO = 128
PEZZI = Path('.')

# tema → (il colore vicino alla luce, quello degli orli, quello delle luci)
TEMI = {
    'ira': ((0.78, 0.20, 0.10), (0.16, 0.03, 0.05), (1.0, 0.45, 0.16)),
    'fulmine': ((0.24, 0.34, 0.86), (0.04, 0.05, 0.20), (0.50, 0.70, 1.0)),
    'terra': ((0.62, 0.40, 0.20), (0.14, 0.07, 0.05), (1.0, 0.62, 0.24)),
    'ombra': ((0.42, 0.18, 0.66), (0.07, 0.03, 0.15), (0.74, 0.40, 1.0)),
    'veleno': ((0.18, 0.52, 0.16), (0.03, 0.12, 0.06), (0.56, 1.0, 0.30)),
    'sangue': ((0.66, 0.08, 0.14), (0.14, 0.02, 0.05), (1.0, 0.28, 0.26)),
    'vento': ((0.14, 0.54, 0.66), (0.03, 0.11, 0.20), (0.46, 0.94, 1.0)),
    'chi': ((0.88, 0.46, 0.08), (0.22, 0.08, 0.03), (1.0, 0.70, 0.22)),
    'luce': ((0.80, 0.62, 0.22), (0.24, 0.13, 0.05), (1.0, 0.88, 0.46)),
    'cielo': ((0.18, 0.44, 0.90), (0.04, 0.08, 0.28), (0.52, 0.82, 1.0)),
    'cura': ((0.10, 0.60, 0.46), (0.02, 0.15, 0.14), (0.44, 1.0, 0.72)),
    'notte': ((0.24, 0.22, 0.46), (0.03, 0.03, 0.09), (0.80, 0.82, 1.0)),
    'tempesta': ((0.16, 0.20, 0.56), (0.02, 0.02, 0.12), (0.50, 0.70, 1.0)),
}
ORO = (1.0, 0.76, 0.26)
ORO_C = (1.0, 0.94, 0.66)
ICONE = {}


def icona(*nomi, tema, fuoco=(0.0, 0.0), pennellata=35.0, largo=1.35, suprema=False):
    def dentro(f):
        for n in nomi:
            ICONE[n] = (f, tema, fuoco, pennellata, largo, suprema)
        return f
    return dentro


_letti = {}
# le cose del bottino che servono anche qui: dal foglio dei ritratti degli oggetti (`foto_icone`), accanto alla cartella dei pezzi
DEL_BOTTINO = {'maschera': 'maschera_miraggio', 'sigillo': 'sigillo_fabbro', 'zucca': 'ginseng_g'}


def ritaglio(nome):
    if nome not in _letti:
        j = json.loads((PEZZI.parent / 'icone.json').read_text())
        k = j['celle'][DEL_BOTTINO.get(nome, nome)]
        l = j['lato']
        x, y = k % j['colonne'] * l, k // j['colonne'] * l
        _letti[nome] = Image.open(PEZZI.parent / 'icone.png').convert('RGBA').crop((x, y, x + l, y + l))
    return _letti[nome]


def pezzo(nome):
    if nome not in _letti:
        _letti[nome] = Image.open(PEZZI / (nome + '.png')).convert('RGBA')
    return _letti[nome]


# ==================================================================== quello che è tutto luce
@icona('eclissi', tema='notte', largo=1.5)
def _(t):
    t.alone(0, 0, 0.95, (0.90, 0.12, 0.26), 0.75)
    t.raggi(0, 0, (1.0, 0.36, 0.42), 1.5, 15, 0.5, 1.45, 3, 0.45)
    r = np.hypot(X, Y)
    a = np.arctan2(Y, X)
    corona = fbm(np.cos(a) * 3.1 + 5, np.sin(a) * 3.1 + 5, 2) * 0.55 + rum(np.cos(a) * 9 + 5, np.sin(a) * 9 + 5, 4) * 0.45
    lunga = 0.06 + 0.42 * corona ** 1.6
    k = np.clip(1 - (r - 0.55) / lunga, 0, 1) * (r > 0.5)
    t.sopra(scala(k, [(0, (0.75, 0.05, 0.16)), (0.45, (1.0, 0.36, 0.34)), (0.8, (1.0, 0.88, 0.80)), (1, (1.0, 1.0, 1.0))]), np.clip(k * 1.5, 0, 1))
    t.sfera(0.0, 0.0, 0.565, (0.13, 0.08, 0.17), (0.05, 0.03, 0.08), (0.015, 0.01, 0.03), 5, None, 0.35, riflesso=0)
    t.onda(0, 0, 0.565, 0.018, (1.0, 0.50, 0.46), BIANCO, forza=1.2)
    t.stella(0.40, 0.42, 0.42, (1.0, 0.62, 0.55), BIANCO, 45)


@icona('cuore_sole', tema='chi', largo=1.6)
def _(t):
    t.alone(0, 0, 1.0, (1.0, 0.50, 0.08), 0.8)
    for k in range(12):
        a = 360 / 12 * k + 8
        l = 0.52 if k % 2 == 0 else 0.36
        x, y = np.cos(np.radians(a)) * 0.40, np.sin(np.radians(a)) * 0.40
        t.lingua(x, y, l, 0.15, a - 90, 0.55 if k % 2 else -0.55, k)
    t.sfera(0, 0, 0.47, (1.0, 0.97, 0.72), (1.0, 0.74, 0.18), (0.94, 0.36, 0.04), 3, (1.0, 0.60, 0.16), 0.85, (-0.30, 0.42), 0)
    t.vortice(0, 0, 0.44, (1.0, 0.52, 0.08), (1.0, 0.99, 0.84), 3, 2.6, 30, forza=1.0, pieno=0.45, seme=2)
    t.alone(0, 0, 0.26, (1.0, 0.96, 0.74), 1.0)


@icona('congiunzione', tema='cielo', largo=1.7, pennellata=-45)
def _(t):
    t.tratto([(-1.1, -1.1), (1.1, 1.1)], 0.012, 0.012, (0.75, 0.88, 1.0), None, 1.0)
    t.alone(0, 0, 0.75, (1.0, 0.72, 0.28), 0.55)
    for gg, r in ((-28, 0.86), (24, 0.62)):
        t.onda(0, 0, r, 0.014, ORO, None, 0.34, gg, forza=0.85, piena=0.8)
    t.sfera(-0.56, -0.56, 0.25, (0.82, 0.96, 1.0), (0.30, 0.62, 1.0), (0.05, 0.14, 0.50), 1, (0.5, 0.85, 1.0), 0.8)
    t.sfera(0, 0, 0.38, (1.0, 0.98, 0.78), (1.0, 0.76, 0.24), (0.80, 0.34, 0.06), 2, (1.0, 0.80, 0.4), 0.9)
    t.sfera(0.58, 0.58, 0.25, (1.0, 0.96, 1.0), (0.86, 0.62, 1.0), (0.32, 0.12, 0.56), 3, (0.95, 0.7, 1.0), 0.8)
    t.stella(-0.10, 0.12, 0.40, ORO_C, BIANCO)
    for x, y, r in ((-0.62, 0.55, 0.15), (0.62, -0.50, 0.17), (0.16, -0.80, 0.10), (-0.84, 0.06, 0.09)):
        t.stella(x, y, r, (0.8, 0.9, 1.0))


@icona('sfera_celeste', tema='cielo', largo=1.5)
def _(t):
    t.raggi(0, 0, (0.52, 0.82, 1.0), 0.75, 12, 0.35, 1.45, 2)
    t.onda(0, 0, 0.84, 0.030, ORO, ORO_C, 0.30, 28, 0, 180)
    t.onda(0, 0, 0.80, 0.030, ORO, ORO_C, 0.34, -48, 0, 180)
    t.sfera(0, 0, 0.56, (0.92, 1.0, 1.0), (0.26, 0.66, 1.0), (0.03, 0.12, 0.52), 4, (0.62, 0.92, 1.0), 1.15)
    t.onda(0, 0, 0.80, 0.034, ORO, ORO_C, 0.34, -48, 180, 360)
    t.onda(0, 0, 0.84, 0.034, ORO, ORO_C, 0.30, 28, 180, 360)
    t.stella(-0.22, 0.24, 0.34)
    for x, y, r in ((0.74, 0.70, 0.17), (-0.76, -0.66, 0.15), (0.70, -0.74, 0.10), (-0.70, 0.74, 0.12)):
        t.stella(x, y, r, ORO_C)


@icona('cometa', tema='cielo', fuoco=(0.35, -0.35), pennellata=45, largo=1.7)
def _(t):
    g = np.random.default_rng(5)
    u, v = giro(X - 0.36, Y + 0.36, 135)
    h = np.clip(u / 2.1, 0, 1)
    largo = 0.36 * (1 - h) ** 0.55 + 0.03
    d = np.abs(v + 0.08 * np.sin(u * 5) * h) / largo
    strie = rum(u * 1.2, v * 13, 1) * 0.6 + rum(u * 3.1, v * 30, 2) * 0.4
    k = np.clip(1 - d, 0, 1) ** 0.8 * (1 - h) ** 0.7 * (0.35 + 1.2 * strie) * (u > -0.02)
    t.sopra(scala(np.clip(k, 0, 1), [(0, (0.10, 0.30, 0.95)), (0.4, (0.30, 0.76, 1.0)), (0.75, (0.88, 0.98, 1.0)), (1, (1.0, 1.0, 1.0))]), np.clip(k * 1.8, 0, 1))
    t.alone(0.36, -0.36, 0.62, (0.42, 0.78, 1.0), 0.7)
    t.sfera(0.36, -0.36, 0.30, (1.0, 1.0, 0.94), (0.70, 0.92, 1.0), (0.16, 0.42, 0.95), 3, (1.0, 0.90, 0.55), 0.9, (0.45, -0.45), 0)
    t.stella(0.40, -0.40, 0.72, ORO_C, BIANCO, 0)
    t.stella(0.40, -0.40, 0.36, ORO_C, BIANCO, 45)
    t.scintille(12, 0.36, -0.36, 0.34, 0.62, ORO, 3, 0.14, 0.016, 200, 420)
    t.ferro()
    for _k in range(5):
        t.stella(g.uniform(-0.9, 0.5), g.uniform(-0.8, 0.0) if _k < 2 else g.uniform(0.35, 0.9), g.uniform(0.06, 0.12), (0.8, 0.9, 1.0))


@icona('risonanza', tema='chi', largo=1.6)
def _(t):
    # il gong battuto: il bronzo e le onde che se ne vanno
    for k, r in enumerate((0.98, 0.80)):
        t.onda(0, 0, r, 0.030 - 0.006 * k, (1.0, 0.66, 0.20), ORO_C, forza=0.9 - 0.25 * (1 - k), piena=0.75)
    r = np.hypot(X, Y)
    a = np.arctan2(Y, X)
    bronzo = 0.42 + 0.30 * np.cos(2 * (a - 2.2)) * np.clip(r / 0.6, 0, 1) + 0.16 * np.sin(r * 78) + (fbm(X * 6, Y * 6, 3) - 0.5) * 0.35
    bronzo = bronzo + 0.42 * liscio(0.24, 0.19, np.hypot(X + 0.05, Y - 0.06))
    t.buio(0.8 * liscio(0.72, 0.60, r))
    t.sopra(scala(np.clip(bronzo, 0, 1), [(0, (0.24, 0.09, 0.03)), (0.45, (0.76, 0.42, 0.10)), (0.8, (1.0, 0.80, 0.34)), (1, (1.0, 0.97, 0.76))]), liscio(0.62, 0.605, r))
    t.onda(0, 0, 0.585, 0.030, (0.86, 0.50, 0.14), ORO_C)
    t.onda(0, 0, 0.23, 0.020, (0.50, 0.24, 0.06), None)
    t.alone(0, 0, 0.34, (1.0, 0.86, 0.46), 0.75)
    t.stella(0.0, 0.0, 0.46, ORO_C, BIANCO)


@icona('forma_perfetta', tema='chi', largo=1.7)
def _(t):
    # il cerchio in un gesto solo, col pennello
    a = np.degrees(np.arctan2(Y, X))
    s = ((250 - a) % 360) / 338.0
    r = np.hypot(X, Y)
    dove = 0.60 + 0.045 * np.sin(np.radians(a) * 2 + 0.6)
    w = 0.145 * (1.0 - 0.72 * np.clip(s, 0, 1) ** 1.3) * np.clip(s / 0.035, 0, 1) ** 0.5
    d = (r - dove) / np.maximum(w, 1e-3)
    setole = rum(s * 5, d * 9, 2) * 0.55 + rum(s * 13, d * 22, 3) * 0.45
    secco = liscio(0.35, 1.0, s) * 0.62
    k = liscio(1.0, 0.86, np.abs(d)) * (s <= 1.0) * liscio(secco - 0.10, secco + 0.10, setole + 0.12)
    t.alone(0, 0, 0.9, (1.0, 0.60, 0.16), 0.55)
    t.buio(0.6 * liscio(1.7, 0.9, np.abs(d)) * (s <= 1.0))
    t.sopra(scala(np.clip(0.42 + 0.5 * setole - d * 0.18, 0, 1), [(0, (0.86, 0.42, 0.04)), (0.5, (1.0, 0.80, 0.26)), (1, (1.0, 0.98, 0.80))]), k)
    t.stella(0, 0, 0.42, ORO, BIANCO)


@icona('vortice_interiore', tema='chi', largo=1.7)
def _(t):
    t.vortice(0, 0, 1.12, (1.0, 0.54, 0.10), (1.0, 0.96, 0.66), 3, 3.4, 40, 0.86, 12, 2, 1.0, 0.95)
    t.alone(0, 0, 0.42, (1.0, 0.92, 0.56), 1.3)
    t.scintille(16, 0, 0, 0.45, 0.95, ORO, 5, 0.11, 0.016)
    t.stella(0, 0, 0.30, ORO_C, BIANCO, 45)


@icona('occhio_ciclone', tema='vento', fuoco=(0.0, 0.2), largo=1.5)
def _(t):
    # la tromba d'aria, a nastri dal più largo in alto alla punta, e l'occhio chiaro nel mezzo
    t.alone(0.0, 0.5, 0.8, (0.55, 0.95, 1.0), 0.45)
    g = np.random.default_rng(4)
    for k in range(9):
        q = k / 8.0
        y = -0.82 + 1.44 * q
        r = 0.10 + 0.80 * q ** 1.25
        x = 0.16 * np.sin(q * 4.4 + 0.5) * (1 - q * 0.4)
        sp = 0.045 + 0.075 * q
        t.onda(x, y, r, sp, (0.10, 0.42, 0.58), (0.36, 0.78, 0.90), 0.30, -6, 0, 180, 0.8, 0.95)
        t.onda(x, y, r, sp, (0.34, 0.82, 0.94), BIANCO, 0.30, -6, 175 + g.uniform(0, 14), 372, 1.0, 0.98)
    t.sfera(0.02, 0.60, 0.15, (1.0, 1.0, 0.92), (1.0, 0.90, 0.46), (0.70, 0.46, 0.08), 3, None, 0.3, riflesso=0.6)
    t.alone(0.02, 0.60, 0.34, (1.0, 0.94, 0.62), 0.7)
    t.scintille(12, 0.05, -0.55, 0.20, 0.66, (0.6, 0.95, 1.0), 6, 0.13, 0.014, -10, 190)


@icona('giudizio_cielo', tema='cielo', fuoco=(0.0, 0.55), largo=1.7)
def _(t):
    # le nubi si aprono e la colonna cade
    x = np.abs(X)
    largo = 0.25 + 0.05 * (0.6 - Y)
    trave = liscio(1.0, 0.0, x / (largo * 1.75)) * liscio(1.1, 0.4, Y)
    t.luce((1.0, 0.86, 0.46), trave * 0.95)
    strie = rum(X * 24, Y * 0.8, 2)
    t.sopra(scala(np.clip(1 - x / largo + (strie - 0.5) * 0.6, 0, 1), [(0, (1.0, 0.72, 0.24)), (0.5, (1.0, 0.93, 0.62)), (1, (1.0, 1.0, 0.98))]), np.clip(liscio(1.05, 0.55, x / largo) * liscio(0.95, 0.55, Y), 0, 1) * 0.96)
    t.alone(0, -0.80, 0.42, (1.0, 0.92, 0.6), 1.2, 0.42)
    t.onda(0, -0.80, 0.62, 0.030, ORO, ORO_C, 0.30)
    t.scintille(16, 0, -0.80, 0.30, 0.66, ORO, 8, 0.14, 0.017, 10, 170)
    nubi = [(-0.95, 0.72, 0.42), (-0.58, 0.86, 0.36), (0.95, 0.74, 0.42), (0.60, 0.88, 0.34), (-0.34, 0.98, 0.26), (0.36, 0.99, 0.25)]
    t.fumo(nubi, (1.0, 0.95, 0.80), (0.42, 0.26, 0.18), 3, orlo=(1.0, 0.82, 0.42), luce=(0.0, -0.8))
    t.onda(0, 0.68, 0.36, 0.028, ORO, ORO_C, 0.32)


@icona('furia_tempesta', 'tempesta_imminente', 'scintilla', tema='fulmine', fuoco=(0.0, 0.2))
def _(t):
    t.saetta((0.10, 0.30), (-0.16, -0.92), (0.46, 0.70, 1.0), 3, 0.085, 2, 0.20)
    t.saetta((-0.40, 0.30), (-0.62, -0.50), (0.46, 0.70, 1.0), 9, 0.040, 1, 0.20, 0.7)
    t.saetta((0.52, 0.30), (0.66, -0.42), (0.46, 0.70, 1.0), 12, 0.036, 1, 0.20, 0.7)
    nubi = [(-0.66, 0.42, 0.34), (0.66, 0.44, 0.34), (-0.30, 0.66, 0.40), (0.34, 0.68, 0.38), (0.0, 0.42, 0.42), (-0.46, 0.26, 0.24), (0.44, 0.26, 0.24)]
    t.fumo(nubi, (0.78, 0.84, 1.0), (0.10, 0.10, 0.30), 2, orlo=(0.50, 0.66, 1.0))


@icona('ferita', tema='sangue')
def _(t):
    for k, (x, l) in enumerate(((-0.42, 0.86), (0.02, 1.0), (0.44, 0.84))):
        p = curva((x + 0.32 * l, 0.72 * l), (x - 0.26 * l, -0.66 * l), 0.10, 20)
        d, s = distanza(p)
        w = 0.105 * np.sin(np.pi * np.clip(s, 0.02, 0.99)) ** 0.7
        t.luce((1.0, 0.16, 0.12), 0.5 * np.exp(-np.maximum(d - w, 0) / 0.06))
        t.sopra(scala(np.clip(d / np.maximum(w, 1e-3), 0, 1), [(0, (0.16, 0.0, 0.02)), (0.45, (0.55, 0.02, 0.05)), (0.75, (1.0, 0.22, 0.16)), (1, (1.0, 0.74, 0.62))]), liscio(PX, -PX, d - w))
    t.goccia(-0.62, -0.78, 0.095, (0.92, 0.06, 0.08))
    t.goccia(0.30, -0.84, 0.080, (0.92, 0.06, 0.08))


@icona('veleno', tema='veleno', largo=1.5)
def _(t):
    t.alone(0, -0.1, 0.8, (0.50, 1.0, 0.20), 0.45)
    t.goccia(0.0, -0.20, 0.50, (0.30, 0.86, 0.14), 0, 2.15)
    # dentro la goccia il teschio, appena scuro
    osso = np.minimum(np.hypot((X) / 0.22, (Y + 0.14) / 0.20), np.maximum(np.abs(X) / 0.115, np.abs(Y + 0.36) / 0.115))
    k = liscio(1.0, 0.90, osso)
    for ex in (-0.085, 0.085):
        k = k * liscio(0.85, 1.0, np.hypot((X - ex) / 0.066, (Y + 0.15) / 0.074))
    k = k * liscio(0.8, 1.0, np.hypot(X / 0.030, (Y + 0.265) / 0.045)) * np.where((np.abs(np.abs(X) - 0.042) < 0.011) & (Y < -0.36), 0.0, 1.0)
    t.sopra((0.93, 1.0, 0.78), k * 0.94)
    for x, y, r in ((-0.68, 0.34, 0.13), (0.66, 0.10, 0.10), (0.60, 0.60, 0.075), (-0.58, -0.62, 0.085), (0.72, -0.60, 0.12)):
        t.sfera(x, y, r, (0.90, 1.0, 0.56), (0.42, 0.90, 0.20), (0.05, 0.30, 0.08), 2, (0.7, 1.0, 0.4), 0.3)


@icona('scudo_giada', 'scudo', tema='cura', largo=1.5)
def _(t):
    # la cupola di giada: piastre a sei lati incastrate su una sfera
    r = np.hypot(X, Y) / 0.84
    nz = np.sqrt(np.clip(1 - r * r, 0, 1))
    k = 1.0 / (0.52 + 0.48 * nz)
    u, v = X * k * 2.75 / 0.84, Y * k * 2.75 / 0.84
    q = np.stack([u, v], -1)
    passo = np.array([1.0, 1.7320508])
    a = np.mod(q, passo) - passo / 2
    b = np.mod(q - passo / 2, passo) - passo / 2
    primo = (a ** 2).sum(-1) < (b ** 2).sum(-1)
    c = np.where(primo[..., None], a, b)
    chi = q - c
    bordo = np.maximum(np.abs(c[..., 0]), np.abs(c[..., 0]) * 0.5 + np.abs(c[..., 1]) * 0.8660254)
    tinta = rum(chi[..., 0] * 3.3 + 9, chi[..., 1] * 3.3 + 9, 3)
    l = 0.24 + 0.46 * nz * (0.55 + 0.45 * liscio(-0.9, 0.9, -X * 0.7 + Y * 0.8)) + 0.30 * (tinta - 0.5) + (fbm(u * 1.6, v * 1.6, 4) - 0.5) * 0.42
    l = l + 0.24 * liscio(0.36, 0.44, bordo) * liscio(-0.35, 0.35, -c[..., 0] * 0.7 + c[..., 1] * 0.8) - 0.20 * liscio(0.36, 0.44, bordo) * liscio(0.35, -0.35, -c[..., 0] * 0.7 + c[..., 1] * 0.8)
    t.alone(0, 0, 1.0, (0.30, 1.0, 0.66), 0.55)
    dentro = liscio(1.0, 0.985, r)
    t.sopra(scala(np.clip(l, 0, 1), [(0, (0.02, 0.20, 0.16)), (0.45, (0.10, 0.62, 0.44)), (0.75, (0.44, 0.94, 0.68)), (1, (0.94, 1.0, 0.90))]), dentro)
    t.sopra((0.86, 1.0, 0.72), liscio(0.462, 0.482, bordo) * dentro * 0.95)
    t.luce((0.40, 1.0, 0.66), liscio(0.80, 1.0, r) * dentro * 0.8)
    t.onda(0, 0, 0.84, 0.020, (0.44, 1.0, 0.70), BIANCO)
    t.sopra(BIANCO, liscio(1.0, 0.3, np.hypot((X + 0.34) / 0.22, (Y - 0.44) / 0.12)) * 0.55)


# ==================================================================== la Lama
FUOCO = [(0, (0.20, 0.02, 0.02)), (0.25, (0.78, 0.12, 0.03)), (0.55, (1.0, 0.46, 0.08)), (0.8, (1.0, 0.82, 0.32)), (1, (1.0, 0.98, 0.82))]
ORI = [(0, (0.18, 0.07, 0.02)), (0.35, (0.62, 0.32, 0.06)), (0.65, (1.0, 0.74, 0.22)), (1, (1.0, 0.98, 0.80))]
GHIACCI = [(0, (0.03, 0.08, 0.30)), (0.35, (0.12, 0.38, 0.92)), (0.7, (0.50, 0.86, 1.0)), (1, (1.0, 1.0, 1.0))]
VIOLE = [(0, (0.06, 0.01, 0.14)), (0.35, (0.34, 0.10, 0.66)), (0.7, (0.76, 0.42, 1.0)), (1, (1.0, 0.92, 1.0))]
GIADE = [(0, (0.02, 0.16, 0.13)), (0.4, (0.08, 0.60, 0.42)), (0.75, (0.46, 0.96, 0.70)), (1, (0.96, 1.0, 0.90))]


def creta(toni):
    """Le forme di luce sono fotografate in creta chiara (dal grigio medio al bianco): i toni si stringono lì, sennò viene tutto pallido."""
    return [(0, toni[0][1])] + [(0.34 + 0.62 * q, c) for q, c in toni]
AZZURRO = (0.46, 0.70, 1.0)


@icona('squarcio', tema='ira', fuoco=(0.1, 0.1))
def _(t):
    t.falce(-0.62, -0.60, 1.46, 126, 20, 0.40, (1.0, 0.34, 0.07), ORO_C, seme=1, coda=0.55)
    t.pezzo(pezzo('spada'), 0.02, -0.03, 2.25, -50, filo=(1.0, 0.45, 0.15))
    t.scintille(16, 0.66, 0.32, 0.12, 0.55, ORO, 2, 0.15, 0.017, -20, 140)


@icona('fendente', tema='ira', largo=1.5)
def _(t):
    p = dict(larga=0.34, col=(1.0, 0.36, 0.07), nucleo=ORO_C, schiaccia=0.50, gira=-12, seme=2, coda=0.5)
    t.falce(0.0, -0.10, 1.06, 235, -105, meta='dietro', **p)
    t.pezzo(pezzo('lama_fendente'), 0.0, 0.06, 1.80, filo=(1.0, 0.42, 0.12))
    t.falce(0.0, -0.10, 1.06, 235, -105, meta='davanti', **p)
    t.scintille(12, 0.0, -0.45, 0.45, 0.9, ORO, 4, 0.13, 0.015, 180, 360)


@icona('affondo_ira', tema='ira', fuoco=(0.0, 0.0), largo=1.6)
def _(t):
    t.raggi(0, 0.0, (1.0, 0.55, 0.20), 1.0, 13, 0.3, 1.5, 3, 0.45)
    for k in range(10):
        a = 36 * k + 14
        x, y = np.cos(np.radians(a)) * 0.34, np.sin(np.radians(a)) * 0.34
        t.lingua(x, y, 0.62 if k % 2 else 0.46, 0.19, a - 90, 0.5 if k % 2 else -0.5, k)
    t.onda(0, 0, 0.55, 0.035, ORO, ORO_C, forza=1.1)
    t.pezzo(pezzo('spada_punta'), 0.02, -0.30, 1.62, -8, filo=(1.0, 0.7, 0.3), chiaro=1.05)
    t.stella(0.10, 0.44, 0.50, ORO_C, BIANCO)


@icona('lama_tuono', tema='fulmine', fuoco=(0.0, 0.2))
def _(t):
    t.saetta((-0.72, 1.05), (-0.16, -0.62), AZZURRO, 4, 0.045, 2, 0.16)
    t.saetta((0.80, 1.05), (0.12, -0.55), AZZURRO, 7, 0.045, 2, 0.16)
    t.pezzo(pezzo('spada'), 0.0, 0.10, 1.80, 180, filo=(0.5, 0.75, 1.0), forte=1.4)
    t.saetta((0.02, 1.05), (0.02, 0.45), AZZURRO, 2, 0.060, 1, 0.12)
    t.alone(0, -0.80, 0.46, (0.6, 0.82, 1.0), 1.0, 0.45)
    t.onda(0, -0.80, 0.62, 0.030, AZZURRO, BIANCO, 0.28)
    t.scintille(14, 0, -0.80, 0.25, 0.7, AZZURRO, 5, 0.14, 0.015, 10, 170)


@icona('martello_monte', tema='terra', fuoco=(0.1, -0.2))
def _(t):
    t.raggi(0.24, -0.52, (1.0, 0.62, 0.22), 0.9, 13, 0.2, 1.5, 5)
    for x, y, r, k in ((-0.62, -0.74, 0.32, 0), (0.80, -0.72, 0.34, 1), (0.14, -0.90, 0.30, 2), (-0.20, -0.86, 0.24, 1)):
        t.pezzo(pezzo(('lastra_a', 'lastra_b', 'sasso')[k]), x, y, r * 2.0, x * -34, filo=(1.0, 0.5, 0.1), forte=0.6)
    t.pezzo(pezzo('maglio'), 0.02, 0.14, 1.86, 34, toni=creta([(0, (0.10, 0.05, 0.04)), (0.35, (0.42, 0.25, 0.15)), (0.7, (0.84, 0.58, 0.34)), (1, (1.0, 0.94, 0.76))]), filo=(1.0, 0.6, 0.2))
    t.stella(0.30, -0.50, 0.46, ORO, BIANCO)
    t.scintille(14, 0.25, -0.5, 0.2, 0.8, ORO, 7, 0.15, 0.017, 10, 200)


@icona('radici_monte', tema='terra', fuoco=(0.0, 0.2))
def _(t):
    t.raggi(0, -0.55, (1.0, 0.62, 0.22), 0.9, 13, 0.2, 1.7, 2)
    t.pezzo(pezzo('lama_pesta'), 0.0, 0.10, 1.74, filo=(1.0, 0.72, 0.32), chiaro=1.1, forte=1.2)
    for x, y, h, g in ((-0.88, -0.52, 0.92, 26), (0.88, -0.52, 0.94, -26), (-0.52, -0.80, 0.52, 14), (0.52, -0.80, 0.54, -14), (0.0, -0.94, 0.34, 0)):
        t.pezzo(pezzo('lastra_b' if x < 0.1 else 'lastra_a'), x, y, h, g, filo=(1.0, 0.5, 0.1), forte=0.7, chiaro=0.55, colore=1.4)


@icona('grido_guerra', tema='ira', fuoco=(0.0, 0.4), largo=1.6)
def _(t):
    t.raggi(0, 0.30, (1.0, 0.52, 0.22), 0.8, 11, 0.3, 1.6, 1)
    for x, y, g in ((-0.70, 0.40, 14), (0.70, 0.40, -14)):
        t.pezzo(pezzo('spada'), x, y, 1.55, 180 + g, toni=ORI, chiaro=0.95, filo=(1.0, 0.6, 0.2), a=0.96)
    t.pezzo(pezzo('lama_busto'), 0.0, -0.22, 1.75, filo=(1.0, 0.45, 0.15))


@icona('risveglio_drago', tema='ira', fuoco=(0.1, 0.0), largo=1.6)
def _(t):
    for k, (x, y, h, g) in enumerate(((-0.80, -0.62, 1.2, -10), (-0.45, -0.80, 1.5, 8), (0.0, -0.86, 1.45, -6), (0.45, -0.84, 1.35, 10), (0.82, -0.70, 1.05, -8))):
        t.lingua(x, y, h, 0.30, g, 0.5 if k % 2 else -0.5, k + 2)
    t.pezzo(pezzo('drago'), 0.0, 0.0, 1.62, toni=creta(FUOCO), chiaro=1.0, filo=(1.0, 0.42, 0.08), forte=1.2, bordo=0.95)


@icona('carica', tema='fulmine', fuoco=(0.4, 0.0), pennellata=8, largo=1.6)
def _(t):
    for k, (y, x0, l, w) in enumerate(((0.62, -1.1, 0.9, 0.030), (0.30, -1.1, 0.6, 0.020), (0.02, -1.1, 0.75, 0.036), (-0.30, -1.1, 0.55, 0.022), (-0.62, -1.1, 0.95, 0.030))):
        t.tratto([(x0, y), (x0 + l, y + 0.02)], w, 0.002, AZZURRO, BIANCO, 0.6)
    t.saetta((-1.0, 0.86), (-0.10, 0.30), AZZURRO, 3, 0.030, 1, 0.2, 0.7)
    t.saetta((-1.0, -0.82), (-0.20, -0.46), AZZURRO, 6, 0.030, 1, 0.2, 0.7)
    t.pezzo(pezzo('lama_carica'), 0.04, 0.0, 1.60, specchia=True, filo=(0.5, 0.75, 1.0), forte=1.2)


@icona('giudizio_tuoni', tema='tempesta', fuoco=(0.0, -0.3), suprema=True)
def _(t):
    for k, (x0, x1, y1, w) in enumerate(((-0.86, -0.66, -0.55, 0.05), (-0.50, -0.40, -0.86, 0.04), (0.56, 0.46, -0.86, 0.04), (0.90, 0.70, -0.55, 0.05))):
        t.saetta((x0, 0.86), (x1, y1), AZZURRO, 3 + k * 3, w, 1, 0.15)
    t.pezzo(pezzo('spada'), 0.0, -0.10, 1.86, 180, toni=[(0, (0.10, 0.16, 0.52)), (0.4, (0.44, 0.70, 1.0)), (0.75, (0.90, 0.98, 1.0)), (1, BIANCO)], chiaro=1.15, filo=(0.45, 0.70, 1.0), forte=1.5)
    t.alone(0, -0.88, 0.5, (0.65, 0.85, 1.0), 1.0, 0.4)
    nubi = [(-0.92, 0.88, 0.34), (0.92, 0.90, 0.34), (-0.52, 1.02, 0.30), (0.52, 1.03, 0.30), (0.0, 1.10, 0.28)]
    t.fumo(nubi, (0.72, 0.78, 1.0), (0.10, 0.10, 0.30), 2, orlo=(0.5, 0.66, 1.0))


@icona('falciata_sella', tema='fulmine', fuoco=(0.2, 0.2))
def _(t):
    t.falce(0.10, -0.55, 1.42, 150, 18, 0.34, AZZURRO, BIANCO, seme=3, coda=0.6)
    t.pezzo(pezzo('cavallo_lama'), -0.02, -0.16, 1.70, filo=(0.5, 0.72, 1.0))
    t.ferro()


@icona('carica_travolgente', tema='fulmine', fuoco=(0.0, 0.2), largo=1.6)
def _(t):
    t.raggi(0, 0.25, (0.55, 0.74, 1.0), 0.9, 13, 0.3, 1.6, 4, 0.45)
    t.pezzo(pezzo('addosso_lama'), 0.02, 0.02, 2.05, filo=(0.5, 0.72, 1.0), forte=1.2)
    nubi = [(-0.72, -0.80, 0.34), (0.72, -0.82, 0.34), (-0.36, -0.98, 0.28), (0.36, -0.98, 0.28), (0.0, -1.04, 0.24)]
    t.fumo(nubi, (0.86, 0.88, 1.0), (0.22, 0.22, 0.42), 4)
    t.ferro()


@icona('impennata_ferro', tema='fulmine', fuoco=(0.1, 0.1), largo=1.5)
def _(t):
    t.onda(0.42, 0.34, 0.52, 0.040, AZZURRO, BIANCO)
    t.raggi(0.42, 0.34, (0.55, 0.74, 1.0), 0.8, 11, 0.2, 1.3, 4)
    t.pezzo(pezzo('impenna_lama'), 0.04, 0.02, 1.92, filo=(0.5, 0.72, 1.0), forte=1.2)
    t.stella(0.52, 0.36, 0.40)
    t.ferro()


@icona('galoppo_tuono', tema='fulmine', fuoco=(0.2, 0.2), pennellata=8, largo=1.5)
def _(t):
    t.saetta((-0.62, 1.05), (-0.42, -0.72), AZZURRO, 4, 0.050, 2, 0.16)
    t.saetta((0.70, 1.05), (0.80, -0.68), AZZURRO, 9, 0.045, 2, 0.16)
    t.saetta((0.10, 1.05), (0.16, 0.55), AZZURRO, 12, 0.040, 1, 0.14)
    t.pezzo(pezzo('galoppo_lama'), 0.02, 0.0, 0, largo=1.92, filo=(0.5, 0.72, 1.0), forte=1.2)
    t.ferro()


# ==================================================================== l'Ombra
VIOLA = (0.72, 0.38, 1.0)
CREMISI = (1.0, 0.14, 0.22)
FUMO = ((0.58, 0.42, 0.82), (0.07, 0.03, 0.14))


@icona('colpo_rapido', tema='ombra', fuoco=(0.2, 0.2))
def _(t):
    t.falce(-0.95, -0.70, 1.75, 88, 24, 0.17, VIOLA, BIANCO, seme=1, coda=0.5)
    t.falce(-1.15, -0.95, 1.60, 80, 22, 0.13, VIOLA, BIANCO, seme=4, coda=0.5, forza=0.8)
    t.pezzo(pezzo('pugnale'), 0.10, 0.02, 1.92, -46, filo=(0.75, 0.40, 1.0), chiaro=1.35, forte=1.3)
    t.stella(0.66, 0.66, 0.36, (0.86, 0.66, 1.0))


@icona('ventaglio', tema='ombra', fuoco=(0.0, -0.2), largo=1.5)
def _(t):
    t.falce(0.0, -0.86, 1.52, 168, 12, 0.18, VIOLA, (1.0, 0.90, 1.0), seme=2, coda=0.25, forza=0.9)
    for g in (62, -62, 31, -31, 0):
        a = np.radians(90 + g)
        t.pezzo(pezzo('pugnale'), np.cos(a) * 0.66, -0.86 + np.sin(a) * 0.74, 1.18, g, filo=(0.70, 0.36, 1.0), chiaro=1.3)
    t.scintille(10, 0, -0.86, 1.3, 1.7, VIOLA, 3, 0.12, 0.014, 30, 150)


@icona('taglio_netto', tema='ombra', fuoco=(0.0, 0.0), largo=1.4)
def _(t):
    # la maschera spaccata in due da un taglio solo: le due metà scivolano lungo il filo
    m = ritaglio('maschera')
    u, v = giro(X, Y, 52)
    sopra_ = liscio(-PX, PX, v)
    dx, dy = np.cos(np.radians(52)) * 0.10, np.sin(np.radians(52)) * 0.10
    t.pezzo(m, -dx - 0.03, -dy + 0.02, 1.42, filo=(0.75, 0.35, 1.0), svela=1 - sopra_)
    t.pezzo(m, dx - 0.03, dy + 0.06, 1.42, filo=(0.75, 0.35, 1.0), svela=sopra_)
    t.tratto([(-0.80, -1.02), (0.80, 1.02)], 0.052, 0.012, VIOLA, BIANCO, 1.3)
    t.scintille(14, 0.0, 0.0, 0.2, 0.8, VIOLA, 6, 0.14, 0.015, 20, 84)
    t.stella(-0.46, -0.58, 0.44, (0.9, 0.7, 1.0))


@icona('colpo_gola', tema='sangue', fuoco=(0.1, 0.0))
def _(t):
    # la voce esce, e la lama la taglia
    for k, r in enumerate((0.52, 0.80, 1.08)):
        for da, a in ((118, 172), (196, 250)):
            t.onda(0.92, 0.04, r, 0.034, (1.0, 0.55, 0.50), (1.0, 0.92, 0.86), 1.0, 0, da, a, 0.95 - 0.12 * k)
    t.falce(0.0, 1.55, 1.66, 226, 306, 0.13, CREMISI, (1.0, 0.90, 0.80), seme=5, coda=0.45)
    t.pezzo(pezzo('pugnale'), 0.0, 0.02, 1.96, -92, filo=(1.0, 0.25, 0.25), chiaro=1.4, forte=1.2)
    for x, y, r in ((-0.20, -0.56, 0.085), (0.16, -0.72, 0.105), (0.52, -0.58, 0.075)):
        t.goccia(x, y, r, (0.95, 0.05, 0.09))


@icona('taglio_finale', tema='veleno', fuoco=(0.0, 0.3), largo=1.2)
def _(t):
    # la vipera: due occhi nel buio, e due pugnali per zanne
    for q in (-1, 1):
        t.occhio(q * 0.40, 0.60, 0.34, (0.72, 1.0, 0.22), (0.12, 0.50, 0.06), q * 20, 0.12)
    for x, g in ((-0.34, 175), (0.34, 185)):
        t.pezzo(pezzo('pugnale'), x, -0.18, 1.50, g, specchia=x > 0, filo=(0.4, 0.9, 0.2), chiaro=1.35, forte=0.7)
    for x, y, r in ((-0.46, -0.90, 0.085), (0.46, -0.90, 0.085), (-0.44, -0.62, 0.050), (0.44, -0.60, 0.050)):
        t.goccia(x, y, r, (0.46, 0.96, 0.16))


@icona('danza_lame', tema='ombra', largo=1.5)
def _(t):
    for k in range(6):
        a = 60 * k + 10
        t.falce(0, 0, 0.98, a + 92, a + 38, 0.20, VIOLA, (1.0, 0.92, 1.0), seme=k, coda=0.5, forza=0.9)
    for k in range(6):
        a = 60 * k + 10
        t.pezzo(pezzo('pugnale'), np.cos(np.radians(a)) * 0.50, np.sin(np.radians(a)) * 0.50, 0.98, a - 90, filo=(0.7, 0.36, 1.0), chiaro=1.35)
    t.stella(0, 0, 0.30, (0.9, 0.7, 1.0), BIANCO, 45)


@icona('passo_ombra', 'nell_ombra', tema='ombra', fuoco=(0.2, 0.1), largo=1.5)
def _(t):
    p = pezzo('ombra_passo')
    for x, a in ((-0.62, 0.34), (-0.36, 0.55)):
        t.pezzo(p, x, -0.02, 1.62, toni=VIOLE, chiaro=1.2, bordo=0.2, a=a)
    t.pezzo(p, 0.10, 0.0, 1.72, filo=(0.75, 0.40, 1.0), chiaro=1.15, forte=1.4)
    nubi = [(-0.90, -0.62, 0.36), (-0.55, -0.86, 0.34), (-0.12, -0.96, 0.28), (0.40, -0.98, 0.26), (0.86, -0.92, 0.28)]
    t.fumo(nubi, *FUMO, 3, 0.94, orlo=(0.62, 0.32, 0.95))


@icona('freccia_perforante', tema='luce', fuoco=(0.3, 0.3), pennellata=45)
def _(t):
    # passa tre cerchi d'oro e non rallenta
    f = [(0.34, 0.34, 0.50), (0.02, 0.02, 0.62), (-0.32, -0.32, 0.74)]
    for x, y, r in f:
        t.onda(x, y, r, 0.040, ORO, ORO_C, 0.34, -45, 0, 180)
    t.tratto([(-1.0, -1.0), (0.5, 0.5)], 0.004, 0.050, (1.0, 0.80, 0.36), ORO_C, 0.8)
    t.pezzo(pezzo('freccia'), 0.12, 0.12, 2.05, -45, filo=(1.0, 0.8, 0.35), forte=1.2)
    for x, y, r in f:
        t.onda(x, y, r, 0.040, ORO, ORO_C, 0.34, -45, 180, 360)
    t.stella(0.80, 0.80, 0.44, ORO_C)


@icona('pioggia_frecce', tema='vento', fuoco=(0.2, 0.4), pennellata=62)
def _(t):
    for x, y, l, a in ((-0.80, 0.40, 1.0, 0.55), (0.86, 0.66, 1.0, 0.55), (0.18, 0.86, 1.0, 0.55), (-0.40, 0.10, 1.5, 1.0), (0.56, 0.04, 1.6, 1.0), (0.06, -0.24, 1.8, 1.0)):
        g = 180 - 24
        d = np.array([np.sin(np.radians(24)), np.cos(np.radians(24))])
        t.tratto([(x + d[0] * (l * 0.5 + 0.5), y + d[1] * (l * 0.5 + 0.5)), (x, y)], 0.002, 0.026, (0.46, 0.94, 1.0), BIANCO, 0.4 * a, piena=a)
        t.pezzo(pezzo('freccia'), x, y, l, g, filo=(0.4, 0.9, 1.0), forte=a, a=a)


@icona('ala_vento', tema='vento', fuoco=(-0.1, 0.2), largo=1.5)
def _(t):
    t.falce(0.20, -0.20, 1.10, 220, 40, 0.20, (0.40, 0.90, 1.0), BIANCO, seme=3, coda=0.6, forza=0.8)
    t.pezzo(pezzo('ala'), -0.02, 0.06, 0, largo=1.85, toni=creta([(0, (0.04, 0.22, 0.34)), (0.4, (0.24, 0.68, 0.80)), (0.75, (0.80, 0.98, 1.0)), (1, BIANCO)]), filo=(0.4, 0.9, 1.0), forte=1.3)
    for x, y, g in ((-0.62, -0.62, 40), (0.10, -0.74, 70), (0.66, -0.56, 110)):
        t.petalo(x, y, 0.36, 0.075, g, [(0, (0.30, 0.66, 0.76)), (1, BIANCO)])


@icona('velo_ombra', tema='ombra', fuoco=(0.0, 0.2), largo=1.6)
def _(t):
    t.pezzo(pezzo('ombra_busto'), 0.0, -0.06, 1.95, filo=(0.72, 0.36, 1.0), chiaro=1.15, forte=1.3)
    nubi = [(-0.98, -0.40, 0.38), (0.98, -0.44, 0.38), (-0.74, -0.80, 0.40), (0.74, -0.82, 0.40), (-0.30, -0.98, 0.32), (0.28, -1.0, 0.32)]
    t.fumo(nubi, *FUMO, 5, 0.95, orlo=(0.62, 0.32, 0.95))


@icona('mille_ombre', tema='ombra', fuoco=(0.0, 0.1), largo=1.5, suprema=True)
def _(t):
    p = pezzo('ombra_mille')
    for x, h, a in ((-0.74, 1.35, 0.42), (0.74, 1.35, 0.42), (-0.42, 1.55, 0.62), (0.42, 1.55, 0.62)):
        t.pezzo(p, x, 0.02, h, toni=VIOLE, chiaro=1.25, specchia=x > 0, bordo=0.2, a=a)
    t.falce(0, -0.05, 1.0, 200, 20, 0.22, VIOLA, BIANCO, 0.42, -14, seme=2, coda=0.5, forza=0.9)
    t.pezzo(p, 0.0, -0.02, 1.80, filo=(0.80, 0.45, 1.0), chiaro=1.15, forte=1.6)


@icona('lame_galoppo', tema='ombra', fuoco=(0.2, 0.2))
def _(t):
    t.pezzo(pezzo('cavallo_ombra_lato'), -0.16, -0.18, 1.66, filo=(0.70, 0.36, 1.0), chiaro=1.6, forte=1.4)
    for x, y, g in ((0.40, 0.74, -78), (0.58, 0.24, -90), (0.46, -0.56, -104)):
        d = np.array([-np.sin(np.radians(g)), np.cos(np.radians(g))])
        t.tratto([(x - d[0] * 1.2, y - d[1] * 1.2), (x, y)], 0.002, 0.030, VIOLA, BIANCO, 0.6)
        t.pezzo(pezzo('pugnale'), x, y, 0.86, g, filo=(0.8, 0.45, 1.0), chiaro=1.4)
    t.ferro()


@icona('passaggio_tagliente', tema='sangue', fuoco=(0.1, 0.1), pennellata=8, largo=1.5)
def _(t):
    t.pezzo(pezzo('galoppo_ombra'), 0.0, 0.06, 0, largo=1.90, filo=(1.0, 0.25, 0.30), chiaro=1.6, forte=1.4)
    t.falce(0.0, 1.45, 2.02, 226, 316, 0.13, CREMISI, (1.0, 0.92, 0.84), seme=5, coda=0.45)
    t.ferro()


@icona('agguato_buio', tema='ombra', fuoco=(0.0, 0.2), largo=1.4)
def _(t):
    t.fumo([(-0.62, 0.40, 0.44), (0.66, 0.44, 0.42), (0.0, 0.76, 0.42)], (0.42, 0.28, 0.62), (0.05, 0.02, 0.10), 6, 0.9, orlo=(0.5, 0.25, 0.8))
    t.pezzo(pezzo('cavallo_ombra'), 0.06, -0.10, 1.72, filo=(0.75, 0.38, 1.0), chiaro=1.55, forte=1.5)
    nubi = [(-0.86, -0.34, 0.40), (0.92, -0.46, 0.36), (-0.44, -0.84, 0.36), (0.40, -0.90, 0.36)]
    t.fumo(nubi, *FUMO, 3, 0.95, orlo=(0.62, 0.32, 0.95))
    t.ferro()


@icona('branco_ombre', tema='ombra', fuoco=(0.3, 0.2), pennellata=8, largo=1.5)
def _(t):
    p = pezzo('cavallo_ombra_lato')
    for x, y, h, a in ((-0.62, 0.36, 1.10, 0.75), (-0.26, 0.14, 1.36, 0.88)):
        t.pezzo(p, x, y, h, toni=VIOLE, chiaro=1.9, filo=(0.7, 0.36, 1.0), forte=0.9, a=a)
    t.pezzo(p, 0.12, -0.20, 1.66, filo=(0.8, 0.45, 1.0), chiaro=1.7, forte=1.4)
    t.ferro()


# ==================================================================== il Monaco
BRONZI = [(0, (0.12, 0.05, 0.03)), (0.3, (0.48, 0.24, 0.09)), (0.6, (0.92, 0.60, 0.24)), (0.85, (1.0, 0.88, 0.56)), (1, (1.0, 1.0, 0.90))]
PUGNI = [(0, (0.14, 0.03, 0.01)), (0.35, (0.66, 0.22, 0.04)), (0.65, (1.0, 0.56, 0.13)), (0.88, (1.0, 0.86, 0.44)), (1, (1.0, 0.98, 0.82))]
ARANCIO = (1.0, 0.50, 0.10)


def fiamme(t, x, y, r, quante, alta, larga, seme=0, da=0.0, a=360.0, piega=0.6):
    for k in range(quante):
        g = da + (a - da) * (k + 0.5) / quante
        t.lingua(x + np.cos(np.radians(g)) * r, y + np.sin(np.radians(g)) * r, alta * (1.0 if k % 2 else 0.74), larga, g - 90, piega, k + seme)


@icona('pugno_ferro', tema='chi', largo=1.6)
def _(t):
    t.raggi(0, 0, (1.0, 0.72, 0.26), 1.1, 13, 0.4, 1.6, 3, 0.42)
    fiamme(t, 0, 0, 0.52, 11, 0.50, 0.17, 2)
    t.onda(0, 0, 0.74, 0.034, ORO, ORO_C)
    t.pezzo(pezzo('pugno'), 0.0, -0.04, 1.60, toni=creta(PUGNI), chiaro=1.0, filo=(1.0, 0.72, 0.26), forte=1.2, bordo=0.95)
    t.stella(-0.24, 0.36, 0.34, ORO_C)


@icona('calcio_gru', tema='chi', fuoco=(0.2, 0.0))
def _(t):
    t.falce(-0.30, -0.10, 1.16, 250, 382, 0.36, ARANCIO, ORO_C, seme=2, coda=0.5)
    t.pezzo(pezzo('monaco_calcio'), -0.02, 0.02, 1.80, filo=(1.0, 0.62, 0.18), chiaro=1.1)
    t.stella(0.82, 0.20, 0.40, ORO_C)


@icona('calcio_volante', tema='chi', fuoco=(0.3, 0.1), pennellata=14, largo=1.5)
def _(t):
    for k, (y, l, w) in enumerate(((0.30, 1.35, 0.26), (-0.06, 1.55, 0.30), (-0.42, 1.20, 0.24))):
        t.lingua(0.45, y, l, w, 88 + 5 * (k - 1), 0.25 * (k - 1), k + 3, a=0.95)
    t.pezzo(pezzo('monaco_volo'), 0.02, 0.0, 1.76, filo=(1.0, 0.62, 0.18), chiaro=1.1, forte=1.2)
    t.onda(0.86, 0.02, 0.34, 0.034, ORO, ORO_C, 2.0, 0)
    t.stella(0.86, 0.02, 0.44, ORO_C)


@icona('onda_chi', tema='chi', fuoco=(0.0, -0.1), largo=1.5)
def _(t):
    t.pezzo(pezzo('monaco_onda'), 0.0, 0.06, 1.90, filo=(1.0, 0.62, 0.18), chiaro=1.1)
    for k, r in enumerate((0.46, 0.68, 0.92)):
        t.onda(0.02, -0.34, r, 0.036 - 0.006 * k, ORO, ORO_C, 0.82, 0, forza=1.0 - 0.18 * k, piena=0.9 - 0.2 * k)
    t.alone(0.02, -0.34, 0.50, (1.0, 0.68, 0.22), 0.9)
    t.sfera(0.02, -0.34, 0.27, (1.0, 1.0, 0.86), (1.0, 0.80, 0.30), (0.94, 0.40, 0.06), 3, (1.0, 0.72, 0.3), 0.8, riflesso=0.5)


@icona('palmo_chi', tema='chi', largo=1.6)
def _(t):
    for k, r in enumerate((0.98, 0.76)):
        t.onda(0, 0, r, 0.040 - 0.008 * k, ORO, ORO_C, forza=0.95)
    t.raggi(0, 0, (1.0, 0.72, 0.26), 0.9, 13, 0.4, 1.6, 6, 0.45)
    t.pezzo(pezzo('palmo'), 0.0, 0.0, 1.62, toni=creta(ORI), chiaro=1.0, filo=(1.0, 0.62, 0.16), forte=1.4, bordo=0.95)


@icona('raffica', tema='chi', fuoco=(0.3, 0.0), pennellata=6, largo=1.5)
def _(t):
    p = pezzo('pugno_lato')
    for k, (x, y, h, a) in enumerate(((-0.30, 0.66, 0.86, 0.8), (-0.24, -0.66, 0.86, 0.8), (0.12, 0.34, 1.02, 0.92), (0.16, -0.38, 1.02, 0.92), (0.34, 0.0, 1.36, 1.0))):
        t.tratto([(x - 1.9, y), (x, y)], 0.004, h * 0.19, (1.0, 0.46, 0.08), ORO_C, 0.35 * a, piena=0.75 * a)
        t.pezzo(p, x, y, h, -90, toni=creta(PUGNI), chiaro=1.0, filo=(1.0, 0.62, 0.18), a=a, forte=a)
    t.stella(0.95, 0.06, 0.40, ORO_C)


@icona('pelle_bronzo', tema='terra', fuoco=(0.0, 0.2), largo=1.5)
def _(t):
    t.raggi(0, 0.1, (1.0, 0.72, 0.30), 0.7, 13, 0.4, 1.6, 2, 0.48)
    t.pezzo(pezzo('monaco_bronzo'), 0.0, -0.10, 1.98, toni=BRONZI, chiaro=1.12, filo=(1.0, 0.66, 0.24), forte=1.2)
    t.stella(-0.34, 0.52, 0.30, ORO_C)
    t.stella(0.42, -0.10, 0.22, ORO_C)


@icona('meditazione', tema='cura', fuoco=(0.0, 0.1), largo=1.5)
def _(t):
    t.alone(0, 0.10, 0.75, (0.40, 1.0, 0.70), 0.55)
    t.onda(0, 0.08, 0.80, 0.030, (0.40, 1.0, 0.70), BIANCO)
    t.onda(0, 0.08, 0.94, 0.014, (0.40, 1.0, 0.70), None, piena=0.7)
    t.pezzo(pezzo('monaco_quieto'), 0.0, 0.06, 1.74, filo=(0.4, 1.0, 0.7), chiaro=1.08, forte=1.2)
    t.loto(0.0, -1.02, 0.56, GIADE, [(0, (0.02, 0.20, 0.16)), (0.6, (0.10, 0.52, 0.40)), (1, (0.60, 0.96, 0.74))])


@icona('respiro_drago', tema='chi', largo=1.6)
def _(t):
    t.alone(0, 0, 0.8, (1.0, 0.50, 0.10), 0.5)
    fiamme(t, 0, 0, 0.52, 13, 0.56, 0.21, 4, piega=0.9)
    t.alone(0, 0, 0.44, (1.0, 0.66, 0.20), 0.5)
    t.pezzo(pezzo('draghetto'), 0.0, 0.0, 0, largo=1.86, toni=[(0, (0.16, 0.03, 0.01)), (0.3, (0.62, 0.22, 0.03)), (0.62, (1.0, 0.70, 0.18)), (1, (1.0, 0.97, 0.76))], chiaro=1.05, filo=(1.0, 0.6, 0.14), forte=1.2, bordo=0.95)


@icona('drago_celeste', tema='chi', fuoco=(0.1, 0.2), largo=1.6, suprema=True)
def _(t):
    t.raggi(0.1, 0.1, (1.0, 0.80, 0.34), 1.0, 13, 0.3, 1.7, 2, 0.42)
    t.pezzo(pezzo('drago_oro'), 0.0, 0.02, 1.82, toni=creta(ORI), chiaro=1.0, filo=(1.0, 0.66, 0.18), forte=1.3, bordo=0.95)
    nubi = [(-0.92, -0.76, 0.34), (0.92, -0.80, 0.32), (-0.46, -0.96, 0.30), (0.46, -0.98, 0.30), (0.0, -1.06, 0.26)]
    t.fumo(nubi, (1.0, 0.92, 0.70), (0.56, 0.24, 0.08), 2, 0.95, orlo=(1.0, 0.8, 0.4))


@icona('onda_ardente', tema='chi', fuoco=(0.2, 0.0))
def _(t):
    t.pezzo(pezzo('cavallo_monaco'), -0.42, -0.16, 1.62, filo=(1.0, 0.62, 0.18), chiaro=1.1)
    fiamme(t, -1.05, -0.40, 1.44, 9, 0.52, 0.17, 3, -38, 62, 0.5)
    t.falce(-1.05, -0.40, 1.60, -46, 66, 0.17, ARANCIO, ORO_C, seme=2, coda=0.25)
    t.ferro()


@icona('zoccoli_fiamma', tema='chi', fuoco=(0.0, -0.4), pennellata=8, largo=1.5)
def _(t):
    for x, h, g, k in ((-0.72, 0.85, 14, 1), (-0.44, 0.62, 24, 2), (-0.10, 0.50, 20, 3), (0.24, 0.62, 16, 4), (0.62, 0.92, 12, 5), (0.88, 0.60, 6, 6)):
        t.lingua(x, -0.92, h, 0.20, g, 0.4, k)
    t.pezzo(pezzo('galoppo_monaco'), 0.0, 0.16, 0, largo=1.92, filo=(1.0, 0.62, 0.18), chiaro=1.15, forte=1.1)
    for x, h, g, k in ((-0.62, 0.42, 20, 7), (0.40, 0.46, 18, 8), (0.72, 0.40, 14, 9), (-0.30, 0.30, 16, 10)):
        t.lingua(x, -0.94, h, 0.15, g, 0.4, k)
    t.ferro()


@icona('balzo_gru', tema='chi', fuoco=(0.0, 0.2), largo=1.5)
def _(t):
    ali = [(0, (0.60, 0.08, 0.02)), (0.4, (1.0, 0.40, 0.06)), (0.75, (1.0, 0.80, 0.28)), (1, (1.0, 0.98, 0.80))]
    t.pezzo(pezzo('ala'), -0.34, 0.46, 0, largo=1.25, gira=14, toni=creta(ali), chiaro=1.0, filo=(1.0, 0.5, 0.1), specchia=True)
    t.pezzo(pezzo('galoppo_monaco'), 0.02, -0.04, 0, largo=1.86, gira=16, filo=(1.0, 0.62, 0.18), chiaro=1.15)
    t.falce(0.1, -1.55, 1.45, 150, 40, 0.10, ARANCIO, ORO_C, seme=2, coda=0.4)
    t.stella(0.80, 0.52, 0.34, ORO_C)
    t.ferro()


@icona('ruota_sole', tema='chi', largo=1.6)
def _(t):
    t.alone(0, 0, 0.9, (1.0, 0.50, 0.08), 0.6)
    fiamme(t, 0, 0, 0.60, 14, 0.52, 0.17, 3, piega=1.3)
    t.onda(0, 0, 0.62, 0.075, (0.94, 0.56, 0.12), ORO_C)
    for k in range(8):
        a = np.radians(45 * k + 12)
        t.tratto([(np.cos(a) * 0.20, np.sin(a) * 0.20), (np.cos(a) * 0.60, np.sin(a) * 0.60)], 0.050, 0.030, (0.96, 0.60, 0.14), ORO_C, 0.2)
    t.sfera(0, 0, 0.23, (1.0, 1.0, 0.82), (1.0, 0.80, 0.26), (0.94, 0.40, 0.05), 3, (1.0, 0.6, 0.16), 0.7, riflesso=0)
    t.ferro()


# ==================================================================== il Mistico
CIELI = [(0, (0.10, 0.20, 0.55)), (0.4, (0.40, 0.70, 1.0)), (0.75, (0.86, 0.98, 1.0)), (1, BIANCO)]


@icona('benedizione_astri', tema='cielo', fuoco=(0.0, 0.3), largo=1.6)
def _(t):
    t.raggi(0, 0.25, (0.60, 0.84, 1.0), 0.7, 11, 0.4, 1.6, 1, 0.48)
    t.pezzo(pezzo('mistico_busto'), 0.0, -0.18, 1.80, filo=(0.55, 0.85, 1.0), forte=1.1)
    for k, g in enumerate(range(-20, 201, 44)):
        a = np.radians(g)
        t.stella(np.cos(a) * 0.86, 0.10 + np.sin(a) * 0.80, 0.24 if k % 2 else 0.32, ORO_C if k % 2 else (0.8, 0.94, 1.0))


@icona('dardo_luce', tema='luce', fuoco=(0.3, 0.3), pennellata=45)
def _(t):
    t.lingua(0.50, 0.50, 2.0, 0.26, 135, 0.0, 3, [(0, (0.60, 0.26, 0.02)), (0.3, (1.0, 0.62, 0.12)), (0.65, (1.0, 0.90, 0.46)), (1, BIANCO)])
    t.alone(0.24, 0.24, 0.55, (1.0, 0.88, 0.5), 0.7)
    t.pezzo(pezzo('cristallo'), 0.22, 0.22, 1.62, -45, toni=[(0, (0.62, 0.32, 0.04)), (0.45, (1.0, 0.80, 0.30)), (0.8, (1.0, 0.97, 0.76)), (1, BIANCO)], chiaro=1.05, filo=(1.0, 0.86, 0.44), forte=1.2)
    t.stella(0.62, 0.62, 0.56, ORO_C)


@icona('lancia_luce', tema='luce', fuoco=(0.2, 0.2), pennellata=45)
def _(t):
    for d in (-0.30, 0.30):
        t.tratto([(-1.0 + d, -1.0 - d), (0.30 + d, 0.30 - d)], 0.002, 0.026, ORO, ORO_C, 0.5)
    t.onda(0.40, 0.40, 0.46, 0.036, ORO, ORO_C, 0.34, -45)
    t.pezzo(pezzo('lancia'), 0.0, 0.0, 2.45, -45, toni=creta(ORI), chiaro=1.0, filo=(1.0, 0.86, 0.44), forte=1.5, bordo=0.9)
    t.stella(0.80, 0.80, 0.46, ORO_C)


@icona('passo_luce', tema='luce', fuoco=(0.2, 0.0), largo=1.6)
def _(t):
    p = pezzo('mistico_passo')
    for x, a in ((-0.62, 0.30), (-0.34, 0.50)):
        t.pezzo(p, x, 0.0, 1.62, toni=[(0, (0.60, 0.34, 0.06)), (0.5, (1.0, 0.76, 0.32)), (1, (1.0, 0.96, 0.76))], chiaro=1.1, bordo=0.1, a=a)
    t.pezzo(p, 0.14, 0.0, 1.76, filo=(1.0, 0.90, 0.55), forte=1.5)
    t.scintille(16, -0.6, 0.0, 0.2, 0.7, ORO_C, 4, 0.12, 0.014, 100, 260)
    t.stella(0.62, 0.56, 0.36, ORO_C)


@icona('sigillo_silenzio', tema='cielo', fuoco=(0.0, 0.1), largo=1.4)
def _(t):
    # un cartiglio di carta che arde di fuoco azzurro; i segni non sono di nessuna lingua
    azzurro = [(0, (0.02, 0.10, 0.50)), (0.25, (0.08, 0.36, 1.0)), (0.6, (0.46, 0.84, 1.0)), (1, BIANCO)]
    for x, y, h, g, k in ((-0.50, -0.50, 0.9, 16, 1), (0.50, -0.50, 0.9, -16, 2), (-0.44, 0.10, 0.9, 12, 3), (0.44, 0.10, 0.9, -12, 4), (-0.16, 0.50, 0.62, 6, 5), (0.18, 0.50, 0.66, -6, 6)):
        t.lingua(x, y, h, 0.22, g, 0.3 if x > 0 else -0.3, k, azzurro)
    u, v = giro(X, Y, 6)
    u = u + 0.035 * np.sin(v * 3.2 + 0.6)
    rosa = (fbm(X * 9, Y * 9, 2) - 0.5) * 0.05
    e = np.minimum(0.44 - np.abs(u), 0.82 - np.abs(v)) + rosa
    t.buio(0.8 * liscio(-0.07, 0.0, e))
    carta = 0.62 + 0.26 * liscio(-0.5, 0.4, -u + v * 0.4) + (fbm(u * 5, v * 9, 3) - 0.5) * 0.30 - 0.5 * liscio(0.10, 0.0, e)
    t.sopra(scala(np.clip(carta, 0, 1), [(0, (0.36, 0.24, 0.14)), (0.4, (0.80, 0.66, 0.42)), (0.8, (0.98, 0.91, 0.72)), (1, (1.0, 0.98, 0.90))]), liscio(0.0, 0.012, e))
    cornice = np.abs(np.minimum(0.44 - np.abs(u), 0.82 - np.abs(v)) - 0.075)
    t.sopra((0.74, 0.13, 0.10), liscio(0.016, 0.006, cornice) * (e > 0.02) * 0.95)

    def segno(punti, w):
        q = [(px * np.cos(np.radians(6)) - py * np.sin(np.radians(6)), px * np.sin(np.radians(6)) + py * np.cos(np.radians(6))) for px, py in punti]
        t.tratto(q, w, w * 0.45, (0.70, 0.08, 0.07), None, 0.0)
    r = np.hypot(u, v - 0.40)
    t.sopra((0.70, 0.08, 0.07), liscio(0.036, 0.020, np.abs(r - 0.17)) * (e > 0.05))
    segno([(-0.24, 0.40), (0.25, 0.40)], 0.034)                       # il cerchio della bocca, chiuso da una riga
    segno([(0.0, 0.16), (0.02, -0.62)], 0.036)
    segno([(-0.24, 0.02), (0.22, 0.06)], 0.034)
    segno([(-0.20, -0.18), (0.18, -0.14)], 0.028)
    segno([(-0.06, -0.26), (-0.26, -0.56)], 0.030)
    segno([(0.06, -0.26), (0.26, -0.54)], 0.030)


@icona('tocco_curativo', 'benedizione', tema='cura', fuoco=(0.0, 0.0), largo=1.5)
def _(t):
    t.raggi(0, -0.10, (0.50, 1.0, 0.74), 0.7, 11, 0.3, 1.6, 4, 0.46)
    t.alone(0, 0.05, 0.62, (0.90, 1.0, 0.70), 0.7)
    rosa = [(0, (0.10, 0.50, 0.38)), (0.35, (0.36, 0.90, 0.64)), (0.7, (0.86, 1.0, 0.84)), (1, BIANCO)]
    t.loto(0.0, -0.60, 1.05, rosa, [(0, (0.04, 0.34, 0.26)), (0.5, (0.20, 0.74, 0.52)), (1, (0.74, 1.0, 0.80))])
    t.alone(0, -0.05, 0.34, (1.0, 0.98, 0.72), 0.9)
    t.stella(0.0, 0.10, 0.62, (1.0, 0.96, 0.72), BIANCO)
    for x, y, r in ((-0.60, 0.50, 0.17), (0.62, 0.56, 0.15), (-0.30, 0.80, 0.12), (0.34, 0.84, 0.10)):
        t.stella(x, y, r, (0.8, 1.0, 0.8))


@icona('collera_cielo', tema='tempesta', fuoco=(0.0, 0.6), largo=1.5, suprema=True)
def _(t):
    t.alone(0, 0.80, 0.70, (1.0, 0.86, 0.46), 0.9)
    t.raggi(0, 0.95, (1.0, 0.86, 0.50), 0.8, 13, 0.3, 2.1, 5, 0.46)
    for x, y, h, g, a in ((-0.76, -0.10, 1.05, 170, 0.8), (0.78, -0.06, 1.05, 190, 0.8), (-0.40, -0.26, 1.35, 175, 0.95), (0.42, -0.22, 1.35, 185, 0.95), (0.0, -0.30, 1.72, 180, 1.0)):
        t.pezzo(pezzo('lancia'), x, y, h, g, toni=creta(ORI), chiaro=1.0, filo=(1.0, 0.86, 0.44), forte=1.1 * a, a=a)
    t.alone(0, -0.98, 0.5, (1.0, 0.9, 0.6), 0.9, 0.35)
    nubi = [(-0.94, 0.74, 0.36), (0.94, 0.76, 0.36), (-0.60, 0.94, 0.32), (0.60, 0.96, 0.32)]
    t.fumo(nubi, (0.92, 0.90, 0.96), (0.14, 0.14, 0.36), 2, orlo=(1.0, 0.86, 0.5), luce=(0.6, -0.5))


@icona('dardi_astri', tema='cielo', fuoco=(0.3, 0.2), pennellata=18, largo=1.5)
def _(t):
    for x, y, h in ((0.18, 0.60, 0.86), (0.46, 0.06, 1.05), (0.20, -0.50, 0.86)):
        t.lingua(x + 0.16, y + 0.04, 1.35, 0.13, 104, 0.0, 3, [(0, (0.04, 0.14, 0.60)), (0.3, (0.16, 0.50, 1.0)), (0.65, (0.60, 0.92, 1.0)), (1, BIANCO)])
        t.pezzo(pezzo('cristallo'), x, y, h, -76, toni=CIELI, chiaro=1.05, filo=(0.5, 0.85, 1.0), forte=1.2)
        t.stella(x + h * 0.40, y + h * 0.10, 0.26, ORO_C)
    t.ferro()


@icona('velo_stelle', tema='cielo', fuoco=(0.1, 0.2), largo=1.6)
def _(t):
    t.pezzo(pezzo('cavallo_mistico'), -0.06, -0.20, 1.58, filo=(0.55, 0.85, 1.0), forte=1.1)
    r = np.hypot(X, Y + 0.30) / 1.08
    velo = liscio(0.70, 1.0, r) * liscio(1.0, 0.985, r)
    t.luce((0.40, 0.76, 1.0), velo * 0.9)
    t.onda(0.0, -0.30, 1.08, 0.026, (0.5, 0.85, 1.0), BIANCO, 1.0, 0, 0, 180)
    for g, q in ((22, 0.20), (48, 0.28), (74, 0.18), (100, 0.32), (128, 0.20), (154, 0.26)):
        t.stella(np.cos(np.radians(g)) * 0.98, -0.30 + np.sin(np.radians(g)) * 0.98, q, ORO_C if q > 0.24 else (0.8, 0.94, 1.0))
    t.ferro()


@icona('pioggia_stelle', tema='cielo', fuoco=(0.0, 0.3), pennellata=60, largo=1.6)
def _(t):
    for x, y, l, r in ((-0.62, 0.32, 0.8, 0.22), (0.70, 0.46, 0.8, 0.22), (0.06, 0.52, 0.7, 0.20), (-0.30, -0.30, 1.2, 0.38), (0.44, -0.18, 1.1, 0.34), (0.10, -0.72, 1.3, 0.30)):
        t.lingua(x, y, l, r * 0.40, -28, 0.0, 2, [(0, (0.06, 0.16, 0.66)), (0.3, (0.20, 0.56, 1.0)), (0.65, (0.70, 0.94, 1.0)), (1, BIANCO)])
        t.stella(x, y, r, ORO_C, BIANCO)
    t.ferro()


# ==================================================================== gli effetti
@icona('pelle_pietra', tema='terra', fuoco=(0.0, 0.2), largo=1.5)
def _(t):
    t.pezzo(pezzo('lama_busto'), 0.0, -0.16, 1.84, toni=[(0, (0.09, 0.07, 0.07)), (0.35, (0.36, 0.32, 0.30)), (0.7, (0.72, 0.66, 0.58)), (1, (0.98, 0.94, 0.84))], chiaro=1.12, filo=(1.0, 0.62, 0.26))
    t.crepa((0.10, 0.42), (-0.12, -0.40), (1.0, 0.52, 0.12), 3, 0.022, 0.18, 2)
    t.crepa((-0.52, -0.30), (-0.30, -0.86), (1.0, 0.52, 0.12), 5, 0.018, 0.18, 1)


@icona('fuoco_rapido', tema='luce', fuoco=(0.2, 0.0), pennellata=4, largo=1.5)
def _(t):
    for x, y, l in ((-0.02, 0.52, 1.35), (0.18, 0.0, 1.62), (-0.06, -0.52, 1.35)):
        t.tratto([(x - 1.6, y), (x, y)], 0.002, 0.040, (1.0, 0.78, 0.32), ORO_C, 0.6)
        t.pezzo(pezzo('freccia'), x, y, l, -90, filo=(1.0, 0.82, 0.4), forte=1.1)


@icona('spirito_tigre', tema='ira', fuoco=(0.1, 0.2), largo=1.6)
def _(t):
    for k, (x, h, g) in enumerate(((-0.86, 1.3, -8), (-0.44, 1.6, 6), (0.06, 1.7, -4), (0.52, 1.6, 8), (0.90, 1.2, -6))):
        t.lingua(x, -0.92, h, 0.30, g, 0.4 if k % 2 else -0.4, k + 1)
    t.pezzo(pezzo('tigre'), 0.0, -0.10, 1.84, filo=(1.0, 0.56, 0.14), chiaro=1.05, forte=1.2)


@icona('sigillo_interiore', tema='chi', largo=1.6)
def _(t):
    t.raggi(0, 0, (1.0, 0.74, 0.30), 0.8, 13, 0.3, 1.5, 4)
    t.onda(0, 0, 0.86, 0.026, ORO, ORO_C)
    t.pezzo(ritaglio('sigillo'), 0.0, 0.0, 1.46, filo=(1.0, 0.74, 0.28), chiaro=1.1, forte=1.2)


@icona('baluardo', tema='terra', fuoco=(0.0, 0.1), largo=1.5)
def _(t):
    t.raggi(0, 0, (1.0, 0.72, 0.34), 0.7, 11, 0.4, 1.6, 3)
    for x, g in ((-0.70, 12), (0.70, -12)):
        t.pezzo(pezzo('lastra_a' if x < 0 else 'lastra_b'), x, -0.06, 1.35, g, filo=(1.0, 0.5, 0.12), forte=0.6, chiaro=0.42, colore=1.5)
    t.pezzo(ritaglio('corazza_40'), 0.0, 0.02, 1.60, filo=(1.0, 0.72, 0.3), chiaro=1.1, forte=1.2)
    for x, h, g in ((-0.46, 0.42, 16), (0.46, 0.44, -16), (0.0, 0.34, 0)):
        t.pezzo(pezzo('lastra_b' if x < 0.1 else 'lastra_a'), x, -0.88, h, g, filo=(1.0, 0.5, 0.1), forte=0.6, chiaro=0.55, colore=1.4)


@icona('contraccolpo', tema='terra', fuoco=(0.0, 0.05), largo=1.5)
def _(t):
    # il lampo della Montagna: la pietra ha incassato, e quello che ha preso esce dalle crepe
    t.raggi(0, 0, (1.0, 0.70, 0.30), 0.9, 13, 0.5, 1.6, 5, 0.42)
    t.alone(0, 0, 0.90, (1.0, 0.46, 0.10), 0.55)
    # cinque spicchi di roccia che si staccano dal centro: fra l'uno e l'altro la luce
    centri = [(90, 0.40, 0.40), (162, 0.40, 0.38), (234, 0.42, 0.40), (306, 0.42, 0.40), (18, 0.40, 0.38)]
    for k, (a, d, r) in enumerate(centri):
        x, y = np.cos(np.radians(a)) * d, np.sin(np.radians(a)) * d
        t.sfera(x, y, r, (0.72, 0.62, 0.54), (0.34, 0.27, 0.24), (0.07, 0.05, 0.05), k + 3, (1.0, 0.55, 0.16), 1.8, riflesso=0)
    for k in range(5):
        a = np.radians(54 + 72 * k)
        t.crepa((0.0, 0.0), (np.cos(a) * 0.86, np.sin(a) * 0.86), (1.0, 0.48, 0.08), k + 5, 0.070, 0.16, 1, 1.0)
    t.stella(0.0, 0.0, 0.50, ORO, BIANCO, 18)
    t.alone(0.0, 0.0, 0.24, (1.0, 0.90, 0.60), 0.9)
    t.scintille(14, 0, 0, 0.74, 0.98, ORO, 4, 0.16, 0.020)


@icona('rugiada', tema='cura', fuoco=(0.0, 0.1), largo=1.5)
def _(t):
    # il lampo del Loto: la goccia che il fiore ha tenuto tutta la notte
    t.alone(0, 0.10, 0.80, (0.60, 1.0, 0.92), 0.55)
    rosa = [(0, (0.62, 0.10, 0.34)), (0.4, (0.98, 0.46, 0.66)), (0.75, (1.0, 0.82, 0.88)), (1, BIANCO)]
    t.loto(0.0, -0.74, 0.98, rosa, [(0, (0.40, 0.05, 0.24)), (0.5, (0.86, 0.34, 0.56)), (1, (1.0, 0.72, 0.82))])
    t.goccia(0.0, 0.12, 0.40, (0.30, 0.86, 0.94), 0, 2.0)
    t.stella(-0.12, 0.10, 0.34, (0.86, 1.0, 1.0), BIANCO)
    for x, y, r in ((-0.68, 0.56, 0.16), (0.66, 0.62, 0.18), (0.44, 0.88, 0.10), (-0.80, 0.10, 0.09)):
        t.stella(x, y, r, (0.8, 1.0, 0.95))


@icona('fonte_giada', tema='cura', fuoco=(0.0, 0.3), largo=1.5)
def _(t):
    # il lampo della Benedizione: la vasca di giada che trabocca quando uno dei suoi sta male
    t.raggi(0, 0.10, (0.60, 1.0, 0.80), 0.8, 11, 0.3, 1.6, 7, 0.46)
    t.alone(0, 0.20, 0.70, (0.80, 1.0, 0.80), 0.8)
    acqua = (0.62, 1.0, 0.90)
    for largo, alto, forte in ((0.62, 0.52, 0.030), (0.34, 0.72, 0.038)):
        for v in (-1, 1):
            q = np.linspace(0, 1, 26)
            t.tratto([(v * largo * u, -0.08 + alto * (4 * u * (1 - u)) ** 0.8 if u > 0.0 else -0.08) for u in q], forte, forte * 0.55, acqua, BIANCO, 0.45)
    t.goccia(0.0, 0.66, 0.19, (0.40, 0.96, 0.80), 0, 2.0)
    giada = [(0, (0.01, 0.14, 0.12)), (0.35, (0.06, 0.46, 0.34)), (0.7, (0.34, 0.90, 0.62)), (1, (0.88, 1.0, 0.92))]
    t.tornito(0.0, -0.48, 0.84, [(0, 0.40), (0.10, 0.44), (0.20, 0.18), (0.34, 0.24), (0.62, 0.66), (0.86, 0.84), (1.0, 0.88)], giada, (0.90, 0.14))
    t.onda(0, -0.07, 0.86, 0.040, acqua, BIANCO, 0.16)
    t.alone(0, -0.05, 0.60, (0.76, 1.0, 0.90), 0.8, 0.3)
    for x, y, r in ((-0.70, 0.58, 0.17), (0.72, 0.52, 0.15), (0.0, 0.94, 0.12)):
        t.stella(x, y, r, (0.8, 1.0, 0.85))


@icona('marchio_morte', tema='sangue', fuoco=(0.0, 0.1), largo=1.4)
def _(t):
    t.fumo([(-0.56, 0.30, 0.46), (0.56, 0.34, 0.46), (0.0, 0.66, 0.44), (-0.50, -0.50, 0.42), (0.52, -0.48, 0.42)], (0.72, 0.08, 0.12), (0.10, 0.01, 0.03), 4, 0.85, orlo=(1.0, 0.2, 0.16))
    t.teschio(0.0, 0.0, 0.80, [(0, (0.16, 0.03, 0.05)), (0.4, (0.66, 0.40, 0.34)), (0.75, (0.98, 0.84, 0.72)), (1, (1.0, 0.98, 0.92))])


@icona('stordimento', '__stordito', tema='luce', largo=1.6)
def _(t):
    t.vortice(0, 0, 1.05, (0.90, 0.62, 0.16), (1.0, 0.92, 0.60), 2, 4.2, 20, 0.62, 8, 3, 0.9, 0.7)
    t.onda(0, 0, 0.72, 0.022, ORO, ORO_C, 0.46, 10)
    for g, r in ((200, 0.34), (262, 0.44), (322, 0.38), (30, 0.24), (90, 0.20), (148, 0.24)):
        u, v = np.cos(np.radians(g)) * 0.72, np.sin(np.radians(g)) * 0.72 * 0.46
        x, y = u * np.cos(np.radians(10)) - v * np.sin(np.radians(10)), u * np.sin(np.radians(10)) + v * np.cos(np.radians(10))
        t.stella(x, y, r * 1.25, ORO_C, BIANCO, 0, 1.0, 8)


@icona('ben_riposato', tema='notte', fuoco=(0.0, -0.3), largo=1.4)
def _(t):
    t.alone(0, -0.20, 0.85, (1.0, 0.46, 0.10), 0.75)
    for x, y, r in ((-0.70, 0.70, 0.10), (0.62, 0.78, 0.12), (0.84, 0.36, 0.07), (-0.86, 0.20, 0.07)):
        t.stella(x, y, r, (0.9, 0.9, 1.0))
    toni = [(0, (0.10, 0.04, 0.02)), (0.5, (0.46, 0.24, 0.11)), (1, (0.94, 0.62, 0.32))]
    t.legno((-0.70, -0.52), (0.52, -0.78), 0.115, toni)
    for x, h, w, g, k in ((-0.24, 0.92, 0.22, 8, 2), (0.26, 0.98, 0.22, -8, 4), (0.0, 1.38, 0.30, 0, 1)):
        t.lingua(x, -0.60, h, w, g, 0.3 if x > 0 else -0.3, k)
    t.legno((0.72, -0.50), (-0.52, -0.82), 0.125, toni)
    t.scintille(12, 0, -0.2, 0.5, 1.1, ORO, 4, 0.07, 0.014, 50, 130)


@icona('favore_santuario', tema='luce', fuoco=(0.0, 0.1), largo=1.5)
def _(t):
    for q in (-1, 1):
        for k, r in enumerate((0.74, 0.94)):
            t.onda(0, -0.05, r, 0.026 - 0.005 * k, ORO, ORO_C, 1.0, 0, (150 if q < 0 else -30), (210 if q < 0 else 30), 1.0)
    t.onda(0, 0.80, 0.13, 0.040, (0.78, 0.44, 0.12), ORO_C)
    t.sfera(0.0, -0.76, 0.13, (1.0, 0.92, 0.6), (0.80, 0.48, 0.14), (0.24, 0.10, 0.03), 1, None, 0.3)
    t.tornito(0.0, 0.0, 1.40, [(0.0, 0.62), (0.05, 0.60), (0.14, 0.50), (0.40, 0.44), (0.68, 0.40), (0.84, 0.31), (0.94, 0.17), (1.0, 0.06)],
        [(0, (0.20, 0.08, 0.02)), (0.4, (0.72, 0.42, 0.10)), (0.75, (1.0, 0.82, 0.36)), (1, (1.0, 0.99, 0.82))], (0.10, 0.17, 0.46, 0.74))
    t.stella(-0.20, 0.36, 0.34, ORO_C)


@icona('squilibrio', '__squilibrato', tema='ira', largo=1.5)
def _(t):
    # la guardia che si spezza
    t.raggi(0.06, 0.04, (1.0, 0.66, 0.30), 1.0, 13, 0.2, 1.5, 6, 0.42)
    m = pezzo('scudo')
    x0 = 0.13 * np.sin(Y * 9) + 0.07 * np.sin(Y * 23 + 1) + 0.10 * Y
    destra = liscio(-PX, PX, X - x0)
    t.pezzo(m, -0.15, -0.02, 1.46, 9, filo=(1.0, 0.5, 0.2), svela=liscio(PX, -PX, X + 0.12 - x0))
    t.pezzo(m, 0.17, 0.03, 1.46, -9, filo=(1.0, 0.5, 0.2), svela=liscio(-PX, PX, X - 0.12 - x0))
    t.alone(0.03, 0.0, 0.30, (1.0, 0.80, 0.42), 0.9)
    t.scintille(16, 0.02, 0.0, 0.2, 0.9, ORO, 5, 0.15, 0.018)
    t.stella(0.02, 0.04, 0.50, ORO_C)


@icona('occasione', 'occhio_falco', tema='luce', fuoco=(0.0, 0.0), largo=1.5)
def _(t):
    t.raggi(0, 0, (1.0, 0.86, 0.42), 0.9, 13, 0.3, 1.5, 2, 0.46)
    t.occhio(0.0, 0.0, 0.96, (1.0, 0.78, 0.16), (0.66, 0.26, 0.02), -6, 0.15)
    t.stella(0.52, 0.42, 0.40, ORO_C)


@icona('ginseng_p', 'ginseng_m', 'ginseng_g', tema='sangue', largo=1.5)
def _(t):
    t.pezzo(ritaglio('ginseng_g'), 0, 0, 1.6, filo=(1.0, 0.4, 0.3))


@icona('loto_p', 'loto_m', 'loto_g', tema='cielo', largo=1.5)
def _(t):
    t.pezzo(ritaglio('loto_g'), 0, 0, 1.6, filo=(0.5, 0.8, 1.0))


# ==================================================================== il foglio
def dipingi(nome):
    f, tema, fuoco, pennellata, largo, suprema = ICONE[nome]
    dentro, fuori, _ = TEMI[tema]
    t = Tela(dentro, fuori, fuoco, abs(hash_(nome)) % 6, pennellata, largo)
    f(t)
    c = t.finita()
    c = misto(c, pennella(c, 2), 0.55)
    k = N // LATO
    # in riga d'aria: un filo di luce in alto e d'ombra in basso dà lo spessore
    c = c * (1 + 0.16 * liscio(0.90, 0.99, Y) - 0.30 * liscio(-0.90, -0.99, Y))[..., None]
    p = c.reshape(LATO, k, LATO, k, 3).mean((1, 3))
    sf = np.stack([sfuma(p[..., q], 1.1) for q in range(3)], -1)
    p = np.clip(p + (p - sf) * 0.55, 0, 1)
    return nome, (np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8), (p * 255 + 0.5).astype(np.uint8)


def hash_(s):
    n = 7
    for q in s:
        n = (n * 131 + ord(q)) % 1000003
    return n


def main():
    global PEZZI
    arg = sys.argv[1:]
    solo = arg[arg.index('--solo') + 1].split(',') if '--solo' in arg else list(ICONE)
    PEZZI = Path(arg[0]) if arg and not arg[0].startswith('--') else PEZZI
    with ProcessPoolExecutor(2) as px:
        fatte = list(px.map(dipingi, solo))
    if '--prova' in arg:
        co = min(8, len(fatte))
        ri = -(-len(fatte) // co)
        lato = 240
        out = Image.new('RGB', (co * (lato + 8), ri * (lato + 8 + 64)), (24, 24, 34))
        for i, (_n, grande, piccola) in enumerate(fatte):
            x, y = i % co * (lato + 8) + 4, i // co * (lato + 72) + 4
            out.paste(Image.fromarray(grande).resize((lato, lato), Image.LANCZOS), (x, y))
            q = Image.fromarray(piccola)
            out.paste(q.resize((56, 56), Image.LANCZOS), (x, y + lato + 4))
            out.paste(q.resize((44, 44), Image.LANCZOS), (x + 64, y + lato + 4))
            out.paste(q.resize((28, 28), Image.LANCZOS), (x + 116, y + lato + 4))
        out.save(arg[arg.index('--prova') + 1])
        print(len(fatte), 'icone', out.size)
        return
    co = 12
    dove = RADICE / 'godot/texture/icone_tecniche.png'
    celle = {}
    vecchio = Image.open(dove).convert('RGB') if '--aggiungi' in arg else None
    if vecchio:
        celle = json.loads((RADICE / 'godot/dati/icone_tecniche.json').read_text())['celle']
    libera = max(celle.values(), default=-1) + 1
    for n, _g, _p in fatte:
        if n not in celle:
            celle[n] = libera
            libera += 1
    out = Image.new('RGB', (co * LATO, -(-libera // co) * LATO))
    if vecchio:
        out.paste(vecchio, (0, 0))
    for n, _g, piccola in fatte:
        out.paste(Image.fromarray(piccola), (celle[n] % co * LATO, celle[n] // co * LATO))
    out.save(dove, optimize=True)
    (RADICE / 'godot/dati/icone_tecniche.json').write_text(json.dumps({'lato': LATO, 'colonne': co, 'celle': celle, 'supreme': [n for n in celle if ICONE[n][5]]}, separators=(',', ':')) + '\n')
    print(f'{len(fatte)} icone, {out.size[0]}×{out.size[1]}, {dove.stat().st_size / 1e6:.2f} MB')


if __name__ == '__main__':
    main()
