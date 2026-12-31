#!/usr/bin/env python3
"""Le rocce del mondo, scolpite come le statue (statue.py): i pilastri di calcare della Selva e del Lago, i camini e l'arco della Distesa, le torri cadute
delle Vestigia, la parete delle cascate e le isole sospese del Lago, il tronco del grande albero, e i massi sparsi per terra dappertutto.
Le più grandi chiudono le mappe lontane, oltre il cerchio dove si cammina: si vedono controluce alla luna e danno la misura del luogo.

    python3 tools/effetti/rocce.py                                 scrive godot/modelli/rupi.glb e godot/dati/rupi.json (poi tools/banco/importa.sh)
    python3 tools/effetti/rocce.py --solo stelo_alto --foto cartella      l'anteprima di quelle dette

Nei colori dei vertici, come per le statue: R = luce nelle pieghe, G = 0 dove il materiale è un altro (il cappello duro dei camini, i tetti delle torri),
B = spigoli. La roccia la dipinge godot/shader/rupe.gdshader con le stesse texture del terreno. In rupi.json, per ogni forma, le «cenge»: dove un pino può stare
in piedi (x, y, z, grandezza); per il grande albero, le punte dei rami dove sta la chioma. Dove stanno nelle mappe lo decide `rupiMappa` in tools/godot/esporta.mjs.
Assi: y in alto, il piede a y = 0. Metri veri.
"""
import argparse, json, multiprocessing, os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, capsula, catena, curva, ellissoide, fondi, giro, scatola, scrivi_glb, togli  # noqa: E402
from statue import Pezzi, foto, leggi_glb, liscio, rumore, scolpisci  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "rupi.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "rupi.json")


# ------------------------------------------------------------------ attrezzi
def lastroni(p, misure, seme=0):
    """La roccia che si spacca: ogni punto appartiene al blocco più vicino. Rende un numero a caso per blocco (0-1) e quanto si è lontani dalla
    fessura che lo separa dal vicino (0 = nella fessura). `misure`: quanto sono grandi i blocchi lungo x, y, z."""
    q = p / V(*misure); i = np.floor(q).astype(np.int64)
    primo = np.full(len(p), 9.0); secondo = np.full(len(p), 9.0); chi = np.zeros(len(p))
    for a in (-1, 0, 1):
        for b in (-1, 0, 1):
            for c in (-1, 0, 1):
                g = i + (a, b, c)
                n = (g[:, 0] * 73856093) ^ (g[:, 1] * 19349663) ^ (g[:, 2] * 83492791) ^ (seme * 7919 + 13)
                n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF; n = n ^ (n >> 16)
                k = np.stack([n & 1023, (n >> 10) & 1023, (n >> 20) & 1023], 1) / 1023.0
                d = np.linalg.norm(g + 0.12 + 0.76 * k - q, axis=1)
                piu = d < primo
                secondo = np.where(piu, primo, np.minimum(secondo, d)); chi = np.where(piu, ((n >> 5) & 4095) / 4095.0, chi); primo = np.where(piu, d, primo)
    return chi, secondo - primo


# ------------------------------------------------------------------ la Selva e il Lago: pilastri di calcare
def _pilastro(p, piede, alto, r, seme, chino=(0.0, 0.0), lobi=1.0, gradini=5, zoccolo=0.42):
    """Un pilastro storto, spaccato in lastroni verticali: a ogni gradino perde un pezzo da una parte e lì resta una cengia, dove cresce il verde."""
    y = p[:, 1]; t = np.clip(y / alto, 0, 1.05); k = int(seme * 11)
    cx = piede[0] + chino[0] * t ** 1.5 + 0.10 * r * np.sin(t * 4.1 + seme)
    cz = piede[1] + chino[1] * t ** 1.5 + 0.10 * r * np.cos(t * 3.7 + seme * 1.7)
    dx, dz = p[:, 0] - cx, p[:, 2] - cz
    a = np.arctan2(dz, dx); q = np.hypot(dx, dz)
    prof = 1.06 + zoccolo * np.exp(-t * 7.5) - 0.10 * np.sin(np.pi * np.clip(t * 1.05, 0, 1))
    caso = np.random.default_rng(k)
    for g in range(gradini):
        yg = alto * (0.24 + 0.68 * (g + caso.uniform(0.1, 0.9)) / gradini); verso = caso.uniform(0, 2 * np.pi); quanto = caso.uniform(0.08, 0.20)
        lato = liscio(-0.35, 0.55, np.cos(a - verso))
        prof = prof - quanto * lato * liscio(yg - 0.9, yg + 0.9, y + 2.4 * (rumore(p, 0.21, k + g) - 0.5))
    lob = 1 + lobi * (0.15 * np.cos(2 * a + seme + 1.1 * t) + 0.09 * np.cos(3 * a + 2.1 * seme - 1.6 * t))
    d = q - r * prof * lob
    # la cima: due gobbe, una più bassa dell'altra
    cima = alto - 0.030 * r * (dx * np.cos(seme) + dz * np.sin(seme)) + 3.2 * (rumore(p, 0.17, k + 9) - 0.5)
    d = -fondi(-d, -(y - cima), 0.42 * r)
    # i lastroni: grandi e alti, poi più minuti; fra l'uno e l'altro una fessura
    chi, fess = lastroni(p, (3.6, 15.0, 3.6), k + 20)
    d = d + 1.55 * (chi - 0.5) + 0.45 * (1 - liscio(0.0, 0.14, fess))
    chi, fess = lastroni(p + 3.7, (1.5, 5.5, 1.5), k + 21)
    d = d + 0.46 * (chi - 0.5) + 0.09 * (1 - liscio(0.0, 0.16, fess))
    # i banchi: righe quasi orizzontali che rientrano appena
    s = rumore(np.stack([p[:, 0] * 0.05, y * 0.42 + 0.03 * p[:, 0], p[:, 2] * 0.05], 1), 1.0, k + 22)
    return d + 0.45 * (s - 0.5) + 0.22 * (rumore(p, 1.1, k + 23) - 0.5)


