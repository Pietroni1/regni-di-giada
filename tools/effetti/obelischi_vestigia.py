"""Il mucchio dei giuramenti (obelisco_cenere) e lo schienale del trono (obelisco_trono): le Vestigia.
(Gli attrezzi sono in obelischi_attrezzi.py, il montaggio in obelischi.py.)"""
from obelischi_attrezzi import *  # noqa: F401, F403
from obelischi_attrezzi import _verso
from rovine import simbolo  # il segno del regno: lo stesso del trono grande


# ------------------------------------------------------------------ il mucchio dei giuramenti
# le tavole scritte, spezzate e incastrate: centro, da che parte guardano, quanto pendono indietro (meno = verso il mucchio), quanto sono storte, mezze misure, quale angolo manca (destra, su) e quanto
TAVOLE = [dict(zip(("c", "yaw", "giu", "storta", "m", "manca", "quanto"), q)) for q in (
    ((0.02, 2.70, -0.62), 180, -5, 2, (0.68, 3.05, 0.150), (1, 1), 0.42), ((-0.76, 2.20, -0.04), -74, -10, -6, (0.58, 2.50, 0.140), (1, 1), 0.55), ((0.74, 1.90, -0.06), 78, -13, 7, (0.56, 2.25, 0.140), (-1, 1), 0.40),
    ((-0.50, 1.45, 0.66), -20, -12, 5, (0.41, 1.72, 0.125), (-1, 1), 0.34), ((0.52, 1.22, 0.70), 24, -14, -6, (0.41, 1.48, 0.125), (1, 1), 0.46), ((0.14, 5.22, -0.30), 14, -4, 13, (0.47, 1.36, 0.130), (1, 1), 0.52),
    ((-0.46, 4.50, -0.14), -36, -6, -17, (0.35, 1.08, 0.115), (-1, 1), 0.30), ((0.50, 4.12, 0.00), 46, -10, 19, (0.35, 1.02, 0.115), (1, 1), 0.36), ((0.02, 3.66, 0.46), 4, -20, -9, (0.38, 0.62, 0.110), (-1, -1), 0.24),
    ((-1.12, 0.42, 0.74), -48, 48, 12, (0.37, 0.62, 0.105), (1, 1), 0.30), ((1.18, 0.36, 0.62), 62, 55, -9, (0.35, 0.58, 0.105), (-1, 1), 0.28), ((0.88, 0.46, -1.06), 140, 40, 14, (0.38, 0.66, 0.110), (1, 1), 0.36), ((-0.82, 0.50, -1.10), 215, 38, -12, (0.37, 0.70, 0.110), (-1, 1), 0.32),
    ((0.10, 0.20, 1.44), 8, 66, 20, (0.31, 0.46, 0.095), (1, 1), 0.26))]
for _t in TAVOLE:
    _t["R"] = giro(1, _t["yaw"]) @ giro(0, _t["giu"]) @ giro(2, _t["storta"])
# chi giurava alzava la mano: sono rimaste le mani, e le dita no
BRACCIA = (((-0.02, 3.15, 0.18), (-0.12, 4.10, 0.86), (-0.06, 1, 0.30), (0.10, -0.3, 1), 0.38, ((0, 0.52), (1, 0.30), (2, 0.42), (3, 0.24)), 0.54), ((0.46, 1.95, 0.24), (1.24, 2.86, 0.42), (0.34, 1, 0.05), (0.9, -0.3, 0.4), 0.38, ((0, 0.34), (1, 0.50), (2, 0.26), (3, 0.40)), 0.50),
           ((-0.36, 4.60, -0.20), (-0.98, 5.50, -0.16), (-0.34, 1, 0.0), (-0.8, -0.2, 0.5), 0.36, ((0, 0.28), (1, 0.46), (2, 0.36), (3, 0.22)), 0.50), ((-0.80, 0.55, -0.30), (-1.30, 1.46, -0.52), (-0.30, 1, -0.10), (-1, -0.3, 0.1), 0.38, ((0, 0.44), (1, 0.28), (2, 0.50), (3, 0.30)), 0.54))


def _tavola(p, t, seme):
    w = (p - V(*t["c"])) @ t["R"]; m = V(*t["m"]); q = np.abs(w) - m + 0.02; d = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.02
    sx, sy = t["manca"]; k = t["quanto"]; d = np.maximum(d, ((w[:, 0] * sx - m[0]) * 0.80 + (w[:, 1] * sy - m[1]) * 0.60 + k + 0.34 * (rumore(p, 2.6, seme) - 0.5) + 0.10 * scheggiata(p, (0.18, 0.18, 0.18), seme + 1, 0.5)) * 0.85)
    # la cornice, e gli orli smangiati
    orlo = np.minimum(m[0] - np.abs(w[:, 0]), m[1] - np.abs(w[:, 1])); d = d + 0.022 * liscio(0.075, 0.095, orlo) * (np.abs(w[:, 2]) > m[2] * 0.6); return d + 0.075 * liscio(0.16, 0.0, orlo) * liscio(0.52, 0.72, rumore(p, 2.8, seme + 2)) * scheggiata(p, (0.20, 0.24, 0.20), seme + 3, 0.45) + 0.012 * (rumore(p, 3.0, seme + 4) - 0.5)


