#!/usr/bin/env python3
"""Il Borgo dell'Aurora (Blocco 36): godot/modelli/luogo_neve.glb. Qui la luce si pesca. In fondo alla valle fredda l'aurora scende così bassa che resta impigliata nelle reti stese fra i tetti; la mattina la gente del borgo, gente
di mare senza mare, ci trova dentro dei pezzi di luce e li mette a dormire nel ghiaccio. Le case hanno per tetto la barca con cui erano arrivati, capovolta; la neve che ci sta sopra è una bestia che dorme.

    python3 tools/effetti/luogo_neve.py [--solo neve_casa_a,neve_manto_a --foto CARTELLA --viste=30:12] [--dentro]      # poi tools/banco/importa.sh

Attrezzi e materie di borgo.py; metri veri, y in alto, il davanti verso +z. Due ricette (luogo_neve.gd): `neve_casa_*`, `neve_prua_*`, legni e corde vanno con borgo.gdshader; tutto quello che è neve o ghiaccio (`neve_manto_*`, pini,
volpi, lanterne, dune) con neve_soffice.gdshader, che delle materie ne legge quattro: PIETRA = neve (`a`: quanto respira), LUCE = ghiaccio (`a`: quanta aurora ha dentro), LEGNO = corteccia, FOGLIA = aghi.
Le case sono fatte di misura W x D e nel gioco si allargano fino a quelle di shared/luoghi.js.
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (ARGILLA, CARBONE, CARTA, FERRO, FOGLIA, LACCA, LEGNO, LUCE, ORO, PAGLIA, PIETRA, RAME, STOFFA, TAVOLA, Mucchio, Pezzo, al_vento, annota, asse, corda, griglia, pietra, principale, scolpito, telo, tornito,  # noqa: E402
                   tronco, verso)
from scolpisci import V, capsula, catena, ellissoide, fondi, togli  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "../../godot/modelli/luogo_neve.glb")
DATI = os.path.join(QUI, "../../godot/dati/luogo_neve.json")
W, D = 7.0, 5.6                 # la casa di misura
NEVE, GHIACCIO, SCORZA, AGHI = PIETRA, LUCE, LEGNO, FOGLIA


# ------------------------------------------------------------------ la barca capovolta che fa da tetto
class Barca:
    """La chiglia corre da poppa (dietro, -z) a prua, sopra la porta. t: da poppa (0) a prua (1); h: dall'orlo (0, in basso) alla chiglia (1)."""
    def __init__(self, colmo=4.75, sella=0.30, prua=2.0, poppa=0.55, orlo=0.62, alza=0.85, gronda=2.32, rientra=1.15):
        self.colmo, self.sella, self.orlo, self.alza, self.gronda, self.rientra = colmo, sella, orlo, alza, gronda, rientra; self.z0, self.z1 = -D / 2 - poppa, D / 2 + prua; self.m, self.n = 1.55, 2.0

    def largo(self, t): return (W / 2 + self.orlo) * (0.88 + 0.12 * liscio(0.0, 0.30, t)) * np.sqrt(np.maximum(1 - np.clip((t - 0.50) / 0.50, 0, 1) ** 2.3, 0.0))
    def basso(self, t): return self.gronda + 0.10 * (1 - t) ** 2 + self.alza * np.clip((t - 0.45) / 0.55, 0, 1) ** 2
    def alto(self, t): return self.colmo - self.sella * np.sin(np.pi * np.clip(t, 0, 1)) + 0.42 * np.clip(t, 0, 1.2) ** 3
    def fine(self, h): return self.z1 - self.rientra * np.clip(h, 0, 1) ** 1.7

    def __call__(self, t, h, fuori=0.0):
        """Il punto del fasciame, `fuori` metri in fuori."""
        t, h = np.broadcast_arrays(np.asarray(t, float), np.asarray(h, float)); f = lambda t, h: np.stack([self.largo(t) * np.maximum(1 - h ** self.n, 0) ** (1 / self.m), self.basso(t) + (self.alto(t) - self.basso(t)) * h, self.z0 + t * (self.fine(h) - self.z0)], -1)
        p = f(t, h)
        if np.any(fuori):
            e = 1e-3; a = f(np.clip(t + e, 0, 1), h) - f(np.clip(t - e, 0, 1), h); b = f(t, np.clip(h + e, 0, 1)) - f(t, np.clip(h - e, 0, 1)); n = np.cross(b, a); n /= np.maximum(np.linalg.norm(n, axis=-1), 1e-9)[..., None]; n = np.where((n[..., :1] < 0), -n, n); p = p + n * np.asarray(fuori)[..., None]
        return p

    def dentro(self, p):
        h = np.full(len(p), 0.4)
        for _ in range(12):
            t = np.clip((p[:, 2] - self.z0) / np.maximum(self.fine(h) - self.z0, 0.1), 0, 1); h = 0.4 * h + 0.6 * np.clip((p[:, 1] - self.basso(t)) / (self.alto(t) - self.basso(t)), -0.5, 1.5)
        return (np.abs(p[:, 0]) < self.largo(t) * np.maximum(1 - np.clip(h, 0, 1) ** self.n, 0) ** (1 / self.m)) & (h < 1) & (p[:, 2] > self.z0) & (p[:, 2] < self.fine(np.clip(h, 0, 1)))

    def distanza(self, p):
        """Quanto dista il fasciame (più di zero fuori), e il t, h del suo punto più vicino. A prua, dove si chiude a lama, nessuna formula corta ci prende: si misura una volta per tutte su una griglia di 18 cm, contro una nuvola
        fitta di punti, e poi si legge fra un nodo e l'altro. Quello che sta sotto l'orlo, dentro casa, conta come dentro."""
        if not hasattr(self, "campo"):
            t = np.unique(np.concatenate([np.linspace(0, 1, 110), 1 - np.geomspace(1e-4, 0.06, 16)])); T, H = np.meshgrid(t, np.sin(np.linspace(0, 1, 46) * np.pi / 2), indexing="ij");             q, th = self(T, H).reshape(-1, 3), np.stack([T, H], -1).reshape(-1, 2); po = self(np.zeros(30), np.linspace(0, 1, 30)); po = np.concatenate([po * V(u, 1, 1) for u in np.linspace(0, 1, 10)])
            Q = np.concatenate([q, q * V(-1, 1, 1), po, po * V(-1, 1, 1)]).astype(np.float32); th = np.concatenate([th, th, *[np.column_stack([np.zeros(len(po)), np.tile(np.linspace(0, 1, 30), 10)])] * 2])
            self.a0, self.pa = V(-5.1, 1.5, -4.3), 0.18; k = np.array([58, 32, 56]); g = np.stack(np.meshgrid(*[np.arange(x) for x in k], indexing="ij"), -1).reshape(-1, 3) * self.pa + self.a0; r = []
            for c in np.array_split(g.astype(np.float32), 90):
                i = ((c * c).sum(1)[:, None] + (Q * Q).sum(1)[None] - 2 * c @ Q.T).argmin(1); d = np.linalg.norm(c - Q[i], axis=1); r.append(np.column_stack([np.where(self.dentro(c.astype(float)), -d, d), th[i]]))
            self.campo = np.concatenate(r).reshape(*k, 3)
        x = (p - self.a0) / self.pa; k = np.array(self.campo.shape[:3]); x = np.clip(x, 0, k - 1.001); b = x.astype(int); f = x - b; r = 0.0
        for a in range(8):
            o = np.array([a & 1, a >> 1 & 1, a >> 2]); w = np.where(o, f, 1 - f).prod(1); i = b + o; r = r + self.campo[i[:, 0], i[:, 1], i[:, 2]] * w[:, None]
        return r[:, 0], r[:, 1], r[:, 2]

    def mezza(self, y, z):
        """Quanto è larga dentro (mezza) all'altezza y, al taglio z."""
        y = np.asarray(y, float); h = np.clip((y - self.gronda) / (self.colmo - self.gronda), 0, 1)
        for _ in range(4):
            t = np.clip((z - self.z0) / (self.fine(h) - self.z0), 0, 1); h = np.clip((y - self.basso(t)) / (self.alto(t) - self.basso(t)), 0, 1)
        return self.largo(t) * np.maximum(1 - h ** self.n, 0) ** (1 / self.m)


