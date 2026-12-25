"""Gli élite delle Prove (terrecotte.py): l'Avaro Sepolto (`avaro_1`: una giara piena d'oro, spaccata, con una moneta per faccia), la Scoria Vivente (`scoria_1`: crosta
nera sulla lava, con i ferri rimasti dentro) e il Guardiano dei Sigilli (`sigilli_1`: un vaso di bronzo con un grande sigillo intagliato nel petto, e per testa una campana),
con le loro armi. Materiali come negli altri: 0 la materia nuda, 1 stoffa, 2 invetriatura (piastre), 3 cuoio e ferro scuro, 4 oro, 8 brace."""
from cavi_forme import *
from cavi_argilla import _lungo_stinco
from cavi_bronzo import _asta, _muso, _avvolto, ZC


# ------------------------------------------------------------------ l'avaro
def _moneta(p, c, n, r=0.044, h=0.0125):
    """Una moneta tonda col buco quadro, piatta lungo n: grossa, che si legga da dove sta chi gioca."""
    n = V(*n); n = n / np.linalg.norm(n); t = np.cross(n, V(0.13, 1.0, 0.21)); t = t / np.linalg.norm(t); b = np.cross(n, t)
    w = p - V(*c); u, v, k = w @ t, w @ b, w @ n; ro = np.hypot(u, v)
    d = np.minimum(np.maximum(ro - r, np.abs(k) - h), np.maximum(np.abs(ro - r + 0.006) - 0.006, np.abs(k) - h - 0.004))
    return np.maximum(d, 0.27 * r - np.maximum(np.abs(u), np.abs(v)))


def _monete(p, d, e, quali, k=0.0015, r=0.044, h=0.0125):
    """Aggiunge delle monete a un guscio già finito (così il vuoto non le mangia)."""
    for c, n in quali:
        q = _moneta(p, c, n, r, h); sopra = q < d
        for nome, x in (('m', 4.0), ('brace', 0.0), ('fuliggine', 0.0)):
            e[nome] = np.where(sopra, x, e[nome])
        d = fondi(d, q, k)
    return d, e


GIARA_Y = np.array([1.36, 1.42, 1.50, 1.60, 1.70, 1.80, 1.88, 1.94, 1.985])
GIARA_X = np.array([0.196, 0.238, 0.284, 0.318, 0.324, 0.304, 0.262, 0.194, 0.150])
GIARA_Z = np.array([0.174, 0.232, 0.298, 0.342, 0.342, 0.300, 0.234, 0.172, 0.140])


def _giara(p):
    y = p[:, 1]; return ovale(p, (0, 0.028 * np.exp(-((y - 1.62) / 0.16) ** 2) - 0.012), np.interp(y, GIARA_Y, GIARA_X), np.interp(y, GIARA_Y, GIARA_Z))


def busto_giara(p, st):
    """La pancia è una giara invetriata, con la corda ai fianchi e il telo legato sulla bocca. Da uno squarcio si vede l'oro, e l'oro cola fuori."""
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z); corpo = _giara(p); n = rumore(p, 9.0, 31)
    s.piu(np.maximum(corpo - 0.004 * np.cos(y * 150) * liscio(1.72, 1.55, y), fra(p, 1.362, 1.985)), 0, 0)                                   # i giri del tornio
    cola = 1.630 + 0.045 * np.cos(a * 5 + 0.7) + 0.030 * np.cos(a * 11 + 2.0) + 0.02 * n; s.m = np.where((y > cola) & (np.abs(corpo) < 0.02), 2, s.m)          # lo smalto, colato
    s.d = s.d - 0.0045 * liscio(cola - 0.004, cola + 0.006, y)
    for h, gr in ((1.830, 0.0135), (1.462, 0.0150)):          # due giri di corda ritorta
        s.piu(np.hypot(corpo - 0.007, y - h) - gr - 0.0035 * np.cos(a * 44 + (y - h) * 260), 0.003, 3)
    # l'etichetta a rombo, con la moneta in rilievo
    u, v = x, y - 1.700; rombo = (np.abs(u) + np.abs(v)) * 0.7071 - 0.082
    s.piu(np.maximum(np.maximum(np.abs(corpo - 0.004) - 0.011, rombo), -z), 0.003, 1); s.piu(np.maximum(np.maximum(np.abs(corpo - 0.010) - 0.012, np.abs(np.abs(u) + np.abs(v) - 0.104) * 0.7071 - 0.0080), -z), 0.003, 4)
    ro = np.hypot(u, v); segno = np.minimum(np.abs(ro - 0.047) - 0.0085, np.abs(np.maximum(np.abs(u), np.abs(v)) - 0.0185) - 0.0068)
    s.piu(np.maximum(np.maximum(np.abs(corpo - 0.012) - 0.014, segno), -z), 0.002, 4)
    for b in (0.62, -0.62, np.pi - 0.62, np.pi + 0.62):        # le quattro anse, dove passava la corda per portarla
        r1, r2 = np.interp(1.868, GIARA_Y, GIARA_X), np.interp(1.868, GIARA_Y, GIARA_Z); n_ = V(np.sin(b), 0, np.cos(b)); c = V(np.sin(b) * r1, 1.868, -0.012 + np.cos(b) * r2)
        s.piu(catena(p, *curva([tuple(c + V(0, 0.034, 0) - n_ * 0.012), tuple(c + n_ * 0.038 + V(0, 0.022, 0)), tuple(c + n_ * 0.046 - V(0, 0.010, 0)), tuple(c + n_ * 0.022 - V(0, 0.050, 0))], [0.017, 0.0150, 0.0150, 0.017])), 0.006, 0)
    # il telo sulla bocca, stretto da una corda: sopra si apre a volant
    rr = 0.172 + 0.030 * liscio(1.962, 1.925, y) + 0.040 * liscio(1.985, 2.030, y); piega = 0.011 * np.cos(a * 13 + 0.6) * (0.3 + 1.0 * liscio(0.02, 0.05, np.abs(y - 1.975)))
    orlo = 1.900 + 0.016 * np.cos(a * 13 + 0.6)
    s.piu(np.maximum(ovale(p, (0, -0.014), rr, rr * 0.94) - piega, np.maximum(orlo - y, y - 2.036 - 0.006 * np.cos(a * 13))), 0.004, 1)
    s.piu(np.hypot(ovale(p, (0, -0.014), 0.178, 0.168), y - 1.973) - 0.0145 - 0.003 * np.cos(a * 30 + y * 240), 0.002, 3)
    # il vuoto e lo squarcio
    c = V(-0.165, 1.590, 0.262); g = giro(1, 34); o = (p - c) @ g
    via = squarcio(o[:, :2] * V(1.0, 0.85), 12, 0.060, 0.150, 11) - 0.012 * (rumore(p, 44.0, 78) - 0.5)
    s.scava(np.maximum(corpo + SP + 0.006, np.linalg.norm((p - c) * V(1, 1, 0.85), axis=1) - 0.235)); s.scava(np.maximum(via, -o[:, 2] - 0.11))
    s.scava(np.maximum(np.linalg.norm((specchia(p) - V(0.292, 1.886, -0.086)), axis=1) - 0.088, 0.205 - np.abs(x)))
    d, e = s.fine(0.0032, 211 + st['seme'], 10.0)
    dado = np.random.default_rng(9); quali = []
    for i in range(11):                                        # il mucchio sul labbro dello squarcio
        t = dado.uniform(-1, 1); h = -0.072 + 0.030 * dado.random() + 0.045 * t * t; quali.append((c + g @ V(0.085 * t, h, -0.034 + 0.052 * dado.random()), g @ V(*(dado.normal(0, 0.55, 2)), 0.9) + V(0, 0.55, 0)))
    for i, (b, h) in enumerate(((-0.62, 1.485), (-0.46, 1.505), (-0.80, 1.500), (-0.55, 1.435), (-0.36, 1.450), (-0.72, 1.425), (-0.50, 1.392))):          # e quelle che scendono lungo la pancia
        r1, r2 = np.interp(h, GIARA_Y, GIARA_X), np.interp(h, GIARA_Y, GIARA_Z); quali.append(((np.sin(b) * (r1 + 0.012), h, np.cos(b) * (r2 + 0.016)), (np.sin(b) + 0.1 * dado.normal(), -0.35 + 0.15 * dado.normal(), np.cos(b))))
    return _monete(p, d, e, quali, r=0.050)


