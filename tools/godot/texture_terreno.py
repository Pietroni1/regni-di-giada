# Texture dipinte del terreno per il client Godot: 8 materiali ripetibili in un solo atlante (4 x 2 riquadri da 1024 px),
# colore in RGB e altezza nel canale alfa (serve per le transizioni «a incastro» e per il rilievo).
#   python3 tools/godot/texture_terreno.py [--solo terreno,terreno_notte] [--anteprima cartella]
#        → godot/texture/terreno.png, terreno_mappe.png, variazione.png e i due atlanti della notte terreno_notte.png e
#          terreno_mappe_notte.png (un minuto; poi tools/banco/importa.sh)
# Il secondo atlante (terreno_mappe.png) ha i materiali delle mappe lontane (Selva, Distesa): vedi fai_mappe().
# Tutto è generato da codice (numpy): nessuna immagine presa altrove. Ordine dei riquadri:
#   0 prato, 1 secco, 2 bosco, 3 sabbia, 4 terra, 5 roccia, 6 neve, 7 lastricato
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw

N = 1024
PASSO = 5.0              # metri coperti da un riquadro (`passo` in terreno.gdshader)
rng = np.random.default_rng(7)


def rumore(celle, seme=None, liscio=True):
    """Rumore ripetibile: griglia casuale di `celle` x `celle` interpolata fino a N x N (avvolge ai bordi)."""
    r = np.random.default_rng(seme) if seme is not None else rng
    g = r.random((celle, celle))
    x = np.arange(N) * celle / N
    i0 = np.floor(x).astype(int)
    f = x - i0
    if liscio:
        f = f * f * (3 - 2 * f)
    i1 = (i0 + 1) % celle
    a = g[i0][:, i0] * (1 - f)[None, :] + g[i0][:, i1] * f[None, :]
    b = g[i1][:, i0] * (1 - f)[None, :] + g[i1][:, i1] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def frattale(base, ottave=4, seme=0):
    tot, amp, somma = np.zeros((N, N)), 1.0, 0.0
    for o in range(ottave):
        tot += rumore(base * 2 ** o, seme * 31 + o) * amp
        somma += amp
        amp *= 0.5
    return tot / somma


def pennellate(base_x, base_y, seme):
    """Tratti allungati: rumore con più celle in una direzione che nell'altra, poi contrasto."""
    r = np.random.default_rng(seme)
    g = r.random((base_y, base_x))
    yy, xx = np.arange(N) * base_y / N, np.arange(N) * base_x / N
    y0, x0 = np.floor(yy).astype(int), np.floor(xx).astype(int)
    fy, fx = yy - y0, xx - x0
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    y1, x1 = (y0 + 1) % base_y, (x0 + 1) % base_x
    a = g[y0][:, x0] * (1 - fx) + g[y0][:, x1] * fx
    b = g[y1][:, x0] * (1 - fx) + g[y1][:, x1] * fx
    return a * (1 - fy)[:, None] + b * fy[:, None]


