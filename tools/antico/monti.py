"""I monti in fondo al cielo, tutto attorno: uno strato per forma (pilastri, tavolati, creste, innevati) e uno per la città morta, 1800 x 128 punti, un quinto di grado l'uno come i quadretti del cielo antico.
Non è un disegno: è un paesaggio vero (un'altezza per ogni punto della terra, fino a sedici chilometri) guardato dal centro, riga per riga. Così i monti hanno fianchi, valli, ombre portate e una
fila dietro l'altra, e non sono sagome ritagliate.
Nei canali (li legge `monti_dipinti` in monti_antichi.gdshaderinc): R = quanta luce col sole a sinistra, G = col sole a destra (radice del valore), B = la coperta (bosco, neve, cenere, strato chiaro),
A = la distanza (0 = cielo; 1/255 vicino ... 1 lontano). Nella città morta, che si disegna edificio per edificio, B = le finestre ancora accese.
    OMP_NUM_THREADS=1 python3 tools/antico/monti.py [anteprima.png]     poi tools/banco/importa.sh"""
import os, sys
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
ESCE = os.path.join(QUI, '..', '..', 'godot', 'texture', 'antico', 'monti.png')
GIRO, RIGHE, SS = 1800, 128, 2                 # punti attorno, punti in alto, e quante volte più fitto si calcola
GIU, GRADI = 6.0, 0.2                          # da 6 gradi sotto l'orizzonte in su, un quinto di grado a punto
R0, R1, PASSI = 1100.0, 16000.0, 1300
OCCHIO = 80.0                                  # quanto sta in alto chi guarda: davanti ai monti c'è una pianura

_dadi = np.random.default_rng(7).random((1024, 1024), dtype=np.float32)


def rum(x, y, seme=0):
    """rumore liscio, 0-1, con un nodo per unità"""
    x = x + seme * 37.37; y = y + seme * 91.13
    xi = np.floor(x); yi = np.floor(y)
    fx = (x - xi).astype(np.float32); fy = (y - yi).astype(np.float32)
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    a = xi.astype(np.int64) & 1023; b = yi.astype(np.int64) & 1023; a1 = (a + 1) & 1023; b1 = (b + 1) & 1023
    s = _dadi[b, a] * (1 - fx) + _dadi[b, a1] * fx; g = _dadi[b1, a] * (1 - fx) + _dadi[b1, a1] * fx
    return s * (1 - fy) + g * fy


def fbm(x, y, ott, seme=0, peso=0.5):
    t, a, s = 0.0, 1.0, 0.0
    for i in range(ott):
        t = t + a * rum(x * 2.03 ** i, y * 2.03 ** i, seme + i); s += a; a *= peso
    return t / s


def creste(x, y, ott, seme=0, peso=0.5, filo=2.0):
    """dorsali affilate: ogni misura più piccola conta solo dove la montagna è già alta (le valli restano lisce)"""
    t, a, s, prima = 0.0, 1.0, 0.0, 1.0
    for i in range(ott):
        n = 1.0 - np.abs(2.0 * rum(x * 2.07 ** i, y * 2.07 ** i, seme + i) - 1.0)
        n = n ** filo * prima
        t = t + a * n; s += a; a *= peso; prima = np.clip(n * 1.9, 0, 1)
    return t / s