def vita_avaro(p, st):
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z + 0.018); s.piu(np.maximum(ovale(p, (0, -0.018), 0.186, 0.154) - 0.005 * np.cos(a * 15 + 2 * np.sin(y * 40)), fra(p, 1.310, 1.480)), 0, 1)
    return s.fine(0.002, 221 + st['seme'])


def bacino_avaro(p, st):
    """I fianchi: la fascia, la borsa di cuoio e il grembiule di monete infilate."""
    s = Coccio(p); x, y, z = p.T; zc = -0.036; a = np.arctan2(x, z - zc); lung = np.interp(y, [1.16, 1.28, 1.40], [0.222, 0.236, 0.214]); fondo = np.interp(y, [1.16, 1.28, 1.40], [0.182, 0.194, 0.176])
    s.piu(np.maximum(ovale(p, (0, zc), lung, fondo), fra(p, 1.175, 1.392)), 0, 1)
    for h, g in ((1.350, 4), (1.312, -5)):
        w = (p - V(0, h, zc)) @ giro(2, g); s.piu(np.maximum(np.abs(ovale(w, (0, 0), 0.244, 0.202) + 0.004 * np.cos(np.arctan2(w[:, 0], w[:, 2]) * 21)) - 0.011, np.abs(w[:, 1]) - 0.022), 0.006, 3)
    b = p - V(0.232, 1.190, 0.040); s.piu(ellissoide(p, (0.232, 1.168, 0.040), (0.062, 0.070, 0.058)) - 0.0035 * np.cos(np.arctan2(b[:, 0], b[:, 2]) * 9), 0.006, 3); s.piu(capsula(p, V(0.226, 1.225, 0.040), V(0.222, 1.300, 0.045), 0.020, 0.030), 0.012, 3); s.piu(anello(p, (0.227, 1.236, 0.040), 1, 0.024, 0.0085), 0.002, 4)
    d, e = s.fine(0.0026, 231 + st['seme']); quali = []
    for i, xx in enumerate((-0.150, -0.090, -0.030, 0.030, 0.090, 0.150)):
        for k in range(5 if i in (2, 3) else (4 if i in (1, 4) else 3)):
            y0 = 1.262 - 0.064 * k; quali.append(((xx + 0.004 * ((k + i) % 2), y0, 0.166 - 0.24 * abs(xx) ** 1.6 * 2 + 0.030 * k ** 0.7), (0.9 * xx, 0.24 + 0.22 * ((i + k) % 2), 1.0)))
    return _monete(p, d, e, quali)


def coscia_avaro(p, st):
    """La veste lunga, rattoppata: avaro con tutti, anche con sé."""
    s = Coccio(p); x, y, z = p.T; zc = -0.040; t = np.clip((1.24 - y) / 0.40, 0, 1.4); a = np.arctan2(x + 0.02, z - zc)
    gamba, vg = tappi(np.hypot(x - 0.150, z + 0.047) - np.interp(y, [0.66, 0.78, 1.0, 1.22], [0.082, 0.094, 0.108, 0.116]), y, 0.690, 1.225, 0.07, 0.0); s.piu(gamba, 0, 1)
    pieghe = 0.015 * (0.3 + t) * (np.cos(a * 12 + 1.2 * np.sin(y * 6)) * 0.65 + np.cos(a * 23 + 1.0) * 0.35); veste = ovale(p, (0.0, zc), 0.246 + 0.078 * t, 0.200 + 0.092 * t) - pieghe; orlo = 0.735 + 0.012 * np.cos(a * 12)
    dentro_ = 0.012 - x; s.piu(np.maximum(np.maximum(veste, np.maximum(orlo - y, y - 1.21)), dentro_), 0.006, 1)
    s.piu(np.maximum(np.maximum(np.abs(veste - 0.002) - 0.010, np.abs(y - orlo - 0.030) - 0.024), dentro_), 0.003, 3)             # l'orlo
    for b, h, l1, l2, gr in ((0.62, 0.950, 0.062, 0.052, 9), (1.75, 1.030, 0.055, 0.060, -12), (2.55, 0.900, 0.060, 0.050, 6)):          # le toppe, coi punti
        w = np.stack([(np.arctan2(np.sin(a - b), np.cos(a - b))) * 0.27, y - h], 1) @ giro(2, gr)[:2, :2]; q = np.maximum(np.abs(w[:, 0]) - l1, np.abs(w[:, 1]) - l2)
        s.piu(np.maximum(np.abs(veste - 0.003) - 0.012, q), 0.002, 2 if h < 0.98 else 3)
        bordo = np.abs(q + 0.004); punti_ = np.abs(((np.where(np.abs(np.abs(w[:, 0]) - l1) < np.abs(np.abs(w[:, 1]) - l2), w[:, 1], w[:, 0]) / 0.026) % 1.0) - 0.5) * 0.026 - 0.0060; s.piu(np.maximum(np.maximum(bordo - 0.013, punti_), np.abs(veste - 0.014) - 0.0060), 0.001, 0)
    s.scava(np.maximum(np.maximum(veste + SP + 0.006, y - 1.02), np.maximum(0.028 - x, 0.106 - np.hypot(x - 0.150, z + 0.047)))); s.scava(vg)
    return s.fine(0.0032, 241 + st['seme'])


