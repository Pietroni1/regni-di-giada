#!/usr/bin/env python3
"""Attrezzi per le cose che si rompono davvero (li usa obelischi.py): una scultura sola, già tagliata nei suoi pezzi, che finché sta insieme non ha una fessura.

Si scolpisce intera, fitta. Poi ogni rottura è una formula: positiva dalla parte del pezzo che se ne andrà. `spacca` taglia i triangoli fitti proprio lungo la rottura, snellisce tutto
insieme tenendo ferma quella linea (`snellisci`, `di_chi`), raddoppia i vertici della linea e chiude i due lembi con la faccia rotta: la stessa, vista dalle due parti. I pezzi
combaciano al vertice; quando uno vola via (lo fa lo shader: obelisco_volo.gdshaderinc) si vede pietra spaccata, mai il vuoto dietro.

Nella mesh: UV2.x = il numero del pezzo (0 = quello che resta in piedi), UV2.y = metri dalla rottura più vicina del suo pezzo (sulla pelle) oppure, col segno meno, quanto si è dentro
la faccia rotta (-0,01 all'orlo); UV.x = quanta luce del nucleo ci arriva, già con le ombre; UV.y = quando si apre quella rottura (il `tempo` di chi se ne va per primo). I colori sono quelli delle altre sculture (statue.py).
"""
import os, pickle, time
import numpy as np

from rada import _a_fette, _pendenza, raddrizza, scolpisci_fine
from scolpisci import V
from statue import liscio


# ------------------------------------------------------------------ meno triangoli, tenendo ferma la linea fra i pezzi (parente di rada.snellisci, che i pezzi non li conosce)
def _confini(fac, di_chi, k, N):
    """Per ogni spigolo dell'elenco k (chiavi A * N + B), se divide due pezzi; per ogni vertice, quanti pezzi lo toccano (fino a 60 pezzi)."""
    tutti = np.concatenate([fac[:, [0, 1]], fac[:, [1, 2]], fac[:, [2, 0]]]); tutti = np.sort(tutti, 1); dove = np.searchsorted(k, tutti[:, 0] * N + tutti[:, 1]); d3 = np.tile(di_chi, 3)
    basso = np.full(len(k), 99); alto = np.full(len(k), -1); np.minimum.at(basso, dove, d3); np.maximum.at(alto, dove, d3)
    segni = np.zeros(N, np.int64); np.bitwise_or.at(segni, fac.reshape(-1), np.repeat(np.left_shift(1, di_chi.astype(np.int64)), 3))
    return alto > basso, np.bitwise_count(segni)


