"""Gli attrezzi di belve.py: i volumi, la griglia, la superficie, la semplificazione, i pesi delle ossa e l'anteprima. Le bestie stanno di là.

La strada, dalla formula alla bestia:
    Volumi            un elenco di forme (palle, tubi, tronchi, lame di pelo), ognuna con la sua scatola: fuori di lì non si calcola niente
    superficie        la pelle dove la somma vale zero, su una griglia fine; dentro una scatola (la testa) il passo è la metà, cucito senza fessure
    semplifica        via i triangoli dove la forma è piatta, restano sulle punte, sulle pieghe e sul muso (quadriche d'errore, a molti spigoli per volta)
    Volumi.normali …  normali, pieghe e spigoli si ricavano dalla formula nel punto esatto, non dalla rete semplificata: per questo pare più fitta di com'è

Spazio dei modelli: y in alto, la bestia guarda verso +z, +x è la sua sinistra. Metri. Solo numpy (e PIL per l'anteprima).
"""
import sys

import numpy as np

F = np.float32


def V(*a):
    return np.array(a, dtype=np.float64)


def unito(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def giro(asse, gradi):
    """Rotazione attorno a un asse (0 = x, 1 = y, 2 = z)."""
    a = np.radians(gradi); c, s = np.cos(a), np.sin(a)
    return {0: np.array([[1, 0, 0], [0, c, -s], [0, s, c]]), 1: np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]), 2: np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])}[asse]


