"""Yan, il Cuore della Fornace (capo della Forgia): non un fabbro, la fornace stessa, che si è alzata e cammina.

    OMP_NUM_THREADS=1 python3 tools/effetti/terrecotte.py --capo yan --fili 1          scrive godot/modelli/capo_yan.glb (poi tools/banco/importa.sh)

Il busto è un altoforno di mattoni; davanti ha il muso di un drago di rame che dorme, e la bocca del drago è la bocca del forno: i denti sono la griglia. I baffi sono
i tubi che gli portano l'aria dal mantice che ha sulla schiena, sotto i camini. Una spalla è un'incudine, l'altra un crogiolo che cola.
Le parti si reggono sulle ossa di base_uomo come i guerrieri vuoti (terrecotte.py). Il petto in guardia sta chinato di 25 gradi: quello che deve stare a piombo
(camini, pozza, colata) è storto qui e dritto nel gioco (`SU`, `SU_SPALLA`).

Materiali: 0 mattone (sul palmo e sulle dita, parte 6, è il guanto), 1 cuoio bruciato, 2 ferro brunito coi colori del rinvenimento, 3 ghisa, 4 rame verde,
5 metallo fuso, 6 rame vivo, 7 scoria e cenere, 9 legno (8 è la brace). La pelle è godot/shader/capo_yan.gdshader.
"""
import numpy as np
from cavi_forme import (V, fondi, togli, capsula, catena, curva, ellissoide, scatola, anello, giro, rumore, liscio, specchia, ovale, fra, cerchio, Coccio, palmo,
                        ANCA, GINOCCHIO, CAVIGLIA, SPALLA, GOMITO, POLSO)
from statue import ricciolo

ZA = -0.020                                                   # l'asse attorno a cui girano i mattoni
SU, SU_SPALLA = (0.0, 0.906, -0.423), (0.0, 0.975, -0.222)    # l'alto del mondo in guardia, visto dal petto e dalle spalle
HB, NB = 0.0440, 16                                           # i mattoni: quanto è alto un corso, quanti ce ne stanno attorno (gli stessi numeri del materiale)

# il profilo dell'altoforno: altezza, mezza larghezza, dove arriva davanti e dietro. Davanti pende in avanti verso il basso: in guardia quella parete è a piombo
FY = (1.400, 1.440, 1.500, 1.580, 1.660, 1.740, 1.820, 1.890, 1.950, 2.000)
FX = (0.246, 0.268, 0.302, 0.334, 0.350, 0.346, 0.322, 0.278, 0.214, 0.176)
FD = (0.236, 0.262, 0.294, 0.300, 0.278, 0.240, 0.194, 0.146, 0.104, 0.084)
FT = (-0.168, -0.188, -0.220, -0.256, -0.278, -0.286, -0.280, -0.252, -0.214, -0.190)
FZ, FA = tuple((d - t) / 2 for d, t in zip(FD, FT)), tuple((d + t) / 2 for d, t in zip(FD, FT))


# ------------------------------------------------------------------ attrezzi
def _vicino(p, c, r, f):
    """Una forma piccola, calcolata solo dove può arrivare."""
    d = np.full(len(p), 9.0); v = ((p - V(*c)) ** 2).sum(1) < r * r
    if v.any():
        d[v] = f(p[v])
    return d


def _dove(p, v, f):
    """Come `_vicino`, per i punti scelti da chi chiama."""
    d = np.full(len(p), 9.0)
    if v.any():
        d[v] = f(p[v])
    return d


def _muro(p):
    """Quanto si è fuori dalla parete della fornace."""
    y = p[:, 1]; return ovale(p, (0, np.interp(y, FY, FA)), np.interp(y, FY, FX), np.interp(y, FY, FZ))


def _petto(x, y, fuori=0.0):
    """Il punto della parete davanti a quella larghezza e a quell'altezza, spostato in fuori."""
    rx, rz, za = np.interp(y, FY, FX), np.interp(y, FY, FZ), np.interp(y, FY, FA); return (x, y, za + rz * np.sqrt(max(0.0, 1 - (x / rx) ** 2)) + fuori)


def _assi(su):
    """Le tre direzioni di una canna: in su, di lato (verso +x), avanti."""
    su = V(*su) / np.linalg.norm(V(*su)); lato = np.cross(su, V(0, 0, 1)); lato /= np.linalg.norm(lato); return su, lato, np.cross(lato, su)


def _dado(fila, k, seme):
    """Un numero a caso (0…1) per ogni mattone, sempre lo stesso."""
    n = np.sin(fila * 12.9898 + k * 78.233 + seme) * 43758.5453; return n - np.floor(n)


def _mattone(a, y, quanti, y0=0.0):
    """Corso e posto del mattone a quell'angolo e a quell'altezza."""
    fila = np.floor((y - y0) / HB); return fila, np.floor(a / (2 * np.pi) * quanti + 0.5 * (fila % 2)) % quanti


def _manca(a, y, fuori, fila, k, fondo=0.050):
    """Il posto di un mattone che non c'è più: un buco grande come lui, che entra nel muro."""
    v = (y - 1.40) / HB - fila; u = a / (2 * np.pi) * NB + 0.5 * (fila % 2) - k; u = u - NB * np.round((u - 0.5) / NB)
    return np.maximum(np.maximum(np.abs(v - 0.5) * HB - HB * 0.44, (np.abs(u - 0.5) - 0.44) * 0.13), np.maximum(-fuori - fondo, fuori - 0.05))


# ------------------------------------------------------------------ il busto
def _bocca(p):
    """Il contorno della bocca del forno: un arco largo, con gli angoli in su."""
    x, y = np.abs(p[:, 0]), p[:, 1] - 1.588 - 0.75 * p[:, 0] ** 2; return (((x / 0.192) ** 2.8 + (np.abs(y) / 0.106) ** 2.8) ** (1 / 2.8) - 1) * 0.106


def _drago(p, s):
    """Il muso del drago che dorme, sul davanti della fornace: labbra, narici, palpebre chiuse, sopracciglia di fiamma, riccioli sulle guance."""
    q = specchia(p); av = (p[:, 2] > -0.02) & (p[:, 1] > 1.40); F = _petto
    def più(f, k=0.0, m=4):
        s.piu(_dove(q, av, f), k, m)
    # la piastra del muso, che esce dai mattoni
    più(lambda q: np.maximum(np.abs(_muro(q)) - 0.014, (np.sqrt((q[:, 0] / 0.246) ** 2 + ((q[:, 1] - 1.700) / 0.232) ** 2) - 1) * 0.23), 0.004)
    # il labbro di sopra, che finisce in un ricciolo sulla guancia, e quello di sotto, di ghisa, che sporge come una mensola
    più(lambda q: catena(q, *curva([F(0.0, 1.696, 0.046), F(0.070, 1.708, 0.042), F(0.140, 1.698, 0.032), F(0.196, 1.654, 0.022), F(0.218, 1.590, 0.016)], [0.025, 0.028, 0.029, 0.027, 0.020]), 0.006), 0.012)
    più(lambda q: catena(q, *curva([F(0.0, 1.476, 0.034), F(0.085, 1.480, 0.032), F(0.160, 1.500, 0.026), F(0.212, 1.548, 0.016)], [0.030, 0.030, 0.028, 0.020]), 0.006), 0.008, 3)
    for x0, y0, r, g in ((0.246, 1.556, 0.050, 1.0), (0.262, 1.652, 0.040, -1.0), (0.250, 1.732, 0.033, 1.0)):
        più(lambda q: ricciolo(q, F(x0, y0, 0.012), (0.70, 0.0, 0.71), r, g, 6.0), 0.006)
    # il muso largo, le narici, il naso con le rughe
    più(lambda q: ellissoide(q, F(0, 1.762, 0.040), (0.108, 0.052, 0.080)), 0.022)
    più(lambda q: ellissoide(q, F(0.060, 1.770, 0.086), (0.044, 0.038, 0.046)), 0.014)
    più(lambda q: capsula(q, V(*F(0, 1.792, 0.058)), V(*F(0, 1.925, 0.030)), 0.046, 0.030), 0.022)
    for yy, f0 in ((1.824, 0.092), (1.862, 0.078)):
        più(lambda q: catena(q, [F(0.0, yy + 0.006, f0), F(0.050, yy - 0.006, f0 - 0.030)], [0.0165, 0.0115], 0.004), 0.007)
    # gli occhi chiusi: la palpebra gonfia, il bordo di sotto
    più(lambda q: ellissoide(q, F(0.128, 1.836, 0.014), (0.060, 0.041, 0.042)), 0.006)
    più(lambda q: catena(q, *curva([F(0.066, 1.826, 0.038), F(0.096, 1.801, 0.050), F(0.134, 1.793, 0.046), F(0.174, 1.806, 0.032), F(0.200, 1.838, 0.016)], [0.011, 0.0145, 0.0150, 0.0135, 0.010]), 0.003), 0.004)
    # le sopracciglia: fiamme che salgono, l'ultima oltre la spalla
    più(lambda q: catena(q, *curva([F(0.034, 1.858, 0.066), F(0.088, 1.894, 0.060), F(0.152, 1.892, 0.052), F(0.212, 1.898, 0.050), (0.268, 1.936, 0.118), (0.300, 2.010, 0.104)], [0.022, 0.032, 0.033, 0.030, 0.023, 0.007]), 0.006), 0.012)
    for da, a, r in ((F(0.088, 1.908, 0.050), (0.098, 1.985, 0.128), 0.024), (F(0.152, 1.908, 0.040), (0.190, 1.990, 0.122), 0.026)):
        più(lambda q: catena(q, *curva([da, tuple((V(*da) + V(*a)) / 2 + V(0.010, 0, 0.010)), a], [r, r * 0.72, 0.006]), 0.004), 0.012)


