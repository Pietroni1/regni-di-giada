"""Colui che Sedeva, l'ultimo re delle Vestigia del Trono Vuoto. È rimasto seduto così a lungo che il trono se l'è tenuto: quando si alza, il trono viene con lui. Lo schienale
di lame di pietra gli esce dalla schiena e lo abbraccia con le costole, i braccioli gli stringono le spalle con gli artigli, le gambe sono le zampe della sedia. Di umano resta
una faccia di pietra sotto una corona che pesa quanto il regno, la barba chiusa negli anelli dei giuramenti ricevuti, e la bocca aperta a metà dell'ultimo.

Quello che si muove o arde da sé (i giuramenti scritti che sventolano, il fiato viola, i pezzi del trono che gli girano attorno) lo aggiunge `Capi._sedeva`. Le lame e il segno
del regno sono quelli del trono vero (`rovine.py`). Materiali: 0 pietra, 1 velluto cremisi, 2 barba, 3 lacca nera e ferro, 4 oro, 5 ermellino, 6 gemme."""
from cavi_forme import *
from cavi_forme import _volto
from cavi_argilla import _lungo_stinco, _capo
from cavi_bronzo import _asta
from rovine import simbolo, ogiva

ZC = -0.022


def _pieghe(a, y, n, seme, quanto):
    return quanto * (0.62 * np.cos(a * n + 1.1 * np.sin(y * 6 + seme)) + 0.38 * np.cos(a * n * 2.2 + seme * 1.9))


def _pelo(p, fitto, seme, quanto):
    """Il pelo dell'ermellino: ciocche appuntite, a due misure."""
    return quanto * (np.abs(rumore(p * V(1, 0.55, 1), fitto, seme) - 0.5) * 1.5 + 0.55 * rumore(p * V(1, 0.6, 1), fitto * 2.1, seme + 5) - 0.55)


def insegna(u, v, w, r, sp):
    """L'insegna del re: il suo trono visto di fronte, cinque lame su un seggio; `r` è quanto è alta quella di mezzo. La stessa che `capo_sedeva.gdshader` tesse sul velluto
    (insegna): sul rosso l'anello spezzato con la spada, in oro, ricordava altri emblemi."""
    q = np.abs(u); d = np.maximum(np.maximum(q - 0.70 * r, np.abs(v + 0.115 * r) - 0.050 * r), np.abs(w) - sp)
    for x0, a, l, m in ((0.0, 0.0, 1.0, 0.135), (0.295, 0.105, 0.74, 0.105), (0.530, 0.244, 0.52, 0.088)):
        o = q - x0 * r; g, s_ = o * np.cos(a) - v * np.sin(a), o * np.sin(a) + v * np.cos(a); t = np.clip((s_ / (l * r) - 0.60) / 0.40, 0, 1)
        d = np.minimum(d, np.maximum(np.maximum(np.abs(g) - m * r * np.sqrt(np.maximum(1 - t ** 1.6, 0)), np.maximum(-s_, s_ - l * r)) * 0.9, np.abs(w) - sp * np.clip(1.30 - 0.8 * np.abs(g) / (m * r), 0.2, 1)))
    return d


def _artiglio(p, punti, raggi, k=0.004):
    return catena(p, *curva(punti, raggi), k)


# ------------------------------------------------------------------ il corpo
YY = np.array([1.40, 1.47, 1.56, 1.66, 1.76, 1.84, 1.90, 1.95, 1.99])
RX = np.array([0.226, 0.232, 0.256, 0.296, 0.324, 0.320, 0.276, 0.196, 0.116])
RZ = np.array([0.174, 0.178, 0.194, 0.218, 0.232, 0.222, 0.190, 0.144, 0.104])


def _torso(p):
    y = p[:, 1]; return ovale(p, (0, ZC), np.interp(y, YY, RX), np.interp(y, YY, RZ))


