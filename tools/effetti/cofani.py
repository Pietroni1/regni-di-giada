#!/usr/bin/env python3
"""I tre cofani del Custode Yun (ferro, lacca, giada), coi loro coperchi, i sigilli di carta che li chiudono e i tre gradini su cui stanno.

    python3 tools/effetti/cofani.py                                scrive godot/modelli/cofani.glb e godot/dati/cofani.json (poi tools/banco/importa.sh)
    python3 tools/effetti/cofani.py --solo ferro,lacca --foto cartella      l'anteprima (le stesse opzioni di oggetti.py)

Scolpiti a un terzo del vero, come il bottino (bottino.py), perché le trame di bottino.gdshader sono fatte per quella misura: nel gioco si mettono a scala 3 (godot/script/cofano.gd). Tre materie a
pezzo coi colori dei vertici di sempre (R luce nelle pieghe, G = 0 la seconda, B spigolo, A = 0 la terza); i colori stanno in cofano.gd, RICETTE.
Ogni coperchio ha lo zero sul suo cardine, dietro in alto: per aprirlo basta girarlo attorno a x. In cofani.json i cardini. I sigilli (`ferro_s0`, `lacca_s0`…) sono strisce di carta che seguono la
pelle del cofano chiuso, dal coperchio alla cassa, con le UV del foglio (v dall'alto): shader sigillo_carta.
Assi come nel gioco: y in alto, si poggia a y = 0, il davanti verso +z.
"""
import json
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from bottino import _cordone, _di, _fai, _nappa  # noqa: E402
from oggetti import principale  # noqa: E402
from scolpisci import V, anello, capsula, catena, ellissoide, fondi, scatola  # noqa: E402
from statue import consuma  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "cofani.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "cofani.json")
CARDINI = {"ferro": (0.0, 0.170, -0.104), "lacca": (0.0, 0.205, -0.105), "giada": (0.0, 0.146, -0.104)}
SIGILLI = {"ferro": (0.0,), "lacca": (-0.082, 0.0, 0.082), "giada": (-0.105, -0.063, -0.021, 0.021, 0.063, 0.105)}
T = 2 * np.pi


def _borchie(u, v, w, passo, r):
    """Teste di chiodo ogni `passo` lungo u, sulla riga v = 0, che sporgono da w = 0."""
    a = (np.mod(u / passo + 0.5, 1.0) - 0.5) * passo
    return np.sqrt(a * a + v * v + np.maximum(w, 0) ** 2 * 1.6 + np.minimum(w, 0) ** 2 * 0.2) - r


