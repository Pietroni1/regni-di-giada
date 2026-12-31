#!/usr/bin/env python3
"""Le sale della Forgia del Drago Addormentato, scolpite. Non è una galleria: è l'interno di un drago che dorme, e i fabbri ci hanno costruito dentro senza svegliarlo.
Le volte sono costole, il colmo è la spina dorsale, i muri sono scaglie grandi come scudi strette da fasce di ferro; dove una scaglia è caduta c'è una lamiera imbullonata,
e sotto si vede la carne, che si accende quando il drago respira.

    OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 python3 tools/effetti/sale_forgia.py                     scrive godot/modelli/sale_forgia.glb (poi tools/banco/importa.sh)
    … --solo muro_a,vertebra --foto cartella      l'anteprima di quelle dette            … --solo vertebra --dentro      le rifà dentro il file, senza toccare le altre

Due modi di fare le forme: le cose fitte e regolari (scaglie, lamiere, chiodi, fasce) sono pelli costruite pezzo per pezzo (`Rete`), così ogni orlo resta netto con pochi
triangoli; le ossa, i ferri e tutto quello che si fonde sono campi di distanza (`Corpo`, `scolpisci`), poi snelliti.

Colori dei vertici: R = luce nelle pieghe, B = spigolo consumato, G e A dicono la materia: (1,1) la prima, G = 0 la seconda (brace, metallo fuso), A = 0 la terza (ferro),
tutt'e due 0 la quarta. Quali siano lo dice il materiale (godot/shader/forgia.gdshader, godot/script/sale_forgia.gd).
UV: sulle scaglie (4·numero + posizione di lato fra -1 e 1, quanto si è saliti dall'orlo alla scaglia di sopra, 0…1); sulle ossa (metri attorno, metri lungo l'osso).
Assi: y in alto, il pavimento a y = 0; un pezzo da muro ha il dietro sul piano z = 0 e il davanti verso +z. Metri veri.
"""
import argparse, json, os, struct, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, giro, scatola, scrivi_glb, togli  # noqa: E402
from rada import snellisci  # noqa: E402
from statue import foto, liscio, rumore, specchia  # noqa: E402
from rocce import intera  # noqa: E402
from arrivi import scolpisci as _scolpisci  # noqa: E402
from oggetti import _anelli, _sbrecco  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "sale_forgia.glb")

# ------------------------------------------------------------------ misure comuni (le stesse in sale_forgia.gd e in forgia.gdshaderinc)
PL, PA = 7 / 6, 0.86                # le scaglie: passo di lato e in alto
CAMPATA = 4 * PL                    # un modulo di muro, fra una costola e l'altra (in gioco si stira di poco per riempire la parete)
META = CAMPATA / 2
OR, EO = 0.60, 1.8                  # di quanto scende la punta, e quanto è tonda
ALTO = 9.0                          # i muri
COLMO = 10.5                        # la spina dorsale sopra le sale grandi
MEZZA = 12.2                        # la mezza luce per cui è fatta la costola grande


def piega(y):
    """La parete non è dritta: sopra i quattro metri comincia a chiudersi, come il fianco di una nave visto da dentro."""
    return 0.055 * np.maximum(0.0, y - 4.4) ** 2


def dado(i, j, k=0):
    """Un numero a caso (0…1) per ogni scaglia; le scaglie si ripetono ogni quattro, così due moduli vicini combaciano."""
    a = (0.7548776662 * (np.asarray(i) % 4) + 0.5698402910 * np.asarray(j) + 0.3141 * k + 0.137) % 1.0
    return ((a + 0.35) ** 2 * 23.17) % 1.0


# ------------------------------------------------------------------ pelli costruite
class Rete:
    """Pelli messe insieme: griglie, lastre, chiodi. `m` è la materia (0…3)."""
    def __init__(self):
        self.P, self.N, self.C, self.U, self.F, self.o = [], [], [], [], [], 0
        self.gira = None                                   # una mossa da fare a tutto quello che si aggiunge: (matrice, spostamento)

    @staticmethod
    def tinta(luce, spigolo, m, forma):
        c = np.zeros(forma + (4,)); c[..., 0] = luce; c[..., 1] = 0.0 if m in (1, 3) else 1.0; c[..., 2] = spigolo; c[..., 3] = 0.0 if m in (2, 3) else 1.0
        return c

    def piu(self, p, n, c, f, u=None):
        p = np.asarray(p, float); n = np.asarray(n, float)
        if self.gira is not None:
            g, s = self.gira; p = p @ g.T + s; n = n @ g.T; n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        self.P.append(p); self.N.append(n); self.C.append(c); self.F.append(np.asarray(f, np.int64) + self.o); self.U.append(np.zeros((len(p), 2)) if u is None else np.asarray(u, float)); self.o += len(p)
        return self

    def griglia(self, P, luce=1.0, spigolo=0.2, m=0, U=None, rovescia=False, chiusa=False, guarda=None):
        """P: (righe, colonne, 3). La normale viene dalle differenze fra i vicini; il dritto è dalla parte di (colonna × riga), o da quella di `guarda` (un verso, o uno per punto)."""
        P = np.asarray(P, float); a, b = P.shape[:2]
        if chiusa:
            dv = np.roll(P, -1, 1) - np.roll(P, 1, 1); dv[:, 0] = P[:, 1] - P[:, -2]; dv[:, -1] = dv[:, 0]
        else:
            dv = np.gradient(P, axis=1)
        du = np.gradient(P, axis=0); n = np.cross(dv, du); l = np.linalg.norm(n, axis=2, keepdims=True)
        n = np.where(l > 1e-9, n / np.maximum(l, 1e-9), V(0, 0, 1))
        if guarda is not None:
            rovescia = float((n * np.asarray(guarda, float)).sum()) < 0
        n = n * (-1 if rovescia else 1)
        C = self.tinta(np.broadcast_to(np.asarray(luce, float), (a, b)), np.broadcast_to(np.asarray(spigolo, float), (a, b)), m, (a, b))
        i = (np.arange(a - 1)[:, None] * b + np.arange(b - 1)[None]).ravel(); f = np.concatenate([np.stack([i, i + 1, i + b + 1], 1), np.stack([i, i + b + 1, i + b], 1)])
        q = P.reshape(-1, 3); v = q[f]; vuote = np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1) < 1e-9; f = f[~vuote]
        return self.piu(q, n.reshape(-1, 3), C.reshape(-1, 4), f[:, ::-1] if rovescia else f, None if U is None else np.asarray(U, float).reshape(-1, 2))

    def lastra(self, c, mezzo, spesso=0.05, giro_=0.0, z=0.3, canto=0.08, smusso=0.02, m=2, luce=1.0, onda=0.0, seme=0):
        """Una lamiera appoggiata al muro: un ottagono (gli angoli tagliati) con l'orlo smussato e lo spessore. `c` = (x, y); `z` il davanti."""
        caso = np.random.default_rng(seme); a, b = mezzo; k = canto
        g = np.array([(-a + k, -b), (a - k, -b), (a, -b + k), (a, b - k), (a - k, b), (-a + k, b), (-a, b - k), (-a, -b + k)]) + caso.uniform(-0.012, 0.012, (8, 2))
        co, si = np.cos(giro_), np.sin(giro_); R = np.array([[co, -si], [si, co]])
        dentro = g * (1 - smusso / np.minimum(a, b))
        def tre(q, zz):
            w = q @ R.T + V(*c)[:2]; return np.concatenate([w, np.full((len(q), 1), zz)], 1)
        zv = z + onda * caso.uniform(-1, 1, 8)
        f = tre(dentro, z); f[:, 2] = zv; mezzo_ = np.array([[c[0], c[1], z + onda]])
        fan = np.concatenate([mezzo_, f]); idx = [(0, 1 + i, 1 + (i + 1) % 8) for i in range(8)]
        U = np.concatenate([[[0, 0]], dentro])
        self.piu(fan, np.tile(V(0, 0, 1), (9, 1)), self.tinta(luce, 0.12, m, (9,)), idx, U)
        fuori = tre(g, z - smusso); fuori[:, 2] = zv - smusso; fondo = tre(g, z - spesso); fondo[:, 2] = zv - spesso
        chiudi = lambda q: np.concatenate([q, q[:1]])
        gu = chiudi(g)
        self.griglia(np.stack([chiudi(fuori), chiudi(f)]), luce, 0.95, m, np.stack([gu, gu]), chiusa=True)
        self.griglia(np.stack([chiudi(fondo), chiudi(fuori)]), luce * 0.75, 0.45, m, np.stack([gu, gu]), chiusa=True)
        return self

    def chiodo(self, c, r=0.05, alto=0.035, lati=6, m=2, luce=1.0, giro_=0.0, verso=None):
        """La testa di un chiodo ribattuto. `c` = (x, y, z del piano); guarda verso +z (o verso `verso`)."""
        a = np.arange(lati + 1) * 2 * np.pi / lati + giro_
        giri_ = [(r, 0.0), (r * 0.80, alto * 0.72), (0.0, alto)]
        P = np.stack([np.stack([np.cos(a) * q, np.sin(a) * q, np.full(len(a), h)], 1) for q, h in giri_])
        if verso is not None:
            P = P @ _verso_z(verso).T
        return self.griglia(P + V(*c), luce, np.array([[0.2], [0.8], [0.9]]), m, chiusa=True)

    def fascia(self, punti, larga, spessa=0.05, smusso=0.018, su=None, m=2, luce=1.0, seme=0, storta=0.006):
        """Un nastro di ferro steso lungo dei punti, con lo spessore e gli orli smussati. `su`: la direzione della larghezza (per tutti, o una per punto)."""
        q = np.asarray(punti, float); t = np.gradient(q, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True)
        su = np.broadcast_to(V(0, 1, 0) if su is None else np.asarray(su, float), q.shape); fuori = np.cross(t, su); fuori /= np.maximum(np.linalg.norm(fuori, axis=1, keepdims=True), 1e-9)
        caso = np.random.default_rng(seme); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        l = np.broadcast_to(np.asarray(larga, float) * 0.5, (len(q),)) + caso.uniform(-storta, storta, len(q))
        righe = [(-1, -spessa, 0.4), (-1, -smusso, 0.7), (-1 + smusso / np.min(l), 0, 1.0), (1 - smusso / np.min(l), 0, 1.0), (1, -smusso, 0.7), (1, -spessa, 0.4)]
        P = np.stack([q + su * (l * a)[:, None] + fuori * b for a, b, _ in righe])
        U = np.stack([np.stack([s, np.full(len(q), a * float(np.mean(l)))], 1) for a, _, _ in righe])
        # le facce di sopra e di sotto stanno per conto loro, sennò la luce le arrotonda
        self.griglia(P[2:4], luce, 0.35, m, U[2:4]); self.griglia(P[:3], luce, np.array([[0.2], [0.8], [0.9]]), m, U[:3]); self.griglia(P[3:], luce, np.array([[0.9], [0.8], [0.2]]), m, U[3:])
        return self

    def piastra(self, contorno, y=0.03, spesso=0.05, smusso=0.015, m=2, luce=1.0, pende=(0.0, 0.0), minimo=None, spigolo=0.95):
        """Una lastra posata in terra: il contorno (x, z), la quota della faccia, lo spessore. L'orlo è smussato: è quello che prende la luce. `pende`: quanto sale per metro."""
        q = np.asarray(contorno, float); c = q.mean(0); lati = np.roll(q, -1, 0) - q; n = np.stack([lati[:, 1], -lati[:, 0]], 1) / np.maximum(np.linalg.norm(lati, axis=1, keepdims=True), 1e-9)
        dentro = c + (q - c) * (1 - smusso / max(np.abs(((q - c) * n).sum(1)).min(), smusso * 1.5))
        def quota(w, giu=0.0):
            h = y + (w - c) @ V(*pende)[:2]; return (h if minimo is None else np.maximum(h, minimo)) - giu
        su = lambda w, h: np.stack([w[:, 0], h, w[:, 1]], 1)
        cima = np.concatenate([[[c[0], quota(c[None])[0], c[1]]], su(dentro, quota(dentro))]); k = len(q); idx = np.array([(0, 1 + i, 1 + (i + 1) % k) for i in range(k)])
        v = cima[idx]; nn = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]).sum(0)
        if nn[1] < 0:
            idx = idx[:, ::-1]; nn = -nn
        self.piu(cima, np.tile(nn / np.linalg.norm(nn), (k + 1, 1)), self.tinta(luce, 0.12, m, (k + 1,)), idx, cima[:, [0, 2]])
        giro_ = lambda w: np.concatenate([w, w[:1]]); fuori = giro_(su(q - c, np.full(k, 0.25)))
        alto, orlo, piede = giro_(cima[1:]), giro_(su(q, quota(q, smusso))), giro_(su(q, np.full(k, y - spesso)))
        self.griglia(np.stack([orlo, alto]), luce, spigolo, m, np.stack([orlo[:, [0, 2]], alto[:, [0, 2]]]), chiusa=True, guarda=np.stack([fuori, fuori]))
        self.griglia(np.stack([piede, orlo]), np.array([[luce * 0.35], [luce * 0.8]]), 0.3, m, np.stack([orlo[:, [0, 2]], orlo[:, [0, 2]]]), chiusa=True, guarda=np.stack([fuori, fuori]))
        return self

    def sbarra(self, punti, larga, alta, m=2, luce=1.0, chiusa=False):
        """Una sbarra di ghisa coricata lungo dei punti (la quota è quella della faccia di sopra)."""
        q = np.asarray(punti, float); d = np.gradient(q, axis=0)
        if chiusa:
            d[0] = d[-1] = q[1] - q[-2]
        l = np.cross(d, V(0, 1, 0)); l /= np.maximum(np.linalg.norm(l, axis=1, keepdims=True), 1e-9); s = min(0.014, larga * 0.3); e = 1 - 2 * s / larga
        righe = [(-1, -alta, 0.30, 0.1), (-1, -s, 0.85, 0.9), (-e, 0, 1.0, 0.7), (e, 0, 1.0, 0.7), (1, -s, 0.85, 0.9), (1, -alta, 0.30, 0.1)]
        return self.griglia(np.stack([q + l * (larga * 0.5 * a) + V(0, h, 0) for a, h, *_ in righe]), np.array([[r_[2]] for r_ in righe]) * luce, np.array([[r_[3]] for r_ in righe]), m, chiusa=chiusa, guarda=V(0, 1, 0))

    def tubo(self, punti, raggi, lati=6, m=2, luce=1.0, spigolo=0.35, tappi=True, stira=(1.0, 1.0)):
        """Un tondino, un manico, un tubo lungo dei punti; ai capi si chiude. `stira`: quanto è largo nei due versi della sezione."""
        q = np.asarray(punti, float); r = np.broadcast_to(np.asarray(raggi, float), (len(q),)); d = np.gradient(q, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1, keepdims=True), 1e-9)
        x = np.cross(V(0, 1, 0) if abs(d[0][1]) < 0.9 else V(1, 0, 0), d[0]); assi = []
        for v in d:
            x = x - v * (x @ v); x = x / np.linalg.norm(x); assi.append(x)
        X = np.array(assi); Y = np.cross(d, X); g = np.arange(lati + 1) * 2 * np.pi / lati; s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
        fuori = X[:, None] * np.cos(g)[None, :, None] * stira[0] + Y[:, None] * np.sin(g)[None, :, None] * stira[1]; P = q[:, None] + fuori * r[:, None, None]
        U = np.stack([np.broadcast_to(g[None] * float(r.mean()), P.shape[:2]), np.broadcast_to(s[:, None], P.shape[:2])], 2); sp = np.broadcast_to(np.asarray(spigolo, float), P.shape[:2]).copy()
        if tappi:
            P = np.concatenate([np.repeat(q[:1, None], lati + 1, 1), P, np.repeat(q[-1:, None], lati + 1, 1)]); fuori = np.concatenate([np.repeat(-d[:1, None], lati + 1, 1), fuori, np.repeat(d[-1:, None], lati + 1, 1)])
            U = np.concatenate([U[:1], U, U[-1:]]); sp = np.concatenate([sp[:1] * 0, sp, sp[-1:] * 0])
        return self.griglia(P, luce, sp, m, U, chiusa=True, guarda=fuori)

    def maglie(self, punti, R=0.075, r=0.024, h=0.055, m=2, giri=8, lati=5, luce=1.0, seme=0):
        """Una catena: anelli a ovale, ognuno girato di un quarto rispetto a quello prima."""
        q = np.asarray(punti, float); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); passo = 2 * h + 2 * R - 2.2 * r; n = max(1, int(round(s[-1] / passo))); caso = np.random.default_rng(seme)
        a = (np.arange(giri + 1) + 0.5) * 2 * np.pi / giri; dove = lambda w: np.array([np.interp(w, s, q[:, i]) for i in range(3)])
        for i in range(n):
            w = (i + 0.5) / n * s[-1]; c = dove(w); v = dove(min(w + 0.05, s[-1])) - dove(max(w - 0.05, 0)); v /= np.linalg.norm(v); x = np.cross(v, V(0, 0, 1) if abs(v[2]) < 0.9 else V(1, 0, 0)); x /= np.linalg.norm(x); y = np.cross(v, x)
            g = (i % 2) * np.pi / 2 + caso.uniform(-0.22, 0.22); lato = np.cos(g) * x + np.sin(g) * y; fuori = np.cross(v, lato)
            giro_ = c + v * (np.sin(a) * R + np.sign(np.sin(a)) * h)[:, None] + lato * (np.cos(a) * R)[:, None]; raggio = v * np.sin(a)[:, None] + lato * np.cos(a)[:, None]; b = np.arange(lati + 1) * 2 * np.pi / lati
            verso = raggio[:, None] * np.cos(b)[None, :, None] + fuori * np.sin(b)[None, :, None]; self.griglia(giro_[:, None] + verso * r, luce, 0.4, m, chiusa=True, guarda=verso)
        return self

    def trave(self, c, mezzo, gira=None, smusso=0.014, m=3, luce=1.0, asse=0, storta=0.0, seme=0, orlo=1.0):
        """Un'asse, una trave, un lingotto: una scatola coi canti smussati. `asse`: per dove corre la fibra."""
        mezzo = V(*mezzo); caso = np.random.default_rng(seme); R = np.eye(3) if gira is None else gira; segni = np.array([(i, j, k) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]); mosse = caso.uniform(-storta, storta, (8, 3)); q0 = caso.uniform(0, 9)
        punto = lambda i, a: (segni[i] * (mezzo - smusso * (np.arange(3) != a)) + mosse[i]); lati_ = [k for k in range(3) if k != asse]
        def uv(w, a):
            tr = lati_[1] if a == lati_[0] else lati_[0]; return np.array([w[tr] + q0 + a * 1.7, w[asse]]) if a != asse else np.array([w[lati_[0]] + q0, w[lati_[1]] * 0.05])
        def metti(w, nn, sp, idx, u):
            w = np.array(w) @ R.T + V(*c); nn = np.array(nn, float) @ R.T; v = w[np.array(idx)]; n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]).sum(0); idx = [tuple(reversed(k)) for k in idx] if n @ nn.sum(0) < 0 else idx
            self.piu(w, nn, self.tinta(luce, sp, m, (len(w),)), idx, u)
        quale = {tuple(s): i for i, s in enumerate(segni.tolist())}
        for a in range(3):
            b, d = [k for k in range(3) if k != a]
            for s in (-1, 1):
                chi = []
                for u_, v_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    w = [0, 0, 0]; w[a] = s; w[b] = u_; w[d] = v_; chi.append(quale[tuple(w)])
                w = [punto(i, a) for i in chi]; metti(w, [np.eye(3)[a] * s] * 4, 0.12, [(0, 1, 2), (0, 2, 3)], [uv(x, a) for x in w])
                if a < 2:
                    for d2 in range(a + 1, 3):                                       # gli spigoli fra la faccia a e la faccia d2
                        e = 3 - a - d2
                        for s2 in (-1, 1):
                            ii = []
                            for u_ in (-1, 1):
                                w = [0, 0, 0]; w[a] = s; w[d2] = s2; w[e] = u_; ii.append(quale[tuple(w)])
                            w = [punto(ii[0], a), punto(ii[1], a), punto(ii[1], d2), punto(ii[0], d2)]; metti(w, [np.eye(3)[a] * s, np.eye(3)[a] * s, np.eye(3)[d2] * s2, np.eye(3)[d2] * s2], orlo, [(0, 1, 2), (0, 2, 3)], [uv(x, a) for x in w])
        for i in range(8):
            metti([punto(i, a) for a in range(3)], np.eye(3) * segni[i], orlo, [(0, 1, 2)], [uv(punto(i, a), a) for a in range(3)])
        return self

    def forma(self):
        return tuple(np.concatenate(x) for x in (self.P, self.N, self.C, self.F, self.U))


def materia_(forma, da, a):
    """I punti fatti della materia `da` passano alla materia `a`: serve quando due pezzi con materie diverse finiscono insieme."""
    c = forma[2].copy(); g, h = c[:, 1] > 0.5, c[:, 3] > 0.5; qui = (g if da in (0, 2) else ~g) & (h if da in (0, 1) else ~h); c[qui, 1] = 0.0 if a in (1, 3) else 1.0; c[qui, 3] = 0.0 if a in (2, 3) else 1.0
    return (forma[0], forma[1], c) + tuple(forma[3:])


def avvolgi(forma, profilo):
    """Una forma piatta (come `_scudo`: lunga in y, il dritto verso +z) stesa lungo un profilo di punti (z, y), dalla cima (y più alta) alla punta."""
    q = np.asarray(profilo, float); d = np.diff(q, axis=0); l = np.linalg.norm(d, axis=1); s = np.concatenate([[0], np.cumsum(l)]); p, n = forma[0], forma[1]; giu = (p[:, 1].max() - p[:, 1]) * s[-1] / np.ptp(p[:, 1]); h = np.linspace(0, s[-1], 60)
    c = np.stack([np.interp(h, s, q[:, 0]), np.interp(h, s, q[:, 1])], 1); c[1:-1] = (c[:-2] + c[1:-1] * 2 + c[2:]) / 4; v = np.gradient(c, axis=0); v /= np.linalg.norm(v, axis=1, keepdims=True)
    C = np.stack([np.interp(giu, h, c[:, i]) for i in range(2)], 1); T = np.stack([np.interp(giu, h, v[:, i]) for i in range(2)], 1); T /= np.linalg.norm(T, axis=1, keepdims=True); N = np.stack([-T[:, 1], T[:, 0]], 1); N *= np.where((N * V(0, 1, 0)[:2]).sum(1).sum() < 0, -1.0, 1.0)
    P = np.stack([p[:, 0], C[:, 1] + N[:, 1] * p[:, 2], C[:, 0] + N[:, 0] * p[:, 2]], 1); M = np.stack([n[:, 0], -T[:, 1] * n[:, 1] + N[:, 1] * n[:, 2], -T[:, 0] * n[:, 1] + N[:, 0] * n[:, 2]], 1); return (P, M) + tuple(forma[2:])


def _verso_z(v):
    """La matrice che porta +z su v."""
    z = V(*v) / np.linalg.norm(V(*v)); x = np.cross(V(0, 1, 0) if abs(z[1]) < 0.9 else V(1, 0, 0), z); x /= np.linalg.norm(x); return np.stack([x, np.cross(z, x), z], 1)


def unisci(*forme):
    """Più forme in una (chi non ha le UV le ha a zero)."""
    P, N, C, F, U, o = [], [], [], [], [], 0
    for x in forme:
        P.append(x[0]); N.append(x[1]); C.append(x[2]); F.append(x[3] + o); U.append(x[4] if len(x) > 4 else np.zeros((len(x[0]), 2))); o += len(x[0])
    return tuple(np.concatenate(q) for q in (P, N, C, F, U))


def muovi(forma, gira=np.eye(3), sposta=(0, 0, 0)):
    return (forma[0] @ gira.T + V(*sposta), forma[1] @ gira.T) + tuple(forma[2:])


