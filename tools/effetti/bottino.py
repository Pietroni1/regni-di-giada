#!/usr/bin/env python3
"""Il bottino: quello che cade a terra e che si tiene nella borsa, scolpito come gli oggetti del mondo (oggetti.py) ma in piccolo.

    python3 tools/effetti/bottino.py                                      scrive godot/modelli/bottino.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/bottino.py --solo zucca,tomo --foto cartella    l'anteprima di quelli detti
    python3 tools/effetti/bottino.py --solo zucca --dentro                li rifà dentro il file, senza toccare gli altri
    … --tieni CARTELLA --insieme 3    come in oggetti.py

Sono grandi come si vedono in gioco, non come sarebbero davvero: una chiave è lunga quaranta centimetri, sennò dalla visuale di chi gioca è un puntino. Tre materie a pezzo, con i colori dei vertici
di sempre (R luce nelle pieghe, G = 0 la seconda, B spigolo, A = 0 la terza); i colori glieli dà chi li usa (godot/script/oggetto_terra.gd, tabella COSE).
Assi come nel gioco: y in alto, si poggia a y = 0, il davanti verso +z.
"""
import json
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from oggetti import _ciottolo, _verso, principale  # noqa: E402
from ossa import _teschio  # noqa: E402
from rada import insieme5, scolpisci_fine  # noqa: E402
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, giro, scatola, togli  # noqa: E402
from statue import Pezzi, _volto, consuma, fra, leggi_glb, liscio, ovale, rumore, specchia  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "bottino.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "bottino.json")
T = 2 * np.pi


def _fai(f, mn, mx, passo=0.0045, triangoli=2600, luce=(0.008, 0.025, 0.07), largo=0.012, intera=40, colori=0.35):
    return scolpisci_fine(f, mn, mx, passo, triangoli, luce=luce, largo=largo, intera=intera, peso_colori=colori)


def _di(*voci):
    """(distanza, materia) → la più vicina: 0 la prima materia, 1 la seconda, 2 la terza."""
    d = np.full(len(voci[0][0]), 9.0); m = np.zeros(len(d))
    for s, k in voci:
        m = np.where(s < d, k, m); d = np.minimum(d, s)
    return d, {"gemma": (m == 1).astype(float), "rupe": (m == 2).astype(float), "resta": np.ones(len(d))}


def _cordone(p, punti, r, giri=26.0):
    """Un cordoncino ritorto lungo una curva."""
    q = curva([tuple(x) for x in punti], [r] * len(punti), 5); pt, rg = q
    s = 0.0; d = np.full(len(p), 9.0)
    for i in range(len(pt) - 1):
        a, b = V(*pt[i]), V(*pt[i + 1]); ab = b - a; l = np.linalg.norm(ab)
        if l < 1e-6:
            continue
        t = np.clip(((p - a) @ ab) / (l * l), 0, 1); w = p - a - t[:, None] * ab
        u = _verso(np.cross(ab, V(0.31, 0.87, 0.38))); v = np.cross(ab / l, u)
        an = np.arctan2(w @ v, w @ u)
        d = np.minimum(d, np.linalg.norm(w, axis=1) - rg[i] * (1 + 0.16 * np.cos(2 * an + T * giri * (s + t * l))))
        s += l
    return d


def _nappa(p, da, verso, lunga, r):
    """Una nappa: la testa legata e i fili che si aprono."""
    v = _verso(verso); a = V(*da); u = _verso(np.cross(v, V(0.3, 0.2, 0.9))); w = np.cross(v, u)
    q = p - a; t = q @ v; an = np.arctan2(q @ w, q @ u); rr = np.linalg.norm(q - t[:, None] * v, axis=1)
    k = np.clip(t / lunga, 0, 1)
    fili = np.maximum(np.maximum(rr - r * (0.62 + 0.45 * k ** 0.7) * (1 + 0.07 * np.cos(an * 11 + k * 3)), t - lunga * (1 - 0.05 * np.cos(an * 7))), 0.16 * lunga - t) * 0.8
    testa = ellissoide(p, a + v * lunga * 0.08, (r * 0.72,) * 3)
    lega = np.maximum(np.abs(rr - r * 0.62) - r * 0.16, np.abs(t - lunga * 0.20) - r * 0.16)
    return np.minimum(np.minimum(fili, testa), lega)


def _tratto(p, a, b):
    ab = b - a; t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1); return np.linalg.norm(p - a - t[:, None] * ab, axis=1)


# ------------------------------------------------------------------ pozioni, carte, sigilli
# ------------------------------------------------------------------ superfici esatte: le cose sottili (petali, valve, lame) scolpite a cubetti vengono seghettate
def _colori(n, materia=0, luce=1.0, spigolo=0.0):
    c = np.ones((n, 4)); c[:, 0] = luce; c[:, 1] = 0.0 if materia == 1 else 1.0; c[:, 2] = spigolo; c[:, 3] = 0.0 if materia == 2 else 1.0; return c


def _verso_giusto(P, Q, F):
    """I triangoli girati dalla parte della loro normale."""
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]; g = np.einsum("ij,ij->i", np.cross(b - a, c - a), Q[F].mean(1)) < 0; F = F.copy(); F[g] = F[g][:, [0, 2, 1]]
    return F[np.linalg.norm(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), axis=1) > 1e-10]


def _griglia(P, Q, C):
    """Una rete (nv+1, nu+1, 3) di punti con le sue normali."""
    nv, nu = P.shape[0] - 1, P.shape[1] - 1; i = (np.arange(nv)[:, None] * (nu + 1) + np.arange(nu)[None]).ravel(); F = np.vstack([np.stack([i, i + 1, i + nu + 1], 1), np.stack([i + 1, i + nu + 2, i + nu + 1], 1)])
    P, Q, C = P.reshape(-1, 3), Q.reshape(-1, 3), C.reshape(-1, 4); return P, Q, C, _verso_giusto(P, Q, F), np.zeros((len(P), 2))


def _normali(P):
    du, dv = np.gradient(P, axis=1), np.gradient(P, axis=0); n = np.cross(du, dv); l = np.linalg.norm(n, axis=2, keepdims=True); return n / np.maximum(l, 1e-9)


def _lamina(punto, nu, nv, spesso, sopra=0, sotto=0, luce=None, girata=False):
    """Una lamina curva: punto(u, v) (u, v da 0 a 1) è la faccia di sopra; quella di sotto sta a `spesso` (numero o funzione di u, v), e gli orli si chiudono."""
    u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); P = np.stack(punto(u, v), 2); Q = _normali(P)
    # dove la rete si stringe in un punto la normale non c'è: vale quella della fila accanto
    for r, q in ((0, 1), (-1, -2)):
        if np.linalg.norm(P[r] - P[r][:1], axis=1).max() < 1e-6:
            Q[r] = Q[q]
    if girata:
        Q = -Q
    sp = spesso(u, v) if callable(spesso) else np.full(u.shape, float(spesso)); S = P - Q * sp[..., None]; bo = np.maximum(liscio(0.86, 1.0, np.abs(u * 2 - 1)), liscio(0.88, 1.0, v)); li = np.ones(u.shape) if luce is None else luce(u, v)
    def col(m, l):
        c = _colori(u.size, m).reshape(u.shape + (4,)); c[..., 0] = l; c[..., 2] = bo; return c
    pezzi = [_griglia(P, Q, col(sopra, li)), _griglia(S, -Q, col(sotto, 0.55 * li + 0.15))]
    for A, B in ((P[:, 0], S[:, 0]), (P[:, -1], S[:, -1]), (P[-1], S[-1]), (P[0], S[0])):                              # gli orli
        g = np.stack([A, B], 0); n = np.cross(B - A, np.gradient(A, axis=0)); l = np.linalg.norm(n, axis=1, keepdims=True); n = n / np.maximum(l, 1e-9); c = P.reshape(-1, 3).mean(0); n = np.where(((A - c) * n).sum(1, keepdims=True) < 0, -n, n)
        if l.max() > 1e-9:
            k = _colori(2 * len(A), sopra, 0.9, 1.0).reshape(2, len(A), 4); pezzi.append(_griglia(g, np.stack([n, n], 0), k))
    return insieme5(*pezzi)


def _tornio(profilo, n, materia=0):
    """Un pezzo girato al tornio attorno a y: profilo (raggio, altezza) dal basso in alto; dove la linea piega più di 35 gradi resta lo spigolo."""
    pr = np.array(profilo, float); a = np.linspace(0, T, n + 1); d = np.diff(pr, axis=0); no = np.stack([d[:, 1], -d[:, 0]], 1); no /= np.maximum(np.linalg.norm(no, axis=1, keepdims=True), 1e-9); pezzi = []
    for i in range(len(d)):
        q = [no[i], no[i]]
        if i > 0 and no[i] @ no[i - 1] > 0.82:
            q[0] = _verso(np.array([*(no[i] + no[i - 1]), 0]))[:2]
        if i < len(d) - 1 and no[i] @ no[i + 1] > 0.82:
            q[1] = _verso(np.array([*(no[i] + no[i + 1]), 0]))[:2]
        P = np.stack([np.stack([pr[i + k][0] * np.cos(a), np.full(n + 1, pr[i + k][1]), pr[i + k][0] * np.sin(a)], 1) for k in (0, 1)]); Q = np.stack([np.stack([q[k][0] * np.cos(a), np.full(n + 1, q[k][1]), q[k][0] * np.sin(a)], 1) for k in (0, 1)])
        pezzi.append(_griglia(P, Q, _colori(2 * n + 2, materia).reshape(2, n + 1, 4)))
    return insieme5(*pezzi)


def _palla(c, r, n=20, materia=0, schiaccia=(1, 1, 1)):
    k = np.array(schiaccia, float); m = _tornio([(np.sin(t) * 1.0 + 1e-6 * 0, -np.cos(t)) for t in np.linspace(0, np.pi, n // 2 + 1)], n, materia); Q = m[1] / k; return m[0] * k * r + V(*c), Q / np.linalg.norm(Q, axis=1, keepdims=True), m[2], m[3], m[4]


def _posa(forma, G, dove=(0, 0, 0), misura=1.0):
    """Girata e messa al suo posto (stesso verso delle forme scolpite: q = (p - dove) @ G)."""
    return (forma[0] * misura @ G.T + V(*dove), forma[1] @ G.T, *forma[2:])


def _strisce(linee, materia=0, piega=(), luce=1.0):
    """Facce piane tra una linea di punti e la seguente, ognuna col suo spigolo vivo: lame, schegge."""
    pezzi = []
    for i in range(len(linee) - 1):
        A, B = np.array(linee[i], float), np.array(linee[i + 1], float); n = np.cross(B - A, np.gradient(A, axis=0)); m = np.nan_to_num(n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)); m = _verso(m.sum(0))[None].repeat(len(A), 0) * 0.65 + m * 0.35; m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
        g = np.stack([A, B * 0.12 + A * 0.88, A * 0.12 + B * 0.88, B], 0); c = _colori(4 * len(A), materia, 0.55 if i in piega else luce).reshape(4, len(A), 4); c[0, :, 2] = c[3, :, 2] = 0.0 if i in piega else 1.0; pezzi.append((g, m, c))
    return pezzi


def zucca():
    """La fiaschetta di zucca di chi viaggia: due pance laccate, il tappo, il cordone annodato in vita con le due nappe."""
    def f(p):
        x, y, z = p.T; a = np.arctan2(z, x); r = np.hypot(x, z)
        s = fondi(ellissoide(p, (0, 0.150, 0), (0.158, 0.150, 0.158)), ellissoide(p, (0, 0.350, 0), (0.098, 0.092, 0.098)), 0.050)
        s = fondi(s, capsula(p, V(0, 0.415, 0), V(0.010, 0.478, 0), 0.037, 0.029), 0.030)
        s = s + 0.0034 * np.cos(a * 8) * liscio(0.03, 0.11, r) * (1 - liscio(0.40, 0.45, y)); s = -fondi(-s, y - 0.004, 0.012)
        labbro = anello(p, (0.010, 0.480, 0), 1, 0.027, 0.010)
        tappo = np.maximum(capsula(p, V(0.010, 0.482, 0), V(0.016, 0.540, 0), 0.024, 0.031), y - 0.548) + 0.0015 * (rumore(p, 60, 2) - 0.5)
        co = np.minimum(anello(p, (0, 0.264, 0), 1, 0.090, 0.0130), anello(p, (0, 0.290, 0), 1, 0.086, 0.0130)) + 0.0020 * np.cos(a * 24 + y * 210)
        nodo = np.minimum(anello(p, (0.026, 0.280, 0.106), 2, 0.024, 0.0105), anello(p, (-0.022, 0.284, 0.106), 2, 0.022, 0.0105)); nodo = np.minimum(nodo, ellissoide(p, (0.002, 0.274, 0.110), (0.017, 0.019, 0.017)))
        code = np.minimum(_cordone(p, [(0.004, 0.268, 0.112), (0.034, 0.214, 0.158), (0.044, 0.150, 0.172)], 0.0090), _cordone(p, [(0.0, 0.268, 0.112), (-0.030, 0.226, 0.152), (-0.046, 0.180, 0.166)], 0.0090))
        na = np.minimum(_nappa(p, (0.044, 0.152, 0.172), (0.05, -1, 0.05), 0.085, 0.021), _nappa(p, (-0.046, 0.182, 0.166), (-0.06, -1, 0.10), 0.080, 0.020))
        return _di((np.minimum(s, labbro), 0), (np.minimum(np.minimum(co, nodo), np.minimum(code, na)), 1), (tappo, 2))
    return _fai(f, (-0.18, -0.01, -0.18), (0.18, 0.56, 0.21), 0.0050, 3400)


def _spirale(q, r0, passo):
    """Quanto un rotolo di fogli è inciso sui fianchi: 0 sul foglio, 1 nella fessura fra un giro e l'altro."""
    r = np.hypot(q[:, 0], q[:, 1]); a = np.arctan2(q[:, 1], q[:, 0]) / T
    return 0.5 + 0.5 * np.cos(T * (r / passo - a)), r


def rotolo():
    """Una pergamena legata: i fogli arrotolati sul bastone, un lembo che si apre, il nastro col suo nodo e il sigillo di lacca."""
    def f(p):
        x, y, z = p.T; c = V(0, 0.066, 0); q = np.stack([z, y - 0.066], 1); g, r = _spirale(q, 0.0, 0.0125)
        rot = np.maximum(r - 0.062 - 0.0014 * np.cos(x * 40), np.abs(x) - 0.190 + 0.0075 * g * liscio(0.012, 0.02, r)); rot = consuma(rot, p, 0.0025, 12, 3)
        h = 0.0075 + 0.055 * np.clip((z - 0.115) / 0.075, 0, 1) ** 2                                      # il lembo aperto, che si arriccia in punta
        lembo = np.maximum(np.maximum((np.abs(y - h) - 0.0036) * 0.72, np.abs(x) - 0.180 + 0.004 * np.sin(z * 60)), np.maximum(-z, z - 0.190))
        # sul lembo, i segni a pennello (scavati appena: il nero lo fa la piega)
        for k in range(4):
            xx = -0.12 + 0.08 * k; seg = np.minimum(_tratto(p[:, (0, 2)], V(xx - 0.018, 0.085), V(xx + 0.016, 0.092 + 0.01 * (k % 2))), _tratto(p[:, (0, 2)], V(xx, 0.075), V(xx - 0.006 + 0.012 * (k % 3), 0.120)))
            lembo = np.where(y > h, np.maximum(lembo, 0.0032 - seg * 0.6 - 0.001), lembo)
        aste = np.minimum(np.maximum(np.hypot(y - 0.066, z) - 0.020, np.abs(x) - 0.235), np.minimum(ellissoide(p, (0.245, 0.066, 0), (0.024, 0.034, 0.034)), ellissoide(p, (-0.245, 0.066, 0), (0.024, 0.034, 0.034))))
        nas = np.maximum(np.abs(r - 0.0645) - 0.0045, np.abs(x + 0.006 * np.sin(np.arctan2(y - 0.066, z) * 2)) - 0.024) + 0.0012 * np.cos(x * 420)
        vn = _verso(V(0, 0.66, 0.75)); w = p - V(0.002, 0.066, 0) - vn * 0.069; t = w @ vn; rr = np.linalg.norm(w - t[:, None] * vn, axis=1)
        cera = np.maximum(rr - 0.030 - 0.006 * rumore(p, 40, 5), np.abs(t) - 0.0085); cera = np.maximum(cera, -np.maximum(np.abs(rr - 0.017) - 0.0030, 0.0035 - t)); cera = np.maximum(cera, -np.maximum(rr - 0.0065, 0.0035 - t))
        nodo = np.minimum(_cordone(p, [(0.0, 0.10, 0.056), (0.045, 0.060, 0.092), (0.062, 0.018, 0.118)], 0.0085, 12), _cordone(p, [(0.0, 0.10, 0.056), (-0.040, 0.066, 0.088), (-0.070, 0.020, 0.100)], 0.0085, 12))
        return _di((np.minimum(rot, lembo), 0), (np.minimum(np.minimum(nas, cera), nodo), 1), (aste, 2))
    return _fai(f, (-0.28, -0.005, -0.08), (0.28, 0.15, 0.21), 0.0042, 3400, largo=0.010)


def tomo():
    """Un tomo cucito a mano: la copertina di tela, le pagine che non stanno più pari, i punti di filo sul dorso, il cartiglio e un segnalibro."""
    G = giro(1, -14)
    def f(p):
        q = p @ G; x, y, z = q.T
        alza = 0.030 * np.clip((x - 0.02) / 0.12, 0, 1) ** 2 * np.clip((z + 0.02) / 0.17, 0, 1) ** 2                 # un angolo si solleva
        cop1 = scatola(np.stack([x, y - alza, z], 1), (0, 0.079, 0), (0.135, 0.0065, 0.180), 0.005) * 0.85; cop0 = scatola(q, (0, 0.0075, 0), (0.135, 0.0070, 0.180), 0.005)
        dorso = scatola(q, (-0.131, 0.043, 0), (0.0065, 0.041, 0.180), 0.005)
        fo = 0.0030 * np.sign(np.sin(y * 640)) * 0.5 + 0.004 * rumore(np.stack([y * 9, z * 0.3, x * 0.3], 1), 14.0, 4)
        pag = np.maximum(scatola(q, (-0.004, 0.043 + 0.0, 0), (0.127, 0.031, 0.171), 0.003) + 0.0, -1.0) + np.where(np.maximum(np.abs(x) - 0.11, np.abs(z) - 0.155) > 0, fo * 0.8, 0.0)
        filo = np.full(len(p), 9.0)
        for zz in (-0.135, -0.050, 0.050, 0.135):
            filo = np.minimum(filo, catena(q, [(-0.098, 0.087, zz), (-0.139, 0.087, zz), (-0.139, 0.0, zz), (-0.098, 0.0, zz)], [0.0042] * 4))
        filo = np.minimum(filo, catena(q, [(-0.098, 0.087, -0.178), (-0.098, 0.087, 0.178)], [0.0042] * 2))
        car = scatola(np.stack([x, y - alza, z], 1), (0.030, 0.087, -0.045), (0.034, 0.0045, 0.105), 0.002) * 0.85
        for k in range(3):                                                                                       # tre segni sul cartiglio
            zz = -0.105 + 0.052 * k; a = np.minimum(_tratto(q[:, (0, 2)], V(0.012, zz), V(0.048, zz + 0.006)), np.minimum(_tratto(q[:, (0, 2)], V(0.030, zz - 0.014), V(0.026 + 0.008 * (k % 2), zz + 0.024)), _tratto(q[:, (0, 2)], V(0.014, zz + 0.020), V(0.046, zz + 0.016 - 0.008 * k))))
            car = np.where(y > 0.085, np.maximum(car, 0.0036 - a), car)
        seg = np.maximum(np.abs(np.hypot(y - 0.050, (z - 0.175) * 0.8) - 0.040) - 0.0028, np.maximum(np.abs(x - 0.055) - 0.012, 0.172 - z)) * 0.8
        seg = np.minimum(seg, _nappa(q, (0.055, 0.012, 0.205), (0.1, -0.12, 1), 0.052, 0.013))
        return _di((np.minimum(np.minimum(cop0, cop1), dorso) + 0.0010 * np.cos(x * 900) * np.cos(z * 900), 0), (pag, 1), (np.minimum(np.minimum(filo, car), seg), 2))
    return _fai(f, (-0.21, -0.008, -0.24), (0.21, 0.135, 0.29), 0.0044, 3800, luce=(0.006, 0.02, 0.06))


def sigillo():
    """Un sigillo di bronzo: in cima, per impugnarlo, un teschio con le corna; attorno alle facce la cornice, sotto resta il rosso dell'ultima volta."""
    def f(p):
        x, y, z = p.T; ax, az = np.abs(x), np.abs(z)
        b = scatola(p, (0, 0.072, 0), (0.108, 0.072, 0.108), 0.010); fac = np.maximum(ax, az)
        b = np.maximum(b, -(np.maximum(np.maximum(np.abs(np.minimum(ax, az)) - 0.080, np.abs(y - 0.078) - 0.046), 0.101 - fac)))          # lo specchio di ogni faccia
        a = np.minimum(ax, az) * np.sign(np.where(ax > az, z * np.sign(x), -x * np.sign(z))); v = y - 0.078                              # e dentro, un meandro
        me = np.minimum(np.minimum(np.abs(np.maximum(np.abs(a), np.abs(v) * 1.7) - 0.062), np.abs(np.maximum(np.abs(a + 0.006), np.abs(v) * 1.7) - 0.036)), np.maximum(np.abs(a) - 0.010, np.abs(v) - 0.006))
        b = np.minimum(b, np.maximum(scatola(p, (0, 0.078, 0), (0.105, 0.046, 0.105), 0.002), me - 0.0052))
        gr = np.minimum(scatola(p, (0, 0.150, 0), (0.094, 0.010, 0.094), 0.005), scatola(p, (0, 0.166, 0), (0.078, 0.010, 0.078), 0.005))
        # il teschio posa i denti sulla base; le corna escono dalle tempie, a cerchi
        k = 0.90; c = V(0, 0.254, -0.006); te = np.maximum(_teschio(((p - c) @ giro(0, -20)) / k).fine()[0] * k, 0.170 - y)          # guarda un poco in su: lo si vede da sopra
        s = np.stack([ax, y, z], 1); pt, rg = curva([(0.040, 0.292, 0.012), (0.086, 0.312, 0.010), (0.122, 0.352, 0.016), (0.126, 0.410, 0.034), (0.108, 0.446, 0.050)], [0.022, 0.021, 0.017, 0.011, 0.002], 5)
        co = catena(s, pt, rg); giri = np.linalg.norm(s - V(0.060, 0.300, 0.012), axis=1); co = co + 0.0022 * np.cos(giri * 330) * liscio(0.02, 0.05, giri) * (1 - liscio(0.13, 0.17, giri))
        s = fondi(np.minimum(b, gr), fondi(te, co, 0.008), 0.004); s = consuma(s, p, 0.0024, 14, 6)
        pasta = scatola(p, (0, 0.006, 0), (0.1095, 0.0085, 0.1095), 0.006) + 0.003 * (rumore(p, 40, 7) - 0.4)
        cor = np.minimum(anello(p, (0, 0.182, 0), 1, 0.084, 0.0065) + 0.0015 * np.cos(np.arctan2(z, x) * 40), _cordone(p, [(0.058, 0.184, 0.060), (0.100, 0.176, 0.106), (0.112, 0.120, 0.120)], 0.0065))
        cor = np.minimum(cor, _nappa(p, (0.112, 0.122, 0.120), (0.06, -1, 0.06), 0.082, 0.018))
        return _di((s, 0), (np.minimum(pasta, cor), 1))
    return _fai(f, (-0.155, -0.008, -0.14), (0.155, 0.462, 0.15), 0.0044, 5200, luce=(0.006, 0.02, 0.06))


def chiave():
    """La chiave di una Prova: la testa a nuvola con la gemma, il fusto ad anelli, il pettine; legata alla testa, la striscia di carta di chi l'ha benedetta."""
    def f(p):
        x, y, z = p.T; q = p - V(0, 0.030, 0)
        nu = np.minimum(anello(q, (0, 0, 0.150), 1, 0.060, 0.0195), anello(np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1), (0.070, 0, 0.092), 1, 0.037, 0.0165))
        nu = fondi(nu, ellissoide(np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1), (0.070, 0, 0.092), (0.016, 0.013, 0.016)), 0.004); nu = fondi(nu, ellissoide(q, (0, 0, 0.222), (0.020, 0.014, 0.022)), 0.012)
        gr = ellissoide(q, (0, 0, 0.150), (0.036, 0.026, 0.036))
        fu = capsula(q, V(0, 0, 0.075), V(0, 0, -0.205), 0.0195, 0.0175)
        for zz, r in ((0.060, 0.032), (0.038, 0.027), (-0.075, 0.026), (-0.202, 0.026)):
            fu = np.minimum(fu, ellissoide(q, (0, 0, zz), (r, r, 0.0085)))
        den = np.minimum(scatola(q, (0.044, 0, -0.168), (0.034, 0.0100, 0.0135), 0.003), scatola(q, (0.038, 0, -0.126), (0.028, 0.0100, 0.0125), 0.003))
        den = np.minimum(den, np.minimum(scatola(q, (0.070, 0, -0.156), (0.009, 0.0100, 0.026), 0.003), scatola(q, (0.058, 0, -0.112), (0.008, 0.0100, 0.022), 0.003)))
        den = np.maximum(den, -scatola(q, (0.044, 0, -0.147), (0.012, 0.05, 0.005), 0.001))
        s = np.minimum(fondi(nu, fu, 0.010), den) + 0.0012 * (rumore(p, 45, 8) - 0.5)
        c = q @ giro(1, 24); u, w = c[:, 0] + 0.082, c[:, 2] - 0.030                                             # la striscia: pende dalla testa e posa a terra, con una piega
        h = -0.018 + 0.010 * np.sin(w * 38) + 0.024 * np.clip((w - 0.03) / 0.05, 0, 1)
        car = np.maximum(np.abs(c[:, 1] - h) - 0.0034, np.maximum(np.abs(u) - 0.033, np.abs(w + 0.045) - 0.115)) * 0.85
        for k in range(3):
            zz = -0.120 + 0.055 * k; a = np.minimum(_tratto(np.stack([u, w], 1), V(-0.018, zz), V(0.018, zz + 0.008)), _tratto(np.stack([u, w], 1), V(0.0, zz - 0.016), V(0.006 * (k - 1), zz + 0.026)))
            car = np.where(c[:, 1] > h, np.maximum(car, 0.0030 - a), car)
        lega = _cordone(q, [(-0.030, 0.012, 0.100), (-0.055, 0.016, 0.075), (-0.074, 0.006, 0.050)], 0.0065)
        return _di((s, 0), (gr, 1), (np.minimum(car, lega), 2))
    return _fai(f, (-0.18, -0.002, -0.235), (0.12, 0.075, 0.255), 0.0036, 3600, luce=(0.005, 0.018, 0.05), largo=0.009)


