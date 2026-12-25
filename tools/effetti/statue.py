#!/usr/bin/env python3
"""Le statue del mondo, scolpite come le forme di luce (scolpisci.py): i re della Via Regia, la dolente col cappuccio, i leoni del santuario…

Ogni statua è una somma di volumi morbidi con le pieghe, le crepe e le scheggiature già dentro; ne escono la superficie, le sue normali e nei colori dei vertici:
R = quanta luce arriva nelle pieghe, G = 0 dove il materiale è un altro (la gemma, l'oro, il buio dentro un cappuccio), B = quanto è spigolo (dove la pietra si
consuma e schiarisce), A = 0 sulla rupe che regge la figura (tigre, drago: una pietra diversa). La pietra la dipinge lo shader (godot/shader/scolpita.gdshader); chi le mette nel mondo usa `Statue.crea` (godot/script/statue.gd).

    python3 tools/effetti/statue.py                          scrive godot/modelli/statue.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/statue.py --solo re_testa --foto cartella       l'anteprima di quelle dette
    python3 tools/effetti/statue.py --solo re_testa --dentro              le rifà dentro il file, senza toccare le altre

Assi come nel gioco: y in alto, i piedi a y = 0, la faccia verso +z. Misure in metri, a grandezza vera.
"""
import argparse, json, multiprocessing, os, struct, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, anello, capsula, catena, curva, drago_testa_formula, ellissoide, fondi, giro, scatola, scrivi_glb, superficie, togli  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "statue.glb")


# ------------------------------------------------------------------ attrezzi
def rumore(p, f, seme=0):
    """Rumore liscio fra 0 e 1, sempre lo stesso per lo stesso seme."""
    q = p * f + seme * 17.31
    i = np.floor(q).astype(np.int64); u = q - i; u = u * u * (3 - 2 * u)
    def h(a, b, c):
        n = ((i[:, 0] + a) * 73856093) ^ ((i[:, 1] + b) * 19349663) ^ ((i[:, 2] + c) * 83492791) ^ (seme * 7919 + 13)
        n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
        return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0
    x = [[(1 - u[:, 0]) * h(0, b, c) + u[:, 0] * h(1, b, c) for c in (0, 1)] for b in (0, 1)]
    y = [(1 - u[:, 1]) * x[0][c] + u[:, 1] * x[1][c] for c in (0, 1)]
    return (1 - u[:, 2]) * y[0] + u[:, 2] * y[1]


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def specchia(p):
    """Metà destra e metà sinistra uguali: si scolpisce solo x > 0."""
    q = p.copy(); q[:, 0] = np.abs(q[:, 0]); return q


def consuma(d, p, quanto=0.02, grana=1.6, seme=0, schegge=0.0):
    """Il tempo: la superficie ondeggia appena e, con `schegge` (metri), ogni tanto ne manca un pezzo."""
    n = rumore(p, grana, seme) * 0.6 + rumore(p, grana * 2.3, seme + 5) * 0.4
    d = d + quanto * (n - 0.5)
    return d if np.max(schegge) <= 0 else d + schegge * liscio(0.72, 0.78, rumore(p, grana * 1.35, seme + 9))


def ovale(p, c, rx, rz):
    """Distanza (alla buona) da un tubo ellittico verticale, i raggi possono cambiare da punto a punto."""
    x, z = p[:, 0] - c[0], p[:, 2] - c[1]
    k = np.sqrt((x / rx) ** 2 + (z / rz) ** 2)
    return (k - 1.0) * np.minimum(rx, rz)


def fra(p, y0, y1):
    """Distanza dalla fascia di altezze y0…y1 (negativa dentro)."""
    return np.maximum(y0 - p[:, 1], p[:, 1] - y1)


class Pezzi:
    """La statua che cresce: si aggiungono volumi, si tiene il conto di quale materiale sta in superficie."""
    def __init__(self):
        self.d = None; self.m = None

    def piu(self, d, k=0.0, altro=0.0):
        if self.d is None:
            self.d = d; self.m = np.full(len(d), float(altro)); return self
        self.m = np.where(d < self.d, float(altro), self.m)
        self.d = fondi(self.d, d, k); return self

    def meno(self, d, k=0.0, altro=None):
        if altro is not None:
            self.m = np.where(-d > self.d, float(altro), self.m)
        self.d = togli(self.d, d, k); return self

    def fine(self):
        """`altro`: 0 la pietra della figura, 1 il secondo materiale, 2 la rupe su cui sta."""
        return self.d, {"gemma": np.where(self.m > 1.5, 0.0, self.m), "rupe": (self.m > 1.5) * 1.0, "resta": np.ones(len(self.d))}


def scolpisci(f, mn, mx, passo, luce=(2.0, 5.0, 11.0)):
    """Superficie, normali e colori (pieghe, materiale, spigoli)."""
    p, n, c, fac = superficie(f, mn, mx, passo)
    piega = np.zeros(len(p)); tot = 0.0
    for h, w in zip(luce, (0.36, 0.34, 0.30)):
        piega += w * np.clip(f(p + n * passo * h)[0] / (passo * h), 0, 1); tot += w
    dentro = -f(p - n * passo * 1.6)[0] / (passo * 1.6)
    spigolo = np.clip(1.25 - dentro * 1.25, 0, 1)
    c = np.stack([np.clip(piega / tot, 0, 1), c[:, 1], spigolo, 1.0 - f(p)[1].get("rupe", np.zeros(len(p)))], 1)
    return p, n, c, fac


# ------------------------------------------------------------------ i re della Via Regia (alti sette metri con la corona)
def _re_corpo(p):
    q = specchia(p); x, y, z = p.T
    s = Pezzi()
    a = np.arctan2(p[:, 0], p[:, 2]); t = np.clip(y / 3.0, 0, 1)
    # la veste: si apre verso terra, con le pieghe che nascono sotto la cintura
    onda = np.cos(a * 9 + 0.5 * np.sin(y * 1.1 + 1.0)) * 0.6 + np.cos(a * 17 + 1.3 + 0.7 * np.sin(y * 0.8)) * 0.4
    rx = 0.74 + 0.48 * (1 - t) ** 1.3; rz = 0.60 + 0.42 * (1 - t) ** 1.3
    veste = ovale(p, (0, 0), rx, rz) - (0.02 + 0.095 * (1 - t) ** 0.8) * onda
    s.piu(np.maximum(veste, fra(p, 0.0, 3.1)))
    # il pannello davanti, col bordo rialzato, e le punte delle scarpe di ferro
    largo = 0.36 + 0.07 * (1 - t)
    davanti = 0.63 + 0.44 * (1 - t) ** 1.3
    pann = np.maximum(np.maximum(np.abs(x) - largo, fra(p, 0.16, 2.95)), np.abs(z - davanti) - 0.07)
    bordo = np.maximum(np.maximum(np.abs(np.abs(x) - largo + 0.05) - 0.045, fra(p, 0.12, 2.95)), np.abs(z - davanti) - 0.115)
    fondo = np.maximum(np.maximum(np.abs(x) - largo, np.abs(y - 0.22) - 0.07), np.abs(z - davanti) - 0.115)
    s.piu(pann, 0.05).piu(bordo, 0.03).piu(fondo, 0.03)
    s.piu(ellissoide(q, (0.44, 0.09, 1.02), (0.2, 0.17, 0.34)), 0.04)
    # le lame di ferro sui fianchi: tre fasce che si coprono
    for k in range(3):
        yy = 2.82 - k * 0.29; r = 0.83 + k * 0.085 + 0.22 * (yy + 0.15 - y)
        s.piu(np.maximum(np.maximum(ovale(p, (0, 0), r, r - 0.12), np.abs(y - yy) - 0.15), 0.33 + 0.03 * k - np.abs(x)), 0.02)
        for b in (0.55, 1.05, 1.6, 2.2):                     # i chiodi lungo l'orlo
            rr = 0.83 + k * 0.085 + 0.05
            s.piu(np.linalg.norm(q - V(np.sin(b) * rr, yy - 0.09, np.cos(b) * (rr - 0.12)), axis=1) - 0.045, 0.01)
    # la cintura e la fibbia tonda
    s.piu(np.maximum(np.abs(ovale(p, (0, 0), 0.80, 0.67)) - 0.08, np.abs(y - 3.05) - 0.11), 0.03)
    s.piu(anello(p, (0, 3.05, 0.74), 2, 0.17, 0.05), 0.02).piu(ellissoide(p, (0, 3.05, 0.76), (0.09, 0.09, 0.07)), 0.0, 1.0)
    # la corazza: petto largo, vita stretta, la riga in mezzo, il cerchio spezzato del regno
    ty = np.clip((y - 3.1) / 1.6, 0, 1)
    petto = ovale(p, (0, 0.02), 0.72 + 0.30 * np.sin(ty * np.pi * 0.62), 0.55 + 0.17 * np.sin(ty * np.pi * 0.7))
    petto = petto - 0.045 * np.exp(-(x / 0.05) ** 2) * (z > 0)
    s.piu(np.maximum(petto, fra(p, 3.0, 4.85)), 0.06)
    for yy, r in ((3.42, 0.86), (3.68, 0.92)):
        s.piu(np.maximum(np.abs(ovale(p, (0, 0.02), r, r - 0.21)) - 0.03, np.abs(y - yy) - 0.05), 0.03)
    # le braccia: spallacci a lame, gomito, bracciale che si allarga, polso
    s.piu(capsula(q, V(1.02, 4.62, 0.0), V(1.20, 3.78, 0.42), 0.33, 0.25), 0.08)
    s.piu(capsula(q, V(1.20, 3.78, 0.42), V(0.30, 3.62, 1.10), 0.27, 0.16), 0.05)
    s.piu(ellissoide(q, (1.25, 3.74, 0.38), (0.30, 0.27, 0.30)), 0.03)
    s.piu(ellissoide(q, (1.36, 3.72, 0.34), (0.20, 0.33, 0.33)), 0.02)                    # la conchiglia del gomito
    for t0, r in ((0.18, 0.285), (0.52, 0.245), (0.86, 0.205)):                            # i cerchi del bracciale
        c = V(1.20, 3.78, 0.42) * (1 - t0) + V(0.30, 3.62, 1.10) * t0; asse = V(-0.90, -0.16, 0.68); asse = asse / np.linalg.norm(asse)
        w = (q - c) @ asse; radiale = np.linalg.norm(q - c - w[:, None] * asse, axis=1)
        s.piu(np.hypot(radiale - r, w) - 0.045, 0.02)
    for k in (2, 1, 0):                                                                     # gli spallacci: tre cupole piene, una sull'altra
        c = V(1.10 + 0.085 * k, 4.74 - 0.23 * k, 0.03 + 0.03 * k); r = 0.50 - 0.045 * k
        cupola = np.maximum(np.linalg.norm((q - c) * V(1.0, 1.15, 1.0), axis=1) - r, (c[1] - 0.12) - q[:, 1])
        s.piu(cupola, 0.015)
        orlo = np.hypot(np.hypot(q[:, 0] - c[0], q[:, 2] - c[2]) - np.sqrt(r * r - 0.138 ** 2), q[:, 1] - (c[1] - 0.10)) - 0.04
        s.piu(orlo, 0.015)
    # il collare di pelliccia, la catena sul petto
    pel = anello(p * V(1.0, 1.0, 1.55), (0, 4.93, 0.02), 1, 0.78, 0.23) - 0.07 * rumore(p, 5.2, 3) - 0.03 * np.cos(a * 26)
    s.piu(pel, 0.05)
    grani = np.full(len(p), 9.0)
    for i in range(15):
        u = i / 14 * 2 - 1
        g = V(u * 0.80, 4.70 - 0.52 * (1 - u * u), 0.52 + 0.24 * np.sqrt(max(0, 1 - u * u)))
        grani = np.minimum(grani, np.linalg.norm(p - g, axis=1) - (0.13 if i == 7 else 0.068))
    s.piu(grani, 0.01)
    # il collo, spezzato poco sopra la pelliccia: dove la testa c'è lo copre, dov'è caduta si vede la rottura
    s.piu(np.maximum(capsula(p, V(0, 4.8, 0), V(0, 5.42, 0.03), 0.38, 0.29), y - 5.26 - 0.55 * x - 0.30 * (rumore(p, 3.4, 41) - 0.5) - 0.14 * (rumore(p, 8.0, 42) - 0.5)), 0.03)
    # il mantello: scende dalle spalle, si apre a terra
    tm = np.clip(y / 4.9, 0, 1)
    om = np.cos(a * 13 + 0.6 * np.sin(y * 0.9)) * 0.6 + np.cos(a * 6.0 + 2.0) * 0.4
    fuori = ovale(p, (0, 0.03), 1.06 + 0.42 * (1 - tm) ** 1.2, 0.80 + 0.46 * (1 - tm) ** 1.2) - (0.03 + 0.11 * (1 - tm)) * om
    # pieno fino al corpo, e solo dietro: davanti finisce in un orlo spesso
    lembo = 0.02 + 0.30 * (1 - tm) - 0.10 * np.cos(y * 1.7) * (1 - tm)
    s.piu(np.maximum(np.maximum(fuori, z - lembo + 0.42 * np.abs(x) * (1 - tm)), fra(p, 0.03, 4.95)), 0.04)
    # le mani, una sull'altra sopra il pomo
    s.piu(ellissoide(p, (0.02, 3.62, 1.24), (0.25, 0.15, 0.21)), 0.06)
    s.piu(ellissoide(p, (-0.02, 3.74, 1.20), (0.24, 0.12, 0.2)), 0.05)
    for k in range(4):
        fx = -0.165 + 0.11 * k
        s.piu(catena(p, [(fx, 3.80, 1.26), (fx, 3.76, 1.43), (fx * 0.95, 3.58, 1.46)], [0.062, 0.062, 0.05], 0.02), 0.015)
    return s


def re_corpo():
    def f(p):
        s = _re_corpo(p); s.d = consuma(s.d, p, 0.022, 1.5, 1, 0.05); return s.fine()
    return scolpisci(f, (-2.1, -0.32, -1.85), (2.1, 5.9, 2.0), 0.075)


def _taglio(p):
    """Dove il re si è spezzato: poco sopra la cintura, a schegge."""
    return p[:, 1] - 3.34 - 0.16 * p[:, 0] - 0.55 * (rumore(p, 1.7, 21) - 0.5) - 0.22 * (rumore(p, 4.5, 22) - 0.5)


def re_moncone():
    def f(p):
        s = _re_corpo(p); s.d = consuma(s.d, p, 0.025, 1.5, 2, 0.07); s.d = np.maximum(s.d, _taglio(p)); return s.fine()
    return scolpisci(f, (-2.1, -0.32, -1.85), (2.1, 4.2, 2.0), 0.075)


def re_busto():
    """La metà caduta: l'origine è alla vita, dove si è spezzato."""
    def f(q):
        p = q + V(0, 3.34, 0)
        s = _re_corpo(p); s.d = consuma(s.d, p, 0.025, 1.5, 2, 0.07); s.d = np.maximum(s.d, -_taglio(p)); return s.fine()
    return scolpisci(f, (-2.1, -1.2, -1.85), (2.1, 2.6, 2.0), 0.075)