def leggi_glb(dove):
    """Le forme già scritte, con le loro UV (quella di statue.py le perde), per rifarne solo qualcuna."""
    dati = open(dove, "rb").read(); lj = struct.unpack("<I", dati[12:16])[0]; g = json.loads(dati[20:20 + lj]); buf = dati[28 + lj:]
    def prendi(i):
        a = g["accessors"][i]; tipo, n = {5126: "<f4", 5121: np.uint8, 5123: "<u2"}[a["componentType"]], {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(buf, tipo, a["count"] * n, g["bufferViews"][a["bufferView"]]["byteOffset"]).reshape(-1, n)
    fatte = {}
    for m in g["meshes"]:
        q = m["primitives"][0]; at = q["attributes"]
        fatte[m["name"]] = (prendi(at["POSITION"]).astype(float), prendi(at["NORMAL"]).astype(float), prendi(at["COLOR_0"]) / 255.0, prendi(q["indices"]).reshape(-1, 3).astype(np.int64), prendi(at["TEXCOORD_0"]).astype(float))
    return fatte


# ------------------------------------------------------------------ campi di distanza
class Corpo:
    """Una forma che cresce per volumi; tiene il conto di quale delle quattro materie sta in superficie."""
    def __init__(self, n):
        self.d = np.full(n, 99.0); self.m = np.zeros(n, np.int8)

    def piu(self, d, k=0.0, m=0):
        self.m = np.where(d < self.d, np.int8(m), self.m); self.d = fondi(self.d, d, k); return self

    def meno(self, d, k=0.0, m=None):
        if m is not None:
            self.m = np.where(-d > self.d, np.int8(m), self.m)
        self.d = togli(self.d, d, k); return self

    def fine(self):
        return self.d, {"gemma": ((self.m == 1) | (self.m == 3)) * 1.0, "rupe": (self.m >= 2) * 1.0, "resta": np.ones(len(self.d))}


BOZZA = 1.0                         # --bozza 1.7: griglie più larghe, per provare una sagoma in pochi secondi


def scolpisci(f, mn, mx, passo, triangoli, uv=None, largo=4, margine=2.6, minimo=0.01, vede=None):
    """La superficie del campo `f`, snellita; `uv(p)` dà le coordinate della venatura. `vede(centri, normali)`: quali triangoli tenere, quando un lato non lo guarda nessuno."""
    passo = passo * BOZZA
    p, n, c, fac = intera(_scolpisci(f, mn, mx, passo, largo, margine), minimo)[:4]
    if vede is not None:
        fac = fac[vede(p[fac].mean(1), n[fac].mean(1))]; usati = np.unique(fac); nuovo = np.zeros(len(p), np.int64); nuovo[usati] = np.arange(len(usati)); p, n, c, fac = p[usati], n[usati], c[usati], nuovo[fac]
    if len(fac) > triangoli:
        tieni, fac = snellisci(p, n, c, fac, triangoli); p, n, c = p[tieni], n[tieni], c[tieni]
    return p, n, c, fac, (np.zeros((len(p), 2)) if uv is None else uv(p))


class Arco:
    """Una costola: una curva in un piano. Per ogni punto dice quanto si è lungo la curva (s) e quanto di lato nel piano (t, positivo dalla parte di dentro)."""
    def __init__(self, punti, n=5, dentro=1.0):
        q, _ = curva([V(a, b, 0) for a, b in punti], [1.0] * len(punti), n); self.p = np.array(q)[:, :2]
        t = np.diff(self.p, axis=0); self.l = np.linalg.norm(t, axis=1); self.t = t / self.l[:, None]; self.s = np.concatenate([[0], np.cumsum(self.l)]); self.lungo = self.s[-1]; self.dentro = dentro

    def misura(self, a, b):
        """s, t e quanto si è oltre i due capi."""
        q = np.stack([a, b], 1); d = np.full(len(q), 1e9); s = np.zeros(len(q)); t = np.zeros(len(q)); m = len(self.l)
        for i in range(m):
            w = q - self.p[i]; h = w @ self.t[i]; hc = np.clip(h, 0, self.l[i]); lato = w[:, 1] * self.t[i][0] - w[:, 0] * self.t[i][1]
            v = np.hypot(h - hc, lato); g = v < d
            d = np.where(g, v, d); s = np.where(g, self.s[i] + hc, s); t = np.where(g, np.where(np.abs(h - hc) > 1e-9, np.sign(lato) * v, lato), t)
        oltre = np.maximum((self.p[0] - q) @ self.t[0], (q - self.p[-1]) @ self.t[-1])
        return s, t * self.dentro, oltre

    def dove(self, s):
        """Il punto a s metri, e il verso lì."""
        i = int(np.clip(np.searchsorted(self.s, s) - 1, 0, len(self.l) - 1)); return self.p[i] + self.t[i] * (s - self.s[i]), self.t[i]

    def lungo_a(self, quota, asse=1):
        """Quanti metri di curva per arrivare a quella quota."""
        i = int(np.argmax(self.p[:, asse] >= quota)); i = max(i, 1); a, b = self.p[i - 1, asse], self.p[i, asse]; return self.s[i - 1] + (quota - a) / max(b - a, 1e-9) * self.l[i - 1]


def tondo(x, t, a, b, r):
    """Un rettangolo coi canti tondi, mezze misure a e b (possono cambiare da punto a punto)."""
    u, v = np.abs(x) - (a - r), np.abs(t) - (b - r); return np.hypot(np.maximum(u, 0), np.maximum(v, 0)) + np.minimum(np.maximum(u, v), 0) - r


# ------------------------------------------------------------------ i muri di scaglie
COL9, COL7, COL5 = np.array([-1, -.74, -.44, -.16, 0, .16, .44, .74, 1.0]), np.array([-1, -.52, -.17, 0, .17, .52, 1.0]), np.array([-1, -.36, 0, .36, 1.0])
SPORGE, PENDE = 0.285, 0.225        # quanto è alto l'orlo di una scaglia, e di quanto scende per ogni metro verso l'alto (si infila sotto quella di sopra)


def _punta(i, j):
    return j * PA + (dado(i, j, 1) - 0.5) * 0.13


def scaglia(r, i, j, numero, alza=0.0, storta=0.0, fine=True, sbecco=True, m=0):
    """Una scaglia del muro: uno scudo con la chiglia in mezzo e l'orlo spesso; di sopra va a finire sotto la fila seguente."""
    u = (COL9 if fine == 2 else COL7 if fine else COL5).copy(); n = len(u); cx = (i + 0.5 * (j % 2)) * PL; w = np.abs(u)
    punta = _punta(i, j); sin, des = (i - 1, i) if j % 2 == 0 else (i, i + 1)
    sotto = punta + OR * w ** EO
    sopra = np.where(u < 0, _punta(sin, j + 1), np.where(u > 0, _punta(des, j + 1), (_punta(sin, j + 1) + _punta(des, j + 1)) / 2)) + OR * (1 - w) ** EO
    if sbecco:                                                   # l'orlo mangiato: poco dappertutto, un morso ogni tanto
        g = np.random.default_rng(int(dado(i, j, 3) * 1e6)); sotto = sotto + g.uniform(-0.012, 0.022, n) * (w < 0.99)
        if dado(i, j, 5) > 0.72:
            k = g.integers(1, n - 1); sotto[k] += g.uniform(0.05, 0.11)
    L = np.maximum(sopra - sotto, 0.12)
    ze = SPORGE + 0.075 * (dado(i, j, 2) - 0.5) + alza
    def z(y, bordo=0.0):
        su = np.clip((y - sotto) / L, 0, 1.2)
        return ze - (PENDE + alza * 0.6) * (y - punta) - 0.070 * w ** 2 + 0.050 * np.exp(-(u / 0.13) ** 2) * (1 - 0.55 * su) + 0.028 * np.sin(np.pi * np.clip(su, 0, 1)) - bordo
    righe = [(sotto + 0.13, 0.115, 0.10, 0.1, 0.0), (sotto + 0.006, 0.062, 0.55, 0.75, 0.0), (sotto + 0.012, 0.016, 1.0, 1.0, None), (sotto + 0.075, 0.0, 1.0, 0.55, None)]
    if fine:
        righe.append((sotto + 0.075 + (L - 0.075) * 0.48, 0.0, 0.97, 0.16, None))
    righe.append((sopra + 0.10, 0.0, 0.10, 0.0, None))
    P, luce, sp, U = [], [], [], []
    for y, giu, lu, s, v in righe:
        P.append(np.stack([cx + u * PL * 0.507, y, z(y, giu)], 1)); solco = 1 - 0.45 * liscio(0.72, 1.0, w)
        luce.append(lu * solco); sp.append(np.clip(s + 0.35 * np.exp(-(u / 0.10) ** 2) * (lu > 0.5), 0, 1)); U.append(np.stack([4.0 * numero + u, (y - sotto) / L if v is None else np.zeros(n)], 1))
    P = np.array(P)
    if storta:
        c = V(cx, punta + 1.15, 0); g = giro(2, np.degrees(storta)); P = (P - c) @ g.T + c
    P[..., 2] += piega(P[..., 1])
    return r.griglia(P, np.array(luce), np.array(sp), m, np.array(U))


def scaglie(r, senza=(), y1=ALTO, fino=5.4, x0=-META, x1=META, alzate=None, file0=0):
    """Tutta la parete. `senza`: (x, y, raggio x, raggio y) dove non ce ne sono."""
    alzate = alzate or {}
    for j in range(file0, int(y1 / PA) + 1):
        for i in range(int(np.floor(x0 / PL)) - 1, int(np.ceil(x1 / PL)) + 1):
            cx, cy = (i + 0.5 * (j % 2)) * PL, _punta(i, j) + 0.62
            if cx < x0 - PL * 0.42 or cx > x1 + PL * 0.42 or any(((cx - a) / c) ** 2 + ((cy - b) / d) ** 2 < 1 for a, b, c, d in senza):
                continue
            al, st = alzate.get((i, j), (0.0, (dado(i, j, 7) - 0.5) * 0.07))
            scaglia(r, i, j, int(dado(i, j, 4) * 63), al, st, 2 if cy < 3.7 else cy < fino)


def carne(r, x0=-META - 0.1, x1=META + 0.1, y1=ALTO + 0.3, z=-0.10, nx=4, ny=9, gonfia=0.05, seme=3):
    """Quello che c'è sotto le scaglie: la seconda materia, che si accende col respiro."""
    x = np.linspace(x0, x1, nx + 1); y = np.linspace(0.0, y1, ny + 1); X, Y = np.meshgrid(x, y); q = np.stack([X.ravel(), Y.ravel(), np.zeros(X.size)], 1)
    Z = z + gonfia * (rumore(q, 1.1, seme) - 0.5).reshape(X.shape) * 2 + piega(Y)
    r.griglia(np.stack([X, Y, Z], 2), 0.8, 0.1, 1, np.stack([X, Y], 2))


def zoccolo(r, x0=-META - 0.12, x1=META + 0.12, seme=1):
    """Il piede del muro: lamiere pesanti imbullonate, che i fabbri hanno messo dove passano i carrelli."""
    caso = np.random.default_rng(seme); n = 4; x = np.linspace(x0, x1, n + 1)
    for k in range(n):
        a, b = x[k] + 0.012, x[k + 1] - 0.012; h = 0.46 + 0.05 * caso.uniform(-1, 1); dz = 0.025 * caso.uniform(-1, 1); xs = np.linspace(a, b, 3); bozzo = 0.018 * caso.uniform(-1, 1)
        profilo = [(0.0, 0.345, 0.55, 0.3), (h - 0.03, 0.325, 1.0, 0.45), (h, 0.300, 1.0, 1.0), (h + 0.01, 0.262, 0.95, 0.8), (h + 0.01, 0.05, 0.35, 0.1)]
        P = np.stack([np.stack([xs, np.full(3, y), z + dz + V(0, bozzo, 0) * (0 < y < h)], 1) for y, z, _, _ in profilo])
        r.griglia(P, np.array([[q[2]] for q in profilo]), np.array([[q[3]] for q in profilo]), 2, np.stack([np.stack([xs, np.full(3, y)], 1) for y, *_ in profilo]))
        for s in (a + 0.13, b - 0.13):
            r.chiodo((s, h - 0.115, 0.326 + dz), 0.045, 0.034, 5)
    # una sbarra tonda davanti, contro cui strusciano i carrelli
    ang = np.arange(6) * 2 * np.pi / 5; xs = np.linspace(x0, x1, 5)
    r.griglia(np.stack([np.stack([np.full(6, s), 0.215 + 0.040 * np.sin(ang), 0.358 + 0.040 * np.cos(ang)], 1) for s in xs]), 1.0, 0.6, 2, chiusa=True)


def cerchiatura(r, y=4.58, larga=0.34, x0=-META - 0.12, x1=META + 0.12, seme=2, z=0.355):
    """La fascia di ferro battuto che stringe il fianco del drago a mezza altezza: passa sopra le scaglie, e fra l'una e l'altra ci sono i chiodi."""
    x = np.linspace(x0, x1, 9); caso = np.random.default_rng(seme)
    zz = z + 0.020 * np.cos(x / PL * 2 * np.pi) + caso.uniform(-0.006, 0.006, 9) + piega(np.full(9, y))
    r.fascia(np.stack([x, np.full(9, y), zz], 1), larga, 0.07, 0.022, seme=seme)
    for k in np.arange(-1.5, 1.51):
        for dy in (-0.095, 0.095):
            if abs(k * PL) < x1:
                r.chiodo((k * PL, y + dy, z + 0.018 + piega(y)), 0.052, 0.040, 6)


def muro_a():
    """La campata sana: tutte le scaglie al loro posto, una un poco sollevata."""
    r = Rete(); scaglie(r, alzate={(1, 3): (0.06, 0.09), (-1, 6): (0.05, -0.10)}); carne(r); zoccolo(r); cerchiatura(r); return r.forma()


def toppa(r, c, mezzo, g, z, seme, manca=(1, 1), alza=(-1, 1)):
    """Una lastra di ferro battuto a mano, inchiodata dove manca una scaglia: l'orlo è storto, la faccia ammaccata, un angolo (`manca`) non c'è più e uno (`alza`) si è sollevato col suo
    chiodo; pochi chiodi, grossi, solo lungo l'orlo. (Coi bulloni in fila pareva la lamiera di un'officina.) `c` = (x, y), `mezzo` = mezze misure, `z` = il davanti."""
    caso = np.random.default_rng(seme); a, b = mezzo; nx, ny = max(int(a / 0.105), 5), max(int(b / 0.105), 5); U, W = np.meshgrid(np.linspace(-1, 1, nx), np.linspace(-1, 1, ny))
    e = caso.uniform(-0.030, 0.022, (2, 2, ny)); f = caso.uniform(-0.030, 0.022, (2, 2, nx)); X = U * a; Y = W * b
    X = X + np.where(U > 0, e[0, 0][:, None], -e[0, 1][:, None]) * np.abs(U) ** 3; Y = Y + np.where(W > 0, f[0, 0][None], -f[0, 1][None]) * np.abs(W) ** 3
    lato = min(a, b) * 0.62; fuori = np.clip((manca[0] * X / 1 + manca[1] * Y / 1) - (a + b - lato), 0, None); fuori = fuori * (1 + 0.0 * X); X = X - manca[0] * fuori * 0.5; Y = Y - manca[1] * fuori * 0.5                 # l'angolo che manca
    X = X + (fuori > 0) * caso.uniform(-0.022, 0.022, X.shape); Y = Y + (fuori > 0) * caso.uniform(-0.022, 0.022, X.shape)
    su = np.clip(1 - np.hypot(X - alza[0] * a, Y - alza[1] * b) / (min(a, b) * 0.95), 0, 1); co, si = np.cos(g), np.sin(g)
    Z = z + 0.022 * (caso.random(X.shape) - 0.5) + 0.030 * np.sin(X * 2.3 + seme) * np.cos(Y * 2.0) + 0.21 * su ** 1.8; X, Y = X - alza[0] * 0.05 * su ** 2, Y - alza[1] * 0.05 * su ** 2
    P = np.stack([c[0] + X * co - Y * si, c[1] + X * si + Y * co, Z], 2); orlo = np.maximum(np.abs(U), np.abs(W)) > 0.999; r.griglia(P, 1.0, np.where(orlo, 0.80, 0.15), 2, np.stack([X, Y], 2), guarda=V(0, 0, 1))
    giro_ = np.concatenate([P[0, :-1], P[:-1, -1], P[-1, :0:-1], P[:0:-1, 0]]); giro_ = np.concatenate([giro_, giro_[:1]]); m_ = V(c[0], c[1], z); L = np.stack([giro_, giro_ + (giro_ - m_) * V(0.006, 0.006, 0) - V(0, 0, 0.026), giro_ - V(0, 0, 0.055)])
    r.griglia(L, np.array([[1.0], [0.8], [0.3]]), np.array([[0.9], [0.7], [0.1]]), 2, L[..., :2], guarda=(giro_ - m_) * V(1, 1, 0.01))
    k = max(int(round(2 * a / 0.62)), 1); q = [(s1 * (a - 0.10), s2 * (b - 0.10)) for s1 in (-1, 1) for s2 in (-1, 1) if (s1, s2) not in (tuple(manca), tuple(alza))] + [(-a + 0.10 + (2 * a - 0.20) * (i + 1) / (k + 1) + caso.uniform(-0.07, 0.07), s * (b - 0.095)) for i in range(k) for s in (-1, 1)] + [(s * (a - 0.095), caso.uniform(-0.12, 0.12)) for s in (-1, 1)]
    for i, (x, y) in enumerate(q):
        if manca[0] * x + manca[1] * y < a + b - lato - 0.10 and np.hypot(x - alza[0] * a, y - alza[1] * b) > 0.22 and i != 3:
            x, y = x + caso.uniform(-0.02, 0.02), y + caso.uniform(-0.02, 0.02); r.chiodo((c[0] + x * co - y * si, c[1] + x * si + y * co, z + 0.030 * np.sin(x * 2.3 + seme) * np.cos(y * 2.0) + 0.004), caso.uniform(0.046, 0.060), 0.040, 6, giro_=caso.uniform(0, 1))


def fasci(r, cx, cy, a, b, seme, quanti=6):
    """La carne di roccia che si vede dove una scaglia manca: fasci in piedi, tesi e storti, uno accosto all'altro (centro e mezze misure)."""
    caso = np.random.default_rng(seme); y = np.linspace(-1, 1, 6); g = np.arange(7) * 2 * np.pi / 6
    for i in range(quanti):
        u = (i + 0.5) / quanti * 2 - 1; q = np.stack([cx + a * u + 0.055 * np.sin(y * 2.2 + i * 1.7) + caso.uniform(-0.02, 0.02, 6), cy + b * 1.12 * y, -0.05 + 0.07 * (1 - u * u) + 0.035 * np.cos(y * 1.9 + i * 2.1) - 0.20 * np.abs(y) ** 3.5 + piega(cy + b * y)], 1)
        r.tubo(q, a / quanti * caso.uniform(1.0, 1.45) * (1 + 0.28 * np.sin(y * 2.6 + i * 1.3)) * (1 - 0.72 * np.abs(y) ** 4), 6, m=1, luce=(0.20 + 0.80 * np.maximum(np.cos(g), 0))[None] * (1 - 0.75 * np.abs(y) ** 3)[:, None], spigolo=0.2, tappi=False)


def muro_d():
    """La campata ferita: all'altezza degli occhi manca una scaglia, e sotto si vede la carne di roccia; quella accanto è mezza staccata, girata sul suo ultimo legamento."""
    r = Rete(); scaglie(r, senza=((0.0, 2.34, 0.45, 0.35),), alzate={(-1, 3): (0.15, 0.26), (1, 4): (0.07, -0.12), (-2, 5): (0.05, 0.10)}); carne(r); fasci(r, 0.0, 2.42, 0.66, 0.86, 21)
    zoccolo(r, seme=13); cerchiatura(r, seme=14)
    for x, y in ((-0.34, 2.02), (0.30, 1.96)):                                        # i due chiodi che la tenevano
        r.chiodo((x, y, 0.06), 0.040, 0.075, 6)
    return r.forma()


def muro_b():
    """La campata rattoppata: qui le scaglie sono cadute e i fabbri hanno messo quello che avevano. Una, in alto, non l'ha ancora coperta nessuno."""
    r = Rete()
    scaglie(r, senza=((0.42, 2.55, 1.02, 0.95), (-1.17, 6.75, 0.62, 0.55)), alzate={(-2, 2): (0.10, 0.16), (-1, 4): (0.05, -0.08)}); carne(r); zoccolo(r, seme=5); cerchiatura(r, seme=6)
    toppa(r, (0.40, 2.58), (0.98, 0.86), 0.055, 0.345, 4, (-1, -1), (1, -1)); toppa(r, (0.86, 3.26), (0.54, 0.42), -0.12, 0.425, 5, (1, 1), (-1, -1))
    return r.forma()


# ------------------------------------------------------------------ le ossa
def osso(k, x, s, t, a, b, seme=0, p=None):
    """La sezione di una costola: una lama larga (mezza misura a) con una chiglia che guarda la sala (fino a b): così la luce radente la disegna per tutto il lungo."""
    piatto = tondo(x, t + b * 0.36, a, b * 0.60, 0.92 * np.minimum(a, b * 0.60)); chiglia = tondo(x, t - b * 0.10, a * 0.38, b * 0.90, 0.80 * np.minimum(a * 0.38, b * 0.9))
    d = fondi(piatto, chiglia, 0.16)
    if p is not None:
        d = d + 0.040 * (rumore(p, 1.1, seme) - 0.5) + 0.018 * (rumore(p, 3.2, seme + 3) - 0.5)
    k.piu(d); return k


def spina(k, x, u, v, arco, s0, b, lunga, r, giu=0.75):
    """Una spina che esce dalla chiglia e si piega verso il piede della costola. u, v: le coordinate del piano dell'arco."""
    q, t = arco.dove(s0); n = np.array([-t[1], t[0]]) * arco.dentro; p = np.stack([x, u, v], 1)
    pt = [q + n * b * 0.35, q + n * (b * 0.80 + lunga * 0.45) - t * lunga * giu * 0.25, q + n * (b * 0.80 + lunga * 0.86) - t * lunga * giu]
    k.piu(catena(p, *curva([(0.0,) + tuple(z) for z in pt], [r, r * 0.62, 0.018], 5), 0.02), 0.09); return k


def collare(k, x, s, t, dove, alto, a, b, spesso=0.055, bulloni=True, seme=0, m=2):
    """Una fascia di ferro stretta attorno a un osso: due mezze, con le orecchie imbullonate ai lati e un orlo rialzato sopra e sotto."""
    l = np.abs(s - dove); r = 0.72 * np.minimum(a, b)
    fuori = tondo(x, t, a + spesso, b + spesso, r); f = np.maximum(fuori, l - alto / 2)
    k.piu(f, 0.008, m)
    k.piu(np.hypot(np.maximum(np.abs(fuori) - 0.012, 0), l - alto / 2 + 0.035) - 0.026, 0.008, m)
    if bulloni:
        o = np.maximum(np.maximum(np.abs(np.abs(x) - a - spesso - 0.055) - 0.085, np.abs(t) - 0.052), l - alto * 0.36) - 0.010
        k.piu(o, 0.012, m)
        for q in (-1, 1):
            k.piu(np.maximum(np.hypot(s - dove - q * alto * 0.20, np.abs(x) - a - spesso - 0.088) - 0.040, np.abs(t) - 0.090) - 0.006, 0.004, m)
    return k


G_ARCO = Arco([(-2.40, -0.10), (-1.0, -0.06), (0.4, 0.0), (1.8, 0.015), (3.2, 0.09), (4.6, 0.32), (6.0, 0.84), (7.35, 1.78), (8.5, 3.15), (9.42, 5.0), (10.03, 7.2), (10.36, 9.6), (COLMO, MEZZA)], 5, 1.0)
G_S = G_ARCO.lungo_a(0.0, 0)          # quanti metri di curva stanno sotto il pavimento


def _misure_grande(s):
    y = s - G_S; n = G_ARCO.lungo - G_S
    a = np.interp(y, [-2.5, 0.0, 0.9, 2.2, 4.4, 7.0, 11.0, n - 2.4, n - 0.8, n], [0.66, 0.50, 0.41, 0.375, 0.47, 0.50, 0.42, 0.315, 0.31, 0.40])
    b = np.interp(y, [-2.5, 0.0, 0.9, 2.2, 4.4, 7.0, 11.0, n - 2.4, n - 0.8, n], [0.52, 0.335, 0.300, 0.300, 0.44, 0.47, 0.40, 0.300, 0.29, 0.36])
    return a, b


def _costola_grande(p):
    s, t, oltre = G_ARCO.misura(p[:, 1], p[:, 2]); a, b = _misure_grande(s); x = p[:, 0]; k = Corpo(len(p))
    osso(k, x, s, t, a, b, 11, p)
    k.d = np.maximum(k.d, oltre)
    y = s - G_S
    for s0, lunga, r in ((5.9, 0.80, 0.150), (7.5, 0.98, 0.165), (9.3, 0.74, 0.145), (11.2, 0.52, 0.120)):
        spina(k, x, p[:, 1], p[:, 2], G_ARCO, G_S + s0, float(np.interp(s0, [4.4, 7.0, 11.0], [0.44, 0.47, 0.40])), lunga, r)
    # due fenditure lunghe, e una scheggia saltata via a metà dell'arco
    for x0, y0, y1, w in ((0.13, 1.4, 3.3, 0.018), (-0.10, 6.2, 8.9, 0.022), (0.06, 11.0, 13.4, 0.018)):
        k.meno(np.maximum(np.hypot(x - x0 - 0.05 * np.sin(y * 2.3 + x0 * 40) - 0.02 * np.sin(y * 7.0), t - b) - w * (1 - ((y - (y0 + y1) / 2) / ((y1 - y0) / 2)) ** 2).clip(0, 1) - 0.004, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2), 0.02)
    collare(k, x, s, t, G_S + 0.36, 0.72, a, b, 0.045, False)                         # lo zoccolo di ferro
    collare(k, x, s, t, G_ARCO.lungo_a(4.58, 0), 0.40, a, b, 0.055)
    collare(k, x, s, t, G_ARCO.lungo_a(8.2, 0), 0.30, a, b, 0.045)
    return k.fine()


def _uv_arco(arco, misure, inizio=0.0, piano=(1, 2), lato=0):
    def f(p):
        s, t, _ = arco.misura(p[:, piano[0]], p[:, piano[1]]); a, b = misure(s); return np.stack([np.arctan2(p[:, lato] / a, t / b) * 0.30, s - inizio], 1)
    return f


def costola_grande():
    """Mezza volta: dal pavimento (o dalla lava, due metri più giù) lungo il muro, e poi sopra la sala fino alla spina dorsale."""
    return scolpisci(_costola_grande, (-0.90, -2.62, -0.95), (0.90, 11.30, MEZZA + 0.22), 0.050, 4800, _uv_arco(G_ARCO, _misure_grande, G_S))


C_ARCO = Arco([(-0.30, 0.0), (0.7, 0.01), (2.0, 0.015), (3.4, 0.08), (4.8, 0.31), (6.1, 0.74), (7.3, 1.36), (8.3, 2.16), (8.95, 3.0), (9.2, 3.75)], 5, 1.0)
C_S = C_ARCO.lungo_a(0.0, 0)


def _misure_corta(s):
    y = s - C_S; n = C_ARCO.lungo - C_S
    return np.interp(y, [0, 0.9, 2.2, 4.4, 6.6, n - 1.4, n], [0.50, 0.41, 0.375, 0.43, 0.36, 0.19, 0.024]), np.interp(y, [0, 0.9, 2.2, 4.4, 6.6, n - 1.4, n], [0.335, 0.300, 0.300, 0.40, 0.34, 0.18, 0.022])


def _costola_corta(p):
    s, t, oltre = C_ARCO.misura(p[:, 1], p[:, 2]); a, b = _misure_corta(s); x = p[:, 0]; k = Corpo(len(p))
    osso(k, x, s, t, a, b, 23, p); k.d = np.maximum(k.d, oltre); y = s - C_S
    for s0, lunga, r in ((5.6, 0.62, 0.135), (7.0, 0.50, 0.110)):
        spina(k, x, p[:, 1], p[:, 2], C_ARCO, C_S + s0, 0.36, lunga, r)
    for x0, y0, y1, w in ((-0.12, 1.2, 3.6, 0.018), (0.08, 5.4, 7.6, 0.020)):
        k.meno(np.maximum(np.hypot(x - x0 - 0.05 * np.sin(y * 2.3 + x0 * 40), t - b) - w * (1 - ((y - (y0 + y1) / 2) / ((y1 - y0) / 2)) ** 2).clip(0, 1) - 0.004, np.abs(y - (y0 + y1) / 2) - (y1 - y0) / 2), 0.02)
    collare(k, x, s, t, C_S + 0.36, 0.72, a, b, 0.045, False); collare(k, x, s, t, C_ARCO.lungo_a(4.58, 0), 0.40, a, b, 0.055)
    return k.fine()


def costola_corta():
    """La costola fluttuante: si stacca dal muro e finisce in punta. Per le pareti di testa e per gli angoli."""
    return scolpisci(_costola_corta, (-0.80, -0.42, -0.66), (0.80, 9.65, 4.05), 0.042, 3000, _uv_arco(C_ARCO, _misure_corta, C_S))


S_ARCO = Arco([(3.02, -0.30), (2.95, 0.8), (2.93, 2.0), (2.84, 3.2), (2.50, 4.3), (1.82, 5.15), (0.95, 5.62), (0.0, 5.78)], 6, 1.0)


def _misure_stretta(s):
    n = S_ARCO.lungo; return np.interp(s, [0, 1.2, 2.6, 4.4, 6.4, n], [0.40, 0.31, 0.285, 0.34, 0.30, 0.30]), np.interp(s, [0, 1.2, 2.6, 4.4, 6.4, n], [0.34, 0.31, 0.31, 0.37, 0.31, 0.27])


def _costola_stretta(p):
    q = specchia(p); s, t, oltre = S_ARCO.misura(q[:, 0], q[:, 1]); a, b = _misure_stretta(s); z = p[:, 2]; k = Corpo(len(p))
    osso(k, z, s, t, a, b, 31, p); k.d = np.maximum(k.d, np.where(p[:, 1] < 1.0, -0.32 - p[:, 1], -9.0))
    for s0, lunga, r in ((4.5, 0.42, 0.105), (5.7, 0.36, 0.095)):
        spina(k, z, q[:, 0], q[:, 1], S_ARCO, s0, 0.36, lunga, r)
    # la vertebra che le tiene insieme, con la chiglia che pende
    x, y = p[:, 0], p[:, 1] - 6.02
    k.piu(np.maximum(np.hypot(x, y * 1.15) - 0.34 - 0.14 * np.clip(np.abs(z) / 0.42, 0, 1.3) ** 2.0, np.abs(z) - 0.50), 0.12)
    k.piu(ellissoide(p, (0, 5.62, 0.02), (0.090, 0.42, 0.30)), 0.10)
    # le due facce del rocchetto sono scavate, con l'orlo consumato e il foro del midollo (piatte parevano due piatti appesi)
    k.meno(ellissoide(specchia(p[:, [2, 1, 0]]), (0.56, 6.02, 0), (0.17, 0.34, 0.385)) + 0.03 * (rumore(p, 6.0, 37) - 0.5), 0.05); k.meno(np.maximum(np.hypot(x, y - 0.02) - 0.085, 0.12 - np.abs(z)), 0.03)
    collare(k, z, s, t, 0.66, 0.60, a, b, 0.040, False); collare(k, z, s, t, 3.75, 0.30, a, b, 0.045)
    return k.fine()


def costola_stretta():
    """L'arco intero dei corridoi, larghi sei metri: le due costole si toccano in alto."""
    def uv(p):
        q = specchia(p); s, t, _ = S_ARCO.misura(q[:, 0], q[:, 1]); a, b = _misure_stretta(s); return np.stack([np.arctan2(p[:, 2] / a, t / b) * 0.24, s], 1)
    return scolpisci(_costola_stretta, (-3.66, -0.45, -0.76), (3.66, 6.80, 0.76), 0.0385, 4000, uv)


def _vertebra(p):
    x, y, z = p.T; q = specchia(p); k = Corpo(len(p)); az = np.abs(z)
    r = 0.40 + 0.21 * np.clip(az / 0.98, 0, 1.2) ** 2.4 - 0.05 * np.exp(-((az - 1.02) / 0.05) ** 2)
    k.piu(np.maximum(np.hypot(x, y * 1.10) - r, az - 1.03) + 0.03 * (rumore(p, 2.0, 41) - 0.5))
    k.piu(ellissoide(p, (0, -0.52, 0.0), (0.095, 0.40, 0.66)), 0.12)                                    # la chiglia, che pende
    k.piu(ellissoide(p, (0, -0.86, 0.10), (0.080, 0.17, 0.30)), 0.08)
    # le ali: tengono le costole
    k.piu(catena(q, *curva([(0.30, 0.02, -0.02), (0.70, -0.06, -0.04), (1.10, -0.26, 0.00), (1.42, -0.52, 0.06)], [0.25, 0.20, 0.17, 0.19], 5), 0.03, (1.0, 1.0, 0.72)), 0.12)
    k.piu(ellissoide(q, (1.45, -0.55, 0.07), (0.20, 0.17, 0.25)), 0.08)
    k.piu(catena(q, *curva([(0.20, 0.30, 0.1), (0.52, 0.62, 0.0), (0.60, 0.98, -0.12)], [0.20, 0.14, 0.05], 4), 0.02), 0.10)     # le corna di sopra
    for zz in (-0.62, 0.62):                                                                                                      # i solchi degli anelli
        k.meno(np.hypot(np.hypot(x, y * 1.10) - 0.545, z - zz) - 0.022, 0.03)
    return k.fine()


def vertebra():
    """Un anello della spina dorsale, lungo 2,2 metri (asse z), visto dal basso: il corpo a rocchetto, la chiglia, le ali a cui si attaccano le costole."""
    return scolpisci(_vertebra, (-1.82, -1.18, -1.18), (1.82, 1.24, 1.18), 0.034, 2300, lambda p: np.stack([np.arctan2(p[:, 0], p[:, 1]) * 0.45, p[:, 2]], 1))


# ------------------------------------------------------------------ lumi e varchi
def _uv_canna(asse=1, r=0.2, c=(0.0, 0.0)):
    """Venatura per le cose in piedi (o coricate): metri attorno, metri per il lungo."""
    altri = [i for i in range(3) if i != asse]
    return lambda p: np.stack([np.arctan2(p[:, altri[0]] - c[0], p[:, altri[1]] - c[1]) * r, p[:, asse]], 1)


def _uv_assi(assi):
    """La stessa venatura quando nel pezzo ci sono più cose in piedi (i denti): ognuna ha il suo asse, da a a b, e la cucitura sta dietro. Con un asse solo in mezzo al pezzo, sui denti
    lontani la fibra veniva stirata quindici volte e parevano coni di plastica."""
    def uv(p):
        vicino = np.full(len(p), 9e9); U = np.zeros((len(p), 2))
        for i, (a, b, r) in enumerate(assi):
            a, b = V(*a), V(*b); l = b - a; h = np.linalg.norm(l); u = l / h; e1 = np.cross(u, V(0, 0, 1)); e1 /= np.linalg.norm(e1); e2 = np.cross(e1, u)
            q = p - a; t = q @ u; w = np.clip(t, 0, h); d = np.linalg.norm(q - w[:, None] * u, axis=1) - r * (1 - 0.7 * w / h); qui = d < vicino
            vicino[qui] = d[qui]; U[qui] = np.stack([np.arctan2(q @ e1, q @ e2) * r + 3.1 * i + 1.5, t + 1.7 * i + 0.5], 1)[qui]
        return U
    return uv


def _torcia(p):
    x, y, z = p.T; q = specchia(p); k = Corpo(len(p)); c = V(0, 2.80, 0.80)
    # il polso esce dalle scaglie, il palmo sta sotto la gabbia
    k.piu(catena(p, *curva([(0, 2.02, 0.10), (0, 2.12, 0.34), (0, 2.30, 0.56), (0, 2.40, 0.74)], [0.17, 0.135, 0.125, 0.15], 5), 0.03))
    for i in range(4):                                                              # le scaglie del polso
        k.piu(ellissoide(p, (0, 2.10 + i * 0.075, 0.24 + i * 0.13), (0.155, 0.055, 0.085)), 0.02)
    # quattro artigli: due davanti, due di fianco, che si chiudono sulla gabbia
    for ang, alto in ((38, 1.0), (118, 0.92)):
        s, co = np.sin(np.radians(ang)), np.cos(np.radians(ang))
        pt = [(0.07 * s, 2.40, 0.80 + 0.07 * co), (0.29 * s, 2.44, 0.80 + 0.29 * co), (0.375 * s, 2.66, 0.80 + 0.375 * co), (0.335 * s, 2.66 + 0.30 * alto, 0.80 + 0.335 * co), (0.20 * s, 2.66 + 0.50 * alto, 0.80 + 0.20 * co)]
        k.piu(catena(q, *curva(pt, [0.095, 0.092, 0.070, 0.048, 0.008], 6), 0.02), 0.035)
        k.piu(ellissoide(q, pt[1], (0.085, 0.080, 0.085)), 0.03)                    # la nocca
    # la gabbia di ferro: due cerchi e le stecche; dentro, le braci
    r = np.hypot(x, z - 0.80)
    for yy, rr in ((2.60, 0.215), (2.90, 0.275)):
        k.piu(tondo(r - rr, y - yy, 0.018, 0.030, 0.012), 0.0, 2)
    a = np.arctan2(x, z - 0.80); n = 8; da = (a + np.pi / n) % (2 * np.pi / n) - np.pi / n; rs = 0.215 + (y - 2.60) * 0.20
    k.piu(np.maximum(np.hypot(da * r, r - rs) - 0.014, np.abs(y - 2.76) - 0.18), 0.006, 2)
    k.piu(np.maximum(r - 0.205, np.abs(y - 2.58) - 0.022) - 0.010, 0.006, 2)
    k.d = np.maximum(k.d, 0.02 - z)
    return k.fine()


def _pezzi(p, c, r, alto, quanti, grossi, seme):
    """Un mucchietto di carboni: pezzi spigolosi appoggiati uno sull'altro, più alti in mezzo. Fra l'uno e l'altro resta la fessura (niente sfumature)."""
    caso = np.random.default_rng(seme); d = np.full(len(p), 9.0)
    for i in range(quanti):
        q = r * 0.90 * np.sqrt((i + 0.35) / quanti); a = i * 2.39996 + caso.uniform(-0.35, 0.35); g = caso.uniform(*grossi) * (1.18 - 0.35 * q / r)
        w = p - V(*c) - V(q * np.sin(a), alto * (1 - (q / r) ** 2) - 0.25 * g, q * np.cos(a)); n = caso.normal(size=(8, 3)); n /= np.linalg.norm(n, axis=1, keepdims=True)
        d = np.minimum(d, np.maximum((w @ n.T - g * caso.uniform(0.55, 0.95, 8)).max(1), np.linalg.norm(w * V(1, 1.12, 1), axis=1) - 1.08 * g))
    return d


def carboni(c, r, alto, quanti, grossi, seme, passo, triangoli):
    """Le braci di un lume: scure sulla crosta, vive nelle fessure (seconda materia; quanto scotta lo dice B, che viene da quanto il punto sta in fondo)."""
    def f(p):
        k = Corpo(len(p)); k.piu(_pezzi(p, c, r, alto, quanti, grossi, seme), 0.0, 1); k.piu(ellissoide(p - V(*c), (0, -0.02, 0), (r * 0.92, alto * 0.62, r * 0.92)), 0.0, 1); return k.fine()
    q = scolpisci(f, V(*c) - V(r + 0.06, 0.10, r + 0.06), V(*c) + V(r + 0.06, alto + 0.12, r + 0.06), passo, triangoli)
    fondo = np.linalg.norm((q[0] - V(*c)) / V(r * 0.92, alto * 0.62, r * 0.92), axis=1) - 1.0                      # 0 = sul letto, fra un pezzo e l'altro
    q[2][:, 2] = np.clip(1.05 - 1.25 * np.clip(fondo, 0, 1) - 0.75 * np.clip(q[2][:, 0] - 0.45, 0, 1), 0.06, 1.0); return q


def torcia():
    """Un artiglio cresciuto fuori dalle scaglie che i fabbri usano da portalume: stringe una gabbia di ferro piena di carboni accesi."""
    return unisci(scolpisci(_torcia, (-0.50, 1.80, -0.06), (0.50, 3.30, 1.30), 0.0165, 2600, _uv_canna(1, 0.12, (0.0, 0.80))), carboni((0.0, 2.615, 0.80), 0.205, 0.15, 13, (0.056, 0.082), 5, 0.0118, 1500))


VARCO, V_ALTO = 6.0, 4.6
Z_ARCO = Arco([(3.34, -0.25), (3.32, 0.9), (3.30, 2.1), (3.18, 3.2), (2.80, 4.25), (2.12, 5.15), (1.16, 5.90), (0.10, 6.50), (-0.86, 7.08), (-1.55, 7.78), (-1.92, 8.55)], 5, 1.0)


def _misure_zanna(s):
    n = Z_ARCO.lungo; q = [0, 0.8, 2.5, 4.4, 6.0, 7.6, n - 1.7, n - 0.7, n]
    return np.interp(s, q, [0.47, 0.41, 0.38, 0.41, 0.43, 0.40, 0.27, 0.14, 0.02]), np.interp(s, q, [0.80, 0.77, 0.75, 0.76, 0.82, 0.82, 0.42, 0.17, 0.02])


def _zanna(p):
    """Una delle due zanne che fanno la porta: sale dallo stipite, si piega e passa oltre la compagna. Dopo la croce esce dal muro, dalla parte di chi guarda."""
    s, t, oltre = Z_ARCO.misura(p[:, 0], p[:, 1]); a, b = _misure_zanna(s); esce = liscio(7.4, Z_ARCO.lungo - 1.0, s); z = p[:, 2] + 0.30 - esce * (0.62 + piega(p[:, 1])); k = Corpo(len(p))
    piatto = tondo(t, z, a, b, 0.92 * np.minimum(a, b)); filo = tondo(t - a * 0.55, z, a * 0.62, b * 0.55, 0.55 * np.minimum(a * 0.62, b * 0.55))      # la chiglia sotto l'arco
    d = fondi(piatto, filo, 0.12) + 0.05 * (rumore(p, 1.0, 51) - 0.5) + 0.020 * (rumore(p, 3.4, 52) - 0.5)
    k.piu(np.maximum(d, oltre), 0.0, 3)
    for z0, s0, s1 in ((0.20, 1.6, 3.6), (-0.24, 4.0, 5.9), (0.30, 5.4, 7.0)):      # le fenditure del dente vecchio
        k.meno(np.maximum(np.hypot(z - z0 - 0.05 * np.sin(s * 2.7), t - a) - 0.022 * (1 - ((s - (s0 + s1) / 2) / ((s1 - s0) / 2)) ** 2).clip(0, 1) - 0.003, np.abs(s - (s0 + s1) / 2) - (s1 - s0) / 2), 0.02)
    for dove, alto, sp in ((0.62, 0.70, 0.045), (4.05, 0.36, 0.05)):                # il ferro
        l = np.abs(s - dove); fuori = tondo(t, z, a + sp, b + sp, 0.7 * np.minimum(a, b)); k.piu(np.maximum(fuori, l - alto / 2), 0.008, 2)
        k.piu(np.hypot(np.maximum(np.abs(fuori) - 0.012, 0), l - alto / 2 + 0.035) - 0.026, 0.008, 2)
    return k.fine()


def _legatura(p):
    """Alla croce delle zanne: giri di fascia e un chiodo grosso; sotto pende l'occhio di brace, che ha il colore dell'ala in cui si entra."""
    x, y, z = p.T; k = Corpo(len(p)); zc = z + 0.30; yc = y - 6.56
    for ang in (32, 148):
        g = np.radians(ang); u = x * np.cos(g) + yc * np.sin(g); w = -x * np.sin(g) + yc * np.cos(g)
        fuori = tondo(w, zc, 0.47, 0.86, 0.36)
        for q in (-0.62, 0.62):
            k.piu(np.maximum(np.abs(fuori) - 0.024, np.abs(u - q) - 0.105) - 0.008, 0.01, 2)
    for lato in (1, -1):
        k.piu(ellissoide(p, (0, 6.56, -0.30 + lato * 0.83), (0.19, 0.19, 0.10)), 0.02, 2)
    # l'occhio: due mezzelune di ferro in piedi, e fra loro la fessura accesa
    y0 = 5.28; yy = (y - y0) / 0.66; meta = 0.330 * np.sqrt(np.clip(1 - yy ** 2, 0, 1)); orlo = np.maximum(np.abs(np.abs(x) - meta) - 0.036, np.abs(zc) - 0.125)
    k.piu(np.maximum(orlo, np.abs(y - y0) - 0.66) - 0.012, 0.0, 2)
    k.piu(np.maximum(np.abs(x) / 0.72 + np.abs(zc) * 0.9 - 0.185 * np.sqrt(np.clip(1 - (yy * 1.06) ** 2, 0, 1)), np.abs(y - y0) - 0.62), 0.0, 1)
    for q in (-0.38, 0.0, 0.38):
        w = 0.330 * np.sqrt(1 - (q / 0.66) ** 2); k.piu(np.maximum(np.hypot(y - y0 - q, np.abs(zc) - 0.11) - 0.021, np.abs(x) - w), 0.006, 2)
    k.piu(capsula(p, V(0, y0 + 0.62, -0.30), V(0, 6.30, -0.30), 0.050, 0.050), 0.03, 2)
    k.piu(capsula(p, V(0, y0 - 0.64, -0.30), V(0, y0 - 0.82, -0.30), 0.042, 0.012), 0.03, 2)
    return k.fine()


def specchio(forma, asse=0, z=0.0):
    """La stessa forma vista allo specchio (le facce si rigirano)."""
    p, n = forma[0].copy(), forma[1].copy(); p[:, asse] = 2 * z - p[:, asse]; n[:, asse] *= -1; return (p, n, forma[2], forma[3][:, ::-1]) + tuple(forma[4:])


def sopra(r, w, su, y1=ALTO, davanti=True, dietro=True, z0=-0.6, orlo=0.35):
    """Le scaglie sopra un passaggio largo 2w, davanti e dietro il muro: `su(x)` è l'altezza dell'apertura."""
    def una(q):
        for j in range(int(3.4 / PA), int(y1 / PA) + 1):
            for i in range(-5, 6):
                cx, cy = (i + 0.5 * (j % 2)) * PL, _punta(i, j)
                if abs(cx) < w + orlo and cy + 0.25 > su(cx):
                    scaglia(q, i, j, int(dado(i, j, 4) * 63), 0.0, (dado(i, j, 7) - 0.5) * 0.07, False)
        # la carne dietro, a strisce che seguono l'arco
        xs = np.linspace(-w - orlo, w + orlo, 9); ys = np.linspace(0, 1, 5); X = np.broadcast_to(xs, (5, 9)); Y = su(xs) + (y1 + 0.3 - su(xs)) * ys[:, None]
        q.griglia(np.stack([X, Y, -0.10 + piega(Y)], 2), 0.6, 0.1, 1, np.stack([X, Y], 2))
    if davanti:
        una(r)
    if dietro:
        r.gira = (np.diag([-1.0, 1.0, -1.0]), V(0, 0, z0)); una(r); r.gira = None


def _ogiva(x):
    """L'altezza dell'apertura fra le due zanne."""
    return np.interp(np.abs(x), [0, 1.16, 2.12, 2.80, 3.18, 3.32, 9], [6.15, 5.65, 4.95, 4.05, 3.1, 2.0, 1.5])


def varco():
    """La porta fra due sale: due zanne che si incrociano in alto, legate col ferro, e l'occhio di brace che dice dove si va. Dalla parte del corridoio, sopra, le scaglie;
    dalla parte della sala ci pensa il muro, che continua sopra la porta senza cuciture (sale_forgia.gd, `_sopra_porta`)."""
    def uv(p):
        s, t, _ = Z_ARCO.misura(p[:, 0], p[:, 1]); return np.stack([np.arctan2(p[:, 2] + 0.30, t) * 0.45, s], 1)
    zanna = scolpisci(_zanna, (-2.35, -0.35, -1.35), (4.05, 8.85, 1.75), 0.047, 2900, uv)
    r = Rete(); sopra(r, 3.0, _ogiva, davanti=False)
    altra = muovi(zanna, np.diag([-1.0, 1.0, -1.0]), (0, 0, -0.60))                  # girata, non specchiata: così alla croce una passa davanti e l'altra dietro
    return unisci(zanna, altra, scolpisci(_legatura, (-1.25, 4.38, -1.40), (1.25, 7.55, 0.80), 0.028, 1900), r.forma())


def _palpebra(k, u, v, w, a, b, c, largo=1.0):
    """Un occhio chiuso, grande 2a × 2b, che sporge di c: due palpebre grinzose e, fra loro, la fessura. u, v, w: di lato, in su, in fuori, dal centro."""
    e = ellissoide(np.stack([u, v, w], 1), (0, 0, 0), (a, b, c)); linea = -0.42 * b + 0.42 * b * (u / a) ** 2; g = 0.05 * largo
    ruga = lambda q, f: f * np.exp(-(q / g) ** 2)
    su = np.maximum(e - 0.10 * largo + ruga(v - linea - 0.42 * b, 0.045) + ruga(v - linea - 0.74 * b, 0.040) + ruga(v - linea - 1.02 * b, 0.030), linea - v + 0.055 * largo)
    giu = np.maximum(e - 0.04 * largo + ruga(linea - v - 0.24 * b, 0.040), v - linea + 0.055 * largo)
    k.piu(su, 0.05); k.piu(giu, 0.05); k.piu(e + 0.05 * largo, 0.0, 1)
    k.piu(np.maximum(np.abs(v - linea - 0.13 * largo) - 0.045 * largo, np.abs(e - 0.11 * largo) - 0.05 * largo) - 0.02, 0.04); return k


def _chiave_boss(p):
    """In chiave alla porta del Cuore: un occhio del drago, chiuso, grande come una barca; dalle due parti."""
    x, y, _ = p.T; w = np.abs(p[:, 2] + 0.30); q = np.stack([np.abs(x), y, w], 1); k = Corpo(len(p))
    k.piu(np.maximum(ellissoide(q, (0, 6.95, 0), (2.75, 1.75, 0.92)), 5.35 - y + 0.25 * (x / 2.4) ** 2) - 0.07 * (rumore(p, 1.2, 131) - 0.5))
    _palpebra(k, x, y - 6.85, w - 0.42, 1.80, 0.98, 0.86, 1.45)
    k.piu(catena(q, *curva([(0, 8.10, 0.98), (1.05, 7.98, 1.08), (2.0, 7.42, 0.92), (2.62, 6.62, 0.60)], [0.26, 0.31, 0.27, 0.10], 6), 0.06), 0.16)      # il sopracciglio
    k.piu(catena(q, *curva([(0, 5.72, 0.98), (1.0, 5.90, 0.98), (1.9, 6.32, 0.72)], [0.17, 0.17, 0.08], 5), 0.05), 0.12)
    for sx, sy, l, r in ((0.0, 8.22, 0.95, 0.17), (0.82, 8.10, 0.80, 0.155), (1.55, 7.76, 0.62, 0.135), (2.15, 7.28, 0.46, 0.110)):
        k.piu(catena(q, *curva([(sx, sy - 0.12, 0.98), (sx * 1.10 + 0.02, sy + 0.45 * l, 1.16), (sx * 1.28, sy + 0.96 * l, 1.02)], [r, r * 0.68, 0.015], 5), 0.02), 0.05, 3)
    return k.fine()


def varco_boss():
    """La porta del Cuore, larga otto metri: le stesse zanne, più grandi, e in chiave un occhio che dorme."""
    g = V(8 / 6, 1.12, 1.08)
    def grandi(p):
        d, q = _zanna(p / g); return d * 1.08, q
    def uv(p):
        s, t, _ = Z_ARCO.misura(p[:, 0] / g[0], p[:, 1] / g[1]); return np.stack([np.arctan2(p[:, 2] + 0.30, t) * 0.5, s * 1.2], 1)
    zanna = scolpisci(grandi, V(-2.35, -0.35, -1.35) * g, V(4.05, 8.85, 1.75) * g, 0.056, 3300, uv); r = Rete(); sopra(r, 4.0, lambda x: _ogiva(x * 0.75) * 1.12, davanti=False)
    return unisci(zanna, muovi(zanna, np.diag([-1.0, 1.0, -1.0]), (0, 0, -0.60)), scolpisci(_chiave_boss, (-3.05, 5.05, -1.85), (3.05, 9.45, 1.25), 0.050, 6200), r.forma())


# ------------------------------------------------------------------ le colate
FERITA = (4.80, 0.98, 0.38)         # la ferita da cui esce il metallo: centro, mezza altezza, mezza larghezza


def _mandorla(x, y, c=FERITA):
    """Quanto si è fuori dall'orlo di una mandorla in piedi (sotto zero: dentro)."""
    r = (c[2] ** 2 + c[1] ** 2) / (2 * c[2]); return np.hypot(np.abs(x) + r - c[2], y - c[0]) - r


def _bocca_colata(p):
    """Una ferita a mandorla fra le scaglie, che i fabbri tengono aperta coi ganci: le labbra gonfie, dentro il fuoco, e in fondo la lingua di ghisa che porta il metallo in fuori."""
    x, y, _ = p.T; z = p[:, 2] - piega(y); q = specchia(p); q[:, 2] = z; ax = q[:, 0]; k = Corpo(len(p)); n_ = rumore(p, 3.4, 61) - 0.5; e = _mandorla(x, y) + 0.06 * n_
    grinze = 0.016 * np.sin(17 * y + 5 * n_ + 2.2 * np.sign(x)); giu = 0.15 * liscio(4.55, 4.05, y)
    k.piu(np.hypot(np.maximum(e - 0.15, 0), np.maximum(z - 0.33, 0)) - 0.115 - 0.03 * n_)                             # la carne gonfia, che ha spinto via le scaglie
    k.piu(np.hypot(e - 0.060, z - 0.50 + giu) - 0.118 - grinze, 0.07); k.piu(np.hypot(e + 0.035, z - 0.40 + giu) - 0.062 - 0.6 * grinze, 0.03)        # due labbra, una dentro l'altra
    k.meno(np.maximum(e + 0.055, 0.30 - z), 0.045)
    k.piu(np.maximum(e - 0.01, np.abs(z - 0.27 - 0.07 * (rumore(p, 6.0, 62) - 0.5)) - 0.06), 0.0, 1)
    for y0, y1, r in ((5.24, 5.33, 0.024), (4.98, 4.90, 0.030)):                                                     # i filamenti tesi da un labbro all'altro
        k.piu(catena(q, *curva([(0, (y0 + y1) / 2 - 0.03, 0.43), (0.16, y0, 0.44), (0.34, y1, 0.47)], [r, r, 0.055], 4), 0.02), 0.03)
    yl = 4.25 - 0.22 * (z - 0.30); lungo = np.abs(z - 0.40) - 0.125
    k.piu(np.maximum(np.maximum(ax - 0.33, np.abs(y - yl + 0.045) - 0.035), lungo) - 0.012, 0.0, 2)                  # la lingua: una grondaia di ghisa con le sponde
    k.piu(np.maximum(np.maximum(np.abs(ax - 0.325) - 0.026, np.abs(y - yl - 0.045) - 0.105), lungo) - 0.012, 0.012, 2)
    k.piu(capsula(q, V(0.30, 4.13, 0.47), V(0.50, 3.70, 0.30), 0.040, 0.040), 0.02, 2)
    for y0 in (4.62, 5.14):                                                                                          # i ganci che la tengono aperta, e le piastre a cui sono legati
        w = -_mandorla(np.zeros(1), np.array([y0]))[0]
        k.piu(catena(q, *curva([(w - 0.13, y0, 0.45), (w - 0.09, y0, 0.60), (w + 0.05, y0 + 0.01, 0.665), (w + 0.22, y0 + 0.02, 0.61), (w + 0.46, y0 + 0.04, 0.49)], [0.020, 0.036, 0.040, 0.038, 0.038], 5), 0.0), 0.0, 2)
        c = V(w + 0.50, y0 + 0.04, 0.45); g = giro(1, APRE); k.piu(scatola(q, c, (0.110, 0.150, 0.050), 0.022, g), 0.01, 2)
        for b in (-0.09, 0.09):
            k.piu(ellissoide(q, c + g @ V(0.03, b, 0.052), (0.036, 0.036, 0.030)), 0.008, 2)
    k.d = np.maximum(k.d, 0.03 - p[:, 2]); return k.fine()


APRE = 32                           # di quanto le scaglie attorno alla ferita sono girate in fuori


def _scaglie_alzate():
    """Le scaglie attorno alla ferita: la carne gonfia le ha spinte in fuori, come i battenti di una porta. Le loro UV dicono allo shader che qui la prima materia è scaglia."""
    r = Rete(); m = 0.70
    def una(i, numero, g, dove):
        r.gira = (g * m, V(*dove) - V(i * PL, _punta(i, 0), 0) @ (g * m).T); scaglia(r, i, 0, numero, 0.03 * i, 0.0)
    for l in (-1, 1):
        for h, y in enumerate((3.62, 4.14, 4.68, 5.22)):
            c = y + 0.42; w = max(-_mandorla(np.zeros(1), np.array([c]))[0], 0.02); lean = np.degrees(np.arctan((c - FERITA[0]) / 1.35)) * 0.75
            una((h + (l > 0)) % 4, 7 + 5 * h + 3 * (l > 0), giro(1, l * APRE) @ giro(2, l * lean), (l * (w + 0.37), y, 0.20 + piega(y + 0.4)))
    una(2, 41, giro(0, -24), (0.02, 5.66, 0.34 + piega(5.8))); return r.forma()


def getto(y0=0.42, seme=0, largo=1.0):
    """Metallo che cade: esce sulla lingua, si piega sull'orlo e scende a corde (la seconda materia), sempre più stretto e più storto; un filo se ne stacca a mezza strada. Tutt'attorno, così si
    vede anche di fianco. UV: l'angolo attorno (radianti) e i metri caduti: le strie le fa il materiale."""
    def corda(punti, quanto, corde, seme, fitto=4, lati=17, piatto=1.0):
        c, _ = curva(punti, [1.0] * len(punti), fitto); c = np.array(c); n = len(c); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]); f = s / s[-1]
        t = np.gradient(c, axis=0); t /= np.linalg.norm(t, axis=1, keepdims=True); su = np.stack([0 * f, t[:, 2], -t[:, 1]], 1); a = np.linspace(0, 2 * np.pi, lati)
        larga = largo * np.interp(f, [q[0] for q in quanto], [q[1] for q in quanto]); alto = largo * np.interp(f, [q[0] for q in quanto], [q[2] for q in quanto]); mosso = 0.040 * np.sin(f * 9 + seme) * np.minimum(f * 4, 1) * piatto
        gonfia = 1 + corde * (0.16 * np.sin(5 * a[None] + seme + 2.6 * f[:, None]) + 0.10 * np.sin(9 * a[None] + 1.7 * seme - 4 * f[:, None])) + 0.10 * np.sin(f[:, None] * 31 + seme + 2 * np.sin(a[None])) * np.minimum(f * 3, 1)[:, None]
        P = c[:, None] + (larga[:, None] * np.cos(a) * gonfia + mosso[:, None])[..., None] * V(1, 0, 0) + (alto[:, None] * np.sin(a) * gonfia)[..., None] * su[:, None]
        return P, np.stack([np.broadcast_to(a, (n, lati)), np.broadcast_to(s[:, None], (n, lati))], 2)
    r = Rete(); P, U = corda([(0, 4.305, 0.31), (0, 4.280, 0.44), (0, 4.18, 0.545), (0, 3.92, 0.590), (0, 3.3, 0.600), (0, 2.4, 0.575), (0, 1.3, 0.570), (0, y0, 0.520)],
        [(0, 0.27, 0.045), (0.07, 0.27, 0.050), (0.14, 0.250, 0.080), (0.30, 0.185, 0.090), (0.60, 0.135, 0.090), (0.90, 0.120, 0.095), (0.97, 0.160, 0.11), (1.0, 0.27, 0.13)], 1.0, seme); r.griglia(P, 1.0, 0.1, 1, U, chiusa=True)
    P, U = corda([(0.13, 3.55, 0.60), (0.20, 3.10, 0.63), (0.235, 2.3, 0.62), (0.22, 1.3, 0.60), (0.24, y0 + 0.05, 0.58)], [(0, 0.012, 0.012), (0.2, 0.040, 0.034), (0.7, 0.030, 0.028), (0.95, 0.034, 0.032), (1.0, 0.075, 0.06)], 0.4, seme + 2, 3, 9, 0.6); r.griglia(P, 1.0, 0.1, 1, U, chiusa=True)
    return r.forma()


