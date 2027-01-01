#!/usr/bin/env python3
"""Le fronde di tutti gli alberi, dipinte una volta per tutte: godot/texture/antico/foglie.png (256 x 768).

  python3 tools/antico/foglie.py [--anteprima cartella]

Ogni carta di una chioma (chioma.gdshader, antico_chioma.gdshader) mostra una di queste quattro fronde: fiori di ciliegio, aghi di pino, foglie d'acero, foglie lunghe di bambù. Sono dipinte foglia per foglia, dal
buio del fondo alle ultime in luce: ognuna ha la sua punta, metà in luce e metà no, e fa ombra a quelle che stanno sotto. In fondo alla carta è sotto: le foglie pendono (natura.py gira le carte apposta).
Prima erano macchie a mandorla larghe tre quadretti: da vicino diventavano coriandoli.

Tre riquadri uno sotto l'altro, ognuno con le quattro specie disposte come nelle UV dei modelli (sopra ciliegio e pino, sotto acero e foglie lunghe); i numeri stanno in rosso, verde e blu:
  0 da lontano   quanto è pieno · numero della macchia · ombra                 (solo per lo stile di prima: chioma.gdshader)
  1 la fronda    c'è o non c'è · numero della foglia (sotto 0,03 è un rametto) · quanto è in luce
  2 la piega     verso x · verso y (0,5 = niente) · ombra                       (solo per lo stile di prima)
Senza alfa apposta: Godot, importando, ritocca i colori dove l'alfa è zero. Nel .import: compress/mode=0, mipmaps sì (il rosso si media: da lontano la fronda resta una macchia coi suoi vuoti), detect_3d/compress_to=0.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RADICE = Path(__file__).resolve().parents[2]
LATO = 128                          # punti per specie: una carta è larga da 70 centimetri a un metro, un punto sta fra sei e otto millimetri
SOTTO = 4                           # assaggi per lato dentro ogni punto
PIEGA = 1.1
OMBRA = 1.1


class Tela:
    """Una fronda che si dipinge: pieno, numero della foglia, luce, piega."""

    def __init__(self, seme):
        self.caso = np.random.default_rng(seme)
        self.pieno = np.zeros((LATO, LATO), bool)
        self.num = np.zeros((LATO, LATO))
        self.luce = np.zeros((LATO, LATO))
        self.kx = np.zeros((LATO, LATO))
        self.ky = np.zeros((LATO, LATO))
        g = (np.arange(LATO * SOTTO) + 0.5) / SOTTO
        self.gx, self.gy = np.meshgrid(g, g)

    def posa(self, dentro, luce, num, ombra=(1.0, 2.0), forza=0.50, piega=(0.0, 0.0)):
        """`dentro` e `luce` sugli assaggi: il punto è della foglia se ne copre più di metà. Prima l'ombra su quello che c'era sotto, spostata di `ombra` punti."""
        n = dentro.reshape(LATO, SOTTO, LATO, SOTTO).sum((1, 3))
        si = n * 2 > SOTTO * SOTTO
        if not si.any():
            return
        media = (np.where(dentro, luce, 0.0)).reshape(LATO, SOTTO, LATO, SOTTO).sum((1, 3)) / np.maximum(n, 1)
        if forza > 0:
            sotto = np.zeros_like(si)
            dx, dy = int(ombra[0]), int(ombra[1])
            sotto[max(dy, 0):LATO + min(dy, 0), max(dx, 0):LATO + min(dx, 0)] = si[max(-dy, 0):LATO - max(dy, 0), max(-dx, 0):LATO - max(dx, 0)]
            self.luce = np.where(sotto & ~si, self.luce * (1 - forza), self.luce)
        self.pieno |= si
        self.num = np.where(si, num, self.num)
        self.luce = np.where(si, media, self.luce)
        self.kx = np.where(si, piega[0], self.kx)
        self.ky = np.where(si, piega[1], self.ky)

    def rametto(self, a, b, r0, r1, luce=0.12):
        """Un rametto dritto, da r0 a r1 (in punti)."""
        a, b = np.array(a, float), np.array(b, float)
        d = b - a; l = np.hypot(*d)
        t = np.clip(((self.gx - a[0]) * d[0] + (self.gy - a[1]) * d[1]) / (l * l), 0, 1)
        e = np.hypot(self.gx - a[0] - d[0] * t, self.gy - a[1] - d[1] * t)
        self.posa(e < r0 + (r1 - r0) * t, np.full_like(e, luce), 0.0, forza=0.3)

    def nastro(self, piede, a, lunga, larga, arco, tono, num, colmo=0.28, nervo=0.10):
        """Una foglia lunga a punta, dal piede nel verso `a` (0 = in giù, positivo a destra), che si piega di `arco`; più larga a `colmo` della sua lunghezza."""
        ux, uy = np.sin(a), np.cos(a)
        rx, ry = self.gx - piede[0], self.gy - piede[1]
        x = (rx * ux + ry * uy) / lunga
        y = rx * uy - ry * ux - arco * lunga * np.clip(x, 0, 1) ** 2
        t = np.clip(x, 0, 1)
        w = larga * np.where(t < colmo, np.sqrt(np.clip(t / colmo, 0, 1)), 1 - np.clip((t - colmo) / (1 - colmo), 0, 1) ** 1.45)
        dentro = (x > 0) & (x < 1) & (np.abs(y) < w)
        # la metà che guarda in su prende la luce; il filo in mezzo la stacca; verso il piede è più scura
        su = np.sign(y) * np.sign(ux if abs(ux) > 0.05 else 1.0)
        luce = tono * (0.70 + 0.42 * t) + np.where(su > 0, 0.13, -0.10) * tono + np.where(np.abs(y) < 0.45, nervo, 0.0)
        self.posa(dentro, np.clip(luce, 0.02, 1), num, piega=(0.5 * uy, -0.5 * ux))

    def ago(self, piede, a, lunga, larga, tono, num):
        ux, uy = np.sin(a), np.cos(a)
        rx, ry = self.gx - piede[0], self.gy - piede[1]
        x = (rx * ux + ry * uy) / lunga
        y = np.abs(rx * uy - ry * ux)
        self.posa((x > 0) & (x < 1) & (y < larga * (1 - 0.45 * np.clip(x, 0, 1) ** 2)), np.clip(tono * (0.45 + 0.75 * np.clip(x, 0, 1)), 0.02, 1), num, forza=0.28, ombra=(1, 1), piega=(0.4 * ux, 0.4 * uy))

    def acero(self, centro, a, r, tono, num):
        """Una foglia d'acero: sette punte, la più lunga nel verso `a`, e i solchi dal picciolo a ogni punta."""
        rx, ry = self.gx - centro[0], self.gy - centro[1]
        x, y = (rx * np.sin(a) + ry * np.cos(a)) / r, (rx * np.cos(a) - ry * np.sin(a)) / r
        rr, th = np.hypot(x, y), np.arctan2(y, x)
        t = np.abs((th * 7 / (2 * np.pi) + 0.5) % 1.0 - 0.5) * 2
        orlo = (1 - 0.66 * t ** 0.70) * (0.78 + 0.24 * np.cos(th))
        gambo = (x < 0) & (x > -1.05) & (np.abs(y) < 0.055)
        vena = (t * rr < 0.13) & (rr < orlo * 0.78)
        luce = tono * (0.82 + 0.26 * np.clip(x, -1, 1)) + np.where(y * np.sign(np.cos(a) + 1e-6) < 0, 0.09, -0.08) * tono - np.where(vena, 0.20, 0.0) * tono
        self.posa((rr < orlo) | gambo, np.clip(np.where(gambo & (rr > orlo), tono * 0.35, luce), 0.02, 1), num, piega=(0.6 * self.caso.uniform(-1, 1), 0.6 * self.caso.uniform(-1, 1)))

    def fiore(self, centro, a, r, tono, num):
        """Un fiore di ciliegio: cinque petali con la tacca in punta e il cuore scuro."""
        rx, ry = self.gx - centro[0], self.gy - centro[1]
        rr, th = np.hypot(rx, ry) / r, np.arctan2(ry, rx) + a
        k = np.abs(np.cos(th * 2.5))
        orlo = 0.50 + 0.52 * np.sqrt(k) - 0.22 * np.clip((k - 0.93) / 0.07, 0, 1)
        luce = tono * (0.66 + 0.46 * np.clip(rr, 0, 1)) - 0.22 * tono * (k < 0.34) + 0.08 * tono * np.sign(-ry)
        luce = np.where(rr < 0.24, tono * 0.22, luce)
        self.posa(rr < orlo, np.clip(luce, 0.02, 1), num, forza=0.42, ombra=(1, 1), piega=(0.5 * self.caso.uniform(-1, 1), 0.5 * self.caso.uniform(-1, 1)))

    def numero(self):
        return 0.06 + 0.94 * self.caso.random()


