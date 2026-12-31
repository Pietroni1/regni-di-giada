"""Gli attrezzi dei giganti (giganti.py): la massa che cresce, i soldati fusi dentro, le colature di smalto, le fasce."""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI); sys.path.insert(0, os.path.join(QUI, '..', 'gesti'))
from cavi_forme import V, fondi, togli, capsula, catena, curva, ellissoide, scatola, anello, giro, rumore, liscio, specchia, consuma, ovale, fra, Coccio, ANCA, GINOCCHIO, CAVIGLIA, SPALLA, GOMITO, POLSO
import cavi_argilla as A

MARGINE = 0.012                                                   # quanta massa si porta via un soldato quando si stacca


# ------------------------------------------------------------------ gli stessi conti, più svelti (le formule dei soldati si chiamano milioni di volte)
_norma = np.linalg.norm


def _lunghezza(x, ord=None, axis=None, keepdims=False):
    if axis == 1 and ord is None and not keepdims and getattr(x, 'ndim', 0) == 2:
        return np.sqrt(np.einsum('ij,ij->i', x, x))
    return _norma(x, ord, axis, keepdims)


np.linalg.norm = _lunghezza


def rumore(p, f, seme=0):
    """Come quello di statue.py, a 32 bit: rumore liscio fra 0 e 1, sempre lo stesso per lo stesso seme."""
    q = p * f + seme * 17.31; i = np.floor(q); u = (q - i).astype(np.float32); u = u * u * (3 - 2 * u); i = i.astype(np.int64).astype(np.uint32)
    a = [i[:, k] * np.uint32(m) for k, m in enumerate((73856093, 19349663, 83492791))]; a = [(x, x + np.uint32(m)) for x, m in zip(a, (73856093, 19349663, 83492791))]; s = np.uint32((seme * 7919 + 13) & 0xFFFFFFFF); z = []
    for c in (0, 1):
        y = []
        for b in (0, 1):
            bc = a[1][b] ^ a[2][c] ^ s; x = []
            for w in (0, 1):
                n = a[0][w] ^ bc; n = (n ^ (n >> np.uint32(13))) * np.uint32(1274126177); x.append(((n ^ (n >> np.uint32(16))) & np.uint32(0xFFFF)).astype(np.float32))
            y.append(x[0] + u[:, 0] * (x[1] - x[0]))
        z.append(y[0] + u[:, 1] * (y[1] - y[0]))
    return (z[0] + u[:, 2] * (z[1] - z[0])) / 65535.0


A.rumore = rumore


