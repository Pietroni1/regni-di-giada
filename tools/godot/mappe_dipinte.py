#!/usr/bin/env python3
"""Le carte dipinte: il mondo dei tre regni e le mappe lontane viste dall'alto, a pennello, dai dati veri del terreno.

  python3 tools/godot/mappe_dipinte.py [--solo mondo,selva] [--anteprima cartella]

Legge godot/dati/gioco.json, terreno.bin e mappe.bin (`npm run godot:dati`) e scrive godot/texture/mappe/<id>.webp:
`mondo` copre da -300 a +300 metri, le altre tutta la griglia delle loro altezze (gioco.json -> MAPPE[id].griglia).
Il nord (z negativa) sta in alto. Le usano la mappa grande e la minimappa: nel gioco non si dipinge più niente a ogni avvio.
Dopo: tools/banco/importa.sh. Va rilanciato quando cambiano terreno, villaggi, luoghi o piante.
"""
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

RADICE = Path(__file__).resolve().parents[2]
DATI = RADICE / 'godot' / 'dati'
USCITA = RADICE / 'godot' / 'texture' / 'mappe'
SS = 2                                   # si dipinge al doppio e si riduce: orli puliti
INCHIOSTRO = (26, 30, 58)
NUDA = ((92, 76, 56), (146, 124, 92))      # la carta dove non c'è disegno


def hexa(s):
    s = s.lstrip('#')
    return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))