def busto(p, st):
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z - ZC); corpo = _torso(p); q = specchia(p)
    s.piu(np.maximum(corpo, np.maximum(1.408 - y, y - 1.988)), 0, 0)
    # la veste di velluto, che si incrocia sul petto; il lembo ha il gallone d'oro
    petto = ellissoide(q, (0.112, 1.800, 0.100), (0.134, 0.100, 0.108)); velluto = fondi(corpo - 0.014, petto - 0.010, 0.035) - _pieghe(a, y, 15, 0.7, 0.0052) * liscio(1.90, 1.60, y)
    s.piu(np.maximum(velluto, np.maximum(1.400 - y, y - 1.965)), 0.002, 1)
    lembo = (x - 0.155) * 0.80 - (y - 1.90) * 0.60; s.piu(np.maximum(np.maximum(np.abs(velluto - 0.004) - 0.0110, np.abs(lembo) - 0.0170), np.maximum(0.02 - z, np.maximum(1.405 - y, y - 1.95))), 0.003, 4)
    # le costole del trono: escono dalla schiena e lo tengono, tre per parte, come le dita di chi non vuole lasciarti andare
    for i, (h, avanti, giu) in enumerate(((1.735, 0.085, 0.030), (1.610, 0.058, 0.026), (1.492, 0.074, 0.018))):
        rx, rz = np.interp(h, YY, RX), np.interp(h, YY, RZ)
        via, rg = curva([(0.110, h + 0.050, ZC - rz - 0.030), (rx * 0.80, h + 0.040, ZC - rz * 0.62 - 0.020), (rx + 0.020, h + 0.020, ZC + 0.010), (rx * 0.82, h - 0.004, ZC + rz * 0.66 + 0.024), (avanti + 0.070, h - giu * 0.5, ZC + rz * 0.94 + 0.030)], [0.044, 0.042, 0.037, 0.031, 0.0240])
        d = catena(q, via, rg, 0.004); g = np.arctan2(q[:, 1] - h, np.hypot(q[:, 0], q[:, 2] - ZC) - rx); s.piu(d + 0.0040 * np.cos(g * 5), 0.006, 0)
        for c_, r_ in (((rx + 0.018, h + 0.020, ZC + 0.010), 0.047), ((rx * 0.82, h - 0.002, ZC + rz * 0.66 + 0.022), 0.039)):                          # le nocche
            s.piu(ellissoide(q, c_, (r_, r_ * 1.02, r_)), 0.007, 0)
        s.piu(_artiglio(q, [(avanti + 0.088, h - giu * 0.4, ZC + rz * 0.92 + 0.030), (avanti + 0.040, h - giu * 0.8, ZC + rz * 0.98 + 0.036), (avanti - 0.008, h - giu * 1.7, ZC + rz + 0.022)], [0.0285, 0.0225, 0.0050]), 0.002, 3)
    # il collare d'ermellino: gira dietro il collo, copre le spalle e scende sul petto in due lembi
    via, rr = curva([(0.0, 1.985, -0.190), (0.120, 1.990, -0.160), (0.222, 1.978, -0.060), (0.228, 1.926, 0.060), (0.168, 1.838, 0.172), (0.108, 1.735, 0.222), (0.086, 1.640, 0.222)], [0.066, 0.072, 0.080, 0.080, 0.074, 0.064, 0.044], 5)
    s.piu(catena(q, via, rr, 0.006) * 0.92 - _pelo(p, 26.0, 41, 0.030), 0.006, 5)
    # la catena dell'ufficio, con metà del sigillo: l'altra metà l'ha chi non ha mantenuto
    for i in range(5):
        t = i / 4.0; c = V(0.104 - 0.066 * t ** 1.2, 1.622 - 0.062 * t ** 0.8, 0.250 + 0.012 * np.sin(t * np.pi)); w = (q - c) @ giro(2, -30 + 24 * t); piatta = i % 2 == 0
        s.piu(np.hypot(np.hypot(w[:, 0] * 0.80, w[:, 1] if piatta else w[:, 2]) - 0.0185, w[:, 2] if piatta else w[:, 1]) - 0.0082, 0.001, 4)
    o = p - V(0, 1.488, 0.232); ro = np.hypot(o[:, 0], o[:, 1]); rotto = o[:, 0] * 0.90 + o[:, 1] * 0.44 - 0.018 - 0.016 * np.abs(((o[:, 1] * 24) % 1.0) - 0.5) * 2
    s.piu(np.maximum(np.maximum(ro - 0.082, np.abs(o[:, 2]) - 0.0130), rotto), 0.002, 4); s.piu(np.maximum(np.maximum(np.minimum(np.abs(ro - 0.073) - 0.0075, np.abs(ro - 0.036) - 0.0070), np.abs(o[:, 2]) - 0.0215), rotto), 0.002, 4)
    # il vuoto
    s.scava(np.maximum(corpo + SP + 0.006, 1.47 - y - 0.07)); s.scava(np.maximum(np.linalg.norm(q - V(0.310, 1.886, -0.086), axis=1) - 0.092, 0.225 - np.abs(x)))
    return s.fine(0.0020, 611 + st['seme'], 11.0)


LAME = ((0.0, 1.30, 0.0, 0.232, 2.800, 0.040, 0.0), (0.262, 1.34, 6.0, 0.112, 2.420, 0.034, 2.34), (0.410, 1.38, 14.0, 0.092, 2.120, 0.031, 0.0), (0.520, 1.44, 24.0, 0.074, 1.840, 0.028, 0.0))   # dove nasce (x, y), quanto si apre, mezza larghezza, dove comincia la punta, spessore, dov'è rotta
FORO = V(0.0, 2.785, 0.0)                                                     # il foro nella lama di mezzo: `Capi._sedeva` ci mette la luce della luna
ZS = -0.318


def _lama_trono(u, v, w, yb, mezzo, y1, sp, costola):
    """Una lama dello schienale: l'arco acuto col suo orlo, il costolone in mezzo, la guglia coi riccioli e la palla in cima. (u, v) sulla faccia, w dal mezzo dello spessore."""
    o = ogiva(u, v, mezzo, yb, y1); d = np.maximum(o, w - sp * 0.62); d = fondi(d, np.maximum(np.abs(o + 0.020) - 0.017, w - sp), 0.004)
    if costola: d = fondi(d, np.maximum(np.maximum(np.hypot(u, w - sp * 0.55) - 0.016, o), yb - v), 0.004)
    cima = y1 + mezzo * 1.73; alta = 0.10 + mezzo * 0.75; t = np.clip((v - cima + mezzo * 0.45) / (alta + mezzo * 0.45), 0, 1); base = 0.030 + mezzo * 0.10
    au = np.abs(u); ott = np.maximum(np.maximum(au, w), (au + w) * 0.7071); d = fondi(d, np.maximum(ott - base * (1 - t) ** 0.9 - 0.006, np.maximum(cima - mezzo * 0.45 - v, v - cima - alta)), 0.006)
    for k in range(3):
        h = cima - mezzo * 0.10 + alta * 0.27 * k; rb = base * (1 - (h - cima + mezzo * 0.45) / (alta + mezzo * 0.45)) ** 0.9; d = fondi(d, np.linalg.norm(np.stack([au - rb - 0.010, (v - h) * 0.8, w], 1), axis=1) - 0.0150, 0.006)
    return fondi(d, np.linalg.norm(np.stack([u, v - cima - alta, w], 1), axis=1) - 0.0190, 0.006)


