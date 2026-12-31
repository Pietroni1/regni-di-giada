"""Gli oggetti delle sale della Cripta: i letti di pietra, le urne, lo scrigno che è un occhio chiuso, il Braciere del Ritorno e l'unico letto vuoto, il cancello, il ponte sull'abisso, la strada
chiusa dalla cera, i doni di chi veniva a svegliare qualcuno. Lo chiama `sale_cripta.py`, di cui usa gli attrezzi (`Scena`, `coltre`…): un pezzo di qui si scolpisce come gli altri
(`sale_cripta.py --solo letto_a --foto CARTELLA`). Le cose piccole si fanno al tornio e a mano (`tornito`, `uovo`, `cassa`…): nette, e con pochi triangoli."""
import numpy as np

import dormienti as D
from sale_attrezzi import CARNE, CERA, LUCE, METALLO, PIETRA, STOFFA, VESTE, V, Forma, borchia, cuoci, curva, dito, fondi, giro, liscio, pelle, piastre, posa, rumore, solchi, spigola, sposta, taglia, tornito, tubo, unite, uovo
from sale_cripta import BLOCCO, FONDO, HB, UNO, W, Lumi, Occhio, Scena, _ciocca, _goccia, _moneta, _muro_pulito, _semina, _senza_collo, _tinta, _viso, coltre, tinte_lumi

QUI = (0.0, 0.0, 0.0)


# ------------------------------------------------------------------ attrezzi
def ruvida(seme, quanto=0.022, fitta=2.4):
    """La pietra che non è mai dritta."""
    return lambda p: quanto * (rumore(p * fitta, 1.0, seme) - 0.5) + quanto * 0.35 * (rumore(p * fitta * 3.1, 1.0, seme + 1) - 0.5)


def cassa(c, mezzo, m, gira=None, smusso=0.02, piega=0.92, spigolo=0.55):
    """Una scatola con gli spigoli smussati (44 triangoli): `c` il centro, `mezzo` le mezze misure."""
    a = V(*mezzo); s = min(smusso, a.min() * 0.7); P, N, F, dove = [], [], [], {}
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                u = V(sx, sy, sz)
                for k in range(3):
                    q = u * (a - s); q[k] = u[k] * a[k]; n = np.zeros(3); n[k] = u[k]; dove[sx, sy, sz, k] = len(P); P.append(q); N.append(n + 0.16 * u)
    def giro_giusto(ids, fuori):
        q = [P[i] for i in ids]; e = np.cross(q[1] - q[0], q[2] - q[0]); ids = ids if e @ fuori > 0 else ids[::-1]; F.extend((ids[0], ids[i], ids[i + 1]) for i in range(1, len(ids) - 1))
    for k in range(3):
        i, j = [x for x in range(3) if x != k]
        for sk in (-1, 1):
            ids = []
            for si, sj in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                u = [0, 0, 0]; u[k], u[i], u[j] = sk, si, sj; ids.append(dove[(*u, k)])
            f = np.zeros(3); f[k] = sk; giro_giusto(ids, f)
        for si in (-1, 1):                                                                # gli smussi, lungo k, fra la faccia i e la faccia j
            for sj in (-1, 1):
                ids = []
                for sk, asse in ((-1, i), (1, i), (1, j), (-1, j)):
                    u = [0, 0, 0]; u[k], u[i], u[j] = sk, si, sj; ids.append(dove[(*u, asse)])
                f = np.zeros(3); f[i], f[j] = si, sj; giro_giusto(ids, f)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                giro_giusto([dove[sx, sy, sz, k] for k in range(3)], V(sx, sy, sz))
    P, N = np.array(P), np.array(N); N /= np.linalg.norm(N, axis=1)[:, None]; g = np.eye(3) if gira is None else gira; n = len(P)
    return [P @ g.T + V(*c), N @ g.T, np.full(n, m), np.array(F, np.int64), np.full(n, float(piega)), np.full(n, float(spigolo))]


def lumino(dove, r=0.055, m=CERA, lati=8, fiamme=None):
    """Un lumicino nella sua ciotola. `fiamme`: l'elenco delle fiammelle a cui aggiungere la sua."""
    x, y, z = dove
    if fiamme is not None:
        fiamme.append((x, y + r * 0.95, z, r * 0.62))
    return [tornito(dove, [(0.0, r * 0.62), (0.0, r * 0.70), (r * 0.45, r * 1.02), (r * 0.78, r * 1.12), (r * 0.84, r * 1.04), (r * 0.62, r * 0.80), (r * 0.60, 0.0)], m, lati), uovo((x, y + r * 0.82, z), (r * 0.36, r * 0.42, r * 0.36), LUCE, lati=6, fette=4)]


def ciotola(dove, r, m=METALLO, lati=12, alta=0.55):
    """Una scodella vuota."""
    return tornito(dove, [(0.0, r * 0.42), (r * 0.06, r * 0.46), (r * 0.10, r * 0.40), (r * 0.26, r * 0.76), (r * alta, r), (r * (alta + 0.03), r * 0.96), (r * 0.30, r * 0.70), (r * 0.20, 0.0)], m, lati)


def lama(dove, lunga, larga, m=METALLO, gira=None, sottile=0.30):
    """Un ferro di lancia: una foglia a quattro facce, con lo spigolo in mezzo."""
    q = spigola(tornito(QUI, [(0.0, larga * 0.30), (lunga * 0.10, larga * 0.42), (lunga * 0.36, larga), (lunga * 0.62, larga * 0.72), (lunga, 0.0)], m, 4, fondo=sottile), 20); return sposta(q, (UNO if gira is None else gira, V(*dove), 1.0))


def nastro(punti, largo, m=STOFFA, verso=(0, 1, 0), grosso=0.006):
    """Una striscia piatta di stoffa, con lo spessore: `verso` da che parte guarda."""
    p = np.array(curva(punti, [1] * len(punti), 3)[0]); t = np.gradient(p, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; n = V(*verso) - t * (t @ V(*verso))[:, None]; n /= np.maximum(np.linalg.norm(n, axis=1), 1e-6)[:, None]; b = np.cross(t, n)
    P, N, F = [], [], []
    for q, n_, b_ in zip(p, n, b):
        P += [q + b_ * largo + n_ * grosso, q - b_ * largo + n_ * grosso, q - b_ * largo - n_ * grosso, q + b_ * largo - n_ * grosso]; N += [n_ + 0.4 * b_, n_ - 0.4 * b_, -n_ - 0.4 * b_, -n_ + 0.4 * b_]
    for i in range(len(p) - 1):
        for j in range(4):
            a, c = i * 4 + j, i * 4 + (j + 1) % 4; F += [(a, c, c + 4), (a, c + 4, a + 4)]
    P, N, F = np.array(P), np.array(N), np.array(F, np.int64); N /= np.linalg.norm(N, axis=1)[:, None]; e = (np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]) * N[F].mean(1)).sum(1) < 0; F[e] = F[e][:, ::-1]; k = len(P); return [P, N, np.full(k, m), F, np.full(k, 0.9), np.full(k, 0.45)]


def tappeto(P, m, verso=(0, 1, 0), piega=0.88, spigolo=0.35):
    """Una pelle tesa su una griglia di punti (righe, colonne, 3): netta dove le righe seguono un orlo. `verso` da che parte guarda."""
    P = np.asarray(P, float); a, b = P.shape[:2]; P = P.reshape(-1, 3); i, j = np.meshgrid(np.arange(a - 1), np.arange(b - 1), indexing="ij"); q = (i * b + j).ravel(); F = np.concatenate([np.stack([q, q + 1, q + b + 1], 1), np.stack([q, q + b + 1, q + b], 1)])
    e = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); buone = np.linalg.norm(e, axis=1) > 1e-9; F, e = F[buone], e[buone]
    if (e @ V(*verso)).sum() < 0:
        F, e = F[:, ::-1], -e
    N = np.zeros_like(P)
    for k in range(3):
        np.add.at(N, F[:, k], e)
    n = len(P); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; N[np.linalg.norm(N, axis=1) < 0.5] = V(*verso); pieno = lambda w: np.broadcast_to(np.asarray(w, float).reshape(-1), (n,)).copy() if np.size(w) in (1, n) else np.full(n, float(np.mean(w)))
    return [P, N, np.full(n, m), F, pieno(piega), pieno(spigolo)]


def colatina(x, y, z, lungo, r, verso=(0, 0, 1)):
    """Una goccia di cera rappresa che scende da un orlo, sottile, e finisce tonda."""
    v = V(*verso) * r; q = V(x, y, z); return tubo([tuple(q - v * 0.6 + V(0, r * 0.6, 0)), tuple(q + v * 0.5 - V(0, lungo * 0.22, 0)), tuple(q + v * 0.5 - V(0, lungo * 0.72, 0)), tuple(q + v * 0.5 - V(0, lungo, 0)), tuple(q + v * 0.5 - V(0, lungo + r * 1.3, 0))], [r * 2.0, r * 1.05, r * 0.62, r * 1.10, r * 0.25], CERA, 6, 2)


def finita(q, *altro, fiamme=(), **come):
    """`Scena.fatta`, con in più le fiammelle dei lumi fatti a mano."""
    c, l = q.fatta(*altro, **come); l.fiammelle = list(l.fiammelle) + [tuple(float(k) for k in f) for f in fiamme]; return c, l


# ------------------------------------------------------------------ il gatto: dorme anche lui
def _gatto(g):
    """Acciambellato, largo mezzo metro: il dorso tondo, la testa posata sulle zampe con le orecchie dritte, gli occhi chiusi, la coda che gira fin sotto il naso."""
    a = np.radians(np.linspace(-168, 78, 9))
    g.cat([(0.128 * np.sin(k) - 0.012, 0.085 + 0.012 * np.sin(j * 0.8), 0.122 * np.cos(k) - 0.012) for j, k in enumerate(a)], [0.068, 0.100, 0.114, 0.116, 0.112, 0.104, 0.098, 0.090, 0.070], 0, CARNE, dentro=0.02)
    g.ell((-0.02, 0.050, -0.01), (0.12, 0.055, 0.12), 0.04, CARNE)
    # la testa: tonda, le guance larghe, il muso corto
    c = V(0.092, 0.096, 0.198); R = giro(1, 8) @ giro(0, 14) @ giro(2, 9); q = lambda *v: tuple(c + R @ V(*v))
    g.ell(tuple(c), (0.074, 0.060, 0.064), 0.010, CARNE, gira=R)
    for sx in (-1, 1):
        g.ell(q(sx * 0.034, -0.014, 0.034), (0.034, 0.028, 0.030), 0.014, CARNE, gira=R)
        g.cat([q(sx * 0.044, 0.030, -0.006), q(sx * 0.058, 0.066, -0.010), q(sx * 0.064, 0.092, -0.008)], [0.026, 0.017, 0.005], 0.010, CARNE)
        g.cap(q(sx * 0.050, 0.050, 0.020), q(sx * 0.060, 0.076, 0.012), 0.013, 0.004, 0.004, CARNE, togli=True)                       # l'incavo dell'orecchio
        g.cat([q(sx * 0.012, 0.008, 0.066), q(sx * 0.028, 0.001, 0.066), q(sx * 0.044, 0.007, 0.054)], [0.0035, 0.0045, 0.003], 0.003, CARNE, togli=True)      # gli occhi: due archi chiusi
    g.ell(q(0, -0.012, 0.058), (0.020, 0.015, 0.018), 0.010, CARNE, gira=R); g.ell(q(0, -0.004, 0.076), (0.007, 0.005, 0.006), 0.002, CARNE)
    # le zampe davanti, e la coda che gira attorno
    g.cap((0.165, 0.030, 0.160), (0.050, 0.024, 0.262), 0.032, 0.024, 0.012, CARNE)
    g.cur([(-0.150, 0.040, -0.085), (-0.205, 0.034, 0.030), (-0.160, 0.030, 0.155), (-0.065, 0.028, 0.232), (0.050, 0.030, 0.292)], [0.036, 0.034, 0.031, 0.027, 0.014], 0.006, CARNE)


def gatto_fatto(triangoli=1000):
    muso = lambda p: 1.0 + 7.0 * np.exp(-((np.linalg.norm(p - V(0.100, 0.090, 0.245), axis=1)) / 0.050) ** 2)
    return pelle(_gatto, (-0.27, -0.03, -0.27), (0.29, 0.25, 0.34), 0.0085, triangoli, luce=(0.010, 0.025, 0.06), intera=40, peso=muso)


# ------------------------------------------------------------------ ovest: i letti di pietra
def _letto(s, seme):
    """Uno zoccolo, la cassa coi suoi occhietti scavati (tre davanti, due dietro), la lastra consumata. Lungo 2,7, alto uno."""
    r = ruvida(seme, 0.034); s.sca((0, 0.05, 0), (1.40, 0.11, 0.71), 0.04, 0, PIETRA, onda=r); s.sca((0, 0.50, 0), (1.21, 0.42, 0.51), 0.05, 0.035, PIETRA, onda=r); s.sca((0, 0.815, 0), (1.27, 0.035, 0.56), 0.02, 0.010, PIETRA, onda=r); s.sca((0, 0.930, 0), (1.35, 0.080, 0.62), 0.035, 0.010, PIETRA, onda=r)
    for lato, xs in ((1, (-0.76, 0.0, 0.76)), (-1, (-0.42, 0.42))):
        for x in xs:                                                                      # occhietti a mandorla
            s.meno(lambda p, x=x, lato=lato: np.maximum(np.maximum(np.abs(p[:, 0] - x) - 0.255 * np.sqrt(np.clip(1 - ((p[:, 1] - 0.40) / 0.265) ** 2, 0.0, 1)) ** 1.35, np.abs(p[:, 1] - 0.40) - 0.27), 0.27 - lato * p[:, 2]) * 0.8, (x, 0.40, lato * 0.46), 0.40, 0.02)


