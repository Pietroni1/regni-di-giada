#!/usr/bin/env python3
"""I giganti scolpiti (note/mostri.md, Blocco 39): il Colosso Ardente e il Dormiente del Lago, sulle ossa e coi gesti del golem; la Madre delle Canne Cantanti, su quelle della tigre.

    python3 tools/effetti/giganti.py colosso                          scrive godot/modelli/creatura_colosso.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/giganti.py colosso --foto cartella          anche un foglio d'anteprima
    python3 tools/effetti/giganti.py colosso --svelto --foto cartella [--pezzi busto,testa] [--viste=20:4,160:4] [--posa=attacco:0.35]     una bozza; non scrive il .glb, se non con --scrivi

Ogni gigante è un modulo, `gigante_NOME.py`: PEZZI (nome: a che osso è attaccato, o None se lo muove il client; la formula; le ossa delle figure che se ne staccano; la scatola in cui si calcola;
il passo della griglia; quanti triangoli tenere), OSSA (quelle in più: padre e giunto), TINTE (per l'anteprima). Come i guerrieri vuoti (terrecotte.py) sono gusci rigidi, uno per osso. In più un
pezzo può avere delle figure fuse nella massa che ne escono intere quando il gigante va in pezzi: la pelle è una sola, senza giunture, ma i triangoli di ogni figura stanno su un osso loro, fermo
rispetto a quello del pezzo, e così `cocci.gd` le separa da sé. Quello che cade è un guscio aperto dietro: la pelle è a due facce, e il rovescio è brace.

Un modulo può avere anche delle cose che non passano dalla griglia (`cose()`, un Fascio di giganti_canne.py: canne, foglie, conchiglie), e una funzione sua per i pesi (`pesi`), per chi si piega invece
di essere a gusci.

Le ossa vengono da creatura_golem.glb, che le scrive in centimetri con un nodo che le rimpicciolisce: qui diventano metri, come quelle di base_uomo, così quello che
si appende alle ossa non va scalato. Colori dei vertici e UV sono quelli dei guerrieri vuoti; la seconda UV (la parte) dice, dei materiali dei soldati, a quale voce della loro tabella appartiene il punto.
"""
import argparse, hashlib, importlib, inspect, json, os, re, struct, sys, time
from concurrent.futures import ProcessPoolExecutor
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI); sys.path.insert(0, os.path.join(QUI, '..', 'gesti'))
import cavi_forme, giganti_forme
from giganti_forme import V, Massa
from belve_rete import _spigoli, INTORNO, semplifica, normali_di, tieni_grandi, compatta, unito, disegna, tavola, pezzi_uniti
from bestie_glb import Glb

RADICE = os.path.join(QUI, '..', '..', 'godot', 'modelli')
SERBO = os.path.expanduser('~/.cache/regni/giganti')             # i pezzi già scolpiti: si rifanno solo quelli la cui formula è cambiata
BRACE = 8                                                         # il materiale di quello che sta dentro


# ------------------------------------------------------------------ le ossa del golem
class Ossa:
    """Lo scheletro di una creatura importata (`file`), o di una specie di mostri.glb (`('mostri', 'tigre')`), in metri: nomi, padri, riposo, azioni."""
    def __init__(self, file):
        file, specie = (file, '') if isinstance(file, str) else file; self.prefisso = specie + ':' if specie else ''
        self.g = Glb(os.path.join(RADICE, file + '.glb')); self.sk = sk = self.g.scheletro(specie + '_scheletro' if specie else ''); s = float(sk.sopra[0, 0])
        assert np.allclose(sk.sopra, np.diag([s, s, s, 1.0])) and np.abs(sk.s0 - 1).max() < 1e-3
        self.misura = s; self.nomi = list(sk.nomi); self.padri = list(sk.padri); self.t = sk.t0 * s; self.r = sk.r0.copy()
        t, r = self.t[None], self.r[None]; g = sk.globali(t, r, np.ones((1, len(self.nomi), 3)))[0]; self.riposo = g

    def aggiungi(self, nome, padre, dove):
        """Un osso in più, fermo rispetto a suo padre, col giunto in `dove` e gli assi del mondo."""
        i = self.nomi.index(padre); g = np.eye(4); g[:3, 3] = dove; loc = np.linalg.inv(self.riposo[i]) @ g
        self.nomi.append(nome); self.padri.append(i); self.t = np.vstack([self.t, loc[:3, 3]]); self.r = np.vstack([self.r, _quat(loc[:3, :3])])
        self.riposo = np.concatenate([self.riposo, g[None]])

    def azioni(self):
        return self.g.nomi_animazioni()

    def posa(self, azione, a):
        """Le trasformazioni (4×4) che portano ogni osso dal riposo alla posa di quell'azione all'istante `a`."""
        n = len(self.sk.nomi); t, r, s = self.sk.posa(self.prefisso + azione, np.array([a])); g = self.sk.globali(t * self.misura, r, s)[0]
        for i in range(n, len(self.nomi)):
            p = self.padri[i]; g = np.concatenate([g, (g[p] @ np.linalg.inv(self.riposo[p]) @ self.riposo[i])[None]])
        return g @ np.linalg.inv(self.riposo)