# ------------------------------------------------------------------ gli arnesi di chi migliora gli oggetti
def cote():
    """La pietra per affilare, consumata in mezzo da chi c'era prima, nel suo ceppo coi piedini; sopra, ancora l'acqua."""
    def f(p):
        x, y, z = p.T
        pi = scatola(p, (0, 0.092, 0), (0.158, 0.040, 0.056), 0.007); pi = np.maximum(pi, y - 0.132 + 0.020 * np.exp(-(x / 0.085) ** 2)); pi = consuma(pi, p, 0.003, 14, 9) + 0.0010 * (rumore(p, 90, 10) - 0.5)
        pi = np.maximum(pi, -scatola(p @ giro(1, 12), (0.128, 0.150, 0.0), (0.0035, 0.030, 0.09), 0.002))                              # una scheggiatura
        ce = scatola(p, (0, 0.050, 0), (0.200, 0.024, 0.078), 0.007); ce = np.minimum(ce, scatola(np.stack([np.abs(x), y, z], 1), (0.150, 0.016, 0), (0.022, 0.018, 0.084), 0.006))
        ce = np.minimum(ce, scatola(np.stack([np.abs(x), y, z], 1), (0.176, 0.080, 0), (0.012, 0.012, 0.058), 0.004)); ce = ce + 0.0016 * np.cos((z + 0.012 * rumore(p * V(3, 1, 1), 8, 11)) * 330) * (np.abs(y - 0.05) < 0.03)
        ac = np.maximum(scatola(p, (0.0, 0.1155, 0.0), (0.105, 0.0035, 0.052), 0.002), (np.hypot(x / 0.080, z / 0.040) - 1 - 0.35 * (rumore(p, 30, 11) - 0.5)) * 0.040)
        return _di((pi, 0), (ac, 1), (ce, 2))
    return _fai(f, (-0.215, -0.004, -0.095), (0.215, 0.145, 0.095), 0.0042, 2600)


def scalpello():
    """Scalpello e mazzuolo, posati uno sull'altro."""
    def f(p):
        a = (p - V(0.0, 0.0, 0.0)) @ giro(1, 32); b = (p - V(0.01, 0, 0.0)) @ giro(1, -38)
        # il mazzuolo: testa a botte con due cerchi, il manico un po' storto
        q = a - V(0, 0.052, 0.115); r = np.hypot(q[:, 1], q[:, 2]); te = np.maximum(r - 0.052 + 0.22 * q[:, 0] ** 2 / 0.052 * 0.6, np.abs(q[:, 0]) - 0.082); te = consuma(te, p, 0.003, 16, 12)
        ce = np.maximum(np.abs(r - 0.0505) - 0.0045, np.abs(np.abs(q[:, 0]) - 0.050) - 0.010)
        ma = catena(a, [(0, 0.052, 0.155), (0.004, 0.050, 0.02), (0.0, 0.034, -0.12), (0.004, 0.026, -0.215)], [0.015, 0.0155, 0.017, 0.021], 0.01) + 0.0012 * np.cos(np.arctan2(a[:, 1] - 0.04, a[:, 0]) * 7 + a[:, 2] * 30)
        # lo scalpello: la lama svasata, il fusto a otto facce, il codolo nel legno, la ghiera
        h = 0.020 + 0.30 * np.clip(b[:, 2] + 0.02, 0, 1) * 0.0; q = b - V(0, 0.024, 0) - V(0, 0, 0); q = q @ giro(0, 0)
        ax, ay = np.abs(q[:, 0]), np.abs(q[:, 1]); ott = np.maximum(np.maximum(ax, ay), (ax + ay) * 0.7071)
        fu = np.maximum(ott - 0.0125, np.maximum(-0.005 - q[:, 2], q[:, 2] - 0.15)); l = np.clip((q[:, 2] - 0.13) / 0.10, 0, 1)
        la = np.maximum(np.maximum(ax - 0.012 - 0.026 * l ** 1.4, ay - 0.0125 * (1 - l) - 0.0016), np.maximum(0.125 - q[:, 2], q[:, 2] - 0.232 + 0.06 * ax)) * 0.85
        im = np.maximum(ott - 0.019 - 0.007 * np.sin(np.clip((q[:, 2] + 0.16) / 0.15, 0, 1) * np.pi), np.maximum(-0.165 - q[:, 2], q[:, 2] + 0.012)); im = np.minimum(im, ellissoide(q, (0, 0, -0.163), (0.021, 0.021, 0.012)))
        gh = np.maximum(np.abs(np.hypot(q[:, 0], q[:, 1]) - 0.0185) - 0.0045, np.abs(q[:, 2] + 0.012) - 0.011)
        return _di((np.minimum(fu, la), 0), (np.minimum(ce, gh), 1), (np.minimum(np.minimum(te, ma), im), 2))
    return _fai(f, (-0.20, -0.004, -0.23), (0.22, 0.115, 0.24), 0.0040, 3400)


# ------------------------------------------------------------------ gemme
def _taglio(q, facce):
    """Una pietra sfaccettata: l'incontro di tanti piani (normale, distanza)."""
    return np.max([q @ _verso(n) - k for n, k in facce], axis=0)


def _poliedro(facce, G, dove):
    """La stessa pietra, esatta: ogni faccia è piana e finisce in uno spigolo vivo (a scolpirla come il resto gli spigoli si arrotondano, e sembra una caramella)."""
    N = np.array([_verso(n) for n, _ in facce]); K = np.array([k for _, k in facce]); m = len(N)
    a, b, c = np.array([(i, j, k) for i in range(m) for j in range(i + 1, m) for k in range(j + 1, m)]).T; A = np.stack([N[a], N[b], N[c]], 1); buone = np.abs(np.linalg.det(A)) > 1e-4
    x = np.linalg.solve(A[buone], np.stack([K[a], K[b], K[c]], 1)[buone][..., None])[..., 0]; x = np.unique(np.round(x[(x @ N.T <= K + 1e-7).all(1)], 5), axis=0)
    P, Q, C, F = [], [], [], []; quanti = 0
    for n, k in zip(N, K):
        v = x[np.abs(x @ n - k) < 3e-5]
        if len(v) < 3:
            continue
        c = v.mean(0); u = _verso(v[0] - c); w = np.cross(n, u); v = v[np.argsort(np.arctan2((v - c) @ w, (v - c) @ u))]; r = len(v)
        orlo = c + (v - c) * (1 - 0.0045 / np.maximum(np.linalg.norm(v - c, axis=1), 0.012))[:, None]
        P.append(np.vstack([v, orlo, c[None]])); Q.append(np.tile(n, (2 * r + 1, 1))); C.append(np.array([[1, 1, 1, 1]] * r + [[1, 1, 0, 1]] * (r + 1), float))
        i = np.arange(r); s = (i + 1) % r; F.append(np.vstack([np.stack([i, s, r + s], 1), np.stack([i, r + s, r + i], 1), np.stack([r + i, r + s, np.full(r, 2 * r)], 1)]) + quanti); quanti += 2 * r + 1
    P, Q = np.vstack(P) @ G.T + V(*dove), np.vstack(Q) @ G.T; P[:, 1] -= P[:, 1].min()
    return P, Q, np.vstack(C), np.vstack(F), np.zeros((quanti, 2))


def gemma_rubino():
    """Taglio tondo: la tavola in alto, la corona, la punta sotto. Sta inclinato, com'è caduto."""
    fc = [((0, 1, 0), 0.062)]
    for i in range(8):
        a, b = T * i / 8, T * (i + 0.5) / 8
        fc += [((np.cos(a), 0.95, np.sin(a)), 0.108), ((np.cos(b), 1.75, np.sin(b)), 0.0930), ((np.cos(a), -1.05, np.sin(a)), 0.0985), ((np.cos(b), -0.86, np.sin(b)), 0.112), ((np.cos(a), 0, np.sin(a)), 0.146), ((np.cos(b), 0, np.sin(b)), 0.1475)]
    return _poliedro(fc, giro(2, 30) @ giro(0, -16), (0, 0.118, 0))


def gemma_zaffiro():
    """Taglio a gradini: lungo, a otto lati, tre gradoni verso la tavola."""
    fc = [((0, 0, 1), 0.068), ((0, 0, -1), 0.062)]
    for n, k in (((1, 0, 0), 0.096), ((0, 1, 0), 0.150), ((0.78, 0.62, 0), 0.146)):
        for sx in (1, -1):
            for sy in (1, -1):
                m = _verso(V(n[0] * sx, n[1] * sy, 0)); lati = [((m[0], m[1], 0), k), ((m[0], m[1], 0.62), (k + 0.62 * 0.026) / np.hypot(1, 0.62)), ((m[0], m[1], 1.45), (k + 1.45 * 0.040 - 0.004) / np.hypot(1, 1.45)), ((m[0], m[1], -0.95), (k + 0.95 * 0.012) / np.hypot(1, 0.95))]
                fc += [x for x in lati if not any(np.allclose(_verso(x[0]), _verso(y[0])) for y in fc)]
    return _poliedro(fc, giro(0, -58) @ giro(2, 18), (0, 0.092, 0))


def gemma_giada():
    """Il disco di giada col foro, coi germogli arricciati in rilievo, e il cordone rosso che ci passa."""
    G = giro(0, -58) @ giro(2, 10)
    def f(p):
        q = (p - V(0, 0.128, -0.02)) @ G; x, y, z = q.T; r = np.hypot(x, y); a = np.arctan2(y, x)
        d = np.maximum(np.maximum(r - 0.150, 0.046 - r), np.abs(z) - 0.0165); d = -fondi(-d, 0.004 - np.maximum(np.maximum(r - 0.150, 0.046 - r), np.abs(z) - 0.0165) - 0.004, 0.006)
        bordi = np.minimum(np.abs(r - 0.142), np.abs(r - 0.054)) - 0.0065; d = np.minimum(d, np.maximum(bordi, np.abs(z) - 0.0215))
        for giro_, n, r0 in ((0, 7, 0.080), (1, 10, 0.118)):                                                      # i germogli: un ricciolo e la sua virgola
            k = np.round((a / T) * n + 0.5 * giro_) - 0.5 * giro_; an = k / n * T; c = np.stack([r0 * np.cos(an), r0 * np.sin(an)], 1); w = np.stack([x, y], 1) - c
            rr = np.linalg.norm(w, axis=1); aa = np.arctan2(w[:, 1], w[:, 0]) - an; ric = np.abs(rr - 0.0045 - 0.0150 * (((aa / T) % 1.0))) - 0.0040
            d = fondi(d, np.maximum(np.maximum(ric, rr - 0.0235), np.abs(z) - 0.0225), 0.002)
        co = _cordone(p, [(-0.03, 0.006, 0.150), (0.004, 0.060, 0.085), (0.0, 0.118, 0.024), (0.004, 0.112, -0.040), (0.05, 0.05, -0.09), (0.10, 0.008, -0.055), (0.135, 0.007, 0.03)], 0.0085)
        co = np.minimum(co, np.minimum(_nappa(p, (-0.03, 0.012, 0.148), (-0.5, -0.02, 0.86), 0.075, 0.018), _nappa(p, (0.135, 0.012, 0.028), (0.1, -0.02, 1.0), 0.075, 0.018)))
        return _di((d, 0), (co, 1))
    return _fai(f, (-0.19, -0.004, -0.16), (0.19, 0.27, 0.24), 0.0036, 5200, luce=(0.005, 0.018, 0.06))


def gemma_ambra():
    """Un pezzo di resina con una faccia lucidata, e dentro l'ape che ci è rimasta."""
    G = giro(0, -34) @ giro(2, 16)
    def f(p):
        q = (p - V(0.0, 0.098, 0)) @ G; x, y, z = q.T
        g = fondi(ellissoide(q, (-0.018, -0.010, 0), (0.118, 0.104, 0.080)), ellissoide(q, (0.050, 0.040, -0.004), (0.078, 0.078, 0.062)), 0.05) + 0.013 * (rumore(q, 10, 14) - 0.5) + 0.004 * (rumore(q, 28, 15) - 0.5); g = -fondi(-g, 0.056 - z, 0.006)
        s = np.abs(x); ape = np.minimum(np.hypot(s / 0.017, (y + 0.018) / 0.034) - 1, np.minimum(np.hypot(s / 0.015, (y - 0.022) / 0.014) - 1, np.hypot(s / 0.011, (y - 0.042) / 0.010) - 1)) * 0.013
        for g0, l, w in ((0.62, 0.066, 0.017), (-0.10, 0.052, 0.013)):
            u, v = s * np.cos(g0) + (y - 0.020) * np.sin(g0), -s * np.sin(g0) + (y - 0.020) * np.cos(g0); ape = np.minimum(ape, (np.hypot((u - l * 0.55) / (l * 0.52), v / w) - 1) * w)
        k = np.stack([s, y], 1)
        for a, b in (((0.010, 0.026), (0.040, -0.004)), ((0.040, -0.004), (0.046, -0.030)), ((0.010, 0.012), (0.034, -0.026)), ((0.034, -0.026), (0.032, -0.052)), ((0.006, 0.050), (0.018, 0.070))):
            ape = np.minimum(ape, _tratto(k, V(*a), V(*b)) - 0.0030)
        m = (ape < 0) & (z > 0.040); d, e = _di((g + 0.0022 * m, 0)); e["gemma"] = m.astype(float); return d, e
    return _fai(f, (-0.19, -0.04, -0.15), (0.19, 0.25, 0.15), 0.0036, 4200, luce=(0.01, 0.04, 0.10), colori=1.6)