def mescola(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def grande(a, n):
    """Ingrandisce una griglia (float) a n x n, morbida."""
    return np.asarray(Image.fromarray(a.astype(np.float32), 'F').resize((n, n), Image.BICUBIC))


def nube(n, cella, seme, ottave=3):
    """Rumore morbido 0-1: macchie larghe `cella` pixel."""
    r = np.random.default_rng(seme)
    out = np.zeros((n, n), np.float32)
    tot, amp = 0.0, 1.0
    for _ in range(ottave):
        k = max(2, int(math.ceil(n / cella)) + 1)
        out += amp * grande(r.random((k, k), np.float32), n)
        tot += amp
        amp *= 0.5
        cella = max(2.0, cella * 0.5)
    return np.clip(out / tot, 0, 1)


def liscia(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def verso(c, colore, f):
    f = np.clip(f, 0, 1)[..., None]
    c += (np.array(colore, np.float32) - c) * f


# ------------------------------------------------------------------ la patina: carta vecchia, inchiostro, poche terre
# Dal 26 dicembre tutto il gioco è nello stile antico, e la mappa era rimasta verde e azzurra. Chi dipinge continua a usare i colori veri; in fondo ognuno va sulla sua terra:
# (tinta di partenza in gradi, cupo, mezzo, chiaro)
TERRE = [
    (-30, (44, 14, 14), (124, 40, 36), (208, 124, 98)),      # rosa: i ciliegi, rosso sangue
    (8, (42, 13, 10), (134, 38, 24), (214, 104, 66)),        # rosso: i tetti della Fenice, i petali dell'Arena
    (28, (40, 24, 14), (128, 76, 42), (216, 160, 100)),      # ruggine: aceri, sabbia della Distesa
    (48, (38, 28, 19), (122, 96, 62), (218, 190, 142)),      # ocra: strade, terra battuta
    (95, (26, 28, 17), (84, 84, 48), (170, 158, 102)),       # prati: muschio secco
    (150, (17, 24, 19), (54, 68, 52), (136, 142, 106)),      # boschi
    (195, (11, 20, 24), (40, 68, 74), (126, 150, 142)),      # acqua: piombo e verderame
    (235, (15, 17, 24), (56, 60, 68), (150, 146, 138)),      # blu: ardesia
]
PIETRA = ((26, 21, 18), (108, 96, 82), (222, 206, 174))      # ciò che è grigio: roccia, neve, lastricati


def patina(im, seme=0, bordo=True):
    """Da un dipinto a colori vivi a una carta vecchia: terre al posto dei colori, toni a scalini, fibre, macchie, pieghe, orli bruciati."""
    n = im.size[0]
    c = np.asarray(im.convert('RGB')).astype(np.float32) / 255
    alto, basso = c.max(-1), c.min(-1)
    d = np.maximum(alto - basso, 1e-4)
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    tinta = np.where(alto == r, ((g - b) / d) % 6, np.where(alto == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    tinta = np.where(tinta > 300, tinta - 360, tinta)
    viva = liscia(0.07, 0.30, d / np.maximum(alto, 1e-3))[..., None]
    luce = r * 0.34 + g * 0.50 + b * 0.16
    fibra = nube(n, 3, seme + 70, 1) * 0.5 + grande(np.random.default_rng(seme + 71).random((n // 2, max(2, n // 46)), np.float32), n) * 0.5      # fibre lunghe, da sinistra a destra
    macchia = nube(n, n / 3.2, seme + 72, 4)
    # i toni si fermano su scalini; la carta li fa tremare un poco, come il colore che si asciuga
    t = np.clip((luce - 0.10) / 0.82, 0, 1) ** 1.16
    t = np.clip(np.round(t * 15 + (fibra - 0.5) * 0.8) / 15, 0, 1)
    gradi = [q[0] for q in TERRE]
    def tavola(k):
        return np.stack([np.interp(tinta, gradi, [q[k][i] for q in TERRE]) for i in range(3)], -1)
    su, giu = np.clip(t * 2 - 1, 0, 1)[..., None], np.clip(t * 2, 0, 1)[..., None]
    terra = tavola(1) * (1 - giu) + tavola(2) * giu
    terra += (tavola(3) - terra) * su
    P = [np.array(q, np.float32) for q in PIETRA]
    sasso = P[0] * (1 - giu) + P[1] * giu
    sasso += (P[2] - sasso) * su
    o = sasso + (terra - sasso) * viva
    o *= (0.93 + 0.14 * fibra)[..., None]
    o += (np.array((70, 46, 28), np.float32) - o) * (liscia(0.56, 0.80, macchia) * 0.26)[..., None]           # macchie di tè e di umido
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
    for k, dove in ((0, 0.335), (0, 0.668), (1, 0.50)):                                                         # le pieghe: la carta è stata in tasca a qualcuno
        q = ((xx if k == 0 else yy) - dove + (nube(n, n / 5, seme + 80 + int(dove * 100) + k, 2) - 0.5) * 0.004) * n
        o *= (1 - 0.20 * np.exp(-((q - 1.2) / 1.5) ** 2) - 0.05 * np.exp(-((q - 4) / 9.0) ** 2))[..., None]
        o += (np.array((236, 212, 168), np.float32) - o) * (0.15 * np.exp(-((q + 1.6) / 1.4) ** 2))[..., None]
    if bordo:                                                                                                    # gli orli: bruni, poi neri
        d = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy)) + (nube(n, n / 14, seme + 74, 4) - 0.5) * 0.045
        o += (np.array((58, 34, 20), np.float32) - o) * ((1 - liscia(0.012, 0.085, d)) * 0.72)[..., None]
        o += (np.array((17, 11, 9), np.float32) - o) * (1 - liscia(0.002, 0.030, d))[..., None]
    return Image.fromarray(np.clip(o, 0, 255).astype(np.uint8), 'RGB')


class Carta:
    """Una carta quadrata: metri da `x0`,`z0` per `lato` metri, `n` pixel di lato (prima della riduzione)."""

    def __init__(self, x0, z0, lato, px, seme):
        self.x0, self.z0, self.lato, self.px = x0, z0, lato, px
        self.n = px * SS
        self.k = self.n / lato               # pixel per metro
        self.seme = seme

    def p(self, x, z):
        return ((x - self.x0) * self.k, (z - self.z0) * self.k)

    # ---------------------------------------------------------------- terreno
    def rilievo(self, h, monti=None, storto=None):
        """Luce radente da nord-ovest, inchiostro nelle pieghe, filo chiaro sulle creste.
        monti: da quale quota in su la roccia si corruga (i monti di confine sono una rampa liscia: sulla carta servono creste);
        storto: maschera 0-1 di dove spostare un poco le quote (il confine è un quadrato, e i laghi ci finivano contro a filo di squadra)."""
        n = self.n
        H = grande(h, n)
        if storto is not None:
            f = storto(n)
            yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
            sx = (nube(n, 46 * SS, self.seme + 40) - 0.5) * 46 * self.k * f
            sz = (nube(n, 46 * SS, self.seme + 41) - 0.5) * 46 * self.k * f
            H = H[np.clip(yy + sz, 0, n - 1).astype(np.int32), np.clip(xx + sx, 0, n - 1).astype(np.int32)]
            H = self.sfoca(H, 0.8 * self.k) * f + H * (1 - f)
        if monti is not None:
            alto = liscia(monti, monti + 16, H)
            creste = 1 - np.abs(nube(n, 58 * SS, self.seme + 42, 4) * 2 - 1) * 2.4
            fini = 1 - np.abs(nube(n, 24 * SS, self.seme + 43, 3) * 2 - 1) * 2.4
            H = H + alto * (np.clip(creste, -0.4, 1) * 22 + np.clip(fini, -0.4, 1) * 7)
        gy, gx = np.gradient(H, 1.0 / self.k)
        self.H = H
        self.pend = np.hypot(gx, gy)
        luce = (-(gx + gy) * 0.75) / np.sqrt(1 + gx * gx + gy * gy)
        lisc = self.sfoca(H, 3.2 * self.k)
        self.piega = (H - lisc)              # >0 cresta, <0 conca
        return luce

    def sfoca(self, a, r):
        """Sfocatura svelta di una griglia float (riduce, sfoca, ingrandisce)."""
        n = self.n
        m = max(32, int(n / max(1.0, r)))
        return grande(np.asarray(Image.fromarray(a.astype(np.float32), 'F').resize((m, m), Image.BOX)), n)

    def ombreggia(self, c, luce, forza=1.0):
        su = np.clip(luce, 0, 1) * forza
        giu = np.clip(-luce, 0, 1) * forza
        c += (np.array((255, 246, 214), np.float32) - c) * (np.clip(su, 0, 0.55) * 0.72)[..., None]
        c += (np.array((24, 34, 84), np.float32) - c) * (np.clip(giu, 0, 0.75) * 0.80)[..., None]
        cresta = np.clip(self.piega / 3.0, 0, 1) * liscia(0.25, 0.8, self.pend + np.abs(self.piega) * 0.12)
        conca = np.clip(-self.piega / 3.0, 0, 1)
        c += (np.array((255, 250, 228), np.float32) - c) * (cresta * 0.30)[..., None]
        c += (np.array(INCHIOSTRO, np.float32) - c) * (conca * 0.34)[..., None]

    def acqua(self, c, prof, basso, alto, riva=(236, 244, 232)):
        """prof: metri d'acqua (>0 sotto). Riva chiara, onde a filo che seguono la costa, più cupa al largo."""
        dentro = liscia(-0.02, 0.10, prof)
        n = self.n
        tono = np.clip(prof / 4.0, 0, 1)[..., None]
        col = np.array(basso, np.float32) * (1 - tono) + np.array(alto, np.float32) * tono
        # fili d'onda paralleli alla riva, che si perdono al largo
        d = prof * 2.2 + (nube(n, 60 * SS, self.seme + 5) - 0.5) * 1.6
        filo = np.clip(1 - np.abs((d % 1.0) - 0.5) * 9.0, 0, 1) * np.clip(1 - prof / 3.4, 0, 1) * liscia(0.25, 0.6, nube(n, 26 * SS, self.seme + 6))
        col += (np.array((214, 238, 246), np.float32) - col) * (filo * 0.42)[..., None]
        c += (col - c) * dentro[..., None]
        bordo = np.exp(-((prof - 0.05) / 0.16) ** 2)
        c += (np.array(riva, np.float32) - c) * (np.clip(bordo, 0, 1) * 0.62)[..., None]
        fuori = np.exp(-((prof + 0.35) / 0.28) ** 2)
        c += (np.array(INCHIOSTRO, np.float32) - c) * (np.clip(fuori, 0, 1) * 0.20)[..., None]

    def grana(self, c):
        """Il pennello e la carta: chiazze larghe, setole, grana fine."""
        n = self.n
        c *= (1 + (nube(n, 90 * SS, self.seme + 1) - 0.5) * 0.20)[..., None]
        r = np.random.default_rng(self.seme + 2)
        set_ = grande(r.random((n // (2 * SS), n // (9 * SS)), np.float32), n)
        c *= (1 + (set_ - 0.5) * 0.055)[..., None]
        c *= (1 + (grande(r.random((n // SS, n // SS), np.float32), n) - 0.5) * 0.045)[..., None]

    def inizia(self, c):
        self.im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
        self.sopra = Image.new('RGBA', self.im.size, (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.sopra)

    def posa(self, sfoca=0.0):
        s = self.sopra
        if sfoca > 0:
            s = s.filter(ImageFilter.GaussianBlur(sfoca * SS))
        self.im = Image.alpha_composite(self.im, s)
        self.sopra = Image.new('RGBA', self.im.size, (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.sopra)

    # ---------------------------------------------------------------- cose disegnate
    def linea(self, pts, larga, colore, chiusa=False):
        q = [self.p(x, z) for x, z in pts]
        if chiusa:
            q.append(q[0])
        w = max(1, int(round(larga * self.k)))
        self.d.line(q, fill=colore, width=w, joint='curve')
        for a in (q[0], q[-1]):
            self.d.ellipse((a[0] - w / 2, a[1] - w / 2, a[0] + w / 2, a[1] + w / 2), fill=colore)

    def disco(self, x, z, r, colore, bordo=None, spesso=0.4):
        a = self.p(x, z)
        q = r * self.k
        self.d.ellipse((a[0] - q, a[1] - q, a[0] + q, a[1] + q), fill=colore, outline=bordo, width=max(1, int(spesso * self.k)) if bordo else 0)

    def quadro(self, x, z, hw, hd, c, s, colore, bordo=None):
        """Un rettangolo girato come gli ostacoli del gioco (x locale = cos,-sin; z locale = sin,cos)."""
        pts = []
        for lx, lz in ((-hw, -hd), (hw, -hd), (hw, hd), (-hw, hd)):
            pts.append(self.p(x + lx * c + lz * s, z - lx * s + lz * c))
        self.d.polygon(pts, fill=colore, outline=bordo)
        return pts

    def tetto(self, x, z, hw, hd, c, s, colore):
        """Una casa dall'alto: ombra a terra, due falde (una in luce), il colmo."""
        o = 0.9
        self.quadro(x + o, z + o, hw + 0.7, hd + 0.7, c, s, (14, 18, 48, 105))
        pts = self.quadro(x, z, hw + 0.6, hd + 0.6, c, s, colore + (255,), INCHIOSTRO + (255,))
        lungo = hw >= hd
        a, b, e, f = pts
        if lungo:
            m1, m2 = _mezzo(a, f), _mezzo(b, e)
            f1, f2 = [a, b, m2, m1], [m1, m2, e, f]
        else:
            m1, m2 = _mezzo(a, b), _mezzo(f, e)
            f1, f2 = [a, m1, m2, f], [m1, b, e, m2]
        chiaro = tuple(int(v) for v in mescola(colore, (255, 236, 200), 0.30))
        scuro = tuple(int(v) for v in mescola(colore, (16, 18, 52), 0.36))
        luce1 = _su_sinistra(f1) >= _su_sinistra(f2)
        self.d.polygon(f1, fill=(chiaro if luce1 else scuro) + (255,))
        self.d.polygon(f2, fill=(scuro if luce1 else chiaro) + (255,))
        self.d.line([m1, m2], fill=tuple(int(v) for v in mescola(colore, (255, 244, 214), 0.62)) + (255,), width=max(1, int(0.45 * self.k)))
        self.d.line(pts + [pts[0]], fill=INCHIOSTRO + (230,), width=max(1, int(0.32 * self.k)))

    def albero(self, specie, x, z, s, tinta=None):
        r = np.random.default_rng(int(abs(x * 37 + z * 91)) + 7)
        a = self.p(x, z)
        k = self.k * s
        T = {'pino': ((30, 74, 74), (84, 140, 110)), 'bambu': ((66, 118, 62), (164, 204, 112)), 'ciliegio': ((176, 92, 132), (255, 206, 222)),
             'acero': ((170, 74, 38), (250, 172, 88)), 'cespuglio': ((62, 100, 56), (132, 168, 92))}
        if specie == 'roccia':
            q = 1.25 * k
            pts = [(a[0] + math.cos(t) * q * r.uniform(0.75, 1.15), a[1] + math.sin(t) * q * r.uniform(0.6, 0.95)) for t in np.linspace(0, math.tau, 7)[:-1]]
            self.d.polygon([(p[0] + 0.5 * k, p[1] + 0.6 * k) for p in pts], fill=(16, 20, 50, 95))
            col = tinta or (132, 134, 148)
            self.d.polygon(pts, fill=col + (255,), outline=INCHIOSTRO + (200,))
            self.d.polygon([pts[2], pts[3], pts[4], a], fill=tuple(int(v) for v in mescola(col, (255, 250, 236), 0.42)) + (255,))
            return
        buio, luce = T.get(specie, T['pino'])
        if tinta:
            buio, luce = tuple(int(v) for v in mescola(tinta, (14, 22, 54), 0.52)), tuple(int(v) for v in mescola(tinta, (255, 250, 224), 0.24))
        if specie == 'pino':
            q = 2.5 * k
            self.d.ellipse((a[0] - q * 0.7 + 0.8 * k, a[1] - q * 0.35 + 0.5 * k, a[0] + q * 0.9 + 0.8 * k, a[1] + q * 0.5 + 0.5 * k), fill=(14, 18, 48, 95))
            for i in range(3):               # tre palchi, il più alto in luce
                w = q * (0.95 - i * 0.26)
                y = a[1] - i * q * 0.52
                col = mescola(buio, luce, i / 2.0)
                self.d.polygon([(a[0], y - q * 0.80), (a[0] + w, y + q * 0.22), (a[0] + w * 0.3, y + q * 0.10), (a[0] - w * 0.3, y + q * 0.10), (a[0] - w, y + q * 0.22)], fill=tuple(int(v) for v in col) + (255,))
            return
        q = {'bambu': 1.9, 'cespuglio': 1.2}.get(specie, 2.7) * k
        self.d.ellipse((a[0] - q * 0.8 + 0.7 * k, a[1] - q * 0.4 + 0.8 * k, a[0] + q + 0.7 * k, a[1] + q * 0.7 + 0.8 * k), fill=(14, 18, 48, 90))
        for i in range(7):                   # una chioma a batuffoli, più chiara verso la luce
            t = i / 6.0
            ang = r.uniform(0, math.tau)
            dist = q * 0.55 * (1 - t * 0.55)
            cx = a[0] + math.cos(ang) * dist - q * 0.22 * t
            cy = a[1] + math.sin(ang) * dist * 0.75 - q * 0.30 * t
            w = q * (0.62 - 0.22 * t)
            col = mescola(buio, luce, t)
            self.d.ellipse((cx - w, cy - w * 0.86, cx + w, cy + w * 0.86), fill=tuple(int(v) for v in col) + (255,))

    def rupe(self, forma, x, z, giro, misura, largo, alto, roccia, erba=None):
        """Una roccia scolpita (godot/modelli/rupi.glb) vista dall'alto: ombra lunga quanto è alta, fianchi scuri, la cima chiara spostata verso la luce."""
        r = np.random.default_rng(int(abs(x * 31 + z * 57)) + 3)
        prof = {'bastione': 0.55, 'mura_rotte': 0.22, 'salto': 0.45, 'arco': 0.30}.get(forma, 0.86)      # quanto è profonda rispetto a quanto è larga
        c, s = math.cos(giro), math.sin(giro)
        ombra = min(alto * misura * 0.10, 5.0)

        def orlo(k, dx=0.0, dz=0.0, lati=18, mosso=0.10, da=0.0, a=math.tau, cx=0.0, cz=0.0, rx=1.0, rz=1.0):
            pts = []
            for i in range(lati):
                t = da + (a - da) * i / lati
                q = k * misura * (1 + mosso * math.cos(3 * t + x) + mosso * 0.7 * math.cos(5 * t + z) + mosso * 0.6 * float(r.uniform(-1, 1)))
                lx, lz = cx * misura + math.cos(t) * q * rx, cz * misura + math.sin(t) * q * rz
                pts.append(self.p(x + dx + lx * c + lz * s, z + dz - lx * s + lz * c))
            return pts
        buio, piena = mescola(roccia, (18, 20, 54), 0.42), mescola(roccia, (255, 246, 222), 0.16)
        cima = mescola(roccia, (255, 246, 222), 0.46)
        tinta = lambda v, al=255: tuple(int(q) for q in v) + (al,)

        def blocco(k, **come):
            stato = r.bit_generator.state
            for passo in (1.0, 0.55):
                r.bit_generator.state = stato
                self.d.polygon(orlo(k * 1.02, ombra * passo, ombra * passo * 1.1, **come), fill=(14, 18, 48, 62))
            r.bit_generator.state = stato
            self.d.polygon(orlo(k, **come), fill=tinta(buio), outline=INCHIOSTRO + (255,))
            r.bit_generator.state = stato
            self.d.polygon(orlo(k * 0.86, -ombra * 0.10, -ombra * 0.14, **come), fill=tinta(piena))
            r.bit_generator.state = stato
            self.d.polygon(orlo(k * 0.62, -ombra * 0.22, -ombra * 0.30, **come), fill=tinta(erba if erba else cima))
        if forma == 'arco':                          # due piedi e il ponte di pietra che li unisce
            for cx, q in ((-13.8, 5.4), (13.8, 4.8)):
                blocco(q, cx=cx, lati=12)
            blocco(12.5, rz=0.24, lati=22, mosso=0.05)
        elif forma == 'torre_rotta':                 # una canna vuota
            blocco(largo * 0.62, lati=16, mosso=0.05)
            self.d.polygon(orlo(largo * 0.30, lati=12), fill=tinta(mescola(roccia, (12, 12, 40), 0.72)), outline=INCHIOSTRO + (200,))
        else:
            blocco(largo * (0.80 if forma.startswith('stelo') else 0.92), rz=prof, lati=26 if forma == 'bastione' else 18, mosso=0.07 if forma == 'mura_rotte' else 0.10)

    def strade(self, segmenti, larga=2.6):
        for s in segmenti:
            self.linea([(s[0], s[1]), (s[2], s[3])], larga + 1.5, (58, 44, 44, 130))
        for s in segmenti:
            self.linea([(s[0], s[1]), (s[2], s[3])], larga, (222, 196, 148, 255))

    def nuvole(self, forza=1.0, da=0.80):
        """Agli orli il disegno finisce: resta la carta nuda, macchiata (fuori c'è solo monte e nebbia)."""
        n = self.n
        yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n * 2 - 1
        d = np.maximum(np.abs(xx), np.abs(yy)) + (nube(n, 120 * SS, self.seme + 9) - 0.5) * 0.24
        v = liscia(da, da + 0.17, d) * forza
        c = np.asarray(self.im.convert('RGB')).astype(np.float32)
        nub = nube(n, 70 * SS, self.seme + 10)
        col = np.array(NUDA[0], np.float32) + (np.array(NUDA[1], np.float32) - np.array(NUDA[0], np.float32)) * nub[..., None]
        c += (col - c) * v[..., None]
        self.im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')

    def salva(self, nome, anteprima=None):
        USCITA.mkdir(parents=True, exist_ok=True)
        im = patina(self.im.convert('RGB').resize((self.px, self.px), Image.LANCZOS), self.seme)
        f = USCITA / f'{nome}.webp'
        im.save(f, 'WEBP', quality=88, method=6)
        if anteprima:
            Path(anteprima).mkdir(parents=True, exist_ok=True)
            im.save(Path(anteprima) / f'{nome}.png')
        print(f'{nome}: {self.px} px, {f.stat().st_size // 1024} KB')


def _mezzo(a, b):
    return ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)


def _su_sinistra(pts):
    """Quanto una falda guarda a nord-ovest, dov'è la luce."""
    return -(sum(p[0] for p in pts) + sum(p[1] for p in pts)) / len(pts)


# ------------------------------------------------------------------ il mondo dei tre regni
def terreno_mondo():
    b = (DATI / 'terreno.bin').read_bytes()
    lh, ph, lp, pp = struct.unpack_from('<IfIf', b, 4)
    o = 20
    h = np.frombuffer(b, '<f4', lh * lh, o).reshape(lh, lh)
    o += lh * lh * 4
    a = np.frombuffer(b, np.uint8, lp * lp * 4, o).reshape(lp, lp, 4).astype(np.float32) / 255
    o += lp * lp * 4
    q = np.frombuffer(b, np.uint8, lp * lp * 4, o).reshape(lp, lp, 4).astype(np.float32) / 255
    return h, a, q


def mondo(G, anteprima):
    meta = float(G['costanti']['WORLD_HALF'])
    m = Carta(-meta, -meta, meta * 2, 1536, 11)
    n = m.n
    h, pa, pb = terreno_mondo()
    def confine(n):                                  # dove il confine quadrato va storto: a cavallo dei piedi dei monti
        yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n * 2 - 1
        d = np.maximum(np.abs(xx), np.abs(yy)) * meta
        fuori = liscia(206, 226, d)
        for l in G['LUOGHI']:                        # i luoghi accanto al confine restano dove sono
            q = np.hypot(xx * meta - l['x'], yy * meta - l['z'])
            fuori = fuori * liscia(26, 46, q)
        return fuori
    luce = m.rilievo(h, 15.0, confine)
    c = np.zeros((n, n, 3), np.float32) + np.array((118, 156, 88), np.float32)
    # prati di due verdi, a chiazze larghe
    verso(c, (150, 178, 96), liscia(0.42, 0.66, nube(n, 130 * SS, 21)) * 0.8)
    verso(c, (92, 142, 96), liscia(0.50, 0.75, nube(n, 90 * SS, 22)) * 0.7)
    # ogni regno tinge un poco le sue terre
    for kid, v in G['villaggi'].items():
        yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / m.k
        d = np.hypot(xx + m.x0 - v['x'], yy + m.z0 - v['z'])
        verso(c, {'fenice': (190, 150, 84), 'tigre': (72, 128, 78), 'drago': (112, 170, 126)}[kid], (1 - liscia(60, 135, d)) * 0.46)
    dis = (nube(n, 14 * SS, 23, 2) - 0.5) * 0.55     # orli frastagliati fra un colore e l'altro
    W = lambda a, i: np.clip(grande(a[..., i], n) * 1.25 + dis * np.clip(grande(a[..., i], n) * 4, 0, 1), 0, 1)
    verso(c, (184, 176, 108), W(pa, 0) * 0.85)       # erba secca
    verso(c, (64, 108, 76), W(pa, 1) * 0.9)          # bosco
    verso(c, (222, 202, 150), W(pa, 2))              # sabbia
    verso(c, (146, 112, 84), W(pa, 3) * 0.9)         # terra
    verso(c, (142, 146, 166), W(pb, 0))              # roccia
    verso(c, (238, 244, 252), np.maximum(W(pb, 1), liscia(46, 66, m.H + (nube(n, 20 * SS, 24) - 0.5) * 14)))   # neve
    verso(c, (196, 184, 164), W(pb, 2) * 0.95)       # lastricato
    m.grana(c)
    m.ombreggia(c, luce, 1.0)
    m.acqua(c, -m.H, (104, 176, 196), (34, 78, 138))
    m.inizia(c)
    m.strade(G['strade'])
    for l in G['LUOGHI']:                            # i sentieri dei luoghi
        cc, ss = math.cos(l.get('rot', 0)), math.sin(l.get('rot', 0))
        for t in l.get('sentieri') or []:
            m.linea([(l['x'] + x * cc + z * ss, l['z'] - x * ss + z * cc) for x, z in t], 1.7, (214, 190, 150, 235))
    m.posa()
    # mura dei villaggi: tratti attorno alla piazza, aperti sulle porte
    R = float(G['costanti']['WALL_RADIUS'])
    for kid, v in G['villaggi'].items():
        am = sorted(G['mura'])
        for a in am:
            pts = []
            for t in (a - 0.052, a + 0.052):
                lx, lz = math.sin(t) * R, math.cos(t) * R
                pts.append((v['x'] + lx * v['cos'] + lz * v['sin'], v['z'] - lx * v['sin'] + lz * v['cos']))
            m.linea([(x + 0.7, z + 0.8) for x, z in pts], 2.6, (14, 18, 48, 70))
        for a in am:
            pts = []
            for t in (a - 0.052, a + 0.052):
                lx, lz = math.sin(t) * R, math.cos(t) * R
                pts.append((v['x'] + lx * v['cos'] + lz * v['sin'], v['z'] - lx * v['sin'] + lz * v['cos']))
            m.linea(pts, 2.6, INCHIOSTRO + (255,))
        for a in am:
            pts = []
            for t in (a - 0.052, a + 0.052):
                lx, lz = math.sin(t) * R, math.cos(t) * R
                pts.append((v['x'] + lx * v['cos'] + lz * v['sin'], v['z'] - lx * v['sin'] + lz * v['cos']))
            m.linea(pts, 1.6, (232, 220, 202, 255))
    m.posa()
    cose = []
    for sp, elenco in G['vegetazione'].items():
        cose += [(e[2], sp, e) for e in elenco if e[1] > -0.5]
    tetti = {'fenice': (176, 62, 50), 'tigre': (74, 92, 84), 'drago': (44, 116, 122)}
    for o in G['ostacoli']:
        if o['t'] == 'box':
            cose.append((o['z'], 'casa', o))
        elif o.get('r', 0) >= 1.1 and not any(abs(math.hypot(o['x'] - v['x'], o['z'] - v['z']) - R) < 3.5 for v in G['villaggi'].values()):
            cose.append((o['z'], 'tondo', o))        # (le mura sono file di tondi: quelle si disegnano per conto loro)
    cose.sort(key=lambda e: e[0])
    neve = next((l for l in G['LUOGHI'] if l['id'] == 'borgo'), None)
    for _, sp, e in cose:
        if sp == 'casa':
            col = (150, 142, 140)
            for kid, v in G['villaggi'].items():
                if math.hypot(e['x'] - v['x'], e['z'] - v['z']) < 46:
                    col = tetti[kid]
            if neve and math.hypot(e['x'] - neve['x'], e['z'] - neve['z']) < 60:
                col = (206, 220, 240)
            if min(e['hw'], e['hd']) < 0.7:          # muretti e steccati: solo una riga
                m.quadro(e['x'], e['z'], max(0.45, e['hw']), max(0.45, e['hd']), e['cos'], e['sin'], (120, 108, 108, 255), INCHIOSTRO + (220,))
            else:
                m.tetto(e['x'], e['z'], e['hw'], e['hd'], e['cos'], e['sin'], col)
        elif sp == 'tondo':
            m.disco(e['x'] + 0.5, e['z'] + 0.6, e['r'], (14, 18, 48, 80))
            m.disco(e['x'], e['z'], e['r'], (176, 172, 178, 255), INCHIOSTRO + (230,), 0.35)
        else:
            tinta = (214, 226, 242) if sp == 'pino' and e[1] > 40 else None
            m.albero(sp, e[0], e[2], e[3], tinta)
    m.posa()
    m.nuvole(1.0, 0.845)
    m.salva('mondo', anteprima)


# ------------------------------------------------------------------ le mappe lontane
def _petalo(m, x, z, a, lungo, mezzo, dentro, fuori, orlo, spesso=0.5, tagliato=0.0, vene=0.0, da=0.0):
    """Un petalo visto dall'alto: il piede in (x, z), la punta verso l'angolo `a` (come le porte: sin a, cos a). `tagliato`: quanta punta manca."""
    d, l = (math.sin(a), math.cos(a)), (math.cos(a), -math.sin(a))
    sag = lambda t: (1 - t) * (0.562 + t * (1.611 + t * (3.322 - 1.452 * t)))          # la stessa di tools/effetti/arena.py
    ts = np.linspace(da, 1.0 - tagliato, 22)
    lato = lambda s, q=1.0: [(x + d[0] * lungo * t + l[0] * s * mezzo * sag(t) * q, z + d[1] * lungo * t + l[1] * s * mezzo * sag(t) * q) for t in ts]
    giro = lato(-1) + ([(px + 0.6 * math.sin(k * 5.0), pz + 0.6 * math.cos(k * 7.0)) for k, (px, pz) in enumerate(zip(np.linspace(lato(-1)[-1][0], lato(1)[-1][0], 6), np.linspace(lato(-1)[-1][1], lato(1)[-1][1], 6)))] if tagliato else []) + lato(1)[::-1]
    if fuori:
        m.d.polygon([m.p(*q) for q in giro], fill=fuori)
    if dentro:                                       # il cuore del petalo, più scuro verso il piede
        for k, q in enumerate((0.80, 0.62, 0.44)):
            giro2 = [(x + d[0] * lungo * t * (0.80 - 0.14 * k) + l[0] * s * mezzo * sag(t) * q, z + d[1] * lungo * t * (0.80 - 0.14 * k) + l[1] * s * mezzo * sag(t) * q) for s, tt in ((-1, ts), (1, ts[::-1])) for t in tt]
            m.d.polygon([m.p(*p) for p in giro2], fill=dentro[:3] + (int(dentro[3] * (0.35 + 0.2 * k)),))
    if vene:
        for q in (0.0, 0.42, -0.42):
            m.linea([(x + d[0] * lungo * t + l[0] * q * mezzo * sag(t), z + d[1] * lungo * t + l[1] * q * mezzo * sag(t)) for t in ts[: int(len(ts) * (0.86 - abs(q) * 0.4))]], vene, orlo[:3] + (150,))
    m.linea(giro, spesso, orlo, True)


def _loto(m, M, cx, cz):
    """L'Arena del Loto vista dall'alto: il campo col suo intarsio, le gradinate, le porte, e attorno i petali di pietra (dove li mette l'esportazione)."""
    giro = lambda r, a0=0.0, a1=360.0, n=90: [(cx + math.sin(math.radians(t)) * r, cz + math.cos(math.radians(t)) * r) for t in np.linspace(a0, a1, n)]
    ORO, SCURO, ROSSO, VINO = (232, 186, 104, 255), (70, 26, 44, 255), (190, 58, 58, 255), (126, 34, 50, 255)
    R = float(M.get('pavimento', 58))
    # i petali grandi: prima quelli di dietro
    for e in sorted(M.get('petali', []), key=lambda e: {'petalo_largo': 0, 'petalo_punta': 2}.get(e[0], 1)):
        x, z, a, q = float(e[1]), float(e[3]), float(e[4]), float(e[5])
        if e[0] == 'petalo_punta':
            _petalo(m, x, z, a + 2.2, 11, 5.0, (110, 30, 44, 200), (172, 56, 56, 255), SCURO, 0.6, vene=0.35, da=0.35)
            continue
        largo = e[0] == 'petalo_largo'
        lungo, mezzo = (17.5 * q, 8.2 * q) if largo else (14.5 * q, 6.6 * q)
        m.disco(x + math.sin(a) * 5 + 1.6, z + math.cos(a) * 5 + 1.6, mezzo * 0.9, (20, 14, 40, 90))
        _petalo(m, x - math.sin(a) * 1.5, z - math.cos(a) * 1.5, a, lungo, mezzo, (112, 28, 46, 235), (168, 46, 54, 255) if largo else (204, 66, 62, 255), ORO, 0.75, 0.42 if e[0] == 'petalo_rotto' else 0.0, 0.40)
        _petalo(m, x - math.sin(a) * 1.5, z - math.cos(a) * 1.5, a, lungo + 0.7, mezzo + 0.6, None, None, SCURO, 0.35, 0.42 if e[0] == 'petalo_rotto' else 0.0)
    # le gradinate: quattro giri di pietra con le scalette, fra una porta e l'altra
    for q in range(4):
        a0, a1 = q * 90 + 9.2, q * 90 + 80.8
        for g in range(4):
            r = 60.0 + 2.6 * g
            tono = 150 + 17 * g
            m.d.polygon([m.p(*p) for p in giro(r, a0, a1, 40) + giro(r + 2.6, a1, a0, 40)], fill=(tono + 10, tono - 4, tono - 2, 255))
            m.linea(giro(r, a0, a1, 40), 0.42, (74, 48, 66, 255))
        for k in range(10):
            t = math.radians(a0 + 0.4 + 7.08 * (k + 0.5))
            m.linea([(cx + math.sin(t) * 60.3, cz + math.cos(t) * 60.3), (cx + math.sin(t) * 70.0, cz + math.cos(t) * 70.0)], 1.0, (110, 84, 96, 220))
        m.linea(giro(70.5, a0, a1, 60), 0.9, (150, 60, 62, 255))
        for t in (a0, a1):
            t = math.radians(t)
            m.linea([(cx + math.sin(t) * 60, cz + math.cos(t) * 60), (cx + math.sin(t) * 70.6, cz + math.cos(t) * 70.6)], 0.8, (74, 48, 66, 255))
    # il campo: i corsi delle lastre, i viali, il giro di petali, il loto in mezzo
    for r in np.linspace(17, 49.5, 9):
        m.linea(giro(float(r)), 0.16, (120, 96, 104, 120))
    for i in range(64):
        a = math.tau * i / 64
        _petalo(m, cx + math.sin(a) * 49.6, cz + math.cos(a) * 49.6, a, 7.4, 2.5, None, (196, 92, 82, 215), (150, 96, 60, 230), 0.22)
    for i in range(4):
        a = math.tau * i / 4
        s, c = math.sin(a), math.cos(a)
        m.quadro(cx + s * 41, cz + c * 41, 2.6, 26, c, s, (150, 122, 130, 255))
        for lato in (-2.6, 2.6):
            m.linea([(cx + s * 15 + c * lato, cz + c * 15 - s * lato), (cx + s * 66 + c * lato, cz + c * 66 - s * lato)], 0.42, ORO)
        for k in range(6):
            m.disco(cx + s * (21 + 6.2 * k), cz + c * (21 + 6.2 * k), 1.35, ROSSO, ORO, 0.35)
        m.disco(cx + s * float(M['distNicchia']), cz + c * float(M['distNicchia']), 2.0, ROSSO, ORO, 0.4)
        m.linea([(cx + s * 67 + math.sin(a + t) * 7.3, cz + c * 67 + math.cos(a + t) * 7.3) for t in np.linspace(-1.6, 1.6, 24)], 0.7, (74, 48, 66, 255))
    m.linea(giro(59.2), 1.1, (92, 58, 74, 255))
    m.linea(giro(58.6), 0.5, ORO)
    m.disco(cx, cz, 15.6, (92, 62, 80, 255), ORO, 0.5)
    for quanti, sfasa, lungo, mezzo, colore in ((16, 0.5, 12.6, 2.5, VINO), (8, 0.5, 10.6, 3.3, (160, 46, 54, 255)), (8, 0.0, 7.8, 2.7, (208, 62, 60, 255))):
        for i in range(quanti):
            a = math.tau * (i + sfasa) / quanti
            _petalo(m, cx + math.sin(a) * 1.4, cz + math.cos(a) * 1.4, a, lungo, mezzo, None, colore, ORO, 0.30)
    m.disco(cx, cz, 2.3, (206, 150, 72, 255), SCURO, 0.35)
    # le pagode d'angolo: tre tetti uno sull'altro
    for i in range(4):
        a = math.radians(45 + 90 * i)
        for q, tono in ((4.6, (132, 40, 44)), (3.3, (158, 52, 50)), (2.0, (190, 72, 58))):
            m.tetto(cx + math.sin(a) * 92, cz + math.cos(a) * 92, q, q, math.cos(a), math.sin(a), tono)
    # le porte e i bracieri
    for i in range(8):
        a = math.tau * i / 8
        s, c = math.sin(a), math.cos(a)
        if i % 2 == 0:
            m.tetto(cx + s * 59, cz + c * 59, 5.2, 1.3, c, s, (150, 46, 48))
        for lato in ((-6.6, 6.6) if i % 2 == 0 else (0.0,)):
            m.disco(cx + s * 59 + c * lato, cz + c * 59 - s * lato, 1.15, (255, 196, 92, 255), SCURO, 0.4)


# ---------------------------------------------------------------- gli arrivi scolpiti (godot/script/arrivi.gd), di faccia come gli alberi
OSSO = (226, 212, 184, 255)


def _volto(m, x, z, s, corona=True):
    """Il Cantore, o un volto del coro: la testa, la corona di canne, gli occhi chiusi, la bocca dove passa la strada."""
    m.disco(x + 1.6 * s, z + 0.6 * s, 6.0 * s, (14, 18, 48, 90))
    if corona:
        for k in range(-4, 5):
            alto = (17.5 - abs(k) ** 1.5 * 0.75) * s
            m.linea([(x + k * 1.15 * s, z - 9.5 * s), (x + k * 1.45 * s, z - alto)], 1.5 * s, INCHIOSTRO + (255,))
            m.linea([(x + k * 1.15 * s, z - 9.5 * s), (x + k * 1.45 * s, z - alto)], 0.95 * s, (232, 196, 112, 255))
    testa = [(x + math.sin(a) * (5.6 + 0.5 * math.cos(a)) * s, z - 5.4 * s - math.cos(a) * 6.0 * s) for a in np.linspace(0, math.tau, 40)]
    m.d.polygon([m.p(*q) for q in testa], fill=(150, 152, 150, 255), outline=INCHIOSTRO + (255,))
    m.linea(testa, 0.5 * s, INCHIOSTRO + (255,))
    for sx in (-1, 1):
        m.linea([(x + sx * (1.1 + 0.6 * k) * s, z - (7.4 - 0.55 * math.sin(math.pi * k / 4)) * s) for k in range(5)], 0.55 * s, INCHIOSTRO + (255,))
    m.linea([(x, z - 8.6 * s), (x, z - 5.4 * s)], 0.8 * s, (112, 112, 116, 255))
    bocca = [(x + math.sin(a) * 2.5 * s, z - 0.2 * s - math.cos(a) * 4.2 * s) for a in np.linspace(-math.pi / 2, math.pi / 2, 16)]
    m.d.polygon([m.p(*q) for q in bocca + [(x + 2.5 * s, z + 0.6 * s), (x - 2.5 * s, z + 0.6 * s)]], fill=(48, 36, 40, 255), outline=INCHIOSTRO + (255,))
    m.disco(x, z - 1.8 * s, 0.9 * s, (255, 206, 120, 255))


def _paio(m, x, z, giro, s, lungo=4.9):
    """Un paio di costole viste da sopra: una sbarra d'osso di traverso, un po' arcuata."""
    c, n = math.cos(giro), math.sin(giro)
    q = [(x + (lx * c + lz * n) * s, z + (lz * c - lx * n) * s) for lx, lz in ((-lungo, -1.3), (-lungo * 0.55, -0.2), (0, 0), (lungo * 0.55, -0.2), (lungo, -1.3))]
    m.linea([(a + 0.9, b + 1.1) for a, b in q], 1.0 * s, (14, 18, 48, 70))
    m.linea(q, 1.5 * s, INCHIOSTRO + (255,))
    m.linea(q, 0.95 * s, OSSO)


def _cranio(m, x, z, giro, s):
    c, n = math.cos(giro), math.sin(giro)
    punto = lambda lx, lz: (x + (lx * c + lz * n) * s, z + (lz * c - lx * n) * s)
    orlo = [punto(math.sin(a) * (2.0 + 0.5 * math.cos(a - math.pi)), -math.cos(a) * 3.6) for a in np.linspace(0, math.tau, 30)]
    m.d.polygon([m.p(a + 1.0, b + 1.2) for a, b in orlo], fill=(14, 18, 48, 90))
    m.d.polygon([m.p(*q) for q in orlo], fill=OSSO, outline=INCHIOSTRO + (255,))
    m.linea(orlo, 0.45, INCHIOSTRO + (255,))
    for sx in (-1, 1):
        m.disco(*punto(sx * 1.05, -0.9), 0.62 * s, (196, 70, 34, 255), INCHIOSTRO + (255,), 0.3)
        m.linea([punto(sx * 1.3, 0.4), punto(sx * 2.9, 1.9), punto(sx * 3.0, 3.2)], 0.7 * s, INCHIOSTRO + (255,))


def _portale(m, x, z, s):
    for sx in (-1, 1):
        m.linea([(x + sx * 2.4 * s, z), (x + sx * 2.3 * s, z - 5.0 * s)], 1.3 * s, INCHIOSTRO + (255,))
        m.linea([(x + sx * 2.4 * s, z), (x + sx * 2.3 * s, z - 5.0 * s)], 0.8 * s, (202, 62, 48, 255))
    m.linea([(x - 3.6 * s, z - 5.5 * s), (x, z - 5.1 * s), (x + 3.6 * s, z - 5.5 * s)], 1.7 * s, INCHIOSTRO + (255,))
    m.linea([(x - 3.4 * s, z - 5.4 * s), (x, z - 5.0 * s), (x + 3.4 * s, z - 5.4 * s)], 1.0 * s, (202, 62, 48, 255))


def _radura(m, R, cx, cz):
    """La Radura delle Canne Cantanti: terra pestata, il giaciglio a spirale, i mazzi di canne con la bocca nera e, a nord, la porta (questa vista di fronte, come sulle carte vecchie)."""
    x0, z0 = cx + R['x'], cz + R['z']
    m.disco(x0, z0, R['piano'] - 0.5, (120, 88, 54, 120))
    m.disco(x0, z0, 9.0, (150, 112, 70, 130))
    for k in range(7):
        q = [(x0 + math.cos(t) * r, z0 + math.sin(t) * r) for t, r in ((k * math.tau / 7 + j * 0.24, 1.2 + j * 0.62) for j in range(9))]
        m.linea(q, 1.0, INCHIOSTRO + (255,)); m.linea(q, 0.55, (222, 194, 132, 255))
    for x, z, alta, quante in R['mazzi']:
        d = math.hypot(x, z)
        for k in range(quante):                    # la più alta dietro, le altre davanti e di lato
            avanti, lato = ((-0.9, 0.0), (0.7, -1.0), (0.7, 1.0), (-0.9, 1.9))[k]
            px, pz = x0 + x - x / d * avanti - z / d * lato, z0 + z - z / d * avanti + x / d * lato
            r = (1.45, 1.2, 1.05, 1.0)[k]
            m.disco(px, pz, r, (226, 204, 150, 255), INCHIOSTRO + (255,), 0.45)
            m.disco(px, pz, r * 0.45, (44, 32, 26, 255))
    px, pz = x0 + R['porta'][0], z0 + R['porta'][1] + 2.0
    for colore, piu in ((INCHIOSTRO + (255,), 0.7), ((214, 178, 116, 255), 0.0)):
        for s in (-1, 1):
            m.linea([(px + s * 3.1, pz), (px + s * 2.8, pz - 7.6)], 1.1 + piu, colore)
        m.linea([(px - 5.0, pz - 7.4), (px - 2.8, pz - 7.0), (px + 2.8, pz - 7.0), (px + 5.0, pz - 7.4)], 1.2 + piu, colore)
        m.linea([(px - 3.9, pz - 5.2), (px + 3.9, pz - 5.2)], 0.8 + piu, colore)


def arrivo_scolpito(m, M, mid, cx, cz):
    ax, az = cx + float(M['arrivo']['x']), cz + float(M['arrivo']['z'])
    for x, z, giro, s in sorted(M.get('reliquie', []), key=lambda q: q[1]):
        if mid == 'selva':
            _volto(m, cx + x, cz + z, s * 1.7)
        elif mid == 'lago':
            _portale(m, cx + x, cz + z, s * 1.7)
        else:
            for lz in (8.0, 6.3, 4.6):
                _paio(m, cx + x + lz * math.sin(giro) * s, cz + z + lz * math.cos(giro) * s, giro, s * 0.62)
            _cranio(m, cx + x, cz + z, giro, s * 0.9)
    if mid == 'selva':
        m.disco(ax - 7.0, az - 6.4, 4.2, (14, 18, 48, 90))
        m.disco(ax - 7.5, az - 7.0, 3.8, (172, 138, 84, 255), INCHIOSTRO + (255,), 0.5)
        m.disco(ax - 7.5, az - 7.0, 1.0, (120, 92, 56, 255), INCHIOSTRO + (220,), 0.3)
        _volto(m, ax, az + 29.0, 1.35)
        _radura(m, M['radura'], cx, cz)
    elif mid == 'distesa':
        S = M['scheletro']
        for v in S['vertebre']:
            m.disco(ax + v[0], az + v[2], 1.3 * v[5], OSSO, INCHIOSTRO + (255,), 0.35)
        dorso = sorted((c for c in S['costole']), key=lambda c: c[1])
        m.linea([(ax + c[0], az + c[1]) for c in dorso], 2.0, INCHIOSTRO + (255,))
        for c in dorso:
            _paio(m, ax + c[0], az + c[1], c[2], c[3])
        m.linea([(ax + c[0], az + c[1]) for c in dorso], 1.2, OSSO)
        x, z, giro, s = S['cappuccio']
        for k in range(-3, 4):                       # le costole del cappuccio, coricate tutte da una parte
            lz, lungo = k * 1.9, 7.0 - 0.55 * k * k
            q = [(ax + x + (lx * math.cos(giro) + (lz * (1 + 0.05 * lx)) * math.sin(giro)) * s, az + z + ((lz * (1 + 0.05 * lx)) * math.cos(giro) - lx * math.sin(giro)) * s) for lx in (0, lungo * 0.5, lungo)]
            m.linea(q, 1.3, INCHIOSTRO + (255,)); m.linea(q, 0.8, OSSO)
        m.linea([(ax + x - 6.2 * math.sin(giro), az + z - 6.2 * math.cos(giro)), (ax + x + 6.2 * math.sin(giro), az + z + 6.2 * math.cos(giro))], 1.9, INCHIOSTRO + (255,))
        m.linea([(ax + x - 6.0 * math.sin(giro), az + z - 6.0 * math.cos(giro)), (ax + x + 6.0 * math.sin(giro), az + z + 6.0 * math.cos(giro))], 1.2, OSSO)
        x, z, giro, s = S['cranio']
        _cranio(m, ax + x, az + z, giro, s)
    elif mid == 'lago':
        for sx in (-1, 1):                           # i due loti che si inchinano sulla strada
            q = [(ax + sx * 11.6, az + 10.0), (ax + sx * 12.0, az + 4.0), (ax + sx * 9.8, az + 0.2), (ax + sx * 7.2, az + 1.6)]
            m.linea(q, 1.5, INCHIOSTRO + (255,)); m.linea(q, 0.9, (190, 214, 190, 255))
            for fondo in (True, False):              # una campana di cinque petali che guarda in giù
                for k in (-2, 2, -1, 1, 0):
                    g = k * 0.42 + sx * 0.25; l = 4.6 - 0.35 * abs(k)
                    q = [(ax + sx * 7.0 + math.sin(g) * l * t + math.cos(g) * w, az + 1.8 + math.cos(g) * l * t - math.sin(g) * w) for t, w in ((0, -0.2), (0.45, -1.0), (0.8, -0.75), (1, 0), (0.8, 0.75), (0.45, 1.0), (0, 0.2))]
                    if fondo:
                        m.linea(q, 0.9, INCHIOSTRO + (255,), True)
                    else:
                        m.d.polygon([m.p(*e) for e in q], fill=(252, 236, 240, 255) if k % 2 == 0 else (244, 206, 218, 255))
                        m.linea([q[0], q[3]], 0.25, (222, 168, 188, 255))
        r, z = 14.0, cz - 63.0                       # l'anello di luna, e la metà che gli dà l'acqua
        giu = [(cx + math.cos(a) * r, z + math.sin(a) * r) for a in np.linspace(0, math.pi, 40)]
        su = [(cx + math.cos(a) * r, z - math.sin(a) * r) for a in np.linspace(0, math.pi, 40)]
        m.linea(giu, 2.4, (236, 244, 248, 110))
        m.linea(su, 3.6, INCHIOSTRO + (255,)); m.linea(su, 2.6, (232, 232, 238, 255))
        for a in (0.5, 1.25, 2.2, 2.7):
            m.linea([(cx + math.cos(a) * (r - 1.2), z - math.sin(a) * (r - 1.2)), (cx + math.cos(a + 0.05) * (r + 1.2), z - math.sin(a + 0.05) * (r + 1.2))], 0.6, (222, 176, 84, 255))


def lontana(G, mid, griglie, anteprima):
    M = G['MAPPE'][mid]
    g = M['griglia']
    la = int(g['lato'])
    h = np.frombuffer(griglie, '<f4', la * la, int(g['offset'])).reshape(la, la)
    estesa = (la - 1) * float(g['passo'])
    m = Carta(float(g['x0']), float(g['z0']), estesa, 896, 100 + int(M['terreno'].get('seme', 1)))
    n = m.n
    cx, cz = float(M['cx']), float(M['cz'])
    T = M['tema']
    luce = m.rilievo(h, float(M['terreno'].get('base', 6)) + float(M['terreno'].get('ampiezza', 12)) * 0.9 + 4 if M['terreno'].get('bordo', 0) >= 30 else None)
    chiara = lambda s, t: mescola(hexa(s), (255, 246, 220), t)
    suolo = T.get('suolo', ['#3a5a30', '#56703c'])
    c = np.zeros((n, n, 3), np.float32) + np.array(chiara(suolo[0], 0.22), np.float32)
    verso(c, chiara(suolo[1], 0.28), liscia(0.35, 0.65, nube(n, 80 * SS, m.seme + 20)))
    verso(c, chiara(T.get('macchie', suolo[1]), 0.22), liscia(0.56, 0.74, nube(n, 46 * SS, m.seme + 21)) * 0.75)
    verso(c, chiara(T.get('terra', '#5a4630'), 0.30), liscia(0.62, 0.80, nube(n, 30 * SS, m.seme + 22)) * 0.55)
    verso(c, chiara(T.get('roccia', '#5a5650'), 0.30), liscia(0.45, 0.95, m.pend))
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / m.k
    X, Z = xx + m.x0 - cx, yy + m.z0 - cz
    D = np.hypot(X, Z)
    lastra = chiara(T.get('lastrico', '#8a7e6e'), 0.30)
    forma = M['terreno'].get('forma', '')
    if M['tipo'] == 'arena':
        verso(c, (204, 196, 188), 1 - liscia(float(M.get('pavimento', 58)) - 1, float(M.get('pavimento', 58)), D))
        for i in range(int(M['porte'])):
            a = math.tau * i / int(M['porte'])
            nx, nz = math.sin(a) * float(M['distNicchia']), math.cos(a) * float(M['distNicchia'])
            verso(c, lastra, 1 - liscia(float(M['nicchia']) - 1, float(M['nicchia']), np.hypot(X - nx, Z - nz)))
    if M.get('arrivo'):
        ar = np.hypot(X - float(M['arrivo']['x']), Z - float(M['arrivo']['z']))
        verso(c, lastra, (1 - liscia(9, 13, ar)) * 0.9)
    if M.get('citta'):
        C = M['citta']
        verso(c, lastra, 1 - liscia(C['tempio']['r'] - 2, C['tempio']['r'] + 2, np.hypot(X - C['tempio']['x'], Z - C['tempio']['z'])))
        via = (np.abs(X) < C['via']['larga']) & (Z > C['via']['z0']) & (Z < C['via']['z1'])
        verso(c, lastra, via.astype(np.float32) * 0.95)
    m.grana(c)
    m.ombreggia(c, luce, 1.15 if forma == 'dune' else 1.0)
    if forma == 'lago':
        m.acqua(c, float(M['terreno']['acqua']) - m.H, (104, 168, 174), (44, 108, 128))
    m.inizia(c)
    if forma == 'lago':
        for x1, z1, x2, z2 in M['terreno'].get('passerelle', []):
            m.linea([(cx + x1, cz + z1), (cx + x2, cz + z2)], 3.6, INCHIOSTRO + (200,))
            m.linea([(cx + x1, cz + z1), (cx + x2, cz + z2)], 2.6, (232, 222, 204, 255))
    elif M.get('arrivo') and not M.get('citta'):
        pts = [(cx + x, cz + z) for x, z in M.get('strada', [])]        # il sentiero dall'arrivo al centro (stradaMappa in shared/mappe.js)
        z = float(M['arrivo']['z'])
        while z < 6 and not M.get('strada'):
            pts.append((cx + math.sin(z * 0.03) * 10, cz + z))
            z += 3
        if len(pts) > 1:
            m.linea(pts, 4.0, (50, 40, 44, 90))
            m.linea(pts, 2.8, tuple(int(v) for v in mescola(lastra, (240, 214, 170), 0.5)) + (235,))
    m.posa()
    cose = []
    tinte = T.get('tinte', {})
    for sp, elenco in M['vegetazione'].items():
        cose += [(e[2], sp, e) for e in elenco]
    r = np.random.default_rng(5)
    if M.get('citta'):
        C = M['citta']
        for q in C['case']:
            x, z, rot, w = q[0], q[1], q[2], q[3]
            p = q[4] if len(q) > 4 else w
            cose.append((cz + z, 'rovina', (cx + x, cz + z, w * 0.5, p * 0.5, math.cos(rot), math.sin(rot))))
        for i in range(16):
            a = math.tau * i / 16
            t = C['tempio']
            cose.append((cz + t['z'] + math.cos(a) * t['r'] * 0.8, 'colonna', (cx + t['x'] + math.sin(a) * t['r'] * 0.8, cz + t['z'] + math.cos(a) * t['r'] * 0.8)))
    A = (M.get('citta') or {}).get('acquedotto')
    if A:                                            # le pile, e il canale fra quelle rimaste in piedi
        d = float(M['raggio']) + float(A['oltre'])
        pile = [(cx + math.sin(A['da'] + k * A['passo']) * d, cz + math.cos(A['da'] + k * A['passo']) * d) for k in range(int(A['quante']))]
        for k, (a, b) in enumerate(zip(pile, pile[1:])):
            if k in A['rotti'] or k + 1 in A['rotti']:
                continue
            cose.append((max(a[1], b[1]), 'canale', (a, b)))
        for k, q in enumerate(pile):
            cose.append((q[1] + 0.01, 'colonna', (q[0], q[1])) if k in A['rotti'] else (q[1] + 0.01, 'pila', (q[0], q[1], A['da'] + k * A['passo'])))
    # le rocce scolpite: quelle dentro la mappa e la corona sul confine
    forme = json.loads((DATI / 'rupi.json').read_text())
    R = M.get('rupi') or {}
    pietra = tuple(int(v) for v in chiara(T.get('roccia', '#5a5650'), 0.30))
    verde = tuple(int(v) for v in chiara(suolo[1], 0.20)) if mid in ('selva', 'lago', 'arena') else None
    for f, x, y, z, giro, mis in R.get('pezzi', []):
        cose.append((z, 'rupe', (f, x, z, giro, mis, forme[f]['largo'], forme[f]['alto'], pietra, verde)))
    cose.sort(key=lambda e: e[0])
    base = {'bambu': (120, 172, 84), 'pino': (52, 104, 88), 'cespuglio': (104, 142, 78), 'ciliegio': (240, 160, 192), 'acero': (220, 120, 62), 'roccia': tuple(int(v) for v in chiara(T.get('roccia', '#5a5650'), 0.36))}
    for _, sp, e in cose:
        if sp == 'rovina':
            m.quadro(e[0] + 0.8, e[1] + 0.9, e[2], e[3], e[4], e[5], (14, 18, 48, 80))
            m.quadro(e[0], e[1], e[2], e[3], e[4], e[5], (156, 150, 158, 255), INCHIOSTRO + (255,))
            m.quadro(e[0], e[1], e[2] - 1.0, e[3] - 1.0, e[4], e[5], (92, 86, 98, 255), INCHIOSTRO + (180,))
        elif sp == 'canale':
            m.linea([(e[0][0] + 2.6, e[0][1] + 3.0), (e[1][0] + 2.6, e[1][1] + 3.0)], 4.4, (14, 18, 48, 70))
            m.linea(list(e), 4.4, INCHIOSTRO + (255,))
            m.linea(list(e), 3.2, (186, 180, 186, 255))
            m.linea(list(e), 1.0, (96, 92, 108, 255))
        elif sp == 'pila':
            m.quadro(e[0], e[1], 3.0, 3.6, math.cos(e[2]), math.sin(e[2]), (204, 198, 202, 255), INCHIOSTRO + (255,))
        elif sp == 'colonna':
            m.disco(e[0] + 0.5, e[1] + 0.6, 1.5, (14, 18, 48, 80))
            m.disco(e[0], e[1], 1.4, (208, 202, 204, 255), INCHIOSTRO + (255,), 0.4)
        elif sp == 'rupe':
            m.rupe(*e)
        else:
            tn = tinte.get(sp)
            col = base.get(sp, base['pino'])
            if tn:                                   # la tinta della mappa moltiplica il colore della pianta
                q = hexa(tn[int(r.integers(len(tn)))])
                col = tuple(int(col[i] * q[i] / 255) for i in range(3))
            m.albero(sp, e[0], e[2], e[3] * (0.85 if sp == 'bambu' else 1.0), col)
    if M.get('reliquie'):
        arrivo_scolpito(m, M, mid, cx, cz)
    for u in M.get('urti', []) or []:
        if mid == 'selva':                           # le guance del Cantore e la canna cava: ci sono già
            continue
        if mid == 'lago' and abs(float(u.get('z', 0)) + 63) < 0.5:
            continue
        x, z = float(u.get('x', 0)), float(u.get('z', 0))
        if u.get('t') in ('b', 'box') and M.get('citta'):          # nelle Vestigia sono muri in rovina, non tetti
            m.quadro(cx + x, cz + z, float(u['hw']), float(u['hd']), math.cos(float(u.get('rot', 0))), math.sin(float(u.get('rot', 0))), (156, 150, 158, 255), INCHIOSTRO + (255,))
        elif u.get('t') in ('b', 'box'):
            m.tetto(cx + x, cz + z, float(u['hw']), float(u['hd']), math.cos(float(u.get('rot', 0))), math.sin(float(u.get('rot', 0))), (176, 62, 58))
        elif float(u.get('r', 0)) >= 1.0:
            m.disco(cx + x, cz + z, float(u['r']), (198, 192, 196, 255), INCHIOSTRO + (230,), 0.35)
    if R.get('chioma'):                              # il ciliegio sacro: una chioma che copre mezza isola
        for q in sorted(R['chioma'], key=lambda q: q[1]):          # (posti rispetto al tronco, che sta in 0,9: vedi lago.gd `_isola`)
            m.albero('ciliegio', cx + float(q[0]), cz + 9 + float(q[2]), 1.25, (246, 168, 200))
    if M['tipo'] == 'arena':
        _loto(m, M, cx, cz)
    m.posa()
    # oltre il confine il disegno finisce, e resta la carta
    raggio = float(M['raggio']) if M['tipo'] != 'arena' else float(M['distNicchia']) + float(M['nicchia']) + 13          # (dentro restano i petali)
    c = np.asarray(m.im.convert('RGB')).astype(np.float32)
    v = liscia(raggio + 6, raggio + 44, D + (nube(n, 60 * SS, m.seme + 30) - 0.5) * 26)
    nub = nube(n, 60 * SS, m.seme + 31)[..., None]
    col = np.array(NUDA[0], np.float32) * (1 - nub) + np.array(NUDA[1], np.float32) * nub
    c += (col - c) * v[..., None]
    m.im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    m.salva(mid, anteprima)


def main():
    arg = sys.argv[1:]
    solo = arg[arg.index('--solo') + 1].split(',') if '--solo' in arg else None
    ant = arg[arg.index('--anteprima') + 1] if '--anteprima' in arg else None
    G = json.loads((DATI / 'gioco.json').read_text())
    griglie = (DATI / 'mappe.bin').read_bytes()
    if solo is None or 'mondo' in solo:
        mondo(G, ant)
    for mid in G['MAPPE']:
        if solo is None or mid in solo:
            lontana(G, mid, griglie, ant)


if __name__ == '__main__':
    main()
