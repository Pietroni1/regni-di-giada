# La roccia delle pareti nello stile antico, guardata di fronte: si scolpisce un rilievo (speroni e canaloni, pezzi spaccati, cenge, fessure), lo si illumina dall'alto a sinistra con le sue ombre,
# e ogni pixel si ferma su uno dei sedici toni della sua pietra. Prima i monti portavano un riquadro di sassi a poligoni chiusi: da lontano erano un muro a secco.
#   OMP_NUM_THREADS=1 python3 tools/antico/roccia.py [anteprima.png]        (numpy; un minuto)
# Scrive godot/texture/antico/rupe.png: tre riquadri da 512 x 512 pixel, quaranta metri di versante l'uno (spaccata, col muschio, a strati); l'alfa dice dove si fermano terra, erba e neve (le mensole).
# `vicina(quale)` è la stessa roccia da toccare: 256 x 256 pixel, cinque metri; la usa terreno.py per t5, m3, m5.
import os, sys
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)


def scala(c):
    c, out = np.array(c, float), np.zeros((16, 3))
    for i in range(16):
        t = i / 15 * 4
        a = min(int(t), 3)
        out[i] = c[a] + (c[a + 1] - c[a]) * (t - a)
    return out


BRUNA = scala([(9, 8, 6), (42, 36, 29), (88, 75, 60), (142, 125, 100), (204, 187, 156)])
GRIGIA = scala([(9, 9, 8), (38, 36, 33), (78, 74, 68), (127, 121, 110), (190, 183, 166)])
FERRO = scala([(9, 6, 5), (46, 30, 21), (94, 65, 43), (146, 108, 72), (204, 166, 120)])
SCURA = scala([(7, 8, 7), (31, 33, 31), (64, 67, 62), (108, 111, 101), (168, 168, 150)])
MUSCHIO = scala([(5, 6, 3), (21, 24, 12), (43, 47, 23), (74, 78, 41), (116, 117, 70)])
ROSSA = scala([(12, 5, 4), (54, 25, 16), (106, 54, 33), (160, 94, 60), (216, 156, 110)])
OCRA = scala([(12, 7, 4), (58, 36, 20), (116, 78, 45), (172, 126, 78), (226, 186, 132)])