def liscia(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def celle(x, y, lato, seme):
    """una cosa per casella: quanto è lontano il suo centro (in metri), quanto sta lontano quel centro da chi guarda, e tre sue sorti"""
    gx, gy = x / lato, y / lato
    ix, iy = np.floor(gx), np.floor(gy)
    d1 = np.full(x.shape, 1e9, np.float32); via = d1.copy(); s1 = [np.zeros(x.shape, np.float32) for _ in range(3)]
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            a = (ix + dx).astype(np.int64); b = (iy + dy).astype(np.int64)
            q = [_dadi[(b * 3 + seme * 17 + k * 211) & 1023, (a * 5 + seme * 29 + k * 97) & 1023] for k in range(5)]
            cx, cy = a + 0.15 + 0.7 * q[0], b + 0.15 + 0.7 * q[1]
            d = np.hypot(gx - cx, gy - cy) * lato
            meglio = d < d1
            via = np.where(meglio, np.hypot(cx, cy) * lato, via)
            for k in range(3): s1[k] = np.where(meglio, q[2 + k], s1[k])
            d1 = np.where(meglio, d, d1)
    return d1, via, s1


# ------------------------------------------------------------------ le quattro terre: altezza in metri
def finestra(r, a, b, c, d):
    """dove stanno: niente prima di `a`, tutte da `b` a `c`, niente dopo `d` (metri da chi guarda)"""
    return liscia(a, b, r) * (1 - liscia(c, d, r))


def storta(x, y, lunga, quanto, seme, ott=3):
    """sposta un punto: le forme tonde prendono scanalature, rientranze e spigoli"""
    return x + quanto * 2 * (fbm(x / lunga, y / lunga, ott, seme) - 0.5), y + quanto * 2 * (fbm(x / lunga, y / lunga, ott, seme + 50) - 0.5)


def pilastri(x, y, r):
    """colonne di roccia dai fianchi a picco, scanalate, col bosco in testa e ai piedi (Selva, Arena)"""
    base = 420 * fbm(x / 3300, y / 3300, 4, 3) * liscia(2200, 11000, r) + 46 * fbm(x / 420, y / 420, 3, 5)
    h = base.copy()
    for lato, seme, alto, dove in ((560, 11, 430, (1900, 2600, 4200, 6000)), (1000, 23, 900, (3600, 4800, 8000, 10500)), (1900, 31, 2000, (7500, 9500, 15000, 16500))):
        sx, sy = storta(x, y, lato * 0.55, lato * 0.16, seme + 1); sx, sy = storta(sx, sy, lato * 0.085, lato * 0.020, seme + 2, 2)
        d, via, (a, b, c) = celle(sx, sy, lato, seme)
        fitte = liscia(0.40, 0.62, rum(x / (lato * 3.3), y / (lato * 3.3), seme + 4) + 0.30 * (c - 0.5))
        q = d / (lato * (0.085 + 0.125 * b))
        g1 = 0.90 - 0.22 * c                                                                # una spalla, a una quota diversa per ognuna
        fianco = (0.50 + 0.34 * a) * liscia(1.0, 0.96, q) + (0.42 - 0.34 * a) * liscia(g1, g1 - 0.05, q) + 0.08 * liscia(0.55, 0.0, q)
        rotta = 1.0 - 0.22 * liscia(0.45, 0.62, rum(x / (lato * 0.10), y / (lato * 0.10), seme + 9)) * (b > 0.35)        # la cima rotta in due o tre denti
        h = np.maximum(h, base + fianco * rotta * alto * (0.24 + 1.05 * a * a + 0.25 * a) * fitte * finestra(via, *dove))
    cima = h - base
    return h + (0.0042 * r) * rum(x / (0.011 * r), y / (0.011 * r), 41) * (0.35 + 0.65 * liscia(20, 90, cima))      # le chiome


def tavolati(x, y, r):
    """mesa d'arenaria: il pietrisco ai piedi, due pareti con una spalla in mezzo, la cima piatta (Distesa)"""
    h = 34 * fbm(x / 640, y / 640, 4, 4) + 120 * liscia(4000, 15000, r) * fbm(x / 2900, y / 2900, 3, 6)
    for lato, seme, alto, dove in ((1500, 14, 430, (2300, 3000, 5200, 7000)), (2700, 27, 1050, (4600, 6000, 9500, 12000)), (4300, 38, 2250, (8500, 10500, 15500, 17000))):
        sx, sy = storta(x, y, lato * 0.60, lato * 0.24, seme + 1); sx, sy = storta(sx, sy, lato * 0.10, lato * 0.020, seme + 2, 3)
        d, via, (a, b, c) = celle(sx, sy, lato, seme)
        q = d / (lato * (0.07 + 0.27 * b * b))
        largo = 0.11 / (0.10 + b * b)                                                       # il pietrisco è largo uguale per tutte: le strette ne hanno un cono
        profilo = 0.30 * (1 - np.clip((q - 1.0) / (0.50 + largo), 0, 1)) ** 1.6 * (q > 1.0) + 0.30 * (q <= 1.0) + 0.27 * liscia(1.0, 0.985, q) + 0.04 * liscia(0.985, 0.93, q) + 0.37 * liscia(0.925 - 0.05 * c, 0.910 - 0.05 * c, q) + 0.02 * liscia(0.6, 0.0, q)
        h = np.maximum(h, h * 0.5 + profilo * alto * (0.45 + 0.55 * a) * (c > 0.20) * finestra(via, *dove))
    return h


def affilate(x, y, r):
    """dorsali rotte, pareti nere e guglie (Vestigia)"""
    sx, sy = storta(x, y, 1900, 420, 2)
    m = creste(sx / 3900, sy / 3900, 6, 61, 0.44, 1.9); g = creste(sx / 1100, sy / 1100, 4, 77, 0.46, 2.2)          # (con più misure fini, di notte le creste sembravano boschi)
    alta = 150 + 2750 * liscia(2000, 15500, r)
    return (m * 1.08 + g * 0.24 * liscia(0.24, 0.55, m)) * alta * liscia(1700, 3600, r) + 34 * fbm(x / 420, y / 420, 3, 5)


def innevati(x, y, r):
    """una catena alta, larga, con la neve (Lago)"""
    sx, sy = storta(x, y, 2500, 620, 12)
    m = creste(sx / 4600, sy / 4600, 8, 91, 0.47, 1.35)
    return m * (120 + 3500 * liscia(1800, 15500, r)) * liscia(1700, 3600, r) + 50 * fbm(x / 420, y / 420, 4, 5)


FORME = {'pilastri': pilastri, 'tavolati': tavolati, 'creste': affilate, 'innevati': innevati}


def sfoca(a, n):
    """media su 2n+1 colonne (il giro si chiude) e righe"""
    c = np.cumsum(np.concatenate([a[:, -n - 1:], a, a[:, :n]], 1, dtype=np.float64), 1); b = (c[:, 2 * n + 1:] - c[:, :-2 * n - 1]) / (2 * n + 1)
    p = np.pad(b, ((n + 1, n), (0, 0)), 'edge'); c = np.cumsum(p, 0)
    return ((c[2 * n + 1:] - c[:-2 * n - 1]) / (2 * n + 1)).astype(np.float32)


def guarda(nome):
    W, H = GIRO * SS, RIGHE * SS
    az = ((np.arange(W) + 0.5) / W * 2 * np.pi - np.pi).astype(np.float32)
    r = (R0 * (R1 / R0) ** (np.arange(PASSI) / (PASSI - 1))).astype(np.float32)
    A, R = np.meshgrid(az, r)
    x, y = R * np.cos(A), R * np.sin(A)
    h = FORME[nome](x.astype(np.float64), y.astype(np.float64), R).astype(np.float32)
    # pendenze: di lato (verso azimut crescente) e in avanti
    passo = 2 * np.pi / W
    lato = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * passo * R)
    avanti = np.gradient(h, axis=0) / np.gradient(R, axis=0)
    # incavi: più basso di ciò che ha attorno
    cavo = np.clip(0.5 + (h - sfoca(h, 9)) / (0.030 * R), 0, 1) * 0.6 + np.clip(0.5 + (h - sfoca(h, 3)) / (0.011 * R), 0, 1) * 0.4
    nn = 1.0 / np.sqrt(1 + lato ** 2 + avanti ** 2)
    luce = {}
    for quale, s in (('sin', -1.0), ('des', 1.0)):
        L = np.array([s * 0.74, -0.34, 0.58]); L = L / np.linalg.norm(L)                  # di lato, alle spalle di chi guarda, dall'alto
        dif = np.clip((-lato * L[0] - avanti * L[1] + L[2]) * nn, 0, 1)
        # l'ombra portata: corre di lato, e cala col sole
        om = h.copy(); cala = (R * passo * 0.55)
        for _ in range(150):
            om = np.maximum(h, np.roll(om, 1 if s < 0 else -1, 1) - cala)
        ombra = 1.0 - liscia(0.0, 1.0, (om - h) / (0.004 * R))
        luce[quale] = 0.13 * (0.45 + 0.55 * nn) + 1.02 * dif * (0.07 + 0.93 * ombra)
    # che cosa si vede in ogni punto: il primo passo in cui la terra arriva a quell'altezza
    tang = (h - OCCHIO) / R
    tetto = np.maximum.accumulate(tang, 0)
    riga = np.tan(np.radians((np.arange(H) + 0.5) / SS * GRADI - GIU)).astype(np.float32)      # dal basso in su
    k = np.zeros((H, W), np.int32); vede = np.zeros((H, W), bool)
    for i, v in enumerate(riga):
        m = tetto >= v
        k[i] = np.argmax(m, 0); vede[i] = m[-1]
    col = np.broadcast_to(np.arange(W), (H, W))
    prima = np.argmax(k > 0, 0); dove = np.maximum(np.arange(H)[:, None], prima[None, :]); k = k[dove, col]          # sotto i piedi di chi guarda continua la pianura (sennò era un muro)
    rr = r[k]; quota = OCCHIO + riga[dove] * rr; quota = np.minimum(quota, h[k, col] + 1e-3)
    sotto = np.clip((h[k, col] - quota) / (0.012 * rr), 0, 1)                                  # quanto si è sotto l'orlo: pareti
    largo = A[k, col] * rr
    # la mano: strati, spaccature, grana (a questa distanza un punto sono dieci-cinquanta metri)
    riga_ = np.arange(H)[:, None] + 0.0 * col
    fine = rum(col / 2.3, riga_ / 1.7, 8).astype(np.float32); crepe = rum(col / 2.9, riga_ / 11.0, 10).astype(np.float32); chiazze = rum(col / 23.0, riga_ / 9.0, 12).astype(np.float32)
    strati = rum(largo / (0.16 * rr), quota / (0.0068 * rr) + 1.6 * rum(largo / (0.30 * rr), quota / (0.05 * rr), 13), 9).astype(np.float32)
    if nome == 'tavolati': mano = (0.62 + 0.62 * strati * (0.25 + 0.75 * sotto) * (0.35 + 0.9 * chiazze)) * (0.72 + 0.56 * crepe * sotto + 0.28 * (1 - sotto))
    elif nome == 'pilastri': mano = (0.70 + 0.60 * crepe * sotto + 0.30 * (1 - sotto)) * (0.86 + 0.28 * strati)
    else: mano = 0.74 + 0.34 * crepe + 0.16 * chiazze
    mano = mano * (0.84 + 0.32 * fine) * (0.30 + 1.02 * cavo[k, col])
    piano = nn[k, col]
    if nome == 'pilastri':
        coperta = np.clip(liscia(0.30, 0.62, piano + 0.30 * (fine - 0.5)) * (1 - 0.8 * liscia(0.10, 0.5, sotto)) + liscia(0.74, 0.90, crepe * 0.5 + chiazze * 0.5) * 0.7, 0, 1)
    elif nome == 'tavolati':
        coperta = liscia(0.58, 0.76, rum(largo / (0.5 * rr), quota / (0.017 * rr) + 1.2 * rum(largo / (0.3 * rr), 0 * quota, 3), 21)) * sotto * (0.3 + 0.7 * chiazze)
    elif nome == 'creste':
        coperta = liscia(0.48, 0.72, piano + 0.26 * (fine - 0.5)) * liscia(0.35, 0.75, quota / (0.15 * rr)) * 0.45
    else:
        # la neve sta in alto: le colline davanti sono scure, le cime lontane bianche dove non sono a picco
        coperta = liscia(0.50, 0.64, piano + 0.22 * (fine - 0.5) + 0.34 * (cavo[k, col] - 0.5) + 0.12 * (chiazze - 0.5)) * liscia(620, 1050, quota + 520 * (chiazze - 0.5) + 160 * (fine - 0.5))
    lont = np.log(rr / R0) / np.log(R1 / R0)
    f = lambda a: a.reshape(RIGHE, SS, GIRO, SS)
    c = f(vede.astype(np.float32)); quanti = c.sum((1, 3))
    media = lambda a: (f(a) * c).sum((1, 3)) / np.maximum(quanti, 1)
    # la distanza non si media (fra una cresta vicina e una lontana non c'è una via di mezzo): vince la più vicina che copre almeno un quarto
    vic = np.where(f(vede), f(lont), 9.0).transpose(0, 2, 1, 3).reshape(RIGHE, GIRO, -1); vic.sort(-1)
    d = vic[..., 1]; d = np.where(d > 8, vic[..., 0], d)
    esce = np.zeros((RIGHE, GIRO, 4), np.float32)
    esce[..., 0] = np.sqrt(np.clip(media(luce['sin'][k, col] * mano), 0, 1)); esce[..., 1] = np.sqrt(np.clip(media(luce['des'][k, col] * mano), 0, 1)); esce[..., 2] = np.clip(media(coperta), 0, 1)
    c_e = quanti >= SS * SS / 2
    esce[..., 3] = np.where(c_e, (1 + np.clip(d, 0, 1) * 254) / 255, 0)
    esce[..., :3] *= c_e[..., None]
    return esce[::-1]                                                                          # la prima riga è la più alta


