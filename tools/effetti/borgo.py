#!/usr/bin/env python3
"""Attrezzi per scolpire i luoghi del mondo aperto (li usano luogo_*.py e fantoccio.py; erano nati per i villaggi, che adesso si tirano su a mattoni: godot/script/cantiere.gd). Una casa è fatta di centinaia di pezzi grandi e semplici, tronchi, assi, tegole, pietre:
invece di passarla tutta dallo scalpello si montano pezzi già fatti di triangoli, e solo le cose vive (teste, zampe, argilla impastata) si scolpiscono con la formula (`scolpito`).
Alla fine `Mucchio.finisci` guarda l'insieme com'è venuto e scrive nei punti quello che fa la differenza fra una scatola e una cosa vera:
  - quanta luce arriva in fondo alle pieghe (raggi sparati in una griglia di cubetti: vale per qualsiasi pezzo, comunque sia fatto);
  - quanta luce mandano di notte i lumi di casa, con le loro ombre (`lume`): le pozze calde sui muri non costano nessuna luce vera;
  - via i triangoli che non si possono vedere (dentro l'argilla, sotto le tegole).

Tutte le materie stanno in uno shader solo, godot/shader/borgo.gdshader: una casa intera è UN disegno. Che cosa si scrive nei punti:
  COLOR  r = luce nelle pieghe · g = `a`, il numero di quella materia (quanto è arso il legno, quanto è d'orlo la tegola…) · b = spigolo · a = la materia, sedicesimi
  UV     la venatura: metri di traverso, metri per il lungo
  UV2    x = luce dei lumi di casa · y = un numero a caso del pezzo (ogni tegola e ogni tronco hanno il loro tono)

    m = Mucchio(); m += tronco([(0,0,0),(0,3,0)], [0.2, 0.15]); m += asse(...).posa((1,0,0), (0,30,0)); m.lume((0,2,1), 5.0); forma = m.finisci(0.08)

Assi: y in alto, terra a y = 0, il davanti verso +z. Metri veri.
"""
import contextlib, os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from rada import Tubo, scolpisci_fine  # noqa: E402
from scolpisci import V, fondi, giro  # noqa: E402
from statue import liscio, rumore  # noqa: E402

# le materie, nell'ordine dello shader
LEGNO, TAVOLA, ARGILLA, COCCIO, ORO, PIETRA, STOFFA, LUCE, CARBONE, PAGLIA, RAME, FOGLIA, UOVO, LACCA, CARTA, FERRO = range(16)


SEZIONE = 44.0                                          # nella venatura: oltre i quaranta è la testa segata di un tronco (metri dal midollo, col mezzo qui)
SELCIATO = 36.0                                         # nella venatura delle pietre da terra: i metri di z partono da qui (oltre i 26 lo shader sa che è selciato)

# Ogni forma grossa ha una copia leggera (`nome_l`), costruita dalla stessa funzione con la stessa disposizione: vi stanno solo i pezzi che da trenta metri si vedono, con meno lati e senza lo
# spessore. Serve da lontano e, da vicino, a fare ombra al posto di quella vera (vedi `Villaggio.forma`). Qui sotto ogni attrezzo guarda `leggera()` e fa di meno.
_COPIA = [False]


def leggera():
    """Vero mentre si costruisce la copia leggera di una forma."""
    return _COPIA[0]


@contextlib.contextmanager
def per_davvero():
    """Dentro una copia leggera, un pezzo che va fatto lo stesso per intero (le cose sottili lì si saltano): `with borgo.per_davvero(): M += corda(…)`."""
    era = _COPIA[0]; _COPIA[0] = False
    try:
        yield
    finally:
        _COPIA[0] = era


def vuoto():
    return Pezzo(np.zeros((0, 3)), np.zeros((0, 3), np.int64), n=np.zeros((0, 3)))


def _pochi(n, uno=2):
    """Un indice ogni `uno`, e sempre l'ultimo."""
    return np.unique(np.append(np.arange(0, n, uno), n - 1))


def ruota(gradi):
    """Prima attorno a x, poi a z, poi a y (gradi)."""
    return giro(1, gradi[1]) @ giro(2, gradi[2]) @ giro(0, gradi[0])


def verso(z, su=(0, 1, 0)):
    """La rotazione che porta +z nella direzione detta, tenendo +y il più possibile in su."""
    z = V(*z); z = z / np.linalg.norm(z); x = np.cross(V(*su), z)
    x = x / np.linalg.norm(x) if np.linalg.norm(x) > 1e-6 else V(1, 0, 0)
    return np.stack([x, np.cross(z, x), z], 1)


def normali(p, f, g=None):
    """Le normali lisce: ogni punto prende quelle delle facce che lo toccano, secondo quanto è largo l'angolo. I punti doppi nello stesso posto contano come uno (la cucitura della
    venatura non si vede), a meno che `g`, il gruppo, sia diverso: lì c'è uno spigolo vivo."""
    if not len(f):
        return np.tile(V(0, 1, 0), (len(p), 1))
    k = np.round(p * 5000).astype(np.int64); k = k[:, 0] * 73856093 ^ k[:, 1] * 19349663 ^ k[:, 2] * 83492791
    if g is not None:
        k = k ^ (np.asarray(g, np.int64) * 998244353)
    _, dove = np.unique(k, return_inverse=True); dove = dove.ravel()
    v = [p[f[:, i]] for i in range(3)]; q = np.cross(v[1] - v[0], v[2] - v[0]); q /= np.maximum(np.linalg.norm(q, axis=1), 1e-12)[:, None]
    m = np.zeros((dove.max() + 1, 3))
    for i in range(3):
        a, b = v[(i + 1) % 3] - v[i], v[(i + 2) % 3] - v[i]
        w = np.arccos(np.clip((a * b).sum(1) / np.maximum(np.linalg.norm(a, axis=1) * np.linalg.norm(b, axis=1), 1e-12), -1, 1))
        for c in range(3):
            m[:, c] += np.bincount(dove[f[:, i]], q[:, c] * w, len(m))
    n = m[dove]
    return n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]


class Pezzo:
    """Un pezzo di triangoli: punti, facce, venatura, materia, il suo numero `a`, lo spigolo, quanto è in piega di suo (1 = aperto), il numero a caso, il gruppo di smusso."""
    CAMPI = ("uv", "m", "a", "b", "k", "s", "g")

    def __init__(self, p, f, uv=None, m=0, a=0.0, b=0.0, k=1.0, s=0.5, g=0, n=None):
        self.p = np.asarray(p, float); self.f = np.asarray(f, np.int64).reshape(-1, 3); q = len(self.p)
        self.uv = np.zeros((q, 2)) if uv is None else np.asarray(uv, float)
        for nome, x in (("m", m), ("a", a), ("b", b), ("k", k), ("s", s), ("g", g)):
            setattr(self, nome, np.broadcast_to(np.asarray(x, np.int64 if nome in "mg" else float), (q,)).copy())
        self.n = normali(self.p, self.f, self.g) if n is None else np.asarray(n, float)

    def copia(self, **cambia):
        q = Pezzo.__new__(Pezzo); q.__dict__ = dict(self.__dict__)
        for k, x in cambia.items():
            setattr(q, k, np.broadcast_to(np.asarray(x, np.int64 if k in "mg" else float), (len(self.p),)).copy() if k in ("m", "a", "b", "k", "s", "g") else x)
        return q

    def posa(self, dove=(0, 0, 0), gira=(0, 0, 0), misura=1.0):
        """Girato (gradi x y z, o una matrice), ingrandito e messo lì."""
        r = np.asarray(gira, float); r = r if r.shape == (3, 3) else ruota(r); mi = np.ones(3) * np.asarray(misura, float); M = r * mi
        q = self.copia(p=self.p @ M.T + V(*dove)); n = self.n @ (r / mi).T; q.n = n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
        if np.prod(mi) < 0:
            q.f = self.f[:, ::-1].copy()
        return q

    def orienta(self, fuori):
        """Gira le facce verso `fuori` (una direzione per faccia, una per tutte, o una funzione che la dà dai centri delle facce) e rifà le normali."""
        if not len(self.f):
            return self
        v = self.p[self.f]; fuori = fuori(v.mean(1)) if callable(fuori) else fuori; q = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); storte = (q * fuori).sum(1) < 0; self.f = np.where(storte[:, None], self.f[:, ::-1], self.f); self.n = normali(self.p, self.f, self.g)
        return self

    def orienta_come(self, altro):
        """Dopo una piega che può aver specchiato il pezzo: se il volume si è rovesciato gira le facce. `altro`: il pezzo com'era prima."""
        if not len(self.f):
            return self
        def vol(x):
            v = x.p[x.f] - x.p.mean(0); return (v[:, 0] * np.cross(v[:, 1], v[:, 2])).sum()
        if vol(self) * vol(altro) < 0:
            self.f = self.f[:, ::-1].copy(); self.n = normali(self.p, self.f, self.g)
        return self

    def piega(self, mappa):
        """Portato su una superficie: `mappa` prende i punti e li rende dove devono stare. Le normali si rifanno."""
        if not len(self.p):
            return self.copia()
        q = self.copia(p=mappa(self.p)); q.n = normali(q.p, q.f, q.g); return q

    def __add__(self, altro):
        return unisci([self, altro])


def unisci(pezzi):
    pezzi = [x for x in pezzi if x is not None and len(x.f)]
    if not pezzi:
        return vuoto()
    o = np.cumsum([0] + [len(x.p) for x in pezzi]); q = Pezzo.__new__(Pezzo)
    q.p = np.concatenate([x.p for x in pezzi]); q.n = np.concatenate([x.n for x in pezzi]); q.f = np.concatenate([x.f + o[i] for i, x in enumerate(pezzi)])
    for c in Pezzo.CAMPI:
        setattr(q, c, np.concatenate([getattr(x, c) for x in pezzi]))
    return q


# ------------------------------------------------------------------ i pezzi
def _facce(righe, colonne, chiusa=False):
    """I triangoli di una griglia righe x colonne (chiusa: l'ultima colonna si riattacca alla prima)."""
    i, j = np.meshgrid(np.arange(righe - 1), np.arange(colonne if chiusa else colonne - 1), indexing="ij"); i, j = i.ravel(), j.ravel(); w = (j + 1) % colonne if chiusa else j + 1
    a, b, c, d = i * colonne + j, i * colonne + w, (i + 1) * colonne + j, (i + 1) * colonne + w
    return np.concatenate([np.stack([a, b, d], 1), np.stack([a, d, c], 1)])


def griglia(P, uv=None, rovescio=False, chiusa=False, **com):
    """Una superficie da una griglia di punti (righe, colonne, 3). Nella copia leggera ne tiene la metà per verso."""
    r, c = P.shape[:2]
    if leggera() and not chiusa and r * c > 12:
        q = np.ix_(_pochi(r) if r > 3 else np.arange(r), _pochi(c) if c > 3 else np.arange(c)); com = {k: (np.asarray(x).reshape(r, c)[q] if np.ndim(x) and np.size(x) == r * c else x) for k, x in com.items()}; P, uv = P[q], None if uv is None else uv.reshape(r, c, 2)[q]
    return _griglia(P, uv, rovescio, chiusa, **com)


def _griglia(P, uv=None, rovescio=False, chiusa=False, **com):
    r, c = P.shape[:2]; f = _facce(r, c, chiusa); f = f[:, ::-1] if rovescio else f
    return Pezzo(P.reshape(-1, 3), f, None if uv is None else uv.reshape(-1, 2), **{k: (x.reshape(-1) if isinstance(x, np.ndarray) else x) for k, x in com.items()})


