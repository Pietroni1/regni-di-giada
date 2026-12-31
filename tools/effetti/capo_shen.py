"""Shen, il Custode Insonne (Cripta delle Mille Lanterne): la veste funebre di giada cucita con l'oro, e nessuno dentro, solo la luce. Da mille anni tiene accese le
lanterne e non chiude gli occhi: le palpebre della maschera sono tirate su con gli uncini, e la cera delle candele che gli bruciano in testa gli è colata addosso come una
chioma. Porta sulle spalle il giogo con le lanterne di turno e al fianco le chiavi di tutte le stanze.

Quello che si muove o arde da sé (le fiammelle, gli occhi, le lanterne appese, i nastri coi nomi) lo aggiunge `Capi._insonne`. Materiali: 0 giada (le tessere e il filo d'oro
le disegna `capo_shen.gdshader`), 1 seta viola, 3 legno laccato e ferro, 4 oro, 5 cera, 8 luce."""
from cavi_forme import *
from cavi_forme import _volto
from cavi_argilla import _lungo_stinco, _capo
from cavi_bronzo import _asta

ZC = -0.022


def _mandorla(u, v, largo, alto):
    """Distanza (circa) da un occhio: due archi che s'incontrano agli angoli."""
    r = (largo * largo + alto * alto) / (2 * alto); return np.maximum(np.hypot(u, v + r - alto), np.hypot(u, v - r + alto)) - r


def _seta(a, y, pieghe, seme, quanto):
    return quanto * (0.60 * np.cos(a * pieghe + 1.2 * np.sin(y * 7 + seme)) + 0.40 * np.cos(a * pieghe * 2.3 + seme * 1.7))


# ------------------------------------------------------------------ il corpo
YY = np.array([1.40, 1.47, 1.56, 1.66, 1.76, 1.84, 1.90, 1.95, 1.99])
RX = np.array([0.218, 0.224, 0.248, 0.288, 0.314, 0.310, 0.268, 0.190, 0.114])
RZ = np.array([0.168, 0.172, 0.188, 0.212, 0.226, 0.216, 0.186, 0.142, 0.102])


def _torso(p):
    y = p[:, 1]; return ovale(p, (0, ZC), np.interp(y, YY, RX), np.interp(y, YY, RZ))


def busto(p, st):
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z - ZC); corpo = _torso(p); q = specchia(p)
    s.piu(np.maximum(corpo, np.maximum(1.408 - y, y - 1.988)), 0, 0)
    s.piu(np.maximum(ellissoide(q, (0.108, 1.800, 0.100), (0.128, 0.098, 0.104)), 1.408 - y), 0.030, 0)                          # il petto da guerriero
    # la giubba di seta, aperta davanti: copre i fianchi e la schiena
    apre = np.interp(y, [1.40, 1.55, 1.75, 1.90, 1.99], [0.118, 0.138, 0.178, 0.172, 0.116]); lembo = apre - np.abs(x); davanti = z > -0.02
    giubba = corpo - 0.017 - _seta(a, y, 17, 0.4, 0.0045) * liscio(0.0, 0.08, -lembo)
    taglio = np.where(davanti, lembo, -1.0); s.piu(np.maximum(np.maximum(giubba, np.maximum(1.400 - y, y - 1.972)), taglio), 0.002, 1)
    s.piu(np.maximum(np.maximum(np.abs(corpo - 0.018) - 0.0125, np.abs(np.abs(x) - apre - 0.013) - 0.016), np.maximum(-z - 0.02, np.maximum(1.400 - y, y - 1.965))), 0.003, 4)          # il gallone d'oro lungo l'apertura
    s.piu(anello((p - V(0, 1.962, -0.022)) * V(1, 1, 1.16), (0, 0, 0), 1, 0.150, 0.0235), 0.006, 1); s.piu(np.hypot(np.hypot(x, (z + 0.022) * 1.16) - 0.150, y - 1.990) - 0.0085, 0.002, 4)
    # l'occhio del petto: la palpebra di giada tirata indietro dagli uncini
    u, v = x, y - 1.772; m = _mandorla(u, v, 0.150, 0.076); fuori = corpo - 0.012
    s.piu(np.maximum(np.maximum(m - 0.046, np.abs(fuori) - 0.030), -z), 0.012, 0); s.piu(np.maximum(np.maximum(np.abs(m - 0.006) - 0.0125, np.abs(fuori - 0.018) - 0.026), -z), 0.003, 4)
    for b, su in ((-0.092, 1), (-0.034, 1), (0.034, 1), (0.092, 1), (-0.060, -1), (0.0, -1), (0.060, -1)):
        r_ = (0.150 ** 2 + 0.076 ** 2) / (2 * 0.076); orlo = (np.sqrt(r_ * r_ - b * b) - r_ + 0.076) * su; f = np.interp(1.772 + orlo, YY, RZ) + ZC
        s.piu(catena(p, *curva([(b * 0.98, 1.772 + orlo - 0.012 * su, f + 0.034), (b, 1.772 + orlo + 0.012 * su, f + 0.062), (b * 1.06, 1.772 + orlo + 0.044 * su, f + 0.042), (b * 1.12, 1.772 + orlo + 0.070 * su, f + 0.022)], [0.0065, 0.0085, 0.0080, 0.0050])), 0.002, 4)
    # sulla schiena, ricamato d'oro, un altro occhio aperto: anche di spalle fa la guardia
    v2 = y - 1.735; m2 = _mandorla(x, v2, 0.165, 0.078); ro = np.hypot(x, v2); rag = np.arctan2(x, v2); dietro = z + 0.05
    segno = np.minimum(np.abs(m2) - 0.0085, np.minimum(np.abs(ro - 0.056) - 0.0075, ro - 0.026)); raggi = np.maximum(np.abs(((rag / (2 * np.pi) * 14 + 0.5) % 1.0) - 0.5) * (2 * np.pi / 14) * ro - 0.0062, np.maximum(0.022 - m2, m2 - 0.060))
    s.piu(np.maximum(np.maximum(np.minimum(segno, raggi), np.abs(corpo - 0.022) - 0.012), dietro), 0.002, 4)
    # il vuoto
    s.scava(np.maximum(corpo + SP + 0.006, 1.47 - y - 0.07)); s.scava(np.maximum(np.maximum(m + 0.010, 0.02 - z), corpo - 0.06))
    s.scava(np.maximum(np.linalg.norm(q - V(0.310, 1.886, -0.086), axis=1) - 0.092, 0.225 - np.abs(x)))
    return s.fine(0.0022, 611 + st['seme'], 11.0)


