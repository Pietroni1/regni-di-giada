#!/usr/bin/env python3
"""I tre vecchi del Fuoco delle Tre Pietre (Blocco 36): da dietro sono tre massi, da davanti tre vecchi con la coperta sulle spalle che si scaldano. Uno dorme, uno racconta, una ride piano.

    python3 tools/effetti/luogo_vecchi.py --solo vecchi_dorme --tieni CARTELLA --foto CARTELLA [--rifai]        # poi --dentro, e tools/banco/importa.sh   (GROSSO=2: passo doppio, per le prove)

Guardano verso +z, dove sta il fuoco; i piedi a y = 0. Nei colori dei vertici: G = 0 dove la pietra è un'altra (i denti, il tè), A = 0 sui sassi al piede. `vecchi_palpebra` e `vecchi_occhio` sono l'occhio di
quello che dorme: ogni tanto lo apre (godot/script/luogo_fuoco.gd). Il centro
dell'occhio è annotato fra le `fiamme` di `vecchi_dorme`, la cima della testa di chi racconta (dove sta il cappello di paglia) fra i `posatoi` di `vecchi_racconta`.
"""
import os, sys
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from oggetti import *  # noqa: F401,F403,E402
from oggetti import _sassi_ai_piedi, _verso, principale  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "luogo_vecchi.glb"); DATI = os.path.join(QUI, "..", "..", "godot", "dati", "luogo_vecchi.json")
GROSSO = float(os.environ.get("GROSSO", "1"))


# ------------------------------------------------------------------ la testa: misure in teste (alta circa 1), l'origine in mezzo al cranio
def _solco(p, punti, raggi, k=0.012):
    return catena(p, *curva(punti, raggi), k)


