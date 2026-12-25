#!/usr/bin/env python3
"""L'Arena del Loto Cremisi, scolpita come le statue (statue.py) e le rocce (rocce.py): i petali di pietra grandi come una collina, i bracieri di bronzo
a loto, il parapetto, gli spalti, le porte, i tamburi e i gong.

    python3 tools/effetti/arena.py                                  scrive godot/modelli/arena.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/arena.py --solo petalo --foto cartella     l'anteprima di quelle dette
    python3 tools/effetti/arena.py --solo petalo --dentro            le rifà dentro il file, senza toccare le altre

Nei colori dei vertici, come per le statue: R = luce nelle pieghe, G = 0 dove il materiale è un altro (l'orlo d'oro, i chiodi, le rose di bronzo), B = spigoli,
A = 0 su un terzo materiale (la pelle dei tamburi, il bronzo del gong); negli spalti A è il tono di ogni blocco. I petali hanno anche le UV: x = di quanto si è lontani dalla nervatura (0,5 ± 0,5 = l'orlo),
y = 0 al piede e 1 in punta; da lì godot/shader/petalo.gdshader disegna vene, giunti e orlo, nitidi anche nei livelli di dettaglio più poveri.
Assi: y in alto, il piede a y = 0, la faccia che guarda il centro dell'arena verso +z. Metri veri. Chi mette tutto al suo posto è godot/script/arena_loto.gd.
"""
import argparse, json, multiprocessing, os, struct, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, giro, scatola, scrivi_glb, togli  # noqa: E402
from statue import Pezzi, consuma, foto, fra, liscio, rumore, scolpisci  # noqa: E402
from rocce import _masso, intera, lastroni  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "arena.glb")


class Svelta:
    """La stessa formula, ma sulla griglia intera la si calcola solo vicino alla superficie: prima un punto ogni quattro per lato, poi le celle dove la
    superficie può passare. Un petalo sono tre milioni di punti: così ci mette un sesto del tempo, e la memoria resta poca."""
    def __init__(self, f, mn, mx, passo, ripida=1.7):
        self.f, self.ripida, self.passo = f, ripida, passo
        self.mn = V(*mn); self.n = np.ceil((V(*mx) - self.mn) / passo).astype(int) + 1
        self.griglia = int(np.prod(self.n))

    def a_pezzi(self, p, quanti=250000):
        if len(p) <= quanti:
            return self.f(p)
        d, resto = [], []
        for k in range(0, len(p), quanti):
            a, b = self.f(p[k:k + quanti]); d.append(a); resto.append(b)
        return np.concatenate(d), {c: np.concatenate([r[c] for r in resto]) for c in resto[0]}

    def __call__(self, p):
        if len(p) != self.griglia:
            return self.a_pezzi(p)
        self.griglia = -1; n, passo = self.n, self.passo
        radi = [np.unique(np.append(np.arange(0, k, 4), k - 1)) for k in n]
        g = np.meshgrid(*[self.mn[i] + passo * radi[i] for i in range(3)], indexing="ij")
        r = self.a_pezzi(np.stack([q.ravel() for q in g], 1))[0].reshape([len(q) for q in radi])
        angoli = np.stack([r[a:r.shape[0] - 1 + a, b:r.shape[1] - 1 + b, c:r.shape[2] - 1 + c] for a in (0, 1) for b in (0, 1) for c in (0, 1)])
        serve = (np.abs(angoli).min(0) < 4 * passo * 1.733 * 0.5 * self.ripida) | (angoli.min(0) * angoli.max(0) <= 0)
        quale = [np.clip(np.searchsorted(radi[i], np.arange(n[i]), "right") - 1, 0, len(radi[i]) - 2) for i in range(3)]
        d = np.where(angoli[0] < 0, -9.0, 9.0)[np.ix_(*quale)].ravel()
        chi = np.nonzero(serve[np.ix_(*quale)].ravel())[0]
        d[chi] = self.a_pezzi(p[chi])[0]
        return d, {}


def scolpita(f, mn, mx, passo, luce=(2.0, 5.0, 14.0)):
    return scolpisci(Svelta(f, mn, mx, passo), mn, mx, passo, luce)


# ------------------------------------------------------------------ i petali
def dolce(ts, vs):
    """Una curva dolce per i punti dati (cubica monotona: non gonfia mai oltre i valori), come tabella da leggere con np.interp."""
    ts, vs = np.array(ts, float), np.array(vs, float)
    h = np.diff(ts); s = np.diff(vs) / h
    m = np.concatenate([[s[0]], np.where(s[:-1] * s[1:] <= 0, 0.0, 2 * s[:-1] * s[1:] / np.where(s[:-1] + s[1:] == 0, 1, s[:-1] + s[1:])), [s[-1]]])
    q = np.linspace(ts[0], ts[-1], 801); i = np.clip(np.searchsorted(ts, q, "right") - 1, 0, len(h) - 1); u = (q - ts[i]) / h[i]
    v = (2 * u ** 3 - 3 * u ** 2 + 1) * vs[i] + (u ** 3 - 2 * u ** 2 + u) * h[i] * m[i] + (3 * u ** 2 - 2 * u ** 3) * vs[i + 1] + (u ** 3 - u ** 2) * h[i] * m[i + 1]
    return lambda t: np.interp(t, q, v)


# mezza larghezza del petalo lungo la sua lunghezza (1 = la più larga): stretta al piede, piena a metà, la punta che si allunga. La stessa tabella sta in petalo.gdshader
SAGOMA = dolce([0.0, 0.10, 0.20, 0.30, 0.40, 0.50, 0.60, 0.70, 0.80, 0.88, 0.94, 0.975, 1.0], [0.56, 0.68, 0.81, 0.915, 0.98, 1.0, 0.965, 0.86, 0.655, 0.415, 0.215, 0.10, 0.0])
VENE = (0.0, 0.27, 0.53, 0.78)                   # dove corrono le vene, da una parte e dall'altra della nervatura


class Petalo:
    """Un petalo di pietra: una lastra che segue una curva (dal piede si apre in fuori, poi si raddrizza), incavata come un cucchiaio, con due gonfiori ai lati
    della nervatura come nei loti scolpiti dei basamenti, le vene incise e l'orlo rialzato."""
    def __init__(self, lungo, mezzo, pende, conca=2.3, spesso=0.62, seme=1, orlo=0.33):
        self.L, self.W, self.conca, self.spesso, self.seme, self.orlo = lungo, mezzo, conca, spesso, seme, orlo
        phi = dolce(*pende)
        t = np.linspace(-0.12, 1.10, 1300); a = np.radians(phi(np.clip(t, 0, 1))); dt = (t[1] - t[0]) * lungo
        y = np.concatenate([[0], np.cumsum(np.cos((a[1:] + a[:-1]) / 2) * dt)]); z = np.concatenate([[0], np.cumsum(-np.sin((a[1:] + a[:-1]) / 2) * dt)])
        zero = np.argmin(np.abs(t)); y -= y[zero]; z -= z[zero]
        self.linea = (t, y, z, a)
        # per ogni punto del piano (y, z) il punto più vicino della curva: si calcola una volta sola e poi si legge
        self.y0, self.z0, self.q = y.min() - 1.5, z.min() - 3.0, 0.06
        ny, nz = int((y.max() + 2.5 - self.y0) / self.q), int((z.max() + 5.5 - self.z0) / self.q)
        gy, gz = np.meshgrid(self.y0 + self.q * np.arange(ny), self.z0 + self.q * np.arange(nz), indexing="ij")
        Q = np.stack([gy.ravel(), gz.ravel()], 1); chi = np.empty(len(Q), int)
        for k in range(0, len(Q), 4000):
            chi[k:k + 4000] = np.argmin((Q[k:k + 4000, 0:1] - y[None]) ** 2 + (Q[k:k + 4000, 1:2] - z[None]) ** 2, 1)
        T = t[chi] + ((Q[:, 0] - y[chi]) * np.cos(a[chi]) - (Q[:, 1] - z[chi]) * np.sin(a[chi])) / lungo
        N = (Q[:, 0] - y[chi]) * np.sin(a[chi]) + (Q[:, 1] - z[chi]) * np.cos(a[chi])
        self.T, self.N = T.reshape(ny, nz), N.reshape(ny, nz)

    def dove(self, p):
        """(t, n): quanto si è avanti lungo il petalo e quanto davanti (verso il centro dell'arena) alla sua lastra."""
        a = np.clip((p[:, 1] - self.y0) / self.q, 0, self.T.shape[0] - 1.001); b = np.clip((p[:, 2] - self.z0) / self.q, 0, self.T.shape[1] - 1.001)
        i, j = a.astype(int), b.astype(int); u, v = a - i, b - j
        leggi = lambda M: (M[i, j] * (1 - u) + M[i + 1, j] * u) * (1 - v) + (M[i, j + 1] * (1 - u) + M[i + 1, j + 1] * u) * v
        return leggi(self.T), leggi(self.N)

    def largo(self, t):
        return np.where(t > 1.0, -(t - 1.0) * self.L * 0.7, self.W * SAGOMA(np.clip(t, 0, 1)) * (1 + 0.012 * np.sin(t * 23 + self.seme) + 0.010 * np.sin(t * 41 + 2.0 * self.seme)))

    def uv(self, p):
        q = p.copy(); t, _ = self.dove(q); x = q[:, 0] - self.storto(q)
        w = np.maximum(self.W * SAGOMA(np.clip(t, 0, 1)), 0.05)
        return np.stack([0.5 + 0.5 * np.clip(x / w, -1.15, 1.15), t], 1)

    def storto(self, p):
        # un petalo vero non è mai diritto: la nervatura serpeggia appena
        t = p[:, 1] / self.L
        return 0.30 * np.sin(t * 3.4 + self.seme * 2.1) * t + 0.16 * np.sin(t * 8.1 + self.seme)

    def forma(self, p, morsi=(), crepe=()):
        t, n = self.dove(p); x = p[:, 0] - self.storto(p); ax = np.abs(x); c = np.clip(t, 0, 1)
        w = self.largo(t); ws = np.maximum(w, 0.15); u = np.clip(x / ws, -1.2, 1.2); au = np.abs(u)
        cala = 1.0 / np.sqrt(1 + ((self.largo(np.clip(t, 0, 0.995) + 0.004) - self.largo(np.clip(t, 0, 0.995) - 0.004)) / (0.008 * self.L)) ** 2)
        # la conca, coi lembi che ondeggiano
        fondo = np.sin(np.pi * np.clip(0.16 + 0.80 * c, 0, 1)) ** 0.8
        m = self.conca * fondo * au ** 2.2 + 0.16 * np.sin(t * 15 + self.seme * 3 + 1.5 * np.sign(x)) * au ** 3 * fondo
        s = n - m
        h = (self.spesso * (1 - 0.62 * c) + 0.02) * (1 - 0.30 * np.clip(au, 0, 1) ** 2)
        # i due gonfiori e, fra una vena e l'altra, la costa appena bombata
        gonfio = 0.78 * np.exp(-((au - 0.42) / 0.27) ** 2) * np.exp(-((c - 0.42) / 0.25) ** 2)
        rilievo = np.zeros(len(p))
        for k in VENE:
            q = np.abs(ax - k * ws) * cala
            vive = 1 - liscio(0.88 - 0.30 * k, 0.985 - 0.34 * k, t)
            forte = 1.0 if k > 0 else 1.45
            rilievo -= 0.19 * forte * np.exp(-(q / (0.165 * (0.75 + 0.25 * forte))) ** 2) * vive
            rilievo += 0.080 * forte * np.exp(-((q - 0.40) / 0.15) ** 2) * vive
        davanti = s - (h + gonfio + rilievo)
        dorso = -s - (h + 0.30 * np.exp(-(x / 0.55) ** 2) * (1 - c) + 0.10 * np.cos(au * 9.0) * (1 - au) * (1 - c))
        d = -fondi(-davanti, -dorso, 0.10)
        d = -fondi(-d, -(ax - w) * cala, 0.16)
        # il tempo: la pietra ondeggia
        d = d + 0.07 * (rumore(p, 0.8, self.seme) - 0.5) + 0.035 * (rumore(p, 2.3, self.seme + 4) - 0.5)
        o = Pezzi().piu(d)
        # l'orlo d'oro: un cordone rialzato tutt'attorno, che in punta diventa un puntale
        cordone = np.hypot((ax - (w - 0.20)) * cala, s) - np.maximum(self.orlo * 0.86, (self.spesso * (1 - 0.62 * c) + 0.02) * 0.72 + 0.08)
        cordone = np.maximum(cordone, (t - 0.985) * self.L)
        # il puntale: una goccia d'oro che chiude i due orli e finisce a spina
        cordone = fondi(cordone, np.maximum(np.hypot(x, s) - self.orlo * np.interp(t, [0.90, 0.935, 0.97, 0.995, 1.02, 1.05], [0.2, 0.95, 1.55, 1.20, 0.50, 0.02]), np.maximum(0.90 - t, t - 1.05) * self.L), 0.18)
        cordone = np.maximum(cordone, (0.05 - t) * self.L)
        o.piu(cordone + 0.02 * (rumore(p, 2.6, self.seme + 11) - 0.5), 0.05, 1.0)
        # dove l'orlo è saltato via: morsi (posto lungo il petalo, lato, raggio)
        for i, (tm, lato, r) in enumerate(morsi):
            q = np.stack([(x - lato * (self.largo(np.full(1, tm))[0] + 0.12 * r)) * 1.0, (t - tm) * self.L, s * 0.55], 1)
            chi, _ = lastroni(p, (1.5, 1.1, 1.5), 300 + i + self.seme * 7)
            b = np.linalg.norm(q, axis=1) - r * (0.72 + 0.62 * chi) - 0.18 * (rumore(p, 2.0, 31 + i) - 0.5)
            o.meno(b, 0.05, 0.0)
        # le crepe: una riga storta che si allarga dove finisce sull'orlo
        for i, (t0, u0, t1, u1, largo) in enumerate(crepe):
            k = np.clip((t - t0) / (t1 - t0), 0, 1) if abs(t1 - t0) > 1e-6 else 0 * t
            riga = (u0 + (u1 - u0) * k) * ws + 0.9 * (rumore(np.stack([t * self.L * 0.55, 0 * t, 0 * t], 1), 1.0, 51 + i) - 0.5) + 0.35 * (rumore(np.stack([t * self.L * 1.9, 0 * t, 0 * t], 1), 1.0, 52 + i) - 0.5)
            q = np.abs(x - riga); fuori = np.maximum(np.maximum(min(t0, t1) - t, t - max(t0, t1)), 0) * self.L
            o.d = o.d + 0.20 * np.exp(-(q / (largo * (0.35 + 0.65 * k))) ** 2) * np.exp(-(fuori / 0.3) ** 2) * (np.abs(s) > -1)
        return o, t, x, s

    def taglio(self, p, t, x, seme):
        """Dove il petalo si è spezzato: di traverso, a conche e creste storte, grandi e piccole. Negativo dalla parte del piede."""
        q = p + 1.7 * (np.stack([rumore(p, 0.7, seme + 3), rumore(p, 0.7, seme + 4), rumore(p, 0.7, seme + 5)], 1) - 0.5)
        f = 1.9 * (rumore(p, 0.33, seme + 2) - 0.5) + 0.5 * (rumore(p, 2.4, seme + 6) - 0.5)
        for verso, onde, quanto, da in (((0.80, 0.25, 0.55), 0.30, 0.80, 0.10), ((-0.55, 0.35, 0.76), 0.62, 0.40, 0.42), ((0.62, -0.30, 0.72), 1.25, 0.19, 0.71), ((-0.72, 0.28, 0.63), 2.30, 0.09, 0.23)):
            u = q @ V(*verso) * onde + da; f += quanto * (4 * np.abs(u - np.floor(u + 0.5)) - 1)
        return 0.55 * ((t - 0.545) * self.L - 0.34 * x + f)

