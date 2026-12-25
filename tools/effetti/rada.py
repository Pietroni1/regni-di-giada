#!/usr/bin/env python3
"""Attrezzi per scolpire cose sottili e minute (li usa oggetti.py): rami, costole, catene, incisioni.

`superficie` (scolpisci.py) calcola la formula in tutta la griglia: per un albero di sei metri coi rami di tre centimetri sarebbero miliardi di punti. Qui:
  - `rada`       la stessa rete di superficie, ma la formula si calcola solo nei blocchi attraversati: si scolpisce a un centimetro anche una cosa grande;
  - `snellisci`  toglie i triangoli che non servono (errore quadrico: Garland e Heckbert, 1997): dove la forma è piana ne restano pochi, i solchi e gli
                 spigoli tengono i loro. I vertici che restano sono di quelli scolpiti, coi loro colori: non si perde niente di dipinto;
  - `raddrizza`  le normali dopo lo snellimento: comandano le facce grandi, così il piano resta piano e l'ombra sta nel solco;
  - `Tubo`       un ramo, una costola, una corda: una curva col suo raggio, che sa dire quanto si è lontani, a che punto della sua lunghezza e da che parte;
  - `stendi`     le coordinate della venatura (metri attorno, metri lungo) per lo shader del legno: seguono ogni ramo, con la cucitura dove serve.
"""
import numpy as np

from scolpisci import V, curva


# ------------------------------------------------------------------ la superficie, a blocchi
def _a_fette(f, p, quanti=260000):
    """La formula su molti punti, un po' per volta (la memoria è poca e la macchina è di tutti)."""
    if len(p) <= quanti:
        return f(p)
    d, m = [], []
    for i in range(0, len(p), quanti):
        a, b = f(p[i:i + quanti]); d.append(a); m.append(b)
    return np.concatenate(d), {k: np.concatenate([q[k] for q in m]) for k in m[0]}


def rada(f, mn, mx, passo, lato=8, margine=1.4, largo=0.0):
    """Vertici e facce della superficie dove f = 0. `largo`: metri in più da guardare attorno, se la formula fa dei salti (blocchi spostati)."""
    mn, mx = V(*mn), V(*mx)
    grosso = lato * passo
    nb = np.ceil((mx - mn) / grosso).astype(int)
    assi = [mn[i] + grosso * (np.arange(nb[i]) + 0.5) for i in range(3)]
    g = np.stack(np.meshgrid(*assi, indexing="ij"), -1).reshape(-1, 3)
    d = _a_fette(f, g)[0]
    vivi = np.argwhere((np.abs(d) < grosso * 0.8661 * margine + largo).reshape(nb))
    n = nb * lato + 1                                                     # i nodi della griglia intera
    chiave = lambda c: (c[:, 0] * n[1] + c[:, 1]) * n[2] + c[:, 2]
    nodi = np.stack(np.meshgrid(*[np.arange(lato + 1)] * 3, indexing="ij"), -1).reshape(-1, 3)
    celle, posti, lati = [], [], []
    for i in range(0, len(vivi), 360):
        b = vivi[i:i + 360] * lato
        ii = (b[:, None, :] + nodi[None]).reshape(-1, 3)
        dd = f(mn + passo * ii)[0].reshape(len(b), lato + 1, lato + 1, lato + 1)
        s = dd < 0
        ang = [(x, y, z) for x in (0, 1) for y in (0, 1) for z in (0, 1)]
        t = lambda a, o: a[:, o[0]:lato + o[0], o[1]:lato + o[1], o[2]:lato + o[2]]
        quanti = sum(t(s, o).astype(np.int8) for o in ang)
        mista = (quanti > 0) & (quanti < 8)
        if mista.any():
            w = np.argwhere(mista)
            pos = np.zeros((len(w), 3)); peso = np.zeros(len(w))
            for a in ang:
                for asse in range(3):
                    if a[asse]:
                        continue
                    c = list(a); c[asse] = 1; c = tuple(c)
                    da, db = t(dd, a)[mista], t(dd, c)[mista]
                    taglia = (da < 0) != (db < 0)
                    u = np.where(taglia, da / np.where(taglia, da - db, 1.0), 0.0)
                    pos += (np.array(a, float) + u[:, None] * (np.array(c, float) - np.array(a, float))) * taglia[:, None]; peso += taglia
            cella = b[w[:, 0]] + w[:, 1:]
            celle.append(chiave(cella)); posti.append(mn + passo * (cella + pos / peso[:, None]))
        for asse in range(3):                                               # gli spigoli attraversati: ognuno sta in un blocco solo
            o = [0, 0, 0]; o[asse] = 1
            a, c = t(s, (0, 0, 0)), t(s, tuple(o))
            w = np.argwhere(a != c)
            if len(w):
                lati.append((asse, b[w[:, 0]] + w[:, 1:], a[a != c]))
    if not celle:
        raise ValueError("nessuna superficie")
    celle = np.concatenate(celle); posti = np.concatenate(posti)
    ordine = np.argsort(celle); celle = celle[ordine]; p = posti[ordine]
    facce = []; persi = 0
    for asse, nodo, dentro in lati:
        u, w = [(1, 2), (2, 0), (0, 1)][asse]
        q = []; bene = np.ones(len(nodo), bool)
        for du, dw in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
            j = nodo.copy(); j[:, u] += du; j[:, w] += dw
            k = chiave(j); x = np.minimum(np.searchsorted(celle, k), len(celle) - 1)
            bene &= (celle[x] == k) & (j >= 0).all(1); q.append(x)
        persi += int((~bene).sum())
        q = np.stack(q, 1)[bene]; q = np.where(dentro[bene, None], q, q[:, ::-1])
        corta = np.linalg.norm(p[q[:, 0]] - p[q[:, 2]], axis=1) <= np.linalg.norm(p[q[:, 1]] - p[q[:, 3]], axis=1)
        facce += [np.where(corta[:, None], q[:, [0, 1, 2]], q[:, [1, 2, 3]]), np.where(corta[:, None], q[:, [0, 2, 3]], q[:, [1, 3, 0]])]
    if persi:
        print("  attenzione: %d facce perse (la forma tocca il bordo, o serve più `largo`)" % persi)
    return p, np.concatenate(facce)


