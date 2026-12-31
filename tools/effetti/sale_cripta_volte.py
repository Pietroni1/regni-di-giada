"""Quello che nelle sale della Cripta sta sotto i piedi e sopra la testa. Per terra: il letto vuoto della prima sala (qui dormono tutti, e uno si è alzato), la conca dei sette ceri, l'orologio
d'incenso dei guardiani. In alto: le costole della volta, la pelle murata fra l'una e l'altra, le catene con le lanterne spente, il buco da cui scende l'unico raggio della sala.
Lo chiama `sale_cripta.py`. Quello che sta nel pavimento non sale più su di `FILO`: intorno il pavimento ha il buco (`prova_pavimento`, `incavi`)."""
import numpy as np

import dormienti as D
from sale_attrezzi import CARNE, CERA, LUCE, METALLO, PIETRA, VESTE, V, cuoci, dito, fondi, giro, liscio, pelle, rumore, solchi, spigola, sposta, taglia, tornito, tubo, unite, uovo
from sale_cripta import FILO, UNO, Lumi, Scena, _sdraia, tinte_lumi
from sale_cripta_arredi import cassa, finita

TAU = 2 * np.pi


def _r2(x, y, fitta, seme):
    """Rumore nel piano, fra -0,5 e 0,5."""
    return rumore(np.stack([x * fitta, y * fitta, 0 * x], 1), 1.0, seme) - 0.5


def _seg(x, z, a, b, ra, rb):
    """Quanto un punto del piano è lontano da un segmento grosso `ra` da una parte e `rb` dall'altra."""
    dx, dz = b[0] - a[0], b[1] - a[1]; t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / (dx * dx + dz * dz), 0, 1); return np.hypot(x - a[0] - dx * t, z - a[1] - dz * t) - (ra + (rb - ra) * t)


def _quadro(x, z, a, b, r):
    """Un rettangolo con gli angoli tondi, nel piano."""
    u, w = np.abs(x) - a + r, np.abs(z) - b + r; return np.hypot(np.maximum(u, 0), np.maximum(w, 0)) + np.minimum(np.maximum(u, w), 0) - r


def _spenta(q):
    """La carta di una lanterna senza fiamma."""
    q[2] = np.where(q[2] == LUCE, CARNE, q[2]); return q


# ------------------------------------------------------------------ il letto vuoto
def _sagoma(x, z):
    """Chi ci dormiva, supino come tutti gli altri: le mani in grembo, dove teneva il lume, e un ginocchio piegato. La testa verso z-. Distanza nel piano dall'orlo del corpo."""
    d = _seg(x, z, (0, -0.92), (0, -0.74), 0.070, 0.076); piu = lambda q, k: fondi(d, q, k); d = piu(_seg(x, z, (-0.170, -0.655), (0.170, -0.655), 0.088, 0.088), 0.06)
    for s in (-1, 1):
        d = piu(_seg(x, z, (s * 0.090, -0.62), (s * 0.075, -0.26), 0.150, 0.096), 0.05); d = piu(_seg(x, z, (s * 0.075, -0.26), (s * 0.086, 0.0), 0.096, 0.122), 0.05)
        gomito = (s * 0.325, -0.30 - 0.03 * s); d = piu(_seg(x, z, (s * 0.225, -0.62), gomito, 0.068, 0.056), 0.04); d = piu(_seg(x, z, gomito, (s * 0.10, -0.13), 0.056, 0.044), 0.03)
    d = piu(_seg(x, z, (0.092, 0.0), (0.118, 0.47), 0.104, 0.070), 0.04); d = piu(_seg(x, z, (0.118, 0.47), (0.105, 0.90), 0.072, 0.048), 0.03); d = piu(_seg(x, z, (0.112, 0.95), (0.170, 1.05), 0.054, 0.046), 0.03)
    d = piu(_seg(x, z, (-0.092, 0.0), (-0.235, 0.43), 0.104, 0.072), 0.04); d = piu(_seg(x, z, (-0.235, 0.43), (-0.105, 0.83), 0.072, 0.048), 0.03); return piu(_seg(x, z, (-0.112, 0.87), (-0.185, 0.97), 0.054, 0.046), 0.03)


def _lingue(x, z, giri, seme, orlo=0.05):
    """La cera traboccata: macchie nel piano (x, z, raggio), col bordo a lobi. Rende quanto si è fuori."""
    d = np.full(len(x), 9.0)
    for a, b, r in giri:
        d = fondi(d, np.hypot(x - a, z - b) - r, 0.10)
    return d + orlo * _r2(x, z, 6.0, seme) + 0.6 * orlo * _r2(x, z, 13.0, seme + 1)