# ------------------------------------------------------------------ la città morta: torri e pagode rotte, oltre i monti
FITTO = 5                                      # quante volte più fitto si disegna un edificio


def torre(u, v, alta, larga, dado):
    """coi contrafforti e i marcapiani, rastremata, la cima rotta. Torna: dove c'è, da che parte guarda la faccia (-1 sinistra, 1 destra), tono, finestre"""
    q = v / alta; gradini = np.sort(dado.uniform(0.35, 0.85, 2)); spigolo = dado.uniform(-0.30, 0.30)
    mezza = larga * 0.5 * (1.0 - 0.16 * q) * np.where(q > gradini[1], 0.60, np.where(q > gradini[0], 0.80, 1.0))
    mezza = mezza * (1 + 0.13 * (np.abs((q * 7.0) % 1.0 - 0.5) > 0.42)) + larga * 0.34 * np.clip(0.16 - q, 0, 1) * 2
    n = dado.random(64); i = np.clip(((u / larga + 0.5) * 9).astype(int), 0, 63); rotta = 1.0 - 0.10 * (i % 2) - 0.26 * n[i] * dado.uniform(0.2, 1.0)
    dentro = (np.abs(u) < mezza) & (q > 0) & (q < rotta)
    x = u / np.maximum(mezza, 1e-3); faccia = np.where(x < spigolo, -1.0, 1.0)
    tono = 0.86 + 0.30 * (np.abs((x * 2.5) % 1.0 - 0.5) < 0.16) - 0.42 * (np.abs((q * 7.0 + 0.06) % 1.0 - 0.5) > 0.44) - 0.20 * (q > rotta - 0.05)
    fori = (np.abs((q * 7.0) % 1.0 - 0.42) < 0.17) & (np.abs((x * 1.5 + 0.5) % 1.0 - 0.5) < 0.11) & (q < 0.9) & (q > 0.14)
    acc = np.zeros_like(u, bool)
    if dado.random() < 0.55:
        piano = dado.integers(3, 6); acc = fori & (np.floor(q * 7.0) == piano) & (np.floor(x * 1.5 + 0.5) == dado.integers(-1, 2))
    return dentro, faccia, np.where(fori, 0.16, tono), acc & dentro


