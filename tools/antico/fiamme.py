# Le fiamme dello stile antico: otto pose da 128 x 256 pixel, che girano in cerchio. Non sono disegnate: il calore nasce dalla brace, lo porta su un'aria che accelera, si stringe e si arriccia in vortici di
# tre misure, e si consuma dai bordi; poi ogni pixel si ferma su uno dei sedici toni del fuoco, come tutto il resto. Prima erano 32 x 64 pixel: davanti a un falò si vedevano le mattonelle.
#   OMP_NUM_THREADS=1 python3 tools/antico/fiamme.py [anteprima.png]        (numpy; dieci secondi)
# Scrive godot/texture/antico/fuoco.png: lo leggono torce, bracieri, falò, lanterne e creature di fuoco (antico_fiamma, antico_fuoco, creatura_antica_fuoco), che contano otto pose in fila.
import os, sys
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import dipingi as D

W, H, POSE = 128, 256, 8
SOPRA = 24                          # un poco d'aria oltre il bordo, che poi si taglia


def nube(g, grande, lungo=1.0, lato=(H, 2 * W)):
    """rumore morbido che si ripete, a grumi larghi `grande` pixel e alti `lungo` volte tanto"""
    ky, kx = np.fft.fftfreq(lato[0])[:, None], np.fft.rfftfreq(lato[1])[None]
    k = np.hypot(ky * lungo, kx) * grande
    a = np.fft.irfft2(np.fft.rfft2(g.standard_normal(lato)) * np.exp(-((k - 0.8) / 0.45) ** 2), s=lato)
    return (a / a.std()).astype(np.float32)


class Falo:
    """il calore `c` (0-1) su una griglia di pixel, la riga 0 in basso"""

    def __init__(self, seme):
        self.g = g = np.random.default_rng(seme)
        self.alto = H + SOPRA
        self.c = np.zeros((self.alto, W), np.float32)
        self.y, self.x = np.mgrid[0:self.alto, 0:W].astype(np.float32)
        # i vortici: quelli larghi salgono piano e piegano la fiamma intera, quelli stretti corrono e la sfrangiano
        self.vortici = [(nube(g, 90) * 90 * 0.0230, 2), (nube(g, 44, 1.5) * 44 * 0.0210, 3), (nube(g, 20, 1.6) * 20 * 0.0170, 4)]
        self.bocche, self.morso = nube(g, 22, 2.5), nube(g, 17, 3.4)

    def leggi(self, a, x, y):
        x, y = np.clip(x, 0, W - 1.001), np.clip(y, 0, self.alto - 1.001)
        i, j = x.astype(int), y.astype(int)
        f, k = x - i, y - j
        return (a[j, i] * (1 - f) + a[j, i + 1] * f) * (1 - k) + (a[j + 1, i] * (1 - f) + a[j + 1, i + 1] * f) * k

    def passo(self, t):
        h = self.y / H
        mezzo = self.x - W / 2 + 0.5
        righe = np.arange(self.alto)
        # l'aria: sale e accelera, e perciò si stringe
        u, v = -mezzo * 1.7 / H, 2.5 + 1.7 * h
        for psi, corre in self.vortici:
            p = psi[(righe - corre * t) % H][:, 20:20 + W + 1]
            forza = 0.30 + 1.25 * h
            u += (np.roll(p, -1, 0) - p)[:, :W] * forza
            v -= (p[:, 1:] - p[:, :W]) * forza * 0.8
        c = self.leggi(self.c, self.x - u, self.y - v)
        # si consuma: piano nel mezzo, in fretta dove è già tiepido, e a morsi
        morso = np.clip(0.5 + 0.5 * self.morso[(righe - 3 * t) % H][:, 60:60 + W], 0, 2)
        self.c = np.clip(c - 0.0034 - 0.0270 * morso ** 2 * (0.25 + 0.75 * (1 - c)) * (0.25 + 0.95 * h) - 0.045 * np.clip((h - 0.62) / 0.36, 0, 1) ** 1.5, 0, 1)
        # la brace: il piede è pieno, ma si gonfia e si stringe a tratti
        r = np.abs(mezzo[0]) / 34
        piede = np.clip(1.12 - r ** 1.5 * 0.95, 0, 1) * np.clip((1 - r) * 7, 0, 1) * np.clip(0.84 + 0.26 * self.bocche[(-2 * t) % H, 90:90 + W], 0, 1)
        for j in range(6):
            self.c[j] = np.maximum(self.c[j], piede)


def pose(seme, prima=260, ogni=10, prove=60):
    """si fa bruciare, poi fra tanti giri di otto pose si tiene quello in cui l'ultima somiglia di più alla prima (il giro non si vede ricominciare) e la punta resta nel foglio"""
    a, film = Falo(seme), []
    for t in range(prima + ogni * (prove + POSE)):
        a.passo(t)
        if t >= prima and (t - prima) % ogni == 0:
            film.append(a.c.copy())
    piccoli = [f[::4, ::4] for f in film]
    fuori = [float((f[H - 3] > 0.13).sum() + (f[:, :3] > 0.13).sum() + (f[:, -3:] > 0.13).sum()) for f in film]
    salto = lambda i: np.abs(piccoli[i] - piccoli[i + POSE]).mean() + 0.004 * sum(fuori[i:i + POSE])
    i = min(range(len(film) - POSE), key=salto)
    return [f[:H] for f in film[i:i + POSE]]


def dipingi(c, seme):
    """calore → toni fermi"""
    # il piede è raccolto attorno allo stoppino, e si apre subito sopra
    y, x = np.mgrid[0:H, 0:W]
    c = c * np.clip((9 + 27 * np.clip(y / 30, 0, 1) ** 0.6 - np.abs(x - W / 2 + 0.5)) / 5 + 0.3, 0, 1)
    c = c[::-1]
    su = np.arange(H)[::-1, None] / H
    grana = D.rumore(4, 128, seme)[np.arange(H)[:, None] % 128, np.arange(W)[None] % 128] - 0.5
    t = np.clip((c - 0.10) / 0.86, 0, 1)
    t = np.maximum(t * (1.06 - 0.22 * su) + grana * 0.05, 0)
    i = np.clip(np.round(1.0 + 14.0 * t ** 0.95), 0, 15).astype(int)
    im = np.zeros((H, W, 4), np.uint8)
    im[..., :3] = D.TAV[D.NOMI.index('fuoco')][i]
    pieno = (c > 0.13) & (np.abs(np.arange(W)[None] - W / 2 + 0.5) < W / 2 - 1.5)
    vicini = sum(np.roll(np.roll(pieno, a, 0), b, 1).astype(int) for a in (-1, 0, 1) for b in (-1, 0, 1))
    im[..., 3] = np.where(pieno & (vicini >= 5), 255, 0)          # le lingue sono piene: i puntini sparsi si tolgono
    return im


if __name__ == '__main__':
    film = pose(7)
    fuori = np.concatenate([dipingi(c, 300 + k) for k, c in enumerate(film)], 1)
    D.png(os.path.join(D.FUORI, 'fuoco.png'), fuori)
    if len(sys.argv) > 1:
        D.png(sys.argv[1], np.where(fuori[..., 3:] > 0, fuori[..., :3], np.array([26, 22, 20])))
    print('fiamme fatte', fuori.shape, 'piede', [int((f[10] > 0.13).sum()) for f in film], 'punte', [int(np.nonzero((f > 0.13).any(1))[0].max()) for f in film])