def fasciame(M, B, seme, corsi=7, nuda=(0.0, 1.0)):
    """Le tavole della barca, a corsi sovrapposti, col rovescio e le ordinate sotto prua. Sotto la neve bastano due corsi larghi: `nuda` non si usa per togliere, il manto copre da sé."""
    rng = np.random.default_rng(seme); q = np.linspace(0, 1, 22); q = np.sort(np.unique(np.concatenate([q, [0.93, 0.97, 0.985]]))); vv = np.sin(np.linspace(0, 1, corsi + 1) * np.pi / 2) ** 0.92
    for lato in (1, -1):
        for i in range(corsi):
            h0, h1 = vv[i], min(1.0, vv[i + 1] + 0.035); T, H = np.meshgrid(q, np.array([h0, h0, (h0 + h1) / 2, h1]), indexing="ij"); fu = np.array([0.0, 0.040, 0.034, 0.006])[None] + 0.010 * np.sin(q * 9 + i * 2.1 + lato)[:, None]; P = B(T, H, np.repeat(fu, len(q), 0) if len(fu) == 1 else fu) * V(lato, 1, 1)
            l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[:, 1], axis=0), axis=1))]); lar = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P[len(q) // 3], axis=0), axis=1))]); s = rng.random()
            uv = np.stack([np.repeat(lar[None], len(q), 0) + s * 6, np.repeat(l[:, None], 4, 1) + s * 9], -1); g = griglia(P, uv, m=TAVOLA, a=np.clip(0.55 + rng.uniform(-0.12, 0.22), 0, 1), b=np.tile([0.3, 0.75, 0.0, 0.0], (len(q), 1)), s=s, k=np.tile([0.5, 0.9, 1.0, 0.75], (len(q), 1))); M += g.orienta(lambda c, lato=lato: np.column_stack([c[:, 0] * 1.0, (c[:, 1] - 2.0) * 1.0, np.zeros(len(c))]))
        # il rovescio: si vede sotto la gronda e sotto la prua
        for da, a, h in ((0.62, 1.0, 1.0), (0.0, 0.62, 0.32)):
            T, H = np.meshgrid(np.linspace(da, a, 9 if h == 1.0 else 5), np.linspace(0.0, h, 6 if h == 1.0 else 3), indexing="ij"); P = B(T, H, -0.03 * np.ones_like(T)) * V(lato, 1, 1); g = griglia(P, np.stack([H * 3.2, T * 8.0], -1) + 2.0, m=TAVOLA, a=0.72, s=rng.random(), k=0.42); M += g.orienta(lambda c: np.column_stack([-c[:, 0], np.full(len(c), 1.5), np.zeros(len(c))]) * -1.0 if False else np.column_stack([-c[:, 0], -np.ones(len(c)) * 2.0, np.zeros(len(c))]))
        for t in (0.70, 0.80, 0.89):                                                                                  # le ordinate, sotto la prua
            hh = np.linspace(0.02, 0.97, 7); M += tronco(B(np.full(7, t), hh, -0.09 * np.ones(7)) * V(lato, 1, 1), [0.055] * 7, int(rng.integers(9999)), 5, 0.6, 0.02, ("taglio", "niente"), 0.75)
        # l'orlo: un tondino grosso, da poppa a prua
        tt = np.linspace(0, 1, 15); M += tronco(B(tt, np.zeros(15), 0.045 * np.ones(15)) * V(lato, 1, 1), [0.062] * 15, seme + 31 + lato, 6, 0.5, 0.02, ("taglio", "niente"), 0.5)
    # lo specchio di poppa e la chiglia con la ruota di prua
    hh = np.linspace(0, 1, 9); x = B(np.zeros(9), hh)[:, 0]; y = B(np.zeros(9), hh)[:, 1]
    for r in range(5):
        a_, b_ = r / 5, (r + 1) / 5; ya, yb = y[0] + (y[-1] - y[0]) * a_, y[0] + (y[-1] - y[0]) * b_; xa, xb = np.interp([ya, yb], y, x); P = np.array([[(-xa, ya, B.z0 - 0.01), (0, ya, B.z0 - 0.01), (xa, ya, B.z0 - 0.01)], [(-xb, yb, B.z0 - 0.01), (0, yb, B.z0 - 0.01), (xb, yb, B.z0 - 0.01)]]); P[1, :, 2] += 0.03; M += griglia(P, np.stack([P[..., 1], P[..., 0] + 5], -1), m=TAVOLA, a=0.6 + 0.06 * (r % 3), s=rng.random(), b=np.array([[0.7] * 3, [0.0] * 3])).orienta(V(0, 0, -1))
    tt = np.linspace(0.0, 1.0, 12); ch = B(tt, np.ones(12)) + V(0, 0.05, 0); hh = np.linspace(1.0, 0.0, 8); ru = B(np.ones(8), hh) + V(0, 0, 0.05); ru[:, 0] = 0; ch[:, 0] = 0; c = np.vstack([ch[:-1], ru, [ru[-1] + V(0, -0.34, 0.16)]]); M += tronco(c, np.concatenate([np.full(11, 0.085), np.linspace(0.095, 0.12, 8), [0.10]]), seme + 5, 7, 0.4, 0.03, ("taglio", "taglio"), 0.35, schiaccia=0.8)
    return c


# ------------------------------------------------------------------ i muri di tronchi
def muri(M, B, seme):
    rng = np.random.default_rng(seme); r, passo = 0.150, 0.288; z = D / 2
    for faccia in (1, -1):                                                                                            # davanti e dietro salgono fin sotto la barca
        for i in range(20):
            y = 0.16 + i * passo; m = W / 2 + 0.34 if y < B.gronda + 0.05 else float(B.mezza(y + r * 0.6, z * faccia)) - 0.05
            if m < 0.35:
                break
            su = y >= B.gronda + 0.05; M += tronco(np.array([(-m, y, z * faccia), (0, y + rng.uniform(-0.015, 0.015), z * faccia), (m, y, z * faccia)]), [r * rng.uniform(0.93, 1.05), r, r * rng.uniform(0.93, 1.05)], int(rng.integers(1e6)), 8, 1.3, 0.035, ("niente", "niente") if su else ("taglio", "taglio"), 0.0).copia(k=0.92)
        yy = np.linspace(-0.55, B.colmo - 0.35, 12); mm = np.where(yy < B.gronda, W / 2, np.minimum(W / 2, B.mezza(yy, z * faccia))); P = np.stack([np.stack([mm * v, yy, np.full(12, faccia * (z + 0.055))], -1) for v in (-1, 0, 1)], 1); M += griglia(P, P[..., :2] + 6, m=ARGILLA, a=0.0, k=0.62, s=rng.random()).orienta(V(0, 0, faccia))
    for lato in (1, -1):
        for i in range(8):
            y = 0.16 + passo * 0.5 + i * passo; m = D / 2 + 0.34; M += tronco(np.array([(W / 2 * lato, y, -m), (W / 2 * lato, y + rng.uniform(-0.015, 0.015), 0), (W / 2 * lato, y, m)]), [r * rng.uniform(0.93, 1.05), r, r * rng.uniform(0.93, 1.05)], int(rng.integers(1e6)), 8, 1.3, 0.035, ("taglio", "taglio"), 0.0).copia(k=0.92)
        P = np.array([[(lato * (W / 2 + 0.055), y, v * D / 2) for v in (-1, 1)] for y in (-0.55, B.gronda + 0.3)]); M += griglia(P, P[..., [2, 1]] + 6, m=ARGILLA, a=0.0, k=0.6, s=rng.random()).orienta(V(lato, 0, 0))
    for i in range(22):                                                                                               # lo zoccolo di sassi
        g = i / 22 * 4; k = int(g); u = g - k; a, b = [((-1, 1), (1, 1)), ((1, 1), (1, -1)), ((1, -1), (-1, -1)), ((-1, -1), (-1, 1))][k]; x, zz = (a[0] + (b[0] - a[0]) * u) * (W / 2 + 0.05), (a[1] + (b[1] - a[1]) * u) * (D / 2 + 0.05)
        c = np.array([(0.36 * np.cos(w) * rng.uniform(0.85, 1.15), 0.30 * np.sin(w) * rng.uniform(0.85, 1.15)) for w in np.linspace(0, 2 * np.pi, 8)[:-1]]) + V(x, zz, 0)[:2]; M += pietra(c, rng.uniform(0.06, 0.16), 0.06, int(rng.integers(1e6)), PIETRA, 0.2, 0.03, 0.75)


def finestra(M, c, giro, largo, alto, seme, scuri=True, lume=1.0):
    """Una finestrella: carta oleata, crociera, davanzale, due scuri dipinti. `giro`: da che parte guarda (gradi)."""
    rng = np.random.default_rng(seme); es = []; x = np.linspace(-largo, largo, 3); y = np.linspace(-alto, alto, 3); X, Y = np.meshgrid(x, y); P = np.stack([X, Y, np.zeros_like(X)], -1); es.append(griglia(P, np.stack([X, Y], -1) * 1.25, m=CARTA, a=0.0, s=(seme * 0.37) % 1.0).orienta(V(0, 0, 1)))
    for v in (-1, 1):
        es += [asse((largo + 0.10, 0.055, 0.085), seme + v, 0.012, 0.003, TAVOLA, 0.35).posa((0, v * (alto + 0.03), 0.02)), asse((0.055, alto + 0.05, 0.080), seme + 4 + v, 0.012, 0.003, TAVOLA, 0.35).posa((v * (largo + 0.03), 0, 0.02))]
    es += [asse((0.020, alto, 0.022), seme + 9, 0.005, 0.0, TAVOLA, 0.45).posa((0, 0, 0.03)), asse((largo, 0.020, 0.022), seme + 10, 0.005, 0.0, TAVOLA, 0.45).posa((0, 0.02, 0.03)), asse((largo + 0.22, 0.032, 0.15), seme + 11, 0.012, 0.004, TAVOLA, 0.30).posa((0, -alto - 0.10, 0.09))]
    if scuri:
        for v in (-1, 1):
            l = largo * 0.56; g = rng.uniform(8, 26); s = Mucchio()
            for j in range(3): s += asse((l / 3 - 0.006, alto + 0.04, 0.016), seme + 20 + j + v * 5, 0.006, 0.002, LACCA, float(rng.uniform(0.05, 0.22))).posa((v * (l / 3 + j * l * 2 / 3), 0, 0))
            for yy in (-0.55, 0.55): s += asse((l * 0.94, 0.035, 0.014), seme + 30, 0.005, 0.0, LACCA, 0.12).posa((v * l, yy * alto, 0.026))
            es += [p.posa((0, 0, 0), (0, -v * g, 0)).posa((v * (largo + 0.09), 0, 0.06)) for p in s.pezzi]
    n = V(np.sin(np.radians(giro)), 0, np.cos(np.radians(giro)))
    for p in es: M += p.posa(c, (0, giro, 0))
    M.lume(V(*c) + n * 0.42 + V(0, 0.02, 0), 2.5, 0.75 * lume, 0.22); M.lume(V(*c) + n * 0.16, 1.1, 0.35 * lume, 0.18)


def porta(M, x, seme, alta=2.02, larga=0.56):
    """La porta: doghe, due traverse a coda di pesce, il battente è un amo; sopra, un vetro da cui filtra la luce."""
    rng = np.random.default_rng(seme); z = D / 2 + 0.165
    for j in range(4): M += asse((larga / 4 - 0.005, alta / 2, 0.028), seme + j, 0.008, 0.002, TAVOLA, 0.18 + 0.05 * (j % 2)).posa((x - larga + larga / 4 + j * larga / 2, alta / 2 + 0.08, z))
    for y in (0.42, 1.62):
        for v in (-1, 1): c = np.array([(0.0, -0.05), (0.40, -0.035), (0.52, -0.105), (0.50, 0.0), (0.52, 0.105), (0.40, 0.035), (0.0, 0.05)]) * V(v, 1, 0)[:2]; M += pietra(c * 0.98, 0.016, 0.005, seme + 40, FERRO, 0.3, 0.0, 0.0).posa((0, 0, 0), (90, 0, 0)).posa((x, y + 0.08, z + 0.030))
    for v in (-1, 1): M += asse((0.085, alta / 2 + 0.10, 0.10), seme + 9 + v, 0.016, 0.006, LEGNO, 0.0).posa((x + v * (larga + 0.09), alta / 2 + 0.10, z))
    M += asse((larga + 0.26, 0.10, 0.12), seme + 12, 0.018, 0.006, LEGNO, 0.0).posa((x, alta + 0.26, z)); t = np.linspace(0, 1, 9); g = np.pi * 1.25 * t
    am = np.stack([x + 0.36 + 0.055 * np.sin(g) * 0 + 0.0 * t, 1.16 - 0.15 * np.minimum(t * 2, 1) - 0.05 * np.sin(np.clip(t * 2 - 1, 0, 1) * np.pi), z + 0.055 + 0.055 * (1 - np.cos(np.clip(t * 2 - 1, 0, 1) * np.pi)) * 0.5], -1); M += tronco(am, np.linspace(0.013, 0.010, 9), seme + 14, 5, 0.05, 0.0, ("taglio", "punta"), 0.0, FERRO)
    c = np.array([(np.cos(w) * 0.13, np.sin(w) * 0.13) for w in np.linspace(0, 2 * np.pi, 13)[:-1]]); M += Pezzo(np.vstack([[(0, 0, 0)], np.column_stack([c, np.zeros(12)])]) + V(x, 1.60, z + 0.034), np.array([(0, i, i % 12 + 1) for i in range(1, 13)])[:, [0, 1, 2]], np.vstack([[(0, 0)], c * 1.5]), m=CARTA, a=0.0, s=(seme * 0.61) % 1).orienta(V(0, 0, 1)); g = np.linspace(0, 2 * np.pi, 13); M += tronco(np.stack([x + np.cos(g) * 0.145, 1.60 + np.sin(g) * 0.145, np.full(13, z + 0.036)], -1), [0.022] * 13, seme + 15, 5, 0.1, 0.0, ("niente", "niente"), 0.0, RAME)
    M.lume(V(x, 1.60, z + 0.30), 1.4, 0.45, 0.12)
    c = np.array([(-0.95, 0.0), (-0.80, 0.62), (0.0, 0.78), (0.86, 0.60), (0.98, 0.0), (0.9, -0.12), (-0.9, -0.12)]) + V(x, D / 2 + 0.22, 0)[:2]; M += pietra(c, 0.10, 0.045, seme + 17, PIETRA, 0.1, 0.02, 0.6)


def camino(M, x, z, da, a, seme, r=0.34):
    """Un camino di sassi, storto."""
    rng = np.random.default_rng(seme); n = int((a - da) / 0.24)
    for i in range(n):
        y = da + i * 0.24; q = r * (1.10 - 0.16 * i / n); g0 = rng.uniform(0, 6.28)
        for j in range(6):
            g = g0 + j * np.pi / 3; w = q * 1.08; c = np.array([(q * 0.55, -w * 0.46), (q * 1.12, -w * 0.42), (q * 1.12, w * 0.42), (q * 0.55, w * 0.46)]) @ np.array([(np.cos(g), np.sin(g)), (-np.sin(g), np.cos(g))]); M += pietra(c + rng.uniform(-0.012, 0.012, 2), 0.225, 0.035, int(rng.integers(1e6)), PIETRA, float(rng.uniform(0, 0.5)), 0.01, 0.0).posa((x + 0.04 * np.sin(i * 0.7), y, z))
    c = np.array([(np.cos(w) * r * 1.22, np.sin(w) * r * 1.22) for w in np.linspace(0, 2 * np.pi, 9)[:-1]]); M += pietra(c, 0.08, 0.03, seme + 3, PIETRA, 0.5, 0.0, 0.0).posa((x, a, z)); annota("fumo", M.nome, V(x, a + 0.16, z)) if hasattr(M, "nome") else None


# ------------------------------------------------------------------ quello che sta attorno a una casa
def pesce(lungo, seme, m=RAME, a=0.35):
    """Un pesce messo a seccare, appeso per la coda: testa in giù."""
    t = np.linspace(0, 1, 7); r = lungo * 0.115 * np.sin(np.pi * np.clip(t * 0.92 + 0.06, 0, 1)) ** 0.7; r[0] = lungo * 0.03; es = [tornito([(max(q, 0.004), -lungo * (0.14 + 0.86 * u)) for q, u in zip(r, t)], 8, seme, m, a, 0.02, schiaccia=(0.48, 1.0))]; c = np.array([(0, 0.02), (lungo * 0.13, 0.13 * lungo), (lungo * 0.05, 0.10 * lungo), (0, -lungo * 0.18), (-lungo * 0.05, 0.10 * lungo), (-lungo * 0.13, 0.13 * lungo)])
    P = np.array([(0, y, x) for x, y in c]); f = np.array([(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5)]); es += [Pezzo(P + V(0.004, 0, 0), f, c * 3, m=m, a=a, s=0.3).orienta(V(1, 0, 0)), Pezzo(P - V(0.004, 0, 0), f, c * 3, m=m, a=a, s=0.3).orienta(V(-1, 0, 0))]; return borgo.unisci(es)


def racchetta(seme):
    """Una racchetta da neve: un ramo piegato a goccia e l'intreccio."""
    g = np.linspace(0, 2 * np.pi, 19); x = 0.17 * np.sin(g) * (1 - 0.35 * np.cos(g) * 0.6); y = 0.36 * np.cos(g) + 0.05; es = [tronco(np.stack([x, y, 0 * g], -1), [0.016] * 19, seme, 5, 0.09, 0.0, ("niente", "niente"), 0.4), tronco([(0, -0.31, 0), (0, -0.62, 0.01)], [0.018, 0.012], seme + 1, 5, 0.3, 0.0, ("niente", "taglio"), 0.4)]
    for i in range(-2, 3): h = 0.155 * np.sqrt(max(0, 1 - (i / 3.1) ** 2)); es += [corda([(-h, 0.05 + i * 0.11, 0), (h, 0.05 + i * 0.11 + 0.05, 0)], 0.006, seme + i + 9, 3, 0.5), corda([(-h, 0.05 + i * 0.11 + 0.05, 0.005), (h, 0.05 + i * 0.11, 0.005)], 0.006, seme + i + 19, 3, 0.5)]
    return borgo.unisci(es)


def catasta(M, c, giro, lunga, alta, seme):
    rng = np.random.default_rng(seme); es = []; y, i = 0.075, 0
    while y < alta:
        x = -lunga / 2 + (0.075 if i % 2 else 0.0)
        while x < lunga / 2: r = rng.uniform(0.060, 0.088); es.append(tronco([(x, y, -0.24 + rng.uniform(-0.03, 0.03)), (x, y, 0.24 + rng.uniform(-0.03, 0.05))], [r, r * 0.95], int(rng.integers(1e6)), 7, 0.6, 0.05, ("niente", "taglio"), 0.0)); x += 0.155
        y += 0.134; i += 1
    for p in es: M += p.posa(c, (0, giro, 0))


def _casa(quale):
    def fa():
        k = "abc".index(quale); B = BARCHE[quale]; M = Mucchio(); rng = np.random.default_rng(9100 + k * 77); muri(M, B, 9000 + k * 10); c = fasciame(M, B, 9200 + k * 10); z = D / 2
        porta(M, (0.0, -0.35, 0.30)[k], 9300 + k * 30); px = (0.0, -0.35, 0.30)[k]
        for v in (-1, 1):
            finestra(M, (px + v * 2.08, 1.32, z + 0.175), 0, 0.34, 0.33, 9400 + k * 40 + v); g = [(v * 2.35, 0.0, z + 1.02), (v * 2.42, 1.2, z + 1.06), (v * 2.30, B.basso(0.86) + 0.05, z + 1.0)]; M += tronco(g, [0.115, 0.095, 0.105], 9500 + k * 7 + v, 8, 0.4, 0.09, ("taglio", "taglio"), 0.0)          # i pali sotto la prua
            finestra(M, (v * (W / 2 + 0.175), 1.36, (-0.7, 0.55, -0.2)[k] * v), 90 * v, 0.30, 0.30, 9450 + k * 40 + v, scuri=k != 1)
        finestra(M, ((1.5, -1.4, 0.2)[k], 1.36, -z - 0.175), 180, 0.30, 0.28, 9470 + k * 40, scuri=False); finestra(M, (px * 0.4, 3.35, z + 0.17), 0, 0.22, 0.22, 9480 + k * 40, scuri=False, lume=0.7)
        M.nome = "neve_casa_" + quale; camino(M, (1.75, -1.75, 1.6)[k], (-1.25, -0.9, -1.5)[k], 3.1, 5.55, 9600 + k * 9)
        annota("prua", M.nome, c[10] + V(0, 0.10, 0.06)); annota("lume", M.nome, V(px, B.basso(0.93) - 0.10, z + 1.25))
        if quale == "a":                                                                                              # il pesce messo a seccare sotto la gronda, la legna
            x = W / 2 + 0.44; M += tronco([(x, 2.12, -2.3), (x, 2.10, 0.0), (x, 2.13, 2.2)], [0.028] * 3, 9701, 6, 0.8, 0.05, ("taglio", "taglio"), 0.2); [M.__iadd__([corda([(x, 2.12, u), (x, 2.00, u)], 0.006, i, 3, 0.4), pesce(rng.uniform(0.42, 0.62), i, RAME, float(rng.uniform(0.15, 0.5))).posa((x, 2.00, u), (0, rng.uniform(-25, 25), rng.uniform(-4, 4)))]) for i, u in enumerate(np.linspace(-2.0, 1.95, 9) + rng.uniform(-0.07, 0.07, 9))]
            catasta(M, (-W / 2 - 0.50, 0.0, -0.9), -90, 2.3, 1.05, 9710)
        elif quale == "b":                                                                                            # racchette appese, un paio di sci, il barile
            for i, (x, g) in enumerate(((1.18, 6), (1.52, -7))): M += racchetta(9720 + i).posa((0, 0, 0), (0, 0, g)).posa((x * 1.0 - 0.0, 2.12, z + 0.19))
            for i in (0, 1): M += [p for p in [tronco([(-1.18 - i * 0.16, 0.02, z + 0.62), (-1.20 - i * 0.15, 1.1, z + 0.36), (-1.22 - i * 0.14, 1.95, z + 0.22), (-1.23 - i * 0.14, 2.10, z + 0.34)], [0.050, 0.052, 0.045, 0.02], 9730 + i, 6, 0.4, 0.0, ("taglio", "punta"), 0.1, schiaccia=1.9)]]
            catasta(M, (W / 2 + 0.50, 0.0, 0.7), 90, 1.7, 0.80, 9740)
        else:                                                                                                         # la panca, la canna da pesca e il secchio
            M += [asse((0.80, 0.035, 0.18), 9750, 0.014, 0.006, TAVOLA, 0.4).posa((-1.95, 0.46, z + 0.55)), *[asse((0.05, 0.22, 0.15), 9751 + i, 0.012, 0.004, TAVOLA, 0.5).posa((-1.95 + v * 0.62, 0.22, z + 0.55)) for i, v in enumerate((-1, 1))]]
            M += tronco([(2.62, 0.0, z + 0.55), (2.55, 1.3, z + 0.40), (2.42, 2.6, z + 0.42)], [0.022, 0.016, 0.008], 9756, 5, 0.5, 0.05, ("taglio", "punta"), 0.1); catasta(M, (-W / 2 - 0.50, 0.0, 0.5), -90, 1.9, 0.90, 9760)
        return M.finisci(0.10)
    return fa


# ------------------------------------------------------------------ la neve sul tetto: una bestia che dorme
def _ell(p, c, r, gira=None):
    return ellissoide(p, V(*c), V(*r), gira)


def _cap(p, a, b, ra, rb):
    return capsula(p, V(*a), V(*b), ra, rb)


def _orso(p):
    """Dorme lungo la chiglia col muso da una parte, su una zampa che pende dalla gronda."""
    d = _ell(p, (-0.15, 5.10, -1.85), (1.70, 1.28, 1.45)); d = fondi(d, _ell(p, (0.05, 5.02, -0.75), (1.60, 1.12, 1.30)), 0.5); d = fondi(d, _ell(p, (0.15, 5.05, 0.35), (1.42, 1.08, 1.10)), 0.55); d = fondi(d, _ell(p, (0.66, 5.08, 1.10), (0.92, 0.72, 0.80)), 0.45); d = fondi(d, _ell(p, (1.02, 5.12, 1.72), (0.74, 0.62, 0.78), borgo.ruota((12, 22, 0))), 0.26); d = fondi(d, _ell(p, (1.32, 4.90, 2.46), (0.35, 0.29, 0.42), borgo.ruota((14, 20, 0))), 0.10)
    for v in (-1, 1): d = fondi(d, _ell(p, (0.92 + v * 0.50, 5.68, 1.42 - v * 0.16), (0.22, 0.24, 0.12)), 0.07)
    d = fondi(d, catena(p, np.array([(1.45, 4.55, 0.9), (2.25, 4.32, 1.9), (2.95, 3.80, 2.45), (3.30, 3.10, 2.60)]), [0.55, 0.46, 0.42, 0.40], 0.05), 0.14); d = fondi(d, _ell(p, (1.65, 4.60, -1.55), (0.98, 1.05, 1.25), borgo.ruota((0, 18, 0))), 0.32); d = fondi(d, _cap(p, (1.9, 4.25, -0.6), (2.35, 3.95, 0.15), 0.42, 0.36), 0.22); d = fondi(d, _ell(p, (-1.70, 4.60, -1.5), (0.95, 0.95, 1.20)), 0.45)
    return fondi(d, _ell(p, (-0.2, 5.20, -3.18), (0.26, 0.24, 0.20)), 0.08)


def _volpe(p):
    """Acciambellata: la coda grossa le gira attorno e pende dalla gronda."""
    d = _ell(p, (0.05, 5.10, -1.45), (1.55, 1.12, 1.35)); d = fondi(d, _ell(p, (0.0, 5.08, -0.5), (1.38, 1.0, 1.2)), 0.5); d = fondi(d, _ell(p, (-0.18, 5.08, 0.35), (1.18, 0.92, 1.05)), 0.5); d = fondi(d, _ell(p, (-0.60, 5.12, 1.05), (0.74, 0.62, 0.72)), 0.4); d = fondi(d, _ell(p, (-0.85, 5.22, 1.62), (0.60, 0.52, 0.62)), 0.20); d = fondi(d, _cap(p, (-1.00, 5.08, 2.05), (-1.32, 4.80, 2.78), 0.32, 0.10), 0.12)
    for v in (-1, 1): d = fondi(d, _cap(p, (-0.80 + v * 0.36, 5.55, 1.40), (-0.78 + v * 0.52, 6.30, 1.18), 0.26, 0.04), 0.06)
    return fondi(d, catena(p, np.array([(1.0, 4.95, -2.2), (2.15, 4.62, -1.5), (2.72, 4.25, -0.2), (3.10, 3.85, 1.0), (3.42, 3.15, 1.75), (3.62, 2.45, 1.95)]), [0.40, 0.55, 0.64, 0.60, 0.44, 0.10], 0.06), 0.22)


def _lepre(p):
    """Le orecchie lunghe distese all'indietro sul dorso."""
    d = _ell(p, (0.0, 5.02, -1.55), (1.75, 1.40, 1.50)); d = fondi(d, _ell(p, (0.0, 4.90, -0.55), (1.52, 1.18, 1.25)), 0.5); d = fondi(d, _ell(p, (-0.05, 4.85, 0.35), (1.30, 1.00, 1.15)), 0.5); d = fondi(d, _ell(p, (-0.36, 5.02, 1.10), (0.78, 0.68, 0.75)), 0.4); d = fondi(d, _ell(p, (-0.55, 5.22, 1.70), (0.62, 0.60, 0.72)), 0.22); d = fondi(d, _ell(p, (-0.66, 5.02, 2.26), (0.36, 0.30, 0.32)), 0.10)
    for v in (-1, 1): d = fondi(d, catena(p, np.array([(-0.50 + v * 0.24, 5.72, 1.45), (-0.30 + v * 0.46, 6.18, 0.70), (-0.05 + v * 0.66, 6.22, -0.35)]), [0.16, 0.25, 0.08], 0.03), 0.05); d = fondi(d, _cap(p, (v * 1.0, 4.50, 1.2), (v * 1.25, 4.35, 2.35), 0.42, 0.30), 0.14); d = fondi(d, _ell(p, (v * 1.55, 4.55, -1.4), (0.95, 1.05, 1.25)), 0.25)
    return fondi(d, _ell(p, (0.0, 5.05, -3.12), (0.46, 0.46, 0.36)), 0.08)


BESTIE = {"a": _orso, "b": _volpe, "c": _lepre}


def _manto(quale):
    def fa():
        k = "abc".index(quale); B = BARCHE[quale]; bestia = BESTIE[quale]; rng = np.random.default_rng(9800 + k); lato = (-1, 1, -1)[k] * (-1 if quale == "b" else 1); camino_ = V((1.75, -1.75, 1.6)[k], 0, (-1.25, -0.9, -1.5)[k])
        def f(p):
            d0, t, h = B.distanza(p); hh = np.clip(h, 0, 1); tt = np.clip(t, 0, 1); gobbe = rumore(p * V(0.55, 0.35, 0.55), 1.0, 41 + k) - 0.5; sp = 0.26 + 0.12 * hh + 0.16 * gobbe - 0.06 * liscio(0.85, 1.0, tt)
            sp = sp * (0.62 + 0.38 * liscio(0.0, 0.30, hh)); d = d0 - sp; gr = B(np.linspace(0.0, 1.0, 26), np.zeros(26), 0.10 * np.ones(26)) + V(0, 0.04, 0); q = np.column_stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]]); basso_ = p[:, 1] < 3.9
            if basso_.any(): o = np.full(len(p), 9.0); o[basso_] = catena(q[basso_], gr, 0.15 + 0.05 * np.sin(np.arange(26) * 1.9 + k)); d = fondi(d, o, 0.10)
            b = bestia(p); d = fondi(d, b, 0.24); respira = liscio(0.55, -0.35, b)
            # da una parte la neve è scivolata giù e si vedono le tavole: un taglio netto, col bordo spesso
            zc = (0.15, 0.9, -0.5)[k]; via = np.maximum(np.abs(p[:, 2] - zc) - (0.95 + 0.35 * np.sin(p[:, 1] * 2.3) + 0.25 * gobbe), hh - (0.60 + 0.10 * np.sin(p[:, 2] * 3.1))); via = np.where(p[:, 0] * lato > 0.2, via, 1.0); d = togli(d, via - 0.0, 0.09)
            d = np.maximum(d, -(d0 + 0.015)); d = -fondi(-d, -(B.basso(np.clip((p[:, 2] - B.z0) / (B.z1 - B.z0), 0, 1)) - 0.10 - p[:, 1]), 0.05); d = np.maximum(d, -(np.hypot(p[:, 0] - camino_[0], p[:, 2] - camino_[2]) - 0.50)); d = np.maximum(d, B.z0 - 0.30 - p[:, 2])
            return d * 0.9, {"m": NEVE, "a": respira}
        M = Mucchio(); M += scolpito(f, (-4.75, 1.9, -3.85), (4.75, 7.0, 5.35), 0.066, 6800, luce=(0.10, 0.30, 0.80), largo=0.30, seme=k)
        # i ghiaccioli, dove la gronda gocciola
        T = np.linspace(0.04, 0.985, 58)
        for v in (-1, 1):
            for t in T:
                if rng.random() < 0.34 or (v == lato and abs(B(t, 0.0)[2] - (0.15, 0.9, -0.5)[k]) < 0.9):
                    continue
                q = B(t, 0.0, 0.02) * V(v, 1, 1) + V(rng.uniform(-0.03, 0.07) * v, -0.08, rng.uniform(-0.03, 0.03)); l = 0.10 + 0.52 * rng.random() ** 2.4; r = 0.016 + 0.030 * l; M += tornito([(r * 1.5, 0.05), (r, -0.02), (r * 0.78, -l * 0.35), (r * 0.52, -l * 0.66), (0.0, -l)][::-1], 5, int(rng.integers(1e6)), GHIACCIO, 0.0, 0.10).posa(q)
        return M.finisci(0.14, parla="") if False else M.finisci(0.14, togli=False)
    return fa


