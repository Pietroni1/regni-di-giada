"""Pennelli per dipingere un'icona con i numeri: fondi, colpi di lama, saette, lingue di fuoco, fumo, sfere, faville. Li usa `icone_tecniche.py`.

Dal primo gennaio dipingono come il resto del gioco (stile antico): fondo scuro di cuoio e fuliggine, le cose vere illuminate di lato, e gli effetti sono **pennellate d'inchiostro rovente** (`brace`,
la stessa scala di `fx_pennello.gdshaderinc`): il corpo copre ed è scuro, il colore sta nelle setole, il chiaro solo sul filo. Prima erano raggi, aloni e stelline di luce sommata: insegne al neon.

La tela è un quadrato di `N` punti, le misure vanno da -1 a 1 con la y verso l'alto e gli angoli in gradi (0 a destra, 90 in alto). I colori sono quelli dello schermo
(da 0 a 1); la tela somma in luce lineare e alla fine torna ai colori dello schermo, con le luci più forti trattenute.
"""
import colorsys

import numpy as np
from PIL import Image

N = 384
_asse = (np.arange(N) + 0.5) / N * 2 - 1
X, Y = np.meshgrid(_asse, -_asse)
PX = 2.0 / N
BIANCO = (1.0, 1.0, 1.0)


def lin(c):
    return np.asarray(c, float) ** 2.2