INTERO = ([0.0, 0.25, 0.55, 0.80, 0.93, 1.0], [31.0, 27.0, 14.0, 3.0, 6.0, 24.0])
LARGO = ([0.0, 0.25, 0.55, 0.80, 0.93, 1.0], [46.0, 38.0, 22.0, 9.0, 12.0, 30.0])


def _petalo(fatto, passo, mn, mx, **k):
    def f(p):
        o, t, x, s = fatto.forma(p, **k)
        o.d = np.maximum(o.d, -p[:, 1] - 0.9); return o.fine()
    forma = intera(scolpita(f, mn, mx, passo))
    return forma + (fatto.uv(forma[0]),)


def petalo():
    q = Petalo(17.6, 5.9, INTERO, seme=1)
    return _petalo(q, 0.108, (-7.2, -1.2, -8.2), (7.4, 17.9, 3.4), morsi=((0.66, 1, 0.75), (0.30, -1, 0.55), (0.87, -1, 0.42)), crepe=((0.66, 0.95, 0.40, 0.30, 0.16),))


def petalo_largo():
    q = Petalo(20.5, 7.6, LARGO, conca=3.0, spesso=0.72, seme=2, orlo=0.37)
    return _petalo(q, 0.132, (-9.0, -1.4, -13.0), (9.2, 19.6, 4.2), morsi=((0.52, -1, 0.95), (0.78, 1, 0.65)), crepe=((0.52, -0.95, 0.74, -0.20, 0.17), (0.0, 0.42, 0.22, 0.30, 0.13)))


def petalo_rotto():
    q = Petalo(17.6, 5.9, INTERO, seme=3)
    def f(p):
        o, t, x, s = q.forma(p, morsi=((0.24, 1, 0.8),), crepe=((0.50, -0.30, 0.18, -0.62, 0.17), (0.40, 0.55, 0.10, 0.30, 0.13)))
        o.meno(-q.taglio(p, t, x, 61), 0.04, 0.0)
        o.d = np.maximum(o.d, -p[:, 1] - 0.9); return o.fine()
    forma = intera(scolpita(f, (-7.2, -1.2, -6.8), (7.4, 14.0, 3.4), 0.098))
    return forma + (q.uv(forma[0]),)


PUNTA_C = V(0.4, 11.6, -4.6)


def petalo_punta():
    """La metà caduta dello stesso petalo; l'origine è nel mezzo del pezzo."""
    q = Petalo(17.6, 5.9, INTERO, seme=3)
    def f(w):
        p = w + PUNTA_C
        o, t, x, s = q.forma(p, morsi=((0.80, 1, 0.7),), crepe=((0.88, -0.6, 0.62, 0.1, 0.15),))
        o.meno(q.taglio(p, t, x, 61) - 0.25, 0.04, 0.0); return o.fine()
    forma = intera(scolpita(f, (-7.2, -6.6, -4.6), (7.2, 7.4, 6.6), 0.098))
    return forma + (q.uv(forma[0] + PUNTA_C),)

# ------------------------------------------------------------------ attrezzi per le cose tonde e per i fregi
def spicchio(p, quanti, sfasa=0.0):
    """Ripete attorno all'asse y: angolo dentro il suo spicchio (0 = nel mezzo), raggio, quale spicchio."""
    a = np.arctan2(p[:, 0], p[:, 2]) + sfasa * 2 * np.pi / quanti; g = 2 * np.pi / quanti
    k = np.floor(a / g + 0.5)
    return a - k * g, np.hypot(p[:, 0], p[:, 2]), k


def tornito(p, profilo, r=None):
    """Un pezzo fatto al tornio: `profilo` = [(y, raggio), …]. Distanza alla buona, giusta vicino alla superficie."""
    y = p[:, 1]; r = np.hypot(p[:, 0], p[:, 2]) if r is None else r
    ys, rs = zip(*profilo); q = dolce(ys, rs); R = q(np.clip(y, ys[0], ys[-1])); e = 0.004
    pend = (q(np.clip(y + e, ys[0], ys[-1])) - q(np.clip(y - e, ys[0], ys[-1]))) / (2 * e)
    return np.maximum((r - R) / np.sqrt(1 + pend ** 2), fra(p, ys[0], ys[-1]))


def scheggia(d, p, spigoli, quante, misura, seme):
    """Schegge saltate lungo gli spigoli dati (coppie di punti): morsi storti, più lunghi che profondi. Rende la distanza nuova."""
    caso = np.random.default_rng(seme); lati = np.array([np.linalg.norm(V(*b) - V(*a)) for a, b in spigoli])
    for k in range(quante):
        a, b = spigoli[caso.choice(len(spigoli), p=lati / lati.sum())]; a, b = V(*a), V(*b); c = a + (b - a) * caso.random(); r = caso.uniform(*misura)
        v = np.linalg.norm(p - c, axis=1) < r * 2.8
        if not v.any():
            continue
        lungo = (b - a) / np.linalg.norm(b - a); q = p[v] - c; t = q @ lungo; resto = np.linalg.norm(q - t[:, None] * lungo, axis=1)
        piega = caso.normal(size=3); piega /= np.linalg.norm(piega)
        m = np.maximum(np.hypot(t / caso.uniform(1.3, 2.4), resto) - r * (0.62 + 0.55 * rumore(p[v] / r, 1.1, seme + k)), q @ piega - 0.55 * r)
        d[v] = togli(d[v], m, 0.010)
    return d


def quadrato(y, hx, hz):
    """I quattro spigoli di una lastra, per `scheggia`."""
    a = [(-hx, y, -hz), (hx, y, -hz), (hx, y, hz), (-hx, y, hz)]; return [(a[i], a[(i + 1) % 4]) for i in range(4)]


class Fogliolina:
    """Un petalo piccolo (bracieri, capitelli, merli): la stessa sagoma di quelli grandi, una nervatura e l'orlo appena rialzato."""
    def __init__(self, lungo, mezzo, pende, conca, spesso, base=0.0):
        self.L, self.W, self.conca, self.spesso, self.base = lungo, mezzo, conca, spesso, base
        phi = dolce(*pende); t = np.linspace(-0.15, 1.25, 260); a = np.radians(phi(np.clip(t, 0, 1))); dt = (t[1] - t[0]) * lungo
        y = np.concatenate([[0], np.cumsum(np.cos((a[1:] + a[:-1]) / 2) * dt)]); z = np.concatenate([[0], np.cumsum(-np.sin((a[1:] + a[:-1]) / 2) * dt)])
        k = np.argmin(np.abs(t)); self.t, self.y, self.z, self.a = t, y - y[k], z - z[k], a

    def __call__(self, x, y, z):
        """Distanza e quanto si è vicini all'orlo (metri). z cresce verso la faccia incavata."""
        d2 = np.full(len(x), 1e9); chi = np.zeros(len(x), int)
        for i in range(0, len(self.t), 4):
            q = (y - self.y[i]) ** 2 + (z - self.z[i]) ** 2; m = q < d2; d2 = np.where(m, q, d2); chi = np.where(m, i, chi)
        a = self.a[chi]; dy, dz = y - self.y[chi], z - self.z[chi]
        t = self.t[chi] + (dy * np.cos(a) - dz * np.sin(a)) / self.L; n = dy * np.sin(a) + dz * np.cos(a)
        c = np.clip(t, 0, 1); w = np.where(t > 1, -(t - 1) * self.L * 0.7, self.W * SAGOMA(c)); ws = np.maximum(w, 0.02 * self.L); u = np.clip(np.abs(x) / ws, 0, 1.2)
        s = n - self.conca * u ** 2.2 * np.sin(np.pi * np.clip(0.2 + 0.75 * c, 0, 1))
        orlo = w - np.abs(x)
        h = self.spesso * (1 - 0.45 * c) * (1 + 0.55 * np.exp(-(orlo / (0.10 * self.L)) ** 2)) + 0.30 * self.spesso * np.exp(-(x / (0.035 * self.L)) ** 2) * (1 - c)
        d = -fondi(-(np.abs(s) - h), orlo * 0.8, 1.1 * self.spesso); d = np.maximum(d, (self.base - t) * self.L)
        return d, orlo


