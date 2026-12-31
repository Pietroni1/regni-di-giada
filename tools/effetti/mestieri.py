#!/usr/bin/env python3
"""Quello che si raccoglie (shared/mestieri.js, NODI): tre erbe, tre vene, tre cristalli, e il Calderone della Festa. Le stesse forme sono la pianta nel mondo (raccolta.gd, a scala 3), l'oggetto a terra
e l'icona nella borsa (oggetto_terra.gd, scala 1).

    python3 tools/effetti/mestieri.py                                scrive godot/modelli/mestieri.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/mestieri.py --solo cespo_brace --foto cartella      l'anteprima (le stesse opzioni di oggetti.py)

Come il bottino: scolpite a un terzo del vero, tre materie a pezzo coi colori dei vertici di sempre; i colori stanno in oggetto_terra.gd, RICETTE. y in alto, l'origine è dove la cosa esce da terra.
Le foglie e i petali sono lamine vere (superfici esatte), le pietre sono scolpite.
"""
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from bottino import _di, _fai, _griglia, _colori, _lamina, _palla, _tornio  # noqa: E402
from oggetti import principale  # noqa: E402
from rada import insieme5  # noqa: E402
from scolpisci import V, anello, capsula, ellissoide, fondi, giro  # noqa: E402
from statue import consuma, rumore  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "mestieri.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "mestieri.json")
T = 2 * np.pi


def _verso(v):
    v = np.asarray(v, float); return v / max(np.linalg.norm(v), 1e-9)


def _stelo(punti, r0, r1, materia=0, n=6, luce=1.0):
    """Un tubo sottile lungo una curva."""
    P = np.array(punti, float); d = np.gradient(P, axis=0); d /= np.linalg.norm(d, axis=1, keepdims=True); u = _verso(np.cross(d[0], (0.31, 0.2, 0.93))); righe, nor = [], []
    for k in range(len(P)):
        u = _verso(u - (u @ d[k]) * d[k]); w = np.cross(d[k], u); a = np.linspace(0, T, n + 1); r = r0 + (r1 - r0) * k / (len(P) - 1); q = np.cos(a)[:, None] * u + np.sin(a)[:, None] * w; righe.append(P[k] + r * q); nor.append(q)
    return _griglia(np.array(righe), np.array(nor), _colori((n + 1) * len(P), materia, luce).reshape(len(P), n + 1, 4))


def _arco(da, verso, lungo, alto, cade, n=12):
    """Una curva che sale e poi ricade: gambi e nervature."""
    t = np.linspace(0, 1, n); v = np.array([np.sin(verso), 0, np.cos(verso)]); return np.asarray(da, float) + v * (lungo * t[:, None] ** 1.25) + np.array([0, 1, 0]) * (alto * np.sin(np.pi * 0.5 * np.clip(t * (1 + cade), 0, 2)))[:, None]


def _foglia(nerv, largo, materia, punta=None, da=0.0, a=1.0, conca=0.25, spesso=0.0012, onda=0.0, nu=6, profilo=None, luce=None, nv=10):
    """Una foglia lungo la sua nervatura. `da`-`a`: che pezzo (per farla di due colori); `conca`: quanto si piega a doccia."""
    N = np.array(nerv, float); s = np.linspace(0, 1, len(N))
    def punto(u, v):
        t = da + (a - da) * v; c = np.stack([np.interp(t, s, N[:, i]) for i in range(3)], -1); e = 0.004; d = np.stack([np.interp(np.clip(t + e, 0, 1), s, N[:, i]) - np.interp(np.clip(t - e, 0, 1), s, N[:, i]) for i in range(3)], -1)
        d /= np.maximum(np.linalg.norm(d, axis=-1, keepdims=True), 1e-9); lato = np.cross(d, np.broadcast_to(np.array([0.0, 1.0, 0.0]), d.shape)); lato /= np.maximum(np.linalg.norm(lato, axis=-1, keepdims=True), 1e-9); su = np.cross(lato, d)
        w = largo * (profilo(t) if profilo else np.sin(np.pi * np.clip(0.06 + 0.94 * t, 0, 1)) ** 0.75); x = (u * 2 - 1); p = c + lato * (x * w)[..., None] + su * (np.abs(x) ** 1.6 * w * conca + onda * np.sin(t * 19 + x * 2) * np.abs(x) * w)[..., None]
        return p[..., 0], p[..., 1], p[..., 2]
    return _lamina(punto, nu, nv, spesso, sopra=materia, sotto=materia, luce=luce or (lambda u, v: 0.62 + 0.38 * (da + (a - da) * v)))