def liscio(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def curva(punti, valori=None, n=4):
    """Una curva dolce che passa per tutti i punti (e i valori, uno o più per punto, che li accompagnano): n tratti fra un punto e l'altro."""
    q = np.asarray(punti, float)
    k = q.shape[1]
    if valori is not None:
        v = np.asarray(valori, float)
        q = np.concatenate([q, v.reshape(len(q), -1)], 1)
    q = np.vstack([2 * q[0] - q[1], q, 2 * q[-1] - q[-2]])
    esce = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.linspace(0, 1, n, endpoint=False):
            esce.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    esce.append(q[-2])
    esce = np.array(esce)
    if valori is None:
        return esce
    v = np.maximum(esce[:, k:], np.asarray(valori, float).reshape(len(punti), -1).min(0))
    return esce[:, :k], v[:, 0] if np.ndim(valori) == 1 else v


# ------------------------------------------------------------------ le forme
# Ogni forma sa dire quanto dista un punto (x, y, z: tabelle che si combinano fra loro, anche tre assi di una griglia) e in che scatola sta; `mossa(f)` è la
# stessa forma dopo che `f` ha spostato i suoi punti (Locale.storce: le proporzioni di una testa).
def _gonfia(f, p, e=1e-3):
    """Di quanto `f` ingrandisce di traverso (in media fra x e y) attorno a ogni punto."""
    p = np.atleast_2d(p)
    return np.array([np.mean([np.linalg.norm(f(q + V(*(e * np.eye(3)[i]))) - f(q - V(*(e * np.eye(3)[i])))) / (2 * e) for i in (0, 1)]) for q in p])


class Palla:
    """Un ellissoide: centro, raggi, girato di `gira` (le colonne sono i suoi assi)."""
    def __init__(self, c, r, gira=None):
        self.c, self.r = V(*c), V(*r)
        self.R = np.eye(3) if gira is None else np.asarray(gira, float)
        m = np.sqrt(((self.R * self.r) ** 2).sum(1))
        self.mn, self.mx = self.c - m, self.c + m

    def dista(self, x, y, z):
        x, y, z = x - F(self.c[0]), y - F(self.c[1]), z - F(self.c[2])
        R = self.R.astype(F); a = b = 0
        for i in range(3):
            q = (x * R[0, i] + y * R[1, i] + z * R[2, i]) / F(self.r[i])
            a = a + q * q; b = b + (q / F(self.r[i])) ** 2
        a = np.sqrt(a)
        return a * (a - 1) / np.maximum(np.sqrt(b), F(1e-6))

    def mossa(self, f):
        e = 1e-3; J = np.stack([(f(self.c + e * np.eye(3)[i]) - f(self.c - e * np.eye(3)[i])) / (2 * e) for i in range(3)], 1)
        return Palla(f(self.c), self.r * np.linalg.norm(J @ self.R, axis=0), self.R)


class Tubo:
    """Una catena di capsule lungo una curva: raggi diversi da punto a punto. `piatto` = (sx, sy, sz): più di 1 lo schiaccia lungo quell'asse."""
    def __init__(self, punti, raggi, piatto=None, n=4, retto=False):
        self.dati = (np.asarray(punti, float), np.asarray(raggi, float), piatto, n, retto)
        self.p, self.r = (self.dati[0], self.dati[1]) if retto or len(punti) < 3 else curva(punti, raggi, n)
        self.s = np.ones(3) if piatto is None else V(*piatto)
        m = self.r.max() / np.minimum(self.s, 1e9)
        self.mn, self.mx = self.p.min(0) - m, self.p.max(0) + m

    def dista(self, x, y, z):
        s = self.s.astype(F); x, y, z = x * s[0], y * s[1], z * s[2]
        p = (self.p * self.s).astype(F); r = self.r.astype(F); d = None
        for i in range(len(p) - 1):
            a, ab = p[i], p[i + 1] - p[i]
            u, v, w = x - a[0], y - a[1], z - a[2]
            t = np.clip((u * ab[0] + v * ab[1] + w * ab[2]) / max(float(ab @ ab), 1e-10), 0, 1)
            q = np.sqrt((u - t * ab[0]) ** 2 + (v - t * ab[1]) ** 2 + (w - t * ab[2]) ** 2) - (r[i] + (r[i + 1] - r[i]) * t)
            d = q if d is None else np.minimum(d, q)
        return d / F(self.s.max())

    def mossa(self, f):
        return Tubo(f(self.dati[0]), self.dati[1] * _gonfia(f, self.dati[0]), *self.dati[2:])


class Tronco:
    """Il profilo disegnato: sezioni ovali infilate lungo z. Ogni riga: (z, cima, fondo, mezza larghezza[, quanto è più stretto in basso[, quadro]]). È il
    modo più diretto di dare la sagoma a un corpo o a un muso: cima e fondo sono le due righe che si vedono di lato, la larghezza quella che si vede
    dall'alto. `quadro`: 2 = ovale, 3 e più = squadrato."""
    def __init__(self, righe, quadro=2.0, n=6):
        t = np.array([(list(r) + [0.0, quadro][len(r) - 4:])[:6] for r in righe], float)
        t = t[np.argsort(t[:, 0])]; self.dati = (t, quadro, n)
        self.t = curva(t, n=n)
        self.t[:, 0] = np.maximum.accumulate(self.t[:, 0]); self.t[:, 3] = np.maximum(self.t[:, 3], t[:, 3].min())
        l = self.t[:, 3].max() * 1.15
        self.mn, self.mx = V(-l, self.t[:, 2].min(), self.t[0, 0]), V(l, self.t[:, 1].max(), self.t[-1, 0])

    def mossa(self, f):
        t = self.dati[0].copy(); o = np.zeros(len(t)); z = t[:, 0].copy()
        t[:, 1], t[:, 2], t[:, 3] = f(np.stack([o, t[:, 1], z], 1))[:, 1], f(np.stack([o, t[:, 2], z], 1))[:, 1], f(np.stack([t[:, 3], o, z], 1))[:, 0]
        t[:, 0] = f(np.stack([o, o, z], 1))[:, 2]
        return Tronco(t, *self.dati[1:])

    def dista(self, x, y, z):
        k = np.clip(z, F(self.t[0, 0]), F(self.t[-1, 0]))
        su, giu, la, st, e = (np.interp(k, self.t[:, 0], self.t[:, i]).astype(F) for i in (1, 2, 3, 4, 5))
        c, h = (su + giu) / 2, np.maximum((su - giu) / 2, F(1e-3))
        v = y - c; u = np.abs(x) / np.maximum(la * (1 + st * np.clip(v / h, -1, 1)), F(1e-3)); vv = np.abs(v) / h
        if (self.t[:, 5] == 2).all():
            q = np.sqrt(u * u + vv * vv)
        else:
            q = (np.maximum(u, F(1e-6)) ** e + np.maximum(vv, F(1e-6)) ** e) ** (1 / e)
        q = np.maximum(q, F(1e-4))
        d = np.sqrt(x * x + v * v) * (q - 1) / q
        d = np.where(q < 0.3, -np.minimum(la, h) * (1 - q), d)
        fuori = np.abs(z - k)
        return np.where(fuori > 0, np.sqrt(np.maximum(d, 0) ** 2 + fuori ** 2), d)


class Lama:
    """Una lama di pelo (o un orecchio, o una lingua): va lungo una spezzata, larga `largo` e spessa `spesso` da punto a punto, distesa sul piano di cui
    `normali` è il diritto. La sezione è un ovale schiacciato (a lente, coi bordi taglienti, la griglia li mangia a denti di sega); `cresta` (0…1) le mette
    uno spigolo in mezzo, che prende luce da una parte sola."""
    def __init__(self, punti, normali, largo, spesso, cresta=0.35):
        self.p, self.n = np.asarray(punti, float), unito(normali)
        self.l, self.h, self.cresta = np.asarray(largo, float), np.asarray(spesso, float), cresta
        m = np.maximum(self.l, self.h)[:, None]
        self.mn, self.mx = (self.p - m).min(0), (self.p + m).max(0)
        q = np.linalg.norm(np.diff(self.p, axis=0), axis=1)
        self.strada = np.concatenate([[0], np.cumsum(q)]) / max(q.sum(), 1e-9)

    def mossa(self, f):
        g = _gonfia(f, self.p)
        return Lama(f(self.p), self.n, self.l * g, self.h * g, self.cresta)

    def dista_lungo(self, x, y, z):
        """La distanza e a che punto della lama sta: 0 alla radice, 1 in punta."""
        p, n, l, h = self.p.astype(F), self.n.astype(F), self.l.astype(F), self.h.astype(F)
        c = F(self.cresta); d = s = None
        for i in range(len(p) - 1):
            a, ab = p[i], p[i + 1] - p[i]
            u, v, w = x - a[0], y - a[1], z - a[2]
            t = np.clip((u * ab[0] + v * ab[1] + w * ab[2]) / max(float(ab @ ab), 1e-10), 0, 1)
            u, v, w = u - t * ab[0], v - t * ab[1], w - t * ab[2]
            dn = n[i + 1] - n[i]
            su = u * (n[i, 0] + t * dn[0]) + v * (n[i, 1] + t * dn[1]) + w * (n[i, 2] + t * dn[2])
            q = u * u + v * v + w * w
            la = np.sqrt(np.maximum(q - su * su, 0)) / (l[i] + (l[i + 1] - l[i]) * t)
            su = np.abs(su) / ((h[i] + (h[i + 1] - h[i]) * t) * (1 - c * np.minimum(la, 1)))
            k = np.maximum(np.sqrt(su * su + la * la), F(1e-4))
            q = np.sqrt(q) * (k - 1) / k; t = self.strada[i] + (self.strada[i + 1] - self.strada[i]) * t
            if d is None:
                d, s = q, t
            else:
                m = q < d
                d, s = np.where(m, q, d), np.where(m, t, s)
        return d, s

    def dista(self, x, y, z):
        return self.dista_lungo(x, y, z)[0]

    def lungo(self, x, y, z):
        return self.dista_lungo(x, y, z)[1]


class Taglio:
    """Una forma tenuta solo da una parte di un piano (punto, verso che resta fuori)."""
    def __init__(self, forma, punto, fuori):
        self.f, self.p, self.v = forma, V(*punto), unito(V(*fuori)); self.mn, self.mx = forma.mn, forma.mx

    def dista(self, x, y, z):
        v = self.v.astype(F); p = self.p
        return np.maximum(self.f.dista(x, y, z), (x - F(p[0])) * v[0] + (y - F(p[1])) * v[1] + (z - F(p[2])) * v[2])


class Specchio:
    """La stessa forma dall'altra parte (x cambia segno)."""
    def __init__(self, forma):
        self.f = forma; self.mn, self.mx = forma.mn * V(-1, 1, 1), forma.mx * V(-1, 1, 1)
        self.mn, self.mx = np.minimum(self.mn, self.mx), np.maximum(self.mn, self.mx)

    def dista(self, x, y, z):
        return self.f.dista(-x, y, z)


class Posta:
    """Una forma disegnata in un altro spazio (la testa nel suo, col muso verso +z): girata, ingrandita e messa al suo posto."""
    def __init__(self, forma, gira, dove, grande=1.0):
        self.f, self.R, self.o, self.k = forma, np.asarray(gira, float), V(*dove), float(grande)
        a = np.array([[(forma.mn, forma.mx)[i][0], (forma.mn, forma.mx)[j][1], (forma.mn, forma.mx)[l][2]] for i in (0, 1) for j in (0, 1) for l in (0, 1)])
        a = a * self.k @ self.R.T + self.o
        self.mn, self.mx = a.min(0), a.max(0)

    def dista(self, x, y, z):
        x, y, z = x - F(self.o[0]), y - F(self.o[1]), z - F(self.o[2])
        R = self.R / self.k
        return self.f.dista(*(x * F(R[0, i]) + y * F(R[1, i]) + z * F(R[2, i]) for i in range(3))) * F(self.k)


# ------------------------------------------------------------------ la somma dei volumi
class Voce:
    __slots__ = ('forma', 'k', 'verso', 'parte', 'gruppo', 'n', 'punta')


class Volumi:
    """La bestia che cresce: si aggiungono e si tolgono forme, in ordine. Ogni voce ricorda la parte (che colore avrà: la casella dello shader) e il gruppo
    (busto, collo, zampa…: serve a pesi e pelo)."""
    def __init__(self):
        self.voci = []

    def _voce(self, forma, k, verso, parte, gruppo, punta=None):
        v = Voce(); v.forma, v.k, v.verso, v.parte, v.gruppo, v.n, v.punta = forma, float(k), verso, parte, gruppo, len(self.voci), punta
        self.voci.append(v)
        return v

    def lama(self, forma, k, punta=0.001, parte=0, gruppo='pelo'):
        """Aggiunge una lama di pelo: alla radice si fonde col corpo (`k`), in punta se ne stacca (`punta`)."""
        return self._voce(forma, k, 1, parte, gruppo, punta)

    def piu(self, forma, k=0.0, parte=0, gruppo='', due=False):
        """Aggiunge una forma, raccordata per `k` metri. `due`: anche quella dell'altro lato."""
        self._voce(forma, k, 1, parte, gruppo)
        if due:
            self._voce(Specchio(forma), k, 1, parte, gruppo.replace('S', 'D'))
        return self

    def meno(self, forma, k=0.0, parte=None, gruppo='', due=False):
        """Scava. `parte`: di che colore resta il cavo (None = quello che c'era)."""
        self._voce(forma, k, -1, parte, gruppo)
        if due:
            self._voce(Specchio(forma), k, -1, parte, gruppo.replace('S', 'D'))
        return self

    def scatola(self):
        q = [v.forma for v in self.voci if v.verso > 0]
        return np.min([f.mn for f in q], 0), np.max([f.mx for f in q], 0)

    def griglia(self, mn, n, passo, chi=True):
        """La somma su tutti i punti di una griglia (mn, quanti, passo): distanza e, se `chi`, la voce che sta in superficie."""
        D = np.full(tuple(n), 9.0, F); C = np.full(tuple(n), -1, np.int16) if chi else None
        assi = [(mn[i] + passo * np.arange(n[i])).astype(F) for i in range(3)]
        for v in self.voci:
            m = v.k + 2.6 * passo
            a = np.maximum(np.floor((v.forma.mn - m - mn) / passo).astype(int), 0); b = np.minimum(np.ceil((v.forma.mx + m - mn) / passo).astype(int) + 1, n)
            if (b <= a).any():
                continue
            q = tuple(slice(a[i], b[i]) for i in range(3))
            D[q], c = _fondi(D[q], v, assi[0][q[0]][:, None, None], assi[1][q[1]][None, :, None], assi[2][q[2]][None, None, :])
            if chi:
                C[q] = np.where(c, v.n, C[q])
        return D, C

    def in_punti(self, p, margine=0.0, chi=False, solo=None):
        """La somma in punti sparsi (vicini alla superficie, o più lontani se `margine` li copre)."""
        p = np.asarray(p, F); d = np.full(len(p), 9.0, F); c = np.full(len(p), -1, np.int32)
        for v in self.voci:
            if solo is not None and not solo(v):
                continue
            m = v.k + 0.012 + margine
            a, b = v.forma.mn - m, v.forma.mx + m
            i = np.flatnonzero((p[:, 2] > a[2]) & (p[:, 2] < b[2]))
            if len(i) == 0:
                continue
            i = i[(p[i, 1] > a[1]) & (p[i, 1] < b[1]) & (p[i, 0] > a[0]) & (p[i, 0] < b[0])]
            if len(i) == 0:
                continue
            d[i], s = _fondi(d[i], v, p[i, 0], p[i, 1], p[i, 2])
            c[i[s]] = v.n
        return (d, c) if chi else d

    def pendenza(self, p, e, **k):
        return np.stack([self.in_punti(p + V(*(e * np.eye(3)[i])), **k) - self.in_punti(p - V(*(e * np.eye(3)[i])), **k) for i in range(3)], 1).astype(float) / (2 * e)

    def posa(self, p, passo, giri=3, **k):
        """Porta i punti proprio sulla superficie (mai più in là di `passo`)."""
        casa = p.copy()
        for _ in range(giri):
            g = self.pendenza(p, passo * 0.35, **k); d = self.in_punti(p, **k).astype(float)
            p = p - (d / np.maximum((g * g).sum(1), 0.08))[:, None] * g
            s = p - casa; l = np.linalg.norm(s, axis=1, keepdims=True)
            p = casa + s * np.minimum(1, passo / np.maximum(l, 1e-9))
        return p


def appoggia(volumi, punti, alza=0.0, giri=14):
    """Porta dei punti messi a occhio sulla pelle che c'è già, e li alza (o affonda) di tanto: così sopracciglia, labbra, orecchie e ciuffi stanno attaccati
    al corpo anche quando lo si ritocca. Rende i punti e le normali."""
    p = np.atleast_2d(np.asarray(punti, float)).copy()
    for _ in range(giri):
        d = volumi.in_punti(p, margine=0.10).astype(float); g = unito(volumi.pendenza(p, 0.004, margine=0.10))
        p = p - g * np.clip(d, -0.02, 0.02)[:, None]
    n = unito(volumi.pendenza(p, 0.006, margine=0.10))
    return p + n * np.broadcast_to(np.asarray(alza, float), (len(p),))[:, None], n


def _fondi(a, v, x, y, z):
    """a (quello che c'è) con la voce nuova: unione o scavo, raccordati. Rende anche dove comanda la voce."""
    k = F(v.k)
    if v.punta is None:
        b = v.forma.dista(x, y, z)
    else:
        b, t = v.forma.dista_lungo(x, y, z)
        k = F(v.punta) + (k - F(v.punta)) * np.maximum(1 - F(1.25) * t, 0) ** 2
    if v.verso > 0:
        c = b < a
        if v.k <= 0:
            return np.minimum(a, b), c
        h = np.clip(F(0.5) + F(0.5) * (b - a) / k, 0, 1)
        return b + (a - b) * h - k * h * (1 - h), c
    c = (-b > a) & (v.parte is not None)
    if v.k <= 0:
        return np.maximum(a, -b), c
    h = np.clip(F(0.5) + F(0.5) * (a + b) / k, 0, 1)
    return -(b + (-a - b) * h - k * h * (1 - h)), c


# ------------------------------------------------------------------ dalla formula alla superficie
def _spigoli(S, D, mn, passo, base=(0, 0, 0)):
    """Gli spigoli della griglia attraversati dalla superficie: (asse, indici del primo capo, il primo capo è fuori?, dove)."""
    esce = []
    for a in range(3):
        g = [slice(None)] * 3; h = [slice(None)] * 3
        g[a] = slice(0, -1); h[a] = slice(1, None)
        i = np.argwhere(S[tuple(g)] != S[tuple(h)])
        if len(i) == 0:
            continue
        j = i.copy(); j[:, a] += 1
        da, db = D[tuple(i.T)].astype(float), D[tuple(j.T)].astype(float)
        p = i.astype(float); p[:, a] += np.clip(da / (da - db), 0.02, 0.98)
        esce.append((a, i + np.array(base), da >= 0, mn + passo * (p + np.array(base))))
    return esce


INTORNO = ((-1, -1), (0, -1), (0, 0), (-1, 0))


def superficie(volumi, passo, fine=None, margine=0.03):
    """La pelle dei volumi: un punto per cella, nel mezzo di dove gli spigoli la attraversano. `fine` = (mn, mx): lì dentro il passo è la metà, e le due
    griglie si cuciono spigolo per spigolo. Rende punti, triangoli e la voce che comanda ogni triangolo."""
    mn, mx = volumi.scatola(); mn, mx = mn - margine, mx + margine
    n = np.ceil((mx - mn) / passo).astype(int) + 1
    D, _ = volumi.griglia(mn, n, passo, chi=False)
    if min(D[0].min(), D[-1].min(), D[:, 0].min(), D[:, -1].min(), D[:, :, 0].min(), D[:, :, -1].min()) < 0:
        print('  attenzione: la forma tocca il bordo della griglia', file=sys.stderr)
    Ncel = n + 1                                                      # chiavi delle celle grosse: 0 … prodotto
    chiave = lambda c: (c[:, 0] * Ncel[1] + c[:, 1]) * Ncel[2] + c[:, 2]
    tutte = []                                                        # (chiavi delle 4 celle, fuori, dove)
    if fine is not None:
        A = np.maximum(np.floor((np.asarray(fine[0]) - mn) / passo).astype(int), 1); B = np.minimum(np.ceil((np.asarray(fine[1]) - mn) / passo).astype(int), n - 2)
        m = 2 * (B - A) + 1
        Df, _ = volumi.griglia(mn + passo * A, m, passo / 2, chi=False)
        D[A[0]:B[0] + 1, A[1]:B[1] + 1, A[2]:B[2] + 1] = Df[::2, ::2, ::2]
        salto = int(np.prod(Ncel))
        for a, i, fuori, dove in _spigoli(Df < 0, Df, mn + passo * A, passo / 2):
            u, w = [(1, 2), (2, 0), (0, 1)][a]
            quattro = []
            for du, dw in INTORNO:
                c = i.copy(); c[:, u] += du; c[:, w] += dw
                dentro = ((c >= 0) & (c < m - 1)).all(1)
                quattro.append(np.where(dentro, salto + (c[:, 0] * m[1] + c[:, 1]) * m[2] + c[:, 2], chiave(np.floor_divide(c, 2) + A)))
            tutte.append((np.stack(quattro, 1), fuori, dove))
    for a, i, fuori, dove in _spigoli(D < 0, D, mn, passo):
        u, w = [(1, 2), (2, 0), (0, 1)][a]
        if fine is not None:                                          # gli spigoli dentro la scatola fine (o sul suo bordo) li ha già fatti lei
            resta = ~((i[:, a] >= A[a]) & (i[:, a] < B[a]) & (i[:, u] >= A[u]) & (i[:, u] <= B[u]) & (i[:, w] >= A[w]) & (i[:, w] <= B[w]))
            i, fuori, dove = i[resta], fuori[resta], dove[resta]
        quattro = []
        for du, dw in INTORNO:
            c = i.copy(); c[:, u] += du; c[:, w] += dw
            quattro.append(chiave(c))
        tutte.append((np.stack(quattro, 1), fuori, dove))
    q, fuori, dove = (np.concatenate([t[k] for t in tutte]) for k in range(3))
    _, ind = np.unique(q, return_inverse=True); ind = ind.reshape(q.shape)
    nv = ind.max() + 1
    conta = np.bincount(ind.ravel(), minlength=nv)
    P = np.stack([np.bincount(ind.ravel(), np.repeat(dove[:, k], 4), nv) for k in range(3)], 1) / conta[:, None]
    ind = np.where(fuori[:, None], ind[:, ::-1], ind)
    corta = (np.linalg.norm(P[ind[:, 0]] - P[ind[:, 2]], axis=1) <= np.linalg.norm(P[ind[:, 1]] - P[ind[:, 3]], axis=1))[:, None]
    T = np.concatenate([np.where(corta, ind[:, [0, 1, 2]], ind[:, [1, 2, 3]]), np.where(corta, ind[:, [0, 2, 3]], ind[:, [1, 3, 0]])])
    T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0])]
    return P, T