def _re_testa(p):
    """La testa col volto chiuso e la corona; l'origine è alla base del collo."""
    q = specchia(p); x, y, z = p.T
    s = Pezzi()
    s.piu(capsula(p, V(0, -0.12, 0.0), V(0, 0.3, 0.02), 0.27, 0.27))
    # cranio, mandibola, zigomi
    s.piu(ellissoide(p, (0, 0.80, -0.03), (0.47, 0.55, 0.52)), 0.08)
    s.piu(ellissoide(p, (0, 0.48, 0.13), (0.36, 0.34, 0.38)), 0.12)
    s.piu(ellissoide(q, (0.24, 0.60, 0.30), (0.15, 0.12, 0.16)), 0.08)
    # l'arco delle sopracciglia, le orbite, le palpebre chiuse
    s.meno(ellissoide(q, (0.20, 0.745, 0.50), (0.145, 0.095, 0.12)), 0.05)
    s.piu(catena(q, [(0.02, 0.83, 0.50), (0.18, 0.885, 0.475), (0.36, 0.82, 0.34)], [0.055, 0.06, 0.035], 0.03), 0.05)
    s.piu(ellissoide(q, (0.19, 0.735, 0.395), (0.115, 0.066, 0.085)), 0.02)
    s.meno(capsula(q, V(0.09, 0.712, 0.492), V(0.29, 0.706, 0.44), 0.014, 0.012), 0.012)
    # naso, bocca, baffi e barba che scende a ciocche
    s.piu(catena(p, [(0, 0.85, 0.485), (0, 0.70, 0.575), (0, 0.575, 0.625)], [0.045, 0.055, 0.07], 0.03), 0.04)
    s.piu(ellissoide(q, (0.065, 0.56, 0.555), (0.05, 0.042, 0.06)), 0.03)
    s.piu(ellissoide(p, (0, 0.40, 0.475), (0.115, 0.032, 0.05)), 0.02)
    a = np.arctan2(x, z + 0.1)
    ciocche = np.cos(x * 34 / (0.75 + 0.5 * np.clip(y + 0.5, 0, 1)) + 1.6 * np.sin(y * 4.6 + 0.6))
    barba = capsula(p * V(1.0, 1.0, 1.25), V(0, 0.42, 0.40), V(0, -0.52, 0.60), 0.31, 0.12) - 0.024 * ciocche - 0.012 * np.cos(x * 71 + 2.4 * np.sin(y * 7))
    barba = np.maximum(barba, -ellissoide(p, (0, 0.44, 0.60), (0.17, 0.10, 0.20)))
    s.piu(barba, 0.03)
    s.piu(catena(q, [(0.02, 0.485, 0.56), (0.16, 0.44, 0.52), (0.27, 0.27, 0.45)], [0.05, 0.055, 0.025], 0.02), 0.03)
    # i capelli: due bande ai lati e giù sulle spalle
    s.piu(catena(q, [(0.40, 0.98, 0.02), (0.50, 0.62, 0.02), (0.50, 0.20, 0.02), (0.42, -0.20, 0.0)], [0.13, 0.16, 0.16, 0.09], 0.05) - 0.02 * np.cos(z * 40 + 1.6 * np.sin(y * 5)), 0.04)
    s.piu(catena(p, [(0, 0.95, -0.40), (0, 0.45, -0.46), (0, -0.15, -0.40)], [0.32, 0.36, 0.26], 0.05) - 0.022 * np.cos(x * 48 + 2 * np.sin(y * 6)), 0.05)
    # la corona: un cerchio spesso con due bordi, otto punte, quella davanti più alta con la gemma
    s.piu(np.maximum(np.abs(ovale(p, (0, -0.02), 0.505, 0.535)) - 0.055, np.abs(y - 1.04) - 0.13), 0.02)
    for yy in (0.92, 1.16):
        s.piu(anello(p * V(1.0, 1.0, 0.945), (0, yy, -0.02), 1, 0.525, 0.042), 0.015)
    for k in range(8):
        b = 2 * np.pi * k / 8; r = 0.53
        alto = 0.74 if k == 0 else (0.42 if k % 2 else 0.56)
        c = V(np.sin(b) * r, 1.14, np.cos(b) * r * 1.05 - 0.02)
        punta = c + V(np.sin(b) * 0.09, alto, np.cos(b) * 0.09)
        s.piu(capsula(p, c, punta, 0.105 if k else 0.13, 0.016), 0.03)
        s.piu(np.linalg.norm(p - c - V(np.sin(b) * 0.04, 0.03, np.cos(b) * 0.04), axis=1) - 0.07, 0.02)
    s.piu(ellissoide(p, (0, 1.05, 0.575), (0.085, 0.12, 0.06)), 0.0, 1.0)
    return s


def re_testa():
    def f(p):
        s = _re_testa(p); s.d = consuma(s.d, p, 0.010, 3.2, 3, 0.018); return s.fine()
    return scolpisci(f, (-0.85, -0.75, -1.0), (0.85, 2.0, 1.05), 0.036)


def re_testa_rotta():
    """Il volto spaccato: manca un pezzo dalla tempia alla bocca, dentro è cavo (lì la luce)."""
    def f(p):
        s = _re_testa(p); s.d = consuma(s.d, p, 0.010, 3.2, 3, 0.018)
        x, y, z = p.T
        crepa = np.abs(x - 0.10 - 0.30 * (y - 0.6) - 0.16 * (rumore(p * V(0.2, 1, 1), 5.0, 31) - 0.5)) - (0.045 + 0.05 * rumore(p, 6.0, 32))
        crepa = np.maximum(np.maximum(crepa, 0.12 - z), fra(p, 0.05, 1.32))
        s.meno(crepa, 0.0, 1.0)
        s.meno(ellissoide(p, (0.30, 0.86, 0.42), (0.17, 0.19, 0.22)) + 0.10 * (rumore(p, 7.0, 33) - 0.5), 0.0)
        return s.fine()
    return scolpisci(f, (-0.85, -0.75, -1.0), (0.85, 2.0, 1.05), 0.036)


def re_spada():
    """La spada piantata davanti ai piedi: la punta a y = 0, il pomo sotto le mani."""
    def f(p):
        x, y, z = p.T
        s = Pezzi()
        larga = 0.21 - 0.05 * np.clip(y / 2.7, 0, 1) * -1 - 0.02
        larga = 0.17 + 0.03 * np.clip(y / 2.7, 0, 1)
        lama = np.abs(x) / larga + np.abs(z) / 0.062 - 1.0
        lama = lama * 0.055 + 0.03 * np.exp(-(x / 0.035) ** 2) * (y > 0.4) * (y < 2.3)
        s.piu(np.maximum(lama, fra(p, -0.05, 2.78)))
        s.piu(catena(specchia(p), [(0, 2.80, 0), (0.42, 2.84, 0), (0.66, 2.70, 0)], [0.095, 0.075, 0.05], 0.03), 0.03)
        s.piu(np.linalg.norm(specchia(p) - V(0.67, 2.68, 0), axis=1) - 0.085, 0.03)
        s.piu(ellissoide(p, (0, 2.82, 0.07), (0.12, 0.12, 0.07)), 0.0, 1.0)
        s.piu(capsula(p, V(0, 2.85, 0), V(0, 3.42, 0), 0.075, 0.065) - 0.012 * np.cos(y * 60), 0.02)
        s.piu(np.linalg.norm((p - V(0, 3.50, 0)) * V(1, 1.15, 1), axis=1) - 0.13, 0.03)
        s.d = consuma(s.d, p, 0.012, 3.0, 4)
        return s.fine()
    return scolpisci(f, (-0.9, -0.15, -0.3), (0.9, 3.75, 0.3), 0.036)


# ------------------------------------------------------------------ la dolente: una figura velata, senza volto, con una ciotola fra le mani (2,7 m)
def _dolente(p):
    q = specchia(p); x, y, z = p.T
    s = Pezzi()
    a = np.arctan2(x, z); t = np.clip(y / 1.95, 0, 1)
    # la veste: pieghe fitte che in fondo si ammucchiano a terra
    onda = np.cos(a * 10 + 0.5 * np.sin(y * 2.2)) * 0.6 + np.cos(a * 19 + 2.0 + 0.8 * np.sin(y * 1.5)) * 0.4
    r = 0.30 + 0.19 * (1 - t) ** 1.25 + 0.13 * np.clip(1 - y / 0.22, 0, 1) ** 2
    s.piu(np.maximum(ovale(p, (0, 0), r, r * 0.86) - (0.010 + 0.040 * (1 - t)) * onda, fra(p, 0.0, 2.02)))
    s.piu(capsula(p, V(-0.24, 1.94, -0.01), V(0.24, 1.94, -0.01), 0.17, 0.17), 0.10)
    # la cintura di corda, coi due capi che scendono
    s.piu(anello(p * V(1.0, 1.0, 1.14), (0, 1.36, 0), 1, 0.345, 0.030) - 0.006 * np.cos(a * 40), 0.01)
    s.piu(catena(p, [(0.07, 1.34, 0.31), (0.09, 1.00, 0.37), (0.06, 0.72, 0.42)], [0.026, 0.024, 0.034], 0.01), 0.01)
    s.piu(catena(p, [(0.02, 1.34, 0.31), (-0.01, 1.06, 0.36), (0.0, 0.86, 0.39)], [0.026, 0.024, 0.034], 0.01), 0.01)
    # le maniche larghe che pendono dai polsi
    s.piu(catena(q, [(0.33, 1.96, 0.0), (0.42, 1.55, 0.22), (0.19, 1.57, 0.47)], [0.155, 0.135, 0.105], 0.05), 0.06)
    manica = catena(q, [(0.40, 1.50, 0.22), (0.24, 1.44, 0.42)], [0.10, 0.10], 0.05, (1.7, 0.62, 1.0)) - 0.014 * np.cos(q[:, 2] * 52 + q[:, 0] * 30)
    s.piu(manica, 0.05)
    # le mani a coppa e la ciotola
    s.piu(ellissoide(q, (0.115, 1.60, 0.53), (0.058, 0.075, 0.10)), 0.03)
    for k in range(4):
        s.piu(capsula(q, V(0.135 - 0.012 * k, 1.565 + 0.030 * k, 0.56), V(0.03, 1.575 + 0.030 * k, 0.70 - 0.008 * k), 0.022, 0.016), 0.01)
    ciotola = np.maximum(ellissoide(p, (0, 1.80, 0.55), (0.225, 0.19, 0.225)), y - 1.80)
    s.piu(ciotola, 0.015)
    s.piu(anello(p, (0, 1.795, 0.55), 1, 0.215, 0.022), 0.01)
    s.meno(ellissoide(p, (0, 1.83, 0.55), (0.185, 0.13, 0.185)), 0.01, 1.0)
    # il velo: dal capo alle spalle, giù per la schiena fino a terra
    tv = np.clip((y - 0.05) / 2.1, 0, 1)
    ov = np.cos(a * 12 + 0.7 * np.sin(y * 2.0 + 1.0)) * 0.6 + np.cos(a * 23 + 0.4) * 0.4
    rv = 0.37 + 0.17 * (1 - tv) ** 1.2
    velo = ovale(p, (0, -0.04), rv, rv * 0.92) - (0.012 + 0.036 * (1 - tv)) * ov
    s.piu(np.maximum(np.maximum(velo, z + 0.04 + 0.30 * np.abs(x) - 0.10 * (1 - tv)), fra(p, 0.02, 2.12)), 0.03)
    cappuccio = ellissoide(p, (0, 2.36, 0.02), (0.27, 0.355, 0.31))
    cappuccio = fondi(cappuccio, capsula(p, V(0, 2.56, -0.06), V(0, 2.70, -0.10), 0.17, 0.05), 0.14)
    spalle = np.maximum(ovale(p, (0, -0.01), 0.27 + 0.42 * np.clip(2.32 - y, 0, 1) ** 0.8, 0.27 + 0.20 * np.clip(2.32 - y, 0, 1) ** 0.8), fra(p, 1.82 + 0.10 * np.cos(a * 5), 2.34))
    s.piu(cappuccio, 0.06).piu(spalle - 0.010 * np.cos(a * 17 + 3 * y), 0.06)
    # l'orlo del cappuccio e, dentro, il buio: appena il profilo di un mento
    bocca = (p - V(0, 2.33, 0.23)) @ giro(0, 12)
    s.piu(np.hypot(np.hypot(bocca[:, 0] / 0.80, bocca[:, 1] / 1.18) - 0.215, bocca[:, 2] - 0.03) - 0.036, 0.03)
    s.meno(ellissoide(p, (0, 2.33, 0.27), (0.155, 0.225, 0.24)), 0.02, 1.0)
    return s


def dolente():
    def f(p):
        s = _dolente(p); s.d = consuma(s.d, p, 0.010, 3.4, 41, 0.016); return s.fine()
    return scolpisci(f, (-0.75, -0.06, -0.75), (0.75, 2.9, 0.95), 0.034)


def _collo_rotto(p):
    return p[:, 1] - 2.06 - 0.22 * p[:, 0] + 0.14 * p[:, 2] - 0.16 * (rumore(p, 5.0, 42) - 0.5)


def dolente_rotta():
    """Quella che ha perso la testa."""
    def f(p):
        s = _dolente(p); s.d = consuma(s.d, p, 0.012, 3.4, 43, 0.02); s.d = np.maximum(s.d, _collo_rotto(p)); return s.fine()
    return scolpisci(f, (-0.75, -0.06, -0.75), (0.75, 2.5, 0.95), 0.034)


def dolente_testa():
    """… e la testa rotolata a terra: l'origine è in mezzo al cappuccio."""
    def f(q):
        p = q + V(0, 2.36, 0)
        s = _dolente(p); s.d = consuma(s.d, p, 0.012, 3.4, 43, 0.02); s.d = np.maximum(s.d, -_collo_rotto(p)); return s.fine()
    return scolpisci(f, (-0.75, -0.75, -0.75), (0.75, 0.55, 0.75), 0.034)


# ------------------------------------------------------------------ il leone che fa la guardia al santuario (seduto, 2,3 m)
def ricciolo(p, c, fuori, r, gira=1.0, fitto=8.0):
    """Un ricciolo di criniera: un bottone col solco a chiocciola, rivolto verso `fuori`."""
    q = p - V(*c); d = np.full(len(p), 9.0)
    vicino = (q * q).sum(1) < (r * 2.4) ** 2
    q = q[vicino]
    n = V(*fuori); n = n / np.linalg.norm(n)
    u = np.cross(V(0, 1, 0) if abs(n[1]) < 0.9 else V(1, 0, 0), n); u /= np.linalg.norm(u); w = np.cross(n, u)
    a, b, h = q @ u, q @ w, q @ n
    rr = np.hypot(a, b)
    d[vicino] = (np.sqrt(rr * rr + (h / 0.62) ** 2) - r) * 0.75 + r * 0.13 * np.cos(np.arctan2(b, a) * gira + rr / r * fitto) * (h > -0.2 * r)
    return d