# ------------------------------------------------------------------ le erbe
def cespo_brace():
    """Lame d'erba bruna che in cima diventano brace, e tre spighe di semi accesi."""
    c = np.random.default_rng(11); pz = []
    for k in range(17):
        g = T * k / 17 * 2.4 + c.uniform(-0.2, 0.2); fuori = c.uniform(0.05, 0.13) * (0.6 + 0.4 * (k % 3) / 2); n = _arco((0.012 * np.sin(g), 0, 0.012 * np.cos(g)), g, fuori, c.uniform(0.11, 0.185), c.uniform(0.0, 0.42)); w = c.uniform(0.0065, 0.0095)
        pz += [_foglia(n, w, 0, da=0.0, a=0.60, nu=2, nv=7, onda=0.05), _foglia(n, w, 1, da=0.58, a=1.0, nu=2, nv=6, onda=0.05)]
    for k, g in enumerate((0.3, 2.5, 4.4)):
        n = _arco((0, 0, 0), g, 0.045, 0.215 - 0.02 * k, 0.12); pz.append(_stelo(n, 0.0030, 0.0018, 0)); d = _verso(n[-1] - n[-3])
        for j in range(9):
            h = j / 9; a = j * 2.4; u = _verso(np.cross(d, (0.2, 0.1, 0.9))); w = np.cross(d, u); r = 0.0095 * np.sin(np.pi * (0.18 + 0.8 * h)); p = n[-1] - d * 0.030 + d * (0.052 * h) + r * (np.cos(a) * u + np.sin(a) * w); pz.append(_palla(tuple(p), 1.0, 7, 1, (0.0062, 0.0088, 0.0062)))
    pz.append(_palla((0, 0.002, 0), 1.0, 12, 2, (0.040, 0.013, 0.040)))
    return insieme5(*pz)


def orchidea_nebbia():
    """Due gambi arcuati carichi di fiori, sopra quattro foglie larghe. Il labbro del fiore è chiaro."""
    c = np.random.default_rng(23); pz = []
    for k, g in enumerate((0.4, 1.9, 3.5, 5.0)):
        n = _arco((0, 0, 0), g, 0.125, 0.052, 0.75); pz.append(_foglia(n, 0.024, 0, conca=0.45, onda=0.10, nu=6, luce=lambda u, v: 0.7 + 0.3 * np.abs(u * 2 - 1)))
    def fiore(q, verso, m):
        z = _verso(verso); x = _verso(np.cross((0, 1, 0), z)); y = np.cross(z, x); out = []
        for i, (a, l, w) in enumerate(((90, 0.026, 0.0085), (212, 0.024, 0.0085), (328, 0.024, 0.0085), (18, 0.027, 0.0125), (162, 0.027, 0.0125))):
            a = np.radians(a); r = np.cos(a) * x + np.sin(a) * y; t = np.linspace(0, 1, 9)[:, None]; n = q + r * l * m * t + z * (0.010 * np.sin(t * 2.4) - 0.004 * t) * m; out.append(_foglia(n, w * m, 1, conca=0.30, spesso=0.0009, nu=2, nv=5, luce=lambda u, v: 0.66 + 0.34 * v))
        t = np.linspace(0, 1, 8)[:, None]; n = q - y * 0.016 * m * t + z * (0.014 * t ** 0.8) * m; out.append(_foglia(n, 0.0088 * m, 2, conca=0.9, spesso=0.0010, nu=2, nv=4)); out.append(_palla(tuple(q + z * 0.004 * m), 0.0036 * m, 7, 2)); return out
    for g, alto, lungo, quanti in ((0.7, 0.235, 0.105, 5), (3.7, 0.195, 0.095, 4)):
        n = _arco((0, 0, 0), g, lungo, alto, 0.42, 22); pz.append(_stelo(n, 0.0036, 0.0016, 0))
        for i in range(quanti):
            j = 10 + int(11 * i / max(1, quanti - 1)); fu = np.array([np.sin(g + (0.75 if i % 2 else -0.75)), 0.10 - 0.06 * i, np.cos(g + (0.75 if i % 2 else -0.75))]); q = n[min(j, 21)] + _verso(fu) * 0.010; pz += fiore(q, fu + c.uniform(-0.15, 0.15, 3), 1.12 - 0.09 * i)
    return insieme5(*pz)