def tronco(punti, raggi, seme=0, lati=9, passo=0.28, nodoso=0.09, capi=("taglio", "punta"), arso=0.0, m=LEGNO, k=1.0, schiaccia=1.0, tondo=False, sbieco=None):
    """Un tronco, un ramo, un palo: segue la curva, col tondo mai perfetto, i nodi, e i due capi (`taglio`: segato, si vedono gli anelli; `punta`; `rotto`: schegge; `niente`).
    `arso`: quanto è bruciato, da 0 a 1, a chiazze. `schiaccia`: più di 1 = più largo che alto. `tondo`: la curva passa liscia per i punti così come sono.
    `sbieco`: (x, y, z, quanto) = i capi sono segati di sbieco e la testa, cogli anelli, si gira da quella parte: un muro di tronchi visto di fronte mostra le sezioni, sennò paiono assi."""
    if leggera():
        grosso = float(np.max(raggi))
        if grosso < 0.045:
            return vuoto()
        lati = 6 if grosso > 0.20 else (5 if grosso > 0.075 else 4); passo = max(passo * 2.4, grosso * 4.0); nodoso *= 0.5; capi = tuple("taglio" if c == "rotto" else c for c in capi)
    rng = np.random.default_rng(seme + 9001); t = Tubo(punti, raggi, 1 if tondo else 4); lungo = t.s[-1]; q = max(2, int(np.ceil(lungo / passo)) + 1); S = np.linspace(0, lungo, q)
    i = np.clip(np.searchsorted(t.s, S, side="right") - 1, 0, len(t.t) - 1); h = ((S - t.s[i]) / t.l[i])[:, None]; C = t.p[i] * (1 - h) + t.p[i + 1] * h; R = t.r[i] * (1 - h[:, 0]) + t.r[i + 1] * h[:, 0]
    T = np.gradient(C, axis=0) if q > 2 else np.repeat((C[1] - C[0])[None], 2, 0); T /= np.maximum(np.linalg.norm(T, axis=1), 1e-9)[:, None]
    X = t.x[i] - T * (t.x[i] * T).sum(1)[:, None]; X /= np.maximum(np.linalg.norm(X, axis=1), 1e-9)[:, None]; Y = np.cross(T, X); medio = float(np.mean(R))
    g = np.arange(lati + 1) * 2 * np.pi / lati; ca, sa = np.cos(g), np.sin(g)
    w = np.stack([np.repeat(ca[None] * 1.1, q, 0), np.repeat((S / max(medio * 5.5, 0.2))[:, None], lati + 1, 1), np.repeat(sa[None] * 1.1, q, 0)], -1).reshape(-1, 3)
    grana = (rumore(w, 1.0, seme + 3).reshape(q, -1) - 0.5) * 2 * nodoso; r = R[:, None] * (1 + grana)
    for _ in range(int(rng.poisson(lungo / 1.7)) if nodoso > 0.03 and medio > 0.05 else 0):                         # i nodi
        s0, g0 = rng.uniform(0.1, 0.9) * lungo, rng.uniform(0, 2 * np.pi); a = np.abs((g - g0 + np.pi) % (2 * np.pi) - np.pi)
        r = r + R[:, None] * rng.uniform(0.18, 0.40) * np.exp(-((S - s0) / (medio * 0.9))[:, None] ** 2) * np.exp(-(a / 0.55)[None] ** 2)
    if capi[0] == "punta": r[0] *= 0.12
    if capi[1] == "punta": r[-1] *= 0.12
    P = C[:, None] + r[..., None] * (ca[None, :, None] * X[:, None] * schiaccia + sa[None, :, None] * Y[:, None] / schiaccia); scheggia = {}
    for c, e in ((0, 0), (1, q - 1)):
        if capi[c] == "rotto":
            fuori = 0.55 * np.cos(g[:lati] - rng.uniform(0, 6.28)) + rng.uniform(-0.16, 0.16, lati); fuori = np.append(fuori, fuori[0]) * R[e]; P[e] += T[e] * (fuori * (1 if c else -1))[:, None]; scheggia[c] = fuori
    if sbieco is not None:
        for c, e in ((0, 0), (1, q - 1)):
            if capi[c] in ("taglio", "rotto"):
                P[e] -= T[e] * (np.clip((P[e] - C[e]) @ V(*sbieco[:3]) * sbieco[3], -0.95 * lungo / q, 0.95 * lungo / q) * (1 if c else -1))[:, None]
    if np.ndim(arso) == 0:
        a = float(arso) if arso in (0, 1) else np.clip(1.6 * (rumore(np.stack([np.repeat(S[:, None], lati + 1, 1) * 0.8, np.repeat(ca[None], q, 0), np.repeat(sa[None], q, 0)], -1).reshape(-1, 3), 1.0, seme + 40).reshape(q, -1) - 0.5) + (float(arso) - 0.5) * 1.9 + 0.5, 0, 1)
    else:
        a = np.repeat(np.interp(S / lungo, np.linspace(0, 1, len(arso)), arso)[:, None], lati + 1, 1)
    s = rng.random(); uv = np.stack([np.repeat((g * medio)[None], q, 0) + s * 7, np.repeat(S[:, None], lati + 1, 1) + s * 13], -1)
    sporge = np.clip(grana / max(nodoso, 1e-3), 0, 1) * 0.6
    corpo = _griglia(P, uv, True, m=m, a=a, b=sporge, k=k, s=s); corpo.orienta((corpo.p - np.repeat(C, lati + 1, 0))[corpo.f].mean(1)); pezzi = [corpo]
    for c, e in ((0, 0), (1, q - 1)):
        if capi[c] in ("taglio", "rotto"):
            verso_ = T[e] * (1 if c else -1); anello_ = P[e, :lati]; vecchio = 0.42 + 0.45 * float(np.mean(a))
            piatto = lambda q: np.stack([(q - C[e]) @ X[e], (q - C[e]) @ Y[e] + SEZIONE], -1)
            if leggera():
                j = np.arange(lati); q = np.vstack([anello_, C[e]]); pezzi.append(Pezzo(q, np.stack([j, (j + 1) % lati, np.full(lati, lati)], 1), piatto(q), m=TAVOLA, a=vecchio, b=np.append(np.full(lati, 0.42), 0.0), k=k, s=s, g=1).orienta(verso_)); continue
            dentro = C[e] + verso_ * (-0.25 * medio if capi[c] == "rotto" else 0.012); smusso = C[e] + (anello_ - C[e]) * 0.86 + verso_ * (0.10 * medio if capi[c] == "taglio" else 0.0)
            tutti = np.concatenate([anello_, smusso, dentro[None]]); j = np.arange(lati); w = (j + 1) % lati; f = np.concatenate([np.stack([j, w, lati + w], 1), np.stack([j, lati + w, lati + j], 1), np.stack([lati + j, lati + w, np.full(lati, 2 * lati)], 1)])
            pezzi.append(Pezzo(tutti, f, piatto(tutti), m=TAVOLA, a=vecchio, b=np.concatenate([np.full(lati, 0.42), np.full(lati, 0.20), [0.0]]), k=k, s=s, g=1).orienta(verso_))
            if capi[c] == "rotto":
                pezzi.append(schegge(C[e], verso_, X[e], float(R[e]), int(5 + 3 * min(1.0, R[e] / 0.15)), int(rng.integers(1e6)), 0.20 + 0.55 * float(np.mean(a)), k))
    return unisci(pezzi)


def schegge(c, verso_, x, r, quante=7, seme=0, a=0.4, k=1.0, piatte=None):
    """Le schegge di un legno spezzato: spine lunghe e sottili, ognuna per conto suo, che escono dalla sezione. `piatte`: (mezza larghezza, mezzo spessore), per un'asse invece di un tronco."""
    rng = np.random.default_rng(seme + 4001); v = V(*verso_); x = V(*x); y = np.cross(v, x); es = []
    for i in range(quante):
        if piatte is None:
            g, q = rng.uniform(0, 6.28), r * np.sqrt(rng.random()) * 0.92; o = c + x * q * np.cos(g) + y * q * np.sin(g)
        else:
            o = c + x * piatte[0] * (-0.92 + 1.84 * (i + rng.random()) / quante) + y * piatte[1] * rng.uniform(-0.5, 0.5)
        l = r * rng.uniform(0.7, 1.4) if rng.random() < 0.65 else r * rng.uniform(1.6, 3.0); w = r * rng.uniform(0.10, 0.24); g = rng.uniform(0, 6.28); d = v + (x * rng.uniform(-1, 1) + y * rng.uniform(-1, 1)) * 0.16
        b = [o - v * r * 0.35 + (x * np.cos(g + q_) * w * 1.7 + y * np.sin(g + q_) * w * 0.8) for q_ in (0, 2.2, 4.1)]; P = np.array(b + [o + d * l]); f = np.array([(0, 1, 3), (1, 2, 3), (2, 0, 3)]); mez = P[:3].mean(0) * 0.6 + P[3] * 0.4
        es.append(Pezzo(P, f, np.array([(0, 0), (w, 0), (2 * w, 0), (w, l)]) + rng.random(2) * 5 + V(0, 10, 0)[:2], m=TAVOLA, a=np.clip(a + rng.uniform(-0.15, 0.2), 0, 1), b=[0.2, 0.2, 0.2, 1.0], k=[0.5 * k, 0.5 * k, 0.5 * k, k], s=rng.random()).orienta(P[f].mean(1) - mez))
    return unisci(es)


def asse(mezzo, seme=0, smusso=0.012, storta=0.004, m=TAVOLA, a=0.0, tratti=0, rotta=None, k=1.0):
    """Una tavola, una trave squadrata, un listello: mezze misure (x, y, z). La fibra corre per il lungo; gli spigoli sono smussati e consumati, i capi appena storti. `rotta`: quale capo
    (-1 o 1) è spezzato a schegge."""
    mz = V(*mezzo)
    if leggera():
        if mz.max() < 0.15:
            return vuoto()
        s = np.random.default_rng(seme + 7001).random(); es = []
        for i in range(3):
            j, h = (i + 1) % 3, (i + 2) % 3; lungo_ = h if mz[h] >= mz[j] else j; corto = j if lungo_ == h else h
            for v in (-1, 1):
                P = np.zeros((4, 3)); P[:, i] = v * mz[i]; P[:, corto] = np.array([-1, 1, 1, -1]) * mz[corto]; P[:, lungo_] = np.array([-1, -1, 1, 1]) * mz[lungo_]; n_ = np.zeros(3); n_[i] = v; es.append(Pezzo(P, [(0, 1, 2), (0, 2, 3)], np.stack([P[:, corto] + s * 9, P[:, lungo_] + 20], 1), m=m, a=np.max(a), b=0.15, k=k, s=s, g=i * 2 + (v > 0)).orienta(n_))
        return unisci(es)
    rng = np.random.default_rng(seme + 7001); so, la, lu = np.argsort(mz); L = mz[lu]; sm = min(smusso, mz[so] * 0.7); tratti = tratti or max(1, int(L / 0.9)); q = tratti + 1
    a1, b1 = mz[la], mz[so]
    giro_ = np.array([(a1 - sm, b1), (a1, b1 - sm), (a1, -b1 + sm), (a1 - sm, -b1), (-a1 + sm, -b1), (-a1, -b1 + sm), (-a1, b1 - sm), (-a1 + sm, b1)]); lato = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(giro_, axis=0), axis=1))])
    Z = np.linspace(-L, L, q); s = rng.random(); pezzi = []
    onda = storta * np.stack([np.sin(Z * 2.1 + s * 20), np.sin(Z * 1.7 + s * 40)], 1) + rng.uniform(-1, 1, (q, 2)) * storta * 0.6; stringe = 1 + rng.uniform(-0.03, 0.03, (q, 1))
    A = giro_[None] * stringe[..., None] + onda[:, None]; Zp = np.repeat(Z[:, None], 8, 1); Zp[0] += rng.uniform(0, 0.4, 8) * sm; Zp[-1] -= rng.uniform(0, 0.4, 8) * sm
    if rotta:
        e = 0 if rotta < 0 else -1; Zp[e] += -np.sign(rotta) * rng.uniform(0, 3.0, 8) * mz[so]
    def punti(xy, z):
        P = np.zeros(xy.shape[:-1] + (3,)); P[..., la] = xy[..., 0]; P[..., so] = xy[..., 1]; P[..., lu] = z; return P
    for i in range(8):                                                                                                # otto facce: quattro larghe, quattro smussi
        j = (i + 1) % 8; xy = np.stack([A[:, i], A[:, j]], 1); zz = np.stack([Zp[:, i], Zp[:, j]], 1); u = np.array([lato[i], lato[i] + np.linalg.norm(giro_[j] - giro_[i])]); largo = i % 2 == 1
        uv = np.stack([np.repeat(u[None], q, 0) + s * 9, np.repeat(Z[:, None], 2, 1) + s * 17 + (10 + L if m in (LACCA, RAME, COCCIO) else 0)], -1); fuori = punti(giro_[i] + giro_[j], 0.0); pezzi.append(_griglia(punti(xy, zz), uv, m=m, a=a, b=0.15 if largo else 0.80, s=s, k=k, g=i + 1).orienta(fuori))
    for e, seg in ((0, -1), (-1, 1)):
        P = punti(A[e], Zp[e]); f = np.array([(0, i, i + 1) for i in range(1, 7)])
        pezzi.append(Pezzo(P, f, np.stack([giro_[:, 0] + s, giro_[:, 1] * 0.4], 1), m=TAVOLA if m in (LACCA, TAVOLA, LEGNO) else m, a=min(1.0, np.max(a) + 0.12) if m != LACCA else 0.35, b=0.5, s=s, k=k, g=20 + e).orienta(punti(np.zeros(2), float(seg))))
    return unisci(pezzi)


