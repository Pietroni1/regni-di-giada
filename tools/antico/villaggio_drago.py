# Le otto materie dell'Approdo delle Nebbie (regno del Drago), nello stile antico: stessi attrezzi e stessa tavolozza di villaggio.py, che le mette nella tavola (riga sette).
#   python3 tools/antico/villaggio.py [copia_grande.png]
import numpy as np
import villaggio as V  # noqa: E402
from villaggio import D, G, N, NOMI, S, Quadro, caso, colature, crepe, fino, giro, giu, gonfia, linea, liscia, nube, rumore, scatola, specchia, spirale, tondo, xx, yy  # noqa: E402


def _vena(q, forza, ritta=False):
    """La vena del legno: corre lungo la tavola."""
    a, b = rumore(1), rumore(2); r = np.repeat(a[:, :1], N, 1) * 0.55 + np.repeat(b[:, ::16], 16, 1)[:, :N] * 0.45; q.b += ((r.T if ritta else r) - 0.5) * forza


def _dolce(p, n=7):
    """Una curva che passa per tutti i punti: a spezzate, con linee grosse, si vedono gli spigoli."""
    q = np.array([2 * np.array(p[0]) - np.array(p[1])] + [np.array(a, float) for a in p] + [2 * np.array(p[-1]) - np.array(p[-2])], float); esce = []
    for i in range(1, len(q) - 2):
        a, b, c, d = q[i - 1:i + 3]
        for t in np.linspace(0, 1, n, endpoint=False): esce.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return esce + [tuple(q[-2])]


def fasciame():
    """Otto corsi di scafo da mezzo metro, neri di pece dove la pece ha tenuto; caviglie di legno, stoppa che esce dai comenti. L'ultimo corso in basso è quello che stava sott'acqua: denti di cane e alghe
    (`_scafo` in villaggio_drago.gd sceglie il corso di ogni tavola; su un muro qualsiasi finisce a terra)."""
    q = Quadro('terra', 7.0); pece = np.repeat(rumore(4)[::4], 4, 0) * 0.40 + np.repeat(rumore(2)[:, ::16], 16, 1)[:, :N] * 0.34 + nube(64, 3) * 0.26
    for k in range(8):
        y0 = k * 16; q.h += gonfia(scatola(-9, y0 + 0.5, 137, y0 + 15.5, 0), 3.4, 1.9); q.b[y0:y0 + 16] += caso(-1.0, 1.0); pece[y0:y0 + 16] += caso(-0.10, 0.16); x = caso(0, 60)
        for j in range(2):
            a = (x + j * caso(54, 74)) % 128; q.b[y0:y0 + 16, int(a):] += caso(-1.4, 1.4); pece[y0:y0 + 16, int(a):] += caso(-0.12, 0.12); q.h -= gonfia(giro(np.maximum(np.abs(xx - a) - 0.6, np.abs(yy - y0 - 8) - 7.4)), 0.7, 1.7)
            for s in (-3.4, 3.4):
                for u in (4.6, 11.4): t = giro(tondo(a + s, y0 + u, 1.1)); q.h += gonfia(t, 1.0, 1.0); q.tinta(giu(t < 0), 'nero', 5.0)
    _vena(q, 4.4); q.tinta(pece > 0.50, 'nero', piu=2.6); q.tinta((pece > 0.44) & (pece <= 0.50), None, piu=-1.5)
    for x in (21, 53, 85, 117):
        for k in range(8):
            for u in (5.0, 11.2): t = tondo(x + caso(-1.2, 1.2), k * 16 + u, 1.35); q.h += gonfia(t, 1.3, 0.9); q.tinta(giu(t < 0), 'terra', 9.4 + caso(-1, 1))
    com = np.abs((yy + 8) % 16 - 8) < 0.9; q.tinta(giu(com), 'nero', 2.0); esce = giu(np.abs((yy + 8) % 16 - 8) < 1.2) & (np.repeat(rumore(4)[::16], 16, 0) > 0.60); q.tinta(esce, 'osso', 6.2)
    crepe(q, 6, 26); colature(q, 14, 'grigio', 1.6, lunghe=60); alga = (np.arange(N)[:, None] > 104 - nube(16, 3) * 22) & (nube(16, 3) > 0.46); q.tinta(alga, 'muschio', piu=-1.4)
    for _ in range(80):
        x, y, r = caso(0, 128), 112.5 + 15 * caso(0, 1) ** 0.8, caso(1.2, 2.5)
        t = giro(tondo(x, min(y, 126.4 - r * 0.6), r)); q.h = np.where(t < 0, gonfia(t, 1.4, 2.6), q.h); q.tinta(giu(t < 0), 'osso', 8.6 + caso(-1.2, 1.2)); q.tinta(giu(giro(tondo(x, min(y, 126.4 - r * 0.6), r * 0.36)) < 0), 'nero', 2.0)
    return q.finisci(1.1, 1.3, 1.6)


