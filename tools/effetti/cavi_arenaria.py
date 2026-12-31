"""I guerrieri d'arenaria della Distesa: statue che il vento ha mangiato per secoli. Le parti di `arenaria_1` (il soldato: turbante, velo sul viso, mantellina) e
`arenaria_2` (il campione: barba a riccioli, e dietro la testa il cappuccio aperto di un cobra di pietra, rotto da un lato), con la scimitarra e il falcione (terrecotte.py).

Materiali: 0 pietra, 1 pietra che era dipinta (la stoffa), 2 corazza a squame, 3 pietra scura (barba, cuoio, legno), 4 oro, 8 brace.
"""
from cavi_forme import *
from cavi_forme import _volto
from cavi_argilla import _lungo_stinco, _capo
from cavi_bronzo import _rombo, _tacche, _asta

ZC = -0.022


def _vento(s, p, seme, quanto=1.0, fondo=0.012):
    """Quello che il vento toglie: scalini d'erosione lungo gli strati, e i buchi fitti che si aprono dove la pietra è più tenera (`fondo`: quanto possono entrare)."""
    y = p[:, 1] + 0.030 * (rumore(p, 3.0, seme) - 0.5) + 0.010 * (rumore(p, 11.0, seme + 1) - 0.5); k = (y * 15.0) % 1.0
    s.d = s.d + 0.0055 * quanto * liscio(0.55, 0.95, k) * liscio(0.35, 0.70, rumore(p, 5.0, seme + 2))
    s.d = s.d + liscio(0.60, 0.72, rumore(p, 4.2, seme + 3)) * liscio(0.52, 0.72, rumore(p, 27.0, seme + 4)) * fondo * quanto


def _drappo(a, pieghe, seme, fondo=0.012):
    """Pieghe pesanti che scendono: quanto sporge la stoffa a questo angolo."""
    return fondo * (0.62 * np.cos(a * pieghe + 1.3 * np.sin(a * 2.0 + seme)) + 0.38 * np.cos(a * pieghe * 2.3 + seme * 1.7))