MOCCOLI = ((0.300, 2.086, 0.150, 0.034), (0.380, 2.090, 0.085, 0.030), (0.590, 2.106, 0.185, 0.035), (0.815, 2.066, 0.105, 0.030))          # le candele sulla trave: dove, quanto alte, quanto grosse


def giogo(p, st):
    """La trave sulle spalle: legno laccato, ghiere e teste d'oro; sopra colano le candele, sotto pendono le lanterne."""
    s = Coccio(p); q = specchia(p); x, y, z = q.T
    trave, r = curva([(0.0, 2.030, -0.205), (0.30, 2.046, -0.200), (0.62, 2.070, -0.196), (0.86, 2.020, -0.196), (0.965, 1.950, -0.196)], [0.046, 0.047, 0.043, 0.036, 0.029])
    s.piu(catena(q, trave, r, 0.004) - 0.0016 * np.cos(x * 34) * np.cos(np.arctan2(y - 2.04, z + 0.2) * 6), 0, 3)
    for cx, cy, rr in ((0.115, 2.034, 0.054), (0.455, 2.058, 0.053), (0.715, 2.058, 0.049)):
        s.piu(np.maximum(np.hypot(y - cy, z + 0.200) - rr, np.abs(x - cx) - 0.017), 0.003, 4)
    s.piu(catena(q, *curva([(0.940, 1.975, -0.196), (1.000, 1.925, -0.196), (1.020, 1.985, -0.196), (0.985, 2.015, -0.196)], [0.035, 0.032, 0.023, 0.010]), 0.004), 0.006, 4)          # la testa a ricciolo
    for cx, cy in ((0.500, 2.030), (0.700, 2.030), (0.900, 1.968)):                                                                                                          # gli anelli da cui pendono
        s.piu(anello(q, (cx, cy - 0.036, -0.198), 0, 0.024, 0.0085), 0.002, 4)
    # le corde che lo legano alle spalle
    for dx in (-0.016, 0.016):
        s.piu(catena(q, *curva([(0.205 + dx, 2.075, -0.200), (0.212 + dx, 2.052, -0.110), (0.222 + dx, 1.990, 0.005), (0.226 + dx, 1.900, 0.085)], [0.0135, 0.0140, 0.0140, 0.0120]), 0.002) - 0.0025 * np.cos(z * 210 + y * 150), 0.004, 3)
    # la cera: colata lungo la trave, con le gocce, e i mozziconi
    for cx, cy, alto, rr in MOCCOLI:
        s.piu(np.maximum(np.hypot(x - cx, z + 0.200) - rr - 0.0025 * np.cos(np.arctan2(x - cx, z + 0.2) * 5 + y * 40), np.maximum(cy - 0.02 - y, y - cy - alto)), 0.006, 5)
        s.piu(ellissoide(q, (cx, cy - 0.012, -0.200), (0.066, 0.030, 0.062)), 0.012, 5)
        for b, giu in ((0.4, 0.085), (2.2, 0.060), (3.6, 0.105), (5.1, 0.070)):
            c0 = V(cx + 0.034 * np.sin(b), cy - 0.012, -0.200 + 0.050 * np.cos(b)); s.piu(catena(q, [tuple(c0), tuple(c0 + V(0.006 * np.sin(b), -giu * 0.6, 0.004 * np.cos(b))), tuple(c0 + V(0.006 * np.sin(b), -giu, 0.004 * np.cos(b)))], [0.0120, 0.0095, 0.0130]), 0.007, 5)
        s.piu(np.maximum(np.hypot(x - cx, z + 0.200) - 0.0045, np.abs(y - cy - alto - 0.008) - 0.012), 0.001, 3)
    return s.fine(0.0012, 621, 14.0)