def corona_di_foglie(p, quante, foglia, raggio, y0, sfasa=0.0, giu=False):
    """Un giro di petali attorno all'asse y: nascono a `raggio` dal centro, all'altezza y0; `giu`: pendono verso il basso."""
    a, r, _ = spicchio(p, quante, sfasa)
    y = (y0 - p[:, 1]) if giu else (p[:, 1] - y0)
    return foglia(np.sin(a) * r, y, raggio - np.cos(a) * r)


# ------------------------------------------------------------------ i bracieri di bronzo
def braciere():
    """La conca a fior di loto: due corone di petali aperti attorno al fuoco. y = 0 sul piedistallo; la brace sta a 0,98."""
    dentro = Fogliolina(1.04, 0.350, ([0, 0.35, 0.7, 1.0], [62, 40, 14, 38]), 0.12, 0.046)
    fuori = Fogliolina(1.02, 0.385, ([0, 0.35, 0.7, 1.0], [80, 60, 36, 66]), 0.13, 0.046)
    sotto = Fogliolina(0.42, 0.155, ([0, 0.5, 1.0], [58, 34, 62]), 0.03, 0.034)
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); s = Pezzi()
        # il piede: un anello, le foglie che scendono, il nodo
        s.piu(tornito(p, [(0.0, 0.50), (0.05, 0.52), (0.10, 0.49), (0.13, 0.36), (0.24, 0.20), (0.34, 0.15), (0.44, 0.17), (0.56, 0.30)]))
        d, orlo = corona_di_foglie(p, 8, sotto, 0.13, 0.40, 0.5, True); s.piu(d, 0.02)
        s.piu(np.hypot(r - 0.485, y - 0.055) - 0.045, 0.01, 1.0)
        s.piu(np.hypot(r - 0.165, y - 0.425) - 0.050, 0.012, 1.0)
        # la conca col suo orlo, e la brace: grumi scuri
        s.piu(tornito(p, [(0.46, 0.20), (0.56, 0.40), (0.70, 0.60), (0.86, 0.71), (0.98, 0.745)]), 0.03)
        s.piu(np.hypot(r - 0.735, y - 0.985) - 0.034, 0.01, 1.0)
        chi, fess = lastroni(p, (0.15, 0.12, 0.15), 7)
        s.piu(ellissoide(p, (0, 0.93, 0), (0.70, 0.13, 0.70)) - 0.05 * (chi - 0.5) + 0.03 * (1 - liscio(0, 0.2, fess)), 0.0, 2.0)
        # le due corone
        for foglia, sfasa, y0, ra in ((fuori, 0.5, 0.50, 0.24), (dentro, 0.0, 0.52, 0.30)):
            d, orlo = corona_di_foglie(p, 8, foglia, ra, y0, sfasa)
            s.piu(d, 0.012)
            s.m = np.where((np.abs(d - s.d) < 0.010) & (orlo < 0.050), 1.0, s.m)            # l'orlo dei petali è dorato
        s.d = consuma(s.d, p, 0.006, 5.0, 12, 0.0)
        return s.fine()
    return scolpita(f, (-1.30, -0.06, -1.30), (1.30, 1.52, 1.30), 0.0230)


def piedistallo():
    """La colonna che regge un braciere: base quadra, collare di foglie, fusto a otto facce, capitello di loto. Alta 1,50."""
    basso = Fogliolina(0.40, 0.20, ([0, 0.5, 1.0], [18, 24, 58]), 0.03, 0.040)
    alto = Fogliolina(0.44, 0.215, ([0, 0.5, 1.0], [12, 30, 62]), 0.04, 0.040)
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); s = Pezzi()
        otto = np.maximum(np.maximum(np.abs(x), np.abs(z)), (np.abs(x) + np.abs(z)) * 0.7071)
        s.piu(scatola(p, (0, 0.10, 0), (0.74, 0.16, 0.74), 0.035)).piu(scatola(p, (0, 0.32, 0), (0.64, 0.075, 0.64), 0.04), 0.01)
        s.piu(np.maximum(otto - 0.47 - 0.05 * np.clip((0.9 - y) / 0.5, 0, 1) ** 2, fra(p, 0.3, 1.32)) - 0.0, 0.02)
        a8, _, _ = spicchio(p, 8, 0.0); lato = np.sin(a8) * r                                      # un riquadro incavato in ogni faccia
        riq = np.maximum(np.abs(lato) - 0.125, np.abs(y - 0.90) - 0.155)
        s.d = s.d + 0.030 * liscio(0.012, -0.012, riq) * (np.abs(y - 0.9) < 0.3)
        d, _ = corona_di_foglie(p, 12, basso, 0.46, 0.38, 0.0); s.piu(d, 0.025)
        d, _ = corona_di_foglie(p, 12, alto, 0.42, 1.02, 0.5); s.piu(d, 0.025)
        s.piu(np.hypot(otto - 0.475, y - 1.085) - 0.035, 0.012, 1.0)
        s.piu(np.maximum(otto - 0.66, np.abs(y - 1.415) - 0.075) - 0.018, 0.015)
        s.d = consuma(s.d, p, 0.014, 2.6, 21)
        s.d = scheggia(s.d, p, quadrato(0.24, 0.73, 0.73) + quadrato(1.49, 0.50, 0.62) + quadrato(1.35, 0.62, 0.50) + [((k * 0.73, 0, j * 0.73), (k * 0.73, 0.25, j * 0.73)) for k in (-1, 1) for j in (-1, 1)], 16, (0.05, 0.13), 22)
        return s.fine()
    return scolpita(f, (-0.86, -0.12, -0.86), (0.86, 1.60, 0.86), 0.0235)


# ------------------------------------------------------------------ il parapetto
MODULO = 4.89             # metri di un modulo (otto fra la porta e il braciere di mezzo, altri otto fino alla porta dopo)


def _onda_di_loto(x, y, m, alt):
    """Il fregio: un tralcio che ondeggia con un ricciolo in ogni ansa e, nel mezzo, un fior di loto. Rende di quanto sporge (0-1) in un riquadro largo 2m, alto 2alt."""
    k = np.pi / 0.52; onda = alt * 0.42 * np.sin(x * k)
    gambo = np.exp(-((y - onda) / 0.026) ** 2)
    ansa = np.floor(x / 0.52); cx = (ansa + 0.5) * 0.52; su = np.where(ansa % 2 == 0, 1.0, -1.0)
    dx, dy = x - cx, y + su * alt * 0.10
    rr = np.hypot(dx, dy); chioc = np.cos(np.arctan2(dy * su, dx) + rr * 46.0)
    ricci = np.exp(-((rr - 0.085) / 0.055) ** 2) * np.clip(chioc, 0, 1)
    fiore = np.zeros(len(x))
    for gradi, l in ((72, 0.84), (-72, 0.84), (38, 0.95), (-38, 0.95), (0, 1.0)):
        g = np.radians(gradi); u, v = x * np.cos(g) - (y + alt * 0.72) * np.sin(g), x * np.sin(g) + (y + alt * 0.72) * np.cos(g)
        t = v / (alt * 1.62 * l); w = 0.112 * SAGOMA(np.clip(t, 0, 1))
        fiore = np.maximum(fiore, np.where((t > 0) & (t < 1), np.clip(1.25 * (1 - (np.abs(u) / np.maximum(w, 1e-3)) ** 2), 0, 1) * (1 - 0.35 * np.exp(-(u / 0.012) ** 2)), 0))
    vicino = liscio(0.30, 0.20, np.abs(x))
    return np.where(np.abs(x) < 0.30, np.maximum(fiore, (gambo * 0.7) * (1 - vicino)), np.clip(np.maximum(gambo, ricci * 0.9), 0, 1)) * liscio(0.0, 0.05, m - np.abs(x)) * liscio(0.0, 0.03, alt - np.abs(y))


def _parapetto(p, seme):
    x, y, z = p.T; L = MODULO / 2; s = Pezzi(); az = np.abs(z)
    s.piu(scatola(p, (0, 0.09, 0), (L + 0.012, 0.17, 0.37), 0.030))
    s.piu(scatola(p, (0, 0.31, 0), (L + 0.012, 0.075, 0.28), 0.045), 0.012)
    # la lastra: due specchi incavati per faccia, col tralcio di loto
    lastra = scatola(p, (0, 0.60, 0), (L + 0.012, 0.245, 0.135), 0.022)
    meta = L / 2 + 0.03; xx = np.where(x > 0.0, x - meta, x + meta); mezzo, alt = L / 2 - 0.20, 0.155
    specchio = np.maximum(np.abs(xx) - mezzo, np.abs(y - 0.61) - alt)
    fregio = _onda_di_loto(xx, y - 0.61, mezzo, alt)
    s.piu(lastra + liscio(0.010, -0.010, specchio) * (0.050 - 0.046 * fregio), 0.010)
    s.piu(scatola(p, (0, 0.862, 0), (L + 0.012, 0.030, 0.165), 0.022), 0.012)
    # i balaustri a bocciolo e il corrimano
    for cx in (-0.655 * L, -0.225 * L, 0.225 * L, 0.655 * L):
        q = p - V(cx, 0, 0)
        s.piu(tornito(q, [(0.86, 0.105), (0.905, 0.070), (0.945, 0.110), (0.995, 0.125), (1.045, 0.085), (1.10, 0.110)]), 0.012)
    corr = np.maximum(np.maximum(np.abs(y - 1.165) - 0.080, az - 0.125), (np.abs(y - 1.165) + az) * 0.7071 - 0.112)
    s.piu(np.maximum(corr, np.abs(x) - L - 0.012) - 0.015, 0.012)
    # il pilastrino in capo al modulo: specchio, collare di foglie, bocciolo di loto
    q = p - V(-L, 0, 0); r = np.hypot(q[:, 0], z); ax = np.abs(q[:, 0])
    pil = scatola(q, (0, 0.70, 0), (0.205, 0.64, 0.205), 0.022)
    lato = np.where(ax > az, az, ax); incavo = np.maximum(np.abs(lato) - 0.115, np.abs(y - 0.80) - 0.40)
    s.piu(pil + 0.022 * liscio(0.012, -0.012, incavo), 0.012)
    s.piu(scatola(q, (0, 1.365, 0), (0.245, 0.040, 0.245), 0.020), 0.010)
    s.piu(tornito(q, [(1.38, 0.15), (1.42, 0.125), (1.47, 0.165), (1.51, 0.215), (1.55, 0.200)], r), 0.010)
    a, _, _ = spicchio(q, 8)
    boccio = tornito(q, [(1.50, 0.16), (1.58, 0.225), (1.68, 0.240), (1.79, 0.185), (1.88, 0.090), (1.955, 0.022)], r)
    vena = np.abs(np.sin(a) * r) ; a2, _, _ = spicchio(q, 8, 0.5); giunto = np.abs(np.sin(a2) * r)
    s.piu(boccio + 0.024 * np.exp(-(giunto / 0.020) ** 2) * liscio(1.93, 1.80, y) - 0.007 * np.exp(-(vena / 0.022) ** 2), 0.008)
    # il tempo: spigoli mangiati, il corrimano consumato dalle mani in mezzo a ogni campata
    s.d = s.d + 0.018 * np.exp(-((np.abs(x) - 0.44 * L) / 0.30) ** 2) * liscio(1.17, 1.24, y) * (np.abs(x) < L - 0.3)
    s.d = consuma(s.d, p, 0.010, 2.8, 31 + seme)
    lunghi = [((-L, y, k * z), (L, y, k * z)) for y, z in ((0.25, 0.36), (0.38, 0.27), (0.88, 0.16)) for k in (-1, 1)]
    s.d = scheggia(s.d, p, lunghi + [((-L + 0.20, 0.3, k * 0.20), (-L + 0.20, 1.35, k * 0.20)) for k in (-1, 1)], 15, (0.045, 0.110), 33 + seme)
    return s


