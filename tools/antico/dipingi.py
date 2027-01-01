# Le texture dello stile antico (ramo prova-stile-hexen): 128 x 128 pixel, quattro metri, 256 colori in sedici scale da sedici.
# Come si dipingevano le mura dei giochi di spade e stregoni della fine degli anni Novanta: si modella un rilievo, lo si illumina da
# sopra a sinistra, e ogni pixel prende uno dei sedici toni della sua materia. Niente è preso da giochi esistenti.
#   python tools/antico/dipingi.py [copia_grande.png]      (serve numpy: va bene il python dentro Blender; sette secondi, una texture per processo)
# Scrive godot/texture/antico/mura.png (una griglia: ogni casella uno strato, l'alfa dice che cosa fa luce da sé), fuoco.png, tavolozza.png.
import os, struct, sys, zlib
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.join(QUI, '..', '..', 'godot', 'texture', 'antico')
N, S = 128, 4
G = N * S
rng = np.random.default_rng(1997)

# ------------------------------------------------------------------ la tavolozza
SCALE = {
    'pietra': [(9, 7, 6), (44, 37, 30), (92, 78, 62), (146, 127, 100), (206, 188, 154)],
    'grigio': [(8, 8, 10), (38, 39, 43), (80, 81, 84), (132, 132, 130), (196, 195, 188)],
    'terra': [(10, 6, 4), (46, 29, 17), (90, 60, 35), (140, 98, 58), (198, 154, 102)],
    'lacca': [(13, 3, 3), (56, 11, 8), (112, 25, 15), (168, 56, 32), (226, 134, 84)],
    'oro': [(14, 8, 3), (66, 42, 12), (132, 90, 26), (196, 146, 50), (252, 226, 140)],
    'bronzo': [(5, 8, 6), (24, 40, 31), (52, 78, 58), (100, 128, 92), (180, 198, 146)],
    'giada': [(2, 10, 10), (8, 48, 44), (22, 98, 84), (70, 168, 138), (194, 242, 212)],
    'osso': [(16, 12, 8), (66, 54, 38), (124, 106, 76), (184, 166, 126), (240, 230, 198)],
    'ardesia': [(8, 6, 13), (34, 29, 46), (68, 60, 86), (118, 108, 138), (196, 186, 208)],
    'blu': [(3, 5, 16), (15, 25, 64), (36, 58, 126), (90, 124, 194), (194, 216, 250)],
    'fuoco': [(52, 7, 0), (140, 28, 0), (226, 90, 6), (255, 172, 36), (255, 250, 190)],
    'incanto': [(26, 4, 52), (74, 20, 134), (134, 56, 214), (196, 128, 255), (250, 232, 255)],
    'pelle': [(20, 10, 7), (82, 47, 32), (146, 94, 66), (204, 150, 112), (246, 216, 182)],
    'nero': [(3, 3, 3), (18, 17, 17), (38, 35, 33), (64, 59, 55), (108, 101, 93)],
    'muschio': [(5, 8, 2), (24, 32, 10), (52, 64, 22), (96, 112, 44), (168, 184, 94)],
    'sangue': [(12, 0, 0), (50, 3, 3), (104, 9, 8), (176, 26, 17), (255, 100, 66)],
}
NOMI = list(SCALE)
TAV = np.zeros((16, 16, 3))
for r, k in enumerate(NOMI):
    c = np.array(SCALE[k], float)
    for i in range(16):
        t = i / 15 * 4
        a = min(int(t), 3)
        TAV[r, i] = c[a] + (c[a + 1] - c[a]) * (t - a)
TAV = np.round(TAV).astype(np.uint8)


def png(file, im):
    im = np.asarray(im, np.uint8)
    h, w, n = im.shape
    grezzo = b''.join(b'\0' + im[y].tobytes() for y in range(h))
    def pezzo(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    with open(file, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + pezzo(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, {3: 2, 4: 6}[n], 0, 0, 0)) + pezzo(b'IDAT', zlib.compress(grezzo, 9)) + pezzo(b'IEND', b''))


# ------------------------------------------------------------------ arnesi (tutto si ripete ai bordi)
yy, xx = np.mgrid[0:G, 0:G] / S + 0.5 / S          # coordinate in pixel della texture finita


def liscia(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


def sfoca(h, r):
    for asse in (0, 1):
        k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / max(r, 0.5)) ** 2)
        k /= k.sum()
        h = sum(np.roll(h, i - 3 * r, asse) * v for i, v in enumerate(k))
    return h


def rumore(passo, lato=N, seme=None):
    """rumore a valori, ripetibile; `passo` in pixel (deve dividere 128)"""
    g = rng if seme is None else np.random.default_rng(seme)
    n = max(1, lato // passo)
    v = g.random((n, n))
    t = np.arange(lato) / passo
    i = t.astype(int) % n
    f = t % 1
    f = f * f * (3 - 2 * f)
    a = v[i][:, i] * (1 - f)[None, :] + v[i][:, (i + 1) % n] * f[None, :]
    b = v[(i + 1) % n][:, i] * (1 - f)[None, :] + v[(i + 1) % n][:, (i + 1) % n] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def nube(passo=32, ottave=4):
    s, p, tot = 0, 1.0, 0
    for o in range(ottave):
        q = passo >> o
        if q < 1:
            break
        s = s + rumore(q) * p
        tot += p
        p *= 0.55
    return s / tot


def rimpicciolisci(h):
    return h.reshape(N, S, N, S).mean((1, 3))


def scatola(x0, y0, x1, y1, r=0.0):
    """distanza da un rettangolo (negativa dentro)"""
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    dx = np.abs((xx - cx + 64) % 128 - 64) - hx
    dy = np.abs((yy - cy + 64) % 128 - 64) - hy
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


def tondo(cx, cy, r, sx=1.0, sy=1.0):
    return (np.hypot((xx - cx) / sx, (yy - cy) / sy) - r) * min(sx, sy)


def linea(p, larga):
    d = np.full((G, G), 1e9)
    for (x0, y0), (x1, y1) in zip(p[:-1], p[1:]):
        vx, vy = x1 - x0, y1 - y0
        t = np.clip(((xx - x0) * vx + (yy - y0) * vy) / (vx * vx + vy * vy + 1e-9), 0, 1)
        d = np.minimum(d, np.hypot(xx - x0 - t * vx, yy - y0 - t * vy))
    return d - larga


def spirale(cx, cy, r0, r1, giri, verso=1, da=0.0, larga=1.6, passi=40):
    p = []
    for i in range(passi + 1):
        t = i / passi
        a = da + verso * giri * 2 * np.pi * t
        r = r0 + (r1 - r0) * t
        p.append((cx + np.cos(a) * r, cy + np.sin(a) * r))
    return linea(p, larga)


def gonfia(d, bordo, alto=1.0):
    """da una distanza a un rilievo tondo: zero fuori, `alto` a `bordo` pixel dal bordo"""
    t = np.clip(-d / bordo, 0, 1)
    return np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) * alto


