"""Il Generale Senza Volto (Altopiano). Chi fece l'esercito d'argilla diede a ogni soldato una faccia diversa; arrivato a lui non ne aveva più, e gli lasciò la pezza bianca.
Da allora se le prende: stacca il volto a uno dei suoi, lo porta finché si crepa, ne cerca un altro. Cinque li ha già in cima agli stendardi, due li porta sulle spalle (uno ride e
uno piange); il sesto stendardo ha solo la cornice vuota. Ai suoi ha preso anche il colore: i soldati sono scoloriti, lui è dipinto di fresco, e al fianco ha i pennelli.

Gli stendardi che oscillano e le loro bandiere li mette `Capi._generale`. Materiali: 0 argilla nuda, 1 stoffa dipinta, 2 lamelle laccate, 3 cuoio e ferro, 4 oro, 5 porcellana,
6 lo specchio sul petto, 7 crine. Sulle armi e sugli stendardi: 0 argilla delle facce, 1 corde, 2 acciaio, 3 legno laccato e ferro, 4 oro."""
from cavi_forme import *
from cavi_argilla import _lungo_stinco, _capo
from cavi_bronzo import _asta

ZC = -0.024


# ------------------------------------------------------------------ le facce: alte 1 dal mento alla fronte, guardano verso +z
def _zeta(x, y):
    """Quanto sporge il volto in ogni punto, visto di fronte."""
    return -0.10 + 0.36 * np.sqrt(np.maximum(1 - (x / 0.365) ** 2 - ((y - 0.02) / 0.52) ** 2, 0))


def _linea(u, v, punti, raggi):
    """Una pennellata sul piano: distanza da una spezzata che si assottiglia."""
    d = None
    for (a, b), (ra, rb) in zip(zip(punti[:-1], punti[1:]), zip(raggi[:-1], raggi[1:])):
        ex, ey = b[0] - a[0], b[1] - a[1]; t = np.clip(((u - a[0]) * ex + (v - a[1]) * ey) / (ex * ex + ey * ey), 0, 1)
        e = np.hypot(u - a[0] - t * ex, v - a[1] - t * ey) - ra - (rb - ra) * t; d = e if d is None else np.minimum(d, e)
    return d


def _mandorla(u, v, largo, alto):
    r = (largo * largo + alto * alto) / (2 * alto); return np.maximum(np.hypot(u, v + r - alto), np.hypot(u, v - r + alto)) - r


# umore: (gli occhi, le sopracciglia, la bocca). Le sopracciglia: tre punti dal naso alla tempia.
UMORI = {'urlo': ('tondi', ((0.050, 0.215), (0.160, 0.270), (0.285, 0.200)), 'grido'), 'pianto': ('giu', ((0.045, 0.260), (0.150, 0.215), (0.285, 0.115)), 'arco'),
         'riso': ('su', ((0.055, 0.215), (0.160, 0.265), (0.285, 0.190)), 'mezzaluna'), 'sonno': ('chiusi', ((0.050, 0.200), (0.160, 0.225), (0.280, 0.165)), 'socchiusa'),
         'ira': ('storti', ((0.040, 0.130), (0.150, 0.210), (0.290, 0.270)), 'denti')}


def _faccia(w, umore):
    """(il pieno, i buchi): un guscio di volto chiuso dietro da una lastra, con dentro il fuoco che si vede da occhi e bocca. Tutto in altezze di faccia."""
    occhi, ciglia, bocca = UMORI[umore]; x, y, z = w.T; ax = np.abs(x); q = specchia(w); zf = _zeta(x, y); su = (z - zf) * 0.80
    base = ellissoide(w, (0, 0.02, -0.10), (0.365, 0.52, 0.36)); d = np.maximum(base, -0.175 - z)
    # le sopracciglia, il naso, gli zigomi, il mento, le orecchie
    d = fondi(d, np.hypot(np.maximum(_linea(ax, y, ciglia, (0.030, 0.036, 0.018)), 0), su - 0.020) - 0.030, 0.018)
    d = fondi(d, catena(w, *curva([(0, 0.150, 0.250), (0, 0.030, 0.300), (0, -0.062, 0.345)], [0.036, 0.042, 0.058])), 0.022); d = fondi(d, ellissoide(q, (0.056, -0.078, 0.272), (0.042, 0.036, 0.052)), 0.012)
    gonfie = 0.030 if umore == 'riso' else 0.0; d = fondi(d, ellissoide(q, (0.205, -0.045 + gonfie, 0.130), (0.105, 0.085 + gonfie, 0.100)), 0.045); d = fondi(d, ellissoide(w, (0, -0.425, 0.125), (0.125, 0.085, 0.110)), 0.040)
    d = fondi(d, ellissoide(q, (0.362, 0.015, -0.085), (0.042, 0.105, 0.062)), 0.012)
    # gli occhi
    u, v = ax - 0.150, y - 0.070
    if occhi == 'tondi':
        o = _mandorla(u, v, 0.098, 0.064)
    elif occhi == 'storti':
        c, s_ = np.cos(0.34), np.sin(0.34); o = _mandorla(u * c + v * s_, v * c - u * s_, 0.100, 0.038)
    elif occhi == 'su':
        o = _linea(ax, y, ((0.072, 0.045), (0.112, 0.088), (0.155, 0.102), (0.198, 0.088), (0.238, 0.045)), (0.019, 0.026, 0.029, 0.026, 0.019))
    elif occhi == 'giu':
        o = _linea(ax, y, ((0.070, 0.098), (0.120, 0.078), (0.180, 0.050), (0.236, 0.010)), (0.019, 0.028, 0.029, 0.019))
    else:
        o = _linea(ax, y, ((0.074, 0.074), (0.115, 0.050), (0.155, 0.042), (0.198, 0.050), (0.238, 0.074)), (0.018, 0.024, 0.026, 0.024, 0.018))
    d = fondi(d, np.hypot(np.maximum(np.abs(o - 0.026), 0), su - 0.004) - 0.022, 0.012)                                                   # le palpebre
    # la bocca e le labbra; le rughe accanto
    if bocca == 'grido':
        b = np.hypot(x / 0.72, y + 0.255) - 0.145
    elif bocca == 'arco':
        b = np.maximum(np.hypot(x, y + 0.385) - 0.175, 0.150 - np.hypot(x * 0.94, y + 0.440))
    elif bocca == 'mezzaluna':
        b = np.maximum(np.hypot(x, y + 0.160) - 0.190, y + 0.185 + 0.10 * ax)
    elif bocca == 'socchiusa':
        b = _linea(ax, y, ((0.0, -0.238), (0.055, -0.240), (0.100, -0.250)), (0.024, 0.022, 0.014))
    else:
        b = np.maximum(np.abs(x) - 0.170 + 0.10 * np.abs(y + 0.250), np.abs(y + 0.250) - 0.066 + 0.10 * ax)
    d = fondi(d, np.hypot(np.maximum(np.abs(b - 0.028), 0), su - 0.004) - 0.030, 0.014)
    if umore != 'sonno':
        d = togli(d, np.hypot(np.maximum(_linea(ax, y, ((0.075, -0.060), (0.165, -0.130), (0.205, -0.235)), (0.004, 0.008, 0.002)), 0), su) - 0.017, 0.016)
    if umore == 'ira':
        d = togli(d, np.hypot(np.maximum(_linea(ax, y, ((0.012, 0.135), (0.018, 0.225)), (0.004, 0.002)), 0), su - 0.012) - 0.018, 0.012)
        denti = np.abs(((x / 0.086 + 0.5) % 1.0) - 0.5) * 0.086 - 0.0; b = np.maximum(b, 0.030 - (0.043 - denti) * 1.0)                      # quattro feritoie: in mezzo, i denti stretti
    buchi = np.maximum(np.minimum(o, b), 0.02 - z); return d, np.minimum(buchi, np.maximum(base + 0.052, -0.125 - z))


