#!/usr/bin/env python3
"""Il Tempio dei Giuramenti Infranti (Blocco 36): il tetto lo reggevano le mani di chi aveva giurato. Ogni colonna è un braccio di pietra alzato, con la manica rimboccata e un bracciale suo; in cima la mano, larga un metro e
mezzo, tiene l'architrave sul palmo. Qualcuno ha abbassato la mano, e il tetto è venuto giù.

    python3 tools/effetti/luogo_tempio.py --solo tempio_regge --tieni CARTELLA --foto CARTELLA [--rifai]        # poi --dentro, e tools/banco/importa.sh   (GROSSO=2: passo doppio, per le prove)

Metri veri, y in alto, il piede nell'origine. Le dita vanno verso +z: chi monta la colonna gira la forma perché dalla sala si vedano stringere l'orlo della trave. Colori dei vertici: G = 0 dove la pietra è lustra (il
bracciale), A = 0 sul plinto e sui sassi.
"""
import os, sys
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from oggetti import *  # noqa: F401,F403,E402
from oggetti import _sassi_ai_piedi, _spacco, _verso, principale  # noqa: E402
from scolpisci import palmo  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "luogo_tempio.glb"); DATI = os.path.join(QUI, "..", "..", "godot", "dati", "luogo_tempio.json")
GROSSO = float(os.environ.get("GROSSO", "1"))

K = 1.68                                       # quanto è grande la mano (quella di scolpisci.py è larga 0,9)
PALMO = V(0.0, 7.60, 0.0)                      # il mezzo del palmo: la trave poggia a 7,83
# le tre mani: quella che stringe l'orlo della trave, quella rimasta aperta a reggere niente, quella che sta cedendo
STRINGE = palmo(True, ((6, 62, 34), (4, 70, 32), (6, 66, 36), (10, 58, 40)), -4.0, [(-0.27, 0.05, -0.30), (-0.56, 0.07, -0.06), (-0.80, 0.08, 0.08), (-0.96, 0.17, 0.20)])
APERTA = palmo(True, ((8, 20, 16), (4, 15, 12), (8, 19, 14), (13, 26, 20)), -2.0, [(-0.27, 0.05, -0.30), (-0.54, 0.13, -0.06), (-0.72, 0.21, 0.16), (-0.79, 0.30, 0.34)])
CHIUSA = palmo(True, ((14, 58, 40), (22, 62, 44), (26, 66, 46), (30, 64, 48)), 2.0, [(-0.27, 0.05, -0.30), (-0.50, 0.24, -0.08), (-0.55, 0.42, 0.12), (-0.46, 0.55, 0.30)])
GIURA = palmo(True, ((0, 5, 4), (0, 3, 3), (66, 84, 62), (70, 84, 60)), -3.0, [(-0.27, 0.05, -0.30), (-0.42, 0.20, 0.02), (-0.24, 0.40, 0.26), (0.06, 0.46, 0.34)])          # due dita alzate, le altre due tenute dal pollice
asse_z = lambda y: -0.10 - 0.62 * liscio(0.4, 6.6, y)          # il braccio s'inclina indietro: il peso sta sul palmo, non sul polso


def _bracciale(p, y0, alto, r, quale):
    """La fascia al polso, con due cordoni e il fregio: onde (0), nodi intrecciati (1), scaglie (2), occhi (3). Rende la distanza."""
    x, y, z = p.T; a = np.arctan2(x, z - asse_z(y)); d = np.hypot(np.hypot(x, (z - asse_z(y)) / 1.10) - r, np.maximum(np.abs(y - y0) - alto / 2, 0)) - 0.050; t = (y - y0) / alto; g = a / (2 * np.pi)
    if quale == 0: f = np.cos(2 * np.pi * (g * 9 + 0.32 * np.sin(np.pi * t * 2.0))) * liscio(0.46, 0.34, np.abs(t))
    elif quale == 1: u = g * 8; f = np.maximum(liscio(0.17, 0.08, np.abs(t - 0.27 * np.sin(2 * np.pi * u))), liscio(0.17, 0.08, np.abs(t + 0.27 * np.sin(2 * np.pi * u)))) * 2 - 1
    elif quale == 2: u = g * 14 + 0.5 * np.floor(t * 3.0 + 1.5); w = t * 3.0 + 1.5; f = 2 * liscio(1.0, 0.1, (w % 1.0) + 1.1 * (2 * np.abs(u % 1 - 0.5)) ** 2 * 0.6) - 1
    else: u = (g * 6) % 1 - 0.5; q = np.hypot(u * 2.1, t * 1.9); f = np.maximum(np.where(np.abs(np.abs(t) * 1.7 - 0.62 * np.cos(np.clip(u * 3.1, -1.5, 1.5))) < 0.10, 1.0, -1.0), liscio(0.26, 0.18, q) * 2 - 1)
    d = d - 0.024 * f
    for s in (-1, 1):
        d = np.minimum(d, np.hypot(np.hypot(x, (z - asse_z(y)) / 1.10) - r - 0.035, y - y0 - s * alto * 0.60) - 0.052 - 0.010 * np.cos(a * 34 + s))
    return d


def _pelle(p, quale):
    """L'avambraccio: muscolo, polso schiacciato, i due tendini che tirano dalla parte del palmo (-z), le vene, l'osso del polso; al gomito la manica rimboccata, che scende sul plinto a pieghe grosse."""
    x, y, z = p.T; w = p - np.stack([0 * y, 0 * y, asse_z(y)], 1)
    d = catena(w, [(0, 1.6, 0), (0.02, 2.7, 0), (0.05, 3.5, 0.02), (0.02, 4.6, 0.0), (0, 5.7, 0), (0, 6.45, -0.01)], [0.64, 0.72, 0.75, 0.63, 0.500, 0.465], 0.20, (0.98, 1, 1.12))
    d = fondi(d, ellissoide(w, (0.36, 3.25, 0.18), (0.36, 1.05, 0.40), giro(2, 6)), 0.14); d = fondi(d, ellissoide(w, (-0.33, 3.35, -0.10), (0.34, 1.15, 0.42), giro(2, -5)), 0.14)
    for s, r in ((-0.115, 0.066), (0.085, 0.058)):                                          # i tendini
        d = fondi(d, capsula(w, V(s * 1.5, 4.3, -0.500), V(s, 6.62, -0.405), r * 0.80, r * 1.1), 0.070)
    d = fondi(d, np.linalg.norm(w - V(0.42, 6.28, 0.12), axis=1) - 0.150, 0.10)              # l'osso del polso
    for vena in ([(0.32, 2.9, 0.60), (0.13, 3.9, 0.66), (0.22, 4.7, 0.55), (0.02, 5.6, 0.485), (0.10, 6.3, 0.44)], [(0.13, 3.9, 0.66), (-0.22, 4.5, 0.55), (-0.25, 5.3, 0.42), (-0.13, 6.0, 0.42)]):
        d = fondi(d, catena(w, *curva(vena, [0.030, 0.040, 0.036, 0.034, 0.030][:len(vena)]), 0.01), 0.035)
    for k in range(3):                                                                       # le pieghe della pelle dove il polso si piega indietro
        d = togli(d, np.hypot(np.maximum(np.abs(x) - 0.30 + 0.04 * k, 0), np.hypot(y - 6.40 - 0.13 * k - 0.16 * x * x, z - asse_z(y) - 0.51)) - 0.024, 0.032)
    return d