def _vasca(p):
    x, y, z = p.T; q = specchia(p); k = Corpo(len(p)); n_ = rumore(p, 2.4, 61)
    fuori = tondo(x, z - 0.38, 1.00 + 0.10 * (y - 0.4), 0.34 + 0.05 * (y - 0.4), 0.18)
    k.piu(np.maximum(fuori, np.abs(y - 0.40) - 0.24) - 0.02, 0.0, 2)
    k.piu(np.maximum(np.abs(fuori + 0.02) - 0.048, np.abs(y - 0.665) - 0.034) - 0.012, 0.01, 2)
    k.meno(np.maximum(fuori + 0.10, 0.44 - y), 0.02, 2)
    k.piu(np.maximum(fuori + 0.09, np.abs(y - 0.50) - 0.045 - 0.05 * np.exp(-(x ** 2 + (z - 0.62) ** 2) / 0.10) - 0.03 * n_), 0.0, 1)
    # dove cade il metallo salta: una corona di gocce attorno al getto
    for i in range(9):
        g = i * 0.698 + 0.3; s = 0.26 + 0.05 * np.sin(i * 2.3); h = 0.60 + 0.11 * abs(np.sin(i * 1.9 + 0.4)); k.piu(capsula(p, V(s * np.sin(g) + 0.05, 0.54, 0.47 + 0.40 * s * np.cos(g)), V(1.35 * s * np.sin(g) + 0.05, h, 0.47 + 0.50 * s * np.cos(g)), 0.046, 0.024), 0.035, 1)
    k.piu(catena(q, *curva([(0.72, 0.30, 0.52), (0.84, 0.20, 0.62), (0.86, 0.03, 0.66)], [0.10, 0.075, 0.05], 4), 0.02), 0.03, 2)
    for a in (-0.62, 0.0, 0.62):
        k.piu(np.maximum(np.maximum(np.abs(fuori) - 0.035, np.abs(x - a) - 0.055), np.abs(y - 0.40) - 0.26), 0.01, 2)
        k.piu(ellissoide(p, (a, 0.42, 0.735), (0.045, 0.045, 0.03)), 0.01, 2)
    # quello che è schizzato fuori si è raffreddato colando sul ferro
    for a, w, l in ((0.33, 0.075, 0.30), (-0.42, 0.10, 0.22), (0.06, 0.055, 0.36)):
        k.piu(np.maximum(np.hypot(x - a - 0.02 * np.sin(y * 20), fuori - 0.02) - w * np.interp(y, [0.66 - l, 0.60, 0.72], [0.5, 0.8, 1.0]), np.maximum(y - 0.72, 0.66 - l - y)), 0.03, 2)
    k.d = np.maximum(k.d, 0.03 - z); return k.fine()


def colata():
    """Il metallo fuso che scende fra due costole: la ferita tenuta aperta coi ganci, il getto a corde, la vasca coi piedi ad artiglio."""
    return unisci(scolpisci(_bocca_colata, (-1.14, 3.62, -0.06), (1.14, 5.98, 0.92), 0.025, 2500), _scaglie_alzate(), getto(), scolpisci(_vasca, (-1.30, -0.08, -0.06), (1.30, 0.95, 1.05), 0.024, 2600))


# ------------------------------------------------------------------ le colonne del Cuore
def _corpo_vertebra(p, y0, giro_, s, seme, spine=True):
    """Una vertebra in piedi: il rocchetto, la spina lunga dietro e le due corte di fianco. `s` quanto è grande."""
    co, si = np.cos(giro_), np.sin(giro_); q = np.stack([p[:, 0] * co - p[:, 2] * si, p[:, 1] - y0, p[:, 0] * si + p[:, 2] * co], 1) / s; w = specchia(q); r = np.hypot(q[:, 0], q[:, 2]); ay = np.abs(q[:, 1])
    d = np.maximum(r - (0.70 + 0.27 * np.clip(ay / 0.80, 0, 1.2) ** 2.3 - 0.05 * np.exp(-((ay - 0.84) / 0.05) ** 2)), ay - 0.855)
    a = np.arctan2(q[:, 0], q[:, 2]); d = d + 0.030 * np.abs(np.sin(a * 7 + seme)) * (1 - ay)                                   # le nervature del rocchetto
    d = d + 0.05 * (rumore(q, 1.7, seme) - 0.5) + 0.02 * (rumore(q, 4.5, seme + 1) - 0.5)
    if spine:
        d = fondi(d, catena(q, *curva([(0, 0.05, 0.55), (0, 0.16, 1.05), (0, 0.02, 1.55), (0, -0.34, 1.98)], [0.24, 0.17, 0.13, 0.02], 6), 0.03, (0.62, 1.0, 1.0)), 0.14)
        d = fondi(d, catena(w, *curva([(0.50, 0.10, -0.10), (0.98, 0.20, -0.26), (1.36, 0.10, -0.46)], [0.22, 0.15, 0.03], 5), 0.03), 0.12)
        d = fondi(d, ellissoide(w, (0.42, 0.30, 0.62), (0.16, 0.26, 0.20)), 0.10)
    return d * s


def _colonna(p):
    x, y, z = p.T; k = Corpo(len(p)); r = np.hypot(x, z); a = np.arctan2(x, z); n = 7
    for i in range(n):
        y0 = 1.12 + i * 1.72; g = np.radians(200 + i * 38); vic = np.abs(y - y0) < 1.5; d = np.full(len(p), 9.0)
        d[vic] = _corpo_vertebra(p[vic], y0, g, 1.0 if i else 1.06, 70 + i * 5, i > 0); k.piu(d, 0.02)
        if i:                                                                       # fra una e l'altra il disco è ancora caldo
            k.piu(np.maximum(r - 0.86, np.abs(y - y0 + 0.86) - 0.055), 0.0, 1)
    k.piu(np.maximum(tondo(r, y - 0.16, 1.24, 0.20, 0.07), -y - 0.05), 0.03, 2)                                                  # il ceppo di ferro
    k.piu(np.hypot(r - 1.17, y - 0.40) - 0.055, 0.02, 2)
    for i in (1, 2, 4, 5):                                                          # i cerchi, con le orecchie imbullonate
        y0 = 1.12 + i * 1.72 - 0.86; g = np.radians(20 + i * 100)
        k.piu(np.maximum(np.abs(r - 1.02) - 0.040, np.abs(y - y0) - 0.17) - 0.012, 0.01, 2)
        for e in (-0.155, 0.155):
            k.piu(np.hypot(r - 1.05, y - y0 - e) - 0.036, 0.01, 2)
        for b in range(8):
            t = g + b * np.pi / 4; k.piu(ellissoide(p, (1.065 * np.sin(t), y0, 1.065 * np.cos(t)), (0.055, 0.055, 0.055)), 0.01, 2)
        u, w = x * np.sin(g) + z * np.cos(g), x * np.cos(g) - z * np.sin(g)
        k.piu(np.maximum(np.maximum(np.abs(np.abs(w) - 0.075) - 0.034, np.abs(u - 1.15) - 0.13), np.abs(y - y0) - 0.15) - 0.01, 0.01, 2)
        k.piu(capsula(p, V(1.17 * np.sin(g) - 0.16 * np.cos(g), y0, 1.17 * np.cos(g) + 0.16 * np.sin(g)), V(1.17 * np.sin(g) + 0.16 * np.cos(g), y0, 1.17 * np.cos(g) - 0.16 * np.sin(g)), 0.045, 0.045), 0.01, 2)
    return k.fine()


def colonna():
    """Un tratto di spina dorsale che i fabbri hanno rimesso in piedi per reggere la volta: sette vertebre strette dal ferro; dove si toccano il disco è ancora caldo."""
    return scolpisci(_colonna, (-2.25, -0.12, -2.25), (2.25, 12.45, 2.25), 0.050, 13500, _uv_canna(1, 0.9))


# ------------------------------------------------------------------ il Cuore: il posto vuoto della fornace che si è alzata
CORSO, LATO = 0.145, 0.40           # i mattoni di Yan, un poco più grandi: gli stessi numeri nel materiale


def _blocchi(x, y, z, fila=2, seme=0.0):
    """Un numero a caso (-0,5…0,5) per ogni gruppo di mattoni: dove la parete si è strappata, si è strappata lungo le fughe."""
    j = np.floor(y / (CORSO * fila)); i = np.floor(x / LATO + 0.5 * (j % 2)); k = np.floor(z / LATO + 0.5 * (j % 2)); n = np.sin(j * 12.9898 + i * 78.233 + k * 37.719 + seme) * 43758.5453; return n - np.floor(n) - 0.5


def _vuoto_yan(ax, x, y):
    """La sagoma di chi se n'è andato, nel piano del muro: il ventre a botte, le spalle, le due gambe, le gole dei tre camini. Negativo = vuoto."""
    q = np.stack([x, y, 0 * x], 1); s = np.stack([ax, y, 0 * x], 1)
    d = (np.hypot(x / 2.45, (y - 3.95) / 2.55) - 1) * 2.45; d = fondi(d, (np.hypot((ax - 2.55) / 1.05, (y - 4.45) / 1.30) - 1) * 1.05, 0.35)
    d = fondi(d, tondo(ax - 1.06, y - 1.2, 0.62, 1.5, 0.15), 0.12)
    for a, b, ra, rb in (((0.40, 5.9, 0), (0.95, 9.6, 0), 0.60, 0.52), ((-1.10, 5.6, 0), (-2.45, 8.4, 0), 0.50, 0.42), ((1.90, 5.4, 0), (3.45, 7.3, 0), 0.44, 0.36)):
        d = fondi(d, capsula(q, V(*a), V(*b), ra, rb), 0.12)
    return d


def _focolare(p):
    x, y, z = p.T; ax = np.abs(x); k = Corpo(len(p))
    W = np.interp(y, [0, 0.6, 3, 6.8, 9.4], [6.6, 6.2, 6.1, 5.9, 5.2]); F = np.interp(y, [0, 0.55, 0.65, 3, 7, 9.4], [1.60, 1.55, 1.10, 0.95, 0.70, 0.50])
    caso = _blocchi(x, y, 0 * z, 1, 3.0); fuori = 0.060 * np.sign(caso) * (np.abs(caso) > 0.43)                        # un mattone su sette sporge, o manca
    k.piu(np.maximum(np.maximum(ax - W, z - F - fuori), np.maximum(y - 9.4, -0.85 - z)))
    for a in (3.55, 5.35):                                                          # i contrafforti, più larghi al piede
        k.piu(np.maximum(np.maximum(np.abs(ax - a) - 0.42, z - F - np.interp(y, [0, 0.7, 0.8, 5.2, 6.4], [0.62, 0.60, 0.42, 0.30, -0.2])), np.maximum(y - 6.4, -z)), 0.0)
    k.meno(_vuoto_yan(ax, x, y) + 0.40 * _blocchi(x, y, z), 0.02)
    # la brace che è rimasta, e quella che si è portato fuori coi piedi
    alto = 0.62 * np.exp(-((z + 0.3) / 1.3) ** 2) + 0.20 * (rumore(p, 2.0, 81) - 0.5) + 0.10 * (rumore(p, 5.0, 82) - 0.5)
    k.piu(np.maximum(np.maximum(y - alto, ax - 2.3 - 0.5 * rumore(p, 0.9, 85)), np.maximum(-0.10 - y, np.maximum(-1.4 - z, z - 2.9 - 0.8 * rumore(p, 0.8, 86)))), 0.05, 1)
    # il ferro: le due cinture strappate, piegate in fuori sull'orlo del vuoto, e l'architrave che si è spezzato in due
    for yb, sp, x0, st in ((1.15, 0.17, 2.75, 0.75), (5.30, 0.16, 3.72, 0.55)):
        storta = st * np.exp(-((ax - x0) / 0.50) ** 2); g = np.maximum(np.maximum(np.abs(z - F - 0.46 * (yb < 6) - storta - 0.02) - 0.085, np.abs(y - yb - 0.25 * storta * np.sign(x + 0.1)) - sp), np.maximum(x0 - 0.12 - ax + 0.10 * np.sin(y * 21), ax - W - 0.05)); k.piu(g, 0.01, 2)
        for a in (3.55, 5.35):
            k.piu(ellissoide(np.stack([ax, y, z], 1), (a, yb, float(np.interp(yb, [0, 0.55, 0.65, 3, 7], [1.60, 1.55, 1.10, 0.95, 0.70])) + 0.54), (0.105, 0.105, 0.07)), 0.01, 2)
    for lato, giu in ((-1, 0.36), (1, 0.62)):
        c, s = np.cos(giu * lato), np.sin(giu * lato); u, v = (x - lato * 4.6) * c - (y - 6.55) * s, (x - lato * 4.6) * s + (y - 6.55) * c; w = z - 1.12
        trave = np.maximum(np.maximum(np.abs(v) - np.where(np.abs(w) < 0.10, 0.34, 0.40), np.abs(w) - np.where(np.abs(v) > 0.27, 0.27, 0.075)), np.maximum(u * lato - 1.55, -u * lato - 2.35 + 0.16 * np.sin(v * 13) + 0.14 * np.sin(w * 17 + 1)))
        k.piu(trave - 0.012, 0.01, 2)
    return k.fine()


def focolare():
    """Il muro di mattoni che i fabbri avevano alzato in bocca al drago per tenerci la fornace. Adesso è sfondato da dentro: resta il vuoto, a strappi lungo le fughe, e dietro si vede la gola."""
    return scolpisci(_focolare, (-7.1, -0.10, -1.55), (7.1, 9.75, 4.0), 0.068, 17000)


GOLA = (((0, 3.55, 1.6), 6.7), ((0, 3.50, -0.4), 5.6), ((0, 3.42, -2.1), 4.15), ((0, 3.55, -3.7), 3.05), ((0, 4.25, -5.1), 2.40), ((0, 5.60, -6.1), 2.05), ((0, 7.40, -6.6), 1.90), ((0, 9.90, -6.8), 1.90))


def _canna_gola(p):
    """Quanto si è fuori dalla canna (negativo dentro), quanti metri si è andati in fondo, e quanto si è dalla parte di fuori della curva (1: sotto, e poi dietro)."""
    e = np.full(len(p), 99.0); s = np.zeros(len(p)); giu = np.zeros(len(p)); fatto = 0.0; q = p * V(0.88, 1, 1)
    for (c0, r0), (c1, r1) in zip(GOLA[:-1], GOLA[1:]):
        a, b = V(*c0), V(*c1); ab = b - a; l = np.linalg.norm(ab); t = np.clip((q - a) @ ab / (l * l), 0, 1); w = q - a - t[:, None] * ab; rag = np.linalg.norm(w, axis=1); d = rag - (r0 + (r1 - r0) * t)
        u = ab / l; m = d < e; giu = np.where(m, (w @ V(0, u[2], -u[1])) / np.maximum(rag, 1e-6), giu); s = np.where(m, fatto + l * t, s); e = np.minimum(e, d); fatto += l
    return e, s, giu


def _gola(p):
    """La gola del drago: pieghe di carne impietrita che si stringono e in fondo girano in su, così non si vede dove finisce: dall'alto scende il metallo, segue la curva e corre
    verso la sala. (Prima finiva in un disco acceso: pareva la bocca di un forno.)"""
    x, y, z = p.T; k = Corpo(len(p)); e, s, giu = _canna_gola(p); ang = np.arctan2(x, y - 3.4); n1 = rumore(p, 0.9, 141); n2 = rumore(p, 2.4, 144); via = np.maximum(s, (0.4 - z) * 1.15)
    g = np.interp(via, [0, 2, 4, 6, 9, 13], [0, 1.45, 3.15, 5.1, 8.3, 12.4]) + 0.17 * np.sin(ang * 2 + 0.7) + 0.08 * np.sin(ang * 5 + via) + 0.25 * (n1 - 0.5); giro_ = np.floor(g)
    fondo_ = np.interp(via, [0, 2, 4, 6, 9], [0.80, 0.80, 0.62, 0.46, 0.34]); piega_ = fondo_ * np.abs(np.sin(np.pi * g)) ** 0.75 * (0.75 + 0.45 * np.abs(np.sin(giro_ * 2.7 + 0.8)))
    grinze = 0.060 * np.sin(ang * 19 + 2.0 * np.sin(via * 1.7)) * liscio(0.6, 3.0, via)
    k.piu(np.maximum(np.maximum(-(e + piega_ + grinze + 0.16 * (n1 - 0.5) + 0.05 * (n2 - 0.5)), e - 0.55), z - 0.4))
    largo_ = np.interp(s, [0, 2.0, 4.0, 6.0, 9.0, 13.0], [2.5, 2.1, 1.35, 0.95, 1.05, 1.15]) + 0.45 * (rumore(p * V(0, 1, 1), 0.9, 143) - 0.5) + 0.25 * (n2 - 0.5)
    k.piu(np.maximum(np.maximum(np.maximum(-(e + 0.50 + 0.40 * piega_ + 0.10 * (n1 - 0.5)), e - 0.3), np.abs(x) - largo_), np.maximum(-giu * 4, z - 0.5)), 0.20, 1)
    # sotto la quota della sala la canna si riempie: carne ai lati, metallo in mezzo
    k.piu(np.maximum(np.maximum(y - 0.08 - 0.22 * n1, e - 0.2), z - 0.5), 0.15)
    k.piu(np.maximum(np.maximum(y - 0.27 - 0.12 * (n2 - 0.5), e - 0.2), np.maximum(z - 0.5, np.abs(x) - largo_ - 0.25)), 0.18, 1)
    return k.fine()


def gola():
    """Solo la faccia di dentro: quella di fuori sta nella roccia."""
    return scolpisci(_gola, (-7.9, -0.35, -9.2), (7.9, 9.0, 0.75), 0.105, 9000, _uv_canna(2, 1.2, (0.0, 3.0)), vede=lambda m, n: _canna_gola(m)[0] < 0.30)


