#!/usr/bin/env python3
"""Il Borgo delle Braci (regno della Fenice), scolpito. L'idea: la fenice ha fatto il nido qui, e la gente ci abita dentro. Le case erano nidi: tronchi e rami intrecciati in tondo e impastati
d'argilla rossa; i tetti sono ali chiuse di tegole a penna, e ogni casa è un uccello che cova, con la testa sopra la porta e la coda dietro. Ogni tanto il borgo brucia e ricomincia.

    python3 tools/effetti/villaggio_fenice.py --insieme 1                                 scrive godot/modelli/villaggio_fenice.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/villaggio_fenice.py --solo fenice_casa_a --tieni cartella --foto cartella       le anteprime a colori, di giorno e di notte
    … --solo fenice_casa_a --tieni cartella --rifai --dentro                              la rifà dentro il file, senza toccare le altre

Gli attrezzi stanno in borgo.py: i pezzi si montano, poi si calcolano le pieghe e la luce dei lumi. Una forma = un disegno (shader borgo). Pianta e ingombri: shared/world.js, VILLAGE_LAYOUT.
Assi: y in alto, terra a y = 0, il davanti verso +z. Metri veri.
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (ARGILLA, CARBONE, CARTA, COCCIO, FERRO, FOGLIA, LACCA, LEGNO, LUCE, ORO, PAGLIA, PIETRA, RAME, STOFFA, TAVOLA, UOVO, Giro, Mucchio, Pezzo, al_vento, annota, asse, corda, griglia, guscio, lungo, penna,  # noqa: E402
                   pietra, posa_su, principale, ritaglia, ruota, scolpito, segui, telo, tornito, tronco, unisci, verso)
from rada import Tubo  # noqa: E402
from scolpisci import V, capsula, catena, curva, ellissoide, fondi, giro, togli  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "villaggio_fenice.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "villaggio_fenice.json")


# ------------------------------------------------------------------ la parete del nido
class Parete:
    """Tronchi grossi come gambe che girano attorno alla casa passando ora davanti ora dietro ai pali, come in un canestro, e l'argilla impastata nei vuoti. `vani`: le aperture [(s, y, mezza larghezza,
    mezza altezza)], ellissi in metri lungo il giro."""
    def __init__(self, giro_, alta, seme, vani=(), passo=1.42, file=7, r0=0.215, r1=0.135, ampia=0.125, arso=0.34, storto=0.26, lati=7, grana=(0.225, 0.150)):
        self.grana = grana; self.G = giro_; self.alta = alta; self.vani = list(vani); self.rng = np.random.default_rng(seme); self.seme = seme; self.linee = []; self.pali = []
        n = 2 * max(3, int(round(giro_.L / passo / 2))); self.passo = giro_.L / n; self.pezzi = []; rng = self.rng
        for k in range(n):                                                                                           # i pali
            s = k * self.passo + rng.uniform(-0.05, 0.05)
            if self.vuoto(s, 1.0, 0.10) or self.vuoto(s, 0.3, 0.10):
                continue
            r = rng.uniform(0.105, 0.165); pend = rng.uniform(-0.22, 0.22); su = alta + rng.uniform(-0.05, 0.25); tratti = self._salta(np.full(12, s) + np.linspace(0, pend, 12), np.linspace(-0.12, su, 12))
            self.pali.append((s, r))
            for a, b in tratti:
                y = np.linspace(-0.12, su, 12)[a:b]; q = s + pend * (y / su); self.pezzi.append(tronco(giro_.punto(q, y, rng.uniform(-0.02, 0.03)), np.linspace(r, r * 0.85, len(y)), seme * 100 + k, lati, 0.46, capi=("taglio", "taglio"), arso=arso))
        y = 0.13
        for j in range(file):                                                                                        # le file, dal basso: grosse sotto, sottili in cima
            t = j / max(file - 1, 1); r = r0 + (r1 - r0) * t; fase = rng.uniform(0, 6.28); s = rng.uniform(0, 3); fine = s + giro_.L - 0.4; k = 0; onda = rng.uniform(0.03, 0.09)
            while s < fine:
                lungo = min(rng.uniform(3.4, 6.2), fine - s + 0.8); q = np.arange(0, lungo + 0.12, 0.24); ss = s + q; e = q / lungo; rr = r * rng.uniform(0.70, 1.28) * (1.10 - 0.42 * e)
                yy = y + onda * np.sin(ss * 2 * np.pi / giro_.L * 3 + fase) + storto * (e - 0.5) * rng.uniform(-1.5, 1.5) * (0.35 + 0.65 * min(1.0, j / 2.0)) + 0.05 * np.sin(q * rng.uniform(1.2, 2.2) + rng.uniform(0, 6)) + rng.uniform(-0.05, 0.05); yy = np.maximum(yy, r * 0.45)
                esce = 0.16 * liscio(0.88, 1.0, e) * rng.uniform(0.2, 1.4) + 0.12 * liscio(0.10, 0.0, e) * rng.uniform(0, 1); oo = ampia * np.cos(np.pi * (ss / self.passo + j)) * rng.uniform(0.7, 1.15) + esce + rng.uniform(-0.03, 0.03)
                if rng.random() < 0.10 and j > 1:                                                              # qua e là manca un tronco: ci sta solo argilla
                    s += lungo - 0.4; k += 1; continue
                self.linee.append((ss, yy, oo, rr))
                for a, b in self._salta(ss, yy):
                    capi = ("rotto" if rng.random() < 0.4 else "taglio", "rotto" if rng.random() < 0.45 else "taglio"); self.pezzi.append(tronco(giro_.punto(ss[a:b], yy[a:b], oo[a:b]), rr[a:b], seme * 1000 + j * 40 + k, lati, 0.42 if lati > 6 else 0.55, capi=capi, arso=np.clip(rng.normal(arso, 0.22), 0.0, 1.0)))
                s += lungo - rng.uniform(0.25, 0.55); k += 1
            y += r * 1.02 + (r0 + (r1 - r0) * min(1.0, (j + 1) / max(file - 1, 1))) * 1.02 + max(0.0, (alta - 0.13 - (r0 + r1) * 1.02 * (file - 1)) / max(file - 1, 1))

    def vuoto(self, s, y, largo=0.0):
        for (sv, yv, a, b) in self.vani:
            d = (np.asarray(s) - sv + self.G.L / 2) % self.G.L - self.G.L / 2; sotto = yv - b < 0.35                              # le porte arrivano a terra: sotto il mezzo sono dritte
            dy = np.asarray(y) - yv; dy = np.where((dy < 0) & sotto, 0.0, dy)
            if np.ndim(d) == 0 and np.ndim(dy) == 0:
                if (d / (a + largo)) ** 2 + (dy / (b + largo)) ** 2 < 1: return True
            else:
                m = (d / (a + largo)) ** 2 + (dy / (b + largo)) ** 2 < 1; fuori = m if (sv, yv, a, b) == self.vani[0] else fuori | m
        return False if np.ndim(s) == 0 and np.ndim(y) == 0 else (fuori if self.vani else np.zeros(np.broadcast(s, y).shape, bool))

    def _salta(self, s, y):
        """I tratti di un tronco fuori dalle aperture."""
        v = self.vuoto(s, y, 0.02) if self.vani else np.zeros(len(s), bool); r = []; i = 0
        while i < len(s):
            if v[i]:
                i += 1; continue
            j = i
            while j < len(s) and not v[j]:
                j += 1
            if j - i >= 3:
                r.append((i, j))
            i = j
        return r

    def argilla(self, da=-0.05, passo=None, quanto=0.055, a=0.10, fino=None):
        """L'argilla nei vuoti: sale attorno ai tronchi dove la mano l'ha spinta."""
        G = self.G; fino = self.alta if fino is None else fino; passo = (0.42, 0.30) if borgo.leggera() else passo or self.grana; ns = int(G.L / passo[0]); ny = int((fino - da) / passo[1]); s = np.arange(ns + 1) * G.L / ns; y = np.linspace(da, fino, ny + 1); S, Y = np.meshgrid(s, y, indexing="ij"); O = np.full(S.shape, quanto)
        for ss, yy, oo, rr in self.linee:
            d = (s - ss[0]) % G.L; dentro = d <= ss[-1] - ss[0]
            if not dentro.any():
                continue
            i = np.where(dentro)[0]; q = d[i] + ss[0]; yl, ol, rl = np.interp(q, ss, yy)[:, None], np.interp(q, ss, oo)[:, None], np.interp(q, ss, rr)[:, None]; O[i] = -fondi(-O[i], -(ol + rl * 0.24 - ((Y[i] - yl) / (rl * 1.60)) ** 2 * 0.19), 0.06)
        for sp, r in self.pali:
            d = np.abs((S - sp + G.L / 2) % G.L - G.L / 2); O = -fondi(-O, -(0.015 - (d / 0.17) ** 2 * 0.12), 0.04)
        x, z, nx, nz = G(S.ravel()); w = np.stack([x, Y.ravel(), z], 1); O = O + 0.045 * (rumore(w, 2.1, self.seme + 5).reshape(S.shape) - 0.5) + 0.022 * (rumore(w, 6.5, self.seme + 6).reshape(S.shape) - 0.5)
        self.campo = (s, y, O); P = np.stack([x + nx * O.ravel(), Y.ravel(), z + nz * O.ravel()], 1); v = self.vuoto(S.ravel(), Y.ravel(), -0.02) if self.vani else np.zeros(len(P), bool)
        r, c = S.shape; i, j = np.meshgrid(np.arange(r - 1), np.arange(c - 1), indexing="ij"); i, j = i.ravel(), j.ravel(); A, B, C, D = i * c + j, (i + 1) * c + j, i * c + j + 1, (i + 1) * c + j + 1
        f = np.concatenate([np.stack([A, B, D], 1), np.stack([A, D, C], 1)]); f = f[~v[f].all(1)]
        if self.vani:                                                                                                  # i punti rimasti dentro un'apertura vanno sul suo orlo: sennò l'argilla ci entra coi denti
            usa = np.zeros(len(P), bool); usa[f.ravel()] = True; ss, yy = S.ravel().copy(), Y.ravel().copy()
            for (sv, yv, la, lb) in self.vani:
                d = (ss - sv + G.L / 2) % G.L - G.L / 2; dy = yy - yv; dritto = (dy < 0) & (yv - lb < 0.35); e = np.hypot(d / (la - 0.02), np.where(dritto, 0.0, dy / (lb - 0.02))); q = usa & (e < 1) & (e > 0.04); ss[q] = sv + d[q] / e[q]; yy[q] = np.where(dritto[q], yy[q], yv + dy[q] / e[q])
            x, z, nx, nz = G(ss); P = np.stack([x + nx * O.ravel(), yy, z + nz * O.ravel()], 1)
        sporco = np.clip(a + 0.30 * liscio(0.55, 0.0, Y.ravel()) + 0.35 * liscio(self.alta - 0.8, self.alta, Y.ravel()) * rumore(w, 1.3, self.seme + 7), 0, 1)
        p = Pezzo(P, f, np.stack([S.ravel(), Y.ravel()], 1), m=ARGILLA, a=sporco, s=0.5); fn = np.stack([nx, np.zeros_like(nx), nz], 1); return p.orienta(fn[f].mean(1))

    def legni(self):
        """Pali e tronchi senza la parte che sta dietro l'argilla (che va fatta prima)."""
        t = unisci(self.pezzi); s, fuori = self.G.dove(t.p[:, 0], t.p[:, 2]); S, Y, O = self.campo; i = np.clip(s / (S[1] - S[0]), 0, len(S) - 1.001); j = np.clip((t.p[:, 1] - Y[0]) / (Y[1] - Y[0]), 0, len(Y) - 1.001); a, b = i.astype(int), j.astype(int); u, w = i - a, j - b
        o = (O[a, b] * (1 - u) + O[a + 1, b] * u) * (1 - w) + (O[a, b + 1] * (1 - u) + O[a + 1, b + 1] * u) * w; dietro = (fuori < o - 0.012) & (t.p[:, 1] < Y[-1] - 0.02); t.f = t.f[~dietro[t.f].all(1)]; return t

    def rametti(self, quanti, y0, y1, lungo=(0.35, 1.0), r=(0.012, 0.026), fuori=0.16, su=0.35):
        """I rami sottili che spuntano: è un nido, non un canestro."""
        es = []; rng = self.rng
        for k in range(quanti):
            s, y = rng.uniform(0, self.G.L), rng.uniform(y0, y1)
            if self.vuoto(s, y, 0.25):
                continue
            x, z, nx, nz = self.G(np.array([s])); n = V(nx[0], 0, nz[0]); t = V(nz[0], 0, -nx[0]) * rng.choice((-1, 1)); l = rng.uniform(*lungo); a = V(x[0], y, z[0]) + n * fuori * rng.uniform(0.2, 0.9); d = t * rng.uniform(0.5, 1.0) + n * rng.uniform(0.15, 0.8) + V(0, rng.uniform(-0.3, 1.0) * su * 2, 0); d /= np.linalg.norm(d)
            es.append(tronco([a - d * l * 0.25, a + d * l * 0.3 + n * 0.03, a + d * l * 0.75 + V(0, rng.uniform(-0.08, 0.08), 0)], [rng.uniform(*r), r[0], r[0] * 0.8], self.seme * 77 + k, 4, 0.28, 0.0, ("niente", "punta"), rng.uniform(0.2, 0.9)))
        return es


def corona(c, raggio, r, seme, giri=3, fondo=-38.0, n=(0, 0, 1), alto=1.0, mossa=0.085, avvolge=3.0, arso=0.5):
    """La cornice di un'apertura tonda: rami piegati in cerchio e attorcigliati. `fondo`: da che grado sotto l'orizzonte partono (-90 = cerchio chiuso)."""
    rng = np.random.default_rng(seme); M = verso(n); es = []
    for k in range(giri):
        a = np.radians(np.linspace(fondo, 180 - fondo, 18) if fondo > -89 else np.linspace(-90, 270, 21)); f = 2 * np.pi * k / giri + rng.uniform(0, 0.6); w = raggio + mossa * np.cos(avvolge * a + f); z = mossa * 1.1 * np.sin(avvolge * a + f)
        P = np.stack([w * np.cos(a), w * np.sin(a) * alto, z], 1) @ M.T + V(*c); es.append(tronco(P, np.full(len(a), r * rng.uniform(0.85, 1.12)), seme * 10 + k, 6 if r > 0.06 else 5, 0.30 if r > 0.06 else 0.22, 0.10, ("taglio", "taglio") if fondo > -89 else ("niente", "niente"), arso))
    return es


def finestra(G, s, y, raggio, seme, fuori=0.02, grata=(2, 2), lume=1.0, M=None):
    """Una finestra tonda: carta tesa dietro una grata di rametti, cornice di rami piegati."""
    x, z, nx, nz = G(np.array([s])); n = V(nx[0], 0, nz[0]); c = V(x[0], y, z[0]) + n * fuori; R = verso(n); g = np.linspace(0, 2 * np.pi, 19); q = np.stack([np.concatenate([[0], np.cos(g) * raggio]), np.concatenate([[0], np.sin(g) * raggio])], 1); f = np.array([(0, i, i + 1) for i in range(1, 19)])
    es = [Pezzo(np.column_stack([q, np.zeros(len(q))]) @ R.T + c - n * 0.03, f, q, m=CARTA, a=raggio if borgo.leggera() else 0.0, s=(seme * 0.37) % 1.0).orienta(n)]; rng = np.random.default_rng(seme)
    for i in range(grata[0]):
        u = raggio * (-1 + 2 * (i + 1) / (grata[0] + 1)); h = np.sqrt(max(raggio ** 2 - u * u, 0)) + 0.03; es.append(tronco(np.array([(u, -h, 0.02), (u + rng.uniform(-0.03, 0.03), 0, 0.03), (u, h, 0.02)]) @ R.T + c, [0.017] * 3, seme + i, 5, 0.3, 0.0, ("niente", "niente"), 0.7))
    for i in range(grata[1]):
        u = raggio * (-1 + 2 * (i + 1) / (grata[1] + 1)); h = np.sqrt(max(raggio ** 2 - u * u, 0)) + 0.03; es.append(tronco(np.array([(-h, u, 0.035), (0, u + rng.uniform(-0.03, 0.03), 0.045), (h, u, 0.035)]) @ R.T + c, [0.015] * 3, seme + 9 + i, 5, 0.3, 0.0, ("niente", "niente"), 0.7))
    es += corona(c + n * 0.05, raggio + 0.045, 0.045, seme, 2, -90.0, n, mossa=0.032, avvolge=4.0) if not borgo.leggera() else corona(c + n * 0.05, raggio + 0.045, 0.078, seme, 1, -90.0, n, mossa=0.0)
    if M is not None:
        M += es; M.lume(c + n * 0.42 + V(0, 0.02, 0), 2.6, 0.75 * lume, 0.22); M.lume(c + n * 0.16, 1.1, 0.35 * lume, 0.18)
    return es


def fessura(G, s, y, lungo, alta, seme, pend=0.0, fuori=0.045, M=None, forza=0.55):
    """Una fessura fra i rami, dove di notte filtra la luce di dentro: una lente chiara fra due rametti."""
    t = np.linspace(-1, 1, 9); rng = np.random.default_rng(seme); ss = s + t * lungo / 2; h = alta / 2 * (1 - t ** 2) ** 0.7 * (1 + rng.uniform(-0.25, 0.25, 9)); yc = y + pend * t * lungo / 2 + 0.02 * np.sin(t * 5 + seme); su, giu = G.punto(ss, yc + h, fuori), G.punto(ss, yc - h, fuori)
    P = np.stack([giu, (su + giu) / 2 - (G.punto(ss, yc, 1.0) - G.punto(ss, yc, 0.0)) * 0.012, su], 1); x, z, nx, nz = G(np.array([s])); n = V(nx[0], 0, nz[0]); es = [griglia(P, m=LUCE, a=np.tile([0.15, 0.62, 0.15], (9, 1)), s=rng.random()).orienta(n)]
    for lato, q in ((1, yc + h), (-1, yc - h)):
        yy = q + lato * 0.018; es.append(tronco(G.punto(np.concatenate([[ss[0] - 0.12], ss[1:-1], [ss[-1] + 0.12]]), yy, fuori + 0.012), [0.024] * 9, seme * 3 + lato, 5, 0.22, 0.05, ("punta", "punta"), 0.75))
    if M is not None:
        M += es; c = G.punto(np.array([s]), y, fuori + 0.20)[0]; M.lume(c, 1.15, forza, 0.10)
    return es


# ------------------------------------------------------------------ il tetto: due ali chiuse
class Ali:
    """La falda di un'ala: u corre dalla testa alla coda (-z), v scende dal colmo alla gronda. Ripida al colmo, quasi piatta all'orlo, coi canti che risalgono."""
    def __init__(self, colmo=5.6, gronda=2.72, R=5.8, da=3.75, a=-3.9, spalla=0.30, sella=0.45, canto=0.42):
        self.c, self.g, self.R, self.da, self.a, self.sp, self.se, self.ca = colmo, gronda, R, da, a, spalla, sella, canto

    def alto(self, z, r):
        t = np.clip(r / self.R, 0, 1.25); tt = np.sqrt(t * t + 0.0025) - 0.05; k = np.clip(1 - tt, 0, 1) ** 1.55; e = z / 4.0; c = self.c - self.se * np.exp(-((z + 0.6) / 2.0) ** 2)
        y = self.g + (c - self.g) * k + self.sp * np.exp(-((z - 2.7) / 1.0) ** 2) * np.exp(-((t - 0.34) / 0.22) ** 2) + self.ca * np.clip(np.abs(e) - 0.35, 0, 2) ** 2 * t ** 2.5
        return y + 0.30 * np.clip(t - 0.86, 0, 1) * 1.6

    def __call__(self, lato):
        def S(u, v):
            z = -np.asarray(u, float); v = np.asarray(v, float); return np.stack([lato * v, self.alto(z, np.abs(v)) , z], -1)
        return S


def _lungo_curva(P, passo):
    """Punti ogni `passo` metri lungo una spezzata: rende le frazioni e i punti."""
    P = np.asarray(P, float); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); n = max(2, int(round(l[-1] / passo)) + 1); s = np.linspace(0, l[-1], n); return s / l[-1], np.stack([np.interp(s, l, P[:, i]) for i in range(P.shape[1])], 1)


def _curva2(punti, n=8):
    p, _ = curva([V(a, b, 0) for a, b in punti], [1] * len(punti), n); return np.array(p)[:, :2]


ORLO = [(-3.72, 5.72), (-2.4, 5.86), (-0.8, 5.92), (1.0, 5.98), (2.7, 6.02), (4.1, 5.72), (4.95, 4.75), (5.15, 3.45), (4.85, 2.1), (4.5, 1.0)]      # dove arrivano le punte (u, v)
SPALLA = [(-3.55, 0.35), (-3.0, 0.25), (-2.2, 0.20), (-1.2, 0.15), (0.0, 0.12), (1.2, 0.12), (2.2, 0.12), (2.9, 0.12), (3.3, 0.10), (3.6, 0.08)]        # da dove partono


def ala(A, lato, seme, orlo=ORLO, spalla=SPALLA, eta=(0.0, 0.84), manca=0.02, rotte=0.07, file=None, vento=1.0, vecchie=0.05, camino=None, spesso=0.058, salta=None):
    """Le tegole a penna di un'ala: cinque file, dalla spalla all'orlo. `eta`: fra quali numeri si sorteggia il tono (da 0,85 in su sono annerite); `manca`, `rotte`: quante ne mancano e quante
    sono spezzate; `camino`: (u, v), attorno al quale il fumo le ha annerite; `salta(fila, x)`: dove non sono ancora state posate (x da 0, davanti, a 1). Rende le tegole e i posti vuoti."""
    rng = np.random.default_rng(seme + 60); S = A(lato); E = _curva2(orlo); B = _curva2(spalla); es = []; buchi = []
    # frazione a cui arriva la fila, da dove parte, passo, larghezza, righe, a in base e in punta, quanto sta alta, quanto si alza verso la punta
    file = file or [(1.00, 0.62, 0.500, 0.70, 6, (0.44, 1.0), 0.03, 0.12), (0.735, 0.42, 0.480, 0.67, 5, (0.30, 0.90), 0.06, 0.14), (0.535, 0.26, 0.440, 0.61, 4, (0.16, 0.46), 0.08, 0.14), (0.370, 0.10, 0.400, 0.55, 4, (0.04, 0.28), 0.09, 0.13), (0.215, -0.02, 0.360, 0.50, 4, (0.0, 0.14), 0.09, 0.12)]
    for i, (fine, inizio, passo, largo, righe, a, alza, incl) in enumerate(file):
        q = np.linspace(0, 1, 400); C = np.stack([np.interp(q, np.linspace(0, 1, len(B)), B[:, k]) * (1 - fine) + np.interp(q, np.linspace(0, 1, len(E)), E[:, k]) * fine for k in (0, 1)], 1); t, _ = _lungo_curva(C, passo); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); t = np.interp(t * l[-1], l, q); t = np.concatenate([[0.0], t + 0.5 * (t[1] - t[0])]) if i % 2 else t
        for k, x in enumerate(t[t <= 1.0]):
            e = np.array([np.interp(x, np.linspace(0, 1, len(E)), E[:, j]) for j in (0, 1)]); b = np.array([np.interp(x, np.linspace(0, 1, len(B)), B[:, j]) for j in (0, 1)]); da = b + (e - b) * inizio; fi = b + (e - b) * (fine + rng.uniform(-0.022, 0.018)); d = fi - da; lungo = np.linalg.norm(d)
            if salta is not None and salta(i, x):
                continue
            if rng.random() < manca and 0.1 < x < 0.9:
                buchi.append((da, fi)); continue
            tono = rng.uniform(0.86, 1.0) if rng.random() < vecchie else rng.uniform(*eta); mosso = rng.normal(0, 1) * vento; su = 0.0
            if camino is not None:
                fumo = np.hypot((da[0] + fi[0]) / 2 - camino[0] - 0.45, ((da[1] + fi[1]) / 2 - camino[1]) * 1.15); tono = max(tono, 0.99 - 0.11 * max(0.0, fumo - 0.7) / 1.3) if rng.random() < liscio(2.3, 0.9, fumo) else tono
            if i == 0:
                su = (0.05 + 0.10 * rng.random() ** 2) * vento + (0.14 * vento if rng.random() < 0.10 else 0)                                      # le ultime, scomposte dal vento
            prossima = file[i + 1][0] if i + 1 < len(file) else 0.0; coperta = np.clip((prossima - inizio) / max(fine - inizio, 1e-3), 0, 0.9); rot = rng.uniform(0.74, 0.92) if rng.random() < rotte else 0.0
            p = penna(lungo, largo * rng.uniform(0.92, 1.08), seme * 1000 + i * 100 + k, righe, spesso if i == 0 else spesso * 0.82, 0.20, 0.42 if i else 0.36, 0.72, (0.52, 1.0), 0.05, 0.034, coperta - 0.02, COCCIO, a, su, 0.0, i == 0, 2, 0.35, 0.3 if i == 0 else 0.0, rot).copia(s=tono)
            es.append(posa_su(p, S, da[0], da[1], np.degrees(np.arctan2(d[0], d[1])) + mosso * (1.6 if i == 0 else 1.2), alza - 0.03 + rng.uniform(-0.012, 0.012), incl))
    return es, buchi


def sottotetto(A, lato, orlo=ORLO, sotto=0.055):
    """Le assi sotto le tegole: si vedono dove ne manca una."""
    S = A(lato); E = _curva2(orlo); u = np.linspace(-3.62, 4.4, 15); vE = np.interp(u, E[: int(len(E) * 0.62), 0], E[: int(len(E) * 0.62), 1]) - 0.75; P = np.stack([S(u, 0.12 + (vE - 0.12) * k / 6) - V(0, sotto, 0) for k in range(7)], 1); W = np.stack([0.12 + (vE - 0.12) * k / 6 for k in range(7)], 1)
    return griglia(P, np.stack([W * 1.0, np.repeat(u[:, None], 7, 1) + 15], -1), m=TAVOLA, a=0.85, k=0.55, s=0.4).orienta(V(0, 1, 0))


def camino(dove, seme=0, alto=1.15):
    """Il comignolo: un vaso d'argilla fatto a mano, nero in cima, con tre tegole per cappello."""
    es = [tornito([(0.40, -0.7), (0.36, 0.0), (0.33, alto * 0.35), (0.27, alto * 0.75), (0.25, alto * 0.92), (0.32, alto), (0.31, alto + 0.07), (0.20, alto + 0.05), (0.17, alto - 0.25), (0.0, alto - 0.3)], 11, seme, ARGILLA, [0.35, 0.35, 0.4, 0.75, 0.95, 1.0, 1.0, 1.0, 1.0, 1.0], 0.05)]; rng = np.random.default_rng(seme)
    for k in range(9):                                                                                                   # il nodo di rametti attorno al piede
        g = np.linspace(0, 1.4, 6) + rng.uniform(0, 6.28); y = rng.uniform(-0.10, 0.28); r = 0.385 - 0.06 * y; es.append(tronco(np.stack([r * np.sin(g) * 1.02, y + 0.05 * np.sin(g * 2), r * np.cos(g) * 1.02], 1), [0.030] * 6, seme + k, 5, 0.2, 0.1, ("punta", "punta"), 0.8))
    for k in range(3):
        g = 120 * k + 20; es.append(penna(0.46, 0.34, seme + k, 5, 0.032, 0.25, 0.4, 0.75, (0.4, 1.0), 0.04, 0.02, 0, COCCIO, (0.1, 0.5), 0, 0, True, 1).copia(s=0.97).posa((0, 0, -0.10), (26, 0, 0)).posa((0, alto + 0.26, 0), (0, g, 0))); es.append(tronco([(0.20 * np.sin(np.radians(g)), alto, 0.20 * np.cos(np.radians(g))), (0.16 * np.sin(np.radians(g)), alto + 0.22, 0.16 * np.cos(np.radians(g)))], [0.022, 0.020], seme + k, 5, 0.3, 0.0, ("niente", "niente"), 0.9))
    return unisci(es).posa(dove)


def assito(A, lato, da_r=4.1, seme=0, orlo=ORLO, sotto=0.05):
    """Quel che si vede da sotto la gronda: le tavole su cui posano le tegole, e i rami che le reggono."""
    S = A(lato); E = _curva2(orlo); es = []; u = np.linspace(-3.55, 4.6, 26); v0 = np.where((u > -3.0) & (u < 3.0), da_r, 0.3); vE = np.interp(u, E[: int(len(E) * 0.62), 0], E[: int(len(E) * 0.62), 1]) - 0.62; righe = []
    for k in range(6):
        v = v0 + (vE - v0) * k / 5; righe.append(S(u, v) - V(0, sotto, 0))
    P = np.stack(righe, 1); uv = np.stack([np.repeat(u[:, None], 6, 1) * 1.0 + 30, np.stack([np.linalg.norm(P[:, k] - P[:, 0], axis=1) for k in range(6)], 1) + 12], -1); es.append(griglia(P, uv, m=TAVOLA, a=0.75, s=0.4).orienta(V(0, -1, 0)))
    rng = np.random.default_rng(seme + 11)
    for uu in np.arange(-3.2, 4.0, 0.92):
        fuori = float(np.interp(uu, E[:, 0][:40], E[:, 1][:40])) - 0.34 + rng.uniform(-0.08, 0.08); vv = np.linspace(da_r - 0.3, fuori, 5); es.append(tronco(S(np.full(5, uu) + rng.uniform(-0.05, 0.05), vv) - V(0, sotto + 0.075, 0), [0.075, 0.072, 0.07, 0.066, 0.06], seme * 50 + int(uu * 10), 7, 0.5, 0.06, ("niente", "taglio"), 0.45))
    return es


def braccio(A, lato, seme, u=-3.72, fino=5.55):
    """L'orlo davanti dell'ala: una trave laccata che scende dal collo e in fondo si arriccia in su."""
    S = A(lato); v = np.linspace(0.42, fino, 11); P = S(np.full(11, u), v) + V(0, 0.03, 0.02); fine = P[-1]; g = np.radians(np.linspace(-78, 245, 12)); ra = np.linspace(0.40, 0.115, 12); cr = fine + V(lato * 0.10, 0.42, 0.0); ric = [cr + V(lato * q * np.cos(w), q * np.sin(w), 0.02 * i) for i, (q, w) in enumerate(zip(ra, g))]
    r = list(np.linspace(0.17, 0.120, 11)) + list(np.linspace(0.112, 0.040, 12)); t = tronco(np.vstack([P, ric]), r, seme, 8, 0.20, 0.0, ("niente", "taglio"), 0.0, LACCA, tondo=False); t.uv[:, 1] += np.where(t.uv[:, 1] < 26, 10, 0); es = [t]
    for i, q in enumerate(np.linspace(0.07, 0.68, 6)):                                                                                  # le fasce d'oro
        c = P[int(q * 10)]; d = P[min(int(q * 10) + 1, 10)] - c; es.append(tornito([(0.150, -0.045), (0.190 - 0.03 * q, -0.03), (0.196 - 0.03 * q, 0.0), (0.190 - 0.03 * q, 0.03), (0.150, 0.045)], 10, seme + i, ORO, 0.1).posa(c, verso(np.cross(d, V(0, 0, 1)), d)))
    return es


def testa(seme, verso_=0.0, grande=1.0):
    """Il fregio sul colmo delle case che contano: un collo lungo a S di legno scuro intagliato a scaglie, il capo piccolo e chino con l'occhio socchiuso, tre penne sottili per cresta. Becco,
    palpebre, collari e cresta sono di bronzo dorato, consumato dalle mani di chi ce l'ha messo e dalla pioggia. Il collo parte dall'origine; `verso_`: di quanti gradi si volta il capo."""
    collo = [(0, -0.55, -0.95), (0, -0.10, -0.42), (0, 0.42, 0.12), (0, 0.98, 0.36), (0, 1.50, 0.22), (0, 1.94, 0.02), (0, 2.26, 0.10)]; raggi = [0.40, 0.355, 0.285, 0.225, 0.175, 0.140, 0.125]; T = Tubo(collo, raggi, 6); L = T.s[-1]; cap = V(0, 2.36, 0.30); g_ = ruota((16, verso_, 0))
    pt, rg, ls = T.p, T.r, T.s; tg = np.gradient(pt, axis=0); tg /= np.linalg.norm(tg, axis=1)[:, None]; Y = np.cross(tg, V(1, 0, 0)); asse_c = lambda v: [float(np.interp(L - v, ls, pt[:, i])) for i in range(3)]
    def S(u, v):                                                                                                                      # la pelle del collo: u attorno (radianti), v in giù dalla testa
        s = np.clip(L - np.asarray(v, float), 0, L); r = np.interp(s, ls, rg); y = np.stack([np.interp(s, ls, Y[:, i]) for i in range(3)], -1); return np.stack([np.interp(s, ls, pt[:, i]) for i in range(3)], -1) + r[:, None] * (np.sin(u)[:, None] * V(1, 0, 0) + np.cos(u)[:, None] * y)
    es = [tronco(pt, rg * 0.98, seme, 12, 0.24, 0.0, ("niente", "niente"), 0.0, TAVOLA, tondo=True, k=0.55).copia(a=1.0)]; v = 0.03; fila = 0
    while v < L - 0.30:                                                                                                              # le scaglie, una fila sopra l'altra: piccole in cima, grandi alla spalla
        r = float(np.interp(L - v, ls, rg)); n = 8; lung = 0.125 + 0.70 * r; largo = 2 * np.pi * r / n * 1.34; oro_ = fila % 4 == 3
        for k in range(n):
            p = penna(lung, largo, seme * 100 + fila * 20 + k, 5, 0.013 + 0.03 * r, 0.10, 0.50, 0.75, (0.3, 1.0), 0.03, 0.05 * r, 0.42, ORO if oro_ else TAVOLA, (0.75, 0.40) if oro_ else (1.0, 0.72), 0.0, 0, False, 1)
            q = p.copia(p=p.p * V(1 / r, 1, 1)); m = posa_su(q, S, (k + 0.5 * (fila % 2)) * 2 * np.pi / n, v, 0.0, 0.002, 0.045 * r + 0.012, (None,) + tuple(asse_c(v + lung * 0.5))); es.append(m.copia(s=0.25 + 0.5 * ((k * 5 + fila * 3) % 11) / 11))
        v += lung * 0.56; fila += 1
    for s in (0.93, 1.03, 2.02, 2.10):                                                                                              # i collari
        i = float(np.interp(s, ls, np.arange(len(ls)))); c = np.array([np.interp(s, ls, pt[:, j]) for j in range(3)]); r = float(np.interp(s, ls, rg)); es.append(tornito([(r + 0.012, -0.034), (r + 0.046, -0.022), (r + 0.050, 0.0), (r + 0.046, 0.022), (r + 0.012, 0.034)], 14, seme, ORO, 0.40, 0.012).posa(c, verso(np.cross(tg[int(i)], V(1, 0, 0)), tg[int(i)])))
    def f(p):
        x, y, z = p.T; q = np.stack([np.abs(x), y, z], 1); m = np.full(len(p), TAVOLA); a = np.full(len(p), 0.86)
        c = fondi(ellissoide(q, (0, 0.0, 0.0), (0.150, 0.158, 0.225)), catena(q, [(0, -0.02, 0.05), (0, -0.035, 0.24)], [0.125, 0.075], 0.05), 0.06); c = fondi(c, ellissoide(q, (0.075, -0.045, 0.06), (0.085, 0.085, 0.115)), 0.05); c = fondi(c, catena(q, [(0, -0.02, -0.12), (0, -0.16, -0.26)], [0.125, 0.125], 0.05), 0.08)
        ciglio = catena(q, [(0.055, 0.085, 0.215), (0.125, 0.088, 0.120), (0.140, 0.055, 0.000), (0.120, 0.060, -0.120)], [0.012, 0.026, 0.024, 0.006], 0.02); c = fondi(c, ciglio, 0.014)
        for (yy, zz, rr) in ((-0.075, 0.02, 0.085), (-0.085, -0.075, 0.095)):                                                         # le piume della guancia, incise
            c = c + 0.010 * np.exp(-((np.hypot(y - yy, z - zz - 0.05) - rr) / 0.010) ** 2) * (z < zz + 0.05) * (q[:, 0] > 0.05)
        occ = catena(q, [(0.105, 0.020, 0.175), (0.142, 0.022, 0.110), (0.150, 0.000, 0.040), (0.140, -0.020, -0.030)], [0.004, 0.012, 0.011, 0.003], 0.01); sotto = catena(q, [(0.104, -0.006, 0.180), (0.146, -0.014, 0.108), (0.153, -0.032, 0.030), (0.142, -0.030, -0.045)], [0.006, 0.013, 0.012, 0.004], 0.01)
        c = togli(c, occ, 0.005); m = np.where(occ < 0.005, CARBONE, m); a = np.where(occ < 0.005, 0.0, a); m = np.where(sotto < c + 0.003, ORO, m); a = np.where(sotto < c + 0.003, 0.25, a); c = np.minimum(c, sotto)
        su = catena(q, [(0, 0.012, 0.200), (0, 0.012, 0.330), (0, -0.030, 0.440), (0, -0.095, 0.505)], [0.078, 0.052, 0.030, 0.006], 0.02); giu = catena(q, [(0, -0.052, 0.190), (0, -0.068, 0.310), (0, -0.088, 0.400)], [0.058, 0.034, 0.008], 0.02); bec = np.minimum(su, giu); bec = np.maximum(bec, -(np.abs(y + 0.040 + 0.22 * np.clip(z - 0.33, 0, 1)) - 0.0055))
        m = np.where(bec < c, ORO, m); a = np.where(bec < c, 0.35, a); return np.minimum(c, bec), {"m": m, "a": a}
    es.append(scolpito(f, (-0.21, -0.32, -0.42), (0.21, 0.21, 0.54), 0.0135, 2100, luce=(0.01, 0.03, 0.08), seme=seme).posa(cap, g_))
    for k, (g, l) in enumerate(((0, 1.25), (-15, 1.02), (15, 1.02))):                                                                     # la cresta: tre penne sottili che ricadono all'indietro
        n = 8; t = np.linspace(0, 1, n); P = np.stack([0 * t, l * (0.62 * np.sin(t * 1.9) - 0.10 * t), -l * t * 0.80], 1); w = 0.018 + 0.030 * np.sin(np.pi * t) + 0.055 * np.exp(-((t - 0.88) / 0.10) ** 2); w[-1] = 0.004; pz = [tronco(P, np.linspace(0.016, 0.007, n), seme + k, 4, 0.2, 0.0, ("niente", "niente"), 0.0, ORO).copia(a=0.35)]
        for su_ in (1, -1):
            Q = np.stack([P + np.stack([l_ * w, 0.014 * abs(l_) * np.ones(n) + 0.005 * su_, 0 * t], 1) for l_ in (-1, 0, 1)], 1); pz.append(griglia(Q, m=ORO, a=0.55, b=np.tile([0.9, 0.3, 0.9], (n, 1)), s=0.3).orienta(V(0, su_, 0.3 * su_)))
        es.append(unisci(pz).posa((0, 0, 0), (0, g, 0)).posa(g_ @ V(0, 0.12, -0.05) + cap, g_))
    return unisci(es).posa((0, 0, 0), (0, 0, 0), grande)


def coda(seme, quante=7, lungo=2.9, largo=0.62, apre=56.0, su=34.0, dove=(0, 5.3, -3.3), m=COCCIO):
    """La coda, a ventaglio dietro il colmo."""
    es = []; rng = np.random.default_rng(seme)
    for k in range(quante):
        t = k / (quante - 1) * 2 - 1; l = lungo * (1 - 0.24 * abs(t) ** 1.4) * rng.uniform(0.96, 1.04); p = penna(l, largo, seme * 10 + k, 10, 0.055, 0.22, 0.34, 0.30, (0.55, 0.98), 0.07, 0.040, 0, m, (0.10, 1.0), 0.0, 0.0, True, 2); p = p.piega(lambda q: np.stack([q[:, 0], q[:, 1] + 0.32 * np.clip(q[:, 2] / l, 0, 2) ** 2.2, q[:, 2]], 1))
        es.append(p.posa((0, -0.06 * abs(t) + 0.02 * (k % 2), 0), (-su + 12 * t * t, 0, 0)).posa((0, 0, 0), (0, 180 + t * apre, 0)).posa(dove).copia(s=rng.uniform(0, 0.8)))
    return es


def chiave(A, seme, z=3.74):
    """Dove i due bracci s'incontrano, sulle case senza fregio: tre giri di corda che li legano, un disco di legno col suo uovo di bronzo in mezzo, e un ciuffo di penne corte che guarda avanti."""
    c = V(0, float(A.alto(np.array([z]), np.array([0.0]))[0]) - 0.02, z + 0.06); es = [tornito([(0.0, -0.05), (0.30, -0.05), (0.34, 0.0), (0.31, 0.045), (0.24, 0.05), (0.21, 0.025), (0.0, 0.03)], 15, seme, TAVOLA, 0.75, 0.02).posa(c + V(0, -0.02, 0.10), (90, 0, 0)), uovo(0.115, seme + 1, 0.3, ORO).posa(c + V(0, -0.17, 0.13))]
    for k, (g, l) in enumerate(((0, 0.98), (-27, 0.86), (27, 0.86), (-52, 0.70), (52, 0.70))):
        es.append(penna(l, 0.36, seme * 30 + k, 6, 0.040, 0.22, 0.40, 0.62, (0.4, 1.0), 0.03, 0.03, 0.0, COCCIO, (0.05, 0.95), 0.10, 0, True, 2).copia(s=0.13 * k).posa((0, 0, 0.10), (-62, 0, 0)).posa(c + V(0, 0.02, 0.02 - 0.02 * abs(g) / 27), verso((0, 0, 1), (np.sin(np.radians(g)), np.cos(np.radians(g)), 0))))
    for k in range(3):
        g = np.linspace(0, 2 * np.pi, 13); es.append(corda(np.stack([(0.50 + 0.02 * k) * np.sin(g), c[1] - 0.16 + 0.05 * k + 0.17 * np.cos(g) - 0.30 * np.abs(np.sin(g)), c[2] - 0.02 + 0.055 * k + 0.0 * g], 1), 0.030, seme + k, 5, 0.3))
    return es


def petto(seme, A, c=(0, 3.85, 1.45), r=(4.35, 2.15, 2.15), file=6, a=(0.02, 0.40)):
    """Le penne del petto, che chiudono il timpano sopra la porta: scendono a scaglie e fanno da tettoia."""
    c, r = V(*c), V(*r)
    def S(u, v):                                                                                                                       # u attorno, v in giù (metri)
        g = u / 3.2; e = 0.95 - v / 2.15; return np.stack([c[0] + r[0] * np.cos(e) * np.sin(g), c[1] + r[1] * np.sin(e), c[2] + r[2] * np.cos(e) * np.cos(g)], -1)
    es = []; rng = np.random.default_rng(seme + 3); U = np.linspace(-3.6, 3.6, 21); W = np.linspace(0.2, 3.15, 9); uu, ww = np.meshgrid(U, W, indexing="ij"); P = S(uu.ravel(), ww.ravel()).reshape(21, 9, 3); sotto_ala = lambda q, giu: q[..., 1] < A.alto(np.full(q.shape[:-1], 3.6), np.abs(q[..., 0])) - giu; es.append(griglia(P - (P - c) / np.linalg.norm((P - c), axis=2)[..., None] * 0.06, m=ARGILLA, a=0.8, k=0.4).orienta(lambda m: m - c)); es[0].f = es[0].f[sotto_ala(es[0].p, 0.02)[es[0].f].any(1)]
    for i in range(file):
        v = 0.22 + i * 0.455; passo = 0.50; n = 14
        for k in range(n):
            u = (k - (n - 1) / 2 + 0.5 * (i % 2)) * passo
            cima, giu_ = S(np.array([u]), np.array([v + 0.12]))[0], S(np.array([u]), np.array([v + 0.80]))[0]
            if abs(u) > 3.3 or not (sotto_ala(giu_, 0.16) and sotto_ala(cima, -0.12)):
                continue
            ultima = i == file - 1; es.append(posa_su(penna(0.80 + 0.20 * ultima, 0.68, seme * 500 + i * 30 + k, 5 if ultima else 4, 0.050, 0.18, 0.46, 0.7, (0.5, 1.0), 0.04, 0.030, 0.42, COCCIO, (a[0] + 0.05 * i, a[1] if not ultima else 0.95), 0.06 * ultima, 0, ultima, 2, rotta=rng.uniform(0.80, 0.93) if rng.random() < 0.07 else 0.0).copia(s=rng.uniform(0.86, 0.97) if rng.random() < 0.06 else rng.uniform(0, 0.84)), S, u, v, rng.normal(0, 1.5) + u * 2.2, 0.0, 0.09, (None,) + tuple(c)))
    return es, S


def _facce_centro(r, c):
    i, j = np.meshgrid(np.arange(r - 1), np.arange(c - 1), indexing="ij"); k = (i * c + j).ravel(); return np.concatenate([k, k])


def colmo(A, seme, da=2.9, a=-3.5, passo=0.62, largo=1.05):
    """Il filo della schiena: scaglie grandi a cavallo delle due ali, che si coprono verso la coda."""
    es = []; k = 0; z = da
    def S(u, v):
        return np.stack([np.asarray(u, float), A.alto(-np.asarray(v, float), np.abs(u)) + 0.02, -np.asarray(v, float)], -1)
    while z > a:
        es.append(posa_su(penna(1.05, largo, seme * 20 + k, 7, 0.062, 0.0, 0.45, 0.75, (0.35, 1.0), 0.03, 0.06, 0.38, COCCIO, (0.0, 0.36 if k % 2 else 0.16), 0.05, 0, False, 2).copia(s=(k * 5 % 11) / 14.0), S, 0.0, -z, 0.0, 0.10, 0.12)); z -= passo; k += 1
    return es


# ------------------------------------------------------------------ le cose di casa
def soglia(x, z, seme, lungo=2.3, largo=0.66):
    """Davanti alla porta: il gradino di pietra, consumato in mezzo, e una piccola penna dentro i ciottoli che si apre verso la strada."""
    rng = np.random.default_rng(seme + 5); f = rng.uniform(0, 9); es = [pietra([(-0.95, -0.55), (0.95, -0.55), (1.02, 0.05), (0.7, 0.22), (-0.7, 0.22), (-1.02, 0.05)], 0.115, 0.045, seme, passo=0.30, a=0.25).posa((x, 0, z))]
    uso = lambda x_, z_: 0.55 * np.exp(-(np.asarray(x_) / 0.35) ** 2); S, T, H = semi_di_penna(lungo, largo, 700 + seme, uso, (0, 0.20), 0.0, occhio=0.78); fuori = lambda x_, z_: np.hypot(x_ / (largo + 0.55), (z_ - lungo * 0.52) / (lungo * 0.62)) + 0.40 * (rumore(np.array([[x_ * 1.6, z_ * 1.3, f]]), 1.0, 12)[0] - 0.5)
    r = np.random.default_rng(seme + 6)
    for a, b in borgo.semi_sparsi(lambda x_, z_: np.hypot(x_ / (largo + 0.95), (z_ - lungo * 0.52) / (lungo * 0.62 + 0.45)) < 1, (-largo - 1, -0.6), (largo + 1, lungo + 1.2), 0.275, seme + 9, S, 0.155):
        S.append((a, b)); q = r.random(); T.append(borgo.tono(borgo.CHIARA if q < 0.62 else (borgo.AZZURRA if q < 0.88 else borgo.BRUNA))); H.append(r.uniform(0.026, 0.036))
    es.append(_celle_posate(S, T, H, seme + 60, lambda a, b: float(np.clip(5.5 * (1.08 - fuori(a, b)), 0, 1)) * float(b > 0.12 or abs(a) > 0.98), uso, 0.02, 0.08, basso=lambda a, b: 1 - 0.5 * float(np.clip(fuori(a, b) * 1.6 - 0.6, 0, 1))).posa((x, 0, z)))
    return es


def giara(alta=0.62, seme=0, coperchio=True, m=ARGILLA, a=0.35):
    r = alta * 0.36; pr = [(r * 0.55, 0), (r * 0.72, alta * 0.06), (r * 1.0, alta * 0.36), (r * 0.96, alta * 0.58), (r * 0.62, alta * 0.82), (r * 0.60, alta * 0.88), (r * 0.74, alta * 0.94), (r * 0.70, alta * 0.97), (r * 0.52, alta * 0.94), (r * 0.50, alta * 0.84), (0, alta * 0.80)]
    es = [tornito(pr, 13, seme, m, a, 0.02)]; es.append(corda([(r * 0.69 * np.sin(g), alta * 0.80, r * 0.69 * np.cos(g)) for g in np.linspace(0, 2 * np.pi, 13)], 0.013, seme, 4, 0.16))
    if coperchio:
        es.append(tornito([(r * 0.02, alta * 1.16), (r * 0.12, alta * 1.13), (r * 0.10, alta * 1.07), (r * 0.40, alta * 1.03), (r * 0.80, alta * 0.985), (r * 0.80, alta * 0.96), (0, alta * 0.97)], 12, seme + 1, STOFFA, 0.0, 0.03))
    return unisci(es)


def cesta(r=0.24, alta=0.24, seme=0, dentro=None):
    """Una cesta che è un nido piccolo: rametti intrecciati. `dentro`: pezzi da metterci."""
    es = []; rng = np.random.default_rng(seme)
    for k in range(5):
        y = 0.03 + (alta - 0.05) * k / 4; w = r * (0.74 + 0.28 * (k / 4) ** 0.7); g = np.linspace(0, 2 * np.pi, 13) + rng.uniform(0, 6); es.append(tronco(np.stack([(w + 0.012 * np.cos(g * 6 + k * np.pi)) * np.sin(g), y + 0.010 * np.sin(g * 3 + k), (w + 0.012 * np.cos(g * 6 + k * np.pi)) * np.cos(g)], 1), [0.031] * 13, seme * 7 + k, 4, 0.16, 0.05, ("niente", "niente"), 0.0, PAGLIA).copia(a=0.35))
    es.append(tornito([(r * 0.70, 0.015), (r * 0.95, alta * 0.9), (r * 0.80, alta * 0.72), (0, alta * 0.62)], 10, seme, PAGLIA, 0.8)); es += dentro or []
    return unisci(es)


def uovo(r=0.05, seme=0, a=0.0, m=UOVO):
    t = np.linspace(-np.pi / 2, np.pi / 2, 7); return tornito([(max(r * np.cos(x) * (1 - 0.13 * np.sin(x)), 0.0), r * 1.32 * np.sin(x) + r * 1.32) for x in t], 9, seme, m, a, 0.0)


SPICCHI = 10                                              # le stecche di un lume di carta (le disegna lo shader sulla LUCE con la venatura oltre i venti: di traverso conta gli spicchi)


def lume_carta(r=0.17, seme=0, nappa=True, lati=30):
    """Un lume di carta a uovo, tondo davvero, col mezzo nell'origine: fra una stecca e l'altra la carta si gonfia appena; un cappelletto di legno sopra e uno sotto, e una nappa di fili. Le
    stecche sono dipinte: seguono la curva e si assottigliano da sé quando ci si allontana."""
    if borgo.leggera():
        lati = 10
    giri = 13 if not borgo.leggera() else 6; t = np.linspace(-0.95, 0.95, giri); q = 2 * SPICCHI if lati <= 20 else 3 * SPICCHI; lati = q if not borgo.leggera() else lati
    pr = [(r * np.sqrt(1 - x * x) * (1 - 0.12 * x) + 0.02 * r, r * 1.35 * x) for x in t]
    g = np.arange(lati + 1) * 2 * np.pi / lati; gonfia = 1 + (0.030 * np.abs(np.sin(g * SPICCHI / 2)) if not borgo.leggera() else 0 * g); R = np.array([p[0] for p in pr])[:, None] * gonfia[None]; Y = np.repeat(np.array([p[1] for p in pr])[:, None], lati + 1, 1)
    P = np.stack([R * np.sin(g)[None], Y, R * np.cos(g)[None]], -1); uv = np.stack([np.repeat((g * SPICCHI / (2 * np.pi))[None], giri, 0), np.repeat(21.0 + 3.0 * (t[:, None] + 1), lati + 1, 1)], -1)
    n = np.stack([np.sin(g)[None] * np.ones((giri, 1)), (np.array(t)[:, None] * 0.80) * np.ones((1, lati + 1)), np.cos(g)[None] * np.ones((giri, 1))], -1); n /= np.linalg.norm(n, axis=-1)[..., None]
    uovo_ = Pezzo(P.reshape(-1, 3), borgo._facce(giri, lati + 1), uv.reshape(-1, 2), m=LUCE, a=np.repeat((0.04 + 0.62 * np.exp(-((t + 0.22) / 0.50) ** 2))[:, None], lati + 1, 1).reshape(-1), n=n.reshape(-1, 3), s=(seme * 0.137) % 1)
    v = uovo_.p[uovo_.f[0]]; c = np.cross(v[1] - v[0], v[2] - v[0])
    if (c * uovo_.n[uovo_.f[0]].sum(0)).sum() < 0:
        uovo_.f = uovo_.f[:, ::-1].copy()
    k = 14 if not borgo.leggera() else 6; es = [uovo_, tornito([(0.30 * r, 1.20 * r), (0.40 * r, 1.23 * r), (0.42 * r, 1.33 * r), (0.31 * r, 1.38 * r), (0.12 * r, 1.47 * r), (0.0, 1.48 * r)], k, seme, LEGNO, 0.90), tornito([(0.0, -1.44 * r), (0.24 * r, -1.42 * r), (0.34 * r, -1.36 * r), (0.35 * r, -1.27 * r), (0.26 * r, -1.21 * r)], k, seme + 1, LEGNO, 0.90)]
    if nappa:                                                                                                                       # il nodo d'ottone, e i fili: un manicotto a pieghe fitte, coi capi disuguali
        es.append(tornito([(0.0, -1.44 * r), (0.10 * r, -1.50 * r), (0.13 * r, -1.58 * r), (0.09 * r, -1.66 * r), (0.0, -1.68 * r)], 8 if not borgo.leggera() else 4, seme + 2, ORO, 0.35))
        kf = 14 if not borgo.leggera() else 5; q = np.array([0.0, 0.07, 0.26, 0.62, 1.12]) if not borgo.leggera() else np.array([0.0, 0.2, 0.95]); y = -(1.60 + 1.42 * q) * r; ra = np.interp(q, [0, 0.07, 0.26, 0.62, 1.12], [0.05, 0.135, 0.150, 0.165, 0.215]) * r
        ga = np.arange(kf + 1) * 2 * np.pi / kf; storto = 0.05 * r * np.sin(q * 2.2 + seme); d = np.stack([np.sin(ga), 0 * ga + 0.12, np.cos(ga)], -1); pz = ra[:, None, None] * d * V(1, 0, 1) + np.stack([storto, y, 0 * y], -1)[:, None]        # i fili li disegna lo shader (la stoffa con la venatura fra ventidue e ventitré): coi vuoti in mezzo e i capi disuguali
        ft = Pezzo(pz.reshape(-1, 3), borgo._facce(len(q), kf + 1), np.stack([np.repeat((ga * 26 / (2 * np.pi))[None], len(q), 0), np.repeat(22 + q[:, None], kf + 1, 1)], -1).reshape(-1, 2), m=STOFFA, a=0.0, s=(seme * 0.137 + 0.3) % 1, n=np.repeat((d / np.linalg.norm(d, axis=1)[:, None])[None], len(q), 0).reshape(-1, 3))
        v = ft.p[ft.f[2 * kf]]; ft.f = ft.f if (np.cross(v[1] - v[0], v[2] - v[0]) * ft.n[ft.f[2 * kf]].sum(0)).sum() > 0 else ft.f[:, ::-1].copy(); es.append(ft)
    return es


def lume_appeso(dove, seme, r=0.17, filo=0.5, M=None, forza=1.0):
    """Un lume di carta e rametti, a uovo, appeso a un filo."""
    dove = V(*dove); es = lume_carta(r, seme) + [corda([(0, r * 1.44, 0), (0, r * 1.35 + filo, 0)], 0.008, seme, 4, 0.5)]
    es = [unisci(es).posa(dove)]
    if M is not None:
        M += es
        for d in ((0.32, 0, 0), (-0.32, 0, 0), (0, 0, 0.32), (0, 0, -0.32)):
            M.lume(dove + V(*d), 3.2, 0.42 * forza, 0.05)
    return es


def panno(largo, alto, seme, a, tipo="telo"):
    """Un panno steso: pende da due mollette, coi bordi mossi. `tipo`: telo, veste (con le maniche), calza."""
    rng = np.random.default_rng(seme); c, r = 9, 7; u = np.linspace(-1, 1, c); v = np.linspace(0, 1, r); U, W = np.meshgrid(u, v); cade = 0.05 * largo * (1 - np.abs(U)) * (1 - 0.5 * W); X = U * largo / 2 * (1 - 0.06 * np.sin(W * 3)); Y = -W * alto - cade * 1.2; Z = 0.05 * np.sin(U * 5 + seme) * W + 0.03 * np.sin(U * 9 + 2 * W + seme) * W + 0.10 * W * W * np.sin(seme * 1.7)
    if tipo == "veste":
        man = liscio(0.38, 0.30, W); X = np.where(np.abs(U) > 0.55, X * (0.72 + 0.75 * man), X * 0.98); Y = np.where((np.abs(U) > 0.8) & (W > 0.33), Y, Y)
    if tipo == "calza":
        X = X + liscio(0.62, 1.0, W) * largo * 0.55; Y = Y + liscio(0.62, 1.0, W) * alto * 0.14 * U
    return al_vento(telo(np.stack([X, Y, Z], -1)[:, ::-1], seme, 0.012, STOFFA, a), 0.05)


def scarpa(seme, m=0.11, a=0.25):
    """Una ciabatta di paglia, da mettere in fila sulla soglia (m: mezza lunghezza)."""
    t = np.linspace(0, 2 * np.pi, 9)[:-1]; so = pietra(np.stack([0.42 * m * np.sin(t) * (1 + 0.18 * np.cos(t)), m * np.cos(t)], 1), 0.022, 0.008, seme, PAGLIA, 0.35, 0.0, 0.0); g = np.linspace(-1, 1, 6); f = tronco(np.stack([g * 0.40 * m, 0.022 + 0.30 * m * (1 - g * g), 0.30 * m + 0 * g + 0.05 * m * (1 - g * g)], 1), [0.10 * m] * 6, seme, 5, 0.03, 0.0, ("niente", "niente"), 0.0, STOFFA).copia(a=a); return unisci([so, f])


def gatto(posa="ciambella", seme=0, a=0.0):
    """Il gatto. `ciambella`: dorme acciambellato; `seduto`: guarda chi passa."""
    if posa == "ciambella":
        co = [(0.115 * np.sin(g), 0.075, 0.105 * np.cos(g)) for g in np.linspace(0.2, 4.6, 9)]; ra = [0.052, 0.066, 0.076, 0.082, 0.082, 0.078, 0.070, 0.060, 0.050]; cap = V(0.145, 0.085, 0.085); cd = [(0.115 * np.sin(4.6), 0.07, 0.105 * np.cos(4.6)), (0.02, 0.05, 0.155), (0.12, 0.045, 0.165)]
        def f(p):
            d = fondi(catena(p, co, ra, 0.03), ellissoide(p, (0, 0.055, 0), (0.12, 0.05, 0.11)), 0.04); h = ellissoide(p, cap, (0.056, 0.047, 0.053)); q = p - cap
            for s in (-1, 1):
                h = fondi(h, capsula(q, V(0.032 * s + 0.005, 0.030, -0.02), V(0.040 * s + 0.005, 0.078, -0.026), 0.022, 0.004), 0.012)
            d = np.minimum(fondi(d, h, 0.02), catena(p, cd, [0.024, 0.022, 0.014], 0.02)); return d, {"m": np.full(len(p), PELO), "a": np.clip(a + 0.0 * p[:, 0], 0, 1)}
        return scolpito(f, (-0.24, -0.02, -0.24), (0.26, 0.24, 0.24), 0.015, 900, luce=(0.01, 0.03, 0.08), seme=seme)
    def f(p):
        d = catena(p, [(0, 0.07, -0.05), (0, 0.14, -0.02), (0, 0.235, 0.025)], [0.082, 0.070, 0.046], 0.03); h = ellissoide(p, (0, 0.300, 0.045), (0.056, 0.047, 0.052)); q = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1); h = fondi(h, capsula(q, V(0.030, 0.33, 0.035), V(0.040, 0.385, 0.028), 0.020, 0.004), 0.012); h = fondi(h, ellissoide(p, (0, 0.288, 0.090), (0.024, 0.017, 0.018)), 0.012)
        z = capsula(q, V(0.032, 0.17, 0.050), V(0.030, 0.012, 0.075), 0.024, 0.021); d = fondi(fondi(d, h, 0.02), z, 0.02); d = np.minimum(d, catena(p, [(0, 0.03, -0.12), (0.10, 0.025, -0.09), (0.13, 0.022, 0.02), (0.08, 0.022, 0.09)], [0.026, 0.024, 0.022, 0.013], 0.02)); return d, {"m": np.full(len(p), PELO), "a": np.full(len(p), float(a))}
    return scolpito(f, (-0.17, -0.02, -0.18), (0.19, 0.42, 0.16), 0.015, 1000, luce=(0.01, 0.03, 0.08), seme=seme)


PELO = STOFFA                                             # il pelo del gatto è fatto come una stoffa


def scala(alta=4.6, larga=0.44, seme=0):
    """Una scala a pioli, da appoggiare: i piedi nell'origine, sale lungo +y."""
    es = [tronco([(l * larga / 2, 0, 0), (l * larga / 2 * 0.94, alta * 0.5, 0.02), (l * larga / 2 * 0.86, alta, 0)], [0.036, 0.034, 0.030], seme + l, 7, 0.6, 0.05, ("taglio", "taglio"), 0.1, TAVOLA).copia() for l in (-1, 1)]; n = int(alta / 0.34)
    for k in range(1, n):
        w = larga / 2 * (1 - 0.14 * k / n) + 0.06; es.append(tronco([(-w, k * 0.34, 0.0), (w, k * 0.34 + 0.01, 0.0)], [0.021, 0.021], seme + 5 + k, 6, 0.6, 0.03, ("taglio", "taglio"), 0.0, TAVOLA))
    return unisci(es)


def sacco(seme=0, r=0.23, alto=0.46):
    def f(p):
        x, y, z = p.T; q = np.hypot(x, z); a = np.arctan2(x, z); w = np.clip(y / alto, 0, 1.4); rr = r * (1.02 - 0.28 * np.clip(w - 0.55, 0, 1) ** 1.2) * (0.90 + 0.12 * np.sin(np.pi * np.clip(w, 0, 1))); d = np.maximum((q - rr) * 0.8, np.maximum(-y, y - alto * 0.93)); d = fondi(d, (np.linalg.norm(p - V(0, alto * 0.30, 0), axis=1) - r * 1.04), 0.06); d = np.maximum(d, -y)
        d = d + 0.018 * (rumore(p, 7.0, seme + 90) - 0.5) - 0.006 * np.cos(9 * a) * liscio(0.6, 0.95, w); c = np.maximum(np.abs(q - 0.055 - 0.5 * np.clip(y - alto * 0.92, 0, 1) - 0.010 * np.cos(7 * a)) - 0.015, np.maximum(alto * 0.86 - y, y - alto * 1.13)); d = fondi(d, c, 0.03); return d, {"m": np.full(len(p), STOFFA), "a": np.full(len(p), 0.5)}
    return scolpito(f, (-r * 1.3, -0.03, -r * 1.3), (r * 1.3, alto * 1.22, r * 1.3), 0.022, 520, luce=(0.015, 0.04, 0.1), seme=seme)


# ------------------------------------------------------------------ le case
def _guscio(M, G, P, porta, finestre, fessure, seme, cucina=True):
    """Le aperture di una casa nella sua parete: la porta tonda con la stuoia arrotolata, le finestre, le fessure.
    `cucina`: se dentro si vedono il paiolo, la mensola e le giare."""
    sx, larga, alta = porta; s = G.davanti(sx); z = float(G(np.array([s]))[1][0]); M += corona((sx, 1.22, z + 0.06), larga + 0.06, 0.105, seme + 1, 3)
    # dentro: il pavimento di assi, la parete di fondo col focolare, e il lume
    prof = 1.25; w = larga + 0.10; g = np.radians(np.linspace(0, 180, 13)); arco = np.vstack([[(w, 0.0), (w, 0.62)], np.stack([w * np.cos(g), 1.22 + (alta - 1.22 + 0.10) * np.sin(g)], 1), [(-w, 0.62), (-w, 0.0)]]); Q = np.stack([np.column_stack([sx + arco[:, 0], arco[:, 1], np.full(len(arco), z + 0.05 - prof * t)]) for t in (0, 0.33, 0.66, 1.0)], 0); cen = V(sx, 1.2, 0)
    pz = griglia(Q, m=ARGILLA, a=0.35, s=0.4); M += pz.orienta((cen - pz.p[pz.f].mean(1)) * V(1, 1, 0)); fondo = Pezzo(np.vstack([[sx, 1.2, z + 0.05 - prof], Q[-1]]), np.array([(0, i, i + 1) for i in range(1, len(arco))] + [(0, len(arco), 1)]), m=ARGILLA, a=0.15, s=0.6).orienta(V(0, 0, 1)); M += fondo
    M += griglia(np.array([[(sx + u * w, 0.030, z + v) for v in (0.16, -prof)] for u in (-1, 1)], float), m=TAVOLA, a=0.95, k=0.6).orienta(V(0, 1, 0))
    for k in range(6):
        M += asse((0.225, 0.02, prof / 2 + 0.16), seme + k, a=0.45).posa((sx - 1.15 + 0.46 * k, 0.05, z - prof / 2 + 0.14))
    if cucina:
        M += [giara(0.42, seme + 3, False).posa((sx - 0.72, 0.07, z - 0.95)), tornito([(0.10, 0.0), (0.20, 0.10), (0.22, 0.24), (0.17, 0.30), (0.15, 0.29), (0.0, 0.25)], 11, seme, CARBONE, 0.15).posa((sx + 0.35, 0.42, z - 0.98)), corda([(sx + 0.35, 0.72, z - 0.98), (sx + 0.35, 2.3, z - 1.0)], 0.012, seme, 4, 0.6)]
        M += [tornito([(0.0, 0.10), (0.10, 0.09), (0.16, 0.04), (0.17, 0.0)], 9, seme, LUCE, 0.35).posa((sx + 0.35, 0.10, z - 0.98)), asse((0.55, 0.02, 0.11), seme + 8, a=0.5).posa((sx - 0.55, 1.42, z - 1.06)), giara(0.20, seme + 4, False, a=0.6).posa((sx - 0.80, 1.44, z - 1.05)), giara(0.24, seme + 5, False, a=0.1).posa((sx - 0.50, 1.44, z - 1.05)), uovo(0.07, seme).posa((sx - 0.25, 1.44, z - 1.05))]
    M.lume((sx + 0.10, 1.75, z - 0.55), 4.2, 2.0, 0.12); M.lume((sx + 0.35, 0.35, z - 0.70), 2.0, 0.8, 0.06); M.lume((sx, 1.30, z + 0.35), 3.6, 0.85, 0.3)
    # la stuoia arrotolata, con le sue corde, e la tendina
    M += tronco([(sx - larga * 0.80, alta - 0.13, z + 0.20), (sx, alta - 0.16, z + 0.21), (sx + larga * 0.80, alta - 0.13, z + 0.20)], [0.115, 0.125, 0.115], seme + 2, 10, 0.3, 0.02, ("taglio", "taglio"), 0.0, PAGLIA).copia(a=0.15)
    for l in (-0.55, 0.5):
        g = np.linspace(0, 2 * np.pi, 9); M += corda([(sx + l * larga, alta - 0.15 + 0.137 * np.cos(q), z + 0.205 + 0.137 * np.sin(q)) for q in g], 0.012, seme, 4, 0.1).copia(m=STOFFA, a=0.0); M += corda([(sx + l * larga, alta - 0.02, z + 0.2), (sx + l * larga * 0.95, alta + 0.22, z + 0.10)], 0.012, seme, 4, 0.3).copia(m=STOFFA, a=0.0); M += corda([(sx + l * larga, alta - 0.28, z + 0.24), (sx + l * larga + 0.01, alta - 0.52, z + 0.26)], 0.012, seme, 4, 0.12).copia(m=STOFFA, a=0.0)
    for (sf, yf, rf) in finestre:
        finestra(G, sf, yf, rf, seme + int(sf * 7), 0.06, (2, 2), 1.0, M)
    for k, (sf, yf, l, h, p) in enumerate(fessure):
        fessura(G, sf, yf, l, h, seme * 11 + k, p, 0.05, M)
    M.conta("aperture"); M += P.argilla(); M.conta("argilla"); M += P.legni(); M.conta("tronchi"); return z


def _fessure(P, quante, seme, y0=0.5, y1=2.65):
    """Dove filtra la luce: fra un tronco e l'altro, lontano dalle aperture e fra loro."""
    rng = np.random.default_rng(seme + 21); r = []
    for _ in range(quante * 40):
        s, y = rng.uniform(0, P.G.L), rng.uniform(y0, y1)
        if P.vuoto(s, y, 0.42) or any(abs((s - a + P.G.L / 2) % P.G.L - P.G.L / 2) < 0.9 and abs(y - b) < 0.45 for a, b, *_ in r):
            continue
        v = min((abs(np.interp(s, ss, yy) - y) - np.interp(s, ss, rr) if ss[0] <= s <= ss[-1] else 9.0) for ss, yy, oo, rr in P.linee)
        if v > 0.005:
            r.append((s, y, rng.uniform(0.35, 0.72), rng.uniform(0.050, 0.095), rng.uniform(-0.12, 0.12)))
        if len(r) == quante:
            break
    return r


def _tetto(M, A, seme, capo=True, con_coda=True, fumo=(-1.45, 1.15), sinistra={}, destra={}, col_petto=True, A2=None, orlo2=None, da2=None):
    """`capo`: il fregio col collo a S, solo per le case che contano; `con_coda`: la coda a ventaglio; `fumo`: dove sta il comignolo (x, z), o None."""
    cs = (-fumo[1], abs(fumo[0])) if fumo else None; M.conta("casa"); A2 = A2 or A; o1, o2 = sinistra.get("orlo", ORLO), orlo2 or ORLO; es, bs = ala(A, -1, seme + 1, **{"camino": cs if fumo and fumo[0] < 0 else None, **sinistra}); ed, bd = ala(A2, 1, seme + 2, **{"camino": cs if fumo and fumo[0] > 0 else None, "orlo": o2, **destra}); M += es + ed; M.conta("ali")
    M += colmo(A, seme, 2.9 if capo else 3.55) + assito(A, -1, 4.1 * A.R / 5.8, seme, o1) + assito(A2, 1, da2 or 4.1 * A2.R / 5.8, seme + 1, o2) + braccio(A, -1, seme, fino=5.55 * A.R / 5.8) + braccio(A2, 1, seme + 5, fino=5.55 * A2.R / 5.8) + [sottotetto(A, -1, o1), sottotetto(A2, 1, o2)]
    if con_coda:
        M += coda(seme + 4)
    if fumo:
        piede = V(fumo[0], float(A.alto(np.array([fumo[1]]), np.array([abs(fumo[0])]))[0]), fumo[1]); M += camino(piede, seme); M.comignolo = piede + V(0, 1.32, 0)
    M.conta("colmo, assito, coda")
    if col_petto:
        M += petto(seme, A)[0]; M.conta("petto")
    if capo:
        M += testa(seme).posa((0, 5.42, 3.02))
    else:
        M += chiave(A, seme)
    M.conta("testa"); return bs, bd


def _timpano(M, A, z, seme):
    """Il timpano di dietro: assi in piedi, una finestrella."""
    rng = np.random.default_rng(seme + 31); x = -4.1
    while x < 4.1:
        w = rng.uniform(0.16, 0.24); alto = float(A.alto(np.array([z]), np.array([abs(x + w)]))[0]) - 0.10
        if alto > 2.95:
            M += asse((w - 0.008, (alto - 2.6) / 2, 0.025), seme + int(x * 10), a=0.55 + 0.3 * rng.random(), tratti=max(2, int((alto - 2.6) / 0.6))).posa((x + w, 2.6 + (alto - 2.6) / 2, z + rng.uniform(-0.012, 0.012)))
        x += 2 * w


def _legno_bruno(M):
    """Il legno delle case è quello bruno, riparato dal tetto: il grigio dello shader (numero a caso alto) resta alle mura e alla porta."""
    for x in M.pezzi:
        x.s = np.where((x.m == LEGNO), x.s * 0.42, x.s)


def _retro(M, x, z, seme, lato=1, alto=2.32):
    """Il dietro di una casa, dove non passa nessuno: il lume della legnaia appeso alla gronda, i ciocchi contro il muro, una giara per la pioggia. Senza, di notte il muro sotto le penne era una macchia nera."""
    q = V(x, alto, z - 0.66); lume_appeso(q, seme, 0.15, 0.42, M, 1.0); M.lume(q + V(0, -0.40, -0.55), 5.4, 1.15, 0.2); M.lume(q + V(2.1 * lato, -0.45, -0.35), 4.0, 0.70, 0.2); M.lume(q + V(-1.7 * lato, -0.45, -0.35), 3.6, 0.55, 0.2)
    N = Mucchio(); catasta(N, (0, 0, 0), 1.45, 0.62, seme, 0.085, 0.34); M += [k.posa((x + (0.95 if lato > 0 else -0.95) + 0.72, 0, z - 0.42), (0, 180, 0)) for k in N.pezzi]; M += giara(0.66, seme + 1, False, a=0.4).posa((x - 1.05 * lato, 0, z - 0.52), (0, 70, 0))


def casa_a():
    """La covata grande: tanti figli. I panni di tutte le misure stesi davanti, le scarpe in fila sulla soglia dalla più grande alla più piccola, le giare dell'acqua, il gatto sulla finestra."""
    M = Mucchio(); G = Giro(4.28, 2.72, 1.30); A = Ali(); sx = 0.30; vani = [(G.davanti(sx), 1.22, 1.10, 1.14), (G.davanti(-2.42), 1.62, 0.66, 0.66), (G.davanti(2.68), 1.66, 0.62, 0.62), (G.capi[3] - 1.4, 1.66, 0.64, 0.64), (G.L - G.capi[3] + 1.4, 1.66, 0.64, 0.64)]
    P = Parete(G, 2.98, 3, vani); z = _guscio(M, G, P, (sx, 1.10, 2.36), [(v[0], v[1], v[2] - 0.05) for v in vani[1:]], _fessure(P, 15, 3), 3); M += P.rametti(40, 2.45, 3.0, su=0.2); M += P.rametti(22, 0.3, 2.4, (0.25, 0.6)); _tetto(M, A, 3, False, True, (-1.45, -1.15)); _timpano(M, A, -2.95, 3)
    M += soglia(sx, z + 0.52, 3)
    # i panni
    a, b = V(-4.52, 2.42, 3.36), V(-1.05, 2.36, 3.42); M += tronco([(-4.55, 0, 3.38), (-4.56, 1.2, 3.36), (-4.50, 2.62, 3.36)], [0.05, 0.045, 0.035], 41, 7, 0.5, 0.08, ("taglio", "taglio"), 0.2); t = np.linspace(0, 1, 9); M += corda([a + (b - a) * q - V(0, 0.16 * np.sin(np.pi * q), 0) for q in t], 0.008, 42, 4, 0.5)
    for k, (q, l, h, col, tipo) in enumerate(((0.10, 0.52, 0.72, 0.5, "veste"), (0.29, 0.44, 0.58, 0.25, "veste"), (0.45, 0.34, 0.44, 0.75, "veste"), (0.58, 0.27, 0.34, 0.0, "veste"), (0.69, 0.10, 0.24, 0.5, "calza"), (0.755, 0.09, 0.21, 0.25, "calza"), (0.88, 0.44, 0.40, 1.0, "telo"))):
        c = a + (b - a) * q - V(0, 0.16 * np.sin(np.pi * q) + 0.005, 0); M += panno(l, h, 50 + k, col, tipo).posa(c, (0, 0, 0))
    # le scarpe: due grandi, e poi sempre più piccole
    for k, m in enumerate((0.145, 0.130, 0.110, 0.095, 0.080, 0.066)):
        x = sx + 1.18 + 0.0 * k; r = 0.26 * k
        for l in (-1, 1):
            M += scarpa(60 + k * 2 + l, m, (0.0, 0.25, 0.75, 1.0, 0.25, 0.0)[k]).posa((sx + 1.26 + r, 0.0, z + 0.62 + 0.03 * ((k * 7) % 3)) + V(l * m * 0.52, 0, 0.0), (0, 180 + ((k * 37) % 17) - 8 + l * 5, 0))
    # le giare, la panca col gatto, la cesta delle uova
    for (x, zz, h, s) in ((4.42, 2.55, 0.92, 70), (4.62, 1.92, 0.70, 71), (4.02, 3.02, 0.58, 72)):
        M += giara(h, s, s != 72, a=0.2 + 0.2 * (s % 3)).posa((x, 0, zz), (0, s * 40, 0))
    M += [asse((0.85, 0.035, 0.17), 74, a=0.35).posa((-2.75, 0.42, 3.24)), asse((0.05, 0.20, 0.15), 75, a=0.4).posa((-3.35, 0.20, 3.24)), asse((0.05, 0.20, 0.15), 76, a=0.4).posa((-2.12, 0.20, 3.24))]
    M += cesta(0.17, 0.16, 77, [uovo(0.045, 78 + i, 0.2 * i).posa((0.07 * np.sin(i * 2.1), 0.10, 0.07 * np.cos(i * 2.1)), (20 * i, 0, 30)) for i in range(5)]).posa((-2.35, 0.455, 3.24)); x, zz, nx, nz = G(np.array([G.davanti(2.68)])); M += asse((0.52, 0.026, 0.15), 79, a=0.4).posa((2.68, 0.96, float(zz[0]) + 0.24)); M += gatto("ciambella", 80, 0.25).posa((2.95, 0.985, float(zz[0]) + 0.26), (0, 30, 0))
    q = V(sx - 1.48, 2.36, z + 0.66); lume_appeso(q, 81, 0.16, 0.42, M); annota("lumi", "fenice_casa_a", q + V(0.35, -0.10, 0.55)); annota("fumo", "fenice_casa_a", M.comignolo); _retro(M, -0.9, -2.86, 910)
    M.conta("cose"); _legno_bruno(M); return M.finisci(0.085, parla="casa_a")



def pila_di_tegole(quante, seme, l=0.62, w=0.42, a=(0.1, 1.0)):
    """Tegole a penna una sull'altra, posate a terra o su un'asse: la prima a filo, le altre appena storte."""
    rng = np.random.default_rng(seme + 71); es = []
    for k in range(quante):
        es.append(penna(l, w, seme * 9 + k, 5, 0.040, 0.16, 0.40, 0.70, (0.5, 1.0), 0.03, 0.022, 0.0 if k == quante - 1 else 0.55, COCCIO, a, 0, 0, False, 1).copia(s=rng.uniform(0, 0.8)).posa((rng.uniform(-0.025, 0.025), 0.06 + 0.046 * k, -l / 2 + rng.uniform(-0.02, 0.02)), (0, rng.uniform(-5, 5), 0)))
    return unisci(es)


def carrucola(dove, giu, seme=0, r=0.115):
    """La ruota di legno con la sua corda, che pende fino a `giu` (altezza): un capo porta il carico, l'altro sta annodato più in basso."""
    d = V(*dove); g = np.linspace(-np.pi / 2, np.pi / 2, 7); es = [tornito([(0.0, -0.035), (r, -0.035), (r * 0.82, 0.0), (r, 0.035), (0.0, 0.035)], 11, seme, TAVOLA, 0.6, 0.0).posa(d, (0, 0, 90)), asse((0.012, 0.13, 0.03), seme, m=FERRO, a=0.3).posa(d + V(0.055, 0.07, 0)), asse((0.012, 0.13, 0.03), seme + 1, m=FERRO, a=0.3).posa(d + V(-0.055, 0.07, 0))]
    es.append(corda(np.vstack([[d + V(0, giu - d[1], -r)], [d + V(0, r * np.cos(q), r * np.sin(q)) for q in g], [d + V(0.03, -1.4, r + 0.02)], [d + V(0.05, -1.9, r + 0.05)]]), 0.013, seme, 5, 0.5)); return unisci(es)


def casa_b():
    """La casa del tegolaio: l'ultimo fuoco s'è preso mezzo tetto, e lui lo sta rifacendo. L'ala di sinistra è quella di prima, annerita e sbeccata; a destra le penne sono nuove, in fila, e davanti
    mancano ancora: si vedono i listelli. Sotto il colmo, al posto del petto, la soffitta dove dorme, col ballatoio pieno di tegole ad asciugare; la carrucola che le tira su, la scala, le pile."""
    M = Mucchio(); G = Giro(4.22, 2.62, 1.20); A = Ali(colmo=5.95, sella=0.25, canto=0.62); sx = -0.55; vani = [(G.davanti(sx), 1.22, 1.10, 1.14), (G.davanti(2.35), 1.66, 0.82, 0.82), (G.davanti(-2.98), 1.72, 0.52, 0.52), (G.capi[3] - 1.4, 1.66, 0.64, 0.64)]
    P = Parete(G, 2.98, 8, vani, 1.55, 6, 0.240, 0.160); z = _guscio(M, G, P, (sx, 1.10, 2.36), [(v[0], v[1], v[2] - 0.05) for v in vani[1:]], _fessure(P, 11, 8), 8); M += P.rametti(26, 0.4, 3.0, (0.25, 0.7), su=0.2)
    leggere_ = [(1.00, 0.62, 0.500, 0.70, 6, (0.44, 1.0), 0.03, 0.12), (0.735, 0.42, 0.480, 0.67, 5, (0.30, 0.90), 0.06, 0.14), (0.535, 0.26, 0.440, 0.61, 4, (0.16, 0.46), 0.08, 0.14), (0.370, 0.10, 0.400, 0.55, 4, (0.04, 0.28), 0.09, 0.13), (0.215, -0.02, 0.360, 0.50, 4, (0.0, 0.14), 0.09, 0.12)]
    fatte = (0.34, 0.27, 0.19, 0.10, -1.0); _tetto(M, A, 8, False, False, (-1.45, -1.15), dict(eta=(0.30, 0.86), vecchie=0.42, manca=0.09, rotte=0.20, file=leggere_), dict(eta=(0.0, 0.40), vecchie=0.0, manca=0.0, rotte=0.0, vento=0.25, file=leggere_, salta=lambda i, x: x < fatte[i]), False)
    # dove le penne nuove non ci sono ancora: le assi, i listelli, e quelle già portate su
    S = A(1); rng = np.random.default_rng(81)
    for k, u in enumerate(np.arange(-3.50, -0.55, 0.302)):
        v = np.linspace(0.75, 5.30 + rng.uniform(-0.22, 0.18), 7); M += segui(asse((0.142, 0.018, 1.0), 790 + k, a=0.05 + 0.75 * rng.random() ** 1.5, tratti=6).posa((0, 0, 1.0)), S(np.full(7, u) + rng.uniform(-0.012, 0.012), v) + V(0, 0.018, 0), (0.4, 1, 0)).copia(s=rng.random())
    for k, v in enumerate((1.75, 2.35, 2.95, 3.55, 4.15, 4.70)):
        corto = 0.35 * (k % 3); u0, u1 = -3.62, -0.9 - corto; um = (u0 + u1) / 2; a_, b_ = S(np.array([u0]), np.array([v]))[0], S(np.array([u1]), np.array([v]))[0]; M += asse((0.055, 0.022, np.linalg.norm(b_ - a_) / 2), 800 + k, a=0.10).posa((a_ + b_) / 2 + V(0.02, 0.058, 0), verso(b_ - a_, (0.35, 1, 0)))
    M += [posa_su(pila_di_tegole(5, 810), S, -2.45, 2.55, 6, 0.10, 0.0), posa_su(pila_di_tegole(3, 811), S, -1.75, 3.15, -14, 0.10, 0.0)]; M.conta("listelli")
    # la soffitta: assi in piedi, la finestra tonda, il ballatoio
    zt = 2.62; _timpano(M, A, zt, 8); _timpano(M, A, -2.80, 9); F = lambda s: (np.asarray(s, float) * 0, np.asarray(s, float) * 0 + zt + 0.02, np.asarray(s, float) * 0, np.asarray(s, float) * 0 + 1.0); finestra(F, 0.0, 4.02, 0.52, 86, 0.075, (2, 2), 1.0, M)
    for k, x in enumerate((-2.35, -1.2, 0.0, 1.2, 2.35)):
        M += tronco([(x, 2.90, 2.2), (x, 2.90, 3.1), (x + 0.02, 2.92, 3.86)], [0.10, 0.095, 0.085], 820 + k, 7, 0.6, 0.06, ("niente", "taglio"), 0.3)
    for k in range(5):
        M += asse((2.62, 0.022, 0.105), 830 + k, a=0.35).posa((0.02 * (k % 2), 3.03, 2.80 + 0.222 * k), (0, 0.4 * (k % 3 - 1), 0))
    for k, x in enumerate((-2.5, -1.25, 1.6, 2.55)):
        M += tronco([(x, 2.9, 3.72), (x + 0.02, 3.4, 3.74), (x, 3.92, 3.70)], [0.055, 0.050, 0.045], 840 + k, 6, 0.6, 0.06, ("taglio", "taglio"), 0.35)
    M += [tronco([(-2.62, 3.80, 3.73), (-1.9, 3.74, 3.75), (-1.12, 3.79, 3.73)], [0.042] * 3, 845, 6, 0.5, 0.06, ("taglio", "taglio"), 0.3), tronco([(1.48, 3.79, 3.73), (2.1, 3.74, 3.75), (2.68, 3.81, 3.72)], [0.042] * 3, 846, 6, 0.5, 0.06, ("taglio", "taglio"), 0.3)]
    rng = np.random.default_rng(88)
    for k, x in enumerate((-2.28, -1.92, -1.55, 1.82, 2.20)):                                                                              # ad asciugare, appoggiate alla ringhiera, ancora di terra cruda e già smaltate
        M += penna(0.70, 0.40, 850 + k, 6, 0.042, 0.18, 0.42, 0.70, (0.4, 1.0), 0.02, 0.022, 0.0, COCCIO if k % 2 else ARGILLA, (0.1, 1.0) if k % 2 else (0.75, 0.6), 0, 0, True, 1).copia(s=rng.uniform(0, 0.6)).posa((x, 3.06, 3.44), (-66, rng.uniform(-8, 8), 0))
    M += pila_di_tegole(7, 856).posa((-2.05, 3.05, 3.02), (0, 80, 0)); M += giara(0.34, 857, False, a=0.3).posa((1.95, 3.05, 2.98)); M.conta("soffitta")
    # la carrucola, con la cesta di tegole a mezz'aria
    M += [tronco([(1.02, 4.72, 2.3), (1.02, 4.74, 3.4), (1.03, 4.76, 4.30)], [0.10, 0.095, 0.08], 860, 7, 0.6, 0.06, ("niente", "taglio"), 0.25), tronco([(1.02, 4.05, 2.62), (1.02, 4.40, 3.20), (1.02, 4.70, 3.62)], [0.06] * 3, 861, 6, 0.6, 0.05, ("niente", "niente"), 0.25)]
    M += carrucola((1.03, 4.50, 4.16), 2.42, 862); q = V(1.03, 1.86, 4.045); M += cesta(0.27, 0.26, 863, [pila_di_tegole(4, 864, 0.42, 0.30).posa((0.0, 0.10, 0.0), (68, 0, 0)), pila_di_tegole(3, 865, 0.40, 0.30).posa((0.06, 0.10, -0.10), (74, 25, 0))]).posa(q)
    for g in range(3):
        w = 2 * np.pi * g / 3 + 0.4; M += corda([q + V(0.25 * np.sin(w), 0.24, 0.25 * np.cos(w)), q + V(0, 0.58, 0)], 0.009, 866 + g, 4, 0.5)
    # davanti: la scala appoggiata al braccio dell'ala, le pile, il cavalletto con l'asse e il martello, il secchio della calce
    a, b = V(4.78, 0, 3.30), V(3.30, 4.02, 3.98); l = float(np.linalg.norm(b - a)); M += scala(l + 0.55, 0.46, 870).posa(a, verso(np.cross(V(1, 0, 0.3), b - a), b - a)); M += pila_di_tegole(9, 871).posa((3.62, 0, 3.12), (0, 24, 0)); M += pila_di_tegole(6, 872).posa((2.98, 0, 3.16), (0, -16, 0)); M += pila_di_tegole(4, 873).posa((3.32, 0.0, 3.52 - 0.3), (0, 90, 0))
    for x in (-3.85, -2.75):
        for l_ in (-1, 1):
            M += tronco([(x, 0.0, 3.16 + 0.22 * l_), (x, 0.62, 3.16 + 0.03 * l_)], [0.032, 0.030], 880 + int(x * 10) + l_, 6, 0.6, 0.05, ("taglio", "taglio"), 0.1)
    M += asse((0.86, 0.028, 0.17), 884, a=0.30).posa((-3.30, 0.66, 3.16), (0, 2, 0)); M += penna(0.70, 0.42, 885, 6, 0.042, 0.18, 0.42, 0.70, (0.4, 1.0), 0.02, 0.022, 0.0, ARGILLA, (0.75, 0.6), 0, 0, True, 1).posa((-3.42, 0.73, 3.16 - 0.02), (0, 84, 0))
    M += [asse((0.10, 0.030, 0.035), 886, m=FERRO, a=0.3).posa((-2.92, 0.735, 3.20), (0, 25, 0)), tronco([(-2.92, 0.735, 3.20), (-2.80, 0.725, 3.38)], [0.013, 0.015], 887, 5, 0.3, 0.0, ("niente", "taglio"), 0.0, TAVOLA)]
    M += tornito([(0.0, 0.02), (0.135, 0.0), (0.165, 0.26), (0.150, 0.26), (0.138, 0.19), (0.0, 0.19)], 11, 888, TAVOLA, [0.5, 0.5, 0.4, 0.4, 0.1, 0.0], 0.01).posa((-2.12, 0, 3.22)); M += corda([(-2.12 + 0.155 * np.cos(g), 0.25 + 0.17 * np.sin(g), 3.22) for g in np.linspace(0, np.pi, 8)], 0.008, 889, 4, 0.4)
    M += soglia(sx, z + 0.52, 8); q = V(sx + 1.55, 2.32, z + 0.66); lume_appeso(q, 890, 0.16, 0.40, M); annota("lumi", "fenice_casa_b", q + V(-0.35, -0.10, 0.55)); annota("fumo", "fenice_casa_b", M.comignolo); _retro(M, 1.0, -2.76, 920, -1); M.conta("cose"); _legno_bruno(M); return M.finisci(0.085, parla="casa_b")


def pane(seme, r=0.13, tipo=0):
    """Una pagnotta appena sfornata: 0 tonda col taglio in croce, 1 lunga coi tagli di traverso, 2 una ciambella. Crosta dorata, tagli chiari."""
    if tipo == 2:
        g = np.linspace(0, 2 * np.pi, 9); return tronco(np.stack([r * 0.72 * np.sin(g), 0 * g + r * 0.34, r * 0.72 * np.cos(g)], 1), [r * 0.36] * 9, seme, 6, r * 0.6, 0.05, ("niente", "niente"), 0.0, UOVO, tondo=True).copia(a=0.76)
    p = tornito([(0.0, 0.0), (r * 0.86, 0.0), (r, r * 0.26), (r * 0.80, r * 0.62), (r * 0.42, r * 0.80), (0.0, r * 0.84)], 9, seme, UOVO, 0.74, 0.03, schiaccia=(1.0, 1.0 if tipo == 0 else 1.75)); es = [p]
    for k in range(2 if tipo == 0 else 3):
        if tipo == 0:
            q = asse((r * 0.62, 0.004, 0.012), seme + k, 0.002, 0.0, UOVO, 0.69).posa((0, r * 0.835, 0), (0, 45 + 90 * k, 0))
        else:
            q = asse((r * 0.46, 0.004, 0.012), seme + k, 0.002, 0.0, UOVO, 0.69).posa((0, r * (0.80 if k == 1 else 0.70), r * 0.62 * (k - 1)), (18 * (k - 1), 24, 0))
        es.append(q)
    return unisci(es)


def pulcino(seme=0):
    """Il comignolo del fornaio: un pulcino di terracotta accovacciato nel suo nido sul tetto, col becco spalancato. Il fumo esce di lì."""
    def f(p):
        x, y, z = p.T; q = np.stack([np.abs(x), y, z], 1); d = fondi(ellissoide(p, (0, 0.24, -0.04), (0.38, 0.34, 0.42)), catena(p, [(0, 0.42, 0.08), (0, 0.74, 0.10)], [0.25, 0.225], 0.05), 0.12); d = fondi(d, ellissoide(p, (0, 0.86, 0.11), (0.255, 0.235, 0.250)), 0.07)
        d = fondi(d, catena(q, [(0.30, 0.34, 0.06), (0.36, 0.22, -0.14), (0.30, 0.16, -0.34)], [0.10, 0.09, 0.03], 0.03), 0.04); d = fondi(d, catena(p, [(0, 0.30, -0.36), (0, 0.42, -0.58)], [0.13, 0.05], 0.03), 0.06)
        for (gy, gz, l) in ((1.20, -0.02, 0.10), (1.17, -0.09, 0.085), (1.21, 0.07, 0.08)):                                         # il ciuffo
            d = fondi(d, capsula(p, V(0.0, 1.05, gz), V(0.0, gy + l * 0.4, gz - 0.07), 0.035, 0.010), 0.03)
        su = capsula(p, V(0, 0.93, 0.27), V(0, 1.17, 0.52), 0.125, 0.030); giu = capsula(p, V(0, 0.80, 0.28), V(0, 0.73, 0.55), 0.115, 0.030); becco = np.minimum(su, giu); bocca = capsula(p, V(0, 0.90, 0.16), V(0, 0.97, 0.62), 0.105, 0.150)
        a = np.full(len(p), 0.22); m = np.full(len(p), ARGILLA); d = fondi(d, becco, 0.02); a = np.where(becco < 0.012, 0.62, a); d = togli(d, bocca, 0.012); nero = np.clip(1 - (bocca - 0.0) / 0.10, 0, 1); m = np.where(bocca < 0.022, CARBONE, m); a = np.where(m == CARBONE, 0.0, np.maximum(a, 0.95 * nero))
        occ = ellissoide(q, (0.190, 0.955, 0.225), (0.034, 0.042, 0.034)); d = togli(d, occ, 0.004); m = np.where(occ < 0.006, CARBONE, m); a = np.where(occ < 0.006, 0.0, a)
        return d, {"m": m, "a": a}
    es = [scolpito(f, (-0.52, -0.14, -0.72), (0.52, 1.36, 0.66), 0.024, 2000, luce=(0.03, 0.08, 0.2), seme=seme)]; rng = np.random.default_rng(seme + 7)
    for k in range(13):
        g = np.linspace(0, rng.uniform(1.6, 3.2), 7) + rng.uniform(0, 6.28); h = k / 12; r = 0.44 + 0.05 * np.sin(np.pi * h) + 0.02 * rng.normal(); es.append(tronco(np.stack([r * np.sin(g), -0.14 + 0.36 * h + 0.03 * np.sin(g * 2 + k), r * np.cos(g) * 1.12], 1), [0.040 * rng.uniform(0.7, 1.2)] * 7, seme * 9 + k, 5, 0.26, 0.10, ("punta", "punta" if k % 2 else "rotto"), 0.35))
    return unisci(es)


def forno(M, c, seme, r=1.28, alto=1.92):
    """Il forno del pane: una cupola d'argilla come un uovo mezzo sepolto, sul suo zoccolo di pietre, la bocca ad arco verso +z con la brace viva in fondo, tre pani dentro."""
    c = V(*c); rng = np.random.default_rng(seme)
    for k in range(13):                                                                                                                      # lo zoccolo
        g = 2 * np.pi * k / 13; w = 2 * np.pi * (r + 0.08) / 13 / 2 * 0.97
        for j in range(2):
            gg = g + (np.pi / 13 if j else 0); h = 0.29; M += pietra([(-w, -0.20), (w, -0.20), (w * 1.06, 0.16), (-w * 1.06, 0.16)], h, 0.035, seme + k + 20 * j, a=rng.uniform(0.1, 0.7), giu=0.02, semplice=True).posa(c + V((r - 0.04) * np.sin(gg), 0.0 + 0.30 * j, (r - 0.04) * np.cos(gg)), (0, np.degrees(gg), 0))
    def f(p):
        x, y, z = (p - c).T; q = np.stack([x, y - 0.58, z], 1); d = ellissoide(q, (0, 0, 0), (r, alto - 0.58, r)); d = np.maximum(d, 0.56 - y); d = d + 0.05 * (rumore(p, 2.2, seme + 3) - 0.5) + 0.018 * (rumore(p, 7.0, seme + 4) - 0.5)
        bz = np.hypot(x / 0.42, np.maximum(y - 0.80, 0) / 0.44) - 1.0; arco = np.maximum(bz * 0.42, 0.62 - y); labbro = np.maximum(np.maximum(bz * 0.42 - 0.15, 0.56 - y), np.abs(z - r * 0.90) - 0.20); d = fondi(d, labbro, 0.05); buca = np.maximum(arco, -z + 0.1); dentro = ellissoide(q, (0, 0.04, -0.05), (r * 0.80, alto - 0.86, r * 0.78)); dentro = np.maximum(dentro, 0.62 - y); vuoto_ = np.minimum(buca, dentro); d = togli(d, vuoto_, 0.03)
        fumo = np.clip(1 - (np.hypot(x / 0.75, (y - 1.10) / 0.72) - 0.5) * 1.6, 0, 1) * (z > 0.3); m = np.where((vuoto_ < 0.02) & (z < r * 0.62), CARBONE, ARGILLA); a = np.where(m == CARBONE, 0.25 + 0.75 * np.clip(1.0 - (y - 0.62) / 0.35, 0, 1), np.clip(0.12 + 0.9 * fumo + 0.35 * np.clip((y - alto + 0.35) / 0.35, 0, 1), 0, 1)); return d, {"m": m, "a": a}
    M += scolpito(f, tuple(c + V(-r - 0.12, 0.50, -r - 0.12)), tuple(c + V(r + 0.12, alto + 0.12, r + 0.30)), 0.045, 3000, luce=(0.04, 0.10, 0.25), seme=seme)
    for k in range(9):                                                                                                                       # la brace, coi ciocchi
        g, q = rng.uniform(0, 6.28), 0.62 * np.sqrt(rng.random()); M += tornito([(0.0, 0.0), (0.13, 0.0), (0.10, 0.08), (0.0, 0.11)], 6, seme + k, LUCE, rng.uniform(0.15, 0.7), 0.15).posa(c + V(q * np.sin(g), 0.62, q * np.cos(g) - 0.20), (0, 40 * k, 0))
    M += [tronco([c + V(-0.4, 0.70, -0.3), c + V(0.35, 0.74, 0.05)], [0.07, 0.06], seme + 40, 6, 0.3, 0.1, ("taglio", "taglio"), 1.0), tronco([c + V(0.45, 0.70, -0.45), c + V(-0.1, 0.80, 0.0)], [0.06, 0.06], seme + 41, 6, 0.3, 0.1, ("taglio", "taglio"), 1.0)]
    M += pietra([(-0.52, -0.16), (0.52, -0.16), (0.46, 0.22), (-0.46, 0.22)], 0.07, 0.02, seme + 45, a=0.4, giu=0.0).posa(c + V(0, 0.56, r * 0.98)); M += [pane(seme + 50, 0.13).posa(c + V(-0.18, 0.635, r * 0.98 + 0.02)), pane(seme + 51, 0.12).posa(c + V(0.14, 0.635, r * 0.98 + 0.04), (0, 30, 0))]
    M.lume(c + V(0, 0.95, 0.35), 3.0, 2.2, 0.15); M.lume(c + V(0, 1.02, r + 0.42), 4.4, 1.7, 0.25); M.lume(c + V(0, 0.70, r + 0.75), 3.0, 0.8, 0.2)


def catasta(M, da, lungo, alta, seme, r=0.075, profonda=0.42):
    """La legna spaccata, in fila contro un muro: `da` è il piede di sinistra, va verso +x; le teste guardano +z."""
    rng = np.random.default_rng(seme); y = r
    fila = 0
    while y < alta:
        x = r * (1 + fila % 2)
        while x < lungo - r:
            q = r * rng.uniform(0.72, 1.12); M += tronco([V(*da) + V(x, y + rng.uniform(-0.01, 0.01), rng.uniform(-0.04, 0.03)), V(*da) + V(x, y, -profonda)], [q, q], seme * 50 + int(rng.integers(9999)), 6, 0.6, 0.12, ("taglio", "niente"), 0.0); x += r * 1.98
        y += r * 1.72; fila += 1


def casa_c():
    """La casa del fornaio: una chioccia. L'ala di sinistra è corta; quella di destra si allunga e copre il forno, come fa lei coi pulcini. Sopra il forno il comignolo è un pulcino col becco
    aperto, e fuma. Fuori: la tavola coi pani a raffreddare, i sacchi, la pala, la legna; il gatto dorme sulla cupola, dove è caldo."""
    M = Mucchio(); G = Giro(3.02, 2.58, 1.15); A = Ali(colmo=5.35, gronda=2.62, R=4.85, sella=0.30, canto=0.38); A2 = Ali(colmo=5.35, gronda=2.72, R=7.05, sella=0.30, canto=0.30, spalla=0.42); sx = -0.72; vani = [(G.davanti(sx), 1.22, 1.06, 1.12), (G.davanti(1.42), 1.60, 0.62, 0.62), (G.L - G.capi[3] + 1.3, 1.64, 0.62, 0.62)]
    P = Parete(G, 2.95, 14, vani, 1.45, 6, 0.235, 0.160); z = _guscio(M, G, P, (sx, 1.06, 2.32), [(v[0], v[1], v[2] - 0.05) for v in vani[1:]], _fessure(P, 7, 14), 14); M += P.rametti(24, 0.4, 3.0, (0.25, 0.65), su=0.2)
    orlo = lambda k: [(u, v * k) for u, v in ORLO]; leggere_ = [(1.00, 0.62, 0.500, 0.70, 6, (0.44, 1.0), 0.03, 0.12), (0.735, 0.42, 0.480, 0.67, 5, (0.30, 0.90), 0.06, 0.14), (0.535, 0.26, 0.440, 0.61, 4, (0.16, 0.46), 0.08, 0.14), (0.370, 0.10, 0.400, 0.55, 4, (0.04, 0.28), 0.09, 0.13), (0.215, -0.02, 0.360, 0.50, 4, (0.0, 0.14), 0.09, 0.12)]
    lunghe = [(1.00, 0.70, 0.500, 0.72, 6, (0.46, 1.0), 0.03, 0.12), (0.800, 0.52, 0.480, 0.68, 5, (0.32, 0.92), 0.06, 0.14), (0.620, 0.36, 0.460, 0.64, 4, (0.20, 0.56), 0.08, 0.14), (0.455, 0.20, 0.430, 0.60, 4, (0.10, 0.40), 0.09, 0.14), (0.300, 0.06, 0.400, 0.55, 4, (0.04, 0.24), 0.09, 0.13), (0.165, -0.02, 0.360, 0.50, 4, (0.0, 0.14), 0.09, 0.12)]
    _tetto(M, A, 14, False, True, None, dict(orlo=orlo(A.R / 5.8), file=leggere_, vento=0.8), dict(file=lunghe, camino=(-0.5, 4.75), vento=0.8), True, A2, orlo(A2.R / 5.8), 2.75); _timpano(M, A, -2.75, 14)
    fo = V(4.55, 0, 0.70); forno(M, fo, 140); M.conta("forno"); xc, zc = 4.72, 0.10; yc = float(A2.alto(np.array([zc]), np.array([xc]))[0]); M += pulcino(141).posa((xc, yc + 0.05, zc), (0, 12, 0)); M += tornito([(0.16, 1.7), (0.15, yc - 0.1)], 9, 142, ARGILLA, 0.8).posa((xc, 0, zc)); M.conta("pulcino")
    for k, zz in enumerate((2.35, -1.75)):                                                                                                    # i tronchi forcuti che reggono l'ala lunga
        x = 6.02; y = float(A2.alto(np.array([zz]), np.array([x]))[0]) - 0.16; M += tronco([(x + 0.05, -0.15, zz), (x, 1.1, zz + 0.04), (x - 0.02, y - 0.55, zz)], [0.155, 0.135, 0.130], 150 + k * 5, 8, 0.45, 0.12, ("niente", "niente"), 0.35)
        for l in (-1, 1):
            M += tronco([(x - 0.02, y - 0.62, zz), (x, y - 0.25, zz + 0.22 * l), (x + 0.02, y + 0.02, zz + 0.40 * l)], [0.115, 0.085, 0.070], 151 + k * 5 + l, 6, 0.35, 0.10, ("niente", "niente"), 0.35)
    M += tronco([(6.0, float(A2.alto(np.array([0.3]), np.array([6.0]))[0]) - 0.17, 3.0), (6.0, float(A2.alto(np.array([0.3]), np.array([6.0]))[0]) - 0.19, 0.3), (6.0, float(A2.alto(np.array([0.3]), np.array([6.0]))[0]) - 0.16, -2.7)], [0.10] * 3, 160, 7, 0.6, 0.08, ("taglio", "taglio"), 0.3)
    catasta(M, (3.25, 0, -1.05), 2.6, 1.15, 161, 0.115); M += gatto("ciambella", 162, 0.5).posa(fo + V(0.10, 1.88, -0.18), (4, 70, 0), 1.25); M.conta("legna")
    # la tavola coi pani, la pala, i sacchi di farina
    T = V(4.55, 0, 2.95 - 0.02)
    for lx in (-0.72, 0.72):
        for lz in (-0.16, 0.16):
            M += tronco([(T[0] + lx, 0, T[2] + lz * 1.3), (T[0] + lx * 0.96, 0.76, T[2] + lz)], [0.036, 0.032], 165 + int(lx * 10 + lz * 100), 6, 0.6, 0.05, ("taglio", "taglio"), 0.1, TAVOLA)
    M += [asse((0.88, 0.026, 0.125), 170, a=0.25).posa(T + V(0, 0.785, -0.13)), asse((0.88, 0.026, 0.125), 171, a=0.35).posa(T + V(0, 0.785, 0.13))]
    for k, (x, zz, r, tipo, g) in enumerate(((-0.70, -0.08, 0.135, 0, 10), (-0.42, 0.10, 0.125, 0, 50), (-0.12, -0.05, 0.095, 1, 78), (0.16, 0.10, 0.095, 1, 62), (0.44, -0.10, 0.130, 0, 25), (0.70, 0.09, 0.115, 2, 0), (-0.57, 0.02, 0.120, 0, 80))):
        M += pane(172 + k, r, tipo).posa(T + V(x, 0.812 + (0.10 if k == 6 else 0), zz), (0, g, 0))
    M += [sacco(180, 0.25, 0.52).posa((2.55, 0, 3.02), (0, 20, 0)), sacco(181, 0.23, 0.46).posa((3.02, 0, 3.14), (0, 100, 0)), sacco(182, 0.22, 0.44).posa((2.80, 0.40, 2.98), (12, 50, 62))]
    M += [tronco([(5.92, 0.03, 2.98), (5.60, 1.25, 2.66), (5.28, 2.36, 2.36)], [0.019, 0.018, 0.018], 183, 6, 0.6, 0.02, ("taglio", "niente"), 0.0, TAVOLA), asse((0.155, 0.014, 0.24), 184, a=0.25).posa((5.19, 2.62, 2.29), (-74, -52, 0))]
    M += cesta(0.24, 0.20, 185, [pane(186 + k, 0.085, k % 3).posa((0.10 * np.sin(k * 2.1), 0.13 + 0.03 * (k == 4), 0.10 * np.cos(k * 2.1)), (12, 40 * k, 0)) for k in range(5)]).posa((1.42 - 0.02, 0.98, z + 0.30)); M += [asse((0.62, 0.028, 0.17), 192, a=0.3).posa((1.42, 0.945, z + 0.30)), tronco([(1.0, 0.92, z + 0.36), (1.02, 0.62, z + 0.02)], [0.025, 0.025], 193, 5, 0.4, 0.0, ("taglio", "niente"), 0.3), tronco([(1.84, 0.92, z + 0.36), (1.82, 0.62, z + 0.02)], [0.025, 0.025], 194, 5, 0.4, 0.0, ("taglio", "niente"), 0.3)]
    M += [pane(195, 0.11, 0).posa((1.02, 0.975, z + 0.32)), pane(196, 0.09, 1).posa((1.80, 0.975, z + 0.32), (0, 70, 0)), giara(0.62, 197, True, a=0.4).posa((-2.72, 0, 2.70)), giara(0.44, 198, False, a=0.2).posa((-2.30, 0, 2.98))]
    M += soglia(sx, z + 0.52, 14); q = V(sx - 1.42, 2.30, z + 0.62); lume_appeso(q, 199, 0.16, 0.36, M); _retro(M, -0.6, -2.72, 930); M.conta("cose"); _legno_bruno(M)
    d = V(-1.15, 0, 0)                                                                                                                         # tutto fatto col colmo in mezzo: si sposta, così il forno sta dentro il posto della casa
    for x in M.pezzi:
        x.p = x.p + d
    M.lumi = [(a + d, *b) for a, *b in M.lumi]; annota("lumi", "fenice_casa_c", fo + d + V(0, 1.25, 1.95), q + d + V(0.35, -0.10, 0.55)); annota("fumo", "fenice_casa_c", V(xc, yc + 1.10, zc + 0.60) + d); return M.finisci(0.085, parla="casa_c")


# ------------------------------------------------------------------ la sala
def pilastro(M, x, z, alto, seme, su, r=0.20, segni=4):
    """Un pilastro di rami legati, su una pietra: in cima si apre in tre e regge l'ala (`su(x, z)`: quanto è alta lì). Un anello nero per ogni volta che il borgo è bruciato."""
    rng = np.random.default_rng(seme + 51); arso = [0.0]
    for k in range(segni):
        arso += [0.02, 0.95, 0.95, 0.05]
    M += pietra([(-0.36, -0.30), (0.34, -0.34), (0.38, 0.30), (-0.30, 0.36)], 0.24, 0.05, seme, a=0.3, passo=0.3).posa((x, 0, z), (0, seme * 37, 0))
    for k in range(3):
        g = 2 * np.pi * k / 3 + seme; q = np.linspace(0, 1, 6); rr = r * 0.52 * (1 + 0.25 * np.cos(2 * np.pi * q)); P = np.stack([x + rr * np.sin(g + 2.2 * q), 0.18 + (alto - 0.18) * q, z + rr * np.cos(g + 2.2 * q)], 1); M += tronco(P, np.linspace(r * 0.72, r * 0.58, 6) * rng.uniform(0.9, 1.1), seme * 9 + k, 8, 0.36, 0.10, ("niente", "niente"), arso)
    for k, (h, n) in enumerate(((0.55, 3), (alto - 0.18, 4))):                                                                            # le corde che li legano
        for j in range(n):
            g = np.linspace(0, 2 * np.pi, 11); M += corda(np.stack([x + (r * 1.22) * np.sin(g), h + 0.05 * j + 0.015 * np.sin(g), z + (r * 1.22) * np.cos(g)], 1), 0.026, seme + j, 5, 0.2)
    for k in range(4):
        g = 2 * np.pi * k / 4 + 0.6 + seme; l = rng.uniform(0.75, 1.05); fx, fz = x + l * np.sin(g), z + l * np.cos(g); y = su(fx, fz) - 0.12; M += tronco([(x + 0.06 * np.sin(g), alto - 0.25, z + 0.06 * np.cos(g)), (x + 0.42 * l * np.sin(g), alto + 0.42 * (y - alto), z + 0.42 * l * np.cos(g)), (fx, y, fz)], [r * 0.60, r * 0.46, r * 0.34], seme * 9 + 20 + k, 7, 0.34, 0.12, ("niente", "niente"), 0.12)


def tamburo(seme=0, r=0.62, l=0.46):
    """Il tamburo che chiama tutti quando comincia il fuoco: un ceppo scavato, la pelle tesa coi suoi chiodi, il segno di una mano rossa nel mezzo. Il mezzo nell'origine, la pelle verso +z."""
    es = [tornito([(r * 0.90, -l), (r * 1.10, -l * 0.35), (r * 1.10, l * 0.35), (r * 0.94, l)], 16, seme, LACCA, 0.0, 0.01).posa((0, 0, 0), (90, 0, 0)), tornito([(r * 0.95, 0.0), (r * 0.70, 0.02), (r * 0.30, 0.0), (0.0, -0.005)], 16, seme, STOFFA, 0.5, 0.0).posa((0, 0, l), (90, 0, 0)), tornito([(r * 0.86, 0.0), (0.0, 0.0)], 12, seme, TAVOLA, 0.8).posa((0, 0, -l + 0.03), (-90, 0, 0))]
    for k in range(12):
        g = 2 * np.pi * k / 12; es.append(tornito([(0.030, 0.0), (0.022, 0.020), (0.0, 0.028)], 5, k, ORO, 0.4, 0.0).posa((r * 0.985 * np.sin(g), r * 0.985 * np.cos(g), l * 0.82), verso((0, 0, 1), (np.sin(g), np.cos(g), 0))))
    es.append(pietra([(0.13 * np.sin(q), 0.12 * np.cos(q)) for q in np.linspace(0, 2 * np.pi, 8)[:-1]], 0.004, 0.002, seme, STOFFA, 0.0, 0.0, 0.0, semplice=True).posa((0, -0.02, l + 0.006), (90, 0, 0)))
    for k in range(5):
        g = np.radians(-52 + 24 * k + (28 if k == 4 else 0)); es.append(asse((0.021, 0.055, 0.003), seme + k, 0.002, 0.0, STOFFA, 0.0).posa((0.165 * np.sin(g), -0.02 + 0.165 * np.cos(g), l + 0.010), (0, 0, -np.degrees(g))))
    return unisci(es)


def sala():
    """La sala: qui il borgo si raduna dopo ogni incendio. Il tetto non cova, è un uccello con le ali aperte sopra tutti; lo reggono pilastri di rami con un anello nero per ogni fuoco. Sotto il
    portico il tamburo che dà l'allarme, il fuoco basso col paiolo, le panche; e alla parete, nei loro nidi, le uova dipinte: una per ogni bambino nato dall'ultima volta."""
    M = Mucchio(); A = Ali(colmo=5.75, gronda=3.42, R=6.0, sella=0.35, canto=1.05, spalla=0.30); zc = -1.52; G = Giro(4.25, 1.36, 0.85); vani = [(G.davanti(0.0), 1.24, 1.22, 1.24), (G.davanti(-2.75), 1.78, 0.52, 0.52), (G.davanti(2.75), 1.78, 0.52, 0.52), (G.capi[3] - 0.95, 1.7, 0.5, 0.5), (G.L - G.capi[3] + 0.95, 1.7, 0.5, 0.5)]
    P = Parete(G, 3.35, 24, vani, 1.50, 7, 0.225, 0.155); N = Mucchio(); _guscio(N, G, P, (0.0, 1.22, 2.48), [(v[0], v[1], v[2] - 0.05) for v in vani[1:]], _fessure(P, 7, 24, 0.5, 2.9), 24)
    for x in N.pezzi:
        x.p = x.p + V(0, 0.16, zc)
    M += N.pezzi; M.lumi += [(a + V(0, 0.16, zc), *b) for a, *b in N.lumi]; M.conta("stanza")
    # il tetto: le penne partono tutte dalle spalle e si aprono a ventaglio
    orlo = [(-4.35, 5.55), (-3.55, 6.25), (-2.3, 6.45), (-0.8, 6.35), (0.8, 6.05), (2.3, 5.55), (3.6, 4.70), (4.55, 3.55), (5.05, 2.30), (5.15, 1.05)]; spalla = [(-3.45, 0.42), (-3.0, 0.32), (-2.5, 0.26), (-1.9, 0.22), (-1.3, 0.18), (-0.6, 0.16), (0.2, 0.14), (1.0, 0.12), (1.9, 0.10), (2.8, 0.08)]
    file = [(1.00, 0.56, 0.560, 0.80, 7, (0.46, 1.0), 0.03, 0.14), (0.720, 0.36, 0.520, 0.72, 5, (0.30, 0.92), 0.07, 0.15), (0.500, 0.19, 0.450, 0.62, 5, (0.14, 0.48), 0.09, 0.14), (0.320, 0.03, 0.380, 0.52, 4, (0.02, 0.24), 0.10, 0.12)]
    for lato in (-1, 1):
        M += ala(A, lato, 24 + lato, orlo, spalla, (0.0, 0.84), 0.0, 0.06, file, 1.2, 0.05)[0]
    M.conta("ali"); M += colmo(A, 24, 2.9, -3.2) + assito(A, -1, 0.35, 24, orlo) + assito(A, 1, 0.35, 25, orlo) + [sottotetto(A, -1, orlo), sottotetto(A, 1, orlo)] + braccio(A, -1, 24, -3.80, 5.35) + braccio(A, 1, 29, -3.80, 5.35) + coda(24, 9, 3.4, 0.72, 62.0, 26.0, (0, 5.45, -3.0)); M.conta("colmo, coda")
    pt, _ = petto(24, A, (0, 4.55, 1.35), (2.70, 1.75, 2.35), 5); M += pt; annota("testa", "fenice_sala", (0, 5.60, 3.02)); M.conta("petto"); su = lambda x, z: float(A.alto(np.array([z]), np.array([abs(x)]))[0])
    for k, (x, z) in enumerate(((-4.05, 2.55), (-1.72, 2.62), (1.72, 2.62), (4.05, 2.55))):
        pilastro(M, x, z, 2.75 if abs(x) > 3 else 3.05, 240 + k, su, 0.215 if abs(x) > 3 else 0.20, 4)
    M.conta("pilastri")
    # il pavimento del portico, un gradino sopra la terra
    for k in range(9):
        M += asse((4.42, 0.035, 0.172), 250 + k, a=0.30 + 0.05 * (k % 4), tratti=5).posa((0.01 * (k % 3), 0.155, -0.28 + 0.352 * k), (0, 0.3 * ((k * 3) % 3 - 1), 0))
    M += [asse((4.45, 0.075, 0.05), 260, a=0.6, tratti=5).posa((0, 0.08, 2.76)), asse((0.05, 0.075, 1.62), 261, a=0.6).posa((-4.42, 0.08, 1.15)), asse((0.05, 0.075, 1.62), 262, a=0.6).posa((4.42, 0.08, 1.15))]
    # il fuoco basso, col paiolo
    for k in range(9):
        g = 2 * np.pi * k / 9; M += pietra([(-0.17, -0.11), (0.17, -0.12), (0.19, 0.10), (-0.18, 0.11)], 0.17, 0.035, 263 + k, a=0.4 + 0.05 * k, giu=0.0, semplice=True).posa((0.56 * np.sin(g), 0.19, 1.25 + 0.56 * np.cos(g)), (0, np.degrees(g), 0))
    M += tornito([(0.46, 0.0), (0.30, 0.06), (0.0, 0.10)], 11, 272, CARBONE, 0.9, 0.05).posa((0, 0.20, 1.25))
    for k in range(5):
        g = 2 * np.pi * k / 5; M += tronco([(0.34 * np.sin(g), 0.24, 1.25 + 0.34 * np.cos(g)), (0.04 * np.sin(g), 0.42, 1.25 + 0.04 * np.cos(g))], [0.050, 0.045], 273 + k, 6, 0.3, 0.1, ("taglio", "taglio"), 1.0)
    M += [tornito([(0.0, 0.02), (0.22, 0.02), (0.31, 0.16), (0.30, 0.32), (0.25, 0.38), (0.28, 0.41), (0.23, 0.40), (0.22, 0.32), (0.0, 0.30)], 14, 278, FERRO, 0.3, 0.01).posa((0, 0.62, 1.25)), tornito([(0.21, 0.0), (0.0, 0.01)], 10, 279, UOVO, 0.5).posa((0, 0.955, 1.25)), corda([(0, 1.12, 1.25), (0, 2.4, 1.25), (0, 4.9, 1.25)], 0.014, 279, 4, 0.8).copia(m=FERRO)]
    M += corda([(0.27 * np.cos(g), 1.0 + 0.17 * np.sin(g), 1.25) for g in np.linspace(0, np.pi, 9)], 0.012, 280, 4, 0.5).copia(m=FERRO); M.lume((0, 0.62, 1.25), 5.0, 1.5, 0.25); M.lume((0, 1.9, 1.6), 5.5, 1.1, 0.3)
    # le panche e i cuscini attorno, le ciotole
    for l in (-1, 1):
        M += [asse((0.17, 0.035, 0.92), 281 + l, a=0.35).posa((1.42 * l, 0.56, 1.25), (0, 4 * l, 0)), asse((0.14, 0.17, 0.045), 283 + l, a=0.5).posa((1.42 * l, 0.36, 0.62)), asse((0.14, 0.17, 0.045), 285 + l, a=0.5).posa((1.42 * l, 0.36, 1.90))]
        for k, z in enumerate((0.72, 1.38)):
            M += tornito([(0.0, 0.0), (0.16, 0.01), (0.185, 0.045), (0.14, 0.085), (0.0, 0.095)], 9, 290 + k, STOFFA, (0.0, 0.25, 0.75, 0.5)[(k + (l > 0) * 2) % 4], 0.03).posa((1.42 * l, 0.595, z))
        M += tornito([(0.05, 0.0), (0.085, 0.05), (0.078, 0.05), (0.0, 0.02)], 9, 295 + l, ARGILLA, 0.6, 0.01).posa((1.42 * l, 0.597, 1.76 + 0.05 * l))
    # il tamburo sulla sua forca, a sinistra; le uova dipinte alla parete, a destra
    td = V(-3.02, 1.46, 1.55); M += tamburo(300).posa(td, (0, 24, 0))
    for l in (-1, 1):
        o = td + ruota((0, 24, 0)) @ V(0.72 * l, 0, 0); M += tronco([(o[0], 0.18, o[2]), (o[0] + 0.03 * l, 1.2, o[2]), (o[0], 2.45, o[2])], [0.085, 0.078, 0.065], 302 + l, 7, 0.5, 0.10, ("niente", "rotto"), 0.35)
    M += [tronco([td + V(-0.95, 0.74, 0.40), td + V(0, 0.80, 0.0), td + V(0.95, 0.74, -0.40)], [0.070, 0.066, 0.062], 305, 7, 0.4, 0.08, ("taglio", "taglio"), 0.3), corda([td + V(-0.26, 0.78, 0.12), td + V(-0.30, 0.55, 0.12)], 0.02, 306), corda([td + V(0.26, 0.78, -0.12), td + V(0.30, 0.55, -0.12)], 0.02, 307), tronco([td + V(0.80, -1.26, 0.42), td + V(0.62, -0.30, 0.44)], [0.022, 0.022], 308, 6, 0.5, 0.0, ("niente", "niente"), 0.0, TAVOLA), tornito([(0.0, -0.09), (0.075, 0.0), (0.0, 0.09)], 8, 309, STOFFA, 0.0).posa(td + V(0.615, -0.24, 0.44))]
    zp = zc + 1.36 + 0.14; rng = np.random.default_rng(31)
    for j in range(2):
        y = 1.02 + 0.0 * j - 0.40 * j; M += tronco([(1.72, y, zp + 0.15), (2.8, y - 0.02, zp + 0.17), (3.86, y + 0.01, zp + 0.14)], [0.045] * 3, 310 + j, 6, 0.4, 0.08, ("taglio", "taglio"), 0.3)
        for k in range(6):
            x = 1.90 + 0.36 * k; g = np.linspace(0, 2 * np.pi, 9); M += tronco(np.stack([x + 0.092 * np.sin(g), y + 0.07 + 0.008 * np.sin(3 * g), zp + 0.16 + 0.092 * np.cos(g)], 1), [0.030] * 9, 314 + j * 8 + k, 4, 0.10, 0.1, ("niente", "niente"), 0.2, PAGLIA)
            if (j, k) != (1, 4):                                                                                                               # un nido è vuoto: aspetta
                e = uovo(0.088, 330 + j * 8 + k, 0.0); fa = (e.p[:, 1] > 0.088 * 1.0) & (e.p[:, 1] < 0.088 * 1.75); col = (0.0, 0.25, 0.75, 1.0, 0.5)[(j * 3 + k) % 5]; M += e.copia(m=STOFFA, a=np.where(fa, col, 0.5)).posa((x, y + 0.055, zp + 0.16), (rng.uniform(-12, 12), 40 * k, rng.uniform(-10, 10)))
    for x, y, z, l in ((-2.55, 2.88, 2.75, 0.62), (2.55, 2.88, 2.75, 0.62)):
        lume_appeso((x, y - 0.1, z), int(340 + x), 0.20, su(x, z) - y - 0.35, M, 1.2)
    annota("lumi", "fenice_sala", (0, 2.1, 1.7)); annota("fumo", "fenice_sala", (0, 1.2, 1.25)); _retro(M, 1.3, -3.02, 940, -1, 2.62); M.conta("cose"); _legno_bruno(M); return M.finisci(0.095, parla="sala")


# ------------------------------------------------------------------ la fucina
def _fodera(G, s0, s1, alto, seme=0, a=0.55, passo=0.45):
    """La faccia di dentro di una parete, per chi sta sempre aperto davanti: da s0 a s1 lungo il giro (metri), con le sue costole di tronchi."""
    s = np.linspace(s0, s1, max(6, int((s1 - s0) / passo))); y = np.linspace(-0.05, alto, 6); X, Y = np.meshgrid(s, y, indexing="ij"); x, z, nx, nz = G(X.ravel()); w = np.stack([x, Y.ravel(), z], 1); P = w + np.stack([nx, 0 * nx, nz], 1) * (-0.10 + 0.09 * (rumore(w, 1.6, seme + 5) - 0.5))[:, None]
    fumo = np.clip(a + 0.45 * liscio(1.2, 3.0, Y.ravel()) + 0.3 * (rumore(w, 0.8, seme) - 0.5), 0, 1); p = Pezzo(P, borgo._facce(len(s), len(y)), np.stack([X.ravel(), Y.ravel()], 1), m=ARGILLA, a=fumo, s=0.4); n = -np.stack([nx, 0 * nx, nz], 1); es = [p.orienta(n[p.f].mean(1))]
    for k, q in enumerate(np.arange(s0 + 0.5, s1 - 0.3, 1.25)):
        yy = np.linspace(-0.1, alto + 0.05, 5); es.append(tronco(G.punto(np.full(5, q) + 0.10 * np.sin(yy * 1.7 + k), yy, -0.15), [0.10, 0.095, 0.09, 0.085, 0.08], seme * 30 + k, 6, 0.7, 0.10, ("niente", "niente"), 0.65))
    return es


def mantice(seme=0):
    """Il mantice è un'ala: le penne di legno laccato salgono e scendono, sotto c'è la pelle a soffietto. Il becco di ferro sta nell'origine e guarda +z; l'ala si apre all'indietro."""
    L = 1.65; t = np.linspace(0, 1, 9); w = np.where(t < 0.62, 0.10 + 0.42 * liscio(0.0, 0.62, t), 0.52 * np.sqrt(np.clip(1 - ((t - 0.62) / 0.385) ** 2, 0.0, 1))); X = np.concatenate([-w, w[::-1]]); Q = np.concatenate([t, t[::-1]]); es = []; h = 0.05 + 0.66 * Q; giri = []
    for j in range(9):                                                                                                                          # il soffietto: quattro pieghe
        g = 0.94 + (0.09 if j % 2 else 0.0); giri.append(np.stack([X * g, 0.05 + h * j / 8, -0.08 - L * (0.5 + (Q - 0.5) * g)], 1))
    P = np.stack(giri, 0); p = borgo._griglia(np.concatenate([P, P[:, :1]], 1), np.stack([np.repeat(np.linspace(0, 3.6, 19)[None], 9, 0), np.repeat(np.linspace(0, 0.8, 9)[:, None], 19, 1)], -1), m=STOFFA, a=0.0, k=np.repeat(np.where(np.arange(9) % 2, 1.0, 0.30)[:, None], 19, 1), b=np.repeat(np.where(np.arange(9) % 2, 0.7, 0.0)[:, None], 19, 1), s=0.3); c = V(0, 0.3, -0.08 - L * 0.55); es.append(p.orienta(lambda m: (m - c) * V(1, 0, 1)))
    con = np.stack([X * 1.06, -0.08 - L * Q * 1.02], 1)[[0, 2, 4, 5, 6, 7, 8, 10, 11, 12, 13, 15, 17]]; es.append(pietra(con, 0.05, 0.015, seme, TAVOLA, 0.5, 0.0, 0.0, 0.0, semplice=True))
    for k, g in enumerate((-20, 20, -10, 10, 0)):                                                                                                # l'ala di sopra
        es.append(penna(1.78 - 0.10 * abs(g) / 10, 0.44, seme + k, 7, 0.040, 0.16, 0.34, 0.40, (0, 1), 0.03, 0.030, 0.0, LACCA, (0.0, 0.0), 0.05, 0.0, True, 2, 0.3, 0.2, 0.0, 1).copia(s=(0.13 + 0.21 * k) % 1).posa((0, 0.03 + 0.018 * k, 0), (0, 180 + g, 0)).posa((0, 0.11, -0.04), (0, 0, 0)).piega(lambda x: x + np.stack([0 * x[:, 0], np.clip(-x[:, 2], 0, 3) * 0.415, 0 * x[:, 0]], 1)))
    es += [tornito([(0.10, -0.12), (0.075, 0.0), (0.050, 0.35), (0.040, 0.62), (0.0, 0.62)], 9, seme, FERRO, 0.45, 0.0).posa((0, 0.12, -0.10), (90, 0, 0)), tornito([(0.12, -0.03), (0.125, 0.0), (0.12, 0.03)], 9, seme, ORO, 0.5, 0.0).posa((0, 0.12, -0.06), (90, 0, 0))]
    for l in (-1, 1):                                                                                                                            # il cavalletto
        for zz in (-0.45, -1.35):
            es.append(tronco([(0.30 * l, -0.82, zz + 0.05), (0.26 * l, 0.0, zz)], [0.052, 0.045], seme + int(10 * zz) + l, 6, 0.5, 0.06, ("niente", "niente"), 0.4))
        es.append(tronco([(0.27 * l, -0.05, -0.25), (0.28 * l, -0.06, -1.55)], [0.045, 0.045], seme + 20 + l, 6, 0.6, 0.04, ("taglio", "taglio"), 0.3))
    return unisci(es)


def focolare(M, c, seme, su):
    """Il fuoco della fucina: un nido di mattoni con la brace dentro, tre artigli di ferro che reggono la cappa, e un camino grosso che buca il tetto."""
    c = V(*c); rng = np.random.default_rng(seme); R = 0.92
    for j in range(4):
        n = 13; w = np.pi * (R + 0.10 - 0.02 * j) / n * 0.96
        for k in range(n):
            g = 2 * np.pi * (k + 0.5 * (j % 2)) / n; M += pietra([(-w, -0.13), (w, -0.13), (w * 1.10, 0.11), (-w * 1.10, 0.11)], 0.215, 0.026, seme + j * 20 + k, ARGILLA, float(np.clip(0.45 + 0.14 * j + rng.uniform(-0.2, 0.2), 0, 1)), 0.0, 0.0, semplice=True).posa(c + V((R - 0.015 * j) * np.sin(g), 0.225 * j, (R - 0.015 * j) * np.cos(g)), (0, np.degrees(g), 0))
    for k in range(9):                                                                                                                          # l'orlo: i rami che non bruciano più
        g = np.linspace(0, rng.uniform(1.8, 3.6), 9) + rng.uniform(0, 6.28); h = k / 8; r = R + 0.06 + 0.10 * np.sin(np.pi * h) + rng.uniform(-0.03, 0.03); M += tronco(np.stack([c[0] + r * np.sin(g), c[1] + 0.86 + 0.24 * h + 0.03 * np.sin(g * 2 + k), c[2] + r * np.cos(g)], 1), [0.060 * rng.uniform(0.75, 1.2)] * 9, seme * 9 + k, 5, 0.34, 0.09, ("punta", "rotto" if k % 2 else "punta"), 1.0)
    M += tornito([(0.86, 0.90), (0.60, 0.99), (0.30, 1.06), (0.0, 1.08)], 13, seme, CARBONE, 1.0, 0.05).posa(c)
    for k in range(13):
        g, q = rng.uniform(0, 6.28), 0.66 * np.sqrt(rng.random()); M += tornito([(0.0, 0.0), (0.11, 0.0), (0.085, 0.075), (0.0, 0.10)], 6, seme + k, LUCE, rng.uniform(0.10, 0.62), 0.18).posa(c + V(q * np.sin(g), 1.075 - 0.20 * q * q, q * np.cos(g)), (0, 40 * k, 0))
    for k, (g, l) in enumerate(((22, 1.05), (-16, 0.95))):                                                                                       # due ferri a scaldare, con la punta già chiara
        d = V(np.sin(np.radians(g)), 0.10, np.cos(np.radians(g))); M += [tronco([c + V(0, 1.10, 0) + d * 0.20, c + V(0, 1.10, 0) + d * 0.52], [0.026, 0.028], seme + 40 + k, 5, 0.3, 0.0, ("punta", "niente"), 0.0, LUCE).copia(a=0.75), tronco([c + V(0, 1.10, 0) + d * 0.50, c + V(0, 1.10, 0) + d * (0.50 + l)], [0.028, 0.024], seme + 42 + k, 5, 0.6, 0.0, ("niente", "taglio"), 0.0, FERRO).copia(a=0.4)]
    alto = su + 2.35; pr = [(0.80, 2.10), (1.06, 2.06), (1.10, 2.16), (0.98, 2.42), (0.70, 2.92), (0.54, 3.30), (0.50, su), (0.46, alto - 0.35), (0.55, alto - 0.12), (0.56, alto), (0.40, alto - 0.02), (0.36, alto - 0.5), (0.0, alto - 0.6)]
    storto = lambda p: p + np.stack([0.13 * liscio(2.4, 4.6, p[:, 1]) * np.sin((p[:, 1] - 2.4) * 1.5), 0 * p[:, 0], 0.09 * liscio(2.4, 5.0, p[:, 1])], 1)                       # il camino è venuto su a occhio
    M += tornito(pr, 15, seme, ARGILLA, [0.95, 0.8, 0.6, 0.4, 0.35, 0.4, 0.45, 0.85, 1.0, 1.0, 1.0, 1.0, 1.0], 0.035, onda=lambda g, y: 0.035 * np.sin(g * 3 + y * 2.1) + 0.02 * np.sin(g * 7 - y * 5)).piega(storto).posa(c)
    for (g0, g1, y0, file) in ((0.2, 2.7, su + 0.55, 5), (-2.6, -0.7, su + 1.15, 4), (-0.9, 0.9, 2.55, 3)):                                              # dove l'intonaco è caduto si vedono i mattoni
        for j in range(file):
            y = y0 + 0.185 * j; r = float(np.interp(y, [q[1] for q in pr[2:9]], [q[0] for q in pr[2:9]])) + 0.030; n = int((g1 - g0) * r / 0.30); st = 0.25 * abs(j - file / 2) / file
            for k in range(n):
                g = g0 + (g1 - g0) * (st + (1 - 2 * st) * (k + 0.5 * (j % 2)) / max(n - 1, 1)); M += pietra([(-0.135, -0.07), (0.135, -0.07), (0.145, 0.05), (-0.145, 0.05)], 0.165, 0.020, seme + 300 + j * 20 + k, ARGILLA, float(np.clip(0.75 + rng.uniform(-0.25, 0.2), 0, 1)), 0.0, 0.0, semplice=True).posa((r * np.sin(g), y, r * np.cos(g)), (0, np.degrees(g), 0)).piega(storto).posa(c)
    for k in range(3):                                                                                                                          # gli artigli
        g = 2 * np.pi * k / 3 + 1.05; d = V(np.sin(g), 0, np.cos(g)); M += tronco([c + d * 1.30 + V(0, -0.05, 0), c + d * 1.22 + V(0, 0.9, 0), c + d * 1.34 + V(0, 1.6, 0), c + d * 1.16 + V(0, 2.14, 0), c + d * 0.86 + V(0, 2.52, 0)], [0.085, 0.060, 0.066, 0.058, 0.020], seme + 60 + k, 7, 0.30, 0.0, ("niente", "punta"), 0.0, FERRO, tondo=False).copia(a=0.35)
    for k in range(11):                                                                                                                         # il nido del camino, in cima e dove esce dal tetto
        g = np.linspace(0, rng.uniform(2.0, 3.6), 8) + rng.uniform(0, 6.28); h = (k % 6) / 5; y = (alto - 0.60 + 0.34 * h) if k < 6 else (su - 0.10 + 0.36 * h); r = 0.63 + 0.08 * np.sin(np.pi * h) + (0.04 if k > 5 else 0.0); M += tronco(storto(np.stack([r * np.sin(g), y + 0.05 * np.sin(2 * g + k), r * np.cos(g)], 1)) + c, [0.058 * rng.uniform(0.75, 1.3)] * 8, seme * 9 + 70 + k, 5, 0.32, 0.10, ("punta", "rotto" if k % 3 == 0 else "punta"), 1.0)
    return alto


def incudine(seme=0):
    """L'incudine sul suo ceppo, col martello appoggiato."""
    es = [tronco([(0, -0.05, 0), (0.01, 0.56, 0)], [0.30, 0.27], seme, 9, 0.4, 0.05, ("niente", "taglio"), 0.25), asse((0.12, 0.045, 0.13), seme + 1, 0.02, 0.0, FERRO, 0.5).posa((0, 0.60, 0)), asse((0.075, 0.07, 0.085), seme + 2, 0.02, 0.0, FERRO, 0.5).posa((0, 0.70, 0)), asse((0.24, 0.058, 0.095), seme + 3, 0.015, 0.0, FERRO, 0.10).posa((-0.02, 0.815, 0))]
    es += [tornito([(0.078, 0.0), (0.060, 0.12), (0.030, 0.24), (0.0, 0.31)], 8, seme, FERRO, 0.10, 0.0).posa((0.21, 0.825, 0), (0, 0, -84)), tronco([(-0.16, 0.90, 0.02), (0.05, 0.905, 0.34)], [0.017, 0.019], seme + 4, 6, 0.4, 0.0, ("niente", "taglio"), 0.0, TAVOLA), asse((0.10, 0.040, 0.040), seme + 5, 0.010, 0.0, FERRO, 0.25).posa((-0.17, 0.915, 0.005), (0, -30, 0))]
    for k in (0.12, 0.44):
        g = np.linspace(0, 2 * np.pi, 11); es.append(tronco(np.stack([0.300 * np.sin(g), k + 0 * g, 0.300 * np.cos(g)], 1), [0.018] * 11, seme + 7, 4, 0.2, 0.0, ("niente", "niente"), 0.0, FERRO).copia(a=0.6))
    return unisci(es)


def spada_penna(l=1.15, seme=0, col=0.0):
    """Una spada fatta come una penna: la lama nell'origine con la punta verso +z, l'elsa dietro."""
    return unisci([penna(l, 0.135, seme, 7, 0.016, 0.06, 0.30, 0.62, (0, 1), 0.0, 0.014, 0.0, FERRO, (0.0, 0.0), 0, 0, True, 1), asse((0.105, 0.018, 0.030), seme, 0.008, 0.0, ORO, 0.35), tronco([(0, 0, -0.02), (0, 0, -0.27)], [0.021, 0.024], seme, 6, 0.2, 0.0, ("niente", "niente"), 0.0, STOFFA).copia(a=col), tornito([(0.0, 0.0), (0.034, 0.018), (0.030, 0.045), (0.0, 0.055)], 7, seme, ORO, 0.3, 0.0).posa((0, 0, -0.26), (-90, 0, 0))])


def secchia(seme=0, r=0.36, alta=0.62):
    """La vasca per temprare: doghe, due cerchi di ferro, l'acqua nera."""
    es = [tornito([(r * 0.92, 0.0), (r, alta * 0.5), (r * 1.02, alta), (r * 0.90, alta), (r * 0.88, alta * 0.84)], 14, seme, TAVOLA, 0.75, 0.0, onda=lambda g, y: 0.006 * np.sign(np.sin(g * 7))), tornito([(r * 0.90, 0.0), (0.0, 0.0)], 12, seme, FERRO, 0.0, 0.0).posa((0, alta * 0.85, 0))]; es[0].uv = es[0].uv + V(0, 10, 0)[:2]
    for y in (0.2, 0.8):
        es.append(tornito([(r * 1.005, -0.025), (r * 1.045, -0.02), (r * 1.045, 0.02), (r * 1.005, 0.025)], 14, seme, FERRO, 0.6, 0.0).posa((0, alta * y, 0)))
    return unisci(es)


def fucina():
    """La fucina: il nido con la bocca larga, dove il fuoco non si è mai spento. Un camino grosso ha annerito le penne attorno; il mantice è un'ala; le spade appese hanno la forma di una penna."""
    M = Mucchio(); G = Giro(3.62, 2.42, 1.15); A = Ali(colmo=5.25, gronda=2.98, R=5.15, sella=0.30, canto=0.55, spalla=0.30); k_ = A.R / 5.8; bocca = (G.davanti(0.0), 1.22, 2.62, 1.80); fi = [(G.capi[3] - 1.0, 1.62, 0.55, 0.55), (G.L - G.capi[3] + 1.0, 1.62, 0.55, 0.55)]
    P = Parete(G, 3.10, 31, [bocca] + fi, 1.50, 7, 0.225, 0.150, arso=0.55); M += P.argilla(a=0.25); M += P.legni(); M.conta("parete")
    for k, v in enumerate(fi):
        finestra(G, v[0], v[1], v[2] - 0.05, 310 + k, 0.06, (2, 2), 0.9, M)
    M += _fodera(G, G.capi[1] - 0.10, G.L - G.capi[1] + 0.10, 3.15, 31); M += corona((0, 1.22, 2.42 + 0.04), 2.70, 0.135, 311, 3, -26.0, (0, 0, 1), 0.68, 0.10, 4.0, 0.6); M += tronco([(-3.5, 3.05, 2.55), (0, 3.16, 2.66), (3.5, 3.05, 2.55)], [0.17, 0.155, 0.165], 313, 8, 0.6, 0.10, ("rotto", "taglio"), 0.5); M.conta("bocca")
    orlo = [(u, v * k_) for u, v in ORLO]; fo = V(1.62, 0, -0.62)
    M += ala(A, -1, 32, orlo, vento=0.9)[0] + ala(A, 1, 33, orlo, camino=(-fo[2], fo[0]), vento=0.9, vecchie=0.12)[0]; M.conta("ali")
    M += colmo(A, 31, 3.0, -3.4) + assito(A, -1, 0.35, 31, orlo) + assito(A, 1, 0.35, 32, orlo) + [sottotetto(A, -1, orlo), sottotetto(A, 1, orlo)] + braccio(A, -1, 31, fino=5.55 * k_) + braccio(A, 1, 36, fino=5.55 * k_) + coda(31, 6, 2.6, 0.60, 50.0, 32.0, (0, 5.0, -3.3)); _timpano(M, A, -2.95, 31); M.conta("colmo, coda")
    M += petto(31, A, (0, 3.62, 1.50), (3.85, 2.00, 2.10), 5)[0]; annota("testa", "fenice_fucina", (0, 5.06, 3.05)); M.conta("petto")
    su = float(A.alto(np.array([fo[2]]), np.array([fo[0]]))[0]); alto = focolare(M, fo, 320, su); M.conta("focolare")
    M += mantice(330).posa((fo[0] - 1.22, 0.92, fo[2] - 0.10), (0, 90, 0)); leva = V(-1.05, 2.55, -0.72)
    M += [tronco([(-1.62, -0.1, -1.30), (-1.60, 1.3, -1.28), (-1.58, 2.50, -1.25)], [0.085, 0.075, 0.07], 331, 7, 0.5, 0.10, ("niente", "niente"), 0.4), tronco([(-2.75, 2.10, -0.10), leva + V(-0.45, 0.02, -0.5), (0.05, 2.78, -1.05)], [0.038, 0.050, 0.042], 332, 6, 0.4, 0.06, ("taglio", "taglio"), 0.2), corda([(-0.75, 2.66, -1.16), (-0.90, 1.95, -0.78)], 0.016, 333, 5, 0.4), corda([(-2.70, 2.12, -0.12), (-2.72, 1.55, -0.10), (-2.70, 1.20, -0.10)], 0.018, 334, 5, 0.4), tronco([(-2.86, 1.18, -0.10), (-2.55, 1.18, -0.10)], [0.026, 0.026], 335, 6, 0.4, 0.0, ("taglio", "taglio"), 0.0, TAVOLA)]; M.conta("mantice")
    M += incudine(340).posa((-0.35, 0, 1.75), (0, 18, 0)); M += secchia(341).posa((0.72, 0, 1.62)); M += tornito([(0.55, 0.0), (0.42, 0.14), (0.20, 0.27), (0.0, 0.31)], 11, 342, CARBONE, 0.0, 0.10).posa((2.75, 0, 1.15)); M += [tornito([(0.0, 0.0), (0.09, 0.01), (0.07, 0.08), (0.0, 0.09)], 5, 343 + k, CARBONE, 0.0, 0.2).posa((2.75 + 0.55 * np.sin(k * 2.2), 0.02, 1.15 + 0.5 * np.cos(k * 2.2)), (0, 50 * k, 0)) for k in range(5)]
    # la parete degli attrezzi, a sinistra: martelli e tenaglie su un ramo; sotto, i ferri nella cesta
    for k, z in enumerate((1.35, 0.85, 0.35)):
        o = V(-3.32, 1.98, z); M += [tronco([o, o - V(0, 0.62 - 0.08 * k, 0)], [0.018, 0.021], 350 + k, 5, 0.6, 0.0, ("taglio", "taglio"), 0.0, TAVOLA)]; M += asse((0.045, 0.045, 0.13 - 0.025 * k), 353 + k, 0.012, 0.0, FERRO, 0.35).posa(o - V(0, 0.02, 0))
    M += tronco([(-3.30, 2.10, 1.70), (-3.38, 2.12, 0.6), (-3.36, 2.09, -0.45)], [0.045, 0.045, 0.042], 356, 6, 0.6, 0.08, ("taglio", "taglio"), 0.4); M += cesta(0.23, 0.34, 357).posa((-3.02, 0, 0.35)); M += [tronco([(-3.02 + 0.06 * np.sin(k * 2.0), 0.06, 0.35 + 0.06 * np.cos(k * 2.0)), (-3.02 + 0.19 * np.sin(k * 2.0 + 0.4), 0.92 + 0.12 * (k % 3), 0.35 + 0.19 * np.cos(k * 2.0 + 0.4))], [0.017, 0.017], 358 + k, 4, 0.9, 0.0, ("niente", "taglio"), 0.0, FERRO).copia(a=0.5) for k in range(6)]; M.conta("attrezzi")
    # le spade a penna, appese in fila sotto la gronda di sinistra, e l'insegna: una penna e un martello
    for k, x in enumerate((-2.62, -2.30, -1.98, -1.66)):
        y = 2.86 - 0.05 * k; M += [spada_penna(1.02 + 0.08 * (k % 2), 370 + k, (0.0, 1.0, 0.75, 0.25)[k]).posa((x, y - 0.42, 2.78), (90, 4 * (k % 3) - 4, 0)), corda([(x, y - 0.14, 2.78), (x, y + 0.16, 2.72)], 0.010, 374 + k, 4, 0.3)]
    q = V(3.05, 2.50, 3.30); M += [tronco([(2.95, 2.98, 2.45), (3.03, 2.96, 3.0), (3.06, 2.90, 3.62)], [0.055, 0.050, 0.040], 380, 6, 0.4, 0.05, ("niente", "taglio"), 0.0, FERRO).copia(a=0.4), corda([(3.04, 2.92, 3.12), q + V(0, 0.02, -0.16)], 0.012, 381, 4, 0.2), corda([(3.05, 2.91, 3.48), q + V(0, 0.02, 0.16)], 0.012, 382, 4, 0.2)]
    M += [tornito([(0.0, 0.025), (0.30, 0.022), (0.345, 0.0), (0.30, -0.022), (0.0, -0.025)], 15, 383, TAVOLA, 0.9, 0.02).posa(q - V(0, 0.32, 0), (0, 0, 90)), penna(0.56, 0.17, 384, 6, 0.018, 0.12, 0.4, 0.45, (0, 1), 0.0, 0.014, 0, ORO, (0.3, 0.2), 0, 0, True, 1).posa((0, 0, 0), (-90, 0, 0)).posa((0, -0.28, 0.0), (0, 0, 38)).posa(q + V(0.045, -0.32, 0), (0, 90, 0)), penna(0.56, 0.17, 385, 6, 0.018, 0.12, 0.4, 0.45, (0, 1), 0.0, 0.014, 0, ORO, (0.3, 0.2), 0, 0, True, 1).posa((0, 0, 0), (-90, 0, 0)).posa((0, -0.28, 0.0), (0, 0, 38)).posa(q + V(-0.045, -0.32, 0), (0, -90, 0))]
    for l in (-1, 1):
        M += [asse((0.010, 0.020, 0.235), 386, 0.004, 0.0, TAVOLA, 0.2).posa(q + V(0.050 * l, -0.33, 0), (45, 0, 0)), asse((0.018, 0.050, 0.095), 387, 0.008, 0.0, FERRO, 0.1).posa(q + V(0.056 * l, -0.33 + 0.165, 0.165), (45, 0, 0))]
    lume_appeso((-3.10, 2.48, 3.05), 390, 0.18, 0.42, M, 1.0); M.conta("insegna")
    for d, r, fo_ in (((0, 1.55, 0.25), 6.0, 2.6), ((0, 1.35, 1.35), 6.5, 2.2), ((-1.6, 1.7, 1.2), 5.0, 0.9), ((-0.6, 1.4, 3.6), 6.0, 0.9), ((0.0, 2.6, 1.3), 5.0, 0.9)):
        M.lume(fo + V(*d), r, fo_, 0.2)
    annota("lumi", "fenice_fucina", (0.75, 1.75, 1.10)); annota("fumo", "fenice_fucina", (fo[0], alto + 0.1, fo[2])); _retro(M, -1.2, -2.58, 950); _legno_bruno(M); return M.finisci(0.095, parla="fucina")


# ------------------------------------------------------------------ i banchi: due ali tese, una di cuoio e una di tela
def ala_tesa(osso, seme, a, quante=10, gradi=(-5.0, 27.0), lungo=(1.95, 2.25), largo=0.80, cade=0.40):
    """Una tenda che è un'ala: penne di cuoio (o di tela) cucite in fila lungo un ramo curvo, `osso`. Le ultime, verso la punta, si aprono a ventaglio come le dita. `a`: quale stoffa.
    Ognuna ha la sua stecca sotto e la legatura in vista; pendono in avanti (+z) di `cade` metri. Sopra l'osso due file di copritrici corte, una in avanti e una verso chi vende."""
    rng = np.random.default_rng(seme); es = [tronco(osso, [0.085, 0.080, 0.070, 0.055, 0.038][:len(osso)], seme, 8, 0.35, 0.10, ("taglio", "punta"), 0.35)]; C = Tubo(np.asarray(osso, float), [1.0] * len(osso), 8).p
    def lembo(u, g, l, w, su, giu, s, righe, stecca):
        o, tg = _su_curva(C, u); d = V(np.sin(g), 0, np.cos(g)); P = [o + V(0, su, 0) - d * 0.16, o + V(0, su + 0.06, 0) + d * 0.10, o + V(0, su + 0.01, 0) + d * l * 0.45, o + V(0, su - giu * 0.45, 0) + d * l * 0.78, o + V(0, su - giu, 0) + d * l]
        es.append(segui(penna(l, w * rng.uniform(0.94, 1.06), s, righe, 0.014, 0.16, 0.34, 0.66, (0, 1), 0.05, 0.016, 0.0, STOFFA, (a, a), 0.0, 0.0, True, 2, 0.45, 0.25, 0.0, 1 if stecca else 0), P, (0, 1, 0)).copia(s=(0.13 + 0.29 * s) % 1))
        if stecca and not borgo.leggera():
            es.append(tronco([p - V(0, 0.030, 0) for p in P[1:]], [0.020, 0.019, 0.015, 0.008], s + 7, 4, 0.75, 0.0, ("niente", "punta"), 0.0, TAVOLA).copia(a=0.45)); n = np.cross(tg, V(0, 1, 0)); n /= np.linalg.norm(n); b = np.cross(n, tg)
            for j in (-1, 1):                                                                                                                      # la penna è legata all'osso
                c = o + tg * 0.05 * j; es.append(tronco(np.stack([c + n * 0.100 * np.sin(x) + b * (0.100 * np.cos(x) + 0.03) for x in np.linspace(0, 2 * np.pi, 6)]), [0.013] * 6, s + 9 + j, 3, 0.3, 0.0, ("niente", "niente"), 0.0, PAGLIA).copia(a=0.2))
    for k in range(quante):
        u = k / (quante - 1); lembo(0.04 + 0.93 * u, np.radians(gradi[0] + (gradi[1] - gradi[0]) * u ** 1.6 + rng.uniform(-2, 2)), (lungo[0] + (lungo[1] - lungo[0]) * u) * rng.uniform(0.96, 1.04), largo, 0.050 + 0.020 * (k % 2), cade, seme * 20 + k, 8, True)
    for k in range(quante - 1):
        u = (k + 0.5) / (quante - 1); g = np.radians(gradi[0] + (gradi[1] - gradi[0]) * u ** 1.6); lembo(0.04 + 0.93 * u, g, rng.uniform(0.86, 1.0), largo * 0.86, 0.125, 0.10, seme * 20 + 30 + k, 5, False); lembo(0.04 + 0.93 * u, g + np.pi, rng.uniform(0.72, 0.86), largo * 0.90, 0.105 + 0.015 * (k % 2), 0.24, seme * 20 + 50 + k, 5, False)
    return es


def forcella(x, z, alto, seme, r=0.085, apre=0.30, lato=1):
    """Un palo che era un ramo: in cima si biforca, e nella forca ci sta quello che regge."""
    return unisci([tronco([(x, -0.12, z), (x + 0.03 * lato, alto * 0.5, z + 0.02), (x, alto - 0.12, z)], [r * 1.15, r, r * 0.9], seme, 8, 0.42, 0.10, ("niente", "niente"), 0.25), tronco([(x, alto - 0.18, z), (x + 0.06 * lato, alto + 0.02, z + apre * 0.45), (x + 0.08 * lato, alto + apre * 0.85, z + apre * 0.62)], [r * 0.80, r * 0.66, r * 0.42], seme + 1, 6, 0.3, 0.08, ("niente", "taglio"), 0.2),
                   tronco([(x, alto - 0.18, z), (x - 0.04 * lato, alto + 0.02, z - apre * 0.42), (x - 0.02 * lato, alto + apre * 0.70, z - apre * 0.60)], [r * 0.76, r * 0.60, r * 0.40], seme + 2, 6, 0.3, 0.08, ("niente", "rotto"), 0.3)])


def bancone(M, seme, L=3.55, y=0.92):
    """Il banco: tre assi vecchie su un graticcio di rami intrecciati attorno ai paletti, come la sponda di un nido."""
    rng = np.random.default_rng(seme)
    for k in range(3):
        M += asse((L / 2 + rng.uniform(-0.05, 0.08), 0.030, 0.142), seme + k, a=0.25 + 0.15 * k).posa((rng.uniform(-0.04, 0.04), y + 0.004 * k, 0.12 + 0.295 * k), (0, rng.uniform(-0.6, 0.6), 0))
    pali = np.linspace(-L / 2 + 0.12, L / 2 - 0.12, 7)
    for k, x in enumerate(pali):
        M += tronco([(x, -0.06, 0.60), (x + rng.uniform(-0.03, 0.03), y - 0.03, 0.60)], [0.046, 0.040], seme + 10 + k, 6, 0.5, 0.08, ("niente", "niente"), 0.5)
    for f in range(7):
        x = np.linspace(-L / 2 - rng.uniform(0.02, 0.16), L / 2 + rng.uniform(0.02, 0.16), 13); h = 0.09 + 0.114 * f; M += tronco(np.stack([x, h + 0.014 * np.sin(x * 3 + f * 2), 0.60 + 0.062 * np.cos((x - pali[0]) / (pali[1] - pali[0]) * np.pi + np.pi * (f % 2))], 1), [0.052 * rng.uniform(0.80, 1.15)] * 13, seme + 20 + f, 5, 0.32, 0.08, ("taglio", "taglio" if f % 2 else "rotto"), 0.9 if f == 4 else 0.0)
    for l in (-1, 1):                                                                                                                             # i fianchi e le gambe di dietro
        M += tronco([(l * (L / 2 - 0.12), -0.06, -0.02), (l * (L / 2 - 0.12), y - 0.03, -0.02)], [0.046, 0.042], seme + 30 + l, 6, 0.5, 0.08, ("niente", "niente"), 0.3)
        for f in range(3):
            M += tronco([(l * (L / 2 - 0.10), 0.20 + 0.25 * f, -0.12), (l * (L / 2 - 0.02), 0.22 + 0.25 * f, 0.28), (l * (L / 2 - 0.12), 0.20 + 0.25 * f, 0.68)], [0.036] * 3, seme + 40 + f + 3 * l, 5, 0.4, 0.08, ("taglio", "taglio"), 0.2)


def elmo(seme=0):
    """Un elmo di ferro con la cresta di tre penne e l'orlo di bronzo."""
    es = [tornito([(0.150, 0.0), (0.158, 0.05), (0.150, 0.11), (0.118, 0.175), (0.062, 0.215), (0.0, 0.226)], 12, seme, FERRO, 0.25, 0.0, schiaccia=(0.92, 1.10)), tornito([(0.158, 0.0), (0.176, 0.008), (0.172, 0.032), (0.156, 0.036)], 12, seme, ORO, 0.35, 0.0, schiaccia=(0.92, 1.10))]
    for k, g in enumerate((-9, 0, 9)):
        p = penna(0.34 - 0.03 * abs(k - 1), 0.075, seme + k, 6, 0.006, 0.12, 0.45, 0.45, (0.0, 0.8), 0.06, 0.006, 0, COCCIO, (0.2, 1.0), 0, 0, True, 1); p.uv[:, 1] += 10; es.append(segui(p, [(0.03 * (k - 1), 0.19, 0.08), (0.05 * (k - 1), 0.31, -0.02), (0.08 * (k - 1), 0.33, -0.20)], (0, 1, 0.6)))
    return unisci(es)


def lancia(l=2.15, seme=0, a=0.0):
    """Una lancia con la punta a penna, in piedi: il calcio nell'origine."""
    return unisci([tronco([(0, 0, 0), (0.01, l * 0.5, 0), (0, l, 0)], [0.018, 0.019, 0.016], seme, 6, 0.9, 0.0, ("taglio", "niente"), 0.0, TAVOLA).copia(a=0.4), penna(0.42, 0.125, seme, 6, 0.012, 0.10, 0.45, 0.35, (0, 1), 0.0, 0.012, 0, FERRO, (0.0, 0.0), 0, 0, True, 1).posa((0, l - 0.03, 0), (-90, 0, 0)), tornito([(0.020, 0.0), (0.030, 0.02), (0.020, 0.07)], 7, seme, ORO, 0.3).posa((0, l - 0.06, 0)), tronco([(0, l - 0.07, 0), (0.045, l - 0.17, 0.02), (0.035, l - 0.30, 0.01)], [0.020, 0.030, 0.014], seme, 5, 0.2, 0.0, ("niente", "niente"), 0.0, STOFFA).copia(a=a)])


def scudo(seme=0, r=0.40):
    """Uno scudo che è mezzo guscio: assi curve, l'orlo di ferro, tre artigli di bronzo sull'umbone. Guarda +y."""
    es = [tornito([(r, 0.0), (r * 0.94, 0.035), (r * 0.70, 0.105), (r * 0.36, 0.150), (0.0, 0.165)], 17, seme, LACCA, 0.12, 0.0), tornito([(r * 1.00, -0.022), (r * 1.045, 0.0), (r * 1.00, 0.030), (r * 0.94, 0.030)], 17, seme, FERRO, 0.3, 0.0), tornito([(0.10, 0.145), (0.085, 0.185), (0.0, 0.212)], 10, seme, ORO, 0.3, 0.0)]
    for k in range(3):
        g = 2 * np.pi * k / 3; es.append(tronco([V(np.sin(g) * q, h, np.cos(g) * q) for q, h in ((0.05, 0.19), (0.16, 0.165), (0.24, 0.145), (0.30, 0.108))], [0.030, 0.026, 0.020, 0.005], seme + k, 6, 0.08, 0.0, ("niente", "punta"), 0.0, ORO).copia(a=0.45))
    return unisci(es)


def banco_armi():
    """Il banco delle armi: un'ala tesa di cuoio rosso su rami forcuti, e sotto la roba del fabbro. Tutto quel che taglia ha la forma di una penna."""
    M = Mucchio(); osso = [(-2.12, 2.62, -0.62), (-1.45, 3.12, -0.70), (-0.15, 3.36, -0.72), (1.20, 3.20, -0.66), (2.25, 2.84, -0.50)]
    M += ala_tesa(osso, 41, 0.0); M.conta("ala")
    M += [forcella(-1.98, 0.72, 2.42, 42, lato=-1), forcella(1.98, 0.72, 2.36, 45, lato=1), forcella(-1.62, -0.68, 2.92, 48, lato=-1), forcella(1.70, -0.62, 2.90, 51, lato=1), tronco([(-2.30, 2.50, 0.74), (0.0, 2.42, 0.76), (2.36, 2.46, 0.74)], [0.042, 0.046, 0.040], 54, 6, 0.5, 0.08, ("taglio", "rotto"), 0.2)]; bancone(M, 55); M.conta("banco")
    y = 0.955; X, Z = np.meshgrid(np.linspace(-0.62, 0.62, 7), np.linspace(-0.02, 1.0, 8)); Y = np.where(Z < 0.80, y + 0.008 + 0.006 * np.sin(X * 9), y - (Z - 0.80) * 1.5); Zs = np.where(Z < 0.80, Z, 0.80 + 0.035 * np.sin(X * 7) * (Z - 0.8) * 5); M += telo(np.stack([X - 0.75, Y, Zs], -1), 60, 0.010, STOFFA, 0.5).copia()
    M += [spada_penna(0.98, 61, 0.75).posa((-1.10, y + 0.035, 0.30), (0, 82, 0)), spada_penna(0.84, 62, 0.25).posa((-1.08, y + 0.035, 0.52), (0, 96, 0)), elmo(63).posa((0.36, y, 0.36), (0, 24, 0)), elmo(64).posa((0.84, y, 0.30), (0, -14, 0))]
    for k in range(5):                                                                                                                            # le punte di freccia in fila su un'assicella, e il coltello
        M += penna(0.15, 0.052, 65 + k, 5, 0.008, 0.10, 0.5, 0.35, (0, 1), 0.0, 0.008, 0, FERRO, (0.0, 0.0), 0, 0, False, 1).posa((1.24 + 0.085 * k, y + 0.045, 0.34), (0, 4 * k - 8, 0))
    M += [asse((0.27, 0.014, 0.14), 70, a=0.6).posa((1.40, y + 0.016, 0.42)), pietra([(0.09 * np.sin(g), 0.055 * np.cos(g)) for g in np.linspace(0, 2 * np.pi, 9)[:-1]], 0.05, 0.012, 71, PIETRA, 0.4, semplice=True).posa((-0.18, y, 0.62)), lume_piccolo(72, 0.075).posa((-1.56, y + 0.115, 0.58))]; M.conta("merce")
    for k, (x, z, g) in enumerate(((1.70, 0.16, 5), (1.82, 0.02, 9), (1.60, -0.10, 3))):                                                                     # le lance in un canestro, lo scudo appeso al palo
        M += lancia(2.10 - 0.12 * k, 80 + k, (0.0, 0.25, 0.75)[k]).posa((x, 0.02, z - 0.42), (6 - 3 * k, 0, -g))
    M += [cesta(0.22, 0.42, 84).posa((1.70, 0, -0.42)), scudo(85, 0.38).posa((-2.02, 1.42, 0.86), (84, 14, 0)), corda([(-2.02, 1.78, 0.84), (-1.99, 2.40, 0.80)], 0.012, 86, 4, 0.3)]
    q = V(0.10, 2.22, 0.50); lume_appeso(q, 87, 0.16, 0.42, M, 1.1); M.lume(q - V(0, 0.55, 0.35), 3.4, 0.9, 0.12); M.lume(q + V(-1.2, -0.25, -0.1), 3.4, 0.55, 0.12); M.lume(q + V(1.2, -0.25, -0.1), 3.4, 0.55, 0.12); annota("lumi", "fenice_banco_armi", (0.10, 2.0, 0.62)); M.conta("intorno"); _legno_bruno(M); return M.finisci(0.05, parla="banco delle armi")


def lume_piccolo(seme=0, r=0.10):
    """Un uovo di carta acceso, posato o appeso, senza filo né nappa: per i banchi, il nido, i mucchi."""
    return unisci(lume_carta(r, seme, False, 20 if r < 0.15 else 30))


def mazzo(seme=0, l=0.40, a=0.15, fiori=None):
    """Un mazzo d'erbe appeso a testa in giù a seccare: gli steli legati, le foglie, qualche fiore. `a`: quanto sono accese le foglie; `fiori`: la stoffa dei fiori."""
    rng = np.random.default_rng(seme + 71); es = [corda([(0, 0.14, 0), (0, 0.0, 0)], 0.006, seme, 3, 0.2), tornito([(0.030, -0.07), (0.036, -0.045), (0.030, -0.02)], 7, seme, PAGLIA, 0.1)]
    for k in range(5):
        g = 2 * np.pi * (k + rng.uniform(-0.2, 0.2)) / 5; d = V(np.sin(g) * 0.30, -1.0, np.cos(g) * 0.30) * l * rng.uniform(0.80, 1.05); es.append(tronco([(0, 0.02, 0), d * 0.5 * V(0.8, 1, 0.8), d], [0.007, 0.006, 0.004], seme * 5 + k, 3, 0.3, 0.0, ("niente", "niente"), 0.0, FOGLIA).copia(a=0.1))
        for j in range(4):
            q = 0.40 + 0.18 * j; es.append(foglia(rng.uniform(0.09, 0.14), float(np.clip(a + rng.normal(0, 0.08), 0, 1)), int(rng.integers(1e6))).posa((0, 0, 0), verso((np.sin(g + j * 2.2), -0.9, np.cos(g + j * 2.2)), (np.sin(g), 0.4, np.cos(g)))).posa(d * q))
        if fiori is not None:
            es.append(tornito([(0.0, -0.022), (0.020, -0.010), (0.022, 0.008), (0.0, 0.022)], 5, seme + k, STOFFA, fiori).posa(d))
    return unisci(es)


def fungo(seme=0, r=0.05, a=0.12):
    return unisci([tornito([(r * 0.30, 0.0), (r * 0.24, r * 0.9), (r * 0.30, r * 1.1)], 6, seme, PAGLIA, 0.05), tornito([(r * 0.95, r * 0.95), (r, r * 1.10), (r * 0.72, r * 1.55), (0.0, r * 1.80)], 8, seme, UOVO, a)])


def banco_erbe():
    """Il banco delle erbe: la stessa ala, di tela verde rattoppata; i mazzi a seccare lungo l'osso, i rampicanti che ci hanno fatto casa, ceste come nidi piccoli, vasi, la bilancia, e un vaso di
    braci dove bolle qualcosa."""
    M = Mucchio(); rng = np.random.default_rng(90); osso = [(2.12, 2.64, -0.62), (1.45, 3.14, -0.70), (0.15, 3.38, -0.72), (-1.20, 3.20, -0.66), (-2.25, 2.82, -0.50)]
    M += unisci(ala_tesa([(-x, y, z) for x, y, z in osso], 91, 0.75, cade=0.42)).posa((0, 0, 0), (0, 0, 0), (-1, 1, 1)); M.conta("ala")
    M += [forcella(-1.98, 0.72, 2.36, 92, lato=-1), forcella(1.98, 0.72, 2.42, 95, lato=1), forcella(-1.70, -0.62, 2.90, 98, lato=-1), forcella(1.62, -0.68, 2.94, 101, lato=1), tronco([(-2.36, 2.44, 0.74), (0.0, 2.42, 0.76), (2.30, 2.50, 0.74)], [0.042, 0.046, 0.040], 104, 6, 0.5, 0.08, ("rotto", "taglio"), 0.2)]; bancone(M, 105); M.conta("banco")
    for k, x in enumerate((-1.72, -1.30, -0.86, -0.42, 0.62, 1.04, 1.48)):                                                                                   # i mazzi, sulla traversa davanti
        M += mazzo(110 + k, rng.uniform(0.34, 0.46), (0.05, 0.62, 0.20, 0.85, 0.10, 0.40, 0.72)[k], (None, 0.25, 0.5, None, 1.0, 0.0, 0.5)[k]).posa((x, 2.34, 0.76), (0, 40 * k, 0))
    M += tralcio([(1.98, -0.05, 0.72), (1.98, 1.3, 0.74), (1.98, 2.45, 0.72)], 0.115, 118, 3.2, 46) + tralcio([(2.02, 2.50, 0.74), (0.9, 2.46, 0.76), (-0.2, 2.44, 0.76)], 0.060, 119, 2.0, 26); M.conta("mazzi")
    y = 0.955; ce = []
    for k, x in enumerate((-1.50, -0.98, 1.02, 1.50)):                                                                                               # le ceste, inclinate verso chi compra
        d = []
        for j in range(9):
            g, q = 2.4 * j, 0.058 * np.sqrt(j); p = V(q * np.sin(g), 0.155 + 0.012 * (j < 3), q * np.cos(g))
            if k == 0: d.append(tornito([(0.0, -0.030), (0.030, -0.010), (0.030, 0.012), (0.0, 0.032)], 6, 120 + j, UOVO, 0.10).posa(p))
            elif k == 1 and j < 6: d.append(fungo(130 + j, 0.052, 0.55 if j % 2 else 0.12).posa(p - V(0, 0.03, 0), (rng.uniform(-20, 20), 0, rng.uniform(-20, 20))))
            elif k == 2: d.append(foglia(0.17, 0.10 + 0.05 * (j % 4), j).posa(p, (-20, 137 * j, 0)))
            elif k == 3: d.append(tornito([(0.0, -0.03), (0.026, 0.0), (0.0, 0.05)], 5, 140 + j, STOFFA, 0.25).posa(p, (rng.uniform(-40, 40), 0, rng.uniform(-40, 40))))
        M += cesta(0.215, 0.20, 150 + k, d).posa((x, y + 0.02, 0.44), (16, 0, 0))
    M += [giara(0.34, 155, True, a=0.7).posa((-0.52, y, 0.24)), giara(0.27, 156, False, a=0.1).posa((-0.28, y, 0.16)), giara(0.30, 157, True, ARGILLA, 0.45).posa((0.66, y, 0.18))]
    M += [tornito([(0.05, 0.0), (0.045, 0.02), (0.075, 0.05), (0.098, 0.13), (0.088, 0.13), (0.062, 0.06), (0.0, 0.045)], 10, 158, PIETRA, 0.5).posa((-0.26, y, 0.52)), tronco([(-0.27, y + 0.05, 0.52), (-0.16, y + 0.24, 0.56)], [0.022, 0.014], 159, 6, 0.3, 0.0, ("taglio", "taglio"), 0.0, TAVOLA)]
    b = V(0.26, y, 0.50); M += [tornito([(0.075, 0.0), (0.060, 0.02), (0.014, 0.035), (0.011, 0.36), (0.022, 0.375), (0.0, 0.40)], 8, 160, ORO, 0.3).posa(b), tronco([b + V(-0.20, 0.375, 0), b + V(0, 0.350, 0), b + V(0.20, 0.335, 0)], [0.007, 0.011, 0.007], 161, 5, 0.2, 0.0, ("punta", "punta"), 0.0, ORO).copia(a=0.3)]   # la bilancia
    for l, h in ((-1, 0.375), (1, 0.335)):
        M += [corda([b + V(0.20 * l, h, 0), b + V(0.20 * l + 0.05 * s, h - 0.20, 0)], 0.0035, 162, 3, 0.3) for s in (-1, 1)]; M += tornito([(0.0, 0.0), (0.045, 0.006), (0.065, 0.026), (0.058, 0.026), (0.0, 0.010)], 9, 163, ORO, 0.25).posa(b + V(0.20 * l, h - 0.225, 0))
    M += [lume_piccolo(164, 0.075).posa((1.74, y + 0.115, 0.22)), cesta(0.27, 0.34, 165).posa((-2.02, 0, 0.30)), sacco(166, 0.21, 0.42).posa((2.04, 0, 0.18))]; M.conta("merce")
    q = V(0.12, 2.22, 0.46); lume_appeso(q, 167, 0.16, 0.42, M, 1.1); M.lume(q - V(0, 0.55, 0.35), 3.4, 0.9, 0.12); M.lume(q + V(-1.2, -0.25, -0.1), 3.4, 0.55, 0.12); M.lume(q + V(1.2, -0.25, -0.1), 3.4, 0.55, 0.12); annota("lumi", "fenice_banco_erbe", (0.12, 2.0, 0.62)); _legno_bruno(M); return M.finisci(0.05, parla="banco delle erbe")


# ------------------------------------------------------------------ gli elementi: la campana, l'uovo mai schiuso, l'albero del primo nido
def campana():
    """La campana sta dentro un uovo di rami rimasto aperto davanti: da lì, dicono, uscì il primo pulcino. È di bronzo, orlata di penne, e si suona con un tronco appeso a due corde."""
    M = Mucchio(); rng = np.random.default_rng(200); H, R = 4.30, 1.58
    raggio = lambda y: R * np.sqrt(np.clip(1 - ((y - 1.40) / np.where(y < 1.40, 2.25, H - 1.38)) ** 2, 0.0, 1))
    def ramo(g0, g1, y0, y1, r0, r1, seme, capi, arso, fuori=0.0, n=11):
        q = np.linspace(0, 1, n); g = np.radians(g0 + (g1 - g0) * q) + 0.05 * np.sin(q * 9 + seme); y = y0 + (y1 - y0) * q; rr = np.maximum(raggio(y), 0.05) + fuori + 0.05 * np.sin(q * 7 + seme * 2); return tronco(np.stack([rr * np.sin(g), y, rr * np.cos(g)], 1), np.linspace(r0, r1, n), seme, 6 if r0 > 0.07 else 4, 0.46, 0.11, capi, arso)
    for k, (g, tw) in enumerate(((36, 26), (324, -28), (72, 34), (290, -20), (110, 30), (252, 24), (146, -26), (214, 30), (180, 22))):                                             # le costole dell'uovo: le prime due sono gli orli, più grosse
        M += ramo(g, g + tw, -0.15, H - 0.02 - 0.10 * (k % 3), 0.150 if k < 2 else 0.105, 0.055 if k < 2 else 0.040, 210 + k, ("niente", "rotto" if k % 2 else "punta"), [0.0, 0.0, 0.2, 0.9, 1.0] if k in (1, 4) else (0.95 if k == 6 else 0.0))
    for k in range(13):                                                                                                                             # e gli intrecci, che davanti non passano
        y = 0.75 + 3.0 * (k / 12) ** 0.95; a, b = 40 + rng.uniform(-6, 8), 320 + rng.uniform(-8, 6); parte = rng.random() < 0.5; a, b = (a, rng.uniform(190, 300)) if parte else (rng.uniform(60, 170), b); M += ramo(a, b, y, y + rng.uniform(-0.28, 0.34), rng.uniform(0.036, 0.062), 0.028, 230 + k, ("rotto" if k % 2 else "taglio", "punta"), 0.9 if k % 5 == 0 else 0.0, 0.075 * (-1) ** k)
    for k in range(10):                                                                                                                             # il nido per terra
        g = np.linspace(0, rng.uniform(1.8, 3.4), 9) + rng.uniform(0, 6.28); y = 0.06 + 0.052 * k; r = 1.36 + 0.10 * np.sin(k * 2.1); davanti = np.cos(g) > 0.75; M += tronco(np.stack([r * np.sin(g), np.where(davanti, np.minimum(y, 0.14), y) + 0.03 * np.sin(g * 2 + k), r * np.cos(g)], 1), [rng.uniform(0.075, 0.125)] * 9, 250 + k, 6, 0.42, 0.11, ("rotto" if k % 2 else "taglio", "taglio" if k % 3 else "rotto"), 0.9 if k % 4 == 0 else 0.0)
    M += griglia(np.array([[(q * np.sin(g), 0.05 + 0.05 * (q > 0.9), q * np.cos(g)) for q in (0.05, 0.5, 0.95, 1.32)] for g in np.linspace(0, 2 * np.pi, 17)]), m=PAGLIA, a=0.75, k=0.9).orienta(V(0, 1, 0)); M.conta("gabbia")
    # la campana: bronzo, tre fasce, e l'orlo di penne
    c = V(0, 1.32, -0.05); pr = [(0.560, 0.0), (0.600, 0.030), (0.560, 0.10), (0.500, 0.30), (0.462, 0.60), (0.425, 0.86), (0.360, 1.04), (0.230, 1.15), (0.0, 1.19)]; prof = lambda v: (np.interp(v, [0.0, 0.10, 0.31, 0.61, 0.87], [0.590, 0.565, 0.502, 0.464, 0.428]), v)
    M += [tornito(pr, 22, 260, RAME, [0.55, 0.35, 0.45, 0.55, 0.50, 0.55, 0.65, 0.75, 0.75], 0.0).posa(c), tornito([(0.535, 0.02), (0.470, 0.28), (0.420, 0.75), (0.0, 0.95)], 16, 261, RAME, 0.9, 0.0, k=0.5).posa(c)]
    for y, w in ((0.44, 0.020), (0.80, 0.024), (0.86, 0.012)):
        r = float(np.interp(y, [q[1] for q in pr[2:]], [q[0] for q in pr[2:]])); M += tornito([(r - 0.01, y - w), (r + 0.022, y - w * 0.6), (r + 0.022, y + w * 0.6), (r - 0.015, y + w)], 22, 262, ORO, 0.4, 0.0).posa(c)
    for k in range(16):
        g = 2 * np.pi * k / 16; p = penna(0.40, 0.215, 264 + k, 5, 0.012, 0.16, 0.45, 0.66, (0, 1), 0.0, 0.012, 0.0, ORO, (0.65, 0.20), 0.0, 0, False, 2)
        def su(q, g=g):
            y = 0.41 - q[:, 2]; r = np.interp(y, [0.0, 0.10, 0.30, 0.45], [0.592, 0.566, 0.504, 0.480]) + 0.012 + q[:, 1]; w = g + q[:, 0] / 0.52; return np.stack([r * np.sin(w), y, r * np.cos(w)], 1)
        M += p.piega(su).orienta_come(p).posa(c)
    for k in range(9):                                                                                                                              # i chiodi della spalla
        g = 2 * np.pi * k / 9; M += chiodo(c + V(0.415 * np.sin(g), 0.955, 0.415 * np.cos(g)), (np.sin(g), 0.45, np.cos(g)), 0.034, k).copia(m=ORO, a=0.2)
    M += tornito([(0.0, 1.16), (0.055, 1.17), (0.05, 1.24), (0.085, 1.30), (0.05, 1.37), (0.0, 1.38)], 9, 285, RAME, 0.5, 0.0).posa(c); M.conta("campana")
    # il giogo, le corde, e il tronco per suonarla
    M += tronco([(-1.42, 2.98, -0.08), (0.0, 3.08, -0.05), (1.42, 2.95, -0.02)], [0.125, 0.140, 0.120], 286, 9, 0.5, 0.10, ("taglio", "rotto"), 0.35)
    for x in (-0.055, 0.0, 0.055):
        e = np.linspace(0, 2 * np.pi, 9); M += corda(np.stack([x + 0 * e, 2.86 + 0.215 * np.cos(e) + 0.05, -0.05 + 0.165 * np.sin(e)], 1), 0.024, 287, 5, 0.2)
    q = V(0, 1.72, 1.22); M += tronco([q + V(0, 0, -0.60), q, q + V(0, 0.01, 0.62)], [0.108, 0.112, 0.104], 288, 9, 0.4, 0.05, ("taglio", "taglio"), 0.0); M += [tornito([(0.112, -0.05), (0.126, -0.04), (0.126, 0.04), (0.112, 0.05)], 10, 289 + k, FERRO, 0.35, 0.0).posa(q + V(0, 0, z), (90, 0, 0)) for k, z in enumerate((-0.50, 0.46))]
    for z, su in ((-0.40, 3.42), (0.42, 3.30)):
        M += corda([q + V(0, 0.10, z), q + V(0, su - 1.72, z - 0.50 if z > 0 else z - 0.12)], 0.016, 291, 4, 0.5); e = np.linspace(0, 2 * np.pi, 8); M += corda(np.stack([0.122 * np.sin(e), q[1] + 0.122 * np.cos(e), q[2] + z + 0 * e], 1), 0.016, 292, 4, 0.2)
    M += tronco([(-0.62, 3.30, 0.86), (0.0, 3.42, 0.80), (0.66, 3.32, 0.86)], [0.070, 0.076, 0.066], 293, 7, 0.4, 0.10, ("taglio", "punta"), 0.0); M += [nastro(0.95, 0.075, 294, 0.0).posa(q + V(0.02, -0.10, 0.52)), nastro(0.70, 0.065, 295, 0.25).posa(q + V(-0.03, -0.10, 0.50))]
    M += [amuleto(296, 0).posa((1.02, 2.62, 1.06), (0, 40, 0), 1.3), amuleto(297, 1).posa((-0.98, 2.70, 1.06), (0, -40, 0), 1.3), lume_piccolo(298, 0.13).posa((0.72, 0.42, 0.62)), lume_piccolo(299, 0.10).posa((-0.80, 0.38, 0.52))]; M.conta("cose")
    M.lume((0.72, 0.62, 0.45), 3.6, 1.5, 0.12); M.lume((-0.80, 0.55, 0.40), 3.4, 1.2, 0.12); M.lume((0.0, 0.6, -0.5), 3.4, 0.9, 0.2); _legno_bruno(M); return M.finisci(0.055, parla="campana")


def cero(alto=0.22, seme=0, r=0.034):
    """Un cero acceso, colato."""
    rng = np.random.default_rng(seme); f = V(0.0, alto + 0.012, 0.0)
    return unisci([tornito([(r * 1.9, 0.0), (r * 1.35, 0.012), (r * 1.02, 0.05), (r, alto * 0.7), (r * 1.10, alto * 0.95), (r * 0.86, alto), (0.0, alto - 0.012)], 8, seme, CARTA if False else STOFFA, 0.5, 0.0, onda=lambda g, y: 0.006 * np.sin(g * 3 + seme + y * 9)), tornito([(0.0, 0.0), (0.013, 0.016), (0.010, 0.040), (0.0, 0.078)], 6, seme, LUCE, [0.45, 1.0, 0.8, 0.5], 0.0).posa(f, (0, 0, rng.uniform(-7, 7)))])


def altarino():
    """L'altarino: un uovo che non si è mai schiuso. Nessuno sa di chi sia; ogni sera qualcuno gli accende un cero, nel caso avesse freddo. Due ali di coccio lo tengono al riparo."""
    M = Mucchio(); rng = np.random.default_rng(300)
    for k in range(9):                                                                                                                              # il masso su cui posa, a pezzi
        g = 2 * np.pi * k / 9 + rng.uniform(-0.1, 0.1); w = rng.uniform(0.30, 0.38); M += pietra([(-w, -0.26), (w, -0.26), (w * 1.12, 0.22), (-w * 1.05, 0.25)], rng.uniform(0.20, 0.27), 0.04, 301 + k, PIETRA, 0.55 + 0.3 * rng.random(), 0.02, 0.05, semplice=True).posa((0.94 * np.sin(g), 0, 0.94 * np.cos(g)), (0, np.degrees(g), 0))
    for k in range(7):
        g = 2 * np.pi * k / 7 + 0.3; w = rng.uniform(0.27, 0.33); M += pietra([(-w, -0.24), (w, -0.24), (w * 1.10, 0.20), (-w * 1.08, 0.22)], rng.uniform(0.40, 0.46), 0.04, 311 + k, PIETRA, 0.45 + 0.3 * rng.random(), 0.02, 0.05, semplice=True).posa((0.56 * np.sin(g), 0, 0.56 * np.cos(g)), (0, np.degrees(g), 0))
    M += tornito([(0.40, 0.0), (0.38, 0.50), (0.0, 0.52)], 9, 318, PIETRA, 0.4, 0.05); M.conta("masso"); base = 0.46
    for k in range(13):                                                                                                                             # il nido
        g = np.linspace(0, rng.uniform(2.0, 3.8), 9) + rng.uniform(0, 6.28); h = k / 12; r = 0.40 + 0.09 * np.sin(np.pi * min(h * 1.2, 1)) + rng.uniform(-0.03, 0.03); M += tronco(np.stack([r * np.sin(g), base + 0.04 + 0.24 * h + 0.03 * np.sin(g * 2 + k), r * np.cos(g)], 1), [0.034 * rng.uniform(0.75, 1.3)] * 9, 320 + k, 5, 0.24, 0.10, ("punta" if k % 2 else "taglio", "punta"), 0.95 if k % 3 == 0 else 0.0)
    for k in range(10):
        g = rng.uniform(0, 6.28); d = V(np.sin(g), rng.uniform(0.1, 0.7), np.cos(g)); d /= np.linalg.norm(d); a = V(0.44 * np.sin(g), base + rng.uniform(0.05, 0.25), 0.44 * np.cos(g)); l = rng.uniform(0.22, 0.42); M += tronco([a - d * 0.1, a + d * l], [0.012, 0.006], 340 + k, 4, 0.3, 0.0, ("niente", "punta"), 0.6)
    t_ = np.linspace(-np.pi / 2, np.pi / 2, 13); M += tornito([(max(0.345 * np.cos(x) * (1 - 0.15 * np.sin(x)), 0.0), 0.470 * np.sin(x)) for x in t_], 22, 350, UOVO, 0.04, 0.0).posa((0, base + 0.62, 0), (7, 0, -6)); M.conta("uovo")
    # le due ali di coccio che lo coprono da dietro: cinque penne per parte, più corte verso il davanti
    for l in (-1, 1):
        for k in range(5):
            g = np.radians(180 - l * (12 + 27 * k)); r = 0.88; b = V(r * np.sin(g), 0.02, r * np.cos(g)); d = V(np.sin(g), 0, np.cos(g)); su = 2.05 - 0.24 * k - 0.03 * k * k; P = [b + d * 0.02, b + d * 0.20 + V(0, su * 0.40, 0), b + d * 0.08 + V(0, su * 0.78, 0), b - d * 0.26 + V(0, su, 0)]
            M += segui(penna(su, 0.60 - 0.035 * k, 360 + 10 * k + l, 9, 0.045, 0.22, 0.36, 0.62, (0.25, 1.0), 0.05, 0.036, 0.0, COCCIO, (0.05, 1.0), 0.0, 0.0, True, 2, 0.4, 0.3, 0.80 if (k, l) == (3, -1) else 0.0, 1), P, d).copia(s=rng.uniform(0.05, 0.7) if (k, l) != (2, 1) else 0.95)
    M += pietra([(-0.62, -0.20), (0.62, -0.18), (0.55, 0.20), (-0.58, 0.22)], 0.16, 0.03, 372, PIETRA, 0.35, 0.01, 0.05).posa((0, 0, 1.20)); M.conta("ali")
    posti = [(0.62, 0.245, 0.72), (0.80, 0.24, 0.42), (-0.60, 0.245, 0.74), (-0.82, 0.24, 0.40), (0.36, 0.17, 1.18), (-0.30, 0.17, 1.24), (0.10, 0.17, 1.12), (0.40, 0.43, 0.52), (-0.42, 0.43, 0.50), (0.93, 0.24, 0.05), (-0.95, 0.24, 0.08)]
    for k, p in enumerate(posti):
        M += cero((0.24, 0.13, 0.17, 0.27, 0.11, 0.20, 0.08, 0.15, 0.22, 0.12, 0.16)[k], 380 + k, (0.036, 0.042, 0.034, 0.038, 0.044, 0.034, 0.040, 0.032, 0.034, 0.036, 0.034)[k]).posa(p)
    M += unisci([tornito([(0.05, 0), (0.09, 0.012), (0.145, 0.075), (0.135, 0.078), (0.08, 0.030), (0.0, 0.026)], 12, 395, ARGILLA, 0.75)] + [tornito([(0.0, -0.030), (0.030, 0.0), (0.0, 0.034)], 6, 396 + k, STOFFA, 0.25 if k % 2 else 0.0).posa((0.055 * np.sin(k * 1.6), 0.062 + 0.030 * (k == 4), 0.055 * np.cos(k * 1.6))) for k in range(5)]).posa((-0.02, 0.17, 1.30)); M += piuma(0.52, 0.13, 398).posa((0.44, 0.185, 1.10), (3, 118, 0)); M.conta("ceri")
    M.lume((0.55, 0.62, 0.95), 3.2, 1.3, 0.10); M.lume((-0.55, 0.62, 0.95), 3.2, 1.3, 0.10); M.lume((0.0, 0.42, 1.30), 2.8, 0.8, 0.10); M.lume((0.92, 0.55, 0.15), 2.2, 0.8, 0.08); M.lume((-0.94, 0.55, 0.15), 2.2, 0.8, 0.08); annota("lumi", "fenice_altarino", (0.0, 1.05, 1.05)); _legno_bruno(M); return M.finisci(0.045, parla="altarino")


def fogliolina(l=0.10, a=0.9, piega=0.3, s=0.5):
    """Una foglia a cinque punte, piegata lungo la nervatura: il picciolo nell'origine, la punta verso +z, il dritto verso +y. Una faccia sola: lo shader delle foglie le disegna dalle due parti e ci
    fa passare il sole (`borgo_foglie.gdshader`). Venatura: x da -1 a 1 di traverso, y da 0 a 1 per il lungo."""
    if not borgo.leggera():
        d = np.array([(0.0, 0.0), (0.13, 0.17), (0.56, 0.20), (0.28, 0.42), (0.55, 0.78), (0.17, 0.66), (0.0, 1.0), (-0.17, 0.66), (-0.55, 0.78), (-0.28, 0.42), (-0.56, 0.20), (-0.13, 0.17)]); c = (0.0, 0.40)
    else:
        d = np.array([(0.0, 0.02), (0.60, 0.24), (0.56, 0.82), (0.0, 1.0), (-0.56, 0.82), (-0.60, 0.24)]); c = (0.0, 0.46)                                                                       # da lontano bastano le cinque punte, senza gli intagli
    x = np.vstack([[c], d]); n = len(d); y = -piega * np.abs(x[:, 0]) * 0.9 - 0.26 * x[:, 1] ** 2 + 0.05; p = np.stack([x[:, 0], y, x[:, 1]], 1) * l; k = np.arange(n)
    return Pezzo(p, np.stack([0 * k, k + 1, (k + 1) % n + 1], 1), np.stack([x[:, 0], x[:, 1]], 1), m=FOGLIA, a=a, b=np.clip(0.25 + 0.75 * x[:, 1], 0, 1), s=s)


def ciuffo():
    """Un rametto con le sue foglie, che lo script attacca ai rami vivi tante volte (MultiMesh): nasce nell'origine e sale lungo +y per una trentina di centimetri. `a` qui dice solo quanto la
    foglia è al sole: il colore di ogni ciuffo lo dà chi lo mette."""
    M = Mucchio(); rng = np.random.default_rng(4800); l = 0.30; lungi = borgo.leggera(); asse_ = np.array([(0, -0.03, 0), (0.012, 0.10, 0.006), (-0.008, 0.21, -0.010), (0.006, l, 0.004)]); M += tronco(asse_, [0.0085, 0.0065, 0.0045, 0.0022], 4801, 4 if not lungi else 3, 0.2, 0.0, ("niente", "niente"), 0.2); n = 25 if not lungi else 9
    for k in range(n):
        q = (k + 0.6) / n; g = 2.39996 * k + rng.uniform(-0.25, 0.25); su = 0.08 + (l - 0.07) * q ** 0.85; r = V(np.sin(g), 0, np.cos(g)); alza = rng.uniform(-0.25, 0.45) + 0.9 * max(q - 0.72, 0) / 0.28; d = r + V(0, alza, 0); d /= np.linalg.norm(d); sopra = V(0, 1, 0) - d * d[1] + 0.35 * r * 0; sopra = sopra + V(*rng.normal(0, 0.22, 3))
        lu = rng.uniform(0.088, 0.128) * (1.0 - 0.18 * q) * (1.0 if not lungi else 1.62); stacco = rng.uniform(0.035, 0.075) * (1.15 - 0.6 * q); base = V(np.interp(su, asse_[:, 1], asse_[:, 0]), su, np.interp(su, asse_[:, 1], asse_[:, 2])) + d * stacco
        f = fogliolina(lu, 0.35 + 0.65 * q, rng.uniform(0.12, 0.55), rng.random()).posa((0, 0, 0), verso(d, sopra)).posa(base); fuori = f.p - V(0, 0.13, 0); fuori /= np.linalg.norm(fuori, axis=1)[:, None]; f.n = 0.55 * f.n + 0.45 * fuori + V(0, 0.25, 0); f.n /= np.linalg.norm(f.n, axis=1)[:, None]; M += f
        if not lungi and k % 3 == 0:                                                                                                                 # qualche picciolo si vede
            M += tronco([base - d * stacco, base + d * lu * 0.10], [0.0028, 0.0020], 4810 + k, 3, 0.1, 0.0, ("niente", "niente"), 0.2)
    return M.finisci(0.022, terra=False, togli=False, parla="ciuffo")


def chioma(M, rami, nuvole, seme, quanti=40, legno=0.0):
    """La metà viva di un albero: dai rami grossi (`rami`: spezzate di punti) partono rametti veri verso ogni nuvola (centro, raggio), si dividono, e dove finiscono si attaccano i ciuffi. Rende i
    ciuffi: dove, verso dove crescono (lungo quanto è la misura), quanto sono dentro la chioma (0-1) e da che altezza della nuvola guardano (-1…1). I ciuffi non finiscono nella forma: si annotano."""
    rng = np.random.default_rng(seme); C = np.vstack([Tubo(np.array(p, float), [1.0] * len(p), 9).p for p in rami]); fuori = []; lungi = borgo.leggera()
    for k, (o, r) in enumerate(nuvole):
        o = V(*o); d = np.linalg.norm(C - o, axis=1) + 0.35 * np.maximum(C[:, 1] - o[1], 0); da = C[int(d.argmin())]; l = np.linalg.norm(o - da); m = da + (o - da) * 0.5 + V(*rng.normal(0, 0.06, 3)) * min(l, 1) + V(0, -0.05 * l, 0); A = np.array([da, m, o, o + V(0, 0.30 * r, 0) + V(*rng.normal(0, 0.10, 3)) * r])
        M += tronco(A, [0.050 * (0.6 + 0.4 * r), 0.038, 0.026, 0.010], seme + 100 * k, 6, 0.36, 0.08, ("niente", "punta"), legno); T = Tubo(A, [1.0] * 4, 8).p; n = max(4, int(round(quanti * r * r))); q_ = max(3, int(round(n / 6.0)))
        for i in range(q_):                                                                                                                         # i rametti: verso il guscio della nuvola, girando come le foglie su un ramo
            y = 1 - 1.75 * (i + 0.5) / q_; g = 2.39996 * i + 1.7 * k; v = V(np.sqrt(max(1 - y * y, 0)) * np.sin(g), y, np.sqrt(max(1 - y * y, 0)) * np.cos(g)); s = float(np.interp(y, [-1, 1], [0.45, 0.98])); a_ = _su_curva(T, s)[0]; z = o + v * V(1, 0.80, 1) * r * rng.uniform(0.62, 0.78); w = a_ + (z - a_) * 0.55 + V(0, 0.09 * r, 0) + V(*rng.normal(0, 0.05, 3)); B = np.array([a_, w, z])
            M += tronco(B, [0.020, 0.013, 0.005], seme + 100 * k + 10 + i, 4, 0.30, 0.05, ("niente", "punta"), legno); U = Tubo(B, [1.0] * 3, 6).p; mia = n // q_ + (i < n % q_)
            for j in range(mia):                                                                                                                     # e i ciuffi, in punta e lungo gli ultimi due terzi
                e = 1.0 if j == 0 else 0.36 + 0.60 * (j - 0.5) / max(mia - 1, 1); p, tg = _su_curva(U, e); g2 = 2.39996 * j + 2.1 * i; x = np.cross(tg, V(0.3, 1, 0.2)); x /= np.linalg.norm(x); w2 = np.cross(tg, x); lato = x * np.cos(g2) + w2 * np.sin(g2); v2 = (p - o) / max(np.linalg.norm(p - o), 0.05)
                d = tg * (0.95 if j == 0 else 0.30) + lato * (0.15 if j == 0 else 0.85) + v2 * 0.45 + V(0, 0.22, 0) + V(*rng.normal(0, 0.12, 3)); d /= np.linalg.norm(d); fine = p + d * 0.26; dentro = float(np.clip(np.linalg.norm((fine - o) / V(1, 0.80, 1)) / r, 0, 1.15)) / 1.15; fuori.append((p, d * rng.uniform(0.92, 1.28), dentro, float(np.clip((fine[1] - o[1]) / (0.8 * r), -1, 1)), k))
    return fuori


def desideri():
    """L'albero del primo nido. Mezzo l'ha bruciato l'incendio in cui nacque la fenice e nelle sue crepe la brace non si è mai spenta; l'altra metà è viva e mette foglie rosse. Il nido è ancora lì,
    nella forca; sui rami la gente lega i nastri coi desideri. Le foglie non sono qui: i ciuffi (`fenice_ciuffo`) li attacca lo script, dove dicono i punti annotati."""
    M = Mucchio(); rng = np.random.default_rng(400)
    t0 = tronco([(0.16, -0.30, 0.02), (0.02, 0.22, 0.04), (-0.05, 0.70, 0.05), (0.05, 1.30, 0.0), (0.05, 1.95, 0.0), (0.03, 2.50, 0.0)], [0.66, 0.52, 0.43, 0.41, 0.33, 0.10], 401, 18, 0.16, 0.13, ("niente", "niente"), 0.0); x = t0.p[:, 0] + 0.25 * (rumore(t0.p, 2.4, 3) - 0.5); t0.a = np.where(t0.m == LEGNO, np.clip(0.98 * liscio(0.10, -0.12, x), 0, 1), t0.a); M += t0
    for k in range(9):                                                                                                                              # le radici: escono dal fusto larghe, si torcono, qualcuna si divide, e vanno sotto le pietre
        g = 2 * np.pi * k / 9 + rng.uniform(-0.22, 0.22); d = V(np.sin(g), 0, np.cos(g)); lato = V(d[2], 0, -d[0]); l = rng.uniform(0.60, 0.98); w = rng.uniform(-0.16, 0.16); arsa = 0.95 if d[0] < -0.35 else 0.0; o = V(0.02, 0, 0.04)
        R = np.array([o + d * 0.24 + V(0, 0.86, 0), o + d * 0.42 + V(0, 0.42, 0) + lato * w * 0.3, o + d * 0.60 + V(0, 0.19, 0) + lato * w, o + d * (0.60 + l * 0.45) + V(0, 0.10, 0) + lato * w * 0.4, o + d * (0.60 + l * 0.78) + V(0, 0.045, 0) - lato * w * 0.9, o + d * (0.60 + l) + V(0, -0.07, 0) - lato * w * 1.6])
        M += tronco(R, [0.15, 0.165, 0.130, 0.090, 0.056, 0.020], 410 + k, 10, 0.16, 0.12, ("niente", "punta"), arsa)
        if k % 2 == 0:
            z = R[2] * 0.4 + R[3] * 0.6; M += tronco([z, z + d * l * 0.22 + lato * np.sign(w) * 0.16 + V(0, -0.02, 0), z + d * l * 0.40 + lato * np.sign(w) * 0.40 + V(0, -0.13, 0)], [0.070, 0.048, 0.016], 4180 + k, 7, 0.16, 0.10, ("niente", "punta"), arsa)
    morti = [([(0.02, 1.25, -0.02), (-0.16, 2.10, -0.02), (-0.62, 2.95, -0.06), (-1.00, 3.95, 0.06), (-1.42, 4.70, 0.12), (-1.70, 5.42, 0.02)], [0.30, 0.31, 0.24, 0.17, 0.090, 0.022]), ([(-0.62, 2.95, -0.05), (-1.35, 3.35, 0.35), (-1.92, 3.44, 0.58), (-2.30, 3.78, 0.66)], [0.17, 0.12, 0.062, 0.016]),
             ([(-0.98, 3.85, 0.05), (-0.85, 4.65, -0.35), (-1.00, 5.35, -0.42), (-0.86, 5.95, -0.52)], [0.13, 0.09, 0.040, 0.012]), ([(-1.0, 3.6, 0.0), (-1.60, 3.90, -0.42), (-2.02, 4.36, -0.58)], [0.09, 0.050, 0.014])]
    arsi = lambda q, su=0.0: q.copia(m=np.where(q.m == LEGNO, CARBONE, q.m), a=np.where(q.m == LEGNO, np.clip(0.10 + 0.34 * liscio(0.40, 0.66, rumore(q.p, 1.9, 9)) + su, 0, 1), q.a)); volate = []
    for k, (p, r) in enumerate(morti):                                                                                                              # la metà bruciata: carbone che si crepa sulla brace…
        M += arsi(tronco(p, r, 420 + k, 13 if k == 0 else 10, 0.18, 0.13, ("niente", "punta"), 0.0)); C = Tubo(np.array(p, float), [1.0] * len(p), 8).p; quanti = (9, 5, 6, 4)[k]
        for j in range(quanti):                                                                                                                     # …e i rametti che il fuoco non ha finito: sottili, storti, con la punta che ogni tanto si riaccende
            s = 0.42 + 0.56 * (j + 0.5) / quanti; b_, tg = _su_curva(C, s); g = 2.39996 * j + 1.3 * k; x = np.cross(tg, V(0.2, 0.3, 1)); x /= np.linalg.norm(x); lato = x * np.cos(g) + np.cross(tg, x) * np.sin(g); l = rng.uniform(0.34, 0.72) * (1.15 - 0.55 * s); d = tg * 0.55 + lato * 0.80 + V(0, 0.30, 0); d /= np.linalg.norm(d); e = np.cross(d, V(*rng.normal(0, 1, 3))); e /= np.linalg.norm(e); r0 = float(np.interp(s, np.linspace(0, 1, len(r)), r)); rr = min(0.030, 0.42 * r0)
            Q = np.array([b_ - lato * 0.0, b_ + d * l * 0.38 + e * l * 0.07, b_ + d * l * 0.72 - e * l * 0.05 + V(0, 0.03, 0), b_ + d * l + e * l * 0.10 + V(0, 0.09 * l, 0)]); q = tronco(Q, [rr, rr * 0.68, rr * 0.42, rr * 0.12], 4300 + 20 * k + j, 5, 0.30, 0.06, ("niente", "punta"), 0.0); punta_ = liscio(0.70, 1.0, np.linalg.norm(q.p - b_, axis=1) / l); M += arsi(q, 0.42 * punta_ * (j % 3 == 0))
            for h in range(2 if j % 2 == 0 else 1):                                                                                                 # la forcella in cima
                f_ = Q[2 - h] + (Q[3 - h] - Q[2 - h]) * 0.35; d2 = d * 0.55 + e * (0.75 if h == 0 else -0.8) + V(0, 0.25, 0); d2 /= np.linalg.norm(d2); l2 = l * rng.uniform(0.28, 0.42); M += arsi(tronco([f_, f_ + d2 * l2 * 0.55 + V(0, 0.01, 0), f_ + d2 * l2 + V(0, 0.035, 0)], [rr * 0.44, rr * 0.28, rr * 0.08], 4400 + 40 * k + 2 * j + h, 4, 0.25, 0.04, ("niente", "punta"), 0.0))
            if j % 2 == 0:
                volate.append(Q[3])
        volate.append(C[int(len(C) * 0.55)])
    annota("faville", "fenice_desideri", *volate)
    vivi = [([(0.05, 1.25, 0.03), (0.22, 2.05, 0.06), (0.64, 2.85, 0.10), (1.05, 3.70, 0.14), (1.05, 4.75, 0.05)], [0.30, 0.32, 0.25, 0.17, 0.06]), ([(0.72, 3.05, 0.12), (1.45, 3.45, 0.50), (2.00, 3.75, 0.72)], [0.15, 0.10, 0.04]), ([(0.98, 3.55, 0.12), (1.55, 4.20, -0.45), (1.85, 4.75, -0.70)], [0.12, 0.08, 0.03]), ([(0.42, 2.60, 0.06), (0.55, 3.30, 0.75), (0.45, 3.95, 1.15)], [0.13, 0.085, 0.03]), ([(1.05, 4.2, 0.1), (0.45, 4.85, 0.25), (0.10, 5.25, 0.20)], [0.08, 0.055, 0.02])]
    for k, (p, r) in enumerate(vivi):
        M += tronco(p, r, 430 + k, 13 if k == 0 else 9, 0.20, 0.11, ("niente", "punta"), 0.0)
    M.conta("legno"); c = V(0.0, 2.92, 0.10)
    for k in range(17):                                                                                                                             # il primo nido
        g = np.linspace(0, rng.uniform(1.8, 3.6), 9) + rng.uniform(0, 6.28); h = k / 16; r = 0.42 + 0.20 * h + rng.uniform(-0.03, 0.04); M += tronco(np.stack([c[0] + r * np.sin(g), c[1] - 0.26 + 0.50 * h + 0.04 * np.sin(2 * g + k), c[2] + r * np.cos(g)], 1), [0.042 * rng.uniform(0.7, 1.35)] * 9, 440 + k, 5, 0.32, 0.10, ("punta", "rotto" if k % 3 == 0 else "punta"), 0.95 if k % 3 == 0 else 0.0)
    for k in range(12):
        g = rng.uniform(0, 6.28); d = V(np.sin(g), rng.uniform(-0.1, 0.6), np.cos(g)); d /= np.linalg.norm(d); a = c + V(0.56 * np.sin(g), rng.uniform(-0.1, 0.24), 0.56 * np.cos(g)); l = rng.uniform(0.25, 0.60); M += tronco([a - d * 0.12, a + d * l], [0.016, 0.007], 460 + k, 4, 0.35, 0.0, ("niente", "punta"), 0.5)
    fuochi = [(c + V(0, 0.55, 0.1), 5.0, 1.7), (c + V(0.6, 0.9, 0.6), 4.5, 0.7), (c + V(0.0, -0.35, 0.95), 4.0, 0.8)]; M += lume_piccolo(470, 0.21).posa(c + V(0, 0.18, 0)); M.conta("nido")
    for q in fuochi:
        M.lume(*q, 0.2)
    # la chioma, a nuvole di rametti
    nuvole = [((1.12, 4.95, 0.10), 1.00), ((2.00, 4.05, 0.70), 0.80), ((1.86, 4.72, -0.66), 0.80), ((0.50, 4.12, 1.14), 0.72), ((0.20, 5.42, 0.22), 0.78), ((1.40, 5.85, 0.06), 0.72), ((1.45, 3.72, -0.10), 0.56)]; toni = (0.42, 0.18, 0.30, 0.56, 0.12, 0.70, 0.90)
    for p, d, dentro, su, k in chioma(M, [q for q, _ in vivi], nuvole, 4500, 50):
        qui = p + d * 0.15; caldo = sum(f * (1 - (min(np.linalg.norm(qui - o), r) / r) ** 2) ** 2 / (1 + (np.linalg.norm(qui - o) / 0.9) ** 1.6) for o, r, f in fuochi); caso = rng.random(); tono_ = float(np.clip(toni[k] + 0.13 * su + rng.normal(0, 0.10), 0.0, 1.0)); annota("ciuffi", "fenice_desideri", p, d, (1 - np.exp(-1.1 * caldo), float(np.clip(0.40 + 0.62 * dentro ** 1.6 + 0.12 * su, 0.25, 1.0)), tono_ if caso > 0.07 else 1.0))
    M.conta("rametti"); rami = [q for q, _ in vivi[:4]] + [q for q, _ in morti[:3]]
    for k in range(20):                                                                                                                             # i nastri
        q = Tubo(np.array(rami[k % 7], float), [1.0] * len(rami[k % 7]), 6).p; p, tg = _su_curva(q, rng.uniform(0.35, 0.92 if k % 7 < 4 else 0.72)); M += nastro(rng.uniform(0.55, 1.15), rng.uniform(0.05, 0.075), 500 + k, (0.0, 0.5, 0.75, 0.25, 0.0, 0.5, 1.0)[int(rng.integers(7))]).posa(p - V(0, 0.05, 0), (0, rng.uniform(0, 360), 0))
    for k, (r_, s_) in enumerate(((1, 0.7), (4, 0.5), (3, 0.8))):
        q = Tubo(np.array(rami[r_], float), [1.0] * len(rami[r_]), 6).p; M += amuleto(520 + k, 1 if k else 0).posa(_su_curva(q, s_)[0] - V(0, 0.06, 0), (0, 30 * k - 30, 0), 1.35)
    M += [lume_piccolo(530 + k, r).posa(p) for k, (p, r) in enumerate((((0.86, 0.17, 0.78), 0.12), ((0.60, 0.13, 1.02), 0.09), ((-0.75, 0.13, 0.90), 0.09)))]; M.lume((0.80, 0.45, 1.05), 3.0, 0.9, 0.1); M.lume((-0.70, 0.40, 1.05), 2.6, 0.6, 0.1); M.conta("nastri")
    annota("lumi", "fenice_desideri", (0.15, 3.35, 1.15)); _legno_bruno(M); return M.finisci(0.075, parla="desideri")


def bandiera():
    """Le insegne ai lati della strada, appena dentro la porta grande: un palo storto legato con la corda e una penna di stoffa lunga quattro metri, ricamata dalle due parti."""
    M = Mucchio(); rng = np.random.default_rng(560); palo = [(0.0, -0.25, 0.0), (0.06, 1.6, 0.02), (-0.05, 3.6, -0.02), (0.05, 5.3, 0.0), (0.0, 6.55, 0.03)]; M += tronco(palo, [0.150, 0.130, 0.112, 0.095, 0.070], 561, 10, 0.50, 0.09, ("niente", "taglio"), [0.75, 0.15, 0.0, 0.0, 0.0])
    M += tronco([(-0.34, 5.62, 0.10), (0.62, 5.72, 0.12), (1.52, 5.60, 0.10)], [0.055, 0.052, 0.038], 562, 7, 0.4, 0.08, ("taglio", "punta"), 0.0); M += corda([(0.03, 6.30, 0.05), (0.62, 6.02, 0.10), (1.34, 5.64, 0.11)], 0.018, 563, 5, 0.3)
    e = np.linspace(0, 4 * np.pi, 17); M += corda(np.stack([0.02 + 0.125 * np.cos(e), 5.60 + 0.010 * e, 0.04 + 0.135 * np.sin(e)], 1), 0.020, 564, 4, 0.2)
    M += drappo(4.05, 1.06, 565, 0.0, 0.25, 0.75, True).posa((0.80, 5.66, 0.11)); M += [tronco(np.stack([0.80 + x + 0 * e[:7], 5.66 + 0.062 * np.cos(e[:7] * 2), 0.11 + 0.062 * np.sin(e[:7] * 2)], 1), [0.013] * 7, 566 + k, 4, 0.2, 0.0, ("niente", "niente"), 0.0, ORO) for k, x in enumerate((-0.40, -0.13, 0.13, 0.40))]
    for k, g in enumerate((-34, 0, 34)):                                                                                                    # tre penne di rame in cima
        M += penna(0.86 - 0.12 * (k != 1), 0.21, 570 + k, 7, 0.014, 0.12, 0.42, 0.45, (0, 1), 0.04, 0.014, 0.0, RAME, (0.45, 0.10), 0.15, 0.0, True, 1).posa((0, 0, 0), (-90, 0, 0)).posa((0.0, 6.42, 0.03), (0, 0, -g))
    M += tornito([(0.0, -0.09), (0.10, -0.05), (0.12, 0.0), (0.09, 0.06), (0.0, 0.08)], 10, 574, ORO, 0.3, 0.0).posa((0.0, 6.50, 0.03))
    for k in range(6):                                                                                                                      # le pietre che lo tengono, e un giro di rami
        g = 2 * np.pi * k / 6 + rng.uniform(-0.15, 0.15); w = rng.uniform(0.15, 0.20); M += pietra([(-w, -0.15), (w, -0.13), (w * 0.9, 0.15), (-w * 1.05, 0.14)], rng.uniform(0.20, 0.34), 0.045, 575 + k, PIETRA, 0.40 + 0.3 * rng.random(), 0.02, 0.05, semplice=True).posa((0.27 * np.sin(g), 0, 0.27 * np.cos(g)), (0, np.degrees(g), 0))
    for k in range(4):
        g = np.linspace(0, rng.uniform(2.2, 3.8), 8) + rng.uniform(0, 6.28); M += tronco(np.stack([0.23 * np.sin(g), 0.32 + 0.07 * k + 0.02 * np.sin(g * 3), 0.23 * np.cos(g)], 1), [0.040] * 8, 585 + k, 5, 0.25, 0.10, ("punta", "punta"), 0.8 * (k % 2))
    _legno_bruno(M); return M.finisci(0.06, parla="bandiera")


# ------------------------------------------------------------------ quel che riempie: mucchi contro le mura, i fili dei lumi, il sentiero di ronda
def mucchio_tegole():
    """Tegole di ricambio, impilate e appoggiate; la giara dell'argilla, col mestolo."""
    M = Mucchio(); M += [pila_di_tegole(6, 600, a=(0.1, 1.0)).posa((-0.62, 0, 0.05), (0, 8, 0)), pila_di_tegole(4, 610, a=(0.05, 0.8)).posa((0.02, 0, -0.05), (0, -14, 0))]
    for k in range(3):
        M += penna(0.86, 0.50, 620 + k, 6, 0.040, 0.20, 0.42, 0.72, (0.3, 1.0), 0.05, 0.030, 0, COCCIO, (0.2, 1.0), 0, 0, True, 2).copia(s=0.2 + 0.25 * k).posa((0, 0, 0), (-68 + 3 * k, 0, 0)).posa((-0.98 + 0.10 * k, 0.03, 0.42 + 0.09 * k), (0, 10 * k - 8, 0))
    M += [giara(0.72, 630, False, a=0.5).posa((0.72, 0, 0.02)), tronco([(0.72, 0.40, 0.02), (0.86, 1.05, 0.10)], [0.017, 0.020], 631, 5, 0.5, 0.0, ("niente", "taglio"), 0.0, TAVOLA), sacco(632, 0.24, 0.48).posa((1.18, 0, 0.12), (0, 30, 0))]; _legno_bruno(M); return M.finisci(0.05, parla="mucchio, tegole")


def mucchio_legna():
    """La legna raccolta dopo l'ultimo incendio: metà è già carbone. Il ceppo con l'ascia, e una cesta di pigne."""
    M = Mucchio(); catasta(M, (-0.55, 0, -0.10), 1.5, 0.92, 640, 0.095, 0.62); M += [tronco([(0.72, -0.05, 0.10), (0.73, 0.46, 0.10)], [0.235, 0.215], 650, 10, 0.4, 0.06, ("niente", "taglio"), 0.0), tronco([(0.76, 0.52, 0.10), (0.98, 0.98, 0.22)], [0.020, 0.024], 651, 6, 0.4, 0.0, ("niente", "taglio"), 0.0, TAVOLA)]
    M += asse((0.020, 0.105, 0.070), 652, 0.012, 0.0, FERRO, 0.2).posa((0.745, 0.53, 0.09), (0, 28, -24)); M += cesta(0.25, 0.30, 653, [tornito([(0.0, -0.05), (0.046, -0.01), (0.030, 0.04), (0.0, 0.065)], 7, 654 + k, LEGNO, 0.2, 0.0).posa((0.12 * np.sin(k * 2.4) * (k > 0), 0.24 + 0.02 * (k == 0), 0.12 * np.cos(k * 2.4) * (k > 0)), (40 * k, 0, 60)) for k in range(6)]).posa((1.28, 0, 0.12)); _legno_bruno(M); return M.finisci(0.05, parla="mucchio, legna")


def mucchio_giare():
    """Le giare dell'acqua, sempre piene: qui si sa perché. Un secchio, una mestola, un lume."""
    M = Mucchio(); M += [giara(1.06, 660, True, a=0.55).posa((-0.62, 0, -0.02)), giara(0.86, 661, True, a=0.30).posa((0.12, 0, -0.08), (0, 60, 0)), giara(0.52, 662, False, a=0.75).posa((-0.18, 0, 0.42), (0, 100, 0)), secchia(663, 0.19, 0.34).posa((0.55, 0, 0.36)), cesta(0.26, 0.24, 664, [uovo(0.055, 665 + k, 0.0 if k % 2 else 0.6).posa((0.10 * np.sin(k * 2.1), 0.14, 0.10 * np.cos(k * 2.1)), (60, 70 * k, 0)) for k in range(4)]).posa((0.98, 0, 0.0)), lume_piccolo(670, 0.13).posa((0.98, 0.52, 0.02))]
    M += tronco([(0.98, 0.0, -0.30), (0.98, 0.9, -0.26), (0.98, 1.05, 0.02)], [0.022, 0.018, 0.014], 671, 5, 0.3, 0.05, ("taglio", "punta"), 0.0); M += corda([(0.98, 1.05, 0.02), (0.98, 0.70, 0.02)], 0.007, 672, 3, 0.3); M.lume((0.90, 0.55, 0.36), 2.8, 1.1, 0.1); _legno_bruno(M); return M.finisci(0.05, parla="mucchio, giare")


def filo(nome, lungo, pancia, quanti, seme):
    """Un filo teso da una casa all'altra: corda vera, che pende, e fra un lume e l'altro una penna di stoffa. I capi stanno a y = 0, in x = ± lungo / 2; lo fa dondolare lo shader (`dondola`).
    I lumi non sono qui dentro: sono tutti uguali (`fenice_lume`), e li appende lo script in una volta sola dove dice il punto annotato (x, y, misura)."""
    M = Mucchio(); rng = np.random.default_rng(seme); P = lambda q: np.stack([(np.asarray(q, float) - 0.5) * lungo, -pancia * 4 * np.asarray(q, float) * (1 - np.asarray(q, float)), 0 * np.asarray(q, float)], -1); lungi = borgo.leggera(); n = max(9, int(lungo / (0.8 if not lungi else 1.6)))
    with borgo.per_davvero():                                                                                      # anche nella copia leggera la corda si vede: senza, i lumi stanno in aria
        M += corda(P(np.linspace(0, 1, n)), 0.017 if not lungi else 0.022, seme, 5 if not lungi else 3, 0.8, a=0.75)
    for k in range(quanti):
        q = (k + 0.5) / quanti + rng.uniform(-0.012, 0.012); c = P(q); r = rng.uniform(0.150, 0.205); l = rng.uniform(0.10, 0.30); u = c - V(0, l + 1.45 * r, 0); annota("appesi", nome, (u[0], u[1], r / 0.17)); M += corda([c, c - V(0, l + 0.04, 0)], 0.007, seme + k, 3, 0.4, a=0.75)
        for j in (0.32, 0.68) if k + 1 < quanti else ():
            c2 = P(q + j / quanti); p = penna(rng.uniform(0.34, 0.46), 0.13, seme * 3 + 2 * k + int(j * 3), 5, 0.004, 0.10, 0.45, 0.60, (0, 1), 0.0, 0.004, 0, STOFFA, (0, 0), 0, 0, True, 1).copia(a=(0.0, 0.25, 0.5, 0.75)[int(rng.integers(4))]); M += al_vento(p).posa((0, 0, 0), (90, 0, 0)).posa(c2, (0, rng.uniform(-35, 35), 0))
        M.lume(u - V(0, 0, 0.30), 1.6, 0.5, 0.05); M.lume(u + V(0, 0, 0.30), 1.6, 0.5, 0.05)
    return M.finisci(0.05, terra=False, parla="filo")


def lume_solo():
    """Il lume dei fili, quello che lo script appende tante volte (MultiMesh)."""
    M = Mucchio(); M += lume_carta(0.17, 800); return M.finisci(0.012, terra=False, togli=False, parla="lume")


def ronda():
    """Un tratto del sentiero di ronda, dalla parte del villaggio (-z): assi posate su rami infissi nelle mura, una corda per ringhiera, e quel che chi veglia ha lasciato lì."""
    M = Mucchio(); rng = np.random.default_rng(700); su = _sulle_mura; y = 2.86
    for k in range(3):
        x = -1.45 + 1.45 * k + rng.uniform(-0.1, 0.1); M += [tronco(su([(x, y - 0.14, -0.20), (x + 0.03, y - 0.10, -0.80), (x, y - 0.08, -1.34)]), [0.095, 0.085, 0.075], 701 + k, 7, 0.45, 0.10, ("niente", "taglio"), 0.4), tronco(su([(x + 0.05, y - 1.02, -0.38), (x + 0.02, y - 0.52, -0.78), (x, y - 0.10, -1.12)]), [0.075, 0.070, 0.060], 705 + k, 6, 0.45, 0.12, ("niente", "niente"), 0.2), tronco(su([(x + 0.12, y - 0.22, -1.28), (x + 0.13, y + 0.5, -1.30), (x + 0.10, y + 0.98, -1.27)]), [0.050, 0.044, 0.040], 709 + k, 6, 0.4, 0.09, ("taglio", "taglio"), 0.2)]
    for k in range(4):
        q = asse((1.0, 0.026, 0.108), 715 + k, a=0.45 + 0.12 * rng.random(), tratti=4); q.p[:, 0] *= 2.06 + rng.uniform(-0.05, 0.08); M += q.posa((rng.uniform(-0.05, 0.05), y + rng.uniform(-0.008, 0.012), -0.52 - 0.232 * k), (0, rng.uniform(-0.8, 0.8), 0)).piega(su)
    for h, cade in ((0.90, 0.10), (0.48, 0.13)):
        xs = np.linspace(-2.0, 2.0, 13); M += corda(su(np.stack([xs, y + h - cade * np.abs(np.sin((xs + 1.45 - 0.1) / 1.45 * np.pi)), np.full(13, -1.30)], 1)), 0.021, 720, 5, 0.34)
    M += [secchia(721, 0.16, 0.26).posa(su([(0.72, y + 0.03, -0.72)])[0]), lancia(1.9, 722, 0.0).posa((0, 0, 0), (-9, 0, 4)).posa(su([(-0.62, y + 0.03, -0.62)])[0])]; _legno_bruno(M); return M.finisci(0.06, terra=False, parla="ronda")


# ------------------------------------------------------------------ la pagoda: la coda
def _a_gradi(G, g):
    """Il punto del giro di una parete che sta a tanti gradi dalla facciata (positivi verso +x)."""
    s = np.linspace(0, G.L, 2000); x, z, *_ = G(s); return float(s[np.argmin(np.abs((np.arctan2(x, z) - np.radians(g) + np.pi) % (2 * np.pi) - np.pi))])


class Gonna:
    """Un tetto tutt'attorno a una torre: due ali che la abbracciano, si toccano davanti e finiscono dietro. `r0`, `y0`: dove comincia, contro la parete di sopra; `largo`: quanto sporge; `scende`:
    di quanto; `punte`: quanto si alzano le punte delle ali, ai fianchi. u sono metri attorno (misurati a mezza falda, zero davanti), v metri verso l'orlo."""
    def __init__(self, r0, y0, largo, scende, punte=0.7):
        self.r0, self.y0, self.L, self.H, self.pu = r0, y0, largo, scende, punte; self.R = r0 + largo * 0.6

    def __call__(self, u, v):
        g = np.asarray(u, float) / self.R; v = np.asarray(v, float); t = v / self.L; fianco = np.exp(-((np.abs((g + np.pi) % (2 * np.pi) - np.pi) - 1.72) / 0.62) ** 2); r = np.maximum(self.r0 + v * (1 + 0.13 * fianco * np.clip(t, 0, 2)), 0.02); tt = np.clip(t, -0.2, 1.5)
        y = self.y0 - self.H * (1 - np.sign(1 - tt) * np.abs(1 - tt) ** 1.6) + self.pu * fianco * np.clip(tt, 0, 2) ** 2.4 + 0.10 * np.clip(tt - 0.8, 0, 1); return np.stack([r * np.sin(g), y, r * np.cos(g)], -1)

    def giro(self):
        return 2 * np.pi * self.R


def penne_attorno(S, seme, file, piega=24.0, eta=(0.0, 0.84), rotte=0.06, vecchie=0.06):
    """Le file di penne di una gonna: `file` = [(da dove, lunghezza, quanto si coprono, quante per ala, righe, (a in base, a in punta)), …] dall'orlo in su (si coprono: 1 = si toccano, 1.2 = una
    sull'altra di un quinto). Pendono verso il dietro di `piega` gradi, come quelle di un'ala."""
    es = []; rng = np.random.default_rng(seme + 90); meta = S.giro() / 2
    for i, (v0, l, w, n, righe, a) in enumerate(file):
        w = w * meta / n
        for lato in (-1, 1):
            for k in range(n):
                x = (k + 0.5 * (i % 2) + 0.35) / n; u = lato * meta * (0.012 + 0.99 * x) - lato * l * 0.5 * np.sin(np.radians(piega)); g = lato * piega * (0.35 + 0.65 * liscio(0.0, 0.25, x)) * liscio(1.05, 0.85, x) + rng.normal(0, 1.8)
                p = penna(l * rng.uniform(0.95, 1.06) * (1 + 0.16 * np.exp(-((x - 0.55) / 0.18) ** 2) * (i == 0)), w, seme * 700 + i * 80 + k + 40 * (lato > 0), righe, 0.055 if i == 0 else 0.045, 0.21, 0.40, 0.66, (0.5, 1.0), 0.05, 0.034, 0.0 if i == 0 else 0.0, COCCIO, a, (0.05 + 0.12 * rng.random() ** 2) * (i == 0), 0, i == 0, 2, 0.38, 0.3 if i == 0 else 0.0, rng.uniform(0.74, 0.92) if rng.random() < rotte else 0.0)
                es.append(posa_su(p, S, u, v0 + rng.uniform(-0.03, 0.03), g, 0.03 + 0.05 * i + rng.uniform(0, 0.012), 0.12, (None, 0.0, float(S(np.array([0.0]), np.array([v0]))[0][1]) - 3.0, 0.0)).copia(s=rng.uniform(0.86, 0.99) if rng.random() < vecchie else rng.uniform(*eta)))
    return es


def sotto_gonna(S, seme, travetti=16, da=0.0):
    """Le tavole su cui posano le penne, viste da sopra e da sotto, e i travetti che le reggono."""
    U, W = np.meshgrid(np.linspace(0, S.giro(), 29), np.linspace(da, S.L * 0.86, 5), indexing="ij"); P = S(U.ravel(), W.ravel()).reshape(29, 5, 3); uv = np.stack([U * 0.5, W + 12], -1); es = [griglia(P - V(0, 0.03, 0), uv, m=TAVOLA, a=0.85, k=0.6, s=0.4).orienta(V(0, 1, 0)), griglia(P - V(0, 0.08, 0), uv, m=TAVOLA, a=0.7, k=0.8, s=0.5).orienta(V(0, -1, 0))]; rng = np.random.default_rng(seme)
    for k in range(travetti):
        u = S.giro() * (k + 0.5) / travetti; v = np.array([max(da, 0.2), S.L * 0.5, S.L * rng.uniform(0.90, 0.97)]); es.append(tronco(S(np.full(3, u), v) - V(0, 0.16, 0), [0.075, 0.072, 0.062], seme * 60 + k, 6, 0.9, 0.05, ("niente", "taglio"), 0.35))
    return es


def braciere(M, c, seme, alto=1.15):
    """Un braciere di bronzo: tre zampe d'uccello, una coppa, la brace."""
    c = V(*c); M += tornito([(0.05, alto - 0.40), (0.20, alto - 0.36), (0.37, alto - 0.18), (0.42, alto), (0.45, alto + 0.03), (0.40, alto + 0.02), (0.34, alto - 0.12), (0.0, alto - 0.14)], 14, seme, ORO, [0.6, 0.6, 0.5, 0.35, 0.2, 0.5, 0.9, 0.9], 0.01).posa(c)
    for k in range(3):
        g = 2 * np.pi * k / 3 + 0.5; d = V(np.sin(g), 0, np.cos(g)); M += tronco([c + d * 0.20 + V(0, alto - 0.34, 0), c + d * 0.34 + V(0, alto * 0.52, 0), c + d * 0.22 + V(0, alto * 0.22, 0), c + d * 0.36 + V(0, 0.03, 0)], [0.070, 0.056, 0.048, 0.055], seme + k, 6, 0.24, 0.0, ("niente", "punta"), 0.0, ORO).copia(a=0.45)
        for l in (-1, 0, 1):
            e = V(np.sin(g + 0.55 * l), 0, np.cos(g + 0.55 * l)); M += tronco([c + d * 0.32 + V(0, 0.05, 0), c + d * 0.34 + e * 0.10 + V(0, 0.045, 0), c + d * 0.34 + e * 0.17 + V(0, 0.005, 0)], [0.042, 0.034, 0.008], seme + 9 + k, 5, 0.12, 0.0, ("niente", "punta"), 0.0, ORO).copia(a=0.45)
    M += tornito([(0.36, alto - 0.08), (0.26, alto - 0.01), (0.12, alto + 0.05), (0.0, alto + 0.07)], 11, seme, CARBONE, 1.0, 0.05).posa(c); rng = np.random.default_rng(seme)
    for k in range(5):
        g, q = rng.uniform(0, 6.28), rng.uniform(0.04, 0.24); M += tornito([(0.0, 0.0), (0.07, 0.0), (0.05, 0.055), (0.0, 0.07)], 5, seme + k, LUCE, rng.uniform(0.1, 0.5), 0.15).posa(c + V(q * np.sin(g), alto + 0.02, q * np.cos(g)))
    M.lume(c + V(0, alto + 0.35, 0), 3.4, 1.0, 0.15)


def portone(M, sx, larga, z, seme, apre=(0.0, 19.0)):
    """Un portone tondo a due battenti: tavole vecchie e scure, e intagliata sopra, mezza per parte, una coda aperta a ventaglio: penne laccate coll'orlo d'oro e l'occhio di rame. `apre`: di
    quanti gradi è rimasto aperto ogni battente (verso dentro)."""
    r = larga + 0.02; cy = 1.22
    for l, ap in zip((-1, 1), apre):
        N = []
        for k in range(6):                                                                                                                       # le tavole
            x = 0.014 + 0.226 * (k + 0.5); su = cy + np.sqrt(max(r * r - (x + 0.05) ** 2, 0.06)); N.append(asse((0.109, 0.030, (su - 0.07) / 2), seme + k + 9 * (l > 0), 0.010, 0.004, TAVOLA, 0.80 + 0.12 * ((k * 5 + l) % 3), 5).posa((0, 0, 0), (90, 0, 0)).posa((l * x, (su + 0.07) / 2, 0)))
        N.append(asse((r / 2 - 0.02, 0.022, 0.085), seme + 20 + l, 0.010, 0.0, LACCA, 0.0).posa((0, 0, 0), (90, 0, 0)).posa((l * (r / 2 + 0.01), 0.19, 0.045)))         # lo zoccolo
        for k, g in enumerate((70.0, 49.0, 28.0, 8.5)):                                                                                          # le penne: quelle di mezzo stanno sopra
            d = V(np.sin(np.radians(g)), np.cos(np.radians(g)), 0); o = V(0.085, 0.36, 0); v = o - V(0, cy, 0); b_ = d @ v; lungo = -b_ + np.sqrt(b_ * b_ - v @ v + (r - 0.09) ** 2); zz = 0.046 + 0.014 * k
            N.append(penna(lungo, 0.36 + 0.055 * (lungo - 1.0), seme * 7 + k + 5 * (l > 0), 9, 0.030, 0.16, 0.36, 0.26, (0, 1), 0.03, 0.026, 0.0, LACCA, (0.25, 0.25) if k % 2 else (0.0, 0.0), 0.0, 0.0, False, 2, 0.35).posa((0, 0, 0), (90, 0, 0)).posa(o * V(l, 1, 1) + V(0, 0, zz), (0, 0, 180 - l * g)))
            q = o + d * lungo * 0.80; gi = ruota((0, 0, -l * g)) @ ruota((90, 0, 0)); N += [tornito([(0.0, 0.026), (0.082, 0.022), (0.106, 0.0)], 12, seme + 30 + k, ORO, 0.15, 0.0, schiaccia=(1, 1.5)).posa(q * V(l, 1, 1) + V(0, 0, zz + 0.022), gi), tornito([(0.0, 0.030), (0.036, 0.025), (0.056, 0.0)], 9, seme + 40 + k, RAME, 0.95, 0.0, schiaccia=(1, 1.5)).posa(q * V(l, 1, 1) + V(0, 0, zz + 0.042), gi)]
        for y in (0.62, 1.86):                                                                                                                   # le bandelle dei cardini
            N += [asse((0.155, 0.010, 0.045), seme + 50, 0.004, 0.0, FERRO, 0.4).posa((0, 0, 0), (90, 0, 0)).posa((l * (r - 0.155 - (0.0 if y < 1.5 else 0.10)), y, 0.040))] + [chiodo((l * (r - 0.06 - 0.10 * j - (0.0 if y < 1.5 else 0.10)), y, 0.052), (0, 0, 1), 0.024, seme + j) for j in range(3)]
        e = np.linspace(0, 2 * np.pi, 13); c = V(l * 0.155, 1.13, 0.155); N += [tornito([(0.0, 0.070), (0.034, 0.060), (0.062, 0.022), (0.078, 0.0)], 10, seme + 60, ORO, 0.35, 0.0).posa(c + V(0, 0.105, -0.055), (90, 0, 0)), tronco(np.stack([c[0] + 0.100 * np.sin(e), c[1] + 0.100 * np.cos(e) - 0.004, c[2] + 0.030 - 0.012 * np.cos(e)], 1), [0.0145] * 13, seme + 61, 6, 0.06, 0.0, ("niente", "niente"), 0.0, ORO, tondo=True).copia(a=0.2)]      # l'anello
        M += [q.posa((-l * r, 0, 0)).posa((l * r, 0, 0), (0, -l * ap, 0)).posa((sx, 0, z)) for q in N]
    M += [cero(0.26, seme + 70, 0.040).posa((sx + 0.30, 0.07, z - 0.72)), cero(0.17, seme + 71, 0.036).posa((sx + 0.44, 0.07, z - 0.62))]; M.lume((sx + 0.30, 0.55, z - 0.55), 2.6, 1.0, 0.05)


def pagoda():
    """La pagoda è la coda: tre piani di nido, uno sull'altro, e a ogni piano due ali che lo abbracciano. In cima il nido di rame da cui si apre il ventaglio (`ventaglio`, un pezzo a parte che gira
    col vento). Davanti, i gradini consumati, i due bracieri coi piedi d'uccello, i drappi, la rastrelliera di chi si allena."""
    M = Mucchio(); piani = [(3.95, 3.20, 0.32, 3.45, 41, 1.75, 6), (2.80, 2.30, 4.85, 2.55, 42, 1.90, 4), (1.82, 1.50, 8.35, 2.05, 43, 1.70, 3)]
    for i, (h, tondo, y0, alta, seme, passo, file) in enumerate(piani):
        G = Giro(h, h, tondo); s = lambda g: _a_gradi(G, g); r = (0.60, 0.50, 0.40)[i]; yy = (1.85, 1.55, 1.25)[i]; lati = ((-44, 44, -96, 96, 180) if i == 0 else ((-68, 68, 180) if i == 1 else (-80, 80)))
        vani = [(s(0.0), 1.30, 1.36, 1.36) if i == 0 else (s(0.0), yy, (0, 0.78, 0.56)[i], (0, 0.78, 0.56)[i])] + [(s(g), yy, r, r) for g in lati]
        P = Parete(G, alta, seme, vani, passo, file, 0.245 - 0.02 * i, 0.180 - 0.01 * i, 0.125 - 0.035 * i, lati=7 if i == 0 else 6, grana=(0.27, 0.19) if i == 0 else (0.34, 0.24)); N = Mucchio()
        if i == 0:
            z = _guscio(N, G, P, (0.0, 1.34, 2.68), [(v[0], v[1], v[2] - 0.05) for v in vani[1:]], _fessure(P, 9, seme, 0.5, 3.0), seme, False); portone(N, 0.0, 1.34, z - 0.17, 480)
        else:
            for k, v in enumerate(vani):
                finestra(G, v[0], v[1], v[2] - 0.05, seme * 5 + k, 0.06, (2, 2), 1.0, N)
            N += P.argilla(); N += P.legni()
        for x in N.pezzi:
            x.p = x.p + V(0, y0, 0)
        M += N.pezzi; M.lumi += [(a + V(0, y0, 0), *b) for a, *b in N.lumi]; M.conta("piano %d" % (i + 1))
    # le gonne
    S1, S2, S3 = Gonna(2.70, 5.55, 3.15, 1.85, 0.95), Gonna(1.72, 9.00, 2.55, 1.60, 0.85), Gonna(0.05, 12.05, 3.05, 1.95, 0.65)
    M += penne_attorno(S1, 44, [(2.02, 1.66, 1.14, 17, 6, (0.46, 1.0)), (1.22, 1.46, 1.18, 15, 5, (0.28, 0.90)), (0.55, 1.30, 1.22, 13, 4, (0.12, 0.46)), (-0.06, 1.16, 1.24, 11, 4, (0.0, 0.24))]) + sotto_gonna(S1, 45, 15); M.conta("ali 1")
    M += penne_attorno(S2, 46, [(1.48, 1.46, 1.14, 13, 5, (0.46, 1.0)), (0.72, 1.34, 1.20, 11, 4, (0.24, 0.86)), (-0.06, 1.26, 1.24, 9, 4, (0.04, 0.40))]) + sotto_gonna(S2, 47, 11); M.conta("ali 2")
    M += penne_attorno(S3, 48, [(1.88, 1.46, 1.14, 11, 5, (0.46, 1.0)), (1.00, 1.42, 1.20, 9, 4, (0.22, 0.84)), (0.16, 1.36, 1.26, 6, 4, (0.0, 0.36))]) + sotto_gonna(S3, 49, 9, 0.3); M.conta("ali 3")
    for S, seme, n in ((S1, 50, 5), (S2, 51, 4), (S3, 52, 4)):                                                                                 # dove le ali si toccano, davanti: le scaglie della schiena, e un ciuffo
        for k in range(n):
            v = S.L * (0.80 - 0.80 * k / n); M += posa_su(penna(1.05, 0.80, seme * 9 + k, 6, 0.055, 0.0, 0.42, 0.72, (0.35, 1.0), 0.03, 0.05, 0.30, COCCIO, (0.05, 0.95 - 0.5 * k / n), 0.05, 0, True, 2).copia(s=0.15 * k), S, 0.0, v, 0.0, 0.24, 0.05, (None, 0.0, 0.0, 0.0))
    # il nido di rame in cima, dove sta piantato il ventaglio
    cima = 12.0
    for k in range(13):
        g = np.linspace(0, 3.4 + 0.5 * (k % 3), 10) + k * 1.9; h = k / 12; r = 0.50 + 0.16 * np.sin(np.pi * h * 0.75) + 0.02 * np.sin(k * 2.0); M += tronco(np.stack([r * np.sin(g), cima - 0.22 + 0.58 * h + 0.035 * np.sin(2 * g + k), r * np.cos(g)], 1), [0.070] * 10, 530 + k, 5, 0.34, 0.04, ("punta", "punta"), 0.0, RAME).copia(a=0.25 + 0.4 * (k % 2))
    M += tornito([(0.46, cima - 0.2), (0.30, cima + 0.05), (0.16, cima + 0.18), (0.13, cima + 0.42), (0.0, cima + 0.44)], 12, 540, RAME, 0.55, 0.02); annota("ventaglio", "fenice_pagoda", (0, cima + 0.38, 0)); M.conta("nido di rame")
    # lo zoccolo e i gradini
    for k in range(17):
        g = 2 * np.pi * (k + 0.5) / 17; w = np.pi * 4.45 / 17 * 0.985
        if abs((np.degrees(g) + 180) % 360 - 180) > 24:
            M += pietra([(-w, -0.65), (w, -0.65), (w * 1.09, 0.20), (0.0, 0.26), (-w * 1.09, 0.20)], 0.36, 0.05, 550 + k, a=0.25 + 0.04 * (k % 5), giu=0.05).posa((4.22 * np.sin(g), 0, 4.22 * np.cos(g)), (0, np.degrees(g), 0))
    for k, (h, zz, w) in enumerate(((0.12, 5.02, 1.95), (0.24, 4.70, 1.80), (0.36, 4.36, 1.66))):
        for l in (-1, 0, 1):
            M += pietra([(-w / 3 * 0.99, -0.55), (w / 3 * 0.99, -0.55), (w / 3 * 0.99, 0.17 - 0.03 * abs(l)), (-w / 3 * 0.99, 0.17 - 0.03 * abs(l))], h, 0.04, 570 + k * 3 + l, a=0.20 + 0.1 * ((k + l) % 3), passo=0.4).posa((l * w * 2 / 3, 0, zz), (0, 0, 0))
    # i bracieri, i drappi, la rastrelliera
    braciere(M, (-2.35, 0, 4.72), 580); braciere(M, (2.35, 0, 4.72), 584); M.conta("base")
    for l in (-1, 1):
        g = 31.0 * l; b = V(5.32 * np.sin(np.radians(g)), 3.56, 5.32 * np.cos(np.radians(g))); d = V(np.cos(np.radians(g)), 0, -np.sin(np.radians(g))); n = V(d[2] * -1, 0, d[0]); M += drappo(2.50, 0.74, 590 + l).posa(b, (0, g, 0))
        M += tronco([b + d * 0.52, b + V(0, 0.03, 0), b - d * 0.52], [0.032, 0.036, 0.030], 594 + l, 7, 0.4, 0.06, ("taglio", "taglio"), 0.0); M += [tronco(np.stack([b + d * x + V(0, 0.045 * np.cos(e), 0) + n * 0.045 * np.sin(e) for e in np.linspace(0, 6.283, 7)]), [0.012] * 7, 597 + j, 4, 0.2, 0.0, ("niente", "niente"), 0.0, ORO) for j, x in enumerate((-0.40, 0.0, 0.40))]
    R = V(-3.62, 0.0, 3.42); gi = ruota((0, -44, 0))
    for l in (-1, 1):
        M += [tronco([R + gi @ V(0.62 * l, 0, 0), R + gi @ V(0.62 * l, 0.75, 0.02), R + gi @ V(0.60 * l, 1.52, 0)], [0.050, 0.045, 0.040], 600 + l, 6, 0.4, 0.08, ("taglio", "taglio"), 0.3)]
    M += [tronco([R + gi @ V(-0.72, y, 0.0), R + gi @ V(0.72, y + 0.02, 0.0)], [0.034, 0.034], 604 + int(y * 10), 6, 0.6, 0.05, ("taglio", "taglio"), 0.2) for y in (0.62, 1.38)]
    for k, x in enumerate((-0.42, -0.14, 0.15, 0.43)):                                                                                         # spade di legno a forma di penna
        M += penna(1.35, 0.15, 610 + k, 8, 0.030, 0.10, 0.34, 0.55, (0, 1), 0.0, 0.018, 0.0, TAVOLA, (0.25 + 0.2 * (k % 2), 0.15), 0, 0, True, 1).posa((0, 0, 0), (-84, 0, 0)).posa(R + gi @ V(x, 0.42, 0.10), (0, -44, 0)); M += tronco([R + gi @ V(x, 0.12, 0.17), R + gi @ V(x, 0.45, 0.11)], [0.022, 0.024], 616 + k, 6, 0.2, 0.0, ("taglio", "niente"), 0.0, STOFFA).copia(a=0.0 if k % 2 else 0.5)
    for l in (-1, 1):                                                                                                                          # le campanelle alle punte delle ali
        for S, y_ in ((S1, 0.0), (S2, 0.0)):
            q = S(np.array([l * S.R * 1.68]), np.array([S.L * 1.02]))[0] - V(0, 0.28, 0); M += [tornito([(0.13, 0.0), (0.115, 0.05), (0.085, 0.20), (0.05, 0.27), (0.0, 0.29)], 10, 620, ORO, 0.3, 0.0).posa(q - V(0, 0.30, 0)), corda([q - V(0, 0.02, 0), q + V(0, 0.36, 0)], 0.010, 621, 4, 0.5), tronco([q - V(0, 0.26, 0), q - V(0, 0.46, 0), q - V(0, 0.72, 0)], [0.012, 0.032, 0.022], 622, 5, 0.2, 0.0, ("niente", "taglio"), 0.0, STOFFA).copia(a=0.0)]
    for l in (-1, 1):
        lume_appeso((1.62 * l, 2.72, 4.55), 630 + l, 0.24, 1.05, M, 1.2)
    M.lume((0, 2.6, 5.4), 6.0, 1.0, 0.3); annota("testa", "fenice_pagoda", (0, 4.50, 4.10)); annota("lumi", "fenice_pagoda", (0, 2.6, 5.7)); M.conta("cose"); _legno_bruno(M); return M.finisci(0.11, parla="pagoda")


def ventaglio():
    """Il ventaglio della coda: sette penne di rame alte quattro metri, aperte, sul loro perno. Un pezzo a parte: gira piano col vento (lo fa lo shader, `gira`), e di giorno lampeggia."""
    M = Mucchio(); M += tornito([(0.10, -0.12), (0.17, 0.0), (0.22, 0.12), (0.18, 0.26), (0.10, 0.34), (0.0, 0.35)], 12, 1, ORO, 0.35, 0.0)
    def lama(l, largo, seme, t, coste, su=0.45):                                                                                               # stretta come un calamo in basso, larga in cima
        p = penna(l, largo, seme, 13, 0.034, 0.20, 0.26, 0.34, (0.5, 1.0), 0.025, 0.040, 0.0, RAME, (0.10, 0.30), 0.0, 0.10 * t, True, 4 if coste else 2, 0.18, 0.2, 0.0, 2 if coste else 0, 0.026); k = lambda z: np.clip(z / l, 0, 1)
        return p.piega(lambda x: np.stack([x[:, 0] * (0.30 + 0.70 * liscio(0.22, 0.74, k(x[:, 2]))), x[:, 1] - su * k(x[:, 2]) ** 2.4, x[:, 2]], 1))
    for k in range(7):
        t = k / 3 - 1; l = 4.0 * (1 - 0.20 * abs(t) ** 1.5); g = 60 * t; M += lama(l, 0.74, 640 + k, t, True).posa((0, 0, 0), (-90, 0, 0)).posa((0, 0.16, 0.03 * (k % 2) - 0.015), (0, 0, -g)); s = 0.80; pend = np.degrees(np.arctan(0.45 * 2.4 / l * s ** 1.4))
        o = ruota((0, 0, -g)) @ (ruota((-90, 0, 0)) @ V(0.10 * t * s * s, 0.012 - 0.45 * s ** 2.4, l * s)) + V(0, 0.16, 0.03 * (k % 2) - 0.015); R = ruota((0, 0, -g)) @ ruota((pend, 0, 0))
        for su_ in (1, -1):                                                                                                                    # l'occhio, sulle due facce: un anello d'oro e uno smalto rosso
            n = R @ V(0, 0, su_); q = R @ ruota((90 * su_, 0, 0)); M += [tornito([(0.0, 0.030), (0.150, 0.026), (0.190, 0.0)], 13, 650 + k, ORO, 0.2, 0.0, schiaccia=(1, 1.45)).posa(o + n * (0.020 if su_ < 0 else 0.052), q), tornito([(0.0, 0.034), (0.070, 0.026), (0.100, 0.0)], 9, 651 + k, UOVO, 0.0, 0.0, schiaccia=(1, 1.45)).posa(o + n * (0.042 if su_ < 0 else 0.074), q)]
    for k in range(6):
        g = -50 + 20 * k; M += lama(1.9, 0.50, 660 + k, 0.0, False, 0.18).copia(a=0.25).posa((0, 0, 0), (-88, 0, 0)).posa((0, 0.18, 0.07 if k % 2 else -0.07), (0, 0 if k % 2 else 180, -g if k % 2 else g))
    return M.finisci(0.05, terra=False, parla="ventaglio")


# ------------------------------------------------------------------ la lanterna: un uovo che cova una luce
ALTO_UOVO = 1.62                                          # il mezzo dell'uovo (lo stesso numero sta nello shader: alto_uovo)


def lanterna():
    """Un uovo grande come un cocomero, rosso e maculato, incrinato, stretto da tre artigli di bronzo in cima a un ceppo arso. La luce esce dalle crepe: pezzi di guscio veri, coi vuoti in mezzo.
    Dentro c'è qualcuno (lo shader ne fa l'ombra): quando passi si sveglia. Un pezzo di guscio è caduto ai piedi, con una piuma."""
    M = Mucchio(); rng = np.random.default_rng(12); c = V(0, ALTO_UOVO, 0)
    M += guscio(0.265, 0.345, 5, 17, 0.060, 0.016, (2,)).posa(c); t = np.linspace(-np.pi / 2, np.pi / 2, 10)
    M += tornito([(max(0.245 * np.cos(x) * (1 - 0.14 * np.sin(x)), 0.0), 0.322 * np.sin(x)) for x in t], 16, 1, UOVO, 0.90, 0.0).posa(c); M.conta("uovo")
    # il ceppo: arso, con le radici che stringono la terra, una corda e un nastro
    M += tronco([(0.02, -0.10, 0.0), (0.0, 0.25, 0.01), (-0.02, 0.60, -0.01), (0.015, 0.92, 0.0), (0.0, 1.12, 0.0)], [0.150, 0.128, 0.105, 0.112, 0.135], 21, 10, 0.16, 0.13, ("niente", "taglio"), 0.55)
    for k in range(5):
        g = 2 * np.pi * k / 5 + rng.uniform(-0.3, 0.3); d = V(np.sin(g), 0, np.cos(g)); l = rng.uniform(0.30, 0.46); M += tronco([d * 0.05 + V(0, 0.34, 0), d * 0.15 + V(0, 0.13, 0), d * (0.15 + l * 0.5) + V(0, 0.045, 0) + V(d[2], 0, -d[0]) * 0.05, d * (0.15 + l) + V(0, -0.05, 0)], [0.055, 0.062, 0.044, 0.018], 30 + k, 6, 0.11, 0.10, ("niente", "punta"), 0.45)
    for k in range(3):
        g = np.linspace(0, 2 * np.pi, 13); M += corda([(0.124 * np.sin(q), 0.60 + 0.042 * k + 0.012 * np.sin(q + k), 0.124 * np.cos(q)) for q in g], 0.021, 40 + k, 5, 0.1)
    M += telo(np.array([[(0.05 + u * 0.075 + 0.02 * np.sin(v * 5 + u), 0.62 - v * 0.42, 0.135 + 0.035 * np.sin(v * 4.2) + 0.012 * u) for u in (0.0, 0.5, 1.0)] for v in np.linspace(0, 1, 7)])[:, ::-1], 45, 0.008, STOFFA, 0.0)
    # il nido, e i tre artigli
    for k in range(9):
        g = np.linspace(0, rng.uniform(1.8, 3.6), 8) + rng.uniform(0, 6.28); r = rng.uniform(0.150, 0.215); y = 1.16 + rng.uniform(0, 0.13); M += tronco(np.stack([r * np.sin(g), y + 0.035 * np.sin(g * 1.7 + k), r * np.cos(g)], 1), [0.017] * 8, 50 + k, 5, 0.10, 0.08, ("punta", "punta"), rng.uniform(0.2, 0.8))
    M += tornito([(0.100, 1.02), (0.150, 1.035), (0.162, 1.075), (0.150, 1.115), (0.118, 1.13)], 14, 3, ORO, 0.55, 0.02)
    for k in range(3):                                                                                                                      # le dita: tre falangi, le nocche a scaglie, l'unghia nera
        g = np.radians(120 * k + 60); d = V(np.sin(g), 0, np.cos(g)); q = np.array([(0.100, 1.075), (0.185, 1.085), (0.262, 1.150), (0.300, 1.255), (0.325, 1.375), (0.322, 1.500), (0.306, 1.610)]); r = [0.050, 0.056, 0.046, 0.057, 0.043, 0.050, 0.036]; pt = np.stack([d * a + V(0, y, 0) for a, y in q])
        M += tronco(pt, r, 60 + k, 9, 0.035, 0.0, ("niente", "niente"), 0.0, ORO, tondo=False, schiaccia=1.0).copia(a=0.62); T = Tubo(pt, r, 6); LT = T.s[-1]; X = V(d[2], 0, -d[0]); fo = np.cross(np.gradient(T.p, axis=0), X); fo /= np.linalg.norm(fo, axis=1)[:, None]; fo = fo * np.where((fo * (d * 1.0 - V(0, 0.3, 0))).sum(1) < 0, -1, 1)[:, None]
        def S(u, v, T=T, X=X, fo=fo):
            s = np.asarray(v, float); pr = lambda w: np.stack([np.interp(s, T.s, w[:, i]) for i in range(3)], -1); return pr(T.p) + (np.interp(s, T.s, T.r) + 0.002)[:, None] * (np.sin(u)[:, None] * X + np.cos(u)[:, None] * pr(fo))
        for i in range(9):                                                                                                                  # le piastre sul dorso delle dita
            v = 0.02 + i * (LT - 0.09) / 9; rr = float(np.interp(v, T.s, T.r)); cen = [float(np.interp(v + 0.03, T.s, T.p[:, j])) for j in range(3)]; p = penna(0.085, rr * 2.3, 600 + k * 10 + i, 5, 0.007, 0.05, 0.5, 0.85, (0, 1), 0.0, 0.004, 0.3, ORO, (0.70, 0.25), 0, 0, False, 1); M += posa_su(p.copia(p=p.p * V(1 / rr, 1, 1)), S, 0.0, v, 0.0, 0.0, 0.010, (None,) + tuple(cen))
        u_ = np.array([(0.306, 1.605), (0.300, 1.665), (0.276, 1.730), (0.236, 1.782), (0.196, 1.806)]); M += tronco([d * a + V(0, y, 0) for a, y in u_], [0.043, 0.036, 0.026, 0.015, 0.003], 80 + k, 8, 0.03, 0.0, ("niente", "niente"), 0.0, FERRO, tondo=False).copia(a=0.0, b=0.4)
    M.conta("artigli")
    g_ = guscio(0.265, 0.345, 5, 17, 0.060, 0.016, tuple(i for i in range(17) if i != 2)).copia(a=0.10); g_ = g_.copia(p=g_.p - g_.p.mean(0)); z_ = g_.n.mean(0); g_ = g_.posa((0, 0, 0), verso(z_ / np.linalg.norm(z_)).T); M += unisci([g_, g_.copia(f=g_.f[:, ::-1], n=-g_.n, a=0.7)]).posa((0.33, 0.035, 0.30), (100, 30, 0))
    M += penna(0.34, 0.085, 7, 8, 0.004, 0.22, 0.4, 0.5, (0.1, 1.0), 0.10, 0.006, 0, COCCIO, (0.1, 0.9), 0.05, 0.03, True, 2).posa((-0.30, 0.035, 0.30), (4, 150, 6)); M.pezzi[-1].uv[:, 1] += 10
    M.lume(c + V(0, 0.05, 0.36), 2.6, 0.75, 0.10); M.lume(c + V(0.33, 0.0, -0.2), 2.6, 0.6, 0.10); M.lume(c + V(-0.33, 0.0, -0.2), 2.6, 0.6, 0.10); annota("lumi", "fenice_lanterna", c + V(0, 0.42, 0))
    return M.finisci(0.035, parla="lanterna")


# ------------------------------------------------------------------ il selciato: le penne stanno dentro i ciottoli
def _largo_penna(u, W, mezzo=0.56, base=0.965):
    """Quanto è larga (mezza) una penna del selciato a quel punto della sua lunghezza, da 0 (base) a 1 (punta)."""
    u = np.asarray(u, float); return np.where(u < mezzo, np.sqrt(np.clip(1 - ((u - mezzo) / mezzo * base) ** 2, 0, 1)), np.clip(1 - ((u - mezzo) / (1 - mezzo)) ** 2, 0, 1) ** 0.85) * W


def semi_di_penna(L, W, seme, uso=lambda x, z: 0.0 * x, dove=(0, 0), giro_=0.0, coperto=lambda x, z: np.zeros(np.shape(x), bool), occhio=0.80, sale=0.66, bruna=0.93):
    """I semi di una penna dentro un selciato (`borgo.celle`): il filetto di pietre scure e strette attorno, la costa, le barbe a spina di pesce, in punta l'occhio con quattro o cinque pietre rosse.
    `uso(x, z)`: quanto ci si cammina (0-1): lì il filetto se n'è andato, e tante barbe sono state rifatte coi ciottoli che c'erano. Rende (semi, toni, alti)."""
    rng = np.random.default_rng(seme + 71); g = np.radians(giro_); ca, sa = np.cos(g), np.sin(g); S, T, H = [], [], []
    mondo = lambda q, v: (dove[0] + q * ca + v * sa, dove[1] - q * sa + v * ca)
    def metti(q, v, pietra_, caldo=0.0, h=0.042, lontano=0.0):
        x, z = mondo(q, v)
        if coperto(np.array([x]), np.array([z]))[0] or (lontano and S and np.min(np.hypot(*(np.array(S) - (x, z)).T)) < lontano):
            return False
        S.append((x, z)); T.append(borgo.tono(pietra_, caldo)); H.append(h); return True
    logoro = lambda q, v: float(uso(*(np.array([k]) for k in mondo(q, v)))[0]); vita = lambda v: float(np.clip(1.15 - v / L, 0.25, 1.0))
    # la costa: pietre lunghe e strette, chiare; nei loro giunti di notte corre il filo di brace, e ogni tanto si spegne
    v = 0.16; acceso = rng.random() < 0.8
    while v < L - 0.16:
        if abs(v - occhio * L) > 0.30:
            if rng.random() < 0.22: acceso = not acceso
            metti(rng.uniform(-0.006, 0.006), v, borgo.CHIARA if rng.random() < 0.8 else borgo.SCURA, (0.95 if acceso else 0.10) * vita(v), 0.050)
        v += rng.uniform(0.22, 0.30)
    # l'occhio
    vo = occhio * L; lo, zo = 0.150, 0.195
    if logoro(0, vo) < 0.75:
        metti(0, vo, borgo.CHIARA, 0.5, 0.052)
        for k in range(6):
            e = (k + 0.5) * np.pi / 3
            if rng.random() < 0.86: metti(lo * np.sin(e), vo + zo * np.cos(e), borgo.ROSSA, 0.75, 0.047)
        for k in range(9):
            e = (k + rng.uniform(-0.15, 0.15)) * 2 * np.pi / 9
            if rng.random() < 0.7: metti((lo + 0.135) * np.sin(e), vo + (zo + 0.135) * np.cos(e), borgo.SCURA if rng.random() < 0.6 else borgo.BRUNA, 0.0, 0.038, 0.10)
    # il filetto: una pietra scura e stretta dietro l'altra, a tratti
    u = np.linspace(0.03, 0.999, 160); w = _largo_penna(u, W) - 0.045
    for l in (-1, 1):
        q = l * np.maximum(w, 0.0); arco = np.concatenate([[0], np.cumsum(np.hypot(np.diff(q), np.diff(u * L)))]); s = rng.uniform(0.02, 0.16); fase = rng.uniform(0, 50)
        while s < arco[-1]:
            qs, vs = np.interp(s, arco, q), np.interp(s, arco, u * L); passo_ = rng.uniform(0.21, 0.30); resta = float(rumore(np.array([[s * 1.1 + fase, seme * 1.7, l * 3.0]]), 1.0, 9)[0]) - 0.55 * logoro(qs, vs)
            if resta > 0.24 and metti(qs, vs, borgo.SCURA, 0.0, 0.032, 0.11):
                dq, dv = np.interp(s + 0.05, arco, q) - np.interp(s - 0.05, arco, q), np.interp(s + 0.05, arco, u * L) - np.interp(s - 0.05, arco, u * L); n = np.hypot(dq, dv) + 1e-9; nq, nv = l * abs(dv) / n, -l * dq / n * (1 if dv >= 0 else -1)
                for verso_, tipo in ((1, None), (-1, borgo.BRUNA)):                                                  # i vicini, che lo stringono
                    x_, y_ = qs + verso_ * nq * 0.104 + dq / n * rng.uniform(-0.02, 0.02), vs + verso_ * nv * 0.104 + dv / n * rng.uniform(-0.02, 0.02)
                    metti(x_, y_, tipo if tipo is not None else rng.choice((borgo.CHIARA, borgo.CHIARA, borgo.AZZURRA)), 0.0, 0.040, 0.085)
            s += passo_
    # le barbe, a coppie dai due lati della costa
    v = 0.05; riga = 0
    while v < L:
        d = rng.uniform(0.205, 0.240)
        for l in (-1, 1):
            q = 0.115 if riga % 2 else 0.205; primo = True
            while True:
                vq = v + sale * q
                if vq > L * 0.985 or q > float(_largo_penna(vq / L, W)) - 0.12:
                    break
                usato = logoro(l * q, vq); quale = borgo.BRUNA if rng.random() < bruna - 0.60 * usato else (borgo.CHIARA if rng.random() < 0.72 else borgo.AZZURRA)
                metti(l * q + rng.uniform(-0.012, 0.012), vq + rng.uniform(-0.010, 0.010), quale, 0.55 * vita(v) if primo and acceso else 0.0, 0.043 - 0.010 * usato, 0.105); q += rng.uniform(0.31, 0.42); primo = False
        v += d; riga += 1
    return S, T, H


def _celle_posate(S, T, H, seme, dentro, uso=lambda x, z: 0.0 * x, mancano=0.022, rotte=0.07, basso=lambda x, z: 1.0 + 0.0 * x, taglio=None):
    """Dai semi alle pietre: chi manca, chi è spezzata, chi si è abbassata. `dentro(x, z)`: la probabilità che lì la pietra ci sia (sul bordo le nostre si perdono in quelle dipinte sul terreno). `taglio`: un poligono fuori dal
    quale non si va (dove il pezzo dopo comincia)."""
    rng = np.random.default_rng(seme + 17); S = borgo.assesta(S, np.array([int(a * 5) not in (borgo.SCURA, borgo.ROSSA) for a in T])); C = borgo.celle(S); cc, hh, tt = [], [], []
    for (x, z), c, h, a in zip(S, C, H, T):
        if borgo.leggera() and a * 5 < 2:
            continue
        c = c if taglio is None or c is None else borgo.ritaglia(c, taglio); p = float(dentro(x, z)); ruba = float(rumore(np.array([[x * 1.3, z * 1.3, seme]]), 1.0, 3)[0])
        if c is None or len(c) < 3 or np.hypot(c[:, 0] - x, c[:, 1] - z).max() > 0.31 or rng.random() > p or (p >= 1 and rng.random() < mancano * (1 + 5 * (ruba > 0.66))):
            continue
        area = 0.5 * abs(np.sum(c[:, 0] * np.roll(c[:, 1], -1) - np.roll(c[:, 0], -1) * c[:, 1])); h = (h + rng.uniform(-0.006, 0.006)) * float(basso(x, z)) - 0.008 * float(uso(np.array([x]), np.array([z]))[0])
        pezzi = borgo.spezza(c, rng) if area > 0.045 and rng.random() < rotte and not borgo.leggera() else [c]
        for i, q in enumerate(pezzi):
            cc.append(q); hh.append(max(h - 0.010 * i, 0.010)); tt.append(a)
    return borgo.selci(cc, hh, tt, seme)


def selciato():
    """La ruota attorno al braciere: due giri di penne DENTRO i ciottoli della piazza, le più vicine sopra le altre. Dove la gente cammina (dalla porta, dai banchi, verso il maestro, e in tondo
    attorno al fuoco) il disegno è consumato: il filetto è sparito e le barbe sono state rifatte coi ciottoli. Sul bordo le pietre si diradano e restano quelle del terreno.
    Qui ce n'è mezza: il disegno è uguale girato di mezzo giro, e chi la posa ne mette due. Il confine passa fra pietra e pietra, perciò non c'è cucitura."""
    M = Mucchio(); rng = np.random.default_rng(77); giri = []
    vie = [((0, 9), (0, 2.2)), ((9.5, 9.0), (1.6, 1.6)), ((-9.5, 9.0), (-1.6, 1.6)), ((9.5, 1.8), (2.2, 0.4)), ((-9.5, 1.8), (-2.2, 0.4))]
    def meta_uso(x, z):
        r = np.hypot(x, z); q = 0.60 * np.exp(-((r - 2.15) / 0.55) ** 2)
        for (a, b), (c, d) in vie:
            v = np.array([c - a, d - b], float); h = np.clip(((x - a) * v[0] + (z - b) * v[1]) / (v @ v), 0, 1); q = np.maximum(q, np.exp(-(np.hypot(x - a - v[0] * h, z - b - v[1] * h) / (0.85 if a == 0 else 0.62)) ** 2))
        return q
    uso = lambda x, z: np.maximum(meta_uso(x, z), meta_uso(-x, -z)); sua = lambda x, z: x * 0.34 + z * 0.94 > 0                                # la metà che si costruisce (il taglio non passa per una strada)
    for (quante, da, a, w, sfasa, varia) in ((12, 1.20, 4.40, 0.70, 0.5, 0.12), (16, 3.35, 7.35, 0.88, 0.0, 0.38)):
        g = [(2 * np.pi * (k + sfasa) / quante + rng.uniform(-0.03, 0.03), da, a + rng.uniform(-varia, varia) - da, w * rng.uniform(0.94, 1.06)) for k in range(quante // 2)]; giri.append(g + [(x + np.pi, *y) for x, *y in g])
    def sta(pen, x, z, largo=0.055):
        g, da, L, W = pen; c, s = np.cos(g), np.sin(g); q, v = x * c - z * s, x * s + z * c - da; u = v / L; return (u > 0.0) & (u < 1.0) & (np.abs(q) < _largo_penna(np.clip(u, 0, 1), W) + largo)
    S, T, H = [], [], []
    def specchia(s, t, h):                                                                                                                    # quel che sta da questa parte, e lo stesso di là
        tiene = [i for i, (x, z) in enumerate(s) if sua(x, z)]
        for l in (1, -1):
            S.extend((l * s[i][0], l * s[i][1]) for i in tiene); T.extend(t[i] for i in tiene); H.extend(h[i] for i in tiene)
    for i, giro_ in enumerate(giri):
        sopra = giri[0] if i else []; s1, t1, h1 = [], [], []
        for k, pen in enumerate(giro_):
            g, da, L, W = pen; s, t, h = semi_di_penna(L, W, 100 * i + k, uso, (da * np.sin(g), da * np.cos(g)), np.degrees(g), lambda x, z, p=sopra: (np.hypot(x, z) < 1.16) | (np.any([sta(q, x, z) for q in p], 0) if p else np.zeros(np.shape(x), bool))); s1 += s; t1 += t; h1 += h
        specchia(s1, t1, h1)
    sp = borgo.semi_sparsi(lambda x, z: (np.hypot(x, z) > 0.7) & (np.hypot(x, z) < 8.0), (-8.0, -8.0), (8.0, 8.0), 0.300, 5, S, 0.165); r = np.random.default_rng(6); s1, t1, h1 = [], [], []
    for x, z in sp:
        s1.append((x, z)); q = r.random(); t1.append(borgo.tono(borgo.CHIARA if q < 0.66 else (borgo.AZZURRA if q < 0.96 - 0.12 * liscio(6.6, 7.4, np.hypot(x, z)) else borgo.BRUNA), 0.7 * liscio(3.4, 1.4, np.hypot(x, z)))); h1.append(r.uniform(0.034, 0.044))
    n = len(S); specchia(s1, t1, h1); sy = np.array(S); vicini = np.zeros(len(S), bool)                                                        # lungo il confine due ciottoli non si pestano
    for i in range(n, len(S)):
        d = np.hypot(sy[:, 0] - sy[i, 0], sy[:, 1] - sy[i, 1]); d[i] = 9; j = int(d.argmin()); vicini[i] = d[j] < 0.15 and (j < n or not sua(*sy[i]) or (j < i and sua(*sy[j])))
    coppia = {tuple(np.round(q, 6)): i for i, q in enumerate(sy)}; via = {i for i in np.where(vicini)[0]}; via |= {coppia.get(tuple(np.round(-sy[i], 6)), i) for i in via}; tiene = [i for i in range(len(S)) if i not in via]; S, T, H = [S[i] for i in tiene], [T[i] for i in tiene], [H[i] for i in tiene]
    M += _celle_posate(S, T, H, 4, lambda x, z: (0.0 if not sua(x, z) else (float(np.hypot(x, z) > 1.05) if np.hypot(x, z) < 6.6 else float(liscio(7.75, 6.6, np.hypot(x, z))) * 0.85)), uso, 0.012, basso=lambda x, z: 1 - 0.62 * liscio(5.8, 7.6, np.hypot(x, z)))
    l = borgo.letto([1.0, 1.7, 2.4, 3.2, 4.1, 5.0, 5.8, 6.4, 7.0, 7.6], lambda x, z: 0.011 - 0.034 * liscio(5.6, 7.0, np.hypot(x, z) + 1.1 * (rumore(np.stack([np.abs(x.ravel()) * 0.7, z.ravel() * np.sign(x.ravel() + 1e-9) * 0.7, 0 * x.ravel()], 1), 1.0, 8).reshape(x.shape) - 0.5)), lambda x, z: liscio(4.6, 1.3, np.hypot(x, z)), 48)
    if len(l.f):
        c = l.p[l.f].mean(1); l.f = l.f[sua(c[:, 0], c[:, 2])]
    M += l; M.lume((0, 1.5, 0), 7.5, 1.0, 0.5)
    return M.finisci(0.06, parla="mezzo selciato", lisce=0, togli=False)


STRADA = 5.45                                             # quanto è lungo un tratto della penna che fa da strada


def viottolo(seme, punta=False, L=STRADA, W=0.92):
    """Le strade sono una penna sola, lunga dalla porta fino al fuoco: qui un tratto (`punta`: l'ultimo, con l'occhio). La costa di pietre chiare in mezzo, e ai lati le barbe, file di pietre brune
    che salgono verso +z, il verso del fuoco, e finiscono sfrangiate fra i ciottoli: nessun contorno. I passi e i carri ne hanno mangiato delle parti, rifatte coi ciottoli che c'erano. I tratti si
    attaccano uno all'altro: ai due capi il taglio è dritto. Di notte lungo la costa corre un filo di brace."""
    M = Mucchio(); rng = np.random.default_rng(seme * 7 + 3); S, T, H = [], [], []; f = rng.uniform(0, 9); sale = 0.72; lib = lambda x, z, d: not S or np.min(np.hypot(*(np.array(S) - (x, z)).T)) > d
    uso = lambda x, z: np.clip(rumore(np.stack([np.ravel(x) * 0.75 + f, np.ravel(z) * 0.42, 0 * np.ravel(x) + seme], 1), 1.0, 11).reshape(np.shape(x)) * 2.4 - 1.12, 0, 1); logoro = lambda x, z: float(uso(np.array([x]), np.array([z]))[0])
    def metti(x, z, pietra_, caldo, h, d=0.0):
        if (d == 0 or lib(x, z, d)) and 0.05 < z + L / 2 < (L - 0.05 if not punta else 9):
            S.append((x, z)); T.append(borgo.tono(pietra_, caldo)); H.append(h)
    larga = lambda v: W * (0.80 + 0.40 * float(rumore(np.array([[v * 1.7 + f, seme * 3.1, 0.0]]), 1.0, 13)[0])) * (1.0 if not punta else float(np.clip(1 - np.clip((v - L * 0.42) / (L * 0.56), 0, 1) ** 2.2, 0, 1)))
    vo = L * 0.76
    if punta:                                                                                                                                  # l'occhio, vicino al fuoco
        metti(0, vo - L / 2, borgo.CHIARA, 0.5, 0.044)
        for k in range(6):
            if k != 4: metti(0.155 * np.sin((k + 0.5) * np.pi / 3), vo - L / 2 + 0.20 * np.cos((k + 0.5) * np.pi / 3), borgo.ROSSA, 0.75, 0.040)
        for k in range(10):
            metti(0.30 * np.sin(k * np.pi / 5), vo - L / 2 + 0.345 * np.cos(k * np.pi / 5), borgo.BRUNA if k % 3 else borgo.SCURA, 0.0, 0.036, 0.10)
    v, acceso = 0.14, rng.random() < 0.7
    while v < L - 0.06:                                                                                                                        # la costa
        if not punta or (abs(v - vo) > 0.42 and v < L - 0.30):
            if rng.random() < 0.20: acceso = not acceso
            metti(rng.uniform(-0.008, 0.008), v - L / 2, borgo.CHIARA if rng.random() < 0.85 else borgo.SCURA, 0.95 if acceso else 0.10, 0.044)
        v += 0.268
    v = -W * sale - 0.10; riga = 0
    while v < L:                                                                                                                               # le barbe: tre file brune, due chiare
        chiara = riga % 5 > 2
        for l in (-1, 1):
            q = 0.125 if riga % 2 else 0.215; primo = True
            while q < larga(v + sale * q) - 0.06:
                x, z = l * q, v + sale * q - L / 2; usato = logoro(x, z); quale = borgo.BRUNA if not chiara and rng.random() < 0.94 - 0.80 * usato else (borgo.CHIARA if chiara or rng.random() < 0.74 else borgo.AZZURRA)
                if rng.random() < 0.05 and not chiara and usato < 0.4: quale = borgo.SCURA
                metti(x + rng.uniform(-0.012, 0.012), z + rng.uniform(-0.010, 0.010), quale, 0.50 if primo and acceso else 0.0, 0.037 - 0.008 * usato, 0.115); q += rng.uniform(0.27, 0.36); primo = False
        v += 0.218; riga += 1
    r = np.random.default_rng(seme + 6); fuori = lambda x, z: float(np.abs(x) - larga(z + L / 2)) - 0.52 * (float(rumore(np.array([[x * 1.4, z * 1.1, f]]), 1.0, 12)[0]) - 0.30) + (max(0.0, z + L / 2 - L * 0.97) if punta else 0.0)
    for x, z in borgo.semi_sparsi(lambda x, z: (np.abs(x) < W + 0.75) & (z > -L / 2) & (z < L / 2 + (0.55 if punta else 0.0)), (-W - 0.8, -L / 2), (W + 0.8, L / 2 + 0.6), 0.285, seme + 9, S, 0.165):
        q = r.random(); S.append((x, z)); T.append(borgo.tono(borgo.CHIARA if q < 0.66 else (borgo.AZZURRA if q < 0.86 else borgo.BRUNA))); H.append(r.uniform(0.024, 0.034))
    box = np.array([(-3, -L / 2 + 0.012), (3, -L / 2 + 0.012), (3, L / 2 + (9 if punta else -0.012)), (-3, L / 2 + (9 if punta else -0.012))])
    M += _celle_posate(S, T, [h * 0.88 for h in H], seme + 40, lambda x, z: float(np.clip(1.15 - fuori(x, z) / 0.30, 0, 1)), uso, 0.022, 0.08, basso=lambda x, z: 1 - 0.55 * float(np.clip(fuori(x, z) / 0.35 + 0.4, 0, 1)), taglio=box)
    return M.finisci(0.06, parla="viottolo %d" % seme, lisce=0, togli=False)


# ------------------------------------------------------------------ le mura: l'orlo del nido
RAGGIO_MURA = 40.0
TRATTO = 2 * np.pi * RAGGIO_MURA / 64                     # quanto è lungo un tratto


def _sulle_mura(P):
    """Dal dritto (x lungo le mura, z in fuori) alla curva del giro, col mezzo del tratto nell'origine."""
    P = np.asarray(P, float); g = P[:, 0] / RAGGIO_MURA; r = RAGGIO_MURA + P[:, 2]; return np.stack([r * np.sin(g), P[:, 1], r * np.cos(g) - RAGGIO_MURA], 1)


def piuma(lunga=1.0, larga=0.24, seme=0):
    """Una piuma vera, della fenice: morbida, sottile, e di notte ancora accesa."""
    p = penna(lunga, larga, seme, 13, 0.006, 0.18, 0.42, 0.42, (0.05, 1.0), 0.16, 0.010, 0, COCCIO, (0.05, 1.0), 0.10 * lunga, 0.12 * lunga, True, 3, 0.35, 0.3); p.uv[:, 1] += 10; p.uv[:, 0] = np.where(p.uv[:, 0] > 2, p.uv[:, 0] - 5, p.uv[:, 0])
    return p + tronco([(0, -0.004, -0.16 * lunga), (0, 0.004, 0.0), (0, 0.010, 0.3 * lunga)], [0.007, 0.010, 0.006], seme, 5, 0.1, 0.0, ("punta", "niente"), 0.0, STOFFA).copia(a=0.5)


def foglia(l=0.13, a=0.3, seme=0):
    """Una foglia di rampicante: tre lobi appuntiti e l'attacco a cuore, piegata sulla costa. Il dritto verso +y, la punta verso +z. (Nelle copie leggere ne restano quattro triangoli.)"""
    rng = np.random.default_rng(seme); s = rng.random(); k_ = rng.uniform(0.86, 1.12)
    if borgo.leggera():
        w = l * 0.46; P = np.array([(0, 0, 0), (-w, 0.10 * l, 0.30 * l), (-w * 0.52, 0.03 * l, 0.62 * l), (0, -0.02 * l, l), (w * 0.52, 0.03 * l, 0.62 * l), (w, 0.10 * l, 0.30 * l)])
        return Pezzo(P, [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5)], P[:, [0, 2]], m=FOGLIA, a=np.clip(a + np.array([-0.05, 0.05, 0.05, 0.16, 0.05, 0.05]), 0, 1), b=np.array([0.2, 0.6, 0.5, 0.7, 0.5, 0.6]), s=s).orienta(V(0, 1, 0))
    d = np.array([(0.0, 0.07), (0.17, -0.05), (0.33, 0.06), (0.56, 0.30), (0.29, 0.43), (0.21, 0.64), (0.0, 1.0)]); d = np.vstack([d, d[1:-1][::-1] * V(-1, 1, 1)[:2]]) * V(k_, 1, 1)[:2]; x = np.vstack([[(0.0, 0.34)], d]); n = len(d)
    y = 0.24 * np.abs(x[:, 0]) - 0.17 * x[:, 1] ** 2 + rng.uniform(-0.10, 0.14) * x[:, 0] + 0.02; P = np.stack([x[:, 0], y, x[:, 1]], 1) * l; k = np.arange(n)
    return Pezzo(P, np.stack([0 * k, k + 1, (k + 1) % n + 1], 1), P[:, [0, 2]], m=FOGLIA, a=np.clip(a - 0.05 + 0.20 * np.hypot(x[:, 0], x[:, 1] - 0.30), 0, 1), b=np.clip(0.25 + 0.55 * np.hypot(x[:, 0], x[:, 1]), 0, 1), s=s).orienta(V(0, 1, 0))


def rampicante(sopra, x0, alto, seme, su=lambda q: q, foglie=62, fuori=1.0, rosso=0.55):
    """Un rampicante che sale da terra: un fusto che serpeggia, due o tre rami, foglie a tre punte che in alto si accendono di rosso, e qualche fiore. `sopra(x, y)` dice quanto sporge lì la parete;
    `su` porta (x, y, z) nel mondo; `fuori`: da che parte guarda la parete (+1 = +z, -1 = -z)."""
    rng = np.random.default_rng(seme + 611); es = []; vie = []; n = 9; y = np.linspace(-0.05, alto, n); x = x0 + np.cumsum(np.append(0, rng.normal(0, 0.11, n - 1))) + 0.16 * np.sin(y * 2.3 + rng.uniform(0, 6)); vie.append((x, y, 0.020))
    for _ in range(3):
        i = int(rng.integers(2, n - 2)); l = rng.uniform(0.5, 1.0) * alto * 0.55; k = 6; d = rng.choice((-1, 1)); xx = x[i] + d * np.linspace(0, l * rng.uniform(0.6, 1.0), k) + 0.05 * np.sin(np.linspace(0, 6, k) + rng.uniform(0, 6)); vie.append((xx, y[i] + l * np.linspace(0, 1, k) ** 0.8 * rng.uniform(0.35, 0.8), 0.012))
    for i, (x, y, r) in enumerate(vie):
        P = np.stack([x, y, [fuori * (sopra(a, b) + r) for a, b in zip(x, y)]], 1); es.append(tronco(su(P), np.linspace(r, r * 0.5, len(x)), seme * 10 + i, 4, 0.30, 0.0, ("niente", "niente"), 0.0).copia(a=0.0, s=0.2))
    quante = foglie if not borgo.leggera() else foglie // 3
    for k in range(quante):
        x, y, r = vie[int(rng.choice(len(vie), p=[0.52] + [0.16] * 3))]; h = rng.random() ** 1.15; i = h * (len(x) - 1); sp = 0.150 - 0.095 * h; a, b = np.interp(i, np.arange(len(x)), x) + rng.normal(0, sp), max(0.03, np.interp(i, np.arange(len(x)), y) + rng.normal(0, sp)); l = rng.uniform(0.105, 0.185) * (1.0 - 0.32 * h) * (1.75 if borgo.leggera() else 1.0)
        fo = foglia(l, float(np.clip(0.10 + rosso * (b / max(alto, 0.1)) ** 1.6 + rng.normal(0, 0.10), 0, 0.95)), int(rng.integers(1e6))); z = sopra(a, b) + rng.uniform(0.022, 0.055)
        es.append(fo.posa((0, 0, 0), verso((rng.uniform(-0.8, 0.8), -1.0, 0.28 * fuori), (0, 0.25, fuori))).posa(su(np.array([[a, b, fuori * z]]))[0]))
    for k in range(0 if borgo.leggera() else 5):                                                                      # i fiori: trombette del colore della brace
        x, y, r = vie[k % len(vie)]; i = int(rng.integers(len(x) // 2, len(x))); c = su(np.array([[x[i] + rng.normal(0, 0.05), y[i], fuori * (sopra(x[i], y[i]) + 0.05)]]))[0]; e = np.arange(6) * np.pi / 3; q = np.array([(0, 0, 0)] + [(0.040 * np.sin(v), 0.040 * np.cos(v), 0.075) for v in e]); f = [(0, 1 + j, 1 + (j + 1) % 6) for j in range(6)]
        es.append(unisci([Pezzo(q, f, m=STOFFA, a=0.25, b=np.append(0, np.full(6, 0.6)), s=0.5).orienta(lambda m: m * V(1, 1, 0)), Pezzo(q, f, m=STOFFA, a=0.0, b=0.0, s=0.5, g=1).orienta(lambda m: -m * V(1, 1, 0) + V(0, 0, 0.001))]).posa((0, 0, 0), verso((rng.uniform(-0.4, 0.4), rng.uniform(-0.1, 0.5), fuori))).posa(c))
    return unisci(es)


def tralcio(C, r, seme, giri=2.5, foglie=40, rosso=0.45):
    """Un tralcio che sale girando attorno a un palo, a una corda, a un ramo: `C` la curva di quello che abbraccia, `r` quanto ne sta lontano (metri)."""
    rng = np.random.default_rng(seme + 811); q = Tubo(np.asarray(C, float), [1.0] * len(C), 8).p; n = int(giri * 7) + 2; s = np.linspace(0, 1, n); g = 2 * np.pi * giri * s + rng.uniform(0, 6.28); P = []
    for x, w in zip(s, g):
        c, tg = _su_curva(q, x); a = np.cross(tg, V(0.31, 0.2, 0.93)); a /= np.linalg.norm(a); b = np.cross(tg, a); P.append((c, a * np.cos(w) + b * np.sin(w), tg))
    es = [tronco(np.stack([c + d * r for c, d, _ in P]), np.linspace(0.017, 0.007, n), seme, 4, 0.24, 0.0, ("niente", "niente"), 0.0).copia(a=0.0, s=0.2)]
    for k in range(foglie if not borgo.leggera() else foglie // 3):
        x = rng.random(); c, d, tg = P[int(x * (n - 1))]; fuori = d + np.cross(tg, d) * rng.uniform(-0.9, 0.9); fuori /= np.linalg.norm(fuori); l = rng.uniform(0.10, 0.17) * (1.75 if borgo.leggera() else 1.0)
        es.append(foglia(l, float(np.clip(0.12 + rosso * x ** 1.5 + rng.normal(0, 0.10), 0, 0.95)), int(rng.integers(1e6))).posa((0, 0, 0), verso(V(0, -1, 0) + fuori * 0.5 + V(*rng.normal(0, 0.35, 3)), fuori + V(0, 0.3, 0))).posa(c + fuori * (r + rng.uniform(0.01, 0.06)) + tg * rng.normal(0, 0.06)))
    return es


def drappo(l=2.5, largo=0.74, seme=0, a=0.0, punta=0.25, occhio=0.75, due=False):
    """Uno stendardo di stoffa a forma di penna della coda: appeso nell'origine, scende verso -y e guarda +z. La costa è un cordone cucito, le barbe agli orli sono sfrangiate, in fondo l'occhio
    ricamato d'oro. Col vento si muove tutto insieme (`al_vento`). `due`: ricamato anche di dietro."""
    r = 14; p = penna(l, largo, seme, r, 0.010, 0.05, 0.40, 0.72, (0, 1), 0.10, 0.012, 0.0, STOFFA, (a, a), 0.0, 0.0, True, 3, 0.55, 0.25, 0.0, 4); tinta = p.p[:, 2] > l * 0.80; p.a = np.where(tinta, punta, p.a); es = [p]
    def ricamo(profilo, m, a_, su):                                                                                                         # una figura cucita sopra: il contorno (mezzo) nel piano della penna
        c = np.array(profilo + [(-x, z) for x, z in profilo[::-1] if x > 1e-6], float); n = len(c); q = np.vstack([np.column_stack([c[:, 0], np.full(n, su), c[:, 1]]), [[0, su + 0.004, c[:, 1].mean()]]]); f = np.array([(i, (i + 1) % n, n) for i in range(n)]); return Pezzo(q, f, q[:, [0, 2]] + V(0, 0, 0)[:2], m=m, a=a_, b=0.3, s=0.4).orienta(V(0, 1, 0))
    gl, gw = l / 2.5, largo / 0.74; goccia = lambda w, h, z: [(0.0, z - h * 0.55), (w * 0.55, z - h * 0.42), (w, z - h * 0.10), (w * 0.92, z + h * 0.18), (w * 0.50, z + h * 0.40), (0.0, z + h * 0.52)]
    z = l * 0.70; es += [ricamo(goccia(0.185 * gw, 0.58 * gl, z), ORO, 0.15, 0.030), ricamo(goccia(0.145 * gw, 0.46 * gl, z - 0.01), STOFFA, occhio, 0.036), ricamo(goccia(0.080 * gw, 0.27 * gl, z - 0.03), ORO, 0.30, 0.042), ricamo(goccia(0.046 * gw, 0.16 * gl, z - 0.035), STOFFA, 0.0, 0.048)]
    for k in range(5):                                                                                                                      # le barbe ricamate, a coppie
        for x in (-1, 1):
            q = np.array([(0.012 * x, 0.030, 0.22 + 0.26 * k), (0.15 * x, 0.030, 0.34 + 0.26 * k), (0.27 * x, 0.026, 0.52 + 0.26 * k)]) * V(gw, 1, gl); w = np.array([0.012, 0.016, 0.004]) * gw; es.append(griglia(np.stack([q + np.outer(w, V(0, 0, 1)), q - np.outer(w, V(0, 0, 1))], 1), m=ORO, a=0.25, b=0.4).orienta(V(0, 1, 0)))
    if borgo.leggera():
        es = es[:3]
    if due:
        for x in es[1:]:
            y = x.copia(p=x.p * V(1, -1, 1) - V(0, 0.010, 0)); y.f = x.f[:, ::-1].copy(); y.n = x.n * V(1, -1, 1); es.append(y)
    q = unisci(es).copia(s=(0.21 + 0.37 * seme) % 1.0); q.uv = np.column_stack([q.p[:, 0], q.p[:, 2]]); return al_vento(q, 0.12).posa((0, 0, 0), (90, 0, 0))


def nastro(l=0.7, w=0.055, seme=0, a=0.0):
    """Un nastro legato a un ramo: appeso nell'origine, scende e si muove col vento (`al_vento`)."""
    n = 6; v = np.linspace(0, 1, n); g = seme * 1.7; P = np.stack([np.stack([w * u / 2 * (1 - 0.25 * v) + 0.030 * np.sin(v * 5 + g), -l * v, 0.035 * np.sin(v * 4.2 + g * 2) + 0.012 * u * np.sin(v * 6 + g)], 1) for u in (-1, 1)], 1); q = telo(P, seme, 0.003, STOFFA, a); return al_vento(q)


def paglia_che_esce(sopra, meta, alto, seme, su=lambda q: q, quante=46, fuori=1.0):
    """I fili di paglia dell'impasto che scappano dall'argilla: ognuno un triangolo lungo e storto."""
    if borgo.leggera():
        return borgo.vuoto()
    rng = np.random.default_rng(seme + 77); P, F, A = [], [], []
    while len(P) < quante * 3:
        x, y = rng.uniform(-meta, meta), rng.uniform(0.15, alto); z = sopra(x, y, True)
        if z is None:
            continue
        l, g = rng.uniform(0.10, 0.26), rng.uniform(-1.2, 1.2); d = np.array([np.cos(g) * rng.choice((-1, 1)), np.sin(g) * 0.8 - 0.25, 0]); n = np.array([-d[1], d[0], 0]) * 0.006; k = len(P); P += [(x - n[0], y - n[1], fuori * (z - 0.01)), (x + n[0], y + n[1], fuori * (z - 0.01)), (x + d[0] * l, y + d[1] * l, fuori * (z + rng.uniform(0.03, 0.10)))]; F.append((k, k + 1, k + 2)); A += [rng.uniform(0, 0.4)] * 3
    return Pezzo(su(np.array(P)), F, np.tile([(0, 0), (0.01, 0), (0.005, 0.2)], (quante, 1)), m=PAGLIA, a=np.array(A), b=0.5, s=rng.random()).orienta(V(0, 0, fuori))


def amuleto(seme=0, tipo=0):
    """Quel che la gente infila fra i rami perché il nido tenga: 0 un anello di paglia con tre piume e una campanella, 1 un mazzo di gusci dipinti su uno spago, 2 una treccia con un nastro rosso.
    Appeso nell'origine, scende; guarda +z."""
    rng = np.random.default_rng(seme + 31); es = [corda([(0, 0.02, 0), (0.004, -0.16, 0.012)], 0.007, seme, 4, 0.1)]
    if tipo == 0:
        e = np.linspace(0, 2 * np.pi, 15); es.append(tronco(np.stack([0.115 * np.sin(e), -0.275 - 0.115 * np.cos(e) * -1, 0.02 + 0.006 * np.sin(e * 3)], 1), [0.022] * 15, seme, 6, 0.05, 0.12, ("niente", "niente"), 0.0, PAGLIA, tondo=True)); es.append(corda([(-0.1, -0.27, 0.02), (0.1, -0.29, 0.02)], 0.005, seme + 1, 4, 0.2, STOFFA, 0.0)); es.append(corda([(0.01, -0.17, 0.02), (-0.01, -0.385, 0.02)], 0.005, seme + 2, 4, 0.2, STOFFA, 0.0))
        for k, x in enumerate((-0.075, 0.0, 0.075)):
            p = penna(rng.uniform(0.20, 0.27), 0.062, seme * 5 + k, 8, 0.003, 0.15, 0.42, 0.5, (0.1, 1.0), 0.08, 0.005, 0, COCCIO, (0.05, 1.0), 0.02, rng.uniform(-0.02, 0.02), False, 1); p.uv[:, 1] += 10; es.append(p.posa((0, 0, 0), verso((x * 1.2, -1, 0.10), (0, 0, 1))).posa((x, -0.375 - 0.02 * (x == 0), 0.024)))
        es.append(tornito([(0.0, 0.0), (0.016, -0.004), (0.022, -0.030), (0.032, -0.052)], 9, seme, ORO, 0.5).posa((0, -0.262, 0.024)))
    elif tipo == 1:
        for k in range(4):
            es.append(tornito([(0.0, 0.0), (0.026, 0.010), (0.040, 0.036), (0.036, 0.066), (0.018, 0.092), (0.0, 0.100)], 9, seme + k, UOVO, rng.choice((0.12, 0.55, 0.85))).posa((rng.uniform(-0.03, 0.03), -0.24 - 0.105 * k, 0.03), (rng.uniform(-14, 14), 0, rng.uniform(-16, 16))))
        es.append(corda([(0, -0.15, 0.02), (0.01, -0.62, 0.03)], 0.006, seme, 4, 0.2, STOFFA, 0.0)); es.append(tornito([(0.024, 0), (0.020, 0.05), (0.004, 0.06)], 7, seme, STOFFA, 0.0).posa((0.01, -0.68, 0.03)))
    else:
        for k in (-1, 1):
            y = np.linspace(-0.14, -0.52, 10); es.append(tronco(np.stack([k * 0.018 * np.cos(y * 34), y, 0.02 + 0.012 * np.sin(y * 34) * k], 1), [0.016] * 10, seme + k, 5, 0.05, 0.05, ("niente", "niente"), 0.0, PAGLIA, tondo=True))
        for k in (-1, 1):
            v = np.linspace(0, 1, 5); q = np.stack([np.stack([k * (0.02 + 0.10 * v) + s * 0.020, -0.30 - 0.20 * v ** 1.3, 0.035 + 0.015 * np.sin(v * 5 + s)], 1) for s in (-1, 1)], 1); es.append(telo(q, seme + k, 0.004, STOFFA, 0.0))
    return unisci(es)


def nido_vero(seme=0):
    """Un nido di passeri con le uova, largo una spanna."""
    rng = np.random.default_rng(seme); M = [tornito([(0.05, 0.0), (0.12, 0.02), (0.155, 0.075), (0.135, 0.100), (0.10, 0.075), (0.0, 0.045)], 12, seme, PAGLIA, 0.6, 0.06, onda=lambda g, y: 0.010 * np.sin(g * 9 + y * 90) + 0.006 * np.sin(g * 17 - y * 60))]
    for k in range(9):
        g, h = rng.uniform(0, 6.28), rng.uniform(0.02, 0.09); d = V(np.cos(g), 0.15, -np.sin(g)); c = V(0.145 * np.sin(g), h, 0.145 * np.cos(g)); M.append(tronco([c - d * 0.12, c + d * 0.13], [0.006, 0.004], seme + k, 3, 0.3, 0.0, ("niente", "punta"), 0.0).copia(a=0.0, s=0.8))
    for k, (x, z) in enumerate(((-0.035, 0.02), (0.04, 0.025), (0.0, -0.04))):
        M.append(tornito([(0.0, 0.0), (0.024, 0.012), (0.032, 0.036), (0.022, 0.062), (0.0, 0.072)], 8, seme + k, UOVO, 0.92 - 0.2 * k).posa((x, 0.055, z), (rng.uniform(40, 80), rng.uniform(0, 360), 0)))
    return unisci(M)


def tratto(seme, punte=4):
    """Un tratto di mura: tronchi grossi come un uomo posati attorno ai pali, più lunghi del tratto, così che entrano nei vicini e non c'è cucitura. Uno ogni quattro è bruciato, gli altri sono
    legno grigio e bruno; fra uno e l'altro, in fondo, l'argilla cotta con la sua paglia. In basso muschio e rampicanti; fra i rami la gente ha infilato ciotole di semi, amuleti, un nido vero.
    Le due facce sono diverse: metà dei tratti in gioco è girata al contrario."""
    M = Mucchio(); rng = np.random.default_rng(seme * 131); H = 4.55; meta = TRATTO / 2; su = _sulle_mura; linee = {1: [], -1: []}; pali = []
    for k, x in enumerate((-1.36, -0.02, 1.33)):                                                                                       # i pali: uno verso il villaggio, uno verso fuori
        lato = 1 if (k + seme) % 2 else -1; x += rng.uniform(-0.14, 0.14); r = rng.uniform(0.19, 0.25); pe = rng.uniform(-0.20, 0.20); h = H + rng.uniform(0.05, 0.85); z = lato * 0.24; pali.append((x, pe, r, lato, h))
        M += tronco(su([(x, -0.15, z), (x + pe * 0.4, h * 0.45, z + rng.uniform(-0.05, 0.05)), (x + pe, h, z * 0.6)]), [r, r * 0.92, r * 0.68], seme * 50 + k, 8, 0.62, 0.10, ("niente", "rotto" if rng.random() < 0.6 else "taglio"), [0.0, 0.0, 0.05, 0.75, 1.0] if rng.random() < 0.5 else 0.12)
    conto = seme
    for lato in (1, -1):
        y = 0.24 if lato > 0 else 0.40; fila = 0
        while y < H - 0.02:
            r0 = 0.292 - 0.105 * (y / H) ** 0.8; r = r0 * rng.uniform(0.84, 1.18); a, b = -meta - rng.uniform(0.35, 1.05), meta + rng.uniform(0.35, 1.05)
            if rng.random() < 0.30 and 0 < fila:                                                                                            # qualcuno finisce a metà: si vede la testa
                if rng.random() < 0.5: a = rng.uniform(-0.9, 0.2)
                else: b = rng.uniform(-0.2, 0.9)
            x = np.linspace(a, b, 9); pend = rng.uniform(-0.105, 0.105) * (1 if fila else 0.25); yy = y + pend * x + 0.055 * np.sin(x * rng.uniform(1.0, 2.0) + rng.uniform(0, 6)); zz = lato * (0.40 + 0.085 * np.cos(np.pi * (x / 1.35 + fila + (lato < 0))) + rng.uniform(-0.03, 0.05)); rr = r * (1.10 - 0.30 * np.linspace(0, 1, 9)) if rng.random() < 0.5 else r * (0.80 + 0.30 * np.linspace(0, 1, 9))
            conto += 1; brucia = conto % 4 == 0; arso = 0.97 if brucia else ([0.95, 0.35, 0.0, 0.0, 0.0] if rng.random() < 0.22 else ([0.0, 0.0, 0.0, 0.3, 0.9] if rng.random() < 0.28 else 0.0)); yy = np.maximum(yy, r * 0.5); linee[lato].append((x, yy, zz, rr))
            M += tronco(su(np.stack([x, yy, zz], 1)), rr, seme * 100 + fila * 2 + (lato > 0), 10, 0.52, 0.10, ("rotto" if rng.random() < 0.35 else "taglio", "rotto" if rng.random() < 0.35 else "taglio"), arso, sbieco=(0, rng.uniform(-0.1, 0.45), lato, rng.uniform(0.55, 0.95)))
            y += 2 * r0 + rng.uniform(0.27, 0.44) * (1 - 0.25 * y / H); fila += 1
    for lato in (1, -1):                                                                                                                   # l'orditura: rami storti di traverso, dietro ai tronchi e davanti all'argilla
        for k in range(3):
            x0, y0 = rng.uniform(-meta, meta), rng.uniform(0.2, 2.6); g = np.radians(rng.uniform(28, 74)) * rng.choice((-1, 1)); l = rng.uniform(1.7, 2.9); d = np.array([np.cos(g) * np.sign(g), abs(np.sin(g))]); r = rng.uniform(0.060, 0.115); v = np.linspace(0, 1, 6); x, y = x0 + d[0] * l * v + 0.10 * np.sin(v * 5 + k), np.minimum(y0 + d[1] * l * v + 0.07 * np.sin(v * 7 + k * 2), H - 0.1)
            M += tronco(su(np.stack([x, y, lato * (0.30 + 0.07 * np.sin(v * 6 + rng.uniform(0, 6)))], 1)), np.linspace(r, r * 0.6, 6), seme * 300 + k * 2 + (lato > 0), 6, 0.50, 0.12, ("rotto", "taglio" if rng.random() < 0.5 else "punta"), 0.95 if rng.random() < 0.2 else 0.0)
    M.conta("tronchi")
    def quota(lato, X, Y):                                                                                                                 # l'argilla: si spinge un po' contro i tronchi, e resta in fondo
        Z = np.full(np.shape(X), 0.205)
        for (x, yy, zz, rr) in linee[lato]:
            dentro = (X > x[0]) & (X < x[-1]); yl, zl, rl = (np.interp(X, x, q) for q in (yy, lato * zz, rr)); Z = np.where(dentro, -fondi(-Z, -(zl - rl * 0.10 - ((Y - yl) / (rl * 1.45)) ** 2 * 0.30), 0.06), Z)
        for (x, pe, r, l, h) in pali:
            if l == lato: Z = -fondi(-Z, -(0.27 - ((X - x - pe * Y / h) / 0.30) ** 2 * 0.16), 0.05)
        w = np.stack([np.ravel(X), np.ravel(Y), np.full(np.size(X), 3.0 * lato)], 1); return Z + 0.085 * (rumore(w, 1.9, seme + 5).reshape(np.shape(X)) - 0.5) + 0.045 * (rumore(w, 5.2, seme + 6).reshape(np.shape(X)) - 0.5)
    def sopra(lato):                                                                                                                       # quanto sporge la parete in un punto; `sola`: niente se lì c'è un tronco
        def f(x, y, sola=False):
            z = float(quota(lato, np.array([x]), np.array([y]))[0]); c = z
            for (xl, yy, zz, rr) in linee[lato]:
                if xl[0] < x < xl[-1]:
                    yl, zl, rl = (float(np.interp(x, xl, q)) for q in (yy, lato * zz, rr)); d = abs(y - yl)
                    if d < rl: c = max(c, zl + np.sqrt(rl * rl - d * d))
            return (None if c > z + 0.02 else z) if sola else c
        return f
    xs, ys = np.linspace(-meta - 0.02, meta + 0.02, 19), np.linspace(-0.1, H - 0.10, 27); X, Y = np.meshgrid(xs, ys, indexing="ij")
    for lato in (1, -1):
        Z = quota(lato, X, Y); al_bordo = liscio(meta - 0.42, meta - 0.03, np.abs(X)); Z = Z * (1 - al_bordo) + al_bordo * (0.215 + 0.05 * (rumore(np.stack([0 * Y.ravel(), Y.ravel(), 0 * Y.ravel()], 1), 2.1, 9).reshape(Y.shape) - 0.5)); P = su(np.stack([X.ravel(), Y.ravel(), lato * Z.ravel()], 1)); q = griglia(P.reshape(X.shape + (3,)), np.stack([X, Y], -1), m=ARGILLA, a=np.clip(0.30 * liscio(0.9, 0.0, Y) + 0.30 * liscio(3.2, 4.6, Y), 0, 1), k=1.35, s=0.5); M += q.orienta(V(0, 0, lato)); M += paglia_che_esce(sopra(lato), meta, H - 0.3, seme * 10 + lato, su, 44, lato)
    M += griglia(su([(x, H - 0.12, z) for x in np.linspace(-meta, meta, 6) for z in (-0.42, 0.42)]).reshape(6, 2, 3), m=ARGILLA, a=0.6, k=0.8).orienta(V(0, 1, 0)); M.conta("argilla")
    for k in range(22):                                                                                                                 # l'orlo: rami che scappano da ogni parte
        cima = k < 15; x, y, l = rng.uniform(-meta, meta), rng.uniform(H - 0.8, H + 0.15) if cima else rng.uniform(0.9, H), rng.uniform(0.55, 1.45); la = rng.choice((-1, 1)); d = V(rng.choice((-1, 1)) * rng.uniform(0.5, 1.0), rng.uniform(-0.05, 0.75) if cima else rng.uniform(-0.2, 0.4), la * rng.uniform(0.1, 0.7)); d /= np.linalg.norm(d); a = V(x, y, la * (0.30 if cima else 0.42)); r = rng.uniform(0.022, 0.058) if cima else rng.uniform(0.016, 0.032)
        M += tronco(su([a - d * l * 0.3, a + d * l * 0.25, a + d * l * 0.7 + V(0, rng.uniform(-0.06, 0.16), 0)]), [r, r * 0.9, r * 0.5], seme * 900 + k, 5, 0.42, 0.06, ("niente", "punta"), 0.95 if rng.random() < 0.3 else 0.0)
    M.conta("rami")
    for lato in (1, -1):                                                                                                                  # in basso il verde, e quel che la gente ci ha messo
        s = sopra(lato); x0 = rng.uniform(-1.2, 1.2)
        if (seme + (lato > 0)) % 3 != 1: M += rampicante(s, x0, rng.uniform(1.5, 2.9), seme * 7 + lato, su, 124, lato)
        posti = [(i, l) for i, l in enumerate(linee[lato]) if 1.1 < np.interp(0, l[0], l[1]) < 2.9]
        for k, (i, (xl, yy, zz, rr)) in enumerate(posti[:2]):
            x = float(np.clip(rng.uniform(-1.4, 1.4), xl[0] + 0.3, xl[-1] - 0.3)); yl, zl, rl = (float(np.interp(x, xl, q)) for q in (yy, lato * zz, rr)); cosa = (seme + k * 2 + (lato > 0)) % 4; giu = V(x, yl - rl * 0.55, lato * (zl + rl * 0.86))
            if cosa < 2: M += amuleto(seme * 3 + k + lato, (seme + k + (lato > 0)) % 3).posa((0, 0, 0), (0, 0 if lato > 0 else 180, 0), 1.35).posa(su([giu])[0])
            elif cosa == 2: M += nido_vero(seme + k).posa(su([V(x, yl + rl * 0.80, lato * (zl - rl * 0.35))])[0])
            else:
                for j in range(2): M += unisci([tornito([(0.03, 0), (0.055, 0.012), (0.095, 0.055), (0.088, 0.058), (0.050, 0.022), (0.0, 0.020)], 10, seme + j, ARGILLA, 0.75), tornito([(0.078, 0.046), (0.0, 0.056)], 8, seme, PAGLIA, 0.2 + 0.5 * j)]).posa(su([V(x + 0.27 * j, yl + float(np.interp(x + 0.27 * j, xl, yy)) - yl + rl * 0.93, lato * (zl - 0.02))])[0])
    M.conta("vivo")
    for k in range(punte):                                                                                                                  # le punte: penne di ferro, qualcuna piegata
        x = -meta + TRATTO * (k + 0.5 + rng.uniform(-0.25, 0.25)) / punte; l = rng.uniform(1.10, 1.65); p = penna(l, rng.uniform(0.28, 0.38), seme * 20 + k, 8, 0.022, 0.20, 0.45, 0.35, (0, 1), 0.06, 0.030, 0.0, FERRO, (0.75, 0.15), rng.uniform(0.0, 0.25), 0.0, True, 1, 0.45, 0.2); incl = rng.uniform(4, 20); M += p.posa((0, 0, 0), (-90 + incl, 0, 0)).posa((0, 0, 0), (0, 0, rng.normal(0, 9))).posa(su([(x, H - 0.55, rng.uniform(-0.1, 0.25))])[0])
    M.conta("punte"); return M.finisci(0.10, parla="mura %d" % seme, togli="terra")


# ------------------------------------------------------------------ la porta: due ali che si sfiorano
def _maestra(P, larga, seme, righe=15, spesso=0.070, a=0.0, rotta=0.0, spacchi=2):
    """Una penna maestra: un'asse spessa di legno laccato, a tegola, con la costa in rilievo e le barbe che qua e là si sono aperte. `a`: 0 vecchia, 0.25 nuova e lucida, 0.42 annerita dal fuoco.
    Il filo d'oro sta solo sull'orlo (ce lo mette lo shader, consumato)."""
    l = float(np.linalg.norm(np.diff(np.asarray(P, float), axis=0), axis=1).sum()); p = penna(l, larga, seme, righe, spesso, 0.30, 0.30, 0.30, (0, 1), 0.05, 0.060, 0.0, LACCA, (a, a), 0.0, 0.0, True, 4, 0.75, 0.15, rotta, spacchi, 0.050)
    if rotta > 0:                                                                                                                            # (la curva resta quella dell'intera)
        p.p = np.vstack([p.p]); p = _segui_fino(p, P, rotta); return p
    return segui(p, P, (0, 0, 1))


def _segui_fino(p, P, fino):
    """Come `segui`, per un pezzo spezzato: arriva solo fino a quella parte della curva."""
    q = Tubo(np.asarray(P, float), [1.0] * len(P), 6).p; l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); return segui(p, np.array([[np.interp(s, l, q[:, i]) for i in range(3)] for s in np.linspace(0, l[-1] * fino, 6)]), (0, 0, 1))


def _su_curva(C, s):
    """Il punto a una frazione `s` di una spezzata (n, 3), e la direzione lì."""
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); p = lambda x: np.array([np.interp(np.clip(x, 0, 1) * l[-1], l, C[:, i]) for i in range(3)]); d = p(s + 0.02) - p(s - 0.02); return p(s), d / np.linalg.norm(d)


def chiodo(dove, verso_, r=0.032, seme=0):
    """La testa di un chiodo di ferro battuto."""
    return tornito([(r * 1.05, -0.004), (r, r * 0.35), (r * 0.62, r * 0.62), (0.0, r * 0.72)], 6, seme, FERRO, 0.35, 0.10).posa(dove, verso(np.cross(V(*verso_), V(0.31, 0.2, 0.93)), verso_))


def staffa(dove, lungo, fuori, larga=0.20, sporge=0.10, seme=0, alta=0.055):
    """Una staffa: la bandella di ferro che stringe un calamo sulla trave, coi suoi due chiodi. `lungo`: la direzione del calamo; `fuori`: da che parte si guarda."""
    f = V(*fuori); d = V(*lungo); d = d - f * (d @ f); d /= np.linalg.norm(d); x = np.cross(d, f); o = V(*dove); g = [(-larga, 0.0), (-larga * 0.62, 0.012), (-larga * 0.40, sporge), (0, sporge * 1.18), (larga * 0.40, sporge), (larga * 0.62, 0.012), (larga, 0.0)]
    P = np.array([[o + x * u + f * (h + 0.014) + d * w for w in (-alta, alta)] for u, h in g]); p = griglia(P, m=FERRO, a=0.35, b=0.45, s=(seme * 0.37) % 1).orienta(f); G = np.array([[o + x * u + f * h + d * alta * s for h in (h_ - 0.01, h_ + 0.014)] for s in (1,) for u, h_ in g]); lat = [griglia(np.array([[o + x * u + f * h + d * alta * s for h in (h_ - 0.012, h_ + 0.014)] for u, h_ in g]), m=FERRO, a=0.5, b=0.6).orienta(d * s) for s in (-1, 1)]
    return unisci([p] + lat + [chiodo(o + x * larga * 0.82 * s + f * 0.014, f, 0.030, seme + s) for s in (-1, 1)])


def fascia_ferro(c, d, x, hx, hz, alta=0.075, seme=0):
    """Una fascia di ferro attorno a una trave squadrata: `d` la direzione della trave, `x` il suo lato largo (mezza misura hx), hz la mezza misura dell'altro."""
    d, x = V(*d), V(*x); z = np.cross(x, d); g = [(hx, hz), (hx, -hz), (-hx, -hz), (-hx, hz), (hx, hz)]; s = 0.022; es = []
    for (u0, v0), (u1, v1) in zip(g, g[1:]):
        n = x * (u0 + u1) / 2 / max(hx, 1e-6) + z * (v0 + v1) / 2 / max(hz, 1e-6); n = n / np.linalg.norm(n); a, b = c + x * u0 + z * v0, c + x * u1 + z * v1; es.append(griglia(np.array([[p + n * s + d * w for w in (-alta, alta)] for p in (a + (a - b) / np.linalg.norm(a - b) * s, b + (b - a) / np.linalg.norm(b - a) * s)]), m=FERRO, a=0.35, b=0.5, s=(seme * 0.29) % 1).orienta(n))
        es += [griglia(np.array([[p + n * h + d * alta * q for h in (-0.01, s)] for p in (a, b)]), m=FERRO, a=0.6, b=0.7).orienta(d * q) for q in (-1, 1)]; es.append(chiodo((a + b) / 2 + n * s, n, 0.034, seme))
    return unisci(es)


def ala_intera(seme, osso, penne, coperte, gomito=0.55, avanti=0.42, pancia=0.10):
    """Un'ala costruita da un carpentiere. L'osso: due travi nere curve, una davanti e una dietro, che stringono i calami delle penne, legate da fasce di ferro. Le penne maestre partono lungo tutto
    l'osso (`penne`: (punta x, y, larghezza, a, rotta)), ognuna col suo calamo sotto la staffa. Le copritrici (`coperte`: (da dove, lunghezza, larghezza, quante)) nascondono il gomito e poi si
    diradano, inchiodate alla trave una per una."""
    rng = np.random.default_rng(seme); es = []; C = Tubo(osso, [1.0] * len(osso), 8).p; L = np.linalg.norm(np.diff(C, axis=0), axis=1).sum(); n = len(penne); att = np.linspace(0.13, 0.975, n); via = []
    for z, h in ((0.215, 0.235), (-0.215, 0.215)):                                                                                              # le due travi
        q = asse((h, 0.105, 0.5), seme + int(z * 100), 0.030, 0.012, LEGNO, 0.0, 16); q = q.copia(p=q.p * V(1, 1, L) + V(0, 0, L / 2)); q.uv[:, 1] = q.p[:, 2]; w = np.clip(q.p[:, 2] / L, 0, 1); q.p[:, 0] *= 1.12 - 0.42 * w ** 2; q.a = np.clip(0.92 - 0.35 * rumore(q.p * V(0.4, 0.4, 0.8), 1.0, seme + 3), 0, 1); es.append(segui(q, C + V(0, 0, z), (0, 0, 1)))
    for k, (px, py, larga, a, rotta) in enumerate(penne):
        o, tg = _su_curva(C, att[k]); p = V(px, py, 0); l = np.linalg.norm((p - o)[:2]); d = (p - o) * V(1, 1, 0) / l; su = V(-d[1], d[0], 0); su = su if su[1] > 0 else -su; z = 0.085 - 0.17 * k / n; apre = 0.26 - 0.50 * k / n; via.append(d)
        P = [o - d * 0.30 + V(0, 0, z), o + d * 0.45 + V(0, 0, z), o + d * l * 0.38 + su * l * pancia * 0.85 + V(0, 0, z + apre * 0.7), o + d * l * 0.70 + su * l * pancia * 0.80 + V(0, 0, z + apre + avanti * 0.4), p + V(0, 0, z + apre + avanti)]
        es.append(_maestra(P, larga, seme * 40 + k, max(8, int(l * 1.15)), 0.070, a, rotta, int(rng.integers(1, 4))).copia(s=(0.07 + 0.143 * ((k * 5 + seme) % 7) + 0.036 * (k % 4)) % 1.0)); ca = [o - d * 0.62 + V(0, 0, z), o + V(0, 0, z + 0.02), o + d * 0.9 + V(0, 0, z + apre * 0.18 + 0.05)]
        es.append(tronco(ca, [0.078, 0.082, 0.045], seme * 41 + k, 7, 0.5, 0.03, ("taglio", "punta"), 0.0, TAVOLA).copia(a=0.75))                 # il calamo, che esce dall'altra parte dell'osso
        for f in (1, -1):
            es.append(staffa(o - d * 0.02 + V(0, 0, f * 0.318), d, (0, 0, f), 0.17, 0.035, seme * 7 + k))
    via = np.array(via)
    for s in (0.04, 0.24, 0.42, 0.60, 0.78, 0.95):
        o, tg = _su_curva(C, s); es.append(fascia_ferro(o, tg, np.cross(tg, V(0, 0, 1)), 0.262 - 0.09 * s * s, 0.335, 0.070, seme + int(s * 50)))
    for faccia in (1, -1):
        for fila, (r0, l, w, quante) in enumerate(coperte):
            for k in range(quante):
                s = 0.10 + 0.88 * (k + 0.5 * (fila % 2)) / quante; lontano = abs(s - gomito) / 0.45
                if rng.random() < liscio(0.35, 1.05, np.array(lontano)) * 0.92:                                                                       # lontano dal gomito si diradano
                    continue
                d = np.array([np.interp(s, att, via[:, i]) for i in range(3)]); d /= np.linalg.norm(d); gi = np.radians(rng.normal(0, 5)); d = V(d[0] * np.cos(gi) - d[1] * np.sin(gi), d[0] * np.sin(gi) + d[1] * np.cos(gi), 0); da = _su_curva(C, s)[0] + d * r0; z = faccia * (0.335 + 0.045 * (len(coperte) - 1 - fila) + 0.022 * (k % 2)); lu = l * rng.uniform(0.82, 1.15); a = 0.42 if rng.random() < 0.08 else (0.25 if rng.random() < 0.05 else 0.0)
                p = penna(lu, w * rng.uniform(0.88, 1.10), seme * 300 + fila * 60 + k + 30 * (faccia < 0), 6, 0.046, 0.26, 0.42, 0.50, (0, 1), 0.06, 0.036, 0.0, LACCA, (a, a), 0.0, 0.0, fila == 0, 4 if fila == 0 else 2, 0.6, 0.2, rng.uniform(0.62, 0.85) if rng.random() < 0.10 else 0.0, 1, 0.030)
                es.append(segui(p, [da + V(0, 0, z), da + d * lu * 0.5 + V(0, 0, z + faccia * 0.06), da + d * lu + V(0, 0, z - faccia * 0.10)], (0, 0, faccia)).copia(s=rng.random())); es.append(chiodo(da + d * 0.10 + V(0, 0, z + faccia * 0.045), (0, 0, faccia), 0.034, k))
    return es


def groviglio(M, c, seme, verso_muro=1, largo=2.15, fondo=1.75, alto=1.65, quanti=30):
    """Il nido alla base di un'ala: un ammasso di tronchi intrecciati, basso e pesante, che si allarga dalla parte del muro (`verso_muro`: ±1) e ci entra dentro. Sotto, l'argilla che lo tiene."""
    rng = np.random.default_rng(seme); c = V(*c)
    def qui(g, y, fuori=0.0):                                                                                                                     # l'ovale a quell'altezza: largo in terra, stretto in cima
        t = np.clip(y / alto, 0, 1.15); a, b = largo * (1 - 0.56 * t ** 1.3) + fuori, fondo * (1 - 0.52 * t ** 1.3) + fuori; cx = verso_muro * (0.95 - 0.70 * t); return np.stack([c[0] + cx + a * np.sin(g), np.asarray(y, float), c[2] + b * np.cos(g)], -1)
    for k in range(quanti):
        t = (k + rng.uniform(-0.3, 0.3)) / quanti; y0 = 0.10 + alto * 0.93 * np.clip(t, 0, 1) ** 1.05; g = np.linspace(0, rng.uniform(1.3, 2.7), 9) * rng.choice((-1, 1)) + rng.uniform(0, 6.28); r = (0.265 - 0.135 * t) * rng.uniform(0.75, 1.25); y = y0 + np.linspace(-1, 1, 9) * rng.uniform(-0.30, 0.30) + 0.06 * np.sin(g * 2.3 + k); y = np.maximum(y, r * 0.35)
        P = qui(g, y, rng.uniform(-0.16, 0.10) + 0.10 * np.cos(np.linspace(0, 9, 9) + k)); esce = np.linspace(-1, 1, 9); P += (P - qui(g, y, -1.0)) * V(1, 0, 1) * (0.28 * np.clip(np.abs(esce) - 0.72, 0, 1) / 0.28)[:, None] * rng.uniform(0.0, 1.3)              # i capi scappano in fuori
        M += tronco(P, np.linspace(r, r * rng.uniform(0.6, 0.95), 9), seme * 60 + k, 7, 0.48, 0.11, ("rotto" if rng.random() < 0.72 else "taglio", "rotto" if rng.random() < 0.72 else "taglio"), 0.96 if rng.random() < 0.26 else ([0.9, 0.3, 0.0, 0.0, 0.0] if rng.random() < 0.25 else 0.0))
    for k in range(7):                                                                                                                              # quelli che vengono dal muro
        y = rng.uniform(0.3, 1.5); z = rng.uniform(-0.8, 0.8); r = rng.uniform(0.15, 0.26); M += tronco([(c[0] + verso_muro * 3.4, y + rng.uniform(-0.1, 0.5), c[2] - 1.0 + z), (c[0] + verso_muro * 1.7, y + 0.15, c[2] - 0.45 + z * 1.2), (c[0] + verso_muro * 0.1, y * 0.8, c[2] + z * 1.5)], [r, r * 0.95, r * 0.7], seme * 60 + 40 + k, 8, 0.5, 0.10, ("niente", "rotto" if k % 2 else "taglio"), rng.uniform(0.4, 1.0))
    for k in range(26):
        y = rng.uniform(0.5, alto + 0.15); g = rng.uniform(0, 6.28); a = qui(np.array([g]), np.array([y]))[0]; d = (a - c) * V(1, 0, 1); d = d / np.linalg.norm(d) * rng.uniform(0.4, 1.0) + V(rng.uniform(-1, 1), rng.uniform(-0.1, 0.9), rng.uniform(-1, 1)) * 0.8; d /= np.linalg.norm(d); r, l = rng.uniform(0.014, 0.045), rng.uniform(0.5, 1.15); M += tronco([a - d * 0.2, a + d * l * 0.4, a + d * l + V(0, rng.uniform(-0.05, 0.12), 0)], [r, r * 0.85, r * 0.5], seme * 60 + 50 + k, 5, 0.32, 0.05, ("niente", "punta"), rng.uniform(0.2, 0.9))
    G, Y = np.meshgrid(np.linspace(0, 2 * np.pi, 21), np.linspace(-0.05, alto * 0.90, 8), indexing="ij"); P = qui(G.ravel(), Y.ravel(), -0.16).reshape(21, 8, 3); w = P.reshape(-1, 3); no = (P - (c + V(verso_muro * 0.6, 0, 0))) * V(1, 0, 1); no /= np.linalg.norm(no, axis=2)[..., None]; P = P + no * (0.16 * (rumore(w, 1.8, seme) - 0.5).reshape(21, 8, 1)); M += griglia(P, np.stack([G * 1.5, Y], -1), m=ARGILLA, a=0.55 + 0.3 * rumore(w, 1.2, seme + 2), k=0.8).orienta(lambda m: (m - c - V(verso_muro * 0.6, 0, 0)) * V(1, 0, 1))


def porta():
    """La porta grande: due ali di legno laccato alte undici metri che nascono dal nido delle mura e in cima si sfiorano con le penne maestre. L'osso nero sta dalla parte del muro; le penne ne
    partono da terra fino al polso, e l'orlo di dentro è fatto delle loro punte. Hanno resistito a troppi incendi: una penna è spezzata a metà, due hanno perso la punta, una è annerita, una è nuova."""
    M = Mucchio(); br = [(7.85, -0.2, 0.0), (8.10, 1.6, 0.0), (8.28, 3.2, 0.0), (8.15, 4.9, 0.0), (7.65, 6.3, 0.0), (6.85, 7.25, 0.0)]
    pu = [(6.90, 3.35), (6.50, 4.25), (5.95, 5.15), (5.15, 6.05), (4.10, 6.95), (2.85, 7.80), (1.45, 8.60), (0.10, 9.30), (1.35, 10.35), (2.95, 11.05), (4.60, 11.30), (6.15, 11.10), (7.45, 10.45)]; la = [0.60, 0.68, 0.78, 0.88, 0.96, 1.02, 1.06, 1.06, 1.04, 1.00, 0.96, 0.90, 0.82]
    guasti = {1: {3: (0.0, 0.58), 5: (0.42, 0.0), 9: (0.25, 0.0), 11: (0.0, 0.88)}, 2: {1: (0.42, 0.72), 4: (0.25, 0.0), 8: (0.0, 0.86), 10: (0.42, 0.0), 12: (0.0, 0.66)}}
    for l, seme in ((1, 1), (-1, 2)):
        penne = [(x, y, w) + guasti[seme].get(k, (0.0, 0.0)) for k, ((x, y), w) in enumerate(zip(pu, la))]; M += unisci(ala_intera(seme, br, penne, [(0.70, 1.75, 0.64, 13), (0.20, 1.30, 0.52, 15), (-0.16, 0.90, 0.42, 17)])).posa((0, 0, 0), (0, 0, 0), (l, 1, 1))
    M.conta("ali")
    for l in (-1, 1):
        groviglio(M, (7.75 * l, 0, 0), 9 + l, l); q = V(6.10 * l, 3.35, 0.75); lume_appeso(q, 380 + (l > 0), 0.27, 1.5, M, 1.0)
        for d, r, fo in (((0.25 * l, 0.9, 0.45), 6.5, 1.3), ((0.25 * l, 0.9, -2.0), 6.0, 1.0), ((-1.0 * l, 2.2, 0.9), 6.5, 1.0), ((-0.9 * l, 2.2, -1.7), 6.0, 0.8), ((0.3 * l, -1.9, 0.9), 3.6, 0.9)):
            M.lume(q + V(*d), r, fo, 0.15)
    M.conta("nido"); annota("lumi", "fenice_porta", (0.0, 5.2, 0.9)); return M.finisci(0.11, parla="porta")


def porta_lato():
    """Le due porte laterali: un'ala sola, piegata. L'osso sale dal nido di sinistra e si posa di traverso sopra la strada; le maestre, chiuse l'una sull'altra, arrivano fino all'altra parte e ci si
    appoggiano su un tronco forcuto, che le tiene su da quando l'ala non si apre più."""
    M = Mucchio(); osso = [(-7.80, -0.2, 0.0), (-8.05, 1.7, 0.0), (-8.00, 3.5, 0.0), (-7.35, 5.1, 0.0), (-6.00, 6.15, 0.0), (-4.30, 6.55, 0.0)]
    pu = [(-6.10, 3.00), (-5.05, 3.75), (-3.60, 4.45), (-1.90, 5.00), (0.20, 5.35), (2.60, 5.50), (5.10, 5.55), (7.60, 5.62), (8.60, 6.25), (8.20, 7.05), (6.60, 7.80), (4.20, 8.35), (1.20, 8.55)]
    la = [0.62, 0.70, 0.78, 0.86, 0.94, 1.00, 1.02, 1.02, 1.00, 0.98, 0.94, 0.88, 0.80]; guasti = {2: (0.42, 0.0), 4: (0.0, 0.72), 6: (0.25, 0.0), 10: (0.0, 0.80), 12: (0.42, 0.62)}
    M += ala_intera(5, osso, [(x, y, w) + guasti.get(k, (0.0, 0.0)) for k, ((x, y), w) in enumerate(zip(pu, la))], [(0.70, 1.75, 0.64, 13), (0.20, 1.30, 0.52, 15), (-0.16, 0.90, 0.42, 17)], 0.62, 0.20, 0.045); M.conta("ala")
    groviglio(M, (-7.75, 0, 0), 21, -1); groviglio(M, (7.75, 0, 0), 22, 1, 1.95, 1.6, 1.35, 26); M.conta("nidi")
    # il tronco forcuto, con le corde che ci legano le penne
    f = V(7.35, 0, 0.12); M += tronco([f + V(0.1, -0.2, 0), f + V(0.0, 2.2, 0.03), f + V(-0.05, 4.1, 0)], [0.30, 0.26, 0.27], 90, 10, 0.5, 0.12, ("niente", "niente"), 0.7)
    for s, h in ((-1, 1.75), (1, 1.95)):
        M += tronco([f + V(-0.05, 3.95, 0), f + V(-0.05, 4.7, 0.42 * s), f + V(0.0, 4.1 + h, 0.62 * s)], [0.24, 0.18, 0.13], 92 + s, 9, 0.4, 0.10, ("niente", "rotto" if s > 0 else "taglio"), 0.75)
    for k in range(4):
        g = np.linspace(0, 2 * np.pi, 15); M += corda([(7.15 + 0.13 * k + 0.05 * np.sin(q), 5.30 + 0.66 * np.cos(q), 0.12 + 0.70 * np.sin(q)) for q in g], 0.036, 95 + k, 6, 0.2)
    q = V(4.9, 3.55, 0.35); lume_appeso(q, 97, 0.27, 1.75, M, 1.0)
    for d, r, fo in (((0.0, 1.3, 0.5), 6.5, 1.3), ((0.0, 1.3, -1.3), 6.0, 1.0), ((1.6, -0.6, 0.7), 5.0, 0.9), ((-2.4, 1.0, 0.8), 6.0, 0.8)):
        M.lume(q + V(*d), r, fo, 0.15)
    q = V(-5.9, 2.75, 0.75); lume_appeso(q, 98, 0.25, 1.3, M, 1.0)
    for d, r, fo in (((0.0, 0.9, 0.45), 5.5, 1.2), ((0.0, 0.9, -1.9), 5.0, 0.9), ((-0.4, -1.4, 0.8), 3.4, 0.9)):
        M.lume(q + V(*d), r, fo, 0.15)
    M.conta("sostegno"); annota("lumi", "fenice_porta_lato", (1.0, 4.3, 0.9)); return M.finisci(0.11, parla="porta_lato")


# ------------------------------------------------------------------ le torri: trespoli
def torre(alta, seme, posatoi=True):
    """Un trespolo: quattro tronchi arsi che salgono avvitandosi, legati da un nido a mezza altezza, e in cima un nido tondo col tetto a penne aperte come un ombrello. Dentro si veglia: un lume, uno
    sgabello, il corno. Una scala a pioli sale lungo un fusto; dal nido scendono il sacco del pane e una corda."""
    M = Mucchio(); rng = np.random.default_rng(seme * 17); base, nido = 1.55, alta - 2.35
    for k in range(5):                                                                                                                        # i fusti
        g = 2 * np.pi * k / 5 + 0.3; giro_ = 0.75; q = np.linspace(0, 1, 7); r = base * (1 - 0.50 * np.sin(np.pi * q * 0.62) ** 1.2) + 0.62 * liscio(0.82, 1.0, q); M += tronco(np.stack([r * np.sin(g + giro_ * q), -0.2 + (nido + 0.25) * q, r * np.cos(g + giro_ * q)], 1), np.linspace(0.29, 0.17, 7) * rng.uniform(0.85, 1.15), seme * 20 + k, 8, 0.55, 0.12, ("niente", "taglio"), rng.uniform(0.35, 0.9))
    M += tronco([(0.05, -0.2, 0), (-0.08, nido * 0.5, 0.08), (0, nido, 0)], [0.34, 0.27, 0.24], seme * 20 + 9, 9, 0.6, 0.12, ("niente", "niente"), 0.6); M.conta("fusti")
    def anello(y, raggio, r, quanti, s, alto=0.5, sbuffo=0.0):
        for k in range(quanti):
            g = np.linspace(0, rng.uniform(2.0, 4.6), 11) + rng.uniform(0, 6.28); h = y + alto * k / max(quanti - 1, 1); rr = (raggio + sbuffo * np.sin(np.pi * k / max(quanti - 1, 1))) * rng.uniform(0.95, 1.06); w = r * rng.uniform(0.75, 1.25); yield tronco(np.stack([rr * np.sin(g), h + 0.05 * np.sin(g * 1.7 + k), rr * np.cos(g)], 1), np.linspace(w, w * 0.75, 11), seme * 90 + s + k, 7, 0.38, 0.10, ("rotto" if rng.random() < 0.5 else "taglio", "rotto" if rng.random() < 0.5 else "taglio"), np.clip(rng.normal(0.6, 0.25), 0, 1))
    M += list(anello(nido * 0.46, 1.10, 0.10, 6, 0, 0.42)); M += list(anello(0.12, 1.62, 0.17, 5, 10, 0.55))
    # il nido in cima: pavimento, sponda intrecciata, argilla
    M += tornito([(0.5, nido - 0.28), (1.25, nido - 0.12), (1.62, nido + 0.10), (1.70, nido + 0.55), (1.60, nido + 0.86), (1.46, nido + 0.80), (1.44, nido + 0.18), (0.0, nido + 0.16)], 18, seme, ARGILLA, 0.45, 0.02, onda=lambda g, y: 0.05 * np.sin(g * 5 + y * 3)); M += list(anello(nido - 0.10, 1.50, 0.12, 10, 20, 1.00, 0.20)); M.conta("nido")
    for k in range(16):
        g, l = rng.uniform(0, 6.28), rng.uniform(0.5, 1.1); a = V(1.65 * np.sin(g), nido + rng.uniform(-0.1, 0.9), 1.65 * np.cos(g)); d = V(np.sin(g + rng.uniform(-1, 1)), rng.uniform(-0.1, 0.7), np.cos(g + rng.uniform(-1, 1))); d /= np.linalg.norm(d); r = rng.uniform(0.014, 0.034); M += tronco([a - d * 0.2, a + d * l * 0.5, a + d * l + V(0, 0.06, 0)], [r, r * 0.8, r * 0.5], seme * 90 + 50 + k, 5, 0.3, 0.04, ("niente", "punta"), 0.6)
    # i pali del tetto e il tetto: penne aperte come un ombrello, tre giri, una coda corta dietro
    for k in range(5):
        g = 2 * np.pi * k / 5 + 0.6; M += tronco([(1.50 * np.sin(g), nido + 0.4, 1.50 * np.cos(g)), (1.38 * np.sin(g), nido + 1.7, 1.38 * np.cos(g)), (0.95 * np.sin(g), nido + 2.5, 0.95 * np.cos(g))], [0.085, 0.075, 0.06], seme * 90 + 70 + k, 7, 0.5, 0.08, ("niente", "niente"), 0.5)
    cima = alta + 1.35; cono = lambda v: (cima - 0.62 * v - 0.050 * v * v, v)
    def S(u, v):                                                                                                                              # u in radianti attorno, v in metri dal colmo
        v = np.asarray(v, float); y = cima - 0.34 * v - 0.135 * v * v + 0.020 * np.clip(v - 1.9, 0, 9) ** 2 * 3.0; return np.stack([0.94 * v * np.sin(u), y, 0.94 * v * np.cos(u)], -1)
    U, W = np.meshgrid(np.linspace(0, 2 * np.pi, 19), np.linspace(0.02, 2.35, 7), indexing="ij"); P = S(U.ravel(), W.ravel()).reshape(19, 7, 3) - V(0, 0.07, 0); M += griglia(P, np.stack([U * 1.5, W + 10], -1), m=TAVOLA, a=0.85, k=0.6).orienta(V(0, 1, 0)); M += griglia(P - V(0, 0.05, 0), np.stack([U * 1.5, W + 10], -1), m=PAGLIA, a=0.55, k=0.8).orienta(V(0, -1, 0))
    for k in range(9):
        g = 2 * np.pi * k / 9 + 0.2; v = np.array([0.25, 1.2, 2.42 + 0.1 * (k % 3)]); M += tronco(S(np.full(3, g), v) - V(0, 0.17, 0), [0.050, 0.058, 0.052], seme * 95 + k, 5, 0.9, 0.05, ("niente", "taglio"), 0.45)
    for fila, (v0, l, w, n, a) in enumerate(((1.42, 1.42, 0.86, 15, (0.40, 1.0)), (0.78, 1.20, 0.74, 12, (0.20, 0.62)), (0.10, 1.10, 0.62, 8, (0.0, 0.34)))):
        for k in range(n):
            p = penna(l * rng.uniform(0.94, 1.06), w, seme * 700 + fila * 40 + k, 7 if fila == 0 else 5, 0.055, 0.22, 0.40, 0.62, (0.5, 1.0), 0.05, 0.036, 0.0 if fila == 0 else 0.0, COCCIO, a, 0.10 * (fila == 0) * rng.random(), 0.0, fila == 0, 2, 0.4, 0.3, rng.uniform(0.72, 0.9) if rng.random() < 0.08 else 0.0); q = p.copia(p=p.p * V(1.0, 1, 1)); um = 2 * np.pi * (k + 0.5 * (fila % 2)) / n
            def su(pp, um=um, v0=v0, fila=fila):
                v = v0 + pp[:, 2]; g = um + pp[:, 0] / np.maximum(0.94 * v, 0.30); b = S(g, v); return b + np.stack([0.32 * np.sin(g), np.full(len(g), 0.94), 0.32 * np.cos(g)], 1) * (pp[:, 1] + 0.02 + 0.055 * fila + 0.10 * pp[:, 2] / l)[:, None]
            M += q.piega(su).orienta_come(q).copia(s=rng.uniform(0.86, 0.98) if rng.random() < 0.10 else rng.uniform(0, 0.84))
    M += tornito([(0.0, cima - 0.12), (0.17, cima - 0.06), (0.20, cima + 0.06), (0.10, cima + 0.16), (0.055, cima + 0.40), (0.085, cima + 0.50), (0.0, cima + 0.72)], 10, seme, RAME, 0.35, 0.03); M.conta("tetto")
    # le cose di chi veglia
    q = V(0.35, nido + 1.55, 1.05); lume_appeso(q, seme * 9 + 1, 0.20, 0.65, M, 1.0); M.lume((0, nido + 1.25, 0), 4.2, 1.6, 0.2); M.lume((0, nido + 0.6, 2.3), 4.0, 0.7, 0.2); M.lume((0, nido + 0.6, -2.3), 4.0, 0.6, 0.2); annota("lumi", "fenice_torre", (0, nido + 1.3, 0))
    M += asse((0.30, 0.03, 0.18), seme, a=0.4).posa((-0.5, nido + 0.52, 0.2), (0, 30, 0)); M += asse((0.04, 0.17, 0.14), seme + 1, a=0.5).posa((-0.5, nido + 0.34, 0.2), (0, 30, 0))
    s_ = scala(nido + 0.75, 0.42, seme + 3); M += s_.posa((0, 0, 0), (7.2, 0, 0)).posa((0.0, 0.0, -2.36), (0, 0, 0))
    M += corda([(1.55, nido + 0.75, 0.55), (1.92, nido + 0.80, 0.62), (1.95, nido * 0.62, 0.64), (1.95, nido * 0.40 + 0.35, 0.64)], 0.016, seme, 5, 0.5); M += sacco(seme + 4, 0.19, 0.40).posa((1.95, nido * 0.40, 0.64)); M.conta("cose")
    return M.finisci(0.085, parla="torre %d" % seme)


def caduta():
    """La piuma che ogni tanto cade sulla piazza (la muove lo shader, `cade`)."""
    M = Mucchio(); M += piuma(0.62, 0.19, 5).posa((0, 0, -0.31)); return M.finisci(0.03, terra=False, togli=False, parla="piuma")


def fregio():
    """Il fregio (`testa`) come forma a parte: sta sulla sala, sulla pagoda e sulla fucina."""
    M = Mucchio(); M += testa(3); return M.finisci(0.05, terra=False, parla="fregio")


# ------------------------------------------------------------------ quel che si posa per terra
CASE_PIANTA = [(-22, -11, 10, 7), (22, -11, 10, 7), (-22, 14, 10, 7), (22, 14, 10, 7)]             # le quattro case (x, z, facciata, profondità), girate verso il centro della piazza
DRITTE = [(0, -25, 10, 10), (-16, -25, 9, 6), (16, -25, 8, 6)]                                          # pagoda, sala e fucina guardano la porta


def terra():
    """Muschio lungo le mura (di più a nord, dove il sole non arriva) e dietro le case, cenere attorno al braciere e davanti alla fucina, e i cammini consumati: dalla porta grande al fuoco e alla
    pagoda, dalle porte laterali, dalla piazza ai banchi e alle soglie."""
    def peso(x, z):
        r = np.hypot(x, z); g = np.arctan2(x, z); li = lambda a, b, q: liscio(a, b, q)
        porte = np.minimum(np.minimum(np.abs(g), np.abs(np.abs(g) - np.pi / 2)) * r, 99.0)                                                                                   # a quanti metri dalla porta più vicina, lungo le mura
        nord = 0.62 + 0.38 * li(12.0, -26.0, z); muschio = li(29.5, 36.2, r) * nord * li(4.5, 11.0, porte)
        soglie = []
        for cx, cz, la, pr in CASE_PIANTA + DRITTE:
            d = V(0 - cx, 0, -4.0 - cz) if (cx, cz, la, pr) in CASE_PIANTA else V(0, 0, 1.0); d /= np.linalg.norm(d); s = V(d[2], 0, -d[0]); u, w = (x - cx) * s[0] + (z - cz) * s[2], (x - cx) * d[0] + (z - cz) * d[2]
            fuori = np.hypot(np.maximum(np.abs(u) - la / 2, 0), np.maximum(np.abs(w) - pr / 2, 0)); dentro = (np.abs(u) < la / 2 - 0.8) & (np.abs(w) < pr / 2 - 0.8); dietro = li(pr * 0.35, -pr * 0.55, w)
            muschio = np.maximum(muschio, np.where(dentro, 0, li(3.6, 0.9, fuori) * (0.42 + 0.58 * dietro) * (0.75 + 0.25 * nord))); soglie.append((cx + d[0] * (pr / 2 + 0.6), cz + d[2] * (pr / 2 + 0.6)))
        fx, fz = x, z + 7.0; rf = np.hypot(fx, fz); gf = np.arctan2(fx, fz); lingue = 1 + 0.20 * np.sin(3 * gf + 0.7) + 0.13 * np.sin(5 * gf + 2.1) + 0.24 * np.cos(gf - 2.2); cenere = li(9.4, 3.2, rf / lingue) * 0.95                       # il vento la porta da una parte
        cenere = np.maximum(cenere, 0.85 * li(4.6, 0.8, np.hypot((x - 15.2) / 1.25, z + 20.2))); cenere = np.maximum(cenere, 0.55 * li(2.6, 0.5, np.hypot(x + 24, z - 26)))
        giro = [(4.9 * np.sin(a), -7.0 + 4.9 * np.cos(a)) for a in np.linspace(0, 2 * np.pi, 17)]; storta = 0.55 * np.sin(z * 0.21 + 0.6) + 0.25 * np.sin(z * 0.53)
        grande = np.minimum(lungo(x - storta * li(-2.0, 6.0, z), z, [(0, 46), (0, -2.0)]), np.minimum(lungo(x, z, [(0, -12.0), (0, -20.5)]), lungo(x, z, giro))); cammina = li(4.1, 1.5, grande)
        for sx in (-1, 1):
            cammina = np.maximum(cammina, 0.80 * li(3.2, 1.0, lungo(x, z + 0.5 * np.sin(x * 0.27), [(sx * 46, 0), (sx * 30, 0.0), (sx * 5.0, -5.8)]))); cammina = np.maximum(cammina, 0.62 * li(2.4, 0.6, lungo(x, z, [(sx * 1.5, 3.0), (sx * 9.0, 0.2)])))
        for (sx, sz), q in zip(soglie, (0.50, 0.50, 0.50, 0.50, 0.0, 0.55, 0.66)):
            m = V(sx, 0, sz) * 0.42 + V(0, 0, -7.0) * 0.58; cammina = np.maximum(cammina, q * li(2.0, 0.5, lungo(x + 0.35 * np.sin(z * 0.6), z, [(sx, sz), ((sx + m[0]) / 2 + 0.6, (sz + m[2]) / 2 - 0.5), (m[0], m[2])])))
        entro = li(42.0, 40.4, r); return muschio * (1 - 0.92 * li(0.12, 0.55, cammina)) * (1 - 0.9 * li(0.1, 0.5, cenere)) * entro, cenere * entro, cammina * li(43.8, 39.5, r)                  # oltre le mura c'è il prato
    rng = np.random.default_rng(6100); messe = []                                                                                                                         # fra le pietre dove c'è muschio nasce qualche pianticella: basta dire dove
    while len(messe) < 170:
        x, z = rng.uniform(-38, 38, 2); q = float(np.asarray(peso(np.array([x]), np.array([z]))[0]).ravel()[0])
        if q > 0.30 + 0.45 * rng.random() and np.hypot(x, z) < 37.4 and all((x - a) ** 2 + (z - b) ** 2 > 0.55 for a, b, _ in messe):
            messe.append((x, z, rng.uniform(0.95, 1.75)))
    annota("erbetta", "fenice_terra", *messe); return borgo.strato(peso)


def erbetta():
    """Tre pianticelle basse a foglia larga, di quelle che nascono fra le pietre dove non passa nessuno: rosette, non fili. Le mette lo script (MultiMesh)."""
    M = Mucchio(); rng = np.random.default_rng(6200); x = np.array([(0.0, 0.0), (0.23, 0.36), (0.20, 0.74), (0.0, 1.0), (-0.20, 0.74), (-0.23, 0.36)]); fa = [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 5)]
    for i, (px, pz, g_) in enumerate(((0.0, 0.0, 1.0), (0.17, 0.09, 0.72), (-0.09, 0.17, 0.58))):
        for j in range((8, 7, 6)[i]):
            g = 2.39996 * j + 1.1 * i; q = j / 8; l = g_ * rng.uniform(0.080, 0.118) * (1.05 - 0.45 * q); alza = 0.16 + 0.80 * q + rng.uniform(-0.08, 0.10); y = -0.26 * (x[:, 1] - 0.35) ** 2 + 0.38 * np.abs(x[:, 0]); P = np.stack([x[:, 0], y, x[:, 1]], 1) * l; r = V(np.sin(g), 0, np.cos(g))
            f = Pezzo(P, fa, x, m=FOGLIA, a=0.5 + 0.4 * q, b=0.6 * x[:, 1], k=np.clip(0.40 + 0.75 * x[:, 1], 0, 1), s=rng.random()).posa((0, 0, 0), verso(r * np.cos(alza) + V(0, np.sin(alza), 0), (0, 1, 0))).posa((px, 0.004 + 0.010 * q, pz)); f.n = 0.4 * f.n + V(0, 0.6, 0); f.n /= np.linalg.norm(f.n, axis=1)[:, None]; M += f
    return M.finisci(0.012, terra=False, togli=False, parla="erbetta")


FORME = {"fenice_casa_a": casa_a, "fenice_casa_b": casa_b, "fenice_casa_c": casa_c, "fenice_sala": sala, "fenice_fucina": fucina, "fenice_pagoda": pagoda, "fenice_banco_armi": banco_armi, "fenice_banco_erbe": banco_erbe, "fenice_campana": campana, "fenice_altarino": altarino, "fenice_desideri": desideri, "fenice_mucchio_a": mucchio_tegole, "fenice_mucchio_b": mucchio_legna, "fenice_mucchio_c": mucchio_giare, "fenice_filo_a": lambda: filo("fenice_filo_a", 30.5, 0.95, 9, 800), "fenice_filo_b": lambda: filo("fenice_filo_b", 13.4, 0.42, 4, 830), "fenice_lume": lume_solo, "fenice_ciuffo": ciuffo, "fenice_terra": terra, "fenice_erbetta": erbetta, "fenice_ronda": ronda, "fenice_bandiera": bandiera, "fenice_ventaglio": ventaglio, "fenice_fregio": fregio, "fenice_piuma": caduta, "fenice_lanterna": lanterna, "fenice_selciato": selciato, "fenice_viottolo_a": lambda: viottolo(1), "fenice_viottolo_b": lambda: viottolo(2), "fenice_viottolo_c": lambda: viottolo(3, True), "fenice_mura_a": lambda: tratto(1), "fenice_mura_b": lambda: tratto(2, 3),
         "fenice_mura_c": lambda: tratto(3, 5), "fenice_porta": porta,
         "fenice_porta_lato": porta_lato, "fenice_torre": lambda: torre(8.6, 4)}
borgo.INTERE.update(("fenice_lume", "fenice_ciuffo", "fenice_terra", "fenice_erbetta", "fenice_filo_a", "fenice_filo_b"))      # (le corde dei fili sono più sottili della tolleranza: sparivano)
LEGGERE = {"fenice_casa_a", "fenice_casa_b", "fenice_casa_c", "fenice_sala", "fenice_fucina", "fenice_pagoda", "fenice_banco_armi", "fenice_banco_erbe", "fenice_campana", "fenice_altarino", "fenice_desideri", "fenice_mucchio_a", "fenice_mucchio_b", "fenice_mucchio_c", "fenice_filo_a", "fenice_filo_b", "fenice_ciuffo", "fenice_ronda", "fenice_bandiera", "fenice_fregio", "fenice_lanterna", "fenice_selciato", "fenice_viottolo_a", "fenice_viottolo_b", "fenice_viottolo_c", "fenice_mura_a", "fenice_mura_b", "fenice_mura_c", "fenice_porta", "fenice_porta_lato", "fenice_torre"}      # quali hanno la copia per chi sta lontano

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, LEGGERE)
