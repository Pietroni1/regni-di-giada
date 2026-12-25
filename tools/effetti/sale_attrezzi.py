#!/usr/bin/env python3
"""Attrezzi per scolpire le sale delle Prove (li usa sale_cripta.py). Il mestiere è quello di statue.py e di rada.py; in più:

  - `Forma`     la scultura che cresce, ma ogni volume si calcola solo dove può contare (ha una sfera che lo contiene): una nicchia con tre figure
                sono centinaia di volumi, e calcolarli tutti dappertutto prendeva un quarto d'ora;
  - `Griglia`   la stessa forma vista alla buona, a cubetti: ci si cammina dentro in fretta per sapere chi fa ombra a chi;
  - `cuoci`     la luce del lume che il pezzo ha con sé: per ogni punto quanto lo vede (l'ombra, col bordo morbido di una fiamma grossa) e quanta gliene
                torna dal resto. Va nelle UV: il gioco ci mette solo il colore della fiamma e il suo tremare, e non costa una luce;
  - `foto`      l'anteprima coi colori delle materie e col lume acceso: quello che si vedrà, più o meno, prima ancora di aprire Godot.

Sette materie (`Forma.m`): 0 pietra · 1 metallo · 2 cera · 3 luce (carta di lanterna, stoppino) · 4 stoffa · 5 carne di alabastro (volti e mani) · 6 veste (la seconda stoffa).
Nei colori dei vertici: R quanta luce arriva nelle pieghe, G = 0 metallo, B spigolo, A = 0 cera; G e A insieme a zero: luce. UV: x quanto vede il lume, y quanta luce
gli torna. UV2: x stoffa, y alabastro; tutte e due: la veste. Le legge godot/shader/sala_scolpita.gdshader.
"""
import json, os, struct, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, curva, fondi, giro, togli  # noqa: E402
from rada import raddrizza, snellisci, tieni_interi  # noqa: E402
from statue import liscio, rumore, specchia  # noqa: E402

PIETRA, METALLO, CERA, LUCE, STOFFA, CARNE, VESTE = range(7)
QUANTO_CONTA = np.array((0.75, 1.3, 1.5, 1.0, 1.8, 2.0, 1.7))        # dove si tengono i triangoli: più nelle stoffe, nei volti e nella cera che nella pietra del muro
LONTANO = 0.34                                           # oltre questi metri (del pezzo) basta sapere «almeno tanto»