M = LATO / 2.0


def dentro(p, r=0.455):
    return np.hypot(p[0] - M, p[1] - M) < LATO * r


def lunghe(seme):
    """Bambù e cespugli: ventagli di foglie lunghe che pendono da rametti sottili."""
    t = Tela(seme); c = t.caso
    def ventaglio(punta, verso, tono, quante, lunga, larga):
        for k in range(quante):
            u = (k + 0.5) / quante * 2 - 1
            a = verso + u * c.uniform(0.55, 0.85) + c.uniform(-0.10, 0.10)
            l = lunga * (1.0 - 0.30 * abs(u)) * c.uniform(0.86, 1.12)
            piede = (punta[0] - np.sin(verso) * 3.0 * abs(u), punta[1] - np.cos(verso) * 3.0 * abs(u))
            fine = (piede[0] + np.sin(a) * l, piede[1] + np.cos(a) * l)
            if not dentro(fine, 0.475):
                l *= 0.72
                fine = (piede[0] + np.sin(a) * l, piede[1] + np.cos(a) * l)
                if not dentro(fine, 0.48):
                    continue
            t.nastro(piede, a, l, larga * c.uniform(0.85, 1.12), c.uniform(-0.10, 0.10) + 0.06 * np.sign(np.sin(a)), tono * c.uniform(0.82, 1.16), t.numero())
    # in fondo, al buio; poi a mezza luce; poi pochi ventagli in piena luce
    for strato, (quanti, tono, raggio) in enumerate([(15, 0.25, 50), (11, 0.47, 47), (7, 0.78, 40)]):
        giro = c.uniform(0, 2 * np.pi)
        for k in range(quanti):
            a = giro + k * 2.39996 + c.uniform(-0.2, 0.2)
            r = raggio * np.sqrt((k + 0.5) / quanti)
            p = (M + np.sin(a) * r, M - 12 + np.cos(a) * r * 0.80)
            # i rametti escono dal centro e le foglie ne seguono il verso, tirate in giù dal peso
            d = np.arctan2((p[0] - M) / 30.0, 0.62 + (p[1] - M) / 90.0)
            if strato and k % 2 == 0:
                t.rametto((M + (p[0] - M) * 0.25, M - 12 + (p[1] - M + 12) * 0.25), p, 0.9, 0.6, 0.20 if strato == 1 else 0.34)
            ventaglio(p, d + c.uniform(-0.25, 0.25), tono, int(c.integers(4, 7)), c.uniform(27, 38), c.uniform(2.7, 3.6))
    return t