def _manica(p, seme, alta=2.62):
    x, y, z = p.T; zz = z - asse_z(y); a = np.arctan2(x, zz); r = np.hypot(x, zz / 1.06); t = np.clip(y / alta, 0, 1.2); m = rumore(np.stack([np.sin(a) * 1.2, y * 0.5, np.cos(a) * 1.2], 1), 1.0, seme)
    pieghe = 1.15 - 1.9 * np.abs(np.sin(a * 3.5 + 0.8 * np.sin(y * 1.1 + seme) + 1.8 * m)) ** 0.75 + 0.45 * np.cos(a * 12 + 2.1 * np.sin(y * 0.9 + 1) + 2.0 * m + seme); giu = np.clip(1.0 - t, 0, 1)
    cade = r - (0.80 + 0.20 * giu ** 1.4 + 0.072 * pieghe * (0.45 + 0.8 * giu) + 0.10 * liscio(0.34, 0.02, y) * (0.6 + 0.4 * pieghe)); d = np.maximum(cade * 0.86, np.maximum(y - alta, -y - 0.4))
    onda = alta + 0.05 * np.sin(a * 2 + seme); ro = np.hypot(r - 0.83, (y - onda) * 0.88) - 0.180 - 0.030 * np.cos(a * 9 + (y - onda) * 13 + 2.4 * m)                       # il rotolo della manica rimboccata
    r2 = np.hypot(r - 0.80, (y - onda - 0.27) * 0.95) - 0.115 - 0.020 * np.cos(a * 11 - (y - onda) * 15 + 1.0 + 2 * m); return fondi(fondi(d, ro, 0.050), r2, 0.028)


def _plinto(p, seme, lato=1.16):
    x, y, z = p.T; q = np.maximum(np.maximum(np.abs(x), np.abs(z)), (np.abs(x) + np.abs(z)) * 0.735); d = np.maximum(q - lato, np.abs(y - 0.02) - 0.28); g = np.maximum(q - lato - 0.17, np.abs(y + 0.16) - 0.22); d = np.minimum(d, g) - 0.022
    f = np.arctan2(x, z) / (2 * np.pi) * 8 + 0.5; d = d + 0.018 * liscio(0.045, 0.0, np.abs(f - np.round(f))) * liscio(0.10, 0.30, y + 0.35)                                     # i conci
    return d + 0.05 * liscio(0.45, 0.9, rumore(p, 1.6, seme)) * liscio(lato - 0.30, lato + 0.1, q)


def _fine(p, pietra_, plinto, bracciale, seme, sassi=(), rotto=None):
    d = consuma(pietra_, p, 0.030, 1.5, seme, 0.02) + 0.010 * (rumore(p, 9.0, seme + 1) - 0.5); g = np.zeros(len(p))
    if rotto is not None: d = np.maximum(d, rotto)
    if bracciale is not None: b = bracciale if rotto is None else np.maximum(bracciale, rotto); g = np.where(b < d, 1.0, 0.0); d = fondi(d, b, 0.012)
    r = np.zeros(len(p))
    for x in ([] if plinto is None else [plinto]) + ([_sassi_ai_piedi(np.full(len(p), 9.0), p, sassi)] if sassi else []):
        r = np.where(x < d, 1.0, r); g = np.where(x < d, 0.0, g); d = np.minimum(d, x)
    return np.maximum(d, -p[:, 1] - 0.36), {"gemma": g, "rupe": r, "resta": np.ones(len(p))}


def _scolpita(f, mn, mx, triangoli, passo=0.033, largo=0.10):
    return scolpisci_fine(f, mn, mx, passo * GROSSO, triangoli, luce=(0.06, 0.20, 0.60), largo=largo, intera=300, peso_colori=0.55)


def _colonna(mano, quale, seme, dita_rotte=()):
    """Il braccio intero. `dita_rotte`: (quale dito, a che altezza y è spezzato)."""
    def f(p):
        a = _pelle(p, quale); h = mano((p - PALMO) / K) * K; polso = catena(p, [(0, 6.35, asse_z(6.35)), (0, 6.88, -0.86), (0, 7.24, -0.72), (0, 7.48, -0.44)], [0.460, 0.470, 0.440, 0.350], 0.10, (1, 1, 1.05)); a = fondi(a, polso, 0.12)
        for i, y0 in dita_rotte:
            x0 = (-0.345, -0.118, 0.112, 0.335)[i] * K; h = np.maximum(h, -np.maximum(np.maximum(np.abs(p[:, 0] - x0 - 0.12 * (i - 1.5) * np.clip(p[:, 2] - 0.7, 0, 1)) - 0.195, 0.86 - p[:, 2]), y0 - p[:, 1] + 0.14 * (rumore(p, 5.0, seme + i) - 0.5)))
        d = fondi(fondi(a, h, 0.14), _manica(p, seme), 0.030); return _fine(p, d, _plinto(p, seme), _bracciale(p, 5.18, 0.56, 0.580, quale), seme)
    return _scolpita(f, (-1.95, -0.40, -1.75), (1.75, 9.30, 2.60), 15000)