def vita(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.016; corpo = ovale(p, (0, zc), 0.178, 0.142); fuori, vuoto = tappi(corpo, y, 1.330, 1.600, 0.13, 0.13, 0.018); s.piu(fuori, 0, 0); a = np.arctan2(x, z - zc)
    for i, (h, inc) in enumerate(((1.372, 0.016), (1.412, -0.022), (1.450, 0.010))):
        s.piu(np.hypot(np.maximum(np.abs(y - h - inc * np.sin(a + i)) - 0.011, 0), corpo - 0.007) - 0.0180 - 0.0035 * np.cos(a * 9 + (y - h) * 150 + i), 0.003, 1)
    s.scava(vuoto); return s.fine(0.0018, 631 + st['seme'], 13.0)


def _chiave(p, c, lungo, giro_, dente):
    """Una chiave antica: anello, stelo, e i denti che cambiano da una all'altra. Pende dal suo anello."""
    w = (p - V(*c)) @ giro(2, giro_); x, y, z = w.T
    d = np.maximum(np.abs(np.hypot(x, y + 0.034) - 0.030) - 0.0085, np.abs(z) - 0.0100); d = np.minimum(d, np.maximum(np.hypot(x, z) - 0.0110, np.maximum(-lungo - y, y + 0.058)))
    for k in range(3):
        if dente >> k & 1:
            d = np.minimum(d, np.maximum(np.maximum(np.abs(x - 0.030) - 0.028, np.abs(y + lungo - 0.014 - 0.030 * k) - 0.0105), np.abs(z) - 0.0090))
    return np.minimum(d, np.maximum(np.hypot(x, z) - 0.0170, np.abs(y + 0.074) - 0.0090))


def bacino(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.036; corpo = ovale(p, (0, zc), np.interp(y, [1.10, 1.20, 1.32, 1.42], [0.160, 0.208, 0.206, 0.188]), np.interp(y, [1.10, 1.20, 1.32, 1.42], [0.128, 0.162, 0.162, 0.148]))
    fuori, vuoto = tappi(corpo, y, 1.120, 1.412, 0.07, 0.13, 0.018); s.piu(fuori, 0, 1); a = np.arctan2(x, z - zc)
    s.piu(np.maximum(np.abs(corpo - 0.014) - 0.016, np.abs(y - 1.356 + 0.014 * np.cos(a)) - 0.034), 0.004, 3)                                                                 # la cintura
    for h in (-0.030, 0.030):
        s.piu(np.maximum(np.abs(corpo - 0.022) - 0.012, np.abs(y - 1.356 - h + 0.014 * np.cos(a)) - 0.0075), 0.002, 4)
    m = _mandorla(x, y - 1.342, 0.082, 0.044); s.piu(np.maximum(m - 0.010, np.abs(z - 0.158) - 0.022), 0.004, 4); s.scava(np.maximum(m + 0.012, 0.140 - z))                     # la fibbia, un occhio anche lei
    # il grembiule di tessere davanti e il telo di seta dietro
    for dz, giu, largo, mat in ((0.158, 0.700, 0.118, 0), (-0.236, 0.560, 0.150, 1)):
        k = np.clip(1.34 - y, 0, 1); v = z - dz - 0.16 * k * np.sign(dz) - (0.0085 * np.cos(x * 56 + 1.1) if mat else 0.0); l = largo + 0.075 * k; sotto = giu + (0.030 * np.abs(np.sin(x * 21)) if mat else 0.055 * np.abs(x) / 0.15)
        telo = np.maximum(np.maximum(np.abs(v) - 0.0175, np.abs(x) - l), np.maximum(sotto - y, y - 1.345)); s.piu(telo, 0.004, mat)
        s.piu(np.maximum(np.maximum(np.abs(v) - 0.0235, np.minimum(np.abs(np.abs(x) - l + 0.010), np.abs(y - sotto - 0.012)) - 0.0115), np.maximum(np.abs(x) - l - 0.002, np.maximum(sotto - 0.002 - y, y - 1.335))), 0.002, 4)
    # il mazzo delle chiavi, sul fianco sinistro: un cerchio d'oro grande e cinque chiavi, ognuna coi suoi denti
    c = V(0.286, 1.222, 0.052); w = (p - c) @ giro(1, 72); s.piu(np.hypot(np.hypot(w[:, 0], w[:, 1]) - 0.086, w[:, 2]) - 0.0120, 0.003, 4); s.piu(catena(p, [(0.246, 1.356, 0.046), (0.272, 1.334, 0.050), (0.286, 1.306, 0.052)], [0.018, 0.015, 0.013]), 0.004, 3)
    for i, (gz, lungo, gr, dente) in enumerate(((-0.066, 0.270, -10, 5), (-0.033, 0.340, -4, 3), (0.002, 0.300, 2, 7), (0.037, 0.360, 7, 6), (0.070, 0.250, 13, 5))):
        o = p - V(0.290 + 0.006 * (i % 2), 1.222 - np.sqrt(max(0.0, 0.086 ** 2 - gz * gz)), 0.052 + gz); s.piu(_chiave(np.stack([o[:, 2], o[:, 1], o[:, 0]], 1), (0, 0.036, 0), lungo, -gr, dente), 0.0015, 4)
    s.scava(vuoto); return s.fine(0.0014, 641 + st['seme'], 13.0)


def coscia(p, st):
    """La gamba di giada, e il mezzo lembo della veste che si apre davanti."""
    s = Coccio(p); x, y, z = p.T; hx, hz = 0.150, -0.047; ro = np.hypot(x - hx, z - hz)
    r = np.interp(y, [0.66, 0.76, 0.90, 1.05, 1.18, 1.25], [0.078, 0.086, 0.102, 0.116, 0.114, 0.074]); fuori, vuoto = tappi(ro - r, y, 0.690, 1.236, 0.072, 0.0, 0.018); s.piu(fuori, 0, 0)
    zc = -0.044; a = np.arctan2(x, z - zc); k = np.clip((1.30 - y) / 0.62, 0, 1.2); giu = 0.600 + 0.020 * np.cos(a * 13) - 0.050 * liscio(0.4, -0.8, np.cos(a))
    falda = ovale(p, (0, zc), 0.232 + 0.128 * k, 0.192 + 0.140 * k) - _seta(a, y, 15, 3.0 + st['seme'], 0.016) * (0.35 + 0.65 * k); dentro_ = 0.030 + 0.030 * k - x; aperta = np.where(z > zc, 0.105 + 0.075 * k - x, -1.0); dentro_ = np.maximum(dentro_, aperta)
    s.piu(np.maximum(np.maximum(falda, np.maximum(giu - y, y - 1.290)), dentro_), 0.003, 1)
    s.piu(np.maximum(np.maximum(np.abs(falda - 0.001) - 0.0085, np.minimum(np.abs(y - giu - 0.020) - 0.0150, np.abs(dentro_ + 0.012) - 0.0100)), np.maximum(np.maximum(giu - 0.002 - y, y - 1.270), dentro_)), 0.002, 4)
    s.meno(np.maximum(np.maximum(falda + 0.022, dentro_ + 0.024), y - giu - 0.060), 0.004)
    for h, sfasa, alza in ((1.215, 0.0, 0.034), (1.105, 0.5, 0.020)):                                          # due file di lastre di giada sul fianco, orlate d'oro
        u = (a / (2 * np.pi) * 11 + sfasa) % 1.0 * 2 - 1; g = falda - alza - 0.13 * (h + 0.06 - y); sotto = h - 0.062 + 0.026 * u * u; lato = np.maximum(0.055 - x, -0.72 - np.cos(a - 1.62))
        s.piu(np.maximum(np.maximum(np.maximum(g, falda * -1 - 0.004), np.maximum(sotto - y, y - h - 0.075)), np.maximum(lato, 0.010 - (1 - np.abs(u)) * 0.09)), 0.002, 0)
        s.piu(np.maximum(np.maximum(np.maximum(np.abs(g - 0.001) - 0.0095, np.abs(y - sotto - 0.010) - 0.0100), lato), 0.010 - (1 - np.abs(u)) * 0.09), 0.002, 4)
    s.scava(vuoto); return s.fine(0.0018, 651 + st['seme'], 13.0)


def stinco(p, st):
    s = Coccio(p); u, w, l = _lungo_stinco(p); ro = np.linalg.norm(w, axis=1); an = np.arctan2(w[:, 0], w[:, 2])
    r = np.interp(u, [-0.08, 0.0, 0.07, 0.17, 0.30, 0.44, 0.55, 0.60], [0.076, 0.090, 0.094, 0.104, 0.090, 0.074, 0.072, 0.082]); fuori, vuoto = tappi(ro - r, u, -0.020, 0.585, 0.075, 0.045, 0.017); s.piu(fuori, 0, 0)
    for h in (0.075, 0.530):
        s.piu(np.maximum(np.abs(ro - r - 0.004) - 0.0125, np.abs(u - h) - 0.0125), 0.003, 4)
    q = specchia(p - GINOCCHIO); s.piu(ellissoide(q, (0, 0.006, 0.066), (0.078, 0.084, 0.048)), 0.010, 0); m = _mandorla(q[:, 0], q[:, 1] - 0.006, 0.056, 0.030); s.piu(np.maximum(np.abs(m) - 0.0095, np.abs(q[:, 2] - 0.102) - 0.018), 0.003, 4); s.scava(np.maximum(m + 0.0135, 0.080 - q[:, 2]))
    s.scava(vuoto); return s.fine(0.0016, 661 + st['seme'], 13.0)


def piede(p, st):
    s = Coccio(p); x, y, z = p.T; c = CAVIGLIA
    s.piu(ellissoide(p, (0.148, 0.066, -0.078), (0.066, 0.066, 0.080))); s.piu(ellissoide(p, (0.158, 0.050, 0.030), (0.070, 0.050, 0.100)), 0.030)
    s.piu(catena(p, *curva([(0.160, 0.046, 0.080), (0.162, 0.052, 0.134), (0.162, 0.092, 0.166), (0.162, 0.122, 0.142)], [0.0460, 0.0320, 0.0190, 0.0080]), 0.004), 0.016)
    h = np.hypot(x - c[0], (z - c[2]) * 0.95); s.piu(np.maximum(h - np.interp(y, [0.04, 0.11, 0.20], [0.066, 0.070, 0.086]), fra(p, 0.03, 0.196)), 0.020); s.piu(np.maximum(np.abs(h - 0.088) - 0.012, np.abs(y - 0.184) - 0.013), 0.003, 4)
    s.piu(np.maximum(np.abs(s.d) - 0.007, np.abs(y - 0.020) - 0.012), 0.002, 4); s.d = np.maximum(s.d, 0.004 - y)
    s.scava(np.maximum(h - np.interp(y, [0.12, 0.196], [0.052, 0.072]), 0.126 - y)); return s.fine(0.0014, 671 + st['seme'], 13.0)


def braccio(p, st):
    """Tre lastre grandi di giada orlate d'oro, una sull'altra; sotto, la manica."""
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.088; ro = np.hypot(h, f); an = np.arctan2(f, h)
    r = np.interp(x, [0.24, 0.32, 0.45, 0.60], [0.086, 0.096, 0.088, 0.078]); fuori, vuoto = tappi(ro - r, x, 0.268, 0.590, 0.05, 0.075, 0.017); s.piu(fuori, 0, 0)
    manica = ro - np.interp(x, [0.20, 0.30, 0.42, 0.56], [0.100, 0.120, 0.122, 0.134]) - _seta(an, x, 9, 4.0, 0.0080) * liscio(0.28, 0.44, x); orlo = 0.545 + 0.014 * np.cos(an * 3)
    s.piu(np.maximum(manica, np.maximum(0.225 - x, x - orlo)), 0.003, 1); s.meno(np.maximum(np.maximum(manica + 0.020, orlo - 0.040 - x), 0.090 - ro), 0.004)
    for i in range(4):
        x0 = 0.186 + 0.074 * i; g = ro - 0.206 + 0.017 * i - 0.17 * (x - x0); giro_ = -0.34 - np.cos(an); fine_ = x0 + 0.106 - 0.022 * np.cos(an * 2) ** 2
        s.piu(np.maximum(np.maximum(g, np.maximum(x0 - x, x - fine_)), giro_), 0.003, 0); s.piu(np.maximum(np.maximum(np.abs(g - 0.001) - 0.0115, np.abs(x - fine_ + 0.010) - 0.0105), giro_), 0.002, 4)
    s.piu(np.maximum(np.maximum(np.abs(ro - 0.204) - 0.018, np.abs(x - 0.192) - 0.016), -0.34 - np.cos(an)), 0.003, 4)
    s.scava(np.maximum(vuoto, 0.255 - x)); return s.fine(0.0018, 681 + st['seme'], 13.0)


def avambraccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; ro = np.hypot(h, f); an = np.arctan2(f, h)
    r = np.interp(x, [0.55, 0.60, 0.68, 0.78, 0.86, 0.90, 0.93], [0.092, 0.094, 0.092, 0.080, 0.068, 0.066, 0.072]); fuori, vuoto = tappi(ro - r, x, 0.566, 0.916, 0.080, 0.045, 0.017); s.piu(fuori, 0, 0)
    for u in (0.612, 0.862):
        s.piu(np.maximum(np.abs(ro - r - 0.004) - 0.0130, np.abs(x - u) - 0.0170), 0.003, 4)
    m = _mandorla(x - 0.738, f, 0.074, 0.036); s.piu(np.maximum(np.maximum(np.abs(m) - 0.0090, -h), np.abs(ro - r - 0.004) - 0.0140), 0.003, 4); s.scava(np.maximum(np.maximum(m + 0.0130, 0.03 - h), ro - r - 0.03))          # un occhio anche sul dorso del bracciale
    s.scava(vuoto); return s.fine(0.0016, 691 + st['seme'], 13.0)


def collo(p, st):
    s = Coccio(p); x, y, z = p.T; d = ovale(p, (0, -0.036), 0.078, 0.076); fuori, vuoto = tappi(d, y, 1.945, 2.130, 0.06, 0.06, 0.017); s.piu(fuori, 0, 0)
    for h in (1.985, 2.030, 2.075):
        s.piu(np.maximum(np.abs(d - 0.004) - 0.0110, np.abs(y - h) - 0.0080), 0.003, 4)
    s.scava(vuoto); return s.fine(0.0010, 695, 13.0)


# ------------------------------------------------------------------ la testa
CANDELE = ((0.000, 0.000, 0.300, 0.036), (0.066, 0.020, 0.205, 0.031), (-0.062, 0.034, 0.170, 0.030), (0.030, -0.070, 0.225, 0.030), (-0.046, -0.058, 0.145, 0.032), (0.010, 0.076, 0.120, 0.027), (0.104, -0.036, 0.110, 0.026), (-0.108, -0.012, 0.095, 0.026))


def maschera(p, st):
    """La maschera funebre di giada bianca: un volto severo e quieto, la bocca cucita d'oro. Le palpebre le tengono aperte i fili tesi fino alla fascia sulla fronte e, sotto,
    due lacrime d'oro che fanno da peso."""
    w = _capo(p); q = specchia(w); x, y, z = w.T; sc = lambda d: d * SCALA_T; s = Coccio(p); v = _volto(w, Pezzi()); s.d = sc(np.maximum(v.d, y - 0.084)); s.m = np.zeros(len(p))
    # la fascia d'oro sulla fronte, le orecchie coi pendenti
    s.piu(sc(np.maximum(np.abs(ellissoide(w, (0, 0.022, -0.012), (0.0855, 0.1085, 0.1015))) - 0.0060, np.abs(y - 0.062 + 0.10 * np.clip(-z, 0, 1)) - 0.0100)), 0.003, 4)
    s.piu(sc(np.maximum(np.abs(np.hypot(q[:, 1] + 0.052, z + 0.004) - 0.017) - 0.0046, np.abs(q[:, 0] - 0.090) - 0.0050)), 0.002, 4); s.piu(sc(catena(q, [(0.090, -0.069, -0.004), (0.090, -0.098, -0.004)], [0.0050, 0.0105])), 0.002, 4)
    # gli occhi: il taglio di un uomo, ma aperto più di quanto un uomo possa
    cx, cy = 0.0355, 0.0110; ex = q[:, 0] - cx; m = _mandorla(ex, y - cy - 0.14 * ex, 0.0250, 0.0138); k = z - 0.082
    s.piu(sc(np.maximum(m - 0.0075, np.abs(k) - 0.013)), 0.007, 0); s.piu(sc(np.maximum(np.abs(m - 0.0010) - 0.0029, np.abs(k - 0.006) - 0.0130)), 0.0015, 4)
    for b in (-0.0125, 0.0030, 0.0180):                                  # i fili: dall'orlo della palpebra, sopra l'arcata, fino alla fascia
        ey = cy + 0.0138 * (1 - (b / 0.0250) ** 2) + 0.14 * b; zf = 0.0985 - 9.0 * (cx + b - 0.012) ** 2; e2 = cx + b * 1.16; e3 = cx + b * 1.34
        s.piu(sc(catena(q, *curva([(cx + b, ey - 0.0015, zf - 0.002), (cx + b, ey + 0.0060, zf + 0.0080), (e2, 0.0440, zf + 0.0030), (e3, 0.0600, 0.0905 - 9.0 * e3 * e3)], [0.0029, 0.0032, 0.0028, 0.0030]))), 0.001, 4)
    for b, giu in ((-0.0085, 0.0270), (0.0105, 0.0185)):                 # le lacrime
        ey = cy - 0.0138 * (1 - (b / 0.0250) ** 2) + 0.14 * b; zf = 0.0965 - 6.0 * (cx + b - 0.012) ** 2; s.piu(sc(catena(q, *curva([(cx + b, ey + 0.0015, zf - 0.003), (cx + b, ey - 0.0050, zf + 0.0030), (cx + b, ey - giu, zf - 0.0015)], [0.0028, 0.0028, 0.0024]))), 0.001, 4)
        s.piu(sc(ellissoide(q, (cx + b, ey - giu - 0.0040, zf - 0.0005), (0.0054, 0.0082, 0.0058))), 0.001, 4)
    s.piu(sc(catena(q, *curva([(0.0, -0.0590, 0.1062), (0.0150, -0.0580, 0.1020), (0.0330, -0.0655, 0.0890)], [0.0072, 0.0068, 0.0030]), 0.002)), 0.004, 0); s.piu(sc(catena(q, *curva([(0.0, -0.0750, 0.1035), (0.0150, -0.0735, 0.0990), (0.0310, -0.0675, 0.0890)], [0.0086, 0.0074, 0.0030]), 0.002)), 0.004, 0)          # labbra piene, chiuse
    for b, storto in ((-0.0190, 0.0050), (0.0015, -0.0045), (0.0205, 0.0035)):                    # tre punti di filo d'oro, dati in fretta
        s.piu(sc(capsula(w, V(b - storto, -0.0545, 0.1130 - 17 * b * b), V(b + storto, -0.0785, 0.1105 - 17 * b * b), 0.0025, 0.0025)), 0.001, 4)
    s.scava(sc(np.maximum(m + 0.0030, 0.045 - z))); s.scava(sc(np.linalg.norm(w - V(0, -0.006, -0.006), axis=1) - 0.060)); s.meno(sc(z + 0.045 + 0.0), 0.002); s.scava(sc(np.maximum(np.hypot(x, y + 0.006) - 0.058, z - 0.02)))
    return s.fine(0.0006, 700, 14.0)


def testa(p, st):
    """Al posto dei capelli mille anni di cera: strati sopra strati, ognuno fermo dove quello prima era già freddo, e in cima le candele."""
    w = _capo(p); x, y, z = w.T; sc = lambda d: d * SCALA_T; s = Coccio(p); an = np.arctan2(x, z + 0.012); fronte = np.cos(an)
    base = 0.066 - 0.040 * liscio(0.55, -0.35, fronte); guscio = ellissoide(w, (0, 0.036, -0.014), (0.0965, 0.1070, 0.1105))
    for k in range(4):
        onda = base + 0.021 * k + 0.0080 * np.cos(an * 3 + k * 2.1) + 0.0050 * np.cos(an * 7 + k * 1.3) - 0.004; s.piu(sc(np.maximum(guscio - 0.0042 * k, onda - y)), 0.005, 5)
    dado = np.random.default_rng(29); giri = []
    for i in range(24):
        b = 2 * np.pi * (i + dado.uniform(-0.42, 0.42)) / 24; dietro = 0.5 - 0.5 * np.cos(b); caso = dado.random()
        if np.cos(b) > 0.62: continue                                     # davanti se ne scelgono poche, che non coprano gli occhi
        giri.append((b, 0.035 + 0.060 * caso + 0.150 * dietro * dado.random() ** 1.4, 0.0072 + 0.0105 * dado.random() ** 1.7))
    giri += [(0.05, 0.048, 0.0088), (-0.24, 0.016, 0.0074), (0.30, 0.021, 0.0080), (0.50, 0.013, 0.0070), (-0.52, 0.019, 0.0082), (-0.80, 0.142, 0.0128), (0.86, 0.088, 0.0108), (1.10, 0.168, 0.0125), (-1.16, 0.060, 0.0092)]
    for b, lungo, rr in giri:
        dietro = 0.5 - 0.5 * np.cos(b); su = 0.066 - 0.040 * float(liscio(0.55, -0.35, np.cos(np.array([b])))[0]); fuori = V(np.sin(b), 0, np.cos(b)); c0 = V(0, su + 0.016, -0.014) + fuori * V(0.0935, 0, 0.1075)
        k1 = c0 + fuori * (0.004 + 0.012 * dietro) - V(0, lungo * 0.5, 0); k2 = c0 + fuori * (0.000 + 0.018 * dietro) - V(0, lungo, 0)
        s.piu(sc(catena(w, *curva([tuple(c0 + V(0, 0.034, 0) - fuori * 0.013), tuple(c0), tuple(k1), tuple(k2)], [rr * 1.5, rr * 1.15, rr * 0.72, rr * 1.22], 3), 0.004)), 0.012, 5)
    for i in range(9):                                                                                  # sotto, un secondo strato chiude la nuca
        b = np.pi + (i - 4) * 0.30; c0 = V(0.080 * np.sin(b), 0.030, -0.014 + 0.093 * np.cos(b)); giu = 0.130 + 0.045 * (i * 5 % 3) / 2; s.piu(sc(catena(w, [tuple(c0), tuple(c0 - V(0, giu, 0))], [0.0200, 0.0150], 0.004)), 0.012, 5)
    s.scava(sc(np.linalg.norm(w - V(0, -0.004, -0.012), axis=1) - 0.066)); s.scava(np.maximum(np.hypot(p[:, 0], p[:, 2] + 0.030) - 0.066, p[:, 1] - CRANIO[1] + 0.085))
    for cx, cz, alto, rr in CANDELE:
        o = p - V(cx, CRANIO[1] + 0.150, -0.030 + cz); ro = np.hypot(o[:, 0] - 0.10 * o[:, 1] * np.sign(cx) * (abs(cx) > 0.02), o[:, 2]); al = np.arctan2(o[:, 0], o[:, 2])
        s.piu(np.maximum(ro - rr - 0.0035 * np.cos(al * 5 + cx * 90) * liscio(alto, 0, o[:, 1]) + 0.012 * np.clip(o[:, 1], 0, 1), np.maximum(-0.06 - o[:, 1], o[:, 1] - alto)), 0.012, 5)
        for j in range(3):                                                                              # le colate lungo la candela
            b = cx * 60 + j * 2.1; g = 0.35 + 0.22 * j; c0 = V(cx + (rr + 0.001) * np.sin(b), CRANIO[1] + 0.150 + alto * 0.96, -0.030 + cz + (rr + 0.001) * np.cos(b)); s.piu(catena(p, [tuple(c0), tuple(c0 - V(0, alto * g, 0))], [0.0075, 0.0105]), 0.006, 5)
        s.piu(np.maximum(ro - 0.0050, np.abs(o[:, 1] - alto - 0.008) - 0.012), 0.001, 3)
    return s.fine(0.0010, 701, 14.0)


# ------------------------------------------------------------------ le lanterne e il pastorale
def _lanterna(p, s, apo, mezza, sp=1.0):
    """Una lanterna a sei facce col tetto dalle punte all'insù, centrata nell'origine. `apo`: dal centro alle pareti. Le pareti di carta si accendono dopo (`_accendi`)."""
    x, y, z = p.T; an = np.arctan2(x, z); set_ = np.round(an / (np.pi / 3)) * (np.pi / 3); u = x * np.cos(set_) - z * np.sin(set_); v = x * np.sin(set_) + z * np.cos(set_); mezzo_lato = apo * 0.57735
    esa = v - apo; angolo = (np.abs(u) - mezzo_lato)
    s.piu(np.maximum(esa + 0.010 * sp, np.abs(y) - mezza), 0, 5)                                         # il corpo pieno, che poi diventa luce
    s.piu(np.maximum(np.maximum(np.hypot(angolo * 0.9, np.maximum(np.abs(v - apo) - 0.002, 0)) - 0.0105 * sp, np.abs(y) - mezza), -v), 0.002, 4)          # i montanti
    for h in (-mezza, mezza):
        s.piu(np.maximum(np.abs(y - h) - 0.0120 * sp, esa - 0.010 * sp), 0.002, 4)
    # (l'occhio su ogni faccia è dipinto a inchiostro sulla carta: capo_shen.gdshader)
    # il tetto: scende e poi si rialza sugli angoli
    t = np.clip(v / apo, 0, 1.6); su = mezza + 0.010 * sp + apo * (0.62 * np.clip(1.32 - t, 0, 2) ** 1.6 + 0.30 * np.clip(np.abs(u) / mezzo_lato - 0.55, 0, 1) ** 2 * liscio(0.7, 1.3, t))
    s.piu(np.maximum(np.abs(y - su + 0.010 * sp) - 0.0130 * sp, v - apo * 1.34), 0.002, 3); s.piu(np.maximum(np.maximum(np.abs(y - su - 0.002) - 0.0130 * sp, np.abs(v - apo * 1.30) - 0.0090 * sp), v - apo * 1.36), 0.002, 4)
    cima = mezza + apo * 0.62 * 1.32 ** 1.6; s.piu(np.linalg.norm(p - V(0, cima + 0.006, 0), axis=1) - apo * 0.20, 0.004, 4)
    s.piu(np.maximum(np.hypot(x, z) - np.interp(y, [-mezza - apo * 0.42, -mezza - apo * 0.10, -mezza], [apo * 0.10, apo * 0.55, apo * 0.86]), np.maximum(-mezza - apo * 0.42 - y, y + mezza)), 0.003, 4)
    return cima


def _accendi(p, d, e, apo, mezza):
    """Le pareti di carta diventano luce, fra un montante e l'altro."""
    x, y, z = p.T; an = np.arctan2(x, z); set_ = np.round(an / (np.pi / 3)) * (np.pi / 3); v = x * np.sin(set_) + z * np.cos(set_); carta = np.maximum(np.maximum(v - apo + 0.0060, np.abs(y) - mezza + 0.004), apo * 0.5 - v); q = (carta < d + 0.0004)
    e['brace'] = np.where(q | ((e['m'] == 5) & (np.abs(y) < mezza)), 1.0, e['brace']); return np.minimum(d, carta), e


def lanterna(p, st):
    """Quella che pende dal giogo: la catenella, il tetto, la luce, la nappa."""
    s = Coccio(p); apo, mezza = 0.092, 0.105; cima = _lanterna(p, s, apo, mezza); x, y, z = p.T
    for i in range(3):
        c = V(0, cima + 0.040 + 0.040 * i, 0); s.piu(anello(p, tuple(c), 2 if i % 2 else 0, 0.0185, 0.0062), 0.001, 4)
    s.piu(np.maximum(np.hypot(x, z) - np.interp(y, [-0.285, -0.200, -0.150], [0.026, 0.016, 0.012]) - 0.002 * np.cos(np.arctan2(x, z) * 9), np.maximum(-0.285 - y, y + 0.140)), 0.002, 1); s.piu(np.linalg.norm(p - V(0, -0.168, 0), axis=1) - 0.0175, 0.002, 4)
    d, e = s.fine(0.0, 0); return _accendi(p, d, e, apo, mezza)


def pastorale(p, st):
    """Il bastone del custode: ferro nero, ghiere d'oro, in cima una voluta come un germoglio di felce, e la lanterna più grande della Cripta."""
    s = Coccio(p); x, y, z = p.T; _asta(p, s, -1.08, 1.78, 0.0230)
    t = np.linspace(0, 1, 30); g = np.pi - 7.6 * t; rr = 0.215 * (1 - 0.72 * t ** 1.25); s.piu(catena(p, [(0.0, 1.80 + np.sin(b) * k, 0.215 + np.cos(b) * k) for b, k in zip(g, rr)], list(0.0265 - 0.0120 * t), 0.002), 0.006, 3)
    for k in (3, 6, 9, 12, 15):                                                                         # le foglioline lungo il germoglio
        b, r_ = g[k], rr[k]; c = V(0, 1.80 + np.sin(b) * r_, 0.215 + np.cos(b) * r_); n = V(0, np.sin(b), np.cos(b)); s.piu(catena(p, *curva([tuple(c), tuple(c + n * 0.045 + V(0, 0.012, 0)), tuple(c + n * 0.075 + V(0, 0.034, 0))], [0.0170, 0.0120, 0.0040])), 0.006, 4)
    for h, r_, a in ((1.700, 0.038, 0.030), (1.560, 0.033, 0.012), (0.780, 0.034, 0.016), (-0.200, 0.032, 0.014), (-0.860, 0.036, 0.022)):
        s.piu(np.maximum(np.hypot(x, z) - r_, np.abs(y - h) - a), 0.004, 4)
    s.piu(anello(p, tuple(GANCIO + V(0, 0.030, 0)), 0, 0.026, 0.0090), 0.003, 4); return s.fine(0.0008, 721, 16.0)


GANCIO = V(0.0, 1.640, 0.385)                                  # da dove pende la lanterna grande (Capi._insonne usa gli stessi numeri)


def aureola(p, st):
    """Dietro il capo: due cerchi, nove cornici a mandorla per nove occhi, e fuori i raggi. Guarda +Z, il centro nell'origine."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, y)
    s.piu(np.hypot(ro - 0.330, z) - 0.0125, 0, 4); s.piu(np.hypot(ro - 0.545, z * 1.2) - 0.0110 - 0.0025 * np.cos(np.arctan2(x, y) * 54), 0, 4)
    for k in range(9):
        a = (k - 4.0) * 0.56; g = V(np.sin(a), np.cos(a), 0); u = x * g[1] - y * g[0]; v = x * g[0] + y * g[1] - 0.440; gr = 1.32 if k == 4 else 1.0
        m = _mandorla(u, v, 0.092 * gr, 0.052 * gr); s.piu(np.maximum(np.abs(m - 0.004) - 0.0105, np.abs(z) - 0.0150), 0.004, 4)
        for b in (-0.045, 0.0, 0.045):                         # gli uncini che tengono su le palpebre
            s.piu(capsula(np.stack([u, v, z], 1), V(b * gr, 0.052 * gr * (1 - (b / 0.10) ** 2), 0.004), V(b * 1.25 * gr, 0.052 * gr + 0.036, 0.0), 0.0085, 0.0060), 0.002, 4)
        fuori = v - 0.105; s.piu(np.maximum(np.maximum(np.abs(u) - 0.026 * gr * np.clip(1 - fuori / (0.165 * gr), 0, 1) ** 0.8, np.abs(z) - 0.0100 * np.clip(1.2 - fuori / 0.18, 0.3, 1)), np.maximum(-fuori, fuori - 0.165 * gr)), 0.002, 4)
        if k < 8:                                              # fra un occhio e l'altro, una fiammella di ferro
            a2 = a + 0.28; h = V(np.sin(a2), np.cos(a2), 0); u2 = x * h[1] - y * h[0]; v2 = x * h[0] + y * h[1] - 0.545; s.piu(np.maximum(np.maximum(np.abs(u2) - 0.0135 * np.clip(1 - v2 / 0.075, 0, 1), np.abs(z) - 0.0080), np.maximum(-v2, v2 - 0.075)), 0.002, 3)
    s.piu(catena(p, [(0, -0.330, 0), (0, -0.420, 0.010), (0, -0.470, 0.060)], [0.0170, 0.0190, 0.0150]), 0.006, 3)          # il ferro che la regge alla nuca
    return s.fine(0.0006, 731, 16.0)


def punte():
    """Dove bruciano le fiammelle, nella posa ferma: in testa e sul giogo (metà). Le stesse di capo_shen.gdshader e di Capi._insonne."""
    return ([(round(cx + 0.10 * alto * np.sign(cx) * (abs(cx) > 0.02), 3), round(CRANIO[1] + 0.150 + alto + 0.016, 3), round(-0.030 + cz, 3)) for cx, cz, alto, rr in CANDELE],
            [(cx, round(cy + alto + 0.016, 3), -0.200) for cx, cy, alto, rr in MOCCOLI])


FIGURE = {'shen_1': {'fam': 'shen', 'seme': 0, 'testa': testa}}
PARTI = {'shen': {
    'busto': (0, 'chest', busto, (-0.39, 1.37, -0.33), (0.39, 2.03, 0.34), 0.0068, 6600, False),
    'giogo': (9, 'chest', giogo, (-1.07, 1.84, -0.29), (1.07, 2.32, 0.13), 0.0070, 5200, False),
    'vita': (6, 'spine', vita, (-0.25, 1.30, -0.21), (0.25, 1.63, 0.18), 0.0085, 700, False),
    'bacino': (3, 'hips', bacino, (-0.36, 0.52, -0.46), (0.37, 1.45, 0.36), 0.0074, 6400, False),
    'coscia': (2, 'thigh_L', coscia, (-0.03, 0.51, -0.46), (0.48, 1.34, 0.36), 0.0080, 3000, True),
    'stinco': (7, 'shin_L', stinco, (-0.01, 0.08, -0.29), (0.31, 0.88, 0.17), 0.0070, 1300, True),
    'piede': (7, 'foot_L', piede, (0.03, -0.03, -0.24), (0.28, 0.24, 0.24), 0.0068, 700, True),
    'braccio': (1, 'upper_arm_L', braccio, (0.14, 1.64, -0.34), (0.66, 2.16, 0.17), 0.0074, 2400, True),
    'avambraccio': (4, 'forearm_L', avambraccio, (0.52, 1.75, -0.24), (0.95, 2.04, 0.06), 0.0062, 1300, True),
    'collo': (6, 'neck', collo, (-0.13, 1.92, -0.16), (0.13, 2.16, 0.10), 0.0075, 300, False),
    'maschera': (8, 'head', maschera, (-0.150, 2.030, -0.085), (0.150, 2.335, 0.176), 0.0036, 5200, False),
    'testa': (8, 'head', None, (-0.24, 1.88, -0.29), (0.24, 2.74, 0.24), 0.0054, 9000, False),
    'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
}}
ARMI = {
    'arma_pastorale': (pastorale, (-0.10, -1.12, -0.10), (0.10, 2.12, 0.52), 0.0080, 2600),
    'lanterna_shen': (lanterna, (-0.15, -0.31, -0.15), (0.15, 0.37, 0.15), 0.0050, 2200),
    'aureola_shen': (aureola, (-0.80, -0.62, -0.05), (0.80, 0.86, 0.10), 0.0062, 4200),
}
TINTE = {n: ((0.20, 0.42, 0.33), (0.22, 0.10, 0.36), (0.20, 0.42, 0.33), (0.075, 0.060, 0.070), (0.62, 0.45, 0.16), (0.72, 0.64, 0.46), (1.7, 0.75, 3.0)) for n in ('shen', 'arma_pastorale', 'lanterna_shen', 'aureola_shen')}
