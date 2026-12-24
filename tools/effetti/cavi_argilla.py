"""I soldati d'argilla: le parti di `coccio_1` e `coccio_2` (terrecotte.py)."""
from cavi_forme import *
from cavi_forme import _volto


# ------------------------------------------------------------------ le parti del soldato d'argilla
def busto(p, st):
    s = Coccio(p); x, y, z = p.T; q = specchia(p)
    zc = -0.024; a = np.arctan2(x, z - zc)
    yy = np.array([1.40, 1.47, 1.56, 1.70, 1.80, 1.88, 1.94, 2.00]); rx = np.interp(y, yy, [0.262, 0.248, 0.226, 0.258, 0.284, 0.270, 0.200, 0.120]); rz = np.interp(y, yy, [0.212, 0.200, 0.180, 0.196, 0.204, 0.186, 0.150, 0.110])
    corpo = ovale(p, (0, zc), rx, rz)
    pieno = np.maximum(corpo, fra(p, 1.455, 1.985))
    # la corazza: file di piastrine legate, fino alle spalle; sul davanti l'allacciatura
    basso = 1.90 - y
    giacca = np.maximum(lamelle(corpo - 0.006, basso, a / (2 * np.pi) + 0.5, 0.066, 24, 0.012), fra(p, 1.44, 1.865 - 0.10 * liscio(0.02, 0.20, np.abs(x)) * 0))
    s.piu(pieno, 0, 1); s.piu(giacca, 0.004, 2)
    # la tunica si incrocia sul petto: il bavero, un lembo sull'altro
    for lato, spinge in ((1.0, 0.0), (-1.0, 0.007)):
        bav = np.maximum(np.abs((x * lato - 0.012) * 0.80 + (y - 1.862) * 0.60 - 0.020) - 0.020, np.abs(corpo - 0.004 - spinge) - 0.007)
        s.piu(np.maximum(bav, np.maximum(1.80 - y, np.maximum(y - 1.985, -(z - zc)))), 0.004, 1)
    # l'orlo della corazza: un cordolo doppio
    s.piu(np.maximum(np.abs(ovale(p, (0, zc), rx + 0.010, rz + 0.010)) - 0.012, np.abs(y - 1.455) - 0.016), 0.006, 1)
    # le bretelle di cuoio sulle spalle, con la borchia
    bz = np.abs(np.abs(x) - 0.150) - 0.030
    s.piu(np.maximum(np.maximum(corpo - 0.022, bz), fra(p, 1.79, 1.99)), 0.006, 3)
    for zz in (0.150, -0.196):
        s.piu(ellissoide(q, (0.150, 1.812, zz + (0.012 if zz > 0 else -0.004)), (0.021, 0.021, 0.018)), 0.003, 4)
    # la sciarpa al collo: tre giri storti e il nodo di lato
    for i, (h, r, gr) in enumerate(((1.965, 0.128, 0.034), (1.998, 0.116, 0.031), (1.940, 0.142, 0.030))):
        w = (p - V(0.0, h, -0.040)) @ giro(0, (10, -6, 16)[i]) @ giro(2, (4, -5, -3)[i])
        s.piu(anello(w * V(1, 1, 1.10), (0, 0, 0), 1, r, gr) - 0.006 * np.cos(np.arctan2(w[:, 0], w[:, 2]) * 13 + w[:, 1] * 90), 0.012, 1)
    s.piu(ellissoide(p, (0.070, 1.945, 0.108), (0.036, 0.030, 0.028)), 0.012, 1)
    for dx, ln in ((0.0, 0.15), (0.034, 0.11)):
        s.piu(catena(p, *curva([(0.072 + dx * 0.5, 1.940, 0.122), (0.080 + dx, 1.880, 0.182), (0.078 + dx * 1.3, 1.930 - ln, 0.196)], [0.016, 0.022, 0.026]), 0.006, schiaccia=(1, 1, 1.9)), 0.008, 1)
    if st.get('buco'):                                         # il petto sfondato: un colpo antico, di lato, coi bordi a scheggia
        c = V(-0.120, 1.690, 0.165); o = (p - c) @ giro(1, 38)
        via = squarcio(o[:, :2], 5, 0.045, 0.125, 11) - 0.012 * (rumore(p, 46.0, 77) - 0.5)
        s.scava(np.maximum(corpo + SP + 0.004, np.linalg.norm((p - c) * V(1, 1, 0.8), axis=1) - 0.225)); s.scava(np.maximum(via, -o[:, 2] - 0.10))
    # il vuoto: sotto la corazza, alle ascelle, nel collo
    s.scava(np.maximum(corpo + SP + 0.004, fra(p, 1.40, 1.62)))
    s.scava(np.maximum(np.linalg.norm((q - V(0.292, 1.886, -0.086)) * V(1.0, 1, 1), axis=1) - 0.090, 0.200 - q[:, 0]))
    s.scava(np.maximum(np.hypot(x, z + 0.044) - 0.088, 1.93 - y))
    return s.fine(st.get('sbreccia', 0.0035), 11 + st['seme'])