# ------------------------------------------------------------------ le polene: una bestia diversa per casa
def _polena(quale):
    def f(p):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; q = np.column_stack([x, y, z]); collo = catena(p, np.array([(0, -0.30, -0.22), (0, 0.05, -0.06), (0, 0.36, 0.06)]), [0.15, 0.135, 0.125], 0.03); n = np.zeros(len(p))
        if quale == "lontra":
            d = fondi(collo, _ell(p, (0, 0.50, 0.12), (0.150, 0.135, 0.185)), 0.06); d = fondi(d, _ell(p, (0, 0.455, 0.285), (0.082, 0.062, 0.070)), 0.035); d = fondi(d, _ell(q, (0.125, 0.585, 0.05), (0.036, 0.036, 0.022)), 0.015); d = np.minimum(d, _ell(p, (0, 0.480, 0.352), (0.030, 0.022, 0.018))); occhio = _ell(q, (0.082, 0.545, 0.245), (0.022, 0.024, 0.018)); d = fondi(d, _cap(q, (0.10, 0.02, 0.05), (0.035, 0.12, 0.17), 0.045, 0.035), 0.03)
        elif quale == "aringa":
            d = fondi(collo, _ell(p, (0, 0.46, 0.14), (0.105, 0.165, 0.30)), 0.07); d = np.maximum(d, -(_ell(p, (0, 0.40, 0.46), (0.05, 0.026, 0.10)))); d = fondi(d, np.maximum(_ell(p, (0, 0.62, -0.02), (0.022, 0.16, 0.14)), 0.0 * n - 9), 0.02); d = np.minimum(d, _ell(q, (0.115, 0.36, 0.02), (0.012, 0.070, 0.115), ruota_((0, -18, 25)))); occhio = _ell(q, (0.086, 0.505, 0.295), (0.026, 0.036, 0.036)); d = d - 0.006 * np.sin(y * 60) * np.sin(z * 46) * liscio(0.25, 0.05, z)
        elif quale == "airone":
            collo = catena(p, np.array([(0, -0.30, -0.22), (0, 0.02, 0.06), (0, 0.28, -0.05), (0, 0.55, 0.00), (0, 0.66, 0.10)]), [0.13, 0.095, 0.070, 0.062, 0.062], 0.03); d = fondi(collo, _ell(p, (0, 0.685, 0.14), (0.070, 0.066, 0.115)), 0.04); d = fondi(d, _cap(p, (0, 0.675, 0.22), (0, 0.625, 0.62), 0.036, 0.007), 0.02); d = np.minimum(d, _cap(p, (0, 0.735, 0.06), (0, 0.70, -0.30), 0.024, 0.006)); occhio = _ell(q, (0.056, 0.705, 0.175), (0.016, 0.018, 0.018))
        elif quale == "foca":
            d = fondi(collo - 0.03, _ell(p, (0, 0.50, 0.12), (0.175, 0.165, 0.19)), 0.07); d = fondi(d, _ell(q, (0.050, 0.445, 0.285), (0.070, 0.058, 0.060)), 0.03); d = np.minimum(d, _ell(p, (0, 0.490, 0.335), (0.032, 0.024, 0.018))); occhio = _ell(q, (0.090, 0.555, 0.255), (0.034, 0.036, 0.026))
        elif quale == "gufo":
            d = fondi(collo - 0.02, _ell(p, (0, 0.50, 0.08), (0.195, 0.185, 0.17)), 0.06); disco = _ell(q, (0.082, 0.515, 0.215), (0.092, 0.105, 0.045)); d = togli(d, disco, 0.02); d = np.minimum(d, _cap(p, (0, 0.50, 0.21), (0, 0.435, 0.285), 0.026, 0.008)); d = fondi(d, _cap(q, (0.125, 0.63, 0.09), (0.175, 0.77, 0.07), 0.050, 0.010), 0.03); occhio = _ell(q, (0.080, 0.520, 0.190), (0.040, 0.042, 0.030))
        else:
            d = fondi(collo, _ell(p, (0, 0.49, 0.11), (0.120, 0.125, 0.170)), 0.06); d = fondi(d, _ell(p, (0, 0.445, 0.255), (0.072, 0.066, 0.065)), 0.03); d = np.minimum(d, _ell(p, (0, 0.475, 0.315), (0.022, 0.016, 0.014))); d = fondi(d, catena(q, np.array([(0.055, 0.60, 0.04), (0.085, 0.78, -0.04), (0.090, 0.96, -0.16)]), [0.032, 0.050, 0.014], 0.01), 0.02); occhio = _ell(q, (0.098, 0.520, 0.185), (0.020, 0.026, 0.026))
        d = d - 0.0035 * np.sin((z * 0.8 + y) * 95 + 3 * np.sin(x * 25)); m = np.where(occhio < 0.004, FERRO, LEGNO); d = np.minimum(d, occhio)
        return d, {"m": m, "a": 0.0}
    def fa():
        M = Mucchio(); M += scolpito(f, (-0.34, -0.48, -0.48), (0.34, 1.06, 0.74), 0.0115, 2300, luce=(0.02, 0.05, 0.12), largo=0.02, seme=len(quale)); g = np.linspace(0, 2 * np.pi, 11)
        for i in range(3): M += tronco(np.stack([np.cos(g) * 0.155, np.full(11, -0.10 + i * 0.045) + 0.02 * np.sin(g), np.sin(g) * 0.155 - 0.105 + 0.02 * i], -1), [0.021] * 11, i, 5, 0.09, 0.0, ("niente", "niente"), 0.0, PAGLIA)
        return M.finisci(0.03, terra=False)
    return fa