STACCATE = (3, 4, 2, 8)                                                 # quelle che verranno giù: appoggiate e basta, con un dito di buio attorno


def _una_tavola(p, k, lontano=0.14):
    t = TAVOLE[k]; q = np.abs((p - V(*t["c"])) @ t["R"]) - V(*t["m"]); fuori = np.linalg.norm(np.maximum(q, 0), axis=1); return solo(p, fuori < lontano, lambda x: _tavola(x, t, 121 + 6 * k), np.maximum(fuori, 0.10))


def _braccia(p):
    return np.min([braccio(p, *q) for q in BRACCIA], 0)


def _staccata(p, k):
    """Una delle tavole che cadranno: bucata dove ci passa un braccio."""
    return np.maximum(_una_tavola(p, k), 0.05 - _braccia(p))


def cenere_pietra(p):
    d = np.full(len(p), 9.0)
    for k in range(len(TAVOLE)):
        if k not in STACCATE:
            d = np.minimum(d, _una_tavola(p, k))
    # dentro, in fondo, le macerie che reggono tutto
    d = np.minimum(d, solo(p, p[:, 1] < 1.3, lambda q: np.maximum(np.maximum(np.hypot(q[:, 0], q[:, 2]) - 0.82, q[:, 1] - 0.92 + 0.35 * np.hypot(q[:, 0], q[:, 2])) + 0.16 * scheggiata(q, (0.40, 0.34, 0.40), 119, 0.5, 0.9) - 0.05, -9), np.maximum(p[:, 1] - 1.1, 0.12)))
    for k in STACCATE:                                                        # ognuna si fa il suo letto fra le altre
        mia = _staccata(p, k); d = np.minimum(np.maximum(d, 0.060 - mia), mia)
    return np.minimum(d, _braccia(p))


def _sola(k, taglio=None):
    """La rottura che porta via la tavola k e nient'altro: intera, o solo la parte di là dal taglio."""
    mia = lambda p: 0.030 - _staccata(p, k)
    if taglio is None:
        return mia, TAVOLE[k]["R"][:, 2]
    s, v = taglio[:2]; return (lambda p: np.minimum(s(p), mia(p))), v, s


def _cenere_a_terra(p):
    r = np.hypot(p[:, 0] * 0.95, p[:, 2] * 1.05); return (p[:, 1] - 0.34 + 1.6 * np.maximum(r - 1.50, 0) + 0.21 * r - 0.14 * (rumore(p * V(1, 0, 1), 1.4, 117) - 0.5) - 0.03 * (rumore(p * V(1, 0, 1), 5.0, 118) - 0.5)) * np.where(r > 1.5, 0.55, 0.85)


def cenere(p):
    return materie(np.maximum(cenere_pietra(p), -p[:, 1] - 0.7), (np.maximum(np.minimum(_cenere_a_terra(p), massi(p, 77, 0.95, 1.52, 3, 0.30, 5)), -p[:, 1] - 0.7), "rupe"))


CENERE_SCATOLA = ((-2.1, -0.75, -2.1), (2.1, 7.0, 2.2))