def _leone(p, zampa=None):
    """`zampa`: che cosa tiene sotto la zampa sinistra alzata: "sfera", "cucciolo" o niente."""
    q = specchia(p); x, y, z = p.T
    s = Pezzi()
    # groppa, schiena, petto
    s.piu(ellissoide(q, (0.29, 0.52, -0.52), (0.33, 0.52, 0.47)))
    s.piu(capsula(p, V(0, 0.62, -0.60), V(0, 1.28, 0.10), 0.42, 0.42), 0.12)
    s.piu(ellissoide(p, (0, 1.06, 0.26), (0.42, 0.52, 0.36)), 0.12)
    s.piu(ellissoide(q, (0.17, 1.02, 0.44), (0.21, 0.27, 0.18)), 0.07)
    s.piu(catena(p, [(0, 1.5, -0.38), (0, 1.12, -0.72), (0, 0.72, -1.00), (0, 0.42, -1.06)], [0.10, 0.09, 0.09, 0.08], 0.03), 0.08)       # il filo della schiena
    # le zampe di dietro, con le dita
    s.piu(catena(q, [(0.46, 0.55, -0.42), (0.52, 0.26, 0.02), (0.50, 0.13, -0.30)], [0.23, 0.17, 0.13], 0.08), 0.08)
    s.piu(ellissoide(q, (0.50, 0.11, 0.00), (0.165, 0.125, 0.30)), 0.05)
    for k in range(4):
        s.piu(ellissoide(q, (0.375 + 0.083 * k, 0.085, 0.26 - 0.02 * abs(k - 1.5)), (0.047, 0.072, 0.095)), 0.015)
    # le zampe davanti
    alza = zampa is not None
    def gamba(pp, su):
        g = Pezzi()
        if su:
            g.piu(catena(pp, [(0.32, 1.12, 0.26), (0.43, 0.78, 0.44), (0.37, 0.56, 0.72)], [0.20, 0.15, 0.13], 0.06))
            g.piu(ellissoide(pp, (0.37, 0.535, 0.80), (0.15, 0.095, 0.17)), 0.04)
            for k in range(4):
                g.piu(catena(pp, [(0.262 + 0.072 * k, 0.55, 0.88), (0.262 + 0.072 * k, 0.51, 0.99), (0.262 + 0.072 * k, 0.43, 1.02)], [0.046, 0.048, 0.022], 0.02), 0.012)
        else:
            g.piu(catena(pp, [(0.31, 1.12, 0.24), (0.33, 0.62, 0.36), (0.33, 0.16, 0.40)], [0.20, 0.145, 0.14], 0.06))
            g.piu(ellissoide(pp, (0.33, 0.115, 0.50), (0.165, 0.125, 0.22)), 0.05)
            for k in range(4):
                g.piu(ellissoide(pp, (0.215 + 0.077 * k, 0.09, 0.69 - 0.02 * abs(k - 1.5)), (0.045, 0.075, 0.095)), 0.015)
                g.piu(capsula(pp, V(0.215 + 0.077 * k, 0.09, 0.75), V(0.215 + 0.077 * k, 0.03, 0.80), 0.024, 0.008), 0.01)
        return g.d
    s.piu(gamba(p, alza), 0.07)
    s.piu(gamba(p * V(-1, 1, 1), False), 0.07)
    for k in range(3):                                                                   # le volute di pelo sulle spalle e sulle cosce
        s.piu(ricciolo(q, (0.50, 1.02 - 0.20 * k, 0.12 - 0.05 * k), (1.0, 0.1, 0.35), 0.115 - 0.012 * k), 0.02)
        s.piu(ricciolo(q, (0.60, 0.72 - 0.19 * k, -0.58 + 0.06 * k), (1.0, 0.1, 0.0), 0.13 - 0.015 * k, -1.0), 0.02)
    # la coda: una fiamma di ciocche dritta dietro la schiena, che nasce da tre riccioli; i solchi corrono lungo le ciocche
    for dx, alto, largo_, r in ((0.0, 1.78, 0.0, 0.13), (0.15, 1.52, 0.10, 0.115), (-0.15, 1.52, 0.10, 0.115), (0.27, 1.20, 0.20, 0.10), (-0.27, 1.20, 0.20, 0.10)):
        punti = [(dx * 0.3, 0.50, -0.96), (dx * 1.05, 0.80, -1.17), (dx * 1.25, 0.5 * (0.9 + alto), -1.19), (dx * 0.80, alto, -1.10)]
        asse = np.interp(y, [q_[1] for q_ in punti], [q_[0] for q_ in punti])
        s.piu(catena(p, *curva(punti, [0.10, r * 1.25, r, 0.018], 6), 0.02, (1.0, 1.0, 1.25)) - 0.014 * np.cos((x - asse) * 95.0), 0.012)
    for cx, cy, r in ((0.0, 0.62, 0.135), (0.19, 0.50, 0.115), (-0.19, 0.50, 0.115)):
        s.piu(ricciolo(p, (cx, cy, -1.16), (cx * 0.8, 0.12, -1.0), r, 1.0 if cx >= 0 else -1.0), 0.02)
    # il collare coi sonagli
    s.piu(ellissoide(p, (0, 1.50, 0.10), (0.50, 0.50, 0.42)), 0.10)
    # la testa
    testa = Pezzi()
    testa.piu(ellissoide(p, (0, 1.82, 0.32), (0.37, 0.35, 0.36)))
    testa.piu(ellissoide(q, (0.23, 1.66, 0.52), (0.16, 0.16, 0.17)), 0.08)                 # le guance
    testa.piu(scatola(p, (0, 1.715, 0.70), (0.215, 0.115, 0.17), 0.10), 0.08)             # il muso
    testa.piu(ellissoide(q, (0.115, 1.665, 0.865), (0.115, 0.085, 0.075)), 0.04)         # i labbri che si arricciano
    testa.piu(ellissoide(p, (0, 1.815, 0.845), (0.135, 0.072, 0.075)), 0.03)              # il naso
    testa.piu(ellissoide(q, (0.085, 1.80, 0.865), (0.058, 0.052, 0.055)), 0.02)
    testa.meno(ellissoide(q, (0.070, 1.785, 0.925), (0.026, 0.022, 0.05)), 0.01)
    testa.piu(scatola(p, (0, 1.455, 0.60), (0.185, 0.060, 0.21), 0.055), 0.06)            # la mandibola aperta
    testa.meno(ellissoide(p, (0, 1.560, 0.80), (0.185, 0.078, 0.27)), 0.02)
    testa.piu(ellissoide(p, (0, 1.515, 0.68), (0.10, 0.030, 0.17)), 0.02)                 # la lingua
    for k, (dx, al) in enumerate(((0.155, 0.105), (0.085, 0.05), (0.028, 0.05))):          # i denti di sopra e di sotto
        zf = 0.875 - 0.035 * (k == 0)
        testa.piu(capsula(q, V(dx, 1.625, zf), V(dx, 1.625 - al, zf + 0.01), 0.026, 0.007), 0.008)
        testa.piu(capsula(q, V(dx * 0.92, 1.495, 0.785), V(dx * 0.92, 1.495 + al * 0.85, 0.795), 0.024, 0.007), 0.008)
    testa.piu(catena(q, *curva([(0.045, 1.965, 0.665), (0.15, 2.03, 0.665), (0.29, 1.985, 0.56), (0.365, 2.07, 0.43)], [0.06, 0.075, 0.06, 0.03]), 0.02), 0.04)   # le sopracciglia
    testa.piu(ricciolo(q, (0.30, 2.02, 0.50), (0.6, 0.35, 0.7), 0.075), 0.02)
    testa.meno(ellissoide(q, (0.150, 1.895, 0.655), (0.088, 0.062, 0.06)), 0.02)
    testa.piu(ellissoide(q, (0.148, 1.890, 0.620), (0.070, 0.055, 0.060)), 0.0, 1.0)      # gli occhi
    testa.piu(ricciolo(p, (0, 2.02, 0.62), (0, 0.5, 0.85), 0.085, 1.0, 9.0), 0.02)        # il ricciolo in mezzo alla fronte
    testa.piu(catena(q, [(0.31, 1.98, 0.22), (0.44, 2.10, 0.16)], [0.095, 0.04], 0.02), 0.04)   # le orecchie
    s.piu(testa.d, 0.05); s.m = np.where(testa.d <= s.d + 1e-6, testa.m, s.m)
    # la criniera: file di riccioli attorno al muso, giù per il collo e il petto
    for giro_, quanti, raggio, cz, r in ((0, 13, 0.43, 0.30, 0.125), (1, 14, 0.515, 0.10, 0.130), (2, 13, 0.54, -0.12, 0.125)):
        for i in range(quanti):
            b = 2 * np.pi * (i + 0.5 * (giro_ % 2)) / quanti
            cx, cy = np.sin(b) * raggio, np.cos(b) * raggio
            if cy < -raggio * 0.55 and giro_ == 0:
                continue
            c = V(cx, 1.74 - 0.10 * giro_ + cy * (0.98 + 0.10 * giro_), cz - 0.05 * abs(cx))
            s.piu(ricciolo(p, c, (cx * 1.6, cy * 1.6, 0.42 - 0.34 * giro_), r, 1.0 if i % 2 else -1.0), 0.02)
    for riga, (yy, zz, n_, r) in enumerate(((1.36, 0.52, 4, 0.115), (1.19, 0.60, 3, 0.115), (1.02, 0.62, 2, 0.105), (0.87, 0.60, 1, 0.095))):
        for i in range(n_):
            cx = (i - (n_ - 1) / 2) * 0.205
            s.piu(ricciolo(p, (cx, yy, zz - 0.35 * cx * cx), (cx * 1.2, -0.05, 1.0), r, 1.0 if (i + riga) % 2 else -1.0), 0.02)
    for riga, (yy, rx, rz, n_) in enumerate(((2.10, 0.27, 0.22, 5), (1.90, 0.45, 0.34, 7), (1.68, 0.53, 0.42, 8), (1.46, 0.50, 0.44, 7), (1.25, 0.40, 0.42, 5))):   # la nuca
        for i in range(n_):
            b = np.pi + (i - (n_ - 1) / 2) * (0.40 if riga else 0.55)
            c = V(np.sin(b) * rx, yy, 0.06 + np.cos(b) * rz)
            s.piu(ricciolo(p, c, (np.sin(b), 0.15, np.cos(b)), 0.128, 1.0 if (i + riga) % 2 else -1.0), 0.02)
    if zampa == "sfera":
        # la sfera traforata: una rete di cerchi sopra il pieno
        c = V(0.37, 0.24, 0.80); w = p - c; l = np.linalg.norm(w, axis=1)
        rete = np.minimum(np.abs(np.sin(np.arctan2(w[:, 0], w[:, 2]) * 4 + w[:, 1] * 9)), np.abs(np.sin(np.arctan2(w[:, 0], w[:, 2]) * 4 - w[:, 1] * 9)))
        s.piu(l - 0.225 - 0.018 * liscio(0.45, 0.15, rete), 0.0, 1.0)
    elif zampa == "cucciolo":
        k_ = 1.42; w = ((p - V(0.40, 0.0, 0.90)) @ giro(1, -24)) / k_
        cu = Pezzi()
        cu.piu(capsula(w, V(0.0, 0.13, -0.16), V(-0.02, 0.17, 0.08), 0.125, 0.105))
        cu.piu(ellissoide(w, (0.0, 0.11, -0.20), (0.135, 0.115, 0.12)), 0.03)
        testa_c = V(-0.02, 0.275, 0.185)
        cu.piu(ellissoide(w, tuple(testa_c), (0.112, 0.105, 0.108)), 0.03)
        cu.piu(scatola(w, tuple(testa_c + V(0, -0.028, 0.098)), (0.052, 0.034, 0.038), 0.025), 0.02)
        cu.piu(ellissoide(w, tuple(testa_c + V(0, -0.004, 0.138)), (0.026, 0.017, 0.015)), 0.008)
        for lato in (-1, 1):
            cu.piu(catena(w, [(lato * 0.085, 0.15, 0.08), (lato * 0.10, 0.05, 0.20), (lato * 0.10, 0.035, 0.27)], [0.050, 0.042, 0.040], 0.01), 0.02)
            for j_ in range(3):
                cu.piu(ellissoide(w, (lato * 0.10 + (j_ - 1) * 0.026, 0.026, 0.305), (0.015, 0.024, 0.026)), 0.006)
            cu.piu(ellissoide(w, tuple(testa_c + V(lato * 0.085, 0.085, -0.02)), (0.036, 0.046, 0.022)), 0.012)
            cu.meno(ellissoide(w, tuple(testa_c + V(lato * 0.044, 0.022, 0.096)), (0.024, 0.018, 0.020)), 0.006)
            cu.piu(ellissoide(w, tuple(testa_c + V(lato * 0.043, 0.020, 0.086)), (0.018, 0.015, 0.016)), 0.0, 1.0)
        for i in range(8):
            b = np.pi * (i / 7 - 0.5) * 1.55
            cu.piu(ricciolo(w, tuple(testa_c + V(np.sin(b) * 0.115, np.cos(b) * 0.105, -0.045)), (np.sin(b), np.cos(b), 0.45), 0.046, 1.0 if i % 2 else -1.0), 0.008)
        cu.d = cu.d * k_
        s.m = np.where(cu.d < s.d, cu.m, s.m); s.d = fondi(s.d, cu.d, 0.012)
    return s


def _fai_leone(zampa, seme):
    def f(p):
        if zampa == "cucciolo":
            p = p * V(-1, 1, 1)
        s = _leone(p, zampa); s.d = consuma(s.d, p, 0.010, 3.0, seme, 0.012); return s.fine()
    return scolpisci(f, (-1.0, -0.06, -1.50), (1.0, 2.42, 1.55), 0.036)


# ------------------------------------------------------------------ il Giurato: un gigante in ginocchio, senza testa, le mani sull'elsa (sei metri e mezzo)
def attorno(p, c, r, f):
    """Una forma piccola calcolata solo per i punti che le stanno vicino (`r` = quanto è grande)."""
    d = np.full(len(p), 9.0); v = ((p - V(*c)) ** 2).sum(1) < (r * 1.8) ** 2
    d[v] = f(p[v]); return d


def cerchio(p, a, b, t0, r, sp, schiaccia=1.0):
    """Un anello infilato sul segmento a…b, alla frazione t0."""
    a, b = V(*a), V(*b); c = a + (b - a) * t0; asse = (b - a) / np.linalg.norm(b - a)
    w = (p - c) @ asse; radiale = np.linalg.norm(p - c - w[:, None] * asse, axis=1)
    return np.hypot(radiale - r, w * schiaccia) - sp