def _lumini_letto():
    fiamme, q = [], []
    for x, z in ((-0.76, 0.40), (0.0, 0.40), (0.76, 0.40), (-0.42, -0.40), (0.42, -0.40)):
        q += lumino((x, 0.165, z), 0.062, CERA, 8, fiamme)
    return q, fiamme


def letto_a():
    """Un letto di pietra: nei fianchi, dentro occhietti scavati, un lumicino per ogni notte. Sulle gambe di chi dorme si è acciambellato un gatto bianco, e dorme anche lui. Una radice è uscita da
    terra e ha preso il letto in braccio."""
    t = lambda s, punti, raggi: s.cur(punti, raggi, 0.035, METALLO, n=4, onda=lambda p: 0.008 * np.cos(p[:, 0] * 31 + p[:, 1] * 19) + 0.005 * np.cos(p[:, 1] * 43 - p[:, 2] * 17))
    def fa(s):
        _letto(s, 3)
        t(s, [(1.40, -0.06, 0.74), (1.36, 0.40, 0.70), (1.20, 0.92, 0.68), (1.10, 1.10, 0.30), (1.16, 1.06, -0.25), (1.24, 0.80, -0.66), (1.38, 0.30, -0.74), (1.40, -0.06, -0.78)], [0.115, 0.088, 0.074, 0.062, 0.058, 0.064, 0.076, 0.10])
        t(s, [(0.92, -0.05, -0.80), (0.86, 0.50, -0.62), (0.70, 0.98, -0.60), (0.36, 1.06, -0.46), (0.10, 1.05, -0.50), (-0.10, 0.84, -0.66)], [0.085, 0.062, 0.050, 0.040, 0.032, 0.018])
        t(s, [(1.30, 0.62, 0.66), (0.92, 0.70, 0.62), (0.56, 0.52, 0.62), (0.34, 0.22, 0.72), (0.30, -0.04, 0.78)], [0.050, 0.042, 0.036, 0.034, 0.046])
        for j, (x, z, h, r) in enumerate(((-1.14, -0.36, 0.26, 0.062), (-0.96, -0.46, 0.16, 0.052), (-1.20, -0.16, 0.11, 0.046))):
            s.ell((x, 1.01, z), (r * 2.2, 0.030, r * 2.0), 0.04, CERA); D.candela(s, (x, 1.005, z), h, r, seme=j * 2.3 + 1, k=0.02)
        for x, z, l in ((-1.16, -0.60, 0.42), (-0.92, -0.61, 0.24), (-1.33, -0.30, 0.30)):
            s.cat([(x, 1.02, z * 0.94), (x * 1.01, 0.96, z * 1.06), (x * 1.012, 1.0 - l * 0.6, z * 1.07), (x * 1.012, 1.0 - l, z * 1.07)], [0.050, 0.036, 0.026, 0.036], 0.03, CERA)
    q = Scena(fa); q.dorme((-0.06, 1.010, 0.285), 1.30, "vecchio", 41, china=3, lume="tonda", raggio=3.6, triangoli=1000, figura=D.sdraiata, sfera=((0.0, 0.0, 0.05), 1.10), cade=0.25, telo=(-0.22, 0.58), ginocchia=0.07)
    q.pronti.append((gatto_fatto(1000), (giro(1, 25), V(0.70, 1.205, 0.255), 0.92), _gatto)); lumi, fiamme = _lumini_letto(); q.sciolti += lumi
    q.lumi += [(x, 0.27, z, 1.25, 0.04) for x, z in ((-0.76, 0.42), (0.0, 0.42), (0.76, 0.42), (-0.42, -0.42), (0.42, -0.42))]
    return finita(q, (-1.56, -0.05, -0.96), (1.56, 1.78, 0.96), 0.022, 6600, lambda c, n: c[:, 1] > 0.004, passo_luce=0.04, fiamme=fiamme)


def letto_b():
    """Lo stesso letto, un altro sonno: chi dorme ha fatto posto a un bimbo, sotto la stessa coperta. Il lume l'ha appeso alla radice che gli è cresciuta sopra la testa."""
    t = lambda s, punti, raggi: s.cur(punti, raggi, 0.035, METALLO, n=4, onda=lambda p: 0.008 * np.cos(p[:, 0] * 31 + p[:, 1] * 19) + 0.005 * np.cos(p[:, 1] * 43 - p[:, 2] * 17))
    def fa(s):
        _letto(s, 8)
        t(s, [(-1.40, -0.06, -0.62), (-1.42, 0.50, -0.58), (-1.36, 1.10, -0.44), (-1.32, 1.66, -0.20), (-1.06, 2.02, 0.04), (-0.66, 2.10, 0.20), (-0.34, 1.98, 0.28)], [0.135, 0.108, 0.090, 0.074, 0.058, 0.042, 0.022])
        t(s, [(-1.36, 1.35, -0.34), (-1.46, 1.70, -0.10), (-1.36, 1.98, 0.22), (-1.14, 2.06, 0.40)], [0.050, 0.038, 0.028, 0.014]); t(s, [(-1.06, 2.00, 0.03), (-0.88, 2.20, -0.12), (-0.62, 2.30, -0.18)], [0.036, 0.026, 0.012])
        t(s, [(-1.40, 0.12, -0.60), (-1.20, 0.55, -0.66), (-0.84, 0.90, -0.68), (-0.40, 1.03, -0.52), (0.10, 1.04, -0.50), (0.42, 0.82, -0.66)], [0.090, 0.064, 0.052, 0.044, 0.034, 0.018])
        t(s, [(1.36, -0.05, -0.50), (1.34, 0.52, -0.40), (1.32, 0.96, -0.16), (1.22, 1.06, 0.16), (1.30, 0.80, 0.62), (1.38, 0.24, 0.72), (1.44, -0.05, 0.78)], [0.095, 0.070, 0.056, 0.048, 0.054, 0.066, 0.09])
        s.cap((-0.66, 1.76, 0.21), (-0.66, 2.08, 0.20), 0.013, 0.013, 0.004, METALLO)
        for j, (x, z, h, r) in enumerate(((1.02, -0.40, 0.22, 0.060), (0.82, -0.44, 0.12, 0.050))):
            s.ell((x, 1.01, z), (r * 2.2, 0.030, r * 2.0), 0.04, CERA); D.candela(s, (x, 1.005, z), h, r, seme=j * 2.3 + 4, k=0.02)
    q = Scena(fa); q.dorme((-0.04, 1.010, -0.02), 1.32, "quieta", 47, lume="", china=8, triangoli=1000, figura=D.sdraiata, sfera=((0.0, 0.0, 0.05), 1.10), ginocchia=0.05)
    q.dorme((-0.36, 1.010, 0.425), 0.80, "bimbo", 53, lume="", china=2, triangoli=700, figura=D.sdraiata, sfera=((0.0, 0.0, 0.05), 1.10), cade=0.42, telo=(-0.40, 0.86), ginocchia=0.10)
    m = (UNO, V(-0.66, 1.46, 0.21), 1.25); q.mani.append(("sola", m)); q.lumi.append((-0.66, 1.58, 0.21, 3.6, 0.10)); lumi, fiamme = _lumini_letto(); q.sciolti += lumi
    q.lumi += [(x, 0.27, z, 1.25, 0.04) for x, z in ((-0.76, 0.42), (0.0, 0.42), (0.76, 0.42), (-0.42, -0.42), (0.42, -0.42))]
    return finita(q, (-1.60, -0.05, -0.96), (1.60, 2.40, 0.96), 0.022, 7000, lambda c, n: c[:, 1] > 0.004, passo_luce=0.04, fiamme=fiamme)


# ------------------------------------------------------------------ est: le urne grandi come una persona, lanterne anche loro
URNA = [(0.00, 0.400), (0.07, 0.430), (0.11, 0.395), (0.16, 0.355), (0.32, 0.372), (0.60, 0.462), (0.90, 0.600), (1.18, 0.738), (1.42, 0.832), (1.60, 0.866), (1.76, 0.836), (1.89, 0.732), (1.975, 0.560), (2.010, 0.430), (2.030, 0.355), (2.130, 0.335), (2.190, 0.390), (2.230, 0.430), (2.250, 0.420), (2.235, 0.360), (2.120, 0.270), (2.060, 0.0)]


def _raggio_urna(y):
    return np.interp(y, [q[0] for q in URNA[:18]], [q[1] for q in URNA[:18]])


def _palpebrina(yc, a, largo, r=0.012):
    """Una palpebra chiusa traforata nella lacca dell'urna: la fessura da cui passa la luce, l'orlo d'oro, le ciglia."""
    u = np.linspace(-1, 1, 11); cala = 0.105 * (1 - u ** 2); spessa = 0.052 * np.clip(1 - u ** 4, 0, 1) ** 0.6 + 0.002; P, N, F = [], [], []
    def su(uu, y, fuori=0.0):
        R = _raggio_urna(y) + fuori; b = a + uu * largo / R; return V(R * np.sin(b), y, R * np.cos(b)), V(np.sin(b), 0.1, np.cos(b))
    for k, (w, c, sp) in enumerate(zip(u, cala, spessa)):
        for y in (yc - c + sp * 0.5, yc - c - sp * 0.5):
            p, n = su(w, y, 0.006); P.append(p); N.append(n / np.linalg.norm(n))
        if k:
            i = 2 * k; F += [(i - 2, i - 1, i + 1), (i - 2, i + 1, i)]
    P, N, F = np.array(P), np.array(N), np.array(F, np.int64); e = (np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]) * N[F].mean(1)).sum(1) < 0; F[e] = F[e][:, ::-1]; n = len(P); q = [[P, N, np.full(n, LUCE), F, np.ones(n), np.full(n, 0.5)]]
    q.append(tubo([tuple(su(w * 1.06, yc - c * 1.02 + sp * 0.5 + 0.010, 0.006)[0]) for w, c, sp in zip(u, cala, spessa)], [r * (0.55 + 0.65 * (1 - w * w)) for w in u], METALLO, 5, 1))
    for w in (-0.72, -0.36, 0.0, 0.36, 0.72):
        y0 = yc - 0.105 * (1 - w * w) - 0.030; q.append(tubo([tuple(su(w, y0, 0.006)[0]), tuple(su(w * 1.10, y0 - 0.050, 0.016)[0]), tuple(su(w * 1.22, y0 - 0.088, 0.010)[0])], [r * 0.75, r * 0.60, r * 0.15], METALLO, 4, 1))
    return q


def urna():
    """Alta come chi la guarda, stretta al piede e larga alle spalle: di lacca, traforata a palpebre chiuse da cui esce la luce di chi ci riposa dentro. Il bimbo che doveva badarci dorme ai suoi piedi."""
    def fa(s):
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.62 - 0.07 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 5 + 1.0) - 0.05 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 3), np.abs(p[:, 1]) - 0.050) * 0.8, (0, 0, 0), 0.85, 0, CERA)
    q = Scena(fa); q.dorme((0.0, 0.02, 0.715), 0.60, "bimbo", 71, china=20, piega=-14, gira=6, lume="tonda", raggio=2.2, triangoli=620, figura=D.seduta, sfera=((0, 0.60, 0.05), 1.06), fondo=0.70, largo=0.94); fiamme = []
    vaso = tornito(QUI, URNA, PIETRA, 30); q.ombre.append(lambda s: s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - _raggio_urna(p[:, 1]), np.abs(p[:, 1] - 1.12) - 1.12) * 0.7, (0, 1.12, 0), 1.45, 0, PIETRA)); q.sciolti.append(vaso)
    for y, g in ((0.165, 0.017), (0.98, 0.013), (1.885, 0.018), (2.015, 0.015), (2.236, 0.017)):
        R = _raggio_urna(y); q.sciolti.append(tornito((0, y, 0), [(-g, R - 0.004), (-g * 0.6, R + g * 0.8), (g * 0.6, R + g * 0.8), (g, R - 0.004)], METALLO, 30))
    for file, (y0, alti, n, giu) in enumerate(((0.19, 0.30, 16, 1), (1.885, 0.24, 18, -1))):      # i petali: in su dal piede, in giù dalla spalla
        for i in range(n):
            a = (i + 0.5 * file) * 2 * np.pi / n; mezzo = np.pi / n * 0.92; P = []; L = []
            for v, largo in ((0.0, 0.80), (0.45, 1.0), (0.82, 0.62), (1.0, 0.0)):
                y = y0 + giu * alti * v; R = _raggio_urna(y) + 0.010 + 0.016 * np.sin(np.pi * v ** 0.7)
                for w in ((-1, 0, 1) if largo else (0,)):
                    b = a + w * largo * mezzo; k = R + (0.012 if w == 0 else -0.006); P.append(V(k * np.sin(b), y, k * np.cos(b)))
            f = [(0, 1, 4), (0, 4, 3), (1, 2, 5), (1, 5, 4), (3, 4, 7), (3, 7, 6), (4, 5, 8), (4, 8, 7), (6, 7, 9), (7, 8, 9)]; P = np.array(P); N = P * V(1, 0, 1); N /= np.linalg.norm(N, axis=1)[:, None]; F = np.array(f, np.int64); e = (np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]) * N[F].mean(1)).sum(1) < 0; F[e] = F[e][:, ::-1]
            q.sciolti.append(spigola([P, N, np.full(10, METALLO if file else PIETRA), F, np.full(10, 0.85), np.full(10, 0.62)], 24))
    for j, (y, n) in enumerate(((1.66, 6), (1.36, 6))):
        for i in range(n):
            q.sciolti += _palpebrina(y, (i + 0.5 * j) * 2 * np.pi / n, 0.255)
    for a, d, r, h, k in ((62, 0.88, 0.115, 0.23, 0), (100, 0.84, 0.090, 0.27, 1), (-66, 0.86, 0.105, 0.21, 3), (-112, 0.82, 0.095, 0.20, 2), (172, 0.84, 0.110, 0.22, 0), (-150, 0.88, 0.080, 0.24, 1)):
        q.sciolti += D.lanternina((d * np.sin(np.radians(a)), 0.03, d * np.cos(np.radians(a))), r, h, k, 10)
    q.lumi += [(0.86, 0.30, 0.38, 1.5, 0.08), (-0.80, 0.28, 0.02, 1.5, 0.08), (0.02, 0.30, -0.90, 1.6, 0.08), (0.0, 2.62, 0.0, 2.4, 0.18)]
    return finita(q, (-1.10, -0.04, -1.10), (1.10, 0.90, 1.12), 0.0125, 3000, lambda c, n: c[:, 1] > 0.004, luce=(0.012, 0.04, 0.10), passo_luce=0.04, mani=500)


