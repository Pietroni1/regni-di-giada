#!/usr/bin/env python3
"""I tre Esattori (note/storia.md), scolpiti: i boss più grandi del gioco. Qui le forme ferme; le mette insieme e le muove godot/script/esattori.gd.

    python3 tools/effetti/esattori.py                              scrive godot/modelli/esattori.glb (poi tools/banco/importa.sh)
    … --solo kotoba_campana --foto CARTELLA [--viste=0:4,35:6]        l'anteprima di quelle dette, senza scrivere niente
    … --tieni CARTELLA [--rifai nome,nome]                         tiene da parte le forme già fatte

Omote (diciannove metri; `omote` è la maschera del teatro No): l'elmo con le corna, la corazza a lamelle, le mani coi ditali di ferro, le cinque maschere della ruota.
Nanashi (trenta; «senza nome»): le vesti di corte una sull'altra, i capelli tagliati dritti, il pennello, la lanterna. La gonna è fatta di tavolette da tomba: le mette in fila Godot.
Kotoba (sessantotto; «parola»): la campana di tempio che ha al posto della testa, con dodici bocche sull'orlo e la corda sacra; le spalle che sono una montagna; le mani; il portale alle spalle.

Due modi di fare una forma. `scolpita`: una formula, come le statue (rada.py). `telo`: una superficie disegnata punto per punto (vesti e maniche): ha le pieghe nette e le coordinate
della stoffa per i ricami. Colori dei vertici: R quanta luce arriva nelle pieghe, G = 0 il secondo materiale (oro), B gli spigoli e gli orli, A = 0 il terzo materiale.
Metri veri, y in alto, il davanti verso +z. Non serve altro che numpy; ogni forma in un processo suo (funziona anche su Windows, dove `fork` non c'è).
"""
import argparse, os, pickle, subprocess, sys, time
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, giro, scatola, scrivi_glb, togli  # noqa: E402
from statue import Pezzi, consuma, foto, liscio, ovale, rumore, specchia  # noqa: E402
from rada import scolpisci_fine  # noqa: E402
from capo_generale import UMORI, _faccia, _linea, _mandorla  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "esattori.glb")


# ------------------------------------------------------------------ le stoffe, punto per punto
def telo(f, nu, nv, chiuso=False, orlo=0.0):
    """f(u, v) → (x, y, z, buio, oro): u attorno, v lungo (0 in alto). `chiuso`: u gira tutto attorno. `orlo`: quanta parte in fondo è bordo d'oro."""
    u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); u, v = u.ravel(), v.ravel(); x, y, z, luce, oro = f(u, v); p = np.stack([x, y, z], 1); e = 1e-3
    du = np.stack(f(u + e, v)[:3], 1) - np.stack(f(u - e, v)[:3], 1); dv = np.stack(f(u, np.clip(v + e, 0, 1))[:3], 1) - np.stack(f(u, np.clip(v - e, 0, 1))[:3], 1)
    n = np.cross(dv, du); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    i = np.arange(nv)[:, None] * (nu + 1) + np.arange(nu)[None]; i = i.ravel(); q = np.stack([i, i + nu + 1, i + 1, i + 1, i + nu + 1, i + nu + 2], 1).reshape(-1, 3)
    c = np.stack([np.clip(luce, 0, 1), 1.0 - np.clip(oro, 0, 1), np.clip(oro * 0.6, 0, 1), np.ones(len(u))], 1)
    return p, n, c, q, np.stack([u, v], 1)


def unite(*forme):
    P, N, C, F, U = [], [], [], [], []; o = 0
    for x in forme:
        P.append(x[0]); N.append(x[1]); C.append(x[2]); F.append(x[3] + o); U.append(x[4]); o += len(x[0])
    return np.concatenate(P), np.concatenate(N), np.concatenate(C), np.concatenate(F), np.concatenate(U)


def pieghe(a, quante, seme=0.0, storta=0.35):
    """Pieghe di stoffa pesante: larghe le creste, stretti i solchi. Fra 0 (solco) e 1 (cresta)."""
    s = a * quante + storta * np.sin(a * 2.3 * np.pi + seme) + 0.5 * storta * np.sin(a * 5.1 * np.pi + seme * 2.0); return np.abs(np.cos(np.pi * s)) ** 0.62


# ------------------------------------------------------------------ le mani: lunghe, eleganti
POSE = {
    # di quanti gradi si piega ogni giuntura (una terna per dito, dal mignolo... no: dall'indice al mignolo, dalla parte del pollice), il ventaglio, i quattro punti del pollice
    "regge": (((6, 26, 22), (22, 34, 26), (12, 24, 20), (-6, 18, 16)), (-13.0, -4.0, 5.0, 16.0), [(-0.27, 0.05, -0.30), (-0.53, 0.20, -0.02), (-0.62, 0.36, 0.24), (-0.60, 0.50, 0.46)]),
    "aperta": (((-10, 7, 6), (-4, 9, 8), (0, 11, 10), (-6, 9, 8)), (-15.0, -4.5, 6.0, 19.0), [(-0.27, 0.05, -0.30), (-0.58, 0.10, -0.06), (-0.80, 0.13, 0.17), (-0.96, 0.17, 0.38)]),
    "pennello": (((26, 48, 34), (34, 52, 36), (46, 62, 44), (52, 64, 46)), (-4.0, 0.0, 3.0, 7.0), [(-0.27, 0.05, -0.30), (-0.44, 0.30, 0.00), (-0.36, 0.52, 0.26), (-0.22, 0.64, 0.46)]),
    "silenzio": (((-4, 2, 2), (58, 82, 58), (64, 86, 60), (66, 84, 60)), (-3.0, 0.0, 3.0, 6.0), [(-0.27, 0.05, -0.30), (-0.42, 0.30, -0.02), (-0.24, 0.52, 0.20), (0.02, 0.60, 0.32)]),
}


def _mano(p, posa, lungo=1.32, fine=0.84, ditali=0.0, unghie=True):
    """Mano destra. Il palmo guarda +y, le dita verso +z, il pollice a -x. Rende i pezzi: 0 la mano, 1 l'oro dei ditali e degli anelli."""
    piega, vent, poll = POSE[posa]; s = Pezzi(); base = [(-0.345, 0.0, 0.40), (-0.118, -0.01, 0.45), (0.112, -0.01, 0.43), (0.335, 0.01, 0.34)]; lu = [0.92, 1.03, 0.97, 0.76]
    q = p.copy(); q[:, 0] /= np.clip(0.84 + 0.30 * (p[:, 2] + 0.42), 0.70, 1.0); s.piu(scatola(q, (0.0, 0.01, -0.02), (0.44, 0.125, 0.47), 0.12) * 0.84)
    s.piu(ellissoide(p, (0.0, -0.05, 0.02), (0.39, 0.13, 0.46)), 0.08); s.piu(ellissoide(p, (-0.24, 0.10, -0.19), (0.18, 0.12, 0.27), giro(1, 28)), 0.09); s.piu(ellissoide(p, (0.27, 0.08, -0.13), (0.14, 0.10, 0.30)), 0.09)
    for i in range(4):
        a = base[i]; s.piu(capsula(p, V(a[0], a[1] - 0.075, a[2] + 0.01), V(a[0] * 0.42, -0.115, -0.42), 0.058, 0.038), 0.06); s.piu(ellissoide(p, (a[0] * 0.98, 0.080, a[2] - 0.10), (0.10, 0.065, 0.10)), 0.05)
    s.meno(np.linalg.norm(p - V(0.03, 0.42, -0.02), axis=1) - 0.30, 0.12)
    punte = []
    for i in range(4):
        a = np.radians(vent[i]); pt = [V(*base[i])]; pende = np.radians(-4.0)
        for j, l in enumerate((0.36, 0.26, 0.20)):
            pende += np.radians(piega[i][j]); pt.append(pt[-1] + V(np.sin(a) * np.cos(pende), np.sin(pende), np.cos(a) * np.cos(pende)) * l * lu[i] * lungo)
        r = np.array([0.128, 0.112, 0.100, 0.070] if i < 3 else [0.112, 0.098, 0.088, 0.062]) * fine; d = catena(p, pt, r, 0.03)
        for j in (1, 2):
            d = fondi(d, np.linalg.norm(p - pt[j] + V(0, 0.014, 0), axis=1) - r[j] * 1.07, 0.03)
        s.piu(d, 0.045); punte.append((pt[-2], pt[-1], r[3], r[2]))
    s.piu(catena(p, poll, np.array([0.165, 0.135, 0.112, 0.072]) * (fine * 0.5 + 0.5), 0.04), 0.08); punte.append((V(*poll[2]), V(*poll[3]), 0.066, 0.10))
    s.piu(capsula(p, V(0, -0.02, -0.36), V(0, -0.05, -1.30), 0.250, 0.230, (1.0, 1.28, 1.0)), 0.12)
    for a, b, r1, r0 in punte:
        v = (b - a) / np.linalg.norm(b - a); su = V(0, 1, 0) - v * v[1]; su /= max(np.linalg.norm(su), 1e-6)
        if ditali > 0:                                                                                               # il ditale d'oro: un artiglio lungo e curvo, con due cerchi e una gemma
            via = [tuple(a + (b - a) * 0.35), tuple(b), tuple(b + v * ditali * 0.5 + su * ditali * 0.03), tuple(b + v * ditali + su * ditali * 0.16)]; pp, rr = curva(via, [r0 * 1.10, r1 * 1.20, r1 * 0.72, 0.010], 5)
            s.piu(catena(p, pp, rr, 0.0), 0.004, 1); s.piu(np.hypot(np.linalg.norm(np.cross(p - (a + (b - a) * 0.38), v), axis=1) - r0 * 1.10, (p - (a + (b - a) * 0.38)) @ v) - 0.022, 0.004, 1)
            s.piu(np.hypot(np.linalg.norm(np.cross(p - b, v), axis=1) - r1 * 1.18, (p - b) @ v) - 0.016, 0.004, 1)
        elif unghie:
            s.meno(np.maximum(np.abs((p - (b - su * r1 * 0.80)) @ su) - 0.012, np.linalg.norm(p - (b - su * r1 * 0.8 + v * 0.02), axis=1) - r1 * 1.05), 0.004)
    return s