def ruota_(g): return borgo.ruota(g)


# ------------------------------------------------------------------ il cancello: due volpi di ghiaccio
def _scheggiato(d, p, quanto, grana, seme):
    """Ghiaccio tagliato con l'ascia: facce piane e spigoli, non pelle."""
    q = p / grana; b = np.floor(q); r1 = np.full(len(p), 9.0); r2 = r1.copy()
    for o in np.stack(np.meshgrid(*[(-1, 0, 1)] * 3, indexing="ij"), -1).reshape(-1, 3):
        c = b + o; h = np.sin(c @ np.array([[127.1, 269.5, 113.5], [311.7, 183.3, 271.9], [74.7, 246.1, 124.6]]) + seme) * 43758.5453; e = np.linalg.norm(c + (h - np.floor(h)) - q, axis=1); r2 = np.where(e < r1, r1, np.minimum(r2, e)); r1 = np.minimum(r1, e)
    return d + quanto * (r1 * r1 - 0.35)


def volpe_corpo():
    """Seduta, la coda attorno alle zampe. Alta due metri e mezzo con la testa, che è a parte."""
    def f(p):
        q = np.column_stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]]); d = _cap(p, (0, 0.52, -0.30), (0, 1.32, 0.08), 0.43, 0.295); d = fondi(d, _ell(q, (0.27, 0.42, -0.16), (0.30, 0.42, 0.50)), 0.10); d = fondi(d, _ell(p, (0, 1.12, 0.20), (0.285, 0.42, 0.25)), 0.10); d = fondi(d, _cap(p, (0, 1.30, 0.08), (0, 1.74, 0.17), 0.265, 0.205), 0.10)
        d = fondi(d, _cap(q, (0.155, 0.98, 0.25), (0.145, 0.10, 0.43), 0.135, 0.080), 0.05); d = fondi(d, _ell(q, (0.145, 0.065, 0.50), (0.098, 0.075, 0.150)), 0.03); d = fondi(d, _ell(q, (0.36, 0.075, 0.18), (0.115, 0.085, 0.235)), 0.04)
        d = fondi(d, catena(p, np.array([(0.10, 0.30, -0.66), (0.48, 0.22, -0.56), (0.74, 0.20, -0.12), (0.66, 0.18, 0.36), (0.34, 0.14, 0.72)]), [0.12, 0.20, 0.235, 0.20, 0.03], 0.03), 0.05)
        ciuffi = np.abs(np.sin(p[:, 0] * 26 + 2.2 * np.sin(p[:, 1] * 9))) * 0.020 * liscio(0.55, 0.85, p[:, 1]) * liscio(0.05, 0.25, p[:, 2]); return _scheggiato(d - ciuffi, p, 0.040, 0.17, 3.0), {"m": GHIACCIO, "a": 1.0}
    M = Mucchio(); M += scolpito(f, (-0.80, -0.06, -0.95), (1.05, 2.02, 0.90), 0.026, 4200, luce=(0.04, 0.12, 0.35), largo=0.06, seme=1); annota("collo", "neve_volpe_corpo", V(0, 1.72, 0.16))
    def g(p):                                                                                                         # il mucchio di neve su cui sta
        r = np.hypot(p[:, 0] / 1.35, p[:, 2] / 1.25); return (p[:, 1] - 0.30 * np.exp(-(r / 0.95) ** 4) + 0.24 - 0.07 * (rumore(p * V(1.4, 0, 1.4), 1.0, 77) - 0.5) + 0.10 * r) * 0.8, {"m": NEVE, "a": 0.0}
    M += scolpito(g, (-1.9, -0.32, -1.8), (1.9, 0.30, 1.8), 0.075, 700, luce=(0.05, 0.2, 0.5), largo=0.05, seme=2).posa((0.05, 0.0, 0.0)); return M.finisci(0.06, togli=False)


def volpe_testa():
    """Il perno è in cima al collo; guarda +z."""
    def f(p):
        q = np.column_stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]]); d = fondi(_cap(p, (0, -0.12, -0.04), (0, 0.10, 0.03), 0.205, 0.180), _ell(p, (0, 0.17, 0.10), (0.232, 0.200, 0.245)), 0.06); d = fondi(d, _cap(q, (0.13, 0.10, 0.12), (0.345, -0.01, -0.02), 0.105, 0.008), 0.05); d = fondi(d, _cap(p, (0, 0.115, 0.27), (0, 0.045, 0.62), 0.118, 0.040), 0.06); d = fondi(d, _ell(p, (0, 0.062, 0.655), (0.036, 0.030, 0.030)), 0.008)
        orecchio = _cap(q * V(1, 1, 1.9), (0.128, 0.28, 0.06), (0.215, 0.70, -0.02), 0.120, 0.010); d = fondi(d, orecchio, 0.03); d = togli(d, _cap(q * V(1, 1, 1.5), (0.135, 0.33, 0.150), (0.200, 0.60, 0.075), 0.066, 0.010), 0.012); d = togli(d, _cap(q, (0.075, 0.180, 0.315), (0.165, 0.225, 0.235), 0.015, 0.011), 0.008); d = togli(d, _cap(q, (0.0, 0.005, 0.60), (0.115, 0.045, 0.34), 0.008, 0.005), 0.006)
        return _scheggiato(d, p, 0.022, 0.115, 9.0), {"m": GHIACCIO, "a": 1.0}
    M = Mucchio(); M += scolpito(f, (-0.42, -0.36, -0.30), (0.42, 0.76, 0.74), 0.0155, 2600, luce=(0.02, 0.06, 0.16), largo=0.03, seme=3); return M.finisci(0.03, terra=False, togli=False)


# ------------------------------------------------------------------ i lampioni: canne da pesca che piegano sotto il peso di un pezzo d'aurora
def canna():
    M = Mucchio(); rng = np.random.default_rng(9850); P = np.array([(0, -0.35, 0), (0.0, 0.9, 0.0), (-0.05, 1.9, 0.02), (0.06, 2.75, 0.0), (0.42, 3.38, 0.0), (0.98, 3.62, 0.0), (1.46, 3.42, 0.0), (1.66, 3.16, 0.0)]); M += tronco(P, [0.092, 0.080, 0.070, 0.058, 0.044, 0.030, 0.020, 0.013], 9851, 8, 0.25, 0.07, ("taglio", "taglio"), 0.0)
    for y, x in ((1.05, 0.0), (2.05, -0.04), (2.86, 0.09)):
        for i in range(4): g = np.linspace(0, 2 * np.pi, 9); M += tronco(np.stack([x + np.cos(g) * 0.088, y + i * 0.030 + 0.01 * np.sin(g), np.sin(g) * 0.088], -1), [0.015] * 9, i, 4, 0.1, 0.0, ("niente", "niente"), 0.0, PAGLIA)
    q = P[3:] + V(0, 0.055, 0); M += corda(np.vstack([[(0.03, 1.30, 0.075)], [(0.07, 2.2, 0.085)], q]), 0.0075, 7, 4, 0.3, PAGLIA, 0.1); M += tornito([(0.0, 0.02), (0.085, 0.0), (0.085, 0.10), (0.0, 0.12)], 10, 9853, TAVOLA, 0.3, 0.01).posa((0, 0, 0), (90, 0, 0)).posa((0.0, 1.28, 0.07))          # il mulinello
    M += tronco([(0.0, 1.28, 0.19), (0.06, 1.24, 0.20), (0.06, 1.24, 0.25)], [0.010, 0.010, 0.014], 9854, 4, 0.1, 0.0, ("taglio", "taglio"), 0.0, FERRO)
    for i in range(6):
        g = i * np.pi / 3 + 0.3; c = np.array([(np.cos(w) * rng.uniform(0.11, 0.17), np.sin(w) * rng.uniform(0.11, 0.17)) for w in np.linspace(0, 2 * np.pi, 7)[:-1]]) + V(np.cos(g) * 0.22, np.sin(g) * 0.22, 0)[:2]; M += pietra(c, rng.uniform(0.14, 0.26), 0.05, int(rng.integers(1e6)), PIETRA, 0.2, 0.02, 0.2)
    annota("punta", "neve_canna", V(1.67, 3.13, 0.0)); return M.finisci(0.05)