def muovi(ossa, azione, quando, P, N, O):
    """I punti e le normali di una pelle (O = ossa e pesi, quattro per punto) in una posa."""
    G = ossa.posa(azione, quando); M = (G[O[0]] * O[1][..., None, None]).sum(1); return np.einsum('nab,nb->na', M[:, :3, :3], P) + M[:, :3, 3], np.einsum('nab,nb->na', M[:, :3, :3], N)


def _quat(m):
    w = np.sqrt(max(0.0, 1 + m[0, 0] + m[1, 1] + m[2, 2])) / 2
    if w > 1e-3:
        return np.array([(m[2, 1] - m[1, 2]) / (4 * w), (m[0, 2] - m[2, 0]) / (4 * w), (m[1, 0] - m[0, 1]) / (4 * w), w])
    i = int(np.argmax(np.diag(m))); j, k = (i + 1) % 3, (i + 2) % 3; q = np.zeros(4); s = np.sqrt(max(1e-12, 1 + m[i, i] - m[j, j] - m[k, k])) * 2
    q[i] = s / 4; q[j] = (m[j, i] + m[i, j]) / s; q[k] = (m[k, i] + m[i, k]) / s; q[3] = (m[k, j] - m[j, k]) / s; return q


# ------------------------------------------------------------------ dalla formula alla pelle
def _vicine(R, lato):
    """Le celle di una griglia rada che possono contenere la superficie: un angolo le sta vicino, o il segno cambia."""
    m = np.array(R.shape) - 1; v = np.zeros(m, bool); segni = np.zeros(m, np.int8)
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                q = R[a:m[0] + a, b:m[1] + b, c:m[2] + c]; v |= np.abs(q) < lato; segni += (q < 0)
    return v | ((segni > 0) & (segni < 8))


def _gonfia(x, k):
    return np.repeat(np.repeat(np.repeat(x, k, 0), k, 1), k, 2)


def _angoli(celle, k):
    """I punti (di una griglia `k` volte più fitta) che stanno nelle celle segnate, facce comprese."""
    fa = np.zeros(np.array(celle.shape) * k + 1, bool); fa[:-1, :-1, :-1] = _gonfia(celle, k)
    for asse in range(3):
        su = [slice(None)] * 3; giu = [slice(None)] * 3; su[asse] = slice(1, None); giu[asse] = slice(0, -1); fa[tuple(su)] |= fa[tuple(giu)].copy()
    return fa


def _griglia(f, mn, mx, passo, salti=(3, 2)):
    """La distanza su tutta la griglia, ma calcolata solo vicino alla superficie: una griglia rada (un punto ogni sei), nelle celle che possono contenerla una ogni due, e solo lì tutti i punti.
    Il resto prende il valore dell'angolo più vicino: il segno è giusto, e tanto basta."""
    mn, mx = V(*mn), V(*mx); tutto = salti[0] * salti[1]; m = np.ceil((mx - mn) / (passo * tutto)).astype(int); quanti = 0
    assi = [mn[i] + passo * tutto * np.arange(m[i] + 1) for i in range(3)]; g = np.stack(np.meshgrid(*assi, indexing='ij'), -1).reshape(-1, 3)
    D = _a_fette(f, g, 9000, passo * tutto * 4).reshape(m + 1).astype(np.float32); resta = tutto; celle = np.ones(m, bool)
    for k in salti:
        celle = celle & _vicine(D, passo * resta * 1.02); resta //= k; fitta = np.pad(_gonfia(D[:-1, :-1, :-1], k), ((0, 1),) * 3, mode='edge'); i = np.flatnonzero(_angoli(celle, k)); n = fitta.shape
        fitta.reshape(-1)[i] = _a_fette(f, mn + passo * resta * np.stack(np.unravel_index(i, n), 1), 9000, passo * resta * 10); D = fitta; celle = _gonfia(celle, k); quanti += len(i)
    return mn, D, quanti


TETRA = np.array([[1, -1, -1], [-1, -1, 1], [-1, 1, -1], [1, 1, 1]], float)


def _grad(f, p, e):
    """Il gradiente da quattro punti attorno, e il valore in mezzo."""
    v = [f(p + e * k) for k in TETRA]; return sum(k * x[:, None] for k, x in zip(TETRA, v)) / (4 * e), sum(v) / 4