def braccio_avaro(p, st):
    """La manica, e sulla spalla le pile di monete, come le tiene chi le conta: dritte quando il braccio pende."""
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.088; an = np.arctan2(f, h)
    d = np.hypot(h, f) - np.interp(x, [0.24, 0.32, 0.45, 0.60], [0.090, 0.108, 0.098, 0.088]) - 0.006 * np.cos(x * 78 + 2.0 * np.sin(an * 2) + 50 * h); fuori, vuoto = tappi(d, x, 0.262, 0.592, 0.045, 0.075); s.piu(fuori, 0, 1); s.scava(vuoto)
    asse = unito(V(-0.55, 0.835, 0.0)[None])[0]; t = np.cross(asse, V(0, 0, 1)); b = np.cross(asse, t); c = V(0.292, 1.905, -0.088); k0 = (p - c) @ asse
    s.piu(np.maximum(np.linalg.norm(p - c, axis=1) - 0.122, np.maximum(0.004 - k0, k0 - 0.052)), 0.006, 3)          # il vassoio di cuoio
    d, e = s.fine(0.003, 251 + st['seme']); pile = np.full(len(p), 9.0)
    for u, v, alto, l1, l2 in ((0.004, 0.004, 0.182, 2, -2), (0.074, 0.026, 0.128, 4, 5), (-0.036, 0.074, 0.146, -5, 3), (-0.068, -0.016, 0.112, -4, -3), (0.020, -0.078, 0.134, 3, -5), (0.052, 0.088, 0.088, 8, 6), (-0.040, -0.080, 0.086, -7, -6)):
        w = p - c - t * u - b * v; q = np.stack([w @ t, w @ asse, w @ b], 1) @ giro(2, l1) @ giro(0, l2); ro = np.hypot(q[:, 0], q[:, 2]); y = q[:, 1]
        pila = np.maximum(ro - 0.0385 - 0.0048 * np.cos((y - alto) * 2 * np.pi / 0.0250 + np.pi), np.maximum(0.030 - y, y - alto)); buco = np.maximum(np.maximum(np.abs(q[:, 0]), np.abs(q[:, 2])) - 0.0125, alto - 0.018 - y); pile = np.minimum(pile, np.maximum(pila, -buco))
    sopra = pile < d
    for nome, val in (('m', 4.0), ('brace', 0.0), ('fuliggine', 0.0)):
        e[nome] = np.where(sopra, val, e[nome])
    d = np.minimum(d, pile); dado = np.random.default_rng(4); quali = []
    for i in range(6):                                         # e qualcuna caduta attorno
        g_ = i * 1.05 + 0.4; quali.append((c + asse * 0.050 + (t * np.cos(g_) + b * np.sin(g_)) * 0.108, asse + 0.45 * dado.normal(0, 1, 3)))
    return _monete(p, d, e, quali, r=0.042, h=0.0115)


def avambraccio_avaro(p, st):
    """La manica larga dell'uomo di conti, che si apre al polso."""
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; an = np.arctan2(f, h); r = np.interp(x, [0.56, 0.63, 0.74, 0.86, 0.91], [0.102, 0.098, 0.102, 0.124, 0.136])
    d = np.hypot(h, f) - r - 0.0070 * np.cos(an * 9 + 1.5 * np.sin(x * 20)) * liscio(0.62, 0.80, x); orlo = 0.885 + 0.010 * np.cos(an * 9)
    s.piu(np.maximum(d, np.maximum(0.566 - x, x - orlo)), 0, 1); s.piu(np.maximum(np.abs(d - 0.002) - 0.010, np.abs(x - orlo + 0.022) - 0.020), 0.003, 3)
    s.piu(np.maximum(np.hypot(h, f) - 0.052, np.maximum(0.70 - x, x - 0.930)), 0.0, 0); s.piu(np.maximum(np.abs(np.hypot(h, f) - 0.060) - 0.010, np.abs(x - 0.915) - 0.012), 0.002, 4)
    s.scava(np.maximum(np.maximum(d + 0.022, 0.800 - x), 0.062 - np.hypot(h, f))); s.scava(np.maximum(d + SP + 0.004, x - 0.640))
    return s.fine(0.003, 261 + st['seme'])


def collo_monete(p, st):
    """Il collo è una pila di monete."""
    x, y, z = p.T; d = np.full(len(p), 9.0)
    for i, (dx, dz, g1, g2) in enumerate(((0.004, -0.030, 3, -2), (-0.012, -0.022, -5, 3), (0.010, -0.030, 6, 2), (-0.004, -0.018, -4, -5), (0.006, -0.022, 3, 4))):
        w = (p - V(dx, 1.996 + 0.036 * i, dz)) @ giro(2, g1) @ giro(0, g2); ro = np.hypot(w[:, 0], w[:, 2]); d = np.minimum(d, np.minimum(np.maximum(ro - 0.080, np.abs(w[:, 1]) - 0.0125), np.maximum(np.abs(ro - 0.073) - 0.008, np.abs(w[:, 1]) - 0.0165)))
    return d, {'m': np.full(len(p), 4.0), 'brace': np.zeros(len(p)), 'fuliggine': np.zeros(len(p))}