def parapetto():
    def f(p):
        s = _parapetto(p, 0); s.d = np.maximum(s.d, -p[:, 1] - 0.06); return s.fine()
    return scolpita(f, (-2.76, -0.10, -0.42), (2.50, 2.02, 0.42), 0.0222)


def parapetto_rotto():
    """Lo stesso, dopo un colpo troppo forte: il corrimano spezzato, un morso nella lastra, i pezzi a terra dietro."""
    def f(p):
        s = _parapetto(p, 5); x, y, z = p.T
        chi, _ = lastroni(p, (0.42, 0.34, 0.60), 91); chi2, _ = lastroni(p, (0.17, 0.15, 0.22), 92)
        buco = np.maximum(np.abs(x - 0.62) - 1.02 + 0.60 * np.clip(1.0 - y, 0, 0.6), 0.68 - y + 0.16 * np.sin(x * 2.2 + 1.0)) - 0.30 * (chi - 0.5) - 0.07 * (chi2 - 0.5)
        s.meno(buco, 0.010, 0.0)
        q = (p - V(0.95, 0.075, -0.62)) @ giro(1, 24) @ giro(2, 5)
        pezzo = np.maximum(np.maximum(np.abs(q[:, 1]) - 0.080, np.abs(q[:, 2]) - 0.125), (np.abs(q[:, 1]) + np.abs(q[:, 2])) * 0.7071 - 0.112)
        s.piu(np.maximum(pezzo, np.abs(q[:, 0] + 0.10 * (chi - 0.5)) - 0.50) - 0.012, 0.0)
        for i, (c, m) in enumerate((((0.10, 0.02, -0.58), (0.17, 0.13, 0.13)), ((1.78, 0.02, -0.62), (0.13, 0.10, 0.15)), ((0.42, 0.01, -0.84), (0.11, 0.08, 0.10)), ((1.45, 0.02, -0.86), (0.16, 0.12, 0.11)))):
            s.piu(_masso(p - V(*c), m, 9, 40 + i), 0.0)
        s.d = np.maximum(s.d, -p[:, 1] - 0.06); return s.fine()
    return intera(scolpita(f, (-2.76, -0.10, -1.10), (2.50, 2.02, 0.42), 0.0228), 0.004)


def merlo():
    """Un petalo di pietra alto un metro: in fila, sull'orlo degli spalti, fanno la corona."""
    foglia = Fogliolina(1.02, 0.47, ([0, 0.4, 0.8, 1.0], [2, 10, 4, 26]), 0.10, 0.105)
    def f(p):
        q = p + V(0, 0.0, 0.0); s = Pezzi()
        d, orlo = foglia(q[:, 0], q[:, 1] + 0.10, q[:, 2]); s.piu(d)
        t = np.clip(q[:, 1], 0, 1)
        for k in (0.0, 0.17, 0.32):                                      # tre solchi per parte, come nei petali grandi
            s.d = s.d + 0.020 * np.exp(-((np.abs(q[:, 0]) - k * SAGOMA(np.clip(t + 0.1, 0, 1))) / 0.022) ** 2) * liscio(0.03, 0.12, t) * liscio(0.80 - k, 0.62 - k, t)
        s.m = np.where((orlo < 0.055) & (q[:, 1] > 0.02), 1.0, s.m)
        s.d = consuma(s.d, p, 0.014, 3.0, 71)
        s.d = np.maximum(s.d, -p[:, 1] - 0.08); return s.fine()
    return scolpita(f, (-0.62, -0.14, -0.46), (0.62, 1.06, 0.40), 0.0235)


# ------------------------------------------------------------------ gli spalti: blocchi veri, uno per uno, con le fughe in mezzo
def _linee(h, passo, smusso):
    # due righe vicine a ogni spigolo: lo smusso resta stretto e la faccia resta piana
    if h < 2.6 * smusso:
        return np.array([-h, -h * 0.55, h * 0.55, h])
    n = max(1, int(round((2 * h - 4.4 * smusso) / passo)))
    return np.concatenate([[-h, -h + smusso], np.linspace(-h + 2.2 * smusso, h - 2.2 * smusso, n + 1), [h - smusso, h]])


def reticolo(mezzo, passo, smusso):
    """La pelle di una scatola divisa a reticolo, più fitta agli spigoli: punti e facce (antiorarie viste da fuori)."""
    l = [_linee(h, passo, smusso) for h in mezzo]; n = [len(q) for q in l]
    ids = -np.ones(n, int); m = np.zeros(n, bool); m[0] = m[-1] = True; m[:, 0] = m[:, -1] = True; m[:, :, 0] = m[:, :, -1] = True
    ids[m] = np.arange(m.sum()); dove = np.argwhere(m); p = np.stack([l[i][dove[:, i]] for i in range(3)], 1)
    fac = []
    for asse in range(3):
        u, w = [(1, 2), (2, 0), (0, 1)][asse]
        for capo in (0, n[asse] - 1):
            a, b = np.meshgrid(np.arange(n[u] - 1), np.arange(n[w] - 1), indexing="ij"); a, b = a.ravel(), b.ravel()
            def v(da, db):
                k = [None] * 3; k[asse] = np.full(len(a), capo); k[u] = a + da; k[w] = b + db; return ids[tuple(k)]
            q = [v(0, 0), v(1, 0), v(1, 1), v(0, 1)]
            q = q if capo else q[::-1]
            fac += [np.stack([q[0], q[1], q[2]], 1), np.stack([q[0], q[2], q[3]], 1)]
    return p, np.concatenate(fac)


def _pietra(mezzo, seme, naso=False):
    """La formula di un blocco: scatola con gli spigoli smussati e mangiati, qualche scheggia, la faccia di sopra consumata. `naso`: l'orlo davanti (+z) è quello dei piedi."""
    caso = np.random.default_rng(seme); h = V(*mezzo); sch = []
    for _ in range(caso.integers(1, 4)):                                   # schegge saltate dagli spigoli: un piano che taglia l'angolo
        verso = caso.choice([-1.0, 1.0], 3); fermo = caso.integers(0, 3)
        n = verso * caso.uniform(0.45, 1.0, 3); n[fermo] *= 0.25; n /= np.linalg.norm(n)
        sch.append((n, np.abs(n) @ h - caso.uniform(0.05, 0.13), verso * h * V(*[caso.uniform(-0.7, 1.0) if i == fermo else 1.0 for i in range(3)]), caso.uniform(0.18, 0.40)))
    fase = caso.uniform(0, 9)
    def f(p):
        q = p + V(fase * 3, seme * 1.7, fase)
        tondo = 0.022 + 0.022 * rumore(q, 1.7, seme)
        a = np.abs(p) - (h - tondo[:, None]); d = np.linalg.norm(np.maximum(a, 0), axis=1) + np.minimum(a.max(1), 0) - tondo
        d = d + 0.018 * (rumore(q, 1.3, seme + 1) - 0.2)
        if naso:                                                            # un piano inclinato che si abbassa dove si è camminato di più
            giu = 0.016 + 0.050 * rumore(np.stack([q[:, 0] * 0.8, 0 * q[:, 0], 0 * q[:, 0]], 1), 1.0, seme + 3) ** 1.5
            d = np.maximum(d, (p[:, 1] - h[1]) * 0.80 + (p[:, 2] - h[2]) * 0.60 + giu)
            d = d + 0.012 * np.exp(-(p[:, 0] / (0.45 * h[0])) ** 2) * liscio(h[1] - 0.05, h[1], p[:, 1])
        for n, quanto, c, r in sch:
            d = np.maximum(d, (p @ n - quanto) * 1.0 - 9.0 * np.maximum(np.linalg.norm(p - c, axis=1) - r, 0))
        return d
    return f


def normali(p, fac):
    """Le normali della mesh, pesate con l'area: le facce grandi restano piane anche vicino agli smussi."""
    fn = np.cross(p[fac[:, 1]] - p[fac[:, 0]], p[fac[:, 2]] - p[fac[:, 0]]); n = np.zeros_like(p)
    for k in range(3):
        np.add.at(n, fac[:, k], fn * np.linalg.norm(fn, axis=1)[:, None] ** 0.25)
    return n / np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]


class Muratura:
    """Un mucchio di blocchi: ognuno ha il suo posto (centro, giro), e il posto può seguire un arco di cerchio (gli spalti)."""
    def __init__(self, r0):
        self.r0, self.b = r0, []

    def metti(self, r, ang, y, mezzo, seme, naso=False, passo=0.27, storto=1.0):
        """r = raggio del centro del blocco, ang = metri lungo l'arco a quel raggio, y = quota del centro; mezzo = metà lunghezza, altezza, profondità."""
        caso = np.random.default_rng(seme + 999)
        g = giro(0, caso.normal() * 0.35 * storto) @ giro(1, caso.normal() * 0.30 * storto) @ giro(2, caso.normal() * 0.30 * storto)
        self.b.append((r + caso.normal() * 0.012 * storto, ang + caso.normal() * 0.006 * storto, y + caso.normal() * 0.010 * storto, V(*mezzo), seme, naso, passo, g))

    def _piega(self, r, ang, q):
        """Dalle coordinate del blocco (x lungo l'arco, z verso il centro dell'arena) a quelle del modulo; e l'angolo per girare le normali."""
        a = (ang + q[:, 0]) / r; rr = r - q[:, 2]
        return np.stack([rr * np.sin(a), q[:, 1], self.r0 - rr * np.cos(a)], 1), a

    def _spiega(self, p):
        rr = np.hypot(p[:, 0], self.r0 - p[:, 2]); return rr, np.arctan2(p[:, 0], self.r0 - p[:, 2])

    def forma(self):
        P, N, C, T, F = [], [], [], [], []; tot = 0
        for r, ang, y, h, seme, naso, passo, g in self.b:
            f = _pietra(h, seme, naso); p, fac = reticolo(h, passo, 0.045)
            grad = lambda q: np.stack([f(q + 0.006 * np.eye(3)[i]) - f(q - 0.006 * np.eye(3)[i]) for i in range(3)], 1) / 0.012
            for _ in range(6):
                n = grad(p); p = p - 0.8 * np.clip(f(p) / np.maximum((n * n).sum(1), 0.5), -0.04, 0.08)[:, None] * n
                p = np.clip(p, -h, h)                                       # il tempo toglie, non aggiunge
            n = normali(p, fac)
            spig = np.clip(1.25 + 1.25 * f(p - n * 0.06) / 0.06, 0, 1)
            p, a = self._piega(r, ang, p @ g.T + V(0, y, 0)); n = n @ g.T
            n = np.stack([n[:, 0] * np.cos(a) - n[:, 2] * np.sin(a), n[:, 1], n[:, 2] * np.cos(a) + n[:, 0] * np.sin(a)], 1)
            P.append(p); N.append(n); C.append(spig); T.append(np.full(len(p), np.random.default_rng(seme + 555).random())); F.append(fac + tot); tot += len(p)
        P, N, C, T, F = np.concatenate(P), np.concatenate(N), np.concatenate(C), np.concatenate(T), np.concatenate(F)
        # la luce nelle pieghe: quanto spazio c'è davanti, contando tutti i blocchi e il suolo
        luce = np.zeros(len(P)); pesi = ((0.10, 0.40), (0.28, 0.35), (0.70, 0.25))
        for q, w in pesi:
            v = P + N * q; rr, a = self._spiega(v); d = v[:, 1] + 0.02
            for r, ang, y, h, *_ in self.b:
                k = np.abs(np.stack([a * r - ang, v[:, 1] - y, r - rr], 1)) - h
                d = np.minimum(d, np.linalg.norm(np.maximum(k, 0), axis=1) + np.minimum(k.max(1), 0))
            luce += w * np.clip(d / q, 0, 1)
        return P, N, np.stack([np.clip(luce, 0, 1), np.ones(len(P)), C, T], 1), F


