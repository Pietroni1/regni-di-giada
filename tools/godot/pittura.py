"""Pennelli per dipingere un'icona con i numeri: fondi, falci di luce, saette, lingue di fuoco, fumo, sfere, stelle. Li usa `icone_tecniche.py`.

La tela è un quadrato di `N` punti, le misure vanno da -1 a 1 con la y verso l'alto e gli angoli in gradi (0 a destra, 90 in alto). I colori sono quelli dello schermo
(da 0 a 1); la tela somma in luce lineare e alla fine torna ai colori dello schermo, con le luci più forti trattenute.
"""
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


def scala(v, toni):
    """Un numero da 0 a 1 → un colore della scala (elenco di (quando, colore))."""
    q = np.array([a for a, _ in toni])
    c = np.array([lin(b) for _, b in toni])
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
        k = np.clip(1.0 - r + pel * 0.42 + storto * 0.35, 0, 1) ** 1.25
        self.c = misto(lin(fuori), lin(dentro) * 0.62, k[..., None])
        self.c = self.c * (1.0 - 0.72 * liscio(0.62, 1.42, np.hypot(X, Y)))[..., None]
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
        u, v = giro(X - x, Y - y, gira)
        self.luce(col, forza * np.exp(-(u * u + (v / schiaccia) ** 2) / (r * r)))

    def raggi(self, x, y, col, forza=0.6, quanti=9, dentro=0.1, fuori=1.5, seme=0, sottili=0.5):
        a = np.arctan2(Y - y, X - x)
        r = np.hypot(X - x, Y - y)
        n = rum(np.cos(a) * quanti * 0.5 + 9, np.sin(a) * quanti * 0.5 + 9, seme) * 0.65 + rum(np.cos(a) * quanti * 1.6 + 5, np.sin(a) * quanti * 1.6 + 5, seme + 1) * 0.35
        self.luce(col, forza * liscio(sottili, sottili + 0.22, n) * liscio(dentro * 0.4, dentro, r) * np.clip(1 - r / fuori, 0, 1) ** 1.2)

    def falce(self, cx, cy, r, a0, a1, larga, col, nucleo=BIANCO, schiaccia=1.0, gira=0.0, forza=1.0, seme=0, coda=0.65, piena=1.0, meta=None):
        """Il segno di un fendente: da `a0` a `a1` gradi, sottile dove comincia e largo dove la lama è adesso; il filo di fuori è netto e arde. `meta`: solo la parte
        'dietro' (sopra l'asse) o 'davanti', per chi gira attorno a una figura."""
        x, y = giro(X - cx, Y - cy, gira)
        y = y / schiaccia
        rho = np.hypot(x, y)
        ang = np.degrees(np.arctan2(y, x))
        s = ((ang - a0) % 360) / (a1 - a0) if a1 > a0 else ((a0 - ang) % 360) / (a0 - a1)
        qui = s <= 1.0
        s = np.where(qui, s, 0.0)
        if meta:
            qui = qui & ((y > 0) if meta == 'dietro' else (y <= 0))
        w = np.maximum(larga * r * s ** coda * np.clip((1 - s) / 0.07, 0, 1) ** 0.5, 1e-4)
        d = (r - rho) / w
        bordo = liscio(-1.2 * PX, 1.2 * PX, r - rho) * qui
        d = np.clip(d, 0, 1)
        strie = rum(s * 2.2 + 4, d * 9.0, seme) * 0.62 + rum(s * 5.0, d * 24.0, seme + 1) * 0.38
        # dal filo che arde, al colore pieno, a un'ombra dello stesso colore che si sfilaccia
        q = np.clip(d + (strie - 0.5) * 0.55 * liscio(0.05, 0.5, d), 0, 1)
        scuro, medio = np.asarray(col) * 0.42, misto(np.asarray(col), np.asarray(nucleo), 0.45)
        c = scala(q, [(0.0, nucleo), (0.13, nucleo), (0.30, tuple(medio)), (0.58, col), (1.0, tuple(scuro))]) * (0.75 + 0.55 * s ** 0.7)[..., None] * forza
        a = np.clip((1.0 - q) * 1.9, 0, 1) * np.clip(0.30 + 1.3 * s ** 0.7, 0, 1) * bordo * piena
        self.luce(col, 0.50 * forza * np.exp(-np.abs(rho - r) / (0.08 * r + 0.02)) * qui * s ** 0.5)
        self.sopra(c, a)

    def tratto(self, punti, da, a, col, nucleo=None, alone=0.5, forza=1.0, piena=1.0):
        """Una pennellata lungo una spezzata: larga `da` all'inizio e `a` in fondo."""
        d, s = distanza(punti)
        w = misto(da, a, s)
        dentro = liscio(1.0 * PX, -1.0 * PX, d - w)
        c = lin(col)[None, None] * np.ones((N, N, 1)) * forza
        if nucleo is not None:
            c = misto(c, lin(nucleo) * 1.2 * forza, liscio(0.95, 0.25, d / np.maximum(w, 1e-4))[..., None])
        if alone > 0:
            self.luce(col, alone * forza * np.exp(-np.maximum(d - w, 0) / 0.055))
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
            self.tratto(ramo, grossa * 0.42, 0.002, misto(np.array(col), np.array(nucleo), 0.5), None, alone * 0.35)
        d, s = distanza(via)
        self.luce(col, alone * (0.85 * np.exp(-d / 0.05) + 0.30 * np.exp(-d / 0.20)))
        w = grossa * misto(1.0, fine, s ** 1.2)
        self.sopra(misto(lin(col), lin(nucleo) * 1.6, liscio(1.0, 0.35, d / w)[..., None]), liscio(PX, -PX, d - w))

    def stella(self, x, y, r, col=BIANCO, nucleo=BIANCO, gira=0.0, forza=1.0, punte=4):
        """Una stella a punte sottili, col suo bagliore."""
        self.alone(x, y, r * 0.55, col, 0.9 * forza)
        for k in range(punte // 4 if punte > 4 else 1):
            u, v = giro(X - x, Y - y, gira + 45.0 * k)
            q = r * (1.0 if k == 0 else 0.62)
            p = (np.abs(u) / q) ** 0.52 + (np.abs(v) / q) ** 0.52
            i = liscio(1.0, 0.72, p)
            self.sopra(misto(lin(col) * 1.3, lin(nucleo) * 1.8, liscio(0.95, 0.55, p)[..., None]), np.clip(i, 0, 1))

    def scintille(self, quante, x, y, r0, r1, col, seme=0, lunghe=0.10, larghe=0.012, da=0.0, a=360.0, nucleo=BIANCO):
        """Faville che scappano da un punto, allungate lungo la loro strada."""
        g = np.random.default_rng(2000 + seme)
        for _ in range(quante):
            an, r = np.radians(g.uniform(da, a)), misto(r0, r1, g.random() ** 0.8)
            v = np.array([np.cos(an), np.sin(an)])
            p = np.array([x, y]) + v * r
            l = lunghe * g.uniform(0.5, 1.4)
            self.tratto([p, p + v * l], 0.002, larghe * g.uniform(0.6, 1.3), misto(np.array(col), np.array(nucleo), g.uniform(0.2, 0.8)), None, 0.35)

    def onda(self, x, y, r, largo, col, nucleo=None, schiaccia=1.0, gira=0.0, da=0.0, a=360.0, forza=1.0, piena=0.9):
        """Un anello (o un arco) di luce, che sfuma alle due estremità."""
        u, v = giro(X - x, Y - y, gira)
        v = v / schiaccia
        rho = np.hypot(u, v)
        s = ((np.degrees(np.arctan2(v, u)) - da) % 360) / max(a - da, 1e-6)
        capo = np.ones((N, N)) if a - da >= 359.9 else liscio(0.0, 0.18, s) * liscio(1.0, 0.82, s) * (s <= 1.0)
        d = np.abs(rho - r)
        w = largo * (0.35 + 0.65 * capo)
        self.luce(col, 0.45 * forza * np.exp(-d / (largo * 1.8)) * capo)
        c = lin(col) if nucleo is None else misto(lin(col), lin(nucleo) * 1.3, liscio(0.9, 0.2, d / w)[..., None])
        self.sopra(c * np.ones((N, N, 1)) * forza, liscio(PX, -PX, d - w) * piena * capo)

    # ------------------------------------------------ fuoco, fumo, acqua
    def lingua(self, x, y, alta, larga, gira=0.0, piega=0.0, seme=0, toni=None, a=1.0):
        """Una lingua di fuoco che parte da (x, y): bordo scuro e saturo, cuore chiaro, mai bianco. `gira`: 0 = verso l'alto."""
        toni = toni or [(0.0, (0.42, 0.03, 0.02)), (0.16, (0.86, 0.13, 0.03)), (0.42, (1.0, 0.42, 0.05)), (0.72, (1.0, 0.74, 0.20)), (1.0, (1.0, 0.93, 0.55))]
        u, v = giro(X - x, Y - y, gira)
        h = v / alta
        ok = (h > -0.12) & (h < 1.0)
        h = np.clip(h, -0.12, 1.0)
        asse = piega * larga * 2.2 * np.maximum(h, 0) ** 1.6 + larga * 0.34 * np.sin(h * 6.5 + seme * 1.7) * np.maximum(h, 0)
        r = larga * np.where(h < 0.2, np.clip((h + 0.12) / 0.32, 0, 1) ** 0.5, np.clip(1 - (h - 0.2) / 0.8, 0, 1) ** 0.95)
        f = 1 - np.abs(u - asse) / np.maximum(r, 1e-4)
        f = f + (fbm(u / larga * 1.6, h * 5.0 - seme, seme) - 0.5) * 0.55 * (0.4 + h)
        dentro = np.where(ok, f, -1.0)
        tono = np.clip(dentro * 1.05 * (1.12 - 0.55 * np.maximum(h, 0)), 0, 1)
        self.luce(toni[2][1], 0.30 * a * np.exp(-np.maximum(-dentro, 0) * 4.0) * ok)
        self.sopra(scala(tono, toni), liscio(0.0, 0.07, dentro) * a)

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
        c = misto(lin(scuro), lin(chiaro), liscio(-0.40, 1.0, l + (b - 0.62) * 0.7)[..., None])
        if orlo is not None:
            c = c + lin(orlo) * (liscio(0.75, 0.10, h) * liscio(-0.2, 0.8, l) * 0.8)[..., None]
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
        self.luce(col, 0.35 * np.exp(-np.hypot(u, v) / (r * 1.1)))
        self.sopra(scala(tono, [(0.0, tuple(np.array(col) * 0.22)), (0.45, col), (1.0, tuple(misto(np.array(col), np.ones(3), 0.65)))]), a)
        self.sopra(BIANCO, liscio(1.0, 0.6, np.hypot((u + r * 0.34) / (r * 0.17), (v - r * 0.10) / (r * 0.34))) * 0.92)

    def sfera(self, x, y, r, chiaro, medio, scuro, seme=0, orlo=None, macchie=0.5, luce=(-0.55, 0.62), riflesso=0.9):
        """Una palla dipinta: luce dall'alto a sinistra, nuvole dentro, un filo di luce all'orlo in ombra."""
        u, v = (X - x) / r, (Y - y) / r
        q = np.hypot(u, v)
        nz = np.sqrt(np.clip(1 - q * q, 0, 1))
        n = fbm(u * 1.7 / (nz + 0.55) + 3, v * 2.6 / (nz + 0.55) + 5, seme, 4) - 0.5
        l = u * luce[0] + v * luce[1] + nz * 0.55 + n * macchie
        c = scala(np.clip(l * 0.62 + 0.28, 0, 1), [(0.0, scuro), (0.5, medio), (1.0, chiaro)])
        if orlo is not None:
            c = c + lin(orlo) * (liscio(0.72, 1.0, q) * (0.35 + 0.65 * liscio(0.2, -0.7, u * luce[0] + v * luce[1])))[..., None]
        self.sopra(c, liscio(1 + PX / r, 1 - PX / r, q))
        if riflesso > 0:
            self.sopra(BIANCO, liscio(1.0, 0.2, np.hypot((u - luce[0] * 0.72) / 0.22, (v - luce[1] * 0.72) / 0.15)) * riflesso)

    def vortice(self, x, y, r, col, nucleo=BIANCO, bracci=3, stretto=3.2, gira=0.0, schiaccia=1.0, piega=0.0, seme=0, forza=1.0, pieno=0.9, verso=1.0):
        """Bracci a spirale che si avvolgono verso il centro."""
        u, v = giro(X - x, Y - y, piega)
        v = v / schiaccia
        rho = np.hypot(u, v) / r
        th = np.arctan2(v, u) * verso
        n = fbm(rho * 6 + 2, th * 1.2 + 7, seme) - 0.5
        f = np.cos(bracci * th - stretto * bracci * np.log(np.maximum(rho, 0.02)) * 0.5 + np.radians(gira) + n * 1.6)
        i = liscio(-0.15, 0.95, f) * np.clip(1 - rho, 0, 1) ** 0.55
        c = misto(lin(col) * 0.7, lin(nucleo) * 1.15, np.clip(i ** 2.2 * (1.25 - rho), 0, 1)[..., None])
        self.luce(col, 0.35 * forza * np.exp(-rho * 2.0))
        self.sopra(c * forza, np.clip(i * 1.5, 0, 1) * pieno * liscio(1.0, 0.92, rho))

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
        self.luce(col, alone * np.exp(-d / 0.05) * (1 - 0.7 * s))
        self.sopra(misto(lin(col) * 1.2, lin(nucleo) * 1.5, liscio(1, 0.3, d / np.maximum(w, 1e-4))[..., None]), liscio(PX, -PX, d - w))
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
        self.sopra(BIANCO, liscio(1.0, 0.5, np.hypot((u + 0.17) / 0.10, (v - 0.20) / 0.075)) * dentro)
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
                self.luce(occhi, 1.5 * np.exp(-(np.hypot(u - q * 0.33, v + 0.02) / 0.11) ** 2))
                self.sopra(misto(np.asarray(occhi), np.ones(3), 0.5), liscio(1.0, 0.4, np.hypot(u - q * 0.33, v + 0.02) / 0.075))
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

    def ferro(self, x=-0.72, y=-0.70, r=0.175):
        """Il ferro di cavallo d'oro delle tecniche che si usano in sella."""
        u, v = X - x, Y - y
        a = np.degrees(np.arctan2(v, u))
        s = ((a + 58) % 360) / 296.0
        rho = np.hypot(u, v * 0.88)
        gamba = r * (1.0 - 0.16 * liscio(0.16, 0.0, np.minimum(s, 1 - s)))
        d = np.abs(rho - gamba) / (r * 0.30)
        qui = s <= 1.0
        self.buio(0.62 * liscio(r * 1.9, r * 1.0, np.hypot(u, v)))
        self.buio(0.88 * liscio(1.9, 1.25, d) * qui)
        self.sopra(scala(np.clip(0.55 + 0.30 * (v / r) - 0.25 * (rho - gamba) / (r * 0.30), 0, 1), [(0, (0.50, 0.26, 0.05)), (0.5, (0.96, 0.68, 0.18)), (1, (1.0, 0.95, 0.66))]), liscio(1.0, 0.80, d) * qui)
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
        if toni:
            c = scala(np.clip(l * chiaro, 0, 1), toni)
        else:
            c = lin(np.clip(l[..., None] + (col - l[..., None]) * colore, 0, 1)) * chiaro
        if filo is not None:
            self.luce(filo, forte * a * (0.85 * np.clip(sfuma(al, 9) - al * 0.4, 0, 1) + 0.35 * sfuma(al, 26)))
        if bordo > 0:
            self.buio(np.clip(sfuma(al, 3.0) * 1.5, 0, 1) * bordo * a)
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