# ------------------------------------------------------------------ lo scrigno: un occhio chiuso, che si apre piano
SCRIGNO_A = 1.00                                          # mezza larghezza, da un angolo all'altro
CARDINE = V(0.0, 1.00, -0.56)                             # dove gira il coperchio (la stessa misura sta in sale_cripta.gd)
_fondo_s = lambda x: 0.62 * np.sqrt(np.clip(1 - (np.abs(x) / SCRIGNO_A) ** 2.3, 0.0, 1))       # mezza profondità
_labbro_s = lambda x: 1.00 - 0.17 * np.clip(1 - (x / SCRIGNO_A) ** 2, 0, 1)                    # dove le palpebre si toccano, davanti


def scrigno():
    """La palpebra di sotto, di lacca, col margine d'oro: una cassa a forma d'occhio, piena fino all'orlo. In mezzo alle monete, dove starebbe la pupilla, una perla che fa luce. Attorno, quello che
    hanno lasciato quelli che venivano a svegliare qualcuno."""
    dentro = lambda s, k=0.0: s.piu(lambda p: np.maximum(np.maximum(np.abs(p[:, 2]) - _fondo_s(p[:, 0]) * 0.86, np.abs(p[:, 0]) - 0.86), np.abs(p[:, 1] - 0.62) - 0.12 - k - 0.17 * np.exp(-(np.hypot(p[:, 0], p[:, 2] * 1.3) / 0.42) ** 2)) * 0.8 + 0.020 * (rumore(p * 14.0, 1.0, 3) - 0.5), (0, 0.62, 0), 1.1, 0.0, METALLO)
    def fa(s):
        r = ruvida(5, 0.026); s.piu(lambda p: np.maximum(np.maximum((np.sqrt((p[:, 0] / 1.52) ** 2 + (p[:, 2] / 1.14) ** 2) - 1) * 1.14, np.abs(p[:, 1] - 0.0) - 0.15) - r(p), -0.2 - p[:, 1]), (0, 0.0, 0), 1.65, 0, PIETRA)
        def corpo(p):
            x, y, z = p.T; k = np.interp(y, [0.12, 0.24, 0.50, 0.80, 1.00], [0.62, 0.80, 0.97, 1.0, 0.985]); d = np.abs(z) - _fondo_s(x / np.maximum(k, 0.5) * 0.97) * k; su = np.where(z > -0.1, _labbro_s(x), 1.0); return np.maximum(np.maximum(d * 0.62, np.abs(x) - SCRIGNO_A * 0.985 * k), np.maximum(y - su, 0.10 - y))
        s.piu(corpo, (0, 0.55, 0), 1.35, 0.03, VESTE); s.meno(lambda p: np.maximum(np.maximum(np.abs(p[:, 2]) - _fondo_s(p[:, 0]) * 0.90, np.abs(p[:, 0]) - 0.89), 0.40 - p[:, 1]), (0, 0.8, 0), 1.2, 0.01); dentro(s)
        for x, z, l, w in ((-1.16, 0.30, 0.34, 0.24), (1.12, 0.42, 0.40, 0.26), (0.30, 0.92, 0.36, 0.16), (-0.52, 0.88, 0.30, 0.15)):                        # la cera sulla pedana
            s.ell((x, 0.15, z), (l, 0.040, w), 0.05, CERA, onda=lambda p: 0.012 * np.cos(p[:, 0] * 13 + p[:, 2] * 17))
        for j, (x, z, h, r) in enumerate(((-1.22, 0.24, 0.34, 0.068), (-1.02, 0.42, 0.20, 0.058), (-1.34, 0.44, 0.14, 0.050), (1.16, 0.32, 0.28, 0.066), (1.32, 0.52, 0.17, 0.054), (0.98, 0.56, 0.13, 0.050))):
            D.candela(s, (x, 0.15, z), h, r, seme=j * 1.9 + 2, k=0.02)
    q = Scena(fa); g = np.random.RandomState(12); xx = np.sin(np.linspace(-1, 1, 29) * np.pi / 2) * SCRIGNO_A
    for lato in (1, -1):                                                                  # il margine: un cordone d'oro davanti, uno dietro
        q.sciolti.append(tubo([(x * 0.992, float(_labbro_s(x)) if lato > 0 else 1.0, lato * float(_fondo_s(x)) * 0.985) for x in xx], [0.030 + 0.012 * (1 - abs(x)) for x in xx], METALLO, 7, 1))
        for y, k, r in ((0.40, 0.905, 0.016), (0.20, 0.765, 0.022)):
            q.sciolti.append(tubo([(x * k, y - 0.035 * (1 - (x / SCRIGNO_A) ** 2), lato * float(_fondo_s(x)) * k * 1.035) for x in xx], [r * 1.25] * 29, METALLO, 5, 1))
    for x in (-0.70, -0.42, -0.14, 0.14, 0.42, 0.70):                                     # le borchie sulla lacca
        k = 0.975; q.sciolti.append(borchia((x, 0.575 - 0.05 * (1 - x * x), float(_fondo_s(x / k)) * k), (x * 0.7, -0.1, 1), 0.034, METALLO, 0.8, 9))
    for sx in (-1, 1):                                                                    # le maniglie, agli angoli
        q.sciolti.append(tubo([(sx * (0.97 + 0.10 * np.sin(k)), 0.62 + 0.11 * np.cos(k), 0.0) for k in np.linspace(0, 2 * np.pi, 13)], [0.017] * 13, METALLO, 5, 1))
    q.sciolti.append(uovo((0, 0.985, 0.02), (0.150, 0.150, 0.150), LUCE, lati=16, fette=10))
    corona = lambda tutto: _semina(tutto, [(x, 1.4, z) for x, z in zip(g.uniform(-0.72, 0.72, 64), g.uniform(-0.40, 0.40, 64)) if abs(z) < _fondo_s(x) * 0.78 and np.hypot(x, z) > 0.19], (0, -1, 0), 0.078, 1)
    terra = lambda tutto: _semina(tutto, [(1.42 * np.sin(a) * k, 0.8, 1.06 * np.cos(a) * k) for a, k in zip(g.uniform(-1.9, 1.9, 46), g.uniform(0.66, 0.96, 46))], (0, -1, 0), 0.080, 2)
    q.tardi += [corona, terra]; q.lumi += [(0, 1.32, 0.10, 1.4, 0.10), (-1.20, 0.62, 0.32, 2.0, 0.05), (1.18, 0.56, 0.42, 2.0, 0.05)]
    return q.fatta((-1.58, -0.10, -1.20), (1.58, 1.10, 1.20), 0.021, 5600, lambda c, n: c[:, 1] > -0.045, luce=(0.02, 0.05, 0.14), passo_luce=0.035)


def palpebra():
    """Il coperchio dello scrigno: la palpebra di sopra, d'oro, con le sue pieghe e le ciglia. Zero è il cardine (CARDINE): chiusa cade sulla palpebra di sotto."""
    def guscio(p, giu=0.0):
        x, y, z = (p + CARDINE).T; k = np.clip(1 - (np.abs(x) / 1.02) ** 2.3, 0.0, 1); alto = 1.00 + 0.40 * np.sqrt(k) * np.sqrt(np.clip(1 - (z / np.maximum(0.655 * np.sqrt(k), 0.03)) ** 2, 0.0, 1)); return x, y, z, k, alto
    def fa(s):
        def palpe(p):
            x, y, z = (p + CARDINE).T; w = np.stack([x / 1.03, (y - 0.93) / 0.50, z / 0.675], 1); l = np.linalg.norm(w, axis=1); gr = np.linalg.norm(w / V(1.03, 0.50, 0.675), axis=1); d = l * (l - 1) / np.maximum(gr, 1e-6)
            giu = np.where(z > -0.12, _labbro_s(x) + 0.012, 1.005); fronte = (y - giu) / 0.40; piega = sum(q * np.exp(-((fronte - c + 0.05 * np.sin(x * 3 + c * 9)) / l_) ** 2) for q, c, l_ in ((0.026, 0.42, 0.055), (0.014, 0.62, 0.045), (0.010, 0.78, 0.04))) * liscio(-0.05, 0.25, z) * liscio(0.98, 0.70, np.abs(x))
            return np.maximum(np.maximum(d + piega, -(d + 0.052)), giu - y) * 0.85
        s.piu(palpe, tuple(V(0, 1.15, 0) - CARDINE), 1.25, 0, METALLO)
    q = Scena(fa); xx = np.linspace(-1, 1, 25) * 0.985; bordo = lambda x: V(x, float(_labbro_s(x)) + 0.020, float(_fondo_s(x)) * 1.045 + 0.010) - CARDINE
    q.sciolti.append(tubo([tuple(bordo(x)) for x in xx], [0.020 + 0.020 * (1 - abs(x) ** 3) for x in xx], METALLO, 7, 1, 0.8))
    for i in range(15):                                                                   # le ciglia: ferri di lancia che si piegano in su
        x = -0.84 + 0.12 * i; u = x / 0.9; b = bordo(x); f = V(0.62 * u, 0, 1 - 0.45 * abs(u)); f /= np.linalg.norm(f); l = 0.215 - 0.055 * u * u; q.sciolti.append(tubo([tuple(b), tuple(b + f * l * 0.42 - V(0, l * 0.42, 0)), tuple(b + f * l * 0.80 - V(0, l * 0.62, 0)), tuple(b + f * l * 1.12 - V(0, l * 0.60, 0))], [0.021, 0.018, 0.012, 0.002], METALLO, 5, 2))
    q.lumi += [tuple(V(-1.20, 0.75, 0.62) - CARDINE) + (2.6, 0.08), tuple(V(1.18, 0.72, 0.70) - CARDINE) + (2.6, 0.08)]
    return q.fatta(tuple(V(-1.10, 0.78, -0.72) - CARDINE), tuple(V(1.10, 1.50, 0.76) - CARDINE), 0.0185, 3000, None, luce=(0.015, 0.04, 0.10), passo_luce=0.035)


# ------------------------------------------------------------------ quello che la gente ha lasciato
def _cappello(dove, r=0.27, gira=None, m=STOFFA):
    """Un cappello di paglia a cono, coi suoi giri."""
    q = [tornito(QUI, [(0.0, r * 0.97), (0.012, r), (0.030, r * 0.93), (0.075, r * 0.68), (0.078, r * 0.665), (0.125, r * 0.40), (0.128, r * 0.385), (0.170, r * 0.13), (0.182, 0.0)], m, 18), nastro([(r * 0.62, 0.070, 0), (r * 0.72, 0.030, r * 0.30), (r * 0.60, 0.004, r * 0.66)], 0.014, VESTE, (0.4, 1, 0.3), 0.004)]
    return [sposta(k, (UNO if gira is None else gira, V(*dove), 1.0)) for k in q]


def _sandalo(dove, yaw, m=METALLO):
    """Uno zoccolo di legno, coi due tacchi e il cordone."""
    g = giro(1, yaw); o = V(*dove); q = [cassa((0, 0.050, 0), (0.046, 0.011, 0.115), m, smusso=0.008), cassa((0, 0.020, 0.050), (0.042, 0.020, 0.014), m, smusso=0.004), cassa((0, 0.020, -0.050), (0.042, 0.020, 0.014), m, smusso=0.004)]
    q += [tubo([(sx * 0.044, 0.060, -0.018), (sx * 0.034, 0.088, 0.028), (0.0, 0.064, 0.072)], [0.0085, 0.0095, 0.0075], VESTE, 5, 2) for sx in (-1, 1)]; return [sposta(k, (g, o, 1.0)) for k in q]


def _vasetto(dove, r, h, m=CARNE, lati=14):
    x, y, z = dove; return [tornito(dove, [(0.0, r * 0.55), (h * 0.02, r * 0.60), (h * 0.18, r * 0.82), (h * 0.46, r), (h * 0.70, r * 0.86), (h * 0.84, r * 0.52), (h * 0.90, r * 0.46), (h * 0.95, r * 0.58), (h * 0.97, r * 0.56), (h * 0.92, r * 0.36), (h * 0.85, 0.0)], m, lati)]


def _scatola(dove, mezzo, piani, yaw, m=VESTE):
    """Una scatola laccata a più piani, col filo d'oro fra l'uno e l'altro: la cena di chi non si è svegliato. `mezzo` le mezze misure di un piano."""
    a, b, c = mezzo; q = []
    for k in range(piani):
        y = 2 * b * k; q += [cassa((0, y + b, 0), (a, b * 0.96, c), m, smusso=0.012), cassa((0, y + b * 1.95, 0), (a * 1.022, b * 0.075, c * 1.022), METALLO, smusso=0.003)]
    y = 2 * b * piani; q += [cassa((0, y + 0.018, 0), (a * 1.03, 0.020, c * 1.03), m, smusso=0.012), tubo([(-a * 1.04, y * 0.5, c * 0.30), (-a * 1.04, y + 0.030, c * 0.30), (0, y + 0.050, c * 0.30), (a * 1.04, y + 0.030, c * 0.30), (a * 1.04, y * 0.5, c * 0.30)], [0.007] * 5, METALLO, 5, 1), uovo((0, y + 0.056, c * 0.30), (0.024, 0.017, 0.020), METALLO, lati=7, fette=4)]
    return [sposta(k, (giro(1, yaw), V(*dove), 1.0)) for k in q]