# ------------------------------------------------------------------ gli stendardi: l'origine è dove s'infilano, +y lungo l'asta. (x della base, gradi, lunghezza fino al mezzo della faccia)
ASTE = ((0.052, 14.0, 1.000), (0.135, 38.0, 0.985), (0.212, 63.0, 0.955)); BASE_Y, BASE_Z, INDIETRO = 1.700, -0.292, 0.15; ALTA = 0.335
QUALI = ('urlo', 'riso', 'ira', None, 'pianto', 'sonno')                                                                                    # da sinistra a destra di chi lo guarda di spalle: vedi Capi._generale


def stendardo(k):
    def f(p, st):
        s = Coccio(p); x, y, z = p.T; umore = QUALI[k]; c = V(0, 0.98, 0.0); w = (p - c) / ALTA; q = specchia(p); r = np.hypot(x, z)
        s.piu(np.maximum(np.maximum(r - 0.0165 + 0.0025 * np.clip(y, 0, 1), np.maximum(-0.045 - y, y - 1.235)), -1.0 if umore else np.minimum(y - 0.805, 1.165 - y)), 0, 3)                                                # l'asta
        for h, a in ((0.095, 0.012), (0.420, 0.010), (0.735, 0.016)):
            s.piu(np.maximum(r - 0.0235, np.abs(y - h) - a), 0.002, 4)
        s.piu(capsula(p, V(0, 1.225, 0), V(0, 1.300, 0), 0.0200, 0.0150), 0.004, 4); s.piu(np.maximum((np.abs(x) + np.abs(z) - 0.030 * np.interp(y, [1.285, 1.320, 1.420], [0.5, 1.0, 0.02])) * 0.75, np.maximum(1.285 - y, y - 1.420)), 0.003, 4)      # la punta
        # la traversa della bandiera
        s.piu(capsula(q, V(0, 0.760, 0.020), V(0.145, 0.760, 0.020), 0.0130, 0.0120), 0.004, 3); s.piu(np.linalg.norm(q - V(0.158, 0.760, 0.020), axis=1) - 0.0205, 0.002, 4)
        # la cornice di ferro con gli uncini
        ov = np.hypot(x / 0.138, (y - 0.985) / 0.190); dietro = (ov - 1) * 0.155; s.piu(np.hypot(dietro, z + 0.052) - 0.0125, 0.002, 3)
        for b in (0.55, 1.35, 2.25):
            e = V(np.sin(b) * 0.138, 0.985 + np.cos(b) * 0.190, -0.052); g = V(-np.sin(b), -np.cos(b), 0); s.piu(catena(q, *curva([tuple(e), tuple(e + g * 0.006 + V(0, 0, 0.040)), tuple(e + g * 0.026 + V(0, 0, 0.062)), tuple(e + g * 0.050 + V(0, 0, 0.056))], [0.0115, 0.0105, 0.0095, 0.0060]), 0.002), 0.002, 3)
        if umore:
            d, vuoto = _faccia(w, umore); s.piu(d * ALTA, 0.0, 0); s.scava(np.maximum(vuoto * ALTA, -0.20 - z))
            s.piu(np.maximum(np.abs(ellissoide(w, (0, 0.02, -0.10), (0.365, 0.52, 0.36)) - 0.012) * ALTA - 0.0065, np.maximum(np.abs(y - 0.98 - 0.335 * ALTA - 0.10 * x) - 0.0130, -0.050 - z)), 0.002, 1)      # la corda che la tiene
        else:                                                                                                                                                     # vuota: due capi di corda, e un pezzo del mento di chi c'era prima
            for lato, giu in ((1, 0.120), (-1, 0.070)):
                s.piu(catena(p, *curva([(lato * 0.128, 1.045, -0.045), (lato * 0.112, 1.010, 0.010), (lato * 0.106, 1.010 - giu, 0.018)], [0.0095, 0.0095, 0.0105]), 0.002), 0.002, 1)
            d, vuoto = _faccia(w, 'sonno'); via = (y - 0.848) + 0.42 * (x + 0.02) + 0.050 * (rumore(p, 24.0, 5) - 0.5); s.piu(np.maximum(d * ALTA, via), 0.0, 0); s.scava(np.maximum(np.maximum(vuoto * ALTA, -0.20 - z), y - 0.93))
        return s.fine(0.0012, 811 + k, 16.0)
    return f