# ------------------------------------------------------------------ la scultura che cresce
class Forma:
    """`p` i punti; `q` gli stessi con x ribaltata (metà destra e sinistra uguali: `due=True`)."""
    def __init__(self, p, unita=1.0, solo=None, tranne=None):
        self.solo, self.tranne = solo, tranne            # una materia sola, o tutte meno una: `pelle` fa un guscio per materia
        self.p = p; self.q = specchia(p); self.d = np.full(len(p), 9.0); self.m = np.zeros(len(p), np.int8); self.lontano = LONTANO / unita

    # c, r: la sfera che contiene il volume (con le sue pieghe). f: i punti → la distanza.
    def piu(self, f, c, r, k=0.0, m=None, due=False, onda=None):
        m = PIETRA if m is None else m
        if onda is not None:
            liscia = f; f = lambda p: liscia(p) - onda(p)
        if (self.solo is not None and m != self.solo) or (self.tranne is not None and m == self.tranne):
            return self
        p = self.q if due else self.p
        largo = np.linalg.norm(p - V(*c), axis=1) - r * 1.04
        lontani = largo > self.lontano
        self.d = np.where(lontani, np.minimum(self.d, largo), self.d)
        qui = np.where(~lontani & (largo < self.d + k))[0]
        if len(qui):
            b = f(p[qui]); a = self.d[qui]; self.m[qui] = np.where(b < a, m, self.m[qui]); self.d[qui] = fondi(a, b, k)
        return self

    def meno(self, f, c, r, k=0.0, m=None, due=False):
        p = self.q if due else self.p
        largo = np.linalg.norm(p - V(*c), axis=1) - r * 1.04
        qui = np.where(largo < k + np.maximum(-self.d, 0) + 0.002)[0]
        if len(qui):
            b = f(p[qui]); a = self.d[qui]
            if m is not None:
                self.m[qui] = np.where(-b > a, m, self.m[qui])
            self.d[qui] = togli(a, b, k)
        return self

    # ---- i volumi di tutti i giorni
    def cap(self, a, b, ra, rb, k=0.0, m=None, due=False, sch=None, onda=None, togli=False):
        return self.cat([a, b], [ra, rb], k, m, due, sch, onda, 0.0, togli)

    def cat(self, punti, raggi, k=0.0, m=None, due=False, sch=None, onda=None, dentro=0.0, togli=False):
        """Una catena di capsule. `sch` schiaccia gli assi (>1 = più sottile); `onda(q)`: le pieghe, in metri; `dentro`: quanto si raccordano fra loro."""
        w = np.array(punti, float); rr = np.array(raggi, float); c = (w.min(0) + w.max(0)) / 2
        r = (np.linalg.norm(w - c, axis=1) + rr / (1.0 if sch is None else min(sch))).max() + (0.03 if onda is not None else 0.0)
        def f(p):
            s = V(1, 1, 1) if sch is None else V(*sch); ps = p * s; ws = w * s; d = None
            for i in range(len(ws) - 1):
                a, ab = ws[i], ws[i + 1] - ws[i]; t = np.clip(((ps - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
                b = np.linalg.norm(ps - a - t[:, None] * ab, axis=1) - (rr[i] + (rr[i + 1] - rr[i]) * t); d = b if d is None else fondi(d, b, dentro)
            return d - onda(p) if onda is not None else d
        return (self.meno if togli else self.piu)(f, c, r, k, m, due)

    def cur(self, punti, raggi, k=0.0, m=None, due=False, n=3, **altro):
        return self.cat(*curva(punti, raggi, n), k, m, due, **altro)

    def ell(self, c, r, k=0.0, m=None, due=False, gira=None, onda=None, togli=False):
        r = V(*r)
        def f(p):
            w = p - V(*c); w = w if gira is None else w @ gira
            k0 = np.linalg.norm(w / r, axis=1); d = k0 * (k0 - 1.0) / np.maximum(np.linalg.norm(w / (r * r), axis=1), 1e-9)
            return d - onda(p) if onda is not None else d
        return (self.meno if togli else self.piu)(f, c, r.max() + (0.03 if onda is not None else 0.0), k, m, due)

    def sca(self, c, mezzo, tondo=0.01, k=0.0, m=None, due=False, gira=None, onda=None, togli=False):
        h = V(*mezzo)
        def f(p):
            w = p - V(*c); w = np.abs(w if gira is None else w @ gira) - (h - tondo)
            d = np.linalg.norm(np.maximum(w, 0), axis=1) + np.minimum(w.max(1), 0) - tondo
            return d - onda(p) if onda is not None else d
        return (self.meno if togli else self.piu)(f, c, np.linalg.norm(h) + (0.03 if onda is not None else 0.0), k, m, due)

    def ane(self, c, asse, r, sp, k=0.0, m=PIETRA, due=False, sch=1.0, gira=None):
        """Un anello attorno a un asse; `sch`: l'ellisse, quanto è più corto il secondo raggio."""
        altri = [i for i in range(3) if i != asse]
        def f(p):
            w = p - V(*c); w = w if gira is None else w @ gira
            return np.hypot(np.hypot(w[:, altri[0]], w[:, altri[1]] / sch) - r, w[:, asse]) - sp
        return self.piu(f, c, r * max(1.0, sch) + sp, k, m, due)

    def metti(self, fa, base, c, r, k=0.0):
        """Una figura intera scolpita nelle sue misure: `base` = (giro 3×3, dove, scala), `c` e `r` la sfera che la contiene, nelle sue misure."""
        R, o, s = base; o = V(*o); cm = o + s * (R @ V(*c)); largo = np.linalg.norm(self.p - cm, axis=1) - r * s * 1.04; lontani = largo > self.lontano
        self.d = np.where(lontani, np.minimum(self.d, largo), self.d)
        qui = np.where(~lontani & (largo < self.d + k))[0]
        if len(qui):
            g = Forma((self.p[qui] - o) @ R / s, s, self.solo, self.tranne); fa(g); b = g.d * s; a = self.d[qui]
            self.m[qui] = np.where(b < a, g.m, self.m[qui]); self.d[qui] = fondi(a, b, k)
        return self


class Registro(Forma):
    """Non scolpisce: segna di che materie è fatta una forma."""
    def __init__(self):
        Forma.__init__(self, np.zeros((1, 3)) + 60.0); self.usate = set()

    def piu(self, f, c, r, k=0.0, m=None, due=False, onda=None):
        self.usate.add(PIETRA if m is None else int(m)); return self

    def meno(self, *_, **__):
        return self

    def metti(self, fa, base, c, r, k=0.0):
        fa(self); return self


def base(dove=(0, 0, 0), yaw=0.0, china=0.0, piega=0.0, scala=1.0):
    """Come sta una figura: girata (yaw), chinata in avanti (china), piegata di lato (piega), gradi."""
    return giro(1, yaw) @ giro(0, china) @ giro(2, piega), V(*dove), scala


def dentro_a(b, g):
    """La base di un pezzo `g` messo dentro un altro `b`."""
    return b[0] @ g[0], b[1] + b[2] * (b[0] @ g[1]), b[2] * g[2]


# ------------------------------------------------------------------ pieghe
def solchi(a, quante, seme=0, storto=0.5, y=None):
    """Pieghe di stoffa attorno a un corpo: creste larghe e tonde, valli strette e fonde, mai uguali. Fra -1 e 1."""
    w = np.stack([np.cos(a) * 1.9, np.zeros_like(a) if y is None else y * 0.55, np.sin(a) * 1.9], 1)
    f = a * quante + storto * 6.0 * (rumore(w + 7.0, 1.0, seme) - 0.5) * 2
    forte = 0.45 + 1.1 * rumore(w + 3.0, 1.3, seme + 7)
    return (1.0 - 2.0 * (1.0 - np.abs(np.sin(f * 0.5))) ** 2.2) * forte


# ------------------------------------------------------------------ dalla formula alla pelle
def pelle(fa, mn, mx, passo, triangoli=0, luce=(0.02, 0.06, 0.15), spigolo=1.6, intera=30, unita=1.0, lato=8, margine=1.5, peso=None, butta=None):
    """`fa(Forma)` scolpisce; esce (punti, normali, materie, facce, pieghe, spigoli). `peso(punti)`: quanto contano, quando si tolgono i triangoli.
    Ogni materia è un guscio suo, che entra in quelli degli altri: il confine fra la cera e la pietra è dove le due forme si toccano davvero, tondo e netto. Con una pelle sola, e la materia scritta nei
    vertici, il confine correva a zig zag sui triangoli e la cera pareva carta strappata. `butta(centri)`: le facce che nessuno vedrà mai, da togliere prima di ogni altro conto."""
    from rada import rada
    chi = Registro(); fa(chi); gusci = []; kk = V((1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1))
    def valuta(q, **quale):
        r = []
        for i in range(0, len(q), 200000):
            g = Forma(q[i:i + 200000], unita, **quale); fa(g); r.append(g.d)
        return np.concatenate(r)
    for m in sorted(chi.usate):
        mia = lambda q: valuta(q, solo=m); pende = lambda q, e: sum(kk[i] * mia(q + e * kk[i])[:, None] for i in range(4)) / (4 * e)
        pm = passo * (1.3 if m == PIETRA else 1.0)                                  # la pietra è liscia: le basta una griglia più larga
        try:
            p, fac = rada(lambda q: (mia(q), {}), mn, mx, pm, lato, margine)
        except ValueError:
            continue
        if intera:
            p, fac = tieni_interi(p, fac, intera)
        if butta is not None and len(fac):
            fac = fac[~butta(p[fac].mean(1))]; usati = np.unique(fac); nuovo = -np.ones(len(p), np.int64); nuovo[usati] = np.arange(len(usati)); p, fac = p[usati], nuovo[fac]
        casa = p.copy()
        for _ in range(2):
            g = pende(p, pm * 0.35); p = p - (mia(p) / np.maximum((g * g).sum(1), 0.05))[:, None] * g; p = casa + np.clip(p - casa, -pm * 0.6, pm * 0.6)
        if not len(fac):
            continue
        n = pende(p, passo * 0.5); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]; fn = np.cross(p[fac[:, 1]] - p[fac[:, 0]], p[fac[:, 2]] - p[fac[:, 0]])
        if ((fn * n[fac].mean(1)).sum(1) < 0).mean() > 0.5:
            fac = fac[:, ::-1].copy()
        spig = np.clip(1.25 + 1.25 * mia(p - n * passo * spigolo) / (passo * spigolo), 0, 1); sotto = valuta(p, tranne=m) if len(chi.usate) > 1 else np.full(len(p), 9.0); piega = np.clip(sotto / luce[1], 0.0, 1.0); gusci.append([p, n, np.full(len(p), m), fac, piega, spig, sotto])
    conta = np.cumsum([0] + [len(g[0]) for g in gusci]); p, n, m, piega, spig, sotto = [np.concatenate([g[i] for g in gusci]) for i in (0, 1, 2, 4, 5, 6)]; fac = np.concatenate([g[3] + k for g, k in zip(gusci, conta)])
    if triangoli and len(fac) > triangoli:                                          # si snelliscono tutti insieme, e ciò che sta dentro agli altri conta quasi niente
        w = np.where(sotto < -passo * 0.8, 0.02, QUANTO_CONTA[m]) * (1.0 if peso is None else peso(p)); quanti = triangoli
        for _ in range(3):
            tieni, f2 = snellisci(p, n, piega[:, None] * 0.6, fac, quanti, importa=w); visti = (~(sotto[tieni][f2] < 0).all(1)).sum()
            if visti > triangoli * 0.90 or quanti > triangoli * 1.7:
                break
            quanti = int(quanti * min(1.5, triangoli / max(visti, 1)))
        fac = f2; n = raddrizza(p[tieni], n[tieni], fac, 0.75); p, m, piega, spig, sotto = p[tieni], m[tieni], piega[tieni], spig[tieni], sotto[tieni]
    # via quello che sta dentro alle altre materie. Non bastano i tre vertici: la carta di una lanterna li ha tutti e tre dentro ai montanti, e in mezzo si vede
    dubbi = np.flatnonzero((sotto[fac] < 0).all(1)); a, b, c = [p[fac[dubbi, i]] for i in range(3)]; mezzi = np.stack([(a + b + c) / 3, (a + b) / 2, (b + c) / 2, (c + a) / 2], 1); via = np.zeros(len(dubbi), bool)
    for k in chi.usate:
        qui = np.flatnonzero(m[fac[dubbi, 0]] == k)
        if len(qui):
            via[qui] = (valuta(mezzi[qui].reshape(-1, 3), tranne=k).reshape(-1, 4) < 0).all(1)
    fac = np.delete(fac, dubbi[via], 0); usati = np.unique(fac); nuovo = -np.ones(len(p), np.int64); nuovo[usati] = np.arange(len(usati))
    p, n = p[usati], n[usati]; piega = sum(w * np.clip(valuta(p + n * h) / h, 0, 1) for h, w in zip(luce, (0.36, 0.34, 0.30))); return [p, n, m[usati], nuovo[fac], piega, spig[usati]]


def posa(fa, punti, verso=(0, 0, -1), da=1.2, passi=60, unita=1.0):
    """Dove si tocca la forma andandole incontro lungo `verso`: per colarci sopra la cera, posarci una candela. I punti che la mancano restano dov'erano."""
    v = V(*verso); v = v / np.linalg.norm(v); w = np.array(punti, float); q = w - v * da
    for _ in range(passi):
        g = Forma(q, unita); fa(g); q = q + v * np.maximum(g.d, 0.0)[:, None] * 0.85
    g = Forma(q, unita); fa(g); return np.where((g.d < 0.02)[:, None], q, w)


def tubo(punti, raggi, m, lati=5, giri=3, piega=0.85, chiuso=False):
    """Un filo, una catena, un ferro sottile: la rete la si fa a mano, senza griglia (pochi triangoli, e sottile quanto si vuole). Si unisce alle altre pelli prima di cuocere la luce."""
    p, r = curva(punti, raggi, giri) if giri > 1 else (punti, raggi); p = np.array(p, float); r = np.array(r, float); k = len(p)
    d = np.gradient(p, axis=0); d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]; u = np.cross(d[0], V(0, 1, 0) if abs(d[0][1]) < 0.9 else V(1, 0, 0)); g = np.linspace(0, 2 * np.pi, lati, endpoint=False); P, N = [], []
    for i in range(k):
        u = u - d[i] * (u @ d[i]); u /= max(np.linalg.norm(u), 1e-9); w = np.cross(d[i], u); q = np.cos(g)[:, None] * u + np.sin(g)[:, None] * w; P.append(p[i] + q * r[i]); N.append(q)
    f = []
    for i in range(k - 1):
        for j in range(lati):
            a, b, c, e = i * lati + j, i * lati + (j + 1) % lati, (i + 1) * lati + j, (i + 1) * lati + (j + 1) % lati; f += [(a, b, e), (a, e, c)]
    P, N = np.concatenate(P), np.concatenate(N); n = len(P); return [P, N, np.full(n, m), np.array(f, np.int64), np.full(n, float(piega)), np.full(n, 0.55)]


def borchia(dove, verso, r, m, alta=0.6, lati=7):
    """La testa di un chiodo: una cupolina appoggiata, che guarda verso `verso`."""
    v = V(*verso); v = v / np.linalg.norm(v); u = np.cross(v, V(0, 1, 0) if abs(v[1]) < 0.9 else V(1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(v, u); P, N = [], []; g = np.linspace(0, 2 * np.pi, lati, endpoint=False)
    for q, h in ((1.0, 0.0), (0.72, 0.72)):
        for a in g:
            e = np.cos(a) * u + np.sin(a) * w; P.append(V(*dove) + e * r * q + v * r * alta * h); N.append((e * (0.9 if h == 0 else 0.55) + v * (0.35 if h == 0 else 0.85)))
    P.append(V(*dove) + v * r * alta); N.append(v); f = []
    for j in range(lati):
        k = (j + 1) % lati; f += [(j, k, lati + k), (j, lati + k, lati + j), (lati + j, lati + k, 2 * lati)]
    N = np.array(N); N /= np.linalg.norm(N, axis=1)[:, None]; n = len(P); return [np.array(P), N, np.full(n, m), np.array(f, np.int64), np.full(n, 0.80), np.full(n, 0.7)]


def tornito(dove, profilo, m, lati=12, costole=False, fondo=1.0, piega=0.92, spigolo=0.55):
    """Un pezzo fatto al tornio: `profilo` = [(altezza, raggio)…] dal basso in alto (un punto ripetuto fa uno spigolo vivo). `costole`: gli spicchi della carta tesa. `fondo`: quanto è più lungo
    in profondità. Liscio quanto si vuole con pochi triangoli."""
    y, r = (np.array([q[i] for q in profilo], float) for i in (0, 1)); k = len(y); g = np.linspace(0, 2 * np.pi, lati, endpoint=False); sn, cs = np.sin(g), np.cos(g); dy, dr = np.diff(y), np.diff(r); l = np.hypot(dy, dr); vivo = l > 1e-9
    seg = np.stack([dy, -dr], 1) / np.maximum(l, 1e-9)[:, None] * vivo[:, None]; n = np.zeros((k, 2)); n[:-1] += seg; n[1:] += seg; n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    q = 1.0 - (0.055 * (np.arange(lati) % 2) if costole else np.zeros(lati)); P = np.stack([r[:, None] * q * sn, np.repeat(y[:, None], lati, 1), r[:, None] * q * cs * fondo], 2).reshape(-1, 3) + V(*dove)
    N = np.stack([n[:, :1] * sn, np.repeat(n[:, 1:], lati, 1), n[:, :1] * cs / fondo], 2).reshape(-1, 3); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; F = []
    for i in range(k - 1):
        if vivo[i]:
            for j in range(lati):
                a, b = i * lati + j, i * lati + (j + 1) % lati
                if r[i + 1] > 1e-6:
                    F.append((a, b + lati, a + lati))
                if r[i] > 1e-6:
                    F.append((a, b, b + lati))
    R = np.full(k * lati, float(piega)) * np.tile(np.where(np.arange(lati) % 2, 0.62, 1.0) if costole else np.ones(lati), k); return [P, N, np.full(k * lati, m), np.array(F, np.int64), R, np.full(k * lati, float(spigolo))]


def uovo(c, r, m, gira=None, lati=8, fette=5, piega=0.88, spigolo=0.5):
    """Un ellissoide fatto a mano: `r` i tre raggi, `gira` come sta."""
    a = np.linspace(-np.pi / 2, np.pi / 2, fette + 1); q = tornito((0, 0, 0), [(np.sin(k), max(np.cos(k), 0.0)) for k in a], m, lati, piega=piega, spigolo=spigolo); r = V(*r); g = np.eye(3) if gira is None else gira
    n = q[1] / r; n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]; return [V(*c) + (q[0] * r) @ g.T, n @ g.T] + q[2:]


def dito(punti, raggi, m, lati=5, giri=2):
    """Un tubo che si chiude tondo in punta."""
    p, r = curva(punti, raggi, giri) if giri > 1 else (punti, raggi); p = [V(*q) for q in p]; r = list(r); v = p[-1] - p[-2]; v = v / np.linalg.norm(v); a, k = p[-1], r[-1]; return tubo(p + [a + v * k * 0.60, a + v * k * 0.95], r + [k * 0.78, k * 0.22], m, lati, 1, 0.9)


def spigola(q, gradi=40.0):
    """Le normali da capo: lisce dove le facce si incontrano quasi in piano, nette dove l'angolo passa `gradi`."""
    p, _, m, f, a, b = q; e = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); buone = np.linalg.norm(e, axis=1) > 1e-12; f, e = f[buone], e[buone]; u = e / np.linalg.norm(e, axis=1)[:, None]
    _, posto = np.unique(np.round(p, 5), axis=0, return_inverse=True); posto = posto.reshape(-1); vicine = {}
    for i, t in enumerate(f):
        for k in t:
            vicine.setdefault(posto[k], []).append(i)
    soglia = np.cos(np.radians(gradi)); fatti, P, N, M, A, B, F = {}, [], [], [], [], [], []
    for i, t in enumerate(f):
        riga = []
        for k in t:
            v = np.array(vicine[posto[k]]); v = v[u[v] @ u[i] > soglia]; n = e[v].sum(0); n = n / np.linalg.norm(n); chi = (int(posto[k]), int(m[k]), tuple(np.round(n, 2)))
            if chi not in fatti:
                fatti[chi] = len(P); P.append(p[k]); N.append(n); M.append(m[k]); A.append(a[k]); B.append(b[k])
            riga.append(fatti[chi])
        F.append(riga)
    return [np.array(P), np.array(N), np.array(M), np.array(F, np.int64), np.array(A), np.array(B)]


def piastre(punto, file, colonne, m=None, alza=0.012, colmo=0.006, sotto=1.32, sfalsa=True):
    """Le lamelle di una corazza, una per una: `punto(u, v)` → (posizione, normale) sulla superficie (u da 0 a 1 di traverso, da sinistra a destra di chi guarda; v dall'alto in basso). Ognuna copre
    quella sotto, sta sollevata in fondo, ha il bordo tondo e una costola in mezzo."""
    P, N, F, R, B = [], [], [], [], []; m = METALLO if m is None else m
    for i in range(file):
        for j in range(colonne - (1 if sfalsa and i % 2 else 0)):
            u = (j + 0.5 + (0.5 if sfalsa and i % 2 else 0.0)) / colonne; me = 0.485 / colonne; v0, dv = i / file, sotto / file; w = len(P); a, b = punto(u - me, v0)[0], punto(u + me, v0)[0]; t = (b - a) / max(np.linalg.norm(b - a), 1e-9)
            for riga, (q, su, ri, bo) in enumerate(((0.0, 0.10, 0.34, 0.35), (0.62, 0.70, 0.86, 0.55), (0.86, 1.0, 1.0, 0.80))):
                for lato in (-1, 0, 1):
                    p, n = punto(u + lato * me, min(v0 + dv * (q + (0.14 if riga == 2 and lato == 0 else 0.0)), 1.06)); P.append(p + n * (alza * su + (colmo if lato == 0 else 0.0))); z = n + t * 0.42 * lato + V(0, -0.10 * (riga == 2), 0); N.append(z / np.linalg.norm(z)); R.append(ri); B.append(bo if lato else min(bo + 0.12, 0.95))
            for r in (0, 3):
                for k in (0, 1):
                    a, b, d, e = w + r + k, w + r + k + 1, w + r + k + 3, w + r + k + 4; F += [(a, d, e), (a, e, b)]
    k = len(P); return [np.array(P), np.array(N), np.full(k, m), np.array(F, np.int64), np.array(R), np.array(B)]


def sposta(q, b):
    """Una pelle già fatta, messa dove dice la base."""
    R, o, s = b; f = q[3] if np.linalg.det(R) > 0 else q[3][:, ::-1].copy(); return [o + s * (q[0] @ R.T), q[1] @ R.T, q[2], f, q[4], q[5]]


def unite(*tutte):
    conta = np.cumsum([0] + [len(q[0]) for q in tutte])
    return [np.concatenate([q[i] for q in tutte]) for i in range(3)] + [np.concatenate([q[3] + k for q, k in zip(tutte, conta)])] + [np.concatenate([q[i] for q in tutte]) for i in (4, 5)]


def taglia(q, tieni):
    """Butta i triangoli che non servono (`tieni`: dai centri delle facce, e se le chiede dalle loro normali, a vero o falso)."""
    p, n, m, f, a, b = q
    if tieni.__code__.co_argcount == 1:
        f = f[tieni(p[f].mean(1))]
    else:
        fn = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); fn /= np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None]; f = f[tieni(p[f].mean(1), fn)]
    usati = np.unique(f); nuovo = -np.ones(len(p), np.int64); nuovo[usati] = np.arange(len(usati))
    return [p[usati], n[usati], m[usati], nuovo[f], a[usati], b[usati]]