def _fagotto(dove, r, h, yaw, m=STOFFA):
    """Un involto di stoffa annodato in cima, con le due orecchie del nodo: `r` mezzo largo, `h` mezzo alto."""
    q = [cassa((0, h, 0), (r, h, r * 0.86), m, smusso=r * 0.42)]
    for sx in (-1, 1):
        q += [tubo([(sx * r * 0.80, h * 1.45, sz * r * 0.62), (sx * r * 0.36, h * 2.02, sz * r * 0.24), (0, h * 2.10, 0)], [0.030, 0.034, 0.024], m, 6, 2) for sz in (-1, 1)]
        q.append(tubo([(0, h * 2.10, 0), (sx * r * 0.36, h * 2.62, 0.015), (sx * r * 0.80, h * 2.74, 0.030), (sx * r * 1.08, h * 2.50, 0.035)], [0.018, 0.036, 0.032, 0.005], m, 6, 2)); q[-1][0][:, 2] = q[-1][0][:, 2] * 0.55 + 0.008
    q.append(uovo((0, h * 2.12, 0), (0.036, 0.030, 0.032), m, lati=8, fette=5)); return [sposta(k, (giro(1, yaw), V(*dove), 1.0)) for k in q]


def _rotolo(dove, lungo, r, yaw, m=CARNE):
    """Una lettera arrotolata, col nastro."""
    g = giro(1, yaw) @ giro(2, 90); q = [tornito((0, -lungo / 2, 0), [(0.0, r * 0.55), (0.0, r), (lungo, r), (lungo, r * 0.55)], m, 9), tornito((0, -0.012, 0), [(0.0, r * 0.98), (0.002, r * 1.14), (0.022, r * 1.14), (0.024, r * 0.98)], VESTE, 9)]; return [sposta(k, (g, V(*dove) + V(0, r, 0), 1.0)) for k in q]


def _sfilza(dove, n, r, yaw):
    """Una sfilza di monete infilate in uno spago, distesa."""
    g = giro(1, yaw); return [_moneta(V(*dove) + g @ V((k - n / 2) * r * 0.42, r * 0.62 + 0.012 * np.sin(k * 1.7), 0.02 * np.sin(k * 0.9)), g @ V(0.86, 0.50, 0.06 * np.sin(k)), r, k * 0.3) for k in range(n)]


def _doni(cose, cera, ceri, seme, lumi):
    """Un mucchio di doni: `cose` le pelli fatte a mano, `cera` = [(x, z, mezza larghezza, mezza profondità)…] le chiazze che le hanno incollate a terra, `ceri` = [(x, z, altezza, raggio)…]."""
    def fa(s):
        for x, z, a, b in cera:
            s.ell((x, 0.0, z), (a, 0.042, b), 0.05, CERA, onda=lambda p: 0.014 * np.cos(p[:, 0] * 15 + seme) * np.cos(p[:, 2] * 13))
        for j, (x, z, h, r) in enumerate(ceri):
            D.candela(s, (x, 0.02, z), h, r, seme=seme + j * 1.7, k=0.02)
    q = Scena(fa); q.sciolti += cose; q.lumi += lumi; return q


def doni_a():
    """Un cappello di paglia, un cesto di cachi, gli zoccoli messi in fila: qualcuno è entrato a chiamare, e non è più uscito."""
    cose = _cappello((-0.24, 0.10, -0.06), 0.30, giro(2, 9) @ giro(0, 24)) + _sandalo((0.12, 0.012, 0.24), 6) + _sandalo((0.24, 0.012, 0.23), -5) + [ciotola((0.30, 0.02, -0.08), 0.165, VESTE, 14)]
    for x, y, z, r in ((0.245, 0.125, -0.115, 0.066), (0.365, 0.122, -0.105, 0.062), (0.310, 0.126, -0.005, 0.064), (0.305, 0.215, -0.075, 0.062)):      # i cachi, con la loro foglia
        cose += [uovo((x, y, z), (r, r * 0.84, r), METALLO, lati=10, fette=6), tornito((x, y + r * 0.72, z), [(0.0, r * 0.52), (0.008, r * 0.50), (0.012, r * 0.12), (0.034, r * 0.10), (0.034, 0.0)], PIETRA, 6)]
    cose += _rotolo((-0.02, 0.02, 0.10), 0.26, 0.026, 28); q = _doni(cose, [(0.0, 0.05, 0.40, 0.24), (0.42, 0.10, 0.18, 0.14)], [(0.50, 0.12, 0.20, 0.050), (0.42, 0.24, 0.10, 0.042), (-0.46, 0.22, 0.13, 0.046)], 3, [(0.50, 0.31, 0.12, 1.7, 0.04), (-0.46, 0.24, 0.22, 1.4, 0.04)])
    return q.fatta((-0.66, -0.03, -0.42), (0.68, 0.34, 0.44), 0.0125, 900, lambda c, n: c[:, 1] > 0.003, luce=(0.012, 0.035, 0.09), passo_luce=0.028)


def doni_b():
    """La scatola laccata a tre piani con la cena, e un fagotto ancora annodato; le sfilze di monete, le lettere arrotolate, un vaso con un ramo secco."""
    cose = _scatola((-0.26, 0.02, -0.12), (0.165, 0.066, 0.140), 3, 14) + _fagotto((0.03, 0.02, -0.08), 0.135, 0.095, -24) + _vasetto((0.30, 0.02, -0.12), 0.115, 0.34) + _sfilza((0.05, 0.02, 0.24), 13, 0.056, 12) + _sfilza((-0.30, 0.02, 0.24), 9, 0.056, -24)
    cose += _rotolo((0.27, 0.02, 0.12), 0.27, 0.027, -18) + _rotolo((0.30, 0.02, 0.185), 0.24, 0.024, -10) + _rotolo((0.285, 0.068, 0.150), 0.25, 0.025, -22)
    ramo = [(0.30, 0.30, -0.12), (0.33, 0.52, -0.10), (0.28, 0.72, -0.13), (0.36, 0.95, -0.08)]; cose.append(tubo(ramo, [0.012, 0.010, 0.008, 0.003], PIETRA, 5, 3, 0.8))
    for k, (a, l) in enumerate(((V(0.32, 0.50, -0.10), (0.15, 0.12, 0.04)), (V(0.295, 0.66, -0.12), (-0.13, 0.14, 0.03)), (V(0.31, 0.80, -0.11), (0.12, 0.10, -0.05)), (V(0.30, 0.42, -0.11), (-0.10, 0.11, -0.05)))):
        b = a + V(*l); cose.append(tubo([tuple(a), tuple((a + b) / 2 + V(0, 0.015, 0)), tuple(b)], [0.007, 0.005, 0.002], PIETRA, 4, 2, 0.8))
        for w, r in ((b, 0.026), ((a + b) / 2 + V(0.01, 0.030, 0.0), 0.021)):                # i fiori: di cera
            cose.append(uovo(tuple(w), (r, r * 0.8, r), CERA, lati=6, fette=3))
    q = _doni(cose, [(0.0, 0.08, 0.42, 0.24), (0.34, -0.10, 0.20, 0.16)], [(0.52, 0.02, 0.24, 0.052), (0.47, 0.16, 0.12, 0.044), (-0.50, 0.12, 0.15, 0.047)], 7, [(0.52, 0.35, 0.02, 1.8, 0.04), (-0.50, 0.26, 0.12, 1.4, 0.04)])
    return q.fatta((-0.66, -0.03, -0.42), (0.70, 0.34, 0.44), 0.0125, 900, lambda c, n: c[:, 1] > 0.003, luce=(0.012, 0.035, 0.09), passo_luce=0.028)


def doni_c():
    """Le cose di un bimbo: il cavallino con le ruote, il tamburo, la girandola. E il gatto, che è rimasto."""
    cose = []; g = giro(1, 24); o = V(-0.26, 0.02, 0.04); c = lambda q: cose.append(sposta(q, (g, o, 1.0)))
    c(cassa((0, 0.055, 0), (0.150, 0.014, 0.060), METALLO, smusso=0.008))
    for sx in (-1, 1):
        for sz in (-1, 1):
            c(sposta(spigola(tornito(QUI, [(-0.012, 0.0), (-0.012, 0.042), (0.012, 0.042), (0.012, 0.014), (0.020, 0.012), (0.020, 0.0)], VESTE, 14), 35), (giro(0, 90 * sz), V(sx * 0.105, 0.042, sz * 0.070), 1.0)))
        for sz in (-1, 1):
            c(tubo([(sx * 0.078, 0.200, sz * 0.026), (sx * 0.092, 0.130, sz * 0.032), (sx * 0.088, 0.066, sz * 0.032)], [0.024, 0.015, 0.018], VESTE, 6, 1))
    c(uovo((0, 0.215, 0), (0.120, 0.056, 0.052), VESTE, lati=9, fette=7)); c(tubo([(0.080, 0.225, 0), (0.125, 0.300, 0), (0.150, 0.365, 0)], [0.044, 0.034, 0.030], VESTE, 8, 2)); c(uovo((0.178, 0.355, 0), (0.058, 0.030, 0.026), VESTE, giro(2, -34), 8, 6))
    c(tubo([(0.095, 0.300, 0), (0.118, 0.365, 0), (0.148, 0.402, 0)], [0.012, 0.016, 0.008], METALLO, 5, 2)); c(tubo([(-0.110, 0.235, 0), (-0.160, 0.215, 0), (-0.172, 0.140, 0)], [0.014, 0.018, 0.004], METALLO, 5, 2)); c(cassa((-0.005, 0.262, 0), (0.044, 0.012, 0.050), METALLO, smusso=0.008))
    t = (giro(0, 62) @ giro(1, 10), V(0.10, 0.125, -0.16), 1.0); cose += [sposta(k, t) for k in (tornito(QUI, [(-0.065, 0.0), (-0.065, 0.118), (0.065, 0.118), (0.065, 0.0)], CARNE, 16), tornito(QUI, [(-0.054, 0.117), (-0.050, 0.132), (0.050, 0.132), (0.054, 0.117)], VESTE, 16))]
    b = V(0.44, 0.02, -0.20); cose.append(tubo([tuple(b), tuple(b + V(0.02, 0.62, 0.03))], [0.009, 0.007], METALLO, 5, 1, 0.9)); m = b + V(0.02, 0.60, 0.045)      # la girandola di carta
    for k in range(6):
        R = giro(2, 60 * k + 12); P = [m, m + R @ V(0.022, 0.150, 0.012), m + R @ V(0.095, 0.120, 0.045), m + R @ V(0.060, 0.030, 0.030)]; P = np.array([tuple(q) for q in P]); n = np.cross(P[1] - P[0], P[2] - P[0]); n /= np.linalg.norm(n); n = n if n[2] > 0 else -n
        F = np.array([(0, 1, 2), (0, 2, 3)], np.int64); e = (np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]) @ n) < 0; F[e] = F[e][:, ::-1]; F2 = F[:, ::-1] + 4; cose.append([np.concatenate([P, P - n * 0.002]), np.concatenate([np.tile(n, (4, 1)), np.tile(-n, (4, 1))]), np.full(8, STOFFA if k % 2 else CARNE), np.concatenate([F, F2]), np.full(8, 0.95), np.full(8, 0.5)])
    cose.append(borchia(tuple(m + V(0, 0, 0.01)), (0, 0, 1), 0.020, METALLO, 0.9, 7)); q = _doni(cose, [(-0.10, 0.08, 0.40, 0.22), (0.36, 0.06, 0.22, 0.18)], [(-0.56, 0.02, 0.18, 0.050), (-0.52, 0.18, 0.09, 0.042)], 11, [(-0.56, 0.29, 0.02, 1.8, 0.04), (0.10, 0.60, 0.50, 1.6, 0.10)])
    q.pronti.append((gatto_fatto(900), (giro(1, -30), V(0.32, 0.03, 0.12), 0.86), _gatto)); return q.fatta((-0.70, -0.03, -0.42), (0.66, 0.30, 0.44), 0.0125, 800, lambda c, n: c[:, 1] > 0.003, luce=(0.012, 0.035, 0.09), passo_luce=0.028)