def snellisci(p, n, c, fac, quanti, peso_colori=0.35, peso_normali=0.25, di_chi=None, importa=None):
    """Riduce a `quanti` triangoli. Rende gli indici dei vertici tenuti e le facce nuove. A ogni giro si chiudono insieme molti spigoli lontani fra loro
    (ognuno il meno caro dei suoi dintorni), scegliendo quale dei due capi resta: i vertici non si spostano mai.
    `di_chi`: il pezzo di ogni faccia, per le cose che si romperanno (obelischi.py). La linea fra un pezzo e l'altro si accorcia solo lungo se stessa, senza perdere i suoi
    denti, e si rende in più il pezzo delle facce rimaste.
    `importa`: quanto conta ogni vertice (1 = come sempre). Dove vale 16 restano quattro volte più triangoli per metro quadro, dove vale 0,05 quasi nessuno."""
    N = len(p); fac = fac.astype(np.int64).copy()
    a, b, d = p[fac[:, 0]], p[fac[:, 1]], p[fac[:, 2]]
    nn = np.cross(b - a, d - a); area = np.linalg.norm(nn, axis=1); nn = nn / np.maximum(area, 1e-16)[:, None]
    h = np.concatenate([nn, -(nn * a).sum(1)[:, None]], 1)
    if importa is not None:
        importa = np.asarray(importa, float); area = area * importa[fac].mean(1)
    Q = np.zeros((N, 4, 4)); kk = h[:, :, None] * h[:, None, :] * (area * 0.5)[:, None, None]
    for k in range(3):
        np.add.at(Q, fac[:, k], kk)
    p4 = np.concatenate([p, np.ones((N, 1))], 1)
    if di_chi is not None:                                                   # sulle linee, un piano ritto lungo ogni tratto: spostarle di lato costa
        di_chi = np.asarray(di_chi, np.int64).copy()
        tutti = np.sort(np.concatenate([fac[:, [0, 1]], fac[:, [1, 2]], fac[:, [2, 0]]]), 1); k = np.unique(tutti[:, 0] * N + tutti[:, 1]); linea, _ = _confini(fac, di_chi, k, N)
        A, B = k[linea] // N, k[linea] % N; v = p[B] - p[A]; l = np.maximum(np.linalg.norm(v, axis=1), 1e-9); m = np.cross(v / l[:, None], n[A] + n[B]); m /= np.maximum(np.linalg.norm(m, axis=1), 1e-9)[:, None]
        h = np.concatenate([m, -(m * p[A]).sum(1)[:, None]], 1); kk = h[:, :, None] * h[:, None, :] * (l * l * 1.5)[:, None, None]; np.add.at(Q, A, kk); np.add.at(Q, B, kk)
    caso = np.random.default_rng(5); vietati = np.zeros(0, np.int64)
    giri = 0; lenti = 0; piega = 0.25                                        # quanto può girarsi una faccia (coseno): quando i colpi buoni sono pochi si allenta
    while len(fac) > quanti and giri < (900 if di_chi is None else 3500):
        giri += 1
        lati = np.concatenate([fac[:, [0, 1]], fac[:, [1, 2]], fac[:, [2, 0]]])
        lati = np.sort(lati, 1); k = np.unique(lati[:, 0] * N + lati[:, 1]); A, B = k // N, k % N
        q = Q[A] + Q[B]
        eA = np.einsum("ij,ijk,ik->i", p4[A], q, p4[A]); eB = np.einsum("ij,ijk,ik->i", p4[B], q, p4[B])     # che cosa costa tenere A, o B
        lungo2 = ((p[A] - p[B]) ** 2).sum(1)
        extra = lungo2 * lungo2 * (peso_normali * (1 - (n[A] * n[B]).sum(1)) + peso_colori * ((c[A] - c[B]) ** 2).sum(1) + 2e-4)
        if importa is not None:
            extra = extra * (importa[A] + importa[B]) * 0.5
        if di_chi is not None:                                                # chi sta sulla linea se ne va solo lungo la linea, chi sta dove si incontrano tre pezzi non si tocca
            linea, tocca = _confini(fac, di_chi, k, N); ferma = lambda q: (tocca[q] > 2) | ((tocca[q] == 2) & ~linea)
            eA = np.where(ferma(B), np.inf, eA); eB = np.where(ferma(A), np.inf, eB)
        tieni_a = eA < eB; costo = np.where(tieni_a, eA, eB) + extra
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
        restano = (fac[:, 0] != fac[:, 1]) & (fac[:, 1] != fac[:, 2]) & (fac[:, 2] != fac[:, 0]); fac = fac[restano]
        if di_chi is not None:
            di_chi = di_chi[restano]
        smosso = np.zeros(N, bool); smosso[resta] = True; smosso[fac[smosso[fac].any(1)]] = True             # attorno a chi è cambiato i divieti cadono
        vietati = vietati[~(smosso[vietati // N] | smosso[vietati % N])]
        lenti = lenti + 1 if bene.sum() < 0.12 * len(bene) else 0
        if lenti >= 6:
            vietati = np.zeros(0, np.int64); lenti = 0; piega -= 0.1
    tieni = np.unique(fac); nuovo = -np.ones(N, np.int64); nuovo[tieni] = np.arange(len(tieni))
    return (tieni, nuovo[fac]) if di_chi is None else (tieni, nuovo[fac], di_chi)


# ------------------------------------------------------------------ il taglio
def _parti(P, fac, e):
    """Divide le facce che hanno un punto nuovo su uno, due o tre lati (e: per i lati 0-1, 1-2, 2-0, il punto o -1). Rende le facce e la madre di ognuna."""
    quanti = (e >= 0).sum(1); F, X = [fac[quanti == 0]], [np.where(quanti == 0)[0]]
    def gira(m, r):                                                          # le facce di m girate in modo che comincino dal vertice r
        i = (r[:, None] + np.arange(3)[None]) % 3; return np.take_along_axis(fac[m], i, 1), np.take_along_axis(e[m], i, 1), np.where(m)[0]
    m = quanti == 1
    if m.any():
        f, g, x = gira(m, (e[m] >= 0).argmax(1)); F += [np.stack([f[:, 0], g[:, 0], f[:, 2]], 1), np.stack([g[:, 0], f[:, 1], f[:, 2]], 1)]; X += [x, x]
    m = quanti == 2
    if m.any():
        f, g, x = gira(m, ((e[m] < 0).argmax(1) + 1) % 3); corta = (np.linalg.norm(P[f[:, 0]] - P[g[:, 1]], axis=1) <= np.linalg.norm(P[g[:, 0]] - P[f[:, 2]], axis=1))[:, None]
        F += [np.stack([g[:, 0], f[:, 1], g[:, 1]], 1), np.where(corta, np.stack([f[:, 0], g[:, 0], g[:, 1]], 1), np.stack([f[:, 0], g[:, 0], f[:, 2]], 1)),
              np.where(corta, np.stack([f[:, 0], g[:, 1], f[:, 2]], 1), np.stack([g[:, 0], g[:, 1], f[:, 2]], 1))]; X += [x, x, x]
    m = quanti == 3
    if m.any():
        f, g, x = fac[m], e[m], np.where(m)[0]; F += [np.stack([f[:, 0], g[:, 0], g[:, 2]], 1), np.stack([g[:, 0], f[:, 1], g[:, 1]], 1), np.stack([g[:, 2], g[:, 1], f[:, 2]], 1), g]; X += [x, x, x, x]
    return np.concatenate(F), np.concatenate(X)


def _lati(fac):
    return np.concatenate([fac[:, [0, 1]], fac[:, [1, 2]], fac[:, [2, 0]]])


def _medio(a, b, t):
    n = a + t * (b - a); return n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]


def dividi(P, N, C, fac, chi, quali, s, sv, quale):
    """Taglia lungo s = 0 (sv: s in ogni vertice, zero compreso) le facce della maschera `quali`; quelle dalla parte positiva diventano del pezzo `quale`. Chi divide un lato tagliato
    si taglia anche lui: niente fessure. Rende anche la madre di ogni faccia."""
    M = len(P); lati = _lati(fac); k, inv = np.unique(lati.min(1) * M + lati.max(1), return_inverse=True); inv = inv.reshape(-1); A, B = k // M, k % M
    usato = np.zeros(len(k), bool); usato[inv[np.tile(quali, 3)]] = True; rotto = usato & (sv[A] * sv[B] < 0); a, b = A[rotto], B[rotto]; t = (sv[a] / (sv[a] - sv[b]))[:, None]
    nuovo = -np.ones(len(k), np.int64); nuovo[rotto] = np.arange(rotto.sum()) + M
    P = np.concatenate([P, P[a] + t * (P[b] - P[a])]); N = np.concatenate([N, _medio(N[a], N[b], t)]); C = np.concatenate([C, C[a] + t * (C[b] - C[a])]); sv = np.concatenate([sv, np.zeros(len(a))])
    fac, madre = _parti(P, fac, nuovo[inv].reshape(3, -1).T); chi = chi[madre].copy()
    m = np.where(quali[madre])[0]; somma = sv[fac[m]].sum(1); zero = (sv[fac[m]] == 0).all(1)
    if zero.any():
        somma[zero] = s(P[fac[m[zero]]].mean(1))
    chi[m[somma > 0]] = quale
    return P, N, C, fac, chi, madre


def _isole(fac, chi, chi_guarda, quanti_punti):
    """Un numero uguale per le facce del pezzo `chi_guarda` che si toccano."""
    m = np.where(chi == chi_guarda)[0]; f = fac[m]; capo = np.arange(quanti_punti)
    for _ in range(400):
        x = capo[f].min(1); nuovo = capo.copy()
        for k in range(3):
            np.minimum.at(nuovo, f[:, k], x)
        nuovo = nuovo[nuovo]
        if (nuovo == capo).all():
            break
        capo = nuovo
    return m, capo[f[:, 0]]


def _senza_bolle(P, N, C, fac):
    """Le bolle chiuse dentro la pietra e le schegge sotto terra non le vede nessuno: via prima di tagliare, sennò si ritrovano a spasso per aria col primo pezzo."""
    _, capo = _isole(fac, np.zeros(len(fac), np.int64), 0, len(P)); q, inv, conta = np.unique(capo, return_inverse=True, return_counts=True); inv = inv.reshape(-1); a, b, c = P[fac[:, 0]], P[fac[:, 1]], P[fac[:, 2]]
    pieno = np.bincount(inv, (a * np.cross(b, c)).sum(1) / 6, minlength=len(q)); alto = np.full(len(q), -9.0); np.maximum.at(alto, inv, np.maximum(np.maximum(a[:, 1], b[:, 1]), c[:, 1])); buone = ((pieno > 3e-4) & (alto > -0.30)) | (conta > 0.05 * len(fac))
    fac = fac[buone[inv]]; usati = np.unique(fac); nuovo = np.zeros(len(P), np.int64); nuovo[usati] = np.arange(len(usati)); return P[usati], N[usati], C[usati], nuovo[fac]


def _pulisci(fac, chi, quale, n, nome=""):
    """Un pezzo è uno solo: le briciole staccate da lui restano attaccate a chi hanno accanto."""
    for guarda, va in ((quale, 0), (0, quale)):
        m, isola = _isole(fac, chi, guarda, n)
        if not len(m):
            print("  attenzione: il pezzo %d %s è vuoto" % (guarda, nome)); continue
        q, conta = np.unique(isola, return_counts=True); grande = q[conta.argmax()]; poche = (isola != grande) if guarda else (conta[np.searchsorted(q, isola)] < 0.02 * len(m))
        if poche.any() and not guarda:                                        # le briciole di chi resta vanno col pezzo solo se lo toccano: un sasso per conto suo sta dov'è
            suoi = np.zeros(n, bool); suoi[fac[chi == quale]] = True; t = np.zeros(len(q), bool); np.logical_or.at(t, np.searchsorted(q, isola), suoi[fac[m]].any(1)); poche &= t[np.searchsorted(q, isola)]
        if poche.any():
            chi[m[poche]] = va
            if conta.max() < 0.93 * conta.sum() and guarda:
                print("  attenzione: il pezzo %d %s è in %d parti (la più grande è il %d%%)" % (guarda, nome, len(q), 100 * conta.max() / conta.sum()))
    return chi


# ------------------------------------------------------------------ la faccia rotta
def delaunay(q):
    """I triangoli di un mucchio di punti nel piano (Bowyer e Watson): poche centinaia di punti, basta così."""
    n = len(q); c = q.mean(0); r = np.abs(q - c).max() * 30; q = np.concatenate([q, c + r * np.array([(-1.0, -1.0), (1.0, -1.0), (0.0, 1.3)])])
    T = np.zeros((4 * n + 64, 3), np.int64); O = np.zeros((4 * n + 64, 3)); vivi = np.zeros(4 * n + 64, bool)
    def cerchio(t):
        a, b, d = q[t[:, 0]], q[t[:, 1]], q[t[:, 2]]; u, v = b - a, d - a; k = 2 * (u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]); k = np.where(np.abs(k) < 1e-18, 1e-18, k); uu, vv = (u * u).sum(1), (v * v).sum(1)
        o = np.stack([v[:, 1] * uu - u[:, 1] * vv, u[:, 0] * vv - v[:, 0] * uu], 1) / k[:, None]; return np.concatenate([a + o, (o * o).sum(1)[:, None]], 1)
    T[0] = (n, n + 1, n + 2); O[:1] = cerchio(T[:1]); vivi[0] = True; usati = 1; liberi = []
    for i in np.random.default_rng(3).permutation(n):
        d = O[:usati, :2] - q[i]; via = np.where(vivi[:usati] & ((d * d).sum(1) < O[:usati, 2]))[0]; t = T[via]
        lati = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); _, primo, conta = np.unique(lati.min(1) * (n + 3) + lati.max(1), return_index=True, return_counts=True); lati = lati[primo[conta == 1]]
        vivi[via] = False; liberi += via.tolist(); nuovi = np.concatenate([lati, np.full((len(lati), 1), i)], 1)
        posti = [liberi.pop() if liberi else -1 for _ in nuovi]
        for j, x in enumerate(posti):
            if x < 0:
                posti[j] = usati; usati += 1
        T[posti] = nuovi; O[posti] = cerchio(nuovi); vivi[posti] = True
    t = T[:usati][vivi[:usati]]; return t[(t < n).all(1)]