def _strappati(p):
    """I tubi del mantice, strappati quando si è alzato (colano ancora), e le catene che lo tenevano fermo."""
    k = Corpo(len(p)); caso = np.random.default_rng(5)
    tubi = (((-3.05, 5.75, 0.6), (-3.0, 5.75, 1.55), (-2.65, 5.45, 2.15), (-2.10, 4.90, 2.25), 0.215), ((3.25, 4.70, 0.7), (3.2, 4.72, 1.7), (2.75, 4.95, 2.3), (2.15, 5.15, 2.45), 0.235),
        ((-3.25, 2.55, 0.8), (-3.2, 2.52, 1.8), (-2.8, 2.35, 2.3), (-2.35, 2.45, 2.55), 0.175), ((0.95, 8.75, 0.2), (0.95, 8.55, 1.25), (0.85, 7.85, 1.75), (0.62, 7.05, 1.80), 0.225), ((3.35, 2.90, 0.8), (3.3, 2.85, 1.7), (3.05, 2.45, 2.0), (2.95, 1.85, 2.05), 0.150))
    for n_, (a, b, c, d, r) in enumerate(tubi):
        q, rr = curva([a, b, c, d], [r, r, r, r * 1.08], 6); vic = np.min([np.linalg.norm(p - V(*w), axis=1) for w in q], 0) < 0.9
        if not vic.any():
            continue
        w = p[vic]; u = V(*d) - V(*c); u = u / np.linalg.norm(u); oltre = (w - V(*d)) @ u
        fuori = catena(w, q, rr, 0.0); dente = 0.09 * np.sin(np.arctan2((w - V(*d)) @ np.cross(u, V(0, 1, 0.2)), (w - V(*d)) @ V(0, 1, 0)) * 3 + n_) + 0.05 * (rumore(w, 7.0, 20 + n_) - 0.5)
        guscio = np.maximum(np.maximum(fuori, oltre - 0.02 - dente), -np.maximum(catena(w, q[-7:], np.array(rr[-7:]) - 0.05, 0.0), -0.35 - oltre))
        for s in (3, 8, 12):                                                         # i giunti
            t = V(*q[s + 1]) - V(*q[s - 1]); t /= np.linalg.norm(t); h = (w - V(*q[s])) @ t; rad = np.linalg.norm((w - V(*q[s])) - h[:, None] * t, axis=1); guscio = np.minimum(guscio, np.maximum(np.abs(rad - r) - 0.055, np.abs(h) - 0.055) - 0.01)
        dd = np.full(len(p), 9.0); dd[vic] = guscio; k.piu(dd, 0.0, 3)
        g = np.full(len(p), 9.0); g[vic] = np.maximum(catena(w, q[-8:], np.array(rr[-8:]) - 0.075, 0.0), oltre + 0.10); k.piu(g, 0.0, 1)
        if n_ in (0, 1, 3):                                                          # cola ancora
            z0 = V(*d) + u * 0.02 - V(0, r * 0.55, 0); lungo = (2.6, 1.7, 1.25)[(0, 1, 3).index(n_)]
            k.piu(capsula(p, z0, z0 + V(0.02, -lungo * 0.55, 0.03), 0.075, 0.034), 0.0, 1); k.piu(capsula(p, z0 + V(0.02, -lungo * 0.55, 0.03), z0 + V(0.01, -lungo, 0.03), 0.034, 0.055), 0.0, 1)
    # le flange contro il muro
    for a, r in (((-3.05, 5.75, 1.08), 0.36), ((3.25, 4.70, 1.17), 0.38), ((-3.25, 2.55, 1.36), 0.30), ((0.95, 8.72, 0.68), 0.36), ((3.35, 2.90, 1.34), 0.27)):
        rad = np.hypot(p[:, 0] - a[0], p[:, 1] - a[1]); k.piu(np.maximum(rad - r, np.abs(p[:, 2] - a[2]) - 0.075) - 0.012, 0.01, 2)
        for i in range(6):
            t = i * np.pi / 3 + 0.3; k.piu(ellissoide(p, (a[0] + r * 0.78 * np.sin(t), a[1] + r * 0.78 * np.cos(t), a[2] + 0.08), (0.045, 0.045, 0.04)), 0.0, 2)
    # le catene: grosse come braccia, spezzate
    for pt, ap, s in ((((-1.75, 8.95, 1.05), (-1.80, 7.4, 1.55), (-1.72, 5.7, 1.60)), (7,), 1), (((2.55, 8.75, 1.10), (2.60, 7.3, 1.60), (2.50, 6.05, 1.65)), (5,), 2), (((-4.55, 5.9, 1.45), (-4.60, 4.4, 1.85), (-4.42, 2.6, 1.90)), (8,), 3), (((4.50, 5.6, 1.45), (4.55, 4.5, 1.75), (4.65, 3.4, 1.75)), (5,), 4)):
        k.piu(_anelli(p, [V(*w) for w in pt], 0.105, 0.040, 0.085, s, ap), 0.0, 2)
    return k.fine()


def strappati():
    return scolpisci(_strappati, (-5.3, 1.45, 0.30), (5.4, 9.15, 2.95), 0.041, 11000, minimo=0.002)


LABBRO = ([0, 0.9, 2.1, 3.4, 4.7, 5.7, 6.4, 6.9, 7.4], [7.85, 7.62, 7.70, 8.02, 7.75, 6.75, 5.40, 3.9, 2.6])      # l'orlo della bocca spalancata: |x| → y


def _file_squame(da, a, giro_):
    """Le file di squame che partono da un orlo: fini lì, sempre più larghe allontanandosi (la stessa formula di `squame_muso`, in forgia.gdshader). da = metri dall'orlo, a = l'angolo attorno.
    Rende quanto si è dentro la squama (0…1), da che parte (0 la punta, 1 la radice) e quanto è larga la fila."""
    g = np.log(0.17 + 0.13 * da) / 0.13; fila = np.floor(g); f = g - fila; dc = (np.exp((fila + 0.5) * 0.13) - 0.17) / 0.13
    v = a / np.pi * np.maximum(np.round(np.pi * (giro_ + dc) / (1.15 * (0.17 + 0.13 * dc))), 3.0) + 0.5 * (fila % 2); u = np.abs(v - np.floor(v) - 0.5) * 2
    return np.clip(1.12 - np.hypot(u * 0.95, (0.92 - f) * 0.95), 0, 1), f, 0.17 + 0.13 * da


def _volto(p):
    """La testa del drago che dorme, vista da dentro la sala: la bocca spalancata sul focolare che gli hanno murato in gola. Muso largo, baffi, palpebre chiuse sotto le sopracciglia;
    sotto la palpebra passa un filo di luce."""
    x, y, z = p.T; q = specchia(p); ax = q[:, 0]; k = Corpo(len(p)); n1 = rumore(p, 0.7, 91)
    testa = ellissoide(p, (0, 10.9, -1.7), (7.9, 4.6, 3.0)); testa = fondi(testa, ellissoide(q, (5.9, 8.7, -0.5), (2.2, 2.1, 1.9)), 0.9)                                       # il cranio, gli zigomi
    testa = fondi(testa, catena(p, *curva([(0, 13.2, -0.2), (0, 11.6, 0.55), (0, 10.2, 1.15), (0, 9.25, 1.55)], [1.35, 1.35, 1.45, 1.35], 6), 0.1, (1.0 / 1.65, 1.0, 1.0)), 0.75)      # la canna del naso
    testa = fondi(testa, catena(q, *curva([(0, 8.60, 1.70), (1.7, 8.50, 1.75), (3.4, 8.85, 1.35), (4.9, 8.50, 0.95), (6.1, 7.25, 0.70), (6.9, 5.60, 0.55), (7.4, 3.9, 0.45)], [0.95, 0.95, 0.92, 0.90, 0.85, 0.74, 0.55], 6), 0.2), 0.40)      # la mascella di sopra
    # le squame: fini sul labbro, larghe sulla fronte. Quelle sotto i trenta centimetri le disegna solo il materiale
    ex, ey = ax / 7.5, (y - 4.2) / 4.5; da_l = np.maximum((np.hypot(ex, ey) - 1) * 4.6, 0) + 0.45 * np.maximum(1.4 - z, 0); tegola, f, larga = _file_squame(da_l, np.arctan2(ex, ey), 6.0)
    c20, s20 = np.cos(np.radians(17)), np.sin(np.radians(17)); eu, ev = (ax - 4.75) * c20 + (y - 10.55) * s20, -(ax - 4.75) * s20 + (y - 10.55) * c20
    testa = testa - larga * (0.30 * (np.minimum(tegola, 0.55) - 0.30) + 0.16 * (0.5 - f)) * liscio(0.9, 2.4, da_l) * liscio(0.9, 1.35, np.hypot(eu / 2.5, ev / 1.3)) - 0.10 * (n1 - 0.5)
    orlo = np.interp(ax, *LABBRO); k.piu(np.maximum(np.maximum(testa, orlo - y), -3.2 - z))
    lx = np.array([0, 0.9, 2.1, 3.4, 4.7, 5.7, 6.4, 6.9, 7.3]); ly = np.interp(lx, *LABBRO); lz = np.array([2.35, 2.40, 2.25, 1.85, 1.45, 1.20, 1.00, 0.85, 0.65])
    k.piu(catena(q, *curva(list(zip(lx, ly, lz)), [0.26, 0.28, 0.32, 0.33, 0.34, 0.33, 0.30, 0.26, 0.16], 5), 0.08) - 0.045 * np.abs(np.sin(ax * 4.6)), 0.16)                    # il labbro
    k.piu(catena(q, *curva([(2.2, 8.95, 2.45), (3.8, 9.35, 1.95), (5.6, 8.85, 1.55), (7.0, 7.4, 1.05)], [0.16, 0.26, 0.26, 0.10], 6), 0.06), 0.22)                             # la piega della guancia
    # le narici: larghe, con l'ala
    k.piu(catena(q, *curva([(0.42, 9.45, 2.85), (1.05, 9.88, 2.80), (1.78, 9.66, 2.55), (1.98, 9.02, 2.45), (1.45, 8.70, 2.70)], [0.20, 0.30, 0.34, 0.28, 0.16], 6), 0.05), 0.16)
    k.meno(ellissoide(q, (1.16, 9.20, 3.10), (0.50, 0.33, 1.45)), 0.10)                                       # buie: accese parevano due occhi
    # gli occhi, chiusi, e le sopracciglia che ci si chinano sopra
    _palpebra(k, eu, ev, z - 0.42, 2.20, 1.02, 1.30, 3.2)
    k.piu(catena(q, *curva([(0.75, 10.45, 2.25), (2.2, 10.98, 2.36), (4.2, 12.06, 2.10), (6.3, 13.00, 1.45), (8.4, 13.20, 0.45)], [0.34, 0.56, 0.66, 0.50, 0.10], 7), 0.08)
          - 0.085 * np.abs(np.sin(1.55 * (ax + 0.45 * (y - 11)) + 0.5 * np.sin(z * 2.0))) ** 0.7 - 0.05 * (rumore(p, 1.8, 92) - 0.5), 0.26)
    for i, (sx, sy, sz, l) in enumerate(((2.0, 11.25, 2.45, 0.80), (3.2, 11.85, 2.40, 1.05), (4.5, 12.45, 2.20, 1.30), (5.8, 13.00, 1.85, 1.35), (7.0, 13.30, 1.35, 1.05))):
        k.piu(catena(q, *curva([(sx, sy - 0.30, sz - 0.1), (sx + 0.35 * l, sy + 0.50 * l, sz + 0.12), (sx + 0.95 * l, sy + 0.92 * l, sz - 0.05)], [0.27, 0.19, 0.02], 5), 0.02), 0.06, 3)
    # la cresta sul naso, che sale verso la fronte
    for sy, sz, l in ((10.15, 2.55, 0.42), (10.85, 2.25, 0.58), (11.6, 1.95, 0.76), (12.45, 1.60, 0.95), (13.4, 1.15, 1.15)):
        k.piu(catena(p, *curva([(0, sy - 0.18, sz - 0.25), (0, sy + 0.32 * l, sz + 0.30 * l), (0, sy + 1.0 * l, sz + 0.28 * l)], [0.25, 0.17, 0.015], 5), 0.02, (1.5, 1, 1)), 0.08, 3)
    # le corna, coi rami
    k.piu(catena(q, *curva([(2.7, 13.0, 0.1), (4.0, 14.3, 0.95), (6.2, 14.95, 1.25), (8.8, 14.75, 0.95), (11.3, 13.55, 0.65)], [0.66, 0.56, 0.44, 0.29, 0.02], 8), 0.04), 0.14, 3)
    k.piu(catena(q, *curva([(5.4, 14.8, 1.2), (6.2, 14.1, 1.9), (7.4, 13.75, 2.15)], [0.30, 0.20, 0.02], 5), 0.02), 0.08, 3); k.piu(catena(q, *curva([(7.7, 14.9, 1.1), (8.6, 15.6, 1.35), (9.9, 15.8, 1.3)], [0.27, 0.18, 0.02], 5), 0.02), 0.08, 3)
    # la criniera di spine
    for a0, b0, c0, r0 in (((7.3, 11.6, 0.0), (9.4, 12.1, 0.65), (11.6, 11.7, 0.60), 0.42), ((7.5, 10.0, 0.1), (9.8, 10.1, 0.85), (12.2, 9.3, 0.70), 0.46), ((7.6, 8.4, 0.2), (9.7, 8.0, 0.85), (11.7, 6.9, 0.65), 0.42), ((7.6, 6.7, 0.2), (9.3, 6.0, 0.80), (10.8, 4.7, 0.55), 0.36), ((7.5, 5.1, 0.2), (8.6, 4.2, 0.65), (9.5, 3.0, 0.45), 0.28)):
        k.piu(catena(q, *curva([a0, b0, c0], [r0, r0 * 0.72, 0.02], 7), 0.03), 0.16, 3)
    # i baffi: partono dalle narici e corrono sul muro
    k.piu(catena(q, *curva([(1.95, 8.95, 2.75), (3.5, 8.25, 3.35), (5.8, 8.65, 2.95), (8.0, 7.55, 2.25), (10.2, 8.05, 1.60), (12.2, 6.95, 1.05)], [0.26, 0.24, 0.20, 0.165, 0.12, 0.03], 7), 0.03), 0.10)
    # la gengiva: esce da sotto il labbro, e a ogni dente fa il suo colletto
    gx = np.array([0, 0.9, 2.1, 3.4, 4.7, 5.7, 6.4, 6.9]); k.piu(catena(q, *curva(list(zip(gx, np.interp(gx, lx, ly) - 0.24, np.interp(gx, lx, lz) - 0.14)), [0.26, 0.27, 0.30, 0.29, 0.30, 0.29, 0.25, 0.18], 5), 0.06), 0.03, 2)
    # i denti di sopra: due zanne davanti, due ai lati
    for tx, l, rr in ((0.52, 0.60, 0.19), (1.25, 0.80, 0.22), (2.20, 2.35, 0.43), (3.25, 0.95, 0.26), (4.10, 1.05, 0.27), (5.00, 1.85, 0.37), (5.85, 1.05, 0.26), (6.45, 0.80, 0.21)):
        ty, tz = float(np.interp(tx, *LABBRO)), float(np.interp(tx, lx, lz)); l += 0.32
        k.piu(ellissoide(q, (tx, ty - 0.36, tz - 0.06), (rr * 1.42, 0.30, rr * 1.36)), 0.10, 2)
        k.piu(catena(q, *curva([(tx, ty + 0.05, tz - 0.12), (tx + 0.03, ty - l * 0.5, tz + 0.12), (tx - 0.05 * l, ty - l, tz - 0.05)], [rr, rr * 0.76, 0.02], 6), 0.02), 0.03, 3)
    return k.fine()


def volto():
    return scolpisci(_volto, (-12.9, 2.1, -3.4), (12.9, 16.4, 4.1), 0.098, 27000, _uv_canna(1, 1.0), minimo=0.004)


def _mascella(p):
    """La mascella di sotto: scende dagli angoli della bocca e gira in terra davanti al focolare. In mezzo i denti sono spezzati: di lì è uscito."""
    x, y, z = p.T; q = specchia(p); ax = q[:, 0]; k = Corpo(len(p)); m = [(7.45, 4.4, 0.35), (7.20, 2.7, 0.85), (6.55, 1.25, 1.75), (5.30, 0.42, 2.75), (3.60, 0.06, 3.45), (1.90, -0.10, 3.80), (0.0, -0.22, 3.90)]; c, rr = curva(m, [0.50, 0.66, 0.66, 0.54, 0.40, 0.30, 0.22], 6)
    da_l = np.minimum(np.abs(4.5 - 3.6 * (ax / 7.4) ** 2.2 - z), 4.0); tegola, f, larga = _file_squame(da_l, np.arctan2(ax / 7.5, (y - 4.2) / 4.5), 6.0)
    k.piu(catena(q, c, rr, 0.2) - 0.030 * (np.minimum(tegola, 0.5) - 0.25) - 0.10 * (rumore(p, 1.4, 151) - 0.5)); c = np.array(c); rr = np.array(rr)
    for f, h, r, rotto in ((0.20, 1.10, 0.25, 0), (0.335, 1.55, 0.31, 0), (0.455, 2.25, 0.42, 0), (0.565, 1.20, 0.30, 0), (0.665, 1.30, 0.31, 0.62), (0.765, 1.0, 0.28, 0.40), (0.87, 0.9, 0.26, 0.24)):
        i = int(f * (len(c) - 1)); b = c[i]; k.piu(ellissoide(q, (b[0], b[1] + rr[i] * 0.80 + 0.08, b[2]), (r * 1.55, 0.26, r * 1.50)), 0.10, 2); d = _dente(q, (b[0], b[1] + 0.10, b[2]), (b[0] - 0.10 * h, b[1] + 0.30 + h, b[2] - 0.12 * h), r, (0.02, 0, 0.10))
        k.piu(np.maximum(d, (y - b[1] - 0.25 - h * rotto) * 0.8 + 0.25 * (x * 0.6 + z * 0.4 - (b[0] * np.sign(x) * 0.6 + b[2] * 0.4)) + 0.16 * (rumore(p, 3.5, 152) - 0.5)) if rotto else d, 0.03, 3)
    k.d = np.maximum(k.d, -0.12 - y); return k.fine()


def mascella():
    return scolpisci(_mascella, (-8.3, -0.16, -0.35), (8.3, 5.3, 4.55), 0.070, 8000, _uv_canna(1, 0.35), minimo=0.004)


# ------------------------------------------------------------------ la bocca: si entra fra i denti
def _dente(p, radice, punta, r, piega_=(0, 0, 0), schiaccia=(1.0, 1.0, 1.25)):
    """Un dente vecchio: largo alla radice, piegato, con le scanalature per il lungo."""
    a, b = V(*radice), V(*punta); m = (a * 0.55 + b * 0.45) + V(*piega_); c, rr = curva([a, m, b], [r, r * 0.78, r * 0.10], 7)
    return catena(p, c, rr, 0.02, schiaccia)


def _dente_v(p, a, b, r, g=(0, 0, 0), seme=0, piatto=0.80, cima=0.09):
    """Un dente vero, da a (la radice) a b (la punta): gonfio appena fuori dalla gengiva, piegato di g, un filo sui due lati, le scanalature che si perdono verso la punta.
    Rende la distanza, quanto si è verso la punta (0…1, e oltre) e quanto si è fuori dall'asse (1 = la pelle)."""
    a, b = V(*a), V(*b); l = b - a; h = np.linalg.norm(l); u = l / h; e1 = np.cross(u, V(0, 0, 1)); e1 /= np.linalg.norm(e1); e2 = np.cross(e1, u)
    t = (p - a) @ u / h; w = np.clip(t, -0.2, 1.0); q = p - a - l * w[:, None] - V(*g) * (4 * w * (1 - w))[:, None]; dx, dz = q @ e1, q @ e2 / piatto; th = np.arctan2(dx, dz); raggio = np.hypot(dx, dz)
    R = r * np.interp(w, [-0.2, 0.0, 0.10, 0.30, 0.55, 0.78, 0.92, 1.0], [0.82, 0.92, 1.0, 0.91, 0.70, 0.44, 0.23, cima])
    R = R * (1 + 0.08 * np.exp(-((np.abs(th) - np.pi / 2) / 0.24) ** 2) - 0.085 * np.abs(np.sin(3.5 * th + seme)) ** 0.6 * np.clip(1 - 1.15 * w, 0, 1))
    d = (raggio - R) * (0.5 + 0.5 * piatto); oltre = np.maximum((t - 1) * h, 0)
    return np.where(oltre > 0, np.hypot(np.maximum(d, 0), oltre), np.maximum(d, (-0.02 - t) * h)), t, raggio / np.maximum(R, 1e-6)


def _un_dente(p, a, b, r, g, seme, che=""):
    """I pezzi di un dente: [(distanza, materia), …]; il primo è lui. `che`: rotto (e dentro è cavo), scheggia, ferro (spaccato, tenuto insieme dalle fasce), punta (rifatta di ferro), oro."""
    d, t, rho = _dente_v(p, a, b, r, g, seme); h = np.linalg.norm(V(*b) - V(*a)); lato = p[:, 0] - a[0]; n = rumore(p, 4.5, 110 + seme) - 0.5; verso = 1 if seme % 2 else -1; altri = []
    if che == "rotto":
        d = np.maximum(d, (t - 0.46) * h + 0.65 * lato * verso + 0.30 * n); d = np.maximum(d, -np.maximum((rho - 0.42) * r * 0.8, (0.20 - t) * h))
    elif che == "scheggia":
        d = np.maximum(d, ((t - 0.70) * h * 0.50 + 1.05 * lato * verso + 0.16 * n) * 0.8)
    elif che == "ferro":
        d = np.maximum(d, 0.030 - np.hypot(lato - 0.05 * np.sin(t * 17 + seme) - 0.03, np.maximum(np.abs(d) - 0.02, 0)) - 9.0 * ((t < 0.12) | (t > 0.86)))                      # la spaccatura, a zig zag
        for q, pende in ((0.20, 0.08), (0.42, -0.06), (0.61, 0.05)):
            altri.append((np.maximum(np.abs(d - 0.010) - 0.032, np.abs((t - q) * h + pende * lato / r) - 0.068) - 0.010, 2))
        altri.append((np.maximum(np.maximum(np.abs(d - 0.016) - 0.032, np.abs(lato + 0.42 * r * verso) - 0.045), np.abs(t - 0.40) * h - 0.27 * h) - 0.008, 2))
    elif che == "punta":
        altri.append((np.maximum(d - 0.020, (0.42 - t) * h + 0.05 * lato), 2)); altri.append((np.hypot(np.maximum(np.abs(d - 0.020) - 0.008, 0), (t - 0.43) * h + 0.05 * lato) - 0.056, 2)); d = np.maximum(d, (t - 0.50) * h)
    elif che == "oro":
        altri.append((np.maximum(d - 0.030, (0.34 - t) * h + 0.07 * np.sin(lato / r * 6)), 1)); altri.append((np.hypot(d - 0.024, (t - 0.34) * h - 0.07 * np.sin(lato / r * 6)) - 0.046, 1))
    return [(d, 3)] + altri


# Le mascelle lungo i fianchi, tre moduli diversi: per ogni dente quanto è lungo, quanto pende di lato, quanto è grosso, che cosa gli è successo. I due ai capi di sotto sono uguali dappertutto:
# stanno a cavallo di due moduli.
_CAPO = (1.60, 0.0, 0.345, "")
MASCELLE = {
    "denti": ((_CAPO, (2.40, -0.10, 0.415, ""), (1.90, 0.06, 0.360, "rotto"), (2.05, -0.06, 0.385, "ferro"), _CAPO), ((1.80, 0.05, 0.39, ""), (2.72, -0.09, 0.50, ""), (1.20, 0.06, 0.33, ""), (2.30, -0.05, 0.46, "scheggia"))),
    "denti_b": ((_CAPO, (1.20, 0.07, 0.320, ""), (2.30, -0.07, 0.410, "oro"), (1.80, 0.06, 0.365, "scheggia"), _CAPO), ((2.50, -0.07, 0.47, "ferro"), (1.40, 0.06, 0.35, ""), (2.05, 0.04, 0.42, ""), (2.78, -0.06, 0.50, ""))),
    "denti_c": ((_CAPO, (2.10, 0.06, 0.395, "punta"), (1.42, -0.06, 0.335, ""), None, _CAPO), ((2.20, 0.05, 0.44, ""), (2.10, 0.02, 0.40, "rotto"), (2.62, -0.08, 0.48, ""), (1.55, 0.06, 0.36, ""))),
}


def _mettere(k, p, a, b, r, g, seme, che, gonfio, collo, asse_y):
    """Un dente nella sua gengiva: la carne gonfia attorno alla radice, il colletto rialzato, il solco buio, e il dente che ne esce. `collo` = a che quota finisce la gengiva."""
    su = 1.0 if b[1] > a[1] else -1.0; h = abs(b[1] - a[1]); vic = (np.abs(p[:, 0] - a[0]) < 1.05) & ((p[:, 1] - a[1]) * su > -0.75) & ((p[:, 1] - a[1]) * su < h + 0.45)
    w = p[vic]; pieno = lambda q: _pieno(vic, q); pezzi = _un_dente(w, a, b, r, g, seme, che); intero = _dente_v(w, a, b, r, g, seme)[0]
    k.piu(pieno(ellissoide(w, (a[0], collo - su * gonfio[4], a[2] + gonfio[3]), gonfio[:3])), 0.13)
    k.piu(pieno(np.hypot(intero - 0.070, (w[:, 1] - collo - 0.07 * np.cos((w[:, 0] - a[0]) / r * 2.2)) * 0.75) - 0.088 - 0.012 * np.sin((w[:, 0] - a[0]) * 21 + seme)), 0.10)
    k.meno(pieno(np.maximum(intero - 0.030, (collo - su * 0.05 - w[:, 1]) * su)), 0.02)
    for d, m in pezzi:
        k.piu(pieno(d), 0.0, m)


def _asse_sotto(i, q):
    """Dove sta, dalla radice alla punta, il dente i di sotto."""
    x = (i - 2) * PL; return (x, 0.36, -0.09), (x + q[1], 0.36 + q[0], -0.02)


def _asse_sopra(i, q):
    x = (i - 1.5) * PL; return (x, 5.22, 0.36), (x + q[1], 5.02 - q[0], 0.26)


def _pieno(dove, q):
    d = np.full(len(dove), 9.0); d[dove] = q; return d


def _gengive(p, sotto, sopra):
    """Le mascelle lungo i fianchi della prima sala. In basso e in alto la gengiva: un cordolo di carne gonfia, che fra un dente e l'altro sale a punta; in mezzo la guancia, che rientra,
    a corde di muscolo tese da una mascella all'altra; sopra comincia il palato, a creste. Ai bordi niente caso: due moduli vicini combaciano."""
    x, y, z = p.T; k = Corpo(len(p)); fine = liscio(META, META - 0.55, np.abs(x)); n1, n2 = ((rumore(p, f, s) - 0.5) * fine for f, s in ((1.3, 101), (3.4, 102))); g = 2 * np.pi * x / CAMPATA
    rientra = liscio(0.45, 1.35, y) * liscio(5.1, 4.1, y); corde = np.abs(np.sin(2 * g + 0.9 * np.sin(y * 0.8) + 0.5 * np.sin(g))) ** 0.7
    giro_c = (y - 5.70) / 0.84 + 0.17 * np.sin(g + 0.8 * y) * np.cos(g * 0.5) + 0.05 * np.sin(3 * g) + 0.35 * n1 + 0.12 * np.sin(y * 1.9); creste = (0.20 + 0.10 * np.sin(np.floor(giro_c) * 2.4)) * np.abs(np.sin(np.pi * giro_c)) ** 0.75 * (1 + 0.35 * np.sin(2 * g + np.floor(giro_c) * 1.7) * np.cos(g * 0.5)) * liscio(5.75, 6.3, y)
    zf = 0.02 + piega(y) + rientra * (-0.46 + 0.19 * corde + 0.030 * np.sin(y * 10.5 + 1.7 * np.sin(2 * g))) + creste + 0.10 * n1 + 0.035 * n2
    k.piu(np.maximum((z - zf) * 0.86, -0.95 - z))
    # le due gengive: il cordolo, a pieghe che vanno per il lungo del dente
    grinze = np.abs(np.sin(6 * g + 1.1 * np.sin(y * 4.6))) ** 0.6
    yt = 0.54 + 0.42 * np.abs(np.sin(np.pi * x / PL)) ** 1.5; k.piu(tondo(y - yt * 0.5 + 0.06, z + 0.06, yt * 0.5 + 0.06, 0.325, 0.22) - 0.030 * grinze - 0.05 * n1, 0.10)
    yb = 5.00 - 0.42 * np.abs(np.cos(np.pi * x / PL)) ** 1.4; k.piu(tondo(y - (yb + 5.78) * 0.5, z - 0.20, (5.78 - yb) * 0.5, 0.40, 0.24) - 0.040 * grinze - 0.07 * n1, 0.14)
    for i, q in enumerate(sotto):
        cx = (i - 2) * PL
        if q is None:                                                               # questo non c'è più: resta l'alveolo, richiuso male
            k.meno(ellissoide(p, (cx, 0.70, 0.02), (0.22, 0.34, 0.17)), 0.07); continue
        h, pende, r, che = q; _mettere(k, p, *_asse_sotto(i, q), r, (0, 0, 0.05), i * (0 < i < 4), che, (r * 1.36, 0.46, 0.385, -0.02, 0.33), 0.66, 1)
    for i, (h, pende, r, che) in enumerate(sopra):
        _mettere(k, p, *_asse_sopra(i, (h, pende)), r, (0, 0, 0.17), i + 5, che, (r * 1.42, 0.40, 0.42, 0.04, 0.17), 4.76, -1)
    return k.fine()


def _modulo_denti(nome):
    sotto, sopra = MASCELLE[nome]; assi = [(*_asse_sotto(i, q), q[2]) for i, q in enumerate(sotto) if q] + [(*_asse_sopra(i, q), q[2]) for i, q in enumerate(sopra)]
    return scolpisci(lambda p: _gengive(p, sotto, sopra), (-META - 0.45, -0.12, -1.02), (META + 0.45, 9.40, 1.95), 0.045, 9900, _uv_assi(assi), minimo=0.02, vede=lambda c, n: c[:, 2] > -0.90)


def denti():
    return _modulo_denti("denti")


def denti_b():
    return _modulo_denti("denti_b")


def denti_c():
    return _modulo_denti("denti_c")


def _angolo_bocca(p):
    """Il muscolo che chiude la mascella: sta negli angoli della prima sala, un fascio di corde di carne dal pavimento al palato."""
    x, y, z = p.T; k = Corpo(len(p)); a = np.arctan2(x, z + 0.12); r = np.hypot(x, z + 0.12); n1 = rumore(p, 1.2, 121) - 0.5
    R = np.interp(y, [0, 0.5, 1.6, 3.0, 4.6, 5.6, 7.0, 9.2], [0.74, 0.66, 0.50, 0.44, 0.54, 0.74, 0.95, 1.35]); storce = 0.45 * y + 0.7 * np.sin(y * 0.7)
    k.piu((r - R - 0.15 * np.abs(np.sin(a * 3.5 + storce)) ** 0.6 - 0.05 * np.abs(np.sin(a * 9 + storce * 1.7)) - 0.12 * n1) * 0.82)
    for h, g in ((1.15, 0.4), (4.05, -0.5)):                                          # dove le corde si annodano
        k.piu(ellissoide(p, (0.40 * np.sin(g), h, 0.36 * np.cos(g) - 0.12), (0.30, 0.42, 0.26)), 0.22)
    k.d = np.maximum(k.d, -0.10 - y); return k.fine()


def angolo_bocca():
    """Rivolto verso il mezzo della sala: quello che guarda fuori non lo vede nessuno."""
    return scolpisci(_angolo_bocca, (-1.55, -0.14, -0.55), (1.55, 9.30, 1.50), 0.060, 2600, _uv_canna(1, 0.5), minimo=0.02, vede=lambda c, n: (c[:, 2] > -0.45) & (n[:, 2] > -0.75))


# per ogni dente dell'ingresso: a che angolo sta (0 in cima), quanto è lungo, quanto è grosso, che cosa gli è successo (a destra, a sinistra)
INGRESSO = ((0, 1.10, 0.32, "", ""), (15, 1.28, 0.33, "", ""), (30, 1.60, 0.36, "scheggia", ""), (46, 2.75, 0.50, "", "ferro"), (62, 1.55, 0.37, "", "rotto"), (77, 1.15, 0.31, "", ""), (91, 0.90, 0.26, "", ""))


def _denti_ingresso():
    """I denti attorno all'ingresso, uno per uno: dalla radice alla punta, quanto è grosso, come piega, un seme, che cosa gli è successo, quanto ne copre la gengiva."""
    esce = []
    for i, (ang, l, r, destro, manco) in enumerate(INGRESSO):                      # quelli di sopra puntano in giù e un poco in dentro
        s, c = np.sin(np.radians(ang)), np.cos(np.radians(ang)); v = V(-0.42 * s, -1.0, 0.0) if ang < 80 else V(-0.80 * s, -0.60, 0); v = v / np.linalg.norm(v)
        for lato, che in ((1, destro), (-1, manco)) if ang else ((1, destro),):
            m_ = V(lato, 1, 1); a = V(3.02 * s, 2.35 + 3.28 * c, -0.24); esce.append((a * m_, (a + v * (l + 0.34)) * m_, r, (0, 0, 0.13), i + (3 if lato < 0 else 0), che, 0.36))
    for i, (tx, h, r, destro, manco) in enumerate(((1.92, 1.50, 0.37, "", "punta"), (2.52, 2.50, 0.46, "oro", ""))):       # quelli di sotto: ai lati, alti come una persona
        for lato, che in ((1, destro), (-1, manco)):
            esce.append((V(lato * tx, 0.05, -0.30), V(lato * (tx - 0.05), h + 0.12, -0.26), r, (0, 0, 0.08), 8 + i, che, 0.30))
    return esce


def _bocca(p):
    """L'ingresso visto da dentro: il palato a creste, l'anello di gengiva, i denti di sopra e di sotto, e un poco di neve sulla soglia. Oltre c'è la montagna (un pannello, più indietro)."""
    x, y, z = p.T; k = Corpo(len(p)); n1, n2 = rumore(p, 1.1, 111) - 0.5, rumore(p, 3.2, 114) - 0.5; q = specchia(p); ax = q[:, 0]
    fuori = np.hypot(x / 2.75, (y - 2.35) / 3.0); ell = (fuori - 1) * 2.8; giro_ = np.arctan2(x, y - 2.35)
    giro_c = (ell - 0.95) / 0.84 + 0.12 * np.sin(giro_ * 5) + 0.7 * n1; creste = (0.20 + 0.09 * np.sin(np.floor(giro_c) * 2.4)) * np.abs(np.sin(np.pi * giro_c)) ** 0.6 * (1 + 0.35 * np.sin(giro_ * 7 + np.floor(giro_c) * 1.7)) * liscio(0.9, 1.5, ell)
    k.piu(np.maximum(np.maximum((z - 0.03 - piega(y) - creste - 0.10 * n1 - 0.035 * n2) * 0.86, -0.75 - z), -ell))
    grinze = np.abs(np.sin(giro_ * 16 + 0.8 * np.sin(ell * 5))) ** 0.6; k.piu(np.hypot(ell - 0.24, (z + 0.18) * 0.82) - 0.50 - 0.040 * grinze - 0.07 * n1, 0.18)                      # la gengiva, tutt'attorno
    k.piu(np.maximum(np.hypot((z + 0.30) / 1.35, np.maximum(np.abs(y + 0.02) - 0.05, 0)) - 0.27 - 0.03 * np.cos(x * 5.2), ax - 2.9), 0.12)                    # la mascella di sotto, sulla soglia
    def uno(a, b, r, g, seme, che, collo):
        a, b = V(*a), V(*b); u = (b - a) / np.linalg.norm(b - a); vic = np.linalg.norm(p - (a + b) / 2, axis=1) < np.linalg.norm(b - a) / 2 + 0.85; w = p[vic]; intero, t, _ = _dente_v(w, a, b, r, g, seme); h = np.linalg.norm(b - a); lungo = t * h
        k.piu(_pieno(vic, ellissoide(w, a + u * (collo - 0.16), (r * 1.45, r * 1.25, r * 1.35))), 0.12); k.piu(_pieno(vic, np.hypot(intero - 0.066, (lungo - collo) * 0.75) - 0.080), 0.09)
        k.meno(_pieno(vic, np.maximum(intero - 0.028, collo - 0.12 - lungo)), 0.02)
        for d, m in _un_dente(w, a, b, r, g, seme, che):
            k.piu(_pieno(vic, d), 0.0, m)
    for a, b, r, g, seme, che, collo in _denti_ingresso():
        uno(a, b, r, g, seme, che, collo)
    for tx, h, r in ((0.02, 0.18, 0.27), (0.66, 0.26, 0.29), (1.32, 0.66, 0.33)):    # in mezzo li hanno consumati i carri
        d = _dente(q, (tx, 0.02, -0.30), (tx - 0.05, h + 0.12, -0.26), r, (0, 0, 0.08)); k.piu(np.maximum(d, y - h * 0.80 - 0.20 * n2), 0.05, 3)
    # la neve soffiata dentro: poca, contro la soglia e ai piedi dei denti
    neve = y - 0.24 * np.exp(-(x / 2.0) ** 2 - ((z + 0.85) / 0.72) ** 2) - 0.11 * np.exp(-((ax - 2.0) / 0.55) ** 2 - ((z - 0.10) / 0.42) ** 2) - 0.09 * (rumore(p, 1.6, 113) - 0.5) + 0.075
    k.piu(np.maximum(np.maximum(neve, -0.07 - y), np.maximum(z - 1.2, ax - 2.9)), 0.03, 2)
    return k.fine()