def _testa(w, chi):
    """Un testone di vecchio. Rende la distanza (in teste)."""
    q = specchia(w); x, y, z = w.T; ax = np.abs(x)
    d = ellissoide(w, (0, 0.07, -0.05), (0.40, 0.45, 0.42)); d = fondi(d, ellissoide(w, (0, -0.24, 0.06), (0.30, 0.27, 0.28)), 0.13)                                       # il cranio, la mascella
    d = fondi(d, ellissoide(q, (0.225, -0.10, 0.225), (0.115, 0.105, 0.120)), 0.07)                                                                                          # gli zigomi
    d = togli(d, ellissoide(q, (0.165, 0.040, 0.405), (0.120, 0.075, 0.105)), 0.045)                                                                                         # le orbite
    su = {"dorme": 0.0, "racconta": 0.055, "nonna": 0.020}[chi]; folte = {"dorme": 1.15, "racconta": 1.25, "nonna": 0.62}[chi]
    ciglia = catena(q, *curva([(0.035, 0.115, 0.375), (0.130, 0.165 + su, 0.395), (0.245, 0.130 + su * 0.8, 0.330), (0.330, 0.035 + su * 0.4, 0.225)], [0.046 * folte, 0.060 * folte, 0.052 * folte, 0.022 * folte]), 0.02)
    d = fondi(d, ciglia - 0.010 * folte * np.cos(ax * 74 + y * 46), 0.030)                                                                                                    # le sopracciglia, a ciocche
    naso = catena(w, *curva([(0, 0.105, 0.365), (0, 0.000, 0.455), (0, -0.085, 0.545), (0, -0.135, 0.545)], [0.046, 0.054, 0.086, 0.070]), 0.02) if chi != "nonna" else \
        catena(w, *curva([(0, 0.085, 0.360), (0, 0.000, 0.425), (0, -0.075, 0.490)], [0.036, 0.044, 0.068]), 0.02)
    d = fondi(d, naso, 0.030); d = fondi(d, ellissoide(q, (0.078, -0.118, 0.440) if chi != "nonna" else (0.062, -0.090, 0.415), (0.050, 0.042, 0.060)), 0.022)
    d = togli(d, ellissoide(q, (0.036, -0.170, 0.480), (0.020, 0.030, 0.034)), 0.012) if chi != "nonna" else d                                                               # le narici
    # le orecchie, coi lobi lunghi
    if chi != "nonna":
        d = fondi(d, ellissoide(q, (0.405, 0.005, -0.055), (0.042, 0.135, 0.090), giro(0, -10)), 0.02); d = fondi(d, ellissoide(q, (0.395, -0.150, -0.030), (0.036, 0.070, 0.042)), 0.02)
        d = togli(d, ellissoide(q, (0.448, 0.020, -0.035), (0.026, 0.085, 0.048), giro(0, -10)), 0.014)
    # gli occhi
    occhi = ellissoide(q, (0.165, 0.030, 0.300), (0.092, 0.070, 0.082))
    if chi == "racconta":                                                      # aperti, con la pupilla scavata
        d = fondi(d, np.linalg.norm(q - V(0.165, 0.040, 0.318), axis=1) - 0.066, 0.006)
        d = fondi(d, _solco(q, [(0.078, 0.032, 0.352), (0.120, 0.090, 0.382), (0.185, 0.100, 0.372), (0.250, 0.050, 0.300)], [0.017, 0.022, 0.021, 0.013]), 0.010)
        d = fondi(d, _solco(q, [(0.080, 0.020, 0.352), (0.130, -0.022, 0.372), (0.195, -0.020, 0.352), (0.248, 0.025, 0.300)], [0.015, 0.020, 0.018, 0.012]), 0.010)
        d = togli(d, np.linalg.norm(q - V(0.158, 0.036, 0.392), axis=1) - 0.022, 0.006)
    else:                                                                      # chiusi: la palpebra tonda e la riga delle ciglia, all'ingiù chi dorme, all'insù chi ride
        s = -1 if chi == "dorme" else 1; d = fondi(d, occhi, 0.012)
        d = togli(d, _solco(q, [(0.085, 0.020 - 0.012 * s, 0.372), (0.130, 0.018 + 0.026 * s, 0.396), (0.195, 0.018 + 0.026 * s, 0.386), (0.250, 0.018 - 0.016 * s, 0.330)], [0.010, 0.015, 0.015, 0.009]), 0.008)
        for k in range(3):                                                     # le zampe di gallina
            d = togli(d, _solco(q, [(0.268, 0.020 - 0.004 * k, 0.300), (0.318, 0.045 - 0.045 * k, 0.232), (0.358, 0.070 - 0.075 * k, 0.140)], [0.008, 0.012, 0.004]), 0.010)
    # le borse sotto gli occhi, le rughe della fronte, quella dal naso alla bocca
    d = togli(d, _solco(q, [(0.085, -0.045, 0.372), (0.160, -0.075, 0.375), (0.240, -0.050, 0.320)], [0.006, 0.013, 0.005]), 0.012)
    for k in range(3):
        alto = 0.262 + 0.072 * k + su * 0.7; d = togli(d, np.hypot(np.hypot(y - alto - 0.020 * np.cos(ax * 11 + k) + 0.36 * ax * ax, np.maximum(ax - 0.205 + 0.03 * k, 0)), np.maximum(0.16 - z, 0)) - 0.0085, 0.020)
    d = togli(d, _solco(q, [(0.100, -0.105, 0.420), (0.165, -0.175, 0.365), (0.195, -0.265, 0.290)], [0.012, 0.019, 0.006]), 0.022)
    # la bocca
    if chi == "racconta":
        d = togli(d, ellissoide(w, (0, -0.300, 0.330), (0.105, 0.070, 0.130)), 0.020); d = fondi(d, _solco(w, [(-0.120, -0.292, 0.268), (0, -0.392, 0.330), (0.120, -0.292, 0.268)], [0.022, 0.034, 0.022]), 0.014)
    elif chi == "nonna":
        d = togli(d, _solco(w, [(-0.190, -0.195, 0.268), (-0.100, -0.250, 0.336), (0, -0.268, 0.358), (0.100, -0.250, 0.336), (0.190, -0.195, 0.268)], [0.008, 0.020, 0.024, 0.020, 0.008]), 0.012)
        d = fondi(d, _solco(w, [(-0.085, -0.300, 0.325), (0, -0.318, 0.346), (0.085, -0.300, 0.325)], [0.016, 0.026, 0.016]), 0.016); d = fondi(d, ellissoide(w, (0, -0.415, 0.285), (0.105, 0.070, 0.075)), 0.045)
        for k in range(-2, 3):                                                 # le rughette attorno alle labbra
            d = togli(d, _solco(w, [(0.048 * k, -0.200, 0.368 - 0.012 * k * k), (0.052 * k, -0.160, 0.372 - 0.012 * k * k)], [0.006, 0.003]), 0.008) if k else d
    return d