ARCO = 7.08               # gradi di un modulo degli spalti (dieci fra una porta e l'altra)
SCALA = 0.80              # mezza larghezza della scaletta che taglia ogni modulo


def _spalto(seme, manca=()):
    """Quattro gradoni di blocchi, con una scaletta nel mezzo. Origine a 60 m dal centro dell'arena, +z verso il centro."""
    m = Muratura(60.0); c = seme * 1000; mezzo = np.radians(ARCO) / 2
    for g in range(4):
        r0 = 60.0 + 2.6 * g; sopra = 1.0 + 0.95 * g; sotto = 0.0 if g == 0 else sopra - 0.95
        alza = sopra - 0.25 - sotto; L0 = mezzo * r0
        for lato in (-1, 1):
            taglio = [0.0, 0.46, 1.0] if (g + (lato > 0) + seme) % 2 else [0.0, 0.56, 1.0]
            for k in range(2):
                a, b = [SCALA + 0.24 + (L0 - SCALA - 0.24) * q for q in taglio[k:k + 2]]; c += 1
                if (g, lato, k, "alzata") not in manca:
                    m.metti(r0 + 0.34, lato * (a + b) / 2, sotto + alza / 2, ((b - a) / 2 - 0.010, alza / 2 - 0.006, 0.30), c, passo=0.36)
                giu = (g, lato, k) in manca
                c += 1; f = (r0 + 0.62) / r0
                if not giu:
                    m.metti(r0 + 0.62, lato * (a + b) / 2 * f, sopra - 0.125, ((b - a) / 2 * f - 0.012, 0.125, 0.72), c, True)
            taglio2 = [0.0, 0.62, 1.0] if (g + (lato > 0) + seme) % 2 else [0.0, 0.40, 1.0]
            for k in range(2):
                f = (r0 + 1.97) / r0; a, b = [SCALA + 0.24 + (L0 - SCALA - 0.24) * q for q in taglio2[k:k + 2]]; c += 1
                m.metti(r0 + 1.97, lato * (a + b) / 2 * f, sopra - 0.135, ((b - a) / 2 * f - 0.012, 0.125, 0.615), c, passo=0.34)
            c += 1                                                            # la spalletta della scala
            m.metti(r0 + 0.95, lato * (SCALA + 0.11), sotto + (sopra - sotto) / 2 + 0.05, (0.115, (sopra - sotto) / 2 + 0.05, 1.0), c, passo=0.30, storto=0.5)
        for k in range(5):                                                    # cinque gradini consumati nel mezzo
            c += 1; al = (sopra - sotto) / 5
            m.metti(r0 + 0.16 + 0.30 * k + 0.20, 0.0, sotto + al * (k + 1) - 0.095, (SCALA - 0.015, 0.095, 0.20), c, True, passo=0.22, storto=0.7)
            if k < 4:
                c += 1
        c += 1
        m.metti(r0 + 2.13, 0.0, sopra - 0.135, (SCALA + 0.22, 0.125, 0.455), c, passo=0.34)
    # dietro, il muro che li regge, e l'orlo su cui stanno i merli
    L1 = mezzo * 70.25
    for riga, (y0, y1) in enumerate(((0.0, 1.25), (1.25, 2.50), (2.50, 3.62))):
        tagli = np.linspace(-L1, L1, 5) + np.array([0, 0.5, -0.4, 0.6, 0]) * (1 if riga % 2 else -1)
        for a, b in zip(tagli[:-1], tagli[1:]):
            c += 1; m.metti(70.25, (a + b) / 2, (y0 + y1) / 2, ((b - a) / 2 - 0.012, (y1 - y0) / 2 - 0.008, 0.28), c, passo=0.55)
    for a, b in zip(np.linspace(-L1, L1, 5)[:-1], np.linspace(-L1, L1, 5)[1:]):
        c += 1; m.metti(70.28, (a + b) / 2, 3.82, ((b - a) / 2 - 0.012, 0.20, 0.36), c, passo=0.40)
    return m


def spalto_a():
    return _spalto(1).forma()


def spalto_b():
    return _spalto(2).forma()


def spalto_rotto():
    """Un pezzo di spalti che ha ceduto: mancano due pedate e un'alzata, coi blocchi caduti sul gradone di sotto."""
    m = _spalto(3, manca=((2, 1, 0), (1, 1, 1), (2, 1, 0, "alzata")))
    for r, ang, y, h, seme, gg in ((63.2, 2.0, 2.10, (0.55, 0.13, 0.62), 71, (14, 20, -9)), (61.6, 3.05, 1.18, (0.48, 0.13, 0.50), 72, (-8, 35, 12)), (64.2, 2.9, 2.12, (0.26, 0.17, 0.30), 73, (20, 60, 10)),
                                   (61.3, 1.75, 1.14, (0.20, 0.13, 0.24), 74, (12, 15, 25)), (62.0, 2.35, 1.10, (0.13, 0.10, 0.15), 75, (30, 70, 10)), (63.9, 1.7, 2.08, (0.15, 0.11, 0.12), 76, (10, 40, 30))):
        m.metti(r, ang, y, h, seme, passo=0.20)
        b = list(m.b[-1]); b[7] = giro(0, gg[0]) @ giro(1, gg[1]) @ giro(2, gg[2]); m.b[-1] = tuple(b)
    return m.forma()


def testata():
    """Dove gli spalti finiscono, accanto alle porte: un muro a gradoni con la copertina, e a ogni salto una pietra a tamburo. Stessa origine dello spalto (z = 0 a 60 m)."""
    def f(p):
        x, y, z = p.T; s = Pezzi(); ax = np.abs(x)
        muro = np.full(len(p), 9.0); cop = np.full(len(p), 9.0)
        for g in range(4):
            z0 = -2.6 * g - 0.42; alto = 1.42 + 0.95 * g
            muro = np.minimum(muro, np.maximum(np.maximum(ax - 0.30, y - alto), np.maximum(z - z0, -z - 10.62)))
            z1 = -2.6 * (g + 1) - 0.42 if g < 3 else -10.70
            cop = np.minimum(cop, scatola(p, (0, alto + 0.045, (z0 + z1) / 2 + 0.02), (0.385, 0.085, (z0 - z1) / 2 + 0.07), 0.03))
        s.piu(muro)
        riga = np.floor(y / 0.475); fuga = np.minimum(np.abs(y - 0.475 * np.round(y / 0.475)), np.abs(((z + 0.65 * (riga % 2)) / 1.3 + 0.5) % 1 - 0.5) * 1.3)
        s.d = s.d + 0.040 * np.exp(-(fuga / 0.050) ** 2) * (ax > 0.15)
        s.piu(scatola(p, (0, 0.10, -5.45), (0.40, 0.17, 5.22), 0.04), 0.01)
        s.piu(cop, 0.012)
        for g in range(4):                                                  # la pietra a tamburo: due facce col fiore, una chiocciola sul taglio
            r = 0.52 if g == 0 else 0.36; cy = (0.62 if g == 0 else 1.42 + 0.95 * (g - 1) + 0.13 + r); cz = -2.6 * g - 0.42 + (0.10 if g == 0 else r * 0.55)
            q = np.hypot(y - cy, z - cz); a = np.arctan2(y - cy, z - cz)
            tamb = np.maximum(q - r, ax - 0.36) - 0.02
            foglie = np.cos(a * 8) * 0.5 + 0.5
            tamb = tamb + 0.040 * liscio(0.015, -0.015, np.abs(q - r * 0.50) - r * 0.30) * (1 - 0.9 * foglie ** 0.7) * (ax > 0.25)
            s.piu(tamb, 0.03)
            s.piu(np.hypot(q - r * 0.90, ax - 0.365) - 0.030, 0.01)
            s.piu(ellissoide(np.stack([ax - 0.36, y - cy, z - cz], 1), (0, 0, 0), (0.06, r * 0.20, r * 0.20)), 0.01, 1.0)
        s.d = consuma(s.d, p, 0.022, 1.7, 51)
        spig = [((k * 0.38, 1.55 + 0.95 * g, -2.6 * g - 0.42), (k * 0.38, 1.55 + 0.95 * g, -2.6 * g - 2.9)) for g in range(4) for k in (-1, 1)]
        s.d = scheggia(s.d, p, spig, 18, (0.07, 0.19), 52); s.d = np.maximum(s.d, -y - 0.05)
        return s.fine()
    return scolpita(f, (-0.55, -0.12, -10.95), (0.55, 4.70, 0.42), 0.046)


def _fascia(u, largo, e):
    """Una fascia di petali in rilievo, come nei basamenti dei templi: `u` metri lungo il lato, `e` da 0 (dove nascono) a 1 (la punta). Rende di quanto sporge."""
    def petalo(u, e):
        uu = np.abs((u / largo - np.floor(u / largo) - 0.5) * largo); w = 0.485 * largo * np.where(e > 0.42, np.sqrt(np.clip(1 - np.clip((e - 0.42) / 0.58, 0, 1) ** 2.3, 0, 1)), 1.0)
        dentro = (w - uu) * np.where(e > 0.42, 0.85, 1.0); lobo = np.exp(-((uu / (0.5 * largo) - 0.44) / 0.27) ** 2) * np.exp(-((e - 0.50) / 0.34) ** 2)
        return liscio(0.0, 0.040, dentro) * (0.045 + 0.034 * lobo - 0.018 * np.exp(-((dentro - 0.050) / 0.016) ** 2) + 0.020 * liscio(0.80, 1.0, e)), dentro
    sopra, dentro = petalo(u, e); sotto, _ = petalo(u + 0.5 * largo, np.clip(e * 1.02, 0, 1))
    return np.where(dentro > 0.0, sopra, sotto * 0.42)


def podio():
    """Il basamento dei tamburi e dei gong: zoccolo, petali che scendono, vita stretta a riquadri, petali che salgono, piano. Largo 3,7, alto 1,34, profondo 2,5."""
    def f(p):
        x, y, z = p.T; s = Pezzi(); hx, hz = 1.62, 1.02
        s.piu(scatola(p, (0, 0.10, 0), (hx + 0.26, 0.15, hz + 0.26), 0.03)).piu(scatola(p, (0, 0.65, 0), (hx, 0.52, hz), 0.02), 0.01)
        qx, qz = np.abs(x) - hx, np.abs(z) - hz; lato = qx > qz; n = np.where(lato, qx, qz); u = np.where(lato, z, x)
        largo = np.where(lato, 2 * hz / 5, 2 * hx / 8); u = u + np.where(lato, largo * 0.5, 0.0)
        for y0, y1 in ((0.585, 0.245), (0.785, 1.160)):                      # la fascia sotto scende, quella sopra sale
            e = np.clip((y - y0) / (y1 - y0), 0, 1); gonfio = 0.02 + 0.165 * np.sin(e * np.pi / 2) ** 0.85
            s.piu(np.maximum((n - gonfio - _fascia(u, largo, e)) * 0.78, np.abs(y - (y0 + y1) / 2) - abs(y1 - y0) / 2), 0.008)
        v = (u / (2 * largo) - np.floor(u / (2 * largo)) - 0.5) * 2 * largo                 # la vita: riquadri
        s.d = s.d + 0.035 * liscio(0.012, -0.012, np.maximum(np.abs(v) - largo * 0.80, np.abs(y - 0.685) - 0.060)) * (n > -0.1)
        s.piu(scatola(p, (0, 1.250, 0), (hx + 0.27, 0.090, hz + 0.27), 0.035), 0.010)
        s.d = consuma(s.d, p, 0.012, 2.0, 61)
        s.d = scheggia(s.d, p, quadrato(1.34, hx + 0.26, hz + 0.26) + quadrato(0.24, hx + 0.25, hz + 0.25), 13, (0.07, 0.17), 62); s.d = np.maximum(s.d, -y - 0.05)
        return s.fine()
    return scolpita(f, (-2.04, -0.10, -1.44), (2.04, 1.46, 1.44), 0.0325)


