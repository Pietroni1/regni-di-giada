"""Il Dormiente del Lago (giganti.py): l'isola che si alza. Un gigante di pietra chiara che dormiva sul fianco in fondo al lago.

La sua sinistra (x > 0) stava sott'acqua: è liscia, levigata, con le righe di livello del lago e le conchiglie d'acqua dolce, e l'avambraccio ha ancora la forma del cuscino. La destra
stava fuori ed è diventata un'isola: muschio, felci, un pino nano storto, la scaletta che gli gira attorno al fianco, la cappella con la lanterna, il molo rotto con la barca legata. Il volto
è sereno, a occhi chiusi; quando si aprono (lo disegna la pelle, sulle palpebre) dentro c'è il cielo. Misure del golem: 2,8 da terra alla cima del capo (nel gioco ×2,35).
Materiali: 0 pietra nuda, 1 muschio, 2 legno, 3 capelli di pietra, 4 oro, 5 foglie e felci, 6 aghi di pino, 7 la luce della lanterna, 9 madreperla, 10 tegole, 11 la veste, 12 lacca rossa, 13 corda, 8 il cielo che ha dentro."""
from giganti_forme import *
from giganti_natura import *
from giganti_canne import Fascio, conchiglia, chiocciola

DA, FILE, USA = 'creatura_golem', 'creatura_dormiente', ('giganti_natura',)
ARDE = 7
TINTE = ((0.50, 0.52, 0.47), (0.12, 0.26, 0.05), (0.24, 0.14, 0.07), (0.34, 0.42, 0.44), (0.62, 0.42, 0.12), (0.07, 0.30, 0.10), (0.03, 0.16, 0.10), (0.9, 0.6, 0.25), (0.05, 0.16, 0.55), (0.66, 0.56, 0.52), (0.09, 0.12, 0.17), (0.10, 0.30, 0.36),
         (0.50, 0.06, 0.03), (0.46, 0.38, 0.24), (0.1, 0.25, 0.8))


def tinta(P, N, U, base):
    m = np.round(U[:, 0]).astype(int); fuori = liscio(0.06, -0.10, P[:, 0] + 0.10 * (rumore(P, 7.0, 3) - 0.5)); q = ((m == 0) | (m == 11) | (m == 3))[:, None]; verde = fuori * liscio(-0.35, 0.45, N[:, 1] - 0.9 * N[:, 0] + 0.8 * (rumore(P, 11.0, 5) - 0.5))
    b = np.where((m == 11)[:, None], base * (1 - 0.75 * fuori[:, None]) + V(0.44, 0.42, 0.36) * 0.75 * fuori[:, None], base); return np.where(q, b * (1 - 0.55 * verde[:, None]) + V(0.12, 0.24, 0.05) * 0.55 * verde[:, None], b)


SPALLA_G, GOMITO_G, POLSO_G = V(0.4478, 2.3008, -0.008), V(0.7386, 1.7982, -0.0213), V(0.9709, 1.275, 0.1784)
ANCA_G, GINOCCHIO_G, CAVIGLIA_G = V(0.2375, 1.4409, -0.0091), V(0.3329, 0.8538, 0.0301), V(0.3929, 0.1622, 0.0088)
LUNGO_BRACCIO = (POLSO_G - GOMITO_G) / np.linalg.norm(POLSO_G - GOMITO_G)


def fondi_max(a, b, k):
    return -fondi(-a, -b, k)


# ------------------------------------------------------------------ i noccioli (senza panni né muschio)
def n_busto(p):
    q = specchia(p); d = fondi(ellissoide(p, (0, 2.035, -0.020), (0.370, 0.370, 0.250)), ellissoide(p, (0, 2.255, -0.080), (0.430, 0.190, 0.190)), 0.12)
    d = fondi(d, ellissoide(q, (0.170, 2.125, 0.120), (0.185, 0.135, 0.120)), 0.07); return fondi(d, ellissoide(q, (0.200, 2.070, -0.150), (0.190, 0.230, 0.120)), 0.08)


def n_ventre(p): return fondi(ellissoide(p, (0, 1.79, -0.015), (0.285, 0.27, 0.205)), ellissoide(specchia(p), (0.12, 1.80, 0.09), (0.12, 0.20, 0.10)), 0.08)
def n_bacino(p): return fondi(ellissoide(p, (0, 1.555, -0.025), (0.355, 0.200, 0.250)), ellissoide(specchia(p), (0.17, 1.45, -0.06), (0.17, 0.18, 0.20)), 0.10)
def n_collo(p): return fondi(capsula(p, V(0, 2.22, -0.045), V(0, 2.50, 0.030), 0.150, 0.112), capsula(specchia(p), V(0.21, 2.33, -0.08), V(0.03, 2.47, -0.02), 0.070, 0.060), 0.06)
def n_spalla(p): return capsula(p, V(0.20, 2.32, -0.06), V(0.43, 2.300, -0.010), 0.115, 0.150)


def _arto(p, a, b, us, rs, k=0.04):
    """Un arto: attorno all'asse da `a` a `b`, col raggio che cambia; `us` in frazioni della lunghezza."""
    ax = b - a; l = np.linalg.norm(ax); u = (p - a) @ ax / (l * l); o = np.linalg.norm(p - a - u[:, None] * ax, axis=1); d = (o - np.interp(u, us, rs)) * 0.92; return fondi_max(fondi_max(d, (u - us[-1]) * l, k), (us[0] - u) * l, k)


def n_braccio(p):
    d = fondi(ellissoide(p, (0.490, 2.270, -0.010), (0.172, 0.190, 0.172)), _arto(p, SPALLA_G, GOMITO_G, (0.0, 0.3, 0.6, 0.88, 1.08), (0.150, 0.142, 0.130, 0.104, 0.110)), 0.06)
    d = fondi(d, ellissoide(p, (0.590, 2.045, 0.050), (0.092, 0.170, 0.085), giro(2, 30)), 0.05); return fondi(d, ellissoide(p, (0.600, 2.060, -0.085), (0.095, 0.190, 0.080), giro(2, 30)), 0.05)


def n_avambraccio(p):
    d = _arto(p, GOMITO_G, POLSO_G, (-0.10, 0.0, 0.18, 0.40, 0.75, 1.04), (0.098, 0.108, 0.134, 0.126, 0.090, 0.082)); return fondi(d, ellissoide(p, (0.810, 1.700, 0.045), (0.075, 0.150, 0.080), giro(2, 24)), 0.05)


def n_mano(p): return fondi(capsula(p, POLSO_G - LUNGO_BRACCIO * 0.05, V(0.990, 1.170, 0.205), 0.080, 0.075), ellissoide(p, (0.990, 1.150, 0.205), (0.055, 0.110, 0.095)), 0.04)
def n_coscia(p): return _arto(p, ANCA_G, GINOCCHIO_G, (-0.14, 0.0, 0.20, 0.55, 0.90, 1.08), (0.130, 0.165, 0.184, 0.170, 0.136, 0.132))
def n_stinco(p): return _arto(p, GINOCCHIO_G, CAVIGLIA_G, (-0.12, 0.0, 0.25, 0.55, 0.85, 1.05), (0.118, 0.134, 0.142, 0.118, 0.092, 0.092))
def n_piede(p): return fondi(ellissoide(p, (0.400, 0.075, 0.060), (0.105, 0.085, 0.230)), capsula(p, CAVIGLIA_G + V(0, 0.05, 0), V(0.395, 0.06, -0.02), 0.092, 0.100), 0.05)


def _dentro(s, p, *vicini):
    for f in vicini:
        s.giuntura(f(p) < -0.024)
    return s