def pagoda(u, v, alta, larga, dado):
    """piani larghi uno sull'altro, ognuno col suo tetto a gronda dalle punte alzate; da un certo piano in su manca una parte"""
    n = int(np.clip(round(alta / 2.1), 2, 5)); piano = alta / (n + 0.75); stringe = 0.42 / n; w0 = larga * 0.5
    dentro = np.zeros_like(u, bool); tono = np.zeros_like(u); acc = np.zeros_like(u, bool); faccia = np.where(u < w0 * dado.uniform(-0.25, 0.25), -1.0, 1.0)
    salvo = dado.integers(max(n - 2, 1), n + 2); verso = dado.choice([-1, 1]); u = u + dado.uniform(-0.025, 0.025) * v
    for i in range(n):
        y = v - i * piano; w = w0 * (1 - stringe * i); su = w0 * (1 - stringe * (i + 1)) * 0.66; manca = i >= salvo
        muro = (np.abs(u) < w * 0.66) & (y >= -0.05) & (y < piano * 0.66)
        if manca: muro &= (np.abs((u / w * 2.6 + 0.5) % 1.0 - 0.5) < 0.16) | (y < piano * 0.20)                    # restano i pali e un po' di muro
        t = (y - piano * 0.54) / (piano * 0.46); orlo = su + (w * 1.16 - su) * (1 - np.clip(t, 0, 1)) ** 1.5; punta = 0.42 * (np.abs(u) / (w * 1.16)) ** 4
        tetto = (t > punta) & (t < 1.0 + punta * 0.5) & (np.abs(u) < orlo)
        if manca: tetto &= (u * verso < w * 0.15) & (t < 0.7)
        finestra_ = muro & (np.abs((u / w * 1.55 + 0.5) % 1.0 - 0.5) < 0.17) & (y > piano * 0.16) & (y < piano * 0.42)
        tono = np.where(muro, np.where(y > piano * 0.47, 0.30, np.where(finestra_, 0.20, 1.0)), tono)
        tono = np.where(tetto, np.where(t < punta + 0.20, 1.55, 0.58 + 0.20 * (np.abs((u / w * 4.0) % 1.0 - 0.5) < 0.22)), tono)
        if not manca and dado.random() < 0.20: acc |= finestra_ & (np.floor(u / w * 1.55 + 0.5) == dado.integers(-1, 2))
        dentro |= muro | tetto
    if salvo >= n and alta > 4.5:
        asta = (np.abs(u) < 0.11 + 0.10 * (np.abs(((v - n * piano) / piano * 3.5) % 1 - 0.5) < 0.22)) & (v >= n * piano - 0.2) & (v < alta); dentro |= asta; tono = np.where(asta, 0.8, tono)
    return dentro, faccia, tono, acc & dentro


