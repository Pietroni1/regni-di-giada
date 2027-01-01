#!/usr/bin/env python3
"""Le forme grandi delle tecniche, scolpite: le mani del Monaco, le spade e i pugnali di luce, le ali, i petali, la lancia.

Ogni forma è una somma di volumi morbidi (capsule, ellissoidi, anelli) che si fondono dove si toccano: niente scatole, niente facce interne che si vedono in
trasparenza. Da qui escono una superficie liscia, le sue normali e, nei colori dei vertici: R = quanta luce arriva nelle pieghe, G = 0 dove c'è una gemma o un
grano, A = dove la forma si perde nel nulla (il polso, il codolo).

    python3 tools/effetti/scolpisci.py                       scrive godot/modelli/forme_luce.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/scolpisci.py --foto cartella       anche un foglio di anteprima per ogni forma
    python3 tools/effetti/scolpisci.py --solo pugno,palmo --foto cartella     soltanto l'anteprima di quelle

Solo numpy (e PIL per l'anteprima). Assi come nel gioco: vedi ogni forma.
"""
import argparse, json, os, struct, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "forme_luce.glb")
V = lambda *a: np.array(a, dtype=np.float64)


# ------------------------------------------------------------------ volumi
def fondi(a, b, k):
    """Unione morbida: k = quanto si raccordano (metri)."""
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def togli(a, b, k):
    """Toglie b da a, con lo spigolo smussato."""
    return -fondi(-a, b, k)


def capsula(p, a, b, ra, rb, schiaccia=None):
    """Da a a b, raggio che passa da ra a rb. schiaccia = (sx, sy, sz): >1 appiattisce lungo quell'asse."""
    if schiaccia is not None:
        s = V(*schiaccia)
        p, a, b = p * s, a * s, b * s
    ab = b - a
    t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
    return np.linalg.norm(p - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t)


def catena(p, punti, raggi, k=0.0, schiaccia=None):
    d = None
    for i in range(len(punti) - 1):
        q = capsula(p, V(*punti[i]), V(*punti[i + 1]), raggi[i], raggi[i + 1], schiaccia)
        d = q if d is None else fondi(d, q, k)
    return d


def curva(punti, raggi, n=4):
    """Punti e raggi infittiti lungo una curva dolce che passa per tutti (per corna, becchi, guardie)."""
    q = np.array([list(a) + [r] for a, r in zip(punti, raggi)], dtype=np.float64)
    q = np.vstack([2 * q[0] - q[1], q, 2 * q[-1] - q[-2]])
    esce = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.linspace(0, 1, n, endpoint=False):
            esce.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    esce.append(q[-2])
    esce = np.array(esce)
    return [tuple(x) for x in esce[:, :3]], list(np.maximum(esce[:, 3], min(raggi)))


def ellissoide(p, c, r, gira=None):
    q = p - V(*c)
    if gira is not None:
        q = q @ gira
    r = V(*r)
    k0 = np.linalg.norm(q / r, axis=1)
    k1 = np.maximum(np.linalg.norm(q / (r * r), axis=1), 1e-9)
    return k0 * (k0 - 1.0) / k1


def scatola(p, c, mezzo, tondo, gira=None):
    q = p - V(*c)
    if gira is not None:
        q = q @ gira
    q = np.abs(q) - (V(*mezzo) - tondo)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - tondo


def anello(p, c, asse, r, sp):
    """Ciambella attorno a un asse (0 = x, 1 = y, 2 = z)."""
    q = p - V(*c)
    alto = q[:, asse]
    altri = [i for i in range(3) if i != asse]
    return np.hypot(np.hypot(q[:, altri[0]], q[:, altri[1]]) - r, alto) - sp


def giro(asse, gradi):
    a = np.radians(gradi); c, s = np.cos(a), np.sin(a)
    return {0: np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), 1: np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), 2: np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[asse]


# ------------------------------------------------------------------ dalla formula alla superficie
def superficie(f, mn, mx, passo):
    """Reti di superficie: un vertice per ogni cella attraversata, poi portato proprio sulla superficie."""
    mn, mx = V(*mn), V(*mx)
    n = np.ceil((mx - mn) / passo).astype(int) + 1
    assi = [mn[i] + passo * np.arange(n[i]) for i in range(3)]
    gx, gy, gz = np.meshgrid(*assi, indexing="ij")
    d = f(np.stack([gx.ravel(), gy.ravel(), gz.ravel()], 1))[0].reshape(n)
    s = d < 0
    ang = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    t = lambda a, o: a[o[0]:n[0] - 1 + o[0], o[1]:n[1] - 1 + o[1], o[2]:n[2] - 1 + o[2]]
    quanti = sum(t(s, o).astype(np.int8) for o in ang)
    mista = (quanti > 0) & (quanti < 8)
    if mista[0].any() or mista[-1].any() or mista[:, 0].any() or mista[:, -1].any() or mista[:, :, 0].any() or mista[:, :, -1].any():
        print("  attenzione: la forma tocca il bordo della griglia", file=sys.stderr)
    celle = np.argwhere(mista)
    quale = -np.ones(mista.shape, dtype=np.int64)
    quale[mista] = np.arange(len(celle))
    pos = np.zeros((len(celle), 3)); peso = np.zeros(len(celle))
    for a in ang:
        for asse in range(3):
            if a[asse] == 1:
                continue
            b = list(a); b[asse] = 1; b = tuple(b)
            da, db = t(d, a)[mista], t(d, b)[mista]
            taglia = (da < 0) != (db < 0)
            u = np.where(taglia, da / np.where(taglia, da - db, 1.0), 0.0)
            q = np.array(a, float) + u[:, None] * (np.array(b, float) - np.array(a, float))
            pos += q * taglia[:, None]; peso += taglia
    p = mn + passo * (celle + pos / peso[:, None])
    e = passo * 0.35
    def grad(q):
        g = np.stack([f(q + e * np.eye(3)[i])[0] - f(q - e * np.eye(3)[i])[0] for i in range(3)], 1) / (2 * e)
        return g
    casa = p.copy()
    for _ in range(3):
        g = grad(p); dd = f(p)[0]
        p = p - (dd / np.maximum((g * g).sum(1), 0.05))[:, None] * g
        p = casa + np.clip(p - casa, -passo * 0.6, passo * 0.6)
    g = grad(p)
    nn = g / np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]
    facce = []
    for asse in range(3):
        u, w = [(1, 2), (2, 0), (0, 1)][asse]
        a = [slice(None)] * 3; b = [slice(None)] * 3
        a[asse] = slice(0, n[asse] - 1); b[asse] = slice(1, n[asse])
        cambia = s[tuple(a)] != s[tuple(b)]
        for ii in np.argwhere(cambia):
            i = ii.copy()
            if i[u] == 0 or i[w] == 0 or i[u] >= n[u] - 1 or i[w] >= n[w] - 1:
                continue
            c = []
            for du, dw in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
                j = i.copy(); j[u] += du; j[w] += dw
                c.append(quale[tuple(j)])
            if min(c) < 0:
                continue
            fuori = s[tuple(i)]
            c = c if fuori else c[::-1]
            # la diagonale più corta: niente triangoli lunghi
            if np.linalg.norm(p[c[0]] - p[c[2]]) <= np.linalg.norm(p[c[1]] - p[c[3]]):
                facce += [(c[0], c[1], c[2]), (c[0], c[2], c[3])]
            else:
                facce += [(c[1], c[2], c[3]), (c[1], c[3], c[0])]
    facce = np.array(facce, dtype=np.int64)
    # verso delle facce (Godot e glTF: antiorario): lo dà la griglia, uguale per tutte; le normali dicono solo se sono tutte da girare. Deciderlo faccia per
    # faccia lasciava dei buchi: nelle fessure le normali si contraddicono, e la faccia girata al contrario non si disegna
    fn = np.cross(p[facce[:, 1]] - p[facce[:, 0]], p[facce[:, 2]] - p[facce[:, 0]])
    if ((fn * nn[facce].mean(1)).sum(1) < 0).mean() > 0.5:
        facce = facce[:, ::-1].copy()
    # le pieghe: quanto spazio libero c'è davanti alla superficie
    luce = np.zeros(len(p)); tot = 0.0
    for h, w in ((2.0, 0.45), (4.0, 0.33), (8.0, 0.22)):
        luce += w * np.clip(f(p + nn * passo * h)[0] / (passo * h), 0, 1); tot += w
    extra = f(p)[1]
    col = np.clip(np.stack([luce / tot, 1.0 - extra["gemma"], np.ones(len(p)), extra["resta"]], 1), 0, 1)
    facce = facce[col[facce, 3].max(1) > 0.01]                       # dove è già svanita non serve più (e non fa da tappo)
    usati = np.unique(facce); nuovo = -np.ones(len(p), np.int64); nuovo[usati] = np.arange(len(usati))
    return p[usati], nn[usati], col[usati], nuovo[facce]