def gemma_onice():
    """Una tavoletta nera a spigoli smussati, con la stella incisa e riempita d'argento."""
    fc = [((0, 0, 1), 0.040), ((0, 0, -1), 0.040)]
    for i in range(8):
        a = T * i / 8; k = 0.128 if i % 2 == 0 else 0.146; fc += [((np.cos(a), np.sin(a), 0), k), ((np.cos(a), np.sin(a), 0.8), k * 0.86 + 0.002), ((np.cos(a), np.sin(a), -0.8), k * 0.86 + 0.002)]
    G = giro(0, -52) @ giro(2, 14)
    def f(p):
        q = (p - V(0, 0.100, 0)) @ G; x, y, z = q.T; d = _taglio(q, fc); a = np.arctan2(y, x); r = np.hypot(x, y)
        k = np.abs(((a / T * 8 + 0.5) % 1.0) - 0.5) * 2; st = r - (0.022 + 0.052 * (1 - k) ** 2.2); arg = np.maximum(st, np.abs(z) - 0.0418); an = np.maximum(np.abs(r - 0.084) - 0.0028, np.abs(z) - 0.0418)
        return _di((d, 0), (np.minimum(arg, an), 1))
    return _fai(f, (-0.18, -0.03, -0.18), (0.18, 0.24, 0.18), 0.0044, 2000, luce=(0.01, 0.04, 0.10))


def gemma_perla():
    """La perla nella sua conchiglia aperta: dentro madreperla, fuori le coste."""
    def valva(u, v, su=1.0):
        a = (u * 2 - 1) * 1.16; r = 0.030 + v * (0.275 * (1 - 0.20 * (a / 1.16) ** 2) + 0.010 * np.cos(a / 1.16 * np.pi * 11)); k = 0.0075 * np.cos(a / 1.16 * np.pi * 11) * liscio(0.05, 0.5, v)
        h = 0.095 * (v - 0.42) ** 2 / 0.336 + 0.052 * (a / 1.16) ** 2 * np.sin(np.clip(v, 0, 1) * np.pi / 2) + k * 0.8; return r * np.sin(a), 0.014 + su * h, r * np.cos(a)
    luce = lambda u, v: 0.62 + 0.38 * liscio(0.1, 0.8, v)
    a = _lamina(valva, 66, 9, 0.0085, 1, 2, luce, True); b = a
    # l'altra valva è la stessa rovesciata, aperta attorno al perno: i due becchi si toccano
    b = (b[0] * V(1, -1, 1), b[1] * V(1, -1, 1), b[2], b[3][:, [0, 2, 1]], b[4]); R = giro(0, -74); becco = V(*valva(np.array(0.5), np.array(0.0))); b = _posa(b, R); a = (a[0] + V(0, 0, -0.140), *a[1:])
    b = (b[0] + becco + V(0, 0.010, -0.140) - (becco * V(1, -1, 1)) @ R.T, *b[1:]); perno = _palla((0, becco[1] + 0.004, becco[2] - 0.146), 1.0, 14, 2, (0.056, 0.020, 0.020)); return insieme5(a, b, perno, _palla((0, 0.088, 0.006), 0.070, 26, 0))


def gemma_grezza():
    """Tre cristalli ancora attaccati al loro sasso."""
    cr = [((0.0, 0.05, 0.0), (0.10, 1, 0.10), 0.190, 0.046), ((0.055, 0.045, 0.03), (0.75, 1, 0.30), 0.130, 0.034), ((-0.055, 0.045, 0.02), (-0.62, 1, 0.42), 0.115, 0.030), ((-0.01, 0.04, -0.05), (-0.15, 1, -0.75), 0.100, 0.027), ((0.02, 0.04, 0.07), (0.15, 0.7, 1), 0.075, 0.022)]
    def f(p):
        d = np.full(len(p), 9.0)
        for k, (c, v, l, r) in enumerate(cr):
            v = _verso(v); u = _verso(np.cross(v, V(0.2, 0.1, 0.9))); w = np.cross(v, u); q = p - V(*c); t = q @ v; x, y = q @ u, q @ w
            es = np.max([x * np.cos(T * i / 6 + k) + y * np.sin(T * i / 6 + k) for i in range(6)], 0); d = np.minimum(d, np.maximum(np.maximum(es - r, -t - 0.03), (t - l) * 0.50 + es * 0.88))
        sa = _ciottolo(p, (0, 0.030, 0.004), (0.115, 0.052, 0.100), 33, 9) + 0.010 * (rumore(p, 22, 15) - 0.5) + 0.004 * (rumore(p, 60, 16) - 0.5)
        return _di((d, 0), (np.maximum(sa, -p[:, 1]), 2))
    return _fai(f, (-0.16, -0.004, -0.15), (0.18, 0.27, 0.16), 0.0044, 2400, luce=(0.008, 0.03, 0.08))


def castone():
    """Il fiore d'oro che regge una gemma perfetta: tre giri di petali aperti attorno alla sede."""
    pezzi = [_tornio([(0.0, 0.0), (0.058, 0.0), (0.066, 0.008), (0.060, 0.020), (0.050, 0.026), (0.046, 0.034), (0.040, 0.034), (0.036, 0.024), (0.0, 0.020)], 24)]
    for n, lungo, su, largo, sfasa in ((8, 0.155, 0.046, 0.036, 0.0), (8, 0.132, 0.078, 0.031, 0.5), (6, 0.088, 0.088, 0.025, 0.25)):
        def petalo(u, v):
            x = u * 2 - 1; w = largo * np.sin(np.clip(v * 0.88 + 0.12, 0, 1) * np.pi) ** 0.75; l = 0.026 + v * (lungo - 0.026) - 0.004 * x * x
            return l, 0.013 + su * v ** 1.9 + 7.0 * w * x * x * w * (1 - 0.5 * v) + 0.0016 * np.cos(x * 9) * (1 - v), x * w
        p = _lamina(petalo, 6, 8, lambda u, v: 0.0052 - 0.0026 * v, 0, 0, lambda u, v: 0.45 + 0.55 * liscio(0.05, 0.55, v), True)
        pezzi += [_posa(p, giro(1, (k + sfasa) * 360.0 / n)) for k in range(n)]
    return insieme5(*pezzi)


# ------------------------------------------------------------------ quello che si porta via a chi cade
def _lungo_curva(p, punti, raggi, n=5):
    """Distanza da un tubo curvo, con la strada fatta (metri) e l'angolo attorno: per scaglie, giri di stoffa, corteccia."""
    pt, rg = curva([tuple(x) for x in punti], list(raggi), n); d = np.full(len(p), 9.0); st, an = np.zeros(len(p)), np.zeros(len(p)); s = 0.0; u = V(0, 1, 0)
    for i in range(len(pt) - 1):
        a, b = V(*pt[i]), V(*pt[i + 1]); ab = b - a; l = np.linalg.norm(ab)
        if l < 1e-6:
            continue
        v = ab / l; u = u - v * (u @ v); u = u / max(np.linalg.norm(u), 1e-6); w = np.cross(v, u); t = np.clip(((p - a) @ v) / l, 0, 1); q = p - a - (t * l)[:, None] * v; dd = np.linalg.norm(q, axis=1) - (rg[i] + (rg[i + 1] - rg[i]) * t)
        m = dd < d; d = np.where(m, dd, d); st = np.where(m, s + t * l, st); an = np.where(m, np.arctan2(q @ w, q @ u), an); s += l
    return d, st, an


def zanna():
    """Due zanne legate col laccio di chi le ha prese, e un granello di giada."""
    def f(p):
        a, sa, aa = _lungo_curva(p, [(-0.150, 0.048, 0.085), (-0.050, 0.050, 0.070), (0.070, 0.044, 0.018), (0.165, 0.030, -0.075)], [0.040, 0.037, 0.025, 0.003])
        b, sb, ab = _lungo_curva(p, [(-0.135, 0.046, -0.095), (-0.040, 0.078, -0.050), (0.060, 0.092, 0.030), (0.120, 0.060, 0.120)], [0.037, 0.034, 0.022, 0.003])
        def solca(d, s, an):
            return d + 0.0022 * (0.5 + 0.5 * np.cos(an * 9 + s * 12)) * (1 - liscio(0.05, 0.16, s)) + 0.0012 * np.cos(s * 260) * (1 - liscio(0.0, 0.10, s))
        a, b = solca(a, sa, aa), solca(b, sb, ab); a = np.maximum(a, -ellissoide(p, (-0.182, 0.048, 0.088), (0.052, 0.027, 0.027))); b = np.maximum(b, -ellissoide(p, (-0.160, 0.036, -0.108), (0.048, 0.024, 0.024)))
        la = np.full(len(p), 9.0)
        for k in range(4):
            c = V(-0.006 + 0.013 * k, 0.066, 0.012 - 0.004 * k); q = (p - c) @ giro(1, 20 + 8 * k); la = np.minimum(la, np.abs(np.hypot(q[:, 2] / 1.55, q[:, 1]) - 0.047) - 0.0062 + 9 * (np.abs(q[:, 0]) > 0.012))
        la = np.where(np.isfinite(la), la, 9.0)
        co = np.minimum(_cordone(p, [(0.02, 0.112, 0.020), (0.070, 0.070, 0.085), (0.090, 0.012, 0.135), (0.150, 0.008, 0.150)], 0.0062), _cordone(p, [(0.02, 0.112, 0.020), (0.02, 0.085, 0.100), (-0.01, 0.010, 0.155), (-0.075, 0.008, 0.160)], 0.0062))
        gi = np.linalg.norm(p - V(0.022, 0.118, 0.024), axis=1) - 0.019
        return _di((np.minimum(a, b), 0), (np.minimum(la, co), 1), (gi, 2))
    return _fai(f, (-0.20, -0.004, -0.14), (0.19, 0.145, 0.18), 0.0042, 3200)


def pelle():
    """Una pelle arrotolata col pelo di fuori, legata in due punti."""
    def f(p):
        x, y, z = p.T; q = np.stack([z, y - 0.092], 1); g, r = _spirale(q, 0.0, 0.024); a = np.arctan2(y - 0.092, z)
        pe = rumore(np.stack([x * 34, a * 9, r * 20], 1), 1.0, 21) * 0.6 + rumore(np.stack([x * 80, a * 16, r * 30], 1), 1.0, 22) * 0.4
        d = np.maximum((r - 0.084 - 0.012 * pe - 0.004 * np.cos(a * 2 + x * 9)) * 0.8, np.abs(x) - 0.175 - 0.016 * rumore(np.stack([a * 2, r * 30, x * 0], 1), 1.0, 23) + 0.016 * g * liscio(0.012, 0.03, r))
        le = np.maximum((np.abs(y - 0.012 - 0.006 * np.sin(x * 25)) - 0.010 - 0.004 * pe) * 0.8, np.maximum(np.abs(x) - 0.165 + 0.02 * np.sin(z * 40), np.maximum(-z, z - 0.165 + 0.02 * np.cos(x * 22)))); dentro = (g > 0.0) & (np.abs(x) > 0.168)
        co = np.minimum(anello(p, (-0.085, 0.092, 0), 0, 0.094, 0.0085), anello(p, (0.092, 0.092, 0), 0, 0.093, 0.0085)); co = np.minimum(co, anello(p, (0.108, 0.092, 0), 0, 0.093, 0.0085)) + 0.0014 * np.cos(a * 40)
        co = np.minimum(co, np.minimum(_cordone(p, [(-0.085, 0.150, 0.078), (-0.050, 0.110, 0.125), (-0.045, 0.030, 0.140)], 0.0075), _cordone(p, [(-0.085, 0.150, 0.078), (-0.110, 0.100, 0.118), (-0.125, 0.036, 0.125)], 0.0075)))
        s, e = _di((d, 0), (le, 2), (co, 1)); e["rupe"] = np.maximum(e["rupe"], dentro * (1.0 - e["gemma"])); return s, e
    return _fai(f, (-0.22, -0.004, -0.12), (0.22, 0.21, 0.19), 0.0050, 3600)