def _denti(q):
    """I denti del drago: sono la griglia del forno. Si aggiungono dopo aver scavato la bocca."""
    d = None; F = _petto
    for x0, su, lungo, r in ((0.0, 1.698, 0.082, 0.0235), (0.046, 1.702, 0.080, 0.0235), (0.092, 1.706, 0.090, 0.0240), (0.143, 1.700, 0.170, 0.0320)):
        t = catena(q, [F(x0, su, 0.010), F(x0 * 0.98, su - lungo * 0.55, 0.026), F(x0 * 0.95, su - lungo, 0.022)], [r, r * 0.74, 0.0055], 0.004); t = np.maximum(t, q[:, 1] - 1.710 + 0.9 * np.maximum(q[:, 0] - 0.135, 0)); d = t if d is None else np.minimum(d, t)
    for x0, giu, lungo, r in ((0.023, 1.478, 0.074, 0.0225), (0.069, 1.480, 0.078, 0.0225), (0.114, 1.488, 0.092, 0.0240), (0.182, 1.508, 0.136, 0.0290)):
        d = np.minimum(d, catena(q, [F(x0, giu, 0.010), F(x0, giu + lungo * 0.55, 0.026), F(x0 * 0.98, giu + lungo, 0.022)], [r, r * 0.74, 0.0055], 0.004))
    return d


def busto(p, st):
    s = Coccio(p); q = specchia(p); x, y, z = p.T; a = np.arctan2(x, z - ZA); corpo = _muro(p)
    s.piu(np.maximum(corpo - 0.013 * (_dado(*_mattone(a, y, NB, 1.40), 3.0) - 0.5), fra(p, 1.425, 1.955)), 0, 0)
    # la gola dei camini: una gobba di mattoni dietro le spalle
    s.piu(ellissoide(q, (0.130, 1.835, -0.190), (0.170, 0.130, 0.120)), 0.05, 0)
    # i cerchi, coi bulloni in basso
    s.piu(np.maximum(np.abs(corpo - 0.012) - 0.025, np.abs(y - 1.438) - 0.027), 0.003, 3)
    for h in (1.600, 1.776):
        s.piu(np.maximum(np.abs(corpo - 0.006) - 0.014, np.abs(y - h) - 0.0175), 0.003, 2)
    collo = ovale(p, (0, -0.045), 0.176, 0.150); s.piu(np.maximum(np.abs(collo) - 0.020, np.abs(y - 1.962) - 0.030), 0.004, 4)
    for i in range(14):
        b = (i + 0.5) * 2 * np.pi / 14; c = (np.sin(b) * (np.interp(1.438, FY, FX) + 0.036), 1.438, np.interp(1.438, FY, FA) + np.cos(b) * (np.interp(1.438, FY, FZ) + 0.036)); s.piu(_vicino(p, c, 0.05, lambda w: np.linalg.norm(w - V(*c), axis=1) - 0.0165), 0.002, 3)
    # la trave che regge l'incudine e il crogiolo
    s.piu(scatola(q, (0.160, 1.914, -0.100), (0.160, 0.042, 0.066), 0.010), 0.006, 3)
    _drago(p, s)
    # i baffi: due tubi di rame che girano sui fianchi fino al mantice
    baffo = curva([_petto(0.092, 1.752, 0.094), (0.166, 1.722, 0.318), (0.250, 1.664, 0.274), (0.330, 1.604, 0.156), (0.358, 1.556, 0.010), (0.324, 1.526, -0.130), (0.226, 1.508, -0.226), (0.100, 1.498, -0.264)], [0.0250, 0.0225, 0.0215, 0.0210, 0.0210, 0.0210, 0.0210, 0.0210], 4)
    s.piu(catena(q, *baffo, 0.002), 0.004, 6)
    for i in (5, 11, 17, 23):
        c, n = V(*baffo[0][i]), V(*baffo[0][i + 1]) - V(*baffo[0][i - 1]); n = n / np.linalg.norm(n); s.piu(_vicino(q, c, 0.08, lambda w: capsula(w, c - n * 0.009, c + n * 0.009, 0.0300, 0.0300)), 0.002, 4)
    # la colata che scende dal labbro di sotto
    for x0, giu, r in ((0.112, 0.104, 0.023), (-0.122, 0.074, 0.022)):
        c, g, av = V(*_petto(x0, 1.471, 0.040)), -V(*SU) * giu, V(0, SU[2], -SU[1]) * -0.046; s.piu(catena(p, [tuple(c), tuple(c + av * 0.75 + g * 0.18), tuple(c + av + g * 0.60), tuple(c + av + g)], [r, r * 0.92, r * 0.60, r * 0.80], 0.012), 0.014, 5)
    # i vuoti: la bocca, le narici, il collo, le spalle, il fondo, i mattoni che mancano
    s.scava(np.maximum(_bocca(p), 0.085 - z)); s.scava(_dove(q, z > 0.1, lambda w: ellissoide(w, _petto(0.068, 1.764, 0.128), (0.0175, 0.0155, 0.030))))
    s.scava(np.maximum(ovale(p, (0, -0.045), 0.136, 0.112), 1.890 - y)); s.scava(np.maximum(np.linalg.norm(q - V(0.310, 1.886, -0.086), axis=1) - 0.082, 0.250 - q[:, 0])); s.scava(np.maximum(corpo + 0.036, y - 1.446))
    for fila, k in ((9, 4), (3, 4), (8, 11), (5, 12), (10, 10), (4, 5), (2, 9), (6, 6)):
        s.scava(_manca(a, y, corpo, fila, k))
    d, e = s.fine(0.0022, 11 + st['seme'], 12.0)
    cuore = ellissoide(p, (0, 1.592, 0.100), (0.150, 0.088, 0.066)); e['brace'] = np.where(cuore < d, 1.0, e['brace']); d = np.minimum(d, cuore)
    denti = _dove(q, z > 0.05, _denti); mordono = denti < d; e['m'] = np.where(mordono, 3.0, e['m']); e['brace'] = np.where(mordono, 0.0, e['brace']); return np.minimum(d, denti), e