def penna(lungo, largo, seme=0, righe=9, spesso=0.030, conca=0.10, punta=0.42, stretta=0.45, orlo=(0.0, 1.0), sfrangia=0.12, rachide=0.022, coperta=0.0, m=COCCIO, a=(0.0, 0.5), arriccia=0.0,
          piega=0.0, sotto=True, meta=2, appuntita=0.35, consumo=0.0, rotta=0.0, spacchi=0, nervo=0.0):
    """Una penna: di coccio (tegola), di legno, di rame, di ferro. Sta distesa: la base nell'origine, la punta verso +z, il dritto verso +y. `largo` è tutta la larghezza.
    `conca`: quanto le barbe scendono dai lati (in frazione della mezza larghezza) · `arriccia`: la punta sale (metri) · `piega`: la penna curva di lato, come una sciabola (metri) · `coperta`: fin
    dove (0-1) la coprono quelle di sopra: lì è in ombra e il rovescio non si fa · `a`: il numero della materia alla base e in punta · `sfrangia`: quanto è morso l'orlo · `rotta`: da 0 a 1, dove si
    è spezzata (0 = intera). `meta`: quante colonne di punti per lato (1, 2, 3; 4: con la costa in rilievo vero, larga il doppio di `nervo` metri) · `spacchi`: quante volte le barbe si sono aperte
    sull'orlo. Lo spessore è in vista tutt'attorno; lì la u della venatura è oltre i cinque metri, e lo shader ci mette la terra cruda (coccio) o il filo d'oro (lacca)."""
    if leggera():
        if lungo < 0.30:
            return vuoto()
        righe = 6 if lungo > 4 else (5 if lungo > 1.6 and coperta < 0.3 else (4 if coperta < 0.3 else 3)); meta = 1; spacchi = 0; sfrangia *= 0.4; sotto = sotto and lungo > 1.25 and m != COCCIO
    rng = np.random.default_rng(seme + 5001); fino = rotta if rotta > 0 else 1.0; da_t = max(0.0, coperta - 0.08) if leggera() else 0.0; t = (da_t + (1 - da_t) * np.linspace(0, 1, righe) ** 0.92) * fino; w = largo / 2; tagli = []
    for i in range(spacchi):                                                                                          # dove le barbe si aprono servono tre righe vicine: orlo, fondo dello spacco, orlo
        q = rng.uniform(0.30, 0.90) * fino
        if all(abs(q - x[0]) > 0.05 for x in tagli) and np.abs(t - q).min() > 0.004:
            tagli.append((q, int(rng.integers(2)), rng.uniform(0.22, 0.50))); t = np.concatenate([t, [q - 0.012, q, q + 0.004]])
    t = np.sort(t); righe = len(t)
    prof = stretta + (1 - stretta) * liscio(0.0, 0.42, t); cima = np.clip((t - (1 - punta)) / punta, 0, 1); prof = prof * np.sqrt(np.clip(1 - cima ** (2.0 - appuntita), 0, 1)); prof[-1] = prof[-1] if rotta > 0 else 0.0
    ne = nervo / w; T = {1: np.array([-1.0, 0.0, 1.0]), 2: np.array([-1.0, -0.52, 0.0, 0.52, 1.0]), 4: np.array([-1.0, -0.56, -ne * 1.35, -ne * 0.75, ne * 0.75, ne * 1.35, 0.56, 1.0])}.get(meta, np.array([-1.0, -0.62, -0.16, 0.0, 0.16, 0.62, 1.0]))
    c = len(T); X = prof[:, None] * w * T[None]; Z = np.repeat((t * lungo)[:, None], c, 1); Y = np.zeros_like(X)
    if sfrangia > 0:                                                                                                  # l'orlo non è mai dritto, e qua e là è sbeccato
        for l in (0, c - 1):
            morde = rng.uniform(-0.25, 0.8, righe) * sfrangia; apre = rng.random(righe) < 0.08 + consumo * 0.3; morde = np.where(apre & (t > 0.35) & (t < 0.97), morde + rng.uniform(0.12, 0.38, righe), morde); X[:, l] *= 1 - np.clip(morde, -0.05, 0.6) * liscio(0.2, 0.4, t); Z[:, l] -= np.clip(morde, 0, 1) * w * 0.25
    for q, l, quanto in tagli:                                                                                        # lo spacco segue le barbe: rientra verso la costa, e verso la base
        i = int(np.argmin(np.abs(t - q))); lati_ = (0, 1) if l == 0 else (c - 1, c - 2); X[i, lati_[0]] *= 1 - quanto; Z[i, lati_[0]] -= quanto * w * 0.75; X[i, lati_[1]] *= 1 - quanto * 0.25; Z[i, lati_[1]] -= quanto * w * 0.2
    if rotta > 0:
        Z[-1] += rng.uniform(-0.45, 0.45, c) * w; X[-1] *= 0.96
    costa_ = np.abs(T) < (ne * 0.8 if meta == 4 else 0.01); viva = np.clip(prof / 0.30, 0, 1); Y -= conca * w * prof[:, None] * np.abs(T)[None] ** 1.6; Y[:, costa_] += (rachide * (1 - 0.55 * t) * viva)[:, None]; Y += (arriccia * liscio(0.45, 1.0, t) ** 1.5)[:, None]; X += (piega * t ** 2)[:, None]
    Y += rng.uniform(-1, 1, Y.shape) * spesso * 0.12; P = np.stack([X, Y, Z], -1); s = rng.random()
    aa = a[0] + (a[1] - a[0]) * liscio(orlo[0], orlo[1], t); A = np.repeat(aa[:, None], c, 1); ombra_ = 0.42 + 0.58 * liscio(coperta - 0.02, coperta + 0.16, t) if coperta > 0 else np.ones(righe); K = np.repeat(ombra_[:, None], c, 1)
    B = np.zeros_like(X); B[:, costa_] = 0.34; B[:, 0] = B[:, -1] = 0.60; uv = np.stack([np.repeat((T * w)[None], righe, 0), Z + 0.0], -1); pezzi = [_griglia(P, uv, True, m=m, a=A, b=B, k=K, s=s, g=0).orienta(V(0, 1, 0))]
    da = 0 if leggera() else max(0, int(np.searchsorted(t, coperta)) - 1)                                                                 # il bordo e il rovescio, solo dove si vedono
    giu = np.stack([X * 0.97, Y - spesso * (1 - 0.25 * t)[:, None], Z - spesso * 0.3 * (t > 0.99 * fino)[:, None]], -1)
    def fascia(sopra, sotto_, aa_, kk, lungo_, fuori, gr):
        n = len(sopra); return vuoto() if leggera() else _griglia(np.stack([sopra, sotto_], 1), np.stack([np.tile([5.0, 5.0 + spesso], (n, 1)), np.stack([lungo_] * 2, 1)], -1), m=m, a=np.repeat(aa_[:, None], 2, 1), b=np.tile([0.55, 0.0], (n, 1)), k=np.stack([kk, kk * 0.72], 1), s=s, g=gr).orienta(fuori)
    for l, segno in ((0, -1.0), (c - 1, 1.0)):
        pezzi.append(fascia(P[da:, l], giu[da:, l], aa[da:], ombra_[da:], Z[da:, l], V(segno, 0, 0), 1 + l))
    if rotta > 0 and not leggera():
        pezzi.append(fascia(P[-1], giu[-1], np.full(c, aa[-1] * 0.5), np.ones(c), X[-1] + 1, V(0, 0, 1), 30))
        if m in (LACCA, TAVOLA):                                                                                      # il legno si spezza a schegge
            pezzi.append(schegge(V(0, float(Y[-1].mean()) - spesso * 0.5, float(Z[-1].mean()) - 0.05), V(0, 0, 1), V(1, 0, 0), min(0.16, w * 0.35), 9, int(rng.integers(1e6)), 0.30, 1.0, (float(np.abs(X[-1]).max()), spesso * 0.6)))
    if sotto:
        passo_r = np.arange(da, righe); quali = [0, c // 2, c - 1]
        if meta == 4:                                                                                                 # chi si vede da tutt'e due le parti ha la costa e le barbe anche dietro
            G = giu.copy(); G[:, costa_, 1] -= (rachide * 1.35 * (1 - 0.55 * t) * viva)[:, None]; pezzi.append(_griglia(G[da:], (uv * V(-1, 1, 0)[:2])[da:], False, m=m, a=A[da:], b=B[da:], k=K[da:] * 0.95, s=s, g=9).orienta(V(0, -1, 0))); return unisci(pezzi)
        pezzi.append(_griglia(giu[np.ix_(passo_r, quali)], uv[np.ix_(passo_r, quali)] + (V(5.0, 0, 0)[:2] if m != LACCA else 0.0), False, m=m, a=A[np.ix_(passo_r, quali)] * 0.5, b=0.0, k=0.85, s=s, g=9).orienta(V(0, -1, 0)))
    return unisci(pezzi)


def pietra(contorno, alto, smusso=0.03, seme=0, m=PIETRA, a=0.0, bomba=0.012, giu=0.05, passo=0.0, k=1.0, semplice=False):
    """Una pietra posata a terra: il contorno visto da sopra (x, z), alta `alto`, coi canti tondi e il dorso appena bombato. Per i selciati, i gradini, i davanzali. `semplice`: un giro di
    punti in meno, per i selciati di un migliaio di pietre."""
    rng = np.random.default_rng(seme + 3001); c = np.asarray(contorno, float); area = 0.5 * np.sum(c[:, 0] * np.roll(c[:, 1], -1) - np.roll(c[:, 0], -1) * c[:, 1]); c = c if area > 0 else c[::-1]; passo = 0.0 if leggera() else passo; semplice = semplice or leggera()
    if passo > 0:
        r = []
        for i in range(len(c)):
            d = c[(i + 1) % len(c)] - c[i]; q = max(1, int(round(np.linalg.norm(d) / passo))); r += [c[i] + d * j / q for j in range(q)]
        c = np.array(r)
    n = len(c); mez = c.mean(0); prima, dopo = np.roll(c, 1, 0), np.roll(c, -1, 0); t = dopo - prima; t /= np.maximum(np.linalg.norm(t, axis=1), 1e-9)[:, None]; dentro = np.stack([-t[:, 1], t[:, 0]], 1); s = rng.random()
    raggio_ = np.linalg.norm(c - mez, axis=1).min(); sm = min(smusso, raggio_ * 0.45); incl = rng.uniform(-1, 1, 2) * 0.012; h = lambda q: alto + (q - mez) @ incl
    giri = [(c, np.full(n, -giu)), (c + dentro * sm * 0.12, h(c) - sm * 0.9), (c + dentro * sm * 0.9, h(c) + rng.uniform(-1, 1, n) * 0.003), (mez + (c + dentro * sm - mez) * 0.55, h(c) + bomba * 0.8)]
    giri = [giri[0], (c + dentro * sm * 0.15, h(c) - sm * 0.75), (c + dentro * sm, h(c) + rng.uniform(-1, 1, n) * 0.003)] if semplice else giri
    giri = giri[-1:] if leggera() and alto < 0.075 else giri
    P = np.concatenate([np.stack([q[:, 0], y, q[:, 1]], 1) for q, y in giri] + [np.array([[mez[0], h(mez) + bomba, mez[1]]])]); j = np.arange(n); w = (j + 1) % n; f = []
    for r in range(len(giri) - 1):
        a_, b_, c_, d_ = r * n + j, r * n + w, (r + 1) * n + j, (r + 1) * n + w; f += [np.stack([a_, c_, d_], 1), np.stack([a_, d_, b_], 1)]
    u = (len(giri) - 1) * n; f.append(np.stack([u + j, np.full(n, len(P) - 1), u + w], 1)); f = np.concatenate(f)
    b = np.concatenate([np.full(n, x) for x in ((0.0, 0.55, 0.60) if semplice else (0.0, 0.55, 0.80, 0.0))] + [[0.0]]); kk = np.concatenate([np.full(n, 0.35), np.full(n, 0.75), np.ones((1 if semplice else 2) * n + 1)]) * k; b, kk = b[-len(P):], kk[-len(P):]
    r = Pezzo(P, f, P[:, [0, 2]] + s * 5, m=m, a=a, b=b, k=kk, s=s)
    return r if (r.n[u:, 1].mean() > 0) else Pezzo(P, f[:, ::-1], P[:, [0, 2]] + s * 5, m=m, a=a, b=b, k=kk, s=s)


# ------------------------------------------------------------------ il selciato: pietre incassate, come quelle dipinte sul terreno
CHIARA, AZZURRA, BRUNA, SCURA, ROSSA = range(5)         # le cinque pietre dello shader (`selce_0` … `selce_4`)


def tono(pietra_, caldo=0.0):
    """Il numero `a` di una pietra da selciato: di che pietra è, e quanta brace ha di notte nei giunti attorno (0-1)."""
    return (pietra_ + 0.1 + 0.8 * float(np.clip(caldo, 0, 1))) / 5.0


def semi_sparsi(dentro, da, a, passo=0.262, seme=0, lontani=(), distanza=0.16):
    """I semi dei ciottoli qualsiasi: a scacchi storti, uno ogni `passo` metri nel rettangolo da-a, dove `dentro(x, z)` dice di sì, e a non meno di `distanza` da quelli del disegno (`lontani`)."""
    rng = np.random.default_rng(seme + 1501); r = []; righe = int((a[1] - da[1]) / (passo * 0.9)) + 2
    for j in range(righe):
        for x in np.arange(da[0], a[0] + passo, passo):
            r.append((x + (j % 2) * passo / 2 + rng.uniform(-0.30, 0.30) * passo, da[1] + j * passo * 0.9 + rng.uniform(-0.30, 0.30) * passo))
    r = np.array(r); r = r[dentro(r[:, 0], r[:, 1])]; l = np.asarray(lontani, float).reshape(-1, 2)
    if len(l):
        r = r[np.array([np.min((l[:, 0] - x) ** 2 + (l[:, 1] - z) ** 2) for x, z in r]) > distanza ** 2]
    return r


def celle(semi, giunto=0.024, largo=0.62):
    """Le pietre di un selciato: a ogni seme (x, z) tocca la terra più vicina a lui che agli altri, meno mezzo giunto per lato. Così i giunti sono tutti uguali e il disegno sta DENTRO il selciato:
    lo fanno i semi, messi in fila dove serve (una fila di semi fitti con altri semi vicini ai due lati = un filetto di pietre strette; file sfalsate = barbe, spine di pesce), e il resto sono
    ciottoli (`semi_sparsi`). Rende un contorno (n, 2) per ogni seme."""
    s = np.asarray(semi, float); posti = {}; k = np.floor(s / largo).astype(int); r = []
    for i, q in enumerate(map(tuple, k)):
        posti.setdefault(q, []).append(i)
    for i in range(len(s)):
        v = np.array([j for u in (-1, 0, 1) for w in (-1, 0, 1) for j in posti.get((k[i, 0] + u, k[i, 1] + w), ()) if j != i], int); d = s[v] - s[i]; l = np.hypot(d[:, 0], d[:, 1]); pol = [(-largo, -largo), (largo, -largo), (largo, largo), (-largo, largo)]; ampio = largo * 1.5
        for j in np.argsort(l):
            if l[j] < 1e-6: continue
            if l[j] * 0.5 > ampio: break
            nx, nz = d[j] / l[j]; c = l[j] * 0.5 - giunto * 0.5; q = []
            for (ux, uz), (vx, vz) in zip(pol, pol[1:] + pol[:1]):
                a, b = c - ux * nx - uz * nz, c - vx * nx - vz * nz
                if a >= 0: q.append((ux, uz))
                if (a >= 0) != (b >= 0): h = a / (a - b); q.append((ux + (vx - ux) * h, uz + (vz - uz) * h))
            pol = q
            if len(pol) < 3: break
            ampio = max(np.hypot(x, z) for x, z in pol)
        q = [np.array(x) for x in pol]; o = []
        for x in q:                                                                                                   # via i lati di un dito
            if not o or np.linalg.norm(x - o[-1]) > 0.030: o.append(x)
        if len(o) > 1 and np.linalg.norm(o[0] - o[-1]) <= 0.030: o.pop()
        r.append(np.array(o) + s[i] if len(o) >= 3 else None)
    return r


def assesta(semi, liberi, volte=2, quanto=0.6):
    """Sposta i semi `liberi` verso il mezzo della loro pietra: via gli spicchi a punta. Quelli del disegno (filetti, occhi) stanno fermi."""
    s = np.array(semi, float); liberi = np.asarray(liberi, bool)
    for _ in range(volte):
        for i, c in enumerate(celle(s, 0.0)):
            if liberi[i] and c is not None:
                x, z = c[:, 0] - s[i, 0], c[:, 1] - s[i, 1]; k = x * np.roll(z, -1) - np.roll(x, -1) * z; a = k.sum()
                if abs(a) > 1e-6 and np.hypot(x, z).max() < 0.40: s[i] += quanto * np.array([((x + np.roll(x, -1)) * k).sum(), ((z + np.roll(z, -1)) * k).sum()]) / (3 * a)
    return s


def spezza(c, rng, giunto=0.014):
    """Un contorno convesso rotto in due da una crepa."""
    m = c.mean(0); g = rng.uniform(0, np.pi); n = V(np.cos(g), np.sin(g), 0)[:2]; m = m + rng.uniform(-0.02, 0.02, 2); L = 3.0; t = np.array([-n[1], n[0]]); r = []
    for v in (1, -1):
        o = m + n * v * giunto / 2; r.append(ritaglia(c, np.array([o - t * L, o + t * L, o + t * L + n * v * L, o - t * L + n * v * L])))
    return [x for x in r if x is not None]


def selci(contorni, alti, toni, seme=0, smusso=0.034, fondo=0.004, k=1.0):
    """Tutte le pietre di un selciato in un pezzo solo: contorni (x, z), quanto sporgono da terra, i toni (`tono`). Il fianco scende fino a `fondo`; il dorso è appena storto, mai due uguali."""
    rng = np.random.default_rng(seme + 1601); P, N, F, U, A, B, K, S = [], [], [], [], [], [], [], []; o = 0
    for c, h, a in zip(contorni, alti, toni):
        c = np.asarray(c, float); area = 0.5 * np.sum(c[:, 0] * np.roll(c[:, 1], -1) - np.roll(c[:, 0], -1) * c[:, 1]); c = c if area > 0 else c[::-1]; n = len(c); mez = c.mean(0); t = np.roll(c, -1, 0) - np.roll(c, 1, 0); t /= np.maximum(np.linalg.norm(t, axis=1), 1e-9)[:, None]; dentro = np.stack([-t[:, 1], t[:, 0]], 1)
        sm = min(smusso, np.linalg.norm(c - mez, axis=1).min() * 0.42); incl = rng.uniform(-1, 1, 2) * 0.05; alto_ = lambda q: h + (q - mez) @ incl; j = np.arange(n); w = (j + 1) % n
        if leggera():
            q = c + dentro * sm * 0.3; P.append(np.stack([q[:, 0], alto_(q), q[:, 1]], 1)); N.append(np.tile(V(0, 1, 0), (n, 1))); F.append(o + np.stack([np.zeros(n - 2, int), np.arange(2, n), np.arange(1, n - 1)], 1)); q_ = q; A.append(np.full(n, a)); B.append(np.full(n, 0.2)); K.append(np.full(n, 0.95)); m = n
        else:
            q = c + dentro * sm; q = q + rng.uniform(-1, 1, q.shape) * 0.004; q_ = np.vstack([c, q, mez]); P.append(np.concatenate([np.stack([c[:, 0], np.full(n, fondo), c[:, 1]], 1), np.stack([q[:, 0], alto_(q) + rng.uniform(-1, 1, n) * 0.003, q[:, 1]], 1), [[mez[0], h + 0.004, mez[1]]]])); f = -dentro
            N.append(np.concatenate([np.stack([f[:, 0] * 0.86, np.full(n, 0.51), f[:, 1] * 0.86], 1), np.stack([f[:, 0] * 0.30, np.full(n, 0.954), f[:, 1] * 0.30], 1), [[0, 1, 0]]])); F += [o + np.stack([j, n + j, n + w], 1), o + np.stack([j, n + w, w], 1), o + np.stack([n + j, np.full(n, 2 * n), n + w], 1)]
            m = 2 * n + 1; A.append(np.full(m, a)); B.append(np.concatenate([np.zeros(n), np.full(n, 0.50), [0.0]])); K.append(np.concatenate([np.full(n, 0.30), np.full(n + 1, 1.0)]))
        U.append(np.stack([q_[:, 0], q_[:, 1] + SELCIATO], 1)); S.append(np.full(m, rng.random())); o += m
    r = Pezzo(np.concatenate(P), np.concatenate(F), np.concatenate(U), m=PIETRA, a=np.concatenate(A), b=np.concatenate(B), k=np.concatenate(K) * k, s=np.concatenate(S), n=np.concatenate(N)); v = r.p[r.f]; giu = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])[:, 1] < 0; r.f[giu] = r.f[giu][:, ::-1]; return r


