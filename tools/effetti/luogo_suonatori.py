#!/usr/bin/env python3
"""Il Santuario delle Cento Campanelle (Blocco 36), le cose scolpite: godot/modelli/luogo_suonatori.glb. La campana grande quanto una casa, spaccata, e i quattro suonatori accovacciati che la reggono sulle spalle
(uno ride, uno conta le note sulle dita, uno dorme, uno piange); l'Albero Bianco, che da un punto solo è una donna di spalle con le braccia alzate; i gradini consumati; le lanterne a campana.

    python3 tools/effetti/luogo_suonatori.py --solo suonatore_ride --tieni CARTELLA --foto CARTELLA [--rifai]        # poi --dentro, e tools/banco/importa.sh   (GROSSO=2: passo doppio, per le prove)

I suonatori guardano +z e reggono a CARICO metri; la campana ha la bocca a y = 0 (lo script la posa a CARICO) e lo squarcio verso +x. Nei colori dei vertici: G = 0 dove il materiale è l'altro (la stoffa legata, i fiori
accesi), A = 0 sui sassi al piede. Le corna, le campane piccole e il resto stanno in luogo_santuario.py.
"""
import os, sys
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from oggetti import *  # noqa: F401,F403,E402
from oggetti import _sassi_ai_piedi, _spacco, _verso, principale  # noqa: E402
from luogo_vecchi import _finisci, _mano, _nel, _pelo, _solco, _testa  # noqa: E402
from luogo_santuario import FREGI  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "luogo_suonatori.glb"); DATI = os.path.join(QUI, "..", "..", "godot", "dati", "luogo_suonatori.json")
GROSSO = float(os.environ.get("GROSSO", "1")); CARICO = 2.62; BOCCA = 3.05                                           # a che altezza sta la bocca della campana grande, e quanto è larga (raggio)


def _scolpita(f, mn, mx, triangoli, passo=0.0165, largo=0.05, luce=(0.03, 0.10, 0.30)):
    return scolpisci_fine(f, mn, mx, passo * GROSSO, triangoli, luce=luce, largo=largo, intera=300, peso_colori=0.55)


# ------------------------------------------------------------------ i suonatori: tozzi, accovacciati, coi paraorecchi; la campana sulle spalle
def _presa(dita, palmo):
    """Il giro di una mano (`_mano`) detto coi versi: dove vanno le dita, dove guarda il palmo. Con lato = 1 è una sinistra."""
    y = _verso(V(*dita)); z = V(*palmo); z = _verso(z - (z @ y) * y); return np.stack([np.cross(y, z), y, z], 1)


def _lembo(p, corpo, a, b, mezzo, alto):
    """Una striscia di stoffa che segue il corpo, davanti: dal punto `a` al punto `b` (x, y), larga due volte `mezzo`, spessa `alto`."""
    a, b = np.array(a), np.array(b); v = (b - a) / np.linalg.norm(b - a); w = p[:, :2] - a; return np.maximum(np.maximum(corpo - alto, np.abs(w[:, 0] * v[1] - w[:, 1] * v[0]) - mezzo), 0.10 - p[:, 2])


def _strumento(p, chi):
    """Quello che ha dovuto posare per reggere la campana, coricato davanti ai piedi."""
    if chi == "ride":                                                                         # il tamburo, con le borchie e una pelle sfondata
        w = (p - V(0.98, 0.26, 1.02)) @ (giro(1, 35) @ giro(0, 72)); r = np.hypot(w[:, 0], w[:, 2]); a = np.arctan2(w[:, 0], w[:, 2]); d = np.maximum(r - 0.30 - 0.055 * np.cos(np.clip(w[:, 1] / 0.24, -1, 1) * 1.5), np.abs(w[:, 1]) - 0.24); b = np.hypot(np.hypot((((a * 11 / np.pi) % 1.0) - 0.5) * 0.095, np.abs(w[:, 1]) - 0.185), np.maximum(r - 0.325, 0) * 0.8) - 0.020
        d = fondi(d, np.where(np.abs(r - 0.33) < 0.08, b, 9.0), 0.006); return togli(d, ellissoide(w, (0.06, 0.26, 0.02), (0.13, 0.10, 0.10)), 0.012)
    if chi == "conta":                                                                        # il flauto, infilato nella fascia
        A, B = V(-0.56, 0.96, 0.66), V(0.46, 1.44, 0.66); d = capsula(p, A, B, 0.044, 0.040); v = (B - A) / np.linalg.norm(B - A); t = (p - A) @ v; d = np.minimum(d, np.maximum(d - 0.012, np.abs(((t - 0.05) % 0.23) - 0.115) - 0.014))
        for k in range(6): d = togli(d, np.linalg.norm(p - (A + v * (0.40 + 0.085 * k) + V(0, 0.012, 0.042)), axis=1) - 0.017, 0.004)
        return d
    if chi == "dorme":                                                                        # il liuto, appoggiato al ginocchio, con due corde rotte
        w = (p - V(-0.96, 0.30, 0.98)) @ (giro(1, -28) @ giro(0, -17) @ giro(2, -9)); d = ellissoide(w, (0, 0, 0), (0.25, 0.30, 0.10)); d = fondi(d, ellissoide(w, (0, 0.27, 0), (0.12, 0.24, 0.075)), 0.07); d = np.maximum(d, w[:, 2] - 0.055); d = fondi(d, capsula(w, V(0, 0.35, 0.02), V(0, 0.92, 0.02), 0.042, 0.032), 0.02); d = fondi(d, capsula(w, V(0, 0.90, 0.02), V(0, 1.08, -0.09), 0.050, 0.042), 0.02)
        d = np.minimum(d, capsula(np.stack([np.abs(w[:, 0]), w[:, 1], w[:, 2]], 1), V(0.02, 0.99, -0.03), V(0.11, 1.00, -0.03), 0.014, 0.018)); d = np.minimum(d, np.minimum(capsula(np.stack([np.abs(w[:, 0]), w[:, 1], w[:, 2]], 1), V(0.014, -0.13, 0.060), V(0.012, 0.94, 0.058), 0.0075, 0.0065), scatola(w, (0, -0.14, 0.055), (0.085, 0.016, 0.018), 0.008)))
        return togli(d, np.hypot(np.hypot(w[:, 0], w[:, 1] - 0.06) - 0.055, w[:, 2] - 0.055) - 0.010, 0.004)
    w = (p - V(0.99, 0.27, 0.99)) @ (giro(1, 40) @ giro(0, 58)); r = np.hypot(w[:, 0], w[:, 2]); d = np.maximum(r - 0.36, np.abs(w[:, 1]) - 0.035); d = fondi(d, np.maximum(np.abs(r - 0.355) - 0.022, np.abs(w[:, 1]) - 0.072), 0.02); return fondi(d, ellissoide(w, (0, 0.035, 0), (0.115, 0.075, 0.115)), 0.03) - 0.006 * np.cos(r * 90) * (r < 0.32)          # il gong