def aghi(seme):
    """Pino: ventagli d'aghi in punta ai rametti, a raggiera: le carte del pino stanno quasi coricate."""
    t = Tela(seme); c = t.caso
    for quanti, tono, raggio, lunga in [(13, 0.26, 42, 22), (11, 0.50, 41, 21), (8, 0.82, 36, 20)]:
        giro = c.uniform(0, 2 * np.pi)
        for k in range(quanti):
            a = giro + k * 2.39996 + c.uniform(-0.25, 0.25)
            r = raggio * np.sqrt((k + 0.4) / quanti)
            p = (M + np.sin(a) * r, M + np.cos(a) * r)
            t.rametto((M + np.sin(a) * r * 0.25, M + np.cos(a) * r * 0.25), p, 1.2, 0.8, 0.10 + 0.10 * tono)
            num = t.numero()
            for j in range(19):
                b = a + (j / 18.0 * 2 - 1) * 1.55 + c.uniform(-0.06, 0.06)
                l = lunga * (1 - 0.26 * abs(j / 9.0 - 1)) * c.uniform(0.84, 1.10)
                if dentro((p[0] + np.sin(b) * l, p[1] + np.cos(b) * l), 0.48):
                    t.ago(p, b, l, 0.95, tono * c.uniform(0.80, 1.18), min(1.0, max(0.05, num + c.uniform(-0.05, 0.05))))
    return t


def aceri(seme):
    t = Tela(seme); c = t.caso
    for quanti, tono, raggio, r in [(46, 0.26, 54, 12.0), (34, 0.50, 53, 11.5), (21, 0.84, 49, 11.0)]:
        for k in range(quanti):
            a = 2 * np.pi * (k * 0.618034) + c.uniform(-0.3, 0.3)
            d = raggio * np.sqrt((k + 0.6) / quanti)
            p = (M + np.sin(a) * d, M + np.cos(a) * d)
            if k % 5 == 1:
                t.rametto((M + np.sin(a) * d * 0.2, M + np.cos(a) * d * 0.2 - 4), (p[0], p[1] - r * 0.5), 1.1, 0.7, 0.10 + 0.14 * tono)
            m = r * c.uniform(0.78, 1.14)
            if dentro(p, 0.492 - m * 0.86 / LATO):
                t.acero(p, 0.9 * np.sin(a) * c.uniform(0.3, 1.0) + c.uniform(-0.35, 0.35), m, tono * c.uniform(0.80, 1.16), t.numero())
    return t