def case(u, v, alta, larga, dado):
    """quel che resta dei tetti attorno: muri bassi, spioventi, travi"""
    dentro = np.zeros_like(u, bool); tono = np.zeros_like(u); faccia = np.ones_like(u); acc = np.zeros_like(u, bool)
    for _ in range(int(larga * 1.1)):
        w = dado.uniform(0.8, 2.2); h = alta * dado.uniform(0.25, 1.0); x = u - dado.uniform(-0.5, 0.5) * larga
        muro = (np.abs(x) < w * 0.42) & (v >= 0) & (v < h * 0.62); s = (v - h * 0.50) / (h * 0.50)
        tetto = (s > 0.25 * (np.abs(x) / (w * 0.62)) ** 3) & (s < 1) & (np.abs(x) < w * 0.24 + w * 0.38 * (1 - np.clip(s, 0, 1)) ** 1.4) & (x * dado.choice([-1, 1]) < w * dado.uniform(0.0, 0.9)); q = muro | tetto
        tono = np.where(tetto, np.where(s < 0.25, 1.3, 0.62), np.where(muro, 0.95 - 0.6 * (v > h * 0.46), tono)); faccia = np.where(q, np.where(x < w * 0.1, -1.0, 1.0), faccia); dentro |= q
        if dado.random() < 0.10: acc = (acc & ~q) | (muro & (np.abs(x + w * 0.1) < 0.11) & (np.abs(v - h * 0.28) < 0.11))
        else: acc &= ~q
    return dentro, faccia, tono, acc