def letto_terra():
    """Nel pavimento della prima sala c'è un letto, scavato nella pietra e pieno di cera; e nella cera l'impronta di una persona, le pieghe del suo mantello, il segno della mano su cui si è tirata su.
    Il cuscino di pietra è consumato da mille anni di sonno. La lanterna è caduta lì accanto, spenta. È l'unico letto vuoto di tutta la Cripta. Mezza larghezza 1,10, mezza lunghezza 1,76."""
    vasca = lambda x, z: _quadro(x, z, 0.74, 1.40, 0.16)
    fuori = lambda x, z: _lingue(x, z, ((0.76, 1.30, 0.20), (0.90, 1.44, 0.16), (1.00, 1.24, 0.09), (-0.76, 0.40, 0.17), (-0.93, 0.50, 0.12), (-0.34, 1.42, 0.22), (-0.16, 1.55, 0.13), (0.78, -0.48, 0.12), (-0.76, -1.10, 0.13)), 41)
    def cera(x, z):
        """Fin dove arriva la cera."""
        d = _sagoma(x, z); w = np.interp(z, [-0.86, -0.72, -0.50, -0.10, 0.45, 0.95, 1.16], [0.10, 0.36, 0.46, 0.52, 0.58, 0.55, 0.30]); telo = np.hypot(np.maximum(np.abs(x + 0.02) - w + 0.05, 0), np.maximum(np.abs(z - 0.16) - 0.98, 0)) - 0.05 + 0.05 * _r2(x, z, 2.3, 5)
        v = vasca(x, z); y = -0.040 + 0.014 * _r2(x, z, 2.1, 3) + 0.024 * liscio(0.10, 0.0, -v); sotto = liscio(0.024, -0.016, telo)
        pieghe = np.cos((x * 1.0 + 0.10 * np.sin(z * 2.3 + 1.0)) * 40.0 / (0.55 + 0.45 * np.clip((z + 0.9) / 1.6, 0, 1)) + 2.2 * _r2(x, z, 1.7, 8)); y = y - sotto * (0.018 + 0.0080 * pieghe * liscio(0.0, 0.10, d)) + 0.011 * np.exp(-((telo - 0.028) / 0.020) ** 2)
        u = 1 - np.clip(-d / 0.115, 0, 1); y = y - 0.100 * np.sqrt(np.maximum(1 - u * u, 0)) + 0.014 * np.exp(-((d - 0.026) / 0.018) ** 2)                       # tondo in fondo come una schiena, col labbro in su dove la cera si è scostata
        y = y - 0.055 * np.exp(-(x / 0.19) ** 2 - ((z + 1.06) / 0.13) ** 2)
        palmo = np.minimum(_seg(x, z, (0.575, -0.30), (0.625, -0.33), 0.050, 0.044), np.min([_seg(x, z, (0.61 + 0.010 * k, -0.380 + 0.032 * k), (0.715, -0.430 + 0.046 * k), 0.0135, 0.0125) for k in range(4)], axis=0)); y = y - 0.030 * liscio(0.008, -0.018, palmo) + 0.008 * np.exp(-((palmo - 0.020) / 0.012) ** 2)
        o = fuori(x, z); sopra = FILO - 0.006 + 0.022 * np.sqrt(np.clip(-o / 0.05, 0, 1)) + 0.006 * _r2(x, z, 5.0, 44); k = liscio(-0.05, 0.03, v); return y * (1 - k) + sopra * k
    def fa(s):
        def cornice(p):
            x, y, z = p.T; v = vasca(x, z); bordo = _quadro(x, z, 1.32, 1.98, 0.03); alto = FILO - 0.012 * (_r2(x, z, 1.6, 2) + 0.5) - 0.034 * np.exp(-np.maximum(v, 0) / 0.045) - 0.022 * np.exp(-((v - 0.075) / 0.016) ** 2) - 0.022 * np.exp(-((v - 0.290) / 0.016) ** 2) - 0.030 * np.exp(-((_quadro(x, z, 1.10, 1.76, 0.03) + 0.012) / 0.016) ** 2)
            # lungo la cornice, palpebre chiuse: consumate dove si passa
            lungo = np.where(np.abs(x) > 0.80, z, x); largo = np.where(np.abs(x) > 0.80, np.sign(x) * (np.abs(x) - 0.74), np.sign(z) * (np.abs(z) - 1.40)); fuor = np.abs(largo) - 0.183; w = (np.mod(lungo + 0.17, 0.34) - 0.17); ang = (np.abs(x) > 0.78) & (np.abs(z) > 1.42); passa = 0.35 + 0.65 * liscio(-0.10, 0.25, _r2(x, z, 1.1, 9) + 0.1)
            arco = np.abs(fuor - 0.050 * (1 - (w / 0.125) ** 2) + 0.018) * 0.9; alto = alto - passa * np.where(ang, 0.0, 0.015 * np.exp(-(arco / 0.013) ** 2) * liscio(0.140, 0.120, np.abs(w)) + 0.012 * np.exp(-(np.hypot(w, fuor + 0.055) / 0.016) ** 2))
            return np.maximum(np.maximum((y - alto) * 0.85, -v), np.maximum(bordo, -0.30 - y))
        s.piu(cornice, (0, -0.08, 0), 2.5, 0, PIETRA)
        s.sca((0, -0.118, -1.085), (0.385, 0.122, 0.205), 0.065, 0, PIETRA, gira=giro(1, 1.5), onda=lambda p: 0.010 * _r2(p[:, 0], p[:, 2], 5.0, 4)); s.meno(lambda p: (np.linalg.norm((p - V(0.0, 0.066, -1.055)) / V(0.185, 0.125, 0.175), axis=1) - 1) * 0.125, (0, 0.03, -1.05), 0.30, 0.045)
        s.piu(lambda p: np.maximum((p[:, 1] - cera(p[:, 0], p[:, 2])) * 0.75, np.maximum(np.minimum(vasca(p[:, 0], p[:, 2]) - 0.03, fuori(p[:, 0], p[:, 2])), -0.30 - p[:, 1])), (0, -0.08, 0), 2.0, 0, CERA)
        s.ell((0.555, -0.044, 0.47), (0.160, 0.034, 0.270), 0.05, CERA, onda=lambda p: 0.008 * np.cos(p[:, 0] * 24 + p[:, 2] * 19))
    q = Scena(fa); b = (giro(1, -9) @ giro(0, -85), V(0.535, 0.062, 0.700), 1.55); q.sciolti.append(sposta(_spenta(D.lanterna_fatta(0.080, 0.165, "esa", lati=14)), b)); q.ombre.append(lambda s: s.metti(lambda g: D.lanterna(g, (0, 0, 0), 0.080, 0.165, "esa"), b, (0, 0.1, 0), 0.30))
    q.lumi.append((-1.15, 1.75, -1.55, 7.0, 0.22)); return q.fatta((-1.36, -0.215, -2.02), (1.36, 0.05, 2.02), 0.0165, 7600, lambda c, n: n[:, 1] > -0.35, luce=(0.010, 0.030, 0.08), passo_luce=0.030, butta=lambda c: c[:, 1] < -0.195)


