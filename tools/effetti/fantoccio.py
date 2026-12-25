#!/usr/bin/env python3
"""Il fantoccio d'addestramento, scolpito: godot/modelli/fantoccio.glb. Lo hanno fatto le reclute, ed è la caricatura del Generale Senza Volto: lui le facce le ruba, e loro gliene dipingono una nuova
ogni volta che la pioggia lava la vecchia (la ciotola dell'inchiostro è lì ai piedi). In testa una pentola, sul petto una mezza corazza a cui mancano le piastre, uno scudo e una spada di legno legati alle
braccia di paglia, le frecce di chi ha mirato male.

    python3 tools/effetti/fantoccio.py [--solo fantoccio_testa --foto CARTELLA --viste=0:6,40:10 --dist 2.4]

Tre pezzi che si muovono uno sull'altro (godot/script/fantoccio.gd): il piede, il corpo (gira attorno alla legatura di corda, a SNODO metri da terra) e la testa (attorno al collo). Attrezzi e materie sono
quelli di borgo.py; metri veri, y in alto, davanti verso +z.
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (ARGILLA, FERRO, LACCA, ORO, PAGLIA, PIETRA, STOFFA, TAVOLA, Mucchio, Pezzo, al_vento, asse, corda, penna, pietra, principale, scolpito, telo, tornito, tronco, unisci, verso)  # noqa: E402
from scolpisci import V, fondi  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "../../godot/modelli/fantoccio.glb")
DATI = os.path.join(QUI, "../../godot/dati/fantoccio.json")
SNODO, COLLO = 0.60, 1.60                               # dove si piega il palo, dove si attacca la testa
LARGO = V(1.12, 0, 0.84)                                # il busto è un fascio schiacciato davanti e dietro


def fili(centro, dir_, quanti, lungo, apre, seme, largo=0.012, raggio=(0.0, 0.0, 0.0), cade=0.35, a=0.0):
    """Un ciuffo di paglia che spunta: ogni filo è una striscia in due tratti che si piega verso terra, con le due facce. `raggio`: su che ellissoide nascono."""
    rng = np.random.default_rng(seme + 7100); es = []
    for _ in range(max(3, quanti // 3) if borgo.leggera() else quanti):
        d = V(*dir_) + apre * rng.normal(0, 1, 3); d /= np.linalg.norm(d); l = lungo * rng.uniform(0.55, 1.0); b = V(*centro) + V(*raggio) * rng.uniform(-1, 1, 3); w = np.cross(d, rng.normal(0, 1, 3)); w *= largo * rng.uniform(0.6, 1.1) / 2 / max(np.linalg.norm(w), 1e-6)
        g = d + V(0, -cade * rng.uniform(0.4, 1.6), 0); g /= np.linalg.norm(g); c1 = b + d * l * 0.5; c2 = c1 + g * l * 0.5; P = np.array([b - w, b + w, c1 - w * 0.9, c1 + w * 0.9, c2]); f = np.array([(0, 1, 3), (0, 3, 2), (2, 3, 4)])
        uv = np.array([(0, 0), (largo, 0), (0, l / 2), (largo, l / 2), (largo / 2, l)]) + rng.random() * 3; s = rng.random(); t = np.clip(a + rng.uniform(0, 0.55), 0, 1)
        es += [Pezzo(P, f, uv, m=PAGLIA, a=t, k=np.array([0.45, 0.45, 0.8, 0.8, 1.0]), s=s, g=1), Pezzo(P, f[:, ::-1], uv, m=PAGLIA, a=t, k=np.array([0.40, 0.40, 0.7, 0.7, 0.9]), s=s, g=2)]
    return unisci(es)


def anello(c, r, spesso, seme, giri=2, asse_="y", schiaccia=(1.0, 1.0), m=PAGLIA, a=0.75):
    """Una legatura: qualche giro di corda attorno a un fascio."""
    es = []
    for k in range(giri):
        t = np.linspace(0, 2 * np.pi, 19); u, v = np.sin(t) * r * schiaccia[0], np.cos(t) * r * schiaccia[1]; h = (k - (giri - 1) / 2) * spesso * 1.9 + 0.006 * np.sin(t * 2 + k)
        P = np.stack([u, h, v], 1) if asse_ == "y" else np.stack([h, u, v], 1); es.append(corda(P + V(*c), spesso, seme + k, 6, 0.10, m, a))
    return unisci(es)


def _righe(quante, forte):
    """L'onda dei gambi in un fascio di paglia: solchi per il lungo, mai pari."""
    return lambda g, y: forte * (np.sin(g * quante + 2.1 * np.sin(g * 3) + y * 2.0) + 0.6 * np.sin(g * (quante * 0.57) + 1.3))