def _moncone(quota, seme, verso, sassi, triangoli):
    """Quel che resta di chi ha ceduto: spezzato a `quota`, di sbieco, coi blocchi ai piedi."""
    def f(p):
        return _fine(p, fondi(_pelle(p, 0), _manica(p, seme), 0.030), _plinto(p, seme), None, seme, sassi, _spacco(p, (0, quota, asse_z(quota)), verso, seme + 5, 0.42))
    return _scolpita(f, (-1.75, -0.40, -1.75), (1.75, quota + 1.0, 1.75), triangoli)


SASSI_ROTTI = [((1.35, 0.05, 0.75), (0.42, 0.30, 0.36), 31), ((-1.25, 0.0, 0.95), (0.34, 0.24, 0.30), 32), ((0.55, 0.0, 1.55), (0.28, 0.20, 0.34), 33), ((-1.45, 0.02, -0.60), (0.30, 0.22, 0.40), 34)]


# ------------------------------------------------------------------ a terra: distese lungo +z, la rottura verso l'origine; il mezzo della forma è il mezzo dell'ostacolo
def braccio_caduto():
    """Un tratto d'avambraccio col bracciale, lungo due metri e mezzo, mezzo affondato."""
    R = giro(0, 90) @ giro(1, 25)                                                             # il braccio disteso: la sua y va lungo +z
    def f(p):
        q = p - V(0, 0.42, 0); w = np.stack([q[:, 0], q[:, 2] + 5.0, -q[:, 1] + asse_z(q[:, 2] + 5.0)], 1); c, s = np.cos(0.5), np.sin(0.5); zz = w[:, 2] - asse_z(w[:, 1]); w = np.stack([w[:, 0] * c - zz * s, w[:, 1], w[:, 0] * s + zz * c + asse_z(w[:, 1])], 1)
        a = _pelle(w, 0); r1 = _spacco(p, (0, 0.4, 1.25), (0.15, 0.1, 1), 41, 0.34); r0 = _spacco(p, (0, 0.4, -1.20), (0.1, 0.2, -1), 43, 0.34); r = np.maximum(r0, r1); return _fine(p, a, None, _bracciale(w, 5.18, 0.56, 0.580, 0), 44, [((0.85, 0.0, 0.7), (0.30, 0.20, 0.26), 45), ((-0.80, 0.0, -0.5), (0.26, 0.18, 0.30), 46)], r)
    return _scolpita(f, (-1.35, -0.40, -1.75), (1.35, 1.45, 1.80), 6500, 0.028)


def _mano_a_terra(mano, base, gira, polso, seme, sassi, triangoli, scava=None, k=K):
    G = np.asarray(gira)
    def f(p):
        q = (p - V(*base)) @ G / k; d = fondi(mano(q), catena(q, [(0, -0.02, -0.34), (0, -0.10, -0.62), (0.02, -0.16, -1.05)], [0.275, 0.285, 0.310], 0.08, (1, 1.12, 1)), 0.08) * k
        for s in (-1, 1): d = fondi(d, capsula(q, V(0.05 * s, 0.17, -0.40), V(0.07 * s, 0.14, -1.0), 0.040, 0.034) * k, 0.05)
        if scava is not None: d = togli(d, scava(p), 0.05)
        taglio = _spacco(q, (0, 0, polso), (0.12, 0.15, -1), seme, 0.24) * k; return _fine(p, d, None, None, seme + 3, sassi, taglio)
    return f


def mano_di_fianco():
    """La mano di chi ha ceduto per primo: su un fianco, le dita chiuse a metà come se la trave ci fosse ancora."""
    f = _mano_a_terra(CHIUSA, (0, 0.62, -0.25), giro(2, 78) @ giro(0, -4), -0.72, 51, [((0.9, 0.0, -0.9), (0.34, 0.24, 0.30), 52), ((-0.75, 0.0, 1.0), (0.26, 0.18, 0.24), 53), ((0.55, 0.0, 1.35), (0.20, 0.14, 0.20), 54)], 9000)
    return _scolpita(f, (-1.75, -0.40, -2.0), (1.75, 2.2, 2.2), 9000, 0.028)


def mano_supina():
    """Quella caduta col palmo in su: nella conca si è fermata l'acqua piovana (il piano d'acqua lo mette chi la monta: POSATOI)."""
    G = giro(0, 7) @ giro(2, -5); base = V(0, 0.30, -0.25)
    f = _mano_a_terra(APERTA, base, G, -0.80, 61, [((1.05, 0.0, 0.2), (0.28, 0.20, 0.26), 62), ((-0.7, 0.0, -1.2), (0.30, 0.22, 0.26), 63)], 9000, lambda p: ellissoide(p, (0.04, 0.74, -0.32), (0.56, 0.26, 0.60)))
    POSATOI["tempio_mano_supina"] = [[0.04, 0.60, -0.32]]; return _scolpita(f, (-1.75, -0.40, -2.1), (1.60, 1.60, 2.35), 9000, 0.028)


# ------------------------------------------------------------------ il viale: due dita alzate, il giuramento. Qui le misure sono quelle vere (il braccio è fatto grande e poi stretto)
VIALE = 0.72


def _giura(quale, seme, rotte=(), quota=None, triangoli=12000):
    """`rotte`: le dita alzate che mancano, spezzate a quest'altezza (in mani). `quota`: il braccio spezzato lì."""
    base = V(0, 7.55, asse_z(6.6) + 0.02); G = giro(0, -90)                                   # le dita verso l'alto, il palmo verso +z
    def f(p0):
        p = p0 / VIALE; a = _pelle(p, quale); b = _bracciale(p, 5.18, 0.56, 0.580, quale); r = None
        if quota is None:
            q = (p - base) @ G / K; h = GIURA(q)
            for i, dove in rotte:
                x0 = (-0.345, -0.118)[i]; h = np.maximum(h, -np.maximum(np.abs(q[:, 0] - x0 + 0.13 * (1.6 - i) * np.clip(q[:, 2] - 0.4, 0, 1)) - 0.150, dove - q[:, 2] + 0.10 * (rumore(q, 6.0, seme + i) - 0.5)))
            a = fondi(fondi(a, catena(p, [(0, 6.2, asse_z(6.2)), (0, 6.95, asse_z(6.6))], [0.465, 0.450], 0.05, (1, 1, 1.12)), 0.1), h * K, 0.12)
        else:
            r = _spacco(p, (0, quota, asse_z(quota)), (0.4, 1, -0.2), seme + 5, 0.42)
        e, x = _fine(p, fondi(a, _manica(p, seme), 0.030), _plinto(p, seme), b if quota is None or quota > 5.6 else None, seme, (), r); return e * VIALE, x
    return _scolpita(f, V(-1.75, -0.36, -1.75) * VIALE, V(1.75, 10.1 if quota is None else quota + 1.0, 1.75) * VIALE, triangoli, 0.027)