def specchia(h):
    return np.where(xx < 64, h, h[:, ::-1])


class Quadro:
    """una texture: rilievo, materia (riga della tavolozza), quanto è chiara la materia, quanto fa luce"""
    def __init__(q, materia='pietra', base=6.5):
        q.h = np.zeros((G, G))
        q.m = np.full((N, N), NOMI.index(materia))
        q.b = np.full((N, N), float(base))
        q.luce = np.zeros((N, N))

    def su(q, d, bordo=2.0, alto=1.0):
        q.h = np.maximum(q.h, 0) + gonfia(d, bordo, alto)
        return q

    def tinta(q, dove, materia=None, base=None, piu=0.0):
        d = rimpicciolisci(np.asarray(dove, float)) > 0.5 if np.shape(dove)[0] == G else np.asarray(dove)
        if materia:
            q.m[d] = NOMI.index(materia)
        if base is not None:
            q.b[d] = base
        q.b[d] += piu
        return q

    def finisci(q, forza=1.0, grana=1.2, sporco=1.6, consumo=1.0, macchie=32):
        h = rimpicciolisci(q.h) * 4
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5
        dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5
        ombra = np.clip(dx * 0.7 + dy * 1.0, -2.6, 2.6)
        vicino, largo = sfoca(h, 1), sfoca(h, 4)
        t = q.b + forza * (ombra * 1.7 + np.clip(h - vicino, -1, 1) * 2.0 * consumo + np.clip(h - largo, -2.4, 1.2) * 1.5)
        t = t + (nube(macchie, 4) - 0.5) * 2 * sporco * 1.6 + (rng.random((N, N)) - 0.5) * 2 * grana * 0.6 + (rumore(2) - 0.5) * 2 * grana * 0.7
        t = np.where(q.luce > 0, np.maximum(t, 7 + q.luce * 8), t)
        i = np.clip(np.round(t), 0, 15).astype(int)
        return np.dstack([TAV[q.m, i], np.where(q.luce > 0, 255, 0).astype(np.uint8)])