def _pelo(w, punti, raggi, ciocche, k=0.03, onda=0.011, schiaccia=None):
    """Una massa di barba o di baffi: un tubo che scende, col pelo a solchi lunghi che ondeggiano."""
    pu, ra = curva(punti, raggi); d = catena(w, pu, ra, k, schiaccia); return d - onda * np.cos(ciocche * w[:, 0] + 2.2 * np.sin(w[:, 1] * 7.0) + 3.0 * w[:, 1]) - onda * 0.5 * np.cos(ciocche * 2.3 * w[:, 0] + 4.0 * np.sin(w[:, 1] * 5.0))


def _mano(p, polso, gira, misura, apre=(0.0, 0.0, 0.0, 0.0), lato=1.0, indice=False):
    """Una mano destra grossa e nodosa: le dita in su (+y), il palmo verso +z, il pollice a -x. `apre`: quanto è piegato ogni dito. `lato` -1: la sinistra."""
    w = (p - V(*polso)) @ gira / misura; w = w * V(lato, 1, 1); x, y, z = w.T
    d = scatola(w, (0, 0.42, 0), (0.30, 0.34, 0.115), 0.105); d = fondi(d, ellissoide(w, (-0.20, 0.26, 0.05), (0.16, 0.24, 0.13)), 0.06); d = fondi(d, capsula(w, V(0, -0.35, -0.02), V(0, 0.12, 0), 0.20, 0.21), 0.10)
    for k in range(4):
        x0 = -0.215 + 0.143 * k; lungo = (0.50, 0.58, 0.53, 0.40)[k]; piega = 1.45 if indice and k > 0 else apre[k]; a, b = np.sin(piega), np.cos(piega); v = 0.05 * (k - 1.3)
        n1 = V(x0 + v * 0.5, 0.74, 0.0); n2 = n1 + lungo * 0.46 * V(v * 0.8, b, a); n3 = n2 + lungo * 0.32 * V(v * 0.6, np.cos(piega * 1.9), np.sin(piega * 1.9)); n4 = n3 + lungo * 0.25 * V(0, np.cos(piega * 2.6), np.sin(piega * 2.6))
        dito = np.minimum(np.minimum(capsula(w, n1, n2, 0.079, 0.073), capsula(w, n2, n3, 0.075, 0.066)), capsula(w, n3, n4, 0.067, 0.054)); dito = np.minimum(dito, np.minimum(np.linalg.norm(w - n2, axis=1) - 0.084, np.linalg.norm(w - n3, axis=1) - 0.074)); d = fondi(d, dito, 0.022)
    t = [V(-0.27, 0.22, 0.05), V(-0.44, 0.44, 0.10), V(-0.50, 0.66, 0.15)] if not indice else [V(-0.27, 0.22, 0.07), V(-0.24, 0.48, 0.22), V(-0.06, 0.58, 0.27)]
    d = fondi(d, np.minimum(capsula(w, t[0], t[1], 0.105, 0.086), capsula(w, t[1], t[2], 0.088, 0.066)), 0.035); d = togli(d, catena(w, *curva([(-0.10, 0.20, 0.125), (-0.09, 0.42, 0.128), (-0.22, 0.60, 0.120)], [0.012, 0.018, 0.010])), 0.02) if not indice else d
    return d * misura