def _pendenza(f, p, e):
    """La normale della formula (quattro punti a tetraedro)."""
    k = V((1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1))
    return sum(k[i] * _a_fette(f, p + e * k[i])[0][:, None] for i in range(4)) / (4 * e)


def scolpisci_fine(f, mn, mx, passo, triangoli=0, luce=(0.05, 0.14, 0.34), spigolo=1.6, largo=0.0, intera=0, peso_colori=0.35):
    """Come `scolpisci` di statue.py (stessi colori: luce nelle pieghe, materiale, spigolo, terzo materiale), a blocchi e poi snellita.
    `luce`: a che distanze (metri) si guarda se c'è spazio libero. `intera`: butta i pezzetti staccati con meno di tanti triangoli."""
    p, fac = rada(f, mn, mx, passo, largo=largo)
    casa = p.copy()
    for _ in range(3):
        g = _pendenza(f, p, passo * 0.35)
        p = p - (_a_fette(f, p)[0] / np.maximum((g * g).sum(1), 0.05))[:, None] * g
        p = casa + np.clip(p - casa, -passo * 0.6, passo * 0.6)
    if intera:
        p, fac = tieni_interi(p, fac, intera)
    n = _pendenza(f, p, passo * 0.5); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]
    fn = np.cross(p[fac[:, 1]] - p[fac[:, 0]], p[fac[:, 2]] - p[fac[:, 0]])
    if ((fn * n[fac].mean(1)).sum(1) < 0).mean() > 0.5:
        fac = fac[:, ::-1].copy()
    piega = np.zeros(len(p))
    for h, w in zip(luce, (0.36, 0.34, 0.30)):
        piega += w * np.clip(_a_fette(f, p + n * h)[0] / h, 0, 1)
    dentro = -_a_fette(f, p - n * passo * spigolo)[0] / (passo * spigolo)
    extra = _a_fette(f, p)[1]
    c = np.clip(np.stack([piega, 1.0 - extra["gemma"], np.clip(1.25 - dentro * 1.25, 0, 1), 1.0 - extra.get("rupe", np.zeros(len(p)))], 1), 0, 1)
    if triangoli and len(fac) > triangoli:
        tieni, fac = snellisci(p, n, c, fac, triangoli, peso_colori)
        p, n, c = p[tieni], n[tieni], c[tieni]
        n = raddrizza(p, n, fac)
    return p, n, c, fac