# ------------------------------------------------------------------ i camini
def _tetto(h, u, w, largo, alto):
    """Un tetto a quattro falde con gli angoli all'insù, sopra una canna: h in su, u e w di traverso."""
    c45 = np.sqrt(0.5); u, w = (u + w) * c45, (w - u) * c45; r = np.maximum(np.abs(u), np.abs(w)); t = np.clip(r / largo, 0, 1.2); ang = np.minimum(np.abs(u), np.abs(w)) / np.maximum(r, 1e-6)
    falda = h - alto * np.clip(1 - t, 0, 1) ** 1.55 - 0.42 * largo * t ** 3 * ang ** 3
    d = np.maximum(np.abs(falda) - 0.0105, (r - largo) * 0.9); costola = np.maximum(np.abs(falda - 0.006) - 0.013, np.maximum((0.90 - ang) * r * 0.7, r - largo - 0.010)); return np.minimum(d, costola)


def camino_alto(p, st):
    """La canna grande: mattoni, cerchi di rame, la corona a gradini e il tettuccio di rame con gli angoli all'insù."""
    s = Coccio(p); su, lato, av = _assi((0.120, SU[1], SU[2])); o = p - V(0.140, 1.800, -0.195); h, u, w = o @ su, o @ lato, o @ av; r = np.hypot(u, w); a = np.arctan2(u, w); hh, rr = [0.0, 0.14, 0.60, 0.92], [0.132, 0.112, 0.098, 0.090]; R = np.interp(h, hh, rr)
    s.piu(np.maximum(r - R - 0.008 * (_dado(*_mattone(a, h, 7), 0.0) - 0.5), np.maximum(-0.02 - h, h - 0.990)), 0, 0)
    s.piu(np.maximum(r - 0.110, np.abs(h - 0.905) - 0.024), 0.002, 0); s.piu(np.maximum(r - 0.126, np.abs(h - 0.953) - 0.024), 0.002, 0); s.piu(np.maximum(r - 0.114, np.abs(h - 0.994) - 0.019), 0.002, 3)
    for h0 in (0.270, 0.640):
        s.piu(np.maximum(np.abs(r - np.interp(h0, hh, rr) - 0.005) - 0.014, np.abs(h - h0) - 0.021), 0.002, 4)
    for i in range(4):
        b = np.pi / 4 + i * np.pi / 2; s.piu(np.maximum(np.hypot(u - np.sin(b) * 0.086, w - np.cos(b) * 0.086) - 0.0145, np.abs(h - 1.050) - 0.060), 0.002, 3)
    s.piu(_tetto(h - 1.112, u, w, 0.178, 0.098), 0.002, 4); s.piu(np.linalg.norm(np.stack([h - 1.228, u, w], 1), axis=1) - 0.0260, 0.004, 6); s.piu(np.maximum(r - np.interp(h, [1.235, 1.305], [0.0150, 0.0045]), np.abs(h - 1.265) - 0.042), 0.004, 6)
    s.scava(np.maximum(r - 0.072, np.maximum(0.880 - h, h - 1.050)))
    return s.fine(0.0018, 21, 12.0)


def camino_ferro(p, st):
    """Una canna di ferro a tronchi imbullonati, col cappello a cono; accanto, il tubo di rame col gomito e la bocca a tromba."""
    s = Coccio(p); su, lato, av = _assi((-0.150, SU[1], SU[2])); o = p - V(-0.140, 1.800, -0.200); h, u, w = o @ su, o @ lato, o @ av; r = np.hypot(u, w)
    s.piu(np.maximum(r - np.interp(h, [0.0, 0.10, 0.72], [0.108, 0.086, 0.078]), np.maximum(-0.02 - h, h - 0.700)), 0, 2)
    for hh in (0.165, 0.395, 0.610):
        s.piu(np.maximum(r - 0.101, np.abs(h - hh) - 0.0145), 0.002, 3)
    s.piu(np.maximum(np.abs(r - np.interp(h, [0.64, 0.71], [0.080, 0.104])) - 0.012, np.abs(h - 0.676) - 0.038), 0.003, 3)
    for i in range(3):
        b = i * 2 * np.pi / 3 + 0.5; s.piu(np.maximum(np.hypot(u - np.sin(b) * 0.086, w - np.cos(b) * 0.086) - 0.0130, np.abs(h - 0.750) - 0.060), 0.002, 3)
    s.piu(np.maximum(np.abs((r - np.interp(h, [0.780, 0.885], [0.152, 0.010])) * 0.60) - 0.0105, np.abs(h - 0.836) - 0.062), 0.003, 4); s.piu(np.linalg.norm(np.stack([h - 0.905, u, w], 1), axis=1) - 0.0200, 0.004, 6)
    s.scava(np.maximum(r - 0.062, np.maximum(0.580 - h, h - 0.780)))
    tubo = curva([(-0.262, 1.790, -0.165), (-0.300, 1.950, -0.240), (-0.330, 2.090, -0.312), (-0.390, 2.190, -0.366), (-0.478, 2.250, -0.396), (-0.540, 2.340, -0.430)], [0.052, 0.045, 0.043, 0.043, 0.046, 0.068], 4); s.piu(catena(p, *tubo, 0.004), 0.004, 6)
    for i in (6, 13):
        c, n = V(*tubo[0][i]), V(*tubo[0][i + 1]) - V(*tubo[0][i - 1]); n = n / np.linalg.norm(n); s.piu(_vicino(p, c, 0.12, lambda q: capsula(q, c - n * 0.011, c + n * 0.011, 0.055, 0.055)), 0.002, 4)
    fine, n = V(*tubo[0][-1]), V(*tubo[0][-1]) - V(*tubo[0][-3]); n = n / np.linalg.norm(n); t = (p - fine) @ n; rr = np.linalg.norm(p - fine - t[:, None] * n, axis=1)
    s.meno(np.maximum(-t + 0.004, rr - 0.12)); s.scava(np.maximum(rr - np.interp(t, [-0.10, 0.0], [0.028, 0.052]), np.maximum(-0.09 - t, t - 0.05)))
    return s.fine(0.0014, 22, 12.0)


def camino_rotto(p, st):
    """La canna spezzata, dietro l'incudine: l'orlo a denti, il fuoco che si vede dentro."""
    s = Coccio(p); su, lato, av = _assi((0.400, 0.850, -0.340)); o = p - V(0.262, 1.800, -0.165); h, u, w = o @ su, o @ lato, o @ av; r = np.hypot(u, w); a = np.arctan2(u, w); fila, k = _mattone(a, h, 6); n = _dado(fila, k, 4.0)
    orlo = HB * np.round((0.500 + 0.085 * np.cos(a - 0.9)) / HB + 2.6 * (_dado(0.0, np.floor(a / (2 * np.pi) * 9), 2.0) - 0.5)) + 0.004; s.piu(np.maximum(r - np.interp(h, [0.0, 0.12, 0.60], [0.104, 0.090, 0.084]) - 0.008 * (n - 0.5), np.maximum(-0.02 - h, h - orlo)), 0, 0)
    s.piu(np.maximum(np.abs(r - 0.090) - 0.013, np.abs(h - 0.300 - 0.10 * u) - 0.020), 0.002, 2); s.scava(np.maximum(r - 0.056, 0.300 - h)); return s.fine(0.0022, 23, 12.0)