# ------------------------------------------------------------------ il piede
def piede():
    M = Mucchio()
    M += [asse((0.60, 0.050, 0.065), 11, 0.014, 0.006, TAVOLA, 0.75).posa((0, 0.050, 0), (0, 14, 0)), asse((0.60, 0.046, 0.062), 12, 0.014, 0.006, TAVOLA, 0.62).posa((0, 0.085, 0), (0, 101, 0))]
    M += tronco([(0, -0.15, 0), (0.004, 0.30, 0), (0.0, SNODO + 0.10, 0)], [0.066, 0.060, 0.055], 13, 10, 0.16, 0.10, ("niente", "taglio"), 0.0)
    for k, g in enumerate((14, 101, 194, 281)):                                                                                                  # i quattro puntoni
        q = V(np.cos(np.radians(g)), 0, -np.sin(np.radians(g))); M += tronco([q * 0.40 + V(0, 0.09, 0), q * 0.21 + V(0, 0.27, 0), q * 0.045 + V(0, 0.455, 0)], [0.034, 0.031, 0.028], 20 + k, 7, 0.16, 0.10, ("niente", "niente"), 0.0)
    M += [anello((0, 0.455, 0), 0.082, 0.011, 31, 3), anello((0, SNODO, 0), 0.070, 0.013, 41, 5, a=0.6)]                                          # la legatura che fa da molla
    rng = np.random.default_rng(5)
    for k, (g, d) in enumerate(((14, 0.50), (101, 0.47), (194, 0.52), (281, 0.49))):                                                              # i sassi che lo tengono giù
        q = V(np.cos(np.radians(g)), 0, -np.sin(np.radians(g))) * d; t = np.sort(rng.uniform(0, 2 * np.pi, 9) * 0.35 + np.linspace(0, 2 * np.pi, 10)[:-1]); r = rng.uniform(0.105, 0.150) * rng.uniform(0.85, 1.12, 9)
        M += pietra(np.stack([np.cos(t) * r * 1.15, np.sin(t) * r], 1), rng.uniform(0.09, 0.13), 0.035, 50 + k, PIETRA, rng.uniform(0.1, 0.6), 0.02, 0.0).posa(q + V(0, 0.095 if k % 2 == 0 else 0.125, 0), (rng.uniform(-6, 6), rng.uniform(0, 360), rng.uniform(-6, 6)))
    # sotto ci è caduta tanta di quella paglia
    for k in range(26 if borgo.leggera() else 64):
        t, d = rng.uniform(0, 2 * np.pi), 0.22 + 0.62 * rng.random() ** 0.7; M += fili((np.cos(t) * d, 0.012 + 0.012 * rng.random(), np.sin(t) * d), (np.cos(t * 3 + k), 0.03, np.sin(t * 3 + k)), 1, 0.24, 0.04, 100 + k, 0.013, cade=0.02)
    # la ciotola dell'inchiostro col pennello, e una spada di legno che non ce l'ha fatta
    c = V(0.31, 0.0, 0.47); M += [tornito([(0.050, 0.0), (0.075, 0.012), (0.098, 0.055), (0.100, 0.070), (0.090, 0.070), (0.074, 0.040), (0.0, 0.036)], 14, 61, ARGILLA, 0.75, 0.03).posa(c), tornito([(0.080, 0.0), (0.0, 0.002)], 12, 62, STOFFA, 1.0, 0.0).posa(c + V(0, 0.050, 0))]
    M += [tronco([c + V(-0.03, 0.045, 0.0), c + V(0.09, 0.105, -0.03), c + V(0.20, 0.158, -0.055)], [0.008, 0.010, 0.007], 63, 6, 0.07, 0.0, ("niente", "taglio")), tornito([(0.0, 0.0), (0.012, 0.02), (0.014, 0.045), (0.008, 0.060)], 7, 64, STOFFA, 1.0, 0.0).posa(c + V(-0.055, 0.035, 0.006), (0, -14, -64))]
    M += [asse((0.030, 0.165, 0.011), 65, 0.006, 0.003, TAVOLA, 0.15, rotta=1).posa((-0.40, 0.245, 0.42), (-13, 20, 17)), asse((0.075, 0.014, 0.016), 66, 0.005, 0.002, TAVOLA, 0.45).posa((-0.366, 0.105, 0.445), (-13, 20, 17)), asse((0.030, 0.075, 0.010), 67, 0.006, 0.002, TAVOLA, 0.20, rotta=-1).posa((-0.60, 0.014, 0.30), (84, 60, 0))]
    M += pietra([(0.13, 0.02), (0.05, 0.12), (-0.09, 0.09), (-0.12, -0.04), (-0.02, -0.12), (0.09, -0.08)], 0.05, 0.02, 68, PIETRA, 0.3).posa((-0.37, 0, 0.45))
    return M.finisci(0.03, parla="piede", lungo=3.0)