def _massa(p, alto, largo, china, seme, colpi=12):
    """La coperta: davanti stoffa a pieghe, dietro sempre più roccia spaccata. Rende (distanza, quanto si è davanti)."""
    x, y, z = p.T; t = np.clip(y / alto, 0, 1); cz = china * liscio(0.25, 1.0, t); w = p - np.stack([0 * y, 0 * y, cz], 1); a = np.arctan2(w[:, 0], w[:, 2]); dav = liscio(-0.35, 0.45, np.cos(a))
    rx = largo * (1.0 - 0.06 * t - 0.36 * t ** 2.4); rz = rx * 0.90; m = rumore(p, 1.2, seme); pieghe = np.cos(a * 8 + 1.1 * np.sin(y * 1.9 + seme) + 2.6 * m) * 0.6 + np.cos(a * 15 + 2.0 + 0.9 * np.sin(y * 1.6) + 3.0 * m) * 0.4
    d = ovale(w, (0, 0), rx, rz) - (0.018 + 0.052 * (1 - t)) * pieghe * dav; d = -fondi(-d, -(y - alto), 0.42)
    caso = np.random.default_rng(seme); q = p - V(0, alto * 0.48, china * 0.45); mm = V(largo, alto * 0.60, largo * 0.90)
    for _ in range(colpi):                                                     # i colpi che l'hanno spaccata: solo dietro e ai fianchi
        n = _verso(caso.normal(size=3) * V(1.0, 0.45, 0.8) + V(0, 0.08, -0.75)); d = -fondi(-d, -(q @ n - np.linalg.norm(mm * n) * caso.uniform(0.74, 0.92)), 0.020)
    f = y * 2.3 + 2.7 * rumore(p * V(1, 0.5, 1), 0.9, seme + 3) + 0.35 * w[:, 0]; f = f - np.floor(f)                     # gli strati della roccia: gradini storti, ognuno con la sua sporgenza
    gradino = f * 0.034 - 0.034 * liscio(0.84, 1.0, f); return d + (1 - dav) * (gradino + 0.050 * (rumore(p, 1.9, seme + 6) - 0.5)), dav


def _orlo(p, punti, raggi, k=0.03):
    """Il bordo rivoltato della coperta."""
    return catena(p, *curva(punti, raggi), k, (1, 1, 1))


def _finisci(d, p, seme, sassi, altro=None):
    d = consuma(d, p, 0.022, 2.6, seme, 0.0) + 0.007 * (rumore(p, 13.0, seme + 1) - 0.5); s = _sassi_ai_piedi(np.full(len(p), 9.0), p, sassi); f = np.minimum(d, s); g = np.zeros(len(p)) if altro is None else altro
    return np.maximum(f, -p[:, 1] - 0.38), {"gemma": g, "rupe": np.where(s < d, 1.0, 0.0), "resta": np.ones(len(p))}


def _scolpita(f, mn, mx, triangoli):
    return scolpisci_fine(f, mn, mx, 0.0150 * GROSSO, triangoli, luce=(0.030, 0.10, 0.28), largo=0.05, intera=300, peso_colori=0.55)


# ------------------------------------------------------------------ chi dorme
TESTA_DORME = (V(-0.06, 1.90, 0.60), giro(2, -10) @ giro(0, 32), 0.84)           # dov'è il mezzo del cranio, com'è girata, quanto è grande una testa
OCCHIO = V(-0.165, 0.030, 0.300)                                               # quello che apre (in teste)


def _nel(p, testa):
    c, g, m = testa; return (p - c) @ g / m