# ------------------------------------------------------------------ il Braciere del Ritorno, e l'unico letto vuoto
def tripode():
    """Tre gru di bronzo reggono la coppa sulla schiena; sono le sole, qui sotto, che hanno alzato la testa. La coppa aspetta: cenere, e gli stoppini di chi è già passato. Raggio 0,7."""
    def gru(s):
        for k in range(3):
            R = giro(1, 120 * k + 60); a = lambda x, y, z: tuple(R @ V(x, y, z))
            s.metti(lambda g: (g.ell((0, 1.02, 0.36), (0.125, 0.150, 0.215), 0, PIETRA, gira=giro(0, -24), onda=lambda p: 0.006 * np.cos(p[:, 1] * 60 + 20 * np.abs(p[:, 0]))), g.ell((0, 0.94, 0.20), (0.095, 0.070, 0.170), 0.02, PIETRA, gira=giro(0, 20)),
                               g.cur([(0, 1.08, 0.48), (0, 1.15, 0.62), (0, 1.30, 0.63), (0, 1.40, 0.56), (0, 1.52, 0.555), (0, 1.60, 0.60)], [0.075, 0.050, 0.037, 0.033, 0.032, 0.036], 0.03, PIETRA), g.ell((0, 1.615, 0.620), (0.036, 0.036, 0.052), 0.012, PIETRA), g.cap((0, 1.612, 0.655), (0, 1.598, 0.775), 0.017, 0.006, 0.006, METALLO),
                               g.cat([(0.052, 0.90, 0.33), (0.058, 0.55, 0.40), (0.056, 0.07, 0.36)], [0.032, 0.022, 0.026], 0.02, METALLO), g.cat([(-0.052, 0.90, 0.33), (-0.058, 0.55, 0.40), (-0.056, 0.07, 0.36)], [0.032, 0.022, 0.026], 0.02, METALLO)), (R, V(0, 0, 0), 1.0), (0, 0.85, 0.42), 1.05, 0.02)
    def fa(s):
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.64 + 0.05 * liscio(0.06, 0.10, p[:, 1]), np.abs(p[:, 1] + 0.02) - 0.14), (0, 0.0, 0), 0.75, 0, PIETRA, onda=ruvida(4, 0.02)); gru(s)
        s.ell((0.10, 0.10, -0.06), (0.36, 0.034, 0.30), 0.03, CERA, onda=lambda p: 0.045 * (rumore(p * V(5.0, 0.0, 5.0), 1.0, 6) - 0.5)); s.ell((-0.24, 0.10, 0.20), (0.19, 0.028, 0.15), 0.06, CERA, onda=lambda p: 0.035 * (rumore(p * V(7.0, 0.0, 7.0), 1.0, 8) - 0.5))
    q = Scena(fa); r = 0.70; coppa = [(1.10, 0.0), (1.10, 0.16), (1.14, 0.24), (1.24, 0.42), (1.38, 0.57), (1.50, 0.640), (1.54, 0.650), (1.55, 0.700), (1.60, 0.710), (1.615, 0.690), (1.615, 0.630), (1.56, 0.590), (1.49, 0.40), (1.47, 0.0)]
    q.sciolti.append(tornito(QUI, coppa, METALLO, 28)); q.ombre.append(lambda s: s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - np.interp(p[:, 1], [1.10, 1.24, 1.38, 1.54, 1.61], [0.16, 0.42, 0.57, 0.66, 0.70]), np.maximum(1.10 - p[:, 1], p[:, 1] - 1.61)) * 0.7, (0, 1.35, 0), 0.8, 0, METALLO))
    for i in range(12):                                                                   # attorno alla coppa, la spirale quadrata
        a = i * np.pi / 6; R = giro(1, np.degrees(a)); k = 0.058; q.sciolti.append(tubo([tuple(R @ V(b, 1.40 + c + 0.02, 0.594 + 0.55 * c)) for b, c in ((-k, -k), (k, -k), (k, k), (-k * 0.5, k), (-k * 0.5, -k * 0.2), (k * 0.4, -k * 0.2))], [0.0095] * 6, METALLO, 4, 1))
    for a, h, rr in ((20, 0.10, 0.045), (95, 0.07, 0.050), (170, 0.12, 0.042), (235, 0.06, 0.050), (310, 0.09, 0.046), (0, 0.05, 0.060)):      # gli stoppini spenti
        d = 0.0 if a == 0 else 0.33; x, z = d * np.sin(np.radians(a)), d * np.cos(np.radians(a)); q.sciolti += [tornito((x, 1.47, z), [(0.0, rr * 1.5), (0.02, rr * 1.1), (h, rr), (h + 0.01, rr * 0.8), (h - 0.015, 0.0)], CERA, 8), tubo([(x, 1.47 + h - 0.02, z), (x + 0.008, 1.47 + h + 0.035, z)], [0.006, 0.004], VESTE, 4, 1)]
    q.lumi += [(0, 1.95, 0, 2.6, 0.20)]; return q.fatta((-0.86, -0.09, -0.86), (0.86, 1.70, 0.86), 0.0165, 4600, lambda c, n: c[:, 1] > -0.045, luce=(0.015, 0.04, 0.12), passo_luce=0.035)


IMPRONTE = ((0.62, 0.62, 12), (0.42, 1.18, -8), (0.70, 1.72, 6), (0.48, 2.26, -10), (0.74, 2.78, 4))      # i piedi di chi si è alzato: (x, z, gradi) dalla nicchia


def impronte():
    """Cinque passi scalzi, di cera, verso z+: chi si è alzato dal letto è andato di là. Alti un dito, ognuno più leggero di quello prima."""
    q = []
    for i, (x, z, yaw) in enumerate(IMPRONTE):
        sx = 1 if i % 2 else -1; R = giro(1, yaw); g = 1.22; h = 0.011 - 0.0012 * i; a = lambda u, w, y=0.0: tuple(V(x, y, z) + R @ V(u * sx * g, 0, w * g)); goccia = lambda u, w, ru, rw, lati=9, yy=1.0: q.append(uovo(a(u, w), (ru * g, h * yy, rw * g), CERA, R, lati=lati, fette=4))
        goccia(0.000, -0.088, 0.031, 0.037); goccia(0.004, 0.044, 0.046, 0.036, 10)
        q.append(tubo([a(0.012, -0.075), a(0.021, -0.020), a(0.017, 0.040)], [0.022 * g, 0.016 * g, 0.024 * g], CERA, 7, 2)); q[-1][0][:, 1] *= h / (0.022 * g)                       # il bordo di fuori del piede: dentro, l'arco non tocca terra
        for k, (u, w, r) in enumerate(((-0.029, 0.100, 0.0165), (-0.006, 0.107, 0.0118), (0.012, 0.102, 0.0108), (0.028, 0.092, 0.0098), (0.041, 0.078, 0.0090))):
            goccia(u, w, r, r * 1.18, 7, 0.9)
    c = unite(*q); c = taglia(c, lambda c, n: n[:, 1] > -0.05); n = len(c[0]); return c + [np.stack([np.full(n, 0.10), np.full(n, 0.16)], 1)], Lumi([])


# ------------------------------------------------------------------ il cancello della Via dei Guardiani
def cancello():
    """Largo sei metri, alto quattro e mezzo, uguale davanti e dietro: lance piantate in fila, e in mezzo il volto dell'ultimo guardiano, che dorme col lume sotto il mento. Quando i suoi compagni
    si sono arresi abbassa la testa e scende nel pavimento."""
    q = Scena(None); viso = lambda g: D.volto(g, "forte", 0.0, METALLO)
    conta = lambda p: 1.0 + 5.0 * np.exp(-(((np.abs(p[:, 0]) - 0.033) / 0.030) ** 2 + ((p[:, 1] - 0.002) / 0.024) ** 2)) + 3.0 * np.exp(-((p[:, 0] / 0.032) ** 2 + ((p[:, 1] + 0.055) / 0.024) ** 2)) - 0.6 * (p[:, 2] < 0.02)
    v = taglia(pelle(viso, (-0.105, -0.16, -0.125), (0.105, 0.145, 0.135), 0.0032, 2300, luce=(0.004, 0.012, 0.03), peso=conta), lambda c: (c[:, 2] > -0.012) & (c[:, 1] < 0.112))
    for yaw in (0, 180):
        R = giro(1, yaw); b = (R @ giro(0, 5), R @ V(0, 2.72, 0.02), 7.0); q.pronti.append((v, b, viso)); q.sciolti.append(sposta(taglia(D.elmo_fatto(17), lambda c: (c[:, 2] > -0.030) & ((c[:, 1] < 0.243) | (yaw == 0))), b))
        def gorgiera(u, v, R=R):                                                        # il collare a lamelle: dal mento alle spalle, che la testa non resti appesa alle lance
            a = (u - 0.5) * 2.9; y = 2.06 - 0.98 * v; r = 0.46 + 0.60 * v ** 0.8; n = V(np.sin(a), 0.45, np.cos(a)); n /= np.linalg.norm(n); return R @ V(r * np.sin(a), y, 0.04 + (0.34 + 0.02 * v) * np.cos(a)), R @ n
        q.sciolti.append(piastre(gorgiera, 4, 11, alza=0.055, colmo=0.018)); m = (R, R @ V(0, 1.02, 0.56), 2.5); lume = lambda s: (D.mani(s, QUI, 0.080, METALLO), D.lanterna(s, QUI, 0.080, 0.165, "esa")); q.pronti.append((unite(D.mani_fatte(0.080, METALLO, 7, 3), D.lanterna_fatta(lati=14)), m, lume)); w = m[1] + m[0] @ V(0, 0.10, 0) * 2.5; q.lumi.append((w[0], w[1], w[2], 4.2, 0.22))
    for i in range(12):                                                                   # le lance: le più alte in mezzo
        x = -2.75 + 0.50 * i; alto = 4.18 + 0.30 * np.cos(x / 2.9 * 1.4) + 0.10 * (i % 2); dentro = abs(x) < 0.80; q.sciolti.append(tornito((x, 0, 0), [(0.0, 0.058), (0.06, 0.058), (0.09, 0.043), (alto - 0.30, 0.040)], PIETRA, 8))
        q.sciolti += [tornito((x, alto - 0.34, 0), [(0.0, 0.040), (0.015, 0.070), (0.050, 0.074), (0.068, 0.046), (0.090, 0.060), (0.110, 0.036)], METALLO, 8), lama((x, alto - 0.24, 0), 0.52, 0.090, METALLO, UNO, 0.34)]
    for y, h, z in ((0.34, 0.085, 0.10), (1.02, 0.055, 0.085), (3.72, 0.075, 0.095)):
        for a, c in ((-1.93, 0.94), (1.93, 0.94)) if y > 0.9 else ((0.0, 2.88),):
            q.sciolti.append(cassa((a, y, 0), (c, h, z), PIETRA, smusso=0.022))
        q.sciolti += [borchia((x, y, s * z), (0, 0, s), 0.040, METALLO, 0.75, 8) for x in np.arange(-2.5, 2.51, 0.50) for s in (-1, 1) if y < 0.9 or abs(x) > 1.1]
    for lato in (-1, 1):                                                                  # fra le due traverse di sotto, la spirale quadrata
        for i in range(8):
            x = -2.50 + 0.715 * i; k = 0.235
            if abs(x) < 0.95:
                continue
            q.sciolti.append(tubo([(x + a, 0.68 + b, lato * 0.055) for a, b in ((-k, -k), (k, -k), (k, k), (-k * 0.55, k), (-k * 0.55, -k * 0.35), (k * 0.45, -k * 0.35), (k * 0.45, k * 0.40), (0, k * 0.40))], [0.026] * 8, METALLO, 4, 1, 0.9))
    g = np.random.RandomState(4); q.sciolti += [colatina(x, 0.42 if abs(x) < 9 else 0, s * 0.10, g.uniform(0.10, 0.30), g.uniform(0.016, 0.026), (0, 0, s)) for x in g.uniform(-2.7, 2.7, 9) for s in (-1, 1)]
    q.fa = lambda s: s.sca((0, 0.34, 0), (0.62, 0.10, 0.13), 0.03, 0, PIETRA); q.ombre.append(lambda s: (s.sca((0, 2.95, 0), (0.95, 1.1, 0.35), 0.3, 0, METALLO), s.sca((0, 0.7, 0), (2.9, 0.4, 0.05), 0.02, 0, PIETRA)))
    return q.fatta((-3.0, -0.02, -1.15), (3.0, 4.85, 1.15), 0.05, 200, lambda c, n: c[:, 1] > 0.0, luce=(0.03, 0.08, 0.2), passo_luce=0.06)


# ------------------------------------------------------------------ sopra l'abisso: il parapetto, i bimbi sui pilastrini, l'orlo che scende nel buio, i tre occhi del ponte
def balaustra():
    """Tre metri di parapetto: una palpebra chiusa di ferro battuto, con le sue ciglia, fra lo zoccolo e il corrimano. z = 0 è l'orlo, il parapetto sta dentro."""
    z = 0.18; q = [cassa((0, 0.085, z), (1.50, 0.095, 0.185), PIETRA, smusso=0.030), cassa((0, 0.205, z), (1.50, 0.022, 0.150), METALLO, smusso=0.010), cassa((0, 0.955, z), (1.50, 0.048, 0.150), PIETRA, smusso=0.034), cassa((0, 0.885, z), (1.50, 0.020, 0.105), METALLO, smusso=0.008)]
    arco = lambda x, alto, cala: alto - cala * (1 - (x / 1.32) ** 2); xx = np.linspace(-1.32, 1.32, 15)
    q += [tubo([(x, arco(x, 0.700, 0.330), z) for x in xx], [0.022 + 0.020 * (1 - (x / 1.32) ** 2) for x in xx], METALLO, 7, 1), tubo([(x, arco(x, 0.835, 0.110), z) for x in xx], [0.020] * 15, METALLO, 5, 1), tubo([(x * 0.92, arco(x * 0.92, 0.775, 0.215), z) for x in xx], [0.012] * 15, METALLO, 4, 1)]
    for i in range(9):
        x = -1.04 + 0.26 * i; y = arco(x, 0.700, 0.330); w = x * 0.16; q.append(tubo([(x, y, z), (x + w * 0.6, y - (y - 0.22) * 0.55, z + 0.030), (x + w * 1.25, 0.225, z)], [0.021, 0.018, 0.011], METALLO, 5, 2))
    for sx in (-1, 1):
        q.append(tornito((sx * 1.36, 0.22, z), [(0.0, 0.052), (0.03, 0.052), (0.05, 0.034), (0.20, 0.042), (0.33, 0.060), (0.46, 0.042), (0.60, 0.034), (0.62, 0.052), (0.66, 0.052)], PIETRA, 8))
    g = np.random.RandomState(7)
    for x, lungo, r in ((-0.98, 0.24, 0.021), (-0.90, 0.11, 0.017), (0.50, 0.15, 0.018), (0.58, 0.31, 0.022), (0.67, 0.08, 0.016)):      # due chiazze di cera sul corrimano, e quello che ne è sceso
        q.append(sposta(tubo([(0, 0.05, -r * 2.2), (0, 0.054, -r * 0.4), (0, 0.030, r * 0.9), (0, -lungo * 0.5, r * 1.15), (0, -lungo, r * 1.15), (0, -lungo - r * 1.15, r * 1.0)], [r * 0.9, r * 1.5, r * 1.35, r * 0.82, r * 1.12, r * 0.30], CERA, 8, 2), (UNO, V(x, 0.955, z + 0.150), 1.0)))
    c = unite(*q); n = len(c[0]); s = Scena(None); s.fa = lambda f: f.sca((0, 0.4, z), (1.5, 0.06, 0.05), 0.02, 0, PIETRA); c = c + [np.stack([np.full(n, 0.85), np.full(n, 0.5)], 1)]
    return c, Lumi([(-1.5, 1.45, 0.20, 3.4, 0.1), (1.5, 1.45, 0.20, 3.4, 0.1)])