def radice_luna():
    """Un bulbo bianco mezzo fuori da terra, coi suoi anelli e le radichette, e cinque foglie a falce."""
    def f(p):
        x, y, z = p.T; an = np.arctan2(z, x); b = ellissoide(p, (0, 0.028, 0), (0.050, 0.046, 0.050)); b = b + 0.0022 * np.cos(y * 300 + 1.4 * np.sin(an * 2)) - 0.0018 * np.cos(an * 7); col = np.maximum(np.hypot(x, z) - 0.018 + 0.10 * (y - 0.065), np.abs(y - 0.080) - 0.020); b = fondi(b, col, 0.014); r = np.full(len(p), 9.0)
        for k in range(6):
            g = T * k / 6 + 0.4; e = 0.075 + 0.025 * (k % 3); m = V(0.055 * np.cos(g), 0.022, 0.055 * np.sin(g)); r = np.minimum(r, np.minimum(capsula(p, V(0.036 * np.cos(g), 0.018, 0.036 * np.sin(g)), m, 0.0088, 0.0062), capsula(p, m, V(e * np.cos(g + 0.5), -0.012, e * np.sin(g + 0.5)), 0.0062, 0.0028)))
        ter = np.maximum(ellissoide(p, (0, -0.012, 0), (0.098, 0.020, 0.098)) + 0.006 * (rumore(p, 60, 4) - 0.5), -0.006 - y); return _di((fondi(b, r, 0.008), 0), (ter, 2))
    pz = [_fai(f, (-0.108, -0.010, -0.108), (0.108, 0.106, 0.108), 0.0028, 3000, luce=(0.005, 0.015, 0.04))]
    for k in range(5):
        g = T * k / 5 + 0.25; t = np.linspace(0, 1, 16)[:, None]; v = np.array([np.sin(g), 0, np.cos(g)]); lato = np.array([np.cos(g), 0, -np.sin(g)]); h = 0.150 - 0.016 * (k % 2); n = np.array([0, 0.088, 0]) + v * (0.085 * np.sin(np.pi * t * 0.80)) + np.array([0, 1, 0]) * (h * t) + lato * (0.030 * np.sin(np.pi * t)); pz.append(_foglia(n, 0.0190, 1, conca=0.30, nu=6, profilo=lambda t: np.sin(np.pi * np.clip(0.10 + 0.90 * t, 0, 1)) ** 0.8, luce=lambda u, v: 0.70 + 0.30 * np.abs(u * 2 - 1)))
    return insieme5(*pz)


# ------------------------------------------------------------------ le vene
def _masso(p, seme, r=(0.150, 0.105, 0.125), spacchi=7):
    """Un masso tagliato a colpi: un ellissoide, piani di frattura, e la grana."""
    c = np.random.default_rng(seme); d = fondi(ellissoide(p, (0, 0.050, 0), r), ellissoide(p, (r[0] * 0.55, 0.030, 0.045), (r[0] * 0.55, r[1] * 0.72, r[2] * 0.62)), 0.030)
    for k in range(spacchi):
        n = _verso(c.normal(size=3) * (1, 0.7, 1) + (0, 0.25, 0)); d = np.maximum(d, p @ n - (0.072 + 0.030 * c.random() + 0.045 * n[1] ** 2 + 0.035 * abs(n[0])))
    return np.maximum(consuma(d, p, 0.010, 26, seme, 0.006), -0.012 - p[:, 1])