def pezzi(*voci, perde=None):
    """Unisce i pezzi e tiene il conto di quali sono gemme. voci: (distanza, raccordo, è una gemma)."""
    def f(p):
        d = None; gem = np.zeros(len(p))
        for v in voci:
            q, k, g = v
            dd = q(p)
            if d is None:
                d = dd; gem = np.full(len(p), float(g)); continue
            gem = np.where(dd < d, float(g), gem)
            d = fondi(d, dd, k)
        return d, {"gemma": gem, "resta": perde(p) if perde is not None else np.ones(len(p))}
    return f


# ------------------------------------------------------------------ le mani (larghe 1: chi le usa le ingrandisce)
def _grani(centro, asse, rx, ry, r, quanti):
    """Il giro di grani al polso, col grano grosso in alto."""
    altri = [i for i in range(3) if i != asse]
    c = []
    for i in range(quanti):
        a = 2 * np.pi * i / quanti + np.pi / 2
        q = V(*centro); q[altri[0]] += np.cos(a) * rx; q[altri[1]] += np.sin(a) * ry
        c.append((q, r * (1.45 if i == 0 else 1.0)))
    def f(p):
        d = np.full(len(p), 9.0)
        for q, rr in c:
            d = np.minimum(d, np.linalg.norm(p - q, axis=1) - rr)
        return d
    return f


def pugno():
    """Pugno destro. Le nocche colpiscono verso +Y, il dorso guarda +Z, il pollice sta a -X; il polso si perde verso -Y."""
    nocche = [(-0.36, 0.40, 0.23), (-0.12, 0.46, 0.27), (0.12, 0.43, 0.25), (0.345, 0.34, 0.19)]
    piega = [(-0.355, 0.57, -0.09), (-0.115, 0.62, -0.09), (0.12, 0.57, -0.10), (0.335, 0.46, -0.11)]
    sotto = [(-0.33, 0.25, -0.31), (-0.11, 0.27, -0.33), (0.11, 0.25, -0.32), (0.31, 0.20, -0.29)]
    dentro = [(-0.30, 0.10, -0.14), (-0.10, 0.10, -0.14), (0.10, 0.10, -0.14), (0.28, 0.08, -0.13)]
    def dita(p):
        d = None
        for i in range(4):
            r = 1.0 if i < 3 else 0.9
            q = catena(p, [nocche[i], piega[i], sotto[i], dentro[i]], [0.142 * r, 0.134 * r, 0.128 * r, 0.115 * r], 0.03)
            q = fondi(q, np.linalg.norm(p - V(*nocche[i]) - V(0, 0.01, 0.02), axis=1) - 0.148 * r, 0.05)
            d = q if d is None else fondi(d, q, 0.018)
        return d
    def dorso(p):
        d = scatola(p, (0.0, -0.03, 0.03), (0.44, 0.40, 0.25), 0.19)
        for i in range(4):                             # i tendini, dalle nocche al polso
            a = nocche[i]
            d = fondi(d, capsula(p, V(a[0], a[1] - 0.04, a[2] + 0.02), V(a[0] * 0.45, -0.46, 0.17), 0.075, 0.05), 0.10)
        return d
    def pollice(p):
        return catena(p, [(-0.34, -0.34, -0.02), (-0.50, 0.06, -0.20), (-0.31, 0.42, -0.40), (-0.03, 0.51, -0.43)], [0.17, 0.158, 0.135, 0.112], 0.05)
    def polso(p):
        s = V(1.0, 1.0, 1.24)
        return capsula(p, V(0, -0.36, 0.0), V(0, -1.35, -0.02), 0.27, 0.37, s)
    def bende(p):                                      # tre giri di benda sotto il polso
        d = np.full(len(p), 9.0)
        for i, y in enumerate((-0.80, -0.88, -0.96)):
            q = p.copy(); q[:, 1] += 0.10 * q[:, 0] * (1 if i % 2 else -1); q[:, 2] *= 1.22
            d = np.minimum(d, anello(q, (0, y, 0), 1, 0.325 + 0.02 * i, 0.034))
        return d
    f = pezzi((dorso, 0, 0), (dita, 0.045, 0), (pollice, 0.02, 0), (polso, 0.12, 0), (bende, 0.02, 0), (_grani((0, -0.62, -0.01), 1, 0.365, 0.30, 0.066, 16), 0.0, 1),
            perde=lambda p: np.clip((p[:, 1] + 1.36) / 0.62, 0, 1))
    return f, (-0.8, -1.8, -0.8), (0.62, 0.86, 0.66), 0.042


def palmo(nuda=False, stringe=None, alza=-7.0, punta=None):
    """Mano destra aperta. Il palmo guarda +Y, le dita vanno verso +Z, il pollice a -X; il polso si perde verso -Z. Per chi la vuole diversa: `nuda` = solo la mano, senza polso, bende e grani; `stringe` = di quanti
    gradi si piega ognuna delle tre giunture, una terna per dito; `alza` = da che inclinazione partono le dita; `punta` = i quattro punti del pollice."""
    base = [(-0.345, 0.0, 0.40), (-0.118, -0.01, 0.45), (0.112, -0.01, 0.43), (0.335, 0.01, 0.34)]
    fan = [-9.0, -2.5, 4.0, 13.0]
    lungo = [0.92, 1.03, 0.97, 0.76]
    def dita(p):
        d = None
        for i in range(4):
            a = np.radians(fan[i]); pt = [V(*base[i])]; pende = np.radians(alza)
            for j, l in enumerate((0.36, 0.25, 0.19)):
                pende += np.radians((stringe[i] if stringe else (0.0, 9.0, 9.0))[j])
                v = V(np.sin(a) * np.cos(pende), np.sin(pende), np.cos(a) * np.cos(pende))
                pt.append(pt[-1] + v * l * lungo[i])
            r = [0.128, 0.118, 0.110, 0.086] if i < 3 else [0.116, 0.104, 0.096, 0.076]
            q = catena(p, pt, r, 0.03)
            for j in (1, 2):                           # le giunture
                q = fondi(q, np.linalg.norm(p - pt[j] + V(0, 0.016, 0), axis=1) - r[j] * 1.02, 0.03)
            d = q if d is None else fondi(d, q, 0.03)
        return d
    def piatto(p):
        q = p.copy(); q[:, 0] /= np.clip(0.86 + 0.30 * (p[:, 2] + 0.42), 0.74, 1.0)      # il palmo si stringe verso il polso
        d = scatola(q, (0.0, 0.01, -0.02), (0.45, 0.13, 0.46), 0.13) * 0.86
        d = fondi(d, ellissoide(p, (0.0, -0.05, 0.02), (0.40, 0.13, 0.46)), 0.08)         # il dorso è bombato
        for i in range(4):                             # i tendini, dalle nocche al polso
            a = base[i]
            d = fondi(d, capsula(p, V(a[0], a[1] - 0.075, a[2] + 0.01), V(a[0] * 0.42, -0.115, -0.42), 0.070, 0.045), 0.08)
        d = fondi(d, ellissoide(p, (-0.24, 0.10, -0.19), (0.19, 0.12, 0.27), giro(1, 28)), 0.09)
        d = fondi(d, ellissoide(p, (0.27, 0.09, -0.13), (0.15, 0.11, 0.30)), 0.09)
        for i in range(4):                             # i cuscinetti sotto le dita
            d = fondi(d, ellissoide(p, (base[i][0] * 0.98, 0.085, base[i][2] - 0.10), (0.11, 0.075, 0.10)), 0.05)
        return togli(d, np.linalg.norm(p - V(0.03, 0.42, -0.02), axis=1) - 0.30, 0.12)
    def pollice(p):
        return catena(p, punta or [(-0.27, 0.05, -0.30), (-0.55, 0.11, -0.03), (-0.71, 0.10, 0.22), (-0.77, 0.07, 0.41)], [0.165, 0.140, 0.122, 0.090], 0.04)
    def polso(p):
        return capsula(p, V(0, -0.02, -0.36), V(0, -0.04, -1.35), 0.26, 0.36, (1.0, 1.30, 1.0))
    def bende(p):
        d = np.full(len(p), 9.0)
        for i, z in enumerate((-0.84, -0.92, -1.0)):
            q = p.copy(); q[:, 2] += 0.10 * q[:, 0] * (1 if i % 2 else -1); q[:, 1] *= 1.28
            d = np.minimum(d, anello(q, (0, 0, z), 2, 0.318 + 0.02 * i, 0.034))
        return d
    if nuda:
        return lambda p: fondi(fondi(piatto(p), dita(p), 0.05), pollice(p), 0.08)
    f = pezzi((piatto, 0, 0), (dita, 0.05, 0), (pollice, 0.08, 0), (polso, 0.12, 0), (bende, 0.02, 0), (_grani((0, -0.02, -0.66), 2, 0.355, 0.275, 0.066, 16), 0.0, 1),
            perde=lambda p: np.clip((p[:, 2] + 1.36) / 0.62, 0, 1))
    return f, (-1.02, -0.62, -1.85), (0.72, 0.62, 1.62), 0.042


