# Le pelli delle cose scolpite (statue, tombe, ossa, spade, lanterne, rovine) nello stile antico: un riquadro da 256 pixel per materia, a 80 pixel il metro (più del doppio delle mura: sono cose che si
# guardano da vicino). Si scolpisce il rilievo (colpi di scalpello, buchi, scaglie, vene, fibra), lo si illumina dall'alto a sinistra, e ogni pixel si ferma su uno dei sedici toni.
#   OMP_NUM_THREADS=1 python3 tools/antico/scolpite.py [anteprima.png]        (numpy; un minuto)
# Scrive godot/texture/antico/scolpite.png. **Non sono colori**: R = il tono (0 nero, 0,4 la tinta della cosa, 1 lo spigolo al sole), G = dove c'è l'altra cosa (licheni sulla pietra, terra sull'osso, verderame, ruggine,
# legno nudo sotto la vernice), B = quanto sta in alto, A = un rumore largo e liscio per macchie e colature. I colori li mette antico_scolpita.gdshader con la tinta che ha ogni cosa.
import os, sys
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from roccia import Lastra

N = 256


def liscia(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def zona(q, x, y, r):
    """gli indici di un quadratino attorno a un punto, che gira ai bordi, e le distanze da lì"""
    n, s = q.L * q.s, q.s
    k = int(np.ceil(r * s)) + 1
    i, j = np.arange(int(x * s) - k, int(x * s) + k + 1), np.arange(int(y * s) - k, int(y * s) + k + 1)
    dx, dy = np.meshgrid((i + 0.5) / s - x, (j + 0.5) / s - y)
    return np.ix_(j % n, i % n), dx, dy


def scalpello(q, mazzi, passo, lunghi, fondo, piega, sparsi, quanto=0.75):
    """i denti dello scalpello: graffi paralleli a mazzi, ogni mazzo dato con la mano girata in un altro modo"""
    g, n = q.g, mazzi
    cx, cy, a, f = g.random(n) * q.L, g.random(n) * q.L, piega + (g.random(n) - 0.5) * sparsi, g.random(n)
    primo, secondo, chi = np.full(q.h.shape, 1e9, np.float32), np.full(q.h.shape, 1e9, np.float32), np.zeros(q.h.shape, int)
    for k in range(n):
        d = np.hypot(q.giro(q.x - cx[k]), q.giro(q.y - cy[k]) * 1.25)
        m = d < primo
        secondo = np.where(m, primo, np.minimum(secondo, d))
        chi, primo = np.where(m, k, chi), np.where(m, d, primo)
    dx, dy = q.giro(q.x - cx[chi]), q.giro(q.y - cy[chi])
    c, s = np.cos(a[chi]), np.sin(a[chi])
    storto = (q.fbm(5, 5, 3) - 0.5) * 2.2
    u, w = (dx * c + dy * s) / passo + f[chi] * 7 + storto * 0.5, (-dx * s + dy * c) / lunghi
    fila = np.floor(u).astype(int)
    tiro = ((fila * 7919 + chi * 104729) % 1013) / 1013.0
    w = w + tiro
    dente = np.clip(1 - np.abs(u % 1 - 0.5) * 2.5, 0, 1) ** 0.8          # il solco
    corsa = w % 1
    dente *= liscia(0.0, 0.10, corsa) * liscia(0.94, 0.60, corsa) * (((np.floor(w).astype(int) * 3571 + fila * 7919 + chi * 104729) % 997) / 997.0 < quanto)
    q.h -= fondo * dente * liscia(0.0, 5.0, secondo - primo)


def buchi(q, quanti, r0, r1, fondo, dove=None):
    """i buchi del gelo e della pioggia"""
    for _ in range(quanti):
        x, y, r = q.g.random() * q.L, q.g.random() * q.L, r0 + (r1 - r0) * q.g.random() ** 2.2
        if dove is not None and dove[int(y * q.s), int(x * q.s)] < q.g.random():
            continue
        z, dx, dy = zona(q, x, y, r * 1.6)
        a, k = q.g.random() * 3.14, 0.65 + 0.35 * q.g.random()
        d = np.hypot(dx * np.cos(a) + dy * np.sin(a), (-dx * np.sin(a) + dy * np.cos(a)) / k) / r
        q.h[z] -= fondo * min(r, 2.0) * liscia(1.15, 0.55, d)


def scaglie(q, quante, r0, r1, fondo):
    """pezzi che si sono staccati: il fondo è un piano inclinato, l'orlo è vivo"""
    for _ in range(quante):
        x, y, r = q.g.random() * q.L, q.g.random() * q.L, r0 + (r1 - r0) * q.g.random() ** 1.6
        z, dx, dy = zona(q, x, y, r * 1.5)
        an = np.arctan2(dy, dx)
        g = q.g.random(4)
        lato = r * (0.78 + 0.16 * np.cos(an * 2 + g[0] * 6.28) + 0.11 * np.cos(an * 3 + g[1] * 6.28) + 0.09 * np.cos(an * 5 + g[2] * 6.28))
        d = np.hypot(dx, dy)
        a = g[3] * 6.28
        q.h[z] -= fondo * (0.65 + 0.45 * (dx * np.cos(a) + dy * np.sin(a)) / r) * liscia(lato + 0.5, lato - 0.9, d)


def croste(q, quante, r0, r1, dove=None):
    """i licheni: tondi che si toccano, col bordo rialzato; torna dove sono"""
    c = np.zeros(q.h.shape, np.float32)
    for _ in range(quante):
        x, y, r = q.g.random() * q.L, q.g.random() * q.L, r0 + (r1 - r0) * q.g.random() ** 2
        if dove is not None and dove[int(y * q.s), int(x * q.s)] < q.g.random():
            continue
        z, dx, dy = zona(q, x, y, r * 1.4)
        an, g = np.arctan2(dy, dx), q.g.random(3) * 6.28
        lato = r * (0.82 + 0.10 * np.cos(an * 3 + g[0]) + 0.08 * np.cos(an * 5 + g[1]) + 0.07 * np.cos(an * 9 + g[2]))
        d = np.hypot(dx, dy)
        v = liscia(lato + 0.4, lato - 0.6, d)
        q.h[z] += 0.55 * v * (0.35 + 0.65 * liscia(lato * 0.45, lato * 0.9, d))
        c[z] = np.maximum(c[z], v * (0.55 + 0.45 * liscia(lato * 0.3, lato * 0.85, d)))
    return c


def toni(q, media, forza, rilievo=0.9, ombre=8, chiazze=1.6, grana=1.1):
    """dal rilievo ai toni (0-15)"""
    chiaro, su, fondo = q.luce(rilievo, ombre)
    c, f = q.riduci(chiaro), q.riduci(fondo)
    t = media + forza * (c - c.mean()) / c.std() - 2.8 * np.clip(f, 0, 1) + 1.1 * np.clip(-f - 0.10, 0, 1)
    t += (q.riduci(q.fbm(3, 3, 4)) - 0.5) * 2 * chiazze + (q.riduci(q.rum(N // 2, N // 2)) - 0.5) * grana + (q.riduci(q.rum(N, N)) - 0.5) * grana * 0.6
    return np.where(t > media + 3.5, media + 3.5 + (t - media - 3.5) * 0.55, t)


def chiudi(q, t, altra, largo=7.0):
    h = q.riduci(q.h - q.sfoca(q.h, largo))
    alto = np.clip(0.5 + 0.22 * (h - h.mean()) / (h.std() + 1e-6), 0, 1)
    macchie = q.riduci(q.fbm(3, 3, 5))
    macchie = np.clip(0.5 + 0.21 * (macchie - macchie.mean()) / macchie.std(), 0, 1)
    return np.dstack([np.clip(np.round(t), 0, 15) / 15, np.clip(np.round(altra * 8) / 8, 0, 1), alto, macchie])


# ------------------------------------------------------------------ le materie
def pietra():
    """pietra lavorata: si vede ancora la mano di chi l'ha squadrata, e dove il gelo se n'è presa un pezzo"""
    q = Lastra(N, 41, 2)
    q.h += (q.fbm(3, 3, 3) - 0.5) * 9
    scalpello(q, 70, 3.9, 17, 0.85, 0.95, 1.3, 0.50)
    q.pezzi(9, 8, 1.1, 1.5, 0.45, 0.0, 0.5)
    scaglie(q, 26, 4, 15, 2.4)
    buchi(q, 420, 0.6, 2.3, 1.5, liscia(0.35, 0.65, q.fbm(5, 5, 3)))
    q.crepe(5, 150, 3.4, 0.75, 0.55)
    li = croste(q, 190, 1.6, 7.5, liscia(0.50, 0.66, q.fbm(4, 4, 3)))
    t = toni(q, 6.0, 1.75)
    return chiudi(q, t, q.riduci(li))


def marmo():
    """pietra levigata che ha preso acqua per secoli: liscia a tratti, mangiata a chiazze, con le vene e le rughe della pioggia che scende"""
    q = Lastra(N, 53, 2)
    q.h += (q.fbm(3, 3, 3) - 0.5) * 8
    mangiata = liscia(0.44, 0.66, q.fbm(5, 4, 4))
    q.h -= mangiata * (0.7 + 1.1 * q.fbm(34, 30, 2))
    x = q.x + (q.fbm(5, 3, 3) - 0.5) * 26
    q.h -= 0.95 * (1 - np.abs(2 * q.rum(34, 2, x) - 1)) ** 4          # i rivoli
    buchi(q, 520, 0.5, 1.7, 1.25, mangiata)
    q.crepe(7, 170, 3.2, 0.6, 0.45)
    scaglie(q, 12, 4, 12, 1.7)
    li = croste(q, 90, 1.4, 5.5, mangiata)
    vena = (1 - np.abs(2 * q.fbm(3, 4, 4, q.x + q.y * 0.5 * 0 + (q.fbm(4, 4, 3) - 0.5) * 60) - 1)) ** 26
    t = toni(q, 6.6, 1.25, chiazze=1.9, grana=0.8) - 3.0 * q.riduci(vena)
    return chiudi(q, t, q.riduci(li))


def osso():
    """osso al sole e alla pioggia: spaccature lungo la fibra, pori, la terra che non va più via"""
    q = Lastra(N, 67, 2)
    q.h += (q.fbm(4, 2, 3) - 0.5) * 7
    x = q.x + (q.fbm(6, 2, 3) - 0.5) * 10
    q.h -= 0.9 * q.rum(70, 5, x)
    q.h -= 2.0 * (1 - np.abs(2 * q.rum(17, 2, x) - 1)) ** 9 * liscia(0.40, 0.62, q.fbm(4, 5, 2))
    q.crepe(16, 110, 3.2, 0.55, 0.96)
    buchi(q, 560, 0.45, 1.3, 1.3, liscia(0.45, 0.62, q.fbm(6, 4, 3)))
    terra = liscia(0.50, 0.70, q.fbm(5, 4, 4)) * (0.55 + 0.45 * q.fbm(40, 34, 2))
    t = toni(q, 7.0, 1.35, chiazze=1.4, grana=0.9)
    return chiudi(q, t - 1.0 * q.riduci(terra), q.riduci(terra))


def bronzo():
    """bronzo fuso e dimenticato: la pelle della fusione, graffi, e il verderame che nasce nei cavi e cola"""
    q = Lastra(N, 71, 2)
    q.h += (q.fbm(5, 5, 4) - 0.5) * 6
    q.h += 1.0 * q.fbm(30, 28, 2)
    for _ in range(30):          # graffi: a mazzetti, curvi, che si perdono
        x, y, a, l, c = q.g.random() * N, q.g.random() * N, q.g.random() * 3.14, 5 + 17 * q.g.random() ** 1.5, (q.g.random() - 0.5) * 0.05
        z, dx, dy = zona(q, x, y, l)
        u, w = dx * np.cos(a) + dy * np.sin(a), -dx * np.sin(a) + dy * np.cos(a)
        for k in range(1 + int(q.g.random() * 3)):
            q.h[z] -= (0.75 - 0.2 * k) * np.exp(-((w - c * u * u + k * 2.1) / 0.42) ** 2) * liscia(l, l * 0.2, np.abs(u + k * 3))
    buchi(q, 260, 0.5, 1.6, 1.3)
    cavo = q.sfoca(q.h, 6) - q.h
    nasce = q.fbm(5, 4, 4) + 0.06 * cavo
    verde = liscia(0.55, 0.66, nasce)
    for k in range(1, 30):          # cola in giù
        verde = np.maximum(verde, np.roll(liscia(0.60, 0.68, nasce), k * 2, 0) * (1 - k / 30) * (q.rum(60, 1) > 0.58))
    verde *= 0.45 + 0.75 * q.fbm(44, 44, 2)
    q.h += 0.5 * verde
    t = toni(q, 5.6, 1.7, chiazze=1.3)
    return chiudi(q, t, np.clip(q.riduci(verde), 0, 1))


def ferro():
    """ferro lasciato alla pioggia: lamine che si sollevano, crateri, e la ruggine dove l'acqua si ferma"""
    q = Lastra(N, 83, 2)
    q.h += (q.fbm(4, 4, 3) - 0.5) * 6
    q.pezzi(21, 19, 0.8, 1.1, 0.5, 0.0, 0.55)
    scaglie(q, 40, 3, 11, 1.5)
    buchi(q, 760, 0.5, 2.2, 1.4, liscia(0.36, 0.62, q.fbm(6, 6, 3)))
    r = q.fbm(6, 5, 4) + 0.05 * (q.sfoca(q.h, 5) - q.h)
    ruggine = liscia(0.47, 0.60, r) * (0.60 + 0.60 * q.fbm(50, 46, 2))
    t = toni(q, 5.4, 1.8, chiazze=1.3, grana=1.3)
    return chiudi(q, t, np.clip(q.riduci(ruggine), 0, 1))


def legno():
    """assi verniciate: la fibra, i nodi, le fenditure, e la vernice che se ne va a scaglie lunghe"""
    q = Lastra(N, 97, 2)
    x = q.x + (q.fbm(4, 2, 3) - 0.5) * 16
    for _ in range(7):          # i nodi: la fibra ci gira attorno
        cx, cy, r = q.g.random() * N, q.g.random() * N, 4 + 5 * q.g.random()
        dx, dy = q.giro(q.x - cx), q.giro(q.y - cy) * 0.55
        d = np.hypot(dx, dy)
        x = x + np.sign(dx) * r * np.exp(-(d / (r * 1.5)) ** 2) * 0.9
        q.h -= 1.4 * liscia(r * 0.5, r * 0.2, d)
    fibra = q.rum(52, 4, x) * 0.6 + q.rum(120, 9, x) * 0.4
    q.h += 2.3 * fibra
    q.h -= 2.8 * (1 - np.abs(2 * q.rum(13, 2, x) - 1)) ** 12
    nuda = liscia(0.48, 0.53, q.fbm(7, 3, 3, x) * 0.62 + fibra * 0.38)
    q.h -= 1.1 * nuda
    buchi(q, 90, 0.5, 1.1, 1.4)
    t = toni(q, 5.8, 1.6, chiazze=1.2, grana=0.9)
    return chiudi(q, t, q.riduci(nuda), 4.0)


def muschio():
    """cuscini di muschio, uno addosso all'altro, ognuno con la sua luce e la sua ombra"""
    q = Lastra(N, 101, 2)
    g, n = q.g, 190
    cx, cy, r = g.random(n) * N, g.random(n) * N, 6 + 13 * g.random(n) ** 1.7
    alto = np.zeros(q.h.shape, np.float32)
    for k in range(n):
        z, dx, dy = zona(q, cx[k], cy[k], r[k] * 1.1)
        an, f = np.arctan2(dy, dx), g.random(2) * 6.28
        d = np.hypot(dx, dy) / (r[k] * (0.9 + 0.1 * np.cos(an * 3 + f[0]) + 0.06 * np.cos(an * 7 + f[1])))
        alto[z] = np.maximum(alto[z], r[k] * 0.62 * np.sqrt(np.clip(1 - d * d, 0, 1)) + g.random() * 1.5 * (d < 1))
    q.h += alto + 1.6 * q.fbm(64, 60, 2) + 0.9 * q.rum(150, 150)
    t = toni(q, 5.4, 2.1, 0.8, 10, 1.4, 1.5)
    secco = liscia(0.52, 0.68, q.fbm(6, 6, 4))
    return chiudi(q, t, q.riduci(secco), 10.0)


def tela():
    """tela grossa, paglia, pelo: fili che passano sopra e sotto, lisa a tratti"""
    q = Lastra(N, 113, 2)
    p = 3.2
    k = int(round(N / p / 2)) * 2
    u, v = q.x / N * k + (q.fbm(6, 6, 2) - 0.5) * 1.4, q.y / N * k + (q.fbm(6, 6, 2) - 0.5) * 1.4
    sopra = (np.floor(u) + np.floor(v)).astype(int) % 2
    tu, tv = np.abs(u % 1 - 0.5) * 2, np.abs(v % 1 - 0.5) * 2
    q.h += np.where(sopra == 0, (1 - tu ** 2.4) * (1 - 0.5 * tv ** 2), (1 - tv ** 2.4) * (1 - 0.5 * tu ** 2)) * 1.5
    q.h += (q.fbm(5, 7, 4) - 0.5) * 12
    lisa = liscia(0.54, 0.70, q.fbm(8, 5, 4))
    buchi(q, 40, 0.8, 2.6, 2.0, lisa)
    t = toni(q, 5.9, 1.5, chiazze=1.8)
    return chiudi(q, t, q.riduci(lisa))


def scorza():
    """la scorza dei pini e degli aceri: placche lunghe una addosso all'altra, ognuna fatta di sfoglie, coi solchi neri che girano in mezzo; dove una sfoglia è caduta si vede il rosso"""
    q = Lastra(N, 131, 2)
    g, nx, ny = q.g, 26, 11
    x = q.x / N * nx + (q.fbm(5, 7, 3) - 0.5) * 2.6 + (q.fbm(26, 12, 2) - 0.5) * 0.7
    y = q.y / N * ny + (q.fbm(9, 5, 3) - 0.5) * 1.1
    jx, jy, peso = g.random((ny, nx)) * 0.9 + 0.05, g.random((ny, nx)) * 0.9 + 0.05, g.random((ny, nx)) * 0.35
    alto, ax, ay = g.random((ny, nx)), (g.random((ny, nx)) - 0.5) * 2, g.random((ny, nx)) - 0.25
    primo, secondo, vale = np.full(x.shape, 1e9), np.full(x.shape, 1e9), np.zeros(x.shape)
    i0, j0 = np.floor(x).astype(int), np.floor(y).astype(int)
    for dj in (-1, 0, 1):
        for di in (-1, 0, 1):
            i, j = i0 + di, j0 + dj
            im, jm = i % nx, j % ny
            dx, dy = x - i - jx[jm, im], y - j - jy[jm, im]
            d = np.maximum(np.abs(dx) * 0.92 + np.abs(dy) * 0.30, np.abs(dy) * 0.95 + np.abs(dx) * 0.22) - peso[jm, im]
            v = 2.4 * alto[jm, im] + 1.1 * (ax[jm, im] * dx + ay[jm, im] * dy)
            m = d < primo
            secondo, vale, primo = np.where(m, primo, np.minimum(secondo, d)), np.where(m, v, vale), np.where(m, d, primo)
    orlo = (secondo - primo) * N / nx          # quanto si è lontani dal solco, in pixel
    q.h += vale + 3.4 * liscia(0.2, 3.6, orlo + 1.6 * (q.fbm(60, 34, 2) - 0.5)) - 2.2 * liscia(1.3, 0.1, orlo)
    sfoglie = q.fbm(34, 9, 3, q.x + (q.fbm(6, 6, 2) - 0.5) * 10) * 5.0
    q.h += 1.1 * np.floor(sfoglie) + 0.9 * q.fbm(70, 26, 2)
    rossa = liscia(0.56, 0.66, q.fbm(13, 6, 3)) * liscia(1.4, 3.2, orlo)
    q.h -= 1.3 * rossa
    t = toni(q, 5.7, 1.9, 0.8, 9, 1.3, 1.2)
    return chiudi(q, t, q.riduci(rossa), 5.0)


def ciliegio():
    """la pelle dei ciliegi: fasce lisce che girano attorno al tronco, le labbra coricate, e qualche fascia che si è arricciata e ha lasciato vedere sotto"""
    q = Lastra(N, 137, 2)
    g = q.g
    y = q.y + (q.fbm(4, 5, 3) - 0.5) * 9
    q.h += 0.9 * q.rum(5, 74, None, y) + 0.5 * q.rum(7, 150, None, y) + (q.fbm(4, 4, 3) - 0.5) * 5
    for _ in range(330):          # le labbra
        cx, cy, l, a = g.random() * N, g.random() * N, 2.0 + 8.5 * g.random() ** 1.8, 0.7 + 0.7 * g.random()
        z, dx, dy = zona(q, cx, cy, l + 3)
        lungo = np.sqrt(np.clip(1 - (dx / l) ** 2, 0, 1))
        bordo = np.abs(dy) / (a * lungo + 1e-3)
        q.h[z] += lungo * (1.5 * np.exp(-((bordo - 1.5) / 0.55) ** 2) - 1.9 * (bordo < 0.9))
    fascia = y / N * 9 + 0.9 * (q.fbm(3, 2, 3) - 0.5)
    k = np.floor(fascia).astype(int) % 9
    via = liscia(0.58, 0.62, q.fbm(6, 3, 3) * 0.72 + 0.28 * g.random(9)[k])          # dove la fascia se n'è andata
    q.h -= 2.0 * via
    q.crepe(9, 46, 2.6, 0.6, 0.9)
    buchi(q, 120, 0.5, 1.3, 1.2)
    t = toni(q, 5.9, 1.5, 0.85, 8, 1.5, 0.8)
    return chiudi(q, t, q.riduci(via), 4.0)


QUALI = (pietra, marmo, osso, bronzo, ferro, legno, muschio, tela, scorza, ciliegio)          # (cambiando quante sono: slices/horizontal in scolpite.png.import)


def rampa(c, t):          # la stessa dello shader
    c, t = np.array(c)[None, None], t[..., None]
    k = np.where(t < 0.4, 0.10 + 0.90 * (np.clip(t, 0, 0.4) / 0.4) ** 1.35, 1 + 1.9 * (np.clip(t - 0.4, 0, 1) / 0.6) ** 1.2)
    o = c * k * (np.array([1.06, 0.96, 0.84]) + (1 - np.array([1.06, 0.96, 0.84])) * liscia(0.0, 0.45, t))
    return o + (o @ np.array([0.30, 0.59, 0.11])[:, None] * np.array([1.10, 1.0, 0.82]) - o) * 0.35 * liscia(0.5, 1.0, t)


if __name__ == '__main__':
    import dipingi as D
    strati = [f() for f in QUALI]
    a = np.concatenate([np.round(s * 255).astype(np.uint8) for s in strati], 1)
    D.png(os.path.join(QUI, '..', '..', 'godot', 'texture', 'antico', 'scolpite.png'), a)
    if len(sys.argv) > 1:
        tinte = [((0.075, 0.068, 0.056), (0.085, 0.080, 0.050)), ((0.095, 0.086, 0.070), (0.080, 0.076, 0.046)), ((0.150, 0.122, 0.080), (0.060, 0.040, 0.022)), ((0.060, 0.036, 0.014), (0.036, 0.060, 0.044)),
                 ((0.034, 0.032, 0.031), (0.085, 0.034, 0.012)), ((0.120, 0.016, 0.010), (0.075, 0.052, 0.033)), ((0.026, 0.031, 0.011), (0.052, 0.044, 0.016)), ((0.100, 0.072, 0.042), (0.060, 0.046, 0.030)),
                 ((0.046, 0.037, 0.029), (0.078, 0.039, 0.021)), ((0.050, 0.034, 0.028), (0.085, 0.056, 0.034))]
        im = []
        for s, (c1, c2) in zip(strati, tinte):
            o = rampa(c1, s[..., 0]) * (1 - s[..., 1:2]) + rampa(c2, s[..., 0]) * s[..., 1:2]
            im.append(np.round(np.clip(o * 2.4, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8).repeat(3, 0).repeat(3, 1)[:640, :640])
        D.png(sys.argv[1], np.concatenate([np.concatenate(im[:5], 1), np.concatenate(im[5:], 1)], 0))
    print('pelli fatte')