# ------------------------------------------------------------------ le porte
LUCE = 7.7                # fra il mezzo di un pilastro e l'altro


def pilastro():
    """Il pilastro di una porta: nasce da un fiore, un tralcio di loto gli gira attorno con foglie e fiori, e in cima si apre un altro fiore. La trave sta a 4,75."""
    piede = Fogliolina(0.92, 0.37, ([0, 0.5, 1.0], [6, 16, 56]), 0.06, 0.066); capo = Fogliolina(0.80, 0.35, ([0, 0.5, 1.0], [8, 30, 62]), 0.07, 0.062)
    fiore = Fogliolina(0.52, 0.150, ([0, 0.5, 1.0], [4, 12, 40]), 0.04, 0.036)
    R = 0.585; passo_giro = 1.02
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z); s = Pezzi()
        s.piu(scatola(p, (0, 0.18, 0), (0.90, 0.30, 0.90), 0.05)).piu(scatola(p, (0, 0.57, 0), (0.79, 0.13, 0.79), 0.06), 0.02)
        otto = np.maximum(np.maximum(np.abs(x), np.abs(z)), (np.abs(x) + np.abs(z)) * 0.7071)
        s.piu(np.maximum((otto * 0.45 + r * 0.55) - R + 0.045 * np.clip(y / 6, 0, 1), fra(p, 0.4, 6.0)), 0.02)
        for sf, ra in ((0.0, 0.60), (0.5, 0.55)):
            d, _ = corona_di_foglie(p, 8, piede, ra, 0.66, sf); s.piu(d, 0.03)
        for yy, sp in ((1.66, 0.055), (3.84, 0.050), (4.02, 0.036)):
            s.piu(np.hypot(r - 0.595, y - yy) - sp, 0.015, 1.0)
        # il tralcio: un'elica, che srotolata è una riga diritta
        k = np.round((y - 1.80) / passo_giro - a / (2 * np.pi)); dy = y - 1.80 - passo_giro * (k + a / (2 * np.pi))
        gambo = np.hypot(dy * 0.96, r - 0.600) - 0.078 - 0.014 * np.cos((a + k * 2 * np.pi) * 9)
        s.piu(np.maximum(gambo, fra(p, 1.74, 3.74)), 0.035)
        for i in range(5):                                                                # foglie tonde e fiori, uno sì e uno no
            g = 0.75 + i * 2.52; yi = 1.80 + passo_giro * g / (2 * np.pi) + (0.10 if i % 2 else -0.05); u = ((a - g + np.pi) % (2 * np.pi) - np.pi) * 0.62; v = y - yi
            if i % 2 == 0:
                rr = np.hypot(u, v); an = np.arctan2(v, u)                                # una foglia di loto: tonda, ondulata, col suo ombelico
                foglia = np.sqrt((rr / 0.375) ** 2 + ((r - 0.585) / 0.150) ** 2) - 1.0
                s.piu(np.maximum(foglia * 0.13 + 0.016 * np.cos(an * 12) * liscio(0.04, 0.16, rr), rr - 0.335 - 0.024 * np.cos(an * 5.0 + i)), 0.012)
                s.d = s.d + 0.050 * np.exp(-(rr / 0.060) ** 2) * (np.abs(r - 0.70) < 0.14)
            else:
                for gg, l in ((78, 0.80), (-78, 0.80), (42, 0.93), (-42, 0.93), (0, 1.0)):
                    c, q = np.cos(np.radians(gg)), np.sin(np.radians(gg)); w = v + 0.20
                    d, _ = fiore((u * c - w * q) / l, (u * q + w * c) / l, -(r - 0.660 + 0.030 * abs(gg) / 42)); s.piu(d * l, 0.010, 1.0)
        for sf, ra in ((0.5, 0.50), (0.0, 0.54)):
            d, _ = corona_di_foglie(p, 8, capo, ra, 3.98 + (0.10 if sf else 0.0), sf); s.piu(d, 0.03)
        s.d = consuma(s.d, p, 0.020, 1.9, 81)
        s.d = scheggia(s.d, p, quadrato(0.46, 0.88, 0.88) + quadrato(0.68, 0.77, 0.77) + [((i * 0.89, 0, j * 0.89), (i * 0.89, 0.46, j * 0.89)) for i in (-1, 1) for j in (-1, 1)], 13, (0.07, 0.19), 82)
        s.d = np.maximum(s.d, -y - 0.10); return s.fine()
    return scolpita(f, (-1.18, -0.18, -1.18), (1.18, 6.16, 1.18), 0.0365)


def architrave():
    """Le due travi di una porta e, in mezzo, il loto d'oro. y = 0 a terra; il tetto ce lo mette arena_loto.gd a 7,05."""
    raggi = [Fogliolina(0.84, 0.27, ([0, 0.6, 1.0], [0, 6, 26]), 0.05, 0.062), Fogliolina(1.04, 0.27, ([0, 0.6, 1.0], [0, 4, 20]), 0.03, 0.050)]
    def f(p):
        x, y, z = p.T; s = Pezzi(); az = np.abs(z); ax = np.abs(x)
        s.piu(scatola(p, (0, 5.02, 0), (LUCE / 2 + 1.15, 0.27, 0.30), 0.04))
        s.piu(np.maximum(np.abs(np.abs(y - 5.02) - 0.20) - 0.032, np.maximum(az - 0.330, ax - LUCE / 2 - 1.16)), 0.01, 1.0)
        su = 0.34 * np.clip((ax - 3.0) / 2.6, 0, 1) ** 2; w = np.stack([x, y - su, z], 1)
        s.piu(scatola(w, (0, 6.30, 0), (LUCE / 2 + 1.75, 0.34, 0.44), 0.05), 0.02).piu(scatola(w, (0, 6.72, 0), (LUCE / 2 + 1.95, 0.10, 0.58), 0.03), 0.01)
        s.piu(np.maximum(np.maximum(np.abs(ax - LUCE / 2 - 1.60) - 0.055, np.abs(w[:, 1] - 6.30) - 0.355), az - 0.470), 0.01, 1.0)
        # nuvole a ricciolo lungo l'architrave, in rilievo sulle due facce
        k = np.floor((ax - 1.35) / 0.92); u = ax - 1.35 - (k + 0.5) * 0.92; v = w[:, 1] - 6.30
        for cx, cy, rr, verso in ((-0.18, -0.02, 0.19, 1.0), (0.20, 0.03, 0.14, -1.0)):
            q = np.hypot(u - cx, v - cy); an = np.arctan2(v - cy, (u - cx) * verso)
            s.d = s.d - 0.040 * liscio(rr + 0.02, rr - 0.03, q) * (0.35 + 0.65 * liscio(-0.2, 0.5, np.cos(an + q / rr * 6.0))) * (az > 0.30) * (k >= 0) * (k < 4)
        for cx in (1.62, 2.72):
            s.piu(tornito(np.stack([ax - cx, y, z], 1), [(5.25, 0.20), (5.36, 0.15), (5.52, 0.24), (5.72, 0.27), (5.88, 0.17), (6.00, 0.22)]), 0.02)
        rm = np.hypot(x, y - 5.72)                                                          # il fiore, visto di faccia: l'asse del giro è z
        s.piu(np.maximum(rm - 1.10, az - 0.46) - 0.03, 0.02).piu(np.hypot(rm - 1.12, az - 0.46) - 0.062, 0.012, 1.0)
        for foglia, sfasa in ((raggi[1], 0.5), (raggi[0], 0.0)):
            a8, r8, _ = spicchio(np.stack([x, 0 * x, y - 5.72], 1), 8, sfasa)
            d, _ = foglia(np.sin(a8) * r8, np.cos(a8) * r8 - 0.05, az - 0.520); s.piu(d, 0.010, 1.0)
        s.piu(ellissoide(np.stack([x, y - 5.72, az - 0.545], 1), (0, 0, 0), (0.21, 0.21, 0.13)), 0.01, 1.0)
        s.d = consuma(s.d, p, 0.022, 1.6, 85); L = LUCE / 2
        s.d = scheggia(s.d, p, [((-L - 1.1, y0, j * z0), (L + 1.1, y0, j * z0)) for y0, z0 in ((4.76, 0.29), (5.28, 0.29), (5.97, 0.43)) for j in (-1, 1)] + [((-3.0, 6.81, j * 0.57), (3.0, 6.81, j * 0.57)) for j in (-1, 1)], 22, (0.06, 0.17), 86)
        return s.fine()
    return scolpita(f, (-6.05, 4.46, -1.02), (6.05, 7.36, 1.02), 0.0435)