def _dentro(q, a, b):
    """Pari o dispari: se i punti q stanno dentro il giro di segmenti a-b (nel piano)."""
    r = np.zeros(len(q), bool)
    for i in range(0, len(q), 4000):
        y = q[i:i + 4000, 1:2]; x = q[i:i + 4000, 0:1]; su = (a[None, :, 1] > y) != (b[None, :, 1] > y); den = np.where(b[:, 1] == a[:, 1], 1e-12, b[:, 1] - a[:, 1])
        r[i:i + 4000] = (su & (x < a[None, :, 0] + (y - a[None, :, 1]) * (b[:, 0] - a[:, 0])[None] / den[None])).sum(1) % 2 == 1
    return r


def _lontano(q, a, b, quale=False):
    """La distanza dal segmento più vicino (in quante dimensioni si vuole); `quale`: anche qual è."""
    v = b - a; l = np.maximum((v * v).sum(1), 1e-18); r = np.full(len(q), 1e9); chi = np.zeros(len(q), np.int64)
    for i in range(0, len(a), 64):
        w = q[:, None] - a[None, i:i + 64]; t = np.clip((w * v[None, i:i + 64]).sum(2) / l[None, i:i + 64], 0, 1); d = np.linalg.norm(w - t[..., None] * v[None, i:i + 64], axis=2); m = d.argmin(1); d = d[np.arange(len(q)), m]
        chi = np.where(d < r, m + i, chi); r = np.minimum(r, d)
    return (r, chi) if quale else r


