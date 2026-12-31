#!/usr/bin/env python3
"""Il Giardino della Fonte Lunare (Blocco 36), le cose posate e piantate: godot/modelli/luogo_giardino.glb. Il lastricato a onde (come se la luna ci fosse caduta dentro), i fiori viola che si girano verso l'acqua come
girasoli, e il modo in cui la gente di qui prende l'acqua: col secchio capovolto. Quello di pietra (la vasca, le lune, i glicini, i conigli) sta in luogo_fonte.py; l'acqua è negli shader (fonte_luna, fonte_filo).

    python3 tools/effetti/luogo_giardino.py [--solo giardino_fiore_a --foto CARTELLA --viste=0:6 --ore gn] [--dentro]      # poi tools/banco/importa.sh

Attrezzi e materie sono quelli di borgo.py; metri veri, y in alto. Le stoffe qui sono petali: le tinte le dà lo script (`giardino_fiori`). I fiori guardano verso +z.
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (CARBONE, FERRO, FOGLIA, LEGNO, ORO, PAGLIA, PIETRA, STOFFA, TAVOLA, Mucchio, al_vento, annota, corda, griglia, letto, penna, principale, selci, telo, tono, tornito, tronco)  # noqa: E402
from luogo_fuoco import sasso  # noqa: E402
from scolpisci import V  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "../../godot/modelli/luogo_giardino.glb")
DATI = os.path.join(QUI, "../../godot/dati/luogo_giardino.json")
PILASTRI = [(12.5 * np.sin(np.radians(g)), -12.5 * np.cos(np.radians(g))) for g in (-60, -36, -12, 12, 36, 60)]           # shared/luoghi.js
AIUOLE = [(-6.5, 5.0), (6.5, 5.0), (-8.0, -3.5), (8.0, -3.5)]


def piazza():
    """Il lastricato: anelli attorno alla vasca, come quando nell'acqua ferma cade un sasso grosso. Ogni quattro ce n'è uno stretto e chiaro che sporge: la cresta dell'onda; fra una cresta e l'altra le pietre scendono e si
    fanno scure. Verso il prato se ne perdono sempre di più."""
    M = Mucchio(); rng = np.random.default_rng(760); con, alti, toni = [], [], []; r, k = 2.44, 0; buchi = [(x, z, 1.84) for x, z in AIUOLE] + [(x, z, 0.92) for x, z in PILASTRI] + [(4.5, 13.0, 0.60), (-4.5, 13.0, 0.60)]
    while r < 14.9:
        fase = k % 4; cresta = fase == 0; w = (0.25, 0.60, 0.74, 0.60)[fase] * (0.88 + 0.014 * r); n = max(8, int(2 * np.pi * (r + w / 2) / (0.62 if cresta else rng.uniform(0.88, 1.12)))); tagli = (np.arange(n) + rng.uniform(-0.15, 0.15, n) + rng.random()) * 2 * np.pi / n; forza = 1 - 0.55 * liscio(3, 13, np.array([r]))[0]
        for j in range(n):
            a, b = tagli[j], tagli[(j + 1) % n] + (2 * np.pi if j == n - 1 else 0); f = 0.016 + 0.006 * rng.random(); m_ = max(2, int((b - a) * (r + w) / 0.46) + 1); t = np.linspace(a + f / (r + w), b - f / (r + w), m_); est = np.stack([np.sin(t), np.cos(t)], 1) * (r + w - f + rng.uniform(-0.012, 0.012, m_))[:, None]
            t2 = t[::-1]; inn = np.stack([np.sin(t2), np.cos(t2)], 1) * (r + f + rng.uniform(-0.012, 0.012, m_))[:, None]; P = np.concatenate([est, inn]); c = P.mean(0)
            if rng.random() < 0.012 + 0.85 * liscio(12.9, 15.2, np.array([np.linalg.norm(c)]))[0]: continue
            fuori = True
            for bx, bz, br in buchi:                                                     # attorno alle aiuole e ai pilastri le pietre sono tagliate a misura
                d = np.linalg.norm(P - V(bx, bz), axis=1)
                if d.min() < br:
                    if np.linalg.norm(c - V(bx, bz)) < br + 0.06: fuori = False; break
                    q = P - V(bx, bz); P = V(bx, bz) + q * np.maximum(1.0, (br + 0.02) / np.maximum(d, 1e-6))[:, None]
            if not fuori or np.linalg.norm(P.max(0) - P.min(0)) < 0.20: continue
            con.append(P); alti.append(((0.092 if cresta else (0.056, 0.030, 0.050)[fase - 1]) * (forza if cresta else 1.0) + 0.008 * rng.random() + (0.018 if cresta else 0.0)) * (1.0 - 0.55 * liscio(10.5, 14.0, np.linalg.norm(P.mean(0)))));      # le ultime affondano nell'erba
            toni.append(tono(1 if cresta else (int(rng.choice([2, 2, 3])) if fase == 2 else int(rng.choice([0, 0, 3, 4])))))
        r += w; k += 1
    # la venatura nel file arriva a dodici metri dal mezzo: qui se ne fa quindici, e ogni pietra la legge spostata di sedici (il letto, che è uno solo, più larga)
    q = selci(con, alti, toni, 761, 0.032); i = 0
    for c in con: q.uv[i:i + 2 * len(c) + 1] -= 16 * np.round(c.mean(0) / 16); i += 2 * len(c) + 1
    terra = letto(np.linspace(1.9, 15.6, 17), lambda x, z: 0.012 - 0.12 * liscio(10.6, 12.2, np.hypot(x, z) + 0.7 * np.sin(np.arctan2(x, z) * 7)) + 0.010 * (rumore(np.stack([x.ravel(), 0 * x.ravel(), z.ravel()], 1), 0.8, 762).reshape(x.shape) - 0.5), giri=56); terra.uv = (terra.uv - V(0, borgo.SELCIATO)) * 0.60 + V(0, borgo.SELCIATO); M += q; M += terra
    print("   pietre:", len(con)); return M.finisci(0.18, parla="piazza", lungo=3.0)


# ------------------------------------------------------------------ i fiori
def petalo(lungo, largo, colma, arriccia, tinta, seme):
    """Un petalo disteso verso +z, il dritto in su: stretto alla base, tondo in punta, con la piega in mezzo."""
    t = np.linspace(0, 1, 4)[:, None]; u = np.linspace(-1, 1, 3)[None]; la = largo * 0.5 * np.array([0.34, 0.92, 1.0, 0.30])[:, None]; Y = colma * np.sin(np.pi * np.clip(t * 0.9, 0, 1)) - 0.22 * largo * (1 - np.abs(u)) * (1 - 0.5 * t) + arriccia * t ** 2
    return telo(np.stack([np.broadcast_to(u, (4, 3)) * la, np.broadcast_to(Y, (4, 3)), np.broadcast_to(lungo * t * (1 - 0.10 * np.abs(u) * t), (4, 3))], -1), seme, 0.003, STOFFA, tinta)


def fiore(quale):
    """Un fiore della Fonte: lo stelo che si incurva per guardare l'acqua, due foglie lunghe, la corolla larga come una mano aperta, viola fuori e chiara dentro, coi pistilli d'oro. Il `c` è ancora mezzo chiuso."""
    seme = 780 + 20 * quale; rng = np.random.default_rng(seme); M = Mucchio(); h = (0.78, 0.60, 0.50)[quale]; su = (32.0, 40.0, 58.0)[quale]; P = [(0, -0.04, -0.03), (0.015, h * 0.45, -0.07), (0.005, h * 0.86, -0.035), (0, h, 0.035)]
    M += tronco(P, [0.014, 0.011, 0.010, 0.012], seme, 4, 0.22, 0.0, ("niente", "niente"), 0.0, FOGLIA).copia(a=0.18)
    for l in (-1, 1):
        q = penna(h * rng.uniform(0.62, 0.80), 0.115, seme + 3 + l, 5, 0.004, 0.22, 0.42, 0.30, (0, 0.2), 0.0, 0.006, 0.0, FOGLIA, (0.12, 0.42), 0.10, 0.02 * l, True, 1); M += q.posa((0, h * 0.06, -0.04), (-58, 62 * l + rng.uniform(-18, 18), 0))
    c = V(0, h + 0.006, 0.045); base = rng.uniform(0, 40); n1, n2, s = ((10, 7, 0.150), (9, 6, 0.128), (6, 5, 0.120))[quale]; apre = (8, 14, 52)[quale]
    for k in range(n1):                                                                   # il giro di fuori: indaco e viola
        p = petalo(s * rng.uniform(0.94, 1.08), s * 0.56, 0.020, -0.012, (1.0, 0.75)[k % 2] if quale != 1 else (0.75, 0.25)[k % 2], seme + 30 + k); M += p.posa((0, 0, 0), (-apre + rng.uniform(-4, 4), 0, 0)).posa((0, 0, 0), (0, 360 * k / n1 + base + rng.uniform(-4, 4), 0)).posa((0, 0, 0), (90 - su, 0, 0)).posa(c)
    for k in range(n2):                                                                   # quello di dentro: più corto, più chiaro
        p = petalo(s * 0.66, s * 0.42, 0.018, 0.004, 0.0 if quale != 1 else 0.5, seme + 50 + k); M += p.posa((0, 0, 0), (-apre - 24 + rng.uniform(-5, 5), 0, 0)).posa((0, 0.006, 0), (0, 360 * (k + 0.5) / n2 + base, 0)).posa((0, 0, 0), (90 - su, 0, 0)).posa(c)
    if quale < 2:
        M += tornito([(0.0, 0.0), (0.030, 0.004), (0.034, 0.018), (0.022, 0.030), (0.0, 0.034)], 7, seme + 70, ORO, 0.4, 0.02).posa((0, 0, 0), (90 - su, 0, 0)).posa(c)
    return M.finisci(0.02, parla="fiore", lungo=1.0)


# ------------------------------------------------------------------ l'acqua si prende col secchio capovolto
def secchio(seme, alto=0.40, r0=0.150, r1=0.200, a=0.35):
    """Un secchio a doghe, in piedi, la bocca in su: il fondo nell'origine. Due cerchi di ferro, l'interno buio."""
    M = Mucchio(); on = lambda g, y: -0.005 * (np.abs(np.mod(g / (2 * np.pi) * 13, 1) - 0.5) > 0.44)
    M += tornito([(0.0, 0.006), (r0, 0.0), (r0 + (r1 - r0) * 0.5, alto * 0.5), (r1, alto), (r1 - 0.020, alto + 0.002), (r0 - 0.012, 0.035), (0.0, 0.030)], 26, seme, TAVOLA, [a, a, a, a, a, 0.8, 0.9], 0.010, onda=on)
    for y in (0.10, 0.74): R = r0 + (r1 - r0) * y; M += tornito([(R + 0.002, alto * y - 0.016), (R + 0.010, alto * y - 0.014), (R + 0.011, alto * y + 0.014), (R + 0.004, alto * y + 0.016)], 18, seme + 3, FERRO, 0.5, 0.006)
    return M


def treppiede():
    """Tre pali legati in cima; ne pende un secchio capovolto, la bocca in giù, sopra una pozza chiusa da sassi: l'acqua sale e lo riempie. Di fianco quello già pieno: il coperchio legato e un sasso sopra, sennò se ne va.
    Annotati (`fiamme`): la pozza, la bocca del secchio appeso, e le fessure del coperchio."""
    M = Mucchio(); rng = np.random.default_rng(840); cima = V(0.02, 2.28, 0.0)
    for k, (g, l) in enumerate(((0.4, 0.98), (2.55, 1.02), (4.55, 0.95))):
        d = V(np.sin(g), 0, np.cos(g)); M += tronco([d * l + V(0, -0.12, 0), d * l * 0.52 + V(0, 1.05, 0) + V(0.02, 0, 0.01), cima + V(0, 0.02 + 0.03 * k, 0), cima - d * 0.20 + V(0, 0.40 + 0.05 * k, 0)], [0.048, 0.042, 0.036, 0.028], 841 + k, 7, 0.30, 0.10, ("niente", "taglio"))
    for k in range(4): t = np.linspace(0, 2 * np.pi, 13); M += corda(np.stack([0.088 * np.cos(t), 0.03 * np.sin(t + k) - 0.05 + 0.030 * k, 0.088 * np.sin(t)], 1) + cima, 0.013, 845 + k, 5, 0.12, PAGLIA, 0.35)
    q = secchio(850)
    for x in q.pezzi: M += x.posa((0, 0, 0), (180, 20, 3)).posa((0.0, 1.62, 0.0))
    for l in (-1, 1): M += corda([cima + V(0.02 * l, -0.05, 0), V(0.075 * l, 1.86, 0.02 * l), V(0.145 * l, 1.64, 0.01)], 0.010, 856 + l, 5, 0.12, PAGLIA, 0.30)
    t = np.linspace(0, 2 * np.pi, 15); M += corda(np.stack([0.153 * np.cos(t), np.full(15, 1.605), 0.153 * np.sin(t)], 1), 0.011, 859, 5, 0.12, PAGLIA, 0.30)
    for k in range(9):                                                                    # il giro di sassi attorno alla pozza
        g = 2 * np.pi * k / 9 + rng.uniform(-0.15, 0.15); s = rng.uniform(0.10, 0.145); M += sasso(s, s * rng.uniform(1.1, 1.5), 860 + k, float(rng.uniform(0.2, 0.7))).posa((np.sin(g) * 0.42, -0.04, np.cos(g) * 0.42), (0, np.degrees(g), 0))
    ra = np.linspace(0, 0.40, 5); g = np.linspace(0, 2 * np.pi, 19); R, G = np.meshgrid(ra, g, indexing="ij"); W = np.stack([R * np.sin(G), 0.005 + 0.10 * (R / 0.40) ** 2 - 0.02, R * np.cos(G)], -1); W[:, -1] = W[:, 0]; M += griglia(W, m=CARBONE, a=0.0, s=0.4).orienta(V(0, 1, 0))
    # il secchio pieno, col coperchio e il sasso; il mestolo di traverso
    pieno = V(0.98, 0.0, 0.62); q = secchio(880, 0.42, 0.165, 0.215, 0.20)
    for x in q.pezzi: M += x.posa((0, 0, 0), (0, 50, 0)).posa(pieno)
    for k in range(4): M += borgo.asse((0.052, 0.012, (0.170, 0.222, 0.222, 0.165)[k]), 890 + k, 0.004, 0.006, TAVOLA, 0.30 + 0.1 * (k % 2)).posa((-0.162 + 0.108 * k, 0.442, 0.0)).posa((0, 0, 0), (0, 24, 0)).posa(pieno)
    M += borgo.asse((0.20, 0.012, 0.030), 895, 0.004, 0.006, TAVOLA, 0.5).posa((0, 0.465, 0.02), (0, 24, 0)).posa(pieno); M += sasso(0.110, 0.15, 896, 0.4).posa(pieno + V(0.01, 0.468, 0.01), (6, 40, 4))
    for g in (0.35, 1.95): d = V(np.sin(g), 0, np.cos(g)); M += corda([pieno - d * 0.205 + V(0, 0.06, 0), pieno - d * 0.238 + V(0, 0.40, 0), pieno - d * 0.12 + V(0, 0.500, 0), pieno + V(0, 0.625, 0), pieno + d * 0.12 + V(0, 0.500, 0), pieno + d * 0.238 + V(0, 0.40, 0), pieno + d * 0.205 + V(0, 0.06, 0)], 0.011, 898 + int(g), 5, 0.12, PAGLIA, 0.35)
    M += tronco([(-0.400, 1.30, 0.015), (-0.415, 1.05, 0.030), (-0.425, 0.86, 0.035)], [0.013, 0.012, 0.015], 902, 5, 0.2, 0.05, ("taglio", "niente")); M += tornito([(0.018, 0.0), (0.052, 0.018), (0.062, 0.055), (0.054, 0.056), (0.0, 0.022)], 10, 903, TAVOLA, [0.3, 0.3, 0.3, 0.7, 0.9], 0.02).posa((-0.425, 0.80, 0.045), (20, 0, 8)); M += corda([(-0.402, 1.28, 0.016), (-0.385, 1.375, -0.005), (-0.345, 1.415, -0.055), (-0.340, 1.40, -0.110), (-0.395, 1.33, -0.060)], 0.006, 904, 4, 0.10, PAGLIA, 0.4)
    annota("fiamme", "giardino_treppiede", (0, 0.05, 0), (0.0, 1.23, 0.0), tuple(pieno + V(0.20, 0.44, 0.06)), tuple(pieno + V(-0.12, 0.44, 0.17))); return M.finisci(0.035, parla="treppiede", lungo=2.5)


FORME = {"giardino_piazza": piazza, **{"giardino_fiore_%s" % "abc"[i]: (lambda i=i: fiore(i)) for i in range(3)}, "giardino_treppiede": treppiede}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