class Massa:
    """Il gigante che cresce, valutato in un mucchio di punti: la distanza, il materiale, a quale figura fusa appartiene ogni punto, il vuoto acceso, la fuliggine.
    Materiali: 0 argilla, 1 stoffa, 2 lamelle, 3 capelli e cuoio, 4 bronzo, 5 smalto (o quello che dice la pelle del gigante), 6 mattone, 7 quello che arde; 8 è il vuoto."""
    def __init__(self, p):
        n = len(p); self.p = p; self.d = np.full(n, 9.0); self.m = np.zeros(n); self.par = np.zeros(n); self.v = None; self.nero = np.zeros(n); self.figure = {}
        self.sp = np.zeros(n); self.pesa = np.ones(n); self.liscia = None; self.brace = np.zeros(n, bool); self.cuore = None; self.caldo = np.zeros(n, bool); self.viva = np.zeros(n, bool)

    def piu(self, d, k=0.0, mat=0, par=0, pesa=None):
        su = d < self.d; self.m = np.where(su, mat, self.m); self.par = np.where(su, par, self.par); self.viva &= ~su
        if pesa is not None:
            self.pesa = np.where(su, pesa, self.pesa)
        self.d = fondi(self.d, d, k); return self

    def meno(self, d, k=0.0, mat=None, nero=None):
        su = -d > self.d
        if mat is not None:
            self.m = np.where(su, mat, self.m); self.par = np.where(su, 0, self.par)
        if nero is not None:
            self.nero = np.maximum(self.nero, nero * np.clip(1.0 - np.maximum(d, 0) / 0.02, 0, 1))
        self.d = togli(self.d, d, k); return self

    def scava(self, d):
        self.v = d if self.v is None else np.minimum(self.v, d); return self

    def qui(self, c, r, f, k=0.0, mat=0, par=0, pesa=None):
        """Una forma piccola (`f(punti)` dà la distanza), calcolata solo entro `r` da `c`: più in là basta sapere che è lontana."""
        q = np.linalg.norm(self.p - V(*c), axis=1); v = q < r; d = np.maximum(q - r, 0) + max(k, 0.004) * 1.3 + 0.002
        if not v.any():
            self.d = np.minimum(self.d, d); return self
        d[v] = f(self.p[v]); return self.piu(d, k, mat, par, pesa)

    def via(self, c, r, f, k=0.0, mat=None, nero=None):
        """Come `qui`, ma toglie."""
        q = np.linalg.norm(self.p - V(*c), axis=1); v = q < r; d = np.maximum(q - r, 0) + max(k, 0.004) * 1.3 + 0.002
        if v.any():
            d[v] = f(self.p[v])
        return self.meno(d, k, mat, nero)

    def giuntura(self, dove):
        """Dove il pezzo entra in quello vicino è brace: a riposo un filo di luce, quando si muove le giunture si aprono sul fuoco."""
        self.caldo |= dove; return self

    def dentro(self, d, mat=7, pesa=1.0):
        """Una cosa che sta in mezzo al vuoto acceso: si aggiunge quando il vuoto è già stato tolto."""
        self.cuore = (d, mat, pesa) if self.cuore is None else (np.minimum(self.cuore[0], d), mat, pesa); return self

    def soldato(self, s, k=0.02, nome=None, tinta=None, occhi=True):
        """Un soldato (vedi `Soldato`) fuso nella massa. Con `nome` è una figura che si stacca. `tinta`: tutto di quella materia. `occhi`: gli occhi restano aperti sul fuoco."""
        d, m, par, vuoto, pesa = s(self.p, max(k, 0.004) * 1.3 + 0.004); su = d < self.d
        if tinta is not None:
            m = np.full(len(m), float(tinta))
        self.m = np.where(su, m, self.m); self.par = np.where(su, par, self.par); self.pesa = np.where(su, pesa, self.pesa); self.viva |= su; self.d = fondi(self.d, d, k)
        if occhi:
            self.scava(vuoto)
        if nome:
            self.figure[nome] = np.minimum(self.figure[nome], d) if nome in self.figure else d
        return self

    def smalto(self, t, mat=5, da=0.0015):
        """Uno strato sopra quello che c'è già, grosso `t` metri (per ogni punto): segue le forme e le addolcisce, come lo smalto che cola."""
        t = np.maximum(t, 0.0); su = t > da; self.m = np.where(su, mat, self.m); self.par = np.where(su, 0, self.par); self.d = self.d - t; self.sp = self.sp + t; return self

    def figura(self, nome, d):
        """Quello che, con la massa che ha addosso, si stacca intero."""
        self.figure[nome] = np.minimum(self.figure[nome], d) if nome in self.figure else d; return self

    def chiudi(self):
        d = self.d
        if self.v is not None:
            self.nero = np.maximum(self.nero, np.clip(1.0 - np.abs(self.v) / 0.050, 0, 1)); self.brace = -self.v > d - 0.0008; d = togli(d, self.v, 0.003)
        if self.cuore is not None:
            c, mat, pesa = self.cuore; su = c < d; self.m = np.where(su, mat, self.m); self.par = np.where(su, 0, self.par); self.pesa = np.where(su, pesa, self.pesa); self.nero = np.where(su, 0, self.nero); self.brace &= ~su; d = np.minimum(d, c)
        self.brace |= self.caldo; self.liscia = self.d = d; return self

    def classe(self):
        """Di che cosa è fatto ogni punto, in un numero solo: il materiale (0…15), la parte (per 1, 2 e 3 la voce della tabella dei soldati; per l'argilla 1 = i volti e le mani), la figura che si stacca con quel punto (0 = nessuna)."""
        m = np.round(self.m).astype(int); par = np.where((m == 1) | (m == 2) | (m == 3), np.round(self.par).astype(int), (m == 0) & self.viva); z = np.where(self.brace, 8, m + 16 * par)
        if self.figure:
            c = np.stack([d - MARGINE - self.sp for d in self.figure.values()]); i = np.argmin(c, 0); z = z + 4096 * np.where(c[i, np.arange(len(i))] < 0, i + 1, 0)
        return z

    def conta(self):
        return np.where(self.brace, 0.35, self.pesa)

    def fumo(self):
        return np.where(self.brace, 0.0, np.clip(self.nero, 0, 1))