def tappo(bordo, lati, s, v, passo, seme=0):
    """La faccia rotta dentro il giro `bordo` (punti) `lati` (coppie d'indici): segue s = 0, guardandola lungo v, il verso in cui s cresce. I primi punti che rende sono quelli del bordo.
    Rende punti, triangoli girati verso +v e, a giri, i lati che ha dovuto spezzare (a, b, punto nuovo): li deve spezzare anche chi sta dall'altra parte."""
    v = V(*v) / np.linalg.norm(v); a = np.cross(v, V(0.31, 0.17, 0.94)); a /= np.linalg.norm(a); b = np.cross(v, a); piano = lambda p: np.stack([p @ a, p @ b], 1)
    q = piano(bordo); mn, mx = q.min(0), q.max(0); caso = np.random.default_rng(seme); g = []
    for j, y in enumerate(np.arange(mn[1], mx[1] + passo, passo * 0.866)):
        x = np.arange(mn[0] + (j % 2) * passo * 0.5, mx[0] + passo, passo); g.append(np.stack([x, np.full(len(x), y)], 1))
    g = np.concatenate(g); g = g + caso.uniform(-0.24, 0.24, g.shape) * passo; g = g[_dentro(g, q[lati[:, 0]], q[lati[:, 1]])]
    if len(g):
        g = g[_lontano(g, q[lati[:, 0]], q[lati[:, 1]]) > 0.50 * passo]
    h = bordo @ v; lo = np.full(len(g), h.min() - 0.7); hi = np.full(len(g), h.max() + 0.7); casa = g[:, :1] * a + g[:, 1:] * b
    if len(g):
        for _ in range(26):
            m = (lo + hi) / 2; su = s(casa + m[:, None] * v) > 0; hi = np.where(su, m, hi); lo = np.where(su, lo, m)
    P = np.concatenate([bordo, casa + ((lo + hi) / 2)[:, None] * v]); lati = lati.copy(); giri = []
    for giro_ in range(7):
        t = delaunay(piano(P) + caso.uniform(-1e-7, 1e-7, (len(P), 2))); e = np.sort(_lati(t), 1); ci = np.isin(lati.min(1) * len(P) + lati.max(1), e[:, 0] * len(P) + e[:, 1])
        if ci.all() or giro_ == 6 or (~ci).sum() > 400:
            if not ci.all():
                print("  attenzione: nella faccia rotta restano %d lati fuori posto" % (~ci).sum())
            break
        x = np.where(~ci)[0]; m = np.arange(len(x)) + len(P); P = np.concatenate([P, (P[lati[x, 0]] + P[lati[x, 1]]) / 2])                 # un lato che non c'è: un punto a metà
        giri.append(np.stack([lati[x, 0], lati[x, 1], m], 1)); lati = np.concatenate([lati[ci], np.stack([lati[x, 0], m], 1), np.stack([m, lati[x, 1]], 1)])
    q = piano(P); t = t[_dentro(q[t].mean(1), q[lati[:, 0]], q[lati[:, 1]])]; u, w = q[t[:, 1]] - q[t[:, 0]], q[t[:, 2]] - q[t[:, 0]]; giu = u[:, 0] * w[:, 1] - u[:, 1] * w[:, 0]
    return P, np.where((giu > 0)[:, None], t, t[:, ::-1]), giri