def _vena(seme, gocce=False):
    def f(p):
        d = _masso(p, seme); q = p + 0.030 * np.stack([rumore(p, 17, 1), rumore(p, 17, 2), rumore(p, 17, 3)], 1); s = np.abs(q @ _verso((0.55, 0.75, -0.35)) * 21 % 1.0 - 0.5); lung = rumore(p, 13, seme + 3); fil = np.maximum(d - 0.0052 * np.clip((lung - 0.40) * 5, 0, 1), (s - 0.105) * 0.045); fil = np.where(lung < 0.40, 9.0, fil)
        if gocce:
            c = np.random.default_rng(seme + 1)
            for k in range(26):
                g, h = c.uniform(0, T), c.uniform(-0.1, 0.95); v = _verso((np.cos(g) * np.sqrt(1 - h * h), h, np.sin(g) * np.sqrt(1 - h * h))); t = np.linspace(0.03, 0.19, 60); o = np.array([0, 0.045, 0]); dd = _masso(o + v * t[:, None], seme); i = np.argmax(dd > 0); q0 = o + v * t[i]; r = c.uniform(0.0055, 0.0120); fil = np.minimum(fil, ellissoide(p, tuple(q0 + (0, -0.002, 0)), (r, r * 1.25, r)))
        return _di((d, 0), (fil, 1))
    return _fai(f, (-0.180, -0.014, -0.150), (0.185, 0.175, 0.150), 0.0046, 4200, luce=(0.008, 0.025, 0.08))


def vena_ferro():
    """Un masso con le vene di ferro che ne escono a rilievo."""
    return _vena(31)


def vena_argento():
    """Lo stesso taglio, ma il metallo ha trasudato: gocce d'argento sulla pietra."""
    return _vena(47, True)


def sasso_stella():
    """Un sasso caduto dal cielo: impronte di pollice, crepe che danno ancora luce, e il cratere che si è fatto."""
    def f(p):
        x, y, z = p.T; q = p - V(0.005, 0.050, 0); d = ellissoide(q, (0, 0, 0), (0.104, 0.086, 0.096)); c = np.random.default_rng(5)
        for k in range(30):
            v = _verso(c.normal(size=3)); o = v * V(0.110, 0.092, 0.102); d = -fondi(-d, np.linalg.norm(q - o, axis=1) - c.uniform(0.018, 0.034), 0.006) if k % 3 else np.maximum(d, -(np.linalg.norm(q - o, axis=1) - c.uniform(0.016, 0.026)))
        d = d + 0.0035 * (rumore(p, 70, 8) - 0.5); cr = np.minimum(np.abs(rumore(p, 16, 21) - 0.5), np.abs(rumore(p, 16, 33) - 0.5)); cre = np.maximum(d - 0.0004, (cr - 0.020) * 0.06); d2 = np.maximum(d, -np.maximum((cr - 0.026) * 0.06, -(d + 0.010)))
        r = np.hypot(x, z); an = np.arctan2(z, x); orlo = np.hypot(r - 0.142 - 0.010 * np.cos(an * 5 + 1), (y + 0.006) * 1.3) - 0.030 - 0.012 * (rumore(p, 30, 6) - 0.5); ter = fondi(orlo, np.maximum(r - 0.14, np.abs(y + 0.010) - 0.012), 0.02); ter = np.maximum(ter, -0.012 - y)
        return _di((d2, 0), (np.maximum(cre, -(d + 0.0065)), 1), (ter, 2))
    return _fai(f, (-0.190, -0.014, -0.190), (0.190, 0.140, 0.190), 0.0046, 5200, luce=(0.008, 0.025, 0.08))