def mano(posa, passo=0.022, **k):
    f = lambda p: _mano(p, posa, **k).fine()
    return scolpisci_fine(f, (-1.35, -0.75, -1.60), (1.05, 1.60, 2.25), passo, triangoli=26000, luce=(0.03, 0.09, 0.22))


# ------------------------------------------------------------------ OMOTE
def _occhio_giu(ax, y):
    """Gli occhi della fanciulla: due fessure lunghe, che guardano in basso."""
    return _linea(ax, y, ((0.070, 0.050), (0.120, 0.060), (0.180, 0.056), (0.240, 0.040)), (0.008, 0.015, 0.014, 0.005))


def maschera(quale):
    """Una maschera del No per la ruota, alta uno e vuota dietro: `okina` il vecchio che ride, `hannya` la gelosia con le corna, `fanciulla` che non dice niente, `tengu` dal naso lungo, `spettro` chi è morto piangendo."""
    umore = {"okina": "riso", "hannya": "ira", "fanciulla": "sonno", "tengu": "urlo", "spettro": "pianto"}[quale]
    def f(p):
        x, y, z = p.T; ax = np.abs(x); q = specchia(p); s = Pezzi(); guscio = ellissoide(p, (0, 0.02, -0.10), (0.365, 0.52, 0.36))
        if quale == "fanciulla":                                                                                                                                                  # liscia: solo il naso, le labbra socchiuse, le guance piene
            d = np.maximum(ellissoide(p, (0, 0.02, -0.10), (0.372, 0.53, 0.35)), -0.175 - z); d = fondi(d, ellissoide(q, (0.150, -0.140, 0.120), (0.130, 0.130, 0.110)), 0.10); d = fondi(d, catena(p, *curva([(0, 0.120, 0.225), (0, 0.000, 0.265), (0, -0.070, 0.300)], [0.026, 0.028, 0.040])), 0.030)
            d = fondi(d, ellissoide(p, (0, -0.225, 0.215), (0.082, 0.024, 0.040)), 0.014); d = fondi(d, ellissoide(p, (0, -0.268, 0.208), (0.066, 0.028, 0.040)), 0.014); d = fondi(d, ellissoide(p, (0, -0.400, 0.140), (0.100, 0.070, 0.090)), 0.05); o = np.minimum(_occhio_giu(ax, y), _linea(ax, y, ((0.0, -0.245), (0.060, -0.243)), (0.010, 0.004))); buchi = np.maximum(o, 0.02 - z)
        else:
            d, buchi = _faccia(p, umore)
        s.piu(d); s.piu(np.maximum(np.abs(guscio - 0.004) - 0.018, np.abs(z + 0.150) - 0.022), 0.004, 1)
        for lato in (1, -1):                                                                                                                                                       # i due fori col laccio
            s.piu(np.hypot(np.hypot(y - 0.05, z + 0.105) - 0.030, np.abs(x) - 0.372) - 0.012, 0.004, 1)
        if quale == "hannya":
            s.piu(catena(q, *curva([(0.185, 0.36, 0.06), (0.255, 0.56, 0.02), (0.265, 0.76, -0.08), (0.180, 0.94, -0.20)], [0.066, 0.056, 0.038, 0.006], 7)) - 0.005 * np.cos(p[:, 1] * 70), 0.03, 1)
            for u, v, l in ((0.115, -0.205, -0.105), (0.095, -0.305, 0.085)):                                                                                                      # le zanne
                s.piu(catena(q, [(u, v, 0.235), (u + 0.012, v + l * 0.6, 0.262), (u + 0.004, v + l, 0.258)], [0.026, 0.019, 0.004]), 0.004, 1)
            s.piu(ellissoide(q, (0.395, 0.09, -0.07), (0.075, 0.150, 0.030), giro(2, -24)), 0.02)
        elif quale == "tengu":
            s.piu(catena(p, *curva([(0, 0.00, 0.26), (0, -0.015, 0.50), (0, 0.010, 0.74), (0, 0.050, 0.94)], [0.060, 0.056, 0.052, 0.058], 6)), 0.03); s.piu(ellissoide(p, (0, 0.44, 0.13), (0.085, 0.105, 0.075)), 0.01, 1)
        elif quale == "okina":
            for lato in (1, -1):                                                                                                                                                   # i ciuffi sulle ciglia e il pizzo
                s.piu(np.linalg.norm((p - V(lato * 0.165, 0.285, 0.215)) * V(1, 1.15, 1), axis=1) - 0.070 - 0.010 * np.cos(p[:, 0] * 130) * np.cos(p[:, 1] * 120), 0.01)
            s.piu(catena(p, *curva([(0, -0.44, 0.17), (0.010, -0.58, 0.18), (-0.006, -0.74, 0.13)], [0.062, 0.050, 0.008], 6)) - 0.006 * np.cos(x * 150), 0.02)
        elif quale == "spettro":                                                                                                                                                   # le guance scavate, i capelli incollati
            s.meno(ellissoide(q, (0.185, -0.170, 0.170), (0.075, 0.120, 0.060)), 0.05)
            for u, g in ((0.10, 0.4), (-0.17, 1.9), (0.22, 3.1)):
                s.piu(catena(p, *curva([(u * 0.6, 0.52, 0.02), (u, 0.33, 0.215), (u * 1.10 + 0.012 * np.sin(g), 0.12, 0.265), (u * 1.05, -0.10, 0.225)], [0.022, 0.017, 0.013, 0.003], 6)), 0.004, 2)
        s.meno(buchi, 0.004); s.meno(np.maximum(ellissoide(p, (0, 0.02, -0.10), (0.318, 0.470, 0.285)), z + 0.03), 0.01); return s.fine()
    return scolpisci_fine(f, (-0.56, -0.84, -0.30), (0.56, 1.04, 1.06), 0.0112, triangoli=15000, luce=(0.012, 0.04, 0.10))