def pezzi_uniti(T, nv):
    """A che pezzo (isola) appartiene ogni punto."""
    lab = np.arange(nv)
    while True:
        m = lab.copy()
        for a, b in ((0, 1), (1, 2), (2, 0)):
            np.minimum.at(m, T[:, a], lab[T[:, b]]); np.minimum.at(m, T[:, b], lab[T[:, a]])
        m = m[m]
        if (m == lab).all():
            return lab
        lab = m


def tieni_grandi(P, T, quanti=60):
    """Butta le briciole (isole con meno di `quanti` triangoli: punte di pelo staccate dalla griglia)."""
    lab = pezzi_uniti(T, len(P)); c = np.bincount(lab[T[:, 0]], minlength=len(P))
    return compatta(P, T[c[lab[T[:, 0]]] >= quanti])


def compatta(P, T, *altro):
    usati = np.unique(T); nuovo = np.full(len(P), -1, np.int64); nuovo[usati] = np.arange(len(usati))
    return (P[usati], nuovo[T]) + tuple(a[usati] for a in altro)


# ------------------------------------------------------------------ meno triangoli
def _quadriche(n, d, peso):
    return np.stack([n[:, 0] * n[:, 0], n[:, 0] * n[:, 1], n[:, 0] * n[:, 2], n[:, 0] * d, n[:, 1] * n[:, 1], n[:, 1] * n[:, 2], n[:, 1] * d, n[:, 2] * n[:, 2], n[:, 2] * d, d * d], 1) * peso[:, None]