# ------------------------------------------------------------------ else e lame (misure vere: come Forme.spada e Forme.pugnale, la lama parte da `yg`)
def _impugnatura(coda, yg, r):
    """Manico fasciato: la corda gira a spirale nei due versi."""
    def f(p):
        a = np.arctan2(p[:, 2], p[:, 0]); y = p[:, 1]
        riga = np.maximum(np.cos(a + y * 95.0), np.cos(a - y * 95.0))
        return capsula(p, V(0, coda, 0), V(0, yg, 0), r, r * 1.06) - 0.0032 * np.clip(riga, 0, 1) ** 2
    return f


def _luna(yc, raggio, da, a, grosso, punta, piatto=1.0, passi=9):
    """Falce di luna attorno a (0, yc): più grossa al centro, si assottiglia alle punte."""
    ang = np.radians(np.linspace(da, a, passi))
    pt = [(np.cos(t) * raggio, yc + np.sin(t) * raggio, 0.0) for t in ang]
    rr = [punta + (grosso - punta) * np.sin(np.pi * i / (passi - 1)) ** 0.7 for i in range(passi)]
    pt, rr = curva(pt, rr, 3)
    return lambda p: catena(p, pt, rr, 0.004, (1.0, 1.0, piatto))


def _penna(da, gradi, lunga, larga, sotto=1.0):
    a = np.radians(gradi); v = V(np.cos(a), np.sin(a), 0)
    o = V(*da); m = o + v * lunga * 0.55 + V(-v[1], v[0], 0) * lunga * 0.05 * sotto; b = o + v * lunga + V(-v[1], v[0], 0) * lunga * 0.16 * sotto
    pt, rr = curva([o, m, b], [larga * 0.62, larga, larga * 0.12], 5)
    return lambda p: catena(p, pt, rr, 0.004, (1.0, 1.0, 2.3))


def _unisci(ff, k):
    def f(p):
        d = None
        for x in ff:
            d = x(p) if d is None else fondi(d, x(p), k)
        return d
    return f


def elsa(g):
    """Elsa della spada di grado g: origine alla presa, la lama sale lungo +Y, il filo sta sul piano XY."""
    yg = 0.085; coda = -0.15 if g < 3 else -0.34
    voci = [(_impugnatura(coda, yg, 0.024), 0, 0)]
    ghiera = lambda y, r, h: (lambda p: scatola(np.stack([np.hypot(p[:, 0], p[:, 2]), p[:, 1] - y, np.zeros(len(p))], 1), (0, 0, 0), (r, h, 1.0), 0.008))
    if g == 1:
        lato = lambda s: (lambda p: catena(p, *curva([(0, yg, 0), (s * 0.10, yg - 0.004, 0), (s * 0.165, yg + 0.030, 0), (s * 0.185, yg + 0.058, 0)], [0.030, 0.022, 0.018, 0.007]), 0.01, (1, 1, 0.85)))
        voci += [(_unisci([lato(-1), lato(1)], 0.01), 0.012, 0), (ghiera(yg - 0.02, 0.034, 0.012), 0.004, 0), (lambda p: ellissoide(p, (0, coda - 0.024, 0), (0.037, 0.032, 0.037)), 0.008, 0),
                (ghiera(coda + 0.012, 0.031, 0.009), 0.004, 0)]
    elif g == 2:
        voci += [(_luna(yg + 0.165, 0.168, -168, -12, 0.036, 0.007, 1.15), 0.014, 0), (ghiera(yg - 0.012, 0.035, 0.014), 0.005, 0),
                (lambda p: ellissoide(p, (0, coda - 0.022, 0), (0.038, 0.034, 0.038)), 0.008, 0), (lambda p: anello(p, (0, coda - 0.084, 0), 2, 0.034, 0.0085), 0.005, 0)]
    elif g == 3:
        corno = lambda s: (lambda p: catena(p, *curva([(s * 0.13, yg + 0.05, 0), (s * 0.205, yg + 0.13, 0), (s * 0.195, yg + 0.24, 0), (s * 0.135, yg + 0.345, 0)], [0.026, 0.021, 0.014, 0.004]), 0.012, (1, 1, 1.1)))
        fiocco = lambda p: capsula(p, V(0, coda - 0.135, 0), V(0, coda - 0.30, 0), 0.013, 0.024) - 0.003 * np.cos(np.arctan2(p[:, 2], p[:, 0]) * 9.0)
        voci += [(_luna(yg + 0.165, 0.172, -172, -8, 0.040, 0.012, 1.1), 0.014, 0), (_unisci([corno(-1), corno(1)], 0.0), 0.02, 0), (ghiera(yg - 0.012, 0.037, 0.015), 0.005, 0),
                (ghiera(coda + 0.012, 0.033, 0.010), 0.004, 0), (lambda p: anello(p, (0, coda - 0.058, 0), 2, 0.050, 0.0105), 0.010, 0), (fiocco, 0.006, 0),
                (lambda p: ellissoide(p, (0, yg + 0.004, 0), (0.027, 0.036, 0.052)), 0.0, 1)]
    else:
        ali = []
        for s in (1, -1):
            for k in range(4):
                an = 6.0 + k * 21.0
                ali.append(_penna((s * 0.020, yg + 0.012, 0), an if s > 0 else 180 - an, 0.255 - 0.042 * k, 0.030 - 0.002 * k, s))
            for k in range(2):
                an = -16.0 - k * 24.0
                ali.append(_penna((s * 0.020, yg + 0.004, 0), an if s > 0 else 180 - an, 0.150 - 0.035 * k, 0.022, s))
        artigli = []
        for k in range(4):
            a = k * np.pi / 2 + np.pi / 4; c, z = np.cos(a), np.sin(a)
            artigli.append(lambda p, c=c, z=z: catena(p, *curva([(c * 0.030, coda + 0.02, z * 0.030), (c * 0.062, coda - 0.04, z * 0.062), (c * 0.050, coda - 0.095, z * 0.050), (c * 0.014, coda - 0.135, z * 0.014)], [0.016, 0.013, 0.010, 0.003]), 0.006))
        voci += [(_unisci(ali, 0.004), 0.008, 0), (_luna(yg + 0.10, 0.098, -176, -4, 0.026, 0.006, 0.9), 0.010, 0), (ghiera(yg - 0.012, 0.040, 0.016), 0.006, 0), (ghiera(coda + 0.012, 0.035, 0.011), 0.005, 0),
                (_unisci(artigli, 0.004), 0.008, 0), (lambda p: np.linalg.norm(p - V(0, coda - 0.055, 0), axis=1) - 0.038, 0.0, 1),
                (lambda p: ellissoide(p, (0, yg + 0.022, 0), (0.029, 0.042, 0.056)), 0.0, 1)]
    larga = {1: 0.22, 2: 0.22, 3: 0.26, 4: 0.33}[g]
    basso = {1: 0.09, 2: 0.16, 3: 0.36, 4: 0.17}[g]
    alto = {1: 0.17, 2: 0.24, 3: 0.48, 4: 0.40}[g]
    return pezzi(*voci), (-larga, coda - basso, -0.10), (larga, yg + alto, 0.10), {1: 0.0068, 2: 0.0072, 3: 0.0082, 4: 0.0086}[g]