# ------------------------------------------------------------------ il corpo
BUSTO = [(0.06, 0.845), (0.200, 0.850), (0.240, 0.90), (0.232, 0.98), (0.192, 1.075), (0.222, 1.17), (0.262, 1.30), (0.268, 1.40), (0.236, 1.49), (0.150, 1.555), (0.062, 1.585)]


def _sul_petto(g, y, fuori=0.0):
    """Il posto e la direzione in fuori sul busto: `g` gradi dal davanti, `y` altezza."""
    r = np.interp(y, [q[1] for q in BUSTO], [q[0] for q in BUSTO]); g = np.radians(g); n = V(np.sin(g) / LARGO[0], 0, np.cos(g) / LARGO[2]); n /= np.linalg.norm(n); return V(np.sin(g) * r * LARGO[0], y, np.cos(g) * r * LARGO[2]) + n * fuori, n


def freccia(seme, lunga=0.52):
    """Quel che sporge di una freccia piantata: l'asta va da z = 0 in fuori, con tre penne in fondo."""
    es = [tronco([(0, 0, -0.05), (0, 0.004, lunga * 0.5), (0, 0, lunga)], [0.0075, 0.007, 0.007], seme, 5, 0.3, 0.0, ("niente", "taglio"))]
    for k in range(3):
        p = penna(0.125, 0.052, seme + k, 5, 0.003, 0.05, 0.4, 0.7, (0, 1), 0.18, 0.003, 0, STOFFA, (0.5, 0.5) if k else (0.0, 0.0), 0, 0, True, 1); p.uv[:, 1] += 3; g = 2 * np.pi * k / 3
        es.append(p.posa((np.sin(g) * 0.022, np.cos(g) * 0.022, lunga - 0.145), (0, 0, 0)).posa((0, 0, 0), (0, 0, 0)) if k == 0 else p.posa((0, 0.022, 0)).posa((0, 0, lunga - 0.145), (0, 0, 120 * k)))
    return unisci(es)


def manica(lato, seme):
    """Il braccio: un fascio di paglia infilato sulla traversa, legato al polso, che finisce a scopa."""
    f = tornito([(0.045, 0.0), (0.112, 0.03), (0.128, 0.13), (0.112, 0.25), (0.080, 0.335), (0.108, 0.41), (0.128, 0.495), (0.05, 0.500)], 22, seme, PAGLIA, [0.55, 0.35, 0.15, 0.25, 0.75, 0.25, 0.1, 0.6], 0.04, onda=_righe(23, 0.0045)).posa((lato * 0.19, 1.445, 0.0), (0, 0, -lato * 88))
    return unisci([f, anello((lato * 0.525, 1.458, 0), 0.085, 0.010, seme + 5, 3, "x"), fili((lato * 0.66, 1.463, 0), (lato, -0.12, 0), 44, 0.23, 0.26, seme + 9, 0.012, (0.02, 0.085, 0.085), 0.45), fili((lato * 0.23, 1.45, 0), (-lato * 0.6, 0.5, 0.2), 12, 0.14, 0.5, seme + 10, 0.011, (0.02, 0.09, 0.09))])