def lanterna():
    """Il ghiaccio squadrato in una rete di corda, con la neve in testa. L'origine è dove si aggancia."""
    M = Mucchio()
    def f(p):
        q = np.abs(p - V(0, -0.62, 0)) - V(0.150, 0.180, 0.150); d = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.030; return _scheggiato(d, p, 0.030, 0.16, 5.0), {"m": GHIACCIO, "a": 1.0}
    M += scolpito(f, (-0.24, -0.88, -0.24), (0.24, -0.36, 0.24), 0.022, 420, largo=0.02, seme=4)
    M += scolpito(lambda p: (fondi(_ell(p, (0.01, -0.405, 0), (0.200, 0.066, 0.195)), _ell(p, (-0.04, -0.375, 0.02), (0.10, 0.065, 0.10)), 0.05), {"m": NEVE, "a": 0.0}), (-0.25, -0.50, -0.25), (0.25, -0.28, 0.25), 0.024, 170, seme=5)
    M += corda([(0, 0.02, 0), (0, -0.30, 0)], 0.010, 1, 5, 0.2)
    for g in (0.0, 0.5, 1.0, 1.5): a = np.pi * g; d = V(np.cos(a), 0, np.sin(a)); M += tronco(np.array([V(0, -0.30, 0), d * 0.12 + V(0, -0.36, 0), d * 0.198 + V(0, -0.45, 0), d * 0.200 + V(0, -0.78, 0), d * 0.10 + V(0, -0.835, 0), V(0, -0.86, 0)]), [0.010] * 6, 3, 4, 0.2, 0.0, ("niente", "niente"), 0.0, PAGLIA)
    x = np.array([(1, 1), (0, 1.02), (-1, 1), (-1.02, 0), (-1, -1), (0, -1.02), (1, -1), (1.02, 0), (1, 1)]) * 0.188
    for y in (-0.53, -0.70): M += tronco(np.stack([x[:, 0], np.full(9, y), x[:, 1]], -1), [0.010] * 9, 4, 4, 0.3, 0.0, ("niente", "niente"), 0.0, PAGLIA)
    M += tornito([(0.0, -0.93), (0.020, -0.915), (0.024, -0.88), (0.012, -0.85), (0.0, -0.845)], 7, 6, PAGLIA, 0.3); return M.finisci(0.03, terra=False, togli=False)


# ------------------------------------------------------------------ il Lume: il pescato grosso
def ganci():
    """Tre ami da pesca grandi come un uomo, piantati in un giro di sassi: tengono la boccia."""
    M = Mucchio(); rng = np.random.default_rng(9870)
    for i in range(11):
        g = i * 2 * np.pi / 11; w0, w1 = g + 0.03, g + 2 * np.pi / 11 - 0.03; r0, r1 = 0.62, rng.uniform(1.30, 1.42); c = np.array([(np.sin(w) * r, np.cos(w) * r) for w, r in ((w0, r0), (w0, r1), ((w0 + w1) / 2, r1 * 1.03), (w1, r1), (w1, r0))]); M += pietra(c, rng.uniform(0.24, 0.36), 0.06, int(rng.integers(1e6)), PIETRA, float(rng.uniform(0, 0.4)), 0.03, 0.4)
    for i in range(3):
        g = 0.35 + i * 2 * np.pi / 3; d = V(np.sin(g), 0, np.cos(g)); pr = [(1.05, -0.2), (1.16, 0.9), (1.24, 1.9), (1.16, 2.70), (0.86, 3.22), (0.44, 3.30), (0.16, 3.04), (0.13, 2.80)]; P = np.array([d * r + V(0, y, 0) for r, y in pr]); M += tronco(P, [0.105, 0.080, 0.078, 0.088, 0.092, 0.082, 0.060, 0.012], 9871 + i, 8, 0.22, 0.02, ("taglio", "punta"), 0.0, FERRO)
        M += tronco(np.array([d * 0.20 + V(0, 3.02, 0), d * 0.34 + V(0, 2.93, 0), d * 0.42 + V(0, 2.98, 0)]), [0.045, 0.026, 0.004], 9880 + i, 6, 0.1, 0.0, ("niente", "punta"), 0.0, FERRO)
        for k in range(5): h = np.linspace(0, 2 * np.pi, 10); t = V(np.cos(g), 0, -np.sin(g)); c = d * (1.13 + 0.004 * k) + V(0, 0.75 + k * 0.040, 0); M += tronco(np.array([c + (d * np.cos(a) + t * np.sin(a)) * 0.098 for a in h]), [0.021] * 10, k, 4, 0.1, 0.0, ("niente", "niente"), 0.0, PAGLIA)
        M += corda([d * 1.22 + V(0, 0.80, 0.0), d * 1.36 + V(0, 0.52, 0), d * 1.30 + V(0, 0.36, 0)], 0.016, 3, 4, 0.2)
    for i, (g, r) in enumerate(((1.35, 1.62), (3.05, 1.70), (5.2, 1.60))):                                             # i secchi per prenderne un po', col mestolo
        c = V(np.sin(g) * r, 0.0, np.cos(g) * r); M += tornito([(0.0, 0.0), (0.150, 0.0), (0.165, 0.02), (0.195, 0.30), (0.180, 0.30), (0.150, 0.05), (0.0, 0.045)], 12, 9890 + i, TAVOLA, 0.35, 0.01).posa(c); [M.__iadd__(tornito([(0.170 + 0.090 * y, y), (0.180 + 0.090 * y, y + 0.012), (0.170 + 0.090 * y, y + 0.030)], 12, i, FERRO, 0.4, 0.0).posa(c)) for y in (0.06, 0.22)]
        a = np.linspace(-1.35, 1.35, 7); M += tronco(np.stack([np.sin(a) * 0.20, 0.30 + np.cos(a) * 0.20 - 0.04, 0.02 * np.cos(a) + 0.12], -1) + c, [0.008] * 7, i, 4, 0.1, 0.0, ("niente", "niente"), 0.0, FERRO); M += tronco(np.array([(0.05, 0.16, -0.05), (0.13, 0.42, -0.10), (0.20, 0.60, -0.14)]) + c, [0.012, 0.011, 0.009], 9895 + i, 5, 0.2, 0.0, ("taglio", "taglio"), 0.2, TAVOLA)
    return M.finisci(0.06)


def boccia():
    """La boccia di ghiaccio con dentro un'aurora intera; ai piedi, nei secchi, i pezzi già rotti."""
    M = Mucchio(); M += scolpito(lambda p: (_scheggiato(np.linalg.norm((p - V(0, 1.92, 0)) * V(1, 0.97, 1), axis=1) - 0.955, p, 0.055, 0.42, 1.0), {"m": GHIACCIO, "a": 1.0}), (-1.12, 0.80, -1.12), (1.12, 3.05, 1.12), 0.060, 1500, largo=0.06, seme=6); rng = np.random.default_rng(9900)
    M += scolpito(lambda p: (fondi(_ell(p, (0.03, 2.80, -0.02), (0.60, 0.20, 0.56)), _ell(p, (-0.10, 2.92, 0.05), (0.32, 0.15, 0.30)), 0.10), {"m": NEVE, "a": 0.0}), (-0.75, 2.55, -0.75), (0.75, 3.12, 0.75), 0.050, 420, seme=7)
    for g, r in ((1.35, 1.62), (3.05, 1.70), (5.2, 1.60)):
        for k in range(4): c = V(np.sin(g) * r, 0.20 + 0.05 * k, np.cos(g) * r) + rng.uniform(-0.07, 0.07, 3) * V(1, 0.3, 1); l = rng.uniform(0.07, 0.12); M += Pezzo(np.array([(0, 1.5, 0), (1, 0, 0.1), (0.1, 0, 1), (-1, 0.1, 0), (0, 0, -1), (0, -1.1, 0)]) * l @ borgo.ruota(rng.uniform(0, 360, 3)).T + c, np.array([(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)]), m=GHIACCIO, a=1.0, s=rng.random()).orienta(lambda x, c=c: x - c)
    for i in range(7): g = i * 0.9 + 0.2; r = 1.02 + 0.2 * (i % 3) * 0.6; M += tornito([(0.0, -rng.uniform(0.18, 0.42)), (0.020, -0.10), (0.036, 0.0), (0.0, 0.05)], 5, i, GHIACCIO, 0.4, 0.1).posa((np.sin(g) * 0.46 * r, 1.16 + 0.05 * (i % 2), np.cos(g) * 0.46 * r))
    return M.finisci(0.10, togli=False)


# ------------------------------------------------------------------ i pini
def pino(quale):
    """Neve a cuscini sui rami che ricadono, gli aghi scuri sotto, il tronco che si vede in basso; da un lato la neve è scivolata via."""
    def fa():
        rng = np.random.default_rng(9920 + quale); alto = (5.3, 4.4, 6.1)[quale]; giri = (6, 5, 7)[quale]; R0 = (1.80, 1.65, 1.75)[quale]; rami = []; gonne = []; nudo = rng.uniform(0, 6.28)
        for i in range(giri):
            t = i / (giri - 1); y = 0.95 + (alto - 1.55) * t ** 0.92; R = R0 * (1 - t) ** 0.85 + 0.34; n = max(5, int(round(9 - 3.4 * t))); g0 = rng.uniform(0, 6.28); gonne.append((y, R, t))
            for k in range(n):
                g = g0 + k * 2 * np.pi / n + rng.uniform(-0.16, 0.16); r = R * rng.uniform(0.84, 1.12); d = V(np.sin(g), 0, np.cos(g)); via = np.cos(g - nudo) > 0.72 and t < 0.75; rami.append((np.array([V(0, y + 0.20, 0) + d * r * 0.30, V(0, y + 0.06, 0) + d * r * 0.66, V(0, y - 0.20 - 0.15 * r, 0) + d * r]), np.array([0.13, 0.215, 0.085]) * (0.60 + 0.40 * R / R0), via))
        cima = alto - 0.55
        def f(p):
            aghi = np.full(len(p), 9.0); neve = aghi.copy(); mosso = (rumore(p * 7.0, 1.0, 5 + quale) - 0.5); r = np.hypot(p[:, 0], p[:, 2])
            for P, ra, via in rami:
                vicino = np.linalg.norm(p - P[1], axis=1) < np.linalg.norm(P[2] - P[0]) * 0.5 + 0.75; q = p[vicino]
                if not len(q): continue
                e = catena(q * V(1, 1.5, 1), P * V(1, 1.5, 1), ra, 0.05); aghi[vicino] = np.minimum(aghi[vicino], e + 0.02)
                if not via: s_ = catena((q - V(0, 0.105, 0)) * V(1, 1.25, 1), P * V(1, 1.25, 1), ra * 1.04, 0.05); neve[vicino] = fondi(neve[vicino], s_, 0.09)
            volta = np.cos(np.arctan2(p[:, 0], p[:, 2]) - nudo)
            for y, R, t in gonne:                                                                                     # fra un ramo e l'altro la neve fa un cappello solo, a festoni
                v = np.abs(p[:, 1] - y) < R * 0.6 + 0.6; q, rr = p[v], r[v]
                if not len(q): continue
                largo_ = R * 0.74; k_ = 0.60; dorso = y + 0.36 - 0.10 * liscio(0.0, 0.4, rr) - k_ * np.maximum(rr - 0.12, 0) * (0.55 + 0.45 * rr / R); fetta = lambda su, sp: np.maximum(np.abs(q[:, 1] - dorso - su) * 0.86 - sp, (rr - largo_) * 0.8)
                aghi[v] = fondi(aghi[v], fetta(-0.13, 0.10), 0.12); e = fetta(0.04, 0.095); neve[v] = fondi(neve[v], np.where((volta[v] > 0.72) & (t < 0.75), 9.0, e), 0.17)
            aghi = fondi(aghi, _cap(p, (0, cima - 0.5, 0), (0, cima + 0.40, 0), 0.17, 0.03), 0.06); neve = fondi(neve, _cap(p, (0.02, cima - 0.10, 0), (0.05, cima + 0.46, 0.0), 0.15, 0.035), 0.08); aghi = aghi + 0.10 * mosso; tr = _cap(p, (0, -0.3, 0), (0.04, alto * 0.8, 0), 0.165 * alto / 5.3, 0.04); d = np.minimum(np.minimum(aghi, neve), tr); m = np.where(neve <= np.minimum(aghi, tr) + 0.004, NEVE, np.where(tr < aghi, SCORZA, AGHI)); return d * 0.85, {"m": m, "a": 0.0}
        M = Mucchio(); b = R0 * 1.12 + 0.62; M += scolpito(f, (-b, -0.12, -b), (b, alto + 0.35, b), 0.062, (3600, 3000, 4000)[quale], luce=(0.10, 0.30, 0.80), largo=0.10, seme=quale); return M.finisci(0.12, togli=False)
    return fa