# ------------------------------------------------------------------ i soldati
class _Aperto(Coccio):
    """Le formule del soldato rendono il guscio già vuotato: qui servono anche il pieno e il vuoto da soli."""
    def fine(self, sbreccia=0.0, seme=0, grana=9.0, schegge=None):
        return self.d, {'m': self.m, 'vuoto': self.vuoto}                            # (le ondine dell'argilla, un millimetro, le fa la pelle)


A.Coccio = _Aperto


def testa_rotta(p, st):
    """Come quella di cavi_argilla: mezzo volto è caduto, e si vede il fuoco che c'è dentro."""
    d, e = A.testa_nodo(p, st); w = A._capo(p); x, y, z = w.T; s = 1.30
    guscio = np.minimum(ellissoide(w, (0, 0.022, -0.012), (0.083, 0.106, 0.099)), ellissoide(w, (0, -0.040, 0.028), (0.063, 0.076, 0.064)))
    piano = (0.62 * x + 0.52 * y + 0.60 * z - 0.052) - 0.030 * (rumore(w, 26.0, 131) - 0.5) - 0.012 * (rumore(w, 70.0, 132) - 0.5)
    via = np.maximum(np.maximum(-piano, y - 0.075), -x - 0.006) * s; dentro = np.maximum((guscio + 0.0125) * s, (y - 0.110) * s)
    return togli(d, via, 0.0015), {'m': e['m'], 'vuoto': np.minimum(e['vuoto'], dentro)}

def testa_elmo(p, st):
    """Lo stesso volto sotto un elmo a piastrine, che scende sulle orecchie e sulla nuca."""
    w = A._capo(p); q = specchia(w); x, y, z = w.T; sc = A.SCALA_T; v = A._volto(w, A.Pezzi()); s = _Aperto(p); s.d = v.d * sc; s.m = np.zeros(len(p))
    s.piu(sc * catena(q, *curva([(0.0030, -0.0490, 0.1110), (0.0200, -0.0515, 0.1070), (0.0380, -0.0620, 0.0950), (0.0520, -0.0560, 0.0840)], [0.0052, 0.0072, 0.0060, 0.0018]), 0.002), 0.002, 3)
    s.piu(sc * catena(w, *curva([(0, -0.090, 0.0890), (0, -0.108, 0.0910), (0, -0.126, 0.0850)], [0.0130, 0.0105, 0.0025]), 0.003), 0.004, 3)
    giu = 0.050 - 0.150 * liscio(0.055, 0.020, z) - 0.020 * liscio(0.0, -0.08, z); fila = (0.150 - y) / 0.036; f = fila - np.floor(fila); largo = 1.0 + 0.16 * liscio(0.03, -0.11, y)
    guscio = ellissoide(w * V(1, 1, 1) / np.stack([largo, np.ones(len(p)), largo], 1), (0, 0.022, -0.012), (0.106, 0.132, 0.116)) * 0.9 - 0.0065 * (0.1 + 0.9 * f); s.piu(sc * np.maximum(np.maximum(guscio, giu - y), -guscio - 0.020), 0.001, 2)
    s.piu(sc * np.maximum(np.maximum(guscio - 0.005, np.abs(y - 0.054) - 0.009), 0.0 - z), 0.002, 4); s.piu(sc * capsula(w, V(0, 0.148, -0.012), V(0.004, 0.186, -0.014), 0.018, 0.009), 0.006, 4)
    A._occhi_vuoti(s, w, lambda d: d * sc); return s.fine()


# parte del soldato: (formula, numero per le piastrine nello shader, angoli della scatola in cui sta, conto nella semplificazione)
PARTI_S = {'busto': (A.busto, 0, (-0.32, 1.43, -0.26), (0.32, 2.05, 0.24), 1.2), 'vita': (A.vita, 9, (-0.22, 1.33, -0.20), (0.22, 1.59, 0.17), 0.8), 'bacino': (A.bacino, 3, (-0.27, 0.99, -0.28), (0.27, 1.41, 0.24), 1.0),
           'coscia': (A.coscia, 2, (0.00, 0.68, -0.38), (0.38, 1.25, 0.30), 0.9), 'stinco': (A.stinco, 9, (0.03, 0.12, -0.24), (0.27, 0.83, 0.11), 1.0), 'piede': (A.piede, 9, (0.06, 0.0, -0.21), (0.25, 0.21, 0.21), 1.0),
           'braccio': (A.braccio, 1, (0.22, 1.70, -0.28), (0.60, 2.07, 0.12), 1.0), 'avambraccio': (A.avambraccio, 4, (0.56, 1.79, -0.20), (0.92, 2.00, 0.02), 1.2), 'collo': (A.collo, 9, (-0.10, 1.95, -0.13), (0.10, 2.13, 0.09), 0.8)}