def corpo():
    M = Mucchio()
    M += tronco([(0, SNODO, 0), (0, 1.1, 0), (0, COLLO + 0.16, 0)], [0.050, 0.046, 0.034], 70, 9, 0.3, 0.08, ("niente", "punta"))
    M += tornito(BUSTO, 30, 71, PAGLIA, [0.9, 0.5, 0.2, 0.25, 0.8, 0.3, 0.1, 0.1, 0.2, 0.45, 0.7], 0.025, onda=_righe(31, 0.0050), schiaccia=(LARGO[0], LARGO[2]))
    M += tornito([(0.290, 0.62), (0.300, 0.64), (0.262, 0.77), (0.225, 0.88), (0.190, 0.96)], 26, 72, PAGLIA, [0.9, 0.35, 0.2, 0.3, 0.6], 0.04, onda=_righe(29, 0.009), schiaccia=(1.10, 0.92))                                                      # il gonnellino
    rng = np.random.default_rng(73)
    for k in range(22 if borgo.leggera() else 60):
        g = 2 * np.pi * k / 60 * (60 / 22 if borgo.leggera() else 1) + rng.uniform(-0.05, 0.05); M += fili((np.sin(g) * 0.300, 0.70 + rng.uniform(-0.03, 0.05), np.cos(g) * 0.255), (np.sin(g) * 0.42, -1.0, np.cos(g) * 0.42), 2, 0.20, 0.12, 200 + k, 0.016, cade=0.1)
    M.conta("paglia")
    M += [tronco([(-0.90, 1.468, 0.0), (0.0, 1.440, -0.015), (0.90, 1.486, 0.0)], [0.031, 0.040, 0.031], 74, 8, 0.3, 0.12, ("taglio", "taglio")), manica(-1, 300), manica(1, 320)]; M.conta("braccia")
    # la mezza corazza: quattro file di piastre laccate, legate a corda. Qualcuna non c'è più, una pende da un filo
    manca = {(0, 6), (2, 0), (3, 1), (3, 5), (3, 6), (2, 6)}
    for r in range(4):
        y = 1.425 - 0.088 * r
        for i in range(7):
            if (r, i) in manca:
                continue
            g = -60 + 20 * i + (10 if r % 2 else 0) - 5; p, n = _sul_petto(g, y, 0.020 + 0.004 * (i % 2)); storta = (r, i) == (1, 5)
            M += asse((0.043, 0.053, 0.0065), 80 + r * 9 + i, 0.006, 0.002, LACCA, 0.10 + 0.5 * rng.random()).posa((0, 0, 0), (-7, 0, 32 if storta else rng.uniform(-2.5, 2.5))).posa(p + V(0.012, -0.045, 0.01) * storta, verso(n))
            M += tornito([(0.0085, 0.0), (0.0075, 0.005), (0.0, 0.007)], 6, 90 + i, ORO, 0.5, 0.0).posa(p + n * 0.007 + V(0, 0.036, 0), verso(n) @ np.array([[1, 0, 0], [0, 0, 1], [0, -1, 0]]).T)
        if r < 3:
            M += corda([_sul_petto(g, y - 0.044, 0.026)[0] for g in range(-68, 69, 17)], 0.006, 120 + r, 5, 0.09, STOFFA, 0.0)
    M += [corda([_sul_petto(g, 1.484, 0.012)[0] for g in range(-66, 67, 12)], 0.013, 125, 7, 0.06, ORO, 0.55)]
    for l in (-1, 1):                                                                                                                             # le bretelle, che passano sopra le spalle
        M += corda([_sul_petto(l * 48, 1.48, 0.014)[0], (l * 0.155, 1.556, 0.085), (l * 0.140, 1.572, 0.0), (l * 0.150, 1.545, -0.10), _sul_petto(180 - l * 40, 1.42, 0.010)[0], _sul_petto(180 - l * 28, 1.20, 0.010)[0]], 0.011, 127 + l, 6, 0.07, STOFFA, 1.0)
    M.conta("corazza")
    # la fascia rossa, col nodo e i due capi al vento
    M += [tornito([(0.196, 1.040), (0.212, 1.050), (0.214, 1.080), (0.211, 1.108), (0.196, 1.116)], 26, 130, STOFFA, 0.0, 0.02, onda=lambda g, y: 0.004 * np.sin(g * 5 + y * 90), schiaccia=(LARGO[0], LARGO[2])), tornito([(0.0, -0.034), (0.030, -0.022), (0.038, 0.0), (0.028, 0.026), (0.0, 0.034)], 9, 131, STOFFA, 0.0, 0.08).posa(_sul_petto(38, 1.075, 0.034)[0], (18, 38, 24))]
    for k, (l, g) in enumerate(((0.40, -12), (0.31, 10))):
        t = np.linspace(0, 1, 7)[:, None]; u = np.linspace(-0.5, 0.5, 4)[None]; o = _sul_petto(38, 1.062, 0.040)[0]; w = 0.052 * (0.55 + 0.6 * t); X = u * w + np.radians(g) * t * l * 0.5; Y = -t * l + 0.02 * np.abs(u) * t; Z = 0.020 * np.sin(t * 5 + u * 4 + k) + 0.03 * t
        M += al_vento(telo(np.stack([X, np.broadcast_to(Y, X.shape), np.broadcast_to(Z, X.shape)], -1), 132 + k, 0.004, STOFFA, 0.0).posa(o, (0, 38, 0)))
    # lo scudo e la spada delle reclute, legati ai polsi
    M += _scudo().posa((-0.60, 1.375, 0.125), (90, 0, 0)).posa((0, 0, 0)); M += anello((-0.60, 1.462, 0.0), 0.118, 0.009, 150, 2, "x")
    q = V(0.585, 1.46, 0.115); R = borgo.ruota((-14, 0, -21)); M += [asse((0.034, 0.345, 0.012), 151, 0.008, 0.004, TAVOLA, 0.05).posa(q + R @ V(0, 0.42, 0), R), tronco([(0, 0, 0), (0, 0.07, 0)], [0.026, 0.004], 152, 6, 0.1, 0.0, ("niente", "punta"), 0, TAVOLA, 1.0, 2.4).posa(q + R @ V(0, 0.755, 0), R),
          asse((0.090, 0.017, 0.022), 153, 0.007, 0.003, TAVOLA, 0.6).posa(q + R @ V(0, 0.075, 0), R), tronco([(0, -0.19, 0), (0, 0.06, 0)], [0.019, 0.017], 154, 8, 0.06, 0.05, ("taglio", "niente")).posa(q, R), anello((0.585, 1.462, 0.045), 0.100, 0.009, 155, 3, "x")]
    M.conta("armi")
    # frecce, un taglio da cui esce la paglia, le tacche di chi conta i colpi
    for k, (g, y, su, gi) in enumerate(((-27, 1.27, 9, -12), (150, 1.36, 16, 150), (66, 0.98, -8, 80))):
        p, n = _sul_petto(g, y); M += freccia(160 + 5 * k, (0.50, 0.56, 0.44)[k]).posa(p, (-su, gi, 0))
    M += fili(_sul_petto(74, 1.27, 0.0)[0], (0.9, -0.1, 0.42), 30, 0.17, 0.30, 180, 0.012, (0.02, 0.10, 0.03), 0.7); M += fili(_sul_petto(-70, 0.99)[0], (-0.9, 0.0, 0.4), 14, 0.13, 0.35, 181, 0.011, (0.02, 0.04, 0.03), 0.7); M += fili((0, 1.57, 0), (0, 0.6, 0), 34, 0.13, 0.75, 182, 0.011, (0.09, 0.01, 0.07), 0.9)
    for k in range(4):
        x = -0.33 - 0.052 * k; l = 0.10 + 0.03 * (k * 7 % 3); M += [corda([(x, 1.345, 0.062), (x + 0.004, 1.345 - l * 0.5, 0.098), (x, 1.345 - l, 0.100)], 0.0035, 190 + k, 4, 0.06), asse((0.020, 0.036, 0.0035), 195 + k, 0.003, 0.001, TAVOLA, 0.1 + 0.2 * k).posa((x, 1.345 - l - 0.034, 0.101), (0, 0, (-6, 4, 9, -3)[k]))]
        for j in range(1 + k % 3 + 1):
            M += asse((0.013, 0.0022, 0.001), 199, 0.0005, 0.0, STOFFA, 1.0).posa((x, 1.345 - l - 0.020 - 0.012 * j, 0.1058), (0, 0, (-6, 4, 9, -3)[k]))
    p, n, c, f, uv, u2 = M.finisci(0.03, terra=False, parla="corpo", lungo=3.0); return p - V(0, SNODO, 0), n, c, f, uv, u2