def vela():
    """Una vela a stecche che ha visto troppi inverni: teli cuciti ritti, una stecca al metro, rattoppi di quello che c'era."""
    q = Quadro('osso', 8.2); v = np.arange(N)[:, None] % 32; q.b += np.sin((v + 2) / 32 * np.pi) * 2.0 - 1.1; q.b += (nube(64, 3) - 0.5) * 4.2 + (rumore(2) - 0.5) * 1.4
    for x in (0, 42.7, 85.3): d = giro(np.abs(xx - x) - 0.7); q.tinta(giu(d < 0), 'terra', 6.4); q.h += gonfia(giro(np.abs(xx - x) - 1.8), 1.2, 0.5)
    q.tinta(nube(32, 4) > 0.60, 'terra', piu=0.8)
    for x, y, w, h, m, b in ((10, 38, 22, 20, 'terra', 7.4), (60, 72, 30, 18, 'grigio', 7.0), (96, 8, 20, 18, 'giada', 5.0), (30, 102, 18, 20, 'nero', 7.6), (94, 104, 26, 16, 'osso', 10.4)):
        d = scatola(x, y, x + w, y + h, 1); q.tinta(giu(d < 0), m, b); q.h += gonfia(d, 1.4, 0.8); punti = (np.abs(d + 1.5) < 0.7) & (((xx + yy) % 5) < 2.4); q.tinta(giu(punti), 'osso', 10.6)
    colature(q, 22, 'terra', -1.8, lunghe=110)
    for y in (0, 32, 64, 96):
        d = np.abs((yy - y + 64) % 128 - 64) - 1.9; q.h = np.where(d < 0, 2.0 + gonfia(d, 1.8, 1.4), q.h); q.tinta(giu(d < 0), 'terra', 5.0)
        for x in (10.6, 32, 53.3, 74.6, 96, 117.3): t = np.maximum(np.abs(xx - x) - 1.1, np.abs((yy - y + 64) % 128 - 64) - 3.0); q.h += gonfia(t, 1.0, 0.9); q.tinta(giu(t < 0), 'osso', 10.2)
    return q.finisci(0.9, 1.3, 2.2)