def conci(q, corsi, larghi, fuga=1.3, tondo_=2.4, alto=1.0, sfalsa=0.5, vari=1.0):
    """corsi di pietre: `corsi` le altezze (sommano 128), `larghi` quante per corso; torna il numero di ogni pietra"""
    y0, chi, n = 0, np.zeros((G, G), int), 0
    for r, c in enumerate(corsi):
        k = larghi[r % len(larghi)]
        w = 128 / k
        tagli = [((i + (sfalsa if r % 2 else 0)) * w + (rng.random() - 0.5) * w * 0.28 * vari) for i in range(k)]
        for i in range(k):
            a, b = tagli[i], tagli[(i + 1) % k] + (128 if i == k - 1 else 0)
            d = scatola(a + fuga / 2, y0 + fuga / 2, b - fuga / 2, y0 + c - fuga / 2, 1.2)
            d = d + (np.kron(rumore(8), np.ones((S, S))) - 0.5) * 1.6      # bordi mangiati
            q.h = q.h + gonfia(d, tondo_, alto * (0.75 + 0.5 * rng.random()))
            n += 1
            chi = np.where(d < 0, n, chi)
        y0 += c
    piccolo = chi[S // 2::S, S // 2::S]
    toni = np.concatenate([[-4.0], (rng.random(n) - 0.5) * 2.6 * vari])
    q.b += toni[piccolo]
    return piccolo


def crepe(q, quante, lunghe=40, fondo=0.8):
    for _ in range(quante):
        x, y, a = rng.random() * 128, rng.random() * 128, rng.random() * 6.28
        p = [(x, y)]
        for _ in range(int(lunghe / 5)):
            a += (rng.random() - 0.5) * 1.5
            x, y = x + np.cos(a) * 5, y + np.sin(a) * 5
            p.append((x, y))
        d = linea(p, 0.45)
        q.h -= gonfia(d, 0.6, fondo)
    return q


def colature(q, quante, materia='nero', piu=-2.0, da=0, lunghe=60):
    for _ in range(quante):
        x, l, w = rng.integers(0, 128), rng.integers(lunghe // 3, lunghe), rng.integers(1, 4)
        for i in range(l):
            yq = int(da + i)
            if yq < 128 and rng.random() < 1.15 - i / l:
                q.b[yq, np.arange(x, x + w) % 128] += piu * (1 - i / l)
    return q


def greca(q, y0, alta, passo=32, larga=2.6, alto=1.2):
    """fregio a greca: una linea sola che si avvolge e torna (disegno nostro, di quelli che si trovano sui bronzi antichi)"""
    a = alta - 6
    for k in range(128 // passo):
        x, y, u = k * passo, y0 + 3, passo / 8
        p = [(x, y + a), (x + u * 0.9, y + a), (x + u * 0.9, y), (x + u * 6.4, y), (x + u * 6.4, y + a * 0.74), (x + u * 2.8, y + a * 0.74), (x + u * 2.8, y + a * 0.36), (x + u * 4.7, y + a * 0.36)]
        q.h += gonfia(linea(p, larga / 2), 1.4, alto)
        q.h += gonfia(linea([(x + u * 6.4, y + a), (x + passo, y + a)], larga / 2), 1.4, alto) * (np.abs(xx - x - u * 7.2) < u)
    return q


# ------------------------------------------------------------------ le pareti
def muro():
    q = Quadro('pietra', 6.6)
    conci(q, [36, 28, 36, 28], [3, 2, 3, 4], 1.8, 3.2, 1.15)
    crepe(q, 5)
    colature(q, 10)
    return q.finisci(1.0, 1.3, 1.7)


def muro_alto():
    q = Quadro('terra', 4.6)
    conci(q, [22, 20, 22, 21, 22, 21], [5, 4, 6, 5], 2.0, 3.0, 1.2, vari=1.4)
    crepe(q, 4)
    colature(q, 14, lunghe=90)
    return q.finisci(1.0, 1.5, 2.2)


def zoccolo():
    q = Quadro('pietra', 5.6)
    for y in (0, 64):
        for x in (0, 64):
            q.h += gonfia(scatola(x + 1, y + 1, x + 63, y + 63, 2), 5, 1.5)
            q.h -= gonfia(scatola(x + 9, y + 9, x + 55, y + 55, 2), 2, 0.8)
    crepe(q, 4)
    m = nube(32, 3) + 0.25 * np.linspace(-1, 1, N)[:, None]
    q.tinta(m > 0.62, 'muschio', piu=0.3)
    return q.finisci(1.0, 1.4, 1.8)


def fregio():
    q = Quadro('pietra', 7.0)
    for y in (0, 64):
        q.h += gonfia(scatola(-1, y + 1, 129, y + 9, 0), 3, 1.6) + gonfia(scatola(-1, y + 55, 129, y + 63, 0), 3, 1.6)
        greca(q, y + 14, 36, 32, 4.4, 1.5)
    q.tinta(rimpicciolisci(((yy % 64 > 11) & (yy % 64 < 53)).astype(float)) > 0.5, 'terra', piu=-0.8)
    crepe(q, 5)
    return q.finisci(1.1, 1.2, 1.4)


def maschera():
    """il volto che mangia la notte: corna a voluta, occhi tondi, zanne. Sta al centro delle campate"""
    q = Quadro('pietra', 5.4)
    q.h += gonfia(scatola(2, 2, 126, 126, 3), 5, 1.4) - gonfia(scatola(11, 11, 117, 117, 4), 3, 1.5)
    f = np.zeros((G, G))
    def su(d, bordo, alto):
        nonlocal f
        f = np.maximum(f, gonfia(d, bordo, alto))
    su(tondo(64, 66, 40, 1.0, 0.95), 26, 2.4)                                      # la testa
    su(tondo(64, 96, 30, 1.0, 0.62), 12, 2.2)
    su(spirale(27, 30, 3, 15, 1.35, -1, 0.4, 4.2), 4, 2.8)                         # corna
    su(linea([(36, 42), (46, 46), (57, 40), (64, 30)], 5.0), 5, 3.2)               # sopracciglia che si alzano
    su(tondo(26, 74, 11, 0.85, 1.3), 8, 2.0)                                       # orecchie
    su(spirale(25, 95, 2, 9, 1.2, 1, 0.0, 2.8), 3, 2.2)                            # barba a ricci
    su(spirale(40, 112, 2, 7, 1.1, -1, 1.0, 2.4), 3, 2.3)
    f = f - gonfia(tondo(45, 58, 10.5, 1.12, 0.9), 3, 1.6)                         # orbite
    f = f + gonfia(tondo(45, 58, 7.4), 6, 2.0)
    su(linea([(64, 50), (64, 70)], 5.5), 5, 3.6)                                   # naso
    su(tondo(55.5, 75, 5.5, 1.2, 0.9), 4, 3.7)
    bocca = scatola(37, 84, 91, 102, 7)
    f = f * (1 - liscia(1, -1, bocca)) + 0.2 * liscia(1, -1, bocca)
    for x, l, w in ((42, 15, 4.2), (51, 8, 3.4), (59, 8, 3.4)):                    # zanne
        dente = np.maximum(np.abs(xx - x) - w * np.clip(1 - (yy - 84) / l, 0, 1), 84 - yy)
        dente = np.where((yy > 83) & (yy < 84 + l), dente, 9)
        f = np.maximum(f, gonfia(dente, 2, 2.2))
    f = specchia(f)
    q.h += f
    pieno = rimpicciolisci((f > 0.35).astype(float)) > 0.5
    q.tinta(pieno, 'pietra', 7.4)
    bo = rimpicciolisci(((specchia(bocca) < -0.5) & (f < 0.6)).astype(float)) > 0.5
    q.tinta(bo, 'nero', 1.5)
    q.tinta(rimpicciolisci((specchia(tondo(45, 58, 3.4)) < 0).astype(float)) > 0.5, 'fuoco')
    q.luce[rimpicciolisci((specchia(tondo(45, 58, 3.4)) < 0).astype(float)) > 0.5] = 0.55
    crepe(q, 3)
    colature(q, 5, da=66, lunghe=60)
    return q.finisci(1.05, 1.1, 1.2)


def teschi():
    q = Quadro('osso', 2.4)
    for r in range(4):
        for k in range(5):
            cx = (k * 25.6 + (12.8 if r % 2 else 0) + rng.random() * 3) % 128
            cy = r * 32 + 13 + rng.random() * 2
            for ox in (-128, 0, 128):
                x = cx + ox
                if x < -16 or x > 144:
                    continue
                t = np.minimum(tondo(x, cy, 10.5, 1.0, 0.95), scatola_libera(x - 6, cy + 4, x + 6, cy + 15, 3))
                d = gonfia(t, 7, 2.2)
                for s in (-1, 1):
                    d -= gonfia(tondo(x + s * 4.3, cy + 2.5, 3.0), 1.6, 1.8)
                d -= gonfia(tondo(x, cy + 7.2, 1.5), 1.0, 1.2)
                for i in range(-2, 3):
                    d -= gonfia(linea([(x + i * 2.3, cy + 10.5), (x + i * 2.3, cy + 14.5)], 0.35), 0.5, 0.8)
                q.h = np.where(t < 0, np.maximum(d, 0.05), q.h)
                q.tinta(rimpicciolisci((t < 0).astype(float)) > 0.5, 'osso', 7.2 + rng.random() * 2 - 1)
                buchi = np.minimum(np.minimum(tondo(x - 4.3, cy + 2.5, 2.4), tondo(x + 4.3, cy + 2.5, 2.4)), tondo(x, cy + 7.2, 1.2))
                q.tinta(rimpicciolisci((buchi < 0).astype(float)) > 0.5, 'osso', 1.0)
    return q.finisci(1.0, 1.0, 1.5)


def scatola_libera(x0, y0, x1, y1, r=0.0):
    cx, cy, hx, hy = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2 - r, (y1 - y0) / 2 - r
    dx, dy = np.abs(xx - cx) - hx, np.abs(yy - cy) - hy
    return np.hypot(np.maximum(dx, 0), np.maximum(dy, 0)) + np.minimum(np.maximum(dx, dy), 0) - r


def ossario():
    q = Quadro('osso', 5.0)
    conci(q, [18, 14, 18, 14, 18, 14, 18, 14], [4, 5, 3], 1.6, 2.6, 1.0, vari=1.3)
    crepe(q, 6)
    colature(q, 16, lunghe=80)
    return q.finisci(1.0, 1.4, 2.4)


def bronzo():
    q = Quadro('bronzo', 6.0)
    for x in (0, 64):
        for y in (0, 64):
            q.h += gonfia(scatola(x + 1, y + 1, x + 63, y + 63, 2), 3, 1.2) - gonfia(scatola(x + 8, y + 8, x + 56, y + 56, 1), 2, 0.7)
            for bx in (4.5, 24, 40, 59.5):
                for by in (4.5, 59.5):
                    q.h += gonfia(tondo(x + bx, y + by, 2.6), 2.4, 1.4)
            q.h += gonfia(spirale(x + 22, y + 32, 2, 11, 1.6, 1, 0, 1.7), 1.6, 1.1) + gonfia(spirale(x + 42, y + 32, 2, 11, 1.6, 1, np.pi, 1.7), 1.6, 1.1)
    q.tinta(nube(32, 4) > 0.56, 'terra', piu=-0.6)
    colature(q, 10, piu=-1.6)
    return q.finisci(1.05, 1.2, 1.6)


def lacca():
    q = Quadro('lacca', 5.8)
    for k in range(4):
        q.h += gonfia(scatola(k * 32 + 1, -1, k * 32 + 31, 129, 0), 2.4, 1.2)
        q.b += rimpicciolisci((np.abs(xx - k * 32 - 16) < 15).astype(float)) * (rng.random() - 0.5) * 2
    for y in (12, 108):
        d = scatola(-1, y - 6, 129, y + 6, 0)
        q.h = np.where(d < 0, 1.4 + gonfia(d, 2, 1.0), q.h)
        q.tinta(d < 0, 'nero', 6.5)
        for x in range(8, 128, 16):
            t = tondo(x, y, 3.4)
            q.h += gonfia(t, 3, 1.4)
            q.tinta(t < 0, 'oro', 8.0)
    vena = np.repeat(rumore(4)[:1], N, 0) * 0.5 + 0.5 * rumore(2)
    q.b += (vena - 0.5) * 2.4
    q.tinta(nube(16, 4) > 0.67, 'terra', piu=-1.0)
    return q.finisci(1.0, 1.0, 1.7)


def grata_carta():
    """la carta illuminata dietro la grata: fa luce da sé"""
    q = Quadro('oro', 8.0)
    luce = np.clip(1 - np.hypot(np.arange(N)[None, :] % 64 - 32, np.arange(N)[:, None] % 64 - 32) / 46, 0, 1)
    q.b = 5.5 + luce * 8.5
    q.luce = 0.12 + luce * 0.7
    d = np.full((G, G), 9.0)
    for p in (0, 64):
        d = np.minimum(d, np.minimum(np.abs((xx - p + 64) % 128 - 64), np.abs((yy - p + 64) % 128 - 64)) - 3.4)
    for p in range(0, 128, 16):
        d = np.minimum(d, np.minimum(np.abs((xx + yy - p) % 16 - 8), np.abs((xx - yy - p) % 16 - 8)) * 0.707 - 0.75)
    q.h += gonfia(d, 2.4, 1.6)
    legno_ = rimpicciolisci((d < 0).astype(float)) > 0.5
    q.tinta(legno_, 'lacca', 4.6)
    q.luce[legno_] = 0
    return q.finisci(1.0, 0.6, 0.5)


def tesoro():
    q = Quadro('terra', 5.0)
    conci(q, [32, 32, 32, 32], [3, 4, 3, 4], 1.8, 3.0, 1.0)
    for x in (32, 96):
        t = tondo(x, 64, 24)
        q.h = np.where(t < 0, 1.6 + gonfia(t, 5, 1.4) - gonfia(tondo(x, 64, 17), 2, 0.9), q.h)
        q.tinta(t < 0, 'oro', 7.5)
        for a in np.arange(0, 6.28, np.pi / 4):
            q.h += gonfia(tondo(x + np.cos(a) * 10.5, 64 + np.sin(a) * 10.5, 4.2), 3, 0.9)
        q.h += gonfia(tondo(x, 64, 4.6), 4, 1.3)
        q.h -= gonfia(scatola(x - 2, 62, x + 2, 66), 1, 1.0)
    return q.finisci(1.0, 1.1, 1.6)


def ardesia():
    q = Quadro('ardesia', 5.6)
    conci(q, [42, 22, 42, 22], [2, 5, 2, 5], 1.8, 3.2, 1.2)
    crepe(q, 6)
    colature(q, 12)
    return q.finisci(1.0, 1.2, 1.7)


def rune():
    """la fascia di segni accesi nella sala del custode: segni inventati, non dicono niente a nessuno"""
    q = Quadro('ardesia', 5.0)
    for y in (0, 64):
        q.h += gonfia(scatola(-1, y + 1, 129, y + 8, 0), 3, 1.6) + gonfia(scatola(-1, y + 56, 129, y + 63, 0), 3, 1.6)
        for k in range(4):
            x = k * 32 + 16
            pz = []
            g = np.random.default_rng(40 + k + y)
            nodi = [(x + a * 8, y + 32 + b * 9) for a in (-1, 0, 1) for b in (-1, 0, 1)]
            ordine = g.permutation(9)[:5]
            pz = [nodi[i] for i in ordine]
            d = np.minimum(linea(pz, 1.5), linea([(x - 9, y + 17), (x + 9, y + 17)], 1.3))
            q.h -= gonfia(d, 1.4, 1.0)
            dentro = rimpicciolisci((d < 0.2).astype(float)) > 0.45
            q.tinta(dentro, 'incanto')
            q.luce[dentro] = 0.5
    crepe(q, 3)
    return q.finisci(1.0, 1.0, 1.4)


# ------------------------------------------------------------------ per terra
def lastre():
    q = Quadro('pietra', 6.0)
    conci(q, [64, 64], [2, 2], 2.0, 3.4, 0.9, vari=0.5)
    crepe(q, 7, 50)
    usura = nube(64, 3)
    q.b += (usura - 0.5) * 2.4
    return q.finisci(0.9, 1.5, 1.9)


def lastre_rotte():
    q = Quadro('pietra', 5.4)
    conci(q, [32, 32, 32, 32], [4, 3, 4, 5], 2.4, 3.4, 1.0, vari=1.8)
    crepe(q, 12, 40, 1.1)
    q.tinta(nube(32, 4) > 0.6, 'terra', piu=-1.2)
    return q.finisci(1.0, 1.6, 2.2)


def bordo():
    q = Quadro('grigio', 5.6)
    for y in (0, 64):
        q.h += gonfia(scatola(-1, y + 1, 129, y + 7, 0), 2, 1.0) + gonfia(scatola(-1, y + 57, 129, y + 63, 0), 2, 1.0)
        greca(q, y + 10, 44, 64, 6.4, 1.2)
    crepe(q, 6)
    q.tinta(rimpicciolisci((q.h > 0.6).astype(float)) < 0.4, 'nero', 5.0)
    return q.finisci(0.9, 1.3, 1.8)


def emblema():
    """un quarto del grande loto in mezzo alle sale (gli altri tre sono allo specchio): il centro è in basso a destra"""
    q = Quadro('grigio', 5.8)
    r = np.hypot(xx - 128, yy - 128)
    a = np.arctan2(128 - yy, 128 - xx)
    def disco(da, a_):
        return np.maximum(da - r, r - a_)
    q.h += gonfia(disco(112, 125), 2, 1.2)
    for giro, (da, lungo, largo, sfasa) in enumerate(((52, 104, 0.150, 0.0), (24, 72, 0.21, np.pi / 16), (8, 40, 0.30, 0.0))):
        passo = np.pi / 8
        f = np.abs((a + sfasa + passo / 2) % passo - passo / 2)
        t = np.clip((r - da) / (lungo - da), 0, 1)
        meta = largo * np.sin(np.pi * np.clip(t, 0, 1) ** 0.72) * 0.98
        d = np.where((r > da) & (r < lungo), (f - meta) * r, 9)
        su = gonfia(d, 4, 1.4)
        q.h = np.where(d < 0, su + 0.2, q.h)
        q.tinta(rimpicciolisci((d < 0).astype(float)) > 0.5, ('lacca', 'oro', 'lacca')[giro], 5.4 + giro)
    q.tinta(rimpicciolisci((r < 13).astype(float)) > 0.5, 'oro', 8)
    q.h += gonfia(r - 13, 6, 1.4)
    q.tinta(rimpicciolisci((disco(112, 125) < 0).astype(float)) > 0.5, 'oro', 6)
    fuori = rimpicciolisci((r > 126).astype(float)) > 0.5
    q.tinta(fuori, 'pietra', 5.8)
    crepe(q, 8)
    return q.finisci(0.9, 1.4, 1.9)


def terra_ossa():
    q = Quadro('terra', 5.0)
    q.h += np.kron(nube(16, 3), np.ones((S, S))) * 1.6
    conci_ = nube(64, 3)
    for _ in range(9):          # poche: fitte com'erano prima, in combattimento non si vedeva più niente
        x, y, a, l = rng.random() * 128, rng.random() * 128, rng.random() * 3.14, 4 + rng.random() * 7
        for ox in (-128, 0, 128):
            p0, p1 = (x + ox - np.cos(a) * l, y - np.sin(a) * l), (x + ox + np.cos(a) * l, y + np.sin(a) * l)
            d = np.minimum(linea([p0, p1], 1.1), np.minimum(tondo(p0[0], p0[1], 2.0), tondo(p1[0], p1[1], 2.0)))
            q.h = np.where(d < 0, 1.6 + gonfia(d, 1.6, 1.0), q.h)
            q.tinta(d < 0, 'osso', 5.2)
    q.b += (conci_ - 0.5) * 3
    return q.finisci(0.9, 1.8, 2.0)


def scacchi():
    q = Quadro('bronzo', 5.6)
    for i in range(4):
        for j in range(4):
            d = scatola(i * 32 + 0.8, j * 32 + 0.8, i * 32 + 31.2, j * 32 + 31.2, 1)
            q.h += gonfia(d, 2.2, 0.9)
            if (i + j) % 2:
                q.tinta(d < 1, 'grigio', 4.6)
            else:
                q.h -= gonfia(scatola(i * 32 + 9, j * 32 + 9, i * 32 + 23, j * 32 + 23, 0), 1.6, 0.6)
    crepe(q, 6)
    return q.finisci(0.9, 1.3, 1.9)


def assito():
    q = Quadro('terra', 6.0)
    for k in range(8):
        q.h += gonfia(scatola(-1, k * 16 + 0.7, 129, k * 16 + 15.3, 0), 1.6, 0.9)
        q.b[k * 16:k * 16 + 16] += (rng.random() - 0.5) * 2.6
        x = rng.integers(0, 128)
        q.h -= gonfia(np.maximum(np.abs((xx - x + 64) % 128 - 64) - 0.7, np.abs(yy - k * 16 - 8) - 8), 0.7, 0.8)
        for s in (-4, 4):
            q.h += gonfia(tondo((x + s) % 128, k * 16 + 8, 1.5), 1.4, 1.0)
    vena = np.repeat(rumore(8)[:, :1], N, 1) * 0.3 + rumore(16, N) * 0.2 + np.repeat(rumore(1)[:, :1], N, 1) * 0.5
    q.b += (vena - 0.5) * 3
    return q.finisci(1.0, 1.0, 1.6)


# ------------------------------------------------------------------ pezzi
def soffitto():
    q = Quadro('terra', 3.4)
    for i in range(2):
        for j in range(2):
            x, y = i * 64, j * 64
            q.h += gonfia(scatola(x + 1, y + 1, x + 63, y + 63, 0), 3, 1.8) - gonfia(scatola(x + 9, y + 9, x + 55, y + 55, 0), 3, 1.8)
            t = tondo(x + 32, y + 32, 15)
            q.h += gonfia(t, 3, 0.9)
            for a in np.arange(0, 6.28, np.pi / 3):
                q.h += gonfia(tondo(x + 32 + np.cos(a) * 8, y + 32 + np.sin(a) * 8, 4), 3, 0.8)
            q.tinta(t < 0, 'lacca', 4.0)
    return q.finisci(1.0, 1.2, 1.7)


def trave():
    q = Quadro('terra', 4.6)
    for k in range(4):
        q.h += gonfia(scatola(-1, k * 32 + 0.6, 129, k * 32 + 31.4, 0), 3, 1.4)
    vena = np.repeat(rumore(1)[:, :1], N, 1) * 0.6 + np.repeat(np.repeat(rumore(2)[:, ::16], 16, 1), 1, 0)[:, :N] * 0.4
    q.b += (vena - 0.5) * 4
    crepe(q, 3)
    return q.finisci(1.0, 1.2, 1.5)


def fusto():
    """il fusto delle colonne: due giri di loto, una fascia di greca, il drago che sale a voluta"""
    q = Quadro('pietra', 6.6)
    for y in (0, 118):
        q.h += gonfia(scatola(-1, y, 129, y + 9, 0), 4, 1.8)
    for k in range(8):
        for y, su in ((26, 1), (102, -1)):
            d = np.maximum(tondo(k * 16 + 8, y, 9, 0.85, 1.5), (yy - y - 9 if su > 0 else y - 9 - yy))
            q.h += gonfia(d, 4, 1.1)
    for k in range(2):
        onda = [(k * 64 + 32 + np.sin(t * 6.28) * 17, 40 + t * 48) for t in np.linspace(0, 1, 24)]
        d = linea(onda, 4.2)
        q.h += gonfia(d, 4, 1.9)
        squame = (np.sin((yy * 1.6 + np.abs(xx - 64 * k - 32)) * 1.3) > 0.4) & (d < -0.6)
        q.h -= squame * 0.45
        q.h += gonfia(tondo(k * 64 + 32, 38, 6.5, 1.1, 0.9), 5, 2.0)
    crepe(q, 4)
    return q.finisci(1.05, 1.1, 1.4)


def fusto_lacca():
    q = Quadro('lacca', 6.0)
    for y in (0, 116):
        d = scatola(-1, y, 129, y + 11, 0)
        q.h += gonfia(d, 4, 1.8)
        q.tinta(d < 0, 'oro', 6.5)
    for k in range(2):
        onda = [(k * 64 + 32 + np.sin(t * 6.28) * 17, 22 + t * 84) for t in np.linspace(0, 1, 30)]
        d = linea(onda, 4.6)
        q.h += gonfia(d, 4, 1.7)
        q.tinta(rimpicciolisci((d < 0).astype(float)) > 0.5, 'oro', 7.0)
        q.h -= ((np.sin((yy * 1.6 + np.abs(xx - 64 * k - 32)) * 1.3) > 0.4) & (d < -0.6)) * 0.45
    return q.finisci(1.0, 1.0, 1.7)


def ferro():
    q = Quadro('nero', 7.6)
    for k in range(4):
        q.h += gonfia(scatola(k * 32 + 0.6, -1, k * 32 + 31.4, 129, 0), 2, 1.0)
        for y in range(8, 128, 16):
            q.h += gonfia(tondo(k * 32 + 16, y, 2.4), 2.2, 1.4)
    q.tinta(nube(16, 4) > 0.55, 'terra', piu=-2.2)
    return q.finisci(1.0, 1.4, 1.7)


def portone():
    """i battenti di bronzo della soglia"""
    q = Quadro('bronzo', 5.6)
    q.h += gonfia(scatola(1, 1, 63.4, 127, 1), 3, 1.4) + gonfia(scatola(64.6, 1, 127, 127, 1), 3, 1.4)
    for x in (12, 32, 52, 76, 96, 116):
        for y in (12, 30, 98, 116):
            t = tondo(x, y, 4.0)
            q.h += gonfia(t, 4, 2.0)
            q.tinta(t < 0, 'oro', 6.8)
    for x in (32, 96):
        t = tondo(x, 64, 15)
        q.h += gonfia(t, 5, 1.8) - gonfia(tondo(x, 64, 9), 2, 1.0)
        q.tinta(t < 0, 'oro', 6.6)
        q.tinta(tondo(x, 64, 9) < 0, 'nero', 3.0)
        q.h += gonfia(np.abs(tondo(x, 74, 9)) - 1.7, 1.6, 2.0)
    colature(q, 8)
    return q.finisci(1.0, 1.2, 1.6)


def acqua():
    q = Quadro('giada', 4.4)
    c = np.zeros((N, N))
    y, x = np.mgrid[0:N, 0:N] * 2 * np.pi / N
    for k, (a, b, f) in enumerate(((1, 2, 0), (2, -1, 1.7), (-1, 3, 4), (3, 1, 2.2), (2, 3, 5))):
        c += np.sin(a * x + b * y + f + 1.2 * np.sin(b * x - a * y + f * 2))
    c = np.abs(c) / 5
    q.b = 2.0 + 9 * np.clip(0.34 - c, 0, 1) * 3 + (nube(16, 3) - 0.5) * 2
    q.luce = np.clip((0.12 - c) * 4, 0, 0.35)
    return q.finisci(0.0, 0.8, 0.6)


def sigillo():
    """la lastra col sigillo: braciere, leve, trappole"""
    q = Quadro('grigio', 5.6)
    q.h += gonfia(scatola(2, 2, 126, 126, 2), 4, 1.2)
    for r, w in ((52, 3), (38, 2)):
        q.h -= gonfia(np.abs(tondo(64, 64, r)) - w / 2, 1.4, 1.0)
    d = np.minimum(np.abs(tondo(64, 64, 24)) - 3.4, 9)
    d = np.where((yy < 48) & (np.abs(xx - 64) < 9), 9, d)                          # l'anello spezzato in alto
    luna = np.maximum(tondo(64, 65, 13), -tondo(69, 61, 11))
    d = np.minimum(d, luna)
    q.h -= gonfia(d, 1.4, 0.9)
    dentro = rimpicciolisci((d < 0).astype(float)) > 0.5
    q.tinta(dentro, 'incanto')
    q.luce[dentro] = 0.45
    crepe(q, 5)
    return q.finisci(1.0, 1.3, 1.6)


def osso_liscio():
    q = Quadro('osso', 8.0)
    crepe(q, 8)
    return q.finisci(1.0, 1.4, 2.2)


def oro_liscio():
    q = Quadro('oro', 7.6)
    for i in range(8):
        for j in range(8):
            q.h += gonfia(tondo(i * 16 + (8 if j % 2 else 0) + rng.random() * 3, j * 16 + 8, 7.5), 3, 1.1)
    return q.finisci(1.0, 1.1, 1.6)


def tela():
    """gli stendardi: la tela strappata con la luna; l'alfa resta zero, i buchi li fa il pezzo"""
    q = Quadro('lacca', 6.4)
    piega = np.sin(np.arange(N) / 128 * 2 * np.pi * 5) * 1.5
    q.b += piega[None, :]
    for x in (0, 64):
        a = np.minimum(np.abs(tondo(x + 32, 48, 17)) - 2.4, np.maximum(tondo(x + 32, 49, 9), -tondo(x + 36, 46, 8)))
        a = np.where((yy < 36) & (np.abs(xx - x - 32) < 6), 9, a)
        q.tinta(rimpicciolisci((a < 0).astype(float)) > 0.5, 'oro', 8.0)
        for bx in (x + 4, x + 60):
            q.tinta(rimpicciolisci((np.abs(xx - bx) < 1.6).astype(float)) > 0.5, 'oro', 6.5)
    q.b += (rumore(2) - 0.5) * 1.6
    return q.finisci(0.5, 1.0, 2.2)


def bocca():
    """la trappola del ponte: le assi bruciate attorno a un buco, una grata di ferro battuto, e sotto la brace che viene su dall'Abisso"""
    q = Quadro('terra', 4.6)
    for k in range(8):                                                             # le stesse assi del ponte, per traverso
        q.h += gonfia(scatola(-1, k * 16 + 0.5, 129, k * 16 + 15.5, 0), 1.6, 1.0)
        q.b[k * 16:(k + 1) * 16] += (rng.random() - 0.5) * 1.6
        for x in (4.0, 124.0):                                                     # il ponte è già stato rattoppato: le assi finiscono qui, inchiodate in testa
            for y in (k * 16 + 4.6, k * 16 + 11.4):
                chiodo = tondo(x, y, 1.25)
                q.h += gonfia(chiodo, 1.0, 0.9)
                q.tinta(chiodo < 0, 'nero', 6.5)
    q.h -= gonfia(np.minimum(xx, 128 - xx) - 1.1, 0.8, 1.6)
    q.b += (rumore(2) - 0.5) * 1.2
    orlo = nube(16, 3) * 26 + nube(4, 2) * 8                                        # fin dove è arrivato il fuoco: a lingue
    quad = rimpicciolisci(np.maximum(np.abs(xx - 64), np.abs(yy - 64)))
    tondo_ = rimpicciolisci(np.hypot(xx - 64, yy - 64))
    da = quad * 0.55 + tondo_ * 0.45
    arso = np.clip((66 - orlo * 0.62 - da + 8) / 12, 0, 1)
    q.b -= arso * 3.4
    q.m[arso > 0.55] = NOMI.index('nero')
    q.b[arso > 0.55] += 1.6
    crepe(q, 7, 30, 1.0)
    buco = np.maximum(np.abs(xx - 64), np.abs(yy - 64)) - 34 + (np.kron(nube(8, 2), np.ones((S, S))) - 0.5) * 5
    q.h -= gonfia(buco, 2.4, 2.6)
    dentro = rimpicciolisci((buco < 0).astype(float)) > 0.5
    q.tinta(dentro, 'nero', 0.6)
    # la brace in fondo: tizzoni spaccati, accesi solo nelle crepe
    c = np.abs(nube(16, 3) - 0.5) * 2 + (rng.random((N, N)) - 0.5) * 0.10
    vivo = dentro & (c < 0.15) & (tondo_ < 37)                                      # rosso cupo, e arancio solo nel mezzo: accesa di più sembrava sempre sul punto di scoppiare
    q.tinta(vivo, 'sangue', 5.0)
    q.luce[vivo] = np.clip(0.40 - c[vivo] * 2.6, 0.02, 0.40)
    q.tinta(vivo & (c < 0.045), 'fuoco', 5.0)
    q.luce[vivo & (c < 0.045)] = 0.02
    # la grata: un telaio, cinque sbarre per verso, i chiodi agli incroci
    ferro = np.abs(np.maximum(np.abs(xx - 64), np.abs(yy - 64)) - 35.5) - 2.8
    for x in (40, 52, 64, 76, 88):
        ferro = np.minimum(ferro, np.maximum(np.abs(xx - x + np.sin(yy * 0.21 + x) * 0.5) - 1.5, np.abs(yy - 64) - 35))
        ferro = np.minimum(ferro, np.maximum(np.abs(yy - x + np.sin(xx * 0.19 + x) * 0.5) - 1.3, np.abs(xx - 64) - 35))
    storta = np.hypot(xx - 72, yy - 54) < 9                                        # una maglia è saltata: da lì è già passato qualcosa
    ferro = np.where(storta & (np.abs(np.maximum(np.abs(xx - 64), np.abs(yy - 64)) - 35.5) > 4), 9, ferro)
    q.h += gonfia(ferro, 1.6, 3.0)
    f_ = rimpicciolisci((ferro < 0).astype(float)) > 0.5
    q.tinta(f_, 'nero', 7.2)
    q.luce[f_] = 0
    rug = f_ & (nube(16, 3) > 0.56)
    q.tinta(rug, 'terra', 6.4)
    for x in (30, 64, 98):
        for y in (30, 64, 98):
            if (x, y) != (64, 64):
                t = tondo(x, y, 3.2)
                q.h += gonfia(t, 2.4, 1.8)
                q.tinta(t < 0, 'nero', 9.0)
    return q.finisci(1.0, 1.3, 1.5)


STRATI = [muro, muro_alto, zoccolo, fregio, maschera, teschi, ossario, bronzo,
          lacca, grata_carta, tesoro, ardesia, rune, lastre, lastre_rotte, bordo,
          emblema, terra_ossa, scacchi, assito, soffitto, trave, fusto, fusto_lacca,
          ferro, portone, acqua, sigillo, osso_liscio, oro_liscio, tela, bocca]


# ------------------------------------------------------------------ il fuoco: otto pose da 32 x 64
def fuoco(pose=8, w=32, h=64):
    im = np.zeros((h, w * pose, 4), np.uint8)
    y, x = np.mgrid[0:h, 0:w]
    riga = TAV[NOMI.index('fuoco')]
    for k in range(pose):
        g = np.random.default_rng(300 + k)
        f = k / pose * 2 * np.pi
        su = (h - 1 - y) / h                                    # 0 al piede, 1 in punta
        centro = w / 2 - 0.5 + np.sin(su * 5.5 - f) * 4.2 * su + np.sin(su * 11 - 2 * f + 1) * 2.0 * su
        larga = 9.5 * np.clip(su * 7 + 0.35, 0, 1) * np.clip(1 - su, 0, 1) ** 0.85 * (1 + 0.18 * np.sin(su * 16 - 3 * f))
        d = 1 - np.abs(x - centro) / np.maximum(larga, 0.01)
        d2 = np.zeros_like(d)
        for _ in range(3):                                      # lingue staccate che salgono
            cy, cx, r = g.uniform(0.62, 0.95), w / 2 + g.uniform(-5, 5), g.uniform(1.5, 3.2)
            d2 = np.maximum(d2, 1 - np.hypot((x - cx), (su - cy) * h * 0.5) / r)
        caldo = np.maximum(d * (1.12 - su * 0.72), d2 * 0.42)
        caldo = np.where(caldo > 0, caldo + g.uniform(-0.07, 0.07, d.shape), 0)      # solo dove c'è fuoco: sparso dappertutto faceva una nuvola quadrata di puntini
        i = np.clip(np.round(3 + caldo * 14), 0, 15).astype(int)
        im[:, k * w:(k + 1) * w, :3] = riga[i]
        im[:, k * w:(k + 1) * w, 3] = np.where(caldo > 0.05, 255, 0)
    return im


def uno(i):
    """ogni strato ha il suo seme: ritoccarne uno non cambia gli altri"""
    global rng
    rng = np.random.default_rng(1997 + i * 31)
    return STRATI[i]()


if __name__ == '__main__':
    from multiprocessing import Pool
    os.makedirs(FUORI, exist_ok=True)
    col = 8
    righe = (len(STRATI) + col - 1) // col
    tutto = np.zeros((righe * N, col * N, 4), np.uint8)
    with Pool(min(6, os.cpu_count() or 1)) as p:
        fatti = p.map(uno, range(len(STRATI)), chunksize=1)
    for i, im in enumerate(fatti):
        r, c = divmod(i, col)
        tutto[r * N:(r + 1) * N, c * N:(c + 1) * N] = im
    png(os.path.join(FUORI, 'mura.png'), tutto)
    png(os.path.join(FUORI, 'fuoco.png'), fuoco())
    png(os.path.join(FUORI, 'tavolozza.png'), TAV)
    # il cubo dei colori: per ognuno dei 32 x 32 x 32 toni, il più vicino dei 256 (una striscia da 32 quadri)
    v = np.arange(32) * 255 / 31
    b, gg, r = np.meshgrid(v, v, v, indexing='ij')
    q = np.stack([r, gg, b], -1).reshape(-1, 3)
    p = TAV.reshape(-1, 3).astype(float)
    pesi = np.array([0.55, 0.80, 0.42])
    vicino = np.concatenate([np.argmin((((s[:, None] - p[None]) * pesi) ** 2).sum(-1), 1) for s in np.array_split(q, 64)])
    cubo = p[vicino].astype(np.uint8).reshape(32, 32, 32, 3)          # b, g, r
    png(os.path.join(FUORI, 'cubo.png'), np.concatenate(list(cubo), 1))
    if len(sys.argv) > 1:                                              # una copia grande da guardare
        g3 = tutto[..., :3].repeat(2, 0).repeat(2, 1)
        png(sys.argv[1], g3)
    print('fatto', tutto.shape)