def _giurato(p):
    q = specchia(p); x, y, z = p.T
    s = Pezzi()
    # bacino e gonnellino di piastre
    s.piu(ellissoide(p, (0, 2.20, -0.50), (1.22, 0.80, 0.95)))
    # la gamba a terra (x < 0): coscia che scende al ginocchio, stinco disteso all'indietro
    g = lambda dd, k: s.piu(dd, k)
    g(catena(p, [(-0.72, 2.15, -0.45), (-1.22, 0.78, 0.95)], [0.78, 0.56]), 0.15)
    g(catena(p, [(-1.22, 0.62, 0.90), (-1.22, 0.50, -0.60), (-1.20, 0.50, -1.55)], [0.56, 0.50, 0.34], 0.1), 0.08)
    g(ellissoide(p, (-1.22, 0.72, 1.12), (0.60, 0.66, 0.42)), 0.05)
    g(np.maximum(np.abs(p[:, 0] + 1.22) - 0.07, ellissoide(p, (-1.22, 0.74, 1.12), (0.72, 0.78, 0.56))), 0.04)
    for t0 in (0.25, 0.55):
        g(cerchio(p, (-0.72, 2.15, -0.45), (-1.22, 0.78, 0.95), t0, 0.74 - 0.18 * t0, 0.085), 0.04)
    g(scatola(p, (-1.20, 0.42, -1.72), (0.30, 0.42, 0.20), 0.14), 0.08)
    # la gamba alzata (x > 0): ginocchio alto, schiniere dritto, scarpa di ferro
    g(catena(p, [(0.72, 2.15, -0.45), (1.22, 2.62, 1.18)], [0.78, 0.58]), 0.15)
    g(catena(p, [(1.22, 2.55, 1.20), (1.24, 1.35, 1.22), (1.24, 0.42, 1.18)], [0.55, 0.52, 0.36], 0.1), 0.06)
    g(ellissoide(p, (1.22, 2.66, 1.42), (0.58, 0.62, 0.40)), 0.05)
    g(np.maximum(np.abs(p[:, 0] - 1.22) - 0.07, ellissoide(p, (1.22, 2.66, 1.42), (0.70, 0.76, 0.54))), 0.04)
    g(np.maximum(np.maximum(np.abs(p[:, 0] - 1.24) - 0.06, fra(p, 0.6, 2.1)), np.abs(z - 1.70) - 0.12), 0.06)      # la costola dello schiniere
    for t0 in (0.30, 0.62):
        g(cerchio(p, (0.72, 2.15, -0.45), (1.22, 2.62, 1.18), t0, 0.74 - 0.17 * t0, 0.085), 0.04)
    for yy, r in ((2.02, 0.60), (0.62, 0.45)):
        g(anello(p, (1.24, yy, 1.20), 1, r, 0.075), 0.03)
    for k in range(4):                                                                  # le lame della scarpa
        g(ellissoide(p, (1.24, 0.30 - 0.045 * k, 1.38 + 0.24 * k), (0.46 - 0.05 * k, 0.32 - 0.03 * k, 0.30)), 0.02)
    # il panno fra le gambe
    pn = 0.10 * np.cos(p[:, 0] * 9 + 0.8 * np.sin(y * 2)) + 0.03 * np.cos(p[:, 0] * 21)
    g(np.maximum(np.maximum(np.abs(p[:, 0] - 0.02) - (0.52 + 0.10 * (2.2 - y)), fra(p, 0.02 + 0.12 * rumore(p, 3.0, 61), 2.2)), np.abs(z - 0.62 - 0.10 * (2.2 - y) - pn) - 0.13), 0.05)
    # il busto, chino in avanti
    b = (p - V(0, 2.3, -0.5)) @ giro(0, 7.0)
    ty = np.clip(b[:, 1] / 2.6, 0, 1)
    petto = ovale(b, (0, 0.0), 0.98 + 0.62 * np.sin(ty * np.pi * 0.60) ** 1.3, 0.78 + 0.34 * np.sin(ty * np.pi * 0.66)) - 0.09 * np.exp(-(b[:, 0] / 0.09) ** 2) * (b[:, 2] > 0)
    s.piu(np.maximum(petto, fra(b, 0.0, 2.75)), 0.14)
    s.piu(ellissoide(np.abs(b) * V(1, 0, 0) + b * V(0, 1, 1), (0.62, 1.95, 0.70), (0.66, 0.52, 0.42)), 0.12)      # i pettorali della corazza
    for yy, r, rz in ((0.36, 1.10, 0.92), (0.66, 1.16, 0.96), (0.96, 1.25, 1.00)):
        s.piu(np.maximum(np.abs(ovale(b, (0, 0), r, rz)) - 0.05, np.abs(b[:, 1] - yy) - 0.09), 0.05)
    s.piu(np.maximum(np.abs(ovale(b, (0, 0), 1.16, 0.98)) - 0.13, np.abs(b[:, 1] - 0.06) - 0.17), 0.04)          # la cintura
    s.piu(ellissoide(b, (0, 0.06, 1.05), (0.27, 0.24, 0.14)), 0.03)
    # il sigillo sul petto: una losanga incavata nel suo orlo (la luce ce la mette il gioco)
    l_ = np.abs(b[:, 0]) + np.abs(b[:, 1] - 1.72)
    s.piu(np.maximum(np.maximum(l_ - 0.72, np.abs(b[:, 2] - 0.96) - 0.30), 0.0 * l_ - 9), 0.05)
    s.meno(np.maximum(l_ - 0.52, 1.12 - b[:, 2]), 0.02, 1.0)
    # il collare e il collo mozzo
    s.piu(anello(p * V(1.0, 1.0, 1.25), (0, 5.02, -0.06), 1, 0.80, 0.24), 0.08)
    s.piu(np.maximum(capsula(p, V(0, 4.7, -0.12), V(0, 6.2, 0.08), 0.62, 0.50), y - 5.58 - 0.30 * p[:, 0] - 0.45 * (rumore(p, 2.6, 62) - 0.5)), 0.08)
    # le braccia che scendono all'elsa
    for t in (0,):
        s.piu(catena(q, [(1.78, 4.72, -0.05), (2.02, 3.50, 0.72)], [0.52, 0.44]), 0.10)
        s.piu(catena(q, [(2.02, 3.50, 0.72), (0.42, 3.98, 2.02)], [0.46, 0.27]), 0.08)
        s.piu(ellissoide(q, (2.10, 3.44, 0.66), (0.50, 0.46, 0.50)), 0.05)
        s.piu(catena(q, [(2.3, 3.40, 0.55), (2.62, 3.30, 0.40)], [0.26, 0.05]), 0.08)     # la punta del gomito
        for t0, r in ((0.16, 0.50), (0.46, 0.42), (0.80, 0.33)):
            s.piu(cerchio(q, (2.02, 3.50, 0.72), (0.42, 3.98, 2.02), t0, r, 0.075), 0.03)
    # le mani di ferro, una sopra l'altra
    for lato, yy in ((-1, 4.22), (1, 3.84)):
        w = p * V(lato, 1, 1)
        s.piu(ellissoide(w, (0.17, yy, 2.10), (0.27, 0.21, 0.25)), 0.05)
        for k in range(4):
            s.piu(catena(w, [(0.20, yy + 0.14 - 0.095 * k, 2.30), (-0.02, yy + 0.14 - 0.095 * k, 2.39), (-0.20, yy + 0.13 - 0.095 * k, 2.28)], [0.062, 0.062, 0.05], 0.02), 0.02)
    # gli spallacci: tre lame e una cresta
    for k in (2, 1, 0):
        c = V(1.92 + 0.12 * k, 5.02 - 0.40 * k, -0.08 + 0.05 * k); r = 0.98 - 0.09 * k
        s.piu(np.maximum(np.linalg.norm((q - c) * V(1.0, 1.12, 1.0), axis=1) - r, (c[1] - 0.24) - q[:, 1]), 0.03)
        s.piu(np.hypot(np.hypot(q[:, 0] - c[0], q[:, 2] - c[2]) - np.sqrt(r * r - 0.27 ** 2), q[:, 1] - (c[1] - 0.20)) - 0.075, 0.03)
    s.piu(np.maximum(np.abs(q[:, 2] + 0.08) - 0.08, np.linalg.norm((q - V(1.92, 5.02, -0.08)) * V(1.0, 1.05, 1.0), axis=1) - 1.16), 0.05)
    # il mantello: dalle spalle a terra, dietro
    a = np.arctan2(p[:, 0], p[:, 2] + 0.3); tm = np.clip(y / 5.1, 0, 1)
    om = np.cos(a * 11 + 0.5 * np.sin(y * 1.1)) * 0.6 + np.cos(a * 21 + 1.0) * 0.4
    fuori = ovale(p, (0, -0.42), 1.42 + 0.95 * (1 - tm) ** 1.1, 0.98 + 0.72 * (1 - tm) ** 1.1) - (0.05 + 0.14 * (1 - tm)) * om
    s.piu(np.maximum(np.maximum(fuori, z + 0.62 + 0.20 * tm - 0.10 * np.cos(y * 2.0)), fra(p, 0.0, 5.15)), 0.06)
    return s


def giurato():
    def f(p):
        s = _giurato(p)
        # una crepa grande che gli attraversa la schiena e il fianco, e uno spallaccio scheggiato
        crepa = np.abs(p[:, 0] * 0.55 + (p[:, 1] - 3.5) * 0.80 - 0.40 * (rumore(p, 1.3, 63) - 0.5) - 0.25 * (rumore(p, 3.1, 64) - 0.5)) - 0.035
        s.meno(np.maximum(crepa, 0.35 - np.linalg.norm((p - V(0, 3.4, -0.4)) * V(0.7, 1, 0.8), axis=1) + 0.9), 0.02)
        rotto = 2.56 - (p @ V(0.80, 0.42, 0.42) - 1.90) - 0.34 * (rumore(p, 1.6, 65) - 0.5) - 0.16 * (rumore(p, 4.2, 67) - 0.5)
        s.meno(np.maximum(rotto, 4.72 - p[:, 1]), 0.0)
        s.d = consuma(s.d, p, 0.035, 1.1, 66, 0.07); return s.fine()
    return scolpisci(f, (-3.4, -0.40, -2.9), (3.4, 6.7, 3.0), 0.098)


def giurato_elmo():
    """L'elmo caduto col gigante: la feritoia, la cresta, il respiro forato. Origine al centro."""
    def f(p):
        q = specchia(p); x, y, z = p.T
        s = Pezzi()
        s.piu(ellissoide(p, (0, 0.18, 0), (0.98, 1.05, 1.08)))
        s.piu(np.maximum(ovale(p, (0, 0.0), 0.92 - 0.05 * y, 1.00 - 0.05 * y), fra(p, -0.95, 0.2)), 0.08)
        s.piu(np.maximum(np.abs(x) - 0.09 + 0.06 * liscio(0.6, 1.5, y), ellissoide(p, (0, 0.30, -0.06), (1.3, 1.30, 1.34))), 0.05)      # la cresta
        muso = (p - V(0, -0.20, 0.55)) @ giro(0, -10)
        s.piu(ellissoide(muso, (0, 0, 0.18), (0.70, 0.62, 0.62)), 0.06)
        s.piu(np.maximum(np.abs(ovale(p, (0, 0.0), 1.0, 1.08)) - 0.05, np.abs(y - 0.33) - 0.08), 0.03)
        s.piu(np.maximum(np.abs(ovale(p, (0, 0.0), 1.0, 1.08)) - 0.07, np.abs(y + 0.88) - 0.09), 0.03)
        s.meno(np.maximum(np.maximum(np.abs(y - 0.18 - 0.16 * np.abs(x)) - 0.075, np.abs(x) - 0.74), 0.30 - z), 0.02, 1.0)
        for i in range(3):
            for k in range(4):
                s.meno(capsula(q, V(0.14 + 0.13 * i, -0.16 - 0.15 * k, 0.2), V(0.16 + 0.17 * i, -0.18 - 0.15 * k, 2.0), 0.036, 0.036), 0.01, 1.0)
        s.meno(ellissoide(p, (0.62, 0.92, -0.35), (0.42, 0.34, 0.50)) + 0.22 * (rumore(p, 2.6, 67) - 0.5), 0.02)
        s.d = consuma(s.d, p, 0.022, 2.0, 68, 0.04)
        return s.fine()
    return scolpisci(f, (-1.35, -1.25, -1.6), (1.35, 1.85, 1.75), 0.062)


def giurato_spada():
    """La spada del gigante, piantata: y = 0 al suolo del basamento, l'elsa sotto le mani. Davanti ha una gola dove corre la luce."""
    def f(p):
        x, y, z = p.T; q = specchia(p)
        s = Pezzi()
        larga = 0.30 + 0.05 * np.clip(y / 3.4, 0, 1)
        s.piu(np.maximum((np.abs(x) / larga + np.abs(z) / 0.135 - 1.0) * 0.11, fra(p, -0.05, 3.45)))
        s.meno(np.maximum(np.abs(x) - 0.055, np.maximum(0.085 - np.abs(z), fra(p, 0.35, 3.25))), 0.01)
        s.piu(catena(q, *curva([(0, 3.52, 0), (0.55, 3.55, 0), (1.00, 3.42, 0), (1.20, 3.16, 0)], [0.17, 0.14, 0.115, 0.05]), 0.03), 0.05)
        s.piu(ellissoide(p, (0, 3.50, 0.0), (0.24, 0.27, 0.23)), 0.05).piu(ellissoide(p, (0, 3.50, 0.20), (0.10, 0.12, 0.07)), 0.0, 1.0)
        s.piu(capsula(p, V(0, 3.6, 0), V(0, 4.62, 0), 0.115, 0.10) - 0.018 * np.cos(y * 38), 0.03)
        s.piu(ellissoide(p, (0, 4.78, 0), (0.24, 0.22, 0.20)), 0.04)
        s.d = consuma(s.d, p, 0.02, 1.7, 69, 0.035)
        return s.fine()
    return scolpisci(f, (-1.45, -0.2, -0.42), (1.45, 5.2, 0.42), 0.052)


# ------------------------------------------------------------------ la mano che esce dal lago (dieci metri; il palmo in su, le dita verso +z che si alzano)
def mano():
    def f(p):
        x, y, z = p.T
        s = Pezzi()
        # polso e avambraccio
        s.piu(capsula(p, V(0.1, -1.6, -1.3), V(0.0, 3.2, -0.6), 2.35, 1.85))
        s.piu(ellissoide(p, (0.0, 4.35, 0.3), (3.05, 1.25, 3.0)), 0.9)
        s.piu(ellissoide(p, (1.75, 4.75, -0.7), (1.35, 1.05, 2.0), giro(1, -22)), 0.6)       # il monte del pollice
        s.piu(ellissoide(p, (-1.95, 4.75, -0.4), (1.0, 0.95, 2.1)), 0.6)                     # il bordo della mano
        for i, bx in enumerate((-2.25, -0.75, 0.75, 2.2)):
            s.piu(ellissoide(p, (bx, 4.95, 2.35), (0.78, 0.66, 0.8)), 0.4)
        # quattro dita, tre falangi ciascuna, che si chiudono a coppa; l'indice è spezzato a metà
        for i, (bx, lun, alza) in enumerate(((-2.30, 0.80, 4), (-0.78, 1.0, 0), (0.78, 0.98, -2), (2.25, 0.90, -4))):
            pt = [V(bx, 4.75, 2.9)]; inc = 26.0 + alza
            for l in (2.15, 1.65, 1.25):
                a = np.radians(inc); pt.append(pt[-1] + V(-0.05 * bx * 0.6, np.sin(a), np.cos(a)) * l * lun); inc += 32.0
            r = [0.80, 0.70, 0.62, 0.46] if i else [0.66, 0.58, 0.50, 0.38]
            dito = catena(p, pt, r, 0.12)
            for j in (1, 2):
                dito = fondi(dito, np.linalg.norm(p - pt[j] + V(0, 0.10, -0.10), axis=1) - r[j] * 1.05, 0.12)
            if i == 3:                                   # l'indice
                m = pt[1] * 0.35 + pt[2] * 0.65; v = pt[2] - pt[1]; v = v / np.linalg.norm(v)
                dito = np.maximum(dito, (p - m) @ v - 0.55 * (rumore(p, 1.3, 71) - 0.5))
            else:                                        # l'unghia
                n_ = pt[3] - pt[2]; n_ = n_ / np.linalg.norm(n_); dietro = V(0, -n_[2], n_[1])
                dito = togli(dito, ellissoide(p, tuple(pt[3] + dietro * r[3] * 1.05), (r[3] * 0.62, r[3] * 0.75, 0.22)), 0.05)
            s.piu(dito, 0.35)
        s.piu(catena(p, [(2.5, 4.6, -0.6), (4.35, 5.9, 0.6), (4.75, 7.5, 1.5), (4.45, 8.7, 2.1)], [1.05, 0.90, 0.78, 0.55], 0.3), 0.7)
        # le linee del palmo e la conca
        s.meno(np.linalg.norm((p - V(0.0, 8.2, 0.7)) * V(1, 1, 0.9), axis=1) - 2.75, 0.8)
        for pp, rr in (([(-2.4, 5.5, 1.5), (-0.4, 5.5, 1.0), (1.6, 5.5, 1.9)], 0.10), ([(2.3, 5.4, 1.0), (0.6, 5.5, 0.1), (-1.9, 5.5, -0.5)], 0.10), ([(2.4, 5.4, 0.9), (1.0, 5.5, -0.5), (0.5, 5.5, -2.0)], 0.12)):
            q = p.copy(); q[:, 1] = 0; s.meno(np.maximum(catena(q, [(a, 0, c) for a, _, c in pp], [rr] * 3, 0.05), 4.6 - y), 0.08)
        # la benda di pietra incisa al polso
        w = (p - V(0.02, 1.9, -0.8)) @ giro(0, 8)
        s.piu(np.maximum(np.abs(np.hypot(w[:, 0], w[:, 2]) - 2.06) - 0.17, np.abs(w[:, 1]) - 0.52), 0.05)
        an = np.arctan2(w[:, 0], w[:, 2])
        greca = np.maximum(np.maximum(np.abs(np.abs(((an * 9 / np.pi) % 1.0) - 0.5) - 0.24) - 0.10, np.abs(w[:, 1]) - 0.30), 2.08 - np.hypot(w[:, 0], w[:, 2]))
        s.meno(greca * 0.6, 0.02)
        s.d = consuma(s.d, p, 0.08, 0.6, 72, 0.13)
        return s.fine()
    return scolpisci(f, (-4.6, -1.5, -4.4), (6.3, 10.6, 8.6), 0.19)