def bocca():
    assi = [(a, b, r) for a, b, r, *_ in _denti_ingresso()] + [((lato * tx, 0.02, -0.30), (lato * tx, 0.6, -0.26), 0.28) for tx in (0.66, 1.32) for lato in (1, -1)] + [((0.02, 0.02, -0.3), (0.0, 0.6, -0.26), 0.26)]
    return scolpisci(_bocca, (-4.1, -0.10, -1.55), (4.1, 9.35, 1.95), 0.052, 17500, _uv_assi(assi), minimo=0.004)


LINGUA = (1.25, 16.0)               # da dove a dove arriva, dalla soglia


def larga_lingua(z):
    """Mezza larghezza della lingua a z metri dalla soglia."""
    f = np.clip((np.asarray(z, float) - LINGUA[0]) / (LINGUA[1] - LINGUA[0]), 0, 1); punta = np.clip(f / 0.17, 0, 1); return (1.95 + 0.42 * f) * np.sqrt(np.clip(1 - (1 - punta) ** 2, 0, 1)) + 0.09 * np.sin(z * 1.9) * punta


def lingua():
    """La lingua, impietrita: una passatoia lunga quindici metri. I bordi sono grossi e arrotolati, in mezzo corre il solco; dove si cammina è bassa (tre dita); in fondo, a V, le papille
    grandi come scodelle. Sopra ci hanno inchiodato tre lame di ferro, per non scivolare."""
    r = Rete(); nz, nx = 104, 33; f = np.linspace(0, 1, nz) ** 1.15; z = LINGUA[0] + (LINGUA[1] - LINGUA[0]) * f; w = np.maximum(larga_lingua(z), 0.02); v = np.linspace(-1, 1, nx); u = np.sign(v) * (1 - (1 - np.abs(v)) ** 1.55); U, Z = np.meshgrid(u, z)
    W = w[:, None]; X = U * W + 0.05 * np.sin(Z * 0.8); q = np.stack([X.ravel(), 0 * X.ravel(), Z.ravel()], 1); n1 = (rumore(q, 0.9, 161) - 0.5).reshape(X.shape); n2 = (rumore(q, 2.6, 162) - 0.5).reshape(X.shape); a = np.abs(U)
    def alta(X, Z, a, W, n1, n2):
        orlo = np.sqrt(np.clip(1 - a ** 7, 0, 1)); rotolo = 0.105 * np.exp(-((a - 0.84) / 0.12) ** 2); solco = np.exp(-((X - 0.05 * np.sin(Z * 0.8)) / 0.19) ** 2) * liscio(1.7, 3.6, Z)
        pieghe = 0.026 * np.sin(Z * 5.2 + 1.2 * np.sin(X * 2.0) - 1.8 * a) * liscio(0.25, 0.7, a) + 0.010 * np.sin(Z * 8.3 - 2.2 * a + 1.5 * np.sin(Z * 0.9)) + 0.016 * np.sin(X * 9.0) * liscio(9.0, 14.0, Z)
        return orlo * (0.050 + rotolo * (0.75 + 0.8 * n1) + 0.035 * n1 + 0.018 * n2 + pieghe + 0.09 * np.exp(-((Z - LINGUA[0]) / 0.9) ** 2) * (1 - a)) - 0.052 * solco * orlo - 0.035 * (a > 0.999)
    Y = alta(X, Z, a, W, n1, n2); Y = np.where(a < 0.93, np.maximum(Y, 0.022 + 0.005 * np.sin(Z * 3.1)), Y)          # il solco non scende sotto il pavimento, sennò si bucava a rombi
    L = np.clip(0.30 + 0.75 * liscio(1.0, 0.93, a), 0, 1) * (1 - 0.42 * np.exp(-((X - 0.05 * np.sin(Z * 0.8)) / 0.15) ** 2) * liscio(1.7, 3.6, Z)) * np.clip(0.80 + 6.0 * (Y - 0.055), 0.45, 1.0)
    r.griglia(np.stack([X, Y, Z], 2), L, np.clip(0.15 + 5.5 * np.maximum(Y - 0.09, 0), 0, 0.9), 0, np.stack([X + 40.0, Z], 2), guarda=V(0, 1, 0))
    g = np.linspace(0, 2 * np.pi, 13)
    for i in range(-5, 6):                                                          # le papille grandi, a V
        x, zz, s = i * 0.33, 14.35 - 0.24 * abs(i), 0.155 - 0.008 * abs(i); a_ = abs(x) / float(larga_lingua(zz)); y0 = 0.045
        giri_ = [(1.55, -0.012, 0.45, 0.1), (1.30, 0.030, 0.75, 0.3), (1.08, 0.022, 0.35, 0.1), (0.98, 0.050, 0.70, 0.3), (0.72, 0.092, 1.0, 0.7), (0.35, 0.108, 1.0, 0.8), (0.0, 0.110, 1.0, 0.8)]
        P = np.stack([np.stack([x + s * k * np.cos(g), np.full(13, y0 + h), zz + s * k * np.sin(g)], 1) for k, h, _, _ in giri_]); r.griglia(P, np.array([[q_[2]] for q_ in giri_]), np.array([[q_[3]] for q_ in giri_]), 0, P[..., [0, 2]] + V(40.0, 0, 0)[:2], chiusa=True, guarda=V(0, 1, 0))
    caso = np.random.default_rng(163)
    for zz in (5.4, 8.1, 10.8):                                                     # le lame inchiodate: corrono da un bordo all'altro, piegate com'è piegata lei
        m = float(larga_lingua(zz)) * 0.80; xs = np.linspace(-m, m, 9); storta = caso.uniform(-0.12, 0.12); zs = zz + storta * xs / m + caso.uniform(-0.015, 0.015, 9)
        ys = np.array([float(alta(np.array([[x]]), np.array([[c]]), np.array([[abs(x) / float(larga_lingua(c))]]), None, np.zeros((1, 1)), np.zeros((1, 1)))[0, 0]) for x, c in zip(xs, zs)]) + 0.030
        r.sbarra(np.stack([xs, ys, zs], 1), 0.17, 0.06)
        for x in (-0.86 * m, -0.30 * m, 0.33 * m, 0.88 * m):
            r.chiodo((x, float(np.interp(x, xs, ys)), float(np.interp(x, xs, zs))), 0.040, 0.026, 6, verso=(0, 1, 0))
    return r.forma()


# ------------------------------------------------------------------ lo squarcio: dove le scaglie sono cadute tutte, e da fuori entra la luna
SQ = (0.10, 6.10, 1.06, 0.94)       # il buco: centro e mezze misure


def _orlo_squarcio(p):
    """Il fianco strappato, visto da sotto: la carne spessa mezzo metro, a strati, che si arriccia in dentro attorno al buco; due costole spezzate che ne escono; un poco di neve ferma sul labbro
    di sotto e due ghiaccioli."""
    cx, cy, a, b = SQ; x, y = p[:, 0] - cx, p[:, 1] - cy; z = p[:, 2] - piega(p[:, 1]); g = np.arctan2(x, y); n1, n2 = rumore(p, 2.1, 43) - 0.5, rumore(p, 5.5, 44) - 0.5; k = Corpo(len(p))
    w = 1 + 0.10 * np.sin(3 * g + 1.0) + 0.07 * np.sin(7 * g + 0.4) + 0.05 * np.sin(11 * g); e = (np.hypot(x / (a * w), y / (b * w)) - 1) * 0.96
    strati = 0.050 * np.abs(np.sin(z * 11 + 2.2 * n1 + g)) ** 0.7
    k.piu(np.maximum(np.hypot(np.maximum(e - 0.20, 0), np.maximum(np.abs(z + 0.22) - 0.26, 0)) - 0.17 - strati - 0.10 * n1 - 0.04 * n2, -(e + 0.10)), 0.0, 1)
    k.piu(np.hypot(e - 0.10, z - 0.20) - 0.105 - 0.030 * np.abs(np.sin(g * 8)) ** 0.6 - 0.05 * n1, 0.10, 1)                             # il labbro, che si è gonfiato in fuori
    for (x0, y0, z0), (x1, y1, z1), r0, r1, s in (((-1.75, 0.62, 0.02), (-0.34, 0.20, -0.16), 0.150, 0.105, 0.0), ((1.80, -0.28, -0.05), (0.42, -0.02, -0.20), 0.165, 0.110, 2.0), ((1.15, 1.45, -0.10), (0.62, 0.52, -0.22), 0.100, 0.070, 4.0)):
        A, B = V(cx + x0, cy + y0, z0), V(cx + x1, cy + y1, z1); P = np.stack([p[:, 0], p[:, 1], z], 1); l = (B - A) / np.linalg.norm(B - A); lungo = (P - B) @ l; d = capsula(P, A, B + l * 0.2, r0, r1, (1.0, 1.0, 1.35))
        k.piu(np.maximum(d, lungo + 0.16 * np.abs(np.sin(np.arctan2((P - B) @ V(0, 0, 1), (P - B) @ np.cross(l, V(0, 0, 1))) * 2.5 + s)) - 0.09 + 0.20 * n2), 0.02, 3)                          # il capo è spezzato a schegge
    for t in (-0.62, -0.25, 0.18, 0.55):
        xx, yy = a * 0.92 * np.sin(t), -b * 0.92 * np.cos(t); k.piu(ellissoide(p, (cx + xx, cy + yy + 0.02, -0.20 + float(piega(cy + yy))), (0.25, 0.075, 0.26)) - 0.02 * n2, 0.05, 3)
    return k.fine()


def muro_c():
    """La campata squarciata, in alto: di là c'è la notte, con la luna. L'orlo è carne spessa e osso; sul labbro di sotto si è fermata un po' di neve."""
    cx, cy, a, b = SQ; r = Rete(); scaglie(r, senza=((cx, cy, 1.22, 1.06),), alzate={(-1, 6): (0.06, -0.14), (1, 5): (0.05, 0.12)}); zoccolo(r, seme=9); cerchiatura(r, seme=10)
    # la carne, con il buco
    X, Y = np.meshgrid(np.linspace(-META - 0.1, META + 0.1, 15), np.linspace(0, ALTO + 0.3, 27)); P = np.stack([X, Y, -0.10 + piega(Y)], 2); r.griglia(P, 0.8, 0.1, 1, np.stack([X, Y], 2))
    v = r.P[-1][r.F[-1] - (r.o - len(r.P[-1]))].mean(1); r.F[-1] = r.F[-1][((v[:, 0] - cx) / (a * 1.10)) ** 2 + ((v[:, 1] - cy) / (b * 1.10)) ** 2 > 1]
    # il cielo (UV.x > 0.5: lo dice al materiale)
    q = np.array([[-1.70, -1.60], [1.70, -1.60], [1.70, 1.60], [-1.70, 1.60]]); r.piu(np.stack([cx + q[:, 0], cy + q[:, 1], np.full(4, -0.62)], 1), np.tile(V(0, 0, 1), (4, 1)), Rete.tinta(1.0, 0.0, 3, (4,)), [(0, 1, 2), (0, 2, 3)], np.ones((4, 2)))
    for x, l, s in ((-0.30, 0.40, 0.050), (0.40, 0.55, 0.058)):                       # due ghiaccioli
        y0 = cy + b * 0.90 * np.sqrt(max(0.05, 1 - (x / a) ** 2)); h = np.linspace(0, 2 * np.pi, 6); z0 = 0.02 + float(piega(y0))
        r.griglia(np.stack([np.stack([cx + x + s * f * np.cos(h), np.full(6, y0 + 0.10 - l * d), z0 + s * f * np.sin(h)], 1) for d, f in ((0, 1.2), (0.45, 0.75), (1.0, 0.05))]), 1.0, 0.6, 3, chiusa=True, guarda=np.stack([np.cos(h), 0 * h, np.sin(h)], 1))
    orlo = scolpisci(_orlo_squarcio, (cx - 1.95, cy - 1.45, -0.60), (cx + 1.95, cy + 1.75, 1.05), 0.040, 2600)
    # che cosa è osso e che cosa neve, nella quarta materia, lo dice la UV: sotto -0,5 è osso (metri attorno e per il lungo)
    p, n, c, f, u = orlo; quarta = (c[:, 1] < 0.5) & (c[:, 3] < 0.5); osso = quarta & ~((n[:, 1] > 0.15) & (p[:, 1] < cy - 0.42) & (np.abs(p[:, 0] - cx) < 0.95)); u = u.copy(); u[osso] = np.stack([-1.0 - np.abs(p[osso, 1] - cy + 3), p[osso, 0] + 5.0], 1)
    return unisci(r.forma(), (p, n, c, f, u))


# ------------------------------------------------------------------ in terra: niente disegni, cose vere
def grata():
    """In mezzo alla sala delle incudini: un pozzo tondo che scende fino alla carne viva, chiuso da una grata di ghisa a squame; attorno, lamiere bullonate."""
    r = Rete(); R = 2.02; g = np.linspace(0, 2 * np.pi, 41); caso = np.random.default_rng(7); onda = 0.05 * np.sin(5 * g) + 0.04 * np.sin(9 * g + 1)
    tondo_ = lambda q, h: np.stack([q * np.sin(g), np.broadcast_to(h, g.shape), q * np.cos(g)], 1); dentro = np.stack([-np.sin(g), 0 * g, -np.cos(g)], 1)
    r.griglia(np.stack([tondo_(R + 0.02, -0.01), tondo_(R - 0.02, -0.42), tondo_(R - 0.08 + onda, -0.92), tondo_(R - 0.24 + onda, -1.44)]), np.array([[0.9], [0.65], [0.6], [0.8]]), 0.15, 0, np.stack([np.stack([g * R, np.full(41, h)], 1) for h in (0, -0.4, -0.9, -1.4)]), chiusa=True, guarda=dentro)
    P = np.stack([tondo_(q, -1.36 + 0.07 * np.sin(3 * g + q * 4) * (q > 0.1) + 0.05 * np.cos(q * 6)) for q in (0.02, 0.45, 0.95, 1.45, R - 0.05)]); r.griglia(P, 1.0, 0.1, 1, P[..., [0, 2]], chiusa=True, guarda=V(0, 1, 0))
    base = (0.34, 0.60, 0.99, 1.48, 2.02); n = 10; d = np.pi / n; s = np.linspace(-1, 1, 7)
    for k in range(4):                                                              # ogni squama poggia i piedi sulle punte di quelle prima
        for i in range(n):
            a = 2 * np.pi * (i + 0.5 * (k % 2)) / n + s * d; q = base[k] + (base[k + 1] * 1.03 - base[k]) * np.sqrt(np.clip(1 - s ** 2, 0, 1)) ** 0.8; r.sbarra(np.stack([q * np.sin(a), np.full(7, 0.012), q * np.cos(a)], 1), 0.058 + 0.008 * k, 0.085)
    r.sbarra(tondo_(0.335, 0.020)[::2], 0.10, 0.09, chiusa=True); r.sbarra(tondo_(R + 0.09, 0.038), 0.26, 0.13, chiusa=True)
    c = np.linspace(0, 2 * np.pi, 11)[:-1]; r.piastra(np.stack([0.25 * np.sin(c), 0.25 * np.cos(c)], 1), 0.030, 0.06, 0.02); r.chiodo((0, 0.028, 0), 0.085, 0.05, 8, verso=(0, 1, 0))
    for i in range(20):
        a = 2 * np.pi * (i + 0.5) / 20; r.chiodo(((R + 0.09) * np.sin(a), 0.036, (R + 0.09) * np.cos(a)), 0.042, 0.026, 5, verso=(0, 1, 0))
    tagli = np.concatenate([[0], np.cumsum(caso.uniform(0.8, 1.25, 10))]); tagli = tagli / tagli[-1] * 2 * np.pi
    for i in range(10):
        if i == 6:                                                                  # una manca: l'hanno presa per rattoppare altrove
            continue
        a0, a1 = tagli[i] + 0.012, tagli[i + 1] - 0.012; r1 = 3.35 + caso.uniform(-0.12, 0.38); q0 = R + 0.255; u = np.linspace(a0, a1, 4); y = 0.026 + caso.uniform(-0.006, 0.008); p = caso.uniform(-0.006, 0.006, 2)
        r.piastra(np.concatenate([np.stack([q0 * np.sin(u), q0 * np.cos(u)], 1), np.stack([r1 * np.sin(u[::-1]), r1 * np.cos(u[::-1])], 1)]), y, 0.05, 0.014, pende=p, minimo=0.012)
        for q, e in ((q0 + 0.13, 0.12), (r1 - 0.14, 0.09)):
            for a in (a0 + e / q * 1.6, a1 - e / q * 1.6):
                r.chiodo((q * np.sin(a), y - 0.002, q * np.cos(a)), 0.046, 0.030, 5, verso=(0, 1, 0))
    return r.forma()


CANALE = 14 / 6                     # mezza campata


def _sbavatura(p):
    """Metallo traboccato e gelato sull'orlo, a lingue basse una sull'altra."""
    x, y, z = p.T; k = Corpo(len(p))
    for c, g, m in (((0.60, 0.030, 0.10), (0.20, 0.050, 0.34), 0), ((0.80, 0.022, -0.02), (0.20, 0.040, 0.20), 0), ((0.74, 0.024, 0.30), (0.17, 0.038, 0.13), 0), ((0.53, -0.07, 0.06), (0.06, 0.16, 0.20), 0), ((0.95, 0.014, 0.05), (0.11, 0.028, 0.10), 0)):
        k.piu(ellissoide(p, c, g), 0.03, m)
    k.d = k.d + 0.020 * (rumore(p, 6.0, 76) - 0.5); k.d = np.maximum(k.d, -0.03 - np.where(x < 0.57, 0.16, 0.0) - y); return k.fine()


def canale(che=0):
    """Un tratto di canaletta (corre lungo z): il metallo va in fondo, sotto una grata che i fabbri hanno fuso come una lisca, la spina in mezzo e dieci costole per parte; le sponde sono
    lastre di ghisa bullonate. (Con le traverse dritte pareva una scala a pioli.) `che`: 0 intera, 1 rotta, e dove il metallo è traboccato è rimasta la sbavatura, 2 coperta da due lastre.
    Il pavimento qui ha il buco (forgia_pavimento, `canali`)."""
    r = Rete(); caso = np.random.default_rng((71, 73, 79)[che]); n = 9; z = np.linspace(-CANALE / 2, CANALE / 2, n); dentro = np.abs(z) < CANALE / 2 - 0.01
    for l in (-1, 1):
        a_, b_ = dentro * caso.uniform(-0.020, 0.024, n), dentro * caso.uniform(-0.030, 0.030, n)              # la parete l'ha mangiata il metallo; ai capi combacia col tratto dopo
        r.griglia(np.stack([np.stack([l * (x + dx), np.full(n, y), z], 1) for x, y, dx in ((0.560, 0.0, 0 * z), (0.546, -0.045, 0.4 * a_), (0.505, -0.17, a_), (0.470, -0.32, b_))]), np.array([[0.8], [0.95], [0.75], [0.8]]), np.array([[0.2], [0.9], [0.15], [0.1]]), 2, guarda=V(-l, 0.2, 0))
        taglio = caso.uniform(-0.30, 0.30)
        for a, b in ((-CANALE / 2, taglio), (taglio, CANALE / 2)):
            e, y = caso.uniform(0.72, 0.79, 3), 0.036 + caso.uniform(-0.006, 0.010); r.piastra(np.array([(l * 0.542, a + 0.007), (l * e[0], a + 0.007), (l * e[1], (a + b) / 2), (l * e[2], b - 0.007), (l * 0.542, b - 0.007)]), y, 0.05, 0.014, pende=(l * caso.uniform(-0.03, 0.01), caso.uniform(-0.006, 0.006)), minimo=0.012)
            for q in (a + 0.12, (a + b) / 2, b - 0.12):
                r.chiodo((l * 0.665, y - 0.003, q), 0.036, 0.024, 5, verso=(0, 1, 0))
    X, Z = np.meshgrid(np.linspace(-0.50, 0.50, 7), z); Y = -0.245 + 0.030 * np.cos(X * 3.1); r.griglia(np.stack([X, Y, Z], 2), 1.0, 0.1, 1, np.stack([X, Z], 2), guarda=V(0, 1, 0))
    if che == 2:                                                                                       # due lastre calate sopra: fra l'una e l'altra resta una fessura
        for a, b, gira, y in ((-CANALE / 2 + 0.06, -0.055, 0.020, 0.062), (0.050, CANALE / 2 - 0.05, -0.034, 0.070)):
            q = np.array([(-0.63, a), (-0.655, (a + b) / 2), (-0.62, b), (0.0, b + 0.018), (0.63, b), (0.655, (a + b) / 2), (0.60, a), (0.0, a - 0.012)]); m = np.array([0.0, (a + b) / 2]); c_, s_ = np.cos(gira), np.sin(gira); q = (q - m) @ np.array([[c_, s_], [-s_, c_]]) + m
            r.piastra(q, y, 0.05, 0.016, pende=(caso.uniform(-0.012, 0.012), caso.uniform(-0.010, 0.010)), minimo=0.012)
            for l in (-1, 1):
                for e in (a + 0.13, b - 0.13):
                    r.chiodo((l * 0.52, y - 0.002, e), 0.042, 0.028, 6, verso=(0, 1, 0))
            r.sbarra(np.array([(-0.20, y - 0.01, (a + b) / 2), (-0.17, y + 0.030, (a + b) / 2), (0.0, y + 0.036, (a + b) / 2 + 0.01), (0.17, y + 0.030, (a + b) / 2), (0.20, y - 0.01, (a + b) / 2)]), 0.040, 0.030)      # il manico
        return r.forma()
    manca = lambda z_: che == 1 and -0.42 < z_ < 0.60
    for a, b in (((-CANALE / 2, -0.38), (0.66, CANALE / 2)) if che == 1 else ((-CANALE / 2, CANALE / 2),)):
        g = np.linspace(a, b, max(int((b - a) / 0.29), 3)); r.sbarra(np.stack([0.012 * np.sin(g * 5.1) * (np.abs(g) < CANALE / 2 - 0.05), 0.058 + 0.0 * g, g], 1), 0.115, 0.080)
    for k in range(10):
        c = (k + 0.5) / 10 * CANALE - CANALE / 2
        if not manca(c):
            r.chiodo((0.0, 0.056, c - 0.095), 0.058, 0.030, 6, verso=(0, 1, 0))
        for l in (-1, 1):
            w = caso.uniform(0.098, 0.138); h = caso.uniform(-0.004, 0.006); x = np.array([0.03, 0.20, 0.40, 0.62]); zz = c - 0.095 + 0.200 * (x / 0.62) ** 1.7 + caso.uniform(-0.008, 0.008); y = np.array([0.052, 0.066, 0.064, 0.040]) + h
            if manca(c):
                if l > 0 and k in (4, 6):                                                              # queste hanno ceduto: pendono dentro, dall'orlo
                    r.sbarra(np.stack([np.array([0.62, 0.47, 0.34, 0.27]), np.array([0.045, 0.030, -0.080, -0.225]), c + 0.10 - 0.09 * np.arange(4) / 3], 1), w * 0.8, 0.050)
                elif l < 0 and k in (3, 5, 7):                                                         # di queste è rimasto il moncone
                    r.sbarra(np.stack([-np.array([0.63, 0.55, 0.47 - 0.03 * (k == 5)]), np.array([0.042, 0.058, 0.056]), c + 0.09 - 0.05 * np.arange(3)], 1), w * 0.85, 0.050)
                continue
            r.sbarra(np.stack([l * x, y, zz], 1), w, 0.054)
    return unisci(r.forma(), scolpisci(_sbavatura, (0.40, -0.26, -0.40), (1.16, 0.12, 0.56), 0.021, 420)) if che == 1 else r.forma()


def canale_b():
    """Il tratto malandato: ogni tanto, al posto di quello buono."""
    return canale(1)


def canale_c():
    """Il tratto coperto."""
    return canale(2)


def canale_capo():
    """La testa della canaletta: la chiude dalla parte di +z."""
    r = Rete(); r.griglia(np.stack([np.stack([np.linspace(-0.56, 0.56, 3), np.full(3, y), np.zeros(3)], 1) for y in (0.0, -0.42)]), np.array([[0.7], [0.8]]), 0.1, 2, guarda=V(0, 0, -1))
    r.piastra(np.array([(-0.78, -0.02), (0.78, -0.02), (0.78, 0.30), (0.62, 0.44), (-0.62, 0.44), (-0.78, 0.30)]), 0.040, 0.06, 0.016)
    for x in (-0.62, 0.0, 0.62):
        r.chiodo((x, 0.038, 0.20), 0.045, 0.030, 6, verso=(0, 1, 0))
    return r.forma()


def _taglia(q, n, c):
    """La parte di un poligono dove q·n ≤ c."""
    s = q @ n - c; fuori = []
    for a in range(len(q)):
        b = (a + 1) % len(q)
        if s[a] <= 0:
            fuori.append(q[a])
        if (s[a] <= 0) != (s[b] <= 0):
            fuori.append(q[a] + (q[b] - q[a]) * s[a] / (s[a] - s[b]))
    return np.array(fuori)


def _infranto(r, pt, scala, alto, sale, stretta, tiene, seme, orlo=0.016):
    """Lastre di pietra saltate: i poligoni di Voronoi dei punti `pt`, ognuno con la sua quota e la sua pendenza. `scala`: di quanto si schiaccia il cerchio (x, z)."""
    caso = np.random.default_rng(seme); rho = np.linalg.norm(pt / scala, axis=1)
    for i, p in enumerate(pt):
        if not tiene(rho[i], caso.random()):
            continue
        q = np.array([(-3, -3), (3, -3), (3, 3), (-3, 3)], float)
        for j, w in enumerate(pt):
            d = w - p; l = np.linalg.norm(d)
            if j != i and l < 6 and len(q) > 2:
                q = _taglia(q, d / l, l / 2 - stretta(rho[i]) * (1 + 0.5 * np.sin(i * 3.1 + j * 1.7)))
        if len(q) < 3:
            continue
        q = q[np.linalg.norm(q - np.roll(q, 1, 0), axis=1) > 0.04]
        if len(q) < 3:
            continue
        h = float(alto(rho[i])) + caso.uniform(-0.010, 0.012); verso = p / max(np.linalg.norm(p), 1e-6)
        r.piastra(q + p, max(h, 0.016), h + 0.03, orlo, 0, 1.0, verso * float(sale(rho[i])) + caso.uniform(-0.014, 0.014, 2), 0.013, 0.85)


def _a_giri(giri_, seme, scala=(1.0, 1.0), sparsi=0.30, saltano=0.0):
    """Punti sparsi attorno a un colpo, giro dopo giro; `saltano`: quanti ne mancano (lì una lastra è rimasta intera, più grande delle altre)."""
    caso = np.random.default_rng(seme); pt = []
    for k, (q, n) in enumerate(giri_):
        passo = (giri_[min(k + 1, len(giri_) - 1)][0] - giri_[max(k - 1, 0)][0]) / 2; a0 = caso.uniform(0, 6.28)
        for a in a0 + 2 * np.pi * (np.arange(n) + caso.uniform(-0.42, 0.42, n)) / n:
            if q == 0 or k >= len(giri_) - 2 or caso.random() > saltano:
                pt.append(np.array([np.sin(a), np.cos(a)]) * max(0.0, q + passo * sparsi * caso.uniform(-1.5, 1.5) * (q > 0)) * scala)
    return np.array(pt)


def _metallo(r, raggi, bordo, scala, caldo):
    """Quello che è salito fra le lastre: un fondo di metallo, che B dice quanto scotta ancora."""
    g = np.linspace(0, 2 * np.pi, 34); w = bordo * (1 + 0.065 * np.sin(3 * g + 1) + 0.045 * np.sin(7 * g)); P = np.stack([np.stack([q * w * np.sin(g) * scala[0], np.full(34, 0.009), q * w * np.cos(g) * scala[1]], 1) for q in raggi])
    r.griglia(P, 1.0, caldo(np.hypot(P[..., 0] / scala[0], P[..., 2] / scala[1])), 1, P[..., [0, 2]], chiusa=True, guarda=V(0, 1, 0))


def valvola():
    """In mezzo al Cuore: la valvola. L'anello è d'osso, dodici pezzi stretti con le staffe; i sette lembi li hanno rifatti i fabbri, di ferro, e si accavallano a girandola come le lame di un
    diaframma. Non chiudono bene: dalle fessure, e dal foro in mezzo, a ogni battito sale il calore. Niente è più alto di undici centimetri: ci si combatte sopra. Il pavimento qui ha il buco.
    Sul ferro UV.x dice quanto si è lontani dalla fessura (metri): vicino, il calore l'ha fatto rinvenire."""
    r, ferri = Rete(), Rete(); R, n = 2.44, 7; caso = np.random.default_rng(29); g = np.linspace(0, 2 * np.pi, 85)
    # l'anello d'osso: dodici pezzi, con la giuntura fra l'uno e l'altro
    giunta = np.exp(-(((g * 12 / (2 * np.pi) + 0.5) % 1.0 - 0.5) / 0.10) ** 2); gonfio = 1 + 0.16 * np.cos(g * 12 + np.pi) + 0.05 * np.sin(5 * g + 1); fuori = 0.045 * np.sin(3 * g + 0.6) + 0.03 * np.sin(7 * g)
    sez = ((2.43, -0.10, 0.35, 0.1), (2.44, 0.020, 0.8, 0.5), (2.52, 0.070, 1.0, 0.6), (2.68, 0.094, 1.0, 0.45), (2.84, 0.080, 1.0, 0.35), (2.98, 0.035, 0.85, 0.3), (3.05, -0.020, 0.45, 0.1)); w = np.concatenate([[0], np.cumsum([np.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(sez, sez[1:])])])
    P = np.stack([np.stack([(q + fuori * (q > 2.6)) * np.sin(g), h * np.where(h > 0, gonfio * (1 - 0.55 * giunta), 1.0) - 0.0, (q + fuori * (q > 2.6)) * np.cos(g)], 1) for q, h, *_ in sez])
    r.griglia(P, np.array([[q[2]] for q in sez]) * (1 - 0.55 * giunta), np.array([[q[3]] for q in sez]) * (1 - giunta), 3, np.stack([np.stack([np.full(85, 1.0 + a), g * 2.7], 1) for a in w]), chiusa=True, guarda=V(0, 1, 0))
    for i in range(12):                                                                          # le staffe, sopra ogni giuntura
        a = 2 * np.pi * (i + 0.5) / 12 + caso.uniform(-0.012, 0.012); v, o = V(np.sin(a), 0, np.cos(a)), V(np.cos(a), 0, -np.sin(a)); f_ = float(np.interp(a, g, fuori))
        r.fascia([v * q + V(0, h, 0) for q, h in ((2.405, -0.03), (2.43, 0.045), (2.54, 0.074), (2.70, 0.086), (2.87 + f_, 0.072), (3.02 + f_, 0.030), (3.13 + f_, 0.012))], 0.21, 0.03, 0.012, su=o, seme=i)
        r.chiodo(v * 2.56 + V(0, 0.076, 0), 0.050, 0.030, 6, verso=(0, 1, 0)); r.chiodo(v * (3.05 + f_) + V(0, 0.026, 0), 0.046, 0.030, 6, verso=(0, 1, 0))
    # i lembi: ognuno sale piano da una parte all'altra e finisce con l'orlo spesso sopra quello dopo; vanno verso il centro girando
    q = np.array([0.40, 0.62, 0.90, 1.22, 1.55, 1.88, 2.18, 2.42]); storta = lambda q_: 1.30 * (1 - q_ / R) ** 1.15
    s = np.array([0.0, 0.03, 0.24, 0.43, 0.50, 0.57, 0.78, 0.955, 0.985, 1.0]); alto = np.array([-0.16, 0.004, 0.018, 0.026, 0.044, 0.030, 0.044, 0.066, 0.056, -0.14]); luce = np.array([0.3, 0.75, 1, 1, 1, 1, 1, 1, 0.95, 0.35]); sp = np.array([0.1, 0.7, 0.15, 0.2, 0.75, 0.2, 0.15, 0.95, 0.9, 0.1])
    for i in range(n):
        fess = 0.105 + 0.045 * np.sin(q * 3.1 + i * 2.0) + caso.uniform(-0.012, 0.012, len(q)); largo_ = 2 * np.pi / n - fess / q; a0 = 2 * np.pi * i / n + storta(q) + 0.5 * fess / q
        A = a0[None] + s[:, None] * largo_[None]; H = np.repeat(alto[:, None], len(q), 1) + 0.010 * np.sin(q * 2.4 + i)[None] * (alto > 0)[:, None] + 0.022 * np.exp(-((q - 0.40) / 0.22) ** 2)[None] * (alto > 0)[:, None]
        P = np.stack([q[None] * np.sin(A), H, q[None] * np.cos(A)], 2); lontano = np.minimum(np.minimum(s[:, None], 1 - s[:, None]) * (largo_ * q)[None], (q - 0.40)[None])
        r.griglia(P, luce[:, None], sp[:, None], 2, np.stack([lontano, np.repeat(q[None], len(s), 0) + 3.0 * i], 2), guarda=V(0, 1, 0))
        for k in range(1, len(q)):                                                              # i chiodi lungo l'orlo alto
            a = float(np.interp(q[k] - 0.14, q, a0 + 0.90 * largo_)); u = q[k] - 0.14; h = 0.062 + 0.010 * np.sin(u * 2.4 + i); r.chiodo((u * np.sin(a), h, u * np.cos(a)), 0.030, 0.022, 5, verso=(0, 1, 0))
        a = float(a0[-2] + 0.50 * largo_[-2]); v, o = V(np.sin(a), 0, np.cos(a)), V(np.cos(a), 0, -np.sin(a))                       # il cardine, contro l'anello
        ferri.tubo([v * 2.31 + o * e + V(0, 0.058, 0) for e in (-0.36, -0.12, 0.12, 0.36)], 0.050, 7); ferri.piastra(np.array([(v * d + o * e)[[0, 2]] for d, e in ((2.28, -0.25), (2.28, 0.25), (1.98, 0.20), (1.86, 0.0), (1.98, -0.20))]), 0.066, 0.05, 0.012)
        for d, e in ((2.12, -0.12), (2.12, 0.12), (1.97, 0.0)):
            r.chiodo(v * d + o * e + V(0, 0.064, 0), 0.034, 0.024, 5, verso=(0, 1, 0))
    # sotto: le pareti, e quello che batte
    g = np.linspace(0, 2 * np.pi, 41); tondo_ = lambda q_, h: np.stack([q_ * np.sin(g), np.broadcast_to(h, g.shape), q_ * np.cos(g)], 1); r.griglia(np.stack([tondo_(2.45, -0.06), tondo_(2.40, -0.50), tondo_(2.30, -0.95)]), np.array([[0.5], [0.7], [0.9]]), 0.1, 0, np.stack([np.stack([g * R, np.full(41, h)], 1) for h in (0, -0.5, -0.95)]), chiusa=True, guarda=-tondo_(1.0, 0.0))
    P = np.stack([tondo_(q_, -0.62 - 0.22 * (q_ / 2.4) ** 2 + 0.05 * np.sin(3 * g + q_ * 4) * (q_ > 0.1)) for q_ in (0.02, 0.5, 1.0, 1.6, 2.36)]); r.griglia(P, 1.0, np.array([[1.0], [0.97], [0.88], [0.76], [0.58]]), 1, P[..., [0, 2]], chiusa=True, guarda=V(0, 1, 0))
    altri = ferri.forma(); altri[4][:] = 0; return unisci(r.forma(), altri)