def _posa(f, P, passo, giri=1):
    casa = P.copy()
    for _ in range(giri):
        g, v = _grad(f, P, passo * 0.3); P = P - (v / np.maximum((g * g).sum(1), 0.05))[:, None] * g; P = casa + np.clip(P - casa, -passo * 0.6, passo * 0.6)
    return P


def _in_fila(p, lato):
    """L'ordine che tiene vicini i punti vicini (curva di Morton su cubetti di `lato` metri)."""
    c = np.floor((p - p.min(0)) / lato).astype(np.int64); k = np.zeros(len(p), np.int64)
    for i in range(8):
        for a in range(3):
            k |= ((c[:, a] >> i) & 1) << (3 * i + a)
    return np.argsort(k, kind='stable')


def _a_fette(f, p, quanti=9000, lato=0.06):
    """La formula a mucchi di punti vicini fra loro: chi è lontano da tutto il mucchio si salta in blocco (vedi `Massa.qui` e `Soldato`)."""
    if len(p) <= 2500:
        return f(p)
    o = _in_fila(p, lato); esce = None
    for a in range(0, len(p), quanti):
        i = o[a:a + quanti]; v = f(p[i])
        if esce is None:
            esce = np.empty((len(p),) + v.shape[1:], v.dtype)
        esce[i] = v
    return esce


def pezzo(forma, mn, mx, passo, meta, chi=''):
    """`forma(p)` rende una Massa: di lì la distanza, il materiale, la figura a cui appartiene il punto. Rende punti, normali, colori (4), (materiale, parte), triangoli, la figura di ogni punto."""
    d = lambda p: _a_fette(lambda q: forma(q).d, p); che = lambda p: _a_fette(lambda q: forma(q).classe(), p)
    da, D, quanti = _griglia(lambda p: forma(p).d, mn, mx, passo); n = np.array(D.shape)
    lati = [k for k, q in (('-x', D[0]), ('+x', D[-1]), ('-y', D[:, 0]), ('+y', D[:, -1]), ('-z', D[:, :, 0]), ('+z', D[:, :, -1])) if q.min() < 0]
    if lati:
        print('  attenzione: %s tocca il bordo della griglia: %s' % (chi, ' '.join(lati)), file=sys.stderr)
    N = n + 1; tutte = []
    for a, i, fuori, dove in _spigoli(D < 0, D, da, passo):
        u, w = [(1, 2), (2, 0), (0, 1)][a]; quattro = []
        for du, dw in INTORNO:
            c = i.copy(); c[:, u] += du; c[:, w] += dw; quattro.append((c[:, 0] * N[1] + c[:, 1]) * N[2] + c[:, 2])
        tutte.append((np.stack(quattro, 1), fuori, dove))
    del D
    q, fuori, dove = (np.concatenate([t[k] for t in tutte]) for k in range(3))
    _, ind = np.unique(q, return_inverse=True); ind = ind.reshape(q.shape); nv = ind.max() + 1; conta = np.bincount(ind.ravel(), minlength=nv)
    P = np.stack([np.bincount(ind.ravel(), np.repeat(dove[:, k], 4), nv) for k in range(3)], 1) / conta[:, None]; ind = np.where(fuori[:, None], ind[:, ::-1], ind)
    corta = (np.linalg.norm(P[ind[:, 0]] - P[ind[:, 2]], axis=1) <= np.linalg.norm(P[ind[:, 1]] - P[ind[:, 3]], axis=1))[:, None]
    T = np.concatenate([np.where(corta, ind[:, [0, 1, 2]], ind[:, [1, 2, 3]]), np.where(corta, ind[:, [0, 2, 3]], ind[:, [1, 3, 0]])])
    T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0])]; P, T = tieni_grandi(_posa(d, P, passo), T, 60); tanti = len(T)
    classe = che(P[T].mean(1)); P = _rifila(d, che, P, T, classe, passo)
    if meta and len(T) > meta:
        peso = _a_fette(lambda p: forma(p).conta(), P)
        P, T, classe = semplifica(P, T, meta, peso=peso, parte=classe)
    return _vesti(forma, P, T, classe, passo) + (tanti, quanti)