# ------------------------------------------------------------------ quello che ha addosso
def _muschio(s, p, dove, seme, alto=0.030):
    """Cuscini di muschio: gobbe tonde, fitte dove `dove` (0…1) è alto, ma a chiazze: qua e là torna fuori la pietra."""
    a = 0.62 * rumore(p, 5.2, seme) + 0.38 * rumore(p, 14.0, seme + 1); b = rumore(p, 24.0, seme + 2); t = np.clip(dove * 1.30 + 2.6 * (a - 0.5) - 0.72, 0, 1) ** 0.6 * np.clip(dove * 9 - 0.25, 0, 1); s.smalto(alto * t * (0.66 + 0.55 * b), 1, 0.0035); return s


def _pietra(d, p, seme, quanto=1.0):
    """La pietra della parte emersa, mangiata dalla pioggia: buchi e scalini. Dall'altra parte l'acqua l'ha lisciata."""
    ruvida = liscio(0.10, -0.12, p[:, 0] + 0.08 * (rumore(p, 6.0, 90) - 0.5)) * quanto; return d + ruvida * (0.020 * (rumore(p, 8.0, seme) - 0.45) + 0.012 * (np.abs(rumore(p * V(1, 1.6, 1), 17.0, seme + 1) - 0.5) * 2 - 0.4))


def _sulla(f, c, passi=8):
    """Porta un punto sulla superficie di `f`, camminando lungo la pendenza. Rende (punto, normale)."""
    c = V(*c)
    for _ in range(passi):
        e = 0.004; q = np.stack([c] + [c + e * V(*k) for k in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]); v = f(q); g = (v[1:] - v[0]) / e; n = g / max(np.linalg.norm(g), 1e-6); c = c - n * v[0] / max(np.linalg.norm(g), 0.5)
    return c, n


def _semina(f, centro, raggio, quanti, r, seme, tipo='vvc', spinta=0.2):
    """Un mucchietto di conchiglie sulla superficie `f` attorno a `centro`: una grossa, e due o tre piccole poco più in là. Sono reti fatte a mano (giganti_canne.conchiglia): dalla griglia uscivano come
    chicchi di mais scoppiato."""
    dado = np.random.default_rng(seme); esce = []; centro, n0 = _sulla(f, V(*centro)); piano = terna(tuple(n0), (0.2, 1, 0.1)); quanti = 4 if quanti > 7 else 3 if quanti > 3 else 2
    for i in range(quanti):
        a = i * 2.3 + seme; g = r * (0.95, 0.56, 0.66, 0.44)[i]; v = (piano[:, 0] * np.cos(a) + piano[:, 1] * np.sin(a)) * (0 if i == 0 else (r * 0.95 + g) * dado.uniform(1.25, 1.75)); c, n = _sulla(f, centro + v); fuori = n + spinta * dado.normal(size=3)
        esce.append((tuple(c + n * g * 0.02), tuple(fuori / np.linalg.norm(fuori)), tuple(dado.normal(size=3)), g, 'v' if i == 0 else tipo[(i + seme) % len(tipo)]))
    return esce


def _felci(f, centro, verso, quante, lungo, seme, apre=0.8):
    """Un ciuffo di felci che nasce da un punto della superficie `f` e si apre attorno a `verso`."""
    dado = np.random.default_rng(seme); c, n = _sulla(f, centro); v0 = V(*verso) / np.linalg.norm(verso); esce = []
    for i in range(quante):
        a = 2 * np.pi * (i + 0.5 * dado.random()) / quante; R = terna(v0, n + 0.01); v = v0 + apre * (np.cos(a) * R[:, 0] + np.sin(a) * R[:, 1]); v = v / np.linalg.norm(v) + V(0, 0.25, 0); l = lungo * dado.uniform(0.75, 1.1)
        esce.append((tuple(c - n * 0.012), tuple(v), tuple(v0 * 1.2 - v + V(0, 0.8, 0)), l, l * 0.40))
    return esce


def _metti_felci(s, quali, k=0.004):
    for da, v, su, l, w in quali:
        s.piu(felce(s.p, da, v, su, l, w), k, 5)


# ------------------------------------------------------------------ il busto: la veste copre la spalla sinistra e lascia nudo il petto dalla parte dell'isola
def _orlo_veste(p):
    """Quanto un punto sta dentro alla veste: il lembo scende dal collo, a sinistra, al fianco destro."""
    x, y, z = p.T; return 0.766 * (x - 0.105 - 0.05 * liscio(0.0, -0.2, z)) - 0.642 * (y - 2.420) - 0.035 * np.sin((y - 1.75) * 5.0)


def _panno(p, f, seme):
    """Le pieghe della veste sul busto: seguono il lembo, come quelle delle statue antiche."""
    w = f + 0.030 * (rumore(p * V(1, 1, 1.0), 3.2, seme) - 0.5) + 0.012 * np.sin(p[:, 0] * 6 + p[:, 1] * 3); a = w / 0.088; c = np.abs((a % 1.0) - 0.5) * 2; return 0.020 * (c ** 1.5 - 0.35) * liscio(0.045, 0.10, f)


CAPPELLA = V(-0.265, 2.470, -0.135)                               # dove poggia
PINO = ((-0.395, 2.360, -0.190), (-0.520, 2.480, -0.235), (-0.660, 2.560, -0.225), (-0.700, 2.690, -0.185), (-0.610, 2.800, -0.175), (-0.560, 2.930, -0.215))
PALCHI = (((-0.555, 2.990, -0.215), (0.05, 1, 0.05), 0.190, 0.085, 1.0), ((-0.780, 2.790, -0.150), (-0.25, 1, 0.12), 0.165, 0.070, 2.2), ((-0.500, 2.810, -0.290), (0.15, 1, -0.25), 0.150, 0.065, 3.1), ((-0.690, 2.620, -0.330), (-0.20, 1, -0.30), 0.135, 0.058, 4.3), ((-0.660, 2.900, -0.060), (-0.10, 1, 0.30), 0.130, 0.060, 5.2))