def raddrizza(p, n, fac, quanto=0.9):
    """Le normali dopo lo snellimento: ogni vertice prende quella delle facce più grandi che lo toccano. Con le normali della formula un vertice sull'orlo di un solco è
    inclinato e, attaccato a un triangolo lungo, spande quell'inclinazione a stella su tutta la faccia piana: le lapidi incise sembravano di cera sciolta."""
    v = [p[fac[:, k]] for k in range(3)]; g = np.cross(v[1] - v[0], v[2] - v[0]); m = np.zeros_like(p)
    for k in range(3):
        a, b = v[(k + 1) % 3] - v[k], v[(k + 2) % 3] - v[k]
        apre = np.arccos(np.clip((a * b).sum(1) / np.maximum(np.linalg.norm(a, axis=1) * np.linalg.norm(b, axis=1), 1e-12), -1, 1))
        np.add.at(m, fac[:, k], g * apre[:, None])
    m /= np.maximum(np.linalg.norm(m, axis=1), 1e-14)[:, None]
    bene = (m * n).sum(1) > 0.0                                                      # sui fili (lame, orli sottili) le due facce si annullano: lì resta quella della formula
    r = np.where(bene[:, None], n * (1 - quanto) + m * quanto, n)
    return r / np.maximum(np.linalg.norm(r, axis=1), 1e-9)[:, None]


def tieni_interi(p, fac, minimo):
    """Butta i pezzetti che galleggiano per conto loro."""
    capo = np.arange(len(p))
    for _ in range(200):
        m = np.minimum(np.minimum(capo[fac[:, 0]], capo[fac[:, 1]]), capo[fac[:, 2]])
        nuovo = capo.copy()
        for k in range(3):
            np.minimum.at(nuovo, fac[:, k], m)
        nuovo = nuovo[nuovo]
        if (nuovo == capo).all():
            break
        capo = nuovo
    quanti = np.bincount(capo[fac[:, 0]], minlength=len(p))
    fac = fac[quanti[capo[fac[:, 0]]] >= minimo]
    usati = np.unique(fac); nuovo = -np.ones(len(p), np.int64); nuovo[usati] = np.arange(len(usati))
    return p[usati], nuovo[fac]