# ------------------------------------------------------------------ le spalle
def spalla_incudine(p, st):
    """L'incudine imbullonata sulla spalla: il corno guarda in fuori. Dal corno pendono due anelli."""
    s = Coccio(p); x, y, z = p.T; zc = -0.085
    # la calotta di ferro che copre l'attacco del braccio
    s.piu(np.maximum(np.maximum(ellissoide(p, (0.330, 1.905, zc), (0.150, 0.098, 0.140)), -ellissoide(p, (0.330, 1.888, zc), (0.132, 0.086, 0.122))), 1.862 - y), 0, 2)
    s.piu(np.maximum(np.abs(ellissoide(p, (0.330, 1.905, zc), (0.150, 0.098, 0.140)) - 0.004) - 0.013, np.abs(y - 1.876) - 0.014), 0.003, 6)
    # il piede, la vita, il piano, il corno
    s.piu(scatola(p, (0.340, 2.004, zc), (0.128, 0.020, 0.088), 0.010), 0.006, 3)
    vy = [1.99, 2.030, 2.065, 2.100, 2.125]; s.piu(np.maximum(np.maximum(np.abs(x - 0.340) - np.interp(y, vy, [0.112, 0.074, 0.056, 0.070, 0.104]), np.abs(z - zc) - np.interp(y, vy, [0.070, 0.046, 0.040, 0.048, 0.064])), fra(p, 1.99, 2.135)) - 0.003, 0.006, 3)
    s.piu(scatola(p, (0.336, 2.152, zc), (0.126, 0.032, 0.068), 0.007), 0.004, 3); s.piu(scatola(p, (0.215, 2.160, zc), (0.040, 0.023, 0.054), 0.007), 0.004, 3)
    corno = catena(p, *curva([(0.430, 2.140, zc), (0.520, 2.140, zc), (0.605, 2.150, zc), (0.690, 2.176, zc)], [0.056, 0.049, 0.032, 0.008]), 0.004); s.piu(np.maximum(corno, y - 2.184), 0.010, 3)
    s.piu(np.maximum(scatola(p, (0.336, 2.186, zc), (0.118, 0.008, 0.060), 0.004), y - 2.192), 0.002, 2)          # il piano, battuto e lucido
    s.meno(scatola(p, (0.232, 2.190, zc), (0.0125, 0.03, 0.0125), 0.002), 0.002)
    for xx in (0.236, 0.444):
        for zz in (-0.062, 0.062):
            s.piu(_vicino(p, (xx, 2.026, zc + zz), 0.06, lambda q: np.linalg.norm(q - V(xx, 2.026, zc + zz), axis=1) - 0.0165), 0.002, 2)
    for xx, r, g in ((0.545, 0.064, 12), (0.590, 0.050, -14)):  # gli anelli appesi al corno
        c = V(xx, 2.140 - r + 0.036, zc); m = giro(1, g); s.piu(_vicino(p, c, r + 0.05, lambda q: anello((q - c) @ m, (0, 0, 0), 0, r, 0.0120)), 0.0, 6 if g > 0 else 2)
    return s.fine(0.0014, 31, 14.0)


def spalla_crogiolo(p, st):
    """Il crogiolo sull'altra spalla (scolpito a sinistra, il motore lo specchia): si inclina in fuori e il metallo cola dal becco."""
    s = Coccio(p); x, y, z = p.T; zc = -0.085; q = p
    s.piu(np.maximum(np.maximum(ellissoide(p, (0.330, 1.905, zc), (0.150, 0.098, 0.140)), -ellissoide(p, (0.330, 1.888, zc), (0.132, 0.086, 0.122))), 1.862 - y), 0, 2)
    s.piu(np.maximum(np.abs(ellissoide(p, (0.330, 1.905, zc), (0.150, 0.098, 0.140)) - 0.004) - 0.013, np.abs(y - 1.876) - 0.014), 0.003, 6)
    asse, lato, av = _assi((0.560, 0.815, -0.120)); base = V(0.270, 1.968, zc - 0.005); o = p - base; h, u, w = o @ asse, o @ lato, o @ av; r = np.hypot(u, w)
    hh, rr = [0.0, 0.03, 0.09, 0.17, 0.235, 0.270], [0.066, 0.090, 0.112, 0.124, 0.122, 0.132]; becco = 0.045 * np.exp(-((np.arctan2(w, u)) / 0.36) ** 2) * liscio(0.17, 0.27, h); R = np.interp(h, hh, rr) + becco
    s.piu(np.maximum((r - R) * 0.95, np.maximum(-h, h - 0.270)), 0.006, 3); s.piu(np.maximum(np.abs(r - R + 0.004) - 0.0165, np.abs(h - 0.258) - 0.016), 0.004, 7)
    # la cerchiatura coi perni, e la forcella che la tiene
    s.piu(np.maximum(np.abs(r - 0.126) - 0.013, np.abs(h - 0.150) - 0.019), 0.002, 6)
    for l in (-1, 1):
        c = base + asse * 0.150 + av * l * 0.128; s.piu(capsula(p, c, c + av * l * 0.040, 0.0240, 0.0240), 0.003, 2); s.piu(catena(p, [tuple(c + av * l * 0.026), tuple(c + av * l * 0.030 + V(-0.03, -0.090, 0)), (0.330, 1.965, zc + l * 0.080)], [0.0185, 0.0180, 0.022], 0.004), 0.004, 3)
    # il metallo: la pozza a piombo e la colata che scende dal becco
    su = V(*SU_SPALLA) / np.linalg.norm(SU_SPALLA); labbro = base + asse * 0.262 + lato * 0.140; livello = (p - labbro) @ su
    vuoto = np.maximum(r - R + 0.024, np.maximum(0.05 - h, h - 0.30)); s.meno(vuoto, 0.002); s.piu(np.maximum(np.maximum(r - R + 0.018, 0.04 - h), livello + 0.004), 0.0, 5)
    giu = [labbro + lato * -0.05 + su * 0.004, labbro + lato * 0.020 + su * 0.006, labbro + lato * 0.050 - su * 0.040, labbro + lato * 0.060 - su * 0.150, labbro + lato * 0.058 - su * 0.290, labbro + lato * 0.060 - su * 0.350]
    s.piu(catena(p, *curva([tuple(g) for g in giu], [0.026, 0.028, 0.024, 0.0175, 0.0135, 0.0185]), 0.004), 0.010, 5)
    return s.fine(0.0014, 32, 14.0)


def spalla(p, st):
    return (spalla_crogiolo if st.get('crogiolo') else spalla_incudine)(p, st)


# ------------------------------------------------------------------ la testa
def _sportello(u, v):
    """Il contorno della maschera: un rettangolo tondo che si stringe verso il mento."""
    u = np.abs(u) / (1 - 0.22 * np.clip(-v / 0.130, 0, 1.2)); a, b = u - 0.046, np.abs(v) - 0.070; return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - 0.060