def testa_moneta(p, st):
    """La testa è una moneta grande, col buco quadro da cui guarda la luce, e sopra il berretto dalle ali lunghe di chi teneva i conti del regno."""
    s = Coccio(p); x, y, z = p.T; c = V(0.0, 2.315, -0.012); w = (p - c) @ giro(2, -4); u, v, k = w.T; ro = np.hypot(u, v); quadro = np.maximum(np.abs(u), np.abs(v))
    s.piu(np.maximum(ro - 0.198, np.abs(k) - 0.036), 0, 4); s.piu(np.maximum(np.abs(ro - 0.186) - 0.017, np.abs(k) - 0.050), 0.004, 4); s.piu(np.maximum(np.abs(quadro - 0.070) - 0.015, np.abs(k) - 0.050), 0.004, 4)
    segni = np.full(len(p), 9.0)                               # quattro segni inventati, attorno al buco
    for g, tratti in ((0, ((0, 0.128, 0.040, 0.0085), (-0.020, 0.108, 0.0085, 0.018), (0.022, 0.108, 0.0085, 0.018))), (90, ((0, 0.112, 0.038, 0.0085), (0.0, 0.134, 0.0085, 0.016))), (180, ((-0.020, 0.122, 0.0085, 0.026), (0.018, 0.112, 0.022, 0.0085), (0.018, 0.136, 0.022, 0.0085))), (270, ((0, 0.108, 0.034, 0.0085), (0.0, 0.134, 0.034, 0.0085)))):
        q = np.stack([u, v], 1) @ giro(2, g)[:2, :2]
        for a0, b0, l1, l2 in tratti:
            segni = np.minimum(segni, np.maximum(np.abs(q[:, 0] - a0) - l1, np.abs(q[:, 1] - b0) - l2))
    s.piu(np.maximum(segni, np.abs(k) - 0.045), 0.002, 4)
    s.scava(np.maximum(quadro - 0.055, np.abs(k) - 0.10)); s.scava(np.maximum(ro - 0.150, np.abs(k) - 0.012))
    # il nastro che la regge al collo, e il berretto
    s.piu(np.maximum(np.maximum(np.abs(ro - 0.206) - 0.0095, np.abs(k) - 0.030), v + 0.02), 0.002, 1)
    cap = p - V(0.012, 2.510, -0.016); cap = cap @ giro(2, -7); s.piu(scatola(cap, (0, 0.0, 0), (0.112, 0.036, 0.080), 0.022), 0.004, 3); s.piu(scatola(cap, (0, 0.068, -0.018), (0.082, 0.046, 0.056), 0.026), 0.006, 3); s.piu(np.maximum(np.abs(scatola(cap, (0, -0.022, 0), (0.114, 0.030, 0.082), 0.022)) - 0.006, np.abs(cap[:, 1] + 0.026) - 0.011), 0.002, 4)
    s.piu(ellissoide(cap, (0, 0.004, 0.084), (0.020, 0.024, 0.012)), 0.002, 4)
    for l in (1, -1):                                          # le due ali; quella destra è spezzata
        fin = 0.395 if l > 0 else 0.270; q = V(l, 1, 1); d = catena(cap * q, *curva([(0.090, 0.004, -0.030), (0.200, 0.018, -0.034), (0.300, 0.004, -0.036), (0.400, -0.036, -0.038)], [0.013, 0.019, 0.023, 0.019]), 0.004, schiaccia=(1, 0.72, 1.55))
        s.piu(np.maximum(d, cap[:, 0] * l - fin - 0.016 * np.sin(cap[:, 1] * 190) * (l < 0)), 0.004, 3)
    d, e = s.fine(0.0018, 271 + st['seme'], 12.0)
    occhio = np.maximum(quadro - 0.066, np.abs(k) - 0.0100); q = occhio < d; e['brace'] = np.where(q, 1.0, e['brace']); return np.minimum(d, occhio), e          # nel buco, la luce: è il suo unico occhio


# ------------------------------------------------------------------ la scoria
def _crosta(d, p, seme, grosso=0.050):
    """La lava raffreddata: gobbe, bitorzoli e creste taglienti."""
    cresta = 1.0 - np.abs(2.0 * rumore(p, 9.0, seme + 2) - 1.0)
    return d - grosso * (rumore(p, 5.0, seme) - 0.5) - 0.42 * grosso * (rumore(p, 13.0, seme + 1) - 0.5) - 0.34 * grosso * cresta ** 4


def _finestre(s, d, p, seme, soglia=0.62, fondo=0.034):
    """Dove la crosta non c'è si vede il fuoco: buche dai bordi storti, profonde `fondo`."""
    n = 0.66 * rumore(p, 8.0, seme + 40) + 0.34 * rumore(p, 19.0, seme + 41); s.scava(np.maximum(np.maximum((soglia - n) * 0.12, -fondo - d), d - 0.012))          # (solo nella pelle: le punte e i ferri che ne escono restano interi)


def _punta(p, da, verso, lungo, r, piega=(0, 0, 0)):
    a = V(*da); b = V(*verso); b = b / np.linalg.norm(b); q = V(*piega)
    return catena(p, *curva([tuple(a - b * r), tuple(a + b * lungo * 0.35 + q * 0.25), tuple(a + b * lungo * 0.70 + q * 0.6), tuple(a + b * lungo + q)], [r, r * 0.80, r * 0.48, 0.0085]), 0.004)


def _attrezzi(p, s):
    """I ferri della fucina rimasti nella crosta della schiena: una lama rotta, un martello, un ferro di cavallo, le tenaglie."""
    def base(c, z_, x_):
        z_ = unito(V(*z_)[None])[0]; x_ = V(*x_) - z_ * (V(*x_) @ z_); x_ = x_ / np.linalg.norm(x_); return (p - V(*c)) @ np.stack([x_, z_, np.cross(x_, z_)], 1)
    w = base((0.150, 1.990, -0.270), (0.42, 0.80, -0.52), (1, 0, 0)); y = w[:, 1]; largo = np.interp(y, [-0.1, 0.30, 0.42], [0.036, 0.034, 0.030]); taglio = 0.36 + 0.25 * w[:, 0]
    s.piu(np.maximum((np.abs(w[:, 0]) * 0.013 + np.abs(w[:, 2]) * largo - largo * 0.013) / np.hypot(largo, 0.013), np.maximum(-0.12 - y, y - taglio)), 0.004, 4)
    w = base((-0.170, 1.960, -0.250), (-0.52, 0.66, -0.60), (0, 0, 1)); s.piu(np.maximum(np.hypot(w[:, 0], w[:, 2]) - 0.0165, np.maximum(-0.12 - w[:, 1], w[:, 1] - 0.30)), 0.006, 3); s.piu(scatola(w, (0, 0.285, 0), (0.092, 0.040, 0.040), 0.010), 0.003, 4)
    w = base((-0.020, 1.850, -0.370), (0.15, 0.45, -1.0), (1, 0.25, 0)); s.piu(np.maximum(np.hypot(np.hypot(w[:, 0], w[:, 1] - 0.03) - 0.066, w[:, 2] * 0.9) - 0.0165, 0.0 - w[:, 1] - 0.012), 0.004, 4)