def tetto():
    """Metà del tetto di una porta (x da 0 in su: l'altra metà è questa, girata di mezzo giro). Due falde incavate che si alzano verso i capi, coppi veri fila per fila
    (qualcuno manca), tondi d'oro e gocciolatoi in gronda, travicelli e mensole sotto, il colmo che finisce in un viticcio d'oro. y = 0 a terra, come l'architrave."""
    W, D, H, Y0, S = 6.35, 2.05, 1.22, 7.34, 0.372
    vs = np.linspace(0, 1.15, 400); alti = H * np.clip(1 - vs, 0, 1) ** 1.42; arco = np.concatenate([[0], np.cumsum(np.hypot(np.diff(vs) * D, np.diff(alti)))])
    def caso(a, b, c):
        return np.modf(np.abs(np.sin(a * 12.9898 + b * 78.233 + c * 37.719) * 43758.5453))[0]
    def f(p):
        x, y, z = p.T; az = np.abs(z); lato = np.sign(z); s = Pezzi(); tono = np.ones(len(p))
        alza = lambda q: 0.58 * np.clip(q / W, 0, 1.12) ** 3.0
        su = alza(x); v = np.clip(az / D, 0, 1.15); r1 = np.clip(1 - v, 0, 1)
        Y = Y0 + su + H * r1 ** 1.42 - 0.30 * np.clip(az - D, 0, 1)
        cosa = 1.0 / np.sqrt(1 + (H * 1.42 * r1 ** 0.42 / D) ** 2 + (0.58 * 3.0 * np.clip(x / W, 0, 1.1) ** 2 / W) ** 2); h = (y - Y) * cosa
        lungo = np.interp(v, vs, arco)
        k = np.floor(x / S); u = x - (k + 0.5) * S; w = x - np.round(x / S) * S
        # gli embrici: una lastra coi gradini dove uno copre l'altro
        e = lungo / 0.31; ge = np.floor(e); qe = e - ge
        s.piu(np.maximum(np.maximum(h - 0.030 * qe - 0.35 * np.clip(np.abs(w) - 0.05, 0, 1) ** 2, -h - 0.13), np.maximum(az - D, x - W) * 0.95))
        # i coppi: mezzi tubi in fila lungo la falda, ognuno un po' più largo in fondo
        c = lungo / 0.46 + 0.35 * caso(k, 0 * k, lato); gc = np.floor(c); qc = c - gc; sorte = caso(k, gc, lato)
        raggio = 0.098 + 0.020 * qc + 0.010 * (sorte - 0.5)
        coppo = np.hypot(u + 0.016 * (caso(k, gc, lato + 3) - 0.5), h - 0.012) - raggio
        s.piu(np.maximum(np.where(sorte > 0.045, coppo, 0.12), np.maximum(az - D, np.maximum(x - W, -h - 0.10)) * 0.95), 0.008)
        tono = np.where(h > -0.09, 0.30 + 0.70 * np.where(np.abs(u) < 0.125, sorte, caso(np.round(x / S), ge, lato + 7)), 1.0)
        # in gronda: i tondi d'oro col bottone, e fra uno e l'altro un gocciolatoio a petalo
        yg = Y0 + su + 0.010
        dentro = x - W + 0.02
        s.piu(np.maximum(np.maximum(np.hypot(u, y - yg) - 0.128, np.abs(az - D - 0.012) - 0.034) - 0.006, dentro), 0.006, 1.0)
        s.piu(np.maximum(ellissoide(np.stack([u, y - yg, az - D - 0.045], 1), (0, 0, 0), (0.055, 0.055, 0.035)), dentro), 0.008, 1.0)
        giu = np.clip((yg - 0.02 - y) / 0.22, 0, 1.2)
        s.piu(np.maximum(np.maximum((np.abs(w) - 0.150 * np.sqrt(np.clip(1 - giu ** 1.6, 0, 1)) + 0.25 * np.clip(giu - 1, 0, 1)) * 0.8, np.abs(az - D + 0.012) - 0.030), np.maximum(y - yg - 0.03, dentro)), 0.006)
        # il legno, sotto: travicelli, arcarecci, la fascia di gronda, il cuore e le mensole a gradini
        legno = np.maximum(np.maximum(np.abs(u) - 0.052, np.abs(h + 0.185) - 0.060), np.maximum(az - D + 0.07, x - W + 0.06))
        for zz, sotto in ((1.62, 0.30), (0.98, 0.31)):
            ya = Y0 + su + H * (1 - zz / D) ** 1.42 - sotto
            legno = np.minimum(legno, np.maximum(np.hypot(az - zz, y - ya) - 0.082, x - W + 0.02))
        legno = np.minimum(legno, np.maximum(np.maximum(az - 0.50, x - 5.45), np.maximum(6.74 - y, h + 0.12)))
        kb = np.floor(x / 1.24); ub = x - (kb + 0.5) * 1.24; sb = alza((kb + 0.5) * 1.24)
        punte = np.full(len(p), 9.0)
        for j in range(4):
            yj = 6.93 + 0.165 * j + sb; fin = 0.66 + 0.25 * j
            braccio = np.maximum(np.maximum(np.abs(ub) - 0.075, np.abs(y - yj) - 0.062), az - fin)
            legno = np.minimum(legno, np.maximum(braccio, np.maximum(h + 0.15, x - 5.6)))
            if j in (1, 3):
                legno = np.minimum(legno, np.maximum(np.maximum(np.maximum(np.abs(ub) - 0.36, np.abs(y - yj - 0.10) - 0.055), np.abs(az - fin + 0.12) - 0.065), np.maximum(h + 0.15, x - 5.6)))
            punte = np.minimum(punte, np.maximum(np.maximum(np.maximum(np.abs(ub) - 0.088, np.abs(y - yj) - 0.075), np.abs(az - fin) - 0.022), np.maximum(h + 0.15, x - 5.6)))
        s.piu(legno, 0.0, 2.0).piu(punte - 0.004, 0.004, 1.0)
        # i capi: la tavola che segue la falda, col filo d'oro, e la goccia in mezzo
        s.piu(np.maximum(np.maximum(np.abs(x - W) - 0.060, np.abs(h + 0.085) - 0.235), az - D - 0.10) - 0.010, 0.010, 2.0)
        for hh, sp in ((-0.315, 0.036), (0.150, 0.040)):
            s.piu(np.maximum(np.hypot(x - W, h - hh) - sp - 0.034, az - D - 0.12), 0.010, 1.0)
        s.piu(ellissoide(np.stack([x - W, y - Y0 - alza(W) - H + 0.52, z], 1), (0, 0, 0), (0.11, 0.42, 0.25)), 0.010, 1.0)
        # il colmo: due tondini in basso, il muretto coi medaglioni, il cordone in cima
        yc = Y0 + H + su
        s.piu(np.maximum(np.maximum(az - 0.115, np.abs(y - yc - 0.14) - 0.22), x - W + 0.02) - 0.015, 0.02)
        s.piu(np.maximum(np.hypot(az - 0.135, y - yc - 0.015) - 0.075, x - W), 0.012).piu(np.maximum(np.hypot(z, y - yc - 0.395) - 0.112, x - W), 0.015)
        s.piu(np.maximum(np.hypot(az - 0.118, y - yc - 0.292) - 0.030, x - W), 0.006, 1.0)
        km = np.floor(x / 0.93); um = x - (km + 0.5) * 0.93; rm = np.hypot(um, y - yc - 0.170); am = np.arctan2(y - yc - 0.170, um)
        s.piu(np.maximum(rm - 0.090 - 0.018 * np.abs(np.cos(am * 4)), np.maximum(az - 0.155, dentro + 0.3)) - 0.006, 0.006, 1.0)
        # il viticcio
        q = np.stack([x, y - alza(W) - Y0 - H, z], 1)
        s.piu(catena(q, *curva([(W - 0.62, 0.22, 0), (W - 0.16, 0.36, 0), (W + 0.16, 0.74, 0), (W + 0.08, 1.18, 0), (W - 0.28, 1.36, 0), (W - 0.52, 1.14, 0), (W - 0.40, 0.95, 0), (W - 0.24, 1.02, 0)],
                               [0.150, 0.190, 0.185, 0.150, 0.115, 0.085, 0.065, 0.050], 6), 0.02, (1, 1, 0.80)), 0.03, 1.0)
        for da, a_, r in (((W + 0.10, 0.44, 0), (W + 0.47, 0.66, 0), 0.115), ((W + 0.20, 0.82, 0), (W + 0.50, 1.18, 0), 0.115), ((W + 0.02, 1.26, 0), (W + 0.16, 1.66, 0), 0.105)):      # tre foglie a punta sul dorso
            s.piu(capsula(q, V(*da), V(*a_), r, 0.018, (1, 1, 1.7)), 0.025, 1.0)
        s.d = consuma(s.d, p, 0.006, 3.0, 87, 0.0)
        s.d = np.maximum(s.d + 0.055 * np.clip((-x - 0.004) / 0.075, 0, 1), -x - 0.11)          # oltre il mezzo s'infila sotto l'altra metà: niente riga
        d, altro = s.fine(); altro["rupe"] = np.where(altro["rupe"] > 0.5, 1.0, 1.0 - tono); return d, altro
    return scolpita(f, (-0.21, 6.66, -2.34), (6.98, 10.90, 2.34), 0.0530)


def lanterna():
    """La lanterna di pietra delle nicchie: un fiore rovesciato fa da piede, uno aperto regge la camera del lume (sei finestre a petalo, il lume lo mette arena_loto.gd),
    il cappello è un loto che si piega in giù e rialza le punte, con un bocciolo d'oro. Alta 2,9; il mezzo del lume è a 1,90."""
    piede = Fogliolina(0.50, 0.225, ([0, 0.5, 1.0], [10, 36, 80]), 0.045, 0.034); coppa = Fogliolina(0.47, 0.215, ([0, 0.5, 1.0], [74, 46, 14]), 0.05, 0.032)
    tesa = Fogliolina(0.90, 0.350, ([0, 0.30, 0.70, 1.0], [22, 50, 76, 118]), 0.075, 0.036); tesa2 = Fogliolina(0.80, 0.335, ([0, 0.30, 0.70, 1.0], [22, 50, 80, 112]), 0.06, 0.032)
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); s = Pezzi()
        s.piu(scatola(p, (0, 0.06, 0), (0.50, 0.12, 0.50), 0.03)).piu(scatola(p, (0, 0.225, 0), (0.41, 0.055, 0.41), 0.03), 0.012)
        for sf, ra in ((0.0, 0.155), (0.5, 0.125)):
            d, _ = corona_di_foglie(p, 8, piede, ra, 0.665, sf, True); s.piu(d, 0.014)
        s.piu(tornito(p, [(0.26, 0.40), (0.34, 0.33), (0.46, 0.21), (0.62, 0.165)]), 0.01)
        a8, r8, _ = spicchio(p, 8); otto = r8 * np.cos(a8)
        s.piu(np.maximum(otto - 0.158 + 0.022 * np.clip((y - 0.6) / 0.8, 0, 1) + 0.010 * np.exp(-((r8 * np.sin(a8)) / 0.020) ** 2), fra(p, 0.50, 1.50)), 0.012)      # il fusto a otto facce, ognuna col suo solco
        for yy, sp in ((0.700, 0.028), (1.345, 0.026)):
            s.piu(np.hypot(r - 0.160, y - yy) - sp, 0.006, 1.0)
        s.piu(np.hypot(np.maximum(r - 0.150, 0), y - 1.02) - 0.052 - 0.007 * np.cos(np.arctan2(x, z) * 16), 0.016)
        for sf, ra, yy in ((0.0, 0.115, 1.375), (0.5, 0.090, 1.405)):
            d, _ = corona_di_foglie(p, 8, coppa, ra, yy, sf); s.piu(d, 0.012)
        s.piu(tornito(p, [(1.40, 0.15), (1.48, 0.27), (1.56, 0.345), (1.665, 0.355)]), 0.012).piu(np.hypot(r - 0.352, y - 1.655) - 0.022, 0.006, 1.0)
        # la camera del lume: sei facce, sei finestre a petalo col filetto d'oro, una colonnina a ogni angolo
        a6, r6, _ = spicchio(p, 6); q, u = r6 * np.cos(a6), r6 * np.sin(a6); e = np.clip((y - 1.735) / 0.345, 0, 1)
        apre = np.maximum((np.abs(u) - 0.098 * np.where(e < 0.45, 0.80 + 0.20 * np.sin(e / 0.45 * np.pi / 2), np.sqrt(np.clip(1 - ((e - 0.45) / 0.55) ** 2.0, 0, 1)))) * 0.85, np.abs(y - 1.9075) - 0.1725)
        s.piu(np.maximum(np.maximum(np.abs(q - 0.272) - 0.028, np.abs(y - 1.90) - 0.245), -apre), 0.0)
        s.piu(np.maximum(np.abs(apre - 0.012) - 0.011, np.abs(q - 0.303) - 0.011), 0.004, 1.0)
        c6, _, _ = spicchio(p, 6, 0.5); s.piu(np.maximum(np.hypot(r6 * np.sin(c6), r6 * np.cos(c6) - 0.327) - 0.030, np.abs(y - 1.90) - 0.245), 0.006)
        # il cappello: due giri di petali che ricadono, e sotto il loro cuore
        s.piu(tornito(p, [(2.105, 0.33), (2.15, 0.43), (2.21, 0.42), (2.33, 0.27), (2.48, 0.13), (2.64, 0.085)]), 0.012)
        d, orlo = corona_di_foglie(p, 6, tesa2, 0.045, 2.600, 0.5, True); s.piu(d, 0.012)
        d, orlo = corona_di_foglie(p, 6, tesa, 0.050, 2.665, 0.0, True); s.piu(d, 0.012)
        s.piu(np.hypot(r - 0.092, y - 2.655) - 0.030, 0.008, 1.0)
        s.piu(tornito(p, [(2.64, 0.055), (2.70, 0.105), (2.765, 0.115), (2.84, 0.072), (2.93, 0.010)]) + 0.008 * np.exp(-((np.abs((np.arctan2(x, z) * 6 / (2 * np.pi) + 0.5) % 1 - 0.5)) / 0.09) ** 2), 0.008, 1.0)
        s.d = consuma(s.d, p, 0.007, 4.0, 91, 0.0)
        s.d = scheggia(s.d, p, quadrato(0.18, 0.49, 0.49) + quadrato(0.28, 0.40, 0.40), 9, (0.035, 0.085), 92); s.d = np.maximum(s.d, -y - 0.04)
        return s.fine()
    return scolpita(f, (-0.86, -0.08, -0.86), (0.86, 2.98, 0.86), 0.0205)