def letto(raggi, quota, caldo=lambda x, z: 0.0 * x, giri=40, mezzo=(0, 0)):
    """La terra dei giunti sotto un selciato: un disco a cerchi (`raggi`), alto `quota(x, z)`; dove `quota` va sotto zero sparisce nel terreno, e il bordo non è un cerchio. `caldo`: la brace, 0-1."""
    if leggera():
        return vuoto()
    g = np.arange(giri + 1) * 2 * np.pi / giri; R, G = np.meshgrid(np.asarray(raggi, float), g, indexing="ij"); x, z = mezzo[0] + R * np.sin(G), mezzo[1] + R * np.cos(G); P = np.stack([x, quota(x, z), z], -1); r = _griglia(P, np.stack([x, z + SELCIATO], -1), m=CARBONE, a=np.clip(caldo(x, z), 0, 1), k=0.75).orienta(V(0, 1, 0))
    su = (r.p[:, 1] > -0.015)[r.f].any(1); r.f = r.f[su]; return r


def tornito(profilo, lati=14, seme=0, m=ARGILLA, a=0.0, storto=0.02, k=1.0, scava=None, onda=None, b=None, schiaccia=(1, 1)):
    """Una cosa fatta al tornio (vasi, uova, campane, ciotole, ceste): `profilo` = [(raggio, altezza), …] dal piede in su (fuori) e poi, volendo, giù per l'interno. `onda(ang, y)`: quanto sporge
    in più (metri), per intrecci e costole."""
    r = np.array(profilo, float)
    if leggera():
        if r[:, 0].max() < 0.11 and np.ptp(r[:, 1]) < 0.26:
            return vuoto()
        lati = max(6, int(lati * 0.55)); i_ = _pochi(len(r)) if len(r) > 6 else np.arange(len(r)); i_ = np.unique(np.append(i_, int(r[:, 0].argmax()))); a = np.asarray(a)[i_] if np.ndim(a) else a; b = None; r = r[i_]
    rng = np.random.default_rng(seme + 2001); q = len(r); g = np.arange(lati + 1) * 2 * np.pi / lati; s = rng.random(); f1, f2 = rng.uniform(0, 6.28, 2)
    R = r[:, :1] * (1 + storto * np.sin(g * 2 + f1)[None] + storto * 0.6 * np.sin(g * 3 + f2)[None]); R = np.where(r[:, :1] < 1e-4, 0, R); Y = np.repeat(r[:, 1:2], lati + 1, 1)
    if onda is not None:
        R = R + np.where(r[:, :1] < 1e-4, 0, onda(np.repeat(g[None], q, 0), Y))
    P = np.stack([R * np.sin(g)[None] * schiaccia[0], Y, R * np.cos(g)[None] * schiaccia[1]], -1); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(r, axis=0), axis=1))])
    uv = np.stack([np.repeat((g * r[:, 0].max())[None], q, 0) + s * 3, np.repeat(l[:, None], lati + 1, 1)], -1); bb = np.zeros((q, lati + 1)) if b is None else np.repeat(np.asarray(b, float)[:, None], lati + 1, 1)
    f = _facce(q, lati + 1); pz = Pezzo(P.reshape(-1, 3), f, uv.reshape(-1, 2), m=m, a=np.repeat(np.asarray(a, float)[:, None], lati + 1, 1).reshape(-1) if np.ndim(a) else a, b=bb.reshape(-1), k=k, s=s)
    # il primo tratto (fuori, dal piede in su) deve guardare in fuori
    e = min(q // 2, max(1, int(np.argmax(r[:, 0])))); c = pz.n.reshape(q, lati + 1, 3)[max(e, 1)]; d = np.stack([np.sin(g), np.zeros_like(g), np.cos(g)], 1)
    if (c * d).sum() < 0:
        pz.f = pz.f[:, ::-1].copy(); pz.n = -pz.n
    if m in (LACCA, RAME):
        pz.uv[:, 1] += 10                                                                                             # non è una penna
    v = pz.p[pz.f]; vive = np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1) > 1e-10; pz.f = pz.f[vive]
    return pz


SPICCHI = 10                                              # le stecche di un lume di carta (le disegna lo shader sulla LUCE con la venatura oltre i venti: di traverso conta gli spicchi)


def lume_carta(r=0.17, seme=0, nappa=True, lati=30):
    """Un lume di carta a uovo, tondo davvero, col mezzo nell'origine: fra una stecca e l'altra la carta si gonfia appena; un cappelletto di legno sopra e uno sotto, e una nappa di fili. Le
    stecche sono dipinte: seguono la curva e si assottigliano da sé quando ci si allontana."""
    if leggera():
        lati = 10
    giri = 13 if not leggera() else 6; t = np.linspace(-0.95, 0.95, giri); q = 2 * SPICCHI if lati <= 20 else 3 * SPICCHI; lati = q if not leggera() else lati
    pr = [(r * np.sqrt(1 - x * x) * (1 - 0.12 * x) + 0.02 * r, r * 1.35 * x) for x in t]
    g = np.arange(lati + 1) * 2 * np.pi / lati; gonfia = 1 + (0.030 * np.abs(np.sin(g * SPICCHI / 2)) if not leggera() else 0 * g); R = np.array([p[0] for p in pr])[:, None] * gonfia[None]; Y = np.repeat(np.array([p[1] for p in pr])[:, None], lati + 1, 1)
    P = np.stack([R * np.sin(g)[None], Y, R * np.cos(g)[None]], -1); uv = np.stack([np.repeat((g * SPICCHI / (2 * np.pi))[None], giri, 0), np.repeat(21.0 + 3.0 * (t[:, None] + 1), lati + 1, 1)], -1)
    n = np.stack([np.sin(g)[None] * np.ones((giri, 1)), (np.array(t)[:, None] * 0.80) * np.ones((1, lati + 1)), np.cos(g)[None] * np.ones((giri, 1))], -1); n /= np.linalg.norm(n, axis=-1)[..., None]
    uovo_ = Pezzo(P.reshape(-1, 3), _facce(giri, lati + 1), uv.reshape(-1, 2), m=LUCE, a=np.repeat((0.04 + 0.62 * np.exp(-((t + 0.22) / 0.50) ** 2))[:, None], lati + 1, 1).reshape(-1), n=n.reshape(-1, 3), s=(seme * 0.137) % 1)
    v = uovo_.p[uovo_.f[0]]; c = np.cross(v[1] - v[0], v[2] - v[0])
    if (c * uovo_.n[uovo_.f[0]].sum(0)).sum() < 0:
        uovo_.f = uovo_.f[:, ::-1].copy()
    k = 14 if not leggera() else 6; es = [uovo_, tornito([(0.30 * r, 1.20 * r), (0.40 * r, 1.23 * r), (0.42 * r, 1.33 * r), (0.31 * r, 1.38 * r), (0.12 * r, 1.47 * r), (0.0, 1.48 * r)], k, seme, LEGNO, 0.90), tornito([(0.0, -1.44 * r), (0.24 * r, -1.42 * r), (0.34 * r, -1.36 * r), (0.35 * r, -1.27 * r), (0.26 * r, -1.21 * r)], k, seme + 1, LEGNO, 0.90)]
    if nappa:                                                                                                                       # il nodo d'ottone, e i fili: un manicotto a pieghe fitte, coi capi disuguali
        es.append(tornito([(0.0, -1.44 * r), (0.10 * r, -1.50 * r), (0.13 * r, -1.58 * r), (0.09 * r, -1.66 * r), (0.0, -1.68 * r)], 8 if not leggera() else 4, seme + 2, ORO, 0.35))
        kf = 14 if not leggera() else 5; q = np.array([0.0, 0.07, 0.26, 0.62, 1.12]) if not leggera() else np.array([0.0, 0.2, 0.95]); y = -(1.60 + 1.42 * q) * r; ra = np.interp(q, [0, 0.07, 0.26, 0.62, 1.12], [0.05, 0.135, 0.150, 0.165, 0.215]) * r
        ga = np.arange(kf + 1) * 2 * np.pi / kf; storto = 0.05 * r * np.sin(q * 2.2 + seme); d = np.stack([np.sin(ga), 0 * ga + 0.12, np.cos(ga)], -1); pz = ra[:, None, None] * d * V(1, 0, 1) + np.stack([storto, y, 0 * y], -1)[:, None]        # i fili li disegna lo shader (la stoffa con la venatura fra ventidue e ventitré): coi vuoti in mezzo e i capi disuguali
        ft = Pezzo(pz.reshape(-1, 3), _facce(len(q), kf + 1), np.stack([np.repeat((ga * 26 / (2 * np.pi))[None], len(q), 0), np.repeat(22 + q[:, None], kf + 1, 1)], -1).reshape(-1, 2), m=STOFFA, a=0.0, s=(seme * 0.137 + 0.3) % 1, n=np.repeat((d / np.linalg.norm(d, axis=1)[:, None])[None], len(q), 0).reshape(-1, 3))
        v = ft.p[ft.f[2 * kf]]; ft.f = ft.f if (np.cross(v[1] - v[0], v[2] - v[0]) * ft.n[ft.f[2 * kf]].sum(0)).sum() > 0 else ft.f[:, ::-1].copy(); es.append(ft)
    return es