def busto_scoria(p, st):
    s = Coccio(p); q = specchia(p); x, y, z = p.T
    d = ellissoide(p, (0, 1.730, -0.040), (0.300, 0.290, 0.235)); d = fondi(d, ellissoide(p, (0.015, 1.930, -0.185), (0.245, 0.165, 0.175)), 0.08); d = fondi(d, ellissoide(q, (0.235, 1.905, -0.085), (0.140, 0.120, 0.145)), 0.06)
    d = np.maximum(_crosta(d, p, 5, 0.060), 1.452 - y - 0.02 * np.cos(x * 40)); s.piu(d, 0, 0); _finestre(s, d, p, 5, 0.665)
    # la bocca del forno: uno squarcio largo nel petto
    o = p - V(0.012, 1.665, 0.170); via = squarcio(o[:, :2] * V(0.72, 1.15), 21, 0.060, 0.120, 13) - 0.018 * (rumore(p, 32.0, 79) - 0.5); s.scava(np.maximum(via, -o[:, 2] - 0.085)); s.scava(np.maximum(d + 0.042, np.linalg.norm(o * V(0.8, 1.1, 1), axis=1) - 0.170))
    for da, v, l, r, g in (((0.060, 2.050, -0.180), (0.15, 1.0, -0.55), 0.30, 0.052, (0.02, 0, -0.07)), ((-0.075, 2.030, -0.160), (-0.30, 1.0, -0.40), 0.24, 0.046, (-0.03, 0, -0.05)), ((0.010, 1.985, -0.300), (0.0, 0.75, -1.0), 0.25, 0.050, (0, 0.06, -0.02)),
                           ((0.225, 1.985, -0.100), (0.55, 1.0, -0.20), 0.17, 0.044, (0.02, 0.02, 0)), ((-0.240, 1.975, -0.120), (-0.60, 0.9, -0.25), 0.21, 0.046, (-0.02, 0.03, 0)), ((-0.110, 1.820, -0.335), (-0.45, 0.35, -1.0), 0.16, 0.040, (0, 0.03, 0)), ((0.130, 1.790, -0.325), (0.5, 0.2, -1.0), 0.14, 0.038, (0, 0.03, 0))):
        s.piu(_crosta(_punta(p, da, v, l, r, g), p, 9, 0.018), 0.030, 0)
    _attrezzi(p, s)
    s.scava(np.maximum(np.linalg.norm(q - V(0.300, 1.886, -0.086), axis=1) - 0.080, 0.215 - q[:, 0]))
    return s.fine(0.004, 311, 14.0)


def vita_scoria(p, st):
    """Fra il petto e i fianchi la crosta non tiene: è quasi tutta lava."""
    s = Coccio(p); x, y, z = p.T; d = _crosta(np.maximum(ovale(p, (0, -0.022), 0.196, 0.158), fra(p, 1.335, 1.590)), p, 15, 0.055); s.piu(d, 0, 0); _finestre(s, d, p, 15, 0.52, 0.030); return s.fine(0.003, 321, 14.0)


def bacino_scoria(p, st):
    s = Coccio(p); x, y, z = p.T; d = _crosta(fondi(ellissoide(p, (0, 1.270, -0.040), (0.262, 0.150, 0.205)), ellissoide(p, (0, 1.190, -0.030), (0.200, 0.120, 0.170)), 0.05), p, 25, 0.050); s.piu(d, 0, 0); _finestre(s, d, p, 25, 0.655)
    for i, (b, l, r) in enumerate(((0.0, 0.30, 0.044), (0.42, 0.20, 0.038), (-0.45, 0.24, 0.040), (0.95, 0.17, 0.040), (-1.0, 0.20, 0.038), (3.14, 0.32, 0.046), (2.62, 0.22, 0.040), (-2.60, 0.25, 0.040), (1.75, 0.16, 0.036), (-1.80, 0.18, 0.036))):          # le colate, ferme a metà
        s.piu(_crosta(_punta(p, (np.sin(b) * 0.215, 1.235, -0.040 + np.cos(b) * 0.172), (np.sin(b) * 0.42, -1.0, np.cos(b) * 0.42), l, r, (0, -0.02, 0)), p, 26, 0.012), 0.022, 0)
    return s.fine(0.003, 331, 14.0)


def coscia_scoria(p, st):
    s = Coccio(p); d = _crosta(capsula(p, ANCA + V(0.006, -0.02, 0), GINOCCHIO + V(0.010, 0.045, 0.004), 0.152, 0.130), p, 35, 0.058); d = np.maximum(d, np.maximum(0.012 - p[:, 0], 0.690 - p[:, 1])); s.piu(d, 0, 0); _finestre(s, d, p, 35, 0.64)
    s.piu(_crosta(_punta(p, (0.262, 1.060, -0.050), (1.0, 0.45, -0.25), 0.15, 0.040, (0.0, 0.04, 0)), p, 36, 0.014), 0.024, 0)
    s.scava(np.maximum(np.linalg.norm(p - V(0.150, 0.690, -0.047), axis=1) - 0.082, p[:, 1] - 0.760)); return s.fine(0.003, 341, 14.0)


def stinco_scoria(p, st):
    s = Coccio(p); u, w, l = _lungo_stinco(p); r = np.interp(u, [-0.06, 0.02, 0.15, 0.35, 0.55, 0.60], [0.105, 0.130, 0.130, 0.126, 0.152, 0.150]); d = _crosta(np.maximum(np.linalg.norm(w, axis=1) - r, np.maximum(-0.045 - u, u - 0.560)), p, 45, 0.050); d = np.maximum(d, 0.006 - p[:, 0]); s.piu(d, 0, 0); _finestre(s, d, p, 45, 0.685)
    s.piu(_crosta(_punta(p, tuple(GINOCCHIO + V(0.01, 0.0, 0.075)), (0.12, 0.55, 1.0), 0.17, 0.052, (0, 0.05, 0)), p, 46, 0.014), 0.026, 0)
    return s.fine(0.003, 351, 14.0)