def guardia(g):
    """Elsa del pugnale di grado g, stessa regola."""
    yg = 0.07; coda = -0.10
    voci = [(_impugnatura(coda, yg, 0.0185), 0, 0)]
    if g == 1:                                         # un osso di traverso
        lato = lambda s: (lambda p: catena(p, *curva([(0, yg, 0), (s * 0.05, yg + 0.002, 0), (s * 0.075, yg + 0.014, 0)], [0.017, 0.013, 0.017]), 0.008))
        voci += [(_unisci([lato(-1), lato(1)], 0.006), 0.010, 0), (lambda p: ellissoide(p, (0, coda - 0.014, 0), (0.026, 0.022, 0.026)), 0.008, 0)]
    elif g == 2:                                       # due becchi, uno in su e uno in giù
        voci += [(lambda p: catena(p, *curva([(-0.082, yg - 0.045, 0), (-0.058, yg - 0.006, 0), (0, yg, 0), (0.058, yg + 0.006, 0), (0.082, yg + 0.045, 0)], [0.004, 0.013, 0.019, 0.013, 0.004]), 0.008), 0.010, 0),
                (lambda p: anello(p, (0, coda - 0.038, 0), 2, 0.026, 0.0075), 0.008, 0)]
    elif g == 3:                                       # due serpi che si separano, col fiocco d'anello
        serpe = lambda s: (lambda p: catena(p, *curva([(0, yg - 0.03, 0.0), (s * 0.03, yg - 0.004, 0.012 * s), (s * 0.075, yg - 0.004, 0), (s * 0.095, yg + 0.034, 0), (s * 0.068, yg + 0.062, 0)], [0.015, 0.015, 0.013, 0.013, 0.006]), 0.008))
        testa = lambda s: (lambda p: ellissoide(p, (s * 0.066, yg + 0.066, 0), (0.017, 0.012, 0.014), giro(2, s * 28)))
        voci += [(_unisci([serpe(-1), serpe(1)], 0.004), 0.008, 0), (_unisci([testa(-1), testa(1)], 0.0), 0.006, 0), (lambda p: anello(p, (0, coda - 0.040, 0), 2, 0.029, 0.0075), 0.008, 0),
                (lambda p: ellissoide(p, (0, yg, 0), (0.016, 0.018, 0.030)), 0.0, 1)]
    else:                                              # l'eclissi: falce di luna con le punte lunghe e la gemma nel mezzo
        voci += [(_luna(yg + 0.095, 0.100, -205, 25, 0.027, 0.003, 1.05, 13), 0.010, 0), (lambda p: ellissoide(p, (0, coda - 0.020, 0), (0.026, 0.030, 0.026)), 0.006, 1),
                (_unisci([lambda p, s=s: catena(p, *curva([(s * 0.020, coda + 0.012, 0), (s * 0.036, coda - 0.024, 0), (s * 0.016, coda - 0.064, 0)], [0.011, 0.009, 0.003]), 0.005) for s in (-1, 1)], 0.0), 0.004, 0),
                (lambda p: ellissoide(p, (0, yg + 0.002, 0), (0.020, 0.024, 0.036)), 0.0, 1)]
    return pezzi(*voci), (-0.16, coda - 0.09, -0.06), (0.16, yg + (0.10 if g < 4 else 0.19), 0.06), 0.0052


def lama(y0, lunga, w0, w1, piega, h, punta, denti=(), onda=0.0, onde=0.0, filo_denti=(), solco=0.6):
    """La stessa lama di Forme.profilo (forme_armi.gd), ma liscia: sezione a lente, così la luce corre sui fili; in mezzo un solco che arde."""
    ys = list(y0 + lunga * np.linspace(0, 1, 47))
    for t0, l, _ in list(denti) + list(filo_denti):
        ys += [y0 + lunga * t0 - 0.0004, y0 + lunga * t0, y0 + lunga * (t0 + l)]
    ys = np.array(sorted(ys)); t = np.clip((ys - y0) / lunga, 0, 1)
    dolce = t * t * (3 - 2 * t)
    fp = np.clip((t - (1 - punta)) / punta, 0, 1)
    w = (w0 + (w1 - w0) * dolce) * (1 - fp ** 1.6)
    cx = piega * t * t + onda * np.sin(t * 2 * np.pi * onde) * (1 - fp)
    def dente(voci):
        d = np.zeros(len(t))
        for t0, l, alto in voci:
            u = (t - t0) / l
            d += np.where((u >= -1e-6) & (u < 1), alto * (1 - np.clip(u, 0, 1)), 0)
        return d
    xl = cx - w * 0.5 - dente(filo_denti); xr = cx + w * 0.5 + dente(denti)
    hh = h * 1.25 * (1 - 0.4 * t) * (1 - fp ** 2.2)
    u = np.array([-1.0, -0.86, -0.62, -0.34, -0.12, 0.0, 0.12, 0.34, 0.62, 0.86, 1.0])
    pos, nor, col, fac = [], [], [], []
    for lato in (1, -1):
        inizio = sum(len(x) for x in pos)
        ug, tg = np.meshgrid(u, np.arange(len(ys)))
        uu = ug.ravel(); r = tg.ravel()
        fuori = np.where(uu < 0, xl[r], xr[r])
        x = cx[r] + (fuori - cx[r]) * np.abs(uu)
        nel = np.clip(1 - np.abs(uu) / 0.12, 0, 1) * (t[r] < solco) * (solco > 0)
        z = lato * (hh[r] * (1 - np.abs(uu) ** 1.7) - 0.0016 * nel)
        an = np.pi / 2 * np.abs(uu) ** 1.35
        pos.append(np.stack([x, ys[r], z], 1)); nor.append(np.stack([np.sin(an) * np.sign(uu), np.zeros(len(uu)), lato * np.cos(an)], 1))
        col.append(np.stack([np.ones(len(uu)), 1 - nel * np.clip((solco - t[r]) / 0.12, 0, 1), np.ones(len(uu)), np.ones(len(uu))], 1))
        m = len(u)
        for a in range(len(ys) - 1):
            for b in range(m - 1):
                q = [inizio + a * m + b, inizio + a * m + b + 1, inizio + (a + 1) * m + b + 1, inizio + (a + 1) * m + b]
                q = q if lato > 0 else q[::-1]
                fac += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
    return np.vstack(pos), np.vstack(nor), np.vstack(col), np.array(fac, dtype=np.int64)


def unisci(*forme):
    pos, nor, col, fac = [], [], [], []; n = 0
    for p, q, c, f in forme:
        pos.append(p); nor.append(q); col.append(c); fac.append(f + n); n += len(p)
    return np.vstack(pos), np.vstack(nor), np.vstack(col), np.vstack(fac)


def spada(g):
    i = g - 1
    denti = {1: [], 2: [(0.8, 0.08, 0.03)], 3: [(0.32, 0.09, 0.034), (0.5, 0.09, 0.038), (0.68, 0.085, 0.034)], 4: [(0.2, 0.1, 0.04), (0.36, 0.1, 0.046), (0.52, 0.095, 0.05), (0.68, 0.09, 0.046)]}[g]
    l = lama(0.075, [1.0, 1.16, 1.34, 1.52][i], [0.085, 0.085, 0.105, 0.125][i], [0.085, 0.115, 0.145, 0.175][i], [0.0, 0.1, 0.06, 0.09][i], [0.010, 0.012, 0.014, 0.016][i], 0.15, denti,
            filo_denti=[(0.46, 0.06, 0.02), (0.62, 0.06, 0.022)] if g == 4 else [], solco=[0.45, 0.55, 0.62, 0.7][i])
    return unisci(l, superficie(*elsa(g)))