# ------------------------------------------------------------------ i cristalli
def _prisma(p, base, verso, lungo, r, seme=0, lati=6, punta=0.34):
    """Distanza da un prisma a sei facce con la punta storta; torna anche quanto si è vicini a uno spigolo."""
    v = _verso(verso); u = _verso(np.cross(v, (0.3 + 0.1 * seme, 0.2, 0.9))); w = np.cross(v, u); q = p - V(*base); h, a, b = q @ v, q @ u, q @ w; c = np.random.default_rng(seme); k = np.arange(lati) * T / lati + seme; m = r * (1 + 0.16 * c.uniform(-1, 1, lati)); facce = np.stack([a * np.cos(g) + b * np.sin(g) - m[i] for i, g in enumerate(k)], 0)
    cima = np.stack([(a * np.cos(g) + b * np.sin(g)) * 0.70 + (h - lungo * (1 - 0.10 * c.random())) * 0.55 for g in k], 0); tutte = np.vstack([facce, cima, (-h - 0.02)[None]]); o = np.sort(tutte, axis=0); return o[-1], o[-1] - o[-2]


def _grappolo(p, voci):
    d = np.full(len(p), 9.0); s = np.full(len(p), 9.0)
    for i, (b, v, l, r) in enumerate(voci):
        q, e = _prisma(p, b, v, l, r, i + 1); s = np.where(q < d, e, s); d = np.minimum(d, q)
    return d, s


def _voci(seme, quanti, alto, r, apre=0.75, raggio=0.050):
    c = np.random.default_rng(seme); out = [((0, 0, 0), (0.08, 1, 0.05), alto, r)]
    for k in range(quanti):
        g = T * k / quanti + c.uniform(-0.25, 0.25); e = raggio * c.uniform(0.7, 1.15); out.append(((e * np.cos(g), -0.004, e * np.sin(g)), (apre * np.cos(g) * c.uniform(0.6, 1.1), 1, apre * np.sin(g) * c.uniform(0.6, 1.1)), alto * c.uniform(0.42, 0.78), r * c.uniform(0.55, 0.85)))
    return out


def quarzo_fonte():
    """Un grappolo di prismi trasparenti su un piede di roccia."""
    voci = _voci(3, 8, 0.205, 0.024)
    def f(p):
        d, s = _grappolo(p, voci); r = ellissoide(p, (0, -0.004, 0), (0.105, 0.030, 0.098)) + 0.010 * (rumore(p, 28, 3) - 0.5); r = np.maximum(r, -0.012 - p[:, 1]); return _di((d, 0), (np.where(s < 0.0022, d - 0.0003, 9.0), 1), (r, 2))
    return _fai(f, (-0.125, -0.014, -0.125), (0.130, 0.222, 0.130), 0.0040, 4200, luce=(0.006, 0.018, 0.05))


def ametista_velata():
    """Un uovo di pietra spaccato: dentro, i denti viola tutti rivolti al centro."""
    c = np.random.default_rng(9); C = np.array([0, 0.078, 0]); n = _verso((0.10, 0.42, 1.0)); denti = []
    while len(denti) < 120:
        v = _verso(c.normal(size=3))
        if v @ n < 0.42:
            denti.append((v, c.uniform(0.018, 0.034), c.uniform(0.0075, 0.0115)))
    def f(p):
        q = p - C; e = ellissoide(p, tuple(C), (0.092, 0.096, 0.088)) + 0.007 * (rumore(p, 24, 5) - 0.5); taglio = q @ n - 0.026 - 0.010 * (rumore(p, 30, 7) - 0.5); gu = np.maximum(np.maximum(e, taglio), -(ellissoide(p, tuple(C), (0.074, 0.078, 0.070)))); vi = np.full(len(p), 9.0)
        for v, l, r in denti:
            b = v * V(0.078, 0.082, 0.074); h = -(q - b) @ v; w = np.linalg.norm(q - b + h[:, None] * v, axis=1); vi = np.minimum(vi, np.maximum((w - r * np.clip(1 - h / l, 0, 1)) * 0.85, -h - 0.004))
        vi = np.maximum(vi, taglio - 0.006); ter = np.maximum(ellissoide(p, (0, -0.010, 0), (0.090, 0.020, 0.080)), -0.012 - p[:, 1]); return _di((gu, 0), (vi, 1), (ter, 2))
    return _fai(f, (-0.108, -0.014, -0.104), (0.108, 0.190, 0.104), 0.0036, 6000, luce=(0.006, 0.02, 0.05))