def _scudo(r=0.30, seme=400):
    """Lo scudo delle reclute: quattro assi in tondo, un orlo di corda, l'umbone di ferro fatto con una ciotola. Guarda +y."""
    es = []
    for k, (x0, x1) in enumerate(((-0.292, -0.152), (-0.146, -0.004), (0.002, 0.138), (0.144, 0.292))):                                          # ogni asse è una fetta del tondo
        x = np.linspace(x0, x1, 5); h = np.sqrt(np.maximum((r * 0.985) ** 2 - x ** 2, 0)); es.append(pietra(np.concatenate([np.stack([x, h], 1), np.stack([x, -h], 1)[::-1]]), 0.026, 0.006, seme + k, TAVOLA, (0.55, 0.15, 0.35, 0.7)[k], 0.0, 0.0).posa((0, -0.013 + 0.003 * (k % 2), 0)))
    t = np.linspace(0, 2 * np.pi, 31); es += [corda(np.stack([np.sin(t) * r, 0.004 + 0 * t, np.cos(t) * r], 1), 0.017, seme + 8, 7, 0.07, PAGLIA, 0.8), tornito([(0.098, 0.010), (0.100, 0.020), (0.074, 0.055), (0.036, 0.074), (0.0, 0.079)], 14, seme + 9, FERRO, 0.35, 0.03)]
    for k in range(4):
        g = np.pi / 4 + np.pi / 2 * k; es.append(tornito([(0.016, 0.0), (0.013, 0.010), (0.0, 0.014)], 7, seme + 10 + k, FERRO, 0.5, 0.0).posa((np.sin(g) * 0.20, 0.013, np.cos(g) * 0.20)))
    es += [asse((0.0045, 0.002, 0.075), seme + 20, 0.001, 0, TAVOLA, 1.0).posa((0.115, 0.015, 0.09), (0, 38, 0)), asse((0.004, 0.002, 0.055), seme + 21, 0.001, 0, TAVOLA, 1.0).posa((-0.13, 0.015, -0.10), (0, -52, 0))]                       # due tagli
    return unisci(es)