def telo(P, seme=0, spesso=0.012, m=STOFFA, a=0.0, b=None, k=1.0, doppio=True):
    """Una stoffa, una stuoia, un nastro: la griglia dei punti del dritto (righe, colonne, 3); il rovescio lo fa da sé, un dito dietro."""
    if leggera():
        if max(np.ptp(P[..., i]) for i in range(3)) < 0.30:
            return vuoto()
        P = P[np.ix_(_pochi(P.shape[0]), _pochi(P.shape[1]))]; b = None
    rng = np.random.default_rng(seme + 1001); s = rng.random(); r, c = P.shape[:2]; U = np.concatenate([np.zeros((r, 1)), np.cumsum(np.linalg.norm(np.diff(P, axis=1), axis=2), axis=1)], 1); W = np.concatenate([np.zeros((1, c)), np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=2), axis=0)], 0)
    uv = np.stack([U, W], -1); bb = np.zeros((r, c)); bb[0] = bb[-1] = 0.5; bb[:, 0] = bb[:, -1] = 0.5; bb = bb if b is None else b; sopra = _griglia(P, uv, False, m=m, a=a, b=bb, s=s, k=k)
    if not doppio:
        return sopra
    N = sopra.n.reshape(r, c, 3); return unisci([sopra, _griglia(P - N * spesso, uv, True, m=m, a=a, b=bb, s=s, k=k, g=1)])


def al_vento(pezzo, da=0.0):
    """Una stoffa appesa che si muove: la venatura riparte da trenta metri, e quel che avanza dice allo shader quanto ogni punto è lontano da dove è legata. `da`: dove comincia a muoversi."""
    if len(pezzo.p):
        pezzo.uv = pezzo.uv + np.array([0.0, 30.0 - da])
    return pezzo


def scolpito(f, mn, mx, passo, triangoli, mat=None, luce=(0.02, 0.06, 0.16), largo=0.0, intera=0, seme=0):
    """Una cosa viva, dalla formula (come oggetti.py): `f(p)` rende (distanza, {"m": materia, "a": numero}) e qui diventa un pezzo come gli altri. Dove la materia cambia i triangoli si staccano."""
    if leggera():
        if np.max(V(*mx) - V(*mn)) < 0.60:
            return vuoto()
        passo, triangoli = passo * 1.7, max(60, int(triangoli * 0.22))
    def g(p):
        d, e = f(p); z = np.zeros(len(p)); return d, {"gemma": z, "rupe": z}
    p, n, c, t = scolpisci_fine(g, mn, mx, passo, triangoli, luce=luce, largo=largo, intera=intera); s = np.random.default_rng(seme + 801).random()
    e = f(p[t].mean(1) - n[t].mean(1) * passo * 0.3)[1]; mt = np.broadcast_to(np.asarray(e.get("m", 0 if mat is None else mat), np.int64), (len(t),))
    k = t.reshape(-1) * 16 + np.repeat(mt, 3); u, dove = np.unique(k, return_inverse=True); v = u // 16; ev = f(p[v])[1]
    P = p[v]; asse_ = np.abs(n[v]).argmax(1); uv = np.where((asse_ == 1)[:, None], P[:, [0, 2]], np.where((asse_ == 0)[:, None], P[:, [2, 1]], P[:, [0, 1]]))
    return Pezzo(P, dove.reshape(-1, 3), uv + s * 3, m=u % 16, a=ev.get("a", 0.0), b=c[v, 2] * 0.9, k=0.35 + 0.65 * c[v, 0], s=s, n=n[v])


def corda(punti, r=0.018, seme=0, lati=5, passo=0.12, m=PAGLIA, a=0.3, k=1.0):
    return tronco(punti, [r] * len(punti), seme, lati, passo, 0.0, ("niente", "niente"), 0.0, m, k).copia(a=a)


def segui(pezzo, punti, dritto=(0, 0, 1), torce=(0.0, 0.0)):
    """Piega un pezzo disteso lungo z (una penna, un'asse, una trave) su una curva: la base al primo punto, la punta all'ultimo. `dritto`: da che parte guarda la faccia di sopra (+y) all'inizio;
    `torce`: di quanti gradi si avvita, all'inizio e alla fine. Il pezzo si allunga o si accorcia quanto serve alla curva."""
    if not len(pezzo.p):
        return pezzo
    c = np.asarray(punti, float); q = Tubo(c, [1.0] * len(c), 6).p; l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); L = max(float(pezzo.p[:, 2].max()), 1e-6)
    tg = np.gradient(q, axis=0); tg /= np.maximum(np.linalg.norm(tg, axis=1), 1e-9)[:, None]; d = V(*dritto)[None] - tg * (tg @ V(*dritto))[:, None]; d /= np.maximum(np.linalg.norm(d, axis=1), 1e-9)[:, None]; tr = np.cross(d, tg)
    def mappa(p):
        s = p[:, 2] / L * l[-1]; pr = lambda w: np.stack([np.interp(s, l, w[:, i]) for i in range(3)], 1); g = np.radians(np.interp(p[:, 2] / L, [0, 1], torce)); ca, sa = np.cos(g)[:, None], np.sin(g)[:, None]
        D, T, O = pr(d), pr(tr), pr(tg); D, T = D * ca + T * sa, T * ca - D * sa; return pr(q) + T * p[:, :1] + D * p[:, 1:2] + O * (s - np.clip(s, 0, l[-1]))[:, None]
    return pezzo.piega(mappa)


def ritaglia(poligono, dentro):
    """Quel che resta di un poligono convesso (n, 2) dentro un altro poligono convesso: per tagliare le pietre sul contorno di una figura. Rende i punti, o None se non resta niente."""
    p = [np.asarray(x, float) for x in poligono]; c = np.asarray(dentro, float); area = 0.5 * np.sum(c[:, 0] * np.roll(c[:, 1], -1) - np.roll(c[:, 0], -1) * c[:, 1]); c = c if area > 0 else c[::-1]
    for i in range(len(c)):
        a, d = c[i], c[(i + 1) % len(c)] - c[i]; lato = lambda x: d[0] * (x[1] - a[1]) - d[1] * (x[0] - a[0]); r = []
        for j in range(len(p)):
            u, v = p[j], p[(j + 1) % len(p)]; lu, lv = lato(u), lato(v)
            if lu >= 0: r.append(u)
            if (lu >= 0) != (lv >= 0): r.append(u + (v - u) * lu / (lu - lv))
        p = r
        if len(p) < 3:
            return None
    q = [p[0]]
    for x in p[1:]:                                                                                                   # via i punti quasi doppi
        if np.linalg.norm(x - q[-1]) > 0.012: q.append(x)
    if len(q) > 1 and np.linalg.norm(q[-1] - q[0]) < 0.012: q.pop()
    return np.array(q) if len(q) >= 3 else None


def guscio(raggio, alto, seme=0, pezzi=18, crepa=0.045, spesso=0.016, manca=(), sbiadito=1.0):
    """Un uovo incrinato: il guscio a pezzi veri, coi vuoti in mezzo. L'uovo sta coi mezzo nell'origine, più stretto in cima. Nella venatura di ogni pezzo c'è da che parte sta (giro, altezza): lo
    shader lo scosta quando qualcuno si avvicina. `manca`: i numeri dei pezzi caduti."""
    rng = np.random.default_rng(seme + 6001); k = np.arange(pezzi) + 0.5; y = 1 - 2 * k / pezzi; g = np.pi * (1 + 5 ** 0.5) * k; r = np.sqrt(1 - y * y); S = np.stack([r * np.sin(g), y, r * np.cos(g)], 1) + rng.normal(0, 0.17, (pezzi, 3)); S /= np.linalg.norm(S, axis=1)[:, None]
    forma = lambda d, q=1.0: np.stack([d[..., 0] * raggio * q * (1 - 0.14 * d[..., 1]), d[..., 1] * alto * q, d[..., 2] * raggio * q * (1 - 0.14 * d[..., 1])], -1); es = []
    for i in range(pezzi):
        if i in manca:
            continue
        x = np.cross(S[i], V(0.3, 1, 0.2)); x /= np.linalg.norm(x); w = np.cross(S[i], x); pol = [V(*q) for q in ((-3, -3, 0), (3, -3, 0), (3, 3, 0), (-3, 3, 0))]; pol = [q[:2] for q in pol]
        for j in range(pezzi):                                                                                        # la cella di chi gli sta più vicino, sul piano che tocca l'uovo lì
            if j == i:
                continue
            n = S[i] - S[j]; a, b, c = n @ x, n @ w, n @ S[i] - crepa * np.linalg.norm(n) * 0.5; r_ = []
            for u, v in zip(pol, pol[1:] + pol[:1]):
                lu, lv = a * u[0] + b * u[1] + c, a * v[0] + b * v[1] + c
                if lu >= 0: r_.append(u)
                if (lu >= 0) != (lv >= 0): r_.append(u + (v - u) * lu / (lu - lv))
            pol = r_
            if len(pol) < 3:
                break
        if len(pol) < 3:
            continue
        orlo = []                                                                                                     # l'orlo rotto: ogni lato in tre, mosso
        for u, v in zip(pol, pol[1:] + pol[:1]):
            l = np.linalg.norm(v - u); q = 1 if leggera() else max(1, int(round(l / 0.24))); nn = V(*(v - u)[::-1], 0)[:2] * (1, -1) / max(l, 1e-6); orlo += [u + (v - u) * e / q + nn * (rng.uniform(-0.6, 0.6) * crepa if e else 0) for e in range(q)]
        orlo = np.array(orlo); m = len(orlo); cen = orlo.mean(0); giri = [orlo, cen + (orlo - cen) * 0.90, cen + (orlo - cen) * 0.48, cen[None]]; dir_ = lambda q: (lambda d: d / np.linalg.norm(d, axis=1)[:, None])(S[i] + q[:, :1] * x + q[:, 1:] * w)
        if leggera():
            P = np.concatenate([forma(dir_(orlo)), forma(dir_(cen[None]))]); j = np.arange(m); via = S[i]; es.append(Pezzo(P, np.stack([j, np.full(m, m), (j + 1) % m], 1), np.tile([np.arctan2(via[0], via[2]), np.arcsin(np.clip(via[1], -1, 1))], (len(P), 1)), m=UOVO, a=1.0, s=rng.random()).orienta(via)); continue
        P = np.concatenate([forma(dir_(orlo), 1 - spesso / raggio), forma(dir_(giri[0]), 1 - 0.25 * spesso / raggio)] + [forma(dir_(q)) for q in giri[1:]]); j = np.arange(m); z = (j + 1) % m; f = []
        for e in range(3):
            f += [np.stack([e * m + j, (e + 1) * m + z, e * m + z], 1), np.stack([e * m + j, (e + 1) * m + j, (e + 1) * m + z], 1)]
        f.append(np.stack([3 * m + j, np.full(m, 4 * m), 3 * m + z], 1)); f = np.concatenate(f); via = S[i]; uv = np.tile([np.arctan2(via[0], via[2]), np.arcsin(np.clip(via[1], -1, 1))], (len(P), 1))
        es.append(Pezzo(P, f, uv, m=UOVO, a=1.0, b=np.concatenate([np.full(m, 1.0), np.full(m, 0.9), np.full(2 * m, 0.0), [0.0]]), k=1.0, s=rng.random()).orienta(via))
    return unisci(es)


# ------------------------------------------------------------------ superfici su cui posare: pareti, falde, colli
class Giro:
    """Il contorno di una casa visto da sopra: un rettangolo (mezze misure hx, hz) coi canti tondi. `s` sono i metri lungo il giro, dal mezzo della facciata (z = +hz) verso +x."""
    def __init__(self, hx, hz, tondo):
        self.hx, self.hz, self.r = hx, hz, tondo; a, b, c = hx - tondo, hz - tondo, tondo * np.pi / 2; self.capi = np.cumsum([0, a, c, 2 * b, c, 2 * a, c, 2 * b, c, a]); self.L = self.capi[-1]

    def __call__(self, s):
        """x, z, e la direzione che guarda in fuori (nx, nz)."""
        s = np.asarray(s, float) % self.L; hx, hz, r = self.hx, self.hz, self.r; a, b = hx - r, hz - r; k = np.clip(np.searchsorted(self.capi, s, side="right") - 1, 0, 8); d = s - self.capi[k]; g = d / r if r > 0 else d * 0
        x, z, nx, nz = (np.zeros_like(s) for _ in range(4))
        for i, (x0, z0, dx, dz, m, n) in {0: (0, hz, 1, 0, 0, 1), 2: (hx, b, 0, -1, 1, 0), 4: (a, -hz, -1, 0, 0, -1), 6: (-hx, -b, 0, 1, -1, 0), 8: (-a, hz, 1, 0, 0, 1)}.items():
            q = k == i; x[q] = x0 + dx * d[q]; z[q] = z0 + dz * d[q]; nx[q], nz[q] = m, n
        for i, (cx, cz, g0) in {1: (a, b, 0.0), 3: (a, -b, 0.5), 5: (-a, -b, 1.0), 7: (-a, b, 1.5)}.items():
            q = k == i; w = g0 * np.pi + g[q]; nx[q], nz[q] = np.sin(w), np.cos(w); x[q] = cx + r * nx[q]; z[q] = cz + r * nz[q]
        return x, z, nx, nz

    def dove(self, x, z):
        """Il contrario: di un punto, a che metro del giro sta e quanto ne sporge."""
        x, z = np.asarray(x, float), np.asarray(z, float); a, b, r = self.hx - self.r, self.hz - self.r, self.r; X, Z = np.abs(x), np.abs(z); c = self.capi; canto = (X > a) & (Z > b); lato = ~canto & (X - self.hx > Z - self.hz)
        fuori = np.where(canto, np.hypot(X - a, Z - b) - r, np.where(lato, X - self.hx, Z - self.hz)); q = np.where(canto, c[1] + np.arctan2(X - a, Z - b) * r, np.where(lato, c[2] + b - Z, X))                    # nel primo quarto (x e z positivi)
        meta = self.L / 2; q = np.where(z >= 0, q, meta - q); return np.where(x >= 0, q, self.L - q) % self.L, fuori

    def punto(self, s, y, fuori=0.0):
        x, z, nx, nz = self(s); y = np.broadcast_to(np.asarray(y, float), x.shape); return np.stack([x + nx * fuori, y, z + nz * fuori], -1)

    def davanti(self, x):
        """L's di un punto della facciata, dal suo x."""
        return x if x >= 0 else self.L + x