# ------------------------------------------------------------------ la luce cotta
class Griglia:
    def __init__(self, fa, mn, mx, passo):
        self.mn, self.passo = V(*mn), passo; self.n = np.ceil((V(*mx) - self.mn) / passo).astype(int) + 1
        assi = [self.mn[i] + passo * np.arange(self.n[i]) for i in range(3)]; g = np.stack(np.meshgrid(*assi, indexing="ij"), -1).reshape(-1, 3); d = []
        for i in range(0, len(g), 200000):
            f = Forma(g[i:i + 200000]); fa(f); d.append(f.d.astype(np.float32))
        self.d = np.concatenate(d); self.sx, self.sy = self.n[1] * self.n[2], self.n[2]

    def __call__(self, p):
        u = (p - self.mn) / self.passo; dentro = np.clip(u, 0, self.n - 1.001); fuori = np.linalg.norm((u - dentro), axis=1) * self.passo
        i = dentro.astype(np.int64); t = dentro - i; k = i[:, 0] * self.sx + i[:, 1] * self.sy + i[:, 2]; d = self.d; x, y, z = t.T; r = 0.0
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1):
                    r = r + d[k + a * self.sx + b * self.sy + c] * (x if a else 1 - x) * (y if b else 1 - y) * (z if c else 1 - z)
        return r + fuori