# ------------------------------------------------------------------ la luce del nucleo sulla pietra
def luce_dentro(p, n, f, fonti, forza=1.0, passi=26):
    """Quanta luce arriva in ogni punto dai pezzetti del nucleo (x, y, z, quanto), con le ombre: si cammina nella formula verso ognuno."""
    r = np.zeros(len(p)); da = p + n * 0.018
    for fx, fy, fz, quanto in fonti:
        v = V(fx, fy, fz) - da; l = np.maximum(np.linalg.norm(v, axis=1), 1e-3); v = v / l[:, None]; cos = np.clip((n * v).sum(1) * 0.86 + 0.14, 0, 1); vivi = np.where(cos > 0.001)[0]
        t = np.full(len(vivi), 0.02); vede = np.ones(len(vivi)); fine = np.minimum(l[vivi] - 0.13, 2.6)
        for _ in range(passi):
            m = (t < fine) & (vede > 0.02)
            if not m.any():
                break
            d = f(da[vivi[m]] + t[m, None] * v[vivi[m]])[0]; vede[m] = np.minimum(vede[m], np.clip(0.5 + 9.0 * d / np.maximum(t[m], 0.05), 0, 1)); t[m] += np.clip(d * 0.9, 0.022, 0.30)
        r[vivi] += quanto * cos[vivi] * vede / (l[vivi] ** 2 + 0.06)
    return r * forza