def pugnale(g):
    i = g - 1
    l = lama(0.06, [0.38, 0.44, 0.5, 0.54][i], [0.06, 0.065, 0.06, 0.075][i], [0.07, 0.085, 0.075, 0.115][i], [0.07, 0.04, 0.0, 0.11][i], 0.009 + 0.001 * g, 0.2, [(0.35, 0.16, 0.03), (0.58, 0.14, 0.03)] if g == 2 else [],
            0.017 if g == 3 else 0.0, 2.5 if g == 3 else 0.0, solco=[0.0, 0.4, 0.6, 0.66][i])
    return unisci(l, superficie(*guardia(g)))


# ------------------------------------------------------------------ penne, petali, lancia
def telo(px, py, pz, gemma, resta, luce):
    """Un velo a griglia (righe x colonne), con le normali calcolate dalla sua stessa curva."""
    P = np.stack([px, py, pz], -1); r, c = px.shape
    du = np.gradient(P, axis=0); dv = np.gradient(P, axis=1)
    n = np.cross(du, dv); n /= np.maximum(np.linalg.norm(n, axis=-1), 1e-12)[..., None]
    i = np.arange(r * c).reshape(r, c)
    a, b, d, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    f = np.vstack([np.stack([a, b, d], 1), np.stack([a, d, e], 1)])
    col = np.stack([luce, 1 - gemma, np.ones_like(luce), resta], -1)
    return P.reshape(-1, 3), n.reshape(-1, 3), np.clip(col.reshape(-1, 4), 0, 1), f


def penna(origine, gradi, lunga, larga, alza=0.0, piega=0.16, tagli=()):
    """Una penna nel piano XY che parte da `origine` verso `gradi`; il rachide arde, il vessillo è spaccato in punta (tagli: [(dove, quanto)])."""
    t = np.linspace(0, 1, 17); u = np.array([-1.0, -0.72, -0.4, -0.13, 0.0, 0.13, 0.4, 0.72, 1.0])
    T, U = np.meshgrid(t, u, indexing="ij")
    sagoma = np.clip(T / 0.10, 0, 1) ** 0.7 * (0.62 + 0.38 * np.sin(np.pi * np.clip(T * 0.9 + 0.08, 0, 1))) * np.clip((1.0 - T) / 0.34, 0, 1) ** 0.62
    w = larga * sagoma * np.where(U < 0, 1.0, 0.62)            # il vessillo di sotto è più largo
    for dove, quanto in tagli:
        w = w * (1 - quanto * np.exp(-((T - dove) / 0.030) ** 2) * np.clip(-U, 0, 1) ** 0.6)
    x = lunga * T + larga * 0.55 * np.abs(U) * sagoma          # le barbe corrono verso la punta
    y = w * U - piega * lunga * T ** 2
    z = alza + larga * 0.28 * (1 - U ** 2) * sagoma - lunga * 0.07 * T ** 2
    a = np.radians(gradi); c, q = np.cos(a), np.sin(a)
    X = origine[0] + x * c - y * q; Y = origine[1] + x * q + y * c
    gem = np.where(np.abs(U) < 0.01, 1.0, 0.0) * np.clip((0.92 - T) / 0.2, 0, 1)
    return telo(X, Y, z, gem, np.ones_like(T), 0.62 + 0.38 * np.abs(U) ** 0.8)


def ala():
    """Un'ala aperta nel piano XY, dalla spalla (origine) verso +X, larga 1: remiganti dal polso, secondarie dal braccio, copritrici sopra."""
    rng = np.random.default_rng(7)
    voci = []
    polso, gomito = V(0.40, 0.235), V(0.185, 0.175)
    for k in range(8):                                          # le remiganti primarie
        t = k / 7.0
        voci.append(penna(polso - V(0.004, 0.012) * k, 26 - 74 * t ** 0.92, 0.66 - 0.17 * t, 0.060 + 0.010 * t, -0.004 * k, 0.10 + 0.05 * t, [(0.70 + 0.06 * rng.random(), 0.45), (0.84, 0.30)]))
    for k in range(7):                                          # le secondarie
        t = k / 6.0
        o = polso * (1 - t) + V(0.03, 0.03) * t; o = o + V(0, 0.055 * np.sin(np.pi * t))
        voci.append(penna(o, -52 - 34 * t, 0.46 - 0.15 * t, 0.066, -0.030 - 0.003 * k, 0.07, [(0.74, 0.35)]))
    for fila, (n, lung, larg, z) in enumerate(((9, 0.27, 0.050, 0.016), (8, 0.165, 0.042, 0.030))):   # due file di copritrici
        for k in range(n):
            t = k / (n - 1.0)
            o = polso * (1 - t) + V(0.02, 0.02) * t; o = o + V(0, 0.062 * np.sin(np.pi * t) + 0.012 * fila)
            voci.append(penna(o + V(0.012, 0.0), 14 - 92 * t ** 0.85, lung * (1 - 0.25 * t), larg, z - 0.001 * k, 0.09))
    braccio = lambda p: catena(p, *curva([(-0.01, 0.0, 0.020), (gomito[0], gomito[1] + 0.012, 0.030), (polso[0], polso[1] + 0.006, 0.034), (polso[0] + 0.12, polso[1] + 0.055, 0.028)], [0.030, 0.027, 0.023, 0.006]), 0.02, (1, 1, 1.3))
    voci.append(superficie(pezzi((braccio, 0, 0)), (-0.09, -0.09, -0.06), (0.58, 0.36, 0.12), 0.013))
    return unisci(*voci)


def petalo():
    """Un petalo di loto lungo 1: parte dall'origine lungo +X, il dentro guarda +Y, la punta si rovescia appena in fuori."""
    t = np.linspace(0, 1, 19); u = np.linspace(-1, 1, 13)
    T, U = np.meshgrid(t, u, indexing="ij")
    largo = 0.215 * np.sin(np.pi * np.clip(T, 0, 1) ** 0.82) ** 0.72 * (1 - 0.25 * T) + 0.028 * (1 - T)
    x = T - 0.05 * np.abs(U) ** 2 * np.sin(np.pi * T)
    z = largo * U
    y = 0.42 * largo * np.abs(U) ** 1.8 - 0.115 * np.sin(np.pi * T ** 0.9) + 0.02 * T - 0.075 * np.clip((T - 0.72) / 0.28, 0, 1) ** 2
    vene = np.zeros_like(T)
    for q in (0, 4, 8, 12):
        vene[:, q] = 0.0
    vene[:, 6] = 0.9 * np.clip((0.95 - t) / 0.3, 0, 1); vene[:, 3] = vene[:, 9] = 0.45 * np.clip((0.8 - t) / 0.4, 0, 1)
    p, n, c, f = telo(x, y, z, vene, np.ones_like(T), 0.55 + 0.45 * np.clip(T * 1.3, 0, 1))
    return p, -n, c, f[:, ::-1]


def lancia():
    """Lancia lunga 1: la punta sta nell'origine, l'asta sale lungo +Y e in fondo si perde."""
    p, n, c, f = lama(0.0, 0.225, 0.036, 0.074, 0.0, 0.0125, 0.62, solco=0.52)
    p = p * V(1, -1, 1) + V(0, 0.225, 0); n = n * V(1, -1, 1); f = f[:, ::-1]
    y0 = 0.225
    corno = lambda s: (lambda q: catena(q, *curva([(0.0, y0 + 0.012, 0), (s * 0.045, y0 + 0.022, 0), (s * 0.078, y0 - 0.012, 0), (s * 0.066, y0 - 0.062, 0)], [0.013, 0.012, 0.010, 0.002]), 0.004))
    riga = lambda q: np.maximum(np.cos(np.arctan2(q[:, 2], q[:, 0]) + q[:, 1] * 150.0), 0) ** 2
    asta = lambda q: capsula(q, V(0, y0 - 0.02, 0), V(0, 1.0, 0), 0.0105, 0.0075) - 0.0014 * riga(q) * (q[:, 1] < 0.46)
    fiocco = lambda q: catena(q, [(0, y0 + 0.052, 0), (0, y0 + 0.088, 0), (0, y0 + 0.135, 0)], [0.012, 0.021, 0.006], 0.01) - 0.003 * np.cos(np.arctan2(q[:, 2], q[:, 0]) * 8)
    g = pezzi((asta, 0, 0), (_unisci([corno(-1), corno(1)], 0.004), 0.008, 0), (lambda q: anello(q, (0, y0 + 0.030, 0), 1, 0.0125, 0.0055), 0.004, 0), (fiocco, 0.005, 0),
            (lambda q: ellissoide(q, (0, y0 + 0.006, 0), (0.010, 0.017, 0.019)), 0.0, 1), perde=lambda q: np.clip((1.0 - q[:, 1]) / 0.42, 0, 1))
    p, n, c, f = unisci((p, n, c, f), superficie(g, (-0.105, 0.13, -0.045), (0.105, 1.03, 0.045), 0.0062))
    n = n * V(1 / 1.45, 1, 1 / 1.45); n /= np.linalg.norm(n, axis=1)[:, None]      # più robusta: da lontano un'asta giusta è un filo
    return p * V(1.45, 1, 1.45), n, c, f