def posa_su(pezzo, S, u0, v0, gradi=0.0, alza=0.0, inclina=0.0, fuori=(0, 1, 0)):
    """Stende un pezzo disteso (penna, scaglia, foglia) su una superficie: `S(u, v)` rende i punti, u e v sono metri. Il pezzo parte da (u0, v0); a zero gradi la sua punta va dove cresce v, e
    girando va dove cresce u. `alza`: quanto sta sopra (metri); `inclina`: quanto sale in più dalla base alla punta, come le tegole che si coprono. `fuori`: da che parte è il dritto della
    superficie lì (una direzione, o un punto interno preceduto da None: (None, x, y, z))."""
    if not len(pezzo.p):
        return pezzo
    g = np.radians(gradi); ca, sa = np.cos(g), np.sin(g); L = max(float(pezzo.p[:, 2].max()), 1e-6); e = 0.03
    def norma(u, v):
        return np.cross(S(u, v + e) - S(u, v - e), S(u + e, v) - S(u - e, v))
    um, vm = np.array([u0 + 0.5 * L * sa]), np.array([v0 + 0.5 * L * ca]); d = S(um, vm)[0] - V(*fuori[1:]) if fuori[0] is None else V(*fuori); segno = 1.0 if norma(um, vm)[0] @ d > 0 else -1.0
    def mappa(p):
        u, v = u0 + p[:, 0] * ca + p[:, 2] * sa, v0 - p[:, 0] * sa + p[:, 2] * ca; N = segno * norma(u, v); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
        return S(u, v) + N * (p[:, 1] + alza + inclina * np.clip(p[:, 2] / L, -0.2, 1.2))[:, None]
    q = pezzo.copia(p=mappa(pezzo.p))
    if segno < 0:
        q.f = q.f[:, ::-1].copy()
    q.n = normali(q.p, q.f, q.g); return q