def omote_elmo():
    """L'elmo: la coppa a costole, la tesa, il paranuca a quattro falde, i risvolti, le corna d'ottone larghe otto metri e in mezzo un volto di demone. L'origine è il centro della testa."""
    def f(p):
        q = specchia(p); x, y, z = p.T; a = np.arctan2(x, z + 0.10); s = Pezzi(); ro = np.hypot(x, z + 0.10)
        coppa = ellissoide(p, (0, 0.72, -0.10), (1.66, 1.62, 1.78)); s.piu(np.maximum(coppa - 0.050 * np.abs(np.cos(a * 16)) ** 9, 0.74 - y), 0, 2)
        for h, sp in ((2.30, 0.17), (2.42, 0.11)):
            s.piu(anello(p, (0, h, -0.10), 1, 0.30 if sp > 0.15 else 0.18, sp * 0.62), 0.01, 1)
        s.piu(np.hypot(ro - 1.70, y - 0.80) - 0.085, 0.01, 1)
        tesa = y - (0.80 - 0.30 * (ro - 1.55) - 0.10 * np.cos(a) ** 2); s.piu(np.maximum(np.maximum(np.abs(tesa) - 0.045, ro - 2.30 + 0.55 * np.abs(np.sin(a)) ** 2), np.maximum(1.45 - ro, 0.10 - np.cos(a))), 0.02, 2); s.piu(np.maximum(np.hypot(ro - 2.27 + 0.55 * np.abs(np.sin(a)) ** 2, tesa) - 0.060, 0.12 - np.cos(a)), 0.01, 1)
        for i in range(4):                                                                                                                                                         # il paranuca: falde che si allargano, legate
            alto = 0.72 - 0.46 * i; r = 1.72 + 0.27 * i + 0.62 * np.clip(alto - y, -0.1, 0.62); fuori = np.maximum(np.abs(ro - r) * 0.88 - 0.050 - 0.014 * np.cos(a * 60), np.abs(y - alto + 0.27) - 0.29); dav = np.cos(a) - (0.52 - 0.05 * i); s.piu(np.maximum(fuori, dav * 1.4), 0.01, 0); s.piu(np.maximum(np.hypot(ro - r, y - alto + 0.55) - 0.058, dav * 1.4), 0.008, 1)
        w = (q - V(1.86, 0.62, 0.98)) @ giro(1, -38); s.piu(np.maximum(scatola(w, (0.24, 0.06, 0), (0.44, 0.42, 0.06), 0.05), -np.hypot(w[:, 0] - 0.24, w[:, 1] - 0.06) + 0.13), 0.02, 2); s.piu(np.maximum(np.abs(scatola(w, (0.24, 0.06, 0), (0.44, 0.42, 0.07), 0.05)) - 0.028, np.abs(w[:, 2]) - 0.085), 0.008, 1); s.piu(np.linalg.norm(w - V(0.24, 0.06, 0.03), axis=1) - 0.10, 0.005, 1)
        # le corna
        s.piu(catena(q, *curva([(0.22, 1.25, 1.66), (0.95, 1.85, 1.86), (2.35, 3.15, 1.62), (3.45, 5.05, 1.05), (3.55, 7.05, 0.45)], [0.24, 0.36, 0.44, 0.34, 0.03], 9), 0.0, (1, 1, 3.2)), 0.02, 1); s.meno(catena(q, *curva([(1.15, 2.00, 1.98), (2.35, 3.15, 1.78), (3.40, 5.00, 1.20), (3.52, 6.40, 0.75)], [0.10, 0.17, 0.12, 0.02], 9)), 0.02)
        # il demone in mezzo, col suo disco dietro
        s.piu(np.maximum(np.hypot(x, y - 1.92) - 0.98 - 0.045 * np.cos(np.arctan2(x, y - 1.92) * 24), np.abs(z - 1.58 + 0.25 * (y - 1.92)) - 0.055), 0.01, 1); m = (p - V(0, 1.86, 1.74)) @ giro(0, -8) / 1.12; d, buchi = _faccia(m, "ira"); d = togli(d, buchi, 0.004); s.piu(d * 1.12, 0.01, 1)
        s.piu(catena(q, *curva([(0.22, 2.24, 1.86), (0.44, 2.52, 1.90), (0.42, 2.86, 1.80)], [0.095, 0.075, 0.01], 6)), 0.02, 1); s.meno(ellissoide(p, (0, 0.10, -0.05), (1.24, 1.62, 1.36)), 0.02); s.d = consuma(s.d, p, 0.012, 2.4, 31, 0.014); return s.fine()
    return scolpisci_fine(f, (-4.4, -1.45, -3.0), (4.4, 7.3, 2.9), 0.054, triangoli=60000, luce=(0.06, 0.20, 0.55), spigolo=1.3)


def omote_busto():
    """La corazza: file di lamelle legate, il piatto sul petto, gli spallacci grandi come porte, la gorgiera, la corda in vita col nodo e una fila di facce piccole appese. Dalla vita (0) al collo (4,4)."""
    def f(p):
        x, y, z = p.T; q = specchia(p); a = np.arctan2(x, z); s = Pezzi(); t = np.clip(y / 4.2, 0, 1); rx = 1.50 + 1.25 * np.sin(np.clip(t * 1.08, 0, 1) * np.pi * 0.62) ** 1.6 - 1.05 * liscio(0.84, 1.0, t); rz = 1.08 + 0.46 * np.sin(t * np.pi * 0.66) - 0.36 * liscio(0.84, 1.0, t); corpo = ovale(p, (0, 0), rx, rz)
        s.piu(np.maximum(corpo, np.maximum(-0.6 - y, y - 4.10))); fila = (3.35 - y) / 0.36; k = np.floor(fila); fr = fila - k; lam = 0.10 - 0.075 * (1 - fr) + 0.020 * np.cos(a * 58 + k * np.pi); laccio = 0.045 * (np.abs(np.cos(a * 14.5)) > 0.90) * (fr < 0.62)
        s.piu(np.maximum((corpo - lam - laccio) * 0.80, np.maximum(0.30 - y, y - 3.35)), 0.01, np.where(laccio > 0, 1.0, 0.0) if False else 0)
        s.piu(np.maximum(np.abs(corpo - 0.085) - 0.075, np.abs(y - 3.48 - 0.12 * np.cos(x * 1.1)) - 0.25), 0.02, 0); s.piu(np.hypot(corpo - 0.15, y - 3.24 - 0.12 * np.cos(x * 1.1)) - 0.052, 0.008, 1); s.piu(np.hypot(corpo - 0.15, y - 3.73 - 0.12 * np.cos(x * 1.1)) - 0.052, 0.008, 1)
        s.piu(capsula(p, V(0, 3.6, 0), V(0, 5.6, 0.06), 0.62, 0.50), 0.14, 2)
        for i in range(3):                                                                                                                                                         # la gorgiera
            r = 0.98 + 0.30 * i; h = 4.34 - 0.26 * i; s.piu(np.maximum(np.abs(np.hypot(x, z * 1.12) - r - 0.4 * (h - y)) * 0.9 - 0.045, np.abs(y - h) - 0.20), 0.01, 0); s.piu(np.hypot(np.hypot(x, z * 1.12) - r - 0.075, y - h + 0.19) - 0.045, 0.006, 1)
        # gli spallacci: sette lame larghe, che cadono in fuori
        w = (q - V(2.72, 3.92, -0.05)) @ giro(2, -13); curvo = w[:, 0] + 0.085 * w[:, 2] ** 2
        for i in range(7):
            sc = 0.055 * i; s.piu(np.maximum(np.maximum(np.abs(curvo - 0.30 - sc) - 0.055 - 0.016 * np.cos(w[:, 2] * 26), np.abs(w[:, 1] + 0.30 + 0.46 * i) - 0.255), np.abs(w[:, 2]) - 1.52 - 0.03 * i) * 0.92, 0.01, 1 if i == 0 else 0); s.piu(np.maximum(np.hypot(curvo - 0.32 - sc, w[:, 1] + 0.545 + 0.46 * i) - 0.045, np.abs(w[:, 2]) - 1.54 - 0.03 * i), 0.006, 1)
        # la corda in vita: tre capi ritorti, il nodo, i due fiocchi
        for j in range(3):
            g = a * 15 + j * 2 * np.pi / 3; s.piu(np.hypot(corpo - 0.17 - 0.115 * np.cos(g), y - 0.06 - 0.115 * np.sin(g)) - 0.135, 0.01, 1)
        s.piu(np.linalg.norm((p - V(0, 0.02, 1.42)) * V(1, 1, 1.1), axis=1) - 0.34 - 0.03 * np.cos(x * 24 + y * 24), 0.03, 1)
        for lato in (1, -1):
            s.piu(catena(p, *curva([(lato * 0.16, -0.12, 1.50), (lato * 0.42, -0.75, 1.66), (lato * 0.36, -1.55, 1.78)], [0.13, 0.15, 0.24])) - 0.02 * np.cos(x * 40), 0.02, 1)
        s.d = consuma(s.d, p, 0.012, 2.2, 33, 0.012); return s.fine()
    return scolpisci_fine(f, (-4.3, -2.05, -2.5), (4.3, 5.8, 2.5), 0.056, triangoli=60000, luce=(0.06, 0.20, 0.55), spigolo=1.3)