def scalino(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mescola(c1, c2, t):
    return np.asarray(c1)[None, None, :] * (1 - t[..., None]) + np.asarray(c2)[None, None, :] * t[..., None]


def celle_voronoi(quante, seme):
    """Distanze ripetibili dai due semi più vicini e identificativo della cella (per ciottoli e lastre)."""
    r = np.random.default_rng(seme)
    lato = int(np.sqrt(quante))
    pts = []
    for j in range(lato):
        for i in range(lato):
            pts.append(((i + 0.15 + 0.7 * r.random()) / lato, (j + 0.15 + 0.7 * r.random()) / lato, r.random()))
    y, x = np.mgrid[0:N, 0:N] / N
    d1 = np.full((N, N), 9.0); d2 = np.full((N, N), 9.0); ident = np.zeros((N, N))
    for px, py, pid in pts:
        dx = np.abs(x - px); dx = np.minimum(dx, 1 - dx)
        dy = np.abs(y - py); dy = np.minimum(dy, 1 - dy)
        d = np.sqrt(dx * dx + dy * dy)
        piu = d < d1
        d2 = np.where(piu, d1, np.minimum(d2, d))
        ident = np.where(piu, pid, ident)
        d1 = np.where(piu, d, d1)
    return d1 * lato, (d2 - d1) * lato, ident


def macchie(quante, raggio, seme):
    """Piccole macchie rotonde sparse (fiori, sassolini, foglie): maschera 0..1 e un numero per macchia."""
    r = np.random.default_rng(seme)
    y, x = np.mgrid[0:N, 0:N] / N
    m = np.zeros((N, N)); ident = np.zeros((N, N))
    for _ in range(quante):
        px, py, rr, pid = r.random(), r.random(), raggio * (0.6 + 0.8 * r.random()), r.random()
        dx = np.abs(x - px); dx = np.minimum(dx, 1 - dx)
        dy = np.abs(y - py); dy = np.minimum(dy, 1 - dy)
        t = 1 - scalino(np.sqrt(dx * dx + dy * dy), rr * 0.6, rr)
        ident = np.where(t > m, pid, ident)
        m = np.maximum(m, t)
    return m, ident


def prato(tav, seme, quanti=(1200, 1700, 1300), lung=0.24, larg=0.017, media=None, fiori=None, nudo=None, suolo=None, foglioline=0):
    """Erba dipinta a ciuffi, uno sopra l'altro come li farebbe un pennello: ogni ciuffo è un ventaglio di fili curvi, scuri alla
    base e chiari in punta, con un lato in luce. La direzione segue una corrente lenta: l'erba sembra pettinata dal vento, non
    seminata a caso. `tav` = (ombra, scuro, medio, chiaro, punta); misure in metri (un riquadro ne copre PASSO); `quanti` ciuffi
    per strato, dal fondo alla cima; `media` = colore medio voluto (così il resto della scena non va ritarato); `nudo` = maschera di
    dove l'erba manca e si vede il `suolo`; `fiori` = (gruppi, colori, bottone, raggio). Ritorna colore e altezza."""
    M = N * 2; pm = M / PASSO                                             # si dipinge al doppio e si rimpicciolisce
    r = np.random.default_rng(seme)
    tav = [np.asarray(c, float) for c in tav]
    corr, corr2 = frattale(2, 2, seme + 1), frattale(5, 2, seme + 2)
    chiaz, chiaz2 = scalino(frattale(3, 2, seme + 3), 0.25, 0.75), frattale(7, 2, seme + 4)
    fondo = mescola(tav[0], tav[1], frattale(12, 3, seme + 5) * 0.8)
    if suolo is not None:
        terra = np.asarray(suolo)[None, None, :] * (0.72 + 0.5 * frattale(20, 4, seme + 6))[..., None]
        fondo = terra if nudo is None else fondo * (1 - nudo[..., None]) + terra * nudo[..., None]
    img = Image.fromarray((np.clip(fondo, 0, 1) * 255).astype(np.uint8), 'RGB').resize((M, M), Image.BICUBIC)
    alt = Image.new('L', (M, M), 40)
    d, da = ImageDraw.Draw(img), ImageDraw.Draw(alt)
    luce = (-0.6, -0.8)
    leggi = lambda c, x, y: c[int(y / 2) % N, int(x / 2) % N]
    rgb = lambda c: tuple(int(max(0, min(1, v)) * 255 + 0.5) for v in c)

    def poli(pts, col, h):                                                # ripetuto dall'altra parte se esce dal riquadro
        xs, ys = [q[0] for q in pts], [q[1] for q in pts]
        for ox in (0,) + ((M,) if min(xs) < 0 else ()) + ((-M,) if max(xs) > M else ()):
            for oy in (0,) + ((M,) if min(ys) < 0 else ()) + ((-M,) if max(ys) > M else ()):
                q = [(a + ox, b + oy) for a, b in pts]
                d.polygon(q, fill=col); da.polygon(q, fill=h)

    def ovale(cx, cy, a, lu, la, col, h):
        pts = []
        for i in range(12):
            u, v = math.cos(i / 6 * math.pi) * lu, math.sin(i / 6 * math.pi) * la
            pts.append((cx + u * math.cos(a) - v * math.sin(a), cy + u * math.sin(a) + v * math.cos(a)))
        poli(pts, rgb(col), h)

    for strato, n in enumerate(quanti):
        k = strato / max(1, len(quanti) - 1)                              # 0 in fondo, 1 in cima
        for _ in range(n):
            x, y = r.random() * M, r.random() * M
            if nudo is not None and leggi(nudo, x, y) > r.random() * 0.9 + 0.1:
                continue
            ang = leggi(corr, x, y) * 4 * math.pi + (leggi(corr2, x, y) - 0.5) * 2.4
            t = leggi(chiaz, x, y) * 0.75 + leggi(chiaz2, x, y) * 0.25 + r.normal(0, 0.10)
            base = tav[1] * (1 - k * 0.5) + tav[2] * (k * 0.5)
            cima = tav[2] * (1 - k) + (tav[2] * (1 - t) + tav[3] * t) * k
            tinta = 1 + r.normal(0, 0.05, 3)
            fili = int(r.integers(5, 9)); L0 = lung * pm * (1.12 - 0.22 * k) * r.uniform(0.75, 1.2)
            for f in range(fili):
                v = f / (fili - 1) - 0.5
                a = ang + v * 1.5 + r.normal(0, 0.12); piega = r.normal(0, 0.35) + v * 0.7
                L = L0 * (1.0 - 0.7 * abs(v)) * r.uniform(0.8, 1.1); w = larg * pm * r.uniform(0.35, 0.58)
                px, py = x + r.normal(0, 4.0), y + r.normal(0, 4.0)
                su, giu, mezzo = [], [], []
                for q in (0.0, 0.2, 0.4, 0.6, 0.8, 1.0):
                    aa = a + piega * q; ww = w * (1 - q) ** 0.75 * (0.55 + 0.9 * min(q * 3, 1))
                    nx, ny = -math.sin(aa) * ww, math.cos(aa) * ww
                    su.append((px + nx, py + ny)); giu.append((px - nx, py - ny)); mezzo.append((px, py))
                    px += math.cos(aa) * L / 5; py += math.sin(aa) * L / 5
                lato = -math.sin(a) * luce[0] + math.cos(a) * luce[1]     # quale metà del filo guarda la luce
                for i in range(5):
                    q = (i + 0.6) / 5
                    c = (base * (1 - q) + cima * q) * tinta
                    if k > 0.4 and q > 0.65:
                        c = c * 0.6 + tav[4] * 0.4 * (0.6 + 0.8 * t)
                    h = int(255 * (0.18 + 0.22 * k + (0.28 + 0.2 * k) * q))
                    poli([su[i], su[i + 1], mezzo[i + 1], mezzo[i]], rgb(c * (1 + 0.16 * lato)), h)
                    poli([giu[i], giu[i + 1], mezzo[i + 1], mezzo[i]], rgb(c * (1 - 0.16 * lato)), h)
        if strato < len(quanti) - 1:                                      # un velo d'ombra: lo strato sotto resta indietro
            img.paste(Image.blend(img, Image.new('RGB', (M, M), rgb(tav[0])), 0.16)); d = ImageDraw.Draw(img)
    for _ in range(foglioline):                                           # piantine a rosetta
        x, y = r.random() * M, r.random() * M; rr = r.uniform(0.03, 0.045) * pm; a0 = r.random() * 6.28; n = int(r.integers(3, 6))
        for i in range(n):
            a = a0 + i / n * 2 * math.pi; ca, sa = math.cos(a), math.sin(a)
            c = (tav[2] * 0.75 + tav[3] * 0.35 * leggi(chiaz, x, y)) * (1 + 0.22 * (ca * luce[0] + sa * luce[1]))
            ovale(x + ca * rr * 0.75, y + sa * rr * 0.75, a, rr * 0.7, rr * 0.45, c * 0.72, 165)
            ovale(x + ca * rr * 0.72 - 1, y + sa * rr * 0.72 - 1, a, rr * 0.6, rr * 0.36, c, 175)
    petali = Image.new('L', (M, M), 0)
    if fiori:                                                             # fiorellini a gruppi: cinque petali attorno a un bottone
        gruppi, colori, bottone, misura = fiori
        dp = ImageDraw.Draw(petali)
        for _ in range(gruppi):
            gx, gy = r.random() * M, r.random() * M; col = np.asarray(colori[int(r.integers(len(colori)))], float)
            for _ in range(int(r.integers(2, 7))):
                x, y = (gx + r.normal(0, 0.16) * pm) % M, (gy + r.normal(0, 0.16) * pm) % M
                rr = misura * pm * r.uniform(0.7, 1.2); a0 = r.random() * 6.28
                ovale(x + rr * 0.35, y + rr * 0.5, 0, rr * 1.05, rr * 0.95, tav[0], 60)
                for i in range(5):
                    a = a0 + i / 5 * 2 * math.pi; ca, sa = math.cos(a), math.sin(a)
                    ovale(x + ca * rr * 0.58, y + sa * rr * 0.58, a, rr * 0.5, rr * 0.34, col * (0.92 + 0.13 * (ca * luce[0] + sa * luce[1])), 225)
                ovale(x, y, 0, rr * 0.26, rr * 0.26, np.asarray(bottone, float), 240)
                dp.ellipse([x - rr * 1.1, y - rr * 1.1, x + rr * 1.1, y + rr * 1.1], fill=255)
    c = np.asarray(img.resize((N, N), Image.LANCZOS), float) / 255
    a = np.asarray(alt.resize((N, N), Image.LANCZOS), float) / 255
    if media is not None:
        f = np.asarray(petali.resize((N, N), Image.BOX), float)[..., None] / 255
        g = np.asarray(media) / c.mean(axis=(0, 1))
        c = c * (g * (1 - f) + f)                                         # i fiori tengono il loro colore
    return c, a


def deforma(v, forza, base, seme):
    """La stessa figura vista attraverso un vetro ondulato (forza in frazioni del riquadro): toglie le linee dritte."""
    dx, dy = (frattale(base, 3, seme) - 0.5) * forza * N, (frattale(base, 3, seme + 1) - 0.5) * forza * N
    yy, xx = np.mgrid[0:N, 0:N]
    return v[(yy + dy).astype(int) % N, (xx + dx).astype(int) % N]


def faccette(nx, ny, seme):
    """Blocchi (nx per ny nel riquadro), ognuno con la sua inclinazione: distanza dal bordo, numero, piano (-1..1) e luce che
    prende dall'alto a sinistra."""
    r = np.random.default_rng(seme)
    sx, sy = 0.15 + 0.7 * r.random((ny, nx)), 0.15 + 0.7 * r.random((ny, nx))
    ide, gx, gy = r.random((ny, nx)), r.normal(0, 1, (ny, nx)), r.normal(0, 1, (ny, nx))
    x = np.arange(N)[None, :] * nx / N; y = np.arange(N)[:, None] * ny / N
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    d1 = np.full((N, N), 9.0); d2 = d1.copy(); chi = np.zeros((N, N), int); piano = np.zeros((N, N))
    for dj in (-1, 0, 1):
        for di in (-1, 0, 1):
            cx, cy = (ix + di), (iy + dj)
            j, i = np.broadcast_arrays(cy % ny, cx % nx)
            ux, uy = x - (cx + sx[j, i]), y - (cy + sy[j, i])
            d = np.sqrt(ux * ux + uy * uy)
            piu = d < d1
            d2 = np.where(piu, d1, np.minimum(d2, d)); d1 = np.where(piu, d, d1)
            piano = np.where(piu, ux * gx[j, i] + uy * gy[j, i], piano)
            chi = np.where(piu, j * nx + i, chi)
    luce = np.clip((-(gx * -0.6) - (gy * -0.8)).ravel()[chi] * 0.55, -1, 1)
    return d2 - d1, ide.ravel()[chi], np.clip(piano, -1.5, 1.5), luce


def luce_da(alt, forza=1.0, passo=2):
    """Ombreggiatura dipinta: luce dall'alto a sinistra ricavata dal rilievo (come una pennellata chiara sul bordo). `passo` = quanto
    larga, in punti."""
    gx, gy = alt - np.roll(alt, passo, axis=1), alt - np.roll(alt, passo, axis=0)
    return np.clip((gx + gy) * 6.0 * forza, -1, 1)


def pari(c, media):
    """Porta il colore medio a quello voluto: le forme cambiano, la luce della scena no."""
    return c * (np.asarray(media) / c.mean(axis=(0, 1)))


def roccia(tav, seme, muschio, media, licheni):
    """Parete a blocchi sfaccettati, a strati: facce grandi, scaglie più piccole sopra, crepe solo fra alcuni blocchi, muschio
    dove si ferma l'acqua. tav = (crepa, scuro, medio, chiaro)."""
    b1, id1, p1, l1 = faccette(4, 7, seme); b2, id2, p2, l2 = faccette(11, 17, seme + 1); b3, id3, p3, l3 = faccette(30, 42, seme + 2)
    torci = lambda v: deforma(deforma(v, 0.05, 5, seme + 3), 0.012, 24, seme + 5)
    b1, id1, p1, l1, b2, id2, p2, l2 = [torci(v) for v in (b1, id1, p1, l1, b2, id2, p2, l2)]
    b3, p3, l3, id3 = [deforma(v, 0.015, 20, seme + 7) for v in (b3, p3, l3, id3)]
    grana = frattale(60, 3, seme + 8); lento = frattale(4, 4, seme + 9)
    rotto = scalino(id2, 0.35, 0.6)                                       # le scaglie stanno solo su una parte dei blocchi
    fine = scalino(id3, 0.55, 0.8)
    alt = 0.45 + 0.34 * (id1 - 0.5) + 0.17 * p1 + (0.12 * (id2 - 0.5) + 0.09 * p2) * rotto + 0.035 * p3 * fine + 0.05 * grana
    crepa = (1 - scalino(b1, 0.0, 0.045)) + (1 - scalino(b2, 0.0, 0.05)) * 0.55 * rotto
    crepa = np.clip(crepa * scalino(frattale(9, 2, seme + 10), 0.3, 0.55), 0, 1)
    alt = alt - crepa * 0.3
    # i blocchi sporgono ognuno per conto suo: chiaro largo sugli spigoli in alto a sinistra, ombra larga sotto quelli in basso
    largo = sum(luce_da(alt, 0.42, q * N // 1024) for q in (6, 14, 26)) / 3
    t = 0.46 + 0.26 * l1 + 0.17 * l2 * rotto + 0.08 * l3 * fine + 0.14 * (lento - 0.5) + 0.22 * (grana - 0.5) + 0.42 * largo
    t = np.clip(t + 0.16 * luce_da(alt, 1.3, 3), 0, 1)
    c = mescola(tav[1], tav[2], scalino(t, 0.05, 0.5)); c = mescola3(c, tav[3], scalino(t, 0.5, 0.95))
    c = c * (1 + 0.10 * (id1 - 0.5)[..., None] * np.array([1.0, 0.2, -0.9]))   # blocchi un po' più caldi, altri più freddi
    c = mescola3(c, tav[0], np.clip(crepa * 1.1, 0, 0.92))
    umido = scalino(frattale(6, 4, seme + 11) + 0.18 * crepa + 0.10 * np.clip(-l1, 0, 1), 0.56, 0.72)
    mus = umido * (0.55 + 0.6 * frattale(70, 2, seme + 12))
    c = mescola3(c, np.asarray(muschio), np.clip(mus, 0, 1) * 0.72); c = c * (1 + 0.25 * luce_da(mus, 0.8, 2) * umido)[..., None]
    lic, idl = macchie(46, 0.010, seme + 13); lic = lic * scalino(frattale(50, 2, seme + 14), 0.35, 0.6)
    c = mescola3(c, licheni, lic * 0.6 * (1 - umido))
    return pari(c, media), np.clip(alt + 0.06 * mus, 0, 1)


def terra(tav, seme, media, sassi, muschio=None):
    """Sentiero battuto: terra impastata, solchi vaghi, sassolini di ogni misura mezzi sepolti con la loro ombra, qualche filo
    d'erba e di paglia pestati. tav = (scuro, medio, chiaro); sassi = colori."""
    M = N * 2; pm = M / PASSO; r = np.random.default_rng(seme)
    lento = frattale(5, 4, seme); medio = frattale(15, 4, seme + 2); grana = frattale(90, 3, seme + 4)
    alt = 0.30 + 0.20 * lento + 0.18 * medio + 0.05 * grana
    t = 0.50 + 0.45 * (lento - 0.5) + 0.55 * (medio - 0.5) + 0.30 * (grana - 0.5) + 0.40 * luce_da(alt, 1.3, 4)
    c = mescola(tav[0], tav[1], scalino(t, 0.1, 0.5)); c = mescola3(c, tav[2], scalino(t, 0.5, 0.95))
    bordo, ide, _, _ = faccette(13, 13, seme + 5)
    crepa = (1 - scalino(deforma(bordo, 0.03, 16, seme + 6), 0.0, 0.04)) * scalino(frattale(5, 3, seme + 7), 0.52, 0.68)
    c = mescola3(c, np.asarray(tav[0]) * 0.45, crepa * 0.6); alt = alt - crepa * 0.12
    img = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8), 'RGB').resize((M, M), Image.BICUBIC)
    ia = Image.fromarray((np.clip(alt, 0, 1) * 255).astype(np.uint8), 'L').resize((M, M), Image.BICUBIC)
    d, da = ImageDraw.Draw(img), ImageDraw.Draw(ia)
    rgb = lambda v: tuple(int(max(0, min(1, q)) * 255 + 0.5) for q in v)

    def poli(pts, col, h=None):
        xs, ys = [q[0] for q in pts], [q[1] for q in pts]
        for ox in (0,) + ((M,) if min(xs) < 0 else ()) + ((-M,) if max(xs) > M else ()):
            for oy in (0,) + ((M,) if min(ys) < 0 else ()) + ((-M,) if max(ys) > M else ()):
                q = [(a + ox, b + oy) for a, b in pts]
                d.polygon(q, fill=col)
                if h is not None: da.polygon(q, fill=h)
    folto = frattale(4, 2, seme + 8)
    for i in range(620):
        x, y = r.random() * M, r.random() * M
        if folto[int(y / 2) % N, int(x / 2) % N] < r.random() * 0.75:
            continue
        rr = pm * (0.006 + 0.045 * r.random() ** 3.2); n = 9; a0 = r.random() * 6.28; sch = r.uniform(0.6, 0.95)
        rag = [rr * r.uniform(0.82, 1.12) for _ in range(n)]
        giro = lambda k, dx, dy: [(x + dx + math.cos(a0 + i / n * 6.283) * rag[i] * k, y + dy + math.sin(a0 + i / n * 6.283) * rag[i] * k * sch) for i in range(n)]
        col = np.asarray(sassi[int(r.integers(len(sassi)))], float) * r.uniform(0.8, 1.15)
        poli(giro(1.10, rr * 0.22, rr * 0.30), rgb(np.asarray(tav[0]) * 0.55))
        poli(giro(1.0, 0, 0), rgb(col * 0.62), 150)
        poli(giro(0.86, -rr * 0.08, -rr * 0.10), rgb(col * 0.88), 175)
        poli(giro(0.58, -rr * 0.20, -rr * 0.24), rgb(col * 1.14), 195)
    for i in range(90):                                                    # fili pestati
        x, y = r.random() * M, r.random() * M; a = r.random() * 6.28; L = r.uniform(0.05, 0.14) * pm; w = 0.004 * pm; p = r.normal(0, 0.8)
        pts1, pts2 = [], []
        for q in (0, 0.33, 0.66, 1.0):
            aa = a + p * q; ww = w * (1 - q * 0.8)
            pts1.append((x - math.sin(aa) * ww, y + math.cos(aa) * ww)); pts2.append((x + math.sin(aa) * ww, y - math.cos(aa) * ww))
            x += math.cos(aa) * L / 3; y += math.sin(aa) * L / 3
        poli(pts1 + pts2[::-1], rgb(np.asarray(muschio if muschio is not None and r.random() < 0.55 else tav[2]) * r.uniform(0.8, 1.15)), 120)
    c = np.asarray(img.resize((N, N), Image.LANCZOS), float) / 255
    return pari(c, media), np.asarray(ia.resize((N, N), Image.LANCZOS), float) / 255


def neve(tav, seme, media):
    """Neve lavorata dal vento: cumuli con il dorso in luce e l'ombra azzurra dietro, increspature a tratti, scintille.
    tav = (ombra, medio, luce)."""
    cum = frattale(3, 4, seme); med = frattale(8, 4, seme + 2); grana = frattale(120, 2, seme + 4)
    yy, xx = np.mgrid[0:N, 0:N] / N
    onda = np.sin((yy * 26 + xx * 4 + frattale(3, 3, seme + 5) * 7) * 2 * np.pi) * 0.5 + 0.5
    dove = scalino(frattale(4, 2, seme + 7), 0.45, 0.65)
    alt = 0.32 + 0.42 * cum + 0.14 * med + 0.045 * onda * dove
    lu = luce_da(alt, 2.2, 6) * 0.6 + luce_da(alt, 1.6, 2) * 0.4
    t = np.clip(0.55 + 0.55 * (cum - 0.5) + 0.75 * lu + 0.10 * (grana - 0.5), 0, 1)
    c = mescola(tav[0], tav[1], scalino(t, 0.05, 0.5)); c = mescola3(c, tav[2], scalino(t, 0.5, 0.9))
    c = pari(c, media)
    m, _ = macchie(140, 0.0022, seme + 8)
    return mescola3(c, (1.0, 1.0, 1.0), m), np.clip(alt, 0, 1)


def selciato(colori, seme, fuga_col, muschio, riflesso, media, salto=0.30):
    """Ciottoli tondi: ognuno bombato, con la sua tinta, la scheggiatura e il riflesso in alto a sinistra."""
    bordo, ide, piano, lp = faccette(18, 18, seme)
    bordo, ide = deforma(bordo, 0.006, 40, seme + 1), deforma(ide, 0.006, 40, seme + 1)
    # (fughe strette e mai nere: larghe e scure facevano una rete che riempiva la piazza e si mangiava le figure)
    fuga = 1 - scalino(bordo, 0.025, 0.12); bomba = scalino(bordo, 0.0, 0.5); grana = frattale(60, 3, seme + 2)
    tinta = np.asarray(colori)[np.minimum((ide * len(colori)).astype(int), len(colori) - 1)] * (1 - salto / 2 + salto * ((ide * 9.7) % 1.0))[..., None]
    alt = (1 - fuga) * (0.35 + 0.50 * bomba + 0.06 * piano + 0.05 * grana)
    lu = luce_da(alt, 1.4)
    c = tinta * (0.74 + 0.34 * bomba)[..., None] * (0.86 + 0.28 * grana)[..., None]
    c = c * (1.0 + 0.45 * np.clip(lu, 0, 1) - 0.24 * np.clip(-lu, 0, 1))[..., None] + np.asarray(riflesso) * np.clip(lu, 0, 1)[..., None] * 0.22
    c = mescola3(c, fuga_col, fuga * 0.88)
    c = mescola3(c, muschio, fuga * scalino(frattale(5, 3, seme + 3), 0.5, 0.72) * 0.7)
    return pari(c, media), np.clip(alt, 0, 1)


def sabbia(scuro, chiaro, sasso, media):
    """Le onde del vento, con granelli e qualche sassolino."""
    onde = np.sin((np.mgrid[0:N, 0:N][0] / N * 14 + frattale(3, 3, 40) * 2.2) * 2 * np.pi) * 0.5 + 0.5
    grana = frattale(80, 2, 41)
    alt = 0.3 + 0.35 * onde + 0.1 * grana
    c = mescola(scuro, chiaro, onde * 0.62 + frattale(4, 3, 42) * 0.38) * (0.92 + 0.16 * grana)[..., None] * (1 + 0.12 * luce_da(alt, 1.5, 4))[..., None]
    m, _ = macchie(40, 0.005, 43)
    ombra = np.roll(m, (N // 400, N // 400), axis=(0, 1))
    c = c * (1 - 0.35 * np.clip(ombra - m, 0, 1))[..., None]
    c = mescola3(c, sasso, m * 0.8) * (1 + 0.3 * luce_da(m, 0.5, 3))[..., None]
    return pari(c, media), alt + m * 0.3


def mescola3(col, c2, t):
    return col * (1 - t[..., None]) + np.asarray(c2)[None, None, :] * t[..., None]


def fai():
    out = []
    # 0 prato
    out.append(prato(((0.07, 0.14, 0.05), (0.12, 0.22, 0.07), (0.22, 0.35, 0.10), (0.38, 0.50, 0.16), (0.60, 0.66, 0.28)), 510,
                     media=(0.20, 0.30, 0.095), fiori=(16, [(0.97, 0.94, 0.88), (0.98, 0.82, 0.34), (0.86, 0.58, 0.82)], (0.95, 0.75, 0.2), 0.03), foglioline=70))
    # 1 secco: erba gialla con terra che affiora
    out.append(prato(((0.25, 0.20, 0.09), (0.42, 0.36, 0.15), (0.60, 0.53, 0.24), (0.78, 0.70, 0.36), (0.92, 0.85, 0.52)), 520,
                     quanti=(900, 1200, 900), media=(0.54, 0.47, 0.22), nudo=scalino(frattale(5, 4, 21), 0.5, 0.7), suolo=(0.50, 0.40, 0.25)))
    # 2 bosco: sottobosco scuro con foglie cadute
    out.append(sottobosco(((0.04, 0.08, 0.04), (0.07, 0.14, 0.05), (0.13, 0.23, 0.08), (0.24, 0.34, 0.12), (0.36, 0.44, 0.18)), 530,
                          (0.20, 0.15, 0.09), [(0.48, 0.32, 0.12), (0.34, 0.22, 0.10), (0.42, 0.40, 0.14)], media=(0.125, 0.20, 0.075)))
    # 3 sabbia
    out.append(sabbia((0.62, 0.53, 0.34), (0.86, 0.77, 0.55), (0.42, 0.38, 0.32), (0.735, 0.645, 0.44)))
    # 4 terra battuta
    out.append(terra(((0.24, 0.17, 0.10), (0.42, 0.31, 0.20), (0.60, 0.47, 0.31)), 540, (0.40, 0.305, 0.20),
                     [(0.55, 0.52, 0.46), (0.46, 0.42, 0.38), (0.62, 0.55, 0.44)], (0.34, 0.42, 0.16)))
    # 5 roccia
    out.append(roccia(((0.09, 0.085, 0.08), (0.20, 0.19, 0.185), (0.41, 0.39, 0.35), (0.68, 0.65, 0.57)), 560, (0.27, 0.36, 0.15),
                      (0.35, 0.34, 0.30), (0.66, 0.64, 0.50)))
    # 6 neve
    out.append(neve(((0.58, 0.68, 0.86), (0.83, 0.88, 0.96), (0.99, 0.99, 1.0)), 570, (0.84, 0.88, 0.945)))
    # 7 selciato
    out.append(selciato([(0.56, 0.50, 0.42), (0.47, 0.44, 0.40), (0.52, 0.42, 0.34), (0.60, 0.56, 0.48)], 580, (0.27, 0.245, 0.20),
                        (0.24, 0.32, 0.15), (0.6, 0.56, 0.47), (0.385, 0.36, 0.31), salto=0.20))
    return out


def foglie(quante, lung, larg, seme):
    """Foglie strette sparse in ogni direzione (lettiera di bambù): maschera 0..1, numero per foglia e luce lungo la nervatura."""
    r = np.random.default_rng(seme)
    m = np.zeros((N, N)); ident = np.zeros((N, N)); nerv = np.zeros((N, N))
    L = int(lung * N) + 4
    yy, xx = np.mgrid[-L:L + 1, -L:L + 1].astype(float)
    for _ in range(quante):
        cx, cy = r.integers(0, N), r.integers(0, N)
        a = r.random() * np.pi
        lu = lung * N * (0.6 + 0.5 * r.random()); la = larg * N * (0.7 + 0.6 * r.random())
        u = (xx * np.cos(a) + yy * np.sin(a)) / lu
        v = (-xx * np.sin(a) + yy * np.cos(a)) / la
        curva = v - 0.25 * u * u * (r.random() - 0.5) * 4
        larghezza = np.clip(1 - u * u, 0, 1) ** 0.6           # foglia lanceolata: punta sottile ai due capi
        t = np.clip(1 - np.abs(curva) / np.maximum(larghezza, 1e-3), 0, 1) * (np.abs(u) < 1)
        t = scalino(t, 0.0, 0.35)
        iy = (cy + np.arange(-L, L + 1)) % N; ix = (cx + np.arange(-L, L + 1)) % N
        blocco = np.ix_(iy, ix)
        pid = r.random()
        sopra = t > 0.05                                         # le foglie nuove coprono le vecchie
        ident[blocco] = np.where(sopra, pid, ident[blocco])
        nerv[blocco] = np.where(sopra, np.exp(-(curva / 0.12) ** 2) * t, nerv[blocco])
        m[blocco] = np.where(sopra, np.maximum(t, m[blocco] * 0.6), m[blocco])
    return m, ident, nerv


def sottobosco(tav, seme, suolo, colori, spore=None, media=None):
    """Ciuffi radi su terra scura, e sopra le foglie cadute (con la nervatura); `spore` = puntini accesi."""
    c, a = prato(tav, seme, quanti=(1000, 1000, 500), lung=0.2, nudo=scalino(frattale(4, 3, seme + 7), 0.45, 0.72), suolo=suolo, foglioline=60, media=media)
    m, ident, nerv = foglie(170, 0.014, 0.0062, seme + 8)
    tinta = np.asarray(colori)[np.minimum((ident * len(colori)).astype(int), len(colori) - 1)]
    tinta = tinta * (0.75 + 0.5 * ((ident * 7.3) % 1.0))[..., None] * (1 + 0.35 * nerv)[..., None]
    ombra = np.roll(m, (N // 340, N // 340), axis=(0, 1))                 # le foglie stanno posate sopra: un filo d'ombra sotto
    c = c * (1 - 0.45 * np.clip(ombra - m, 0, 1))[..., None]
    c = c * (1 - m[..., None]) + tinta * m[..., None]
    a = np.maximum(a, m * 0.75)
    if spore is not None:
        sp, _ = macchie(26, 0.004, seme + 9)
        c = mescola3(c, spore, sp); a = np.maximum(a, sp * 0.8)
    return c, a


def fai_mappe():
    """Secondo atlante per le mappe lontane: 0 muschio, 1 foglie di bambù, 2 terra umida, 3 roccia muschiosa,
    4 sabbia rossa, 5 arenaria, 6 argilla crepata, 7 ghiaia del deserto."""
    out = []
    # 0 muschio: cuscinetti morbidi con punte chiare e fessure scure
    cusc = frattale(6, 4, 100); fine = frattale(48, 2, 101)
    pun, _ = macchie(220, 0.004, 102)
    c = mescola((0.06, 0.13, 0.05), (0.17, 0.31, 0.09), scalino(cusc, 0.25, 0.7))
    c = mescola3(c, (0.34, 0.46, 0.15), scalino(fine, 0.55, 0.85) * 0.55 * cusc)
    c = mescola3(c, (0.45, 0.55, 0.2), pun * 0.6)
    fessura = 1 - scalino(np.abs(frattale(5, 3, 103) - 0.5), 0.0, 0.035)    # solchi sinuosi fra i cuscinetti
    c = mescola3(c, (0.04, 0.07, 0.03), fessura * 0.55)
    out.append((c, 0.25 + 0.55 * cusc * (1 - fessura * 0.6) + 0.15 * fine))
    # 1 foglie di bambù cadute su terra scura e muschio
    fondo = frattale(5, 4, 110)
    c = mescola((0.10, 0.08, 0.05), (0.16, 0.2, 0.08), scalino(fondo, 0.4, 0.7))
    m, ident, nerv = foglie(420, 0.05, 0.007, 111)
    tinta = np.where((ident > 0.66)[..., None], np.array([0.62, 0.53, 0.26]),
            np.where((ident > 0.3)[..., None], np.array([0.46, 0.44, 0.18]), np.array([0.35, 0.24, 0.11])))
    tinta = tinta * (0.8 + 0.35 * ident)[..., None]
    tinta = tinta * (1 + 0.25 * nerv)[..., None]
    c = c * (1 - m[..., None]) + tinta * m[..., None]
    out.append((c, 0.2 + 0.25 * fondo + m * (0.45 + 0.2 * ident)))
    # 2 terra umida: fango scuro, pozzanghere lucide, sassolini e rametti
    grande = frattale(4, 4, 120); grana = frattale(56, 2, 121)
    c = mescola((0.17, 0.11, 0.07), (0.36, 0.26, 0.15), grande * 0.7 + grana * 0.3)
    vena = 1 - scalino(np.abs(frattale(6, 3, 125) - 0.5), 0.0, 0.03)           # rivoli d'acqua e radici sottili
    c = mescola3(c, (0.1, 0.07, 0.05), vena * 0.6)
    mus = scalino(frattale(8, 3, 126), 0.6, 0.75)
    c = mescola3(c, (0.15, 0.24, 0.07), mus * 0.7)
    pozza = scalino(frattale(3, 4, 122), 0.64, 0.7)
    c = mescola3(c, (0.08, 0.08, 0.07), pozza * 0.75)
    c = mescola3(c, (0.28, 0.3, 0.3), pozza * scalino(frattale(12, 2, 127), 0.6, 0.8) * 0.4)   # riflessi del cielo
    sasso, ident = macchie(110, 0.007, 123)
    c = mescola3(c, (0.38, 0.35, 0.3), sasso * (0.4 + 0.5 * ident) * (1 - pozza))
    ram, _, _ = foglie(26, 0.08, 0.0035, 124)
    c = mescola3(c, (0.22, 0.14, 0.08), ram * 0.8)
    out.append((c, (0.3 + 0.3 * grande + 0.1 * grana) * (1 - pozza * 0.8) + sasso * 0.4 + ram * 0.3))
    # 3 roccia muschiosa: pietra grigio-verde con muschio sulle facce e nelle crepe
    strati = pennellate(8, 30, 130) * 0.5 + frattale(6, 4, 131) * 0.5
    d1, bordo, ident = celle_voronoi(9, 132)
    crepa = np.maximum(1 - scalino(bordo, 0.0, 0.025), 1 - scalino(np.abs(frattale(4, 3, 134) - 0.5), 0.0, 0.02))
    c = mescola((0.22, 0.23, 0.21), (0.46, 0.47, 0.42), strati) * (0.88 + 0.16 * ident)[..., None]
    c = mescola3(c, (0.08, 0.09, 0.07), crepa * 0.8)
    mus = scalino(frattale(7, 4, 133) + crepa * 0.25 - d1 * 0.15, 0.5, 0.68)
    c = mescola3(c, (0.17, 0.3, 0.09), mus * 0.85)
    out.append((c, 0.25 + 0.55 * strati * (1 - crepa) + mus * 0.15))
    # 4 sabbia rossa: increspature del vento, granelli scuri e creste chiare
    yy = np.mgrid[0:N, 0:N][0] / N
    torsione = frattale(3, 3, 140) * 2.6
    onda = np.sin((yy * 18 + torsione) * 2 * np.pi)
    cresta = scalino(onda, 0.55, 0.95)
    grana = frattale(80, 2, 141)
    c = mescola((0.48, 0.21, 0.10), (0.78, 0.43, 0.22), (onda * 0.5 + 0.5) * 0.55 + frattale(4, 3, 142) * 0.45)
    c = mescola3(c, (0.92, 0.62, 0.36), cresta * 0.35)
    c *= (0.9 + 0.18 * grana)[..., None]
    m, _ = macchie(70, 0.004, 143)
    c = mescola3(c, (0.25, 0.12, 0.07), m * 0.7)
    out.append((c, 0.3 + 0.35 * (onda * 0.5 + 0.5) + 0.1 * grana))
    # 5 arenaria: strati orizzontali in toni ruggine e crema, fori del vento, spaccature
    strato = frattale(3, 3, 150) * 0.6
    banda = (yy * 9 + strato) % 1.0
    tono = np.floor((yy * 9 + strato)) % 3
    base = np.where((tono == 0)[..., None], np.array([0.62, 0.34, 0.18]),
           np.where((tono == 1)[..., None], np.array([0.78, 0.52, 0.32]), np.array([0.52, 0.27, 0.15])))
    c = base * (0.82 + 0.3 * frattale(24, 3, 151))[..., None]
    sottile = np.abs(np.sin((yy * 9 + strato) * np.pi * 6)) ** 6
    c = mescola3(c, (0.36, 0.17, 0.09), sottile * 0.35)
    gradino = 1 - scalino(banda, 0.0, 0.06)
    c = mescola3(c, (0.25, 0.12, 0.07), gradino * 0.7)
    fori, _ = macchie(30, 0.012, 152)
    c = mescola3(c, (0.3, 0.14, 0.08), fori * 0.6)
    crepa = 1 - scalino(celle_voronoi(9, 153)[1], 0.0, 0.03)
    c = mescola3(c, (0.2, 0.1, 0.06), crepa * 0.7)
    out.append((c, (0.35 + 0.45 * banda) * (1 - gradino * 0.5) * (1 - fori * 0.6) * (1 - crepa * 0.7)))
    # 6 argilla crepata: zolle seccate con bordi sollevati e chiari, crepe profonde
    d1, bordo, ident = celle_voronoi(36, 160)
    crepa = 1 - scalino(bordo, 0.015, 0.07)
    c = mescola((0.55, 0.32, 0.18), (0.74, 0.5, 0.32), ident * 0.6 + frattale(20, 3, 161) * 0.4)
    c = mescola3(c, (0.86, 0.66, 0.46), scalino(1 - bordo, 0.85, 0.95) * 0.25)
    c = mescola3(c, (0.17, 0.08, 0.05), crepa * 0.9)
    out.append((c, (1 - crepa) * (0.5 + 0.2 * scalino(bordo, 0.0, 0.25) + 0.15 * ident)))
    # 7 ghiaia del deserto: ciottoli scuri lucidati dal vento sopra sabbia rossa
    d1, bordo, ident = celle_voronoi(400, 170)
    forma = d1 + (frattale(40, 2, 172) - 0.5) * 0.35                           # ciottoli irregolari
    sasso = scalino(0.5 - forma, 0.0, 0.12) * (ident > 0.35)
    c = mescola((0.55, 0.3, 0.16), (0.7, 0.42, 0.24), frattale(30, 3, 171))
    pietre = np.where((ident > 0.75)[..., None], np.array([0.24, 0.15, 0.11]), np.where((ident > 0.5)[..., None], np.array([0.4, 0.24, 0.15]), np.array([0.56, 0.38, 0.26])))
    pietre = pietre * (0.85 + 0.3 * (1 - d1))[..., None]
    c = c * (1 - sasso[..., None]) + pietre * sasso[..., None]
    out.append((c, 0.25 + 0.15 * frattale(30, 3, 171) + sasso * (0.4 + 0.3 * (1 - d1))))
    return out


def fai_notte():
    """Atlante della «notte incantata» (godot/script/tenebra.gd): gli stessi 8 materiali ridipinti per la notte fiabesca degli
    spunti dell'autore: erba verde viva con le ombre blu e i fiorellini accesi, sottobosco blu, sabbia lilla, selciato di
    ciottoli tondi viola e azzurri con il riflesso della luna, roccia azzurra, neve blu. Più contrasto che di giorno."""
    out = []
    # 0 prato: le stesse forme del giorno (all'alba e al tramonto l'uno sfuma nell'altro), ombre blu, fiorellini che brillano
    out.append(prato(((0.02, 0.07, 0.13), (0.03, 0.16, 0.15), (0.07, 0.34, 0.16), (0.24, 0.56, 0.22), (0.45, 0.80, 0.36)), 510,
                     media=(0.105, 0.32, 0.165), fiori=(16, [(0.75, 0.95, 1.0), (0.8, 0.55, 1.0), (1.0, 0.95, 0.7)], (1.0, 0.95, 0.75), 0.03), foglioline=70))
    # 1 secco → erba d'argento: steli chiari azzurri su terra viola
    out.append(prato(((0.07, 0.08, 0.18), (0.13, 0.17, 0.32), (0.24, 0.36, 0.46), (0.50, 0.66, 0.74), (0.72, 0.88, 0.94)), 520,
                     quanti=(900, 1200, 900), media=(0.23, 0.29, 0.40), nudo=scalino(frattale(5, 4, 21), 0.5, 0.7), suolo=(0.20, 0.14, 0.27)))
    # 2 bosco: sottobosco blu-verde, foglie cadute viola e spore accese
    out.append(sottobosco(((0.01, 0.04, 0.08), (0.02, 0.09, 0.11), (0.04, 0.19, 0.15), (0.11, 0.36, 0.22), (0.2, 0.55, 0.38)), 530,
                          (0.11, 0.085, 0.21), [(0.36, 0.17, 0.44), (0.19, 0.13, 0.36), (0.26, 0.24, 0.5)], (0.4, 1.0, 0.85), (0.05, 0.14, 0.14)))
    # 3 sabbia: lilla chiara
    out.append(sabbia((0.36, 0.34, 0.6), (0.78, 0.76, 0.95), (0.2, 0.18, 0.4), (0.575, 0.555, 0.78)))
    # 4 terra: sentiero viola scuro con sassolini azzurri
    out.append(terra(((0.09, 0.055, 0.16), (0.22, 0.15, 0.32), (0.38, 0.28, 0.50)), 540, (0.21, 0.145, 0.30),
                     [(0.42, 0.46, 0.68), (0.34, 0.34, 0.56), (0.5, 0.44, 0.7)], (0.12, 0.4, 0.3)))
    # 5 roccia: azzurra, crepe nere, muschio turchese
    out.append(roccia(((0.015, 0.018, 0.05), (0.07, 0.08, 0.18), (0.24, 0.29, 0.46), (0.56, 0.64, 0.90)), 560, (0.08, 0.42, 0.36),
                      (0.235, 0.285, 0.43), (0.45, 0.75, 0.85)))
    # 6 neve: ombre blu profonde
    out.append(neve(((0.26, 0.40, 0.82), (0.62, 0.74, 0.97), (0.95, 0.98, 1.0)), 570, (0.645, 0.74, 0.935)))
    # 7 selciato: ciottoli viola, blu e ardesia, col riflesso della luna e le fughe quasi nere (tinte vicine: a tinte vive la piazza
    # sembrava un mosaico e le figure ci si perdevano)
    out.append(selciato([(0.37, 0.35, 0.60), (0.32, 0.37, 0.62), (0.38, 0.40, 0.57), (0.34, 0.34, 0.58)], 580, (0.16, 0.18, 0.34),
                        (0.12, 0.32, 0.27), (0.32, 0.38, 0.58), (0.335, 0.365, 0.55), salto=0.16))
    return out


def fai_mappe_notte():
    """Atlante della notte per le mappe lontane (stessi 8 materiali e stesse forme di fai_mappe, ridipinti): la Selva
    sotto la luna verde (muschio turchese con le spore accese, foglie d'argento, fango viola con le pozze che
    riflettono le stelle, roccia azzurra coi licheni) e la Distesa sotto l'eclissi (dune viola con le creste rosa,
    arenaria color vino, argilla con le crepe di brace, ciottoli scuri con schegge di cristallo). I puntini molto
    saturi e chiari (spore, crepe, schegge) di notte fanno un filo di luce: li accende terreno.gdshader."""
    out = []
    # 0 muschio di luna: cuscinetti turchesi, punte chiare, spore accese, fessure blu notte
    cusc = frattale(6, 4, 100); fine = frattale(48, 2, 101)
    pun, ident = macchie(220, 0.004, 102)
    c = mescola((0.02, 0.09, 0.12), (0.05, 0.30, 0.27), scalino(cusc, 0.25, 0.7))
    c = mescola3(c, (0.12, 0.52, 0.42), scalino(fine, 0.55, 0.85) * 0.55 * cusc)
    fessura = 1 - scalino(np.abs(frattale(5, 3, 103) - 0.5), 0.0, 0.035)
    c = mescola3(c, (0.01, 0.03, 0.09), fessura * 0.7)
    spora = np.where((ident > 0.5)[..., None], np.array([0.25, 1.0, 0.75]), np.array([0.45, 0.9, 1.0]))
    c = c * (1 - pun[..., None]) + spora * pun[..., None]
    alt = 0.25 + 0.55 * cusc * (1 - fessura * 0.6) + 0.15 * fine
    c *= (1 + 0.35 * luce_da(alt))[..., None]
    out.append((c, alt))
    # 1 foglie cadute: argento e viola su terra indaco, qualche foglia con la nervatura che brilla
    fondo = frattale(5, 4, 110)
    c = mescola((0.04, 0.04, 0.11), (0.06, 0.13, 0.17), scalino(fondo, 0.4, 0.7))
    m, ident, nerv = foglie(420, 0.05, 0.007, 111)
    tinta = np.where((ident > 0.66)[..., None], np.array([0.52, 0.66, 0.74]),
            np.where((ident > 0.3)[..., None], np.array([0.30, 0.42, 0.56]), np.array([0.34, 0.22, 0.48])))
    tinta = tinta * (0.8 + 0.35 * ident)[..., None]
    accesa = (ident > 0.9)[..., None] * nerv[..., None]
    tinta = tinta * (1 + 0.3 * nerv)[..., None] * (1 - accesa) + np.array([0.3, 1.0, 0.85]) * accesa
    c = c * (1 - m[..., None]) + tinta * m[..., None]
    out.append((c, 0.2 + 0.25 * fondo + m * (0.45 + 0.2 * ident)))
    # 2 terra umida: fango viola scuro, rivoli, pozze che riflettono il cielo con le stelle
    grande = frattale(4, 4, 120); grana = frattale(56, 2, 121)
    c = mescola((0.08, 0.05, 0.13), (0.20, 0.14, 0.30), grande * 0.7 + grana * 0.3)
    vena = 1 - scalino(np.abs(frattale(6, 3, 125) - 0.5), 0.0, 0.03)
    c = mescola3(c, (0.03, 0.03, 0.08), vena * 0.6)
    mus = scalino(frattale(8, 3, 126), 0.6, 0.75)
    c = mescola3(c, (0.05, 0.26, 0.22), mus * 0.7)
    pozza = scalino(frattale(3, 4, 122), 0.64, 0.7)
    c = mescola3(c, (0.04, 0.07, 0.22), pozza * 0.85)
    c = mescola3(c, (0.30, 0.42, 0.75), pozza * scalino(frattale(12, 2, 127), 0.6, 0.8) * 0.5)
    stella, _ = macchie(90, 0.0028, 128)
    c = mescola3(c, (0.85, 0.95, 1.0), stella * pozza)
    sasso, ident = macchie(110, 0.007, 123)
    c = mescola3(c, (0.34, 0.32, 0.5), sasso * (0.4 + 0.5 * ident) * (1 - pozza))
    ram, _, _ = foglie(26, 0.08, 0.0035, 124)
    c = mescola3(c, (0.06, 0.05, 0.1), ram * 0.8)
    out.append((c, (0.3 + 0.3 * grande + 0.1 * grana) * (1 - pozza * 0.8) + sasso * 0.4 + ram * 0.3))
    # 3 roccia muschiosa: pietra azzurra con il muschio turchese sulle facce e i licheni accesi nelle crepe
    strati = pennellate(8, 30, 130) * 0.5 + frattale(6, 4, 131) * 0.5
    d1, bordo, ident = celle_voronoi(9, 132)
    crepa = np.maximum(1 - scalino(bordo, 0.0, 0.025), 1 - scalino(np.abs(frattale(4, 3, 134) - 0.5), 0.0, 0.02))
    c = mescola((0.12, 0.16, 0.30), (0.34, 0.44, 0.64), strati) * (0.88 + 0.16 * ident)[..., None]
    c = mescola3(c, (0.03, 0.04, 0.10), crepa * 0.8)
    mus = scalino(frattale(7, 4, 133) + crepa * 0.25 - d1 * 0.15, 0.5, 0.68)
    c = mescola3(c, (0.06, 0.36, 0.30), mus * 0.85)
    lichene, _ = macchie(70, 0.005, 135)
    c = mescola3(c, (0.3, 1.0, 0.8), lichene * mus)
    alt = 0.25 + 0.55 * strati * (1 - crepa) + mus * 0.15
    c *= (1 + 0.3 * luce_da(alt))[..., None]
    out.append((c, alt))
    # 4 sabbia rossa → dune sotto l'eclissi: viola e magenta, creste rosa di luna, granelli che luccicano
    yy = np.mgrid[0:N, 0:N][0] / N
    torsione = frattale(3, 3, 140) * 2.6
    onda = np.sin((yy * 18 + torsione) * 2 * np.pi)
    cresta = scalino(onda, 0.55, 0.95)
    grana = frattale(80, 2, 141)
    c = mescola((0.12, 0.07, 0.24), (0.29, 0.17, 0.45), (onda * 0.5 + 0.5) * 0.55 + frattale(4, 3, 142) * 0.45)
    c = mescola3(c, (0.68, 0.56, 0.88), cresta * 0.34)
    c *= (0.9 + 0.18 * grana)[..., None]
    m, _ = macchie(70, 0.004, 143)
    c = mescola3(c, (0.10, 0.03, 0.12), m * 0.7)
    brillo, _ = macchie(110, 0.0016, 144)
    c = mescola3(c, (1.0, 0.5, 0.9), brillo * 0.95)
    out.append((c, 0.3 + 0.35 * (onda * 0.5 + 0.5) + 0.1 * grana))
    # 5 arenaria: strati color vino, prugna e malva, fori e spaccature nere
    strato = frattale(3, 3, 150) * 0.6
    banda = (yy * 9 + strato) % 1.0
    tono = np.floor((yy * 9 + strato)) % 3
    base = np.where((tono == 0)[..., None], np.array([0.27, 0.13, 0.33]),
           np.where((tono == 1)[..., None], np.array([0.43, 0.29, 0.54]), np.array([0.19, 0.10, 0.28])))
    c = base * (0.82 + 0.3 * frattale(24, 3, 151))[..., None]
    sottile = np.abs(np.sin((yy * 9 + strato) * np.pi * 6)) ** 6
    c = mescola3(c, (0.14, 0.05, 0.16), sottile * 0.35)
    gradino = 1 - scalino(banda, 0.0, 0.06)
    c = mescola3(c, (0.08, 0.03, 0.10), gradino * 0.75)
    c = mescola3(c, (0.72, 0.56, 0.86), scalino(banda, 0.9, 1.0) * 0.3)          # il bordo dello strato prende la luna
    fori, _ = macchie(30, 0.012, 152)
    c = mescola3(c, (0.06, 0.02, 0.08), fori * 0.7)
    crepa = 1 - scalino(celle_voronoi(9, 153)[1], 0.0, 0.03)
    c = mescola3(c, (0.05, 0.02, 0.07), crepa * 0.8)
    out.append((c, (0.35 + 0.45 * banda) * (1 - gradino * 0.5) * (1 - fori * 0.6) * (1 - crepa * 0.7)))
    # 6 argilla crepata: zolle color prugna, e dentro le crepe la brace dell'eclissi
    d1, bordo, ident = celle_voronoi(36, 160)
    crepa = 1 - scalino(bordo, 0.015, 0.07)
    c = mescola((0.17, 0.10, 0.25), (0.32, 0.21, 0.42), ident * 0.6 + frattale(20, 3, 161) * 0.4)
    c = mescola3(c, (0.6, 0.48, 0.74), scalino(1 - bordo, 0.85, 0.95) * 0.25)
    c = mescola3(c, (0.10, 0.02, 0.05), crepa * 0.9)
    brace = (1 - scalino(bordo, 0.0, 0.03)) * scalino(frattale(5, 3, 162), 0.35, 0.7)
    c = mescola3(c, (1.0, 0.25, 0.3), brace * 0.95)
    out.append((c, (1 - crepa) * (0.5 + 0.2 * scalino(bordo, 0.0, 0.25) + 0.15 * ident)))
    # 7 ghiaia del deserto: ciottoli scuri sopra sabbia viola, e qua e là una scheggia di cristallo che brilla
    d1, bordo, ident = celle_voronoi(400, 170)
    forma = d1 + (frattale(40, 2, 172) - 0.5) * 0.35
    sasso = scalino(0.5 - forma, 0.0, 0.12) * (ident > 0.35)
    c = mescola((0.16, 0.09, 0.27), (0.31, 0.18, 0.43), frattale(30, 3, 171))
    pietre = np.where((ident > 0.75)[..., None], np.array([0.10, 0.07, 0.14]), np.where((ident > 0.5)[..., None], np.array([0.22, 0.14, 0.28]), np.array([0.36, 0.26, 0.44])))
    pietre = pietre * (0.85 + 0.45 * (1 - d1))[..., None]
    scheggia = (ident > 0.965)[..., None]
    pietre = np.where(scheggia, np.array([1.0, 0.3, 0.55]) * (0.7 + 0.5 * (1 - d1))[..., None], pietre)
    c = c * (1 - sasso[..., None]) + pietre * sasso[..., None]
    out.append((c, 0.25 + 0.15 * frattale(30, 3, 171) + sasso * (0.4 + 0.3 * (1 - d1))))
    return out


def salva_atlante(tasselli, percorso):
    atlante = np.zeros((N * 2, N * 4, 4), dtype=np.uint8)
    for k, (col, alt) in enumerate(tasselli):
        r, c = divmod(k, 4)
        rgba = np.concatenate([np.clip(col, 0, 1), np.clip(alt, 0, 1)[..., None]], axis=2)
        atlante[r * N:(r + 1) * N, c * N:(c + 1) * N] = (rgba * 255 + 0.5).astype(np.uint8)
    Image.fromarray(atlante, 'RGBA').save(percorso, optimize=True)
    return atlante


def variazione():
    """Toni che cambiano su decine di metri: rompono la ripetizione dei riquadri."""
    var = np.stack([frattale(3, 5, 90), frattale(4, 5, 91), frattale(6, 4, 92)], axis=2)
    return Image.fromarray((var * 255).astype(np.uint8), 'RGB').resize((256, 256), Image.LANCZOS)


ATLANTI = {'terreno': fai, 'terreno_mappe': fai_mappe, 'terreno_notte': fai_notte, 'terreno_mappe_notte': fai_mappe_notte}


def scrivi(lavoro):
    nome, dest, anteprima = lavoro
    atlante = salva_atlante(ATLANTI[nome](), os.path.join(dest, nome + '.png'))
    if anteprima:
        Image.fromarray(atlante[..., :3], 'RGB').resize((2048, 1024), Image.LANCZOS).save(os.path.join(anteprima, nome + '.png'))
    return nome


if __name__ == '__main__':
    # [--solo terreno,terreno_notte] [--anteprima cartella]     (dopo: tools/banco/importa.sh)
    arg = dict(zip(sys.argv[1::2], sys.argv[2::2]))
    dest = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'texture')
    os.makedirs(dest, exist_ok=True)
    quali = arg.get('--solo', ','.join(ATLANTI)).split(',')
    variazione().save(os.path.join(dest, 'variazione.png'), optimize=True)
    from multiprocessing import Pool
    with Pool(min(4, len(quali))) as p:
        for nome in p.imap_unordered(scrivi, [(q, dest, arg.get('--anteprima')) for q in quali]):
            print('scritto', nome)