# ------------------------------------------------------------------ il ferro: una cassaforte tozza, fasciata, con una bestia che morde l'anello
def _ferro(p):
    x, y, z = p.T; k = 1 - 0.09 * np.clip((0.17 - y) / 0.17, 0, 1.2); q = np.stack([x / k, y, z / k], 1); X, Z = q[:, 0], q[:, 2]; ax, az = np.abs(X), np.abs(Z)
    vuoto = scatola(q, (0, 0.140, 0), (0.143, 0.092, 0.087), 0.008)
    lam = np.maximum(scatola(q, (0, 0.094, 0), (0.160, 0.0765, 0.104), 0.007), -vuoto); lam = consuma(lam, p, 0.0020, 22, 3)
    pelle = np.maximum(scatola(q, (0, 0.094, 0), (0.1652, 0.0768, 0.1092), 0.008), 0.003 - vuoto)          # (dentro resta la lamiera)
    fasce = np.minimum(np.minimum(np.abs(ax - 0.092) - 0.0155, np.maximum(0.143 - ax, 0.087 - az)), np.minimum(np.abs(y - 0.029) - 0.0105, np.abs(y - 0.158) - 0.0115))
    fer = np.maximum(pelle, fasce)
    for riga in (0.029, 0.158):
        fer = np.minimum(fer, np.maximum(_borchie(X, y - riga, az - 0.1092, 0.0310, 0.0058), ax - 0.162)); fer = np.minimum(fer, np.maximum(_borchie(Z, y - riga, ax - 0.1652, 0.0310, 0.0058), az - 0.100))
    chiodi = _borchie(y - 0.014, ax - 0.092, az - 0.1092, 0.0310, 0.0058); fer = np.minimum(fer, np.maximum(chiodi, np.abs(y - 0.094) - 0.055))
    piedi = scatola(np.stack([ax, y, az], 1), (0.132, 0.010, 0.078), (0.021, 0.0125, 0.020), 0.005); fer = np.minimum(fer, piedi)
    # la bestia: ciglia a corna, occhi scavati, il naso, e l'anello che le pende dai denti
    s = np.stack([np.abs(x), y, z], 1); c = (0, 0.100, 0.100)
    b = fondi(ellissoide(s, c, (0.036, 0.034, 0.017)), ellissoide(s, (0, 0.089, 0.113), (0.013, 0.012, 0.012)), 0.010)
    b = fondi(b, catena(s, [(0.004, 0.116, 0.112), (0.021, 0.122, 0.113), (0.036, 0.133, 0.108), (0.041, 0.146, 0.106)], [0.0066, 0.0082, 0.0062, 0.0022], 0.004), 0.006)
    b = np.maximum(b, -ellissoide(s, (0.0150, 0.1055, 0.1165), (0.0070, 0.0056, 0.0070))); b = np.minimum(b, ellissoide(s, (0.0150, 0.1050, 0.1130), (0.0042, 0.0042, 0.0042)))
    for i in range(3):
        b = fondi(b, ellissoide(s, (0.026 + 0.005 * i, 0.086 - 0.008 * i, 0.108 - 0.002 * i), (0.0095, 0.0075, 0.0070)), 0.003)
    b = np.minimum(b, catena(s, [(0.0085, 0.0775, 0.114), (0.0095, 0.0665, 0.1155)], [0.0034, 0.0010]))
    q2 = p - V(0, 0.062, 0.1185); ane = np.hypot(np.hypot(q2[:, 0], q2[:, 1]) - 0.0205, q2[:, 2]) - 0.0044
    man = np.minimum(anello(s, (0.1735, 0.088, 0), 0, 0.0240, 0.0046), ellissoide(s, (0.1665, 0.112, 0), (0.0085, 0.0100, 0.0125)))
    return _di((lam, 0), (fer, 1), (np.minimum(np.minimum(b, ane), man), 2))


def ferro():
    return _fai(_ferro, (-0.20, -0.008, -0.13), (0.20, 0.180, 0.14), 0.0040, 7600, luce=(0.006, 0.02, 0.06))


def _ferro_su(p):
    x, y, z = p.T; c = z - 0.104; ax, az = np.abs(x), np.abs(c)
    def tetto(g):          # un padiglione basso: quattro falde e il colmo piatto
        return np.maximum(np.maximum(np.maximum(ax - 0.166 - g, az - 0.110 - g), -y), np.maximum((y - 0.022 - g - (0.110 - az) * 0.46) * 0.908, np.maximum((y - 0.022 - g - (0.166 - ax) * 0.60) * 0.857, y - 0.0585 - g)))
    vuoto = np.maximum(np.maximum(tetto(-0.013) - 0.0, np.maximum(ax - 0.143, az - 0.087)), y - 0.046); vuoto = np.minimum(vuoto, np.maximum(np.maximum(ax - 0.143, az - 0.087), np.abs(y) - 0.010))
    lam = consuma(np.maximum(tetto(0.0), -vuoto), p, 0.0020, 22, 8)
    pelle = np.maximum(tetto(0.0050), -vuoto); fasce = np.minimum(np.minimum(np.abs(ax - 0.092) - 0.0155, np.abs(y - 0.012) - 0.0105), np.maximum(az - 0.0130, ax - 0.120)); fer = np.maximum(pelle, fasce)
    for riga in (0.012,):
        fer = np.minimum(fer, np.maximum(_borchie(x, y - riga, az - 0.1150, 0.0310, 0.0058), ax - 0.162)); fer = np.minimum(fer, np.maximum(_borchie(c, y - riga, ax - 0.1710, 0.0310, 0.0058), az - 0.100))
    for k in range(3):
        h = 0.088 - 0.031 * k; q = np.stack([ax, y, az], 1); fer = np.minimum(fer, ellissoide(q, (0.092, 0.0275 + (0.110 - h) * 0.46 if h > 0.03 else 0.0640, h), (0.0058, 0.0050, 0.0058)))
    s = np.stack([ax, y, z], 1); lin = np.maximum(scatola(p, (0, -0.0085, 0.2215), (0.0175, 0.0235, 0.0042), 0.004), -(np.hypot(x, y + 0.0185) - 0.0055))
    lin = np.minimum(lin, scatola(p, (0, 0.017, 0.2185), (0.0175, 0.0100, 0.0060), 0.004)); lin = np.minimum(lin, capsula(s, V(0, 0.017, 0.2255), V(0.0165, 0.017, 0.2255), 0.0048, 0.0048))
    return _di((lam, 0), (fer, 1), (lin, 2))