def dorme():
    """Quello che dorme: il mento sul petto, la barba che gli fa da coperta, le mani infilate nelle maniche."""
    c, g, m = TESTA_DORME
    def f(p):
        q = specchia(p); d, dav = _massa(p, 1.98, 0.86, 0.34, 21)
        d = fondi(d, ellissoide(q, (0.36, 0.60, 0.52), (0.28, 0.30, 0.36)), 0.16); d = fondi(d, ellissoide(q, (0.25, 0.06, 0.90), (0.135, 0.105, 0.20)), 0.05)                       # le ginocchia, la punta dei piedi
        d = fondi(d, _orlo(q, [(0.30, 1.92, 0.18), (0.40, 1.62, 0.58), (0.30, 1.25, 0.82), (0.16, 0.70, 0.86), (0.13, 0.10, 0.86)], [0.075, 0.090, 0.080, 0.060, 0.050]), 0.05)
        manica = catena(p, *curva([(0.52, 1.34, 0.44), (0.40, 1.06, 0.78), (0.00, 0.98, 0.95), (-0.40, 1.06, 0.78), (-0.52, 1.34, 0.44)], [0.19, 0.20, 0.17, 0.20, 0.19]), 0.05)
        d = fondi(d, manica - 0.016 * np.cos(p[:, 0] * 26 + 2.5 * np.sin(p[:, 1] * 9)), 0.045); d = togli(d, np.hypot(p[:, 0] - 0.03, np.maximum(np.abs(p[:, 1] - 0.99) - 0.12, 0)) - 0.014, 0.02)
        w = _nel(p, TESTA_DORME); t = _testa(w, "dorme")
        v = np.linalg.norm(w - V(*OCCHIO), axis=1); t = togli(t, v - 0.098, 0.012)                                                                                             # il posto dell'occhio che si apre
        t = fondi(t, _pelo(w, [(0, -0.30, 0.22), (0.02, -0.55, 0.26), (-0.02, -0.86, 0.12), (0.05, -1.14, -0.10)], [0.235, 0.250, 0.190, 0.060], 44), 0.05)
        t = fondi(t, _pelo(specchia(w), [(0.020, -0.215, 0.445), (0.130, -0.250, 0.420), (0.235, -0.400, 0.330), (0.250, -0.560, 0.270)], [0.045, 0.068, 0.058, 0.014], 52, onda=0.007), 0.018)
        d = fondi(d, t * m, 0.035)
        return _finisci(d, p, 211, [((0.80, 0.02, 0.42), (0.26, 0.17, 0.22), 212), ((-0.86, 0.0, 0.30), (0.20, 0.13, 0.18), 213), ((-0.62, 0.0, 0.78), (0.15, 0.10, 0.13), 214), ((0.30, 0.02, -0.92), (0.30, 0.20, 0.20), 215)])
    FIAMME["vecchi_dorme"] = [[round(float(k), 4) for k in OCCHIO * m @ g.T + c]]
    return _scolpita(f, (-1.15, -0.45, -1.15), (1.15, 2.70, 1.40), 13000)


def palpebra():
    """La palpebra di chi dorme: una calotta di pietra attorno all'occhio, che per aprirsi gira all'indietro sotto il sopracciglio. L'origine è il centro dell'occhio."""
    m = TESTA_DORME[2]
    def f(p):
        w = p / m; r = np.linalg.norm(w * V(1, 1, 1), axis=1); d = np.maximum(np.abs(r - 0.086) - 0.0085, -w[:, 2] - 0.012); d = togli(d, np.hypot(w[:, 1] + 0.036 + 2.2 * w[:, 0] ** 2, np.minimum(w[:, 2], 0)) - 0.0085, 0.006)
        return (d + 0.002 * (rumore(p, 40.0, 8) - 0.5)) * m, {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.08, -0.08, -0.03), (0.08, 0.08, 0.08), 0.0030 * GROSSO, 500, luce=(0.006, 0.02, 0.05), largo=0.01, intera=60)


def occhio():
    """L'occhio sotto la palpebra: una pietra di fiume lucida con l'iride incisa. Guarda verso +z."""
    m = TESTA_DORME[2]
    def f(p):
        w = p / m; r = np.linalg.norm(w, axis=1); u = np.hypot(w[:, 0], w[:, 1]); d = r - 0.074; dav = w[:, 2] > 0; d = np.where(dav, togli(d, np.abs(u - 0.040) - 0.0035, 0.004), d); d = np.where(dav, togli(d, u - 0.015, 0.006), d)
        return d * m, {"gemma": np.where(dav & (u < 0.040) & (u > 0.017), 1.0, 0.0), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.06, -0.06, -0.06), (0.06, 0.06, 0.06), 0.0026 * GROSSO, 420, luce=(0.006, 0.02, 0.05), largo=0.01, intera=60, peso_colori=1.0)