def testa(p, st):
    """La testa è una stufa di ghisa, e la maschera è il suo sportello, rimasto socchiuso: dietro non c'è una faccia, c'è il fuoco. Da sotto cola il metallo, ed
    è la sua barba. In cima una cresta di fiamme di rame."""
    s = Coccio(p); x, y, z = p.T
    s.piu(np.maximum(ellissoide(p, (0, 2.215, -0.040), (0.136, 0.164, 0.148)), 2.085 - y), 0, 3)
    for b in (-52, 0, 52):                                      # le costole della ghisa
        m = giro(2, b); o = (p - V(0, 2.215, -0.040)) @ m; s.piu(np.maximum(np.abs(ellissoide(p, (0, 2.215, -0.040), (0.136, 0.164, 0.148)) - 0.002) - 0.010, np.maximum(np.abs(o[:, 0]) - 0.0125, np.maximum(-o[:, 1], z - 0.02))), 0.004, 3)
    for i in range(3):                                          # la gorgiera: tre lame che si aprono, aperte davanti
        yy = 2.112 - 0.036 * i; R = 0.140 + 0.017 * i + 0.40 * (yy - y); s.piu(np.maximum(np.abs(np.hypot(x, z + 0.040) - R) - 0.0095, np.maximum(np.abs(y - yy) - 0.025, z - 0.055 + 0.5 * np.maximum(0, 0.10 - np.abs(x)))), 0.002, 2)
    # il telaio e il vuoto
    v = y - 2.205; sag = _sportello(x, v); s.piu(np.maximum(np.abs(sag - 0.010) - 0.0155, np.abs(z - 0.066) - 0.034), 0.004, 6); s.scava(np.maximum(np.maximum(sag + 0.006, 2.099 - y), np.maximum(0.018 - z, z - 0.13)))
    # lo sportello, girato sui cardini di 15 gradi
    t = np.radians(15.0); ox, oz = x + 0.112, z - 0.100; u, w = ox * np.cos(t) + oz * np.sin(t) - 0.112, -ox * np.sin(t) + oz * np.cos(t); l = np.stack([u, v, w], 1); lq = np.abs(l) * V(1, 0, 0) + l * V(0, 1, 1)
    piano = 0.014 + 0.40 * (0.108 - np.abs(u)) - 0.10 * np.clip(-v - 0.03, 0, 1); s.piu(np.maximum(_sportello(u, v), np.maximum((w - piano) * 0.93, (piano - 0.026 - w) * 0.93)), 0.0, 2)
    s.piu(catena(lq, *curva([(0.0, 0.026, 0.066), (0.046, 0.040, 0.050), (0.098, 0.082, 0.026)], [0.0170, 0.0200, 0.0110]), 0.004), 0.008, 2)                    # la fronte aggrottata
    s.piu(capsula(l, V(0, 0.118, 0.040), V(0, 0.030, 0.064), 0.0140, 0.0150), 0.006, 6); s.piu(capsula(l, V(0, 0.020, 0.062), V(0, -0.048, 0.054), 0.0135, 0.0170), 0.008, 2)
    for uu, vv in ((0.052, 0.106), (0.090, 0.030), (0.092, -0.040), (0.064, -0.106)):
        s.piu(np.linalg.norm(lq - V(uu, vv, 0.018 + 0.40 * (0.108 - uu)), axis=1) - 0.0120, 0.002, 6)
    for vv in (-0.062, 0.062):                                  # i cardini, e dall'altra parte il chiavistello
        s.piu(capsula(p, V(-0.120, 2.205 + vv - 0.018, 0.104), V(-0.120, 2.205 + vv + 0.018, 0.104), 0.0190, 0.0190), 0.003, 6)
    s.piu(catena(l, [(0.092, -0.004, 0.030), (0.122, -0.006, 0.032), (0.138, -0.040, 0.034)], [0.0130, 0.0125, 0.0120], 0.003), 0.003, 6); s.piu(np.linalg.norm(l - V(0.140, -0.050, 0.034), axis=1) - 0.0185, 0.003, 6)
    # la barba di metallo colato
    for x0, lungo, piega in ((0.0, 0.158, 0.004), (0.026, 0.128, 0.010), (-0.025, 0.138, -0.008), (0.050, 0.098, 0.014), (-0.049, 0.106, -0.012), (0.072, 0.064, 0.012), (-0.070, 0.072, -0.014)):
        av = 0.128 + 0.32 * (0.09 - abs(x0)); s.piu(catena(p, *curva([(x0, 2.096, av - 0.030), (x0, 2.066, av), (x0 + piega, 2.074 - lungo * 0.55, av + 0.006), (x0 + piega * 0.4, 2.078 - lungo, av - 0.006)], [0.0180, 0.0215, 0.0165, 0.0085]), 0.004), 0.009, 5)
    # la cresta: una fiamma di rame che nasce dal telaio e corre indietro sul cranio
    q = specchia(p); s.piu(catena(p, *curva([(0, 2.338, 0.080), (0, 2.380, 0.020), (0, 2.366, -0.080), (0, 2.292, -0.158)], [0.018, 0.022, 0.021, 0.012]), 0.004), 0.006, 4)
    for x0, y0, z0, dx, dy, dz, r in ((0.0, 2.346, 0.072, 0.0, 0.150, -0.030, 0.034), (0.040, 2.336, 0.070, 0.030, 0.108, -0.020, 0.028), (0.078, 2.306, 0.064, 0.052, 0.072, -0.014, 0.024), (0.0, 2.376, -0.010, 0.0, 0.132, -0.086, 0.033), (0.0, 2.352, -0.086, 0.0, 0.100, -0.128, 0.031), (0.0, 2.292, -0.146, 0.0, 0.048, -0.118, 0.026)):
        b = 0.018 if x0 > 0 else 0.0; s.piu(catena(q, *curva([(x0, y0, z0), (x0 + dx * 0.3 - b * 0.4, y0 + dy * 0.5, z0 + dz * 0.25), (x0 + dx, y0 + dy, z0 + dz)], [r, r * 0.80, 0.006]), 0.004, schiaccia=(1.25, 1, 1) if x0 == 0 else (1, 1, 1.35)), 0.010, 4)
    return s.fine(0.0012, 41, 14.0)


busto.importa = lambda P: np.interp(P[:, 2], [-0.10, 0.10, 0.20], [0.75, 1.0, 2.2])       # il muso del drago conta più della schiena, che sta dietro il mantice
testa.importa = lambda P: np.interp(P[:, 2], [-0.05, 0.06, 0.11], [0.70, 1.0, 2.6])       # e la maschera più della nuca


# ------------------------------------------------------------------ vita e bacino
def vita(p, st):
    """Un soffietto di cuoio: la pancia che respira. In guardia il busto sta piegato di 28 gradi sulla vita e arretrato di quindici centimetri: il soffietto è scolpito già
    aperto a ventaglio, con le pieghe attorno a un perno davanti alla pancia. In cima è tagliato più storto del busto: dietro gli entra dentro, e nella corsa non si apre."""
    s = Coccio(p); x, y, z = p.T; dy, dz = y - 1.262, 0.228 - z; f = np.degrees(np.arctan2(dy, dz)); ro = np.hypot(dy, dz)
    piega = 0.022 * (np.abs((f / 5.6) % 1.0 * 2 - 1) - 0.5) * liscio(0.05, 0.22, ro); ff = [0, 14, 28, 50]; q = np.stack([x, y, ro], 1)
    s.piu(np.maximum(ovale(q, (0, np.interp(f, ff, [0.233, 0.300, 0.352, 0.378])), np.interp(f, ff, [0.214, 0.206, 0.204, 0.196]) + piega, np.interp(f, ff, [0.180, 0.168, 0.162, 0.158]) + piega), np.maximum(-dy, (y - 1.345 - 1.11 * (0.07 - z)) / 1.494)), 0, 1)
    return s.fine(0.002, 51, 12.0)


def bacino(p, st):
    """La cintura di ghisa con la fiamma per fibbia, i ferri del mestiere appesi ai fianchi, il lembo del grembiule bruciato."""
    s = Coccio(p); q = specchia(p); x, y, z = p.T; zc = -0.030; a = np.arctan2(x, z - zc)
    s.piu(np.maximum(ovale(p, (0, zc), np.interp(y, [1.12, 1.22, 1.38], [0.150, 0.216, 0.216]), np.interp(y, [1.12, 1.22, 1.38], [0.140, 0.180, 0.180])), fra(p, 1.130, 1.375)), 0, 1)
    fascia = ovale(p, (0, zc), 0.240, 0.202); s.piu(np.maximum(np.abs(fascia) - 0.020, np.abs(y - 1.318) - 0.046), 0.004, 3)
    for yy in (1.278, 1.358):
        s.piu(np.maximum(np.abs(fascia - 0.012) - 0.016, np.abs(y - yy) - 0.0105), 0.003, 6)
    # il grembiule, davanti e dietro: orlo bruciato
    for l, giu in ((1, 0.985), (-1, 1.020)):
        k = z * l - (0.150 + 0.12 * np.clip(1.24 - y, 0, 1) * (1.0 if l > 0 else 0.8)) - zc * l; orlo = giu + 0.030 * rumore(p * V(1, 0, 0), 16.0, 5 + l) + 0.35 * x * x; s.piu(np.maximum(np.maximum(np.abs(k + 0.9 * x * x) - 0.0115, np.abs(x) - 0.128 - 0.06 * (1.24 - y)), np.maximum(orlo - y, y - 1.290)), 0.010, 1)
    # la fibbia: una placca di ghisa con la fiamma di rame
    k = z - 0.196; s.piu(np.maximum(np.hypot(x / 1.12, y - 1.312) - 0.070, np.abs(k) - 0.017) - 0.003, 0.004, 3); s.piu(np.maximum(np.abs(np.hypot(x / 1.12, y - 1.312) - 0.066) - 0.0100, np.abs(k - 0.010) - 0.017), 0.003, 6)
    for x0, y0, x1, y1, r in ((0.0, 1.286, 0.0, 1.362, 0.026), (0.020, 1.284, 0.040, 1.334, 0.018), (-0.020, 1.284, -0.040, 1.334, 0.018)):
        s.piu(catena(p, [(x0, y0, 0.216), ((x0 + x1) / 2 + 0.006 * np.sign(x1), (y0 + y1) / 2, 0.220), (x1, y1, 0.214)], [r, r * 0.72, 0.005], 0.004), 0.004, 4)
    # le tenaglie sul fianco sinistro, il martello e lo scalpello sul destro
    c = V(0.268, 1.300, -0.010)
    for l in (-1, 1):
        s.piu(catena(p, *curva([(0.292, 1.330, -0.02 + l * 0.030), (0.300, 1.215, -0.02 + l * 0.020), (0.306, 1.130, -0.02 - l * 0.004), (0.310, 1.085, -0.02 - l * 0.030), (0.312, 1.030, -0.02 - l * 0.026), (0.312, 1.000, -0.02 - l * 0.006)], [0.0125, 0.0125, 0.0150, 0.0145, 0.0125, 0.0100]), 0.003), 0.002, 2)
    s.piu(capsula(p, V(0.296, 1.130, -0.02), V(0.320, 1.130, -0.02), 0.0190, 0.0190), 0.002, 6); s.piu(scatola(p, (0.286, 1.262, -0.020), (0.016, 0.022, 0.060), 0.008), 0.004, 1)
    s.piu(capsula(p, V(-0.284, 1.340, 0.020), V(-0.306, 1.060, 0.034), 0.0140, 0.0125), 0.002, 9); s.piu(scatola(p, (-0.288, 1.330, 0.021), (0.032, 0.034, 0.064), 0.010), 0.003, 3)
    s.piu(capsula(p, V(-0.276, 1.310, -0.080), V(-0.300, 1.090, -0.086), 0.0140, 0.0125), 0.002, 2); s.piu(scatola(p, (-0.300, 1.085, -0.086), (0.010, 0.030, 0.022), 0.005), 0.004, 2)
    s.scava(np.maximum(ovale(p, (0, zc), 0.186, 0.150), 1.340 - y)); return s.fine(0.0016, 61, 12.0)