def _cappella(s, p):
    """Una cappella da pescatori, alta mezzo metro: quattro pilastrini, il tetto a due falde rialzate, la porta aperta con la lanterna dentro, tre gradini davanti."""
    R = np.stack([V(*v) for v in terna((0.10, 0.0, 1.0), (-0.10, 1.0, 0.06)).T], 1); c = CAPPELLA
    def f(q):
        w = (q - c) @ R; m = Massa(w); x, y, z = w.T; ax = np.abs(x)
        m.piu(scatola(w, (0, 0.012, 0), (0.108, 0.026, 0.098), 0.006), 0, 0)                                                          # lo zoccolo di pietra
        for i, (yy, zz) in enumerate(((0.000, 0.122), (-0.032, 0.152), (-0.064, 0.182))):                                                 # i tre gradini
            m.piu(scatola(w, (0, yy, zz), (0.070 + 0.012 * i, 0.020, 0.030), 0.006), 0.0, 0)
        m.piu(np.maximum(scatola(w, (0, 0.110, -0.004), (0.080, 0.080, 0.070), 0.004), -scatola(w, (0, 0.110, 0.02), (0.064, 0.074, 0.070), 0.004)), 0, 2)      # le pareti
        for sx in (-1, 1):
            m.piu(capsula(w, V(sx * 0.084, 0.03, 0.072), V(sx * 0.084, 0.190, 0.072), 0.0115, 0.0105), 0, 12); m.piu(capsula(w, V(sx * 0.084, 0.03, -0.072), V(sx * 0.084, 0.190, -0.072), 0.0115, 0.0105), 0, 12)
        m.piu(scatola(w, (0, 0.186, 0.074), (0.100, 0.010, 0.012), 0.003), 0, 12); m.piu(np.maximum(np.abs(np.hypot(ax - 0.040, y - 0.185) - 0.026) - 0.004, np.abs(z - 0.074) - 0.008), 0.002, 12)
        # il tetto: due falde curve, che si alzano agli angoli; le tegole a file
        alza = 0.055 * (np.abs(z) / 0.13) ** 3 * liscio(0.05, 0.15, ax); falda = y - 0.290 + 0.62 * ax - 0.55 * ax * ax / 0.17 * 0.6 - alza; tegole = 0.0045 * np.cos(z * 2 * np.pi / 0.026) + 0.004 * ((ax / 0.030) % 1.0)
        m.piu(np.maximum(np.maximum(np.abs(falda) * 0.85 - 0.010 - tegole, ax - 0.168), np.abs(z) - 0.132), 0, 10); m.piu(np.maximum(np.maximum(np.maximum(falda + 0.004, 0.185 - y), np.abs(z) - 0.070), ax - 0.100), 0, 2)
        m.piu(capsula(w, V(0, 0.300, -0.140), V(0, 0.300, 0.140), 0.0145, 0.0145), 0.002, 10)
        for sz in (-1, 1):
            m.piu(catena(w, *curva([(0, 0.300, sz * 0.132), (0, 0.318, sz * 0.150), (0, 0.345, sz * 0.150)], [0.012, 0.010, 0.003]), 0.002), 0.002, 4)
        m.piu(ellissoide(w, (0, 0.105, 0.020), (0.030, 0.038, 0.030)), 0, 7); m.piu(np.maximum(np.hypot(x, z - 0.020) - 0.020, np.abs(np.abs(y - 0.105) - 0.038) - 0.005), 0, 4); m.piu(capsula(w, V(0, 0.145, 0.020), V(0, 0.185, 0.020), 0.0035, 0.0035), 0, 4)      # la lanterna
        return m
    v = np.linalg.norm(p - c - R @ V(0, 0.14, 0.03), axis=1); i = v < 0.32; d = np.maximum(v - 0.32, 0) + 0.02; mm = np.zeros(len(p))
    if i.any():
        m = f(p[i]); d[i] = m.d; mm[i] = m.m
    su = d < s.d; s.m = np.where(su, mm, s.m); s.par = np.where(su, 0, s.par); s.pesa = np.where(su, 2.2, s.pesa); s.d = fondi(s.d, d, 0.006); s.figura('cappella', d); return s


def _pino(s, p):
    """Il pino nano: il tronco storto dal vento, i rami, i palchi di aghi."""
    q = np.linalg.norm(p - V(-0.60, 2.72, -0.21), axis=1); v = q < 0.58; d = np.maximum(q - 0.58, 0) + 0.03; a = d.copy()
    if v.any():
        w = p[v]; tronco = catena(w, *curva(PINO, (0.060, 0.050, 0.043, 0.036, 0.029, 0.018)), 0.006) + 0.006 * np.sin(w[:, 1] * 95 + 5 * rumore(w, 9.0, 8)) * rumore(w, 14.0, 9)
        for da, e, r in (((-0.700, 2.690, -0.185), (-0.790, 2.790, -0.150), 0.020), ((-0.655, 2.750, -0.180), (-0.660, 2.890, -0.070), 0.017), ((-0.655, 2.560, -0.225), (-0.690, 2.610, -0.330), 0.018), ((-0.600, 2.810, -0.180), (-0.510, 2.800, -0.280), 0.017)):
            tronco = fondi(tronco, catena(w, [da, tuple((V(*da) + V(*e)) / 2 + V(0, -0.012, 0)), e], (r, r * 0.85, r * 0.6), 0.004), 0.010)
        d[v] = tronco; aghi = np.full(len(w), 9.0)
        for c, su, l, h, seme in PALCHI:
            aghi = np.minimum(aghi, chioma(w, c, su, l, h, seme))
        a[v] = aghi
    s.piu(d, 0.018, 2, pesa=1.2); s.piu(a, 0.0, 6, pesa=0.8); s.figura('pino', np.minimum(d, a)); return s


def _scala(s, p, d0, a0, a1, y0, y1, gradini, largo=0.080, cx=0.0, cz=-0.02):
    """La scaletta che gira attorno al fianco: gradini che sporgono dalla pietra, dall'angolo `a0` ad `a1` (giri: 0 = davanti, 0,25 = a destra di chi guarda il volto, cioè il suo fianco destro)."""
    a = np.arctan2(-(p[:, 0] - cx), p[:, 2] - cz) / (2 * np.pi); t = (a - a0) / (a1 - a0) * gradini; i = np.clip(np.floor(t), 0, gradini - 1); su = y0 + (y1 - y0) * (i + 1) / gradini; f = np.abs(t - i - 0.5) - 0.5; passo = abs(a1 - a0) / gradini * 2 * np.pi * 0.40
    d = np.maximum(np.maximum(d0 - largo * (1 + 0.10 * np.sin(i * 2.4)), p[:, 1] - su), np.maximum(su - 0.062 - p[:, 1], f * passo - 0.003)); s.piu(fondi_max(d, d0 - largo * 1.12, 0.010), 0.004, 0); return s


def _busto(p):
    s = Massa(p); x, y, z = p.T; base = n_busto(p); q = specchia(p); nudo = fondi(base, catena(q, *curva([(0.030, 2.350, 0.115), (0.170, 2.378, 0.085), (0.360, 2.372, -0.010)], [0.020, 0.022, 0.026]), 0.004), 0.030)
    nudo = togli(nudo, capsula(p, V(0, 2.24, 0.262), V(0, 1.96, 0.268), 0.012, 0.010), 0.045); s.piu(_pietra(nudo, p, 11), 0, 0)
    f = _orlo_veste(p); vestito = fondi_max(base - 0.030 - _panno(p, f, 12), -f * 0.85, 0.012); s.piu(vestito, 0.0, 11); s.piu(fondi_max(base - 0.044, np.abs(f - 0.026) * 0.85 - 0.024, 0.012), 0.004, 11)                      # la veste, e il suo lembo
    # l'isola
    _muschio(s, p, liscio(0.02, -0.16, x + 0.08 * (rumore(p, 5.0, 31) - 0.5)) * liscio(2.02, 2.34, y - 0.35 * x), 32)
    _scala(s, p, base, 0.115, 0.345, 1.790, 2.330, 10, 0.085)
    _pino(s, p); _cappella(s, p); _metti_felci(s, FELCI_BUSTO); _dentro(s, p, n_ventre, n_collo, lambda w: n_braccio(specchia(w))); return s.chiudi()


# ------------------------------------------------------------------ la testa
CAPO, INCLINA, GRANDE = V(0.010, 2.618, 0.078), giro(2, -9) @ giro(0, 8) @ giro(1, 5), 1.86


def _nel_capo(p): return (p - CAPO) @ INCLINA / GRANDE