def piede_scoria(p, st):
    s = Coccio(p); x, y, z = p.T; d = fondi(ellissoide(p, (0.160, 0.058, -0.010), (0.128, 0.094, 0.190)), ellissoide(p, (0.150, 0.110, -0.090), (0.105, 0.085, 0.105)), 0.04)
    for xx, zz, r in ((0.100, 0.150, 0.050), (0.165, 0.172, 0.054), (0.228, 0.140, 0.046)):
        d = fondi(d, ellissoide(p, (xx, 0.036, zz), (r, 0.046, r * 1.25)), 0.022)
    d = np.maximum(_crosta(d, p, 55, 0.034), -y); s.piu(d, 0, 0); _finestre(s, d, p, 55, 0.66, 0.026); return s.fine(0.003, 361, 14.0)


def braccio_scoria(p, st):
    s = Coccio(p); d = _crosta(capsula(p, V(0.262, 1.895, -0.088), V(0.560, 1.892, -0.092), 0.128, 0.104), p, 65, 0.052); d = np.maximum(d, np.maximum(0.232 - p[:, 0], p[:, 0] - 0.596)); s.piu(d, 0, 0); _finestre(s, d, p, 65, 0.645)
    for da, v, l, r in (((0.300, 1.985, -0.085), (-0.55, 1.0, 0.05), 0.24, 0.050), ((0.385, 1.980, -0.120), (-0.15, 1.0, -0.30), 0.19, 0.044), ((0.340, 1.965, -0.020), (-0.25, 0.9, 0.55), 0.14, 0.038)):
        s.piu(_crosta(_punta(p, da, v, l, r, (-0.03, 0.02, 0)), p, 66, 0.014), 0.028, 0)
    s.scava(np.maximum(np.linalg.norm(p - V(0.600, 1.892, -0.092), axis=1) - 0.076, 0.535 - p[:, 0])); return s.fine(0.003, 371, 14.0)


def avambraccio_scoria(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; r = np.interp(x, [0.55, 0.64, 0.76, 0.88, 0.93], [0.098, 0.120, 0.142, 0.160, 0.132]); d = _crosta(np.maximum(np.hypot(h, f) - r, np.maximum(0.556 - x, x - 0.925)), p, 75, 0.054); s.piu(d, 0, 0); _finestre(s, d, p, 75, 0.635)
    for da, v, l, r in (((0.700, 1.990, -0.100), (-0.60, 1.0, -0.1), 0.17, 0.042), ((0.830, 2.000, -0.120), (-0.45, 1.0, -0.4), 0.15, 0.040)):
        s.piu(_crosta(_punta(p, da, v, l, r, (-0.03, 0.01, 0)), p, 76, 0.012), 0.024, 0)
    return s.fine(0.003, 381, 14.0)


def palmo_scoria(p, st):
    s = Coccio(p); d = _crosta(fondi(ellissoide(p, (0.990, 1.888, -0.078), (0.098, 0.056, 0.086)), ellissoide(p, (0.950, 1.866, -0.030), (0.052, 0.044, 0.046)), 0.02), p, 85, 0.026); s.piu(d, 0, 0); _finestre(s, d, p, 85, 0.70, 0.022); return s.fine(0.002, 391, 14.0)


def testa_scoria(p, st):
    """La testa incassata fra le spalle: due buche accese, la bocca a sega, le punte tirate indietro come una fiamma nel vento."""
    s = Coccio(p); q = specchia(p); x, y, z = p.T
    d = fondi(ellissoide(p, (0, 2.150, 0.020), (0.126, 0.132, 0.140)), ellissoide(p, (0, 2.062, 0.082), (0.098, 0.062, 0.092)), 0.030); d = fondi(d, catena(q, [(0.0, 2.178, 0.156), (0.062, 2.200, 0.138), (0.112, 2.226, 0.080)], [0.026, 0.032, 0.022]), 0.016)
    d = _crosta(d, p, 95, 0.030); s.piu(d, 0, 0)
    for da, v, l, r, g in (((0.050, 2.235, -0.010), (0.25, 0.80, -0.75), 0.26, 0.044, (0.01, 0.05, -0.05)), ((-0.052, 2.232, -0.012), (-0.30, 0.85, -0.65), 0.31, 0.044, (-0.02, 0.05, -0.07)), ((0.0, 2.262, 0.030), (0.0, 1.0, -0.45), 0.24, 0.040, (0.0, 0.02, -0.08)), ((0.115, 2.150, -0.020), (0.95, 0.35, -0.85), 0.19, 0.036, (0, 0.04, -0.03)), ((-0.115, 2.150, -0.020), (-0.95, 0.30, -0.85), 0.16, 0.036, (0, 0.04, -0.03)), ((0.0, 2.200, -0.110), (0.05, 0.35, -1.0), 0.21, 0.042, (0, 0.05, 0))):
        s.piu(_crosta(_punta(p, da, v, l, r, g), p, 96, 0.012), 0.022, 0)
    s.scava(ellissoide(q, (0.053, 2.146, 0.158), (0.031, 0.0165, 0.052), giro(2, 20)))
    dente = 0.0165 - 0.0135 * np.abs(((x / 0.034) % 1.0) * 2 - 1); s.scava(np.maximum(np.abs(y - 2.074 - 0.12 * x * x / 0.08) - dente, np.maximum(np.abs(x) - 0.082, 0.070 - z)))
    s.scava(np.maximum(d + 0.030, np.maximum(0.060 - z, np.abs(y - 2.11) - 0.075))); _finestre(s, d, p, 95, 0.71, 0.024)
    return s.fine(0.002, 401, 16.0)


# ------------------------------------------------------------------ il guardiano dei sigilli
SPIRA = ((-4, 4), (4, 4), (4, -4), (-4, -4), (-4, 2), (2, 2), (2, -2), (-2, -2), (-2, 0), (0, 0))


def _sigillo(u, v, unita, mezzo):
    """Il disegno del sigillo: una strada sola che gira verso il centro. Distanza dalla strada, larga due `mezzo`."""
    d = np.full(len(u), 9.0)
    for (a, b), (c, e) in zip(SPIRA[:-1], SPIRA[1:]):
        x0, x1, y0, y1 = min(a, c) * unita, max(a, c) * unita, min(b, e) * unita, max(b, e) * unita
        d = np.minimum(d, np.maximum(np.maximum(x0 - u, u - x1), np.maximum(y0 - v, v - y1)) - mezzo)
    return d


def busto_sigilli(p, st):
    """Un vaso dalle spalle larghe; davanti e dietro una lastra quadra col sigillo intagliato da parte a parte: la luce esce col suo disegno."""
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z - ZC); g = 1.06
    yy = np.array([1.46, 1.50, 1.56, 1.65, 1.74, 1.82, 1.88, 1.935, 1.985]); Rx = np.array([0.226, 0.226, 0.238, 0.268, 0.292, 0.294, 0.264, 0.196, 0.120]) * g; Rz = np.array([0.188, 0.186, 0.193, 0.210, 0.224, 0.220, 0.196, 0.152, 0.108]) * g
    corpo = ovale(p, (0, ZC), np.interp(y, yy, Rx), np.interp(y, yy, Rz)); bocca = 1.478 + 0.034 * np.clip(1 - (x / 0.20) ** 2, 0, 1)
    s.piu(np.maximum(corpo, np.maximum(bocca - y, y - 1.988))); s.piu(np.maximum(np.abs(corpo - 0.007) - 0.016, np.abs(y - bocca - 0.017) - 0.017), 0.005)
    for h in (1.560, 1.872):
        s.piu(np.maximum(np.abs(corpo - 0.005) - 0.011, np.abs(y - h) - 0.0095), 0.003, 4)
    s.m = np.where((np.abs(corpo) < 0.012) & (y > 1.572) & (y < 1.862) & (np.abs(x) > 0.150), 1, s.m)
    for l, piano in ((1.0, 0.205), (-1.0, 0.246)):
        u, v, k = x * l, y - 1.716, z * l - piano; quadro = np.maximum(np.abs(u), np.abs(v))
        s.piu(np.maximum(quadro - 0.146, np.maximum(-0.085 - k, k - 0.022)), 0.006); s.piu(np.maximum(np.abs(quadro - 0.140) - 0.013, np.maximum(-0.06 - k, k - 0.036)), 0.003, 4)
        for sx in (-1, 1):
            for sy in (-1, 1):
                s.piu(np.linalg.norm(np.stack([u - sx * 0.140, v - sy * 0.140, k - 0.034], 1), axis=1) - 0.0215, 0.002, 4)
        s.scava(np.maximum(_sigillo(u, v, 0.0262, 0.0112), np.maximum(-0.095 - k, k - 0.10)))
    s.scava(np.maximum(corpo + SP + 0.012, np.maximum(np.maximum(np.abs(x), np.abs(y - 1.716)) - 0.135, -0.5)))
    s.scava(np.maximum(np.linalg.norm(specchia(p) - V(0.300, 1.886, -0.086), axis=1) - 0.086, 0.215 - np.abs(x))); s.scava(np.maximum(corpo + SP + 0.004, fra(p, 1.40, 1.545)))
    d, e = s.fine(0.0016, 411 + st['seme'], 11.0)
    cuore = scatola(p, (0, 1.720, -0.018), (0.232, 0.150, 0.026), 0.010); q = cuore < d          # il cuore di luce, fra un sigillo e l'altro: sennò si vede fuori dall'altra parte
    e['brace'] = np.where(q, 1.0, e['brace']); return np.minimum(d, cuore), e