class Lastra:
    """Un riquadro di `lato` pixel che si ripete ai bordi, lavorato `s` volte più fitto."""

    def __init__(self, lato, seme, s=2):
        self.L, self.s, self.g, self.m = lato, s, np.random.default_rng(seme), 1.0          # m: quanti pixel vale una delle misure di `luce`
        n = lato * s
        self.y, self.x = (np.mgrid[0:n, 0:n].astype(np.float32) + 0.5) / s
        self.h = np.zeros((n, n), np.float32)

    def rum(self, nx, ny, x=None, y=None):
        """rumore a valori con nx per ny caselle; x e y (pixel) si possono storcere"""
        v = self.g.random((ny, nx)).astype(np.float32)
        X, Y = ((self.x if x is None else x) / self.L % 1) * nx, ((self.y if y is None else y) / self.L % 1) * ny
        i, j = X.astype(int) % nx, Y.astype(int) % ny
        f, k = X % 1, Y % 1
        f, k = f * f * (3 - 2 * f), k * k * (3 - 2 * k)
        i1, j1 = (i + 1) % nx, (j + 1) % ny
        return (v[j, i] * (1 - f) + v[j, i1] * f) * (1 - k) + (v[j1, i] * (1 - f) + v[j1, i1] * f) * k

    def fbm(self, nx, ny, ottave=4, x=None, y=None):
        s, p, t = 0, 1.0, 0
        for o in range(ottave):
            s, t, p = s + self.rum(nx << o, ny << o, x, y) * p, t + p, p * 0.52
        return s / t

    def giro(self, d):
        return (d + self.L / 2) % self.L - self.L / 2

    def speroni(self, nx, ny, alti, punta=1.25, storti=1.0):
        """costole che scendono, coi canaloni in mezzo: si storcono e si biforcano"""
        x = self.x + (self.fbm(3, 3) - 0.5) * self.L * 0.34 * storti
        y = self.y + (self.fbm(4, 2) - 0.5) * self.L * 0.20 * storti
        self.h += alti * (1 - np.abs(2 * self.rum(nx, ny, x, y) - 1)) ** punta

    def pezzi(self, nx, ny, gradino, pende, storto=0.25, orlo=0.0, caduto=1.0):
        """la roccia si rompe a pezzi: ognuno è un piano inclinato a modo suo, più avanti o più indietro del vicino. Lo spigolo così prende luce da una parte e ombra dall'altra (un contorno tutto
        attorno era il muro a secco di prima). `orlo`: quanto si mangia lo spigolo; `caduto`: quanti pezzi si staccano davvero, gli altri restano in pari"""
        g, cx, cy = self.g, self.L / nx, self.L / ny
        x = self.x / cx + (self.fbm(nx, ny, 3) - 0.5) * storto * 2
        y = self.y / cy + (self.fbm(nx, ny, 3) - 0.5) * storto * 2
        jx, jy = (g.random((ny, nx)).astype(np.float32) * 0.9 + 0.05 for _ in range(2))
        alto = ((g.random((ny, nx)) - 0.5) * 2 * (g.random((ny, nx)) < caduto)).astype(np.float32)
        ax, ay = ((g.random((ny, nx)) - 0.5) * 2).astype(np.float32), ((g.random((ny, nx)) - 0.35) * 2).astype(np.float32)
        peso = g.random((ny, nx)).astype(np.float32) * 0.55          # pezzi grandi e piccoli insieme
        i0, j0 = np.floor(x).astype(int), np.floor(y).astype(int)
        primo, secondo, vale = np.full(x.shape, 1e9, np.float32), np.full(x.shape, 1e9, np.float32), np.zeros(x.shape, np.float32)
        for dj in (-1, 0, 1):
            for di in (-1, 0, 1):
                i, j = i0 + di, j0 + dj
                im, jm = i % nx, j % ny
                dx, dy = x - i - jx[jm, im], y - j - jy[jm, im]
                d = np.maximum(np.abs(dx) * 0.86 + np.abs(dy) * 0.40, np.abs(dy) * 0.90 + np.abs(dx) * 0.26) - peso[jm, im]
                v = gradino * alto[jm, im] + pende * (ax[jm, im] * dx + ay[jm, im] * dy)
                meglio = d < primo
                secondo = np.where(meglio, primo, np.minimum(secondo, d))
                vale = np.where(meglio, v, vale)
                primo = np.where(meglio, d, primo)
        self.h += vale
        if orlo:
            self.h -= orlo * np.exp(-((secondo - primo) * min(cx, cy) / 1.1) ** 2) * np.clip((self.rum(nx * 2, ny * 2) - 0.45) * 5, 0, 1)

    def cenge(self, quante, alte, storte, quanto=0.48):
        """le mensole: ogni banco sporge e poi rientra, ma solo a tratti (una riga da una parte all'altra sembrava una curva di livello); `quanto`: più è basso, più tratti ce ne sono"""
        f = self.y / self.L * quante + (self.fbm(2, 3, 3) - 0.5) * storte + (self.rum(quante * 3, quante * 2) - 0.5) * 0.35
        k = np.floor(f).astype(int) % quante
        vivo = np.zeros_like(self.h)
        for i in range(quante):
            q = k == i
            vivo[q] = np.clip((self.fbm(5, 1, 2)[q] - quanto) * 6, 0, 1)
        t = f % 1
        self.h += alte * vivo * np.where(t < 0.16, t / 0.16, 1 - (t - 0.16) / 0.84) ** 0.8

    def crepe(self, quante, lunghe, fonde, larga, ritte=0.8):
        """fessure che scendono a scatti"""
        for _ in range(quante):
            x, y = self.g.random(2) * self.L
            a = np.pi / 2 + (self.g.random() - 0.5) * np.pi * (1 - ritte) * 2
            d = np.full(self.h.shape, 1e9, np.float32)
            l0 = lunghe * (0.3 + 0.7 * self.g.random())
            fatta = 0.0
            while fatta < l0:
                b = a + (self.g.random() - 0.5) * 1.7
                vx, vy, l = np.cos(b), np.sin(b), (2.0 + 7.0 * self.g.random()) * max(1.0, self.L / 256)
                dx, dy = self.giro(self.x - x), self.giro(self.y - y)
                t = np.clip(dx * vx + dy * vy, 0, l)
                k = (fatta + t) / l0
                w = larga * np.clip(np.minimum(k * 5, (1 - k) * 1.6), 0.0, 1) + 0.18
                d = np.minimum(d, np.hypot(dx - vx * t, dy - vy * t) / w)
                x, y, fatta = x + vx * l, y + vy * l, fatta + l
            self.h -= fonde * np.exp(-d * d)

    def sfoca(self, a, r):
        r = r * self.s
        k = np.exp(-0.5 * (np.arange(-int(3 * r), int(3 * r) + 1) / r) ** 2).astype(np.float32)
        k /= k.sum()
        for asse in (0, 1):
            a = sum(np.roll(a, i - int(3 * r), asse) * v for i, v in enumerate(k))
        return a

    def luce(self, rilievo=1.0, ombre=12):
        """quanto è chiaro ogni punto, quanto guarda in su, e quanto è in fondo a qualcosa"""
        h = self.h * self.s
        gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2 * rilievo, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2 * rilievo
        n = np.sqrt(gx * gx + gy * gy + 1)
        chiaro = np.maximum((gx * 0.46 + gy * 0.70 + 0.55) / n, 0)
        # le ombre: si torna verso la luce e si guarda se qualcosa la copre
        buio = np.zeros_like(h)
        for t in range(1, int(ombre * self.s), 2):
            dx, dy = int(round(t * 0.55)), int(round(t * 0.84))
            sopra = np.roll(np.roll(h, dx, 1), dy, 0) * rilievo - h * rilievo
            buio = np.maximum(buio, np.clip((sopra - t * 0.66) / (3.0 * self.m), 0, 1) * (1 - t / (ombre * self.s)) ** 0.5)
        m = self.m
        fondo = np.clip((self.sfoca(self.h, 7.0 * m) - self.h) / (7.0 * m), -1, 1) * 0.6 + np.clip((self.sfoca(self.h, 2.0 * m) - self.h) / (2.2 * m), -1, 1) * 0.4
        return chiaro * (1 - 0.72 * buio), gy / n, fondo

    def riduci(self, a):
        s, L = self.s, self.L
        return a.reshape(L, s, L, s).mean((1, 3))