def benda():
    """Una fascia arrotolata, macchiata, con la coda che si è srotolata per terra."""
    def f(p):
        x, y, z = p.T; q = np.stack([x, y - 0.094], 1); g, r = _spirale(q, 0.0, 0.0135); lar = 0.052 - 0.006 * g * liscio(0.012, 0.025, r) + 0.003 * (rumore(p, 25, 24) - 0.5)
        d = np.maximum(np.maximum(r - 0.092 - 0.0018 * np.cos(z * 300), 0.014 - r), np.abs(z) - lar)
        h = 0.007 + 0.030 * np.exp(-((x - 0.150) / 0.030) ** 2) + 0.012 * np.exp(-((x - 0.245) / 0.022) ** 2); zz = z - 0.05 * np.clip(x - 0.02, 0, 1) - 0.5 * np.clip(x - 0.12, 0, 1) ** 2
        co = np.maximum((np.abs(y - h) - 0.0052) * 0.7, np.maximum(np.abs(zz) - 0.048 - 0.003 * np.sin(x * 60), np.maximum(-x, x - 0.300 + 0.018 * np.cos(z * 90)))); t = np.minimum(d, co) + 0.0008 * np.cos(z * 700)
        m = liscio(0.56, 0.62, rumore(p, 13, 25) + 0.10 * np.exp(-((x - 0.03) / 0.08) ** 2)); return t, {"gemma": m, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return _fai(f, (-0.12, -0.004, -0.09), (0.32, 0.20, 0.17), 0.0044, 3000, colori=0.9)


def coccio():
    """Mezza faccia di un soldato d'argilla: dietro è vuota, i bordi sono vivi."""
    G = giro(0, -34) @ giro(1, 16); K = 1.62
    def f(p):
        q = (p - V(-0.012, 0.150, -0.012)) @ G; w = q / K; s = Pezzi(); _volto(w, s); d = s.d * K; x, y, z = q.T
        d = np.maximum(d, -(d + 0.017)); ro = 0.020 * (rumore(q, 15, 26) - 0.5) + 0.008 * (rumore(q, 45, 27) - 0.5)
        d = np.maximum(d, -(z + 0.012) + ro); d = np.maximum(d, q @ _verso(V(0.80, 0.60, 0.0)) - 0.062 + ro); d = np.maximum(d, q @ _verso(V(-0.35, 0.94, 0)) - 0.118 + ro); d = np.maximum(d, q @ _verso(V(0.55, -0.80, 0)) - 0.120 + ro)
        pe = _ciottolo(p, (0.105, 0.018, 0.085), (0.045, 0.026, 0.035), 28, 9) + 0.004 * rumore(p, 40, 28); pe = np.minimum(pe, _ciottolo(p, (-0.110, 0.012, 0.115), (0.030, 0.018, 0.034), 29, 9))
        rotto = liscio(0.006, 0.001, np.minimum(np.abs(q @ _verso(V(0.80, 0.60, 0.0)) - 0.062 + ro), np.minimum(np.abs(q @ _verso(V(-0.35, 0.94, 0)) - 0.118 + ro), np.minimum(np.abs(q @ _verso(V(0.55, -0.80, 0)) - 0.120 + ro), np.abs(z + 0.012 - ro)))))
        t, e = _di((d, 0), (pe, 0)); e["gemma"] = np.where(d <= pe, rotto, 0.0); return np.maximum(t, -p[:, 1]), e
    return _fai(f, (-0.20, -0.004, -0.14), (0.20, 0.36, 0.18), 0.0044, 4200, luce=(0.008, 0.025, 0.07), largo=0.02)


def scheggia():
    """La punta di una lama rotta, piantata per terra di sbieco; nella gola, i segni ancora freddi."""
    y = np.linspace(-0.085, 1.0, 27); alto = lambda x: 0.338 + 0.35 * x + 0.020 * np.sin(x * 150) + 0.010 * np.sin(x * 330 + 1)
    def linea(k, z):
        """k da -1 (il filo di sinistra) a 1 (quello di destra), nella sezione; la spezzatura in cima è storta."""
        t = np.linspace(0, 1, 27); t = t + 0.0 * y; x0 = k * 0.052; q = -0.085 + t * (alto(x0) + 0.085); w = 0.053 * (1 - liscio(0.0, 1.0, (0.27 - q) / 0.40) ** 1.7 * 0.95) + 0.004 * np.sin(q * 9)
        if abs(k) > 0.99:
            w = w - (0.012 * np.exp(-((q - 0.205) / 0.007) ** 2) if k > 0 else 0.010 * np.exp(-((q - 0.085) / 0.006) ** 2) + 0.006 * np.exp(-((q - 0.262) / 0.005) ** 2))
        return np.stack([k * w - 0.10 * (0.2 - q) ** 2, q, np.full(27, z) * np.clip(w / 0.030, 0.12, 1)], 1)
    sez = [(-1, 0.0), (-0.40, 0.0115), (-0.17, 0.0135), (-0.12, 0.0085), (0.12, 0.0085), (0.17, 0.0135), (0.40, 0.0115), (1, 0.0)]; pezzi = []
    for v in (1, -1):
        for g, m, c in _strisce([linea(k, z * v) for k, z in sez], 0, (3,)):
            m = m if m[:, 2].sum() * v > 0 else -m; pezzi.append(_griglia(g, np.stack([m] * 4, 0), c))
    # la spezzatura: un ventaglio tra il davanti e il dietro
    su, giu = np.array([linea(k, z)[-1] for k, z in sez]), np.array([linea(k, -z)[-1] for k, z in sez]); n = np.stack([np.tile(_verso(V(-0.35, 1, 0.1)), (8, 1))] * 2, 0); pezzi.append(_griglia(np.stack([su, giu], 0), n, _colori(16, 0, 1.0, 1.0).reshape(2, 8, 4)))
    for k in range(4):                                                                                                   # i segni nella gola
        yy = 0.070 + 0.058 * k
        for a, b in (((-0.0042, yy - 0.013), (0.0045, yy + 0.003)), ((0.0045, yy + 0.003), (-0.0036 + 0.003 * (k % 3), yy + 0.017)), ((-0.0052, yy + 0.006), (-0.0020, yy + 0.010))):
            a, b = V(*a), V(*b); d = _verso(np.array([*(b - a), 0]))[:2]; o = V(-d[1], d[0]) * 0.0016; x0 = -0.10 * (0.2 - yy) ** 2
            for v in (1, -1):
                z = 0.0092 * v; q = np.array([[[*(a - o - d * 0.001), z], [*(a + o - d * 0.001), z]], [[*(b - o + d * 0.001), z], [*(b + o + d * 0.001), z]]]) + V(x0, 0, 0); pezzi.append(_griglia(q, np.tile(V(0, 0, v), (2, 2, 1)), _colori(4, 1).reshape(2, 2, 4)))
    lama = _posa(insieme5(*pezzi), giro(2, -28) @ giro(0, 10), (-0.05, 0.0, 0))
    def f(p):
        te = _ciottolo(p, (0.0, -0.004, 0.0), (0.085, 0.024, 0.070), 31, 7) + 0.010 * (rumore(p, 26, 31) - 0.5); te = np.minimum(te, _ciottolo(p, (0.075, 0.010, 0.045), (0.024, 0.016, 0.020), 32, 8)); te = np.minimum(te, _ciottolo(p, (-0.070, 0.008, 0.052), (0.018, 0.013, 0.021), 34, 8))
        s_, e = _di((np.maximum(te, -p[:, 1]), 2)); return s_, e
    return insieme5(lama, _fai(f, (-0.14, -0.006, -0.10), (0.14, 0.05, 0.12), 0.0040, 800, luce=(0.005, 0.018, 0.05)))


def fungo():
    """Una cappella con le sue macchie, e il piccolo che le cresceva accanto."""
    def uno(p, c, r, alto, pende, seme):
        q = (p - V(*c)) @ giro(2, pende); x, y, z = q.T; rr = np.hypot(x, z); a = np.arctan2(z, x); cu = alto + r * 0.62 * np.sqrt(np.clip(1 - (rr / r) ** 2, 0, 1)) * (1 - 0.12 * (rr / r) ** 2)
        so = alto - 0.05 * r - 0.16 * r * np.clip(1 - rr / r, 0, 1) + 0.0 * a; ca = np.maximum(np.maximum((y - cu) * 0.72, (so - y) * 0.9), rr - r * (1 + 0.025 * np.cos(a * 5 + seme))); ca = -fondi(-ca, -(rr - r * 0.985), 0.006)
        lam = np.maximum(np.abs(y - so + 0.002) - 0.010 - 0.004 * np.cos(a * 34), np.maximum(rr - r * 0.93, 0.02 - rr)); st = np.maximum(rr - (0.20 + 0.10 * np.clip(1 - y / alto, 0, 1) ** 2) * r - 0.002 * np.cos(a * 9), np.maximum(-y, y - so - 0.01)); an = anello(np.stack([rr, y, 0 * rr], 1), (0, alto * 0.62, 0), 1, 0.23 * r, 0.012 * r / 0.1)
        ma = np.full(len(p), 9.0)
        for k in range(9):
            g, h = k * 2.4 + seme, (0.12 + 0.78 * ((k * 0.37) % 1.0)) * r; c0 = V(h * np.cos(g), 0, h * np.sin(g)); yy = alto + r * 0.62 * np.sqrt(1 - (h / r) ** 2) * (1 - 0.12 * (h / r) ** 2); ma = np.minimum(ma, ellissoide(q, (c0[0], yy, c0[2]), ((0.10 + 0.07 * ((k * 0.61) % 1)) * r, 0.055 * r, (0.10 + 0.05 * ((k * 0.61) % 1)) * r)))
        return ca, np.minimum(np.minimum(lam, st), an), ma
    def f(p):
        a = uno(p, (0.0, 0.0, 0.0), 0.150, 0.165, -9, 0.0); b = uno(p, (0.125, 0.0, 0.075), 0.068, 0.085, 14, 1.7)
        te = np.maximum(_ciottolo(p, (0.045, 0.0, 0.025), (0.115, 0.022, 0.085), 35, 5) + 0.008 * (rumore(p, 30, 35) - 0.5), -p[:, 1])
        return _di((np.minimum(a[0], b[0]), 0), (np.minimum(np.minimum(a[1], b[1]), te), 1), (np.minimum(a[2], b[2]), 2))
    return _fai(f, (-0.18, -0.004, -0.17), (0.22, 0.29, 0.17), 0.0048, 3600)


def vello():
    """Un ciuffo di pelo lungo, legato in cima: le ciocche si aprono e si arricciano in punta."""
    caso = np.random.default_rng(36); cio = []
    for k in range(26):
        a = k * 2.39996; h = (k + 0.5) / 26; r = 0.055 + 0.120 * np.sqrt(h); y1 = 0.115 - 0.095 * h + 0.02 * caso.random(); g = a + caso.uniform(-0.3, 0.3); b = g + 0.45
        cio.append(curva([(0.010 * np.cos(a), 0.225, 0.010 * np.sin(a)), (0.45 * r * np.cos(a), 0.215 - 0.04 * h, 0.45 * r * np.sin(a)), (r * np.cos(g), y1, r * np.sin(g)), ((r + 0.030) * np.cos(b), max(y1 - 0.055, 0.012), (r + 0.030) * np.sin(b)), ((r + 0.052) * np.cos(b + 0.25), max(y1 - 0.048, 0.016), (r + 0.052) * np.sin(b + 0.25))], [0.014, 0.028, 0.033, 0.021, 0.004], 4))
    def f(p):
        d = ellissoide(p, (0, 0.115, 0), (0.095, 0.105, 0.095)); x, y, z = p.T; a = np.arctan2(z, x)
        for c in cio:
            d = fondi(d, catena(p, c[0], c[1]), 0.010)
        d = d + 0.0030 * np.cos(a * 46 + 9 * rumore(p, 9, 37)) * (1 - liscio(0.20, 0.24, y)); ci = np.full(len(p), 9.0)
        for k in range(9):
            g = k * T / 9 + 0.2; ci = np.minimum(ci, catena(p, *curva([(0.006 * np.cos(g), 0.235, 0.006 * np.sin(g)), (0.022 * np.cos(g), 0.285, 0.022 * np.sin(g)), (0.055 * np.cos(g + 0.4), 0.305, 0.055 * np.sin(g + 0.4))], [0.011, 0.012, 0.003], 4)))
        co = np.minimum(anello(p, (0, 0.226, 0), 1, 0.019, 0.0085), anello(p, (0, 0.242, 0), 1, 0.018, 0.0085)); co = np.minimum(co, _cordone(p, [(0.016, 0.234, 0.012), (0.070, 0.218, 0.085), (0.095, 0.140, 0.150)], 0.0062)); co = np.minimum(co, _cordone(p, [(0.016, 0.234, 0.012), (0.015, 0.235, 0.100), (0.0, 0.160, 0.175)], 0.0062))
        return _di((np.maximum(np.minimum(d, ci), -p[:, 1]), 0), (co, 1))
    return _fai(f, (-0.25, -0.004, -0.25), (0.25, 0.33, 0.25), 0.0052, 4200, luce=(0.010, 0.030, 0.08))


def squama():
    """Tre squame grandi come una mano, posate una sull'altra: liscie come specchi, coi giri di ogni anno che seguono l'orlo."""
    def una(m, seme, nu, giri):
        def f(u, v):
            a = (u * 2 - 1) * np.pi; c = np.cos(a); w = 0.5 + 0.5 * c; R = 0.050 + 0.215 * w ** 0.8 + 0.036 * np.sin(a) ** 2 + 0.004 * np.sin(a * 5 + seme) * w; r = 0.004 + v * (R - 0.004); g = (v * giri) % 1.0
            x, y = r * np.sin(a) * 0.80, r * c - 0.110; h = 0.0050 * g ** 2 * liscio(0.10, 0.25, v) * (1 - liscio(0.94, 1.0, v)); return x * m, y * m, (-1.3 * x * x - 0.65 * (y + 0.02) ** 2 + h + 0.0020 * np.cos(a * 14) * w * np.exp(-((v - 0.22) / 0.16) ** 2)) * m
        return _lamina(f, nu, giri * 4, lambda u, v: (0.0095 - 0.0060 * v) * m, 0, 2, lambda u, v: 1.0 - 0.34 * np.exp(-(((v * giri) % 1.0) / 0.10) ** 2) * (v > 0.15))
    a = _posa(una(1.0, 0.0, 28, 5), giro(0, -36) @ giro(2, 7), (0.010, 0.118, -0.012)); b = _posa(una(0.78, 1.7, 22, 4), giro(1, 38) @ giro(0, -62) @ giro(2, 26), (-0.120, 0.064, 0.064)); c = _posa(una(0.66, 3.1, 20, 3), giro(1, -30) @ giro(0, -70) @ giro(2, -44), (0.128, 0.046, 0.086))
    f = lambda p: _di((np.maximum(np.minimum(_ciottolo(p, (0.0, 0.034, -0.075), (0.085, 0.058, 0.050), 38, 8), _ciottolo(p, (0.030, 0.012, 0.060), (0.060, 0.020, 0.040), 39, 8)) + 0.006 * rumore(p, 30, 38), -p[:, 1]), 2)); return insieme5(a, b, c, _fai(f, (-0.12, -0.004, -0.15), (0.12, 0.12, 0.12), 0.0050, 600))


def sacchetto():
    """Un sacchetto di tela slegato: dalla bocca è uscita un po' di cenere."""
    def f(p):
        q = (p - V(0, 0.0, 0)) @ giro(2, 12); x, y, z = q.T; a = np.arctan2(z, x); r = np.hypot(x, z); pi = 0.0085 * np.cos(a * 9 + 2.0 * np.sin(a * 2)) * liscio(0.09, 0.19, y)
        b = fondi(ellissoide(q, (0, 0.102, 0), (0.142, 0.108, 0.128)), capsula(q, V(0, 0.16, 0), V(0, 0.215, 0), 0.055, 0.036), 0.04) + pi + 0.004 * (rumore(q, 14, 39) - 0.5)
        sv = np.maximum(np.abs(r - 0.038 - 0.62 * np.clip(y - 0.212, 0, 0.08) - 0.010 * np.cos(a * 7)) - 0.0062, np.maximum(0.205 - y, y - 0.272 - 0.010 * np.sin(a * 5))) * 0.8; b = np.minimum(b, sv)
        co = np.minimum(anello(q, (0, 0.212, 0), 1, 0.045, 0.0095), anello(q, (0, 0.226, 0), 1, 0.045, 0.0095)) + 0.0014 * np.cos(a * 22); co = np.minimum(co, _cordone(q, [(0.030, 0.218, 0.036), (0.062, 0.175, 0.098), (0.066, 0.090, 0.145)], 0.0072)); co = np.minimum(co, _nappa(q, (0.066, 0.094, 0.144), (0.02, -1, 0.04), 0.066, 0.016))
        x, y, z = p.T; m = np.hypot((x - 0.175) / 0.105, (z - 0.030) / 0.080); ce = (y - 0.052 * np.exp(-m * m * 1.9) - 0.004 * rumore(p, 60, 40) + 0.006) * 0.75; ce = np.maximum(ce, (m - 1.35) * 0.08)
        return _di((np.maximum(b, -p[:, 1]), 0), (co, 1), (np.maximum(ce, -p[:, 1]), 2))
    return _fai(f, (-0.18, -0.004, -0.16), (0.30, 0.31, 0.19), 0.0048, 3400)


def pelle_serpe():
    """La muta di una serpe, arrotolata su se stessa: vuota, piena di scaglie, con la testa posata in cima."""
    pt, rg = [], []
    for k in range(27):
        t = k / 26; a = 0.5 + t * T * 2.35; r = 0.155 - 0.105 * t; pt.append((r * np.cos(a), 0.030 + 0.034 * np.floor(t * 2.35 + 0.0) * 0 + 0.095 * t ** 1.15, r * np.sin(a) * 0.92)); rg.append(0.006 + 0.032 * np.clip(t / 0.22, 0, 1) ** 0.8)
    pt.append((-0.010, 0.170, 0.075)); rg.append(0.036); pt.append((-0.010, 0.178, 0.135)); rg.append(0.030)
    def f(p):
        d, s, a = _lungo_curva(p, pt, rg, 3); sc = np.abs(((s / 0.021 + 0.5 * np.round(a / T * 14)) % 1.0) - 0.5) + np.abs(((a / T * 14) % 1.0) - 0.5); d = d * 0.92 + 0.0042 * liscio(0.25, 0.62, sc) - 0.001; q = p - V(-0.010, 0.182, 0.150); m = np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1)
        te = fondi(ellissoide(q, (0, 0, 0), (0.036, 0.022, 0.050)), ellissoide(m, (0.018, 0.002, -0.020), (0.022, 0.018, 0.024)), 0.012); te = np.maximum(te, -np.maximum(np.abs(q[:, 1] + 0.008 - 0.002 * np.sin(q[:, 2] * 40)) - 0.0028, 0.0 - q[:, 2])); te = np.maximum(te, -(np.linalg.norm(m - V(0.026, 0.012, 0.012), axis=1) - 0.0085)); d = fondi(d, te, 0.008)
        ve = np.clip(-np.cos(a) - 0.35, 0, 1) * (np.abs(d) < 0.02); s, e = _di((np.maximum(d, -p[:, 1]), 0)); e["gemma"] = liscio(0.0, 0.25, ve); return s, e
    return _fai(f, (-0.22, -0.004, -0.20), (0.22, 0.225, 0.22), 0.0042, 5200, luce=(0.006, 0.020, 0.06))


def minerale():
    """Un blocco cavato dalla parete, con le facce vive del piccone e i grani di ferro che sporgono."""
    caso = np.random.default_rng(41); gr = []
    for k in range(17):
        v = _verso(caso.normal(size=3) * V(1, 0.8, 1) + V(0, 0.55, 0.35)); gr.append((v * V(0.150, 0.110, 0.125) * caso.uniform(0.84, 0.95) + V(0, 0.098, 0), giro(0, caso.uniform(0, 90)) @ giro(1, caso.uniform(0, 90)) @ giro(2, caso.uniform(0, 90)), caso.uniform(0.013, 0.027)))
    def f(p):
        d = _ciottolo(p, (0, 0.098, 0), (0.160, 0.120, 0.135), 42, 22) + 0.007 * (rumore(p, 17, 42) - 0.5) + 0.003 * (rumore(p, 55, 43) - 0.5); me = np.full(len(p), 9.0)
        for c, G, m in gr:
            me = np.minimum(me, scatola(p, c, (m, m, m * 0.8), 0.0015, G))
        ve = np.abs(rumore(p, 11, 44) - 0.5); vena = np.maximum(d - 0.0035, (ve - 0.022) * 0.06); return _di((np.maximum(d, -p[:, 1]), 0), (np.maximum(np.minimum(me, vena), -p[:, 1]), 1))
    return _fai(f, (-0.20, -0.004, -0.17), (0.20, 0.25, 0.18), 0.0046, 3600)


def frammento():
    """Una scheggia d'obelisco: spezzata sopra e sotto, con la runa che non si è ancora spenta."""
    G = giro(2, -17) @ giro(1, 24)
    def f(p):
        q = (p - V(0, 0.150, 0)) @ G; x, y, z = q.T; s = 1 - 0.55 * (y + 0.15); d = np.maximum(np.maximum(np.abs(x) - 0.078 * s, np.abs(z) - 0.060 * s), (np.abs(x) + np.abs(z)) * 0.7071 - 0.088 * s) * 0.9
        d = np.maximum(d, q @ _verso(V(0.55, 1, 0.25)) - 0.128 + 0.030 * (rumore(q, 20, 45) - 0.5)); d = np.maximum(d, q @ _verso(V(-0.75, 0.8, -0.2)) - 0.125 + 0.024 * (rumore(q, 24, 46) - 0.5)); d = np.maximum(d, -y - 0.170 + 0.03 * rumore(q, 16, 47)); d = consuma(d, q, 0.004, 14, 48, 0.007)
        u, v = np.where(np.abs(z) / 0.060 > np.abs(x) / 0.078, x, z), y; sg = np.full(len(p), 9.0); w = np.stack([u, v], 1)
        for a, b in (((-0.030, -0.075), (0.026, -0.030)), ((0.026, -0.030), (-0.022, 0.012)), ((-0.022, 0.012), (0.018, 0.055)), ((0.0, -0.110), (0.0, -0.055)), ((-0.034, 0.030), (0.0, 0.034)), ((0.004, -0.008), (0.036, 0.004))):
            sg = np.minimum(sg, _tratto(w, V(*a), V(*b)))
        so = np.maximum(d, -np.maximum(sg - 0.0058, -(d + 0.0095))); lu = np.maximum(sg - 0.0070, np.abs(d + 0.0090) - 0.0030)
        pz = np.minimum(np.minimum(_ciottolo(p, (0.095, 0.022, 0.070), (0.034, 0.028, 0.028), 49, 10), _ciottolo(p, (-0.095, 0.017, 0.060), (0.026, 0.020, 0.030), 50, 10)), _ciottolo(p, (0.030, 0.014, 0.110), (0.020, 0.016, 0.018), 51, 10))
        return _di((np.maximum(np.minimum(so, pz), -p[:, 1]), 0), (np.maximum(lu, -p[:, 1]), 1))
    return _fai(f, (-0.18, -0.004, -0.13), (0.18, 0.32, 0.15), 0.0042, 3800, luce=(0.006, 0.020, 0.06))


def essenza():
    """L'anima di chi è caduto, chiusa in una gabbia di ferro: tre branche salgono dal piede e si stringono sull'anello, dentro la fiamma sta ritta da sola."""
    branche = []
    for k in range(4):
        g = k * T / 4 + 0.35; e = V(np.cos(g), 0, np.sin(g)); pt, rg = curva([tuple(e * r + V(0, h, 0)) for r, h in ((0.060, 0.040), (0.112, 0.088), (0.120, 0.160), (0.086, 0.240), (0.036, 0.300), (0.016, 0.322))], [0.0125, 0.0120, 0.0105, 0.0100, 0.0095, 0.0090], 5); branche.append((pt, rg))
        pt, rg = curva([tuple(e * r + V(0, h, 0)) for r, h in ((0.108, 0.078), (0.140, 0.062), (0.146, 0.030), (0.160, 0.004))], [0.0110, 0.0105, 0.0100, 0.0060], 4); branche.append((pt, rg))                                                   # ogni branca ha il suo artiglio, che poggia
    def f(p):
        x, y, z = p.T; t = np.clip((y - 0.066) / 0.225, 0, 1); cx, cz = 0.018 * np.sin(t * 5.2) * t, 0.014 * np.cos(t * 4.4) * t; X, Z = x - cx, z - cz; r = np.hypot(X, Z); a = np.arctan2(Z, X)
        pr = 0.078 * np.sin(np.clip(t * 0.94 + 0.06, 0, 1) ** 0.62 * np.pi) ** 0.9 * (1 - 0.35 * t) + 0.002; d = np.maximum((r - pr * (1 + 0.16 * np.cos(3 * a - t * 7.5))) * 0.72, np.maximum(0.060 - y, y - 0.296))
        rr = np.hypot(x, z); fe = np.maximum(scatola(p, (0, 0.040, 0), (0.074, 0.018, 0.074), 0.008), rr - 0.074 + 0.006 * np.cos(np.arctan2(z, x) * 8)); fe = np.minimum(fe, anello(p, (0, 0.060, 0), 1, 0.066, 0.0085))
        for pt, rg in branche:
            fe = np.minimum(fe, catena(p, pt, rg, 0.004))
        fe = np.minimum(fe, anello(p, (0, 0.166, 0), 1, 0.119, 0.0065)); fe = np.minimum(fe, capsula(p, V(0, 0.312, 0), V(0, 0.334, 0), 0.019, 0.013)); fe = np.minimum(fe, anello(p, (0, 0.366, 0), 2, 0.025, 0.0068))
        fe = consuma(fe, p, 0.0022, 30, 9)
        return _di((d, 0), (fe, 1))
    return _fai(f, (-0.18, -0.004, -0.18), (0.18, 0.402, 0.18), 0.0042, 5200, luce=(0.008, 0.03, 0.08))


def _confini(q, centri):
    """Quanto si è lontani dal confine tra due piastre (i centri sono sparsi: ognuno prende la sua)."""
    d = np.sort(np.stack([np.linalg.norm(q - V(*c), axis=1) for c in centri], 1), axis=1); return (d[:, 1] - d[:, 0]) * 0.5


def cuore_colosso():
    """Il cuore del Colosso: un sasso nero con le sue tre bocche, e il fuoco che batte ancora tra una piastra e l'altra."""
    caso = np.random.default_rng(58); ce = [(_verso(caso.normal(size=3)) * V(0.115, 0.115, 0.095) + V(0, -0.005, 0)) for _ in range(150)]; scelti = [ce[0]]
    for c in ce:
        if min(np.linalg.norm(c - x) for x in scelti) > 0.082:
            scelti.append(c)
    def f(p):
        q = p - V(0, 0.130, 0); x, y, z = q.T; d = fondi(ellissoide(q, (-0.038, 0.020, 0), (0.105, 0.105, 0.092)), ellissoide(q, (0.050, 0.010, 0.006), (0.092, 0.096, 0.086)), 0.03); d = fondi(d, ellissoide(q, (0.018, -0.070, 0.004), (0.070, 0.066, 0.064)), 0.05); corpo = d + 0.0
        for a, b, r in (((-0.050, 0.085, -0.010), (-0.072, 0.172, -0.024), 0.030), ((0.010, 0.090, 0.0), (0.014, 0.196, 0.004), 0.035), ((0.068, 0.075, 0.010), (0.108, 0.146, 0.024), 0.026)):
            t = capsula(q, V(*a), V(*b), r * 1.1, r); v = _verso(V(*b) - V(*a)); d = fondi(d, np.maximum(t, (q - V(*b)) @ v - 0.004 + 0.006 * (rumore(q, 30, 52) - 0.5)), 0.018); d = np.maximum(d, -capsula(q, V(*b) - v * 0.022, V(*b) + v * 0.03, r * 0.45, r * 0.55))
        w = q + 0.020 * (np.stack([rumore(q, 16, 55), rumore(q, 16, 56), rumore(q, 16, 57)], 1) - 0.5); cr = _confini(w, scelti) - 0.0052 + 9.0 * (corpo > 0.012); d = d + 0.007 * (rumore(q, 13, 53) - 0.5) + 0.003 * (rumore(q, 38, 54) - 0.5); d = d + 0.006 * np.exp(-np.maximum(cr, 0) / 0.010)
        so = np.maximum(d, -np.maximum(cr, -(d + 0.017))); lu = np.maximum(np.abs(d + 0.0165) - 0.0036, cr - 0.0012); return _di((np.maximum(so, -p[:, 1]), 0), (lu, 1))
    return _fai(f, (-0.18, -0.004, -0.13), (0.19, 0.36, 0.13), 0.0040, 5000, luce=(0.006, 0.020, 0.06), largo=0.02)