def omote_veste():
    """La veste che diventa sipario: quindici teli pesanti, dalla vita a terra, più larghi e più mossi scendendo; davanti si apre."""
    def f(u, v):
        a = (u - 0.5) * 2 * np.pi; r = 1.35 + 5.6 * v ** 1.35; pi = pieghe(u, 19, 1.0); am = 0.05 + 0.95 * v ** 1.1; r = r + (pi - 0.62) * am; ap = np.exp(-((np.abs(a)) / 0.16) ** 2) * liscio(0.10, 0.75, v); r = r * (1 - 0.42 * ap)
        y = -v * 9.6 + 0.30 * v * np.cos(u * 19 * 2 * np.pi) * (v > 0.9) * 0; return np.sin(a) * r, y - 0.35 * np.sin(u * 38 * np.pi) * v ** 6 * 0.5, np.cos(a) * r * 0.80, 0.14 + 0.86 * pi, liscio(0.945, 0.955, v) + liscio(0.905, 0.910, v) * (1 - liscio(0.922, 0.927, v))
    return telo(f, 380, 84)


def _manica(via, largo, scende, quante, seme, nu=120, nv=64, fonde=0.16):
    """Una manica ampia attorno a una curva: tonda alla spalla, al polso un'ala di stoffa che pende. u attorno al braccio, v dalla spalla al polso."""
    pt, _ = curva([V(*q) for q in via], [1.0] * len(via), 12); pt = np.array(pt); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pt, axis=0), axis=1))]); l /= l[-1]
    def f(u, v):
        c = np.stack([np.interp(v, l, pt[:, k]) for k in range(3)], 1); e = 0.02; t = np.stack([np.interp(np.clip(v + e, 0, 1), l, pt[:, k]) - np.interp(np.clip(v - e, 0, 1), l, pt[:, k]) for k in range(3)], 1); t /= np.linalg.norm(t, axis=1)[:, None]
        su = np.tile(V(0, 1.0, 0), (len(u), 1)); su = su - t * (su * t).sum(1)[:, None]; su /= np.maximum(np.linalg.norm(su, axis=1), 1e-6)[:, None]; fi = np.cross(su, t); a = u * 2 * np.pi
        r = np.interp(v, np.linspace(0, 1, len(largo)), largo); g = np.interp(v, np.linspace(0, 1, len(scende)), scende); sotto = np.clip(-np.cos(a), 0, 1); pi = pieghe(v * 0.9 + 0.10 * sotto, quante, seme, 0.5); w = r * (1 - 0.34 * sotto * (g > r)) * (1 + fonde * (pi - 0.6) * (0.4 + sotto))
        alto = np.where(np.cos(a) > 0, np.cos(a) * r, -sotto ** 0.8 * g) + (fonde * 0.3 * r) * (pi - 0.6); q = c + fi * (np.sin(a) * w)[:, None] + V(0, 1, 0)[None] * (alto * (np.cos(a) <= 0))[:, None] + su * (alto * (np.cos(a) > 0))[:, None]
        oro = liscio(0.930, 0.940, v) + liscio(0.880, 0.885, v) * (1 - liscio(0.900, 0.905, v)); return q[:, 0], q[:, 1], q[:, 2], 0.22 + 0.78 * pi * (1 - 0.35 * sotto), oro
    return telo(f, nu, nv)


def omote_manica():
    """Il braccio sinistro che regge i fili (l'altro è allo specchio): dalla spalla in fuori, poi avanti."""
    return _manica([(2.35, 3.30, -0.10), (4.55, 2.55, 0.55), (5.55, 1.35, 2.35), (4.75, 0.55, 4.90)], (0.95, 1.05, 1.05, 1.15), (0.95, 1.30, 2.60, 5.10), 11, 0.7)


def omote_manica_su():
    """Le braccia di dietro, alzate: portano le facce in fila, pronte da mettere."""
    return _manica([(1.9, 3.20, -0.9), (4.2, 3.70, -1.6), (6.3, 5.10, -1.2), (7.9, 7.00, 0.10)], (0.70, 0.62, 0.55, 0.62), (0.70, 0.85, 1.50, 2.90), 12, 2.1, 100, 56)


# ------------------------------------------------------------------ NANASHI
def nanashi_busto():
    """Sottile e dritta, con le vesti di corte una sopra l'altra: sette colletti incrociati, la fascia alta col cordone, il nodo grande dietro. Dalla vita (0) al collo (6,2)."""
    def f(p):
        x, y, z = p.T; a = np.arctan2(x, z); t = np.clip(y / 5.6, 0, 1); s = Pezzi(); rx = 1.22 + 0.95 * np.sin(np.clip(t * 1.05, 0, 1) * np.pi * 0.60) ** 1.4 - 1.42 * liscio(0.74, 1.0, t) ** 1.2; rz = 0.98 + 0.36 * np.sin(t * np.pi * 0.66) - 0.62 * liscio(0.74, 1.0, t); corpo = ovale(p, (0, 0), rx, rz)
        s.piu(np.maximum(corpo, np.maximum(-0.6 - y, y - 5.55)), 0, 2)
        for k in range(7):                                                                                                                                                        # ogni veste è un poco più larga e più aperta di quella sotto
            fuori = 0.05 + 0.062 * k; lato = np.where(z > 0, np.abs(x - 0.10 * (1 if k % 2 else -1)), np.abs(x)); orlo = np.where(z > 0, 4.55 - 0.40 * k + 1.75 * lato, 5.55 - 0.13 * k + 0.2 * lato); g = corpo - fuori; s.piu(np.maximum(np.abs(g) - 0.040, np.maximum((y - orlo) * 0.62, 0.4 - y)), 0.004, 2 if k % 3 == 1 else 0); s.piu(np.maximum(np.hypot(g - 0.016, (y - orlo) * 0.50) - 0.058, 0.4 - y), 0.004, 2 if k % 3 == 1 else (1 if k in (0, 6) else 0))
        s.piu(capsula(p, V(0, 4.6, 0), V(0, 7.0, 0.05), 0.50, 0.42), 0.10, 2)
        fas = corpo - 0.56; s.piu(np.maximum(np.abs(fas) - 0.11, np.abs(y - 0.72) - 1.02) - 0.012 * np.cos(y * 22), 0.02, 0)                                                      # la fascia
        for h in (-0.28, 1.72):
            s.piu(np.hypot(fas - 0.09, y - h) - 0.055, 0.006, 1)
        for j in range(3):
            g = a * 17 + j * 2 * np.pi / 3; s.piu(np.hypot(fas - 0.15 - 0.055 * np.cos(g), y - 0.72 - 0.055 * np.sin(g)) - 0.070, 0.006, 1)
        s.piu(np.linalg.norm(p - V(0, 0.72, 1.86), axis=1) - 0.24, 0.02, 1)
        q = specchia(p)
        for r in (0.10, 0.22):
            s.piu(catena(q, *curva([(0.05, 0.62, 1.94), (r, -0.20, 2.06), (r * 1.5, -1.05, 2.02), (r * 1.7, -1.75, 2.06)], [0.055, 0.050, 0.060, 0.11], 6)), 0.01, 1)
        s.piu(np.maximum(scatola(p, (0, 1.05, -2.15), (1.55, 0.95, 0.40), 0.30) - 0.05 * np.cos(x * 9) * np.cos(y * 5), -9.0), 0.10, 0); s.piu(np.maximum(np.abs(x) - 0.42, np.abs(scatola(p, (0, 1.05, -2.15), (1.58, 0.98, 0.43), 0.30)) - 0.05), 0.02, 1); return s.fine()
    return scolpisci_fine(f, (-3.0, -2.0, -2.9), (3.0, 7.2, 2.6), 0.050, triangoli=52000, luce=(0.06, 0.20, 0.55))