# ------------------------------------------------------------------ chi racconta
TESTA_RACCONTA = (V(0.03, 2.60, 0.53), giro(1, -14) @ giro(0, 6), 0.86)


def racconta():
    """Quello che racconta: un dito alzato, la bocca aperta a metà della frase, i baffi lunghi. L'altra mano la tiene al fuoco."""
    c, g, m = TESTA_RACCONTA
    def f(p):
        q = specchia(p); d, dav = _massa(p, 2.36, 0.92, 0.26, 33, 13)
        d = fondi(d, ellissoide(q, (0.40, 0.66, 0.50), (0.30, 0.32, 0.38)), 0.16); d = fondi(d, ellissoide(q, (0.28, 0.07, 0.92), (0.145, 0.115, 0.21)), 0.05)
        d = fondi(d, _orlo(q, [(0.30, 2.24, 0.20), (0.42, 1.86, 0.55), (0.28, 1.35, 0.74), (0.17, 0.80, 0.84), (0.15, 0.10, 0.86)], [0.080, 0.095, 0.085, 0.060, 0.050]), 0.05)
        # il braccio col dito alzato (a destra di chi guarda), quello teso al fuoco
        su = catena(p, *curva([(0.52, 1.78, 0.30), (0.74, 1.36, 0.60), (0.66, 1.56, 0.88), (0.60, 1.80, 0.94)], [0.21, 0.20, 0.17, 0.150]), 0.05); giu = catena(p, *curva([(-0.52, 1.74, 0.30), (-0.62, 1.30, 0.55), (-0.42, 1.24, 0.95)], [0.21, 0.20, 0.165]), 0.05)
        d = fondi(d, np.minimum(su, giu) - 0.017 * np.cos(p[:, 1] * 27 + 3.0 * np.sin(p[:, 0] * 8)), 0.06)
        d = fondi(d, _mano(p, (0.595, 1.90, 0.955), giro(1, -24) @ giro(0, 6), 0.47, lato=-1.0, indice=True), 0.03); d = fondi(d, _mano(p, (-0.40, 1.28, 1.03), giro(2, 10) @ giro(0, 20), 0.45, (0.25, 0.18, 0.22, 0.32)), 0.03)
        w = _nel(p, TESTA_RACCONTA); t = _testa(w, "racconta")
        t = fondi(t, _pelo(specchia(w), [(0.025, -0.205, 0.450), (0.150, -0.225, 0.430), (0.285, -0.340, 0.330), (0.330, -0.600, 0.290), (0.300, -0.840, 0.300)], [0.042, 0.066, 0.058, 0.040, 0.012], 48, onda=0.007), 0.016)
        t = fondi(t, _pelo(w, [(0, -0.420, 0.300), (0.01, -0.560, 0.330), (0.00, -0.740, 0.300)], [0.090, 0.080, 0.014], 60, onda=0.007), 0.03)
        d = fondi(d, t * m, 0.035)
        return _finisci(d, p, 331, [((0.92, 0.02, 0.30), (0.24, 0.16, 0.22), 332), ((-0.90, 0.0, 0.40), (0.27, 0.17, 0.20), 333), ((-0.36, 0.02, -0.98), (0.32, 0.22, 0.22), 334), ((0.70, 0.0, 0.84), (0.14, 0.09, 0.12), 335)])
    POSATOI["vecchi_racconta"] = [[round(float(k), 4) for k in V(0, 0.50, -0.06) * m @ g.T + c]]
    return _scolpita(f, (-1.30, -0.45, -1.25), (1.30, 3.35, 1.70), 14000)