def cristallo_vuoto():
    """Schegge nere, lisce, coi fili accesi: la più alta non tocca terra."""
    voci = [((0.0, 0.050, 0.0), (0.10, 1, -0.06), 0.225, 0.027), ((0.062, 0.0, 0.018), (0.55, 1, 0.10), 0.135, 0.019), ((-0.058, 0.0, 0.030), (-0.50, 1, 0.30), 0.150, 0.018), ((-0.022, 0.0, -0.060), (-0.12, 1, -0.60), 0.120, 0.017), ((0.040, 0.0, -0.052), (0.35, 1, -0.45), 0.090, 0.014), ((0.010, 0.0, 0.066), (0.05, 1, 0.70), 0.075, 0.013)]
    def f(p):
        d, s = _grappolo(p, voci); r = ellissoide(p, (0, -0.010, 0), (0.105, 0.020, 0.100)) + 0.008 * (rumore(p, 34, 12) - 0.5); r = np.maximum(r, -0.012 - p[:, 1])
        return _di((d, 0), (np.where((s < 0.0030), d - 0.0004, 9.0), 1), (r, 2))
    return _fai(f, (-0.150, -0.014, -0.140), (0.160, 0.292, 0.150), 0.0040, 4200, luce=(0.006, 0.018, 0.05))


# ------------------------------------------------------------------ il calderone
def calderone():
    """Una pentola panciuta di ferro nero coi manici ad anello, su tre pietre con la brace sotto; il brodo fuma (il fumo lo fa raccolta.gd)."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); an = np.arctan2(z, x); fuori = ellissoide(p, (0, 0.150, 0), (0.128, 0.100, 0.128)); dentro = ellissoide(p, (0, 0.156, 0), (0.116, 0.092, 0.116)); pen = np.maximum(np.maximum(fuori, -dentro), y - 0.206); pen = np.minimum(pen, np.hypot(np.maximum(np.abs(r - 0.112) - 0.010, 0), np.maximum(np.abs(y - 0.208) - 0.006, 0)) - 0.0035)
        pen = np.minimum(pen, np.maximum(np.abs(np.linalg.norm((p - V(0, 0.150, 0)) / V(1.28, 1.0, 1.28), axis=1) - 0.1005) - 0.0045, np.abs(y - 0.160) - 0.0060)); pen = np.minimum(pen, anello(np.stack([np.abs(x), y, z], 1), (0.146, 0.168, 0), 2, 0.020, 0.0052))
        for k in range(14):
            g = T * k / 14; pen = np.minimum(pen, ellissoide(p, (0.1295 * np.cos(g), 0.160, 0.1295 * np.sin(g)), (0.0062, 0.0062, 0.0062)))
        pie = np.full(len(p), 9.0)
        for k in range(3):
            g = T * k / 3 + 0.5; pie = np.minimum(pie, ellissoide(p, (0.092 * np.cos(g), 0.038, 0.092 * np.sin(g)), (0.038, 0.050, 0.034)) + 0.007 * (rumore(p, 26, 40 + k) - 0.5))
        bra = np.maximum(ellissoide(p, (0, 0.004, 0), (0.082, 0.026, 0.082)) + 0.014 * (rumore(p, 55, 3) - 0.5), -0.006 - y); bro = np.maximum(r - 0.108, np.abs(y - 0.190 - 0.0025 * np.sin(x * 90) * np.cos(z * 80)) - 0.006); return _di((np.minimum(pen, pie), 0), (bra, 1), (bro, 2))
    return _fai(f, (-0.182, -0.008, -0.150), (0.182, 0.224, 0.150), 0.0042, 5200, luce=(0.008, 0.025, 0.07))


FORME = {"cespo_brace": cespo_brace, "orchidea_nebbia": orchidea_nebbia, "radice_luna": radice_luna, "vena_ferro": vena_ferro, "vena_argento": vena_argento, "sasso_stella": sasso_stella,
         "quarzo_fonte": quarzo_fonte, "ametista_velata": ametista_velata, "cristallo_vuoto": cristallo_vuoto, "calderone": calderone}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, tuple(FORME))
    if os.path.exists(DATI):
        os.remove(DATI)          # niente punti annotati: non servono