def ferro_su():
    return _fai(_ferro_su, (-0.19, -0.040, -0.02), (0.19, 0.080, 0.235), 0.0040, 5600, luce=(0.006, 0.02, 0.06))


# ------------------------------------------------------------------ la lacca: tre piani rossi, gli angoli d'oro, una gru davanti al sole
def _lacca(p):
    x, y, z = p.T; ax, az = np.abs(x), np.abs(z); s = np.stack([ax, y, az], 1)
    vuoto = scatola(p, (0, 0.200, 0), (0.137, 0.085, 0.092), 0.012)
    r = np.maximum(scatola(p, (0, 0.116, 0), (0.150, 0.0890, 0.105), 0.017), -vuoto)
    for g in (0.0855, 0.1455):
        r = np.maximum(r, -(np.maximum(np.abs(y - g) - 0.0016, 0.1460 - np.maximum(ax, az + 0.045))))
    oro = np.maximum(np.maximum(scatola(p, (0, 0.116, 0), (0.1520, 0.0890, 0.1070), 0.018), -vuoto), np.minimum(np.abs(y - 0.2000) - 0.0036, np.minimum(np.abs(y - 0.0855), np.abs(y - 0.1455)) - 0.0009))
    # i cantonali: una nuvola a tre lobi per ogni angolo
    guscio = np.maximum(scatola(p, (0, 0.116, 0), (0.1530, 0.0890, 0.1080), 0.018), -vuoto)
    for h, su in ((0.034, 1), (0.196, -1)):
        lobi = np.minimum(np.linalg.norm((s - V(0.150, h, 0.105)) * V(1, 1, 1), axis=1) - 0.030, np.minimum(np.linalg.norm(s - V(0.118, h, 0.106), axis=1), np.linalg.norm(s - V(0.151, h, 0.073), axis=1)) - 0.0135)
        lobi = np.minimum(lobi, np.linalg.norm(s - V(0.149, h + su * 0.033, 0.104), axis=1) - 0.0130); oro = np.minimum(oro, np.maximum(guscio, lobi))
    # il sole, e la gru che gli passa davanti
    sole = np.maximum(np.hypot(x - 0.040, y - 0.128) - 0.0375, np.abs(z - 0.1045) - 0.0034); oro = np.minimum(oro, sole)
    pz = 0.1085
    gru = catena(p, [(-0.040, 0.098, pz), (-0.014, 0.106, pz + 0.001), (0.010, 0.114, pz)], [0.0040, 0.0100, 0.0070], 0.003)
    gru = fondi(gru, catena(p, [(0.010, 0.114, pz), (0.030, 0.122, pz), (0.046, 0.134, pz), (0.060, 0.133, pz)], [0.0068, 0.0040, 0.0032, 0.0040], 0.002), 0.003); gru = np.minimum(gru, capsula(p, V(0.061, 0.133, pz), V(0.080, 0.128, pz - 0.001), 0.0026, 0.0007))
    for ala, sp in (([(-0.012, 0.108, pz), (-0.026, 0.142, pz), (-0.050, 0.166, pz), (-0.082, 0.177, pz)], (0.0095, 0.0115, 0.0090, 0.0012)), ([(0.000, 0.110, pz), (0.004, 0.146, pz), (-0.006, 0.172, pz), (-0.022, 0.190, pz)], (0.0085, 0.0105, 0.0080, 0.0012))):
        d = catena(p, ala, sp, 0.004); w = np.arctan2(y - 0.100, x + 0.010); gru = np.minimum(gru, d + 0.0011 * np.abs(np.sin(w * 26)))          # le remiganti
    for g in (-1, 1):
        gru = np.minimum(gru, catena(p, [(-0.036, 0.098 + 0.002 * g, pz), (-0.070, 0.090 + 0.005 * g, pz), (-0.104, 0.086 + 0.006 * g, pz)], [0.0026, 0.0017, 0.0010]))
    # il piede nero, coi quattro archi
    nero = np.maximum(scatola(p, (0, 0.0135, 0), (0.1555, 0.0145, 0.1105), 0.006), -np.minimum(np.maximum(np.hypot(ax * 0.36, y + 0.006) - 0.0230, -1.0), np.hypot(az * 0.42, y + 0.006) - 0.0230))
    return _di((r, 0), (oro, 1), (np.minimum(nero, gru), 2))