def vita(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.018; a = np.arctan2(x, z - zc)
    corpo = ovale(p, (0, zc), 0.192, 0.158) - 0.004 * np.cos(a * 17 + 2 * np.sin(y * 40))
    fuori, vuoto = tappi(corpo, y, 1.335, 1.585, 0.07, 0.07)
    s.piu(fuori, 0, 1)
    # la fascia annodata: tre giri che si accavallano
    for h, g in ((1.375, 6), (1.415, -5), (1.455, 3)):
        w = (p - V(0, h, zc)) @ giro(2, g); s.piu(np.maximum(np.abs(ovale(w, (0, 0), 0.204, 0.170)) - 0.010, np.abs(w[:, 1]) - 0.021), 0.007, 1)
    s.scava(vuoto)
    return s.fine(0.003, 21 + st['seme'])


def bacino(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.036; a = np.arctan2(x, z - zc)
    corpo = ovale(p, (0, zc), np.interp(y, [1.16, 1.28, 1.40], [0.216, 0.232, 0.212]), np.interp(y, [1.16, 1.28, 1.40], [0.176, 0.190, 0.174]))
    fuori, vuoto = tappi(corpo, y, 1.175, 1.395, 0.09, 0.06)
    s.piu(fuori, 0, 1)
    # la cintura di cuoio con la fibbia a testa di belva e i chiodi
    s.piu(np.maximum(np.abs(ovale(p, (0, zc), 0.240, 0.198)) - 0.010, np.abs(y - 1.330) - 0.036), 0.006, 3)
    for b in np.linspace(0, 2 * np.pi, 15)[1:-1]:
        s.piu(np.linalg.norm(p - V(np.sin(b) * 0.250, 1.330, zc + np.cos(b) * 0.208), axis=1) - 0.0105, 0.002, 4)
    s.piu(scatola(p, (0, 1.330, 0.176), (0.052, 0.044, 0.016), 0.014), 0.004, 4)
    s.piu(anello(p, (0, 1.306, 0.198), 2, 0.026, 0.0068), 0.002, 4)
    s.piu(ellissoide(specchia(p), (0.021, 1.348, 0.190), (0.011, 0.008, 0.010)), 0.002, 4)
    # il grembiule davanti e dietro: due lembi corti, che le cosce non li tocchino
    for dz, lung in ((0.150, 1.02), (-0.230, 1.00)):
        lembo = scatola(p, (0, (1.30 + lung) / 2, dz + 0.10 * (1.30 - 1.16) * np.sign(dz)), (0.098, (1.30 - lung) / 2, 0.011), 0.008)
        lembo = np.maximum(lembo, lung + 0.030 * np.abs(np.cos(x * 34)) - y)
        s.piu(lamelle(lembo, 1.30 - y, x / 0.196 + 0.5, 0.062, 3, 0.009), 0.004, 2)
    s.scava(vuoto)
    return s.fine(0.003, 31 + st['seme'])


def coscia(p, st):
    """La coscia e la sua metà di gonna: due mezze campane che, a gambe ferme, si chiudono in una veste sola; camminando scorrono una accanto all'altra."""
    s = Coccio(p); x, y, z = p.T
    zc = -0.040; t = np.clip((1.24 - y) / 0.40, 0, 1.3)
    gamba, vg = tappi(np.linalg.norm(np.stack([(x - 0.150), (z + 0.047)], 1), axis=1) - np.interp(y, [0.66, 0.78, 1.0, 1.22], [0.082, 0.094, 0.108, 0.116]) - 0.004 * np.cos(np.arctan2(x - 0.15, z + 0.047) * 8), y, 0.690, 1.225, 0.07, 0.0)
    s.piu(gamba, 0, 0)
    # la veste sotto: si apre e fa le pieghe
    a = np.arctan2(x + 0.02, z - zc)
    pieghe = 0.012 * (0.3 + t) * (np.cos(a * 15 + 1.4 * np.sin(y * 7)) * 0.65 + np.cos(a * 27 + 1.0) * 0.35)
    veste = ovale(p, (0.0, zc), 0.246 + 0.088 * t, 0.200 + 0.100 * t) - pieghe
    orlo = 0.800 + 0.012 * np.cos(a * 15)
    s.piu(np.maximum(np.maximum(veste, np.maximum(orlo - y, y - 1.21)), 0.012 - x), 0.006, 1)
    # i cosciali di lamelle sopra la veste, più corti
    cos_ = ovale(p, (0.0, zc), 0.262 + 0.072 * t, 0.216 + 0.082 * t)
    cos_ = lamelle(cos_, 1.24 - y, a / (2 * np.pi), 0.066, 24, 0.012)
    taglio = 0.905 + 0.050 * liscio(0.6, 0.0, np.abs(np.abs(a) - np.pi / 2)) * 0 + 0.02 * np.cos(a * 4)
    s.piu(np.maximum(np.maximum(cos_, np.maximum(taglio - y, y - 1.205)), 0.016 - x), 0.004, 2)
    # vuota sotto la gonna
    s.scava(np.maximum(np.maximum(veste + SP + 0.004, y - 1.02), np.maximum(0.026 - x, 0.094 + 0.012 - np.hypot(x - 0.150, z + 0.047))))
    s.scava(vg)
    s.scava(np.maximum(np.linalg.norm(p - V(0.12, 1.26, -0.045), axis=1) - 0.125, 1.13 - y))
    return s.fine(st.get('sbreccia', 0.0035), 41 + st['seme'])


def _lungo_stinco(p):
    """Metri lungo lo stinco (0 al ginocchio) e distanza dal suo asse."""
    asse = CAVIGLIA - GINOCCHIO; l = np.linalg.norm(asse); asse = asse / l
    w = p - GINOCCHIO; u = w @ asse; fuori = w - u[:, None] * asse
    return u, fuori, l


def stinco(p, st):
    s = Coccio(p); u, w, l = _lungo_stinco(p)
    r = np.interp(u, [-0.10, 0.0, 0.10, 0.22, 0.42, 0.54, 0.60], [0.070, 0.098, 0.094, 0.100, 0.076, 0.064, 0.068]); an = np.arctan2(w[:, 0], w[:, 2])
    d = np.linalg.norm(w - np.stack([np.zeros(len(p)), np.zeros(len(p)), -0.018 * np.exp(-((u - 0.22) / 0.12) ** 2)], 1), axis=1) - r
    # le fasce arrotolate, un giro sull'altro
    k = u * 21.0 + an / (2 * np.pi); f = k - np.floor(k)
    d = d - 0.0070 * f * liscio(0.10, 0.14, u) * liscio(0.545, 0.52, u)
    fuori, vuoto = tappi(d, u, -0.020, 0.575, 0.085, 0.05)
    s.piu(fuori, 0, 1)
    # la ginocchiera: un guscio che sale a coprire il ginocchio, con la borchia
    g = p - GINOCCHIO - V(0, 0.004, 0.012)
    cupola = np.maximum(np.abs(np.linalg.norm(g * V(1, 0.86, 1), axis=1) - 0.112) - 0.010, np.maximum(-0.018 - g[:, 2] - 0.25 * g[:, 1], np.abs(g[:, 1] + 0.004) - 0.092 + 0.55 * np.abs(g[:, 0]) * (g[:, 1] < 0)))
    s.piu(cupola, 0.004, 2)
    s.piu(ellissoide(p, tuple(GINOCCHIO + V(0, 0.004, 0.132)), (0.030, 0.030, 0.016)), 0.004, 4)
    s.piu(anello(p, tuple(GINOCCHIO + V(0, 0.004, 0.124)), 2, 0.046, 0.0070), 0.003, 2)
    # i lacci sotto il ginocchio
    s.piu(np.maximum(np.abs(np.linalg.norm(w, axis=1) - r - 0.004) - 0.009, np.abs(u - 0.128) - 0.013), 0.004, 1)
    s.scava(vuoto); s.scava(np.maximum(np.linalg.norm(g * V(1, 0.86, 1), axis=1) - 0.100, -0.012 - g[:, 1]))
    return s.fine(0.003, 51 + st['seme'])


def piede(p, st):
    s = Coccio(p); x, y, z = p.T; xx = x - 0.148 - 0.10 * np.clip(z, 0, 1) * 0.35
    # la scarpa a punta quadra, voltata in su
    alto = np.interp(z, [-0.20, -0.12, 0.0, 0.10, 0.18], [0.095, 0.110, 0.086, 0.058, 0.064]); larga = np.interp(z, [-0.20, -0.10, 0.06, 0.16, 0.20], [0.052, 0.062, 0.078, 0.076, 0.070])
    base = 0.030 * liscio(0.10, 0.20, z)
    d = np.maximum(np.abs(xx) - larga, np.maximum(base + 0.012 - y, y - base * 0.6 - alto)); d = np.maximum(d, np.maximum(-0.196 - z, z - 0.196))
    e = np.stack([np.maximum(np.abs(xx) - larga + 0.030, 0), np.maximum(y - base * 0.6 - alto + 0.036, 0)], 1); d = np.maximum(d, np.linalg.norm(e, axis=1) - 0.034)
    s.piu(d + 0.002, 0, 3)
    s.piu(scatola(p - np.stack([0.035 * np.clip(z, 0, 1), base, np.zeros(len(p))], 1), (0.148, 0.012, 0.0), (0.070, 0.014, 0.198), 0.010), 0.004, 0)                    # la suola
    # il collo della scarpa: accoglie lo stinco
    c = CAVIGLIA + V(0, 0.012, 0.004)
    s.piu(np.maximum(np.hypot(x - c[0], (z - c[2]) * 0.92) - np.interp(y, [0.05, 0.12, 0.20], [0.080, 0.078, 0.090]), fra(p, 0.02, 0.196)), 0.018, 3)
    s.piu(np.maximum(np.abs(np.hypot(x - c[0], (z - c[2]) * 0.92) - 0.090) - 0.009, np.abs(y - 0.188) - 0.013), 0.004, 0)
    for i, zz in enumerate((-0.022, 0.026, 0.072)):            # i lacci
        s.piu(catena(specchia(p - V(0.148 + 0.035 * max(zz, 0), 0, 0)), [(0.0, alto_a(zz) + 0.002, zz), (0.045, alto_a(zz) - 0.014, zz - 0.008), (0.070, 0.030, zz - 0.012)], [0.0070, 0.0070, 0.0060]), 0.002, 1)
    s.scava(np.maximum(np.hypot(x - c[0], (z - c[2]) * 0.92) - np.interp(y, [0.12, 0.196], [0.056, 0.075]), 0.128 - y))
    return s.fine(0.003, 61 + st['seme'])


def alto_a(z):
    return float(np.interp(z, [-0.20, -0.12, 0.0, 0.10, 0.18], [0.095, 0.110, 0.086, 0.058, 0.064]))


def braccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.088; an = np.arctan2(f, h)
    r = np.interp(x, [0.24, 0.32, 0.45, 0.60], [0.082, 0.096, 0.086, 0.074]); d = np.hypot(h, f) - r - 0.005 * np.cos(x * 95 + 2.2 * np.sin(an * 2) + 1.3 * h * 40)
    fuori, vuoto = tappi(d, x, 0.268, 0.590, 0.05, 0.075)
    s.piu(fuori, 0, 1); s.scava(vuoto)
    # lo spallaccio: quattro file di lamelle che scendono sul braccio, aperte sotto
    for j in (3, 2, 1, 0):
        x0 = 0.232 + 0.072 * j; rr = 0.128 + 0.010 * j
        falda = np.abs(np.hypot(h + 0.012, f) - rr - 0.20 * (x - x0)) - 0.0095
        falda = lamelle(falda, x - x0, an / (2 * np.pi) + 0.5, 0.088, 16, 0.006)
        falda = np.maximum(np.maximum(falda, np.maximum(x0 - x, x - x0 - 0.088)), 0.18 * np.abs(f) - 0.030 - h)
        if st.get('monco'):                                    # spezzato di sbieco
            falda = np.maximum(falda, x - 0.375 - 0.55 * (f + 0.02) - 0.030 * np.sign(np.sin(f * 60 + 1)) * np.abs(np.sin(f * 60 + 1)) ** 0.5 - 0.03 * (rumore(p, 40.0, 78) - 0.5))
        s.piu(falda, 0.003, 2)
    s.piu(ellissoide(p, (0.236, 2.022, -0.088), (0.030, 0.026, 0.034)), 0.012, 4)
    return s.fine(st.get('sbreccia', 0.0035), 71 + st['seme'])


def avambraccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; an = np.arctan2(f, h)
    r = np.interp(x, [0.56, 0.63, 0.74, 0.86, 0.92], [0.094, 0.090, 0.076, 0.062, 0.070]); d = np.hypot(h, f) - r
    d = d - 0.0045 * np.cos(x * 110 + 1.5 * np.sin(an * 2)) * liscio(0.72, 0.64, x)                                    # la manica in pieghe, poi il bracciale
    fuori, vuoto = tappi(d, x, 0.568, 0.912, 0.080, 0.05)
    s.piu(fuori, 0, 1); s.scava(vuoto)
    br = lamelle(d - 0.006, x - 0.71, an / (2 * np.pi) + 0.5, 0.060, 12, 0.008)
    s.piu(np.maximum(br, np.maximum(0.712 - x, x - 0.890)), 0.004, 2)
    for u in (0.708, 0.893):
        s.piu(np.maximum(np.abs(np.hypot(h, f) - np.interp(u, [0.56, 0.63, 0.74, 0.86, 0.92], [0.094, 0.090, 0.076, 0.062, 0.070]) - 0.012) - 0.007, np.abs(x - u) - 0.011), 0.004, 4)
    return s.fine(0.003, 81 + st['seme'])


def collo(p, st):
    s = Coccio(p); x, y, z = p.T; zz = z + 0.040 - 0.10 * (y - 2.0)
    fuori, vuoto = tappi(np.hypot(x, zz) - np.interp(y, [1.95, 2.04, 2.12], [0.076, 0.070, 0.074]), y, 1.955, 2.125, 0.05, 0.05)
    s.piu(fuori); s.piu(catena(specchia(p), [(0.052, 2.10, 0.0), (0.016, 1.975, 0.032)], [0.014, 0.012]), 0.016); s.scava(vuoto)
    return s.fine(0.002, 91 + st['seme'])


# ------------------------------------------------------------------ le teste
def _capo(p):
    return (p - CRANIO) / SCALA_T


def testa_nodo(p, st):
    """Il volto severo coi baffi, i capelli tirati nella crocchia storta: il soldato semplice."""
    w = _capo(p); s = Coccio(p); v = _volto(w, Pezzi()); s.d = v.d * SCALA_T; s.m = np.zeros(len(p))
    q = specchia(w); x, y, z = w.T; sc = lambda d: d * SCALA_T
    s.piu(sc(catena(q, *curva([(0.0030, -0.0490, 0.1110), (0.0200, -0.0515, 0.1070), (0.0380, -0.0620, 0.0950), (0.0520, -0.0560, 0.0840)], [0.0052, 0.0072, 0.0060, 0.0018]), 0.002)), 0.002, 3)
    s.piu(sc(catena(w, *curva([(0, -0.090, 0.0890), (0, -0.108, 0.0910), (0, -0.126, 0.0850)], [0.0130, 0.0105, 0.0025]), 0.003)), 0.004, 3)
    nodo = V(0.030, 0.128, -0.030); o = w - nodo; gc = np.arctan2(o[:, 0], o[:, 2]); basso = 0.056 - 0.115 * liscio(0.06, -0.06, z) - 0.030 * liscio(0.05, 0.085, np.abs(x)) * (z < 0.03)
    s.piu(sc(np.maximum(ellissoide(w, (0, 0.034, -0.018), (0.0935, 0.1090, 0.1050)) - 0.0018 * np.cos(gc * 38 + 2.2 * np.sin(gc * 5 + y * 30)), basso - y)), 0.002, 3)
    s.piu(sc(anello((w - V(0, 0.062, -0.014)) * V(1.0, 1.0, 0.885), (0, 0, 0), 1, 0.0915, 0.0070)), 0.001, 1)                                   # la fascia
    s.piu(sc(capsula(w, V(0.020, 0.112, -0.024), nodo, 0.032, 0.024)), 0.006, 3)
    s.piu(sc(anello(o, (0, 0, 0), 1, 0.024, 0.0085)), 0.002, 1)
    c = nodo + V(0.008, 0.040, -0.004); vv = w - c; al = np.arctan2(vv[:, 0], vv[:, 2])
    s.piu(sc(ellissoide(w, tuple(c), (0.044, 0.038, 0.042)) - 0.0030 * np.cos(al * 7 + vv[:, 1] * 150)), 0.003, 3)
    # gli occhi sono fessure: dentro c'è il fuoco
    _occhi_vuoti(s, w, sc)
    s.scava(np.maximum(sc(np.linalg.norm((w - V(0, -0.02, -0.01)) * V(1, 1, 1), axis=1) - 0.058), CRANIO[1] - 0.045 - p[:, 1] - 0.10))
    s.scava(np.maximum(np.hypot(p[:, 0], p[:, 2] + 0.022) - 0.064, p[:, 1] - CRANIO[1] + 0.085))
    return s.fine(0.0016, 101 + st['seme'], 14.0)


def _occhi_vuoti(s, w, sc, larghi=1.0):
    q = specchia(w)
    s.scava(sc(np.maximum(ellissoide(q, (0.0345, 0.0085, 0.086), (0.0185 * larghi, 0.0062 * larghi, 0.030), giro(2, 8)), 0.05 - q[:, 2])))


def testa_rotta(p, st):
    """La stessa testa, ma mezzo volto è caduto: si vede quanto è sottile il coccio e il fuoco che c'è dentro."""
    d, e = testa_nodo(p, st); w = _capo(p); x, y, z = w.T
    q = specchia(w)
    guscio = np.minimum(ellissoide(w, (0, 0.022, -0.012), (0.083, 0.106, 0.099)), ellissoide(w, (0, -0.040, 0.028), (0.063, 0.076, 0.064)))
    piano = (0.62 * x + 0.52 * y + 0.60 * z - 0.052) - 0.030 * (rumore(w, 26.0, 131) - 0.5) - 0.012 * (rumore(w, 70.0, 132) - 0.5)
    via = np.maximum(np.maximum(-piano, y - 0.075), -x - 0.006) * SCALA_T                                           # il pezzo che manca
    dentro = (guscio + 0.0125) * SCALA_T
    vuoto = np.maximum(dentro, (y - 0.110) * SCALA_T)
    e['brace'] = np.where(-vuoto > d - 0.0015, 1.0, e['brace']); d = togli(d, vuoto, 0.002)
    e['fuliggine'] = np.maximum(e['fuliggine'], np.clip(1.0 - np.abs(via) / 0.030, 0, 1))
    return togli(d, via, 0.0015), e