def orma():
    """Dove ha messo i piedi, dal focolare al centro della sala: lastre sfondate, lunghe due metri, col metallo nelle spaccature."""
    r = Rete(); s = np.array([0.62, 1.0]); pt = _a_giri(((0.0, 1), (0.36, 5), (0.70, 8), (1.05, 11), (1.42, 13), (1.9, 13)), 23, s)
    _infranto(r, pt, s, lambda q: np.interp(q, [0, 0.5, 0.95, 1.4], [0.014, 0.018, 0.062, 0.022]), lambda q: np.interp(q, [0, 0.6, 1.0, 1.5], [0, 0.02, 0.055, -0.04]), lambda q: 0.026 * np.exp(-q / 0.8) + 0.006, lambda q, a: q < 1.0 or (q < 1.3 and a > 0.45), 24, 0.012)
    _metallo(r, (0.01, 0.4, 0.75, 1.0), 0.98, s, lambda q: np.exp(-q / 0.8)); return r.forma()


# ------------------------------------------------------------------ quello su cui lavorano i fabbri
def _scaldata(forma, quanto):
    """Per i pezzi con `per_b` = 1: quanto scotta ogni punto della seconda materia lo dice il suo B. `quanto(p)` lo dà punto per punto."""
    p, n, c, f, u = forma; c = c.copy(); caldi = (c[:, 1] < 0.5) & (c[:, 3] > 0.5); c[caldi, 2] = np.clip(quanto(p[caldi]), 0, 1); return p, n, c, f, u


def _scudo(lunga=1.25, mezza=0.50, concava=0.34, spesso=0.055, m=1, chiglia=0.055, numero=0, fitta=True, dietro=True):
    """Una scaglia staccata dal muro: la punta verso -y, la chiglia in mezzo, l'orlo spesso. Il dritto guarda +z. `fitta` = no: quelle piccole, che si ripetono a decine."""
    r = Rete(); u = np.array([-1, -.88, -.64, -.36, -.12, 0, .12, .36, .64, .88, 1.0]) if fitta else np.array([-1, -.62, -.16, 0, .16, .62, 1.0]); w = np.abs(u); sotto = -lunga * 0.5 + 0.52 * lunga * w ** 1.9; sopra = lunga * 0.5 - 0.15 * lunga * w ** 2.4
    v = np.array([0, .08, .28, .52, .78, .95, 1.0] if fitta else [0, .16, .5, .8, 1.0]); n = len(v); mz = len(u) // 2; y = sotto + (sopra - sotto) * v[:, None]; x = np.broadcast_to(u * mezza, y.shape); U = np.stack([np.broadcast_to(u * 0.999 + 4 * numero, y.shape), np.broadcast_to(0.02 + 0.98 * v[:, None], y.shape)], 2)
    z = -concava * x ** 2 - 0.09 * y ** 2 + chiglia * np.exp(-(u / 0.15) ** 2) * (1 - 0.35 * np.linspace(0, 1, n)[:, None]); P = np.stack([x, y, z], 2); sp = np.full(y.shape, 0.2); sp[:, mz] = 0.75; sp[[0, -1]] = 1.0; sp[:, [0, -1]] = 1.0
    r.griglia(P, 1.0, sp, m, U, guarda=V(0, 0, 1)); giro_ = lambda q: np.concatenate([q[0], q[1:, -1], q[-1, -2::-1], q[-2::-1, 0]]); a = giro_(P); fuori = a * V(1, 1, 0)
    if dietro:
        r.griglia(P - V(0, 0, spesso), 0.45, 0.1, m, U, guarda=V(0, 0, -1))
    righe = [(a - V(0, 0, spesso), 0.3)] + ([(a - V(0, 0, 0.012) + fuori * 0.018, 1.0)] if fitta else []) + [(a, 1.0)]
    r.griglia(np.stack([q for q, _ in righe]), 0.9, np.array([[k] for _, k in righe]), m, np.stack([giro_(U)] * len(righe)), chiusa=True, guarda=np.stack([fuori] * len(righe))); return r.forma()


def _incudine(p):
    x, y, z = p.T; k = Corpo(len(p)); r = np.hypot(x, z)
    # il ceppo: una vertebra segata in piano, stretta da due cerchi
    d = np.maximum(_corpo_vertebra(p, 0.50, np.radians(-90), 0.72, 61), y - 0.985); k.piu(d)
    for h in (0.20, 0.80):
        k.piu(np.maximum(np.maximum(np.abs(d - 0.015) - 0.040, np.abs(y - h) - 0.080), r - 0.90) - 0.008, 0.012, 2)
    # l'incudine: piede, vita, corpo, corno
    k.piu(scatola(p, (0.02, 1.050, 0), (0.54, 0.085, 0.36), 0.04), 0.01, 2); k.piu(scatola(p, (0.0, 1.23, 0), (0.27, 0.17, 0.19), 0.08), 0.12, 2)
    k.piu(np.maximum(scatola(p, (-0.16, 1.525, 0), (0.88, 0.185, 0.30), 0.028), (-x - 0.62) * 0.62 + (1.48 - y) * 0.78 - 0.08), 0.07, 2)
    k.piu(np.maximum(catena(p, *curva([(0.50, 1.46, 0), (1.05, 1.49, 0), (1.55, 1.56, 0), (2.00, 1.69, 0)], [0.285, 0.240, 0.145, 0.030], 6), 0.02, (1.0, 1.0, 0.95)), y - 1.70), 0.05, 2)
    k.meno(scatola(p, (-0.84, 1.74, 0.0), (0.050, 0.14, 0.050), 0.01), 0.01)
    return k.fine()


def incudine():
    """Il posto di un fabbro di cenere: il ceppo è una vertebra segata e cerchiata; sull'incudine una scaglia del drago, rovente, sta diventando uno scudo. Tenaglie, mazza, scorie per terra."""
    r = Rete()
    for s, a, b in ((1, (-0.30, 1.80, 0.22), (-1.18, 1.96, 0.86)), (-1, (-0.36, 1.755, 0.28), (-1.28, 1.86, 0.74))):      # le tenaglie tengono la scaglia, i manici sporgono
        a, b = V(*a), V(*b); m = a * 0.72 + b * 0.28 + V(0, 0.02, 0); r.tubo([a, m + V(0.02, 0.02 * s, 0.05 * s), m, b * 0.55 + a * 0.45 + V(0.0, 0, 0.05 * s), b], [0.030, 0.036, 0.040, 0.026, 0.024], 6)
    r.chiodo((-0.56, 1.865, 0.41), 0.045, 0.032, 6, verso=(0, 1, 0))
    g = giro(2, 17) @ giro(1, 24); r.tubo([V(0.62, 0.0, 0.86) + g @ V(0, h, 0) for h in (0.34, 0.8, 1.26)], [0.040, 0.034, 0.038], 7, m=3)      # la mazza, appoggiata al ceppo a testa in giù
    r.trave(V(0.62, 0.0, 0.86) + g @ V(0, 0.20, 0), (0.24, 0.135, 0.135), g, 0.035, 2, asse=0)
    scudo = muovi(_scudo(0.98, 0.345, 0.55, 0.050), giro(1, 14) @ np.array([[0, 1, 0], [0, 0, 1], [1, 0, 0]], float), (0.05, 1.765, 0.0))
    scudo = _scaldata(scudo, lambda p: 1.0 - 0.62 * np.hypot((p[:, 0] - 0.10) / 0.55, p[:, 2] / 0.40) ** 1.7 - 0.10 * (p[:, 1] < 1.70))
    return unisci(scolpisci(_incudine, (-1.60, -0.04, -1.20), (2.10, 1.98, 1.20), 0.034, 5600, _uv_canna(1, 0.55)), scudo, r.forma())


def _orlo_uovo(a):
    """Quanto è alto l'orlo rotto del guscio, tutt'attorno: denti a caso, e un labbro basso davanti (verso +z) da cui si versa."""
    caso = np.random.default_rng(23); n = 15; g = np.linspace(-np.pi, np.pi, n + 1); h = caso.uniform(0.0, 0.52, n); h[::3] += 0.16; h = np.append(h, h[0]); q = np.interp(a, g + 0.10 * np.sin(g * 3), h)
    return 1.72 + q * (1 - 0.95 * np.exp(-(a / 0.42) ** 2)) - 0.16 * np.exp(-(a / 0.26) ** 2)


def _guscio(p):
    x, y, z = p.T; r = np.hypot(x, z); h = y - 1.18; return (np.hypot(r / 1.33, h / np.where(h < 0, 0.98, 1.95)) - 1) * 1.10


def _crogiolo(p):
    x, y, z = p.T; k = Corpo(len(p)); a = np.arctan2(x, z); r = np.hypot(x, z); d = _guscio(p) + 0.03 * (rumore(p, 1.3, 71) - 0.5); orlo = _orlo_uovo(a)
    k.piu(np.maximum(np.maximum(d, -(d + 0.095)), (y - orlo) * 0.75))
    for g, l, storta in ((0.9, 0.95, 0.35), (2.35, 0.70, -0.30), (-2.0, 1.05, 0.25), (-0.95, 0.60, -0.4)):                      # le crepe: partono dall'orlo e di là si vede il metallo
        giu = np.clip((1.95 - y) / l, 0, 1); c = g + storta * giu + 0.11 * np.sin(y * 9.0 + g * 5); k.meno(np.maximum(np.abs(np.angle(np.exp(1j * (a - c)))) * r - 0.055 * (1 - giu) ** 0.7, np.maximum(1.95 - l - y, np.abs(d) - 0.14)), 0.0)
    k.piu(np.maximum(y - 1.575 - 0.03 * (rumore(p, 2.2, 72) - 0.5), d + 0.055), 0.0, 1)                                       # pieno fin quasi all'orlo
    # quello che è traboccato dal labbro e si è freddato, giù fino a terra
    cola = np.interp(y, [0.0, 0.25, 0.8, 1.4, 1.65], [0.42, 0.20, 0.13, 0.19, 0.24]) + 0.05 * np.sin(y * 7); k.piu(np.maximum(np.hypot(x - 0.05 * np.sin(y * 4), np.maximum(np.abs(d - 0.03) - 0.02, 0) * 1.7) - cola, np.maximum(y - 1.70, -z)), 0.05, 1)
    k.piu(np.maximum(ellissoide(p, (0.04, 0.0, 1.10), (0.62, 0.11, 0.46)) + 0.05 * (rumore(p, 3.0, 73) - 0.5), r - 1.60), 0.08, 1)
    # la gabbia dei fabbri: un cerchio, e tre artigli di ferro che salgono da terra e si aggrappano all'orlo
    k.piu(np.maximum(np.abs(d - 0.03) - 0.040, np.abs(y - 1.20) - 0.10) - 0.012, 0.012, 2)
    for i in range(3):
        g = np.radians(60 + 120 * i); s, c = np.sin(g), np.cos(g); u, w = x * s + z * c, x * c - z * s; q = np.stack([w, y, u], 1); cima = float(_orlo_uovo(np.array([(g + np.pi) % (2 * np.pi) - np.pi]))[0])
        k.piu(catena(q, *curva([(0, 0.05, 1.47), (0, 0.34, 1.30), (0, 0.80, 1.40), (0, 1.25, 1.46), (0, 1.62, 1.38), (0, cima + 0.12, 1.08), (0, cima - 0.02, 0.86)], [0.125, 0.105, 0.120, 0.125, 0.105, 0.075, 0.018], 6), 0.02, (1.0, 1.0, 1.0)), 0.03, 2)
        k.piu(np.maximum(ellissoide(q, (0, 0.02, 1.44), (0.19, 0.15, 0.17)), -y - 0.03), 0.06, 2); k.piu(ellissoide(q, (0, 1.20, 1.50), (0.16, 0.085, 0.085)), 0.02, 2)
    return k.fine()


def crogiolo():
    """Il crogiolo è il guscio di un uovo di drago, l'unica cosa che non si fonde: rotto in alto, stretto da un cerchio e da tre artigli di ferro, colmo di metallo. Raggio 1,6 metri."""
    def caldo(p):
        r = np.hypot(p[:, 0], p[:, 2]); dentro = (r < 1.16) & (p[:, 1] > 1.40); return np.where(dentro, 0.95 - 0.18 * (r / 1.2) ** 3, 0.22 + 0.42 * np.clip(p[:, 1] / 1.6, 0, 1))
    return unisci(_scaldata(scolpisci(_crogiolo, (-1.72, -0.04, -1.72), (1.72, 2.62, 1.72), 0.042, 7400, _uv_canna(1, 1.2)), caldo), carboni((0.0, -0.03, 0.0), 1.06, 0.30, 42, (0.115, 0.185), 9, 0.032, 2400))


# ------------------------------------------------------------------ i mantici: attaccati ai polmoni, si gonfiano col suo respiro
def _zampa_peso(p):
    """La zampa di ferro che preme sul mantice: il palmo in mezzo al piatto, cinque dita che si aggrappano all'orlo."""
    x, y, z = p.T; k = Corpo(len(p)); k.piu(ellissoide(p, (0, 3.18, 0), (0.46, 0.25, 0.46)), 0.0, 2); k.piu(np.maximum(np.hypot(x, z) - 0.20, np.abs(y - 3.46) - 0.15) - 0.02, 0.10, 2); k.piu(anello(p, V(0, 3.74, 0), 2, 0.15, 0.050), 0.02, 2)
    for i in range(5):
        g = np.radians(36 + 72 * i); s, c = np.sin(g), np.cos(g); q = np.stack([x * c - z * s, y, x * s + z * c], 1)
        k.piu(catena(q, *curva([(0, 3.16, 0.28), (0, 3.34, 0.70), (0, 3.26, 1.12), (0, 3.02, 1.46), (0, 2.74, 1.44)], [0.17, 0.135, 0.125, 0.105, 0.016], 6), 0.02), 0.09, 2)
        k.piu(ellissoide(q, (0, 3.42, 0.74), (0.12, 0.09, 0.13)), 0.05, 2); k.piu(ellissoide(q, (0, 3.30, 1.14), (0.11, 0.085, 0.12)), 0.05, 2)
    return k.fine()


GUIDE = (0, 120, 240)               # gli angoli dei tre femori che fanno da guida (0 = +z)


def mantice():
    """La parte che si muove: sette pieghe di cuoio fra i cerchi, il piatto di tavole e la zampa di ferro che lo preme. Il materiale (`gonfia`) lo abbassa e lo alza col respiro."""
    r = Rete(); g = np.linspace(0, 2 * np.pi, 33); y0, y1, n = 0.62, 2.86, 7; h = (y1 - y0) / n; righe, luce, sp = [], [], []
    for i in range(n + 1):
        q = y0 + i * h; largo_ = 1.36 + 0.05 * np.sin(i * 2.1)
        if i:
            righe.append((q - h * 0.5, largo_ - 0.235, 0.30, 0.05)); righe.append((q - h * 0.16, largo_ - 0.035, 0.85, 0.35))
        righe.append((q, largo_, 1.0, 0.85))
        if i < n:
            righe.append((q + h * 0.16, largo_ - 0.035, 0.85, 0.35))
    P = np.stack([np.stack([(R + 0.022 * np.sin(g * 12 + i)) * np.sin(g), np.full(33, y), (R + 0.022 * np.sin(g * 12 + i)) * np.cos(g)], 1) for i, (y, R, _, _) in enumerate(righe)])
    r.griglia(P, np.array([[q[2]] for q in righe]), np.array([[q[3]] for q in righe]), 0, np.stack([np.stack([g * 1.3, np.full(33, q[0])], 1) for q in righe]), chiusa=True, guarda=P * V(1, 0, 1))
    a = np.linspace(0, 2 * np.pi, 25)
    for i in range(1, n):                                                              # i cerchi di ferro, sul dorso delle pieghe
        R = 1.385 + 0.05 * np.sin(i * 2.1); r.tubo(np.stack([R * np.sin(a), np.full(25, y0 + i * h), R * np.cos(a)], 1), 0.030, 5, tappi=False)
    # il piatto: tavole tenute da un cerchio
    for i in range(7):
        x = (i - 3) * 0.405; l = np.sqrt(max(1.42 ** 2 - (abs(x) + 0.10) ** 2, 0.05)); r.trave((x, 2.945, 0), (0.196, 0.085, l), None, 0.020, 3, asse=2, storta=0.008, seme=i)
    c = np.linspace(0, 2 * np.pi, 33); r.fascia(np.stack([1.475 * np.sin(-c), np.full(33, 2.945), 1.475 * np.cos(-c)], 1), 0.25, 0.05, 0.018)
    for i in range(16):
        q = 2 * np.pi * i / 16; r.chiodo((1.475 * np.sin(q), 2.945, 1.475 * np.cos(q)), 0.040, 0.032, 5, verso=(np.sin(q), 0, np.cos(q)))
    for q in GUIDE:                                                                    # gli occhielli che scorrono sui femori
        q = np.radians(q); o = np.linspace(0, 2 * np.pi, 11); r.tubo(np.stack([1.60 * np.sin(q) + 0.145 * np.sin(o), np.full(11, 2.945), 1.60 * np.cos(q) + 0.145 * np.cos(o)], 1), 0.040, 6, tappi=False)
    return unisci(r.forma(), scolpisci(_zampa_peso, (-1.62, 2.66, -1.62), (1.62, 3.98, 1.62), 0.046, 2300))


def _muso_rame(p):
    """Il bocchettone: un tubo di rame che esce dalla base, sale e finisce in un muso di drago con la bocca aperta, da cui esce il fiato."""
    x, y, z = p.T; k = Corpo(len(p)); q = specchia(p); ax = np.abs(x)
    canna, rr = curva([(0, 0.42, -1.20), (0, 0.46, -1.52), (0, 0.95, -1.62), (0, 2.0, -1.62), (0, 2.95, -1.64), (0, 3.42, -1.86), (0, 3.52, -2.10)], [0.19, 0.19, 0.18, 0.175, 0.18, 0.20, 0.22], 6); k.piu(catena(p, canna, rr, 0.0), 0.0, 3)
    for h in (1.05, 1.95, 2.85):
        k.piu(np.maximum(np.hypot(x, z + 1.625) - 0.245, np.abs(y - h) - 0.045) - 0.01, 0.01, 3)
    # la testa: mascella di sopra, naso, sopracciglia, mascella di sotto, corna corte
    k.piu(ellissoide(p, (0, 3.62, -2.18), (0.30, 0.25, 0.36)), 0.12, 3); k.piu(catena(p, *curva([(0, 3.72, -2.25), (0, 3.70, -2.62), (0, 3.62, -2.98)], [0.23, 0.18, 0.145], 5), 0.02, (1.25, 0.72, 1.0)), 0.08, 3); k.piu(ellissoide(q, (0.095, 3.74, -2.96), (0.075, 0.070, 0.090)), 0.05, 3)
    k.piu(catena(p, *curva([(0, 3.40, -2.20), (0, 3.26, -2.56), (0, 3.24, -2.86)], [0.17, 0.125, 0.085], 5), 0.02, (1.45, 0.62, 1.0)), 0.06, 3); k.piu(catena(q, *curva([(0.12, 3.86, -2.44), (0.24, 3.94, -2.18), (0.30, 4.06, -1.80), (0.26, 4.24, -1.46)], [0.055, 0.085, 0.060, 0.014], 5), 0.02), 0.04, 3)
    k.meno(catena(p, [V(0, 3.47, -2.02), V(0, 3.46, -2.45), V(0, 3.47, -3.10)], [0.075, 0.120, 0.16], 0.02, (1.35, 0.85, 1.0)), 0.03); k.piu(ellissoide(p, (0, 3.47, -2.20), (0.15, 0.105, 0.10)), 0.0, 1)
    for zz, h in ((-2.88, 0.13), (-2.70, 0.09), (-2.52, 0.08)):
        k.piu(capsula(q, V(0.13, 3.60, zz), V(0.125, 3.60 - h, zz + 0.01), 0.034, 0.010), 0.01, 3); k.piu(capsula(q, V(0.115, 3.30, zz + 0.05), V(0.115, 3.30 + h * 0.8, zz + 0.05), 0.032, 0.010), 0.01, 3)
    k.meno(ellissoide(q, (0.20, 3.80, -2.36), (0.055, 0.035, 0.060)), 0.01); return k.fine()


def _base_mantice(p):
    x, y, z = p.T; k = Corpo(len(p)); r = np.hypot(x, z); a = np.arctan2(x, z)
    k.piu(np.maximum(np.maximum(tondo(r, y - 0.36, 1.46, 0.24, 0.07), -(r - 1.18)), 0), 0.0, 2); k.piu(np.maximum(r - 1.30, np.abs(y - 0.42) - 0.10), 0.02, 2)
    k.piu(np.hypot(r - 1.47, y - 0.55) - 0.050, 0.02, 2); k.piu(np.hypot(r - 1.47, y - 0.17) - 0.045, 0.02, 2)
    for i in range(6):                                                                 # i piedi ad artiglio
        g = np.radians(30 + 60 * i); s, c = np.sin(g), np.cos(g); q = np.stack([x * c - z * s, y, x * s + z * c], 1); k.piu(catena(q, *curva([(0, 0.30, 1.36), (0, 0.20, 1.52), (0, 0.04, 1.62)], [0.13, 0.115, 0.045], 4), 0.02), 0.05, 2)
    for g in GUIDE:                                                                    # le guide: tre femori del drago in piedi
        g = np.radians(g); s, c = np.sin(g), np.cos(g); w = np.stack([(x - 1.60 * s) * c - (z - 1.60 * c) * s, y, (x - 1.60 * s) * s + (z - 1.60 * c) * c], 1)
        k.piu(catena(w, *curva([(0, 0.10, 0), (0, 0.45, 0), (0.0, 1.4, 0), (0.0, 2.6, 0), (0.0, 3.6, 0), (0, 4.05, 0)], [0.135, 0.095, 0.082, 0.082, 0.090, 0.110], 6), 0.02)); k.piu(ellissoide(specchia(w), (0.085, 4.12, 0), (0.105, 0.120, 0.105)), 0.05); k.piu(ellissoide(specchia(w), (0.075, 0.12, 0), (0.110, 0.130, 0.120)), 0.05)
        k.piu(np.maximum(np.abs(np.hypot(w[:, 0], w[:, 2]) - 0.110) - 0.030, np.abs(y - 3.86) - 0.075) - 0.008, 0.01, 2)
    k.piu(np.hypot(np.maximum(np.abs(r - 1.60) - 0.035, 0), np.maximum(np.abs(y - 3.86) - 0.055, 0)) - 0.016, 0.01, 2)           # il cerchio che le tiene insieme
    return k.fine()


def mantice_base():
    """La parte ferma del mantice: la cassa di ferro coi piedi ad artiglio, i tre femori che guidano il piatto, il bocchettone di rame."""
    return unisci(scolpisci(_base_mantice, (-1.80, -0.04, -1.80), (1.80, 4.32, 1.80), 0.050, 4300, _uv_canna(1, 0.5), minimo=0.02), scolpisci(_muso_rame, (-0.62, 0.16, -3.22), (0.62, 4.36, -1.02), 0.036, 3000))


POLMONE = (0.0, 4.75, 1.72, 3.30)   # l'apertura fra le scaglie: centro e mezze misure (gli stessi numeri in sale_forgia.gd, `gonfia`)


CINGHIE = (2.66, 3.92, 5.22, 6.48)


def _polmone(p):
    """Il polmone: due sacche che pendono da un bronco e spingono fra le costole, larghe in basso; fra l'una e l'altra un solco, su ognuna la fenditura dei lobi. Le cinghie di rame le strozzano."""
    x, y, z = p.T; cx, cy, a, b = POLMONE; k = Corpo(len(p)); z = z - piega(y); n1 = rumore(p, 1.5, 31); n2 = rumore(p, 4.2, 32)
    stretta = sum(np.exp(-((y - q) / 0.17) ** 2) for q in CINGHIE); s = np.sign(x)
    for lato in (-1, 1):
        yy = y + 0.10 * lato; largo_ = np.interp(yy, [1.35, 1.8, 2.7, 3.9, 5.2, 6.4, 7.3, 8.0], [0.08, 0.46, 0.80, 0.90, 0.84, 0.64, 0.38, 0.08]); fondo = np.interp(yy, [1.35, 1.8, 2.7, 3.9, 5.2, 6.4, 7.3, 8.0], [0.06, 0.42, 0.86, 1.06, 1.00, 0.76, 0.46, 0.08])
        c = lato * np.interp(yy, [1.5, 3.0, 5.5, 7.6], [0.86, 0.88, 0.80, 0.34]); u = (x - c) / largo_; w = z / (fondo * (1 - 0.30 * stretta))
        d = (np.hypot(u, w) - 1) * np.minimum(largo_, fondo) * 0.92 - 0.10 * (n1 - 0.5) - 0.055 * (n2 - 0.5)
        for q0, q1 in ((4.55, 0.62), (3.15, -0.50)):                                                   # le fenditure dei lobi, di sbieco
            f = np.abs(y - q0 - q1 * (np.abs(x) - 0.75) - 0.10 * np.sin(x * 4)) / 0.085; d = d + 0.13 * np.exp(-f ** 2)
        k.piu(d, 0.045, 3)
    e = np.hypot((x - cx) / a, (y - cy) / b); k.d = np.maximum(k.d, (e - 1.05) * 1.6); k.d = np.maximum(k.d, -z - 0.05)
    # il labbro della ferita, tutt'attorno
    k.piu(np.maximum(np.hypot((e - 1.04) * 1.75, (z - 0.10) * 0.95) - 0.155 - 0.045 * np.sin(np.arctan2(x, y - cy) * 17 + 2 * np.sin(y)) - 0.05 * (rumore(p, 1.7, 33) - 0.5), -z - 0.06), 0.05); return k.fine()


def _pelle_polmone(x, y):
    """Quanto sporge la sacca in un punto (misurata sulla formula): serve a stenderci sopra le cinghie."""
    z = np.linspace(-0.05, 1.9, 140); P = np.stack([np.repeat(np.asarray(x, float), 140), np.repeat(np.asarray(y, float), 140), np.tile(z, len(x))], 1); P[:, 2] += piega(P[:, 1]); d = _polmone(P)[0].reshape(len(x), 140); fuori = d > 0
    ult = np.array([z[np.where(~q)[0].max()] if (~q).any() else 0.0 for q in fuori]); return ult + piega(np.asarray(y, float))


def polmone():
    """Una campata dei Mantici: le scaglie si sono aperte e si vede il polmone, azzurro e viola, stretto da cinghie di rame; in alto il tubo che ne porta via il fiato."""
    cx, cy, a, b = POLMONE; r = Rete(); scaglie(r, senza=((cx, cy, a + 0.30, b + 0.16),)); carne(r); zoccolo(r, seme=12)
    for i, y in enumerate(CINGHIE):
        larga = a * np.sqrt(max(1 - ((y - cy) / b) ** 2, 0)) + 0.34; x = np.linspace(-larga, larga, 13); yy = y + 0.05 * np.sin(x * 1.3 + i * 2); z = _pelle_polmone(x, yy); z = np.maximum(z, 0.20 + piega(yy)); z[1:-1] = np.maximum(z[1:-1], (z[:-2] + z[2:]) / 2 - 0.02)
        z[[0, -1]] = 0.36 + piega(yy[[0, -1]]); r.fascia(np.stack([x, yy, z + 0.050], 1), 0.20, 0.05, 0.016, seme=20 + i)
        for q in (0, -1):
            r.chiodo((x[q] * 0.97, yy[q], z[q] + 0.052), 0.070, 0.050, 6)
        r.trave((x[6] + 0.20 * (-1) ** i, yy[6], z[6] + 0.075), (0.085, 0.135, 0.030), None, 0.014, 2)                             # la fibbia
    # la presa in cima e il collettore che corre da una costola all'altra
    z0 = 0.62 + float(piega(8.35)); xs = np.linspace(-META - 0.05, META + 0.05, 5); r.tubo(np.stack([xs, np.full(5, 8.35), np.full(5, z0)], 1), 0.165, 9, tappi=False)
    for x in (-1.75, -0.62, 0.62, 1.75):
        r.tubo([(x - 0.045, 8.35, z0), (x + 0.045, 8.35, z0)], 0.225, 9, spigolo=0.8)
    z1 = float(_pelle_polmone([0.0], [7.35])[0]); r.tubo(curva([(0, 8.35, z0), (0, 7.98, z0 + 0.06), (0, 7.62, z1 + 0.10), (0, 7.30, z1 - 0.12)], [0.15] * 4, 4)[0], np.linspace(0.150, 0.205, 13), 9, tappi=False); r.tubo([(0, 7.70, z1 + 0.09), (0, 7.61, z1 + 0.10)], 0.235, 9, spigolo=0.8)
    sacca = scolpisci(_polmone, (-2.15, 1.00, -0.10), (2.15, 8.55, 2.40), 0.060, 2700, minimo=0.02); return unisci(r.forma(), sacca)


# ------------------------------------------------------------------ sull'orlo del lago: parapetti, ponte, catena, leva
def _palo(p):
    """Un palo del parapetto: una zanna del drago infilata in una scarpa di ferro, che pende un poco verso la lava."""
    x, y, z = p.T; k = Corpo(len(p)); k.piu(catena(p, *curva([(0, -0.06, 0.17), (0, 0.35, 0.165), (0, 0.80, 0.115), (0, 1.12, 0.030), (0, 1.33, -0.105)], [0.112, 0.102, 0.083, 0.052, 0.009], 6), 0.0) + 0.010 * (rumore(p, 7.0, 81) - 0.5))
    f = tondo(x, z - 0.17, 0.150, 0.150, 0.055); k.piu(np.maximum(f, np.abs(y - 0.21) - 0.13), 0.008, 2); k.piu(np.hypot(np.maximum(np.abs(f) - 0.010, 0), y - 0.325) - 0.024, 0.008, 2); k.piu(np.maximum(tondo(x, z - 0.17, 0.215, 0.215, 0.05), np.abs(y - 0.10) - 0.035), 0.010, 2)
    k.piu(np.maximum(np.abs(np.hypot(x, z - 0.092) - 0.086) - 0.020, np.abs(y - 0.93) - 0.045) - 0.005, 0.006, 2); k.piu(anello(specchia(p), V(0.135, 0.915, 0.092), 2, 0.034, 0.015), 0.004, 2); return k.fine()


def palo():
    return scolpisci(_palo, (-0.26, -0.03, -0.16), (0.26, 1.38, 0.42), 0.0235, 640, _uv_canna(1, 0.10, (0.0, 0.15)))


def parapetto():
    """Un passo di parapetto, due metri e quaranta: il palo a sinistra, la catena lenta fino a quello dopo, un corrente; sull'orlo quattro scaglie ripiegate verso la lava. Il davanti (+z) guarda la sala.
    La prima materia è la scaglia, la terza il ferro, la quarta l'osso."""
    r = Rete(); x = np.linspace(-1.05, 1.05, 9); r.maglie(np.stack([x, 0.90 - 0.21 * (1 - (x / 1.05) ** 2), np.full(9, 0.092)], 1), 0.070, 0.025, 0.060, giri=8, lati=4, seme=5)
    r.tubo([(-1.22, 0.54, 0.155), (-0.5, 0.532, 0.160), (0.3, 0.546, 0.152), (1.22, 0.54, 0.155)], 0.030, 5, tappi=False); caso = np.random.default_rng(6); tegole = []
    for i in range(4):
        e = caso.uniform(-0.03, 0.03, 3); q = avvolgi(_scudo(1.0, 0.345, 0.42, 0.045, 0, 0.040, i, False, False), [(0.47 + e[0], 0.0), (0.33, 0.085), (0.12, 0.120 + e[1] * 0.4), (-0.05, 0.075), (-0.14, -0.10), (-0.165 + e[2] * 0.5, -0.36 + e[0])])
        tegole.append(muovi(q, giro(2, 3.2) @ giro(1, float(e[1]) * 90), (-0.9 + 0.6 * i, 0.012, 0.0)))
    return unisci(muovi(materia_(palo(), 0, 3), sposta=(-1.2, 0.03, 0.0)), r.forma(), *tegole)


def _sponda(p):
    x, y, z = p.T; k = Corpo(len(p)); caso = np.random.default_rng(43); d = scatola(p, (0, -0.345, 0.02), (1.215, 0.375, 0.29), 0.022) + 0.030 * (rumore(p, 1.6, 44) - 0.5)
    for i, (c, q, h) in enumerate(((-1.02, 0.15, 0.03), (-0.50, 0.10, 0.02), (-0.16, 0.17, 0.0), (0.44, 0.12, 0.03), (0.92, 0.19, 0.01), (-0.75, 0.16, -0.68), (0.20, 0.20, -0.70), (1.05, 0.13, -0.66))):
        d = _sbrecco(d, p, [((c, h, -0.27), q)], 50 + i, (c, 0.6), 0.55 if h > -0.3 else -0.55)
    k.piu(d)
    for c, l, r, m in ((-1.00, 0.62, 0.090, 0), (-0.62, 0.30, 0.070, 0), (-0.30, 0.86, 0.105, 1), (0.10, 0.42, 0.075, 0), (0.55, 0.70, 0.095, 0), (0.86, 0.36, 0.070, 1)):      # quello che cola dal ponte quando esce dalla lava, gelato a mezz'aria
        zz = -0.20 + caso.uniform(-0.03, 0.05); k.piu(catena(p, *curva([(c, -0.30, -0.27), (c + 0.02, -0.68, zz - 0.05), (c - 0.01, -0.72 - l * 0.55, zz), (c + 0.015, -0.72 - l * 0.85, zz), (c, -0.74 - l, zz)], [r * 0.7, r, r * 0.52, r * 0.62, 0.012], 5), 0.02), 0.06, m)
    return k.fine()