def fiori(seme):
    """Ciliegio: mazzetti di fiori lungo i rametti, coi vuoti in mezzo."""
    t = Tela(seme); c = t.caso
    for quanti, tono, raggio in [(13, 0.26, 49), (10, 0.52, 47), (7, 0.86, 42)]:
        giro = c.uniform(0, 2 * np.pi)
        for k in range(quanti):
            a = giro + k * 2.39996 + c.uniform(-0.3, 0.3)
            d = raggio * np.sqrt((k + 0.4) / quanti)
            p = (M + np.sin(a) * d, M + np.cos(a) * d)
            t.rametto((M + np.sin(a) * d * 0.2, M + np.cos(a) * d * 0.2), p, 1.3, 0.8, 0.10 + 0.08 * tono)
            for j in range(int(c.integers(6, 9))):
                b = j * 2.39996 + a
                q = (p[0] + np.sin(b) * 4.7 * np.sqrt(j), p[1] + np.cos(b) * 4.7 * np.sqrt(j))
                if dentro(q, 0.445):
                    t.fiore(q, c.uniform(0, 6.28), c.uniform(5.4, 7.2), tono * c.uniform(0.80, 1.16), t.numero())
    return t


# ------------------------------------------------------------------ la macchia da lontano dello stile di prima (com'era)
def fract(x):
    return x - np.floor(x)


def h21(x, y):
    x = fract(x * 123.34); y = fract(y * 456.21)
    d = x * (x + 45.32) + y * (y + 45.32)
    return fract((x + d) * (y + d))


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def macchia(specie):
    q = (np.arange(LATO) + 0.5) / LATO
    lx, ly = np.meshgrid(q, q)
    fitte = 13.0 if specie == 1 else 9.0
    ix, iy = np.floor(lx * fitte), np.floor(ly * fitte)
    fx, fy = lx * fitte - ix, ly * fitte - iy
    d = np.full_like(lx, 9.0); num = np.zeros_like(lx)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx, cy = ix + ox, iy + oy
            rx = (ox + h21(cx, cy) - fx) * (2.4 if specie == 1 else 1.0)
            dd = np.hypot(rx, oy + h21(cx + 9, cy + 9) - fy); meno = dd < d
            d = np.where(meno, dd, d); num = np.where(meno, h21(cx + 5, cy + 5), num)
    disco = 1 - liscio(0.36, 0.47, np.hypot(lx - 0.5, (ly - 0.5) * 1.08))
    return np.stack([(1 - liscio(0.30, 0.52, d)) * disco, num, 1 - liscio(0.1, 0.5, d) * 0.35], -1)


def tavola():
    tele = [fiori(7), aghi(5), aceri(3), lunghe(11)]
    righe = []
    for k in range(3):
        q = []
        for i, t in enumerate(tele):
            if k == 0:
                q.append(macchia(i))
            elif k == 1:
                # pochi toni per foglia, come dati a pennello
                q.append(np.stack([t.pieno.astype(float), t.num, np.round(np.clip(t.luce, 0, 1) * 15) / 15], -1))
            else:
                q.append(np.stack([np.clip(t.kx / PIEGA, -1, 1) * 0.5 + 0.5, np.clip(t.ky / PIEGA, -1, 1) * 0.5 + 0.5, (0.45 + 0.6 * t.luce) / OMBRA], -1))
        righe.append(np.concatenate([np.concatenate(q[:2], 1), np.concatenate(q[2:], 1)], 0))
    return np.concatenate(righe, 0)


if __name__ == '__main__':
    t = tavola()
    im = Image.fromarray((np.clip(t, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGB')
    if '--anteprima' in sys.argv:
        c = Path(sys.argv[sys.argv.index('--anteprima') + 1]); c.mkdir(parents=True, exist_ok=True)
        im.save(c / 'foglie.png')
    else:
        im.save(RADICE / 'godot' / 'texture' / 'antico' / 'foglie.png', optimize=True)
    f = t[2 * LATO:4 * LATO, :, 0]
    print('foglie: %d x %d; piene al %s per cento' % (*im.size, [int(100 * f[(i // 2) * LATO:(i // 2 + 1) * LATO, (i % 2) * LATO:(i % 2 + 1) * LATO].mean()) for i in range(4)]))