def _capelli(w):
    """I capelli di pietra, pettinati all'indietro a onde come l'acqua di un fiume, raccolti in una crocchia bassa."""
    x, y, z = w.T; q = specchia(w); an = np.arctan2(x, y - 0.02); indietro = 0.055 - z; onda = np.cos(an * 17 + 2.4 * np.sin(indietro * 26) + 1.2 * np.sin(an * 5)) * 0.0030
    calotta = ellissoide(w, (0, 0.026, -0.018), (0.0905, 0.1130, 0.1085)) - onda; attaccatura = z - 0.062 + 0.62 * np.maximum(0.072 - y, 0) - 0.10 * np.abs(x); sotto = -0.075 - y - 0.45 * np.minimum(z + 0.02, 0)
    d = fondi_max(fondi_max(calotta, attaccatura, 0.010), sotto, 0.012)
    crocchia = ellissoide(w, (0, 0.062, -0.128), (0.050, 0.046, 0.042)); giro_ = np.arctan2(w[:, 1] - 0.062, x); d = fondi(d, crocchia - 0.0032 * np.cos(giro_ * 5 + np.hypot(x, w[:, 1] - 0.062) * 150), 0.010)
    # le ciocche lunghe davanti alle orecchie, fino al petto: due per parte, piatte, che ondeggiano come alghe
    for k, (dz, l, g, r) in enumerate(((0.0, 1.0, 0.0, 0.0088), (-0.013, 0.82, 1.6, 0.0070))):
        c = curva([(0.0720, 0.050, 0.044 + dz), (0.0850, 0.006, 0.040 + dz), (0.0885 - 0.003 * np.sin(g), -0.040 * l, 0.030 + dz + 0.006 * np.sin(g)), (0.0800, -0.085 * l, 0.042 + dz), (0.0765 + 0.004 * np.cos(g), -0.122 * l, 0.052 + dz), (0.0830, -0.158 * l, 0.046 + dz)],
                  [r * 0.8, r, r * 1.05, r * 1.0, r * 0.75, r * 0.15]); d = fondi(d, catena(q, *c, 0.002, (1.55, 1.0, 0.85)) * 0.72, 0.003)
    return d


def _diadema(w):
    x, y, z = w.T; q = specchia(w); banda = np.maximum(np.abs(ellissoide(w, (0, 0.026, -0.018), (0.0905, 0.1130, 0.1085)) - 0.004) - 0.0045, np.maximum(np.abs(y - 0.058 - 0.10 * (z - 0.06)) - 0.0062, 0.0 - z)); d = banda
    d = fondi(d, catena(q, *curva([(0.000, 0.066, 0.0965), (0.012, 0.082, 0.0930), (0.026, 0.080, 0.0880), (0.030, 0.068, 0.0880), (0.022, 0.063, 0.0920)], [0.0040, 0.0044, 0.0040, 0.0034, 0.0022]), 0.001), 0.002); d = fondi(d, catena(q, *curva([(0.034, 0.066, 0.0860), (0.046, 0.082, 0.0790), (0.060, 0.076, 0.0680)], [0.0036, 0.0042, 0.0018]), 0.001), 0.002)
    return d


def _testa(p):
    s = Massa(p); w = _nel_capo(p); s.piu(_pietra(n_collo(p), p, 41, 0.6), 0, 0)
    for y0, r in ((2.405, 0.122), (2.372, 0.128)):                                                          # le pieghe del collo
        s.meno(np.maximum(anello(p, (0, y0, 0.012), 1, r, 0.005), (0.055 - p[:, 2]) * 0.6), 0.010)
    v = np.linalg.norm(p - CAPO, axis=1); i = v < 0.40; d = np.maximum(v - 0.40, 0) + 0.02; cap = d.copy(); oro = d.copy(); goccia_ = d.copy()
    if i.any():
        d[i] = volto_sereno(w[i])[0] * GRANDE; cap[i] = _capelli(w[i]) * GRANDE; oro[i] = _diadema(w[i]) * GRANDE; goccia_[i] = ellissoide(w[i], (0, 0.049, 0.1025), (0.0070, 0.0110, 0.0060)) * GRANDE
    s.piu(d, 0.030, 0, pesa=3.4); s.piu(cap, 0.003, 3, pesa=1.8); s.piu(oro, 0.002, 4, pesa=1.6); s.piu(goccia_, 0.001, 9, pesa=2.0)
    x, y, z = p.T; _muschio(s, p, liscio(-0.030, -0.120, x + 0.05 * (rumore(p, 9.0, 51) - 0.5)) * liscio(2.62, 2.72, y + 0.25 * np.maximum(-z, 0)) * (cap < 0.02), 52, 0.020); _metti_felci(s, FELCI_TESTA)
    _dentro(s, p, n_busto); return s.chiudi()


# ------------------------------------------------------------------ ventre e bacino
def _ventre(p):
    s = Massa(p); x, y, z = p.T; base = n_ventre(p); f = _orlo_veste(p); s.piu(_pietra(base, p, 61), 0, 0); s.piu(fondi_max(base - 0.034 - _panno(p, f, 12), -f * 0.85, 0.012), 0.0, 11); s.piu(fondi_max(base - 0.047, np.abs(f - 0.026) * 0.85 - 0.024, 0.012), 0.004, 11)
    # la fascia in vita: due giri di stoffa ritorta, il nodo sul davanti, a sinistra
    a = np.arctan2(x, z + 0.02); s.piu(fondi_max(n_ventre(p * V(1, 0, 1) + V(0, 1.70, 0)) - 0.058 - 0.010 * np.cos(y * 118 + a * 3.0 + 1.5 * np.sin(a * 2)), np.abs(y - 1.690 - 0.02 * np.sin(a + 0.6)) - 0.052, 0.020), 0.006, 11)
    _muschio(s, p, liscio(-0.04, -0.20, x + 0.08 * (rumore(p, 5.0, 31) - 0.5)) * 0.75, 63, 0.022); _dentro(s, p, n_busto, n_bacino); return s.chiudi()


MOLO = V(-0.270, 1.565, 0.115), terna((-0.44, -0.07, 0.89), (-0.05, 1.0, 0.06))        # dove nasce il molo e i suoi assi: z verso fuori, y in su
BRICIOLE = True                                                                             # le isole di muschio staccate si buttano (giganti.senza_briciole)
ORMEGGIO = MOLO[0] + MOLO[1] @ V(-0.112, -0.030, 0.420)                                     # dove è legata la barca (Capi._dormiente ha lo stesso numero)


def _molo(s, p):
    """Il molo: due traverse su pali, sette assi, l'ultima spezzata; il palo d'ormeggio con la corda."""
    c, R = MOLO; v = np.linalg.norm(p - c - R @ V(0, 0, 0.22), axis=1); i = v < 0.50; d = np.maximum(v - 0.50, 0) + 0.02; mm = np.full(len(p), 2.0)
    if i.any():
        w = (p[i] - c) @ R; m = Massa(w)
        for k, (zz, sx, l, g) in enumerate(((0.070, 0, 0.158, 2), (0.136, 0.006, 0.164, -3), (0.202, -0.005, 0.156, 4), (0.268, 0.010, 0.162, -2), (0.335, -0.004, 0.154, 5), (0.402, 0.004, 0.160, -3), (0.470, -0.062, 0.098, -10))):
            q = (w - V(sx, 0.004 * np.sin(k * 2.1), zz)) @ giro(1, g); m.piu(tavola(np.stack([q[:, 0] + l, q[:, 1], q[:, 2]], 1), 2 * l, 0.058, 0.024, k, 0.085 if k == 6 else 0.020), 0, 2)
        for sx in (-0.106, 0.106):
            m.piu(capsula(w, V(sx, -0.032, -0.08), V(sx, -0.032, 0.445 if sx < 0 else 0.390), 0.0205, 0.0180), 0, 2); m.piu(capsula(w, V(sx * 1.06, 0.095 if sx < 0 else 0.062, 0.392 if sx < 0 else 0.345), V(sx * 1.02, -0.215, 0.380 if sx < 0 else 0.335), 0.0225, 0.0165), 0, 2)
            m.piu(capsula(w, V(sx, -0.190, 0.350), V(sx * 0.9, -0.100, 0.030), 0.0130, 0.0145), 0, 2)
        for h in (0.066, 0.045, 0.024):
            m.piu(anello(w, (-0.112, h, 0.392), 1, 0.0235, 0.0080), 0, 13)
        d[i] = m.d; mm[i] = m.m
    su = d < s.d; s.m = np.where(su, mm, s.m); s.par = np.where(su, 0, s.par); s.pesa = np.where(su, 1.5, s.pesa); s.d = fondi(s.d, d, 0.004); s.figura('molo', d); return s