# ------------------------------------------------------------------ i sette ceri
def conca():
    """In mezzo alla rotonda, una conca di pietra a filo del pavimento, colma di cera; e nella cera sette ceri in piedi, a mozziconi, ognuno consumato a modo suo. Sei bruciano. Il settimo è spento, e
    lo stoppino è ancora piegato dalla parte dove è uscito il fumo: era di chi si è alzato. Raggio 1,95."""
    g = np.random.RandomState(5); n = 11; tagli = np.sort((np.arange(n) + 0.5 + g.uniform(-0.24, 0.24, n)) * TAU / n); cala = g.uniform(0.0, 0.016, n) * (g.rand(n) > 0.35); ceri = [(0.06, 0.02, 0.50, 0.152), (-0.36, 0.17, 0.36, 0.132), (0.45, -0.20, 0.30, 0.122), (0.12, 0.50, 0.17, 0.138), (-0.17, -0.41, 0.25, 0.118), (-0.70, -0.22, 0.13, 0.126)]; spento = (0.66, 0.36, 0.26, 0.128)
    fuori = lambda x, z: _lingue(x, z, [(r * np.sin(a), r * np.cos(a), w) for a, r, w in ((0.62, 1.52, 0.24), (0.55, 1.72, 0.16), (0.76, 1.78, 0.10), (2.75, 1.50, 0.19), (2.62, 1.64, 0.10), (4.35, 1.52, 0.27), (4.22, 1.74, 0.17), (4.52, 1.80, 0.12), (5.45, 1.50, 0.14))], 61, 0.06)
    def lago(x, z):
        f = np.hypot(x, z) + 0.36 * _r2(x, z, 1.3, 7) + 0.10 * _r2(x, z, 4.0, 8); y = -0.012 + 0.010 * _r2(x, z, 2.4, 9)
        for r, h in ((0.74, 0.020), (1.02, 0.018), (1.30, 0.016)):
            y = y - h * liscio(r - 0.025, r + 0.035, f) + 0.008 * np.exp(-((f - r + 0.040) / 0.030) ** 2)
        k = liscio(1.42, 1.54, np.hypot(x, z)); sopra = FILO - 0.006 + 0.024 * np.sqrt(np.clip(-fuori(x, z) / 0.06, 0, 1)) + 0.006 * _r2(x, z, 5.0, 44); return (y + 0.022 * liscio(1.36, 1.50, np.hypot(x, z))) * (1 - k) + sopra * k
    def fa(s):
        def anello(p):
            x, y, z = p.T; R = np.hypot(x, z); a = np.mod(np.arctan2(x, z), TAU); j = np.searchsorted(tagli, a) % n; da = np.min(np.abs((a[:, None] - tagli[None] + np.pi) % TAU - np.pi), axis=1) * R
            alto = FILO - cala[j] - 0.010 * (_r2(x, z, 2.0, 3) + 0.5) - 0.050 * np.exp(-(da / 0.015) ** 2) - 0.055 * liscio(1.60, 1.47, R) - 0.020 * np.exp(-((R - 1.70) / 0.018) ** 2) - 0.034 * np.exp(-((R - 1.94) / 0.016) ** 2) - 0.012 * np.exp(-(da / 0.05) ** 2)
            return np.maximum(np.maximum((y - alto) * 0.85, 1.43 - R), np.maximum(R - 2.16, -0.17 - y))
        s.piu(anello, (0, -0.08, 0), 2.3, 0, PIETRA); s.piu(lambda p: np.maximum((p[:, 1] - lago(p[:, 0], p[:, 2])) * 0.8, np.maximum(np.minimum(np.hypot(p[:, 0], p[:, 2]) - 1.50, fuori(p[:, 0], p[:, 2])), -0.17 - p[:, 1])), (0, -0.05, 0), 2.1, 0, CERA)
    def stoppini(s):
        s.ell((0.0, -0.028, 0.05), (0.78, 0.040, 0.62), 0.0, CERA, onda=lambda p: 0.010 * np.cos(p[:, 0] * 15) * np.cos(p[:, 2] * 13))
        for j, (x, z, h, r) in enumerate(ceri):
            s.ell((x, -0.020, z), (r * 1.95, 0.036, r * 1.85), 0.05, CERA, onda=lambda p: 0.010 * np.cos(p[:, 0] * 31) * np.cos(p[:, 2] * 27)); D.candela(s, (x, -0.020, z), h, r, seme=j * 1.9 + 1, k=0.030)
        x, z, h, r = spento; s.ell((x, -0.020, z), (r * 1.85, 0.036, r * 1.95), 0.05, CERA, onda=lambda p: 0.010 * np.cos(p[:, 0] * 31) * np.cos(p[:, 2] * 27)); D.candela(s, (x, -0.020, z), h, r, seme=8.3, k=0.030, accesa=False); s.ell((x, h - 0.010, z), (r * 0.74, r * 0.46, r * 0.74), 0.012, togli=True)
    q = Scena(fa); q.ombre.append(stoppini); q.tardi.append(lambda tutto: [taglia(pelle(stoppini, (-1.06, -0.05, -0.76), (1.06, 0.64, 0.88), 0.0125, 6000, luce=(0.012, 0.035, 0.09)), lambda c: c[:, 1] > -0.034)])
    x, z, h, r = spento; q.sciolti.append(dito([(x, h - 0.075, z), (x + 0.004, h - 0.020, z), (x + 0.022, h + 0.018, z + 0.006), (x + 0.050, h + 0.022, z + 0.010)], [0.0085, 0.0080, 0.0070, 0.0050], VESTE, 6, 2)); q.sciolti[-1][4][:] = 0.12
    q.lumi += [(0.06, 0.63, 0.02, 4.4, 0.06), (-0.40, 0.47, 0.12, 2.6, 0.05), (0.42, 0.40, -0.16, 2.4, 0.05), (0.12, 0.28, 0.50, 1.8, 0.04)]; fuoco = [(x, h - 0.020, z, r) for x, z, h, r in ceri]
    c, l = q.fatta((-2.20, -0.11, -2.20), (2.20, 0.05, 2.20), 0.021, 4300, lambda c, n: n[:, 1] > -0.35, luce=(0.012, 0.035, 0.10), passo_luce=0.034, butta=lambda c: c[:, 1] < -0.098); l.fiammelle = [tuple(float(k) for k in f) for f in fuoco]; return c, l