# ------------------------------------------------------------------ il corpo
def busto(p, st):
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z - ZC); g = 1.05 if st.get('campione') else 1.0; q = specchia(p)
    yy = [1.40, 1.48, 1.58, 1.70, 1.80, 1.88, 1.94, 1.99]; rx = np.interp(y, yy, [0.186, 0.190, 0.214, 0.246, 0.254, 0.230, 0.172, 0.108]) * g; rz = np.interp(y, yy, [0.146, 0.150, 0.166, 0.184, 0.184, 0.162, 0.128, 0.098]) * g
    corpo = ovale(p, (0, ZC), rx, rz); s.piu(np.maximum(corpo, np.maximum(1.418 - y, y - 1.985)), 0, 2 if st.get('campione') else 1)
    if st.get('campione'):                                     # corazza a squame, una fila sull'altra
        fila = (1.93 - y) / 0.052; k = np.floor(fila); col = a / (2 * np.pi) * 26 + 0.5 * (k % 2); u = (col - np.floor(col) - 0.5) * 2
        s.d = s.d - 0.0100 * np.clip(1 - np.abs(u) ** 2.4, 0, 1) ** 0.5 * (fila - k) * (np.abs(corpo) < 0.03)
        s.piu(np.maximum(np.abs(corpo - 0.006) - 0.013, np.abs(y - 1.436) - 0.018), 0.004, 4)
        # il collare: un serpente che si morde la coda, spesso, con la gemma al centro
        cc = (p - V(0, 1.888, 0.020)) @ giro(0, 24); s.piu(anello(cc * V(1, 1, 1.12), (0, 0, -0.040), 1, 0.178, 0.0260) - 0.0040 * np.cos(np.arctan2(cc[:, 0], cc[:, 2]) * 34), 0.004, 4)
        s.piu(ellissoide(p, (0, 1.812, 0.188), (0.040, 0.046, 0.034)), 0.006, 4); s.scava(np.linalg.norm(p - V(0, 1.812, 0.222), axis=1) - 0.0200)
    else:
        # la veste incrociata, la fascia di traverso, il disco sul petto
        for verso, sp in ((1, 0.007), (-1, 0.012)):
            t = (x * verso + (y - 1.72) * 0.62) / np.sqrt(1 + 0.62 ** 2); s.piu(np.maximum(np.maximum(np.abs(corpo - sp) - 0.009, np.abs(t) - 0.030), -z), 0.004, 1)
        t = (x * 0.80 - (y - 1.66)) / np.sqrt(1.64); s.piu(np.maximum(np.abs(corpo - 0.016) - 0.012 - 0.0045 * np.cos(t * 260), np.abs(t) - 0.046), 0.004, 3)
        c = V(0.0, 1.700, 0.0); n = np.stack([np.arctan2(x, z - ZC) * 0.21, y - 1.700, corpo], 1); r = np.hypot(n[:, 0], n[:, 1]); an = np.arctan2(n[:, 0], n[:, 1])
        s.piu(np.maximum(np.maximum(r - 0.078 - 0.010 * np.abs(np.cos(an * 6)), np.abs(corpo - 0.030) - 0.012 - 0.005 * np.cos(an * 12) * (r > 0.036)), -z), 0.004, 4); s.scava(np.maximum(r - 0.021, 0.018 - corpo) + np.maximum(-z, 0) * 4)
    # la mantellina sulle spalle: ricade a pieghe, l'orlo è sbrecciato
    e = ellissoide(p, (0, 1.700, -0.032), (0.352 * g, 0.330, 0.250 * g)); al = np.arctan2(x, z + 0.032)
    orlo = 1.812 - 0.030 * np.cos(al * 2) + 0.050 * (rumore(p, 9.0, 21) - 0.5) + 0.020 * (rumore(p, 30.0, 22) - 0.5) + 0.075 * liscio(0.6, 1.0, np.cos(al))
    s.piu(np.maximum(e - _drappo(al, 13, 2.0, 0.0090) * liscio(1.95, 1.84, y), orlo - y), 0.004, 1)
    s.piu(catena(p, *curva([(np.sin(b) * 0.150, 1.948 + 0.030 * np.cos(b + np.pi) + 0.006 * np.sin(3 * b), -0.034 + np.cos(b) * 0.128) for b in np.linspace(0, 2 * np.pi, 13)], [0.030] * 13, 2), 0.004) - 0.0050 * np.cos(al * 17 + y * 90), 0.006, 1)
    s.scava(np.maximum(corpo + 0.020, y - 1.80)); s.scava(np.maximum(np.linalg.norm(q - V(0.300, 1.886, -0.086), axis=1) - 0.088, 0.205 - np.abs(x))); s.scava(np.maximum(np.hypot(x, z + 0.040) - 0.084, 1.92 - y))
    _vento(s, p, 40 + st['seme'], 0.9)
    return s.fine(0.0035, 411 + st['seme'], 13.0, 0.0060)