def vede(g, p, dove, raggio, passi=30):
    """Quanto un punto vede un lume grosso `raggio` metri (0-1, col bordo d'ombra che si allarga)."""
    v = V(*dove) - p; tutta = np.linalg.norm(v, axis=1); v = v / np.maximum(tutta, 1e-6)[:, None]; fino = np.maximum(tutta - raggio * 1.25, 0.0)
    t = np.full(len(p), g.passo * 0.7); r = np.ones(len(p)); vivi = np.where(t < fino)[0]
    for _ in range(passi):
        if not len(vivi):
            break
        h = g(p[vivi] + v[vivi] * t[vivi, None]); largo = raggio * t[vivi] / np.maximum(tutta[vivi], 1e-3) + g.passo * 0.35
        r[vivi] = np.minimum(r[vivi], 0.5 + 0.5 * h / largo); t[vivi] += np.clip(h * 0.8, g.passo * 0.6, 0.35)
        vivi = vivi[(r[vivi] > 0.0) & (t[vivi] < fino[vivi])]
    return liscio(0.0, 1.0, np.clip(r, 0, 1))


def forza(dist, raggio):
    """Come cala la luce di un lume: la stessa formula sta in sala_scolpita.gdshader."""
    w = np.clip(1.0 - (dist / raggio) ** 2, 0, 1); return w * w / (1.0 + (dist / (0.30 * raggio)) ** 2)