# ------------------------------------------------------------------ meno triangoli dove non servono
def snellisci(p, n, c, fac, quanti, peso_colori=0.35, peso_normali=0.25, importa=None):
    """Riduce a `quanti` triangoli. Rende gli indici dei vertici tenuti e le facce nuove. `importa`: per vertice, quanto conta (gli occhi e la bocca di un volto più della nuca). A ogni giro si chiudono insieme molti spigoli lontani fra loro
    (ognuno il meno caro dei suoi dintorni), scegliendo quale dei due capi resta: i vertici non si spostano mai."""
    N = len(p); fac = fac.astype(np.int64).copy()
    a, b, d = p[fac[:, 0]], p[fac[:, 1]], p[fac[:, 2]]
    nn = np.cross(b - a, d - a); area = np.linalg.norm(nn, axis=1); nn = nn / np.maximum(area, 1e-16)[:, None]
    h = np.concatenate([nn, -(nn * a).sum(1)[:, None]], 1)
    Q = np.zeros((N, 4, 4)); kk = h[:, :, None] * h[:, None, :] * (area * 0.5)[:, None, None]
    for k in range(3):
        np.add.at(Q, fac[:, k], kk)
    p4 = np.concatenate([p, np.ones((N, 1))], 1)
    caso = np.random.default_rng(5); vietati = np.zeros(0, np.int64)
    giri = 0; lenti = 0; piega = 0.25                                        # quanto può girarsi una faccia (coseno): quando i colpi buoni sono pochi si allenta
    while len(fac) > quanti and giri < 900:
        giri += 1
        lati = np.concatenate([fac[:, [0, 1]], fac[:, [1, 2]], fac[:, [2, 0]]])
        k = np.sort(np.minimum(lati[:, 0], lati[:, 1]) * N + np.maximum(lati[:, 0], lati[:, 1])); k = k[np.concatenate([[True], k[1:] != k[:-1]])]; A, B = k // N, k % N
        q = Q[A] + Q[B]
        eA = np.einsum("ij,ijk,ik->i", p4[A], q, p4[A]); eB = np.einsum("ij,ijk,ik->i", p4[B], q, p4[B])     # che cosa costa tenere A, o B
        lungo2 = ((p[A] - p[B]) ** 2).sum(1)
        extra = lungo2 * lungo2 * (peso_normali * (1 - (n[A] * n[B]).sum(1)) + peso_colori * ((c[A] - c[B]) ** 2).sum(1) + 2e-4)
        tieni_a = eA < eB; costo = np.where(tieni_a, eA, eB) + extra
        if importa is not None:
            costo = costo * (importa[A] + importa[B]) * 0.5
        if len(vietati):
            costo[np.isin(k, vietati)] = np.inf
        costo = costo * (1 + 1e-6 * caso.random(len(costo))) + 1e-24 * caso.random(len(costo))
        # il meno caro di tutti i suoi dintorni: prima attorno ai vertici, poi attorno alle facce
        m = np.full(N, np.inf); np.minimum.at(m, A, costo); np.minimum.at(m, B, costo)
        mf = m[fac].min(1); m2 = m.copy()
        for j in range(3):
            np.minimum.at(m2, fac[:, j], mf)
        scelti = np.where((costo <= m2[A]) & (costo <= m2[B]) & np.isfinite(costo))[0]
        if not len(scelti):
            if not len(vietati):
                break
            vietati = np.zeros(0, np.int64); giri += 5; piega -= 0.1; continue
        # non più di quanti ne servono, e mai i più cari del giro
        servono = max(1, (len(fac) - quanti) // 2 + 1)
        soglia = np.partition(costo, min(len(costo) - 1, max(1, len(costo) // 3)))[min(len(costo) - 1, max(1, len(costo) // 3))]
        buoni = scelti[costo[scelti] <= soglia]; scelti = buoni if len(buoni) else scelti
        scelti = scelti[np.argsort(costo[scelti])][:servono]
        via = np.where(tieni_a[scelti], B[scelti], A[scelti]); resta = np.where(tieni_a[scelti], A[scelti], B[scelti])
        # la regola del nastro: i vicini in comune devono essere due, sennò la pelle si incolla su se stessa
        doppi = np.concatenate([np.stack([A, B], 1), np.stack([B, A], 1)]); o = np.argsort(doppi[:, 0], kind="stable"); doppi = doppi[o]
        inizio = np.searchsorted(doppi[:, 0], via); fine = np.searchsorted(doppi[:, 0], via, side="right"); conta = fine - inizio
        chi = np.repeat(np.arange(len(via)), conta); pos = np.arange(conta.sum()) - np.repeat(np.cumsum(conta) - conta, conta) + np.repeat(inizio, conta)
        vic = doppi[pos, 1]; r = resta[chi]
        kk2 = np.minimum(vic, r) * N + np.maximum(vic, r); x = np.minimum(np.searchsorted(k, kk2), len(k) - 1)
        comuni = np.bincount(chi, weights=((k[x] == kk2) & (vic != r)).astype(float), minlength=len(via))
        bene = comuni == 2
        # nessuna faccia si deve rovesciare
        dove = np.arange(N); dove[via[bene]] = resta[bene]
        mio = -np.ones(N, np.int64); mio[via[bene]] = np.where(bene)[0]
        tocca = mio[fac].max(1); f1 = fac[tocca >= 0]; t1 = tocca[tocca >= 0]; f2 = dove[f1]
        viva = (f2[:, 0] != f2[:, 1]) & (f2[:, 1] != f2[:, 2]) & (f2[:, 2] != f2[:, 0])
        f1, f2, t1 = f1[viva], f2[viva], t1[viva]
        g1 = np.cross(p[f1[:, 1]] - p[f1[:, 0]], p[f1[:, 2]] - p[f1[:, 0]]); g2 = np.cross(p[f2[:, 1]] - p[f2[:, 0]], p[f2[:, 2]] - p[f2[:, 0]])
        l1, l2 = np.linalg.norm(g1, axis=1), np.linalg.norm(g2, axis=1)
        male = ((g1 * g2).sum(1) < max(piega, -0.3) * l1 * l2) | (l2 < 1e-14) | (((g2 * n[f2].sum(1)).sum(1) < 0.0) & ((g1 * n[f1].sum(1)).sum(1) >= 0.0) & (piega > 0))
        bene[np.unique(t1[male])] = False
        vietati = np.concatenate([vietati, np.minimum(via[~bene], resta[~bene]) * N + np.maximum(via[~bene], resta[~bene])])
        if not bene.any():
            continue
        via, resta = via[bene], resta[bene]
        Q[resta] += Q[via]
        dove = np.arange(N); dove[via] = resta; fac = dove[fac]
        fac = fac[(fac[:, 0] != fac[:, 1]) & (fac[:, 1] != fac[:, 2]) & (fac[:, 2] != fac[:, 0])]
        smosso = np.zeros(N, bool); smosso[resta] = True; smosso[fac[smosso[fac].any(1)]] = True             # attorno a chi è cambiato i divieti cadono
        vietati = vietati[~(smosso[vietati // N] | smosso[vietati % N])]
        lenti = lenti + 1 if bene.sum() < 0.12 * len(bene) else 0
        if lenti >= 6:
            vietati = np.zeros(0, np.int64); lenti = 0; piega -= 0.1
    tieni = np.unique(fac); nuovo = -np.ones(N, np.int64); nuovo[tieni] = np.arange(len(tieni))
    return tieni, nuovo[fac]


# ------------------------------------------------------------------ rami, costole, corde
class Tubo:
    """Una curva col suo raggio. `n`: quanto si infittisce fra un punto e l'altro."""
    def __init__(self, punti, raggi, n=3, k=0.05, nome=""):
        if n > 1:
            punti, raggi = curva([V(*q) for q in punti], raggi, n)
        self.p = np.array(punti, float); self.r = np.array(raggi, float); self.k = k; self.nome = nome
        t = np.diff(self.p, axis=0); l = np.maximum(np.linalg.norm(t, axis=1), 1e-9); self.l = l; self.t = t / l[:, None]
        self.s = np.concatenate([[0], np.cumsum(l)])
        # la terna che segue la curva senza avvitarsi
        a = V(0, 0, 1) if abs(self.t[0][2]) < 0.8 else V(1, 0, 0)
        x = a - self.t[0] * (a @ self.t[0]); x /= np.linalg.norm(x); self.x = [x]
        for i in range(1, len(self.t)):
            x = x - self.t[i] * (x @ self.t[i]); x /= max(np.linalg.norm(x), 1e-9); self.x.append(x)
        self.x = np.array(self.x); self.y = np.cross(self.t, self.x)
        self.mn = (self.p - self.r[:, None]).min(0); self.mx = (self.p + self.r[:, None]).max(0)
        self.medio = float(self.r.mean())

    def presso(self, p, largo):
        return ((p > self.mn - largo) & (p < self.mx + largo)).all(1)

    def misura(self, p):
        """Distanza dalla superficie, metri dalla radice della curva, angolo attorno, raggio lì."""
        d = np.full(len(p), 1e9); s = np.zeros(len(p)); a = np.zeros(len(p)); r = np.zeros(len(p))
        for i in range(len(self.t)):
            w = p - self.p[i]; h = np.clip(w @ self.t[i] / self.l[i], 0, 1); v = w - (h * self.l[i])[:, None] * self.t[i]
            ri = self.r[i] + (self.r[i + 1] - self.r[i]) * h; q = np.linalg.norm(v, axis=1) - ri
            m = q < d
            if m.any():
                d[m] = q[m]; s[m] = self.s[i] + h[m] * self.l[i]; r[m] = ri[m]
                a[m] = np.arctan2(v[m] @ self.y[i], v[m] @ self.x[i])
        return d, s, a, r

    def punto(self, t):
        """Il punto a una frazione della lunghezza, il verso e il raggio lì."""
        q = t * self.s[-1]; i = int(np.clip(np.searchsorted(self.s, q) - 1, 0, len(self.t) - 1)); h = (q - self.s[i]) / self.l[i]
        return self.p[i] + (self.p[i + 1] - self.p[i]) * h, self.t[i], self.r[i] + (self.r[i + 1] - self.r[i]) * h

    def pelle(self, lati=6, luce=0.85, punta=True, grana=0.0, seme=0):
        """Il tubo come superficie a sé, per le cose troppo sottili da scolpire (ramoscelli, fili di corda): finisce in punta vera.
        Rende la forma con le coordinate della venatura già dentro."""
        caso = np.random.default_rng(seme); P, N, U, F = [], [], [], []
        m = len(self.p)
        for i in range(m):
            t = self.t[min(i, m - 2)]; x = self.x[min(i, m - 2)]; y = self.y[min(i, m - 2)]
            if 0 < i < m - 1:
                t = self.t[i - 1] + self.t[i]; t = t / np.linalg.norm(t) if np.linalg.norm(t) > 0.05 else self.t[i]; x = x - t * (x @ t); x /= max(np.linalg.norm(x), 1e-9); y = np.cross(t, x)
            r = self.r[i] * (1 + grana * caso.uniform(-1, 1)); r = 0.0 if punta and i == m - 1 else r
            giu = (self.r[max(i - 1, 0)] - self.r[min(i + 1, m - 1)]) / max(self.s[min(i + 1, m - 1)] - self.s[max(i - 1, 0)], 1e-6)
            for j in range(lati + 1):
                g = 2 * np.pi * j / lati; v = np.cos(g) * x + np.sin(g) * y
                P.append(self.p[i] + r * v); q = v + t * giu; N.append(q / np.linalg.norm(q)); U.append((g * self.medio, self.s[i]))
        for i in range(m - 1):
            for j in range(lati):
                a, b, c, d = i * (lati + 1) + j, i * (lati + 1) + j + 1, (i + 1) * (lati + 1) + j, (i + 1) * (lati + 1) + j + 1
                F.append((a, b, d))
                if not (punta and i == m - 2):
                    F.append((a, d, c))
        P, N = np.array(P), np.array(N); c = np.tile([luce, 1.0, 0.25, 1.0], (len(P), 1)); F = np.array(F)
        # le facce guardano in fuori
        fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
        if ((fn * N[F].mean(1)).sum(1) < 0).mean() > 0.5:
            F = F[:, ::-1].copy()
        return P, N, c, F, np.array(U)


def stendi(forma, tubi, raggio_minimo=0.02, assi=()):
    """Aggiunge a una forma scolpita le coordinate della venatura: ogni triangolo segue il tubo più vicino; dove la venatura si richiude o passa da un ramo
    all'altro i vertici si raddoppiano (la forma e la luce restano lisce, cambia solo il disegno). `assi`: le tavole [(centro, mezze misure, giro)], dove la fibra
    corre diritta per il lungo."""
    p, n, c, fac = forma[:4]
    centro = p[fac].mean(1); meglio = np.full(len(fac), 1e9); chi = np.zeros(len(fac), np.int64)
    for i, t in enumerate(tubi):
        m = t.presso(centro, 0.6)
        if m.any():
            d = np.full(len(fac), 1e9); d[m] = t.misura(centro[m])[0]
            chi = np.where(d < meglio, i, chi); meglio = np.minimum(meglio, d)
    for i, (dove, mezzo, gira) in enumerate(assi):
        d = (np.abs((centro - dove) @ gira) - mezzo).max(1); chi = np.where(d < meglio, len(tubi) + i, chi); meglio = np.minimum(meglio, d)
    uv = np.zeros((len(fac), 3, 2)); fn = np.cross(p[fac[:, 1]] - p[fac[:, 0]], p[fac[:, 2]] - p[fac[:, 0]])
    for i, (dove, mezzo, gira) in enumerate(assi):
        m = chi == len(tubi) + i
        if m.any():
            sottile, largo, lungo = np.argsort(mezzo); guarda = np.abs(fn[m] @ gira).argmax(1)
            for k in range(3):
                q = (p[fac[m, k]] - dove) @ gira
                uv[m, k, 0] = np.where(guarda == largo, q[:, sottile] + mezzo[largo], q[:, largo]) + 0.31 * i; uv[m, k, 1] = np.where(guarda == lungo, q[:, sottile], q[:, lungo]) + 0.73 * i
            chi[m] += 1000 * guarda
    for i, t in enumerate(tubi):
        m = chi == i
        if not m.any():
            continue
        _, _, ac, _ = t.misura(centro[m]); r = max(t.medio, raggio_minimo)
        for k in range(3):
            _, s, a, _ = t.misura(p[fac[m, k]])
            a = ac + (a - ac + np.pi) % (2 * np.pi) - np.pi
            uv[m, k, 0] = a * r; uv[m, k, 1] = s + 0.37 * i
    v = fac.reshape(-1); u = uv.reshape(-1, 2); chi3 = np.repeat(chi, 3)
    chiavi = np.stack([v, chi3, np.round(u[:, 0] / 0.02).astype(np.int64)], 1)
    _, primo, dove = np.unique(chiavi, axis=0, return_index=True, return_inverse=True)
    dove = dove.reshape(-1)
    return p[v[primo]], n[v[primo]], c[v[primo]], dove.reshape(-1, 3), u[primo]


def insieme5(*forme):
    """Unisce forme con o senza venatura."""
    P, N, C, F, U = [], [], [], [], []; o = 0
    for x in forme:
        P.append(x[0]); N.append(x[1]); C.append(x[2]); F.append(x[3] + o); U.append(x[4] if len(x) > 4 else np.zeros((len(x[0]), 2))); o += len(x[0])
    return np.concatenate(P), np.concatenate(N), np.concatenate(C), np.concatenate(F), np.concatenate(U)