# ------------------------------------------------------------------ il corpo
YY = np.array([1.40, 1.47, 1.56, 1.66, 1.76, 1.84, 1.90, 1.95, 1.99])
RX = np.array([0.240, 0.244, 0.264, 0.300, 0.328, 0.324, 0.280, 0.198, 0.118])
RZ = np.array([0.188, 0.190, 0.206, 0.228, 0.240, 0.228, 0.194, 0.146, 0.106])


def _torso(p):
    y = p[:, 1]; return ovale(p, (0, ZC), np.interp(y, YY, RX), np.interp(y, YY, RZ))


def _corda(d, giri):
    return d - 0.0024 * np.cos(giri)


def busto(p, st):
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z - ZC); corpo = _torso(p); q = specchia(p)
    s.piu(np.maximum(corpo, np.maximum(1.408 - y, y - 1.988)), 0, 1)
    s.piu(np.maximum(lamelle(corpo - 0.010, 1.90 - y, a / (2 * np.pi) + 0.5, 0.066, 24, 0.014), np.maximum(1.425 - y, y - 1.835)), 0.003, 2)
    # la goletta di ferro laccato, a cuore sul petto e tonda dietro, col bordo d'oro
    giu = np.where(z > ZC, 1.790 - 0.085 * np.exp(-(x / 0.090) ** 2) + 0.060 * np.clip(np.abs(x) - 0.13, 0, 1) / 0.13, 1.800); s.piu(np.maximum(corpo - 0.030, np.maximum(giu - y, y - 1.958)), 0.003, 3)
    s.piu(np.maximum(np.abs(corpo - 0.034) - 0.0110, np.abs(y - giu) - 0.0125), 0.003, 4)
    # il colletto alto: tre giri di stoffa bianca e il cerchio d'oro
    for h, r, g in ((1.962, 0.146, 0.026), (1.990, 0.130, 0.023)):
        s.piu(anello((p - V(0, h, -0.026)) * V(1, 1, 1.12), (0, 0, 0), 1, r, g) - 0.0035 * np.cos(a * 21 + y * 60), 0.006, 1)
    s.piu(np.hypot(np.hypot(x, (z + 0.026) * 1.12) - 0.152, y - 1.938) - 0.0125, 0.003, 4)
    # lo specchio: chi lo sfida ci vede la propria faccia, e lui la guarda da dietro
    b = (p - V(0, 1.660, 0.236)) @ giro(0, 4); ro = np.hypot(b[:, 0], b[:, 1]); an = np.arctan2(b[:, 0], b[:, 1])
    s.piu(np.maximum(ro - 0.128 - 0.0070 * np.cos(an * 8), np.abs(b[:, 2] + 0.006) - 0.0160), 0.004, 4); s.piu(ellissoide(b, (0, 0, -0.012), (0.102, 0.102, 0.040)), 0.002, 6); s.piu(np.hypot(ro - 0.104, b[:, 2] - 0.012) - 0.0125, 0.002, 4)
    for i in range(8):
        g = 2 * np.pi * (i + 0.5) / 8; s.piu(np.linalg.norm(b - V(np.sin(g) * 0.121, np.cos(g) * 0.121, 0.012), axis=1) - 0.0090, 0.001, 4)
    # le corde che lo tengono, incrociate, coi nodi
    for via, rg in (([(0.092, 1.745, 0.240), (0.160, 1.845, 0.212), (0.196, 1.930, 0.110), (0.205, 1.972, -0.010)], [0.0145] * 4), ([(0.098, 1.578, 0.244), (0.176, 1.520, 0.214), (0.262, 1.478, 0.080), (0.268, 1.468, -0.060)], [0.0145] * 4)):
        s.piu(_corda(catena(q, *curva(via, rg), 0.002), q[:, 0] * 190 + q[:, 1] * 230 + q[:, 2] * 120), 0.003, 1)
    # l'orlo della corazza
    s.piu(np.maximum(np.abs(corpo - 0.018) - 0.0140, np.abs(y - 1.426) - 0.0135), 0.003, 4)
    # dietro: la rastrelliera degli stendardi, una spina di ferro con la traversa e sei bocche d'oro
    s.piu(scatola(p, (0, 1.670, -0.268), (0.074, 0.190, 0.017), 0.012), 0.006, 3); s.piu(np.maximum(np.abs(scatola(p, (0, 1.670, -0.268), (0.074, 0.190, 0.017), 0.012)) - 0.0060, np.minimum(0.058 - np.abs(x), 0.174 - np.abs(y - 1.670)) * 0 + np.maximum(-0.279 - z, z + 0.240) * 0 - 1 + (np.abs(np.abs(x) - 0.070) > 0.012) * (np.abs(np.abs(y - 1.670) - 0.186) > 0.012) * 2.0), 0.002, 4)
    s.piu(capsula(q, V(0, BASE_Y - 0.012, BASE_Z + 0.012), V(0.235, BASE_Y - 0.018, BASE_Z + 0.020), 0.0230, 0.0190), 0.006, 3)
    for x0, gr, _ in ASTE:
        g = np.radians(gr); v = V(np.sin(g), np.cos(g), -INDIETRO); v = v / np.linalg.norm(v); c = V(x0, BASE_Y, BASE_Z); s.piu(capsula(q, c - v * 0.030, c + v * 0.050, 0.0270, 0.0270), 0.004, 4); s.piu(capsula(q, c + v * 0.050, c + v * 0.056, 0.0320, 0.0320), 0.002, 4)
    # il vuoto: sotto, alle ascelle, nel collo
    s.scava(np.maximum(corpo + SP + 0.004, fra(p, 1.38, 1.60))); s.scava(np.maximum(np.linalg.norm(q - V(0.306, 1.886, -0.086), axis=1) - 0.090, 0.220 - q[:, 0])); s.scava(np.maximum(np.hypot(x, z + 0.044) - 0.086, 1.93 - y))
    return s.fine(0.0020, 801, 11.0)