def liscio(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def misto(a, b, t):
    return a + (b - a) * t


# ---------------------------------------------------------------- rumore
_tav = np.random.default_rng(7).random((8, 256, 256))


def rum(x, y, seme=0):
    t = _tav[int(seme) % 8]
    x = np.asarray(x, float) + 37.0 * seme
    y = np.asarray(y, float) + 11.0 * seme
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    f, g = x - i, y - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    a, b, c, d = t[j & 255, i & 255], t[j & 255, (i + 1) & 255], t[(j + 1) & 255, i & 255], t[(j + 1) & 255, (i + 1) & 255]
    return misto(misto(a, b, f), misto(c, d, f), g)


def fbm(x, y, seme=0, ottave=4):
    s, p, tot = 0.0, 0.5, 0.0
    for k in range(ottave):
        s = s + rum(x * 2 ** k, y * 2 ** k, seme + k) * p
        tot += p
        p *= 0.5
    return s / tot


def giro(x, y, gradi):
    c, s = np.cos(np.radians(gradi)), np.sin(np.radians(gradi))
    return x * c + y * s, -x * s + y * c


def quieta(c, cima=0.62):
    """Una tinta come la mescolerebbe chi dipinge a olio: freddi, verdi e viola scendono (accesi erano insegne), il bianco diventa osso, i caldi restano quelli che sono."""
    r, g, b = (float(v) for v in c)
    alto, basso = max(r, g, b), min(r, g, b)
    if alto <= 0.0:
        return (0.0, 0.0, 0.0)
    if (alto - basso) / alto < 0.14:
        return tuple(float(v) for v in np.array([0.95, 0.87, 0.72]) * alto)
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    if 58.0 < h * 360.0 < 345.0:
        # le tinte pastello in cima a una scala restano chiare, ma d'osso: l'occhio le deve ancora leggere come luce
        chiaro = max(0.0, 1.0 - s / 0.45)
        fredda = np.array(colorsys.hsv_to_rgb(h, s * 0.86, min(v, cima)))
        return tuple(float(q) for q in fredda * (1 - chiaro) + np.array([0.90, 0.84, 0.70]) * v * chiaro)
    if 30.0 < h * 360.0 <= 58.0 and s > 0.35:          # l'oro, scurito, diventava verde oliva: va verso la ruggine
        return tuple(float(q) for q in colorsys.hsv_to_rgb((30.0 + (h * 360.0 - 30.0) * 0.45) / 360.0, s, v))
    return (r, g, b)


def brace(col, t):
    """Quanto scotta → colore, già lineare: 0 inchiostro, 0,35 tizzone, 0,7 la sua tinta, 1 il filo rovente (crema sui freddi, arancio sui caldi)."""
    c = lin(quieta(col))
    grigio = float(c @ np.array([0.30, 0.59, 0.11]))
    s = np.maximum(misto(grigio, c, 1.12), 0.0)
    s = s * min(1.0, 0.30 / max(float(s @ np.array([0.30, 0.59, 0.11])), 1e-3), 0.72 / max(float(s.max()), 1e-3))
    caldo = float(liscio(0.05, 0.30, s[0] - s[2]))
    apice = misto(np.array([1.0, 0.89, 0.68]), np.array([1.0, 0.62, 0.27]), caldo)
    scala_ = np.stack([s * 0.05 + np.array([0.009, 0.007, 0.006]), s * 0.30, s, misto(s * 1.6, apice, 0.62) * 1.25])
    t = np.clip(t, 0, 1)
    return np.stack([np.interp(t, [0.0, 0.35, 0.70, 1.0], scala_[:, k]) for k in range(3)], -1)


def setole(x, seme=0):
    """Di traverso al tratto (`x` in setole): quanto inchiostro porta ognuna."""
    return rum(x, 0.5, seme) * 0.58 + rum(x * 2.7 + 5.0, 0.5, seme + 1) * 0.42


def scala(v, toni):
    """Un numero da 0 a 1 → un colore della scala (elenco di (quando, colore))."""
    q = np.array([a for a, _ in toni])
    c = np.array([lin(quieta(b, 0.80)) for _, b in toni])
    return np.stack([np.interp(v, q, c[:, k]) for k in range(3)], -1)


def distanza(punti):
    """Quanto dista ogni punto della tela da una spezzata, e a che punto della strada (0-1) è il più vicino."""
    p = np.asarray(punti, float)
    lung = np.hypot(*(p[1:] - p[:-1]).T)
    fatta = np.concatenate([[0], np.cumsum(lung)]) / max(lung.sum(), 1e-6)
    d, s = np.full((N, N), 9.0), np.zeros((N, N))
    for k in range(len(p) - 1):
        a, v = p[k], p[k + 1] - p[k]
        t = np.clip(((X - a[0]) * v[0] + (Y - a[1]) * v[1]) / max(v @ v, 1e-9), 0, 1)
        q = np.hypot(X - a[0] - t * v[0], Y - a[1] - t * v[1])
        vicino = q < d
        d = np.where(vicino, q, d)
        s = np.where(vicino, misto(fatta[k], fatta[k + 1], t), s)
    return d, s


def curva(a, b, piega=0.0, passi=24):
    """Un arco da `a` a `b` che si scosta di `piega` verso la sua sinistra."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = np.linspace(0, 1, passi)[:, None]
    v = b - a
    return a + v * t + np.array([-v[1], v[0]]) * (4 * piega * t * (1 - t))


class Tela:
    def __init__(self, dentro, fuori, fuoco=(0.0, 0.0), seme=1, pennellata=35.0, largo=1.35):
        """Il fondo: più chiaro attorno a `fuoco`, a pennellate larghe inclinate di `pennellata` gradi, scuro agli orli."""
        r = np.hypot(X - fuoco[0], Y - fuoco[1]) / largo
        u, v = giro(X, Y, pennellata)
        storto = fbm(X * 1.3, Y * 1.3, seme) - 0.5
        pel = fbm(u * 1.3 + storto * 2.0, v * 5.5 + storto * 3.0, seme + 1) - 0.5
        fine = fbm(u * 3.1 + storto * 3.0, v * 17.0 + storto * 5.0, seme + 3) - 0.5
        k = np.clip(1.0 - r + pel * 0.62 + storto * 0.35, 0, 1) ** 1.25
        # cuoio e fuliggine, con la tinta del tema appena sotto: il fondo non fa luce, la fanno le cose che ci stanno sopra
        cuoio = np.array([0.030, 0.021, 0.015])
        tinta = lin(quieta(dentro, 0.50)) * 0.46 + cuoio
        self.c = misto(lin(quieta(fuori, 0.10)) * 0.55 + cuoio * 0.30, tinta, k[..., None]) * (1.0 + 1.1 * fine * (0.4 + 0.6 * k))[..., None]
        self.c = np.maximum(self.c, 0) * (1.0 - 0.78 * liscio(0.62, 1.42, np.hypot(X, Y)))[..., None]
        self.seme = seme

    # ------------------------------------------------ come si posa il colore
    def sopra(self, col, a):
        """Colore coprente. `col`: un colore dello schermo, o una tela di colori già lineari."""
        c = col if isinstance(col, np.ndarray) and col.ndim == 3 else lin(col)
        self.c = self.c * (1 - a[..., None]) + c * a[..., None]

    def luce(self, col, k):
        self.c = self.c + (col if isinstance(col, np.ndarray) and col.ndim == 3 else lin(col)) * k[..., None]

    def buio(self, k):
        self.c = self.c * (1 - np.clip(k, 0, 1))[..., None]

    # ------------------------------------------------ luci
    def alone(self, x, y, r, col, forza=1.0, schiaccia=1.0, gira=0.0):
        """Il chiarore dietro alle cose: la luce di una brace su un fumo sporco, non una lampadina."""
        u, v = giro(X - x, Y - y, gira)
        q = np.hypot(u, v / schiaccia) / r
        n = fbm(u * 2.6 + 5, v * 7.0 + 3, 4)
        self.luce(quieta(col, 0.55), 0.34 * forza * np.exp(-q * q) * np.clip(0.35 + 1.3 * n - 0.25 * q, 0, 2))

    def raggi(self, x, y, col, forza=0.6, quanti=9, dentro=0.1, fuori=1.5, seme=0, sottili=0.5):
        """Pennellate del fondo che partono da un punto: mezzo tono più chiare o più scure, niente luce."""
        a = np.arctan2(Y - y, X - x)
        r = np.hypot(X - x, Y - y)
        n = rum(np.cos(a) * quanti * 0.5 + 9, np.sin(a) * quanti * 0.5 + 9, seme) * 0.55 + rum(np.cos(a) * quanti * 1.6 + 5, np.sin(a) * quanti * 1.6 + 5 + r * 1.5, seme + 1) * 0.45
        k = liscio(dentro * 0.4, dentro, r) * np.clip(1 - r / fuori, 0, 1) ** 0.8 * min(forza, 1.2)
        self.c = self.c * (1.0 + 1.0 * (n - 0.48) * k)[..., None]
        self.luce(quieta(col, 0.50), 0.045 * k * liscio(sottili, sottili + 0.22, n))

    def falce(self, cx, cy, r, a0, a1, larga, col, nucleo=BIANCO, schiaccia=1.0, gira=0.0, forza=1.0, seme=0, coda=0.65, piena=1.0, meta=None):
        """Il segno di un fendente: da `a0` a `a1` gradi, sottile dove comincia e largo dove la lama è adesso. Inchiostro tirato a setole che in coda si asciuga; il filo di fuori arde. `meta`: solo la
        parte 'dietro' (sopra l'asse) o 'davanti', per chi gira attorno a una figura."""
        x, y = giro(X - cx, Y - cy, gira)
        y = y / schiaccia
        rho = np.hypot(x, y)
        ang = np.degrees(np.arctan2(y, x))
        s = ((ang - a0) % 360) / (a1 - a0) if a1 > a0 else ((a0 - ang) % 360) / (a0 - a1)
        qui = s <= 1.0
        s = np.where(qui, s, 0.0)
        if meta:
            qui = qui & ((y > 0) if meta == 'dietro' else (y <= 0))
        lungo = abs(a1 - a0) / 60.0 * r
        r_ = r * (1 + 0.016 * (rum(s * lungo * 7.0, 0.5, seme + 2) - 0.5))
        w = np.maximum(larga * r * s ** coda * np.clip((1 - s) / 0.05, 0, 1) ** 0.5, 1e-4)
        d = np.clip((r_ - rho) / w, 0, 1)
        bordo = liscio(-1.5 * PX, 1.5 * PX, r_ - rho) * qui
        setola = setole(d * 8.0 + 0.9 * rum(s * lungo * 2.0, 0.5, seme), seme)
        macchia = fbm(s * lungo * 2.4 + 3, d * 3.4, seme + 3) - 0.5
        carico = 0.30 + 1.05 * s ** 0.55 - 0.80 * d + 0.85 * macchia
        segno = liscio(-0.06, 0.06, carico - setola * 0.85) * bordo * piena * liscio(1.0, 0.90, d)          # oltre la sua larghezza niente: sennò lo spicchio si riempiva fino al centro
        filo = liscio(0.17, 0.05, d) * bordo * liscio(0.04, 0.22, s) * piena
        caldo = np.maximum(filo * np.clip(0.45 + 0.60 * s ** 0.7, 0, 1), (0.12 + 0.66 * (1 - d) * (0.35 + 0.9 * setola)) * s ** 0.35) * min(forza, 1.05)
        self.buio(0.70 * np.exp(-np.maximum(rho - r_, 0) / 0.030) * qui * (rho > r_ - PX) * liscio(0.0, 0.15, s) * piena)          # fuori dal filo, una riga d'inchiostro
        self.luce(quieta(col, 0.55), 0.10 * forza * np.exp(-np.abs(rho - r) / (0.07 * r + 0.02)) * qui * s ** 0.5)
        self.sopra(brace(col, caldo), np.maximum(segno * 0.97, filo))

    def tratto(self, punti, da, a, col, nucleo=None, alone=0.5, forza=1.0, piena=1.0):
        """Una pennellata lungo una spezzata: larga `da` all'inizio e `a` in fondo."""
        d, s = distanza(punti)
        p = np.asarray(punti, float)
        lung = float(np.hypot(*(p[1:] - p[:-1]).T).sum())
        w = np.maximum(misto(da, a, s), 1e-4)
        arde = max(col) > 0.5
        if arde:
            w = w * (0.70 + 0.60 * rum(s * lung * 9.0, 0.5, 2))
        e = np.clip(d / w, 0, 1)
        dentro = liscio(1.0 * PX, -1.0 * PX, d - w)
        if arde:
            n = rum(s * lung * 7.0 + 3, e * 2.5, 5)
            caldo = 0.24 + 0.46 * (1 - e) * (0.5 + 0.9 * n) + (0.50 * liscio(0.55, 0.12, e) * liscio(0.18, 0.42, n) if nucleo is not None else 0.0)
            c = brace(col, caldo * min(forza, 1.05))
            self.buio(0.60 * min(alone * 1.6, 1.0) * np.exp(-np.maximum(d - w, 0) / 0.022) * piena)
            self.luce(quieta(col, 0.55), 0.10 * alone * forza * np.exp(-np.maximum(d - w, 0) / 0.055))
        else:          # una cosa, non un effetto: legno, corda, ferro
            c = lin(col)[None, None] * np.ones((N, N, 1)) * forza
            if nucleo is not None:
                c = misto(c, lin(nucleo) * forza, liscio(0.95, 0.25, e)[..., None])
            self.buio(0.55 * np.exp(-np.maximum(d - w, 0) / 0.030) * piena)
        self.sopra(c, dentro * piena)

    def saetta(self, p0, p1, col, seme=0, grossa=0.05, rami=2, storta=0.17, alone=1.0, nucleo=BIANCO, fine=0.12):
        """Un fulmine: si spezza a metà, poi a metà delle metà; largo dove nasce, a punta dove cade."""
        g = np.random.default_rng(1000 + seme)

        def strada(a, b, quante, forte):
            p = [np.asarray(a, float), np.asarray(b, float)]
            for _ in range(quante):
                q = [p[0]]
                for i in range(len(p) - 1):
                    v = p[i + 1] - p[i]
                    m = (p[i] + p[i + 1]) / 2 + np.array([-v[1], v[0]]) * g.uniform(0.45, 1.0) * forte * (1 if g.random() < 0.5 else -1)
                    q += [m, p[i + 1]]
                p = q
            return np.array(p)
        via = strada(p0, p1, 4, storta)
        for k in range(rami):
            i = int(len(via) * (0.25 + 0.5 * (k + g.random()) / max(rami, 1)))
            v = via[min(i + 3, len(via) - 1)] - via[i]
            lato = giro(v[0], v[1], g.uniform(30, 55) * (1 if g.random() < 0.5 else -1))
            ramo = strada(via[i], via[i] + np.array(lato) * g.uniform(1.0, 1.8), 3, storta)
            self.tratto(ramo, grossa * 0.46, 0.003, col, nucleo, alone * 0.5)
        d, s = distanza(via)
        self.luce(quieta(col, 0.55), alone * (0.16 * np.exp(-d / 0.06) + 0.05 * np.exp(-d / 0.22)))
        w = grossa * misto(1.0, fine, s ** 1.2) * (0.55 + 0.95 * rum(s * 21.0, 0.5, seme))
        n = rum(s * 47.0, d / 0.02, seme + 1)
        self.buio(0.88 * liscio(w * 2.0 + 0.030, w * 1.2, d))
        self.sopra(brace(col, 0.34 + 0.34 * liscio(1.3, 0.5, d / w) + 0.50 * liscio(0.62, 0.20, d / w) * liscio(0.10, 0.34, n)), liscio(PX, -PX, d - w * 1.25))

    def stella(self, x, y, r, col=BIANCO, nucleo=BIANCO, gira=0.0, forza=1.0, punte=4):
        """Il punto dove il ferro ha battuto: una scheggia rovente e cinque graffi di lunghezza diversa. (Era una stella a quattro punte, da biglietto d'auguri.)"""
        col = misto(np.array(quieta(col)), np.array([1.0, 0.52, 0.16]), 0.45)
        g = np.random.default_rng(int(abs(x * 71 + y * 37 + r * 13) * 100) + 5)
        an = g.uniform(0, 360)
        for k in range(5):
            b = np.radians(an + 72 * k + g.uniform(-22, 22) + gira)
            l = r * g.uniform(0.24, 0.62)
            v = np.array([np.cos(b), np.sin(b)])
            self.tratto([np.array([x, y]) + v * r * 0.05, np.array([x, y]) + v * l], 0.030 * r + 0.004, 0.002, col, nucleo, 0.35, forza)
        q = np.hypot(X - x, (Y - y) * 1.15) / (r * 0.13) * (1 + 0.7 * (rum(np.cos(np.arctan2(Y - y, X - x)) * 2.2 + 7, np.sin(np.arctan2(Y - y, X - x)) * 2.2 + 7, 3) - 0.5))
        self.sopra(brace(col, 1.15 - 0.70 * q), liscio(1.0, 0.82, q))

    def scintille(self, quante, x, y, r0, r1, col, seme=0, lunghe=0.10, larghe=0.012, da=0.0, a=360.0, nucleo=BIANCO):
        """Faville che scappano da un punto, allungate lungo la loro strada."""
        g = np.random.default_rng(2000 + seme)
        for _ in range(quante):
            an, r = np.radians(g.uniform(da, a)), misto(r0, r1, g.random() ** 0.8)
            v = np.array([np.cos(an), np.sin(an)])
            p = np.array([x, y]) + v * r
            l = lunghe * g.uniform(0.5, 1.4)
            self.tratto([p, p + v * l], 0.002, larghe * g.uniform(0.6, 1.3), misto(np.array(quieta(col)), np.array([1.0, 0.50, 0.16]), g.uniform(0.1, 0.6)), nucleo if g.random() < 0.4 else None, 0.25)

    def onda(self, x, y, r, largo, col, nucleo=None, schiaccia=1.0, gira=0.0, da=0.0, a=360.0, forza=1.0, piena=0.9):
        """Un anello (o un arco) tirato col pennello: a setole, più carico da una parte, rotto dove l'inchiostro finisce."""
        u, v = giro(X - x, Y - y, gira)
        v = v / schiaccia
        rho = np.hypot(u, v)
        an = np.arctan2(v, u)
        s = ((np.degrees(an) - da) % 360) / max(a - da, 1e-6)
        capo = np.ones((N, N)) if a - da >= 359.9 else liscio(0.0, 0.18, s) * liscio(1.0, 0.82, s) * (s <= 1.0)
        tondo = rum(np.cos(an) * 2.3 + 9, np.sin(an) * 2.3 + 9, 3)
        w = largo * 1.55 * (0.35 + 0.65 * capo) * (0.55 + 0.90 * tondo)
        d = (rho - r) / w
        setola = setole(d * 2.6 + 9 + tondo, 4)
        carico = 1.10 - 0.42 * np.abs(d) + (rum(np.cos(an) * 7 + 9, np.sin(an) * 7 + 9, 5) - 0.5) * 1.1 + (tondo - 0.5) * 0.8
        segno = liscio(-0.06, 0.06, carico - setola * 0.9) * liscio(1.0 + PX / largo, 1.0 - PX / largo, np.abs(d)) * capo
        caldo = 0.22 + 0.44 * (1 - np.clip(np.abs(d), 0, 1)) * (0.4 + 0.9 * setola) + (0.50 * liscio(0.30, 0.05, np.abs(d)) * liscio(0.35, 0.65, tondo) if nucleo is not None else 0.0)
        self.buio(0.50 * np.exp(-np.maximum(np.abs(rho - r) - w, 0) / 0.022) * capo * piena)
        self.luce(quieta(col, 0.55), 0.08 * forza * np.exp(-np.abs(rho - r) / (largo * 2.0)) * capo)
        self.sopra(brace(col, caldo * min(forza, 1.05)), segno * piena)

    # ------------------------------------------------ fuoco, fumo, acqua
    def lingua(self, x, y, alta, larga, gira=0.0, piega=0.0, seme=0, toni=None, a=1.0):
        """Una lingua di fuoco che parte da (x, y): tre punte diverse, il piede strappato, le setole che salgono (la stessa di `pn_fiamma` nel gioco). `gira`: 0 = verso l'alto."""
        toni = toni or [(0.0, (0.12, 0.01, 0.008)), (0.22, (0.50, 0.06, 0.02)), (0.50, (0.94, 0.30, 0.05)), (0.78, (1.0, 0.62, 0.18)), (1.0, (1.0, 0.90, 0.58))]
        u, v = giro(X - x, Y - y, gira)
        h = v / alta
        ok = (h > 0) & (h < 1)
        q = np.clip(h, 0, 1)
        k = u / (larga * 1.45) - piega * 1.3 * q ** 1.6
        n = rum(k * 1.7 + seme * 7.0 + 3, q * 2.6 - seme * 3.0, seme) * 0.62 + rum(k * 4.3 - seme * 5.0, q * 6.0, seme + 1) * 0.38
        k = k + (n - 0.5) * 1.05 * q + np.sin(seme * 1.7 + q * 5.2) * 0.14 * q
        d = np.full((N, N), -9.0)
        for c, al, la in ((-0.42, 0.56, 0.36), (0.04, 1.0, 0.46), (0.44, 0.72, 0.33)):
            al = min(1.0, al * (0.82 + 0.34 * float(rum(seme * 1.9 + c * 9.0, 0.5, 2))))
            d = np.maximum(d, np.where(q < al, 1 - np.abs(k - c * (1 - 0.35 * q)) / np.maximum(la * np.clip(1 - q / al, 0, 1) ** 0.72, 1e-3), -9.0))
        resta = d + (n - 0.56) * (0.42 + 0.75 * q)
        setola = rum(k * 6.5 + seme * 11.0, q * 2.0, seme + 2) * 0.58 + rum(k * 15.0 - seme * 4.0, q * 4.5, seme + 3) * 0.42
        tono = (0.14 + 0.52 * liscio(0.0, 0.6, resta) * (1 - 0.50 * q) + 0.66 * liscio(0.30, 0.95, d) * np.clip(1 - q * 1.15, 0, 1) ** 1.2 * liscio(0.34, 0.70, setola)) * (0.66 + 0.60 * setola)
        pieno = liscio(0.0, 0.10, resta) * liscio(0.0, 0.09, h - 0.08 * rum(k * 3.0 + seme, 0.5, 4)) * ok
        self.luce(quieta(toni[2][1], 0.55), 0.09 * a * np.exp(-np.maximum(-resta, 0) * 3.0) * ok)
        self.sopra(scala(np.clip(tono, 0, 1), toni), pieno * a)

    def fumo(self, sbuffi, chiaro, scuro, seme=0, a=1.0, orlo=None, luce=(-0.5, 0.75), morbido=0.55, grana=1.9):
        """Una massa di fumo fatta di sbuffi `(x, y, raggio)`: i bordi si arricciano, le pieghe restano in ombra, i dossi prendono la luce."""
        u = X + (fbm(X * 1.7, Y * 1.7, seme) - 0.5) * 0.30
        v = Y + (fbm(X * 1.7 + 7, Y * 1.7 + 3, seme + 1) - 0.5) * 0.30
        b, peso, tot = 0.0, 1.0, 0.0
        for k in range(4):                           # dossi tondi e pieghe strette
            b = b + peso * (1 - (1 - np.abs(2 * rum(u * grana * 2 ** k + 5, v * grana * 2 ** k + 9, seme + k) - 1)) ** 2)
            tot += peso
            peso *= 0.42
        b = b / tot
        d = np.full((N, N), -9.0)
        for x, y, r in sbuffi:
            d = np.logaddexp(d * 7, (1 - np.hypot(u - x, v - y) / r) * 7) / 7
        h = d + (b - 0.62) * 0.90
        hs = sfuma(h, 4.5)
        gy, gx = np.gradient(np.clip(hs, -0.2, 1.6), PX)
        gy = -gy
        s = 0.30
        q = np.sqrt((gx * s) ** 2 + (gy * s) ** 2 + 1)
        l = (-gx * s * luce[0] - gy * s * luce[1] + 0.45) / q
        c = misto(lin(quieta(scuro, 0.16)) * 0.6, lin(quieta(chiaro, 0.50)) * 0.42, liscio(-0.40, 1.0, l + (b - 0.62) * 0.7)[..., None])          # fumo di strada, non ovatta
        if orlo is not None:
            c = c + lin(quieta(orlo, 0.50)) * (liscio(0.75, 0.10, h) * liscio(-0.2, 0.8, l) * 0.22)[..., None]
        self.sopra(c, liscio(-0.04, morbido, h) ** 0.8 * a)

    def goccia(self, x, y, r, col, gira=0.0, lunga=2.1):
        """Una goccia con la punta in su, col riflesso."""
        u, v = giro(X - x, Y - y, gira)
        h = v / r
        largo = np.where(h < 0, np.sqrt(np.clip(1 - h * h, 0, 1)), np.clip(1 - h / lunga, 0, 1) ** 1.25 * (1 + 0.35 * np.clip(h, 0, 1)))
        d = np.abs(u / r) / np.maximum(largo, 1e-4)
        ok = (h > -1) & (h < lunga)
        a = liscio(1.0, 0.90, d) * ok
        tono = np.clip(0.42 + 0.30 * (-u / r) + 0.22 * h - 0.25 * d * d, 0, 1)
        tono = np.clip(tono + (fbm(u / r * 2.2 + 4, v / r * 3.4, 5) - 0.5) * 0.30, 0, 1)
        self.buio(0.65 * liscio(1.0 + 0.030 / r, 1.0, d) * ok)
        self.sopra(scala(tono, [(0.0, tuple(np.array(col) * 0.10)), (0.50, tuple(np.array(col) * 0.72)), (1.0, tuple(misto(np.array(col), np.array([1.0, 0.72, 0.5]), 0.30)))]), a)
        self.sopra((0.96, 0.78, 0.60), liscio(1.0, 0.4, np.hypot((u + r * 0.38) / (r * 0.11), (v - r * 0.10) / (r * 0.30))) * 0.62)

    def sfera(self, x, y, r, chiaro, medio, scuro, seme=0, orlo=None, macchie=0.5, luce=(-0.55, 0.62), riflesso=0.9):
        """Una palla dipinta: luce dall'alto a sinistra, nuvole dentro, un filo di luce all'orlo in ombra."""
        u, v = (X - x) / r, (Y - y) / r
        q = np.hypot(u, v)
        nz = np.sqrt(np.clip(1 - q * q, 0, 1))
        n = fbm(u * 1.7 / (nz + 0.55) + 3, v * 2.6 / (nz + 0.55) + 5, seme, 4) - 0.5
        l = u * luce[0] + v * luce[1] + nz * 0.55 + n * macchie
        c = scala(np.clip(l * 0.62 + 0.28, 0, 1), [(0.0, scuro), (0.5, medio), (1.0, chiaro)])
        if orlo is not None:
            c = c + lin(quieta(orlo, 0.55)) * (liscio(0.80, 1.0, q) * 0.45 * liscio(0.2, -0.7, u * luce[0] + v * luce[1]))[..., None]
        self.sopra(c, liscio(1 + PX / r, 1 - PX / r, q))
        if riflesso > 0:
            self.sopra((0.94, 0.84, 0.66), liscio(1.0, 0.1, np.hypot((u - luce[0] * 0.72) / 0.19, (v - luce[1] * 0.72) / 0.12)) * riflesso * 0.45)

    def vortice(self, x, y, r, col, nucleo=BIANCO, bracci=3, stretto=3.2, gira=0.0, schiaccia=1.0, piega=0.0, seme=0, forza=1.0, pieno=0.9, verso=1.0):
        """Bracci a spirale che si avvolgono verso il centro."""
        u, v = giro(X - x, Y - y, piega)
        v = v / schiaccia
        rho = np.hypot(u, v) / r
        th = np.arctan2(v, u) * verso
        n = fbm(rho * 6 + 2, th * 1.2 + 7, seme) - 0.5
        f = np.cos(bracci * th - stretto * bracci * np.log(np.maximum(rho, 0.02)) * 0.5 + np.radians(gira) + n * 1.6)
        i = liscio(-0.15, 0.95, f) * np.clip(1 - rho, 0, 1) ** 0.55
        k = setole(rho * 17.0 + th * 0.4, seme)
        self.sopra(brace(col, np.clip(0.14 + 0.62 * i * (0.4 + 0.9 * k) + 0.45 * i ** 4 * (1.15 - rho), 0, 1) * min(forza, 1.05)), liscio(0.10, 0.22, i - 0.35 * k * rho) * pieno * liscio(1.0, 0.92, rho))

    def crepa(self, p0, p1, col, seme=0, larga=0.022, storta=0.16, rami=2, alone=0.8, nucleo=(1.0, 0.95, 0.7)):
        """Una fenditura accesa: buia agli orli, ardente in mezzo."""
        g = np.random.default_rng(3000 + seme)
        p = [np.asarray(p0, float), np.asarray(p1, float)]
        for _ in range(4):
            q = [p[0]]
            for i in range(len(p) - 1):
                v = p[i + 1] - p[i]
                q += [(p[i] + p[i + 1]) / 2 + np.array([-v[1], v[0]]) * g.uniform(-1, 1) * storta, p[i + 1]]
            p = q
        p = np.array(p)
        d, s = distanza(p)
        w = larga * (1 - s * 0.85)
        self.buio(0.75 * liscio(w * 2.2 + 2 * PX, w, d))
        self.luce(quieta(col, 0.60), 0.28 * alone * np.exp(-d / 0.05) * (1 - 0.7 * s))
        self.sopra(brace(col, 0.55 + 0.50 * liscio(1, 0.2, d / np.maximum(w, 1e-4)) * rum(s * 19.0, 0.5, seme)), liscio(PX, -PX, d - w))
        for k in range(rami):
            i = int(len(p) * (0.2 + 0.5 * g.random()))
            v = p[-1] - p[0]
            lato = np.array(giro(v[0], v[1], g.uniform(25, 60) * (1 if g.random() < 0.5 else -1))) * g.uniform(0.25, 0.5)
            self.crepa(p[i], p[i] + lato, col, seme * 7 + k + 1, larga * 0.6, storta, 0, alone * 0.5, nucleo)

    # ------------------------------------------------ cose piccole dipinte
    def petalo(self, x, y, lungo, largo, gira=0.0, toni=None, piega=0.0, vena=0.35):
        """Un petalo (o una foglia, o una penna) che parte da (x, y); `toni` dalla base alla punta."""
        u, v = giro(X - x, Y - y, gira)
        h = v / lungo
        ok = (h > 0) & (h < 1)
        q = np.clip(h, 0.001, 0.999)
        w = largo * np.sin(np.pi * q ** 0.82) ** 0.80
        e = (u - piega * largo * 1.6 * q ** 1.7) / np.maximum(w, 1e-4)
        d = np.abs(e)
        a = liscio(1.0, 1.0 - 3 * PX / largo, d) * ok
        tono = np.clip(q * 0.75 + 0.30 * d ** 2 + 0.12 * e - vena * np.exp(-(d / 0.10) ** 2) * (1 - q) + (rum(e * 3 + gira, q * 1.5, 3) - 0.5) * 0.16, 0, 1)
        self.buio(0.55 * liscio(1.0 + 9 * PX / largo, 1.0, d) * ok)
        self.sopra(scala(tono, toni), a)

    def loto(self, x, y, r, toni, dietro=None, quanti=7, apre=78.0):
        """Un loto aperto visto di fianco: la fila di dietro, alta, e quella davanti, più bassa e aperta."""
        dietro = dietro or toni
        for k in sorted(range(quanti), key=lambda q: -abs(q - (quanti - 1) / 2)):
            a = (k / (quanti - 1) * 2 - 1) * apre
            self.petalo(x, y - 0.06 * r, r * (1.06 - 0.20 * abs(a) / apre), r * 0.25, -a, dietro, 0.10 * np.sign(a))
        for k in sorted(range(quanti - 2), key=lambda q: -abs(q - (quanti - 3) / 2)):
            a = (k / (quanti - 3) * 2 - 1) * (apre + 16)
            self.petalo(x, y - 0.12 * r, r * (0.74 + 0.10 * abs(a) / apre), r * 0.27, -a, toni, 0.14 * np.sign(a))

    def tornito(self, x, y, alto, profilo, toni, righe=(), luce=-0.42):
        """Una cosa tornita vista di fronte (campana, vaso): `profilo` = [(quota 0-1 dal basso, raggio)], `righe` = quote dei cordoni in rilievo."""
        h = (Y - (y - alto / 2)) / alto
        q = np.array(profilo, float)
        r = np.interp(np.clip(h, 0, 1), q[:, 0], q[:, 1])
        e = (X - x) / np.maximum(r, 1e-4)
        a = liscio(1.0, 1.0 - 3 * PX / max(q[:, 1].max(), 0.05), np.abs(e)) * liscio(-PX, PX, (Y - (y - alto / 2))) * liscio(PX, -PX, Y - (y + alto / 2))
        nz = np.sqrt(np.clip(1 - e * e, 0, 1))
        l = 0.18 + 0.62 * np.exp(-((e - luce) / 0.30) ** 2) + 0.30 * nz * 0.6 + 0.26 * np.exp(-((e - 0.86) / 0.10) ** 2)
        for z in righe:
            l = l + 0.26 * np.exp(-((h - z) / 0.018) ** 2) - 0.24 * np.exp(-((h - z + 0.035) / 0.018) ** 2)
        self.buio(0.6 * liscio(1.0 + 0.10 / max(q[:, 1].max(), 0.05), 1.0, np.abs(e)) * (h > -0.03) * (h < 1.03))
        self.sopra(scala(np.clip(l + (fbm(X * 7, Y * 7, 3) - 0.5) * 0.18, 0, 1), toni), a)

    def occhio(self, x, y, largo, iride, scuro, gira=0.0, fessura=0.14, palpebra=None):
        """Un occhio che brilla: l'iride a raggi, la pupilla a fessura, la palpebra affilata. `iride` e `scuro`: i colori del cerchio e del suo orlo."""
        u, v = giro(X - x, Y - y, gira)
        u, v = u / largo, v / largo
        sopra_ = 0.44 * np.clip(1 - np.abs(u) ** 1.8, 0, 1) ** 0.9 + 0.05 * u
        sotto_ = -0.30 * np.clip(1 - np.abs(u) ** 2.2, 0, 1)
        e = np.minimum(sopra_ - v, v - sotto_)
        dentro = liscio(-0.012, 0.012, e) * (np.abs(u) < 1)
        self.buio(0.85 * liscio(-0.20, 0.0, e) * (np.abs(u) < 1.12))
        self.sopra(palpebra or (0.03, 0.01, 0.02), liscio(-0.10, -0.06, e) * (np.abs(u) < 1.02) * 0.9)
        r = np.hypot(u, v - 0.05)
        a = np.arctan2(v - 0.05, u)
        fibre = rum(np.cos(a) * 9 + 9, np.sin(a) * 9 + 9, 2) * 0.6 + rum(np.cos(a) * 21 + 9, np.sin(a) * 21 + 9, 3) * 0.4
        t = np.clip(1 - r / 0.62 + (fibre - 0.5) * 0.45, 0, 1)
        c = scala(t, [(0, tuple(np.asarray(scuro) * 0.5)), (0.25, scuro), (0.6, iride), (1, (1.0, 0.98, 0.82))])
        c = c * (0.45 + 0.55 * liscio(0.42, 0.05, v))[..., None]          # la palpebra di sopra fa ombra
        self.sopra(c, dentro)
        self.sopra((0.01, 0.0, 0.01), liscio(1.0, 0.86, np.hypot(u / fessura, (v - 0.05) / 0.40)) * dentro)
        self.sopra((0.98, 0.88, 0.66), liscio(1.0, 0.4, np.hypot((u + 0.17) / 0.055, (v - 0.20) / 0.042)) * dentro * 0.8)
        return dentro

    def teschio(self, x, y, r, toni, occhi=(1.0, 0.25, 0.15), gira=0.0):
        """Un teschio visto di fronte, con la luce dall'alto a sinistra e le occhiaie accese."""
        u, v = giro(X - x, Y - y, gira)
        u, v = u / r, v / r
        testa = 1 - np.hypot(u / 0.80, (v - 0.16) / 0.78)
        zigomi = 1 - np.maximum(np.abs(u) / 0.66, np.abs(v + 0.34) / 0.26)
        mento = 1 - np.maximum(np.abs(u) / (0.42 + 0.10 * np.clip(-v - 0.4, 0, 1)), np.abs(v + 0.68) / 0.30)
        d = np.maximum(testa, np.maximum(zigomi, mento))
        a = liscio(0.0, 0.05, d)
        nz = np.clip(testa * 1.5, 0, 1) ** 0.5
        l = 0.30 + 0.46 * nz * (0.5 + 0.5 * np.clip(-u * 0.8 + v * 0.7, -1, 1)) + 0.18 * liscio(-1.0, 0.4, v) + (fbm(u * 3, v * 3, 4) - 0.5) * 0.22
        l = l - 0.30 * liscio(0.34, 0.60, np.abs(u)) * liscio(0.0, -0.4, v)
        self.buio(0.7 * liscio(-0.10, 0.02, d))
        self.sopra(scala(np.clip(l, 0, 1), toni), a)
        nero = tuple(np.asarray(lin(toni[0][1])) ** (1 / 2.2) * 0.25)
        for q in (-1, 1):
            o = np.hypot((u - q * 0.34 + q * 0.10 * (v - 0.02)) / 0.235, (v + 0.02) / 0.22)
            self.sopra(nero, liscio(1.0, 0.86, o))
            if occhi is not None:
                self.luce(quieta(occhi), 0.55 * np.exp(-(np.hypot(u - q * 0.33, v + 0.02) / 0.11) ** 2))
                self.sopra(brace(occhi, 1.1 - 0.6 * np.hypot(u - q * 0.33, v + 0.02) / 0.07), liscio(1.0, 0.6, np.hypot(u - q * 0.33, v + 0.02) / 0.07))
        self.sopra(nero, liscio(1.0, 0.8, np.maximum(np.abs(u) / (0.11 * np.clip((0.02 - v - 0.18) / 0.22, 0.02, 1)), np.abs(v + 0.32) / 0.12)))
        for k in range(-3, 4):
            self.sopra(nero, liscio(0.032, 0.016, np.abs(u - k * 0.125)) * liscio(-0.98, -0.90, v) * liscio(-0.56, -0.62, v) * 0.85 * a)
        self.sopra(nero, liscio(0.030, 0.012, np.abs(v + 0.76)) * (np.abs(u) < 0.40) * 0.8 * a)

    def legno(self, p0, p1, r, toni):
        """Un tronchetto: scuro sotto, chiaro sopra, con la venatura per il lungo."""
        d, s = distanza([p0, p1])
        v = np.array(p1, float) - np.array(p0, float)
        n = np.array([-v[1], v[0]]) / np.hypot(*v)
        if n[1] < 0:
            n = -n
        e = ((X - p0[0]) * n[0] + (Y - p0[1]) * n[1]) / r
        self.buio(0.6 * liscio(r + 0.035, r, d))
        self.sopra(scala(np.clip(0.42 + 0.40 * e + (rum(s * 9, e * 5, 2) - 0.5) * 0.5, 0, 1), toni), liscio(PX, -PX, d - r))

    def lanterna(self, x, y, r):
        """Una lanterna di ferro con la fiammella dentro, quadrata, come quelle del corteo."""
        u, v = np.abs(X - x) / (r * 0.72), np.abs(Y - y) / r
        d = np.maximum(u, v)
        self.alone(x, y, r * 2.6, (1.0, 0.56, 0.18), 1.1)
        self.sopra((0.045, 0.035, 0.025), liscio(1.30, 1.18, d))
        fiamma = np.exp(-(((X - x) / (r * 0.34)) ** 2 + ((Y - y + r * 0.15) / (r * 0.62)) ** 2))
        self.sopra(scala(np.clip(0.34 + 0.75 * fiamma, 0, 1), [(0.0, (0.20, 0.07, 0.02)), (0.45, (0.72, 0.34, 0.09)), (1.0, (1.0, 0.86, 0.50))]), liscio(0.94, 0.84, d) * liscio(0.06, 0.14, u))

    def ferro(self, x=-0.72, y=-0.70, r=0.175):
        """Il ferro di cavallo, consumato, delle tecniche che si usano in sella."""
        u, v = X - x, Y - y
        a = np.degrees(np.arctan2(v, u))
        s = ((a + 58) % 360) / 296.0
        rho = np.hypot(u, v * 0.88)
        gamba = r * (1.0 - 0.16 * liscio(0.16, 0.0, np.minimum(s, 1 - s)))
        d = np.abs(rho - gamba) / (r * 0.30)
        qui = s <= 1.0
        self.buio(0.62 * liscio(r * 1.9, r * 1.0, np.hypot(u, v)))
        self.buio(0.88 * liscio(1.9, 1.25, d) * qui)
        self.sopra(scala(np.clip(0.55 + 0.30 * (v / r) - 0.25 * (rho - gamba) / (r * 0.30), 0, 1), [(0, (0.20, 0.11, 0.05)), (0.5, (0.62, 0.42, 0.20)), (1, (0.94, 0.78, 0.50))]), liscio(1.0, 0.80, d) * qui)
        for g in (-18, 36, 90, 144, 198):
            c, q = np.cos(np.radians(g)) * r, np.sin(np.radians(g)) * r / 0.88
            self.sopra((0.22, 0.10, 0.03), liscio(r * 0.10, r * 0.06, np.hypot(u - c, v - q)))

    # ------------------------------------------------ i pezzi fotografati nel gioco
    def pezzo(self, im, x=0.0, y=0.0, alto=1.6, gira=0.0, specchia=False, toni=None, chiaro=1.0, colore=1.0, bordo=0.75, filo=None, a=1.0, taglia=None, largo=None, forte=1.0, svela=None):
        """Posa un ritratto (`toni`: ridipinto con una scala di colori secondo la luce). `filo`: il colore del bagliore attorno alla sagoma, `forte` quanto. `svela`: una maschera
        della tela (da 0 a 1) che ne lascia vedere solo una parte."""
        q = np.asarray(im.convert('RGBA'), float) / 255.0
        ys, xs = np.nonzero(q[..., 3] > 0.03)
        q = q[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        if taglia:                                   # solo una parte, in frazioni del ritratto (x0, y0, x1, y1; y dall'alto)
            hh, ww = q.shape[:2]
            q = q[int(hh * taglia[1]):int(hh * taglia[3]), int(ww * taglia[0]):int(ww * taglia[2])]
        if specchia:
            q = q[:, ::-1]
        hh, ww = q.shape[:2]
        k = (alto if largo is None else largo * hh / ww) / 2 * N / hh
        ca, sa = np.cos(np.radians(gira)), np.sin(np.radians(gira))
        # dalla tela al ritratto: si toglie il posto, si raddrizza, si riscala; le figure molto grandi prima si rimpiccioliscono
        canali = [Image.fromarray(q[..., c].astype(np.float32)) for c in range(4)]
        if k < 0.7:
            nw, nh = max(1, int(round(ww * k))), max(1, int(round(hh * k)))
            canali = [c.resize((nw, nh), Image.LANCZOS) for c in canali]
            ww, hh, k = nw, nh, 1.0
        cx, cy = (x + 1) / 2 * N, (1 - y) / 2 * N
        m = (ca / k, -sa / k, ww / 2 - (ca * cx - sa * cy) / k, sa / k, ca / k, hh / 2 - (sa * cx + ca * cy) / k)
        z = np.stack([np.asarray(c.transform((N, N), Image.AFFINE, m, Image.BICUBIC)) for c in canali], -1)
        al = np.clip(z[..., 3], 0, 1)
        if svela is not None:
            al = al * svela
        col = np.clip(z[..., :3] / np.maximum(al, 0.02)[..., None], 0, 1)
        l = col @ np.array([0.299, 0.587, 0.114])
        if toni:          # ridipinta: la luce liscia delle fotografie si rompe in pennellate, sennò è una statuina di plastica
            c = scala(np.clip(l * chiaro + (fbm(X * 4.0 + Y * 1.5 + 7, Y * 10.0 - X * 3.0 + 3, 8) - 0.5) * 0.34 * liscio(0.1, 0.5, l), 0, 1), toni)
        else:
            c = lin(np.clip(l[..., None] + (col - l[..., None]) * colore, 0, 1)) * chiaro
            m = c.max(-1, keepdims=True)          # i bianchi della fotografia diventano osso e ferro lavorato
            c = c * np.where(m > 0.40, 0.40 + 0.28 * (1 - np.exp(-(m - 0.40) / 0.28)), m) / np.maximum(m, 1e-6) * misto(np.ones(3), np.array([1.0, 0.93, 0.80]), liscio(0.30, 0.75, m))
        if filo is not None:          # dietro, un chiarore sporco che stacca la sagoma dal fondo
            n = fbm(X * 3.0 + 5, Y * 6.0 + 2, 6)
            self.luce(quieta(filo, 0.50), forte * a * 0.20 * sfuma(al, 22) * np.clip(0.3 + 1.4 * n, 0, 2))
        if bordo > 0:
            self.buio(np.clip(sfuma(al, 3.0) * 1.7, 0, 1) * bordo * a)
        if filo is not None:          # e sull'orlo di lassù, a sinistra, il filo di luce che prenderebbe davvero
            m = 4
            giu = np.zeros_like(al)
            giu[m:, m:] = al[:-m, :-m]
            orlo = np.clip(al - giu, 0, 1) * al * (0.35 + 0.9 * rum(X * 9, Y * 9, 2))
            c = c + lin(quieta(filo, 0.70)) * (orlo * 0.42 * min(forte, 1.3))[..., None]
        self.sopra(c, al * a)
        return al

    # ------------------------------------------------ alla fine
    def finita(self, contrasto=0.18):
        c = np.maximum(self.c, 0)
        # le luci si trattengono senza perdere il colore: si comprime la più forte e le altre la seguono
        m = c.max(-1, keepdims=True)
        f = np.where(m > 0.7, 0.7 + 0.42 * (1 - np.exp(-(m - 0.7) / 0.42)), m)
        c = c * f / np.maximum(m, 1e-6)
        c = c + (np.maximum(m - 1.0, 0) * 0.16)                    # e quello che brucia davvero va verso il bianco
        c = np.clip(c, 0, 1) ** (1 / 2.2)
        c = c * (1 - contrasto) + contrasto * c * c * (3 - 2 * c)
        return np.clip(c, 0, 1)


def sfuma(q, r):
    """Sfumatura gaussiana, un asse alla volta (Pillow non sfuma i numeri con la virgola)."""
    t = np.arange(-int(r * 2.6), int(r * 2.6) + 1)
    g = np.exp(-t * t / (2.0 * r * r))
    g /= g.sum()
    k = len(g) // 2
    for asse in (0, 1):
        z = np.moveaxis(q, asse, -1)
        z = np.pad(z, [(0, 0)] * (z.ndim - 1) + [(k, k)], mode='constant')
        n = z.shape[-1]
        f = np.fft.irfft(np.fft.rfft(z, n) * np.fft.rfft(g, n), n)
        q = np.moveaxis(f[..., 2 * k:], -1, asse)
    return q


def pennella(c, r=3):
    """Kuwahara: ogni punto prende il colore del vicinato più uniforme fra i quattro attorno. Toglie la grana e lascia i bordi netti, come una pennellata."""
    l = c @ np.array([0.299, 0.587, 0.114])
    q = r + 1
    best, fuori = None, None
    p = np.pad(c, [(r, r), (r, r), (0, 0)], mode='edge')
    pl = np.pad(l, r, mode='edge')

    def medie(z):
        s = np.zeros((z.shape[0] + 1, z.shape[1] + 1) + z.shape[2:])
        s[1:, 1:] = np.cumsum(np.cumsum(z, 0), 1)
        return (s[q:, q:] - s[:-q, q:] - s[q:, :-q] + s[:-q, :-q]) / (q * q)
    mc, ml, mq = medie(p), medie(pl), medie(pl * pl)
    var = mq - ml * ml
    h, w = l.shape
    for dy in (0, r):
        for dx in (0, r):
            v = var[dy:dy + h, dx:dx + w]
            m = mc[dy:dy + h, dx:dx + w]
            if best is None:
                best, fuori = v, m
            else:
                meno = v < best
                best = np.where(meno, v, best)
                fuori = np.where(meno[..., None], m, fuori)
    return fuori