# ------------------------------------------------------------------ la testa
def _sacco(p):
    q = p - V(0, 0.205, 0); x, y, z = q.T; g = np.arctan2(x, z); d = (np.linalg.norm(q / V(0.176, 0.196, 0.166), axis=1) - 1) * 0.165
    h = p[:, 1]; collo = np.maximum(np.hypot(p[:, 0], p[:, 2]) - (0.058 + 0.05 * np.clip(0.035 - h, 0, 1) * 2.6 + 0.006 * np.cos(9 * g)), np.maximum(-0.045 - h, h - 0.10)); d = fondi(d, collo, 0.045)
    d = d + 0.0075 * np.cos(9 * g + 1.5 * np.sin(g * 2)) * liscio(0.13, 0.03, h) * liscio(-0.06, 0.0, h) + 0.010 * (rumore(p, 9.0, 31) - 0.5) + 0.006 * (rumore(p, 21.0, 32) - 0.5); return d


def _faccia(x, y):
    """Dove sta la pelle del sacco davanti, a quell'x e quell'y (guardando da +z), e la sua normale."""
    P = np.stack([x, y, np.full(len(x), 0.30)], 1)
    for _ in range(40):
        P[:, 2] -= np.maximum(_sacco(P), -0.01) * 0.8
    e = 0.003; n = np.stack([_sacco(P + V(*o)) - _sacco(P - V(*o)) for o in ((e, 0, 0), (0, e, 0), (0, 0, e))], 1); return P, n / np.linalg.norm(n, axis=1)[:, None]