# ------------------------------------------------------------------ le gambe
def coscia(p, st):
    """Un tubo di lamiera ribattuta; davanti e di fuori il grembiule da maniscalco, diviso in due, con l'orlo mangiato dal fuoco e i buchi delle faville."""
    s = Coccio(p); x, y, z = p.T; c = V(0.158, -0.046); dx, dz = x - c[0], z - c[1]; r = np.hypot(dx, dz); a = np.arctan2(dx, dz); hh, rr = [0.70, 0.78, 1.00, 1.18, 1.28], [0.112, 0.120, 0.138, 0.140, 0.114]; R = np.interp(y, hh, rr)
    s.piu(np.maximum(r - R, fra(p, 0.715, 1.262)), 0, 2)
    for yy in (0.756, 0.862):
        s.piu(np.maximum(np.abs(r - np.interp(yy, hh, rr) - 0.003) - 0.012, np.abs(y - yy) - 0.0155), 0.003, 3)
    svasa = 0.010 + 0.058 * np.clip((1.05 - y) / 0.32, 0, 1) ** 1.4; g = np.stack([a, a * 0, a * 0], 1); orlo = 0.700 + 0.090 * rumore(g, 2.4, 9) + 0.045 * rumore(g, 7.0, 4); onda = 0.010 * np.cos(a * 6.0 + 0.6) * np.clip((1.12 - y) / 0.35, 0, 1); lembo = r - R - svasa - onda
    s.piu(np.maximum(np.maximum(np.abs(lembo) - 0.0115, (np.abs(a - 0.55) - 1.32) * 0.13), np.maximum(orlo - y, y - 1.268)), 0.004, 1)
    s.piu(np.maximum(np.maximum(np.abs(lembo - 0.007) - 0.0125, (np.abs(a - 0.55) - 1.34) * 0.13), np.abs(y - 1.236) - 0.022), 0.003, 1)          # la cinta cucita in cima
    for an, h, q in ((0.18, 0.905, 0.024), (0.46, 0.842, 0.017), (1.28, 0.935, 0.020), (-0.34, 0.830, 0.016)):
        s.meno(np.maximum(np.hypot((a - an) * 0.150, (y - h) * 0.85) - q * (0.75 + 0.5 * rumore(p, 60.0, 3)), np.abs(lembo) - 0.05), 0.003)
    for yy in (0.985, 1.120):
        s.piu(np.maximum(np.maximum(np.abs(r - R - 0.012) - 0.0125, np.abs(y - yy - 0.03 * np.sin(a)) - 0.0165), 1.75 - np.abs(np.arctan2(np.sin(a - 0.55), np.cos(a - 0.55)))), 0.003, 1)
    if not st.get('senza_tasca'):                               # sulla sinistra una tasca coi ferri: due scalpelli e una lima
        m = giro(1, 40.0); o = (p - V(c[0], 0, c[1])) @ m; f0 = 0.170; s.piu(scatola(o, (0.0, 0.960, f0), (0.058, 0.066, 0.020), 0.010), 0.006, 1); s.piu(scatola(o, (0.0, 1.018, f0 + 0.006), (0.061, 0.0135, 0.0225), 0.006), 0.003, 1)
        for xx, h, mm in ((-0.035, 1.108, 9), (0.001, 1.140, 6), (0.036, 1.096, 9)):
            s.piu(capsula(o, V(xx, 0.990, f0 + 0.004), V(xx * 1.15, h, f0 + 0.010), 0.0135, 0.0165), 0.002, mm)
    s.scava(np.maximum(r - R + 0.018, 1.215 - y)); s.scava(np.maximum(r - R + 0.016, y - 0.760)); return s.fine(0.0018, 71, 12.0)


def _pila(p, y0, y1):
    """La gamba di muratura: quanto si è fuori dal pilastro, l'angolo attorno, l'asse."""
    y = p[:, 1]; zc = np.interp(y, [0.124, 0.713], [-0.105, -0.050]); dx, dz = p[:, 0] - 0.156, p[:, 2] - zc; R = np.interp(y, [0.10, 0.20, 0.42, 0.62, 0.72], [0.146, 0.138, 0.126, 0.118, 0.106])
    return ((np.abs(dx) ** 3.2 + np.abs(dz) ** 3.2) ** (1 / 3.2) - R), np.arctan2(dx, dz), dx, dz, R


def stinco(p, st):
    """Un pilastro di mattoni cerchiato di ferro, con una bocchetta accesa davanti: ogni gamba è un piccolo forno. Sul ginocchio una borchia."""
    s = Coccio(p); x, y, z = p.T; d, a, dx, dz, R = _pila(p, 0.1, 0.7); fila = np.floor(y / HB); k = np.floor(a / (2 * np.pi) * 6 + 0.5 * (fila % 2)); n = np.sin(fila * 12.9898 + k * 78.233 + 7.0) * 43758.5453; n = n - np.floor(n)
    s.piu(np.maximum(d - 0.008 * (n - 0.5), fra(p, 0.135, 0.690)), 0, 0)
    for yy, m in ((0.176, 3), (0.560, 3)):
        s.piu(np.maximum(np.abs(d - 0.006) - 0.015, np.abs(y - yy) - 0.021), 0.003, m)
    # la bocchetta
    ff = dz - R; arco = np.maximum(np.hypot(dx, np.maximum(y - 0.400, 0)) - 0.046, 0.300 - y); s.piu(np.maximum(np.abs(arco - 0.010) - 0.012, np.maximum(-0.04 - ff, ff - 0.020)), 0.003, 6); s.scava(np.maximum(arco, np.maximum(-0.050 - ff, ff - 0.05)))
    # il ginocchio
    s.piu(np.maximum(ellissoide(p, (0.152, 0.702, 0.022), (0.092, 0.092, 0.070)), -0.01 - z), 0.004, 2); s.piu(_vicino(p, (0.152, 0.702, 0.078), 0.12, lambda q: anello(q, (0.152, 0.702, 0.070), 2, 0.050, 0.0125)), 0.003, 6); s.piu(ellissoide(p, (0.152, 0.702, 0.092), (0.026, 0.026, 0.024)), 0.004, 3)
    s.scava(np.maximum(d + 0.024, 0.640 - y)); return s.fine(0.0018, 81, 12.0)