def ax_(x):
    return np.abs(x)


def nanashi_chioma():
    """I capelli da spettro di corte: lisci, la frangia tagliata dritta sulle ciglia, due ciocche pari alla mascella, il cerchietto col sole e le catenelle. Quelli lunghi fino a terra li fa Godot. L'origine è il centro della testa."""
    def f(p):
        x, y, z = p.T; q = specchia(p); a = np.arctan2(x, z + 0.10); s = Pezzi(); ciocche = 0.026 * np.cos(a * 47) + 0.013 * np.cos(a * 113 + 1.0)
        cal = ellissoide(p, (0, 0.30, -0.14), (1.36, 1.40, 1.48)); s.piu(np.maximum(cal - ciocche, np.maximum(np.minimum(0.52 - y, 9), -(0.52 - y) * 0 - 9)) if False else np.maximum(cal - ciocche, 0.50 - y))
        fr = ellissoide(p, (0, 0.24, -0.05), (1.27, 1.62, 1.44)); s.piu(np.maximum(np.maximum(np.abs(fr) - 0.075 - ciocche * 0.8, 0.40 + 0.030 * np.cos(x * 31) - y), 0.62 - z), 0.03)                                                 # la frangia
        for lato in (1, -1):                                                                                                                                                       # le due ciocche pari, e dietro la massa che scende sulle spalle
            w = p - V(lato * 1.17, 0, 0.36); s.piu(np.maximum(np.maximum(np.hypot(w[:, 0] * 1.5, w[:, 2]) - 0.36 - 0.020 * np.cos(np.arctan2(w[:, 0], w[:, 2]) * 13), -1.62 + 0.03 * np.cos(w[:, 2] * 24) - y), y - 1.0), 0.05)
        s.piu(np.maximum(np.maximum(ovale(p, (0, -0.55), 1.34 + 0.05 * np.clip(-y, 0, 4), 0.86) - ciocche, z - 0.10), np.maximum(-3.1 - y, y - 0.9)), 0.08)
        s.piu(np.hypot(np.maximum(np.abs(cal - 0.035) - 0.02, 0), y - 0.92 - 0.16 * np.cos(a)) - 0.052, 0.006, 1)                                                                   # il cerchietto
        d = p - V(0, 1.72, 1.02); ro = np.hypot(d[:, 0], d[:, 1]); an = np.arctan2(d[:, 0], d[:, 1]); s.piu(np.maximum(ro - 0.34, np.abs(d[:, 2]) - 0.055), 0.01, 1); s.piu(np.maximum(np.maximum(ro - 0.72, 0.34 - ro), np.maximum(np.abs(d[:, 2]) - 0.035, (np.abs(((an / (np.pi / 8)) % 1.0) - 0.5) - 0.30 + 0.22 * np.clip((ro - 0.34) / 0.38, 0, 1)) * 0.25)), 0.004, 1); s.piu(ellissoide(d, (0, 0, 0.05), (0.19, 0.19, 0.09)), 0.004, 2)
        for i in range(-3, 4):
            if i:
                b = V(0.36 * i, 1.10 - 0.05 * abs(i), 1.27 - 0.075 * i * i)
                for k in range(4):
                    s.piu(np.linalg.norm(p - b + V(0, 0.13 * k, -0.03 * k), axis=1) - (0.045 if k < 3 else 0.075), 0.002, 1 if k < 3 else 2)
        for lato, g, l in ((1, 62, 2.7), (-1, 62, 2.7), (1, 80, 2.4), (-1, 80, 2.4), (1, 44, 2.9), (-1, 44, 2.9)):                                                                  # gli spilloni, con la testa a ventaglio
            r = np.radians(g); v = V(lato * np.sin(r), np.cos(r), -0.16); b = V(0, 0.75, -0.35); e = b + v * l; s.piu(capsula(p, b, e, 0.042, 0.036), 0.0, 1); w = p - e; u = w @ v; n = np.linalg.norm(w - np.outer(u, v), axis=1); s.piu(np.maximum(np.maximum(np.hypot(u, n) - 0.34, -u), np.abs(w[:, 2] + 0.16 * u) - 0.040), 0.01, 1)
        s.meno(ellissoide(p, (0, -0.05, 0.06), (1.05, 1.42, 1.16)), 0.02); return s.fine()
    return scolpisci_fine(f, (-3.4, -3.3, -1.95), (3.4, 3.35, 1.75), 0.046, triangoli=50000, luce=(0.05, 0.18, 0.50), spigolo=1.3)


def pennello():
    """Un pennello da scrittura, alto sei metri: la canna coi nodi, la ghiera di giada, la punta di setole gonfia d'inchiostro. L'origine a metà della canna; la punta in su (+y)."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z); s = Pezzi(); s.piu(np.maximum(r - 0.118 - 0.022 * np.exp(-(((y + 3.0) % 1.05 - 0.52) / 0.045) ** 2), np.maximum(-3.0 - y, y - 1.55)))
        s.piu(np.maximum(r - 0.180 - 0.020 * np.cos(y * 26), np.abs(y - 1.72) - 0.27), 0.01, 1); s.piu(anello(p, (0, -3.02, 0), 1, 0.09, 0.055), 0.01, 1); t = np.clip((y - 1.95) / 1.55, 0, 1); forma = 0.185 * (1 + 0.85 * np.sin(np.pi * np.clip(t * 1.25, 0, 1)) ** 1.2) * (1 - t ** 2.2) + 0.004
        s.piu(np.maximum((r - forma - 0.010 * np.cos(a * 22 + y * 2)) * 0.80, np.maximum(1.85 - y, y - 3.55)), 0.02, 2); return s.fine()
    return scolpisci_fine(f, (-0.55, -3.25, -0.55), (0.55, 3.70, 0.55), 0.030, triangoli=7000, luce=(0.03, 0.10, 0.25))


def lanterna():
    """Una lanterna di carta su stecche di bambù, coi due cerchi neri. L'origine è il gancio, in alto; alta due metri e mezzo."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); s = Pezzi(); t = np.clip((y + 1.42) / 1.02, -1, 1); prof = 0.52 + 0.46 * np.sqrt(np.maximum(1 - t * t, 0)); d = np.maximum((r - prof) * 0.8 - 0.026 * np.cos((y + 1.42) * 2 * np.pi / 0.17), np.abs(y + 1.42) - 0.99); s.piu(d)
        for h in (-0.42, -2.42):
            s.piu(np.maximum(np.abs(r - 0.50) - 0.085, np.abs(y - h) - 0.11) - 0.01, 0.01, 1)
        s.piu(np.hypot(np.hypot(x, y + 0.02) - 0.34, z) - 0.035, 0.01, 1); s.piu(np.maximum(r - 0.10 - 0.05 * np.clip(-2.5 - y, 0, 1), np.abs(y + 2.90) - 0.42) - 0.012 * np.cos(np.arctan2(x, z) * 9), 0.02, 2); return s.fine()
    return scolpisci_fine(f, (-1.10, -3.45, -1.10), (1.10, 0.45, 1.10), 0.034, triangoli=9000, luce=(0.03, 0.10, 0.28))