# ------------------------------------------------------------------ il guerriero di terracotta delle nicchie (1,95 m con la sua base) e il guardiano di bronzo
def _guerriero(p, elmo=False):
    q = specchia(p); x, y, z = p.T
    s = Pezzi()
    s.piu(scatola(p, (0, 0.07, 0.07), (0.31, 0.07, 0.32), 0.02))
    # scarpe, gambe fasciate, la tunica che si apre
    s.piu(catena(q, [(0.125, 0.19, -0.02), (0.150, 0.175, 0.13)], [0.066, 0.055]), 0.02)
    s.piu(capsula(q, V(0.125, 0.20, -0.01), V(0.115, 0.62, 0.0), 0.068, 0.095) - 0.004 * np.cos(y * 150), 0.02)
    a = np.arctan2(x, z); t = np.clip((y - 0.50) / 0.55, 0, 1)
    onda = np.cos(a * 11 + 1.2 * np.sin(y * 6)) * 0.6 + np.cos(a * 21 + 1.0) * 0.4
    s.piu(np.maximum(ovale(p, (0, 0), 0.205 + 0.115 * (1 - t), 0.160 + 0.100 * (1 - t)) - 0.013 * (1.15 - t) * onda, fra(p, 0.50 + 0.018 * np.cos(a * 11), 1.08)), 0.02)
    # la corazza di lamelle: file di piastrine che si coprono, fino a metà coscia
    ty = np.clip((y - 0.74) / 0.76, 0, 1)
    giacca = ovale(p, (0, 0.0), 0.245 - 0.055 * np.sin(ty * np.pi) ** 1.2 + 0.045 * ty, 0.190 - 0.030 * np.sin(ty * np.pi) + 0.012 * ty)
    riga = y / 0.074; k = np.floor(riga); f_ = riga - k
    col = a / (2 * np.pi) * 26 + 0.5 * (k % 2); g_ = np.abs(col - np.floor(col) - 0.5)
    lamelle = -0.013 * f_ - 0.010 * liscio(0.40, 0.49, g_) + 0.006
    s.piu(np.maximum(giacca - 0.010 - lamelle - 0.004, fra(p, 0.735, 1.50)), 0.008)
    s.piu(np.maximum(np.abs(ovale(p, (0, 0), 0.215, 0.180)) - 0.022, np.abs(y - 1.045) - 0.032), 0.01)
    s.piu(anello(p, (0, 1.045, 0.200), 2, 0.040, 0.014), 0.008)
    # la sciarpa al collo e le spalle a lamelle
    s.piu(anello(p * V(1, 1, 1.12), (0, 1.535, 0.005), 1, 0.098, 0.047) - 0.008 * np.cos(a * 9 + y * 40), 0.02)
    for j in (3, 2, 1, 0):
        c = V(0.235 + 0.022 * j, 1.47 - 0.066 * j, 0.0); r = 0.112
        s.piu(np.maximum(np.linalg.norm((q - c) * V(1.0, 1.0, 0.86), axis=1) - r, c[1] - 0.042 - q[:, 1]) - 0.004, 0.006)
    # le braccia: i gomiti fuori, le mani sul pomo
    s.piu(catena(q, [(0.255, 1.42, 0.0), (0.315, 1.17, 0.07), (0.070, 1.125, 0.262)], [0.082, 0.070, 0.044], 0.02) - 0.004 * np.cos(q[:, 0] * 90 + y * 60), 0.02)
    s.piu(cerchio(q, (0.315, 1.17, 0.07), (0.070, 1.125, 0.262), 0.72, 0.056, 0.012), 0.006)
    s.piu(ellissoide(p, (0.005, 1.120, 0.285), (0.074, 0.040, 0.050)), 0.015)
    s.piu(ellissoide(p, (-0.005, 1.155, 0.280), (0.070, 0.034, 0.048)), 0.012)
    for j in range(4):
        fx = -0.048 + 0.032 * j
        s.piu(catena(p, [(fx, 1.172, 0.300), (fx, 1.160, 0.336), (fx, 1.112, 0.342)], [0.017, 0.017, 0.013], 0.005), 0.005)
    # la spada davanti
    zs = z - 0.055 * (1.06 - y)                                                                    # la punta più avanti dell'elsa: la lama resta fuori dalla veste
    s.piu(np.maximum((np.abs(x) / 0.050 + np.abs(zs - 0.306) / 0.036 - 1.0) * 0.026, fra(p, 0.11, 0.98)), 0.004)
    s.piu(scatola(p, (0, 0.985, 0.309), (0.115, 0.020, 0.028), 0.012), 0.006).piu(capsula(p, V(0, 0.99, 0.306), V(0, 1.10, 0.292), 0.020, 0.020), 0.006)
    # il collo e la testa, scolpita coi suoi numeri (dal mezzo del cranio)
    s.piu(capsula(p, V(0, 1.50, 0.0), V(0, 1.63, 0.006), 0.060, 0.056), 0.02)
    vicini = y > 1.52
    if vicini.any():
        t = (_testa_guardiano if elmo else _testa_guerriero)(p[vicini] - V(0, 1.735, 0))
        s.m[vicini] = np.where(t.d < s.d[vicini], t.m, s.m[vicini]); s.d[vicini] = fondi(s.d[vicini], t.d, 0.006)
    return s


def _volto(p, s):
    """Un volto d'uomo severo: ossa larghe, palpebre pesanti, la ruga in mezzo alla fronte. Origine nel mezzo del cranio."""
    q = specchia(p); x, y, z = p.T
    s.piu(ellissoide(p, (0, 0.022, -0.012), (0.083, 0.106, 0.099)))
    s.piu(ellissoide(p, (0, -0.040, 0.028), (0.063, 0.076, 0.064)), 0.030)
    s.piu(ellissoide(p, (0, -0.100, 0.066), (0.027, 0.018, 0.019)), 0.018)                                    # il mento
    s.piu(ellissoide(q, (0.054, -0.070, 0.020), (0.018, 0.026, 0.026)), 0.020)                                # gli angoli della mascella
    s.piu(ellissoide(q, (0.047, -0.016, 0.064), (0.024, 0.015, 0.022)), 0.014)                                # gli zigomi
    s.meno(ellissoide(q, (0.050, -0.052, 0.082), (0.016, 0.024, 0.014)), 0.016)                               # le guance scavate
    s.meno(ellissoide(q, (0.034, 0.012, 0.100), (0.027, 0.0155, 0.021)), 0.010)                               # le orbite
    s.piu(np.linalg.norm((q - V(0.034, 0.009, 0.0715)) * V(0.86, 1, 1), axis=1) - 0.0172, 0.002)
    s.piu(catena(q, *curva([(0.0125, 0.006, 0.0875), (0.024, 0.0165, 0.0925), (0.040, 0.0170, 0.0900), (0.058, 0.0080, 0.0755)], [0.0030, 0.0050, 0.0052, 0.0032]), 0.002), 0.0025)
    s.piu(catena(q, *curva([(0.0135, 0.004, 0.0865), (0.028, -0.0025, 0.0905), (0.044, -0.0015, 0.0870), (0.057, 0.0060, 0.0755)], [0.0026, 0.0038, 0.0038, 0.0026]), 0.002), 0.0025)
    s.piu(catena(q, *curva([(0.0070, 0.0245, 0.0990), (0.024, 0.0355, 0.1010), (0.046, 0.0400, 0.0920), (0.068, 0.0290, 0.0720)], [0.0075, 0.0095, 0.0085, 0.0045]), 0.003)
          - 0.0010 * np.cos(q[:, 0] * 520 + y * 240), 0.0055)                                                 # le sopracciglia, a ciuffi
    s.meno(capsula(q, V(0.0035, 0.020, 0.107), V(0.0050, 0.046, 0.102), 0.0022, 0.0012), 0.003)               # la ruga
    s.piu(catena(p, *curva([(0, 0.026, 0.0920), (0, 0.004, 0.1030), (0, -0.018, 0.1165), (0, -0.0305, 0.1200)], [0.0085, 0.0085, 0.0110, 0.0125]), 0.003), 0.006)
    s.piu(ellissoide(q, (0.0140, -0.0330, 0.1035), (0.0088, 0.0082, 0.0110)), 0.0045)                         # le ali del naso e le narici
    s.meno(ellissoide(q, (0.0072, -0.0425, 0.1110), (0.0040, 0.0040, 0.0065)), 0.0015)
    s.meno(catena(q, *curva([(0.0215, -0.030, 0.1020), (0.0330, -0.048, 0.0950), (0.0370, -0.070, 0.0840)], [0.0026, 0.0030, 0.0010]), 0.002), 0.005)
    s.piu(catena(q, [(0.0, -0.0595, 0.1050), (0.0120, -0.0580, 0.1030), (0.0270, -0.0640, 0.0920)], [0.0060, 0.0058, 0.0026], 0.002), 0.003)
    s.piu(catena(q, [(0.0, -0.0730, 0.1020), (0.0130, -0.0720, 0.0990), (0.0240, -0.0675, 0.0920)], [0.0072, 0.0062, 0.0024], 0.002), 0.003)
    s.meno(catena(q, [(0.0, -0.0665, 0.1090), (0.0140, -0.0655, 0.1055), (0.0285, -0.0665, 0.0940)], [0.0021, 0.0021, 0.0014], 0.001), 0.001)
    s.piu(ellissoide(q, (0.0835, -0.004, -0.012), (0.0085, 0.0300, 0.0190), giro(0, -12)), 0.004)             # le orecchie, col padiglione
    s.meno(ellissoide(q, (0.0915, 0.000, -0.007), (0.0050, 0.0170, 0.0095), giro(0, -12)), 0.003)
    s.piu(ellissoide(q, (0.0830, -0.033, -0.004), (0.0070, 0.0100, 0.0080)), 0.004)
    return s


def _testa_guerriero(p):
    s = _volto(p, Pezzi()); q = specchia(p); x, y, z = p.T
    # i baffi che scendono e il pizzo, a ciocche
    s.piu(catena(q, *curva([(0.0030, -0.0490, 0.1110), (0.0200, -0.0515, 0.1070), (0.0360, -0.0640, 0.0950), (0.0420, -0.0860, 0.0840)], [0.0046, 0.0066, 0.0056, 0.0018]), 0.002)
          - 0.0011 * np.cos(q[:, 0] * 420 - y * 620), 0.002)
    s.piu(catena(p, *curva([(0, -0.092, 0.0880), (0, -0.116, 0.0890), (0, -0.142, 0.0830), (0, -0.166, 0.0740)], [0.0150, 0.0145, 0.0100, 0.0025]), 0.003) - 0.0013 * np.cos(x * 620 + 1.0), 0.004)
    # i capelli tirati verso la crocchia, la fascia sulla fronte
    nodo = V(0.018, 0.128, -0.030); w = p - nodo; giro_c = np.arctan2(w[:, 0], w[:, 2]); basso = 0.056 - 0.115 * liscio(0.06, -0.06, z) - 0.030 * liscio(0.05, 0.085, np.abs(x)) * (z < 0.03)
    s.piu(np.maximum(ellissoide(p, (0, 0.034, -0.018), (0.0925, 0.1080, 0.1040)) - 0.0012 * np.cos(giro_c * 58 + 2.2 * np.sin(giro_c * 5 + y * 30)), basso - y), 0.002)
    s.piu(anello((p - V(0, 0.062, -0.014)) * V(1.0, 1.0, 0.885), (0, 0, 0), 1, 0.0905, 0.0046), 0.001)
    s.piu(capsula(p, V(0.010, 0.118, -0.024), nodo, 0.030, 0.022), 0.006)
    s.piu(anello(p - nodo, (0, 0, 0), 1, 0.021, 0.0062), 0.002)
    c = nodo + V(0.004, 0.034, -0.004); v = p - c; al = np.arctan2(v[:, 0], v[:, 2])
    s.piu(ellissoide(p, tuple(c), (0.038, 0.031, 0.036)) - 0.0022 * np.cos(al * 9 + v[:, 1] * 190), 0.003)
    s.piu(capsula(p, V(-0.050, 0.150, -0.012), V(0.092, 0.166, -0.050), 0.0036, 0.0036), 0.001).piu(np.linalg.norm(p - V(0.094, 0.1665, -0.0505), axis=1) - 0.0085, 0.001)
    return s