# ------------------------------------------------------------------ la neve per terra
def duna(quale):
    """Un cumulo che il vento ha modellato: dolce da una parte, dall'altra col ciglio che s'incurva."""
    def fa():
        L, H, P_ = ((2.3, 0.62, 1.15), (1.5, 0.45, 0.95), (3.2, 0.50, 1.0))[quale]
        def f(p):
            x = p[:, 0] / L; c = P_ * (0.42 - 0.75 * x * x) + 0.10 * np.sin(p[:, 0] * 2.1 + quale); h = H * np.clip(1 - x * x, 0, 1) ** 1.1 * (1 + 0.16 * np.sin(p[:, 0] * 3.3 + 1.0)); z = p[:, 2] - c; su = np.where(z < 0, np.exp(-(z / (P_ * 0.95)) ** 2), np.exp(-(z / (P_ * 0.30)) ** 2)); ciglio = 0.10 * np.exp(-((z - 0.10) / 0.16) ** 2) * (p[:, 1] < h * 0.72)
            return (p[:, 1] - h * su + ciglio * 0.7 + 0.075) * 0.62 - 0.010 * np.sin(p[:, 0] * 9 + p[:, 2] * 15 + 2 * np.sin(p[:, 0] * 2)), {"m": NEVE, "a": 0.0}
        M = Mucchio(); M += scolpito(f, (-L - 0.1, -0.10, -P_ * 2.4), (L + 0.1, H * 1.4, P_ * 1.8), 0.060, (900, 620, 950)[quale], luce=(0.06, 0.2, 0.5), largo=0.04, seme=quale); return M.finisci(0.08)
    return fa


# ------------------------------------------------------------------ la Torre della Vedetta: il faro di un mare che non c'è
TETTO = np.array([(1.98, 10.95), (1.74, 11.25), (1.24, 11.95), (0.72, 12.75), (0.30, 13.50), (0.05, 14.05)])
def _fusto(y): return 2.46 - 0.62 * np.clip(y / 8.3, 0, 1) ** 0.7
def _gradini(): return [(0.80 + i * 0.232, 0.30 + i * 0.300) for i in range(27)]


def torre():
    """Un fusto di conci, storto di un palmo; la scala gli gira attorno da fuori; in cima il ballatoio coi remi per ringhiera, e sei costole di barca che tengono il tetto a fasciame."""
    M = Mucchio(); rng = np.random.default_rng(9940); y = -0.55; st = lambda y: V(0.10 * np.sin(y * 0.42), 0, 0.07 * np.sin(y * 0.33 + 1.0)); M += tornito([(0.0, -0.6)] + [(_fusto(v) - 0.03, v) for v in np.linspace(-0.6, 8.3, 8)] + [(0.0, 8.35)], 14, 9941, PIETRA, 0.95, 0.0, k=0.45)
    while y < 8.15:
        h = rng.uniform(0.42, 0.60); r = _fusto(y + h / 2); n = int(round(2 * np.pi * r / rng.uniform(0.95, 1.15))); t = np.cumsum(rng.uniform(0.7, 1.3, n)); t = np.concatenate([[0], t]) / t[-1] * 2 * np.pi + rng.uniform(0, 6)
        for a, b in zip(t[:-1], t[1:]):
            m = (a + b) / 2; q = (m + np.pi) % (2 * np.pi) - np.pi
            if y < 2.15 and abs(q) < 0.40: continue
            l = (b - a) * r / 2 - 0.016; e = h / 2 - 0.014; k = 0.07; c = np.array([(-l, -e + k), (-l + k, -e), (0, -e), (l - k, -e), (l, -e + k), (l, e - k), (l - k, e), (0, e), (-l + k, e), (-l, e - k)]) + rng.uniform(-0.012, 0.012, (10, 2))
            p = pietra(c, 0.10 + rng.uniform(-0.03, 0.05), 0.045, int(rng.integers(1e6)), PIETRA, float(rng.uniform(0, 0.55)), 0.018, 0.03); M += p.piega(lambda P, m=m, r=r, y0=y + h / 2: np.column_stack([np.sin(m + P[:, 0] / r) * (r - 0.05 + P[:, 1]), y0 + P[:, 2], np.cos(m + P[:, 0] / r) * (r - 0.05 + P[:, 1])]) + st(y0))
        y += h
    q = Mucchio(); porta(q, 0.0, 9942, 1.95, 0.52); M += [x.posa((0, 0, -0.47)) for x in q.pezzi]; M.lume(V(0, 1.6, 2.85), 1.6, 0.6, 0.15)
    for c, (g, y) in enumerate(((-58, 3.5), (62, 5.7), (165, 2.7), (-10, 6.6))): a = np.radians(g); finestra(M, tuple(V(np.sin(a), 0, np.cos(a)) * (_fusto(y) + 0.02) + V(0, y, 0) + st(y)), g, 0.17, 0.25, 9950 + c, scuri=False)
    cima = []
    for i, (g, y) in enumerate(_gradini()):                                                                            # la scala: lastre infilate nel muro, e una corda per tenersi
        r = _fusto(y) + 0.28; d = V(np.sin(g), 0, np.cos(g)); M += asse((0.20, 0.055, 0.44), 9960 + i, 0.02, 0.010, PIETRA, float(rng.uniform(0.1, 0.5))).posa((0, 0, 0), (0, np.degrees(g), rng.uniform(-1.5, 1.5))).posa(d * r + V(0, y - 0.05, 0) + st(y))
        if i % 3 == 0: t = d * (r + 0.36) + V(0, y, 0) + st(y); M += tronco(np.array([t, t + V(0.01, 0.45, 0), t + V(0, 0.92, 0.01)]), [0.030, 0.026, 0.028], 9990 + i, 5, 0.3, 0.05, ("taglio", "taglio"), 0.0); cima.append(t + V(0, 0.86, 0))
    for a, b in zip(cima[:-1], cima[1:]): M += corda(np.array([a, (a + b) / 2 * V(1.035, 1, 1.035) - V(0, 0.14, 0), b]), 0.016, 3, 4, 0.3)
    M += tornito([(0.0, 8.26), (2.50, 8.26), (2.62, 8.32), (2.62, 8.42), (2.50, 8.47), (0.0, 8.47)], 18, 9943, TAVOLA, 0.35, 0.01).posa(st(8.3)); s0 = st(8.3)
    for i in range(9): g = i * 2 * np.pi / 9 + 0.2; d = V(np.sin(g), 0, np.cos(g)); M += tronco(np.array([d * 1.82 + V(0, 7.30, 0), d * 2.05 + V(0, 7.85, 0), d * 2.44 + V(0, 8.27, 0)]) + s0, [0.10, 0.09, 0.09], 10010 + i, 6, 0.4, 0.05, ("taglio", "taglio"), 0.0)
    su = []
    for i in range(17):                                                                                               # i remi, pala in su, uno rosso ogni due
        g = 1.12 + i * 0.334; d = V(np.sin(g), 0, np.cos(g)); b = d * 2.46 + V(0, 8.44, 0) + s0; j = rng.uniform(-0.03, 0.03); M += tronco(np.array([b, b + V(j, 0.45, 0), b + V(j, 0.86, 0)]), [0.030, 0.028, 0.030], 10030 + i, 5, 0.5, 0.02, ("taglio", "niente"), 0.0, TAVOLA); c = np.array([(-0.035, 0.0), (-0.085, 0.14), (-0.090, 0.36), (-0.060, 0.46), (0.060, 0.46), (0.090, 0.36), (0.085, 0.14), (0.035, 0.0)])
        M += pietra(c, 0.026, 0.008, 10050 + i, LACCA if i % 2 else TAVOLA, 0.08 if i % 2 else 0.4, 0.004, 0.0).posa((0, -0.013, 0), (-90, 0, 0)).posa((0, 0, 0), (0, np.degrees(g), 0)).posa(b + V(j, 1.28, 0)).copia(); su.append(b + d * 0.05 + V(0, 0.58, 0))
    M += corda(np.array(su), 0.020, 5, 5, 0.4, STOFFA, 0.0); M += tornito([(0.0, 8.44), (0.92, 8.44), (0.86, 8.62), (0.74, 8.72), (0.70, 9.00), (0.80, 9.08), (0.0, 9.10)], 12, 9944, PIETRA, 0.2, 0.02).posa(s0)
    for i in range(6): g = i * np.pi / 3 + 0.28; d = V(np.sin(g), 0, np.cos(g)); M += tronco(np.array([d * 1.42 + V(0, 8.44, 0), d * 1.66 + V(0, 9.4, 0), d * 1.78 + V(0, 10.4, 0), d * 1.70 + V(0, 11.05, 0), d * 1.02 + V(0, 12.1, 0)]) + s0, [0.075, 0.070, 0.070, 0.075, 0.05], 10080 + i, 6, 0.4, 0.05, ("taglio", "taglio"), 0.0)
    pr = [(0.0, 10.90)] + [(r - 0.10, y) for r, y in TETTO[:1]]                                                         # il tetto: corsi di tavole sovrapposti, come uno scafo
    for i in range(7): t = np.array([i / 7, (i + 1) / 7]) * 0.985; R = np.interp(t, np.linspace(0, 1, len(TETTO)), TETTO[:, 0]); Y = np.interp(t, np.linspace(0, 1, len(TETTO)), TETTO[:, 1]); pr += [(R[0], Y[0] - 0.05), (R[0] + 0.045, Y[0] - 0.02), (R[1] + 0.012, Y[1])]
    M += tornito(pr + [(0.0, 14.10)], 14, 9945, TAVOLA, 0.6, 0.012).posa(s0); M += tronco(np.array([V(0, 13.8, 0), V(0, 14.9, 0)]) + s0, [0.030, 0.016], 9946, 5, 0.1, 0.0, ("taglio", "taglio"), 0.0, FERRO)
    M.lume(s0 + V(0, 9.95, 0), 4.2, 0.35, 0.8); annota("lampada", "neve_torre", s0 + V(0, 9.10, 0)); annota("cima", "neve_torre", s0 + V(0, 14.62, 0)); return M.finisci(0.14)


def torre_neve():
    """La neve della torre: il berretto da notte sul tetto, con la punta che ricade; una gobba su ogni gradino; il cumulo contro il muro, dalla parte del vento."""
    M = Mucchio(); s0 = V(0.10 * np.sin(8.3 * 0.42), 0, 0.07 * np.sin(8.3 * 0.33 + 1.0)); R = lambda y: np.interp(y, TETTO[:, 1], TETTO[:, 0])
    def f(p):
        q = p - V(0.42, 0, 0.22) * (np.clip(p[:, 1] - 12.6, 0, None) ** 2)[:, None] * 0.42; r = np.hypot(q[:, 0], q[:, 2]); g = np.arctan2(q[:, 2], q[:, 0]); grosso = 0.13 + 0.05 * np.sin(3 * g + 1) + 0.03 * np.sin(5 * g); d = (r - R(p[:, 1]) - grosso) * 0.82; orlo = 11.02 + 0.16 * np.sin(3 * g + 0.7) + 0.09 * np.sin(7 * g); d = -fondi(-d, p[:, 1] - orlo, 0.09); return fondi(d, np.linalg.norm((q - V(0, 14.12, 0)) * V(1, 0.7, 1), axis=1) - 0.14, 0.16), {"m": NEVE, "a": 0.0}
    M += scolpito(f, (-2.5, 10.7, -2.5), (2.7, 14.9, 2.5), 0.070, 1500, luce=(0.08, 0.25, 0.6), largo=0.08, seme=11).posa(s0)
    for i, (g, y) in enumerate(_gradini()): r = _fusto(y) + 0.24; M += tornito([(0.30, -0.015), (0.28, 0.045), (0.17, 0.085), (0.0, 0.095)], 7, i, NEVE, 0.0, 0.12, schiaccia=(0.62, 1.25)).posa((0, 0, 0), (0, np.degrees(g), 0)).posa((np.sin(g) * r, y + 0.01, np.cos(g) * r))
    def h(p):
        r = np.hypot(p[:, 0], p[:, 2]); g = np.arctan2(p[:, 0], p[:, 2]); alto = (0.42 + 0.42 * np.cos(g - 2.6) + 0.10 * np.sin(4 * g)) * liscio(0.18, 0.62, np.abs(g)); return (p[:, 1] - alto * np.exp(-np.clip(r - 2.35, 0, None) ** 2 / 0.75) + 0.08) * 0.7, {"m": NEVE, "a": 0.0}
    M += scolpito(h, (-4.6, -0.10, -4.6), (4.6, 1.1, 4.6), 0.11, 900, luce=(0.08, 0.3, 0.7), largo=0.05, seme=12); return M.finisci(0.10)


def faro():
    """La lampada: un tamburo di ghiaccio a gradini, come la lente di un faro vero. Il perno è in basso, gira."""
    def f(p):
        r = np.hypot(p[:, 0], p[:, 2] * 1.18); y = p[:, 1]; dente = np.abs(((y - 0.88) * 5.5) % 1.0 - 0.5) * 2; d = np.maximum(r - (0.50 + 0.055 * dente) * np.sqrt(np.clip(1 - ((y - 0.88) / 1.02) ** 4, 0, 1)), np.abs(y - 0.88) - 0.86); return _scheggiato(d, p, 0.012, 0.22, 2.0), {"m": GHIACCIO, "a": 1.0}
    M = Mucchio(); M += scolpito(f, (-0.70, -0.06, -0.62), (0.70, 1.86, 0.62), 0.036, 1300, largo=0.03, seme=13); return M.finisci(0.05, togli=False)