# ------------------------------------------------------------------ l'orologio d'incenso
def orologio():
    """Nella Via dei Guardiani: un orologio d'incenso, di bronzo, murato fra le piastrelle. La polvere brucia lungo il canale e segna le ore del sonno; la brace si è fermata a un palmo dalla fine. In
    mezzo, dove passa la gente, il bronzo è consumato e i canali sono quasi colmi; nei solchi il verderame; un angolo si è rotto e se lo sono portato via: sotto c'è la malta. Mezza larghezza 2,48.
    La cenere è la «carne» della materia, l'incenso la «veste», la pietra attorno quella dell'ala."""
    P, G, r0 = 0.42, 0.100, 1.90; x0, x1, y0, y1 = -r0, r0, -r0, r0; pp = [(x0, y0)]
    while x1 - x0 > P * 0.6 and y1 - y0 > P * 0.6:
        pp.append((x1, y0)); y0 += P; pp.append((x1, y1)); x1 -= P; pp.append((x0, y1)); y1 -= P; pp.append((x0, y0)); x0 += P
    A = V(*pp[:-1]); D_ = V(*pp[1:]) - A; lung = np.linalg.norm(D_, axis=1); inizio = np.concatenate([[0], np.cumsum(lung)]); fine = inizio[-1] * 0.955
    def via(x, y):
        """Quanto è lontano il canale, e a che punto della sua lunghezza."""
        q = np.stack([x, y], 1)[:, None] - A[None]; k = np.clip((q * D_[None]).sum(2) / (lung ** 2), 0, 1); d = np.linalg.norm(q - k[:, :, None] * D_[None], axis=2); i = d.argmin(1); j = np.arange(len(x)); return d[j, i], inizio[i] + k[j, i] * lung[i]
    i = np.searchsorted(inizio, fine) - 1; brace = A[i] + D_[i] * (fine - inizio[i]) / lung[i]
    resta = lambda x, y: 2.30 + 0.30 * _r2(x, y, 1.5, 31) + 0.09 * _r2(x, y, 5.0, 32) - (x - y) / 1.41421                            # > 0: qui il bronzo c'è ancora (manca l'angolo x+, y-)
    passi = lambda x, y: np.exp(-(np.abs(x + 0.22 * np.sin(y * 1.1)) / 0.86) ** 3.5) * np.clip(0.80 + 0.7 * _r2(x, y, 1.4, 12), 0, 1)     # la strada di chi passa
    def bronzo(x, y):
        d, _ = via(x, y); m = np.maximum(np.abs(x), np.abs(y)); u = passi(x, y); largo = 0.012 + 0.034 * u; giu = 0.080 * liscio(G + largo, G - largo, d) * (1 - 0.40 * u) + 0.022 * u * liscio(0.0, 0.07, d - G) + 0.020 * np.exp(-((m - 2.12) / 0.022) ** 2) - 0.008 * np.exp(-((d - G - 0.026) / 0.016) ** 2) * (1 - u) + 0.014 * np.exp(-((m - 2.285) / 0.02) ** 2)
        for sx in (-1, 1):                                                               # negli angoli della cornice, una palpebra chiusa
            for sy in (-1, 1):
                a, w = (sx * x + sy * y) / 1.41421 - 3.02, (sx * x - sy * y) / 1.41421; giu = giu + 0.015 * np.exp(-((a - 1.6 * w * w) / 0.022) ** 2) * (np.abs(w) < 0.20)
        return FILO - 0.018 - giu - 0.010 * (_r2(x, y, 2.0, 8) + 0.5) - 0.006 * np.clip(_r2(x, y, 9.0, 9), 0, 1)
    def fa(s):
        def piastra(p):
            x, y, z = p.T; m = np.maximum(np.abs(x), np.abs(y)); return np.maximum(np.maximum((z - bronzo(x, y)) * 0.75, m - 2.31), np.maximum(-0.15 - z, np.clip(-resta(x, y), -0.05, 0.05)))
        s.piu(piastra, (0, 0, -0.1), 3.4, 0, METALLO)
        def attorno(p):
            """La cornice di pietra, a filo delle piastrelle, sbeccata; e la malta dove manca il bronzo."""
            x, y, z = p.T; m = np.maximum(np.abs(x), np.abs(y)); alto = FILO - 0.012 * (_r2(x, y, 2.6, 21) + 0.5) - 0.050 * liscio(0.10, 0.30, _r2(x, y, 3.3, 22)) * np.exp(-((m - 2.35) / 0.07) ** 2) - 0.030 * np.exp(-((m - 2.475) / 0.014) ** 2)
            malta = -0.090 + 0.044 * _r2(x, y, 3.0, 23) + 0.024 * _r2(x, y, 8.0, 24) - 0.050 * liscio(0.05, 0.35, resta(x, y)) * (m < 2.27); return np.maximum((z - np.where(m > 2.325, alto, malta)) * 0.6, np.maximum(m - 2.78, -0.17 - z))
        s.piu(attorno, (0, 0, -0.1), 4.1, 0, PIETRA)
        r = giro(2, 17); o = V(1.98, -1.94, 0)                                             # un pezzo che non si sono portati via: storto, affondato nella malta
        def scheggia(p):
            q = (p - o) @ r + V(1.60, -1.55, 0); x, y = q[:, 0], q[:, 1]; z = p[:, 2] - 0.05 * (p[:, 0] - o[0]) + 0.040; u, w = x - 1.60, y + 1.55; return np.maximum(np.maximum((z - bronzo(x, y)) * 0.75, np.maximum(np.maximum(u * 0.92 + w * 0.39 - 0.23, -u * 0.98 + w * 0.17 - 0.25), np.maximum(-w * 0.95 - u * 0.30 - 0.21, w * 0.80 - u * 0.60 - 0.24))), -0.16 - z)
        s.piu(scheggia, (1.98, -1.94, -0.06), 0.50, 0, METALLO)
        crepa = [(1.62, -1.66), (1.30, -1.42), (1.22, -1.08), (0.86, -0.80), (0.80, -0.46), (0.52, -0.26)]; s.cat([(x, y, -0.050) for x, y in crepa], [0.040, 0.034, 0.036, 0.030, 0.026, 0.012], 0.004, togli=True)
        def polvere(p, cenere):
            x, y, z = p.T; d, l = via(x, y); n = _r2(x, y, 7.0, 5); colmo = -0.052 - 0.9 * d * d - 0.016 * n if not cenere else -0.074 - 0.020 * n - 0.5 * d * d + 0.012 * passi(x, y); return np.maximum(np.maximum(np.maximum((z - colmo) * 0.8, d - G - 0.02), np.clip((l - fine) if cenere else (fine - l), -0.04, 0.04)), np.clip(0.03 - resta(x, y), -0.05, 0.05))     # (tagliato: una corsia e la vicina sono lontane lungo la via, non nello spazio)
        s.piu(lambda p: polvere(p, True), (0, 0, -0.08), 3.0, 0, CARNE); s.piu(lambda p: polvere(p, False), (0, 0, -0.08), 3.0, 0, VESTE); s.ell((brace[0], brace[1], -0.060), (0.080, 0.080, 0.026), 0, LUCE)
    q = Scena(fa); q.lumi.append((brace[0], brace[1], 0.10, 2.0, 0.05)); c, l = q.fatta((-2.80, -2.80, -0.14), (2.80, 2.80, 0.02), 0.029, 8200, lambda c, n: n[:, 2] > -0.3, luce=(0.010, 0.030, 0.07), passo_luce=0.04, butta=lambda c: c[:, 2] < -0.128)
    x, y = c[0][:, 0], c[0][:, 1]; me = (c[2] == METALLO) & (resta(x, y) > 0); d, _ = via(x, y); u = passi(x, y); fuori = liscio(G - 0.01, G + 0.03, d)
    c[5] = np.where(me, np.clip(0.20 + 0.22 * liscio(0.0, 0.08, d - G) + 0.75 * u * fuori, 0, 1), c[5]); c[4] = np.where(me, c[4] * (0.22 + 0.78 * fuori), c[4])            # consumato: chiaro; nei solchi: verde
    return _sdraia(tinte_lumi(c, [(brace[0], brace[1], 0, 1.0, 0.0)]), l)