def _suonatore(chi, seme):
    """Rende la formula. Accovacciato in una veste larga, le ginocchia aperte e la stoffa che pende fra l'una e l'altra; il collo piegato in avanti dal peso; sulle spalle un cercine, dove poggia il bronzo."""
    testa = {"ride": (V(0.0, 1.86, 0.62), giro(2, -7) @ giro(0, -4), 0.88), "conta": (V(0.02, 1.86, 0.62), giro(1, -14) @ giro(2, 5) @ giro(0, 12), 0.88), "dorme": (V(-0.05, 1.78, 0.62), giro(2, 13) @ giro(0, 22), 0.88), "piange": (V(0.0, 1.86, 0.60), giro(0, -13), 0.88)}[chi]
    volto = {"ride": "nonna", "conta": "racconta", "dorme": "dorme", "piange": "dorme"}[chi]
    def f(p):
        q = specchia(p); x, y, z = p.T; ax = q[:, 0]
        # la veste fino a terra, le cosce, gli stinchi, i piedi; fra le ginocchia la stoffa fa le sue anse
        t = np.clip(y / 0.95, 0, 1); a = np.arctan2(x, z + 0.16); pieghe = np.cos(a * 12 + 1.5 * np.sin(y * 2.0 + seme) + 1.8 * rumore(p * V(1, 0.4, 1), 1.3, seme)); d = ovale(p - V(0, 0, -0.16), (0, 0), 0.88 - 0.10 * t, 0.74 - 0.08 * t) - 0.034 * pieghe * (1 - 0.6 * t); d = -fondi(-d, -(y - 1.0), 0.40)
        gam = fondi(capsula(q, V(0.30, 0.86, -0.05), V(0.80, 0.94, 0.58), 0.33, 0.265), capsula(q, V(0.80, 0.92, 0.58), V(0.64, 0.16, 0.62), 0.255, 0.235), 0.06) - 0.016 * np.cos(a * 17 + y * 5.0 + 2 * rumore(p, 2.0, seme + 5)); d = fondi(d, gam, 0.10)
        ansa = y - 0.62 * (ax / 0.72) ** 2; tela = ellissoide(p, (0, 0.52, 0.34), (0.66, 0.50, 0.30)); d = fondi(d, tela, 0.12); dav = liscio(0.80, 0.55, ax) * liscio(0.28, 0.48, z) * liscio(1.02, 0.80, y); u = ansa * 5.4 + 0.55 * rumore(p, 1.8, seme + 6); d = d + dav * (0.040 * np.abs(np.sin(u * np.pi)) ** 0.7 - 0.030)
        d = fondi(d, ellissoide(q, (0.64, 0.10, 0.86), (0.165, 0.115, 0.26)), 0.03); d = fondi(d, capsula(q, V(0.66, 0.02, 0.62), V(0.63, 0.02, 1.12), 0.17, 0.155) + np.maximum(0, y - 0.045) * 3, 0.01)                                                 # il piede e il sandalo
        # il busto curvo, le spalle; i due lembi incrociati della veste, quello di sopra che copre l'altro
        cor = ellissoide(p, (0, 1.44, 0.00), (0.68, 0.76, 0.53), giro(0, 12)); cor = fondi(cor, ellissoide(q, (0.56, 1.94, 0.00), (0.38, 0.34, 0.36)), 0.20); cor = fondi(cor, ellissoide(p, (0, 2.12, -0.05), (0.52, 0.36, 0.46)), 0.12); cor = cor - 0.012 * np.cos(ax * 16 + (y - 1.0) * 9 + 3 * rumore(p, 1.6, seme + 7)) * liscio(1.95, 1.5, y); d = fondi(d, cor, 0.14)
        sot, sop = _lembo(p, cor, (0.48, 2.10), (-0.30, 1.16), 0.105, 0.040), _lembo(p, cor, (-0.48, 2.10), (0.30, 1.16), 0.105, 0.080); vic = (y > 1.0) & (y < 2.2); d = np.where(vic, fondi(d, np.where(vic, sot, 9.0), 0.012), d); d = np.where(vic, fondi(d, np.where(vic, sop, 9.0), 0.012), d)
        # la fascia in vita, col nodo e i due capi
        fa = np.abs(y - 1.20 + 0.05 * np.cos(a)); fas = np.maximum(cor - 0.062 - 0.009 * np.cos(y * 88), fa - 0.10); d = np.minimum(d, fas); d = fondi(d, ellissoide(p, (0.03, 1.18, 0.60), (0.125, 0.105, 0.09)), 0.025); d = fondi(d, np.minimum(catena(p, *curva([(0.03, 1.16, 0.64), (0.14, 0.94, 0.72), (0.19, 0.62, 0.74)], [0.040, 0.066, 0.040]), 0.02, (1, 1, 1.8)), catena(p, *curva([(0.02, 1.16, 0.64), (-0.08, 0.88, 0.73), (-0.10, 0.52, 0.73)], [0.040, 0.066, 0.040]), 0.02, (1, 1, 1.8))), 0.015)
        cap = np.minimum(ellissoide(p, (0.03, 1.18, 0.60), (0.135, 0.115, 0.10)), np.minimum(capsula(p, V(0.03, 1.16, 0.64), V(0.19, 0.62, 0.74), 0.07, 0.07), capsula(p, V(0.02, 1.16, 0.64), V(-0.10, 0.52, 0.73), 0.07, 0.07)))
        # il cercine sulle spalle: una corda grossa arrotolata, dove poggia la campana
        w = p - V(0, CARICO - 0.20, -0.06); r = np.hypot(w[:, 0], w[:, 2]); an = np.arctan2(w[:, 0], w[:, 2]); tor = np.hypot(r - 0.44, w[:, 1] * 1.25) - 0.185 - 0.022 * np.cos(an * 9 + 5.0 * np.arctan2(w[:, 1], r - 0.44)); cer = np.maximum(tor, y - CARICO); d = fondi(d, cer, 0.03)
        man = lambda P, R: catena(p, *curva(P, R), 0.05) - 0.014 * np.cos(p[:, 1] * 21 + 3.0 * np.sin(p[:, 0] * 8) + 2 * rumore(p, 2.2, seme + 8))
        def alza(l):                                                                          # la mano aperta contro il bronzo, dietro la spalla: la manica è scivolata al gomito e pende
            e = man([(l * 0.60, 1.96, 0.02), (l * 0.94, 1.92, 0.22), (l * 1.08, 1.86, 0.32)], [0.25, 0.22, 0.20]); e = fondi(e, ellissoide(p, (l * 1.09, 1.64, 0.33), (0.155, 0.33, 0.19), giro(2, l * 6)) - 0.012 * np.cos(z * 34 + y * 4), 0.08); e = fondi(e, capsula(p, V(l * 1.08, 1.90, 0.32), V(l * 0.95, 2.36, 0.12), 0.125, 0.098), 0.02)
            return np.minimum(e, _mano(p, (l * 0.95, 2.36, 0.11), _presa((-0.05 * l, 0.97, -0.24), (0, -0.2, -0.97)), 0.42, (0.15, 0.10, 0.12, 0.2), lato=l))
        def posa(l):                                                                          # la mano pesante sul ginocchio, la manica larga che gli cade attorno
            e = man([(l * 0.62, 1.94, 0.04), (l * 0.98, 1.50, 0.14), (l * 0.93, 1.26, 0.50)], [0.26, 0.225, 0.185]); e = fondi(e, ellissoide(p, (l * 0.95, 1.10, 0.36), (0.175, 0.27, 0.22)) - 0.012 * np.cos(z * 34 + y * 4), 0.08); e = fondi(e, capsula(p, V(l * 0.94, 1.27, 0.46), V(l * 0.86, 1.25, 0.66), 0.115, 0.095), 0.02)
            return np.minimum(e, _mano(p, (l * 0.86, 1.25, 0.66), _presa((-0.10 * l, -0.52, 0.85), (0, -0.85, -0.52)), 0.42, (0.35, 0.30, 0.30, 0.40), lato=l))
        if chi == "conta":                                                                    # una mano aperta davanti, l'altra col dito ci tocca il mignolo: a che nota eravamo?
            e = man([(-0.62, 1.94, 0.04), (-0.98, 1.42, 0.36), (-0.50, 1.08, 0.92)], [0.26, 0.22, 0.17]); e = fondi(e, ellissoide(p, (-0.60, 0.92, 0.88), (0.15, 0.24, 0.16)), 0.08); d = fondi(d, e, 0.05); d = np.minimum(d, _mano(p, (-0.36, 1.05, 1.06), _presa((0.05, 0.93, 0.34), (0.10, 0.30, -0.95)), 0.42, (0.05, 0.05, 0.10, 0.05), lato=-1.0))
            e = man([(0.62, 1.94, 0.04), (0.98, 1.44, 0.38), (0.54, 1.20, 0.96)], [0.26, 0.22, 0.17]); e = fondi(e, ellissoide(p, (0.64, 1.02, 0.90), (0.15, 0.24, 0.16)), 0.08); d = fondi(d, e, 0.05); d = np.minimum(d, _mano(p, (0.36, 1.26, 1.10), _presa((-0.97, 0.14, 0.05), (-0.05, -0.90, -0.42)), 0.38, lato=1.0, indice=True))
        else:
            d = fondi(d, posa(1) if chi == "dorme" else alza(1), 0.05); d = fondi(d, posa(-1) if chi == "ride" else alza(-1), 0.05)
        # la testa: rasata, la cuffia di corda, i paraorecchi grossi come pani; e quello che la faccia dice
        w = _nel(p, testa); h = _testa(w, volto); s = specchia(w); m = testa[2]
        if chi == "piange":                                                                   # la bocca aperta all'ingiù, le lacrime scavate dalla pioggia
            h = togli(h, _solco(w, [(-0.125, -0.345, 0.270), (-0.060, -0.285, 0.350), (0, -0.272, 0.368), (0.060, -0.285, 0.350), (0.125, -0.345, 0.270)], [0.012, 0.030, 0.036, 0.030, 0.012]), 0.016); h = fondi(h, _solco(s, [(0.165, -0.035, 0.392), (0.190, -0.150, 0.360), (0.180, -0.290, 0.300)], [0.016, 0.020, 0.026]), 0.010)
            h = togli(h, _solco(s, [(0.02, 0.180, 0.392), (0.10, 0.245, 0.368), (0.20, 0.230, 0.320)], [0.010, 0.016, 0.006]), 0.016)
        elif chi == "dorme":
            h = togli(h, ellissoide(w, (0.02, -0.300, 0.340), (0.050, 0.034, 0.06)), 0.014)
        if chi in ("dorme", "conta"):
            h = fondi(h, _pelo(s, [(0.020, -0.215, 0.445), (0.140, -0.250, 0.420), (0.250, -0.360, 0.330), (0.300, -0.520, 0.270)], [0.040, 0.060, 0.046, 0.012], 52, onda=0.007), 0.018)
        cuf = np.maximum(np.abs(np.hypot(w[:, 1] - 0.05, w[:, 0]) - 0.505) - 0.036, np.abs(w[:, 2] + 0.05) - 0.075) - 0.010 * np.cos(np.arctan2(w[:, 0], w[:, 1]) * 26); par = ellissoide(s, (0.475, -0.015, -0.040), (0.120, 0.225, 0.205)); par = par + 0.030 * liscio(0.030, 0.0, np.abs(np.hypot(s[:, 1] + 0.015, s[:, 2] + 0.040) - 0.125)) * (s[:, 0] > 0.44)
        acc = np.minimum(np.where(w[:, 1] > -0.05, cuf, 9.0), par) * m; d = fondi(d, h * m, 0.035); d2 = np.minimum(d, acc); st = _strumento(p, chi); d2 = np.minimum(d2, st)
        stoffa = np.where((acc < d2 + 0.004) | (fas < d + 0.004) | (cap < 0.004) | ((cer < d + 0.02) & (y > CARICO - 0.40)), 1.0, 0.0) * (st > d2 + 0.002)
        d2 = consuma(d2, p, 0.012, 2.4, seme, 0.0) + 0.005 * (rumore(p, 13.0, seme + 1) - 0.5); sa = _sassi_ai_piedi(np.full(len(p), 9.0), p, [((1.02, 0.0, -0.10), (0.24, 0.13, 0.18), seme + 2), ((-0.98, 0.0, -0.30), (0.27, 0.15, 0.20), seme + 3), ((-0.05 if chi != "conta" else 0.95, 0.0, 1.02), (0.14, 0.08, 0.12), seme + 4)])
        return np.maximum(np.minimum(d2, sa), -y - 0.30), {"gemma": np.where(sa < d2, 0.0, stoffa), "rupe": np.where(sa < d2, 1.0, 0.0), "resta": np.ones(len(p))}
    FIAMME["suonatore_" + chi] = [[0.0, CARICO - 0.02, -0.06]]
    return _scolpita(f, (-1.42, -0.34, -1.12), (1.42, 2.98, 1.50), 15000, 0.0175)