def _lembo(p, davanti):
    """Un lembo della veste che pende dalla cintura, davanti o dietro."""
    x, y, z = p.T; s = 1 if davanti else -1; giu = 1.150 if davanti else 1.080; t = np.clip((1.66 - y) / (1.66 - giu), 0, 1); largo = 0.120 + 0.050 * t; zz = s * (0.255 + 0.045 * np.sin(t * 2.2)) - 0.02; pieghe = 0.014 * np.cos(x / largo * 8.5 + 0.7 * s + 2 * t) * (0.35 + 0.65 * t)
    return fondi_max(np.maximum(np.abs(x - 0.02 * s) - largo, np.abs(z - zz + 0.9 * x * x * s - pieghe) - 0.020), np.maximum(giu + 0.020 * np.cos(x / largo * 8.5 + 0.7 * s) - y, y - 1.68), 0.014) * 0.85


def _bacino(p):
    s = Massa(p); x, y, z = p.T; base = n_bacino(p); a = np.arctan2(x, z + 0.02); s.piu(_pietra(base - 0.018 - 0.013 * np.cos(a * 11 + 2.0 * np.sin(y * 7) + 1.0) * liscio(1.66, 1.50, y), p, 71), 0, 11)
    s.piu(_lembo(p, True), 0.008, 11); s.piu(_lembo(p, False), 0.008, 11)
    # i due capi della fascia, dal nodo
    s.piu(ellissoide(p, (0.105, 1.660, 0.262), (0.052, 0.040, 0.036)) - 0.004 * np.cos(p[:, 0] * 130), 0.008, 11)
    for q, r in ((((0.105, 1.655, 0.275), (0.120, 1.520, 0.305), (0.100, 1.360, 0.300), (0.125, 1.215, 0.290)), 1), (((0.120, 1.655, 0.270), (0.175, 1.540, 0.285), (0.185, 1.420, 0.280), (0.215, 1.320, 0.265)), 2)):
        s.piu(catena(p, *curva(q, [0.024, 0.030, 0.034, 0.038]), 0.004, (1.0, 1.0, 2.0)) * 0.7, 0.004, 11)
    _muschio(s, p, liscio(-0.06, -0.24, x + 0.08 * (rumore(p, 5.0, 31) - 0.5)), 73); _scala(s, p, base - 0.010, 0.085, 0.190, 1.500, 1.690, 4, 0.075)
    _molo(s, p); _metti_felci(s, FELCI_BACINO); _dentro(s, p, n_ventre, lambda w: n_coscia(specchia(w))); return s.chiudi()


# ------------------------------------------------------------------ gli arti (scritti per il sinistro; `lato` = -1 quello dell'isola)
def _spalla(p, lato):
    s = Massa(p); base = n_spalla(p)
    if lato > 0:
        s.piu(base - 0.026, 0, 11)
    else:
        s.piu(_pietra(base, p * V(-1, 1, 1), 21), 0, 0); _muschio(s, p, liscio(2.36, 2.44, p[:, 1]), 22)
    _dentro(s, p, n_braccio, n_busto); return s.chiudi()


def _braccio(p, lato):
    s = Massa(p); base = n_braccio(p); ax = GOMITO_G - SPALLA_G; l = np.linalg.norm(ax); u = (p - SPALLA_G) @ ax / (l * l); w = p - SPALLA_G - u[:, None] * ax
    if lato > 0:                                                # la manica, larga, fino al gomito; sotto il braccio è liscio
        s.piu(base, 0, 0); R = terna(tuple(ax), (0, 0, 1)); an = np.arctan2(w @ R[:, 0], w @ R[:, 1]); apre = 0.055 * liscio(0.15, 0.92, u) ** 1.4
        pieghe = (0.020 * np.cos(an * 7 + 3.2 * u + 1.2 * np.sin(an * 2)) + 0.008 * np.cos(an * 13 + 1.0)) * liscio(0.05, 0.7, u); fuori = base - 0.032 - apre - pieghe; manica = fondi_max(np.maximum(fuori, -(fuori + 0.030) * liscio(0.55, 0.65, u) - 9.0 * (u < 0.55)), (u - 0.90 - 0.020 * np.cos(an * 7 + 3)) * l, 0.010)
        s.piu(manica, 0, 11); s.piu(fondi_max(np.abs(fuori + 0.010) - 0.017, np.abs(u - 0.875 - 0.020 * np.cos(an * 7 + 3)) * l - 0.020, 0.008), 0.003, 11)
    else:
        s.piu(_pietra(base, p * V(-1, 1, 1), 33), 0, 0); _muschio(s, p, liscio(-0.05, 0.09, w[:, 0] + 0.7 * w[:, 1] + 0.05 * (rumore(p, 7.0, 34) - 0.5)) * liscio(0.95, 0.55, u), 35); _metti_felci(s, FELCI_BRACCIO); _radici(s, RADICI_BRACCIO)
    _dentro(s, p, n_avambraccio, n_busto, n_spalla); return s.chiudi()


CUSCINO = GOMITO_G + (POLSO_G - GOMITO_G) * 0.46 + V(0.040, 0.030, 0.052), terna((0.62, 0.30, 0.72), tuple(-LUNGO_BRACCIO))


def _cuscino(p):
    """Il cuscino su cui dormiva, di pietra come lui: imbottito, coi fiocchi agli angoli e l'impronta della guancia."""
    c, R = CUSCINO; v = np.linalg.norm(p - c, axis=1); esce = np.maximum(v - 0.40, 0) + 0.02; i = v < 0.40
    if i.any():
        w = (p[i] - c) @ R; x, y, z = w.T; X, Y = np.abs(x) / 0.185, np.abs(y) / 0.255; stretto = 1 - 0.10 * (np.minimum(X, 1.2) ** 2 + np.minimum(Y, 1.2) ** 2) + 0.12 * np.minimum(X, 1.1) ** 2 * np.minimum(Y, 1.1) ** 2
        m = np.maximum(X, Y); g = np.maximum(np.maximum(np.abs(x) - 0.185 * stretto, np.abs(y) - 0.255 * stretto), 0); gonfio = 0.078 * np.sqrt(np.clip(1 - (X * X * 0.80) ** 1.5, 0, 1)) * np.sqrt(np.clip(1 - (Y * Y * 0.86) ** 1.5, 0, 1)); d = np.hypot(g, np.maximum(np.abs(z) - gonfio, 0)) - 0.012
        d = np.where((g <= 0) & (np.abs(z) < gonfio), np.maximum(np.abs(z) - gonfio, m * 0 - 0.03) - 0.012, d); d = togli(d, ellissoide(w, (0.010, 0.030, 0.108), (0.105, 0.135, 0.062)), 0.030)                              # l'impronta
        d = fondi(d, np.hypot(np.maximum(np.maximum(np.abs(x) - 0.185 * stretto, np.abs(y) - 0.255 * stretto), -0.02) + 0.002, z) - 0.0125, 0.004)
        for sx in (-1, 1):
            for sy in (-1, 1):
                a = V(sx * 0.180, sy * 0.248, 0); d = fondi(d, np.linalg.norm(w - a - V(sx * 0.012, sy * 0.012, 0), axis=1) - 0.024, 0.006); giu = R.T @ V(0, -1, 0.10); d = fondi(d, capsula(w, a + V(sx * 0.018, sy * 0.018, 0), a + V(sx * 0.018, sy * 0.018, 0) + giu * 0.085, 0.012, 0.026) - 0.002 * np.cos(np.arctan2(x - a[0], z) * 9), 0.004)
        esce[i] = d
    return esce