def _finisci(d, m=None):
    m = np.zeros(len(d)) if m is None else m
    return d, {"gemma": m, "rupe": np.zeros(len(d)), "resta": np.ones(len(d))}


def stelo_alto():
    f = lambda p: _finisci(np.maximum(fondi(_pilastro(p, (0, 0), 46, 6.6, 1.3, (2.6, -1.2)), _pilastro(p, (7.6, 3.4), 20, 3.9, 4.1, (1.2, 1.0), gradini=3), 0.9), -p[:, 1] - 2.0))
    return scolpisci(f, (-16, -3, -16), (20, 51, 18), 0.38)


def stelo_doppio():
    f = lambda p: _finisci(np.maximum(fondi(_pilastro(p, (-3.9, 0), 38, 5.3, 2.6, (-1.8, 1.0)), _pilastro(p, (5.0, 1.6), 28, 4.6, 5.4, (2.4, -0.6), gradini=4), 0.9), -p[:, 1] - 2.0))
    return scolpisci(f, (-18, -3, -15), (19, 43, 16), 0.36)


def stelo_largo():
    # basso e panciuto, con una grotta che lo passa da parte a parte
    def f(p):
        d = _pilastro(p, (0, 0), 25, 8.8, 3.7, (-1.5, 1.8), lobi=1.15, gradini=4)
        d = fondi(d, _pilastro(p, (-9.8, -3.0), 14.5, 4.4, 6.2, (-1.2, -0.6), gradini=2), 0.9)
        chi, _ = lastroni(p, (1.9, 2.6, 1.9), 81)
        d = togli(d, capsula(p, V(-3.0, 5.4, 16), V(1.6, 6.8, -16), 3.2, 3.8) + 1.5 * (chi - 0.5), 0.4)
        return _finisci(np.maximum(d, -p[:, 1] - 2.0))
    return scolpisci(f, (-21, -3, -18), (18, 30, 18), 0.34)


def stelo_ago():
    f = lambda p: _finisci(np.maximum(fondi(fondi(_pilastro(p, (0, 0), 34, 3.9, 7.7, (3.2, 1.4), zoccolo=0.8), _pilastro(p, (-4.8, 2.0), 22, 3.1, 8.8, (-1.4, 0.8), gradini=3), 0.8),
                                 _pilastro(p, (2.6, -5.2), 13, 3.3, 9.4, (0.6, -1.2), gradini=2), 0.8), -p[:, 1] - 2.0))
    return scolpisci(f, (-15, -3, -16), (14, 39, 13), 0.32)


# ------------------------------------------------------------------ il Lago: la parete delle cascate e le isole a testa in giù
def salto():
    # due spalle alte e in mezzo la gola: il torrente ha consumato il labbro (y = 21,4) e cade davanti, verso -z, su un letto di massi
    def f(p):
        d = _pilastro(p, (0, 5.6), 23.5, 6.6, 2.2, lobi=0.5, gradini=2, zoccolo=0.2)
        for piede, alto, r, seme, chino in (((-10.4, 2.6), 31, 6.0, 5.9, (0.9, 0.6)), ((10.2, 2.2), 27.5, 5.7, 7.1, (-0.6, 0.8)),
                                            ((-18.6, 5.6), 19.5, 5.0, 8.3, (-0.8, 0.5)), ((18.2, 5.2), 21, 5.2, 9.9, (0.8, 0.6))):
            d = fondi(d, _pilastro(p, piede, alto, r, seme, chino, gradini=3), 1.1)
        d = togli(d, capsula(p, V(0.2, 23.2, -4), V(-0.4, 24.0, 16), 2.1, 2.7), 0.6)
        d = togli(d, ellissoide(p, (0, 7.5, -2.0), (3.4, 9.5, 2.6)), 0.9)
        for c, m, seme in (((-4.6, 0.2, -4.4), (2.3, 1.5, 1.8), 3), ((3.9, 0.1, -5.0), (2.0, 1.2, 1.7), 5), ((0.6, -0.1, -3.6), (1.6, 0.8, 1.2), 8),
                           ((-8.6, 0.0, -5.2), (1.7, 1.0, 1.4), 9), ((8.4, 0.2, -5.0), (2.2, 1.7, 1.7), 12)):
            d = np.minimum(d, _masso(p - V(*c), m, 8, seme))
        return _finisci(np.maximum(d, -p[:, 1] - 2.0))
    return scolpisci(f, (-28, -3, -10), (28, 38, 16), 0.50)