def testa_campana(p, st):
    """Per testa una campana di rito, muta da secoli: una feritoia a croce, le borchie, il drago del gancio in cima, e una frangia di piastrine che le chiude il collo."""
    s = Coccio(p); x, y, z = p.T; zc = -0.014; a = np.arctan2(x, z - zc); yy = [2.060, 2.120, 2.220, 2.330, 2.400, 2.440, 2.462]; R = [0.176, 0.164, 0.152, 0.140, 0.122, 0.090, 0.040]
    r = np.interp(y, yy, R); corpo = (np.hypot(x, (z - zc)) - r) * 0.96; bocca = 2.062 + 0.030 * np.cos(a * 2) ** 2
    s.piu(np.maximum(corpo, np.maximum(bocca - y, y - 2.462))); s.piu(np.maximum(np.abs(corpo - 0.006) - 0.015, np.abs(y - bocca - 0.017) - 0.017), 0.004, 4)
    for h in (2.205, 2.300, 2.392):
        s.piu(np.maximum(np.abs(corpo - 0.004) - 0.010, np.abs(y - h) - 0.0085), 0.003)
    s.m = np.where((np.abs(corpo) < 0.010) & (y > 2.112) & (y < 2.196), 1, s.m)
    for h, n0 in ((2.346, 0.5), (2.253, 0.5)):                 # le borchie, saltando il davanti dove guarda
        for i in range(12):
            b = (i + n0) * 2 * np.pi / 12
            if h < 2.30 and abs(np.arctan2(np.sin(b), np.cos(b))) < 0.62:
                continue
            rr = np.interp(h, yy, R); c = V(np.sin(b) * rr, h, zc + np.cos(b) * rr); n = V(np.sin(b), 0, np.cos(b)); s.piu(capsula(p, c - n * 0.004, c + n * 0.026, 0.0225, 0.0150), 0.003, 4)
    q = specchia(p)                                            # il drago del gancio: un corpo ad arco con due teste che mordono la campana
    s.piu(catena(q, *curva([(0.0, 2.560, zc), (0.045, 2.548, zc), (0.074, 2.505, zc), (0.066, 2.455, zc)], [0.0190, 0.0200, 0.0210, 0.0250]), 0.006), 0.004); s.piu(ellissoide(q, (0.070, 2.452, zc + 0.012), (0.028, 0.024, 0.040)), 0.006); s.piu(catena(q, [(0.080, 2.470, zc - 0.016), (0.112, 2.500, zc - 0.040)], [0.012, 0.004]), 0.004); s.piu(ellissoide(p, (0, 2.578, zc), (0.022, 0.030, 0.022)), 0.004, 4)
    for i in range(9):                                         # la frangia
        b = (i - 4) * 0.36; c = V(np.sin(b) * 0.150, 2.018 - 0.012 * (i % 2), zc + np.cos(b) * 0.150); w = (p - c) @ giro(1, np.degrees(b)); s.piu(scatola(w, (0, 0, 0), (0.021, 0.056, 0.0125), 0.005), 0.0, 1); s.piu(np.linalg.norm(w - V(0, -0.066, 0), axis=1) - 0.0150, 0.002, 4)
    s.scava(np.maximum(corpo + SP + 0.034 * liscio(2.105, 2.080, y), fra(p, 1.95, 2.40)))          # (più stretto dove pende la frangia)
    fende = np.minimum(np.maximum(np.abs(np.abs(x) - 0.050) - 0.034, np.abs(y - 2.256 - 0.30 * (np.abs(x) - 0.050)) - 0.0125), np.maximum(np.abs(x) - 0.0105, fra(p, 2.130, 2.262))); s.scava(np.maximum(fende, 0.05 - z))
    return s.fine(0.0014, 421 + st['seme'], 12.0)