def canna():
    """Tre canne tagliate a misure diverse e legate: i fori sono verdi di dentro, e ne spunta ancora una foglia."""
    vo = (((-0.200, 0.036, 0.030), (0.215, 0.036, 0.055), 0.0330, (-0.06, 0.05, 0.12)), ((-0.170, 0.033, -0.036), (0.150, 0.033, -0.020), 0.0290, (0.0, 0.08)), ((-0.140, 0.088, 0.004), (0.185, 0.082, 0.018), 0.0265, (-0.02, 0.05, 0.11)))
    def f(p):
        d = np.full(len(p), 9.0); lu = d.copy()
        for a, b, r, fori in vo:
            a, b = V(*a), V(*b); v = _verso(b - a); l = np.linalg.norm(b - a); w = p - a; t = w @ v; q = w - t[:, None] * v; rr = np.linalg.norm(q, axis=1); no = np.abs(((t / 0.135 + 0.35) % 1.0) - 0.5) * 0.135
            c = np.maximum(rr - r - 0.0035 * np.exp(-(no / 0.006) ** 2) + 0.0022 * np.exp(-((no - 0.010) / 0.004) ** 2), np.maximum(-t, t - l + 0.35 * (q[:, 1] + 0.01))); c = np.maximum(c, -np.maximum(rr - r * 0.66, np.minimum(t - 0.05, l - 0.06 - t))); d = np.minimum(d, c)
            for h in fori:
                fo = np.maximum(np.hypot(t - l / 2 - h, q[:, 2]) - 0.0105, -q[:, 1]); d = np.maximum(d, -np.maximum(fo, (r - 0.012) - rr)); lu = np.minimum(lu, np.maximum(fo - 0.001, np.abs(rr - r + 0.012) - 0.003))
            lu = np.minimum(lu, np.maximum(rr - r * 0.70, np.abs(t - l + 0.050) - 0.004))
        co = np.full(len(p), 9.0); x, y, z = p.T
        for xx in (-0.105, -0.090, 0.092, 0.107):
            q = np.stack([z - 0.008 - 0.03 * xx, y - 0.056], 1); g = np.hypot(q[:, 0] / 1.28, q[:, 1]); co = np.minimum(co, np.hypot(g - 0.060, x - xx) - 0.0078)
        fg = np.maximum((np.abs(y - 0.128 - 0.30 * (x + 0.04) + 2.2 * (x + 0.02) ** 2 * (x > -0.02)) - 0.0040 - 0.0) * 0.6, np.abs(z - 0.020 - 0.25 * (x + 0.05)) - 0.024 * np.sqrt(np.clip(np.sin(np.clip((x + 0.065) / 0.190, 0, 1) * np.pi), 0, 1)) * 1.0) * 0.8
        return _di((d, 0), (lu, 1), (np.minimum(co, np.where((x > -0.07) & (x < 0.13), fg, 9.0)), 2))
    return _fai(f, (-0.23, -0.004, -0.09), (0.24, 0.165, 0.11), 0.0042, 4200, luce=(0.006, 0.020, 0.06))


def specchio():
    """Lo specchio in cui un re guardava quel che non c'è più: la cornice a fiamme, il vetro rosso, il manico col suo nastro."""
    G = giro(0, -50) @ giro(2, 20)
    def f(p):
        q = (p - V(0.0, 0.155, -0.035)) @ G; x, y, z = q.T; r = np.hypot(x, y); a = np.arctan2(y, x); k = (a / T * 14) % 1.0; fi = 0.018 * np.abs(k - 0.5) * 2 * (1 - 0.0) + 0.008 * np.sin(k * T)
        co = np.maximum(np.maximum(r - 0.136 - fi, 0.106 - r), np.abs(z) - 0.0145 + 0.25 * np.clip(r - 0.128, 0, 1)); co = np.minimum(co, anello(q, (0, 0, 0.012), 2, 0.112, 0.0068)); co = np.minimum(co, np.maximum(r - 0.125, np.abs(z + 0.010) - 0.006))
        ma = catena(q, [(0, -0.140, 0), (0, -0.215, 0), (0, -0.262, 0)], [0.019, 0.0155, 0.018], 0.004); ma = np.minimum(ma, np.minimum(ellissoide(q, (0, -0.155, 0), (0.030, 0.014, 0.020)), anello(q, (0, -0.292, 0), 2, 0.020, 0.0075))); ma = ma + 0.0014 * np.cos(y * 420) * ((y < -0.17) & (y > -0.25))
        na = np.minimum(_cordone(p, [(-0.092, 0.018, 0.140), (-0.135, 0.010, 0.120), (-0.150, 0.010, 0.070)], 0.0060), _nappa(p, (-0.150, 0.014, 0.074), (-0.15, -0.03, -1.0), 0.080, 0.018)); sa = np.maximum(_ciottolo(p, (0.030, 0.050, -0.085), (0.080, 0.070, 0.050), 60, 8), -p[:, 1])
        return _di((np.minimum(co, ma), 0), (np.minimum(np.maximum(na, -p[:, 1]), 9.0), 2), (sa, 2))
    vetro = _tornio([(0.1085, 0.004), (0.1085, 0.0085), (0.100, 0.0100), (0.055, 0.0128), (0.0, 0.0138)], 40, 1); vetro = _posa(vetro, G @ giro(0, 90), (0.0, 0.155, -0.035))
    return insieme5(_fai(f, (-0.20, -0.004, -0.16), (0.20, 0.31, 0.19), 0.0042, 4200, luce=(0.006, 0.020, 0.06)), vetro)


def mezzo_sigillo():
    """Metà del sigillo di un re: il disco di pietra spezzato a metà, mezza corona scolpita, e sotto la pasta rossa seccata da un pezzo."""
    G = giro(0, -36) @ giro(2, 12)
    def f(p):
        q = (p - V(0.0, 0.098, 0)) @ G; x, y, z = q.T; r = np.hypot(x, y); a = np.arctan2(y, x); d = np.maximum(r - 0.180, np.abs(z) - 0.036); d = -fondi(-d, 0.034 - np.abs(z) + 0.0, 0.004); ro = 0.030 * (rumore(q, 13, 61) - 0.5) + 0.010 * (rumore(q, 42, 62) - 0.5); ta = -(y + 0.030 + 0.12 * x + ro)
        inc = np.minimum(np.abs(r - 0.160) - 0.0050, np.abs(r - 0.070) - 0.0045); k = np.abs(((a / T * 24) % 1.0) - 0.5) / 24 * T * r; inc = np.minimum(inc, np.maximum(k - 0.0042, np.maximum(0.122 - r, r - 0.150)))
        m = np.stack([np.abs(x), y], 1); cor = np.full(len(p), 9.0)
        for u, v in (((0.0, 0.052), (0.0, 0.020)), ((0.0, 0.052), (0.022, 0.026)), ((0.022, 0.026), (0.040, 0.046)), ((0.040, 0.046), (0.036, 0.008)), ((0.0, 0.008), (0.036, 0.008))):
            cor = np.minimum(cor, _tratto(m, V(*u), V(*v)))
        inc = np.minimum(inc, cor - 0.0045); inc = np.minimum(inc, np.maximum(np.abs(np.abs(((a / T * 8) % 1.0) - 0.5) * 0.10 - 0.020) - 0.0040, np.maximum(0.084 - r, r - 0.112)))
        d = np.maximum(d, -np.maximum(inc, 0.027 - z)); d = np.maximum(d, ta); d = consuma(d, q, 0.003, 14, 63, 0.005); ro_ = np.maximum(np.maximum(r - 0.178, ta), np.abs(z + 0.037) - 0.005)
        sa = np.maximum(_ciottolo(p, (0.0, 0.040, -0.080), (0.090, 0.052, 0.050), 64, 8), -p[:, 1]); pz = np.minimum(_ciottolo(p, (0.150, 0.016, 0.095), (0.030, 0.020, 0.024), 65, 10), _ciottolo(p, (-0.135, 0.013, 0.120), (0.022, 0.016, 0.026), 66, 10)); s, e = _di((np.maximum(np.minimum(d, pz), -p[:, 1]), 0), (np.maximum(ro_, -p[:, 1]), 1), (sa, 2)); return s, e
    return _fai(f, (-0.21, -0.004, -0.16), (0.21, 0.29, 0.17), 0.0042, 4400, luce=(0.006, 0.020, 0.06))


def dito_pietra():
    """Un dito della mano che usciva dal lago: spezzato alla seconda falange, ancora piegato, col muschio dalla parte del nord e una crepa che respira."""
    def f(p):
        pu = [(-0.165, 0.062, -0.030), (-0.060, 0.088, -0.010), (0.040, 0.128, 0.012), (0.125, 0.098, 0.035), (0.172, 0.052, 0.048)]; d, s, a = _lungo_curva(p, pu, [0.064, 0.056, 0.058, 0.050, 0.038], 5); d = d - 0.006 * np.exp(-((s - 0.215) / 0.028) ** 2)
        for k in (-1, 0, 1):
            d = d + 0.0048 * np.exp(-((s - 0.215 - 0.014 * k) / 0.0036) ** 2) * (np.cos(a) > -0.2)                                              # le grinze della nocca
        q = (p - V(0.166, 0.082, 0.047)) @ giro(2, 48).T; un = np.maximum(np.abs(q[:, 1] - 0.012 + 3.2 * q[:, 2] ** 2) - 0.0055, np.hypot(q[:, 0] / 1.25, q[:, 2]) - 0.028); d = np.minimum(d, un) if False else fondi(d, un, 0.003)
        ro = 0.026 * (rumore(p, 16, 67) - 0.5) + 0.008 * (rumore(p, 45, 68) - 0.5); d = np.maximum(d, -(p[:, 0] + 0.138 + ro + 0.35 * (p[:, 1] - 0.06))); d = consuma(d, p, 0.0035, 13, 69, 0.004); w = p + 0.02 * np.stack([rumore(p, 14, 70), rumore(p, 14, 71), rumore(p, 14, 72)], 1); cr = np.maximum(np.abs(w @ _verso(V(0.75, 0.35, 0.55)) + 0.018), np.abs(w[:, 0] + 0.02) * 0.10) - 0.0038
        so = np.maximum(d, -np.maximum(cr, -(d + 0.012))); lu = np.maximum(np.abs(d + 0.0110) - 0.0032, cr); n = liscio(0.50, 0.60, rumore(p, 17, 73) * 0.7 + 0.30 * np.clip(-np.cos(a) * 0 + (p[:, 1] - 0.06) / 0.09, 0, 1) - 0.10 * (p[:, 0] > 0.06)); s_, e = _di((np.maximum(so, -p[:, 1]), 0), (np.maximum(lu, -p[:, 1]), 1)); e["rupe"] = n * (1 - e["gemma"]); return s_ - 0.003 * e["rupe"], e
    return _fai(f, (-0.22, -0.004, -0.12), (0.25, 0.21, 0.13), 0.0044, 4200, luce=(0.008, 0.025, 0.07), colori=0.6)


# ------------------------------------------------------------------ i pegni degli Esattori: quello che resta dei quattro raid
def maschera_rotta():
    """Scheggia di Maschera: metà di un volto laccato, spaccato di sbieco; guarda in su con un occhio vuoto solo, e sulla rottura si vede il legno."""
    G = giro(1, -26) @ giro(0, -30); K = 1.66
    def f(p):
        q = (p - V(0.020, 0.150, -0.010)) @ G; s = Pezzi(); _volto(q / K, s); d = s.d * K; m = specchia(q); x, y, z = q.T
        gu = np.maximum(np.maximum(d, -(d + 0.016)), 0.002 - z); gu = np.maximum(gu, -ellissoide(m, (0.057, 0.017, 0.130), (0.034, 0.0135, 0.070)))
        ta = q @ _verso(V(1.0, 0.46, 0.0)) - 0.034 + 0.034 * (rumore(q, 17, 131) - 0.5) + 0.016 * (rumore(q, 44, 132) - 0.5); gu = np.maximum(gu, ta)
        cr = np.maximum(np.abs(q @ _verso(V(0.35, 1.0, 0.0)) - 0.062 + 0.030 * (rumore(q, 20, 133) - 0.5)) - 0.0030, -(ta + 0.105)); gu = np.maximum(gu, -np.maximum(cr, -(d + 0.009)))          # una crepa che parte dalla rottura e corre sulla fronte
        gu = np.maximum(consuma(gu, p, 0.0022, 20, 134), -p[:, 1]); la = ellissoide(q, (0, -0.108, 0.158), (0.044, 0.022, 0.050))
        return _di((gu, 0), (np.maximum(gu - 0.0008, la), 1), (np.minimum(np.maximum(gu - 0.0008, -(ta + 0.0050)), np.maximum(gu - 0.0008, d + 0.0120)), 2))
    return _fai(f, (-0.20, -0.004, -0.17), (0.17, 0.37, 0.20), 0.0044, 4600, luce=(0.008, 0.025, 0.07), largo=0.02)


def tavoletta():
    """Tavoletta col Tuo Nome: legno nero su due gradini, la punta a tetto, il cordone rosso; quattro segni scritti e, dove c'era la data, i graffi."""
    caso = np.random.default_rng(141); segni = []
    for k in range(4):                                             # non sono lettere di nessuna lingua: aste, traverse e un punto, ogni volta in un altro ordine
        c = 0.330 - 0.052 * k
        for h in caso.permutation([0.016, 0.004, -0.009])[:2]:
            segni.append(((-0.022 * caso.uniform(0.7, 1.0), c + h + 0.002), (0.022 * caso.uniform(0.7, 1.0), c + h - 0.002)))
        segni.append(((0.003, c + 0.021), (caso.uniform(-0.004, 0.004), c - 0.019))); v = caso.choice([-1, 1]); segni.append(((v * 0.006, c - 0.002), (v * 0.023, c - 0.019)))
    def f(p):
        q = (p - V(0, 0.045, 0)) @ giro(0, -5); x, y, z = q.T; w = np.maximum(np.maximum(np.abs(x) - 0.066 - 0.010 * np.clip(y / 0.36, 0, 1), np.abs(z) - 0.0125), np.maximum(y + 0.42 * np.abs(x) - 0.402, -y)) + 0.0010 * np.sin(x * 190 + 9 * rumore(q, 12, 142))
        w = np.maximum(w, -np.maximum(np.hypot(x, y - 0.372) - 0.0085, np.abs(z) - 0.03)); fr = z - 0.0125
        cornice = np.maximum(np.maximum(np.abs(x) - 0.054, np.abs(y - 0.196) - 0.166), 0.0095 - z); w = np.maximum(w, -np.maximum(cornice, -(fr + 0.0035)))
        gr = np.full(len(p), 9.0)
        for a, b in (((-0.040, 0.112), (0.030, 0.092)), ((-0.034, 0.090), (0.040, 0.104)), ((-0.042, 0.072), (0.036, 0.084)), ((-0.020, 0.122), (0.034, 0.062)), ((-0.036, 0.060), (0.026, 0.070))):
            gr = np.minimum(gr, _tratto(np.stack([x, y], 1), np.array(a), np.array(b)) - 0.0026 - 0.0016 * rumore(q, 60, 143))
        w = np.maximum(w, -np.maximum(gr, 0.0045 - z)); b = np.minimum(scatola(p, (0, 0.014, 0), (0.104, 0.016, 0.062), 0.004), scatola(p, (0, 0.040, 0), (0.084, 0.013, 0.046), 0.004)); w = consuma(np.minimum(w, b), p, 0.0018, 24, 144)
        sc = np.full(len(p), 9.0)
        for a, b_ in segni:
            sc = np.minimum(sc, _tratto(np.stack([x, y], 1), np.array(a), np.array(b_)) - 0.0036)
        sc = np.maximum(sc, np.abs(z - 0.0095) - 0.0024)
        Q = lambda t: tuple(V(*t) @ giro(0, -5).T + V(0, 0.045, 0)); co = _cordone(p, [Q((0, 0.372, -0.016)), Q((0, 0.376, 0.0)), Q((0.006, 0.366, 0.020)), Q((0.052, 0.310, 0.026)), Q((0.084, 0.236, 0.022))], 0.0068); co = np.minimum(co, _nappa(p, Q((0.084, 0.238, 0.022)), (0.05, -1, 0.05), 0.085, 0.019))
        return _di((np.maximum(w, -p[:, 1]), 0), (sc, 1), (co, 2))
    return _fai(f, (-0.13, -0.004, -0.09), (0.14, 0.47, 0.10), 0.0040, 4800, luce=(0.006, 0.020, 0.06), intera=20)


def impronta():
    """Impronta Rossa: un foglio di contratto che sta in piedi per come è curvo, gli angoli arricciati, e sopra una mano intera."""
    def f(p):
        x, y, z = p.T; t = np.clip(y / 0.36, 0, 1); z0 = 0.034 - 2.4 * x ** 2 * (1 - 0.35 * t) - 0.055 * t + 0.10 * np.clip((np.abs(x) - 0.085) / 0.05, 0, 1) ** 2 * liscio(0.74, 1.0, t) + 0.010 * (rumore(p, 9, 151) - 0.5)
        orlo = 0.012 * (rumore(p, 26, 152) - 0.5) + 0.005 * (rumore(p, 70, 153) - 0.5); d = np.maximum(np.maximum(np.abs(z - z0) * 0.86 - 0.0046, np.abs(x) - 0.128 + orlo), np.maximum(y - 0.362 + orlo * 1.4, -y))
        q = np.stack([x, y], 1); ma = np.hypot(x / 0.050, (y - 0.128) / 0.056) * 0.05 - 0.05
        for a, b, ra, rb in (((-0.032, 0.172), (-0.046, 0.256), 0.0135, 0.0110), ((-0.007, 0.182), (-0.010, 0.278), 0.0140, 0.0112), ((0.018, 0.178), (0.026, 0.262), 0.0132, 0.0106), ((0.040, 0.160), (0.060, 0.226), 0.0112, 0.0090), ((-0.040, 0.112), (-0.092, 0.160), 0.0150, 0.0122)):
            a, b = np.array(a), np.array(b); ab = b - a; s = np.clip(((q - a) @ ab) / (ab @ ab), 0, 1); r = ra + (rb - ra) * s; piega = 0.0040 * np.exp(-((s - 0.42) / 0.05) ** 2) + 0.0040 * np.exp(-((s - 0.74) / 0.05) ** 2)
            ma = np.minimum(ma, np.linalg.norm(q - a - s[:, None] * ab, axis=1) - r + piega)
        cola = np.minimum(_tratto(q, np.array([0.012, 0.084]), np.array([0.014, 0.030])) - 0.0042, _tratto(q, np.array([-0.020, 0.086]), np.array([-0.021, 0.052])) - 0.0036); ma = np.minimum(ma, cola)
        ma = ma + 0.020 * np.clip(rumore(p, 40, 154) - 0.62, 0, 1); ma = np.maximum(ma, z0 - z)
        return _di((d, 0), (np.maximum(d - 0.0010, ma), 1))
    return _fai(f, (-0.15, -0.004, -0.09), (0.15, 0.39, 0.11), 0.0042, 5000, luce=(0.010, 0.03, 0.08), colori=0.8)


def sonaglio():
    """La Parola Resa: un sonaglio di bronzo grande come un pugno, coricato con la bocca verso chi guarda; quello che c'è dentro si vede dalla fessura."""
    G = giro(1, -34) @ giro(0, -62)
    def f(p):
        q = (p - V(0, 0.128, 0)) @ G; x, y, z = q.T; r = np.linalg.norm(q, axis=1); a = np.arctan2(z, x)
        gu = np.abs(r - 0.112) - 0.0095; fes = np.maximum(np.abs(x) - 0.0095, y + 0.012); fes = np.minimum(fes, np.maximum(np.hypot(x, y + 0.020) - 0.024, -(np.abs(z) - 0.05))); gu = np.maximum(gu, -fes)
        an = np.minimum(anello(q, (0, 0.010, 0), 1, 0.121, 0.0072), anello(q, (0, 0.034, 0), 1, 0.114, 0.0048)); fo = np.maximum(np.abs(r - 0.1215) - 0.0036, np.maximum(np.abs(np.cos(a * 4)) - 0.30, np.abs(y - 0.072) - 0.016))          # le foglie incise in alto
        gu = np.minimum(np.minimum(gu, an), fo); gu = np.minimum(gu, np.minimum(capsula(q, V(0, 0.108, 0), V(0, 0.130, 0), 0.026, 0.017), anello(q, (0, 0.152, 0), 2, 0.024, 0.0080))); gu = consuma(gu, p, 0.0024, 18, 161)
        lu = r - 0.086 + 0.012 * (rumore(q, 22, 162) - 0.5); R = G.T; Q = lambda t: tuple(V(*t) @ R + V(0, 0.128, 0)); e = Q((0, 0.158, 0))
        co = _cordone(p, [e, (e[0] + 0.040, e[1] - 0.020, e[2] - 0.004), (e[0] + 0.082, 0.050, e[2] + 0.050), (e[0] + 0.090, 0.010, e[2] + 0.130)], 0.0085); co = np.minimum(co, _nappa(p, (e[0] + 0.090, 0.016, e[2] + 0.128), (0.10, -0.08, 0.95), 0.085, 0.021))
        return _di((np.maximum(gu, -p[:, 1]), 0), (np.maximum(lu, -p[:, 1]), 1), (np.maximum(co, -p[:, 1]), 2))
    return _fai(f, (-0.16, -0.004, -0.20), (0.24, 0.30, 0.22), 0.0044, 5000, luce=(0.006, 0.020, 0.06))