def isola_sospesa():
    # una zolla di monte a testa in giù: sopra erba e pini, sotto la roccia che si assottiglia in punte
    def f(p):
        x, y, z = p.T
        a = np.arctan2(z, x); q = np.hypot(x, z); t = np.clip(-y / 15.5, 0, 1)
        lob = 1 + 0.15 * np.cos(2 * a + 0.7 + t) + 0.08 * np.cos(3 * a + 2) + 0.05 * np.cos(5 * a + 1)
        d = np.maximum((q - 7.6 * lob * (1 - t) ** 0.85 * (1 + 0.07 * np.cos(t * 13))) * 0.72, -y - 15.0)
        for cx, cz, r, giu in ((-3.9, 1.9, 2.5, 11.0), (3.5, -2.6, 2.7, 12.5), (2.0, 4.1, 2.1, 9.0), (-1.7, -4.6, 2.0, 8.0), (5.4, 1.6, 1.6, 6.5)):
            tt = np.clip(-y / giu, 0, 1)
            d = fondi(d, np.maximum((np.hypot(x - cx * (1 - 0.25 * tt), z - cz * (1 - 0.25 * tt)) - r * (1 - tt) ** 0.7) * 0.75, -y - giu), 0.7)
        sopra = y - 0.9 * (rumore(p, 0.22, 3) - 0.3) - 1.5 * np.exp(-((x + 2.2) ** 2 + (z - 1.2) ** 2) / 8.0)
        d = -fondi(-d, -sopra, 1.0)
        giu = liscio(0.4, -1.6, y)
        chi, fess = lastroni(p, (2.1, 5.5, 2.1), 61)
        d = d + giu * (1.15 * (chi - 0.5) + 0.34 * (1 - liscio(0.0, 0.14, fess)))
        chi, fess = lastroni(p + 2.3, (0.95, 2.2, 0.95), 62)
        d = d + giu * (0.34 * (chi - 0.5) + 0.07 * (1 - liscio(0.0, 0.16, fess))) + 0.16 * (rumore(p, 1.4, 63) - 0.5)
        return _finisci(d)
    return scolpisci(f, (-11, -17, -11), (11, 4, 11), 0.26)


def _rami():
    """I rami del grande albero: [punti, raggi]. Le punte sono i posti della chioma."""
    caso = np.random.default_rng(12); esce = []
    for k in range(9):
        a = 2 * np.pi * k / 9 + caso.uniform(-0.18, 0.18); d = caso.uniform(7.4, 10.4); y0 = 5.4 if k % 2 else 8.0
        su = caso.uniform(9.2, 10.8) if k % 2 else caso.uniform(11.4, 13.6)
        s, c = np.sin(a), np.cos(a); g = caso.uniform(-0.9, 0.9)
        mezzo = (d * 0.46 * s + g * c, y0 + 0.55 * (su - y0) - 0.5, d * 0.46 * c - g * s)
        esce.append(([(0.3 * s, y0 - 1.3, 0.3 * c), (d * 0.24 * s, y0 + 0.5, d * 0.24 * c), mezzo], [0.98, 0.66, 0.40]))
        for f, l, h in ((-0.34, 1.0, su), (0.40, 0.88, su - caso.uniform(0.6, 1.8))):              # la forcella
            s2, c2 = np.sin(a + f), np.cos(a + f)
            esce.append(([mezzo, (0.5 * (mezzo[0] + d * l * s2) + 0.3 * c2, 0.5 * (mezzo[1] + h) + 0.45, 0.5 * (mezzo[2] + d * l * c2) - 0.3 * s2), (d * l * s2, h, d * l * c2)],
                         [0.36, 0.22, 0.09]))
    esce.append(([(0.3, 8.0, 0.1), (-0.2, 11.0, 0.5), (0.5, 13.2, -0.2), (0.2, 15.0, 0.3)], [1.0, 0.62, 0.34, 0.12]))
    return esce