# ------------------------------------------------------------------ la campana grande
GRANDE = np.array([(0.0, 5.02), (0.70, 4.98), (1.30, 4.80), (1.72, 4.42), (1.93, 3.90), (2.03, 3.20), (2.14, 2.40), (2.30, 1.55), (2.56, 0.75), (2.88, 0.18), (BOCCA, -0.02)])
SQUARCIO = [(3.05, 0.02, 0.62), (2.70, 0.75, 0.50), (2.40, 1.40, 0.44), (2.18, 2.05, 0.30), (2.10, 2.65, 0.20), (2.00, 3.20, 0.07)]                              # (raggio, altezza, mezza larghezza): verso +x


def _spaccatura(p, seme=81):
    """Quanto si è lontani dal vuoto dello squarcio (negativo dentro): un taglio a zigzag che sale dalla bocca."""
    y = p[:, 1]; h = np.array([v[1] for v in SQUARCIO]); l = np.interp(y, h, [v[2] for v in SQUARCIO]) * liscio(3.35, 3.05, y); zig = 0.16 * np.sin(y * 3.1 + 0.6) + 0.09 * np.sin(y * 7.7) + 0.06 * (rumore(p * V(0, 1, 0), 5.0, seme) - 0.5)
    return np.where(p[:, 0] > 0.3, np.abs(p[:, 2] - zig) - l - 0.05 * (rumore(p, 6.0, seme + 1) - 0.5), 9.0)