# ------------------------------------------------------------------ il drago (Suprema e aura del Monaco): avanti è +Y, in alto +Z, collo di raggio 0,42
def drago_testa_formula(barba_e_baffi=True):
    """La testa come formula: il collo parte da -Y, il muso va verso +Y, +Z in alto."""
    due = lambda f, k=0.0: (lambda p: f(np.abs(p) * V(1, 0, 0) + p * V(0, 1, 1)))       # specchiato a destra e a sinistra
    cranio = lambda p: ellissoide(p, (0, -0.04, 0.10), (0.46, 0.62, 0.42))
    muso = lambda p: catena(p, [(0, 0.22, 0.15), (0, 0.72, 0.11), (0, 1.16, 0.11), (0, 1.40, 0.09)], [0.36, 0.28, 0.24, 0.19], 0.05, (0.94, 1, 1.18))
    naso = due(lambda p: np.linalg.norm(p - V(0.115, 1.45, 0.19), axis=1) - 0.125)
    narici = due(lambda p: ellissoide(p, (0.13, 1.57, 0.20), (0.045, 0.07, 0.05)))
    labbro = due(lambda p: catena(p, *curva([(0.10, 1.52, -0.02), (0.225, 1.28, -0.06), (0.27, 0.82, -0.03), (0.35, 0.40, -0.09), (0.40, 0.12, -0.16)], [0.06, 0.065, 0.06, 0.07, 0.05]), 0.02))
    sotto = lambda p: catena(p, [(0, 0.02, -0.20), (0, 0.52, -0.50), (0, 1.02, -0.72), (0, 1.22, -0.75)], [0.27, 0.19, 0.15, 0.10], 0.05, (0.82, 1, 1.25))
    orlo = due(lambda p: catena(p, *curva([(0.33, 0.20, -0.24), (0.24, 0.62, -0.45), (0.17, 1.02, -0.62), (0.06, 1.24, -0.66)], [0.05, 0.05, 0.045, 0.04]), 0.02))
    lingua = lambda p: catena(p, *curva([(0, 0.25, -0.24), (0, 0.72, -0.40), (0, 1.10, -0.40), (0, 1.42, -0.24), (0, 1.62, -0.27)], [0.10, 0.10, 0.075, 0.05, 0.02]), 0.02, (0.75, 1, 1.7))
    denti = []
    for x, y, l, r in ((0.19, 1.36, 0.34, 0.05), (0.245, 1.12, 0.17, 0.037), (0.262, 0.94, 0.15, 0.035), (0.272, 0.76, 0.13, 0.033)):
        denti.append(lambda p, x=x, y=y, l=l, r=r: catena(p, [(x, y, -0.05), (x * 0.98, y + 0.01, -0.05 - l * 0.6), (x * 0.93, y - 0.03, -0.05 - l)], [r, r * 0.72, 0.004]))
    for x, y, z, l, r in ((0.10, 1.18, -0.68, 0.27, 0.042), (0.18, 0.92, -0.58, 0.14, 0.033), (0.215, 0.72, -0.50, 0.12, 0.031)):
        denti.append(lambda p, x=x, y=y, z=z, l=l, r=r: catena(p, [(x, y, z), (x, y + 0.03, z + l * 0.6), (x * 1.02, y + 0.01, z + l)], [r, r * 0.72, 0.004]))
    ciglio = due(lambda p: catena(p, *curva([(0.13, 0.86, 0.33), (0.30, 0.52, 0.50), (0.48, 0.12, 0.60), (0.66, -0.30, 0.80)], [0.055, 0.10, 0.085, 0.012]), 0.02))
    occhio = due(lambda p: ellissoide(p, (0.305, 0.55, 0.345), (0.085, 0.135, 0.085), giro(2, 18)))
    corna = due(lambda p: catena(p, *curva([(0.19, 0.02, 0.42), (0.31, -0.34, 0.76), (0.37, -0.90, 1.05), (0.24, -1.52, 1.12)], [0.105, 0.088, 0.062, 0.012], 5), 0.01) - 0.008 * np.cos(p[:, 1] * 46.0))
    ramo = due(lambda p: catena(p, *curva([(0.33, -0.46, 0.84), (0.58, -0.62, 1.14), (0.62, -0.98, 1.34)], [0.060, 0.046, 0.010], 4), 0.01))
    orecchio = due(lambda p: catena(p, *curva([(0.40, -0.08, 0.24), (0.76, -0.30, 0.40), (1.02, -0.66, 0.46)], [0.05, 0.105, 0.012], 4), 0.01, (1, 1, 1.9)))
    fiamme = []
    for i, g in enumerate(np.linspace(-150, 150, 13)):
        a = np.radians(g); q = 1.0 if i % 2 == 0 else 0.74
        fuori = V(np.sin(a), 0, np.cos(a))
        o = fuori * 0.34 + V(0, -0.18, 0.02); m = fuori * (0.40 + 0.40 * q) + V(0, -0.72 * q - 0.05, 0.03); f = fuori * (0.52 + 0.36 * q) + V(0.10 * np.sin(3.1 * i), -1.42 * q, 0.14)
        fiamme.append(lambda p, o=o, m=m, f=f: catena(p, *curva([tuple(o), tuple(m), tuple(f)], [0.13, 0.105, 0.010], 4), 0.01))
    barba = []
    for x, l in ((0.0, 1.0), (0.10, 0.72), (-0.10, 0.72)):
        barba.append(lambda p, x=x, l=l: catena(p, *curva([(x * 0.6, 1.14, -0.80), (x, 1.02, -0.80 - 0.32 * l), (x * 1.8, 0.66, -0.80 - 0.50 * l)], [0.07, 0.06, 0.010], 4), 0.01))
    baffi = due(lambda p: catena(p, *curva([(0.20, 1.44, 0.04), (0.62, 1.52, 0.10), (1.08, 1.08, 0.30), (1.24, 0.40, 0.20), (1.20, -0.30, 0.40), (1.34, -0.90, 0.36)], [0.045, 0.043, 0.040, 0.036, 0.030, 0.018], 5), 0.01))
    peli = ((_unisci(barba, 0.03), 0.04, 0), (baffi, 0.02, 0)) if barba_e_baffi else ()
    f = pezzi((cranio, 0, 0), (muso, 0.12, 0), (naso, 0.05, 0), (labbro, 0.04, 0), (sotto, 0.08, 0), (orlo, 0.04, 0), (ciglio, 0.06, 0), (corna, 0.03, 0), (ramo, 0.03, 0),
            (orecchio, 0.04, 0), (_unisci(fiamme, 0.03), 0.05, 0), *peli, (due(_unisci(denti, 0.0)), 0.012, 0), (lingua, 0.0, 1), (occhio, 0.0, 1))
    def con_narici(p):
        d, e = f(p)
        return togli(d, narici(p), 0.03), e
    return con_narici


def drago_testa():
    return superficie(drago_testa_formula(), (-1.52, -1.72, -1.52), (1.52, 1.84, 1.52), 0.047)