def tronco_sacro():
    # il grande albero dell'isola del santuario: fusti attorcigliati, radici che camminano sul lastrico, un vuoto nel mezzo dove di notte c'è luce
    def f(p):
        y = p[:, 1]; d = np.full(len(p), 9.0)
        def presso(punti, raggi, largo):                        # solo i punti vicini: le catene sono tante
            q = np.array(punti); return ((p > q.min(0) - largo) & (p < q.max(0) + largo)).all(1)
        def piu(punti, raggi, k, n=4):
            pt, rg = curva([V(*u) for u in punti], raggi, n); m = presso(pt, rg, max(raggi) + 1.6)
            if m.any():
                d[m] = fondi(d[m], catena(p[m], pt, rg, 0.0), k)
        for k in range(6):                                       # i fusti
            pt, rg = [], []
            for h in np.linspace(-0.6, 9.4, 7):
                t = h / 9.4; a = 2 * np.pi * k / 6 + 2.0 * t + 0.25 * np.sin(5 * t + k); r = 1.55 * (1 - t) ** 1.6 + 0.62
                pt.append((np.sin(a) * r + 0.5 * np.sin(t * 3.0), h, np.cos(a) * r - 0.3 * np.sin(t * 4.0))); rg.append(0.95 - 0.30 * t + 0.35 * max(0.0, 0.25 - t))
            piu(pt, rg, 0.35, 3)
        for k in range(8):                                       # le radici
            a = 2 * np.pi * k / 8 + 0.3 + 0.22 * np.sin(k * 2.3); l = 5.0 + 1.5 * np.sin(k * 1.7) ** 2; s, c = np.sin(a), np.cos(a); g = 0.8 * np.sin(k * 3.1)
            piu([(1.5 * s, 1.9, 1.5 * c), (2.6 * s, 0.75, 2.6 * c), (0.62 * l * s + g * c, 0.34, 0.62 * l * c - g * s), (l * s + 1.6 * g * c, -0.25, l * c - 1.6 * g * s)], [0.85, 0.62, 0.42, 0.16], 0.45)
            piu([(0.55 * l * s + 0.6 * g * c, 0.36, 0.55 * l * c - 0.6 * g * s), (0.8 * l * s - 0.9 * c, 0.16, 0.8 * l * c + 0.9 * s), (0.98 * l * s - 1.7 * c, -0.22, 0.98 * l * c + 1.7 * s)], [0.34, 0.26, 0.12], 0.3)
        for pt, rg in _rami():
            piu(pt, rg, 0.45)
        cavo = ellissoide(p, (0.35, 2.7, -2.0), (0.62, 1.35, 1.5))
        gemma = (cavo < 0.10).astype(float)
        d = togli(d, cavo, 0.35)
        # la corteccia: solchi lunghi che salgono girando, nodi
        a = np.arctan2(p[:, 0], p[:, 2]); r = np.hypot(p[:, 0], p[:, 2])
        q = np.stack([np.cos(a - 0.22 * y) * 2.6, y * 0.16, np.sin(a - 0.22 * y) * 2.6], 1)
        solchi = np.abs(rumore(q, 1.9, 5) - 0.5) * 2
        d = d + 0.10 * (1 - liscio(0.0, 0.30, solchi)) * liscio(0.2, 1.2, r) - 0.10 * (rumore(p, 0.9, 6) - 0.5)
        return np.maximum(d, -y - 0.5), {"gemma": gemma, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci(f, (-12.5, -1, -12.5), (12.5, 16.5, 12.5), 0.155)


# ------------------------------------------------------------------ i massi sparsi per terra
def _masso(p, mezzo, tagli, seme, tondo=0.045):
    """Un masso spaccato a piani: un uovo di pietra tagliato da facce piatte, sfaldato a strati storti e smussato appena sugli spigoli."""
    m = V(*mezzo); lungo = float(m.max())
    d = (np.linalg.norm(p / m, axis=1) - 1.0) * float(m.min())
    caso = np.random.default_rng(seme * 101 + 7)
    for _ in range(tagli):
        n = caso.normal(size=3) * V(1.0, 0.8, 1.0); n[1] = abs(n[1]) - 0.05; n /= np.linalg.norm(n)
        d = -fondi(-d, -(p @ n - np.linalg.norm(m * n) * caso.uniform(0.60, 0.84)), tondo * lungo)
    # gli strati: storti tutti insieme, come erano nel monte da cui il masso è caduto; qualcuno s'è sfaldato
    g = caso.uniform(-0.35, 0.35, 2); q = p / lungo
    q = np.stack([q[:, 0], q[:, 1] + g[0] * q[:, 0] + g[1] * q[:, 2], q[:, 2]], 1)
    chi, fess = lastroni(q, (1.05, 0.36, 1.05), seme + 50)
    d = d + lungo * (0.17 * (chi - 0.35) + 0.018 * (1 - liscio(0.0, 0.10, fess)))
    chi, _ = lastroni(q + 3.1, (0.40, 0.17, 0.40), seme + 51)
    return d + 0.045 * lungo * (chi - 0.5) + 0.022 * lungo * (rumore(q, 3.6, seme) - 0.5)


def _massi(voci, seme):
    def f(p):
        d = np.full(len(p), 9.0)
        for c, m, g, s in voci:
            q = p - V(*c); cg, sg = np.cos(g), np.sin(g)
            d = np.minimum(d, _masso(np.stack([q[:, 0] * cg - q[:, 2] * sg, q[:, 1], q[:, 0] * sg + q[:, 2] * cg], 1), m, 9, s))
        return _finisci(np.maximum(d, -p[:, 1] - 0.45))
    return f


def masso_1():
    return scolpisci(_massi([((-0.15, 0.25, 0), (1.35, 1.05, 1.0), 0.2, 21), ((1.15, 0.05, 0.55), (0.55, 0.48, 0.5), 0.9, 22)], 1), (-2.3, -0.9, -1.8), (2.3, 2.0, 1.8), 0.095)


def masso_2():
    return scolpisci(_massi([((0, 0.55, 0), (0.95, 1.45, 0.85), 0.5, 23), ((0.75, 0.1, 0.55), (0.6, 0.62, 0.52), 0.1, 24)], 2), (-1.8, -0.9, -1.7), (2.0, 2.6, 1.8), 0.095)


def masso_3():
    return scolpisci(_massi([((-0.9, 0.15, 0.1), (1.0, 0.72, 0.85), 0.8, 25), ((0.75, 0.05, -0.2), (0.85, 0.6, 0.72), 0.2, 26), ((0.35, 0.0, 0.75), (0.48, 0.38, 0.42), 0.4, 27)], 3),
                     (-2.5, -0.9, -1.7), (2.2, 1.5, 1.8), 0.095)


# ------------------------------------------------------------------ la Distesa: camini di roccia e un arco
def _strati(y, seme, passo=0.62):
    """Quanto rientra ogni strato: le rocce tenere si consumano, le dure restano in fuori."""
    q = np.stack([y * 0, y * passo, y * 0 + seme], 1)
    return rumore(q, 1.0, int(seme * 3)) * 0.62 + rumore(q, 2.7, int(seme * 3) + 1) * 0.38


def _camino(p, piede, alto, r, seme, chino=(0.0, 0.0), cappello=1.55, collo=0.55):
    y = p[:, 1]; t = np.clip(y / alto, 0, 1)
    cx = piede[0] + chino[0] * t ** 1.3; cz = piede[1] + chino[1] * t ** 1.3
    dx, dz = p[:, 0] - cx, p[:, 2] - cz
    a = np.arctan2(dz, dx); q = np.hypot(dx, dz)
    lob = 1 + 0.12 * np.cos(2 * a + seme) + 0.08 * np.cos(3 * a + 1.7 * seme + t) + 0.05 * np.cos(5 * a - seme)
    st = _strati(y, seme)
    prof = (1.0 + 0.95 * np.exp(-t * 6.5)) * (1 - (1 - collo) * np.exp(-((t - 0.76) / 0.17) ** 2)) - 0.34 * (st - 0.5)
    c = np.stack([p[:, 0], y * 0.16, p[:, 2]], 1)
    solco = 1 - liscio(0.0, 0.15, np.abs(rumore(c, 0.55, int(seme * 9)) - 0.5))
    fusto = np.maximum(q - r * prof * lob + 0.40 * solco, y - alto * 0.93)
    # il cappello: una lastra di roccia dura, più larga del collo e mai dritta
    yc = alto * 0.93; storta = 0.10 * dx * np.cos(seme * 2) + 0.10 * dz * np.sin(seme * 2)
    spess = alto * 0.045 + 0.42
    orlo = r * cappello * (1 + 0.13 * np.cos(2 * a + seme * 1.9) + 0.09 * np.cos(4 * a + seme)) * (1 - 0.16 * liscio(0, spess, y - yc + storta))
    chi, fess = lastroni(p, (2.0, 1.5, 2.0), int(seme * 9) + 6)                  # la lastra è di più strati, spaccati
    lastra = -fondi(-(q - orlo + 0.55 * (chi - 0.5)), -(np.abs(y - yc + storta) - spess - 0.34 * (_strati(y, seme + 2, 1.9) - 0.5)), 0.22)
    lastra = lastra + 0.06 * (1 - liscio(0.0, 0.14, fess)) - 0.30 * (_strati(y - storta, seme + 4, 2.2) - 0.5) + 0.16 * (rumore(p, 1.3, int(seme * 9) + 2) - 0.5)
    chi, fess = lastroni(p, (1.25, 2.4, 1.25), int(seme * 9) + 7)
    fusto = fusto + 0.26 * (chi - 0.5) + 0.05 * (1 - liscio(0.0, 0.14, fess)) + 0.16 * (rumore(p, 2.1, int(seme * 9) + 4) - 0.5) - 0.42 * (_strati(y + 0.35 * dx * np.cos(seme) * 0.2, seme + 9, 1.5) - 0.5)
    return fusto, lastra


def _camini(p, quali, base=None):
    s = Pezzi()
    for q in quali:
        f, c = _camino(p, *q[:5], **(q[5] if len(q) > 5 else {}))
        s.piu(f, 0.9).piu(c, 0.12, 1.0)
    if base is not None:
        y = p[:, 1]; a = np.arctan2(p[:, 2], p[:, 0]); r = np.hypot(p[:, 0], p[:, 2])
        # il mucchio ai piedi: sassi caduti e sabbia
        chi, fess = lastroni(p, (1.5, 1.1, 1.5), 91)
        zolla = r - base * (1 + 0.20 * np.cos(2 * a + 1) + 0.14 * np.cos(3 * a)) + np.maximum(y, 0) * 2.1 + 1.5 * (chi - 0.5) + 0.35 * (1 - liscio(0.0, 0.2, fess))
        s.piu(np.maximum(zolla, y - 3.4), 0.5)
    d, m = s.fine()
    return np.maximum(d, -p[:, 1] - 1.2), {**m, "rupe": np.zeros(len(d))}


def camino_alto():
    return scolpisci(lambda p: _camini(p, [((0, 0), 19, 2.5, 1.7, (1.2, -0.5)), ((4.9, 1.8), 10.5, 1.8, 4.4, (0.7, 0.5))], 7.0), (-10, -2, -10), (11, 22, 11), 0.20)


def camino_gemelli():
    return scolpisci(lambda p: _camini(p, [((-2.6, 0), 14, 2.1, 2.9, (-0.9, 0.4)), ((2.9, 0.7), 11.6, 1.9, 6.1, (1.0, 0.2)), ((0.4, -4.2), 6.6, 1.5, 8.3, (0, -0.4))], 7.4), (-11, -2, -11), (11, 17, 10), 0.18)


def arco():
    # un ponte di arenaria: due piloni a strati e la volta più sottile da una parte, da cui passano il vento e la luna
    def f(p):
        x, y, z = p.T
        a = np.arctan2(y, x / 1.12)
        q = np.hypot(x / 1.12, y * 0.86) - 12.6
        grosso = 1.75 + 2.1 * np.abs(np.cos(a)) ** 2.0 + 0.9 * (x < 0) * np.abs(np.cos(a))
        st = _strati(y - 0.05 * x, 3.3, 0.55)
        volta = np.hypot(q / 1.05, z * 0.92 + 0.8 * np.sin(x * 0.17)) - grosso + 1.35 * (st - 0.45)
        volta = np.maximum(volta, -y - 2.5)
        s = Pezzi(); s.piu(volta)
        for sx, r in ((-1, 6.0), (1, 5.0)):                                    # gli zoccoli dei piloni, sepolti dal pietrisco
            c = np.hypot(x - sx * 14.0, z) - r + np.maximum(y, 0) * 1.35 + 1.0 * (st - 0.5)
            s.piu(np.maximum(c, y - 5.2), 1.0)
        # il cappello di roccia dura sopra la volta
        cap = np.maximum(np.abs(y - 16.6 - 0.07 * x) - 0.55, np.hypot(x / 2.7, z) - 2.9 + 0.9 * (rumore(p, 0.4, 33) - 0.5))
        s.piu(cap, 0.25, 1.0)
        d, m = s.fine()
        chi, fess = lastroni(p, (2.4, 3.4, 2.2), 41)
        d = d + 0.75 * (chi - 0.5) + 0.20 * (1 - liscio(0.0, 0.13, fess))
        chi, fess = lastroni(p + 5.1, (1.3, 1.0, 1.3), 42)
        d = d + 0.24 * (chi - 0.5) + 0.04 * (1 - liscio(0.0, 0.16, fess)) + 0.15 * (rumore(p, 1.9, 43) - 0.5) - 0.40 * (_strati(y - 0.05 * x, 7.0, 1.4) - 0.5)
        return np.maximum(d, -y - 1.6), {**m, "rupe": np.zeros(len(d))}
    return scolpisci(f, (-24, -3, -10), (23, 21, 10), 0.27)


def _tavolato(p, cx, cz, rx, rz, alto, seme):
    """Una mesa: pianta a lobi, strati duri che sporgono e teneri che rientrano, i fianchi quasi a picco che si allargano in basso, sopra una lastra scura che
    sporge. Rende il corpo, la lastra e quanto si è lontani dalla parete all'altezza del suolo."""
    x, y, z = p.T
    dx, dz = (x - cx) / rx, (z - cz) / rz
    a = np.arctan2(dz, dx); q = np.hypot(dx, dz); corto = min(rx, rz)
    lob = 1 + 0.085 * np.cos(2 * a + seme) + 0.075 * np.cos(3 * a + 1.9 * seme) + 0.05 * np.cos(5 * a - seme) + 0.045 * np.cos(9 * a + 2.3 * seme) + 0.03 * np.cos(14 * a - 1.3 * seme)
    st = _strati(y + 0.035 * (x - cx) * np.cos(seme) + 0.4 * np.sin(x * 0.23), 5.1, 0.40)
    t = np.clip(y / alto, 0, 1)
    prof = 1.0 + (0.26 * (1 - t) ** 1.4 * 6.0 + 2.1 * (0.5 - st)) / corto
    parete = (q - lob * prof) * corto * 0.86
    cima = y - alto - 1.3 * (rumore(p, 0.16, int(seme * 7)) - 0.5)
    corpo = np.maximum(parete, cima)
    orlo = (q - lob * (1.0 + 0.9 / corto)) * corto * 0.86
    lastra = np.maximum(orlo, np.abs(cima + 0.7) - 0.95 - 0.4 * (_strati(y, seme + 2, 1.7) - 0.5))
    return corpo, lastra, (q - lob * 1.0) * corto - 1.6


def bastione():
    # un gruppo di tavolati addossati, alti diversi, con un contrafforte staccato davanti e il pietrisco ai piedi. Guarda verso -z
    def f(p):
        s = Pezzi(); vicino = np.full(len(p), 99.0); y = p[:, 1]
        chi1, fess1 = lastroni(p, (3.2, 6.0, 3.2), 72); chi2, _ = lastroni(p + 4.4, (1.6, 0.95, 1.6), 73); chi3, fess3 = lastroni(p, (2.4, 1.5, 2.4), 75)
        for k, voce in enumerate(((1.0, 2.6, 13.6, 8.6, 25.0, 1.3), (-13.4, 3.4, 9.6, 7.6, 16.5, 4.2), (14.6, 2.8, 8.8, 7.2, 20.0, 2.7), (-4.6, -7.0, 2.7, 2.4, 12.5, 5.9))):
            corpo, lastra, w = _tavolato(p, *voce)
            corpo = corpo + 1.25 * (chi1 - 0.5) + 0.26 * (1 - liscio(0.0, 0.12, fess1)) + 0.32 * (chi2 - 0.5)
            s.piu(corpo, 0.5).piu(lastra + 0.9 * (chi3 - 0.5) + 0.14 * (1 - liscio(0.0, 0.12, fess3)), 0.12, 1.0)
            vicino = np.minimum(vicino, w)
        for c, m in (((5.4, 3.4, -5.4), (3.0, 2.6, 2.6)), ((-12.0, 6.6, -4.2), (2.4, 1.8, 2.2)), ((15.6, 9.6, -4.2), (2.2, 1.6, 2.0))):          # le nicchie del vento
            s.meno(ellissoide(p, c, m) + 0.5 * (chi1 - 0.5), 0.5)
        chi, fess = lastroni(p, (1.9, 1.3, 1.8), 76)
        falda = (y - 3.6 + 0.92 * np.maximum(vicino, -2.0) + 2.2 * (rumore(p, 0.12, 77) - 0.5)) * 0.78 + 1.35 * (chi - 0.5) + 0.3 * (1 - liscio(0.0, 0.18, fess))
        s.piu(falda, 0.5)
        d, m = s.fine()
        return np.maximum(d + 0.15 * (rumore(p, 1.5, 74) - 0.5), -y - 1.6), {**m, "rupe": np.zeros(len(d))}
    return scolpisci(f, (-31, -3, -18), (31, 29, 20), 0.42)


# ------------------------------------------------------------------ le Vestigia: torri e mura cadute
def _blocco(p, passo=1.05):
    """Il centro del blocco di pietra in cui si trova ogni punto: le brecce si aprono a blocchi interi, non a morsi."""
    fila = np.floor(p[:, 1] / passo); sf = (fila % 2) * 0.5
    q = np.stack([(np.floor(p[:, 0] / 1.9 + sf) + 0.5 - sf) * 1.9, (fila + 0.5) * passo, (np.floor(p[:, 2] / 1.9 + sf) + 0.5 - sf) * 1.9], 1)
    return q


def _corsi(p, d, passo=1.05, fondo=0.10, seme=0):
    """I corsi di pietra: fughe orizzontali e giunti sfalsati, che da lontano danno la misura."""
    y = p[:, 1]; fila = np.floor(y / passo)
    orizz = np.abs((y / passo) % 1 - 0.5) * passo
    lato = np.where(np.abs(p[:, 0]) > np.abs(p[:, 2]), p[:, 2], p[:, 0])
    vert = np.abs(((lato / 1.9 + (fila % 2) * 0.5) % 1) - 0.5) * 1.9
    fuga = np.maximum(liscio(passo * 0.5 - 0.17, passo * 0.5 - 0.05, orizz), liscio(0.95 - 0.16, 0.95 - 0.05, vert) * 0.8)
    pietra = rumore(np.stack([np.floor(lato / 1.9 + (fila % 2) * 0.5), fila, np.sign(p[:, 0] + p[:, 2] * 1.7)], 1) * 3.7, 1.0, seme)
    return d + fondo * fuga + 0.10 * (pietra - 0.5)


def torre_rotta():
    # una torre delle mura: pianta quadra che si stringe, due cornicioni con quel che resta delle gronde, la cima crollata da un lato
    def f(p):
        x, y, z = p.T
        largo = 5.6 - 0.055 * y + 1.1 * np.exp(-np.maximum(y, 0) / 2.6)
        fuori = np.maximum(np.abs(x), np.abs(z)) - largo
        fuori = np.maximum(fuori, (np.abs(x) + np.abs(z)) * 0.7071 - largo * 1.27)
        muro = _corsi(p, np.maximum(fuori, -(np.maximum(np.abs(x), np.abs(z)) - largo + 1.7)), seme=3)
        s = Pezzi(); s.piu(muro)
        for yy, sp in ((9.4, 0.85), (18.2, 0.75)):                              # i cornicioni, coi denti di legno sotto
            r = 5.6 - 0.055 * yy
            fascia = np.maximum(np.maximum(np.abs(x), np.abs(z)) - r - 0.75, np.abs(y - yy) - 0.42)
            s.piu(np.maximum(fascia, -(np.maximum(np.abs(x), np.abs(z)) - r + 1.5)), 0.08)
            denti = np.maximum(np.maximum(np.maximum(np.abs(x), np.abs(z)) - r - 0.55, np.abs(y - yy + 0.85) - 0.42), np.abs(((np.where(np.abs(x) > np.abs(z), z, x) / 1.55) % 1) - 0.5) * 1.55 - 0.34)
            s.piu(np.maximum(denti, -(np.maximum(np.abs(x), np.abs(z)) - r + 0.4)), 0.04)
            # la gronda: falda che scende e si rialza agli angoli, rimasta solo su due lati
            m = np.maximum(np.abs(x), np.abs(z)); angolo = np.minimum(np.abs(x), np.abs(z)) / np.maximum(m, 1e-6)
            falda = np.abs(y - (yy + 0.95 - 0.50 * (m - r) + 0.95 * angolo ** 5 * liscio(r, r + 2.6, m))) - 0.20
            falda = np.maximum(np.maximum(falda, m - r - 2.7), -(m - r + 0.4))
            tegole = 0.07 * np.cos(np.where(np.abs(x) > np.abs(z), z, x) * 2 * np.pi / 0.85)
            resta = (x * 0.8 + z * 0.55 + 3.2 * (rumore(p, 0.33, 14) - 0.5)) - 1.2 * sp
            s.piu(np.maximum(falda + tegole, -resta), 0.03, 1.0)
        # finestre alte e strette, una porta interrata
        for yy, h in ((13.6, 1.7), (22.4, 1.5)):
            for g in (0.0, 2.1, -2.1):
                q = np.maximum(np.minimum(np.abs(x - g), np.abs(z - g)) - 0.52, np.abs(y - yy) - h)
                s.meno(q, 0.08)
        s.meno(np.maximum(np.maximum(np.abs(x) - 1.5, y - 4.6), -z), 0.1)
        # il crollo: la cima taglia via un angolo intero, e una breccia scende lungo un lato
        b = 0.86 * _blocco(p) + 0.14 * p; n = rumore(b, 0.28, 21) * 0.6 + rumore(b, 0.8, 22) * 0.4
        crollo = (b[:, 1] - 26.0) + 0.95 * (b[:, 0] * 0.62 + b[:, 2] * 0.80) + 6.0 * (n - 0.5)
        s.meno(-crollo * 0.6, 0.05)
        s.meno((ellissoide(b, (-5.4, 20.5, -2.6), (3.2, 6.2, 3.4)) + 1.8 * (n - 0.5)) * 0.7, 0.05)
        # il mucchio di pietre ai piedi
        chi, fess = lastroni(p, (1.5, 1.0, 1.4), 23)
        mucchio = np.hypot(x - 4.2, z - 4.8) - 7.4 + np.maximum(y, 0) * 1.7 + 1.9 * (chi - 0.5) + 0.4 * (1 - liscio(0.0, 0.2, fess))
        s.piu(np.maximum(mucchio, y - 4.6), 0.1)
        d, m = s.fine()
        return np.maximum(d + 0.10 * (rumore(p, 1.4, 25) - 0.5), -y - 1.2), {**m, "rupe": np.zeros(len(d))}
    return scolpisci(f, (-14, -2, -14), (16, 37, 16), 0.255)


def mura_rotte():
    # un tratto di mura lungo trentaquattro metri, coi merli, che finisce in una frana
    def f(p):
        x, y, z = p.T
        alto = 11.5; mezzo = 2.2 + 0.09 * np.maximum(alto - y, 0)
        muro = _corsi(p, np.maximum(np.abs(z) - mezzo, y - alto), seme=5)
        s = Pezzi(); s.piu(muro)
        s.piu(np.maximum(np.abs(z) - 2.75, np.abs(y - alto + 0.35) - 0.35), 0.06)
        merli = np.maximum(np.maximum(np.abs(np.abs(z) - 2.25) - 0.42, np.abs(y - alto - 0.75) - 0.95), np.abs(((x / 2.3) % 1) - 0.5) * 2.3 - 0.72)
        s.piu(merli, 0.04)
        for cx in (-8.2, 5.4):                                                  # i contrafforti
            s.piu(_corsi(p, np.maximum(np.maximum(np.abs(x - cx) - 1.6, np.abs(z) - mezzo - 1.0 - 0.05 * np.maximum(alto - y, 0)), y - alto + 1.6), seme=6), 0.06)
        s.meno(np.maximum(np.maximum(np.abs(x + 1.4) - 1.9, y - 5.4 + 0.5 * np.abs(x + 1.4)), -9 * np.ones(len(x))), 0.12)      # un passaggio
        b = 0.86 * _blocco(p) + 0.14 * p; n = rumore(b, 0.30, 31) * 0.6 + rumore(b, 0.85, 32) * 0.4
        s.meno(-0.6 * (b[:, 1] - 13.6 + 0.085 * np.maximum(b[:, 0] - 1.0, 0) ** 1.75 + 0.05 * np.maximum(-b[:, 0] - 9.0, 0) ** 2.1 + 5.0 * (n - 0.5)), 0.05)
        s.d = np.maximum(s.d, 0.7 * (np.abs(b[:, 0]) - 16.6 + 1.6 * (n - 0.5)))
        for cx, cz, r, h in ((12.5, 3.4, 6.0, 3.4), (-13.0, -3.2, 5.0, 2.8), (4.0, -4.4, 4.2, 2.2)):
            chi, fess = lastroni(p, (1.5, 1.0, 1.4), 33)
            m = np.hypot(x - cx, z - cz) - r + np.maximum(y, 0) * 1.7 + 1.9 * (chi - 0.5) + 0.4 * (1 - liscio(0.0, 0.2, fess))
            s.piu(np.maximum(m, y - h), 0.1)
        d, m = s.fine()
        return np.maximum(d + 0.10 * (rumore(p, 1.5, 35) - 0.5), -y - 1.2), {**m, "rupe": np.zeros(len(d))}
    return scolpisci(f, (-21, -2, -12), (21, 15, 12), 0.20)


FORME = {"stelo_alto": stelo_alto, "stelo_doppio": stelo_doppio, "stelo_largo": stelo_largo, "stelo_ago": stelo_ago,
         "camino_alto": camino_alto, "camino_gemelli": camino_gemelli, "arco": arco, "bastione": bastione, "torre_rotta": torre_rotta, "mura_rotte": mura_rotte,
         "salto": salto, "isola_sospesa": isola_sospesa, "tronco_sacro": tronco_sacro, "masso_1": masso_1, "masso_2": masso_2, "masso_3": masso_3}
CON_PINI = {"stelo_": {}, "salto": {"quante": 14}, "isola_sospesa": {"quante": 5, "lontane": 3.0, "da": -0.8}}


def cenge(forma, quante=16, lontane=2.3, seme=7, da=None):
    """Dove può stare in piedi un pino: pianeggiante, in alto, lontano dagli altri; i più grandi in cima."""
    p, n, c, _ = forma[:4]
    alto = p[:, 1].max()
    buoni = np.where((n[:, 1] > 0.80) & (p[:, 1] > (alto * 0.30 if da is None else da)) & (c[:, 0] > 0.55))[0]
    np.random.default_rng(seme).shuffle(buoni)
    buoni = buoni[np.argsort(-(p[buoni, 1] > alto * 0.86).astype(int), kind="stable")]
    presi = []
    for i in buoni:
        if all(np.linalg.norm(p[i] - p[j]) > lontane for j in presi):
            presi.append(i)
            if len(presi) >= quante:
                break
    return [[round(float(v), 2) for v in p[i]] + [round(0.62 + 0.38 * float(p[i, 1] / alto) + 0.12 * ((i * 7919) % 100) / 100, 2)] for i in presi]


def posti(nome, forma):
    if nome == "tronco_sacro":                                                  # le chiome: in punta a ogni ramo e a due terzi
        rami = _rami()
        return [[round(float(v), 2) for v in pt[i]] + [g] for pt, rg in rami if rg[-1] < 0.2 for i, g in ((-1, 1.0), (-2, 0.8))]
    return next((cenge(forma, **v) for k, v in CON_PINI.items() if nome.startswith(k)), [])


def piede(forma):
    """Quanto è largo (raggio) dove tocca terra: serve a posarla e a non metterne due una sull'altra."""
    p = forma[0]; giu = p[(p[:, 1] > -0.5) & (p[:, 1] < 2.0)]
    return round(float(np.percentile(np.hypot(giu[:, 0], giu[:, 2]), 92)), 2)


def intera(forma, minimo=0.03):
    """Toglie i pezzetti rimasti in aria: si tengono solo le parti con almeno `minimo` dei vertici."""
    p, n, c, f = forma[:4]
    chi = np.arange(len(p))
    while True:                                                                 # ogni vertice prende il numero più basso fra quelli a cui è unito
        m = chi[f].min(1); nuovo = chi.copy()
        for k in range(3):
            np.minimum.at(nuovo, f[:, k], m)
        nuovo = nuovo[nuovo]
        if (nuovo == chi).all():
            break
        chi = nuovo
    quali, quanti = np.unique(chi, return_counts=True)
    tiene = np.isin(chi, quali[quanti >= minimo * len(p)])
    dove = np.cumsum(tiene) - 1
    return p[tiene], n[tiene], c[tiene], dove[f[tiene[f[:, 0]]]]


def _una(chi):
    nome, dove = chi
    forma = intera(FORME[nome]())
    print("%-16s %6d vertici %6d triangoli" % (nome, len(forma[0]), len(forma[3])), flush=True)
    if dove:
        foto(dove, nome, forma, pietra=(150, 150, 142))
    return forma


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--insieme", type=int, default=2)
    a.add_argument("--dentro", action="store_true", help="con --solo: rifà quelle dette dentro il file che c'è già")
    o = a.parse_args()
    nomi = [x for x in o.solo.split(",") if x] or list(FORME)
    with multiprocessing.Pool(max(1, o.insieme)) as squadra:
        fatte = dict(zip(nomi, squadra.map(_una, [(n, o.foto) for n in nomi], chunksize=1)))
    if o.solo and not o.dentro:
        return
    if o.dentro:
        vecchie = leggi_glb(USCITA); vecchie.update(fatte); fatte = {n: vecchie[n] for n in FORME if n in vecchie}
    scrivi_glb(USCITA, fatte)
    with open(DATI, "w") as fh:
        json.dump({n: {"alto": round(float(f[0][:, 1].max()), 2), "largo": piede(f), "cenge": posti(n, f)} for n, f in fatte.items()}, fh, separators=(",", ":"))
    print("scritti", os.path.normpath(USCITA), os.path.getsize(USCITA) // 1024, "KB e", os.path.normpath(DATI))


if __name__ == "__main__":
    main()