def pilastrino():
    """Sul pilastrino del parapetto dorme un bimbo, seduto su un cuscino di loto, col lume in grembo: uno ogni sei metri, tutti rivolti a chi passa."""
    z = 0.18; fusto = sposta(spigola(tornito(QUI, [(0.0, 0.255), (0.14, 0.255), (0.17, 0.215), (0.20, 0.190), (0.24, 0.178), (0.94, 0.166), (0.98, 0.190), (1.02, 0.235), (1.09, 0.240), (1.11, 0.215), (1.11, 0.0)], PIETRA, 8), 28), (giro(1, 22.5), V(0, 0, z), 1.0)); q = Scena(None); q.sciolti.append(fusto)
    for y, r in ((0.215, 0.196), (0.925, 0.176)):
        q.sciolti.append(sposta(tornito(QUI, [(-0.014, r - 0.006), (-0.008, r + 0.010), (0.008, r + 0.010), (0.014, r - 0.006)], METALLO, 8), (giro(1, 22.5), V(0, y, z), 1.0)))
    for file, (y, r, su) in enumerate(((1.085, 0.215, 0.050), (1.110, 0.180, 0.062))):    # il cuscino: petali
        for i in range(10):
            a = (i + 0.5 * file) * np.pi / 5; u = V(np.sin(a), 0, np.cos(a)); w = V(np.cos(a), 0, -np.sin(a)); o = V(0, y, z); P = np.array([tuple(o + u * r * 0.55), tuple(o + u * r * 0.95 + w * 0.066 + V(0, su * 0.35, 0)), tuple(o + u * (r + 0.050) + V(0, su, 0)), tuple(o + u * r * 0.95 - w * 0.066 + V(0, su * 0.35, 0)), tuple(o + u * (r + 0.012) + V(0, su * 0.16, 0))]); F = np.array([(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], np.int64)
            N = np.tile(u + V(0, -0.2, 0), (5, 1)); e = (np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]) * N[F].mean(1)).sum(1) < 0; F[e] = F[e][:, ::-1]; q.sciolti.append(spigola([P, N, np.full(5, METALLO), F, np.full(5, 0.9), np.full(5, 0.7)], 30))
    q.dorme((0, 1.13, z - 0.02), 0.43, "bimbo", 77, china=22, piega=12, gira=0, lume="", raggio=2.6, triangoli=330, figura=D.seduta, sfera=((0, 0.60, 0.05), 1.06), fondo=0.86, largo=0.80)
    m = (UNO, V(0, 1.13 + 0.330 * 0.43, z - 0.02 + (0.34 * 0.86 + 0.075) * 0.43), 0.62); lume = lambda s: (D.mani(s, QUI, 0.080), D.lanterna(s, QUI, 0.080, 0.165, "tonda")); q.pronti.append((unite(D.mani_fatte(0.080, CARNE, 4, 1), *D.lanternina((0, 0, 0), 0.085, 0.17, 0, 9)), m, lume)); q.lumi.append((m[1][0], m[1][1] + 0.07, m[1][2] + 0.02, 3.4, 0.05))
    q.dopo = lambda s: (s.ell((0.05, 1.13, z), (0.20, 0.022, 0.19), 0.02, CERA, onda=lambda p: 0.008 * np.cos(p[:, 0] * 40)), [s.cat([(x, 1.125, zz * 0.9 + z * 0.1), (x * 1.08, 1.09, zz), (x * 1.09, 1.10 - l * 0.6, zz * 1.02 - 0.004), (x * 1.09, 1.10 - l, zz * 1.02 - 0.004)], [0.026, 0.018, 0.012, 0.017], 0.012, CERA) for x, zz, l in ((0.10, 0.39, 0.22), (-0.06, 0.41, 0.12), (0.20, 0.27, 0.30), (-0.19, 0.27, 0.16))])
    return q.fatta((-0.40, 1.02, -0.30), (0.40, 1.78, 0.60), 0.0098, 1500, None, luce=(0.008, 0.02, 0.06), passo_luce=0.025)


def orlo():
    """L'orlo dell'abisso, tre metri: la cornice consumata, le mensole che la reggono, la cera scesa per mille anni in stalattiti, e giù, sulle sporgenze, ancora lumi. z = 0 il filo, z+ verso il
    vuoto; y = 0 il pavimento, scende cinque metri."""
    g = np.random.RandomState(9)
    def roccia(p):
        x, y, z = p.T; n = 0.55 * (rumore(np.stack([x * 0.7, y * 0.55, 0 * x], 1), 1.0, 11) - 0.5) + 0.22 * (rumore(np.stack([x * 2.1, y * 1.5, 0 * x + 5], 1), 1.0, 12) - 0.5) + 0.10 * np.abs(np.mod(y * 1.1 + 0.25 * np.sin(x * 2.2), 1.0) - 0.5); lega = liscio(1.5, 1.15, np.abs(x)); return np.maximum(np.maximum(z - 0.02 - n * lega, -0.55 - z), np.maximum(y + 0.62, -5.0 - y)) * 0.75
    mensole = [(-1.0, 0.44), (0.0, 0.50), (1.0, 0.42)]; ripiani = [(-0.86, -1.62, 0.32), (0.52, -2.30, 0.36), (1.08, -1.28, 0.26), (-0.30, -3.15, 0.34), (-1.10, -3.95, 0.30), (0.86, -3.70, 0.32)]
    def fa(s):
        s.piu(roccia, (0, -2.8, -0.2), 2.9, 0, PIETRA); s.sca((0, -0.155, 0.02), (1.52, 0.135, 0.24), 0.05, 0.02, PIETRA, onda=ruvida(3, 0.05)); s.sca((0, -0.42, 0.0), (1.52, 0.10, 0.12), 0.04, 0.03, PIETRA, onda=ruvida(6, 0.05))
        for x, l in mensole:
            s.cur([(x, -0.95, -0.02), (x, -0.62, 0.10), (x, -0.38, 0.24)], [0.10, 0.13, 0.12], 0.04, PIETRA, sch=(1.0, 1.0, 1.0))
        for x, y, l in ripiani:
            s.ell((x, y, 0.10), (l, 0.10, 0.26), 0.06, PIETRA)
        for i in range(17):                                                               # le stalattiti
            x = -1.42 + 0.178 * i + g.uniform(-0.05, 0.05); l = 0.30 + 1.9 * g.rand() ** 2.2; r = g.uniform(0.045, 0.085); s.cat([(x, -0.02, 0.24), (x, -0.20, 0.285), (x + 0.02, -0.20 - l * 0.5, 0.26), (x + 0.01, -0.20 - l, 0.25)], [r * 1.3, r, r * 0.6, r * 0.22], 0.07, CERA, dentro=0.02)
        s.piu(lambda p: np.maximum(np.abs(p[:, 1] - 0.0) - 0.030, np.abs(p[:, 2] - 0.14) - 0.15) * 0.8, (0, 0, 0.12), 1.6, 0.05, CERA)
    q = Scena(fa); fiamme = []
    for i, (x, y, l) in enumerate(ripiani):
        for dx, r in ((-0.10, 0.060), (0.09, 0.048)) if i % 2 else ((0.0, 0.065),):
            q.sciolti += lumino((x + dx, y + 0.085, 0.20), r, CERA, 7, fiamme)
    q.lumi += [(x, y + 0.24, 0.24, 1.9, 0.05) for x, y, l in ripiani]; return finita(q, (-1.50, -4.98, -0.30), (1.50, 0.06, 0.62), 0.048, 2300, lambda c, n: (c[:, 2] > -0.20) & (np.abs(c[:, 0]) < 1.495), luce=(0.04, 0.10, 0.25), passo_luce=0.07, fiamme=fiamme)


def _lanternona(c, r, h):
    """Una lanterna che si guarda da dieci metri: centocinquanta triangoli. La fiamma sta in basso: lì la carta è chiara, e verso il cappello si spegne."""
    carta = tornito(c, [(h * u, r * w) for u, w in ((0.06, 0.56), (0.16, 0.84), (0.30, 0.98), (0.50, 1.0), (0.72, 0.90), (0.86, 0.68), (0.95, 0.48))], LUCE, 9); u = (carta[0][:, 1] - c[1]) / h; carta[4] = np.clip(1.0 - np.where(u > 0.34, (u - 0.34) / 0.62, (0.34 - u) / 0.36) ** 1.5 * 0.92, 0.05, 1.0)
    return [carta, tornito(c, [(0.0, r * 0.62), (0.08 * h, r * 0.66)], METALLO, 6), tornito(c, [(0.90 * h, r * 0.56), (0.95 * h, r * 0.70), (1.12 * h, 0.0)], METALLO, 6)]


def _trave(a, b, largo, spesso, m=PIETRA, passi=8):
    """Una tavola da `a` a `b`, divisa per il lungo: la luce cotta sta nei vertici, e una scatola ne ha solo agli angoli."""
    a, b = V(*a), V(*b); d = (b - a) / np.linalg.norm(b - a); u = V(0, 0, 1); w = np.cross(u, d); P, N, F = [], [], []
    for su, giu, n in (((1, 1), (1, -1), u), ((-1, 1), (-1, -1), -u), ((1, 1), (-1, 1), w), ((1, -1), (-1, -1), -w)):
        k = len(P)
        for i in range(passi + 1):
            q = a + (b - a) * i / passi; P += [q + u * spesso * su[0] + w * largo * su[1], q + u * spesso * giu[0] + w * largo * giu[1]]; N += [n, n]
        for i in range(passi):
            e = k + 2 * i; F += [(e, e + 1, e + 3), (e, e + 3, e + 2)]
    P, N, F = np.array(P), np.array(N, float), np.array(F, np.int64); g = (np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]) * N[F].mean(1)).sum(1) < 0; F[g] = F[g][:, ::-1]; k = len(P); return [P, N, np.full(k, m), F, np.full(k, 0.9), np.full(k, 0.62)]


def scaffale_pozzo():
    """Le pareti dell'abisso sono scaffali anche loro: le lanterne più vecchie, le più grandi, stanno di sotto, a perdita d'occhio. Largo 5,75, alto 5,5 (si mettono in fila e uno sull'altro); z = 0 la
    roccia. Si guarda da dieci metri: tremila triangoli."""
    g = np.random.RandomState(33); ripiani, L, A = (0.10, 1.93, 3.77), 2.875, 5.5; q, s, lanterne = [], Scena(None), []
    fondo = [np.array([(x, y, 0.03) for y in np.linspace(0, A, 10) for x in np.linspace(-L, L, 11)]), None, None, np.array([f for r in range(9) for c in range(10) for f in ((r * 11 + c, r * 11 + c + 1, r * 11 + c + 12), (r * 11 + c, r * 11 + c + 12, r * 11 + c + 11))], np.int64)]; k = len(fondo[0]); q.append([fondo[0], np.tile(V(0, 0, 1.0), (k, 1)), np.full(k, PIETRA), fondo[3], np.full(k, 0.8), np.full(k, 0.5)])
    for y in ripiani:
        q += [_trave((-L, y, 0.36), (L, y, 0.36), 0.055, 0.32, passi=10), tubo([(-L, y + 0.03, 0.69), (0, y + 0.03, 0.69), (L, y + 0.03, 0.69)], [0.045] * 3, METALLO, 4, 1)]
    for x in (-L * 0.5, L * 0.5):
        q.append(_trave((x, 0, 0.38), (x, A, 0.38), 0.115, 0.37, passi=9))
        q += [cassa((x, y + 0.02, 0.40), (0.17, 0.10, 0.40), METALLO, smusso=0.03) for y in ripiani]
    for i, y in enumerate(ripiani):
        x = -L + g.uniform(0.15, 0.4)
        while x < L - 0.35:
            r = g.uniform(0.25, 0.41); h = min(r * g.uniform(1.8, 2.7), 1.45)
            if abs(abs(x + r) - L * 0.5) < r + 0.13:                                      # il montante: si salta
                x = (-1 if x < 0 else 1) * L * 0.5 + 0.13 + 0.02; continue
            if x + 2 * r > L - 0.05:
                break
            if g.rand() < 0.16:
                x += 0.6; continue                                                        # qualcuno se l'è portata via
            lanterne.append((x + r, y + 0.055, g.uniform(0.34, 0.44), r, h)); x += 2 * r + g.uniform(0.05, 0.22)
    for x, y, z, r, h in lanterne:
        q += _lanternona((x, y, z), r, h)
    for x, y, l in ((-2.3, 1.93, 0.55), (-0.62, 3.77, 0.80), (0.52, 1.93, 0.36), (2.15, 3.77, 0.62), (0.9, 0.10, 0.5)):                      # la cera, di ripiano in ripiano
        q.append(tubo([(x, y + 0.06, 0.60), (x, y + 0.03, 0.735), (x + 0.02, y - l * 0.6, 0.73), (x + 0.01, y - l, 0.72)], [0.085, 0.080, 0.045, 0.020], CERA, 5, 1))
    q = unite(*q); s.ombre += [lambda f: [f.sca((0, y, 0.36), (L, 0.055, 0.32), 0.0, 0, PIETRA) for y in ripiani], lambda f: [f.sca((x, A / 2, 0.38), (0.115, A / 2, 0.37), 0.0, 0, PIETRA) for x in (-L * 0.5, L * 0.5)], lambda f: f.sca((0, A / 2, -0.1), (L + 0.2, A / 2 + 0.2, 0.12), 0, 0, PIETRA)]
    lumi = [(0.5 * (a + b) if a * b < 0 else (a + b) * 0.5, y + 0.55, 0.62, 2.3, 0.35) for y in ripiani for a, b in ((-2.6, -0.2), (0.2, 2.6))]
    c = cuoci(q, s.tutto, lumi, (-3.0, -0.2, -0.2), (3.0, 5.7, 1.3), 0.075, 40, 0.9); t = np.random.RandomState(5); print("   in tutto %d triangoli, %d lanterne" % (len(q[3]), len(lanterne)))
    return tinte_lumi(c, [(x, y + h * 0.5, z) + _tinta(t) for x, y, z, r, h in lanterne]), Lumi(lumi)


