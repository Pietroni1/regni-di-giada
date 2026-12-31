#!/usr/bin/env python3
"""Il Santuario delle Cento Campanelle (Blocco 36), le cose di corno, bronzo, canna e corda: godot/modelli/luogo_santuario.glb. Salendo si passa sotto sette campane, dalla più piccola e acuta alla più grande e
grave, ognuna appesa a due corna laccate; quello di pietra (i suonatori, la campana grande, l'Albero Bianco) sta in luogo_suonatori.py.

    python3 tools/effetti/luogo_santuario.py [--solo santuario_portale_6 --foto CARTELLA --viste=0:6 --ore gn] [--dentro]      # poi tools/banco/importa.sh

Attrezzi e materie sono quelli di borgo.py; metri veri, y in alto. I portali stanno di traverso alla scala (x), numerati da valle: 0 il più piccolo, 6 il più grande. Le campane pendono dall'origine, così lo script le
fa dondolare; dove si appendono è annotato (`campana`, per ogni portale). Le campane sono fatte per una bocca larga un metro di raggio: la misura vera la dà lo script (`Luogo santuario`, BOCCHE).
"""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import borgo  # noqa: E402
from borgo import (ARGILLA, CARBONE, CARTA, FERRO, FOGLIA, LACCA, LEGNO, LUCE, ORO, PAGLIA, PIETRA, RAME, STOFFA, TAVOLA, Mucchio, al_vento, annota, asse, corda, griglia, letto, penna, pietra, principale, ruota,  # noqa: E402
                   scolpito, segui, selci, telo, tono, tornito, tronco, unisci, verso)
from fantoccio import fili  # noqa: E402
from luogo_fuoco import sasso  # noqa: E402
from scolpisci import V, capsula, ellissoide, fondi, togli  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "../../godot/modelli/luogo_santuario.glb")
DATI = os.path.join(QUI, "../../godot/dati/luogo_santuario.json")
PALI = 1.95                                             # a mezza scala, dove stanno le corna (gli ostacoli del server)


# ------------------------------------------------------------------ le corna
def nodo_alto(i):
    """A che altezza si incrociano le corna del portale numero `i`."""
    return 4.05 + 0.33 * i


def corno(punti, r0, r1, seme):
    """Un corno della bestia che nessuno ha visto: anelli di crescita sempre più fitti verso la punta, laccato di rosso cento anni fa (dove la lacca è saltata si vede l'osso), la punta nera."""
    rng = np.random.default_rng(seme); L = float(np.linalg.norm(np.diff(np.asarray(punti, float), axis=0), axis=1).sum()); n = int(L / 0.052); y = np.linspace(0, L, n); t = y / L
    r = r0 * (1 - t) ** 0.62 * (1 - 0.0) + r1 * t; r = r * (1 + 0.05 * np.exp(-((t - 0.06) / 0.05) ** 2))
    giri = np.cumsum(np.interp(t, [0, 0.5, 1], [1 / 0.34, 1 / 0.25, 1 / 0.15]) * (L / n) * (1 + 0.25 * rng.uniform(-1, 1, n))); f = giri % 1.0                    # gli anelli: un gradino che sale piano e cade di colpo
    alto = np.interp(t, [0, 0.15, 0.78, 0.90], [0.060, 0.054, 0.030, 0.006]) * (r0 / 0.27); orlo = f * liscio(1.0, 0.90, f); a = np.where(t > 0.80, 0.42, np.where(t > 0.755, 0.62, 0.10))
    q = tornito(np.stack([r, y], 1), 15, seme, LACCA, a, 0.02, onda=lambda g, Y: (alto * orlo)[:, None] * (1 + 0.35 * np.sin(g * 2 + Y * 1.7 + seme)) + 0.010 * np.sin(g * 3 + Y * 2.3 + seme) * (1 - t)[:, None])
    return segui(q.posa((0, 0, 0), (90, 0, 0)), punti, (0, 0, 1), (0.0, 55.0 * (1 if seme % 2 else -1)))


def giro_di_corda(c, a, b, asse_, r, seme, m=PAGLIA, tinta=0.35, giri=1.0, passo=0.0):
    """Una spira di corda attorno a `c`: mezzi assi `a` e `b` nel piano di traverso ad `asse_`, che avanza di `passo` a giro."""
    t = np.linspace(0, 2 * np.pi * giri, int(17 * giri)); R = verso(asse_); P = np.stack([a * np.cos(t), b * np.sin(t), passo * t / (2 * np.pi)], 1) @ R.T + V(*c); return corda(P, r, seme, 7, 0.10, m, tinta)


def striscia(lungo_, largo, seme, a=0.5, onda=0.03):
    t = np.linspace(0, 1, 7)[:, None]; u = np.linspace(-0.5, 0.5, 3)[None]; X = u * largo * (1 - 0.12 * t); return al_vento(telo(np.stack([X + onda * 0.6 * np.sin(t * 4 + seme), np.broadcast_to(-t * lungo_, X.shape), np.broadcast_to(onda * np.sin(t * 5 + seme * 2), X.shape)], -1), seme, 0.004, STOFFA, a))