def tavoletta():
    """Una tavoletta col nome, di quelle che si mettono sulle tombe: la cima a punta con le due tacche, il foro e il cordino. Alta uno: ce ne vanno più di mille."""
    def f(p):
        x, y, z = p.T; ax = np.abs(x); s = Pezzi(); tacche = 0.028 * (np.abs(y + 0.155) < 0.013) + 0.028 * (np.abs(y + 0.215) < 0.013); s.piu(np.maximum(np.maximum(np.maximum(ax - 0.120 + tacche, (ax * 0.9 + y + 0.012) * 0.72), np.abs(z + 0.14 * x * x) - 0.018), -0.99 - y) - 0.005); s.meno(np.hypot(x, y + 0.095) - 0.022, 0.003); s.piu(np.hypot(np.hypot(x, y + 0.045) - 0.052, z) - 0.011, 0.0, 1); return s.fine()
    return scolpisci_fine(f, (-0.18, -1.05, -0.08), (0.18, 0.08, 0.08), 0.0115, triangoli=420, luce=(0.012, 0.03, 0.08))


def _manica_nanashi(via, largo, scende, seme):
    return _manica(via, largo, scende, 13, seme, 96, 60)


def nanashi_manica_1():
    return _manica_nanashi([(1.9, 4.35, 0.0), (4.3, 3.60, 0.8), (6.3, 3.40, 2.6), (7.6, 4.20, 4.9)], (0.62, 0.62, 0.62, 0.72), (0.62, 1.05, 2.60, 5.60), 0.3)


def nanashi_manica_2():
    return _manica_nanashi([(1.8, 4.55, -0.3), (4.4, 5.00, -0.3), (6.9, 6.50, 0.5), (8.8, 8.90, 1.2)], (0.58, 0.55, 0.55, 0.64), (0.58, 1.0, 2.40, 5.00), 1.9)


def nanashi_manica_3():
    return _manica_nanashi([(1.6, 3.85, 0.2), (3.7, 2.30, 1.0), (4.6, 0.70, 3.0), (3.5, -0.10, 5.6)], (0.58, 0.55, 0.55, 0.62), (0.58, 1.0, 2.20, 4.20), 3.1)


# ------------------------------------------------------------------ KOTOBA
def kotoba_campana():
    """La testa: una campana di bronzo alta quattordici metri. L'anello è un drago a due teste; le nervature, le borchie a file, e sull'orlo sedici bocche socchiuse: ci stanno le parole che gli hanno dato.
    L'origine è il centro dell'orlo."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z); s = Pezzi(); t = np.clip(y / 11.0, 0, 1)
        prof = 5.05 - 1.55 * t ** 1.4 + 1.55 * (1 - t) ** 7 - 3.6 * np.clip(t - 0.86, 0, 1) ** 1.6 * 6.0; prof = np.maximum(prof, 0.2); lob = 0.0; corpo = (r - prof) * 0.92
        s.piu(np.maximum(corpo, np.maximum(lob * 1.4 - y - 0.05, y - 11.0))); s.piu(ellissoide(p, (0, 10.6, 0), (2.9, 1.0, 2.9)), 0.6)
        for h, sp, fu in ((0.55, 0.26, 0.10), (3.55, 0.13, 0.12), (3.95, 0.07, 0.08), (7.05, 0.13, 0.10), (7.45, 0.07, 0.07), (9.55, 0.16, 0.12)):                                       # le fasce
            s.piu(np.hypot((r - prof - fu * 0.4) * 0.92, (y - h) * 0.9) - sp, 0.05, 0)
        for k in range(4):                                                                                                                                                         # le costole in croce
            w = np.abs(((a / (np.pi / 2) + 0.5 * 0 + k) % 1.0) - 0.5) if k == 0 else None
            if w is not None:
                s.piu(np.maximum(np.maximum(np.abs(corpo) - 0.13, w * r * np.pi / 2 - 0.34), np.maximum(3.7 - y, y - 9.4)), 0.05, 0)
        # le borchie: tre file per nove in ogni riquadro, fra le due fasce alte
        for fila, h in enumerate((7.95, 8.50, 9.05)):
            n = 36; c = np.round(a / (2 * np.pi / n)) * (2 * np.pi / n); pr = np.interp(h, np.linspace(0, 11, 60), 5.05 - 1.55 * np.linspace(0, 1, 60) ** 1.4 + 1.55 * (1 - np.linspace(0, 1, 60)) ** 7 - 3.6 * np.clip(np.linspace(0, 1, 60) - 0.86, 0, 1) ** 1.6 * 6.0)
            b = np.stack([np.sin(c) * pr, np.full(len(p), h), np.cos(c) * pr], 1); s.piu(np.linalg.norm(p - b, axis=1) - 0.190, 0.05, 1); s.piu(np.linalg.norm(p - b * V(1.032, 1, 1.032), axis=1) - 0.095, 0.03, 1)
        # le bocche: labbra vere, ognuna aperta a modo suo
        n = 12; k = np.floor(a / (2 * np.pi / n) + 0.5); c = k * (2 * np.pi / n); aperta = 0.16 + 0.50 * np.abs(np.sin(k * 2.17 + 0.9)); u = np.sin(a - c) * r; vv = y - 2.22 - 0.10 * np.sin(k * 1.7) - 0.16 * (u / 0.9) ** 2 * np.sign(np.sin(k * 3.1 + 0.4)); pz = (r - prof) * 0.92
        larga = 1.02 - 0.20 * aperta; lab = np.hypot(u / larga, vv / (aperta + 0.21)); cuore = 0.10 * np.exp(-(u / 0.13) ** 2) * (vv > 0); bordo = np.abs(lab - 0.90) * (aperta + 0.17) + cuore * 0.6
        s.piu(np.hypot(bordo, pz - 0.14 - 0.10 * (1 - np.clip(np.abs(u) / 1.0, 0, 1) ** 2)) - 0.290 * np.clip(1.10 - (u / 1.16) ** 2, 0.12, 1), 0.22, 0); s.meno(np.maximum((lab - 0.66) * aperta, -0.9 - pz), 0.05, 2)
        for lato in (-1, 1):                                                                                                                                                       # i denti davanti, in quelle spalancate
            s.piu(np.maximum(np.maximum(np.abs(u - lato * 0.17) - 0.145, np.abs(vv - aperta * 0.62) - 0.115), np.abs(pz + 0.06) - 0.10) + 9.0 * (aperta < 0.42), 0.03, 1)
        # l'anello: due draghi che si danno le spalle
        q = specchia(p); arco_ = curva([(0.0, 13.55, 0), (1.15, 13.30, 0), (1.95, 12.25, 0), (2.05, 11.20, 0), (2.70, 10.75, 0)], [0.50, 0.56, 0.60, 0.62, 0.56], 6); d = catena(q, *arco_, 0.0); sc = 0.045 * np.cos(q[:, 1] * 9) * np.cos(np.arctan2(z, q[:, 0] - 1.6) * 6); s.piu(d + sc, 0.10, 1)
        s.piu(ellissoide(q, (2.95, 10.85, 0), (0.92, 0.50, 0.55), giro(2, 18)), 0.18, 1); s.piu(ellissoide(q, (3.60, 10.72, 0), (0.45, 0.24, 0.36)), 0.12, 1); s.meno(np.maximum(np.abs(q[:, 1] - 10.52 + 0.10 * (q[:, 0] - 3.3)) - 0.075, np.abs(q[:, 0] - 3.55) - 0.55), 0.03)
        for zz in (0.42, -0.42):
            s.piu(catena(q, *curva([(2.65, 11.20, zz * 0.7), (2.35, 11.85, zz * 1.4), (1.95, 12.35, zz * 2.1), (2.10, 12.85, zz * 2.5)], [0.17, 0.14, 0.09, 0.02])), 0.05, 1); s.piu(np.linalg.norm(q - V(3.25, 11.13, zz * 0.8), axis=1) - 0.13, 0.02, 2)
        s.piu(ellissoide(p, (0, 13.95, 0), (0.62, 0.72, 0.62)), 0.12, 1)
        # vuota: dentro si vede il buio
        s.meno(np.maximum((r - prof + 0.62) * 0.92, y - 9.7), 0.12); s.d = consuma(s.d, p, 0.030, 0.9, 41, 0.035); return s.fine()
    return scolpisci_fine(f, (-7.2, -0.6, -7.2), (7.2, 15.1, 7.2), 0.098, triangoli=118000, luce=(0.12, 0.42, 1.1), spigolo=1.3)


def campanella():
    """Le campane piccole che gli girano attorno: alte due metri, col loro gancio. L'origine è il gancio."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x * 0.92, z * 1.20); a = np.arctan2(x, z); t = np.clip(-y / 2.0, 0, 1); s = Pezzi(); prof = 0.34 + 0.36 * t ** 0.8; bocca = -2.0 + 0.24 * (x / 0.75) ** 2 * 1.0; s.piu(np.maximum((r - prof) * 0.9, np.maximum(bocca - y, y + 0.36)))
        for h in (-0.55, -1.05, -1.62):
            s.piu(np.hypot((r - np.interp(h, [-2, 0], [0.70, 0.34])) * 0.9, y - h) - 0.040, 0.02, 1)
        for h in (-0.72, -0.90):
            c = np.round(a / (np.pi / 5)) * (np.pi / 5); pr = np.interp(h, [-2, 0], [0.70, 0.36]); s.piu(np.linalg.norm(p - np.stack([np.sin(c) * pr / 0.92, np.full(len(p), h), np.cos(c) * pr / 1.2], 1), axis=1) - 0.052, 0.01, 1)
        s.piu(np.hypot(np.hypot(x, y + 0.16) - 0.20, z) - 0.050, 0.03, 1); s.meno(np.maximum((r - prof + 0.09) * 0.9, y + 0.55), 0.02); return s.fine()
    return scolpisci_fine(f, (-0.95, -2.15, -0.75), (0.95, 0.12, 0.75), 0.030, triangoli=4200, luce=(0.03, 0.10, 0.25))