def mano_del_viale():
    """La mano caduta del viale: ha perso proprio le due dita, che stanno lì accanto."""
    k = K * VIALE; G = giro(0, 6) @ giro(2, 28)
    def mano(q):
        h = GIURA(q)
        for i, dove in ((0, 0.60), (1, 0.66)):
            x0 = (-0.345, -0.118)[i]; h = np.maximum(h, -np.maximum(np.abs(q[:, 0] - x0 + 0.13 * (1.6 - i) * np.clip(q[:, 2] - 0.4, 0, 1)) - 0.150, dove - q[:, 2] + 0.10 * (rumore(q, 6.0, 71 + i) - 0.5)))
        return h
    g = _mano_a_terra(mano, (0, 0.34, -0.2), G, -0.70, 72, [((0.72, 0.0, -0.4), (0.24, 0.17, 0.22), 73)], 6500, None, k)
    def f(p):
        d, e = g(p)
        for a, b, r in (((-0.50, 0.10, 0.75), (-0.20, 0.13, 1.15), 0.130), ((0.30, 0.09, 0.95), (0.66, 0.10, 0.78), 0.120)):          # le due dita, spezzate, per terra
            x = np.maximum(capsula(p, V(*a), V(*b), r, r * 0.80), _spacco(p, a, V(*a) - V(*b), 75, 0.10)); e = {k_: np.where(x < d, {"resta": 1.0}.get(k_, 0.0), v) for k_, v in e.items()}; d = np.minimum(d, x)
        return np.maximum(d, -p[:, 1] - 0.3), e
    return _scolpita(f, (-1.2, -0.34, -1.5), (1.2, 1.3, 1.6), 7000, 0.022)


# ------------------------------------------------------------------ le travi: sui fianchi, uno per ogni braccio, i nomi di chi giurò. Qualcuno è stato scalpellato via
def _trave(p, lunga, alta, larga, seme, cancellati=()):
    """Distesa lungo x, il mezzo nell'origine. Tre fasce; su quella di mezzo le tavolette coi nomi (tacche, non lettere vere)."""
    x, y, z = p.T; az = np.abs(z); d = np.maximum(np.maximum(np.abs(y) - alta / 2, az - larga / 2), np.abs(x) - lunga / 2) - 0.010; d = np.maximum(d, (np.abs(y) - alta / 2 + az - larga / 2 + 0.075) * 0.7071)
    d = np.minimum(d, np.maximum(np.maximum(np.abs(np.abs(y) - alta * 0.40) - alta * 0.075, az - larga / 2 - 0.055), np.abs(x) - lunga / 2)); f = d - 0.0
    n = max(1, int(round(lunga / 1.55))); u = (x / lunga + 0.5) * n; i = np.clip(np.floor(u), 0, n - 1).astype(int); cx = (u - i - 0.5) * lunga / n; tav = np.maximum(np.maximum(np.abs(cx) - 0.52, np.abs(y) - alta * 0.265), np.abs(az - larga / 2) - 0.045) - 0.012; f = np.minimum(f, tav)
    caso = np.random.default_rng(seme); t = caso.random((n, 2, 6, 3)); l = (z > 0).astype(int); segni = np.full(len(p), 9.0)
    for k in range(6):                                                                        # sei colonnine di tacche per tavoletta
        a = t[i, l, k]; xx = -0.42 + 0.168 * k + 0.02 * (a[:, 0] - 0.5); vert = np.hypot(cx - xx, np.maximum(np.abs(y - 0.05 * (a[:, 1] - 0.5)) - alta * (0.09 + 0.09 * a[:, 1]), 0)) - 0.014
        for j, dy in enumerate((-0.55, 0.1, 0.6)):
            vert = np.minimum(vert, np.hypot(np.maximum(np.abs(cx - xx - 0.02 * (a[:, 2] - 0.5)) - 0.030 - 0.028 * ((a[:, 2] * (3 + j)) % 1), 0), y - alta * 0.20 * dy - 0.10 * (cx - xx) * (1 if a[0, 0] > 0.5 else -1)) - 0.012)
        segni = np.minimum(segni, vert)
    segni = np.maximum(segni, larga / 2 - 0.02 - az); via = np.isin(i * 2 + l, cancellati); f = np.where(via, f, togli(f, segni, 0.010))
    colpi = 0.050 * liscio(0.62, 0.30, np.abs((cx + 0.7 * y) * 6.5 % 1 - 0.5) * 2 + 0.35 * rumore(p, 4.0, seme)); f = np.where(via, np.maximum(f, np.maximum(az - larga / 2 - 0.045 + 0.055 + colpi * 0.6, f - 0.2) * 1.0), f); return f


def _trave_forma(lunga, alta, seme, tagli, triangoli, cancellati=(), passo=0.036):
    def f(p):
        d = _trave(p, lunga, alta, 1.5, seme, cancellati); r = np.full(len(p), -9.0)
        for q, v, m in tagli: r = np.maximum(r, _spacco(p, q, v, seme + int(q[0] * 3), m))
        d = np.maximum(consuma(d, p, 0.030, 1.3, seme, 0.05), r) + 0.008 * (rumore(p, 9.0, seme + 1) - 0.5); z = np.zeros(len(p)); return d, {"gemma": z, "rupe": z, "resta": z + 1}
    return _scolpita(f, (-lunga / 2 - 0.15, -alta / 2 - 0.15, -0.95), (lunga / 2 + 0.15, alta / 2 + 0.15, 0.95), triangoli, passo)