def ponte(u, v, alta, larga, dado):
    """un ponte ad archi fra due torri, caduto in mezzo"""
    q = u / larga + 0.5; s = 0.16 + 0.10 * np.sin(q * np.pi); archi = np.abs((q * 5) % 1.0 - 0.5); su = v - alta
    dentro = (q > 0) & (q < 1) & (su < 0) & ((su > -s) | ((archi > 0.36 + 0.10 * np.clip(-su / 0.5, 0, 1)) & (su > -0.75 - 0.5 * (archi > 0.44))))
    buco = dado.uniform(0.42, 0.62); largo = dado.uniform(0.05, 0.10); dentro &= ~((np.abs(q - buco) < largo + 0.03 * np.sin(v * 40)))
    return dentro, np.ones_like(u) * dado.choice([-1.0, 1.0]), np.where(su > -0.07, 1.2, 0.7), np.zeros_like(u, bool)


def citta():
    esce = np.zeros((RIGHE, GIRO, 4), np.float32); dado = np.random.default_rng(41)
    cose = []                                                                                    # (distanza, azimut, piede, altezza, larghezza, che cos'è), gradi e metri
    for dove, quanto_largo, via, quante, alte in ((-112, 34, 6800, 11, 15.0), (-38, 17, 5200, 5, 12.0), (24, 26, 8200, 8, 13.5), (78, 14, 4800, 4, 10.5), (128, 28, 7200, 8, 14.2), (172, 13, 5600, 4, 11.5)):
        for i in range(quante):
            a = dove + quanto_largo * (0.5 * dado.uniform(-1, 1) * (0.35 + 0.65 * i / quante)); h = alte * (1.0 if i == 0 else dado.uniform(0.42, 0.84)); d = via * dado.uniform(0.86, 1.16)
            tipo = torre if (i == 0) == (dove in (-112, 24, 128)) and dado.random() < 0.9 else pagoda
            cose.append((d, a, -0.6, h, h * (dado.uniform(0.44, 0.60) if tipo is pagoda else dado.uniform(0.20, 0.30)), tipo))
        cose.append((via * 0.84, dove, -0.6, 2.6, quanto_largo * 1.15, case)); cose.append((via * 1.05, dove + quanto_largo * 0.12, -0.6, 3.6, quanto_largo * 0.8, case))
        for _ in range(2 if quante > 6 else 1): cose.append((via * dado.uniform(0.95, 1.05), dove + dado.uniform(-0.25, 0.25) * quanto_largo, -0.6, alte * dado.uniform(0.30, 0.46), dado.uniform(4.5, 7.5), ponte))
    for _ in range(9):                                                                           # e qualcuna da sola
        h = dado.uniform(5.0, 9.5); cose.append((dado.uniform(4000, 11000), dado.uniform(-180, 180), -0.6, h, h * dado.uniform(0.28, 0.46), pagoda if dado.random() < 0.5 else torre))
    for d, a, piede, h, w, tipo in sorted(cose, key=lambda x: -x[0]):
        larga = w * (1.0 if tipo in (case, ponte) else 2.4) + 2.0
        c0 = int(np.floor((a - larga / 2 + 180) / GRADI)); nc = int(np.ceil(larga / GRADI)); r0 = int((piede + GIU) / GRADI); nr = min(int(np.ceil((h + 1.0) / GRADI)), RIGHE - r0)
        u = ((np.arange(nc * FITTO) + 0.5) / FITTO + c0) * GRADI - 180 - a; v = ((np.arange(nr * FITTO) + 0.5) / FITTO + r0) * GRADI - GIU - piede
        U, V = np.meshgrid(u, v); c, faccia, tono, acc = tipo(U, V, h, w, dado)
        tono = tono * (0.80 + 0.40 * dado.random((nr, nc)).repeat(FITTO, 0).repeat(FITTO, 1)) * np.clip(0.62 + 0.38 * V / h, 0, 1)
        f = lambda m: m.reshape(nr, FITTO, nc, FITTO); pieno = f(c.astype(np.float32)).sum((1, 3)); m = lambda z: (f(z) * f(c)).sum((1, 3)) / np.maximum(pieno, 1)
        qui = pieno >= FITTO * FITTO * 0.45; ss = m(np.where(faccia < 0, 0.86, 0.15) * tono); dd = m(np.where(faccia > 0, 0.86, 0.15) * tono); ac = f(acc.astype(np.float32)).sum((1, 3)) >= 5
        colonne = np.arange(c0, c0 + nc) % GIRO; righe = np.arange(r0, r0 + nr)
        vecchio = esce[np.ix_(righe, colonne)]; lont = (1 + np.clip(np.log(d / R0) / np.log(R1 / R0), 0, 1) * 254) / 255
        nuovo = np.stack([np.sqrt(np.clip(ss, 0, 1)), np.sqrt(np.clip(dd, 0, 1)), ac.astype(np.float32), np.full(ss.shape, lont, np.float32)], -1)
        esce[np.ix_(righe, colonne)] = np.where(qui[..., None], nuovo, vecchio)
    return esce[::-1]