def kotoba_spalle():
    """Le spalle e il manto: una montagna che è una veste. Le pieghe sono pareti a picco, il cappuccio è un orlo di roccia attorno al vuoto dove dovrebbe esserci un collo. Alto quarantadue metri."""
    def f(p):
        x, y, z = p.T; a = np.arctan2(x, z); t = np.clip(y / 42.0, 0, 1); s = Pezzi(); k = rumore(p, 0.075, 3); k2 = rumore(p, 0.21, 7)
        rx = 25.0 - 7.0 * t + 1.5 * np.sin(t * 7) - 12.5 * liscio(0.80, 1.0, t); rz = 15.5 - 5.0 * t - 5.5 * liscio(0.80, 1.0, t); aa = a + 0.10 * (k - 0.5) + 0.05 * np.sin(y * 0.22)
        pi = np.abs(np.cos(aa * 10.5 + 0.7 * np.sin(aa * 3))) ** 0.70; fitte = np.abs(np.cos(aa * 27 + y * 0.05)) ** 0.8; am = 0.7 + 2.4 * (1 - t) ** 0.7
        corpo = ovale(p, (0, 0), rx, rz) - am * (pi - 0.62) - 0.42 * am * (fitte - 0.6) * 0.5; s.piu(np.maximum(corpo * 0.80, np.maximum(-3.0 - y, y - 39.5)))
        # le spalle: due contrafforti, con le falde
        q = specchia(p); s.piu(ellissoide(q, (11.5, 32.5, -0.3), (8.5, 6.0, 7.6)), 2.2)
        for i, (h, cx, r1, r2) in enumerate(((31.2, 13.0, 12.6, 9.6), (34.6, 11.4, 10.6, 8.6), (37.6, 9.2, 8.8, 7.4))):
            ro = np.hypot((q[:, 0] - cx) / r1, (z + 0.3) / r2); an = np.arctan2(z / r2, (q[:, 0] - cx) / r1); fuori = np.clip(np.cos(an), 0, 1); fal = y - (h + 2.0 - 3.4 * ro ** 1.6 + 5.2 * np.clip(ro - 0.55, 0, 1) ** 2 * 3.0 * fuori ** 4) - 0.55 * (np.abs(np.cos(an * 11)) ** 0.7 - 0.6) * ro
            s.piu(np.maximum(np.abs(fal) * 0.62 - 0.80, (ro - 1.0 + 0.05 * k2) * r2 * 0.75), 0.5, 0); s.piu(np.hypot((ro - 0.985 + 0.05 * k2) * r2 * 0.75, fal * 0.62) - 0.46, 0.15, 1)
        for h, r1, r2 in ((36.5, 13.0, 9.4), (39.3, 9.6, 7.4), (41.6, 7.3, 6.2)):                                                                                                  # il collo della veste, a giri
            w = ovale(p, (0, 0.3), r1, r2) + 0.35 * (np.abs(np.cos(a * 9 + h)) ** 0.7 - 0.6); s.piu(np.maximum(np.abs(w) * 0.8 - 0.85, np.abs(y - h + 0.10 * z) - 1.55 + 0.5 * k2), 0.6, 0); s.piu(np.hypot(w * 0.8 - 0.55, y - h + 0.10 * z - 1.45) - 0.30, 0.1, 1)
        # davanti la veste si apre: dentro c'è la notte
        ap = np.abs(x) - 0.8 - 5.2 * (1 - t) ** 1.2 - 0.9 * k2; s.meno(np.maximum(np.maximum(ap * 0.8, 1.5 - z), y - 35.5), 0.7, 2); s.meno(np.maximum(ovale(p, (0, 0.3), 5.6, 4.6) * 0.85, 34.0 - y), 0.8, 2)
        s.d = consuma(s.d, p, 0.34, 0.16, 51, 0.42); s.d = consuma(s.d, p, 0.10, 0.55, 53, 0.10); return s.fine()
    return scolpisci_fine(f, (-30.5, -3.5, -20.5), (30.5, 46.0, 20.5), 0.34, triangoli=120000, luce=(0.5, 1.8, 5.0), largo=0.6)


def kotoba_mano(posa):
    """Le mani di Kotoba, in pietra: sedici metri dal polso alle punte (la forma è alta uno e nove: la ingrandisce Godot). Gli anelli sono promesse."""
    def f(p):
        s = _mano(p, posa, 1.16, 1.02, 0.0, True); x, y, z = p.T
        for zz, sp in ((-0.62, 0.060), (-0.80, 0.036), (-0.93, 0.060)):
            s.piu(np.hypot(np.hypot(x, (y + 0.03) * 1.28) - 0.275, z - zz) - sp, 0.01, 1)
        k = 1.0; s.d = consuma(s.d, p * k, 0.006, 4.0, 91, 0.006); s.d = consuma(s.d, p, 0.0022, 15.0, 93, 0.0)
        cr = np.abs(y * 0.75 + 0.55 * x + 0.35 * z - 0.05 + 0.16 * (rumore(p, 3.5, 95) - 0.5)); s.meno(cr * 0.8 - 0.010 * liscio(0.42, 0.60, rumore(p, 2.2, 96)), 0.012); return s.fine()
    return scolpisci_fine(f, (-1.35, -0.75, -1.60), (1.05, 1.60, 2.10), 0.0185, triangoli=60000, luce=(0.025, 0.08, 0.22), spigolo=1.3)


def kotoba_manica_tace():
    """La manica destra di Kotoba: esce dalla spalla, gira davanti al petto e risale fino al polso alzato."""
    return _manica([(-15.0, 33.0, 3.0), (-20.0, 24.5, 10.0), (-10.5, 21.0, 18.0), (-1.5, 35.0, 15.6)], (5.0, 4.6, 3.6, 3.3), (5.0, 7.0, 9.0, 9.5), 8, 0.4, 130, 190, 0.36)


def kotoba_manica_chiede():
    """La sinistra: dalla spalla in giù e in avanti, fino alla mano che chiede il conto."""
    return _manica([(15.0, 33.0, 3.0), (22.0, 23.0, 9.0), (20.5, 14.0, 17.0), (12.6, 13.2, 25.0)], (5.0, 4.8, 3.9, 3.5), (5.0, 7.5, 9.5, 10.0), 9, 1.7, 130, 190, 0.36)