# ------------------------------------------------------------------ la volta
CAMPO, ALZA = 20.6, 3.5                                   # quanto è larga e quanto si alza la volta delle sale; quella dei corridoi: 6,6 e 1,45 (sale_cripta.gd le stira)
CAMPO_C, ALZA_C = 6.6, 1.45
BUCO = 4.2                                                # quanto è fuori dal mezzo il buco nella volta
CAMPO_B, ALZA_B, OCCHIO_B = 20.0, 13.0, 2.6               # la cupola dell'ultima sala: dal muro all'anello in cima


def concio(c, mezzo, gira=None, smusso=0.045, m=PIETRA):
    """Una pietra squadrata: le facce scure, gli spigoli smussati chiari (è lì che si posa il filo di luce fredda: `filo` nello shader). 44 triangoli."""
    q = spigola(cassa((0, 0, 0), mezzo, m, None, smusso, 0.86, 0.30), 15); q[5] = np.where(np.sort(np.abs(q[1]), axis=1)[:, 1] > 0.30, 0.95, 0.30); return sposta(q, (UNO if gira is None else gira, V(*c), 1.0))


def _meta(mezza, alza, n, esp=0.62):
    """Mezzo arco a sesto acuto, dall'imposta al colmo: i punti che lo dividono in `n` conci uguali."""
    k = np.linspace(0, 1, 500) ** 2.2; x, y = mezza * (1 - k), alza * k ** esp; s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(y)))]); t = np.linspace(0, s[-1], n + 1); return np.stack([np.interp(t, s, x), np.interp(t, s, y)], 1)


def _nervo(mezza, alza, n, alto, fondo, seme, gocce, mensola=True, da=0.0, specchio=True, punti=None):
    """I conci di un arco, il tondino che gli corre sotto, le mensole che lo reggono, la cera che ne pende."""
    g = np.random.RandomState(seme); q = []; meta = _meta(mezza, alza, n) if punti is None else punti
    for sx in ((1, -1) if specchio else (1,)):
        p = meta * V(sx, 1); sotto = []
        for i in range(len(p) - 1):
            a, b = p[i], p[i + 1]; c = (a + b) / 2; v = b - a; ang = np.degrees(np.arctan2(v[1], v[0])) + g.uniform(-1.1, 1.1); q.append(concio((c[0], c[1] + g.uniform(-0.014, 0.014), g.uniform(-0.012, 0.012)), (np.hypot(*v) / 2 * 0.985, alto * g.uniform(0.96, 1.05), fondo * g.uniform(0.96, 1.04)), giro(2, ang), alto * 0.17))
        for i in range(len(p)):
            v = p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]; v = v / np.hypot(*v); w = V(v[1], -v[0]) * sx; w = w if w[1] < 0 or abs(w[1]) < 1e-6 else -w; sotto.append((p[i][0] + w[0] * alto * 1.10, p[i][1] + w[1] * alto * 1.10, 0.0))
        q.append(tubo(sotto, [alto * 0.42] * len(sotto), PIETRA, 6, 1, 0.8)); q[-1][5][:] = 0.62
        if mensola:                                                                       # la mensola: tre pietre che rientrano, e una goccia
            for k, (dx, y, a, b, c) in enumerate(((0.52, -0.16, 0.56, 0.17, 1.22), (0.40, -0.47, 0.43, 0.15, 0.98), (0.27, -0.74, 0.29, 0.13, 0.74))):
                q.append(concio((p[0][0] - sx * dx * alto * 2.2 + sx * 0.05, y * alto * 3.2, 0), (a * alto * 2.2, b * alto * 2.6, c * fondo), None, alto * 0.16))
    lunghi = [len(meta) - 1]; meta3 = lambda u: V(np.interp(u, np.linspace(0, 1, len(meta)), meta[:, 0]), np.interp(u, np.linspace(0, 1, len(meta)), meta[:, 1]), 0)
    for _ in range(gocce):
        p = meta3(da + (1 - da) * g.rand() ** 0.8) * V(g.choice((-1, 1)) if specchio else 1, 1, 1); l = alto * (0.9 + 5.0 * g.rand() ** 2.4); r = alto * g.uniform(0.13, 0.25); z = g.uniform(-0.6, 0.6) * fondo
        q.append(tubo([tuple(p + V(0, -alto * 0.95, z)), tuple(p + V(0, -alto * 1.3 - l * 0.35, z)), tuple(p + V(0.0, -alto * 1.3 - l * 0.85, z)), tuple(p + V(0, -alto * 1.3 - l, z))], [r * 1.9, r * 0.95, r * 0.75, r * 0.2], CERA, 5, 1))
    return q


def _nuda(pezzi, luce=(0.0, 0.0), lumi=()):
    """Una pelle fatta tutta a mano, senza cottura: la luce le arriva dal basso (`dal_basso`) e dal filo freddo sugli spigoli."""
    c = unite(*pezzi); n = len(c[0]); return c + [np.stack([np.full(n, luce[0]), np.full(n, luce[1])], 1)], Lumi(lumi)