# ------------------------------------------------------------------ la luce nelle pieghe e quella dei lumi
class Cubetti:
    """L'insieme dei triangoli ridotto a cubetti pieni e vuoti: chi guarda da un punto in una direzione sa subito se c'è qualcosa in mezzo."""
    def __init__(self, p, f, lato, oltre=2.0, terra=True):
        self.lato = lato; self.mn = p.min(0) - oltre * lato - 0.01; self.n = np.ceil((p.max(0) + oltre * lato - self.mn) / lato).astype(int) + 1; self.pieni = np.zeros(self.n, bool); self.terra = terra
        a, b, c = p[f[:, 0]], p[f[:, 1]], p[f[:, 2]]; l = np.maximum(np.maximum(np.linalg.norm(b - a, axis=1), np.linalg.norm(c - b, axis=1)), np.linalg.norm(a - c, axis=1)); q = np.clip(np.ceil(l / (0.62 * lato)).astype(int), 1, 400)
        for k in np.unique(q):
            t = np.where(q == k)[0]; i, j = np.meshgrid(np.arange(k + 1), np.arange(k + 1), indexing="ij"); m = i + j <= k; u, v = i[m] / k, j[m] / k
            for z in range(0, len(t), max(1, 400000 // len(u))):
                w = t[z:z + max(1, 400000 // len(u))]; x = a[w][:, None] + u[None, :, None] * (b[w] - a[w])[:, None] + v[None, :, None] * (c[w] - a[w])[:, None]; o = ((x.reshape(-1, 3) - self.mn) / lato).astype(int); self.pieni[o[:, 0], o[:, 1], o[:, 2]] = True

    def pieno(self, x):
        o = np.floor((x - self.mn) / self.lato).astype(int); fuori = ((o < 0) | (o >= self.n)).any(-1); o = np.clip(o, 0, self.n - 1); r = self.pieni[o[..., 0], o[..., 1], o[..., 2]] & ~fuori
        return r

    def pieghe(self, p, n, raggi=26, lungo=14.0):
        """Quanta parte del cielo e dei dintorni vede ogni punto: 1 = tutto aperto. Rende anche chi è murato vivo."""
        k = np.arange(raggi) + 0.5; z = np.sqrt(1 - k / raggi); r = np.sqrt(k / raggi); g = np.pi * (1 + 5 ** 0.5) * k; base = np.stack([r * np.cos(g), r * np.sin(g), z], 1)            # più fitti attorno alla normale
        x = np.where(np.abs(n[:, 1:2]) < 0.9, V(0, 1, 0)[None], V(1, 0, 0)[None]); x = np.cross(x, n); x /= np.maximum(np.linalg.norm(x, axis=1), 1e-9)[:, None]; y = np.cross(n, x)
        passi = [t for t in (0.75, 1.7, 2.8, 4.1, 5.8, 8.0, 11.0, 15.0) if t <= lungo + 0.1]; luce = np.zeros(len(p)); chiusi = np.zeros(len(p)); da = p + n * self.lato * 0.85
        for d in base:
            v = d[0] * x + d[1] * y + d[2] * n; libero = np.ones(len(p), bool); val = np.ones(len(p))
            for i, t in enumerate(passi):
                w = da + v * (t * self.lato); preso = libero & self.pieno(w)
                if self.terra:
                    preso |= libero & (w[:, 1] < -0.02)
                val[preso] = min(0.75, 0.10 * i); libero &= ~preso; chiusi += preso * (i <= 2)
            luce += val
        return luce / raggi, chiusi / raggi

    def vede(self, p, n, dove, lontani=None):
        """Se da ogni punto si vede quel posto (i lumi)."""
        da = p + n * self.lato * 1.15; v = V(*dove) - da; l = np.linalg.norm(v, axis=1); v /= np.maximum(l, 1e-6)[:, None]; ok = np.ones(len(p), bool); t = self.lato * 0.5
        while t < (l.max() if lontani is None else min(l.max(), lontani)):
            m = ok & (t < l - self.lato * 1.4)
            if not m.any():
                break
            ok[m] = ~self.pieno(da[m] + v[m] * t); t += self.lato * 0.85
        return ok


class Mucchio:
    """Dove si montano i pezzi. `+=` ne aggiunge uno (o una lista)."""
    def __init__(self):
        self.pezzi = []; self.lumi = []

    def __iadd__(self, x):
        self.pezzi += x if isinstance(x, list) else [x]; return self

    def lume(self, dove, raggio=4.0, forza=1.0, largo=0.10):
        """Un lume che di notte rischiara quel che gli sta attorno: dove, fin dove arriva, quanto. Non è una luce vera: finisce scritto nei punti."""
        self.lumi.append((V(*dove), raggio, forza, largo))

    def tutto(self):
        return unisci(self.pezzi)

    def conta(self, nome):
        """Per sapere dove vanno i triangoli: quanti se ne sono aggiunti dall'ultima volta."""
        q = sum(len(x.f) for x in self.pezzi); self.conto = getattr(self, "conto", []) + [(nome, q - getattr(self, "fin_qui", 0))]; self.fin_qui = q

    def finisci(self, lato=0.08, terra=True, lisce=2, togli=True, parla="", altro=None, triangoli=0, lungo=14.0):
        """Unisce, toglie quel che non si vede (`togli="terra"`: solo quel che sta sotto terra), calcola le pieghe e la luce dei lumi. `altro`: pezzi che fanno ombra ma non finiscono nella forma (la casa accanto, il terreno)."""
        t = unisci(self.pezzi); pf = t if altro is None else unisci([t, altro]); C = Cubetti(pf.p, pf.f, lato, terra=terra); luce, chiusi = C.pieghe(t.p, t.n, lungo=lungo); prima = len(t.f)
        if togli:
            murati = (chiusi > 0.965)[t.f].all(1) & (togli != "terra"); sepolti = (t.p[:, 1] < -0.06)[t.f].all(1) if terra else np.zeros(len(t.f), bool); t.f = t.f[~(murati | sepolti)]
        k = np.round(t.p * 5000).astype(np.int64); k = k[:, 0] * 73856093 ^ k[:, 1] * 19349663 ^ k[:, 2] * 83492791 ^ (t.m * 7 + t.g) * 998244353; _, dove = np.unique(k, return_inverse=True); dove = dove.ravel()
        def spiana(x, giri):
            for _ in range(giri):
                s = np.bincount(dove, x) / np.maximum(np.bincount(dove), 1); x = s[dove]; acc = x * 1.5; q = np.full(len(x), 1.5)
                for a, b in ((0, 1), (1, 2), (2, 0)):
                    for u, v in ((a, b), (b, a)):
                        acc += np.bincount(t.f[:, u], x[t.f[:, v]], len(x)); q += np.bincount(t.f[:, u], minlength=len(x))
                x = acc / q
            return x
        luce = spiana(luce, lisce); caldo = np.zeros(len(t.p))
        for dove_, raggio, forza, largo in self.lumi:
            d = dove_ - t.p; l = np.linalg.norm(d, axis=1); qui = np.where(l < raggio)[0]
            if not len(qui):
                continue
            verso_ = (d[qui] * t.n[qui]).sum(1) / np.maximum(l[qui], 0.03); arriva = np.clip((verso_ + 0.30) / 1.30, 0, 1) * (1 - (l[qui] / raggio) ** 2) ** 2 / (1 + (l[qui] / 0.9) ** 1.6); vis = np.zeros(len(qui))
            for o in ((0, 0, 0), (1, 0.4, 0), (-1, -0.4, 0.3), (0, 0.7, -1), (0.2, -0.7, 1)):
                vis += C.vede(t.p[qui], t.n[qui], dove_ + V(*o) * largo, raggio)
            caldo[qui] += forza * arriva * vis / 5.0
        caldo = spiana(1 - np.exp(-1.6 * caldo), 1) if self.lumi else caldo
        usati = np.unique(t.f); nuovo = np.zeros(len(t.p), np.int64); nuovo[usati] = np.arange(len(usati))
        c = np.stack([np.clip(luce * 1.12, 0, 1) * np.clip(t.k, 0, 1), np.clip(t.a, 0, 1), np.clip(t.b, 0, 1), t.m / 15.0], 1)
        if parla:
            print("  %s: %d triangoli (%d tolti), %d punti, %d lumi  %s" % (parla, len(t.f), prima - len(t.f), len(usati), len(self.lumi), " · ".join("%s %d" % x for x in getattr(self, "conto", []))), flush=True)
        return t.p[usati], t.n[usati], c[usati], nuovo[t.f], t.uv[usati], np.stack([np.clip(caldo, 0, 1), t.s], 1)[usati]


# ------------------------------------------------------------------ l'anteprima
TINTE = {LEGNO: ((0.36, 0.23, 0.15), (0.085, 0.07, 0.07)), TAVOLA: ((0.60, 0.43, 0.27), (0.16, 0.10, 0.07)), ARGILLA: ((0.62, 0.39, 0.27), (0.34, 0.17, 0.12)), COCCIO: ((0.300, 0.050, 0.065), (0.800, 0.490, 0.140)), ORO: ((0.85, 0.58, 0.18), (0.45, 0.28, 0.08)),
         PIETRA: ((0.50, 0.46, 0.43), (0.20, 0.17, 0.17)), STOFFA: ((0.62, 0.08, 0.06), (0.92, 0.80, 0.60)), LUCE: ((1.0, 0.35, 0.06), (1.0, 0.80, 0.42)), CARBONE: ((0.06, 0.05, 0.055), (0.16, 0.13, 0.13)), PAGLIA: ((0.70, 0.53, 0.27), (0.42, 0.29, 0.14)),
         RAME: ((0.72, 0.36, 0.17), (0.30, 0.55, 0.45)), FOGLIA: ((0.24, 0.42, 0.14), (0.55, 0.62, 0.20)), UOVO: ((0.70, 0.12, 0.07), (0.95, 0.72, 0.50)), LACCA: ((0.300, 0.035, 0.036), (0.92, 0.62, 0.16)), CARTA: ((1.0, 0.82, 0.52), (1.0, 0.60, 0.25)), FERRO: ((0.20, 0.19, 0.20), (0.42, 0.42, 0.45))}


def anteprima(dove, nome, forma, lato=700, viste=((25, 12), (-60, 14)), ora="g", tinte=TINTE, dist=0.0):
    """La forma coi suoi colori, di giorno (`g`) o di notte (`n`: solo i lumi e la luna). `dist` > 0: con la prospettiva, da quei metri."""
    from PIL import Image
    p, n, c, f, uv, u2 = forma; m = np.round(c[:, 3] * 15).astype(int); T = np.array([tinte[i] for i in range(16)]); base = T[m, 0] + (T[m, 1] - T[m, 0]) * c[:, 1:2]
    meta_ = (m == COCCIO)[:, None]; mezzo = np.array([0.560, 0.105, 0.050]); q_ = c[:, 1:2]; base = np.where(meta_, np.where(q_ < 0.5, T[COCCIO, 0] + (mezzo - T[COCCIO, 0]) * q_ * 2, mezzo + (T[COCCIO, 1] - mezzo) * (q_ * 2 - 1)), base)
    lac = (m == LACCA)[:, None]; oro_ = lac & (((uv[:, :1] > 4) & (uv[:, 1:] < 9)) | (q_ > 0.6)); toni = np.array([(0.20, 0.028, 0.032), (0.30, 0.035, 0.036), (0.42, 0.060, 0.040), (0.26, 0.050, 0.032)])[(u2[:, 1] * 7 % 1 * 4).astype(int) % 4]
    base = np.where(lac, np.where(oro_, T[LACCA, 1], np.where((q_ > 0.33) & (q_ < 0.5), toni * 0.30, np.where((q_ > 0.17) & (q_ < 0.33), np.array([0.52, 0.060, 0.036]), toni))), base)
    sel = (m == PIETRA) & (uv[:, 1] > 26); selce_ = np.array([(0.335, 0.314, 0.246), (0.205, 0.222, 0.232), (0.340, 0.205, 0.135), (0.105, 0.092, 0.088), (0.300, 0.045, 0.040)]); base = np.where(sel[:, None], selce_[np.clip((c[:, 1] * 5).astype(int), 0, 4)] * 1.35, base); base = np.where(((m == CARBONE) & (uv[:, 1] > 26))[:, None], np.array([0.085, 0.070, 0.050]), base)
    base = base * (0.80 + 0.40 * u2[:, 1:2]) * (0.35 + 0.65 * liscio(0.1, 0.8, c[:, :1])) * (1 + 0.35 * c[:, 2:3]); fa = np.isin(m, (LUCE, CARTA))[:, None]; tela = []; cen = (p.min(0) + p.max(0)) / 2; mis = p.max(0) - p.min(0)
    for yaw, su in viste:
        a, b = np.radians(yaw), np.radians(su); gu = -V(np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)); ds = np.cross(gu, V(0, 1, 0)); ds /= np.linalg.norm(ds); up = np.cross(ds, gu); q = p - cen
        sx, sy, sz = q @ ds, q @ up, q @ gu; largo_, alto_ = (np.ptp(sx), np.ptp(sy)); L = max(int(lato * largo_ / max(largo_, alto_)), 64), max(int(lato * alto_ / max(largo_, alto_)), 64); W, H = L
        if dist > 0:
            pr = dist / np.maximum(sz + dist, 0.05); sx, sy = sx * pr, sy * pr
        sc = min(W / max(np.ptp(sx), 1e-6), H / max(np.ptp(sy), 1e-6)) * 0.97; x = (sx - (sx.min() + sx.max()) / 2) * sc + W / 2; y = H / 2 - (sy - (sy.min() + sy.max()) / 2) * sc
        if ora == "g":
            so = V(-0.55, 0.62, 0.56); so = so / np.linalg.norm(so); luce = np.clip(n @ so, 0, 1)[:, None] * np.array([1.05, 0.98, 0.86]) * 0.95 + (0.5 + 0.5 * n[:, 1:2]) * np.array([0.40, 0.46, 0.58]) * 0.75 + 0.10; rgb = np.where(fa, base * 0.9, base * luce); fondo = (150, 172, 196)
        else:
            lu = V(0.5, 0.7, -0.4); lu = lu / np.linalg.norm(lu); luce = np.clip(n @ lu, 0, 1)[:, None] * np.array([0.10, 0.13, 0.26]) + np.array([0.045, 0.055, 0.12]); rgb = np.where(fa, base * 1.35, base * (luce + u2[:, :1] * np.array([3.0, 1.85, 0.95]))); fondo = (18, 22, 48)
        rgb = np.clip(rgb, 0, 1) ** (1 / 1.9) * 255; prof = np.full(W * H, 1e9); im = np.zeros((W * H, 3)) + np.array(fondo); t = f; xx, yy, zz = x[t], y[t], sz[t]; det = (yy[:, 1] - yy[:, 2]) * (xx[:, 0] - xx[:, 2]) + (xx[:, 2] - xx[:, 1]) * (yy[:, 0] - yy[:, 2])
        ok = (det < -1e-9) & ((sz[t] > -dist + 0.1).all(1) if dist > 0 else True); t, xx, yy, zz, det = t[ok], xx[ok], yy[ok], zz[ok], det[ok]; x0, y0 = np.floor(xx.min(1)).astype(int), np.floor(yy.min(1)).astype(int); w = np.maximum(np.ceil(xx.max(1)) - x0, np.ceil(yy.max(1)) - y0).astype(int) + 1
        for pre, cl in ((0, 3), (3, 5), (5, 8), (8, 12), (12, 18)):                                                     # i piccoli tutti insieme, un punto per volta
            qui = np.where((w > pre) & (w <= cl))[0]
            for j in range(cl if len(qui) else 0):
                for i in range(cl):
                    gx, gy = x0[qui] + i, y0[qui] + j; X, Y, D = xx[qui], yy[qui], det[qui]; u = ((Y[:, 1] - Y[:, 2]) * (gx - X[:, 2]) + (X[:, 2] - X[:, 1]) * (gy - Y[:, 2])) / D; v = ((Y[:, 2] - Y[:, 0]) * (gx - X[:, 2]) + (X[:, 0] - X[:, 2]) * (gy - Y[:, 2])) / D; k = 1 - u - v
                    o = np.where((u >= -1e-3) & (v >= -1e-3) & (k >= -1e-3) & (gx >= 0) & (gx < W) & (gy >= 0) & (gy < H))[0]
                    if not len(o):
                        continue
                    idx = gy[o] * W + gx[o]; Z = zz[qui]; z = u[o] * Z[o, 0] + v[o] * Z[o, 1] + k[o] * Z[o, 2]; od = np.argsort(-z); o, idx, z = o[od], idx[od], z[od]; me = z < prof[idx]; o, idx, z = o[me], idx[me], z[me]; prof[idx] = z; tt = t[qui[o]]
                    im[idx] = u[o, None] * rgb[tt[:, 0]] + v[o, None] * rgb[tt[:, 1]] + k[o, None] * rgb[tt[:, 2]]
        for q_ in np.where(w > 18)[0]:                                                                                  # i grandi uno per uno, tutti i loro punti insieme
            X, Y, Z, D = xx[q_], yy[q_], zz[q_], det[q_]; gx, gy = np.meshgrid(np.arange(max(int(X.min()), 0), min(int(X.max()) + 2, W)), np.arange(max(int(Y.min()), 0), min(int(Y.max()) + 2, H))); gx, gy = gx.ravel(), gy.ravel()
            u = ((Y[1] - Y[2]) * (gx - X[2]) + (X[2] - X[1]) * (gy - Y[2])) / D; v = ((Y[2] - Y[0]) * (gx - X[2]) + (X[0] - X[2]) * (gy - Y[2])) / D; k = 1 - u - v; o = (u >= -1e-4) & (v >= -1e-4) & (k >= -1e-4); idx = gy[o] * W + gx[o]; z = u[o] * Z[0] + v[o] * Z[1] + k[o] * Z[2]; me = z < prof[idx]; idx = idx[me]; prof[idx] = z[me]
            im[idx] = u[o][me, None] * rgb[t[q_, 0]] + v[o][me, None] * rgb[t[q_, 1]] + k[o][me, None] * rgb[t[q_, 2]]
        tela.append(np.clip(im, 0, 255).astype(np.uint8).reshape(H, W, 3))
    H = max(x.shape[0] for x in tela); tela = [np.pad(x, ((H - x.shape[0], 0), (0, 6), (0, 0)), constant_values=40) for x in tela]; os.makedirs(dove, exist_ok=True); esce = os.path.join(dove, "%s_%s.png" % (nome, ora)); Image.fromarray(np.concatenate(tela, 1)).save(esce); return esce


# ------------------------------------------------------------------ il file .glb, e chi costruisce
PUNTI = {}                                              # che cosa → nome della forma → punti annotati (lumi, fumo, ganci…): finiscono nel .json accanto, li legge Scolpiti.punti


SCALA_STRATO = 3.0                                      # nel file una forma sta in sedici metri dal suo mezzo: lo strato, che è largo quanto il villaggio, si scrive rimpicciolito e il nodo lo ingrandisce


def strato(peso, lato=44.0, passo=1.25):
    """Quel che si posa sul lastricato senza toccare il terreno comune: muschio, cenere, il cammino consumato (godot/shader/borgo_terra.gdshader). `peso(x, z)` → (muschio, cenere, cammino), ognuno
    da 0 a 1, nei metri del villaggio; le chiazze e i bordi li fa lo shader, qui basta dire dove e quanto. Rende una forma piana, tenuta solo dove c'è qualcosa: nel nodo va messa
    con misura SCALA_STRATO, due millimetri sopra terra (sotto le pietre scolpite, che cominciano a quattro)."""
    n = int(round(2 * lato / passo)) + 1; u = np.linspace(-lato, lato, n); x, z = np.meshgrid(u, u, indexing="ij"); x, z = x.ravel(), z.ravel(); w = np.clip(np.stack([np.broadcast_to(np.asarray(q, float), x.shape) for q in peso(x, z)], 1), 0, 1)
    f = _facce(n, n); f = f[(w[f].max(2) > 0.02).any(1)]; p = np.stack([x, 0 * x, z], 1) / SCALA_STRATO; v = p[f[:1]]
    if np.cross(v[0, 1] - v[0, 0], v[0, 2] - v[0, 0])[1] < 0:
        f = f[:, ::-1].copy()
    us = np.unique(f); nu = np.zeros(len(p), np.int64); nu[us] = np.arange(len(us)); q = len(us)
    return p[us], np.tile(V(0, 1.0, 0), (q, 1)), np.column_stack([w[us], np.zeros(q)]), nu[f], np.zeros((q, 2)), np.zeros((q, 2))


def lungo(x, z, spezzata):
    """Quanto dista ogni punto da una spezzata di (x, z): per i cammini di `strato`."""
    d = np.full(np.shape(x), 1e9)
    for (ax, az), (bx, bz) in zip(spezzata[:-1], spezzata[1:]):
        vx, vz = bx - ax, bz - az; t = np.clip(((x - ax) * vx + (z - az) * vz) / max(vx * vx + vz * vz, 1e-9), 0, 1); d = np.minimum(d, np.hypot(x - ax - t * vx, z - az - t * vz))
    return d


def annota(che, forma, *punti):
    if leggera():
        return
    PUNTI.setdefault(che, {}).setdefault(forma, []).extend([[round(float(v), 3) for v in p] for p in punti])


VENA = (64.0, -12.0)                                    # la venatura sta in sedici bit: nel file c'è (uv - da) / largo, lo shader la rimette in metri (`venatura`)
RAGGIO = 16.0                                           # anche i punti: nel file vanno da -1 a 1, e uno sono questi metri (mezzo millimetro di passo). Li rimette in metri chi importa: `root_scale`


def _importa_a_misura(dove):
    """Scrive accanto al .glb, nel suo .import, di quanto Godot deve ingrandirlo: lo legge da solo a ogni importazione."""
    import re
    f = dove + ".import"; t = open(f).read() if os.path.exists(f) else '[remap]\n\nimporter="scene"\n\n[params]\n\nnodes/apply_root_scale=true\nnodes/root_scale=1.0\n'; n = re.sub(r"nodes/root_scale=[0-9.]+", "nodes/root_scale=%s" % RAGGIO, t)
    if n != t or not os.path.exists(f):
        with open(f, "w") as fh:
            fh.write(n)


def scrivi(dove, forme):
    """Come `scrivi_glb` di scolpisci.py, con le due venature. Punti e venature in sedici bit, normali in un byte per asse: 24 byte a punto invece di 40."""
    import json, struct
    buf = bytearray(); viste, acc, mesh, nodi = [], [], [], []
    def metti(d, tipo, comp, bers, limiti=None, norma=False, passo=0):
        while len(buf) % 4:
            buf.append(0)
        b = d.tobytes(); viste.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(b), "target": bers, **({"byteStride": passo} if passo else {})}); buf.extend(b); a = {"bufferView": len(viste) - 1, "componentType": comp, "count": len(d) if d.ndim > 1 else d.size, "type": tipo}
        if limiti is not None:
            a["min"], a["max"] = [[int(x) for x in q] for q in limiti]
        if norma:
            a["normalized"] = True
        acc.append(a); return len(acc) - 1
    for nome, (p, n, c, f, uv, u2) in forme.items():
        assert np.abs(p).max() <= RAGGIO, "%s: più grande di %g metri dal suo mezzo" % (nome, RAGGIO); pf = np.column_stack([np.round(p / RAGGIO * 32767), np.zeros(len(p))]).astype("<i2"); at = {"POSITION": metti(pf, "VEC3", 5122, 34962, (pf[:, :3].min(0), pf[:, :3].max(0)), True, 8), "NORMAL": metti(np.column_stack([np.round(np.clip(n, -1, 1) * 127), np.zeros(len(n))]).astype(np.int8), "VEC3", 5120, 34962, None, True, 4), "COLOR_0": metti(np.round(np.clip(c, 0, 1) * 255).astype(np.uint8), "VEC4", 5121, 34962, None, True)}
        q = (uv - VENA[1]) / VENA[0]; assert q.min() >= 0 and q.max() <= 1, "%s: venatura fuori misura, da %.1f a %.1f" % (nome, uv.min(), uv.max())
        at["TEXCOORD_0"] = metti(np.round(q * 65535).astype("<u2"), "VEC2", 5123, 34962, None, True); at["TEXCOORD_1"] = metti(np.round(np.clip(u2, 0, 1) * 65535).astype("<u2"), "VEC2", 5123, 34962, None, True); assert len(p) < 65535, "%s: %d punti, troppi per una forma sola" % (nome, len(p))
        mesh.append({"name": nome, "primitives": [{"attributes": at, "indices": metti(f.reshape(-1).astype("<u2"), "SCALAR", 5123, 34963)}]}); nodi.append({"name": nome, "mesh": len(mesh) - 1})
    while len(buf) % 4:
        buf.append(0)
    g = {"asset": {"version": "2.0", "generator": "borgo.py"}, "extensionsUsed": ["KHR_mesh_quantization"], "scene": 0, "scenes": [{"nodes": list(range(len(nodi)))}], "nodes": nodi, "meshes": mesh, "accessors": acc, "bufferViews": viste, "buffers": [{"byteLength": len(buf)}]}; j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
    with open(dove, "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 12 + 8 + len(j) + 8 + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
    _importa_a_misura(dove)


def leggi(dove):
    import json, struct
    with open(dove, "rb") as fh:
        d = fh.read()
    lj = struct.unpack("<I", d[12:16])[0]; g = json.loads(d[20:20 + lj]); buf = d[28 + lj:]
    def prendi(i):
        a = g["accessors"][i]; t, q = {5126: "<f4", 5121: np.uint8, 5122: "<i2", 5123: "<u2", 5120: np.int8}[a["componentType"]], {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]; v = g["bufferViews"][a["bufferView"]]; w = v.get("byteStride", 0) or q * np.dtype(t).itemsize; w //= np.dtype(t).itemsize
        return np.frombuffer(buf, t, a["count"] * w, v["byteOffset"]).reshape(-1, w)[:, :q]
    r = {}
    for m in g["meshes"]:
        q = m["primitives"][0]; at = q["attributes"]; r[m["name"]] = (prendi(at["POSITION"]) / 32767.0 * RAGGIO, prendi(at["NORMAL"]) / 127.0, prendi(at["COLOR_0"]) / 255.0, prendi(q["indices"]).reshape(-1, 3).astype(np.int64), prendi(at["TEXCOORD_0"]) / 65535.0 * VENA[0] + VENA[1], prendi(at["TEXCOORD_1"]) / 65535.0)
    return r


def asciuga(forma):
    """Via i triangoli nulli e i doppioni: ne bastano una dozzina perché Godot rinunci ai livelli di dettaglio."""
    p, n, c, f, uv, u2 = forma; p = p.astype(np.float32).astype(float); _, dove = np.unique(np.round(p * 1e5).astype(np.int64), axis=0, return_inverse=True); g = dove.ravel()[f]; vivi = np.where((g[:, 0] != g[:, 1]) & (g[:, 1] != g[:, 2]) & (g[:, 0] != g[:, 2]))[0]
    v = p[f[vivi]]; vivi = vivi[np.linalg.norm(np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), axis=1) > 2e-8]; _, uno = np.unique(np.sort(g[vivi], 1), axis=0, return_index=True); f = f[vivi[np.sort(uno)]]; us = np.unique(f); nu = np.zeros(len(p), np.int64); nu[us] = np.arange(len(us))
    return p[us], n[us], c[us], nu[f], uv[us], u2[us]


def dirada(forma, errore=0.008, orlo=0.004, vena=0.018, piega=0.12, luce=0.08, dritta=0.90, giri=14, seme=1):
    """Toglie i punti di cui si può fare a meno: uno per volta scivola su un vicino (che resta com'è, con la sua venatura e la sua luce) se il posto che lascia vuoto resta a meno di `errore` metri dalla
    superficie nuova, e se lì la venatura, le pieghe, la luce dei lumi e la normale che si leggono in mezzo ai punti rimasti sono ancora le sue. Gli orli
    aperti si muovono al più di `orlo`, quelli dove si toccano due pezzi non si muovono. Un sesto dei triangoli in meno, e a tre metri non si vede. Un centimetro però su un lume di carta largo un
    palmo si vede eccome (diventa un prisma): quelli hanno una tolleranza loro."""
    p, n, c, f, uv, u2 = forma; rng = np.random.default_rng(seme); f = f.copy(); Q = len(p); mat = np.round(c[:, 3] * 15).astype(int)
    dato = np.column_stack([uv / vena, c[:, 0] / piega, c[:, 1] / 0.05, c[:, 2] / 0.22, u2[:, 0] / luce, u2[:, 1] / 0.01, mat / 0.01])
    tolto = np.where((mat == LUCE) & (uv[:, 1] > 18), 0.0014 if errore < 0.02 else 0.006, errore)
    _, posto = np.unique(np.round(p * 1e4).astype(np.int64), axis=0, return_inverse=True); posto = posto.ravel(); quanti = np.bincount(posto)[posto]
    for giro in range(giri):
        T = len(f); u = f.reshape(-1); b = f[:, [1, 2, 0]].reshape(-1); d = f[:, [2, 0, 1]].reshape(-1)                                      # angolo per angolo: il punto e i due che gli stanno accanto nella faccia
        fn = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); area = np.linalg.norm(fn, axis=1); fu = fn / np.maximum(area, 1e-12)[:, None]; fc = np.repeat(fu, 3, 0)
        # i lati: uno che compare una volta sola è un orlo
        lo, hi = np.minimum(u, b), np.maximum(u, b); chi, dove, volte = np.unique(lo * Q + hi, return_inverse=True, return_counts=True); dove = dove.ravel(); solo = volte[dove] == 1; troppo = volte[dove] > 2
        orlato = np.zeros(Q, np.int64); np.add.at(orlato, u[solo], 1); np.add.at(orlato, b[solo], 1); fermo = np.zeros(Q, bool); fermo[u[troppo]] = True; fermo[b[troppo]] = True; fermo |= orlato > 2
        A = np.zeros((Q, 6)); xx = np.stack([fc[:, 0] ** 2, fc[:, 1] ** 2, fc[:, 2] ** 2, fc[:, 0] * fc[:, 1], fc[:, 0] * fc[:, 2], fc[:, 1] * fc[:, 2]], 1)
        for i in range(6):
            A[:, i] = np.bincount(u, xx[:, i], Q)
        # ogni lato nei due versi: chi se ne va, dove va
        a0, a1 = chi // Q, chi % Q; via = np.concatenate([a0, a1]); a_ = np.concatenate([a1, a0]); orl = np.concatenate([volte == 1] * 2); g = p[a_] - p[via]; M = A[via]; l = np.linalg.norm(g, axis=1)
        costo = M[:, 0] * g[:, 0] ** 2 + M[:, 1] * g[:, 1] ** 2 + M[:, 2] * g[:, 2] ** 2 + 2 * (M[:, 3] * g[:, 0] * g[:, 1] + M[:, 4] * g[:, 0] * g[:, 2] + M[:, 5] * g[:, 1] * g[:, 2])
        si = ~fermo[via] & ((orlato[via] == 0) | orl) & (costo < (errore * 4) ** 2 * 3) & (np.abs(dato[via, -1] - dato[a_, -1]) < 0.5) & (np.abs(dato[via, -2] - dato[a_, -2]) < 1.0); via, a_, costo, l = via[si], a_[si], costo[si], l[si]
        if not len(via):
            break
        costo = np.sqrt(np.maximum(costo, 0)) + 0.02 * l * rng.uniform(0.2, 1.0, len(l)) + errore * rng.uniform(0, 0.6, len(l)); od = np.lexsort((costo, via)); via, a_, costo = via[od], a_[od], costo[od]; primo = np.r_[True, via[1:] != via[:-1]]; via, a_, costo = via[primo], a_[primo], costo[primo]
        meta = np.full(Q, -1); meta[via] = a_; mio = np.full(Q, np.inf); mio[via] = costo
        # la prova: le facce attorno a chi se ne va, col vicino al suo posto
        t = np.where(meta[u] >= 0)[0]; U, B, D = u[t], b[t], d[t]; W = meta[U]; resta = (B != W) & (D != W); U, B, D, W = U[resta], B[resta], D[resta], W[resta]; vecchia = fc[t][resta]
        e1, e2 = p[B] - p[W], p[D] - p[W]; nn = np.cross(e1, e2); ar = np.linalg.norm(nn, axis=1); nn_ = nn / np.maximum(ar, 1e-12)[:, None]; lu = np.maximum((e1 ** 2).sum(1), np.maximum((e2 ** 2).sum(1), ((e1 - e2) ** 2).sum(1)))
        male = ((nn_ * vecchia).sum(1) < 0.80) | (ar < 0.03 * lu) | (ar < 1e-7); cattivo = np.zeros(Q, bool); cattivo[U[male]] = True
        x = p[U] - p[W]; d11, d12, d22 = (e1 * e1).sum(1), (e1 * e2).sum(1), (e2 * e2).sum(1); x1, x2 = (x * e1).sum(1), (x * e2).sum(1); den = np.maximum(d11 * d22 - d12 * d12, 1e-14); v = (d22 * x1 - d12 * x2) / den; w = (d11 * x2 - d12 * x1) / den
        z = np.stack([1 - v - w, v, w], 1); z = np.clip(z, 0, 1); z /= z.sum(1)[:, None]; punto = z[:, :1] * p[W] + z[:, 1:2] * p[B] + z[:, 2:] * p[D]; lontano = np.linalg.norm(punto - p[U], axis=1); od = np.lexsort((lontano, U)); pr = np.r_[True, U[od][1:] != U[od][:-1]]; k = od[pr]                 # la faccia nuova che gli passa più vicina
        chi_ = U[k]; q = z[k]; letto = q[:, :1] * dato[W[k]] + q[:, 1:2] * dato[B[k]] + q[:, 2:] * dato[D[k]]; nl = q[:, :1] * n[W[k]] + q[:, 1:2] * n[B[k]] + q[:, 2:] * n[D[k]]; nl /= np.maximum(np.linalg.norm(nl, axis=1), 1e-9)[:, None]
        tol = np.where(orlato[chi_] > 0, np.where(quanti[chi_] > 1, 0.0007, np.minimum(orlo, tolto[chi_])), tolto[chi_]); buono = np.zeros(Q, bool); buono[chi_] = (lontano[k] < tol) & (np.abs(letto - dato[chi_]) < 1.0).all(1) & ((nl * n[chi_]).sum(1) > dritta); buono &= ~cattivo
        # insieme se ne vanno solo quelli che non si toccano: passa chi costa meno di tutti i suoi vicini
        mio[~buono] = np.inf; vic = np.full(Q, np.inf); np.minimum.at(vic, u, mio[b]); np.minimum.at(vic, b, mio[u]); va = buono & (mio < vic)
        # e non deve chiudere un anello (due facce sullo stesso posto)
        if va.sum() == 0:
            break
        nuovo = np.arange(Q); nuovo[va] = meta[va]; f = nuovo[f]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]; _, uno = np.unique(np.sort(f, 1), axis=0, return_index=True); f = f[np.sort(uno)]
        if va.sum() < 0.004 * T:
            break
    us = np.unique(f); nu = np.zeros(Q, np.int64); nu[us] = np.arange(len(us)); return p[us], n[us], c[us], nu[f], uv[us], u2[us]