def corda_sacra():
    """La corda di paglia che si lega attorno a ciò che non è più una cosa qualunque: tre capi ritorti, e i mazzi che pendono. Nelle misure della campana, dove va."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z); s = Pezzi(); y0 = 3.95 - 0.30 * np.abs(np.sin(a * 2)); grossa = 0.78 + 0.30 * np.abs(np.cos(a * 0.5)) ** 3
        for j in range(3):
            g = a * 15 + j * 2 * np.pi / 3; s.piu((np.hypot(r - 5.15 - 0.36 * grossa * np.cos(g), y - y0 - 0.36 * grossa * np.sin(g)) - 0.42 * grossa) * 0.80 - 0.018 * np.cos(a * 190 + g * 2 + r * 30), 0.03)
        for i in range(6):
            b = np.pi / 6 + i * np.pi / 3; q = p - V(np.sin(b) * 5.60, 3.55, np.cos(b) * 5.60); t = np.clip(-q[:, 1] / 2.3, 0, 1); rr = np.hypot(q[:, 0], q[:, 2]); an = np.arctan2(q[:, 0], q[:, 2]); s.piu(np.maximum(rr - 0.20 - 0.34 * t ** 0.7 - 0.030 * np.cos(an * 13), np.abs(q[:, 1] + 1.15) - 1.15 - 0.05 * np.cos(an * 9)) * 0.85, 0.06); s.piu(np.hypot(rr - 0.27, q[:, 1] + 0.26) - 0.075, 0.01, 1)
        return s.fine()
    return scolpisci_fine(f, (-6.6, 0.9, -6.6), (6.6, 5.4, 6.6), 0.074, triangoli=46000, luce=(0.08, 0.25, 0.6), spigolo=1.3)


def portale():
    """Il portale dietro a Kotoba: di quelli davanti ai santuari, alto ottantasei metri. La trave in cima è spezzata da una parte; ai piedi, due zoccoli di pietra. Dentro ci sta l'eclissi."""
    def f(p):
        x, y, z = p.T; q = specchia(p); s = Pezzi(); k = rumore(p, 0.10, 5); pend = 36.0 - 0.035 * y; ro = np.hypot(q[:, 0] - pend, z); s.piu(np.maximum(ro - 3.5 + 0.010 * y - 0.18 * np.cos(np.arctan2(q[:, 0] - pend, z) * 7), np.maximum(-3 - y, y - 74.0)))
        s.piu(np.maximum(ro - 5.0 - 0.5 * np.clip(6 - y, 0, 1), np.maximum(-3 - y, y - 6.5)) , 0.4, 2)
        for h in (17.0, 39.0, 57.0):
            s.piu(np.hypot(ro - 3.45 + 0.010 * h, y - h) - 0.55, 0.1, 1)
        s.piu(scatola(p, (0, 60.0, 0), (45.0, 2.5, 1.9), 0.4), 0.2)                                                                                                               # la trave bassa, coi cunei
        s.piu(scatola(q, (33.9, 63.2, 0), (3.6, 1.1, 2.6), 0.3), 0.2)
        su = 0.0021 * x * x; for_ = np.abs(x) - 52.5 - 0.35 * (y - 76); s.piu(np.maximum(np.maximum(np.abs(y - 75.6 - su) - 2.1, np.abs(z) - 2.6), for_), 0.3); s.piu(np.maximum(np.maximum(np.abs(y - 79.6 - su * 1.18) - 2.0 + 0.45 * np.abs(z), np.abs(z) - 4.2), np.abs(x) - 56.0 - 0.35 * (y - 79)), 0.3, 2)
        s.piu(scatola(p, (0, 67.6, 0), (3.1, 5.8, 1.5), 0.3), 0.2); s.piu(np.maximum(np.abs(scatola(p, (0, 67.8, 1.6), (4.2, 5.2, 0.6), 0.3)) - 0.5, z - 3.0), 0.1, 1)               # la targa in mezzo: non c'è scritto niente
        s.meno((43.0 - x) * 0.72 + (77.0 - y) * 0.30 + 7.0 * (rumore(p, 0.16, 9) - 0.5) + 99.0 * (y < 71.0), 0.3)
        s.d = consuma(s.d, p, 0.40, 0.14, 61, 0.55); s.d = consuma(s.d, p, 0.12, 0.6, 63, 0.10); return s.fine()
    return scolpisci_fine(f, (-60, -3.6, -7.0), (60, 90.5, 7.0), 0.52, triangoli=44000, luce=(0.8, 2.6, 7.0), largo=0.8)


FORME = {
    **{"maschera_" + u: (lambda u=u: maschera(u)) for u in ("okina", "hannya", "fanciulla", "tengu", "spettro")},
    "omote_elmo": omote_elmo, "omote_busto": omote_busto, "omote_veste": omote_veste, "omote_manica": omote_manica, "omote_manica_su": omote_manica_su,
    "mano_regge": lambda: mano("regge", ditali=0.62), "mano_aperta": lambda: mano("aperta"), "mano_pennello": lambda: mano("pennello"),
    "nanashi_busto": nanashi_busto, "nanashi_chioma": nanashi_chioma, "nanashi_manica_1": nanashi_manica_1, "nanashi_manica_2": nanashi_manica_2, "nanashi_manica_3": nanashi_manica_3, "pennello": pennello, "lanterna": lanterna, "tavoletta": tavoletta,
    "kotoba_campana": kotoba_campana, "campanella": campanella, "corda_sacra": corda_sacra, "portale": portale, "kotoba_spalle": kotoba_spalle, "kotoba_manica_tace": kotoba_manica_tace, "kotoba_manica_chiede": kotoba_manica_chiede,
    "kotoba_mano_chiede": lambda: kotoba_mano("aperta"), "kotoba_mano_tace": lambda: kotoba_mano("silenzio"),
}


# ------------------------------------------------------------------ il lavoro
def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--viste", default="0:4,38:8,180:8"); a.add_argument("--lato", type=int, default=520); a.add_argument("--tieni", default=""); a.add_argument("--rifai", default=""); a.add_argument("--insieme", type=int, default=5)
    a.add_argument("--una", default="", help=argparse.SUPPRESS); o = a.parse_args(); tieni = o.tieni or os.path.join(os.path.expanduser("~"), ".cache", "regni", "esattori"); os.makedirs(tieni, exist_ok=True)
    if o.una:
        t0 = time.time(); forma = FORME[o.una](); pickle.dump(forma, open(os.path.join(tieni, o.una + ".pkl"), "wb"))
        p = forma[0]; print("%-17s %6d vertici %6d triangoli  da %s a %s  %4.0f s" % (o.una, len(p), len(forma[3]), np.round(p.min(0), 2).tolist(), np.round(p.max(0), 2).tolist(), time.time() - t0), flush=True)
        if o.foto:
            foto(o.foto, o.una, forma, lato=o.lato, viste=tuple(tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")))
        return
    nomi = [n for n in o.solo.split(",") if n] or list(FORME); rifai = o.rifai.split(",") if o.rifai else []; da_fare = [n for n in nomi if o.solo or n in rifai or "tutto" in rifai or not os.path.exists(os.path.join(tieni, n + ".pkl"))]; vivi = []; male = 0
    while da_fare or vivi:
        while da_fare and len(vivi) < o.insieme:
            n = da_fare.pop(0); vivi.append(subprocess.Popen([sys.executable, os.path.abspath(__file__), "--una", n, "--tieni", tieni] + (["--foto", o.foto, "--viste=" + o.viste, "--lato", str(o.lato)] if o.foto else [])))
        for v in list(vivi):
            if v.poll() is not None:
                vivi.remove(v); male += v.returncode != 0
        time.sleep(0.2)
    if male:
        sys.exit("forme non riuscite: %d" % male)
    if o.solo:
        return
    forme = {n: pickle.load(open(os.path.join(tieni, n + ".pkl"), "rb")) for n in FORME}; scrivi_glb(USCITA, forme); print("scritto", os.path.normpath(USCITA), os.path.getsize(USCITA) // 1024, "KB,", sum(len(x[3]) for x in forme.values()), "triangoli")


if __name__ == "__main__":
    main()