SCATOLA_TESTA = (-0.17, 2.04, -0.18), (0.17, 2.47, 0.16)
PETTO, NUCA, FIANCO = V(0, 1.70, -0.03), V(0, 2.035, -0.035), V(0, 1.42, -0.03)


def _su_verso(da, a):
    """La rotazione più breve che porta il versore `da` su `a`."""
    da, a = V(*da) / np.linalg.norm(da), V(*a) / np.linalg.norm(a); v = np.cross(da, a); c = float(da @ a); s = np.linalg.norm(v)
    if s < 1e-9:
        if c > 0:
            return np.eye(3)
        v = np.cross(da, V(0.3, 0.5, 0.8)); v /= np.linalg.norm(v); return 2 * np.outer(v, v) - np.eye(3)
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]]); return np.eye(3) + K + K @ K * ((1 - c) / (s * s))


def mano(q, come='aperta', grosse=1.25):
    """La mano sinistra di base_uomo, semplificata: aperta, ad artiglio, stretta. Dita un poco più grosse del vero: si devono leggere da lontano."""
    d = ellissoide(q, (0.985, 1.888, -0.078), (0.088, 0.036 * grosse ** 0.5, 0.068)); d = fondi(d, capsula(q, V(0.89, 1.892, -0.084), V(0.95, 1.890, -0.080), 0.044, 0.042), 0.02)
    piega = {'aperta': (8, 14, 10), 'artiglio': (22, 48, 40), 'stretta': (62, 84, 60), 'tesa': (-6, 4, 3)}[come]
    for i, (z, l) in enumerate(((-0.128, 0.80), (-0.096, 0.95), (-0.062, 1.0), (-0.030, 0.93))):
        a, r = V(1.040, 1.892, z), 0.0185 * grosse; an = 0.0; apre = (z + 0.079) * (2.2 if come in ('aperta', 'tesa') else 0.8)
        for j, (g, lung) in enumerate(zip(piega, (0.052, 0.038, 0.032))):
            an += np.radians(g + 3 * (i - 1)); b = a + V(np.cos(an), -np.sin(an), apre) * lung * l; d = fondi(d, capsula(q, a, b, r * (1.0 - 0.10 * j), r * (0.92 - 0.12 * j)), 0.004); a = b
    chiuso = come == 'stretta'
    return fondi(d, catena(q, [(0.945, 1.880, -0.030), (0.990, 1.868, 0.018 if not chiuso else 0.006), (1.030, 1.856 if not chiuso else 1.846, 0.040 if not chiuso else -0.020)], [0.030, 0.024 * grosse, 0.017 * grosse], 0.006), 0.012)


def _scritto(x):
    return '(' + ','.join(_scritto(y) for y in x) + ')' if isinstance(x, (tuple, list)) else '%.6g' % x if isinstance(x, (float, np.floating)) else repr(x)