def segno(punti, largo, colore=1.0, seme=0):
    """Una pennellata sul sacco: la spezzata (x, y) passa liscia, più larga nel mezzo, coi bordi mossi."""
    p = np.asarray(punti, float); t = np.linspace(0, 1, len(p)); q = max(6, 5 * (len(p) - 1)); T = np.linspace(0, 1, q); C = np.stack([np.interp(T, t, p[:, i]) for i in (0, 1)], 1)
    for _ in range(2):
        C[1:-1] = 0.25 * C[:-2] + 0.5 * C[1:-1] + 0.25 * C[2:]
    d = np.gradient(C, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]; rng = np.random.default_rng(seme + 60); w = largo / 2 * (0.45 + 0.65 * np.sin(np.pi * np.clip(T * 0.9 + 0.08, 0, 1)) ** 0.7) * rng.uniform(0.86, 1.14, q); o = np.stack([-d[:, 1], d[:, 0]], 1) * w[:, None]
    righe = [_faccia(*(C + o * k).T) for k in (-1, 0, 1)]; P = np.stack([r[0] + r[1] * (0.0035 if i == 1 else 0.0022) for i, r in enumerate(righe)], 1); N = np.stack([r[1] for r in righe], 1); f = borgo._facce(q, 3)
    pz = Pezzo(P.reshape(-1, 3), f, C.repeat(3, 0), m=STOFFA, a=colore, k=1.0, s=rng.random(), n=N.reshape(-1, 3)); return pz.orienta((0, 0, 1))