# ------------------------------------------------------------------ la nonna
TESTA_NONNA = (V(0.0, 1.82, 0.50), giro(2, 7) @ giro(0, 14), 0.78)


def nonna():
    """La più bassa: lo scialle in testa annodato sotto il mento, gli occhi stretti dal ridere, le due mani aperte davanti alla fiamma."""
    c, g, m = TESTA_NONNA
    def f(p):
        q = specchia(p); d, dav = _massa(p, 1.80, 0.80, 0.30, 47)
        d = fondi(d, ellissoide(q, (0.33, 0.54, 0.48), (0.27, 0.28, 0.34)), 0.16); d = fondi(d, ellissoide(q, (0.22, 0.06, 0.84), (0.120, 0.095, 0.18)), 0.05)
        d = fondi(d, catena(q, *curva([(0.46, 1.36, 0.26), (0.52, 1.00, 0.52), (0.36, 1.02, 0.84)], [0.18, 0.17, 0.135]), 0.05) - 0.015 * np.cos(p[:, 1] * 28 + 3.0 * np.sin(q[:, 0] * 9)), 0.055)
        d = fondi(d, _mano(p, (0.33, 1.07, 0.92), giro(2, -8) @ giro(0, 14), 0.40, (0.16, 0.10, 0.12, 0.22), lato=-1.0), 0.028); d = fondi(d, _mano(p, (-0.33, 1.04, 0.92), giro(2, 9) @ giro(0, 18), 0.40, (0.20, 0.12, 0.16, 0.26)), 0.028)
        w = _nel(p, TESTA_NONNA); t = _testa(w, "nonna"); x, y, z = w.T; a = np.arctan2(w[:, 0], w[:, 2])
        # lo scialle: un guscio attorno alla testa, aperto davanti, che scende sulle spalle
        s = ellissoide(w, (0, 0.05, -0.08), (0.475, 0.545, 0.490)); s = fondi(s, ellissoide(w, (0, -0.52, -0.06), (0.62, 0.40, 0.52)), 0.20) - 0.016 * np.cos(a * 11 + 3.0 * np.sin(y * 4.0)); viso = ellissoide(w, (0, -0.045, 0.42), (0.330, 0.415, 0.42)); s = togli(s, viso, 0.035)
        s = fondi(s, np.maximum(np.abs(viso) - 0.030, np.abs(ellissoide(w, (0, 0.05, -0.08), (0.475, 0.545, 0.490))) - 0.050), 0.03); nodo = ellissoide(w, (0, -0.555, 0.390), (0.105, 0.080, 0.080)); s = fondi(s, nodo, 0.03)
        s = fondi(s, _pelo(specchia(w), [(0.03, -0.58, 0.40), (0.13, -0.74, 0.46), (0.19, -0.96, 0.46)], [0.050, 0.075, 0.030], 40, onda=0.010, schiaccia=(1, 1, 1.5)), 0.02)
        ciuffo = _pelo(specchia(w), [(0.00, 0.345, 0.330), (0.120, 0.315, 0.335), (0.255, 0.190, 0.270)], [0.040, 0.058, 0.024], 70, onda=0.008)                              # i capelli tirati indietro, sotto l'orlo
        t = fondi(np.minimum(t, ciuffo), s, 0.012); d = fondi(d, t * m, 0.040)
        return _finisci(d, p, 471, [((0.78, 0.02, 0.36), (0.22, 0.15, 0.20), 472), ((-0.80, 0.0, 0.26), (0.24, 0.16, 0.19), 473), ((0.20, 0.02, -0.86), (0.28, 0.19, 0.20), 474), ((-0.52, 0.0, 0.74), (0.13, 0.09, 0.11), 475)])
    return _scolpita(f, (-1.15, -0.45, -1.10), (1.15, 2.55, 1.45), 13000)


FORME = {"vecchi_dorme": dorme, "vecchi_racconta": racconta, "vecchi_nonna": nonna, "vecchi_palpebra": palpebra, "vecchi_occhio": occhio}
if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