def schienale(p, st):
    """Lo schienale del trono, strappato dal suo posto: sette lame di pietra a ventaglio, quella di mezzo col segno del regno traforato; una è spezzata (il resto le sta sospeso
    sopra: `scheggia_sedeva_N`)."""
    s = Coccio(p); x, y, z = p.T; q = specchia(p); w = np.abs(z - ZS)
    for xb, yb, gradi, mezzo, y1, sp, rotta in LAME:
        g = np.radians(gradi); r = q if xb else p; u = (r[:, 0] - xb) * np.cos(g) - (r[:, 1] - yb) * np.sin(g); v = (r[:, 0] - xb) * np.sin(g) + (r[:, 1] - yb) * np.cos(g) + yb
        d = _lama_trono(u, v, w, yb, mezzo, y1, sp, xb > 0)
        if rotta: d = np.maximum(d, np.where(x < 0, (v - rotta - 0.9 * u + 0.10 * (rumore(p, 9.0, 72) - 0.5)) * 0.72, -9.0))
        s.piu(d, 0.004, 0)
    # il segno del regno: il foro, l'anello spezzato, la spada che lo attraversa con la punta in giù
    s.meno(np.hypot(x, y - FORO[1]) - 0.132, 0.004); s.piu(simbolo(x, y - FORO[1], w - 0.024, 0.152, 0.0250, False), 0.003, 4)
    lama = np.maximum(np.abs(x) - 0.034 * np.clip((y - 2.02) / 0.24, 0.05, 1), w - 0.056 + 0.45 * np.abs(x)); s.piu(np.maximum(lama, np.maximum(2.02 - y, y - 2.790)), 0.002, 3)                       # la spada: la lama di ferro
    s.piu(catena(np.stack([np.abs(x), y, w], 1), [(0, 2.795, 0.010), (0.052, 2.792, 0.010), (0.084, 2.822, 0.010)], [0.0230, 0.0190, 0.0130], 0.004), 0.003, 4); s.piu(np.maximum(np.maximum(np.abs(x) - 0.0135, np.abs(y - 2.872) - 0.070), w - 0.0190), 0.003, 3); s.piu(np.linalg.norm(np.stack([x, y - 2.958, w], 1), axis=1) - 0.0300, 0.003, 4)
    # la base: la cornice con gli archetti, e sotto lo strappo, a denti, con le grappe di ferro che lo tenevano al seggio
    ap = np.interp(y, [1.36, 1.52, 1.66], [0.300, 0.345, 0.372]); s.piu(np.maximum(np.maximum(np.abs(x) - ap, w - 0.052), np.abs(y - 1.520) - 0.146), 0.006, 0)
    for h, sp in ((1.660, 0.017), (1.410, 0.015)):
        s.piu(np.maximum(np.maximum(np.abs(x) - ap - 0.014, w - 0.066), np.abs(y - h) - sp), 0.004, 0)
    ux = ((x / 0.124 + 0.5) % 1.0 - 0.5) * 0.124; s.meno(np.maximum(ogiva(ux, y, 0.042, 1.446, 1.545), 0.040 - w), 0.003); s.piu(np.maximum(np.abs(ogiva(ux, y, 0.042, 1.446, 1.545)) - 0.0065, np.maximum(w - 0.062, np.abs(x) - 0.330)), 0.002, 4)
    denti = 1.120 + 0.110 * np.abs(((x * 5.2 + 0.31) % 1.0) - 0.5) * 2 + 0.065 * np.abs(((x * 12.7 + 0.1) % 1.0) - 0.5) * 2 + 0.36 * np.abs(x) + 0.05 * (rumore(p * V(1, 0.3, 1), 17.0, 81) - 0.5)
    s.piu(np.maximum(np.maximum(np.abs(x) - 0.292, w - 0.043 + 0.10 * np.clip(1.40 - y, 0, 1) + 0.016 * (rumore(p, 21.0, 82) - 0.5)), np.maximum((denti - y) * 0.45, y - 1.410)), 0.005, 0)
    for cx, storto in ((-0.150, 8), (0.095, -6)):
        o = (p - V(cx, 1.345, ZS)) @ giro(2, storto); s.piu(np.maximum(np.maximum(np.abs(o[:, 0]) - 0.0170, np.abs(o[:, 1]) - 0.070), np.abs(np.abs(o[:, 2]) - 0.044) - 0.0125), 0.002, 3)
    return s.fine(0.0032, 621, 12.0)