def portale(i):
    """Due corna piantate ai lati della scala, che si incrociano in cima; dove si toccano le lega una corda grossa come un polso, e dal nodo pende la campana."""
    M = Mucchio(); rng = np.random.default_rng(500 + i); H = nodo_alto(i); s = 0.86 + 0.055 * i; r0 = 0.235 * s + 0.02
    for l in (-1, 1):                                                                       # ognuna storta a modo suo
        st = lambda k, q=0.10: q * rng.uniform(-1, 1); z = 0.15 * l * s
        P = [(l * PALI, -0.45, 0.0), (l * (PALI + 0.16), 0.55, st(0, 0.05)), (l * (PALI + 0.36 + st(1)), H * 0.37, st(2, 0.14)), (l * (PALI + 0.22 + st(3)), H * 0.62, z * 0.4 + st(4, 0.12)), (l * (1.18 + st(5, 0.08)), H * 0.87, z), (l * 0.16, H + 0.02, z), (-l * (0.62 + st(6, 0.06)), H + 0.40 + st(7, 0.08), z * 1.1),
             (-l * (1.06 + st(8, 0.16)), H + 0.98 + st(9, 0.12), z + st(10, 0.12)), (-l * (1.13 + st(11, 0.25)), H + 1.52 * s + st(12, 0.16), z + st(13, 0.22))]
        M += corno(P, r0, 0.012, 510 + i * 4 + (l > 0))
        for k in range(5 if i > 2 else 4):                                                  # le pietre che lo rincalzano, e la ghiera di rame al piede
            g = 2 * np.pi * k / 5 + rng.uniform(-0.2, 0.2); d = r0 + 0.12 + 0.03 * rng.random(); M += sasso(rng.uniform(0.13, 0.20), rng.uniform(0.16, 0.30), 540 + i * 10 + k + 5 * (l > 0), rng.uniform(0.2, 0.7)).posa((l * PALI + np.sin(g) * d, -0.05, np.cos(g) * d), (0, np.degrees(g) + 20, 0))
        M += tornito([(r0 + 0.030, 0.30), (r0 + 0.048, 0.34), (r0 + 0.040, 0.46), (r0 + 0.052, 0.50), (r0 + 0.018, 0.53)], 16, 530 + i + l, RAME, 0.55, 0.02).posa((l * (PALI + 0.085), 0.0, 0.0), (0, 0, -8 * l))
    M.conta("corna")
    c = V(0, H + 0.13, 0); r = 0.034 * s + 0.004; e = 0.36 * s                              # la legatura: spire in croce, poi quelle in mezzo che la stringono, il nodo davanti
    for k in range(4):
        M += giro_di_corda(c + V((k - 1.5) * 0.050, (k - 1.5) * 0.020, 0), e * 0.80, e * 0.92, (1, 0.62, 0), r, 560 + k, giri=1.05, passo=0.03); M += giro_di_corda(c + V((k - 1.5) * 0.050, (1.5 - k) * 0.020, 0), e * 0.80, e * 0.92, (1, -0.62, 0), r, 565 + k, giri=1.05, passo=0.03)
    for k in range(3):
        M += giro_di_corda(c + V((k - 1) * 0.070, 0, 0), e * 0.62, e * 0.86, (1, 0.05 * (k - 1), 0.05), r * 1.05, 570 + k, tinta=0.55)
    f = c + V(0.02, -0.02, e * 0.90)
    M += giro_di_corda(f, 0.085 * s, 0.075 * s, (0.5, 0.3, 1), r * 1.15, 575); M += giro_di_corda(f + V(0.01, 0.0, 0.02), 0.070 * s, 0.085 * s, (-0.6, 0.5, 1), r * 1.15, 576)
    for k, (dx, l_) in enumerate(((-0.10, 0.62), (0.13, 0.80))):                            # i due capi, sfilacciati
        P = [f + V(dx * 0.2, 0, 0.03), f + V(dx, -0.10 * s, 0.09), f + V(dx * 1.3, -l_ * 0.55 * s, 0.07), f + V(dx * 1.2, -l_ * s, 0.06)]; M += corda(P, r * 0.92, 577 + k, 7, 0.09, PAGLIA, 0.35); M += fili(tuple(P[-1]), (0.02, -1, 0), 12, 0.20 * s, 0.22, 580 + k, 0.010, (0.02, 0.0, 0.02), 0.5)
    giu = 0.30 + 0.05 * i; M += corda([c + V(0, -0.02, 0), c + V(0, -giu * 0.5, 0.0), c + V(0, -giu - 0.20, 0)], r * 0.85, 585, 7, 0.10, PAGLIA, 0.45); annota("campana", "santuario_portale_%d" % i, tuple(c + V(0, -giu - 0.16, 0)))
    for k in range(3 + i // 2):                                                              # le strisce di chi ha chiesto qualcosa
        l = (-1) ** k; q = 0.30 + 0.17 * k; M += striscia(rng.uniform(0.34, 0.56), 0.055, 590 + k, (0.5, 0.5, 0.0)[k % 3]).posa(tuple(c + V(l * q * 1.05, -0.10 - 0.26 * q * q, 0.13 * s * -l + 0.10)), (0, rng.uniform(-40, 40), 0))
    M += corda([c + V(-0.95, -0.36, 0.12), c + V(-0.45, -0.14, 0.24), c + V(0, -0.06, e * 0.86), c + V(0.45, -0.14, 0.05), c + V(0.95, -0.36, -0.10)], 0.014, 598, 5, 0.12, STOFFA, 0.0); M.conta("corda")
    return M.finisci(0.055, parla="portale %d" % i, lungo=4.0)


# ------------------------------------------------------------------ le campane
def _fregi():
    """I sette fregi, ognuno una figura (distanza nel piano: u di traverso, v in su, larga e alta circa uno) che si ripete tutt'attorno: onde, nuvole, pesci, foglie, uccelli, mani, luna."""
    c = lambda u, v, x, y, r: np.hypot(u - x, v - y) - r; uni = lambda *d: np.minimum.reduce(d)
    st = lambda u, v, a, b, r: np.hypot(u - (a[0] + (b[0] - a[0]) * (t := np.clip(((u - a[0]) * (b[0] - a[0]) + (v - a[1]) * (b[1] - a[1])) / max((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2, 1e-9), 0, 1))), v - (a[1] + (b[1] - a[1]) * t)) - r
    onde = lambda u, v, k: uni(np.abs(c(u, v, 0, -0.42, 0.62)) - 0.055, np.abs(c(u, v, 0, -0.42, 0.40)) - 0.050, c(u, v, 0, -0.42, 0.17))
    nuvole = lambda u, v, k: uni(c(u, v, -0.24, -0.06, 0.20), c(u, v, 0.04, 0.10, 0.25), c(u, v, 0.29, -0.05, 0.17), st(u, v, (-0.42, -0.22), (0.44, -0.22), 0.055))
    def pesci(u, v, k):
        w = v - 0.10 * np.sin(u * 5.0); return uni(np.hypot((u + 0.05) / 1.9, w) - 0.150, np.maximum(st(u, w, (0.24, 0), (0.44, 0.17), 0.055), -9), st(u, w, (0.24, 0), (0.44, -0.17), 0.055), st(u, w, (-0.06, 0.12), (0.06, 0.26), 0.04))
    foglie = lambda u, v, k: np.maximum(uni(np.maximum(c(u, v, -0.26, 0, 0.46), c(u, v, 0.26, 0, 0.46)), st(u, v, (0, -0.5), (0, -0.3), 0.035)), -(np.minimum(np.abs(u), np.abs(np.abs(u) * 1.0 - ((v + 0.5) % 0.17) * 0.9 + 0.02)) - 0.012))
    uccelli = lambda u, v, k: uni(st(u, v, (0, 0.02), (-0.24, 0.20), 0.055), st(u, v, (-0.24, 0.20), (-0.46, 0.06), 0.032), st(u, v, (0, 0.02), (0.24, 0.20), 0.055), st(u, v, (0.24, 0.20), (0.46, 0.06), 0.032), st(u, v, (0, 0.10), (0, -0.12), 0.070), st(u, v, (0, -0.12), (-0.10, -0.32), 0.028), st(u, v, (0, -0.12), (0.10, -0.32), 0.028))
    def mani(u, v, k):
        w = u * np.where(k % 2 == 1, 1.0, -1.0); d = st(w, v, (0, -0.24), (0, -0.06), 0.165)
        for j, (x, l) in enumerate(((-0.135, 0.29), (-0.045, 0.40), (0.045, 0.38), (0.13, 0.27))): d = uni(d, st(w, v, (x, 0.02), (x * 1.28, l), 0.036))
        return uni(d, st(w, v, (0.12, -0.20), (0.30, 0.03), 0.040))
    def luna(u, v, k):                                                                      # le otto facce: nuova (un anello), crescente, piena, calante
        f = k % 8; pieno = c(u, v, 0, 0, 0.33); taglio = np.array([9.0, 0.16, 0.33, 0.52, 9.0, -0.52, -0.33, -0.16])[f]; return np.where(f == 0, np.abs(pieno) - 0.030, np.where(f == 4, pieno, np.maximum(pieno, -(np.hypot(u + taglio, v) - 0.33))))
    return [onde, nuvole, pesci, foglie, uccelli, mani, luna]


FREGI = _fregi()
CORPO = [(0.42, -0.18), (0.50, -0.27), (0.585, -0.38), (0.625, -0.55), (0.655, -0.85), (0.700, -1.15), (0.780, -1.45), (0.890, -1.70), (0.985, -1.88)]                                              # il profilo, per una bocca di raggio uno
BANDA = (-0.98, 0.60)                                   # il mezzo del fregio e quanto è alto


def profilo(y):
    q = np.array(CORPO)[::-1]; return np.interp(y, q[:, 1], q[:, 0])


def campana(i):
    """Una campana: la bocca a petali, il fregio suo, la corona fatta di due rondini che si toccano col becco. Verde nelle pieghe, lucida dove i nastri la sfregano."""
    n = (16, 7, 7, 10, 7, 9, 8)[i]; spesso = 0.075; petali = 8; h = BANDA[1]
    def f(p):
        x, y, z = p.T; g = np.arctan2(x, z); r = np.hypot(x, z); pet = np.cos(petali * g); giu = liscio(-1.35, -1.90, y); R = profilo(y) + 0.055 * pet * giu; lab = -1.90 - 0.075 * pet; fuori = (r - R) * 0.93; dentro = (r - R + spesso + 0.05 * giu) * 0.93
        cima = (y + 0.195 + 0.36 * r * r) * 0.92; guscio = -fondi(-fuori, -cima, 0.05); guscio = np.maximum(np.maximum(guscio, -np.maximum(dentro, cima + 0.11)), lab - y)
        k = np.floor(g / (2 * np.pi / n)); u = ((g / (2 * np.pi / n)) % 1.0 - 0.5) * (2 * np.pi / n) * R / h; v = (y - BANDA[0]) / h; fig = FREGI[i](u, v, k.astype(int) % 8) * h; ril = 0.030 * liscio(0.020, -0.012, fig) * (np.abs(v) < 0.56)
        for yy, a_ in ((BANDA[0] + h * 0.60, 0.022), (BANDA[0] - h * 0.60, 0.022), (-0.44, 0.018), (-1.62, 0.026)):                                                                                        # i cordoni
            ril = np.maximum(ril, np.where(np.abs(y - yy) < 0.030, a_ * np.sqrt(np.clip(1 - ((y - yy) / 0.030) ** 2, 0, 1)), 0))
        ril = np.maximum(ril, 0.020 * (np.abs(np.abs(((g * petali / (2 * np.pi)) + 0.5) % 1.0 - 0.5)) < 0.045) * liscio(-1.58, -1.70, y)); d = guscio - ril * (fuori > -spesso * 0.5)
        q = np.stack([np.abs(x), y, z], 1); ron = np.minimum(ellissoide(q, (0.135, -0.105, 0), (0.125, 0.062, 0.070), None), ellissoide(q, (0.050, -0.045, 0), (0.062, 0.045, 0.045)))              # le rondini: corpo, capo, ali raccolte, coda
        ron = np.minimum(ron, capsula(q, V(0.17, -0.115, 0), V(0.31, -0.215, 0), 0.045, 0.018)); d = fondi(d, fondi(ron, capsula(q, V(0.10, -0.10, 0.055), V(0.29, -0.175, 0.075), 0.040, 0.012), 0.02), 0.02); d = np.minimum(d, np.hypot(np.hypot(x, y - 0.005) - 0.055, z) - 0.018)
        s = np.clip(0.62 - 9.0 * ril + 0.75 * liscio(-1.1, -1.9, y) * 0.4 + 0.5 * (rumore(p, 3.0, 610 + i) - 0.5) - 0.5 * liscio(0.06, 0.0, np.abs(y - lab)), 0.02, 0.95); s = np.where(dentro < 0.02, 0.9, s); return d + 0.004 * (rumore(p, 9.0, 620 + i) - 0.5), {"m": RAME, "a": s}
    fine = (0.030, 0.027, 0.024, 0.021, 0.019, 0.0175, 0.0165)[i]; tr = (500, 700, 1000, 1500, 2200, 3000, 3600)[i]; M = Mucchio(); q = scolpito(f, (-1.12, -2.05, -1.12), (1.12, 0.10, 1.12), fine, tr, luce=(0.03, 0.10, 0.26), seme=600 + i); q.uv[:, 1] += 20; M += q; return M.finisci(0.05, terra=False, togli=False, parla="campana %d" % i, lungo=4.0)


def battaglio():
    """Il battaglio: una pera di legno legata a una corda, e sotto il nastro col voto, che è quello che prende il vento e la fa suonare. Per una bocca di raggio uno; pende dall'origine."""
    M = Mucchio(); M += corda([(0, -0.34, 0), (0.01, -0.9, 0), (0, -1.45, 0)], 0.026, 630, 6, 0.2, PAGLIA, 0.5); M += tornito([(0.0, -1.98), (0.075, -1.95), (0.150, -1.84), (0.165, -1.72), (0.120, -1.56), (0.060, -1.44), (0.0, -1.42)], 13, 631, TAVOLA, 0.55, 0.03)
    M += corda([(0, -1.95, 0), (0.0, -2.20, 0.0)], 0.016, 632, 5, 0.2, STOFFA, 0.0)
    t = np.linspace(0, 1, 9)[:, None]; u = np.linspace(-0.5, 0.5, 4)[None]; X = u * 0.34 * (1 - 0.10 * t); M += al_vento(telo(np.stack([X + 0.03 * np.sin(t * 4), np.broadcast_to(-2.20 - t * 1.35, X.shape), np.broadcast_to(0.05 * np.sin(t * 5), X.shape)], -1), 633, 0.012, STOFFA, 0.0))
    M += al_vento(telo(np.stack([X * 0.62 + 0.03 * np.sin(t * 4) + 0.02, np.broadcast_to(-2.26 - t * 0.85, X.shape), np.broadcast_to(0.05 * np.sin(t * 5) + 0.030, X.shape)], -1), 634, 0.008, STOFFA, 0.5)); return M.finisci(0.05, terra=False, togli=False, parla="battaglio", lungo=2.0)


def campanella():
    """Una delle cento: grande come un pugno, con la linguetta di carta che gira al vento. Pende dall'origine; ce ne sono novantotto uguali, perciò è fatta di pochi triangoli."""
    M = Mucchio(); on = lambda g, y: 0.010 * np.cos(g * 5) * liscio(-0.150, -0.215, y); q = tornito([(0.098, -0.215), (0.077, -0.180), (0.063, -0.130), (0.050, -0.088), (0.022, -0.070), (0.0, -0.068), (0.0, -0.080), (0.045, -0.095), (0.085, -0.205)], 11, 640, RAME, [0.25, 0.45, 0.6, 0.55, 0.35, 0.3, 0.9, 0.9, 0.8], 0.02, onda=on); q.uv[:, 1] += 10; M += q
    M += corda([(0, 0, 0), (0, -0.075, 0)], 0.007, 641, 3, 0.2, STOFFA, 0.0); M += corda([(0, -0.09, 0), (0.004, -0.24, 0), (0, -0.30, 0)], 0.005, 642, 3, 0.2, PAGLIA, 0.5); M += tornito([(0.0, -0.225), (0.024, -0.205), (0.0, -0.185)], 5, 643, TAVOLA, 0.4, 0.0)
    t = np.linspace(0, 1, 6)[:, None]; u = np.array([[-0.5, 0.5]]); X = u * 0.075 * (1 - 0.1 * t); M += al_vento(telo(np.stack([X, np.broadcast_to(-0.30 - t * 0.34, X.shape), np.broadcast_to(0.012 * np.sin(t * 5), X.shape)], -1), 644, 0.003, STOFFA, 0.5)); return M.finisci(0.02, terra=False, togli=False, parla="campanella", lungo=1.0)


# ------------------------------------------------------------------ i pali, le rondini di legno, il filo
def palo():
    """Una canna grossa come una gamba, fasciata di corda, con in cima il perno della rondine (annotato: `rondine`) e il gancio del filo (`filo`)."""
    M = Mucchio(); prof, tinte = [], []; y = -0.40; rng = np.random.default_rng(650); H = 3.36
    while y < H:
        l = rng.uniform(0.40, 0.52) * (1 - 0.05 * y); r = 0.098 - 0.007 * y; fin = min(y + l, H); prof += [(r * 0.985, y + 0.02), (r * 0.965, y + l * 0.5 if y + l < H else (y + H) / 2), (r * 0.99, fin - 0.035), (r * 1.10, fin - 0.012), (r * 1.02, fin)]; tinte += [0.10, 0.22, 0.12, 0.55, 0.65]; y += l
    prof += [(0.045, H + 0.004), (0.0, H - 0.03)]; tinte += [0.9, 0.95]; M += tornito(prof, 15, 651, TAVOLA, tinte, 0.02)
    for y0, k in ((0.42, 5), (2.72, 6)):
        M += giro_di_corda((0, y0, 0), 0.105 - 0.007 * y0, 0.105 - 0.007 * y0, (0, 1, 0), 0.017, 652 + k, giri=k, passo=0.032)
    for k in range(4):
        g = 2 * np.pi * k / 4 + 0.5; M += sasso(0.15, 0.17 + 0.05 * (k % 2), 660 + k, 0.3 + 0.12 * k).posa((np.sin(g) * 0.20, -0.04, np.cos(g) * 0.20), (0, 90 * k, 0))
    M += tronco([(0, H - 0.05, 0), (0, H + 0.20, 0)], [0.020, 0.016], 664, 6, 0.2, 0.0, ("niente", "taglio"), 0.0, TAVOLA); M += striscia(0.46, 0.050, 665, 0.5).posa((0.075, 2.92, 0.05), (0, 40, 0)); M += striscia(0.34, 0.045, 666, 0.0).posa((-0.05, 2.95, 0.07), (0, -30, 0))
    annota("rondine", "santuario_palo", (0, H + 0.19, 0)); annota("filo", "santuario_palo", (0, 3.10, 0)); return M.finisci(0.04, parla="palo", lungo=2.5)


def rondine():
    """La rondine di legno sul palo, le ali aperte: si volta verso il vento, tutte e otto insieme (`gira`). Il corpo è un pezzo solo, le ali e la coda sono assicelle intagliate a penna. Guarda verso +z; il perno è l'origine."""
    def f(p):
        x, y, z = p.T; q = np.stack([np.abs(x), y - 0.10, z], 1); d = ellissoide(q, (0, 0, 0.0), (0.070, 0.062, 0.200)); d = fondi(d, ellissoide(q, (0, 0.036, 0.185), (0.056, 0.052, 0.064)), 0.045); d = fondi(d, capsula(q, V(0, 0.030, 0.23), V(0, 0.018, 0.300), 0.020, 0.005), 0.014)
        d = fondi(d, capsula(q, V(0.035, 0.030, 0.085), V(0.085, 0.040, 0.075), 0.034, 0.024), 0.03); d = togli(d, np.linalg.norm(q - V(0.050, 0.050, 0.205), axis=1) - 0.010, 0.004); d = np.minimum(d, capsula(p, V(0, -0.02, 0), V(0, 0.06, 0), 0.022, 0.026))
        gola = (z > 0.13) & (y < 0.112) & (np.abs(x) < 0.060); return d, {"m": np.where(gola, LACCA, TAVOLA), "a": np.where(gola, 0.25, np.clip(0.45 + 0.6 * (rumore(p, 9.0, 670) - 0.5), 0, 1))}
    M = Mucchio(); q = scolpito(f, (-0.14, -0.05, -0.23), (0.14, 0.22, 0.33), 0.0078, 900, luce=(0.012, 0.03, 0.08), seme=671); q.uv[:, 1] += np.where(q.m == LACCA, 10, 0); M += q
    for l in (-1, 1):
        A, B, C = V(0.055 * l, 0.142, 0.080), V(0.215 * l, 0.190, 0.115), V(0.330 * l, 0.196, 0.050); M += tronco([A, B, C], [0.021, 0.017, 0.009], 672 + l, 6, 0.10, 0.03, ("niente", "punta"), 0.0, TAVOLA)
        for k in range(7):                                                                   # le remiganti: quelle vicine al corpo guardano indietro, le ultime in fuori
            t = k / 6; r = (A * (1 - 2 * t) + B * 2 * t) if t < 0.5 else (B * (2 - 2 * t) + C * (2 * t - 1)); fi = 176 - 50 * t ** 1.2; M += penna(0.165 + 0.150 * t ** 1.5, 0.080 - 0.018 * t, 673 + k + 9 * (l > 0), 5, 0.007, 0.16, 0.45, 0.35, (0, 0.3), 0.04, 0.006, 0.0, TAVOLA, (0.30, 0.75), 0.0, 0.0, True, 1).posa((0, 0, 0), (-3 - 5 * t, l * fi, -l * 9)).posa(r - V(0, 0.004 * k, 0))
        M += penna(0.330, 0.050, 695 + l, 6, 0.007, 0.12, 0.30, 0.45, (0, 0.3), 0.03, 0.006, 0.0, TAVOLA, (0.35, 0.85), 0.0, 0.06 * l, True, 1).posa((0, 0, 0), (2, l * 168, 0)).posa((0.018 * l, 0.100, -0.150))
    return M.finisci(0.02, terra=False, togli=False, parla="rondine", lungo=1.5)


CAMPATA, PANCIA = 5.6, 0.62                             # il filo del file: lo script lo stira sulla campata vera


def filo():
    """La corda fra due pali, coi capi a y = 0 in x = ± mezza campata. Le campanelle le appende lo script, dove dice `appese`: quattordici."""
    M = Mucchio(); P = lambda q: np.stack([(np.asarray(q, float) - 0.5) * CAMPATA, -PANCIA * 4 * np.asarray(q, float) * (1 - np.asarray(q, float)), 0 * np.asarray(q, float)], -1); M += corda(P(np.linspace(0, 1, 17)), 0.019, 680, 6, 0.35, PAGLIA, 0.6); rng = np.random.default_rng(681)
    for k in range(14):
        q = (k + 0.5) / 14; c = P(q); annota("appese", "santuario_filo", tuple(c)); M += giro_di_corda(c, 0.024, 0.024, (1, 0, 0), 0.008, 682 + k, STOFFA, 0.0)
        if k % 3 == 1: M += striscia(rng.uniform(0.20, 0.34), 0.040, 700 + k, (0.5, 0.0, 0.25)[(k // 3) % 3], 0.02).posa(tuple(P(q + 0.5 / 14)), (0, rng.uniform(-50, 50), 0))
    return M.finisci(0.03, terra=False, togli=False, parla="filo", lungo=1.0)


# ------------------------------------------------------------------ per terra e attorno
def piazza():
    """Il lastricato della terrazza: le pietre stanno in cerchi che partono dalla campana grande, come le onde quando suona, sempre più larghi. Il mezzo dei cerchi è annotato (`onde`). Le fughe hanno preso il muschio."""
    M = Mucchio(); c = V(0.0, -4.9); rng = np.random.default_rng(720); con, alti, toni = [], [], []; r = 0.42; giro_ = 0; con.append(np.stack([np.cos(np.linspace(0, 2 * np.pi, 10)[:-1]) * 0.36, c[1] + np.sin(np.linspace(0, 2 * np.pi, 10)[:-1]) * 0.36], 1)); alti.append(0.055); toni.append(tono(3))
    while r < 15.2:
        sottile = giro_ % 4 == 3; w = 0.20 if sottile else (0.46, 0.60, 0.74)[giro_ % 4] * (0.80 + 0.018 * r); n = max(6, int(2 * np.pi * (r + w / 2) / (0.42 if sottile else rng.uniform(0.80, 1.05)))); tagli = (np.arange(n) + rng.uniform(-0.16, 0.16, n) + rng.random()) * 2 * np.pi / n
        for j in range(n):
            a, b = tagli[j], tagli[(j + 1) % n] + (2 * np.pi if j == n - 1 else 0); f = 0.016 + 0.006 * rng.random(); m_ = max(3, int((b - a) * (r + w) / 0.42) + 1); t = np.linspace(a + f / (r + w), b - f / (r + w), m_); mosso = lambda q, s: q + rng.uniform(-0.010, 0.010, len(s))
            est = np.stack([np.sin(t) * mosso(r + w - f, t), np.cos(t) * mosso(r + w - f, t)], 1); t2 = t[::-1]; inn = np.stack([np.sin(t2) * mosso(r + f, t2), np.cos(t2) * mosso(r + f, t2)], 1); P = np.concatenate([est, inn]) + c; d = np.linalg.norm(P, axis=1)
            if d.min() > 9.85: continue
            P = P * np.minimum(1.0, 9.92 / np.maximum(d, 1e-6))[:, None]; m = P.mean(0)
            if np.linalg.norm(P.max(0) - P.min(0)) < 0.16 or (rng.random() < 0.030 and r > 2): continue
            con.append(P); alti.append(0.046 + 0.018 * rng.random() - 0.020 * liscio(8.6, 10.0, np.array([np.linalg.norm(m)]))[0] + (0.016 if sottile else 0.0)); toni.append(tono(3 if sottile else (4 if rng.random() < 0.05 else int(rng.choice([0, 1, 1, 2, 0])))))
        r += w; giro_ += 1
    M += selci(con, alti, toni, 721, 0.030); M += letto(np.linspace(0, 10.4, 15), lambda x, z: 0.020 - 0.09 * liscio(9.7, 10.35, np.hypot(x, z)) + 0.008 * (rumore(np.stack([x.ravel(), 0 * x.ravel(), z.ravel()], 1), 0.8, 722).reshape(x.shape) - 0.5)); annota("onde", "santuario_piazza", (0, 0, c[1]))
    print("   pietre:", len(con)); return M.finisci(0.16, parla="piazza", lungo=3.0)


def incensiere():
    """La conca dell'incenso: una campana capovolta, che non suonerà più, tenuta su da tre rondini di bronzo. La cenere, i bastoncini con la punta accesa."""
    M = Mucchio(); on = lambda g, y: 0.030 * np.cos(g * 8) * liscio(0.80, 1.06, y); q = tornito([(0.10, 0.36), (0.30, 0.38), (0.42, 0.46), (0.47, 0.60), (0.485, 0.80), (0.53, 0.96), (0.62, 1.07), (0.575, 1.075), (0.50, 0.99), (0.0, 0.97)], 34, 730, RAME, [0.8, 0.75, 0.6, 0.5, 0.35, 0.25, 0.1, 0.1, 0.5, 0.8], 0.012, onda=on); q.uv[:, 1] += 10; M += q
    for y, r in ((0.58, 0.482), (0.86, 0.505)):
        M += giro_di_corda((0, y, 0), r, r, (0, 1, 0), 0.014, 731 + int(y * 10)).copia(m=RAME, a=0.3)
    ra = np.linspace(0, 0.52, 7); g = np.linspace(0, 2 * np.pi, 23); R, G = np.meshgrid(ra, g, indexing="ij"); P = np.stack([R * np.sin(G), 0.955 + 0.085 * liscio(0.52, 0.05, R) + 0.010 * np.sin(R * 30 + G * 3), R * np.cos(G)], -1); P[:, -1] = P[:, 0]; M += griglia(P, m=CARBONE, a=0.0, s=0.9).orienta(V(0, 1, 0)).copia(m=ARGILLA, k=0.9)
    from scolpisci import giro
    def ron(p):
        q = np.stack([np.abs(p[:, 0]), p[:, 1], p[:, 2]], 1); d = ellissoide(q, (0, 0.22, 0.02), (0.085, 0.19, 0.095), giro(0, 24)); d = fondi(d, ellissoide(q, (0, 0.40, 0.115), (0.065, 0.062, 0.070)), 0.04); d = fondi(d, capsula(q, V(0, 0.395, 0.17), V(0, 0.375, 0.235), 0.022, 0.006), 0.012); d = fondi(d, capsula(q, V(0.075, 0.30, 0.0), V(0.05, 0.02, -0.13), 0.050, 0.014), 0.03)
        d = fondi(d, capsula(q, V(0.035, 0.07, 0.03), V(0.045, 0.0, 0.06), 0.026, 0.030), 0.02); return d, {"m": RAME, "a": np.clip(0.55 + 0.7 * (rumore(p, 6.0, 735) - 0.5) - 0.3 * liscio(0.3, 0.45, p[:, 1]), 0, 1)}
    r = scolpito(ron, (-0.16, -0.03, -0.18), (0.16, 0.50, 0.26), 0.017, 620, luce=(0.02, 0.05, 0.12), seme=736); r.uv[:, 1] += 20
    for k in range(3):
        g = 2 * np.pi * k / 3; M += r.posa((np.sin(g) * 0.36, 0.0, np.cos(g) * 0.36), (0, np.degrees(g), 0), 1.05)
    rng = np.random.default_rng(737)
    for k in range(9):
        t, d = rng.uniform(0, 6.28), 0.33 * np.sqrt(rng.random()); a = V(np.sin(t) * d, 1.0, np.cos(t) * d); b = a + V(np.sin(t) * 0.06, rng.uniform(0.22, 0.56), np.cos(t) * 0.06); M += corda([a, b], 0.0072, 738 + k, 4, 0.5, TAVOLA, 0.9); M += corda([b, b + (b - a) * 0.05], 0.0095, 750 + k, 4, 0.5, LUCE, 0.35); annota("punte", "santuario_incensiere", tuple(b))
    for k in range(3):
        g = 2 * np.pi * (k + 0.5) / 3; M += sasso(0.10, 0.09, 760 + k, 0.4).posa((np.sin(g) * 0.42, -0.02, np.cos(g) * 0.42))
    return M.finisci(0.035, parla="incensiere", lungo=2.5)


def cassa():
    """La cassa delle offerte, sotto la campana grande: legno nero di mani e d'incenso, la griglia in cima dove cadono le monete, tre campane d'oro intagliate davanti, e la corda che si tira prima di chiedere. Davanti è +z."""
    M = Mucchio(); W, H, D = 0.62, 0.74, 0.40
    for sx in (-1, 1):
        for sz in (-1, 1): M += asse((0.045, H / 2 + 0.05, 0.045), 770 + sx * 2 + sz, 0.012, 0.004, LEGNO, 0.8).posa((sx * W, H / 2 + 0.02, sz * D))
    for k in range(4):
        y = 0.13 + 0.165 * k
        for sz in (-1, 1): M += asse((W, 0.078, 0.022), 776 + k + 5 * (sz > 0), 0.008, 0.004, LACCA, 0.10).posa((0, y, sz * D))
        for sx in (-1, 1): M += asse((D, 0.078, 0.022), 786 + k + 5 * (sx > 0), 0.008, 0.004, LACCA, 0.10).posa((sx * W, y, 0), (0, 90, 0))
    for sz in (-1, 1): M += asse((W + 0.10, 0.035, 0.050), 797 + sz, 0.010, 0.004, LEGNO, 0.7).posa((0, H + 0.045, sz * (D + 0.01)))
    for sx in (-1, 1): M += asse((D + 0.06, 0.035, 0.050), 800 + sx, 0.010, 0.004, LEGNO, 0.7).posa((sx * (W + 0.01), H + 0.045, 0), (0, 90, 0))
    for k in range(7): M += asse((0.030, 0.022, D), 803 + k, 0.007, 0.003, TAVOLA, 0.35).posa(((k - 3) * 0.165, H + 0.030, 0), (0, 0, 45 if k % 2 else 40))
    M += asse((W, 0.01, D), 812, 0.004, 0.0, CARBONE, 0.0).posa((0, H - 0.18, 0)); rng = np.random.default_rng(813)
    for k in range(26): M += tornito([(0.030, 0.0), (0.030, 0.007), (0.0, 0.008)], 9, 814 + k, ORO, rng.uniform(0.0, 0.6), 0.0).posa((rng.uniform(-0.52, 0.52), H - 0.168 + 0.004 * k / 26, rng.uniform(-0.32, 0.32)), (rng.uniform(-14, 14), 0, rng.uniform(-14, 14)))
    for k, x in enumerate((-0.36, 0.0, 0.36)):                                               # tre campanelle d'oro intagliate nel davanti
        M += tornito([(0.088, 0.0), (0.066, 0.035), (0.054, 0.085), (0.040, 0.125), (0.0, 0.140)], 12, 845 + k, ORO, 0.35, 0.02, schiaccia=(1, 0.32)).posa((x, 0.30 + 0.03 * (k == 1), D + 0.020)); M += tornito([(0.0, 0.0), (0.017, 0.016), (0.0, 0.032)], 7, 848 + k, ORO, 0.2, 0.0).posa((x, 0.278 + 0.03 * (k == 1), D + 0.026))
    for sx in (-1, 1):                                                                       # i candelieri: due rondini che reggono il moccolo sulla schiena
        M += tornito([(0.055, 0.0), (0.030, 0.03), (0.022, 0.12), (0.048, 0.15), (0.0, 0.155)], 10, 852 + sx, RAME, 0.4, 0.02).posa((sx * (W + 0.02), H + 0.08, -D + 0.02)); M += tornito([(0.030, 0.0), (0.031, 0.12 + 0.05 * (sx > 0)), (0.024, 0.128 + 0.05 * (sx > 0)), (0.0, 0.118 + 0.05 * (sx > 0))], 10, 855 + sx, CARTA, 0.0, 0.03).copia(m=STOFFA, a=0.5).posa((sx * (W + 0.02), H + 0.23, -D + 0.02)); y_ = H + 0.352 + 0.05 * (sx > 0); M += tornito([(0.0, 0.0), (0.013, 0.012), (0.017, 0.030), (0.009, 0.058), (0.0, 0.088)], 8, 858 + sx, LUCE, 0.75, 0.06).posa((sx * (W + 0.02), y_, -D + 0.02)); annota("ceri", "santuario_cassa", (sx * (W + 0.02), y_ + 0.04, -D + 0.02))
    M.lume((0, H + 0.55, -0.1), 2.4, 1.2, 0.2); return M.finisci(0.03, parla="cassa", lungo=2.5)


def campanula():
    """Un ciuffo di fiori a campana, che attorno alla terrazza sono cresciuti da soli: gli steli piegati dal peso, i fiori in giù, due foglie larghe al piede."""
    M = Mucchio(); rng = np.random.default_rng(870)
    for k in range(5):
        g = 2 * np.pi * k / 5 + rng.uniform(-0.3, 0.3); d = V(np.sin(g), 0, np.cos(g)); h = rng.uniform(0.42, 0.78); a = d * 0.05; P = [a, a + d * 0.05 + V(0, h * 0.55, 0), a + d * 0.17 + V(0, h * 0.93, 0), a + d * 0.34 + V(0, h * 0.90, 0)]; M += tronco(P, [0.010, 0.008, 0.006, 0.003], 871 + k, 3, 0.2, 0.0, ("niente", "niente"), 0.0, FOGLIA).copia(a=0.15, b=0.4)
        for j in range(4):
            q = 0.45 + 0.17 * j; i_ = min(int(q * 3), 2); f = q * 3 - i_; c = V(*P[i_]) * (1 - f) + V(*P[i_ + 1]) * f; s = 0.95 - 0.13 * j; l = np.cross(d, V(0, 1, 0)) * (0.035 if j % 2 else -0.035)
            on = lambda g_, y: 0.008 * np.cos(g_ * 5) * liscio(-0.05, -0.085, y); M += tornito([(0.046, -0.086), (0.027, -0.052), (0.021, -0.020), (0.0, 0.0), (0.0, -0.014), (0.038, -0.080)], 7, 880 + k * 5 + j, STOFFA, (0.5, 1.0, 0.5, 0.75)[(k + j) % 4] if j != 3 else 0.5, 0.02, onda=on).posa(c + l + V(0, -0.012, 0), (rng.uniform(-22, 22), 0, rng.uniform(-22, 22)), 1.15 * s)
    for k in range(5):
        g = 72 * k + 20; p = penna(0.34 + 0.08 * (k % 2), 0.12, 910 + k, 6, 0.006, 0.20, 0.42, 0.25, (0, 0.2), 0.0, 0.010, 0.0, FOGLIA, (0.15, 0.45), 0.0, 0.0, True, 1); M += p.posa((0, 0, 0), (-38 - 6 * (k % 3), g, 0)).posa((np.sin(np.radians(g)) * 0.03, 0.0, np.cos(np.radians(g)) * 0.03))
    return M.finisci(0.03, parla="campanula", lungo=1.5)


FORME = {**{"santuario_portale_%d" % i: (lambda i=i: portale(i)) for i in range(7)}, **{"santuario_campana_%d" % i: (lambda i=i: campana(i)) for i in range(7)}, "santuario_battaglio": battaglio, "santuario_campanella": campanella, "santuario_palo": palo, "santuario_rondine": rondine,
         "santuario_filo": filo, "santuario_piazza": piazza, "santuario_incensiere": incensiere, "santuario_cassa": cassa, "santuario_campanula": campanula}
borgo.INTERE.update({"santuario_campanella", "santuario_filo", "santuario_campanula", "santuario_battaglio", "santuario_rondine", *("santuario_campana_%d" % i for i in range(7))})
if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