class Soldato:
    """Un soldato d'argilla in posa, piccolo quanto serve, dove serve. `dove`: il mezzo del petto; `guarda` e `su`: da che parte ha il petto e la testa; `volto`: (gira, abbassa, inclina) in
    gradi; `sin`, `des`: (verso del braccio, verso dell'avambraccio, mano) nello spazio del gigante, None = non c'è; `gambe`: ((verso coscia, verso stinco), (…)) o None. `n`: il numero della prima
    delle sue parti nella tabella che il client usa per disegnare le piastrine (SOLDATI nel modulo del gigante)."""
    def __init__(self, dove, guarda, su, scala=0.5, volto=(0, 0, 0), sin=None, des=None, gambe=None, testa='nodo', seme=0, bacino=True, collo=True, veste=0, solo=None, fuso=0.0, cola=0.0):
        z = V(*guarda) / np.linalg.norm(guarda); y = V(*su) - z * (V(*su) @ z); y /= np.linalg.norm(y); x = np.cross(y, z); R = np.stack([x, y, z], 1)
        self.scala, self.st, self.veste, self.n = scala, {'seme': seme, 'buco': False}, veste, 0; self.parti = []; dove = V(*dove); s = scala
        nel_mondo = lambda R_, perno_l, perno_g, q: perno_g + R_ @ ((q - perno_l) * s)
        def metti(nome, R_, perno_l, perno_g, lato=1, che=None):
            self.parti.append((nome, R_, V(*perno_l), V(*perno_g), lato, che))
        metti('busto', R, PETTO, dove); nuca = nel_mondo(R, PETTO, dove, NUCA); T = R @ giro(1, volto[0]) @ giro(0, volto[1]) @ giro(2, volto[2])
        if testa:
            metti('testa', T, NUCA, nuca, 1, testa)
        if collo:
            metti('collo', R @ giro(1, volto[0] / 2) @ giro(0, volto[1] / 2), NUCA, nuca)
        for lato, br in ((1, sin), (-1, des)):
            if br is None:
                continue
            sp = SPALLA * V(lato, 1, 1); go = GOMITO * V(lato, 1, 1); po = POLSO * V(lato, 1, 1); g_sp = nel_mondo(R, PETTO, dove, sp); Rb = _su_verso(R @ V(lato, 0, 0), br[0]) @ R; g_go = nel_mondo(Rb, sp, g_sp, go)
            Ra = _su_verso(Rb @ V(lato, 0, 0), br[1]) @ Rb; g_po = nel_mondo(Ra, go, g_go, po); metti('braccio', Rb, sp, g_sp, lato); metti('avambraccio', Ra, go, g_go, lato); metti('mano', Ra, po, g_po, lato, br[2] if len(br) > 2 else 'aperta')
        if bacino:
            metti('vita', R, PETTO, dove); metti('bacino', R, PETTO, dove)
        for lato, ga in ((1, gambe and gambe[0]), (-1, gambe and gambe[1])):
            if not ga:
                continue
            an = ANCA * V(lato, 1, 1); gi = GINOCCHIO * V(lato, 1, 1); ca = CAVIGLIA * V(lato, 1, 1); g_an = nel_mondo(R, PETTO, dove, an); Rc = _su_verso(R @ V(0, -1, 0), ga[0]) @ R; g_gi = nel_mondo(Rc, an, g_an, gi)
            Rs = _su_verso(Rc @ V(0, -1, 0), ga[1]) @ Rc; g_ca = nel_mondo(Rs, gi, g_gi, ca); metti('coscia', Rc, an, g_an, lato); metti('stinco', Rs, gi, g_gi, lato); metti('piede', Rs, ca, g_ca, lato)
        if solo:
            self.parti = [q for q in self.parti if q[0] in solo]
        self.fuso, self.cola, self.perno = fuso, cola, dove[1]
        self.chi = (tuple(float(v) for v in dove), tuple(guarda), tuple(su), scala, volto, sin, des, gambe, getattr(testa, '__name__', testa), seme, bacino, collo, veste, solo, fuso, cola)

    def __repr__(self):
        return 'Soldato%s' % (_scritto(self.chi + (self.n,)),)                    # sempre uguale per lo stesso soldato: serve al serbo dei pezzi (giganti._firma)

    def __call__(self, p, orlo=0.03):
        """(distanza, materiale, parte, vuoto della testa, conto) nei punti `p`. Oltre `orlo` metri da una parte basta sapere che è lontana. `fuso` (metri): le forme si addolciscono, come cera;
        `cola`: sotto il petto si allungano verso il basso."""
        if self.cola > 0:
            p = p.copy(); p[:, 1] = np.where(p[:, 1] < self.perno, self.perno + (p[:, 1] - self.perno) / (1 + self.cola), p[:, 1])
        if self.fuso <= 0:
            return self._qui(p, orlo)
        z = [self._qui(p + self.fuso * V(*k), orlo + self.fuso) for k in ((1, -1, -1), (-1, -1, 1), (-1, 1, -1), (1, 1, 1))]; meglio = np.argmin(np.stack([q[0] for q in z]), 0); i = np.arange(len(p))
        d = sum(q[0] for q in z) / 4; return (d,) + tuple(np.stack([q[j] for q in z])[meglio, i] for j in (1, 2)) + (np.max(np.stack([q[3] for q in z]), 0), z[0][4])

    def _qui(self, p, orlo):
        n = len(p); D = np.full(n, 9.0); M = np.zeros(n); U = np.zeros(n); vuoto = np.full(n, 9.0); W = np.ones(n); s = self.scala; a, b = p.min(0), p.max(0)
        for i, (nome, R, pl, pg, lato, che) in enumerate(self.parti):
            if nome == 'mano':
                f, mn, mx, pesa = (lambda q, st: (mano(q, che), {'m': 0.0, 'vuoto': None})), (0.85, 1.72, -0.20), (1.20, 1.96, 0.09), 2.6
            elif nome == 'testa':
                f = che if callable(che) else {'nodo': A.testa_nodo, 'rotta': testa_rotta, 'elmo': testa_elmo}[che]; (mn, mx), pesa = SCATOLA_TESTA, 3.4
            else:
                f, _, mn, mx, pesa = PARTI_S[nome]
            c = V((mn[0] + mx[0]) / 2 * lato, (mn[1] + mx[1]) / 2, (mn[2] + mx[2]) / 2); r = np.linalg.norm(V(*mx) - V(*mn)) / 2 * s; g = pg + R @ ((c - pl) * s)
            tutti = np.linalg.norm(np.maximum(np.maximum(a - g, g - b), 0)) - r
            if tutti > orlo + 0.06:                             # tutto il mucchio di punti è lontano
                D = np.minimum(D, tutti); continue
            w = p - g; lontano = np.sqrt((w * w).sum(1)) - r; d = np.maximum(lontano, 0); v = np.flatnonzero(lontano < orlo)
            if len(v):
                q = ((p[v] - pg) @ R) / s + pl; q[:, 0] *= lato; fuori = np.maximum(np.maximum(V(*mn) - q, q - V(*mx)), 0); fd = np.linalg.norm(fuori, axis=1) * s; dentro = fd < orlo
                d[v] = fd; w = v[dentro]
                if len(w):
                    dd, e = f(q[dentro], self.st); dd = dd * s; d[w] = dd; M_ = np.broadcast_to(np.asarray(e['m'], float), (len(w),)); meglio = dd < D[w]; k = w[meglio]; M[k] = M_[meglio]; U[k] = self.n + i; W[k] = pesa
                    if nome == 'testa' and e['vuoto'] is not None:                  # (il collo è pieno: il vuoto si ferma sotto alla bocca)
                        vuoto[w] = np.minimum(vuoto[w], np.maximum(e['vuoto'], A.CRANIO[1] - 0.115 - q[dentro, 1]) * s)
            D = fondi(D, d, 0.004)
        return D, M, U, vuoto, W

    def tabella(self):
        """Per lo shader, di ogni parte: le tre righe che portano un punto del gigante sulle misure del soldato (il lato già ribaltato), e poi che parte è (vedi `piastra` in cotto_comune), la sua veste, la taglia."""
        esce = []
        for nome, R, pl, pg, lato, _ in self.parti:
            B = (R / self.scala).T; o = pl - B @ pg; r = np.concatenate([B, o[:, None]], 1); r[0] *= lato; esce.append(np.vstack([r, [PARTI_S[nome][1] if nome in PARTI_S else 9, self.veste, self.scala, 0]]))
        return esce