def piede(p, st):
    """Uno scarpone di ghisa: la suola, il puntale imbullonato, il collo."""
    s = Coccio(p); x, y, z = p.T; corpo = fondi(ellissoide(p, (0.160, 0.074, -0.040), (0.106, 0.096, 0.158)), scatola(p, (0.166, 0.058, 0.078), (0.104, 0.058, 0.122), 0.048), 0.03); s.piu(np.maximum(corpo, -y), 0, 3)
    s.piu(np.maximum(np.abs(np.hypot(x - 0.156, z + 0.104) - 0.118) - 0.018, np.abs(y - 0.140) - 0.024), 0.010, 1)
    s.piu(np.maximum(np.maximum(corpo - 0.010, 0.066 - z), np.maximum(-y, y - 0.125)), 0.003, 2); s.piu(np.maximum(np.maximum(corpo - 0.018, y - 0.028), -y), 0.003, 3)
    s.piu(np.maximum(np.maximum(np.abs(corpo - 0.014) - 0.013, np.abs(z - 0.070) - 0.014), np.maximum(0.030 - y, y - 0.170)), 0.003, 6)        # una fascia di rame dove finisce
    return s.fine(0.0014, 91, 14.0)


# ------------------------------------------------------------------ le braccia
def braccio(p, st):
    """Un tubo da stufa a costole, col gomito a palla di rame."""
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - np.interp(x, [0.30, 0.58], [1.922, 1.898]), p[:, 2] + 0.088; r = np.hypot(h, f); hh, rr = [0.27, 0.36, 0.48, 0.575], [0.104, 0.118, 0.110, 0.092]; R = np.interp(x, hh, rr); s.piu(np.maximum(r - R, np.maximum(0.270 - x, x - 0.575)), 0, 2)
    for xx in (0.400, 0.455, 0.510):
        s.piu(np.hypot(r - np.interp(xx, hh, rr), x - xx) - 0.0165, 0.004, 2)
    s.piu(np.linalg.norm(p - V(*GOMITO), axis=1) - 0.090, 0.004, 6); s.scava(np.maximum(r - 0.080, x - 0.305)); return s.fine(0.0014, 101, 12.0)


def avambraccio(p, st):
    """Un guanto da fornaio, di ferro: largo come un secchio, coi cerchi di rame (le feritoie accese le disegna la pelle: buchi così piccoli verrebbero a denti)."""
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; r = np.hypot(h, f); hh, rr = [0.60, 0.66, 0.76, 0.86, 0.925], [0.098, 0.122, 0.140, 0.144, 0.160]; R = np.interp(x, hh, rr); s.piu(np.maximum(r - R, np.maximum(0.612 - x, x - 0.925)), 0, 2)
    for xx, m, g in ((0.642, 6, 0.013), (0.738, 3, 0.012), (0.905, 6, 0.017)):
        s.piu(np.maximum(np.abs(r - np.interp(xx, hh, rr) - 0.004) - g, np.abs(x - xx) - 0.0180), 0.003, m)
    s.meno(np.maximum(r - R + 0.024, 0.888 - x), 0.004); s.scava(np.maximum(np.abs(r - 0.072) - 0.018, 0.862 - x)); return s.fine(0.0014, 111, 12.0)


def mano(p, st):
    """La mano: un guanto di lame, col dorso a botte e le nocche di rame."""
    s = Coccio(p); s.piu(fondi(ellissoide(p, (0.985, 1.888, -0.077), (0.104, 0.050, 0.084)), ellissoide(p, (0.950, 1.866, -0.030), (0.054, 0.042, 0.046)), 0.02), 0, 0)
    s.piu(np.maximum(ellissoide(p, (0.972, 1.898, -0.080), (0.090, 0.060, 0.092)), 1.906 - p[:, 1]), 0.003, 2)
    for zz in (-0.032, -0.065, -0.100, -0.130):
        s.piu(ellissoide(p, (1.060, 1.906, zz), (0.028, 0.026, 0.0215)), 0.004, 6)
    return s.fine(0.0014, 121, 14.0)


# ------------------------------------------------------------------ il maglio e il mantice (pezzi senza ossa)
def maglio(p, st):
    """Il maglio: un lingotto ancora rovente, stretto nelle spire di un drago di rame che ci dorme sopra. La coda scende attorno all'asta."""
    s = Coccio(p); x, y, z = p.T; yc = 1.280; ro = np.hypot(x, z); s.piu(np.maximum(ro - 0.026, fra(p, -0.86, 1.20)), 0, 3)
    s.piu(np.maximum(ro - 0.0320 - 0.0035 * np.cos(y * 150 + 2 * np.arctan2(x, z)), fra(p, -0.34, 0.30)), 0.003, 1)
    for yy, r in ((-0.36, 0.041), (0.32, 0.041), (0.70, 0.038)):
        s.piu(np.hypot(ro - r + 0.010, (y - yy) * 0.7) - 0.0160, 0.004, 6)
    s.piu(ellissoide(p, (0, -0.885, 0), (0.044, 0.058, 0.044)), 0.006, 3)
    # il lingotto e i due colletti di ghisa
    quadro = ((np.abs(x) ** 4 + np.abs(y - yc) ** 4) ** 0.25); s.piu(np.maximum(quadro - 0.098 + 0.10 * np.clip(np.abs(z) - 0.225, 0, 1), np.abs(z) - 0.245), 0.0, 5)
    for zz in (-0.200, 0.200):
        s.piu(np.maximum(quadro - 0.114, np.abs(z - zz) - 0.024) - 0.003, 0.002, 3)
    # il drago: la coda sull'asta, due giri attorno al lingotto, il collo che sale di fianco, la testa posata in cima
    coda = [(np.sin(b) * 0.046, h, np.cos(b) * 0.046) for b, h in zip(np.linspace(0.3, 0.3 + 2 * np.pi * 1.6, 14), np.linspace(0.78, 1.110, 14))]
    giri = [(np.sin(b) * 0.122, yc + np.cos(b) * 0.122, zz) for b, zz in zip(np.radians([150, 90, 45, 0, -45, -90, -135, -180, -225, -270, -315, -352]), np.linspace(-0.110, 0.062, 12))]
    corpo = [(0.052, 1.140, -0.050)] + giri + [(0.004, yc + 0.140, 0.020)]; tutto, r = curva(coda + corpo, list(np.linspace(0.011, 0.028, 14)) + [0.032, 0.035] + [0.038] * 11 + [0.040], 3); s.piu(catena(p, tutto, r, 0.004), 0.003, 4)
    for i in range(46, len(tutto) - 7, 3):                      # la cresta, dalla parte di fuori
        c = V(*tutto[i]); n = c - V(0, yc, c[2]); n = n / np.linalg.norm(n); av = V(*tutto[i + 1]) - V(*tutto[i - 1]); av = av / np.linalg.norm(av); s.piu(_vicino(p, c, 0.13, lambda q: capsula(q, c + n * 0.024, c + n * 0.066 - av * 0.026, 0.0190, 0.0050)), 0.006, 6)
    k = 1.30; o = (p - V(-0.006, yc + 0.154, 0.058)) / k; q = specchia(o)          # la testa, posata con il muso verso la faccia del maglio
    def testa_(d, tondo, m):
        s.piu(d * k, tondo, m)
    testa_(ellissoide(q, (0, 0.012, 0.012), (0.054, 0.044, 0.070)), 0.012, 4); testa_(ellissoide(q, (0, -0.002, 0.092), (0.041, 0.031, 0.064)), 0.014, 4); testa_(ellissoide(q, (0.021, 0.020, 0.138), (0.020, 0.018, 0.021)), 0.006, 4)
    testa_(ellissoide(q, (0.040, 0.020, 0.040), (0.022, 0.0175, 0.028)), 0.004, 4); testa_(catena(q, *curva([(0.018, 0.040, 0.080), (0.042, 0.049, 0.044), (0.060, 0.054, 0.002), (0.078, 0.086, -0.050)], [0.0110, 0.0155, 0.0160, 0.0045]), 0.004), 0.004, 6)
    testa_(catena(q, *curva([(0.022, 0.046, -0.022), (0.034, 0.080, -0.062), (0.040, 0.088, -0.118)], [0.0170, 0.0135, 0.0045]), 0.004), 0.004, 6)
    testa_(catena(q, *curva([(0.036, -0.008, 0.120), (0.068, -0.012, 0.106), (0.098, -0.042, 0.086), (0.106, -0.082, 0.084)], [0.0100, 0.0100, 0.0095, 0.0070]), 0.003), 0.004, 6)
    testa_(ricciolo(q, (0.050, -0.004, -0.030), (0.95, 0.1, 0.1), 0.026, 1.0, 6.0), 0.004, 4)
    return s.fine(0.0012, 131, 14.0)