def sponda():
    """L'orlo del ponte: ossidiana scheggiata, con le colature gelate sotto. Lungo come un passo di parapetto; il fuori è -z, la faccia di sopra a filo del pavimento."""
    return scolpisci(_sponda, (-1.30, -1.75, -0.50), (1.30, 0.10, 0.40), 0.034, 1500)


def _scudo_occhio(p):
    x, y, z = p.T; az = np.abs(z); k = Corpo(len(p)); w = np.abs(x) / 0.58; bordo = np.maximum(np.maximum(np.abs(x) - 0.58, (0.12 + 0.68 * w ** 1.9 - y) * 0.74), (y - 1.46 + 0.17 * w ** 2.4) * 0.95)
    k.piu(np.maximum(bordo, az - 0.045 - 0.040 * np.exp(-(x / 0.10) ** 2)) - 0.012 + 0.02 * (rumore(p, 4.0, 87) - 0.5)); k.piu(np.hypot(np.maximum(np.abs(bordo + 0.045) - 0.030, 0), np.maximum(az - 0.070, 0)) - 0.014, 0.02)
    _palpebra(k, x, y - 0.86, az - 0.055, 0.37, 0.21, 0.13, 0.46)
    k.piu(catena(specchia(p) * V(1, 1, 0) + np.stack([0 * x, 0 * x, az], 1), *curva([(0.06, 1.09, 0.13), (0.24, 1.17, 0.13), (0.46, 1.25, 0.09)], [0.040, 0.062, 0.020], 5), 0.02), 0.04)
    k.piu(anello(specchia(p), V(0.36, 1.42, 0.0), 0, 0.075, 0.026), 0.01, 2); return k.fine()


def sbarra():
    """La catena che chiude il ponte finché sta sotto: due zanne, due giri di catena, e in mezzo una scaglia con un occhio chiuso. Larga sei metri, uguale dalle due parti."""
    r = Rete(); u = np.linspace(-1, 1, 15)
    for y0, giu, l, s in ((0.93, 0.16, 2.62, 3), (0.50, 0.20, 2.66, 4)):
        for lato in (-1, 1):
            a = np.linspace(0, 1, 8); r.maglie(np.stack([lato * (l - (l - 0.50) * a), y0 + (0.46 if y0 > 0.6 else 0.05) * a ** 2 - giu * np.sin(np.pi * a), np.zeros(8)], 1), 0.090, 0.033, 0.075, giri=9, lati=5, seme=s + lato)
    pali = [muovi(materia_(palo(), 0, 3), np.diag([1.25, 1.12, 1.25]), (x, 0.0, -0.20)) for x in (-2.78, 2.78)]
    return unisci(r.forma(), scolpisci(_scudo_occhio, (-0.68, 0.02, -0.34), (0.68, 1.60, 0.34), 0.026, 3400), *pali)


def _leva_base(p):
    x, y, z = p.T; q = specchia(p); ax = q[:, 0]; k = Corpo(len(p)); r = np.hypot(y - 1.0, z); a = np.arctan2(z, y - 1.0)
    k.piu(scatola(p, (0, 0.09, 0), (0.46, 0.11, 0.42), 0.035) + 0.012 * (rumore(p, 3.0, 91) - 0.5), 0.0, 2); k.piu(scatola(p, (0, 0.27, 0), (0.33, 0.09, 0.33), 0.03), 0.01, 2)
    # due ganasce di ferro, larghe in piedi e tonde in cima come mandibole; i denti del settore sono denti veri
    g = np.minimum(np.maximum(r - 0.47, -(y - 0.84)), np.maximum(np.abs(z) - np.interp(y, [0.3, 0.6, 0.95], [0.32, 0.20, 0.30]), np.abs(y - 0.62) - 0.40)); k.piu(np.maximum(g, np.abs(ax - 0.175) - 0.040) - 0.010, 0.012, 2)
    k.piu(np.hypot(np.maximum(np.abs(np.where(np.abs(a) < 1.9, r - 0.435, 9.0)) - 0.02, 0), np.maximum(np.abs(ax - 0.215) - 0.018, 0)) - 0.014, 0.01, 2)
    for i in range(7):
        g = np.radians(-66 + 22 * i); s, c = np.sin(g), np.cos(g); k.piu(catena(q, *curva([(0.175, 1.0 + 0.43 * c, 0.43 * s), (0.178, 1.0 + 0.54 * c, 0.54 * s + 0.012), (0.172, 1.0 + 0.64 * c, 0.64 * s - 0.01)], [0.056, 0.044, 0.006], 4), 0.01), 0.006, 3)
    k.piu(np.maximum(r - 0.095, ax - 0.30) - 0.008, 0.01, 2); k.piu(np.maximum(r - 0.050, ax - 0.36) - 0.006, 0.004, 2)
    k.piu(np.maximum(np.maximum(r - 0.36, ax - 0.10), 0.32 - y), 0.0, 1); return k.fine()


def leva_base():
    """Il piede della leva: due ganasce di ferro coi denti di drago, e fra l'una e l'altra la brace."""
    return scolpisci(_leva_base, (-0.52, -0.03, -0.72), (0.52, 1.72, 0.72), 0.027, 3400, _uv_canna(1, 0.3))


def _leva_asta(p):
    x, y, z = p.T; k = Corpo(len(p)); k.piu(np.maximum(np.hypot(x, z) - 0.085, np.abs(y - 0.18) - 0.22), 0.0, 2); k.piu(catena(p, *curva([(0, 0.30, 0), (0.012, 0.62, 0.02), (-0.008, 0.98, 0.012), (0, 1.26, 0)], [0.072, 0.052, 0.052, 0.074], 6), 0.02) + 0.008 * (rumore(p, 7.0, 95) - 0.5))
    k.piu(ellissoide(specchia(p), (0.042, 1.29, 0), (0.068, 0.070, 0.072)), 0.03)
    for h in (0.42, 1.14):
        k.piu(np.maximum(np.abs(np.hypot(x, z) - 0.066) - 0.022, np.abs(y - h) - 0.040) - 0.004, 0.006, 2)
    k.piu(ellissoide(p, (0, 1.37, 0), (0.095, 0.050, 0.095)), 0.02, 2); k.piu(np.linalg.norm(p - V(0, 1.545, 0), axis=1) - 0.135, 0.0, 1)
    for i in range(4):                                                                    # l'artiglio che stringe la brace
        g = np.radians(45 + 90 * i); s, c = np.sin(g), np.cos(g); q = np.stack([x * c - z * s, y, x * s + z * c], 1); k.piu(catena(q, *curva([(0, 1.37, 0.06), (0, 1.43, 0.150), (0, 1.57, 0.178), (0, 1.70, 0.105), (0, 1.745, 0.035)], [0.034, 0.036, 0.031, 0.022, 0.005], 5), 0.01), 0.012, 2)
    return k.fine()


def leva_asta():
    """L'asta: un osso lungo, con in cima un artiglio che stringe una brace. Il perno è l'origine."""
    return scolpisci(_leva_asta, (-0.24, -0.08, -0.24), (0.24, 1.80, 0.24), 0.0205, 1900, _uv_canna(1, 0.06))


# ------------------------------------------------------------------ i pericoli: i magli appesi, gli sfiati
def _maglio(p):
    """Il maglio delle Catene: un blocco di ferro che pesa come un carro, appeso a un tratto di spina; quattro dita lo stringono. L'origine è in mezzo al blocco."""
    x, y, z = p.T; k = Corpo(len(p)); w = np.interp(y, [-1.12, -0.80, 0.55, 1.10], [0.80, 0.90, 0.80, 0.58]); d = np.maximum(tondo(x, z, w, w, 0.13), np.abs(y) - 1.08) * 0.92 + 0.030 * (rumore(p, 2.2, 171) - 0.5)
    k.piu(d, 0.0, 2); u = np.where(np.abs(x) > np.abs(z), z, x); fuori = np.maximum(np.abs(x), np.abs(z)) - w                                            # su ogni faccia, incisa, una scaglia
    c = np.abs(u) / 0.46; orlo = np.maximum((np.abs(u) - 0.46) * 0.9, np.maximum((-0.46 + 0.52 * c ** 1.9 - y) * 0.72, y - 0.24 + 0.10 * c ** 2)); k.meno(np.maximum(np.abs(np.abs(orlo + 0.055) - 0.055) - 0.017, np.abs(fuori) - 0.045), 0.015); k.meno(np.maximum(np.maximum(np.abs(u) - 0.020, np.abs(y + 0.10) - 0.20), np.abs(fuori) - 0.045), 0.015)
    for y0, h in ((-0.76, 0.105), (0.42, 0.095)):
        q = np.interp(y0, [-1.12, -0.80, 0.55, 1.10], [0.80, 0.90, 0.80, 0.58]); k.piu(np.maximum(tondo(x, z, q + 0.055, q + 0.055, 0.15), np.abs(y - y0) - h) - 0.008, 0.012, 2)
    k.piu(np.maximum(tondo(x, z, 0.70, 0.70, 0.16), np.abs(y + 1.10) - 0.035), 0.0, 1)                                                                       # la faccia che batte, ancora calda
    for i in range(4):
        g = np.radians(90 * i); s, c = np.sin(g), np.cos(g); q = np.stack([x * c - z * s, y, x * s + z * c], 1)
        k.piu(catena(q, *curva([(0, 1.44, 0.10), (0, 1.50, 0.52), (0, 1.16, 0.84), (0, 0.72, 0.93), (0, 0.18, 0.99), (0, -0.30, 0.93)], [0.22, 0.17, 0.155, 0.150, 0.110, 0.012], 7), 0.02, (1.0, 1.0, 1.0)), 0.05, 2)
        k.piu(ellissoide(q, (0, 1.42, 0.66), (0.17, 0.12, 0.17)), 0.05, 2); k.piu(ellissoide(q, (0, 0.78, 0.98), (0.155, 0.13, 0.11)), 0.05, 2)
    k.piu(np.maximum(np.hypot(x, z) - 0.30, np.abs(y - 1.50) - 0.20) - 0.02, 0.06, 2)
    for i in range(5):                                                                                                                                          # l'asta: un tratto di coda
        k.piu(_corpo_vertebra(p, 1.98 + i * 0.735, np.radians(40 + i * 52), 0.43, 173 + i, False), 0.01, 3)
        k.piu(catena(p @ giro(1, 40 + i * 52), *curva([(0, 2.0 + i * 0.735, 0.24), (0, 2.02 + i * 0.735, 0.46), (0, 1.90 + i * 0.735, 0.62)], [0.095, 0.060, 0.010], 4), 0.01), 0.04, 3)
    return k.fine()


def maglio():
    r = Rete()
    for y0, h in ((-0.76, 0.98), (0.42, 0.88)):
        for i in range(4):
            g = np.pi / 2 * i; s, c = np.sin(g), np.cos(g)
            for u in (-0.62, -0.31, 0.0, 0.31, 0.62) if y0 < 0 else (-0.50, 0.50):
                r.chiodo((u * c + h * s, y0, -u * s + h * c), 0.052, 0.045, 6, verso=(s, 0, c))
    # la faccia che batte è ancora rossa in mezzo, dove ha toccato il ferro; verso l'orlo è già grigia
    return unisci(_scaldata(scolpisci(_maglio, (-1.22, -1.24, -1.22), (1.22, 5.20, 1.22), 0.046, 6400, _uv_canna(1, 0.30)), lambda p: 0.78 - 0.62 * np.clip(np.hypot(p[:, 0] - 0.10, p[:, 2] + 0.06) / 0.74, 0, 1) ** 1.6 + 0.10 * (rumore(p, 5.0, 175) - 0.5)), r.forma())


def battuta():
    """Dove batte il maglio: un'incudine larga tre metri a filo di terra, otto lamiere attorno a un disco che i colpi hanno infossato."""
    r = Rete(); caso = np.random.default_rng(29); g = np.linspace(0, 2 * np.pi, 25); q = np.array([0.02, 0.30, 0.62, 0.86, 0.95]); h = np.array([0.014, 0.016, 0.022, 0.050, 0.055])
    onda = 0.004 * np.sin(5 * g)[None] * np.array([0, 1, 1, 0.5, 0])[:, None]; P = np.stack([q[:, None] * np.sin(g), h[:, None] + onda, q[:, None] * np.cos(g)], 2); r.griglia(P, np.array([[0.8], [0.75], [0.8], [1.0], [1.0]]), np.array([[0.5], [0.35], [0.2], [0.9], [0.95]]), 2, P[..., [0, 2]], chiusa=True, guarda=V(0, 1, 0))
    L = np.stack([P[-1], P[-1] * V(1.012, 0, 1.012) + V(0, 0.003, 0)]); r.griglia(L, 0.6, 0.4, 2, L[..., [0, 2]], chiusa=True, guarda=np.stack([P[-1] * V(1, 0, 1)] * 2))
    for i in range(8):
        a = 2 * np.pi * (i + 0.5 * caso.uniform(-0.1, 0.1)) / 8; u = np.linspace(a + 0.022, a + 2 * np.pi / 8 - 0.022, 4); r1 = 1.50 + caso.uniform(-0.10, 0.04); y = 0.040 + caso.uniform(-0.010, 0.012)
        r.piastra(np.concatenate([np.stack([0.985 * np.sin(u), 0.985 * np.cos(u)], 1), np.stack([r1 * np.sin(u[::-1]), r1 * np.cos(u[::-1])], 1)]), y, 0.06, 0.016, pende=caso.uniform(-0.012, 0.012, 2), minimo=0.014)
        for w in (a + 0.13, a + 2 * np.pi / 8 - 0.13):
            r.chiodo((1.34 * np.sin(w), y - 0.003, 1.34 * np.cos(w)), 0.050, 0.024, 6, verso=(0, 1, 0))
    for i in range(7):                                                                 # le schegge saltate
        a, d = caso.uniform(0, 6.28), caso.uniform(1.05, 1.62); r.trave((d * np.sin(a), 0.075, d * np.cos(a)), caso.uniform((0.02, 0.012, 0.03), (0.06, 0.025, 0.09)), giro(1, caso.uniform(0, 180)) @ giro(2, caso.uniform(-14, 14)), 0.006, 2)
    return r.forma()


def narice():
    """Lo sfiato: un lembo di pelle del drago a filo di terra, con le squame tutte per un verso, e in mezzo una narice che scotta. Raggio 1,65, alta dieci centimetri."""
    r = Rete(); g = np.linspace(0, 2 * np.pi, 37); punta = lambda w: np.abs(np.cos(w)) ** 3
    giro_ = lambda a, b, h: np.stack([a * np.cos(g), np.broadcast_to(h, g.shape), b * np.sin(g) * (1 - 0.45 * punta(g)) + 0.10 * np.cos(2 * g)], 1)
    P = np.stack([giro_(0.01, 0.01, 0.010), giro_(0.40, 0.09, 0.010), giro_(0.78, 0.21, 0.012), giro_(0.86, 0.28, 0.040)]); r.griglia(P, np.array([[1.0], [1.0], [0.8], [0.4]]), 0.2, 1, P[..., [0, 2]], chiusa=True, guarda=V(0, 1, 0))
    P = np.stack([giro_(0.85, 0.27, 0.036), giro_(0.92, 0.34, 0.092), giro_(1.02, 0.44, 0.104), giro_(1.18, 0.60, 0.050)]); r.griglia(P, np.array([[0.35], [0.9], [1.0], [0.6]]), np.array([[0.3], [0.8], [0.9], [0.2]]), 0, None, chiusa=True, guarda=V(0, 1, 0)); squame = []; caso = np.random.default_rng(31)
    for j in range(-6, 7):                                                              # le file: ognuna copre i piedi di quella dopo
        for i in range(-4, 5):
            x, z = (i + 0.5 * (j % 2)) * 0.40 + caso.uniform(-0.03, 0.03), j * 0.27 + caso.uniform(-0.03, 0.03); e = np.hypot(x / 1.60, z / 1.45)
            if e > 0.97 + caso.uniform(-0.10, 0.03) or np.hypot(x / 1.10, (z + 0.06) / 0.50) < 1:
                continue
            R = giro(1, 8 * np.sin(x * 2.0) + caso.uniform(-6, 6)) @ giro(0, -90 - 6.5)       # la punta verso il fondo, la radice un poco più bassa: si accavallano
            squame.append(muovi(_scudo(0.60 * caso.uniform(0.92, 1.08), 0.235, 0.55, 0.03, 0, 0.020, i + 10 * j + 70, False, False), R, V(x, 0.046 - 0.018 * e + caso.uniform(-0.004, 0.004), z)))
    return unisci(r.forma(), *squame)


# ------------------------------------------------------------------ il tesoro, i bracieri del ritorno
def _scrigno(p):
    """Una zampa del drago, impietrita, che non ha mai mollato la presa: stringe un'arca di ferro. Terza materia il ferro, quarta l'oro."""
    x, y, z = p.T; k = Corpo(len(p)); n1 = rumore(p, 1.6, 181)
    k.piu(ellissoide(p, (0, 0.10, 0.02), (1.28, 0.26, 0.96)) - 0.06 * (n1 - 0.5)); k.piu(catena(p, *curva([(0.10, 0.16, -0.55), (0.14, 0.22, -0.95), (0.05, 0.08, -1.30)], [0.42, 0.34, 0.24], 5), 0.04), 0.20)        # il palmo, il polso che esce da terra
    for a0, b0, c0, u0, v0, w0 in (((0.38, 0.16, 0.50), (0.45, 0.25, 0.98), (0.45, 0.43, 0.99), (0.45, 0.74, 0.93), (0.43, 1.00, 0.80), (0.41, 1.12, 0.675)), ((-0.38, 0.16, 0.50), (-0.45, 0.25, 0.98), (-0.45, 0.43, 0.99), (-0.45, 0.74, 0.93), (-0.43, 1.00, 0.80), (-0.41, 1.12, 0.675)),
            ((0.80, 0.16, 0.20), (1.20, 0.24, 0.40), (1.24, 0.42, 0.40), (1.21, 0.74, 0.36), (1.10, 1.00, 0.31), (0.995, 1.11, 0.27)), ((-0.80, 0.16, 0.20), (-1.20, 0.24, 0.40), (-1.24, 0.42, 0.40), (-1.21, 0.74, 0.36), (-1.10, 1.00, 0.31), (-0.995, 1.11, 0.27)),
            ((-0.45, 0.16, -0.45), (-0.62, 0.25, -0.96), (-0.62, 0.43, -0.97), (-0.61, 0.74, -0.91), (-0.58, 0.98, -0.80), (-0.55, 1.08, -0.68))):
        k.piu(catena(p, *curva([a0, b0, c0], [0.225, 0.190, 0.165], 7), 0.03) - 0.022 * np.abs(np.sin((y * 1.2 + np.hypot(x, z)) * 13)), 0.10); k.piu(ellissoide(p, b0, (0.215, 0.20, 0.215)), 0.06); k.piu(ellissoide(p, tuple(V(*c0) + V(0, 0.03, 0)), (0.180, 0.115, 0.180)), 0.05)
        k.piu(catena(p, *curva([c0, u0, v0, w0], [0.128, 0.112, 0.070, 0.010], 7), 0.02), 0.012, 3)
    # l'arca: vuota dentro
    fuori = scatola(p, (0, 0.74, 0), (0.94, 0.46, 0.60), 0.035); dentro = scatola(p, (0, 1.00, 0), (0.86, 0.52, 0.52), 0.02); k.piu(np.maximum(fuori, -dentro), 0.0, 2)
    for y0 in (0.40, 1.13):
        k.piu(np.maximum(np.maximum(scatola(p, (0, 0.74, 0), (0.965, 0.60, 0.625), 0.03), np.abs(y - y0) - 0.055), -dentro) - 0.004, 0.006, 3)
    for x0 in (-0.60, 0.60):
        k.piu(np.maximum(np.maximum(scatola(p, (0, 0.74, 0), (0.975, 0.47, 0.635), 0.03), np.abs(x - x0) - 0.060), -dentro) - 0.004, 0.006, 3)
    _palpebra(k, x, y - 0.80, z - 0.600, 0.21, 0.135, 0.10, 0.34)                                                                                        # la serratura è un occhio chiuso
    k.piu(np.hypot(np.hypot(x / 0.27, (y - 0.80) / 0.20) - 1, (z - 0.625) / 0.23) * 0.21 - 0.030, 0.008, 3); k.d = np.maximum(k.d, -0.05 - y); return k.fine()


def scrigno():
    return scolpisci(_scrigno, (-1.56, -0.07, -1.62), (1.56, 1.28, 1.30), 0.038, 7600, _uv_canna(1, 0.4), minimo=0.02)


def coperchio():
    """Il coperchio: una volta di ferro con le fasce d'oro e, sull'orlo, i denti che mordono l'arca. Il cardine è l'origine; chiuso va da z = 0 a z = 1,24."""
    r = Rete(); a = np.linspace(0, np.pi, 15); arco = lambda b, h, su=0.05: np.stack([0.60 - b * np.cos(a), su + h * np.sin(a) ** 0.85], 1); x = np.linspace(-0.95, 0.95, 7)
    for b, h, dentro in ((0.625, 0.40, 1), (0.555, 0.335, -1)):
        q = arco(b, h); P = np.stack([np.broadcast_to(x, (15, 7)), np.broadcast_to(q[:, 1:], (15, 7)) + (0.006 * np.sin(x * 5 + a[:, None] * 4) if dentro > 0 else 0), np.broadcast_to(q[:, :1], (15, 7))], 2)
        r.griglia(P, 1.0 if dentro > 0 else 0.5, np.where(np.abs(x) > 0.9, 0.9, 0.15)[None] * np.ones((15, 1)), 2, P[..., [0, 1]], guarda=(P - V(0, 0, 0.6)) * V(0, 1, 1) * dentro)
    for s in (-1, 1):                                                                  # le due testate
        q = arco(0.625, 0.40); P = np.stack([np.stack([np.full(15, 0.95 * s), 0.05 + (q[:, 1] - 0.05) * k, 0.60 + (q[:, 0] - 0.60) * (0.35 + 0.65 * k if k < 1 else 1)], 1) for k in (0.0, 0.55, 1.0)]); r.griglia(P, np.array([[0.7], [0.85], [1.0]]), np.array([[0.1], [0.15], [0.9]]), 2, P[..., [2, 1]], guarda=V(s, 0, 0))
    for x0 in (-0.62, 0.0, 0.62):                                                      # le fasce, coi chiodi
        q = arco(0.655, 0.435); r.fascia(np.stack([np.full(15, x0), q[:, 1], q[:, 0]], 1)[::-1], 0.135, 0.05, 0.016, su=(1, 0, 0), m=3, seme=int(x0 * 10) + 9)
        for i in (3, 7, 11):
            v = V(0, np.sin(a[i]), -np.cos(a[i])); r.chiodo(V(x0, q[i, 1], q[i, 0]) + v * 0.002, 0.030, 0.024, 6, m=3, verso=v)
    for c, mezzo, asse in (((0, 0.045, 1.225), (0.99, 0.050, 0.035), 0), ((0, 0.045, -0.025), (0.99, 0.050, 0.035), 0), ((0.965, 0.045, 0.60), (0.032, 0.050, 0.60), 2), ((-0.965, 0.045, 0.60), (0.032, 0.050, 0.60), 2)):
        r.trave(c, mezzo, None, 0.012, 3, asse=asse)
    for i in range(9):                                                                 # i denti
        c = -0.84 + 0.21 * i; l = 0.19 if i in (1, 7) else (0.15 if i == 4 else 0.10); r.tubo([(c, 0.05, 1.268), (c, 0.02 - l * 0.4, 1.282), (c * 1.01, 0.02 - l, 1.268)], [0.040, 0.030, 0.004], 6, m=3, spigolo=0.6)
    for i, c in enumerate((-0.82, -0.42, -0.20, 0.20, 0.42, 0.82)):                    # la cresta
        l = 0.26 - 0.05 * (i % 2); r.tubo(curva([(c, 0.42, 0.62), (c, 0.45 + l * 0.6, 0.58), (c, 0.45 + l, 0.46)], [0.055, 0.040, 0.004], 3)[0], [0.058, 0.052, 0.042, 0.034, 0.022, 0.012, 0.004], 6, spigolo=0.6)
    return r.forma()


def _monete(r, dove, seme, raggi=(0.045, 0.062)):
    caso = np.random.default_rng(seme); a = np.linspace(0, 2 * np.pi, 9)
    for c, n in dove:
        q = _verso_z(np.asarray(n, float) + caso.uniform(-0.45, 0.45, 3) * V(1, 0.2, 1)); R = caso.uniform(*raggi); h = 0.012; anello_ = lambda s, z: np.stack([s * np.cos(a), s * np.sin(a), np.full(9, z)], 1) @ q.T + V(*c)
        r.griglia(np.stack([anello_(R, -h), anello_(R, h * 0.6), anello_(R * 0.86, h), anello_(R * 0.80, h * 0.55), anello_(0.0, h * 0.62)]), np.array([[0.5], [1.0], [1.0], [0.7], [0.9]]), np.array([[0.3], [1.0], [0.9], [0.1], [0.35]]), 3, chiusa=True, guarda=q[:, 2])


def oro():
    """Quello che c'è dentro l'arca: si vede solo quando il coperchio si alza."""
    r = Rete(); caso = np.random.default_rng(37); x = np.linspace(-0.85, 0.85, 12); z = np.linspace(-0.51, 0.51, 8); X, Z = np.meshgrid(x, z); alto = lambda a, b: 0.93 + 0.22 * np.clip(1 - (a / 0.95) ** 2 - (b / 0.62) ** 2, 0, 1) ** 0.7 + 0.025 * np.sin(a * 9 + 2) * np.cos(b * 11)
    r.griglia(np.stack([X, alto(X, Z), Z], 2), 0.55 + 0.45 * caso.random(X.shape), 0.25 + 0.5 * caso.random(X.shape), 3, guarda=V(0, 1, 0)); q = np.stack([caso.uniform(-0.80, 0.80, 64), caso.uniform(-0.47, 0.47, 64)], 1)
    _monete(r, [((a, alto(a, b) + 0.014, b), (a * 0.5, 1.0, b * 0.8)) for a, b in q], 38); coppa = [(0.0, 0.0), (0.10, 0.012), (0.045, 0.05), (0.03, 0.12), (0.10, 0.17), (0.125, 0.27), (0.110, 0.27), (0.085, 0.18), (0.0, 0.15)]; g = np.linspace(0, 2 * np.pi, 11); R = giro(2, 38) @ giro(1, 20)
    r.griglia(np.stack([np.stack([s * np.cos(g), np.full(11, h), s * np.sin(g)], 1) @ R.T + V(0.38, alto(0.38, 0.05) - 0.02, 0.05) for s, h in coppa]), np.array([[0.6], [0.8], [0.8], [0.9], [1.0], [1.0], [0.8], [0.4], [0.3]]), np.array([[0.2], [0.8], [0.4], [0.4], [0.5], [1.0], [0.6], [0.1], [0.1]]), 3, chiusa=True); return r.forma()


def monete():
    """Quelle cadute per terra, attorno."""
    r = Rete(); caso = np.random.default_rng(39); q = caso.normal(0, 0.20, (17, 2)); _monete(r, [((a, 0.014, b), (0, 1.8, 0)) for a, b in q[:13]] + [((a * 0.4, 0.040, b * 0.4), (0, 1.0, 0)) for a, b in q[13:]], 40); return r.forma()


def _braciere(p):
    """Il Braciere del Ritorno: un draghetto di bronzo avvolto a un osso regge la coppa, e si affaccia sopra l'orlo a scaldarsi il muso. Seconda materia i carboni, terza il ferro, quarta il bronzo."""
    x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z); k = Corpo(len(p)); k.piu(catena(p, *curva([(0, 0.10, 0), (0, 0.45, 0), (0, 0.95, 0), (0, 1.36, 0)], [0.19, 0.105, 0.100, 0.20], 6), 0.02) + 0.012 * (rumore(p, 6.0, 191) - 0.5))
    k.piu(np.maximum(tondo(r, y - 0.05, 0.54, 0.075, 0.03), -y - 0.03), 0.02, 2); k.piu(np.maximum(tondo(r, y - 0.17, 0.36, 0.06, 0.03), 0.1 - y), 0.02, 2)
    guscio = (np.hypot(r / 0.60, (y - 1.72) / 0.42) - 1) * 0.42; k.piu(np.maximum(np.maximum(np.abs(guscio + 0.03) - 0.030, y - 1.70), 1.26 - y), 0.02, 2); k.piu(np.hypot(r - 0.585, y - 1.695) - 0.036, 0.012, 2)
    s = np.linspace(0, 1, 40); g = 0.9 + s * 2 * np.pi * 1.62; R = np.interp(s, [0, 0.12, 0.42, 0.66, 0.80, 0.90, 1.0], [0.44, 0.40, 0.255, 0.30, 0.58, 0.715, 0.66]); h = np.interp(s, [0, 0.10, 0.45, 0.68, 0.82, 0.92, 1.0], [0.16, 0.19, 0.66, 1.05, 1.36, 1.72, 1.98]); corpo = [V(R[i] * np.sin(g[i]), h[i], R[i] * np.cos(g[i])) for i in range(40)]
    d = catena(p, corpo, list(np.interp(s, [0, 0.10, 0.35, 0.65, 0.85, 1.0], [0.012, 0.060, 0.115, 0.125, 0.098, 0.085])), 0.02); k.piu(d - 0.014 * np.abs(np.sin(a * 10 + y * 8)), 0.02, 3)
    for i in range(6, 39, 2):                                                          # la cresta lungo la schiena
        c = corpo[i]; v = V(c[0], 0, c[2]) / np.hypot(c[0], c[2]); e = V(*c) + (v * 0.7 + V(0, 0.7, 0)) * 0.085; k.piu(capsula(p, e, e + (v * 0.7 + V(0, 0.75, 0)) * 0.135, 0.038, 0.004), 0.015, 3)
    c = corpo[-1]; f = -V(c[0], 0, c[2]) / np.hypot(c[0], c[2]); f = f @ giro(1, 62).T; l = np.cross(V(0, 1, 0), f); w = (p - V(*c)); u = np.stack([w @ l, w[:, 1], w @ f], 1)          # la testa: di profilo, sopra la brace
    k.piu(ellissoide(u, (0, 0.05, 0.06), (0.125, 0.120, 0.165)), 0.05, 3); k.piu(catena(u, *curva([(0, 0.07, 0.14), (0, 0.045, 0.30), (0, 0.030, 0.42)], [0.095, 0.070, 0.058], 5), 0.02, (1.15, 0.80, 1)), 0.03, 3); k.piu(catena(u, *curva([(0, -0.03, 0.10), (0, -0.095, 0.24), (0, -0.115, 0.36)], [0.062, 0.042, 0.030], 4), 0.01, (1.2, 0.7, 1)), 0.02, 3); q = specchia(u)
    k.piu(catena(q, *curva([(0.05, 0.13, 0.04), (0.10, 0.24, -0.08), (0.11, 0.34, -0.26)], [0.038, 0.030, 0.004], 4), 0.01), 0.02, 3); k.piu(catena(q, *curva([(0.08, 0.02, -0.02), (0.17, 0.03, -0.12), (0.24, 0.07, -0.22)], [0.040, 0.028, 0.004], 4), 0.01), 0.02, 3)
    k.piu(ellissoide(q, (0.040, 0.075, 0.405), (0.026, 0.026, 0.032)), 0.015, 3); k.piu(ellissoide(q, (0.078, 0.125, 0.155), (0.048, 0.024, 0.062)), 0.012, 3); k.meno(ellissoide(q, (0.112, 0.085, 0.165), (0.030, 0.020, 0.040)), 0.01)
    for i, (gi, hi) in enumerate(((2.6, 0.46), (5.3, 1.02))):                            # le zampe, che stringono l'osso
        c0 = V(0.30 * np.sin(gi), hi + 0.10, 0.30 * np.cos(gi)); c1 = V(0.22 * np.sin(gi + 0.9), hi - 0.04, 0.22 * np.cos(gi + 0.9)); c2 = V(0.13 * np.sin(gi + 1.7), hi - 0.02, 0.13 * np.cos(gi + 1.7)); k.piu(catena(p, *curva([tuple(c0), tuple(c1), tuple(c2)], [0.070, 0.050, 0.044], 5), 0.01), 0.03, 3)
    return k.fine()


def braciere():
    """Il Braciere del Ritorno, coi carboni spenti."""
    return unisci(scolpisci(_braciere, (-0.98, -0.05, -0.98), (0.98, 2.42, 0.98), 0.0295, 6400, _uv_canna(1, 0.12), minimo=0.02), carboni((0, 1.53, 0), 0.52, 0.20, 34, (0.085, 0.135), 12, 0.026, 1500))


def braci():
    """I carboni del Braciere quando arde: gli stessi, un dito più grandi, perché coprano quelli spenti."""
    return carboni((0, 1.535, 0), 0.53, 0.21, 34, (0.090, 0.140), 12, 0.026, 1500)


# ------------------------------------------------------------------ gli arredi: contro i muri, dove i fabbri hanno lasciato le loro cose
def _scorie(p):
    x, y, z = p.T; caso = np.random.default_rng(51); k = Corpo(len(p)); k.piu(ellissoide(p, (0.0, -0.06, -0.02), (0.80, 0.24, 0.42)) - 0.05 * (rumore(p, 5.0, 52) - 0.5))
    for i in range(19):
        g = caso.uniform(-np.pi, np.pi); q = caso.uniform(0.05, 1) ** 0.6; s = caso.uniform(0.15, 0.31) * (1.15 - 0.35 * q); c = V(0.66 * q * np.sin(g), 0, 0.32 * q * np.cos(g) - 0.02); c[1] = 0.34 * (1 - q ** 1.5) + 0.05 + caso.uniform(0, 0.05)
        w = (p - c) @ (giro(1, caso.uniform(0, 360)) @ giro(0, caso.uniform(-52, 52)) @ giro(2, caso.uniform(-25, 25))); lastra_ = np.abs(w[:, 1] - 0.45 * (w[:, 0] ** 2 + w[:, 2] ** 2)) - s * caso.uniform(0.15, 0.30)      # una crosta un po' curva…
        for m in range(5):                                                               # …rotta a tagli dritti
            b = 2 * np.pi * (m + caso.uniform(-0.25, 0.25)) / 5; lastra_ = np.maximum(lastra_, w[:, 0] * np.cos(b) + w[:, 2] * np.sin(b) - s * caso.uniform(0.62, 1.0))
        k.piu(lastra_, 0.004)
    k.d = np.maximum(k.d, -0.04 - y); return k.fine()