def _errore(Q, p):
    x, y, z = p.T
    return (Q[:, 0] * x * x + 2 * Q[:, 1] * x * y + 2 * Q[:, 2] * x * z + 2 * Q[:, 3] * x + Q[:, 4] * y * y + 2 * Q[:, 5] * y * z + 2 * Q[:, 6] * y + Q[:, 7] * z * z + 2 * Q[:, 8] * z + Q[:, 9])


def semplifica(P, T, meta, peso=None, parte=None, seme=3, parla=False):
    """Riduce la rete a circa `meta` triangoli togliendo prima gli spigoli che non cambiano la forma (quadriche d'errore di Garland e Heckbert). A ogni giro
    se ne tolgono molti insieme, scelti in modo che nessuno tocchi i vicini di un altro. `peso`: importanza di ogni punto (il muso più della pancia);
    `parte`: colore di ogni triangolo: dove cambia, il confine resta dov'è. Rende punti, triangoli, parti."""
    P = P.astype(float).copy(); T = T.copy(); nv = len(P); caso = np.random.default_rng(seme)
    parte = np.zeros(len(T), int) if parte is None else np.asarray(parte).copy()
    peso = np.ones(nv) if peso is None else np.array(peso, float)
    a, b, c = P[T[:, 0]], P[T[:, 1]], P[T[:, 2]]
    n = np.cross(b - a, c - a); ar = np.linalg.norm(n, axis=1); n /= np.maximum(ar, 1e-15)[:, None]
    q = _quadriche(n, -(n * a).sum(1), ar * peso[T].mean(1))
    Q = np.stack([np.bincount(T.ravel(), np.repeat(q[:, k], 3), nv) for k in range(10)], 1)
    # i confini fra le parti: un piano ritto sullo spigolo, che costa caro lasciare
    s = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1); f = np.tile(np.arange(len(T)), 3)
    k = s[:, 0] * nv + s[:, 1]; o = np.argsort(k, kind='stable'); k, s, f = k[o], s[o], f[o]
    u = np.flatnonzero((k[1:] == k[:-1]) & (parte[f[1:]] != parte[f[:-1]]))
    if len(u):
        e = P[s[u, 1]] - P[s[u, 0]]; l = np.linalg.norm(e, axis=1)
        for g in (f[u], f[u + 1]):
            m = unito(np.cross(e, n[g]))
            q = _quadriche(m, -(m * P[s[u, 0]]).sum(1), l * l * 3.0 * peso[s[u, 0]])
            for j in range(2):
                for h in range(10):
                    Q[:, h] += np.bincount(s[u, j], q[:, h], nv)
    media = np.median(ar) * 0.5; guai = np.zeros(nv)
    giri = vuoti = largo = 0                                          # `largo`: quanto si è di manica larga con triangoli che si girano o si assottigliano; cresce quando non si scende più
    while len(T) > meta and giri < 300 and vuoti < 12:
        giri += 1; erano = len(T)
        s = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1)
        k = np.unique(s[:, 0] * nv + s[:, 1]); A, B = k // nv, k % nv
        q = Q[A] + Q[B]
        # il punto che sbaglia meno
        c00 = q[:, 4] * q[:, 7] - q[:, 5] ** 2; c01 = q[:, 2] * q[:, 5] - q[:, 1] * q[:, 7]; c02 = q[:, 1] * q[:, 5] - q[:, 2] * q[:, 4]
        c11 = q[:, 0] * q[:, 7] - q[:, 2] ** 2; c12 = q[:, 1] * q[:, 2] - q[:, 0] * q[:, 5]; c22 = q[:, 0] * q[:, 4] - q[:, 1] ** 2
        det = q[:, 0] * c00 + q[:, 1] * c01 + q[:, 2] * c02
        tr = (q[:, 0] + q[:, 4] + q[:, 7]) / 3
        ok = det > 1e-4 * tr ** 3
        det = np.where(ok, det, 1.0)
        x = -np.stack([c00 * q[:, 3] + c01 * q[:, 6] + c02 * q[:, 8], c01 * q[:, 3] + c11 * q[:, 6] + c12 * q[:, 8], c02 * q[:, 3] + c12 * q[:, 6] + c22 * q[:, 8]], 1) / det[:, None]
        pa, pb = P[A], P[B]; mezzo = (pa + pb) / 2; lung = np.linalg.norm(pb - pa, axis=1)
        ok &= np.linalg.norm(x - mezzo, axis=1) < lung * 1.2
        prove = np.stack([pa, pb, mezzo], 1); err = np.stack([_errore(q, prove[:, i]) for i in range(3)], 1)
        m = np.argmin(err, 1); dove = np.where(ok[:, None], x, prove[np.arange(len(m)), m])
        costo = (np.maximum(_errore(q, dove), 0) + 1e-5 * lung ** 2 * media * (peso[A] + peso[B])) * 5.0 ** np.maximum(guai[A], guai[B])
        # chi va per primo: i meno cari, un po' mescolati (sennò a ogni giro se ne trovano pochi che non si toccano)
        manca = (len(T) - meta) / 2
        u = min(len(costo) - 1, int(max(len(costo) * (.36 if len(T) > 4 * meta else .24), manca * 1.5)))
        i = np.flatnonzero(costo <= np.partition(costo, u)[u])
        voto = np.log(costo[i] + 1e-30) + 1.6 * caso.random(len(i))
        r = np.empty(len(i), np.int64); r[np.argsort(voto)] = np.arange(len(i))
        INF = len(i) + 1
        m1 = np.full(nv, INF); np.minimum.at(m1, A[i], r); np.minimum.at(m1, B[i], r)
        m2 = m1.copy(); np.minimum.at(m2, A, m1[B]); np.minimum.at(m2, B, m1[A])
        sel = i[(m2[A[i]] == r) & (m2[B[i]] == r)]                    # nessun triangolo tocca due spigoli scelti
        if len(sel) == 0:
            vuoti += 1; continue
        if len(sel) > manca:
            sel = sel[np.argsort(costo[sel])[:max(1, int(np.ceil(manca)))]]
        # nessun buco: i due capi devono avere in comune solo i due vicini dei triangoli che spariscono
        n_sel = len(sel); di = np.full(nv, -1, np.int64); di[A[sel]] = np.arange(n_sel); di[B[sel]] = np.arange(n_sel)
        capo = np.zeros(nv, np.int8); capo[A[sel]] = 1; capo[B[sel]] = 2
        chi, chi_w, chi_c = [], [], []
        for u, w in ((A, B), (B, A)):
            t = np.flatnonzero((di[u] >= 0) & (di[u] != di[w])); chi.append(di[u[t]]); chi_w.append(w[t]); chi_c.append(capo[u[t]])
        chi, chi_w, chi_c = np.concatenate(chi), np.concatenate(chi_w), np.concatenate(chi_c)
        k = np.sort((chi * nv + chi_w) * 2 + (chi_c == 2)); k = k[np.concatenate([[True], k[1:] != k[:-1]])] >> 1
        comuni = np.bincount(k[1:][k[1:] == k[:-1]] // nv, minlength=n_sel)
        fT = di[T]; due = [fT[:, a][(fT[:, a] >= 0) & (fT[:, a] == fT[:, b])] for a, b in ((0, 1), (1, 2), (2, 0))]
        buono = comuni == np.bincount(np.concatenate(due), minlength=n_sel)
        # nessun triangolo che si rovescia o si schiaccia
        P2 = P.copy(); P2[A[sel]] = dove[sel]; P2[B[sel]] = dove[sel]
        tocca = np.flatnonzero((fT >= 0).any(1))
        t = T[tocca]; ft = fT[tocca]; suo = ft.max(1)
        sparisce = ((ft >= 0).sum(1) == 2)
        n0 = np.cross(P[t[:, 1]] - P[t[:, 0]], P[t[:, 2]] - P[t[:, 0]]); n1 = np.cross(P2[t[:, 1]] - P2[t[:, 0]], P2[t[:, 2]] - P2[t[:, 0]])
        l0, l1 = np.linalg.norm(n0, axis=1), np.linalg.norm(n1, axis=1)
        lato = lambda p: np.maximum.reduce([((p[t[:, i]] - p[t[:, j]]) ** 2).sum(1) for i, j in ((0, 1), (1, 2), (2, 0))])
        fino0, fino1 = l0 / np.maximum(lato(P), 1e-18), l1 / np.maximum(lato(P2), 1e-18)
        male = ~sparisce & (((n0 * n1).sum(1) < (.30 - .08 * largo) * l0 * l1) | ((fino1 < .04 * .5 ** largo) & (fino1 < fino0)))
        buono &= np.bincount(suo[male], minlength=n_sel) == 0
        storti = sel[~buono]; guai[A[storti]] += 1; guai[B[storti]] += 1
        sel = sel[buono]
        if len(sel) == 0:
            vuoti += 1; continue
        vuoti = 0
        P[A[sel]] = dove[sel]; Q[A[sel]] += Q[B[sel]]; peso[A[sel]] = np.maximum(peso[A[sel]], peso[B[sel]]); guai[A[sel]] = 0
        va = np.arange(nv); va[B[sel]] = A[sel]
        T = va[T]
        vivi = (T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0])
        T, parte = T[vivi], parte[vivi]
        if len(T) > erano * .955 and len(T) - meta > .02 * meta and largo < 6:
            largo += 1; guai *= .2
        if giri % 3 == 0:                                             # la tabella dei punti si accorcia
            u = np.unique(T); nuovo = np.full(nv, -1, np.int64); nuovo[u] = np.arange(len(u))
            P, Q, peso, guai, T, nv = P[u], Q[u], peso[u], guai[u] * .7, nuovo[T], len(u)
        if parla and giri % 10 == 0:
            print('   giro %d: %d triangoli' % (giri, len(T)), flush=True)
    # una punta di pelo staccata dalla griglia, ridotta così, è due triangoli a mezz'aria: via
    lab = pezzi_uniti(T, nv)[T[:, 0]]; sta = np.bincount(lab, minlength=nv)[lab] >= 12
    P, T = compatta(P, T[sta])
    return P, T, parte[sta]