def rete():
    """Una rete da pesca, coi nodi e qualche alga rimasta. È ritagliata (l'alfa è zero dove non c'è niente), come `foglie`: i fili sono grossi due pixel perché non spariscano da lontano."""
    q = Quadro('osso', 6.4); a, b = np.abs((xx + yy) % 16 - 8), np.abs((xx - yy) % 16 - 8); d = np.minimum(8 - a, 8 - b) * 0.7071 - 1.05; k = np.hypot((xx + 0.0) % 16 - 8 + 8 * (((yy // 8) % 2) == 0), 0) * 0 + 9.0
    for i in range(8):
        for j in range(8):
            for o in (0, 8): k = np.minimum(k, giro(np.hypot(xx - i * 16 - o, (yy - j * 16 - o + 64) % 128 - 64) - 2.0))
    m = giu(np.minimum(d, k) < 0); q.h = np.where(fino(m) > 0.5, gonfia(np.minimum(d, k), 1.4, 1.6), q.h); q.b += (nube(16, 3) - 0.5) * 4.0; q.tinta(nube(32, 3) > 0.58, 'terra', piu=1.2)
    for _ in range(7):
        x, y = caso(0, 128), caso(0, 90); p = [(x + 3 * np.sin(t * 5 + x), y + t * caso(14, 30)) for t in np.linspace(0, 1, 7)]; g = giu(giro(linea(p, caso(0.9, 1.7))) < 0); q.tinta(g, 'muschio', 6.6); m |= g
    im = q.finisci(0.8, 1.0, 1.2); im[..., 3] = np.where(m, 255, 0); im[~m, :3] = (58, 46, 30); return im


def drago():
    """Il muso del Drago sulle chiavi delle porte e in fondo ai colmi, sbalzato nel rame e lasciato al mare: corna che tornano indietro, baffi a ricciolo, due occhi di sale acceso."""
    q = Quadro('bronzo', 5.4); q.h += gonfia(scatola(2, 2, 126, 126, 3), 5, 1.3) - gonfia(scatola(9, 9, 119, 119, 4), 3, 1.5); f = np.zeros((G, G))
    def su(d, bordo, alto):
        nonlocal f
        f = np.maximum(f, gonfia(d, bordo, alto))
    for cx, cy, r, g in ((22, 60, 9.5, 0.2), (19, 80, 7.5, 0.9), (30, 40, 8.0, -0.4)): su(spirale(cx, cy, 1.0, r, 1.35, -1, g * 3, 2.3), 2.6, 2.2)                                      # la criniera: riccioli d'onda
    su(tondo(64, 62, 33, 1.0, 1.0), 20, 2.2); su(linea([(53, 38), (45, 27), (33, 21), (24, 13)], 3.6), 3.6, 3.0); su(linea([(41, 24), (43, 13)], 2.4), 2.4, 2.4)                         # il cranio; le corna col loro ramo
    su(linea([(27, 48), (39, 47), (51, 55), (60, 67)], 5.0), 4.6, 3.6); su(linea([(29, 47), (21, 36), (24, 27)], 2.4), 2.4, 2.8)                                                        # le arcate, e il sopracciglio che si alza
    f = f - gonfia(tondo(45, 62, 8.0, 1.25, 0.75), 3, 1.9); f = f + gonfia(tondo(46, 62.5, 5.4, 1.15, 0.8), 4, 2.0)
    su(linea([(64, 42), (64, 82)], 7.4), 6.4, 3.4); su(tondo(64, 86, 15.5, 1.15, 0.62), 7, 4.4); su(tondo(52, 85, 6.6, 1.0, 0.9), 5, 5.2); f = f - gonfia(tondo(52, 87.5, 3.0, 1.1, 0.8), 2, 3.4)   # il ponte, il naso largo, le froge
    for s in (0, 6, 12): f = f - gonfia(linea([(64, 52 + s), (55, 49 + s)], 0.9), 1.2, 0.8)
    bocca = np.maximum(scatola(36, 95, 92, 114, 7), -9.0); f = f * (1 - liscia(1, -1, bocca)) + 0.2 * liscia(1, -1, bocca)
    for x, l, w in ((41.5, 17, 3.6), (50.0, 9, 3.0), (57.0, 7, 2.6), (63.0, 7, 2.4)): d = np.where((yy > 94) & (yy < 95 + l), np.abs(xx - x) - w * np.clip(1 - (yy - 95) / l, 0, 1), 9); f = np.maximum(f, gonfia(d, 2, 2.8))
    d = np.where((yy > 101) & (yy < 115), np.abs(xx - 47) - 3.2 * np.clip((yy - 100) / 14, 0, 1), 9); f = np.maximum(f, gonfia(d, 2, 2.4)); su(linea([(64, 116), (52, 115.5), (40, 110)], 2.6), 2.6, 2.6)
    su(linea(_dolce([(50, 90), (38, 95), (27, 94), (19, 88), (13, 92), (13, 101), (20, 105), (25, 100), (21, 97)]), 2.0), 2.0, 3.4)
    f = specchia(f); pieno = giu(f > 0.35); q.h += f; q.tinta(pieno, 'bronzo', 8.0); q.tinta(pieno & (nube(16, 4) > 0.54), 'giada', piu=-1.6); q.tinta(~pieno & (nube(32, 3) > 0.5), 'giada', piu=-1.2)
    q.tinta(giu((specchia(bocca) < -0.5) & (f < 0.6)), 'nero', 1.2); occhio = specchia(tondo(46, 62.5, 3.5, 1.25, 0.9)); pup = specchia(tondo(46.6, 62.5, 1.0, 0.7, 2.4)); o = giu(occhio < 0) & ~giu(pup < 0); q.tinta(giu(occhio < 0), 'giada'); q.luce[o] = 0.72; q.tinta(giu(pup < 0), 'nero', 1.0)
    crepe(q, 3); colature(q, 9, 'giada', 1.4, da=40, lunghe=70); return q.finisci(1.05, 1.2, 1.4)


def scaglie():
    """Scaglie di rame a file, una sull'altra: verdi dove l'acqua ci corre, ancora rosse dove si toccano con le mani."""
    q = Quadro('bronzo', 7.0); w, h = 16.0, 12.8
    for r in range(11, -2, -1):
        y0 = r * h
        for k in range(8):
            cx = k * w + (w / 2 if r % 2 else 0) + w / 2; d = np.minimum.reduce([np.maximum(np.maximum(np.abs(xx - cx - ox) - 7.7, np.hypot((xx - cx - ox) * 0.96, np.maximum(yy - y0 - 7.0, 0) * 0.92) - 8.0), y0 - 1.0 - yy) for ox in (-128, 0, 128)])
            m = d < 0; q.h = np.where(m, 0.6 + 2.0 * np.clip((yy - y0) / 15.0, 0, 1) + gonfia(d, 2.6, 1.3), q.h); g = giu(m)
            if not g.any(): continue
            q.tinta(g, ('bronzo', 'bronzo', 'giada', 'bronzo', 'terra')[int(D.rng.integers(0, 5))], 6.8 + caso(-1.3, 1.3)); q.tinta(giu((d < 0) & (d > -1.0) & (yy > y0 + 3)), 'nero', 3.0); q.tinta(giu(np.abs(np.maximum(np.abs(xx - cx) - 0.4, np.abs(yy - y0 - 8) - 4.6)) < 0.35), None, piu=1.2)
    q.tinta(nube(32, 4) > 0.60, 'giada', piu=-0.8); colature(q, 14, lunghe=70); return q.finisci(1.0, 1.2, 1.6)


def bandiere():
    """Due stendardi del Drago di Giada, da due metri per quattro: l'onda bianca sulla giada, e la spira di giada sul nero."""
    q = Quadro('giada', 5.6); q.tinta(giu(xx >= 64), 'nero', 7.0); V._stoffa(q, 0, 64, 'osso', 8.4); V._stoffa(q, 64, 128, 'giada', 6.6); ruv = (fino(rumore(4)) - 0.5) * 1.7
    # l'onda: un muro d'acqua che si alza da destra e ricade a sinistra, con le dita di schiuma; dentro il ricciolo resta la giada; sotto, tre file di mare
    corpo = np.full((G, G), 9.0); fuori = _dolce([(60, 98), (59, 74), (54, 52), (44, 36), (30, 29), (17, 34), (10, 46), (10, 58)]); dentro = _dolce([(6, 98), (20, 92), (32, 82), (37, 68), (35, 55), (27, 48), (19, 50), (16, 58)]); giro_ = fuori + dentro[::-1]
    px, py = np.array([a for a, _ in giro_]), np.array([b for _, b in giro_]); pieno = np.zeros((G, G), bool)
    for i in range(len(px)):
        x0, y0, x1, y1 = px[i - 1], py[i - 1], px[i], py[i]
        if y0 != y1: pieno ^= ((y0 > yy) != (y1 > yy)) & (xx < (x1 - x0) * (yy - y0) / (y1 - y0) + x0)
    corpo = np.where(pieno, -1.5, linea(giro_ + giro_[:1], 0.9))
    for x, y, a, b in ((11, 58, 8, 66), (15, 58, 14, 68), (8, 50, 3, 55), (12, 40, 5, 41), (18, 33, 12, 28), (21, 55, 21, 63)): corpo = np.minimum(corpo, linea([(x, y), (a, b)], 1.9))
    q.tinta(giu((corpo + ruv * 0.7 < 0) & (xx < 61)), 'osso', 10.6)
    for f in ([(56, 96), (54, 74), (48, 54), (38, 42), (27, 38)], [(50, 96), (48, 80), (45, 64), (40, 53)], [(42, 95), (42, 84)]): q.tinta(giu((linea(_dolce(f), 1.0) + ruv * 0.4 < 0) & (xx < 61)), 'giada', 5.0)
    for j, y in enumerate((104, 112, 120)): q.tinta(giu((linea(_dolce([(6 + i * 6.6, y + 2.4 * np.sin(i * 1.57 + j * 1.6)) for i in range(9)]), 1.7) + ruv * 0.6 < 0) & (xx < 61)), 'osso', 10.0 - j)
    # la spira: il drago visto da chi lo sogna, tre giri e una coda che si apre
    a = np.linspace(0, 1, 60); p = [(96 + np.cos(0.4 + t * 14.4) * (2.5 + 21.5 * t), 50 + np.sin(0.4 + t * 14.4) * (2.5 + 21.5 * t)) for t in a]; spira = np.full((G, G), 9.0)
    for i in range(len(p) - 1): spira = np.minimum(spira, linea(p[i:i + 2], 1.4 + 2.6 * a[i]))
    c = _dolce([p[-1], (118, 74), (108, 86), (94, 92), (84, 100), (86, 112), (96, 114), (100, 107), (95, 104)]); g = np.linspace(4.0, 1.2, len(c) - 1)
    for i in range(len(c) - 1): spira = np.minimum(spira, linea(c[i:i + 2], g[i]))
    for t in (0.80, 0.86, 0.92, 0.98): b = 0.4 + t * 14.4; r = 2.5 + 21.5 * t; spira = np.minimum(spira, linea([(96 + np.cos(b) * (r + 2), 50 + np.sin(b) * (r + 2)), (96 + np.cos(b - 0.20) * (r + 7.5), 50 + np.sin(b - 0.20) * (r + 7.5))], 1.4))
    q.tinta(giu((spira + ruv * 0.8 < 0) & (xx > 66) & (xx < 126)), 'giada', 9.4); q.b += (rumore(2) - 0.5) * 1.8; colature(q, 18, da=50, lunghe=74); q.tinta(nube(16, 3) > 0.70, 'terra', piu=-1.0); return q.finisci(0.5, 1.2, 2.4)


def pontile():
    """Tavole larghe e grigie, distanziate: sotto si sente l'acqua anche dove non c'è più."""
    q = Quadro('grigio', 6.0); w = 128 / 6
    for k in range(6):
        y0 = k * w; q.h += gonfia(scatola(-9, y0 + 1.1, 137, y0 + w - 1.1, 0), 2.2, 1.8); y = slice(int(round(y0)), int(round(y0 + w))); q.b[y] += caso(-1.2, 1.2); q.m[y] = NOMI.index(('grigio', 'terra', 'grigio')[int(D.rng.integers(0, 3))]); a = caso(10, 118)
        q.b[y, int(a):] += caso(-1.2, 1.2); q.h -= gonfia(np.maximum(np.abs(xx - a) - 0.8, np.abs(yy - y0 - w / 2) - w / 2 + 1), 0.8, 2.0)
        for x in (a - 3.2, a + 3.2, (a + 60) % 128):
            for u in (5.4, w - 5.4): t = tondo(x, y0 + u, 1.2); q.h -= gonfia(t, 1.0, 1.0); q.tinta(giu(t < 0), 'nero', 3.4)
    _vena(q, 5.0); q.tinta(nube(32, 4) > 0.60, 'nero', piu=1.6); dist = np.abs((yy + w / 2) % w - w / 2); q.tinta(giu(dist < 1.2), 'nero', 1.4); q.tinta(giu(dist < 3.4) & (nube(16, 3) > 0.56), 'muschio', 5.0); q.tinta(nube(16, 4) > 0.70, 'muschio', piu=-1.0); crepe(q, 7, 30); return q.finisci(1.05, 1.4, 1.8)


def onde():
    """Mezza tavola (due metri) è il fregio che gira: onde di giada incastrate nella pietra. L'altra metà sono quattro vetri da un metro, tutti accesi: quello verde e quello ambra delle lanterne di bordo, e i due oblò
    (`VETRO` in villaggio_drago.gd)."""
    q = Quadro('grigio', 5.6); fregio = yy < 64; q.h += (gonfia(scatola(-9, 1, 137, 9, 0), 3, 1.7) + gonfia(scatola(-9, 55, 137, 63, 0), 3, 1.7)) * fregio; fondo = giu((yy > 10) & (yy < 54)); q.tinta(fondo, 'nero', 5.4); onda = np.full((G, G), 9.0)
    for k in range(-1, 5):
        x = k * 32; t = np.linspace(0, 1, 26); ricciolo = [(x + 16 + np.cos(1.0 + u * 8.2) * (1.4 + 10.6 * u), 28 + np.sin(1.0 + u * 8.2) * (1.4 + 10.6 * u)) for u in t]        # il ricciolo si apre e scende nella conca dell'onda dopo
        onda = np.minimum(onda, linea(ricciolo + _dolce([ricciolo[-1], (x + 6, 42), (x + 14, 47.5), (x + 25, 46), (x + 32, 39), (x + 35, 30)]), 2.4)); onda = np.minimum(onda, linea([(x, 52.2), (x + 32, 52.2)], 1.1))
    onda = np.where(fregio, onda, 9.0); q.h += gonfia(onda, 2.2, 2.4); q.tinta(giu(onda < 0), 'giada', 6.6); q.tinta(giu(onda < 0) & (nube(16, 3) > 0.60), 'bronzo', 6.8); crepe(q, 5); fuori = giu(yy >= 64); q.h[yy >= 64] = 0
    for k, m in enumerate(('giada', 'oro', 'oro', 'giada')):
        x0, cx, cy = k * 32, k * 32 + 16, 80; cella = (np.arange(N)[None, :] >= x0) & (np.arange(N)[None, :] < x0 + 32) & (np.arange(N)[:, None] >= 64) & (np.arange(N)[:, None] < 96)
        r = np.hypot(np.arange(N)[None, :] - cx + 0.5, np.arange(N)[:, None] - cy + 0.5) / 16; q.tinta(cella, m, 9.0); chiaro = np.clip(0.92 - 0.55 * r + (nube(16, 3) - 0.5) * 0.4, 0.12, 0.98)
        if k < 2:                                                                  # il vetro di una lanterna: la colonna di luce in mezzo
            chiaro = np.clip(0.95 - 1.0 * (np.abs(np.arange(N)[None, :] - cx + 0.5) / 16) ** 1.4 + (nube(16, 3) - 0.5) * 0.30, 0.18, 0.98) * np.ones((N, 1)); q.luce = np.where(cella, chiaro, q.luce)
        else:                                                                      # l'oblò: ghiera di rame coi bulloni, la croce di ferro
            t = tondo(cx, cy, 15.6); vetro = tondo(cx, cy, 10.8); q.luce = np.where(cella & giu(vetro < 0), chiaro * 0.86, q.luce); ghiera = np.maximum(t, -vetro); q.h += gonfia(ghiera, 2.2, 2.0); q.tinta(giu(ghiera < 0), 'bronzo', 7.0)
            croce = np.maximum(np.minimum(np.abs(xx - cx), np.abs(yy - cy)) - 0.8, vetro); q.tinta(giu(croce < 0), 'nero', 4.0); q.luce[giu(croce < 0)] = 0
            for j in range(8): b = tondo(cx + 13.2 * np.cos(j * np.pi / 4 + 0.39), cy + 13.2 * np.sin(j * np.pi / 4 + 0.39), 1.4); q.h += gonfia(b, 1.2, 1.4); q.tinta(giu(b < 0), 'bronzo', 10.0)
            q.tinta(cella & giu(t > 0), 'nero', 3.0)
    q.tinta(giu(yy >= 96), 'bronzo', 6.4); q.h += np.where(yy >= 96, gonfia(np.minimum(scatola(-9, 97, 137, 111, 0), scatola(-9, 113, 137, 127, 0)), 3, 1.8), 0)      # avanza una fascia di rame a due tori: gli orli delle lanterne
    q.tinta(giu(yy >= 96) & (nube(16, 4) > 0.55), 'giada', piu=-1.0); return q.finisci(1.05, 1.2, 1.4)


STRATI = [fasciame, vela, rete, drago, scaglie, bandiere, pontile, onde]