def _sfera(n, seme=0):
    k = np.arange(n) + 0.5; f = np.arccos(1 - 2 * k / n); t = np.pi * (1 + 5 ** 0.5) * k + seme; return np.stack([np.sin(f) * np.cos(t), np.cos(f), np.sin(f) * np.sin(t)], 1)


def cuoci(q, fa, lumi, mn, mx, passo=0.03, raggi=40, aria=0.8, terra=None, vela=0.0):
    """Le UV della pelle `q`: x quanto vede i lumi, y quanta luce le torna dalle altre facce; e nelle pieghe anche il buio delle cavità grandi (`aria` metri).
    `lumi`: [(x, y, z, raggio di luce, grossezza della fiamma)…]. `terra`: altezza del pavimento, che rimanda anche lui."""
    p, n, m, fac, piega, spig = q; g = Griglia(fa, mn, mx, passo); pp = p + n * passo * 1.2
    som = np.zeros(len(p)); tot = np.zeros(len(p))
    for x, y, z, rl, gr in lumi:
        v = V(x, y, z) - p; dist = np.linalg.norm(v, axis=1); cosa = np.clip((v * n).sum(1) / np.maximum(dist, 1e-6) * 0.85 + 0.15, 0.02, 1); e = cosa * forza(dist, rl) + 1e-6
        som += e * vede(g, pp, (x, y, z), gr); tot += e
    vis = som / tot
    # quello che torna: da ogni punto si guarda attorno, e dove si va a sbattere si conta la luce che c'è
    torna = np.zeros(len(p)); cielo = np.zeros(len(p)); dirs = _sfera(raggi)
    for j, u in enumerate(dirs):
        c = n @ u; vivi = np.where(c > 0.05)[0]; t = np.full(len(vivi), passo * 1.2); fermi = np.zeros(len(vivi), bool); lib = np.ones(len(vivi)); corre = np.arange(len(vivi))
        for _ in range(16):
            if not len(corre):
                break
            h = g(p[vivi[corre]] + u * t[corre, None]); colpo = h < passo * 0.45; fermi[corre[colpo]] = True; lib[corre[colpo]] = np.minimum(1.0, t[corre[colpo]] / aria)
            t[corre] += np.maximum(h * 0.9, passo * 0.6); corre = corre[~colpo & (t[corre] < 2.6)]
        cielo[vivi] += c[vivi] * lib; w = np.where(fermi)[0]
        if len(w):
            a = p[vivi[w]] + u * (t[w] - passo * 1.0)[:, None]; e = np.zeros(len(w))
            for x, y, z, rl, gr in lumi:
                L = V(x, y, z); dist = np.linalg.norm(L - a, axis=1); e += forza(dist, rl) * vede(g, a, (x, y, z), gr, 12)
            torna[vivi[w]] += c[vivi[w]] * e
    peso = np.maximum(sum(np.clip(n @ u, 0, None) * ((n @ u) > 0.05) for u in dirs), 1e-6)
    torna = np.clip(torna / peso, 0, 1); cielo = cielo / peso
    piega = piega * (0.25 + 0.75 * np.clip(cielo * 1.15, 0, 1))
    return [p, n, m, fac, piega, spig, np.stack([vis, torna], 1)]