def aringa():
    """La banderuola: l'aringa di rame, che si mette contro vento e nuota."""
    M = Mucchio(); M += pesce(1.55, 3, RAME, 0.18).posa((0, 0.78, 0)).posa((0, 0, 0), (90, 0, 0)).posa((0, 0.12, 0)); M += tornito([(0.0, -0.06), (0.045, -0.04), (0.045, 0.02), (0.0, 0.05)], 6, 1, FERRO, 0.3); return M.finisci(0.05, terra=False, togli=False)


# ------------------------------------------------------------------ gli alberi di nave attorno alla piazzetta: ci si legano le reti
def albero():
    """Sette metri d'albero piantato nella neve: il pennone con la vela raccolta, un barile per coffa, la biscaglina, in cima un nastro rosso."""
    M = Mucchio(); rng = np.random.default_rng(10100); P = np.array([(0, -0.5, 0), (0.03, 1.8, 0.02), (0.0, 3.8, 0.03), (-0.03, 5.6, 0.0), (0.0, 7.3, 0.0)]); M += tronco(P, [0.175, 0.150, 0.130, 0.105, 0.060], 10101, 9, 0.35, 0.02, ("taglio", "taglio"), 0.0)
    for y in (0.9, 3.1, 6.55):
        for i in range(5): g = np.linspace(0, 2 * np.pi, 10); r = np.interp(y, P[:, 1], [0.175, 0.150, 0.130, 0.105, 0.060]) + 0.014; M += tronco(np.stack([np.cos(g) * r, y + i * 0.032 + 0 * g, np.sin(g) * r], -1), [0.017] * 10, i, 4, 0.1, 0.0, ("niente", "niente"), 0.0, PAGLIA)
    M += tronco([(-1.55, 5.32, 0.16), (0, 5.42, 0.17), (1.55, 5.28, 0.16)], [0.045, 0.070, 0.045], 10102, 7, 0.4, 0.03, ("taglio", "taglio"), 0.0); x = np.linspace(-1.30, 1.30, 11); M += tronco(np.stack([x, 5.24 - 0.05 * np.cos(x * 4.2) - 0.03 * x * x, 0.24 + 0 * x], -1), 0.085 + 0.040 * np.abs(np.sin(x * 2.1 + 0.6)), 10103, 7, 0.3, 0.05, ("punta", "punta"), 0.0, STOFFA).copia(a=0.5)
    for v in x[1:-1:2]: g = np.linspace(0, 2 * np.pi, 9); M += tronco(np.stack([0 * g + v, 5.29 + np.cos(g) * 0.135, 0.21 + np.sin(g) * 0.135], -1), [0.012] * 9, 1, 4, 0.1, 0.0, ("niente", "niente"), 0.0, PAGLIA)
    M += tornito([(0.0, 4.02), (0.33, 4.02), (0.41, 4.40), (0.42, 4.55), (0.35, 4.92), (0.31, 4.92), (0.37, 4.50), (0.29, 4.08), (0.0, 4.08)], 12, 10104, TAVOLA, 0.4, 0.015).posa((0, 0, -0.30)); [M.__iadd__(tornito([(r, y), (r + 0.016, y + 0.02), (r, y + 0.045)], 12, 5, FERRO, 0.5, 0.0).posa((0, 0, -0.30))) for r, y in ((0.355, 4.12), (0.355, 4.76))]
    a, b = V(0.62, 0.0, -1.15), V(0.20, 4.50, -0.70); c, d = V(0.12, 0.0, -1.32), V(-0.20, 4.50, -0.74); M += [corda([a, (a + b) / 2 + V(0, 0, 0.05), b], 0.018, 2, 4, 0.6), corda([c, (c + d) / 2 + V(0, 0, 0.05), d], 0.018, 3, 4, 0.6)]
    for i in range(12): t = (i + 0.7) / 12.6; e = V(0, 0, 0.05 * 4 * t * (1 - t)); M += tronco(np.array([a + (b - a) * t + e, c + (d - c) * t + e + V(0, rng.uniform(-0.02, 0.02), 0)]), [0.022, 0.022], 10110 + i, 5, 0.5, 0.0, ("taglio", "taglio"), 0.2, TAVOLA)
    X, T = np.meshgrid(np.linspace(-0.055, 0.055, 2), np.linspace(0, 1.15, 7)); N = np.stack([0.06 + T * 0.75, 7.16 + X - T * 0.42, 0 * X], -1); M += al_vento(telo(N, 10120, 0.004, STOFFA, 0.0), 0.0)
    for i in range(7): g = i * 0.9 + 0.3; w = np.linspace(0, 2 * np.pi, 7)[:-1]; M += pietra(np.stack([np.cos(w) * 0.17 * rng.uniform(0.8, 1.2, 6) + np.sin(g) * 0.33, np.sin(w) * 0.15 * rng.uniform(0.8, 1.2, 6) + np.cos(g) * 0.33], -1), rng.uniform(0.10, 0.22), 0.05, i, PIETRA, 0.2, 0.02, 0.2)
    annota("cima", "neve_albero", V(0, 6.62, 0)); return M.finisci(0.07)


def sughero():
    M = Mucchio(); M += tornito([(0.0, -0.10), (0.050, -0.095), (0.062, -0.05), (0.064, 0.05), (0.050, 0.095), (0.0, 0.10)], 8, 1, TAVOLA, 0.15, 0.04); M += tornito([(0.066, -0.012), (0.070, 0.0), (0.066, 0.012)], 8, 2, STOFFA, 0.0); return M.finisci(0.03, terra=False, togli=False)


def piombo():
    M = Mucchio(); M += corda([(0, 0.02, 0), (0, -0.16, 0)], 0.007, 1, 3, 0.2); M += tornito([(0.0, -0.32), (0.034, -0.29), (0.038, -0.22), (0.014, -0.15), (0.0, -0.14)], 7, 1, FERRO, 0.2); return M.finisci(0.03, terra=False, togli=False)


# ------------------------------------------------------------------ il banco dell'erborista: una slitta a cassetti
def radice(seme, m=PAGLIA):
    M = Mucchio(); rng = np.random.default_rng(seme); l = rng.uniform(0.26, 0.42); M += corda([(0, 0.04, 0), (0, -0.05, 0)], 0.006, 1, 3, 0.2)
    for i in range(rng.integers(3, 5)): g = i * 2.1; a = np.linspace(0, 1, 5)[:, None]; P = V(0, -0.04, 0) + a * V(np.sin(g) * 0.07, -l * rng.uniform(0.6, 1.0), np.cos(g) * 0.07) + 0.018 * np.sin(a * 7 + V(0, 1, 2) + g) * V(1, 0, 1); M += tronco(P, [0.030, 0.027, 0.020, 0.012, 0.004], seme + i, 5, 0.2, 0.2, ("taglio", "punta"), 0.0, m, k=0.9)
    return M.pezzi


def banco():
    """Una slitta grande con le spalle a cassetti: ce n'è ventiquattro, uno è rimasto aperto. Il tendone è una vela rattoppata; dalla stanga pendono le radici."""
    M = Mucchio(); rng = np.random.default_rng(10200)
    for z in (-0.48, 0.48):
        M += tronco([(-2.02, 0.06, z), (-0.8, 0.05, z), (0.9, 0.05, z), (1.75, 0.09, z), (2.08, 0.30, z), (2.12, 0.56, z), (1.98, 0.70, z)], [0.050] * 7, 10201 + int(z > 0), 6, 0.4, 0.02, ("taglio", "taglio"), 0.0)
        for x in (-1.35, 0.0, 1.35): M += asse((0.045, 0.15, 0.045), 10205, 0.01, 0.0, LEGNO, 0.0).posa((x, 0.21, z))
    M += [asse((1.58, 0.045, 0.56), 10210, 0.012, 0.004, TAVOLA, 0.6).posa((0, 0.38, 0)), asse((1.52, 0.30, 0.50), 10211, 0.012, 0.0, TAVOLA, 0.7).posa((0, 0.70, 0)), asse((1.78, 0.038, 0.70), 10212, 0.016, 0.006, TAVOLA, 0.25).posa((0, 1.04, 0.02))]
    for i in range(8):
        for j in range(3):
            fuori = 0.20 if (i, j) == (5, 1) else 0.0; x, y = -1.33 + i * 0.38, 0.50 + j * 0.195; M += asse((0.172, 0.083, 0.030 + fuori / 2), 10220 + i * 3 + j, 0.009, 0.002, TAVOLA, 0.12 + 0.16 * rng.random()).posa((x, y, 0.525 + fuori / 2)); M += tornito([(0.0, 0.0), (0.020, 0.004), (0.024, 0.018), (0.0, 0.030)], 6, i, RAME, 0.1).posa((0, 0, 0), (90, 0, 0)).posa((x, y, 0.555 + fuori))
            if fuori: M += [p.posa((x + v, y + 0.10, 0.62), (72, 40 * v, 0)) for v in (-0.08, 0.07) for p in radice(77 + int(v * 100))]
    for x, z, h in ((-1.62, -0.52, 2.72), (1.62, -0.52, 2.66), (-1.62, 0.62, 2.36), (1.62, 0.62, 2.30)): M += tronco(np.array([(x, 0.35, z), (x + 0.02, h * 0.6, z), (x, h, z)]), [0.045, 0.040, 0.036], 10250 + int(x * 3 + z * 7), 6, 0.4, 0.05, ("taglio", "taglio"), 0.0)
    M += tronco([(-1.80, 2.26, 0.63), (0, 2.21, 0.64), (1.80, 2.22, 0.63)], [0.032] * 3, 10260, 6, 0.6, 0.04, ("taglio", "taglio"), 0.0); M += tronco([(-1.80, 2.66, -0.53), (0, 2.63, -0.52), (1.80, 2.60, -0.53)], [0.032] * 3, 10261, 6, 0.6, 0.04, ("taglio", "taglio"), 0.0)
    u, v = np.meshgrid(np.linspace(-1, 1, 11), np.linspace(0, 1, 6), indexing="ij"); Y = 2.70 - 0.40 * v - 0.10 * (1 - u * u) * np.sin(np.pi * v) - 0.03 * u + 0.012 * np.sin(u * 14 + v * 5); P = np.stack([u * 1.88, Y, -0.72 + 1.62 * v], -1); M += telo(P, 10270, 0.008, STOFFA, 0.75)
    for i, (a, b, c, d, t) in enumerate(((1, 4, 1, 3, 0.25), (6, 8, 2, 5, 0.0), (8, 10, 0, 2, 0.5))): M += telo(P[a:b + 1, c:d + 1] + V(0, 0.014, 0), 10271 + i, 0.004, STOFFA, t)
    for i in range(9): x0 = -1.86 + i * 0.4133; w = np.linspace(0, 1, 4); X, T = np.meshgrid(x0 + 0.40 * w, np.linspace(0, 1, 3), indexing="ij"); pu = 0.24 * (0.55 + 0.45 * np.sin(np.pi * w))[:, None]; M += al_vento(telo(np.stack([X, 2.285 - pu * T - 0.012 * np.abs(i - 4) * 0, 0.905 + 0.01 * T], -1), 10280 + i, 0.004, STOFFA, (0.0, 0.5)[i % 2]), 0.0)
    for i, x in enumerate(np.linspace(-1.45, 1.45, 9)): M += [p.posa((x + rng.uniform(-0.05, 0.05), 2.18, 0.64), (0, rng.uniform(0, 360), 0)) for p in radice(10300 + i * 7, (PAGLIA, LEGNO, FOGLIA)[i % 3])]
    for i, (x, z, r, h, a) in enumerate(((-1.42, 0.28, 0.13, 0.24, 0.1), (-1.10, 0.36, 0.10, 0.17, 0.5), (-0.80, 0.24, 0.12, 0.30, 0.3), (1.45, 0.30, 0.14, 0.20, 0.2))): M += tornito([(0.0, 0.0), (r * 0.72, 0.0), (r, h * 0.45), (r * 0.86, h * 0.80), (r * 0.62, h * 0.92), (r * 0.70, h), (r * 0.52, h), (0.0, h * 0.86)], 10, 10330 + i, COCCIO if i % 2 else ARGILLA, a, 0.03).posa((x, 1.076, z))
    M += tornito([(0.0, 0.0), (0.10, 0.0), (0.075, 0.05), (0.135, 0.17), (0.115, 0.17), (0.06, 0.08), (0.0, 0.07)], 10, 10340, PIETRA, 0.1, 0.02).posa((0.42, 1.076, 0.34)); M += tronco([(0.42, 1.16, 0.34), (0.50, 1.30, 0.38), (0.56, 1.40, 0.41)], [0.026, 0.018, 0.022], 10341, 6, 0.2, 0.0, ("taglio", "taglio"), 0.0, PIETRA)
    b = V(0.98, 1.076, 0.22); M += [tornito([(0.0, 0.0), (0.09, 0.0), (0.085, 0.02), (0.018, 0.035), (0.014, 0.44), (0.0, 0.46)], 8, 10345, RAME, 0.1).posa(b), tronco(np.array([(-0.24, 0.40, 0), (0, 0.44, 0), (0.24, 0.47, 0)]) + b, [0.010, 0.013, 0.010], 1, 5, 0.1, 0.0, ("punta", "punta"), 0.0, RAME)]          # la bilancia pende da una parte
    for x, y in ((-0.23, 0.12), (0.23, 0.19)): M += tornito([(0.0, 0.0), (0.07, 0.008), (0.10, 0.030), (0.09, 0.030), (0.0, 0.014)], 9, 2, RAME, 0.1).posa(b + V(x, y, 0)); M += [corda([b + V(x, y + 0.28, 0), b + V(x + 0.09 * np.sin(g), y + 0.03, 0.09 * np.cos(g))], 0.004, 1, 3, 0.4) for g in (0.3, 2.4, 4.5)]
    for y in (1.42, 1.80): M += asse((1.50, 0.020, 0.13), 10350, 0.008, 0.004, TAVOLA, 0.4).posa((0, y, -0.50))
    M += tornito([(0.0, 0.0), (0.060, 0.02), (0.075, 0.085), (0.055, 0.15), (0.0, 0.165)], 9, 10360, LUCE, 0.0).posa((-1.62, 1.92, 0.80)); M += tornito([(0.030, 0.20), (0.085, 0.165), (0.080, 0.155), (0.0, 0.18)], 9, 10361, FERRO, 0.3).posa((-1.62, 1.92, 0.80)); M += corda([(-1.62, 2.10, 0.80), (-1.62, 2.27, 0.66)], 0.008, 1, 3, 0.3)
    M.lume(V(-1.55, 1.95, 0.75), 2.8, 0.85, 0.14); M.lume(V(0.2, 1.85, 0.1), 2.4, 0.45, 0.4); return M.finisci(0.07)