def lacca():
    return _fai(_lacca, (-0.17, -0.008, -0.13), (0.17, 0.212, 0.13), 0.0036, 8600, luce=(0.006, 0.02, 0.06))


def _lacca_su(p):
    x, y, z = p.T; c = z - 0.105; q = np.stack([x, y, c], 1); ax, az = np.abs(x), np.abs(c)
    vuoto = scatola(q, (0, -0.004, 0), (0.137, 0.016, 0.092), 0.010)
    r = fondi(scatola(q, (0, 0.0120, 0), (0.1585, 0.0120, 0.1135), 0.009), np.maximum(ellissoide(q, (0, 0.010, 0), (0.152, 0.043, 0.107)), -y), 0.010); r = np.maximum(r, -vuoto)
    oro = np.maximum(np.maximum(scatola(q, (0, 0.0120, 0), (0.1605, 0.0120, 0.1155), 0.010), -vuoto), np.abs(y - 0.0042) - 0.0034)
    # in cima un crisantemo: due giri di petali attorno al bottone
    an = np.arctan2(c, x); rr = np.hypot(x, c)
    for giro_, (R, h, n) in enumerate(((0.036, 0.0535, 16), (0.024, 0.0590, 12))):
        a = (np.mod(an * n / T + 0.5 * giro_, 1) - 0.5) * T / n; pet = np.sqrt((a * rr / (0.0062 - 0.0010 * giro_)) ** 2 + ((rr - R * 0.62) / (R * 0.42)) ** 2 + ((y - h - 0.10 * (rr - 0.012)) / 0.0042) ** 2) - 1; oro = np.minimum(oro, pet * 0.0042)
    oro = np.minimum(oro, ellissoide(q, (0, 0.0605, 0), (0.0110, 0.0085, 0.0110))); oro = np.minimum(oro, np.maximum(rr - 0.036, np.abs(y - 0.0500) - 0.0030))
    # la cerniera d'oro sul davanti, e il fiocco nero che ne pende
    oro = np.minimum(oro, np.maximum(scatola(q, (0, -0.004, 0.1165), (0.0165, 0.0175, 0.0030), 0.003), -(np.hypot(x, y + 0.0110) - 0.0042)))
    nero = np.minimum(_nappa(q, (0, -0.016, 0.1220), (0, -1, 0.03), 0.050, 0.0092), _cordone(q, [(0, -0.009, 0.1190), (0, -0.013, 0.1225), (0, -0.018, 0.1220)], 0.0026))
    return _di((r, 0), (oro, 1), (nero, 2))


def lacca_su():
    return _fai(_lacca_su, (-0.18, -0.075, -0.03), (0.18, 0.082, 0.240), 0.0036, 6200, luce=(0.006, 0.02, 0.06))