def costola():
    """Una costola della volta: un arco a sesto acuto di pietre squadrate, nessuna dritta. Larga 20,6 e alta 3,5: si stira; y = 0 l'imposta."""
    q = _nervo(CAMPO / 2, ALZA, 12, 0.27, 0.32, 3, 13); q += [concio((0, ALZA + 0.02, 0), (0.44, 0.44, 0.46), giro(2, 45), 0.07), tornito((0, ALZA - 0.95, 0), [(0.0, 0.0), (0.02, 0.09), (0.12, 0.17), (0.22, 0.13), (0.27, 0.22), (0.36, 0.26)], METALLO, 10)]; return _nuda(q)


def costola_c():
    """Quella dei corridoi: larga 6,6 e alta 1,45."""
    q = _nervo(CAMPO_C / 2, ALZA_C, 5, 0.19, 0.24, 8, 6); q += [concio((0, ALZA_C + 0.02, 0), (0.29, 0.29, 0.31), giro(2, 45), 0.05)]; return _nuda(q)


def costola_alta():
    """Mezza costola della cupola dell'ultima sala: parte dal muro (x = 20, y = 0) e sale curva fino all'anello, tredici metri più su."""
    a = np.linspace(0, 1, 500); x = CAMPO_B - (CAMPO_B - OCCHIO_B + 0.3) * a ** 1.55; y = ALZA_B * (1 - (1 - a) ** 1.9); s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(y)))]); t = np.linspace(0, s[-1], 23); p = np.stack([np.interp(t, s, x), np.interp(t, s, y)], 1); return _nuda(_nervo(0, 0, 0, 0.36, 0.42, 5, 12, specchio=False, punti=p, da=0.1))


def anello_volta():
    """In cima alla cupola, l'anello di pietra dove le costole si chiudono; dentro, un cerchio di bronzo coi ganci. Raggio 2,9."""
    g = np.random.RandomState(6); q = []
    for i in range(16):
        a = np.degrees(i * TAU / 16); q.append(concio(giro(1, a) @ V(0, g.uniform(-0.03, 0.03), 2.92), (0.555, 0.42 * g.uniform(0.94, 1.06), 0.44), giro(1, a) @ giro(0, g.uniform(-3, 3)), 0.07))
    q += [tornito((0, -0.40, 0), [(-0.07, 2.42), (-0.07, 2.52), (0.07, 2.52), (0.07, 2.42), (-0.07, 2.42)], METALLO, 32)]; q[-1][5][:] = 0.8
    for i in range(8):                                                                    # gli uncini: gli stessi che tengono aperti gli occhi del gigante
        R = giro(1, 45 * i + 22); q.append(dito([tuple(R @ V(0, y, z)) for y, z in ((-0.45, 2.46), (-0.80, 2.42), (-1.08, 2.26), (-1.10, 2.00), (-0.90, 1.88))], [0.050, 0.046, 0.042, 0.034, 0.014], METALLO, 6, 2))
    return _nuda(q)


def _pelle_volta(nu, nz, buco=False):
    """La pelle fra due costole, larga 20,6 e lunga 8: si vede solo da sotto."""
    m = _meta(CAMPO / 2, ALZA, nu); a = np.concatenate([m, m[-2::-1] * V(-1, 1)]); z = np.linspace(-4.0, 4.0, nz + 1); w = np.sin(np.pi * np.linspace(0, 1, len(a))) ** 0.5; P = np.array([(x, y + 0.05 + 0.34 * k * (1 - (q / 4.0) ** 2), q) for (x, y), k in zip(a, w) for q in z]); nk = nz + 1; F = []
    for i in range(len(a) - 1):
        for j in range(nz):
            c = i * nk + j; F += [(c, c + 1, c + nk + 1), (c, c + nk + 1, c + nk)] if (i + j) % 2 else [(c, c + 1, c + nk), (c + 1, c + nk + 1, c + nk)]
    F = np.array(F, np.int64)
    if buco:                                                                              # le pietre che mancano
        c = P[F].mean(1); R = np.hypot(c[:, 0] - BUCO, c[:, 2]) - 1.18 - 0.55 * _r2(c[:, 0], c[:, 2], 1.6, 4); F = F[R > 0]; u = np.unique(F); nuovo = -np.ones(len(P), np.int64); nuovo[u] = np.arange(len(u)); P, F = P[u], nuovo[F]
    e = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); verso = (V(0, -2.0, 0) - P[F].mean(1) * V(1, 1, 0)); storti = (e * verso).sum(1) < 0; F[storti] = F[storti][:, ::-1]; e[storti] *= -1; N = np.zeros_like(P)
    for k in range(3):
        np.add.at(N, F[:, k], e)
    N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; n = len(P); return [P, N, np.full(n, PIETRA), F, 0.42 + 0.50 * (1 - np.abs(P[:, 2] / 4.0) ** 3), np.full(n, 0.20)]


def vela():
    """La volta murata a corsi (`conci` nello shader), fra una costola e la prossima: 20,6 per 8, y = 0 l'imposta. Si stira."""
    return _nuda([_pelle_volta(9, 4)])


def lunetta():
    """Il muro che chiude la volta alle due estremità della sala: guarda verso z+."""
    m = _meta(CAMPO / 2, ALZA, 9); a = np.concatenate([m, m[-2::-1] * V(-1, 1)]); P = np.array([(x, y + 0.12, 0.0) for x, y in a] + [(x, -0.02, 0.0) for x, _ in a]); k = len(a); F = np.array([f for i in range(k - 1) for f in ((i, i + 1, k + i), (i + 1, k + i + 1, k + i))], np.int64)
    e = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])[:, 2] < 0; F[e] = F[e][:, ::-1]; n = len(P); return _nuda([[P, np.tile(V(0, 0, 1), (n, 1)), np.full(n, PIETRA), F, np.concatenate([np.full(k, 0.45), np.full(k, 0.85)]), np.full(n, 0.20)]])


def _anelli(alto, n, r=0.060, grosso=0.0145, storta=0.0, seme=0):
    """Una catena appesa: gli anelli uno dentro l'altro, da y = `alto` in giù. Rende le pelli e dove finisce."""
    g = np.random.RandomState(seme); q = []; passo = r * 2 * 1.38 - grosso * 1.7; t = np.linspace(0, TAU, 9)
    for k in range(n):
        y = alto - (k + 0.5) * passo; x = storta * np.sin(k / n * np.pi); R = giro(1, 90 * (k % 2) + g.uniform(-14, 14)); q.append(tubo([tuple(R @ V(r * np.sin(w), 0, 0) + V(x, y + r * 1.38 * np.cos(w), 0)) for w in t], [grosso] * 9, METALLO, 4, 1, 0.8))
    return q, alto - n * passo