def _testa_guardiano(p):
    s = _volto(p, Pezzi()); q = specchia(p); x, y, z = p.T; ax = np.abs(x)
    # la maschera di guerra: guance di lama, la smorfia coi denti in fuori, i baffi di ferro
    guscio = np.maximum(np.abs(ellissoide(p, (0, -0.040, 0.026), (0.077, 0.092, 0.080))) - 0.0060, np.maximum(-0.020 - z, y + 0.012 + 0.30 * np.maximum(0.035 - ax, 0)))
    s.piu(guscio, 0.004)
    s.piu(catena(q, *curva([(0.020, -0.012, 0.1010), (0.046, -0.010, 0.0930), (0.078, -0.022, 0.0500)], [0.0050, 0.0065, 0.0050]), 0.002), 0.004)
    s.meno(ellissoide(p, (0, -0.077, 0.108), (0.036, 0.0155, 0.022)), 0.003)
    for k in range(4):                                                                                         # i denti
        dx = 0.0045 + 0.0088 * k; zz = 0.0985 - 0.11 * dx ** 1.25
        s.piu(ellissoide(q, (dx, -0.0675 + 0.10 * dx, zz), (0.0043, 0.0070, 0.0050)), 0.001).piu(ellissoide(q, (dx, -0.0875 - 0.05 * dx, zz - 0.001), (0.0043, 0.0065, 0.0050)), 0.001)
    s.piu(catena(q, [(0.0290, -0.0900, 0.0940), (0.0320, -0.0660, 0.1000), (0.0315, -0.0480, 0.0985)], [0.0062, 0.0050, 0.0012], 0.001), 0.001)          # le zanne
    s.piu(catena(q, *curva([(0.0040, -0.0510, 0.1160), (0.0260, -0.0490, 0.1150), (0.0500, -0.0620, 0.0980), (0.0640, -0.0900, 0.0780)], [0.0050, 0.0085, 0.0070, 0.0020]), 0.002)
          - 0.0012 * np.cos(q[:, 0] * 420 - y * 560), 0.002)
    s.piu(catena(p, *curva([(0, -0.104, 0.0980), (0, -0.128, 0.0980), (0, -0.152, 0.0860)], [0.0130, 0.0110, 0.0030]), 0.003) - 0.0014 * np.cos(x * 560), 0.004)
    # l'elmo: calotta a spicchi, l'orlo, la visiera
    al = np.arctan2(x, z + 0.006)
    coppo = ellissoide(p, (0, 0.034, -0.006), (0.111, 0.120, 0.123)) - 0.0040 * np.abs(np.cos(al * 8)) ** 6
    s.piu(np.maximum(coppo, 0.036 - y), 0.002)
    s.piu(np.maximum(np.abs(ovale(p, (0, -0.006), 0.113, 0.125)) - 0.0085, np.abs(y - 0.040) - 0.0110), 0.003)
    for b in np.linspace(0.2, 2.9, 9):                                                                         # i chiodi dell'orlo
        s.piu(np.linalg.norm(q - V(np.sin(b) * 0.1215, 0.040, np.cos(b) * 0.1335 - 0.006), axis=1) - 0.0055, 0.001)
    s.piu(np.maximum(np.abs(y - 0.038 + 0.55 * (z - 0.105) + 1.6 * x * x) - 0.0062, np.maximum(ovale(p, (0, 0.012), 0.112, 0.160), 0.095 - z)), 0.003)
    # il paranuca: quattro lame che si allargano ai lati e dietro
    for k in range(4):
        yy = 0.026 - 0.036 * k; r = 0.120 + 0.0150 * k
        falda = np.abs(ovale(p, (0, -0.012), r + 0.36 * (yy + 0.018 - y), r + 0.004 + 0.36 * (yy + 0.018 - y))) - 0.0070 - 0.0016 * np.cos(al * 40 + k * 3.14)
        s.piu(np.maximum(np.maximum(falda, np.abs(y - yy) - 0.0195), z - 0.052 + 0.012 * k), 0.001)
    # la luna crescente sulla fronte, le corna, il cimiero
    luna = np.maximum(np.hypot(x, y - 0.094) - 0.034, 0.0285 - np.hypot(x, y - 0.107)); s.piu(np.maximum(luna, np.abs(z - 0.1235 + 0.30 * (y - 0.060)) - 0.0062), 0.0, 1.0)
    s.piu(np.linalg.norm(p - V(0, 0.103, 0.108), axis=1) - 0.0125, 0.0, 1.0)
    s.piu(catena(q, *curva([(0.072, 0.082, 0.066), (0.132, 0.122, 0.088), (0.176, 0.208, 0.070), (0.160, 0.300, 0.040), (0.126, 0.352, 0.026)], [0.0230, 0.0215, 0.0165, 0.0105, 0.0050]), 0.004)
          - 0.0022 * liscio(0.25, 0.10, y) * np.cos(y * 230 + q[:, 0] * 120), 0.005)
    s.piu(catena(p, *curva([(0, 0.138, -0.008), (0, 0.190, -0.014), (0, 0.262, -0.030), (0, 0.352, -0.062)], [0.0200, 0.0240, 0.0270, 0.0060]), 0.004) - 0.0030 * np.cos(y * 150), 0.006)
    s.piu(anello(p, (0, 0.158, -0.010), 1, 0.0230, 0.0070), 0.002)
    return s


def _due_finezze(f, mn, mx, taglio, corpo, testa):
    """Il corpo coi suoi passi e, da `taglio` in su, la testa molto più fine."""
    giu = scolpisci(f, mn, (mx[0], taglio + 0.10, mx[2]), corpo); su = scolpisci(f, (mn[0] * 0.62, taglio - 0.012, mn[2] * 0.62), (mx[0] * 0.62, mx[1], mx[2] * 0.62), testa)
    p, n, c, t = giu
    t = t[~(p[t][:, :, 1] > taglio + 0.004).any(1)]
    usati = np.unique(t); nuovo = -np.ones(len(p), np.int64); nuovo[usati] = np.arange(len(usati))
    return insieme((p[usati], n[usati], c[usati], nuovo[t]), su)


def guerriero():
    def f(p):
        s = _guerriero(p); s.d = consuma(s.d, p, 0.004, 6.0, 81, 0.008 * liscio(1.56, 1.46, p[:, 1])); return s.fine()
    return _due_finezze(f, (-0.46, -0.03, -0.34), (0.46, 2.02, 0.42), 1.585, 0.0150, 0.0052)


def guardiano():
    def f(p):
        s = _guerriero(p, True); s.d = consuma(s.d, p, 0.003, 5.0, 82, 0.006 * liscio(1.56, 1.46, p[:, 1])); return s.fine()
    return _due_finezze(f, (-0.46, -0.03, -0.34), (0.46, 2.16, 0.42), 1.585, 0.0135, 0.0056)


# ------------------------------------------------------------------ i centri dei tre villaggi (dentro un cerchio di 1,3 m: è l'ostacolo del vecchio pozzo)
def tubo(p, punti, raggi, su=(0, 1, 0)):
    """Un corpo lungo una curva: distanza, strada percorsa (metri), angolo attorno (0 = dalla parte di `fuori`, cioè lontano dall'asse y)."""
    pt = np.array(punti, float); ra = np.array(raggi, float)
    migliore = np.full(len(p), 9.0); strada = np.zeros(len(p)); ang = np.zeros(len(p)); fatto = 0.0
    for i in range(len(pt) - 1):
        a, b = pt[i], pt[i + 1]; ab = b - a; l = np.linalg.norm(ab)
        t = np.clip(((p - a) @ ab) / (l * l), 0, 1); c = a + t[:, None] * ab; w = p - c
        d = np.linalg.norm(w, axis=1) - (ra[i] + (ra[i + 1] - ra[i]) * t)
        m = d < migliore
        fuori = c * V(1, 0, 1); fuori = fuori / np.maximum(np.linalg.norm(fuori, axis=1), 1e-6)[:, None] + V(0, 0.55, 0)
        asse = ab / l; fuori = fuori - (fuori @ asse)[:, None] * asse; fuori = fuori / np.maximum(np.linalg.norm(fuori, axis=1), 1e-6)[:, None]
        lato = np.cross(asse, fuori)
        an = np.arctan2((w * lato).sum(1), (w * fuori).sum(1))
        migliore = np.where(m, d, migliore); strada = np.where(m, fatto + l * t, strada); ang = np.where(m, an, ang); fatto += l
    return migliore, strada, ang


def scaglie(strada, ang, passo=0.052, quante=16):
    """Il disegno delle scaglie a tegola: 0 in fondo, 1 sulla punta di ogni scaglia."""
    u = strada / passo; r = np.floor(u); f = u - r
    v = ang / (2 * np.pi) * quante + 0.5 * (r % 2); g = np.abs(v - np.floor(v) - 0.5) * 2
    return np.clip(1.15 - np.sqrt((g * 0.95) ** 2 + ((f - 0.1) * 0.95) ** 2), 0, 1)


def _curva_fitta(punti, raggi, n):
    c, r = curva(punti, raggi, n); return c, r


def _onda(p, c, giro_y, r, sp):
    """Una cresta d'acqua che si arriccia (di pietra), nel piano verticale girato di `giro_y` gradi."""
    a = np.radians(giro_y); f = V(np.sin(a), 0, np.cos(a))
    pt, ra = [], []
    for i in range(15):
        t = i / 14; b = np.radians(-70 + 330 * t); q = r * (1.0 - 0.62 * t)
        pt.append(V(*c) + f * (np.cos(b) * q) + V(0, np.sin(b) * q + r * 0.55, 0)); ra.append(sp * (1.0 - 0.72 * t))
    return catena(p, pt, ra, 0.01, None)


def fonte_drago():
    """La fonte del drago: s'avvolge a una rupe che esce dalle onde e si sporge con la testa; la perla sta sopra, dentro la spira. y = 0 al pelo dell'acqua."""
    n = 66; spira, raggi = [], []
    for i in range(n):
        t = i / (n - 1); b = np.radians(200 - 760 * t)
        r = 0.66 - 0.27 * t ** 0.8 + 0.03 * np.sin(t * 19)
        spira.append((np.sin(b) * r, 0.02 + 2.42 * t ** 1.05, np.cos(b) * r)); raggi.append(0.045 + 0.115 * np.sin(np.pi * min(1.0, t * 0.92 + 0.10)) ** 0.7)
    x0, y0, z0 = spira[-1]
    collo, rc = _curva_fitta([spira[-3], spira[-1], (x0 * 0.55 - 0.10, y0 + 0.30, z0 * 0.35 - 0.12), (-0.02, y0 + 0.50, 0.10), (0.0, y0 + 0.44, 0.40)], [raggi[-3], raggi[-1], 0.135, 0.13, 0.13], 6)
    corpo = spira[:-1] + collo[7:]; rr = raggi[:-1] + rc[7:]
    testa = drago_testa_formula(False); capo = V(0.0, y0 + 0.42, 0.50); k = 0.375
    gira = giro(0, 90 + 16)                                                              # il muso (+y della testa) verso +z e un po' in giù
    def f(p):
        x, y, z = p.T
        s = Pezzi()
        # la rupe
        a = np.arctan2(x, z)
        rup = np.hypot(x, z) - (0.25 + 0.27 * np.clip(1 - y / 1.0, 0, 1) ** 1.6 - 0.04 * np.clip(y / 2.6, 0, 1)) - 0.045 * np.cos(a * 5 + y * 2.1) - 0.20 * (rumore(p, 2.9, 91) - 0.5)
        rup = rup - 0.10 * np.abs(rumore(p * V(1, 0.55, 1), 6.0, 92) - 0.5) - 0.05 * (np.floor(rumore(p, 4.4, 94) * 4) / 4)        # spacchi e gradini
        s.piu(np.maximum(rup, fra(p, -0.25, 2.72 + 0.10 * np.cos(a * 3))), 0.0, 2.0)
        # le onde ai piedi
        for i in range(9):
            b = 40 * i + 8; r = 0.80 if i % 2 else 0.66
            s.piu(_onda(p, (np.sin(np.radians(b)) * r * 0.72, -0.10 + 0.05 * (i % 3), np.cos(np.radians(b)) * r * 0.72), b + (70 if i % 2 else -70), 0.17 + 0.05 * (i % 3), 0.085), 0.03)
        # il corpo, con le scaglie sul dorso e le fasce sulla pancia
        d, st, an = tubo(p, corpo, rr)
        dorso = liscio(1.95, 1.65, np.abs(an))
        d = d - 0.016 * scaglie(st, an, 0.060, 15) * dorso + 0.010 * (1 - dorso) * (0.5 + 0.5 * np.cos(st * 2 * np.pi / 0.085))
        # la cresta: denti di fiamma lungo il dorso
        dente = (st / 0.105) % 1.0
        d = d - 0.075 * np.exp(-(an / 0.20) ** 2) * (1 - dente) ** 1.2 * liscio(0.02, 0.35, st)
        s.piu(d * 0.82, 0.015)
        # la testa
        w = ((p - capo) @ gira) / k
        td, ex = testa(w); td = td * k
        s.m = np.where(td < s.d, ex["gemma"], s.m); s.d = fondi(s.d, td, 0.03)
        for lato in (-1, 1):                                                             # i baffi, che tornano indietro lungo il collo
            s.piu(catena(p, *curva([(lato * 0.08, capo[1] - 0.08, 1.02), (lato * 0.30, capo[1] + 0.02, 1.06), (lato * 0.50, capo[1] - 0.16, 0.86), (lato * 0.60, capo[1] - 0.02, 0.56), (lato * 0.52, capo[1] + 0.18, 0.34)],
                                      [0.026, 0.026, 0.024, 0.020, 0.010], 5), 0.004), 0.01, 1.0)
        for b, l in ((0.0, 0.30), (0.05, 0.22), (-0.05, 0.22)):                          # la barba
            s.piu(catena(p, *curva([(b * 0.6, capo[1] - 0.34, 0.76), (b, capo[1] - 0.46, 0.76), (b * 1.8, capo[1] - 0.40 - l, 0.66)], [0.045, 0.036, 0.010], 4), 0.004), 0.03)
        # due zampe che artigliano la rupe
        for (o, g, u) in (((0.36, 1.80, 0.28), (0.50, 1.62, 0.46), (0.40, 1.42, 0.40)), ((-0.40, 0.98, 0.34), (-0.60, 0.86, 0.50), (-0.50, 0.64, 0.42))):
            s.piu(catena(p, [o, g, u], [0.085, 0.070, 0.055], 0.02), 0.03)
            for j in range(4):
                t = -1.2 + 0.8 * j; m = V(*u) + V(np.cos(t) * 0.085 * np.sign(u[0]), -0.055 + 0.05 * np.sin(t), 0.05 * np.sin(t) - 0.02)
                s.piu(catena(p, [u, tuple(m), tuple(m + V(-0.035 * np.sign(u[0]), -0.085, -0.05))], [0.034, 0.030, 0.006], 0.008), 0.01)
        s.d = consuma(s.d, p, 0.008, 3.0, 93, 0.0)
        return s.fine()
    return scolpisci(f, (-1.12, -0.30, -1.12), (1.12, 3.85, 1.50), 0.031)