# ------------------------------------------------------------------ la giada: un bocciolo di loto cavato da una pietra sola
RX, RZ = 0.150, 0.106


def _petali(an, h, n, alto, basso, sfalsa=0.0):
    """Quanto un punto (angolo, altezza 0…1 nel giro) sta dentro il petalo più vicino: positivo dentro, zero sul bordo. I petali finiscono in punta."""
    u = np.abs(np.mod(an * n / T + sfalsa, 1) * 2 - 1); v = np.clip((h - basso) / (alto - basso), 0, 1.2)
    return np.sqrt(np.clip(1 - v ** 2.4, 0, 1)) - u * 1.02


def _giada(p):
    x, y, z = p.T; an = np.arctan2(z / RZ, x / RX); r = np.hypot(x / RX, z / RZ); h = np.clip((y - 0.022) / 0.120, 0, 1)
    pancia = 0.80 + 0.20 * np.sin(np.pi * (0.10 + 0.62 * h)) ** 0.9; dentro = r - 0.84; m = 0.5 * (RX + RZ)
    d = np.maximum((r - pancia) * RZ * 0.92, np.abs(y - 0.082) - 0.060)
    for n, alto, basso, sf, sp in ((12, 1.02, 0.18, 0.5, 0.0045), (12, 0.80, -0.02, 0.0, 0.0085), (12, 0.46, -0.10, 0.5, 0.0120)):
        t = _petali(an, h, n, alto, basso, sf); costa = 0.0014 * np.exp(-((np.mod(an * n / T + sf, 1) - 0.5) * 9) ** 2)
        d = np.minimum(d, np.maximum((r - pancia) * RZ * 0.92 - (sp + costa) * np.clip(t * 3.2 + 0.25, 0, 1) - 0.0, np.maximum(-t * 0.030, np.maximum(basso * 0.12 + 0.022 - y, y - 0.141))))
    vuoto = np.maximum(dentro * RZ, 0.052 - y); d = np.maximum(d, -vuoto); d = consuma(d, p, 0.0010, 26, 4)
    s = np.stack([np.abs(x), y, np.abs(z)], 1); pie = ellissoide(s, (0.092, 0.015, 0.062), (0.026, 0.019, 0.022))
    for k in range(3):
        pie = fondi(pie, ellissoide(s, (0.102 + 0.010 * (k - 1), 0.0085, 0.080 - 0.006 * abs(k - 1) - 0.003 * k), (0.0066, 0.0085, 0.0100)), 0.003)
    d = fondi(d, pie, 0.008)
    oro = np.maximum(np.maximum((r - 1.012) * RZ, np.abs(y - 0.1400) - 0.0060), -vuoto); oro = np.maximum(oro, -(np.hypot((r - 1.012) * RZ, y - 0.1400) - 0.0016))
    gr = np.sqrt(((np.mod(an * 30 / T, 1) - 0.5) * T / 30 * m) ** 2 + (y - 0.1275) ** 2 + ((r - 1.0) * RZ) ** 2) - 0.0062; oro = np.minimum(oro, gr)          # un giro di perle d'oro sotto l'orlo
    return _di((d, 0), (oro, 1))


def giada():
    return _fai(_giada, (-0.17, -0.008, -0.13), (0.17, 0.152, 0.13), 0.0036, 8200, luce=(0.005, 0.018, 0.05))