def occhio_ponte():
    """Un occhio chiuso, di bronzo, posato fra le lastre: ce ne sono tre sul ponte, e uno grande davanti all'ultima porta. Fra le palpebre passa la luce di quello che c'è sotto, e una lacrima di cera
    ne è uscita. Alto quanto un dito, ci si cammina sopra. Raggio 1,45; le ciglia verso z+."""
    a, Ri = 1.17, 1.275; n = 33; w = np.linspace(0.0, np.pi, n); x, u = a * np.cos(w), np.sin(w); q = []
    fessura = 0.40 * u ** 2; varco = 0.062 * u ** 0.8; piega = -0.62 * u ** 1.5; borsa = 0.40 * u ** 2 + 0.30 * u ** 1.2; su_x, su_z = Ri * np.cos(w), -Ri * u; onda = lambda k, f=3.0: 0.004 * np.sin(w * f + k)
    def fra(x0, z0, x1, z1, profilo):
        """Da una curva all'altra: `profilo` = [(quanto è avanti, altezza, quanto conta l'altezza agli angoli)…]."""
        return [np.stack([x0 + (x1 - x0) * v, h * (k + (1 - k) * u ** 0.7) + onda(i, 2.0 + i % 3) * u, z0 + (z1 - z0) * v], 1) for i, (v, h, k) in enumerate(profilo)]
    sopra = fra(x, fessura, x, piega, [(0.0, -0.010, 1), (0.0, 0.030, 0.7), (0.03, 0.044, 0.6), (0.12, 0.062, 0.45), (0.30, 0.086, 0.35), (0.52, 0.096, 0.3), (0.74, 0.082, 0.35), (0.90, 0.052, 0.5), (1.0, 0.026, 0.9)])
    ciglio = fra(x, piega, su_x, su_z, [(0.0, 0.026, 0.9), (0.06, 0.040, 0.7), (0.20, 0.056, 0.55), (0.50, 0.054, 0.55), (0.82, 0.036, 0.8), (1.0, 0.018, 1)])
    sotto = fra(x, fessura + varco, x, borsa + varco, [(0.0, -0.010, 1), (0.0, 0.032, 0.7), (0.10, 0.050, 0.55), (0.35, 0.066, 0.4), (0.70, 0.056, 0.45), (0.92, 0.032, 0.8), (1.0, 0.024, 0.95)])
    guancia = fra(x, borsa + varco, su_x, -su_z, [(0.0, 0.024, 0.95), (0.12, 0.040, 0.75), (0.45, 0.046, 0.7), (0.82, 0.034, 0.85), (1.0, 0.018, 1)])
    for righe, orlo in ((sopra, (0.4, 0.95, 0.85, 0.5, 0.35, 0.45, 0.3, 0.3, 0.2)), (ciglio, (0.2, 0.5, 0.6, 0.4, 0.3, 0.2)), (sotto, (0.4, 0.95, 0.8, 0.45, 0.4, 0.3, 0.2)), (guancia, (0.2, 0.5, 0.4, 0.3, 0.2))):
        k = len(righe); solco = np.repeat([0.22 if i in (0, k - 1) else 0.92 for i in range(k)], n); q.append(tappeto(righe, METALLO, piega=solco, spigolo=np.repeat(orlo, n)))
    q.append(tornito(QUI, [(-0.02, 1.450), (0.024, 1.436), (0.046, 1.398), (0.054, 1.350), (0.046, 1.300), (0.022, 1.268), (-0.02, 1.262)], METALLO, 44, piega=0.9, spigolo=0.6)); q[-1][4] = np.where(np.hypot(q[-1][0][:, 0], q[-1][0][:, 2]) < 1.275, 0.2, 0.9)
    luce = tappeto([np.stack([x, 0 * x + 0.006, fessura - 0.01], 1), np.stack([x, 0 * x + 0.006, fessura + varco + 0.01], 1)], LUCE, piega=1.0, spigolo=0.5); q.append(luce)
    for i in range(11):                                                                   # le ciglia, posate sulla palpebra di sotto
        k = np.pi * (i + 1.35) / 12.7; cx, cz = a * np.cos(k), 0.40 * np.sin(k) ** 2 + 0.03; l = 0.36 + 0.05 * (i % 2) - 0.10 * abs(np.cos(k)); v = V(np.cos(k) * 0.62, 0, 1.0); v = v / np.linalg.norm(v); p = V(cx, 0, cz); q.append(tubo([tuple(p + V(0, 0.030, 0)), tuple(p + v * l * 0.38 + V(0, 0.092, 0)), tuple(p + v * l * 0.75 + V(0, 0.082, 0)), tuple(p + v * l + V(0, 0.050, 0))], [0.026, 0.024, 0.016, 0.004], METALLO, 6, 2)); q[-1][5][:] = 0.8
    s = np.linspace(0, 1, 15); cx, cz, largo, y = (np.interp(s, [0, 0.12, 0.32, 0.55, 0.78, 0.93, 1.0], v) for v in ((-0.60, -0.615, -0.655, -0.665, -0.735, -0.765, -0.78), (0.33, 0.44, 0.63, 0.83, 1.03, 1.12, 1.155), (0.020, 0.052, 0.078, 0.058, 0.088, 0.085, 0.030), (0.046, 0.058, 0.062, 0.058, 0.056, 0.056, 0.050)))      # la lacrima
    q.append(tappeto([np.stack([cx + largo * k, y + 0.026 * np.sqrt(max(1 - k * k, 0)) - 0.012, cz + 0.16 * largo * k], 1) for k in (-1.0, -0.82, -0.4, 0.0, 0.4, 0.82, 1.0)], CERA, piega=0.95, spigolo=0.4))
    c = unite(*q); lumi = [(-0.60, 0.16, 0.34, 1.3, 0.05), (0.0, 0.16, 0.44, 1.6, 0.05), (0.60, 0.16, 0.34, 1.3, 0.05)]; c = cuoci(c, lambda s: s.piu(lambda p: np.maximum(np.maximum(p[:, 1] - 0.024, np.hypot(p[:, 0], p[:, 2]) - 1.45), -0.05 - p[:, 1]), QUI, 1.6, 0, METALLO), lumi, (-1.5, -0.05, -1.5), (1.5, 0.3, 1.5), 0.05, 24, 0.7); return c, Lumi(lumi)


def bocca_ponte():
    """La bocca di una trappola: lo stesso occhio di bronzo, ma questo si sta svegliando. Le palpebre si sono schiuse di una spanna, le ciglia sono rimaste giù e fanno da grata, e sotto cova la brace
    (la «luce» del pezzo: crosta scura e crepe accese, `brace` in sala_scolpita). Attorno il bronzo è nero di fumo. Il pavimento qui ha il buco. Raggio 1,45."""
    a, Ri = 1.17, 1.275; n = 33; w = np.linspace(0.0, np.pi, n); x, u = a * np.cos(w), np.sin(w); q = []; su = -0.20 * u ** 1.35; giu = 0.33 * u ** 1.45; piega = -0.66 * u ** 1.4; borsa = 0.40 * u ** 2 + 0.38 * u ** 1.2; su_x, su_z = Ri * np.cos(w), -Ri * u
    onda = lambda k, f=3.0: 0.005 * np.sin(w * f + k)
    def fra(x0, z0, x1, z1, profilo):
        return [np.stack([x0 + (x1 - x0) * v, h * (k + (1 - k) * u ** 0.7) + onda(i, 2.0 + i % 3) * u, z0 + (z1 - z0) * v], 1) for i, (v, h, k) in enumerate(profilo)]
    sopra = fra(x, su, x, piega, [(0.06, -0.130, 1), (0.0, -0.030, 1), (0.0, 0.034, 0.7), (0.04, 0.054, 0.6), (0.16, 0.076, 0.45), (0.40, 0.098, 0.35), (0.70, 0.084, 0.35), (0.90, 0.052, 0.5), (1.0, 0.026, 0.9)])
    ciglio = fra(x, piega, su_x, su_z, [(0.0, 0.026, 0.9), (0.06, 0.040, 0.7), (0.20, 0.056, 0.55), (0.50, 0.054, 0.55), (0.82, 0.036, 0.8), (1.0, 0.018, 1)])
    sotto = fra(x, giu, x, borsa, [(0.06, -0.130, 1), (0.0, -0.030, 1), (0.0, 0.034, 0.7), (0.12, 0.054, 0.55), (0.40, 0.070, 0.4), (0.74, 0.056, 0.45), (0.93, 0.032, 0.8), (1.0, 0.024, 0.95)])
    guancia = fra(x, borsa, su_x, -su_z, [(0.0, 0.024, 0.95), (0.12, 0.040, 0.75), (0.45, 0.046, 0.7), (0.82, 0.034, 0.85), (1.0, 0.018, 1)])
    for righe, orlo, solco in ((sopra, (0.0, 0.1, 0.35, 0.40, 0.35, 0.35, 0.45, 0.3, 0.2), (0.5, 0.5, 0.30, 0.34, 0.46, 0.62, 0.78, 0.80, 0.24)), (ciglio, (0.2, 0.5, 0.6, 0.4, 0.3, 0.2), (0.22, 0.88, 0.92, 0.92, 0.92, 0.22)),
                               (sotto, (0.0, 0.1, 0.35, 0.40, 0.35, 0.35, 0.3, 0.2), (0.5, 0.5, 0.30, 0.36, 0.52, 0.74, 0.80, 0.24)), (guancia, (0.2, 0.5, 0.4, 0.3, 0.2), (0.22, 0.88, 0.92, 0.92, 0.22))):
        k = len(righe); q.append(tappeto(righe, METALLO, piega=np.repeat(solco, n), spigolo=np.repeat(orlo, n)))
    q.append(tornito(QUI, [(-0.02, 1.450), (0.024, 1.436), (0.046, 1.398), (0.054, 1.350), (0.046, 1.300), (0.022, 1.268), (-0.02, 1.262)], METALLO, 44, piega=0.9, spigolo=0.6)); q[-1][4] = np.where(np.hypot(q[-1][0][:, 0], q[-1][0][:, 2]) < 1.275, 0.2, 0.9)
    for i in range(12):                                                                   # le ciglia: dalla palpebra di sopra fin sull'altra, incurvate, sottili in punta
        k = np.pi * (i + 1.25) / 13.5; cx, s = a * np.cos(k), np.sin(k); z0, z1 = -0.20 * s ** 1.35, 0.33 * s ** 1.45; via = 0.10 * np.cos(k); oltre = 0.15 + 0.05 * (i % 2)
        q.append(tubo([(cx, 0.040, z0 - 0.045), (cx + 0.1 * via, 0.092 + 0.02 * s, z0 + 0.05), (cx + 0.45 * via, 0.105 + 0.03 * s, (z0 + z1) * 0.5 + 0.03), (cx + 0.8 * via, 0.086, z1 + 0.02), (cx + 1.15 * via, 0.070, z1 + oltre)], [0.030, 0.037, 0.034, 0.024, 0.006], METALLO, 6, 2, 0.55))
    g = np.random.RandomState(12); cx_ = np.linspace(-1.14, 1.14, 19); s_ = np.sqrt(np.clip(1 - (cx_ / 1.17) ** 2, 0, 1)); q.append(tappeto(np.stack([np.stack([cx_, -0.145 + 0.03 * np.sin(cx_ * 9) * np.cos(v * 9), (-0.20 * s_ ** 1.35 - 0.10) * (1 - v) + (0.33 * s_ ** 1.45 + 0.10) * v], 1) for v in np.linspace(0, 1, 7)]), LUCE, piega=0.75, spigolo=0.3))
    for i in range(46):                                                                   # i carboni, a mucchio
        k = g.uniform(0.10, np.pi - 0.10); s = np.sin(k); cx = 1.10 * np.cos(k); cz = g.uniform(-0.20 * s - 0.14, 0.33 * s + 0.16); r = g.uniform(0.050, 0.105); q.append(uovo((cx, -0.120 + 0.05 * s * g.uniform(0.2, 1.0), cz), (r * g.uniform(0.9, 1.5), r * 0.62, r), LUCE, gira=giro(1, g.uniform(0, 180)) @ giro(0, g.uniform(-25, 25)), lati=6, fette=4, piega=float(g.uniform(0.55, 1.0))))
    c = unite(*q); lumi = [(-0.62, -0.02, 0.05, 0.75, 0.10), (0.0, -0.02, 0.07, 0.95, 0.12), (0.62, -0.02, 0.05, 0.75, 0.10)]
    c = cuoci(c, lambda s: s.piu(lambda p: np.maximum(np.maximum(p[:, 1] - 0.026, np.hypot(p[:, 0], p[:, 2]) - 1.45), -0.16 - p[:, 1]), QUI, 1.6, 0, METALLO).meno(lambda p: np.maximum(np.maximum(-0.20 * np.clip(1 - (p[:, 0] / a) ** 2, 0, 1) ** 0.67 - p[:, 2], p[:, 2] - 0.33 * np.clip(1 - (p[:, 0] / a) ** 2, 0, 1) ** 0.72), np.maximum(np.abs(p[:, 0]) - a, -0.12 - p[:, 1])), QUI, 1.7), lumi, (-1.5, -0.2, -1.5), (1.5, 0.3, 1.5), 0.04, 32, 0.6)
    return c, Lumi(lumi)