def _avambraccio(p, lato):
    s = Massa(p); base = n_avambraccio(p); s.piu(base if lato > 0 else _pietra(base, p * V(-1, 1, 1), 43), 0, 0)
    if lato > 0:
        s.piu(_cuscino(p), 0.012, 11)
    else:
        ax = POLSO_G - GOMITO_G; u = (p - GOMITO_G) @ ax / (ax @ ax); w = p - GOMITO_G - u[:, None] * ax; _muschio(s, p, liscio(-0.02, 0.08, w[:, 0] + 0.5 * w[:, 1]) * liscio(1.05, 0.7, u), 45, 0.024); _radici(s, RADICI_AVAMBRACCIO)
        R = terna(tuple(ax), (0, 0, 1))                                                                    # una corda da ormeggio, avvolta e dimenticata
        for k in range(4):
            c = GOMITO_G + ax * (0.70 + 0.052 * k); q = (p - c) @ R; s.piu(np.hypot(np.hypot(q[:, 0], q[:, 1] + 0.004 * np.sin(k * 2)) - 0.099 + 0.004 * np.sin(np.arctan2(q[:, 0], q[:, 1]) * 2 + k), q[:, 2] + 0.10 * q[:, 0] * (1 if k % 2 else -1)) - 0.0125 - 0.0018 * np.cos(np.arctan2(q[:, 0], q[:, 1]) * 26 + q[:, 2] * 260), 0.002, 13)
    _dentro(s, p, n_braccio, n_mano); return s.chiudi()


DITA = V(0.16, -0.965, 0.20), V(-0.86, -0.10, -0.50)              # verso delle dita, da che parte guarda il palmo


def _radici(s, quali):
    """Radici sottili che scendono sulla pietra: (punti, raggio)."""
    for punti, r in quali:
        c = np.mean(np.array(punti), 0); g = max(np.linalg.norm(V(*q) - c) for q in punti) + r * 2; n = len(punti); s.qui(tuple(c), g, lambda q: catena(q, *curva(punti, [r * (1 - 0.65 * i / (n - 1)) for i in range(n)]), 0.003), 0.006, 2)


def _mano(p, lato):
    from scolpisci import palmo
    s = Massa(p); base = n_mano(p); s.piu(base, 0, 0); f, n = DITA[0] / np.linalg.norm(DITA[0]), V(*DITA[1]); n = n - f * (n @ f); n /= np.linalg.norm(n); k = 0.205; c = POLSO_G + LUNGO_BRACCIO * 0.055 + f * 0.105; w = (p - c); q = np.stack([w @ np.cross(n, f) * -1.0, w @ n, w @ f], 1) / k      # (il palmo di scolpisci.py è una mano destra)
    z = q[:, 2]; q[:, 1] = q[:, 1] + 0.20 * np.maximum(z - 0.30, 0) ** 2                                       # le dita appena raccolte
    v = np.linalg.norm(w - f * 0.09, axis=1); i = v < 0.32; d = np.maximum(v - 0.32, 0) + 0.02
    if i.any():
        d[i] = PALMO(q[i])
    d = np.maximum(d, (-0.52 - z) * k); s.piu(d if lato > 0 else _pietra(d, p * V(-1, 1, 1), 53, 0.45), 0.022, 0, pesa=2.0)
    if lato < 0:
        _muschio(s, p, liscio(0.02, 0.09, -(w @ n)) * liscio(0.10, -0.05, w @ f), 55, 0.018)
    _dentro(s, p, n_avambraccio); return s.chiudi()


def _palmo():
    from scolpisci import palmo
    f = palmo()[0]; return lambda q: f(np.where(np.arange(3) == 2, np.maximum(q, -0.55), q))[0]


PALMO = _palmo()


def _pieghe_gamba(p, a, b, n, seme, quanto=0.016):
    ax = b - a; u = (p - a) @ ax / (ax @ ax); w = p - a - u[:, None] * ax; an = np.arctan2(w[:, 0], w[:, 2]); return quanto * np.cos(an * n + 2.4 * u + 1.3 * np.sin(an * 2 + seme)) + 0.4 * quanto * np.cos(an * (n * 2 + 1) + seme + 3 * u), u, an


def _coscia(p, lato):
    s = Massa(p); base = n_coscia(p); f, u, an = _pieghe_gamba(p, ANCA_G, GINOCCHIO_G, 7, 1.0 if lato > 0 else 2.0); d = base - 0.022 - f * liscio(-0.1, 0.4, u); s.piu(d if lato > 0 else _pietra(d, p * V(-1, 1, 1), 83, 0.8), 0, 11)
    if lato < 0:
        _muschio(s, p, liscio(-0.03, 0.10, p[:, 0] - np.interp(p[:, 1], [0.85, 1.44], [0.333, 0.2375]) + 0.06 * (rumore(p, 6.0, 84) - 0.5)), 85); _metti_felci(s, FELCI_COSCIA); _radici(s, RADICI_COSCIA)
    _dentro(s, p, n_bacino, n_stinco); return s.chiudi()


def _stinco(p, lato):
    """I calzoni larghi, che si aprono a campana sopra la caviglia."""
    s = Massa(p); base = n_stinco(p); f, u, an = _pieghe_gamba(p, GINOCCHIO_G, CAVIGLIA_G, 8, 1.0 if lato > 0 else 2.0, 0.020); s.piu(base, 0, 0); largo = np.interp(u, [-0.1, 0.0, 0.2, 0.45, 0.80], [0.020, 0.026, 0.034, 0.075, 0.125]); fuori = base - largo - f * liscio(0.0, 0.5, u)
    orlo = 0.775 + 0.018 * np.cos(an * 8 + 1); l = np.linalg.norm(CAVIGLIA_G - GINOCCHIO_G); panno = fondi_max(np.maximum(fuori, -(fuori + 0.034) * liscio(0.50, 0.60, u) - 9.0 * (u < 0.50)), (u - orlo) * l, 0.012); s.piu(panno if lato > 0 else _pietra(panno, p * V(-1, 1, 1), 93, 0.8), 0, 11)
    s.piu(fondi_max(np.abs(fuori + 0.012) - 0.018, np.abs(u - orlo + 0.030) * l - 0.020, 0.008), 0.003, 11)
    if lato < 0:
        _muschio(s, p, liscio(-0.04, 0.12, p[:, 0] - 0.36 + 0.06 * (rumore(p, 6.0, 94) - 0.5)), 95); _metti_felci(s, FELCI_STINCO); _radici(s, RADICI_STINCO)
    _dentro(s, p, n_coscia, n_piede); return s.chiudi()