# ------------------------------------------------------------------ sulla rete
def vicini(T, nv):
    s = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1)
    k = np.unique(s[:, 0] * nv + s[:, 1])
    return k // nv, k % nv


def spiana(x, T, giri, forza=0.5, fermi=None):
    """Distende una grandezza lungo la pelle: ogni punto va verso la media dei suoi vicini. `fermi`: quanto resta di com'era (0…1, per punto)."""
    x = np.asarray(x, float); piatta = x.ndim == 1
    x = x.reshape(len(x), -1); casa = x.copy(); nv = len(x)
    a, b = vicini(T, nv); conta = np.maximum(np.bincount(a, minlength=nv) + np.bincount(b, minlength=nv), 1)[:, None]
    for _ in range(giri):
        m = np.stack([np.bincount(a, x[b, k], nv) + np.bincount(b, x[a, k], nv) for k in range(x.shape[1])], 1) / conta
        x = x + (m - x) * forza
        if fermi is not None:
            x = x + (casa - x) * fermi[:, None]
    return x[:, 0] if piatta else x


def facce(P, T):
    """La normale di ogni triangolo, lunga due volte la sua area."""
    return np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])


def normali_di(P, T):
    n = facce(P, T)
    return unito(np.stack([np.bincount(T.ravel(), np.repeat(n[:, k], 3), len(P)) for k in range(3)], 1))