def drago_zampa():
    """Una zampa: attaccata al fianco (origine = centro del corpo), esce verso +X e in giù, con quattro artigli."""
    gamba = lambda p: catena(p, *curva([(0.20, 0.02, -0.06), (0.62, 0.20, -0.26), (0.78, -0.16, -0.66), (0.88, 0.06, -0.98)], [0.22, 0.17, 0.115, 0.115], 4), 0.02)
    fiamma = lambda p: catena(p, *curva([(0.60, -0.02, -0.30), (0.74, -0.46, -0.22), (0.72, -0.86, -0.02)], [0.09, 0.075, 0.008], 4), 0.02)
    dita, artigli = [], []
    for i, (dx, dy) in enumerate(((-0.26, 0.22), (-0.06, 0.34), (0.16, 0.30), (0.10, -0.30))):
        o = V(0.88, 0.08, -1.0); m = o + V(dx * 0.6, dy * 0.65, -0.02); e = o + V(dx, dy, -0.13); u = o + V(dx * 1.22, dy * 1.36, -0.34)
        dita.append(lambda p, o=o, m=m, e=e: catena(p, *curva([tuple(o), tuple(m), tuple(e)], [0.095, 0.072, 0.066], 3), 0.02))
        artigli.append(lambda p, e=e, u=u: catena(p, *curva([tuple(e), tuple((e + u) / 2 + V(dx, dy, 0) * 0.14), tuple(u)], [0.058, 0.044, 0.006], 3), 0.01))
    return superficie(pezzi((gamba, 0, 0), (fiamma, 0.05, 0), (_unisci(dita, 0.02), 0.05, 0), (_unisci(artigli, 0.0), 0.01, 1)), (-0.12, -1.0, -1.52), (1.42, 0.72, 0.30), 0.033)


def drago_coda():
    """Il ventaglio in fondo alla coda: dall'origine verso -Y."""
    voci = []
    for giro_y in (0, 90):
        r = giro(1, giro_y)
        for i, (g, l) in enumerate(((0, 1.55), (20, 1.25), (-20, 1.25), (40, 0.88), (-40, 0.88))):
            p, n, c, f = penna((0, 0.12), 270 + g, l, 0.17, 0.004 * i, 0.04, [(0.72, 0.4)])
            voci.append((p @ r.T, n @ r.T, c, f))
    return unisci(*voci)


def drago_corpo():
    """Il corpo diritto, da piegare lungo la strada (fx_drago): y da 0 (collo) a -1 (coda), x e z in unità di grossezza. UV = (giro, lungo); la cresta ha
    UV.x = 2 + altezza."""
    n, lati = 260, 20
    v = np.linspace(0, 1, n); r = 0.42 * (1 - 0.80 * v ** 1.15)
    T, A = np.meshgrid(v, np.linspace(0, 1, lati + 1), indexing="ij")
    an = A * 2 * np.pi; R = r[:, None] * (1 - 0.13 * np.clip(-np.cos(an), 0, 1) ** 2)                       # il ventre è piatto; an = 0 sul dorso
    P = np.stack([np.sin(an) * R, -T, np.cos(an) * R], -1).reshape(-1, 3)
    N = np.stack([np.sin(an), np.zeros_like(an), np.cos(an)], -1).reshape(-1, 3)
    C = np.stack([0.62 + 0.38 * np.clip(np.cos(an) * 0.5 + 0.5, 0, 1), np.ones_like(an), np.ones_like(an), np.ones_like(an)], -1).reshape(-1, 4)
    U = np.stack([A, T], -1).reshape(-1, 2)
    i = np.arange(n * (lati + 1)).reshape(n, lati + 1)
    a, b, d, e = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    F = np.vstack([np.stack([a, d, b], 1), np.stack([a, e, d], 1)])
    # la cresta: lingue piegate all'indietro lungo il dorso, una lunga e una corta, larghe al piede e a punta
    quante = 46; passi = 10
    cp, cn, cc, cu, cf = [], [], [], [], []; k = 0
    for j in range(quante):
        v0 = (j + 0.2) / quante; l = 1.0 / quante; rr = 0.42 * (1 - 0.80 * v0 ** 1.15); h = rr * (1.35 if j % 2 == 0 else 0.85); lontana = 2.3 if j % 2 == 0 else 1.7
        for q in range(passi):
            t = q / (passi - 1.0)
            davanti = (v0 + l * lontana * t ** 1.45, h * t ** 0.85)
            dietro = (v0 + l * (1.25 + (lontana - 1.25) * t ** 0.8), h * t ** 2.1)
            for uu in (0.0, 0.5, 1.0):
                vv = min(dietro[0] + (davanti[0] - dietro[0]) * uu, 1.0); hh = dietro[1] + (davanti[1] - dietro[1]) * uu
                rb = 0.42 * (1 - 0.80 * vv ** 1.15)
                cp.append((0.0, -vv, rb * 0.93 + hh)); cn.append((1.0, 0.0, 0.25)); cc.append((0.7 + 0.3 * t, 1.0, 1.0, 1.0)); cu.append((2.0 + t, vv))
            if q:
                o = k + q * 3
                for w in (0, 1):
                    cf += [(o - 3 + w, o + w, o + w + 1), (o - 3 + w, o + w + 1, o - 2 + w)]
        k += passi * 3
    m = len(P)
    return np.vstack([P, cp]), np.vstack([N, cn]), np.vstack([C, cc]), np.vstack([F, np.array(cf) + m]), np.vstack([U, cu])


# ------------------------------------------------------------------ il maglio della Montagna (materiali veri, non di luce)
def _testa_maglio():
    rng = np.random.default_rng(11)
    # sbeccature: sugli spigoli delle due facce e lungo gli otto spigoli lunghi
    botte = [(V(rng.choice([-1, 1]) * 0.99, *(np.sign(rng.normal(size=2)) * V(0.56, 0.56) * (1 + 0.10 * rng.normal(size=2)))), 0.13 + 0.11 * rng.random()) for _ in range(9)]
    for _ in range(11):
        y, z = (0.64, 0.42) if rng.random() < 0.5 else (0.42, 0.64)
        botte.append((V(rng.uniform(-0.80, 0.80), y * rng.choice([-1, 1]), z * rng.choice([-1, 1])), 0.09 + 0.09 * rng.random()))
    def f(p):
        q = p.copy(); vita = 1 - 0.10 * np.exp(-(p[:, 0] / 0.30) ** 2); q[:, 1] /= vita; q[:, 2] /= vita
        d = scatola(q, (0, 0, 0), (0.95, 0.62, 0.62), 0.035)
        d = -fondi(-d, -((np.abs(q[:, 1]) + np.abs(q[:, 2])) / 1.41421 - 0.72), 0.02)                      # spigoli tagliati: ottagono
        for s in (-1, 1):                                                                                 # le due facce sporgono a scalini
            g = np.stack([p[:, 0] - s * 0.98, np.maximum(np.abs(p[:, 1]), np.abs(p[:, 2])), np.zeros(len(p))], 1)
            d = fondi(d, scatola(g, (0, 0, 0), (0.10, 0.46, 1.0), 0.02), 0.02)
        for c, r in botte:
            d = togli(d, np.linalg.norm((p - c) * V(1, 1, 1), axis=1) - r, 0.02)
        return d
    return f


def _spigoli(forma, f, h):
    """Per antico_lastra.gdshader: R = quanto si è su uno spigolo, G = 1 (niente terra attaccata)."""
    p, n, c, fa = forma
    dentro = np.clip(-f(p - n * h) / h, 0, 1)
    c = np.stack([np.clip(1.25 - dentro, 0, 1), np.ones(len(p)), np.zeros(len(p)), np.ones(len(p))], 1)
    return p, n, c, fa


def maglio():
    testa = _testa_maglio()
    manico = lambda p: capsula(p, V(0, 0.45, 0), V(0, 3.7, 0), 0.155, 0.115) - 0.012 * np.cos(np.arctan2(p[:, 2], p[:, 0]) * 2 + p[:, 1] * 16.0)
    pomo = lambda p: ellissoide(p, (0, 3.86, 0), (0.21, 0.24, 0.21))
    ghiera = lambda p: anello(p, (0, 0.72, 0), 1, 0.17, 0.075)
    f = lambda p: fondi(fondi(fondi(testa(p), manico(p), 0.04), pomo(p), 0.05), ghiera(p), 0.03)
    return _spigoli(superficie(lambda p: (f(p), {"gemma": np.zeros(len(p)), "resta": np.ones(len(p))}), (-1.2, -0.80, -0.80), (1.2, 4.25, 0.80), 0.052), f, 0.12)