def _bronzo(p):
    """La campana intera, vuota dentro: la bocca a sedici petali, i cordoni, una fascia per ognuna delle sette sorelle piccole. Rende (distanza, rilievo)."""
    x, y, z = p.T; g = np.arctan2(x, z); r = np.hypot(x, z); q = GRANDE[::-1]; R = np.interp(y, q[:, 1], q[:, 0]); pet = np.cos(16 * g); giu = liscio(0.75, 0.0, y); R = R + 0.075 * pet * giu; pend = np.interp(y, [0, 0.8, 4.0, 4.6, 5.0], [0.86, 0.95, 0.97, 0.72, 0.42]); fuori = (r - R) * pend
    spesso = 0.15 + 0.10 * giu; alto = ellissoide(p, (0, 3.55, 0), (1.95, 1.30, 1.95)); dentro = np.where(y > 3.55, alto, (r - R + spesso) * pend); lab = -0.02 - 0.10 * pet; guscio = np.maximum(np.maximum(fuori, -dentro), lab - y)
    ril = np.zeros(len(p)); n = 14; k = np.floor(g / (2 * np.pi / n)).astype(int); u = ((g / (2 * np.pi / n)) % 1.0 - 0.5) * (2 * np.pi / n) * R / 0.80; v = (y - 3.05) / 0.80
    for i in range(7):                                                                        # la fascia grande: le sette figure delle sette campane, due volte
        qui = (k % 7) == i; ril = np.where(qui & (np.abs(v) < 0.56), np.maximum(ril, 0.052 * liscio(0.030, -0.016, FREGI[i](u, v, np.full(len(p), 4)) * 0.80)), ril)
    for yy, a_, l in ((3.62, 0.045, 0.055), (2.48, 0.045, 0.055), (3.74, 0.025, 0.030), (2.36, 0.025, 0.030), (0.98, 0.050, 0.060), (4.10, 0.032, 0.045)):
        ril = np.maximum(ril, np.where(np.abs(y - yy) < l, a_ * np.sqrt(np.clip(1 - ((y - yy) / l) ** 2, 0, 1)), 0))
    onde = (y - 1.68) / 0.60; w = g * 16 / np.pi * 1.0; ril = np.maximum(ril, 0.034 * liscio(0.10, 0.0, np.abs(np.abs(onde - 0.55 * np.sin(w * np.pi)) - 0.14)) * (np.abs(onde) < 0.95))               # le onde del suono, sotto la fascia
    ril = np.maximum(ril, 0.040 * liscio(0.060, 0.020, np.abs(((g * 16 / (2 * np.pi)) + 0.5) % 1.0 - 0.5)) * liscio(0.86, 0.60, y)); return guscio - ril * (fuori > -spesso * 0.6), ril