def braccia(spalla, verso1, verso2, mani='aperta', scala=0.56, lato=1, guarda=None, **altro):
    """Un braccio solo che esce dalla massa: la spalla in `spalla`, poi i due versi."""
    v = V(*verso1) / np.linalg.norm(verso1); g = V(0, 0, 1) if guarda is None else V(*guarda); g = g - v * (g @ v)
    if np.linalg.norm(g) < 0.1:
        g = V(0, 1, 0) - v * v[1]
    g /= np.linalg.norm(g); su = np.cross(g, v * lato); x = np.cross(su, g); R = np.stack([x, su, g], 1); dove = V(*spalla) - R @ ((SPALLA * V(lato, 1, 1) - PETTO) * scala); br = (verso1, verso2, mani)
    return Soldato(tuple(dove), tuple(g), tuple(su), scala, testa=None, solo=('braccio', 'avambraccio', 'mano'), **({'sin': br} if lato > 0 else {'des': br}), **altro)


def volto(centro, guarda, su, scala=0.56, testa='nodo', **altro):
    """Una testa sola che affiora: `centro` è il mezzo del cranio."""
    z = V(*guarda) / np.linalg.norm(guarda); y = V(*su) - z * (V(*su) @ z); y /= np.linalg.norm(y); R = np.stack([np.cross(y, z), y, z], 1)
    return Soldato(tuple(V(*centro) - R @ ((A.CRANIO - PETTO) * scala)), guarda, su, scala, testa=testa, solo=('testa',), **altro)