def testa():
    M = Mucchio(); M += scolpito(lambda p: (_sacco(p), {"m": np.full(len(p), STOFFA), "a": np.full(len(p), 0.5)}), (-0.24, -0.07, -0.24), (0.24, 0.43, 0.24), 0.013, 1500, luce=(0.012, 0.03, 0.08), seme=500); M += anello((0, 0.030, 0), 0.080, 0.011, 501, 3)
    giro_ = lambda x, y, r, s=0.0: [(x + np.sin(g) * r * (1 + 0.08 * np.sin(3 * g + s)), y + np.cos(g) * r) for g in np.linspace(0.3, 2 * np.pi + 0.15, 13)]
    M += [segno(giro_(-0.062, 0.232, 0.034), 0.013, 1.0, 1), segno([(-0.066, 0.226), (-0.058, 0.232), (-0.054, 0.226)], 0.020, 1.0, 2),                                                                                                           # un occhio tondo…
          segno([(0.034, 0.258), (0.066, 0.231), (0.096, 0.206)], 0.016, 1.0, 3), segno([(0.092, 0.262), (0.066, 0.232), (0.036, 0.204)], 0.015, 1.0, 4),                                                                                       # …e uno a croce
          segno([(-0.114, 0.292), (-0.070, 0.300), (-0.020, 0.272)], 0.021, 1.0, 5), segno([(0.022, 0.276), (0.070, 0.306), (0.112, 0.290)], 0.020, 1.0, 6),                                                                                     # le sopracciglia di chi comanda
          segno([(-0.010, 0.222), (-0.004, 0.190), (0.016, 0.178), (0.026, 0.186)], 0.010, 1.0, 7),                                                                                                                                            # il naso
          segno([(-0.004, 0.160), (-0.045, 0.166), (-0.088, 0.146), (-0.112, 0.160), (-0.108, 0.176)], 0.015, 1.0, 8), segno([(0.012, 0.160), (0.052, 0.168), (0.094, 0.150), (0.116, 0.166), (0.110, 0.182)], 0.015, 1.0, 9),                    # i baffi a ricciolo
          segno([(-0.074, 0.124), (-0.040, 0.098), (0.004, 0.090), (0.050, 0.100), (0.080, 0.130)], 0.013, 1.0, 10), segno([(-0.074, 0.124), (-0.030, 0.128), (0.010, 0.124), (0.050, 0.130), (0.080, 0.130)], 0.008, 1.0, 11)]                  # e una bocca che ride
    M += [segno([(x, 0.127), (x + 0.002, y)], 0.006, 1.0, 12 + i) for i, (x, y) in enumerate(((-0.042, 0.102), (-0.014, 0.094), (0.016, 0.093), (0.046, 0.102)))]
    M += [segno(giro_(-0.104, 0.188, 0.012, 1.0), 0.013, 0.0, 20), segno(giro_(0.110, 0.196, 0.012, 2.0), 0.013, 0.0, 21), segno([(0.060, 0.196), (0.064, 0.176), (0.060, 0.160)], 0.007, 1.0, 22)]                                              # le guance rosse, e l'inchiostro che cola
    M.conta("faccia")
    # la pentola per elmo, storta e ammaccata, coi due manici; dal buco in cima esce il pennacchio
    R = borgo.ruota((-9, 0, 11)); c = V(0.008, 0.268, -0.006); am = lambda g, y: -0.020 * np.exp(-((g - 0.9) / 0.42) ** 2 - ((y - 0.10) / 0.05) ** 2) - 0.012 * np.exp(-((g - 4.3) / 0.35) ** 2 - ((y - 0.13) / 0.04) ** 2)
    M += tornito([(0.186, 0.004), (0.200, 0.0), (0.206, 0.012), (0.202, 0.05), (0.197, 0.11), (0.176, 0.158), (0.120, 0.190), (0.045, 0.200), (0.030, 0.196)], 26, 502, FERRO, [0.7, 0.5, 0.25, 0.3, 0.3, 0.25, 0.35, 0.5, 0.8], 0.012, onda=am).posa(c, R)
    M += tornito([(0.206, 0.000), (0.217, 0.004), (0.218, 0.018), (0.206, 0.022)], 26, 503, FERRO, 0.55, 0.012).posa(c, R)
    for l in (-1, 1):
        t = np.linspace(-0.2, np.pi + 0.2, 9); M += corda(np.stack([l * (0.200 + 0.050 * np.sin(t)), 0.075 - 0.010 * np.sin(t), 0.052 * np.cos(t)], 1), 0.0085, 505 + l, 6, 0.04, FERRO, 0.4).posa(c, R)
    q = c + R @ V(0, 0.185, 0); M += fili(q, tuple(R @ V(0.15, 1.0, -0.35)), 46, 0.25, 0.20, 506, 0.011, (0.018, 0.01, 0.018), 0.8, 0.0); M += anello(q + R @ V(0, 0.022, 0), 0.028, 0.008, 508, 2, m=STOFFA, a=0.0)
    t = np.linspace(0, 1, 7)[:, None]; u = np.linspace(-0.5, 0.5, 3)[None]; X = u * 0.034 * (1 + 0.5 * t); Y = 0.05 * np.sin(np.pi * t) - 0.17 * t ** 1.6; Z = -0.30 * t; M += al_vento(telo(np.stack([X + 0.03 * np.sin(t * 5), np.broadcast_to(Y, X.shape), np.broadcast_to(Z, X.shape)], -1), 509, 0.004, STOFFA, 0.0).posa(q + V(0.01, 0.025, -0.02), (0, -28, 0)))
    M.conta("pentola"); return M.finisci(0.02, terra=False, parla="testa", lungo=2.0)


FORME = {"fantoccio_piede": piede, "fantoccio_corpo": corpo, "fantoccio_testa": testa}
borgo.INTERE.update(FORME)
borgo.TINTE[STOFFA] = ((0.70, 0.13, 0.09), (0.07, 0.06, 0.08))

if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