# ------------------------------------------------------------------ nel lago di cera: quello che resta dei ceri che ci sono affogati
def _mozzicone(x, z, r, h, seme, acceso=None, stoppino=0.06, pende=0.0, lati=15):
    """Un mozzicone: il piede che si perde nella cera, il labbro tondo, il cratere, lo stoppino nero."""
    g = np.random.RandomState(seme); c = tornito(QUI, [(-0.030, r * 2.10), (0.004, r * 1.62), (0.016, r * 1.22), (h * 0.55, r * 1.03), (h * 0.90, r * 1.06), (h, r * 0.95), (h * 0.985, r * 0.80), (h - 0.012 - 0.10 * r, r * 0.52), (h - 0.016 - 0.12 * r, 0.0)], CERA, lati, piega=0.92, spigolo=0.5)
    p = c[0]; a = np.arctan2(p[:, 0], p[:, 2]); fasi = g.uniform(0, 6.28, 3); p *= (1 + 0.08 * np.sin(a * 2 + fasi[0]) + 0.05 * np.sin(a * 3 + fasi[1]))[:, None] * V(1, 0, 1) + V(0, 1, 0); p[:, 1] += np.where(p[:, 1] > 0.03, 0.13 * r * np.sin(a + fasi[2]), 0); p[:, 0] += pende * np.clip(p[:, 1], 0, None)
    c[0] = p + V(x, 0, z); y = h - 0.02 - 0.10 * r; cx = x + pende * h; k = g.uniform(0, 6.28); q = [c, tubo([(cx, y, z), (cx + 0.006 * np.sin(k), y + stoppino * 0.6, z + 0.006 * np.cos(k)), (cx + 0.022 * np.sin(k), y + stoppino, z + 0.022 * np.cos(k))], [0.0075, 0.0065, 0.0045], PIETRA, 5, 2, 0.02)]
    if acceso is not None:
        acceso.append((cx, y + stoppino * 0.5, z, r * 0.85))
    return q


def _mozziconi(lista, lumi):
    fiamme = []; q = []
    for i, (x, z, r, h, acceso, pende) in enumerate(lista):
        q += _mozzicone(x, z, r, h, 7 * i + len(lista), fiamme if acceso else None, 0.05 if h > 0.03 else 0.09, pende)
    c = unite(*q); lx = max(abs(v[0]) + v[2] * 2.2 for v in lista); lz = max(abs(v[1]) + v[2] * 2.2 for v in lista)
    def massa(s):
        for x, z, r, h, *_ in lista:
            s.cat([(x, -0.02, z), (x, max(h - r - 0.012, 0.0), z)], [r, r], 0, CERA)
        s.piu(lambda p: np.abs(p[:, 1] + 0.03) - 0.03, QUI, 2.0, 0, CERA)
    c = cuoci(c, massa, lumi, (-lx, -0.05, -lz), (lx, 0.32, lz), 0.018, 28, 0.25); l = Lumi(lumi); l.fiammelle = [tuple(float(k) for k in f) for f in fiamme]; return c, l


def mozziconi_a():
    """Uno ancora acceso, e quattro che non lo sono più. Alti un dito: ci si cammina in mezzo."""
    return _mozziconi([(0.0, 0.0, 0.085, 0.125, True, 0.0), (0.27, 0.10, 0.070, 0.060, False, 0.25), (-0.20, 0.17, 0.062, 0.028, False, 0.0), (-0.08, -0.25, 0.076, 0.075, False, -0.2), (0.17, -0.30, 0.046, 0.022, False, 0.0)], [(0.0, 0.205, 0.0, 0.95, 0.03)])


def mozziconi_b():
    """Affogati quasi del tutto: l'orlo tondo che affiora, lo stoppino che è rimasto fuori."""
    return _mozziconi([(-0.16, 0.05, 0.098, 0.034, False, 0.0), (0.20, -0.11, 0.074, 0.018, False, 0.0), (0.12, 0.22, 0.060, 0.050, False, 0.3), (-0.30, -0.20, 0.050, 0.014, False, 0.0)], [(-0.16, 0.30, 0.05, 0.9, 0.05)])


# ------------------------------------------------------------------ la strada chiusa: la cera ha riempito il varco
def tappo():
    """La volta è venuta giù, e la cera ha fatto il resto: è scesa sui massi per secoli e ha chiuso il passaggio con le lanterne dentro. Ancora accese: si vedono da fuori, come attraverso una mano
    davanti a una candela. Largo 6,6, alto 5; z = 0 il filo del muro."""
    g = np.random.RandomState(21); massi = [(-2.5, 0.42, 0.42, 0.72, 0.46), (-1.2, 0.36, 0.62, 0.62, 0.42), (0.2, 0.46, 0.50, 0.80, 0.50), (1.6, 0.38, 0.62, 0.66, 0.44), (2.7, 0.50, 0.38, 0.62, 0.54), (-1.9, 1.20, 0.26, 0.70, 0.44), (-0.5, 1.26, 0.38, 0.74, 0.46), (1.0, 1.24, 0.40, 0.70, 0.42), (2.3, 1.36, 0.22, 0.66, 0.46), (0.1, 2.02, 0.20, 0.66, 0.40), (-1.4, 2.00, 0.14, 0.60, 0.40), (1.7, 2.08, 0.12, 0.60, 0.40)]
    def pietre(s):
        for i, (x, y, z, a, b) in enumerate(massi):
            s.sca((x, y, z), (a, b, 0.42), 0.07, 0.02, PIETRA, gira=giro(2, g_[i][0]) @ giro(1, g_[i][1]) @ giro(0, g_[i][2]), onda=ruvida(i, 0.07, 1.6))
        s.sca((1.15, 3.02, 0.34), (1.75, 0.26, 0.25), 0.06, 0.02, PIETRA, gira=giro(2, -34) @ giro(1, 6), onda=ruvida(31, 0.05))                  # l'architrave, caduto di traverso
        s.piu(lambda p: np.maximum(p[:, 2] - 0.02, np.maximum(np.abs(p[:, 0]) - 3.4, -0.8 - p[:, 2])), (0, 2.5, -0.3), 4.6, 0.05, PIETRA)
    g_ = [(g.uniform(-16, 16), g.uniform(-26, 26), g.uniform(-12, 12)) for _ in massi]
    lanterne = [(-2.05, 1.95, 0.42, 0.20, 0.40, 1), (-0.86, 2.60, 0.34, 0.24, 0.42, 0), (0.55, 1.70, 0.78, 0.21, 0.38, 3), (-1.55, 0.98, 0.86, 0.19, 0.36, 2), (2.35, 2.35, 0.36, 0.20, 0.40, 1), (1.72, 0.92, 0.92, 0.22, 0.36, 0)]
    def fa(s):
        pietre(s); davanti = lambda g: pietre(g)
        for i, (da, giu, sp, largo) in enumerate(((4.75, 2.6, 0.13, (0.10, 0.20)), (4.40, 1.05, 0.11, (0.09, 0.17)), (3.30, 0.10, 0.09, (0.07, 0.15)))):
            r = np.random.RandomState(40 + i); gocce, x = [], -3.30
            while x < 3.30:
                l = r.rand() ** 1.5; w = r.uniform(*largo); gocce.append((x, w * (1 + 0.4 * l), da - (da - giu) * (0.18 + 0.82 * l))); x += r.uniform(0.18, 0.46)
            coltre(s, lambda x, da=da, i=i: da + 0.22 * np.sin(x * 1.3 + i * 2.0), -3.36, 3.36, gocce, None, (0, 2.6, 0.4), 4.4, sp=sp, k=0.10, fascia=0.40, seme=60 + i, unione=0.20, storta=0.08, labbro=0.10, sopra=davanti)
        for x, y, z, r, h, _ in lanterne:
            s.ell((x, y - 0.02, z - 0.08), (r * 1.9, 0.11, r * 1.7), 0.09, CERA); s.ell((x, y + h * 0.4, z - r * 1.2), (r * 1.7, h * 0.95, r * 1.0), 0.12, CERA)
        s.ell((-0.1, -0.02, 0.86), (2.95, 0.085, 0.46), 0.16, CERA, onda=lambda p: 0.10 * (rumore(p * V(1.7, 0.0, 1.7), 1.0, 71) - 0.5) + 0.03 * (rumore(p * V(5.0, 0.0, 5.0), 1.0, 72) - 0.5))
        gonfia = lambda p: 1.42 * np.clip(1 - np.clip(np.abs(p[:, 0]) / 3.36, 0, 1) ** 5, 0, 1) ** 0.7 * np.clip(1 - np.clip((p[:, 1] - 2.4) / 2.62, 0, 1) ** 2.6, 0, 1) ** 0.6 - 0.03
        s.meno(lambda p: (gonfia(p) - p[:, 2]) * 0.55, (0, 2.5, 0.6), 4.9, 0.14)
    q = Scena(fa); q.ombre.append(lambda s: [s.ell((x, y + h / 2, z), (r, h / 2, r), 0, LUCE) for x, y, z, r, h, _ in lanterne])
    for x, y, z, r, h, k in lanterne:
        q.sciolti += [sposta(w, (giro(2, 9 * np.sin(x * 7)), V(x, y, z), 1.0)) for w in D.lanternina(QUI, r, h, k, 12)]
    q.lumi += [(x, y + h * 0.5, z + 0.05, 2.7, r * 0.6) for x, y, z, r, h, _ in lanterne]; t = np.random.RandomState(8)
    c, l = q.fatta((-3.42, -0.04, -0.12), (3.42, 5.06, 1.36), 0.036, 9000, lambda c, n: (c[:, 1] > 0.004) & (c[:, 2] > -0.02) & (np.abs(c[:, 0]) < 3.40), luce=(0.03, 0.08, 0.22), passo_luce=0.06); return c, l


# ------------------------------------------------------------------ cose piccole
def funghi():
    """Un mazzetto di funghi: il gambo storto, il cappello di cera che lascia passare la luce. Pochi triangoli: sono dappertutto."""
    q = []
    for x, z, r, h, st in ((0.0, 0.0, 0.110, 0.21, 0.02), (0.14, 0.06, 0.075, 0.13, -0.02), (-0.12, 0.07, 0.066, 0.10, 0.02), (0.05, -0.13, 0.058, 0.09, -0.01)):
        q += [tubo([(x, -0.01, z), (x + st, h * 0.5, z), (x + st * 0.4, h, z)], [r * 0.24, r * 0.17, r * 0.15], CERA, 5, 1, 0.8), tornito((x + st * 0.4, h, z), [(-0.006, r * 0.14), (-r * 0.05, r * 0.62), (0.0, r * 0.98), (r * 0.10, r), (r * 0.36, r * 0.74), (r * 0.54, r * 0.36), (r * 0.60, 0.0)], CERA, 9)]
    c = unite(*q); n = len(c[0]); y = c[0][:, 1]; return c + [np.stack([np.full(n, 0.9), np.full(n, 0.55)], 1)], Lumi([(0.02, 0.10, 0.02, 0.85, 0.05)])


FORME = {"letto_a": letto_a, "letto_b": letto_b, "urna": urna, "scrigno": scrigno, "palpebra": palpebra, "doni_a": doni_a, "doni_b": doni_b, "doni_c": doni_c, "tripode": tripode, "impronte": impronte, "cancello": cancello,
         "balaustra": balaustra, "pilastrino": pilastrino, "orlo": orlo, "occhio_ponte": occhio_ponte, "bocca_ponte": bocca_ponte, "mozziconi_a": mozziconi_a, "mozziconi_b": mozziconi_b, "tappo": tappo, "funghi": funghi, "scaffale_pozzo": scaffale_pozzo}
_attorno = lambda y, d, alto=1.3: [((0.0, alto, d), (0, y, 0)), ((d * 0.62, alto * 0.95, d * 0.55), (0, y, 0)), ((-d * 0.45, alto * 1.25, -d * 0.55), (0, y, 0))]
VISTE = {"letto_a": _attorno(0.85, 4.6, 2.2), "letto_b": _attorno(1.0, 5.0, 2.2), "urna": [((0, 1.7, 5.0), (0, 1.15, 0)), ((1.7, 1.5, 2.6), (0, 0.95, 0)), ((-2.0, 1.6, -3.0), (0, 1.2, 0))], "scrigno": _attorno(0.6, 4.0, 2.2), "palpebra": [((0, 0.7, 3.4), (0, 0.1, 0.5)), ((1.6, 0.8, 2.2), (0, 0.1, 0.5)), ((-1.2, 1.6, -1.6), (0, 0.1, 0.5))],
         "doni_a": _attorno(0.14, 1.7, 0.85), "doni_b": _attorno(0.28, 2.0, 0.95), "doni_c": _attorno(0.20, 1.9, 0.90), "tripode": _attorno(0.85, 3.6, 1.9), "impronte": [((0.6, 1.6, -0.8), (0.6, 0, 1.6)), ((0.6, 0.6, -0.1), (0.58, 0, 0.7))],
         "cancello": [((0, 2.6, 9.0), (0, 2.3, 0)), ((3.0, 2.4, 5.0), (0, 2.1, 0)), ((0.3, 2.4, 3.6), (0, 2.3, 0))], "balaustra": [((0, 0.9, 4.0), (0, 0.5, 0)), ((1.2, 0.9, 1.7), (0.3, 0.5, 0))], "pilastrino": [((0, 1.2, 3.4), (0, 0.85, 0)), ((0.8, 1.6, 1.3), (0, 1.3, 0.1)), ((-0.9, 1.5, -1.2), (0, 1.2, 0.1))],
         "orlo": [((0, -1.6, 7.5), (0, -2.4, 0)), ((1.6, -0.2, 3.0), (0, -1.0, 0))], "occhio_ponte": [((0, 2.0, 3.6), (0, 0, 0)), ((0.5, 0.8, 1.7), (0, 0, 0.2))], "bocca_ponte": [((0, 2.0, 3.6), (0, 0, 0)), ((0.5, 0.8, 1.7), (0, 0, 0.2))], "mozziconi_a": [((0, 0.7, 1.6), (0, 0, 0)), ((0.6, 0.3, 0.7), (0, 0.03, 0))], "mozziconi_b": [((0, 0.7, 1.6), (0, 0, 0)), ((0.6, 0.3, 0.7), (0, 0.02, 0))], "scaffale_pozzo": [((0, 5.5, 9.0), (0, 2.6, 0)), ((3.0, 4.2, 4.0), (0.5, 2.6, 0.2))], "tappo": [((0, 2.6, 9.0), (0, 2.4, 0)), ((3.0, 2.4, 4.6), (0, 2.0, 0)), ((-0.8, 2.0, 3.2), (-0.8, 1.8, 0))],
         "funghi": [((0, 0.4, 1.1), (0, 0.1, 0)), ((0.4, 0.25, 0.5), (0, 0.1, 0))]}