def scudo(q):
    """Lo scudo dei soldati di una volta, a doppio arco (metri del soldato): il mezzo nell'origine, la faccia verso +z. Rende (distanza, materiale)."""
    x, y, z = q.T; w = np.interp(y, [-0.34, -0.33, -0.29, 0.00, 0.06, 0.11, 0.17, 0.24, 0.29, 0.335], [0.06, 0.150, 0.180, 0.185, 0.165, 0.128, 0.122, 0.142, 0.118, 0.020]); curva_ = z + 0.45 * x * x + 0.05 * y * y - 0.016 * np.exp(-(x / 0.022) ** 2)
    bordo = np.maximum((np.abs(x) - w) * 0.80, np.abs(y) - 0.335); d = np.maximum(bordo, np.abs(curva_) - 0.013); orlo = np.maximum(np.abs(bordo + 0.012) - 0.013, np.abs(curva_ - 0.004) - 0.020)
    borchia = np.linalg.norm(np.stack([x, y + 0.10, (curva_ - 0.012) * 1.3], 1), axis=1) - 0.050; m = np.where(np.minimum(orlo, borchia) < d, 4.0, 1.0); return fondi(np.minimum(d, borchia), orlo, 0.004), m


def sagoma(x, y, punti):
    """La distanza da un contorno chiuso disegnato nel piano (negativa dentro)."""
    v = np.array(punti, float); w = np.roll(v, 1, 0); d = np.full(len(x), 1e9); s = np.ones(len(x))
    for a, b in zip(v, w):
        e = b - a; px, py = x - a[0], y - a[1]; t = np.clip((px * e[0] + py * e[1]) / (e @ e), 0, 1); d = np.minimum(d, (px - e[0] * t) ** 2 + (py - e[1] * t) ** 2)
        c1, c2, c3 = y >= a[1], y < b[1], e[0] * py > e[1] * px; s = np.where((c1 & c2 & c3) | (~c1 & ~c2 & ~c3), -s, s)
    return s * np.sqrt(d)


# le lame, viste di piatto: l'origine in cima all'asta, la y lungo l'asta (metri di chi la porta: un'alabarda vera ha il ferro lungo mezzo metro)
PUNTA_L = ((-0.013, -0.01), (-0.015, 0.05), (-0.036, 0.11), (-0.030, 0.19), (0.0, 0.33), (0.030, 0.19), (0.036, 0.11), (0.015, 0.05), (0.013, -0.01))
BECCO_L = ((0.004, 0.066), (0.070, 0.074), (0.140, 0.062), (0.225, 0.016), (0.140, 0.020), (0.070, 0.020), (0.030, 0.006), (0.027, -0.085), (0.004, -0.115))
CODA_L = ((0.0, 0.060), (-0.085, 0.072), (-0.100, 0.052), (-0.092, 0.026), (0.0, 0.020))


def lama(q, che='alabarda', grossa=0.0095):
    """Il ferro di una lancia o di un'alabarda (quella col becco di traverso): il filo sottile, il mezzo grosso."""
    d = sagoma(q[:, 0], q[:, 1], PUNTA_L)
    if che == 'alabarda':
        d = np.minimum(d, np.minimum(sagoma(q[:, 0], q[:, 1], BECCO_L), sagoma(q[:, 0], q[:, 1], CODA_L)))
    return np.maximum(d, (np.abs(q[:, 2]) - np.minimum(0.0045 - 0.42 * d, grossa)) * 0.9)