def mantice(p, st):
    """Il mantice della schiena: due tavole a goccia, il cuoio a pieghe in mezzo, le borchie, la valvola, i manici. L'attacco è l'origine: il soffietto si apre
    verso -z, e nel gioco respira allungandosi da lì (`capi.gd`)."""
    s = Coccio(p); x, y, z = p.T; t = np.clip((y + 0.260) / 0.460, 0, 1.3); fondo = -0.050 - 0.150 * t; yy = [-0.27, -0.20, -0.10, 0.02, 0.10, 0.16, 0.205]; largo = np.interp(y, yy, [0.040, 0.066, 0.124, 0.180, 0.188, 0.156, 0.070])
    goccia = np.maximum((np.abs(x) - largo) * 0.80, np.maximum(-0.262 - y, y - 0.200)); pieghe = np.abs(((z / fondo) * 4.0) % 1.0 * 2 - 1); s.piu(np.maximum(goccia + 0.012 + 0.022 * pieghe, np.maximum(z, fondo - z)), 0, 1)
    s.piu(np.maximum(goccia, np.abs(z + 0.006) - 0.0140) - 0.003, 0.003, 9); k = z - fondo; s.piu(np.maximum(goccia, np.abs(k) - 0.0150) - 0.003, 0.003, 9)
    for h, l in ((-0.150, 0.075), (0.128, 0.150)):              # le due traverse di ferro
        s.piu(np.maximum(np.maximum(np.abs(y - h) - 0.0155, np.abs(x) - l - 0.012), np.abs(k + 0.018) - 0.0125) - 0.001, 0.002, 2)
        for l_ in (-l, 0.0, l):
            s.piu(np.linalg.norm(np.stack([x - l_, y - h, k + 0.030], 1), axis=1) - 0.0150, 0.002, 6)
    ro = np.hypot(x, y - 0.006); s.piu(np.maximum(np.abs(ro - 0.066) - 0.0120, np.abs(k + 0.018) - 0.0120), 0.002, 6); s.piu(np.maximum(ro - 0.058, np.abs(k + 0.014) - 0.0090), 0.002, 1); s.piu(np.linalg.norm(np.stack([x, y - 0.006, k + 0.024], 1), axis=1) - 0.0165, 0.003, 6)
    for i in range(16):                                         # le borchie che tengono il cuoio
        h = -0.215 + 0.0560 * (i // 2); l = np.interp(h, yy, [0.040, 0.066, 0.124, 0.180, 0.188, 0.156, 0.070]) - 0.016; l = l if i % 2 else -l; f0 = -0.050 - 0.150 * min(max((h + 0.260) / 0.460, 0), 1.3); s.piu(_vicino(p, (l, h, f0 - 0.017), 0.05, lambda q: np.linalg.norm(q - V(l, h, f0 - 0.017), axis=1) - 0.0125), 0.002, 6)
    for l in (-1, 1):                                           # i manici
        s.piu(capsula(p, V(l * 0.066, 0.170, -0.196), V(l * 0.092, 0.262, -0.232), 0.0185, 0.0165), 0.004, 9); s.piu(np.linalg.norm(p - V(l * 0.093, 0.266, -0.234), axis=1) - 0.0215, 0.003, 6)
    s.piu(capsula(p, V(0, -0.240, -0.026), V(0, -0.320, -0.006), 0.044, 0.026), 0.006, 3)
    return s.fine(0.0010, 141, 14.0)


MONTA = {'mantice_yan': ((0.0, 1.640, -0.268), -15.0)}         # dove si attacca al petto e di quanto pende (gli stessi numeri in capi.gd, dove cresce di 1,22)


# ------------------------------------------------------------------ le tabelle (terrecotte.py)
FIGURE = {'yan_1': {'fam': 'yan', 'seme': 1, 'testa': testa, 'dita': 1.4, 'destra': {'spalla': {'crogiolo': True}, 'coscia': {'senza_tasca': True}}}}

PARTI = {'yan': {
    'busto': (0, 'chest', busto, (-0.44, 1.29, -0.40), (0.44, 2.05, 0.46), 0.0080, 10150, False),
    'camino_a': (1, 'chest', camino_alto, (-0.02, 1.66, -0.96), (0.58, 3.04, 0.00), 0.0088, 2400, False),
    'camino_f': (1, 'chest', camino_ferro, (-0.64, 1.70, -0.76), (0.02, 2.68, -0.04), 0.0088, 2400, False),
    'camino_r': (1, 'chest', camino_rotto, (0.12, 1.69, -0.52), (0.62, 2.40, -0.02), 0.0088, 900, False),
    'spalla': (2, 'shoulder_L', spalla, (0.12, 1.70, -0.33), (0.74, 2.32, 0.14), 0.0078, 2200, True),
    'vita': (6, 'spine', vita, (-0.27, 1.23, -0.42), (0.27, 1.67, 0.23), 0.0088, 900, False),
    'bacino': (3, 'hips', bacino, (-0.36, 0.95, -0.30), (0.36, 1.43, 0.27), 0.0078, 3000, False),
    'coscia': (2, 'thigh_L', coscia, (-0.06, 0.66, -0.27), (0.40, 1.31, 0.21), 0.0080, 1800, True),
    'stinco': (7, 'shin_L', stinco, (-0.02, 0.10, -0.28), (0.34, 0.82, 0.17), 0.0075, 1700, True),
    'piede': (7, 'foot_L', piede, (0.00, -0.03, -0.28), (0.32, 0.21, 0.25), 0.0070, 700, True),
    'braccio': (4, 'upper_arm_L', braccio, (0.23, 1.76, -0.23), (0.71, 2.07, 0.06), 0.0078, 1000, True),
    'avambraccio': (4, 'forearm_L', avambraccio, (0.57, 1.69, -0.30), (0.97, 2.10, 0.12), 0.0074, 1640, True),
    'testa': (5, 'head', None, (-0.21, 1.89, -0.32), (0.21, 2.54, 0.23), 0.0058, 4400, False),
    'palmo': (6, 'hand_L', mano, (0.85, 1.80, -0.20), (1.12, 1.97, 0.04), 0.0066, 480, True),
}}

ARMI = {
    'arma_yan': (maglio, (-0.23, -0.98, -0.30), (0.23, 1.58, 0.30), 0.0080, 4000),
    'mantice_yan': (mantice, (-0.23, -0.37, -0.29), (0.23, 0.31, 0.05), 0.0075, 2400),
}

TINTE = {'yan': ((0.40, 0.115, 0.060), (0.115, 0.060, 0.036), (0.17, 0.18, 0.24), (0.060, 0.060, 0.070), (0.09, 0.36, 0.28), (0.0, 0.0, 0.0), (0.56, 0.24, 0.10), (0.16, 0.13, 0.12), (0, 0, 0), (0.22, 0.12, 0.06), (3.2, 1.8, 0.55))}
TINTE['arma_yan'] = TINTE['mantice_yan'] = TINTE['yan']
ACCESI = {5: (2.6, 0.95, 0.16)}                               # solo per l'anteprima: il metallo fuso fa luce
