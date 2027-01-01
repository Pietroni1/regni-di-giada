# Le otto materie del Borgo dell'Aurora (il paese sulla neve), nello stile antico: stessi attrezzi di villaggio.py, che le mette nella tavola (riga otto).
#   python3 tools/antico/villaggio.py [copia_grande.png]
# La neve e il ghiaccio non hanno una scala nella tavolozza (sono sedici, e servono tutte): prendono i toni del grigio e li passano a una rampa loro, sempre di sedici gradini.
# Le ultime tre sono ritagliate (dove l'alfa è zero non c'è niente): lo shader le riconosce perché stanno in fondo, `ritagli` in antico.gdshader.
import numpy as np
import villaggio as V  # noqa: E402
from villaggio import D, G, N, S, Quadro, caso, colature, conci, crepe, fino, giro, giu, gonfia, linea, nube, rumore, sassi, scatola, tondo, xx, yy  # noqa: E402

FREDDA = [(20, 24, 33), (47, 55, 69), (84, 94, 109), (124, 133, 145), (162, 167, 172), (206, 204, 196)]          # la neve: azzurra nelle ombre, mai bianca di carta (la stessa di quella a terra, terreno.py)
BRINA = [(26, 32, 42), (52, 64, 78), (82, 98, 112), (112, 128, 140), (140, 154, 162), (168, 178, 180)]           # la brina sul selciato: ghiaccio sporco, non vernice bianca
GELO = [(4, 10, 20), (12, 38, 62), (30, 86, 120), (86, 164, 190), (176, 230, 238), (246, 255, 255)]                # il ghiaccio, del colore del Lume


def _rampa(im, punti):
    """I toni di grigio di un quadretto passati su un'altra scala (sedici gradini anche lei)."""
    luce = im[..., :3].astype(float) @ np.array([0.30, 0.59, 0.11]); scala = np.round(np.clip(np.interp(luce, D.TAV[D.NOMI.index('grigio')] @ np.array([0.30, 0.59, 0.11]), np.arange(16)), 0, 15))
    p = np.array(punti, float); t = scala / 15 * (len(p) - 1); a = np.minimum(t.astype(int), len(p) - 2); c = np.round(p[a] + (p[a + 1] - p[a]) * (t - a)[..., None]).astype(np.uint8)
    im = im.copy(); im[..., :3] = c; return im


def neve():
    """La neve posata: gonfia, con le conche in ombra e la crosta che luccica qua e là."""
    q = Quadro('grigio', 11.6); q.h += fino(nube(64, 3)) * 5.0 + fino(nube(32, 3)) * 3.0; q.b += (nube(64, 2) - 0.5) * 2.0; im = q.finisci(0.9, 0.9, 0.7); return _rampa(im, FREDDA)


def paglione():
    """La paglia dei tetti di montagna: quattro strati al quadretto, grossi un metro, neri di fumo e di pioggia, pettinati verso il basso; il muschio dove tiene l'umido."""
    q = Quadro('terra', 5.0)
    for r in range(4):
        y0 = r * 32; dentro = (yy >= y0) & (yy < y0 + 32); q.h += np.where(dentro, 2.6 * np.clip((yy - y0) / 32, 0, 1) ** 1.4, 0); q.b[y0:y0 + 32] += caso(-0.6, 0.6); orlo = 27 + rumore(4)[:1, :] * 5; q.tinta(((np.arange(N)[:, None] - y0) > orlo) & (np.arange(N)[:, None] < y0 + 32) & (np.arange(N)[:, None] >= y0), 'nero', 2.4)
    fili = np.repeat(rumore(1)[:1, :], N, 0) * 0.42 + np.repeat(rumore(1)[::8, :], 8, 0)[:N] * 0.38 + rumore(2) * 0.20; q.b += (fili - 0.5) * 7.4; q.h += fino((fili - 0.5) * 1.1)
    q.tinta(nube(32, 4) > 0.55, 'nero', piu=2.0); q.tinta((nube(32, 4) > 0.67), 'muschio', piu=0.2); q.tinta((np.repeat(rumore(1)[::16, :], 16, 0)[:N] > 0.93), 'osso', piu=1.6); return q.finisci(1.1, 1.3, 1.6)