# ------------------------------------------------------------------ i muri: conci veri, uno per uno; dove il muro è crollato i conci mancano, e si vede lo scalino
def _conci(p, c_e, corso, lungo, spesso, seme, fuori=0.045):
    """Un muro lungo x di conci sfalsati, uno più lungo e uno più corto. `c_e(cx, cy, caso)`: quali ci sono ancora. Ogni punto guarda il suo concio e quelli attorno."""
    x, y, z = p.T; y = y + 0.13 * np.sin(y * 1.9 + seme); j0 = np.floor(y / corso); d = np.full(len(p), 9.0)
    for dj in (-1, 0, 1):
        j = j0 + dj; w = x + 0.30 * np.sin(x * 1.05 + j * 2.4 + seme); sf = 0.5 * np.mod(j, 2) + 0.16 * np.sin(j * 5.1 + seme); i0 = np.floor(w / lungo + sf)
        for di in (-1, 0, 1):
            i = i0 + di; h = np.modf(np.abs(np.sin(i * 12.9898 + j * 78.233 + seme) * 43758.5453))[0]; h2 = np.modf(h * 17.31)[0]; cx = (i - sf + 0.5) * lungo; cy = (j + 0.5) * corso; ok = (j >= -1) & c_e(cx, cy, h)
            q = np.stack([np.abs(w - cx) - lungo / 2 + 0.012, np.abs(y - cy) - corso / 2 + 0.010, np.abs(z) - spesso - fuori * (h - 0.5) * np.sign(z + 1e-9)], 1); t = (0.045 + 0.05 * h2)[:, None]; b = np.linalg.norm(np.maximum(q + t, 0), axis=1) + np.minimum((q + t).max(1), 0) - t[:, 0]
            d = np.minimum(d, np.where(ok, b, 9.0))
    return np.minimum(d, 1.0) * 0.85


def _lente(x, y, a, b):
    R = (a * a + b * b) / (2 * b); return np.maximum(np.hypot(x, y - (R - b)) - R, np.hypot(x, y + (R - b)) - R)


MANINA = palmo(True, ((0, 4, 3), (0, 3, 2), (0, 4, 3), (0, 6, 4)), -2.0)
OCCHIO = V(0.0, 5.55, 0.0)


def occhio():
    """Il muro di fondo: un occhio largo otto metri. Le palpebre sono conci a raggiera, l'iride è una ruota di mani aperte, la pupilla è una fessura che passa il muro da parte a parte. Il terzo di destra è crollato."""
    def resta(cx, cy, h):
        alto = np.interp(cx, [-11, -8.2, -7.4, -4.6, 0.6, 2.2, 3.4, 4.6, 6.6, 7.8, 9.2, 11], [9.7, 9.9, 9.0, 9.6, 9.4, 7.0, 4.6, 5.4, 5.2, 3.9, 3.2, 1.6]); return (cy < alto - 0.55 + 0.9 * (h - 0.5)) & (np.abs(cx) < 10.0)
    crollo = lambda p: _spacco(p, (2.15, 6.6, 0), (0.86, 0.51, 0.05), 91, 0.55)
    def f(p):
        x, y, z = p.T; dy = y - OCCHIO[1]; l = _lente(x, dy, 4.05, 1.95); m = _conci(p, resta, 0.95, 1.90, 0.62, 5)
        m = np.maximum(m, -(l - 0.86)); sopra = dy > 0; R = (4.05 ** 2 + 1.95 ** 2) / 3.9; th = np.arctan2(x, np.where(sopra, dy + R - 1.95, -(dy - R + 1.95))); u = th / 0.168 + np.where(sopra, 0.0, 0.5); giunto = np.abs(u - np.round(u)) * 0.168 * 5.6; k = np.round(u - 0.5)
        sp = 0.80 + 0.05 * np.sin(k * 2.7 + 3 * sopra) + 0.10 * liscio(0.80, 0.05, l); pal = np.maximum(np.maximum(l - 0.88, -l), np.abs(z) - sp) - 0.02 + 0.045 * liscio(0.05, 0.0, giunto); pal = np.maximum(pal, -(np.hypot(l, np.abs(z) - sp - 0.02) - 0.13))                                                     # le palpebre
        bianco = np.maximum(l + 0.02, np.abs(z) - 0.34 - 0.10 * liscio(0.0, 1.6, -l)); r = np.hypot(x, dy); iride = np.maximum(ellissoide(p, OCCHIO + V(0, 0, 0.30), (2.02, 2.02, 0.42)), l + 0.02); iride = np.maximum(iride, -(np.hypot(r - 1.90, z - 0.40) - 0.075))
        occ = fondi(bianco, iride, 0.05); vicino = (r < 2.2) & (z > 0.1); q = p[vicino]; mani = np.full(len(p), 9.0)
        if len(q):
            best = np.full(len(q), 9.0)
            for n in range(9):                                                                # la ruota di mani: le dita in fuori, il palmo verso chi guarda
                g = 2 * np.pi * (n + 0.5) / 9; rad = V(np.sin(g), np.cos(g), 0); lat = V(np.cos(g), -np.sin(g), 0); w = q - OCCHIO - V(0, 0, 0.62) - rad * 1.00; kk = 0.55; best = np.minimum(best, MANINA(np.stack([w @ lat, w[:, 2], w @ rad], 1) / kk) * kk)
            mani[vicino] = best
        occ = fondi(occ, np.maximum(mani, l + 0.02), 0.03); pup = ellissoide(p, OCCHIO, (0.26, 1.16, 3.0)); occ = togli(occ, pup, 0.03); lucido = (np.abs(pup) < 0.11).astype(float) * (np.abs(z) < 0.95)
        tutto = np.maximum(np.minimum(pal, occ), crollo(p)); d = np.minimum(m, tutto); d = consuma(d, p, 0.030, 1.2, 92, 0.04) + 0.010 * (rumore(p, 8.0, 93) - 0.5); s = _sassi_ai_piedi(np.full(len(p), 9.0), p, [((3.4, 0.05, 1.25), (0.62, 0.42, 0.50), 94), ((5.2, 0.0, 1.35), (0.48, 0.34, 0.42), 95), ((4.3, 0.0, 1.85), (0.36, 0.24, 0.34), 96), ((-6.8, 0.0, 1.05), (0.40, 0.26, 0.34), 97), ((8.6, 0.0, 1.15), (0.52, 0.34, 0.40), 98)])
        g = np.where((lucido > 0) & (np.abs(d - tutto) < 0.06) & (r < 1.5), 1.0, 0.0); return np.maximum(np.minimum(d, s), -y - 0.30), {"gemma": np.where(s < d, 0.0, g), "rupe": np.where(s < d, 1.0, 0.0), "resta": np.ones(len(p))}
    return _scolpita(f, (-11.6, -0.34, -1.15), (11.6, 10.6, 2.35), 30000, 0.052, 0.14)