def braciere_fenice():
    """Tre fenici di bronzo spalla a spalla reggono la conca del fuoco: le ali l'abbracciano da fuori e salgono oltre l'orlo come fiamme.
    y = 0 sul basamento, l'orlo della conca a 1,60."""
    penne = []                                                                          # (percorso srotolato: arco, altezza, raggio; larghezza)
    for ordine, (quante, larga, rad) in enumerate(((7, 0.088, 1.10), (6, 0.078, 1.155), (5, 0.070, 1.20))):
        for i in range(quante):
            t = i / (quante - 1)
            a = V(0.20 + 0.10 * t, 0.98 - 0.12 * t, 0.72 + 0.10 * ordine)
            lungo = (1.0, 0.66, 0.38)[ordine]
            e = V(0.36 + 0.86 * t ** 0.9, 2.16 - 0.94 * t ** 1.15, rad)
            e = a + (e - a) * V(lungo, lungo, 1.0); m = (a + e) / 2 + V(0.10, -0.02, 0.06) * lungo + V(0, 0, 0.5 * (rad - a[2]))
            penne.append((*curva([tuple(a), tuple(m), tuple(e)], [larga * 0.7, larga * 1.15, 0.022], 6), (a + e) / 2, np.linalg.norm(e - a) * 0.62 + 0.14))
    def f(p0):
        x0, y, z0 = p0.T
        an = np.arctan2(x0, z0); r = np.hypot(x0, z0); terzo = 2 * np.pi / 3
        an = (an + terzo / 2) % terzo - terzo / 2                                        # tre uguali: se ne scolpisce una, che guarda +z
        p = np.stack([np.sin(an) * r, y, np.cos(an) * r], 1); q = specchia(p); x, y, z = p.T
        s = Pezzi()
        # il fusto in mezzo e la conca, con una fascia di perle
        s.piu(np.maximum(r - 0.22 - 0.16 * np.clip(1 - y / 0.35, 0, 1) ** 2 - 0.02 * np.cos(an * 12), fra(p, 0.0, 1.30)))
        s.piu(np.maximum(ellissoide(p0, (0, 1.62, 0), (0.96, 0.62, 0.96)), y - 1.60), 0.05)
        s.piu(np.hypot(r - 0.95, y - 1.585) - 0.052, 0.015)
        gr = 2 * np.pi / 60; ag = (np.arctan2(x0, z0) + gr / 2) % gr - gr / 2
        s.piu(np.sqrt((ag * 0.90) ** 2 + (r - 0.905) ** 2 + (y - 1.455) ** 2) - 0.036, 0.008)
        s.meno(ellissoide(p0, (0, 1.70, 0), (0.86, 0.46, 0.86)), 0.02)
        # le ali, in coordinate srotolate attorno alla conca: penne piatte che si coprono
        w = np.stack([np.abs(an) * 1.12, y, r], 1)
        for k, (pp, rr, c, l) in enumerate(penne):
            s.piu(attorno(w, c, l, lambda v, pp=pp, rr=rr: catena(v, pp, rr, 0.0, (1, 1, 2.1)) * 0.75), 0.006)
        s.piu(catena(w, *curva([(0.10, 1.02, 0.62), (0.26, 1.12, 0.84), (0.44, 1.02, 0.98), (0.66, 0.84, 1.00)], [0.115, 0.105, 0.085, 0.040], 5), 0.01) - 0.010 * np.cos(w[:, 0] * 62), 0.03)
        # il petto in fuori, piume a tegola
        petto = ellissoide(p, (0, 0.84, 0.56), (0.235, 0.37, 0.250), giro(0, -14))
        s.piu(petto - 0.024 * scaglie(1.4 - y + 0.4 * np.abs(x), np.arctan2(x, z - 0.36), 0.090, 20), 0.03)
        # il collo a esse e la testa che guarda fuori, sopra l'orlo
        collo = catena(p, *curva([(0, 1.04, 0.62), (0, 1.32, 0.94), (0, 1.62, 1.13), (0, 1.92, 1.08), (0, 2.10, 1.10)], [0.190, 0.145, 0.115, 0.100, 0.100], 6), 0.02)
        s.piu(collo - 0.014 * scaglie(2.2 - y, np.arctan2(x, z - 0.95), 0.070, 12), 0.04)
        s.piu(ellissoide(p, (0, 2.15, 1.14), (0.108, 0.115, 0.145)), 0.03)
        s.piu(catena(p, *curva([(0, 2.165, 1.23), (0, 2.150, 1.36), (0, 2.090, 1.45), (0, 2.010, 1.455)], [0.066, 0.052, 0.030, 0.008], 5), 0.005), 0.015)
        s.piu(catena(p, [(0, 2.095, 1.24), (0, 2.065, 1.34), (0, 2.050, 1.38)], [0.040, 0.027, 0.010], 0.005), 0.012)
        s.piu(ellissoide(q, (0.080, 2.180, 1.205), (0.026, 0.030, 0.034)), 0.0, 1.0)
        s.piu(catena(q, [(0.035, 2.232, 1.265), (0.100, 2.232, 1.180), (0.125, 2.235, 1.050)], [0.017, 0.023, 0.008], 0.004), 0.01)
        for dx, alto, dietro in ((0.0, 0.42, 0.00), (0.085, 0.34, -0.03), (0.150, 0.22, -0.08)):                      # il ciuffo: gambi con l'occhio in cima
            c = V(dx * 1.5, 2.24 + alto, 0.93 + dietro)
            s.piu(catena(q, *curva([(dx * 0.35, 2.21, 1.11), (dx, 2.24 + alto * 0.55, 1.035 + dietro * 0.5), tuple(c)], [0.034, 0.026, 0.026], 4), 0.003), 0.010)
            s.piu(ellissoide(q, tuple(c), (0.046, 0.080, 0.034)), 0.010, 1.0)
        # le zampe sulla base
        s.piu(catena(q, [(0.095, 0.58, 0.56), (0.11, 0.34, 0.62), (0.11, 0.07, 0.68)], [0.095, 0.052, 0.040], 0.02), 0.03)
        for dx in (-0.065, 0.0, 0.065):
            s.piu(catena(q, [(0.11, 0.06, 0.68), (0.11 + dx, 0.050, 0.80), (0.11 + dx * 1.4, 0.012, 0.865)], [0.034, 0.031, 0.010], 0.005), 0.01)
        # le code: nastri piatti che scendono fra una e l'altra e si arricciano a terra, con l'occhio d'oro
        for i, (arco, l) in enumerate(((0.36, 1.05), (0.66, 0.98), (0.98, 1.06))):
            pp, rr = curva([(arco * 0.35, 0.86, 0.36), (arco * 0.62, 0.50, 0.56), (arco * 0.92, 0.13, l * 0.86), (arco, 0.07, l), (arco * 1.02, 0.17, l + 0.12)], [0.05, 0.075, 0.095, 0.085, 0.030], 5)
            v = np.stack([np.abs(an) * np.maximum(r, 0.55), y, r], 1)
            u = V(*pp[0]); d = catena(v, pp, rr, 0.0, (0.72, 1.5, 1.0)) * 0.8
            s.piu(d - 0.010 * np.cos((r + y * 0.4) * 60 + np.abs(v[:, 0] - arco * 0.8) * 40), 0.012)
            s.piu(ellissoide(v, (arco * 0.985, 0.115, l * 0.965), (0.070, 0.045, 0.085)), 0.008, 1.0)
        s.d = consuma(s.d, p0, 0.005, 3.0, 95, 0.0)
        return s.fine()
    return scolpisci(f, (-1.55, -0.06, -1.55), (1.55, 2.86, 1.62), 0.038)


def _pennellate(d, tratti):
    """Strisce sul volto: 1 dove la direzione `d` (dal centro della testa) passa entro la larghezza di uno dei tratti [punti, larghezza in capo, larghezza in punta]."""
    segno = np.zeros(len(d))
    for punti, la, lb in tratti:
        q = [V(*c) / np.linalg.norm(c) for c in punti]
        for i in range(len(q) - 1):
            ab = q[i + 1] - q[i]; t = np.clip(((d - q[i]) @ ab) / (ab @ ab), 0, 1); tutto = (i + t) / (len(q) - 1)
            largo = (la + (lb - la) * tutto) * (0.55 + 0.45 * np.sin(np.pi * np.clip(tutto * 0.9 + 0.08, 0, 1)))
            segno = np.maximum(segno, liscio(1.0, 0.72, np.linalg.norm(d - q[i] - t[:, None] * ab, axis=1) / np.maximum(largo, 0.004)))
    return segno


def _tigre_testa(w):
    """La testa che ruggisce, nel suo spazio (il muso verso +z): cranio largo, basette a ciocche, muso squadrato, zanne, lingua."""
    q = specchia(w); wx, wy, wz = w.T
    t = Pezzi()
    t.piu(ellissoide(w, (0, 0.060, -0.040), (0.205, 0.185, 0.215)))
    t.piu(ellissoide(w, (0, 0.165, 0.050), (0.125, 0.065, 0.125)), 0.05)                       # la fronte
    t.piu(ellissoide(q, (0.135, 0.010, 0.085), (0.082, 0.080, 0.105)), 0.05)                  # gli zigomi
    # le basette: due giri di ciocche che si aprono dalle guance, indietro e in basso
    for j, (raggio, z0, z1, giri) in enumerate(((0.300, -0.010, -0.105, (26, 9, -8, -25, -41, -56, -71)), (0.262, 0.055, -0.020, (17, 0, -17, -33, -49, -64, -79)))):
        for i, a in enumerate(giri):
            r = np.radians(a); f = V(np.cos(r), np.sin(r), 0); lungo = raggio * (1.0 + 0.07 * np.sin(i * 2.4 + j * 1.9))
            radice = V(0.040, -0.010, z0) + f * 0.105; punta = V(0.026, -0.030, z1) + f * lungo
            mezzo = (radice + punta) / 2 + V(0, 0.006, 0.026)
            t.piu(catena(q, [radice, mezzo, punta], [0.050, 0.041, 0.012], 0.010), 0.030 if j else 0.034)
    # il muso: canna larga, naso, i due cuscini dei baffi
    t.piu(scatola(w, (0, 0.020, 0.190), (0.092, 0.075, 0.105), 0.055), 0.045)
    t.piu(catena(w, [(0, 0.158, 0.150), (0, 0.115, 0.245), (0, 0.078, 0.315)], [0.064, 0.055, 0.044], 0.012), 0.03)
    t.piu(ellissoide(q, (0.054, 0.004, 0.292), (0.064, 0.050, 0.056)), 0.018)
    for i in range(3):                                                                            # le pieghe del ringhio, ai lati della canna
        t.meno(capsula(q, V(0.040, 0.128 - 0.026 * i, 0.232 + 0.026 * i), V(0.080, 0.112 - 0.024 * i, 0.205 + 0.024 * i), 0.0075, 0.004), 0.008)
    t.piu(ellissoide(w, (0, 0.066, 0.350), (0.050, 0.031, 0.026)), 0.006, 1.0)                 # il tartufo, scuro
    t.meno(ellissoide(q, (0.024, 0.060, 0.374), (0.012, 0.009, 0.013)), 0.004, 1.0)
    t.meno(capsula(w, V(0, 0.045, 0.374), V(0, -0.030, 0.352), 0.0055, 0.0055), 0.005, 1.0)
    # la bocca spalancata: mandibola, gola scura, lingua, zanne
    t.piu(ellissoide(w, (0, -0.215, 0.150), (0.092, 0.050, 0.140), giro(0, 24)), 0.035)
    t.piu(ellissoide(w, (0, -0.268, 0.226), (0.052, 0.045, 0.045)), 0.025)
    t.meno(ellissoide(w, (0, -0.112, 0.235), (0.080, 0.078, 0.150), giro(0, 13)), 0.010, 1.0)
    t.piu(catena(w, [(0, -0.176, 0.110), (0, -0.172, 0.205), (0, -0.196, 0.292)], [0.040, 0.036, 0.026], 0.01, (1, 1.9, 1)), 0.006)
    t.meno(capsula(w, V(0, -0.150, 0.14), V(0, -0.176, 0.300), 0.006, 0.004), 0.006)
    for (dx, yy, zz, l, sg, r) in ((0.058, -0.030, 0.312, 0.098, -1, 0.0185), (0.031, -0.036, 0.334, 0.034, -1, 0.0110), (0.011, -0.036, 0.340, 0.030, -1, 0.0100),
                                   (0.053, -0.205, 0.262, 0.080, 1, 0.0165), (0.028, -0.216, 0.285, 0.028, 1, 0.0100), (0.010, -0.216, 0.291, 0.025, 1, 0.0095)):
        t.piu(capsula(q, V(dx, yy, zz), V(dx * 1.02, yy + sg * l, zz + 0.010 * sg), r, 0.003), 0.003)
    # gli occhi sotto l'arcata, stretti; gli orecchi tondi
    t.meno(ellissoide(q, (0.098, 0.112, 0.196), (0.046, 0.025, 0.036), giro(2, 14)), 0.010, 1.0)
    t.piu(catena(q, [(0.036, 0.128, 0.226), (0.092, 0.156, 0.206), (0.156, 0.140, 0.130)], [0.022, 0.026, 0.012], 0.006), 0.014)
    t.piu(catena(q, [(0.052, 0.086, 0.232), (0.100, 0.082, 0.206), (0.140, 0.098, 0.160)], [0.010, 0.013, 0.007], 0.004), 0.010)
    t.piu(ellissoide(q, (0.152, 0.206, -0.055), (0.062, 0.068, 0.036), giro(2, -20)), 0.026)
    t.meno(ellissoide(q, (0.154, 0.210, -0.016), (0.038, 0.044, 0.030), giro(2, -20)), 0.012)
    d = q - V(0, 0.02, 0); d = d / np.maximum(np.linalg.norm(d, axis=1), 1e-6)[:, None]
    segno = _pennellate(d, (
        ([(0, 0.262, 0.030), (0, 0.215, 0.140)], 0.050, 0.030),                              # sulla fronte: un'asta e tre arcate
        ([(0, 0.258, 0.060), (0.070, 0.250, 0.030), (0.120, 0.205, -0.030)], 0.075, 0.030),
        ([(0, 0.220, 0.130), (0.060, 0.218, 0.105), (0.115, 0.190, 0.050)], 0.070, 0.030),
        ([(0.018, 0.165, 0.185), (0.060, 0.182, 0.160), (0.110, 0.172, 0.110)], 0.045, 0.030),
        ([(0.150, 0.110, 0.150), (0.200, 0.115, 0.070), (0.215, 0.100, -0.010)], 0.085, 0.040),  # dall'occhio all'orecchio
        ([(0.150, 0.055, 0.155), (0.205, 0.040, 0.085), (0.250, 0.010, 0.010)], 0.080, 0.045),
        ([(0.145, 0.000, 0.150), (0.200, -0.045, 0.085), (0.240, -0.100, 0.020)], 0.080, 0.045),
        ([(0.125, -0.055, 0.130), (0.160, -0.120, 0.080), (0.180, -0.190, 0.030)], 0.075, 0.045),
        ([(0.040, 0.028, 0.340), (0.082, 0.024, 0.312), (0.106, 0.016, 0.270)], 0.016, 0.014),   # le file dei baffi
        ([(0.036, 0.006, 0.342), (0.080, 0.002, 0.314), (0.106, -0.006, 0.272)], 0.016, 0.014)))
    segno = segno * (np.linalg.norm(w, axis=1) > 0.12) * (wz > -0.13)
    t.d = t.d + 0.007 * segno; t.m = np.maximum(t.m, segno)
    return t