# ------------------------------------------------------------------ quello che si indossa: quattro gradi per la testa, il corpo, i piedi
def elmo_1():
    """Il cappello di paglia: i giri della treccia e il sottogola di corda."""
    def cono(u, v):
        a = u * T; r = 0.006 + v * 0.238 * (1 + 0.012 * np.sin(a * 3 + 1) + 0.008 * np.sin(a * 7)); g = (v * 13) % 1.0; return r * np.cos(a), 0.176 - 0.150 * v ** 0.86 - 0.010 * np.sin(a * 2 + 0.6) * v ** 2 + 0.0032 * np.sin(g * np.pi) + 0.0012 * np.cos(a * 90 + np.floor(v * 13) * 1.7), r * np.sin(a)
    c = _lamina(cono, 44, 26, 0.0070, 0, 2, lambda u, v: 1.0 - 0.45 * np.exp(-(((v * 13) % 1.0) / 0.16) ** 2)); c = _posa(c, giro(2, 13), (0, 0.030, 0))
    def f(p):
        return _di((np.minimum(np.minimum(_cordone(p, [(0.150, 0.045, 0.06), (0.200, 0.010, 0.150), (0.120, 0.009, 0.230), (0.040, 0.009, 0.245)], 0.0070), _cordone(p, [(-0.130, 0.080, 0.05), (-0.160, 0.012, 0.180), (-0.060, 0.009, 0.250), (0.040, 0.013, 0.240)], 0.0070)), np.linalg.norm(p - V(0.040, 0.014, 0.244), axis=1) - 0.0145), 1))
    return insieme5(c, _fai(f, (-0.22, -0.004, -0.02), (0.24, 0.12, 0.28), 0.0046, 700))


def _coppa(q, r0=0.138, coste=8, alta=1.06):
    """Una coppa d'elmo a spicchi (origine alla base, davanti +z): distanza e angolo."""
    x, y, z = q.T; a = np.arctan2(x, z); h = np.hypot(x, z / 1.06); r = np.sqrt((x / r0) ** 2 + (np.maximum(y, 0) / (r0 * alta)) ** 2 + (z / (r0 * 1.06)) ** 2) * r0; co = 0.0036 * liscio(0.86, 1.0, np.cos(coste / 2 * a) ** 2) * liscio(0.02, 0.06, h)
    return np.maximum(np.abs(r - r0 - co) - 0.0072, -y), a, h, r


def _nuca(q, file=3, r0=0.142, alto=0.034, apre=0.42, davanti=0.30):
    """Le lame che coprono la nuca, una sotto l'altra, legate a punti."""
    x, y, z = q.T; a = np.arctan2(x, z); h = np.hypot(x, z / 1.06); d = np.full(len(q), 9.0); punti = d.copy(); dietro = (np.cos(a) - davanti) * 0.12
    for k in range(file):
        y0 = 0.004 - alto * k; rk = r0 + 0.016 * k + apre * np.clip(y0 - y, 0, 0.06); la = np.maximum(np.abs(h - rk) - 0.0058, np.maximum(y - y0 - 0.004, y0 - alto * 1.18 - y)); d = np.minimum(d, np.maximum(la, dietro + 0.006 * k))
        u = ((a / T * 28) % 1.0 - 0.5) * T * r0 / 28; punti = np.minimum(punti, np.maximum(np.hypot(u, (y - y0 + alto * 0.62)) - 0.0058, np.maximum(np.abs(h - rk - 0.006) - 0.0040, dietro + 0.01)))
    return d, punti


def _testa(f, gira, dove, mn, mx, tri=4200, passo=0.0046):
    """Un elmo scolpito diritto e posato per terra di sbieco."""
    return _posa(_fai(f, mn, mx, passo, tri, luce=(0.008, 0.025, 0.07), largo=0.016), gira, dove)


def elmo_2():
    """L'elmo di bronzo: otto spicchi, il bottone col pennacchio rosso, la tesa, tre lame sulla nuca."""
    def f(q):
        x, y, z = q.T; c, a, h, r = _coppa(q); c = np.minimum(c, np.hypot(h - 0.139, y - 0.005) - 0.0105); c = fondi(c, np.maximum(np.hypot(x, z) - 0.024 + 0.35 * np.abs(y - 0.156), np.abs(y - 0.156) - 0.020), 0.006)
        te = np.maximum(np.maximum((np.abs(y - 0.004 + 0.50 * (h - 0.139)) - 0.0058) * 0.9, h - 0.200 + 0.05 * (1 - np.cos(a))), np.maximum(0.132 - h, 0.42 - np.cos(a))); c = np.minimum(c, te); n, pu = _nuca(q); bo = np.linalg.norm(np.stack([((a / T * 16) % 1.0 - 0.5) * T * 0.139 / 16, y - 0.018, h - 0.143], 1), axis=1) - 0.0062
        pe = np.full(len(q), 9.0)
        for k in range(11):                                                                                              # la coda di crine che ricade sulla nuca
            g = (k - 5) / 5.0; h = 0.5 + 0.5 * np.cos(k * 2.4); pe = fondi(pe, catena(q, *curva([(0, 0.170, 0), (0.016 * g, 0.212 + 0.012 * h, -0.018), (0.040 * g, 0.222 + 0.012 * h, -0.085), (0.064 * g, 0.150 + 0.014 * h, -0.165), (0.086 * g, 0.050 + 0.030 * h, -0.215 + 0.02 * abs(g))], [0.009, 0.013, 0.015, 0.013, 0.002], 4)), 0.004)
        return _di((np.minimum(np.minimum(c, n), bo), 0), (np.minimum(pe, pu), 1))
    return _testa(f, giro(1, 24) @ giro(2, 9), (0, 0.100, 0), (-0.24, -0.125, -0.25), (0.24, 0.30, 0.24))


def elmo_3():
    """L'elmo cornuto: due corna vere, la fronte col suo occhio di giada, la maschera che copre le guance."""
    def f(q):
        x, y, z = q.T; m = specchia(q); c, a, h, r = _coppa(q, 0.138, 6, 1.10); cr = np.maximum(np.abs(x) - 0.0095, np.maximum(np.abs(r - 0.148) - 0.013, -y)); c = np.minimum(np.minimum(c, cr), np.hypot(h - 0.139, y - 0.006) - 0.0120)
        fr = np.maximum(np.abs(r - 0.150) - 0.0065, np.maximum((np.abs(x) * 0.80 + np.abs(y - 0.050) * 0.72) - 0.046, -z)); c = np.minimum(c, fr); gu = np.maximum(np.maximum(np.abs(np.hypot(x, z / 1.06) - 0.146 + 0.10 * y) - 0.0065, np.abs(np.abs(a) - 0.95) * 0.14 - 0.052 - 0.35 * np.clip(y, -0.10, 0)), np.maximum(y - 0.004, -0.108 - y)); c = np.minimum(c, gu); n, pu = _nuca(q, 3, 0.142, 0.036, 0.46, -0.05)
        co, s, an = _lungo_curva(m, [(0.108, 0.062, 0.050), (0.180, 0.092, 0.060), (0.222, 0.160, 0.058), (0.205, 0.240, 0.070), (0.160, 0.282, 0.092)], [0.032, 0.030, 0.024, 0.014, 0.002]); co = co + 0.0020 * np.cos(s * 210) * (1 - liscio(0.10, 0.20, s)); ba = np.linalg.norm((m - V(0.116, 0.066, 0.051)) * V(1, 1, 1), axis=1) - 0.038; ba = np.maximum(ba, -(np.linalg.norm(m - V(0.146, 0.080, 0.055), axis=1) - 0.026)); c = np.minimum(c, ba)
        oc = ellissoide(q, (0, 0.050, 0.158), (0.017, 0.021, 0.013)); return _di((np.minimum(c, n), 0), (np.minimum(oc, pu), 1), (co, 2))
    return _testa(f, giro(1, -20) @ giro(2, -7), (0, 0.112, 0), (-0.27, -0.135, -0.24), (0.27, 0.32, 0.24), 5200)


def elmo_4():
    """L'elmo del drago sopito: la testa del drago fa da coppa, a occhi chiusi, coi suoi baffi e le corna all'indietro; tra le corna, la perla."""
    def f(q):
        x, y, z = q.T; m = specchia(q); c, a, h, r = _coppa(q, 0.138, 10, 1.05); c = np.minimum(c, np.hypot(h - 0.139, y - 0.004) - 0.0115); X = m[:, 0]
        mu = fondi(ellissoide(q, (0, 0.062, 0.168), (0.058, 0.034, 0.066)), ellissoide(m, (0.030, 0.072, 0.222), (0.022, 0.019, 0.020)), 0.018); mu = np.maximum(mu, -ellissoide(m, (0.030, 0.076, 0.243), (0.007, 0.006, 0.010))); so = catena(m, *curva([(0.018, 0.098, 0.150), (0.052, 0.120, 0.138), (0.090, 0.118, 0.100), (0.118, 0.142, 0.045)], [0.013, 0.017, 0.015, 0.004])); pal = catena(m, *curva([(0.034, 0.088, 0.160), (0.058, 0.082, 0.152), (0.084, 0.092, 0.122)], [0.004, 0.0065, 0.004]))
        te = fondi(np.minimum(c, 9.0), np.minimum(mu, np.minimum(so, pal)), 0.010); de = np.full(len(q), 9.0)
        for k in range(4):
            de = np.minimum(de, capsula(m, V(0.050 - 0.003 * k, 0.040, 0.205 - 0.026 * k), V(0.052 - 0.003 * k, 0.014 + 0.006 * (k % 2), 0.208 - 0.026 * k), 0.0070, 0.0015))
        ba = np.minimum(catena(m, *curva([(0.044, 0.066, 0.220), (0.105, 0.052, 0.236), (0.160, 0.080, 0.196), (0.190, 0.050, 0.140)], [0.0085, 0.0070, 0.0055, 0.0015])), catena(m, *curva([(0.070, 0.036, 0.150), (0.120, 0.012, 0.150), (0.150, 0.030, 0.110)], [0.0070, 0.0055, 0.0015])))
        co, s, an = _lungo_curva(m, [(0.066, 0.120, 0.030), (0.098, 0.182, -0.030), (0.118, 0.222, -0.110), (0.110, 0.284, -0.170)], [0.021, 0.018, 0.013, 0.002]); co = np.minimum(co, capsula(m, V(0.104, 0.196, -0.056), V(0.156, 0.244, -0.080), 0.011, 0.002)); cri = np.full(len(q), 9.0)
        for k in range(7):
            g = 0.35 + 0.36 * k; o = V(0, 0.150 * np.sin(g), 0.150 * np.cos(g)); v = V(0, np.sin(g - 0.55) * -1.0 + 1.6 * np.sin(g), 1.6 * np.cos(g) - np.cos(g - 0.55)); v = _verso(V(0, np.sin(g + 0.75), np.cos(g + 0.75))); cri = np.minimum(cri, np.maximum(capsula(q, o, o + v * (0.040 + 0.012 * np.sin(k * 0.9)), 0.013, 0.001), np.abs(x) - 0.0065))
        sq = np.abs(((a / T * 26 + 0.5 * np.floor(y / 0.021)) % 1.0) - 0.5) * T * 0.14 / 26 + np.abs((y / 0.021) % 1.0 - 0.5) * 0.021; te = te + 0.0022 * liscio(0.009, 0.013, sq) * (y > 0.012) * (z < 0.09); n, pu = _nuca(q, 3, 0.142, 0.036, 0.46, 0.05)
        pe = np.linalg.norm(q - V(0, 0.182, 0.052), axis=1) - 0.0185; return _di((np.minimum(te, n), 0), (np.minimum(np.minimum(pe, pu), cri), 1), (np.minimum(np.minimum(de, ba), co), 2))
    return _testa(f, giro(1, 26) @ giro(2, 6), (0, 0.112, 0), (-0.24, -0.135, -0.24), (0.24, 0.32, 0.28), 6200, 0.0042)


def _busto(q):
    """Un busto vuoto in piedi (origine alla vita, davanti +z): la distanza dal guscio, e quella dal corpo pieno per posarci sopra le piastre."""
    x, y, z = q.T; m = specchia(q); s = fondi(ellissoide(q, (0, 0.235, -0.004), (0.186, 0.180, 0.132)), ellissoide(q, (0, 0.050, 0), (0.146, 0.190, 0.114)), 0.05); s = fondi(s, ellissoide(m, (0.082, 0.262, 0.074), (0.088, 0.066, 0.064)), 0.03)
    fuori = np.maximum(np.maximum(-y, -(np.hypot(x, z - 0.012) - 0.074 + 0.30 * np.clip(0.385 - y, 0, 1))), -(np.linalg.norm((m - V(0.196, 0.262, -0.004)) * V(0.55, 1.0, 1.0), axis=1) - 0.078)); return np.maximum(np.abs(s) - 0.0075, fuori), s, fuori


def _lamelle(q, s, fuori, alto, largo, spesso=0.0065, tonde=0.35):
    """File di piastrine sovrapposte sul corpo `s`: ogni fila esce un poco da sotto quella di sopra. Restituisce piastre e punti di cucitura."""
    x, y, z = q.T; a = np.arctan2(x, z); f = np.floor(y / alto); v = y / alto - f; n = T * 0.150 / largo; u = (a / T * n + 0.5 * (f % 2)) % 1.0 - 0.5; giu = 1 - v; bordo = np.maximum(np.abs(u) - 0.455, giu - 0.96 + tonde * (np.abs(u) * 2) ** 3)
    pl = np.maximum(np.maximum(np.abs(s - 0.0075 - 0.0055 * giu) - spesso * 0.5, bordo * largo * 0.7), fuori); pu = np.maximum(np.hypot(np.abs(u) * largo - largo * 0.22, (v - 0.30) * alto) - 0.0042, np.maximum(np.abs(s - 0.0145) - 0.0040, fuori)); return pl, pu


def _gonna(q, falde, lungo, r0, apre, file=3, spazio=0.05):
    """Le falde che pendono dalla vita (y < 0)."""
    x, y, z = q.T; a = np.arctan2(x, z); h = np.hypot(x, z / 0.80); u = (a / T * falde) % 1.0 - 0.5; g = np.clip(-y, 0, 1); gi = np.floor(g / (lungo / file)); v = g / (lungo / file) - gi; rk = r0 + apre * g + 0.007 * (1 - v)
    d = np.maximum(np.maximum(np.abs(h - rk) - 0.0060, (np.abs(u) - 0.5 + spazio) * T * r0 / falde), np.maximum(y - 0.004, -lungo - y + 0.030 * (np.abs(u) * 2) ** 2.5)); pu = np.maximum(np.hypot(((u * 6) % 1.0 - 0.5) * T * r0 / falde / 6, (v - 0.45) * lungo / file) - 0.0046, np.maximum(np.abs(h - rk - 0.0062) - 0.0038, np.maximum((np.abs(u) - 0.40) * 0.2, np.maximum(y, -lungo - y + 0.015)))); return d, pu


def veste_1():
    """La tunica di canapa ripiegata, col colletto in vista, legata con la sua cintura di corda."""
    def f(p):
        x, y, z = p.T; w = 0.0035 * (rumore(p * V(1, 0.2, 1), 14, 70) - 0.5) + 0.003 * np.sin(x * 26 + z * 14); d = np.full(len(p), 9.0)
        for k in range(5):
            y0 = 0.017 + 0.0255 * k; lx, lz = 0.196 - 0.006 * ((k * 3) % 4), 0.148 - 0.005 * ((k * 5) % 3); st = np.maximum(np.maximum(np.abs(x + 0.006 * np.sin(k * 2.1)) - lx, np.abs(z) - lz), 0); d = np.minimum(d, np.hypot(np.maximum(np.abs(y - y0 - w) - 0.0050, 0), st) - 0.0068)
        for k in range(2):                                                                                               # le pieghe sul davanti: due strati che si richiudono
            y0 = 0.030 + 0.051 * k; q = np.stack([y - y0 - w, z - 0.146], 1); d = np.minimum(d, np.maximum(np.maximum(np.abs(np.hypot(q[:, 0], q[:, 1]) - 0.0130) - 0.0062, -q[:, 1]), np.abs(x) - 0.190))
        co = np.full(len(p), 9.0); h = 0.138
        for sx in (1, -1):
            a, b = V(0.066 * sx, h + (0.006 if sx > 0 else 0.0), -0.146), V(-0.026 * sx, h + (0.006 if sx > 0 else 0.0), 0.060); ab = b - a; t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1); e = p - a - t[:, None] * ab; e[:, 1] -= w; co = np.minimum(co, np.maximum(np.hypot(e[:, 0], e[:, 2]) - 0.019, np.abs(e[:, 1]) - 0.0062))
        ma = np.maximum(np.abs(y - 0.137 - w) - 0.0062, np.maximum(np.abs(np.abs(x) - 0.150 + 0.12 * (z + 0.05)) - 0.034, np.abs(z + 0.040) - 0.090)); cor = np.full(len(p), 9.0)
        for dx in (0.0, 0.017):
            q = np.stack([z, y - 0.070], 1); r = np.maximum(np.abs(q[:, 0]) - 0.140, 0), np.maximum(np.abs(q[:, 1]) - 0.052, 0); cor = np.minimum(cor, np.hypot(np.hypot(r[0], r[1]) - 0.025, x - 0.010 - dx) - 0.0072 + 0.0012 * np.cos((z + y) * 260))
        no = np.minimum(ellissoide(p, (0.020, 0.156, 0.035), (0.026, 0.014, 0.018)), np.minimum(_cordone(p, [(0.022, 0.156, 0.040), (0.075, 0.150, 0.085), (0.100, 0.120, 0.165), (0.105, 0.040, 0.180)], 0.0068), _cordone(p, [(0.016, 0.156, 0.040), (-0.030, 0.150, 0.100), (-0.045, 0.110, 0.168), (-0.060, 0.030, 0.184)], 0.0068)))
        return _di((np.minimum(np.maximum(d, -y), ma), 0), (np.minimum(cor, no), 1), (co, 2))
    return _posa(_fai(f, (-0.23, -0.004, -0.18), (0.23, 0.20, 0.22), 0.0046, 4200, luce=(0.006, 0.02, 0.06)), giro(1, -14))


def _spalle(m, su, giu, r, file, apre=0.55):
    """Gli spallacci: lame una sotto l'altra che scendono dal collo verso il braccio (m: già specchiato)."""
    d = np.full(len(m), 9.0); pu = d.copy()
    for k in range(file):
        t = k / max(file - 1, 1); c = V(*su) * (1 - t) + V(*giu) * t; q = (m - c) @ giro(2, -28 - 34 * t); x, y, z = q.T; w = r * (1.0 + 0.10 * t); la = np.maximum(np.abs(np.hypot(np.maximum(y, -9) + 0.105, z * 0.92) - 0.105 - 0.008 * (k % 2)) - 0.0062, np.maximum(np.abs(x) - 0.040, np.abs(z) - w + 0.6 * np.clip(x, 0, 1) ** 1.0 * 0.4)); d = np.minimum(d, la); u = ((z / 0.030) % 1.0 - 0.5) * 0.030; pu = np.minimum(pu, np.maximum(np.hypot(u, x - 0.020) - 0.0050, np.maximum(np.abs(np.hypot(y + 0.105, z * 0.92) - 0.1125 - 0.008 * (k % 2)) - 0.0042, np.abs(z) - w + 0.014)))
    return d, pu