def banco_ghiaccio():
    """Sugli scaffali del banco i vasi sono di ghiaccio, e dentro ognuno c'è una fettina d'aurora; sul tendone e sulle traverse la neve."""
    M = Mucchio(); rng = np.random.default_rng(10400)
    for j, y in enumerate((1.44, 1.82)):
        for i in range(9): r = rng.uniform(0.055, 0.085); h = rng.uniform(0.15, 0.25); x = -1.34 + i * 0.335 + rng.uniform(-0.04, 0.04); M += tornito([(0.0, 0.0), (r, 0.0), (r * 1.05, h * 0.4), (r * 0.98, h * 0.75), (r * 0.60, h * 0.92), (r * 0.66, h), (0.0, h)], 7, 10410 + i + j * 20, GHIACCIO, 1.0, 0.03, onda=None).posa((x, y, -0.50)); M += tornito([(r * 0.70, h - 0.004), (r * 0.66, h + 0.03), (0.0, h + 0.036)], 6, i, SCORZA, 0.0).posa((x, y, -0.50))
    def f(p): u = p[:, 0] / 1.88; v = np.clip((p[:, 2] + 0.72) / 1.62, 0, 1); y = 2.71 - 0.40 * v - 0.10 * (1 - u * u) * np.sin(np.pi * v) - 0.03 * u; h = 0.15 * np.clip(1 - np.abs(u) ** 5, 0, 1) * np.clip(1 - ((v - 0.40) / (0.52 + 0.06 * np.sin(p[:, 0] * 4.0))) ** 4, 0, 1); d = np.maximum(p[:, 1] - y - h, y + 0.004 - p[:, 1]); return np.maximum(d, 0.03 - h) * 0.8, {"m": NEVE, "a": 0.0}
    M += scolpito(f, (-1.95, 2.10, -0.80), (1.95, 2.95, 1.0), 0.045, 700, largo=0.03, seme=14); return M.finisci(0.05, terra=False, togli=False)


# ------------------------------------------------------------------ la slitta col pescato, e chi pesca
def slitta():
    M = Mucchio(); rng = np.random.default_rng(10500)
    for z in (-0.33, 0.33):
        M += tronco([(-0.95, 0.05, z), (0.2, 0.04, z), (0.85, 0.08, z), (1.12, 0.28, z), (1.10, 0.52, z)], [0.034] * 5, 10501 + int(z > 0), 6, 0.3, 0.02, ("taglio", "taglio"), 0.0); [M.__iadd__(asse((0.03, 0.10, 0.03), 1, 0.006, 0.0, LEGNO).posa((x, 0.16, z))) for x in (-0.75, 0.0, 0.70)]
    for i in range(5): M += asse((0.95, 0.018, 0.065), 10510 + i, 0.008, 0.006, TAVOLA, float(rng.uniform(0.2, 0.7))).posa((-0.05 + rng.uniform(-0.03, 0.03), 0.275, -0.30 + i * 0.15))
    M += tronco([(1.10, 0.52, -0.40), (1.11, 0.53, 0.0), (1.10, 0.52, 0.40)], [0.028] * 3, 10520, 6, 0.3, 0.0, ("taglio", "taglio"), 0.0); M += corda([(1.12, 0.50, -0.30), (1.55, 0.12, -0.12), (2.05, 0.03, 0.10), (1.70, 0.03, 0.30), (1.12, 0.50, 0.30)], 0.014, 1, 4, 0.2)
    for x in (-0.55, 0.15): M += corda([(x, 0.27, -0.40), (x + 0.01, 0.62, -0.37), (x, 0.97, -0.20), (x, 0.99, 0.15), (x, 0.64, 0.37), (x, 0.27, 0.40)], 0.013, 2, 4, 0.2, STOFFA, 0.0)
    return M.finisci(0.05)


def slitta_ghiaccio():
    M = Mucchio(); rng = np.random.default_rng(10530)
    for i, (x, y, z, a, b, c, g) in enumerate(((-0.58, 0.48, 0.0, 0.30, 0.18, 0.32, 3), (0.14, 0.47, 0.01, 0.34, 0.17, 0.33, -4), (-0.24, 0.81, -0.02, 0.36, 0.145, 0.27, 7))):
        r = borgo.ruota((0, g, 0)); f = lambda p, a=a, b=b, c=c: (_scheggiato(np.linalg.norm(np.maximum(np.abs(p) - V(a, b, c) + 0.04, 0), axis=1) - 0.04, p, 0.018, 0.19, 1.0 + i), {"m": GHIACCIO, "a": 0.85}); M += [q.posa((0, 0, 0), (0, g, 0)).posa((x, y, z)) for q in [scolpito(f, (-a - 0.05, -b - 0.05, -c - 0.05), (a + 0.05, b + 0.05, c + 0.05), 0.038, 260, largo=0.02, seme=20 + i)]]
    M += scolpito(lambda p: (_ell(p, (-0.24, 0.965, -0.02), (0.32, 0.055, 0.24)), {"m": NEVE, "a": 0.0}), (-0.62, 0.86, -0.32), (0.14, 1.06, 0.28), 0.040, 120, seme=24); return M.finisci(0.05, terra=False, togli=False)


def pupazzo():
    """Il pupazzo di neve che pesca: siede su un secchio, curvo sulla buca da chissà quando. La buca è lì davanti (verso +z), e sotto il ghiaccio passa una luce."""
    def f(p):
        d = _ell(p, (0, 0.40, -0.05), (0.46, 0.40, 0.44)); d = fondi(d, _ell(p, (0.02, 0.98, 0.02), (0.33, 0.33, 0.31)), 0.07); d = fondi(d, _ell(p, (0.03, 1.42, 0.13), (0.225, 0.215, 0.215)), 0.05); d = fondi(d, _cap(p, (0.15, 0.18, 0.30), (0.20, 0.10, 0.62), 0.12, 0.10), 0.06); d = fondi(d, _cap(p, (-0.15, 0.18, 0.30), (-0.22, 0.10, 0.60), 0.12, 0.10), 0.06); return d + 0.012 * (rumore(p * 5, 1.0, 3) - 0.5), {"m": NEVE, "a": 0.25}
    M = Mucchio(); M += scolpito(f, (-0.60, -0.05, -0.60), (0.60, 1.75, 0.80), 0.042, 1100, luce=(0.03, 0.1, 0.25), largo=0.04, seme=30); M += tornito([(0.030, 0.0), (0.022, 0.09), (0.0, 0.19)], 6, 3, GHIACCIO, 0.2, 0.05).posa((0, 0, 0), (82, 0, 0)).posa((0.03, 1.41, 0.32))
    g = np.linspace(0, 2 * np.pi, 19)[:-1]; r = 0.50 + 0.04 * np.sin(g * 5) + 0.03 * np.sin(g * 3 + 1); c = V(0, 0.045, 1.55); M += Pezzo(np.vstack([[c], np.stack([np.sin(g) * r, 0 * g + 0.045, np.cos(g) * r + 1.55], -1)]), np.array([(0, i, i % 18 + 1) for i in range(1, 19)]), m=GHIACCIO, a=1.0, s=0.3).orienta(V(0, 1, 0))
    def h(p): R = np.hypot(p[:, 0], p[:, 2] - 1.55); return np.maximum((p[:, 1] - 0.17 * np.exp(-((R - 0.68) / 0.20) ** 2) + 0.03) * 0.7, 0.47 - R + 0.05 * np.sin(5 * np.arctan2(p[:, 0], p[:, 2] - 1.55))), {"m": NEVE, "a": 0.0}
    M += scolpito(h, (-1.25, -0.06, 0.30), (1.25, 0.24, 2.80), 0.055, 420, largo=0.03, seme=31); return M.finisci(0.05)


def pupazzo_cose():
    M = Mucchio(); M += tornito([(0.0, 0.26), (0.05, 0.25), (0.22, 0.12), (0.42, 0.0), (0.43, -0.02), (0.22, 0.085), (0.0, 0.20)], 14, 10600, PAGLIA, 0.1, 0.03).posa((0, 0, 0), (12, 0, -7)).posa((0.03, 1.56, 0.12))
    for v in (-1, 1): M += tornito([(0.0, -0.022), (0.022, 0.0), (0.0, 0.022)], 6, 1, CARBONE, 0.0).posa((0.03 + v * 0.078, 1.475, 0.325))
    g = np.linspace(0, 2 * np.pi, 15); M += tronco(np.stack([0.03 + np.sin(g) * 0.205, 1.225 + 0.02 * np.sin(g * 2), 0.075 + np.cos(g) * 0.205], -1), [0.052] * 15, 10602, 6, 0.1, 0.05, ("niente", "niente"), 0.0, STOFFA).copia(a=0.0); X, T = np.meshgrid(np.linspace(-0.055, 0.055, 2), np.linspace(0, 0.62, 5)); M += al_vento(telo(np.stack([0.18 + X + T * 0.10, 1.21 - T, 0.27 + 0.05 * np.sin(T * 6)], -1), 10603, 0.012, STOFFA, 0.0), 0.0)
    M += tronco([(0.28, 1.05, 0.10), (0.42, 0.86, 0.34), (0.34, 0.78, 0.60)], [0.022, 0.018, 0.010], 10604, 5, 0.3, 0.2, ("taglio", "punta"), 0.0); M += tronco([(-0.26, 1.02, 0.10), (-0.38, 0.84, 0.34), (-0.20, 0.74, 0.58)], [0.022, 0.018, 0.010], 10605, 5, 0.3, 0.2, ("taglio", "punta"), 0.0)
    M += tronco([(0.42, 0.62, 0.30), (0.25, 0.92, 0.75), (0.10, 1.20, 1.20), (0.02, 1.26, 1.50)], [0.024, 0.019, 0.012, 0.006], 10606, 6, 0.3, 0.05, ("taglio", "punta"), 0.0); M += corda([(0.02, 1.26, 1.50), (0.015, 0.70, 1.55), (0.0, 0.04, 1.56)], 0.005, 1, 3, 0.4); M += tornito([(0.0, -0.05), (0.030, 0.0), (0.0, 0.06)], 6, 1, STOFFA, 0.0).posa((0.0, 0.10, 1.56))
    c = V(0.78, 0.0, 0.62); M += tornito([(0.0, 0.0), (0.150, 0.0), (0.165, 0.02), (0.195, 0.30), (0.180, 0.30), (0.150, 0.05), (0.0, 0.045)], 12, 10610, TAVOLA, 0.35, 0.01).posa(c); M += [p.posa((0, 0, 0), (-24, 40, 160)).posa(c + V(0.02, 0.16, 0.0)) for p in [pesce(0.42, 2, RAME, 0.3)]]; return M.finisci(0.04)


BARCHE = {"a": Barca(), "b": Barca(colmo=4.95, sella=0.42, prua=2.1, rientra=1.35), "c": Barca(colmo=4.60, sella=0.22, prua=1.9, alza=0.95)}
POLENE = ("lontra", "aringa", "airone", "foca", "gufo", "lepre")
FORME = {**{"neve_casa_" + q: _casa(q) for q in "abc"}, **{"neve_manto_" + q: _manto(q) for q in "abc"}, **{"neve_prua_" + q: _polena(q) for q in POLENE}, "neve_volpe_corpo": volpe_corpo, "neve_volpe_testa": volpe_testa, "neve_canna": canna, "neve_lanterna": lanterna, "neve_ganci": ganci, "neve_boccia": boccia,
         "neve_torre": torre, "neve_torre_neve": torre_neve, "neve_faro": faro, "neve_aringa": aringa, "neve_albero": albero, "neve_sughero": sughero, "neve_piombo": piombo, "neve_banco": banco, "neve_banco_ghiaccio": banco_ghiaccio, "neve_slitta": slitta,
         "neve_slitta_ghiaccio": slitta_ghiaccio, "neve_pupazzo": pupazzo, "neve_pupazzo_cose": pupazzo_cose, **{"neve_pino_" + "abc"[i]: pino(i) for i in range(3)}, **{"neve_duna_" + "abc"[i]: duna(i) for i in range(3)}}


if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