def _piede(p, lato):
    """Il piede nudo, grande, con le dita; attorno a quello dell'isola la riva: sassi, muschio, giunchi."""
    s = Massa(p); d = n_piede(p)
    for i, (x, z, r, l) in enumerate(((0.335, 0.245, 0.042, 0.075), (0.383, 0.262, 0.033, 0.062), (0.422, 0.250, 0.030, 0.056), (0.457, 0.232, 0.027, 0.050), (0.488, 0.205, 0.025, 0.044))):
        a = V(x, 0.062, z - 0.05); b = V(x + 0.010 * (i - 1), 0.036, z + l * 0.55); d = fondi(d, capsula(p, a, b, r, r * 0.94), 0.014); d = togli(d, ellissoide(p, tuple(b + V(0, r * 0.72, r * 0.45)), (r * 0.62, r * 0.16, r * 0.55)), 0.004)
    d = fondi(d, ellissoide(p, (0.455, 0.105, -0.010), (0.032, 0.036, 0.036)), 0.020); d = fondi(d, ellissoide(p, (0.332, 0.112, 0.000), (0.030, 0.036, 0.036)), 0.020); d = np.maximum(d, -p[:, 1]); s.piu(d if lato > 0 else _pietra(d, p * V(-1, 1, 1), 103, 0.7), 0, 0, pesa=1.6)
    if lato < 0:
        _muschio(s, p, liscio(0.40, 0.50, p[:, 0] + 0.8 * np.maximum(p[:, 1] - 0.05, 0) + 0.05 * (rumore(p, 7.0, 104) - 0.5)) * liscio(0.0, 0.05, p[:, 1]), 105, 0.026); _radici(s, RADICI_PIEDE)
    s.d = np.maximum(s.d, -p[:, 1]); _dentro(s, p, n_stinco); return s.chiudi()


# ------------------------------------------------------------------ dove stanno le cose piccole (quelle del lato destro si scrivono come se fosse il sinistro, salvo che sul busto, sulla testa e sul bacino)
_veste_b = lambda q: n_busto(q) - 0.034
CONCHIGLIE_BUSTO = _semina(_veste_b, (0.115, 1.900, 0.240), 0.085, 9, 0.040, 1) + _semina(_veste_b, (0.225, 2.030, -0.260), 0.080, 8, 0.040, 2) + _semina(_veste_b, (0.330, 2.120, 0.120), 0.040, 4, 0.030, 3)
CONCHIGLIE_BACINO = _semina(lambda q: n_bacino(q) - 0.022, (0.300, 1.560, 0.130), 0.070, 7, 0.038, 4) + _semina(lambda q: n_bacino(q) - 0.022, (0.200, 1.560, -0.240), 0.060, 5, 0.036, 5)
CONCHIGLIE_AVAMBRACCIO = _semina(n_avambraccio, (0.800, 1.740, 0.110), 0.045, 4, 0.030, 6) + _semina(n_avambraccio, (0.880, 1.380, 0.070), 0.050, 4, 0.028, 7)
CONCHIGLIE_COSCIA = _semina(lambda q: n_coscia(q) - 0.022, (0.300, 1.160, 0.180), 0.075, 9, 0.042, 8) + _semina(lambda q: n_coscia(q) - 0.022, (0.440, 1.000, -0.060), 0.060, 6, 0.036, 9)
CONCHIGLIE_STINCO = _semina(lambda q: n_stinco(q) - 0.060, (0.330, 0.500, 0.200), 0.085, 9, 0.044, 10) + _semina(lambda q: n_stinco(q) - 0.060, (0.480, 0.420, -0.080), 0.070, 7, 0.040, 11)
CONCHIGLIE_PIEDE = _semina(n_piede, (0.480, 0.070, 0.050), 0.060, 6, 0.036, 12) + _semina(n_piede, (0.350, 0.100, 0.120), 0.030, 3, 0.026, 13, 'cv')
FELCI_BUSTO = _felci(n_busto, (-0.330, 2.360, 0.080), (-0.45, 0.70, 0.55), 6, 0.20, 1) + _felci(n_busto, (-0.300, 2.100, -0.250), (-0.45, 0.35, -0.82), 6, 0.20, 2) + _felci(n_busto, (-0.120, 2.420, -0.230), (-0.1, 0.75, -0.65), 5, 0.17, 3)
FELCI_TESTA = _felci(lambda q: _capelli(_nel_capo(q)) * GRANDE, (-0.110, 2.740, 0.030), (-0.70, 0.60, 0.25), 6, 0.150, 4) + _felci(lambda q: _capelli(_nel_capo(q)) * GRANDE, (-0.110, 2.640, -0.100), (-0.80, 0.10, -0.50), 5, 0.150, 5)
FELCI_BACINO = _felci(n_bacino, (-0.260, 1.600, -0.220), (-0.55, 0.40, -0.72), 6, 0.20, 6) + _felci(n_bacino, (-0.180, 1.600, 0.215), (-0.25, 0.45, 0.85), 5, 0.15, 7)
FELCI_BRACCIO = _felci(n_braccio, (0.680, 2.150, 0.060), (0.75, 0.20, 0.55), 5, 0.17, 8) + _felci(n_braccio, (0.660, 2.050, -0.160), (0.45, 0.10, -0.85), 5, 0.17, 9)
FELCI_COSCIA = _felci(lambda q: n_coscia(q) - 0.02, (0.460, 1.280, 0.040), (0.85, 0.30, 0.25), 6, 0.19, 10) + _felci(lambda q: n_coscia(q) - 0.02, (0.420, 1.050, -0.160), (0.55, 0.15, -0.80), 5, 0.17, 11)
FELCI_STINCO = _felci(lambda q: n_stinco(q) - 0.05, (0.500, 0.620, 0.090), (0.75, 0.35, 0.50), 6, 0.18, 12) + _felci(lambda q: n_stinco(q) - 0.05, (0.420, 0.560, -0.180), (0.30, 0.25, -0.90), 5, 0.17, 13)
_giu = lambda f, punti: tuple(tuple(_sulla(f, c)[0]) for c in punti)
RADICI_BRACCIO = ((_giu(n_braccio, ((0.55, 2.42, -0.06), (0.62, 2.30, 0.10), (0.64, 2.14, 0.13), (0.68, 1.98, 0.09))), 0.020), (_giu(n_braccio, ((0.54, 2.42, -0.08), (0.65, 2.28, -0.12), (0.70, 2.10, -0.10), (0.75, 1.95, -0.08))), 0.018), (_giu(n_braccio, ((0.62, 2.30, 0.10), (0.56, 2.16, 0.16), (0.58, 2.02, 0.14))), 0.013))
RADICI_AVAMBRACCIO = ((_giu(n_avambraccio, ((0.80, 1.80, 0.06), (0.89, 1.66, 0.09), (0.92, 1.52, 0.10), (0.96, 1.40, 0.14))), 0.014),)
RADICI_COSCIA = ((_giu(lambda q: n_coscia(q) - 0.02, ((0.42, 1.36, 0.02), (0.46, 1.20, 0.11), (0.44, 1.04, 0.14), (0.45, 0.90, 0.10))), 0.018), (_giu(lambda q: n_coscia(q) - 0.02, ((0.42, 1.34, -0.06), (0.47, 1.16, -0.08), (0.46, 0.98, -0.04))), 0.015))
RADICI_STINCO = ((_giu(lambda q: n_stinco(q) - 0.05, ((0.47, 0.82, 0.08), (0.50, 0.66, 0.12), (0.47, 0.50, 0.17), (0.50, 0.36, 0.14))), 0.016),)
RADICI_PIEDE = ((_giu(n_piede, ((0.48, 0.17, -0.02), (0.49, 0.10, 0.08), (0.50, 0.05, 0.18), (0.52, 0.02, 0.26))), 0.014), (_giu(n_piede, ((0.46, 0.16, -0.06), (0.48, 0.08, -0.10), (0.48, 0.02, -0.18))), 0.012))