def _cola(p, l, r):
    p = V(*p); return tubo([tuple(p + V(0, r, 0)), tuple(p - V(0, l * 0.3, 0)), tuple(p - V(0, l * 0.8, 0)), tuple(p - V(0, l, 0))], [r * 1.5, r, r * 0.8, r * 0.25], CERA, 5, 1)


def catena_a():
    """Una catena che scende dalla volta, e in fondo una lanterna grande, spenta da chissà quando: la cera le è colata sul tetto. y = 0 il gancio; tre metri e mezzo."""
    q, y = _anelli(0.0, 15, 0.072, 0.017, seme=1); s = 3.3; q.append(sposta(_spenta(D.lanterna_fatta(0.080, 0.165, "esa", lati=12)), (giro(2, 3), V(0, y - 0.300 * s, 0), s))); g = np.random.RandomState(3); cima = y - 0.115 * s
    q.append(uovo((0.02, cima + 0.02, 0.0), (0.16, 0.055, 0.15), CERA, lati=9, fette=4))
    for a in (0.3, 1.5, 2.6, 4.1, 5.2):
        q.append(_cola((0.305 * np.sin(a), cima - 0.030, 0.305 * np.cos(a)), g.uniform(0.16, 0.46), g.uniform(0.018, 0.030)))
    return _nuda(q)


def catena_b():
    """Una catena più lunga, con una lanterna tonda, piccola, storta; e a metà un grumo di cera con uno stoppino morto."""
    q, y = _anelli(0.0, 21, 0.060, 0.0145, seme=5); s = 2.4; q.append(sposta(_spenta(D.lanterna_fatta(0.080, 0.165, "tonda", lati=16)), (giro(2, -9), V(0, y + 0.03, 0) - giro(2, -9) @ V(0, 0.272, 0) * s, s))); m = y * 0.52
    q += [uovo((0.0, m, 0.0), (0.085, 0.11, 0.08), CERA, lati=8, fette=5), _cola((0.05, m - 0.06, 0.03), 0.34, 0.022), _cola((-0.05, m - 0.06, -0.02), 0.20, 0.018), _cola((0.10, y - 0.42, 0.10), 0.26, 0.020)]; return _nuda(q)


def catena_c():
    """Nella Via dei Guardiani, una campana senza batacchio: qui nessuno suona l'ora di svegliarsi."""
    q, y = _anelli(0.0, 13, 0.072, 0.017, seme=9); q.append(tornito((0, y - 1.02, 0), [(0.0, 0.470), (0.03, 0.485), (0.07, 0.465), (0.10, 0.425), (0.13, 0.430), (0.16, 0.405), (0.42, 0.350), (0.45, 0.365), (0.48, 0.345), (0.72, 0.300), (0.84, 0.245), (0.92, 0.150), (0.95, 0.060), (1.06, 0.045), (1.06, 0.0)], METALLO, 18))
    q.append(tornito((0, y - 1.02, 0), [(0.72, 0.0), (0.70, 0.27), (0.10, 0.40), (0.0, 0.468)], METALLO, 14)); q[-1][4][:] = 0.12; g = np.random.RandomState(7)
    for a in (0.6, 1.9, 3.4, 4.6):
        q.append(_cola((0.470 * np.sin(a), y - 0.985, 0.470 * np.cos(a)), g.uniform(0.16, 0.42), g.uniform(0.018, 0.028)))
    return _nuda(q)


def _radicona(da, seme, rami=4, grossa=0.15):
    """Una radice che scende torcendosi, incerata: `da` = i punti. Rende le pelli."""
    g = np.random.RandomState(seme); n = len(da); r = [grossa * (1 - 0.90 * (i / (n - 1)) ** 0.8) for i in range(n)]; q = [dito(da, r, METALLO, 8, 3)]; da = [V(*p) for p in da]
    for _ in range(rami):
        i = g.randint(1, n - 2); a = da[i]; v = V(g.uniform(-1, 1), g.uniform(-0.9, -0.2), g.uniform(-1, 1)); v /= np.linalg.norm(v); l = g.uniform(0.45, 0.95); q.append(dito([tuple(a), tuple(a + v * l * 0.45 + V(0, -0.04, 0)), tuple(a + v * l * 0.8 + V(0, -0.22, 0)), tuple(a + v * l * 0.86 + V(0, -0.48, 0))], [r[i] * 0.55, r[i] * 0.38, r[i] * 0.24, 0.008], METALLO, 5, 2))
    for i in range(1, n - 1):                                                             # la cera ci si è avvolta: una manica qua e là, e le gocce
        if g.rand() < 0.75:
            a, b = da[i], da[i] + (da[i + 1] - da[i]) * g.uniform(0.35, 0.7); k = r[i] * 1.22 + 0.012; q.append(tubo([tuple(a + (b - a) * t) for t in (0, 0.12, 0.55, 0.92, 1.0)], [r[i] * 0.9, k, k * 0.93, k * 0.86, r[i + 1] * 0.8], CERA, 8, 1)); q.append(_cola(tuple(a + V(0.6 * k, -0.02, 0.6 * k)), g.uniform(0.25, 0.75), g.uniform(0.018, 0.034)))
    return q


def radice_volta():
    """Una radice che ha trovato la strada fra le pietre della volta e pende per quattro metri, incerata. y = 0 dove esce."""
    return _nuda(_radicona([(0.10, 0.55, 0.0), (0.02, 0.0, 0.04), (-0.16, -0.62, 0.12), (0.10, -1.28, -0.06), (-0.06, -2.02, 0.06), (0.14, -2.78, -0.04), (0.02, -3.45, 0.05), (0.08, -4.05, 0.0)], 4, 5))