def _vesti(forma, P, T, classe, passo):
    """Dalla rete già ridotta: normali, luce nelle pieghe, spigoli, fuliggine, materiale. I punti al confine fra due classi si sdoppiano."""
    esce = []; n0 = 0
    for k in np.unique(classe):                                                        # al confine fra due materiali i punti sono doppi
        p, t = compatta(P, T[classe == k]); esce.append((p, normali_di(p, t), np.full(len(p), k), t + n0)); n0 += len(p)
    p, nf, k, T = (np.concatenate([z[i] for z in esce]) for i in range(4)); vuoto = k % 16 == BRACE; liscia = lambda q: _a_fette(lambda r: forma(r).liscia, q)
    g = np.where(vuoto[:, None], nf, unito(_grad(liscia, p, passo * 0.5)[0])); o = (g * nf).sum(1)[:, None]
    nn = unito(nf + g * np.clip((o - 0.35) / 0.4, 0, 1) * 1.5); luce = np.zeros(len(p))      # dove la formula e la rete non vanno d'accordo comanda la rete
    for h, w in ((0.010, 0.26), (0.026, 0.28), (0.065, 0.26), (0.140, 0.20)):
        luce += w * np.clip(liscia(p + nn * h) / h, 0, 1)
    dentro = -liscia(p - nn * 0.010) / 0.010; fumo = _a_fette(lambda q: forma(q).fumo(), p)
    c = np.stack([luce, vuoto * 1.0, np.clip(1.25 - dentro * 1.25, 0, 1), 1.0 - fumo * ~vuoto], 1)
    return p, nn, np.clip(c, 0, 1), np.stack([np.where(vuoto, 0.0, k % 16), (k // 16) % 256], 1).astype(float), T, k // 4096


def sfoltisci(forma, z, quanto, passo):
    """Un pezzo già scolpito, ridotto ancora a `quanto` (0…1) dei suoi triangoli: dove la rete è piena di confini la prima riduzione si ferma prima del numero chiesto. La brace delle giunture, che
    si vede solo quando si aprono, è quella che ne perde di più."""
    p, _, c, u, T, fig = z[:6]; k = np.where(c[:, 1] > 0.5, BRACE, np.round(u[:, 0])).astype(int) + 16 * np.round(u[:, 1]).astype(int) + 4096 * fig.astype(int)
    _, primo, di = np.unique(np.round(p / 2e-5).astype(np.int64), axis=0, return_index=True, return_inverse=True); P = p[primo]; T2 = di.reshape(-1)[T]; classe = k[T[:, 0]]
    vivi = (T2[:, 0] != T2[:, 1]) & (T2[:, 1] != T2[:, 2]) & (T2[:, 2] != T2[:, 0]); T2, classe = T2[vivi], classe[vivi]; peso = _a_fette(lambda q: forma(q).conta(), P); buio = np.zeros(len(P), bool); buio[T2[classe % 16 == BRACE]] = True
    P, T2, classe = semplifica(P, T2, int(len(T) * quanto), peso=np.where(buio, 0.10, peso), parte=classe); return _vesti(forma, P, T2, classe, passo)


def senza_briciole(z, meno=40, largo=0.035):
    """Via le isole minuscole che restano staccate dal corpo (un ciuffo di muschio a mezz'aria, dove due forme si sfiorano)."""
    P, T = z[0], z[4]; _, primo, di = np.unique(np.round(P / 2e-5).astype(np.int64), axis=0, return_index=True, return_inverse=True); T2 = di.reshape(-1)[T]; c = np.asarray(pezzi_uniti(T2, len(primo))); c = c if len(c) == len(T2) else c[T2[:, 0]]
    k = np.bincount(c); mn = np.full((len(k), 3), 9.0); mx = -mn
    for j in range(3):
        np.minimum.at(mn, c, P[T[:, j]]); np.maximum.at(mx, c, P[T[:, j]])
    via = (k > 0) & (k < meno) & ((mx - mn).max(1) < largo); tieni = ~via[c]
    if tieni.all():
        return z
    usati = np.zeros(len(P), bool); usati[T[tieni]] = True; nuovo = np.cumsum(usati) - 1; return tuple(x[usati] for x in z[:4]) + (nuovo[T[tieni]], z[5][usati])


def _rifila(d, che, P, T, classe, passo, giri=2):
    """Come in cavi_forme: i confini fra due materiali seguono dove il materiale cambia davvero, non i quadretti della griglia."""
    P = P.copy(); nv = len(P); s = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1); t = np.tile(np.arange(len(T)), 3)
    k = s[:, 0] * nv + s[:, 1]; o = np.argsort(k, kind='stable'); k, s, t = k[o], s[o], t[o]
    u = np.flatnonzero((k[1:] == k[:-1]) & (classe[t[1:]] != classe[t[:-1]]))
    if not len(u):
        return P
    lati, chi = s[u], classe[t[u]]; quanti = np.bincount(lati.ravel(), minlength=nv); v = np.flatnonzero(quanti)
    for _ in range(giri):
        a, b = P[T[t[u]]].mean(1), P[T[t[u + 1]]].mean(1)
        for _ in range(5):
            m = (a + b) / 2; di_a = (che(m) == chi)[:, None]; a, b = np.where(di_a, m, a), np.where(di_a, b, m)
        x = np.repeat((a + b) / 2, 2, 0); dove = np.stack([np.bincount(lati.ravel(), x[:, i], nv) for i in range(3)], 1)[v] / quanti[v, None]
        P[v] = _posa(d, P[v] + np.clip(dove - P[v], -passo * 0.6, passo * 0.6), passo)
    return P


# ------------------------------------------------------------------ i blocchi e il serbo
def _firma(modulo, chi, f, *altro):
    """Le parole della formula, di quelle che chiama (nel suo modulo) e delle misure che legge: se non cambiano, il pezzo già scolpito va bene. Un modulo che ha tabelle grandi, in comune fra tutti
    i pezzi (`A_PARTE`), dice da sé che cosa di quelle riguarda il pezzo `chi` (`firma_di`): cambiare un soldato rifà solo dove sta lui."""
    visti, testi = set(getattr(modulo, 'A_PARTE', ())), []
    if hasattr(modulo, 'firma_di'):
        testi.append(repr(modulo.firma_di(chi)))
    def leggi(g):
        if g in visti:
            return
        visti.add(g); s = inspect.getsource(g); testi.append(s)
        for n in sorted(set(re.findall(r'\b[A-Za-z_][A-Za-z_0-9]*\b', s))):
            h = getattr(modulo, n, None)
            if n in visti:
                continue
            if inspect.isfunction(h) and h.__module__ == modulo.__name__:
                leggi(h)
            elif n in modulo.__dict__ and not hasattr(giganti_forme, n) and isinstance(h, (int, float, str, tuple, list, dict, np.ndarray, giganti_forme.Soldato)):
                visti.add(n); testi.append(n + '=' + repr(h))
    leggi(f)
    for m in (giganti_forme, cavi_forme) + tuple(importlib.import_module(n) for n in getattr(modulo, 'USA', ())):
        testi.append(inspect.getsource(m))
    testi.append(repr(altro)); return hashlib.sha1('\n'.join(testi).encode()).hexdigest()[:20]


def _lavoro(q):
    modulo, nome, svelto = q; m = importlib.import_module('gigante_' + modulo); osso, f, figure, mn, mx, passo, meta = m.PEZZI[nome]; t0 = time.time()
    firma = _firma(m, nome, f, mn, mx, passo, meta, svelto); os.makedirs(SERBO, exist_ok=True); tanti = 0
    def serbo(chi, fa):
        dove = os.path.join(SERBO, chi + '.npz')
        if os.path.exists(dove):
            z = np.load(dove); return tuple(z['a%d' % i] for i in range(6)), False
        z = fa(); np.savez(dove + '.%d.npz' % os.getpid(), **{'a%d' % i: z[i] for i in range(6)}); os.replace(dove + '.%d.npz' % os.getpid(), dove); return z, True
    z, nuovo = serbo(firma, lambda: pezzo(f, mn, mx, passo * (2.0 if svelto else 1.0), int(meta * (0.8 if svelto else 1)), modulo + ' ' + nome))
    if nuovo:
        tanti = z[6]
    quanto = 1.0 if svelto else getattr(m, 'SFOLTISCI', {}).get(nome, getattr(m, 'SFOLTISCI', {}).get('', 1.0))
    if quanto < 1:
        z, altro = serbo('%s_%03d' % (firma, round(quanto * 1000)), lambda: sfoltisci(f, z, quanto, passo)); nuovo |= altro
    return nome, z[:6], (time.time() - t0) if nuovo else 0.0, tanti


# ------------------------------------------------------------------ a che ossa sta attaccato ogni punto
def pesi_di(m, ossa, gruppi, P, quale, veri=None):
    """(ossa, pesi), quattro per punto. Un gruppo è il nome di un osso (tutto rigido su quello), due ossa e quanto conta la prima («head/neck/0.6»), o un nome che conosce il modulo (`m.pesi(gruppo, ossa, punti, veri)`).
    `P`: il punto a cui ognuno si tiene (una foglia, il piede della sua canna); `veri`: dove sta davvero."""
    J, W = np.zeros((len(P), 4), int), np.zeros((len(P), 4))
    for i, g in enumerate(gruppi):
        qui = quale == i
        if not qui.any():
            continue
        if g in ossa.nomi:
            J[qui, 0] = ossa.nomi.index(g); W[qui, 0] = 1
        elif '/' in g:
            a, b, w = g.split('/'); J[qui, 0], J[qui, 1] = ossa.nomi.index(a), ossa.nomi.index(b); W[qui, 0], W[qui, 1] = float(w), 1 - float(w)
        else:
            J[qui], W[qui] = m.pesi(g, ossa, P[qui], (P if veri is None else veri)[qui])
    return J, W


# ------------------------------------------------------------------ il file
def scrivi(dove, ossa, corpo, sciolti):
    """Un .glb con lo scheletro in metri, le azioni, una mesh sola legata alle ossa (`personaggio`) e le cose sciolte. `corpo`: punti, normali, colori, (materiale, parte), triangoli, (ossa, pesi), seconda UV
    (None: non c'è)."""
    buf = bytearray(); viste, acc, mesh, nodi = [], [], [], []
    def metti(x, tipo, comp, meta=None, limiti=False, norma=False):
        while len(buf) % 4:
            buf.append(0)
        x = np.ascontiguousarray(x); v = {'buffer': 0, 'byteOffset': len(buf), 'byteLength': x.nbytes}
        if meta:
            v['target'] = meta
        viste.append(v); buf.extend(x.tobytes()); a = {'bufferView': len(viste) - 1, 'componentType': comp, 'count': len(x), 'type': tipo}
        if limiti:
            a['min'], a['max'] = [float(q) for q in np.atleast_1d(x.min(0))], [float(q) for q in np.atleast_1d(x.max(0))]
        if norma:
            a['normalized'] = True
        acc.append(a); return len(acc) - 1
    def forma(P, N, C, U, T, O=None, S=None):
        assert len(P) < 65535, len(P)
        a = {'POSITION': metti(P.astype('<f4'), 'VEC3', 5126, 34962, True), 'NORMAL': metti(N.astype('<f4'), 'VEC3', 5126, 34962), 'COLOR_0': metti(np.round(C * 255).astype(np.uint8), 'VEC4', 5121, 34962, norma=True),
             'TEXCOORD_0': metti(U.astype('<f4'), 'VEC2', 5126, 34962)}
        if O is not None:
            a['JOINTS_0'] = metti(O[0].astype(np.uint8), 'VEC4', 5121, 34962); a['WEIGHTS_0'] = metti(O[1].astype(np.float32), 'VEC4', 5126, 34962)
        if S is not None:
            a['TEXCOORD_1'] = metti(S.astype('<f4'), 'VEC2', 5126, 34962)
        return [{'attributes': a, 'indices': metti(T.reshape(-1).astype('<u2'), 'SCALAR', 5123, 34963)}]
    n = len(ossa.nomi); nodi.append({'name': 'scheletro', 'children': [i + 1 for i in range(n) if ossa.padri[i] < 0]})
    for i, nome in enumerate(ossa.nomi):
        o = {'name': nome, 'translation': [float(v) for v in ossa.t[i]], 'rotation': [float(v) for v in ossa.r[i]]}; figli = [k + 1 for k in range(n) if ossa.padri[k] == i]
        nodi.append({**o, **({'children': figli} if figli else {})})
    im = metti(np.linalg.inv(ossa.riposo).transpose(0, 2, 1).astype('<f4').reshape(-1, 16), 'MAT4', 5126)
    mesh.append({'name': 'personaggio', 'primitives': forma(*corpo)}); nodi.append({'name': 'personaggio', 'mesh': 0, 'skin': 0}); nodi[0]['children'].append(len(nodi) - 1); radici = [0]
    for nome, z in sciolti.items():
        mesh.append({'name': nome, 'primitives': forma(*z)}); nodi.append({'name': nome, 'mesh': len(mesh) - 1}); radici.append(len(nodi) - 1)
    azioni = []; tempi = {}
    for an in ossa.g.j['animations']:
        if not an['name'].startswith(ossa.prefisso):
            continue
        canali, camp = [], []
        for c in an['channels']:
            sm = an['samplers'][c['sampler']]; via = c['target']['path']; i = ossa.sk.nodi.index(c['target']['node']); v = ossa.g.accessor(sm['output']).astype(float)
            if via == 'scale' or (via == 'translation' and np.abs(v * ossa.misura - ossa.t[i]).max() < 1e-4) or (via == 'rotation' and np.abs(np.abs((v * ossa.r[i]).sum(1)) - 1).max() < 1e-9 and False):
                continue
            if sm['input'] not in tempi:
                tempi[sm['input']] = metti(ossa.g.accessor(sm['input']).astype('<f4').reshape(-1), 'SCALAR', 5126, limiti=True)
            camp.append({'input': tempi[sm['input']], 'interpolation': sm.get('interpolation', 'LINEAR'), 'output': metti((v * (ossa.misura if via == 'translation' else 1.0)).astype('<f4'), 'VEC4' if via == 'rotation' else 'VEC3', 5126)})
            canali.append({'sampler': len(camp) - 1, 'target': {'node': i + 1, 'path': via}})
        azioni.append({'name': an['name'][len(ossa.prefisso):], 'channels': canali, 'samplers': camp})
    while len(buf) % 4:
        buf.append(0)
    j = {'asset': {'version': '2.0', 'generator': 'giganti.py'}, 'scene': 0, 'scenes': [{'nodes': radici}], 'nodes': nodi, 'meshes': mesh, 'animations': azioni,
         'skins': [{'name': 'scheletro', 'joints': [i + 1 for i in range(n)], 'inverseBindMatrices': im}], 'accessors': acc, 'bufferViews': viste, 'buffers': [{'byteLength': len(buf)}]}
    b = json.dumps(j, separators=(',', ':')).encode(); b += b' ' * (-len(b) % 4)
    with open(dove, 'wb') as fh:
        fh.write(struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(b) + 8 + len(buf))); fh.write(struct.pack('<II', len(b), 0x4E4F534A) + b); fh.write(struct.pack('<II', len(buf), 0x004E4942) + bytes(buf))


# ------------------------------------------------------------------ l'anteprima
def passi(dove, m):
    """Passo e corsa rifatti sulla pelle del gigante (tools/gesti/andature.py). Le ossa sono di una bestia coi piedi più piccoli: col passo suo, a ogni falcata le dita nuove aravano la terra."""
    import andature, bestie
    class Corpo(bestie.Quadrupede):
        def tronco(self, c):                                       # le ossa in più (le canne, i cuccioli) vanno col loro padre: le muove il client
            D, Q = super().tronco(c); sk = self.sk
            for nome in m.OSSA:
                k = sk.indice[nome]; p = sk.padri[k]; su = sk.nomi[p]; D[nome] = D[su]; Q[nome] = Q[su] + np.einsum('fab,b->fa', D[su], self.P[k] - self.P[p])
            return D, Q
    g = Glb(dove); sk = g.scheletro('scheletro'); corpo = Corpo(sk, 'fermo', bestie.SCARTO)
    for nome, (di, altro) in m.PASSI.items():
        a = {**andature.ANDATURE[di], **altro}; tempi, pose, _ = andature.ciclo(corpo, a, bestie.ZAMPE); g.metti(nome, sk, tempi, *pose); an = g.animazione(nome); tieni = []
        for c in an['channels']:                                   # come in `scrivi`: niente scale, niente spostamenti di chi sta dov'è a riposo, niente ossa in più
            k = sk.nodi.index(c['target']['node']); via = c['target']['path']
            if via != 'scale' and sk.nomi[k] not in m.OSSA and not (via == 'translation' and np.abs(pose[0][:, k] - sk.t0[k]).max() < 5e-5):
                tieni.append(c)
        an['samplers'] = [an['samplers'][c['sampler']] for c in tieni]; an['channels'] = [{**c, 'sampler': i} for i, c in enumerate(tieni)]
        e = andature.esamina(corpo, tempi, pose, a['va'], bestie.ZAMPE); print('  %-6s %d pose in %.2f s: affonda al più di %.1f cm, striscia al più di %.1f' % (nome, len(tempi), tempi[-1], 100 * max(x[0] for x in e.values()), 100 * max(x[1] for x in e.values())))
    g.scrivi(dove)


def foto(dove, m, corpo, viste, lato, largo, centro):
    P, N, C, U, T = corpo[:5]; t = np.array(m.TINTE); mat = np.round(U[:, 0]).astype(int); base = t[np.minimum(mat, len(t) - 2)]
    if hasattr(m, 'tinta'):
        base = m.tinta(P, N, U, base)
    base = base * (0.22 + 0.78 * C[:, 0:1]) * (0.35 + 0.65 * C[:, 3:4]) + 0.10 * C[:, 2:3] * V(1, 0.8, 0.6); luc = C[:, 1:2] * t[-1] * (0.35 + 0.65 * (1 - C[:, 0:1])); base = base * (1 - C[:, 1:2])
    if getattr(m, 'ARDE', None) is not None:
        luc = luc + (mat == m.ARDE)[:, None] * V(3.4, 1.9, 0.5) * (0.4 + 0.6 * C[:, 0:1])
    tavola([disegna(P, N, T, base, y, s, lato=lato, largo=largo, centro=centro, fondo=(66, 66, 78), lucore=luc) for y, s in viste], len(viste)).save(dove)


def main():
    a = argparse.ArgumentParser(); a.add_argument('chi'); a.add_argument('--foto', default=''); a.add_argument('--pezzi', default=''); a.add_argument('--svelto', action='store_true'); a.add_argument('--scrivi', action='store_true'); a.add_argument('--nome', default='')
    a.add_argument('--viste', default='20:4,-55:6,180:6'); a.add_argument('--largo', type=float, default=2.7); a.add_argument('--centro', default='0,1.50,0'); a.add_argument('--posa', default=''); a.add_argument('--fili', type=int, default=1)
    a.add_argument('--lato', default='620x820'); a = a.parse_args(); m = importlib.import_module('gigante_' + a.chi); ossa = Ossa(m.DA)
    for nome, (padre, dove) in m.OSSA.items():
        ossa.aggiungi(nome, padre, dove)
    chiesti = [n for n in m.PEZZI if not a.pezzi or any(n == q or n.startswith(q + '.') for q in a.pezzi.split(','))]; gusci, sciolti = [], {}; t0 = time.time()
    with ProcessPoolExecutor(max(1, a.fili)) as squadra:
        for nome, z, quanto, tanti in squadra.map(_lavoro, [(a.chi, n, a.svelto) for n in chiesti]):
            z = senza_briciole(z) if getattr(m, 'BRICIOLE', False) else z; osso = m.PEZZI[nome][0]; print('  %-16s %-14s %6d triangoli%s' % (nome, osso or '(sciolto)', len(z[4]), ', %.0f s%s' % (quanto, ' (da %d)' % tanti if tanti else '') if quanto else ''), flush=True)
            if osso is None:
                sciolti[nome] = z
            else:
                gusci.append(z[:5] + (pesi_di(m, ossa, (osso,) + tuple(m.PEZZI[nome][2] or ()), z[0], z[5]), np.zeros((len(z[0]), 2))))
    if hasattr(m, 'cose') and (not a.pezzi or 'cose' in a.pezzi.split(',')):               # quello che non passa dalla griglia (giganti_canne.py)
        z = m.cose().rete(); print('  %-16s %-14s %6d triangoli' % ('cose', '(una per una)', len(z[5]))); chi, i = np.unique(z[7].astype(str), return_inverse=True); gusci.append(z[:4] + (z[5], pesi_di(m, ossa, tuple(chi), z[6], i.reshape(-1), z[0]), z[4]))
    P, N, C, U, T, J, W, S = [], [], [], [], [], [], [], []; n = 0
    for z in gusci:
        P.append(z[0]); N.append(z[1]); C.append(z[2]); U.append(z[3]); T.append(z[4] + n); J.append(z[5][0]); W.append(z[5][1]); S.append(z[6]); n += len(z[0])
    if gusci:
        P, N, C, U, T, J, W, S = (np.concatenate(x) for x in (P, N, C, U, T, J, W, S)); corpo = (P, N, C, U, T, (J, W), S if hasattr(m, 'cose') else None); print('%s: %d punti, %d triangoli, %.0f s' % (a.chi, len(corpo[0]), len(corpo[4]), time.time() - t0))
    if a.foto:
        os.makedirs(a.foto, exist_ok=True); lato = tuple(int(v) for v in a.lato.split('x')); viste = [tuple(float(q) for q in w.split(':')) for w in a.viste.split(',')]; centro = tuple(float(q) for q in a.centro.split(','))
        if gusci:
            mostra = [corpo[:5]]
            for nome, z in sciolti.items():                       # le cose sciolte dove stanno a riposo
                if hasattr(m, 'MONTATI') and nome in m.MONTATI:
                    for M in m.MONTATI[nome]:
                        M = np.array(M, float); mostra.append((z[0] @ M[:3, :3].T + M[:3, 3], z[1] @ M[:3, :3].T / np.linalg.norm(M[:3, 0])) + tuple(z[2:]))
            c = mostra[0]
            if a.posa:
                azione, quando = a.posa.split(':'); mostra = [muovi(ossa, azione, float(quando), c[0], c[1], corpo[5]) + tuple(c[2:])]
            k = 0; tutti = [[], [], [], [], []]
            for z in mostra:
                for i in range(5):
                    tutti[i].append(z[i] + k if i == 4 else z[i])
                k += len(z[0])
            foto(os.path.join(a.foto, (a.nome or a.chi) + '.png'), m, tuple(np.concatenate(x) for x in tutti), viste, lato, a.largo, centro)
        else:
            for nome, z in sciolti.items():
                foto(os.path.join(a.foto, nome + '.png'), m, z, viste, lato, a.largo, centro)
    if not a.pezzi and (a.scrivi or not a.svelto):
        if hasattr(m, 'scrivi_dati'):
            m.scrivi_dati()
        dove = os.path.join(RADICE, m.FILE + '.glb'); scrivi(dove, ossa, corpo, {k: z[:5] for k, z in sciolti.items()})
        if hasattr(m, 'PASSI'):
            passi(dove, m)
        print('scritto', os.path.normpath(dove), '%.2f MB' % (os.path.getsize(dove) / 1e6))


if __name__ == '__main__':
    main()