def maglio_brace():
    """Le rune incise che ardono: due filetti e un meandro attorno alla testa, e tre giri sul manico."""
    testa = _testa_maglio()
    def f(p):
        a = np.arctan2(p[:, 2], p[:, 1]) / (2 * np.pi) * 16.0
        dente = np.abs(((a + 0.5) % 1.0) - 0.5) * 2                                       # onda triangolare: il meandro
        d = np.full(len(p), 9.0)
        for s in (-1, 1):
            x = p[:, 0] - s * 0.60
            d = np.minimum(d, np.abs(np.abs(x) - 0.145) - 0.020)
            d = np.minimum(d, np.abs(x - (dente - 0.5) * 0.20) - 0.030)
        d = np.maximum(d, np.abs(testa(p)) - 0.022)
        for y in (3.36, 3.46, 3.56):
            d = np.minimum(d, anello(p, (0, y, 0), 1, 0.125, 0.022))
        return d, {"gemma": np.ones(len(p)), "resta": np.ones(len(p))}
    return unisci(superficie(f, (-0.90, -0.78, -0.78), (0.90, 0.78, 0.78), 0.029), superficie(f, (-0.22, 3.25, -0.22), (0.22, 3.66, 0.22), 0.018))


FORME = {"pugno": lambda: superficie(*pugno()), "palmo": lambda: superficie(*palmo()), "ala": ala, "petalo": petalo, "lancia": lancia,
        "drago_testa": drago_testa, "drago_corpo": drago_corpo, "drago_zampa": drago_zampa, "drago_coda": drago_coda, "maglio": maglio, "maglio_brace": maglio_brace}
for _g in (1, 2, 3, 4):
    FORME["spada_%d" % _g] = lambda g=_g: spada(g)
    FORME["pugnale_%d" % _g] = lambda g=_g: pugnale(g)


# ------------------------------------------------------------------ file e anteprima
def scrivi_glb(dove, forme):
    buf = bytearray(); viste = []; acc = []; mesh = []; nodi = []
    def metti(dati, tipo, comp, bersaglio, limiti=None):
        while len(buf) % 4:
            buf.append(0)
        viste.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(dati.tobytes()), "target": bersaglio})
        buf.extend(dati.tobytes())
        a = {"bufferView": len(viste) - 1, "componentType": comp, "count": len(dati) if dati.ndim > 1 else dati.size, "type": tipo}
        if limiti is not None:
            a["min"], a["max"] = [[float(x) for x in q] for q in limiti]
        if comp == 5121 and tipo == "VEC4":
            a["normalized"] = True
        acc.append(a)
        return len(acc) - 1
    for nome, forma in forme.items():
        p, n, c, f = forma[:4]
        pf = p.astype("<f4")
        attr = {"POSITION": metti(pf, "VEC3", 5126, 34962, (pf.min(0), pf.max(0))), "NORMAL": metti(n.astype("<f4"), "VEC3", 5126, 34962),
                "COLOR_0": metti(np.round(c * 255).astype(np.uint8), "VEC4", 5121, 34962)}
        if len(forma) > 4:
            attr["TEXCOORD_0"] = metti(forma[4].astype("<f4"), "VEC2", 5126, 34962)
        if len(forma) > 5:                                                    # la seconda UV: numeri che servono allo shader (obelischi.py)
            attr["TEXCOORD_1"] = metti(forma[5].astype("<f4"), "VEC2", 5126, 34962)
        assert len(p) < 65535, nome
        ind = metti(f.reshape(-1).astype("<u2"), "SCALAR", 5123, 34963)
        mesh.append({"name": nome, "primitives": [{"attributes": attr, "indices": ind}]})
        nodi.append({"name": nome, "mesh": len(mesh) - 1})
    while len(buf) % 4:
        buf.append(0)
    g = {"asset": {"version": "2.0", "generator": "scolpisci.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodi)))}], "nodes": nodi, "meshes": mesh, "accessors": acc, "bufferViews": viste,
            "buffers": [{"byteLength": len(buf)}]}
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    with open(dove, "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(buf)))
        fh.write(struct.pack("<II", len(j), 0x4E4F534A) + j)
        fh.write(struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))


def foto(dove, nome, forma, lato=420):
    """Tre viste ombreggiate alla buona, per vedere la forma senza accendere il gioco."""
    from PIL import Image
    p, n, c, f = forma[:4]
    zeta = nome in ("pugno", "palmo") or nome.startswith("drago")
    viste = [(200, 18), (150, 25), (20, 20)] if zeta else [(0, 0), (40, 15), (90, 0)]
    tela = np.zeros((lato, lato * len(viste), 3), np.uint8) + 24
    centro = (p.min(0) + p.max(0)) / 2; scala = lato * 0.92 / np.linalg.norm(p.max(0) - p.min(0))
    for iv, (yaw, su) in enumerate(viste):
        a, b = np.radians(yaw), np.radians(su)
        if zeta:                                       # z in alto
            guarda = V(np.sin(a) * np.cos(b), np.cos(a) * np.cos(b), -np.sin(b)); alto = V(0, 0, 1)
        else:
            guarda = V(-np.sin(a) * np.cos(b), -np.sin(b), -np.cos(a) * np.cos(b)); alto = V(0, 1, 0)
        ds = np.cross(guarda, alto); ds /= np.linalg.norm(ds); up = np.cross(ds, guarda)
        q = p - centro
        x = q @ ds * scala + lato / 2; y = lato / 2 - q @ up * scala; z = q @ guarda
        L = up * 0.7 - guarda * 0.6 - ds * 0.4; L /= np.linalg.norm(L)
        tono = (0.25 + 0.75 * np.clip(n @ L, 0, 1)) * (0.35 + 0.65 * c[:, 0])
        bordo = np.clip(1 + n @ guarda, 0, 1) ** 2
        rgb = np.stack([tono * 235 + bordo * 40, tono * (200 * c[:, 1] + 90 * (1 - c[:, 1])), tono * (150 * c[:, 1] + 40 * (1 - c[:, 1]))], 1) * (0.25 + 0.75 * c[:, 3:4])
        prof = np.full((lato, lato), 1e9); im = np.zeros((lato, lato, 3)) + 24
        for t in f:
            xx, yy = x[t], y[t]
            x0, x1 = int(max(np.floor(xx.min()), 0)), int(min(np.ceil(xx.max()), lato - 1)); y0, y1 = int(max(np.floor(yy.min()), 0)), int(min(np.ceil(yy.max()), lato - 1))
            det = (yy[1] - yy[2]) * (xx[0] - xx[2]) + (xx[2] - xx[1]) * (yy[0] - yy[2])
            if abs(det) < 1e-9 or x1 < x0 or y1 < y0:
                continue
            gy, gx = np.mgrid[y0:y1 + 1, x0:x1 + 1]
            u = ((yy[1] - yy[2]) * (gx - xx[2]) + (xx[2] - xx[1]) * (gy - yy[2])) / det; w = ((yy[2] - yy[0]) * (gx - xx[2]) + (xx[0] - xx[2]) * (gy - yy[2])) / det
            v = 1 - u - w; ok = (u >= -1e-3) & (w >= -1e-3) & (v >= -1e-3)
            zz = u * z[t[0]] + w * z[t[1]] + v * z[t[2]]
            ok &= zz < prof[y0:y1 + 1, x0:x1 + 1]
            if ok.any():
                prof[y0:y1 + 1, x0:x1 + 1][ok] = zz[ok]
                im[y0:y1 + 1, x0:x1 + 1][ok] = (u[..., None] * rgb[t[0]] + w[..., None] * rgb[t[1]] + v[..., None] * rgb[t[2]])[ok]
        tela[:, iv * lato:(iv + 1) * lato] = np.clip(im, 0, 255)
    os.makedirs(dove, exist_ok=True)
    Image.fromarray(tela).save(os.path.join(dove, nome + ".png"))


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--uscita", default=USCITA)
    o = a.parse_args()
    nomi = [x for x in o.solo.split(",") if x] or list(FORME)
    fatte = {}
    for nome in nomi:
        fatte[nome] = FORME[nome]()
        print("%-10s %5d vertici %5d triangoli" % (nome, len(fatte[nome][0]), len(fatte[nome][3])), flush=True)
        if o.foto:
            foto(o.foto, nome, fatte[nome])
    if not o.solo:
        scrivi_glb(o.uscita, fatte)
        print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB")


if __name__ == "__main__":
    main()