# ------------------------------------------------------------------ il file
def scrivi(dove, forme):
    """Come `scrivi_glb`, con le due UV e le normali a sedici bit (un terzo di peso in meno sui vertici; Godot le legge). `forme`: nome → pelle cotta."""
    buf = bytearray(); viste = []; acc = []; mesh = []; nodi = []
    def metti(dati, tipo, comp, bersaglio, limiti=None, normale=False, salto=0):
        while len(buf) % 4:
            buf.append(0)
        b = dati.tobytes(); viste.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), "target": bersaglio, **({"byteStride": salto} if salto else {})}); buf.extend(b)
        a = {"bufferView": len(viste) - 1, "componentType": comp, "count": len(dati) if dati.ndim > 1 else dati.size, "type": tipo}
        if limiti is not None:
            a["min"], a["max"] = [[float(x) for x in q] for q in limiti]
        if normale:
            a["normalized"] = True
        acc.append(a); return len(acc) - 1
    for nome, q in forme.items():
        p, n, c, uv, uv2, f = impacca(q) if len(q) in (7, 8) else q
        pf = p.astype("<f4"); sedici = lambda u: np.round(np.clip(u, 0, 1) * 65535).astype("<u2")
        attr = {"POSITION": metti(pf, "VEC3", 5126, 34962, (pf.min(0), pf.max(0))), "NORMAL": metti(np.round(np.clip(np.concatenate([n, 0 * n[:, :1]], 1), -1, 1) * 32767).astype("<i2"), "VEC3", 5122, 34962, None, True, 8),
                "COLOR_0": metti(np.round(np.clip(c, 0, 1) * 255).astype(np.uint8), "VEC4", 5121, 34962, None, True),
                "TEXCOORD_0": metti(sedici(uv), "VEC2", 5123, 34962, None, True), "TEXCOORD_1": metti(np.round(np.clip(np.concatenate([uv2, 0 * uv2], 1), 0, 1) * 255).astype(np.uint8), "VEC2", 5121, 34962, None, True, 4)}
        assert len(p) < 65535, nome
        mesh.append({"name": nome, "primitives": [{"attributes": attr, "indices": metti(f.reshape(-1).astype("<u2"), "SCALAR", 5123, 34963)}]}); nodi.append({"name": nome, "mesh": len(mesh) - 1})
    while len(buf) % 4:
        buf.append(0)
    j = json.dumps({"asset": {"version": "2.0", "generator": "sale_attrezzi.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodi)))}], "nodes": nodi, "meshes": mesh, "accessors": acc,
                    "bufferViews": viste, "buffers": [{"byteLength": len(buf)}]}, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    with open(dove + ".nuovo", "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(buf))); fh.write(struct.pack("<II", len(j), 0x4E4F534A) + j); fh.write(struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
    os.replace(dove + ".nuovo", dove)


def impacca(q):
    """`q[7]`, se c'è: le due tinte di ciò che fa luce, al posto di stoffa e alabastro."""
    p, n, m, f, piega, spig, uv = q[:7]
    c = np.stack([piega, 1.0 - ((m == METALLO) | (m == LUCE)), spig, 1.0 - ((m == CERA) | (m == LUCE))], 1).astype(float)
    uv2 = np.stack([(m == STOFFA) | (m == VESTE), (m == CARNE) | (m == VESTE)], 1).astype(float)
    if len(q) > 7:
        uv2[m == LUCE] = q[7][m == LUCE]
    return p, n, c, uv, uv2, f


def spoglia(q, giri, alzi, parete=False, fino=560, densi=3.0):
    """Butta quello che non si vede mai: i triangoli che da nessuna delle parti da cui il pezzo si può guardare (`giri`: attorno, gradi, 0 = davanti; `alzi`: dall'alto) arrivano a chi guarda. Il corpo sotto
    le lamelle, il dietro delle lanterne sui ripiani: un quarto dei triangoli se ne va e non cambia un punto. `parete`: attorno al pezzo c'è il muro, e sotto il pavimento. `q`: impaccata (punti, normali,
    colori, uv, uv2, facce)."""
    p, n, c, uv, uv2, f = q; g = np.random.RandomState(7); passo = max(p.max(0) - p.min(0)) / fino; a = p[f[:, 0]]; e1, e2 = p[f[:, 1]] - a, p[f[:, 2]] - a; fn = np.cross(e1, e2); area = np.linalg.norm(fn, axis=1) / 2; fn /= np.maximum(area * 2, 1e-12)[:, None]
    quanti = np.maximum(3, np.ceil(area / passo ** 2 * densi)).astype(np.int64); di = np.repeat(np.arange(len(f)), quanti); r1, r2 = np.sqrt(g.rand(len(di))), g.rand(len(di)); inizio = np.cumsum(quanti) - quanti; r1[inizio], r2[inizio] = 2 / 3, 0.5
    w = a[di] + e1[di] * (r1 * (1 - r2))[:, None] + e2[di] * (r1 * r2)[:, None]; visto = np.zeros(len(f), bool); muro = terra = np.zeros((0, 3))
    if parete:
        k = 260000; (x0, _, _), (x1, y1, _) = p.min(0) + 0.05, p.max(0) - 0.05; x = g.uniform(0.0, 2.4, k); muro = np.concatenate([np.stack([np.where(g.rand(k) < 0.5, x0 - x, x1 + x), g.uniform(-0.2, y1 + 2.2, k), np.full(k, 0.12)], 1), np.stack([g.uniform(x0, x1, k // 2), g.uniform(y1, y1 + 2.2, k // 2), np.full(k // 2, 0.12)], 1)])
        terra = np.stack([g.uniform(x0 - 2.4, x1 + 2.4, k // 2), np.zeros(k // 2), g.uniform(-0.6, 2.5, k // 2)], 1)
    for al in alzi:
        for gi in (giri if abs(al) < 80 else giri[:1]):
            s, k, h, t = np.sin(np.radians(gi)), np.cos(np.radians(gi)), np.sin(np.radians(al)), np.cos(np.radians(al)); v = V(s * t, h, k * t); lato = V(k, 0, -s); su = np.cross(v, lato); qui = (fn @ v > 0.0)[di]
            chi = di[qui]; m = np.concatenate([w[qui], muro] + ([terra] if al < 0 else [])); x, y, z = m @ lato, m @ su, m @ v; u = len(chi); dx, dy = x[:u].min(), y[:u].min(); lx, ly = int((x[:u].max() - dx) / passo) + 4, int((y[:u].max() - dy) / passo) + 4
            ix = np.floor((x - dx) / passo).astype(np.int64) + 1; iy = np.floor((y - dy) / passo).astype(np.int64) + 1; ok = (ix > 0) & (iy > 0) & (ix < lx) & (iy < ly); zb = np.full(lx * ly, -1e9); np.maximum.at(zb, (iy * lx + ix)[ok], z[ok]); zb = zb.reshape(ly, lx)
            for _ in range(2):                                                           # i punti sono sparsi: i buchi da uno o due quadretti si chiudono
                b = np.pad(zb, 1, constant_values=-1e9); zb = np.maximum.reduce([zb, np.minimum(b[1:-1, :-2], b[1:-1, 2:]), np.minimum(b[:-2, 1:-1], b[2:, 1:-1]), np.minimum(b[:-2, :-2], b[2:, 2:]), np.minimum(b[:-2, 2:], b[2:, :-2])])
            visto[chi[z[:u] >= zb[iy[:u], ix[:u]] - 0.35 * passo]] = True
    # chi sta fra due che si vedono resta (le schegge che nessun punto ha preso): mai un buco in mezzo a una faccia
    lati = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); chiave = lati[:, 0] * len(p) + lati[:, 1]; o = np.argsort(chiave, kind="stable"); pari = np.where(chiave[o][:-1] == chiave[o][1:])[0]; a, b = o[pari] % len(f), o[pari + 1] % len(f)
    for _ in range(3):
        conta = np.bincount(a, visto[b], len(f)) + np.bincount(b, visto[a], len(f)); visto |= conta >= 2
    f = f[visto]; usati = np.unique(f); nuovo = -np.ones(len(p), np.int64); nuovo[usati] = np.arange(len(usati)); return p[usati], n[usati], c[usati], uv[usati], uv2[usati], nuovo[f]


def leggi(dove):
    with open(dove, "rb") as fh:
        dati = fh.read()
    lj = struct.unpack("<I", dati[12:16])[0]; g = json.loads(dati[20:20 + lj]); buf = dati[28 + lj:]
    def prendi(i):
        a = g["accessors"][i]; b = g["bufferViews"][a["bufferView"]]; o = b["byteOffset"]; tipo, n = {5126: "<f4", 5121: np.uint8, 5123: "<u2", 5122: "<i2"}[a["componentType"]], {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        k = b["byteStride"] // np.dtype(tipo).itemsize if b.get("byteStride") else n; v = np.frombuffer(buf, tipo, a["count"] * k, o).reshape(-1, k)[:, :n]; return v / {5121: 255.0, 5123: 65535.0, 5122: 32767.0}[a["componentType"]] if a.get("normalized") else v
    fatte = {}
    for m in g["meshes"]:
        q = m["primitives"][0]; at = q["attributes"]
        fatte[m["name"]] = (prendi(at["POSITION"]).astype(float), prendi(at["NORMAL"]).astype(float), prendi(at["COLOR_0"]), prendi(at["TEXCOORD_0"]), prendi(at["TEXCOORD_1"]), prendi(q["indices"]).reshape(-1, 3).astype(np.int64))
    return fatte


# ------------------------------------------------------------------ l'anteprima
TINTE = {"pietra": (0.33, 0.31, 0.37), "metallo": (0.55, 0.40, 0.20), "cera": (0.86, 0.72, 0.48), "luce": (1.0, 0.72, 0.36), "stoffa": (0.26, 0.27, 0.40), "carne": (0.62, 0.55, 0.50), "veste": (0.42, 0.15, 0.12)}


def foto(dove, nome, q, viste, misura=(760, 900), lumi=(), fiamma=(1.0, 0.66, 0.30), tinte=None, giorno=0.0, fov=40.0, fili=False):
    """`viste`: [(occhio, punto guardato)…] affiancate. `giorno` > 0: una luce piatta da studio, per giudicare la forma."""
    from PIL import Image
    p, n, c, uv, uv2, f = impacca(q) if len(q) in (7, 8) and isinstance(q, list) else (impacca(q + [np.ones((len(q[0]), 2))]) if len(q) == 6 and isinstance(q, list) else q)
    T = {k: np.array(v) for k, v in {**TINTE, **(tinte or {})}.items()}; w, h = misura[0] * 2, misura[1] * 2; tela = []
    me, ce = 1 - c[:, 1], 1 - c[:, 3]; lu = np.clip(me * ce * 4 - 3, 0, 1); me = np.clip(me - ce, 0, 1); ce = np.clip(ce - (1 - c[:, 1]), 0, 1)
    alb = T["pietra"][None] * np.ones((len(p), 1))
    ve = uv2.min(1)
    for peso, chi in ((uv2[:, 0] - ve, "stoffa"), (uv2[:, 1] - ve, "carne"), (ve, "veste"), (me, "metallo"), (ce, "cera")):
        alb = alb * (1 - peso[:, None]) + T[chi] * peso[:, None]
    alb = alb * (1 + 0.45 * np.clip(c[:, 2:3] * 1.6 - 0.6, 0, 1)); buio = np.array((0.30, 0.30, 0.38)) + (1 - np.array((0.30, 0.30, 0.38))) * liscio(0.10, 0.80, c[:, 0])[:, None]
    col = np.zeros_like(alb)
    for x, y, z, rl, gr in lumi:
        v = V(x, y, z) - p; dist = np.linalg.norm(v, axis=1); cosa = np.clip((v * n).sum(1) / np.maximum(dist, 1e-6) * 0.85 + 0.15, 0, 1); col += alb * np.array(fiamma) * (5.2 * cosa * forza(dist, rl) * uv[:, 0])[:, None]
    if len(lumi):
        col += alb * np.array(fiamma) * (4.2 * uv[:, 1] * (0.35 + 0.65 * c[:, 0]))[:, None]
    for occhio, mira in viste:
        o = V(*occhio); guarda = V(*mira) - o; guarda /= np.linalg.norm(guarda); ds = np.cross(guarda, V(0, 1, 0)); ds /= np.linalg.norm(ds); up = np.cross(ds, guarda)
        L = up * 0.75 - guarda * 0.45 - ds * 0.55; L /= np.linalg.norm(L); rgb = col + alb * buio * (giorno * (0.18 + 0.95 * np.clip(n @ L, 0, 1) + 0.10 * np.clip(-(n @ L), 0, 1)) + 0.012)[:, None]
        rgb = rgb + (T["luce"] * 2.2 - rgb) * lu[:, None]
        r = p - o; prof = r @ guarda; sc = h / 2 / np.tan(np.radians(fov) / 2); x = r @ ds / np.maximum(prof, 0.05) * sc + w / 2; y = h / 2 - r @ up / np.maximum(prof, 0.05) * sc
        t = f[(prof[f] > 0.06).all(1)]; a = np.stack([x, y, prof], 1); T3 = a[t]; C3 = rgb[t]; col_f = (T3[:, 1, 0] - T3[:, 0, 0]) * (T3[:, 2, 1] - T3[:, 0, 1]) - (T3[:, 2, 0] - T3[:, 0, 0]) * (T3[:, 1, 1] - T3[:, 0, 1])
        bene = (col_f < 0) & (T3[:, :, 0].max(1) > 0) & (T3[:, :, 0].min(1) < w) & (T3[:, :, 1].max(1) > 0) & (T3[:, :, 1].min(1) < h); T3, C3 = T3[bene], C3[bene]
        zeta = np.full(w * h, 1e9); im = np.full((w * h, 3), 0.004); LATO = 9
        for _ in range(12):                                                      # i triangoli grandi si dividono, così ognuno sta in un quadretto
            lati = np.stack([np.abs(T3[:, i, :2] - T3[:, (i + 1) % 3, :2]).max(1) for i in range(3)], 1); g = lati.max(1) > LATO
            if not g.any():
                break
            A, C = T3[g], C3[g]; i = lati[g].argmax(1); r_ = np.arange(len(A)); a0, b0, c0 = A[r_, i], A[r_, (i + 1) % 3], A[r_, (i + 2) % 3]; a1, b1, c1 = C[r_, i], C[r_, (i + 1) % 3], C[r_, (i + 2) % 3]; mz, mc = (a0 + b0) / 2, (a1 + b1) / 2
            fuori = lambda Q: (Q[:, :, 0].max(1) > 0) & (Q[:, :, 0].min(1) < w) & (Q[:, :, 1].max(1) > 0) & (Q[:, :, 1].min(1) < h)
            N1, M1 = np.concatenate([np.stack([a0, mz, c0], 1), np.stack([mz, b0, c0], 1)]), np.concatenate([np.stack([a1, mc, c1], 1), np.stack([mc, b1, c1], 1)]); ok = fuori(N1); T3 = np.concatenate([T3[~g], N1[ok]]); C3 = np.concatenate([C3[~g], M1[ok]])
        x0 = np.floor(T3[:, :, 0].min(1)).astype(int); y0 = np.floor(T3[:, :, 1].min(1)).astype(int); xx, yy, zz3 = T3[:, :, 0], T3[:, :, 1], T3[:, :, 2]
        det = (yy[:, 1] - yy[:, 2]) * (xx[:, 0] - xx[:, 2]) + (xx[:, 2] - xx[:, 1]) * (yy[:, 0] - yy[:, 2]); buoni = np.abs(det) > 1e-9; x0, y0, xx, yy, zz3, det, C3 = x0[buoni], y0[buoni], xx[buoni], yy[buoni], zz3[buoni], det[buoni], C3[buoni]
        for j in range(LATO + 2):
            for i in range(LATO + 2):
                gx, gy = x0 + i, y0 + j; u = ((yy[:, 1] - yy[:, 2]) * (gx - xx[:, 2]) + (xx[:, 2] - xx[:, 1]) * (gy - yy[:, 2])) / det; v = ((yy[:, 2] - yy[:, 0]) * (gx - xx[:, 2]) + (xx[:, 0] - xx[:, 2]) * (gy - yy[:, 2])) / det; k = 1 - u - v
                ok = np.where((u >= -1e-3) & (v >= -1e-3) & (k >= -1e-3) & (gx >= 0) & (gx < w) & (gy >= 0) & (gy < h))[0]
                if not len(ok):
                    continue
                idx = gy[ok] * w + gx[ok]; z = u[ok] * zz3[ok, 0] + v[ok] * zz3[ok, 1] + k[ok] * zz3[ok, 2]; o_ = np.argsort(-z); ok, idx, z = ok[o_], idx[o_], z[o_]; meglio = z < zeta[idx]; ok, idx, z = ok[meglio], idx[meglio], z[meglio]
                zeta[idx] = z; im[idx] = u[ok, None] * C3[ok, 0] + v[ok, None] * C3[ok, 1] + k[ok, None] * C3[ok, 2]
        im = im * 0.9; im = np.clip(im * (2.51 * im + 0.03) / (im * (2.43 * im + 0.59) + 0.14), 0, 1) ** (1 / 2.2)
        tela.append(Image.fromarray((im.reshape(h, w, 3) * 255).astype(np.uint8)).resize(misura, Image.LANCZOS))
    f_ = Image.new("RGB", (misura[0] * len(tela), misura[1]))
    for i, t in enumerate(tela):
        f_.paste(t, (i * misura[0], 0))
    os.makedirs(dove, exist_ok=True); f_.save(os.path.join(dove, nome + ".png"))