def grande():
    """Grande quanto una casa, e spaccata: dallo squarcio di giorno entra il sole, di notte si vedono le stelle. In cima due rondini si toccano col becco. Verde nelle pieghe; lucida in basso, dove arrivano le mani."""
    def f(p):
        d, ril = _bronzo(p); sq = _spaccatura(p); d = togli(d, sq, 0.03); x, y, z = p.T
        cr = np.abs(z - 0.55 * np.sin((y - 3.0) * 1.3) - 0.10 * np.sin(y * 6.0)) + np.where((x > 0) & (y > 3.0) & (y < 4.7), 0, 9.0); d = d + 0.055 * liscio(0.030, 0.004, cr)                                    # la crepa che continua verso l'alto
        q = np.stack([np.abs(x), y - 5.0, z], 1); ron = ellissoide(q, (0.50, 0.26, 0), (0.40, 0.24, 0.27)); ron = fondi(ron, ellissoide(q, (0.18, 0.50, 0), (0.20, 0.16, 0.16)), 0.10); ron = fondi(ron, capsula(q, V(0.10, 0.50, 0), V(0.0, 0.44, 0), 0.07, 0.035), 0.04); ron = fondi(ron, capsula(q, V(0.70, 0.18, 0.04), V(1.22, -0.16, 0.10), 0.12, 0.035), 0.08)
        ala = catena(q, *curva([(0.36, 0.40, 0.20), (0.66, 0.24, 0.27), (1.05, -0.02, 0.22)], [0.13, 0.12, 0.04]), 0.02) - 0.014 * np.cos(q[:, 0] * 34 + q[:, 1] * 22); ron = fondi(ron, np.minimum(ala, catena(q * V(1, 1, -1), *curva([(0.36, 0.40, 0.20), (0.66, 0.24, 0.27), (1.05, -0.02, 0.22)], [0.13, 0.12, 0.04]), 0.02)), 0.03); d = fondi(d, ron, 0.06)
        d = consuma(d, p, 0.012, 1.6, 82, 0.0) + 0.010 * (rumore(p, 4.5, 83) - 0.5) + 0.004 * (rumore(p, 16.0, 84) - 0.5); nudo = np.where((sq < 0.10) & (y < 3.4) & (x > 0.3), 1.0, 0.0) * liscio(0.11, 0.05, sq); return d, {"gemma": nudo, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    POSATOI["suonatori_campana"] = [[0.52, 5.52, 0.0], [-0.98, 5.12, 0.0], [1.75, 4.52, 0.9]]
    return _scolpita(f, (-3.35, -0.20, -3.35), (3.35, 5.80, 3.35), 30000, 0.034, 0.10, (0.06, 0.20, 0.60))


def scheggia():
    """Il pezzo che manca alla campana, dov'è caduto: sta di fianco, mezzo dentro la terra, e la pioggia ci si ferma (il posto è annotato)."""
    def f(p):
        w = p @ giro(2, -72).T; w = w + V(2.50, 1.25, 0.0); d, ril = _bronzo(w); sq = _spaccatura(w); d = np.maximum(d, sq + 0.03); d = np.maximum(d, w[:, 1] - 2.55 + 0.25 * (rumore(w, 3.0, 88) - 0.5)); d = consuma(d, p, 0.012, 1.8, 89, 0.0) + 0.006 * (rumore(p, 9.0, 90) - 0.5); orlo = liscio(0.10, 0.03, -sq); s = _sassi_ai_piedi(np.full(len(p), 9.0), p, [((0.9, -0.02, 0.55), (0.26, 0.15, 0.20), 91), ((-0.8, 0.0, -0.55), (0.20, 0.12, 0.17), 92)])
        return np.maximum(np.minimum(d, s), -p[:, 1] - 0.40), {"gemma": np.where(s < d, 0.0, orlo), "rupe": np.where(s < d, 1.0, 0.0), "resta": np.ones(len(p))}
    return _scolpita(f, (-1.9, -0.44, -1.0), (1.9, 1.2, 1.0), 2600, 0.024, 0.06)


# ------------------------------------------------------------------ l'Albero Bianco
def albero():
    """Da ogni parte è un albero bianco dalla scorza di carta. Da un punto solo (dall'altare, guardando fuori) è una donna di spalle: il capo chino, i capelli lungo la schiena, il nodo della cintura, le braccia alzate con le
    maniche che pendono; e dalle mani, al posto delle dita, nascono i rami, che salgono, si allargano e ricadono. I posti dei grappoli sono annotati (`fiamme`), quelli dei corvi anche (`posatoi`). La schiena è +z."""
    A = Albero(131); caso = np.random.default_rng(132); mano = V(1.14, 4.92, 0.0)
    # da ogni mano quattro rami: in fuori, verso la schiena, verso il volto, e quello che si piega sopra il capo
    br = [([(0, 0, 0), (0.46, 0.66, 0.06), (1.30, 1.18, 0.30), (2.12, 0.98, 0.52), (2.66, 0.10, 0.66), (2.84, -0.75, 0.72)], [0.150, 0.125, 0.100, 0.072, 0.046, 0.020]), ([(0, 0, 0), (0.10, 0.80, 0.30), (0.42, 1.55, 1.05), (0.70, 1.62, 1.95), (0.86, 0.90, 2.70), (0.90, 0.0, 2.95)], [0.135, 0.115, 0.092, 0.066, 0.042, 0.020]),
          ([(0, 0, 0), (0.05, 0.86, -0.34), (0.30, 1.66, -1.10), (0.62, 1.66, -2.05), (0.80, 0.86, -2.85), (0.84, -0.10, -3.10)], [0.135, 0.115, 0.092, 0.066, 0.042, 0.020]), ([(0, 0, 0), (-0.22, 0.85, 0.02), (-0.68, 1.72, 0.22), (-1.22, 2.16, 0.62), (-1.62, 1.92, 1.25), (-1.80, 1.20, 1.60)], [0.120, 0.102, 0.082, 0.058, 0.036, 0.018])]
    rami, posti = [], []
    for l in (1, -1):
        for i, (P, R) in enumerate(br):
            storto = caso.uniform(-0.13, 0.13, (len(P), 3)); storto[0] = 0; M_ = np.array(P) + storto; M_[:, 2] *= (1 if l > 0 else (-1 if i == 3 else 1)); M_[1:, 1] *= (1.0 if l > 0 else 0.93); rami.append(A.ramo([tuple((mano + q) * V(l, 1, 1)) for q in M_], R, k=0.08, n=3, avvita=0.25, solchi=6.0, prof=0.006))
    for i, t in enumerate(rami):                                                              # i rametti che piovono, e i posti dei grappoli: in fila lungo il ramo e in fondo ai rametti
        for u in np.linspace(0.42, 0.99, 6):
            q, v, r = t.punto(u); d = _verso(V(v[0], 0, v[2]) + caso.normal(0, 0.5, 3) * V(1, 0, 1)); lu = (0.7 + 1.3 * u) * caso.uniform(0.75, 1.15); P = [q, q + d * 0.22 + V(0, -0.05, 0), q + d * 0.36 + V(0, -0.45 * lu, 0), q + d * 0.40 + V(0, -lu, 0)]; A.fili.append((Tubo(P, [max(r * 0.45, 0.014), 0.013, 0.009, 0.004], 3, 0.0), 4)); posti.append([float(x) for x in P[2 if lu > 1.4 else 1]])
            if caso.random() < 0.55: posti.append([float(x) for x in P[3]])
        for u in np.linspace(0.30, 0.97, 5):
            q, v, r = t.punto(u); posti.append([float(x) for x in q + V(0, -r - 0.02, 0) + caso.normal(0, 0.10, 3)])
    FIAMME["suonatori_albero"] = [[round(x, 3) for x in q] for q in posti]; print("   grappoli:", len(posti))
    H = [0, 0.25, 0.9, 1.6, 2.15, 2.62, 3.05, 3.45, 3.80]; RX = [1.20, 0.92, 0.68, 0.575, 0.480, 0.350, 0.420, 0.500, 0.30]; RZ = [1.05, 0.84, 0.60, 0.490, 0.400, 0.275, 0.285, 0.270, 0.20]
    def f(p):
        x, y, z = p.T; q = specchia(p); ax = q[:, 0]; d = A.legno(p)
        # la veste: larga e a pieghe in basso, dove diventa radici; stretta in vita; la schiena, le spalle
        w = np.stack([x - 0.05 * np.sin(y * 1.2), y, z], 1); a = np.arctan2(w[:, 0], w[:, 2]); pie = np.cos(a * 9 + 0.9 * np.sin(y * 1.1) + 1.3 * rumore(p * V(1, 0.3, 1), 1.1, 133)) * 0.6 + np.cos(a * 17 + 2.0 * rumore(p * V(1, 0.3, 1), 1.6, 134)) * 0.4
        veste = ovale(w, (0, 0), np.interp(y, H, RX), np.interp(y, H, RZ)) * 0.92 - (0.010 + 0.080 * liscio(2.3, 0.1, y)) * pie; veste = -fondi(-veste, -(y - 3.74), 0.26); d = fondi(d, veste, 0.10)
        for k in range(7):                                                                    # l'orlo che diventa radici
            g = 2 * np.pi * k / 7 + 0.35; s_, c_ = np.sin(g), np.cos(g); l = (1.55, 1.9, 1.35, 1.8, 1.5, 2.0, 1.6)[k]; d = fondi(d, catena(p, *curva([(0.70 * s_, 0.75, 0.62 * c_), (1.0 * s_, 0.30, 0.92 * c_), (l * 0.86 * s_ + 0.15 * c_, 0.06, l * 0.86 * c_), (l * 1.12 * s_ + 0.25 * c_, -0.16, l * 1.12 * c_)], [0.15, 0.15, 0.095, 0.050]), 0.05), 0.12)
        d = fondi(d, ellissoide(q, (0.20, 1.98, 0.13), (0.30, 0.42, 0.27)), 0.22)             # i fianchi, sotto la veste
        fas = np.maximum(veste - 0.045 - 0.006 * np.cos(y * 60), np.abs(y - 2.64) - 0.17); d = np.minimum(d, fas); d = fondi(d, np.minimum(ellissoide(q, (0.20, 2.70, 0.36), (0.23, 0.15, 0.10), giro(2, 14)), ellissoide(p, (0, 2.68, 0.40), (0.085, 0.12, 0.09))), 0.02); d = fondi(d, catena(q, *curva([(0.05, 2.60, 0.42), (0.12, 2.22, 0.52), (0.15, 1.72, 0.60)], [0.045, 0.085, 0.060]), 0.02, (1, 1, 2.0)), 0.02)            # la cintura, col nodo grande sulla schiena e i due capi
        d = fondi(d, capsula(p, V(0, 3.62, 0.0), V(0, 3.98, -0.05), 0.120, 0.105), 0.09); d = fondi(d, ellissoide(p, (0.0, 4.26, -0.07), (0.215, 0.275, 0.245), giro(0, -10)), 0.04)                                    # il collo, il capo chino in avanti
        cap = catena(p, *curva([(0.0, 4.40, 0.06), (0.01, 4.10, 0.17), (0.0, 3.70, 0.24), (-0.03, 3.25, 0.33), (0.03, 2.92, 0.36)], [0.225, 0.195, 0.150, 0.115, 0.050]), 0.05, (1, 1, 1.25)) - 0.014 * np.cos(x * 62 + 2.4 * np.sin(y * 3.5)); d = fondi(d, cap, 0.04); d = np.minimum(d, np.hypot(np.hypot(x, z - 0.27) - 0.115, y - 3.42) - 0.030)            # i capelli sciolti sulla schiena, legati in fondo
        bra = catena(q, *curva([(0.36, 3.60, 0.0), (0.74, 3.78, 0.03), (1.00, 4.24, 0.04), (1.14, 4.92, 0.0)], [0.165, 0.128, 0.104, 0.135]), 0.05); d = fondi(d, bra - 0.007 * np.cos(np.arctan2(ax - 0.9, z) * 7 + y * 6), 0.09)                                                       # le braccia alzate
        man = ellissoide(q, (0.92, 3.52, 0.05), (0.155, 0.60, 0.26), giro(2, 9)); man = np.maximum(man, -(y - 2.98 - 0.10 * np.sin(z * 9))); man = man - 0.013 * np.cos(z * 30 + y * 2.0 + 1.5 * np.sin(y * 4)); d = fondi(d, man, 0.06)                                                         # le maniche larghe, che pendono dal gomito
        # la scorza di carta: strisce che si staccano e si arricciano, e i segni scuri, corti, di traverso
        fa = y * 2.6 + 2.6 * rumore(p * V(1.2, 0.35, 1.2), 1.0, 135); fr = fa - np.floor(fa); lembo = 0.026 * fr ** 5 * liscio(0.48, 0.64, rumore(p * V(1, 0.4, 1), 1.7, 136)) * liscio(0.15, 0.5, y); d = d - lembo * liscio(0.10, 0.18, np.hypot(x, z)); seg = rumore(p * V(6.0, 30.0, 6.0), 1.0, 137); d = d + 0.008 * liscio(0.74, 0.80, seg) * (y > 0.2)
        d = consuma(d, p, 0.008, 2.2, 138, 0.0) + 0.004 * (rumore(p, 14.0, 139) - 0.5); o = np.zeros(len(p)); return np.maximum(d, -y - 0.40), {"gemma": o, "rupe": 0.90 * liscio(0.73, 0.79, seg) * (y > 0.2) + 0.55 * liscio(0.55, 0.0, y), "resta": o + 1}
    POSATOI["suonatori_albero"] = A.posatoi(f, 3); return A.forma(f, (-4.3, -0.45, -3.6), (4.3, 7.6, 3.6), 0.024 * GROSSO, 22000)


def grappolo(quale):
    """Una massa di fiori che pende da un ramo: corolle grosse a cinque petali, una addosso all'altra, più fitte in cima. L'origine è dove si attacca; il cuore di ogni fiore è il secondo materiale, quello che di notte
    fa luce. I petali sono fogli piegati lungo la costola (due triangoli per faccia): scolpiti pesavano quattro volte tanto e venivano coriandoli."""
    caso = np.random.default_rng(141 + quale); lu, la = ((0.95, 0.27), (0.68, 0.30), (1.25, 0.25))[quale]; n = (24, 19, 28)[quale]; k = np.arange(n) + 0.5; t = 1 - (1 - k / n) ** 1.05; gg = np.pi * (1 + 5 ** 0.5) * k; r = la * np.sin(np.pi * np.clip(t * 0.84 + 0.14, 0, 1)) ** 0.7 * (1 - 0.40 * t)
    C = np.stack([np.sin(gg) * r, -0.04 - lu * t, np.cos(gg) * r], 1) + caso.normal(0, 0.020, (n, 3)); N = np.stack([np.sin(gg), 0.15 - 1.0 * t ** 2, np.cos(gg)], 1) + caso.normal(0, 0.18, (n, 3)); N /= np.linalg.norm(N, axis=1)[:, None]; mis = caso.uniform(0.155, 0.205, n) * (1.08 - 0.42 * t); P, Q, K, F, o = [], [], [], [], 0
    def metti(v, nn, c, f):
        nonlocal o
        P.append(np.asarray(v, float)); nn = np.asarray(nn, float); Q.append(nn / np.linalg.norm(nn, axis=1)[:, None]); K.append(np.asarray(c, float)); F.append(np.asarray(f, int) + o); o += len(v)
    for c, m_, s in zip(C, N, mis):
        e1 = np.cross(m_, V(0.31, 0.86, 0.41)); e1 /= np.linalg.norm(e1); e2 = np.cross(m_, e1); g0 = caso.uniform(0, 6.28); lu_ = 0.45 + 0.55 * np.clip(0.5 + 0.5 * m_[1] + 0.5 * (np.linalg.norm(c[[0, 2]]) / la), 0, 1)
        for j in range(5):
            g = g0 + 2 * np.pi * j / 5 + caso.uniform(-0.10, 0.10); d = np.cos(g) * e1 + np.sin(g) * e2; w = np.cross(m_, d); su = caso.uniform(0.10, 0.30); b_, m1, pu = c + d * s * 0.10, c + d * s * 0.62 + m_ * s * su, c + d * s * caso.uniform(0.94, 1.06) + m_ * s * (su - 0.10); l_ = w * s * 0.36; lato = m_ * s * 0.09
            v = np.array([b_, m1 + l_ + lato, m1 - l_ + lato, pu]); dr = np.array([m_, m_ - w * 0.35 - d * 0.25, m_ + w * 0.35 - d * 0.25, m_ + d * 0.15]); co = np.array([[0.42 * lu_, 0.55, 1, 1], [0.95 * lu_, 1, 1, 1], [0.95 * lu_, 1, 1, 1], [1.0 * lu_, 1, 1, 1]])
            metti(v, dr, co, [(0, 2, 1), (1, 2, 3)]); metti(v - m_ * 0.002, -dr, co * V(0.70, 1, 1, 1), [(0, 1, 2), (1, 3, 2)])
        a = np.arange(5) * 2 * np.pi / 5 + g0 + 0.6; an = c + (np.cos(a)[:, None] * e1 + np.sin(a)[:, None] * e2) * s * 0.19 + m_ * s * 0.05; metti(np.vstack([an, c + m_ * s * 0.17]), np.vstack([(an - c) + m_ * s * 0.10, m_]), np.tile([0.95, 0.0, 1, 1], (6, 1)), [((i + 1) % 5, 5, i) if False else (i, (i + 1) % 5, 5) for i in range(5)])
    y = np.array([0.0, -0.30, -0.70, -1.0]) * lu * 0.92 - 0.02; ra = np.array([0.30, 0.66, 0.46, 0.05]) * la; g = np.arange(6) * np.pi / 3; v = np.stack([np.outer(ra, np.sin(g)), np.repeat(y[:, None], 6, 1), np.outer(ra, np.cos(g))], -1).reshape(-1, 3); nn = np.stack([np.sin(g), 0 * g, np.cos(g)], 1); f = []                          # il cuore del grappolo, in ombra: fra un fiore e l'altro non si vede il cielo
    for i in range(3):
        for j in range(6): a_, b_ = i * 6 + j, i * 6 + (j + 1) % 6; f += [(a_, a_ + 6, b_), (b_, a_ + 6, b_ + 6)]
    metti(v, np.tile(nn, (4, 1)), np.tile([0.34, 0.80, 1, 1], (24, 1)), f); P, Q, K, F = np.vstack(P), np.vstack(Q), np.vstack(K), np.vstack(F)
    fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); giu = (fn * Q[F].mean(1)).sum(1) < 0; F[giu] = F[giu][:, ::-1]; return P, Q, np.clip(K, 0, 1), F