def _giada_su(p):
    x, y, z = p.T; c = z - 0.104; an = np.arctan2(c / RZ, x / RX); r = np.hypot(x / RX, c / RZ); h = np.clip(y / 0.088, 0, 1.05)
    curva = np.cos(np.clip(h, 0, 1) * np.pi / 2) ** 0.62; d = np.maximum((r - curva * 0.965) * RZ * 0.72, np.maximum(-y, y - 0.0880))
    for n, alto, basso, sf, sp in ((9, 1.05, 0.10, 0.5, 0.0040), (9, 0.86, -0.05, 0.0, 0.0085), (18, 0.40, -0.10, 0.5, 0.0110)):
        t = _petali(an, h, n, alto, basso, sf); costa = 0.0014 * np.exp(-((np.mod(an * n / T + sf, 1) - 0.5) * 9) ** 2)
        d = np.minimum(d, np.maximum((r - curva * 0.965) * RZ * 0.72 - (sp + costa) * np.clip(t * 3.2 + 0.25, 0, 1), np.maximum(-t * 0.030, -y)))
    vuoto = np.maximum((r - curva * 0.86) * RZ * 0.72, y - 0.066); vuoto = np.minimum(vuoto, np.maximum((r - 0.84) * RZ, np.abs(y) - 0.006)); d = consuma(np.maximum(d, -vuoto), p, 0.0010, 26, 9)
    oro = np.maximum(np.maximum((r - 1.020) * RZ, np.abs(y - 0.0040) - 0.0046), -vuoto)
    q = np.stack([x, y, c], 1); calice = np.full(len(p), 9.0)
    for k in range(7):
        a = T * k / 7; calice = np.minimum(calice, catena(q, [(0.010 * np.cos(a), 0.082, 0.010 * np.sin(a)), (0.019 * np.cos(a), 0.092, 0.019 * np.sin(a)), (0.0205 * np.cos(a), 0.1040, 0.0205 * np.sin(a))], [0.0050, 0.0042, 0.0010], 0.002))
    oro = np.minimum(oro, calice); perla = np.linalg.norm(q - V(0, 0.1030, 0), axis=1) - 0.0165
    return _di((d, 0), (oro, 1), (perla, 2))


def giada_su():
    return _fai(_giada_su, (-0.17, -0.008, -0.02), (0.17, 0.126, 0.225), 0.0036, 6800, luce=(0.005, 0.018, 0.05))


# ------------------------------------------------------------------ i gradini: tre ceppi di legno scuro, uno più alto dell'altro, ognuno col suo telo rosso orlato d'oro
GRADINI = ((-0.450, 0.040), (0.0, 0.100), (0.450, 0.160))


def gradini():
    def f(p):
        x, y, z = p.T; leg = np.full(len(p), 9.0); telo = leg.copy(); orlo = leg.copy()
        for k, (cx, h) in enumerate(GRADINI):
            q = p - V(cx, 0, 0); X, Z = q[:, 0], q[:, 2]; b = scatola(q, (0, h * 0.5 - 0.02, 0), (0.212, h * 0.5 + 0.02, 0.158), 0.007)
            b = np.minimum(b, scatola(q, (0, h - 0.0085, 0), (0.220, 0.0085, 0.166), 0.005))
            for t in (-0.106, 0.0, 0.106):
                b = np.maximum(b, -(np.maximum(np.abs(X - t) - 0.0016, np.abs(np.abs(Z) - 0.160) - 0.006)))          # le fughe fra i ceppi
            leg = np.minimum(leg, consuma(b, p, 0.0026, 16, 3 + k))
            cade = 0.62 * h + 0.004 * np.sin(X * 60); su = scatola(q, (0, h + 0.0012, 0.004), (0.132, 0.0034, 0.168), 0.003); giu = np.maximum(np.maximum(np.abs(X) - 0.132, np.abs(Z - 0.1705 - 0.0012 * np.sin(X * 85)) - 0.0030), np.abs(y - (h - cade * 0.5) - 0.002) - cade * 0.5)
            w = np.minimum(su, giu); bordo = np.minimum(0.132 - np.abs(X), np.maximum(y - (h - cade), 0) + np.maximum(0.160 - Z, 0) * 9); telo = np.minimum(telo, np.where(bordo < 0.0135, 9.0, w)); orlo = np.minimum(orlo, np.where(bordo < 0.0135, w - 0.0006, 9.0))
        return _di((leg, 0), (telo, 1), (orlo, 2))
    return _fai(f, (-0.69, -0.045, -0.18), (0.69, 0.176, 0.19), 0.0058, 8200, luce=(0.010, 0.03, 0.09))