# ------------------------------------------------------------------ le armi
def stadera(p, st):
    """La stadera: l'asta con le tacche d'oro, il gancio in fondo e in cima il peso, che è quello con cui picchia."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z); a = np.arctan2(x, z); _asta(p, s, -0.92, 1.30, 0.0205)
    for i in range(9):
        s.piu(np.maximum(ro - 0.0265, np.abs(y - 0.10 - 0.085 * i) - 0.0085), 0.002, 4)
    h = y - 1.300; r = np.interp(h, [-0.21, -0.18, -0.06, 0.05, 0.12, 0.17, 0.21], [0.080, 0.150, 0.178, 0.150, 0.094, 0.062, 0.058]); s.piu(np.maximum((ro - r + 0.006 * np.cos(a * 8)) * 0.90, np.maximum(-0.200 - h, h - 0.205)), 0.0, 0)
    s.piu(np.maximum(np.abs(ro - r + 0.004) - 0.013, np.abs(h + 0.060) - 0.014), 0.003, 4); s.piu(np.maximum(np.abs(ro - r) - 0.013, np.abs(h - 0.120) - 0.012), 0.003, 4); s.piu(anello(p, (0, 1.560, 0), 2, 0.046, 0.0155), 0.004, 4)
    for b in (0, np.pi / 2, np.pi, -np.pi / 2):                # su ogni lato una moneta intagliata
        u, k = x * np.cos(b) - z * np.sin(b), x * np.sin(b) + z * np.cos(b); v = h + 0.0; q = np.maximum(np.abs(u), np.abs(v - 0.030)); rr = np.hypot(u, v - 0.030)
        s.piu(np.maximum(np.abs(rr - 0.060) - 0.0105, np.maximum(0.05 - k, np.abs(ro - r + 0.002) - 0.014)), 0.002, 4); s.scava(np.maximum(q - 0.0200, np.maximum(0.05 - k, k - 0.30)))
    s.scava(np.maximum(ro - r + 0.032, np.abs(h) - 0.110))
    s.piu(np.maximum(ro - 0.028, np.abs(h) - 0.18), 0, 0); s.piu(catena(p, *curva([(0, -0.900, 0), (0.0, -0.985, 0), (0.050, -1.040, 0), (0.100, -1.000, 0), (0.098, -0.935, 0)], [0.017, 0.017, 0.0165, 0.0145, 0.006]), 0.003), 0.004, 3)
    return s.fine(0.0014, 441, 16.0)


def incudine(p, st):
    """Un'incudine strappata dal suo ceppo, su una trave di ferro, con la scoria colata sopra."""
    s = Coccio(p); x, y, z = p.T; d = np.maximum(np.maximum(np.abs(x), np.abs(z)) - 0.026, fra(p, -0.88, 1.24)); s.piu(d, 0, 3)
    s.piu(np.maximum(np.hypot(x, z) - 0.034 - 0.004 * np.cos(y * 170 + 3 * np.arctan2(x, z)), fra(p, -0.30, 0.30)), 0.004, 3); s.piu(ellissoide(p, (0, -0.90, 0), (0.046, 0.050, 0.046)), 0.006, 3)
    vita_ = np.interp(y, [1.20, 1.255, 1.31, 1.37, 1.40], [0.098, 0.070, 0.054, 0.066, 0.084]); s.piu(np.maximum(np.maximum(np.abs(x) - vita_, np.abs(z) - vita_ * 1.75), fra(p, 1.185, 1.42)) - 0.004, 0.006, 3)
    s.piu(scatola(p, (0, 1.455, -0.045), (0.088, 0.056, 0.205), 0.012), 0.008, 3); s.piu(catena(p, *curva([(0, 1.455, 0.120), (0, 1.462, 0.240), (0, 1.482, 0.350), (0, 1.510, 0.430)], [0.060, 0.056, 0.036, 0.008]), 0.004, schiaccia=(0.85, 1, 1)), 0.012, 3); s.piu(scatola(p, (0, 1.205, 0), (0.108, 0.026, 0.150), 0.010), 0.004, 3)
    colata = _crosta(fondi(ellissoide(p, (0.035, 1.500, -0.130), (0.105, 0.062, 0.120)), fondi(ellissoide(p, (0.030, 1.340, -0.080), (0.088, 0.120, 0.080)), ellissoide(p, (0.0, 1.110, 0.0), (0.070, 0.105, 0.070)), 0.05), 0.05), p, 7, 0.050); s.piu(colata, 0.012, 3); _finestre(s, colata, p, 7, 0.60, 0.030)
    for da, v, l in (((0.075, 1.290, -0.10), (0.35, -1.0, -0.1), 0.17), ((0.0, 1.060, 0.045), (0.1, -1.0, 0.35), 0.15)):
        s.piu(_punta(p, da, v, l, 0.030), 0.016, 3)
    return s.fine(0.0020, 451, 14.0)


def timbro(p, st):
    """Il gran sigillo su un'asta: chi lo prende si porta via il segno."""
    s = Coccio(p); x, y, z = p.T; _asta(p, s, -0.92, 1.16, 0.0230); h = y - 1.300; quadro = np.maximum(np.abs(x), np.abs(h)); az = np.abs(z)
    s.piu(np.maximum(quadro - 0.120, az - 0.185) - 0.003, 0.0, 0); s.piu(np.maximum(np.abs(quadro - 0.128) - 0.012, np.abs(az - 0.168) - 0.020), 0.003, 4); s.piu(np.maximum(np.abs(quadro - 0.122) - 0.012, az - 0.016), 0.003, 4)
    s.scava(np.maximum(_sigillo(x * np.sign(z + 1e-9), h, 0.0225, 0.0100), 0.145 - az))
    q = specchia(p); s.piu(ellissoide(p, (0, 1.452, -0.010), (0.074, 0.040, 0.105)), 0.010); s.piu(ellissoide(p, (0, 1.476, 0.100), (0.036, 0.032, 0.044)), 0.012); s.piu(catena(q, [(0.055, 1.445, 0.070), (0.088, 1.420, 0.092)], [0.022, 0.018]), 0.008); s.piu(catena(q, [(0.055, 1.445, -0.080), (0.088, 1.420, -0.102)], [0.022, 0.018]), 0.008); s.piu(np.linalg.norm(q - V(0.022, 1.492, 0.128), axis=1) - 0.0105, 0.001, 4)          # il pomo: una bestia col guscio
    return s.fine(0.0014, 461, 16.0)