def scorie():
    """Un mucchio di scorie: colate rotte, nere e vetrose, che dentro sono ancora rosse."""
    return scolpisci(_scorie, (-1.14, -0.06, -0.76), (1.14, 0.90, 0.72), 0.031, 3000, minimo=0.02)


def _carbone(p):
    x, y, z = p.T; k = Corpo(len(p)); d = ellissoide(p, (0.0, -0.02, -0.04), (0.88, 0.52, 0.52)); q = p * 6.4; i = np.floor(q); vicino, secondo = np.full(len(p), 9.0), np.full(len(p), 9.0)
    for a in range(-1, 2):                                                            # pezzi spigolosi: le celle di Voronoi, tagliate piane
        for b in range(-1, 2):
            for c in range(-1, 2):
                w = i + V(a, b, c); h = np.sin(w @ V(12.9898, 78.233, 37.719)) * 43758.5453; o = np.stack([h % 1.0, (h * 1.37) % 1.0, (h * 2.11) % 1.0], 1); e = np.abs(q - w - 0.15 - 0.7 * o).max(1) * 0.55 + np.linalg.norm(q - w - 0.15 - 0.7 * o, axis=1) * 0.45
                secondo = np.where(e < vicino, vicino, np.minimum(secondo, e)); vicino = np.minimum(vicino, e)
    k.piu(d - 0.105 * np.clip((secondo - vicino) * 1.6, 0, 0.6) + 0.02); k.d = np.maximum(k.d, -0.04 - y); return k.fine()


def carbone():
    """Il carbone, e la pala piantata dentro."""
    r = Rete(); g = giro(2, -16) @ giro(0, -14); o = V(0.22, 0.28, 0.02); r.tubo([o + g @ V(0, h, 0) for h in (0.10, 0.6, 1.12)], [0.024, 0.021, 0.024], 6, m=3); r.tubo([o + g @ V(-0.09, 1.13, 0), o + g @ V(0.09, 1.13, 0)], 0.022, 6, m=3)
    y = np.linspace(0, 1, 5); x = np.linspace(-1, 1, 5); X = x[None] * (0.155 - 0.05 * y[:, None] ** 3); P = np.stack([X, np.broadcast_to(0.12 - 0.42 * y[:, None], X.shape), 0.10 * (X / 0.155) ** 2], 2) @ g.T + o
    for s in (0, 0.014):
        r.griglia(P + g @ V(0, 0, s), 0.9, np.where(np.abs(x) > 0.9, 1.0, 0.2)[None] * np.ones((5, 1)), 2, guarda=g @ V(0, 0, 1 if s else -1))
    return unisci(scolpisci(_carbone, (-1.10, -0.06, -0.72), (1.10, 0.72, 0.68), 0.032, 2700, minimo=0.02), r.forma())


def lingotti():
    """Una catasta di lingotti su due traverse d'osso; quelli di sopra scottano ancora (B dice quanto)."""
    r = Rete(); caso = np.random.default_rng(57); caldi = []
    for x in (-0.42, 0.42):
        r.tubo([(x, 0.055, -0.40), (x + 0.02, 0.060, 0.0), (x, 0.055, 0.42)], [0.062, 0.046, 0.062], 6, m=3)
    def uno(c, g, m, caldo=0.0):
        q = Rete(); q.trave((0, 0, 0), (0.30, 0.062, 0.115), None, 0.012, m, asse=0, storta=0.004, seme=int(caso.integers(999))); p, n, col, f, u = q.forma(); p = p * np.stack([1 - 0.9 * p[:, 1], np.ones(len(p)), 1 - 2.2 * p[:, 1]], 1); w = muovi((p, n, col, f, u), giro(1, g), c)
        if m == 1:
            w[2][:, 2] = np.clip(caldo * (1.0 - 0.45 * (np.abs(p[:, 0]) / 0.30) ** 2) * (0.85 + 0.15 * w[2][:, 2]), 0, 1)
        caldi.append(w)
    for piano, (righe, colonne) in enumerate(((3, 2), (2, 2), (1, 2), (1, 1))):
        for i in range(righe):
            for j in range(colonne):
                x, z = (j - (colonne - 1) / 2) * 0.64 + caso.uniform(-0.03, 0.03), (i - (righe - 1) / 2) * 0.27 + caso.uniform(-0.012, 0.012); h = 0.165 + piano * 0.127; m = 1 if piano >= 2 else 2
                uno((x, h, z), caso.uniform(-5, 5) + (26 if piano == 3 else 0), m, 0.72 if piano == 3 else 0.50)
    uno((0.62, 0.075, 0.44), 63, 2); return unisci(r.forma(), *caldi)


def rastrelliera():
    """La rastrelliera: due costole piantate nel muro, una sbarra, e quello che ci hanno lasciato appeso: tenaglie, mazze, una lama mai finita. Sporge meno di trentacinque centimetri."""
    r = Rete()
    for s in (-1, 1):
        r.tubo(*curva([(0.92 * s, 0.0, 0.18), (0.95 * s, 0.6, 0.12), (0.93 * s, 1.35, 0.10), (0.86 * s, 1.95, 0.18), (0.76 * s, 2.28, 0.30)], [0.085, 0.060, 0.055, 0.045, 0.008], 4), 7, m=3); r.tubo([(0.94 * s, 1.60, 0.155), (0.94 * s, 1.72, 0.165)], 0.085, 8, spigolo=0.8); r.tubo([(0.95 * s, 0.78, 0.115), (0.95 * s, 0.86, 0.115)], 0.082, 8, spigolo=0.8)
    r.tubo([(-1.06, 1.66, 0.215), (0, 1.63, 0.225), (1.06, 1.66, 0.215)], 0.030, 6); r.tubo([(-1.0, 0.82, 0.175), (1.0, 0.82, 0.175)], 0.026, 6)
    for x, l, a in ((-0.70, 1.00, 0.05), (-0.42, 0.86, 0.07), (0.72, 1.06, 0.05)):     # le tenaglie, a cavallo della sbarra
        for s in (-1, 1):
            r.tubo(curva([(x + s * 0.055, 1.70, 0.255), (x + s * (0.05 + a), 1.70 - l * 0.45, 0.262), (x + s * 0.020, 1.70 - l * 0.74, 0.262), (x - s * 0.055, 1.70 - l * 0.86, 0.262), (x - s * 0.012, 1.70 - l, 0.262)], [0.017] * 5, 3)[0], 0.0175, 5)
        r.chiodo((x, 1.70 - l * 0.77, 0.275), 0.032, 0.022, 6)
    for x, l, t_ in ((-0.12, 0.92, (0.17, 0.085, 0.080)), (0.16, 0.74, (0.13, 0.065, 0.065))):          # le mazze, a testa in su
        r.tubo([(x, 1.76, 0.285), (x + 0.01, 1.76 - l * 0.5, 0.275), (x, 1.76 - l, 0.265)], [0.022, 0.019, 0.023], 6, m=3); r.trave((x, 1.80, 0.285), t_, giro(2, 4 if x < 0 else -5), 0.022, 2)
    y = np.array([0.36, 0.52, 0.9, 1.30, 1.42]); w = np.array([0.006, 0.058, 0.070, 0.062, 0.058]); x0 = 0.44 + 0.03 * np.sin((y - 0.36) * 2)          # la lama: grezza, ancora scura
    for s in (-1, 1):
        P = np.stack([np.stack([x0 + w * u, y, 0.255 + s * 0.013 * (1 - np.abs(u) ** 2) * np.ones(5)], 1) for u in (-1, -0.55, 0, 0.55, 1)]); r.griglia(P, 0.95, np.array([[1.0], [0.3], [0.7], [0.3], [1.0]]), 2, guarda=V(0, 0, s))
    r.tubo([(0.45, 1.42, 0.255), (0.45, 1.66, 0.255)], 0.018, 5); return r.forma()


def banco():
    """Il banco dei cesellatori: una lastra di ferro su due vertebre; una maschera di drago a metà, un martelletto, i bulini, una brace sotto vetro di scoria che fa da lume."""
    r = Rete(); r.trave((0, 0.86, 0), (0.98, 0.055, 0.40), None, 0.022, 2, asse=0, storta=0.008, seme=3); r.fascia([(-0.99, 0.86, 0.402), (0, 0.86, 0.41), (0.99, 0.86, 0.402)], 0.125, 0.03, 0.012)
    for x in (-0.80, -0.27, 0.27, 0.80):
        r.chiodo((x, 0.86, 0.412), 0.030, 0.024, 6)
    r.tubo([(0.28, 0.940, 0.18), (0.62, 0.945, 0.10)], [0.016, 0.018], 6, m=3); r.trave((0.27, 0.948, 0.185), (0.040, 0.034, 0.088), giro(1, 14), 0.012, 2)
    for i in range(5):
        x = 0.44 + 0.085 * i; r.tubo([(x, 0.930, -0.06), (x + 0.02, 0.930, -0.26)], [0.006, 0.013], 5, m=3 if i % 2 else 2)
    corpo = scolpisci(_banco, (-1.02, -0.05, -0.42), (1.02, 1.36, 0.44), 0.030, 3000, _uv_canna(1, 0.35)); return unisci(corpo, r.forma())


def _banco(p):
    x, y, z = p.T; k = Corpo(len(p))
    for s in (-1, 1):
        k.piu(np.maximum(_corpo_vertebra(p - V(0.62 * s, 0, 0), 0.41, np.radians(180), 0.37, 161 + s, False), np.maximum(y - 0.82, -y - 0.03)), 0.0, 3); k.piu(np.maximum(np.abs(np.hypot(x - 0.62 * s, z) - 0.285) - 0.028, np.abs(y - 0.42) - 0.055) - 0.006, 0.01, 2)
    # la maschera: mezza finita, appoggiata su un cuneo, guarda chi passa
    R = giro(0, -24); q = (p - V(-0.40, 1.08, 0.04)) @ R; w = specchia(q); g = ellissoide(q, (0, 0, 0), (0.185, 0.225, 0.150)); d = np.maximum(np.maximum(g, -(g + 0.030)), -q[:, 2] - 0.02); k.piu(d, 0.0, 2)
    k.piu(np.maximum(catena(q, *curva([(0, 0.05, 0.145), (0, -0.03, 0.205), (0, -0.10, 0.205)], [0.048, 0.052, 0.034], 4), 0.01), -q[:, 2]), 0.03, 2); k.piu(catena(w, *curva([(0.03, 0.055, 0.155), (0.09, 0.090, 0.140), (0.165, 0.155, 0.065), (0.215, 0.255, 0.02)], [0.024, 0.032, 0.026, 0.005], 4), 0.01), 0.015, 2)
    k.meno(ellissoide(w, (0.078, 0.028, 0.14), (0.050, 0.019, 0.08)), 0.006); k.meno(ellissoide(q, (0, -0.155, 0.13), (0.105, 0.018, 0.08)), 0.006)
    k.piu(np.maximum(scatola(p, (-0.40, 0.945, -0.06), (0.13, 0.05, 0.10), 0.02), 0.0 * x), 0.01, 3)
    # il lume: una brace fra tre dita di ferro
    c = V(0.02, 1.055, -0.20); k.piu(np.linalg.norm(p - c, axis=1) - 0.075 + 0.02 * (rumore(p, 9.0, 163) - 0.5), 0.0, 1); k.piu(np.maximum(np.hypot(x - c[0], z - c[2]) - 0.085, np.abs(y - 0.935) - 0.020), 0.006, 2)
    for i in range(3):
        a = 2.1 * i + 0.4; s, o = np.sin(a), np.cos(a); k.piu(catena(p - V(c[0], 0, c[2]), *curva([(0.07 * s, 0.94, 0.07 * o), (0.105 * s, 1.04, 0.105 * o), (0.075 * s, 1.13, 0.075 * o), (0.03 * s, 1.165, 0.03 * o)], [0.020, 0.018, 0.014, 0.004], 4), 0.01), 0.008, 2)
    return k.fine()


def tempra():
    """La vasca di tempra: una scaglia enorme rovesciata su due selle di ferro, piena d'acqua di neve. È l'unica cosa fredda della sala. Seconda materia l'acqua."""
    r = Rete(); u = np.array([-1, -.86, -.62, -.36, -.12, 0, .12, .36, .62, .86, 1.0]); v = np.linspace(-1, 1, 15); largo_ = 0.56 * np.sin(np.pi * np.clip((v + 1) / 2, 0.012, 0.985)) ** 0.60 * (1 + 0.14 * v)
    alto = lambda a, b: 0.30 + 0.33 * np.abs(a) ** 2.1 * (1 - 0.35 * np.abs(b) ** 3) + 0.35 * np.abs(b) ** 3.2; A, B = np.meshgrid(u, v); D = np.stack([1.12 * B, alto(A, B), A * largo_[:, None]], 2); U = np.stack([A * 0.999, (B + 1) / 2], 2); sp = np.maximum(np.where(np.abs(A) > 0.8, 1.0, 0.15), np.where(np.abs(B) > 0.95, 1.0, 0.0))
    r.griglia(D, 0.75 + 0.25 * np.abs(A), sp, 0, U, guarda=V(0, 1, 0)); chiglia = 0.055 * np.exp(-(A / 0.13) ** 2) * (1 - np.abs(B) ** 4); F = D * V(1.02, 1, 1.05) - np.stack([0 * A, 0.055 + chiglia, 0 * A], 2); r.griglia(F, 0.80, np.maximum(sp, np.exp(-(A / 0.13) ** 2) * 0.8), 0, U, guarda=V(0, -1, 0))
    giro_ = lambda q: np.concatenate([q[0], q[1:, -1], q[-1, -2::-1], q[-2::-1, 0]]); a, b = giro_(D), giro_(F); r.griglia(np.stack([b, (a + b) / 2 + (a - V(0, 0.6, 0)) * V(0.015, 0, 0.03), a]), 0.95, np.array([[0.5], [1.0], [1.0]]), 0, np.stack([giro_(U)] * 3), chiusa=True, guarda=np.stack([a * V(1, 0, 1)] * 3))
    lv = 0.545; w = np.linspace(-0.86, 0.86, 11); k = np.clip((lv - 0.30 - 0.35 * np.abs(w) ** 3.2) / (0.33 * (1 - 0.35 * np.abs(w) ** 3)), 0.0, 1) ** (1 / 2.1); q = np.interp(w, v, largo_) * k; e = np.linspace(-1, 1, 5)          # l'acqua, fin dove tocca la scaglia
    P = np.stack([np.broadcast_to(1.12 * w[:, None], (11, 5)), np.full((11, 5), lv), q[:, None] * e], 2); r.griglia(P, 1.0, 0.1, 1, P[..., [0, 2]], guarda=V(0, 1, 0))
    for x in (-0.52, 0.52):                                                             # le selle: una fascia sotto la pancia, due gambe che si allargano
        z = np.linspace(-0.40, 0.40, 9); y = np.array([float(np.interp(abs(c), 1.05 * np.interp(x / 1.12, v, largo_) * np.abs(u[5:]), alto(np.abs(u[5:]), x / 1.12))) for c in z]) - 0.085 - 0.055 * np.exp(-(z / 0.07) ** 2)
        r.fascia(np.stack([np.full(9, x), y, z], 1)[::-1], 0.10, 0.03, 0.010, su=(1, 0, 0))
        for s in (-1, 1):
            r.tubo(curva([(x, y[-1] + 0.02, 0.40 * s), (x * 1.08, 0.26, 0.43 * s), (x * 1.05, 0.05, 0.36 * s), (x * 1.16, 0.022, 0.47 * s)], [0.03] * 4, 3)[0], [0.036, 0.036, 0.034, 0.032, 0.030, 0.030, 0.028, 0.024, 0.016, 0.006], 6)
    r.tubo([(0.30, 0.44, 0.02), (0.62, 0.80, 0.12), (0.88, 1.12, 0.18)], [0.024, 0.022, 0.020], 6); r.fascia([(-0.05, 0.40, -0.02), (0.32, 0.66, -0.10), (0.64, 0.89, -0.17)], 0.075, 0.014, 0.005, su=(0.55, -0.62, 0.55)); r.tubo([(0.64, 0.89, -0.17), (0.82, 1.02, -0.21)], [0.018, 0.022], 6, m=3)
    return r.forma()


def carrello():
    """Il carrello del minerale: cassone di ferro ribattuto, quattro ruote, dentro la roccia con le vene calde. Fermo contro il muro."""
    r = Rete(); caso = np.random.default_rng(67); alto, basso = [(0.66, 0.44)], [(0.50, 0.32)]
    for sx, sz in ((1, 0), (-1, 0), (0, 1), (0, -1)):                                 # le quattro pareti, svasate
        a, b = (0.66, 0.50) if sx else (0.44, 0.32); w0, w1 = (0.32, 0.44) if sx else (0.50, 0.66); u = np.linspace(-1, 1, 5); y = np.linspace(0, 1, 4)[:, None]; largo_ = w0 + (w1 - w0) * y; fuori_ = b + (a - b) * y + 0.012 * np.sin(u * 5 + sx + 2 * sz)[None] * (y * (1 - y) * 4)
        for s in (1, 0):
            h = 0.36 + 0.56 * y + 0 * u; f = fuori_ - (0 if s else 0.035); P = np.stack([sx * f + (0 if sx else 1) * largo_ * u, h, sz * f + (0 if sz else 1) * largo_ * u], 2); r.griglia(P, 0.95 if s else 0.5, np.where(np.abs(u) > 0.9, 0.9, 0.2)[None] * np.ones((4, 1)), 2, P[..., [0, 1]] + P[..., [2, 2]], guarda=V(sx, 0, sz) * (1 if s else -1))
        for uu in (-0.86, 0.0, 0.86):
            for hh in (0.12, 0.88):
                f = b + (a - b) * hh; l = (w0 + (w1 - w0) * hh) * uu; r.chiodo((sx * f + (0 if sx else 1) * l, 0.36 + 0.56 * hh, sz * f + (0 if sz else 1) * l), 0.030, 0.024, 5, verso=(sx, 0, sz))
    g = np.array([(-.66, -.44), (.66, -.44), (.66, .44), (-.66, .44), (-.66, -.44)]); r.tubo(np.stack([g[:, 0], np.full(5, 0.925), g[:, 1]], 1), 0.034, 6); r.trave((0, 0.33, 0), (0.62, 0.045, 0.24), None, 0.014, 2)
    a = np.linspace(0, 2 * np.pi, 15)
    for x in (-0.36, 0.36):
        r.tubo([(x, 0.19, -0.40), (x, 0.19, 0.40)], 0.026, 6)
        for z in (-0.355, 0.355):
            for q, l in ((0.185, 0.045), (0.215, 0.018)):
                r.griglia(np.stack([np.stack([x + s * np.cos(a), 0.19 + s * np.sin(a), np.full(15, z + e * l * np.sign(z))], 1) for s, e in ((0.06, 1.0), (0.10, 0.4), (q - 0.03, 0.4), (q - 0.025, 1.0), (q, 1.0), (q, -1.0), (0.04, -1.0))]), 0.85, np.array([[0.4], [0.2], [0.2], [0.8], [1.0], [0.6], [0.1]]), 2, chiusa=True)
    r.tubo([(-0.66, 0.90, 0.10), (-0.86, 1.00, 0.10), (-0.86, 1.00, -0.10), (-0.66, 0.90, -0.10)], 0.022, 6)
    return unisci(r.forma(), scolpisci(_minerale, (-0.72, 0.62, -0.50), (0.72, 1.30, 0.50), 0.036, 1400, minimo=0.02))


def _minerale(p):
    x, y, z = p.T; caso = np.random.default_rng(68); k = Corpo(len(p)); k.piu(ellissoide(p, (0, 0.82, 0), (0.60, 0.15, 0.38)))
    for i in range(15):
        c = V(caso.uniform(-0.46, 0.46), 0, caso.uniform(-0.26, 0.26)); s = caso.uniform(0.09, 0.19); c[1] = 0.90 + 0.12 * (1 - (c[0] / 0.6) ** 2 - (c[2] / 0.4) ** 2) + caso.uniform(-0.03, 0.05); R = giro(1, caso.uniform(0, 360)) @ giro(0, caso.uniform(-60, 60)); q = (p - c) @ R
        k.piu(np.maximum(np.abs(q).max(1) * 0.62 + np.linalg.norm(q, axis=1) * 0.38 - s, (q @ V(0.6, 0.6, 0.53)) - s * 0.92), 0.008)
    k.d = np.maximum(k.d, 0.68 - y); return k.fine()


def _fabbro(p):
    """Uno dei fabbri di cenere, spento: seduto contro il muro, la maschera di ferro calata sul petto, il martello ancora in mano. Grembiule e cuffia di cuoio (quarta materia); il corpo è cenere indurita."""
    x, y, z = p.T; k = Corpo(len(p)); n1 = rumore(p, 3.0, 211)
    k.piu(catena(p, *curva([(0, 0.20, -0.02), (0, 0.48, -0.10), (0, 0.80, -0.06), (0.01, 1.02, 0.03)], [0.215, 0.205, 0.225, 0.165], 6), 0.03, (0.86, 1.0, 1.10)))                                                            # il busto, curvo
    k.piu(ellissoide(p, (0, 0.17, 0.02), (0.27, 0.18, 0.24)), 0.08); q = specchia(p)
    k.piu(catena(q, *curva([(0.12, 1.00, 0.0), (0.27, 0.98, 0.02), (0.355, 0.72, 0.02), (0.345, 0.48, 0.16)], [0.115, 0.110, 0.082, 0.070], 5), 0.02), 0.05)                                                                    # spalle e braccia
    k.piu(catena(p, *curva([(0.345, 0.48, 0.16), (0.24, 0.36, 0.40), (0.14, 0.32, 0.52)], [0.070, 0.055, 0.050], 4), 0.02), 0.02); k.piu(catena(p, *curva([(-0.345, 0.48, 0.16), (-0.42, 0.24, 0.34), (-0.46, 0.09, 0.46)], [0.070, 0.055, 0.045], 4), 0.02), 0.02)
    k.piu(ellissoide(p, (0.11, 0.31, 0.56), (0.075, 0.055, 0.070)), 0.03); k.piu(ellissoide(p, (-0.47, 0.055, 0.50), (0.060, 0.045, 0.085)), 0.03)
    k.piu(catena(p, *curva([(0.13, 0.17, 0.14), (0.30, 0.40, 0.50), (0.27, 0.08, 0.92)], [0.115, 0.090, 0.070], 6), 0.02), 0.05); k.piu(catena(p, *curva([(-0.13, 0.15, 0.14), (-0.24, 0.15, 0.62), (-0.27, 0.10, 1.10)], [0.115, 0.088, 0.066], 6), 0.02), 0.05)                      # una gamba piegata, una stesa
    k.piu(scatola(p @ np.eye(3), (0.28, 0.065, 1.01), (0.065, 0.065, 0.135), 0.045), 0.03, 2); k.piu(scatola(p, (-0.28, 0.135, 1.15), (0.065, 0.135, 0.065), 0.045), 0.03, 2)                                                 # gli zoccoli di ferro
    # la testa pesa in avanti: davanti la maschera di ferro, calata, dietro la cuffia che scende sul collo; dalla fessura passa ancora un filo di brace
    c = V(0.03, 1.20, 0.17); R = giro(0, -30); w = (p - c) @ R; X, Y, Z = w.T; k.piu(ellissoide(w, (0, 0, -0.01), (0.112, 0.145, 0.125)), 0.03); k.piu(np.maximum(np.maximum(np.abs(X) - 0.075, np.abs(Y - 0.020) - 0.014), np.abs(Z - 0.115) - 0.020), 0.0, 1)
    guscio = ellissoide(w, (0, -0.02, -0.005), (0.142, 0.190, 0.168)); mask = np.maximum(np.abs(guscio + 0.012) - 0.012, 0.030 - Z); mask = np.maximum(mask, -np.maximum(np.abs(X) - 0.088, np.abs(Y - 0.020) - 0.015)); k.piu(mask, 0.004, 2)
    k.piu(np.maximum(catena(w, *curva([(0, 0.15, 0.10), (0, 0.02, 0.185), (0, -0.12, 0.165), (0, -0.20, 0.08)], [0.020, 0.030, 0.026, 0.012], 5), 0.01), -np.maximum(np.abs(X) - 0.088, np.abs(Y - 0.020) - 0.015)), 0.012, 2)
    for s in (-1, 1):
        k.piu(ellissoide(w, (0.135 * s, 0.035, 0.020), (0.020, 0.040, 0.040)), 0.006, 2)
    k.piu(np.maximum(ellissoide(w, (0, 0.015, -0.030), (0.148, 0.178, 0.160)), Z - 0.035 + 0.25 * np.maximum(-Y, 0)), 0.006, 3); k.piu(np.maximum(catena(p, *curva([(0.02, 1.10, 0.02), (0.0, 0.98, -0.10)], [0.150, 0.190], 4), 0.03), 0.93 - y), 0.03, 3)
    # il grembiule: dal petto alle ginocchia, coi lacci
    corpo = k.d.copy(); telo = np.maximum(np.maximum(np.abs(corpo - 0.022) - 0.018, np.abs(x) - np.interp(z + (1.0 - y) * 0.3, [0.0, 0.25, 0.6], [0.150, 0.270, 0.310])), np.maximum(np.maximum(y - 0.93, 0.02 - z - 0.05), z - 0.60)); k.piu(telo, 0.008, 3)
    k.piu(np.maximum(np.abs(ellissoide(p, (0, 0.40, -0.05), (0.262, 9.0, 0.262))) - 0.020, np.abs(y - 0.42) - 0.032), 0.01, 3)
    # il martello, ancora in mano
    a, b = V(0.02, 0.33, 0.50), V(0.52, 0.10, 0.80); k.piu(capsula(p, a, b, 0.022, 0.022), 0.006, 2); v = (b - a) / np.linalg.norm(b - a); w = p - b; l = w @ v; t = np.linalg.norm(w - l[:, None] * v, axis=1); u = np.cross(v, V(0, 1, 0)); u /= np.linalg.norm(u); k.piu(np.maximum(np.maximum(np.abs(l) - 0.060, np.abs(w @ u) - 0.140), np.abs(w @ np.cross(u, v)) - 0.060) - 0.010, 0.01, 2)
    k.d = k.d + np.where(k.m == 0, 0.022 * (n1 - 0.5), 0.0)
    k.d = np.maximum(k.d, np.maximum(-0.03 - y, -0.36 - z)); return k.fine()


def fabbro():
    return scolpisci(_fabbro, (-0.66, -0.05, -0.40), (0.72, 1.50, 1.40), 0.0205, 4900, _uv_canna(1, 0.25), minimo=0.03)


def binario():
    """Due metri e quaranta di binario (corre lungo z): traverse d'osso e due verghe, alto cinque centimetri; di lì passavano i carrelli."""
    r = Rete(); caso = np.random.default_rng(73)
    for i in range(3):
        z = -0.8 + 0.8 * i + caso.uniform(-0.05, 0.05); s = caso.uniform(-0.03, 0.03); r.tubo([(-0.74, 0.0, z - s), (-0.62, 0.004, z - s), (0, -0.006, z), (0.62, 0.004, z + s), (0.74, 0.0, z + s)], [0.030, 0.050, 0.038, 0.050, 0.030], 6, m=3)
    for x in (-0.42, 0.42):
        r.sbarra([(x, 0.052, -1.2), (x + 0.004, 0.050, 0), (x, 0.052, 1.2)], 0.060, 0.055)
        for i in range(3):
            for s in (-1, 1):
                r.chiodo((x + s * 0.052, 0.038, -0.8 + 0.8 * i), 0.022, 0.014, 5, verso=(0, 1, 0))
    return r.forma()


def _gabbia_braci(p):
    x, y, z = p.T; r = np.hypot(x, z); k = Corpo(len(p))
    for h, q in ((0.10, 0.47), (-0.24, 0.40)):
        k.piu(np.maximum(np.abs(r - q) - 0.022, np.abs(y - h) - 0.040) - 0.006, 0.01, 2)
    for i in range(6):                                                                 # sei artigli chiudono la gabbia da sotto
        a = np.radians(60 * i); s, c = np.sin(a), np.cos(a); q = np.stack([x * c - z * s, y, x * s + z * c], 1); k.piu(catena(q, *curva([(0, -0.66, 0.02), (0, -0.52, 0.24), (0, -0.20, 0.44), (0, 0.16, 0.50), (0, 0.44, 0.42), (0, 0.62, 0.30)], [0.055, 0.046, 0.038, 0.034, 0.028, 0.006], 5), 0.01), 0.02, 2)
    for i in range(3):
        a = np.radians(30 + 120 * i); k.piu(capsula(p, V(0.47 * np.sin(a), 0.12, 0.47 * np.cos(a)), V(0, 1.05, 0), 0.018, 0.018), 0.01, 2)
    k.piu(ellissoide(p, (0, -0.70, 0), (0.075, 0.12, 0.075)), 0.03, 2); k.piu(anello(p, V(0, 1.12, 0), 2, 0.085, 0.024), 0.01, 2); return k.fine()


def gabbia():
    """Una gabbia di braci appesa alle costole: cinque metri di catena, il fondo non scende mai sotto i cinque metri. L'origine è dove sta la brace."""
    r = Rete(); r.maglie([(0, 1.18, 0), (0, 5.6, 0)], 0.085, 0.030, 0.085, giri=8, lati=4, seme=8); return unisci(scolpisci(_gabbia_braci, (-0.60, -0.90, -0.60), (0.60, 1.26, 0.60), 0.031, 1900), carboni((0, -0.20, 0), 0.385, 0.27, 24, (0.095, 0.145), 9, 0.026, 1300), r.forma())


FORME = {"muro_a": muro_a, "muro_b": muro_b, "muro_c": muro_c, "muro_d": muro_d, "costola_grande": costola_grande, "costola_corta": costola_corta, "costola_stretta": costola_stretta, "vertebra": vertebra,
    "torcia": torcia, "varco": varco, "varco_boss": varco_boss, "colata": colata, "colonna": colonna, "focolare": focolare, "gola": gola, "strappati": strappati, "volto": volto, "mascella": mascella, "denti": denti, "denti_b": denti_b, "denti_c": denti_c, "angolo_bocca": angolo_bocca, "lingua": lingua, "bocca": bocca,
    "grata": grata, "canale": canale, "canale_b": canale_b, "canale_c": canale_c, "canale_capo": canale_capo, "valvola": valvola, "orma": orma,
    "incudine": incudine, "crogiolo": crogiolo, "mantice": mantice, "mantice_base": mantice_base, "polmone": polmone,
    "palo": palo, "parapetto": parapetto, "sponda": sponda, "sbarra": sbarra, "leva_base": leva_base, "leva_asta": leva_asta,
    "maglio": maglio, "battuta": battuta, "narice": narice, "scrigno": scrigno, "coperchio": coperchio, "oro": oro, "monete": monete, "braciere": braciere, "braci": braci, "scorie": scorie, "carbone": carbone, "lingotti": lingotti,
    "rastrelliera": rastrelliera, "banco": banco, "tempra": tempra, "carrello": carrello, "fabbro": fabbro, "binario": binario, "gabbia": gabbia}
TINTE = {"muro_a": (120, 116, 130), "muro_b": (120, 116, 130), "muro_c": (120, 116, 130), "colata": (120, 116, 130), "focolare": (178, 92, 66), "volto": (130, 122, 134), "denti": (150, 78, 74), "denti_b": (150, 78, 74), "denti_c": (150, 78, 74), "angolo_bocca": (150, 78, 74), "lingua": (165, 84, 78), "bocca": (150, 78, 74), "gola": (150, 78, 74), "mascella": (150, 78, 74), "muro_d": (120, 116, 130), "canale": (120, 116, 130), "canale_b": (120, 116, 130)}
VISTE = {"lingua": ((0, 60), (30, 24), (90, 30)), "denti": ((0, 0), (35, 6), (-45, 20)), "denti_b": ((0, 0), (35, 6), (-45, 20)), "denti_c": ((0, 0), (35, 6), (-45, 20)), "muro_c": ((0, -10), (30, -24), (-40, -30)), "focolare": ((0, 4), (32, 10), (-50, 16)), "strappati": ((0, 4), (32, 10), (-50, 16)), "volto": ((0, -6), (32, -4), (-55, -8)), "orma": ((0, 80), (30, 35), (90, 20)), "gola": ((0, 4), (40, 10), (-50, 30)), "mascella": ((0, 16), (35, 24), (-60, 40)), "grata": ((0, 78), (20, 34), (0, 14)), "canale": ((90, 60), (60, 25), (0, 20)), "canale_b": ((90, 60), (60, 25), (0, 20)), "valvola": ((0, 78), (20, 34), (0, 14)), "torcia": ((0, 38), (35, 24), (-60, 6)), "muro_d": ((0, 0), (32, 4), (-40, -10)),
    "canale_capo": ((180, 40), (30, 30), (90, 20)), "sponda": ((180, 8), (150, -14), (20, 40)), "parapetto": ((0, 6), (35, 20), (180, 4)), "incudine": ((0, 10), (-40, 34), (150, 16)), "leva_base": ((25, 12), (90, 6), (-140, 30)), "varco_boss": ((0, 2), (30, 8), (180, 2)),
    "battuta": ((0, 78), (20, 34), (0, 12)), "narice": ((0, 78), (20, 34), (0, 12)), "oro": ((0, 60), (20, 34), (0, 12)), "monete": ((0, 78), (20, 34), (0, 12)), "scrigno": ((0, 14), (35, 34), (150, 16)), "coperchio": ((0, 10), (35, 34), (150, 16)), "maglio": ((0, 2), (40, -24), (0, 30))}


def _una(nome, dove="", grande=620):
    forma = FORME[nome]()
    p, f = forma[0], forma[3]
    print("%-18s %6d triangoli, %6d vertici   da %s a %s" % (nome, len(f), len(p), np.round(p.min(0), 2), np.round(p.max(0), 2)), flush=True)
    if dove:
        foto(dove, nome, forma, grande, VISTE.get(nome, ((25, 8), (-62, 12), (0, -14))), TINTE.get(nome, (196, 178, 150)))
    return forma


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--grande", type=int, default=620); a.add_argument("--uscita", default=USCITA)
    a.add_argument("--dentro", action="store_true", help="con --solo: rifà quelle dette dentro il file che c'è già")
    a.add_argument("--bozza", type=float, default=1.0)
    o = a.parse_args(); global BOZZA; BOZZA = o.bozza
    nomi = [x for x in o.solo.split(",") if x] or list(FORME)
    fatte = {n: _una(n, o.foto, o.grande) for n in nomi}
    if o.solo and not o.dentro:
        return
    if o.dentro and os.path.exists(o.uscita):
        vecchie = leggi_glb(o.uscita); vecchie.update(fatte); fatte = {n: vecchie[n] for n in FORME if n in vecchie}
    scrivi_glb(o.uscita, fatte)
    print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB,", sum(len(f[3]) for f in fatte.values()), "triangoli")


if __name__ == "__main__":
    main()