def vita(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.016; corpo = ovale(p, (0, zc), 0.182, 0.146); fuori, vuoto = tappi(corpo, y, 1.330, 1.600, 0.13, 0.13, 0.018); s.piu(fuori, 0, 0); a = np.arctan2(x, z - zc)
    for i, (h, inc) in enumerate(((1.372, 0.016), (1.412, -0.022), (1.450, 0.010))):                                                                  # la fascia, avvolta tre volte
        s.piu(np.hypot(np.maximum(np.abs(y - h - inc * np.sin(a + i)) - 0.011, 0), corpo - 0.007) - 0.0180 - 0.0030 * np.cos(a * 9 + (y - h) * 150 + i), 0.003, 1)
    s.scava(vuoto); return s.fine(0.0016, 631 + st['seme'], 13.0)


def _sigillo(p, c, r, lungo, storto, mat=6):
    """Un giuramento appeso alla cintura: due code di nastro e la ceralacca col segno."""
    w = (p - V(*c)) @ giro(2, storto); x, y, z = w.T; ro = np.hypot(x, y); an = np.arctan2(x, y)
    d = np.maximum(np.minimum(np.abs(x + 0.013 + 0.07 * y) - 0.0115, np.abs(x - 0.013 - 0.07 * y) - 0.0115), np.maximum(np.abs(z + 0.004) - 0.0065, np.maximum(-lungo - y + 0.35 * np.abs(np.abs(x) - 0.013), y - 0.060)))
    cera = np.maximum(ro - r - 0.0035 * np.cos(an * 7 + c[0] * 40), np.abs(z) - 0.0125); return d, np.maximum(cera, -np.maximum(np.maximum(np.abs(ro - r * 0.62) - 0.0035, 0.010 - z), -1))


def bacino(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.036; corpo = ovale(p, (0, zc), np.interp(y, [1.10, 1.20, 1.32, 1.42], [0.166, 0.214, 0.212, 0.192]), np.interp(y, [1.10, 1.20, 1.32, 1.42], [0.132, 0.166, 0.166, 0.152]))
    fuori, vuoto = tappi(corpo, y, 1.120, 1.412, 0.07, 0.13, 0.018); s.piu(fuori, 0, 1); a = np.arctan2(x, z - zc)
    s.piu(np.maximum(np.abs(corpo - 0.014) - 0.018, np.abs(y - 1.352 + 0.014 * np.cos(a)) - 0.040), 0.004, 3)                                                                 # la cintura di lacca
    for h in (-0.036, 0.036):
        s.piu(np.maximum(np.abs(corpo - 0.024) - 0.012, np.abs(y - 1.352 - h + 0.014 * np.cos(a)) - 0.0085), 0.002, 4)
    b = p - V(0, 1.336, 0.166); ro = np.hypot(b[:, 0], b[:, 1]); s.piu(np.maximum(ro - 0.086, np.abs(b[:, 2]) - 0.0200), 0.004, 3); s.piu(np.hypot(ro - 0.084, b[:, 2] - 0.012) - 0.0115, 0.002, 4); s.piu(insegna(b[:, 0], b[:, 1] + 0.032, b[:, 2] - 0.022, 0.080, 0.0100), 0.001, 4)          # la fibbia: l'insegna del re
    # davanti il grembiule d'oro e lacca, dietro lo strascico di velluto
    k = np.clip(1.34 - y, 0, 1); v = z - 0.160 - 0.16 * k; l = 0.108 + 0.070 * k; sotto = 0.640 + 0.42 * np.abs(x) - 0.012
    s.piu(np.maximum(np.maximum(np.abs(v) - 0.0175, np.abs(x) - l), np.maximum(sotto - y, y - 1.315)), 0.004, 1)
    s.piu(np.maximum(np.maximum(np.abs(v) - 0.0240, np.minimum(np.abs(np.abs(x) - l + 0.013), (np.abs(y - sotto - 0.016))) - 0.0135), np.maximum(np.abs(x) - l - 0.002, np.maximum(sotto - 0.002 - y, y - 1.305))), 0.002, 4)
    s.piu(np.maximum(insegna(x, y - 0.915, v - 0.018, 0.128, 0.0125), np.abs(v) - 0.036), 0.002, 4)
    k2 = np.clip(1.36 - y, 0, 1.2); v2 = z + 0.206 + 0.26 * k2 + 0.10 * k2 * k2 - 0.0170 * np.cos(x * 40 + 0.8 + 2.0 * k2) * (0.3 + k2); l2 = 0.168 + 0.150 * k2; sotto2 = 0.330 + 0.045 * np.abs(((x * 7.0 + 0.3) % 1.0) - 0.5) + 0.030 * (rumore(p * V(1, 0, 0), 22.0, 7) - 0.5)
    s.piu(np.maximum(np.maximum(np.abs(v2) - 0.0190, np.abs(x) - l2), np.maximum(sotto2 - y, y - 1.350)), 0.004, 1)
    s.piu(np.maximum(np.maximum(np.abs(v2) - 0.0250, np.abs(np.abs(x) - l2 + 0.015) - 0.0140), np.maximum(sotto2 - y, y - 1.335)), 0.002, 4)
    # i giuramenti, appesi alla cintura con la ceralacca
    for cx, cy, cz, r_, lungo, storto in ((-0.215, 1.230, 0.120, 0.036, 0.210, -7), (-0.262, 1.262, 0.036, 0.032, 0.160, 4), (0.222, 1.222, 0.116, 0.034, 0.170, 9), (0.268, 1.256, 0.030, 0.038, 0.230, -3)):
        w = (p - V(cx, cy, cz)) @ giro(1, np.degrees(np.arctan2(cx, cz + 0.10))); n_, c_ = _sigillo(w, (0, 0, 0), r_, lungo, storto); s.piu(n_, 0.001, 4); s.piu(c_, 0.001, 6); s.piu(catena(w, [(0, 0.040, 0), (0, 0.100, -0.012)], [0.0085, 0.0075]), 0.002, 4)
    s.scava(vuoto); return s.fine(0.0014, 641 + st['seme'], 13.0)


def coscia(p, st):
    """La gamba, che è già la zampa del trono; e il mezzo manto che si apre davanti, orlato d'ermellino."""
    s = Coccio(p); x, y, z = p.T; hx, hz = 0.150, -0.047; ro = np.hypot(x - hx, z - hz); an = np.arctan2(x - hx, z - hz)
    r = np.interp(y, [0.66, 0.76, 0.90, 1.05, 1.18, 1.25], [0.080, 0.088, 0.104, 0.120, 0.118, 0.076]) - 0.0045 * np.cos(an * 9) * liscio(0.70, 0.80, y); fuori, vuoto = tappi(ro - r, y, 0.690, 1.236, 0.072, 0.0, 0.018); s.piu(fuori, 0, 0)
    zc = -0.044; a = np.arctan2(x, z - zc); k = np.clip((1.30 - y) / 0.70, 0, 1.2); giu = 0.520 + 0.016 * np.cos(a * 11) - 0.060 * liscio(0.4, -0.8, np.cos(a))
    falda = ovale(p, (0, zc), 0.238 + 0.140 * k, 0.198 + 0.150 * k) - _pieghe(a, y, 14, 3.0 + st['seme'], 0.0180) * (0.35 + 0.65 * k); dentro_ = 0.030 + 0.030 * k - x; aperta = np.where(z > zc, 0.100 + 0.095 * k - x, -1.0); dentro_ = np.maximum(dentro_, aperta)
    s.piu(np.maximum(np.maximum(falda, np.maximum(giu - y, y - 1.300)), dentro_), 0.003, 1)
    s.piu(np.maximum(np.maximum(np.abs(falda - 0.001) - 0.0095, np.abs(dentro_ + 0.016) - 0.0140), np.maximum(np.maximum(giu - 0.002 - y, y - 1.280), dentro_)), 0.002, 4)
    s.meno(np.maximum(np.maximum(falda + 0.023, dentro_ + 0.030), y - giu - 0.075), 0.004)
    s.piu(np.maximum(np.hypot(falda + 0.004, (y - giu - 0.030) * 0.78) - 0.0310 - _pelo(p, 30.0, 43, 0.016), dentro_ - 0.006), 0.004, 5)                                    # l'orlo d'ermellino
    s.piu(np.maximum(np.maximum(np.abs(falda - 0.002) - 0.0090, np.abs(y - giu - 0.082) - 0.0090), dentro_), 0.002, 4)
    s.scava(vuoto); return s.fine(0.0016, 651 + st['seme'], 13.0)


def stinco(p, st):
    """La gamba del trono: una colonna scanalata con la voluta al ginocchio."""
    s = Coccio(p); u, w, l = _lungo_stinco(p); ro = np.linalg.norm(w, axis=1); an = np.arctan2(w[:, 0], w[:, 2])
    r = np.interp(u, [-0.08, 0.0, 0.07, 0.17, 0.30, 0.44, 0.55, 0.60], [0.080, 0.096, 0.100, 0.108, 0.094, 0.080, 0.082, 0.096]) - 0.0060 * (0.5 + 0.5 * np.cos(an * 10)) * liscio(0.05, 0.12, u) * liscio(0.56, 0.50, u)
    fuori, vuoto = tappi(ro - r, u, -0.020, 0.585, 0.075, 0.045, 0.017); s.piu(fuori, 0, 0)
    for h, sp in ((0.060, 0.016), (0.540, 0.018)):
        s.piu(np.maximum(np.abs(ro - r - 0.004) - 0.0135, np.abs(u - h) - sp), 0.003, 4)
    q = p - GINOCCHIO; vo = q - V(0, 0.012, 0.050); rr = np.hypot(vo[:, 1], vo[:, 2] - 0.010); gi = np.arctan2(vo[:, 1], vo[:, 2] - 0.010)                                       # la voluta: un ricciolo grosso davanti al ginocchio
    s.piu(np.maximum(rr - 0.088, np.abs(vo[:, 0]) - 0.066) - 0.006, 0.008, 0); s.meno(np.maximum(np.abs(((rr - 0.026 * (gi / np.pi)) / 0.052) % 1.0 - 0.5) * -0.052 + 0.0185, np.maximum(0.056 - np.abs(vo[:, 0]), rr - 0.080)), 0.002)
    s.scava(vuoto); return s.fine(0.0022, 661 + st['seme'], 13.0)


def piede(p, st):
    """La zampa della sedia: quattro dita con l'artiglio."""
    s = Coccio(p); x, y, z = p.T; c = CAVIGLIA; h = np.hypot(x - c[0], (z - c[2]) * 0.95)
    s.piu(ellissoide(p, (0.150, 0.072, -0.070), (0.086, 0.074, 0.098))); s.piu(np.maximum(h - np.interp(y, [0.04, 0.11, 0.20], [0.072, 0.076, 0.090]), fra(p, 0.03, 0.196)), 0.020)
    for i, (dx, lungo, gr) in enumerate(((-0.066, 0.105, -0.34), (-0.024, 0.140, -0.10), (0.024, 0.142, 0.12), (0.066, 0.108, 0.36))):
        b = V(0.152 + dx * 0.8, 0.075, -0.010); f = V(np.sin(gr), 0, np.cos(gr)); p1 = b + f * lungo * 0.45 + V(0, 0.022, 0); p2 = b + f * lungo * 0.95 - V(0, 0.022, 0)
        s.piu(catena(p, *curva([tuple(b), tuple(p1), tuple(p2)], [0.040, 0.037, 0.031]), 0.006), 0.012, 0)
        s.piu(catena(p, *curva([tuple(p2 + V(0, 0.010, 0)), tuple(p2 + f * 0.040 + V(0, 0.006, 0)), tuple(p2 + f * 0.072 - V(0, 0.040, 0))], [0.0220, 0.0185, 0.0055]), 0.003), 0.003, 3)
    s.piu(_artiglio(p, [(0.150, 0.066, -0.140), (0.150, 0.064, -0.185), (0.150, 0.014, -0.206)], [0.0300, 0.0220, 0.0060]), 0.008, 3)                                                                        # lo sperone
    s.piu(np.maximum(np.abs(h - 0.090) - 0.012, np.abs(y - 0.184) - 0.013), 0.003, 4); s.d = np.maximum(s.d, 0.004 - y)
    s.scava(np.maximum(h - np.interp(y, [0.12, 0.196], [0.052, 0.074]), 0.126 - y)); return s.fine(0.0020, 671 + st['seme'], 13.0)


def braccio(p, st):
    """Il bracciolo del trono: la voluta sulla spalla e gli artigli che stringono; sotto, la manica di velluto."""
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.088; ro = np.hypot(h, f); an = np.arctan2(f, h)
    r = np.interp(x, [0.24, 0.32, 0.45, 0.60], [0.090, 0.100, 0.092, 0.082]); fuori, vuoto = tappi(ro - r, x, 0.268, 0.590, 0.05, 0.075, 0.017); s.piu(fuori, 0, 0)
    manica = ro - np.interp(x, [0.20, 0.30, 0.42, 0.56], [0.104, 0.128, 0.134, 0.156]) - _pieghe(an, x, 8, 4.0, 0.0090) * liscio(0.28, 0.44, x); orlo = 0.560 + 0.012 * np.cos(an * 3)
    s.piu(np.maximum(manica, np.maximum(0.225 - x, x - orlo)), 0.003, 1); s.piu(np.maximum(np.abs(manica - 0.001) - 0.0110, np.abs(x - orlo + 0.013) - 0.0120), 0.002, 4); s.meno(np.maximum(np.maximum(manica + 0.020, orlo - 0.045 - x), 0.094 - ro), 0.004)
    # la voluta: guarda in avanti, l'asse è z
    cx, cy = 0.352, 2.030; o = p - V(cx, cy, -0.078); rr = np.hypot(o[:, 0], o[:, 1]); gi = np.arctan2(o[:, 1], -o[:, 0]); mezzo = 0.128 - 0.10 * np.clip(rr - 0.05, 0, 1)
    disco = np.maximum(rr - 0.142, np.abs(o[:, 2]) - mezzo) - 0.008; solco = np.maximum(np.abs(((rr - 0.0405 * (gi / np.pi)) / 0.081) % 1.0 - 0.5) * -0.081 + 0.0290, np.maximum(mezzo - 0.016 - np.abs(o[:, 2]), rr - 0.128))
    s.piu(np.maximum(disco, -solco), 0.006, 0); s.piu(np.linalg.norm(o * V(1, 1, 0.30), axis=1) - 0.046, 0.004, 4)                                                                    # nel mezzo della voluta un bottone d'oro
    s.piu(np.maximum(np.abs(rr - 0.148) - 0.0100, np.abs(np.abs(o[:, 2]) - mezzo + 0.022) - 0.0100), 0.002, 4)
    # il braccio di pietra che dalla voluta scende sulla manica, e i quattro artigli
    for i, (dz, lungo) in enumerate(((-0.150, 0.150), (-0.055, 0.176), (0.050, 0.172), (0.140, 0.140))):
        b = V(0.455, 2.052, -0.078 + dz * 0.62); e_ = V(0.455 + lungo * 0.62, 1.892 + 0.132 * np.cos(dz * 6.5) + 0.018, -0.088 + 0.150 * np.sin(dz * 6.5)); m_ = (b + e_) * 0.5 + V(0.030, 0.052, dz * 0.12)
        s.piu(_artiglio(p, [tuple(b - V(0.060, 0.010, 0)), tuple(b), tuple(m_), tuple(e_)], [0.040, 0.037, 0.0300, 0.0225]), 0.008, 0)
        s.piu(_artiglio(p, [tuple(e_), tuple(e_ + V(0.034, -0.014, dz * 0.10)), tuple(e_ + V(0.052, -0.052, dz * 0.20))], [0.0210, 0.0165, 0.0055]), 0.003, 3)
    s.scava(np.maximum(vuoto, 0.255 - x)); return s.fine(0.0026, 681 + st['seme'], 13.0)


def avambraccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; ro = np.hypot(h, f); an = np.arctan2(f, h)
    r = np.interp(x, [0.55, 0.60, 0.68, 0.78, 0.86, 0.90, 0.93], [0.092, 0.096, 0.094, 0.082, 0.070, 0.068, 0.074]); fuori, vuoto = tappi(ro - r, x, 0.566, 0.916, 0.080, 0.045, 0.017); s.piu(fuori, 0, 0)
    s.piu(np.maximum(np.abs(ro - r - 0.006) - 0.0120, np.abs(x - 0.735) - 0.105), 0.003, 3)                                                                                          # il bracciale di lacca
    for u in (0.634, 0.700, 0.770, 0.836):
        s.piu(np.maximum(np.abs(ro - r - 0.010) - 0.0140, np.abs(x - u) - 0.0100), 0.002, 4)
    s.piu(np.hypot(ro - 0.074, (x - 0.892) * 0.80) - 0.0300 - _pelo(p, 32.0, 45, 0.014), 0.004, 5)                                                                                   # il polsino d'ermellino
    s.scava(vuoto); return s.fine(0.0016, 691 + st['seme'], 13.0)


def collo(p, st):
    s = Coccio(p); x, y, z = p.T; d = ovale(p, (0, -0.036), 0.082, 0.080); fuori, vuoto = tappi(d, y, 1.945, 2.130, 0.06, 0.06, 0.017); s.piu(fuori, 0, 0); s.scava(vuoto); return s.fine(0.0030, 695, 13.0)


# ------------------------------------------------------------------ la testa
PUNTE = (0.176, 0.060, 0.164, 0.114, 0.170, 0.118, 0.164, 0.112)          # le punte della corona, in giro da davanti: otto, una alta e una bassa, una rotta. È quella posata sul trono (rovine.py)


def testa(p, st):
    w = _capo(p); q = specchia(w); x, y, z = w.T; sc = lambda d: d * SCALA_T; s = Coccio(p); v = _volto(w, Pezzi()); s.d = sc(v.d); s.m = np.zeros(len(p))
    s.piu(sc(catena(q, *curva([(0.010, 0.026, 0.1060), (0.032, 0.034, 0.1050), (0.060, 0.024, 0.0850)], [0.0100, 0.0120, 0.0070]), 0.002)), 0.008, 0)                                 # le arcate, pesanti
    ex = q[:, 0] - 0.0350; occhio = np.maximum(np.hypot(ex, y - 0.0065 + 0.12 * ex + 0.0165) - 0.0265, np.hypot(ex, y - 0.0065 + 0.12 * ex - 0.0165) - 0.0265)                       # gli occhi: due fessure
    s.scava(sc(np.maximum(occhio, 0.045 - z))); s.piu(sc(np.maximum(np.abs(np.hypot(x / 1.30, y + 0.0705) - 0.0150) - 0.0042, np.abs(z - 0.094) - 0.014)), 0.004, 0); s.scava(sc(np.maximum(np.hypot(x / 1.35, y + 0.0705) - 0.0122, 0.045 - z))); s.scava(sc(np.linalg.norm(w - V(0, -0.012, -0.002), axis=1) - 0.066))          # la bocca aperta a metà di una parola, e il vuoto dietro
    # i baffi e la barba: prima i ciuffi larghi, poi tre trecce chiuse dagli anelli dei giuramenti
    s.piu(sc(catena(q, *curva([(0.003, -0.0465, 0.1140), (0.020, -0.0480, 0.1115), (0.036, -0.0660, 0.1010), (0.043, -0.1020, 0.0980), (0.040, -0.1500, 0.1080)], [0.0080, 0.0098, 0.0105, 0.0090, 0.0045]), 0.002) - 0.0012 * np.cos(y * 260 + q[:, 0] * 420)), 0.004, 2)
    dado = np.random.default_rng(17)
    for i in range(11):
        b = -1.42 + 2.84 * i / 10; su = -0.046 - 0.052 * np.cos(b) ** 2; c0 = V(0.074 * np.sin(b), su, 0.012 + 0.070 * np.cos(b)); lungo = 0.085 + 0.065 * np.cos(b) + 0.020 * dado.random(); av = 0.034 * np.cos(b) + 0.012
        if abs(np.sin(b)) < 0.18: c0 = c0 + V(0, -0.012, 0)
        s.piu(sc(catena(w, *curva([tuple(c0), tuple(c0 + V(0.012 * np.sin(b), -lungo * 0.45, av * 1.2)), tuple(c0 + V(0.004 * np.sin(b) + 0.006 * (dado.random() - 0.5), -lungo, av * 1.5))], [0.0190, 0.0175, 0.0060]), 0.003) - 0.0016 * np.cos(np.arctan2(x - c0[0], z - c0[2]) * 6 + y * 60)), 0.007, 2)
    for a, b_, c_, r0, anelli in (((0.0, -0.150, 0.118), (0.0, -0.270, 0.176), (0.0, -0.430, 0.198), 0.0215, (0.10, 0.42, 0.74)), ((0.046, -0.120, 0.090), (0.066, -0.210, 0.140), (0.074, -0.318, 0.166), 0.0170, (0.16, 0.58)), ((-0.046, -0.120, 0.090), (-0.068, -0.215, 0.140), (-0.078, -0.345, 0.162), 0.0170, (0.20, 0.64))):
        via, rg = curva([a, b_, c_], [r0, r0 * 1.05, r0 * 0.62], 8); via = [V(*k) for k in via]; d = None
        for i in range(len(via) - 1):                                          # la treccia: due capi che si scambiano di posto
            t0, t1 = i / (len(via) - 1), (i + 1) / (len(via) - 1)
            for sg in (-1, 1):
                k0, k1 = V(sg * rg[i] * 0.50 * np.cos(i * np.pi / 2), 0, sg * rg[i] * 0.30 * np.sin(i * np.pi / 2)), V(sg * rg[i + 1] * 0.50 * np.cos((i + 1) * np.pi / 2), 0, sg * rg[i + 1] * 0.30 * np.sin((i + 1) * np.pi / 2))
                e_ = capsula(w, via[i] + k0, via[i + 1] + k1, rg[i] * 0.70, rg[i + 1] * 0.70); d = e_ if d is None else fondi(d, e_, 0.002)
        s.piu(sc(d), 0.004, 2)
        for t in anelli:
            i = min(int(t * (len(via) - 1)), len(via) - 2); m_ = via[i]; ax = unito((via[i + 1] - via[i])[None])[0]; o = w - m_; lu = o @ ax; s.piu(sc(np.maximum(np.abs(np.linalg.norm(o - lu[:, None] * ax, axis=1) - rg[i] * 1.12) - 0.0050, np.abs(lu) - 0.0095)), 0.0015, 4)
        s.piu(sc(np.linalg.norm(w - V(*c_), axis=1) - 0.0125), 0.003, 4)
    # i capelli, da sotto la corona fin dentro l'ermellino
    for i in range(9):
        b = 1.35 + (2 * np.pi - 2.70) * i / 8; c0 = V(0.086 * np.sin(b), 0.040, -0.012 + 0.100 * np.cos(b)); s.piu(sc(catena(w, [tuple(c0), tuple(c0 * V(1.08, 1, 1.05) - V(0, 0.095, 0)), tuple(c0 * V(1.10, 1, 1.12) - V(0, 0.185, 0))], [0.0210, 0.0230, 0.0160], 0.004) - 0.0018 * np.cos(np.arctan2(x, z) * 60)), 0.008, 2)
    # la corona: calata fin sulle sopracciglia, larga più del capo
    oc = ovale(w, (0, -0.006), 0.1010, 0.1180); a = np.arctan2(x, z + 0.006); s.piu(sc(np.maximum(oc, np.abs(y - 0.0640) - 0.0240)), 0.003, 4)
    for h in (0.0415, 0.0865):
        s.piu(sc(np.hypot(oc - 0.0010, y - h) - 0.0062), 0.002, 4)
    n = len(PUNTE)
    for i, alta in enumerate(PUNTE):
        b = 2 * np.pi * i / n; c0 = V(0.0985 * np.sin(b), 0.084, -0.006 + 0.1155 * np.cos(b)); f = V(np.sin(b), 0, np.cos(b)); o = w - c0; u = o @ V(np.cos(b), 0, -np.sin(b)); fu = o @ f; su = o[:, 1]; fu = fu - 0.16 * su
        rotta = alta < 0.08; t = np.clip(su / (0.150 if rotta else alta), 0, 1); largo = np.interp(t, [0, 0.30, 0.46, 1.0], [0.0235, 0.0135, 0.0165, 0.0010]); lama = np.maximum((np.abs(u) / 1.0 + np.abs(fu) * 1.5 - largo) * 0.80, np.maximum(-0.012 - su, su - alta - (0.018 * np.cos(u * 300) if rotta else 0)))
        s.piu(sc(lama), 0.003, 4)
        if not rotta: s.piu(sc(np.linalg.norm(o - V(0, alta, 0) - f * 0.16 * alta, axis=1) - 0.0066), 0.002, 6 if i % 2 == 0 else 4)
        b2 = b + np.pi / n; g = V(0.1030 * np.sin(b2), 0.0640, -0.006 + 0.1200 * np.cos(b2)); s.piu(sc(ellissoide(w, tuple(g), (0.0108, 0.0125, 0.0108))), 0.001, 6); s.piu(sc(np.maximum(np.abs(np.linalg.norm(w - g, axis=1) - 0.0140) - 0.0030, np.abs(oc - 0.002) - 0.0050)), 0.001, 4)
    s.piu(sc(np.maximum(ellissoide(w, (0, 0.050, -0.008), (0.0960, 0.1010, 0.1110)) - 0.0040 * np.cos(a * 10), 0.060 - y)), 0.002, 1); s.piu(sc(np.linalg.norm(w - V(0, 0.153, -0.008), axis=1) - 0.0125), 0.003, 4)          # dentro la corona, il berretto di velluto
    s.scava(np.maximum(np.hypot(p[:, 0], p[:, 2] + 0.030) - 0.064, p[:, 1] - CRANIO[1] + 0.085))
    return s.fine(0.0009, 701, 14.0)


def _guarda(P):
    """Quando si tolgono triangoli, occhi e bocca contano più del resto."""
    w = _capo(P); occhi = np.linalg.norm((specchia(w) - V(0.035, 0.0065, 0.085)) * V(1, 1.2, 0.5), axis=1); bocca = np.linalg.norm((w - V(0, -0.0705, 0.090)) * V(0.8, 1, 0.5), axis=1)
    return 1 + 14 * np.clip(1 - (np.minimum(occhi, bocca) - 0.022) / 0.020, 0, 1)


testa.importa = _guarda


# ------------------------------------------------------------------ quello che manca alla lama rotta: sta su da solo, a pezzi, dove dovrebbe essere
TAGLI = ((2.350, 0.9), (2.440, -0.5), (2.535, 0.7), (2.640, -0.3), (9.0, 0.0)); MEZZI = (2.370, 2.475, 2.590, 2.735)


def scheggia(k):
    def f(p, st):
        s = Coccio(p); u, v, w = -p[:, 0], p[:, 1] + MEZZI[k], np.abs(p[:, 2]); _, yb, _, mezzo, y1, sp, _ = LAME[1]; rotto = 0.030 * (rumore(p, 13.0, 91 + k) - 0.5) + 0.014 * (rumore(p, 31.0, 95 + k) - 0.5)
        sotto, sopra = ((c + m * u + rotto * (1 if i == k else -1) - v) * (1 if i == k else -1) / np.hypot(1, m) for i, (c, m) in ((k, TAGLI[k]), (k + 1, TAGLI[k + 1])))
        s.piu(np.maximum(_lama_trono(u, v, w, yb, mezzo, y1, sp, True), np.maximum(sotto, sopra) + 0.005), 0, 0); return s.fine(0.0024, 731 + k, 14.0)
    return f


# ------------------------------------------------------------------ l'arma: il segno del regno, in cima a un'asta
def giuramento(p, st):
    """La spada dei giuramenti: lama, elsa e anello spezzato, montati su un'asta di lacca. Una scheggia manca dal filo."""
    s = Coccio(p); x, y, z = p.T; _asta(p, s, -1.10, 1.12, 0.0235)
    for h, r_, a in ((-1.060, 0.034, 0.030), (-0.300, 0.032, 0.012), (0.330, 0.032, 0.012), (0.700, 0.033, 0.014), (1.060, 0.042, 0.040)):
        s.piu(np.maximum(np.hypot(x, z) - r_, np.abs(y - h) - a), 0.004, 4)
    s.piu(np.maximum((np.abs(x) + np.abs(z) - 0.030 * np.clip((-1.08 - y) / -0.12 + 1.0, 0, 1)) * 0.7, np.maximum(-1.20 - y, y + 1.085)), 0.003, 4)                                      # il puntale
    larga = np.interp(y, [1.14, 1.24, 1.72, 1.96, 2.08], [0.052, 0.062, 0.070, 0.050, 0.001]); filo = np.maximum((np.abs(x) - larga) * 0.90, np.abs(z) - 0.0235 * np.clip(1.12 - np.abs(x) / np.maximum(larga, 0.004), 0, 1) - 0.0015)
    lama = np.maximum(filo, np.maximum(1.10 - y, y - 2.085)); lama = np.maximum(lama, np.where(x > 0, 0.0230 - np.hypot(x - 0.074, (y - 1.560) * 0.9), -1)); s.piu(lama, 0.002, 0)
    s.piu(np.maximum(np.abs(x) - 0.0085, np.maximum(np.abs(z) - 0.0245, np.maximum(1.16 - y, y - 1.86))), 0.003, 4)                                                                  # la vena d'oro
    ro = np.hypot(x, y - 1.330); an = np.arctan2(x, y - 1.330); ring = np.hypot(np.maximum(np.abs(ro - 0.185) - 0.010, 0), z) - 0.0190; ring = np.maximum(ring, -np.maximum(np.maximum(0.52 - an, an - 1.22), 0.08 - ro) + 0.012 * np.cos(ro * 260)); s.piu(ring, 0.004, 4)
    for b in np.arange(9) * (2 * np.pi / 9) + 0.25:                                                                                                                                 # le spine dell'anello
        if 0.35 < b < 1.40: continue
        s.piu(capsula(p, V(np.sin(b) * 0.196, 1.330 + np.cos(b) * 0.196, 0), V(np.sin(b) * 0.236, 1.330 + np.cos(b) * 0.236, 0), 0.0125, 0.0030), 0.003, 4)
    s.piu(catena(np.stack([np.abs(x), y, z], 1), *curva([(0.0, 1.120, 0), (0.075, 1.122, 0), (0.118, 1.158, 0), (0.108, 1.196, 0)], [0.0270, 0.0220, 0.0170, 0.0090]), 0.003), 0.004, 4); s.piu(np.linalg.norm(p - V(0, 1.120, 0.026), axis=1) - 0.0200, 0.002, 6)
    return s.fine(0.0012, 721, 16.0)


FIGURE = {'sedeva_1': {'fam': 'sedeva', 'seme': 0, 'testa': testa}}
PARTI = {'sedeva': {
    'busto': (0, 'chest', busto, (-0.42, 1.36, -0.34), (0.42, 2.10, 0.36), 0.0068, 12500, False),
    'schienale': (9, 'chest', schienale, (-1.02, 1.09, -0.42), (1.02, 3.56, -0.22), 0.0078, 10800, False),
    'vita': (6, 'spine', vita, (-0.25, 1.30, -0.21), (0.25, 1.63, 0.18), 0.0085, 700, False),
    'bacino': (3, 'hips', bacino, (-0.40, 0.30, -0.70), (0.40, 1.45, 0.38), 0.0076, 6400, False),
    'coscia': (2, 'thigh_L', coscia, (-0.03, 0.40, -0.50), (0.50, 1.34, 0.42), 0.0082, 3600, True),
    'stinco': (7, 'shin_L', stinco, (-0.01, 0.08, -0.29), (0.32, 0.88, 0.20), 0.0070, 1700, True),
    'piede': (7, 'foot_L', piede, (0.01, -0.03, -0.26), (0.32, 0.24, 0.26), 0.0068, 1300, True),
    'braccio': (1, 'upper_arm_L', braccio, (0.14, 1.64, -0.36), (0.70, 2.22, 0.20), 0.0074, 3600, True),
    'avambraccio': (4, 'forearm_L', avambraccio, (0.52, 1.75, -0.24), (0.96, 2.04, 0.06), 0.0064, 1300, True),
    'collo': (6, 'neck', collo, (-0.13, 1.92, -0.16), (0.13, 2.16, 0.10), 0.0080, 200, False),
    'testa': (8, 'head', None, (-0.25, 1.60, -0.24), (0.25, 2.62, 0.32), 0.0048, 10500, False),
    'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
}}
ARMI = {
    'arma_giuramento': (giuramento, (-0.27, -1.24, -0.07), (0.27, 2.12, 0.07), 0.0064, 3400),
    **{'scheggia_sedeva_%d' % k: (scheggia(k), (-0.14, -0.18, -0.06), (0.14, 0.20, 0.06), 0.0050, 420) for k in range(4)},
}
TINTE = {n: ((0.26, 0.27, 0.36), (0.36, 0.030, 0.045), (0.36, 0.36, 0.44), (0.070, 0.055, 0.066), (0.62, 0.42, 0.13), (0.80, 0.78, 0.74), (0.50, 0.03, 0.05), (1.5, 0.9, 3.0)) for n in ('sedeva', 'arma_giuramento', 'scheggia_sedeva_0', 'scheggia_sedeva_1', 'scheggia_sedeva_2', 'scheggia_sedeva_3')}