def assesta(volumi, P, T, passo):
    """Dopo la semplificazione riporta i punti sulla formula, ma non quelli che così ribalterebbero un triangolo (in punta a una ciocca, in fondo a un solco)."""
    Q = volumi.posa(P, passo); g = facce(P, T)
    for _ in range(8):
        q = facce(Q, T); male = (g * q).sum(1) < .35 * np.linalg.norm(g, axis=1) * np.linalg.norm(q, axis=1)
        if not male.any():
            break
        fermi = np.unique(T[male]); Q[fermi] = P[fermi]
    return Q


def spigoli(P, T, N, vivo=100.0, poi=()):
    """Dove la rete si piega più di `vivo` gradi (l'orlo di una ciocca, un solco) una normale sola è storta per metà delle facce, e ombreggia a macchie: lì il punto
    si sdoppia, una copia per ogni lato. `N`: le normali lette dai volumi, che valgono dove vanno d'accordo con le facce. Rende (di quale punto è copia ognuno,
    triangoli, normali). `poi`: gli angoli più stretti da provare, uno dopo l'altro, nei punti la cui normale guarda ancora dall'altra parte di una faccia (da vicino erano rombi neri)."""
    n = facce(P, T); ar = np.linalg.norm(n, axis=1); n = n / np.maximum(ar, 1e-18)[:, None]; m = len(T); capi = np.arange(3 * m).reshape(m, 3)
    s = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]); c = np.concatenate([capi[:, [0, 1]], capi[:, [1, 2]], capi[:, [2, 0]]]); f = np.tile(np.arange(m), 3)
    k = np.sort(s, 1); k = k[:, 0] * len(P) + k[:, 1]; o = np.argsort(k, kind='stable'); u = np.flatnonzero(k[o][1:] == k[o][:-1]); a, b = o[u], o[u + 1]
    piega = (n[f[a]] * n[f[b]]).sum(1)[:, None]; minimi = (np.minimum(ar[f[a]], ar[f[b]]) < 1e-7)[:, None]; gira = (s[a, 0] != s[b, 0])[:, None]
    ca, cb = c[a], np.where(gira, c[b][:, ::-1], c[b]); limite = np.full(len(P), float(vivo))
    for stretto in (*poi, None):
        dolce = (piega > np.cos(np.radians(limite[T.ravel()[ca]]))) | minimi; a, b = ca[dolce], cb[dolce]
        g = np.arange(3 * m)                                                                  # gli angoli che si toccano attraverso uno spigolo dolce fanno un punto solo
        while True:
            w = np.minimum(g[a], g[b]); h = g.copy(); np.minimum.at(h, a, w); np.minimum.at(h, b, w); h = h[h]
            if (h == g).all():
                break
            g = h
        primo, ind = np.unique(g, return_inverse=True); chi = T.ravel()[primo]; T2 = ind.reshape(m, 3); G = np.zeros((len(primo), 3))
        for i in range(3):
            x, y = unito(P[T[:, (i + 1) % 3]] - P[T[:, i]]), unito(P[T[:, (i + 2) % 3]] - P[T[:, i]]); an = np.arccos(np.clip((x * y).sum(1), -1, 1))
            G += np.stack([np.bincount(T2[:, i], n[:, j] * an, len(primo)) for j in range(3)], 1)
        G = unito(G); d = (G * N[chi]).sum(1)[:, None]; G = unito(G + N[chi] * 1.6 * np.clip((d - .55) / .30, 0, 1))
        storti = T[((n[:, None] * G[T2]).sum(2) < 0) & (ar > 1e-7)[:, None]]
        if stretto is None or not len(storti):
            return chi, T2, G
        limite[storti] = stretto