def _tigre(p):
    """Il corpo che scende: scapole alte, petto largo, coda a frusta; strisce incise che si assottigliano verso il ventre."""
    x, y, z = p.T
    dorso, rd = _curva_fitta([(0.02, 2.22, -0.76), (0.10, 2.19, -0.36), (0.10, 1.98, 0.04), (0.02, 1.92, 0.34)], [0.260, 0.265, 0.270, 0.300], 5)
    coda, rk = _curva_fitta([(0.0, 2.36, -0.92), (-0.12, 2.72, -1.06), (-0.34, 3.04, -0.86), (-0.42, 3.32, -0.58), (-0.22, 3.50, -0.44)], [0.090, 0.082, 0.077, 0.072, 0.040], 6)
    c = Pezzi()
    c.piu(catena(p, dorso, rd, 0.05))
    c.piu(ellissoide(p, (0.02, 1.78, 0.40), (0.31, 0.38, 0.28)), 0.08)                          # il petto
    for lato in (-1, 1):
        c.piu(ellissoide(p, (0.04 + lato * 0.19, 2.08, -0.72), (0.190, 0.340, 0.300)), 0.06)     # le cosce
        c.piu(ellissoide(p, (0.03 + lato * 0.225, 1.93, 0.28), (0.155, 0.300, 0.225)), 0.05)     # le spalle
        c.piu(ellissoide(p, (0.04 + lato * 0.130, 2.215, 0.10), (0.075, 0.100, 0.150)), 0.05)    # le scapole, che nella discesa sporgono
    zampe = (((0.23, 1.98, -0.62), (0.28, 1.86, -0.34), (0.28, 1.77, -0.52), (0.28, 1.72, -0.34)),
             ((-0.17, 1.98, -0.68), (-0.24, 1.88, -0.44), (-0.24, 1.80, -0.64), (-0.24, 1.76, -0.50)),
             ((0.25, 1.78, 0.32), (0.29, 1.46, 0.45), (0.28, 1.17, 0.62), (0.28, 1.00, 0.76)),
             ((-0.19, 1.78, 0.36), (-0.27, 1.42, 0.59), (-0.28, 1.03, 0.78), (-0.29, 0.86, 0.94)))
    for i, z_ in enumerate(zampe):
        c.piu(catena(p, z_, [0.172, 0.135, 0.108, 0.100], 0.03), 0.05)
        fx, fy, fz = z_[-1]
        c.piu(ellissoide(p, (fx, fy - 0.010, fz + 0.055), (0.134, 0.090, 0.165)), 0.03)
        for j in range(4):
            bx = fx - 0.093 + 0.062 * j; avanti = fz + 0.200 - 0.014 * abs(j - 1.5)
            c.piu(ellissoide(p, (bx, fy - 0.040, avanti), (0.038, 0.052, 0.072)), 0.008)
            c.piu(capsula(p, V(bx, fy - 0.045, avanti + 0.046), V(bx, fy - 0.098, avanti + 0.092), 0.016, 0.004), 0.005)
    c.piu(catena(p, coda, rk, 0.02), 0.05)
    c.piu(capsula(p, V(0.02, 1.95, 0.34), V(-0.02, 2.06, 0.66), 0.290, 0.245), 0.08)
    # le strisce: larghe sulla schiena, a punta verso il ventre; ad anelli rotti sulle zampe; ad anelli sulla coda
    n = rumore(p, 3.0, 111) - 0.5
    lungo = z - 0.35 * (y - 1.9)
    onda = np.sin(lungo * 21 + 4.6 * n + 1.9 * np.abs(x - 0.05)) + 0.34 * np.sin(lungo * 47 + 7.0 * (rumore(p, 2.1, 117) - 0.5) + 0.9)
    fianco = np.clip((y - 1.52) / 0.75, 0, 1)
    riga = liscio(0.0, 0.22, onda - (1.16 - 0.80 * fianco) - 0.75 * liscio(0.62, 0.85, rumore(p, 4.4, 119))) * (y > 1.50)
    fuori = np.where(x > 0.0, x - 0.27, -0.27 - x)                                                 # > 0 sul lato esterno della zampa
    basso = liscio(1.80, 1.60, y) * liscio(-0.07, 0.03, fuori - 0.10 * (z < 0.2)) * (y > 0.98)
    anelli = liscio(0.0, 0.16, np.sin(y * 34 + 4.0 * n - 2.2 * np.clip(fuori, -0.1, 0.2) * 10) - 0.42) * basso
    _, lunga, _ = tubo(p, coda, rk)
    in_coda = np.maximum(liscio(0.0, 0.2, np.sin(lunga * 29) - 0.28), liscio(1.50, 1.56, lunga)) * (y > 2.62) * (z < -0.3)
    solco = np.clip(riga + anelli + in_coda, 0, 1) * (np.linalg.norm(p - TIGRE_TESTA, axis=1) > 0.33)
    c.d = c.d + 0.012 * solco; c.m = np.maximum(c.m, solco)
    return c


TIGRE_TESTA, TIGRE_GIRA, TIGRE_GRANDE = V(-0.05, 2.14, 0.84), giro(1, 10) @ giro(0, -9), 1.24


def senza(forma, centro, r):
    """La forma senza i triangoli che stanno tutti dentro un cubo: lì c'è già quella scolpita più fitta."""
    p, n, c, f = forma
    dentro = (np.abs(p - centro).max(1) < r)[f].all(1); f = f[~dentro]
    p = p - n * (0.004 * (np.abs(p - centro).max(1) < r + 0.05))[:, None]                        # dove si sovrappongono vince quella fitta
    usati = np.unique(f); nuovo = -np.ones(len(p), np.int64); nuovo[usati] = np.arange(len(usati))
    return p[usati], n[usati], c[usati], nuovo[f]


def insieme(*forme):
    """Più superfici in una sola statua."""
    quanti = np.cumsum([0] + [len(f[0]) for f in forme])
    return tuple(np.concatenate([f[i] for f in forme]) for i in range(3)) + (np.concatenate([f[3] + q for f, q in zip(forme, quanti)]),)


def tigre():
    """La tigre che scende dal monte: una rupe a balzi, le zampe davanti già sul gradino basso, la testa che ruggisce. y = 0 sul basamento.
    La testa è scolpita al doppio della finezza del corpo: è lì che si guarda."""
    def rupe(p):
        s = Pezzi()
        def masso(c, m, g, sm):
            w = (p - V(*c)) @ giro(1, g)
            d = scatola(w, (0, 0, 0), m, 0.05); caso = np.random.default_rng(sm)
            for _ in range(13):                                                                    # tredici tagli a caso: la pietra si apre in facce piane
                v = caso.normal(size=3) * V(1.0, 0.75, 1.0); v /= np.linalg.norm(v)
                d = -fondi(-d, -(w @ v - (np.abs(v) @ V(*m)) * caso.uniform(0.66, 0.90)), 0.016)
            return d - 0.045 * (rumore(p, 4.2, sm) - 0.5) - 0.030 * (rumore(p, 11.0, sm + 1) - 0.5)
        s.piu(masso((0.0, 0.32, 0.10), (1.12, 0.52, 1.12), 12, 101), 0.0, 2.0)
        s.piu(masso((0.05, 0.92, -0.36), (0.84, 0.56, 0.72), -14, 103), 0.05, 2.0)
        s.piu(masso((-0.02, 1.36, -0.64), (0.60, 0.44, 0.46), 24, 105), 0.05, 2.0)
        s.piu(masso((0.62, 0.62, 0.46), (0.28, 0.42, 0.30), 35, 107), 0.05, 2.0)
        s.piu(masso((-0.62, 0.78, 0.10), (0.24, 0.52, 0.26), -20, 109), 0.05, 2.0)
        s.d = -fondi(-s.d, -(np.hypot(p[:, 0], p[:, 2]) - 1.20 - 0.12 * (rumore(p, 2.6, 115) - 0.5)), 0.03)       # non sporge dal basamento
        s.d = consuma(s.d, p, 0.006, 3.0, 113, 0.0)
        return s.fine()
    def bestia(p):
        c = _tigre(p)
        vicini = np.linalg.norm(p - TIGRE_TESTA, axis=1) < 0.75
        if vicini.any():
            t = _tigre_testa((p[vicini] - TIGRE_TESTA) @ TIGRE_GIRA / TIGRE_GRANDE)
            d = t.d * TIGRE_GRANDE
            c.m[vicini] = np.where(d < c.d[vicini], t.m, c.m[vicini]); c.d[vicini] = fondi(c.d[vicini], d, 0.04)
        c.d = consuma(c.d, p, 0.003, 3.0, 113, 0.0)
        return c.fine()
    r = 0.50
    testa = scolpisci(bestia, TIGRE_TESTA - r, TIGRE_TESTA + r, 0.0150)
    corpo = scolpisci(bestia, (-0.62, 0.66, -1.24), (0.62, 3.62, 1.42), 0.0270)
    return insieme(testa, senza(corpo, TIGRE_TESTA, r - 0.035), scolpisci(rupe, (-1.50, -0.36, -1.50), (1.50, 2.05, 1.55), 0.040))


FORME = {"re_corpo": re_corpo, "re_moncone": re_moncone, "re_busto": re_busto, "re_testa": re_testa, "re_testa_rotta": re_testa_rotta, "re_spada": re_spada,
        "dolente": dolente, "dolente_rotta": dolente_rotta, "dolente_testa": dolente_testa,
        "leone_sfera": lambda: _fai_leone("sfera", 51), "leone_cucciolo": lambda: _fai_leone("cucciolo", 52),
        "giurato": giurato, "giurato_elmo": giurato_elmo, "giurato_spada": giurato_spada, "mano": mano, "guerriero": guerriero, "guardiano": guardiano,
        "fonte_drago": fonte_drago, "braciere_fenice": braciere_fenice, "tigre": tigre}


# ------------------------------------------------------------------ anteprima e file
def foto(dove, nome, forma, lato=560, viste=((25, 8), (-60, 12), (180, 10)), pietra=(150, 146, 156)):
    """Viste ombreggiate di pietra, per giudicare la forma senza accendere il gioco (yaw 0 = di faccia)."""
    from PIL import Image
    p, n, c, f = forma[:4]
    tela = []
    centro = (p.min(0) + p.max(0)) / 2; scala = lato * 0.95 / max(np.linalg.norm((p.max(0) - p.min(0))[[0, 2]]), (p.max(0) - p.min(0))[1])
    for yaw, su in viste:
        a, b = np.radians(yaw), np.radians(su)
        guarda = -V(np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)); alto = V(0, 1, 0)
        ds = np.cross(guarda, alto); ds /= np.linalg.norm(ds); up = np.cross(ds, guarda)
        q = p - centro
        x = q @ ds * scala + lato / 2; y = lato / 2 - q @ up * scala; z = q @ guarda
        L = up * 0.75 - guarda * 0.45 - ds * 0.55; L /= np.linalg.norm(L)
        tono = (0.22 + 0.85 * np.clip(n @ L, 0, 1) + 0.12 * np.clip(-(n @ L), 0, 1)) * (0.25 + 0.75 * c[:, 0] ** 1.3) * (1 + 0.35 * c[:, 2])
        base = np.array(pietra) * c[:, 1:2] + np.array((235, 190, 90)) * (1 - c[:, 1:2])
        rgb = base * tono[:, None]
        prof = np.full(lato * lato, 1e9); im = np.zeros((lato * lato, 3)) + 26
        t = f; xx, yy = x[t], y[t]
        det = (yy[:, 1] - yy[:, 2]) * (xx[:, 0] - xx[:, 2]) + (xx[:, 2] - xx[:, 1]) * (yy[:, 0] - yy[:, 2])
        davanti = np.abs(det) > 1e-9
        t, xx, yy, det = t[davanti], xx[davanti], yy[davanti], det[davanti]
        x0 = np.floor(xx.min(1)).astype(int); y0 = np.floor(yy.min(1)).astype(int)
        w = int((np.ceil(xx.max(1)) - x0).max()) + 1; h = int((np.ceil(yy.max(1)) - y0).max()) + 1
        for j in range(h):
            for i in range(w):
                gx, gy = x0 + i, y0 + j
                u = ((yy[:, 1] - yy[:, 2]) * (gx - xx[:, 2]) + (xx[:, 2] - xx[:, 1]) * (gy - yy[:, 2])) / det
                v = ((yy[:, 2] - yy[:, 0]) * (gx - xx[:, 2]) + (xx[:, 0] - xx[:, 2]) * (gy - yy[:, 2])) / det
                k = 1 - u - v
                ok = (u >= -1e-3) & (v >= -1e-3) & (k >= -1e-3) & (gx >= 0) & (gx < lato) & (gy >= 0) & (gy < lato)
                if not ok.any():
                    continue
                o = np.where(ok)[0]; idx = gy[o] * lato + gx[o]
                zz = u[o] * z[t[o, 0]] + v[o] * z[t[o, 1]] + k[o] * z[t[o, 2]]
                ordine = np.argsort(-zz); o, idx, zz = o[ordine], idx[ordine], zz[ordine]      # il più vicino scrive per ultimo
                meglio = zz < prof[idx]
                o, idx, zz = o[meglio], idx[meglio], zz[meglio]
                prof[idx] = zz
                im[idx] = u[o, None] * rgb[t[o, 0]] + v[o, None] * rgb[t[o, 1]] + k[o, None] * rgb[t[o, 2]]
        tela.append(np.clip(im, 0, 255).astype(np.uint8).reshape(lato, lato, 3))
    os.makedirs(dove, exist_ok=True)
    Image.fromarray(np.concatenate(tela, 1)).save(os.path.join(dove, nome + ".png"))


def leggi_glb(dove):
    """Le statue già scritte (stesso formato di `scrivi_glb`), per rifarne solo qualcuna."""
    with open(dove, "rb") as fh:
        dati = fh.read()
    lj = struct.unpack("<I", dati[12:16])[0]; g = json.loads(dati[20:20 + lj]); buf = dati[28 + lj:]
    def prendi(i):
        a = g["accessors"][i]; o = g["bufferViews"][a["bufferView"]]["byteOffset"]
        tipo, n = {5126: "<f4", 5121: np.uint8, 5123: "<u2"}[a["componentType"]], {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(buf, tipo, a["count"] * n, o).reshape(-1, n)
    fatte = {}
    for m in g["meshes"]:
        q = m["primitives"][0]; at = q["attributes"]
        fatte[m["name"]] = (prendi(at["POSITION"]).astype(float), prendi(at["NORMAL"]).astype(float), prendi(at["COLOR_0"]) / 255.0, prendi(q["indices"]).reshape(-1, 3).astype(np.int64))
    return fatte


def _una(chi):
    nome, dove = chi
    forma = FORME[nome]()
    print("%-16s %6d vertici %6d triangoli" % (nome, len(forma[0]), len(forma[3])), flush=True)
    if dove:
        foto(dove, nome, forma)
    return forma


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--uscita", default=USCITA)
    a.add_argument("--insieme", type=int, default=2, help="quante statue per volta")
    a.add_argument("--dentro", action="store_true", help="con --solo: rifà quelle dette dentro il file che c'è già")
    o = a.parse_args()
    nomi = [x for x in o.solo.split(",") if x] or list(FORME)
    lente = ["fonte_drago", "braciere_fenice", "tigre"]                                  # le più lunghe per prime
    ordine = sorted(nomi, key=lambda n: lente.index(n) if n in lente else 9)
    with multiprocessing.Pool(max(1, o.insieme)) as squadra:
        uscite = dict(zip(ordine, squadra.map(_una, [(n, o.foto) for n in ordine], chunksize=1)))
    fatte = {n: uscite[n] for n in nomi}
    if o.solo and o.dentro:
        vecchie = leggi_glb(o.uscita); vecchie.update(fatte)
        fatte = {n: vecchie[n] for n in FORME if n in vecchie}
    if o.dentro or not o.solo:
        scrivi_glb(o.uscita, fatte)
        print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB")


if __name__ == "__main__":
    main()