# ------------------------------------------------------------------ dalla formula ai pezzi
def _aperti(fac, n):
    """I lati di queste facce che non hanno la compagna: il giro del buco."""
    e = _lati(fac); k, inv = np.unique(e.min(1) * n + e.max(1), return_inverse=True); conta = np.bincount(inv.reshape(-1), weights=np.where(e[:, 0] < e[:, 1], 1, -1), minlength=len(k)); k = k[conta != 0]
    return np.stack([k // n, k % n], 1)


def spacca(f, scatola, passo, triangoli, rotture, tempi=(), fonti=(), maglia=0.085, luce=(0.05, 0.15, 0.42), largo=0.05, peso_colori=0.35, forza=0.10, intera=300, importa=None, cassa=None, riusa=False):
    """La scultura f tagliata nei suoi pezzi. `rotture`: [(s, v)], in ordine: s(p) positiva nel pezzo che se ne va, v il verso in cui cresce (vista lungo v la rottura non si ripiega mai su
    se stessa: una conca, un piano storto). Se la rottura riguarda solo una parte della figura
    (una canna, un petalo) sono tre: (s, v, piena), dove `piena` è la stessa s senza quel confine. `importa(p)`: dove servono più triangoli (`snellisci`). `cassa`: dove tenere la pelle fitta, che è il
    grosso del conto; con `riusa` la si riprende da lì (per ritoccare tagli e triangoli). Rende la forma con UV e UV2."""
    t0 = time.time(); piene = [r[2] if len(r) > 2 else r[0] for r in rotture]; rotture = [r[:2] for r in rotture]
    if riusa and cassa and os.path.exists(cassa):
        P, N, C, fac = pickle.load(open(cassa, "rb"))
    else:
        P, N, C, fac = scolpisci_fine(f, *scatola, passo, 0, luce=luce, largo=largo, intera=intera)
        if cassa:
            pickle.dump((P, N, C, fac), open(cassa, "wb"))
    P, N, C, fac = _senza_bolle(P, N, C, fac)
    t1 = time.time(); chi = np.zeros(len(fac), np.int64)
    for k, (s, _) in enumerate(rotture, 1):
        sv = _a_fette(lambda q: (s(q), {}), P)[0]; sv = np.where(np.abs(sv) < 0.22 * passo, 0.0, sv); P, N, C, fac, chi, _ = dividi(P, N, C, fac, chi, chi == 0, s, sv, k); chi = _pulisci(fac, chi, k, len(P))
    fitti = len(fac); prima = 10 ** 9
    while len(fac) > triangoli * 1.1 and len(fac) < prima * 0.9:             # chi ha tante cose fuse insieme (le costole di basalto) si ferma a mezza strada: ripartendo da capo i divieti cadono e va avanti
        prima = len(fac); tieni, fac, chi = snellisci(P, N, C, fac, triangoli, peso_colori, di_chi=chi, importa=None if importa is None else importa(P)); P, N, C = P[tieni], N[tieni], C[tieni]; print("  snellito: %d → %d" % (prima, len(fac)), flush=True)
    N = raddrizza(P, N, fac); pelle = len(fac); t2 = time.time()
    lembo = np.zeros(len(fac), np.int64)                                       # 0 la pelle, j la faccia della rottura j dalla parte di chi resta, -j dalla parte del pezzo: tutto in una rete sola di punti
    resti = lambda q, fino: np.max(np.stack([f(q)[0]] + [r[0](q) for r in rotture[:fino]]), 0)
    for k, (s, v) in enumerate(rotture, 1):
        m = (lembo > 0) & (chi == 0)
        if m.any():                                                            # le facce rotte di prima si tagliano ancora; dove toccano la pelle comanda la pelle, che è già tagliata
            sv = s(P); sv = np.where(np.abs(sv) < 0.10 * maglia, 0.0, sv); mio = np.zeros(len(P), bool); altri = np.zeros(len(P), bool)
            mio[fac[(lembo == 0) & (chi == k)]] = True; altri[fac[(lembo == 0) & ((chi == 0) | (chi > k))]] = True; a = np.maximum(np.abs(sv), 1e-4)
            sv = np.where(mio & altri, 0.0, np.where(mio, a, np.where(altri, -a, sv))); P, N, C, fac, chi, madre = dividi(P, N, C, fac, chi, m, s, sv, k); lembo = lembo[madre]
        giro = _aperti(fac[chi == k], len(P))
        if not len(giro):
            print("  il pezzo %d si stacca intero" % k if (chi == k).any() else "  attenzione: la rottura %d non ha bordo" % k); continue
        usati, inv = np.unique(giro, return_inverse=True); q, t, spezzati = tappo(P[usati], inv.reshape(-1, 2), piene[k - 1], v, maglia, k); nb = len(usati); tutti = np.concatenate([usati, np.arange(len(q) - nb) + len(P)])
        P = np.concatenate([P, q[nb:]]); vuoti = np.zeros((len(q) - nb, 3)); N = np.concatenate([N, vuoti]); C = np.concatenate([C, np.zeros((len(vuoti), C.shape[1]))]); t = tutti[t]
        for g in spezzati:
            a, b, c = tutti[g].T; N[c] = _medio(N[a], N[b], 0.5); C[c] = (C[a] + C[b]) / 2; M = len(P); chiave = np.minimum(a, b) * M + np.maximum(a, b); o = np.argsort(chiave); chiave, c = chiave[o], c[o]
            e = np.sort(_lati(fac), 1); e = e[:, 0] * M + e[:, 1]; i = np.clip(np.searchsorted(chiave, e), 0, len(chiave) - 1); fac, madre = _parti(P, fac, np.where(chiave[i] == e, c[i], -1).reshape(3, -1).T); chi, lembo = chi[madre], lembo[madre]
        fac = np.concatenate([fac, t, t[:, ::-1]]); chi = np.concatenate([chi, np.zeros(len(t), np.int64), np.full(len(t), k)]); lembo = np.concatenate([lembo, np.full(len(t), k), np.full(len(t), -k)])
    # tutto in una mesh: un vertice per ogni pezzo e ogni lembo che lo usa
    linee = {}; f0 = fac[lembo == 0]; x = np.tile(chi[lembo == 0], 3); e = _lati(f0); q, inv = np.unique(e.min(1) * len(P) + e.max(1), return_inverse=True); inv = inv.reshape(-1)
    basso = np.full(len(q), 99); alto = np.full(len(q), -1); np.minimum.at(basso, inv, x); np.maximum.at(alto, inv, x)
    quando = np.array([99.0] + list(tempi) + [1.0] * (len(rotture) - len(tempi)))
    for k in range(len(rotture) + 1):
        m = (basso != alto) & ((basso == k) | (alto == k)); linee[k] = (P[q[m] // len(P)], P[q[m] % len(P)], np.minimum(quando[np.minimum(basso[m], len(rotture))], quando[np.maximum(alto[m], 0)]))
    fuori = []
    def metti(fa, ch, normali, colori, ff, segno, lume=True):
        w, idx = np.unique(fa * 64 + ch[:, None], return_inverse=True); vi, di = w // 64, w % 64; n = normali(vi); u = np.zeros((len(vi), 2))
        if lume and len(fonti):
            u[:, 0] = np.clip(luce_dentro(P[vi], n, ff, fonti, forza), 0, 4)
        lontano, u[:, 1] = segno(vi, di); fuori.append((P[vi], n, colori(vi, n), idx.reshape(-1, 3), u, np.stack([di.astype(float), lontano], 1)))
    def vicino(vi, di):
        r = np.full(len(vi), 9.0); t = np.zeros(len(vi))
        for k, (a, b, ora) in linee.items():
            if len(a) and (di == k).any():
                x, j = _lontano(P[vi[di == k]], a, b, True); r[di == k] = np.minimum(x, 9.0); t[di == k] = ora[j]
        return r, t
    metti(f0, chi[lembo == 0], lambda vi: N[vi], lambda vi, n: C[vi], f, vicino)
    for k, (s, v) in enumerate(rotture, 1):
        a, b, _ = linee[k]
        for lato, (fa, ch) in enumerate([(fac[lembo == k], chi[lembo == k]), (fac[lembo == -k], chi[lembo == -k])]):
            if not len(fa):
                continue
            verso = -1.0 if lato else 1.0; ff = (lambda w, k=k, s=s: (np.maximum(resti(w, k - 1), -s(w)), {})) if lato else (lambda w, k=k: (resti(w, k), {}))
            vi = np.unique(fa); orlo = np.full(len(P), 0.3); orlo[vi] = _lontano(P[vi], a, b) if len(a) else 0.3
            g = np.zeros_like(P); h = _pendenza(lambda w, k=k: (piene[k - 1](w), {}), P[vi], 0.02) * verso; g[vi] = h / np.maximum(np.linalg.norm(h, axis=1), 1e-9)[:, None]; piana = raddrizza(P, g, fa, 1.0); g = piana * 0.72 + g * 0.28; g /= np.maximum(np.linalg.norm(g, axis=1), 1e-9)[:, None]
            def colori(vi, n, ff=ff, orlo=orlo):
                piega = np.zeros(len(vi)); spigolo = np.exp(-orlo[vi] / 0.035)
                for h, w in zip(luce, (0.36, 0.34, 0.30)):
                    piega += w * np.clip(ff(P[vi] + n * h)[0] / h, 0, 1)
                return np.stack([np.maximum(piega, 0.75 * spigolo), np.ones(len(vi)), spigolo, np.ones(len(vi))], 1)
            metti(fa, ch, lambda vi, g=g: g[vi], colori, ff, lambda vi, di, orlo=orlo, k=k: (-(0.01 + orlo[vi]), np.full(len(vi), quando[k])), not lato)
    forma = unisci6(*fuori); guasti = [len(_aperti(fac[chi == k], len(P))) for k in range(len(rotture) + 1)]
    print("  %d triangoli fitti → %d di pelle + %d di facce rotte, %d vertici; pezzi %s%s" % (fitti, pelle, len(forma[3]) - pelle, len(forma[0]), np.bincount(forma[5][forma[3][:, 0], 0].astype(int)).tolist(), "; APERTI %s" % guasti if any(guasti) else ", tutti chiusi")); print("  %.0f s la pelle fitta, %.0f tagli e snellimento, %.0f facce rotte e luce" % (t1 - t0, t2 - t1, time.time() - t2), flush=True)
    return forma


def unisci6(*forme):
    """Unisce forme (p, n, colori, facce, uv, uv2); a chi non li ha si danno zeri: pezzo 0, lontano da ogni rottura."""
    esce = [[] for _ in range(6)]; o = 0
    for x in forme:
        n = len(x[0]); u = x[4] if len(x) > 4 else np.zeros((n, 2)); w = x[5] if len(x) > 5 else np.tile([0.0, 9.0], (n, 1))
        for lista, v in zip(esce, (x[0], x[1], x[2], x[3] + o, u, w)):
            lista.append(v)
        o += n
    return tuple(np.concatenate(v) for v in esce)


# ------------------------------------------------------------------ dove si ferma ogni pezzo
def quota(f, largo=3.4, passo=0.07, alto=1.6):
    """Il profilo di quello che sta per terra (la formula f, da sola): una griglia di altezze, per posarci sopra i pezzi."""
    a = np.arange(-largo, largo + passo, passo); x, z = np.meshgrid(a, a, indexing="ij"); h = np.zeros(x.size); vivi = np.ones(x.size, bool); p = np.stack([x.ravel(), x.ravel() * 0, z.ravel()], 1)
    for y in np.arange(alto, 0, -passo * 0.6):
        q = p[vivi]; q[:, 1] = y; m = f(q)[0] < 0; i = np.where(vivi)[0][m]; h[i] = y; vivi[i] = False
    h = h.reshape(x.shape)
    def suolo(q):
        u = np.clip((q[:, 0] + largo) / passo, 0, len(a) - 1.001); w = np.clip((q[:, 2] + largo) / passo, 0, len(a) - 1.001); i, j = u.astype(int), w.astype(int); u, w = u - i, w - j
        return (h[i, j] * (1 - u) + h[i + 1, j] * u) * (1 - w) + (h[i, j + 1] * (1 - u) + h[i + 1, j + 1] * u) * w
    return suolo


def _ruota(asse, a):
    x, y, z = asse / np.linalg.norm(asse); c, s = np.cos(a), np.sin(a); o = 1 - c
    return np.array([[o * x * x + c, o * x * y - z * s, o * x * z + y * s], [o * x * y + z * s, o * y * y + c, o * y * z - x * s], [o * x * z - y * s, o * y * z + x * s, o * z * z + c]])


def posa(p, suolo, verso, quanto, gradi=(60, 125), seme=0, affonda=0.05, torce=30, rolla=25, perno=None):
    """Come si ferma un pezzo caduto dalla parte `verso` (gradi: 0 = davanti, 90 = a destra di chi guarda la figura da dietro), col centro a `quanto` metri dall'asse: fra tante pose possibili quella
    che sta più bassa. Rende perno, arrivo, asse e angolo. `perno`: il punto attorno a cui gira, se non è il suo centro (la radice di un petalo): allora è quello che va a `quanto`."""
    c = (p.min(0) + p.max(0)) / 2 if perno is None else V(*perno); q = p - c; g = np.radians(verso); u = V(np.sin(g), 0, np.cos(g)); traverso = V(np.cos(g), 0, -np.sin(g)); caso = np.random.default_rng(seme); meglio = None
    for a in np.arange(gradi[0], gradi[1] + 1, 5.0):
        for t in caso.uniform(-1, 1, 5):
            r = _ruota(V(0, 1, 0), np.radians(torce * t)) @ _ruota(traverso, np.radians(a)) @ _ruota(u, np.radians(rolla * caso.uniform(-1, 1))); w = q @ r.T; alto = -w[:, 1].min()
            if meglio is None or alto < meglio[0]:
                meglio = (alto, r, w)
    _, r, w = meglio; w = w + u * quanto; y = (suolo(w) - w[:, 1]).max() - affonda; arrivo = u * quanto + V(0, y, 0)
    ang = np.arccos(np.clip((np.trace(r) - 1) / 2, -1, 1)); asse = V(r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1]); asse = asse / max(np.linalg.norm(asse), 1e-9)
    return c, arrivo, asse, ang
