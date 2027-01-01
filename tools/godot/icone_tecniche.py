"""Le icone delle tecniche, delle auree e degli effetti: i pezzi veri del gioco (armi, figure nel colpo, destrieri, draghi di luce) dentro una pittura fatta coi numeri.

    tools/banco/scena.sh foto_tecniche pezzi                                     # ritrae i pezzi: $BANCO/foto/pezzi/<id>.png
    python3 tools/godot/icone_tecniche.py $BANCO/foto/pezzi                     # scrive godot/texture/icone_tecniche.png e godot/dati/icone_tecniche.json
    tools/banco/importa.sh
    [--solo squarcio,eclissi] [--prova foglio.png]                               # solo alcune, in un foglio grande da guardare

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
    'tomba': ((0.20, 0.34, 0.12), (0.03, 0.05, 0.03), (0.50, 1.0, 0.30)),
    'tempesta': ((0.16, 0.20, 0.56), (0.02, 0.02, 0.12), (0.50, 0.70, 1.0)),
}
ORO = (1.0, 0.76, 0.26)
ORO_C = (1.0, 0.94, 0.66)
ICONE = {}
UGUALI = {'agguato': 'nell_ombra'}          # effetti che usano la figura di un altro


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
    t.sopra(scala(k, [(0, (0.34, 0.02, 0.03)), (0.45, (0.80, 0.12, 0.06)), (0.8, (1.0, 0.46, 0.16)), (1, (1.0, 0.84, 0.56))]), np.clip(k * 1.5, 0, 1))
    t.sfera(0.0, 0.0, 0.565, (0.13, 0.08, 0.17), (0.05, 0.03, 0.08), (0.015, 0.01, 0.03), 5, None, 0.35, riflesso=0)
    t.onda(0, 0, 0.565, 0.018, (1.0, 0.50, 0.46), BIANCO, forza=1.2)
    t.stella(0.40, 0.42, 0.42, (1.0, 0.62, 0.55), BIANCO, 45)


@icona('scintilla', tema='luce', largo=1.5)
def _(t):
    t.raggi(0, 0, (1.0, 0.86, 0.42), 1.0, 14, 0.2, 1.4, 1)
    t.stella(0, 0, 0.60, ORO, ORO_C, 45)
    t.stella(0, 0, 0.98, (1.0, 0.84, 0.36), BIANCO, 0)
    t.alone(0, 0, 0.22, (1.0, 0.98, 0.86), 1.2)
    t.scintille(14, 0, 0, 0.42, 0.80, ORO, 2, 0.13, 0.016)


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


@icona('furia_tempesta', 'tempesta_imminente', tema='fulmine', fuoco=(0.0, 0.2))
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
        w = w * (0.80 + 0.45 * rum(s * 15.0, 0.5, k))
        t.luce((0.50, 0.05, 0.03), 0.22 * np.exp(-np.maximum(d - w, 0) / 0.05))
        t.sopra(scala(np.clip(d / np.maximum(w, 1e-3) + (rum(s * 26.0, d * 40.0, 3) - 0.5) * 0.35, 0, 1), [(0, (0.10, 0.0, 0.01)), (0.45, (0.38, 0.01, 0.02)), (0.78, (0.74, 0.08, 0.05)), (1, (0.96, 0.52, 0.34))]), liscio(PX, -PX, d - w))
    t.goccia(-0.62, -0.78, 0.095, (0.92, 0.06, 0.08))
    t.goccia(0.30, -0.84, 0.080, (0.92, 0.06, 0.08))


@icona('veleno', tema='veleno', largo=1.5)
def _(t):
    # il teschio vero, con la bava verde che gli cola dai denti
    t.alone(0, 0.1, 0.9, (0.34, 0.62, 0.16), 0.9)
    bava = (0.36, 0.60, 0.12)
    for x, y0, y1, w in ((-0.34, -0.20, -0.74, 0.050), (-0.10, -0.30, -0.92, 0.062), (0.16, -0.30, -0.66, 0.046), (0.38, -0.18, -0.86, 0.054)):
        t.tratto([(x, y0), (x + 0.02, y1)], w, w * 0.45, bava, None, 0.5)
        t.goccia(x + 0.02, y1 - 0.02, w * 1.45, bava, 0, 1.9)
    t.pezzo(pezzo('teschio_fronte'), 0.0, 0.16, 1.50, filo=(0.42, 0.62, 0.20), forte=1.2, chiaro=0.95)


# ==================================================================== la Lama
FUOCO = [(0, (0.10, 0.015, 0.01)), (0.25, (0.52, 0.07, 0.02)), (0.55, (0.92, 0.30, 0.05)), (0.8, (1.0, 0.62, 0.20)), (1, (1.0, 0.88, 0.60))]
ORI = [(0, (0.18, 0.07, 0.02)), (0.35, (0.62, 0.32, 0.06)), (0.65, (1.0, 0.74, 0.22)), (1, (1.0, 0.98, 0.80))]
GHIACCI = [(0, (0.03, 0.08, 0.30)), (0.35, (0.12, 0.38, 0.92)), (0.7, (0.50, 0.86, 1.0)), (1, (1.0, 1.0, 1.0))]
VIOLE = [(0, (0.02, 0.01, 0.04)), (0.35, (0.13, 0.06, 0.24)), (0.7, (0.38, 0.24, 0.56)), (1, (0.80, 0.72, 0.84))]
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
    for k, (x, h, g, w) in enumerate(((-0.90, 1.5, -10, 0.20), (-0.62, 1.1, 6, 0.15), (-0.34, 1.7, -4, 0.22), (-0.06, 1.3, 8, 0.16), (0.24, 1.6, -6, 0.20), (0.56, 1.2, 8, 0.16), (0.86, 1.5, -8, 0.20))):
        t.lingua(x, -1.20, h, w, g, 0.5 if k % 2 else -0.5, k + 2)
    t.pezzo(pezzo('drago'), 0.0, 0.06, 1.62, toni=creta([(0, (0.04, 0.01, 0.01)), (0.38, (0.30, 0.03, 0.015)), (0.66, (0.84, 0.20, 0.04)), (0.88, (1.0, 0.56, 0.18)), (1, (1.0, 0.86, 0.58))]), chiaro=0.94,
        filo=(1.0, 0.42, 0.08), forte=1.2, bordo=0.95)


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
    t.pezzo(pezzo('spada'), 0.0, -0.10, 1.86, 180, toni=FREDDO, chiaro=1.05, filo=(0.45, 0.70, 1.0), forte=1.5)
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
CREMISI = (0.90, 0.10, 0.10)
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


@icona('pioggia_frecce', tema='vento', fuoco=(0.2, 0.4), pennellata=62)
def _(t):
    for x, y, l, a in ((-0.80, 0.40, 1.0, 0.55), (0.86, 0.66, 1.0, 0.55), (0.18, 0.86, 1.0, 0.55), (-0.40, 0.10, 1.5, 1.0), (0.56, 0.04, 1.6, 1.0), (0.06, -0.24, 1.8, 1.0)):
        g = 180 - 24
        d = np.array([np.sin(np.radians(24)), np.cos(np.radians(24))])
        t.tratto([(x + d[0] * (l * 0.5 + 0.5), y + d[1] * (l * 0.5 + 0.5)), (x, y)], 0.002, 0.026, (0.74, 0.62, 0.42), BIANCO, 0.4 * a, piena=a)
        t.pezzo(pezzo('freccia'), x, y, l, g, filo=(0.9, 0.74, 0.46), forte=a, a=a)


@icona('ala_vento', tema='vento', fuoco=(-0.1, 0.2), largo=1.5)
def _(t):
    t.falce(0.20, -0.20, 1.10, 220, 40, 0.20, (0.74, 0.60, 0.38), BIANCO, seme=3, coda=0.6, forza=0.8)
    t.pezzo(pezzo('ala'), -0.02, 0.06, 0, largo=1.85, toni=creta(PENNE), chiaro=0.96, filo=(0.9, 0.74, 0.46), forte=1.2)
    for x, y, g in ((-0.62, -0.62, 40), (0.10, -0.74, 70), (0.66, -0.56, 110)):
        t.petalo(x, y, 0.36, 0.075, g, [(0, (0.10, 0.08, 0.06)), (1, (0.66, 0.56, 0.40))])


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


# ==================================================================== il Mietitore
MANO = [(0, (0.04, 0.015, 0.01)), (0.4, (0.26, 0.11, 0.07)), (0.78, (0.64, 0.38, 0.25)), (1, (0.94, 0.74, 0.54))]
PENNE = [(0, (0.025, 0.02, 0.018)), (0.4, (0.17, 0.13, 0.10)), (0.75, (0.52, 0.42, 0.30)), (1, (0.92, 0.84, 0.66))]          # penne di falco
FREDDO = [(0, (0.03, 0.035, 0.05)), (0.4, (0.20, 0.25, 0.34)), (0.75, (0.58, 0.63, 0.68)), (1, (0.96, 0.92, 0.82))]          # il ferro quando gli corre dentro la folgore
ROSSO = (1.0, 0.16, 0.08)
ROSSO_C = (1.0, 0.62, 0.42)
AVORIO = (1.0, 0.92, 0.74)
SANGUI = [(0, (0.07, 0.005, 0.005)), (0.28, (0.38, 0.018, 0.015)), (0.58, (0.80, 0.08, 0.035)), (0.84, (0.98, 0.36, 0.12)), (1, (1.0, 0.76, 0.46))]
NERI = [(0, (0.02, 0.01, 0.02)), (0.5, (0.11, 0.07, 0.09)), (0.85, (0.32, 0.20, 0.22)), (1, (0.72, 0.42, 0.38))]
BRACI = [(0, (0.12, 0.005, 0.005)), (0.35, (0.62, 0.05, 0.02)), (0.7, (0.98, 0.34, 0.09)), (1, (1.0, 0.82, 0.52))]
TERRA = ((0.40, 0.27, 0.19), (0.06, 0.03, 0.03))


def fiamme(t, x, y, r, quante, alta, larga, seme=0, da=0.0, a=360.0, piega=0.6, toni=BRACI):
    for k in range(quante):
        g = da + (a - da) * (k + 0.5) / quante
        t.lingua(x + np.cos(np.radians(g)) * r, y + np.sin(np.radians(g)) * r, alta * (1.0 if k % 2 else 0.74), larga, g - 90, piega, k + seme, toni)


def luna(t, x, y, r, col=(0.90, 0.10, 0.05), seme=3):
    """La luna del giorno della messe: rossa, coi crateri, e un alone che le sta addosso."""
    t.alone(x, y, r * 1.6, col, 0.55)
    t.sfera(x, y, r, (0.96, 0.46, 0.24), (0.58, 0.07, 0.035), (0.07, 0.006, 0.008), seme, (1.0, 0.24, 0.12), 1.5, (-0.35, 0.5), 0)


def catena(t, p0, p1, quanti, r, col=(0.62, 0.58, 0.55)):
    for k in range(quanti):
        q = (k + 0.5) / quanti
        x, y = p0[0] + (p1[0] - p0[0]) * q, p0[1] + (p1[1] - p0[1]) * q
        g = np.degrees(np.arctan2(p1[1] - p0[1], p1[0] - p0[0]))
        t.onda(x, y, r, r * 0.30, col, AVORIO, 0.62 if k % 2 == 0 else 0.24, g, forza=0.8, piena=1.0)


@icona('falciata', tema='sangue', fuoco=(0.2, 0.2))
def _(t):
    t.falce(-0.70, -0.75, 1.62, 100, 4, 0.30, ROSSO, AVORIO, seme=2, coda=0.55)
    t.pezzo(pezzo('falce'), 0.02, -0.02, 2.05, -24, filo=(1.0, 0.24, 0.12), chiaro=1.35, forte=1.2)
    for x, y, r in ((0.62, -0.46, 0.085), (0.80, -0.16, 0.060), (0.34, -0.72, 0.065)):
        t.goccia(x, y, r, (0.92, 0.05, 0.04), 30)


@icona('mulinello', tema='sangue', fuoco=(0.0, -0.1), largo=1.5)
def _(t):
    t.falce(0, -0.24, 1.02, 190, -10, 0.26, ROSSO, AVORIO, 0.40, 8, seme=4, coda=0.4, forza=0.75, meta='dietro')
    t.pezzo(pezzo('mie_giro'), -0.06, 0.06, 1.72, filo=(1.0, 0.24, 0.12), chiaro=1.25, forte=1.2)
    t.falce(0, -0.24, 1.02, 370, 176, 0.30, ROSSO, AVORIO, 0.40, 8, seme=2, coda=0.5, meta='davanti')


@icona('mietitura', tema='sangue', fuoco=(0.2, 0.0), pennellata=45, largo=1.5)
def _(t):
    # la stessa falce in tre istanti, l'ultimo davanti: dove è passata resta il taglio
    for g, a in ((58, 0.30), (20, 0.55)):
        t.pezzo(pezzo('falce'), -0.10 - 0.20 * np.sin(np.radians(g)), -0.16 + 0.10 * np.cos(np.radians(g)), 2.0, g, toni=SANGUI, chiaro=0.80, a=a, bordo=0.3)
    t.falce(-0.34, -0.62, 1.42, 128, 8, 0.26, ROSSO, AVORIO, seme=3, coda=0.55)
    t.pezzo(pezzo('falce'), 0.04, -0.12, 2.0, -22, filo=(1.0, 0.24, 0.12), chiaro=1.25, forte=1.2)
    t.scintille(12, 0.46, 0.20, 0.1, 0.6, ROSSO_C, 5, 0.16, 0.020, -60, 60)


@icona('balzo_corvo', tema='sangue', fuoco=(0.2, 0.1), pennellata=14, largo=1.6)
def _(t):
    for k, (y, l) in enumerate(((0.52, 1.0), (0.10, 1.25), (-0.34, 1.05))):
        t.tratto([(-1.2, y - 0.12), (-1.2 + l, y)], 0.002, 0.040, ROSSO, AVORIO, 0.5)
    for s, g in ((1, 30), (-1, -24)):
        t.pezzo(pezzo('ala'), -0.34, 0.34 * s, 0, largo=1.30, gira=g + 12, toni=NERI, chiaro=1.0, filo=(1.0, 0.16, 0.08), forte=0.8, specchia=True, bordo=0.6)
    t.pezzo(pezzo('teschio_corvo_lato'), 0.30, 0.02, 0, largo=1.36, gira=24, specchia=True, filo=(1.0, 0.24, 0.12), forte=1.3)


@icona('uncino', tema='sangue', fuoco=(0.3, 0.2), pennellata=40, largo=1.5)
def _(t):
    t.alone(0.40, 0.40, 0.6, ROSSO, 0.45)
    catena(t, (-1.05, -1.05), (0.12, 0.12), 8, 0.135)
    t.pezzo(pezzo('falce_lama'), 0.24, 0.20, 1.62, -45, taglia=(0.0, 0.0, 1.0, 0.60), filo=(1.0, 0.22, 0.10), chiaro=1.35, forte=1.3)
    t.goccia(0.74, -0.44, 0.085, (0.92, 0.05, 0.04))
    t.goccia(0.50, -0.66, 0.060, (0.92, 0.05, 0.04))


@icona('decapitazione', tema='sangue', fuoco=(0.0, 0.1), largo=1.4)
def _(t):
    # il teschio e il filo che gli passa sotto
    t.raggi(0.0, 0.2, ROSSO, 0.8, 13, 0.3, 1.5, 4, 0.46)
    t.pezzo(pezzo('teschio'), 0.06, 0.28, 1.12, -8, filo=(1.0, 0.30, 0.16), chiaro=1.05, forte=1.2)
    t.falce(0.0, 1.25, 1.88, 228, 316, 0.12, ROSSO, AVORIO, seme=5, coda=0.4)
    t.fumo([(-0.62, -0.92, 0.30), (0.0, -1.0, 0.32), (0.62, -0.92, 0.30)], (0.62, 0.05, 0.05), (0.10, 0.01, 0.02), 4, 0.9, orlo=(1.0, 0.2, 0.1))
    for x, y, r in ((-0.20, -0.52, 0.075), (0.18, -0.66, 0.095), (0.48, -0.44, 0.060)):
        t.goccia(x, y, r, (0.92, 0.05, 0.04))


@icona('sudario', tema='tomba', fuoco=(0.0, 0.2), largo=1.6)
def _(t):
    t.pezzo(pezzo('mie_busto'), 0.0, -0.10, 2.02, toni=[(0, (0.05, 0.05, 0.06)), (0.35, (0.26, 0.25, 0.26)), (0.7, (0.62, 0.58, 0.54)), (1, (1.0, 0.96, 0.88))], chiaro=1.1, filo=(1.0, 0.30, 0.16), forte=0.9)
    # le catene che lo fasciano
    for y0, y1 in ((-0.10, -0.52), (-0.62, -0.20)):
        catena(t, (-1.05, y0), (1.05, y1), 11, 0.115, (0.50, 0.46, 0.44))


@icona('luna_sangue', tema='sangue', largo=1.6)
def _(t):
    r = np.hypot(X, Y)
    luna(t, 0, 0, 0.72)
    morso = liscio(0.70, 0.66, np.hypot(X - 0.30, Y - 0.20))
    t.buio(0.90 * morso * liscio(0.80, 0.70, r))
    t.falce(0, 0, 0.74, 96, 320, 0.10, ROSSO, AVORIO, seme=3, coda=0.3)
    for x, y, q in ((-0.42, -0.86, 0.075), (-0.10, -0.92, 0.100), (0.22, -0.84, 0.065)):
        t.goccia(x, y, q, (0.92, 0.05, 0.04))


@icona('patto_sangue', tema='sangue', fuoco=(0.0, 0.0), largo=1.5)
def _(t):
    # una goccia grande, e dentro il teschio che la reclama
    t.raggi(0, -0.1, ROSSO, 0.7, 11, 0.3, 1.6, 4, 0.46)
    t.goccia(0.0, -0.18, 0.62, (0.80, 0.03, 0.03), 0, 1.9)
    t.pezzo(pezzo('teschio_fronte'), 0.0, -0.26, 0.78, toni=[(0, (0.18, 0.0, 0.0)), (0.4, (0.62, 0.16, 0.12)), (0.8, (1.0, 0.74, 0.60)), (1, (1.0, 0.95, 0.88))], bordo=0.4, a=0.92)
    for x, y, q in ((-0.70, 0.36, 0.090), (0.72, 0.30, 0.080), (0.62, -0.72, 0.060), (-0.66, -0.66, 0.065)):
        t.goccia(x, y, q, (0.92, 0.05, 0.04))


@icona('ali_corvo', tema='sangue', fuoco=(0.0, 0.1), largo=1.6)
def _(t):
    luna(t, 0, 0.14, 0.66)
    for s in (False, True):
        q = 1 if s else -1
        t.pezzo(pezzo('ala'), -0.56 * q, 0.16, 0, largo=1.16, gira=16 * q, toni=NERI, chiaro=1.0, filo=(1.0, 0.16, 0.08), forte=0.7, specchia=not s, bordo=0.7)
    t.pezzo(pezzo('teschio_corvo'), 0.0, -0.16, 1.40, filo=(1.0, 0.24, 0.12), forte=1.3)


@icona('luna_rossa', tema='sangue', largo=1.7)
def _(t):
    t.raggi(0, 0, ROSSO, 0.9, 15, 0.4, 1.7, 3, 0.45)
    luna(t, 0, 0, 0.74)
    t.onda(0, 0, 0.755, 0.020, (1.0, 0.40, 0.20), AVORIO, forza=0.9)
    for x, y, h, g in ((-0.42, 0.10, 0.40, 14), (0.20, 0.34, 0.30, -10), (0.36, -0.22, 0.34, 6)):
        # tre corvi che le passano davanti
        for s in (-1, 1):
            t.falce(x + s * h * 0.42, y - h * 0.30, h * 0.52, 90 + 72 * s, 90 - 66 * s, 0.34, (0.03, 0.01, 0.02), (0.02, 0.0, 0.01), gira=g, seme=3, coda=0.3, forza=0.4)


@icona('grande_messe', tema='sangue', fuoco=(0.0, 0.3), largo=1.6, suprema=True)
def _(t):
    luna(t, 0.0, 0.30, 0.78)
    t.falce(-0.10, -0.55, 1.42, 160, 8, 0.20, ROSSO, AVORIO, seme=2, coda=0.5)
    t.pezzo(pezzo('mie_viso'), 0.0, -0.22, 1.86, filo=(1.0, 0.24, 0.12), chiaro=1.12, forte=1.5)
    t.fumo([(-0.92, -0.76, 0.34), (0.92, -0.80, 0.32), (-0.46, -0.98, 0.30), (0.46, -1.0, 0.30), (0.0, -1.08, 0.26)], (0.66, 0.08, 0.06), (0.10, 0.01, 0.02), 2, 0.95, orlo=(1.0, 0.24, 0.12))


@icona('solco', tema='sangue', fuoco=(0.2, 0.0))
def _(t):
    t.pezzo(pezzo('cavallo_mietitore'), -0.36, -0.16, 1.66, filo=(1.0, 0.26, 0.12), chiaro=1.35)
    t.falce(-1.05, -0.40, 1.74, -46, 66, 0.20, ROSSO, AVORIO, seme=2, coda=0.25)
    t.ferro()


@icona('zoccoli_pira', tema='sangue', fuoco=(0.0, -0.4), pennellata=8, largo=1.5)
def _(t):
    for x, h, g, k in ((-0.72, 0.85, 14, 1), (-0.44, 0.62, 24, 2), (-0.10, 0.50, 20, 3), (0.24, 0.62, 16, 4), (0.62, 0.92, 12, 5), (0.88, 0.60, 6, 6)):
        t.lingua(x, -0.92, h, 0.20, g, 0.4, k, BRACI)
    t.pezzo(pezzo('galoppo_mietitore'), 0.0, 0.14, 0, largo=1.92, filo=(1.0, 0.26, 0.12), chiaro=1.35, forte=1.2)
    for x, h, g, k in ((-0.62, 0.42, 20, 7), (0.40, 0.46, 18, 8), (0.72, 0.40, 14, 9), (-0.30, 0.30, 16, 10)):
        t.lingua(x, -0.94, h, 0.15, g, 0.4, k, BRACI)
    t.ferro()


@icona('calata_boia', tema='sangue', fuoco=(0.0, 0.2), largo=1.5)
def _(t):
    t.falce(0.55, 0.62, 1.56, 172, 262, 0.26, ROSSO, AVORIO, seme=2, coda=0.4)
    t.pezzo(pezzo('mie_balzo'), 0.10, 0.06, 1.80, -10, specchia=True, filo=(1.0, 0.26, 0.12), chiaro=1.25, forte=1.2)
    t.crepa((-0.30, -0.80), (0.95, -0.92), ROSSO, 3, 0.026, 0.16, 2)
    t.ferro()


@icona('ruota_falci', tema='sangue', largo=1.6)
def _(t):
    t.alone(0, 0, 0.8, ROSSO, 0.45)
    for k in range(3):
        a = 120 * k + 20
        t.falce(0, 0, 0.98, a + 118, a + 22, 0.18, ROSSO, AVORIO, seme=k, coda=0.5, forza=0.85)
        t.pezzo(pezzo('falce'), np.cos(np.radians(a)) * 0.42, np.sin(np.radians(a)) * 0.42, 1.22, a - 90, filo=(1.0, 0.24, 0.12), chiaro=1.45, forte=0.8)
    t.pezzo(pezzo('teschio_fronte'), 0, 0, 0.46, filo=(1.0, 0.3, 0.16))
    t.ferro()


# ==================================================================== il Negromante
VERDE = (0.40, 0.66, 0.18)
VERDE_C = (0.88, 1.0, 0.62)
ANIME = [(0, (0.02, 0.06, 0.02)), (0.25, (0.10, 0.28, 0.05)), (0.55, (0.36, 0.62, 0.16)), (0.82, (0.66, 0.78, 0.36)), (1, (0.92, 0.93, 0.66))]
FANTASMI = [(0, (0.01, 0.025, 0.01)), (0.4, (0.06, 0.16, 0.05)), (0.75, (0.34, 0.52, 0.20)), (1, (0.84, 0.88, 0.60))]


@icona('aura_anime', tema='tomba', fuoco=(0.0, 0.3), largo=1.6)
def _(t):
    t.raggi(0, 0.25, VERDE, 0.6, 11, 0.4, 1.6, 1, 0.48)
    for g in (150, 90, 30):
        a = np.radians(g)
        t.lingua(np.cos(a) * 0.80, 0.02 + np.sin(a) * 0.70, 0.46, 0.13, 0, 0.3, g, ANIME, a=0.8)
    t.pezzo(pezzo('neg_busto'), 0.0, -0.16, 1.86, filo=(0.46, 1.0, 0.24), chiaro=1.1, forte=1.2)
    for g, s in ((196, False), (344, True)):
        a = np.radians(g)
        t.pezzo(pezzo('teschio_rado'), np.cos(a) * 0.78, -0.20 + np.sin(a) * 0.40, 0.42, specchia=s, toni=FANTASMI, chiaro=1.1, filo=VERDE, bordo=0.3)


@icona('dardo_osso', tema='tomba', fuoco=(0.3, 0.3), pennellata=45)
def _(t):
    t.lingua(0.40, 0.40, 2.0, 0.24, 135, 0.0, 3, ANIME)
    t.pezzo(pezzo('costola'), 0.16, 0.16, 1.70, -52, filo=VERDE, chiaro=1.05, forte=1.4)
    t.scintille(12, 0.6, 0.6, 0.1, 0.5, VERDE, 5, 0.12, 0.016, 0, 90)


@icona('teschio_urlante', tema='tomba', fuoco=(0.2, 0.0), largo=1.5)
def _(t):
    fiamme(t, 0.12, -0.06, 0.40, 9, 1.05, 0.34, 3, 60, 250, 0.4, ANIME)
    t.pezzo(pezzo('teschio_urlo'), 0.10, -0.04, 1.50, 6, specchia=True, filo=VERDE, chiaro=1.0, forte=1.3)


@icona('lancia_osso', tema='tomba', fuoco=(0.0, -0.4), largo=1.5)
def _(t):
    # le costole escono dalla terra come lance
    t.alone(0, -0.80, 0.8, VERDE, 0.8, 0.5)
    for x, h, g, s in ((-0.62, 1.05, 14, False), (0.62, 1.05, -14, True), (-0.30, 1.40, 6, False), (0.34, 1.36, -8, True), (0.02, 1.86, 0, False)):
        t.pezzo(pezzo('costola'), x, -0.96 + h * 0.5, h, g, specchia=s, filo=VERDE, chiaro=1.0, forte=0.9)
    for x, h, g in ((-0.80, 0.42, 20), (0.80, 0.42, -20), (-0.28, 0.34, 8), (0.30, 0.34, -8)):
        t.pezzo(pezzo('lastra_a' if x < 0 else 'lastra_b'), x, -0.92, h, g, toni=[(0, (0.03, 0.03, 0.02)), (0.6, (0.24, 0.21, 0.15)), (1, (0.62, 0.70, 0.42))], filo=VERDE, forte=0.5)


@icona('passo_nebbia', tema='tomba', fuoco=(0.2, 0.0), largo=1.6)
def _(t):
    p = pezzo('neg_passo')
    for x, a in ((-0.60, 0.34), (-0.30, 0.55)):
        t.pezzo(p, x, 0.0, 1.62, specchia=True, toni=FANTASMI, chiaro=1.15, bordo=0.1, a=a)
    t.pezzo(p, 0.16, 0.0, 1.76, specchia=True, filo=VERDE, chiaro=1.15, forte=1.4)
    t.fumo([(-0.90, -0.62, 0.36), (-0.52, -0.86, 0.34), (-0.10, -0.98, 0.28), (0.42, -1.0, 0.26), (0.88, -0.94, 0.28)], (0.52, 0.72, 0.42), (0.05, 0.10, 0.05), 3, 0.92, orlo=VERDE)


@icona('mano_sepolta', tema='tomba', fuoco=(0.0, -0.3), largo=1.5)
def _(t):
    t.raggi(0, -0.8, VERDE, 0.9, 11, 0.3, 2.0, 4, 0.46)
    t.pezzo(pezzo('mano'), 0.0, 0.10, 1.66, 6, filo=VERDE, chiaro=1.02, forte=1.3)
    for x, h, g in ((-0.62, 0.62, 24), (0.62, 0.62, -24), (-0.24, 0.40, 10), (0.26, 0.42, -10), (-0.94, 0.4, 30), (0.94, 0.4, -30)):
        t.pezzo(pezzo('lastra_a' if x < 0 else 'lastra_b'), x, -0.86, h, g, toni=[(0, (0.03, 0.03, 0.02)), (0.6, (0.28, 0.24, 0.17)), (1, (0.66, 0.72, 0.44))], filo=VERDE, forte=0.6)


@icona('fauci_tomba', tema='tomba', fuoco=(0.0, -0.1), largo=1.5)
def _(t):
    # le costole si chiudono attorno a chi ci sta in mezzo, come una bocca
    t.alone(0, -0.15, 0.62, VERDE, 1.0)
    fiamme(t, 0, -0.55, 0.10, 5, 1.0, 0.22, 2, 40, 140, 0.3, ANIME)
    for x, h, g in ((0.40, 1.30, 4), (0.62, 1.52, -2), (0.84, 1.66, -10)):
        t.pezzo(pezzo('costola'), x, -0.10 + 0.04 * h, h, g, specchia=False, filo=VERDE, forte=0.7)
        t.pezzo(pezzo('costola'), -x, -0.10 + 0.04 * h, h, -g, specchia=True, filo=VERDE, forte=0.7)
    t.fumo([(-0.70, -0.98, 0.30), (0.0, -1.06, 0.30), (0.70, -0.98, 0.30)], *TERRA, 5, 0.95, orlo=VERDE)


@icona('evoca_servi', tema='tomba', fuoco=(0.0, 0.1), largo=1.5)
def _(t):
    t.raggi(0, -0.6, VERDE, 0.7, 11, 0.3, 2.0, 7, 0.46)
    for x, h, a in ((-0.56, 1.40, 0.9), (0.60, 1.40, 0.9)):
        t.pezzo(pezzo('scheletro'), x, 0.06, h, specchia=x > 0, filo=VERDE, chiaro=0.82, forte=0.8, a=a)
    t.pezzo(pezzo('scheletro'), 0.04, 0.0, 1.76, filo=VERDE, chiaro=1.05, forte=1.3)
    t.fumo([(-0.80, -0.96, 0.32), (-0.30, -1.04, 0.28), (0.26, -1.04, 0.28), (0.80, -0.96, 0.32)], (0.46, 0.60, 0.36), (0.05, 0.09, 0.05), 3, 0.92, orlo=VERDE)


@icona('trasfusione', 'benedizione', tema='tomba', fuoco=(0.0, 0.1), largo=1.5)
def _(t):
    # la vita passa di mano: il sangue scende, l'anima sale
    t.alone(0, 0.20, 0.60, VERDE, 0.8)
    fiamme(t, 0, 0.16, 0.24, 9, 0.52, 0.20, 5, 20, 160, 0.5, ANIME)
    t.goccia(0.0, 0.26, 0.34, (0.92, 0.05, 0.05), 0, 2.0)
    t.stella(-0.10, 0.34, 0.26, (1.0, 0.8, 0.7))
    for q in (-1, 1):
        t.pezzo(pezzo('mano'), 0.44 * q, -0.52, 1.10, 34 * q, specchia=q < 0, filo=VERDE, forte=1.0)


@icona('gabbia_ossa', 'scudo', tema='tomba', largo=1.5)
def _(t):
    t.alone(0, 0.06, 0.62, VERDE, 1.0)
    t.sfera(0, 0.08, 0.26, (1.0, 1.0, 0.86), (0.56, 1.0, 0.30), (0.06, 0.36, 0.06), 3, VERDE, 0.6, riflesso=0)
    t.pezzo(pezzo('gabbia'), 0.0, 0.0, 1.86, filo=VERDE, chiaro=1.05, forte=1.3, bordo=0.5)


@icona('ora_morti', tema='tomba', largo=1.6)
def _(t):
    # un orologio di teschi, con due ossa per lancette: manca un minuto
    t.raggi(0, 0, VERDE, 0.6, 13, 0.3, 1.5, 4, 0.46)
    t.onda(0, 0, 0.76, 0.050, (0.40, 0.30, 0.14), (0.86, 0.72, 0.42))
    for k in range(12):
        a = np.radians(30 * k)
        if k % 3 == 0:
            t.pezzo(pezzo('teschio_fronte'), np.sin(a) * 0.76, np.cos(a) * 0.76, 0.42, filo=VERDE, forte=0.8)
        else:
            t.sfera(np.sin(a) * 0.76, np.cos(a) * 0.76, 0.050, (1.0, 0.95, 0.8), (0.76, 0.68, 0.50), (0.2, 0.15, 0.1), k, None, 0.2)
    t.pezzo(pezzo('osso'), -0.05, 0.24, 0.62, 12, filo=VERDE, forte=0.8)
    t.pezzo(pezzo('osso'), -0.14, 0.12, 0.44, 48, filo=VERDE, forte=0.8)
    t.sfera(0, 0, 0.085, (1.0, 1.0, 0.8), (0.56, 1.0, 0.30), (0.06, 0.36, 0.06), 2, VERDE, 0.3)


@icona('signore_ossa', tema='tomba', fuoco=(0.0, 0.3), largo=1.6, suprema=True)
def _(t):
    t.raggi(0, 0.2, VERDE, 1.0, 13, 0.3, 1.8, 5, 0.44)
    fiamme(t, 0, 0.16, 0.50, 11, 0.62, 0.24, 2, 10, 170, 0.4, ANIME)
    for q in (-1, 1):
        t.pezzo(pezzo('mano'), 0.78 * q, -0.34, 1.06, 14 * q, specchia=q < 0, filo=VERDE, forte=0.9, chiaro=0.9)
    t.pezzo(pezzo('teschio_fronte'), 0.0, 0.12, 1.52, filo=VERDE, chiaro=1.05, forte=1.5)
    t.fumo([(-0.86, -0.92, 0.32), (0.86, -0.92, 0.32), (-0.34, -1.02, 0.30), (0.34, -1.02, 0.30)], (0.46, 0.62, 0.34), (0.05, 0.10, 0.04), 2, 0.95, orlo=VERDE)


@icona('teschio_cometa', tema='tomba', fuoco=(0.35, -0.35), pennellata=45, largo=1.7)
def _(t):
    for d, l, w in ((-0.24, 1.7, 0.22), (0.24, 1.7, 0.22), (0.0, 2.2, 0.40)):
        t.lingua(0.30 + d * 0.7, -0.26 + d * 0.7, l, w, 45, 0.1, 4, ANIME)
    t.pezzo(pezzo('teschio_urlo'), 0.24, -0.26, 1.16, 24, specchia=False, filo=VERDE, chiaro=1.05, forte=1.4)
    t.scintille(12, 0.30, -0.30, 0.55, 0.9, VERDE, 3, 0.14, 0.016, 200, 420)
    t.ferro()


@icona('dardi_ossa', tema='tomba', fuoco=(0.3, 0.2), pennellata=18, largo=1.5)
def _(t):
    for x, y, h in ((0.18, 0.60, 0.92), (0.40, 0.06, 1.14), (0.20, -0.50, 0.92)):
        t.lingua(x + 0.10, y + 0.02, 1.40, 0.13, 104, 0.0, 3, ANIME)
        t.pezzo(pezzo('costola'), x, y, h, -76, filo=VERDE, forte=1.1)
    t.ferro()


@icona('velo_anime', tema='tomba', fuoco=(0.1, 0.2), largo=1.6)
def _(t):
    t.pezzo(pezzo('cavallo_negromante'), -0.06, -0.20, 1.58, filo=VERDE, forte=1.1)
    t.onda(0.0, -0.30, 1.04, 0.070, VERDE, VERDE_C, 1.0, 0, 0, 180)
    for g, q in ((34, 0.32), (74, 0.28), (110, 0.32), (148, 0.28)):
        t.pezzo(pezzo('teschio_rado'), np.cos(np.radians(g)) * 0.94, -0.30 + np.sin(np.radians(g)) * 0.96, q, toni=FANTASMI, chiaro=1.2, filo=VERDE, bordo=0.3)
    t.ferro()


@icona('pioggia_ossa', tema='tomba', fuoco=(0.0, 0.3), pennellata=60, largo=1.6)
def _(t):
    for k, (x, y, h, p) in enumerate(((-0.62, 0.42, 0.62, 'costola'), (0.70, 0.52, 0.62, 'osso'), (0.10, 0.62, 0.50, 'costola'), (-0.34, -0.26, 1.0, 'osso'), (0.46, -0.16, 0.96, 'costola'), (0.04, -0.66, 0.62, 'teschio_rado'))):
        t.lingua(x, y, h * 1.5, h * 0.17, -28, 0.0, k, ANIME)
        t.pezzo(pezzo(p), x, y, h, 152 if p != 'teschio_rado' else 10, filo=VERDE, forte=0.9)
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
    for k, (x, h, g) in enumerate(((-0.90, 1.5, -8), (-0.60, 1.9, 6), (-0.20, 1.6, -4), (0.56, 1.9, 8), (0.92, 1.6, -6))):
        t.lingua(x, -1.20, h, 0.20, g, 0.4 if k % 2 else -0.4, k + 1)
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


@icona('marchio_morte', tema='sangue', fuoco=(0.0, 0.1), largo=1.4)
def _(t):
    t.fumo([(-0.56, 0.30, 0.46), (0.56, 0.34, 0.46), (0.0, 0.66, 0.44), (-0.50, -0.50, 0.42), (0.52, -0.48, 0.42)], (0.72, 0.08, 0.12), (0.10, 0.01, 0.03), 4, 0.85, orlo=(1.0, 0.2, 0.16))
    t.pezzo(pezzo('teschio'), 0.02, 0.02, 1.56, filo=(1.0, 0.24, 0.12), forte=1.2, chiaro=0.95)


@icona('stordimento', '__stordito', tema='luce', largo=1.6)
def _(t):
    # il cranio che ciondola, e il giro di faville che gli passa dietro e davanti
    p = dict(larga=0.20, col=(0.96, 0.58, 0.16), nucleo=ORO_C, schiaccia=0.34, gira=14, seme=4)
    t.falce(0, 0.20, 0.98, 176, 4, coda=0.5, meta='dietro', **p)
    t.pezzo(pezzo('teschio_rado'), 0.02, -0.10, 1.46, 24, filo=(1.0, 0.70, 0.30), forte=1.2, chiaro=0.95)
    t.falce(0, 0.20, 0.98, 356, 186, coda=0.5, meta='davanti', **p)
    for g, r in ((196, 0.40), (250, 0.52), (306, 0.46), (24, 0.30), (150, 0.30)):
        u, v = np.cos(np.radians(g)) * 0.96, np.sin(np.radians(g)) * 0.96 * 0.34
        t.stella(u * np.cos(np.radians(14)) - v * np.sin(np.radians(14)), 0.20 + u * np.sin(np.radians(14)) + v * np.cos(np.radians(14)), r, ORO_C, BIANCO)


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
        [(0, (0.05, 0.035, 0.02)), (0.4, (0.30, 0.20, 0.09)), (0.75, (0.68, 0.50, 0.24)), (1, (0.98, 0.86, 0.58))], (0.10, 0.17, 0.46, 0.74))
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


# ==================================================================== le Vie (shared/vie.js): colpi base, mosse, Risvegli e Supreme nuovi
PIETRE = [(0, (0.08, 0.05, 0.04)), (0.35, (0.36, 0.25, 0.17)), (0.7, (0.76, 0.57, 0.38)), (1, (1.0, 0.92, 0.74))]
LUNARE = (1.0, 0.90, 0.56)


@icona('folgorata', tema='fulmine', fuoco=(0.3, 0.3), pennellata=45, largo=1.5)
def _(t):
    t.pezzo(pezzo('spada'), -0.10, -0.10, 2.05, -45, toni=FREDDO, chiaro=1.05, filo=(0.45, 0.70, 1.0), forte=1.4)
    for k, (x, y) in enumerate(((0.98, 0.30), (0.30, 0.98), (0.92, -0.42), (-0.42, 0.92))):
        t.saetta((0.62, 0.62), (x, y), AZZURRO, 3 + k * 2, 0.042, 1, 0.22)
    t.stella(0.62, 0.62, 0.62, AZZURRO, BIANCO)


@icona('cerchio_saette', tema='fulmine', fuoco=(0.0, -0.1), largo=1.5)
def _(t):
    p = dict(larga=0.24, col=(0.36, 0.62, 1.0), nucleo=BIANCO, schiaccia=0.46, gira=-8, seme=3, coda=0.5)
    t.falce(0, -0.22, 1.02, 200, -20, meta='dietro', **p)
    for k, g in enumerate((160, 125, 90, 55, 20)):
        a = np.radians(g)
        t.saetta((np.cos(a) * 0.96, 0.92), (np.cos(a) * 0.90, -0.22 + np.sin(a) * 0.40), AZZURRO, 5 + k, 0.034, 1, 0.16, 0.9)
    t.pezzo(pezzo('lama_fendente'), 0.0, 0.04, 1.62, filo=(0.5, 0.72, 1.0), forte=1.3)
    t.falce(0, -0.22, 1.02, 380, 180, meta='davanti', **p)


@icona('cavalca_fulmine', tema='tempesta', fuoco=(0.4, 0.2), pennellata=20, largo=1.6)
def _(t):
    # la strada della folgore a zig zag, e in punta chi la cavalca
    for (x0, y0), (x1, y1) in (((-1.05, -0.80), (0.10, -0.62)), ((0.10, -0.62), (-0.62, 0.10)), ((-0.62, 0.10), (0.40, 0.30))):
        t.saetta((x0, y0), (x1, y1), AZZURRO, int(7 + x1 * 10), 0.060, 1, 0.10)
    for x, y in ((0.10, -0.62), (-0.62, 0.10)):
        t.stella(x, y, 0.36, AZZURRO, BIANCO)
    t.pezzo(pezzo('lama_carica'), 0.30, 0.20, 1.34, specchia=True, toni=FREDDO, filo=(0.5, 0.75, 1.0), forte=1.5)


@icona('colpo_roccia', tema='terra', fuoco=(0.1, -0.3), largo=1.5)
def _(t):
    t.raggi(0.10, -0.50, (1.0, 0.62, 0.22), 0.8, 11, 0.2, 1.5, 5)
    t.pezzo(pezzo('spada'), 0.16, 0.36, 1.66, 205, filo=(1.0, 0.62, 0.26), chiaro=1.1, forte=1.2)
    for x, y, h, g in ((-0.52, -0.52, 1.02, 22), (0.62, -0.56, 0.94, -26), (-0.06, -0.66, 0.66, 4), (0.94, -0.78, 0.5, -34), (-0.92, -0.78, 0.5, 34)):
        t.pezzo(pezzo('lastra_a' if x < 0 else 'lastra_b'), x, y, h, g, filo=(1.0, 0.5, 0.1), forte=0.7)
    t.stella(-0.02, -0.44, 0.40, ORO, BIANCO)


@icona('scossa_monte', tema='terra', fuoco=(0.0, -0.4), largo=1.6)
def _(t):
    for r, w in ((0.50, 0.050), (0.80, 0.040), (1.10, 0.030)):
        t.onda(0, -0.48, r, w, (1.0, 0.62, 0.24), ORO_C, 0.34)
    t.pezzo(pezzo('spada'), 0.0, 0.26, 1.72, 180, filo=(1.0, 0.62, 0.26), chiaro=1.1, forte=1.2)
    for g in (200, 235, 270, 305, 340):
        a = np.radians(g)
        t.crepa((np.cos(a) * 0.12, -0.46 + np.sin(a) * 0.05), (np.cos(a) * 1.0, -0.46 + np.sin(a) * 0.42), (1.0, 0.56, 0.16), g, 0.030, 0.18, 2)
    for x, y, h, g in ((-0.80, -0.36, 0.52, 22), (0.80, -0.36, 0.52, -22), (-0.44, -0.24, 0.36, 10), (0.44, -0.24, 0.36, -10)):
        t.pezzo(pezzo('lastra_a' if x < 0 else 'lastra_b'), x, y, h, g, filo=(1.0, 0.5, 0.1), forte=0.6)


@icona('frana', tema='terra', fuoco=(0.3, 0.1), pennellata=-30, largo=1.6)
def _(t):
    # quattro massi in volo, uno dietro l'altro, e quello davanti riempie il quadro
    for x, y, l in ((-0.86, 0.74, 0.9), (-0.44, 0.56, 1.1), (-0.72, 0.02, 1.1)):
        t.tratto([(x - 0.4, y + 0.26), (x, y)], 0.004, 0.10, (1.0, 0.60, 0.26), ORO_C, 0.35, piena=0.5)
    for x, y, r, g, i in ((-0.80, 0.70, 0.52, 20, 'sasso'), (-0.70, -0.04, 0.62, 70, 'sasso'), (-0.18, 0.50, 0.84, 130, 'sasso')):
        t.pezzo(pezzo(i), x, y, r, g, toni=PIETRE, filo=(1.0, 0.52, 0.14), forte=0.7)
    t.raggi(0.34, -0.30, (1.0, 0.60, 0.22), 0.8, 13, 0.3, 1.5, 5)
    t.pezzo(pezzo('sasso'), 0.32, -0.28, 1.34, -24, toni=PIETRE, chiaro=1.12, filo=(1.0, 0.56, 0.16), forte=1.2)
    t.crepa((0.02, 0.10), (0.56, -0.66), (1.0, 0.66, 0.24), 4, 0.034, 0.2, 2)


@icona('cuore_monte', tema='terra', largo=1.6)
def _(t):
    t.raggi(0, 0, (1.0, 0.54, 0.18), 0.9, 13, 0.4, 1.7, 3)
    for k in range(9):
        g = 40 * k + 10
        a = np.radians(g)
        t.pezzo(pezzo('lastra_a' if k % 2 else 'lastra_b'), np.cos(a) * 0.70, np.sin(a) * 0.70, 0.86, g - 90, toni=PIETRE, filo=(1.0, 0.5, 0.1), forte=0.7)
    t.pezzo(pezzo('sasso'), 0, 0, 0.92, 12, toni=[(0, (0.30, 0.04, 0.01)), (0.4, (0.90, 0.28, 0.05)), (0.75, (1.0, 0.70, 0.26)), (1, (1.0, 0.97, 0.78))], chiaro=1.15, filo=(1.0, 0.7, 0.3), forte=1.4)
    t.stella(-0.06, 0.08, 0.40, ORO_C, BIANCO)


@icona('monte_cade', tema='terra', fuoco=(0.0, -0.5), largo=1.7, suprema=True)
def _(t):
    # la montagna intera, coi picchi in su, e le scie di quello che cade
    for x, a in ((-0.80, 0.7), (-0.46, 0.9), (0.0, 1.0), (0.46, 0.9), (0.80, 0.7)):
        t.tratto([(x * 1.1, 1.2), (x * 0.8, 0.10)], 0.004, 0.075, (1.0, 0.56, 0.20), ORO_C, 0.5 * a, piena=a * 0.8)
    t.raggi(0, -0.80, (1.0, 0.56, 0.18), 1.0, 15, 0.2, 2.2, 5)
    for x, y, h, g in ((-0.62, -0.02, 0.80, 16), (0.62, -0.02, 0.76, -16), (-0.32, 0.12, 1.06, 8), (0.34, 0.12, 1.02, -8), (0.0, 0.22, 1.34, 0)):
        t.pezzo(pezzo('lastra_a' if x < 0.1 else 'lastra_b'), x, y, h, g, toni=PIETRE, filo=(1.0, 0.5, 0.1), forte=0.9, chiaro=1.05)
    t.pezzo(pezzo('sasso'), 0.0, -0.36, 0, largo=1.36, gira=8, toni=PIETRE, filo=(1.0, 0.5, 0.1), forte=1.0)
    t.crepa((0.04, 0.42), (-0.10, -0.60), (1.0, 0.62, 0.20), 4, 0.030, 0.2, 2)
    t.stella(0, -0.78, 0.62, ORO, BIANCO)
    t.scintille(16, 0, -0.78, 0.25, 0.9, ORO, 5, 0.15, 0.018, 10, 170)


@icona('freccia_piantata', tema='luce', fuoco=(-0.3, -0.3), pennellata=45)
def _(t):
    t.crepa((-0.46, -0.46), (-0.98, 0.10), (1.0, 0.76, 0.34), 3, 0.030, 0.2, 2)
    t.crepa((-0.46, -0.46), (0.10, -0.98), (1.0, 0.76, 0.34), 6, 0.030, 0.2, 2)
    t.onda(-0.46, -0.46, 0.42, 0.040, ORO, ORO_C, 0.55, -45)
    t.pezzo(pezzo('freccia'), 0.16, 0.16, 2.05, 135, filo=(1.0, 0.8, 0.35), forte=1.2, chiaro=1.1)
    t.stella(-0.50, -0.50, 0.44, ORO_C, BIANCO)


@icona('ventaglio_frecce', tema='luce', fuoco=(0.0, -0.4), largo=1.6)
def _(t):
    for g in (52, -52, 27, -27, 0):
        a = np.radians(90 + g)
        t.tratto([(0, -1.0), (np.cos(a) * 0.9, -1.0 + np.sin(a) * 0.9)], 0.004, 0.030, (1.0, 0.78, 0.34), ORO_C, 0.5)
        t.pezzo(pezzo('freccia'), np.cos(a) * 1.02, -1.0 + np.sin(a) * 1.02, 1.62, g, filo=(1.0, 0.8, 0.35), forte=1.0)


@icona('richiamo', tema='luce', fuoco=(0.0, -0.1), largo=1.6)
def _(t):
    # tornano tutte verso la mano: le punte al centro
    t.alone(0, 0, 0.70, (1.0, 0.72, 0.30), 0.7)
    for k in range(8):
        g = 45 * k + 22
        a = np.radians(g)
        t.tratto([(np.cos(a) * 1.4, np.sin(a) * 1.4), (np.cos(a) * 0.42, np.sin(a) * 0.42)], 0.006, 0.030, (1.0, 0.74, 0.32), ORO_C, 0.55)
        t.pezzo(pezzo('freccia'), np.cos(a) * 0.84, np.sin(a) * 0.84, 1.02, g + 90, filo=(1.0, 0.8, 0.35), forte=0.8)
    t.pezzo(pezzo('palmo'), 0.0, -0.02, 0.62, 0, toni=creta(MANO), chiaro=0.96, filo=(1.0, 0.8, 0.4), forte=1.0)


@icona('luna_cacciatore', tema='notte', largo=1.7)
def _(t):
    t.raggi(0, 0, LUNARE, 0.7, 13, 0.4, 1.7, 3, 0.45)
    r = np.hypot(X, Y)
    t.sfera(0, 0, 0.78, (1.0, 0.98, 0.86), (0.96, 0.82, 0.46), (0.34, 0.22, 0.08), 5, LUNARE, 0.9, (-0.35, 0.5), 0)
    t.buio(0.93 * liscio(0.70, 0.66, np.hypot(X - 0.26, Y - 0.16)) * liscio(0.84, 0.76, r))
    t.pezzo(pezzo('arco'), 0.14, 0.0, 1.62, 0, filo=LUNARE, chiaro=1.25, forte=1.1)
    t.pezzo(pezzo('freccia'), 0.10, 0.02, 1.62, 90, filo=LUNARE, forte=1.2, chiaro=1.1)


@icona('cielo_frecce', tema='luce', fuoco=(0.0, 0.4), pennellata=80, largo=1.6, suprema=True)
def _(t):
    t.raggi(0, 0.9, LUNARE, 0.9, 15, 0.2, 2.0, 3)
    for x, y, l, a in ((-0.92, 0.26, 0.8, 0.6), (-0.52, 0.50, 0.8, 0.6), (0.50, 0.54, 0.8, 0.6), (0.94, 0.20, 0.8, 0.6), (-0.70, -0.24, 1.25, 1.0), (0.72, -0.28, 1.25, 1.0), (0.0, -0.10, 1.92, 1.0)):
        t.tratto([(x, y + l * 0.5 + 0.6), (x, y)], 0.002, 0.030, (1.0, 0.76, 0.34), ORO_C, 0.5 * a, piena=a)
        t.pezzo(pezzo('freccia'), x, y, l, 180 + x * 8, filo=(1.0, 0.8, 0.35), forte=a, a=a)
    t.fumo([(-0.94, 0.94, 0.32), (-0.48, 1.04, 0.30), (0.0, 1.10, 0.28), (0.48, 1.04, 0.30), (0.94, 0.94, 0.32)], (0.96, 0.86, 0.68), (0.20, 0.14, 0.10), 6, orlo=(1.0, 0.80, 0.40))


@icona('primo_taglio', tema='sangue', fuoco=(0.1, -0.3), pennellata=6, largo=1.5)
def _(t):
    # rasoterra: il filo passa e dietro si alza una fila di spighe rosse
    for x, h, g in ((-0.84, 0.70, 14), (-0.56, 0.92, 8), (-0.26, 1.02, 2), (0.06, 0.98, -4), (0.36, 0.84, -10), (0.64, 0.62, -16)):
        t.lingua(x, -0.62, h, 0.13, g, 0.3, int(x * 10) + 20, SANGUI)
    t.falce(0.0, 1.10, 1.92, 222, 318, 0.16, ROSSO, AVORIO, seme=5, coda=0.45)
    t.pezzo(pezzo('falce'), -0.10, 0.02, 2.10, -108, filo=(1.0, 0.24, 0.12), chiaro=1.4, forte=1.2)


@icona('andana', tema='sangue', fuoco=(0.0, -0.1), largo=1.6)
def _(t):
    for k in range(14):
        g = 360 / 14 * k
        a = np.radians(g)
        t.lingua(np.cos(a) * 0.92, -0.34 + np.sin(a) * 0.36, 0.52, 0.10, -np.cos(a) * 16, 0.3, k, SANGUI, a=0.95 if np.sin(a) < 0.2 else 0.6)
    p = dict(larga=0.24, col=ROSSO, nucleo=AVORIO, schiaccia=0.40, gira=0, seme=4)
    t.falce(0, -0.34, 0.86, 190, -10, coda=0.4, forza=0.8, meta='dietro', **p)
    t.pezzo(pezzo('falce'), 0.0, 0.30, 1.66, -12, filo=(1.0, 0.24, 0.12), chiaro=1.35, forte=1.2)
    t.falce(0, -0.34, 0.86, 370, 176, coda=0.5, meta='davanti', **p)


@icona('vena_aperta', tema='sangue', fuoco=(0.1, 0.0), largo=1.5)
def _(t):
    t.alone(0, 0.1, 0.8, ROSSO, 0.5)
    t.pezzo(pezzo('palmo'), -0.06, 0.10, 1.40, 0, toni=creta(MANO), chiaro=0.96, filo=(1.0, 0.26, 0.14), forte=1.1)
    t.tratto([(-0.52, -0.10), (0.0, 0.02), (0.46, 0.22)], 0.012, 0.070, (0.90, 0.03, 0.03), (1.0, 0.36, 0.24), 0.9, piena=1.0)
    for x, y, r in ((-0.36, -0.44, 0.105), (0.04, -0.66, 0.140), (0.40, -0.36, 0.095), (0.20, -0.94, 0.075)):
        t.goccia(x, y, r, (0.92, 0.05, 0.04))


@icona('cerchio_sangue', tema='sangue', fuoco=(0.0, -0.1), largo=1.6)
def _(t):
    t.alone(0, 0, 0.55, ROSSO, 0.7)
    for k in range(12):
        g = 30 * k
        a = np.radians(g)
        t.lingua(np.cos(a) * 0.52, np.sin(a) * 0.52, 0.62 if k % 2 else 0.44, 0.17, g - 90, 0.35, k, SANGUI)
    t.onda(0, 0, 0.52, 0.060, ROSSO, AVORIO, forza=1.0)
    t.goccia(0.0, 0.02, 0.24, (0.92, 0.05, 0.04), 0, 1.7)


@icona('sete_rossa', tema='sangue', fuoco=(0.0, 0.1), largo=1.7)
def _(t):
    t.raggi(0, 0.1, ROSSO, 0.9, 15, 0.3, 1.7, 3, 0.45)
    for s in (False, True):
        q = 1 if s else -1
        t.pezzo(pezzo('ala'), -0.62 * q, 0.22, 0, largo=1.30, gira=20 * q, toni=creta([(0, (0.03, 0.01, 0.01)), (0.45, (0.20, 0.03, 0.025)), (0.80, (0.62, 0.10, 0.05)), (1, (0.96, 0.44, 0.24))]), chiaro=0.95, filo=(1.0, 0.24, 0.12), forte=1.0, specchia=not s, bordo=0.6)
    t.pezzo(pezzo('teschio_urlo'), 0.0, -0.10, 1.06, 0, toni=[(0, (0.06, 0.01, 0.01)), (0.4, (0.34, 0.14, 0.09)), (0.8, (0.78, 0.58, 0.42)), (1, (0.96, 0.84, 0.66))], filo=(1.0, 0.24, 0.12), forte=1.3)
    for x, y, r in ((-0.30, -0.80, 0.085), (0.02, -0.92, 0.110), (0.34, -0.80, 0.080)):
        t.goccia(x, y, r, (0.92, 0.05, 0.04))


@icona('marea_rossa', tema='sangue', fuoco=(0.3, 0.4), largo=1.6, suprema=True)
def _(t):
    # l'onda alta che si arriccia, coi teschi nella cresta: nera sotto, arroventata sul filo
    luna(t, 0.52, 0.56, 0.36)
    t.falce(0.10, -0.62, 1.30, 196, 52, 0.46, (0.70, 0.03, 0.02), (1.0, 0.36, 0.16), seme=7, coda=0.22)
    for x, y, g, q in ((-0.86, 0.30, 30, 0.50), (-0.52, 0.58, 6, 0.50), (-0.12, 0.68, -22, 0.52), (0.28, 0.58, -52, 0.50), (0.58, 0.34, -84, 0.46)):          # gli artigli di schiuma
        t.lingua(x, y, q, 0.13, g, -0.5, int(q * 100 + x * 10), SANGUI)
    for x, y, r, g in ((-0.58, 0.16, 0.50, 20), (-0.06, 0.34, 0.56, -4), (0.40, 0.10, 0.44, -26)):
        t.pezzo(pezzo('teschio'), x, y, r, g, filo=(1.0, 0.24, 0.12), forte=0.9, chiaro=0.9)
    for r, k in ((0.98, 2), (0.70, 5)):
        t.falce(0.10, -0.74, r, 190, 20, 0.30, (0.62, 0.025, 0.02), (1.0, 0.30, 0.12), seme=k, coda=0.3)
    for x, y, r in ((0.74, 0.06, 0.060), (0.88, -0.14, 0.050), (0.66, -0.20, 0.045)):
        t.goccia(x, y, r, (0.92, 0.05, 0.04), 30)
    t.fumo([(-0.86, -0.98, 0.34), (-0.30, -1.06, 0.34), (0.30, -1.06, 0.34), (0.86, -0.98, 0.34)], (0.72, 0.16, 0.10), (0.14, 0.01, 0.01), 4, 0.95, orlo=(1.0, 0.36, 0.22))


@icona('punta_osso', tema='tomba', fuoco=(0.3, 0.2), pennellata=30, largo=1.5)
def _(t):
    # la mano che indica, e la scheggia che parte da lei
    t.lingua(0.62, 0.50, 1.7, 0.20, 128, 0.0, 3, ANIME)
    t.pezzo(pezzo('mano'), -0.30, -0.28, 1.36, -52, filo=VERDE, chiaro=1.05, forte=1.2)
    t.pezzo(pezzo('costola'), 0.52, 0.40, 0.96, -52, filo=VERDE, chiaro=1.05, forte=1.3)
    t.stella(0.80, 0.62, 0.36, VERDE, BIANCO)


@icona('eruzione_ossa', tema='tomba', fuoco=(0.0, -0.5), largo=1.5)
def _(t):
    t.raggi(0, -0.9, VERDE, 1.0, 13, 0.2, 2.2, 4, 0.46)
    fiamme(t, 0, -0.80, 0.16, 7, 1.10, 0.20, 2, 30, 150, 0.3, ANIME)
    for x, h, g, s in ((-0.66, 1.20, 34, False), (0.66, 1.20, -34, True), (-0.34, 1.44, 16, False), (0.36, 1.44, -16, True)):
        t.pezzo(pezzo('costola'), x, -0.86 + h * 0.46, h, g, specchia=s, filo=VERDE, forte=0.9)
    t.pezzo(pezzo('teschio_rado'), 0.0, 0.42, 0.72, 14, filo=VERDE, forte=1.2)
    for x, y, g, q in ((-0.52, 0.66, 40, 0.40), (0.56, 0.62, -50, 0.40)):
        t.pezzo(pezzo('osso'), x, y, q, g, filo=VERDE, forte=0.8)
    t.fumo([(-0.60, -1.0, 0.30), (0.0, -1.06, 0.30), (0.60, -1.0, 0.30)], *TERRA, 5, 0.95, orlo=VERDE)


STRACCI = [(0, (0.012, 0.014, 0.010)), (0.40, (0.055, 0.070, 0.045)), (0.74, (0.24, 0.28, 0.17)), (1, (0.66, 0.66, 0.46))]          # la veste di chi si è perso
SPIRITO = (0.36, 0.64, 0.34)


@icona('filo_anime', tema='cura', fuoco=(0.0, 0.0), pennellata=20, largo=1.5)
def _(t):
    # il filo passa da un'anima all'altra e tira
    for d, w in ((0.0, 0.034), (0.07, 0.014), (-0.07, 0.014)):
        t.tratto([(-1.1, -0.62 + d), (-0.55, -0.30 + d), (0.0, -0.34 - d), (0.42, 0.10 + d), (1.1, 0.72 + d)], w, w, SPIRITO, BIANCO, 0.7)
    t.pezzo(pezzo('teschio_urlo'), 0.30, 0.18, 1.12, 10, specchia=True, toni=FANTASMI, chiaro=1.25, filo=SPIRITO, forte=1.4)
    t.pezzo(pezzo('teschio_rado'), -0.60, -0.36, 0.52, -10, toni=FANTASMI, chiaro=1.15, filo=SPIRITO, forte=1.0)
    t.onda(0.30, 0.16, 0.62, 0.034, SPIRITO, BIANCO, 0.34, 26)


@icona('corteo_perduti', tema='cura', fuoco=(0.0, 0.1), largo=1.6)
def _(t):
    # tre incappucciati in fila, il più vicino davanti; il filo passa dall'uno all'altro ed esce dal quadro
    t.alone(0.05, 0.2, 0.9, SPIRITO, 0.6)
    for x, y, r, c in ((0.72, 0.36, 1.05, 1.15), (0.30, 0.16, 1.45, 1.35), (-0.30, -0.16, 2.10, 1.60)):
        t.pezzo(pezzo('perduto'), x, y, r, toni=STRACCI, filo=SPIRITO, chiaro=c, forte=1.4)
        t.lanterna(x - 0.305 * r, y - 0.285 * r, 0.085 * r)
    t.tratto([(1.15, 0.30), (0.78, 0.02), (0.34, -0.10), (0.02, -0.40), (-0.34, -0.52)], 0.018, 0.030, SPIRITO, BIANCO, 0.75)
    t.fumo([(-0.94, -1.02, 0.28), (-0.40, -1.08, 0.26), (0.12, -1.04, 0.26), (0.60, -0.98, 0.26), (0.98, -0.90, 0.28)], (0.50, 0.86, 0.66), (0.03, 0.14, 0.09), 3, 0.85, orlo=SPIRITO)


@icona('ponte_vivi', tema='cura', fuoco=(0.0, 0.2), largo=1.7)
def _(t):
    t.raggi(0, 0.10, SPIRITO, 0.8, 13, 0.3, 1.7, 3, 0.46)
    t.sfera(0, 0.52, 0.30, (0.92, 0.90, 0.72), (0.50, 0.56, 0.40), (0.06, 0.10, 0.06), 2, SPIRITO, 1.2, riflesso=0)
    giu = -0.96                                             # l'arco del ponte, le assi, le corde
    q = [(np.cos(np.radians(g)) * 1.02, giu + np.sin(np.radians(g)) * 1.04) for g in np.linspace(164, 16, 15)]
    t.tratto(q, 0.062, 0.062, (0.34, 0.27, 0.18), (0.80, 0.70, 0.50), 0.5, piena=1.0)
    t.tratto([(x * 1.0, y + 0.34) for x, y in q], 0.018, 0.018, SPIRITO, BIANCO, 0.6)
    for x, y in q[1:-1:2]:
        t.tratto([(x, y), (x, y + 0.34)], 0.020, 0.016, SPIRITO, BIANCO, 0.5)
    for x, y, r in ((-0.62, 0.02, 0.32), (0.0, 0.26, 0.40), (0.62, 0.02, 0.32)):
        t.pezzo(pezzo('teschio_rado'), x, y, r, toni=FANTASMI, chiaro=1.25, filo=SPIRITO, forte=0.9)


@icona('traghettatore', tema='cura', fuoco=(0.0, 0.1), largo=1.7, suprema=True)
def _(t):
    t.raggi(0.56, 0.42, SPIRITO, 0.9, 13, 0.2, 1.7, 3, 0.45)
    t.pezzo(pezzo('neg_busto'), -0.18, 0.18, 1.50, toni=FANTASMI, filo=SPIRITO, chiaro=1.1, forte=1.4)
    t.tratto([(0.60, 0.98), (0.40, -0.90)], 0.034, 0.034, (0.36, 0.26, 0.16), (0.86, 0.72, 0.48), 0.2, piena=1.0)
    t.pezzo(pezzo('teschio_fronte'), 0.62, 0.40, 0.46, filo=SPIRITO, forte=1.3, chiaro=1.1)
    # lo scafo e la nebbia sotto
    t.falce(0.0, 0.62, 1.52, 214, 326, 0.24, (0.42, 0.32, 0.18), (0.80, 0.74, 0.50), seme=4, coda=0.25, piena=1.0)
    for x, g in ((-0.70, 20), (-0.36, 10), (0.0, 0), (0.36, -10), (0.70, -20)):
        t.pezzo(pezzo('costola'), x, -0.66 - 0.10 * (1 - abs(x)), 0.50, g, specchia=x > 0, filo=SPIRITO, forte=0.6)
    t.fumo([(-0.94, -0.92, 0.34), (-0.46, -1.04, 0.30), (0.0, -1.08, 0.28), (0.46, -1.04, 0.30), (0.94, -0.92, 0.34)], (0.60, 0.92, 0.74), (0.04, 0.16, 0.10), 3, 0.95, orlo=SPIRITO)


# ==================================================================== il foglio
def dipingi(nome, dove=None):
    global PEZZI
    if dove:                                  # su Windows ogni processo riparte da capo e la cartella non la sa
        PEZZI = Path(dove)
    f, tema, fuoco, pennellata, largo, suprema = ICONE[nome]
    dentro, fuori, _ = TEMI[tema]
    t = Tela(dentro, fuori, fuoco, abs(hash_(nome)) % 6, pennellata, largo)
    f(t)
    c = t.finita()
    c = antica(c)
    c = misto(c, pennella(c, 2), 0.55)
    k = N // LATO
    # in riga d'aria: un filo di luce in alto e d'ombra in basso dà lo spessore
    c = c * (1 + 0.16 * liscio(0.90, 0.99, Y) - 0.30 * liscio(-0.90, -0.99, Y))[..., None]
    p = c.reshape(LATO, k, LATO, k, 3).mean((1, 3))
    sf = np.stack([sfuma(p[..., q], 1.1) for q in range(3)], -1)
    p = np.clip(p + (p - sf) * 0.55, 0, 1)
    return nome, (np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8), (p * 255 + 0.5).astype(np.uint8)


def antica(c):
    """I colori di un mondo cupo: blu, viola e verdi spenti scendono verso la terra, le ombre si chiudono; il fuoco, il sangue e tutto quello che arde restano accesi."""
    l = c @ np.array([0.30, 0.59, 0.11])
    mx, mn = c.max(-1), c.min(-1)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    freddo = liscio(0.02, 0.30, np.maximum(c[..., 1], c[..., 2]) - c[..., 0] + 0.10 * sat)
    acceso = liscio(0.55, 0.88, mx) * liscio(0.35, 0.65, sat)
    via = misto(0.10, 0.42, freddo) * (1 - 0.8 * acceso)
    c = misto(c, l[..., None] * np.array([1.06, 0.98, 0.84]), via[..., None])
    return np.clip(c * (0.80 + 0.24 * liscio(0.15, 0.75, l))[..., None], 0, 1)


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
    with ProcessPoolExecutor(int(arg[arg.index("--insieme") + 1]) if "--insieme" in arg else 2) as px:
        fatte = list(px.map(dipingi, solo, [str(PEZZI)] * len(solo)))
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
    out = Image.new('RGB', (co * LATO, -(-len(fatte) // co) * LATO))
    celle = {}
    for i, (n, _g, piccola) in enumerate(fatte):
        out.paste(Image.fromarray(piccola), (i % co * LATO, i // co * LATO))
        celle[n] = i
    celle.update({k: celle[v] for k, v in UGUALI.items() if v in celle})
    dove = RADICE / 'godot/texture/icone_tecniche.png'
    out.save(dove, optimize=True)
    (RADICE / 'godot/dati/icone_tecniche.json').write_text(json.dumps({'lato': LATO, 'colonne': co, 'celle': celle, 'supreme': [n for n in celle if n in ICONE and ICONE[n][5]]}, separators=(',', ':')) + '\n')
    print(f'{len(fatte)} icone, {out.size[0]}×{out.size[1]}, {dove.stat().st_size / 1e6:.2f} MB')


if __name__ == '__main__':
    main()