def vita(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.016; corpo = ovale(p, (0, zc), 0.164, 0.132); fuori, vuoto = tappi(corpo, y, 1.335, 1.600, 0.13, 0.13, 0.018); s.piu(fuori, 0, 1)
    a = np.arctan2(x, z - zc)
    for i, (h, inc) in enumerate(((1.375, 0.020), (1.412, -0.026), (1.446, 0.012))):                                     # la fascia: tre giri di stoffa ritorta
        s.piu(np.hypot(np.maximum(np.abs(y - h - inc * np.sin(a + i)) - 0.010, 0), corpo - 0.006) - 0.0165 - 0.0035 * np.cos(a * 9 + (y - h) * 150 + i), 0.003, 1)
    s.scava(vuoto); return s.fine(0.0025, 421 + st['seme'], 13.0)


def bacino(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.036; corpo = ovale(p, (0, zc), np.interp(y, [1.10, 1.20, 1.32, 1.42], [0.150, 0.196, 0.192, 0.176]), np.interp(y, [1.10, 1.20, 1.32, 1.42], [0.120, 0.150, 0.150, 0.138]))
    fuori, vuoto = tappi(corpo, y, 1.120, 1.415, 0.07, 0.13, 0.018); s.piu(fuori, 0, 1); a = np.arctan2(x, z - zc)
    s.piu(np.maximum(np.abs(corpo - 0.012) - 0.015, np.abs(y - 1.352 + 0.018 * np.cos(a)) - 0.030), 0.004, 3)                       # la cintura larga
    s.piu(ellissoide(p, (0, 1.336, 0.146), (0.052, 0.046, 0.026)), 0.004, 4); s.piu(anello(p, (0, 1.336, 0.160), 2, 0.034, 0.0075), 0.002, 4)
    # due lembi di stoffa, davanti e dietro, a pieghe
    for dz, giu in ((0.150, 0.900), (-0.224, 0.915)):
        v = z - dz - 0.20 * (1.34 - y) * np.sign(dz) - 0.0100 * np.cos(x * 62 + 1.1); largo = 0.088 + 0.10 * np.clip(1.34 - y, 0, 1); sotto = giu + 0.030 * np.abs(np.sin(x * 26 + dz * 9)) + 0.030 * (rumore(p, 14.0, 77) - 0.5)
        s.piu(np.maximum(np.maximum(np.abs(v) - 0.0185, np.abs(x) - largo), np.maximum(sotto - y, y - 1.350)), 0.004, 1)
    s.scava(vuoto); _vento(s, p, 50 + st['seme'], 0.6, 0.006)
    return s.fine(0.0026, 431 + st['seme'], 13.0, 0.0055)


def coscia(p, st):
    """La veste spaccata: ogni gamba porta il suo mezzo lembo, che si allarga fin quasi al ginocchio."""
    s = Coccio(p); x, y, z = p.T; hx, hz = 0.150, -0.047; ro = np.hypot(x - hx, z - hz)
    r = np.interp(y, [0.66, 0.76, 0.90, 1.05, 1.18, 1.25], [0.070, 0.076, 0.092, 0.108, 0.108, 0.070]); fuori, vuoto = tappi(ro - r, y, 0.690, 1.236, 0.072, 0.0, 0.018); s.piu(fuori, 0, 1)
    zc = -0.040; a = np.arctan2(x, z - zc); k = np.clip((1.30 - y) / 0.55, 0, 1); giu = 0.790 + 0.055 * (rumore(p, 8.0, 31 + st['seme']) - 0.5) + 0.022 * (rumore(p, 27.0, 32) - 0.5) + 0.050 * np.cos(a * 2)
    falda = ovale(p, (0, zc), 0.218 + 0.100 * k, 0.178 + 0.120 * k) - _drappo(a, 15, 3.0 + st['seme'], 0.017) * (0.35 + 0.65 * k); dentro_ = 0.020 + 0.035 * k - x
    s.piu(np.maximum(np.maximum(falda, np.maximum(giu - y, y - 1.292)), dentro_), 0.003, 1); s.meno(np.maximum(np.maximum(falda + 0.022, dentro_ + 0.022), y - giu - 0.045), 0.004)
    if st.get('campione'):                                     # sopra, due file di squame
        for h, sfasa in ((1.205, 0.0), (1.125, 0.5)):
            u = (a / (2 * np.pi) * 20 + sfasa) % 1.0 * 2 - 1; s.piu(np.maximum(np.maximum(falda - 0.016 - 0.17 * (h + 0.06 - y), h - 0.045 + 0.034 * u * u - y), np.maximum(y - 1.290, 0.026 - x)), 0.002, 2)
    s.scava(vuoto); _vento(s, p, 60 + st['seme'], 0.8)
    return s.fine(0.0030, 441 + st['seme'], 13.0, 0.0050)


def stinco(p, st):
    s = Coccio(p); u, w, l = _lungo_stinco(p); ro = np.linalg.norm(w, axis=1); an = np.arctan2(w[:, 0], w[:, 2])
    r = np.interp(u, [-0.08, 0.0, 0.07, 0.17, 0.30, 0.44, 0.55, 0.60], [0.066, 0.080, 0.084, 0.092, 0.078, 0.064, 0.064, 0.074]); passo = (u + an * 0.052 / (2 * np.pi)) / 0.052; fascia = passo - np.floor(passo)
    fuori, vuoto = tappi(ro - r - 0.0085 * fascia ** 0.7, u, -0.020, 0.580, 0.075, 0.045, 0.017); s.piu(fuori, 0, 1)                    # fasce di stoffa avvolte
    if st.get('campione'):                                     # lo schiniere: una testa di serpente sul ginocchio
        c = GINOCCHIO; q = specchia(p - c); s.piu(ellissoide(q, (0, 0.006, 0.066), (0.066, 0.074, 0.046)), 0.010, 0); s.piu(ellissoide(q, (0.0, -0.060, 0.086), (0.044, 0.050, 0.034)), 0.012, 0)
        s.piu(catena(q, *curva([(0.012, 0.074, 0.090), (0.050, 0.046, 0.094), (0.058, 0.000, 0.090)], [0.0110, 0.0120, 0.0060]), 0.003), 0.004, 4); s.scava(ellissoide(q, (0.033, 0.012, 0.106), (0.0135, 0.0100, 0.0160)))
        s.piu(np.maximum(np.maximum(np.abs(ro - r - 0.016) - 0.011, np.abs(an) - 0.95 + 0.6 * u), np.maximum(0.10 - u, u - 0.47)), 0.004, 2)
    else:
        s.piu(ellissoide(p, tuple(GINOCCHIO + V(0, 0.004, 0.052)), (0.066, 0.078, 0.040)), 0.012, 3)
    s.scava(vuoto); _vento(s, p, 70 + st['seme'], 0.6, 0.007)
    return s.fine(0.0026, 451 + st['seme'], 13.0, 0.0050)


def piede(p, st):
    s = Coccio(p); x, y, z = p.T; c = CAVIGLIA                 # la babbuccia con la punta che si arriccia
    s.piu(ellissoide(p, (0.148, 0.062, -0.078), (0.058, 0.062, 0.074))); s.piu(ellissoide(p, (0.156, 0.046, 0.026), (0.062, 0.046, 0.092)), 0.030)
    s.piu(catena(p, *curva([(0.158, 0.040, 0.070), (0.160, 0.042, 0.122), (0.160, 0.076, 0.158), (0.160, 0.104, 0.140)], [0.0420, 0.0300, 0.0170, 0.0060]), 0.004), 0.016)
    h = np.hypot(x - c[0], (z - c[2]) * 0.95); s.piu(np.maximum(h - np.interp(y, [0.04, 0.11, 0.20], [0.058, 0.062, 0.078]), fra(p, 0.03, 0.196)), 0.020); s.piu(np.maximum(np.abs(h - 0.080) - 0.011, np.abs(y - 0.186) - 0.012), 0.003, 1)
    s.piu(np.maximum(np.abs(s.d) - 0.006, np.abs(y - 0.020) - 0.010), 0.002, 3); s.d = np.maximum(s.d, 0.004 - y)
    s.scava(np.maximum(h - np.interp(y, [0.12, 0.196], [0.046, 0.066]), 0.126 - y))
    return s.fine(0.0025, 461 + st['seme'], 13.0, 0.0040)


def braccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.088; ro = np.hypot(h, f); an = np.arctan2(f, h)
    r = np.interp(x, [0.24, 0.32, 0.45, 0.60], [0.076, 0.084, 0.076, 0.066]); fuori, vuoto = tappi(ro - r, x, 0.268, 0.590, 0.05, 0.075, 0.017); s.piu(fuori, 0, 1)
    orlo = 0.505 + 0.040 * (rumore(p, 11.0, 91) - 0.5) + 0.016 * np.cos(an * 3); manica = ro - np.interp(x, [0.20, 0.30, 0.42, 0.54], [0.092, 0.112, 0.112, 0.130]) - _drappo(an, 9, 4.0, 0.0080) * liscio(0.28, 0.44, x)
    s.piu(np.maximum(manica, np.maximum(0.225 - x, x - orlo)), 0.003, 1); s.meno(np.maximum(np.maximum(manica + 0.020, orlo - 0.035 - x), 0.074 - ro), 0.004)      # la manica larga e corta
    # la spalla: soldato una lastra curva, campione tre file di squame a coda di cobra
    if st.get('campione'):
        for i in range(4):
            x0 = 0.215 + 0.062 * i; u = (an / (2 * np.pi) * 14 + 0.5 * (i % 2)) % 1.0 * 2 - 1; g = ro - 0.158 + 0.012 * i - 0.20 * (x - x0)
            s.piu(np.maximum(np.maximum(g, np.maximum(x0 - 0.01 - x, x - x0 - 0.088 + 0.030 * u * u)), -0.35 - np.cos(an)), 0.002, 2)
        s.piu(np.maximum(np.maximum(np.abs(ro - 0.166) - 0.017, np.abs(x - 0.222) - 0.016), -0.35 - np.cos(an)), 0.003, 4)
    else:
        for i in range(2):
            x0 = 0.215 + 0.092 * i; g = ro - 0.146 + 0.010 * i - 0.12 * (x - x0); s.piu(np.maximum(np.maximum(g, np.maximum(x0 - x, x - x0 - 0.112 + 0.022 * np.abs(np.sin(an * 2)))), -0.25 - np.cos(an)), 0.003, 0 if i else 3)
    s.scava(np.maximum(vuoto, 0.255 - x)); _vento(s, p, 80 + st['seme'], 0.8)
    return s.fine(0.0028, 471 + st['seme'], 13.0, 0.0050)


def avambraccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; ro = np.hypot(h, f); an = np.arctan2(f, h)
    r = np.interp(x, [0.55, 0.60, 0.68, 0.78, 0.86, 0.90, 0.93], [0.080, 0.080, 0.078, 0.066, 0.056, 0.056, 0.062]); fuori, vuoto = tappi(ro - r, x, 0.566, 0.916, 0.080, 0.045, 0.017); s.piu(fuori, 0, 1)
    if st.get('campione'):                                     # il serpente che gira attorno al braccio
        t = np.linspace(0, 1, 22); s.piu(catena(p, [(0.600 + 0.270 * k, 1.892 + np.cos(k * 15) * (0.090 - 0.024 * k), -0.090 + np.sin(k * 15) * (0.090 - 0.024 * k)) for k in t], list(0.0110 + 0.0075 * np.sin(np.pi * np.clip(t * 1.05, 0, 1)) ** 0.6), 0.002), 0.004, 4)
    else:
        for u in (0.630, 0.690, 0.750, 0.810, 0.868):
            s.piu(np.maximum(np.abs(ro - r - 0.004) - 0.0105, np.abs(x - u - 0.010 * np.sin(an + u * 50)) - 0.019), 0.003, 3)
    s.scava(vuoto); _vento(s, p, 90 + st['seme'], 0.5, 0.006)
    return s.fine(0.0024, 481 + st['seme'], 13.0, 0.0045)


def collo(p, st):
    s = Coccio(p); x, y, z = p.T; zz = z + 0.040 - 0.10 * (y - 2.0); fuori, vuoto = tappi(np.hypot(x, zz) - 0.074, y, 1.950, 2.125, 0.05, 0.05, 0.017); s.piu(fuori, 0, 0); s.scava(vuoto)
    return s.fine(0.0018, 491 + st['seme'], 14.0)


# ------------------------------------------------------------------ le teste
def _viso(p, st):
    """Il viso di sotto, mangiato dal vento: resta la forma, i lineamenti sono quasi andati."""
    w = _capo(p); s = Coccio(p); v = _volto(w, Pezzi()); s.d = v.d * SCALA_T; s.m = np.zeros(len(p)); s.d = s.d + 0.0060 * liscio(0.45, 0.75, rumore(w, 13.0, 141)); return s, w


def testa_velata(p, st):
    s, w = _viso(p, st); q = specchia(w); x, y, z = w.T; sc = lambda d: d * SCALA_T; a = np.arctan2(x, z + 0.010)
    # il velo: copre naso e bocca e scende sul petto, a pieghe
    velo = np.minimum(ellissoide(w, (0, -0.052, 0.020), (0.088, 0.112, 0.102)), np.maximum(ovale(w, (0, 0.012), 0.080 + 0.16 * np.clip(-0.06 - y, 0, 1), 0.092 + 0.12 * np.clip(-0.06 - y, 0, 1)), y + 0.03)) - 0.0040 * np.cos(a * 13 + y * 34)
    s.piu(sc(np.maximum(np.maximum(np.abs(velo) - 0.0090, y + 0.014 - 0.022 * np.cos(a)), -0.158 - y + 0.016 * np.abs(np.sin(a * 4)))), 0.003, 1)
    # il turbante: giri di stoffa uno sull'altro, la punta del copricapo che spunta in mezzo, il capo che pende da un lato
    for i, (h, rr, inc) in enumerate(((0.046, 0.0300, 0.24), (0.066, 0.0310, -0.22), (0.090, 0.0300, 0.12), (0.112, 0.0270, -0.10))):
        t = w - V(0, h, -0.010); t = np.stack([t[:, 0], t[:, 1] - inc * t[:, 0] * (0.9 if i < 3 else 0.6), t[:, 2]], 1); R = 0.092 - 0.016 * max(0, i - 1) - (0.010 if i == 3 else 0)
        s.piu(sc(np.hypot(np.hypot(t[:, 0], t[:, 2] * 0.92) - R, t[:, 1] * 1.15) - rr - 0.0035 * np.cos(a * 4 + np.arctan2(t[:, 1], np.hypot(t[:, 0], t[:, 2]) - R) * 5 + i * 2)), 0.005, 1)
    s.piu(sc(catena(w, *curva([(0, 0.100, -0.010), (0, 0.150, -0.014), (0, 0.190, -0.024)], [0.0560, 0.0360, 0.0060]), 0.003)), 0.004, 3)
    s.piu(sc(np.maximum(np.hypot(x * 1.0, y - 0.074) - 0.0230 - 0.0040 * np.cos(np.arctan2(x, y - 0.074) * 6), np.abs(z - 0.118) - 0.0110)), 0.004, 4)
    s.piu(sc(catena(w, *curva([(-0.076, 0.052, -0.050), (-0.106, 0.000, -0.062), (-0.112, -0.070, -0.058), (-0.104, -0.135, -0.040)], [0.0220, 0.0230, 0.0240, 0.0130]), 0.004, schiaccia=(1.0, 1.0, 0.55)) - 0.0030 * np.cos(z * 190)), 0.004, 1)
    # gli occhi: due fessure in ombra col lume in fondo
    s.scava(sc(np.maximum(ellissoide(q, (0.0345, 0.0085, 0.086), (0.0200, 0.0080, 0.034), giro(2, 10)), 0.045 - q[:, 2]))); s.scava(sc(np.linalg.norm(w - V(0, -0.02, -0.01), axis=1) - 0.056)); s.scava(np.maximum(np.hypot(p[:, 0], p[:, 2] + 0.030) - 0.066, p[:, 1] - CRANIO[1] + 0.085))
    _vento(s, p, 100 + st['seme'], 0.5, 0.007)
    return s.fine(0.0020, 501 + st['seme'], 16.0, 0.0035)


def testa_cobra(p, st):
    """Il campione: l'elmo è un cobra. La testa del serpente si alza sulla fronte, il cappuccio si apre dietro la nuca, largo come le spalle; da un lato la pietra è caduta."""
    s, w = _viso(p, st); q = specchia(w); x, y, z = w.T; sc = lambda d: d * SCALA_T; a = np.arctan2(x, z + 0.010)
    # la barba, a file di riccioli
    ba = np.maximum(catena(w, *curva([(0, -0.050, 0.064), (0, -0.110, 0.072), (0, -0.170, 0.078), (0, -0.222, 0.078)], [0.0560, 0.0580, 0.0480, 0.0300]), 0.010, schiaccia=(0.86, 1, 1.12)), y + 0.052 - 1.9 * x * x * 4)
    s.piu(sc(ba - 0.0050 * np.abs(np.cos(x * 150)) * np.abs(np.cos(y * 118 + 1.57 * (np.floor(x * 150 / np.pi + 0.5) % 2)))), 0.003, 3)
    # la calotta e la fascia
    s.piu(sc(np.maximum(ellissoide(w, (0, 0.034, -0.014), (0.0990, 0.1130, 0.1090)), 0.040 - y + 0.030 * liscio(0.04, -0.05, z) - 0.060 * liscio(0.0, -0.08, z))), 0.002, 0); s.piu(sc(anello((w - V(0, 0.048, -0.012)) * V(1, 1, 0.90), (0, 0, 0), 1, 0.1010, 0.0100)), 0.002, 4)
    # il cobra: collo che sale dalla fronte, testa appiattita, occhi accesi
    s.piu(sc(catena(w, *curva([(0, 0.052, 0.098), (0, 0.100, 0.106), (0, 0.142, 0.098), (0, 0.176, 0.118)], [0.0200, 0.0230, 0.0200, 0.0180]), 0.004)), 0.006, 0)
    t = (w - V(0, 0.190, 0.136)) @ giro(0, 14); s.piu(sc(ellissoide(t, (0, 0, 0.004), (0.0330, 0.0200, 0.0440))), 0.008, 0); s.piu(sc(ellissoide(t, (0, -0.004, 0.036), (0.0200, 0.0135, 0.0240))), 0.008, 0)
    s.scava(sc(np.linalg.norm(specchia(t) - V(0.0215, 0.0085, 0.0250), axis=1) - 0.0085))
    # il cappuccio
    h = y - 0.035; larghezza = np.interp(h, [-0.26, -0.20, -0.10, 0.03, 0.13, 0.20, 0.245], [0.060, 0.130, 0.200, 0.226, 0.190, 0.110, 0.012]); piega = -0.118 + 0.55 * np.clip(np.abs(x) - 0.03, 0, 1) ** 1.25 - 0.20 * np.clip(h, 0, 1) ** 1.5 + 0.10 * np.clip(-h, 0, 1)
    bordo = (np.abs(x) - larghezza) * 0.80; foglia = np.abs(z - piega) - 0.0170 * liscio(0.030, -0.080, bordo) - 0.0070; cost = 0.0050 * np.abs(np.cos(h * np.pi / 0.042 - np.abs(x) * 6.0)) ** 0.8 * liscio(0.0, -0.03, bordo)
    rotto = 0.62 * x + 0.60 * h - 0.150 - 0.045 * (rumore(w, 17.0, 151) - 0.5) - 0.016 * (rumore(w, 52.0, 152) - 0.5)                                # il pezzo caduto, in alto a sinistra
    capp = np.maximum(np.maximum(foglia - cost, bordo), np.maximum(-0.262 - h, rotto)); s.piu(sc(capp), 0.010, 0)
    s.piu(sc(np.maximum(np.maximum(np.abs(bordo + 0.004) - 0.0110, np.abs(z - piega) - 0.0170), np.maximum(-0.250 - h, rotto + 0.004))), 0.003, 4)
    for r0, r1, m in ((0.046, 0.030, 4), (0.018, -1.0, 8)):                                                                                     # l'occhio disegnato sul rovescio del cappuccio: di spalle guarda lui
        c = np.hypot(q[:, 0] - 0.108, h - 0.035); s.piu(sc(np.maximum(np.maximum(c - r0, r1 - c), np.maximum(np.abs(z - piega + 0.018) - 0.0125, rotto + 0.006))), 0.002, m)
    s.scava(sc(np.maximum(ellissoide(q, (0.0345, 0.0085, 0.086), (0.0205, 0.0085, 0.034), giro(2, 10)), 0.045 - q[:, 2]))); s.scava(sc(np.linalg.norm(w - V(0, -0.02, -0.01), axis=1) - 0.056)); s.scava(np.maximum(np.hypot(p[:, 0], p[:, 2] + 0.030) - 0.066, p[:, 1] - CRANIO[1] + 0.085))
    _vento(s, p, 110 + st['seme'], 0.55, 0.008)
    return s.fine(0.0020, 511 + st['seme'], 16.0, 0.0040)


# ------------------------------------------------------------------ le armi
def scimitarra(p, st):
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z); c = 0.62 * np.clip(y - 0.10, 0, 2) ** 2 * 0.34; t = np.clip((y - 0.08) / 1.16, 0, 1)          # il dorso piega indietro
    w = np.interp(y, [0.06, 0.12, 0.45, 0.85, 1.05, 1.18, 1.25], [0.040, 0.034, 0.040, 0.062, 0.066, 0.040, 0.0]) - _tacche(p, 71, 0.011); xx = x + c - 0.02
    s.piu(np.maximum(_rombo(xx + 0.012, z, w, 0.0160), np.maximum(0.06 - y, y - 1.25))); s.piu(np.maximum(np.maximum(np.abs(xx + 0.012 + w * 0.55) - 0.0095, np.abs(z) - 0.0125), np.maximum(0.10 - y, y - 1.00)), 0.004)
    s.piu(np.maximum(ro - 0.0210 - 0.0022 * np.cos(y * 2 * np.pi / 0.022 + np.arctan2(x, z)), np.maximum(-0.19 - y, y - 0.07)), 0.002, 3)
    s.piu(catena(p, *curva([(-0.092, 0.050, 0), (-0.040, 0.068, 0), (0.0, 0.070, 0), (0.045, 0.066, 0), (0.092, 0.096, 0)], [0.0090, 0.0200, 0.0260, 0.0200, 0.0080]), 0.003), 0.004, 4)
    s.piu(catena(p, *curva([(0, -0.185, 0), (0.012, -0.222, 0), (0.046, -0.232, 0)], [0.0250, 0.0270, 0.0100]), 0.004), 0.004, 4); return s.fine(0.0010, 521, 18.0)


def falcione(p, st):
    """Una lama larga e ricurva in cima all'asta, che esce dalla gola di un serpente."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z); _asta(p, s, -1.02, 1.30, 0.0215); h = y - 1.30
    w = np.interp(h, [-0.06, 0.02, 0.16, 0.34, 0.50, 0.60, 0.655], [0.030, 0.052, 0.080, 0.100, 0.078, 0.036, 0.0]) - _tacche(p, 72, 0.014); xx = x - 0.030 - 0.17 * np.clip(h, 0, 1) + 0.62 * np.clip(h, 0, 1) ** 2
    s.piu(np.maximum(_rombo(xx, z, w, 0.0190), np.maximum(-0.06 - h, h - 0.655)), 0.003)
    s.piu(catena(p, *curva([(-0.030, 1.520, 0), (-0.090, 1.560, 0), (-0.118, 1.630, 0)], [0.0230, 0.0170, 0.0030]), 0.003, schiaccia=(1, 1, 1.6)), 0.006)                     # l'uncino sul dorso
    t = np.linspace(0, 1, 15); s.piu(catena(p, [(np.sin(k * 14) * 0.030, 0.930 + 0.330 * k, np.cos(k * 14) * 0.030) for k in t], list(0.0130 + 0.010 * t), 0.002), 0.004, 4)     # le spire attorno all'asta
    s.piu(ellissoide(p, (0.004, 1.300, 0), (0.052, 0.072, 0.044)), 0.010, 4); s.scava(np.linalg.norm(np.stack([x - 0.026, y - 1.322, np.abs(z) - 0.036], 1), axis=1) - 0.0125)
    return s.fine(0.0012, 531, 18.0)