def _corazza(f, seme, tri=6200):
    """Un busto sta in piedi da solo sulle sue falde, un poco girato."""
    return _posa(_fai(f, (-0.33, -0.150, -0.24), (0.33, 0.47, 0.27), 0.0052, tri, luce=(0.010, 0.035, 0.09), largo=0.018, colori=1.1), giro(1, seme), (0, 0.138, 0))


def veste_2():
    """La corazza lamellare: piastrine di ferro legate col filo rosso, spallacci a tre lame, quattro falde."""
    def f(q):
        g, s, fu = _busto(q); m = specchia(q); la, pu = _lamelle(q, s, fu, 0.044, 0.040); go, pg = _gonna(q, 6, 0.132, 0.150, 0.42); sp, ps = _spalle(m, (0.158, 0.352, 0), (0.236, 0.262, 0), 0.080, 3); x, y, z = q.T; ci = np.maximum(np.abs(s - 0.010) - 0.011, np.abs(y - 0.010) - 0.017)
        col = np.maximum(np.abs(np.hypot(x, z - 0.012) - 0.082 - 0.25 * np.clip(y - 0.36, 0, 1)) - 0.0070, np.abs(y - 0.382 + 0.20 * z) - 0.022); fi = ellissoide(q, (0, 0.010, 0.142), (0.028, 0.024, 0.014)); return _di((np.minimum(np.minimum(g, la), np.minimum(go, sp)), 0), (np.minimum(np.minimum(pu, pg), ps), 1), (np.minimum(np.minimum(ci, col), fi), 2))
    return _corazza(f, 18)


def veste_3():
    """L'armatura di giada: piastre di pietra cucite agli angoli col filo d'oro, lo specchio rotondo sul petto."""
    def f(q):
        g, s, fu = _busto(q); m = specchia(q); x, y, z = q.T; a = np.arctan2(x, z); al, la = 0.062, 0.060; fi = np.floor(y / al); v = (y / al - fi - 0.5) * al; u = (((a / T * 16) % 1.0) - 0.5) * T * 0.150 / 16; pl = np.maximum(np.maximum(np.abs(s - 0.0105) - 0.0085, np.hypot(np.maximum(np.abs(u) - la * 0.5 + 0.014, 0), np.maximum(np.abs(v) - al * 0.5 + 0.014, 0)) - 0.0115), fu)
        un, vn = la * 0.5 - np.abs(u), al * 0.5 - np.abs(v); fil = np.minimum(np.maximum(np.abs(un - vn) - 0.0026, np.maximum(un, vn) - 0.016), 9.0); fil = np.maximum(fil, np.maximum(np.abs(s - 0.0185) - 0.0036, fu)); c = V(0, 0.250, 0.166); w = q - c; r = np.hypot(w[:, 0], w[:, 1]); di = np.maximum(r - 0.056, np.abs(w[:, 2] + 0.020) - 0.020 - 0.006 * np.sqrt(np.clip(1 - (r / 0.056) ** 2, 0, 1))); an = anello(q, (0, 0.250, 0.168), 2, 0.058, 0.0085)
        go, pg = _gonna(q, 5, 0.128, 0.152, 0.44, 2, 0.04); sp, ps = _spalle(m, (0.150, 0.352, 0), (0.226, 0.268, 0), 0.086, 3); ci = np.maximum(np.abs(s - 0.012) - 0.012, np.abs(y - 0.008) - 0.015); col = np.maximum(np.abs(np.hypot(x, z - 0.012) - 0.082 - 0.35 * np.clip(y - 0.36, 0, 1)) - 0.0075, np.abs(y - 0.388 + 0.20 * z) - 0.026); return _di((np.minimum(np.minimum(pl, di), np.minimum(go, sp)), 0), (np.minimum(np.minimum(np.minimum(fil, an), np.minimum(pg, ps)), ci), 1), (np.minimum(g, col), 2))
    return _corazza(f, -16, 6800)


def veste_4():
    """L'armatura delle nubi: squame sul busto, spallacci a ricciolo di nuvola, la perla nello specchio del petto, la fascia annodata in vita."""
    cresta = curva([(0.104, 0.378, 0), (0.172, 0.376, 0), (0.236, 0.352, 0), (0.290, 0.362, 0), (0.306, 0.408, 0), (0.276, 0.444, 0), (0.236, 0.432, 0), (0.230, 0.398, 0), (0.256, 0.386, 0)], [0.0085, 0.0085, 0.0085, 0.0085, 0.0085, 0.0085, 0.0090, 0.0100, 0.0130], 4)
    def f(q):
        g, s, fu = _busto(q); m = specchia(q); x, y, z = q.T; la, pu = _lamelle(q, s, fu, 0.036, 0.044, 0.0070, 0.62)
        ar = catena(m * V(1, 1, 0), *cresta, 0.002); lz = np.abs(m[:, 2]); wz = 0.080 + 0.012 * np.cos(m[:, 0] * 26); sp, ps = _spalle(m, (0.168, 0.330, 0), (0.246, 0.246, 0), 0.084, 3); sp = np.minimum(sp, np.maximum(ar, lz - wz)); nu = np.minimum(np.maximum(ar - 0.0042, np.abs(lz - wz + 0.004) - 0.0062), ps); w = q - V(0, 0.246, 0.166); r = np.hypot(w[:, 0], w[:, 1]); b = np.arctan2(w[:, 1], w[:, 0]); di = np.minimum(np.maximum(r - 0.058 - 0.008 * np.cos(b * 6), np.abs(w[:, 2] + 0.018) - 0.018), anello(q, (0, 0.246, 0.170), 2, 0.041, 0.0075)); pe = np.linalg.norm(w - V(0, 0, 0.004), axis=1) - 0.031
        nas = np.full(len(q), 9.0)
        for c in (((0.030, 0.128, 0.128), (0.075, 0.160, 0.128), (0.108, 0.132, 0.104), (0.088, 0.108, 0.112)), ((0.052, 0.330, 0.106), (0.100, 0.345, 0.082), (0.112, 0.312, 0.092), (0.090, 0.304, 0.106))):
            nas = np.minimum(nas, catena(m, *curva(list(c), [0.0085, 0.0095, 0.0080, 0.0050], 5)))
        go, pg = _gonna(q, 7, 0.136, 0.152, 0.52, 4, 0.03); ci = np.maximum(np.abs(s - 0.013) - 0.014, np.abs(y - 0.012 - 0.006 * np.sin(np.arctan2(x, z) * 3)) - 0.022); no = np.minimum(ellissoide(q, (0.030, 0.012, 0.146), (0.028, 0.024, 0.018)), np.minimum(_cordone(q, [(0.030, 0.010, 0.158), (0.052, -0.045, 0.178), (0.044, -0.118, 0.202)], 0.010, 8), _cordone(q, [(0.030, 0.010, 0.158), (0.010, -0.050, 0.180), (0.016, -0.100, 0.198)], 0.010, 8)))
        col = np.maximum(np.abs(np.hypot(x, z - 0.012) - 0.084 - 0.55 * np.clip(y - 0.35, 0, 1)) - 0.0075, np.maximum(np.abs(y - 0.398 + 0.10 * z) - 0.044 + 0.02 * np.cos(np.arctan2(x, z) * 6), -0.99 + 0 * x)); return _di((np.minimum(np.minimum(g, la), np.minimum(go, sp)), 0), (np.minimum(np.minimum(np.minimum(nu, di), np.minimum(nas, col)), pg), 1), (np.minimum(np.minimum(ci, no), pe), 2))
    return _corazza(f, 14, 7600)


def _stivale(q, alto, su=0.0, gonfia=0.0, seme=0):
    """Uno stivale (tacco verso -z, punta verso +z): la distanza dalla pelle, quella dalla suola, e il pieno per posarci sopra il resto."""
    x, y, z = q.T; pi = catena(q, *curva([(0, 0.052, -0.062), (0, 0.054, -0.010), (0, 0.047, 0.060), (0.004, 0.040 + 0.25 * su, 0.118), (0.004, 0.040 + su, 0.150)], [0.047, 0.047, 0.045, 0.037, 0.016 if su > 0 else 0.024], 5), 0.01); pi = np.maximum(pi, 0.012 - y); ga = np.hypot(x, (z + 0.030 + 0.05 * np.clip(y - 0.12, 0, 1)) / 1.06) - 0.050 - 0.075 * np.clip(y - 0.09, 0, 0.30) - 0.0035 * np.sin(y * 85 + 2 * np.sin(np.arctan2(z, x) + seme)) * (1 - liscio(0.12, 0.22, y)) - gonfia * np.exp(-((y - alto * 0.72) / 0.06) ** 2)
    ga = np.maximum(np.maximum(ga, y - alto - 0.10 * z), 0.03 - y); s = fondi(pi, ga, 0.030); d = np.maximum(s, -np.maximum(np.hypot(x, (z + 0.030 + 0.05 * np.clip(y - 0.12, 0, 1)) / 1.06) - 0.042 - 0.075 * np.clip(y - 0.09, 0, 0.30), 0.075 - y))
    lar = 0.047 + 0.006 * np.sin((z + 0.10) * 13); so = np.maximum(np.maximum(np.abs(x) - lar * np.sqrt(np.clip(1 - (np.clip(np.abs(z - 0.020) - 0.085, 0, 1) / 0.062) ** 2, 0, 1)), np.abs(y - 0.0095) - 0.0095), np.abs(z - 0.020) - 0.146) * 0.8; return d, so, s