# ------------------------------------------------------------------ la scala, il bordo della terrazza, le lanterne
def _gradino(quale):
    """Un gradino di pietra largo tre metri e mezzo, consumato in mezzo da chi è salito; l'orlo davanti (+z) è tondo dove si mette il piede. In quello `c` c'è un nome inciso nell'alzata."""
    caso = np.random.default_rng(150 + quale)
    def f(p):
        x, y, z = p.T; d = scatola(p, (0, -0.17, 0), (1.74, 0.17, 0.40), 0.035); med = 0.30 * (quale - 1.5) * 0.4; d = fondi(-9.0 * np.ones(len(p)), d, 0.01) if False else d
        usura = np.exp(-((x - med) / 0.62) ** 2); d = togli(d, ellissoide(p, (med, 0.155, 0.10), (1.05, 0.205, 0.62)), 0.05); d = d + 0.022 * usura * liscio(0.20, 0.40, z) * liscio(-0.10, 0.0, y)
        for _ in range(3):
            l = caso.choice([-1, 1]); d = np.maximum(d, _spacco(p, (l * caso.uniform(1.55, 1.78), 0.0, 0.38 * caso.choice([-1, 1])), (l * 0.6, 0.5, 0.6 * caso.uniform(-1, 1)), 151 + quale * 3, 0.10))
        if quale == 1: d = np.maximum(d, -(np.abs(x + 0.72 + 0.16 * z + 0.05 * np.sin(z * 9)) - 0.008 - 0.012 * rumore(p, 7.0, 160)))                                                                              # spaccato
        if quale == 2: d = _incidi(d, _righe(x, y + 0.165, 1.5, 0.2, 161, z > 0.36, 0.9), 0.012, 0.018) if False else d + 0.016 * liscio(0.012, 0.0, np.minimum.reduce([np.abs(np.hypot((x - c_) * 1.3, y + 0.165) - 0.055) for c_ in (-0.5, 0.0, 0.5)] + [np.maximum(np.abs(x - c_), np.abs(y + 0.165) - 0.080) for c_ in (-0.25, 0.25, 0.62)])) * (z > 0.36)
        d = consuma(d, p, 0.012, 2.6, 162 + quale, 0.03) + 0.007 * (rumore(p, 9.0, 163) - 0.5); o = np.zeros(len(p)); return np.maximum(d, -y - 0.34), {"gemma": o, "rupe": o, "resta": o + 1}
    return _scolpita(f, (-1.85, -0.36, -0.46), (1.85, 0.10, 0.46), 560, 0.026, 0.05)