# ------------------------------------------------------------------ il tamburo e il gong
def tamburo():
    """Il tamburo grande: la pelle guarda +z. Lacca rossa, borchie e anelli dorati, la pelle di un terzo colore; sta su due cavalletti curvi. Il mezzo della pelle è a 2,05."""
    def f(p):
        x, y, z = p.T; c = y - 2.05; r = np.hypot(x, c); s = Pezzi(); az = np.abs(z)
        botte = 1.16 - 0.24 * (z / 0.78) ** 2
        a = np.arctan2(x, c); g = 2 * np.pi / 28; doga = np.abs((a / g + 0.5) % 1 - 0.5) * g * r
        s.piu(np.maximum((r - botte) * 0.93 + 0.012 * np.exp(-(doga / 0.018) ** 2), az - 0.78))
        s.piu(np.maximum(np.abs(r - 0.895) - 0.075, np.abs(az - 0.755) - 0.055) - 0.012, 0.010)                      # l'orlo della pelle
        s.piu(np.maximum(r - 0.90, az - 0.800 - 0.012 * np.exp(-(r / 0.5) ** 2)), 0.0, 2.0)
        for q, rr in ((0.28, 1.145), (0.40, 1.110)):
            s.piu(np.hypot(r - rr, az - q) - 0.028, 0.008, 1.0)
        gb = 2 * np.pi / 40; ab = ((a / gb + 0.5) % 1 - 0.5) * gb
        s.piu(np.sqrt((ab * 0.95) ** 2 + (r - 0.965) ** 2 + (az - 0.70) ** 2) - 0.034, 0.004, 1.0)
        # due anelli coi loro battenti, sui fianchi
        q = np.stack([np.abs(x) - 1.17, c, z], 1)
        s.piu(ellissoide(q, (0, 0.05, 0), (0.07, 0.10, 0.10)), 0.01, 1.0).piu(np.hypot(np.hypot(q[:, 1] + 0.12, q[:, 2]) - 0.15, q[:, 0] - 0.06) - 0.026, 0.008, 1.0)
        # i cavalletti: due piedi per parte che si aprono in un ricciolo, e la culla
        k = np.stack([np.abs(x), y, az], 1)
        s.piu(catena(k, *curva([(0.98, 0.10, 0.62), (0.86, 0.42, 0.56), (0.96, 0.86, 0.50), (1.06, 1.36, 0.46), (0.98, 1.72, 0.44)], [0.115, 0.095, 0.110, 0.095, 0.060], 7), 0.09), 0.015)
        s.piu(catena(k, *curva([(0.98, 0.10, 0.62), (1.18, 0.07, 0.62), (1.34, 0.17, 0.62), (1.28, 0.31, 0.62), (1.18, 0.24, 0.62)], [0.100, 0.085, 0.070, 0.055, 0.045], 7), 0.06), 0.015)
        s.piu(scatola(k, (0, 0.72, 0.52), (0.90, 0.085, 0.075), 0.03), 0.02).piu(scatola(k, (0.90, 0.50, 0), (0.07, 0.08, 0.55), 0.03), 0.02)
        s.piu(np.maximum(np.maximum(np.abs(r - 1.20) - 0.085, c + 0.62), np.abs(az - 0.50) - 0.085) - 0.01, 0.02)
        s.d = consuma(s.d, p, 0.004, 4.0, 14, 0.0)
        return s.fine()
    return scolpita(f, (-1.50, -0.12, -0.95), (1.50, 3.32, 0.95), 0.0295)


def gong():
    """Il gong nel suo telaio laccato: il bronzo (terzo materiale) guarda +z, col mezzo a 1,95; i capi della trave si alzano e finiscono in un bocciolo d'oro."""
    raggio = Fogliolina(0.52, 0.17, ([0, 1.0], [0, 0]), 0.0, 0.020); cima = Fogliolina(0.50, 0.125, ([0, 1.0], [0, 0]), 0.0, 0.050)
    def f(p):
        x, y, z = p.T; q = np.stack([np.abs(x), y, z], 1); az = np.abs(z); s = Pezzi()
        # i montanti sui loro piedi, e le due traverse
        s.piu(tornito(q - V(1.42, 0, 0), [(0.0, 0.10), (0.3, 0.115), (1.6, 0.095), (2.9, 0.10), (3.36, 0.085)]))
        s.piu(scatola(q, (1.42, 0.14, 0), (0.16, 0.16, 0.62), 0.05), 0.02).piu(scatola(q, (1.42, 0.36, 0), (0.13, 0.08, 0.36), 0.05), 0.02)
        s.piu(catena(np.stack([q[:, 0], y, az], 1), *curva([(1.42, 0.22, 0.60), (1.42, 0.30, 0.78), (1.42, 0.45, 0.76), (1.42, 0.42, 0.62)], [0.10, 0.075, 0.055, 0.035], 5), 0.01), 0.02)
        s.piu(scatola(p, (0, 0.62, 0), (1.42, 0.075, 0.065), 0.03), 0.02)
        s.piu(catena(q, *curva([(0.0, 3.13, 0), (0.75, 3.14, 0), (1.42, 3.22, 0), (1.90, 3.46, 0), (2.10, 3.78, 0)], [0.120, 0.120, 0.115, 0.090, 0.055], 6), 0.0, (1, 0.85, 1.15)), 0.02)
        s.piu(ellissoide(q, (2.12, 3.90, 0), (0.085, 0.14, 0.085)), 0.015, 1.0)
        for yy, rr in ((0.56, 0.125), (2.92, 0.118), (0.86, 0.118)):
            s.piu(np.hypot(np.hypot(q[:, 0] - 1.42, z) - rr, y - yy) - 0.030, 0.008, 1.0)
        for gg, l in ((0, 1.0), (32, 0.93), (-32, 0.93), (62, 0.82), (-62, 0.82)):                                   # il fregio in mezzo alla trave: mezzo loto
            c, w = np.cos(np.radians(gg)), np.sin(np.radians(gg)); v = y - 3.16
            d, _ = cima((x * c - v * w) / l, (x * w + v * c) / l, az - 0.035 + 0.02 * abs(gg) / 32); s.piu(d * l, 0.008, 1.0)
        # le corde e il disco
        s.piu(capsula(q, V(0.62, 3.06, 0), V(0.60, 2.86, 0), 0.028, 0.028), 0.0)
        r = np.hypot(x, y - 1.95)
        s.piu(np.maximum(r - 1.06, np.abs(z - 0.02 * np.cos(r * 5)) - 0.045) - 0.010, 0.0, 2.0)
        s.piu(np.hypot(r - 1.055, z) - 0.085, 0.02, 2.0)
        s.piu(ellissoide(np.stack([x, y - 1.95, az], 1), (0, 0, 0.03), (0.27, 0.27, 0.13)), 0.02, 2.0)
        s.piu(np.hypot(r - 0.33, az - 0.05) - 0.022, 0.01, 2.0).piu(np.hypot(r - 0.86, az - 0.05) - 0.018, 0.01, 2.0)
        t = np.stack([x, 0 * x, y - 1.95], 1); a8, r8, _ = spicchio(t, 12)
        d, _ = raggio(np.sin(a8) * r8, np.cos(a8) * r8 - 0.33, az - 0.055); s.piu(d, 0.006, 2.0)
        s.d = consuma(s.d, p, 0.004, 4.0, 15, 0.0)
        return s.fine()
    return scolpita(f, (-2.36, -0.06, -0.95), (2.36, 4.14, 0.95), 0.0275)


FORME = {"petalo": petalo, "petalo_largo": petalo_largo, "petalo_rotto": petalo_rotto, "petalo_punta": petalo_punta, "braciere": braciere, "piedistallo": piedistallo,
        "parapetto": parapetto, "parapetto_rotto": parapetto_rotto, "merlo": merlo, "spalto_a": spalto_a, "spalto_b": spalto_b, "spalto_rotto": spalto_rotto, "testata": testata, "podio": podio,
        "pilastro": pilastro, "architrave": architrave, "tetto": tetto, "lanterna": lanterna,
        "tamburo": tamburo, "gong": gong}
VISTE = {"parapetto": ((0, 12), (0, 0), (35, 25)), "parapetto_rotto": ((0, 12), (25, 25), (205, 25)), "spalto_a": ((0, 22), (40, 30), (180, 20)), "spalto_b": ((0, 22), (40, 30), (-60, 40)),
        "spalto_rotto": ((0, 22), (40, 30), (-40, 30)), "testata": ((60, 14), (90, 0), (20, 25)), "podio": ((0, 12), (35, 25), (90, 10)), "pilastro": ((0, 6), (45, 14), (180, 4)), "architrave": ((0, 2), (30, 10), (0, -25)), "tetto": ((0, 18), (50, 22), (20, -30)), "lanterna": ((0, 8), (30, 35), (15, -12)), "petalo_punta": ((0, 10), (150, 20), (60, -30)), "braciere": ((0, 12), (22, 40), (0, -8)), "tamburo": ((0, 6), (40, 12), (90, 6)), "gong": ((0, 6), (40, 12), (90, 6))}


# ------------------------------------------------------------------ anteprima e file
def leggi(dove):
    """Le forme già scritte, con le loro UV (stesso formato di `scrivi_glb`), per rifarne solo qualcuna."""
    with open(dove, "rb") as fh:
        dati = fh.read()
    lj = struct.unpack("<I", dati[12:16])[0]; g = json.loads(dati[20:20 + lj]); buf = dati[28 + lj:]
    def prendi(i):
        a = g["accessors"][i]; o = g["bufferViews"][a["bufferView"]]["byteOffset"]
        tipo, n = {5126: "<f4", 5121: np.uint8, 5123: "<u2"}[a["componentType"]], {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(buf, tipo, a["count"] * n, o).reshape(-1, n)
    fatte = {}
    for m in g["meshes"]:
        q = m["primitives"][0]; at = q["attributes"]
        forma = (prendi(at["POSITION"]).astype(float), prendi(at["NORMAL"]).astype(float), prendi(at["COLOR_0"]) / 255.0, prendi(q["indices"]).reshape(-1, 3).astype(np.int64))
        fatte[m["name"]] = forma + ((prendi(at["TEXCOORD_0"]).astype(float),) if "TEXCOORD_0" in at else ())
    return fatte


def _una(chi):
    nome, dove = chi
    forma = FORME[nome]()
    p = forma[0]
    print("%-16s %6d vertici %6d triangoli   da %s a %s" % (nome, len(p), len(forma[3]), np.round(p.min(0), 2), np.round(p.max(0), 2)), flush=True)
    if dove:
        foto(dove, nome, forma, 700, VISTE.get(nome, ((0, 6), (55, 14), (180, 10))), (168, 92, 78) if nome.startswith("petalo") else (150, 146, 156))
    return forma


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--insieme", type=int, default=2)
    a.add_argument("--dentro", action="store_true", help="con --solo: rifà quelle dette dentro il file che c'è già")
    o = a.parse_args()
    nomi = [x for x in o.solo.split(",") if x] or list(FORME)
    with multiprocessing.Pool(max(1, o.insieme)) as squadra:
        fatte = dict(zip(nomi, squadra.map(_una, [(n, o.foto) for n in nomi], chunksize=1)))
    if o.solo and not o.dentro:
        return
    if o.dentro and os.path.exists(USCITA):
        vecchie = leggi(USCITA); vecchie.update(fatte); fatte = {n: vecchie[n] for n in FORME if n in vecchie}
    scrivi_glb(USCITA, fatte)
    print("scritto", os.path.normpath(USCITA), os.path.getsize(USCITA) // 1024, "KB")


if __name__ == "__main__":
    main()