def vicino(p, q, quanti=1, blocco=400):
    """Per ogni punto di p i `quanti` più vicini in q (indici, distanze). A fette lungo z: si guardano solo i punti della fetta e dei dintorni."""
    p, q = np.asarray(p, F), np.asarray(q, F); quanti = min(quanti, len(q))
    op, oq = np.argsort(p[:, 2]), np.argsort(q[:, 2]); zq = q[oq, 2]
    ind = np.zeros((len(p), quanti), np.int64); dis = np.zeros((len(p), quanti))
    for i in range(0, len(p), blocco):
        c = op[i:i + blocco]; a = p[c]; r = .02
        while True:
            u, w = np.searchsorted(zq, [a[0, 2] - r, a[-1, 2] + r]); tutti = u == 0 and w == len(q)
            if w - u >= quanti:
                k = oq[u:w]; d = (a * a).sum(1)[:, None] + (q[k] * q[k]).sum(1)[None] - 2 * a @ q[k].T
                m = np.argpartition(d, quanti - 1, 1)[:, :quanti] if quanti < len(k) else np.tile(np.arange(len(k)), (len(a), 1))
                dd = np.sqrt(np.maximum(np.take_along_axis(d, m, 1), 0))
                if tutti or dd.max() <= r:
                    break
            r *= 2
        ind[c], dis[c] = k[m], dd
    return ind, dis