def buco():
    """Il buco nella volta: due pietre sono cadute, ed è di lì che entra l'unico raggio della sala. Attorno le altre, smosse; una radice ci è passata e scende, incerata. Dentro, il chiaro di fuori.
    Raggio 1,2; y = 0 la pelle della volta."""
    g = np.random.RandomState(14); q = []
    for i in range(12):
        if i in (3, 4):
            continue                                                                      # le due che mancano
        a = 30.0 * i + g.uniform(-4, 4); R = 1.42 + g.uniform(-0.06, 0.10); q.append(concio(giro(1, a) @ V(0, g.uniform(-0.16, 0.02), R), (0.40 * g.uniform(0.86, 1.08), 0.25, 0.34 * g.uniform(0.9, 1.15)), giro(1, a + g.uniform(-7, 7)) @ giro(0, g.uniform(-13, 7)) @ giro(2, g.uniform(-7, 7)), 0.050))
    q += _radicona([(1.16, 0.70, 0.40), (0.98, 0.12, 0.34), (0.66, -0.40, 0.46), (0.86, -1.10, 0.22), (0.62, -1.85, 0.38), (0.78, -2.62, 0.24), (0.68, -3.30, 0.33)], 11, 4, 0.13); q += [dito([(-1.10, 0.5, -0.5), (-0.95, -0.05, -0.55), (-1.02, -0.55, -0.46), (-0.90, -1.05, -0.54)], [0.05, 0.04, 0.026, 0.008], METALLO, 6, 2), dito([(-0.4, 0.5, 1.15), (-0.45, -0.1, 1.02), (-0.36, -0.75, 1.06)], [0.045, 0.034, 0.008], METALLO, 5, 2)]
    for a, l in ((40, 0.5), (165, 0.8), (250, 0.35), (320, 0.6)):
        q.append(_cola(tuple(giro(1, a) @ V(0, -0.24, 1.22)), l, 0.034))
    n = 24; t = np.linspace(0, TAU, n, endpoint=False); cielo = np.array([(0, 0.62, 0)] + [(1.55 * np.sin(k), 0.62, 1.55 * np.cos(k)) for k in t]); F = np.array([(0, 1 + (i + 1) % n, 1 + i) for i in range(n)], np.int64); e = np.cross(cielo[F[:, 1]] - cielo[F[:, 0]], cielo[F[:, 2]] - cielo[F[:, 0]])[:, 1] > 0; F[e] = F[e][:, ::-1]
    c = unite(*q); mn, mx = (-2.1, -3.7, -2.1), (2.1, 0.7, 2.1); pietre = lambda s: s.piu(lambda p: np.maximum(np.abs(np.hypot(p[:, 0], p[:, 2]) - 1.45) - 0.34, np.abs(p[:, 1]) - 0.24), (0, 0, 0), 2.2, 0, PIETRA); l = [(0.0, 0.55, 0.0, 4.6, 0.7)]
    c = cuoci(c, pietre, l, mn, mx, 0.09, 24, 0.9); k = len(cielo); cielo = [cielo, np.tile(V(0, -1, 0), (k, 1)), np.full(k, LUCE), F, np.concatenate([[1.0], np.full(n, 0.15)]), np.full(k, 0.5), np.ones((k, 2)) * V(1, 0)]
    return [np.concatenate([c[i], cielo[i]]) if i != 3 else np.concatenate([c[3], cielo[3] + len(c[0])]) for i in range(7)], Lumi(l)


def vela_rotta():
    """La stessa pelle, col buco: da una parte, sennò il raggio che ne entra copre il volto sopra il varco di fronte."""
    return _nuda([_pelle_volta(20, 14, True)])


FORME = {"letto_terra": letto_terra, "conca": conca, "orologio": orologio, "costola": costola, "costola_c": costola_c, "costola_alta": costola_alta, "anello_volta": anello_volta, "vela": vela, "vela_rotta": vela_rotta, "lunetta": lunetta,
         "catena_a": catena_a, "catena_b": catena_b, "catena_c": catena_c, "radice_volta": radice_volta, "buco": buco}
_sotto = lambda y, d: [((0.0, y - d * 0.42, d), (0, y, 0)), ((d * 0.45, y - d * 0.30, d * 0.35), (0, y, 0))]
VISTE = {"letto_terra": [((0, 4.4, 5.6), (0, -0.1, 0.0)), ((1.3, 1.5, 2.7), (0.25, -0.05, 0.2)), ((0.0, 5.6, 0.3), (0, 0, 0))], "conca": [((0, 3.6, 7.4), (0, 0.1, 0)), ((0.9, 1.2, 2.4), (0.05, 0.15, 0)), ((0.0, 6.4, 0.3), (0, 0, 0))],
         "orologio": [((0, 4.6, 9.0), (0, 0, 0)), ((2.6, 1.7, 3.9), (1.2, 0, 1.0)), ((0.0, 7.0, 0.4), (0, 0, 0))], "costola": [((0, -3.0, 21.0), (0, 0.8, 0)), ((5.6, -1.6, 5.0), (3.6, 2.2, 0)), ((-7.6, -1.6, 5.4), (-9.6, 0.4, 0))], "costola_c": [((0, -1.6, 7.6), (0, 0.4, 0)), ((1.6, -0.8, 2.6), (1.0, 0.6, 0))],
         "costola_alta": [((6, 1.0, 30.0), (10, 6.0, 0)), ((14.0, -1.0, 8.0), (16.0, 3.4, 0))], "anello_volta": _sotto(0, 9.0), "vela": [((0, -6.0, 17.0), (0, 1.0, 0))], "vela_rotta": [((0, -6.0, 9.0), (0, 2.6, 0))], "lunetta": [((0, -2.0, 20.0), (0, 1.0, 0))],
         "catena_a": [((0, -1.8, 5.6), (0, -1.9, 0)), ((0.8, -2.9, 1.9), (0, -2.75, 0))], "catena_b": [((0, -1.8, 5.8), (0, -1.9, 0)), ((0.8, -3.2, 1.7), (0, -3.1, 0))], "catena_c": [((0, -1.8, 5.6), (0, -1.9, 0)), ((0.8, -3.3, 2.1), (0, -2.6, 0))],
         "radice_volta": [((0, -2.4, 6.6), (0, -1.8, 0)), ((1.0, -2.0, 2.4), (0, -1.6, 0))], "buco": [((0, -4.2, 5.2), (0, -0.9, 0)), ((1.6, -2.8, 3.0), (0, -0.2, 0)), ((0.2, -6.0, 0.6), (0, 0, 0))]}
