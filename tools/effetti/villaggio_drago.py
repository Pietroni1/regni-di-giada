#!/usr/bin/env python3
"""L'Approdo delle Nebbie (regno del Drago di Giada), scolpito. L'idea: le mura sono il drago, e dorme. Una sera di nebbia è venuto a riva, si è acciambellato attorno al pozzo e si è
addormentato; è fermo da tanto che gli è cresciuto il muschio addosso, e la gente del fiume ci ha tirato su le case dentro, al riparo. Gli ha ormeggiato le barche alle corna. Nessuno parla forte.

    python3 tools/effetti/villaggio_drago.py                                              scrive godot/modelli/villaggio_drago.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/villaggio_drago.py --solo drago_testa --tieni cartella --foto cartella       le anteprime a colori, di giorno e di notte
    … --solo drago_testa --tieni cartella --rifai --dentro                                la rifà dentro il file, senza toccare le altre

Gli attrezzi stanno in borgo.py: i pezzi si montano, poi si calcolano le pieghe e la luce dei lumi. Una forma = un disegno (shader approdo). Pianta e ingombri: shared/world.js, VILLAGE_LAYOUT.
Assi: y in alto, terra a y = 0, il davanti verso +z. Metri veri.

La giada (materia 13, LACCA in borgo.py) ha quattro facce, e quale sia lo dice la venatura per il lungo: 0…1 una scaglia (t dalla radice alla punta, di traverso da -1 a 1; `a` è da che parte del
corpo sta, in giri: serve allo shader per il respiro), da 8 a 23 la pelle della testa (metri; `a` quanto si vedono le scagliette), da 24 a 35 il ventre (la fascia sta fra 29 e 30), da 36 a 51 corna e
spine (metri dalla radice; `a` 0 avorio, 0,5 giada, 1 la criniera di spuma).
"""
import os, pickle, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (ARGILLA, CARBONE, CARTA, COCCIO, FERRO, FOGLIA, LACCA, LEGNO, LUCE, ORO, PAGLIA, PIETRA, RAME, STOFFA, TAVOLA, UOVO, Giro, Mucchio, Pezzo, al_vento, annota, asse, corda, griglia, pietra,  # noqa: E402
                   principale, ruota, scolpito, segui, telo, tornito, tronco, unisci, verso)
from rada import Tubo  # noqa: E402
from scolpisci import V, capsula, catena, curva, ellissoide, fondi, giro, togli  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "villaggio_drago.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "villaggio_drago.json")
GIADA, PERLA, GESSO = LACCA, UOVO, ARGILLA                   # le materie che qui sono un'altra cosa (godot/shader/approdo.gdshader)
SCAGLIA, PELLE, VENTRE, CORNO = 0.0, 15.0, 29.0, 36.0        # da dove parte la venatura per il lungo delle quattro facce della giada


# ------------------------------------------------------------------ il corpo
R0 = 40.0                                                    # le mura: un giro di raggio quaranta…
PASSO = 2 * np.pi / 64                                       # …in sessantaquattro tratti
COLONNE = 10                                                 # quante file di scaglie girano attorno al corpo: sempre queste, dal collo alla coda (si rimpiccioliscono)
sm = lambda a, b, x: liscio(a, b, np.asarray(x, float))


class Spira:
    """Un pezzo del corpo, dall'angolo `a0` (verso la testa) ad `a1` (verso la coda: gli angoli calano), nei metri della sua forma: origine sul giro, a metà strada; x lungo le mura, z in fuori.
    `alto`, `largo`, `su`, `giu` (u da 0 a 1): quota del mezzo, raggio di traverso, raggio in su e in giù; `ventre` (u): i gradi fra cui sta la pancia (0 = la schiena, 90 = verso il paese);
    `sposta` (u): di quanto il mezzo esce dal giro. Fuori da 0…1 le funzioni devono continuare: lì sta il pezzo accanto, che fa ombra su questo."""
    def __init__(self, a0, a1, alto, largo, su, giu, ventre=lambda u: (82.0 + 0 * u, 182.0 + 0 * u), sposta=lambda u: 0 * u, oltre=0.22):
        self.a0, self.a1, self.am = a0, a1, (a0 + a1) / 2; u = np.linspace(-oltre, 1 + oltre, 900); a = a0 + (a1 - a0) * u - self.am; r = R0 + sposta(u)
        self.C = np.stack([r * np.sin(a), alto(u), r * np.cos(a) - R0], 1); T = np.gradient(self.C, axis=0); l = np.linalg.norm(T, axis=1); T /= l[:, None]; s = np.concatenate([[0], np.cumsum((l[1:] + l[:-1]) / 2)])
        self.s = s - np.interp(0.0, u, s); self.lungo = float(np.interp(1.0, u, self.s)); B = np.cross(V(0, 1, 0)[None], T); B /= np.linalg.norm(B, axis=1)[:, None]                                    # B guarda il paese
        B *= np.sign(-(B * np.stack([np.sin(a), 0 * a, np.cos(a)], 1)).sum(1))[:, None]; N = np.cross(T, B); N *= np.sign(N[:, 1])[:, None]; self.T, self.B, self.N, self.u = T, B, N, u
        v0, v1 = ventre(u); self.dati = np.stack([largo(u), su(u), giu(u), np.radians(v0), np.radians(v1)], 1)

    def _pr(self, w, s):
        return np.stack([np.interp(s, self.s, w[:, i]) for i in range(w.shape[1])], -1)

    def raggi(self, s):
        return self._pr(self.dati, s)

    def punto(self, s, th, h=0.0):
        """Il punto sulla pelle a `s` metri dall'inizio e `th` radianti dalla schiena, alzato di `h` metri."""
        s, th = np.broadcast_arrays(np.asarray(s, float), np.asarray(th, float)); d = self.raggi(s); c, q = np.cos(th), np.sin(th); ry = np.where(c > 0, d[..., 1], d[..., 2]); rx = d[..., 0]; B, N = self._pr(self.B, s), self._pr(self.N, s)
        n = B * (q / rx)[..., None] + N * (c / ry)[..., None]; n /= np.linalg.norm(n, axis=-1)[..., None]
        return self._pr(self.C, s) + B * (rx * q)[..., None] + N * (ry * c)[..., None] + n * np.asarray(h, float)[..., None], n

    def colonna(self, s, j):
        """A che angolo sta il mezzo della colonna di scaglie `j` (contando dall'orlo della pancia che guarda il paese), e quanto è larga."""
        d = self.raggi(s); passo = (2 * np.pi - (d[..., 4] - d[..., 3])) / COLONNE; return d[..., 3] - np.asarray(j) * passo, passo

    def mette(self, pezzo, s0, lungo, j, largo=1.16, base=0.012, alza=0.115, k=1.0):
        """Stende una scaglia (`squama`: x da -1 a 1, z da 0 a 1, y in metri): la radice a s0, la punta verso la coda."""
        def mappa(p):
            s = s0 + p[:, 2] * lungo; th, passo = self.colonna(s, j); return self.punto(s, th - p[:, 0] * passo * largo / 2, base + alza * p[:, 2] + p[:, 1])[0]
        th = float(self.colonna(np.array(s0 + 0.6 * lungo), j)[0]); return pezzo.piega(mappa).copia(a=(th / (2 * np.pi) + 0.5) % 1.0, k=k)


ORLO_S = np.array([(0.74, 0.00), (0.92, 0.20), (1.0, 0.42), (0.965, 0.57), (0.82, 0.72), (0.56, 0.845), (0.24, 0.945), (0.0, 1.0)])


def squama(seme=0, spessa=0.085, rotta=0.0, cupola=0.045, semplice=False):
    """Una scaglia: uno scudo tondo con la punta appena accennata, il taglio smussato, la costa in mezzo. x va da -1 a 1 (mezza larghezza), z da 0 (la radice) a 1 (la punta), y è in metri."""
    rng = np.random.default_rng(seme + 71); s = rng.random()
    if borgo.leggera():
        o = np.array([(-0.90, 0.20), (-1.0, 0.52), (-0.70, 0.86), (0.0, 1.0), (0.70, 0.86), (1.0, 0.52), (0.90, 0.20)]); q = np.vstack([o, [(0, 0.55)]]); y = np.append(np.zeros(7), cupola + 0.02); f = [(i, i + 1, 7) for i in range(6)] + [(6, 0, 7)]
        return Pezzo(np.stack([q[:, 0], y, q[:, 1]], 1), f, q + V(0, SCAGLIA, 0)[:2], m=GIADA, b=np.append(np.full(7, 0.75), 0.05), s=s).orienta(V(0, 1, 0))
    if semplice:                                                                                                                       # per la punta della coda: scaglie di una spanna
        o = np.array([(-0.80, 0.06), (-1.0, 0.44), (-0.66, 0.82), (0.0, 1.0), (0.66, 0.82), (1.0, 0.44), (0.80, 0.06)]); o = o * (1 + 0.05 * (rng.random((7, 1)) - 0.5)); c = np.array([(0, 0.02), (0, 0.55)]); q = np.vstack([o, o, o, c]); y = np.concatenate([np.full(7, -spessa), np.zeros(14), [cupola * 0.8, cupola + 0.016]]); i = np.arange(6)
        f = np.concatenate([np.stack([i, i + 1, i + 8], 1), np.stack([i, i + 8, i + 7], 1), np.stack([i + 14, i + 15, np.where(i < 1, 21, np.where(i > 4, 21, 22))], 1), [(15, 22, 21), (19, 21, 22)]]); return Pezzo(np.stack([q[:, 0], y, q[:, 1]], 1), f, q + V(0, SCAGLIA, 0)[:2], m=GIADA, b=np.concatenate([np.full(7, 0.5), np.full(14, 0.95), [0.1, 0.12]]), s=s, g=np.concatenate([np.ones(14, int), np.zeros(9, int)])).orienta(lambda m: np.stack([m[:, 0] * 0.55, 0.45 + 0 * m[:, 0], (m[:, 2] - 0.42) * 0.55], 1))
    o = np.vstack([ORLO_S * V(-1, 1, 1)[:2], ORLO_S[:-1][::-1]]); n = len(o); morde = 1 + 0.030 * (rng.random(n) - 0.5) * 2; morde[rng.integers(3, n - 3)] -= rng.uniform(0, 0.07); o = (o - V(0, 0.45, 0)[:2]) * morde[:, None] + V(0, 0.45, 0)[:2]
    if rotta > 0:                                                                                                                       # la punta s'è spezzata: un taglio storto
        g = rng.uniform(-0.35, 0.35); taglio = 1 - rotta + g * o[:, 0] + rng.uniform(-0.035, 0.035, n); o[:, 1] = np.minimum(o[:, 1], np.maximum(taglio, 0.30))
    dentro = lambda q, k: (q - V(0, 0.42, 0)[:2]) * k + V(0, 0.42, 0)[:2]; r0, r1, r2 = dentro(o, 0.985), o, dentro(o, 0.80); c = np.stack([np.zeros(5), np.linspace(0.02, 0.80 * (1 - rotta), 5)], 1)
    alt = lambda q: cupola * (1 - np.clip(np.abs(q[:, 0]), 0, 1) ** 2) * np.sin(np.clip(q[:, 1], 0, 1) * np.pi * 0.85 + 0.25) ** 0.7
    P = np.vstack([np.column_stack([r0[:, 0], alt(r0) - spessa, r0[:, 1]]), np.column_stack([r1[:, 0], alt(r1), r1[:, 1]]), np.column_stack([r2[:, 0], alt(r2) + 0.012, r2[:, 1]]), np.column_stack([c[:, 0], alt(c) + 0.034, c[:, 1]])])
    i = np.arange(n - 1); f = [np.stack([i, i + 1, n + i + 1], 1), np.stack([i, n + i + 1, n + i], 1), np.stack([n + i, n + i + 1, 2 * n + i + 1], 1), np.stack([n + i, 2 * n + i + 1, 2 * n + i], 1)]
    # dall'orlo di dentro alla costa: ogni punto cerca il suo sulla linea di mezzo
    vicino = [int(np.abs(c[:, 1] - min(q[1], c[-1, 1])).argmin()) for q in r2]; g = []
    for k in range(n - 1):
        a, b = 3 * n + vicino[k], 3 * n + vicino[k + 1]; g.append((2 * n + k, 2 * n + k + 1, b))
        if a != b: g.append((2 * n + k, b, a))
        if abs(vicino[k] - vicino[k + 1]) > 1:
            lo, hi = sorted((vicino[k], vicino[k + 1])); g += [(b, 3 * n + v, a) for v in range(lo + 1, hi)]
    F = np.concatenate(f + [np.array(g)]); uv = np.vstack([r0, r1, r2, c]) + V(0, SCAGLIA, 0)[:2]; b = np.concatenate([np.full(n, 0.55), np.full(n, 1.0), np.full(n, 0.10), np.full(5, 0.16)]); gr = np.concatenate([np.full(n, 1), np.zeros(2 * n + 5, int)])
    P = np.vstack([P, P[n:2 * n]]); uv = np.vstack([uv, uv[n:2 * n]]); b = np.append(b, np.full(n, 0.9)); gr = np.append(gr, np.full(n, 1)); m_ = 3 * n + 5; F[:2 * (n - 1)] = np.where((F[:2 * (n - 1)] >= n) & (F[:2 * (n - 1)] < 2 * n), F[:2 * (n - 1)] - n + m_, F[:2 * (n - 1)])       # lo spigolo del taglio è vivo
    return Pezzo(P, F, uv, m=GIADA, b=b, s=s, g=gr).orienta(lambda m: np.stack([m[:, 0] * 0.55, 0.45 + 0 * m[:, 0], (m[:, 2] - 0.42) * 0.55], 1))


def spina(alta=1.0, seme=0, a=0.55):
    """Una spina della cresta: una pinna di pietra che si piega verso la coda, scanalata, consumata in cima. Nell'origine, cresce verso +y, la coda è +z."""
    rng = np.random.default_rng(seme + 171); righe, lati = (8, 10) if not borgo.leggera() else (3, 4); v = np.linspace(0, 1, righe); g = np.arange(lati + 1) * 2 * np.pi / lati; tronca = rng.uniform(0.80, 1.0) if rng.random() < 0.7 else rng.uniform(0.5, 0.75); w = v * tronca
    zc = 0.12 + 0.62 * w ** 1.7 + 0.05 * np.sin(w * 5 + seme); corda_ = 0.50 * (1 - w) ** 0.72 + 0.045; spesso = 0.150 * (1 - w) ** 0.85 + 0.020; x0 = 0.05 * np.sin(seme * 1.7) * w
    costa = 1 + (0.16 * np.cos(4 * g) if not borgo.leggera() else 0 * g); P = np.stack([x0[:, None] + spesso[:, None] * np.sin(g)[None] * costa, np.repeat((-0.14 + (alta + 0.14) * w)[:, None], lati + 1, 1) + 0.10 * alta * w[:, None] * np.cos(g)[None], (zc * alta)[:, None] + corda_[:, None] * alta ** 0.6 * np.cos(g)[None] * 0.92], -1)
    P[-1] = P[-1].mean(0) * 0.55 + P[-1] * 0.45; q = griglia(P, np.stack([np.repeat((g / np.pi - 1)[None], righe, 0), np.repeat(CORNO + alta * w[:, None], lati + 1, 1)], -1), m=GIADA, a=a, b=np.repeat(np.clip(0.18 + 0.95 * w, 0, 1)[:, None], lati + 1, 1) * (0.55 + 0.45 * np.abs(np.cos(g))[None]), s=rng.random())
    v_ = q.p[q.f]; c = np.cross(v_[:, 1] - v_[:, 0], v_[:, 2] - v_[:, 0]); fuori = (c * (v_.mean(1) - np.stack([0 * v_[:, 0, 0], v_[:, :, 1].mean(1), np.interp(v_[:, :, 1].mean(1), -0.14 + (alta + 0.14) * w, zc * alta)], 1))).sum()          # tutte insieme: in cima, una per una, sbagliavano
    if fuori < 0:
        q.f = q.f[:, ::-1].copy(); q.n = -q.n
    return q


def fascia_ventre(S, s0, largo, seme):
    """Una piastra della pancia: gira attorno al corpo dall'orlo delle scaglie fin sotto terra, gonfia in mezzo; l'orlo verso la coda copre la prossima."""
    rng = np.random.default_rng(seme + 271); d = S.raggi(np.array(s0)); t0, t1 = d[3] - np.radians(9.0), d[4] + np.radians(9.0); nt = 11 if not borgo.leggera() else 5; v = np.array([0.0, 0.10, 0.34, 0.66, 0.90, 1.0, 1.02]) if not borgo.leggera() else np.array([0.0, 0.5, 1.0])
    h = np.interp(v, [0, 0.10, 0.34, 0.66, 0.90, 1.0, 1.02], [-0.030, 0.034, 0.075, 0.092, 0.080, 0.030, -0.050]); th = np.linspace(t0, t1, nt); TH, W = np.meshgrid(th, v, indexing="ij"); storta = 0.10 * np.sin(np.linspace(0, np.pi, nt))[:, None] * largo
    P = S.punto(s0 + W * largo * 1.04 + storta, TH, np.repeat((h + rng.uniform(-0.008, 0.012))[None], nt, 0))[0]; arco_ = (TH - d[3]) * 0.5 * (d[0] + d[2])
    basso = P[:, :, 1].max(1) > -0.12; vivi = np.where(basso)[0]
    if len(vivi) < 2:
        return borgo.vuoto()
    fino = min(vivi[-1] + 2, nt); P, arco_, W = P[:fino], arco_[:fino], W[:fino]; r = len(P)
    q = borgo._griglia(P, np.stack([arco_, VENTRE + np.clip(W, 0, 1)], -1), m=GIADA, a=rng.random(), b=np.repeat(np.interp(v, [0, 0.10, 0.66, 0.92, 1.02], [0.2, 0.15, 0.10, 0.85, 0.7])[None], r, 0), s=rng.random()); mezzo = S._pr(S.C, np.array(s0 + largo / 2))
    return q.orienta(lambda m: m - mezzo)


def pelle_sotto(S, da, a_, lati=16):
    """La pelle scura sotto le scaglie, e quella chiara sotto le bande della pancia: chiudono i vuoti. (La scura non passa sotto la pancia: col passo largo tagliava la curva e le spuntava davanti.)"""
    n = max(3, int((a_ - da) / 1.2)); lati = lati if not borgo.leggera() else 10; s = np.linspace(da, a_, n); th = np.linspace(0, 2 * np.pi, lati + 1); SS, TH = np.meshgrid(s, th, indexing="ij"); P = S.punto(SS, TH, 0 * SS - 0.035)[0]; q = borgo._griglia(P, np.stack([TH * 2, PELLE - 6.5 + 0 * SS], -1), m=GIADA, a=0.0, k=0.16, s=0.31)
    f = q.f; d = S.raggi(SS.reshape(-1)); dentro = ((TH.reshape(-1) - d[:, 3] - 0.16) % (2 * np.pi)) < (d[:, 4] - d[:, 3] - 0.32); tieni = (q.p[f][:, :, 1].max(1) > -0.3) & ~dentro[f].any(1); q.f = f[tieni]; C = S.C; fuori = lambda m: m - C[np.linalg.norm(C[None] - m[:, None], axis=2).argmin(1)]; n = max(4, int((a_ - da) / 0.8)); s = np.linspace(da, a_, n); d = S.raggi(s); w = np.linspace(0, 1, 7 if not borgo.leggera() else 4)
    TH = (d[:, 3] - 0.10)[:, None] * (1 - w)[None] + (d[:, 4] + 0.10)[:, None] * w[None]; SS = np.repeat(s[:, None], len(w), 1); P = S.punto(SS, TH, 0 * SS - 0.012)[0]; v = borgo._griglia(P, np.stack([(TH - d[:, 3:4]) * 2.1, VENTRE + 0.30 + 0.3 * (SS % 1.0)], -1), m=GIADA, a=0.4, k=0.62, s=0.42); v.f = v.f[v.p[v.f][:, :, 1].max(1) > -0.3]
    return [q.orienta(fuori), v.orienta(fuori)]


def corpo(M, S, file, seme, ombra=1, spine=True, passo_spine=1.12, rotte=0.05, via=lambda s, th: False, spine_alte=lambda u: 1.0, ventre=0.84, snella=0.0, pancia=True):
    """Le scaglie, la pancia e la cresta di una spira. `file`: quante file di scaglie da un capo all'altro (pari: così la prima di chi viene dopo combacia). Rende i pezzi delle spire accanto
    (fanno ombra e basta). `via(s, th)`: dove le scaglie non ci sono (sotto la criniera, dove si apre una finestra…). `file` a None: le conta da sé. `snella`: quanto si allungano dove il corpo è sottile."""
    rng = np.random.default_rng(seme); altro = []
    # dove il corpo si assottiglia le scaglie sono più corte: si contano in raggi, non in metri
    ss = np.linspace(-0.2 * S.lungo, 1.2 * S.lungo, 1200); rr = S.raggi(ss)[:, 0]; rr = rr * (1 + snella * np.clip(1 - rr / 2.2, 0, 1)); cum = np.concatenate([[0], np.cumsum(np.diff(ss) / ((rr[1:] + rr[:-1]) / 2))]); cum -= np.interp(0.0, ss, cum); tot = float(np.interp(S.lungo, ss, cum)); file = file or 2 * int(round(tot / 0.696)); dove = lambda i: float(np.interp(i * tot / file, cum, ss))
    for i in range(-2 * ombra, file + 2 * ombra):
        s0 = dove(i); l = (dove(i + 1) - s0) * 1.72; meta = 0.5 * (i % 2); fuori = i < 0 or i >= file
        for j in range(COLONNE + (0 if meta else 1)):
            c, _ = S.colonna(np.array(s0 + l * 0.5), j + meta); x = S.punto(np.array(s0 + l * 0.6), c)[0]
            if x[1] < -0.20 or via(s0 + l * 0.6, float(c)):
                continue
            r = float(S.raggi(np.array(s0))[0]) / 2.2; rotta = rng.uniform(0.10, 0.34) if rng.random() < rotte * (2.2 if x[1] > 3 else 1.0) else 0.0; largo = rng.uniform(1.12, 1.20); p = S.mette(squama(seme * 1000 + i * 40 + j, 0.085 * max(r, 0.45), rotta, 0.045 * r, r < 0.42), s0, l * rng.uniform(0.96, 1.05), j + meta, largo, 0.012, 0.115 * max(r, 0.4) * rng.uniform(0.8, 1.35))
            (altro if fuori else M.pezzi).append(p)
    M.conta("scaglie"); n = int(round(tot / (ventre / 2.2))); n += n % 2; cu = lambda i: float(np.interp(i * tot / n, cum, ss))
    for i in range(-1, n + 1) if pancia else []:
        (altro if i < 0 or i >= n else M.pezzi).append(fascia_ventre(S, cu(i), cu(i + 1) - cu(i), seme * 100 + i))
    M.conta("ventre")
    if spine:
        n = max(1, int(round(tot / (passo_spine / 2.2))))
        for i in range(n):
            s0 = float(np.interp((i + 0.35) * tot / n, cum, ss)); r = float(S.raggi(np.array(s0))[1]) / 2.25; h = r * spine_alte(s0 / S.lungo) * (1.18 if i % 2 == 0 else 0.80) * rng.uniform(0.88, 1.10)
            if h > 0.12:
                M += spina(h, seme * 50 + i).piega(lambda p, s0=s0, r=r: S.punto(s0 + p[:, 2], -p[:, 0] / (2.2 * max(r, 0.2)), p[:, 1] + 0.02)[0])
        M.conta("spine")
    M += pelle_sotto(S, -0.25, S.lungo + 0.25); M.conta("pelle"); return altro


# ------------------------------------------------------------------ quello che gli è cresciuto addosso
def foglia_punta(l, w, seme=0, a=0.4, piega=0.35):
    """Una foglia lunga a punta (quattro triangoli e la costa in mezzo). La base nell'origine, la punta verso +z, il dritto +y."""
    P = np.array([(0, 0, 0), (-w, 0.10 * l, 0.34 * l), (0, 0.02 * l, 0.40 * l), (w, 0.10 * l, 0.34 * l), (0, -piega * l * 0.5, l)]); return Pezzo(P, [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 4, 3)], P[:, [0, 2]], m=FOGLIA, a=np.clip(a + V(-0.15, 0.05, 0.0)[[0, 1, 2, 1, 1]], 0, 1), b=np.array([0, 0.5, 0.4, 0.5, 0.9]), s=(seme * 0.6180339) % 1).orienta(V(0, 1, 0))


def felce(seme=0, r=0.55, fronde=7):
    """Una felce: fronde che si aprono a stella e ricadono, ognuna una fila di foglioline per parte. Cresce verso +y."""
    rng = np.random.default_rng(seme + 371); es = []; n = 7
    if borgo.leggera():
        fronde, n = 4, 3
    for k in range(fronde):
        g = 2 * np.pi * (k + rng.uniform(-0.3, 0.3)) / fronde; l = r * rng.uniform(0.75, 1.15); t = np.linspace(0, 1, n + 2); d = V(np.sin(g), 0, np.cos(g)); lato = V(d[2], 0, -d[0]); alza = rng.uniform(0.45, 0.85); C = d[None] * (l * t)[:, None] + V(0, 1, 0)[None] * (l * (alza * 1.7 * t - (alza * 1.7 - 0.05 + 0.4 * rng.random()) * t * t))[:, None]; P, F, A = [], [], []
        for i in range(1, n + 2):
            w = l * 0.24 * np.sin(np.pi * min(0.18 + 0.82 * t[i], 1.0)) ** 0.8 * (1.0 if not borgo.leggera() else 1.35); tg = C[i] - C[i - 1]
            for sx in (-1, 1):
                j = len(P); P += [C[i - 1] * 0.55 + C[i] * 0.45, C[i - 1] * 0.1 + C[i] * 0.9, C[i] + lato * sx * w + tg * 0.55 - V(0, 0.22 * w, 0)]; F.append((j, j + 1, j + 2)); A += [0.12, 0.2, 0.45 + 0.3 * t[i]]
        es.append(Pezzo(np.array(P), F, np.tile([(0.3, 0.0), (0.3, 0.1), (0.5, 0.2)], (len(F), 1)), m=FOGLIA, a=np.clip(np.array(A) + rng.uniform(-0.08, 0.08), 0, 1), b=np.tile([0.1, 0.2, 0.7], len(F)), s=rng.random()).orienta(V(0, 1, 0)))
    q = unisci(es); q.n = 0.35 * q.n + V(0, 0.75, 0); q.n /= np.linalg.norm(q.n, axis=1)[:, None]; r_ = q.copia(f=q.f[:, ::-1].copy()); r_.n = q.n * V(1, 0.45, 1); return unisci([q, r_])


def cuscino(r=0.4, alto=0.16, seme=0):
    """Un cuscino di muschio, gonfio e irregolare."""
    rng = np.random.default_rng(seme + 471); lati, giri = (11, 4) if not borgo.leggera() else (6, 2); g = np.arange(lati + 1) * 2 * np.pi / lati; bordo = 1 + 0.18 * np.sin(2 * g + seme) + 0.12 * np.sin(3 * g + 2.1 * seme); t = np.linspace(1.0, 0.0, giri + 1); P = np.stack([(r * t)[:, None] * bordo * np.sin(g)[None], np.repeat((alto * (1 - t ** 2.2) - 0.03)[:, None], lati + 1, 1) * (1 + 0.2 * np.sin(5 * g + t[:, None] * 4)), (r * t)[:, None] * bordo * np.cos(g)[None]], -1)
    return borgo._griglia(P, np.stack([P[..., 0], P[..., 2] - 6.0], -1), m=FOGLIA, a=0.22, b=0.0, s=rng.random()).orienta(V(0, 1, 0))


def sasso(r, seme=0, a=0.35, schiaccia=0.7):
    """Un sasso di fiume mezzo sepolto."""
    lati, giri = (12, 7) if not borgo.leggera() else (6, 4); g = np.arange(lati + 1) * 2 * np.pi / lati; t = np.linspace(-0.35, np.pi / 2, giri); d = np.stack([np.cos(t)[:, None] * np.sin(g)[None], np.repeat(np.sin(t)[:, None], lati + 1, 1), np.cos(t)[:, None] * np.cos(g)[None]], -1); rng = np.random.default_rng(seme + 571); stira = V(rng.uniform(0.8, 1.25), schiaccia, rng.uniform(0.8, 1.25))
    q = d[:, :-1].reshape(-1, 3); q = q * (1 + 0.24 * (rumore(q * 1.7, 1.0, seme) - 0.5) + 0.12 * (rumore(q * 4.1, 1.0, seme + 1) - 0.5))[:, None]; q = q.reshape(giri, lati, 3); q = np.concatenate([q, q[:, :1]], 1) * stira * r
    return borgo._griglia(q, np.stack([np.repeat((g * r)[None], giri, 0), np.repeat((t * r)[:, None], lati + 1, 1)], -1), m=PIETRA, a=a, b=0.15, s=rng.random()).orienta(lambda m: m + V(0, 0.2 * r, 0))


def piede(M, S, seme, quanti=7, felci=5, via=lambda s: False):
    """Quel che sta ai piedi del drago dalle due parti: sassi mezzo sepolti, cuscini di muschio, felci nelle pieghe."""
    rng = np.random.default_rng(seme + 671)
    def a_terra(s, lato):
        d = S.raggi(np.array(s)); c = S._pr(S.C, np.array(s)); q = np.clip(-c[1] / d[2], -1, 1); return lato * np.arccos(q)
    for k in range(quanti):
        s = S.lungo * (k + rng.uniform(0.15, 0.85)) / quanti; lato = 1 if k % 3 else -1
        if via(s): continue
        th = a_terra(s, lato); x, n = S.punto(np.array(s), th, 0.12); r = rng.uniform(0.16, 0.34); M += sasso(r, seme * 10 + k, rng.uniform(0.2, 0.7)).posa((x[0], -0.05, x[2]), (0, rng.uniform(0, 360), 0))
        if rng.random() < 0.5: M += sasso(r * 0.55, seme * 10 + k + 50, rng.uniform(0.2, 0.7)).posa((x[0] + rng.uniform(-0.4, 0.4), -0.03, x[2] - 0.15 * lato), (0, rng.uniform(0, 360), 0))
        M += cuscino(rng.uniform(0.28, 0.46), rng.uniform(0.10, 0.18), seme * 10 + k).posa((x[0] + rng.uniform(-0.7, 0.7), 0.0, x[2] + 0.10 * lato))
    for k in range(felci):
        s = S.lungo * (k + rng.uniform(0.1, 0.9)) / felci; sopra = rng.random() < 0.45
        if via(s): continue
        th = rng.uniform(-0.75, 0.45) if sopra else a_terra(s, 1 if rng.random() < 0.55 else -1) * 0.97; x, n = S.punto(np.array(s), np.array(th), 0.06 if sopra else 0.10); su = verso(np.cross(n, V(0.3, 0.1, 1.0)), n if sopra else V(0, 1, 0) + 0.7 * n); M += felce(seme * 20 + k, rng.uniform(0.38, 0.62)).posa(x, su)
        if sopra: M += cuscino(rng.uniform(0.30, 0.55), 0.10, seme * 20 + k).posa(x - n * 0.02, su)
    M.conta("piede")


# ------------------------------------------------------------------ le mura
FISSO = dict(alto=2.0, largo=2.2, su=2.25, giu=2.3)                                      # la sezione dove una spira incontra l'altra
onda = lambda u, dove, mezza: np.where(np.abs(np.asarray(u, float) - dove) < mezza, 0.5 + 0.5 * np.cos(np.pi * np.clip((np.asarray(u, float) - dove) / mezza, -1, 1)), 0.0)
GIRO = (2 * np.pi - 2 * (np.pi / 2 + 3.5 * PASSO)) / 4                                    # le quattro spire dietro, da una porta laterale all'altra


def giro_a():
    """Dietro: una spira che si alza come una collina."""
    M = Mucchio(); S = Spira(GIRO / 2, -GIRO / 2, lambda u: 2.0 + 0.95 * onda(u, 0.46, 0.44), lambda u: 2.2 - 0.04 * onda(u, 0.46, 0.44), lambda u: 2.25 + 0.40 * onda(u, 0.46, 0.44), lambda u: 2.3 + 0.95 * onda(u, 0.46, 0.44))
    altro = corpo(M, S, 32, 11, spine_alte=lambda u: 1.0 + 0.25 * float(onda(u, 0.46, 0.44))); piede(M, S, 11); gancio(S, S.lungo * 0.24, np.radians(62), 4, M); gancio(S, S.lungo * 0.74, np.radians(58), 5, M); return M.finisci(0.11, altro=unisci(altro), parla="spira a")


def giro_b():
    """Dietro: una spira che si abbassa."""
    M = Mucchio(); S = Spira(GIRO / 2, -GIRO / 2, lambda u: 2.0 - 0.42 * onda(u, 0.50, 0.40), lambda u: 2.2 + 0.04 * onda(u, 0.50, 0.40), lambda u: 2.25 - 0.10 * onda(u, 0.50, 0.40), lambda u: 2.3 - 0.42 * onda(u, 0.50, 0.40))
    altro = corpo(M, S, 32, 12); piede(M, S, 12); gancio(S, S.lungo * 0.22, np.radians(56), 6, M); gancio(S, S.lungo * 0.80, np.radians(60), 7, M); return M.finisci(0.11, altro=unisci(altro), parla="spira b")


# ------------------------------------------------------------------ la testa
# Assi suoi: il naso verso +z, y in alto, specchiata in x; il mento è posato a terra. Dal collo (z = -3,3) alla punta del naso (3,7) sono sette metri.
OCCHIO = V(0.99, 1.93, 0.36)                                                                # il mezzo dell'occhio (quello con x > 0)
GUARDA = V(0.86, 0.10, 0.50) / np.linalg.norm(V(0.86, 0.10, 0.50))                           # da che parte guarda da chiuso
ANGOLO = np.cross(V(0, 1, 0), GUARDA) / np.linalg.norm(np.cross(V(0, 1, 0), GUARDA))           # l'asse che va da un angolo dell'occhio all'altro (l'occhio è lungo così): ci gira la palpebra
OCCHIO_SU = np.cross(GUARDA, ANGOLO); ASSI_OCCHIO = np.stack([ANGOLO, OCCHIO_SU, GUARDA], 1)
bocca = lambda z: np.interp(z, [-0.75, -0.40, 0.05, 0.60, 1.15, 1.75, 2.30, 2.75, 3.15, 3.5, 4.0], [1.50, 1.34, 1.02, 0.80, 0.74, 0.68, 0.62, 0.68, 0.80, 0.80, 0.78])        # dove si toccano le labbra


NARICE = V(0.68, 1.55, 3.34); ASSE_NARICE = V(0.74, 0.0, 0.67) / np.linalg.norm(V(0.74, 0.0, 0.67)); DI_LATO = np.cross(V(0, 1, 0), ASSE_NARICE)                       # la narice: guarda in avanti e di fianco
VOLUTA = [tuple(NARICE - DI_LATO * (r * np.cos(np.radians(g))) * -1.0 + V(0, 1, 0) * (r * np.sin(np.radians(g))) + ASSE_NARICE * f) for g, r, f in ((-75, 0.17, 0.06), (-20, 0.21, 0.10), (35, 0.245, 0.09), (85, 0.27, 0.05), (130, 0.30, 0.0), (172, 0.33, -0.02), (212, 0.37, -0.03), (246, 0.42, -0.02), (272, 0.52, -0.05), (296, 0.68, -0.10))]


def _orbita(gradi, r, avanti=0.0, lungo=1.28):
    """Un punto attorno all'occhio, a `r` metri dal mezzo: zero gradi è l'angolo di dietro, novanta sopra. L'occhio è più lungo che alto."""
    g = np.radians(gradi); return tuple(OCCHIO + r * (lungo * np.cos(g) * ANGOLO + np.sin(g) * OCCHIO_SU) + avanti * GUARDA)


def _pezzi_testa(p):
    q = np.abs(p) * V(1, 0, 0) + p * V(0, 1, 1); x, y, z = q.T; c = lambda pt, r, k=0.04, s=None: catena(q, *curva(pt, r, 4), k, s)
    labbro_su = c([(0.0, 0.97, 3.60), (0.40, 1.00, 3.50), (0.78, 1.02, 3.08), (0.95, 0.87, 2.55), (1.00, 0.80, 2.05), (1.01, 0.85, 1.50), (1.07, 0.94, 0.95), (1.20, 1.10, 0.40), (1.36, 1.38, -0.14), (1.40, 1.62, -0.55)], [0.12, 0.14, 0.15, 0.16, 0.155, 0.145, 0.14, 0.135, 0.12, 0.05])
    labbro_giu = c([(0.0, 0.58, 3.40), (0.36, 0.60, 3.28), (0.70, 0.54, 2.85), (0.86, 0.45, 2.35), (0.92, 0.49, 1.80), (0.97, 0.56, 1.20), (1.07, 0.62, 0.65), (1.22, 0.82, 0.15), (1.38, 1.10, -0.32), (1.42, 1.30, -0.62)], [0.11, 0.12, 0.13, 0.135, 0.13, 0.125, 0.125, 0.12, 0.10, 0.04])
    naso = fondi(ellissoide(q, (0, 1.60, 3.14), (0.50, 0.43, 0.52)), ellissoide(q, (0.52, 1.50, 3.06), (0.36, 0.36, 0.46), giro(1, 30)), 0.06); naso = togli(naso, capsula(q, V(0, 1.20, 3.72), V(0, 1.72, 3.74), 0.05, 0.03), 0.07)
    arcata = c([(0.30, 2.06, 1.22), (0.66, 2.34, 0.98), (1.06, 2.50, 0.46), (1.36, 2.46, -0.16), (1.56, 2.58, -0.72)], [0.10, 0.18, 0.225, 0.19, 0.06])
    return q, x, y, z, c, labbro_su, labbro_giu, naso, arcata


def _formula_testa(p):
    q, x, y, z, c, labbro_su, labbro_giu, naso, arcata = _pezzi_testa(p)
    d = fondi(ellissoide(q, (0, 1.74, -0.95), (1.40, 1.12, 1.45)), catena(q, [(0, 1.55, -1.6), (0, 1.74, -2.6), (0, 1.84, -3.8)], [1.38, 1.66, 1.90], 0.1), 0.30)                                         # il cranio e il collo
    d = fondi(d, catena(q, [(0, 1.50, -0.3), (0, 1.38, 0.8), (0, 1.24, 1.9), (0, 1.24, 2.95)], [1.00, 0.78, 0.64, 0.60], 0.12, (0.84, 1.05, 1.0)), 0.25)                                                          # il muso
    d = fondi(d, ellissoide(q, (1.02, 1.30, -0.12), (0.54, 0.42, 0.90), giro(1, -18)), 0.16); d = fondi(d, ellissoide(q, (1.12, 0.86, -0.98), (0.68, 0.76, 0.88)), 0.13)                                             # lo zigomo e la ganascia
    d = fondi(d, catena(q, [(0.55, 0.62, -1.0), (0.42, 0.44, 0.5), (0.30, 0.36, 1.9), (0.0, 0.38, 3.0)], [0.72, 0.56, 0.48, 0.44], 0.1, (0.9, 1.1, 1.0)), 0.08)                                                   # la mandibola
    d = fondi(fondi(d, labbro_su, 0.055), labbro_giu, 0.045)
    # le pieghe che dal naso vanno indietro sulla guancia, una sopra l'altra: creste che seguono la pelle
    for quota, da, a_, alta in ((np.interp(z, [-0.1, 0.5, 1.1, 1.7, 2.3, 2.8], [1.74, 1.47, 1.27, 1.17, 1.20, 1.32]), 0.0, 2.75, 0.095), (np.interp(z, [0.8, 1.2, 1.7, 2.2, 2.6], [1.70, 1.57, 1.49, 1.51, 1.62]), 0.85, 2.55, 0.070)):
        s_ = y - quota; d = d - alta * np.where(s_ > 0, np.exp(-(s_ / 0.105) ** 2), np.exp(-(s_ / 0.045) ** 2)) * sm(da, da + 0.55, z) * sm(a_, a_ - 0.45, z) * sm(0.45, 0.62, x)
    d = fondi(d, naso, 0.10)
    d = fondi(d, c(VOLUTA, [0.035, 0.070, 0.095, 0.115, 0.120, 0.112, 0.100, 0.085, 0.060, 0.02]), 0.035)                                                                                                # la voluta attorno alla narice
    d = togli(d, ellissoide(q, NARICE + ASSE_NARICE * 0.10, (0.120, 0.165, 0.36), np.stack([DI_LATO, V(0, 1, 0), ASSE_NARICE], 1)), 0.045)
    # il dorso del naso e la fronte: una costa che sale fra gli occhi, a piastre che si coprono verso la nuca
    d = fondi(d, c([(0, 1.86, 2.60), (0, 1.95, 1.7), (0, 2.13, 0.95), (0, 2.50, 0.25), (0, 2.88, -0.45), (0, 2.94, -1.35)], [0.17, 0.22, 0.27, 0.28, 0.31, 0.18]), 0.12)
    w = z - 0.62 * x * x; passo = 0.40; sega = 1.0 - ((w / passo) % 1.0); d = d - 0.075 * sega ** 1.7 * sm(0.60, 0.42, x) * sm(0.45, 0.70, z) * sm(2.72, 2.50, z) * sm(1.45, 1.75, y)
    # la fronte aggrottata: due rughe che dal naso salgono alle corna
    d = fondi(d, c([(0.26, 2.28, 0.86), (0.36, 2.62, 0.40), (0.40, 2.88, -0.12), (0.34, 3.00, -0.55)], [0.05, 0.095, 0.10, 0.04]), 0.05); d = fondi(d, arcata, 0.055)
    d = fondi(d, np.linalg.norm(q - V(0.60, 2.60, -0.86), axis=1) - 0.39, 0.10); d = fondi(d, c([(0.92, 2.62, -0.62), (0.98, 2.66, -0.98), (0.80, 2.72, -1.28)], [0.05, 0.10, 0.05]), 0.05)
    # l'occhio chiuso: la fossa, il globo (la palpebra vera è un pezzo a parte), l'orlo di sotto, la borsa, le pieghe di sopra
    d = togli(d, ellissoide(q, OCCHIO + GUARDA * 0.20, (0.52, 0.42, 0.34), ASSI_OCCHIO), 0.09); d = fondi(d, ellissoide(q, OCCHIO, (0.47, 0.350, 0.350), ASSI_OCCHIO), 0.02)
    d = fondi(d, c([_orbita(g, 0.395, a_) for g, a_ in ((178, 0.06), (205, 0.10), (238, 0.13), (270, 0.14), (302, 0.13), (335, 0.10), (362, 0.06))], [0.035, 0.055, 0.068, 0.072, 0.068, 0.055, 0.035]), 0.025)
    d = fondi(d, c([_orbita(g, 0.555, a_) for g, a_ in ((198, 0.0), (232, 0.05), (270, 0.07), (308, 0.05), (342, 0.0))], [0.03, 0.055, 0.065, 0.055, 0.03]), 0.035)
    d = fondi(d, c([_orbita(g, 0.500, a_) for g, a_ in ((172, 0.04), (140, 0.06), (112, 0.08), (90, 0.08), (68, 0.08), (40, 0.06), (8, 0.04))], [0.035, 0.050, 0.060, 0.062, 0.060, 0.050, 0.035]), 0.025)
    # le rughe del muso, ad arco dietro la narice; il ricciolo sulla ganascia
    ro = np.hypot(y - 1.45, z - 3.02); d = d - 0.026 * np.cos((ro - 0.56) * 2 * np.pi / 0.17) * sm(0.50, 0.60, ro) * sm(1.10, 0.86, ro) * sm(0.42, 0.62, x) * sm(1.20, 1.34, y) * sm(2.0, 1.85, y) * (z < 3.05)
    ry, rz = y - 1.02, z + 1.16; ro = np.hypot(ry, rz); d = d - 0.055 * np.cos(np.arctan2(ry, -rz) - ro * 2 * np.pi / 0.215) * sm(0.66, 0.50, ro) * sm(0.02, 0.10, ro) * sm(1.05, 1.35, x)
    # la bocca: chiusa, ma non del tutto
    fessa = np.maximum(np.abs(y - bocca(z)) - 0.026, np.maximum(-d - 0.26, np.maximum(z - 4.0, -0.62 - z))); d = togli(d, fessa, 0.030)
    d = d - 0.018 * (rumore(p, 2.3, 5) - 0.5) - 0.010 * (rumore(p, 6.1, 6) - 0.5)
    return np.maximum(np.maximum(d, -0.12 - y), -3.35 - z)


def _pelle_testa(p):
    q, x, y, z, c, labbro_su, labbro_giu, naso, arcata = _pezzi_testa(p); liscia = np.minimum(np.minimum(labbro_su, labbro_giu), np.minimum(np.minimum(naso, arcata), np.linalg.norm(q - OCCHIO, axis=1) - 0.66)); return {"m": GIADA, "a": sm(0.03, 0.22, liscia) * sm(0.40, 0.62, np.hypot(x, 0.6 * (y < 1.9)))}


def su_pelle(p):
    """La venatura della testa: attorno e per il lungo, col passo che si stringe dove il muso si stringe (le scagliette davanti sono più piccole)."""
    z = np.linspace(-3.6, 4.2, 200); r = np.interp(z, [-3.6, -1.0, 0.6, 2.0, 4.2], [1.9, 1.5, 1.05, 0.80, 0.75]); v = np.concatenate([[0], np.cumsum(np.diff(z) / ((r[1:] + r[:-1]) / 2))]); v = (v[-1] - v) * 1.12; c = np.interp(p[:, 2], [-3.6, -1.0, 1.0, 4.2], [1.80, 1.50, 1.15, 1.10])
    return np.stack([np.arctan2(p[:, 0], p[:, 1] - c) * 1.12, PELLE - 6.3 + np.interp(p[:, 2], z, v)], 1)


def _strada(punti, quanti, piu=1.0, raggi=None):
    """Una curva dolce per quei punti, in `quanti` passi: i punti, il verso, due assi di traverso che non si avvitano, quanto è lunga, i raggi."""
    q = np.array([list(p) + [r] for p, r in zip(*curva(punti, raggi if raggi is not None else [0.0] * len(punti), 8))], float); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q[:, :3], axis=0), axis=1))]); t = np.linspace(0, 1, quanti) ** piu; C = np.stack([np.interp(t * s[-1], s, q[:, i]) for i in range(4)], 1); R, C = C[:, 3], C[:, :3]; T = np.gradient(C, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    return C, T, t, float(s[-1]), R


def _di_traverso(T, x0):
    X = [np.cross(x0, T[0])]
    for i in range(1, len(T)):
        x = X[-1] / np.linalg.norm(X[-1]); X.append(x - T[i] * (x @ T[i]))
    X = np.array(X); X /= np.linalg.norm(X, axis=1)[:, None]; return X, np.cross(T, X)


def _in_fuori(q, C):
    """Gira le facce di un pezzo chiuso tutte insieme: guardano via dalla curva `C`."""
    v = q.p[q.f]; m = v.mean(1); c = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])
    if (c * (m - C[np.linalg.norm(C[None] - m[:, None], axis=2).argmin(1)])).sum() < 0:
        q.f = q.f[:, ::-1].copy(); q.n = -q.n
    return q


def ciocca(punti, largo, spesso, seme=0, righe=16, lati=10, a=1.0, solchi=3, dritto=(0, 1, 0), dove=0.28, torce=0.0):
    """Una ciocca della criniera, della barba, della coda: spuma di mare diventata pietra. Segue la curva, piatta e scanalata, gonfia a un terzo e a punta in fondo."""
    if borgo.leggera():
        if largo < 0.09: return borgo.vuoto()
        righe, lati, solchi = max(5, righe // 3), 5, 0
    C, T, t, lunga, _ = _strada(punti, righe, 0.92); X, Y = _di_traverso(T, V(*dritto)); g_ = np.radians(torce) * t; X, Y = X * np.cos(g_)[:, None] + Y * np.sin(g_)[:, None], Y * np.cos(g_)[:, None] - X * np.sin(g_)[:, None]
    w = np.where(t < dove, 0.55 + 0.45 * np.sin(np.pi / 2 * t / dove), np.clip(1 - (np.maximum(t - dove, 0) / (1 - dove)) ** 1.55, 0, 1) ** 0.85) + 0.012; g = np.arange(lati + 1) * 2 * np.pi / lati; sotto = np.where(np.sin(g) < 0, 0.55, 1.0); gonfia = 1 + (0.24 * np.cos(solchi * 2 * np.arccos(np.clip(np.cos(g), -1, 1))) if solchi else 0 * g)
    P = C[:, None] + X[:, None] * (largo * w[:, None] * np.cos(g)[None])[..., None] + Y[:, None] * (spesso * w[:, None] ** 0.8 * (np.sin(g) * sotto * gonfia)[None])[..., None]
    return _in_fuori(borgo._griglia(P, np.stack([np.repeat(np.cos(g)[None], righe, 0), np.repeat((CORNO + min(lunga, 14) * t)[:, None], lati + 1, 1)], -1), m=GIADA, a=a, b=np.clip(np.repeat((t ** 1.4)[:, None], lati + 1, 1) * 0.85 + 0.20 * np.abs(np.cos(g))[None], 0, 1), s=np.random.default_rng(seme + 871).random()), C)


def corno(punti, raggi, seme=0, righe=26, lati=12, anelli=0.17, a=0.0, sopra=1.0):
    """Un corno (o un artiglio, un dente): tondo, con gli anelli della crescita che si spengono verso la punta."""
    if borgo.leggera():
        righe, lati, anelli = max(4, righe // 4), 5, 0
    C, T, t, lungo, R = _strada(punti, righe, 1.0, raggi); X, Y = _di_traverso(T, V(0.13, 0.21, 0.97)); g = np.arange(lati + 1) * 2 * np.pi / lati
    if anelli:
        R = R * (1 + 0.075 * np.cos(t * lungo / anelli * 2 * np.pi) * (1 - t) ** 0.8)
    costa = 1 + (0.05 * np.cos(5 * g + seme) if not borgo.leggera() else 0 * g); P = C[:, None] + R[:, None, None] * costa[None, :, None] * (np.cos(g)[None, :, None] * X[:, None] + np.sin(g)[None, :, None] * Y[:, None])
    return _in_fuori(borgo._griglia(P, np.stack([np.repeat((g * 0.32 - 1)[None], righe, 0), np.repeat((CORNO + np.minimum(t * lungo, 14.5))[:, None], lati + 1, 1)], -1), m=GIADA, a=a, b=np.repeat((t ** 1.25 * sopra)[:, None], lati + 1, 1), s=np.random.default_rng(seme + 61).random()), C)


def specchio(pezzi):
    """Gli stessi pezzi dall'altra parte (x cambiato di segno), con un altro numero a caso."""
    return [q.posa((0, 0, 0), (0, 0, 0), (-1, 1, 1)).copia(s=(q.s + 0.377) % 1.0) for q in pezzi if len(q.f)]


def lamina(punti, larghi, seme=0, a=0.5, spesso=0.03, dritto=(0, 1, 0)):
    """Una pinna o un orecchio: una foglia di pietra lungo una curva, con la nervatura in mezzo e l'orlo frastagliato."""
    righe = 9 if not borgo.leggera() else 4; C, T, t, lunga, _ = _strada(punti, righe); X = np.cross(V(*dritto)[None], T); X /= np.linalg.norm(X, axis=1)[:, None]; Y = np.cross(T, X)
    w = np.interp(t, np.linspace(0, 1, len(larghi)), larghi); u = np.array([-1.0, -0.55, 0.0, 0.55, 1.0]) if not borgo.leggera() else np.array([-1.0, 0.0, 1.0]); dente = 1 + (0.10 * (np.arange(righe) % 2) if not borgo.leggera() else 0) * (t > 0.1); alto = 0.35 * (1 - np.abs(u) ** 1.5) - 0.18; es = []
    for lato in (1, -1):
        P = C[:, None] + X[:, None] * (w * dente)[:, None, None] * u[None, :, None] + Y[:, None] * ((w[:, None] * alto[None]) * 0.55 + lato * spesso * (1 - np.abs(u) ** 2)[None])[..., None]; es.append(borgo._griglia(P, np.stack([np.repeat(u[None], righe, 0), np.repeat((CORNO + t * lunga)[:, None], len(u), 1)], -1), m=GIADA, a=a, b=np.clip(np.abs(u)[None] ** 3 * 0.8 + 0.3 * t[:, None], 0, 1), s=(seme * 0.618) % 1).orienta(lambda m, lato=lato: lato * Y[np.linalg.norm(C[None] - m[:, None], axis=2).argmin(1)]))
    return unisci(es)


def _corna():
    es = [corno([(0.56, 2.52, -0.78), (0.84, 3.26, -1.14), (1.26, 3.90, -1.82), (1.74, 4.58, -2.52), (2.02, 5.34, -2.92), (1.96, 6.02, -2.78)], [0.335, 0.290, 0.230, 0.170, 0.105, 0.018], 1, 34, 14), corno([(1.06, 3.60, -1.48), (1.12, 4.16, -1.06), (1.24, 4.76, -0.88), (1.44, 5.16, -0.96)], [0.175, 0.135, 0.082, 0.014], 2, 18, 10, 0.13), corno([(1.60, 4.34, -2.28), (2.14, 4.52, -2.52), (2.60, 4.98, -2.66), (2.74, 5.42, -2.54)], [0.140, 0.105, 0.062, 0.012], 3, 16, 9, 0.12)]
    return es + specchio(es)


def _denti():
    # le zanne di sopra scavalcano il labbro di sotto; quelle di sotto salgono in mezzo
    d = [(0.80, 0.96, 2.98, 0.68, 0.125, -1), (0.97, 0.80, 2.18, 0.40, 0.090, -1), (0.98, 0.80, 1.80, 0.25, 0.066, -1), (0.99, 0.84, 1.45, 0.23, 0.062, -1), (1.02, 0.90, 1.10, 0.21, 0.058, -1), (1.08, 1.00, 0.74, 0.18, 0.052, -1), (0.84, 0.50, 2.56, 0.52, 0.100, 1), (0.92, 0.50, 1.98, 0.26, 0.066, 1), (0.95, 0.56, 1.28, 0.22, 0.058, 1), (0.34, 0.92, 3.54, 0.24, 0.060, -1)]
    es = [corno([(x, y, z), (x + 0.050, y + v * l * 0.55, z + 0.03), (x + 0.010, y + v * l, z - 0.05 * v)], [r, r * 0.82, 0.006], 10 + i, 7, 7, 0, 0.0, 1.0).copia(b=0.9) for i, (x, y, z, l, r, v) in enumerate(d)]
    return es + specchio(es)


def strada(o, dietro, fuori, lungo, gradi, n=9, lato=None, onda_=0.0, fase=0.0):
    """Una strada per una ciocca: parte da `o` e gira nel piano fra `dietro` (zero gradi) e `fuori` (novanta), con gli angoli `gradi` dalla radice alla punta: così le punte si arricciano tonde."""
    o, dietro, fuori = V(*o), V(*dietro), V(*fuori); dietro = dietro / np.linalg.norm(dietro); fuori = fuori / np.linalg.norm(fuori); t = np.linspace(0, 1, 61); k = np.linspace(0, 1, len(gradi)); i = np.clip(np.searchsorted(k, t, "right") - 1, 0, len(gradi) - 2); w = (t - k[i]) / (k[i + 1] - k[i]); w = w * w * (3 - 2 * w) * 0.5 + w * 0.5
    g = np.radians(np.asarray(gradi, float)[i] * (1 - w) + np.asarray(gradi, float)[i + 1] * w); d = np.cos(g)[:, None] * dietro + np.sin(g)[:, None] * fuori; P = o + np.vstack([[0, 0, 0], np.cumsum((d[1:] + d[:-1]) / 2, axis=0)]) * lungo / 60
    if lato is not None: P = P + V(*lato) * (onda_ * (np.sin(t * 5.2 + fase) - np.sin(fase)) * t)[:, None]
    return [tuple(q) for q in P[np.linspace(0, 60, n).astype(int)]]


def _criniera():
    """Le ciocche partono da dietro le corna e dalla ganascia, a giri, e vanno verso il dorso: le prime si aprono a corona dietro la testa, quelle in alto si arricciano, quelle in basso scendono lungo il collo."""
    es = []; rng = np.random.default_rng(5150)
    for fila, (z0, r0, angoli, lungo, largo, apre) in enumerate(((-1.05, 1.34, (0, 22, 46, 71, 97, 121), 2.10, 0.27, 34.0), (-1.70, 1.50, (11, 35, 60, 86, 111), 2.55, 0.32, 20.0), (-2.35, 1.62, (0, 24, 49, 75, 100, 124), 2.60, 0.34, 11.0), (-3.00, 1.74, (12, 38, 64, 90, 115), 2.45, 0.34, 5.0))):
        for k, g in enumerate(angoli):
            a = np.radians(g + (rng.uniform(-4, 4) if g > 3 else 0)); d = V(np.sin(a), np.cos(a), 0); basso = float(sm(72, 112, g)); fuori = d * (1 - basso) + V(1.0, 0.10 - 0.05 * fila, 0) * basso; l = lungo * rng.uniform(0.86, 1.16) * (1.08 - 0.30 * basso); c = V(0, 1.62 + 0.08 * fila, z0); lato = V(d[1], -d[0], 0)
            punta = rng.uniform(95, 175) * (1 - basso) + rng.uniform(40, 85) * basso; gradi = (66, 26 + apre, 6 + apre, 2 + apre * 0.8, 24 + apre * 0.5, punta * 0.72, punta)
            P = np.array(strada(c + d * (r0 - 0.30), (0, -0.10 * basso, -1), fuori, l, gradi, 11, lato, rng.uniform(-0.16, 0.16) * (g > 3), rng.uniform(0, 6))); P[:, 1] = np.maximum(P[:, 1], 0.09 + 0.03 * np.arange(11) / 10)
            x = ciocca([tuple(q) for q in P], largo * rng.uniform(0.88, 1.14), 0.145, 100 * fila + k, 22, 12, dritto=d, torce=rng.uniform(-22, 22)); es += [x] + (specchio([x]) if g > 3 else [])
    return es


def _barba():
    """Il mento sul selciato è la prua di una barca, e la barba è l'onda che le si apre davanti: ciocche di spuma che vanno di fianco e indietro, una sull'altra, e in fondo si arricciano in su."""
    es = []
    for k, (x, y, z, gradi, l, w) in enumerate(((0.06, 0.24, 3.36, 58, 0.78, 0.150), (0.26, 0.25, 3.34, 80, 1.12, 0.195), (0.46, 0.27, 3.18, 97, 1.42, 0.225), (0.62, 0.29, 2.92, 112, 1.62, 0.235), (0.72, 0.30, 2.60, 125, 1.62, 0.220), (0.36, 0.44, 3.16, 104, 0.92, 0.130), (0.58, 0.46, 2.86, 120, 1.05, 0.135))):
        g = np.radians(gradi); d = V(np.sin(g), 0, np.cos(g)); es.append(ciocca(strada((x, y, z - 0.10), d, (0.10, 1, 0.06), l, (-20, -11, 0, 16, 56, 122), 10, (d[2], 0, -d[0]), 0.05, k * 1.3), w, 0.105, 300 + k, 18, 10, dritto=(-0.25 * d[0], 1, -0.25 * d[2]), torce=-10.0 + 6.0 * (k % 3)))
    es += [ciocca(strada((x, 0.40, 3.22), (0.9 * x, -0.45, 1.0), (x * 2.0, 1, 0.5), l, (-34, -24, 4, 40, 92, 140), 8), 0.115, 0.075, 312 + k, 12, 8, dritto=(0, 1, 0.5)) for k, (x, l) in enumerate(((0.05, 0.62), (0.21, 0.50)))]          # il pizzo, davanti
    for k, (x, y, z, l) in enumerate(((0.76, 0.36, 2.46, 1.00), (0.82, 0.33, 1.98, 1.10), (0.88, 0.33, 1.46, 1.15), (0.95, 0.34, 0.92, 1.20), (1.04, 0.38, 0.38, 1.25), (1.18, 0.46, -0.16, 1.30))):
        es.append(ciocca(strada((x - 0.05, y, z), (0.30, -0.10, -0.95), (0.55, 0.85, 0.0), l, (-22, -10, 0, 14, 62, 118), 9), 0.185, 0.095, 320 + k, 15, 10, dritto=(1, 0.25, 0.2)))
    # dietro la bocca, a ventaglio attorno al ricciolo della ganascia: le fiamme che si vedono di faccia
    for k, (x, y, z, su, l, w) in enumerate(((1.34, 1.95, -0.62, 38, 1.45, 0.20), (1.46, 1.62, -0.92, 20, 1.60, 0.23), (1.50, 1.20, -1.22, 4, 1.65, 0.24), (1.46, 0.78, -1.12, -10, 1.45, 0.22), (1.34, 0.46, -0.72, -14, 1.35, 0.20))):
        a = np.radians(su); es.append(ciocca(strada((x - 0.10, y, z), (0.62, np.sin(a) * 0.95, -0.80), (0.42, 0.90, 0.10), l, (-8, -4, 4, 18, 70, 128), 9), w, 0.115, 340 + k, 16, 10, dritto=(1, 0.2, 0.5)))
    return es + specchio(es)


def _ciglia():
    """Le sopracciglia: tre fiamme di spuma per parte, che dall'arcata vanno indietro; e un ciuffo sulla fronte."""
    es = [ciocca([(0.62, 2.40, 0.98), (0.98, 2.68, 0.52), (1.34, 2.80, -0.06), (1.62, 3.00, -0.62), (1.70, 3.34, -0.92), (1.60, 3.52, -0.88)], 0.17, 0.10, 401, 14, 10, dritto=(0.3, 1, 0.4)), ciocca([(0.92, 2.56, 0.62), (1.28, 2.62, 0.12), (1.58, 2.60, -0.42), (1.86, 2.72, -0.92), (1.96, 2.96, -1.12)], 0.15, 0.09, 402, 13, 10, dritto=(0.6, 1, 0.3)), ciocca([(0.40, 2.30, 1.18), (0.60, 2.62, 0.84), (0.84, 2.88, 0.40), (1.02, 3.20, 0.06), (1.00, 3.44, 0.00)], 0.13, 0.08, 403, 12, 10, dritto=(0.1, 1, 0.6)),
          ciocca([(0.16, 2.80, 0.10), (0.22, 3.12, -0.20), (0.26, 3.32, -0.62), (0.32, 3.62, -0.92), (0.30, 3.82, -0.86)], 0.15, 0.085, 404, 12, 10, dritto=(0.1, 1, 0.5))]
    return es + specchio(es)


def _baffi():
    """Due baffi di bronzo: partono di fianco al naso, scendono, si alzano e vanno indietro, sopra la testa di chi passa."""
    b = lambda P, r, seme: corno(P, r, seme, 54, 8, 0.0, 0.0)
    es = [b([(0.84, 1.24, 3.20), (1.14, 1.28, 3.56), (1.46, 1.80, 3.72), (1.62, 2.62, 3.46), (1.78, 3.28, 2.74), (2.04, 3.44, 1.86), (2.30, 3.08, 1.10), (2.50, 2.92, 0.42), (2.52, 3.22, -0.06), (2.40, 3.38, 0.26)], [0.102, 0.086, 0.069, 0.057, 0.048, 0.040, 0.033, 0.025, 0.017, 0.005], 21)]
    es = [q.copia(m=RAME, a=0.58, uv=np.column_stack([q.uv[:, 0], q.uv[:, 1] - 20.0])) for q in es]; return es + specchio(es)


def _palpebra(giri=9, lati=17):
    """La palpebra di sopra, chiusa, nei metri dell'occhio (x l'asse da un angolo all'altro, y in su, z dove guarda): un guscio che gira attorno a x, con l'orlo gonfio e due pieghe."""
    if borgo.leggera(): giri, lati = 4, 7
    t = np.linspace(-1, 1, lati); al = np.linspace(0, 1, giri) ** 1.25; e0 = -20.0 + 15.0 * t ** 2; A = np.radians(e0[None] + (118.0 - e0)[None] * al[:, None]); q = np.sqrt(np.clip(1 - (t * 0.985) ** 2, 0, 1)); piega = 0.012 * np.cos(al * 26.0) * (al > 0.02) * (al < 0.62); r = 0.402 + 0.030 * np.exp(-(al / 0.09) ** 2) + piega; P = np.stack([np.repeat((t * 0.525)[None], giri, 0), r[:, None] * q[None] * np.sin(A), r[:, None] * q[None] * np.cos(A)], -1)
    uv = np.stack([P[..., 0] * 1.1, PELLE + A * 0.4], -1); es = [borgo._griglia(P, uv, m=GIADA, a=0.0, b=np.repeat((0.85 * np.exp(-(al / 0.07) ** 2) + 0.10)[:, None], lati, 1), s=0.42).orienta(lambda m: m * V(0.3, 1, 1))]
    orlo = np.stack([P[0], P[0] * V(1, 0.90, 0.90)], 0); es.append(borgo._griglia(orlo, uv[:2], m=GIADA, a=0.0, b=0.6, k=0.6, s=0.42).orienta(V(0, -1, 0.2))); return unisci(es)


def _posto_occhio(q, lato=1):
    q = q.posa((0, 0, 0), ASSI_OCCHIO).posa(OCCHIO); return q if lato > 0 else specchio([q])[0].copia(s=q.s)


PASSO_TESTA, TRIANGOLI_TESTA = float(os.environ.get("PASSO_TESTA", 0.032)), int(os.environ.get("TRIANGOLI_TESTA", 46000))        # (per provare in fretta: PASSO_TESTA=0.06 TRIANGOLI_TESTA=20000)


_PELLI = {}


def _pelle_scolpita():
    """La pelle della testa è il calcolo più lungo di tutti (minuti). Con TIENI_PELLE=cartella resta da parte, e barba, corna e criniera si provano in pochi secondi."""
    f = os.environ.get("TIENI_PELLE", ""); f = f and os.path.join(f, "pelle_testa%s.pkl" % ("_l" if borgo.leggera() else ""))
    if borgo.leggera() in _PELLI:                                                                   # (serve due volte: la testa vera e la polena della barca)
        return _PELLI[borgo.leggera()].copia()
    if f and os.path.exists(f):
        return Pezzo(**pickle.load(open(f, "rb")))
    t = scolpito(lambda p: (_formula_testa(p), _pelle_testa(p)), (-2.35, -0.2, -3.45), (2.35, 3.45, 4.05), PASSO_TESTA, TRIANGOLI_TESTA, luce=(0.05, 0.14, 0.38), largo=0.16, seme=7); t.uv = su_pelle(t.p)
    if f:
        pickle.dump({k: getattr(t, k) for k in ("p", "f", "n") + Pezzo.CAMPI}, open(f, "wb"))
    _PELLI[borgo.leggera()] = t; return t.copia()


def _trucco(P):
    """Quello che farebbe un pittore perché la faccia si legga da trenta metri, di fronte e col sole in alto: scuro dove la forma rientra (le orbite, sotto lo zigomo, l'attacco delle labbra),
    chiaro su quello che sporge. Lo dice la formula stessa: quanto vuoto c'è davanti alla pelle, a un palmo e a mezzo metro, e quanta pietra dietro."""
    p, n = P.p, P.n; d0 = _formula_testa(p); davanti = lambda h: np.clip((_formula_testa(p + n * h) - d0) / h, 0, 1); dietro = lambda h: np.clip((d0 - _formula_testa(p - n * h)) / h, 0, 1)
    incavo = 1 - (0.35 * davanti(0.16) + 0.65 * davanti(0.42)); sporge = 1 - (0.6 * dietro(0.18) + 0.4 * dietro(0.42)); q, x, y, z, c, su, giu, naso, arcata = _pezzi_testa(p)
    labbra = np.minimum(su, giu); attacco = sm(0.010, 0.045, labbra) * sm(0.24, 0.10, labbra) * sm(1.62, 1.40, y); o = (q - OCCHIO) @ ASSI_OCCHIO / V(0.62, 0.46, 0.60); fossa = sm(1.55, 1.05, np.linalg.norm(o, axis=1)) * sm(0.02, 0.12, arcata)
    zigomo = np.exp(-((y - np.interp(z, [-0.9, 0.0, 0.9], [1.02, 0.98, 1.06])) / 0.20) ** 2) * sm(-1.1, -0.5, z) * sm(1.0, 0.3, z) * sm(0.05, 0.14, labbra)
    scuro = np.clip(0.95 * sm(0.42, 0.95, incavo) + 0.70 * attacco + 0.80 * fossa + 0.55 * zigomo, 0, 1); chiaro = sm(0.35, 0.80, sporge) * (1 - scuro)
    return P.copia(k=P.k * (1 - 0.74 * scuro), b=np.maximum(P.b * (1 - 0.8 * scuro), 0.72 * chiaro))


def testa():
    """La testa del drago, che dorme col mento sul selciato: la prima cosa che vede chi arriva."""
    M = Mucchio(); M += _trucco(_pelle_scolpita()); M.conta("testa")
    M += _corna(); M.conta("corna"); M += _denti(); M.conta("denti"); M += _criniera(); M.conta("criniera"); M += _barba(); M.conta("barba"); M += _baffi(); M.conta("baffi"); M += _ciglia(); M.conta("ciglia")
    es = [lamina([(1.30, 2.30, -1.02), (1.72, 2.36, -1.34), (2.14, 2.14, -1.86), (2.30, 1.74, -2.36)], (0.10, 0.27, 0.22, 0.02), 31, 0.5, 0.035, (0.3, 1, 0.2))]; M += es + specchio(es); M.conta("orecchie")
    if borgo.leggera() or os.environ.get("PALPEBRE"):                                                                                  # da lontano gli occhi sono chiusi e basta; da vicino la palpebra è un pezzo a parte, che si alza
        M += [_posto_occhio(_palpebra(), x) for x in (1, -1)]
    annota("narici", "drago_testa", tuple(NARICE + ASSE_NARICE * 0.2), tuple((NARICE + ASSE_NARICE * 0.2) * V(-1, 1, 1))); annota("occhi", "drago_testa", tuple(OCCHIO), tuple(OCCHIO * V(-1, 1, 1))); annota("assi_occhio", "drago_testa", tuple(ANGOLO), tuple(OCCHIO_SU), tuple(GUARDA)); annota("corna", "drago_testa", (1.46, 4.62, -2.72), (-1.46, 4.62, -2.72), (1.62, 5.02, -1.44), (-1.62, 5.02, -1.44))
    return M.finisci(0.075, parla="testa")


# ------------------------------------------------------------------ gli attrezzi di chi sta sull'acqua
def listello(punti, w, h, su=(0, 1, 0), m=TAVOLA, a=0.2, seme=0, n=6, capi=True, b=0.55, k=1.0):
    """Un listello, un orlo di barca, un'asta squadrata che segue una curva: largo `w` di traverso, spesso `h` verso `su`."""
    if borgo.leggera():
        if max(w, h) < 0.045: return borgo.vuoto()
        n = max(2, n // 3)
    q = np.array(curva(punti, [0.0] * len(punti), n)[0], float) if len(punti) > 2 else np.asarray(punti, float); T = np.gradient(q, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; Y = V(*su)[None] - T * (T @ V(*su))[:, None]; Y /= np.maximum(np.linalg.norm(Y, axis=1), 1e-9)[:, None]; X = np.cross(Y, T)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); caso = np.random.default_rng(seme + 881).random(); g = [(-1, 1), (1, 1), (1, -1), (-1, -1)]; es = []
    for i in range(4):
        (x0, y0), (x1, y1) = g[i], g[(i + 1) % 4]; P = np.stack([q + X * (x0 * w / 2) + Y * (y0 * h / 2), q + X * (x1 * w / 2) + Y * (y1 * h / 2)], 1); l = w if i % 2 == 0 else h
        es.append(borgo._griglia(P, np.stack([np.repeat(np.array([0, l])[None] + caso * 9 + i * 0.3, len(q), 0), np.repeat(s[:, None], 2, 1) + caso * 17], -1), m=m, a=a, b=b if l == min(w, h) else b * 0.5, s=caso, k=k, g=i).orienta(X[0] * (x0 + x1) + Y[0] * (y0 + y1) if len(q) == 2 else (lambda m_, i=i: (X * (g[i][0] + g[(i + 1) % 4][0]) + Y * (g[i][1] + g[(i + 1) % 4][1]))[np.linalg.norm(q[None] - m_[:, None], axis=2).argmin(1)])))
    if capi:
        for e, v in ((0, -1), (-1, 1)):
            P = np.array([q[e] + X[e] * (x * w / 2) + Y[e] * (y * h / 2) for x, y in g]); es.append(Pezzo(P, [(0, 1, 2), (0, 2, 3)], np.array([(0, 0), (w, 0), (w, h), (0, h)]) + caso * 5, m=m, a=min(1.0, a + 0.15), b=b, s=caso, k=k, g=9).orienta(T[e] * v))
    return unisci(es)


def scafo(lungo=4.0, largo=1.3, alto=0.55, seme=0, corsi=5, righe=13, da=-1.0, a=(0.10, 0.45), prua=0.42, coste=5, panche=2, poppa=0.50, spesso=0.024, grigio=0.6, dipinta=()):
    """Una barca a fasciame: ogni corso copre quello di sotto. x di traverso, z per il lungo (la prua a +z), y in su dalla chiglia (0). `da`: da dove comincia (-1 la poppa, 0 metà barca)."""
    rng = np.random.default_rng(seme + 1171)
    if borgo.leggera():
        corsi, righe, coste = 2, max(4, righe // 3), 0
    t = np.linspace(da, 1, righe); B = lambda t: largo / 2 * np.where(t < 0, 1 - (1 - poppa) * np.abs(t) ** 2.6, np.clip(1 - np.abs(t) ** 2.5, 0, 1) ** 0.85 + 0.012); H = lambda t: alto * (1 + prua * np.maximum(t, 0) ** 2.2 + 0.16 * np.maximum(-t, 0) ** 2); K = lambda t: alto * np.where(t > 0, 0.80 * np.abs(t) ** 4.5, 0.16 * np.abs(t) ** 3)
    def sup(t, v, fuori=0.0):
        g = v * np.pi / 2; x, y = B(t) * np.sin(g) ** 0.82, K(t) + (H(t) - K(t)) * (1 - np.cos(g)) ** 0.92; nx, ny = np.sin(g) * 1.0, -np.cos(g) * 1.0; return np.stack([x + nx * fuori, y + ny * fuori, t * lungo / 2], -1)
    es = []; vv = np.linspace(0.02, 1.0, corsi + 1)
    for lato in (1, -1):
        for i in range(corsi):
            v0, v1 = vv[i] - (0.030 if i else 0.0), vv[i + 1]; vt = np.array([v0, v0, (v0 + v1) / 2, v1]) if not borgo.leggera() else np.array([v0, v1]); f = np.array([0.0, spesso, spesso * 0.62, spesso * 0.10]) if not borgo.leggera() else np.array([spesso * 0.5, 0.0]); P = sup(t[:, None] + 0 * vt[None], np.repeat(vt[None], righe, 0), f[None]) * V(lato, 1, 1); s = rng.random()
            es.append(borgo._griglia(P, np.stack([np.repeat((vt * largo * 0.8)[None], righe, 0) + s * 9, np.repeat((t * lungo / 2)[:, None], len(vt), 1) + s * 17], -1), **(dict(m=TAVOLA, a=rng.uniform(*a)) if corsi - 1 - i >= len(dipinta) or dipinta[corsi - 1 - i] is None else dict(m=GESSO, a=dipinta[corsi - 1 - i])), b=np.repeat(np.array([0.2, 0.9, 0.12, 0.2] if len(vt) == 4 else [0.3, 0.2])[None], righe, 0), s=s * (1 - grigio) + grigio * rng.uniform(0.5, 1.0)).orienta(lambda m, lato=lato: np.stack([m[:, 0] * 2 + lato * 0.02, m[:, 1] - alto * 1.2, 0 * m[:, 0]], 1)))
        vt = np.linspace(0.0, 1.0, 5 if not borgo.leggera() else 3); P = sup(t[:, None] + 0 * vt[None], np.repeat(vt[None], righe, 0), -0.008) * V(lato, 1, 1); es.append(borgo._griglia(P, np.stack([np.repeat((vt * largo * 0.8)[None], righe, 0), np.repeat((t * lungo / 2)[:, None], len(vt), 1) + 3], -1), m=TAVOLA, a=a[1], b=0.1, s=0.62, k=0.80).orienta(lambda m, lato=lato: np.stack([-m[:, 0] * 2 - lato * 0.02, alto * 1.2 - m[:, 1], 0 * m[:, 0]], 1)))
        es.append(listello([tuple(q) for q in (sup(t, 0 * t + 1.0) * V(lato, 1, 1) + V(0, 0.012, 0))[:: 2 if righe > 6 else 1]], 0.062, 0.040, (0, 1, 0), LEGNO, 0.0, seme + lato, 3))
        for c in np.linspace(max(da, -0.82) + 0.10, 0.72, coste) if coste else []:
            vt = np.linspace(0.05, 0.96, 6); es.append(listello([tuple(q) for q in sup(0 * vt + c, vt, -0.026) * V(lato, 1, 1)], 0.050, 0.030, (lato * -0.4, 1, 0), LEGNO, 0.0, seme + int(c * 50), 2))
    # la chiglia, il dritto di prua, le panche
    tk = np.linspace(da, 1.0, 9); C = [tuple(q) for q in np.stack([0 * tk, K(tk) - 0.02, tk * lungo / 2], 1)] + [(0, float(H(np.array(1.0))) + 0.10, lungo / 2 + 0.05)]; es.append(listello(C, 0.055, 0.075, (0, 1, 0.02), LEGNO, 0.0, seme + 5, 3))
    for j in range(panche):
        c = max(da, -0.8) + (0.65 - max(da, -0.8)) * (j + 0.6) / panche; w = float(B(np.array(c))) * 1.72; es.append(asse((w / 2, 0.016, 0.10), seme + 30 + j, a=a[0]).posa((0, alto * 0.62, c * lungo / 2)))
    if da <= -1.0:
        vt = np.linspace(0.02, 1.0, 5); q = sup(0 * vt - 1.0, vt); P = np.stack([q, q * V(-1, 1, 1)], 1); es.append(borgo._griglia(P, np.stack([P[..., 0], P[..., 1] + 11], -1)[..., ::-1], m=TAVOLA, a=a[1], b=0.3, s=0.7).orienta(V(0, 0, -1)))
    return unisci(es)


def sfera(r, giri=9, lati=14, m=PERLA, a=0.85, b=0.0, s=0.5, schiaccia=1.0):
    """Una perla. Con `a` alto fa luce da sé."""
    if borgo.leggera():
        giri, lati = max(4, giri // 2), max(6, lati // 2)
    t = np.linspace(-np.pi / 2, np.pi / 2, giri); g = np.arange(lati + 1) * 2 * np.pi / lati; P = np.stack([r * np.cos(t)[:, None] * np.sin(g)[None], np.repeat(r * schiaccia * np.sin(t)[:, None], lati + 1, 1), r * np.cos(t)[:, None] * np.cos(g)[None]], -1); q = borgo._griglia(P, np.stack([np.repeat((g / 6.2832)[None], giri, 0), np.repeat((t / np.pi + 0.5)[:, None], lati + 1, 1)], -1), m=m, a=a, b=b, s=s).orienta(lambda m: m)
    v = q.p[q.f]; q.f = q.f[np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1) > 1e-10]; q.n = q.p / np.maximum(np.linalg.norm(q.p, axis=1), 1e-9)[:, None]; return q


def perla_appesa(dove, r=0.12, filo=0.35, seme=0, M=None, forza=1.0, raggio=3.6, rete=True):
    """Una perla che fa lume, in una reticella di spago, appesa per `filo` metri sotto `dove`."""
    o = V(*dove) - V(0, filo + r, 0); es = [sfera(r, s=(seme * 0.618) % 1).posa(o)]
    if rete:
        for k in range(4):
            g = np.pi * k / 4 + seme; d = V(np.sin(g), 0, np.cos(g)); t = np.linspace(-0.5, 0.5, 7) * np.pi; es.append(corda([tuple(o + (d * np.cos(x) * 1.03 + V(0, np.sin(x) * 1.03, 0)) * r) for x in t] + [tuple(o + (-d * np.cos(x) * 1.03 + V(0, np.sin(x) * 1.03, 0)) * r) for x in t[::-1][1:]], 0.0055, seme + k, 3, r * 0.5, a=0.2))
    es += [tornito([(0.030, 0), (0.034, 0.018), (0.020, 0.040), (0.010, 0.055)], 8, seme, RAME, 0.3).posa(o + V(0, r - 0.006, 0)), corda([tuple(o + V(0, r + 0.04, 0)), tuple(V(*dove))], 0.0075, seme, 4, 0.2, a=0.25)]
    if M is not None:
        M.lume(o, raggio, forza, r)
    return unisci(es)


def gancio(S, s, th, seme=0, M=None):
    """Un gancio di bronzo che esce fra due scaglie, con una perla appesa: sono i lampioni di chi abita attorno al drago."""
    x, n = S.punto(np.array(s), np.array(th), 0.02); v = verso_piano(n); C = [tuple(x - n * 0.10), tuple(x + n * 0.14 + V(0, 0.10, 0)), tuple(x + n * 0.20 + v * 0.22 + V(0, 0.20, 0)), tuple(x + n * 0.16 + v * 0.46 + V(0, 0.12, 0)), tuple(x + n * 0.14 + v * 0.52 - V(0, 0.02, 0))]
    M += [tronco(C, [0.040, 0.036, 0.030, 0.024, 0.014], seme, 7, 0.07, 0.02, ("niente", "punta"), 0.0, RAME).copia(a=0.45), perla_appesa(C[-1], 0.165, 0.16, seme, M, 1.35, 5.0)]


verso_piano = lambda n: V(n[0], 0, n[2]) / max(np.hypot(n[0], n[2]), 1e-6)


def cesta(r=0.24, alta=0.24, seme=0, dentro=None):
    """Una cesta di vimini: giunchi intrecciati a giri. `dentro`: pezzi da metterci."""
    es = []; rng = np.random.default_rng(seme)
    for k in range(5) if not borgo.leggera() else []:
        y = 0.03 + (alta - 0.05) * k / 4; w = r * (0.74 + 0.28 * (k / 4) ** 0.7); g = np.linspace(0, 2 * np.pi, 13) + rng.uniform(0, 6); q = w + 0.010 * np.cos(g * 6 + k * np.pi); es.append(tronco(np.stack([q * np.sin(g), y + 0.006 * np.sin(g * 3 + k), q * np.cos(g)], 1), [0.027] * 13, seme * 7 + k, 4, 0.16, 0.05, ("niente", "niente"), 0.0, PAGLIA).copia(a=0.30))
    es.append(tornito([(r * 0.70, 0.015), (r * 0.95, alta * 0.9), (r * 0.80, alta * 0.72), (0, alta * 0.62)], 10, seme, PAGLIA, 0.7)); return unisci(es + (dentro or []))


def bitta(alta=0.62, r=0.15, seme=0, giri=3, gomena=True):
    """Una bitta di pietra, coi giri di gomena."""
    es = [tornito([(r * 1.15, -0.05), (r, 0.06), (r * 0.92, alta * 0.62), (r * 1.30, alta * 0.78), (r * 1.36, alta * 0.90), (r * 1.05, alta), (0.0, alta + 0.02)], 12, seme, PIETRA, 0.35, 0.03)]
    if gomena:
        t = np.linspace(0, giri * 2 * np.pi, giri * 9 + 1); es.append(tronco(np.stack([(r + 0.024) * np.sin(t), alta * 0.18 + 0.062 * t / 6.2832, (r + 0.024) * np.cos(t)], 1).tolist(), [0.030] * len(t), seme, 5, 0.09, 0.0, ("niente", "niente"), 0.0, PAGLIA, tondo=True).copia(a=0.3))
    return unisci(es)


def rotolo(r=0.34, seme=0, giri=4, corda_=0.032):
    """Una gomena acciambellata per terra."""
    t = np.linspace(0, giri * 2 * np.pi, giri * 14 + 1); q = 1 - t / t[-1]; return tronco(np.stack([(r * (0.45 + 0.55 * q)) * np.sin(t), corda_ + 0.052 * (0.5 - 0.5 * np.cos(t / 2.7 + seme)) + 0.03 * (1 - q), (r * (0.45 + 0.55 * q)) * np.cos(t)], 1).tolist(), [corda_] * len(t), seme, 5, 0.10, 0.0, ("taglio", "taglio"), 0.0, PAGLIA, tondo=True).copia(a=0.35)


# ------------------------------------------------------------------ il collo, le spire sopra le porte di lato, la coda
A_TESTA, A_COLLO = -0.3567, -0.6136                                                          # dove la testa si attacca al collo, e dove il collo diventa la prima spira
MEZZO_ARCO = 3.5 * PASSO                                                                   # la spira che scavalca la porta di lato: sette tratti di mura


def collo():
    """Il collo: esce da sotto la criniera, si alza in una gobba e scende nella prima spira."""
    M = Mucchio(); S = Spira(A_TESTA, A_COLLO, lambda u: 2.0 - 0.16 * sm(0.35, 0.0, u) + 0.62 * onda(u, 0.60, 0.42), lambda u: 2.2 - 0.32 * sm(0.40, 0.0, u), lambda u: 2.25 - 0.36 * sm(0.40, 0.0, u) + 0.20 * onda(u, 0.60, 0.42), lambda u: 2.3 - 0.30 * sm(0.40, 0.0, u) + 0.62 * onda(u, 0.60, 0.42), sposta=lambda u: -0.62 * sm(0.55, 0.0, u))
    altro = corpo(M, S, None, 21, spine_alte=lambda u: 0.0 if u < 0.24 else 1.10); piede(M, S, 21, 4, 3, lambda s: s < 2.6); gancio(S, 6.6, np.radians(60), 1, M); return M.finisci(0.10, altro=unisci(altro), parla="collo")


def _arco():
    L = 2 * MEZZO_ARCO * R0; c = lambda u: (np.cos(np.pi * np.clip((np.asarray(u, float) - 0.5) * L / 13.74, -1, 1)) + 1) / 2; alto = lambda u: 2.0 + 5.9 * c(u) ** 0.85; lontano = lambda u: sm(8.2, 10.3, np.abs((np.asarray(u, float) - 0.5) * L))
    return Spira(MEZZO_ARCO, -MEZZO_ARCO, alto, lambda u: 2.2 - 0.30 * c(u), lambda u: 2.25 - 0.35 * c(u), lambda u: (2.3 - 0.42 * c(u)) * (1 - lontano(u)) + (alto(u) + 0.3) * lontano(u), ventre=lambda u: (82.0 + 46.0 * sm(0.0, 0.5, c(u)), 182.0 + 50.0 * sm(0.0, 0.5, c(u))))


def arco():
    """Le porte di lato: ci si passa sotto una spira che s'inarca. Attorno alla spira, in cima, la gente ha passato tre volte una gomena, e ci ha appeso le perle."""
    M = Mucchio(); S = _arco(); altro = corpo(M, S, None, 31, spine_alte=lambda u: 1.0 + 0.30 * float(onda(u, 0.5, 0.4))); mezzo = S.lungo / 2
    for k, ds in enumerate((-2.35, 0.0, 2.35)):
        t = np.linspace(0, 2 * np.pi, 27); P, _ = S.punto(mezzo + ds + 0.10 * np.sin(t * 2 + k), t, 0 * t + 0.13); M += tronco(P.tolist(), [0.050] * len(t), 40 + k, 7, 0.22, 0.0, ("niente", "niente"), 0.0, PAGLIA, tondo=True).copia(a=0.35)
        sotto = S.punto(np.array(mezzo + ds), np.array(np.pi), 0.12)[0]; M += perla_appesa(sotto, 0.34 if k == 1 else 0.24, 0.80 if k == 1 else 0.42, 44 + k, M, 1.6, 7.0)
        for i in range(2):                                                                            # campanelle fasciate di stoffa: nessuno deve svegliarlo
            M += campanella_muta(tuple(S.punto(np.array(mezzo + ds + (0.7 if i else -0.7) * (1 if k else 0.8)), np.array(np.pi + (0.35 if i else -0.4)), 0.02)[0]), 0.40 + 0.16 * i, 50 + 3 * k + i)
    M.conta("gomene"); gancio(S, mezzo - 10.6, np.radians(66), 2, M); gancio(S, mezzo + 10.6, np.radians(66), 3, M); piede(M, S, 31, 8, 6, lambda s: abs(s - mezzo) < 11.5); return M.finisci(0.12, altro=unisci(altro), parla="arco")


def campanella_muta(dove, filo=0.4, seme=0, r=0.085, M=None):
    """Una campanella di bronzo col batacchio fasciato di tela."""
    o = V(*dove) - V(0, filo, 0); es = [corda([tuple(V(*dove)), tuple(o)], 0.006, seme, 3, 0.3, a=0.2), tornito([(r * 0.95, -r * 1.7), (r * 0.80, -r * 1.35), (r * 0.70, -r * 0.55), (r * 0.42, -r * 0.10), (0.0, 0.0)], 10, seme, RAME, 0.5)]
    es[1] = es[1].posa(o); g = np.arange(9) * 2 * np.pi / 8; y = np.linspace(0, 1, 4); P = np.stack([(r * (0.98 + 0.10 * np.sin(y * np.pi))[:, None] * np.sin(g)[None]), np.repeat((-r * (1.62 - 0.62 * y))[:, None], 9, 1), (r * (0.98 + 0.10 * np.sin(y * np.pi))[:, None] * np.cos(g)[None])], -1); es.append(telo(P, seme, 0.006, a=0.0, doppio=False).orienta(lambda m: m * V(1, 0, 1)).posa(o))
    coda_ = np.array([[(r * 1.02 + 0.004, -r * 1.2 - 0.16 * t_, x_ * 0.022 + 0.02 * np.sin(t_ * 3)) for x_ in (-1, 1)] for t_ in np.linspace(0, 1, 4)]); es.append(al_vento(telo(coda_, seme + 1, 0.004, a=0.0)).posa(o, (0, seme * 77.0, 0))); return unisci(es)


GAMBA = [(-0.95, 3.05, 1.15), (-1.45, 1.95, 1.80), (-0.55, 0.98, 1.78), (0.02, 0.52, 1.72), (1.15, 0.26, 1.72)]          # la strada della gamba: spalla, gomito, polso, palmo, dita (x verso la porta, z in fuori)
DITA = [((0.30, 0.42, 1.38), (0.92, 0.50, 1.10), (1.42, 0.20, 1.02)), ((0.38, 0.45, 1.66), (1.10, 0.56, 1.58), (1.66, 0.20, 1.58)), ((0.32, 0.42, 1.94), (0.95, 0.50, 2.10), (1.44, 0.20, 2.18)), ((-0.30, 0.40, 2.00), (-0.62, 0.42, 2.18), (-0.98, 0.18, 2.26))]


def zampa():
    """Una delle quattro zampe: il drago dorme coi gomiti in fuori, e le spire delle porte ci si appoggiano. x va verso la porta, z in fuori dal corpo; l'altra è allo specchio."""
    M = Mucchio(); osso = Tubo(GAMBA, [1.02, 0.60, 0.40, 0.40, 0.18], 4)
    def f(p):
        d = fondi(ellissoide(p, (-1.0, 3.00, 0.95), (1.20, 1.45, 0.98)), catena(p, *curva(GAMBA[:4], [0.92, 0.56, 0.36, 0.34], 5), 0.12), 0.35); d = fondi(d, ellissoide(p, (0.10, 0.46, 1.70), (0.56, 0.32, 0.50)), 0.12)
        d = fondi(d, ellissoide(p, (-1.42, 1.98, 1.86), (0.46, 0.52, 0.42)), 0.12)                                             # il gomito
        for (a_, b_, c_), r in zip(DITA, (0.185, 0.20, 0.185, 0.160)):
            dito = catena(p, *curva([a_, b_, c_], [r, r * 1.05, r * 0.72], 5), 0.03); nocca = np.minimum(np.linalg.norm(p - V(*b_), axis=1) - r * 1.22, np.linalg.norm(p - (V(*b_) * 0.45 + V(*c_) * 0.55) - V(0, 0.03, 0), axis=1) - r * 1.02); d = fondi(d, fondi(dito, nocca, 0.05), 0.09)
        # i muscoli e le pieghe del gomito e del polso
        dd, s, an, r = osso.misura(p); d = d - 0.035 * np.cos(s * 14.0) * sm(0.55, 0.30, np.abs(s - 1.35)) * sm(-0.2, 0.6, np.cos(an)) - 0.018 * (rumore(p, 2.4, 3) - 0.5); return np.maximum(d, -0.10 - p[:, 1])
    q = scolpito(lambda p: (f(p), {"m": GIADA, "a": 0.55 + 0.45 * sm(0.55, 1.4, p[:, 1])}), (-2.45, -0.15, -0.10), (2.0, 4.6, 2.75), 0.045, 7000, luce=(0.05, 0.14, 0.36), seme=3); dd, s, an, r = osso.misura(q.p); q.uv = np.stack([an * 27 / (2 * np.pi * 8.5), PELLE - 4 + s * 1.25], 1); M += q; M.conta("zampa")
    for (a_, b_, c_), l in zip(DITA, (0.52, 0.58, 0.52, 0.44)):
        d = V(*c_) - V(*b_); d[1] = 0; d /= np.linalg.norm(d); c = V(*c_); M += corno([tuple(c - d * 0.10 + V(0, 0.03, 0)), tuple(c + d * 0.16 * l / 0.5 + V(0, 0.10, 0)), tuple(c + d * 0.38 * l / 0.5 + V(0, 0.02, 0)), tuple(c + d * l + V(0, -0.17, 0))], [0.105, 0.110, 0.075, 0.008], 60 + int(l * 100), 10, 8, 0.0, 0.0)
    M.conta("artigli")
    for k, (y, su, l, w) in enumerate(((2.42, 34, 1.25, 0.21), (2.05, 14, 1.45, 0.24), (1.66, -6, 1.20, 0.20))):            # le fiamme di spuma dietro il gomito
        a_ = np.radians(su); M += ciocca(strada((-1.62, y, 1.92), (-0.90, np.sin(a_), 0.22), (-0.10, 1.0, 0.10), l, (-6, 0, 6, 26, 80, 140), 9), w, 0.105, 70 + k, 14, 10, dritto=(0.2, 0.3, 1))
    # la spalla è coperta di scaglie come il fianco a cui si attacca
    corpo(M, Serpe([(-0.75, 5.2, 0.35, 0.55), (-0.88, 4.35, 0.62, 0.86), (-1.02, 3.30, 0.98, 1.17), (-1.22, 2.55, 1.42, 0.90), (-1.42, 1.98, 1.80, 0.56)], 1, (179.0, 181.0), (0, 0, 1)), None, 71, 0, False, rotte=0.02, pancia=False, via=lambda s, th: s < 0.25)
    # le piastre che scendono sul davanti della gamba
    for k, t in enumerate(np.linspace(0.40, 0.80, 5)):
        p, d, r = osso.punto(t); n = verso_su(d); M += squama(900 + k, 0.05, 0.0, 0.05).posa((0, 0, 0), (0, 0, 0), (r * 0.62, 1.0, 0.46)).posa(p + n * (r + 0.02) - d * 0.12, np.stack([np.cross(n, d), n, d], 1))
    M.conta("fiamme"); return M.finisci(0.08, parla="zampa")


verso_su = lambda d: (lambda n: n / np.linalg.norm(n))(V(0.35, 1, 0.25) - V(*d) * (V(*d) @ V(0.35, 1, 0.25)))


class Serpe(Spira):
    """Come una spira, ma lungo una curva qualsiasi (la coda): `punti` = (x, y, z, raggio); i primi `prima` stanno nella spira accanto e fanno solo ombra. Il fianco guarda il paese all'inizio, poi segue la curva senza avvitarsi."""
    def __init__(self, punti, prima, ventre, paese):
        q = np.array(punti, float); fine, r = curva([tuple(x[:3]) for x in q], list(q[:, 3]), 30); C, r = np.array(fine, float), np.array(r, float); T = np.gradient(C, axis=0); l = np.linalg.norm(T, axis=1); T /= l[:, None]; s = np.concatenate([[0], np.cumsum((l[1:] + l[:-1]) / 2)]); s0 = s[np.linalg.norm(C - q[prima, :3], axis=1).argmin()]; self.s = s - s0; self.lungo = float(self.s[-1])
        b = V(*paese); B = []
        for i in range(len(C)):
            b = b - T[i] * (b @ T[i]); b /= np.linalg.norm(b)
            if abs(T[i][1]) < 0.45:                                                                        # dove corre in piano torna dritta, piano piano
                o = np.cross(T[i], V(0, 1, 0)); o *= np.sign(o @ b); b = b * 0.94 + o / np.linalg.norm(o) * 0.06; b /= np.linalg.norm(b)
            B.append(b)
        self.C, self.T, self.B = C, T, np.array(B); N = np.cross(T, self.B); self.N = N * np.sign(N[0][1]); self.u = self.s / self.lungo; self.dati = np.stack([r, r * 1.023, r * 1.045, 0 * r + np.radians(ventre[0]), 0 * r + np.radians(ventre[1])], 1)


A_CODA = 0.42                                                                              # l'angolo a cui sta l'origine della coda


def _nel_giro(am, x, z):
    """Dal villaggio (x, z) ai metri di una forma posata sul giro all'angolo `am`."""
    x, z = np.asarray(x, float) - R0 * np.sin(am), np.asarray(z, float) - R0 * np.cos(am); c, s = np.cos(am), np.sin(am); return x * c - z * s, x * s + z * c


SERPE = [(0.70, 40.0, 2.00, 2.20), (0.6136, 40.0, 2.00, 2.20), (0.545, 39.95, 1.80, 2.02), (0.475, 39.70, 1.50, 1.72), (0.410, 39.45, 1.18, 1.38), (0.348, 39.80, 0.92, 1.07)]          # lungo il giro: angolo, raggio, quota, grossezza
GIROTTOLO = [(11.75, 39.80, 0.70, 0.82), (10.15, 40.45, 0.57, 0.68), (8.60, 39.60, 0.50, 0.60), (8.42, 38.10, 0.46, 0.55), (9.65, 37.25, 0.44, 0.51), (11.00, 37.85, 0.48, 0.47), (11.15, 38.95, 0.78, 0.44), (10.35, 39.40, 1.30, 0.405), (9.75, 38.95, 2.00, 0.37), (9.95, 38.50, 2.80, 0.335), (9.65, 38.60, 3.60, 0.29), (9.05, 38.80, 4.25, 0.23)]        # poi si avvolge su sé stessa, e in mezzo si alza


def _serpe():
    P = [(*_nel_giro(A_CODA, r * np.sin(a), r * np.cos(a)), y, w) for a, r, y, w in SERPE] + [(*_nel_giro(A_CODA, x, z), y, w) for x, z, y, w in GIROTTOLO]; return Serpe([(x, y, z, w) for x, z, y, w in P], 1, (88.0, 186.0), (0, 0, -1))


def coda():
    """La coda: si assottiglia, fa una S, si avvolge su sé stessa accanto alla porta e in mezzo al girotondo si alza, col ciuffo di alghe di pietra aperto come una fiamma, quasi sotto il naso."""
    M = Mucchio(); S = _serpe(); altro = corpo(M, S, None, 41, spine_alte=lambda u: 1.05 + 0.5 * u, snella=0.55); piede(M, S, 41, 6, 4, lambda s: s > 11.5); x, _, _ = S.C[-1], 0, 0; T = S.T[-1]; via = V(*_nel_giro(A_CODA, *(np.array([-1.0, 0.06]) * 1.0 + np.array([R0 * np.sin(A_CODA), R0 * np.cos(A_CODA)]))))
    d0 = V(via[0], 0, via[1]); d0 /= np.linalg.norm(d0); lato = np.cross(V(0, 1, 0), d0)                                      # verso la porta, e di traverso
    # il ciuffo: ciocche lunghe che partono dalla punta e si aprono a ventaglio, piegate verso il naso
    rng = np.random.default_rng(4141)
    for fila, (quante, apre, lungo, largo, giu) in enumerate(((5, 1.05, 2.30, 0.27, 0.00), (6, 1.55, 1.95, 0.25, 0.35), (7, 2.05, 1.50, 0.21, 0.72))):
        for k in range(quante):
            g = 2 * np.pi * (k + 0.5 * (fila % 2)) / quante + rng.uniform(-0.15, 0.15); d = d0 * np.cos(g) + lato * np.sin(g); su = V(0, 1, 0) * 1.0 + d0 * 0.42; su /= np.linalg.norm(su); l = lungo * rng.uniform(0.86, 1.14) * (1.0 + 0.16 * np.cos(g)); P = np.array(strada(x - T * giu * 0.9 + d * 0.06, su, d + V(0, -0.10 * fila, 0), l, (18 * apre, 30 * apre, 20 * apre, 12 * apre, 40 * apre, 78 * apre), 10, np.cross(su, d), rng.uniform(-0.14, 0.14), rng.uniform(0, 6)))
            M += ciocca([tuple(q) for q in P], largo * rng.uniform(0.9, 1.12), 0.095, 400 + 20 * fila + k, 18, 10, dritto=d, torce=rng.uniform(-30, 30))
    M.conta("ciuffo"); c = V(*_nel_giro(A_CODA, 13.35, 36.55))
    for k, (dx, dz, r) in enumerate(((0, 0, 0.52), (0.85, -0.15, 0.36), (-0.80, 0.28, 0.40), (0.30, 0.62, 0.30))):                 # dove la coda è sottile, i sassi a cui era legata una barca
        M += sasso(r, 480 + k, 0.35, 0.8).posa((c[0] + dx, -0.08, c[1] + dz), (0, 70 * k, 0))
    M += [bitta(0.66, 0.15, 5).posa((c[0] - 0.15, 0.30, c[1] - 0.02), (4, 0, -5)), rotolo(0.32, 3).posa((c[0] + 0.85, 0.19, c[1] - 0.18), (6, 0, 4)), felce(481, 0.5).posa((c[0] - 1.25, 0.0, c[1] + 0.15)), felce(482, 0.42).posa((c[0] + 1.35, 0.0, c[1] + 0.2))]; M.conta("ormeggio")
    annota("legata", "drago_coda", tuple(S.punto(np.array(S.lungo - 0.55), np.array(np.pi / 2))[0])); return M.finisci(0.09, altro=unisci(altro), parla="coda")


# ------------------------------------------------------------------ quello che gli hanno costruito addosso
def garitta():
    """La garitta: mezza barca messa in piedi sul dorso, a prua in su; dentro una panca, fuori la lanterna da nebbia su un'asta. L'origine è sul filo della schiena, x lungo il drago, il davanti (la bocca della barca) verso +z."""
    M = Mucchio(); S = Spira(0.05, -0.05, *[(lambda v: (lambda u: v + 0 * u))(FISSO[k]) for k in ("alto", "largo", "su", "giu")]); giu = lambda x, z: float(S.punto(np.array(S.lungo / 2), np.arctan2(-z / 2.2, np.sqrt(max(0.0, 1 - (z / 2.2) ** 2))))[0][1]) - 4.25; storta = (3.5, 0, -5.0)
    for k, x in enumerate((-0.62, 0.62)):                                                            # due travi di traverso, e quattro gambe che scendono sulla schiena
        M += tronco([(x, 0.30, -0.95), (x + 0.02, 0.32, 0.0), (x, 0.30, 0.98)], [0.075, 0.080, 0.070], 510 + k, 7, 0.4)
        for z in (-0.80, 0.82):
            M += tronco([(x, 0.36, z), (x * 1.12, giu(x, z * 1.14) - 0.12, z * 1.14)], [0.058, 0.066], 514 + k * 2 + int(z > 0), 6, 0.4, capi=("taglio", "niente"))
    for k in range(6):
        M += asse((0.80, 0.020, 0.150), 520 + k, a=0.25 + 0.1 * (k % 3)).posa((0.02 * (-1) ** k, 0.40, -0.83 + 0.33 * k), (0, 1.2 * (-1) ** k, 0))
    b = scafo(5.7, 1.42, 0.74, 530, 5, 12, -0.06, (0.0, 0.25), 0.34, 4, 0, dipinta=(0.05, 0.85)).posa((0, 0, 0), np.array([[-1.0, 0, 0], [0, 0, 1.0], [0, 1.0, 0]])).posa((0, 0.55, -0.72)); M += b.posa((0, 0, 0), storta); M.conta("barca")
    M += asse((0.50, 0.020, 0.15), 540, a=0.3).posa((0, 0.86, -0.42), (0, 0, -3)); M += telo(np.array([[(x, 0.90 + 0.012 * np.sin(x * 9 + z * 11) - 0.30 * max(0.0, z + 0.32) * 1.6, -0.52 + 0.24 * i + 0.0 * z) for x in np.linspace(-0.30, 0.34, 6)] for i, z in enumerate(np.linspace(-0.52, -0.22, 3))]), 541, a=0.25)          # la panca e la coperta
    # l'asta con la lanterna, che pende dalla parte della strada
    q = [(0.78, 0.36, 0.72), (0.84, 1.40, 0.80), (0.80, 2.30, 1.00), (0.66, 2.62, 1.42)]; M += tronco(q, [0.045, 0.040, 0.032, 0.022], 550, 6, 0.3); M += perla_appesa(q[-1], 0.165, 0.26, 551, M, 1.25, 5.0); M.lume((0, 1.5, 0.1), 2.6, 0.55, 0.15); annota("lumi", "drago_garitta", (0.66, 2.20, 1.42))
    M += campanella_muta((-0.05, 2.35, -0.02), 0.22, 552)
    # il parapetto di gomena, e la scala di corda che scende dalla parte del paese
    for x in (-0.76, 0.76):
        M += tronco([(x, 0.40, -0.92), (x * 1.03, 1.22, -0.98)], [0.040, 0.034], 555 + int(x > 0), 6, 0.4)
    M += corda([(-0.77, 1.16, -0.97), (0, 1.02, -1.02), (0.77, 1.16, -0.97)], 0.018, 556, 5, 0.2); s0 = S.lungo / 2; th = np.linspace(np.radians(24), np.radians(118), 15)
    for x in (-0.20, 0.20):
        P, _ = S.punto(s0 - x + 0 * th, th, 0 * th + 0.19); P = P - V(0, 4.25, 0); P = np.vstack([[(x, 0.42, -0.90)], P * V(0, 1, 1) + V(x, 0, 0)]); M += corda([tuple(v) for v in P], 0.017, 560 + int(x > 0), 5, 0.22)
    for k in range(1, 15, 1):
        P, _ = S.punto(np.array(s0), np.array(th[k]), 0.19); M += tronco([(-0.25, P[1] - 4.25, P[2]), (0.25, P[1] - 4.25 + 0.012 * (-1) ** k, P[2])], [0.018, 0.018], 570 + k, 5, 0.5, 0.03)
    M.conta("scala"); altro = pelle_sotto(S, -1.0, S.lungo + 1.0)[0].posa((0, -4.25, 0)); return M.finisci(0.06, terra=False, altro=altro, parla="garitta")


def _palmo(triangoli=2600):
    """La zampa del drago che esce da terra col palmo in su, e i cinque artigli: tiene una perla di 22 centimetri a un metro e ventidue da terra. (Le lanterne; e, quattro volte più grande, la cima del faro.)"""
    R = 0.225; o = V(0.0, 1.22, 0.02); dita = []
    for k, (g, alto_) in enumerate(((20, 1.0), (92, 1.04), (165, 0.97), (238, 1.02), (308, 0.92))):
        a = np.radians(g); d = V(np.sin(a), 0, np.cos(a)); dita.append([tuple(V(0, 0.78, 0) + d * 0.10), tuple(V(0, 0.88, 0) + d * 0.25), tuple(V(0, 1.02, 0) + d * 0.335), tuple(V(0, 1.20 * alto_, 0) + d * 0.325)])
    polso = Tubo([(0.03, -0.1, -0.02), (0.02, 0.30, 0.0), (-0.01, 0.62, 0.01), (0.0, 0.84, 0.02)], [0.185, 0.150, 0.135, 0.17], 4)
    def f(p):
        d = fondi(catena(p, [(0.03, -0.1, -0.02), (0.02, 0.30, 0.0), (-0.01, 0.62, 0.01)], [0.190, 0.150, 0.130], 0.05), ellissoide(p, (0, 0.80, 0.02), (0.205, 0.115, 0.205)), 0.07)
        for q in dita:
            d = fondi(d, fondi(catena(p, *curva(q, [0.066, 0.068, 0.060, 0.046], 4), 0.01), np.linalg.norm(p - V(*q[1]), axis=1) - 0.076, 0.03), 0.030); d = fondi(d, np.linalg.norm(p - V(*q[2]), axis=1) - 0.069, 0.02)
        g = np.arctan2(p[:, 0], p[:, 2]); return togli(d, np.linalg.norm(p - o, axis=1) - R * 1.01, 0.012) - 0.006 * np.cos(p[:, 1] * 46.0) * sm(0.70, 0.55, p[:, 1]) * sm(-0.3, 0.5, np.cos(g))
    q = scolpito(lambda p: (f(p), {"m": GIADA, "a": 0.9 * sm(0.74, 0.55, p[:, 1]) + 0.35}), (-0.48, -0.12, -0.48), (0.48, 1.36, 0.48), 0.018, triangoli, luce=(0.02, 0.06, 0.16), seme=5); dd, s, an, r = polso.misura(q.p); q.uv = np.stack([an * 8 / (2 * np.pi * 8.5) * 1.0, PELLE - 2 + s], 1); es = [q]
    for k, d in enumerate(dita):
        c = V(*d[3]); via = V(c[0], 0, c[2]); via /= np.linalg.norm(via); es.append(corno([tuple(c - V(0, 0.05, 0)), tuple(c + V(0, 0.10, 0) - via * 0.015), tuple(c + V(0, 0.22, 0) - via * 0.085), tuple(c + V(0, 0.29, 0) - via * 0.19)], [0.043, 0.040, 0.026, 0.004], 600 + k, 9, 7, 0.0, 0.0))
    return es, R, o


def lanterna():
    """Le lanterne: una zampa del drago che esce dal selciato, il palmo in su, e tiene una perla."""
    M = Mucchio(); es, R, o = _palmo(); M += es
    M += sfera(R, 13, 20, s=0.31).posa(o)
    for k in range(3):                                                                             # la spuma attorno al polso, e i sassi smossi da dove è uscita
        g = np.radians(50 + 120 * k); d = V(np.sin(g), 0, np.cos(g)); M += ciocca(strada(tuple(d * 0.13 + V(0, 0.42 - 0.06 * k, 0)), (d[0] * 0.55, -0.75, d[2] * 0.55), (d[0], 0.5, d[2]), 0.44, (-6, 0, 20, 70, 130), 8), 0.075, 0.036, 610 + k, 10, 8, dritto=tuple(d))
    rng = np.random.default_rng(62)
    for k in range(9):
        g = 2 * np.pi * (k + rng.uniform(-0.25, 0.25)) / 9; r = rng.uniform(0.25, 0.36); M += sasso(rng.uniform(0.075, 0.13), 620 + k, rng.uniform(0.1, 0.8), 0.75).posa((r * np.sin(g), rng.uniform(-0.02, 0.01), r * np.cos(g)), (rng.uniform(-25, 25), rng.uniform(0, 360), rng.uniform(-25, 25)))
    M += [cuscino(0.15, 0.05, 63).posa((0.22, 0.0, 0.26)), felce(64, 0.26, 5).posa((-0.27, 0.0, -0.18))]; M.lume(o, 4.0, 1.3, 0.2); return M.finisci(0.035, parla="lanterna")


CORDA_DA, CORDA_A = V(-12.39, 5.10, 35.44), V(9.62, 3.86, 38.62)                                    # nel villaggio: il corno di dentro e il gambo della coda


def corda_lumi():
    """La corda di perle fra il corno e la coda: è lei che fa la porta. Fra una perla e l'altra le campanelle fasciate."""
    M = Mucchio(); m = (CORDA_DA + CORDA_A) / 2; t = np.linspace(0, 1, 33); f = lambda t: (CORDA_DA - m)[None] * (1 - t)[:, None] + (CORDA_A - m)[None] * t[:, None] - V(0, 1, 0)[None] * (1.05 * 4 * t * (1 - t))[:, None]; M += corda([tuple(q) for q in f(t)], 0.024, 700, 6, 0.4, a=0.25)
    for e, (k, r) in enumerate(((0, 0.13), (1, 0.10))):                                               # i nodi ai capi: tre giri attorno al corno e attorno alla coda
        c = (CORDA_DA if k == 0 else CORDA_A) - m; g = np.linspace(0, 6 * np.pi, 40); rr = 0.135 if k == 0 else 0.31; ax = V(0.34, 0.75, -0.55) if k == 0 else V(-0.30, 0.95, 0.05); ax /= np.linalg.norm(ax); x = np.cross(ax, V(0, 0, 1)); x /= np.linalg.norm(x); y = np.cross(ax, x); M += tronco((c + np.outer(np.cos(g) * rr, x) + np.outer(np.sin(g) * rr, y) + np.outer((g / g[-1] - 0.5) * 0.17, ax)).tolist(), [0.025] * 40, 702 + e, 5, 0.12, 0.0, ("niente", "niente"), 0.0, PAGLIA, tondo=True).copia(a=0.25)
    for k, u in enumerate(np.linspace(0.075, 0.925, 9)):
        q = f(np.array([u]))[0]; M += perla_appesa(q, (0.200, 0.150, 0.175)[k % 3], (0.24, 0.42, 0.32)[k % 3], 710 + k, M, 0.9, 3.0)
        if k < 8:
            M += campanella_muta(f(np.array([u + 0.053]))[0], 0.15 + 0.06 * (k % 2), 730 + k)
    M.conta("corda"); return M.finisci(0.07, terra=False, parla="corda")


def palpebra():
    """La palpebra di sopra, nei metri dell'occhio: chi la mette la gira sull'asse x (script/drago_dorme.gd)."""
    M = Mucchio(); M += _palpebra(12, 21); return M.finisci(0.03, terra=False, togli=False, parla="palpebra")


def occhio():
    """L'occhio: sta dietro la palpebra e si vede solo quando si alza. La venatura dice dov'è l'iride (raggi d'occhio, col mezzo a (0, 22)); la muove lo shader."""
    M = Mucchio(); n = 9 if not borgo.leggera() else 5; t = np.linspace(-1, 1, 2 * n - 1); g = np.linspace(-1.15, 1.15, n); T, G = np.meshgrid(t, g, indexing="ij"); q = np.sqrt(np.clip(1 - (T * 0.97) ** 2, 0, 1)); P = np.stack([T * 0.478, 0.362 * q * np.sin(G), 0.362 * q * np.cos(G)], -1); M += borgo._griglia(P, np.stack([P[..., 0] / 0.36, 22.0 + P[..., 1] / 0.36], -1), m=PERLA, a=0.0, s=0.5).orienta(lambda m: m); return M.finisci(0.04, terra=False, togli=False, parla="occhio")


# ------------------------------------------------------------------ le case: barche tirate a riva, e il tetto è un'onda
def _passa(P, n=90):
    """Una curva dolce per i punti (z, y), in n passi lunghi uguali."""
    q = np.array(curva([(a, b, 0.0) for a, b in P], [0.0] * len(P), 14)[0], float)[:, :2]; l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); t = np.linspace(0, l[-1], n); return np.stack([np.interp(t, l, q[:, i]) for i in (0, 1)], 1)


# le due sezioni fra cui passa il tetto (z in mezze profondità, y fra la gronda di dietro e la cresta): dove l'onda si frange, e dove scende come una gronda qualsiasi
FRANGE = _passa([(-1.25, 0.00), (-0.92, 0.15), (-0.50, 0.39), (-0.08, 0.66), (0.34, 0.90), (0.76, 1.02), (1.13, 0.98), (1.40, 0.80), (1.47, 0.55), (1.36, 0.33), (1.14, 0.22), (0.94, 0.26), (0.87, 0.39)])
SCENDE = _passa([(-1.25, 0.00), (-0.92, 0.16), (-0.52, 0.39), (-0.16, 0.60), (0.12, 0.73), (0.40, 0.72), (0.70, 0.56), (0.96, 0.38), (1.20, 0.25), (1.38, 0.20), (1.46, 0.23)])


class Onda:
    """Il tetto: un'onda che sale da dietro, s'inarca sopra la facciata e si frange. u = x (metri, da -L a L), v da 0 (la gronda di dietro) a 1 (il labbro). `rompe(u)`: da 0 (scende come una gronda)
    a 1 (si arriccia); `alza(u)`: quanto è più alta lì la cresta."""
    def __init__(self, L, fondo, y0, y1, rompe, alza=lambda u: 0 * u, spesso=0.15):
        self.L, self.fondo, self.y0, self.y1, self.rompe, self.alza, self.spesso = L, fondo, y0, y1, rompe, alza, spesso; self.lungo = float(np.linalg.norm(np.diff(FRANGE * V(fondo, y1 - y0, 0)[:2], axis=0), axis=1).sum())

    def _nudo(self, u, v):
        u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float)); n = len(FRANGE) - 1; j = np.clip(v, 0, 1) * n; i = np.minimum(j.astype(int), n - 1); h = (j - i)[..., None]; q = self.rompe(u)[..., None]
        a, b = SCENDE[i] * (1 - h) + SCENDE[i + 1] * h, FRANGE[i] * (1 - h) + FRANGE[i + 1] * h; p = a * (1 - q) + b * q; oltre = np.where(v > 1, v - 1, np.where(v < 0, v, 0))[..., None]
        p = p + oltre * n * np.where(oltre > 0, (FRANGE[-1] - FRANGE[-2]) * q + (SCENDE[-1] - SCENDE[-2]) * (1 - q), FRANGE[1] - FRANGE[0]); return np.stack([u, self.y0 + p[..., 1] * (self.y1 - self.y0) + self.alza(u) * sm(0.05, 0.62, v), p[..., 0] * self.fondo], -1)

    def norma(self, u, v):
        e = 0.012; u, v = np.asarray(u, float), np.asarray(v, float); n = np.cross(self._nudo(u, v + e) - self._nudo(u, v - e), self._nudo(u + 0.05, v) - self._nudo(u - 0.05, v)); return n / np.maximum(np.linalg.norm(n, axis=-1), 1e-9)[..., None]

    def __call__(self, u, v, su=0.0):
        su = np.asarray(su, float); p = self._nudo(u, v); return p + self.norma(np.broadcast_to(np.asarray(u, float), p.shape[:-1]), np.broadcast_to(np.asarray(v, float), p.shape[:-1])) * (su[..., None] if su.ndim else su)

    def sotto(self, x, z):
        """La quota del rovescio del tetto sopra un punto della pianta (la parte che sale: non il ricciolo)."""
        x, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(z, float)); vv = np.linspace(0, 1, 91); esce = np.zeros(x.shape)
        for k in np.ndindex(x.shape):
            p = self._nudo(np.full(91, x[k]), vv); f = int(p[:, 2].argmax()) + 1; esce[k] = np.interp(z[k], p[:f, 2], p[:f, 1])
        return esce - self.spesso


def tegola(seme=0, spessa=0.034, cupola=0.030, a=0.5, rotta=0.0):
    """Una tegola a scaglia: x di traverso da -1 a 1, z da 0 (sotto quella di sopra) a 1 (la punta), y in metri."""
    rng = np.random.default_rng(seme + 1371); s = rng.random(); o = np.array([(-0.94, 0.05), (-1.0, 0.50), (-0.72, 0.82), (0.0, 1.0), (0.72, 0.82), (1.0, 0.50), (0.94, 0.05)])
    if borgo.leggera():
        return Pezzo(np.stack([o[:, 0], np.zeros(7) + 0.012, o[:, 1]], 1), [(0, 1, 6), (1, 5, 6), (1, 2, 5), (2, 4, 5), (2, 3, 4)], o, m=COCCIO, a=a, b=0.25, s=s).orienta(V(0, 1, 0))
    if rotta: o[:, 1] = np.minimum(o[:, 1], 1 - rotta + 0.3 * rotta * o[:, 0])
    c = np.array([(0, 0.05), (0, 0.60)]); q = np.vstack([o, o, o, c]); y = np.concatenate([np.full(7, -spessa), np.zeros(14), [cupola * 0.7, cupola]]); i = np.arange(6); uv = q.copy(); uv[:14, 0] = 3.0
    f = np.concatenate([np.stack([i, i + 1, i + 8], 1), np.stack([i, i + 8, i + 7], 1), np.stack([i + 14, i + 15, np.where(i < 1, 21, np.where(i > 4, 21, 22))], 1), [(15, 22, 21), (19, 21, 22)]])
    return Pezzo(np.stack([q[:, 0], y, q[:, 1]], 1), f, uv, m=COCCIO, a=a, b=np.concatenate([np.full(7, 0.4), np.full(14, 0.75), [0.0, 0.05]]), s=s, g=np.concatenate([np.ones(14, int), np.zeros(9, int)])).orienta(lambda m: np.stack([m[:, 0] * 0.6, 0.30 + 0 * m[:, 0], (m[:, 2] - 0.45) * 0.6], 1))


def _su_tetto(T, pezzo, u0, v0, w, dv, base=0.012, alza=0.050):
    e = lambda p: T(np.clip(u0 + p[:, 0] * w / 2, -T.L, T.L), v0 + p[:, 2] * dv, base + alza * p[:, 2] + p[:, 1]); return pezzo.piega(e)                       # (in fondo al tetto le taglia il listello di testa)


def copri(M, T, seme, largo=0.56, passo=0.47, da=0.0, a_=1.0, smalto=lambda u, v: 0.10 + 0.34 * np.abs(v - 0.55) / 0.55 + 0.75 * sm(0.80, 1.0, v), salta=lambda u, v: False, orlo=0.0):
    """Le tegole di un'onda, a file sfalsate, con la punta verso il labbro: come le scaglie del drago."""
    if borgo.leggera():
        largo, passo = largo * 2.1, passo * 2.1
    rng = np.random.default_rng(seme); nv = max(2, int(round(T.lungo * (a_ - da) / passo))); dv = (a_ - da) / nv; nu = max(3, int(round(2 * T.L / largo))); w = 2 * T.L / nu
    for i in range(nv):
        for j in range(nu + (i % 2)):
            u0 = -T.L + (j + (0.5 if i % 2 == 0 else 0.0)) * w; u0 = np.clip(u0, -T.L + w * 0.30, T.L - w * 0.30); v0 = da + i * dv
            if salta(u0, v0 + dv * 0.6): continue
            l = 1.72 if i < nv - 1 else 1.05; M += _su_tetto(T, tegola(seme * 997 + i * 60 + j, a=float(np.clip(smalto(u0, v0 + dv * 0.5) + rng.uniform(-0.05, 0.05), 0, 1)), rotta=rng.uniform(0.15, 0.4) if rng.random() < 0.02 else 0.0), u0, v0, w * rng.uniform(1.05, 1.12), dv * l * rng.uniform(0.95, 1.05), 0.012, 0.050 * rng.uniform(0.7, 1.4))


def ventre_onda(M, T, seme, righe=0.36):
    """Il rovescio del tetto: l'incavo dell'onda, di gesso, a strisce chiare e fonde che seguono la curva. E il taglio ai due fianchi."""
    nu, nv = (int(2 * T.L / (righe / 2)) + 1, 26) if not borgo.leggera() else (9, 9); u, v = np.meshgrid(np.linspace(-T.L, T.L, nu), np.linspace(0, 1, nv), indexing="ij"); P = T(u, v, -T.spesso); striscia = 0.5 + 0.5 * np.sin(u / righe * 2 * np.pi * 0.5 + 1.1 * np.sin(v * 5.0 + u * 0.8)) if not borgo.leggera() else 0.5 + 0 * u
    M += borgo._griglia(P, np.stack([u * 1.0, v * T.lungo], -1), m=GESSO, a=np.clip(0.18 + 0.80 * striscia, 0, 1), b=0.0, s=0.37).orienta((lambda N_: (lambda m: -N_[np.linalg.norm(P.reshape(-1, 3)[None] - m[:, None], axis=2).argmin(1)]))(T.norma(u, v).reshape(-1, 3)) if nu * nv < 3000 else None)
    for lato in (-1, 1):
        w = np.linspace(0, 1, nv); a, b = T(lato * T.L + 0 * w, w, 0.03), T(lato * T.L + 0 * w, w, -T.spesso - 0.06); f = np.stack([a, b], 1); M += borgo._griglia(f, np.stack([np.repeat(np.array([[0, 0.24]]), nv, 0), np.repeat((w * T.lungo)[:, None], 2, 1)], -1), m=GESSO, a=0.08, b=0.6, s=0.71).orienta(V(lato, 0, 0))
        M += listello([tuple(q) for q in T(lato * (T.L + 0.035) + 0 * w[::2], w[::2], -0.045)], 0.08, 0.31, (0, 1, 0.01), GESSO, 0.05, seme + lato, 2, b=0.7)


# un ricciolo d'onda, alto uno: parte basso da dietro, sale, gira e si chiude a chiocciola (x per il lungo del tetto, y verso il colmo)
RICCIOLO = [(-1.02, 0.02, 0.055), (-0.62, 0.05, 0.105), (-0.18, 0.20, 0.150), (0.20, 0.50, 0.160), (0.24, 0.86, 0.145), (-0.04, 1.06, 0.125), (-0.34, 0.92, 0.105), (-0.38, 0.62, 0.090), (-0.16, 0.46, 0.078), (0.02, 0.62, 0.066), (-0.07, 0.77, 0.050)]


def ricciolo(T, u0, v0, h, senso, seme, su=0.05, m=None):
    """Un ricciolo di gesso in rilievo, steso sulle tegole."""
    q = np.array(RICCIOLO if not borgo.leggera() else RICCIOLO[1:8:2] + RICCIOLO[8:9]); C, T_, s, _, R = _strada([(x * h * senso, y * h, 0.0) for x, y, _ in q], 22 if not borgo.leggera() else 6, 1.0, list(q[:, 2] * h)); P = T(np.clip(u0 + C[:, 0], -T.L - 0.04, T.L + 0.04), v0 - C[:, 1] / T.lungo, su + 0.35 * R)
    return tronco(P.tolist(), R.tolist(), seme, 6 if not borgo.leggera() else 4, 0.19 * h, 0.0, ("niente", "punta"), 0.0, GESSO, schiaccia=0.85, tondo=True).copia(a=0.0)


def spuma(M, T, seme, senso=-1, spruzzi=(), grandi=1.0):
    """La cresta: lungo il labbro un orlo gonfio e un fregio di riccioli di gesso, grandi dove l'onda si frange e piccoli dove scende tranquilla. `spruzzi`: (u, v, quanto è alta, da che parte gira) dove la spuma si
    stacca dal colmo e si alza in tre volute, girate da quella parte: chiudono il tetto come le code di drago sui tetti di una volta."""
    rng = np.random.default_rng(seme + 1471); piena = not borgo.leggera(); u = np.linspace(-T.L, T.L, 25 if piena else 8); orlo = T(u, 0 * u + 1.0, -0.05); r = (0.085 + 0.045 * T.rompe(u)) * (1 + 0.24 * np.sin(u * 5.1 + seme)); g = np.arange(7) * 2 * np.pi / 6 if piena else np.arange(5) * 2 * np.pi / 4
    N = T.norma(u, 0 * u + 1.0); B = np.cross(N, V(1, 0, 0)[None]); P = orlo[:, None] + r[:, None, None] * (np.cos(g)[None, :, None] * N[:, None] + np.sin(g)[None, :, None] * B[:, None]); M += borgo._griglia(P, np.stack([np.repeat((g * 0.12)[None], len(u), 0), np.repeat(u[:, None], len(g), 1)], -1), m=GESSO, a=0.0, b=0.25, s=0.55).orienta(lambda m: m - orlo[np.linalg.norm(orlo[None] - m[:, None], axis=2).argmin(1)])
    misura = lambda u: grandi * (0.36 + 0.50 * float(T.rompe(np.array(u)))); u0, k = -T.L + 0.30, 0
    while u0 < T.L - 0.20:
        h = misura(u0) * (1.0 + 0.10 * (-1) ** k); q = float(T.rompe(np.array(u0))); M += ricciolo(T, u0, 0.985 - 0.120 * q, h, senso, seme * 10 + k); u0 += h * 1.12; k += 1
    for i, (u0, v0, quanto, da_che_parte) in enumerate(spruzzi):                                       # tre volute dalla stessa radice, la grande in mezzo: la spuma che si alza dal colmo e gira
        for k, (dz, dx, h, giri) in enumerate(((0.0, 0.0, 1.0, 1.0), (0.42, -0.42, 0.66, 0.92), (-0.40, -0.62, 0.52, 0.96)) if piena else ((0.0, 0.0, 1.0, 1.0),)):
            h = h * quanto; s = da_che_parte
            if s:                                                                                      # …di traverso, lungo il colmo (le case, che si guardano di faccia)
                u1 = float(np.clip(u0 + dx * quanto * s, -T.L + 0.1, T.L - 0.1)); o = T(u1, v0 + dz * 0.10, -0.10); parte, dietro, fuori, dritto = tuple(o - V(s * 0.95 * h, 0.16 * h, 0)), (s, 0.10, 0.16 * dz), (0, 1, 0.10), (0, 1, 0)
            else:                                                                                      # …nel verso in cui si frange l'onda (la pagoda, che si guarda di fianco)
                u1 = float(np.clip(u0 + dz * 1.05 * quanto, -T.L + 0.12, T.L - 0.12)); o = T(u1, v0 + dx * 0.10, -0.10); parte, dietro, fuori, dritto = tuple(o - V(0, 0.16 * h, 0.95 * h)), (0.10 * dz, 0.10, 1), (0, 1, 0), (0, 1, 0)
            x = ciocca(strada(parte, dietro, fuori, 3.55 * h, tuple(giri * q for q in (6, 16, 34, 62, 108, 176, 268, 372)), 22), 0.27 * h, 0.185 * h, seme * 100 + 10 * i + k, 20, 8, dritto=dritto, dove=0.30)
            if len(x.f): M += x.copia(m=GESSO, a=np.clip(0.62 - 0.9 * x.b, 0, 1), uv=np.stack([x.uv[:, 0] * 0.12, x.uv[:, 1] - CORNO], 1))


def fasciame(M, G, sotto, y0, y1, seme, alto=0.255, svasa=lambda y: 0.0 * y, a=(0.05, 0.45), salta=lambda x, y, z: False, grigio=0.35, m=TAVOLA, riga=None, fermate=()):
    """Le pareti: tavole lunghe, una sopra l'altra come in una barca, che girano attorno alla casa; in alto le taglia il tetto (`sotto(x, z)`). `fermate`: a che metro del giro
    i corsi si interrompono (gli stipiti di un varco: quello che ci sta in mezzo lo toglie `salta`)."""
    rng = np.random.default_rng(seme + 1571); alto = alto if not borgo.leggera() else alto * 2.9; passo = 0.5 if not borgo.leggera() else 1.6; S = []
    for i in range(len(G.capi) - 1):
        tratto_ = G.capi[i + 1] - G.capi[i]; q = max(1, int(np.ceil(tratto_ / (passo if i % 2 == 0 else passo * 0.8)))); S += list(G.capi[i] + tratto_ * np.arange(q) / q)
    S = np.unique(np.concatenate([S, [G.L], fermate])); ferme = np.searchsorted(S, fermate); x, z, nx, nz = G(np.minimum(S, G.L - 1e-6)); tetto_ = sotto(x, z); righe = int(np.ceil((y1 - y0) / alto))
    for k in range(righe):
        ya = y0 + k * alto; yb = ya + alto; vivo = tetto_ > ya + 0.03; j = 0
        while j < len(S) - 1:
            lungo = int(rng.integers(4, 9)); fino = min([min(j + lungo, len(S) - 1)] + [int(e) for e in ferme if e > j]); idx = np.arange(j, fino + 1); j = idx[-1]; idx = idx[vivo[idx] | np.roll(vivo, 1)[idx] | np.roll(vivo, -1)[idx]]
            if len(idx) < 2 or not vivo[idx].any() or salta(x[idx].mean(), (ya + yb) / 2, z[idx].mean()): continue
            verso_q = lambda m, idx=idx: (lambda q: np.stack([nx[idx][q], np.full(len(q), -0.2), nz[idx][q]], 1))(np.hypot(x[idx][None] - m[:, None, 0], z[idx][None] - m[:, None, 2]).argmin(1)); w = rng.random(); tinta_ = rng.uniform(*a) if riga is None else float(np.clip(riga(k) + rng.uniform(-0.08, 0.08), 0, 1)); caso = w * (1 - grigio) + grigio * 0.9
            for y_, f_, b_ in (((-0.025, 0.004), (0.036, 0.006), (0.80, 0.22)), ((-0.025, -0.025), (-0.012, 0.036), (0.2, 0.75))) if not borgo.leggera() else (((-0.025, 0.004), (0.036, 0.004), (0.3, 0.2)),):          # la faccia, e il taglio di sotto
                y = np.stack([0 * idx + ya + y_[0], 0 * idx + yb + y_[1] if y_[0] != y_[1] else 0 * idx + ya + y_[1]], 1); y = np.minimum(y, np.maximum(tetto_[idx][:, None], ya - 0.03)); f = np.array(f_)[None] + svasa(y); P = np.stack([x[idx][:, None] + nx[idx][:, None] * f, y, z[idx][:, None] + nz[idx][:, None] * f], -1)
                M += borgo._griglia(P, np.stack([y - ya + w * 9 + (0.3 if y_[0] == y_[1] else 0.0), np.repeat((S[idx] - S[idx[0]])[:, None], 2, 1) + w * 31], -1), m=m, a=tinta_, b=np.repeat(np.array(b_)[None], len(idx), 0), s=caso, g=int(y_[0] == y_[1])).orienta(verso_q if y_[0] != y_[1] else V(0, -1, 0))


def molo(M, G, seme, alto=0.46, sale=0.10):
    """Lo zoccolo: conci di pietra come un molo, bagnati in basso."""
    rng = np.random.default_rng(seme + 1671)
    for r in range(2 if not borgo.leggera() else 1):
        h = alto / 2 if not borgo.leggera() else alto; ya = r * h; n = int(G.L / (0.95 if not borgo.leggera() else 2.4)); s0 = rng.uniform(0, 1)
        for k in range(n):
            a, b = (k + s0 + 0.5 * r) * G.L / n + 0.012, (k + s0 + 0.5 * r + 1) * G.L / n - 0.012; S = np.linspace(a, b, 4 if not borgo.leggera() else 3); x, z, nx, nz = G(S); f = sale + (0.05 if r == 0 else 0.0) + rng.uniform(-0.015, 0.02); prof = [(ya - 0.06 * (r == 0), 0.0), (ya + 0.03, 0.030), (ya + h * 0.5, 0.045), (ya + h - 0.035, 0.030), (ya + h, -0.015), (ya + h, -0.16)] if not borgo.leggera() else [(ya, 0.02), (ya + h, 0.0), (ya + h, -0.16)]
            fianco = np.array([0.0, 1.0, 1.0, 0.0])[: len(S)] if len(S) == 4 else np.ones(len(S)); P = np.stack([np.stack([x + nx * (f + q * (0.35 + 0.65 * fianco)), 0 * x + y, z + nz * (f + q * (0.35 + 0.65 * fianco))], -1) for y, q in prof], 1); c = rng.random(); M += borgo._griglia(P, np.stack([np.repeat((S - a)[:, None], len(prof), 1) + c * 5, np.repeat(np.array([y for y, _ in prof])[None], len(S), 0)], -1), m=PIETRA, a=rng.uniform(0.05, 0.65), b=np.repeat(np.array([0.1, 0.5, 0.2, 0.6, 0.7, 0.1] if len(prof) == 6 else [0.2, 0.6, 0.1])[None], len(S), 0), s=c).orienta(lambda m, x0=nx.mean(), z0=nz.mean(): np.stack([0 * m[:, 0] + x0, 0 * m[:, 0] + 0.8, 0 * m[:, 0] + z0], 1))


def oblo(M, c, n, r=0.42, seme=0, forza=1.0, sbarre=True, fine=True):
    """Una finestra tonda, come un oblò: il cerchio di bronzo coi bulloni, la carta dietro, una croce di legno; e la sua luce sul muro e per terra."""
    c, n = V(*c), V(*n) / np.linalg.norm(V(*n)); R = verso(n) @ ruota((90, 0, 0)); lati = 20 if not borgo.leggera() else 9; g = np.arange(lati) * 2 * np.pi / lati; rr = r * (0.99 if not borgo.leggera() else 1.12); p = np.vstack([np.stack([rr * np.sin(g), 0 * g + (0.030 if not borgo.leggera() else 0.05), rr * np.cos(g)], 1), [(0, 0.030 if not borgo.leggera() else 0.05, 0)]]); i = np.arange(lati)
    M += Pezzo(p, np.stack([i, (i + 1) % lati, np.full(lati, lati)], 1), p[:, [0, 2]] * V(1, -1, 0)[:2], m=CARTA, a=0.0 if not borgo.leggera() else r * 1.6, s=(seme * 0.618) % 1).orienta(V(0, 1, 0)).posa(c, R)
    if not borgo.leggera():
        M += tornito([(r * 1.27, -0.01), (r * 1.28, 0.045), (r * 1.20, 0.085), (r * 1.06, 0.088), (r * 0.985, 0.060), (r * 0.965, 0.015)], lati, seme, RAME, 0.62, 0.0).posa(c, R)
        for k in range(8 if fine else 0):
            q = np.pi / 8 + k * np.pi / 4; M += tornito([(0.026, 0.0), (0.024, 0.014), (0.0, 0.022)], 5, seme + k, RAME, 0.2, 0.0).posa((r * 1.135 * np.sin(q), 0.086, r * 1.135 * np.cos(q))).posa(c, R)
        if sbarre:
            for x in (-0.33, 0.33):
                h = r * np.sqrt(1 - x * x * 1.0) * 0.98; M += [listello([(x * r, 0.045, -h), (x * r, 0.045, h)], 0.030, 0.030, seme=seme, a=0.6).posa(c, R), listello([(-h, 0.050, x * r), (h, 0.050, x * r)], 0.030, 0.030, seme=seme + 1, a=0.6).posa(c, R)]
    M.lume(c + n * 0.42, 4.6, 1.00 * forza, r * 0.45)


def uscio(M, x, z, y, seme, larga=1.55, alta=2.10, teli=3, tinta=0.5):
    """La porta: due pali da ormeggio, l'architrave, due ante che scorrono con la carta in alto, e davanti una tenda corta in tre teli."""
    for sx in (-1, 1):
        M += tronco([(x + sx * (larga / 2 + 0.10), y - 0.05, z + 0.02), (x + sx * (larga / 2 + 0.09), y + alta * 0.55, z + 0.03), (x + sx * (larga / 2 + 0.11), y + alta + 0.24, z + 0.02)], [0.105, 0.095, 0.088], seme + sx, 8, 0.4, 0.05)
    M += [asse((larga / 2 + 0.34, 0.085, 0.10), seme + 3, a=0.3, m=LEGNO).posa((x, y + alta + 0.08, z + 0.03), (0, 0, 1.2)), asse((larga / 2 + 0.05, 0.03, 0.12), seme + 4, a=0.5).posa((x, y + 0.03, z + 0.05))]
    for k, sx in enumerate((-1, 1)):
        xc = x + sx * larga / 4; zz = z - 0.02 + 0.045 * k; w = larga / 2 + 0.02; h = alta - 0.06; P = np.array([(-w / 2, 0.62, 0), (w / 2, 0.62, 0), (w / 2, h - 0.05, 0), (-w / 2, h - 0.05, 0)]); M += Pezzo(P, [(0, 1, 2), (0, 2, 3)], np.stack([P[:, 0] * 0.9, 1.35 - P[:, 1]], 1) * 0.8, m=CARTA, a=0.0, s=0.3 + 0.2 * k).orienta(V(0, 0, 1)).posa((xc, y + 0.05, zz))
        M += asse((w / 2, 0.30, 0.018), seme + 10 + k, a=0.25).posa((xc, y + 0.36, zz + 0.006))
        if not borgo.leggera():
            for d in (-w / 2 + 0.03, w / 2 - 0.03): M += asse((0.030, h / 2, 0.026), seme + 14 + k, a=0.4).posa((xc + d, y + 0.05 + h / 2, zz + 0.012))
            for yy in (0.64, 1.02, 1.40, 1.76): M += listello([(-w / 2 + 0.04, yy, 0.012), (w / 2 - 0.04, yy, 0.012)], 0.022, 0.022, (0, 1, 0), seme=seme + 20 + k, a=0.4).posa((xc, y + 0.05, zz))
            M += listello([(0, 0.66, 0.012), (0, h - 0.06, 0.012)], 0.022, 0.022, (1, 0, 0), seme=seme + 22 + k, a=0.4).posa((xc, y + 0.05, zz))
    for k in range(teli):
        w = (larga - 0.10) / teli; x0 = x - larga / 2 + 0.05 + w * k; t, q = np.meshgrid(np.linspace(0, 1, 6), np.linspace(0.02, w - 0.02, 4), indexing="ij"); P = np.stack([x0 + q, y + alta - 0.02 - 0.66 * t, z + 0.13 + 0.020 * np.sin(q * 16 + k) * t + 0.03 * t], -1); M += al_vento(telo(P, seme + 30 + k, 0.008, a=tinta, b=0.0 * t), 0.12)
    M.lume((x, y + 1.25, z + 0.55), 4.6, 0.95, 0.35)


def catenella(M, da, giu, seme=0):
    """La catena della pioggia: campanelle di bronzo una dentro l'altra, dalla gronda alla giara."""
    da = V(*da); n = max(4, int(giu / 0.17)); M += corda([tuple(da), tuple(da - V(0, giu, 0))], 0.008, seme, 3, 0.6, m=RAME, a=0.4)
    for k in range(n) if not borgo.leggera() else []:
        M += tornito([(0.012, 0.0), (0.034, 0.030), (0.046, 0.085), (0.036, 0.080)], 6, seme + k, RAME, 0.35 + 0.4 * (k % 2), 0.0).posa(da - V(0, giu * (k + 0.8) / n, 0))


def giara_smalto(alta=0.8, seme=0, acqua=True):
    """Una giara smaltata color giada, per l'acqua piovana."""
    r = alta * 0.40; es = [tornito([(r * 0.58, 0), (r * 0.80, alta * 0.10), (r * 1.0, alta * 0.42), (r * 0.94, alta * 0.68), (r * 0.72, alta * 0.88), (r * 0.80, alta * 0.96), (r * 0.76, alta), (r * 0.62, alta * 0.95), (r * 0.64, alta * 0.86)], 14, seme, GIADA, 0.0, 0.02, b=[0.1, 0, 0, 0, 0.2, 0.8, 0.9, 0.4, 0])]
    if not borgo.leggera(): es[0].uv[:, 1] += 2.0
    else: es[0].uv[:, 1] = 12.0
    if acqua: es.append(tornito([(r * 0.66, alta * 0.87), (0, alta * 0.875)], 12, seme, GESSO, 1.0, 0.0))
    return unisci(es)


def _guscio_casa(M, T, seme, y=0.46, davanti=2.45, dietro=-3.18, L=4.62, porta_x=0.6, oblo_giu=(), oblo_su=(), lati=(), retro=(), svasa=0.17, tinta=0.5, larga=1.55):
    """Quello che le tre case hanno in comune: il molo, il fasciame, la veranda sotto l'onda coi suoi pali, la porta, gli oblò."""
    G0 = Giro(4.86, 3.42, 0.9); molo(M, G0, seme); M.conta("molo"); hz = (davanti - dietro) / 2; zc = (davanti + dietro) / 2; G = Giro(L, hz, 0.75); apre = lambda yy: svasa * sm(y, 3.0, yy) ** 1.3
    class Q:                                                                                       # lo stesso giro, spostato: la casa sta più indietro della veranda
        capi, L = G.capi, G.L
        def __call__(self, s):
            x, z, nx, nz = G(s); return x, z + zc, nx, nz
    q = Q(); fasciame(M, q, lambda x, z: T.sotto(np.clip(x, -T.L, T.L), z), y, 6.6, seme, svasa=apre); M.conta("fasciame")
    # il pavimento della veranda, tavole di molo; i due pali con la gomena
    for k in range(int(9.3 / 0.40)):
        M += asse((0.185, 0.022, 0.62), seme + 60 + k, a=0.15 + 0.35 * ((k * 7) % 5) / 5).posa((-4.45 + 0.40 * k, y + 0.012, 2.86), (0, 0, 0))
    if borgo.leggera(): M += asse((4.55, 0.022, 0.62), seme + 60, a=0.3).posa((0, y + 0.012, 2.86))
    for sx in (-1, 1):
        cima = float(T.sotto(np.array(sx * 4.3), np.array(3.05))); M += tronco([(sx * 4.38, 0.05, 3.12), (sx * 4.34, 1.6, 3.10), (sx * 4.28, cima + 0.02, 3.02)], [0.150, 0.130, 0.115], seme + 80 + sx, 9, 0.35, 0.07); t = np.linspace(0, 6 * np.pi, 40)
        if not borgo.leggera(): M += tronco(np.stack([sx * 4.355 + 0.160 * np.sin(t), 1.02 + 0.058 * t / 6.283, 3.11 + 0.160 * np.cos(t)], 1).tolist(), [0.028] * 40, seme + 82 + sx, 5, 0.12, 0.0, ("niente", "niente"), 0.0, PAGLIA, tondo=True).copia(a=0.3)
    M.conta("veranda"); zf = davanti + 0.05; uscio(M, porta_x, zf, y + 0.03, seme + 90, larga, tinta=tinta); f = lambda yy: float(apre(np.array(yy)))
    for k, (x, yy, r) in enumerate(oblo_giu): oblo(M, (x, yy, davanti + f(yy) + 0.03), (0, 0, 1), r, seme + 100 + k)
    for k, (x, yy, r) in enumerate(oblo_su): oblo(M, (x, yy, davanti + f(yy) + 0.03), (0, 0, 1), r, seme + 110 + k, 1.15)
    for k, (sx, z, yy, r) in enumerate(lati): oblo(M, (sx * (L + f(yy) + 0.03), yy, z), (sx, 0, 0), r, seme + 120 + k, 1.1)
    for k, (x, yy, r) in enumerate(retro): oblo(M, (x, yy, dietro - f(yy) - 0.03), (0, 0, -1), r, seme + 130 + k, 1.2)
    M.conta("finestre")


def _tetto_casa(M, T, seme, senso=-1, spruzzi=(), largo=0.56, passo=0.47, righe=0.36, grandi=1.0, travetti=9):
    copri(M, T, seme, largo, passo, smalto=lambda u, v: 0.10 + 0.30 * np.abs(v - 0.50) / 0.50 + 0.85 * sm(0.86 - 0.26 * T.rompe(u), 1.02 - 0.24 * T.rompe(u), v + 0.022 * np.sin(u * 4.3) + 0.012 * np.sin(u * 11.0))); M.conta("tegole"); ventre_onda(M, T, seme, righe); M.conta("rovescio"); spuma(M, T, seme, senso, spruzzi, grandi); M.conta("spuma")
    # la gronda di dietro e i travetti che la reggono
    w = np.linspace(-T.L, T.L, 9); M += listello([tuple(q) for q in T(w, 0 * w + 0.01, -0.10)], 0.10, 0.16, m=LEGNO, a=0.0, seme=seme + 7, n=2)
    for k, x in enumerate(np.linspace(-T.L + 0.5, T.L - 0.5, travetti)):
        v = np.array([0.015, 0.10, 0.19]); M += listello([tuple(q) for q in T(x + 0 * v, v, -0.22)], 0.085, 0.11, m=LEGNO, a=0.0, seme=seme + 200 + k, n=2)
    M.conta("gronda")


gobba = lambda dove, larga: (lambda u: np.exp(-((np.asarray(u, float) - dove) / larga) ** 2))


def pennello(l=1.1, seme=0, nero=True):
    """Un pennello lungo, appeso per il manico: canna, ghiera di bronzo, ciuffo a goccia."""
    es = [tronco([(0, 0, 0), (0.004, -l * 0.36, 0), (0, -l * 0.70, 0)], [0.020, 0.023, 0.026], seme, 6, 0.3, 0.02, ("taglio", "niente"), m=TAVOLA).copia(a=0.1), tornito([(0.0, -l * 0.755), (0.036, -l * 0.752), (0.034, -l * 0.69), (0.026, -l * 0.68)], 8, seme, RAME, 0.3, 0.0), tornito([(0.0, -l), (0.012, -l * 0.965), (0.036, -l * 0.88), (0.046, -l * 0.81), (0.034, -l * 0.75)], 8, seme, CARBONE if nero else STOFFA, 0.1 if nero else 0.0, 0.0)]
    return unisci(es + [corda([(0, 0, 0), (0, 0.16, 0)], 0.005, seme, 3, 0.2)])


def rotolo_carta(l=0.5, r=0.042, seme=0, a=0.0):
    """Un rotolo scritto, chiuso, coi pomelli."""
    return unisci([tornito([(0, -l / 2), (r, -l / 2), (r * 1.03, 0), (r, l / 2), (0, l / 2)], 9, seme, STOFFA, a, 0.02), tornito([(0, -l / 2 - 0.035), (r * 0.5, -l / 2 - 0.028), (r * 0.42, -l / 2)], 6, seme, LEGNO, 0.0, 0.0), tornito([(r * 0.42, l / 2), (r * 0.5, l / 2 + 0.028), (0, l / 2 + 0.035)], 6, seme, LEGNO, 0.0, 0.0), tornito([(r * 1.07, -0.03), (r * 1.07, 0.03)], 9, seme, STOFFA, 0.75, 0.0)])


def gru_di_carta(ali=1.5, m=CARTA):
    """Una gru di carta piegata, grande come una persona: facce piane e spigoli vivi. Il becco verso +z; di notte è accesa da dentro."""
    k = ali / 2; T = [((0, 0.02, 0.30), (0.10, 0.05, 0), (0, 0.26, 0)), ((0, 0.02, 0.30), (0, 0.26, 0), (-0.10, 0.05, 0)), ((0, 0.04, -0.34), (0, 0.26, 0), (0.10, 0.05, 0)), ((0, 0.04, -0.34), (-0.10, 0.05, 0), (0, 0.26, 0)), ((0, 0.02, 0.30), (0, -0.10, 0), (0.10, 0.05, 0)), ((0, 0.02, 0.30), (-0.10, 0.05, 0), (0, -0.10, 0)), ((0, 0.04, -0.34), (0.10, 0.05, 0), (0, -0.10, 0)), ((0, 0.04, -0.34), (0, -0.10, 0), (-0.10, 0.05, 0))]
    for sx in (1, -1):
        T += [((0, 0.02, 0.20), (sx * 0.035, 0.05, 0.24), (sx * 0.0, 0.62, 0.62)), ((sx * 0.035, 0.05, 0.24), (0, 0.10, 0.10), (0, 0.62, 0.62)), ((0, 0.04, -0.22), (sx * 0.035, 0.06, -0.24), (0, 0.70, -0.66)), ((sx * 0.035, 0.06, -0.24), (0, 0.12, -0.08), (0, 0.70, -0.66)), ((0, 0.62, 0.62), (sx * 0.03, 0.55, 0.57), (0, 0.44, 0.86))]
        a, b, c, d = (sx * 0.08, 0.06, 0.24), (sx * 0.08, 0.08, -0.26), (sx * 0.95, 0.52, -0.10), (sx * 0.50, 0.36, 0.06); T += [(a, d, b), (a, c, d), (d, c, b)]; T += [tuple(tuple(V(*q) + V(0, -0.012, 0)) for q in reversed(t)) for t in ((a, d, b), (a, c, d), (d, c, b))]
    P = np.array(T, float).reshape(-1, 3) * V(k / 0.95, k / 0.95, k / 0.95); n = len(P) // 3; return Pezzo(P, np.arange(3 * n).reshape(-1, 3), P[:, [0, 2]] * 0.55 + V(0, 0.10, 0)[:2], m=m, a=0.0, b=0.3, s=0.21, g=np.repeat(np.arange(n), 3)).orienta(lambda c: np.stack([c[:, 0] * 0.6, c[:, 1] - 0.16 - 0.45 * np.abs(c[:, 0]), 0 * c[:, 0]], 1))


def casa_scriba():
    """La casa di chi scrive le lettere per tutti: i pennelli lunghi appesi sotto l'onda, i rotoli, una gru di carta accesa come un lume."""
    M = Mucchio(); T = Onda(5.35, 3.35, 2.72, 6.30, lambda u: 0.05 + 0.95 * gobba(-4.1, 3.9)(u), lambda u: 0.95 * gobba(-3.7, 3.1)(u)); _tetto_casa(M, T, 1100, -1, ((-4.45, 0.60, 1.20, -1),))
    _guscio_casa(M, T, 1200, porta_x=1.35, oblo_giu=((-2.35, 2.30, 0.98), (3.35, 1.62, 0.40)), oblo_su=(), lati=((1, -0.6, 1.75, 0.42), (-1, -1.6, 1.75, 0.36), (-1, 0.7, 1.75, 0.36)), retro=((-2.4, 1.75, 0.40), (2.2, 1.75, 0.40)), tinta=0.25)
    # il palo dei pennelli, sotto il ricciolo
    y = 3.62; M += tronco([(-4.2, y + 0.05, 3.18), (-2.2, y - 0.02, 3.22), (0.2, y + 0.02, 3.18)], [0.045, 0.050, 0.042], 1300, 7, 0.4)
    for k, (x, l) in enumerate(((-4.02, 1.05), (-3.76, 1.40), (-3.48, 0.92), (-1.16, 1.30), (-0.84, 0.95), (-0.52, 1.36), (-0.20, 1.10))): M += pennello(l, 1310 + k, k % 3 != 1).posa((x, y - 0.18, 3.20), (3 * np.sin(k), 40 * k, 2.5 * np.cos(k * 2)))
    # la gru: pende davanti alla finestra grande
    g = V(-2.35, 2.62, 3.72); M += gru_di_carta(1.45).posa(g, (0, 24, 4)); M += [corda([tuple(g + V(0, 0.18, 0)), tuple(g + V(0.05, 1.95, -0.10))], 0.006, 1330, 3, 0.4)]; M.lume(g, 3.4, 0.9, 0.3); M.conta("pennelli e gru")
    # il tavolo basso, i fogli, la pietra dell'inchiostro, il lume; lo scaffale dei rotoli contro il muro; una lettera lunga stesa ad asciugare
    M += [asse((0.62, 0.025, 0.30), 1340, a=0.35).posa((-3.05, 0.86, 2.95)), asse((0.04, 0.17, 0.26), 1341, a=0.5).posa((-3.52, 0.68, 2.95)), asse((0.04, 0.17, 0.26), 1342, a=0.5).posa((-2.58, 0.68, 2.95)), tornito([(0.0, 0.0), (0.095, 0.0), (0.10, 0.030), (0.070, 0.034), (0.060, 0.018), (0, 0.018)], 10, 1343, CARBONE, 0.1).posa((-2.72, 0.885, 2.88))]
    P = np.array([[(-3.42 + 0.60 * u, 0.892 + 0.010 * np.sin(6 * u) - 0.42 * max(0, w - 0.72) * 2.0, 2.78 + 0.62 * min(w, 0.72)) for u in np.linspace(0, 1, 4)] for w in np.linspace(0, 1, 6)]); M += telo(P, 1344, 0.004, a=0.0, doppio=True); M += pennello(0.34, 1345).posa((-2.55, 0.93, 3.06), (0, 30, 96))
    for k in range(9): M += rotolo_carta(0.50, 0.046, 1350 + k, 0.0 if k % 4 else 1.0).posa((3.55 + 0.11 * (k % 3) - 0.055 * ((k // 3) % 2), 0.545 + 0.085 * (k // 3), 2.72), (90, 0, 0))
    M += [asse((0.24, 0.02, 0.28), 1360, a=0.4).posa((3.62, 0.495, 2.72)), rotolo_carta(0.62, 0.05, 1361).posa((4.05, 0.80, 2.62), (0, 0, 8)), rotolo_carta(0.70, 0.045, 1362, 0.75).posa((4.12, 0.84, 2.74), (6, 0, -5))]
    t, u = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-0.21, 0.21, 4), indexing="ij"); M += al_vento(telo(np.stack([2.95 + u, 3.05 - 1.55 * t, 2.70 + 0.05 * np.sin(t * 3 + 1)], -1), 1365, 0.006, a=0.0), 0.15); M += rotolo_carta(0.50, 0.026, 1366, 1.0).posa((2.95, 3.06, 2.70), (0, 0, 90)); M += rotolo_carta(0.50, 0.030, 1367, 1.0).posa((2.95, 1.48, 2.73), (0, 0, 90)); M.conta("rotoli")
    for x, h in ((-5.02, 0.86), (5.02, 0.78)):
        y1 = float(T(x * 1.04, 0.965, -0.05)[1]); M += giara_smalto(h, 1370 + int(x)).posa((x * 0.94, 0.0, 3.36)); catenella(M, (x * 0.94, y1 - 0.02, 3.40), y1 - h - 0.02, 1372 + int(x))
    M += [bitta(0.60, 0.14, 1380).posa((-3.9, 0.0, 3.36)), felce(1381, 0.45).posa((4.6, 0.0, 3.2)), cuscino(0.35, 0.10, 1382).posa((4.35, 0.0, 3.40))]; annota("lumi", "drago_casa_scriba", (-2.35, 2.40, 4.05)); return M.finisci(0.085, parla="casa dello scriba")


def rete(M, angoli, nx, ny, seme, r=0.007, pancia=0.2, cade=0.0):
    """Una rete da pesca tesa fra quattro punti (in alto a sinistra, a destra, in basso a destra, a sinistra): maglie a losanga, coi sugheri in alto e i piombi in basso."""
    if borgo.leggera():
        nx, ny, r = max(3, nx // 3), max(2, ny // 3), r * 2.4
    A, B, C, D = [V(*q) for q in angoli]; n0 = np.cross(B - A, D - A); n0 /= np.linalg.norm(n0); f = lambda u, v: (A * (1 - u) + B * u) * (1 - v) + (D * (1 - u) + C * u) * v + n0 * pancia * np.sin(np.pi * v) * (0.6 + 0.4 * np.sin(u * 7 + seme)) - V(0, 1, 0) * cade * np.sin(np.pi * u) * (1 - v)
    def filo(P):
        P = np.array(P); T = np.gradient(P, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]; X = np.cross(T, n0); X /= np.maximum(np.linalg.norm(X, axis=1), 1e-9)[:, None]; Q = np.stack([P - X * r, P + n0 * r * 1.2, P + X * r, P - n0 * r * 1.2], 1); return borgo._griglia(Q, np.stack([np.repeat(np.arange(4)[None] * 0.01, len(P), 0), np.repeat(np.linspace(0, 2, len(P))[:, None], 4, 1)], -1), chiusa=True, m=PAGLIA, a=0.45, b=0.3, k=0.9, s=(seme * 0.31) % 1).orienta(lambda m: m - P[np.linalg.norm(P[None] - m[:, None], axis=2).argmin(1)])
    for segno in (1, -1):
        for k in range(-ny, nx + 1):
            p = [((k + j) / nx if segno > 0 else (k + ny - j) / nx, j / ny) for j in range(ny + 1)]; p = [q for q in p if -1e-6 <= q[0] <= 1 + 1e-6]
            if len(p) > 1: M += filo([f(*q) for q in p])
    M += corda([tuple(f(u, 0.0)) for u in np.linspace(0, 1, 7)], 0.016, seme, 5, 0.3); M += corda([tuple(f(u, 1.0)) for u in np.linspace(0, 1, 7)], 0.013, seme + 1, 5, 0.3)
    for k in range(int(np.linalg.norm(B - A) / 0.34)) if not borgo.leggera() else []:
        u = (k + 0.5) / int(np.linalg.norm(B - A) / 0.34); M += [tornito([(0, -0.028), (0.045, -0.024), (0.048, 0.024), (0, 0.028)], 7, seme + k, TAVOLA, 0.1).posa(f(u, 0.0), (90, 0, 20)), tornito([(0, 0), (0.026, 0.02), (0.018, 0.055), (0, 0.06)], 6, seme + 40 + k, FERRO, 0.3).posa(f(u, 1.0) - V(0, 0.06, 0))]


def nassa(l=0.72, r=0.21, seme=0):
    """Una nassa di vimini: una bottiglia di cerchi e stecche con la bocca a imbuto."""
    if borgo.leggera(): return tornito([(r * 0.7, 0), (r, l * 0.4), (r * 0.35, l * 0.9), (r * 0.4, l)], 8, seme, PAGLIA, 0.5)
    pr = lambda t: r * (0.72 + 0.28 * np.sin(np.pi * min(t / 0.62, 1.0)) - 0.42 * max(0.0, t - 0.55) / 0.45); es = [corda([(pr(t) * np.sin(g), l * t, pr(t) * np.cos(g)) for t in np.linspace(0, 1, 7)], 0.0085, seme + k, 4, 0.2, a=0.3) for k, g in enumerate(np.linspace(0, 2 * np.pi, 15)[:-1])]
    for t in (0.02, 0.18, 0.36, 0.55, 0.75, 0.98): g = np.linspace(0, 2 * np.pi, 17); es.append(corda([(pr(t) * 1.03 * np.sin(x), l * t, pr(t) * 1.03 * np.cos(x)) for x in g], 0.012, seme + 20, 4, 0.12, a=0.2))
    es += [corda([(pr(0) * np.sin(g) * (1 - 0.7 * t), l * 0.42 * t, pr(0) * np.cos(g) * (1 - 0.7 * t)) for t in (0, 0.5, 1)], 0.007, seme + 30 + k, 3, 0.2, a=0.5) for k, g in enumerate(np.linspace(0, 2 * np.pi, 9)[:-1])]; return unisci(es)


def pesce(l=0.34, seme=0, a=0.4, m=STOFFA):
    """Un pesce: corpo a mandorla, coda e pinna. La testa verso +y (appeso per la coda sta a testa in giù girandolo)."""
    righe, lati = (7, 7) if not borgo.leggera() else (4, 4); t = np.linspace(0, 1, righe); w = l * 0.17 * np.sin(np.pi * np.clip(t * 0.93 + 0.05, 0, 1)) ** 0.75; g = np.arange(lati + 1) * 2 * np.pi / lati; P = np.stack([(w[:, None] * 0.42 * np.sin(g)[None]), np.repeat((l * (t - 0.5))[:, None], lati + 1, 1), w[:, None] * np.cos(g)[None]], -1); s = (seme * 0.618) % 1
    es = [borgo._griglia(P, np.stack([np.repeat((g * 0.05)[None], righe, 0), np.repeat((l * t)[:, None], lati + 1, 1)], -1), m=m, a=a, b=0.2, s=s).orienta(lambda m_: m_ * V(1, 0, 1))]
    c = np.array([(0, -0.47, 0), (0, -0.72, 0.17), (0, -0.62, 0), (0, -0.72, -0.17)]) * l; d = np.array([(0, 0.14, 0.15), (0, -0.10, 0.24), (0, -0.16, 0.12)]) * l
    for x in (1, -1): es += [Pezzo(c + V(x * 0.002, 0, 0), [(0, 1, 2), (0, 2, 3)], c[:, 1:], m=m, a=a, b=0.6, s=s).orienta(V(x, 0, 0)), Pezzo(d + V(x * 0.002, 0, 0), [(0, 1, 2)], d[:, 1:], m=m, a=a, b=0.6, s=s).orienta(V(x, 0, 0))]
    return unisci(es)


def remo(l=2.5, seme=0):
    return unisci([tronco([(0, 0, 0), (0.01, l * 0.5, 0), (0, l * 0.72, 0)], [0.026, 0.024, 0.026], seme, 6, 0.5, 0.02).copia(m=TAVOLA, a=0.1), asse((0.085, l * 0.15, 0.016), seme, a=0.2, smusso=0.01).posa((0, l * 0.86, 0)), tronco([(-0.09, 0.01, 0), (0.09, 0.01, 0)], [0.018, 0.018], seme + 1, 5, 0.3)])


def cormorano(seme=0):
    """Un cormorano sul palo, con le ali mezze aperte ad asciugare. L'origine è ai piedi; guarda +z."""
    def f(p):
        q = p * V(1, 1, 1); d = fondi(ellissoide(q, (0, 0.25, -0.01), (0.105, 0.175, 0.115), giro(0, -18)), catena(q, *curva([(0, 0.36, 0.05), (0, 0.50, 0.105), (0, 0.60, 0.055), (0, 0.675, 0.080)], [0.062, 0.042, 0.036, 0.046], 4), 0.02), 0.05)
        d = fondi(d, capsula(q, V(0, 0.675, 0.085), V(0, 0.655, 0.245), 0.026, 0.009), 0.02); d = fondi(d, capsula(q, V(0, 0.12, -0.07), V(0, -0.10, -0.17), 0.050, 0.028, (0.8, 1, 1.6)), 0.04)
        x = np.abs(p[:, 0]); r = np.stack([x, p[:, 1], p[:, 2]], 1); ala_ = np.minimum(capsula(r, V(0.08, 0.36, 0.0), V(0.33, 0.44, -0.02), 0.040, 0.030, (1, 1, 1.4)), capsula(r, V(0.33, 0.44, -0.02), V(0.40, 0.10, -0.06), 0.030, 0.018, (1, 1, 1.5))); lam = np.maximum(np.maximum(np.abs(p[:, 2] + 0.03) - 0.014, x - 0.40), np.maximum(p[:, 1] - (0.32 + 0.33 * x), (0.10 + 0.05 * np.cos(x * 60)) - p[:, 1] + 0.0)); return fondi(d, fondi(ala_, np.maximum(lam, 0.10 - x), 0.025), 0.03)
    q = scolpito(lambda p: (f(p), {"m": STOFFA, "a": 0.5}), (-0.46, -0.18, -0.30), (0.46, 0.76, 0.30), 0.016, 1300, luce=(0.02, 0.05, 0.12), seme=seme)
    if borgo.leggera(): return q
    return unisci([q.copia(m=FERRO, a=0.0, uv=q.uv * 0.4, k=q.k * 0.7), tronco([(-0.05, -0.02, 0.0), (-0.05, 0.12, 0.0)], [0.012, 0.012], seme, 4, 0.2, 0), tronco([(0.05, -0.02, 0.0), (0.05, 0.12, 0.0)], [0.012, 0.012], seme + 1, 4, 0.2, 0)])


def casa_pescatori():
    """La casa dei pescatori: la rete stesa ad asciugare sotto l'onda, le nasse, i remi, il pesce appeso, un cormorano sul palo, e la barca piccola attaccata al fianco."""
    M = Mucchio(); T = Onda(5.35, 3.35, 2.72, 6.15, lambda u: 0.05 + 0.95 * gobba(4.0, 3.7)(u), lambda u: 0.85 * gobba(3.7, 2.8)(u) + 0.25 * gobba(-3.4, 1.7)(u)); _tetto_casa(M, T, 2100, 1, ((4.45, 0.60, 1.15, 1),))
    _guscio_casa(M, T, 2200, porta_x=-0.55, oblo_giu=((2.62, 2.05, 0.80), (-2.75, 1.62, 0.42)), oblo_su=(), lati=((-1, 0.4, 1.75, 0.38), (1, -1.7, 1.75, 0.38)), retro=((0.2, 1.75, 0.44), (-3.0, 1.75, 0.34)), tinta=0.5, larga=1.7)
    cima = float(T.sotto(np.array(3.6), np.array(3.1))); M += tronco([(0.95, 3.38, 3.16), (2.6, 3.42, 3.20), (4.35, 3.36, 3.14)], [0.045, 0.050, 0.042], 2300, 7, 0.4); rete(M, ((1.05, 3.36, 3.17), (4.22, 3.34, 3.15), (4.05, 0.62, 3.42), (1.35, 1.25, 3.36)), 11, 10, 2301, pancia=0.10, cade=0.12); M.conta("rete")
    M += tronco([(-4.30, 2.92, 3.14), (-2.8, 2.86, 3.18), (-1.55, 2.90, 3.12)], [0.026, 0.028, 0.026], 2310, 6, 0.4)
    for k in range(8): M += [pesce(0.36 + 0.05 * np.sin(k * 2.1), 2320 + k, (0.75, 1.0, 0.25)[k % 3]).posa((-4.10 + 0.33 * k, 2.60 - 0.02 * (k % 2), 3.16), (180, 25 * np.sin(k), 6 * np.sin(k * 3))), corda([(-4.10 + 0.33 * k, 2.78, 3.16), (-4.10 + 0.33 * k, 2.90, 3.16)], 0.005, 2330 + k, 3, 0.2)]
    M.conta("pesci"); M += [nassa(0.74, 0.22, 2340).posa((-3.85, 0.72, 2.88), (90, 25, 0)), nassa(0.66, 0.19, 2345).posa((-3.30, 0.70, 3.08), (90, -30, 0)), nassa(0.62, 0.18, 2350).posa((-3.65, 1.06, 2.95), (90, 80, 0)), remo(2.55, 2360).posa((-1.72, 0.50, 2.95), (-9, 0, 6)), remo(2.40, 2362).posa((-1.98, 0.50, 2.98), (-10, 15, 9)), rotolo(0.32, 2365).posa((-2.35, 0.49, 3.10))]; M.conta("nasse e remi")
    M += tronco([(4.72, -0.1, 3.30), (4.74, 1.3, 3.32), (4.70, 2.42, 3.30)], [0.085, 0.078, 0.070], 2370, 8, 0.4); M += cormorano(2371).posa((4.70, 2.44, 3.30), (0, 28, 0)); M.conta("cormorano")
    b = scafo(3.5, 1.05, 0.42, 2380, 4, 11, -1.0, (0.35, 0.80), 0.4, 4, 2); M += b.posa((0, 0, 0), np.array([[0, -1.0, 0], [-1.0, 0, 0], [0, 0, -1.0]]) @ np.eye(3)).posa((-5.12, 1.62, -0.70), (0, 0, 4)); M += [corda([(-4.70, 2.30, 0.4), (-5.22, 2.16, 0.4), (-5.24, 1.05, 0.4), (-4.72, 0.95, 0.4)], 0.018, 2385, 5, 0.3), corda([(-4.70, 2.30, -1.8), (-5.22, 2.16, -1.8), (-5.24, 1.05, -1.8), (-4.72, 0.95, -1.8)], 0.018, 2386, 5, 0.3)]; M.conta("barca")
    M += [cesta(0.26, 0.24, 2390).posa((0.55, 0.49, 3.12))] + [pesce(0.30, 2391 + k, 0.75).posa((0.55 + 0.06 * (k - 1), 0.72, 3.12), (90, 40 * k, 0)) for k in range(3)]
    M += perla_appesa((-0.55, 3.05, 3.42), 0.15, 0.30, 2395, M, 1.0, 4.0); y1 = float(T(-5.0, 0.965, -0.05)[1]); M += giara_smalto(0.82, 2396).posa((-4.72, 0.0, 3.36)); catenella(M, (-4.72, y1 - 0.02, 3.40), y1 - 0.85, 2397); M += [bitta(0.62, 0.15, 2398).posa((3.9, 0.0, 3.40)), bitta(0.55, 0.14, 2399).posa((-1.0 + 2.6, 0.0, 3.42)), felce(2400, 0.42).posa((-4.2, 0.0, 3.42))]
    annota("lumi", "drago_casa_pescatori", (-0.55, 2.45, 3.75)); return M.finisci(0.085, parla="casa dei pescatori")


def conchiglia(r=0.62, giri=2.25, seme=0):
    """Il camino della maga: una chiocciola di mare grande come una persona, a spirale piatta (si legge da lontano), a coste, con la bocca in su. La spirale sta nel piano xy; il mezzo è nell'origine."""
    n, lati = (64, 12) if not borgo.leggera() else (18, 6); f = np.linspace(-giri * 2 * np.pi, 0, n); R = r * np.exp(0.178 * f); c = np.stack([R * np.cos(f), R * np.sin(f), 0 * f], 1); tubo = R * 0.515; g = np.arange(lati + 1) * 2 * np.pi / lati; X = np.stack([np.cos(f), np.sin(f), 0 * f], 1); Z = np.tile(V(0, 0, 1), (n, 1)); T = np.stack([-np.sin(f), np.cos(f), 0 * f], 1)
    coste = 1 + (0.075 * np.maximum(0, np.cos(f * 9.0)) ** 3 if not borgo.leggera() else 0 * f); P = c[:, None] + (tubo * coste)[:, None, None] * (np.cos(g)[None, :, None] * X[:, None] + 1.12 * np.sin(g)[None, :, None] * Z[:, None]); P[-1] = c[-1] + (P[-1] - c[-1]) * 1.16
    q = borgo._griglia(P, np.stack([np.repeat((g * 0.2)[None], n, 0), np.repeat((f * R * 0.8)[:, None], lati + 1, 1)], -1), m=GESSO, a=np.repeat(np.clip(0.30 - 0.30 * np.cos(f * 9.0) + 0.25 * (f < -9), 0, 1)[:, None], lati + 1, 1), b=np.repeat((0.6 * np.maximum(0, np.cos(f * 9.0)))[:, None], lati + 1, 1), s=0.4).orienta(lambda m: m - c[np.linalg.norm(c[None] - m[:, None], axis=2).argmin(1)])
    e = np.vstack([P[-1, :-1] - T[-1] * 0.01, [c[-1] - T[-1] * 0.22]]); i = np.arange(lati); return unisci([q, Pezzo(e, np.stack([i, (i + 1) % lati, np.full(lati, lati)], 1), e[:, [0, 2]], m=GESSO, a=1.0, k=0.35, s=0.4).orienta(T[-1])]), c[-1]


def ampolla(r=0.2, seme=0, collo=0.35, a=0.45, verso_=(1, 0, 0)):
    """Un'ampolla col collo lungo che si piega: dentro c'è della nebbia che fa luce."""
    v = V(*verso_); es = [sfera(r, 9, 12, PERLA, a, 0.0, (seme * 0.618) % 1), tronco([(0, r * 0.90, 0), tuple(v * r * 0.10 + V(0, r + collo * 0.55, 0)), tuple(v * (r * 0.9) + V(0, r + collo * 0.95, 0)), tuple(v * (r * 2.1) + V(0, r + collo * 0.70, 0))], [r * 0.30, r * 0.20, r * 0.15, r * 0.10], seme, 7, 0.05, 0.0, ("niente", "taglio"), 0.0, RAME).copia(a=0.45)]
    return unisci(es)


def alga(l=0.9, w=0.12, seme=0):
    """Un nastro d'alga appeso a seccare: gli orli arricciati, la costa in mezzo, il fondo che si arrotola su sé stesso. Pende dall'origine; `a` = 1 è il segno che allo shader dice «alga»."""
    rng = np.random.default_rng(seme); f = rng.uniform(0, 6.28, 5); n = 15 if not borgo.leggera() else 5; s = np.linspace(0, l, n); s0 = l - rng.uniform(0.17, 0.26); C = np.zeros((n, 3)); T = np.zeros((n, 3)); an = 0.0; p = V(0, 0, 0)
    if not borgo.leggera(): s = np.concatenate([np.linspace(0, s0, 8, endpoint=False), np.linspace(s0, l, 7)])
    for i in range(n):
        if i:
            d = s[i] - s[i - 1]; an += d / np.interp(s[i], [s0, l], [0.085, 0.030]) if s[i] > s0 + 1e-6 else 0.0; p = p + V(0.10 * np.sin(s[i] * 6 + f[0]) * d * (an == 0), -np.cos(an) * d, np.sin(an) * d + 0.12 * np.sin(s[i] * 5 + f[1]) * d * (an == 0))
        C[i] = p; T[i] = V(0, -np.cos(an), np.sin(an))
    N = np.cross(V(1, 0, 0)[None], T); u = np.array([-1, -0.55, 0, 0.55, 1.0]) if not borgo.leggera() else np.array([-1, 0, 1.0]); q = s / l; pr = 0.42 + 0.58 * np.sin(np.pi * np.clip(q * 0.86 + 0.10, 0, 1)) ** 0.8; ric = np.stack([np.abs(u) ** 1.6 * np.sin(x * 34 + f[2] + 2.3 * (u > 0)) for x in s]) * (0.026 * pr * np.clip(q * 6, 0, 1))[:, None]
    P = C[:, None] + V(1, 0, 0)[None, None] * (w / 2 * pr[:, None] * u[None] * (1 + 0.12 * np.sin(s * 21 + f[3]))[:, None])[..., None] + N[:, None] * (ric - 0.010 * (1 - np.abs(u))[None])[..., None]
    return al_vento(telo(P, seme, 0.004, FOGLIA, 1.0, np.repeat(np.abs(u)[None], len(s), 0) ** 1.5), 0.1)


def casa_maga():
    """La casa della maga delle nebbie: il camino è una chiocciola di mare, e ne esce un filo di vapore azzurro; sotto l'onda gli alambicchi, le giare di nebbia, le alghe appese a seccare."""
    M = Mucchio(); T = Onda(5.35, 3.35, 2.72, 6.75, lambda u: 0.06 + 0.94 * gobba(0.0, 3.1)(u), lambda u: 0.90 * gobba(0.0, 2.3)(u)); _tetto_casa(M, T, 3100, 1, ((-0.75, 0.60, 0.70, -1), (0.75, 0.60, 0.82, 1)))
    _guscio_casa(M, T, 3200, porta_x=0.0, oblo_giu=((-2.7, 1.62, 0.44), (2.7, 1.62, 0.44)), oblo_su=((0.0, 3.66, 0.62),), lati=((1, 0.5, 1.75, 0.40), (-1, 0.5, 1.75, 0.40), (1, -1.8, 1.75, 0.30)), retro=((-1.6, 1.75, 0.38), (1.6, 1.75, 0.38)), tinta=0.25, larga=1.45)
    c = T(3.05, 0.42, 0.0) + V(0, 0.58, 0); k, b = conchiglia(0.74); M += k.posa(c, (0, 14, 5)); fumo_ = c + ruota((0, 14, 5)) @ b + V(0, 0.15, 0); annota("fumo", "drago_casa_maga", tuple(fumo_)); M.conta("chiocciola")
    # la tavola degli alambicchi
    M += [asse((0.85, 0.03, 0.27), 3310, a=0.4).posa((-3.30, 1.22, 2.90)), asse((0.04, 0.36, 0.22), 3311, a=0.5).posa((-4.02, 0.84, 2.90)), asse((0.04, 0.36, 0.22), 3312, a=0.5).posa((-2.58, 0.84, 2.90)), ampolla(0.21, 3320, 0.42, 0.75, (1, 0, 0.1)).posa((-3.75, 1.60, 2.90)), ampolla(0.14, 3321, 0.26, 0.55, (-1, 0, 0.2)).posa((-2.95, 1.42, 2.95)), tornito([(0.13, 0), (0.17, 0.03), (0.15, 0.13), (0.18, 0.16), (0.12, 0.15)], 9, 3322, RAME, 0.6).posa((-3.75, 1.25, 2.90)), sfera(0.09, s=0.7).posa((-3.32, 1.34, 3.02))]
    M.lume((-3.75, 1.60, 3.15), 2.6, 0.8, 0.12); M.lume((-2.95, 1.42, 3.15), 1.8, 0.5, 0.08)
    for i, (x, h) in enumerate(((3.05, 0.62), (3.50, 0.78), (3.95, 0.56), (2.62, 0.44))): M += giara_smalto(h, 3330 + i, False).posa((x, 0.48, 2.86 + 0.10 * (i % 2)))
    M += [sfera(0.20, 9, 12, PERLA, 0.60, 0.0, 0.2, 0.7).posa((3.50, 1.24, 2.96)), tornito([(0.0, 0.0), (0.20, 0.0), (0.22, 0.03), (0.0, 0.05)], 10, 3340, TAVOLA, 0.3).posa((3.05, 1.10, 2.86)), tornito([(0.0, 0.0), (0.18, 0.0), (0.20, 0.03), (0.0, 0.05)], 10, 3341, TAVOLA, 0.3).posa((3.95, 1.04, 2.86), (0, 0, 7))]; M.lume((3.50, 1.42, 3.15), 2.4, 0.7, 0.12); M.conta("alambicchi")
    y = 3.55; M += tronco([(-4.2, y - 0.4, 3.16), (-2.6, y - 0.12, 3.22), (-1.2, y, 3.18)], [0.036, 0.040, 0.034], 3350, 6, 0.4)                                        # le alghe a seccare e le conchiglie che suonano
    rng = np.random.default_rng(3351)
    for i in range(10):
        x = -4.0 + 0.30 * i + rng.uniform(-0.05, 0.05); y0 = np.interp(x, [-4.2, -2.6, -1.2], [y - 0.4, y - 0.12, y]) - 0.02; M += alga(rng.uniform(0.55, 1.15), rng.uniform(0.085, 0.150), 3352 + i).posa((x, y0, 3.20))
    for i, x in enumerate((1.35, 1.65, 1.95, 2.25)):
        l = 0.35 + 0.16 * (i % 3); M += corda([(x, 3.62, 3.25), (x, 3.62 - l, 3.25)], 0.005, 3370 + i, 3, 0.3); M += tornito([(0.0, 0.0), (0.05, -0.015), (0.062, -0.045), (0.030, -0.095), (0.0, -0.11)], 8, 3375 + i, GESSO, 0.15).posa((x, 3.62 - l, 3.25), (0, 40 * i, 12))
    M += tronco([(1.15, 3.64, 3.24), (2.45, 3.62, 3.26)], [0.030, 0.028], 3380, 6, 0.4); M += perla_appesa((-1.15, 3.42, 3.30), 0.17, 0.36, 3381, M, 1.0, 4.2)
    for x, h in ((-5.02, 0.80), (5.02, 0.80)):
        y1 = float(T(x * 1.04, 0.965, -0.05)[1]); M += giara_smalto(h, 3385 + int(x)).posa((x * 0.94, 0.0, 3.36)); catenella(M, (x * 0.94, y1 - 0.02, 3.40), y1 - h - 0.02, 3387 + int(x))
    M += [felce(3390, 0.5).posa((-3.7, 0.0, 3.44)), felce(3391, 0.4).posa((3.4, 0.0, 3.46)), cuscino(0.4, 0.12, 3392).posa((-3.2, 0.0, 3.44)), bitta(0.58, 0.14, 3393).posa((1.7, 0.0, 3.42))]; annota("lumi", "drago_casa_maga", (0.0, 2.75, 3.80)); return M.finisci(0.085, parla="casa della maga")


# ------------------------------------------------------------------ la fucina: il fuoco sotto una barca capovolta
LUNGO_X = np.array([[0, 0, 1.0], [0, 1.0, 0], [-1.0, 0, 0]])                                 # una barca messa per il lungo sull'asse x, con la prua a +x
CAPOVOLTA = np.array([[0, 0, 1.0], [0, -1.0, 0], [1.0, 0, 0]])                              # …e a chiglia in su


def carena(lungo, largo, alto, prua=0.42, poppa=0.50):
    """La stessa superficie di `scafo`, per appoggiarci le cose: t da -1 (poppa) a 1, v da -1 a 1 (gli orli; 0 la chiglia)."""
    B = lambda t: largo / 2 * np.where(t < 0, 1 - (1 - poppa) * np.abs(t) ** 2.6, np.clip(1 - np.abs(t) ** 2.5, 0, 1) ** 0.85 + 0.012); H = lambda t: alto * (1 + prua * np.maximum(t, 0) ** 2.2 + 0.16 * np.maximum(-t, 0) ** 2); K = lambda t: alto * np.where(t > 0, 0.80 * np.abs(t) ** 4.5, 0.16 * np.abs(t) ** 3)
    def sup(t, v, fuori=0.0):
        t, v = np.broadcast_arrays(np.asarray(t, float), np.asarray(v, float)); g = np.abs(v) * np.pi / 2; l = np.sign(v); return np.stack([l * (B(t) * np.sin(g) ** 0.82 + np.sin(g) * fuori), K(t) + (H(t) - K(t)) * (1 - np.cos(g)) ** 0.92 - np.cos(g) * fuori, t * lungo / 2], -1)
    return sup


def ancora_(alta=2.1, seme=0):
    """Una vecchia ancora di ferro: il ceppo di legno, l'anello, le marre a foglia. In piedi, le marre nel piano xy."""
    b = alta * 0.30; g = np.linspace(-1, 1, 9); es = [tronco([(0, 0.05, 0), (0, alta * 0.5, 0), (0, alta * 0.93, 0)], [0.070, 0.055, 0.045], seme, 7, 0.3, 0.0, ("taglio", "taglio"), 0.0, FERRO).copia(a=0.55), tronco([(b * np.sin(x * 1.25), 0.06 + b * 1.15 * (1 - np.cos(x * 1.25)), 0) for x in g], [0.030, 0.045, 0.058, 0.068, 0.072, 0.068, 0.058, 0.045, 0.030], seme + 1, 7, 0.12, 0.0, ("punta", "punta"), 0.0, FERRO).copia(a=0.55),
          tronco([(0, alta * 0.83, -alta * 0.27), (0, alta * 0.84, 0), (0, alta * 0.83, alta * 0.27)], [0.050, 0.075, 0.050], seme + 2, 7, 0.3, 0.05), tronco([(0.115 * np.sin(q), alta * 0.985 + 0.115 * np.cos(q), 0) for q in np.linspace(0, 2 * np.pi, 13)], [0.018] * 13, seme + 3, 5, 0.06, 0.0, ("niente", "niente"), 0.0, FERRO, tondo=True).copia(a=0.4)]
    for sx in (-1, 1):
        c = V(sx * b * np.sin(1.12), 0.06 + b * 1.15 * (1 - np.cos(1.12)), 0); es.append(asse((0.085, 0.145, 0.014), seme + 4, 0.02, 0.0, FERRO, 0.55).posa(c, (0, 0, -sx * 38)))
    return unisci(es)


def incudine_(seme=0):
    es = [tronco([(0, 0, 0), (0.01, 0.28, 0), (0, 0.52, 0)], [0.30, 0.265, 0.27], seme, 11, 0.2, 0.05, ("niente", "taglio")), asse((0.12, 0.045, 0.17), seme + 1, 0.015, 0.0, FERRO, 0.3).posa((0, 0.57, 0)), asse((0.075, 0.085, 0.10), seme + 2, 0.02, 0.0, FERRO, 0.35).posa((0, 0.69, 0)), asse((0.115, 0.070, 0.27), seme + 3, 0.015, 0.0, FERRO, 0.05).posa((0, 0.835, 0)), tronco([(0, 0.85, 0.24), (0, 0.855, 0.44), (0, 0.875, 0.64)], [0.090, 0.060, 0.012], seme + 4, 8, 0.12, 0.0, ("niente", "punta"), 0.0, FERRO).copia(a=0.08)]; return unisci(es)


def mantice_(seme=0, l=1.10):
    """Il mantice: un soffietto a pieghe fra due tavole, che finisce nel becco di bronzo (verso +x)."""
    n = 13 if not borgo.leggera() else 4; t = np.linspace(0, 1, n); s = (1 - 0.66 * t) * np.where(np.arange(n) % 2 == 0, 1.0, 0.80); w = V(0, 0, 0)[:1]; an = np.arange(9) * np.pi / 4; q = np.stack([np.sign(np.sin(an)) * np.abs(np.sin(an)) ** 0.45, np.sign(np.cos(an)) * np.abs(np.cos(an)) ** 0.45], 1); P = np.stack([np.repeat((-l / 2 + l * t)[:, None], 9, 1), 0.42 + 0.30 * s[:, None] * q[None, :, 0], 0.36 * s[:, None] * q[None, :, 1]], -1); C = P.mean(1)
    es = [borgo._griglia(P, np.stack([np.repeat((an * 0.3)[None], n, 0), np.repeat((l * t)[:, None], 9, 1)], -1), m=PAGLIA, a=0.75, b=np.repeat(np.where(np.arange(n) % 2 == 0, 0.8, 0.0)[:, None], 9, 1), k=np.repeat(np.where(np.arange(n) % 2 == 0, 1.0, 0.45)[:, None], 9, 1), s=0.3).orienta(lambda m: m - C[np.abs(C[None, :, 0] - m[:, None, 0]).argmin(1)]), asse((0.030, 0.36, 0.42), seme, a=0.3).posa((-l / 2 - 0.02, 0.42, 0)), asse((0.025, 0.14, 0.16), seme + 1, a=0.3).posa((l / 2, 0.42, 0)), tronco([(l / 2, 0.42, 0), (l / 2 + 0.25, 0.42, 0), (l / 2 + 0.55, 0.45, 0)], [0.075, 0.050, 0.036], seme + 2, 7, 0.2, 0.0, ("niente", "taglio"), 0.0, RAME).copia(a=0.4)]
    for x in (-l * 0.42, l * 0.30): es += [asse((0.05, 0.20, 0.045), seme + 3).posa((x, 0.10, sz * 0.24)) for sz in (-1, 1)]
    return unisci(es)


def lama(l=0.95, seme=0, storta=0.10, larga=0.040):
    """Una spada appena battuta, appesa per il codolo: nuda, senza fodero. Pende dall'origine."""
    y = -np.array([0.0, 0.16, 0.18, 0.45, 0.75, 0.94, 1.0]) * l; w = np.array([0.012, 0.012, larga, larga * 0.98, larga * 1.08, larga * 0.8, 0.002]); x = storta * l * (-y / l) ** 2; es = []
    for z in (1, -1):
        P = np.stack([np.stack([x - w, y, 0 * y], 1), np.stack([x + 0.1 * w, y, 0 * y + z * 0.007], 1), np.stack([x + w, y, 0 * y], 1)], 1); es.append(borgo._griglia(P, np.stack([np.stack([-w, 0 * w, w], 1), np.repeat(y[:, None], 3, 1)], -1), m=FERRO, a=0.0, b=np.array([0.9, 0.5, 0.9])[None].repeat(7, 0), s=0.2).orienta(V(0, 0, z)))
    return unisci(es)


def legato(M, nome, G, seme, alto, dove=(0, 0, 0), **com):
    """Un `molo` (o altro che si costruisce attorno all'origine) posato da un'altra parte."""
    q = Mucchio(); molo(q, G, seme, alto, **com); M += unisci(q.pezzi).posa(dove)


def braci(M, c, r, seme, quante=26):
    rng = np.random.default_rng(seme); quante = quante if not borgo.leggera() else quante // 4
    for k in range(quante):
        g, q = rng.uniform(0, 6.28), r * np.sqrt(rng.random()); viva = rng.random() < 0.62; M += tornito([(0.0, 0.0), (0.12, 0.0), (0.095, 0.085), (0.0, 0.11)], 6, seme + k, LUCE if viva else CARBONE, rng.uniform(0.05, 0.60) if viva else 0.8, 0.2).posa(V(*c) + V(q * np.sin(g), rng.uniform(-0.02, 0.05) + 0.10 * (1 - q / r), q * np.cos(g) * 0.75), (0, 57 * k, 0), rng.uniform(0.8, 1.3))


def fucina():
    """La fucina: il fuoco sta sotto una barca capovolta. Il fabbro batte ancore, arpioni e spade con lo stesso martello, e il mantice lo muove piano: anche lui sa chi dorme qui attorno."""
    M = Mucchio(); L_, W_, A_ = 9.3, 6.0, 1.95; Y = 5.20; sup = carena(L_, W_, A_); su = lambda t, v, f=0.0: (sup(t, v, f) @ CAPOVOLTA.T) + V(0, Y, 0)
    molo(M, Giro(3.92, 2.92, 0.6), 4100, 0.24, sale=0.06)
    for k in range(14): M += asse((0.268, 0.022, 2.82), 4110 + k, a=0.20 + 0.5 * ((k * 5) % 7) / 7).posa((-3.62 + 0.557 * k, 0.225, 0.0), (0, 0.4 * (-1) ** k, 0))
    M.conta("pavimento"); M += scafo(L_, W_, A_, 4130, 8, 17, -1.0, (0.05, 0.55), 0.42, 7, 0, spesso=0.050, grigio=0.55, dipinta=(0.02, 0.80)).posa((0, 0, 0), CAPOVOLTA).posa((0, Y, 0)); M.conta("barca")
    for k, t in enumerate((-0.76, -0.04, 0.62)):
        for sz in (-1, 1):
            q = su(t, sz, -0.10); M += tronco([(q[0], 0.1, q[2] * 1.02), (q[0] + 0.03, 1.6, q[2] * 1.01), (q[0], q[1] + 0.10, q[2])], [0.150, 0.130, 0.120], 4150 + 2 * k + (sz > 0), 9, 0.35, 0.08); v = np.linspace(-1, 1, 21)
        if k != 1:                                                                                   # le gomene che la tengono giù quando tira vento
            P = su(t, np.sign(v) * np.abs(v) ** 0.9, 0.045); M += corda([tuple(p) for p in P], 0.032, 4160 + k, 6, 0.3)
    M.conta("pali"); fo = V(-1.55, 0.24, -1.20)                                                       # il focolare, la cappa, il tubo che esce dalla chiglia
    legato(M, "focolare", Giro(1.02, 0.78, 0.16), 4170, 0.72, fo, sale=0.02); M += asse((1.02, 0.05, 0.78), 4171, 0.03, 0.0, PIETRA, 0.7).posa(fo + V(0, 0.74, 0)); braci(M, fo + V(0.02, 0.80, 0.02), 0.62, 4172)
    M += [tornito([(1.02, 0.0), (1.05, 0.05), (0.96, 0.10), (0.60, 0.52), (0.27, 0.98), (0.22, 1.15)], 16, 4175, RAME, 0.62, 0.02).posa(fo + V(0, 1.78, 0)), tornito([(0.98, 0.02), (0.56, 0.50), (0.2, 0.96)], 12, 4176, CARBONE, 0.0).posa(fo + V(0, 1.76, 0)), tronco([tuple(fo + V(0, 2.85, 0)), tuple(fo + V(0.02, 4.0, 0)), tuple(fo + V(-0.02, 5.35, 0.02))], [0.200, 0.200, 0.205], 4177, 12, 0.5, 0.0, ("niente", "taglio"), 0.0, RAME, tondo=True).copia(a=0.75), tornito([(0.42, 0.0), (0.30, 0.10), (0.0, 0.26)], 12, 4178, RAME, 0.8, 0.03).posa(fo + V(0, 5.50, 0))]
    M += [tronco([tuple(fo + V(sx * 0.13, 5.28, 0)), tuple(fo + V(sx * 0.16, 5.55, 0))], [0.02, 0.02], 4179, 4, 0.3, 0, m=FERRO) for sx in (-1, 1)]; annota("fumo", "drago_fucina", tuple(fo + V(0, 5.62, 0))); M.conta("focolare")
    M += [mantice_(4180).posa(fo + V(-1.62, 0.30, 0.0)), tronco([tuple(fo + V(-1.70, 0.0, -0.72)), tuple(fo + V(-1.68, 1.95, -0.70))], [0.07, 0.06], 4182, 7, 0.4), tronco([tuple(fo + V(-2.10, 1.35, 0.42)), tuple(fo + V(-1.68, 1.88, -0.62)), tuple(fo + V(-1.52, 2.05, -1.05))], [0.032, 0.040, 0.034], 4183, 6, 0.4), corda([tuple(fo + V(-2.10, 1.35, 0.42)), tuple(fo + V(-2.16, 0.95, 0.10))], 0.014, 4184, 5, 0.3)]; M += [incudine_(4190).posa((-0.15, 0.24, 0.95), (0, 24, 0)), asse((0.018, 0.018, 0.24), 4191, a=0.1).posa((-0.10, 1.17, 0.85), (0, 70, 0)), asse((0.045, 0.045, 0.085), 4192, 0.012, 0.0, FERRO, 0.2).posa((0.12, 1.19, 0.77), (0, 70, 0))]
    M += giara_smalto(1.18, 4195).posa((2.55, 0.24, 1.15)); M += [lama(0.95, 4196, 0.08).posa((2.50, 1.52, 1.10), (160, 20, 0))]; M += secchio(4197).posa((1.80, 0.24, 1.65)); M.conta("attrezzi")
    # l'ancora appoggiata al palo, gli arpioni nella botte, le spade in fila sotto l'orlo, la catena
    M += [ancora_(2.25, 4200).posa((3.35, 0.24, 2.35), (-13, -58, 0)), botte(0.82, 0.34, 4203).posa((-3.35, 0.24, 1.75))]
    for k in range(5):
        g = k * 1.25; M += arpione(1.75 + 0.12 * (k % 3), 4205 + k, k % 2 == 0).posa((-3.35 + 0.12 * np.sin(g), 0.42, 1.75 + 0.12 * np.cos(g)), (7 * np.cos(g), 40 * k, -7 * np.sin(g)))
    M += tronco([(0.35, 2.98, 2.62), (1.6, 3.02, 2.66), (2.95, 2.93, 2.55)], [0.035, 0.038, 0.034], 4212, 6, 0.4)
    for k, x in enumerate((0.60, 0.98, 1.36, 1.74, 2.12, 2.50)): M += [lama(0.92 + 0.10 * (k % 3), 4215 + k, (0.10, 0.0, 0.16)[k % 3], (0.040, 0.034, 0.050)[k % 3]).posa((x, 2.72, 2.63), (0, 12 * (-1) ** k, 0)), corda([(x, 2.74, 2.63), (x, 2.98, 2.64)], 0.006, 4220 + k, 3, 0.2)]
    for k in range(6): M += [asse((0.55, 0.125, 0.020), 4230 + k * 2 + i, a=0.2 + 0.12 * ((k * 3 + i) % 5)).posa((-0.2 + 1.12 * i + 0.1 * (k % 2), 0.42 + 0.27 * k, -2.55), (0, 0, 0.6 * (-1) ** (k + i))) for i in range(3)]                                                         # il riparo dietro
    M += pesce(1.15, 4245, 0.35, RAME).posa((0, 0, 0), ruota((0, 0, 90)) @ ruota((0, 90, 0))).posa((3.30, 2.55, 3.05), (0, -14, 0)); M += [corda([(2.95 + 0.62 * i, 2.62, 3.05 - 0.02 * i), (2.95 + 0.62 * i, 3.02, 2.75)], 0.010, 4246 + i, 4, 0.3) for i in range(2)]
    M += perla_appesa((-3.05, 3.10, 2.80), 0.17, 0.45, 4250, M, 0.9, 4.5); M += [rotolo(0.36, 4251).posa((2.6, 0.24, -1.7)), bitta(0.60, 0.15, 4252).posa((3.75, 0.0, 2.95))]; M.conta("ancora e spade")
    for d, r, q in (((0, 1.25, 0.35), 6.5, 2.4), ((0.6, 1.3, 1.4), 6.5, 1.7), ((0.4, 2.1, 0.6), 5.5, 1.3), ((1.8, 1.5, 0.6), 5.5, 0.9), ((0.9, 1.4, 3.3), 5.5, 0.8)): M.lume(fo + V(*d), r, q, 0.25)
    annota("lumi", "drago_fucina", (-0.75, 1.75, 1.15)); return M.finisci(0.095, parla="fucina")


def botte(alta=0.8, r=0.32, seme=0):
    """Un barile: doghe di tavola, due cerchi."""
    es = [tornito([(r * 0.84, 0), (r * 0.97, alta * 0.25), (r, alta * 0.5), (r * 0.97, alta * 0.75), (r * 0.84, alta), (r * 0.74, alta), (r * 0.72, alta * 0.88), (0, alta * 0.87)], 14, seme, TAVOLA, 0.45, 0.02)]
    if not borgo.leggera(): es += [tornito([(r * 0.965 + 0.004, alta * y - 0.03), (r * 0.985 + 0.012, alta * y), (r * 0.965 + 0.004, alta * y + 0.03)], 14, seme + 1, RAME, 0.6) for y in (0.22, 0.78)]
    return unisci(es)


def secchio(seme=0):
    return unisci([tornito([(0.13, 0), (0.17, 0.28), (0.155, 0.28), (0.14, 0.22), (0, 0.215)], 11, seme, TAVOLA, 0.4), corda([(-0.165, 0.27, 0), (-0.10, 0.42, 0.02), (0.10, 0.42, 0.02), (0.165, 0.27, 0)], 0.011, seme, 5, 0.1)])


def arpione(l=1.8, seme=0, barba=True):
    """Un arpione (o una lancia corta): asta, ghiera, punta con la barba."""
    es = [tronco([(0, 0, 0), (0.008, l * 0.5, 0), (0, l * 0.84, 0)], [0.019, 0.020, 0.017], seme, 6, 0.6, 0.02, ("niente", "niente"), m=TAVOLA).copia(a=0.2), tornito([(0.024, l * 0.80), (0.026, l * 0.86), (0.014, l * 0.90)], 7, seme, RAME, 0.4)]; h = l * 0.20; y = l * 0.86; P = np.array([(0, h, 0), (-0.045, h * 0.42, 0), (-0.012, h * 0.46, 0), (-0.010, 0, 0), (0.010, 0, 0), (0.012, h * 0.46, 0), (0.045 if barba else 0.045, h * 0.42, 0)]) + V(0, y, 0)
    for z in (1, -1): es.append(Pezzo(P + V(0, 0, z * 0.004), [(0, 1, 2), (0, 2, 5), (0, 5, 6), (2, 3, 4), (2, 4, 5)], P[:, :2], m=FERRO, a=0.1, b=0.7, s=0.3).orienta(V(0, 0, z)))
    return unisci(es)


# ------------------------------------------------------------------ i banchi: due barchini tirati in secco
def _barchino(M, seme, vela, dipinta):
    """Un barchino in secco su due ceppi, con le tavole di traverso che fanno da banco, l'albero e la vela stesa a far ombra. Davanti è +z; chi vende sta dietro. Rende la quota del banco."""
    L_, W_, A_ = 4.35, 1.52, 0.62; y = 0.20; M += scafo(L_, W_, A_, seme, 5, 13, -1.0, (0.05, 0.40), 0.46, 0, 0, spesso=0.028, dipinta=dipinta).posa((0, 0, 0), LUNGO_X).posa((0, y, 0))
    for x in (-1.15, 1.10): M += [tronco([(x, 0.12, -0.62), (x + 0.02, 0.12, 0.0), (x, 0.12, 0.62)], [0.12, 0.125, 0.115], seme + 10 + int(x > 0), 8, 0.4, 0.05), asse((0.06, 0.07, 0.09), seme + 12, a=0.6).posa((x + 0.16, 0.25, 0.42), (0, 0, 20)), asse((0.06, 0.07, 0.09), seme + 13, a=0.6).posa((x + 0.16, 0.25, -0.42), (0, 0, 20))]
    b = y + A_ + 0.055
    for k in range(9): M += asse((0.165, 0.018, 0.60 - 0.05 * abs(k - 4) / 4), seme + 20 + k, a=0.1 + 0.12 * ((k * 5) % 6)).posa((-1.42 + 0.350 * k, b, 0.0), (0, 1.5 * (-1) ** k, 0))
    M.conta("barca"); al = V(-1.72, 0.3, -0.42)                                                       # l'albero, l'antenna, e due pertiche davanti
    M += [tronco([tuple(al), (-1.70, 1.9, -0.46), (-1.66, 3.62, -0.52)], [0.070, 0.062, 0.045], seme + 30, 8, 0.4, 0.05), tronco([(-2.25, 2.86, -0.60), (0.0, 3.16, -0.66), (2.30, 2.98, -0.60)], [0.036, 0.050, 0.034], seme + 31, 7, 0.4), tronco([(1.95, 0.0, -0.72), (1.98, 1.5, -0.68), (2.02, 3.02, -0.60)], [0.050, 0.046, 0.040], seme + 32, 7, 0.4)] + [tronco([(sx * 2.02, 0.0, 1.12), (sx * 2.08, 1.3, 1.16), (sx * 2.12, 2.52, 1.22)], [0.042, 0.038, 0.032], seme + 33 + sx, 7, 0.4) for sx in (-1, 1)]
    n, m = (15, 11) if not borgo.leggera() else (6, 5); u, v = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij"); x = (-2.22 + 4.48 * u) * (1 - 0.05 * v); y0 = np.interp(u, [0, 0.5, 1], [2.84, 3.13, 2.95]); y1 = 2.52 - 0.10 * np.sin(np.pi * u) * 1.0; yy = y0 * (1 - v) + y1 * v - 0.20 * np.sin(np.pi * v) - 0.05 * np.sin(np.pi * u) * np.sin(np.pi * v) + 0.018 * np.sin(u * 40) * v; z = -0.62 + 1.86 * v + 0.02 * np.sin(u * 23)
    M += telo(np.stack([x, yy, z], -1), seme + 40, 0.012, a=vela, b=0.0); t, q = np.meshgrid(np.linspace(0, 1, 5), np.linspace(0, 1, 36 if not borgo.leggera() else 9), indexing="ij"); festone = 0.17 + 0.15 * np.abs(np.sin(q * np.pi * 6)) ** 0.7                                        # il bordo che pende davanti, a festoni
    M += al_vento(telo(np.stack([(-2.22 + 4.48 * q) * 0.95, 2.52 - 0.10 * np.sin(np.pi * q) + 0.018 * np.sin(q * 40) - 0.01 - festone * t, 1.245 + 0.02 * np.sin(q * 23) + 0.02 * t], -1), seme + 41, 0.008, a=0.0 if vela > 0 else 0.25), 0.05); M += corda([((-2.22 + 4.48 * w) * 0.95, 2.535 - 0.10 * np.sin(np.pi * w), 1.25) for w in np.linspace(0, 1, 9)], 0.016, seme + 42, 5, 0.3)
    for k in range(11): w = (k + 0.5) / 11; M += corda([(-2.22 + 4.48 * w + d, float(np.interp(w, [0, 0.5, 1], [2.84, 3.13, 2.95])) + 0.045 * np.cos(e), -0.62 - 0.03 + 0.045 * np.sin(e)) for d, e in ((-0.03, 0), (0, 2), (0.03, 4), (0.05, 6))], 0.009, seme + 43, 4, 0.2)
    M += perla_appesa((0.35, 2.70, 0.62), 0.165, 0.28, seme + 60, M, 1.5, 5.0); M += [rotolo(0.27, seme + 61).posa((2.35, 0.0, 0.35)), bitta(0.50, 0.13, seme + 62).posa((-2.35, 0.0, 0.75))]; M += corda([(-2.10, 0.98, 0.10), (-2.28, 0.52, 0.55), (-2.34, 0.30, 0.74)], 0.022, seme + 63, 5, 0.3); M.conta("vela"); return b + 0.018


def banco_armi():
    """Le armi: spade, coltelli e scudi su un barchino, sotto una vela color corallo."""
    M = Mucchio(); b = _barchino(M, 5100, 0.75, (0.02, None, 0.85)); P = np.array([[(x, b + 0.008 - max(0.0, abs(z) - 0.50) * 1.6, z) for z in np.linspace(-0.50, 0.66, 6)] for x in np.linspace(-1.05, 0.75, 8)]); M += telo(P, 5160, 0.006, a=0.5)
    for k, x in enumerate((-0.85, -0.52, -0.18, 0.16, 0.48)):
        M += [lama(0.82 + 0.10 * (k % 2), 5170 + k, (0.12, 0.0, 0.18, 0.05, 0.0)[k], 0.040).posa((0, 0, 0), ruota((90, 0, 0))).posa((x, b + 0.030, 0.40), (0, 5 * (-1) ** k, 0)), tronco([(x, b + 0.032, 0.38), (x + 0.004, b + 0.034, 0.60)], [0.019, 0.017], 5180 + k, 6, 0.1, 0, m=PAGLIA).copia(a=0.6), tornito([(0.0, -0.008), (0.052, -0.006), (0.052, 0.006), (0.0, 0.008)], 9, 5185 + k, RAME, 0.2).posa((x, b + 0.036, 0.385), (90, 0, 0))]
    M += [tornito([(0.0, 0.085), (0.075, 0.075), (0.10, 0.035), (0.33, 0.020), (0.37, 0.0), (0.36, -0.018), (0.0, -0.02)], 20, 5190, RAME, 0.45).posa((1.28, b + 0.33, 0.42), (70, 12, 0)), tornito([(0.0, 0.07), (0.06, 0.06), (0.08, 0.03), (0.25, 0.015), (0.28, 0.0), (0.0, -0.02)], 16, 5191, TAVOLA, 0.2).posa((1.30, 0.42, 0.95), (76, -8, 0)), botte(0.72, 0.27, 5192).posa((1.72, 0.0, 1.05))]
    M += [arpione(1.70 + 0.14 * (k % 3), 5195 + k, True).posa((1.72 + 0.09 * np.sin(k * 1.5), 0.12, 1.05 + 0.09 * np.cos(k * 1.5)), (5 * np.cos(k * 1.5), 50 * k, -5 * np.sin(k * 1.5))) for k in range(4)]
    M += [tornito([(0.0, 0.24), (0.06, 0.235), (0.13, 0.17), (0.155, 0.06), (0.16, 0.0), (0.20, -0.015), (0.0, -0.01)], 14, 5200, FERRO, 0.1).posa((-1.32, b + 0.01, 0.15)), tronco([(-1.32, b + 0.24, 0.15), (-1.32, b + 0.36, 0.15)], [0.014, 0.010], 5201, 5, 0.1, 0, m=RAME)]; M += [lama(0.42, 5205 + k, 0.05, 0.030).posa((-1.10 + 0.17 * k, 2.56, 1.02), (0, 14 * (-1) ** k, 0)) for k in range(4)]; M += [corda([(-1.10 + 0.17 * k, 2.57, 1.02), (-1.10 + 0.17 * k, 2.72, 1.0)], 0.005, 5210 + k, 3, 0.2) for k in range(4)]
    M.conta("armi"); annota("lumi", "drago_banco_armi", (0.35, 2.05, 0.95)); return M.finisci(0.05, parla="banco armi")


def mazzo(l=0.4, seme=0, a=0.4):
    """Un mazzo d'erbe appeso a testa in giù: foglie lunghe legate con lo spago. Pende dall'origine."""
    rng = np.random.default_rng(seme + 1871); es = [tronco([(0, 0, 0), (0, -l * 0.30, 0)], [0.020, 0.026], seme, 5, 0.1, 0, m=PAGLIA).copia(a=0.5)]
    for k in range(9 if not borgo.leggera() else 3):
        g = 2.4 * k; apre = rng.uniform(0.10, 0.34); es.append(foglia_punta(l * rng.uniform(0.55, 0.80), l * 0.13, seme * 10 + k, float(np.clip(a + rng.uniform(-0.2, 0.2), 0, 1))).posa((0, -l * 0.26, 0), giro(1, np.degrees(g)) @ ruota((90 - np.degrees(apre), 0, 0))))
    return unisci(es)


def banco_erbe():
    """Le erbe: mazzi appesi all'antenna, ceste, vasi e il mortaio su un barchino, sotto una vela d'acquamarina."""
    M = Mucchio(); b = _barchino(M, 5300, 0.25, (0.90, 0.02)); rng = np.random.default_rng(5301)
    for k in range(9): x = -1.75 + 0.43 * k; y = float(np.interp((x + 2.25) / 4.5, [0, 0.5, 1], [2.86, 3.16, 2.98])); M += mazzo(0.42 + 0.14 * (k % 3), 5310 + k, (0.2, 0.7, 0.45)[k % 3]).posa((x, y - 0.05, -0.60), (0, 40 * k, 0))
    for k, (x, z, r, h) in enumerate(((-1.10, 0.30, 0.24, 0.20), (-0.52, 0.34, 0.22, 0.18), (0.05, 0.30, 0.24, 0.20))):
        dentro = [sasso(0.055, 5330 + 10 * k + i, 0.2).copia(m=(FOGLIA, GESSO, STOFFA)[k], a=(rng.uniform(0.2, 1.0), 0.1, 0.75)[k]).posa((0.12 * np.sin(i * 2.4) * (0.4 + 0.6 * (i % 3) / 2), h * 0.78 + 0.03 * (i % 2), 0.12 * np.cos(i * 2.4) * (0.4 + 0.6 * (i % 3) / 2)), (0, 60 * i, 0)) for i in range(9)] if not borgo.leggera() else []; M += cesta(r, h, 5320 + k, dentro).posa((x, b, z))
    for k, (x, z, h) in enumerate(((0.62, 0.34, 0.34), (0.95, 0.20, 0.44), (1.28, 0.32, 0.30), (0.78, -0.18, 0.28))): M += giara_smalto(h, 5360 + k, False).posa((x, b, z)); M += tornito([(0, h * 1.10), (h * 0.10, h * 1.08), (h * 0.36, h * 1.0), (0, h * 0.98)], 9, 5365 + k, TAVOLA, 0.2).posa((x, b, z))
    M += [tornito([(0.07, 0.0), (0.085, 0.02), (0.06, 0.05), (0.13, 0.16), (0.115, 0.165), (0.05, 0.08), (0, 0.075)], 11, 5370, PIETRA, 0.3).posa((-1.52, b, 0.05)), tronco([(-1.54, b + 0.10, 0.05), (-1.44, b + 0.30, 0.02)], [0.024, 0.017], 5371, 6, 0.2, 0, m=TAVOLA), felce(5372, 0.55, 7).posa((-1.95, 0.0, 1.05)), felce(5373, 0.40, 6).posa((1.70, 0.0, 1.0)), giara_smalto(0.62, 5374).posa((1.98, 0.0, 0.92))]
    M += zucca(0.17, 5380).posa((1.62, 0.0, 1.28)); M += zucca(0.13, 5381).posa((1.40, 0.0, 1.10), (0, 50, 0)); M.conta("erbe"); annota("lumi", "drago_banco_erbe", (0.35, 2.05, 0.95)); return M.finisci(0.05, parla="banco erbe")


def zucca(r=0.16, seme=0):
    return unisci([tornito([(0.0, 0.0), (r * 0.9, r * 0.12), (r * 1.05, r * 0.7), (r * 0.62, r * 1.35), (r * 0.42, r * 1.62), (r * 0.56, r * 2.0), (r * 0.40, r * 2.4), (r * 0.10, r * 2.55)], 13, seme, TAVOLA, 0.0, 0.03), tronco([(0, r * 2.5, 0), (r * 0.12, r * 2.85, 0)], [r * 0.10, r * 0.06], seme, 5, 0.1, 0)])


# ------------------------------------------------------------------ la sala: la rimessa della barca delle feste
def _polena(seme=0):
    """La testa in cima alla prua: il ritratto di chi dorme qui attorno, intagliato nel legno e ridipinto ogni anno. È l'unico con gli occhi aperti. Lunga un metro e mezzo, guarda +z; l'origine è sotto la gola."""
    f = os.environ.get("TIENI_PELLE", ""); f = f and os.path.join(f, "polena%s.pkl" % ("_l" if borgo.leggera() else ""))
    if f and os.path.exists(f):
        q = Pezzo(**pickle.load(open(f, "rb")))
    else:                                                                                           # la stessa formula della testa vera, a passi larghi: un minuto
        q = scolpito(lambda p: (_formula_testa(p), {"m": TAVOLA, "a": 0.12}), (-2.35, -0.2, -3.45), (2.35, 3.45, 4.05), 0.080, 1700, luce=(0.05, 0.14, 0.38), largo=0.16, seme=7)
        if f: pickle.dump({k: getattr(q, k) for k in ("p", "f", "n") + Pezzo.CAMPI}, open(f, "wb"))
    q.uv = q.p[:, [0, 2]] * 0.22; era = borgo._COPIA[0]; borgo._COPIA[0] = True
    try:
        crini = _criniera(); es = [q.copia(s=0.35)] + [x.copia(m=GESSO, a=np.clip(0.55 - 0.7 * x.b, 0, 1), uv=np.stack([x.uv[:, 0] * 0.05, (x.uv[:, 1] - CORNO) * 0.2], 1)) for x in crini[: 22 if not era else 11] if len(x.p)] + [x.copia(m=ORO, a=0.25, uv=np.stack([x.uv[:, 0] * 0.2, (x.uv[:, 1] - CORNO) * 0.2], 1)) for x in _corna() if len(x.p)]
    finally:
        borgo._COPIA[0] = era
    return unisci(es + [sfera(0.36, 7, 10, PERLA, 0.55).posa(tuple(OCCHIO * V(sx, 1, 1) - V(sx, 0, 0) * 0.02)) for sx in (-1, 1)]).posa((0, 0, 0), (0, 0, 0), 0.215)


def lume_tondo(r=0.18, seme=0, filo=0.0):
    """Un lume di carta tondo e panciuto, a spicchi (le stecche le dipinge lo shader); `filo`: appeso a tanto dal soffitto, sennò posa per terra. Il mezzo nell'origine."""
    lati, giri = (16, 9) if not borgo.leggera() else (8, 5); g = np.arange(lati + 1) * 2 * np.pi / lati; t = np.linspace(-0.93, 0.93, giri); R = r * np.sqrt(1 - t * t)[:, None] * np.ones((1, lati + 1)); P = np.stack([R * np.sin(g)[None], (0.86 * r * t)[:, None] * np.ones((1, lati + 1)), R * np.cos(g)[None]], -1)
    M_ = [borgo._griglia(P, np.stack([np.repeat((g * 12 / (2 * np.pi))[None], giri, 0), np.repeat(21.0 + 3.0 * (t[:, None] + 1), lati + 1, 1)], -1), m=LUCE, a=np.repeat((0.10 + 0.70 * np.exp(-((t + 0.15) / 0.60) ** 2))[:, None], lati + 1, 1), b=0.0, s=(seme * 0.137) % 1).orienta(lambda m: m)]
    M_ += [tornito([(0.0, 0.90 * r), (0.34 * r, 0.88 * r), (0.40 * r, 0.80 * r), (0.38 * r, 0.74 * r)], 9, seme + 1, LEGNO, 0.6), tornito([(0.38 * r, -0.74 * r), (0.42 * r, -0.86 * r), (0.0, -0.88 * r)], 9, seme + 2, LEGNO, 0.6)]
    return unisci(M_ + ([corda([(0, 0.88 * r, 0), (0, 0.88 * r + filo, 0)], 0.007, seme + 3, 4, 0.4)] if filo > 0 else []))


def tamburo_coperto(seme=0):
    """Il tamburo che dava il tempo ai remi, sotto una trapunta: farebbe troppo rumore."""
    pieghe_ = lambda g, y: 0.035 * np.sin(g * 9 + seme) * sm(0.95, 0.45, y)
    es = [tornito([(0.56, 0.26), (0.66, 0.60), (0.62, 1.10)], 16, seme, TAVOLA, 0.5), tornito([(0.80, 0.60), (0.735, 0.82), (0.70, 1.08), (0.62, 1.155), (0.30, 1.175), (0.0, 1.18)], 22, seme + 1, STOFFA, 0.25, 0.02, onda=pieghe_), tornito([(0.755, 0.76), (0.745, 0.86), (0.735, 0.95)], 22, seme + 2, STOFFA, 0.75, 0.02, onda=lambda g, y: 0.035 * np.sin(g * 9 + seme) * sm(0.95, 0.45, y) + 0.006)]
    es += [tronco([(0.50 * np.sin(g), 0.0, 0.50 * np.cos(g)), (0.46 * np.sin(g), 0.45, 0.46 * np.cos(g))], [0.055, 0.045], seme + 5 + k, 6, 0.4) for k, g in enumerate((0.6, 2.2, 3.8, 5.4))]; es += [corda([(0.745 * np.sin(g), 0.90 + 0.02 * np.sin(g * 3), 0.745 * np.cos(g)) for g in np.linspace(0, 6.2832, 19)], 0.020, seme + 9, 5, 0.3, a=0.2)]; return unisci(es)


def sala():
    """La sala: la rimessa della barca delle feste. Pende sotto l'onda, e sulla prua ha il ritratto di chi dorme qui attorno, l'unico con gli occhi aperti. Il tamburo sta sotto una trapunta; attorno ci si siede e si decide, a voce bassa."""
    M = Mucchio(); y = 0.34; T = Onda(5.05, 2.95, 3.30, 6.15, lambda u: 0.50 + 0.42 * gobba(0.0, 3.4)(u), lambda u: 0.55 * gobba(0.0, 2.7)(u)); _tetto_casa(M, T, 6000, 1, ((-4.15, 0.60, 0.85, -1), (4.15, 0.60, 0.85, 1)), 0.68, 0.56, 0.52, 1.25)
    molo(M, Giro(4.36, 2.86, 0.7), 6100, y); G = Giro(4.12, 2.42, 0.6)
    class Q:
        capi, L = G.capi, G.L
        def __call__(self, s):
            x, z, nx, nz = G(s); return x, z - 0.30, nx, nz
    fasciame(M, Q(), lambda x, z: T.sotto(np.clip(x, -T.L, T.L), z), y, 6.6, 6200, 0.29, salta=lambda x, yy, z: z > 1.6 and abs(x) < 3.39 and yy < 3.72, fermate=(G.davanti(3.40), G.davanti(-3.40))); M.conta("fasciame")
    for k in range(9): M += asse((0.44, 0.022, 2.62), 6220 + k, a=0.2 + 0.4 * ((k * 5) % 7) / 7).posa((-3.62 + 0.905 * k, y + 0.012, 0.05))
    for k in range(6):                                                                              # il muro visto da dentro: tavole larghe
        yy = y + 0.29 + 0.56 * k; M += asse((4.00, 0.29, 0.02), 6230 + k, a=0.45 + 0.1 * (k % 2)).posa((0, yy, -2.62 + 0.006 * (k % 2))); M += [asse((0.02, 0.29, 2.36), 6240 + 2 * k + i, a=0.45 + 0.1 * (k % 2)).posa((sx * (4.00 - 0.006 * (k % 2)), yy, -0.32)) for i, sx in enumerate((-1, 1))]
    for sx in (-1, 1):                                                                              # i pali della bocca, con la gomena; la trave
        cima = float(T.sotto(np.array(sx * 3.35), np.array(2.12))); M += tronco([(sx * 3.40, 0.1, 2.16), (sx * 3.36, 1.9, 2.14), (sx * 3.34, cima + 0.02, 2.12)], [0.185, 0.165, 0.150], 6250 + sx, 10, 0.35, 0.07); t = np.linspace(0, 6 * np.pi, 34)
        if not borgo.leggera(): M += tronco(np.stack([sx * 3.375 + 0.195 * np.sin(t), 1.05 + 0.062 * t / 6.283, 2.15 + 0.195 * np.cos(t)], 1).tolist(), [0.030] * 34, 6252 + sx, 5, 0.12, 0.0, ("niente", "niente"), 0.0, PAGLIA, tondo=True).copia(a=0.3)
    M += [asse((0.30, 1.72, 0.02), 6256 + i, a=0.5).posa((sx * 3.72, y + 1.70, 2.06)) for i, sx in enumerate((-1, 1))]; M += tronco([(-3.75, 3.74, 2.18), (0.0, 3.86, 2.22), (3.75, 3.74, 2.18)], [0.115, 0.125, 0.110], 6255, 9, 0.4, 0.06); M.conta("bocca")
    b = scafo(5.3, 1.18, 0.52, 6260, 5, 13, -1.0, (0.05, 0.35), 0.95, 4, 3, dipinta=(0.90, 0.05, None, 0.85)).posa((0, 0, 0), (-6.0, 0, 0)); M += b.posa((0, 1.98, 0.20)); M += _polena(6270).posa((0, 2.86, 2.92), (-4, 0, 0)); M.conta("barca e polena")
    for z in (-1.7, 1.55):                                                                            # le cinghie che la reggono
        c = 2.0 + 0.10 * z; M += corda([(-0.80, 4.60, z), (-0.62, c + 0.50, z), (-0.30, c + 0.02, z), (0.0, c - 0.05, z), (0.30, c + 0.02, z), (0.62, c + 0.50, z), (0.80, 4.60, z)], 0.024, 6275, 5, 0.3)
    M += tamburo_coperto(6280).posa((-1.95, y + 0.02, 0.95), (0, 20, 0)); M += [tronco([(-3.10, 1.62, 2.28), (-3.06, 2.10, 2.32)], [0.016, 0.018], 6290 + k, 5, 0.3).posa((0.12 * k, 0, 0), (0, 0, 0)) for k in range(2)] + [sfera(0.075, 7, 9, STOFFA, 1.0).posa((-3.10 + 0.12 * k, 1.60, 2.28)) for k in range(2)]
    M += [asse((0.62, 0.030, 0.40), 6300, a=0.25).posa((1.75, y + 0.36, 0.95)), asse((0.05, 0.16, 0.32), 6301, a=0.5).posa((1.28, y + 0.18, 0.95)), asse((0.05, 0.16, 0.32), 6302, a=0.5).posa((2.22, y + 0.18, 0.95))]; M += [tornito([(0.028, 0.0), (0.046, 0.045), (0.040, 0.045), (0, 0.02)], 8, 6305 + k, GIADA, 0.0).posa((1.40 + 0.22 * k, y + 0.392, 0.82 + 0.20 * (k % 2))) for k in range(4)]; M += tornito([(0.05, 0), (0.095, 0.05), (0.09, 0.12), (0.04, 0.155), (0.0, 0.17)], 10, 6310, RAME, 0.3).posa((1.90, y + 0.392, 1.06))
    for k, (x, z) in enumerate(((0.75, 1.10), (1.30, 1.72), (2.35, 1.70), (2.85, 0.85), (-0.65, 1.30), (-2.95, 1.75))): M += tornito([(0.25, 0.0), (0.31, 0.045), (0.26, 0.095), (0.0, 0.105)], 12, 6315 + k, STOFFA, (0.25, 0.75, 0.5, 0.0, 0.5, 0.25)[k]).posa((x, y + 0.03, z))
    M += [remo(2.6, 6325 + k).posa((-3.3 + 0.36 * k, y + 0.03, -2.38), (7, 25 * (-1) ** k, 0)) for k in range(6)]
    for k in range(7): M += [pesce(0.40 + 0.05 * (k % 3), 6335 + k, (0.25, 0.75, 0.0, 0.5)[k % 4]).posa((-2.55 + 0.85 * k, 3.30 - 0.06 * (k % 2), 2.25), (90, 90 + 12 * np.sin(k), 0)), corda([(-2.55 + 0.85 * k, 3.34 - 0.06 * (k % 2), 2.25), (-2.55 + 0.85 * k, 3.74, 2.22)], 0.005, 6345 + k, 3, 0.2)]
    M.conta("arredi")
    for sx in (-1, 1): M += perla_appesa((sx * 3.80, 3.55, 2.62), 0.185, 0.42, 6350 + sx, M, 1.2, 5.0)
    M += perla_appesa((0.95, 3.72, 0.55), 0.150, 0.75, 6352, M, 1.3, 5.0); M.lume((-0.4, 1.7, 0.9), 5.5, 2.6, 0.25); M.lume((0, 1.7, 3.1), 5.0, 0.9, 0.25)
    for k, x in enumerate((-2.35, 2.35)): M += lume_tondo(0.21, 6380 + 5 * k, 0.70).posa((x, 2.62, -1.55)); M.lume((x * 0.96, 2.10, -1.30), 5.0, 4.2, 0.22)                    # dentro, due lumi di carta appesi in fondo e uno per terra accanto al tè
    M += lume_tondo(0.17, 6390).posa((2.72, y + 0.19, 0.28)); M.lume((2.45, y + 0.42, 0.55), 3.2, 1.8, 0.15)
    for k, (sx, z) in enumerate(((1, -0.4), (-1, -0.4))): oblo(M, (sx * 4.15, 1.85, z), (sx, 0, 0), 0.42, 6360 + k)
    for k, x in enumerate((-2.2, 2.2)): oblo(M, (x, 1.85, -2.75), (0, 0, -1), 0.40, 6364 + k, 1.1)
    M.conta("lumi"); y1 = float(T(-4.7, 0.965, -0.05)[1]); M += giara_smalto(0.82, 6370).posa((-4.30, 0.0, 2.55)); catenella(M, (-4.55, y1 - 0.02, float(T(-4.7, 0.965, -0.05)[2]) - 0.02), 0.9, 6371); M += [bitta(0.62, 0.15, 6372).posa((4.12, 0.0, 2.62)), rotolo(0.34, 6373).posa((3.72, y + 0.03, 1.55)), felce(6374, 0.45).posa((-3.7, 0.0, 2.80))]
    return M.finisci(0.090, parla="sala")


# ------------------------------------------------------------------ la pagoda: il faro e la biblioteca
class Girata:
    """Un'onda che si frange di lato: `s` 1 verso destra (+x), -1 verso sinistra; `d` di quanto è spostata da quella parte. x e z sono i metri della pagoda."""
    def __init__(self, T, s, d):
        self.T, self.s, self.d = T, s, d

    def sotto(self, x, z):
        return self.T.sotto(np.clip(-self.s * np.asarray(z, float), -self.T.L, self.T.L), self.s * np.asarray(x, float) - self.d)

    def sopra(self, x, z):
        return self.sotto(x, z) + self.T.spesso

    def mette(self, M, seme, largo, passo, righe, grandi, spruzzi, senso):
        q = Mucchio(); _tetto_casa(q, self.T, seme, senso, spruzzi, largo, passo, righe, grandi, 5); M += unisci(q.pezzi).posa((self.s * self.d, 0, 0), giro(1, 90 * self.s))


def scaffale_tondo(M, c, r, seme, passo=0.36):
    """Dietro la finestra grande della biblioteca: uno scaffale a losanghe pieno di rotoli, che di notte si vede in controluce. Guarda +z."""
    c = V(*c); rng = np.random.default_rng(seme)
    for s in (-1, 1):
        for k in range(-3, 4):
            o = k * passo; h = np.sqrt(max(0.0, (r * 0.97) ** 2 - o * o))
            if h > 0.12: d, n = V(np.sqrt(0.5), s * np.sqrt(0.5), 0), V(-s * np.sqrt(0.5), np.sqrt(0.5), 0); M += listello([tuple(c + n * o - d * h), tuple(c + n * o + d * h)], 0.030, 0.045, (0, 0, 1), TAVOLA, 0.5, seme + k + 9 * s)
    if borgo.leggera(): return
    for i in range(-3, 3):
        for j in range(-3, 3):
            p = np.array([(i + 0.5) * passo, (j + 0.5) * passo]); q = V((p[0] - p[1]) * np.sqrt(0.5), (p[0] + p[1]) * np.sqrt(0.5), 0)
            if np.linalg.norm(q) < r * 0.86 and rng.random() < 0.82:
                for dx, dy in ((-0.055, -0.060), (0.055, -0.060), (0.0, 0.032))[: int(rng.integers(1, 4))]: M += tornito([(0.052, 0.0), (0.050, 0.055), (0.014, 0.055), (0.014, 0.085), (0.0, 0.085)], 7, seme + 30 + i * 7 + j, STOFFA, 0.0 if rng.random() < 0.75 else 0.75).posa(c + q + V(dx, dy, -0.012), (90, 0, 0))


def corno_nebbia(seme=0):
    """Il corno da nebbia del faro, un imbuto di bronzo lungo quanto una persona. Dentro ci hanno ficcato una coperta. La bocca verso +z."""
    P = [(0.050, -0.95), (0.060, -0.55), (0.085, -0.10), (0.135, 0.25), (0.215, 0.50), (0.345, 0.66), (0.365, 0.685), (0.335, 0.675), (0.20, 0.47), (0.12, 0.20)]; es = [tornito(P, 18, seme, RAME, 0.35, 0.0, b=[0.3, 0, 0, 0, 0.1, 0.7, 0.9, 0.4, 0, 0]).posa((0, 0, 0), (90, 0, 0)), tronco([(0, 0, -0.93), (0, -0.05, -1.05), (0, -0.02, -1.16)], [0.045, 0.040, 0.055], seme + 1, 7, 0.1, 0, m=RAME)]
    es += [tornito([(0.0, 0.10), (0.17, 0.07), (0.265, -0.02), (0.22, -0.12), (0.0, -0.16)], 13, seme + 2, STOFFA, 0.75, 0.10, onda=lambda g, y: 0.022 * np.sin(g * 5 + y * 30)).posa((0, 0.0, 0.66), (90, 0, 0))]; t, u = np.meshgrid(np.linspace(0, 1, 5), np.linspace(-1, 1, 4), indexing="ij"); es.append(telo(np.stack([0.02 + u * (0.09 + 0.05 * t), -0.10 - 0.52 * t, 0.735 + 0.03 * np.sin(t * 3) + 0.02 * np.cos(u * 4)], -1), seme + 3, 0.010, a=0.75))
    for x, z in ((-0.26, 0.05), (0.26, 0.05), (0.0, -0.70)): es.append(tronco([(x, -0.62, z * 1.5), (x * 0.25, -0.04, z)], [0.028, 0.024], seme + 5, 6, 0.4))
    return unisci(es)


def pagoda():
    """La pagoda è il faro, ed è anche la biblioteca: tre onde una sull'altra, che si frangono una di qua e una di là, e in cima una zampa di giada con la perla grande. Dietro la finestra tonda gli scaffali dei
    rotoli; i fogli umidi di nebbia stanno stesi ad asciugare sotto la prima onda; il corno da nebbia, sul ballatoio, è tappato con una coperta."""
    M = Mucchio(); y = 0.46; W1 = Girata(Onda(5.20, 4.18, 3.35, 6.05, lambda u: 0.28 + 0.66 * gobba(3.4, 4.2)(u), lambda u: 0.75 * gobba(3.2, 2.8)(u), 0.17), -1, 0.456); W2 = Girata(Onda(3.60, 2.75, 7.45, 9.40, lambda u: 0.28 + 0.66 * gobba(-2.4, 3.0)(u), lambda u: 0.55 * gobba(-2.2, 2.0)(u), 0.14), 1, 0.30); W3 = Girata(Onda(2.35, 1.76, 10.40, 11.85, lambda u: 0.32 + 0.62 * gobba(1.6, 2.0)(u), lambda u: 0.35 * gobba(1.5, 1.4)(u), 0.12), -1, 0.19)
    W1.mette(M, 5000, 0.86, 0.70, 0.80, 2.10, ((4.30, 0.60, 1.15, 0),), 1); W2.mette(M, 5030, 0.78, 0.64, 0.80, 1.80, ((-2.80, 0.60, 0.90, 0),), -1); W3.mette(M, 5060, 0.68, 0.56, 0.70, 1.45, ((1.70, 0.60, 0.68, 0),), 1); M.conta("onde")
    molo(M, Giro(4.72, 4.45, 1.0), 5100, y); M += asse((1.45, 0.115, 0.20), 5101, 0.03, 0.0, PIETRA, 0.3).posa((0.45, 0.115, 4.72)); M.conta("molo")
    G1, G2, G3 = Giro(3.80, 3.80, 0.8), Giro(2.50, 2.50, 0.6), Giro(1.60, 1.60, 0.45); banda = lambda n, i: (lambda k: 1.0 if k % n == i else 0.10)
    fasciame(M, G1, W1.sotto, y, 7.4, 5110, 0.345, lambda yy: 0.09 * sm(y, 3.4, yy), m=GESSO, riga=banda(8, 6)); fasciame(M, G2, W2.sotto, 3.55, 10.6, 5111, 0.345, lambda yy: 0.07 * sm(5.0, 9.0, yy), salta=lambda x, yy, z: yy + 0.25 < float(W1.sopra(np.array(x), np.array(z))), m=GESSO, riga=banda(8, 6)); fasciame(M, G3, W3.sotto, 7.9, 12.8, 5112, 0.345, salta=lambda x, yy, z: yy + 0.25 < float(W2.sopra(np.array(x), np.array(z))), m=GESSO, riga=banda(7, 3)); M.conta("fasciame")
    for i in range(4):                                                                              # la veranda: tavole tutto attorno, e i pali
        c, s = ((0, 1), (1, 0), (0, -1), (-1, 0))[i]
        for k in range(3 if not borgo.leggera() else 1): d = 4.02 + 0.27 * k; q = 4.45 if s else 4.22; w = 0.128 if not borgo.leggera() else 0.42; d = d if not borgo.leggera() else 4.30; M += asse((q, 0.022, w) if s else (w, 0.022, q), 5120 + 4 * k + i, a=0.2 + 0.13 * ((k * 3 + i) % 4)).posa((c * d, y + 0.012, s * min(d, 4.36)))
    for k, (x, z) in enumerate(((-4.42, 4.18), (4.42, 4.18), (-4.42, -4.18), (4.42, -4.18), (-1.05, 4.22), (1.95, 4.22))): cima = float(W1.sotto(np.array(x), np.array(z))); M += tronco([(x, 0.2, z), (x * 0.995, cima * 0.5, z), (x * 0.985, cima + 0.03, z * 0.985)], [0.160, 0.140, 0.125], 5130 + k, 9, 0.45, 0.07)
    if not borgo.leggera(): M += [tronco(np.stack([x + 0.172 * np.sin(t), 1.10 + 0.06 * t / 6.283, 4.2 + 0.172 * np.cos(t)], 1).tolist(), [0.028] * 34, 5140, 5, 0.12, 0.0, ("niente", "niente"), 0.0, PAGLIA, tondo=True).copia(a=0.3) for t in (np.linspace(0, 6 * np.pi, 34),) for x in (-1.05, 1.95)]
    M.conta("veranda"); uscio(M, 0.45, 3.86, y + 0.03, 5150, 2.05, 2.35, 4, 0.5); oblo(M, (-2.52, 3.05, 3.90), (0, 0, 1), 0.98, 5160, 1.3, False); scaffale_tondo(M, (-2.52, 3.05, 3.99), 0.98, 5170); oblo(M, (2.92, 2.05, 3.88), (0, 0, 1), 0.44, 5161)
    for k, (x, yy, z, nx, nz, r) in enumerate(((3.86, 2.05, -0.6, 1, 0, 0.50), (-3.86, 2.05, -1.9, -1, 0, 0.46), (-3.86, 2.05, 1.5, -1, 0, 0.46), (-1.2, 2.3, -3.86, 0, -1, 0.55), (0.80, 7.05, 2.56, 0, 1, 0.72), (2.56, 6.6, -0.5, 1, 0, 0.62), (0.9, 7.1, -2.56, 0, -1, 0.50), (-0.35, 10.15, 1.65, 0, 1, 0.46), (0.1, 10.1, -1.65, 0, -1, 0.36))): oblo(M, (x, yy, z), (nx, 0, nz), r, 5180 + k, 1.15, fine=k < 3)
    M.conta("finestre")                                                                              # i fogli stesi, la cassa dei rotoli, il ballatoio col corno
    M += corda([(-4.40, 3.42, -3.9), (-4.44, 3.28, 0.0), (-4.40, 3.42, 4.1)], 0.012, 5200, 4, 0.4); rng = np.random.default_rng(5201)
    for k in range(12):
        z = -3.45 + 0.625 * k; h = rng.uniform(0.55, 0.85); w = 0.23; t, u = np.meshgrid(np.linspace(0, 1, 6), np.linspace(-w, w, 4), indexing="ij"); M += al_vento(telo(np.stack([-4.42 + 0.03 * np.sin(t * 4 + k) * t, 3.40 - 0.13 * np.cos((z + u) / 4.0 * np.pi / 2) - h * t, z + u], -1), 5202 + k, 0.004, a=0.0 if k % 4 else 0.25), 0.1)
    M += [asse((0.42, 0.20, 0.24), 5220, 0.02, a=0.35).posa((3.35, y + 0.22, 4.18))] + [rotolo_carta(0.46, 0.045, 5221 + k, 0.0 if k % 3 else 0.75).posa((3.12 + 0.115 * k, y + 0.50 + 0.03 * (k % 2), 4.18), (74, 10 * np.sin(k * 2), 0)) for k in range(5)]
    by = 5.72; M += [asse((0.145, 0.022, 0.56), 5230 + k, a=0.2 + 0.1 * (k % 4)).posa((0.12 + 0.30 * k, by, 3.10)) for k in range(9)] + [tronco([(-0.10, by - 0.09, z), (1.3, by - 0.07, z), (2.72, by - 0.09, z)], [0.065, 0.070, 0.062], 5240 + int(z * 10), 7, 0.4) for z in (2.75, 3.45)]
    for k, (x, z) in enumerate(((0.05, 3.55), (1.35, 3.58), (2.62, 3.55), (2.66, 2.70))): giu_ = float(W1.sopra(np.array(x), np.array(min(z, 3.5)))); M += tronco([(x * 0.99, giu_ - 0.05, z - 0.12), (x, by, z), (x, by + 0.78, z)], [0.055, 0.050, 0.042], 5245 + k, 7, 0.4)
    M += [corda([(0.05, by + q, 3.55), (0.70, by + q - 0.07, 3.57), (1.35, by + q, 3.58), (1.98, by + q - 0.07, 3.57), (2.62, by + q, 3.55), (2.66, by + q - 0.04, 3.10), (2.66, by + q, 2.70)], 0.016, 5250, 5, 0.3) for q in (0.72, 0.38)]; M += corno_nebbia(5255).posa((1.95, by + 0.66, 3.02), (-6, 24, 0)); M.conta("corno")
    palmo_, R, o = _palmo(2000); k_ = 4.1; giu_ = V(-0.30, 14.15, 0.0) - o * k_; M += [q.posa(giu_, (0, 0, 0), k_) for q in palmo_]; M += sfera(R * k_, 17, 26, s=0.31, a=1.0).posa(giu_ + o * k_); M.conta("perla")
    c = V(-0.30, 14.15, 0.0) + V(-1.02, 0.0, 1.02); M += [asse((0.27, 0.016, 0.11), 5260, a=0.3).posa(c - V(0, 1.10, 0), (0, -45, 0)), secchio(5261).posa(c - V(0.10, 1.72, -0.12), (0, 0, 0), 0.9)] + [corda([tuple(c + V(0.19 * sx, -1.09, 0.19 * sx)), tuple(c + V(0.05 * sx, -0.2, 0.05 * sx)), tuple(c + V(0.30, 0.55, -0.30))], 0.010, 5262 + sx, 4, 0.4) for sx in (-1, 1)] + [corda([tuple(c - V(0.10, 1.10, -0.12)), tuple(c - V(0.10, 1.36, -0.12))], 0.008, 5264, 4, 0.2)]          # il seggiolino di chi la lucida
    for sx in (-1, 1): cima = float(W1.sotto(np.array(0.45 + sx * 1.85), np.array(4.55))); M += perla_appesa((0.45 + sx * 1.85, min(cima, 4.4) + 0.01, 4.62), 0.24, min(cima, 4.4) - 3.45, 5270 + sx, M, 1.5, 5.5)
    M.lume((-4.75, 2.9, 0.0), 5.0, 1.0, 0.3); M.lume(giu_ + o * k_, 7.0, 1.6, 0.9); M.lume((0.45, 2.2, 5.2), 5.0, 0.8, 0.3); M += [bitta(0.66, 0.17, 5280).posa((-1.55, 0.0, 4.72)), bitta(0.66, 0.17, 5281).posa((2.45, 0.0, 4.72)), felce(5282, 0.5).posa((-3.9, 0.0, 4.72)), felce(5283, 0.45).posa((4.4, 0.0, 4.62)), cuscino(0.4, 0.12, 5284).posa((-3.3, 0.0, 4.75)), giara_smalto(0.85, 5285).posa((4.62, 0.0, 3.2))]
    M.conta("lumi e giare"); annota("lumi", "drago_pagoda", (0.45, 3.15, 5.6)); annota("perla", "drago_pagoda", tuple(giu_ + o * k_)); return M.finisci(0.100, parla="pagoda")


# ------------------------------------------------------------------ gli elementi: la campana, l'altarino, il salice dei desideri (il davanti, +z, guarda il mezzo del villaggio)
ACQUA_FERMA = 41.0                                                                                   # il gesso con la venatura oltre i quaranta è acqua ferma (shader)
COLLO_GRU = [(0, 2.10, -0.40), (0, 2.62, -0.02), (0, 3.16, 0.06), (0, 3.60, 0.10), (0, 3.86, 0.42), (0, 3.76, 0.84), (0, 3.44, 1.08)]


class _Bronzo:
    """La superficie della campana, per stenderci i riccioli: u i metri del giro, v l'altezza."""
    L, lungo = 1.30, 1.0

    def __init__(self, prof, dove):
        self.r, self.y = np.array(prof).T; self.dove = V(*dove)

    def __call__(self, u, v, fuori=0.0):
        r = np.interp(v, self.y, self.r); g = u / 0.36; return self.dove + np.stack([(r + fuori) * np.sin(g), v + 0 * r, (r + fuori) * np.cos(g)], -1)


def campana():
    """Una prua che esce dal selciato, come una barca andata a fondo in piedi, e in cima la gru che le faceva da polena: col collo piegato tiene la campana nel becco. Il batacchio è fasciato, e la campana ha
    la sua sciarpa: nel villaggio di chi dorme non si suona."""
    M = Mucchio(); gira = (-58, 0, 0); nave = scafo(5.4, 1.95, 1.10, 9000, 6, 10, -0.30, prua=0.55, coste=4, panche=0, spesso=0.030, dipinta=(0.95, 0.15, None, None, None, None)); M += nave.posa((0, -0.10, -0.62), gira); M.conta("prua")
    # la gru: petto, collo, testa, di gesso bianco dipinto e ridipinto; le ali di tavola aperte lungo i fianchi della barca
    P, R = curva(COLLO_GRU, [0.27, 0.205, 0.125, 0.088, 0.078, 0.078, 0.066], 6); d_ = V(0, -0.70, 0.52); d_ /= np.linalg.norm(d_); testa_ = V(0, 3.50, 1.05)
    def f(p):
        d = fondi(catena(p, P, R, 0.03), ellissoide(p, (0, 2.26, -0.06), (0.275, 0.56, 0.30)), 0.14); d = fondi(d, ellissoide(p, tuple(testa_), (0.090, 0.125, 0.140)), 0.05); d = fondi(d, np.linalg.norm(np.abs(p) * V(1, 0, 0) + p * V(0, 1, 1) - (testa_ + V(0.070, 0.035, 0.050)), axis=1) - 0.034, 0.015)
        return d - 0.010 * np.cos(p[:, 1] * 34 + p[:, 2] * 20) * sm(3.0, 2.3, p[:, 1])                     # le penne del petto, a onde
    q = scolpito(lambda p: (f(p), {"m": GESSO, "a": 0.08 + 0.55 * sm(2.7, 1.9, p[:, 1])}), (-0.55, 1.6, -0.95), (0.55, 4.05, 1.40), 0.034, 2300, luce=(0.02, 0.07, 0.2), seme=9); q.uv = q.p[:, [0, 1]] * V(1, 1, 0)[:2] + 0.3; M += q
    M += [tronco([tuple(testa_ + d_ * 0.09 + V(0, 0.010, 0.014) * s), tuple(testa_ + d_ * 0.34 + V(0, 0.008, 0.012) * s), tuple(testa_ + d_ * 0.60)], [0.050, 0.030, 0.007], 9010 + s, 8, 0.10, 0.0, ("niente", "punta"), 0.0, RAME).copia(a=0.35) for s in (1, -1)]
    M += ellissoide_(testa_ + V(0, 0.095, 0.02), (0.066, 0.050, 0.095), STOFFA, 0.75, 9012)                # il berretto rosso
    for sx in (1, -1): M += sfera(0.021, 5, 8, FERRO, 0.0).posa(testa_ + V(sx * 0.088, 0.035, 0.078))
    B = np.array(curva([(0.20, 2.50, -0.20), (0.62, 2.98, -0.34), (1.02, 3.06, -0.50), (1.40, 2.80, -0.66)], [0.05] * 4, 8)[0]); w_ = np.linspace(0, 1, len(B)); osso = lambda t: V(*[np.interp(t, w_, B[:, i]) for i in range(3)])
    for sx in (1, -1):
        M += tronco([tuple(osso(t) * V(sx, 1, 1)) for t in (0, 0.3, 0.6, 1.0)], [0.066, 0.048, 0.036, 0.016], 9014 + sx, 8, 0.2, 0.0, ("niente", "punta"), 0.0, GESSO).copia(a=0.1)
        for fila, (quante, lunghe, w, dz, righe) in enumerate(((10, (0.80, 1.20, 1.02), 0.185, -0.030, 6), (9, (0.52, 0.64, 0.50), 0.170, 0.012, 5), (8, (0.33, 0.39, 0.31), 0.165, 0.048, 4))):
            for k in range(quante):
                t = (k + 0.4 * (fila % 2)) / (quante - 0.6); l = float(np.interp(t, [0, 0.6, 1], lunghe)); giu = V(0.10 + 0.95 * t ** 1.3, -1.0 + 0.42 * t ** 2, -0.34 + 0.10 * t); giu = giu / np.linalg.norm(giu) * V(sx, 1, 1); nera = fila == 0
                M += borgo.penna(l, w, 9020 + 40 * fila + k + (200 if sx < 0 else 0), righe, 0.016, 0.10, 0.45, 0.55, sfrangia=0.05, rachide=0.012 if not fila else 0.0, meta=2 if not fila else 1, m=LEGNO if nera else GESSO, a=(0.30, 1.0) if nera else (0.02, 0.42)).posa((0, 0, 0), verso(giu, (0.25 * sx, 0.30, 1.0))).posa(osso(t) * V(sx, 1, 1) + V(0, 0.035 * (fila == 2), dz))
    M.conta("gru")
    # la campana di bronzo, coi riccioli in rilievo e l'orlo a petali; dentro, il batacchio fasciato
    c = V(0, 1.42, 1.30); prof = [(0.435, 0.0), (0.418, 0.045), (0.385, 0.10), (0.360, 0.22), (0.348, 0.45), (0.330, 0.62), (0.285, 0.745), (0.180, 0.815), (0.0, 0.835)]
    lobi = lambda g, y: 0.012 * np.cos(g * 8) * sm(0.16, 0.0, y); M += tornito(prof + [(0.0, 0.74), (0.24, 0.67), (0.305, 0.45), (0.34, 0.14), (0.40, 0.0)], 32, 9100, RAME, 0.42, 0.0, onda=lobi, b=[0.9, 0.5, 0.2, 0, 0, 0.1, 0.5, 0.3, 0.2, 0, 0, 0, 0.1, 0.6]).posa(c)
    S = _Bronzo(prof, c)
    for y, r in ((0.135, 0.016), (0.60, 0.014), (0.655, 0.010)):
        w = float(np.interp(y, S.y, S.r)) + 0.004; M += tornito([(w, y - r), (w + r, y), (w, y + r)], 28, 9101, RAME, 0.25, 0.0, b=[0.1, 0.8, 0.1]).posa(c)
    for k in range(5 if not borgo.leggera() else 0): M += ricciolo(S, -1.13 + 0.452 * k, 0.36, 0.105, 1, 9110 + k, 0.006).copia(m=RAME, a=0.2)
    M += [corda([tuple(testa_ + d_ * 0.52 + V(0, 0.02, 0.0)), tuple(c + V(0, 0.98, 0)), tuple(c + V(0, 0.92, 0))], 0.017, 9120, 5, 0.2, a=0.2), tronco([(0.10 * np.cos(g), 0.80 + 0.125 * np.sin(g), 0) for g in np.linspace(0, np.pi, 8)], [0.024] * 8, 9121, 7, 0.09, 0.0, ("niente", "niente"), 0.0, RAME, tondo=True).copia(a=0.2).posa(c), corda([tuple(c + V(0, 0.70, 0)), tuple(c + V(0, 0.10, 0))], 0.012, 9122, 4, 0.3), sfera(0.105, 7, 10, STOFFA, 0.02).posa(c + V(0, 0.02, 0)), corda([tuple(c + V(0.108 * np.sin(g), 0.03 + 0.02 * np.sin(g * 2), 0.108 * np.cos(g))) for g in np.linspace(0, 6.2832, 9)], 0.010, 9123, 4, 0.2, a=0.2)]
    # la sciarpa: una striscia di vela attorno alla vita della campana, annodata, coi due capi che pendono
    if not borgo.leggera():
        g = np.linspace(0, 2 * np.pi, 25); y = np.linspace(0, 1, 4); w = lambda y_: np.interp(y_, S.y, S.r) + 0.020; yy = 0.44 + 0.17 * y[:, None] + 0.020 * np.sin(g * 2 + 0.6)[None]; r = w(yy) + 0.010 * np.sin(g * 11 + y[:, None] * 3); M += telo(np.stack([r * np.sin(g), yy, r * np.cos(g)], -1) + c, 9130, 0.010, a=0.75, doppio=False).orienta(lambda m: (m - c) * V(1, 0, 1))
        for k, (dx, l) in enumerate(((-0.05, 0.52), (0.06, 0.38))): t = np.linspace(0, 1, 6); M += al_vento(telo(np.array([[(dx + 0.045 * x * (1 + 0.5 * t_) + 0.03 * np.sin(t_ * 4 + k), 0.51 - l * t_, 0.375 + 0.05 * t_ + 0.015 * np.sin(x * 2 + t_ * 5)) for x in (-1, 0, 1)] for t_ in t]) + c, 9131 + k, 0.006, a=0.75))
        M += ellissoide_(c + V(0, 0.52, 0.375), (0.060, 0.045, 0.040), STOFFA, 0.75, 9133)
    M.conta("campana")
    # a terra: la spuma di pietra da cui esce la prua, sassi e muschio, le bitte con le gomene, il martello fasciato, la perla
    for k, (gradi, l, w) in enumerate(((16, 1.25, 0.15), (-18, 1.35, 0.16), (48, 1.10, 0.14), (-52, 1.05, 0.13), (84, 0.95, 0.12), (-88, 1.00, 0.12))):          # (l'onda che la prua si apre davanti: va in fuori, sale e si arriccia)
        g = np.radians(gradi); d = V(np.sin(g), 0, np.cos(g)); M += ciocca(strada(tuple(V(0.50 * np.sin(g), 0.02, 0.02 + 0.30 * np.cos(g))), tuple(d + V(0, 0.10, 0)), (0, 1, 0), l, (6, 6, 30, 95, 180, 250), 11), w, w * 0.45, 9200 + k, 12, 8, dritto=(0, 1, 0))
        g = np.radians(gradi); d = V(np.sin(g), 0, np.cos(g)); M += ciocca(strada(tuple(d * 0.42 + V(0, 0.04, -0.30)), tuple(d * 0.9 + V(0, 0.55, 0)), tuple(V(0, 0.3, 0) + d), l, (10, 0, 14, 60, 130, 200), 10), w, w * 0.45, 9200 + k, 11, 8, dritto=tuple(V(0, 1, 0) - d * 0.3))
    rng = np.random.default_rng(9210)
    for k in range(11): g = 2 * np.pi * (k + rng.uniform(-0.3, 0.3)) / 11; r = rng.uniform(0.95, 1.35); M += sasso(rng.uniform(0.11, 0.21), 9211 + k, rng.uniform(0.1, 0.8), 0.7).posa((r * np.sin(g), -0.01, r * np.cos(g) - 0.30))
    M += [cuscino(0.30, 0.09, 9230).posa((0.75, 0, 0.35)), cuscino(0.24, 0.08, 9231).posa((-0.95, 0, -0.75)), felce(9232, 0.46, 7).posa((-0.80, 0, 0.10)), felce(9233, 0.40, 6).posa((0.62, 0, -1.05))]
    for sx in (1, -1): b = V(sx * 1.36, 0, 0.30); M += [bitta(0.50, 0.13, 9240 + sx).posa(b), corda([tuple(b + V(0, 0.26, 0)), (sx * 1.02, 0.70, -0.18), (sx * 0.62, 1.42, -0.62)], 0.022, 9242 + sx, 5, 0.25, a=0.3)]
    M += [tronco([(1.02, 0.02, 0.92), (0.72, 0.92, 0.36)], [0.024, 0.020], 9250, 6, 0.3), ellissoide_(V(0.71, 0.98, 0.33), (0.085, 0.120, 0.085), STOFFA, 0.02, 9251), corda([tuple(V(0.71, 0.93, 0.33) + V(0.080 * np.sin(g), 0, 0.080 * np.cos(g))) for g in np.linspace(0, 6.2832, 9)], 0.009, 9252, 4, 0.2)]
    M += perla_appesa((-0.62, 1.86, 0.36), 0.13, 0.12, 9260, M, 1.35, 4.2); M += tronco([(-0.36, 1.92, -0.20), (-0.50, 1.95, 0.12), (-0.62, 1.86, 0.36)], [0.022, 0.020, 0.013], 9261, 6, 0.1, 0.0, ("niente", "punta"), 0.0, RAME).copia(a=0.3)
    M.conta("a terra"); annota("lumi", "drago_campana", (-0.70, 1.95, 2.15)); return M.finisci(0.05, parla="campana")


def ellissoide_(c, r, m, a, seme=0, giri=7, lati=11):
    q = sfera(1.0, giri, lati, m, a, s=(seme * 0.618) % 1); q = q.copia(p=q.p * V(*r)); n = q.n / V(*r); q.n = n / np.linalg.norm(n, axis=1)[:, None]; return q.posa(tuple(c))


def valva(R=1.0, conca=0.34, coste=9, righe=11, seme=0, dentro_=0.06, fuori_=0.45, alto=1.0, spessa=0.030, gesso=False):
    """Mezza conchiglia a ventaglio: la cerniera nell'origine, si apre verso +y, l'incavo guarda +z. Dentro è di madreperla, fuori di gesso, a coste."""
    if borgo.leggera(): righe, n = 5, 2 * coste + 1                                                   # (due punti per costa: la valle e il colmo)
    else: n = 4 * coste + 1
    g = np.linspace(-1.24, 1.24, n); t = np.linspace(0.03, 1, righe); on = 1.8 * np.abs(np.sin((g / 2.48 + 0.5) * np.pi * coste)) ** 0.62 - 0.8; r = R * (1 - 0.13 * (g / 1.24) ** 2)[None] * t[:, None] * (1 + 0.028 * on[None] * t[:, None] ** 3)
    x, y = r * np.sin(g)[None], r * np.cos(g)[None] * alto; giu = (x / (0.96 * R)) ** 2 + ((y - 0.50 * R * alto) / (0.52 * R * alto)) ** 2; z = conca * R * (giu - 1.0) + 0.040 * R * on[None] * (t[:, None] ** 0.8) * 0.8; P = np.stack([x, y, z], -1); k = 0.72 + 0.28 * (0.5 + 0.5 * on[None]) * np.ones_like(x)
    es = [borgo._griglia(P, np.stack([0.5 + 0 * x, 0.2 + 0.6 * t[:, None] + 0 * x], -1), m=GESSO if gesso else UOVO, a=dentro_, b=0.0, s=(seme * 0.618) % 1, k=k).orienta(V(0, 0, 1)), borgo._griglia(P - V(0, 0, spessa), np.stack([x * 2, y * 2], -1), m=GESSO, a=np.clip(fuori_ + 0.35 * np.sin(t[:, None] * 17) * 0.5 - 0.3 * t[:, None], 0, 1) + 0 * x, b=0.25 + 0.35 * on[None] * np.ones_like(x), s=0.4, k=k).orienta(V(0, 0, -1))]
    bordo = P[-1]; es.append(borgo._griglia(np.stack([bordo + V(0, 0, 0.002), bordo * (1 + spessa * 0.5 / R) - V(0, 0, spessa * 0.5), bordo - V(0, 0, spessa)], 0), np.stack([np.stack([x[-1] * 2, 0 * x[-1] + i * 0.1], -1) for i in range(3)], 0), m=GESSO, a=0.05, b=0.8, s=0.4).orienta(lambda m: m * V(1, 1, 0))); return unisci(es)


def ninfea(r=0.2, seme=0):
    """Una foglia di ninfea, col suo taglio e l'orlo che si alza."""
    g = np.linspace(0.16, 2 * np.pi - 0.16, 15) + seme; P = np.stack([np.stack([t * r * (1 + 0.05 * np.sin(g * 3)) * np.sin(g), 0.004 + (0.022 * (t > 0.95)) * (1 + 0.6 * np.sin(g * 2 + seme)) + 0 * g, t * r * np.cos(g)], -1) for t in (0.0, 0.55, 1.0)]); q = borgo._griglia(P, np.stack([np.sin(g * 9)[None] * 0.2 + 0 * P[..., 0], P[..., 2]], -1), m=FOGLIA, a=np.array([0.65, 0.35, 0.10])[:, None] + 0 * P[..., 0], b=0.0, s=(seme * 0.618) % 1).orienta(V(0, 1, 0)); return unisci([q, q.copia(f=q.f[:, ::-1].copy(), p=q.p - V(0, 0.003, 0))]) if not borgo.leggera() else q


def fior_di_loto(r=0.12, seme=0, a=0.05, petali=8):
    """Un loto di carta oleata, da mettere sull'acqua: tre giri di petali a cucchiaio, e in mezzo il lume (di notte la carta si accende, forte in mezzo e piano sulle punte)."""
    es = []; rng = np.random.default_rng(seme + 77)
    for giro_, (n, incl, l) in enumerate(((petali, 12, 1.0), (petali, 38, 0.90), (petali - 3, 64, 0.72)) if not borgo.leggera() else ((6, 20, 1.0), (5, 52, 0.8))):
        for k in range(n):
            t = np.array([0.0, 0.34, 0.72, 1.0]); w = np.array([0.16, 0.44, 0.38, 0.0]) * r; y = np.array([0, -0.02, 0.05, 0.24]) * r; P = np.stack([np.stack([x * w, y + 0.10 * r * abs(x), t * r * l], -1) for x in (-1, 0, 1)], 1); q = borgo._griglia(P, np.stack([P[..., 0] / r * 0.4, 0 * P[..., 0] + 0.15 * giro_ + (0.9 + a) * t[:, None]], -1), m=CARTA, a=0.0, b=0.1, s=0.5).orienta(V(0, 1, -0.2)); q = unisci([q, q.copia(f=q.f[:, ::-1].copy(), p=q.p - V(0, 0.002, 0))])
            es.append(q.posa((0, 0.01 + 0.012 * giro_, 0), (-incl + rng.uniform(-6, 6), 0, 0)).posa((0, 0, 0), (0, 360 * (k + 0.5 * giro_) / n + seme * 31, 0)))
    es.append(sfera(r * 0.17, 5, 8, ORO, 0.2).posa((0, r * 0.22, 0))); return unisci(es)


def barchetta(l=0.24, seme=0):
    """Una barchetta di carta piegata, col lume dentro."""
    a, h, w = l / 2, l * 0.30, l * 0.20; T = []
    for sx in (1, -1):
        T += [((-a, h, 0), (0, 0, sx * w * 0.55), (0, h * 0.85, sx * w)), ((a, h, 0), (0, h * 0.85, sx * w), (0, 0, sx * w * 0.55)), ((-a, h, 0), (-a * 0.35, 0, 0), (0, 0, sx * w * 0.55)), ((a, h, 0), (0, 0, sx * w * 0.55), (a * 0.35, 0, 0)), ((-a * 0.42, h * 0.7, sx * w * 0.25), (a * 0.42, h * 0.7, sx * w * 0.25), (0, h * 2.05, 0))]
    P = np.array(T, float).reshape(-1, 3); n = len(P) // 3; q = Pezzo(P, np.arange(3 * n).reshape(-1, 3), np.stack([P[:, 0] / l * 0.8, P[:, 1] / l * 0.5 - 0.15], 1), m=CARTA, a=0.0, b=0.3, s=(seme * 0.618) % 1, g=np.repeat(np.arange(n), 3)).orienta(lambda c: c * V(0, 0, 1) + V(0, 0.001, 0)); r_ = q.copia(f=q.f[:, ::-1].copy()); r_.n = -q.n; return unisci([q, r_])


def altarino():
    """L'altarino: la prima perla, piccola, in una conchiglia grande come una porta, su un'onda di pietra in mezzo alle ninfee. Attorno, le barchette di carta di chi ha qualcuno sul fiume."""
    M = Mucchio(); y = 0.50; M += valva(1.52, 0.30, 11, 13, 9300, 0.10, 0.45).posa((0, 0, 0), (-9, 0, 0)).posa((0, y - 0.02, -0.44)); M.conta("conchiglia")
    M += valva(1.24, 0.30, 9, 10, 9301, 0.02, 0.35, 0.98, 0.05).posa((0, 0, 0), (-90, 0, 0)).posa((0, y + 0.02, -0.52), (0, 180, 0)); M.conta("vasca")
    acqua_y = y - 0.085; g = np.linspace(0, 2 * np.pi, 25); P = np.stack([np.stack([t * 0.93 * np.sin(g), acqua_y + 0 * g, 0.10 + t * 0.545 * np.cos(g)], -1) for t in (0.0, 0.6, 1.0)]); M += borgo._griglia(P, np.stack([P[..., 0], ACQUA_FERMA + P[..., 2]], -1), m=GESSO, a=1.0, b=0.0, s=0.3).orienta(V(0, 1, 0))
    # la perla sull'onda
    o = V(0, y + 0.285, -0.08); M += sfera(0.165, 11, 18, s=0.42).posa(o); M.lume(o, 3.4, 1.7, 0.18)
    for k, (gradi, l) in enumerate(((0, 0.62), (72, 0.50), (-74, 0.52), (150, 0.44), (-146, 0.46))): g = np.radians(gradi); d = V(np.sin(g), 0, np.cos(g)); M += ciocca(strada((d[0] * 0.05, acqua_y - 0.02, -0.08 + d[2] * 0.05), tuple(V(0, 1, 0) + d * 0.35), tuple(d), l, (0, 4, 30, 90, 165, 230), 10), 0.085, 0.040, 9310 + k, 11, 8, dritto=tuple(d))
    for k, (x, z, r) in enumerate(((0.50, 0.28, 0.16), (-0.42, 0.36, 0.19), (-0.68, 0.10, 0.13), (0.18, 0.50, 0.12), (0.72, 0.02, 0.12))): M += ninfea(r, 9320 + k).posa((x, acqua_y, z))
    M += [fior_di_loto(0.135, 1, 0.02).posa((-0.40, acqua_y + 0.012, 0.35)), fior_di_loto(0.105, 2, 0.12).posa((0.70, acqua_y + 0.012, 0.04)), fior_di_loto(0.085, 3, 0.3, 7).posa((0.20, acqua_y + 0.012, 0.50))]
    M += [barchetta(0.25, 9330).posa((0.38, acqua_y, 0.42), (0, 35, 0)), barchetta(0.22, 9331).posa((-0.12, acqua_y, 0.36), (0, -60, 0)), barchetta(0.24, 9332).posa((-0.62, 0.165, 0.98), (0, 20, 0)), barchetta(0.20, 9333).posa((-0.30, 0.165, 1.10), (0, -28, 0)), barchetta(0.23, 9334).posa((0.60, 0.165, 1.00), (0, 75, 0))]
    for x, z in ((0.38, 0.42), (-0.62, 0.98), (0.60, 1.00)): M.lume((x, (acqua_y if z < 0.6 else 0.165) + 0.16, z), 0.75, 0.5, 0.06)
    M.conta("ninfee e barchette")
    # sotto: gli scogli che reggono la vasca, lo scalino consumato, muschio, canne
    rng = np.random.default_rng(9340)
    for k in range(13): g = np.radians(-158 + 316 * k / 12) ; r = 0.86 + rng.uniform(-0.08, 0.06); M += sasso(rng.uniform(0.24, 0.36), 9341 + k, rng.uniform(0.2, 0.8), 0.85).posa((r * np.sin(g) * 1.02, 0.04, 0.02 + r * np.cos(g) * 0.78))
    for k, (x0, x1) in enumerate(((-0.92, -0.33), (-0.31, 0.29), (0.31, 0.90))): z0, z1 = 0.80, 1.22 - 0.06 * (k != 1); M += pietra([(x0, z0), (x1, z0 + 0.02), (x1 - 0.02, z1), (x0 + 0.03, z1 - 0.02)], 0.165, 0.03, 9360 + k, a=borgo.tono(1 + k % 2), giu=0.1)
    M += [cuscino(0.26, 0.08, 9370).posa((1.02, 0, 0.72)), cuscino(0.22, 0.07, 9371).posa((-1.05, 0, 0.55)), felce(9372, 0.42, 7).posa((-1.02, 0, -0.35)), felce(9373, 0.38, 6).posa((1.05, 0.0, -0.25))]
    for k in range(18 if not borgo.leggera() else 8):
        sx = 1 if k % 2 else -1; b = V(sx * rng.uniform(0.80, 1.15), 0.0, rng.uniform(-1.02, -0.70)); l = rng.uniform(0.8, 1.55); q = foglia_punta(l, 0.034, 9380 + k, rng.uniform(0.15, 0.75), 0.30); q = q.copia(uv=np.stack([q.uv[:, 0] - q.uv[:, 0].mean(), 30 + 0.45 * np.linalg.norm(q.p, axis=1)], 1)); q = unisci([q, q.copia(f=q.f[:, ::-1].copy())]); M += q.posa((0, 0, 0), (-90 + rng.uniform(4, 15), 0, 0)).posa((0, 0, 0), (0, sx * rng.uniform(20, 160), 0)).posa(b)
    # la ranocchia di giada, che guarda la perla da sempre
    if not borgo.leggera():
        def rana(p):
            q = np.abs(p) * V(1, 0, 0) + p * V(0, 1, 1); d = fondi(ellissoide(p, (0, 0.060, 0.0), (0.066, 0.052, 0.085)), ellissoide(p, (0, 0.090, 0.066), (0.050, 0.036, 0.048)), 0.03); d = fondi(d, np.linalg.norm(q - V(0.032, 0.124, 0.070), axis=1) - 0.019, 0.010); d = fondi(d, ellissoide(q, (0.070, 0.034, -0.030), (0.028, 0.032, 0.052)), 0.012); return fondi(d, catena(q, *curva([(0.045, 0.060, 0.050), (0.075, 0.030, 0.070), (0.080, 0.006, 0.105)], [0.018, 0.014, 0.016], 3), 0.008), 0.012)
        r_ = scolpito(lambda p: (rana(p), {"m": GIADA, "a": 0.8}), (-0.13, -0.02, -0.12), (0.13, 0.17, 0.15), 0.0085, 520, luce=(0.004, 0.012, 0.03), seme=3); r_.uv[:, 1] = 12.0 + (r_.uv[:, 1] % 1.0) * 0.2; M += r_.posa((0.80, 0.545, 0.47), (0, 215, 0), 1.25)
    M += [tornito([(0.055, 0), (0.075, 0.04), (0.070, 0.085), (0.050, 0.10), (0.056, 0.115), (0.044, 0.105)], 11, 9390, GIADA, 0.0).posa((0.12, 0.165, 1.02))]; M.pezzi[-1].uv[:, 1] = 12.0
    for k in range(3): p0 = V(0.12 + 0.014 * (k - 1), 0.25, 1.02 + 0.01 * (k % 2)); p1 = p0 + V(0.045 * (k - 1), 0.24, 0.015 * k); M += [tronco([tuple(p0), tuple(p1)], [0.0045, 0.004], 9391 + k, 3, 0.3, 0.0, ("niente", "niente"), 0.0, LEGNO), sfera(0.007, 4, 5, LUCE, 0.6).posa(p1)]
    M.conta("scogli, canne, offerte"); annota("lumi", "drago_altarino", (0, 1.25, 0.55)); return M.finisci(0.045, parla="altarino")


def fronda_(P0, d, l, seme, quanti=13):
    """Un ramo di salice che pende: lo stelo e le foglie strette, a due a due. La venatura dice allo shader quanto è lontano da dove è attaccato (si muove col vento)."""
    rng = np.random.default_rng(seme); d = V(d[0], 0, d[2]); d /= max(np.linalg.norm(d), 1e-6); lato = V(d[2], 0, -d[0]); s = rng.random(); fuori = rng.uniform(0.10, 0.34); C = lambda t: P0 + d * fuori * (1 - np.exp(-3.2 * t)) + V(0, 1, 0) * (0.10 * np.sin(np.pi * min(t * 5, 1)) - l * t) + lato * 0.05 * np.sin(t * 5 + seme); P, F, U, A = [], [], [], []
    if borgo.leggera():
        T = np.linspace(0, 1, 4); w = np.array([0.03, 0.10, 0.11, 0.02]); Q = np.stack([np.stack([C(t) + lato * x * w_ for x in (-1, 1)]) for t, w_ in zip(T, w)]); q = borgo._griglia(Q, np.stack([np.tile([-0.4, 0.4], (4, 1)), np.repeat((30 + l * T)[:, None], 2, 1)], -1), m=FOGLIA, a=np.repeat((0.35 + 0.5 * T)[:, None], 2, 1), b=0.0, s=s); return unisci([q, q.copia(f=q.f[:, ::-1].copy())])
    T = np.array([0, 0.1, 0.35, 0.95]); Q = np.stack([np.stack([C(t) + (d * np.cos(k * 2.0944) + lato * np.sin(k * 2.0944)) * 0.007 for k in range(4)]) for t in T]); es = [borgo._griglia(Q, np.stack([np.full((4, 4), 0.3), np.repeat((30 + l * T)[:, None], 4, 1)], -1), m=FOGLIA, a=0.15, b=0.0, s=s)]; es[0] = es[0].orienta(lambda m: m - np.array([C(np.clip((P0[1] - x[1]) / l, 0, 1)) for x in m]))
    for i in range(quanti):
        t = 0.10 + 0.90 * (i + 0.5) / quanti; c = C(t); g = i * 2.4 + rng.uniform(-0.5, 0.5); v = (d * np.cos(g) + lato * np.sin(g)) * 0.62 + V(0, -0.85, 0); v /= np.linalg.norm(v); tr = np.cross(v, d * np.sin(g) - lato * np.cos(g)); tr = np.cross(v, tr); tr /= max(np.linalg.norm(tr), 1e-6); lf = rng.uniform(0.26, 0.40) * (1 - 0.35 * abs(t - 0.45)); w = 0.040; j = len(P); P += [c, c + v * lf * 0.42 + tr * w, c + v * lf, c + v * lf * 0.42 - tr * w]; F += [(j, j + 1, j + 2), (j, j + 2, j + 3)]; dd = 30 + l * t; U += [(0.0, dd), (0.3, dd + 0.1), (0.0, dd + 0.25), (-0.3, dd + 0.1)]; q_ = np.clip(0.30 + 0.55 * t + rng.uniform(-0.15, 0.15), 0, 1); A += [q_ * 0.7, q_, min(1.0, q_ * 1.25), q_]
    q = Pezzo(np.array(P), F, np.array(U), m=FOGLIA, a=np.array(A), b=0.0, s=s); q = q.orienta(lambda m: m - V(0, 3.2, 0)); return unisci(es + [q, q.copia(f=q.f[:, ::-1].copy())])


def desideri():
    """L'albero dei desideri è un salice: chi parte affida il desiderio a una conchiglia e l'appende; chi aspetta appende un pesciolino di carta. Ai piedi, la cesta delle conchiglie vuote."""
    M = Mucchio(); rng = np.random.default_rng(9500); tr = [(0.05, -0.15, 0.0), (-0.10, 0.55, 0.05), (0.10, 1.25, -0.06), (0.02, 1.95, 0.10), (-0.10, 2.60, 0.03)]; M += tronco(tr, [0.42, 0.31, 0.27, 0.25, 0.10], 9501, 14, 0.20, 0.35, ("niente", "niente"), 0.0, LEGNO, schiaccia=1.15)
    for k in range(7 if not borgo.leggera() else 3): g = 2 * np.pi * k / 7 + 0.3; d = V(np.sin(g), 0, np.cos(g)); M += tronco([tuple(d * 0.16 + V(0, 0.45, 0)), tuple(d * 0.42 + V(0, 0.14, 0)), tuple(d * rng.uniform(0.75, 1.0) + V(0.06 * np.cos(g * 3), 0.02, 0.0)), tuple(d * rng.uniform(1.05, 1.28) - V(0, 0.10, 0))], [0.16, 0.115, 0.07, 0.02], 9510 + k, 8, 0.16, 0.2, ("niente", "punta"), 0.0, LEGNO)
    rami = []
    for k in range(7):
        g = 2 * np.pi * k / 7 + rng.uniform(-0.25, 0.25); d = V(np.sin(g), 0, np.cos(g)); r = rng.uniform(1.7, 2.35); h = rng.uniform(4.3, 5.3); C = [tuple(V(0.02, 1.70 + 0.07 * (k % 4), 0.08) + d * 0.10), tuple(d * r * 0.16 + V(-0.05, 2.62 + 0.08 * (k % 3), 0.02)), tuple(d * r * 0.42 + V(0, 3.65 + 0.2 * (k % 3), 0)), tuple(d * r * 0.72 + V(0, h, 0)), tuple(d * r + V(0, h - 0.22, 0)), tuple(d * (r + 0.40) + V(0, h - 0.95, 0))]; M += tronco(C, [0.120, 0.125, 0.086, 0.055, 0.034, 0.012], 9530 + k, 8, 0.24, 0.12, ("niente", "punta"), 0.0, LEGNO); rami.append(C)
        for j in range(3):
            gg = g + (j - 1) * 0.42 + rng.uniform(-0.1, 0.1); dd = V(np.sin(gg), 0, np.cos(gg)); da = V(*C[2]) * (1 - 0.4 * j / 2) + V(*C[3]) * (0.4 * j / 2); rr = rng.uniform(0.95, 1.35) * r * 0.62; hh = h + rng.uniform(-0.25, 0.45); C2 = [tuple(da), tuple(da * V(0.45, 0.4, 0.45) + dd * rr * 0.52 + V(0, hh * 0.58, 0)), tuple(dd * rr * 0.98 + V(0, hh, 0)), tuple(dd * (rr + 0.26) + V(0, hh - 0.12, 0)), tuple(dd * (rr + 0.52) + V(0, hh - 0.62, 0))]
            if not borgo.leggera(): M += tronco(C2, [0.052, 0.040, 0.026, 0.019, 0.008], 9550 + 5 * k + j, 5, 0.26, 0.08, ("niente", "punta"), 0.0, LEGNO)
            rami.append(C2)
    M.conta("tronco e rami"); fr = []; quante = 6 if not borgo.leggera() else 3
    for i, C in enumerate(rami):
        P, _ = curva(C, [0.05] * len(C), 6); P = np.array(P); n = len(P)
        for j in range(quante):
            q = P[int(n * (0.30 + 0.69 * (j + rng.uniform(0.1, 0.9)) / quante)) if n else 0]; fuori = np.hypot(q[0], q[2]); basso = 2.25 if fuori > 1.25 else 1.75; l = max(0.7, q[1] - basso - rng.uniform(0.0, 0.9)); fr.append(fronda_(q, q * V(1, 0, 1) + V(1e-3, 0, 0), l, 9600 + 10 * i + j, int(np.clip(l * 6.0, 6, 15))))
    F = unisci(fr); mezzo = V(0, 3.7, 0); n = (F.p - mezzo) * V(0.55, 0.9, 0.55); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-6)[:, None]; F.n = 0.25 * F.n + 0.80 * n + V(0, 0.18, 0); F.n /= np.linalg.norm(F.n, axis=1)[:, None]; M += F; M.conta("fronde")
    # i desideri: conchiglie e pesciolini di carta, su spaghi di lunghezze diverse
    for k in range(16 if not borgo.leggera() else 6):
        g = 2 * np.pi * k * 0.381966 + 0.5; r = 0.55 + 0.80 * ((k * 0.618) % 1.0); y = 1.62 + 0.95 * ((k * 0.7548) % 1.0); o = V(r * np.sin(g), y, r * np.cos(g)); su = 3.6 + 0.6 * ((k * 0.37) % 1); M += corda([tuple(o), tuple(V(o[0] * 1.02, su, o[2] * 1.02))], 0.0045, 9700 + k, 3, 1.2, a=0.2) if not borgo.leggera() else borgo.vuoto()
        if k % 2: M += valva(0.105, 0.30, 5, 4, 9700 + k, 0.35, 0.25, 0.95, 0.006).posa((0, 0, 0), (180, 0, 0)).posa((0, 0, 0), (0, np.degrees(g) + 180 * (k % 4 == 1), 0)).posa(o + V(0, 0.0, 0))
        else: M += pescetto(0.24, 9720 + k, (0.25, 0.75, 0.0, 0.5)[(k // 2) % 4]).posa(o - V(0, 0.06, 0), (0, np.degrees(g) + 70, 6 * np.sin(k)))
    M.conta("desideri")
    M += [sasso(rng.uniform(0.10, 0.20), 9740 + k, rng.uniform(0.1, 0.8)).posa((rng.uniform(0.95, 1.3) * np.sin(g), 0, rng.uniform(0.95, 1.3) * np.cos(g))) for k, g in enumerate(np.linspace(0.3, 6.0, 9))]; M += [cuscino(0.34, 0.10, 9750).posa((-0.55, 0, 0.50)), cuscino(0.28, 0.09, 9751).posa((0.55, 0, -0.45)), felce(9752, 0.40, 6).posa((-0.72, 0, -0.42))]
    M += [cesta(0.24, 0.22, 9760, [valva(0.075, 0.32, 5, 4, 9761 + i, 0.05, 0.35, 0.95, 0.006).posa((0, 0, 0), (-70 + 25 * (i % 3), 50 * i, 0)).posa((0.10 * np.sin(i * 2.4), 0.19 + 0.02 * (i % 2), 0.10 * np.cos(i * 2.4))) for i in range(7)]).posa((0.80, 0, 0.88)), pennello(0.30, 9770, True).posa((0.52, 0.30, 1.02), (0, 0, 0))] if not borgo.leggera() else [cesta(0.24, 0.22, 9760).posa((0.80, 0, 0.88))]
    M += pietra([(0.30, 0.86), (0.62, 0.90), (0.60, 1.16), (0.28, 1.12)], 0.16, 0.03, 9771, a=borgo.tono(2)); M += tornito([(0.030, 0), (0.042, 0.02), (0.040, 0.045), (0.026, 0.05), (0.0, 0.04)], 9, 9772, FERRO, 0.0).posa((0.40, 0.16, 1.00))
    p = V(*rami[0][1]); a = V(0.62, 3.05, 0.72); M += perla_appesa(tuple(a), 0.15, 0.55, 9780, M, 1.35, 4.6); M += tronco([(-0.05, 2.45, 0.08), (0.28, 2.95, 0.36), tuple(a)], [0.085, 0.052, 0.022], 9781, 7, 0.2, 0.1, ("niente", "punta"), 0.0, LEGNO)
    M.conta("ai piedi"); annota("lumi", "drago_desideri", (0.80, 2.15, 1.05)); return M.finisci(0.06, parla="desideri")


def pescetto(l=0.24, seme=0, a=0.25):
    """Un pesciolino di carta piegata, appeso per la schiena: il muso verso +x, si muove col vento."""
    k = l; X = [(0.50, 0.0), (0.22, 0.17), (-0.12, 0.12), (-0.26, 0.02), (-0.50, 0.16), (-0.44, 0.0), (-0.50, -0.16), (-0.26, -0.02), (-0.12, -0.13), (0.22, -0.17)]; T = [(0, 1, 9), (1, 2, 8), (1, 8, 9), (2, 3, 7), (2, 7, 8), (3, 4, 5), (3, 5, 7), (5, 6, 7)]; es = []
    for v in (1, -1):
        P = np.array([(x * k, y * k + 0.06, v * (0.004 + 0.045 * k * (abs(y) < 0.05) * (abs(x) < 0.45))) for x, y in X]); es.append(Pezzo(P, T, np.stack([P[:, 0] * 2, 30.10 + 0.6 * np.abs(P[:, 0])], 1), m=STOFFA, a=a, b=0.2, s=(seme * 0.618) % 1).orienta(V(0, 0, v)))
    return unisci(es)


# ------------------------------------------------------------------ ai piedi del drago: le cose della gente di barca, appoggiate alla pancia (l'origine a terra contro la pancia, +z verso il villaggio)
def mucchio_a():
    """Una barca tirata in secco su un fianco, coi remi e la gomena."""
    M = Mucchio(); M += scafo(3.5, 1.15, 0.52, 9800, 5, 11, dipinta=(0.15, 0.85, None, None, None), coste=4).posa((0, 0, 0), (0, 0, 104)).posa((0.10, 0.60, 0.16), (0, 90, 0)); M.conta("barca")
    for k, (x, z, gira_) in enumerate(((2.02, 0.50, 8), (2.24, 0.40, -6))): M += remo(2.2, 9810 + k).posa((0, 0, 0), (-13 + 3 * k, 0, gira_)).posa((x, 0.02, z))
    M += [rotolo(0.33, 9820, 4).posa((1.35, 0, 0.62)), bitta(0.46, 0.12, 9821, 2).posa((-1.72, 0, 0.55)), corda([(-1.72, 0.22, 0.62), (-1.50, 0.06, 0.66), (-1.30, 0.42, 0.42)], 0.018, 9822, 5, 0.18, a=0.3), secchio(9823).posa((-2.12, 0, 0.62), (0, 40, 0)), cuscino(0.30, 0.09, 9824).posa((0.55, 0, 0.60)), felce(9825, 0.40, 6).posa((-2.05, 0, 0.12)), felce(9826, 0.34, 6).posa((1.62, 0, 0.02))]
    M.conta("attorno"); return M.finisci(0.05, parla="mucchio a")


def mucchio_b():
    """Le reti ad asciugare fra due pali, coi galleggianti; le nasse una sull'altra, l'ancora."""
    M = Mucchio(); pali = ((-1.35, 1.95), (1.05, 1.80))
    for k, (x, h) in enumerate(pali): M += tronco([(x, -0.1, 0.42), (x + 0.04, h * 0.5, 0.36), (x - 0.02, h, 0.30)], [0.062, 0.054, 0.046], 9830 + k, 8, 0.4, 0.12, ("niente", "taglio"))
    M += tronco([(-1.55, 1.84, 0.32), (-0.15, 1.78, 0.33), (1.28, 1.70, 0.30)], [0.034, 0.038, 0.030], 9832, 7, 0.4)
    if not borgo.leggera(): rete(M, [(-1.30, 1.84, 0.36), (0.98, 1.72, 0.36), (0.72, 0.22, 0.72), (-1.10, 0.30, 0.74)], 9, 6, 9833, 0.0075, 0.10, 0.22)
    else: M += telo(np.array([[(-1.30 + 2.28 * u + 0.06 * np.sin(v * 9), 1.84 - 0.12 * u - 1.5 * v, 0.36 + 0.37 * v) for u in (0, 0.33, 0.66, 1)] for v in (0, 0.5, 1)]), 9833, 0.01, m=PAGLIA, a=0.5)
    for k, u in enumerate(np.linspace(0.05, 0.95, 6)): M += sfera(0.055, 6, 9, (STOFFA, GESSO)[k % 2], (0.75, 0.1)[k % 2]).posa((-1.12 + 1.86 * u, 0.24 + 0.03 * np.sin(k * 2.0), 0.76))
    M.conta("reti"); M += [nassa(0.86, 0.24, 9840).posa((0, 0, 0), (0, 0, 84)).posa((2.10, 0.24, 0.52), (0, 14, 0)), cesta(0.25, 0.24, 9842, [valva(0.07, 0.3, 5, 4, 9843 + i, 0.05, 0.35, 0.95, 0.006).posa((0, 0, 0), (-70 + 25 * (i % 3), 50 * i, 0)).posa((0.10 * np.sin(i * 2.4), 0.20, 0.10 * np.cos(i * 2.4))) for i in range(5)]).posa((-1.86, 0, 0.55)), sasso(0.17, 9850, 0.4).posa((-0.45, 0, 0.82)), cuscino(0.26, 0.08, 9851).posa((0.30, 0, 0.62)), felce(9852, 0.38, 6).posa((-2.10, 0, 0.10))]
    M.conta("nasse"); return M.finisci(0.05, parla="mucchio b")


def mucchio_c():
    """Le giare dell'acqua piovana, una botte, le zucche; e per terra, davanti, la ciotola che qualcuno riempie ogni sera a chi dorme."""
    M = Mucchio(); M += [giara_smalto(0.95, 9860).posa((-0.75, 0, 0.42)), giara_smalto(0.70, 9861).posa((-0.10, 0, 0.62)), giara_smalto(0.52, 9862, False).posa((-1.32, 0, 0.66)), botte(0.78, 0.31, 9863).posa((0.62, 0, 0.36)), tornito([(0.0, 0.80), (0.33, 0.80), (0.335, 0.83), (0.0, 0.835)], 14, 9864, TAVOLA, 0.4).posa((0.62, 0, 0.36))]
    M += [zucca(0.17, 9865).posa((0.60, 0.835, 0.34)), zucca(0.14, 9866).posa((1.12, 0.0, 0.62), (0, 60, 0)), zucca(0.11, 9867).posa((1.34, 0.0, 0.46), (0, 10, 0)), cuscino(0.30, 0.09, 9868).posa((1.22, 0, 0.24)), felce(9869, 0.44, 7).posa((-1.72, 0, 0.18)), sasso(0.16, 9870, 0.5).posa((0.22, 0, 0.92))]
    M += [tornito([(0.06, 0), (0.07, 0.02), (0.14, 0.075), (0.132, 0.08), (0.05, 0.03), (0, 0.028)], 13, 9871, GIADA, 0.0).posa((0.30, 0, 1.06)), tornito([(0.118, 0.066), (0.07, 0.10), (0.0, 0.112)], 10, 9872, GESSO, 0.0).posa((0.30, 0, 1.06)), fior_di_loto(0.085, 5, 0.15, 7).posa((0.52, 0.01, 1.02))]; M.pezzi[-3].uv[:, 1] = 12.0
    M.conta("giare"); return M.finisci(0.05, parla="mucchio c")


# ------------------------------------------------------------------ quello che è cresciuto addosso a chi dorme da tanto, e quello che gli portano
def pino():
    """Un pino piegato dal vento di fiume: ha messo le radici fra le scaglie, tanto è che il drago non si muove. L'origine è sul filo della schiena, il vento viene da -x."""
    M = Mucchio(); rng = np.random.default_rng(9900); tr = [(0.0, -0.50, 0.0), (-0.12, 0.30, 0.02), (0.16, 0.98, 0.10), (0.62, 1.52, 0.02), (0.72, 2.12, -0.12), (1.20, 2.62, -0.06)]; M += tronco(tr, [0.26, 0.20, 0.155, 0.120, 0.085, 0.040], 9901, 11, 0.20, 0.45, ("niente", "punta"), 0.0, LEGNO)
    for k in range(5 if not borgo.leggera() else 0): g = 2 * np.pi * k / 5 + 0.5; d = V(np.sin(g), 0, np.cos(g)); M += tronco([tuple(d * 0.10 + V(0, 0.32, 0)), tuple(d * 0.34 + V(0, 0.06, 0)), tuple(d * 0.74 + V(0, -0.10 - 0.30 * abs(d[2]), 0)), tuple(d * 1.10 + V(0, -0.30 - 0.62 * abs(d[2]), 0))], [0.105, 0.080, 0.050, 0.014], 9902 + k, 7, 0.18, 0.25, ("niente", "punta"), 0.0, LEGNO)
    palchi = []
    for k, (a, b, r) in enumerate((((0.05, 0.80, 0.08), (-0.80, 1.28, 0.42), 0.62), ((0.45, 1.34, 0.05), (1.46, 1.42, 0.50), 0.74), ((0.66, 1.62, 0.0), (0.10, 2.02, -0.66), 0.60), ((0.74, 2.10, -0.10), (1.86, 2.10, -0.42), 0.70), ((0.72, 2.12, -0.10), (0.18, 2.62, 0.28), 0.56), ((1.10, 2.56, -0.06), (1.42, 2.86, -0.04), 0.66))):
        a, b = V(*a), V(*b); M += tronco([tuple(a), tuple((a + b) / 2 + V(0, 0.10, 0)), tuple(b)], [0.070, 0.048, 0.020], 9910 + k, 6, 0.2, 0.3, ("niente", "punta"), 0.0, LEGNO); palchi.append((b, r))
    # le chiome a nuvola: ciuffi d'aghi fitti su un guscio piatto
    for k, (c, r) in enumerate(palchi):
        lati, giri = (13, 5) if not borgo.leggera() else (7, 3); g = np.arange(lati + 1) * 2 * np.pi / lati; t = np.linspace(-0.55, np.pi / 2, giri); bordo = 1 + 0.14 * np.sin(3 * g + k) + 0.09 * np.sin(5 * g + 2 * k); w_ = 0.90 if not borgo.leggera() else 1.05; P = np.stack([r * w_ * (np.cos(t)[:, None] * bordo[None]) * np.sin(g)[None] * 1.12, np.repeat((r * w_ * 0.40 * np.sin(t))[:, None], lati + 1, 1) + 0.05 * np.sin(4 * g + t[:, None] * 5) * r, r * w_ * (np.cos(t)[:, None] * bordo[None]) * np.cos(g)[None]], -1); q = borgo._griglia(P, np.stack([P[..., 0] * 3 + 0.3, P[..., 2] * 3], -1), m=FOGLIA, a=np.clip(0.02 + 0.30 * np.sin(np.clip(t, 0, 2))[:, None] + 0 * P[..., 0], 0, 1), b=0.0, s=rng.random()).orienta(lambda m: m - V(0, -0.1, 0)); M += q.posa(tuple(c + V(0, 0.05, 0)))
        for j in range(46 if not borgo.leggera() else 0):
            gg = j * 2.399963; h = 1 - (j + 0.5) / 46 * 1.20; rr = np.sqrt(max(0.0, 1 - max(h, 0.0) ** 2)); d = V(rr * np.sin(gg) * 1.12, h * 0.40, rr * np.cos(gg)); o = c + V(0, 0.05, 0) + d * r * 0.94; v = d * V(1, 2.2, 1); v /= np.linalg.norm(v); Q, F, U, A = [], [], [], []; tr_ = np.cross(v, V(0.3, 0.9, 0.2)); tr_ /= np.linalg.norm(tr_); bi = np.cross(v, tr_)
            for i in range(5): a_ = 2 * np.pi * i / 5 + j; la = tr_ * np.cos(a_) + bi * np.sin(a_); x = len(Q); lun = r * rng.uniform(0.24, 0.36); pe = np.cross(v, la); Q += [o - la * 0.02 + pe * 0.042 - v * 0.05, o - la * 0.02 - pe * 0.042 - v * 0.05, o + v * lun * 0.55 + la * lun * 0.80]; F += [(x, x + 1, x + 2)]; U += [(0.2, 0), (-0.2, 0), (0.0, 0.2)]; A += [0.10, 0.10, 0.62]
            q = Pezzo(np.array(Q), F, np.array(U), m=FOGLIA, a=np.array(A) + rng.uniform(-0.05, 0.1), b=np.tile([0.0, 0.0, 0.5], len(F)), s=rng.random()); q = q.orienta(V(0, 1, 0)); q = unisci([q, q.copia(f=q.f[:, ::-1].copy())]); q.n = np.repeat((d * V(1, 1.5, 1) / np.linalg.norm(d * V(1, 1.5, 1)))[None], len(q.p), 0); M += q
    M += [cuscino(0.42, 0.10, 9950).posa((0.30, 0.02, 0.12)), cuscino(0.34, 0.09, 9951).posa((-0.38, 0.0, -0.16)), felce(9952, 0.40, 6).posa((-0.34, 0.03, 0.20))]; M += perla_appesa((-0.62, 1.20, 0.34), 0.10, 0.34, 9953, M, 0.9, 2.6); M.conta("pino"); return M.finisci(0.05, terra=False, parla="pino")


def offerte():
    """Quello che la gente lascia davanti al muso, la sera: ciotole di riso, fiori di loto, una bacchetta d'incenso, barchette di carta accese. Niente di alto: ci si inchina."""
    M = Mucchio(); rng = np.random.default_rng(9960); M += pietra([(-0.62, -0.30), (0.02, -0.36), (0.60, -0.26), (0.64, 0.24), (0.05, 0.34), (-0.58, 0.26)], 0.10, 0.03, 9961, a=borgo.tono(1), giu=0.06)
    for k, (x, z, r) in enumerate(((-0.32, -0.04, 1.0), (0.28, 0.06, 0.85), (0.02, 0.62, 0.9))):
        y = 0.10 if z < 0.3 else 0.0; q = tornito([(0.06, 0), (0.07, 0.02), (0.14, 0.075), (0.132, 0.08), (0.05, 0.03), (0, 0.028)], 13, 9962 + k, GIADA, 0.0); q.uv[:, 1] = 12.0; M += [q.posa((x, y, z), (0, 0, 0), r), tornito([(0.118, 0.066), (0.07, 0.10), (0.0, 0.112)], 10, 9966 + k, GESSO, 0.0).posa((x, y, z), (0, 0, 0), r)]
    M += [fior_di_loto(0.12, 11, 0.02).posa((-0.02, 0.105, 0.12)), fior_di_loto(0.10, 12, 0.25).posa((0.46, 0.105, -0.10)), fior_di_loto(0.09, 13, 0.1, 7).posa((-0.70, 0.01, 0.46))]
    for k, (x, z, g_) in enumerate(((-0.52, 0.78, 20), (0.52, 0.66, -50), (0.88, 0.16, 75), (-0.95, 0.10, 10), (0.16, 0.98, 100))): M += barchetta(0.23, 9970 + k).posa((x, 0.005, z), (0, g_, 0)); M.lume((x, 0.17, z), 0.8, 0.45, 0.06)
    q = tornito([(0.055, 0), (0.075, 0.04), (0.070, 0.085), (0.050, 0.10), (0.056, 0.115), (0.044, 0.105)], 11, 9980, GIADA, 0.0); q.uv[:, 1] = 12.0; M += q.posa((-0.02, 0.10, -0.16))
    for k in range(3): p0 = V(-0.02 + 0.014 * (k - 1), 0.19, -0.16); p1 = p0 + V(0.045 * (k - 1), 0.24, 0.015 * k); M += [tronco([tuple(p0), tuple(p1)], [0.0045, 0.004], 9981 + k, 3, 0.3, 0.0, ("niente", "niente"), 0.0, LEGNO), sfera(0.007, 4, 5, LUCE, 0.6).posa(p1)]
    M.conta("offerte"); return M.finisci(0.04, parla="offerte")


# ------------------------------------------------------------------ sopra la piazza e lungo la strada
FILO = 29.0                                                                                          # quanto è lungo nel file: i fili veri si allungano nel nodo


def filo():
    """Il filo teso fra le creste di due tetti, con le perle piccole; i pesci di carta sono forme a parte (`appesi`), che nuotano ognuno per conto suo."""
    M = Mucchio(); t = np.linspace(-1, 1, 27); y = lambda t: -1.15 * (1 - t * t); M += corda([(FILO / 2 * q, float(y(q)), 0.05 * np.sin(q * 7)) for q in t], 0.017, 9500, 5, 0.8, a=0.25)
    for k, u in enumerate(np.linspace(-0.90, 0.90, 11)): M += perla_appesa((FILO / 2 * u, float(y(u)), 0.05 * np.sin(u * 7)), (0.075, 0.095, 0.065)[k % 3], (0.10, 0.22, 0.16)[k % 3], 9510 + k, M, 0.5, 1.6, rete=False)
    annota("appesi", "drago_filo", *[(round(FILO / 2 * u, 3), round(float(y(u)), 3), m) for u, m in ((-0.80, 1.05), (-0.62, 0.80), (-0.43, 1.15), (-0.13, 0.90), (0.10, 1.20), (0.29, 0.85), (0.56, 1.10), (0.76, 0.95))])
    M.conta("filo"); return M.finisci(0.05, terra=False, parla="filo")


def pesce_lume():
    """Un pesce di carta col lume dentro, grande come un gatto: nuota verso +x, appeso per la schiena a uno spago. L'origine è in mezzo al corpo; il filo sta mezzo metro più su."""
    s = np.array([0.0, 0.05, 0.12, 0.21, 0.32, 0.44, 0.56, 0.66, 0.74]); hv = np.array([0.060, 0.105, 0.145, 0.172, 0.178, 0.152, 0.108, 0.066, 0.046]); hl = np.array([0.050, 0.082, 0.110, 0.122, 0.120, 0.098, 0.064, 0.034, 0.020]); lati = 12; g = np.arange(lati + 1) * 2 * np.pi / lati; x0 = 0.40; M = Mucchio()
    P = np.stack([np.repeat((x0 - s)[:, None], lati + 1, 1), hv[:, None] * np.cos(g)[None] + (0.012 * np.sin(s * 7))[:, None], hl[:, None] * np.sin(g)[None]], -1); u = np.where(g > np.pi + 1e-6, g - 2 * np.pi, g) / np.pi; u[0], u[-1] = 0.0, 0.0
    def carta_(P, uv, verso):
        return borgo._griglia(np.asarray(P, float), np.asarray(uv, float), m=CARTA, a=0.0, b=0.0, s=0.5, k=1.0).orienta(verso)
    for i in range(0, lati, 6):                                                                       # (due metà: la venatura gira in su da una parte e in giù dall'altra)
        j = slice(i, i + 7); w = np.abs(np.linspace(0, 1, 7)) if i == 0 else np.linspace(1, 0, 7); M += carta_(P[:, j], np.stack([np.repeat(((1 if i == 0 else -1) * w)[None], len(s), 0), np.repeat((10 + s)[:, None], 7, 1)], -1), lambda m: m * V(0, 1, 1))
    for v in (1, -1):                                                                                  # le pinne: carta doppia
        d = V(0, 0, 0.0035 * v); z = 0.0
        M += carta_([[(x0 - q - b * (abs(a) - 0.10) * 0.95, 0.004 + a * b, z) for a in (-0.21, -0.12, 0.0, 0.12, 0.21)] if b else [(x0 - q, a, z) for a in (-0.040, -0.020, 0.0, 0.020, 0.040)] for q, b in ((0.72, 0.0), (0.84, 0.72), (0.98, 1.0))] + d, [[(k * 0.5, 10 + q) for k in (-1, -0.5, 0, 0.5, 1)] for q in (0.72, 0.86, 1.0)], V(0, 0, v))
        M += carta_([[(x0 - q, 0.150 - 0.02 * (q > 0.4), z), (x0 - q - 0.05, 0.150 + h, z)] for q, h in ((0.20, 0.02), (0.28, 0.115), (0.38, 0.105), (0.50, 0.040))] + d, [[(0.05, 10 + q), (0.45, 10.73 + 0.1 * i)] for i, q in enumerate((0.20, 0.28, 0.38, 0.50))], V(0, 0, v))
        for lato in (1, -1):
            M += carta_([[(x0 - q, -0.060, lato * 0.100), (x0 - q - 0.09, -0.060 - h, lato * (0.110 + h * 1.1))] for q, h in ((0.17, 0.05), (0.23, 0.13), (0.29, 0.07))] + V(0, 0.003 * v, 0.003 * v * lato), [[(0.3, 10.73), (0.6, 10.95)]] * 3, V(0, 0.7 * v, 0.7 * v * lato))
    M += tornito([(0.052, -0.006), (0.066, 0.0), (0.052, 0.008), (0.046, 0.0)], 12, 9600, PAGLIA, 0.2).posa((x0 + 0.004, 0, 0), (0, 0, 90), (1, 1, 0.85)); M += corda([(0.09, 0.175, 0), (0.09, 0.50, 0)], 0.005, 9601, 3, 0.4); M += corda([(0.24, 0.150, 0), (0.09, 0.30, 0), (-0.05, 0.168, 0)], 0.004, 9602, 3, 0.4)
    M.conta("pesce"); return M.finisci(0.05, terra=False, togli=False, parla="pesce")


def _strada_z(z):
    return float(np.interp(z, [40, 44, 48, 52, 56, 60, 64, 68, 72, 76], [0, 0.75, 2, 3.25, 4.5, 5.5, 6.75, 7.75, 8.75, 9.5]))      # dove passa il mezzo della strada (shared/world.js, roadDistance)


def _rotta(c, rng, passo=0.075, quanto=0.013):
    """Il contorno di una pietra rotta: uno spigolo mangiato, i lati a schegge."""
    c = np.array(c, float); n = len(c); m = c.mean(0); k = rng.integers(n); c[k] += (m - c[k]) * rng.uniform(0.18, 0.38); r = []
    for i in range(n):
        d = c[(i + 1) % n] - c[i]; l = max(np.hypot(*d), 1e-6); q = max(1, int(round(l / passo))); r += [c[i] + d * (h + (rng.uniform(-0.25, 0.25) if h else 0)) / q + np.array([-d[1], d[0]]) / l * (rng.uniform(-1, 1) * quanto if h else 0) for h in range(q)]
    return np.array(r)


def _lastre(M, contorni, alti, toni, seme):
    """Pietre del selciato affondate nella strada: ognuna pende da una parte. La venatura oltre i quaranta metri dice allo shader che ci è salita sopra la terra."""
    rng = np.random.default_rng(seme)
    for i, (c, h, k) in enumerate(zip(contorni, alti, toni)):
        m = c.mean(0); o = pietra(c - m, h, 0.020, seme + i, a=borgo.tono(k), bomba=0.006, giu=0.07, semplice=i > 1).posa((m[0], 0, m[1]), (rng.uniform(-3.4, 3.4), 0, rng.uniform(-3.4, 3.4))); o.uv = o.p[:, [0, 2]] + np.array([0.0, 41.0]); M += o


def piantaggine(r=0.11, seme=0, foglie=6):
    """Le foglie larghe e basse che crescono dove si cammina: una rosetta schiacciata a terra."""
    rng = np.random.default_rng(seme); return unisci([foglia_punta(r * rng.uniform(0.75, 1.15), r * 0.24, seme + k, rng.uniform(0.05, 0.35), 0.10).posa((0, 0.012, 0), (rng.uniform(-16, -4), 360 * k / foglie + rng.uniform(-16, 16), 0)) for k in range(foglie)])


def passo_():
    """Una pezza del vecchio selciato rimasta in mezzo alla strada: una lastra spaccata e i ciottoli attorno, quasi sepolti. Un disegno per tutte (`passi`: x, z, giro), sempre più rade verso il fiume."""
    rng = np.random.default_rng(9700); c = []; z = 48.6; k = 0
    while z < 71:
        c.append((round(_strada_z(z) + (-1) ** k * rng.uniform(0.3, 1.5), 3), round(z, 3), round(rng.uniform(0, 6.28), 3))); z += np.interp(z, [48, 72], [1.3, 3.6]) * rng.uniform(0.75, 1.25); k += 1
    annota("passi", "drago_passo", *c); M = Mucchio(); g = np.arange(7) * 2 * np.pi / 7 + rng.uniform(-0.22, 0.22, 7); r = rng.uniform(0.36, 0.52, 7); semi = [(0.0, 0.0)] + [(q * np.sin(a) * 1.15, q * np.cos(a)) for q, a in zip(r, g)]
    g2 = np.arange(12) * 2 * np.pi / 12 + rng.uniform(-0.15, 0.15, 12); r2 = rng.uniform(0.66, 0.84, 12); semi += [(q * np.sin(a) * 1.15, q * np.cos(a)) for q, a in zip(r2, g2)] + [(1.24 * np.sin(a), 1.08 * np.cos(a)) for a in np.arange(16) * 2 * np.pi / 16]      # (l'ultimo giro fa solo da confine)
    v = borgo.celle(np.array(semi), 0.036); mezza = [_rotta(x, rng) for x in borgo.spezza(v[0], rng, 0.020)]; fuori_ = [_rotta(v[i], rng, 0.09, 0.010) for i in (1, 2, 3, 5, 6, 7, 9, 10, 14, 18) if v[i] is not None]
    _lastre(M, mezza + fuori_, [0.034, 0.020] + list(rng.uniform(0.006, 0.026, len(fuori_))), [1, 1, 2, 3, 1, 2, 4, 1, 3, 0, 2, 2][:2 + len(fuori_)], 9710); buco = V(semi[4][0], 0, semi[4][1]); fra = lambda *k: V(np.mean([semi[i][0] for i in k]), 0, np.mean([semi[i][1] for i in k])) * 1.08
    M += [piantaggine(0.13, 9730).posa(buco), piantaggine(0.09, 9731, 5).posa(fra(6, 7, 14)), cuscino(0.085, 0.042, 9732).posa(fra(0, 1, 7)), cuscino(0.075, 0.040, 9733).posa(fra(0, 3, 2)), cuscino(0.10, 0.045, 9734).posa(buco * 1.45)]
    M.conta("pezza"); return M.finisci(0.04, parla="passo: %d" % len(c))


def passo_b():
    """Due pietre sole, una grande e una piccola: fra una pezza e l'altra."""
    rng = np.random.default_rng(9750); c = []; z = 50.0; k = 1
    while z < 74:
        c.append((round(_strada_z(z) + (-1) ** k * rng.uniform(0.2, 1.7), 3), round(z, 3), round(rng.uniform(0, 6.28), 3))); z += np.interp(z, [49, 74], [0.9, 2.3]) * rng.uniform(0.7, 1.3); k += 1
    annota("passi", "drago_passo_b", *c); M = Mucchio(); g = np.linspace(0, 2 * np.pi, 7)[:-1] + rng.uniform(-0.25, 0.25, 6); a_ = np.stack([0.27 * np.sin(g), 0.20 * np.cos(g)], 1); b_ = np.stack([0.11 * np.sin(g[::2] + 0.4), 0.09 * np.cos(g[::2] + 0.4)], 1) + np.array([0.33, 0.16])
    _lastre(M, [_rotta(a_, rng), _rotta(np.concatenate([b_, [b_[0] * 0.5 + b_[-1] * 0.5 + np.array([-0.03, 0.05])]]), rng, 0.07, 0.008)], [0.026, 0.016], [2, 1], 9760); M += cuscino(0.07, 0.036, 9761).posa((0.20, 0, 0.14)); M.conta("pietre"); return M.finisci(0.04, parla="passo b: %d" % len(c))


def perlina():
    """Una perla piccola incastonata in un cerchio di sassi bianchi, ai bordi della strada: chi torna nella nebbia segue quelle. (`perline`: x, z, misura)"""
    c = [(round(_strada_z(z) + s * l, 3), round(z + 0.5 * s, 3), m) for z, l, m in ((46.5, 4.3, 1.25), (50.4, 3.9, 1.15), (54.8, 3.7, 1.05), (59.6, 3.6, 1.0), (65.2, 3.6, 0.95), (71.6, 3.7, 0.9)) for s in (1, -1)]; annota("perline", "drago_perlina", *c); M = Mucchio(); M += sfera(0.115, 7, 12, a=0.95).posa((0, 0.055, 0)); M.lume((0, 0.10, 0), 1.0, 0.8, 0.10)
    for k in range(7):
        g = 2 * np.pi * k / 7 + 0.2; r = 0.056 + 0.014 * np.sin(k * 2.3); o = tornito([(0, 0.072), (r * 0.60, 0.064), (r, 0.022), (r * 0.9, -0.04)], 7, 9720 + k, PIETRA, borgo.tono(0), schiaccia=(1.25, 0.95)); M += o.copia(uv=o.uv * np.array([1, 0.2]) + np.array([0, 30.0])).posa((0.185 * np.sin(g), 0, 0.185 * np.cos(g)), (0, np.degrees(g), 0))
    M.conta("perlina"); return M.finisci(0.03, parla="perlina")


# ------------------------------------------------------------------ il selciato: le onde le dipinge approdo_terra.gdshaderinc, qui ci sono le creste di sasso bianco che ne escono
POZZO, PRIMA_ONDA, PASSO_ONDA, FRONTE, GOBBA = (0.0, -7.0), 2.75, 3.10, 4.3, 0.62
INGOMBRI = [(0, -25, 5, 5), (-16, -25, 4.5, 3), (16, -25, 4, 3), (-22, -11, 3.5, 5), (22, -11, 3.5, 5), (-22, 14, 3.5, 5), (22, 14, 3.5, 5), (-9, 2, 2.1, 0.8), (9, 2, 2.1, 0.8)]
TONDI = [(x * s, z, r) for s in (-1, 1) for x, z, r in ((4, 18, 0.9), (4, 28, 0.9), (14, -8, 0.9), (14, 8, 0.9), (28, -25, 0.8), (12, 25, 0.9), (30, 28, 0.8), (5, 36.5, 0.8), (6.5, 9, 0.8), (15, 21, 0.8))] + [(-8.3, -24.5, 1.9), (24, 26, 2.3), (-24, 26, 1.9), (0, -18.6, 0.8), (-9, 0.3, 0.8), (9, 0.3, 0.8), (16, -20.6, 0.8), (7.5, -18.4, 0.8), (-31, -3.5, 0.8), (31, -3.5, 0.8)]


def creste():
    """Dove l'onda si arriccia: il mezzo di ogni voluta e da che parte guarda (x, z, giro in radianti), onda per onda dal pozzo verso i muri. Gli stessi conti dello shader (`cresta`, `ha`)."""
    r = []
    for k in range(1, 15):
        R = PRIMA_ONDA + PASSO_ONDA * k; n = max(3, int(np.floor(2 * np.pi * R / FRONTE + 0.5)))
        for q in range(n):
            if (q * 0.7548777 + k * 0.5698403) % 1.0 > 0.62: continue
            g = ((q + 0.86 - (k * 0.6180339 + 0.21) % 1.0) / n - 0.5) * 2 * np.pi; d = R + GOBBA - 0.51; x, z = POZZO[0] + d * np.sin(g), POZZO[1] + d * np.cos(g)
            if not (abs(x) < 5.6 and 0 < z < 43) and (np.hypot(x, z) > 36.2 or (d > 11 and not (abs(x) < 12.5 and z > -17)) or (d > 21 and (q + k) % 2)): continue                       # in rilievo solo dove si passa: le altre sono dipinte
            if any(max(abs(x - a) - w, abs(z - b) - h) < 0.95 for a, b, w, h in INGOMBRI) or any(np.hypot(x - a, z - b) < s + 0.6 for a, b, s in TONDI): continue
            r.append((k, x, z, g))
    return r


def sasso_lungo(P, largo, alto, seme=0):
    """Un sasso bianco posato in un'onda: lungo e tondo, segue la curva `P` (x, z); `largo`: mezza larghezza, da un capo all'altro."""
    rng = np.random.default_rng(seme + 9311); t = np.array([0, 0.05, 0.22, 0.78, 0.95, 1.0]); w = np.array([0.55, 0.80, 1.0, 1.0, 0.80, 0.55]); h = np.array([0.0, 0.62, 1.0, 1.0, 0.62, 0.0]); P = np.asarray(P, float); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    g = 0.006; s = np.interp(t, [0, 1], [g, L[-1] - g]); C = np.stack([np.interp(s, L, P[:, i]) for i in (0, 1)], 1); T = np.gradient(C, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.stack([-T[:, 1], T[:, 0]], 1); la = np.interp(t, [0, 1], largo) * w * rng.uniform(0.93, 1.05)
    trav = np.array([-1, -0.78, 0.0, 0.78, 1.0]); prof = np.array([0.0, 0.70, 1.0, 0.70, 0.0]); y = -0.015 + (alto * rng.uniform(0.88, 1.10) + 0.015) * h[:, None] * prof[None] + rng.uniform(-0.004, 0.004, (6, 5)) * (prof[None] > 0)
    Q = np.stack([C[:, None, 0] + N[:, None, 0] * la[:, None] * trav[None], y, C[:, None, 1] + N[:, None, 1] * la[:, None] * trav[None]], -1); caso = rng.random()
    return borgo._griglia(Q, np.stack([np.repeat((s + caso * 5)[:, None], 5, 1), 30.0 + np.repeat(trav[None] * 0.1 + caso * 3, 6, 0)], -1), m=PIETRA, a=borgo.tono(0), b=np.repeat(np.array([0.1, 0.5, 0.25, 0.5, 0.1])[None], 6, 0), s=caso).orienta(V(0, 1, 0))


def _ricciolo(R, seme, da=0.42):
    """La cresta che si arriccia, di sassi lunghi e bianchi: il braccio che sale lungo l'onda, la chiocciola, tre gocce che volano avanti. x: in avanti lungo l'onda, z: via dal pozzo; l'origine è il
    mezzo della voluta. `R`: a che distanza dal pozzo (quanto è curva)."""
    M = Mucchio(); f = np.linspace(da, 0.80, 14); x = (f - 0.86) * FRONTE; z = GOBBA * (f / 0.8) ** 1.7 - 0.15 - 0.11 - x * x / (2 * R); g = np.linspace(-0.055, 1.45, 60); ro = 0.46 * (1 - g / 1.75) - 0.02; an = g * 2 * np.pi
    P = np.concatenate([np.stack([x, z], 1), np.stack([ro * np.sin(an), ro * np.cos(an)], 1)]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); rng = np.random.default_rng(seme + 9400); braccio = L[14]; tagli = [0.0]
    while tagli[-1] < L[-1] - 0.10:
        u = tagli[-1] / L[-1]; tagli.append(min(L[-1], tagli[-1] + (0.40 if tagli[-1] < braccio else 0.33 - 0.17 * (tagli[-1] - braccio) / (L[-1] - braccio)) * rng.uniform(0.85, 1.15)))
    larga = lambda l: np.interp(l, [0, braccio * 0.5, braccio, braccio + 0.8, L[-1]], [0.085, 0.120, 0.100, 0.082, 0.046]); alta = lambda l: np.interp(l, [0, braccio, braccio + 0.8, L[-1]], [0.034, 0.066, 0.072, 0.048])
    for i, (a, b) in enumerate(zip(tagli[:-1], tagli[1:])):
        l = np.linspace(a, b, 6); M += sasso_lungo(np.stack([np.interp(l, L, P[:, j]) for j in (0, 1)], 1), (larga(a), larga(b)), float(alta((a + b) / 2)), seme * 40 + i)
    for i, (gx, gz, r) in enumerate(((0.70, 0.20, 0.080), (0.88, -0.06, 0.060), (0.72, -0.27, 0.046))): o = tornito([(0, 0.052), (r * 0.62, 0.044), (r, 0.004), (r * 1.02, -0.015)], 7, seme * 40 + 30 + i, PIETRA, borgo.tono(0)); M += o.copia(uv=o.uv * np.array([1, 0.2]) + np.array([0, 30.0])).posa((gx, 0, gz))
    M.conta("sassi"); return M


def ricciolo_a():
    c = [(round(x, 3), round(z, 3), round(g, 4)) for k, x, z, g in creste() if PRIMA_ONDA + PASSO_ONDA * k < 11]; annota("creste", "drago_ricciolo_a", *c); return _ricciolo(8.0, 1).finisci(0.05, parla="ricciolo a: %d" % len(c))


def ricciolo_b():
    c = [(round(x, 3), round(z, 3), round(g, 4)) for k, x, z, g in creste() if PRIMA_ONDA + PASSO_ONDA * k >= 11]; annota("creste", "drago_ricciolo_b", *c); return _ricciolo(19.0, 2).finisci(0.05, parla="ricciolo b: %d" % len(c))


FORME = {"drago_giro_a": giro_a, "drago_giro_b": giro_b, "drago_testa": testa, "drago_collo": collo, "drago_arco": arco, "drago_zampa": zampa, "drago_coda": coda, "drago_garitta": garitta, "drago_lanterna": lanterna, "drago_corda": corda_lumi, "drago_palpebra": palpebra, "drago_occhio": occhio,
         "drago_casa_scriba": casa_scriba, "drago_casa_pescatori": casa_pescatori, "drago_casa_maga": casa_maga, "drago_pagoda": pagoda, "drago_sala": sala, "drago_fucina": fucina,
         "drago_banco_armi": banco_armi, "drago_banco_erbe": banco_erbe, "drago_ricciolo_a": ricciolo_a, "drago_ricciolo_b": ricciolo_b,
         "drago_campana": campana, "drago_altarino": altarino, "drago_desideri": desideri, "drago_pino": pino, "drago_offerte": offerte, "drago_mucchio_a": mucchio_a, "drago_mucchio_b": mucchio_b, "drago_mucchio_c": mucchio_c, "drago_filo": filo, "drago_pesce": pesce_lume, "drago_passo": passo_, "drago_passo_b": passo_b, "drago_perlina": perlina}
borgo.INTERE |= {"drago_lanterna", "drago_pesce", "drago_passo", "drago_passo_b", "drago_ricciolo_a", "drago_ricciolo_b"}
LEGGERE = set(FORME) - {"drago_palpebra", "drago_occhio", "drago_ricciolo_a", "drago_ricciolo_b", "drago_pesce", "drago_passo", "drago_passo_b", "drago_perlina", "drago_offerte"}                                    # (da lontano gli occhi chiusi sono della testa)


# ------------------------------------------------------------------ l'anteprima coi colori di qui
def _anteprima(vera):
    """Le tinte dell'approdo per `borgo.anteprima`: la giada si traveste da altre materie, una per faccia."""
    T = {LEGNO: ((0.30, 0.21, 0.14), (0.45, 0.40, 0.33)), TAVOLA: ((0.56, 0.44, 0.29), (0.30, 0.23, 0.16)), GESSO: ((0.78, 0.80, 0.74), (0.30, 0.50, 0.46)), ORO: ((0.62, 0.42, 0.17), (0.25, 0.30, 0.20)), PIETRA: ((0.34, 0.38, 0.38), (0.15, 0.19, 0.20)),
         STOFFA: ((0.80, 0.76, 0.62), (0.05, 0.22, 0.30)), LUCE: ((1.0, 0.45, 0.15), (1.0, 0.86, 0.60)), CARBONE: ((0.05, 0.06, 0.06), (0.12, 0.14, 0.14)), PAGLIA: ((0.48, 0.38, 0.22), (0.26, 0.19, 0.11)), RAME: ((0.45, 0.27, 0.12), (0.20, 0.42, 0.35)),
         FOGLIA: ((0.10, 0.24, 0.07), (0.34, 0.46, 0.12)), PERLA: ((0.80, 0.92, 0.90), (0.95, 0.90, 0.95)), CARTA: ((1.0, 0.80, 0.50), (1.0, 0.60, 0.25)), FERRO: ((0.16, 0.17, 0.18), (0.30, 0.18, 0.12))}
    def f(dove, nome, forma, *altro, **com):
        p, n, c, fa, uv, u2 = forma; c, m = c.copy(), np.round(c[:, 3] * 15).astype(int); tin = dict(borgo.TINTE); tin.update(T); g = m == GIADA; v = uv[:, 1]
        # quattro facce, quattro materie prese in prestito (qui coccio e lacca hanno colori loro nell'anteprima, perciò non si usano)
        for quale, prende, colori, a in ((g & (v < 7), FERRO, ((0.030, 0.150, 0.120), (0.200, 0.460, 0.350)), np.clip(0.18 + 0.75 * c[:, 2] ** 2 + 0.3 * (u2[:, 1] - 0.5), 0, 1)), (g & (v >= 7) & (v < 23.5), RAME, ((0.040, 0.190, 0.150), (0.160, 0.400, 0.300)), np.clip(0.2 + c[:, 2], 0, 1)),
                                         (g & (v >= 23.5) & (v < 35.5), PAGLIA, ((0.50, 0.55, 0.38), (0.26, 0.38, 0.27)), np.clip(1.0 - c[:, 2], 0, 1)), (g & (v >= 35.5) & (c[:, 1] < 0.75), STOFFA, ((0.62, 0.55, 0.36), (0.12, 0.34, 0.27)), np.clip(c[:, 1] * 2, 0, 1)), (g & (v >= 35.5) & (c[:, 1] >= 0.75), CARBONE, ((0.22, 0.42, 0.38), (0.72, 0.78, 0.68)), np.clip(0.35 + 0.6 * c[:, 2], 0, 1))):
            if quale.any():
                c[quale, 3] = prende / 15.0; c[quale, 1] = a[quale]; tin[prende] = colori
        com["tinte"] = tin; return vera(dove, nome, (p, n, c, fa, uv, u2), *altro, **com)
    return f


if __name__ == "__main__":
    borgo.anteprima = _anteprima(borgo.anteprima); principale(FORME, USCITA, DATI, LEGGERE)