# ------------------------------------------------------------------ la barca, sciolta: appesa per la prua (l'origine), pende lungo la gamba
def _barca(m):
    """Una barchetta da pescatore: y in su lungo la chiglia (la prua in alto, nell'origine), z verso l'interno dello scafo."""
    q = m * V(1, -1, 1) - V(0, 0.030, 0); x, y, z = q.T; L = 0.74; t = np.clip(y / L, 0, 1); s = Massa(m); mezza = 0.105 * np.sin(np.pi * np.clip(0.04 + 0.90 * t, 0, 1)) ** 0.62; fondo = 0.072 * np.sin(np.pi * np.clip(0.03 + 0.93 * t, 0, 1)) ** 0.42; zz = z + 0.028 - 0.105 * (2 * t - 1) ** 4       # la chiglia si alza a prua e a poppa
    guscio = np.maximum(np.sqrt((x / np.maximum(mezza, 0.012)) ** 2 + (np.minimum(zz, 0) / np.maximum(fondo, 0.012)) ** 2) - 1, -1) * np.minimum(np.maximum(mezza, 0.012), np.maximum(fondo, 0.012)); orlo = zz - 0.012; fuori = np.maximum(np.maximum(guscio, orlo), np.maximum(-y, y - L)); dentro = np.maximum(guscio + 0.013, -np.maximum(0.018 - y, y - L + 0.018))
    s.piu(np.maximum(fuori, -np.maximum(guscio + 0.0135, np.maximum(0.03 - y, y - L + 0.03))) - 0.0008 * np.cos(np.arctan2(x, zz) * 24), 0, 2); s.piu(np.maximum(np.maximum(np.abs(guscio + 0.004) - 0.010, np.abs(zz - 0.010) - 0.009), np.maximum(-y, y - L)), 0.002, 12)                      # lo scafo, il bordo laccato
    for yy in (0.20, 0.42, 0.60):
        s.piu(np.maximum(np.maximum(np.abs(y - yy) - 0.024, np.abs(zz - 0.002) - 0.0065), guscio), 0, 2)                                                                                        # i banchi
    s.piu(capsula(m, V(-0.045, -0.10, 0.028), V(0.060, -0.70, 0.030), 0.0085, 0.0085), 0, 2); s.piu(np.maximum(ellissoide(m, (0.067, -0.745, 0.030), (0.030, 0.070, 0.008)), -9), 0.004, 2)                                   # il remo
    s.piu(anello(m, (0, -0.010, 0.0), 0, 0.020, 0.0070), 0.002, 13); s.piu(capsula(m, V(0, 0.130, 0), V(0, 0.0, 0), 0.0085, 0.0085), 0.002, 13); s.piu(capsula(m, V(0, 0.0, 0), V(0, -0.050, 0.010), 0.0075, 0.0085), 0.002, 13); return s.chiudi()             # la gomena, fino alla bitta


def blocco_spalla_s(p): return _spalla(p, 1)
def blocco_spalla_d(p): return _spalla(p * V(-1, 1, 1), -1)
def blocco_braccio_s(p): return _braccio(p, 1)
def blocco_braccio_d(p): return _braccio(p * V(-1, 1, 1), -1)
def blocco_avambraccio_s(p): return _avambraccio(p, 1)
def blocco_avambraccio_d(p): return _avambraccio(p * V(-1, 1, 1), -1)
def blocco_mano_s(p): return _mano(p, 1)
def blocco_mano_d(p): return _mano(p * V(-1, 1, 1), -1)
def blocco_coscia_s(p): return _coscia(p, 1)
def blocco_coscia_d(p): return _coscia(p * V(-1, 1, 1), -1)
def blocco_stinco_s(p): return _stinco(p, 1)
def blocco_stinco_d(p): return _stinco(p * V(-1, 1, 1), -1)
def blocco_piede_s(p): return _piede(p, 1)
def blocco_piede_d(p): return _piede(p * V(-1, 1, 1), -1)


# nome: (osso, formula, le ossa delle figure che si staccano, angoli della griglia, passo, triangoli)
PEZZI = {
    'busto': ('Spine', _busto, ('fuso_pino', 'fuso_cappella'), (-1.00, 1.56, -0.60), (0.56, 3.20, 0.46), 0.0056, 12200),
    'ventre': ('Spine01', _ventre, None, (-0.46, 1.44, -0.40), (0.46, 2.12, 0.42), 0.0064, 2000),
    'bacino': ('Hips', _bacino, ('fuso_molo',), (-0.92, 1.02, -0.56), (0.50, 1.84, 0.62), 0.0062, 4700),
    'testa': ('Head', _testa, None, (-0.42, 2.05, -0.36), (0.36, 3.02, 0.42), 0.0044, 8600),
    'barca': (None, _barca, None, (-0.16, -0.86, -0.14), (0.16, 0.16, 0.16), 0.0052, 1600),
}
for _k, _o, _f, _mn, _mx, _ps, _t in (('spalla', 'Shoulder', 'blocco_spalla_', (0.0, 2.10, -0.30), (0.64, 2.52, 0.22), 0.0080, 520), ('braccio', 'Arm', 'blocco_braccio_', (0.20, 1.62, -0.40), (0.98, 2.56, 0.38), 0.0062, 2700),
                                       ('avambraccio', 'ForeArm', 'blocco_avambraccio_', (0.56, 1.14, -0.24), (1.30, 1.98, 0.46), 0.0060, 2500), ('mano', 'Hand', 'blocco_mano_', (0.76, 0.76, -0.06), (1.22, 1.40, 0.46), 0.0048, 2100),
                                       ('coscia', 'UpLeg', 'blocco_coscia_', (-0.02, 0.68, -0.40), (0.72, 1.66, 0.40), 0.0062, 2600), ('stinco', 'Leg', 'blocco_stinco_', (0.04, 0.04, -0.42), (0.78, 1.02, 0.46), 0.0062, 2600),
                                       ('piede', 'Foot', 'blocco_piede_', (0.18, -0.03, -0.32), (0.66, 0.36, 0.44), 0.0054, 1400)):
    for _c, _l, _p in (('s', 1, 'Left'), ('d', -1, 'Right')):
        PEZZI[_k + '_' + _c] = (_p + _o, globals()[_f + _c], None) + ((_mn, _mx) if _l > 0 else ((-_mx[0], _mn[1], _mn[2]), (-_mn[0], _mx[1], _mx[2]))) + (_ps, _t)
_m = lambda R, c: np.block([[R, V(*c)[:, None]], [np.zeros((1, 3)), np.ones((1, 1))]])
def cose():
    """Le conchiglie d'acqua dolce attaccate alla metà che stava sotto."""
    f = Fascio()
    for osso, quali in (('Spine', CONCHIGLIE_BUSTO), ('Hips', CONCHIGLIE_BACINO), ('LeftForeArm', CONCHIGLIE_AVAMBRACCIO), ('LeftUpLeg', CONCHIGLIE_COSCIA), ('LeftLeg', CONCHIGLIE_STINCO), ('LeftFoot', CONCHIGLIE_PIEDE)):
        for i, (c, fuori, su, r, che) in enumerate(quali):
            if che == 'v':
                conchiglia(f, c, fuori, su, r, osso, 9, i % 3, coste=8 if r > 0.030 else 5, righe=(0.0, 0.20, 0.58, 1.0) if r > 0.030 else (0.0, 0.34, 1.0))
            else:
                chiocciola(f, c, fuori, su, r * 1.15, osso, 9, 3 + i % 2, anelli=13, lati=4)
    return f


MONTATI = {'barca': [_m(giro(1, -24), ORMEGGIO + V(0, -0.12, 0))]}
OSSA = {'fuso_pino': ('Spine', PINO[1]), 'fuso_cappella': ('Spine', tuple(CAPPELLA + V(0, 0.12, 0))), 'fuso_molo': ('Hips', tuple(MOLO[0] + MOLO[1] @ V(0, 0, 0.18)))}