def _sigillo(c, fuori, r, seme):
    """Un sigillo di cera nera schiacciato sulla pietra: l'orlo colato, l'impronta in mezzo (un segno inventato), due gocce che scendono."""
    F = _verso(V(*fuori)); L = _verso(np.cross(V(0, 1, 0), F)); U = np.cross(F, L); M = np.stack([L, U, F], 1); c = V(*c); caso = np.random.default_rng(seme); gx, gl = caso.uniform(-0.55, 0.55, 3) * r, caso.uniform(0.9, 1.9, 3) * r
    def f(p):
        q = (p - c) @ M; g = np.arctan2(q[:, 1], q[:, 0]); rho = np.hypot(q[:, 0], q[:, 1]); R = r * (1 + 0.08 * np.sin(g * 3 + seme) + 0.05 * np.sin(g * 7 + 2 * seme)); d = np.hypot(np.maximum(rho - R, 0), np.maximum(np.abs(q[:, 2]) - 0.035, 0)) - 0.035 + np.minimum(np.maximum(rho - R, np.abs(q[:, 2]) - 0.035), 0)
        for x, l in zip(gx, gl):
            d = fondi(d, capsula(q, (x, -0.7 * r, 0.02), (x * 1.05, -0.7 * r - l, 0.012), 0.032, 0.040), 0.03)
        stampo = np.maximum(rho - 0.68 * r, 0.030 - q[:, 2]); d = togli(d, stampo, 0.010); segno = np.minimum(np.minimum(np.abs(rho - 0.40 * r) - 0.018, np.maximum(np.abs(q[:, 0]) - 0.018, np.abs(q[:, 1]) - 0.55 * r)), np.maximum(np.abs(q[:, 1] - 0.10 * r) - 0.018, np.abs(q[:, 0]) - 0.55 * r))
        return fondi(d, np.maximum(segno, np.abs(q[:, 2] - 0.026) - 0.022), 0.006), {"gemma": np.ones(len(p)), "rupe": np.ones(len(p)), "resta": np.zeros(len(p))}
    m = r + 0.10; p, n, k, fa = scolpisci_fine(f, c - m - V(0, 1.7 * r, 0), c + m, 0.020, 420, luce=(0.02, 0.06, 0.12)); k[:, 1] = 0; k[:, 3] = 0; return p, n, k, fa, np.stack([p[:, 0] * 0, p[:, 1]], 1)