# ------------------------------------------------------------------ i sigilli di carta
def _chiuso(quale):
    cassa, su = {"ferro": (_ferro, _ferro_su), "lacca": (_lacca, _lacca_su), "giada": (_giada, _giada_su)}[quale]; c = V(*CARDINI[quale])
    return lambda p: np.minimum(cassa(p)[0], su(p - c)[0])


def _striscia(quale, x0, larga=0.030, righe=16):
    """Un foglio lungo e stretto che dal coperchio scende sulla cassa: si cerca la pelle del cofano da fuori, lungo raggi che partono dal suo mezzo."""
    f = _chiuso(quale); c = V(*CARDINI[quale]); alto = c[1]; colonne = np.linspace(-0.5, 0.5, 5); da, a = {"ferro": (66, -30), "lacca": (62, -36), "giada": (56, -24)}[quale]
    an = np.radians(np.linspace(da, a, 60)); raggi = np.linspace(0.33, 0.03, 700); linee = []
    for u in colonne:
        x = x0 + u * larga; punti = []
        for t in an:
            P = np.stack([np.full(len(raggi), x), alto - 0.004 + raggi * np.sin(t), raggi * np.cos(t)], 1); d = f(P); i = np.argmax(d < 0) if (d < 0).any() else len(raggi) - 1
            punti.append(raggi[i])
        linee.append(punti)
    R = np.array(linee); R = np.maximum(R, R.max(0)[None] - 0.006)                            # il foglio è teso: non entra nelle pieghe
    for _ in range(3):
        R = np.maximum(R, np.apply_along_axis(lambda v: np.convolve(np.pad(v, 3, mode="edge"), np.ones(7) / 7, "valid"), 1, R))
    R = np.apply_along_axis(lambda v: np.convolve(np.pad(v, 3, mode="edge"), np.ones(7) / 7, "valid"), 1, R) + 0.0030
    Y, Z = alto - 0.004 + R * np.sin(an), R * np.cos(an); X = np.repeat((x0 + colonne * larga)[:, None], len(an), 1); P = np.stack([X, Y, Z], 2)
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[2], axis=0), axis=1))]); s = np.linspace(0, l[-1], righe)
    G = np.stack([[np.interp(s, l, P[j, :, k]) for k in range(3)] for j in range(len(colonne))]).transpose(0, 2, 1); G[:, -1, 2] += 0.004; G[:, -2, 2] += 0.0015          # in fondo il foglio si stacca appena
    du, dv = np.gradient(G, axis=0), np.gradient(G, axis=1); N = np.cross(dv, du); N /= np.linalg.norm(N, axis=2, keepdims=True); N *= np.sign((N * V(0, 0.3, 1)).sum(2, keepdims=True))
    n, m = len(colonne), righe; F = []
    for i in range(n - 1):
        for j in range(m - 1):
            q = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]; F += [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]
    uv = np.stack([np.repeat((colonne + 0.5)[:, None], m, 1), np.repeat(np.linspace(0, 1, m)[None], n, 0)], 2)
    return G.reshape(-1, 3), N.reshape(-1, 3), np.ones((n * m, 4)), np.array(F), uv.reshape(-1, 2)


def _fogli():
    out = {}
    for q, xs in SIGILLI.items():
        for i, x0 in enumerate(xs):
            out["%s_s%d" % (q, i)] = (lambda q=q, x0=x0: _striscia(q, x0, {"ferro": 0.046, "lacca": 0.036, "giada": 0.028}[q]))
    return out


FORME = {"ferro": ferro, "ferro_su": ferro_su, "lacca": lacca, "lacca_su": lacca_su, "giada": giada, "giada_su": giada_su, "gradini": gradini, **_fogli()}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, tuple(FORME))
    if "--solo" not in sys.argv or "--dentro" in sys.argv:
        with open(DATI, "w") as fh:
            json.dump({"cardini": CARDINI, "sigilli": {k: len(v) for k, v in SIGILLI.items()}, "gradini": GRADINI}, fh, separators=(",", ":"))