def _muro_di_lato(lungo_, alti, seme, triangoli):
    """I resti di un muro di lato, lungo x: `alti` = quanto resta alto da un capo all'altro."""
    def f(p):
        d = _conci(p, lambda cx, cy, h: (np.abs(cx) < lungo_ / 2 - 0.55) & (cy < np.interp(cx / lungo_ + 0.5, np.linspace(0, 1, len(alti)), alti) - 0.35 + 0.8 * (h - 0.5)), 0.86, 1.55, 0.60, seme, 0.07); d = consuma(d, p, 0.030, 1.2, seme, 0.05) + 0.010 * (rumore(p, 8.0, seme) - 0.5)
        z = np.zeros(len(p)); return np.maximum(d, -p[:, 1] - 0.30), {"gemma": z, "rupe": z, "resta": z + 1}
    return _scolpita(f, (-lungo_ / 2 - 1, -0.34, -0.85), (lungo_ / 2 + 1, max(alti) + 0.8, 0.85), triangoli, 0.045)


# ------------------------------------------------------------------ per terra: le lastre della sala (tre metri e venti), la catena del rito, i blocchi sparsi
LASTRE = [[(-1.6, -1.6, 1.6, 1.6)], [(-1.6, -1.6, 0.25, 0.1), (0.25, -1.6, 1.6, 0.1), (-1.6, 0.1, -0.35, 1.6), (-0.35, 0.1, 1.6, 1.6)], [(-1.6, -1.6, -0.1, 1.6), (-0.1, -1.6, 1.6, -0.45), (-0.1, -0.45, 1.6, 1.6)], [(-1.6, -1.6, 1.6, -0.55), (-1.6, -0.55, 0.5, 1.6), (0.5, -0.55, 1.6, 1.6)]]


def _lastra(quale):
    caso = np.random.default_rng(300 + quale); storte = [(caso.uniform(-0.016, 0.016), caso.uniform(-0.016, 0.016), caso.uniform(-0.022, 0.012)) for _ in LASTRE[quale]]
    def f(p):
        x, y, z = p.T; d = np.full(len(p), 9.0)
        for (x0, z0, x1, z1), (a, b, c) in zip(LASTRE[quale], storte):
            cx, cz = (x0 + x1) / 2, (z0 + z1) / 2; q = np.stack([np.abs(x - cx) - (x1 - x0) / 2 + 0.022, np.abs(z - cz) - (z1 - z0) / 2 + 0.022, np.abs(y - a * (x - cx) - b * (z - cz) - c + 0.12) - 0.12], 1); t = 0.045; d = np.minimum(d, np.linalg.norm(np.maximum(q + t, 0), axis=1) + np.minimum((q + t).max(1), 0) - t)
        if quale == 0:                                                                        # la lastra grande si è spaccata di traverso, e un pezzo è sceso
            s = x * 0.55 + z * 0.84 - 0.25 + 0.30 * (rumore(p, 1.4, 311) - 0.5) + 0.06 * (rumore(p, 6.0, 312) - 0.5); d = np.maximum(d + 0.035 * (s > 0), -(np.abs(s) - 0.022))
        if quale == 2:                                                                        # a questa manca un angolo
            d = np.maximum(d, _spacco(p, (-1.05, 0, 1.05), (-0.7, 0.35, 0.7), 313, 0.22))
        d = d + 0.022 * liscio(0.35, 0.75, rumore(p * V(1, 0, 1), 0.9, 314 + quale)) * liscio(-0.10, 0.0, y) + 0.010 * (rumore(p, 7.0, 315) - 0.5); z_ = np.zeros(len(p)); return np.maximum(d, -y - 0.22), {"gemma": z_, "rupe": z_, "resta": z_ + 1}
    return _scolpita(f, (-1.66, -0.25, -1.66), (1.66, 0.14, 1.66), 700, 0.030, 0.05)


def _anello(ritto, rotto=False):
    """Un anello della catena, grosso come una coscia, lungo un metro e dieci lungo x: disteso (mezzo dentro la pietra) o ritto. Quello che sta sotto il pelo del pavimento è la parte che di notte fa luce."""
    def f(p):
        q = p if ritto else np.stack([p[:, 0], p[:, 2], -p[:, 1]], 1); x, y, z = q.T; a = np.maximum(np.abs(x) - 0.26, 0); d = np.hypot(np.hypot(a, y) - 0.285, z) - 0.108 - 0.012 * np.cos(np.arctan2(y, x) * 11)
        d = np.minimum(d, np.maximum(np.hypot(np.hypot(a, y) - 0.285, z) - 0.135, np.abs(x) - 0.075))                                                                              # la saldatura
        if rotto: d = np.maximum(d, -(np.abs(x - 0.18 + 0.10 * z) - 0.115 - 0.05 * (rumore(p, 9.0, 320) - 0.5) + 9 * (y < 0 if not ritto else y < 0)))
        d = consuma(d, p, 0.012, 3.5, 321, 0.0) + 0.006 * (rumore(p, 14.0, 322) - 0.5); return d, {"gemma": liscio(0.055, 0.015, p[:, 1]), "rupe": 0.10 + 0.40 * rumore(p, 2.6, 323), "resta": np.ones(len(p))}
    return _scolpita(f, (-0.75, -0.50, -0.60), (0.75, 0.50, 0.60), 620, 0.018, 0.05)


def _blocco(seme, mezzo):
    def f(p):
        d = scatola(p, (0, mezzo[1] * 0.72, 0), mezzo, 0.05, giro(2, 6 + seme % 9) @ giro(0, -5)); caso = np.random.default_rng(seme)
        for _ in range(5):
            n = _verso(caso.normal(size=3)); d = np.maximum(d, _spacco(p, V(0, mezzo[1] * 0.72, 0) + n * V(*mezzo) * caso.uniform(0.80, 1.05), n, seme + 1, 0.14))
        d = consuma(d, p, 0.02, 2.2, seme, 0.04) + 0.008 * (rumore(p, 11.0, seme) - 0.5); z = np.zeros(len(p)); return np.maximum(d, -p[:, 1] - 0.25), {"gemma": z, "rupe": z, "resta": z + 1}
    return _scolpita(f, (-mezzo[0] - 0.3, -0.28, -mezzo[2] - 0.3), (mezzo[0] + 0.3, mezzo[1] * 2 + 0.3, mezzo[2] + 0.3), 700, 0.026, 0.05)