def ghiaccio():
    """Ghiaccio vecchio: spaccato dentro a grandi facce, ognuna col suo tono; le crepe tengono la luce."""
    q = Quadro('grigio', 6.6); d, chi, n = sassi(16, 0.95); toni = (D.rng.random(n) - 0.5) * 5.0; piccolo = chi[S // 2::S, S // 2::S]; q.b += toni[piccolo]; ang = (D.rng.random(n) * 2 * np.pi)[piccolo]; y, x = np.mgrid[0:N, 0:N]
    q.b += (np.cos(ang) * np.sin(x * 2 * np.pi / 64) + np.sin(ang) * np.sin(y * 2 * np.pi / 64)) * 1.4; q.h += gonfia(-(d - 0.6), 2.5, 0.8); crepa = giu(d < 0.75); vive = crepa & (nube(32, 3) > 0.44)
    d2, chi2, n2 = sassi(49, 1.0); fini = giu(d2 < 0.42) & (nube(32, 3) > 0.56); q.b += np.where(fini, 3.0, 0); q.tinta(crepa, None, piu=4.2); im = _rampa(q.finisci(0.9, 0.8, 1.2), GELO)
    im[vive, :3] = np.array(GELO[4], np.uint8); im[..., 3] = np.where(vive, 255, 0); return im


def granito():
    """I massi squadrati della grande lanterna: corsi da un metro, la brina che si ferma sul dorso di ogni corso."""
    q = Quadro('grigio', 5.6); conci(q, [32, 32, 32, 32], [2, 3, 2, 3], 1.8, 4.0, 1.3); crepe(q, 7, 40, 0.8); q.b += (rumore(1) - 0.5) * 2.6; colature(q, 12, lunghe=60); q.tinta(nube(32, 4) > 0.70, 'pietra', piu=-0.6); im = q.finisci(1.0, 1.5, 1.8)
    r = np.arange(N)[:, None] % 32; brina = (r > 1) & (r < 3.0 + rumore(4) * 9.0) & (nube(16, 3) > 0.40); sparsa = nube(8, 3) > 0.83; q2 = Quadro('grigio', 10.4); q2.b += (nube(16, 3) - 0.5) * 3; return np.where((brina | sparsa)[..., None], np.dstack([_rampa(q2.finisci(0.3, 1.2, 1.0), FREDDA)[..., :3], im[..., 3]]), im).astype(np.uint8)


def graticci():
    """La facciata sotto il tetto: due file di finestrelle di carta per quadretto, tra assi nere. Dietro c'è gente: non tutte sono accese uguali."""
    q = Quadro('nero', 7.0); vena = np.repeat(rumore(1)[:1, :], N, 0) * 0.6 + np.repeat(rumore(2)[:1, :], N, 0) * 0.4; q.b += (vena - 0.5) * 4.6; q.tinta(np.repeat(rumore(4)[:1, :], N, 0) > 0.58, 'terra', piu=-2.4)
    for x in np.arange(0, 128, 10.667): q.h -= gonfia(giro(np.abs(xx - x) - 0.5), 0.8, 1.2)
    for r in range(2):
        y0 = r * 64
        d = np.minimum(np.abs(yy - y0 - 3.5) - 4.0, np.abs((yy - y0 - 128)) - 0.0); q.h = np.where(d < 0, 2.6 + gonfia(d, 2, 1.2), q.h); q.tinta(giu(d < 0), 'terra', 4.4)
        for k in range(4):
            a = k * 32 + 4.0; vano = scatola(a, y0 + 15, a + 24, y0 + 49, 0); tel = np.abs(vano + 0.2) - 1.9; q.h = np.where(vano < 0, 0.0, q.h); carta = giu(vano < -0.4); forza = [0.95, 0.62, 0.80, 0.0][int(D.rng.integers(0, 4))]
            if forza > 0:
                q.tinta(carta, 'oro', 9.0); rr = np.hypot((np.arange(N)[None, :] + 0.5 - a - 12) / 16.0, (np.arange(N)[:, None] + 0.5 - y0 - 40) / 26.0); q.luce = np.where(carta, np.clip(forza * (1.02 - 0.55 * rr) + (nube(16, 3) - 0.5) * 0.35, 0.05, 0.9) * 0.62, q.luce)
            else: q.tinta(carta, 'osso', 3.4)
            reg = np.full((G, G), 9.0)
            for u in (a + 8, a + 16): reg = np.minimum(reg, np.abs(xx - u) - 0.9)
            for v in (y0 + 23.5, y0 + 32, y0 + 40.5): reg = np.minimum(reg, np.abs(yy - v) - 0.9)
            m = giu((reg < 0) & (vano < 0)); q.tinta(m, 'nero', 4.4); q.luce[m] = 0; q.h = np.where(tel < 0, 2.0 + gonfia(tel, 1.6, 1.0), q.h); t = giu(tel < 0); q.tinta(t, 'terra', 4.6); q.luce[t] = 0
    return q.finisci(1.05, 1.1, 1.5)


# ------------------------------------------------------------------ le ritagliate
def _ritaglia(im, pieno, sfondo):
    im = im.copy(); im[..., 3] = np.where(pieno, 255, 0); im[~pieno, :3] = sfondo; return im


def orlo():
    """Sopra (metà alta): il labbro di neve che sporge dalla gronda, coi ghiaccioli. Sotto: il bordo della coltre che è scivolata a metà del tetto, mangiato a morsi."""
    q = Quadro('grigio', 12.0); q.h += fino(nube(32, 3)) * 4.0; r = np.arange(N)[:, None].astype(float); morsi = rumore(16)[:1, :] * 0.55 + rumore(8)[:1, :] * 0.30 + rumore(4)[:1, :] * 0.15; giuA, giuB = 9 + morsi * 13, 64 + 14 + (np.roll(morsi, 37, 1)) * 46
    A = r < giuA; B = (r >= 64) & (r < giuB); q.b -= np.where(A, np.clip((r - giuA + 5) / 5, 0, 1) * 5.0, 0) + np.where(B, np.clip((r - giuB + 4) / 4, 0, 1) * 6.0, 0); im = _rampa(q.finisci(0.7, 0.8, 0.8), FREDDA); q = Quadro('grigio', 10.0); g = np.zeros((N, N), bool)
    for k in range(22):
        x, l = k * 128 / 22 + caso(-2, 2), caso(8, 40) * (0.55 + 0.45 * np.sin(k * 1.9) ** 2); y0 = float(np.interp(x % 128, np.arange(N), giuA[0])) - 2
        d = giro(np.where((yy > y0) & (yy < y0 + l), np.abs(xx - x) - 2.5 * np.clip(1 - (yy - y0) / l, 0, 1) ** 0.8 - 0.25, 9.0)); q.h = np.where(d < 0, gonfia(d, 1.6, 2.4), q.h); g |= giu(d < 0)
    g &= (r < 62) & ~A; gh = _rampa(q.finisci(1.2, 0.8, 0.8), GELO); im = np.where(g[..., None], gh, im); return _ritaglia(im, A | B | g, (150, 164, 184))


def pino():
    """Un palco di rami visto dall'alto, dal tronco (in cima) alle punte (in fondo): aghi neri, e la neve che si è fermata a chiazze lungo ogni ramo."""
    q = Quadro('muschio', 3.0); pieno = np.zeros((N, N), bool); bianco = np.zeros((N, N), bool); rami = []
    for k in range(9):
        a = -0.98 + 1.96 * k / 8 + caso(-0.05, 0.05); l = min(121, 57 / max(abs(np.sin(a)), 0.01)) * caso(0.88, 1.0); rami.append([(64 + np.sin(a) * l * t, 1 + np.cos(a * (1 - 0.22 * t)) * l * t) for t in np.linspace(0, 1, 11)])
    for p in rami:
        for j in range(1, 11):
            for s in (-1, 1):
                for u in (0.0, 0.34, 0.67):
                    a0, a1 = np.array(p[j - 1]), np.array(p[j]); c = a0 + (a1 - a0) * u; v = (a1 - a0) / (np.hypot(*(a1 - a0)) + 1e-9); f = v * 0.74 + np.array([-v[1], v[0]]) * s * 0.72; l = (17.0 - j * 0.95) * caso(0.72, 1.12); m = giu(linea([tuple(c), tuple(c + f * l)], 1.15) < 0); q.b[m] = 3.4 + caso(-1.6, 2.6); pieno |= m
    q.tinta(pieno & (nube(16, 3) > 0.62), 'nero', piu=1.2); im = q.finisci(0.4, 1.1, 1.4); w = Quadro('grigio', 11.2); w.h[:] = 0; dove = fino(nube(16, 3))
    for p in rami:
        t = np.clip(np.hypot(xx - 64, yy - 1) / 122, 0, 1); largo = 0.6 + 8.2 * np.sin(np.pi * np.clip(t * 0.94 + 0.05, 0, 1)) ** 0.8 * np.clip((dove - 0.33) * 2.3, 0, 1); d = np.where((t > 0.10) & (t < 0.96), linea(p, 0.0) - largo, 9.0); w.h = np.where(d < 0, np.maximum(w.h, gonfia(d, 3.4, 2.8)), w.h); bianco |= giu(d < -0.3)
    im = np.where(bianco[..., None], _rampa(w.finisci(1.25, 0.9, 0.9), FREDDA), im); pieno |= bianco; pieno[:, :1] = pieno[:, -1:] = False; pieno[-1:] = False; return _ritaglia(im, pieno, (24, 30, 22))


def orme():
    """Quattro cose che si posano su altre: l'orma di un Vegliardo (due metri per due, a sinistra in alto) e i passi di chi ci abita (sotto); la stella di brina attorno al Lume (a destra in alto) e l'unghiata sul legno (sotto)."""
    q = Quadro('grigio', 6.0); pieno = np.zeros((N, N), bool)
    pie = np.minimum.reduce([tondo(32, 44, 13.0, 1.0, 1.25), tondo(33, 30, 14.5, 1.08, 0.85)] + [tondo(18 + k * 7.6, 15 - 3.4 * np.sin(k / 3 * np.pi), 4.6 - 0.5 * abs(k - 1), 0.9, 1.25) for k in range(4)]); ung = np.minimum.reduce([linea([(18 + k * 7.6, 9 - 3.4 * np.sin(k / 3 * np.pi)), (17.4 + k * 8.1, 2.5 - 2.0 * np.sin(k / 3 * np.pi) + 2)], 1.1) for k in range(4)])
    dentro = np.minimum(pie, ung) + (fino(rumore(4)) - 0.5) * 1.4; dentro = np.where((xx < 64) & (yy < 64), dentro, 9.0); bordo = (np.abs(dentro - 1.0) < 1.0) & (fino(nube(8, 2)) > 0.36) & (yy < 63); q.h -= gonfia(dentro, 4.0, 4.4); q.b[giu(dentro < 0)] = 6.4; q.b[giu(bordo) & ~giu(dentro < 0)] = 10.6; pieno |= giu(dentro < 0) | giu(bordo)
    for k, (x, y) in enumerate(((18, 72), (30, 84), (18, 98), (30, 112))):
        d = np.minimum(tondo(x, y - 1.5, 2.7, 0.9, 1.6), tondo(x + 0.2, y + 5.2, 2.2, 0.9, 1.1)); q.h -= gonfia(d, 2.0, 2.0); q.b[giu(d < 0)] = 6.8; pieno |= giu(d < 0)
    im = _rampa(q.finisci(0.8, 0.7, 0.8), FREDDA); st = np.full((G, G), 9.0)
    for k in range(11):
        a = k / 11 * 2 * np.pi + caso(-0.18, 0.18); l = caso(20, 30); p = [(96 + np.cos(a + 0.10 * np.sin(t * 5 + k)) * l * t, 32 + np.sin(a + 0.10 * np.sin(t * 5 + k)) * l * t) for t in np.linspace(0.02, 1, 7)]; st = np.minimum(st, linea(p, 0.0) - 1.5 * (1 - np.hypot(xx - 96, yy - 32) / 34))
        for u in (2, 3, 4, 5): b = a + (0.75 if u % 2 else -0.75); c = p[u]; st = np.minimum(st, linea([c, (c[0] + np.cos(b) * (13 - u * 1.8), c[1] + np.sin(b) * (13 - u * 1.8))], 0.45))
    m = giu(st + (fino(rumore(2)) - 0.5) * 0.6 < 0) & (np.arange(N)[None, :] >= 65) & (np.arange(N)[:, None] < 63); s_ = Quadro('grigio', 9.6); s_.b += (nube(16, 3) - 0.5) * 9.0; im = np.where(m[..., None], _rampa(s_.finisci(0.2, 1.4, 1.4), BRINA), im); pieno |= m; u_ = np.full((G, G), 9.0)
    for k, (x, a, b) in enumerate(((78, 68, 121), (93, 66, 126), (109, 67, 123))):
        p = [(x + 7 - t * 14 + 2.5 * np.sin(t * 3.2 + k), a + t * (b - a)) for t in np.linspace(0, 1, 12)]; t = np.clip((yy - a) / (b - a), 0, 1); u_ = np.minimum(u_, linea(p, 0.0) - 4.6 * np.sin(np.pi * np.clip(t * 0.95 + 0.03, 0, 1)) ** 0.8 + (fino(rumore(4)) - 0.5) * 1.8)
    g = Quadro('nero', 2.2); nero, chiaro = giu(u_ < 0), giu((u_ >= 0) & (u_ < 1.3)); g.tinta(chiaro, 'terra', 9.0); im = np.where((nero | chiaro)[..., None], g.finisci(0.2, 1.0, 1.0), im); pieno |= nero | chiaro; return _ritaglia(im, pieno, (96, 110, 132))


STRATI = [neve, paglione, ghiaccio, granito, graticci, orlo, pino, orme]