def _cordolo(quale):
    """Un masso del bordo: tiene i fianchi della scala e gira attorno alla terrazza. Lungo poco più di un metro, lungo x."""
    caso = np.random.default_rng(170 + quale); l = (0.58, 0.44, 0.66)[quale]
    def f(p):
        d = scatola(p, (0, 0.06, 0), (l, 0.22 + 0.03 * quale, 0.20), 0.06, giro(2, (3, -5, 2)[quale]) @ giro(0, (4, -3, 0)[quale]))
        for _ in range(4):
            n = _verso(caso.normal(size=3) * V(1, 0.8, 1)); d = np.maximum(d, _spacco(p, V(0, 0.06, 0) + n * V(l, 0.25, 0.20) * caso.uniform(0.86, 1.05), n, 171 + quale, 0.10))
        d = consuma(d, p, 0.02, 2.4, 172 + quale, 0.03) + 0.008 * (rumore(p, 10.0, 173) - 0.5); o = np.zeros(len(p)); return np.maximum(d, -p[:, 1] - 0.26), {"gemma": o, "rupe": o, "resta": o + 1}
    return _scolpita(f, (-l - 0.2, -0.28, -0.42), (l + 0.2, 0.52, 0.42), 420, 0.022, 0.05)


def lanterna():
    """La lanterna in cima alla scala: una campana di pietra su un fusto, e la luce esce dai buchi, che sono note: tonde, lunghe, a coppie. Il lume è annotato."""
    def f(p):
        x, y, z = p.T; g = np.arctan2(x, z); r = np.hypot(x, z); b = scatola(p, (0, 0.10, 0), (0.42, 0.14, 0.42), 0.05); fus = r - np.interp(y, [0.2, 0.32, 0.8, 1.12, 1.26], [0.26, 0.165, 0.135, 0.165, 0.30]) - 0.012 * np.cos(g * 8); fus = np.maximum(np.maximum(fus, y - 1.27), 0.15 - y); R = np.interp(y, [1.24, 1.36, 1.55, 1.80, 1.98, 2.10, 2.16], [0.40, 0.335, 0.285, 0.255, 0.215, 0.13, 0.0]) + 0.022 * np.cos(g * 8) * liscio(1.5, 1.25, y)
        ca = np.maximum(r - R, 1.25 - 0.02 * np.cos(g * 8) - y) * 0.85; ca = np.maximum(ca, -(np.maximum(r - R + 0.055, y - 2.0) * 0.85)); u = ((g / (2 * np.pi / 5)) % 1.0 - 0.5) * (2 * np.pi / 5) * R; k = np.floor(g / (2 * np.pi / 5)).astype(int) % 5
        buchi = np.where(k % 2 == 0, np.minimum(np.hypot(u - 0.05, y - 1.58) - 0.036, np.maximum(np.abs(u + 0.05) - 0.018, np.abs(y - 1.62) - 0.10)), np.minimum(np.hypot(u, y - 1.72) - 0.030, np.minimum(np.hypot(u - 0.055, y - 1.52) - 0.030, np.hypot(u + 0.055, y - 1.52) - 0.030))); ca = np.maximum(ca, -np.where(r > 0.12, buchi, 9.0)); an = np.hypot(np.hypot(x, y - 2.21) - 0.055, z) - 0.022
        lu = ellissoide(p, (0, 1.58, 0), (0.115, 0.20, 0.115)); d = np.minimum(np.minimum(fondi(b, fus, 0.04), ca), an); d = consuma(d, p, 0.010, 2.8, 180, 0.0) + 0.005 * (rumore(p, 13.0, 181) - 0.5); t = np.minimum(d, lu); return np.maximum(t, -y - 0.22), {"gemma": np.where(lu < d + 0.003, 1.0, 0.0), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    FIAMME["suonatori_lanterna"] = [[0.0, 1.62, 0.0]]; return _scolpita(f, (-0.52, -0.24, -0.52), (0.52, 2.34, 0.52), 4200, 0.0125, 0.03, (0.02, 0.06, 0.16))


FORME = {**{"suonatore_" + c: (lambda c=c, s=s: _suonatore(c, s)) for c, s in (("ride", 11), ("conta", 21), ("dorme", 31), ("piange", 41))}, "suonatori_campana": grande, "suonatori_scheggia": scheggia, "suonatori_albero": albero, **{"suonatori_grappolo_%s" % "abc"[i]: (lambda i=i: grappolo(i)) for i in range(3)},
         **{"suonatori_gradino_%s" % "abcd"[i]: (lambda i=i: _gradino(i)) for i in range(4)}, **{"suonatori_cordolo_%s" % "abc"[i]: (lambda i=i: _cordolo(i)) for i in range(3)}, "suonatori_lanterna": lanterna}
if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