def _cenere():
    pietra = lambda p: (np.maximum(cenere_pietra(p), -p[:, 1] - 0.7), None); terra = lambda p: (np.minimum(_cenere_a_terra(p), massi(p, 77, 0.95, 1.52, 3, 0.30, 5)), None); pezzi = []
    via, fuori = attorno(pietra, lambda g: 1.28 + 1.05 * g + 0.10 * np.sin(6.283 * g), 2.15, 7.0, 0.075, da=-20.0, fuori=2.2, liscia=18, affonda=0.0); n = len(via)
    for k, (a, b) in enumerate(((0.0, 0.27), (0.265, 0.52), (0.515, 0.78), (0.775, 1.0))):
        q = via[int(a * (n - 1)):int(b * (n - 1)) + 1]; m = q[len(q) // 2]; pezzi.append(dict(forma=catena_vera(q, 0.100, 0.0290, pietra, k, 8, 3), tempo=1, verso=np.degrees(np.arctan2(m[0], m[2])), quanto=1.95, gradi=(-18, 18)))
    for k, (t_, giu_, r) in enumerate(((0.045, 0.0, 0.20), (0.335, 0.05, 0.17), (0.50, -0.03, 0.21), (0.70, 0.04, 0.17), (0.94, 0.0, 0.19))):
        i = int(t_ * (n - 1)); pezzi.append(dict(forma=_sigillo(via[i] + fuori[i] * 0.02 + V(0, giu_, 0), fuori[i] * V(1, 0, 1) + V(0, 0.10, 0), r, 5 + k), tempo=1, verso=np.degrees(np.arctan2(fuori[i][0], fuori[i][2])) + 14, quanto=1.80 + 0.12 * (k % 3), gradi=(60, 120)))
    def conta(p):
        ma = np.min([np.linalg.norm(p - V(*q[1]), axis=1) for q in BRACCIA], 0); return (0.9 + 4.5 * liscio(0.62, 0.40, ma)) * (0.03 + 0.97 * liscio(-0.22, 0.0, p[:, 1])) * np.where(np.hypot(p[:, 0], p[:, 2]) < 0.50, 0.5, 1.0)
    return dict(
        f=cenere, scatola=CENERE_SCATOLA, passo=0.022, triangoli=11000, terra=terra, altezza=6.6, importa=conta, tavole=[[list(t["c"]) + [t["m"][0]], list(t["R"][:, 0]) + [t["m"][1]], list(t["R"][:, 1]) + [t["m"][2]]] for t in TAVOLE],
        rotture=[dict(taglio=_sola(3), tempo=2, verso=-26, quanto=2.0, gradi=(75, 100)), dict(taglio=piano_rotto((0.0, 4.28, 0.0), (0.10, 1, -0.08), 132, 0.20), tempo=3, sospeso=0.44, verso=150, quanto=2.0, gradi=(80, 115)),
                 dict(taglio=_sola(4), tempo=4, verso=28, quanto=2.0, gradi=(75, 100)), dict(taglio=_sola(2, piano_rotto((0.80, 2.75, 0.0), (0.30, 1, 0.12), 134, 0.20)), tempo=4, verso=86, quanto=1.95, gradi=(75, 105)), dict(taglio=_sola(8), tempo=4, verso=-2, quanto=1.9, gradi=(70, 110))],
        aggiunte=pezzi, carte=[dict(da=[float(np.sin(k * 2.4)) * (0.35 + 0.95 * ((k * 0.618) % 1.0)), 0.3 + 0.25 * ((k * 0.37) % 1.0), float(np.cos(k * 2.4)) * (0.35 + 0.95 * ((k * 0.618) % 1.0))], fuori=[float(np.sin(k * 1.7)), 0.0, float(np.cos(k * 1.7))], largo=0.035 + 0.05 * ((k * 0.43) % 1.0), lungo=0.035 + 0.05 * ((k * 0.43) % 1.0), tempo=1) for k in range(60)],
        cuore=cristalli([((0.0, 2.05, 0.10), (0.06, 1, 0.04), 0.86, 0.185, 5), ((0.13, 1.68, 0.18), (0.36, 1, 0.20), 0.46, 0.125, 2), ((-0.12, 2.42, 0.11), (-0.30, 1, 0.10), 0.46, 0.115, 2), ((0.08, 2.68, 0.06), (0.26, 1, -0.1), 0.32, 0.085, 1), ((-0.08, 1.45, 0.10), (-0.4, 1, -0.1), 0.28, 0.080, 1)], 93), centro=(0.0, 2.05, 0.10),
        fonti=[(0.0, y, 0.10, 0.125) for y in np.linspace(1.25, 2.95, 8)], luce=(0.0, 2.1, 0.95))


# ------------------------------------------------------------------ lo schienale
_TQ = (0.6, 1.2, 2.4, 3.6, 4.6, 5.25, 5.7)


def _schienale(y):
    """Mezza larghezza, mezzo spessore e profondità dello schienale a quell'altezza."""
    return lungo(y, _TQ, (1.17, 1.13, 0.99, 0.80, 0.62, 0.53, 0.52)), lungo(y, _TQ, (0.36, 0.34, 0.29, 0.25, 0.21, 0.19, 0.18)), lungo(y, _TQ, (-0.56, -0.58, -0.66, -0.76, -0.85, -0.90, -0.92))


# le punte della corona: dove nascono, dove finirebbero, quanto sono grosse, a che altezza sono spezzate
PUNTE = (((-0.44, 5.35, -0.90), (-0.86, 6.70, -0.98), 0.125, 5.98), ((-0.23, 5.45, -0.91), (-0.40, 7.05, -1.02), 0.130, 6.62), ((0.0, 5.45, -0.91), (0.02, 7.30, -1.06), 0.150, 7.30), ((0.23, 5.45, -0.91), (0.40, 7.05, -1.02), 0.130, 6.18), ((0.44, 5.35, -0.90), (0.86, 6.70, -0.98), 0.125, 6.52))


def _testa_consumata(w):
    """La testa di drago in cima al bracciolo, come l'hanno lasciata le mani e la neve: il muso squadrato, le corna all'indietro, dove c'era l'occhio una buca. Il muso guarda +z, lungo circa uno."""
    s = np.stack([np.abs(w[:, 0]), w[:, 1], w[:, 2]], 1); d = ellissoide(s, (0, 0.05, 0.0), (0.27, 0.25, 0.34)); muso = catena(s, [(0, 0.05, 0.14), (0, 0.03, 0.46), (0, 0.00, 0.76)], [0.215, 0.180, 0.150], 0.05); muso = np.maximum(muso, np.maximum(s[:, 0] - 0.165, s[:, 1] - 0.165)); d = fondi(d, muso, 0.05)
    d = fondi(d, np.linalg.norm(s - V(0.085, 0.105, 0.78), axis=1) - 0.080, 0.03); d = fondi(d, capsula(s, (0.06, 0.20, 0.40), (0.235, 0.285, -0.02), 0.055, 0.085), 0.03); d = togli(d, ellissoide(s, (0.215, 0.125, 0.19), (0.075, 0.065, 0.10)), 0.02)
    mento = catena(s, [(0, -0.11, 0.0), (0, -0.175, 0.32), (0, -0.175, 0.62)], [0.185, 0.130, 0.105], 0.05); d = np.minimum(np.maximum(d, -(np.maximum(np.abs(s[:, 1] + 0.082) - 0.026, 0.12 - s[:, 2]))), np.maximum(mento, s[:, 1] + 0.10))
    d = fondi(d, catena(s, [(0.13, 0.24, -0.04), (0.235, 0.41, -0.34), (0.24, 0.53, -0.72), (0.14, 0.50, -1.02)], [0.100, 0.085, 0.064, 0.020], 0.02), 0.04)
    for pezzo in (([(0.20, 0.0, -0.02), (0.345, 0.05, -0.28), (0.37, 0.15, -0.54)], [0.10, 0.080, 0.018]), ([(0.17, -0.12, 0.02), (0.295, -0.15, -0.24), (0.31, -0.10, -0.48)], [0.095, 0.075, 0.018])):
        d = fondi(d, catena(s, *pezzo, 0.02), 0.03)
    return d


BRACCIOLO, TESTA_O, TESTA_K = 0.815, (0.815, 2.02, 0.68), 0.80      # dove stanno i braccioli, il collo della testa, quanto è grande


def trono_pietra(p):
    x, y, z = p.T; ax = np.abs(x); box = lambda q, m, r=0.03: np.linalg.norm(np.maximum(np.abs(q) - V(*m) + r, 0), axis=1) + np.minimum((np.abs(q) - V(*m) + r).max(1), 0) - r; s = np.stack([ax, y, z], 1)
    # il seggio è un blocco solo: davanti liscio, col pannello inciso e il segno del regno (lo stesso del trono grande); sotto, un gradino basso scavato dai piedi
    d = box(p - V(0, 0.14, 0.12), (0.74, 0.88, 0.74)); pann = np.maximum(ax - 0.47, np.abs(y - 0.60) - 0.27); d = np.maximum(d, -np.maximum(pann, 0.822 - z)); d = np.minimum(d, np.maximum(simbolo(x, y - 0.62, z - 0.815, 0.155, 0.034), pann)); d = d + 0.018 * liscio(0.020, 0.006, np.abs(pann - 0.055)) * (z > 0.7) * (y < 0.98)
    d = np.minimum(d, box(p - V(0, 1.085, 0.13), (0.72, 0.095, 0.80), 0.035)); passi_ = box(p - V(0, -0.20, 1.02), (1.02, 0.46, 0.36), 0.04); passi_ = togli(passi_, ellissoide(p, (0.10, 0.37, 1.30), (0.50, 0.15, 0.42)), 0.06); d = np.minimum(d, passi_)
    # la seduta l'hanno scavata a furia di starci: e chi ci sta adesso pesa ancora
    d = togli(d, ellissoide(p, (0.02, 1.36, 0.22), (0.58, 0.30, 0.60)), 0.08); d = togli(d, ellissoide(p, (0.02, 1.22, 0.96), (0.42, 0.10, 0.17)), 0.05)
    g = np.arctan2(x - 0.02, z - 0.22); rho = np.hypot(x - 0.02, z - 0.22); crepe = np.abs(np.sin(g * 2.5 + 0.8 * np.sin(rho * 5) + 1.0)) * rho * 0.42; d = d + 0.035 * liscio(0.024, 0.006, crepe) * liscio(0.22, 0.34, rho) * liscio(0.95, 0.65, rho) * (y > 0.95)
    # i braccioli: squadrati, alti, col pannello di fuori; davanti una zampa che scende e si aggrappa al gradino, in cima una testa di drago
    b = box(s - V(BRACCIOLO, 0.58, 0.10), (0.155, 1.26, 0.68), 0.035); b = np.minimum(b, box(s - V(BRACCIOLO, 1.80, 0.08), (0.185, 0.065, 0.72), 0.03)); riq = np.maximum(np.abs(y - 1.08) - 0.44, np.abs(z - 0.04) - 0.44); b = b + 0.040 * liscio(0.0, -0.022, riq) * (ax > BRACCIOLO + 0.10) - 0.028 * liscio(0.028, 0.012, np.abs(riq + 0.15)) * (ax > BRACCIOLO + 0.10)
    b = fondi(b, catena(s, [(BRACCIOLO, 1.72, 0.74), (BRACCIOLO, 1.16, 0.90), (BRACCIOLO, 0.62, 0.80), (BRACCIOLO, 0.38, 0.88)], [0.165, 0.150, 0.110, 0.135], 0.05), 0.04)
    for w in (-0.105, 0.0, 0.105):
        b = fondi(b, catena(s, [(BRACCIOLO + w, 0.36, 0.94), (BRACCIOLO + 1.2 * w, 0.345, 1.08), (BRACCIOLO + 1.25 * w, 0.265, 1.19)], [0.075, 0.066, 0.022], 0.02), 0.02)
    lt = np.linalg.norm(s - V(BRACCIOLO, 2.05, 0.66), axis=1)
    def testa(q):
        w = (np.stack([np.abs(q[:, 0]), q[:, 1], q[:, 2]], 1) - V(*TESTA_O)) @ giro(0, 9) / TESTA_K; e = _testa_consumata(w); morso = np.where(q[:, 0] > 0, w[:, 2] - 0.40 + 0.30 * w[:, 1] + 0.34 * (rumore(q, 4.0, 144) - 0.5), -9.0)          # a destra il muso non c'è più
        return np.maximum(e + 0.05 * scheggiata(q, (0.13, 0.13, 0.13), 145, 0.5, 0.4) * liscio(0.45, 0.65, rumore(q, 3.0, 146)), morso) * TESTA_K
    b = fondi(b, solo(p, lt < 1.02, testa, np.maximum(lt - 0.90, 0.12)), 0.05); d = np.minimum(d, b)
    # lo schienale: la cornice in rilievo, le scanalature che salgono a raggiera, il costolone dietro che lo tiene su
    hx, hz, cz = _schienale(y); q = np.stack([ax - hx + 0.03, np.abs(z - cz) - hz + 0.03], 1); sch = np.maximum(np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.03, y - 5.75) * 0.96; davanti = z > cz; orlo = hx - ax; dentro = liscio(0.155, 0.185, orlo) * liscio(5.10, 5.02, y + 0.62 * (ax / np.maximum(hx, 0.1)) ** 1.5) * liscio(1.10, 1.20, y) * davanti
    raggi = np.abs(np.sin((x / np.maximum(hx, 0.1)) * 11.0)); sch = sch + 0.085 * dentro - 0.040 * dentro * liscio(0.15, 0.75, raggi) + 0.030 * liscio(0.020, 0.006, np.abs(orlo - 0.085)) * davanti * liscio(5.1, 5.0, y) * (y > -0.2); sch = sch - 0.050 * liscio(0.21, 0.18, np.abs(y - 5.36)) + 0.055 * liscio(0.066, 0.045, np.hypot((np.modf(ax / 0.21 + 0.5)[0] - 0.5) * 0.21, y - 5.36)) * davanti
    sch = fondi(sch, np.maximum(np.maximum(np.hypot(x * 0.9, z + 0.98 + 0.03 * y) - lungo(y, (0.0, 1.5, 3.2, 4.4, 5.0), (0.62, 0.56, 0.46, 0.30, 0.12)), y - 4.9), z + 0.6), 0.08); d = np.minimum(d, np.maximum(sch, -y - 0.7))
    for k, (a, c, r, rotta) in enumerate(PUNTE):
        def punta(w, a=V(*a), c=V(*c), r=r, rotta=rotta, k=k):
            v = _verso(c - a); l = np.linalg.norm(c - a); o = w - a; e = o @ v; t = np.clip(e / l, 0, 1); u = np.stack([np.abs(o[:, 0] - e * v[0]), np.abs(o[:, 2] - e * v[2])], 1); m = r * (1 - t) ** 0.72 + 0.012; f = np.maximum(u[:, 0] * 0.78 + u[:, 1] * 0.62 - m * 0.95, np.maximum(u[:, 0], u[:, 1]) - m); return np.maximum(np.maximum(f, -e - 0.2) * 0.92, (w[:, 1] - rotta + 0.8 * o[:, 0] * (1 if k % 2 else -1) - 0.4 * o[:, 2] + 0.22 * (rumore(w, 5.0, 141 + k) - 0.5)) * 0.8)
        l = np.linalg.norm(p - (V(*a) + V(*c)) / 2, axis=1); d = fondi(d, solo(p, l < 1.15, punta, np.maximum(l - 1.0, 0.12)), 0.02)
    # dietro, lo schienale ha davvero una schiena: vertebre, una sull'altra, con le ali che scendono
    if (z < -0.7).any():
        def spina(w):
            e = np.full(len(w), 9.0); q = np.stack([np.abs(w[:, 0]), w[:, 1], w[:, 2]], 1)
            for k in range(9):
                y0 = 1.10 + 0.44 * k; r = 1 - 0.055 * k; zz = -0.98 - 0.03 * y0 - float(lungo(np.array([y0]), (0.0, 1.5, 3.2, 4.4, 5.0), (0.62, 0.56, 0.46, 0.30, 0.12))[0]); e = np.minimum(e, fondi(fondi(ellissoide(q, (0, y0, zz + 0.02), (0.20 * r, 0.175, 0.20 * r)), capsula(q, (0.05, y0 + 0.02, zz + 0.02), (0.43 * r, y0 - 0.15, zz + 0.10 * r), 0.100 * r, 0.052), 0.05), capsula(q, (0, y0 - 0.02, zz - 0.10), (0, y0 - 0.27, zz - 0.27 * r), 0.085 * r, 0.042), 0.05))
            return e
        d = fondi(d, solo(p, (z < -0.8) & (ax < 0.75), spina, np.full(len(p), 0.4)), 0.035)
    # consumato dal tempo
    d = d + 0.045 * scheggiata(p, (0.30, 0.42, 0.30), 147, 0.45, 0.5) * liscio(0.64, 0.82, rumore(p, 1.7, 163)) + 0.014 * (rumore(p, 2.2, 149) - 0.5)
    # la gola: lo schienale è spaccato in due, dal sedile fin sotto la corona
    storta = 0.10 * (np.abs(((y * 0.55 + 0.2) % 1.0) - 0.5) * 4 - 1) + 0.06 * (rumore(np.stack([y * 0, y, y * 0], 1), 3.6, 150) - 0.5); w = lungo(y, (1.05, 1.4, 2.2, 3.0, 3.9, 4.6, 5.1), (-0.05, 0.05, 0.14, 0.18, 0.12, 0.05, -0.05)) + 0.06 * (rumore(p, 4.6, 151) - 0.5)
    d = togli(d, np.maximum(np.maximum(np.abs(x - storta) - w, cz - 0.05 - z), z - 0.5), 0.02); return togli(d, ellissoide(p, (0.0, 2.95, -0.86), (0.47, 1.62, 0.36)) + 0.08 * (rumore(p, 3.0, 152) - 0.5), 0.04)


def trono(p):
    return materie(np.maximum(trono_pietra(p), -p[:, 1] - 0.7), (np.maximum(massi(p, 83, 0.98, 1.50, 5, 0.40, 5), -p[:, 1] - 0.7), "rupe"))


TRONO_SCATOLA = ((-2.0, -0.75, -2.1), (2.0, 7.6, 2.1))


def telo(f, asse, su, orlo, seme, giri=46, file=19, cade=0.10):
    """Un telo buttato sopra: per ogni parte e ogni altezza sta appoggiato a quello che c'è sotto e più su, e da lì in giù fa le pieghe. `asse` (x, z), `su` la quota della cima, `orlo(g)` dove finisce."""
    g = 2 * np.pi * np.arange(giri) / giri; u = np.stack([np.sin(g), g * 0, np.cos(g)], 1); yy = np.linspace(su, 1.2, 60); l = np.arange(1.7, 0.02, -0.03); q = V(asse[0], 0, asse[1]) + yy[:, None, None, None] * V(0, 1, 0) + u[None, :, None] * l[None, None, :, None]; dentro = np.concatenate([f(q[i:i + 6].reshape(-1, 3))[0] < 0.0 for i in range(0, 60, 6)]).reshape(60, giri, -1); r0 = np.where(dentro.any(2), l[dentro.argmax(2)], 0.03)
    r0 = np.maximum.accumulate(r0, 0)
    for _ in range(40):                                                     # teso fra una punta e l'altra
        r0 = np.maximum(r0, (np.roll(r0, 1, 1) + np.roll(r0, -1, 1)) / 2 * 0.996); r0[1:] = np.maximum(r0[1:], r0[:-1]); r0[1:-1] = np.maximum(r0[1:-1], (r0[:-2] + r0[2:]) / 2 * 0.985)
    s = np.linspace(0, 1, file) ** 0.85; P = []; fondo = np.array([orlo(x) for x in g]); caso = np.random.default_rng(seme); fasi = caso.uniform(0, 6.28, 4)
    for k in s:
        y = su + (fondo - su) * k; r = np.array([np.interp(-y[i], -yy, r0[:, i]) for i in range(giri)]); onda = np.sin(g * 7 + fasi[0] + 0.5 * np.sin(g * 2 + fasi[1])) * 0.6 + np.sin(g * 11 + fasi[2] + k * 1.4) * 0.4; P.append(V(asse[0], 0, asse[1]) + u * (r + 0.045 + cade * onda * liscio(0.10, 0.95, k) + 0.05 * k)[:, None] + V(0, 1, 0) * y[:, None])
    P = np.array(P); Q = P - u[None] * 0.028; n = giri; i, j = np.meshgrid(np.arange(file - 1), np.arange(n), indexing="ij"); a, b, c, d = ((i + di) * n + (j + dj) % n for di, dj in ((0, 0), (0, 1), (1, 0), (1, 1))); F = np.concatenate([np.stack([a, c, b], -1).reshape(-1, 3), np.stack([b, c, d], -1).reshape(-1, 3)]); m = file * n; F = np.concatenate([F, F[:, ::-1] + m])
    z = (file - 1) * n; k = np.arange(n); F = np.concatenate([F, np.stack([z + k, z + k + m, z + (k + 1) % n], 1), np.stack([z + (k + 1) % n, z + k + m, z + (k + 1) % n + m], 1), np.stack([k, (k + 1) % n, np.full(n, 2 * m)], 1)]); T = np.concatenate([P.reshape(-1, 3), Q.reshape(-1, 3), [P[0].mean(0) + V(0, 0.02, 0)]]); v = T[F]
    if (np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])[: len(F) // 3] * (v.mean(1)[: len(F) // 3] - V(asse[0], 3.0, asse[1])) * V(1, 0, 1)).sum() < 0:
        F = F[:, ::-1]
    r = np.linalg.norm((P - V(asse[0], 0, asse[1])) * V(1, 0, 1), axis=2); buio = np.clip(0.75 + 6.0 * (r - (np.roll(r, 2, 1) + np.roll(r, -2, 1)) / 2), 0.25, 1); metri = np.repeat(s, n); return chiudi(T, F, np.concatenate([buio.ravel(), buio.ravel() * 0.4, [1]]), np.concatenate([np.repeat((s > 0.97) * 0.6, n)] * 2 + [[0]]), np.stack([np.concatenate([-1 - 0.4 * metri] * 2 + [[-1]]), np.concatenate([np.tile(g * 0.9, file)] * 2 + [[0]])], 1), None)


def _trono():
    pietra = lambda p: (np.maximum(trono_pietra(p), -p[:, 1] - 0.7), None); terra = lambda p: (massi(p, 83, 0.98, 1.50, 5, 0.40, 5), None); caso = np.random.default_rng(4); denti = caso.uniform(-1, 1, 46)
    orlo = lambda g: 3.25 - 0.95 * (0.5 - 0.5 * np.cos(g)) + 0.30 * np.sin(g * 2 + 0.6) + 0.16 * denti[int(round(g / (2 * np.pi) * 46)) % 46]
    schiena = lambda p: (np.where((p[:, 1] > 1.9), trono_pietra(p), 9.0),); panno = telo(schiena, (0.0, -0.86), 7.36, orlo, 6)
    def conta(p):
        lt = np.linalg.norm(np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1) - V(BRACCIOLO, 2.08, 0.72), axis=1); segno = (np.abs(p[:, 0]) < 0.36) * (np.abs(p[:, 1] - 0.62) < 0.32) * (p[:, 2] > 0.75); artigli = (np.abs(np.abs(p[:, 0]) - BRACCIOLO) < 0.2) * (np.abs(p[:, 1] - 0.36) < 0.16) * (p[:, 2] > 0.86)
        return (0.8 + 0.8 * liscio(1.3, 1.6, p[:, 1]) * liscio(-0.75, -0.45, p[:, 2]) + 2.0 * liscio(5.1, 5.3, p[:, 1]) + 3.2 * liscio(0.75, 0.5, lt) + 2.5 * segno + 2.0 * artigli) * (0.03 + 0.97 * liscio(-0.22, 0.0, p[:, 1]))
    dietro = lambda p: -0.08 - p[:, 2]                                       # i lastroni dello schienale: la conca si apre in fuori, e non deve prendersi le teste dei draghi
    return dict(
        f=trono, scatola=TRONO_SCATOLA, passo=0.022, triangoli=13500, terra=terra, altezza=7.3, importa=conta,
        rotture=[dict(taglio=limita(conca((-0.46, 3.15, -0.42), (-0.12, 0.05, 1), 0.34, 0.66, 0.22, 161, mosso=0.08), dietro), tempo=2, verso=-34, quanto=1.95), dict(taglio=limita(piano_rotto((-BRACCIOLO, 1.74, 0.50), (0, 0.93, 0.36), 162, 0.08), lambda p: np.minimum(-p[:, 0] - 0.40, p[:, 2] + 0.35)), tempo=2, verso=-52, quanto=1.72, gradi=(20, 130)),
                 dict(taglio=piano_rotto((0, 4.92, -0.9), (0.12, 1, 0.08), 163), tempo=3, sospeso=0.46, verso=176, quanto=2.0, gradi=(75, 110)),
                 dict(taglio=limita(conca((0.46, 2.84, -0.40), (0.12, 0.05, 1), 0.34, 0.60, 0.22, 164, mosso=0.08), dietro), tempo=4, verso=30, quanto=1.95), dict(taglio=limita(piano_rotto((BRACCIOLO, 1.46, 0.45), (0.10, 0.90, 0.42), 165, 0.10), lambda p: np.minimum(p[:, 0] - 0.62, p[:, 2] + 0.30)), tempo=4, verso=58, quanto=1.76, gradi=(20, 130))],
        aggiunte=[dict(forma=panno, tempo=1, verso=-104, quanto=1.95, gradi=(50, 95), tela=True, mucchio=0.35)], carte=[],
        cuore=cristalli([((0.0, 2.90, -0.78), (0.06, 1, 0.04), 0.86, 0.175, 5), ((0.13, 2.50, -0.70), (0.36, 1, 0.20), 0.44, 0.120, 2), ((-0.12, 3.26, -0.76), (-0.30, 1, 0.10), 0.44, 0.110, 2), ((0.08, 3.54, -0.80), (0.26, 1, -0.1), 0.30, 0.080, 1), ((-0.08, 2.30, -0.78), (-0.4, 1, -0.1), 0.28, 0.075, 1)], 103), centro=(0.0, 2.90, -0.78),
        fonti=[(0.0, y, -0.74, 0.125) for y in np.linspace(2.05, 3.80, 8)], luce=(0.0, 2.7, 0.05))