PROVA = {  # nome: (cielo basso, pietra, coperta) per l'anteprima
    'citta': ((0.10, 0.085, 0.10), (0.20, 0.18, 0.19), (1.0, 0.45, 0.12)),
    'pilastri': ((0.30, 0.13, 0.07), (0.34, 0.27, 0.22), (0.10, 0.13, 0.05)),
    'tavolati': ((0.34, 0.13, 0.06), (0.42, 0.16, 0.08), (0.55, 0.30, 0.16)),
    'creste': ((0.15, 0.12, 0.13), (0.26, 0.23, 0.23), (0.42, 0.40, 0.41)),
    'innevati': ((0.13, 0.17, 0.17), (0.20, 0.20, 0.19), (0.66, 0.70, 0.72))}


def anteprima(strati, esce):
    righe = []
    for nome, m in strati.items():
        aria, pietra, sopra = (np.array(c) for c in PROVA[nome])
        luce = (m[..., 0] ** 2)[..., None]; l = (0.12 + 0.50 * m[..., 3:4])
        c = (pietra * (1 - m[..., 2:3]) + sopra * m[..., 2:3]) * (0.06 + 1.5 * luce)
        c = c * (1 - l) + aria * l
        cielo = aria * 1.25
        c = np.where(m[..., 3:4] > 0, c, cielo)
        c = np.clip(c, 0, 1) ** (1 / 2.2)
        im = Image.fromarray((c * 255).astype(np.uint8))
        for a in (0, 600): righe.append(im.crop((a, 20, a + 600, RIGHE)).resize((1800, 324), Image.NEAREST))
    F = Image.new('RGB', (1800, 330 * len(righe)))
    for i, x in enumerate(righe): F.paste(x, (0, i * 330))
    F.save(esce)


if __name__ == '__main__':
    import time
    solo = [a for a in sys.argv[1:] if a in FORME or a == 'citta']
    strati = {}
    for n in (solo or [*FORME, 'citta']):
        t = time.time(); strati[n] = citta() if n == 'citta' else guarda(n); print(n, '%.1f s' % (time.time() - t), 'cima a %.1f gradi' % (RIGHE * GRADI - GIU - np.argmax(strati[n][..., 3].max(1) > 0) * GRADI), flush=True)
    for a in sys.argv[1:]:
        if a.endswith('.png'): anteprima(strati, a)
    if not solo:
        Image.fromarray((np.concatenate(list(strati.values()), 0) * 255 + 0.5).astype(np.uint8), 'RGBA').save(ESCE, optimize=True)
        print(os.path.normpath(ESCE), os.path.getsize(ESCE) // 1024, 'kB')
