#!/usr/bin/env python3
"""La Rocca dei Bambù (regno della Tigre Bianca), scolpita. L'idea: la tigre non si vede finché non si muove. È gente di foresta, cacciatori pazienti: la loro rocca dal bosco non si distingue.
Tutto è bianco e nero a strisce, come l'ombra dei bambù su un muro al sole; da vicino ci si accorge che le strisce sono quelle di un fianco enorme, che le case sono accovacciate, che le finestre
guardano. E tutto è fatto da mani: la testa sopra la porta è una maschera di canne, calce e ardesia, e dal villaggio se ne vede l'impalcatura.

    python3 tools/effetti/villaggio_tigre.py                                              scrive godot/modelli/villaggio_tigre.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/villaggio_tigre.py --solo tigre_mura_a --tieni cartella --foto cartella       le anteprime
    … --solo tigre_mura_a --tieni cartella --rifai --dentro                               la rifà dentro il file, senza toccare le altre

Gli attrezzi comuni stanno in borgo.py; qui ci sono quelli di questo regno. Le materie sono le stesse sedici, ma cambiano mestiere (le disegna godot/shader/rocca.gdshader):
  CANNA (0)     v conta i nodi (intero = nodo), u i metri attorno; `a` = quanto un punto è dentro una pennellata nera (`Pennellate`); il numero a caso dice di che canna è (VIVA, GIALLA, SECCA, GRIGIA)
  CALCE (2)     il muro bianco; `a` come sopra: le strisce seguono la forma, non la texture, e a mezzo metro hanno ancora l'orlo delle setole
  ARDESIA (3)   lastre · PIETRA (5) da bianca (`a` 0: zanne, zampe) ad azzurra scura (`a` 1: massi) · STOFFA (6) cinque, e con u oltre i 15 è tela bianca dipinta (`a` = pennellate)
  OCCHIO (12)   le lanterne: `a` 0,2 e 0,4 le due palpebre di ferro, 0,9 il globo d'ambra · CUOIO (13) · CARTA (14) le finestre
Pianta e ingombri: shared/world.js, VILLAGE_LAYOUT. Assi: y in alto, terra a y = 0, il davanti verso +z. Metri veri.
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (CARBONE, CARTA, FERRO, FOGLIA, LUCE, PAGLIA, PIETRA, RAME, STOFFA, TAVOLA, Mucchio, Pezzo, al_vento, annota, asse, corda, griglia, normali, posa_su, principale, ruota, scolpito,  # noqa: E402
                   segui, telo, tornito, tronco, unisci, verso, vuoto)
from rada import Tubo  # noqa: E402
from scolpisci import V, capsula, catena, curva, ellissoide, fondi, giro, togli  # noqa: E402
from statue import liscio, rumore  # noqa: E402

CANNA, CALCE, ARDESIA, BRONZO, OCCHIO, CUOIO = 0, 2, 3, 4, 12, 13
VIVA, GIALLA, SECCA, GRIGIA = (0.02, 0.22), (0.25, 0.35), (0.38, 0.85), (0.88, 0.99)      # di che canna è: lo dice il numero a caso del pezzo

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "villaggio_tigre.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "villaggio_tigre.json")


# ------------------------------------------------------------------ le strisce: pennellate date a mano
NERO = 0.25                                             # nei punti `a` va da 0 a 1 mentre si passa da un quarto di metro fuori a un quarto di metro dentro la pennellata


class Pennellate:
    """Pennellate larghe d'inchiostro su una superficie stesa (u, v in metri): ognuna è una fila di (u, v, mezza larghezza). Nei punti si scrive solo quanto ci si sta dentro: l'orlo, colle setole,
    lo fa lo shader, e resta nitido anche coi triangoli larghi un palmo."""
    def __init__(self, tratti=()):
        self.tratti = [np.asarray(t, float) for t in tratti]

    def __iadd__(self, altri):
        self.tratti += [np.asarray(t, float) for t in altri]; return self

    def dentro(self, u, v):
        u, v = np.asarray(u, float), np.asarray(v, float); r = np.full(np.broadcast(u, v).shape, -9.0)
        for t in self.tratti:
            for a, b in zip(t[:-1], t[1:]):
                dx, dy = b[0] - a[0], b[1] - a[1]; h = np.clip(((u - a[0]) * dx + (v - a[1]) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
                r = np.maximum(r, a[2] + (b[2] - a[2]) * h - np.hypot(u - a[0] - h * dx, v - a[1] - h * dy))
        return r

    def __call__(self, u, v):
        return np.clip(0.5 + self.dentro(u, v) / (2 * NERO), 0, 1)


def pennello(da, a, w, pancia=0.18, forca=None, posa=0.45, punti=9, dove=0.30):
    """Un colpo di pennello da `da` (dove si posa) ad `a` (dove si stacca, in punta): largo due volte `w` a un terzo della strada. `pancia`: quanto s'incurva (in frazione della lunghezza, col segno).
    `forca`: (da che punto, verso dove (u, v)) = lì il segno si apre in due, come sul pelo. `posa`: quanto è già largo all'inizio (0 = parte in punta anche lì)."""
    da, a = np.array(da, float), np.array(a, float); t = np.linspace(0, 1, punti); d = a - da; lato = np.array([-d[1], d[0]]); c = da[None] + d * t[:, None] + lato * (pancia * 4 * t * (1 - t))[:, None]
    largo = np.where(t < dove, posa + (1 - posa) * np.sin(np.pi / 2 * t / dove), np.cos(np.pi / 2 * np.clip((t - dove) / (1 - dove), 0, 1)) ** 0.85); es = [np.column_stack([c, w * largo + 0.012])]
    if forca is not None:
        h, (fu, fv) = forca; q = np.array([np.interp(h, t, c[:, j]) for j in (0, 1)]); e = np.linspace(0, 1, 6); m = np.array([fu, fv]) - q; g = np.array([-m[1], m[0]]); r = float(np.interp(h, t, es[0][:, 2])) * 0.80; es.append(np.column_stack([q + m * e[:, None] - g * (pancia * 0.8 * 4 * e * (1 - e))[:, None], r * np.cos(np.pi / 2 * e) ** 0.7 + 0.010]))
    return es


# ------------------------------------------------------------------ le canne
def di(quale, rng):
    """Un numero a caso di quella canna (VIVA, GIALLA, SECCA, GRIGIA)."""
    return float(rng.uniform(*quale))


def canna(punti, r, seme=0, s=0.6, passo=0.46, lati=10, capi=("niente", "taglio"), taglio=(0, 0, 1), gradi=0.0, nero=None, k=1.0, foro=0.80):
    """Una canna di bambù: i nodi con l'anello che sporge, gli internodi appena strozzati, e se è tagliata si vede che è vuota. `r`: il raggio, o (alla base, in cima). `s`: di che canna è.
    `taglio`, `gradi`: in cima è segata di sbieco, e la faccia del taglio guarda da quella parte. `nero(p)`: quanto ogni punto è dentro una pennellata (`Pennellate`), 0-1."""
    r0, r1 = (r, r) if np.ndim(r) == 0 else r; medio = (r0 + r1) / 2; lieve = borgo.leggera()
    if lieve:
        if medio < 0.045:
            return vuoto()
        lati = 6 if medio > 0.12 else 4
    rng = np.random.default_rng(seme + 12001); t = Tubo(punti, [1.0] * len(punti), 1 if len(punti) == 2 else 4); L = t.s[-1]; righe = []; storta = len(punti) > 2; tan = np.tan(np.radians(gradi)); fine = L - r1 * tan - 0.05 if capi[1] == "taglio" else L; giri = int(rng.integers(0, 12))
    def riga(x, f, v): righe.append((min(max(x, 0.0), L), f, v))
    x = -rng.uniform(0.05, 0.9) * passo; nodi = []                                                                    # dove stanno i nodi: gli internodi in basso sono più corti
    while x < fine:
        nodi.append(x); x += passo * (0.70 + 0.30 * min(1.0, max(x, 0) / 2.0)) * rng.uniform(0.94, 1.06)
    nodi.append(x); nodi = np.array(nodi); val = lambda q: giri + float(np.interp(q, nodi, np.arange(len(nodi)))); e = min(0.034, medio * 0.34)
    if lieve:
        q = max(2, int(np.ceil(L / (0.95 if nero is not None else 2.2))) + 1) if not storta else max(4, int(L / 0.8)); righe = [(x_, 1.0, val(x_)) for x_ in np.linspace(0, L, q)]
    else:
        riga(0.0, 1.0, val(0.0))
        for j, n in enumerate(nodi[:-1]):
            if n > e and n < fine - e:
                if medio > 0.17: riga(n - e, 0.985, val(n - e)); riga(n - e * 0.10, 1.075, giri + j); riga(n + e * 0.9, 1.0, val(n + e * 0.9))
                elif medio > 0.10: riga(n - e, 0.985, val(n - e)); riga(n, 1.075, giri + j)
                else: riga(n, 1.10, giri + j)
            m = (max(n, 0) + min(nodi[j + 1], fine)) / 2
            if (nero is not None or storta) and max(n, 0) + e * 2 < m < min(nodi[j + 1], fine) - e * 2:
                riga(m, 0.972, val(m))
        riga(L, 1.0, val(L))
    S, f, v = (np.array(z) for z in zip(*righe)); q = len(S); i = np.clip(np.searchsorted(t.s, S, side="right") - 1, 0, len(t.t) - 1); h = ((S - t.s[i]) / t.l[i])[:, None]; C = t.p[i] * (1 - h) + t.p[i + 1] * h
    T = np.gradient(C, S, axis=0) if storta else np.repeat(t.t[:1], q, 0); T /= np.linalg.norm(T, axis=1)[:, None]; X = t.x[i] - T * (t.x[i] * T).sum(1)[:, None]; X /= np.linalg.norm(X, axis=1)[:, None]; Y = np.cross(T, X); g = np.arange(lati + 1) * 2 * np.pi / lati + rng.uniform(0, 1); ca, sa = np.cos(g), np.sin(g)
    R = (r0 + (r1 - r0) * S / L) * f * (1 + 0.02 * np.sin(v * 9.0)); giro_ = ca[None, :, None] * X[:, None] + sa[None, :, None] * Y[:, None]; P = C[:, None] + R[:, None, None] * giro_; D = V(*taglio); D = D - T[-1] * (D @ T[-1]); D /= max(np.linalg.norm(D), 1e-9)
    if capi[1] == "taglio" and gradi:
        P[-1] -= T[-1] * (((P[-1] - C[-1]) @ D) * tan)[:, None]; v = np.repeat(v[:, None], lati + 1, 1); v[-1] = [val(L - z) for z in ((P[-1] - C[-1]) @ D) * tan]
    else:
        v = np.repeat(v[:, None], lati + 1, 1)
    uv = np.stack([np.repeat((g * medio)[None], q, 0), v], -1); a = np.zeros((q, lati + 1)) if nero is None else nero(P.reshape(-1, 3)).reshape(q, lati + 1); corpo = borgo._griglia(P, uv, True, m=CANNA, a=a, b=np.repeat(np.clip((f - 1.0) * 9, 0, 0.6)[:, None], lati + 1, 1), k=k, s=s); corpo.orienta((corpo.p - np.repeat(C, lati + 1, 0))[corpo.f].mean(1)); pezzi = [corpo]
    for c, j, segno in ((0, 0, -1.0), (1, q - 1, 1.0)):
        if capi[c] != "taglio":
            continue
        fuori = T[j] * segno; an = P[j, :lati]; cen = C[j]; N = fuori if not (gradi and c == 1) else (D * np.sin(np.radians(gradi)) + T[j] * np.cos(np.radians(gradi))); d1 = X[j]; d2 = Y[j]; piatto = lambda z: np.stack([(z - cen) @ d1, (z - cen) @ d2 + 44.0], -1); w = np.arange(lati); w1 = (w + 1) % lati
        if lieve:
            z = np.vstack([an, cen - fuori * medio * 0.25]); pezzi.append(Pezzo(z, np.stack([w, w1, np.full(lati, lati)], 1), piatto(z), m=CANNA, a=0.0, b=0.2, k=np.append(np.full(lati, k), 0.45), s=s, g=1).orienta(N)); continue
        dentro = cen + (an - cen) * foro; fondo_ = r1 * tan * (c == 1) + max(0.16, medio * 1.5); sotto = cen - fuori * fondo_ + ((an - cen) - np.outer((an - cen) @ fuori, fuori)) * foro * 0.96
        z = np.vstack([an, dentro]); pezzi.append(Pezzo(z, np.concatenate([np.stack([w, w1, lati + w1], 1), np.stack([w, lati + w1, lati + w], 1)]), piatto(z), m=CANNA, a=0.0, b=0.35, k=k, s=s, g=1).orienta(N))
        z = np.vstack([dentro, sotto, cen - fuori * fondo_]); pezzi.append(Pezzo(z, np.concatenate([np.stack([w, w1, lati + w1], 1), np.stack([w, lati + w1, lati + w], 1), np.stack([lati + w, lati + w1, np.full(lati, 2 * lati)], 1)]), np.stack([(z - cen) @ d1, (z - cen) @ d2 + 44.0], -1), m=CANNA, a=0.0, b=0.0, k=np.concatenate([np.full(lati, 0.75), np.full(lati + 1, 0.20)]) * k, s=s, g=2).orienta(lambda m_: (cen - fuori * fondo_ * 0.5) - m_))
    return unisci(pezzi)


def rametti(base, verso_, seme, quanti=6, lungo=(0.55, 1.25), nome="", s=0.1, tinta=(0.15, 0.75), luce=0.0):
    """Dove una canna tagliata ha ributtato: rametti sottili che s'inarcano, coi ciuffi di foglie (`tigre_ciuffo`, annotati: li mette lo script tutti insieme). `base(i)`: da dove parte il ramo i."""
    rng = np.random.default_rng(seme + 13001); es = []
    for i in range(quanti):
        b = V(*base(i, rng)); g = rng.uniform(0, 6.28); d = V(np.sin(g), rng.uniform(0.7, 1.7), np.cos(g)) + V(*verso_) * 0.6; d /= np.linalg.norm(d); l = rng.uniform(*lungo); n = 6; q = np.linspace(0, 1, n)[:, None]; P = b + d * l * q + V(0, -1, 0) * (l * 0.42) * q ** 2.4 + V(np.sin(g + 1.3), 0, np.cos(g + 1.3)) * 0.10 * l * np.sin(q * 3.0)
        es.append(tronco(P, np.linspace(0.015, 0.005, n), seme * 31 + i, 4, 0.22, 0.0, ("niente", "punta"), 0.0, CANNA).copia(s=s))
        for h in ([0.55, 0.80, 1.0] if l > 0.85 else [0.65, 1.0]):
            for lato in ((-1, 1) if h < 1 else (0,)):
                x = np.array([np.interp(h, q[:, 0], P[:, j]) for j in range(3)]); u = d * 0.6 + V(0, -0.55 * h, 0) + V(np.cos(g), 0, -np.sin(g)) * 0.75 * lato + V(*rng.normal(0, 0.12, 3)); u = u / np.linalg.norm(u) * rng.uniform(0.85, 1.20)
                annota("ciuffi", nome, x, u, (luce, rng.uniform(0.75, 1.0), rng.uniform(*tinta)))
    return es


# ------------------------------------------------------------------ i massi
_ICO = {}


def _ico(n):
    if n not in _ICO:
        t = (1 + 5 ** 0.5) / 2; p = [(-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1)]; f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]; p = [np.array(x) / np.linalg.norm(x) for x in p]
        for _ in range(n):
            meta, nf = {}, []
            def m(a, b):
                c = (min(a, b), max(a, b))
                if c not in meta: q = p[a] + p[b]; p.append(q / np.linalg.norm(q)); meta[c] = len(p) - 1
                return meta[c]
            for a, b, c in f:
                x, y, z = m(a, b), m(b, c), m(c, a); nf += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
            f = nf
        _ICO[n] = (np.array(p), np.array(f))
    return _ICO[n]


def masso(c, raggi, seme, a=0.8, tagli=8, gira=None, grana=0.16, liv=2, k=1.0):
    """Un masso: una palla spaccata lungo qualche piano e consumata. `a`: 0 bianco … 1 azzurro scuro."""
    raggi = np.ones(3) * np.asarray(raggi, float); rng = np.random.default_rng(seme + 14001)
    if borgo.leggera():
        if raggi.max() < 0.20:
            return vuoto()
        liv = 1
    P, F = _ico(liv); P = P * (1 + grana * 2 * (rumore(P + 5, 1.5, seme) - 0.5))[:, None]; vivo = np.zeros(len(P))
    for _ in range(tagli):
        n = rng.normal(0, 1, 3); n /= np.linalg.norm(n); h = rng.uniform(0.60, 0.86); q = P @ n - h; P = P - np.where(q > 0, q * 0.90, 0)[:, None] * n; vivo = np.maximum(vivo, np.exp(-(q / 0.10) ** 2))
    G = ruota(rng.uniform(-25, 25, 3) + V(0, rng.uniform(0, 360), 0) if gira is None else gira); p = (P * raggi) @ G.T + V(*c); return Pezzo(p, F, p[:, [0, 2]] * 0.5, m=PIETRA, a=np.clip(a + rng.uniform(-0.12, 0.12), 0, 1), b=vivo * 0.62, k=k, s=rng.random()).orienta(lambda m_: m_ - V(*c))


# ------------------------------------------------------------------ cuoio, graffi
def cinghia(P, alta=0.15, spessa=0.018, seme=0, fuori=(0, 0, 1), a=0.75, borchie=(), pende=0.0):
    """Una cinghia di cuoio tirata lungo una fila di punti (sta in piedi, larga `alta`), con le borchie di ferro ai punti detti (quali, nella fila)."""
    P = np.asarray(P, float); n = len(P); rng = np.random.default_rng(seme + 15001); s = rng.random(); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.cross(T, V(0, 1, 0)); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; N = N * np.where((N @ V(*fuori)) < 0, -1, 1)[:, None]; l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    y = np.array([-0.5, -0.44, 0.0, 0.44, 0.5]) * alta; z = np.array([0.0, 1.0, 1.10, 1.0, 0.0]) * spessa
    if borgo.leggera():
        y, z = y[[0, 4]], z[[1, 3]]
    Q = P[:, None] + N[:, None] * z[None, :, None] + V(0, 1, 0)[None, None] * (y[None, :, None] + pende * np.sin(l * 9.0 + s * 9)[:, None, None]); uv = np.stack([np.repeat(y[None] + s * 3, n, 0), np.repeat(l[:, None], len(y), 1) + s * 5], -1); es = [borgo._griglia(Q, uv, m=CUOIO, a=a, b=np.repeat(np.where(np.abs(y) > alta * 0.3, 0.7, 0.1)[None], n, 0), s=s).orienta(V(*fuori))]
    if not borgo.leggera():
        for j in borchie:
            c = P[j] + N[j] * spessa * 1.05; x, w = T[j], V(0, 1, 0); g = np.arange(6) * np.pi / 3; rr = 0.030; q = np.vstack([[c + (x * np.cos(b) + w * np.sin(b)) * rr for b in g], [c + (x * np.cos(b) + w * np.sin(b)) * rr * 0.55 + N[j] * 0.020 for b in g], c + N[j] * 0.026]); w_ = np.arange(6); w1 = (w_ + 1) % 6
            es.append(Pezzo(q, np.concatenate([np.stack([w_, w1, 6 + w1], 1), np.stack([w_, 6 + w1, 6 + w_], 1), np.stack([6 + w_, 6 + w1, np.full(6, 12)], 1)]), q[:, :2], m=FERRO, a=0.2, b=np.concatenate([np.zeros(6), np.full(7, 0.55)]), s=s).orienta(N[j]))
    return unisci(es)


def graffio(sopra, a, b, seme, largo=0.017, quanti=4, passo=0.105):
    """Quattro solchi vicini, come li lascia una zampa: da `a` a `b` (x, y), sulla superficie `sopra(x, y)` → z (o nan dove non c'è niente). Il legno vivo sotto è chiaro."""
    if borgo.leggera():
        return vuoto()
    rng = np.random.default_rng(seme + 16001); a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); lato = np.array([-d[1], d[0]]); es = []
    for j in range(quanti):
        o = lato * passo * (j - (quanti - 1) / 2) * rng.uniform(0.85, 1.12); q0 = a + o + d * rng.uniform(-0.16, 0.16); q1 = b + o + d * rng.uniform(-0.22, 0.10); n = 40; t = np.linspace(0, 1, n); Q = q0 + (q1 - q0) * t[:, None] + lato * 0.05 * np.sin(t * 2.6)[:, None]; z = np.array([sopra(x, y) for x, y in Q]); w = largo * np.sin(np.pi * np.clip(t * 0.94 + 0.05, 0, 1)) ** 0.6 * (1 + 0.25 * np.sin(t * 17 + j)); ok = np.isfinite(z); i = 0
        while i < n:
            if not ok[i]: i += 1; continue
            f = i
            while f + 1 < n and ok[f + 1]: f += 1
            if f - i >= 2:
                k = np.arange(i, f + 1); ww = np.maximum(w[k], 0.0015); P = np.stack([np.column_stack([Q[k] - lato * ww[:, None], z[k] + 0.003]), np.column_stack([Q[k], z[k] + 0.0045]), np.column_stack([Q[k] + lato * ww[:, None], z[k] + 0.003])], 1); es.append(borgo._griglia(P, np.stack([np.tile([-1.0, 0.0, 1.0], (len(k), 1)) * ww[:, None], np.repeat(t[k][:, None], 3, 1) * 1.5], -1), m=TAVOLA, a=0.02, b=np.tile([0.0, 0.0, 0.8], (len(k), 1)), k=np.tile([0.55, 0.8, 1.0], (len(k), 1)), s=rng.random()).orienta(V(0, 0, 1)))
            i = f + 1
    return unisci(es)


# ------------------------------------------------------------------ le mura: una palizzata di canne giganti, e sopra il fianco di una tigre
RAGGIO_MURA = 40.0
TRATTO = 2 * np.pi * RAGGIO_MURA / 64                     # quanto è lungo un tratto


def _sulle_mura(P):
    """Dal dritto (x lungo le mura, z in fuori) alla curva del giro, col mezzo del tratto nell'origine."""
    P = np.asarray(P, float); g = P[:, 0] / RAGGIO_MURA; r = RAGGIO_MURA + P[:, 2]; return np.stack([r * np.sin(g), P[:, 1], r * np.cos(g) - RAGGIO_MURA], 1)


CONFINE = (4.30, 0.27)                                   # a che altezza la pennellata comune passa da un tratto all'altro, e quanto è larga (mezza) lì
SEGNI = {1: [((-1.60, 7.0), (0.70, 2.10), 0.40, 0.10, (0.42, (0.05, 3.55))), ((1.45, -0.1), (-0.85, 2.65), 0.34, 0.10, None), ((1.50, 7.1), (1.93, 5.2), 0.18, -0.08, None)],
         2: [((-1.75, 7.0), (0.05, 2.95), 0.33, 0.12, None), ((-0.50, 7.1), (1.62, 2.35), 0.39, 0.06, (0.35, (1.66, 3.95))), ((0.45, -0.1), (-1.75, 2.35), 0.33, 0.12, (0.4, (-1.0, 2.50))), ((1.80, 0.0), (0.95, 1.55), 0.20, 0.05, None)],
         3: [((-1.20, 7.0), (0.95, 1.40), 0.42, 0.08, (0.55, (0.05, 1.95))), ((0.90, 7.1), (1.82, 4.9), 0.24, 0.05, None), ((-0.30, -0.1), (-1.85, 1.80), 0.30, 0.10, None), ((1.90, -0.1), (0.85, 2.45), 0.27, 0.10, None)]}


def tratto(nome, seme, vive=(2,), feritoia=4, graffi=True):
    """Un tratto di mura: otto canne grosse come una persona, tagliate di sbieco, e dietro una seconda fila che chiude i vuoti; un piede di massi, due cinghie di cuoio, e dall'altra parte le traverse
    legate. Le strisce nere scendono di traverso su più canne, e una passa intera nel tratto accanto: a dieci passi sono canne dipinte, da lontano è un fianco. Vanno via dalla porta, cioè dalla
    testa: perciò a sinistra i tratti in gioco sono girati al contrario, e se ne vede l'altra faccia. Qualche canna è ancora viva e in cima ha buttato foglie."""
    M = Mucchio(); rng = np.random.default_rng(seme * 137); meta = TRATTO / 2; n = 8; p = TRATTO / n; su = _sulle_mura; S = Pennellate(); yc, wc = CONFINE
    for da, a, w, pancia, forca in SEGNI[seme]: S += pennello(da, a, w, pancia, forca)
    S += [[(meta - 1.00, 6.4, 0.16), (meta - 0.52, 5.36, 0.30), (meta, yc, wc), (meta + 0.4, yc - 0.85, wc)], [(-meta - 0.4, yc + 0.85, wc), (-meta, yc, wc), (-meta + 0.44, yc - 1.0, 0.20), (-meta + 0.80, yc - 1.95, 0.02)]]          # quella comune
    nero = lambda q: S(q[:, 0], q[:, 1])
    def piegata(pez): return pez.piega(su)
    file = []
    for i in range(n):                                                                                                    # la fila davanti
        x = -meta + p * (i + 0.5) + (rng.uniform(-0.035, 0.035) if 0 < i < n - 1 else 0.0); r = rng.uniform(0.188, 0.236) if 0 < i < n - 1 else rng.uniform(0.200, 0.215); r = r * 0.80 if i in (feritoia, feritoia + 1) else r; x += {feritoia: -0.035, feritoia + 1: 0.035}.get(i, 0.0); viva = i in vive; z = rng.uniform(-0.05, 0.06); h = rng.uniform(5.15, 6.45) + 0.35 * viva; le = rng.uniform(-0.055, 0.055) * (0 < i < n - 1); r = r * 0.86 if viva else r
        az = rng.uniform(-0.7, 0.7) + (np.pi if rng.random() < 0.3 else 0.0); s = di(VIVA, rng) if viva else di(SECCA, rng) if rng.random() < 0.90 else di(GRIGIA if rng.random() < 0.35 else GIALLA, rng)
        M += piegata(canna([(x, -0.15, z), (x + le, h, z + rng.uniform(-0.05, 0.05))], (r, r * 0.93), seme * 50 + i, s, 0.47, 10, ("niente", "taglio"), (np.sin(az), 0, np.cos(az)), rng.uniform(48, 62), nero)); file.append((x, z, r, le, h))
        if viva: M += [piegata(q) for q in rametti(lambda j, g, x=x + le, z=z, r=r, h=h: su([(x + r * 0.8 * np.sin(j * 2.1), h - 0.25 - 0.42 * (j % 4), z + r * 0.8 * np.cos(j * 2.1))])[0], (0, 0, 0), seme * 9 + i, 8, nome=nome)]
    M.conta("canne")
    for i in range(n):                                                                                                    # la seconda, sfalsata: più sottili, e manca dove si spia fuori
        if i == feritoia: continue
        x = -meta + p * (i + 1.0) + rng.uniform(-0.04, 0.04); r = rng.uniform(0.150, 0.195); z = -0.41 + rng.uniform(-0.03, 0.03); h = rng.uniform(4.2, 5.5)
        if i == n - 1: x = meta - 0.02
        M += piegata(canna([(x, -0.15, z), (x + rng.uniform(-0.05, 0.05), h, z)], (r, r * 0.92), seme * 50 + 20 + i, di(SECCA if rng.random() < 0.75 else GIALLA if rng.random() < 0.5 else GRIGIA, rng), 0.43, 8, ("niente", "taglio"), (rng.uniform(-0.6, 0.6), 0, -1), rng.uniform(45, 60), nero))
    fx = (file[feritoia][0] + file[feritoia + 1][0]) / 2                                                                         # la feritoia: due pezzi di canna legati di traverso la chiudono sopra e sotto
    for y in (1.18, 2.42):
        M += piegata(canna([(fx - 0.42, y, -0.24), (fx + 0.42, y + 0.02, -0.24)], 0.062, seme + int(y * 10), di(SECCA, rng), 0.3, 7, ("taglio", "taglio")))
    M.conta("dietro")
    for y, r in ((1.42, 0.088), (3.62, 0.080)):                                                                                   # le traverse, dalla parte di dentro, e le legature
        z = -0.40 - 0.150 - r; M += piegata(canna([(-meta - 0.30, y - 0.02, z), (0.0, y + 0.03, z - 0.01), (meta + 0.30, y - 0.02, z)], r, seme * 7 + int(y), di(SECCA if y < 3 else GIALLA, rng), 0.50, 8, ("taglio", "taglio")))
        for j in (1, 4, 6):
            x = -meta + p * (j + 1.0) + rng.uniform(-0.05, 0.05)
            for v in (-1, 1):
                g = np.linspace(0, 2 * np.pi, 9); M += piegata(corda(np.stack([x + v * 0.115 * np.cos(g) + 0.012, y + 0.115 * np.cos(g), z + (r + 0.03) * np.sin(g) * 1.02 + 0.02], 1), 0.019, seme * 3 + j, 4, 0.14, PAGLIA, 0.75))
    M.conta("traverse")
    for y0 in (2.02, 4.30):                                                                                                      # le cinghie: tese sulle canne davanti; ai capi del tratto entrano nel vuoto e passano di là
        P, bo = [(-meta, y0, -0.02)], []
        for x, z, r, le, h in file:
            xc = x + le * y0 / h
            for f, dz in ((-0.86, 0.50), (-0.45, 0.89), (0.0, 1.0), (0.45, 0.89), (0.86, 0.50)):
                if abs(f) > 0.8 and not (x == file[0][0] and f < 0 or x == file[-1][0] and f > 0): continue
                if f == 0.0: bo.append(len(P))
                P.append((xc + f * r, y0 + 0.02 * np.sin(x * 2.0 + y0) * (1 - (x / meta) ** 2), z + dz * r + 0.006))
        P.append((meta, y0, -0.02)); M += piegata(cinghia(P, 0.155, 0.020, seme * 5 + int(y0), borchie=bo))
    def davanti(x, y):                                                                                                          # quanto sporge la palizzata davanti, per i graffi
        z = np.nan
        for xc, zc, r, le, h in file:
            d = abs(x - xc - le * y / h)
            if d < r * 0.93 and y < h - 0.6: z = zc + np.sqrt(r * r - d * d) if not z == z else max(z, zc + np.sqrt(r * r - d * d))
        return z
    if graffi:
        x = {1: -0.55, 3: 0.75}.get(seme, 0.0); M += piegata(graffio(davanti, (x + 0.62, 3.70), (x - 0.62, 2.40), seme))
    M.conta("cinghie")
    for lato, z0, quanti in ((1, 0.52, 7), (-1, -0.78, 7)):                                                                        # il piede: massi grossi, e i piccoli a riempire
        for i in range(quanti):
            x = -meta + TRATTO * (i + 0.5) / quanti + rng.uniform(-0.12, 0.12); r = rng.uniform(0.27, 0.46); M += masso(su([(x, r * rng.uniform(0.20, 0.45), z0 + lato * rng.uniform(-0.03, 0.12))])[0], (r * rng.uniform(0.95, 1.25), r * rng.uniform(0.75, 1.0), r * rng.uniform(0.75, 0.95)), seme * 60 + i + (lato > 0) * 20, rng.uniform(0.62, 0.95))
        for i in range(4):
            x = rng.uniform(-meta, meta); r = rng.uniform(0.09, 0.16); M += masso(su([(x, r * 0.4, z0 + lato * rng.uniform(0.38, 0.55))])[0], r, seme * 60 + 50 + i + (lato > 0) * 20, rng.uniform(0.5, 0.9), liv=1)
    M.conta("massi"); return M.finisci(0.10, parla=nome, togli="terra")


def ciuffo():
    """Un ciuffo di foglie di bambù, come nascono: a ventaglio dalla punta del rametto, strette, appuntite, che pendono. Il rametto cresce verso +y."""
    rng = np.random.default_rng(3); es = []; quante = 5 if borgo.leggera() else 9
    for i in range(quante):
        h = 0.20 * (1 - i / quante) ** 1.2 if i else 0.20; g = i * 2.4 + rng.uniform(-0.3, 0.3); apre = np.radians(rng.uniform(26, 62)) if i else 0.1; d = V(np.sin(g) * np.sin(apre), np.cos(apre), np.cos(g) * np.sin(apre)); l = rng.uniform(0.20, 0.30) * (1.25 if borgo.leggera() else 1.0); w = l * rng.uniform(0.070, 0.092) * (1.4 if borgo.leggera() else 1.0); x = np.cross(d, V(0.2, 1, 0.1)); x /= np.linalg.norm(x); su = np.cross(x, d); b = V(0, h, 0)
        t = np.array([0.0, 0.32, 0.68, 1.0]); cade = lambda q: b + d * l * q + V(0, -1, 0) * l * 0.42 * q ** 2.0; largo = np.array([0.18, 1.0, 0.72, 0.0]) * w; m_ = np.array([cade(q) for q in t]); P = np.concatenate([m_, m_[:3] - x * largo[:3, None] + su * largo[:3, None] * 0.35, m_[:3] + x * largo[:3, None] + su * largo[:3, None] * 0.35]); f = [(0, 1, 5), (0, 5, 4), (1, 2, 6), (1, 6, 5), (2, 3, 6), (0, 7, 8), (0, 8, 1), (1, 8, 9), (1, 9, 2), (2, 9, 3)]
        if borgo.leggera(): P = np.array([cade(0.0), cade(0.36) - x * w, cade(0.36) + x * w, cade(1.0)]); f = [(0, 3, 1), (0, 2, 3)]; uv = np.array([(0, 0), (-0.14, 0.36), (0.14, 0.36), (0, 1)])
        else: uv = np.concatenate([np.stack([0 * t, t], 1), np.stack([-0.14 * largo[:3] / w, t[:3]], 1), np.stack([0.14 * largo[:3] / w, t[:3]], 1)])
        es.append(Pezzo(P, f, uv, m=FOGLIA, a=np.clip(0.35 + 0.5 * uv[:, 1], 0, 1), b=uv[:, 1], k=0.6 + 0.4 * uv[:, 1], s=rng.random()).orienta(V(0, 1, 0) + d * 0.2))
    if not borgo.leggera(): es.append(tronco([(0, -0.02, 0), (0, 0.10, 0), (0, 0.21, 0)], [0.0045, 0.004, 0.002], 1, 3, 0.2, 0.0, ("niente", "niente"), 0.0, CANNA).copia(s=0.1))
    p = unisci(es); return p.p, p.n, np.stack([np.clip(p.k, 0, 1), p.a, p.b, p.m / 15.0], 1), p.f, p.uv, np.stack([np.zeros(len(p.p)), p.s], 1)


# ------------------------------------------------------------------ zanne e artigli
def zanna(punti, r, seme=0, a=0.05, lati=16, passi=22, schiaccia=1.12, rotta=False, radice=0.0, m=PIETRA, k=1.0, solchi=0.030):
    """Una zanna di pietra bianca che segue una curva: grossa alla radice, consumata in punta, coi solchi lunghi e le crepe. `r`: il raggio alla radice. `radice`: per quanti metri è scura (la gengiva)."""
    if borgo.leggera():
        lati, passi = 7, 7
    rng = np.random.default_rng(seme + 17001); t = Tubo(punti, [1.0] * len(punti), 6); L = t.s[-1]; S = np.concatenate([np.linspace(0, 0.90, passi - 4), [0.94, 0.970, 0.988, 1.0]]) * L if passi > 8 else np.linspace(0, 1, passi) * L; h = S / L
    C = np.stack([np.interp(S, t.s, t.p[:, j]) for j in range(3)], 1); T = np.gradient(C, S, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; i = np.clip(np.searchsorted(t.s, S, side="right") - 1, 0, len(t.t) - 1); X = t.x[i] - T * (t.x[i] * T).sum(1)[:, None]; X /= np.linalg.norm(X, axis=1)[:, None]; Y = np.cross(T, X)
    R = r * (np.clip(1 - h, 0, 1) ** 0.62 * (0.86 + 0.14 * np.cos(h * 3.0)) + 0.035); R[-1] = r * 0.045; g = np.arange(lati + 1) * 2 * np.pi / lati; giro_ = np.cos(g)[None, :, None] * X[:, None] * schiaccia + np.sin(g)[None, :, None] * Y[:, None] / schiaccia; f = 1 + solchi * np.sin(g * 5 + 1.0 + seme)[None] + solchi * 0.8 * np.sin(g * 3 + S[:, None] * 0.6 + seme) + 0.035 * np.sin(S[:, None] * 2.1 + g[None] + seme); f[:, -1] = f[:, 0]
    P = C[:, None] + R[:, None, None] * f[:, :, None] * giro_; uv = np.stack([np.repeat((g * r)[None], len(S), 0), np.repeat(S[:, None], lati + 1, 1)], -1); sc = np.clip(1 - S / max(radice, 1e-6), 0, 1) if radice else np.zeros(len(S)); aa = a + 0.75 * sc ** 0.7
    p = borgo._griglia(P, uv, True, m=m, a=np.repeat(aa[:, None], lati + 1, 1), b=np.repeat(np.where(h > 0.93, 0.7, 0.12)[:, None], lati + 1, 1), k=k, s=rng.random()); return p.orienta((p.p - np.repeat(C, lati + 1, 0))[p.f].mean(1))


def al_specchio(p):
    """Lo stesso pezzo dall'altra parte (x negativa)."""
    q = p.copia(); q.p = q.p * V(-1, 1, 1); q.n = q.n * V(-1, 1, 1); q.f = q.f[:, ::-1].copy(); return q


# ------------------------------------------------------------------ la porta grande: la testa
def _specchiate(tratti):
    """Le pennellate di mezza faccia, da tutt'e due le parti (l'altra appena diversa: è dipinta a mano)."""
    es = list(tratti)
    for i, t in enumerate(tratti):
        q = np.array(t, float).copy(); q[:, 0] = -q[:, 0] + 0.05 * np.sin(i * 2.3); q[:, 1] += 0.05 * np.cos(i * 1.7); q[:, 2] *= 1.0 + 0.10 * np.sin(i * 3.1); es.append(q)
    return es


OCCHI_PORTA = (2.55, 8.72, 1.98)                         # dove stanno i due globi (x da una parte e dall'altra)


def _faccia_segni():
    q = []
    q += pennello((0.30, 11.75), (2.35, 11.55), 0.20, 0.13) + pennello((0.22, 10.75), (2.75, 10.95), 0.23, 0.20, (0.55, (2.45, 10.45))) + pennello((0.30, 10.02), (1.75, 10.25), 0.15, 0.20)                                 # la fronte: ali che si aprono dal mezzo, e il mezzo resta bianco
    q += pennello((4.70, 11.05), (3.35, 9.98), 0.21, 0.14) + pennello((5.65, 10.35), (4.35, 9.45), 0.20, 0.12)                                                                                      # sopra l'occhio, dalla tempia
    q += pennello((6.95, 9.35), (4.70, 8.45), 0.25, 0.12) + pennello((7.10, 8.15), (4.35, 7.25), 0.27, 0.12, (0.5, (4.9, 7.95))) + pennello((6.95, 6.95), (4.55, 6.35), 0.23, 0.10)                                      # le guance
    q += pennello((1.62, 8.30), (1.50, 7.25), 0.15, 0.10, posa=0.9) + pennello((3.75, 9.15), (4.65, 9.05), 0.16, 0.05, posa=0.9)                                                                        # la lacrima e la coda dell'occhio
    q += sum((pennello((0.0, k), (0.98, k - 0.42), 0.070, 0.04, posa=0.9) for k in (8.39, 8.81, 9.23)), [])                                                                        # le pieghe in cima al naso
    for y, x0, n in ((6.92, 1.30, 4), (6.52, 1.15, 5), (6.12, 1.40, 4)):                                                                                                                # da dove escono i baffi
        q += [[(x0 + 0.46 * i, y + 0.05 * i - 0.02 * i * i, 0.066), (x0 + 0.46 * i + 0.05, y + 0.05 * i, 0.058)] for i in range(n)]
    return Pennellate(_specchiate(q))


def _labbro(x):
    """L'orlo del labbro di sopra: la doppia curva dei gatti, su in mezzo sotto il naso, giù coi due cuscinetti, tirato in su dove escono le zanne (ringhia), e poi l'angolo della bocca."""
    return 5.72 - 0.60 * np.exp(-((x - 1.45) / 0.80) ** 2) + 0.42 * np.exp(-((x - 3.05) / 0.55) ** 2) - 0.10 * np.exp(-((x - 4.3) / 0.6) ** 2) + 0.045 * np.clip(x - 3.6, 0, None) ** 2.0


_SEGNI_FACCIA = _faccia_segni()


_ORBITA = giro(2, -23)


def _orbita(q):
    """L'apertura dell'occhio: un ovale storto a cui la palpebra alta porta via un terzo, tagliandolo quasi dritto."""
    c = V(OCCHI_PORTA[0], OCCHI_PORTA[1], OCCHI_PORTA[2] + 0.45); l = (q - c) @ _ORBITA; return np.maximum(ellissoide(q, tuple(c), (1.18, 0.375, 1.0), _ORBITA), l[:, 1] - 0.115 + 0.035 * l[:, 0] ** 2)


def _testa(p):
    """La maschera: calce su un'ossatura di canne, spessa una spanna, aperta dietro e sotto. x da una parte e dall'altra, il muso verso +z. Ringhia: le sopracciglia pesano sugli occhi e il naso è increspato."""
    q = p.copy(); q[:, 0] = np.abs(q[:, 0]); x, y, z = q.T
    d = ellissoide(q, (0, 9.15, -0.75), (5.35, 2.75, 2.65)); d = fondi(d, ellissoide(q, (4.75, 7.55, -0.20), (2.30, 2.15, 1.75), giro(1, 24)), 0.60)
    d = fondi(d, ellissoide(q, (2.66, 9.36, 1.62), (2.20, 0.50, 1.36), giro(2, -23)), 0.20)                                                                                                    # il sopracciglio
    d = fondi(d, ellissoide(q, (3.75, 7.92, 1.10), (1.80, 0.62, 1.30), giro(2, 10)), 0.30)                                                                                                     # lo zigomo
    d = fondi(d, np.maximum(capsula(q, V(0, 9.95, 0.70), V(0, 7.70, 3.20), 1.30, 1.10, (1, 1.05, 1.0)), 0.9 * (y - 10.6)), 0.45); d = fondi(d, ellissoide(q, (0, 7.15, 3.25), (1.05, 0.70, 1.0)), 0.30)
    d = fondi(d, ellissoide(q, (1.62, 6.38, 2.56), (1.68, 1.00, 1.70), giro(1, 16)), 0.24); d = fondi(d, ellissoide(q, (3.10, 6.55, 1.75), (1.35, 1.00, 1.45), giro(1, 28)), 0.30)                                           # il cuscinetto, e il labbro tirato
    for i in range(3): d = fondi(d, capsula(q, V(0.92, 8.32 - 0.34 * i, 2.55 + 0.22 * i), V(2.16 + 0.12 * i, 7.86 - 0.36 * i, 1.98 + 0.26 * i), 0.18, 0.06), 0.10)                                                             # le pieghe del ringhio
    d = fondi(d, capsula(q, V(1.35, 7.55, 2.95), V(3.45, 6.95, 2.05), 0.10, 0.06), 0.16); d = togli(d, capsula(q, V(2.45, 7.22, 2.95), V(5.60, 6.72, 0.95), 0.34, 0.20), 0.30)
    w = y + 0.42 * x; d = d - 0.15 * sum(np.exp(-((w - k) / 0.125) ** 2) for k in (8.18, 8.60, 9.02)) * liscio(1.55, 0.75, x) * liscio(1.2, 1.9, z)                                                    # tre pieghe che attraversano il naso
    fuori = d; orbita = _orbita(q); d = togli(d, orbita, 0.05)
    d = togli(d, np.maximum(np.abs(x) - 0.045, np.maximum(y - 7.0, 3.2 - z)), 0.10); lato = capsula(q, V(0.95, 7.42, 3.85), V(2.9, 6.95, 2.75), 0.11, 0.05); d = togli(d, lato, 0.10); d = d + 0.040 * np.cos((y + 0.13 * x) * 15.0) * liscio(0.55, 1.0, x) * liscio(3.2, 2.5, x) * liscio(7.05, 6.8, y) * liscio(2.4, 3.0, z)      # e le file da cui escono i baffi                                               # il solco sotto il naso, e quello fra naso e cuscinetto
    d = d + 0.034 * (rumore(p, 0.9, 3) - 0.5) + 0.014 * (rumore(p, 3.1, 4) - 0.5); d = np.maximum(d, _labbro(x) - y); d = np.maximum(d, -0.95 - z - 0.35 * np.clip(y - 9.5, 0, None)); d = togli(d, fuori + 0.27, 0.05); d = np.maximum(d, -np.maximum(ellissoide(q, (0, 5.0, 0.2), (6.2, 1.05, 3.2)), y - 6.1))
    s = _SEGNI_FACCIA.dentro(p[:, 0], y); s = np.maximum(s, 0.17 - np.abs(orbita)); s = np.maximum(s, 0.13 - np.abs(y - _labbro(x))); s = np.where(fuori < -0.12, -0.6, s); return d, {"m": np.full(len(p), CALCE), "a": np.clip(0.5 + s / (2 * NERO), 0, 1)}


def _naso(p):
    q = p.copy(); q[:, 0] = np.abs(q[:, 0]); x, y, z = q.T
    d = fondi(ellissoide(q, (0, 7.62, 4.05), (0.95, 0.42, 0.55)), ellissoide(q, (0.52, 7.42, 4.10), (0.52, 0.42, 0.50)), 0.22); d = fondi(d, ellissoide(q, (0, 7.18, 4.12), (0.40, 0.42, 0.42)), 0.20); d = togli(d, capsula(q, V(0.56, 7.36, 4.55), V(0.98, 7.55, 4.25), 0.17, 0.10), 0.10)
    return d, {"m": np.full(len(p), RAME), "a": np.clip(0.15 + 0.9 * (rumore(p, 2.4, 5) - 0.45), 0, 1)}


def orecchio(p):
    """Un orecchio: davanti il cavo col pelo di canna, dietro nero con la macchia bianca, che è come un altro occhio. La base nell'origine, la punta in su, il cavo verso +z."""
    x, y, z = p.T; h = np.clip(y / 2.05, -0.3, 1.2); larga = 1.02 * np.sqrt(np.clip(1 - (np.clip(h, 0, 1) * 0.98) ** 2.4, 0, 1)) + 0.02; d = np.maximum(np.abs(x) - larga, np.abs(z + 0.10 + 0.55 * (x / 1.05) ** 2 - 0.16 * np.sin(np.clip(h, 0, 1) * 2.4)) - 0.11 + 0.03 * h); d = fondi(d, np.maximum(-y - 0.4, y - 2.05), 0.0) if False else np.maximum(d, np.maximum(-y - 0.45, y - 2.03)) - 0.045
    dietro = z < -0.10 - 0.55 * (x / 1.05) ** 2 + 0.16 * np.sin(np.clip(h, 0, 1) * 2.4); macchia = np.hypot(x / 0.40, (y - 1.02) / 0.34) - 1; s = np.where(dietro, np.minimum(0.35, macchia * 0.34), 0.13 - np.minimum(np.abs(larga - np.abs(x)), np.abs(2.03 - y))); return d, {"m": np.full(len(p), CALCE), "a": np.clip(0.5 + s / (2 * NERO), 0, 1)}


def orecchio_lontano():
    """Lo stesso orecchio in sessanta facce: davanti bianco con l'orlo nero, dietro nero con la macchia."""
    es = []; t = np.linspace(-1, 1, 7)
    for v in (1, -1):
        G, A = [], []
        for h in (-0.25, 0.0, 0.34, 0.64, 0.86, 0.985): larga = 1.07 * np.sqrt(max(1 - (max(h, 0) * 0.98) ** 2.4, 0)) + 0.02; x = t * larga; G.append(np.stack([x, np.full(7, h * 2.08), -0.10 - 0.55 * (x / 1.05) ** 2 + 0.16 * np.sin(max(h, 0) * 2.4) + 0.12 * v], 1)); A.append(np.where(np.abs(t) > 0.95, 1.0, 0.85 if h > 0.95 else 0.0) if v > 0 else np.where((np.abs(t) < 0.4) & (0.3 < h < 0.7), 0.0, 1.0))
        es.append(borgo._griglia(np.array(G), np.array(G)[:, :, :2], m=CALCE, a=np.array(A), s=0.4).orienta(V(0, 0, v)))
    return unisci(es)


def lastra(lungo, largo, seme, a=0.35, spessa=0.045):
    """Una lastra d'ardesia lunga, spaccata a mano: la base nell'origine, scende verso +z, il dritto verso +y; la punta è smussata come un pelo."""
    rng = np.random.default_rng(seme + 18001); w = largo / 2; c = rng.uniform(0.35, 0.95); j = lambda: rng.uniform(-0.03, 0.03)
    bordo = np.array([(-w, 0), (-w * (1 + j()), lungo * 0.62), (-w * c * 0.62, lungo * (0.93 + j())), (w * 0.10 * rng.uniform(-1, 1), lungo), (w * c * 0.58, lungo * (0.92 + j())), (w * (1 + j()), lungo * 0.60), (w, 0)]); n = len(bordo); s = rng.random(); a = np.clip(a + rng.uniform(-0.14, 0.14), 0, 1)
    if borgo.leggera():
        P = np.column_stack([bordo[[0, 1, 3, 5, 6], 0], np.full(5, spessa), bordo[[0, 1, 3, 5, 6], 1]]); return Pezzo(P, [(0, 1, 2), (0, 2, 4), (2, 3, 4)], P[:, [0, 2]], m=ARDESIA, a=a, b=0.15, s=s).orienta(V(0, 1, 0))
    su = np.column_stack([bordo[:, 0], np.full(n, spessa), bordo[:, 1]]); f = [(0, i, i + 1) for i in range(1, n - 1)]; giu = su - V(0, spessa * 1.6, 0); lati = []; q = np.vstack([su, giu])
    for i in range(n - 1): lati += [(i, i + 1, n + i + 1), (i, n + i + 1, n + i)]
    es = [Pezzo(su, f, su[:, [0, 2]], m=ARDESIA, a=a, b=np.where(bordo[:, 1] > lungo * 0.5, 0.55, 0.05), k=np.clip(0.55 + 0.6 * bordo[:, 1] / lungo, 0, 1), s=s).orienta(V(0, 1, 0)), Pezzo(q, lati, q[:, [0, 2]] + V(0, 0)[:2], m=ARDESIA, a=min(a + 0.25, 1), b=0.35, s=s, g=1)]; es[1].orienta(lambda m_: m_ - V(0, 0, lungo * 0.4)); return unisci(es)


def coperta_ardesia(S, us, vs, larga, lunga, seme, a=None, fuori=(0, 1, 0), alza=0.02, inclina=0.05, salta=None):
    """File di lastre su una superficie S(u, v): u di traverso, v giù per la falda. Si coprono come il pelo; `a(u, v)`: quanto è scura lì (le strisce vanno anche sul tetto)."""
    rng = np.random.default_rng(seme + 19001); es = []
    for j, v in enumerate(vs):
        for i, u in enumerate(us):
            u_ = u + (0.5 if j % 2 else 0.0) * larga + rng.uniform(-0.03, 0.03)
            if salta is not None and salta(u_, v): continue
            es.append(posa_su(lastra(lunga * rng.uniform(0.92, 1.10), larga * rng.uniform(0.90, 1.0), seme * 1000 + j * 100 + i, 0.3 if a is None else a(u_, v)), S, u_, v + rng.uniform(-0.03, 0.03), rng.uniform(-3, 3), alza, inclina, fuori))
    return es


def porta():
    """Le fauci. Si entra fra due zanne alte otto metri, sotto il labbro; la testa è una maschera di calce e canne col mantello d'ardesia, e gli occhi sono due finestre: dietro ci bruciano dei lumi,
    e la sera qualcuno sale la scala ad accenderli (dal villaggio si vede tutto: l'impalcatura, la pedana, lo sgabello, la coperta)."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(7)
    t_ = scolpito(_testa, (-7.4, 4.7, -1.3), (7.4, 12.2, 5.0), 0.125 if not L else 0.24, 27000 if not L else 9000, luce=(0.10, 0.35, 0.9), seme=11)
    M += rovina(t_, [((-5.55, 8.10, 1.0), (0.95, 0.80, 1.2)), ((4.25, 10.75, 0.9), (0.95, 0.50, 1.2)), ((6.05, 6.75, 0.6), (0.72, 0.55, 1.2)), ((-3.55, 6.25, 2.2), (0.62, 0.32, 1.0)), ((-1.15, 10.45, 1.9), (0.50, 0.26, 0.8)), ((1.55, 7.05, 3.9), (0.34, 0.24, 0.6))],
                [(v * 2.55, 8.50, 0.6, 1.05, 2.9) for v in (-1, 1)] + [(v * 0.62, 7.35, 2.5, 0.42, 1.8) for v in (-1, 1)] + [(0.0, 11.40, 0.2, 5.2, 2.2, 0.7)] + [(v * 4.9, 8.0, -1.0, 1.1, 2.4, 0.7) for v in (-1, 1)], (5.35, 6.95)); M.conta("testa")
    M += scolpito(_naso, (-1.6, 6.6, 3.3), (1.6, 8.2, 4.9), 0.07 if not L else 0.18, 1300 if not L else 120, luce=(0.04, 0.12, 0.3), seme=12)
    for v in (-1, 1):                                                                                                                                                # gli occhi: il globo e la luce
        x, y, z = OCCHI_PORTA; n, k_ = (5, 14) if not L else (2, 8); an = np.linspace(0, 2 * np.pi, k_, endpoint=False); P = [V(0, 0, 0.62)]; U = [(0.0, 0.0)]
        for i in range(1, n + 1):
            rr = i / n
            for g in an: P.append(V(1.24 * rr * np.cos(g), 0.60 * rr * np.sin(g), 0.60 * np.sqrt(max(1 - rr * rr, 0)))); U.append((1.6 * rr * np.cos(g), 0.8 * rr * np.sin(g)))
        f = [(0, 1 + j, 1 + (j + 1) % k_) for j in range(k_)] + [q for i in range(n - 1) for j in range(k_) for q in ((1 + i * k_ + j, 1 + (i + 1) * k_ + j, 1 + (i + 1) * k_ + (j + 1) % k_), (1 + i * k_ + j, 1 + (i + 1) * k_ + (j + 1) % k_, 1 + i * k_ + (j + 1) % k_))]
        g = np.radians(23 * v); R = np.array([[np.cos(g), -np.sin(g), 0], [np.sin(g), np.cos(g), 0], [0, 0, 1]]); M += Pezzo(np.array(P) @ R.T + V(v * x, y, z - 0.42), f, np.array(U), m=OCCHIO, a=0.9, b=0.0, s=0.5 + 0.2 * v, g=9).orienta(V(0, 0, 1))
    M.conta("naso e occhi"); gira = lambda b: ruota((-8, -20 * b, -24 * b))
    for v in (-1, 1):
        o = scolpito(orecchio, (-1.35, -0.55, -0.95), (1.35, 2.2, 0.35), 0.075 if not L else 0.2, 1500 if not L else 150, luce=(0.05, 0.15, 0.4), seme=13).posa((v * 3.95, 10.85, -0.95), gira(v), (1.08, 1.02, 1.0)); M += o
        for i in range(7): M += canna([V(v * 3.95, 10.85, -0.95) + gira(v) @ V(-0.60 + 0.2 * i, 0.0, 0.10), V(v * 3.95, 10.85, -0.95) + gira(v) @ V((-0.60 + 0.2 * i) * 0.72, 1.15 - 0.10 * abs(i - 3), 0.10)], (0.050, 0.030), 700 + i + 10 * v, di(SECCA, rng), 0.3, 6, ("niente", "taglio"), (0, 0, 1), 55)          # il pelo dentro l'orecchio
    M.conta("orecchie")
    cr = lambda u, v: V(5.42 * np.sin(u / 5.4) * np.cos(np.clip(abs(u) / 5.4, 0, 1.3) * 0.0), 0, 0)                                                                                          # (il mantello segue il cranio)
    def cranio(u, v):
        u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float)); f = v / 2.75; g = u / 5.0; w = np.cos(g * 0.92); return np.stack([5.46 * np.sin(g * 0.92), 9.15 + 2.86 * np.cos(f) * w, -0.75 - 2.86 * np.sin(f) * np.where(f > 0, 1.0, 1.0) * np.maximum(w, 0.25)], -1)
    S = Pennellate(sum((pennello((0.9 * b, 0.1 + 0.9 * i), (4.6 * b, 0.9 + 1.0 * i), 0.24, -0.10 * b) for i in range(3) for b in (-1, 1)), []))
    M += coperta_ardesia(cranio, np.arange(-4.6, 4.61, 0.46) if not L else np.arange(-4.6, 4.61, 0.92), np.arange(-1.10, 3.6, 0.40) if not L else np.arange(-1.10, 3.6, 0.62), 0.46 if not L else 0.92, 0.92 if not L else 1.1, 21, lambda u, v: 0.22 + 0.72 * float(S(u, v) > 0.5), (0, 0.8, -0.4), 0.03, 0.06, lambda u, v: abs(u) > 4.85 - 0.25 * max(v - 2.4, 0) or (v < -0.45 and abs(u) > 3.1 + 1.2 * v)); M.conta("ardesia")
    if not L:
        for i, f in enumerate(np.linspace(-0.30, 1.12, 7)):                                                                                                            # la spina: vertebre di pietra
            c = cranio(0.0, f * 2.75); r = 0.40 - 0.022 * i; M += masso(c + V(0, 0.03 * np.cos(f), -0.03 * np.sin(f)), (r * 1.15, r * 0.62, r * 0.70), 400 + i, 0.10, 6, (np.degrees(f), rng.uniform(-8, 8), 0), 0.08, 1)
    M.conta("spina")
    for v in (-1, 1):                                                                                                                                                # la gorgiera: il pelo delle guance, canne chiare e canne bruciate in due strati, fitte, che scendono
        for strato in range(2):
            nn = (13, 12)[strato] if not L else 8 - 2 * strato
            for i in range(nn):
                h = (i + 0.5 * strato) / (nn - 1.0); g = np.radians(-84 + 112 * h ** 0.85); l = 1.55 + 0.75 * np.sin(np.pi * h) + 0.45 * strato + rng.uniform(-0.18, 0.18); b = V(v * (4.95 + 1.35 * np.sin(np.pi * (0.10 + 0.80 * h))), 6.05 + 4.15 * h, -0.62 - 0.36 * strato + 0.06 * (i % 2)); d = V(v * np.cos(g), np.sin(g), -0.10); d /= np.linalg.norm(d); P = [b, b + d * l * 0.5 + V(0, 0.07, 0.05), b + d * l + V(0, -0.10, -0.10)]
                scura = (i + strato) % 4 == 1; r = rng.uniform(0.135, 0.175); da = 0.30 if scura else 0.80 + 0.1 * strato; M += canna(P, (r, r * 0.78), 500 + i + 40 * (v > 0) + 100 * strato, di(SECCA, rng), 0.42, 7, ("niente", "taglio"), (0, 0.1, 1), rng.uniform(58, 67), lambda q, b=b, l=l, da=da: np.clip(0.5 + (np.linalg.norm(q - b, axis=1) - l * da) * 2.0, 0, 1))
    M.conta("gorgiera")
    for v in (-1, 1):                                                                                                                                                # le zanne di sopra, gli incisivi e, da terra, le due grandi
        M += zanna([(v * 2.98, 6.75, 2.20), (v * 3.08, 5.7, 2.72), (v * 2.98, 4.55, 2.92), (v * 2.66, 3.30, 2.66)], 0.64, 31 + v, 0.04, 14, 18, radice=1.05)
        for i in range(3): M += zanna([(v * (0.32 + 0.62 * i), 5.95, 3.15 - 0.10 * i), (v * (0.33 + 0.62 * i), 5.35, 3.34 - 0.12 * i), (v * (0.34 + 0.60 * i), 4.92 + 0.05 * i, 3.30 - 0.14 * i)], 0.20 + 0.02 * i, 41 + i, 0.05, 8, 9, radice=0.35)
        M += zanna([(v * 8.30, -0.5, 0.62), (v * 8.42, 1.6, 0.98), (v * 8.10, 4.0, 1.36), (v * 7.45, 6.2, 1.42), (v * 6.62, 8.05, 1.10)], 1.02, 51 + v, 0.03, 20, 28, 1.06, radice=0.9)
        for i in range(9 if not L else 5):                                                                                                                              # la gengiva: massi neri attorno alla radice
            g = i * 2 * np.pi / (9 if not L else 5) + 0.3; q = rng.uniform(0.34, 0.60); M += masso((v * (8.32 + 1.02 * np.cos(g) * 0.94), q * 0.32, 0.62 + 1.04 * np.sin(g)), (q, q * 0.85, q * 0.9), 420 + i + 20 * (v > 0), rng.uniform(0.80, 1.0))
    M.conta("zanne")
    for v in (-1, 1):                                                                                                                                                # i baffi, di ferro battuto
        for i, (y, x, su, l) in enumerate(((6.92, 2.35, 0.55, 3.4), (6.62, 2.75, 0.10, 4.1), (6.30, 2.85, -0.35, 3.9), (6.05, 2.55, -0.85, 3.0))):
            q = np.linspace(0, 1, 7); P = np.stack([v * (x + l * q * (1 - 0.10 * q)), y + su * q * 1.6 - 0.55 * q ** 2.2, 4.02 - 0.16 * i + 0.5 * q - 1.7 * q ** 2], 1); P[:, 2] -= np.array([0.35, 0.05, 0, 0, 0, 0, 0]); M += tronco(P, np.linspace(0.066, 0.014, 7), 60 + i, 6 if not L else 4, 0.5, 0.0, ("niente", "punta"), 0.0, FERRO)
    M.conta("baffi"); lega = lambda c, asse_, r, s: corda(np.array([V(*c) + (verso(asse_) @ V(np.cos(g) * r, np.sin(g) * r, 0.05 * (g / 6.28 - 1.0))) for g in np.linspace(0, 4 * np.pi, 15)]), 0.022, s, 4, 0.2, PAGLIA, 0.7) if not L else vuoto()
    for v in (-1, 1):                                                                                                                                                # l'impalcatura: due cavalletti di canne ai lati…
        for x, z, x1, z1 in ((8.55, -2.05, 7.35, -1.35), (7.75, -0.75, 7.10, -0.75)):
            M += canna([(v * x, -0.2, z), (v * x1, 9.6, z1)], (0.20, 0.17), 600 + int(x * 10) + v, di(SECCA, rng), 0.52, 8, ("niente", "taglio"), (0, 0, -1), 40, None)
        for y in (2.2, 4.4, 6.75): M += canna([(v * (8.75 - y * 0.12), y - 0.12, -2.20 + y * 0.07), (v * (7.45 - y * 0.07), y + 0.12, -0.55)], 0.085, 620 + int(y) + v, di(GIALLA, rng), 0.4, 7, ("taglio", "taglio")); M += lega((v * (8.55 - y * 0.125), y - 0.08, -2.05 + y * 0.072), (0, 1, 0), 0.25, int(y) + 3)
    for y, z, r in ((6.45, -1.42, 0.19), (6.62, -0.62, 0.17), (9.05, -1.40, 0.16)):                                                                                                 # …e le travi che portano la testa
        M += canna([(-8.35 + y * 0.05, y - 0.05, z), (0, y + 0.10, z - 0.02), (8.35 - y * 0.05, y - 0.05, z)], r, 640 + int(y * 10), di(SECCA, rng), 0.55, 9, ("taglio", "taglio"))
    for x in (-5.2, -2.2, 2.2, 5.2): M += canna([(x * 1.02, 6.3, -1.62), (x * 0.92, 11.0 - 0.10 * x * x * 0.5, -1.30)], 0.115, 660 + int(x * 10), di(SECCA, rng), 0.42, 7, ("taglio", "niente")); M += lega((x * 1.0, 6.5, -1.55), (0, 1, 0), 0.20, int(x * 3) + 30); M += lega((x * 0.95, 9.05, -1.46), (0, 1, 0), 0.20, int(x * 3) + 60)
    if not L:                                                                                                                                                       # le costole della maschera, da dentro
        for z, w, y0, y1 in ((-0.55, 5.0, 6.2, 11.55), (0.55, 4.6, 6.4, 11.1), (1.6, 3.2, 6.4, 9.9)):
            g = np.linspace(0.12, np.pi - 0.12, 9); M += canna([(w * np.cos(a_), y0 + (y1 - y0) * np.sin(a_) ** 0.8, z) for a_ in g], 0.060, 680 + int(z * 10), di(SECCA, rng), 0.4, 6)
    M.conta("impalcatura")
    for i in range(24 if not L else 5):                                                                                                                                # la pedana delle guardie
        w = 11.2 / (24 if not L else 5); x = -5.6 + w * (i + 0.5); M += asse((w * 0.47, 0.028, 0.62 + rng.uniform(-0.04, 0.05)), 800 + i, 0.010, 0.012, TAVOLA, rng.uniform(0.1, 0.6)).posa((x, 6.86 + rng.uniform(-0.012, 0.012), -1.28), (rng.uniform(-1, 1), 90 * 0, rng.uniform(-0.8, 0.8)))
    for x in np.linspace(-6.0, 6.0, 7): M += canna([(x, 6.55, -2.02), (x, 7.85, -2.04)], 0.055, 820 + int(x * 10), di(GIALLA if abs(x) > 4 else SECCA, rng), 0.35, 6, ("taglio", "taglio"))
    M += canna([(-6.4, 7.72, -2.04), (0, 7.66, -2.06), (6.4, 7.74, -2.04)], 0.055, 830, di(SECCA, rng), 0.45, 6, ("taglio", "taglio")); M += corda([(-6.0 + 0.5 * i, 7.22 - 0.05 * np.sin(np.pi * ((i % 4) / 4.0)), -2.04) for i in range(25)], 0.016, 5)
    for i in range(23 if not L else 0): y = 0.35 + i * 0.295; M += canna([(7.62 + 0.30 * (1 - y / 7) - 0.27, y, -2.42 + 0.055 * y), (7.62 + 0.30 * (1 - y / 7) + 0.27, y + rng.uniform(-0.02, 0.02), -2.42 + 0.055 * y)], 0.028, 840 + i, di(SECCA, rng), 0.3, 5, ("taglio", "taglio"))                                                    # la scala
    for v in (-1, 1): M += canna([(7.92 + v * 0.27, -0.1, -2.42), (7.62 + v * 0.27, 7.9, -1.98)], 0.048, 870 + v, di(SECCA, rng), 0.4, 6, ("niente", "taglio"))
    M.conta("pedana")
    for v in (-1, 1):                                                                                                                                                # i lumi dietro gli occhi: tre ciotole d'olio per parte, su una mensola
        x = v * OCCHI_PORTA[0]; M += asse((0.62, 0.025, 0.17), 880 + v, m=TAVOLA, a=0.4).posa((x, 8.28, 0.72)); M += asse((0.62, 0.30, 0.02), 890 + v, m=FERRO, a=0.3).posa((x, 8.60, 0.52))
        for i in (-1, 0, 1):
            M += tornito([(0.05, 0), (0.115, 0.05), (0.13, 0.085), (0.11, 0.085), (0.03, 0.05)], 9, 3 + i, FERRO, 0.4).posa((x + 0.36 * i, 8.305, 0.72)); M += tornito([(0.001, 0), (0.030, 0.03), (0.022, 0.09), (0.002, 0.17)], 6, 5 + i, LUCE, 0.7).posa((x + 0.36 * i, 8.36, 0.72))
        M.lume((x, 8.75, 0.95), 3.6, 1.0, 0.35); M.lume((v * 2.2, 7.85, -1.35), 4.5, 0.55, 0.2)
    M += tornito([(0.16, 0), (0.17, 0.05), (0.15, 0.10), (0.15, 0.38), (0.185, 0.40), (0.185, 0.44), (0.001, 0.45)], 10, 9, TAVOLA, 0.3).posa((3.4, 6.89, -1.45)); M += tornito([(0.04, 0), (0.05, 0.03), (0.045, 0.08), (0.035, 0.08), (0.03, 0.03)], 8, 9, CALCE, 0.0).posa((3.45, 7.345, -1.42))                               # lo sgabello, la tazza
    q = np.linspace(0, 1, 7); M += telo(np.stack([np.stack([-2.2 + 1.5 * q, 7.74 + 0.012 - 0.62 * abs(w) - 0.03 * np.sin(q * 9) * (abs(w) > 0.3), np.full(7, -2.06 + 0.075 * np.sign(w) * (abs(w) > 0.05) + 0.02 * np.sin(q * 7 + w * 4))], 1) for w in (-1.0, -0.6, -0.3, -0.04, 0.04, 0.3, 0.6, 1.0)]), 6, 0.02, STOFFA, 0.5)                                              # la coperta a cavallo del parapetto
    for v in (-1, 1): M += lume_occhio((v * 5.0, 6.32, 0.2), 0.36, 91 + v, appeso=1.0, M=M)
    M.conta("la guardia"); annota("lumi", M_NOME, (0.0, 6.0, -1.7)); return M.finisci(0.16, parla=M_NOME, togli="terra", lisce=2, lungo=10.0)


M_NOME = "tigre_porta"


# ------------------------------------------------------------------ gli occhi: le lanterne
def lume_occhio(dove, alto, seme=0, appeso=0.0, M=None, orecchie=False):
    """Una lanterna a forma d'occhio messo in piedi: due palpebre di ferro brunito, e in mezzo la fessura con l'iride d'ambra. `alto`: mezza altezza. Il globo sta nell'origine e guarda +z; `appeso`:
    da quanto più su pende. Le palpebre (numeri 0,2 e 0,4 della materia) le apre lo shader."""
    L = borgo.leggera(); r = alto * 0.62; es = []; n, k_ = (4, 18) if not L else (2, 6); an = np.linspace(0, 2 * np.pi, k_, endpoint=False); P, U = [V(0, 0, r * 0.80)], [(0.0, 0.0)]
    for i in range(1, n + 1):
        q = i / n
        for g in an: P.append(V(r * 0.94 * q * np.cos(g), alto * 0.90 * q * np.sin(g), r * 0.80 * np.sqrt(max(1 - q * q, 0)))); U.append((0.95 * q * np.cos(g), 1.0 * q * np.sin(g)))
    f = [(0, 1 + j, 1 + (j + 1) % k_) for j in range(k_)] + [q for i in range(n - 1) for j in range(k_) for q in ((1 + i * k_ + j, 1 + (i + 1) * k_ + j, 1 + (i + 1) * k_ + (j + 1) % k_), (1 + i * k_ + j, 1 + (i + 1) * k_ + (j + 1) % k_, 1 + i * k_ + (j + 1) % k_))]
    es.append(Pezzo(np.array(P), f, np.array(U), m=OCCHIO, a=0.9, b=0.0, s=0.5, g=9).orienta(V(0, 0, 1)))
    for lato in (-1, 1):                                                                                                                                          # le palpebre: due gusci che si toccano in alto e in basso
        righe, col = (13, 9) if not L else (5, 4); v = np.sin(np.linspace(-1, 1, righe) * np.pi / 2); G = np.zeros((righe, col, 3)); fess = 0.20
        for j in range(col):
            h = j / (col - 1); a0 = 0.5 * np.pi * (1 - 2 * 0) ; g = h * np.pi * 0.98; w = np.sqrt(np.clip(1 - v ** 2, 0, 1)); G[:, j, 0] = lato * r * (fess * w * (1 - h) ** 2 + 1.06 * w * np.sin(np.clip(g, 0, np.pi)) ** 0.8 * (h > 0) + 0.0); G[:, j, 1] = v * alto * 1.05; G[:, j, 2] = r * (1.0 * np.cos(g)) * (0.25 + 0.75 * w)
        p = borgo._griglia(G, np.stack([np.repeat(np.linspace(0, 1, col)[None], righe, 0), np.repeat(v[:, None], col, 1)], -1), m=OCCHIO, a=0.55 if M is not None else (0.2 if lato < 0 else 0.4), b=np.repeat(np.array([0.95] + [0.1] * (col - 1))[None], righe, 0), s=0.3); p = p.orienta(lambda m_: m_ - V(0, 0, -0.1 * r)); es.append(p.posa((0, 0, 0), (0, 17 * lato, 0)) if M is not None else p)
    if not L:
        k = alto / 0.33; es.append(tornito([(r * 0.52, -0.02 * k), (r * 0.62, 0.0), (r * 0.40, 0.055 * k), (r * 0.16, 0.085 * k), (0.012 * k, 0.12 * k)], 10, seme, OCCHIO, 0.6).posa((0, alto * 0.94, 0))); es.append(tornito([(0.010 * k, -0.11 * k), (r * 0.10, -0.06 * k), (r * 0.34, -0.01 * k), (r * 0.40, 0.03 * k)], 10, seme + 1, OCCHIO, 0.6).posa((0, -alto * 1.0, 0)))
        if orecchie:
            for lato in (-1, 1): q = np.array([(-0.40, 0, 0.0), (0.40, 0, 0.0), (0.12 * lato, 1.0, 0.05), (0.0, 0.05, -0.22)]) * r * 0.62; f_ = [(0, 1, 2), (1, 3, 2), (3, 0, 2), (0, 3, 1)]; es.append(Pezzo(q, f_, q[:, :2] * 3, m=OCCHIO, a=0.6, b=[0.3, 0.3, 0.9, 0.2], s=0.3).orienta(lambda m_: m_ - V(0, 0.1 * r, -0.05)).posa((lato * r * 0.42, alto * 0.97, 0.0), (0, 0, -20 * lato)))
    if appeso: es.append(tronco([(0, alto * 1.0 + 0.1, 0), (0, alto + appeso, 0)], [0.012, 0.012], seme, 4, 0.5, 0.0, ("niente", "niente"), 0.0, FERRO))
    p = unisci(es).posa(dove)
    if M is not None: M.lume(V(*dove) + V(0, 0, r * 1.6), 4.5, 0.8, 0.12)
    return p


def lanterna():
    """Un occhio appeso a una canna viva piegata dal suo peso. L'occhio sta sull'asse dell'origine (x = z = 0): può girarsi verso chi passa. Pende a un metro e sessanta."""
    M = Mucchio(); rng = np.random.default_rng(61); L = borgo.leggera(); c = V(0, 1.62, 0)
    M += canna([(0.02, -0.15, -0.62), (0.03, 1.10, -0.66), (0.01, 1.95, -0.52), (0.0, 2.36, -0.16), (0.0, 2.33, 0.16), (0.02, 2.05, 0.46)], (0.046, 0.013) if not L else (0.068, 0.030), 1, di(VIVA, rng), 0.30, 8 if not L else 5, ("niente", "niente"))
    M += canna([(0.13, -0.15, -0.70), (0.10, 0.86, -0.74)], 0.040, 2, di(SECCA, rng), 0.27, 7, ("niente", "taglio"), (0.4, 0, 1), 50); M += canna([(-0.12, -0.15, -0.70), (-0.08, 0.58, -0.73)], 0.035, 3, di(GRIGIA, rng), 0.24, 7, ("niente", "taglio"), (-0.5, 0, 1), 50)
    if not L:
        g = np.linspace(0, 6 * np.pi, 25); M += corda(np.stack([0.02 + (0.125 + 0.02 * np.cos(g * 2)) * np.cos(g), 0.42 + 0.012 * g / 2, -0.685 + 0.085 * np.sin(g)], 1), 0.010, 4, 4, 0.1, PAGLIA, 0.6)
    for i in range(6 if not L else 3):
        g = i * 1.05 + 0.4; q = rng.uniform(0.13, 0.23); M += masso((0.02 + 0.24 * np.cos(g), q * 0.35, -0.68 + 0.22 * np.sin(g)), (q, q * 0.8, q * 0.95), 70 + i, rng.uniform(0.6, 0.95), liv=1)
    M += [q for q in rametti(lambda i, r_: ((0.02, 2.05, 0.46), (0.0, 2.33, 0.05), (0.01, 1.98, -0.50), (0.03, 1.35, -0.64))[i % 4], (0, 0, 0.2), 5, 4, (0.28, 0.45), "tigre_lanterna", luce=0.35)]
    M += lume_occhio(c, 0.33, 9, orecchie=True); M += tronco([(0, 1.62 + 0.33 * 1.0 + 0.10, 0), (0, 2.345, 0.0)], [0.008, 0.008], 7, 4, 0.5, 0.0, ("niente", "niente"), 0.0, FERRO); M.lume(c + V(0, 0, 0.42), 3.4, 0.9, 0.10); M.lume(c + V(0, 0.55, -0.30), 1.6, 0.35, 0.10); annota("lumi", "tigre_lanterna", c); return M.finisci(0.05, parla="tigre_lanterna", togli="terra")


def ciocca(lungo, largo, seme, m=PAGLIA, a=0.35):
    """Un mazzo di foglie secche, la paglia dei tetti dei capanni: la base nell'origine, scende verso +z, il dritto verso +y, in fondo sfrangiato."""
    rng = np.random.default_rng(seme + 20001); w = largo / 2; s = rng.random(); a = float(np.clip(a + rng.uniform(-0.2, 0.2), 0, 1)); L = borgo.leggera(); x = np.array([-1, -0.35, 0.35, 1.0]) * w if not L else np.array([-1, 1.0]) * w; y = np.array([0.045, 0.085, 0.085, 0.045]) if not L else np.array([0.07, 0.07]); z = np.array([0, 0.55, 0.9]) * lungo if not L else np.array([0, 0.95]) * lungo
    P = np.stack([np.stack([x * (1 + 0.05 * j), y * (1 - 0.18 * j) - 0.03 * j * j, np.full(len(x), q) + (rng.uniform(-0.06, 0.06, len(x)) * lungo if j == len(z) - 1 else 0)], 1) for j, q in enumerate(z)]); es = [borgo._griglia(P, P[:, :, [0, 2]] + s * 3, m=m, a=a, b=0.1, k=np.repeat(np.array([0.55, 0.95, 1.0] if not L else [0.6, 1.0])[:, None], len(x), 1), s=s).orienta(V(0, 1, 0))]
    if not L:                                                                                                                                                      # i ciuffi in punta
        for j in range(5):
            c = -w + largo * (j + 0.5) / 5; q = rng.uniform(0.10, 0.22) * lungo; e = lungo * 0.90; y1 = -0.02; p = np.array([(c - w * 0.22, y1 + 0.03, e - 0.02), (c + w * 0.22, y1 + 0.03, e - 0.02), (c + rng.uniform(-0.04, 0.04), y1 - 0.03, e + q)]); es.append(Pezzo(p, [(0, 1, 2)], p[:, [0, 2]] + s * 3, m=m, a=a, b=0.5, s=s, g=1).orienta(V(0, 1, 0)))
        p = np.array([(-w, 0.0, lungo * 0.55), (w, 0.0, lungo * 0.55), (w, -0.05, lungo * 0.98), (-w, -0.05, lungo * 0.98)]); es.append(Pezzo(p, [(0, 1, 2), (0, 2, 3)], p[:, [0, 2]], m=m, a=1.0, k=0.35, s=s, g=2).orienta(V(0, -1, 0)))
    return unisci(es)


def paglia(S, us, vs, larga, lunga, seme, fuori, a=0.35, inclina=0.10, salta=None):
    rng = np.random.default_rng(seme + 21001); es = []
    for j, v in enumerate(vs):
        for i, u in enumerate(us(v) if callable(us) else us):
            u_ = u + (0.5 if j % 2 else 0.0) * larga + rng.uniform(-0.03, 0.03)
            if salta is not None and salta(u_, v): continue
            es.append(posa_su(ciocca(lunga * rng.uniform(0.90, 1.12), larga * rng.uniform(1.0, 1.14), seme * 1000 + j * 60 + i, a=a), S, u_, v, rng.uniform(-5, 5), 0.02, inclina, fuori))
    return es


def tratto_ombra():
    """Un tratto di mura che si vede solo come ombra: le stesse canne, a quattro facce e un filo più sottili (così non si fanno ombra da sole). Duecento triangoli, una forma per tutto il giro: in terra
    nessuno conta le canne, e le ombre di cinquanta tratti diventano un disegno."""
    es = []; rng = np.random.default_rng(274); p = TRATTO / 8; g = np.arange(5) * np.pi / 2
    for z, alte, larghe, sfalsa in ((0.0, (5.10, 6.40), (0.165, 0.200), 0.5), (-0.41, (4.2, 5.4), (0.130, 0.165), 1.0)):
        for i in range(8):
            x = -TRATTO / 2 + p * (i + sfalsa); r = rng.uniform(*larghe); h = rng.uniform(*alte); es.append(borgo._griglia(_sulle_mura(np.array([[(x + q * np.cos(w), y, z + q * np.sin(w)) for w in g] for q, y in ((r, -0.1), (r, h), (0.001, h + 0.16))]).reshape(-1, 3)).reshape(3, 5, 3), m=CANNA))
    for y in (1.42, 3.62): es.append(borgo._griglia(_sulle_mura(np.array([[(x, y + 0.07 * np.cos(w), -0.63 + 0.07 * np.sin(w)) for w in g] for x in (-TRATTO / 2, TRATTO / 2)]).reshape(-1, 3)).reshape(2, 5, 3), m=CANNA))
    p_ = unisci(es); return p_.p, p_.n, np.stack([p_.k * np.ones(len(p_.p)), p_.a * np.ones(len(p_.p)), p_.b * np.ones(len(p_.p)), p_.m * np.ones(len(p_.p)) / 15.0], 1), p_.f, p_.uv, np.zeros((len(p_.p), 2))


def torre():
    """Il capanno dei cacciatori: quattro canne inclinate a cavallo delle mura, la pedana sopra le punte, il tetto di foglie con le canne che s'incrociano in cima come due orecchie. Si sale per una
    scala di corda dalla parte del villaggio; al riparo ci sono l'arco, la faretra, il corno per chiamare e un lume."""
    M = Mucchio(); rng = np.random.default_rng(71); L = borgo.leggera(); alto = 6.95
    gamba = lambda y: (1.62 - 0.062 * y, 1.48 - 0.058 * y)
    for sx in (-1, 1):
        for sz in (-1, 1): a_, b_ = gamba(-0.2), gamba(9.15); M += canna([(sx * a_[0], -0.2, sz * a_[1]), (sx * b_[0], 9.15, sz * b_[1])], (0.150, 0.115), 10 + sx + 3 * sz, di(SECCA, rng), 0.50, 8, ("niente", "niente"), nero=lambda q: np.clip(0.5 + (0.30 - np.abs(q[:, 1] - 4.7 - 0.5 * q[:, 0])) * 2, 0, 1))
    for y, r in ((3.35, 0.070), (alto - 0.16, 0.095)):                                                                                                                  # i traversi
        for s_ in (-1, 1):
            g = gamba(y); M += canna([(-g[0] - 0.42, y, s_ * (g[1] + 0.12)), (g[0] + 0.42, y + 0.03, s_ * (g[1] + 0.12))], r, 30 + int(y) + s_, di(SECCA, rng), 0.42, 7, ("taglio", "taglio")); M += canna([(s_ * (g[0] + 0.02), y + 0.15, -g[1] - 0.42), (s_ * (g[0] + 0.02), y + 0.17, g[1] + 0.42)], r, 40 + int(y) + s_, di(GIALLA if y < 4 else SECCA, rng), 0.42, 7, ("taglio", "taglio"))
            if not L:
                for t in (-1, 1): q = np.linspace(0, 4 * np.pi, 15); M += corda(np.stack([t * g[0] + 0.185 * np.cos(q), y + 0.06 + 0.10 * np.cos(q + 0.8), s_ * (g[1] + 0.02) + 0.20 * np.sin(q)], 1), 0.016, 5 + t, 4, 0.2, PAGLIA, 0.7)
    for s_ in (-1, 1):                                                                                                                                              # le croci
        g0, g1 = gamba(0.9), gamba(3.2); M += canna([(-g0[0], 0.9, s_ * (g0[1] + 0.13)), (g1[0], 3.2, s_ * (g1[1] + 0.13))], 0.045, 50 + s_, di(GRIGIA, rng), 0.4, 6, ("taglio", "taglio")); g0, g1 = gamba(3.6), gamba(6.6); M += canna([(s_ * (g0[0] + 0.12), 3.6, -g0[1]), (s_ * (g1[0] + 0.12), 6.6, g1[1])], 0.045, 52 + s_, di(SECCA, rng), 0.4, 6, ("taglio", "taglio"))
    M.conta("gambe")
    for i in range(13 if not L else 3):                                                                                                                                # la pedana
        n_ = 13 if not L else 3; x = -1.50 + 3.0 * (i + 0.5) / n_; M += asse((1.46 / n_, 0.026, 1.52 + rng.uniform(-0.06, 0.08)), 100 + i, 0.010, 0.012, TAVOLA, rng.uniform(0.1, 0.65)).posa((x, alto + 0.10 + rng.uniform(-0.01, 0.01), 0), (rng.uniform(-0.6, 0.6), 0, rng.uniform(-1.0, 1.0)))
    for s_ in (-1, 1):                                                                                                                                              # il parapetto: canne dritte e una stuoia tesa davanti
        for z_ in ((-1.36, 1.36) if s_ > 0 else (-1.36, 1.36)): pass
        M += canna([(-1.52, alto + 1.02, s_ * 1.38), (1.52, alto + 1.05, s_ * 1.38)], 0.050, 120 + s_, di(SECCA, rng), 0.4, 6, ("taglio", "taglio")); M += canna([(s_ * 1.44, alto + 1.10, -1.52), (s_ * 1.44, alto + 1.12, 1.52)], 0.050, 123 + s_, di(SECCA, rng), 0.4, 6, ("taglio", "taglio"))
        if not L:
            for i in range(9):
                t = -1.32 + 0.33 * i
                if s_ > 0 or abs(t) > 0.55: M += canna([(t, alto + 0.12, s_ * 1.38), (t + rng.uniform(-0.03, 0.03), alto + rng.uniform(1.06, 1.16), s_ * 1.38)], 0.036, 130 + i + s_, di(SECCA if rng.random() < 0.7 else GRIGIA, rng), 0.32, 5, ("niente", "taglio"))
                M += canna([(s_ * 1.44, alto + 0.12, t), (s_ * 1.44, alto + rng.uniform(1.12, 1.22), t + rng.uniform(-0.03, 0.03))], 0.036, 150 + i + s_, di(SECCA if rng.random() < 0.7 else GRIGIA, rng), 0.32, 5, ("niente", "taglio"))
    S = Pennellate(pennello((-0.95, 0.80), (0.35, 0.05), 0.12, 0.15) + pennello((0.05, 0.82), (1.0, 0.15), 0.12, 0.15) + pennello((-1.05, 0.30), (-0.45, 0.02), 0.07, 0.1)); u = np.linspace(-1.12, 1.12, 9 if not L else 3); v = np.linspace(0.86, 0.0, 5 if not L else 2)
    M += tela([[(x, alto + 0.20 + y + 0.02 * np.cos(x * 3), 1.455 + 0.02 * np.sin(x * 5 + y * 3)) for x in u] for y in v], [[(x, y) for x in u] for y in v], S, 7, vento=False, fuori=(0, 0, 1)); M.conta("pedana")
    falda = lambda u, v: (lambda g, r: np.stack([r * np.sign(np.sin(g)) * np.abs(np.sin(g)) ** 0.62, 10.55 - 0.16 * v - 0.42 * v ** 1.25 , r * np.sign(np.cos(g)) * np.abs(np.cos(g)) ** 0.62], -1))(np.asarray(u, float) / 1.6, np.maximum(np.asarray(v, float), 0.02) * 0.80)                                              # il tetto: quattro falde stondate
    if True:
        for j, v0 in enumerate((1.60, 1.12, 0.64, 0.18) if not L else (1.35, 0.45)):
            giro_ = 2 * np.pi * 1.6; lunga = 0.92 if not L else 1.30; fine = 0.80 * (v0 + lunga * 0.8); nn = (22, 18, 13, 8)[j] if not L else (11, 7)[j]; larga = 2 * np.pi * fine / nn * (1.12 if not L else 1.25)
            for i in range(nn): M += posa_su(ciocca(lunga * rng.uniform(0.92, 1.12), larga, 3000 + j * 60 + i, a=0.30 + 0.14 * (j % 2)), falda, giro_ * (i + 0.5 * (j % 2) + rng.uniform(-0.1, 0.1)) / nn, v0, rng.uniform(-4, 4), 0.02, 0.10, (None, 0, 7.5, 0))
    g_ = np.linspace(0, 2 * np.pi * 1.6, 25 if not L else 9); G = np.stack([falda(g_, np.full(len(g_), v_)) - V(0, 0.05, 0) for v_ in ((2.42, 1.7, 0.9, 0.05) if not L else (2.4, 0.05))]); M += borgo._griglia(G, np.stack([np.repeat(g_[None], len(G), 0), np.repeat(np.arange(len(G))[:, None] * 0.6 + 12, len(g_), 1)], -1), m=PAGLIA, a=0.95, k=0.62, s=0.5, g=8).orienta(lambda m_: V(0, 8.0, 0) - m_)
    for i in range(8 if not L else 0): q = falda(2 * np.pi * 1.6 * (i + 0.5) / 8, np.array([0.25, 1.2, 2.45])) - V(0, 0.10, 0); M += canna([tuple(x) for x in q], 0.034, 190 + i, di(SECCA, rng), 0.35, 5, ("niente", "taglio"))
    M += tornito([(0.30, -0.16), (0.20, 0.02), (0.09, 0.16), (0.075, 0.30), (0.13, 0.42), (0.001, 0.44)], 10, 5, PAGLIA, 0.25, onda=lambda g, y: 0.016 * np.sin(g * 7)).posa((0, 10.42, 0))
    for s_ in (-1, 1): M += canna([(s_ * 0.42, 9.75, 0.0), (-s_ * 0.40, 11.15, 0.02 * s_)], (0.060, 0.045), 200 + s_, di(SECCA, rng), 0.35, 7, ("taglio", "taglio"), (-s_, 0, 0), 45)
    q = np.linspace(0, 6 * np.pi, 22); M += corda(np.stack([0.12 * np.cos(q), 10.42 + 0.014 * q, 0.12 * np.sin(q)], 1), 0.020, 8, 4, 0.2, PAGLIA, 0.7) if not L else vuoto()
    M.conta("tetto")
    for z_ in (-0.24, 0.24): M += corda([(1.0 * 0 + z_, alto + 0.02, -1.72), (z_, 4.0, -1.80), (z_ * 1.05, 0.35, -1.74)], 0.016, 210 + int(z_ * 10), 4, 0.5, PAGLIA, 0.4)                                             # la scala di corda
    for i in range(21 if not L else 0): y = 0.55 + i * 0.305; M += canna([(-0.30, y + rng.uniform(-0.03, 0.03), -1.78), (0.30, y + rng.uniform(-0.03, 0.03), -1.78)], 0.022, 220 + i, di(SECCA, rng), 0.3, 5, ("taglio", "taglio"))
    if not L:
        q = np.linspace(0, 1, 9); M += tronco(np.stack([-1.12 + 0.16 * np.sin(q * 3.14), alto + 0.35 + 1.55 * q, np.full(9, -1.16)], 1), 0.010 + 0.014 * np.sin(q * np.pi), 9, 5, 0.2, 0.0, ("punta", "punta"), 0.0, TAVOLA); M += corda([(-1.12, alto + 0.36, -1.16), (-1.12, alto + 1.89, -1.16)], 0.004, 9, 3, 1.0, PAGLIA, 0.0)                                  # l'arco
        M += tornito([(0.055, 0), (0.075, 0.03), (0.085, 0.50), (0.075, 0.50), (0.05, 0.10)], 8, 6, CUOIO, 0.3).posa((1.12, alto + 0.55, -1.12), (0, 0, 14))
        for i in range(6): x = 1.05 + 0.025 * (i % 3); M += tronco([(x, alto + 0.7, -1.13 + 0.02 * (i // 3)), (x - 0.17 + 0.01 * i, alto + 1.32 + 0.03 * (i % 2), -1.13 + 0.03 * (i // 3))], [0.006, 0.006], i, 3, 0.9, 0.0, ("niente", "niente"), 0.0, TAVOLA)
        c, r = curva([V(0.98, alto + 1.62, 1.30), V(1.10, alto + 1.34, 1.52), V(1.02, alto + 1.05, 1.80), V(0.78, alto + 0.92, 2.02)], [0.020, 0.045, 0.075, 0.125], 4); M += tronco(c, r, 11, 9, 0.12, 0.0, ("niente", "niente"), 0.0, PIETRA).copia(a=0.10); M += tronco([c[-1], np.array(c[-1]) - (np.array(c[-1]) - np.array(c[-3])) * 1.2], [0.112, 0.03], 12, 9, 0.5, 0.0, ("niente", "niente"), 0.0, CARBONE); M += corda([(1.0, alto + 1.95, 1.30), (0.96, alto + 1.60, 1.36), (1.06, alto + 1.10, 1.74), (1.02, alto + 1.95, 1.30)], 0.008, 12, 3, 0.3, CUOIO, 0.6)          # il corno
        M += lume_occhio((0, alto + 1.55, 0.35), 0.22, 14, appeso=0.45); M += gatto_paglia((0.5, alto + 0.13, -0.4), rng)
    M.lume((0, alto + 1.35, 0.1), 4.2, 1.1, 0.14); M.conta("roba"); annota("lumi", "tigre_torre", (0, alto + 1.4, 0.2)); return M.finisci(0.09, parla="tigre_torre", togli="terra")


def cuscino(raggi, seme, m=STOFFA, a=0.0):
    """Un cuscino, un sacchetto: una palla schiacciata e un po' storta, col mezzo nell'origine."""
    t = np.linspace(-np.pi / 2, np.pi / 2, 8); return tornito([(max(np.cos(q), 0.002) ** 0.75, np.sin(q)) for q in t], 14, seme, m, a, 0.05).posa((0, 0, 0), (0, 0, 0), raggi)


def gatto_paglia(dove, rng):
    """Una stuoia arrotolata, un cuscino: chi sta di guardia la notte dorme a turno."""
    q = np.linspace(0, 5 * np.pi, 34); r = 0.025 + 0.0072 * q; P = np.stack([np.stack([np.full(34, x), 0.14 + r * np.sin(q), r * np.cos(q)], 1) for x in (-0.36, 0.36)]); p = telo(P, 5, 0.006, PAGLIA, 0.3); return unisci([p.posa(dove, (0, 25, 0)), cuscino((0.22, 0.09, 0.16), 8).posa(V(*dove) + V(-0.55, 0.09, 0.25), (0, 30, 0))])


# ------------------------------------------------------------------ le tele dipinte
def tela(P, uv, S=None, seme=0, vento=True, fuori=(0, 0, 1), da=0.0, a=0.0, spesso=0.012):
    """Una tela bianca dipinta d'inchiostro: la griglia dei punti, i loro metri (u, v) e le pennellate. `vento`: si muove (la prima riga è legata). Senza `S` è di un colore solo (`a`)."""
    P, uv = np.asarray(P, float), np.asarray(uv, float); p = telo(P, seme, spesso, STOFFA, a, None, 1.0)
    if vento: p = al_vento(p, da)
    if S is not None:
        q = P.reshape(-1, 3); chi = np.array([int(np.argmin(((q - x) ** 2).sum(1))) for x in p.p]); w = uv.reshape(-1, 2)[chi]; p.uv = p.uv.copy(); p.uv[:, 0] = 20.0 + np.clip(w[:, 0], -4, 4); p.a = S(w[:, 0], w[:, 1])
    return p


def bandiera():
    """Una bandiera stretta e lunga, bianca, con le pennellate della tigre, appesa a una canna che si piega dal peso. In fondo finisce in due code."""
    M = Mucchio(); rng = np.random.default_rng(81); L = borgo.leggera(); c, r = curva([V(0, -0.2, 0), V(0, 2.4, -0.02), V(0, 4.6, 0.0), V(0, 5.9, 0.28), V(0, 6.25, 0.85), V(0, 6.12, 1.35)], [0.062, 0.056, 0.046, 0.034, 0.022, 0.010], 4); M += canna([tuple(x) for x in np.array(c)[::2]], (0.062, 0.016), 3, di(VIVA, rng), 0.42, 8, ("niente", "niente")) if not L else tronco([(0, -0.2, 0), (0, 4.6, 0.0), (0, 6.1, 0.85)], [0.07, 0.05, 0.03], 3, 4, 3.0, 0.0, ("niente", "niente"), 0.0, CANNA).copia(s=0.1)
    M += canna([(-0.40, 6.02, 0.75), (0.40, 6.02, 0.75)], 0.018, 5, di(SECCA, rng), 0.2, 5, ("taglio", "taglio")); M += corda([(-0.30, 6.03, 0.75), (0, 6.25, 0.84), (0.30, 6.03, 0.75)], 0.008, 4, 3)
    S = Pennellate(pennello((-0.36, 3.55), (0.30, 2.85), 0.085, 0.16) + pennello((0.36, 3.05), (-0.22, 2.25), 0.10, -0.14) + pennello((-0.36, 2.45), (0.30, 1.75), 0.10, 0.15) + pennello((0.36, 1.90), (-0.22, 1.15), 0.10, -0.15) + pennello((-0.36, 1.30), (0.22, 0.70), 0.085, 0.15))
    nv = 17 if not L else 6; u = np.linspace(-0.33, 0.33, 5 if not L else 2); v = np.linspace(3.80, 0.0, nv); taglio = lambda x, y: y - 0.55 * np.clip(1 - y / 0.6, 0, 1) * (1 - np.abs(x) / 0.33); P = [[(x * (1 + 0.03 * np.sin(y * 3)), 2.20 + taglio(x, y) * 1.0 + (0.55 * np.clip(1 - y / 0.6, 0, 1) * (1 - abs(x) / 0.33)) * 1.9, 0.75 + 0.05 * np.sin(y * 2.2) + 0.02 * np.sin(x * 8 + y)) for x in u] for y in v]
    M += tela(P, [[(x, y) for x in u] for y in v], S, 9, True, (0, 0, 1)); g = np.linspace(-0.33, 0.33, 4)
    for i in range(5 if not L else 0): q = rng.uniform(0.12, 0.22); M += masso((0.22 * np.cos(i * 1.26), q * 0.3, 0.22 * np.sin(i * 1.26)), q, 90 + i, rng.uniform(0.6, 0.95), liv=1)
    M += rametti(lambda i, r_: ((0, 6.12, 1.35), (0, 6.2, 0.7), (0, 5.2, 0.08))[i % 3], (0, 0, 0.2), 7, 3, (0.35, 0.6), "tigre_bandiera"); return M.finisci(0.06, parla="tigre_bandiera", togli="terra")


# ------------------------------------------------------------------ le porte di lato: due artigli incrociati
def _dito(p):
    """Il dito da cui esce l'artiglio: tondo, basso, di calce a strisce, con la piega della pelle attorno all'unghia."""
    x, y, z = p.T; d = ellissoide(p, (8.55, 0.95, 0.15), (1.42, 1.62, 1.55)); d = fondi(d, ellissoide(p, (9.75, 1.0, -0.35), (1.35, 1.55, 1.25)), 0.5); d = fondi(d, ellissoide(p, (8.35, 0.35, 1.15), (0.95, 0.75, 0.95)), 0.35); d = togli(d, ellissoide(p, (8.10, 2.55, 0.25), (0.92, 1.15, 0.95)), 0.22); d = np.maximum(d, -0.5 - y) + 0.02 * (rumore(p, 1.6, 7) - 0.5)
    S = _SEGNI_DITO.dentro(x + 0.35 * z, y); return d, {"m": np.full(len(p), CALCE), "a": np.clip(0.5 + S / (2 * NERO), 0, 1)}


_SEGNI_DITO = Pennellate(pennello((10.6, 2.35), (8.75, 1.15), 0.20, 0.12) + pennello((10.7, 1.25), (9.05, 0.35), 0.19, 0.12) + pennello((7.6, 0.1), (8.3, 0.95), 0.13, 0.12) + pennello((9.7, 2.8), (8.9, 2.15), 0.13, 0.1))


def porta_lato():
    """Due artigli di ferro alti nove metri che s'incrociano sopra la strada: ognuno esce da un dito di calce a strisce; dove si toccano li tiene una legatura di corda, e lì pende un occhio."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(97); dito = scolpito(_dito, (6.7, -0.55, -2.0), (11.2, 3.0, 2.4), 0.13 if not L else 0.28, 2600 if not L else 260, luce=(0.08, 0.25, 0.6), seme=21)
    for v in (-1, 1):
        q = dito if v > 0 else al_specchio(dito); M += q; z = 0.34 * v; P = [(v * 8.10, 0.9, 0.22), (v * 8.42, 2.9, 0.30), (v * 7.75, 5.3, 0.30 + z * 0.3), (v * 5.55, 7.45, 0.25 + z * 0.7), (v * 2.55, 8.70, 0.2 + z), (-v * 0.75, 8.62, 0.2 + z), (-v * 2.85, 7.55, 0.2 + z * 0.9)]
        M += zanna(P, 0.84, 61 + v, 0.35, 16, 30, 1.18, m=FERRO, solchi=0.045)
        for i, h in enumerate((0.13, 0.30, 0.47) if not L else ()):                                                                                                 # le fasce ribadite che tengono insieme le piastre
            t = Tubo(P, [1.0] * 7, 6); c, d, _ = t.punto(h); r = 0.84 * ((1 - h) ** 0.62 * (0.86 + 0.14 * np.cos(h * 3.0)) + 0.035) * 1.07; an = np.linspace(0, 2 * np.pi, 17); j = int(np.clip(np.searchsorted(t.s, h * t.s[-1]) - 1, 0, len(t.t) - 1)); X = t.x[j]; Y = np.cross(d, X); G = np.stack([c + d * w + r * (np.cos(an)[:, None] * X * 1.18 + np.sin(an)[:, None] * Y / 1.18) * (1.0 if abs(w) < 0.12 else 0.94) for w in (-0.13, -0.11, 0.11, 0.13)]); M += borgo._griglia(G, np.stack([np.repeat((an * r)[None], 4, 0), np.repeat(np.array([0, 0.02, 0.22, 0.24])[:, None], 17, 1)], -1), True, m=FERRO, a=0.75, b=0.5, s=0.3 + 0.1 * i).orienta(lambda m_, c=c: m_ - c)
        for i in range(8 if not L else 4): g = i * 0.8; q_ = rng.uniform(0.26, 0.5); M += masso((v * (8.95 + 1.45 * np.cos(g)), q_ * 0.25, 0.25 + 1.65 * np.sin(g)), (q_ * 1.2, q_ * 0.8, q_), 460 + i + 20 * v, rng.uniform(0.7, 1.0), liv=2 if q_ > 0.4 else 1)
    M.conta("artigli")
    if not L:
        g = np.linspace(0, 10 * np.pi, 66); M += corda(np.stack([0.30 * np.cos(g * 0.2) * 0 + (g / g[-1] - 0.5) * 0.9 + 0.35 * np.cos(g) * 0, 8.72 + 0.60 * np.cos(g), 0.2 + 0.80 * np.sin(g)], 1), 0.055, 4, 5, 0.25, PAGLIA, 0.6)
    M += tronco([(0, 8.25, 0.2), (0, 7.15, 0.2)], [0.03, 0.03], 3, 5, 0.6, 0.0, ("niente", "niente"), 0.0, FERRO); M += lume_occhio((0, 6.42, 0.2), 0.62, 6, orecchie=True)
    for v in (-1, 1):
        S = Pennellate(sum((pennello((-0.3 * v * (-1) ** i, 2.6 - 0.62 * i), (0.22 * v * (-1) ** i, 2.0 - 0.62 * i), 0.08, 0.15 * v * (-1) ** i) for i in range(4)), [])); u = np.linspace(-0.25, 0.25, 4 if not L else 2); w = np.linspace(2.7, 0.0, 12 if not L else 4); M += tela([[(v * 1.35 + x, 5.35 + y - 0.3 * (1 - abs(x) / 0.25) * (y < 0.05) * -1, 0.25 + 0.3 * v + 0.04 * np.sin(y * 3)) for x in u] for y in w], [[(x, y) for x in u] for y in w], S, 12 + v)
    M.lume((0, 6.42, 0.75), 6.0, 0.8, 0.2); M.lume((0, 6.42, -0.45), 5.0, 0.45, 0.2); M.conta("lume e tele"); annota("lumi", "tigre_porta_lato", (0, 6.42, 0.2)); return M.finisci(0.15, parla="tigre_porta_lato", togli="terra", lungo=10.0)


# ------------------------------------------------------------------ le case: tigri accovacciate
from borgo import Giro  # noqa: E402
import villaggio_fenice as fen  # noqa: E402  (gli oggetti di casa che vanno bene dappertutto: ceste, giare, ciabatte, il gatto)

MURI = Giro(4.35, 2.85, 0.60)                            # il giro dei muri: `u` sono i metri dal mezzo della facciata verso +x


def _spina(z):
    """Quant'è alta la schiena: le spalle verso la facciata, un avvallamento, i fianchi."""
    z = np.asarray(z, float); return 4.30 + 0.52 * np.exp(-((z - 1.75) / 1.45) ** 2) + 0.34 * np.exp(-((z + 2.35) / 1.55) ** 2) - 0.16 * np.clip(z - 3.3, 0, None)


_FI, _LARGO, _GRONDA = 1.25, 5.45, 2.52


def _schiena(z, v, alza=0.0):
    """Il tetto: v = metri giù dalla spina, col segno del lato. In alto è quasi piano, ai fianchi scende ripido: una schiena."""
    z, v = np.broadcast_arrays(np.asarray(z, float), np.asarray(v, float)); fi = np.clip(np.abs(v) / 6.05, 0, 1.12) * _FI; c = _spina(z); return np.stack([np.sign(v) * (_LARGO + alza) * np.sin(fi) / np.sin(_FI), c - (c - _GRONDA) * (1 - np.cos(fi)) / (1 - np.cos(_FI)) + alza, z], -1)


def _sotto_tetto(x, z):
    """Quanto è alto il tetto sopra un punto."""
    fi = np.arcsin(np.clip(np.abs(x) / _LARGO * np.sin(_FI), 0, 0.999)); c = _spina(z); return c - (c - _GRONDA) * (1 - np.cos(fi)) / (1 - np.cos(_FI))


def _zampa(p):
    """Una zampa davanti, dal gomito in giù: la base nell'origine, guarda +z."""
    x, y, z = p.T; d = catena(p, [(0, 2.75, -0.62), (0, 1.95, -0.10), (0, 0.75, -0.02), (0, 0.45, 0.04)], [0.44, 0.40, 0.31, 0.33], 0.05); d = fondi(d, ellissoide(p, (0, 0.24, 0.20), (0.49, 0.26, 0.56)), 0.16)
    for i in range(4): u = -0.345 + 0.23 * i; d = fondi(d, ellissoide(p, (u, 0.17, 0.62 - 0.35 * u * u), (0.128, 0.150, 0.235)), 0.035)
    d = np.maximum(d, -0.10 - y) + 0.018 * (rumore(p, 1.7, 9) - 0.5); s = _SEGNI_ZAMPA.dentro(np.arctan2(x, z + 0.0) * 0.36, y); su = y > 0.92 + 0.05 * np.sin(np.arctan2(x, z) * 3)
    return d, {"m": np.where(su, CALCE, PIETRA), "a": np.where(su, np.clip(0.5 + s / (2 * NERO), 0, 1), 0.04)}


_SEGNI_ZAMPA = Pennellate(pennello((-0.62, 2.72), (0.50, 2.42), 0.12, 0.12) + pennello((0.70, 2.25), (-0.42, 1.92), 0.12, -0.12) + pennello((-0.62, 1.72), (0.42, 1.42), 0.10, 0.12) + pennello((0.62, 1.30), (-0.20, 1.10), 0.075, -0.1) + pennello((-1.1, 2.5), (-1.1, 1.6), 0.07, 0.1))


def zampa(dove, gradi, seme):
    M = [scolpito(_zampa, (-0.75, -0.15, -1.15), (0.75, 3.3, 1.05), 0.055 if not borgo.leggera() else 0.16, 1700 if not borgo.leggera() else 110, luce=(0.05, 0.15, 0.4), seme=31)]
    for i in range(4 if not borgo.leggera() else 0): u = -0.345 + 0.23 * i; z = 0.80 - 0.35 * u * u; M.append(zanna([(u, 0.20, z - 0.06), (u, 0.20, z + 0.08), (u, 0.07, z + 0.20), (u, -0.05, z + 0.24)], 0.060, seme + i, 0.35, 6, 7, m=FERRO, solchi=0.0))
    return unisci(M).posa(dove, (0, gradi, 0))


def _muro_segni(seme):
    """Le strisce che girano attorno alla casa: davanti sono una faccia (guance e fronte), sui fianchi e dietro scendono dalla schiena, a coppie, e passano i canti."""
    L = MURI.L; rng = np.random.default_rng(seme + 22001); q = []
    for b in (-1, 1):
        q += pennello((b * 5.9, 1.95), (b * 2.55, 1.36), 0.22, 0.09 * b) + pennello((b * 5.8, 1.12), (b * 2.05, 0.74), 0.21, 0.08 * b) + pennello((b * 5.4, 0.36), (b * 3.5, 0.40), 0.13, 0.06 * b)
        q += pennello((b * 0.22, 4.9), (b * 1.75, 3.52), 0.23, -0.15 * b, (0.45, (b * 0.50, 3.62))) + pennello((b * 1.55, 4.8), (b * 3.25, 3.30), 0.22, -0.13 * b) + pennello((b * 0.98, 2.05), (b * 1.28, 0.62), 0.13, 0.10 * b, posa=0.8) + pennello((b * 4.6, 3.4), (b * 3.85, 2.85), 0.15, 0.1 * b)
    u = 6.3; k = 0
    while u < L - 6.2:
        if k % 3 == 2: q += pennello((u, 0.15), (u + rng.uniform(0.3, 0.8), rng.uniform(1.5, 2.0)), 0.20, 0.1)
        else: q += pennello((u, 4.3), (u + rng.uniform(0.35, 1.0), rng.uniform(0.8, 1.5)), rng.uniform(0.23, 0.30), rng.choice((-1, 1)) * 0.10, (rng.uniform(0.35, 0.5), (u + rng.uniform(-0.55, -0.25), rng.uniform(1.6, 2.2))) if rng.random() < 0.6 else None)
        u += rng.uniform(1.10, 1.45); k += 1
    return Pennellate(q)


def muri(S, vuoti=(), seme=0):
    """Il muro di calce tutto attorno, un po' panciuto in basso, alto fino al tetto; `vuoti`: rettangoli (u0, u1, y1) dove c'è una porta."""
    L = MURI.L; l = borgo.leggera(); us = np.linspace(-L / 2, L / 2, 155 if not l else 76); ys = np.linspace(0, 1, 15 if not l else 9)
    for a, b, _ in vuoti: us = np.sort(np.concatenate([us[(np.abs(us - a) > 0.05) & (np.abs(us - b) > 0.05)], [a, b]]))
    x, z, nx, nz = MURI(us); alto = _sotto_tetto(x, z) - 0.10; es = []
    for a, b in ((None, None),):
        Y = 0.12 + (alto[None] - 0.12) * ys[:, None]
        for u0, u1, y1 in vuoti:                                                                                                                                    # una riga di punti cade giusta sull'architrave
            q = (us >= u0 - 1e-6) & (us <= u1 + 1e-6); k = 7 if not l else 5; Y[:, q] = np.concatenate([np.linspace(0.12, y1, k), np.linspace(y1, 1, len(ys) - k + 1)[1:] * 0], 0)[:, None] if False else np.concatenate([np.repeat(np.linspace(0.12, y1, k)[:, None], q.sum(), 1), y1 + (alto[None, q] - y1) * np.linspace(0, 1, len(ys) - k + 1)[1:, None]], 0)
        U = np.repeat(us[None], len(ys), 0); gonfia = 0.10 * np.clip(1 - Y / 1.9, 0, 1) ** 2 + 0.030 * (rumore(np.stack([np.repeat(x[None], len(Y), 0).ravel(), Y.ravel(), np.repeat(z[None], len(Y), 0).ravel()], 1), 0.9, seme + 5).reshape(U.shape) - 0.5); P = np.stack([x[None] + nx[None] * gonfia, Y, z[None] + nz[None] * gonfia], -1); A = S(U, Y); A = np.maximum(A, S(U - L * np.sign(U), Y))
        p = borgo._griglia(P, np.stack([U + 2.5, Y + 12.0], -1), m=CALCE, a=A, s=0.35 + 0.1 * seme)
        if vuoti:
            m_ = p.p[p.f].mean(1); u, f = MURI.dove(m_[:, 0], m_[:, 2]); u = np.where(u > L / 2, u - L, u); via = np.zeros(len(p.f), bool)
            for u0, u1, y1 in vuoti: via |= (u > u0) & (u < u1) & (m_[:, 1] < y1)
            p.f = p.f[~via]
        es.append(p.orienta(lambda m_: m_ * V(1, 0, 1)))
    return es


def occhio_finestra(cx, cy, largo, alto, gradi, seme, chiuso=0.0, M=None, z=None, liscia=False):
    """Una finestra-occhio nella facciata: un taglio obliquo col telaio nero, la carta d'ambra, le stecche, e sopra la palpebra (mezze canne in fila) che le fa ombra. `chiuso`: quanto è calata la
    tenda di canne (0-1). Il numero a caso della carta decide quando ci passa dietro chi abita."""
    L = borgo.leggera(); z = MURI.hz + 0.04 if z is None else z; g = np.radians(gradi); R = np.array([[np.cos(g), -np.sin(g), 0], [np.sin(g), np.cos(g), 0], [0, 0, 1]]); o = V(cx, cy, z); su = lambda t: alto * np.sin(np.pi * t) ** 0.72 * (1 + 0.10 * (0.5 - t)); giu = lambda t: -alto * 0.80 * np.sin(np.pi * t) ** 0.85; es = []; n = 15 if not L else 9; t = np.linspace(0.0, 1.0, n); x = -largo + 2 * largo * t
    posto = lambda P: np.asarray(P, float) @ R.T + o
    G = np.stack([np.stack([x, giu(t) + (su(t) - giu(t)) * q, np.full(n, 0.035 + 0.02 * np.sin(np.pi * q))], 1) for q in ((0, 0.33, 0.66, 1) if not L else (0, 1))]); es.append(borgo._griglia(posto(G), G[:, :, :2], m=CARTA, a=0.0, s=(seme * 0.317) % 1.0, k=1.0, g=3).orienta(V(0, 0, 1)))
    c = np.concatenate([np.stack([x, su(t), np.full(n, 0.09)], 1), np.stack([x, giu(t), np.full(n, 0.09)], 1)[::-1][1:]]); c = np.concatenate([c, c[1:2]]); es.append(tronco(posto(c), np.full(len(c), 0.055), seme, 6 if not L else 4, 0.14 if not L else 0.30, 0.0, ("niente", "niente"), 0.0, TAVOLA, tondo=True).copia(a=1.0))
    if not L:
        for q in (0.2, 0.35, 0.5, 0.65, 0.8): es.append(tronco(posto([(-largo + 2 * largo * q, giu(q), 0.075), (-largo + 2 * largo * q + 0.02, su(q), 0.075)]), [0.013, 0.013], seme, 4, 1.0, 0.0, ("niente", "niente"), 0.0, TAVOLA).copia(a=0.9))
        tb = np.linspace(0.0, 1.0, 13); yb = np.array([su(np.clip(q, 0.03, 0.97)) for q in tb]); xb = -largo * 1.04 + 2.08 * largo * tb; lb = 0.16 + 0.10 * np.sin(np.pi * tb)
        for v_ in (-1, 1): es.append(borgo._griglia(posto(np.stack([np.stack([xb, yb + 0.055 + 0.012 * v_, np.full(13, -0.04)], 1), np.stack([xb, yb - 0.005 + 0.012 * v_, lb], 1)])), np.stack([np.repeat(xb[None], 2, 0), np.array([[0.0] * 13, [0.3] * 13])], -1), m=TAVOLA, a=1.0, s=0.3).orienta(V(0, v_, 0)))
        es.append(tronco(posto(np.stack([xb, yb - 0.005, lb], 1)), np.full(13, 0.030), seme, 5, 0.16, 0.0, ("niente", "niente"), 0.0, TAVOLA).copia(a=1.0))
        ti = np.linspace(0.02, 0.98, 14)                                                                                                                                 # la palpebra: tegole di mezza canna, scure, che scendono in avanti
        for i, q in enumerate(ti):
            y = su(np.clip(q, 0.02, 0.98)); xx = -largo * 1.06 + 2.12 * largo * q; a_ = np.linspace(0, np.pi, 4); lun = 0.17 + 0.10 * np.sin(np.pi * np.clip(q, 0, 1)); r = 2.12 * largo / 13 * 0.55; P = np.stack([np.stack([xx + r * np.cos(a_), y + 0.075 - 0.07 * w + r * 0.8 * np.sin(a_) + 0.0 * a_, np.full(4, 0.02 + lun * w)], 1) for w in (0, 1.0)]); es.append(borgo.griglia(posto(P), np.stack([np.repeat((a_ * r)[None], 2, 0), np.array([[0.3] * 4, [0.75] * 4])], -1), True, m=CANNA, a=0.98 if i % 3 else 0.05, b=0.2, s=di(SECCA, np.random.default_rng(seme * 40 + i)), k=np.array([[0.6] * 4, [1.0] * 4])).orienta(V(0, 1, 0.3)))
    if chiuso:
        nn = 7 if not L else 2
        for i in range(nn):                                                                                                                                         # la tenda di canne, calata per metà
            q = i / (nn - 1.0) * chiuso; y = alto * (0.92 - 1.72 * q); w = np.sqrt(max(1 - ((y / alto) if y > 0 else (-y / alto / 0.8)) ** 1.35, 0)) if abs(y) < alto else 0; w = largo * np.clip(1 - abs(y / alto) ** 1.5 * 0.85, 0.15, 1); es.append(tronco(posto([(-w, y, 0.10), (w, y, 0.10)]), [0.036 if not L else 0.10] * 2, seme + i, 5 if not L else 4, 1.0, 0.0, ("niente", "niente"), 0.0, CANNA).copia(s=di(SECCA, np.random.default_rng(seme * 41 + i))))
    if M is not None: M.lume(o + V(0, -0.05, 0.55), 3.2, 0.75 * (1 - 0.45 * chiuso), 0.35); M += es
    return es


def coda_camino(base, seme):
    """Il camino è la coda: di calce, ad anelli neri, sale curva da dietro la casa e in punta fuma. Rende i pezzi e il punto da cui esce il fumo."""
    b = V(*base); c, r = curva([b, b + V(0.02, 0.10, -0.62), b + V(0.10, 0.95, -1.42), b + V(0.42, 2.15, -1.62), b + V(0.82, 3.20, -1.05), b + V(0.70, 3.95, -0.35), b + V(0.28, 4.35, 0.05)], [0.33, 0.32, 0.29, 0.265, 0.24, 0.22, 0.20], 4 if not borgo.leggera() else 2); c = np.array(c); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); lati = 14 if not borgo.leggera() else 6; T = np.gradient(c, l, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; X = np.cross(T, V(0.9, 0.1, 0.3)); X /= np.linalg.norm(X, axis=1)[:, None]; Y = np.cross(T, X); g = np.linspace(0, 2 * np.pi, lati + 1)
    if not borgo.leggera():                                                                                                                                      # righe fitte, sennò gli anelli non si leggono
        q = np.linspace(0, l[-1], 44); C = np.stack([np.interp(q, l, c[:, j]) for j in range(3)], 1); X = np.stack([np.interp(q, l, X[:, j]) for j in range(3)], 1); Y = np.stack([np.interp(q, l, Y[:, j]) for j in range(3)], 1); r = np.interp(q, l, r); l = q; c = C
    r = np.asarray(r); P = c[:, None] + r[:, None, None] * (1 + 0.03 * np.sin(g * 3 + 1))[None, :, None] * (np.cos(g)[None, :, None] * X[:, None] + np.sin(g)[None, :, None] * Y[:, None]); w = l[-1] - l; f = (w + 0.06 * 0) % 0.86; d = np.where(w < 0.42, 0.42 - w, np.minimum(np.abs(f - 0.0), np.abs(0.86 - f)) * -1 + 0.20); A = np.clip(0.5 + (d[:, None] + 0.05 * np.sin(g * 2 + l[:, None])) / (2 * NERO), 0, 1)
    es = [borgo._griglia(P, np.stack([np.repeat((g * 0.25)[None], len(c), 0), np.repeat(l[:, None] + 12, lati + 1, 1)], -1), True, m=CALCE, a=A, s=0.4)]; es[0].orienta((es[0].p - np.repeat(c, lati + 1, 0))[es[0].f].mean(1)); t = c[-1] - c[-2]; t /= np.linalg.norm(t); es.append(tornito([(0.20, -0.02), (0.235, 0.0), (0.235, 0.07), (0.16, 0.07), (0.15, -0.25), (0.001, -0.25)], 12, seme, PIETRA, 0.5).posa(c[-1], verso(np.cross(X[-1], t), t))); return es, c[-1] + t * 0.15


def _naso_tetto(p):
    """Il naso come tettoia: visto di fronte è un triangolo morbido (largo in alto, a punta in basso), sporge come una mensola, ha due narici a virgola e il solco in mezzo."""
    x = np.abs(p[:, 0]); y, z = p[:, 1], p[:, 2]; n = np.array([0.62, -0.7846]); fianco = (x - 0.30) * n[0] + (y + 0.34) * n[1]; su = y - (0.30 - 0.16 * x * x); d = np.maximum(np.maximum(fianco, su), -y - 0.42); d = np.maximum(d, z - (0.62 - 0.34 * x * x - 0.30 * np.clip(y - 0.05, 0, 1) - 0.15 * np.clip(-y - 0.1, 0, 1))); d = np.maximum(d, -z - 0.2) - 0.07
    q = np.column_stack([x, y, z]); d = togli(d, catena(q, [(0.30, -0.20, 0.66), (0.50, -0.10, 0.60), (0.72, 0.045, 0.50)], [0.105, 0.120, 0.05], 0.03), 0.05); d = togli(d, capsula(q, V(0, -0.02, 0.70), V(0, -0.50, 0.58), 0.030, 0.045), 0.03); return d + 0.010 * (rumore(p, 3.0, 4) - 0.5), {"m": np.full(len(p), RAME), "a": np.clip(0.10 + 0.7 * (rumore(p, 2.4, 5) - 0.45), 0, 1)}


def naso_porta(dove, misura):
    """La tettoia sopra la porta: il naso, di rame scuro battuto."""
    return scolpito(_naso_tetto, (-1.25, -0.65, -0.3), (1.25, 0.5, 0.85), 0.050 if not borgo.leggera() else 0.16, 1100 if not borgo.leggera() else 90, luce=(0.04, 0.12, 0.3), seme=12).posa(dove, (0, 0, 0), misura)


def corna(dove, seme, apre=0.42):
    """Un palco di corna su una tavoletta: il trofeo sopra la porta di chi va a caccia."""
    es = [tornito([(0.001, 0), (0.15, 0.0), (0.16, 0.03), (0.13, 0.05), (0.001, 0.06)], 12, seme, TAVOLA, 0.7, schiaccia=(0.8, 1.2)).posa((0, 0, 0), (90, 0, 0))]
    for v in (-1, 1):
        P = [V(v * 0.05, 0.02, 0.07), V(v * 0.22, 0.16, 0.20), V(v * apre, 0.42, 0.22), V(v * (apre + 0.06), 0.74, 0.10), V(v * (apre - 0.06), 0.98, 0.04)]; es.append(tronco(P, [0.036, 0.032, 0.026, 0.018, 0.006], seme, 6, 0.09, 0.05, ("niente", "punta"), 0.0, PIETRA).copia(a=0.12))
        for q, d in ((1, (0.16, 0.20, 0.16)), (2, (0.26, 0.10, 0.14)), (3, (0.20, 0.14, 0.04))): es.append(tronco([P[q], P[q] + V(v * d[0] * 0.5, d[1], d[2] * 0.7), P[q] + V(v * d[0] * 0.7, d[1] * 1.9, d[2])], [0.022, 0.015, 0.004], seme + q, 5, 0.1, 0.0, ("niente", "punta"), 0.0, PIETRA).copia(a=0.12))
    return unisci(es).posa(dove)


def pelle_tesa(largo, alto, seme, strisce=True):
    """Una pelle tesa in un telaio di canne coi lacci: il telaio sta in piedi sull'origine, la pelle guarda +z."""
    rng = np.random.default_rng(seme + 23001); es = [canna([(v * largo / 2, -0.05, 0), (v * largo / 2 + 0.02, alto + 0.12, 0)], 0.034, seme + v, di(SECCA, rng), 0.32, 6, ("niente", "taglio")) for v in (-1, 1)] + [canna([(-largo / 2 - 0.12, y, 0.03), (largo / 2 + 0.12, y + 0.02, 0.03)], 0.030, seme + int(y * 9), di(SECCA, rng), 0.32, 6, ("taglio", "taglio")) for y in (0.14, alto)]; n = 20 if not borgo.leggera() else 8; g = np.linspace(0, 2 * np.pi, n, endpoint=False); f = 1 + 0.10 * np.sin(g * 4 + 0.6) + 0.05 * np.sin(g * 7 + seme); c = V(0, alto / 2 + 0.07, 0.02); q = [c]
    for k_ in (0.5, 1.0): q += [c + V(np.sign(np.cos(a)) * abs(np.cos(a)) ** 0.75 * largo * 0.40 * k_ * w, np.sign(np.sin(a)) * abs(np.sin(a)) ** 0.75 * alto * 0.40 * k_ * w, 0.025 * (1 - k_)) for a, w in zip(g, f)]
    q = np.array(q); fa = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [t for i in range(n) for t in ((1 + i, 1 + n + i, 1 + n + (i + 1) % n), (1 + i, 1 + n + (i + 1) % n, 1 + (i + 1) % n))]; S = Pennellate(sum((pennello((v * largo * 0.42, alto * h), (v * 0.06, alto * (h - 0.05)), 0.045, 0.1) for h in (0.3, 0.45, 0.6, 0.75) for v in (-1, 1)), [])); a = S(q[:, 0], q[:, 1]) if strisce else 0.3
    p = Pezzo(q, fa, np.column_stack([q[:, 0] + (0 if not strisce else 0), q[:, 1] + 12]), m=CALCE if strisce else CUOIO, a=a, b=0.1, s=rng.random()); d = p.copia(g=5); d.p = d.p - V(0, 0, 0.012); d.a = np.zeros(len(d.p)) + 0.35; d.m = np.full(len(d.p), CUOIO); es += [p.orienta(V(0, 0, 1)), d.orienta(V(0, 0, -1))]
    if not borgo.leggera():
        for i in range(0, n, 1): b = q[1 + n + i]; d_ = b - c; e = V(np.clip(c[0] + d_[0] * 1.9, -largo / 2, largo / 2), np.clip(c[1] + d_[1] * 1.9, 0.14, alto), 0.02); es.append(tronco([b, e], [0.005, 0.005], i, 3, 1.0, 0.0, ("niente", "niente"), 0.0, CUOIO))
    return unisci(es)


def fascio_canne(quante, alto, r, seme, apre=0.10, largo=0.32, s=None):
    """Un fascio di canne in piedi, da appoggiare: i piedi attorno all'origine, si appoggiano verso -z."""
    rng = np.random.default_rng(seme + 24001); es = []
    for i in range(quante): x = rng.uniform(-largo, largo); z = rng.uniform(0, 0.18); h = alto * rng.uniform(0.78, 1.08); es.append(canna([(x, 0.0, z), (x + rng.uniform(-apre, apre) * h * 0.4, h, z - 0.26 * h * rng.uniform(0.7, 1.0))], r * rng.uniform(0.75, 1.15), seme * 30 + i, di(s or (VIVA if rng.random() < 0.35 else GIALLA if rng.random() < 0.4 else SECCA), rng), 0.34, 6, ("taglio", "taglio"), (0, 0, 1), rng.uniform(0, 45)))
    return unisci(es)


def sedia(seme):
    """La sedia di canne della nonna, coi piedi curvi: dondola appena nella testa di chi guarda. Il cuscino è a strisce."""
    es = []; rng = np.random.default_rng(seme); K = lambda P, r=0.020: es.append(canna(P, r, seme * 9 + len(es), di(SECCA if len(es) % 3 else GIALLA, rng), 0.22, 6, ("taglio", "taglio")))
    for v in (-0.24, 0.24): K([(v, 0.07, 0.42), (v, 0.02, 0.10), (v, 0.03, -0.25), (v, 0.12, -0.50)]); K([(v, 0.03, 0.22), (v, 0.62, 0.22)]); K([(v, 0.03, -0.20), (v, 0.45, -0.22), (v, 1.02, -0.38)]); K([(v, 0.62, 0.30), (v, 0.60, -0.26)])
    for y, z in ((0.40, 0.22), (0.40, -0.21), (1.00, -0.375), (0.72, -0.30)): K([(-0.27, y, z), (0.27, y, z)], 0.018)
    for i in range(8): x = -0.21 + 0.06 * i; K([(x, 0.42, 0.24), (x, 0.41, -0.22)], 0.014); K([(x, 0.44, -0.225), (x, 0.99, -0.375)], 0.011) if i % 2 else None
    es.append(borgo.scolpito(lambda p: (np.maximum(ellissoide(p, (0, 0.47, 0.0), (0.27, 0.075, 0.26)), -9) + 0.01 * (rumore(p, 6, 2) - 0.5), {"m": np.full(len(p), STOFFA), "a": np.full(len(p), 0.5)}), (-0.32, 0.35, -0.32), (0.32, 0.6, 0.32), 0.035, 260, luce=(0.02, 0.05, 0.1), seme=3)); return unisci(es)


def tavolino(seme, alto=0.34, r=0.34):
    rng = np.random.default_rng(seme); return unisci([tornito([(0.001, alto - 0.03), (r * 0.98, alto - 0.03), (r, alto - 0.01), (r * 0.98, alto + 0.012), (0.001, alto + 0.015)], 18, seme, TAVOLA, 0.35)] + [canna([(r * 0.7 * np.cos(g), 0, r * 0.7 * np.sin(g)), (r * 0.62 * np.cos(g), alto - 0.02, r * 0.62 * np.sin(g))], 0.022, seme + i, di(SECCA, rng), 0.15, 6, ("taglio", "niente")) for i, g in enumerate(np.arange(4) * np.pi / 2 + 0.4)])


def teiera(seme, a=0.0):
    return minuta(unisci([tornito([(0.05, 0), (0.095, 0.03), (0.105, 0.075), (0.075, 0.125), (0.035, 0.135), (0.012, 0.150), (0.018, 0.165), (0.001, 0.172)], 14, seme, CALCE, a), tronco([(0.09, 0.055, 0), (0.145, 0.085, 0), (0.165, 0.135, 0)], [0.020, 0.013, 0.010], 1, 6, 0.1, 0.0, ("niente", "taglio"), 0.0, CALCE), tronco([(-0.08, 0.10, 0), (-0.10, 0.20, 0), (0.0, 0.245, 0), (0.09, 0.20, 0), (0.07, 0.10, 0)], [0.007] * 5, 2, 5, 0.1, 0.0, ("niente", "niente"), 0.0, CANNA)]))


def tazza(seme): return minuta(tornito([(0.022, 0), (0.030, 0.01), (0.042, 0.055), (0.036, 0.055), (0.024, 0.02), (0.001, 0.02)], 10, seme, CALCE, 0.0))


def vaso_pianta(seme, r=0.17, alto=0.26, quante=9, tipo=0):
    """Un vaso con una pianta: foglie larghe, o una canna nana."""
    rng = np.random.default_rng(seme + 25001); es = [tornito([(r * 0.62, 0), (r * 0.72, 0.02), (r, alto * 0.8), (r * 1.08, alto * 0.86), (r * 1.08, alto), (r * 0.9, alto), (r * 0.86, alto * 0.86), (0.001, alto * 0.86)], 14, seme, CALCE if tipo else ARDESIA, 0.0 if tipo else 0.5)]
    for i in range(quante if not borgo.leggera() else 3):
        g = i * 2.4; l = rng.uniform(0.22, 0.42); e = rng.uniform(0.5, 1.1); d = V(np.cos(g) * np.cos(e), np.sin(e), np.sin(g) * np.cos(e)); lato = np.cross(d, V(0, 1, 0)); lato /= np.linalg.norm(lato); t = np.linspace(0, 1, 5); w = l * 0.15 * np.sin(np.pi * np.clip(t * 0.93 + 0.05, 0, 1)); C = V(0, alto * 0.86, 0) + d * l * t[:, None] - V(0, 1, 0) * (l * 0.45 * t[:, None] ** 2); G = np.stack([C - lato * w[:, None], C + V(0, 0.008, 0), C + lato * w[:, None]], 1); es.append(borgo._griglia(G, np.stack([np.tile([-0.14, 0, 0.14], (5, 1)), np.repeat(t[:, None], 3, 1)], -1), True, m=FOGLIA, a=0.25 + 0.4 * rng.random(), b=np.repeat(t[:, None], 3, 1), s=rng.random()).orienta(V(0, 1, 0)))
    return unisci(es)


def casa(quale):
    """Una casa: una tigre accovacciata. I muri di calce a strisce sono i fianchi, le quattro zampe la tengono, il tetto d'ardesia è la schiena con la spina, le orecchie stanno sopra la facciata, le
    finestre guardano (una sempre socchiusa), la tettoia della porta è il naso, il camino è la coda. `quale`: 0 il cacciatore, 1 il falegname delle canne, 2 la nonna."""
    nome = ("tigre_casa_cacciatore", "tigre_casa_falegname", "tigre_casa_nonna")[quale]; M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(quale * 51 + 7); S = _muro_segni(quale); hz = MURI.hz; porta_ = (-0.78, 0.78, 2.06)
    M += muri(S, (porta_,), quale); M.conta("muri")
    for i in range(46 if not L else 0):                                                                                                                               # lo zoccolo di sassi
        u = MURI.L * (i + 0.5) / 46 + rng.uniform(-0.1, 0.1); w = u if u < MURI.L / 2 else u - MURI.L
        if abs(w) < 1.0: continue
        x, z, nx, nz = (float(q) for q in MURI(np.array(u))); r = rng.uniform(0.20, 0.34); M += masso((x + nx * 0.08, r * 0.45, z + nz * 0.08), (r * 1.15, r * 0.85, r * 0.8), 1000 + i + 100 * quale, rng.uniform(0.55, 0.95), liv=1)
    M.conta("zoccolo")
    for v in (-1, 1): M += zampa((v * 4.42, 0, 2.62), v * 8, 5 + v); M += zampa((v * 4.38, 0, -2.45), v * 62, 15 + v)
    M.conta("zampe"); segni = Pennellate(sum((pennello((z0, 0.25), (z0 - rng.uniform(0.3, 0.8), rng.uniform(3.6, 5.4)), rng.uniform(0.20, 0.27), rng.choice((-1, 1)) * 0.08, (0.4, (z0 + rng.uniform(0.3, 0.6), rng.uniform(3.2, 4.4))) if i % 2 else None) for i, z0 in enumerate(np.arange(-3.4, 4.2, 1.18))), []))                # la schiena
    for v in (-1, 1):
        lato = lambda z, w, v=v: _schiena(z, np.maximum(np.asarray(w, float), 1e-3) * v); us = np.arange(-4.15, 4.12, 0.47) if not L else np.arange(-4.0, 4.1, 0.95); vs = np.arange(0.08, 5.5, 0.43) if not L else np.arange(0.05, 5.4, 0.78)
        M += coperta_ardesia(lato, us, vs, 0.48 if not L else 0.96, 0.98 if not L else 1.25, 40 + quale * 3 + v, lambda z, w: 0.20 + 0.74 * float(segni(z, w) > 0.5), (None, 0, 0.5, 0), 0.03, 0.06)
        zz = np.linspace(-4.12, 4.22, 12 if not L else 5); ww = np.linspace(0.0, 6.0, 9 if not L else 4); G = np.stack([_schiena(z, ww * v + 1e-3 * v, -0.10) for z in zz]); M += borgo._griglia(G, np.stack([np.repeat(zz[:, None], len(ww), 1), np.repeat(ww[None] + 12, len(zz), 0)], -1), m=TAVOLA, a=0.75, s=0.4, g=7).orienta(lambda m_: V(0, 0, 0) - m_ * V(1, 1, 0.0))                                      # il sottotetto
        for z in (np.arange(-3.7, 4.1, 0.86) if not L else ()): M += canna(_schiena(z, np.linspace(2.6, 5.95, 5) * v, -0.16), 0.052, 60 + int(z * 9) + quale, di(SECCA, rng), 0.45, 6, ("niente", "taglio"))                                      # i travetti
        M += canna([tuple(_schiena(z, 5.72 * v, -0.23)) for z in (-4.25, -1.4, 1.4, 4.3)], 0.070, 70 + v + quale, di(SECCA, rng), 0.5, 7, ("taglio", "taglio"))
    M.conta("schiena")
    for z, r in ((4.28, 0.105), (4.14, 0.080), (-4.20, 0.085)):                                                                                                          # l'orlo davanti e dietro: canne curve, a fasce nere: la fronte
        w = np.linspace(-6.05, 6.05, 15); P = np.array([_schiena(z, x, 0.02) for x in w]); M += canna([tuple(q) for q in P], r, 80 + int(z * 10), di(SECCA, rng), 0.40, 8 if r > 0.09 else 6, ("taglio", "taglio"), nero=lambda q: np.clip(0.5 + (0.18 - np.abs((np.abs(q[:, 0]) * 1.02) % 1.25 - 0.55)) / (2 * NERO), 0, 1))
        if not L and z > 4.2:
            for x in w[1:-1]: c = _schiena(z - 0.07, x, 0.02); g = np.linspace(0, 4 * np.pi, 13); M += corda(np.stack([c[0] + 0.05 * (g / 6.28 - 1), c[1] + 0.155 * np.sin(g), c[2] + 0.205 * np.cos(g)], 1), 0.014, int(x * 9) + 90, 4, 0.2, PAGLIA, 0.7)
    for i, z in enumerate(np.arange(-3.75, 4.0, 0.52) if not L else ()): r = 0.23 - 0.022 * abs(z - 1.7) * 0.5; M += masso(_schiena(z, 0.001, 0.02) + V(0, 0.03, 0), (r * 1.25, r * 0.70, r * 0.85), 1200 + i + 50 * quale, 0.08, 6, (0, rng.uniform(-14, 14), 0), 0.10, 1)                                      # la spina
    for v in (-1, 1):
        o = (orecchio_lontano() if L else scolpito(orecchio, (-1.35, -0.55, -0.95), (1.35, 2.2, 0.35), 0.085, 800, luce=(0.05, 0.15, 0.4), seme=13)).posa((v * 2.05, float(_sotto_tetto(2.05, 3.7)) + 0.10, 3.62), ruota((-10, -14 * v, -18 * v)), (0.60, 0.54, 0.62)); q = o.p[o.f]; o.f = o.f[(q[:, :, 1] > _sotto_tetto(q[:, :, 0], q[:, :, 2]) - 0.06).any(1)]; M += o
    M.conta("spina e orecchie")
    chiuso = (1, -1, 1)[quale]                                                                                                                                       # quale dei due occhi è socchiuso
    for v in (-1, 1): occhio_finestra(v * 2.46, 2.34, 1.06, 0.42, 14 * v, quale * 4 + (v > 0) + 1, 0.60 if v == chiuso else 0.0, M)
    M.conta("occhi"); M += naso_porta((0, 2.72, hz + 0.06), 0.96)
    for v in (-1, 1): M += canna([(v * 0.86, 0.0, hz + 0.02), (v * 0.86, 2.32, hz + 0.04)], 0.085, 100 + v, di(SECCA, rng), 0.40, 8, ("niente", "niente"), nero=lambda q: np.clip(0.5 + (0.13 - np.abs(q[:, 1] % 0.8 - 0.4)) * 2, 0, 1)); M += asse((0.35, 1.03, 0.03), 110 + v, m=TAVOLA, a=0.8).posa((v * 0.80, 1.03, hz - 0.36), (0, 90, 0))
    M += canna([(-1.12, 2.16, hz + 0.06), (1.12, 2.16, hz + 0.06)], 0.080, 104, di(SECCA, rng), 0.40, 8, ("taglio", "taglio")); M += asse((0.80, 1.05, 0.03), 112, m=TAVOLA, a=0.85).posa((0, 1.05, hz - 0.72)); M += asse((0.80, 0.03, 0.36), 113, m=TAVOLA, a=0.5).posa((0, 0.13, hz - 0.36)); M += asse((0.80, 0.03, 0.36), 114, m=TAVOLA, a=0.9).posa((0, 2.10, hz - 0.36))
    M += masso((0.02, 0.02, hz + 0.40), (0.95, 0.15, 0.36), 1300 + quale, 0.55, 9, (0, 4, 0), 0.08); M.lume((0, 1.75, hz - 0.35), 3.6, 1.2, 0.12)
    ST = Pennellate(pennello((-0.72, 1.18), (-0.12, 0.72), 0.075, 0.12) + pennello((-0.70, 0.62), (-0.18, 0.28), 0.065, 0.12) + pennello((0.72, 1.05), (0.12, 0.62), 0.075, -0.12) + pennello((0.70, 0.48), (0.20, 0.20), 0.06, -0.12))                             # la tenda della porta: due teli, e in mezzo ci si passa
    for v in (-1, 1): u = np.linspace(0.03, 0.74, 5 if not L else 2) * v; w = np.linspace(1.22, 0.0, 6 if not L else 2); M += tela([[(x, 0.88 + y, hz + 0.0 + 0.02 * np.sin(x * 9 + y * 2)) for x in u] for y in w], [[(x, y) for x in u] for y in w], ST, 60 + v)
    M.conta("porta"); q, fumo = coda_camino((1.15 if quale != 1 else -1.15, 2.35, -2.55), 9 + quale); M += q; annota("fumo", nome, fumo)
    xs = np.linspace(-0.55, 0.55, 8); cx = -1.9 if quale != 1 else 1.9; P = np.stack([np.stack([cx + xs, 1.85 - 0.16 * (1 - (xs / 0.55) ** 2) + y, np.full(8, -hz - 0.05)], 1) for y in (-0.055, 0.055)]); M += borgo._griglia(P, P[:, :, :2] * 0.0 + np.stack([np.repeat((xs * 1.2)[None], 2, 0), np.zeros((2, 8))], -1), m=CARTA, a=0.0, s=0.77, g=3).orienta(V(0, 0, -1))
    for y in (-0.075, 0.075): M += tronco(np.stack([cx + np.linspace(-0.62, 0.62, 8), 1.85 - 0.16 * (1 - (np.linspace(-0.62, 0.62, 8) / 0.55) ** 2) + y, np.full(8, -hz - 0.07)], 1), [0.032] * 8, 6, 5, 1.0, 0.0, ("niente", "niente"), 0.0, TAVOLA).copia(a=1.0)
    M.lume((cx, 1.75, -hz - 0.55), 3.6, 0.95, 0.25)                                                                                                                  # dietro: un occhio chiuso (una feritoia accesa), la legna, qualche canna
    if not L:
        fen.catasta(M, (0.6 if quale != 1 else -2.6, 0.0, -hz - 0.52), 2.0, 0.85, 9 + quale, 0.075, 0.42)
        for i in range(3): M += canna([(-3.1 + 0.16 * i, 0.0, -hz - 0.30 - 0.05 * i), (-3.3 + 0.2 * i, 2.7 - 0.2 * i, -hz - 0.08)], 0.045, 140 + i, di(GIALLA if i else VIVA, rng), 0.33, 6, ("taglio", "taglio"))
        M += fen.giara(0.55, 3 + quale).posa((3.15, 0.0, -hz - 0.42))
    M.conta("coda e dietro"); r_ = np.random.default_rng(quale + 77)
    if quale == 0 and not L:                                                                                                                                      # chi va a caccia
        M += corna((0, 3.45, hz + 0.05), 5); M += pelle_tesa(1.35, 1.60, 7).posa((4.92, 0.05, 0.35), (-7, 78, 0)); M += pelle_tesa(1.0, 1.25, 9, False).posa((4.88, 0.05, -1.25), (-7, 80, 0))
        for i in range(4): M += canna([(-3.45 + 0.17 * i, 0.0, hz + 0.52), (-3.55 + 0.17 * i, 2.25 + 0.12 * (i % 2), hz + 0.15)], 0.020, 150 + i, di(SECCA, r_), 0.35, 6, ("taglio", "niente")); M += borgo.unisci([Pezzo(np.array([(-0.045, 0, 0), (0, -0.06, 0.012), (0.045, 0, 0), (0, 0.26, 0), (0, -0.06, -0.012)]), [(0, 1, 3), (1, 2, 3), (2, 4, 3), (4, 0, 3)], np.zeros((5, 2)), m=FERRO, a=0.1, b=[0.8, 0.2, 0.8, 0.8, 0.2]).orienta(lambda m_: m_)]).posa((-3.555 + 0.17 * i, 2.31 + 0.12 * (i % 2), hz + 0.14))
        M += canna([(-3.85, 1.25, hz + 0.24), (-2.65, 1.25, hz + 0.24)], 0.026, 160, di(GIALLA, r_), 0.3, 6, ("taglio", "taglio"))
        for i in range(5): x = 2.6 + 0.21 * i; M += telo(np.array([[(x + w, 0.98 - 0.09 * y, hz + 0.45 + 0.02 * np.sin(y + i)) for w in (-0.045, 0.045)] for y in range(6)]), 3 + i, 0.012, CUOIO, 0.15 + 0.12 * (i % 3))                                                      # le strisce di carne a seccare
        for x in (2.45, 3.62): M += canna([(x, 0.0, hz + 0.45), (x, 1.12, hz + 0.45)], 0.024, 170 + int(x), di(SECCA, r_), 0.26, 6, ("niente", "taglio"))
        M += canna([(2.36, 1.0, hz + 0.45), (3.72, 1.01, hz + 0.45)], 0.018, 172, di(SECCA, r_), 0.26, 6, ("taglio", "taglio")); b = tornito([(0.001, 0), (0.42, 0.0), (0.45, 0.05), (0.45, 0.13), (0.42, 0.17), (0.001, 0.18)], 22, 4, PAGLIA, 0.35).posa((-4.86, 1.05, -0.4), (0, 0, 98)); M += b                     # il bersaglio di paglia
        for r, a_ in ((0.32, 0.25), (0.19, 0.0), (0.075, 0.25)): M += tornito([(0.001, 0.181), (r, 0.181), (r * 1.01, 0.187), (0.001, 0.188)], 20, 4, STOFFA, a_).posa((-4.86, 1.05, -0.4), (0, 0, 98))
        for i in range(4): c = V(-5.02, 1.05 + r_.uniform(-0.22, 0.22), -0.4 + r_.uniform(-0.22, 0.22)); M += tronco([c + V(0.05, 0, 0), c + V(-0.46, 0.06, 0.02)], [0.007, 0.007], i, 4, 1.0, 0.0, ("niente", "niente"), 0.0, TAVOLA); M += Pezzo(np.array([c + V(-0.36, 0.05, 0.015), c + V(-0.47, 0.115, 0.02), c + V(-0.47, 0.0, 0.02)]), [(0, 1, 2), (0, 2, 1)], np.zeros((3, 2)), m=STOFFA, a=0.0)
        for i in range(2): M += fen.scarpa(3 + i).posa((0.55 + 0.18 * i, 0.16, hz + 0.42), (0, 170 + 9 * i, 0)).copia(m=CUOIO, a=0.4)
    if quale == 1 and not L:                                                                                                                                      # chi lavora le canne
        M += fascio_canne(7, 1.75, 0.055, 3).posa((-3.05, 0.0, hz + 0.50)); M += fascio_canne(9, 2.75, 0.058, 5, largo=0.5).posa((-4.98, 0.0, 0.55), (0, -90, 0)); M += fascio_canne(7, 2.7, 0.05, 6, s=SECCA).posa((4.95, 0.0, -0.6), (0, 90, 0))
        for x in (2.15, 3.35):
            for v in (-1, 1): M += canna([(x, 0.0, hz + 0.62 + 0.26 * v), (x, 0.92, hz + 0.62 - 0.10 * v)], 0.030, 180 + int(x * 5) + v, di(SECCA, r_), 0.26, 6, ("taglio", "taglio"))                                                                                                        # i cavalletti e la canna da segare
        M += canna([(1.75, 0.88, hz + 0.62), (3.85, 0.90, hz + 0.62)], 0.075, 186, di(VIVA, r_), 0.36, 9, ("taglio", "taglio")); M += asse((0.32, 0.045, 0.004), 3, m=FERRO, a=0.0).posa((2.72, 1.02, hz + 0.62), (0, 90, 8)); M += asse((0.03, 0.10, 0.02), 4, m=TAVOLA, a=0.4).posa((2.72, 1.06, hz + 0.98), (10, 0, 0))
        for i in range(26):                                                                                                                                         # i trucioli: ricci di canna fresca
            g = np.linspace(0, r_.uniform(3.5, 7.0), 7); r = r_.uniform(0.022, 0.045); w = 0.014; c = V(r_.uniform(1.9, 3.7), 0.02, hz + 0.62 + r_.uniform(-0.42, 0.34)); A = ruota((r_.uniform(-30, 30), r_.uniform(0, 360), 0)); G = np.stack([np.stack([r * np.cos(g) * (1 - g * 0.05), r + r * np.sin(g) * (1 - g * 0.05), np.full(7, y)], 1) for y in (-w, w)]) @ A.T + c; M += borgo._griglia(G, G[:, :, :2], True, m=CANNA, a=0.0, s=di(VIVA if i % 3 == 0 else GIALLA, r_)).orienta(V(0, 1, 0)); M += borgo._griglia(G, G[:, :, :2], False, m=CANNA, a=0.0, s=di(GIALLA, r_)).orienta(V(0, -1, 0))
        M += fen.scala(2.5, 0.42, 3).posa((4.95, 0.0, 1.05), (0, 90, 12)); M += fen.cesta(0.26, 0.30, 5).posa((-2.1, 0.0, hz + 0.60)); M += fen.cesta(0.21, 0.22, 6).posa((-2.05, 0.30, hz + 0.60), (8, 40, 0))
        for i, (x, l) in enumerate(((-0.35, 0.42), (0.0, 0.52), (0.35, 0.36))): M += asse((0.018, l * 0.42, 0.012), 7 + i, m=TAVOLA, a=0.3).posa((x, 3.62 - l * 0.2, hz + 0.06), (0, 0, 6 * i - 6)); M += asse((0.05 + 0.02 * i, 0.055, 0.008), 17 + i, m=FERRO, a=0.1).posa((x, 3.62 - l * 0.62, hz + 0.065), (0, 0, 6 * i - 6))                                              # gli attrezzi appesi
    if quale == 2 and not L:                                                                                                                                      # la nonna
        M += sedia(4).posa((2.35, 0.0, hz + 0.68), (0, 14, 0)); M += tavolino(5).posa((3.25, 0.0, hz + 0.66)); M += teiera(6).posa((3.22, 0.355, hz + 0.62), (0, 60, 0)); M += tazza(7).posa((3.42, 0.355, hz + 0.76)); M += tazza(8).posa((3.08, 0.355, hz + 0.82))
        M += gattino(3).posa((-0.42, 0.155, hz + 0.44), (0, 25, 0))
        for i, (x, r, t) in enumerate(((-1.45, 0.17, 1), (-2.0, 0.21, 0), (-2.62, 0.16, 1), (-3.2, 0.20, 0))): M += vaso_pianta(30 + i, r, r * 1.5, 11, t).posa((x, 0.0, hz + 0.42 + 0.08 * (i % 2)))
        for i in range(3):                                                                                                                                          # i cachi a seccare, in fila sotto la gronda
            x = 1.55 + 1.05 * i; M += tronco([(x, 3.25 - 0.10 * i, hz + 0.95), (x, 1.98, hz + 0.95)], [0.006, 0.006], i, 3, 1.0, 0.0, ("niente", "niente"), 0.0, PAGLIA)
            for j in range(6): M += tornito([(0.001, -0.052), (0.038, -0.035), (0.052, 0.0), (0.040, 0.035), (0.010, 0.045), (0.001, 0.05)], 8, i * 7 + j, STOFFA, 0.5).posa((x + 0.028 * (-1) ** j, 2.02 + 0.115 * j, hz + 0.95))
        M += canna([(-4.0, 0.0, hz + 0.55), (-3.92, 1.35, hz + 0.20)], 0.016, 190, di(SECCA, r_), 0.3, 6, ("niente", "taglio")); M += tornito([(0.02, 0.42), (0.05, 0.36), (0.11, 0.05), (0.13, 0.0), (0.001, 0.0)], 9, 5, PAGLIA, 0.3, onda=lambda g, y: 0.012 * np.sin(g * 9)).posa((-4.0, 0.0, hz + 0.55), (-14, 0, 0))                          # la scopa
        P = [(4.98, 2.05, 1.6), (5.02, 1.92, 0.2), (4.98, 2.05, -1.2)]; M += corda(P, 0.007, 4, 3, 0.4)
        for i, (z, w, h, a_) in enumerate(((1.15, 0.50, 0.75, 0.0), (0.45, 0.44, 0.60, 1.0), (-0.25, 0.55, 0.80, 0.0), (-0.85, 0.38, 0.55, 0.5))): y = 1.95 - 0.02 * i; u = np.linspace(-w / 2, w / 2, 4); v_ = np.linspace(0, h, 5); ST2 = Pennellate(pennello((-0.3, h * 0.8), (0.2, h * 0.55), 0.05, 0.1) + pennello((0.3, h * 0.45), (-0.2, h * 0.2), 0.05, -0.1)) if i == 2 else None; M += tela([[(5.0 + 0.02 * np.sin(x * 9), y - q, z + x) for x in u] for q in v_], [[(x, h - q) for x in u] for q in v_], ST2, 70 + i, True, (1, 0, 0), a=a_)
    M.lume((0, 3.35, hz + 1.15), 4.5, 0.42, 0.3); M.conta("roba"); return M.finisci(0.12, parla=nome, togli="terra")


def gattino(seme):
    """Il gattino della nonna: bianco a strisce, seduto sulla soglia, guarda chi passa. È la tigre più piccola della Rocca."""
    def f(p):
        x, y, z = p.T; d = ellissoide(p, (0, 0.10, -0.02), (0.085, 0.105, 0.105)); d = fondi(d, ellissoide(p, (0, 0.17, 0.035), (0.060, 0.085, 0.060)), 0.03); d = fondi(d, ellissoide(p, (0, 0.265, 0.065), (0.062, 0.055, 0.058)), 0.012); d = fondi(d, ellissoide(p, (0, 0.250, 0.115), (0.030, 0.022, 0.022)), 0.012)
        for v in (-1, 1): d = fondi(d, capsula(p, V(v * 0.034, 0.300, 0.060), V(v * 0.048, 0.352, 0.052), 0.020, 0.004), 0.008); d = fondi(d, capsula(p, V(v * 0.030, 0.13, 0.075), V(v * 0.034, 0.015, 0.105), 0.020, 0.020), 0.010); d = fondi(d, ellissoide(p, (v * 0.062, 0.035, 0.05), (0.030, 0.034, 0.055)), 0.012)
        d = fondi(d, catena(p, [(0.05, 0.03, -0.10), (0.13, 0.025, -0.06), (0.16, 0.022, 0.03), (0.12, 0.022, 0.10)], [0.018, 0.017, 0.015, 0.010], 0.005), 0.010); occhi = np.minimum(*(np.linalg.norm(p - V(v * 0.026, 0.274, 0.117), axis=1) for v in (-1, 1))) < 0.0095; s = np.sin(y * 105 + 3.0 * np.abs(x) * 20 + 1.5 * np.sin(z * 25)) * 0.03 - 0.012 - 0.10 * (z > 0.085) * (y > 0.24); s = np.where(np.linalg.norm(p - V(0, 0.256, 0.137), axis=1) < 0.008, 0.2, s)
        return d, {"m": np.where(occhi, LUCE, CALCE), "a": np.where(occhi, 0.7, np.clip(0.5 + s * 4, 0, 1))}
    return minuta(scolpito(f, (-0.22, -0.02, -0.18), (0.22, 0.38, 0.18), 0.0095, 1500, luce=(0.01, 0.03, 0.08), seme=seme))


# ------------------------------------------------------------------ per terra: la schiena della tigre
def _strisce_terra():
    """Le strisce del selciato, in metri del villaggio (x, z). La strada dalla porta grande alla statua è la spina: di qua e di là partono le strisce, larghe vicino alla strada e a punta verso le case;
    attorno alla statua si aprono a raggiera, e di lì vanno alla pagoda. Le due parti si rispondono ma non sono uguali."""
    rng = np.random.default_rng(23); q = []
    for v in (-1, 1):
        z = 34.6 - 0.9 * (v > 0)
        while z > 4.6:
            l = rng.uniform(6.5, 11.5) if z > 19 else rng.uniform(8.5, 13.5); su = rng.uniform(0.22, 0.42) * l; w = rng.uniform(0.40, 0.56); da = (v * rng.uniform(1.9, 2.5), z); a = (v * (2.2 + l), z + su); q += pennello(da, a, w, -0.07 * v * rng.uniform(0.6, 1.3), (rng.uniform(0.36, 0.52), (v * (2.2 + l * rng.uniform(0.72, 0.92)), z + su * 0.55 - rng.uniform(1.0, 1.7))) if rng.random() < 0.55 else None, posa=0.25, punti=11); z -= rng.uniform(2.55, 3.3)
    for k in range(15):                                                                                                                           # la raggiera
        g = 2 * np.pi * (k + 0.5) / 15 + rng.uniform(-0.05, 0.05); r0 = rng.uniform(1.75, 2.15); r1 = rng.uniform(6.4, 9.6) if abs(np.sin(g)) > 0.35 else rng.uniform(4.8, 6.2); t = 0.16 * np.sign(np.sin(g) + 1e-6); q += pennello((r0 * np.sin(g), -7 + r0 * np.cos(g)), (r1 * np.sin(g + t), -7 + r1 * np.cos(g + t)), rng.uniform(0.27, 0.36), 0.05 * np.sign(np.sin(g)), (0.5, (r1 * 0.9 * np.sin(g + t - 0.20 * np.sign(np.sin(g))), -7 + r1 * 0.9 * np.cos(g + t - 0.20 * np.sign(np.sin(g))))) if k % 3 == 0 else None, posa=0.30)
    for v in (-1, 1):                                                                                                                             # verso la pagoda, la sala e la fucina
        for z, l in ((-14.2, 7.5), (-16.9, 9.5), (-19.4, 8.0)): z += 0.5 * v; q += pennello((v * 1.9, z), (v * (1.9 + l), z - 1.6), 0.40, 0.06 * v, posa=0.25)
        for x, l in ((-28.5, 5.0), (-25.0, 6.2), (-17.4, 6.0), (-13.9, 5.2)): q += pennello((v * -x, -1.4 + 0.4 * v), (v * (-x - 1.3), 3.0 + 0.3 * l), 0.34, 0.08 * v, posa=0.25) + pennello((v * -x, -2.9 + 0.3 * v), (v * (-x - 1.5), -5.0 - 0.45 * l), 0.34, -0.08 * v, posa=0.25)       # le strade delle porte laterali
    return Pennellate(q)


STRISCE = _strisce_terra()


def selciato():
    """La rosetta attorno alla statua: lastre grigie grandi, e fra l'una e l'altra le strisce di pietra lavica, che di qui corrono per tutta la piazza. I semi delle lastre stanno a coppie di qua e di là
    dell'orlo di ogni striscia: così il giunto passa proprio lì. Sul bordo le lastre si diradano e restano i ciottoli del terreno."""
    rng = np.random.default_rng(231); dentro = lambda x, z: STRISCE.dentro(x, z - 7.0); R = 7.2; semi = []; neri = []
    def lontano(x, z, d): return not semi or np.min(np.hypot(*(np.array(semi) - (x, z)).T)) > d
    P = rng.uniform(-R - 0.4, R + 0.4, (9000, 2)); r = np.hypot(P[:, 0], P[:, 1]); P = P[(r > 1.15) & (r < R + 0.5)]; D = dentro(P[:, 0], P[:, 1]); e = 0.02; gx = (dentro(P[:, 0] + e, P[:, 1]) - dentro(P[:, 0] - e, P[:, 1])) / (2 * e); gz = (dentro(P[:, 0], P[:, 1] + e) - dentro(P[:, 0], P[:, 1] - e)) / (2 * e)
    for i in np.where((D > 0.10) & (D < 0.24))[0]:                                                                                                    # le coppie sull'orlo
        x, z = P[i]; d = D[i]; n = np.array([gx[i], gz[i]]); l = np.linalg.norm(n)
        if l < 0.5: continue
        n /= l; o = P[i] - n * 2 * d
        if lontano(x, z, 0.36) and np.hypot(*o) > 1.15 and dentro(o[0], o[1]) < -0.05 and min([np.hypot(o[0] - a, o[1] - b) for (a, b), q in zip(semi, neri) if not q] + [9]) > 0.36: semi += [(x, z), (o[0], o[1])]; neri += [True, False]
    for i in np.where(D > 0.24)[0]:
        if lontano(*P[i], 0.44): semi.append(tuple(P[i])); neri.append(True)
    for soglia_, d_ in ((-0.30, 0.66), (-0.10, 0.60)):
        for i in np.where(D < soglia_)[0]:
            if lontano(*P[i], d_): semi.append(tuple(P[i])); neri.append(False)
    C = borgo.celle(np.array(semi), 0.030, 1.10); cc, hh, tt = [], [], []
    for (x, z), nera, c in zip(semi, neri, C):
        r = np.hypot(x, z)
        if c is None or len(c) < 3 or np.hypot(c[:, 0] - x, c[:, 1] - z).max() > 1.05 or r > R - 0.2 + rng.uniform(-0.9, 0.35): continue
        h = 0.050 * (1 - 0.62 * liscio(5.2, 7.2, r)) + rng.uniform(-0.006, 0.006) - 0.006 * nera; q = rng.random()
        if borgo.leggera() and not nera: continue
        pezzi = borgo.spezza(c, rng) if not nera and rng.random() < 0.13 else [c]
        for k, w in enumerate(pezzi): cc.append(w); hh.append(max(h - 0.008 * k, 0.012)); tt.append(borgo.tono(borgo.SCURA if nera else (borgo.CHIARA if q < 0.62 else (borgo.AZZURRA if q < 0.90 else borgo.BRUNA))))
    M = Mucchio(); M += borgo.selci(cc, hh, tt, 24, 0.045); M += borgo.letto([1.0, 1.7, 2.4, 3.2, 4.1, 5.0, 5.8, 6.4, 7.0, 7.4], lambda x, z: 0.014 - 0.036 * liscio(5.6, 7.0, np.hypot(x, z) + 0.9 * (rumore(np.stack([x.ravel() * 0.7, z.ravel() * 0.7, 0 * x.ravel()], 1), 1.0, 8).reshape(x.shape) - 0.5)), lambda x, z: 0 * x, 48)
    M.lume((0, 1.5, 0), 7.5, 0.7, 0.5); return M.finisci(0.07, parla="selciato", lisce=0, togli=False)


SOGLIE = [((-22, -11), 90), ((22, -11), -90), ((-22, 14), 90), ((22, 14), -90), ((0, -25), 0), ((-16, -25), 0), ((16, -25), 0)]
INGOMBRI = [(-22, -11, 7, 10), (22, -11, 7, 10), (-22, 14, 7, 10), (22, 14, 7, 10), (0, -25, 10, 10), (-16, -25, 9, 6), (16, -25, 8, 6)]
SCALA_TERRA = borgo.SCALA_STRATO


def terra():
    """Il velo steso su tutta la piazza (rocca_terra.gdshader): dove i ciottoli sono di pietra lavica (le strisce, come distanza dall'orlo), dove c'è muschio, dove si cammina, dove si ammucchiano le foglie."""
    passo, lato = 0.70, 44.1; n = int(round(2 * lato / passo)) + 1; u = np.linspace(-lato, lato, n); x, z = np.meshgrid(u, u, indexing="ij"); x, z = x.ravel(), z.ravel(); r = np.hypot(x, z); g = np.arctan2(x, z); li = liscio
    d = STRISCE.dentro(x, z); porte = np.minimum(np.minimum(np.abs(g), np.abs(np.abs(g) - np.pi / 2)) * r, 99.0); nord = 0.62 + 0.38 * li(12.0, -26.0, z); muschio = li(30.0, 36.4, r) * nord * li(4.5, 11.0, porte); foglie = li(33.0, 37.5, r) * li(4.0, 9.0, porte) * 0.8
    for cx, cz, la, pr in INGOMBRI:
        fuori = np.hypot(np.maximum(np.abs(x - cx) - la / 2, 0), np.maximum(np.abs(z - cz) - pr / 2, 0)); dietro = li(-2.0, 3.0, np.hypot(x, z + 4) - np.hypot(cx, cz + 4)); muschio = np.maximum(muschio, li(3.0, 0.6, fuori) * (0.30 + 0.60 * dietro)); foglie = np.maximum(foglie, li(2.6, 0.5, fuori) * (0.25 + 0.65 * dietro))
    foglie = np.maximum(foglie, 0.9 * li(4.5, 1.0, np.hypot(x + 24, z - 26))); cammina = li(3.4, 1.0, np.minimum(borgo.lungo(x - 0.35 * np.sin(z * 0.23), z, [(0, 46), (0, -4.0)]), borgo.lungo(x, z, [(0, -10.0), (0, -20.0)])))
    for sx in (-1, 1): cammina = np.maximum(cammina, 0.8 * li(2.7, 0.8, borgo.lungo(x, z, [(sx * 46, -2.0), (sx * 30, -2.0), (sx * 6.0, -6.0)]))); cammina = np.maximum(cammina, 0.55 * li(2.0, 0.5, borgo.lungo(x, z, [(sx * 1.5, 4.0), (sx * 9.0, 4.2)])))
    cammina = np.maximum(cammina, 0.75 * li(1.9, 0.6, np.abs(np.hypot(x, z + 7) - 3.6))); entro = li(42.0, 40.0, r); nera = np.clip(0.5 + d / 1.6, 0, 1) * (r < 39.6); W = np.stack([muschio * (1 - 0.9 * cammina) * entro, nera, cammina * li(43.8, 39.5, r), foglie * (1 - cammina) * entro], 1)
    F = borgo._facce(n, n); serve = (W[:, 0] > 0.03) | (W[:, 1] > 0.12) | (W[:, 2] > 0.03) | (W[:, 3] > 0.03); F = F[serve[F].any(1)]; p = np.stack([x, 0 * x, z], 1) / SCALA_TERRA; v = p[F[:1]]
    if np.cross(v[0, 1] - v[0, 0], v[0, 2] - v[0, 0])[1] < 0: F = F[:, ::-1].copy()
    us = np.unique(F); nu = np.zeros(len(p), np.int64); nu[us] = np.arange(len(us)); k = len(us); rng = np.random.default_rng(77); messe = []
    while len(messe) < 190:                                                                                                                        # le foglie di bambù cadute, a mucchietti dove il vento le porta
        a, b = rng.uniform(-38.5, 38.5, 2); q = float(np.clip(W[int(round((a + lato) / passo)) * n + int(round((b + lato) / passo)), 3], 0, 1))
        if q > 0.12 + 0.55 * rng.random() and all((a - c) ** 2 + (b - e) ** 2 > 0.30 for c, e, _ in messe): messe.append((a, b, rng.uniform(0.75, 1.35)))
    annota("foglie", "tigre_terra", *messe); print("  il velo: %d punti, %d triangoli" % (k, len(F))); return p[us], np.tile(V(0, 1.0, 0), (k, 1)), W[us], nu[F], np.zeros((k, 2)), np.zeros((k, 2))


def cadute():
    """Un mucchietto di foglie di bambù cadute: lunghe, strette, secche a metà, ognuna arricciata a modo suo."""
    rng = np.random.default_rng(29); es = []
    for i in range(8):
        l = rng.uniform(0.11, 0.18); w = l * 0.10; g = rng.uniform(0, 6.28); q = rng.uniform(0, 0.24); t = np.array([0, 0.3, 0.7, 1.0]); y = 0.012 + 0.010 * (i % 3) + rng.uniform(0.0, 0.03) * np.sin(np.pi * t * rng.uniform(0.7, 1.4)); W = w * np.array([0.35, 1.0, 0.75, 0.05]); P = np.stack([np.stack([-W, y + 0.004, t * l], 1), np.stack([0 * W, y, t * l], 1), np.stack([W, y + 0.004, t * l], 1)], 1); d = V(q * np.sin(i * 2.4), 0, q * np.cos(i * 2.4)); R = ruota((0, np.degrees(g), 0)); es.append(borgo._griglia(P @ R.T + d, np.stack([np.tile([-0.014, 0, 0.014], (4, 1)), np.repeat(t[:, None], 3, 1)], -1), True, m=FOGLIA, a=rng.uniform(0.25, 1.0), b=0.3, s=rng.random()).orienta(V(0, 1, 0)))
    M = Mucchio(); M += es; return M.finisci(0.02, terra=False, togli=False, lisce=0)


# ------------------------------------------------------------------ la fucina: la tana col fuoco in bocca
def mio(p):
    """Gli oggetti fatti per il Borgo, con le materie di qui: il legno scorticato diventa tavola, l'uovo cuoio."""
    q = p.copia(); q.m = np.where(q.m == 0, TAVOLA, np.where(q.m == 12, CUOIO, q.m)); return q


_SEGNI_TANA = Pennellate(sum((pennello((b * 0.25, 4.9), (b * 1.35, 3.55), 0.17, -0.14 * b) + pennello((b * 1.3, 4.9), (b * 2.9, 3.6), 0.18, -0.12 * b) + pennello((b * 4.6, 3.4), (b * 2.6, 2.75), 0.18, 0.10 * b) + pennello((b * 4.9, 2.4), (b * 2.5, 1.95), 0.19, 0.10 * b) + pennello((b * 4.9, 1.4), (b * 2.6, 1.10), 0.17, 0.10 * b) + pennello((b * 6.4, 4.4), (b * 6.0, 2.0), 0.24, 0.1) + pennello((b * 7.9, 4.6), (b * 7.6, 1.4), 0.26, 0.1) + pennello((b * 9.4, 4.4), (b * 9.0, 2.2), 0.24, 0.1) for b in (-1, 1)), []))


def _gola(p):
    """Quanto si è dentro la bocca della tana: 0 fuori, 1 in fondo, dove la roccia è nera di fumo."""
    return liscio(2.05, 1.45, np.abs(p[:, 0])) * liscio(2.75, 2.0, p[:, 1]) * liscio(2.1, 0.7, p[:, 2]) * liscio(-2.75, -2.3, p[:, 2])


def _tana(p):
    """Una testa di tigre di roccia che esce da terra, col mento posato: la bocca è la porta della fucina."""
    q = p.copy(); q[:, 0] = np.abs(q[:, 0]); x, y, z = q.T; d = ellissoide(q, (0, 1.75, -1.05), (3.55, 2.65, 1.95)); d = fondi(d, ellissoide(q, (2.45, 1.15, 0.25), (1.30, 1.75, 1.55)), 0.45); d = fondi(d, ellissoide(q, (0, 2.62, 1.05), (1.75, 0.80, 1.55)), 0.40)
    d = fondi(d, capsula(q, V(0.50, 3.45, 1.10), V(2.75, 4.05, 0.10), 0.44, 0.34), 0.28); d = fondi(d, ellissoide(q, (0, 3.02, 2.10), (0.80, 0.36, 0.50)), 0.16); d = fondi(d, ellissoide(q, (0.85, 2.38, 2.05), (0.80, 0.42, 0.62)), 0.22)                                  # sopracciglia, naso, labbra
    d = fondi(d, ellissoide(q, (2.55, 3.95, -0.75), (0.62, 0.95, 0.42)), 0.25); d = togli(d, ellissoide(q, (2.60, 4.15, -0.30), (0.36, 0.62, 0.30)), 0.10)                                                                                                            # le orecchie
    d = togli(d, ellissoide(q, (0, 0.62, 1.25), (1.72, 1.45, 3.05)), 0.16); d = togli(d, capsula(q, V(1.05, 2.98, 1.95), V(2.05, 3.40, 1.30), 0.17, 0.10), 0.10); d = togli(d, capsula(q, V(0.36, 2.92, 2.62), V(0.72, 3.06, 2.42), 0.13, 0.07), 0.06)                      # bocca, occhi chiusi, narici
    d = d + 0.34 * (rumore(p, 0.62, 41) - 0.5) + 0.10 * (rumore(p, 1.9, 42) - 0.5) + 0.26 * np.abs(rumore(p * V(1, 1.5, 1), 0.95, 44) - 0.5) + 0.16 * np.abs(rumore(p * V(1.3, 0.8, 1), 2.1, 45) - 0.5) - 0.06; d = np.maximum(d, -0.35 - y); f = np.arctan2(p[:, 0], p[:, 2] + 1.6) * 3.4; s = _SEGNI_TANA.dentro(f, y); buia = _gola(p)
    fuligine = np.clip(1.2 - np.hypot(x / 1.9, (y - 2.25) / 0.55), 0, 1) * (z > 0.6); return d, {"m": np.full(len(p), PIETRA), "a": np.clip(0.52 + 0.9 * liscio(-0.05, 0.10, s) + 0.6 * fuligine + 0.25 * (rumore(p, 1.1, 43) - 0.5) + buia, 0.45, 1)}


def mantice(seme=0):
    """Il mantice di cuoio: due assi a pera, il soffietto a pieghe, il becco di ferro. Il becco nell'origine, guarda +z; si apre all'indietro."""
    es = []; t = np.linspace(0, 1, 9); w = 0.07 + 0.36 * np.sin(np.clip(t * 1.25, 0, 1.0) * np.pi / 2) * np.where(t > 0.85, np.sqrt(np.clip(1 - ((t - 0.85) / 0.155) ** 2, 0, 1)), 1.0); X = np.concatenate([-w, w[::-1]]); Q = np.concatenate([t, t[::-1]]); giri = []
    for j in range(7): g = 1.0 + (0.07 if j % 2 else -0.05); giri.append(np.stack([X * g, -0.05 + (0.10 + 0.52 * Q) * j / 6, -0.10 - 1.35 * Q * (1 + (g - 1) * 0.5)], 1))
    P = np.stack(giri); P = np.concatenate([P, P[:, :1]], 1); p = borgo._griglia(P, np.stack([np.repeat(np.linspace(0, 3.0, P.shape[1])[None], 7, 0), np.repeat(np.linspace(0, 0.8, 7)[:, None], P.shape[1], 1)], -1), m=CUOIO, a=np.repeat(np.where(np.arange(7) % 2, 0.25, 0.85)[:, None], P.shape[1], 1), k=np.repeat(np.where(np.arange(7) % 2, 1.0, 0.45)[:, None], P.shape[1], 1), s=0.4); es.append(p.orienta(lambda m_: (m_ - V(0, 0.25, -0.8)) * V(1, 0.0, 1)))
    con = np.stack([X * 1.06, -0.10 - 1.36 * Q], 1); con = con[[0, 2, 4, 6, 7, 8, 9, 10, 11, 13, 15, 17]]; es.append(borgo.pietra(con, 0.045, 0.012, seme, TAVOLA, 0.4, 0.0, 0.0, 0.0, semplice=True).posa((0, -0.10, 0))); es.append(borgo.pietra(con, 0.045, 0.012, seme + 1, TAVOLA, 0.25, 0.0, 0.0, 0.0, semplice=True).posa((0, 0.02, 0)).piega(lambda x: x + np.stack([0 * x[:, 0], np.clip(-x[:, 2], 0, 3) * 0.41, 0 * x[:, 0]], 1)))
    es += [tornito([(0.09, -0.12), (0.065, 0.0), (0.040, 0.42), (0.034, 0.55), (0.001, 0.55)], 9, seme, FERRO, 0.5).posa((0, 0.02, -0.12), (90, 0, 0)), tronco([(0, 0.62, -1.40), (0.02, 0.72, -1.78)], [0.030, 0.026], seme, 6, 1.0, 0.0, ("niente", "taglio"), 0.0, TAVOLA)]
    return unisci(es)


def sciabola(l=0.95, seme=0, a=0.0):
    """Una sciabola da caccia: un filo solo, la schiena spessa, appena curva. L'elsa nell'origine, la lama verso +z, il filo in giù."""
    t = np.linspace(0, 1, 9); w = 0.040 * np.where(t < 0.75, 0.80 + 0.35 * t, 1.06 * np.sqrt(np.clip(1 - ((t - 0.75) / 0.252) ** 2, 0, 1)) + 0.02); y = 0.10 * l * t ** 2; h = 0.0055; es = []
    for v in (-1, 1): P = np.stack([np.stack([np.full(9, v * h * 0.8), y + w * 0.55, t * l], 1), np.stack([np.full(9, v * h), y + w * 0.10, t * l], 1), np.stack([0 * t, y - w, t * l], 1)], 1); es.append(borgo._griglia(P, np.stack([np.repeat(t[:, None] * l, 3, 1), np.tile([0, 0.03, 0.06], (9, 1))], -1), m=FERRO, a=0.0, b=np.tile([0.4, 0.1, 1.0], (9, 1)), s=0.3).orienta(V(v, 0, 0)))
    es += [tornito([(0.001, -0.006), (0.050, -0.006), (0.054, 0.0), (0.050, 0.006), (0.001, 0.006)], 10, seme, BRONZO, 0.3).posa((0, 0.0, 0), (90, 0, 0)), tronco([(0, 0.0, 0.0), (0, -0.004, -0.13), (0, -0.022, -0.23)], [0.016, 0.017, 0.015], seme, 6, 0.2, 0.0, ("niente", "taglio"), 0.0, CUOIO).copia(a=a), tornito([(0.001, 0), (0.021, 0.005), (0.018, 0.022), (0.001, 0.026)], 7, seme, BRONZO, 0.3).posa((0, -0.022, -0.225), (-90, 0, 0))]; return unisci(es)


def vasca(lungo, r, seme):
    """La vasca per temprare: mezza canna gigante, coi suoi nodi, piena d'acqua nera. Lungo x, il fondo appena sopra terra."""
    M = []; g = np.linspace(-0.08, np.pi + 0.08, 9); x = np.linspace(-lungo / 2, lungo / 2, 7)
    for v, rr in ((1, r), (-1, r * 0.86)): P = np.stack([np.stack([np.full(9, q), r + 0.05 - rr * np.sin(g) * (1.05 if i in (2, 4) and v > 0 else 1.0), rr * np.cos(g) * (1.05 if i in (2, 4) and v > 0 else 1.0)], 1) for i, q in enumerate(x)]); M.append(borgo._griglia(P, np.stack([np.repeat((g * r)[None], 7, 0), np.repeat(x[:, None], 9, 1)], -1), True, m=CANNA, a=0.0, k=0.9 if v > 0 else 0.5, s=di(VIVA, np.random.default_rng(seme))).orienta(lambda m_, v=v: (m_ - V(0, r + 0.05, 0)) * V(0, v, v)))
    M.append(borgo._griglia(np.array([[(q, r * 0.92, w) for w in (-r * 0.84, 0, r * 0.84)] for q in (-lungo / 2, lungo / 2)]), np.zeros((2, 3, 2)), m=FERRO, a=0.0, s=0.1).orienta(V(0, 1, 0)))
    for v in (-1, 1): M += [tornito([(0.001, 0), (r * 0.99, 0), (r * 0.99, 0.02), (0.001, 0.02)], 16, seme, CANNA, 0.0).copia(s=di(VIVA, np.random.default_rng(seme))).posa((v * lungo / 2, r + 0.05, 0), (0, 0, 90)), masso((v * lungo * 0.36, 0.05, 0), (0.17, 0.13, r * 1.15), seme + v, 0.7, liv=1)]
    p = unisci(M); q = p.p[p.f]; p.f = p.f[(q[:, :, 1] < r + 0.075).all(1) | (p.m[p.f[:, 0]] == PIETRA)]; return p


def fucina():
    """La tana: una testa di tigre di roccia col mento per terra. La bocca è la porta, i denti la grata; sulla lingua sta l'incudine, in fondo alla gola la brace. Il fumo esce dalle narici."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(300); r_ = scolpito(_tana, (-4.3, -0.4, -3.35), (4.3, 5.1, 3.0), 0.125 if not L else 0.34, 9500 if not L else 700, luce=(0.08, 0.3, 0.9), seme=41); r_.k = r_.k * (1 - 0.86 * _gola(r_.p)); M += r_; M.conta("roccia")
    for v in (-1, 1):
        M += zanna([(v * 1.18, 2.30, 1.92), (v * 1.22, 1.75, 2.18), (v * 1.16, 1.25, 2.22), (v * 1.04, 0.88, 2.10)], 0.205, 301 + v, 0.04, 12, 12, radice=0.25); M += zanna([(v * 1.52, -0.10, 1.70), (v * 1.56, 0.45, 1.86), (v * 1.50, 0.92, 1.80), (v * 1.38, 1.22, 1.66)], 0.200, 311 + v, 0.04, 12, 12, radice=0.30)
        for i, (x, l) in enumerate(((0.20, 0.34), (0.52, 0.40), (0.84, 0.36))): M += zanna([(v * x, 2.20 - 0.10 * x, 2.10 - 0.10 * x), (v * x, 2.05 - l * 0.4, 2.20 - 0.10 * x), (v * x, 2.10 - l, 2.16 - 0.10 * x)], 0.095, 320 + i * 2 + v, 0.05, 8, 6, radice=0.08)
        for i, (x, l) in enumerate(((1.86, 0.55), (2.12, 0.38))): M += zanna([(v * x, -0.05, 1.45 - 0.35 * i), (v * x * 0.99, l * 0.6, 1.55 - 0.35 * i), (v * x * 0.95, l, 1.48 - 0.35 * i)], 0.13, 330 + i * 2 + v, 0.06, 8, 7, radice=0.1)
        q = np.linspace(0, 1, 9); C = np.stack([v * (1.08 + 0.94 * q), 2.97 + 0.42 * q + 0.03 * np.sin(q * 3.1), 1.80 - 0.66 * q], 1); M += borgo._griglia(np.stack([C + V(0, 0.030, 0) * np.sin(np.pi * q)[:, None], C - V(0, 0.030, 0) * np.sin(np.pi * q)[:, None]]), np.zeros((2, 9, 2)), m=LUCE, a=0.25, s=0.3).orienta(V(0, 0, 1)); M.lume(C[4] + V(0, 0, 0.35), 1.6, 0.45, 0.05)              # gli occhi chiusi: una fessura di brace
    M.conta("denti"); M += masso((0, 0.0, 1.55), (1.12, 0.17, 1.45), 340, 0.60, 5, (0, 0, 0), 0.05); fo = V(0, 0.0, -0.75)
    for i in range(11 if not L else 0): g = np.radians(-62 + 304 * i / 10 + 90); M += masso(fo + V(0.86 * np.cos(g), 0.28 + 0.05 * (i % 2), 0.80 * np.sin(g) * -1), (0.30, 0.34, 0.27), 350 + i, 0.95, 6, liv=1)                                                                                     # il focolare
    M += tornito([(0.90, 0.25), (0.62, 0.46), (0.30, 0.58), (0.001, 0.62)], 14, 361, CARBONE, 1.0, 0.05).posa(fo)
    for k in range(18 if not L else 5): g, q = rng.uniform(0, 6.28), 0.70 * np.sqrt(rng.random()); M += tornito([(0.001, 0.0), (0.115, 0.0), (0.085, 0.080), (0.001, 0.105)], 6, 362 + k, LUCE, rng.uniform(0.10, 0.62), 0.18).posa(fo + V(q * np.sin(g), 0.60 - 0.36 * q * q, q * np.cos(g)), (0, 40 * k, 0))
    for d, r, f in (((0, 1.35, 0.5), 5.0, 2.6), ((0, 0.95, 2.2), 5.5, 1.7), ((0, 1.2, 4.3), 5.5, 0.8), ((0, 2.1, 1.2), 3.5, 0.8)): M.lume(fo + V(*d), r, f, 0.2)
    M.conta("fuoco")
    if not L:
        M += mantice(370).posa((-0.98, 0.62, -0.45), (0, 118, 0)); M += mio(fen.incudine(371)).posa((0.42, 0.12, 2.18), (0, 24, 0), 0.92)
        M += tronco([fo + V(0.25, 0.72, 0.35), fo + V(0.75, 0.80, 1.55)], [0.022, 0.020], 372, 5, 0.5, 0.0, ("niente", "taglio"), 0.0, FERRO).copia(a=0.4); M += tronco([fo + V(0.10, 0.70, 0.0), fo + V(0.26, 0.722, 0.38)], [0.030, 0.024], 373, 5, 0.3, 0.0, ("punta", "niente"), 0.0, LUCE).copia(a=0.75)
        M += vasca(1.45, 0.27, 374).posa((3.02, 0, 2.38), (0, -12, 0)); M += fen.cesta(0.30, 0.36, 375, [tornito([(0.001, 0), (0.075, 0.005), (0.06, 0.06), (0.001, 0.08)], 5, 376 + j, CARBONE, 0.0, 0.2).posa((0.13 * np.sin(j * 2.4), 0.27, 0.13 * np.cos(j * 2.4)), (0, 50 * j, 0)) for j in range(7)]).posa((-2.55, 0, 2.45))
        # la rastrelliera delle lame, contro la guancia sinistra; la mola a destra
        for x in (-3.72, -2.92): M += canna([(x, 0, 2.52), (x + 0.02, 1.62, 2.18)], 0.034, 380 + int(x * 9), di(SECCA, rng), 0.36, 6, ("niente", "taglio"))
        for y, z in ((0.62, 2.40), (1.42, 2.24)): M += canna([(-3.86, y, z), (-2.78, y + 0.01, z)], 0.026, 384 + int(y * 9), di(SECCA, rng), 0.34, 6, ("taglio", "taglio"))
        for i, x in enumerate((-3.60, -3.38, -3.16, -2.98)): M += sciabola(0.98 - 0.05 * (i % 2), 386 + i, 0.2 + 0.25 * i).posa((0, 0, 0), (0, 0, 90)).posa((x, 1.50, 2.30), (84, 0, 0)) if i != 2 else fen.lancia(1.95, 390).posa((x, 0, 2.52), (-9, 0, 0))
        for i, (x, l) in enumerate(((-0.52, 0.42), (0.20, 0.36))): M += tronco([(x, 2.02, 2.24), (x + 0.02, 2.02 - l, 2.25)], [0.013, 0.012], 392 + i, 5, 0.4, 0.0, ("niente", "niente"), 0.0, TAVOLA); M += asse((0.045, 0.045, 0.095 - 0.02 * i), 394 + i, 0.012, m=FERRO, a=0.3).posa((x + 0.02, 1.99 - l, 2.25), (0, 20, 0))                                    # i martelli appesi fra i denti
        M += tornito([(0.05, -0.07), (0.36, -0.07), (0.375, -0.05), (0.375, 0.05), (0.36, 0.07), (0.05, 0.07)], 22, 396, PIETRA, 0.5, 0.008).posa((2.35, 0.62, 2.62), (0, 0, 90))
        for v in (-1, 1): M += canna([(2.35 + 0.16 * v, 0.0, 2.80), (2.35 + 0.14 * v, 0.72, 2.58)], 0.026, 397 + v, di(SECCA, rng), 0.3, 6, ("niente", "taglio")); M += canna([(2.35 + 0.16 * v, 0.0, 2.42), (2.35 + 0.14 * v, 0.72, 2.66)], 0.026, 399 + v, di(SECCA, rng), 0.3, 6, ("niente", "taglio"))
        M += tronco([(2.10, 0.62, 2.62), (2.62, 0.62, 2.62), (2.66, 0.50, 2.62), (2.78, 0.50, 2.62)], [0.014] * 4, 402, 5, 0.05, 0.0, ("taglio", "taglio"), 0.0, FERRO); M += tornito([(0.001, 0), (0.42, 0), (0.30, 0.16), (0.12, 0.27), (0.001, 0.30)], 10, 403, CARBONE, 0.0, 0.10).posa((-1.98, 0, 2.62), (0, 0, 0), 0.75)
    M.conta("attrezzi")
    for i, (x, z, h, r) in enumerate(((-0.55, -2.35, 3.6, 0.085), (0.35, -2.55, 4.5, 0.10), (1.25, -2.30, 3.2, 0.075), (-1.6, -2.35, 2.6, 0.07), (2.15, -1.95, 2.3, 0.06))):                                                                                     # il bambù cresciuto nelle crepe della nuca
        y0 = 2.9 - 0.5 * abs(x) * 0.6; b = V(x, y0, z); c = [tuple(b), (x + 0.10, y0 + h * 0.5, z - 0.05), (x + 0.35 * np.sign(x + 0.1), y0 + h, z + 0.15)]; M += canna(c, (r, r * 0.55), 410 + i, di(VIVA, rng), 0.42, 7 if not L else 5, ("niente", "taglio"))
        M += rametti(lambda j, r_, c=c: V(*c[1]) + (V(*c[2]) - V(*c[1])) * (0.15 + 0.85 * (j + r_.random()) / 5), (0, 0.5, 0.4), 420 + i, 5, (0.5, 0.9), "tigre_fucina", luce=0.0)
    annota("fumo", "tigre_fucina", (-0.55, 3.0, 2.62), (0.55, 3.0, 2.62)); M.conta("bambù"); return M.finisci(0.10, parla="tigre_fucina", togli="terra")


# ------------------------------------------------------------------ i banchi
def _banco(M, seme, fronte):
    """Il piano (tre tavole), i cavalletti di canna, e davanti una bassa palizzata di mezze canne col disegno `fronte`."""
    rng = np.random.default_rng(seme); L = borgo.leggera()
    for k in range(3): M += asse((1.80 + rng.uniform(-0.04, 0.06), 0.032, 0.148), seme + k, a=0.2 + 0.2 * k).posa((rng.uniform(-0.03, 0.03), 0.915 + 0.004 * k, 0.08 + 0.305 * k), (0, rng.uniform(-0.5, 0.5), 0))
    for i in range(26 if not L else 7):
        q = (i + 0.5) / (26 if not L else 7); x = -1.72 + 3.44 * q; M += canna([(x, -0.03, 0.70), (x + rng.uniform(-0.01, 0.01), 0.80 + rng.uniform(-0.02, 0.05), 0.68)], 0.064 if not L else 0.24, seme + 20 + i, di(SECCA, rng), 0.34, 7 if not L else 5, ("niente", "taglio"), nero=lambda p: fronte(p[:, 0], p[:, 1]))
    for v in (-1, 1): M += canna([(v * 1.62, 0.0, -0.10), (v * 1.62, 0.89, -0.02)], 0.050, seme + 60 + v, di(SECCA, rng), 0.36, 7, ("niente", "niente")); M += canna([(v * 1.74, 0.42, -0.16), (v * 1.74, 0.44, 0.78)], 0.036, seme + 63 + v, di(SECCA, rng), 0.36, 6, ("taglio", "taglio"))
    M += canna([(-1.86, 0.58, 0.765), (1.86, 0.60, 0.765)], 0.036, seme + 66, di(SECCA, rng), 0.40, 6, ("taglio", "taglio"))


def elmo(seme=0):
    """Un elmo di cuoio e ferro con due orecchie tonde."""
    es = [tornito([(0.148, 0.0), (0.156, 0.05), (0.146, 0.11), (0.112, 0.175), (0.058, 0.212), (0.001, 0.222)], 12, seme, FERRO, 0.2, schiaccia=(0.92, 1.10)), tornito([(0.157, 0.0), (0.176, 0.008), (0.172, 0.034), (0.154, 0.036)], 12, seme, BRONZO, 0.35, schiaccia=(0.92, 1.10))]
    for v in (-1, 1): es.append(tornito([(0.001, 0), (0.044, 0.0), (0.048, 0.018), (0.034, 0.030), (0.001, 0.026)], 9, seme + v, CUOIO, 0.85).posa((v * 0.095, 0.185, 0.02), (72, v * 18, -v * 26)))
    return unisci(es)


def banco_armi():
    """Il banco delle armi: due zanne grandi piantate nei massi, e tesa fra le punte una pelle a strisce che fa ombra. Sul banco sciabole, coltelli, elmi con le orecchie; di fianco lance e archi."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(500); _banco(M, 500, Pennellate(sum((pennello((-1.8 + 0.72 * i, 0.95), (-1.45 + 0.72 * i, 0.12), 0.10, 0.12) for i in range(5)), []))); M.conta("banco")
    for v in (-1, 1): M += zanna([(v * 1.96, -0.1, -0.52), (v * 2.16, 0.95, -0.60), (v * 2.18, 2.05, -0.58), (v * 1.92, 2.95, -0.50), (v * 1.42, 3.52, -0.36)], 0.215, 510 + v, 0.04, 14, 18, radice=0.55); M += masso((v * 1.98, 0.08, -0.50), (0.42, 0.30, 0.36), 513 + v, 0.75, liv=1); M += masso((v * 1.72, 0.03, -0.72), (0.24, 0.17, 0.20), 516 + v, 0.6, liv=1); M += canna([(v * 1.92, 0.0, 0.74), (v * 1.96, 2.52, 0.86)], 0.046, 519 + v, di(SECCA, rng), 0.40, 7, ("niente", "taglio"))
    M.conta("zanne"); u = np.linspace(-1, 1, 33 if not L else 13); w = np.linspace(0, 1, 17 if not L else 7); U, W = np.meshgrid(u, w); largo = 1.62 + 0.30 * np.cos(2 * np.pi * W) + 0.06 * np.sin(W * 9); X = U * largo; Z = -0.52 + 1.66 * W + 0.05 * np.sin(U * 5 + 1) * (W > 0.95) + 0.12 * (np.abs(U) > 0.98) * np.sin(W * 7); Y = 3.18 - 0.66 * W - 0.20 * (1 - U ** 2) * np.sin(np.pi * W) - 0.03 * np.cos(U * 6)
    S = Pennellate(sum((pennello((v * (0.16 + 0.05 * (i % 2)), 0.16 + 0.33 * i + 0.05 * v), (v * (1.30 + 0.22 * ((i + v) % 2)), 0.05 + 0.36 * i), 0.082, 0.10 * v, (0.45, (v * 1.20, 0.27 + 0.34 * i)) if (i + v) % 3 == 0 else None, posa=0.35, punti=11) for i in range(5) for v in (-1, 1)), [])); M += tela(np.stack([X, Y, Z], -1), np.stack([X, W * 1.75], -1), S, 520, False, (0, 1, 0))                              # la pelle
    for v in (-1, 1):
        for q, b in (((v * 1.92, 3.12, -0.52), (v * 1.56, 3.32, -0.42)), ((v * 1.92, 2.52, 1.14), (v * 1.95, 2.50, 0.86))): M += corda([q, (V(*q) + V(*b)) / 2 + V(0, -0.03, 0), b], 0.012, 530 + v, 4, 0.2)
    q = np.linspace(0, 1, 7); M += tronco(np.stack([0.80 + 0.55 * np.sin(q * 1.4), 2.48 - 0.55 * q + 0.25 * q * q, 1.14 + 0.10 * np.sin(q * 3)], 1), [0.040, 0.036, 0.034, 0.033, 0.032, 0.030, 0.012], 533, 7, 0.05, 0.0, ("niente", "punta"), 0.0, CALCE).piega(lambda x: x); coda_ = M.pezzi[-1]; coda_.a = np.clip(0.5 + (0.03 - np.abs((coda_.p[:, 0] * 3.0) % 0.36 - 0.18) + 0.05) / 0.10, 0, 1); M.conta("pelle"); y = 0.955
    if not L:
        M += telo(np.stack(np.meshgrid(np.linspace(-0.55, 0.55, 5), np.linspace(-0.02, 0.86, 5)), -1)[:, :, [0, 0, 1]] * V(1, 0, 1) + V(-0.62, y + 0.012, 0), 540, 0.010, CUOIO, 0.8)
        for i, x in enumerate((-1.02, -0.78, -0.52, -0.28)): M += sciabola(0.80 if i % 2 else 0.72, 541 + i, 0.25 * i).posa((x, y + 0.045, 0.02 + 0.03 * (i % 2)), (0, 6 - 4 * i, 90))
        for i in range(4): M += sciabola(0.24, 546 + i, 0.8).posa((0.14 + 0.13 * i, y + 0.022, 0.42 + 0.03 * (i % 2)), (0, 180 + 8 * i, 90), 1.0)
        M += elmo(551).posa((0.92, y, 0.34), (0, 14, 0)); M += elmo(552).posa((1.40, y, 0.22), (0, -20, 0)); M += fen.scudo(553, 0.38).posa((-1.52, 1.30, 0.86), (84, 0, -8)); M += tornito([(0.05, 0), (0.08, 0.02), (0.085, 0.16), (0.075, 0.17), (0.06, 0.05), (0.001, 0.04)], 12, 554, CUOIO, 0.7).posa((1.62, y, 0.58))
        for i in range(6): g = i * 1.1; M += tronco([(1.62 + 0.03 * np.cos(g), y + 0.05, 0.58 + 0.03 * np.sin(g)), (1.62 + 0.085 * np.cos(g), y + 0.56, 0.58 + 0.085 * np.sin(g))], [0.006, 0.006], i, 4, 1.0, 0.0, ("niente", "niente"), 0.0, TAVOLA); c = V(1.62 + 0.08 * np.cos(g), y + 0.50, 0.58 + 0.08 * np.sin(g)); M += Pezzo(np.array([c, c + V(0.02, 0.09, 0.018), c + V(-0.02, 0.09, -0.018)]), [(0, 1, 2), (0, 2, 1)], np.zeros((3, 2)), m=STOFFA, a=0.0)
        for i in range(3): M += fen.lancia(2.05 + 0.12 * i, 560 + i, 0.0).posa((1.66 + 0.13 * i, 0, -0.62), (3 - i * 2, 0, -4 + 3 * i))
        q = np.linspace(-1, 1, 9)
        for x in (-1.70, -1.52): A = np.stack([x + 0 * q, 1.62 + 0.62 * q, -0.60 - 0.24 * (1 - q * q) + 0.10 * (np.abs(q) > 0.9)], 1); M += tronco(A, [0.008, 0.015, 0.018, 0.020, 0.022, 0.020, 0.018, 0.015, 0.008], 563 + int(x * 9), 6, 0.14, 0.0, ("punta", "punta"), 0.0, TAVOLA).copia(a=0.55); M += corda([A[0], A[-1]], 0.004, 565, 3, 0.1)
        M += canna([(-2.02, 2.06, -0.52), (-1.30, 2.06, -0.60)], 0.024, 566, di(SECCA, rng), 0.3, 6, ("taglio", "taglio"))
    M += lume_occhio((0.0, 2.16, 0.42), 0.34, 570, 0.60, M, True); M.lume((0, 1.75, 0.95), 3.6, 0.9, 0.15); M.lume((-1.1, 1.85, 0.6), 3.0, 0.5, 0.12); M.lume((1.1, 1.85, 0.6), 3.0, 0.5, 0.12); M.conta("merce"); return M.finisci(0.05, parla="tigre_banco_armi")


def banco_erbe():
    """Il banco delle erbe: le erbe stanno in canne segate, appese in fila dalla più lunga alla più corta, come un flauto; il tetto è di mezze canne. Sul banco ceste, il mortaio, la bilancia."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(600); _banco(M, 600, Pennellate(sum((pennello((-1.6 + 0.85 * i, 0.0), (-1.85 + 0.85 * i, 0.80), 0.085, 0.14) for i in range(5)), []))); M.conta("banco")
    for v in (-1, 1): M += canna([(v * 1.95, -0.05, -0.62), (v * 1.97, 3.12, -0.66)], 0.075, 610 + v, di(VIVA if v > 0 else GIALLA, rng), 0.44, 9, ("niente", "taglio"), (0, 0, 1), 35); M += canna([(v * 1.95, -0.05, 0.72), (v * 1.95, 3.52, 0.84)], 0.065, 613 + v, di(SECCA, rng), 0.42, 8, ("niente", "taglio"), (0, 0, 1), 35); M += canna([(v * 1.90, 2.86, -0.98), (v * 1.90, 3.42, 1.16)], 0.048, 616 + v, di(SECCA, rng), 0.42, 7, ("taglio", "taglio"))
    for y, z, r in ((2.90, -0.62, 0.055), (3.28, 0.83, 0.055)): M += canna([(-2.18, y, z), (2.18, y + 0.02, z)], r, 619 + int(z * 4), di(SECCA, rng), 0.46, 7, ("taglio", "taglio"))
    n = 25 if not L else 8
    for i in range(n):                                                                                                                             # il tetto: mezze canne, una sì e tre no a strisce
        x = -2.06 + 4.12 * (i + 0.5) / n; r = 2.06 / n * 1.06; a_ = np.linspace(0, np.pi, 5 if not L else 3); A = V(x, 2.95 + 0.02 * (i % 2), -1.02 - rng.uniform(0, 0.06)); B = V(x + rng.uniform(-0.02, 0.02), 3.49 + 0.02 * (i % 2), 1.18 + rng.uniform(0, 0.16)); P = np.stack([np.stack([A[0] + (B[0] - A[0]) * t + r * np.cos(a_), A[1] + (B[1] - A[1]) * t + r * 0.85 * np.sin(a_), np.full(len(a_), A[2] + (B[2] - A[2]) * t)], 1) for t in ((0, 0.35, 0.68, 1.0) if not L else (0, 1.0))]); q = P[:, :, 0]; d = np.minimum(np.abs((P[:, :, 2] + 0.5 * np.sin(q * 1.7) + 2) % 0.92 - 0.46), 0.4)
        M += borgo.griglia(P, np.stack([np.repeat((a_ * r)[None], len(P), 0), P[:, :, 2] + 3], -1), m=CANNA, a=np.clip(0.5 + (0.14 - d) / (2 * NERO), 0, 1), b=0.1, s=di((VIVA, GIALLA, SECCA)[i % 3], rng)).orienta(V(0, 1, 0))
    G = np.array([[(x, 2.93 + 0.54 * q, -1.0 + 2.16 * q) for x in np.linspace(-2.05, 2.05, 5)] for q in (0, 0.5, 1)]); M += borgo._griglia(G, np.stack([G[:, :, 0] * 2 + 5, G[:, :, 2] + 3], -1), m=PAGLIA, a=0.45, k=0.8, s=0.3).orienta(V(0, -1, 0)); M.conta("tetto"); y = 0.955
    for i in range(9):                                                                                                                             # il flauto: nove canne segate, ognuna con la sua erba
        x = -1.62 + 0.405 * i; l = 0.94 - 0.064 * i; r = 0.066 - 0.0022 * i; M += canna([(x, 2.92 - l, 0.83), (x + 0.01, 2.92, 0.83)], r, 630 + i, di(VIVA if i % 3 else GIALLA, rng), 0.40, 8 if not L else 5, ("taglio", "taglio"), (0, 0, 1), 28)
        if L: continue
        M += corda([(x, 3.28, 0.83), (x, 2.66, 0.80 + r)], 0.007, 640 + i, 3, 0.2)
        for j in range(5): g = j * 1.26 + i; h = rng.uniform(0.12, 0.26); d = V(np.cos(g) * 0.75, 0.62, np.sin(g) * 0.55 + 0.40); M += fen.foglia(rng.uniform(0.13, 0.22), float(np.clip((0.15, 0.55, 0.30, 0.8, 0.10, 0.65, 0.25, 0.9, 0.4)[i] + rng.normal(0, 0.06), 0, 1)), 650 + i * 9 + j).posa((0, 0, 0), verso(d, (np.cos(g), 0.1, np.sin(g)))).posa((x + r * 0.5 * np.cos(g), 2.90 + 0.09 * (j % 2), 0.83 + r * 0.5 * np.sin(g)))
        if i % 2 == 0:
            for j in range(3): M += tornito([(0.001, -0.020), (0.018, -0.008), (0.020, 0.008), (0.001, 0.020)], 5, 700 + i * 4 + j, STOFFA, (0.0, 0.5, 0.75, 0.25, 0.5)[i // 2]).posa((x + 0.05 * np.cos(j * 2.1), 3.08 + 0.05 * j, 0.92 + 0.03 * j))
    M.conta("flauto")
    if not L:
        for k, x in enumerate((-1.45, -0.95, 0.98, 1.46)):
            d = []
            for j in range(8):
                g, q = 2.4 * j, 0.058 * np.sqrt(j); p = V(q * np.sin(g), 0.155 + 0.012 * (j < 3), q * np.cos(g))
                if k == 0 and j < 6: d.append(mio(fen.fungo(730 + j, 0.052, 0.15 + 0.5 * (j % 2))).posa(p - V(0, 0.03, 0), (rng.uniform(-20, 20), 0, rng.uniform(-20, 20))))
                elif k == 1: d.append(canna([p - V(0.06, 0, 0.02), p + V(0.07, 0.02, 0.02)], 0.020, 740 + j, di(VIVA if j % 2 else GIALLA, rng), 0.05, 6, ("taglio", "punta")))                      # i germogli
                elif k == 2: d.append(fen.foglia(0.17, 0.10 + 0.08 * (j % 4), 750 + j).posa(p, (-20, 137 * j, 0)))
                elif k == 3: d.append(tornito([(0.001, -0.03), (0.026, 0.0), (0.001, 0.05)], 5, 760 + j, STOFFA, 0.5).posa(p, (rng.uniform(-40, 40), 0, rng.uniform(-40, 40))))
            M += fen.cesta(0.215, 0.20, 770 + k, d).posa((x, y + 0.02, 0.44), (16, 0, 0))
        M += [fen.giara(0.34, 775, True, a=0.0).posa((-0.50, y, 0.22)), fen.giara(0.27, 776, False, a=0.0).posa((-0.24, y, 0.15)), teiera(777).posa((0.64, y, 0.24), (0, 30, 0), 1.25)]
        M += [tornito([(0.05, 0.0), (0.045, 0.02), (0.075, 0.05), (0.098, 0.13), (0.088, 0.13), (0.062, 0.06), (0.001, 0.045)], 12, 778, PIETRA, 0.7).posa((-0.30, y, 0.52)), tronco([(-0.31, y + 0.05, 0.52), (-0.20, y + 0.24, 0.56)], [0.022, 0.014], 779, 6, 0.3, 0.0, ("taglio", "taglio"), 0.0, TAVOLA)]
        b = V(0.24, y, 0.50); M += [tornito([(0.075, 0.0), (0.060, 0.02), (0.014, 0.035), (0.011, 0.36), (0.022, 0.375), (0.001, 0.40)], 8, 780, BRONZO, 0.3).posa(b), tronco([b + V(-0.20, 0.375, 0), b + V(0, 0.350, 0), b + V(0.20, 0.335, 0)], [0.007, 0.011, 0.007], 781, 5, 0.2, 0.0, ("punta", "punta"), 0.0, BRONZO).copia(a=0.3)]
        for l_, h in ((-1, 0.375), (1, 0.335)): M += [corda([b + V(0.20 * l_, h, 0), b + V(0.20 * l_ + 0.05 * s_, h - 0.20, 0)], 0.0035, 782, 3, 0.3) for s_ in (-1, 1)]; M += tornito([(0.001, 0.0), (0.045, 0.006), (0.065, 0.026), (0.058, 0.026), (0.001, 0.010)], 9, 783, BRONZO, 0.25).posa(b + V(0.20 * l_, h - 0.225, 0))
        M += fen.cesta(0.27, 0.34, 785).posa((-2.02, 0, 0.16)); M += fen.sacco(786, 0.21, 0.42).posa((2.06, 0, 0.12)); M += gattino(787).posa((1.98, 0.40, 0.16), (0, 20, 0))
    M += lume_occhio((0.0, 2.30, 0.05), 0.32, 790, 0.62, M, True); M.lume((0, 1.8, 0.75), 3.6, 0.9, 0.15); M.lume((-1.1, 1.9, 0.5), 3.0, 0.5, 0.12); M.lume((1.1, 1.9, 0.5), 3.0, 0.5, 0.12); M.conta("merce"); return M.finisci(0.05, parla="tigre_banco_erbe")


# ------------------------------------------------------------------ la pagoda: la testa che ascolta; la sala: la tigre che dorme
def parete(G, y0, alto, S, vuoti=(), seme=0, colonne=120, righe=12, gonfia=0.10, sfasa=2.5):
    """Un muro di calce lungo un giro, da `y0` ad `alto` (un numero, o una funzione di x e z). `S`: le pennellate, in (metri del giro, altezza). `vuoti`: porte (u0, u1, fin dove), tagliate dal basso."""
    L = G.L; l = borgo.leggera(); us = np.linspace(-L / 2, L / 2, colonne if not l else max(int(colonne * 0.42), 20)); n = righe if not l else max(int(righe * 0.55), 4)
    for a, b, _ in vuoti: us = np.sort(np.concatenate([us[(np.abs(us - a) > 0.05) & (np.abs(us - b) > 0.05)], [a, b]]))
    x, z, nx, nz = G(us); su = alto(x, z) if callable(alto) else np.full(len(us), float(alto)); ys = np.linspace(0, 1, n); Y = y0 + (su[None] - y0) * ys[:, None]
    for u0, u1, y1 in vuoti: q = (us >= u0 - 1e-6) & (us <= u1 + 1e-6); k = max(int(n * 0.55), 3); Y[:, q] = np.concatenate([np.repeat(np.linspace(y0, y1, k)[:, None], q.sum(), 1), y1 + (su[None, q] - y1) * np.linspace(0, 1, n - k + 1)[1:, None]], 0)
    U = np.repeat(us[None], n, 0); X_, Z_ = np.repeat(x[None], n, 0), np.repeat(z[None], n, 0); g = gonfia * np.clip(1 - (Y - y0) / 1.9, 0, 1) ** 2 + 0.035 * (rumore(np.stack([X_.ravel(), Y.ravel(), Z_.ravel()], 1), 0.9, seme + 5).reshape(U.shape) - 0.5); P = np.stack([X_ + nx[None] * g, Y, Z_ + nz[None] * g], -1); A = np.maximum(S(U, Y), S(U - L * np.sign(U), Y))
    p = borgo._griglia(P, np.stack([np.clip(U + sfasa, -11.5, 50), Y + 12.0], -1), m=CALCE, a=A, s=0.35 + 0.1 * (seme % 5)); m_ = p.p[p.f].mean(1); u, _ = G.dove(m_[:, 0], m_[:, 2]); u = np.where(u > L / 2, u - L, u); via = np.zeros(len(p.f), bool)
    for u0, u1, y1 in vuoti: via |= (u > u0) & (u < u1) & (m_[:, 1] < y1)
    p.f = p.f[~via]; return p.orienta(lambda m_: m_ * V(1, 0, 1))


def tetto_giro(M, G, prof, da, a, seme, scura, larga=0.60, lunga=1.12, passo=0.52, alza=0.03, inclina=0.06):
    """Un tetto a gonna attorno a un giro: `prof(v)` → (quanto in fuori dal giro, a che altezza), v in metri giù per la falda da `da` ad `a`. Le file si allargano ai canti, dove ci vogliono più lastre."""
    l = borgo.leggera(); larga, lunga, passo = (larga, lunga, passo) if not l else (larga * 2.0, lunga * 1.35, passo * 1.8)
    def S(u, v): x, z, nx, nz = G(np.asarray(u, float)); o, y = prof(np.asarray(v, float)); return np.stack([x + nx * o, np.broadcast_to(y, np.shape(x)) + 0.0, z + nz * o], -1)
    for j, v in enumerate(np.arange(da, a, passo)):
        o = float(prof(np.array(v + lunga * 0.7))[0]); us, u = [], 0.0
        while u < G.L:
            _, _, nx, nz = (float(q) for q in G(np.array(u))); us.append(u); canto = min(abs(nx), abs(nz)) > 0.02; u += larga * 0.96 / ((1 + max(o, 0) / G.r) if canto else 1.0)
        for i, u in enumerate(us):
            _, _, nx, nz = (float(q) for q in G(np.array(u))); M += posa_su(lastra(lunga * (0.94 + 0.13 * ((i * 7 + j * 3) % 5) / 5), larga * (1.02 if min(abs(nx), abs(nz)) > 0.02 else 0.97), seme * 1000 + j * 100 + i, scura(u + (0.5 if j % 2 else 0) * larga, v)), S, u + (0.5 if j % 2 else 0.0) * larga * 0.9, v, ((i * 37 + j * 11) % 7 - 3) * 0.8, alza, inclina, (None, 0, float(prof(np.array(v))[1]) - 6.0, 0))
    n = 64 if not l else 20; w = np.linspace(da, a + lunga * 0.80, 5 if not l else 3); g = np.linspace(0, G.L, n + 1); P = np.stack([S(g, np.full(n + 1, q)) - V(0, 0.09, 0) for q in w]); M += borgo._griglia(P, np.stack([np.repeat(g[None], len(w), 0), np.repeat(w[:, None] + 12, n + 1, 1)], -1), m=TAVOLA, a=0.75, s=0.4, g=7).orienta(lambda m_: V(0, -1, 0))                          # sotto: il tavolato
    if not l:
        for u in np.arange(0.4, G.L, 0.95): M += canna([tuple(S(np.array(u), np.array(q)) - V(0, 0.14, 0)) for q in (da + 0.4, (da + a) / 2 + 0.3, a + lunga * 0.72)], 0.044, seme + int(u * 9), di(SECCA, np.random.default_rng(seme + int(u * 9))), 0.5, 5, ("niente", "taglio"))
    bordo = S(g, np.full(n + 1, a + lunga * 0.62)) - V(0, 0.16, 0); M += tronco(bordo, np.full(n + 1, 0.085), seme, 7 if not l else 4, 0.30 if not l else 1.2, 0.0, ("niente", "niente"), 0.0, CANNA, tondo=True).copia(s=di(SECCA, np.random.default_rng(seme))); b = M.pezzi[-1]
    if len(b.p): b.a = np.clip(0.5 + (0.20 - np.abs((G.dove(b.p[:, 0], b.p[:, 2])[0] * 1.0) % 1.45 - 0.72)) / (2 * NERO), 0, 1)                                                                                                                                                     # la canna della gronda, a fasce


_SEGNI_CALMA = Pennellate(sum((
    pennello((b * 0.085, 0.74), (b * 0.190, 0.36), 0.034, -0.10 * b) + pennello((b * 0.275, 0.76), (b * 0.500, 0.385), 0.040, -0.12 * b) + pennello((b * 0.500, 0.74), (b * 0.860, 0.350), 0.044, -0.12 * b)       # la fronte: archi che scendono sopra gli occhi
    + pennello((b * 1.62, 0.30), (b * 0.94, 0.12), 0.050, 0.10 * b, (0.45, (b * 1.05, 0.26))) + pennello((b * 1.62, 0.04), (b * 0.62, -0.13), 0.052, 0.12 * b, (0.45, (b * 0.88, 0.00))) + pennello((b * 1.58, -0.24), (b * 0.60, -0.315), 0.050, 0.12 * b, (0.4, (b * 0.80, -0.20)))   # le guance, a punta verso il muso
    + pennello((b * 1.45, -0.50), (b * 0.68, -0.50), 0.044, 0.08 * b) + pennello((b * 0.86, 0.80), (b * 1.16, 0.40), 0.046, 0.08 * b) + pennello((b * 1.62, 1.0), (b * 1.76, 0.30), 0.060, 0.08 * b) + pennello((b * 2.05, 1.0), (b * 1.96, -0.15), 0.065, 0.1 * b)
    + pennello((b * 2.45, 0.95), (b * 2.38, -0.4), 0.065, -0.1 * b) + pennello((b * 2.84, 1.0), (b * 2.80, -0.3), 0.060, 0.1 * b) for b in (-1, 1)), []))


def dipinto(f, mn, mx, passo, triangoli, netta=8.0, **altro):
    """Come `scolpito`, ma snellendo tiene i triangoli dove una striscia comincia o finisce: sulle parti piane, senza, gli orli venivano a scalini. `netta`: quanto è ripido il passaggio che si guarda."""
    vera = borgo.scolpisci_fine
    def fine(_, *a, **k):
        def g(p): d, e = f(p); z = np.zeros(len(p)); return d, {"gemma": np.clip(0.5 + (e["a"] - 0.5) * netta, 0, 1), "rupe": z}
        return vera(g, *a, **k)
    borgo.scolpisci_fine = fine
    try: return scolpito(f, mn, mx, passo, triangoli, **altro)
    finally: borgo.scolpisci_fine = vera


def minuta(p):
    """Le cose piccole di calce (gatti, orci, tazze, candele, tavole): la venatura a 22 dice allo shader che non hanno crepe né pezzi caduti, che sono da muro."""
    for q in (p if isinstance(p, list) else [p]): k = q.m == CALCE if np.ndim(q.m) else np.full(len(q.p), q.m == CALCE); q.uv = np.where(k[:, None], V(22.0, 0.0), q.uv)
    return p


def testa_calma(scala):
    """Una testa di tigre a occhi chiusi, larga due e alta uno e trenta (poi si ingrandisce: `scala` serve solo alle pennellate). Il mezzo nell'origine, guarda +z. È una maschera: piani larghi, la canna del naso piatta,
    l'arcata che pesa, la mascella forte. Sta ascoltando, non sorride."""
    def f(p):
        q = p.copy(); q[:, 0] = np.abs(q[:, 0]); x, y, z = q.T
        d = ellissoide(q, (0, 0.08, -0.18), (0.95, 0.60, 0.74)); d = fondi(d, ellissoide(q, (0, -0.50, -0.34), (0.80, 0.62, 0.52)), 0.20); d = fondi(d, ellissoide(q, (0, 0.26, 0.20), (0.70, 0.30, 0.44)), 0.12)                                                                # il cranio, il collo
        d = fondi(d, ellissoide(q, (0.58, -0.17, 0.22), (0.44, 0.34, 0.27), giro(1, 34)), 0.16); d = fondi(d, ellissoide(q, (0.0, -0.46, 0.22), (0.66, 0.24, 0.50)), 0.16)                               # la guancia, un piano largo; la mascella
        d = fondi(d, np.maximum(capsula(q, V(0, 0.44, 0.34), V(0, -0.19, 0.84), 0.215, 0.185), z * 0.62 + y * 0.785 - 0.545), 0.08)                                                                    # la canna del naso: larga, piatta
        d = fondi(d, ellissoide(q, (0, -0.35, 0.62), (0.45, 0.225, 0.33)), 0.10); d = fondi(d, ellissoide(q, (0.195, -0.375, 0.80), (0.245, 0.150, 0.190), giro(1, 16)), 0.07)                           # il muso, un blocco solo; i cuscinetti
        d = fondi(d, ellissoide(q, (0, -0.585, 0.66), (0.205, 0.110, 0.210)), 0.07); d = togli(d, capsula(q, V(0.50, -0.20, 0.62), V(0.80, -0.44, 0.30), 0.07, 0.03), 0.12)                                # il mento; sotto lo zigomo
        d = togli(d, ellissoide(q, (0.40, 0.085, 0.70), (0.235, 0.115, 0.150), giro(2, 14)), 0.05); d = fondi(d, ellissoide(q, (0.395, 0.095, 0.475), (0.215, 0.120, 0.150), giro(2, 14)), 0.02)               # l'orbita, e la palpebra calata
        d = fondi(d, catena(q, [(0.115, 0.150, 0.690), (0.28, 0.225, 0.600), (0.50, 0.285, 0.455), (0.73, 0.250, 0.250)], [0.080, 0.095, 0.090, 0.050], 0.03), 0.06)                                        # l'arcata: pesa, e scende verso il naso
        occhio = catena(q, [(0.170, -0.045, 0.725), (0.215, 0.000, 0.670), (0.30, 0.000, 0.620), (0.42, 0.022, 0.585), (0.54, 0.070, 0.520), (0.66, 0.135, 0.415), (0.75, 0.165, 0.30)], [0.018, 0.026, 0.032, 0.032, 0.030, 0.022, 0.010], 0.01)
        bocca = catena(q, [(0, -0.29, 1.00), (0.0, -0.40, 0.985), (0.08, -0.485, 0.95), (0.22, -0.525, 0.87), (0.37, -0.515, 0.74), (0.49, -0.485, 0.60)], [0.014, 0.018, 0.024, 0.026, 0.022, 0.012], 0.01); d = togli(d, occhio, 0.02); d = togli(d, bocca, 0.02)
        d = d + 0.010 * (rumore(p, 3.0, 61) - 0.5); az = np.arctan2(p[:, 0], p[:, 2] + 0.35) * 0.98; s = np.maximum(_SEGNI_CALMA.dentro(az, y), np.maximum(0.009 - occhio, 0.010 - bocca))
        s = np.where((np.abs(x) < 0.47) & (y < -0.10) & (z > 0.52) & (bocca > 0.03) & (occhio > 0.03), -0.05, s); return d, {"m": np.full(len(p), CALCE), "a": np.clip(0.5 + s * scala / (2 * NERO), 0, 1)}
    return f


def ciglia(gira, dove, K):
    """Gli occhi chiusi: una riga d'inchiostro che sporge dalla calce, grossa nel mezzo e a punta verso la tempia, perché si legga da lontano che dorme (o che ascolta)."""
    P = np.array([(0.160, -0.055, 0.735), (0.215, -0.004, 0.690), (0.30, -0.006, 0.655), (0.42, 0.016, 0.618), (0.54, 0.064, 0.552), (0.66, 0.130, 0.445), (0.79, 0.200, 0.290)]); r = np.array([0.012, 0.030, 0.044, 0.046, 0.040, 0.026, 0.004]); es = []
    for v in (-1, 1):
        q, w = curva([V(*p) * V(v, 1, 1) for p in P], list(r), 3 if not borgo.leggera() else 1); es.append(tronco(q, w, 7, 6 if not borgo.leggera() else 3, 0.05, 0.0, ("punta", "punta"), 0.0, CALCE).copia(a=1.0))
        for i, (k, l) in enumerate(((2, 0.10), (3, 0.13), (4, 0.13), (5, 0.10)) if not borgo.leggera() else ()): o = P[k] * V(v, 1, 1); es.append(tronco([o, o + V(0.25 * v, -0.55, 0.55) * l, o + V(0.70 * v, -0.80, 0.80) * l], [0.020, 0.013, 0.003], 8 + i, 4, 0.05, 0.0, ("niente", "punta"), 0.0, CALCE).copia(a=1.0))
    return unisci(es).posa((0, 0, 0), (0, 0, 0), K).posa(dove, gira)


def naso_testa(gira, dove, K):
    """Il naso di rame e la sua copia da lontano."""
    if borgo.leggera(): return tornito([(0.001, -0.10), (0.10, -0.09), (0.19, 0.02), (0.17, 0.09), (0.001, 0.12)], 6, 3, RAME, 0.15).posa((0, -0.215, 0.955), (-8, 0, 0), (1.0, 0.62, 0.55)).posa((0, 0, 0), (0, 0, 0), K).posa(dove, gira)
    return scolpito(naso_calmo, (-0.26, -0.40, 0.72), (0.26, -0.10, 1.10), 0.022, 1500, luce=(0.02, 0.06, 0.15), seme=62).posa((0, 0, 0), (0, 0, 0), K).posa(dove, gira)


def naso_calmo(p):
    """Il naso della testa calma, di rame battuto, posato in punta al muso."""
    q = p.copy(); q[:, 0] = np.abs(q[:, 0]); y = q[:, 1]; d = np.maximum(fondi(ellissoide(q, (0, -0.205, 0.935), (0.200, 0.085, 0.095)), ellissoide(q, (0, -0.285, 0.965), (0.085, 0.075, 0.065)), 0.05), y + 0.145)
    d = togli(d, capsula(q, V(0.090, -0.232, 1.040), V(0.185, -0.175, 0.95), 0.032, 0.016), 0.012); return d, {"m": np.full(len(p), RAME), "a": np.clip(0.10 + 0.9 * (rumore(p, 6.0, 5) - 0.45), 0, 1)}


def rovina(p, toppe=(), colate=(), piede=None, livello=0, salva=None):
    """Quel che il tempo fa a una maschera di calce. `toppe` (centro, raggi in metri): lì è caduta, e sotto si vedono le canne. `colate` (x, y, z, mezza larghezza, quanto scende, quanto): da lì la pioggia riga
    la calce; `piede` (y, y): verso il basso si sporca. `livello`: quanto è grande la maschera, cioè il pennello (0 la porta, 1 una testa di tre metri, 2 una statua).
    `salva` (centro, raggi): lì lo shader non ne fa cadere altra di suo (una toppa in punta al naso pare un porro).
    Sta nella venatura, che alla calce non serve: u = 34 + 16 volte i metri dentro la toppa (da 30 a 28 dove è salva), v = quanto cola (per otto) + 12 per livello."""
    q = p.m == CALCE if np.ndim(p.m) else np.full(len(p.p), p.m == CALCE); d = np.full(len(p.p), -0.25); w = np.zeros(len(p.p))
    for c, r in toppe: r = V(*np.broadcast_to(np.asarray(r, float), 3)); d = np.maximum(d, (1 - np.linalg.norm((p.p - V(*c)) / r, axis=1)) * r.min())
    for x, y, z, l, giu, *forte in colate: h = (y - p.p[:, 1]) / giu; w = np.maximum(w, np.clip(1.25 - np.abs(p.p[:, 0] - x) / l, 0, 1) * np.clip(h * 9, 0, 1) * np.clip(1.15 - h, 0, 1) * (p.p[:, 2] > z) * (forte[0] if forte else 1.0))
    if piede: w = np.maximum(w, 0.85 * np.clip((piede[1] - p.p[:, 1]) / (piede[1] - piede[0]), 0, 1))
    if livello: p.a = np.where(q, np.clip(0.5 + (np.broadcast_to(p.a, len(q)) - 0.5) * (1, 2.2, 4)[livello], 0, 1), p.a)                                              # le maschere piccole hanno strisce strette: si scrivono ingrandite, e lo shader lo sa
    u = 34 + 16 * np.clip(d, -0.25, 0.25)
    if salva: u = u - 2 * np.clip((1 - np.linalg.norm((p.p - V(*salva[0])) / V(*salva[1]), axis=1)) * 5, 0, 1) * (d < -0.22)
    p.uv = np.where(q[:, None], np.stack([u, 8 * np.clip(w, 0, 1) + 12 * livello], 1), p.uv); return p


def orecchio_rame():
    """Una delle due orecchie della pagoda (la destra; l'altra è la stessa allo specchio): una lastra di rame battuta, curva come una mano dietro l'orecchio, larga alla base e smussata in cima; dentro è lucida, dietro è
    dipinta di nero con la macchia bianca, come quelle vere. Gira sul perno, che sta nell'origine: il cavo guarda +z. Chi parla nella piazza se la trova davanti."""
    L = borgo.leggera(); es = []; n, k = (17, 13) if not L else (7, 9); t = np.linspace(-1, 1, n); H = 0.998 - 1.078 * (1 - np.linspace(0, 1, k)) ** 1.6
    def P(h, t, v): larga = 1.26 * np.clip(1 - (np.clip(h, 0, 1) * 0.985) ** 1.75, 0, 1) ** 0.62 * (0.86 + 0.14 * np.clip(h * 2.6 + 0.25, 0, 1)); x = t * larga; return np.stack([x + 0.46 * np.clip(h, 0, 1) ** 1.3, 0.20 + h * 1.66, 0.62 - 0.95 * np.cos(x * 0.95) + 0.34 * np.sin(np.clip(h, 0, 1) * 2.3) + 0.028 * np.cos(t * 14) * (v > 0) * (1 - abs(t) ** 6) + 0.035 * v + 0 * h], -1)
    for v in (1, -1):
        G = np.stack([P(np.full(n, h), t, v) for h in H]); T, Hh = np.meshgrid(t, H); es.append(borgo._griglia(G, G[:, :, :2], m=RAME if v > 0 else CALCE, a=np.clip(0.02 + 0.10 * (np.abs(T) > 0.9) + 0.25 * (Hh < 0.05), 0, 1) if v > 0 else 1.0, b=np.where(np.abs(T) > 0.95, 0.9, 0.15) if v > 0 else 0.1, k=0.75 + 0.25 * Hh, s=0.3).orienta(V(0, 0, v)))
    g = np.linspace(0, 2 * np.pi, 19 if not L else 9); giri = np.linspace(0.0, 1.0, 4 if not L else 2); G = np.stack([np.concatenate([P(np.array([0.50 + 0.27 * r_ * np.sin(w)]), np.array([0.50 * r_ * np.cos(w)]), -1) for w in g]) for r_ in giri]) - V(0, 0, 0.030); es.append(borgo._griglia(G, G[:, :, :2], m=CALCE, a=0.0, s=0.4).orienta(V(0, 0, -1)))            # dietro, la macchia bianca: è come un altro occhio
    bordo = [P(np.array([h]), np.array([-1.0]), 0)[0] for h in H] + [P(np.array([h]), np.array([1.0]), 0)[0] for h in H[::-1]]; es.append(tronco(np.array(bordo), np.full(len(bordo), 0.075), 3, 6 if not L else 4, 0.22 if not L else 0.7, 0.0, ("niente", "niente"), 0.0, CALCE).copia(a=1.0))
    if not L:
        for q in (-0.62, -0.31, 0.0, 0.31, 0.62): es.append(tronco([tuple(P(np.array([h]), np.array([q]), 1)[0] + V(0, 0, 0.012)) for h in (0.02, 0.25, 0.5, 0.72, 0.88 - 0.2 * abs(q))], [0.040, 0.036, 0.030, 0.022, 0.010], 5, 5, 0.3, 0.0, ("niente", "punta"), 0.0, RAME).copia(a=0.5))                                            # i raggi
        for h in (0.12, 0.34): g = np.linspace(-0.96, 0.96, 11); es.append(tronco(np.array([P(np.array([h]), np.array([q]), -1)[0] - V(0, 0, 0.02) for q in g]), np.full(11, 0.032), 7, 5, 0.2, 0.0, ("niente", "niente"), 0.0, FERRO).copia(a=0.5))
        for q in (-0.5, 0.5): es.append(tornito([(0.001, 0.13), (0.028, 0.125), (0.034, 0.05), (0.052, 0.0), (0.046, 0.0), (0.026, 0.05), (0.001, 0.10)], 9, 8, BRONZO, 0.2).posa(P(np.array([0.04]), np.array([q]), 1)[0] + V(0, -0.26, 0.10))); es.append(corda([P(np.array([0.04]), np.array([q]), 1)[0] + V(0, -0.13, 0.10), P(np.array([0.10]), np.array([q]), 1)[0] + V(0, 0, 0.03)], 0.007, 9, 3, 0.2))     # due campanelli
    es += [tornito([(0.30, -0.30), (0.34, -0.22), (0.34, -0.05), (0.24, 0.02), (0.15, 0.06), (0.12, 0.24), (0.001, 0.27)], 16 if not L else 8, 10, FERRO, 0.4), tornito([(0.40, -0.34), (0.44, -0.30), (0.44, -0.22), (0.40, -0.18), (0.30, -0.18)], 16 if not L else 8, 11, BRONZO, 0.4)]                                                                      # il perno
    M = Mucchio(); M += es; return M.finisci(0.05, terra=False, togli=False, lisce=1)


def coda_terra(punti, r0, r1, seme):
    """Una coda di calce ad anelli, distesa o arrotolata."""
    c, r = curva([V(*p) for p in punti], list(np.linspace(r0, r1, len(punti))), 5 if not borgo.leggera() else 2); c = np.array(c); r = np.array(r); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); n = int(l[-1] / 0.10) if not borgo.leggera() else 14; q = np.linspace(0, l[-1], n); C = np.stack([np.interp(q, l, c[:, j]) for j in range(3)], 1); R = np.interp(q, l, r); R[-1] *= 0.35; R[-2] *= 0.8
    p = tronco(C, R, seme, 10 if not borgo.leggera() else 6, 0.10 if not borgo.leggera() else 0.6, 0.02, ("niente", "punta"), 0.0, CALCE, tondo=True)
    if len(p.p): d = np.linalg.norm(p.p[:, None] - C[None], axis=2).argmin(1); w = l[-1] - q[d]; p.a = np.clip(0.5 + np.where(w < 0.55, 0.55 - w, 0.20 - np.abs(w % 0.98 - 0.49)) / (2 * NERO), 0, 1)
    return p


def tamburo(r, l, seme):
    """Il tamburo grande: un tronco scavato, le due pelli tirate coi lacci, e sulla pelle l'impronta di una zampa. Il mezzo nell'origine, la pelle guarda +z."""
    L = borgo.leggera(); lati = 26 if not L else 10; es = [tornito([(r * 0.93, -l), (r * 1.06, -l * 0.55), (r * 1.10, 0.0), (r * 1.06, l * 0.55), (r * 0.93, l)], lati, seme, TAVOLA, 0.55).posa((0, 0, 0), (90, 0, 0)), tornito([(r * 0.98, -0.10), (r * 0.985, 0.02), (r * 0.93, 0.045), (r * 0.5, 0.050), (0.001, 0.050)], lati, seme + 1, STOFFA, 0.0).posa((0, 0, l), (90, 0, 0)), tornito([(r * 0.98, -0.10), (r * 0.985, 0.02), (r * 0.93, 0.045), (0.001, 0.050)], lati, seme + 2, STOFFA, 0.0).posa((0, 0, -l), (-90, 0, 0))]
    if L: return unisci(es)
    zeta = l + 0.056; es.append(borgo.pietra([(0.31 * r * np.sin(q) * (1 + 0.16 * np.cos(q * 3)), 0.24 * r - 0.23 * r * np.cos(q) * (1 + 0.10 * np.cos(q * 3))) for q in np.linspace(0, 2 * np.pi, 15)[:-1]], 0.004, 0.002, seme, CARBONE, 0.0, 0.0, 0.0, semplice=True).posa((0, 0, zeta), (90, 0, 0)))
    for k, (x, y, w) in enumerate(((-0.40, 0.10, 0.105), (-0.15, 0.33, 0.115), (0.15, 0.33, 0.115), (0.40, 0.10, 0.105))): es.append(borgo.pietra([(x * r + w * r * 0.85 * np.sin(q), -(y * r + w * r * 1.15 * np.cos(q))) for q in np.linspace(0, 2 * np.pi, 11)[:-1]], 0.004, 0.002, seme + k, CARBONE, 0.0, 0.0, 0.0, semplice=True).posa((0, 0, zeta), (90, 0, 0)))
    for k in range(22): g0, g1 = 2 * np.pi * k / 22, 2 * np.pi * (k + 0.5) / 22; es.append(corda([(r * 1.00 * np.sin(g0), r * 1.00 * np.cos(g0), l - 0.06), (r * 1.115 * np.sin((g0 + g1) / 2), r * 1.115 * np.cos((g0 + g1) / 2), 0), (r * 1.00 * np.sin(g1), r * 1.00 * np.cos(g1), -l + 0.06)], 0.013, seme + k, 3, 0.5, CUOIO, 0.7))
    return unisci(es)


def pagoda():
    """La testa che ascolta: una tigre seduta, alta quattordici metri, che guarda la piazza. Le zampe davanti sono i pilastri del portico, dentro c'è il tamburo grande; sopra, il petto a strisce col ballatoio; in cima la
    testa a occhi chiusi, e le due orecchie di rame (`tigre_pagoda_orecchio`) che si voltano verso chi cammina. La coda le gira attorno ai piedi."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(700); G1 = Giro(3.95, 3.80, 1.15); G2 = Giro(2.95, 2.85, 1.0); q = []; u = 2.9
    while u < G1.L - 2.6: q += pennello((u, 5.0), (u + rng.uniform(0.4, 1.1), rng.uniform(1.2, 2.2)), rng.uniform(0.25, 0.32), rng.choice((-1, 1)) * 0.1, (0.42, (u + rng.uniform(-0.7, -0.3), rng.uniform(2.0, 2.9))) if rng.random() < 0.6 else None) + pennello((u + 0.75, 0.4), (u + rng.uniform(0.9, 1.4), rng.uniform(1.7, 2.5)), 0.21, 0.1); u += rng.uniform(1.5, 1.9)
    for v in (-1, 1): q += pennello((v * 2.35, 4.9), (v * 2.75, 2.6), 0.20, 0.1 * v)
    M += parete(G1, 0.42, 4.9, Pennellate(q), ((-1.95, 1.95, 3.95),), 1, 140, 14); M.conta("muro"); q = []; u = 0.55
    for v in (-1, 1):
        for i in range(8): u = 0.55 + 1.32 * i; q += pennello((v * u, 8.4), (v * (u + rng.uniform(0.2, 0.7)), rng.uniform(6.0, 6.6)), rng.uniform(0.20, 0.26), 0.1 * v, (0.45, (v * (u - 0.35), 6.9)) if i % 3 == 1 else None)
    M += parete(G2, 5.2, 8.6, Pennellate(q), (), 2, 96, 11, 0.0); M.conta("petto")
    # il piede: un letto di massi, il pavimento, tre gradini fra le zampe
    for i in range(44 if not L else 0):
        u = Giro(4.35, 4.25, 1.3).L * i / 44; x, z, nx, nz = (float(t) for t in Giro(4.35, 4.25, 1.3)(np.array(u))); r = rng.uniform(0.36, 0.52)
        if z > 3.6 and abs(x) < 2.1: continue
        M += masso((x, 0.12, z), (r * 1.1, r * 0.95, r * 0.9), 1500 + i, rng.uniform(0.55, 0.95), liv=1)
    P = np.array([[(x, 0.47, z) for x in np.linspace(-3.9, 3.9, 5)] for z in np.linspace(-3.7, 4.1, 5)]); M += borgo._griglia(P, P[:, :, [0, 2]], m=TAVOLA, a=0.35, s=0.4).orienta(V(0, 1, 0))
    for i, (z, y, w) in enumerate(((4.82, 0.13, 2.35), (4.48, 0.27, 2.20), (4.14, 0.41, 2.05))): M += borgo.pietra([(-w, -0.20), (w, -0.22), (w + 0.05, 0.19), (-w - 0.04, 0.21)], 0.17, 0.035, 1560 + i, PIETRA, 0.50 + 0.1 * i, 0.01, 0.05, 0.5).posa((0, y - 0.15, z))
    for v in (-1, 1): M += zampa((v * 3.32, 0, 3.72), v * 5, 720 + v) .posa((0, 0, 0), (0, 0, 0), 1.0) if False else scolpito(_zampa, (-0.75, -0.15, -1.15), (0.75, 3.3, 1.05), 0.055 if not L else 0.16, 2300 if not L else 150, luce=(0.05, 0.15, 0.4), seme=31).posa((v * 3.32, 0, 3.55), (0, v * 5, 0), (1.42, 1.58, 1.30))
    for v in (-1, 1):
        for i in range(4 if not L else 0): u = (-0.345 + 0.23 * i) * 1.42; z = (0.80 - 0.35 * (u / 1.42) ** 2) * 1.30; c, s_ = np.cos(np.radians(v * 5)), np.sin(np.radians(v * 5)); w = lambda a, y, b: (v * 3.32 + a * c + b * s_, y, 3.55 - a * s_ + b * c); M += zanna([w(u, 0.30, z - 0.08), w(u, 0.30, z + 0.10), w(u, 0.10, z + 0.25), w(u, -0.05, z + 0.30)], 0.082, 730 + i + v, 0.35, 7, 8, m=FERRO, solchi=0.0)
    M.conta("piede, zampe")
    # il portico: il tamburo sul suo cavalletto, il fondo di tavole, le canne che reggono l'architrave
    for v in (-1, 1): Q = np.array([[(v * 1.97, y, z) for z in (3.85, 1.6, -0.6)] for y in (0.45, 2.2, 4.0)]); M += borgo._griglia(Q, Q[:, :, [2, 1]], m=TAVOLA, a=0.7, s=0.2, k=0.8).orienta(V(-v, 0, 0)); M += canna([(v * 1.86, 0.45, 3.86), (v * 1.88, 4.05, 3.86)], 0.13, 740 + v, di(SECCA, rng), 0.55, 9 if not L else 6, ("niente", "niente"), nero=lambda p: np.clip(0.5 + (0.16 - np.abs(p[:, 1] % 1.05 - 0.5)) / (2 * NERO), 0, 1))
    Q = np.array([[(x, y, -0.6) for x in (-2, -0.7, 0.7, 2)] for y in (0.45, 2.2, 4.0)]); M += borgo._griglia(Q, Q[:, :, :2], m=TAVOLA, a=0.85, s=0.7, k=0.8).orienta(V(0, 0, 1)); Q = np.array([[(x, 4.0, z) for x in (-2, 0, 2)] for z in (3.85, 1.6, -0.6)]); M += borgo._griglia(Q, Q[:, :, [0, 2]], m=TAVOLA, a=0.8, s=0.5, k=0.7).orienta(V(0, -1, 0))
    M += canna([(-2.35, 4.02, 3.92), (2.35, 4.04, 3.92)], 0.135, 745, di(SECCA, rng), 0.60, 9 if not L else 6, ("taglio", "taglio")); M += tamburo(1.32, 0.80, 750).posa((0, 2.30, 1.35), (-6, 0, 0))
    for v in (-1, 1):
        M += tronco([(v * 1.45, 0.45, 2.10), (v * 0.85, 1.35, 1.45), (v * 0.20, 2.1, 0.75)], [0.11, 0.10, 0.09], 760 + v, 7 if not L else 5, 0.4, 0.05, ("niente", "niente"), 0.0, TAVOLA); M += tronco([(v * 1.45, 0.45, 0.55), (v * 0.85, 1.35, 1.20), (v * 0.20, 2.1, 1.95)], [0.11, 0.10, 0.09], 763 + v, 7 if not L else 5, 0.4, 0.05, ("niente", "niente"), 0.0, TAVOLA)
        if not L: M += tronco([(v * 1.62, 0.5, 2.95), (v * 1.70, 1.45, 2.80)], [0.030, 0.038], 766 + v, 6, 0.3, 0.0, ("taglio", "taglio"), 0.0, TAVOLA); M += tornito([(0.001, -0.10), (0.085, -0.05), (0.095, 0.03), (0.06, 0.10), (0.001, 0.12)], 9, 768 + v, CUOIO, 0.6).posa((v * 1.70, 1.50, 2.79)); M += lume_occhio((v * 1.05, 3.05, 3.55), 0.27, 770 + v, 0.65, M, True)
    M.conta("portico")
    prof1 = lambda v: (-1.30 + 0.87 * v - 0.030 * v * v, 5.95 - 0.16 * v - 0.110 * v * v); tetto_giro(M, Giro(4.35, 4.20, 1.65), prof1, 0.0, 2.75, 780, lambda u, v: 0.22 + 0.72 * float(abs((u * 0.36 + 0.09 * v * np.sin(u)) % 1.0 - 0.5) < 0.13)); prof2 = lambda v: (-0.55 + 0.90 * v, 8.95 - 0.20 * v - 0.16 * v * v); tetto_giro(M, Giro(3.10, 3.00, 1.25), prof2, 0.0, 1.10, 790, lambda u, v: 0.22 + 0.72 * float(abs((u * 0.40) % 1.0 - 0.5) < 0.14), 0.56, 0.98); M.conta("tetti")
    # il ballatoio e le feritoie accese
    for y in (6.05, 6.50) if not L else (6.50,):
        g = np.linspace(0, 1, 41 if not L else 17); GG = Giro(3.42, 3.32, 1.1); P = GG.punto(g * GG.L, y); M += tronco(P, np.full(len(P), 0.045), 800, 6 if not L else 4, 0.45 if not L else 1.4, 0.0, ("niente", "niente"), 0.0, CANNA, tondo=True).copia(s=di(SECCA, rng))
    for i in range(24 if not L else 0): GG = Giro(3.42, 3.32, 1.1); M += canna([tuple(GG.punto(np.array(GG.L * i / 24), 5.55)), tuple(GG.punto(np.array(GG.L * i / 24), 6.62))], 0.036, 805 + i, di(SECCA if i % 3 else GIALLA, rng), 0.36, 5, ("niente", "taglio"))
    for u, w in ((0.0, 0.62), (-1.55, 0.36), (1.55, 0.36), (G2.L / 4 + 0.02, 0.50), (-G2.L / 4 - 0.02, 0.50), (G2.L / 2 - 1.2, 0.40), (-G2.L / 2 + 1.2, 0.40)):
        x, z, nx, nz = (float(t) for t in G2(np.array(u))); lato = V(nz, 0, -nx); c = V(x, 7.15, z) + V(nx, 0, nz) * 0.05; t = np.linspace(-1, 1, 9 if not L else 5); arco = 0.10 * (1 - t ** 2); h = 0.13 * np.sqrt(np.clip(1 - t ** 4, 0, 1)) + 0.012; su, giu = (c + lato * (w * t)[:, None] + V(0, 1, 0) * (arco + h)[:, None], c + lato * (w * t)[:, None] + V(0, 1, 0) * (arco - h)[:, None]); M += borgo._griglia(np.stack([giu, su]), np.stack([np.stack([t * w, -h], 1), np.stack([t * w, h], 1)]), m=CARTA, a=0.0, s=(0.13 + 0.37 * abs(u)) % 1, g=3).orienta(V(nx, 0, nz)); b = np.concatenate([su, giu[::-1], su[:1]]) + V(nx, 0, nz) * 0.03; M += tronco(b, np.full(len(b), 0.038), 830, 5 if not L else 3, 0.12 if not L else 0.5, 0.0, ("niente", "niente"), 0.0, TAVOLA, tondo=True).copia(a=1.0); M.lume(c + V(nx, 0, nz) * 0.6, 2.6, 0.55, 0.2)
    M.conta("ballatoio"); C, K = V(0, 11.10, 0.55), V(3.35, 3.20, 3.05); R0 = ruota((5, 0, 0)); h_ = lambda x, y, z: C + R0 @ (V(x, y, z) * K)                                     # la testa: dal mezzo suo ai metri
    t_ = dipinto(testa_calma(3.2), (-1.15, -1.02, -1.0), (1.15, 0.78, 1.12), 0.036 if not L else 0.045, 20000 if not L else 12500, luce=(0.03, 0.10, 0.3), seme=61).posa((0, 0, 0), (0, 0, 0), K).posa(C, R0)
    M += rovina(t_, [(h_(-0.72, -0.20, 0.42), (0.95, 0.62, 0.9)), (h_(0.86, -0.42, 0.22), (0.75, 0.55, 0.9)), (h_(0.33, 0.34, 0.56), (0.62, 0.30, 0.8)), (h_(-0.42, -0.52, 0.55), (0.55, 0.28, 0.8))],
                [(v * 0.42 * 3.35, 11.00, 0.6, 0.75, 1.9) for v in (-1, 1)] + [(v * 0.12 * 3.35, 10.0, 0.6, 0.40, 1.1) for v in (-1, 1)], None, 1, (h_(0, -0.10, 0.70), V(0.62, 0.52, 0.8) * K)); M += naso_testa(R0, C, K) + ciglia(R0, C, K); M.conta("testa")
    rx, ry, rz = 3.27, 2.06, 2.62; Cm = C + V(0, 0.16, -0.55); L1 = 1.52 * (rx + ry) / 2                                                                                                      # il mantello: una calotta, e dietro una gonna che scende fino al tetto
    def manto(g, v): t = np.clip(v / L1, 0, 1) * np.pi / 2; giu = np.maximum(np.asarray(v, float) - L1, 0); a = np.sin(t) + giu * 0.085; return np.stack(np.broadcast_arrays(Cm[0] + rx * a * np.sin(g), Cm[1] + np.cos(t) * ry - giu, Cm[2] + rz * a * np.cos(g)), -1)
    bordo_ = lambda v: 0.0 if v < 1.05 else min(0.60 + (v - 1.05) * 0.46, 1.60)                                                                                                    # fin dove arriva la fronte, scoperta
    larga, lunga, passo = (0.56, 1.02, 0.46) if not L else (1.10, 1.35, 0.85); segni = lambda g, v: 0.22 + 0.72 * float(abs((abs(g) * 1.9 + 0.13 * v) % 1.0 - 0.5) < 0.16)
    for j, v in enumerate(np.arange(0.55, 5.4, passo)):
        R = max(float(np.linalg.norm(manto(1.2, v + lunga * 0.6)[[0, 2]] - Cm[[0, 2]])), 0.5); n = max(int(2 * np.pi * R / (larga * 0.95)), 5); fronte = bordo_(v)
        for i in range(n):
            g = (2 * np.pi * (i + 0.5 * (j % 2)) / n + np.pi) % (2 * np.pi) - np.pi
            if abs(g) < fronte: continue
            M += posa_su(lastra(lunga * (0.94 + 0.13 * ((i * 7 + j * 3) % 5) / 5), larga * 1.02, 79000 + j * 100 + i, segni(g, v)), lambda u, w, R=R: manto(np.asarray(u, float) / R, w), g * R, v, ((i * 37 + j * 11) % 7 - 3) * 0.8, 0.03, 0.07, (None, *(Cm - V(0, 1.0, 0))))
    for i, v in enumerate(np.linspace(-1.02, 4.4, 10 if not L else 4)): c = manto(0.0 if v < 0 else np.pi, abs(v)); r = 0.36 - 0.016 * i; M += masso(c + V(0, 0.06 * max(1 - abs(v) / 3, 0), -0.04 * (v > 2)), (r * 1.1, r * 0.66, r * 0.80), 1480 + i, 0.10, 6, (np.degrees(np.clip(v / L1, -1, 1) * np.pi / 2) * -1, 0, 0), 0.08, 1)      # la spina
    vv = np.concatenate([np.linspace(4.05, 1.55, 9 if not L else 4), [1.42, 1.36]]); orlo = [manto(-(bordo_(v) - 0.10), v + 0.10) for v in vv] + [manto(bordo_(v) - 0.10, v + 0.10) for v in vv[::-1]]; orlo = np.array(orlo) + (np.array(orlo) - Cm) * 0.022             # e l'orlo del mantello: una canna curva, a fasce, come sui timpani delle case
    M += canna([tuple(q) for q in orlo], 0.105, 1470, di(SECCA, rng), 0.42, 8 if not L else 5, ("taglio", "taglio"), nero=lambda p: np.clip(0.5 + (0.20 - np.abs((np.abs(p[:, 0]) + p[:, 1] * 0.6) % 1.15 - 0.55)) / (2 * NERO), 0, 1)); M.conta("mantello")
    for v in (-1, 1):                                                                                                                                                # la gorgiera: canne chiare e canne bruciate, che scendono dalle guance
        for strato_ in range(2):
            nn = (9, 8)[strato_] if not L else 4
            for i in range(nn):
                h = (i + 0.5 * strato_) / (nn - 0.5); g = np.radians(-82 + 74 * h); l = 0.95 + 0.50 * np.sin(np.pi * h) + 0.28 * strato_ + rng.uniform(-0.1, 0.1); b_ = h_(v * (0.60 + 0.30 * np.sin(np.pi * (0.15 + 0.55 * h))), -0.62 + 0.62 * h, 0.12 - 0.12 * strato_); d_ = V(v * np.cos(g), np.sin(g), -0.05); r = rng.uniform(0.085, 0.112); da = 0.30 if (i + strato_) % 4 == 1 else 0.78
                M += canna([b_, b_ + d_ * l * 0.5 + V(0, 0.03, 0.03), b_ + d_ * l + V(0, -0.05, -0.06)], (r, r * 0.78), 1500 + i + 40 * (v > 0) + 100 * strato_, di(SECCA, rng), 0.36, 7 if not L else 5, ("niente", "taglio"), (0, 0.1, 1), rng.uniform(56, 66), lambda q, b_=b_, l=l, da=da: np.clip(0.5 + (np.linalg.norm(q - b_, axis=1) - l * da) * 2.0, 0, 1))
        for i, (y, x, su, l) in enumerate(((-0.30, 0.34, 0.30, 2.0), (-0.38, 0.38, 0.02, 2.4), (-0.45, 0.34, -0.30, 2.0))): q = np.linspace(0, 1, 7); o = h_(v * x, y, 0.86); M += tronco(np.stack([o[0] + v * l * q, o[1] + su * q * 1.5 - 0.34 * q ** 2.2, o[2] + 0.30 * q - 1.1 * q ** 2], 1), np.linspace(0.040, 0.010, 7), 1560 + i, 5 if not L else 3, 0.4, 0.0, ("niente", "punta"), 0.0, FERRO)
    M.conta("gorgiera, baffi")
    for v in (-1, 1): p_ = manto(v * 1.70, 2.12); M += tornito([(0.62, -0.42), (0.66, -0.05), (0.52, 0.12), (0.36, 0.20), (0.001, 0.22)], 14 if not L else 7, 840 + v, FERRO, 0.5).posa(p_, (0, 0, -v * 26)); annota("orecchie", "tigre_pagoda", tuple(p_ + V(v * 0.24, 0.18, 0)))
    M += coda_terra([(0.4, 0.55, -4.15), (-1.6, 0.42, -4.62), (-3.5, 0.36, -4.45), (-4.55, 0.36, -3.3), (-4.62, 0.36, -1.2), (-4.55, 0.38, 0.9), (-4.62, 0.52, 2.2), (-4.45, 0.95, 2.95), (-4.20, 1.30, 3.05)], 0.40, 0.27, 850); M.conta("coda, perni")
    if not L:                                                                                                                                                              # gli allievi: ognuno lascia il suo graffio sulla tavola; il palo per i colpi
        M += asse((0.62, 1.05, 0.035), 860, m=TAVOLA, a=0.25).posa((2.92, 2.05, 4.72), (-7, 0, 2)) if False else asse((0.55, 0.95, 0.035), 860, m=TAVOLA, a=0.2).posa((4.12, 1.55, 1.2), (0, 90, 0))
        for i in range(5):
            for j in range(2):
                for k in range(4): y = 2.25 - 0.34 * i; z = 1.44 - 0.50 * j - 0.055 * k; M += borgo._griglia(np.array([[(4.17, y, z - 0.010), (4.17, y, z + 0.010)], [(4.17, y - 0.20, z - 0.032), (4.17, y - 0.20, z - 0.018)]]), np.zeros((2, 2, 2)), m=CARBONE, a=0.0).orienta(V(1, 0, 0)) if (i * 2 + j) < 9 else borgo.vuoto()
        M += tronco([(4.55, 0.0, 2.35), (4.55, 1.75, 2.35)], [0.12, 0.11], 870, 8, 0.4, 0.04, ("niente", "taglio"), 0.0, TAVOLA)
        for h in (0.72, 0.80, 0.88, 0.96, 1.30, 1.38, 1.46): g = np.linspace(0, 2 * np.pi, 11); M += corda(np.stack([4.55 + 0.145 * np.sin(g), h + 0.012 * np.sin(g), 2.35 + 0.145 * np.cos(g)], 1), 0.040, 871, 4, 0.2)
    for d, r, f in (((0, 2.6, 3.0), 4.5, 1.5), ((0, 1.2, 4.8), 4.5, 0.8), ((-1.2, 3.2, 1.0), 4.0, 1.0), ((1.2, 3.2, 1.0), 4.0, 1.0), ((0, 5.4, 5.6), 7.0, 0.35), ((0, 9.3, 5.2), 6.5, 0.45)): M.lume(d, r, f, 0.25)
    M.conta("allievi"); return M.finisci(0.11, parla="tigre_pagoda", togli="terra")


def sala():
    """La tigre che dorme: un edificio lungo e basso, sdraiato su un fianco. La testa posa sulle zampe accanto alla porta, gli occhi sono chiusi (e le finestre pure: due fessure ad arco), la coda le torna davanti. Ci si
    riuniscono in tanti: davanti alla porta ci sono tutte le loro ciabatte, e una ciotola per lei."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(900); G = Giro(3.95, 2.42, 0.85); XM, Z0, GR = 4.72, 3.42, 2.42; fz = 1.20
    dorso = lambda x: 3.98 + 0.52 * np.exp(-((np.asarray(x, float) + 2.5) / 1.35) ** 2) + 0.40 * np.exp(-((np.asarray(x, float) - 1.7) / 1.15) ** 2) - 0.55 * np.clip(np.asarray(x, float) - 2.9, 0, 9) ** 1.2 * 0.5 - 0.45 * np.clip(-np.asarray(x, float) - 3.4, 0, 9)
    def S(x, v, al=0.0): x, v = np.broadcast_arrays(np.asarray(x, float), np.asarray(v, float)); fi = np.clip(np.abs(v) / 4.05, 0, 1.12) * fz; c = dorso(x); return np.stack([x, c - (c - GR) * (1 - np.cos(fi)) / (1 - np.cos(fz)) + al, np.sign(v) * (Z0 + al) * np.sin(fi) / np.sin(fz)], -1)
    def sotto(x, z): fi = np.arcsin(np.clip(np.abs(z) / Z0 * np.sin(fz), 0, 0.999)); c = dorso(x); return c - (c - GR) * (1 - np.cos(fi)) / (1 - np.cos(fz)) - 0.10
    q = []; u = -G.L / 2 + 0.4
    while u < G.L / 2 - 0.4:
        if not -1.9 < u < 0.2: q += pennello((u, 4.3), (u + rng.uniform(0.35, 0.9), rng.uniform(0.6, 1.4)), rng.uniform(0.22, 0.28), rng.choice((-1, 1)) * 0.1, (0.42, (u - rng.uniform(0.25, 0.5), rng.uniform(1.5, 2.0))) if rng.random() < 0.5 else None)
        u += rng.uniform(1.0, 1.35)
    porta_ = (-1.85, 0.05, 2.12); M += parete(G, 0.12, sotto, Pennellate(q), (porta_,), 3, 130, 13); M.conta("muri")
    for i in range(40 if not L else 0):
        u = G.L * (i + 0.5) / 40; w = u if u < G.L / 2 else u - G.L
        if -2.1 < w < 0.3: continue
        x, z, nx, nz = (float(t) for t in G(np.array(u))); r = rng.uniform(0.20, 0.32); M += masso((x + nx * 0.08, r * 0.45, z + nz * 0.08), (r * 1.15, r * 0.85, r * 0.8), 1700 + i, rng.uniform(0.55, 0.95), liv=1)
    segni = Pennellate(sum((pennello((x0, 0.2), (x0 + rng.uniform(-0.6, 0.1), rng.uniform(2.6, 3.7)), rng.uniform(0.20, 0.27), 0.08, (0.4, (x0 + 0.5, 2.6)) if i % 2 else None) for i, x0 in enumerate(np.arange(-4.0, 4.6, 1.08))), []))
    for v in (-1, 1):
        us = np.arange(-4.55, 4.5, 0.47) if not L else np.arange(-4.4, 4.4, 0.95); vs = np.arange(0.08, 3.6, 0.43) if not L else np.arange(0.05, 3.5, 0.78); M += coperta_ardesia(lambda x, w, v=v: S(x, np.maximum(np.asarray(w, float), 1e-3) * v), us, vs, 0.48 if not L else 0.96, 0.98 if not L else 1.25, 910 + v, lambda x, w: 0.20 + 0.74 * float(segni(x, w) > 0.5), (None, 0, 0.5, 0), 0.03, 0.06)
        xx = np.linspace(-4.55, 4.55, 13 if not L else 6); ww = np.linspace(0.0, 4.0, 7 if not L else 4); GQ = np.stack([S(x, ww * v + 1e-3 * v, -0.10) for x in xx]); M += borgo._griglia(GQ, np.stack([np.repeat(xx[:, None], len(ww), 1), np.repeat(ww[None] + 12, len(xx), 0)], -1), m=TAVOLA, a=0.75, s=0.4, g=7).orienta(lambda m_: V(0, 0, 0) - m_ * V(0.2, 1, 1))
        for x in (np.arange(-4.1, 4.4, 0.82) if not L else ()): M += canna(S(x, np.linspace(1.7, 3.95, 4) * v, -0.16), 0.050, 920 + int(x * 9), di(SECCA, rng), 0.45, 6, ("niente", "taglio"))
        M += canna([tuple(S(x, 3.80 * v, -0.23)) for x in (-4.7, -1.6, 1.6, 4.7)], 0.070, 930 + v, di(SECCA, rng), 0.5, 7, ("taglio", "taglio"))
    for x, r in ((4.62, 0.085), (-4.62, 0.085)): w = np.linspace(-4.0, 4.0, 13); M += canna([tuple(S(x, t, 0.02)) for t in w], r, 935 + int(x), di(SECCA, rng), 0.40, 7, ("taglio", "taglio"), nero=lambda p: np.clip(0.5 + (0.18 - np.abs(np.abs(p[:, 2]) % 1.25 - 0.55)) / (2 * NERO), 0, 1))
    for i, x in enumerate(np.arange(-4.2, 4.3, 0.52) if not L else ()): M += masso(S(x, 0.001, 0.02) + V(0, 0.03, 0), (0.20, 0.15, 0.27), 1750 + i, 0.08, 6, (0, rng.uniform(-14, 14), 0), 0.10, 1)
    M.conta("schiena"); hz = G.hz
    # la testa, posata sulle zampe, a destra della porta
    C, K, R0 = V(2.62, 1.02, 2.06), V(1.50, 1.50, 1.38), ruota((10, 7, 5)); h_ = lambda x, y, z: C + R0 @ (V(x, y, z) * K)
    t_ = dipinto(testa_calma(1.5), (-1.15, -1.02, -1.0), (1.15, 0.78, 1.12), 0.042 if not L else 0.07, 11500 if not L else 3200, luce=(0.05, 0.15, 0.4), seme=61).posa((0, 0, 0), (0, 0, 0), K).posa(C, R0)
    M += rovina(t_, [(h_(-0.84, -0.40, 0.22), (0.42, 0.24, 0.5)), (h_(0.52, 0.46, 0.34), (0.34, 0.17, 0.5))], [(C[0] + v * 0.42 * 1.5, 1.00, 1.8, 0.34, 0.8) for v in (-1, 1)], None, 1, (h_(0, -0.10, 0.70), V(0.62, 0.52, 0.8) * K)); M += naso_testa(R0, C, K) + ciglia(R0, C, K)
    for v in (-1, 1): M += (orecchio_lontano() if L else scolpito(orecchio, (-1.35, -0.55, -0.95), (1.35, 2.2, 0.35), 0.11, 420, luce=(0.05, 0.15, 0.4), seme=13)).posa(h_(v * 0.60, 0.40, 0.30), R0 @ ruota((6, -14 * v, -30 * v)), (0.56, 0.42, 0.50))
    for v, x, z, g in ((-1, 1.72, 2.30, -8), (1, 3.62, 2.22, 14)): M += scolpito(_zampa, (-0.75, -0.15, -1.15), (0.75, 3.3, 1.05), 0.075 if not L else 0.2, 700 if not L else 60, luce=(0.05, 0.15, 0.4), seme=31).posa((x, 0.0, z), (0, g, 0), (0.92, 0.36, 0.98))
    for v in (-1, 1):
        for i, (y, x, su, l) in enumerate(((-0.30, 0.34, 0.16, 0.80), (-0.38, 0.38, 0.02, 0.95), (-0.45, 0.34, -0.10, 0.75))): q = np.linspace(0, 1, 6); o = h_(v * x, y, 0.86); M += tronco(np.stack([o[0] + v * l * q, o[1] + su * q * 1.5 - 0.16 * q ** 2.2, o[2] + 0.10 * q - 0.45 * q ** 2], 1), np.linspace(0.014, 0.004, 6), 1560 + i, 4, 0.3, 0.0, ("niente", "punta"), 0.0, FERRO) if not L else vuoto()
    M.conta("testa"); M += coda_terra([(-4.05, 0.42, 0.4), (-4.32, 0.26, 1.6), (-3.95, 0.22, 2.62), (-3.0, 0.22, 2.84), (-2.45, 0.30, 2.72)], 0.27, 0.20, 940)
    for v, x in ((-1, -3.05), (1, 1.05)):                                                                                                                         # le finestre dormono: due archi all'ingiù, con un filo di luce
        t = np.linspace(-1, 1, 13 if not L else 7); w = 0.62; h = 0.030 + 0.020 * (1 - t * t); y = 1.92 - 0.17 * (1 - t * t); P = np.stack([np.stack([x + w * t, y - h, np.full(len(t), hz + 0.05)], 1), np.stack([x + w * t, y + h, np.full(len(t), hz + 0.05)], 1)]); M += borgo._griglia(P, np.stack([np.stack([t * 0.5, 0 * t], 1)] * 2), m=CARTA, a=0.0, s=0.4 + 0.2 * v, g=3).orienta(V(0, 0, 1))
        for s_, r in ((1, 0.052), (-1, 0.034)): M += tronco(np.stack([x + w * 1.06 * t, y + s_ * (h + r * 0.8), np.full(len(t), hz + 0.07)], 1), np.full(len(t), r), 945, 6 if not L else 4, 0.12 if not L else 0.4, 0.0, ("punta", "punta"), 0.0, TAVOLA, tondo=True).copia(a=1.0)
        if not L:
            for k in range(5): q_ = -0.8 + 0.4 * k; b = V(x + w * q_, 1.92 - 0.17 * (1 - q_ * q_) - 0.06, hz + 0.07); M += tronco([b, b + V(0.07 * q_, -0.13, 0.05)], [0.016, 0.005], 946 + k, 4, 0.2, 0.0, ("niente", "punta"), 0.0, TAVOLA).copia(a=1.0)                                                                       # le ciglia
        M.lume((x, 1.55, hz + 0.6), 2.8, 0.6, 0.2)
    # la porta larga, coi suoi teli, e quel che resta fuori
    for x in (-1.93, 0.13): M += canna([(x, 0.0, hz + 0.03), (x, 2.40, hz + 0.05)], 0.090, 950 + int(x * 3), di(SECCA, rng), 0.42, 8 if not L else 6, ("niente", "niente"), nero=lambda p: np.clip(0.5 + (0.13 - np.abs(p[:, 1] % 0.8 - 0.4)) * 2, 0, 1)); M += asse((0.36, 1.04, 0.03), 953 + int(x), m=TAVOLA, a=0.8).posa((x + 0.07 * np.sign(-0.9 - x), 1.05, hz - 0.36), (0, 90, 0))
    M += canna([(-2.25, 2.22, hz + 0.08), (0.45, 2.24, hz + 0.08)], 0.090, 956, di(SECCA, rng), 0.45, 8 if not L else 6, ("taglio", "taglio")); M += asse((0.95, 1.06, 0.03), 957, m=TAVOLA, a=0.85).posa((-0.90, 1.06, hz - 0.74)); M += asse((0.95, 0.03, 0.38), 958, m=TAVOLA, a=0.45).posa((-0.90, 0.16, hz - 0.36)); M += asse((0.95, 0.03, 0.38), 959, m=TAVOLA, a=0.9).posa((-0.90, 2.14, hz - 0.36))
    ST = Pennellate(sum((pennello((v * 0.86, 0.95 - 0.36 * i), (v * 0.22, 0.72 - 0.36 * i), 0.065, 0.12 * v) for v in (-1, 1) for i in range(2)), []))
    for k in range(3): u = np.linspace(-0.88 + 0.60 * k, -0.33 + 0.60 * k, 4 if not L else 2); w = np.linspace(1.12, 0.0, 6 if not L else 2); M += tela([[(-0.90 + x, 1.02 + y, hz + 0.0 + 0.02 * np.sin(x * 9 + y * 2 + k)) for x in u] for y in w], [[(x, y) for x in u] for y in w], ST, 960 + k)
    M += borgo.pietra([(-0.95, -0.24), (0.95, -0.26), (1.0, 0.22), (-0.92, 0.25)], 0.15, 0.03, 965, PIETRA, 0.5, 0.01, 0.05, 0.4).posa((-0.90, 0, hz + 0.34)); M.lume((-0.90, 1.8, hz - 0.35), 3.8, 1.2, 0.12); M.lume((-0.9, 1.5, hz + 1.2), 4.5, 0.5, 0.2); M.lume((2.6, 1.6, hz + 1.3), 3.6, 0.35, 0.2); M.lume((-3.0, 1.6, -hz - 0.7), 3.4, 0.5, 0.2); M.lume((2.4, 1.6, -hz - 0.7), 3.4, 0.5, 0.2)
    if not L:
        for i in range(9):
            for v in (0, 1): M += fen.scarpa(970 + i, a=(0.2, 0.6, 0.9)[i % 3]).copia(m=(CUOIO, PAGLIA, CUOIO)[i % 3], a=(0.3, 0.3, 0.9)[i % 3]).posa((-1.92 + 0.25 * i + 0.10 * v + rng.uniform(-0.02, 0.02), 0.01 if i > 7 or i < 1 else 0.155, hz + (0.34 if 0 < i < 8 else 0.52) + rng.uniform(-0.05, 0.05)), (0, 180 + rng.uniform(-14, 14), 0))
        M += minuta(tornito([(0.10, 0), (0.17, 0.03), (0.20, 0.09), (0.18, 0.09), (0.10, 0.04), (0.001, 0.035)], 14, 980, CALCE, 0.0)).posa((1.55, 0, 3.02)); M += tornito([(0.17, 0.0), (0.001, 0.0)], 12, 981, STOFFA, 0.0).posa((1.55, 0.075, 3.02))                                                                              # la ciotola del latte
        fen.catasta(M, (-0.6, 0.0, -hz - 0.50), 2.2, 0.80, 982, 0.075, 0.42); M += fen.giara(0.60, 983).posa((-2.6, 0, -hz - 0.40)); M += fen.giara(0.46, 984).posa((-3.1, 0, -hz - 0.36))
        for x in (-2.0, 2.6): t = np.linspace(-1, 1, 9); P = np.stack([np.stack([x + 0.5 * t, 1.85 + 0.12 * (1 - t * t) + s_ * 0.05, np.full(9, -hz - 0.05)], 1) for s_ in (-1, 1)]); M += borgo._griglia(P, np.stack([np.stack([t * 0.5, 0 * t], 1)] * 2), m=CARTA, a=0.0, s=0.6, g=3).orienta(V(0, 0, -1)); M += tronco(np.stack([x + 0.54 * t, 1.93 + 0.12 * (1 - t * t), np.full(9, -hz - 0.07)], 1), np.full(9, 0.045), 985, 5, 0.15, 0.0, ("punta", "punta"), 0.0, TAVOLA, tondo=True).copia(a=1.0)
    M.conta("roba"); return M.finisci(0.11, parla="tigre_sala", togli="terra")


# ------------------------------------------------------------------ la campana, l'altarino, il bambù dei desideri, i mucchi lungo le mura, i fili
def fascia(P, r, passo, quanto, sfasa=0.0):
    """Le fasce nere di una canna tesa lungo `P`: per il parametro `nero` di canna()."""
    P = np.asarray(P, float); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    def f(p):
        t = np.full(len(p), 0.0); m = np.full(len(p), 9e9)
        for i in range(len(P) - 1): d = P[i + 1] - P[i]; h = np.clip(((p - P[i]) @ d) / (d @ d), 0, 1); q = np.linalg.norm(p - P[i] - h[:, None] * d, axis=1); w = q < m; m = np.where(w, q, m); t = np.where(w, l[i] + h * (l[i + 1] - l[i]), t)
        return np.clip(0.5 + (quanto / 2 - np.abs((t + sfasa) % passo - passo / 2)) / (2 * NERO), 0, 1)
    return f


def lega(c, asse_, r, seme, giri=4, spessa=0.016):
    """Una legatura: corda girata più volte attorno a un incrocio."""
    if borgo.leggera(): return vuoto()
    g = np.linspace(0, giri * 2 * np.pi, giri * 8 + 1); return corda(V(*c) + (np.stack([np.cos(g) * r, np.sin(g) * r, (g / (2 * np.pi) - giri / 2) * spessa * 1.9], 1) @ verso(asse_).T), spessa, seme, 4, 0.2, PAGLIA, 0.65)


def campana():
    """La campana pende dall'incrocio di due canne vive, piegate finché si sono toccate. È a strisce anche lei: metà lucida, metà verde. La suona una zampa di legno, e il gattino sta provando a prenderne il fiocco."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(1100)
    for i in range(12 if not L else 5): g = 2 * np.pi * (i + 0.3) / (12 if not L else 5); q = rng.uniform(0.20, 0.36); M += masso((1.46 * np.sin(g), q * 0.28, 1.30 * np.cos(g)), (q * 1.1, q * 0.72, q), 1100 + i, rng.uniform(0.6, 0.95), liv=1)
    P = np.array([[(1.42 * r_ * np.sin(g), 0.13 - 0.05 * r_, 1.26 * r_ * np.cos(g)) for g in np.linspace(0, 2 * np.pi, 21 if not L else 9)] for r_ in (0.001, 0.5, 1.0)]); M += borgo._griglia(P, P[:, :, [0, 2]] * 0.8 + 28, m=PIETRA, a=0.5, s=0.3).orienta(V(0, 1, 0)); M.conta("base")
    for v in (-1, 1):
        for j, (dx, dz, r) in enumerate(((0.0, 0.05, 0.115), (0.20, -0.30, 0.085))):
            Q = [V(v * (1.62 - dx), -0.2, dz), V(v * (1.70 - dx), 1.3, dz), V(v * (1.50 - dx), 2.65, dz * 0.8), V(v * (0.86 - dx * 0.5), 3.62, dz * 0.4), V(-v * 0.10, 4.02 + 0.05 * j, 0.03 * v), V(-v * 0.95, 3.86 + 0.2 * j, 0.10 * v)]; Q, _ = curva(Q, [r] * 6, 4); Q = np.array(Q); M += canna(Q, (r, r * 0.52), 1120 + j + 3 * v, di(VIVA if j else GIALLA, rng), 0.44, 9 if not L else 5, ("niente", "taglio"), (0, 0, 1), 40, fascia(Q, r, 1.25, 0.46, 0.4 * j) if not j else None)
            M += rametti(lambda i, r_, Q=Q: tuple(Q[int(r_.integers(int(len(Q) * 0.55), len(Q)))]), (-v * 0.3, 0.5, 0), 1130 + j + 3 * v, 5, (0.35, 0.75), "tigre_campana", luce=0.15)
    M += lega((0, 4.02, 0), (1, 0, 0), 0.155, 5, 5); Q = [(0, 3.92, -0.95), (0, 3.93, 0.0), (0, 3.80, 1.0), (0, 3.52, 1.72)]; M += canna(Q, (0.062, 0.045), 1140, di(SECCA, rng), 0.42, 7 if not L else 4, ("taglio", "taglio")); M.conta("canne")
    n, k = (45, 17) if not L else (11, 5); pr = np.array([(0.462, 0.0), (0.480, 0.035), (0.462, 0.080), (0.430, 0.16), (0.408, 0.34), (0.388, 0.58), (0.362, 0.78), (0.300, 0.92), (0.200, 0.99), (0.060, 1.02), (0.002, 1.022)]); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))]); q = np.linspace(0, l[-1], k); R, Y = np.interp(q, l, pr[:, 0]), np.interp(q, l, pr[:, 1])
    S = Pennellate(sum((pennello((x, 0.98), (x + 0.10 * (-1) ** i, 0.34 + 0.14 * (i % 3)), 0.055, 0.04, (0.45, (x + 0.16, 0.52)) if i % 2 else None) for i, x in enumerate(np.linspace(-1.15, 1.15, 9))), [])); g = np.linspace(-np.pi, np.pi, n); G = np.stack([np.stack([r_ * np.sin(g), np.full(n, 1.98 + y), r_ * np.cos(g)], 1) for r_, y in zip(R, Y)])
    M += borgo._griglia(G, np.stack([np.repeat(g[None] * 0.4, k, 0), np.repeat(Y[:, None], n, 1)], -1), m=BRONZO, a=np.clip(0.5 + S(g[None] * 0.40, Y[:, None]) * 0.9 - 0.45, 0.02, 1), b=np.repeat(np.where(Y < 0.05, 0.9, 0.15)[:, None], n, 1), s=0.3).orienta(lambda m_: m_ - V(0, 2.4, 0)); M += tornito([(0.462, 0.0), (0.415, 0.0), (0.37, 0.30), (0.34, 0.70), (0.001, 0.85)], 16 if not L else 8, 1141, FERRO, 0.4).posa((0, 1.98, 0))
    for y, r in ((2.13, 0.442), (2.62, 0.386), (2.67, 0.381)) if not L else (): M += tronco([(r * np.sin(w), y, r * np.cos(w)) for w in np.linspace(0, 2 * np.pi, 33)], [0.012] * 33, 1142, 5, 0.1, 0.0, ("niente", "niente"), 0.0, BRONZO, tondo=True).copia(a=0.2)
    for v in (-1, 1): M += (orecchio_lontano() if L else scolpito(orecchio, (-1.35, -0.55, -0.95), (1.35, 2.2, 0.35), 0.15, 260, luce=(0.05, 0.15, 0.4), seme=13)).posa((v * 0.19, 2.90, 0.02), (0, 0, -v * 24), (0.13, 0.105, 0.13)).copia(m=BRONZO)
    M += tronco([(0, 2.99, 0), (0, 3.92, 0)], [0.026, 0.026], 1143, 6, 0.3, 0.0, ("niente", "niente"), 0.0, PAGLIA); M += lega((0, 3.10, 0), (0, 1, 0), 0.036, 6, 3, 0.012); M.conta("campana")
    M += tronco([(0, 2.22, 0.74), (0, 2.23, 1.2), (0, 2.22, 1.72)], [0.072, 0.076, 0.070], 1150, 9 if not L else 5, 0.3, 0.05, ("niente", "taglio"), 0.0, TAVOLA).copia(a=0.35)                                                                                                       # il battaglio: una zampa chiusa
    M += tornito([(0.001, -0.13), (0.075, -0.10), (0.118, -0.02), (0.112, 0.06), (0.072, 0.12), (0.001, 0.13)], 11 if not L else 6, 1151, TAVOLA, 0.1).posa((0, 2.215, 0.68), (90, 0, 0))
    for i in range(4 if not L else 0): M += tornito([(0.001, -0.040), (0.030, -0.022), (0.036, 0.006), (0.024, 0.032), (0.001, 0.040)], 7, 1152 + i, TAVOLA, 0.05).posa((-0.081 + 0.054 * i, 2.245 + 0.034 * (i in (1, 2)), 0.575), (90, 0, 0), 1.15)
    for z in (0.95, 1.52): M += corda([(0, 2.28, z), (0, 3.80 - 0.42 * max(z - 1.0, 0), z)], 0.011 if not L else 0.016, 1155, 3, 0.6)
    M += corda([(0, 2.16, 1.62), (0.02, 1.70, 1.66), (0.0, 1.32, 1.63)], 0.012, 1156, 4, 0.2); M += tornito([(0.001, 0.05), (0.034, 0.035), (0.030, 0.0), (0.052, -0.13), (0.040, -0.17), (0.001, -0.17)], 8, 1157, STOFFA, 0.5).posa((0, 1.30, 1.63)); M += gattino(1158).posa((0.06, 0.09, 1.28), (0, 25, 0), 1.10) if not L else vuoto()
    M += lume_occhio((-0.92, 1.98, 0.30), 0.23, 1160, 1.42, M); M.lume((0, 1.6, 1.0), 3.2, 0.75, 0.2); M.lume((0.9, 1.8, -0.6), 2.8, 0.4, 0.2); M.conta("zampa, gatto"); return M.finisci(0.07, parla="tigre_campana", togli="terra")


_SEGNI_MADRE = Pennellate(sum((pennello((b * x0, y0), (b * x1, y1), 0.024, 0.02 * b, posa=0.6) for b in (-1, 1) for x0, y0, x1, y1 in ((0.95, 0.98, 0.42, 0.90), (0.95, 0.82, 0.36, 0.73), (0.95, 0.66, 0.40, 0.57), (0.95, 0.50, 0.48, 0.42), (0.95, 0.34, 0.52, 0.27), (0.32, 0.46, 0.05, 0.42), (0.30, 0.33, 0.06, 0.30), (0.28, 0.22, 0.08, 0.20))), []))


def _madre(p):
    """La tigre-madre seduta, senza la testa: a grandezza di un cane grosso, i piedi a y = 0, guarda +z."""
    q = p.copy(); q[:, 0] = np.abs(q[:, 0]); x, y, z = q.T
    d = capsula(q, V(0, 0.36, -0.20), V(0, 0.90, 0.06), 0.300, 0.215); d = fondi(d, ellissoide(q, (0, 0.72, 0.13), (0.235, 0.33, 0.215)), 0.08); d = fondi(d, ellissoide(q, (0.215, 0.27, -0.16), (0.165, 0.275, 0.300), giro(0, -12)), 0.06)
    d = fondi(d, capsula(q, V(0.135, 0.70, 0.17), V(0.140, 0.10, 0.27), 0.098, 0.074), 0.05); d = fondi(d, ellissoide(q, (0.140, 0.062, 0.33), (0.100, 0.066, 0.130)), 0.04); d = fondi(d, ellissoide(q, (0.285, 0.055, 0.12), (0.100, 0.060, 0.175)), 0.04); d = fondi(d, capsula(q, V(0, 0.86, 0.08), V(0, 1.10, 0.24), 0.200, 0.165), 0.07)
    for i in range(3): d = togli(d, capsula(q, V(0.095 + 0.045 * i, 0.075, 0.47), V(0.100 + 0.040 * i, 0.10, 0.36), 0.010, 0.006), 0.010)
    d = d + 0.008 * (rumore(p, 5.0, 71) - 0.5); d = np.maximum(d, -y - 0.05); s = _SEGNI_MADRE.dentro(np.arctan2(p[:, 0], p[:, 2] + 0.12) * 0.42, y); return d, {"m": np.full(len(p), CALCE), "a": np.clip(0.5 + s / (2 * NERO) * 1.6, 0, 1)}


def candela(alto, seme, r=0.026):
    return minuta(unisci([tornito([(r * 1.5, 0), (r * 1.15, 0.012), (r, alto * 0.5), (r * 0.98, alto), (0.001, alto * 0.97)], 8, seme, CALCE, 0.0), tornito([(0.001, 0), (0.011, 0.014), (0.008, 0.036), (0.001, 0.068)], 6, seme, LUCE, 0.75).posa((0, alto + 0.008, 0))]))


def altarino():
    """La madre di tutti: una tigre di calce seduta su un masso, che tiene in bocca un lume per la collottola, come un cucciolo. Il lume ha due orecchie. Chi passa le lascia latte, candele, un gatto di paglia."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(1200); Y0 = 0.52
    M += masso((0, 0.10, -0.12), (0.98, 0.50, 0.86), 1201, 0.72, 9, (0, 20, 0), 0.10, 3 if not L else 1); M += borgo.pietra([(0.52 * np.sin(g) * (1 + 0.06 * np.cos(g * 3)), 0.58 * np.cos(g)) for g in np.linspace(0, 2 * np.pi, 12)[:-1]], 0.10, 0.03, 1202, PIETRA, 0.62, 0.01, 0.04, 0.3).posa((0, Y0 - 0.08, -0.06))
    for i in range(9 if not L else 4): g = 2 * np.pi * (i + 0.5) / (9 if not L else 4); q = rng.uniform(0.16, 0.30); M += masso((1.06 * np.sin(g), q * 0.30, -0.10 + 0.98 * np.cos(g)), (q * 1.1, q * 0.75, q), 1205 + i, rng.uniform(0.6, 0.95), liv=1)
    M.conta("masso"); M += dipinto(_madre, (-0.50, -0.05, -0.62), (0.50, 1.34, 0.56), 0.024 if not L else 0.045, 6500 if not L else 3200, luce=(0.02, 0.07, 0.2), seme=71).posa((0, Y0, -0.10)); rovina(M.pezzi[-1], livello=2)
    C, K, R0 = V(0, Y0 + 1.215, 0.20), V(0.345, 0.345, 0.345), ruota((17, 0, 4)); h_ = lambda x, y, z: C + R0 @ (V(x, y, z) * K); M += rovina(dipinto(testa_calma(0.62), (-1.15, -1.02, -1.0), (1.15, 0.78, 1.12), 0.055 if not L else 0.075, 6500 if not L else 3000, luce=(0.05, 0.15, 0.4), seme=61).posa((0, 0, 0), (0, 0, 0), K).posa(C, R0), livello=2); M += naso_testa(R0, C, K) + ciglia(R0, C, K)
    for v in (-1, 1): M += (orecchio_lontano() if L else scolpito(orecchio, (-1.35, -0.55, -0.95), (1.35, 2.2, 0.35), 0.13, 320, luce=(0.05, 0.15, 0.4), seme=13)).posa(h_(v * 0.62, 0.44, -0.05), R0 @ ruota((-8, -16 * v, -26 * v)), (0.118, 0.092, 0.11))
    M += coda_terra([(0.10, Y0 + 0.10, -0.52), (0.42, Y0 + 0.08, -0.48), (0.56, Y0 + 0.02, -0.12), (0.50, Y0 + 0.02, 0.24), (0.30, Y0 + 0.05, 0.42)], 0.066, 0.045, 1215); M.conta("madre")
    b = h_(0, -0.46, 0.96); g = V(b[0], b[1] - 0.285, b[2] + 0.02)                                                                                                    # il lume-cucciolo, preso per la collottola
    if not L:
        M += tronco([b + V(-0.05, 0.015, -0.03), b + V(-0.035, -0.05, 0.0), g + V(-0.03, 0.135, 0)], [0.007] * 3, 1220, 4, 0.05, 0.0, ("niente", "niente"), 0.0, FERRO); M += tronco([b + V(0.05, 0.015, -0.03), b + V(0.035, -0.05, 0.0), g + V(0.03, 0.135, 0)], [0.007] * 3, 1221, 4, 0.05, 0.0, ("niente", "niente"), 0.0, FERRO)
        for v in (-1, 1): q = np.array([(-0.040, 0, 0.0), (0.040, 0, 0.0), (0.012 * v, 0.075, 0.0), (0, 0.004, -0.022)]) + V(v * 0.072, 0.118, 0.01); M += Pezzo(q + g, [(0, 1, 2), (1, 3, 2), (3, 0, 2), (0, 3, 1)], q[:, :2] * 3, m=STOFFA, a=0.25, b=0.3, s=0.4, g=9).orienta(lambda m_: m_ - (g + V(v * 0.072, 0.14, 0)))
        for i in range(5): w = -1.1 + 0.55 * i; t = np.linspace(-0.75, 0.75, 6); M += borgo._griglia(np.stack([np.stack([g[0] + 0.141 * np.sin(w + e) * np.cos(t), g[1] + 0.136 * np.sin(t), g[2] + 0.141 * np.cos(w + e) * np.cos(t)], 1) for e in (-0.05 - 0.05 * np.cos(t * 2), 0.05 + 0.05 * np.cos(t * 2))]), np.zeros((2, 6, 2)), m=STOFFA, a=0.25, s=0.5).orienta(lambda m_: m_ - g)
    M += tornito([(0.001, -0.130), (0.070, -0.112), (0.122, -0.055), (0.135, 0.0), (0.122, 0.055), (0.070, 0.112), (0.001, 0.130)], 14 if not L else 7, 1222, LUCE, 0.62).posa(tuple(g)); M += tornito([(0.055, 0.112), (0.062, 0.135), (0.001, 0.150)], 9, 1223, FERRO, 0.4).posa(tuple(g)); M.lume(tuple(g + V(0, 0, 0.25)), 2.6, 1.0, 0.12); M.lume(tuple(g + V(0, -0.1, -0.1)), 1.6, 0.8, 0.1); M.conta("lume")
    if not L:
        M += minuta(tornito([(0.05, 0), (0.10, 0.015), (0.125, 0.055), (0.112, 0.055), (0.06, 0.025), (0.001, 0.02)], 13, 1230, CALCE, 0.0)).posa((-0.30, Y0 + 0.01, 0.50)); M += tornito([(0.105, 0.0), (0.001, 0.0)], 11, 1231, STOFFA, 0.0).posa((-0.30, Y0 + 0.052, 0.50))
        for i, (x, z, h) in enumerate(((0.62, 0.42, 0.13), (0.70, 0.30, 0.08), (0.53, 0.55, 0.055), (-0.66, 0.36, 0.10), (-0.58, 0.52, 0.06))): M += candela(h, 1240 + i).posa((x, 0.40 - 0.13 * abs(x) + 0.02, z)); M.lume((x, 0.62, z), 0.7, 0.5, 0.05)
        M += gattino(1250).posa((0.98, 0.0, 0.78), (0, -38, 0), 1.05); M += fascio_canne(5, 0.85, 0.017, 1251, 0.05, 0.10).posa((-0.98, 0.05, -0.15), (0, 40, 0)); M += fen.nastro(0.50, 0.045, 1252, 0.0).posa((-0.98, 0.72, -0.12))
    M.conta("doni"); return M.finisci(0.05, parla="tigre_altarino", togli="terra")


def desideri():
    """Il ciuffo dei desideri: undici canne vive. Chi ne ha uno raschia un dito di verde e lo incide col coltello (che resta lì, piantato), e ci lega un nastro bianco: la canna cresce, e se lo porta in su."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(1300); C = []
    M += masso((0, -0.18, -0.10), (1.02, 0.42, 0.98), 1301, 0.85, 7, None, 0.12, 2)
    for i in range(11 if not L else 5): g = 2 * np.pi * (i + 0.2) / (11 if not L else 5); q = rng.uniform(0.18, 0.32); M += masso((1.12 * np.sin(g), q * 0.28, -0.08 + 1.06 * np.cos(g)), (q * 1.1, q * 0.72, q), 1305 + i, rng.uniform(0.6, 0.95), liv=1)
    for i in range(12):
        g = i * 2.39996; r_ = 0.16 + 0.155 * np.sqrt(i); x, z = r_ * np.sin(g), -0.12 + r_ * np.cos(g); h = rng.uniform(5.2, 8.3) * (1.0 - 0.12 * (r_ > 0.5)); r = rng.uniform(0.050, 0.092); o = V(np.sin(g), 0, np.cos(g)) * rng.uniform(0.5, 1.5); P = [V(x, -0.1, z), V(x, h * 0.33, z) + o * 0.10, V(x, h * 0.68, z) + o * 0.42, V(x, h * 0.92, z) + o * 0.92, V(x, h, z) + o * 1.35]; P, _ = curva(P, [r] * 5, 4); P = np.array(P); C.append((P, r))
        M += canna(P, (r, r * 0.30) if not L else (r * 1.3, r * 0.62), 1320 + i, di(VIVA if i % 5 else GIALLA, rng), 0.42 if not L else 0.9, 8 if not L else 4, ("niente", "taglio"), (0, 0, 1), 30)
    M += rametti(lambda i, r_: tuple(C[i % 12][0][int(r_.integers(int(len(C[0][0]) * 0.42), len(C[0][0])))]), (0, 0.4, 0), 1340, 58, (0.45, 1.15), "tigre_desideri", luce=0.12); M.conta("canne")
    def su(i, y): P, r = C[i]; k = int(np.clip(np.searchsorted(P[:, 1], y), 1, len(P) - 1)); t = (y - P[k - 1, 1]) / (P[k, 1] - P[k - 1, 1]); return P[k - 1] + (P[k] - P[k - 1]) * t, r * (1 - 0.70 * y / P[-1, 1])
    for j in range(34 if not L else 0):                                                                                                                            # i desideri: la buccia raschiata, e i tagli
        i = int(rng.integers(12)); y = rng.uniform(0.55, 2.35); c, r = su(i, y); a_ = np.arctan2(c[0], c[2] + 0.12) + rng.uniform(-0.9, 0.9); n = V(np.sin(a_), 0, np.cos(a_)); l = V(np.cos(a_), 0, -np.sin(a_)); h = rng.uniform(0.055, 0.105); w = min(0.62, 0.030 / r)
        t = np.linspace(-w, w, 4); G = np.stack([[c + (n * np.cos(q) + l * np.sin(q)) * (r * 1.05 + 0.002) + V(0, e, 0) for q in t] for e in (-h, 0, h)]); M += borgo._griglia(G, np.stack([np.repeat(t[None] * r, 3, 0), np.repeat(np.array([[-h], [0], [h]]), 4, 1)], -1), m=TAVOLA, a=0.0, s=0.9).orienta(n)
        for k in range(int(rng.integers(3, 6))): e = h * (0.72 - 0.36 * k); q = rng.uniform(-0.25, 0.25) * w; b = rng.uniform(0.35, 0.62) * w; d = rng.uniform(-0.010, 0.010); K = lambda q, e: c + (n * np.cos(q) + l * np.sin(q)) * (r * 1.05 + 0.0045) + V(0, e, 0); M += borgo._griglia(np.array([[K(q - b, e - 0.0035), K(q + b, e + d - 0.0035)], [K(q - b, e + 0.0035), K(q + b, e + d + 0.0035)]]), np.zeros((2, 2, 2)), m=CARBONE, a=0.0).orienta(n)
    for j in range(24 if not L else 0):
        i = int(rng.integers(12)); y = rng.uniform(1.0, 3.3); c, r = su(i, y); g = np.linspace(0, 2 * np.pi, 9); M += tronco(np.stack([c[0] + (r * 1.10) * np.sin(g), c[1] + 0.012 * np.sin(g * 2 + j), c[2] + (r * 1.10) * np.cos(g)], 1), [0.010] * 9, 1360 + j, 4, 0.1, 0.0, ("niente", "niente"), 0.0, STOFFA, tondo=True).copia(a=0.0 if j % 7 else 0.5); a_ = np.arctan2(c[0], c[2] + 0.12) + rng.uniform(-0.6, 0.6)
        for v in (0, 1): M += fen.nastro(rng.uniform(0.28, 0.75), 0.040, 1390 + 2 * j + v, 0.0 if j % 7 else 0.5).posa(c + V(np.sin(a_), 0, np.cos(a_)) * (r * 1.12), (0, np.degrees(a_) + 30 * v - 15, 0))
    M.conta("desideri")
    if not L:
        c, r = su(1, 1.28); a_ = np.arctan2(c[0], c[2] + 0.12); n = V(np.sin(a_), 0, np.cos(a_)); M += borgo._griglia(np.array([[c + n * (r + e) + V(0, y, 0) for e in (0.0, 0.07, 0.13)] for y in (-0.014, 0.012)]), np.zeros((2, 3, 2)), m=FERRO, a=0.0).orienta(V(n[2], 0, -n[0])); M += borgo._griglia(np.array([[c + n * (r + e) + V(0.002, y, 0.002) for e in (0.0, 0.07, 0.13)] for y in (-0.014, 0.012)]), np.zeros((2, 3, 2)), m=FERRO, a=0.0).orienta(V(-n[2], 0, n[0])); M += tronco([c + n * (r + 0.12), c + n * (r + 0.24)], [0.016, 0.019], 1450, 7, 0.1, 0.0, ("taglio", "taglio"), 0.0, CUOIO).copia(a=0.3)            # il coltello
        for i in range(5): q = 0.16 + 0.055 * i; x = 0.62 + 0.075 * i; M += canna([(x, 2.62 - 0.03 * i, 0.55), (x, 2.62 - 0.03 * i - q * 1.5, 0.555)], 0.017, 1460 + i, di(SECCA if i % 2 else VIVA, rng), 0.15, 6, ("taglio", "taglio"), (0, 0, 1), 45); M += corda([(x, 2.62 - 0.03 * i, 0.55), (x, 2.80, 0.55)], 0.004, 1461 + i, 3, 0.2)                                     # cinque canne che suonano
        M += canna([(0.52, 2.80, 0.55), (1.02, 2.78, 0.55)], 0.014, 1470, di(SECCA, rng), 0.2, 5, ("taglio", "taglio")); c, r = su(6, 3.3); M += corda([(0.56, 2.80, 0.55), tuple(c)], 0.005, 1471, 3, 0.4); M += corda([(0.98, 2.79, 0.55), tuple(c)], 0.005, 1472, 3, 0.4)
        rotoli = [tornito([(0.030, 0), (0.034, 0.02), (0.034, 0.05), (0.028, 0.055), (0.012, 0.05), (0.001, 0.05)], 9, 1480 + i, STOFFA, 0.0 if i % 4 else 0.5).posa((0.075 * np.sin(i * 2.4) * (i > 0), 0.11 + 0.012 * (i % 3), 0.075 * np.cos(i * 2.4) * (i > 0)), (rng.uniform(-30, 30), 0, rng.uniform(-30, 30))) for i in range(7)]; M += [mio(p) for p in [unisci(fen.cesta(0.16, 0.15, 1490, rotoli)) if isinstance(fen.cesta(0.16, 0.15, 1490, rotoli), list) else fen.cesta(0.16, 0.15, 1490, rotoli)]][0].posa((-0.72, 0.18, 0.98))
        M += [canna([(0.80, 0.02, 1.02), (0.81, 0.36, 1.02)], 0.125, 1495, di(GIALLA, rng), 0.36, 12, ("niente", "taglio"), (0, 0.01, 1), 0.0)]                                                                            # il ceppo di canna dove ci si siede
    Q = [(-0.30, 0.0, 0.10), (-0.42, 1.4, 0.34), (-0.40, 2.45, 0.72), (-0.30, 2.72, 1.02), (-0.27, 2.58, 1.16)]; Q, _ = curva([V(*p) for p in Q], [0.03] * 5, 4); M += canna(np.array(Q), (0.034, 0.012), 1496, di(VIVA, rng), 0.3, 6 if not L else 4, ("niente", "niente")); M += lume_occhio((-0.27, 2.02, 1.16), 0.25, 1497, 0.30, M, True); M.lume((-0.2, 1.7, 1.5), 3.6, 1.0, 0.2); M.lume((0.4, 2.8, 0.4), 3.6, 0.55, 0.2); M.conta("roba"); return M.finisci(0.07, parla="tigre_desideri", togli="terra")


def _impronte(da, a, n, seme, scala=1.0):
    """Le impronte d'inchiostro del gattino, che si allontanano: due file, sempre più chiare… cioè più piccole."""
    es = []; da, a = V(da[0], 0, da[1]), V(a[0], 0, a[1]); d = (a - da) / np.linalg.norm(a - da); l = V(d[2], 0, -d[0]); g = np.degrees(np.arctan2(d[0], d[2]))
    for i in range(n):
        c = da + (a - da) * (i + 0.5) / n + l * (0.035 if i % 2 else -0.035) + l * 0.10 * np.sin(i * 0.5); k = scala * (1 - 0.45 * i / n)
        for x, z, r in ((0, -0.010, 0.019), (-0.022, 0.018, 0.0085), (-0.008, 0.029, 0.0090), (0.008, 0.029, 0.0090), (0.022, 0.018, 0.0085)): w = np.linspace(0, 2 * np.pi, 7); P = np.stack([np.stack([r * e * np.sin(w), np.full(7, 0.004), r * 1.15 * e * np.cos(w)], 1) for e in (0.02, 1.0)]) + V(x, 0, z); es.append(borgo._griglia(P * V(k, 1, k), np.zeros((2, 7, 2)), m=CARBONE, a=0.0).orienta(V(0, 1, 0)).posa(tuple(c), (0, g, 0)))
    return unisci(es)


def mucchio(quale):
    """Quel che sta appoggiato alle mura (di spalle, -z): 0 le canne tagliate, 1 l'angolo di chi ridipinge le strisce, 2 il bersaglio."""
    M = Mucchio(); L = borgo.leggera(); rng = np.random.default_rng(1500 + quale)
    if quale == 0:
        M += fascio_canne(11 if not L else 5, 3.3, 0.052, 1501, 0.12, 0.42).posa((-1.02, 0, 0.05)); 
        if not L: g = np.linspace(0, 6 * np.pi, 40); M += corda(np.stack([-1.02 + 0.405 * np.sin(g), 1.08 + 0.030 * g / 6.28, -0.055 + (0.150 + 0.02 * np.cos(g * 3)) * np.cos(g)], 1), 0.018, 1502, 4, 0.2, PAGLIA, 0.65)
        r0 = 0.092
        for j in range(5):
            for i in range(9 - j // 2 * 1 - (j % 2)):                                                                                                                 # la catasta: canne segate a misura, coi buchi verso chi guarda
                if L and (i + j) % 2: continue
                x = -0.22 + r0 * (2.04 * i + (j % 2) * 1.02 + (j // 2) * 1.02) ; y = r0 + j * r0 * 1.76; M += canna([(x, y, -0.36 + rng.uniform(-0.04, 0.04)), (x, y, 0.30 + rng.uniform(-0.05, 0.05))], r0 * rng.uniform(0.86, 1.0), 1560 + 11 * j + i, di((VIVA, GIALLA, SECCA)[int(rng.integers(3))], rng), 0.40, 9 if not L else 5, ("niente", "taglio"))
        if not L:
            M += borgo._griglia(np.array([[(x, y0 + 0.02 * np.sin(x * 60), 0.0) for x in np.linspace(-0.42, 0.42, 22)] for y0 in (0.0, 0.10)]), np.zeros((2, 22, 2)), m=FERRO, a=0.1).posa((0.42, 0.42, 0.46), (-12, 0, 24)); M += tronco([(-0.10, 0, 0), (0, 0.015, 0), (0.10, 0, 0)], [0.018] * 3, 1504, 6, 0.1, 0.0, ("taglio", "taglio"), 0.0, TAVOLA).posa((0.04, 0.27, 0.47), (0, 0, 60)); M += gattino(1505).posa((0.62, 0.84, 0.10), (0, 12, 0), 1.0)
            for i in range(9): M += canna([(0, 0, 0), (rng.uniform(0.10, 0.22), 0, 0)], 0.045, 1506 + i, di(VIVA if i % 2 else SECCA, rng), 0.4, 7, ("taglio", "taglio")).posa((rng.uniform(-0.6, 1.3), 0.045, rng.uniform(0.62, 0.90)), (0, rng.uniform(0, 360), 0))
    elif quale == 1:
        S = Pennellate(sum((pennello((-0.50 + 0.25 * i, 1.40 - 0.06 * (i % 2)), (-0.46 + 0.245 * i, 1.02 - 0.20 * i + 0.10 * (i % 2)), 0.040 + 0.010 * i, 0.06) for i in range(5)), [])); us, ys = np.linspace(-0.66, 0.66, 49 if not L else 6), np.linspace(0.02, 1.52, 17 if not L else 6); P = np.array([[(x, y, 0.028) for x in us] for y in ys])                            # la tavola delle prove
        M += unisci([minuta(borgo._griglia(P, P[:, :, :2] + 3, m=CALCE, a=np.clip(0.5 + 3 * (S(us[None], ys[:, None]) - 0.5), 0, 1), s=0.4)).orienta(V(0, 0, 1)), asse((0.68, 0.78, 0.022), 1510, m=TAVOLA, a=0.6).posa((0, 0.77, 0))]).posa((-0.62, 0.0, -0.10), (-13, 6, 0)); M += giara_inchiostro((0.52, 0, -0.05), 0.72, 1511, 1.0) + giara_inchiostro((1.12, 0, 0.02), 0.58, 1512, 0.0)
        for x, z, h, g, seme in ((0.50, -0.05, 1.75, 9, 1513), (0.60, 0.02, 1.35, -14, 1514), (1.14, 0.03, 1.25, 11, 1515)): M += pennello_grande(h, seme, x < 1.0).posa((x, 0.36, z), (-6, 0, g))
        if not L: M += pennello_grande(1.15, 1516, True).posa((0.10, 0.10, 0.62), (88, 62, 0)); M += _impronte((0.45, 0.52), (-0.70, 1.02), 11, 1517, 1.35); M += gattino(1518).posa((-1.18, 0, 0.55), (0, 120, 0), 1.05); M += mio(fen.sacco(1519, 0.24, 0.44)).copia(m=STOFFA, a=0.0).posa((1.56, 0.0, 0.36), (0, 25, 0))
    else:
        n = 9 if not L else 4                                                                                                                                         # il bersaglio di paglia, coi suoi buchi
        for i in range(n): r = 0.56 * (i + 0.5) / n; g = np.linspace(0, 2 * np.pi, max(9, int(r * 46))); M += tronco(np.stack([r * np.sin(g), 1.12 + r * np.cos(g), 0 * g], 1), [0.42 / n] * len(g), 1530 + i, 6 if not L else 4, 0.12, 0.0, ("niente", "niente"), 0.0, PAGLIA, tondo=True).copia(a=0.85 if i in (0, 4) else 0.2).posa((-0.55, 0, 0.20), (-9, 0, 0))
        M += tornito([(0.54, 0.0), (0.001, 0.0)], 16 if not L else 8, 1539, PAGLIA, 0.6).posa((0, 0, 0), (90, 0, 0)).posa((-0.55, 1.105, 0.012), (-9, 0, 0))
        for P in ([(-1.02, 0, 0.13), (-0.58, 1.90, -0.23)], [(-0.08, 0, 0.13), (-0.52, 1.90, -0.23)], [(-0.55, 0, -0.62), (-0.55, 1.90, -0.23)], [(-1.06, 0.50, 0.13), (-0.04, 0.50, 0.13)]): M += canna(P, 0.036, 1540 + int(P[0][0] * 20), di(SECCA, rng), 0.36, 7 if not L else 4, ("taglio", "taglio"))
        if not L:
            for x, y, a_, b_ in ((-0.50, 1.18, 4, -6), (-0.70, 0.98, -8, 5), (-0.33, 1.36, 10, 3)): M += unisci([tronco([(0, 0, 0), (0, 0, 0.62)], [0.008, 0.008], 1545, 5, 0.4, 0.0, ("niente", "taglio"), 0.0, TAVOLA)] + [borgo._griglia(np.array([[(0, 0, 0.46), (0, 0, 0.60)], [(0.040 * np.cos(q), 0.040 * np.sin(q), 0.50), (0.040 * np.cos(q), 0.040 * np.sin(q), 0.61)]]), np.zeros((2, 2, 2)), m=STOFFA, a=e).orienta(V(-np.sin(q) * w, np.cos(q) * w, 0)) for q in (0.5, 2.6, 4.7) for e in (0.0,) for w in (1, -1)]).posa((x, y, 0.15), (a_, b_, 0))
            M += tronco([(0, 0, 0), (0.17, 0.42, 0), (0.20, 0.80, 0), (0.17, 1.18, 0), (0, 1.60, 0)], [0.012, 0.018, 0.020, 0.018, 0.012], 1550, 6, 0.12, 0.0, ("taglio", "taglio"), 0.0, TAVOLA).posa((0.20, 0.0, 0.30), (-15, 60, 10)); M += tronco([(0, 0, 0), (0, 1.60, 0)], [0.0035] * 2, 1551, 3, 1.0, 0.0, ("niente", "niente"), 0.0, STOFFA).posa((0.20, 0.0, 0.30), (-15, 60, 10)); M += gatto_paglia((1.45, 0.0, 0.10), rng)
        M += minuta(fen.giara(0.78, 1552, m=CALCE, a=0.0).posa((0.92, 0, -0.05))); M += minuta(fen.giara(0.60, 1553, m=CALCE, a=1.0).posa((1.36, 0, -0.22))) if not L else vuoto()
    M.conta("mucchio"); return M.finisci(0.06, parla="tigre_mucchio", togli="terra")


def giara_inchiostro(dove, alta, seme, a):
    """Un orcio aperto: di nero da stendere, o di calce bianca. È colato fuori."""
    r = alta * 0.40; lati = 18 if not borgo.leggera() else 8; p = tornito([(r * 0.60, 0), (r * 0.80, alta * 0.10), (r * 0.94, alta * 0.24), (r * 1.0, alta * 0.40), (r * 0.98, alta * 0.55), (r * 0.90, alta * 0.68), (r * 0.76, alta * 0.80), (r * 0.70, alta * 0.88), (r * 0.76, alta * 0.95), (r * 0.72, alta)], lati, seme, CALCE, 0.0, 0.03)
    if a > 0.5: g = np.arctan2(p.p[:, 0], p.p[:, 2]); cola = alta * (0.10 + 0.34 * np.clip(np.sin(g * 2 + seme) * 0.7 + np.sin(g * 5 + seme * 2) * 0.5, 0, 1)); p.a = np.clip(0.5 + (p.p[:, 1] - alta + cola) / (2 * NERO) * 1.4, 0, 1)
    return minuta([p.posa(dove), tornito([(r * 0.72, alta), (r * 0.62, alta * 0.985), (r * 0.62, alta * 0.90), (0.001, alta * 0.90)], lati, seme, CALCE, 1.0 if a > 0.5 else 0.0).posa(dove)])


def pennello_grande(lungo, seme, nero=True):
    """Il pennello con cui si dipingono le strisce: un manico di canna e un mazzo di setole grosso come un pugno, in basso."""
    return unisci([canna([(0, 0.20, 0), (0, lungo, 0)], 0.022, seme, di(SECCA, np.random.default_rng(seme)), 0.32, 6, ("niente", "taglio")), tornito([(0.034, 0.18), (0.044, 0.20), (0.044, 0.27), (0.026, 0.29)], 9, seme, PAGLIA, 0.7), minuta(tornito([(0.036, 0.20), (0.056, 0.12), (0.050, 0.04), (0.018, -0.05), (0.001, -0.09)], 9, seme, CALCE, 1.0 if nero else 0.0))])


def filo(nome, lungo, pancia, quanti, seme):
    """Un filo teso da una casa all'altra, coi musetti di carta nera (`tigre_lume`: li appende lo script, tutti insieme, dove dice il punto annotato x, y, misura), strisce bianche e canne che suonano."""
    M = Mucchio(); rng = np.random.default_rng(seme); P = lambda q: np.stack([(np.asarray(q, float) - 0.5) * lungo, -pancia * 4 * np.asarray(q, float) * (1 - np.asarray(q, float)), 0 * np.asarray(q, float)], -1); L = borgo.leggera(); n = max(9, int(lungo / (0.8 if not L else 1.6)))
    with borgo.per_davvero(): M += corda(P(np.linspace(0, 1, n)), 0.016 if not L else 0.022, seme, 5 if not L else 3, 0.8, a=0.75)
    for k in range(quanti):
        q = (k + 0.5) / quanti + rng.uniform(-0.012, 0.012); c = P(q); m = rng.uniform(0.90, 1.22); l = rng.uniform(0.10, 0.30); u = c - V(0, l + 0.24 * m, 0); annota("appesi", nome, (u[0], u[1], m)); M += corda([c, c - V(0, l + 0.04, 0)], 0.007, seme + k, 3, 0.4, a=0.75)
        for j in (0.30, 0.66) if k + 1 < quanti else ():
            c2 = P(q + j / quanti)
            if (k + int(j * 3)) % 2: M += fen.nastro(rng.uniform(0.40, 0.62), 0.075, seme * 3 + 2 * k + int(j * 3), 0.0 if rng.random() < 0.7 else 0.25).posa(c2, (0, rng.uniform(-35, 35), 0))
            elif not L:
                for i in range(3): h = 0.14 + 0.05 * i; M += corda([c2 + V(-0.05 + 0.05 * i, 0, 0), c2 + V(-0.05 + 0.05 * i, -0.09, 0)], 0.004, seme + i, 3, 0.2); M += canna([c2 + V(-0.05 + 0.05 * i, -0.09, 0), c2 + V(-0.05 + 0.05 * i, -0.09 - h, 0)], 0.015, seme + 5 * k + i, di(SECCA if i % 2 else VIVA, rng), 0.12, 5, ("taglio", "taglio"), (0, 0, 1), 45)
        M.lume(u - V(0, 0, 0.30), 1.4, 0.45, 0.05); M.lume(u + V(0, 0, 0.30), 1.4, 0.45, 0.05)
    return M.finisci(0.05, terra=False, parla="filo")


def musetto():
    """Il lume dei fili: un musetto di carta nera, tondo, con due orecchie e un fiocco. Di notte la carta non si vede più: restano due occhi d'ambra a mezz'aria (li ha anche dietro), con la pupilla che segue chi passa."""
    M = Mucchio(); M += tornito([(0.001, -0.138), (0.070, -0.122), (0.128, -0.070), (0.152, 0.0), (0.138, 0.066), (0.085, 0.118), (0.030, 0.132), (0.024, 0.155), (0.001, 0.158)], 14, 1600, STOFFA, 0.25)
    for v in (-1, 1):
        for w in (-1, 1): g = np.radians(20 * v * w); n, k = 2, 10; an = np.linspace(0, 2 * np.pi, k, endpoint=False); P, U = [V(0, 0, 0.020)], [(0.0, 0.0)]; [(P.append(V(0.050 * i / n * np.cos(q), 0.029 * i / n * np.sin(q) * (1 - 0.25 * np.cos(q)), 0.020 * np.sqrt(max(1 - (i / n) ** 2, 0)))), U.append((1.6 * i / n * np.cos(q), 0.8 * i / n * np.sin(q)))) for i in range(1, n + 1) for q in an]; F = [(0, 1 + j, 1 + (j + 1) % k) for j in range(k)] + [t for j in range(k) for t in ((1 + j, 1 + k + j, 1 + k + (j + 1) % k), (1 + j, 1 + k + (j + 1) % k, 1 + (j + 1) % k))]; R = np.array([[np.cos(g), -np.sin(g), 0], [np.sin(g), np.cos(g), 0], [0, 0, 1]]); M += Pezzo(np.array(P) @ R.T * V(1, 1, w), F, np.array(U), m=OCCHIO, a=0.9, b=0.0, s=0.5, g=9).orienta(V(0, 0, w)).posa((v * 0.066, 0.016, w * 0.126), (0, v * w * 24, 0))
        q = np.array([(-0.045, 0, 0.0), (0.045, 0, 0.0), (0.018 * v, 0.092, 0.0), (0, 0.004, -0.030), (0, 0.004, 0.030)]); M += Pezzo(q + V(v * 0.088, 0.098, 0), [(0, 1, 2), (0, 2, 3), (1, 3, 2), (0, 4, 2), (1, 2, 4)], q[:, :2] * 3, m=STOFFA, a=0.25, b=0.4, s=0.45, g=9).orienta(lambda m_, v=v: m_ - V(v * 0.088, 0.12, 0))
        for i in (-1, 0, 1): M += tronco([(v * 0.03, -0.045 + 0.012 * i, 0.143), (v * 0.17, -0.040 + 0.034 * i, 0.150)], [0.0028, 0.0012], 1601, 3, 0.2, 0.0, ("niente", "niente"), 0.0, STOFFA).copia(a=0.0)
    M += tornito([(0.022, 0.030), (0.024, -0.012), (0.017, -0.026), (0.030, -0.130), (0.001, -0.140)], 7, 1602, STOFFA, 0.0).posa((0, -0.130, 0)); return M.finisci(0.012, terra=False, togli=False, parla="tigre_lume")


FORME = {"tigre_mura_a": lambda: tratto("tigre_mura_a", 1, (2,), 4), "tigre_mura_b": lambda: tratto("tigre_mura_b", 2, (5, 6), 2, False), "tigre_mura_c": lambda: tratto("tigre_mura_c", 3, (1,), 5), "tigre_mura_ombra": tratto_ombra, "tigre_ciuffo": ciuffo, "tigre_porta": porta, "tigre_porta_lato": porta_lato, "tigre_torre": torre, "tigre_lanterna": lanterna, "tigre_bandiera": bandiera,
         "tigre_casa_cacciatore": lambda: casa(0), "tigre_casa_falegname": lambda: casa(1), "tigre_casa_nonna": lambda: casa(2),
         "tigre_selciato": selciato, "tigre_terra": terra, "tigre_cadute": cadute, "tigre_fucina": fucina, "tigre_banco_armi": banco_armi, "tigre_banco_erbe": banco_erbe,
         "tigre_pagoda": pagoda, "tigre_pagoda_orecchio": orecchio_rame, "tigre_sala": sala,
         "tigre_campana": campana, "tigre_altarino": altarino, "tigre_desideri": desideri, "tigre_mucchio_a": lambda: mucchio(0), "tigre_mucchio_b": lambda: mucchio(1), "tigre_mucchio_c": lambda: mucchio(2),
         "tigre_filo_a": lambda: filo("tigre_filo_a", 30.0, 0.75, 8, 1700), "tigre_filo_b": lambda: filo("tigre_filo_b", 17.0, 0.40, 5, 1720), "tigre_lume": musetto}
borgo.INTERE.update(("tigre_ciuffo", "tigre_terra", "tigre_cadute", "tigre_mura_ombra"))
LEGGERE = {"tigre_mura_a", "tigre_mura_b", "tigre_mura_c", "tigre_ciuffo", "tigre_porta", "tigre_porta_lato", "tigre_torre", "tigre_lanterna", "tigre_bandiera", "tigre_casa_cacciatore", "tigre_casa_falegname", "tigre_casa_nonna", "tigre_selciato", "tigre_fucina", "tigre_banco_armi", "tigre_banco_erbe", "tigre_pagoda", "tigre_pagoda_orecchio", "tigre_sala",
           "tigre_campana", "tigre_altarino", "tigre_desideri", "tigre_mucchio_a", "tigre_mucchio_b", "tigre_mucchio_c", "tigre_filo_a", "tigre_filo_b"}                      # quali hanno la copia per chi sta lontano

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, LEGGERE)