def presta(p, q, x, quanti=6):
    """La grandezza x, nota nei punti q, portata nei punti p (media dei vicini, i più vicini contano di più)."""
    i, d = vicino(p, q, quanti)
    w = 1.0 / np.maximum(d, 1e-4) ** 2; w /= w.sum(1, keepdims=True)
    return (w[..., None] * x[i]).sum(1) if x.ndim > 1 else (w * x[i]).sum(1)


# ------------------------------------------------------------------ l'anteprima
def disegna(P, N, T, rgb, yaw, su=8.0, lato=(900, 620), largo=2.8, centro=(0, 0.5, 0), fondo=(96, 108, 92), luce=(-0.45, 0.8, 0.45), finezza=2, lucore=None, prospettiva=None):
    """Una vista col sole, il cielo e un filo di controluce, senza accendere il gioco. yaw: 0 = di fronte, 90 = di lato con la testa a sinistra, 180 = da dietro.
    rgb: colore (lineare, 0…1) per punto. `lucore`: luce propria per punto. `prospettiva`: metri di distanza della camera (None = ortogonale)."""
    from PIL import Image
    w, h = lato[0] * finezza, lato[1] * finezza
    a, b = np.radians(yaw), np.radians(su)
    verso = -V(np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b))              # da chi guarda alla bestia
    ds = unito(np.cross(verso, V(0, 1, 0))); up = np.cross(ds, verso)
    q = P - V(*centro); z = q @ verso; sc = w / largo
    if prospettiva:
        sc = sc * prospettiva / (prospettiva + z)
    x = q @ ds * sc + w / 2; y = h / 2 - q @ up * sc
    L = unito(ds * luce[0] + V(0, 1, 0) * luce[1] - verso * luce[2])
    base = np.asarray(rgb, float)
    sole = np.clip(N @ L, 0, 1)[:, None] * V(1.35, 1.28, 1.15); cielo = (0.5 + 0.5 * N[:, 1:2]) * V(0.40, 0.48, 0.62) + (0.5 - 0.5 * N[:, 1:2]) * V(0.17, 0.18, 0.13)
    orlo = np.clip(1 + N @ verso, 0, 1)[:, None] ** 3 * 0.3
    col = base * (sole + cielo + orlo)
    if lucore is not None:
        col = col + lucore
    xx, yy = x[T], y[T]
    det = (yy[:, 1] - yy[:, 2]) * (xx[:, 0] - xx[:, 2]) + (xx[:, 2] - xx[:, 1]) * (yy[:, 0] - yy[:, 2])
    v = np.abs(det) > 1e-9
    t, xx, yy, det = T[v], xx[v], yy[v], det[v]
    x0, y0 = np.floor(xx.min(1)).astype(int), np.floor(yy.min(1)).astype(int); x1, y1 = np.ceil(xx.max(1)).astype(int), np.ceil(yy.max(1)).astype(int)
    prof = np.full(w * h, 1e9); im = np.zeros((w * h, 3)) + (np.array(fondo) / 255.0) ** 2.2
    lx, ly = x1 - x0 + 1, y1 - y0 + 1
    for j in range(int(ly.max())):
        ry = np.flatnonzero(ly > j)
        for i in range(int(lx[ry].max())):
            o = ry[lx[ry] > i]; gx, gy = x0[o] + i, y0[o] + j
            u = ((yy[o, 1] - yy[o, 2]) * (gx - xx[o, 2]) + (xx[o, 2] - xx[o, 1]) * (gy - yy[o, 2])) / det[o]
            k = ((yy[o, 2] - yy[o, 0]) * (gx - xx[o, 2]) + (xx[o, 0] - xx[o, 2]) * (gy - yy[o, 2])) / det[o]
            r = 1 - u - k
            ok = (u >= -1e-4) & (k >= -1e-4) & (r >= -1e-4) & (gx >= 0) & (gx < w) & (gy >= 0) & (gy < h)
            if not ok.any():
                continue
            o, u, k, r = o[ok], u[ok], k[ok], r[ok]; ind = gy[ok] * w + gx[ok]
            zz = u * z[t[o, 0]] + k * z[t[o, 1]] + r * z[t[o, 2]]
            s = np.argsort(-zz); o, ind, zz, u, k, r = o[s], ind[s], zz[s], u[s], k[s], r[s]
            m = zz < prof[ind]
            o, ind, zz, u, k, r = o[m], ind[m], zz[m], u[m], k[m], r[m]
            prof[ind] = zz
            im[ind] = u[:, None] * col[t[o, 0]] + k[:, None] * col[t[o, 1]] + r[:, None] * col[t[o, 2]]
    im = im.reshape(h, w, 3)
    im = im.reshape(h // finezza, finezza, w // finezza, finezza, 3).mean((1, 3))
    im = im / (1 + 0.18 * im)
    return Image.fromarray((np.clip(im, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8))


def tavola(pezzi, colonne):
    from PIL import Image
    w, h = max(p.width for p in pezzi), max(p.height for p in pezzi)
    r = (len(pezzi) + colonne - 1) // colonne
    f = Image.new('RGB', (w * colonne, h * r))
    for i, p in enumerate(pezzi):
        f.paste(p, ((i % colonne) * w, (i // colonne) * h))
    return f