def dipingi(q, quale, chiaro, su, fondo, media, forza, colate=5):
    """toni → colori fermi; l'alfa: dove la roccia fa da mensola"""
    c, u, f = q.riduci(chiaro), q.riduci(su), q.riduci(fondo)
    n = q.L
    gr = q.riduci(q.rum(n // 2, n // 2)) - 0.5
    t = media + forza * (c - c.mean()) / c.std() - 2.6 * np.clip(f, 0, 1) + 1.2 * np.clip(-f - 0.12, 0, 1) + gr * 1.2
    m1, m2 = q.riduci(q.fbm(3, 4, 4)), q.riduci(q.fbm(4, 2, 4))
    t += (m1 - 0.5) * 2.0          # chiazze più chiare e più scure, larghe
    t = np.where(t > media + 3.0, media + 3.0 + (t - media - 3.0) * 0.5, t)
    toni = np.clip(np.round(t), 0, 15).astype(int)
    if quale == 'strati':          # ogni banco d'arenaria ha la sua terra
        banchi = (np.mgrid[0:n, 0:n][0] / n * 5 + (q.riduci(q.fbm(2, 3, 4)) - 0.5) * 1.3 + gr * 0.10) % 5
        chi = np.array([0, 1, 0, 0, 1])[np.floor(banchi).astype(int) % 5]
        col = np.where((chi == 1)[..., None], OCRA[np.clip(toni - 1, 0, 15)], ROSSA[toni])
    elif quale == 'muschio':
        col = np.where((m2 + gr * 0.16 > 0.54)[..., None], GRIGIA[toni], SCURA[toni])
    else:
        col = np.where((m2 + gr * 0.16 > 0.46)[..., None], BRUNA[toni], GRIGIA[toni])
    # la ruggine cola da qualche fessura: strisce strette che si sfilacciano in basso
    ys, xs = np.mgrid[0:n, 0:n]
    r = q.riduci(q.fbm(n // 8, 2, 2))
    for _ in range(colate):
        x0, y0, l = q.g.random() * n, q.g.random() * n, n * (0.10 + 0.22 * q.g.random())
        k = ((ys - y0) % n) / l
        larga = (1.2 + 3.2 * q.g.random()) * np.clip(1.15 - k, 0, 1) * (n / 128) ** 0.5
        d = np.abs(q.giro(xs - x0) + 2.5 * np.sin(k * 4 + x0))
        dentro = np.clip((larga * (0.4 + 1.3 * r) - d) / (1.5 * (n / 128) ** 0.5) + gr * 1.5, 0, 1) * (k < 1) * np.clip((r - 0.25 - 0.35 * k) * 6, 0, 1)          # una macchia, non una striscia di vernice
        col = col + (FERRO[np.clip(toni - 1, 0, 11)] - col) * 0.62 * dentro[..., None]
    mensola = np.clip((u - 0.22) * 3.0, 0, 1) * np.clip(0.9 - f * 1.5, 0, 1) * np.clip((m1 - 0.34) * 4.0, 0, 1)
    if quale == 'muschio':         # il muschio sta sulle mensole e scende a barba dai loro orli; il resto è pietra
        m = n / 128          # sui versanti le chiazze sono larghe metri, da vicino un palmo
        su_ = q.riduci(q.sfoca(su, 1.6 * m))
        sopra = np.clip((su_ + 0.20) * 2.0, 0, 1) * 0.75 + q.riduci(q.fbm(4, 4, 3)) * 1.1 + np.clip(q.riduci(q.sfoca(fondo, 1.0 * m)), 0, 1) * 0.25 + gr * 0.06
        taglio = np.quantile(sopra, 0.64)
        v = sopra > taglio
        # il muschio è gonfio: si illumina da sé, a cuscinetti
        gonfio = np.clip((sopra - taglio) * 5, 0, 1) + 0.7 * q.riduci(q.fbm(n // 8, n // 8, 2))
        gx, gy = (np.roll(gonfio, -1, 1) - np.roll(gonfio, 1, 1)), (np.roll(gonfio, -1, 0) - np.roll(gonfio, 1, 0))
        mt = media * 0.86 + (gx * 0.5 + gy * 0.9) * 5.5 + 0.35 * (t - media) + gr * 1.3
        col = np.where(v[..., None], MUSCHIO[np.clip(np.round(mt), 0, 12).astype(int)], col)
        orlo = np.roll(v, 1, 0) & ~v
        for k in range(2, int(1 + 1.5 * m)):
            orlo |= np.roll(v, k, 0) & ~v
        col = np.where(orlo[..., None], SCURA[np.clip(toni - 3, 0, 15)], col)          # la sua ombra, sotto
    return np.dstack([np.round(col), np.round(mensola * 255)]).astype(np.uint8)


def lontana(quale):
    """quaranta metri di versante"""
    q = Lastra(512, {'spaccata': 7, 'muschio': 19, 'strati': 23}[quale], 1)
    if quale == 'strati':
        q.speroni(4, 1, 30.0, 1.0)
        q.cenge(5, 26.0, 1.6, 0.30)
        q.pezzi(9, 11, 6.0, 7.0, 0.4, 0.0, 0.7)
        q.cenge(17, 7.0, 2.0, 0.40)
        q.pezzi(23, 27, 2.6, 3.4, 0.4, 1.0, 0.6)
        q.crepe(9, 130, 6.0, 1.3, 0.95)
        q.pezzi(61, 53, 1.0, 1.5, 0.4, 0.0, 0.5)
    else:
        q.speroni(4, 2, 46.0)
        q.speroni(9, 3, 18.0, 1.0)
        q.pezzi(7, 5, 12.0, 15.0, 0.5)
        q.cenge(6, 11.0, 2.2)
        q.pezzi(19, 15, 4.2, 6.0, 0.45, 1.4, 0.7)
        q.crepe(12, 140, 7.0, 1.4)
        q.pezzi(53, 47, 1.2, 1.9, 0.4, 0.0, 0.5)
    return dipingi(q, quale, *q.luce(0.95, 30), media=5.9, forza=2.3, colate=8 if quale == 'spaccata' else 3)


def vicina(quale):
    """cinque metri di roccia, da toccare"""
    q = Lastra(256, {'spaccata': 11, 'muschio': 5, 'strati': 3}[quale], 2)
    m = q.m = 2.0          # le misure qui sotto sono in cinquantesimi di metro e mezzo: due pixel l'una
    if quale == 'strati':
        q.cenge(4, 5.5 * m, 1.0, 0.34)
        q.pezzi(4, 5, 2.4 * m, 3.2 * m, 0.4, 0.0, 0.8)
        q.cenge(11, 1.8 * m, 1.3, 0.42)
        q.pezzi(11, 13, 1.0 * m, 1.6 * m, 0.45, 0.9 * m, 0.6)
        q.crepe(3, 60 * m, 3.2 * m, 0.8 * m, 0.9)
        q.pezzi(25, 23, 0.55 * m, 0.9 * m, 0.4, 0.0, 0.6)
    else:
        q.speroni(2, 2, 8.0 * m)
        q.pezzi(4, 3, 5.0 * m, 5.5 * m, 0.5)
        q.cenge(3, 3.0 * m, 1.4)
        q.pezzi(9, 8, 1.9 * m, 2.8 * m, 0.45, 1.3 * m, 0.7)
        q.crepe(4, 60 * m, 4.0 * m, 0.8 * m, 0.7)
        q.pezzi(23, 21, 0.7 * m, 1.1 * m, 0.4, 0.0, 0.6)
    q.pezzi(59, 53, 0.24 * m, 0.42 * m, 0.4, 0.0, 0.55)          # le scaglie che si vedono solo da vicino
    a = dipingi(q, quale, *q.luce(0.9, 10 * m), media=6.0 if quale == 'strati' else 6.45, forza=2.0, colate=3 if quale == 'spaccata' else 1)
    # nel terreno l'alfa è l'altezza: dice chi vince dove due materiali si toccano
    h = q.riduci(q.h - q.sfoca(q.h, 9.0 * m))
    a[..., 3] = np.round(np.clip(0.52 + 0.20 * (h - h.mean()) / h.std(), 0, 1) * 255)
    return a


QUALI = ('spaccata', 'muschio', 'strati')

if __name__ == '__main__':
    import dipingi as D
    a = np.concatenate([lontana(k) for k in QUALI], 1)
    D.png(os.path.join(QUI, '..', '..', 'godot', 'texture', 'antico', 'rupe.png'), a)
    if len(sys.argv) > 1:
        b = np.concatenate([np.tile(vicina(k), (2, 2, 1)).repeat(2, 0).repeat(2, 1) for k in QUALI], 1)
        D.png(sys.argv[1], np.concatenate([a, b])[..., :3])
    print('roccia fatta')