def _paio(uno, mn, mx, gira, tri, passo=0.0044):
    """Il paio: uno in piedi, l'altro coricato lì accanto."""
    a = _fai(uno, mn, mx, passo, tri // 2, luce=(0.007, 0.022, 0.07), largo=0.014); b = _posa((a[0] * V(-1, 1, 1), a[1] * V(-1, 1, 1), a[2], a[3][:, [0, 2, 1]]), giro(1, gira) @ giro(2, -84), (0.0, 0.0, 0.0)); b = (b[0] - V(b[0][:, 0].min() - 0.045, b[0][:, 1].min(), 0.02), *b[1:]); return insieme5(_posa(a, giro(1, -12), (-0.060, 0, 0)), b)


def stivali_1():
    """I sandali di corda: la suola intrecciata a spirale e i lacci sciolti."""
    def uno_(p):
        x, y, z = p.T; lar = 0.050 + 0.010 * np.sin((z + 0.12) * 11); e = np.maximum(np.abs(z) - 0.095, 0); r = np.hypot(np.maximum(np.abs(x) - lar + 0.040, 0), np.maximum(np.abs(z) - 0.085, 0)) - 0.040 + 0.0 * e; giri = np.abs(((r / 0.0115) % 1.0) - 0.5) * 0.0115
        so = np.maximum(r, np.abs(y - 0.0125) - 0.0085 - np.sqrt(np.clip(0.0058 ** 2 - giri ** 2, 0, 1)) + 0.0012 * np.cos((x + z) * 420)); la = np.minimum(_cordone(p, [(0.0, 0.020, 0.080), (0.022, 0.052, 0.030), (0.052, 0.022, -0.030)], 0.0066), _cordone(p, [(0.0, 0.020, 0.080), (-0.022, 0.052, 0.030), (-0.052, 0.022, -0.030)], 0.0066))
        la = np.minimum(la, np.minimum(_cordone(p, [(0.050, 0.022, -0.035), (0.030, 0.075, -0.075), (-0.030, 0.075, -0.075), (-0.050, 0.022, -0.035)], 0.0062), _cordone(p, [(0.050, 0.024, -0.040), (0.090, 0.010, -0.070), (0.105, 0.008, -0.010), (0.085, 0.008, 0.045)], 0.0058))); return _di((np.maximum(so, -y), 0), (np.maximum(la, -y), 1))
    a = _fai(uno_, (-0.10, -0.004, -0.15), (0.13, 0.10, 0.15), 0.0040, 2300, luce=(0.005, 0.016, 0.05)); return insieme5(_posa(a, giro(1, 10), (-0.075, 0, 0)), _posa(a, giro(1, -28) @ giro(2, 9), (0.078, 0.014, 0.035)))


def stivali_2():
    """Gli stivali di cuoio: il risvolto in cima, i lacci incrociati, la suola cucita."""
    def f(p):
        d, so, s = _stivale(p, 0.265, 0.0, 0.004); x, y, z = p.T; zc = z + 0.030 + 0.05 * np.clip(y - 0.12, 0, 1); h = np.hypot(x, zc / 1.06); r = 0.050 + 0.075 * np.clip(y - 0.09, 0, 0.30); ri = np.maximum(np.abs(h - r - 0.0085 - 0.05 * np.clip(0.262 - y, 0, 1)) - 0.0062, np.abs(y - 0.238 - 0.10 * z - 0.006 * np.sin(np.arctan2(zc, x) * 3)) - 0.028); la = np.full(len(p), 9.0)
        for k in range(4):
            y0 = 0.100 + 0.028 * k
            for m in (1, -1):
                t = np.clip(x / 0.060 * m + 0.5, 0, 1); la = np.minimum(la, np.maximum(np.maximum(np.abs(y - y0 - 0.028 * t) - 0.0050, np.abs(s - 0.003) - 0.0052), np.maximum(np.abs(x) - 0.026, -zc)))
        cu = np.maximum(np.abs(((z / 0.017) % 1.0) - 0.5) * 0.017 - 0.0040, np.maximum(np.abs(so) - 0.003, np.abs(y - 0.0105) - 0.0030)); return _di((np.minimum(d, ri), 0), (np.minimum(la, cu), 1), (so, 2))
    return _paio(f, (-0.09, -0.004, -0.14), (0.09, 0.29, 0.19), 62, 4600)


def stivali_3():
    """Gli stivali del vento: alti, con le lame sullo stinco e un'ala per parte."""
    penne = [((0.046, 0.215 - 0.012 * k, -0.040), (0.072 + 0.004 * k, 0.262 - 0.030 * k, -0.098 - 0.006 * k), (0.086 + 0.003 * k, 0.312 - 0.046 * k, -0.176 + 0.004 * k)) for k in range(6)]
    def f(p):
        d, so, s = _stivale(p, 0.320, 0.012); x, y, z = p.T; zc = z + 0.030 + 0.05 * np.clip(y - 0.12, 0, 1); a = np.arctan2(x, zc); st = np.full(len(p), 9.0)
        for k in range(4):
            y0 = 0.130 + 0.046 * k; st = np.minimum(st, np.maximum(np.abs(s - 0.0085 - 0.10 * np.clip(y0 + 0.030 - y, 0, 0.06)) - 0.0048, np.maximum(np.abs(y - y0 - 0.05 * np.cos(a)) - 0.027, (np.abs(a) - 0.95) * 0.055)))
        pu = np.maximum(np.abs(s - 0.004) - 0.0055, np.maximum(0.074 - z, 9.0 * (z < 0.05) + 0.018 - y)); al = np.full(len(p), 9.0)
        for a_, b_, c_ in penne:
            pt, rg = curva([a_, b_, c_], [0.011, 0.016, 0.004], 5); al = np.minimum(al, catena(p, pt, rg, 0.0, (0.42, 1.0, 1.0)) if False else catena((p - V(0.066, 0, 0)) * V(2.1, 1, 1) + V(0.066, 0, 0), pt, rg) * 0.62)
        bo = np.maximum(np.abs(s - 0.004) - 0.0075, np.abs(y - 0.313 - 0.10 * z) - 0.0095); return _di((d, 0), (np.minimum(np.minimum(al, bo), pu), 1), (np.minimum(st, so), 2))
    return _paio(f, (-0.10, -0.004, -0.22), (0.13, 0.36, 0.19), 60, 5600)


def stivali_4():
    """Gli stivali di nuvola: la punta che si arriccia, le nuvole sul collo del piede e sull'orlo, la gemma sullo stinco."""
    t = np.linspace(0, 1, 15); ric = []
    for c, r0, g0, gi in (((0.0, 0.074, 0.158), 0.030, -2.0, -1.35), ):
        an = g0 + gi * T * (1 - t); rr = 0.004 + r0 * t; ric.append(([(c[0], c[1] + q_ * np.sin(b), c[2] + q_ * np.cos(b)) for q_, b in zip(rr, an)], [0.0085 + 0.0055 * w for w in t]))
    lato = []
    for c, r0, m in (((0.058, 0.112, -0.030), 0.026, 1), ((0.050, 0.075, 0.030), 0.021, -1), ((0.068, 0.265, -0.045), 0.028, -1)):
        an = 0.6 + T * 1.3 * t; rr = 0.004 + r0 * t; lato.append(([(c[0], c[1] + q_ * np.sin(b), c[2] + m * q_ * np.cos(b)) for q_, b in zip(rr, an)], [0.0062 + 0.0042 * w for w in t]))
    def f(p):
        d, so, s = _stivale(p, 0.330, 0.014, 0.003); m = specchia(p); x, y, z = p.T; zc = z + 0.030 + 0.05 * np.clip(y - 0.12, 0, 1); a = np.arctan2(x, zc); nu = np.full(len(p), 9.0)
        for c in ric:
            nu = np.minimum(nu, catena(p, c[0], c[1], 0.002))
        for c in lato:
            nu = np.minimum(nu, catena(m, c[0], c[1], 0.002))
        sc = np.maximum(np.abs(s - 0.0075) - 0.0060, np.maximum(np.abs(a) * 0.055 - 0.052 + 0.12 * np.abs(y - 0.215), np.abs(y - 0.215) - 0.092)); go = ellissoide(p, (0, 0.232, 0.047), (0.017, 0.024, 0.014)); an_ = np.maximum(np.abs(np.hypot(x / 1.0, (y - 0.232) / 1.35) - 0.0215) - 0.0050, np.abs(s - 0.014) - 0.0065); bo = np.maximum(np.abs(s - 0.006) - 0.0095, np.abs(y - 0.322 - 0.10 * z - 0.008 * np.cos(a * 5)) - 0.013)
        return _di((np.minimum(d, sc), 0), (np.minimum(np.minimum(nu, bo), an_), 1), (np.minimum(so, go), 2))
    return _paio(f, (-0.11, -0.004, -0.15), (0.11, 0.37, 0.23), 58, 6200)


# ------------------------------------------------------------------ i tael
def _moneta(n=26, tutta=True, r=0.060, h=0.0055):
    """Una moneta col buco quadrato e i due orli rialzati, distesa (asse y); `tutta` = False: solo l'orlo, per quelle strette nella filza."""
    a = np.linspace(0, T, n + 1) + np.pi / 4; b = (np.abs(np.cos(a)) ** 9 + np.abs(np.sin(a)) ** 9) ** (-1 / 9.0) * 0.0135; pezzi = []
    if tutta:
        giro_ = [(0, 0.0, -h), (0, 0.0, h), (0, 0.0055, h), (0, 0.0075, h - 0.0024), (1, -0.0095, h - 0.0024), (1, -0.0070, h), (1, -0.0016, h), (1, 0.0, h - 0.0018)]
        giro_ += [(q, d, -y) for q, d, y in giro_[::-1]]
    else:
        giro_ = [(1, -0.026, h - 0.0024), (1, -0.0095, h - 0.0024), (1, -0.0070, h), (1, -0.0016, h), (1, 0.0, h - 0.0018), (1, 0.0, -h + 0.0018), (1, -0.0016, -h), (1, -0.0095, -h)]
    for i in range(len(giro_) - 1):
        P = []
        for q, d, y in giro_[i:i + 2]:
            g = b + d if q == 0 else np.full(len(a), r + d); P.append(np.stack([g * np.cos(a), np.full(len(a), y), g * np.sin(a)], 1))
        P = np.stack(P); Q = np.cross(np.gradient(P, axis=1), (P[1] - P[0])[None]); Q /= np.maximum(np.linalg.norm(Q, axis=2, keepdims=True), 1e-9); q0, d0, y0 = giro_[i]; q1, d1, y1 = giro_[i + 1]
        # fuori è la parte opposta al mezzo del metallo (raggio 0,036, altezza 0)
        me = P.mean(0); c = np.stack([0.036 * np.cos(a), np.zeros(len(a)), 0.036 * np.sin(a)], 1); Q = np.where((((me - c) * Q[0]).sum(1) < 0)[None, :, None], -Q, Q)
        C = _colori(P.shape[1] * 2).reshape(2, -1, 4); C[..., 2] = 1.0 if y0 == y1 and abs(y0) == h else 0.0; C[..., 0] = 0.62 if abs(y0) < h and y0 == y1 and q0 != q1 else 1.0; pezzi.append(_griglia(P, Q, C))
    if tutta:                                   # i quattro segni attorno al buco: gocce, non lettere
        for k in range(4):
            g = giro(1, 90 * k + 45); pezzi.append(_posa(_palla((0, 0, 0), 0.0078, 8, 0, (0.55, 0.42, 1.25)), g, tuple(g @ V(0, h - 0.0026, 0.0345))))
    return insieme5(*pezzi)


def monete():
    """I tael: una filza di monete coricata, infilata nel suo cordoncino rosso, qualcuna scivolata via, e un lingottino d'argento a barchetta."""
    dado = np.random.default_rng(5); pezzi = []; quante = 11
    for k in range(quante):
        u = k / (quante - 1); an = 26 * (u - 0.5); dove = V(-0.085 + 0.150 * u, 0.0598, -0.030 + 0.020 * np.cos((u - 0.5) * 2.4)); G = giro(1, -an * 0.8) @ giro(2, -90 + dado.uniform(-4, 4)) @ giro(1, dado.uniform(0, 90)); pezzi.append(_posa(_moneta(24, k in (0, quante - 1)), G, tuple(dove)))
    for x, z, sotto, pende, gira_ in ((0.075, 0.085, 0.0055, 0, 20), (0.128, 0.052, 0.0055, 0, 65), (0.100, 0.066, 0.0195, 7, 40), (-0.060, 0.098, 0.0055, 0, 5), (-0.004, 0.066, 0.024, 21, 75)):
        pezzi.append(_posa(_moneta(28), giro(1, gira_) @ giro(0, pende), (x, sotto, z)))
    def f(p):
        co = _cordone(p, [(-0.128, 0.030, -0.020), (-0.110, 0.052, -0.024), (-0.085, 0.060, -0.020), (0.0, 0.060, -0.010), (0.066, 0.060, -0.020), (0.092, 0.052, -0.026), (0.112, 0.016, -0.010), (0.136, 0.006, 0.010)], 0.0058, 90.0)
        co = np.minimum(co, _cordone(p, [(-0.128, 0.030, -0.020), (-0.142, 0.008, 0.000), (-0.128, 0.006, 0.034)], 0.0058, 90.0)); no = np.minimum(ellissoide(p, (-0.130, 0.030, -0.019), (0.0125, 0.0115, 0.0125)), ellissoide(p, (0.100, 0.036, -0.020), (0.0125, 0.0120, 0.0125)))
        na = np.minimum(_nappa(p, (-0.128, 0.0125, 0.034), (0.22, -0.05, 1.0), 0.058, 0.0125), _nappa(p, (0.136, 0.0125, 0.010), (1.0, -0.05, 0.42), 0.052, 0.0125))
        q = (p - V(0.030, 0.0, -0.108)) @ giro(1, -16); x, y, z = q.T; t = np.clip(np.abs(x) / 0.098, 0, 1); half = 0.050 * np.sqrt(np.clip(1 - t ** 2.6, 0, 1)) * (0.60 + 0.40 * np.clip(y / 0.055, 0, 1))
        ba = np.maximum(np.maximum(np.abs(z) - half, y - (0.040 + 0.046 * t ** 2.2)), 0.016 * t ** 2 - y) * 0.72; ba = np.maximum(ba, -ellissoide(q, (0, 0.082, 0), (0.090, 0.040, 0.041))); ba = fondi(ba, ellissoide(q, (0, 0.040, 0), (0.044, 0.034, 0.033)), 0.006)
        return _di((np.minimum(np.minimum(co, no), na), 1), (np.maximum(ba, -p[:, 1]), 2))
    c = insieme5(*pezzi, _fai(f, (-0.165, -0.002, -0.175), (0.205, 0.095, 0.105), 0.0036, 3600)); return (np.maximum(c[0], V(-9, 0.0, -9)), *c[1:])


# ------------------------------------------------------------------ i cimeli dei capi
def corona():
    """La corona di chi sedeva: un cerchio di ferro con le lame dritte; una manca, una è piegata, e la polvere le è rimasta attaccata."""
    n = 11; pezzi = [_tornio([(0.128, 0.0), (0.138, 0.0), (0.142, 0.010), (0.136, 0.020), (0.136, 0.044), (0.143, 0.052), (0.138, 0.062), (0.128, 0.062), (0.124, 0.050), (0.124, 0.012), (0.128, 0.0)], 44)]
    pezzi[0][2][:, 1] = np.where((pezzi[0][0][:, 1] > 0.045) | (pezzi[0][0][:, 1] < 0.012), 0.0, 1.0)
    for k in range(n):
        if k == 4:
            continue
        alta = 0.205 + 0.075 * np.cos((k / n) * T) ** 2 * (1 if np.cos((k / n) * T) > 0 else 0.35); piega = 0.55 if k == 7 else 0.0; larga = 0.030
        def lama(u, v, alta=alta, piega=piega):
            x = u * 2 - 1; w = larga * (1 - v ** 1.7 * 0.985) * (1 + 0.35 * np.sin(np.clip(v * 1.5, 0, 1) * np.pi)); y = 0.040 + alta * v; r = 0.136 + 0.052 * v ** 2 - 0.030 * v ** 4 + piega * 0.10 * v ** 2; return x * w + piega * 0.05 * v ** 2, y - piega * 0.05 * v ** 2, r - 0.10 * (x * w) ** 2 / 0.03 - 0.006 * np.abs(x)
        pezzi.append(_posa(_lamina(lama, 4, 9, lambda u, v: 0.0085 - 0.005 * v, 0, 0, lambda u, v: 0.45 + 0.55 * liscio(0.0, 0.3, v), True), giro(1, k * 360.0 / n)))
        pezzi.append(_posa(_palla((0, 0.032, 0.1395), 0.0105, 10, 2, (0.8, 1.2, 0.6)), giro(1, (k + 0.5) * 360.0 / n)))
    c = insieme5(*pezzi); c = _posa(c, giro(1, 14) @ giro(0, -9)); return (c[0] - V(0, c[0][:, 1].min(), 0), *c[1:])


def diadema():
    """Il diadema del Dormiente: un filo d'argento, la luna piena tenuta tra due rami, e tre gocce che pendono sulla fronte."""
    pezzi = [_lamina(lambda u, v: ((0.137 + 0.004 * np.cos(v * T)) * np.sin(u * T), 0.030 + 0.011 * np.sin(v * T) + 0.020 * np.cos(u * T) ** 3 * (np.cos(u * T) > 0), (0.137 + 0.004 * np.cos(v * T)) * np.cos(u * T)), 54, 8, 0.0012, 0, 0, None, False)]
    for m in (1, -1):
        for a0, su, giu in ((0.26, 0.150, 0.030), (0.62, 0.110, 0.034), (0.98, 0.075, 0.034), (1.32, 0.050, 0.034)):
            def ramo(u, v, a0=a0, su=su, giu=giu, m=m):
                x = u * 2 - 1; a = m * (a0 + 0.16 * v ** 1.4 * (1 if a0 > 0.3 else -0.55)); w = 0.0135 * np.sin(np.clip(v * 0.86 + 0.14, 0, 1) * np.pi) ** 0.8; y = giu + 0.012 + su * v; r = 0.139 + 0.016 * v; b = a + x * w / r; return r * np.sin(b), y, r * np.cos(b) - 0.002 * np.abs(x)
            pezzi.append(_lamina(ramo, 4, 8, 0.0040, 0, 0, None, m > 0))
    pezzi.append(_posa(_palla((0, 0, 0), 0.047, 30, 1, (1, 1, 0.34)), giro(0, -8), (0, 0.122, 0.152)))
    pezzi.append(_posa(_lamina(lambda u, v: ((0.0525 + 0.0055 * np.cos(v * T)) * np.sin(u * T), 0.0060 * np.sin(v * T), (0.0525 + 0.0055 * np.cos(v * T)) * np.cos(u * T)), 34, 8, 0.0012, 0, 0, None, False), giro(0, 82), (0, 0.122, 0.150)))
    for x, y, r in ((0.0, 0.028, 0.0125), (0.034, 0.030, 0.0085), (-0.034, 0.030, 0.0085)):
        pezzi.append(_palla((x, y - 0.004, np.sqrt(0.139 ** 2 - x * x) + 0.007), r, 14, 1, (0.75, 1.3, 0.75)))
    c = insieme5(*pezzi); c = _posa(c, giro(1, -18) @ giro(0, -7)); return (c[0] - V(0, c[0][:, 1].min(), 0), *c[1:])


def maschera():
    """La maschera del Miraggio: un volto d'oro a occhi vuoti, con dietro i raggi del sole, posata per terra contro un mucchietto di sabbia."""
    G = giro(1, 14) @ giro(0, -27); K = 1.50
    def f(p):
        q = (p - V(0, 0.168, 0.012)) @ G; w = q / K; s = Pezzi(); _volto(w, s); d = s.d * K; m = specchia(q); x, y, z = q.T; d = np.maximum(d, -(d + 0.015)); d = np.maximum(d, -(z - 0.012)); d = np.maximum(d, -ellissoide(m, (0.052, 0.016, 0.130), (0.030, 0.0115, 0.060)))
        fr = np.maximum(np.abs(np.hypot(x / 0.92, (y + 0.004) / 1.12) - 0.150) - 0.010, np.abs(z - 0.020) - 0.0085); go = ellissoide(q, (0, 0.092, 0.142), (0.013, 0.019, 0.010)); sa = _ciottolo(p, (0.0, 0.012, -0.050), (0.150, 0.050, 0.090), 91, 7); la = np.full(len(p), 9.0)
        for c in (((0.085, -0.020, 0.090), (0.090, -0.060, 0.100), (0.078, -0.098, 0.098)),):
            la = np.minimum(la, catena(m, *curva(list(c), [0.0050, 0.0060, 0.0030], 5)))
        return _di((np.maximum(np.minimum(d, la), -p[:, 1]), 0), (np.maximum(np.minimum(fr, go), -p[:, 1]), 1), (np.maximum(sa + 0.004 * rumore(p, 40, 91), -p[:, 1]), 2))
    volto = _fai(f, (-0.22, -0.004, -0.18), (0.22, 0.40, 0.20), 0.0044, 5200, luce=(0.008, 0.025, 0.07), largo=0.02); raggi = []
    for k in range(17):
        a = -118 + 236.0 * k / 16; lungo = 0.110 if k % 2 == 0 else 0.070
        def r(u, v, lungo=lungo, k=k):
            x = u * 2 - 1; w = 0.0165 * (1 - v) ** 0.8 + 0.0008; return x * w + 0.010 * np.sin(v * 5.5) * (k % 2), 0.158 + lungo * v, -0.004 * np.abs(x) + 0.0 * v
        raggi.append(_posa(_lamina(r, 4, 6, 0.0055, 1, 1, lambda u, v: 0.6 + 0.4 * v, True), G @ giro(2, -a), tuple(V(0, 0.168, 0.012) + G @ V(0, 0, 0.020))))
    c = insieme5(volto, *raggi); return (np.maximum(c[0], V(-9, 0.0, -9)), *c[1:])


# ------------------------------------------------------------------ le lanterne: di carta, una forma per rarità; origine dove si annoda il filo, il corpo sta in su
# UV per lo shader (lanterna_bottino): u = 0 il corpo, 1 il filo, 2 la nappa; v = quanto è in alto (0-1)
def _uv(forma, u, v=None):
    k = np.zeros((len(forma[0]), 2)); k[:, 0] = u; k[:, 1] = forma[0][:, 1] if v is None else v; return (*forma[:4], k)


def _carta(profilo, n, lobi=0, quanto=0.0, cerchi=0):
    """La carta tesa sulle stecche: profilo (raggio, altezza); `lobi` stecche in piedi, o `cerchi` di bambù uno sopra l'altro. B dei colori = dove passa la stecca."""
    pr = np.array(profilo, float); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))]); t /= t[-1]; m = max(12, cerchi * 4) if cerchi else 16; v = np.linspace(0, 1, m + 1); r = np.interp(v, t, pr[:, 0]); y = np.interp(v, t, pr[:, 1]); a = np.linspace(0, T, n + 1)
    st = np.zeros((m + 1, n + 1))
    if lobi:
        c = np.abs(np.cos(a * lobi / 2)); R = r[:, None] * (1 - quanto + quanto * np.sqrt(1 - np.minimum(c, 1) ** 2 + 1e-9)[None]); st = np.broadcast_to((c > 0.97).astype(float), st.shape).copy()
    else:
        k = np.abs(np.cos(v * cerchi * np.pi)); R = np.broadcast_to((r * (1 - quanto * k ** 3))[:, None], st.shape).copy(); st = np.broadcast_to((k > 0.97).astype(float)[:, None], st.shape).copy()
    P = np.stack([R * np.cos(a), np.broadcast_to(y[:, None], R.shape), R * np.sin(a)], 2); Q = _normali(P); Q[:, 0] = Q[:, -1] = _verso(Q[:, 0] + Q[:, -1]); fuori = np.einsum("ijk,ijk->ij", Q, P * V(1, 0, 1)) < 0; Q[fuori] *= -1
    C = _colori(R.size).reshape(R.shape + (4,)); C[..., 2] = st; C[..., 0] = 0.55 + 0.45 * np.sin(np.clip(v, 0, 1) * np.pi)[:, None]; g = _griglia(P, Q, C); return _uv(g, 0.0, np.broadcast_to(v[:, None], R.shape).reshape(-1))


def _filo():
    """Il filo (alto uno: lo tende lo shader), col suo nodo in fondo."""
    return _uv(_tornio([(0.0052, 0.0), (0.0052, 0.25), (0.0052, 0.5), (0.0052, 0.75), (0.0052, 1.0)], 4, 2), 1.0)


def _fiocco(dove, lunga, r, n=12):
    """Una nappa appesa: la testa, la legatura, i fili che si aprono."""
    p = [(0.0, 0.0), (r * 0.55, -0.02 * lunga), (r * 0.70, -0.12 * lunga), (r * 0.42, -0.22 * lunga), (r * 0.60, -0.30 * lunga), (r * 0.92, -0.70 * lunga), (r * 1.0, -1.0 * lunga), (0.0, -0.97 * lunga)]; f = _tornio(p[::-1], n, 2); return _uv((f[0] + V(*dove), *f[1:]), 2.0, 0.0)


def lanterna_1():
    """Pregiato: un bariletto di carta sui cerchi di bambù."""
    co = _carta([(0.060, 0.030), (0.092, 0.060), (0.100, 0.115), (0.092, 0.170), (0.060, 0.200)], 20, 0, 0.055, 6); su = _uv(_tornio([(0.0, 0.196), (0.062, 0.196), (0.066, 0.204), (0.060, 0.218), (0.0, 0.222)], 18, 1), 0.0); giu = _uv(_tornio([(0.0, 0.006), (0.056, 0.010), (0.066, 0.022), (0.062, 0.034), (0.0, 0.034)], 18, 1), 0.0)
    return insieme5(co, su, giu, _filo(), _fiocco((0, 0.008, 0), 0.085, 0.014, 8))


def lanterna_2():
    """Raro: la lanterna tonda delle feste, a dodici spicchi, con la sua nappa."""
    co = _carta([(0.052, 0.040), (0.104, 0.052), (0.148, 0.088), (0.162, 0.132), (0.148, 0.176), (0.104, 0.212), (0.052, 0.224)], 72, 12, 0.10); su = _uv(_tornio([(0.0, 0.220), (0.056, 0.220), (0.060, 0.230), (0.050, 0.246), (0.020, 0.252), (0.0, 0.252)], 20, 1), 0.0); giu = _uv(_tornio([(0.0, 0.010), (0.020, 0.012), (0.050, 0.020), (0.060, 0.034), (0.056, 0.044), (0.0, 0.044)], 20, 1), 0.0)
    return insieme5(co, su, giu, _filo(), _fiocco((0, 0.012, 0), 0.150, 0.024))


def lanterna_3():
    """Epico: una zucca doppia, la vita stretta da un nastro, sei campanelle attorno all'orlo di sotto."""
    co = _carta([(0.056, 0.050), (0.122, 0.066), (0.158, 0.110), (0.160, 0.142), (0.124, 0.190), (0.056, 0.212)], 60, 10, 0.11); al = _carta([(0.050, 0.224), (0.092, 0.238), (0.114, 0.272), (0.108, 0.306), (0.074, 0.334), (0.040, 0.342)], 60, 10, 0.11); pezzi = [co, al]
    pezzi.append(_uv(_tornio([(0.048, 0.204), (0.064, 0.208), (0.068, 0.218), (0.064, 0.228), (0.046, 0.232)], 20, 1), 0.0)); pezzi.append(_uv(_tornio([(0.0, 0.338), (0.044, 0.338), (0.048, 0.348), (0.036, 0.362), (0.012, 0.374), (0.010, 0.392), (0.0, 0.396)], 18, 1), 0.0)); pezzi.append(_uv(_tornio([(0.0, 0.016), (0.022, 0.018), (0.056, 0.028), (0.066, 0.042), (0.060, 0.054), (0.0, 0.054)], 20, 1), 0.0))
    for k in range(6):
        a = T * k / 6; pezzi.append(_uv(tuple(x if i else x + V(0.112 * np.cos(a), 0.0, 0.112 * np.sin(a)) for i, x in enumerate(_tornio([(0.0, 0.018), (0.017, 0.016), (0.013, 0.026), (0.009, 0.044), (0.003, 0.050), (0.0022, 0.074), (0.0, 0.074)], 8, 1))), 0.0))
    return insieme5(*pezzi, _filo(), _fiocco((0, 0.018, 0), 0.190, 0.028))


def lanterna_4():
    """Leggendario: un loto che sboccia, tre giri di petali attorno alla fiamma, e quattro nappe lunghe."""
    pezzi = [_uv(_tornio([(0.0, 0.030), (0.024, 0.032), (0.062, 0.046), (0.074, 0.062), (0.066, 0.076), (0.0, 0.076)], 22, 1), 0.0), _uv(_palla((0, 0.150, 0), 0.062, 22, 0, (1, 1.45, 1)), 0.0, 1.0)]
    for n, lungo, apre, largo, sfasa in ((8, 0.215, 1.18, 0.068, 0.0), (8, 0.225, 0.72, 0.062, 0.5), (6, 0.205, 0.32, 0.054, 0.25)):
        def petalo(u, v, lungo=lungo, apre=apre, largo=largo):
            x = u * 2 - 1; w = largo * np.sin(np.clip(v * 0.90 + 0.10, 0, 1) * np.pi) ** 0.72 * (1 - 0.12 * v); an = apre * (1.15 - 0.85 * v); r = 0.052 + lungo * np.sin(apre) * v * (1 - 0.22 * v ** 2); y = 0.060 + lungo * np.cos(apre) * v + 0.095 * np.sin(apre) * v ** 2.2; k = 0.32 * x * x * w; return r - k * np.cos(an) * 0.9, y + k * np.sin(an) * 0.9, x * w
        p = _lamina(petalo, 6, 9, lambda u, v: 0.0050 - 0.0022 * v, 0, 0, lambda u, v: 1.0 - 0.45 * v, True); uvv = np.clip((p[0][:, 1] - 0.05) / 0.25, 0, 1); p[2][:, 2] *= 0.0; pezzi += [_uv(_posa(p, giro(1, (k + sfasa) * 360.0 / n)), 0.0, uvv) for k in range(n)]
    for k in range(4):
        a = T * (k + 0.5) / 4; pezzi.append(_fiocco((0.064 * np.cos(a), 0.052, 0.064 * np.sin(a)), 0.165, 0.017, 8))
    return insieme5(*pezzi, _filo(), _fiocco((0, 0.034, 0), 0.250, 0.026))


FORME = {n: g for n, g in list(globals().items()) if callable(g) and getattr(g, "__module__", "") == __name__ and not n.startswith("_")}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, tuple(FORME))
    if os.path.exists(USCITA):                 # quanto è alta ogni cosa, e dove le si annoda il filo della lanterna: la pelle più alta sopra il suo mezzo
        nodi = {}
        for n, x in leggi_glb(USCITA).items():
            if n.startswith("lanterna_"):
                continue
            P = x[0]; alto = float(P[:, 1].max()); nodo = alto
            for r in (0.03, 0.05, 0.08, 0.12):
                q = P[np.hypot(P[:, 0], P[:, 2]) < r]
                if len(q):
                    nodo = float(q[:, 1].max()); break
            nodi[n] = [round(alto, 3), round(nodo, 3)]
        with open(DATI, "w") as fh:
            json.dump(nodi, fh, separators=(",", ":"))