# ------------------------------------------------------------------ quello che cola
def colate(u, y, giro_, alto, corte, lunghe, grosso, largo, seme=0, sfalsa=0.0, fitte=1.0, manto=None):
    """Lo spessore dello smalto che cola: `u` metri attorno (il giro intero è lungo `giro_`), `y` altezza. Da `alto` (ognuno un po' più giù, fino a `sfalsa`) scendono rivoli lunghi da `corte` a
    `lunghe` e larghi circa `largo`: nascono sottili, si allargano, serpeggiano, in fondo hanno la goccia. `fitte`: quanti ce ne sono davvero (0…1). `manto`: da quell'altezza in giù (un numero, o
    uno per punto) lo smalto copre tutto."""
    n = max(3, int(round(giro_ / largo))); passo = giro_ / n; dado = np.random.default_rng(1000 + seme); storto = dado.uniform(-0.30, 0.30, n); w = passo * dado.uniform(0.34, 0.74, n); nasce = alto - sfalsa * dado.random(n)
    lung = corte + (lunghe - corte) * dado.random(n) ** 1.4; gonfie = dado.uniform(0.8, 1.25, n) * (dado.random(n) < fitte); fase = dado.uniform(0, 6.28, n); i = np.floor(u / passo).astype(int); t = np.zeros(len(u))
    for k in (-1, 0, 1):
        j = (i + k) % n; giu = nasce[j] - y; largo_ = w[j] * (0.42 + 0.58 * liscio(0.0, 0.10, giu)); c = (i + k + 0.5 + storto[j]) * passo + 0.22 * w[j] * np.sin(y * 19.0 + fase[j]) + 0.10 * w[j] * np.sin(y * 47.0 + fase[j] * 2)
        x = np.abs(u - c) / largo_; resta = lung[j] - giu; qui = np.sqrt(np.clip(1 - x * x, 0, 1)); testa = np.exp(-((resta - w[j] * 0.3) / (w[j] * 1.1)) ** 2)
        asta = qui * (0.60 + 0.60 * testa) * liscio(-0.004, 0.030, giu); fondo = np.sqrt(np.clip(1 - x * x - (np.minimum(resta, 0) / (w[j] * 1.05)) ** 2, 0, 1)) * 1.08; t = np.maximum(t, np.where(resta > 0, asta, fondo) * gonfie[j])
    if manto is not None:
        t = np.maximum(t, 0.62 * liscio(manto + 0.012, manto - 0.016, y))
    return grosso * t


def goccia(p, da, lunga, r=0.016):
    """Lo smalto rimasto appeso sotto a una sporgenza: un filo che finisce in una goccia."""
    a = V(*da); b = a - V(0, lunga, 0); return fondi(capsula(p, a + V(0, 0.01, 0), b, r * 1.25, r * 0.55), ellissoide(p, tuple(b + V(0, 0.004, 0)), (r * 1.0, r * 1.45, r * 1.0)), r * 0.7)


def cerchio_di_bronzo(p, centro, asse, rx, rz, alto=0.028, grosso=0.012, strappo=None, chiodi=14, arriccia=0.10, avanti=(0, 0, 1)):
    """Una fascia del forno: gira attorno ad `asse` con raggi `rx` (di fianco) e `rz` (davanti e dietro). `strappo`: (da, a) in giri (0 = davanti, 0.25 = a sinistra): lì manca, e i due capi si
    arricciano in fuori. Rende la distanza."""
    y = V(*asse) / np.linalg.norm(asse); z = V(*avanti) - y * (V(*avanti) @ y); z /= np.linalg.norm(z); x = np.cross(y, z); q = (p - V(*centro)) @ np.stack([x, y, z], 1); a = np.arctan2(q[:, 0] / rx, q[:, 2] / rz) / (2 * np.pi) % 1.0
    r = np.hypot(q[:, 0], q[:, 2]); R = 1.0 / np.sqrt((np.sin(np.arctan2(q[:, 0], q[:, 2])) / rx) ** 2 + (np.cos(np.arctan2(q[:, 0], q[:, 2])) / rz) ** 2); su = q[:, 1]; giro_ = np.pi * (rx + rz)
    if strappo is not None:
        s0, s1 = strappo; mezzo = (s1 - s0) / 2; v = np.abs((a - (s0 + s1) / 2 + 0.5) % 1.0 - 0.5); capo = (v - mezzo) * giro_                        # metri dal capo strappato
        R = R + arriccia * np.exp(-np.maximum(capo, 0) / 0.055); su = su - 0.030 * np.exp(-np.maximum(capo, 0) / 0.06) * np.sign((a - (s0 + s1) / 2 + 0.5) % 1.0 - 0.5); dente = 0.012 * np.sin(su * 260.0) + 0.010 * np.sin(su * 610.0 + 1.0)
    d = np.maximum(np.abs(r - R) - grosso, np.abs(su) - alto); d = np.minimum(d, np.maximum(np.abs(r - R) - grosso * 1.55, np.abs(np.abs(su) - alto + 0.005) - 0.006))
    w = (a * chiodi) % 1.0 - 0.5; borchia = np.sqrt((w / chiodi * giro_) ** 2 + su ** 2 + (r - R - grosso) ** 2) - 0.012; d = np.minimum(d, borchia)
    return d if strappo is None else np.maximum(d, dente - capo)