def vita(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.018; a = np.arctan2(x, z - zc); corpo = ovale(p, (0, zc), 0.196, 0.160) - 0.004 * np.cos(a * 17 + 2 * np.sin(y * 40))
    fuori, vuoto = tappi(corpo, y, 1.335, 1.600, 0.07, 0.07); s.piu(fuori, 0, 1)
    for h, g in ((1.385, 5), (1.430, -4), (1.470, 3)):
        w = (p - V(0, h, zc)) @ giro(2, g); s.piu(np.maximum(np.abs(ovale(w, (0, 0), 0.210, 0.174)) - 0.012, np.abs(w[:, 1]) - 0.023), 0.007, 1)
    s.scava(vuoto); return s.fine(0.002, 802)


def bacino(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.036; a = np.arctan2(x, z - zc); q = specchia(p)
    corpo = ovale(p, (0, zc), np.interp(y, [1.12, 1.20, 1.32, 1.42], [0.176, 0.222, 0.220, 0.200]), np.interp(y, [1.12, 1.20, 1.32, 1.42], [0.142, 0.176, 0.176, 0.160]))
    fuori, vuoto = tappi(corpo, y, 1.140, 1.412, 0.07, 0.10, 0.018); s.piu(fuori, 0, 1)
    # la cintura: cuoio, due corde, placche d'oro e il nodo a otto
    fascia = np.abs(corpo - 0.014) - 0.016; s.piu(np.maximum(fascia, np.abs(y - 1.345) - 0.042), 0.004, 3)
    for h in (1.303, 1.387):
        s.piu(_corda(np.hypot(corpo - 0.030, y - h) - 0.0115, a * 60 + y * 200), 0.002, 1)
    for i in range(10):
        g = 2 * np.pi * (i + 0.5) / 10
        if np.cos(g) > 0.90: continue
        c = V(np.sin(g) * 0.252, 1.345, zc + np.cos(g) * 0.208); w = (p - c) @ giro(1, np.degrees(g)); s.piu(scatola(w, (0, 0, 0), (0.030, 0.026, 0.0110), 0.009), 0.003, 4)
    b = p - V(0, 1.340, 0.186); s.piu(np.maximum(np.hypot(b[:, 0], b[:, 1]) - 0.074, np.abs(b[:, 2]) - 0.0150), 0.004, 3); s.piu(np.hypot(np.hypot(b[:, 0], b[:, 1]) - 0.073, b[:, 2] - 0.010) - 0.0125, 0.002, 4)
    for g in (0.0, 90.0):
        w = b @ giro(2, 45 + g); s.piu(np.hypot(np.hypot(w[:, 0] / 0.62, w[:, 1]) - 0.044, b[:, 2] - 0.020) * 0.8 - 0.0085, 0.001, 4)
    # davanti e dietro, il grembiule di lamelle orlato d'oro
    for segno, lungo, largo in ((1, 0.700, 0.112), (-1, 0.640, 0.150)):
        k = np.clip(1.31 - y, 0, 1); v = (z - zc) * segno - 0.196 - (0.15 if segno > 0 else 0.20) * k; l = largo + 0.055 * k; sotto = lungo + 0.34 * np.abs(x) - 0.010
        falda = np.maximum(np.maximum(np.abs(v) - 0.0150, np.abs(x) - l), np.maximum(sotto - y, y - 1.305)); s.piu(np.maximum(lamelle(falda, 1.30 - y, x / 0.196 + 0.5, 0.062, 3, 0.010), np.maximum(np.abs(v) - 0.030, sotto - y)), 0.003, 2)
        s.piu(np.maximum(np.maximum(np.abs(v) - 0.0250, np.minimum(np.abs(np.abs(x) - l + 0.012), np.abs(y - sotto - 0.014)) - 0.0125), np.maximum(np.abs(x) - l - 0.002, np.maximum(sotto - 0.002 - y, y - 1.300))), 0.002, 4)
    # al fianco: i pennelli e il vasetto del colore. Ogni notte si ridipinge
    for i, (dx, lung, su) in enumerate(((-0.030, 0.205, 0.010), (0.0, 0.235, 0.026), (0.032, 0.190, 0.004))):
        c = V(0.262, 1.300 + su, 0.020 + dx * 1.2); e = c + V(0.040, -lung, dx * 0.5); s.piu(capsula(p, c, e, 0.0105, 0.0100), 0.002, 3); s.piu(capsula(p, e, e + V(0.003, -0.018, 0), 0.0135, 0.0135), 0.002, 4); s.piu(ellissoide(p, tuple(e + V(0.007, -0.052, 0)), (0.0140, 0.0380, 0.0140)), 0.004, 7)
    s.piu(capsula(p, V(0.255, 1.285, -0.030), V(0.260, 1.285, 0.068), 0.0165, 0.0165), 0.003, 1)
    c = V(-0.288, 1.205, 0.045); w = p - c; s.piu(ellissoide(w, (0, 0, 0), (0.052, 0.050, 0.052)), 0.002, 5); s.piu(np.maximum(np.hypot(w[:, 0], w[:, 2]) - 0.031, np.abs(w[:, 1] - 0.052) - 0.016), 0.006, 5); s.piu(np.hypot(np.hypot(w[:, 0], w[:, 2]) - 0.031, w[:, 1] - 0.068) - 0.0085, 0.002, 4)
    s.piu(ellissoide(w, (0, 0.066, 0), (0.027, 0.010, 0.027)), 0.0, 7); s.piu(catena(p, *curva([(-0.262, 1.330, 0.040), (-0.300, 1.300, 0.045), (-0.296, 1.262, 0.045)], [0.0090, 0.0090, 0.0090]), 0.002), 0.002, 1)
    s.scava(vuoto); return s.fine(0.0016, 803, 12.0)


def coscia(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.040; t = np.clip((1.24 - y) / 0.40, 0, 1.6); a = np.arctan2(x + 0.02, z - zc); r = np.hypot(x - 0.150, z + 0.047)
    gamba, vg = tappi(r - np.interp(y, [0.66, 0.78, 1.0, 1.22], [0.086, 0.098, 0.112, 0.120]) - 0.004 * np.cos(np.arctan2(x - 0.15, z + 0.047) * 8), y, 0.690, 1.225, 0.07, 0.0); s.piu(gamba, 0, 1)
    # la veste: lunga, a pieghe, con l'orlo di bianco e d'oro
    pieghe = 0.013 * (0.3 + t) * (np.cos(a * 13 + 1.4 * np.sin(y * 7)) * 0.65 + np.cos(a * 24 + 1.0) * 0.35); veste = ovale(p, (0.0, zc), 0.250 + 0.098 * t, 0.206 + 0.108 * t) - pieghe; orlo = 0.650 + 0.016 * np.cos(a * 13)
    apre = 0.026 + 0.062 * t + 0.010 * np.sin(y * 19 + np.sign(z - zc)); lato = apre - x
    s.piu(np.maximum(np.maximum(veste, np.maximum(orlo - y, y - 1.21)), lato), 0.006, 1)
    s.piu(np.maximum(np.maximum(np.abs(veste - 0.002) - 0.0125, np.maximum(orlo - 0.004 - y, y - orlo - 0.024)), lato - 0.004), 0.002, 4)
    s.piu(np.maximum(np.maximum(np.abs(veste - 0.002) - 0.0120, np.maximum(lato - 0.004, -lato - 0.017)), np.maximum(orlo - y, y - 1.17)), 0.002, 4)
    # i cosciali di lamelle, in due falde, orlati
    cos_ = ovale(p, (0.0, zc), 0.268 + 0.080 * t, 0.224 + 0.090 * t); taglio = 0.850 + 0.055 * np.clip(np.abs(np.abs(a) - 1.45) / 0.9, 0, 1) ** 2; falda = np.maximum(taglio - y, y - 1.210); fianco = 0.055 - x * 0.6
    s.piu(np.maximum(np.maximum(lamelle(cos_, 1.24 - y, a / (2 * np.pi), 0.066, 24, 0.014), falda), fianco), 0.004, 2)
    s.piu(np.maximum(np.maximum(np.abs(cos_ - 0.010) - 0.0145, np.abs(y - taglio) - 0.0130), fianco), 0.003, 4)
    s.scava(np.maximum(np.maximum(veste + SP + 0.004, y - 1.02), np.maximum(lato + 0.014, 0.106 - r))); s.scava(vg); s.scava(np.maximum(np.linalg.norm(p - V(0.12, 1.26, -0.045), axis=1) - 0.125, 1.13 - y))
    return s.fine(0.0022, 804)


def stinco(p, st):
    s = Coccio(p); u, w, l = _lungo_stinco(p); r = np.interp(u, [-0.10, 0.0, 0.10, 0.22, 0.42, 0.54, 0.60], [0.074, 0.102, 0.098, 0.106, 0.082, 0.070, 0.074]); an = np.arctan2(w[:, 0], w[:, 2])
    d = np.linalg.norm(w - np.stack([np.zeros(len(p)), np.zeros(len(p)), -0.018 * np.exp(-((u - 0.22) / 0.12) ** 2)], 1), axis=1) - r; fuori, vuoto = tappi(d, u, -0.020, 0.575, 0.085, 0.05); s.piu(fuori, 0, 1)
    # lo schiniere: una lastra di ferro laccato con la nervatura, aperta dietro, legata con due corde
    lastra = np.maximum(d - 0.016 - 0.014 * np.exp(-(an / 0.22) ** 2), np.maximum(np.maximum(0.105 - u, u - 0.545), np.abs(an) - 1.95)); s.piu(lastra, 0.003, 3)
    s.piu(np.maximum(np.abs(d - 0.018) - 0.0100, np.maximum(np.minimum(np.minimum(np.abs(u - 0.112), np.abs(u - 0.538)), np.abs(np.abs(an) - 1.90) * 0.09) - 0.0110, np.maximum(np.maximum(0.100 - u, u - 0.550), np.abs(an) - 2.02))), 0.002, 4)
    s.piu(np.maximum(np.abs(an) * 0.10 - 0.0090, np.maximum(d - 0.036, np.maximum(0.13 - u, u - 0.52))), 0.003, 4)
    for h in (0.215, 0.440):
        s.piu(_corda(np.hypot(d - 0.020, u - h) - 0.0105, an * 34 + u * 200), 0.002, 1)
    # il ginocchio: un sole d'oro a raggi di ferro
    g = p - GINOCCHIO - V(0, 0.006, 0.014); cupola = np.linalg.norm(g * V(1, 0.88, 1), axis=1); fr = np.arctan2(g[:, 0], g[:, 1]); ro = np.hypot(g[:, 0], g[:, 1])
    s.piu(np.maximum(np.abs(cupola - 0.118) - 0.0115, np.maximum(0.018 - g[:, 2], ro - 0.098 - 0.0120 * np.cos(fr * 10))), 0.004, 3); s.piu(np.maximum(np.abs(cupola - 0.124) - 0.0120, ro - 0.044), 0.003, 4); s.piu(np.hypot(ro - 0.068, cupola - 0.128) - 0.0085, 0.002, 4)
    s.scava(vuoto); s.scava(np.maximum(cupola - 0.104, -0.010 - g[:, 1])); return s.fine(0.0018, 805)


def piede(p, st):
    s = Coccio(p); x, y, z = p.T; xx = x - 0.148 - 0.10 * np.clip(z, 0, 1) * 0.35
    alto = np.interp(z, [-0.20, -0.12, 0.0, 0.10, 0.19], [0.098, 0.114, 0.092, 0.066, 0.052]); larga = np.interp(z, [-0.20, -0.10, 0.06, 0.16, 0.22], [0.054, 0.066, 0.082, 0.074, 0.050]); base = 0.060 * liscio(0.10, 0.23, z) ** 1.5
    d = np.maximum(np.abs(xx) - larga, np.maximum(base + 0.012 - y, y - base - alto)); d = np.maximum(d, np.maximum(-0.200 - z, z - 0.222)); e = np.stack([np.maximum(np.abs(xx) - larga + 0.030, 0), np.maximum(y - base - alto + 0.036, 0)], 1); s.piu(np.maximum(d, np.linalg.norm(e, axis=1) - 0.034) + 0.002, 0, 3)
    s.piu(np.maximum(np.maximum(np.abs(xx) - larga - 0.006, np.abs(y - base - 0.013) - 0.0140), np.maximum(-0.206 - z, z - 0.226)), 0.003, 1)                              # la suola di stoffa bianca
    s.piu(np.linalg.norm(p - V(0.148 + 0.0077, 0.125, 0.222), axis=1) - 0.0230, 0.010, 4)                                                                                 # il pomo sulla punta
    s.piu(np.maximum(np.maximum(np.abs(y - base - alto + 0.002) - 0.010, np.abs(np.abs(xx) - 0.020) - 0.0080), np.maximum(-0.02 - z, z - 0.18)), 0.004, 4)
    c = CAVIGLIA + V(0, 0.012, 0.004); gc = np.hypot(x - c[0], (z - c[2]) * 0.92); s.piu(np.maximum(gc - np.interp(y, [0.05, 0.12, 0.20], [0.084, 0.082, 0.094]), fra(p, 0.02, 0.196)), 0.018, 3); s.piu(np.maximum(np.abs(gc - 0.094) - 0.010, np.abs(y - 0.186) - 0.014), 0.004, 4)
    s.scava(np.maximum(gc - np.interp(y, [0.12, 0.196], [0.058, 0.077]), 0.128 - y)); return s.fine(0.0018, 806)


def braccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.088; an = np.arctan2(f, h); r = np.interp(x, [0.24, 0.32, 0.45, 0.60], [0.086, 0.100, 0.090, 0.078]); d = np.hypot(h, f) - r - 0.005 * np.cos(x * 95 + 2.2 * np.sin(an * 2) + 1.3 * h * 40)
    fuori, vuoto = tappi(d, x, 0.268, 0.590, 0.05, 0.075); s.piu(fuori, 0, 1); s.scava(vuoto)
    for j in (4, 3, 2, 1, 0):                                                                                                                                              # lo spallaccio: cinque file, l'ultima orlata d'oro
        x0 = 0.232 + 0.072 * j; rr = 0.134 + 0.010 * j; tubo = np.hypot(h + 0.012, f) - rr - 0.22 * (x - x0); sotto = 0.18 * np.abs(f) - 0.030 - h
        s.piu(np.maximum(np.maximum(lamelle(np.abs(tubo) - 0.0100, x - x0, an / (2 * np.pi) + 0.5, 0.088, 16, 0.006), np.maximum(x0 - x, x - x0 - 0.088)), sotto), 0.003, 2)
        if j == 4: s.piu(np.maximum(np.maximum(np.abs(tubo - 0.002) - 0.0200, np.abs(x - x0 - 0.088) - 0.0135), sotto), 0.003, 4)
    return s.fine(0.0022, 807)


def spalla(p, st):
    """I due volti d'oro in cima alle spalle, legati alla clavicola: restano a guardare avanti anche quando il braccio si alza. A sinistra ride, a destra piange."""
    s = Coccio(p); Z = V(0.36, 0.20, 0.91); Z = Z / np.linalg.norm(Z); Y = V(0.20, 1.0, 0.0); Y = Y - Z * (Y @ Z); Y = Y / np.linalg.norm(Y); X = np.cross(Y, Z); k = 0.290; c = V(0.306, 1.930, 0.088); w = np.stack([(p - c) @ X, (p - c) @ Y, (p - c) @ Z], 1) / k
    d, vuoto = _faccia(w, st.get('umore', 'riso')); s.piu(d * k, 0, 4); s.scava(vuoto * k)
    ov = ellissoide(w, (0, 0.02, -0.10), (0.365, 0.52, 0.36)); s.piu(np.maximum(np.abs(ov - 0.020) - 0.034, np.abs(w[:, 1] - 0.385 - 0.25 * np.abs(w[:, 0])) - 0.045) * k, 0.003, 3)                          # la fascia sulla fronte
    s.piu(ellissoide(w, (0, 0.400, 0.160), (0.064, 0.064, 0.054)) * k, 0.003, 6); return s.fine(0.0014, 808, 13.0)


def avambraccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; an = np.arctan2(f, h); lr = lambda u: np.interp(u, [0.56, 0.63, 0.74, 0.86, 0.92], [0.100, 0.096, 0.082, 0.067, 0.074]); d = np.hypot(h, f) - lr(x)
    d = d - 0.0050 * np.cos(x * 110 + 1.5 * np.sin(an * 2)) * liscio(0.72, 0.64, x); fuori, vuoto = tappi(d, x, 0.568, 0.912, 0.080, 0.05); s.piu(fuori, 0, 1); s.scava(vuoto)
    s.piu(np.maximum(lamelle(d - 0.008, x - 0.71, an / (2 * np.pi) + 0.5, 0.060, 12, 0.009), np.maximum(0.700 - x, x - 0.892)), 0.004, 2)
    for u in (0.700, 0.896):
        s.piu(np.maximum(np.abs(np.hypot(h, f) - lr(u) - 0.015) - 0.0095, np.abs(x - u) - 0.0130), 0.003, 4)
    s.piu(np.maximum(np.abs(np.hypot(h, f) - 0.108) - 0.0100, np.maximum(0.612 - x, x - 0.700 + 0.010 * np.cos(an * 9))), 0.004, 1)                                       # il risvolto della manica
    return s.fine(0.0018, 809)


def collo(p, st):
    s = Coccio(p); x, y, z = p.T; zz = z + 0.040 - 0.10 * (y - 2.0); fuori, vuoto = tappi(np.hypot(x, zz) - np.interp(y, [1.95, 2.04, 2.12], [0.080, 0.074, 0.078]), y, 1.955, 2.125, 0.05, 0.05); s.piu(fuori); s.scava(vuoto); return s.fine(0.002, 810)


# ------------------------------------------------------------------ la testa
def testa(p, st):
    w = _capo(p); q = specchia(w); x, y, z = w.T; sc = lambda d: d * SCALA_T; s = Coccio(p); a = np.arctan2(x, z + 0.012); ax = np.abs(x)
    # il volto che non c'è: una pezza di porcellana appena mossa dove dovrebbero stare gli occhi
    vis = ellissoide(w, (0, -0.014, 0.010), (0.0850, 0.1200, 0.1000)); vis = togli(vis, ellissoide(q, (0.0340, 0.0120, 0.1130), (0.0260, 0.0150, 0.0130)), 0.026); vis = fondi(vis, ellissoide(w, (0, -0.018, 0.0985), (0.0120, 0.0300, 0.0100)), 0.030)
    s.piu(sc(vis), 0, 5)
    # dove manca un pezzo si vede che dentro brucia
    buco = squarcio(np.stack([x - 0.0400, (y - 0.0140) * 0.92], 1), 23, 0.0135, 0.0330, 9); s.scava(sc(np.maximum(buco, 0.030 - z))); s.scava(sc(ellissoide(w, (0, -0.014, 0.000), (0.0700, 0.1040, 0.0860))))
    # l'elmo: una campana di ferro a costole d'oro, l'orlo, le guance, la falda di lamelle sulla nuca
    cop = ellissoide(w, (0, 0.040, -0.012), (0.1130, 0.1280, 0.1270)); basso = np.where(z > 0.030, 0.0480, 0.0480 - 0.60 * np.clip(0.030 - z, 0, 0.12)); s.piu(sc(np.maximum(cop, basso - y)), 0.002, 3)
    for i in range(8):
        b = np.pi * i / 4; o = np.abs(x * np.cos(b) - (z + 0.012) * np.sin(b)); s.piu(sc(np.maximum(np.maximum(cop - 0.0050, o - 0.0062), np.maximum(basso + 0.004 - y, -(x * np.sin(b) + (z + 0.012) * np.cos(b))))), 0.001, 4)
    s.piu(sc(np.maximum(np.abs(cop - 0.0030) - 0.0085, np.abs(y - basso - 0.0040) - 0.0125)), 0.002, 4)
    for j in (2, 1, 0):                                                                                                                                                  # la falda: tre giri che si aprono, tagliati davanti
        alto_, r0 = -0.018 - 0.040 * j, 0.128 + 0.021 * j; via = np.hypot(x * 1.03, z + 0.014); cono = np.abs(via - r0 - 0.40 * (alto_ - y)) - 0.0065; apre = 1.02 + 0.10 * j
        s.piu(sc(np.maximum(np.maximum(cono + 0.0010 * np.cos(a * 30), np.maximum(y - alto_ - 0.004, alto_ - 0.048 - y)), (apre - np.abs(a)) * 0.10)), 0.002, 2 if j else 3)
        if j == 2: s.piu(sc(np.maximum(np.maximum(np.abs(via - r0 - 0.40 * (alto_ - y)) - 0.0100, np.abs(y - alto_ + 0.046) - 0.0085), (apre - np.abs(a)) * 0.10)), 0.002, 4)
    s.piu(sc(np.maximum(np.abs(ellissoide(q, (0.0, -0.028, 0.010), (0.1010, 0.1150, 0.1120))) - 0.0070, np.maximum(np.maximum(0.066 - q[:, 0] + 0.16 * np.abs(y + 0.03), y - 0.050), np.maximum(-0.122 - y, -0.045 - z)))), 0.002, 3)            # le guance
    s.piu(sc(ellissoide(q, (0.0930, -0.020, 0.0480), (0.0150, 0.0150, 0.0120))), 0.002, 4)
    # la visiera a nuvola, e sopra la falce di luna con le corna in su
    vz = z - 0.1080 - 0.35 * (y - 0.05); s.piu(sc(np.maximum(np.abs(vz) - 0.0085, np.maximum(ax - 0.0780, np.abs(y - 0.0640 - 0.012 * np.cos(ax * 78)) - 0.0170 + 0.09 * ax))), 0.004, 4)
    cz = z - 0.1260 - 0.10 * (y - 0.09); luna = np.maximum(np.hypot(x, y - 0.2400) - 0.1560, 0.1420 - np.hypot(x, y - 0.2700)); s.piu(sc(np.maximum(luna * 0.95, np.abs(cz) - 0.0085 + 0.03 * np.clip(luna + 0.012, 0, 1))), 0.002, 4)
    s.piu(sc(ellissoide(w, (0, 0.1010, 0.1330), (0.0190, 0.0190, 0.0150))), 0.002, 6); s.piu(sc(np.hypot(np.hypot(x, y - 0.1010) - 0.0205, z - 0.1300) - 0.0062), 0.001, 4)
    # in cima: il puntale e la coda di crine rosso che gli cade alle spalle
    s.piu(sc(np.maximum(np.hypot(x, z + 0.014) - np.interp(y, [0.150, 0.168, 0.190, 0.235, 0.250], [0.040, 0.030, 0.015, 0.0135, 0.021]), np.maximum(0.150 - y, y - 0.262))), 0.004, 4)
    crine, rg = curva([(0, 0.250, -0.016), (0, 0.300, -0.050), (0, 0.306, -0.110), (0, 0.250, -0.180), (0, 0.150, -0.222), (0, 0.030, -0.238), (0, -0.090, -0.232), (0, -0.185, -0.246)], [0.0160, 0.0250, 0.0330, 0.0400, 0.0430, 0.0400, 0.0300, 0.0070])
    lungo = np.arctan2(x, 0.03 + np.abs(z + 0.12)); s.piu(sc(catena(w, crine, rg, 0.004, schiaccia=(0.86, 1, 1)) - 0.0042 * np.cos(x * 260 + 3.0 * np.sin(y * 22)) - 0.0022 * np.cos(x * 520 + 9 * y)), 0.004, 7)
    s.scava(np.maximum(np.hypot(p[:, 0], p[:, 2] + 0.030) - 0.066, p[:, 1] - CRANIO[1] + 0.085)); return s.fine(0.0007, 811, 14.0)


def _guarda(P):
    w = _capo(P); d = np.hypot(np.linalg.norm((w - V(0.040, 0.014, 0.085)) * V(1, 1, 0.5), axis=1), 0); return 1 + 9 * np.clip(1 - (d - 0.036) / 0.020, 0, 1)


testa.importa = _guarda


# ------------------------------------------------------------------ l'arma: una faccia che grida, e la lama è il grido
def urlo(p, st):
    s = Coccio(p); x, y, z = p.T; r = np.hypot(x, z); _asta(p, s, -1.10, 1.06, 0.0235); s.m = np.full(len(p), 3.0)
    for h, r_, a in ((-1.060, 0.034, 0.030), (-0.350, 0.032, 0.012), (0.300, 0.032, 0.012), (0.640, 0.033, 0.014), (0.985, 0.046, 0.032)):
        s.piu(np.maximum(r - r_, np.abs(y - h) - a), 0.004, 4)
    s.piu(np.maximum((np.abs(x) + np.abs(z) - 0.030 * np.clip((-1.08 - y) / -0.12 + 1.0, 0, 1)) * 0.7, np.maximum(-1.20 - y, y + 1.085)), 0.003, 4)
    # la lama esce dalla bocca: stretta come una lingua, poi si allarga
    Y = [1.060, 1.200, 1.290, 1.400, 1.540, 1.690, 1.840, 1.960, 2.090]; xf = np.interp(y, Y, [0.064, 0.066, 0.090, 0.142, 0.176, 0.172, 0.128, 0.056, -0.052]); xb = np.interp(y, Y, [0.010, 0.008, -0.006, -0.028, -0.042, -0.050, -0.058, -0.064, -0.054])
    mezzo = np.minimum(xf - x, x - xb); lama = np.maximum(np.maximum(-mezzo * 0.85, np.abs(z) - 0.0015 - 0.0210 * np.clip(mezzo / 0.040, 0, 1) ** 0.8), np.maximum(1.066 - y, y - 2.090))
    k = 0.330; c = V(-0.046, 1.090, 0); w = np.stack([z, -(x - c[0]), y - c[1]], 1) / k; d, vuoto = _faccia(w, 'urlo'); s.piu(d * k, 0.004, 4); s.scava(np.maximum(np.maximum(vuoto * k, np.maximum(1.062 - y, y - 1.215)), 0.007 - lama))
    s.piu(np.maximum(np.abs(ellissoide(w, (0, 0.02, -0.10), (0.365, 0.52, 0.36)) - 0.020) - 0.034, np.abs(w[:, 1] - 0.36) - 0.045) * k, 0.003, 3); s.piu(lama, 0.0, 2)
    for i, (h, lung) in enumerate(((1.390, 0.085), (1.530, 0.100), (1.675, 0.090))):                                                                                    # le onde del grido, sul dorso
        b0 = float(np.interp(h, Y, [0.010, 0.008, -0.006, -0.028, -0.042, -0.050, -0.058, -0.064, -0.054])); s.piu(catena(p, *curva([(b0 + 0.030, h - 0.020, 0), (b0 - 0.020, h + 0.012, 0), (b0 - lung * 0.75, h + 0.070, 0), (b0 - lung * 0.80, h + 0.120, 0)], [0.0170, 0.0165, 0.0115, 0.0030]), 0.002, schiaccia=(1, 1, 1.15)), 0.004, 2)
    s.piu(np.maximum(np.abs(x - 0.030 - 0.024 * liscio(1.25, 1.55, y)) - 0.0080 * np.clip((1.86 - y) / 0.30, 0, 1), np.maximum(np.abs(z) - 0.0245, np.maximum(1.215 - y, y - 1.86))), 0.002, 4)                  # la vena d'oro
    return s.fine(0.0010, 812, 16.0)


FIGURE = {'generale_1': {'fam': 'generale', 'seme': 0, 'testa': testa, 'destra': {'spalla': {'umore': 'pianto'}}}}
PARTI = {'generale': {
    'busto': (0, 'chest', busto, (-0.44, 1.36, -0.40), (0.44, 2.05, 0.32), 0.0068, 12000, False),
    'vita': (6, 'spine', vita, (-0.26, 1.30, -0.23), (0.26, 1.64, 0.20), 0.0085, 700, False),
    'bacino': (3, 'hips', bacino, (-0.38, 0.60, -0.46), (0.38, 1.45, 0.36), 0.0070, 7600, False),
    'coscia': (2, 'thigh_L', coscia, (-0.03, 0.60, -0.50), (0.52, 1.34, 0.42), 0.0082, 4200, True),
    'stinco': (7, 'shin_L', stinco, (-0.02, 0.08, -0.29), (0.32, 0.88, 0.20), 0.0070, 2400, True),
    'piede': (7, 'foot_L', piede, (0.01, -0.03, -0.26), (0.32, 0.24, 0.29), 0.0066, 1300, True),
    'braccio': (1, 'upper_arm_L', braccio, (0.14, 1.64, -0.34), (0.70, 2.16, 0.18), 0.0074, 2800, True),
    'spalla': (5, 'shoulder_L', spalla, (0.14, 1.74, -0.02), (0.48, 2.13, 0.25), 0.0052, 3600, True),
    'avambraccio': (4, 'forearm_L', avambraccio, (0.52, 1.75, -0.24), (0.96, 2.04, 0.06), 0.0064, 1400, True),
    'collo': (6, 'neck', collo, (-0.14, 1.92, -0.16), (0.14, 2.16, 0.12), 0.0080, 160, False),
    'testa': (8, 'head', None, (-0.26, 1.88, -0.43), (0.26, 2.66, 0.24), 0.0042, 12800, False),
    'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
}}
ARMI = {
    'arma_urlo': (urlo, (-0.25, -1.24, -0.15), (0.21, 2.13, 0.15), 0.0066, 4600),
    **{'stendardo_%d' % k: (stendardo(k), (-0.20, -0.07, -0.12), (0.20, 1.46, 0.16), 0.0060, 3000) for k in range(6)},
}
TINTE = {n: ((0.46, 0.24, 0.14), (0.075, 0.23, 0.17), (0.52, 0.060, 0.040), (0.070, 0.055, 0.060), (0.62, 0.42, 0.13), (0.82, 0.79, 0.72), (0.40, 0.46, 0.52), (0.50, 0.03, 0.035), (3.0, 0.95, 0.15)) for n in ('generale_1', 'generale')}
TINTE.update({n: ((0.46, 0.24, 0.14), (0.60, 0.52, 0.38), (0.36, 0.38, 0.42), (0.070, 0.055, 0.060), (0.62, 0.42, 0.13), (0.82, 0.79, 0.72), (0.40, 0.46, 0.52), (0.50, 0.03, 0.035), (3.0, 0.95, 0.15)) for n in ARMI})