def altare():
    """La pietra dove si giurava. Nel mezzo c'è l'impronta di una mano: non l'ha scolpita nessuno, l'hanno scavata quelli che ci hanno posato la loro. Sul davanti l'anello dov'era legata la catena."""
    mano = palmo(True, ((0, 4, 3), (0, 3, 2), (0, 4, 3), (0, 6, 4)), -2.0); k = 0.40; c = V(0.02, 1.235, 0.03)
    def f(p):
        x, y, z = p.T; b = scatola(p, (0, 0.56, 0), (1.24, 0.50, 0.62), 0.05); b = np.maximum(b, -(np.maximum(np.maximum(np.abs(x) - 0.95, np.abs(y - 0.60) - 0.27), 0.555 - z)))                                                               # il blocco, lo specchio scavato davanti
        for i in range(9):                                                                    # le file di tacche: i nomi
            b = np.minimum(b, np.maximum(np.maximum(np.abs(x + 0.80 - 0.20 * i) - 0.022, np.abs(y - 0.60) - 0.20 + 0.05 * (i % 3)), np.abs(z - 0.555) - 0.030)) if i % 4 != 2 else b
        s = scatola(p, (0, 0.05, 0), (1.52, 0.16, 0.86), 0.04); t = scatola(p, (0, 1.12, 0), (1.52, 0.115, 0.82), 0.05); t = t + 0.030 * liscio(0.75, 0.0, np.hypot(x * 0.8, z)) * liscio(1.05, 1.2, y)
        q = np.stack([x - c[0], -(y - c[1]), -(z - c[2] - 0.05)], 1) / k; im = mano(q * V(-1, 1, 1)) * k; t = togli(t, im, 0.022); an = np.hypot(np.hypot(x, y - 0.46) - 0.17, z - 0.70) - 0.042; d = np.minimum(np.minimum(b, s), np.minimum(t, an)); d = np.minimum(d, scatola(p, (0, 0.66, 0.63), (0.09, 0.07, 0.09), 0.02))
        d = np.maximum(d, _spacco(p, (1.40, 1.16, 0.66), (0.7, 0.3, 0.65), 331, 0.14)); d = consuma(d, p, 0.014, 2.4, 332, 0.02) + 0.006 * (rumore(p, 13.0, 333) - 0.5); g = np.where((im < 0.030) & (y > 1.08), 1.0, 0.0); return np.maximum(d, -y - 0.20), {"gemma": g, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    FIAMME["tempio_altare"] = [[round(float(v), 3) for v in c]]; POSATOI["tempio_altare"] = [[-1.18, 1.235, 0.42], [-0.86, 1.235, -0.40], [1.08, 1.235, -0.46], [0.72, 1.235, 0.50], [-1.25, 1.235, -0.18]]; return _scolpita(f, (-1.75, -0.24, -1.05), (1.75, 1.40, 1.05), 7000, 0.022, 0.06)


def base():
    """Il basamento del Giurato: due gradini di conci. Sopra, il segno di chi ci è stato in ginocchio così a lungo da affondare nella pietra, e la fessura della spada (si vedono solo quando lui si è alzato)."""
    T = 0.76
    def f(p):
        x, y, z = p.T; q = np.maximum(np.maximum(np.abs(x), np.abs(z)), (np.abs(x) + np.abs(z)) * 0.735); d = np.maximum(q - 2.62, np.abs(y - 0.24) - 0.52); g = np.maximum(q - 2.86, np.abs(y - 0.04) - 0.32); d = np.minimum(d, g) - 0.03
        lato = np.where(np.abs(x) > np.abs(z), z, x); riga = np.floor((y - 0.02) / 0.36); u = lato / 1.15 + 0.5 * (riga % 2); giunto = np.minimum(np.abs(u - np.round(u)) * 1.15, np.abs((y - 0.02) / 0.36 - np.round((y - 0.02) / 0.36)) * 0.36); d = d + 0.022 * liscio(0.05, 0.0, giunto) * liscio(T - 0.02, T - 0.10, y)
        su = liscio(T - 0.35, T - 0.05, y); r = np.minimum(np.abs(x / 1.30 - np.round(x / 1.30)) * 1.30, np.abs(z / 1.75 + 0.25 - np.round(z / 1.75 + 0.25)) * 1.75); d = d + 0.016 * liscio(0.045, 0.0, r) * su
        for c, m, a in (((-1.05, T + 0.03, 0.55), (0.52, 0.20, 0.62), 8), ((-1.35, T + 0.05, -0.85), (0.40, 0.17, 1.15), 6), ((1.30, T + 0.04, 0.95), (0.46, 0.17, 0.86), -8), ((0.10, T + 0.06, -0.95), (0.95, 0.14, 0.80), 0)): d = togli(d, ellissoide(p, c, m, giro(1, a)), 0.05)
        sp = scatola(p, (0, T, 2.2), (0.40, 0.44, 0.075), 0.02); d = togli(d, sp, 0.012); d = np.maximum(d, _spacco(p, (2.35, T, -1.75), (0.75, 0.55, -0.45), 421, 0.30)); d = consuma(d, p, 0.024, 1.7, 422, 0.05) + 0.009 * (rumore(p, 9.0, 423) - 0.5)
        d = np.minimum(d, 9.0); e = _sassi_ai_piedi(np.full(len(p), 9.0), p, [((2.95, 0.0, -1.65), (0.36, 0.24, 0.30), 424), ((2.55, 0.0, -2.35), (0.26, 0.18, 0.24), 425)]); g = np.where((sp < 0.035) & (y < T - 0.03), 1.0, 0.0)
        return np.maximum(np.minimum(d, e), -y - 0.25), {"gemma": np.where(e < d, 0.0, g), "rupe": np.where(e < d, 1.0, 0.0), "resta": np.ones(len(p))}
    return _scolpita(f, (-3.4, -0.28, -3.0), (3.5, 0.95, 3.0), 6500, 0.036, 0.08)


# ------------------------------------------------------------------ i bracieri del rito: due mani a coppa, e il fuoco ci sta dentro. I polsi li stringe un anello della catena
CONCA = palmo(True, ((16, 30, 24), (20, 34, 26), (24, 36, 28), (30, 38, 30)), 6.0, [(-0.27, 0.05, -0.30), (-0.50, 0.20, -0.06), (-0.60, 0.40, 0.16), (-0.58, 0.60, 0.32)])


def coppa():
    """Alta un metro e mezzo. Il mezzo della conca (dove brucia) è in FIAMME."""
    k = 0.66; quota = 1.16; FIAMME["tempio_coppa"] = [[0.0, 1.27, 0.05]]
    def f(p):
        d = np.full(len(p), 9.0)
        for s in (-1, 1):                                                                     # a sinistra la mano com'è (il pollice in fuori), a destra allo specchio
            G = giro(2, -20 * -s) @ giro(0, -12); q = (p - V(s * 0.262, quota, -0.02)) @ G / k; q = q * V(-s * -1.0 if s < 0 else -1.0, 1, 1); h = CONCA(q) * k
            b = catena(p, [(s * 0.235, 1.10, -0.29), (s * 0.225, 0.86, -0.37), (s * 0.245, 0.50, -0.36), (s * 0.275, 0.20, -0.33)], [0.155, 0.148, 0.185, 0.205], 0.05, (1, 1, 1.08)); b = fondi(b, capsula(p, V(s * 0.20, 0.80, -0.235), V(s * 0.215, 1.12, -0.17), 0.020, 0.028), 0.04)
            d = fondi(d, fondi(h, b, 0.06), 0.022)
        x, y, z = p.T; a = np.arctan2(x, z + 0.33); r = np.hypot(x / 1.42, z + 0.33); m = rumore(p, 1.6, 401); giu = np.clip(1 - y / 0.46, 0, 1.4); pieghe = 1.1 - 1.9 * np.abs(np.sin(a * 5.5 + 1.6 * m)) ** 0.75
        man = np.maximum(r - (0.345 + 0.15 * giu ** 1.3 + 0.024 * pieghe * (0.5 + giu)), np.maximum(y - 0.46, -y - 0.3)) * 0.8; ro = np.hypot(r - 0.355, (y - 0.46 - 0.02 * np.sin(2 * a)) * 0.9) - 0.062 - 0.012 * np.cos(a * 9 + (y - 0.46) * 30); d = fondi(d, fondi(man, ro, 0.02), 0.012)      # le maniche, tutt'una
        an = np.hypot(np.hypot(np.maximum(np.abs(x) - 0.235, 0), z + 0.365) - 0.232, y - 0.735 - 0.05 * x) - 0.052; d2 = np.minimum(d, an)                                      # l'anello che lega i due polsi
        d2 = consuma(d2, p, 0.010, 3.4, 402, 0.0) + 0.005 * (rumore(p, 16.0, 403) - 0.5); q = np.maximum(np.maximum(np.abs(x) * 0.80, np.abs(z + 0.15)), (np.abs(x) * 0.80 + np.abs(z + 0.15)) * 0.735); pl = np.maximum(q - 0.55, np.abs(y + 0.02) - 0.11) - 0.012; pl = np.minimum(pl, np.maximum(q - 0.64, np.abs(y + 0.14) - 0.12) - 0.012)
        g = np.where(np.abs(an) < 0.02, 1.0, 0.0) * np.where(an <= d + 1e-3, 1.0, 0.0); return np.maximum(np.minimum(d2, pl), -y - 0.26), {"gemma": np.where(pl < d2, 0.0, g), "rupe": np.where(pl < d2, 1.0, 0.0), "resta": np.ones(len(p))}
    return _scolpita(f, (-1.10, -0.28, -1.05), (1.10, 1.95, 1.15), 9000, 0.0165, 0.05)


FORME = {
    "tempio_coppa": coppa, "tempio_base": base,
    "tempio_regge": lambda: _colonna(STRINGE, 1, 11), "tempio_vuota": lambda: _colonna(APERTA, 3, 12), "tempio_cede": lambda: _colonna(STRINGE, 0, 13, ((1, 7.95), (2, 8.12))),
    "tempio_rotta_alta": lambda: _moncone(4.55, 21, (0.45, 1, 0.25), SASSI_ROTTI[:2], 8500), "tempio_rotta_media": lambda: _moncone(3.35, 22, (-0.35, 1, 0.3), SASSI_ROTTI[1:], 7500), "tempio_rotta_bassa": lambda: _moncone(1.95, 23, (0.25, 1, -0.45), SASSI_ROTTI, 6000),
    "tempio_braccio_caduto": braccio_caduto, "tempio_mano_di_fianco": mano_di_fianco, "tempio_mano_supina": mano_supina,
    "tempio_giura": lambda: _giura(2, 24), "tempio_giura_rotta": lambda: _giura(2, 25, quota=3.5, triangoli=6500), "tempio_giura_bassa": lambda: _giura(2, 26, quota=1.5, triangoli=4500), "tempio_mano_viale": mano_del_viale,
    "tempio_trave": lambda: _trave_forma(7.6, 0.85, 81, [((3.45, 0, 0), (1, 0.25, 0.2), 0.45)], 7000, (3, 5, 6)), "tempio_trave_lunga": lambda: _trave_forma(18.6, 0.95, 82, [((9.0, 0.2, 0), (1, 0.4, -0.2), 0.35), ((-9.05, -0.1, 0.3), (-1, 0.3, 0.3), 0.35)], 15000, (2, 7, 9, 12, 17, 20)),
    "tempio_occhio": occhio, "tempio_muro_a": lambda: _muro_di_lato(11.2, (5.6, 5.4, 4.3, 3.0, 1.4), 101, 9000), "tempio_muro_b": lambda: _muro_di_lato(5.6, (4.9, 3.6, 1.6), 102, 5500), "tempio_altare": altare,
    **{"tempio_lastra_%s" % "abcd"[i]: (lambda i=i: _lastra(i)) for i in range(4)}, "tempio_anello_a": lambda: _anello(False), "tempio_anello_b": lambda: _anello(True), "tempio_anello_rotto": lambda: _anello(False, True),
    "tempio_blocco_a": lambda: _blocco(111, (0.52, 0.30, 0.40)), "tempio_blocco_b": lambda: _blocco(112, (0.40, 0.22, 0.55)), "tempio_blocco_c": lambda: _blocco(113, (0.66, 0.36, 0.44)),
    "tempio_trave_caduta": lambda: _trave_forma(7.4, 0.80, 83, [((3.3, 0, 0), (1, 0.5, 0.2), 0.50), ((-3.1, 0, 0), (-1, 0.2, -0.4), 0.50)], 7000, (1, 4, 8)),
}
if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