DA_VICINO = dict(errore=0.010, orlo=0.004, vena=0.024, piega=0.14, luce=0.10, dritta=0.88)
DA_LONTANO = dict(errore=0.040, orlo=0.026, vena=0.11, piega=0.34, luce=0.22, dritta=0.66)          # le copie leggere: si vedono da una ventina di metri
INTERE = set()                                          # le forme piccole, fatte coi triangoli giusti fin dall'inizio, che lo script mette tante volte (`Villaggio.sciame`): queste non si diradano


def _da_lontano(fa):
    def f():
        _COPIA[0] = True
        try:
            return fa()
        finally:
            _COPIA[0] = False
    return f


def principale(forme, uscita, dati_in, leggere=(), *_):
    """Costruisce le forme (nome → funzione), le mostra, le scrive nel .glb coi punti annotati accanto. Le opzioni sono quelle di oggetti.py; `--foto` qui dà le anteprime a colori. `leggere`: di
    quali fare anche la copia leggera (`nome_l`)."""
    forme = {n: f for nome, fa in forme.items() for n, f in ([(nome, fa)] + ([(nome + "_l", _da_lontano(fa))] if nome in leggere else []))}
    import argparse, json, pickle, time
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default="", help="cartella delle anteprime a colori, di giorno e di notte"); a.add_argument("--uscita", default=uscita); a.add_argument("--insieme", type=int, default=1, help="(qui se ne fa sempre una per volta)")
    a.add_argument("--dentro", action="store_true", help="con --solo: rifà quelle dette dentro il file che c'è già"); a.add_argument("--viste", default="25:12,-60:14", help="giro:su, … (0 = di faccia)"); a.add_argument("--lato", type=int, default=760); a.add_argument("--dist", type=float, default=0.0, help="da quanti metri (prospettiva)")
    a.add_argument("--centro", default="", help="x,y,z: da vicino, un cubo di --largo metri"); a.add_argument("--largo", type=float, default=2.0); a.add_argument("--ore", default="gn"); a.add_argument("--tieni", default="", help="cartella dove tenere le forme fatte"); a.add_argument("--rifai", action="store_true", help="con --tieni: le rifà"); o = a.parse_args()
    nomi = [x for x in o.solo.split(",") if x] or list(forme); fatte = {}
    for n in nomi:
        t0 = time.time(); tieni = os.path.join(o.tieni, n + ".pkl") if o.tieni else ""
        if tieni and not o.rifai and os.path.exists(tieni):
            with open(tieni, "rb") as fh:
                forma, punti = pickle.load(fh)
        else:
            for v in PUNTI.values():
                v.pop(n, None)
            intera = (n[:-2] if n.endswith("_l") else n) in INTERE; forma = asciuga(forme[n]() if intera else dirada(forme[n](), **(DA_LONTANO if n.endswith("_l") else DA_VICINO))); punti = {k: v[n] for k, v in PUNTI.items() if n in v}
            if tieni:
                os.makedirs(o.tieni, exist_ok=True)
                with open(tieni, "wb") as fh:
                    pickle.dump((forma, punti), fh)
        fatte[n] = (forma, punti); p = forma[0]; print("%-22s %6d punti %6d triangoli  da %s a %s  %.0f s" % (n, len(p), len(forma[3]), np.round(p.min(0), 2).tolist(), np.round(p.max(0), 2).tolist(), time.time() - t0), flush=True)
        if o.foto:
            vista = forma; viste = [tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")]
            if o.centro:
                m = (np.abs(p - np.array([float(v) for v in o.centro.split(",")])) < o.largo / 2).all(1); f = forma[3][m[forma[3]].all(1)]; us = np.unique(f); nu = np.zeros(len(p), int); nu[us] = np.arange(len(us)); vista = (p[us], forma[1][us], forma[2][us], nu[f], forma[4][us], forma[5][us])
            for ora in o.ore:
                anteprima(o.foto, n + ("_vicino" if o.centro else ""), vista, o.lato, viste, ora, dist=o.dist)
    if o.solo and not o.dentro:
        return
    prima = leggi(o.uscita) if o.dentro and os.path.exists(o.uscita) else {}; dati = json.load(open(dati_in)) if o.dentro and os.path.exists(dati_in) else {}
    for n, (forma, punti) in fatte.items():
        prima[n] = forma
        for v in dati.values():
            v.pop(n, None)
        for k, v in punti.items():
            dati.setdefault(k, {})[n] = v
    prima = {n: prima[n] for n in forme if n in prima}; scrivi(o.uscita, prima)
    if o.uscita == uscita:
        with open(dati_in, "w") as fh:
            json.dump({k: {n: v[n] for n in forme if n in v} for k, v in dati.items() if v}, fh, separators=(",", ":"))
    print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB,", len(prima), "forme,", sum(len(x[3]) for x in prima.values()), "triangoli")
