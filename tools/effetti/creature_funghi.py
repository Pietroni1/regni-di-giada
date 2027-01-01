#!/usr/bin/env python3
"""Il Micelio della Selva e il Fiore di Luna nello stile antico (1 gennaio): legno marcio, cuoio bagnato, pelle secca. Le figure le monta godot/script/funghi.gd.

    python3 tools/effetti/creature_funghi.py                                            scrive godot/modelli/creature_funghi.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/creature_funghi.py --solo saltatore --foto CARTELLA           l'anteprima di una figura intera, coi suoi colori
    python3 tools/effetti/creature_funghi.py --solo saltatore --dentro                  la rifà dentro il file, senza toccare le altre
    … --tieni CARTELLA --rifai saltatore_ceppo     tiene da parte i pezzi già scolpiti e rifà soltanto quelli detti · --viste giro:su,… · --lato 620 · --vicino x,y,z,largo
                                                                                         (i pezzi tenuti da parte restano com'erano: prima di consegnare si rifà tutto da zero, 4 minuti)

Ogni figura (FIGURE) è fatta di pezzi, ognuno con la sua origine dove il gioco lo appende: il ceppo sta a terra, la cappella gira attorno al suo attacco, il campanello pende dal suo laccio.
Assi come nel gioco: y in alto, davanti verso +z, misure a scala 1. Colori dei vertici come nelle altre creature (shader/creatura_antica.gdshaderinc): R quanta luce arriva, G = 0 la seconda
materia, B spigolo, A = 0 la terza. La luce la si misura sulla figura montata (`_aria`): sotto la cappella è buio davvero.
UV dei corpi: di quanto (metri) quel punto si sposta di lato e in alto quando la figura si desta: le fessure si aprono (shader/creatura_antica_fungo.gdshader). UV delle cose sottili: x di traverso,
y da dov'è attaccata (0) all'orlo (1).
"""
import argparse
import multiprocessing
import os
import pickle
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from bottino import _colori, _cordone, _griglia, _normali, _tornio  # noqa: E402
from oggetti import _a_posto, _cranio_bestia, _cranio_uomo, _finita, _taglio_rotto, leggi_glb  # noqa: E402
from rada import Tubo, insieme5, raddrizza, scolpisci_fine, snellisci  # noqa: E402
from scolpisci import V, capsula, ellissoide, fondi, giro, scrivi_glb, togli  # noqa: E402
from statue import liscio, rumore  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "creature_funghi.glb")
T = 2 * np.pi


# ------------------------------------------------------------------ attrezzi
def _materie(quale):
    """0 la prima, 1 la seconda, 2 la terza."""
    return {"gemma": (quale == 1).astype(float), "rupe": (quale == 2).astype(float), "resta": np.ones(len(quale))}


def _unisci(d, quale, s, che, k=0.0):
    """Aggiunge un volume alla figura e si ricorda di che materia è."""
    return fondi(d, s, k), np.where(s < d, che, quale)


def _corteccia(p, t, prof=0.022, fitta=2.6, avvita=0.8, coste=0.10, seme=0):
    """Un tubo di legno vecchio: le costole che girano, i solchi lunghi, qualche nodo."""
    q, s, a, r = t.misura(p); g = a + avvita * s / max(t.medio, 0.02); c, e = np.cos(g), np.sin(g)
    q = q - r * coste * (np.cos(3 * g + seme) + 0.6 * np.cos(5 * g + 1.7 * seme + 6.0 * s))
    w = np.stack([c * fitta, s * 0.42 * fitta / max(t.medio, 0.02), e * fitta], 1)
    n1 = np.abs(rumore(w, 1.0, seme + 3) - 0.5) * 2; n2 = np.abs(rumore(w * V(2.1, 1.6, 2.1) + 3.3, 1.0, seme + 23) - 0.5) * 2
    return q + prof * (1.05 * (1 - liscio(0.0, 0.34, n1)) + 0.45 * (1 - liscio(0.0, 0.34, n2)) - 0.45 * n1)


def _foglio(punto, nu, nv, luce=None, materia=0, uv=None):
    """Una cosa sottile a faccia sola (il rovescio lo disegna lo shader): punto(u, v) con u di traverso e v dall'attacco all'orlo, tutt'e due da 0 a 1."""
    u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1)); P = np.stack(punto(u, v), 2); Q = _normali(P)
    for r, q in ((0, 1), (-1, -2)):                                                      # dove si stringe in un punto vale la normale della fila accanto
        if np.linalg.norm(P[r] - P[r][:1], axis=1).max() < 1e-6:
            Q[r] = Q[q]
    C = _colori(u.size, materia).reshape(u.shape + (4,)); C[..., 0] = 1.0 if luce is None else luce(u, v); C[..., 2] = liscio(0.80, 1.0, v)
    g = _griglia(P, Q, C); return (*g[:4], np.stack([u, v], 2).reshape(-1, 2) if uv is None else np.stack(uv(u, v), 2).reshape(-1, 2))


def _girato_in_fuori(forma, centro):
    """Il dritto dei fogli guarda lontano da `centro` (x, z)."""
    P, N = forma[0], forma[1]
    if ((P[:, (0, 2)] - V(*centro)) * N[:, (0, 2)]).sum(1).mean() < 0:
        return (P, -N, forma[2], forma[3][:, ::-1], *forma[4:])
    return forma


def _filo(punti, raggi, lati=3, materia=0, luce=0.9, n=3, seme=0):
    """Una radichetta, un filo, un laccio: troppo sottile da scolpire."""
    P, N, c, F, U = Tubo(punti, raggi, n, 0.0).pelle(lati, luce, True, 0.12, seme); c[:, 1] = 0.0 if materia == 1 else 1.0; c[:, 3] = 0.0 if materia == 2 else 1.0
    return P, N, c, F, np.zeros((len(P), 2))


def _senza_uv(forma):
    return (*forma[:4], np.zeros((len(forma[0]), 2)))


def _spostata(forma, dove, G=None, misura=1.0):
    g = np.eye(3) if G is None else G; return (forma[0] * misura @ g.T + V(*dove), forma[1] @ g.T, *forma[2:])


def _spezzata(p, crepe, seme):
    """Il legno che si è spaccato seccando: linee ad angoli secchi sul davanti, larghe a scatti (mai una curva liscia fra due labbra: sembra carne). `crepe`: ([(altezza, di lato), …] dal basso, mezza larghezza).
    Per ognuna: quanto si è di lato dal taglio, la mezza larghezza a quell'altezza, quanto si è fuori in altezza."""
    x, y, _ = p.T; voci = []
    for k, (punti, lar) in enumerate(crepe):
        h, c = np.array(punti).T; t = np.clip((y - h[0]) / (h[-1] - h[0]), 0, 1); n = rumore(np.stack([y * 0, y * 0, y], 1), 38.0, seme + 13 * k)
        voci.append((x - np.interp(y, h, c), lar * np.sin(np.pi * t) ** 0.55 * (0.45 + 1.10 * n), np.maximum(h[0] - y, y - h[-1])))
    return voci


def _calore(forma, fessure, seme):
    """La brace in fondo alle spaccature: nei suoi punti R non è la luce del cielo ma quanto scotta, in mezzo al taglio più che agli orli (i grumi di carbone li fa lo shader).
    `fessure`: (di lato, mezza larghezza, fuori in altezza)."""
    P, c = forma[0], forma[2]; m = c[:, 3] < 0.5; k = np.zeros(len(P))
    for dx, w, su in fessure:
        k = np.maximum(k, np.exp(-(dx / (w + 0.012)) ** 2) * liscio(0.03, -0.06, su))
    c[m, 0] = np.clip(0.08 + 0.95 * k * (0.60 + 0.60 * rumore(P, 9.0, seme)), 0, 1)[m]


def _rada(forma, triangoli, peso_colori=0.35, importa=None, passate=3):
    """Meno triangoli dove non servono (rada.snellisci). Nelle forme con lamine e buchi si ferma presto: si riprende da capo, fino a tre volte. `importa`: quanto conta ogni vertice (il rovescio poco)."""
    for _ in range(passate):
        if len(forma[3]) <= triangoli:
            break
        peso = None if importa is None else importa(forma); tieni, F = snellisci(forma[0], forma[1], forma[2], forma[3], triangoli, peso_colori, importa=peso); P, N = forma[0][tieni], forma[1][tieni]; forma = (P, raddrizza(P, N, F), forma[2][tieni], F, *[x[tieni] for x in forma[4:]])
    return forma


# ------------------------------------------------------------------ Saltafungo: un ceppo che cammina sulle radici, e in testa una cappella di cuoio bagnato
CEPPO_SALTA = Tubo([(0.020, 0.135, -0.015), (-0.045, 0.290, 0.020), (0.035, 0.470, 0.020), (-0.005, 0.640, -0.015), (0.0, 0.800, -0.015)], [0.190, 0.178, 0.150, 0.128, 0.120], 4)
# le radici: a che giro escono (0 = davanti, in gradi), quanto si allargano, quanto è alto il ginocchio, di quanto girano
RADICI_SALTA = ((38, 1.00, 0.215, 12), (104, 0.94, 0.250, -16), (168, 1.06, 0.205, 20), (236, 0.92, 0.262, -10), (312, 1.05, 0.228, -18))


def _radice_salta(k):
    g, largo, alto, torce = RADICI_SALTA[k]; a = np.radians(g); b = np.radians(g + torce)
    q = lambda ang, r, y: (np.sin(ang) * r, y, np.cos(ang) * r)
    return Tubo([q(a, 0.070, 0.330), q(a, 0.185 * largo, alto + 0.055), q((a + b) / 2, 0.315 * largo, alto + 0.010), q(b, 0.415 * largo, 0.105), q(b, 0.462 * largo, 0.010), q(b, 0.446 * largo, -0.060)], [0.070, 0.066, 0.056, 0.040, 0.021, 0.004], 4)


# la spaccatura lunga e i due rami che le escono di lato, come una saetta: (altezza, di lato), mezza larghezza, di quanto si aprono
SPACCATE_SALTA = (([(0.180, 0.046), (0.262, 0.074), (0.318, 0.014), (0.382, 0.052), (0.432, -0.034), (0.494, 0.004), (0.590, -0.060)], 0.041), ([(0.385, 0.052), (0.425, 0.092), (0.455, 0.084), (0.520, 0.128)], 0.020), ([(0.228, -0.100), (0.285, -0.046), (0.318, 0.012)], 0.019))


def saltatore_ceppo():
    """Il ceppo storto, scavato, su cinque radici ad artiglio; dentro la corteccia spaccata, la brace. Fra le radici davanti un sandalo di paglia che nessuno è tornato a prendere."""
    radici = [_radice_salta(k) for k in range(5)]
    # il sandalo: steso per terra, la punta della radice davanti ci è cresciuta attraverso
    qs = V(-0.322, 0.052, 0.335); Gs = giro(1, -24) @ giro(0, -9) @ giro(2, 10)
    def f(p):
        x, y, z = p.T; d = _corteccia(p, CEPPO_SALTA, 0.026, 2.3, 0.55, 0.085, 4); quale = np.zeros(len(p))
        # i bitorzoli, e il moncone di un ramo sulla destra, spezzato
        for c, r in (((-0.165, 0.335, 0.055), 0.062), ((0.120, 0.300, -0.120), 0.070), ((-0.095, 0.520, -0.090), 0.055), ((0.150, 0.420, 0.045), 0.046)):
            d = fondi(d, np.linalg.norm((p - V(*c)) * V(1, 0.75, 1), axis=1) - r - 0.016 * (rumore(p, 24.0, 7) - 0.5), 0.060)
        m = capsula(p, V(-0.080, 0.400, -0.030), V(-0.290, 0.505, -0.075), 0.046, 0.034) + 0.014 * (rumore(p * V(1, 1, 1), 30.0, 8) - 0.5); m = np.maximum(m, _taglio_rotto(p, (-0.262, 0.492, -0.070), (-1.0, 0.5, -0.2), 9, 0.05)); d = fondi(d, m, 0.040)
        # le radici, coi loro solchi; sotto il ceppo resta il vuoto
        for k, t in enumerate(radici):
            m = t.presso(p, 0.20)
            if m.any():
                q = np.full(len(p), 9.0); q[m] = _corteccia(p[m], t, 0.012, 1.7, 0.10, 0.10, 11 + k); d = fondi(d, q, 0.045)
        d = togli(d, ellissoide(p, (0.0, 0.050, 0.0), (0.185, 0.150, 0.185)) + 0.03 * (rumore(p, 14.0, 21) - 0.5), 0.030)
        # le spaccature: la corteccia si alza a scaglie sull'orlo, il taglio fondo, la brace in fondo
        davanti = z > -0.02; taglio = np.full(len(p), 9.0); scaglie = liscio(0.44, 0.56, rumore(p * V(1, 0.55, 1), 30.0, 29))
        for dx, w, fuori in _spezzata(p, SPACCATE_SALTA, 30):
            s = np.maximum(np.abs(dx) - w, fuori); d = d - 0.015 * scaglie * np.exp(-((np.abs(dx) - w - 0.018) / 0.016) ** 2) * liscio(0.030, -0.020, fuori) * davanti; taglio = np.minimum(taglio, np.where(davanti, s, 9.0))
        d = togli(d, taglio, 0.004); brace = np.maximum(CEPPO_SALTA.misura(p)[0] + 0.040 + 0.022 * (rumore(p, 30.0, 31) - 0.5), np.abs(y - 0.41) - 0.190); d, quale = _unisci(d, quale, brace, 2)
        # il sandalo: la suola di trecce, il laccio
        q = (p - qs) @ Gs; sx, sy, sz = q.T; la = 0.056 + 0.010 * np.sin(sz * 13.0 + 0.5); suola = np.maximum(np.hypot(np.maximum(np.abs(sz) - 0.085, 0), np.minimum(np.maximum(np.abs(sx) - la + 0.055, 0), 9)) - 0.055, np.abs(sy - 1.1 * sz ** 2) - 0.013 - 0.005 * np.abs(np.cos(sz * 120.0)))
        la1 = np.minimum(_cordone(q, [(-0.052, 0.006, -0.040), (-0.034, 0.055, 0.015), (0.0, 0.018, 0.085)], 0.0105), _cordone(q, [(0.052, 0.006, -0.040), (0.030, 0.060, 0.010), (0.0, 0.018, 0.085)], 0.0105))
        d, quale = _unisci(d, quale, np.minimum(suola, la1), 1); return d, _materie(quale)
    forma = scolpisci_fine(f, (-0.56, -0.10, -0.56), (0.56, 0.86, 0.56), 0.0105, 4100, luce=(0.018, 0.050, 0.130), largo=0.02, intera=60, peso_colori=0.5)
    # quanto si aprono le spaccature quando si desta
    P = forma[0]; U = np.zeros((len(P), 2)); fuori = CEPPO_SALTA.misura(P)[0]
    for (dx, w, su), quanto in zip(_spezzata(P, SPACCATE_SALTA, 30), (0.032, 0.016, 0.016)):
        U[:, 0] += np.where(P[:, 2] > 0, np.sign(dx) * quanto * np.exp(-(np.maximum(np.abs(dx) - w, 0) / 0.045) ** 2) * liscio(0.02, -0.07, su) * liscio(-0.055, -0.015, fuori), 0.0)
    U[forma[2][:, 3] < 0.5] = 0.0; _calore(forma, _spezzata(P, SPACCATE_SALTA, 30), 5)
    # le radichette
    caso = np.random.default_rng(12); fili = []
    for k in range(13):
        t = radici[k % 5]; q, v, r = t.punto(caso.uniform(0.25, 0.72)); g = np.arctan2(q[0], q[2]) + caso.uniform(-0.9, 0.9); l = caso.uniform(0.10, 0.20); e = V(np.sin(g), 0, np.cos(g))
        fili.append(_filo([q, q + e * l * 0.45 + V(0, 0.015, 0), q + e * l * 0.85 + V(0, -0.45 * q[1], 0), q + e * l + V(caso.uniform(-0.03, 0.03), -q[1] - 0.03, 0)], [0.016, 0.012, 0.008, 0.003], 3, 0, 0.7, 1, k))
    return insieme5((*forma[:4], U), *fili)


# la cappella: il profilo dalla cima alla tesa (raggio, altezza), con l'origine all'attacco
PELLE_SALTA = np.array([(0.000, 0.500), (0.085, 0.470), (0.150, 0.385), (0.200, 0.275), (0.262, 0.150), (0.345, 0.045), (0.440, -0.035), (0.505, -0.110), (0.520, -0.185), (0.490, -0.235)])
STRAPPI_SALTA = ((14, 13.0, 0.66), (84, 6.0, 0.72), (128, 9.0, 0.60), (207, 12.0, 0.52), (262, 5.0, 0.76), (318, 7.0, 0.70))          # gradi, quanto è largo all'orlo, da dove comincia


def _sul_profilo(profilo, r, h):
    """Distanza (col segno: fuori positiva) da una linea spezzata nel piano raggio-altezza, e a che punto della linea si è (0 la cima … 1 la tesa)."""
    d = np.full(len(r), 9.0); dove = np.zeros(len(r)); segno = np.ones(len(r)); l = np.linalg.norm(np.diff(profilo, axis=0), axis=1); s = np.concatenate([[0], np.cumsum(l)]) / l.sum()
    for i in range(len(profilo) - 1):
        a, b = profilo[i], profilo[i + 1]; e = b - a; t = np.clip(((r - a[0]) * e[0] + (h - a[1]) * e[1]) / (e @ e), 0, 1); x, y = r - a[0] - t * e[0], h - a[1] - t * e[1]; q = np.hypot(x, y); m = q < d
        d = np.where(m, q, d); dove = np.where(m, s[i] + t * (s[i + 1] - s[i]), dove); segno = np.where(m, np.sign(x * -e[1] + y * e[0] + 1e-12), segno)
    return d * segno, dove


def _piega_tesa(a, quante, seme, h=0.0):
    """Le pieghe di una pelle bagnata che pende dalle sue nervature: `quante` attorno, mai uguali, la cresta stretta e in mezzo la pelle che si infossa (0 in fondo … 1 in cresta)."""
    g = quante * a / 2 + 2.6 * (rumore(np.stack([np.cos(a) * 1.7, np.sin(a) * 1.7, h * 1.3], 1), 1.0, seme) - 0.5) + 0.8 * h; return (1 - np.abs(np.sin(g))) ** 1.15


def _pende_salta(a):
    """Di quanto l'orlo sta più in basso: dietro cade, davanti si alza come l'apertura di un cappuccio."""
    return 0.060 * (0.5 - 0.5 * np.cos(a - 0.25)) - 0.165 * np.clip(0.5 + 0.5 * np.cos(a - 0.10), 0, 1) ** 5 + 0.060 * (rumore(np.stack([np.cos(a) * 1.3, np.sin(a) * 1.3, 0 * a], 1), 1.0, 41) - 0.35)


def _cuoio_salta(p):
    """La cappella senza colature: distanza, punto sul profilo, da che parte si è."""
    x, y, z = p.T
    a = np.arctan2(x, z); r = np.hypot(x, z); giu = _pende_salta(a)
    k = liscio(0.10, 0.50, r); h = y + giu * k                                            # dietro e sul fianco la tesa pende di più: davanti si vede il ceppo
    basso = liscio(0.40, -0.10, h); pi = _piega_tesa(a + 0.5 * h, 9, 42, h)
    rr = r - 0.110 * (pi - 0.42) * (0.25 + 0.75 * basso) * liscio(0.03, 0.14, r) - 0.010 * np.cos(h * 58.0 + 2.0 * a + 5.0 * rumore(p, 4.0, 43)) * (1 - basso)
    d, s = _sul_profilo(PELLE_SALTA, rr, h); d = d + 0.010 * (rumore(p, 17.0, 44) - 0.5); return d * 0.75, s, a, r, pi


def _taglio_salta(a, s, pi):
    """Dove finisce la pelle (negativo: c'è ancora): fra una nervatura e l'altra l'orlo sale ad arco."""
    return s - 1.0 + 0.17 * (1 - pi) ** 1.5 + 0.08 * (rumore(np.stack([np.cos(a) * 3.1, np.sin(a) * 3.1, 0 * a], 1), 1.0, 45) - 0.35)


def saltatore_cappella():
    """Cuoio bagnato: una campana di pelle grinzosa che finisce in una punta floscia, l'orlo nero che cola, quattro strappi. Sotto, le lamelle."""
    punta = Tubo([(0.0, 0.390, 0.0), (0.010, 0.505, -0.018), (0.060, 0.572, -0.040), (0.124, 0.525, -0.060), (0.160, 0.425, -0.070), (0.198, 0.315, -0.072), (0.232, 0.225, -0.070)], [0.122, 0.090, 0.064, 0.050, 0.040, 0.030, 0.010], 5)
    caso = np.random.default_rng(5); gocce = []
    for k in range(13):                                                                    # le colature dell'orlo
        g = 360 * (k + caso.uniform(-0.35, 0.35)) / 13; q, _, _ = _sulla_cappella(g, _orlo_salta(g) - 0.02); gocce.append((q, caso.uniform(0.045, 0.150), caso.uniform(0.012, 0.019)))
    def f(p):
        x, y, z = p.T; d0, s, a, r, pi = _cuoio_salta(p); spesso = 0.019 - 0.007 * s; taglio = _taglio_salta(a, s, pi)
        d = np.maximum(np.abs(d0) - spesso, taglio * 0.9)
        for g, largo, da in STRAPPI_SALTA:                                                  # gli strappi: stretti in alto, aperti all'orlo
            e = (a - np.radians(g) - 0.10 * np.sin(s * 14.0) + np.pi) % T - np.pi; d = np.maximum(d, np.where(s > da - 0.05, (np.radians(largo) * np.clip((s - da) / (1 - da), 0, 1) ** 0.8 - np.abs(e)) * np.maximum(r, 0.1) * 0.9, -9.0))
        tarlo = np.minimum(np.linalg.norm((p - V(-0.265, 0.165, 0.060)) * V(1, 0.8, 1), axis=1) - 0.036, np.linalg.norm((p - V(0.130, 0.190, -0.225)) * V(1, 0.7, 1), axis=1) - 0.045) + 0.030 * (rumore(p, 26.0, 46) - 0.5); d = np.maximum(d, -tarlo)
        quale = np.where((d0 < 0) & (s > 0.30), 1.0, 0.0)
        marcio = s - 0.945 + 0.13 * (1 - pi) + 0.14 * (rumore(np.stack([np.cos(a) * 4.0, np.sin(a) * 4.0, y * 3], 1), 1.0, 47) - 0.5); quale = np.where((marcio > 0) & (d0 > -0.012), 2.0, quale)
        t, st, at, rt = punta.misura(p); t = t - 0.24 * rt * np.cos(3 * at + 9 * st) + 0.008 * np.cos(st * 70.0 + at) * liscio(0.10, 0.18, st) + 0.008 * (rumore(p, 24.0, 48) - 0.5); d, quale = _unisci(d, quale, t, 0.0, 0.050)
        for q0, l, rg in gocce:
            c = capsula(p, q0 + V(0, 0.020, 0), q0 - V(0, l, 0), rg * 0.55, rg); d, quale = _unisci(d, quale, c, 2.0, 0.016)
        return d, _materie(quale)
    forma = scolpisci_fine(f, (-0.68, -0.50, -0.68), (0.68, 0.70, 0.68), 0.0110, 3300, luce=(0.015, 0.045, 0.120), largo=0.03, intera=80, peso_colori=0.45)
    d0, q, a, r, pi = _cuoio_salta(forma[0]); zuppa = liscio(0.62, 0.98, q + 0.22 * (rumore(np.stack([np.cos(a) * 3, np.sin(a) * 3, q * 2], 1), 1.0, 49) - 0.5))
    forma[2][:, 0] *= np.where((d0 > -0.005) & (forma[2][:, 3] > 0.5), (1 - 0.50 * liscio(0.45, 0.05, pi) * liscio(0.05, 0.20, r)) * (1 - 0.58 * zuppa), 1.0)          # il fondo delle pieghe è sporco, e verso l'orlo la pelle è zuppa
    return _senza_uv(forma)


def _sulla_cappella(g, s):
    """Un punto della pelle del Saltafungo: il giro (gradi) e a che punto del profilo (0 cima … 1 orlo). Rende punto, verso in fuori e verso in giù."""
    a = np.radians(g); e = V(np.sin(a), 0, np.cos(a)); l = np.linalg.norm(np.diff(PELLE_SALTA, axis=0), axis=1); k = np.concatenate([[0], np.cumsum(l)]) / l.sum()
    q = lambda v: V(np.interp(v, k, PELLE_SALTA[:, 0]), np.interp(v, k, PELLE_SALTA[:, 1])); r, h = q(s); lungo = q(min(s + 0.03, 1.0)) - q(s - 0.03); lungo /= np.linalg.norm(lungo)
    passi = np.linspace(-0.10, 0.10, 81); P = e[None] * (r + passi)[:, None] + V(0, h - float(_pende_salta(np.array([a]))[0]) * float(liscio(0.10, 0.50, r)), 0)          # la pelle vera è grinzosa: la si cerca lungo il raggio
    d = np.abs(_cuoio_salta(P)[0]); i = int(np.argmin(d)); giu = e * lungo[0] + V(0, lungo[1], 0); n = e * -lungo[1] + V(0, lungo[0], 0); return P[i], n, giu


def _orlo_salta(g):
    """A che punto del profilo finisce la pelle, a quel giro (gradi)."""
    s = np.linspace(0.70, 1.0, 61); P = np.array([_sulla_cappella(g, v)[0] for v in s]); _, q, a, _, pi = _cuoio_salta(P); fuori = np.nonzero(_taglio_salta(a, q, pi) > 0)[0]; return float(s[fuori[0]]) if len(fuori) else 1.0


def saltatore_lembi():
    """I brandelli: squame di pelle che si sono alzate, e strisce che pendono dall'orlo."""
    caso = np.random.default_rng(31); pezzi = []
    for k in range(15):                                                                    # le squame alzate
        g = k * 137.5 + caso.uniform(-14, 14); s = 0.24 + 0.60 * ((k * 0.381) % 1.0); q, n, giu = _sulla_cappella(g, s); lato = np.cross(giu, n); l, w = caso.uniform(0.085, 0.140), caso.uniform(0.036, 0.060); alza = caso.uniform(0.16, 0.42); st = caso.uniform(-0.5, 0.5)
        def pu(u, v, q=q, n=n, giu=giu, lato=lato, l=l, w=w, alza=alza, st=st):
            larga = w * (1.0 - 0.92 * v ** 1.2); su = 0.013 + alza * l * v ** 1.7; c = q[:, None, None] + giu[:, None, None] * (l * v - 0.35 * alza * l * v ** 2) + n[:, None, None] * (su - 0.20 * w * (2 * u - 1) ** 2) + lato[:, None, None] * ((2 * u - 1) * larga + st * l * v ** 2 * 0.5); return list(c)
        pezzi.append(_girato_in_fuori(_foglio(pu, 2, 3, lambda u, v: 0.45 + 0.55 * v), (0, 0)))
    for k in range(12):                                                                    # le strisce dell'orlo: nessuna davanti alla spaccatura
        g = 42 + k * 290 / 11 + caso.uniform(-9, 9)
        for c, largo, _ in STRAPPI_SALTA:                                                  # dove la pelle è strappata non c'è a che attaccarsi
            g += (largo + 5) * np.sign(g - c) if abs(g - c) < largo + 5 else 0.0
        q, n, _ = _sulla_cappella(g, _orlo_salta(g) - 0.035); lato = np.cross(V(0, -1, 0), V(n[0], 0, n[2])); lato /= np.linalg.norm(lato); l = caso.uniform(0.10, 0.27) * (0.75 if np.cos(np.radians(g)) > 0.55 else 1.15); w = caso.uniform(0.032, 0.066); e = V(np.sin(np.radians(g)), 0, np.cos(np.radians(g))); to = caso.uniform(-0.8, 0.8)
        def pu(u, v, q=q, lato=lato, l=l, w=w, e=e, to=to):
            c, s = np.cos(to * v), np.sin(to * v); b = (2 * u - 1) * w * (1.0 - 0.50 * v); return list(q[:, None, None] + V(0, -1, 0)[:, None, None] * l * v - e[:, None, None] * 0.10 * l * np.sin(v * 2.4) + lato[:, None, None] * b * c + e[:, None, None] * (b * s + 0.014 * np.cos((2 * u - 1) * 2.4)))
        pezzi.append(_girato_in_fuori(_foglio(pu, 2, 4, lambda u, v: 0.85 - 0.25 * v), (0, 0)))
    return insieme5(*pezzi)


def saltatore_campana():
    """Il campanello di un pellegrino, col laccio annodato: appeso alla tesa, suona quando salta. Origine dove si lega."""
    ca = _tornio([(0.0, -0.128), (0.016, -0.126), (0.020, -0.140), (0.052, -0.232), (0.058, -0.248), (0.049, -0.249), (0.043, -0.232), (0.020, -0.165), (0.0, -0.160)][::-1], 12)
    gola = _tornio([(0.0, -0.100), (0.0125, -0.103), (0.0125, -0.122), (0.0, -0.130)][::-1], 6); batte = _tornio([(0.0, -0.286), (0.011, -0.280), (0.012, -0.266), (0.0, -0.256), (0.0, -0.20)], 6)
    laccio = _filo([(0.0, 0.016, 0.0), (0.005, -0.035, 0.003), (-0.004, -0.075, -0.003), (0.0, -0.108, 0.0)], [0.0085, 0.0075, 0.0075, 0.0085], 4, 1, 0.8, 1); coda = _filo([(0.002, -0.020, 0.0), (0.024, -0.055, 0.010), (0.020, -0.098, 0.012)], [0.007, 0.006, 0.003], 3, 1, 0.8, 1)
    f = insieme5(ca, gola, batte); f = _senza_uv(f); f[2][:, 0] = np.where(f[0][:, 1] < -0.236, 0.9, 0.85); f[2][:, 2] = np.clip((-f[0][:, 1] - 0.225) * 40, 0, 1); return insieme5(f, laccio, coda)


# ------------------------------------------------------------------ Soffiaspore: tre gambi attorcigliati, e in cima un mantice di pelle a cui avevano cucito la bocca
def _trefolo(k):
    """Uno dei tre gambi che si attorcigliano: nasce da una radice, gira attorno agli altri, finisce sotto la vescia."""
    g0 = T * k / 3 + 0.5; giri = 0.92; P, R = [], []
    for y in np.linspace(0.02, 1.27, 9):
        t = y / 1.27; g = g0 + T * giri * t; largo = 0.125 * (1 - t) ** 1.6 + 0.056 + 0.016 * np.sin(t * 9 + k * 2); sto = V(0.075 * np.sin(t * 3.1), 0, -0.050 * np.sin(t * 3.1))
        P.append(V(np.sin(g) * largo, y, np.cos(g) * largo) + sto); R.append((0.088 - 0.026 * t) * (1 + 0.10 * np.sin(t * 13 + 2.1 * k)) * (1.0, 0.86, 0.74)[k])
    return Tubo(P, R, 2)


def _radice_soffia(k):
    g, largo, torce = ((28, 1.0, 34), (103, 0.86, -28), (164, 1.10, 30), (228, 0.90, 26), (306, 1.02, -30))[k]; a, b = np.radians(g), np.radians(g + torce); q = lambda ang, r, y: (np.sin(ang) * r, y, np.cos(ang) * r)
    return Tubo([q(a, 0.06, 0.20), q(a, 0.155 * largo, 0.120), q((a + b) / 2, 0.255 * largo, 0.055), q(b, 0.345 * largo, 0.012), q(b + 0.3, 0.415 * largo, -0.045)], [0.060, 0.050, 0.038, 0.025, 0.007], 4)


def sporifero_gambo():
    """Tre gambi attorcigliati come una fune, uno spezzato a metà; in basso la volva marcia da cui sono usciti."""
    trefoli = [_trefolo(k) for k in range(3)]; radici = [_radice_soffia(k) for k in range(5)]
    monco = Tubo([(0.030, 0.560, -0.060), (-0.120, 0.650, -0.100), (-0.215, 0.760, -0.085), (-0.235, 0.880, -0.050), (-0.190, 0.955, -0.030)], [0.052, 0.046, 0.038, 0.030, 0.022], 3)
    def f(p):
        x, y, z = p.T; d = np.full(len(p), 9.0)
        for k, t in enumerate(trefoli):
            d = fondi(d, _corteccia(p, t, 0.012, 1.5, 0.9, 0.10, 51 + k), 0.014)
        d = fondi(d, capsula(p, V(0.050, 0.55, -0.030), V(0.0, 1.27, 0.0), 0.030, 0.060), 0.020)          # in alto si stringono senza lasciare vuoti
        for k, t in enumerate(radici):
            m = t.presso(p, 0.16)
            if m.any():
                q = np.full(len(p), 9.0); q[m] = _corteccia(p[m], t, 0.010, 1.5, 0.3, 0.10, 61 + k); d = fondi(d, q, 0.030)
        m = monco.presso(p, 0.16)
        if m.any():
            q = np.full(len(p), 9.0); q[m] = np.maximum(_corteccia(p[m], monco, 0.010, 1.5, 0.3, 0.12, 71), _taglio_rotto(p[m], (-0.205, 0.930, -0.036), (0.45, 1.0, 0.2), 9, 0.05)); d = fondi(d, q, 0.030)
        # la volva: la sacca strappata alla base, un colletto di lembi duri
        a = np.arctan2(x, z); r = np.hypot(x, z); alto = 0.045 + 0.260 * (rumore(np.stack([np.cos(a) * 2.3, np.sin(a) * 2.3, 0 * a], 1), 1.0, 74) - 0.30) + 0.070 * np.abs(np.sin(3.5 * a + 0.6)); q = np.maximum(np.abs(r - 0.190 - 0.30 * np.clip(y, 0, 1) - 0.022 * np.cos(7 * a + y * 9)) - 0.012, np.maximum(y - alto, -y - 0.02))
        d, quale = _unisci(d, np.zeros(len(p)), q * 0.8, 1, 0.014); return d, _materie(quale)
    forma = _senza_uv(_rada(scolpisci_fine(f, (-0.52, -0.10, -0.52), (0.52, 1.44, 0.52), 0.0105, 2900, luce=(0.015, 0.040, 0.100), largo=0.02, intera=60, peso_colori=0.45), 2900, 0.45)); caso = np.random.default_rng(14); fili = []
    for k in range(7):                                                                     # le radichette che pendono dai gambi
        t = trefoli[k % 3]; q, v, r = t.punto(caso.uniform(0.25, 0.80)); g = caso.uniform(0, T); e = V(np.sin(g), 0, np.cos(g)); l = caso.uniform(0.10, 0.20); fili.append(_filo([q + e * r * 0.6, q + e * (r + 0.05), q + e * (r + 0.065) + V(0, -l * 0.5, 0), q + e * (r + 0.05) + V(0, -l, 0)], [0.009, 0.008, 0.006, 0.003], 3, 0, 0.7, 1, k))
    return insieme5(forma, *fili)


CENTRO_SOFFIA = V(0.0, 0.225, 0.010)


def _bocca_soffia(p):
    """Lo strappo: quanto si è sopra (+) o sotto (-) dalla linea della bocca, quanto è mezza aperta lì, e quanto si è di lato oltre gli angoli (gradi)."""
    x, y, z = p.T; g = np.degrees(np.arctan2(x, z)); linea = 0.155 + 0.030 * np.sin(np.radians(g) * 2.1 + 0.5) - 0.050 * (g / 62.0) ** 2; t = np.clip(1 - (np.abs(g + 3) / 62.0) ** 2, 0, 1); w = 0.0165 * t ** 0.5 * (0.8 + 0.5 * rumore(np.stack([g * 0.05, 0 * g, 0 * g], 1), 1.0, 84)); return y - linea, w, np.abs(g + 3) - 62.0, g


def _apre_soffia(P):
    """Di quanto si sposta ogni punto quando spalanca la bocca: il labbro di sopra si arriccia in su, quello di sotto casca; le pieghe attorno si schiacciano."""
    dy, w, lato, g = _bocca_soffia(P); U = np.zeros((len(P), 2)); avanti = liscio(0.02, 0.14, P[:, 2]); k = np.exp(-(np.maximum(np.abs(dy) - w, 0) / np.where(dy > 0, 0.090, 0.075)) ** 2) * np.clip(1 - (np.abs(g + 3) / 66.0) ** 2, 0, 1) * avanti
    U[:, 1] = np.where(dy > 0, 0.050, -0.062) * k; return U


def _pelle_soffia(p):
    """La vescia senza bocca: un mantice a pieghe di traverso, floscio da una parte, la cima che si è sgonfiata e ricade. Distanza, quanto si è in cresta alle pieghe."""
    x, y, z = p.T; g = np.arctan2(x, z); flo = (0.5 + 0.5 * np.cos(g - 2.0)) * liscio(0.06, 0.26, np.hypot(x, z)); y = y + 0.150 * flo          # da quella parte non tiene più l'aria: casca oltre il collo
    q = np.stack([x, y, z], 1) - CENTRO_SOFFIA; largo = 1.0 + 0.12 * liscio(0.10, -0.20, q[:, 1]) - 0.18 * liscio(0.05, 0.36, q[:, 1]) + 0.07 * flo
    d = (np.linalg.norm(q * V(1 / 0.355, 1 / 0.330, 1 / 0.345) / np.stack([largo, np.ones(len(p)), largo], 1), axis=1) - 1) * 0.335
    h = y + 0.16 * x - 0.05 * z + 0.030 * rumore(p * V(1, 0.3, 1), 5.0, 81); pi = np.abs(np.sin(np.pi * h / 0.098 + 0.4)) ** 0.75; basso = liscio(0.46, 0.34, y); d = d - 0.044 * (pi - 0.60) * basso * (0.70 + 0.75 * flo) + 0.045 * flo * liscio(0.30, 0.50, y)
    return d * 0.92 + 0.012 * (rumore(p, 16.0, 82) - 0.5) + 0.016 * (1 - liscio(0.0, 0.16, np.abs(np.sin(5.5 * g + 2.0 * y)))) * liscio(0.34, 0.46, y), pi


def sporifero_vescia():
    """Il mantice: una sacca di pelle a pieghe, rotta davanti. La bocca gliel'avevano cucita con lo spago: qualche punto tiene ancora. Dentro covano le spore, verdi e quasi spente."""
    cima = Tubo([(0.020, 0.470, -0.010), (0.060, 0.560, -0.030), (0.118, 0.622, -0.055), (0.180, 0.610, -0.075), (0.216, 0.540, -0.085), (0.226, 0.465, -0.090)], [0.165, 0.110, 0.070, 0.048, 0.036, 0.020], 4)
    collo = Tubo([(0.0, -0.130, -0.005), (0.0, -0.030, 0.0), (0.0, 0.060, 0.005)], [0.105, 0.128, 0.190], 4); punti = []
    for g, intero, st in ((-46, 1, 0.3), (-28, 0, -0.4), (-10, 1, -0.5), (9, 0, 0.5), (25, 0, -0.2), (41, 1, 0.4)):
        a = np.radians(g); e = V(np.sin(a), 0, np.cos(a)); y0 = 0.155 + 0.030 * np.sin(a * 2.1 + 0.5) - 0.050 * (g / 62.0) ** 2; passi = np.linspace(0.15, 0.48, 133)
        fuori = lambda y, lato=0.0: e * (passi[int(np.argmin(np.abs(_pelle_soffia(e[None] * passi[:, None] + V(0, y, 0))[0])))]) + V(0, y, 0) + V(e[2], 0, -e[0]) * lato
        su, giu = fuori(y0 + 0.056, 0.020 * st), fuori(y0 - 0.056, -0.020 * st); punti.append((su, giu, e, intero, st))
    def f(p):
        d0, pi = _pelle_soffia(p); dy, w, lato, g = _bocca_soffia(p); x, y, z = p.T; davanti = z > 0.05
        t, st, at, rt = cima.misura(p); t = t - 0.20 * rt * np.cos(3 * at + 8 * st) + 0.010 * (rumore(p, 22.0, 83) - 0.5); corpo = fondi(d0, t, 0.045); c = collo.misura(p); corpo = fondi(corpo, c[0] - 0.014 * np.cos(9 * c[2]), 0.040)
        labbra = np.exp(-((np.abs(dy) - w - 0.022) / 0.019) ** 2) * liscio(3.0, -10.0, lato) * davanti; corpo = corpo - 0.026 * labbra
        vuoto = np.maximum(d0 + 0.034, 0.02 - y); d = np.maximum(corpo, -vuoto); quale = np.zeros(len(p))
        d = np.maximum(d, -np.where(davanti & (d0 > -0.10), np.maximum(np.abs(dy) - w, lato * 0.005), 9.0))          # lo strappo passa la pelle
        buco = np.linalg.norm((p - V(-0.215, 0.375, 0.110)) * V(1, 1.2, 1), axis=1) - 0.030 + 0.030 * (rumore(p, 28.0, 85) - 0.5); d = np.maximum(d, -np.maximum(buco, -d0 - 0.10))
        # le spore che covano: un letto basso e mosso da un angolo all'altro della bocca, come la brace in una stufa (un mucchio solo, in mezzo, dietro la fessura sembra un occhio). Sopra resta il buio
        cova = ellissoide(p, (-0.010, 0.020, 0.050), (0.280, 0.120, 0.235)) - 0.075 * (rumore(p, 13.0, 86) - 0.45) - 0.026 * rumore(p, 30.0, 87); cova = np.maximum(cova, d0 + 0.045); d, quale = _unisci(d, quale, cova, 2)
        # lo spago
        for su, giu, e, intero, sto in punti:
            if intero:
                q = _cordone(p, [su - e * 0.016, su + e * 0.010, (su + giu) / 2 + e * 0.020, giu + e * 0.010, giu - e * 0.016], 0.0088)
            else:
                q = np.minimum(_cordone(p, [su - e * 0.016, su + e * 0.014 + V(0, -0.012, 0), su + e * 0.030 + V(0.012 * sto, -0.048, 0)], 0.0088), _cordone(p, [giu - e * 0.016, giu + e * 0.014 + V(0, 0.006, 0), giu + e * 0.040 + V(-0.02 * sto, -0.024, 0)], 0.0088))
            d, quale = _unisci(d, quale, q, 1)
        return d, _materie(quale)
    forma = scolpisci_fine(f, (-0.47, -0.31, -0.47), (0.47, 0.72, 0.50), 0.0105, 4300, luce=(0.015, 0.040, 0.110), largo=0.02, intera=60, peso_colori=0.5); U = _apre_soffia(forma[0]); brace = forma[2][:, 3] < 0.5; U[brace] = 0.0
    forma[2][brace, 0] = np.clip(0.05 + 1.25 * liscio(0.34, 0.64, rumore(forma[0], 17.0, 88)) * liscio(0.185, 0.110, forma[0][:, 1]), 0, 1)[brace]; d0, pi = _pelle_soffia(forma[0]); forma[2][:, 0] *= np.where(brace | (d0 < -0.012), 1.0, 1 - 0.45 * liscio(0.55, 0.15, pi) * liscio(0.46, 0.34, forma[0][:, 1]))
    return (*forma[:4], U)


def sporifero_lembi():
    """Il velo strappato sotto la vescia, come una gorgiera marcia, e due brandelli della cima."""
    caso = np.random.default_rng(37); pezzi = []
    for k in range(9):
        g = T * (k + caso.uniform(-0.28, 0.28)) / 9; e = V(np.sin(g), 0, np.cos(g)); lato = V(e[2], 0, -e[0]); l = caso.uniform(0.15, 0.30); w = caso.uniform(0.070, 0.105); alza = caso.uniform(0.35, 0.9)
        def pu(u, v, e=e, lato=lato, l=l, w=w, alza=alza):
            b = (2 * u - 1); q = e[:, None, None] * (0.135 + 0.150 * alza * np.sin(np.minimum(v * 1.9, 1.57)) + 0.020 * np.cos(b * 2.2)) + V(0, 1, 0)[:, None, None] * (-0.030 - l * v ** 1.3) + lato[:, None, None] * b * w * (1 - 0.45 * v ** 2); return list(q)
        pezzi.append(_girato_in_fuori(_foglio(pu, 2, 4, lambda u, v: 0.95 - 0.35 * v), (0, 0)))
    for q0, e, l, w in ((V(0.228, 0.500, -0.090), V(0.6, 0, -0.3), 0.17, 0.030), (V(0.150, 0.620, -0.030), V(0.3, 0, 0.9), 0.12, 0.034)):
        e = e / np.linalg.norm(e); lato = V(e[2], 0, -e[0])
        pezzi.append(_girato_in_fuori(_foglio(lambda u, v, q0=q0, e=e, lato=lato, l=l, w=w: list(q0[:, None, None] + e[:, None, None] * 0.05 * np.sin(v * 2.0) + V(0, -1, 0)[:, None, None] * l * v + lato[:, None, None] * (2 * u - 1) * w * (1 - 0.6 * v)), 1, 3, lambda u, v: 0.9 - 0.2 * v), (0, 0)))
    return insieme5(*pezzi)


def sporifero_sigillo():
    """Il sigillo di carta che gli avevano incollato sulla bocca: lo strappo l'ha spezzato in due, metà è rimasta sopra e metà sotto. I segni d'inchiostro sono strisce a sé: dipinti nei vertici, da
    lontano sparirebbero."""
    g = np.radians(20); e = V(np.sin(g), 0, np.cos(g)); lato = V(e[2], 0, -e[0]); passi = np.linspace(0.05, 0.50, 181); pelle = lambda y: passi[int(np.argmin(np.abs(_pelle_soffia(e[None] * passi[:, None] + V(0, y, 0))[0])))]; pezzi = []; segni = ((0.42, 0.10, 0.16, 0.80), (0.14, 0.24, 0.86, 0.10), (0.24, 0.42, 0.62, 0.09), (0.30, 0.54, 0.16, 0.24), (0.62, 0.62, 0.14, 0.20), (0.18, 0.86, 0.66, 0.06))
    for su, giu, da, a, stacca in ((0.445, 0.225, 0.0, 0.66, 0.055), (-0.060, 0.085, 1.0, 0.70, 0.020)):          # da, a: quale tratto del foglio intero è questa metà
        alt = np.linspace(su, giu, 7); rag = np.array([pelle(y) for y in alt]); rag = np.array([max(rag[max(i - 1, 0):i + 2]) for i in range(7)]) + 0.012; scala = np.linspace(0, 1, 7)
        def pu(u, v, sopra=0.0, alt=alt, rag=rag, stacca=stacca):
            b = (2 * u - 1) * 0.052; via = np.maximum(v - 0.55, 0) / 0.45; return list(e[:, None, None] * (np.interp(v, scala, rag) + stacca * via ** 1.6 + sopra) + V(0, 1, 0)[:, None, None] * (np.interp(v, scala, alt) - 0.16 * b) + lato[:, None, None] * (b + 0.014 * np.sin(v * 2.0)))
        pezzi.append(_girato_in_fuori(_foglio(pu, 2, 7, lambda u, v: 0.95 - 0.1 * v), (0, 0)))
        for u0, w0, lu, lw in segni:                                                       # dove comincia e quanto è grande ogni segno, in frazioni del foglio intero
            v0, v1 = sorted(((w0 - da) / (a - da), (w0 + lw - da) / (a - da))); v0, v1 = max(v0, 0.0), min(v1, 0.90)
            if v1 - v0 > 0.03:
                pezzi.append(_girato_in_fuori(_foglio(lambda u, v, u0=u0, lu=lu, v0=v0, v1=v1, pu=pu: pu(u0 + lu * u, v0 + (v1 - v0) * v, 0.0035), 1, 3, lambda u, v: 0.9 + 0 * v, 1, lambda u, v: (u, 0 * v)), (0, 0)))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ Patriarca del Micelio: un tronco marcio curvo sulle sue radici, sotto tre tettoie di fungo laccato. Nel gioco è grande 1,7 volte
TRONCO_PATRI = Tubo([(0.0, 0.140, -0.070), (0.015, 0.340, -0.130), (-0.020, 0.560, -0.115), (0.0, 0.780, -0.005), (0.0, 1.000, 0.085)], [0.235, 0.285, 0.295, 0.245, 0.195], 4)
# le radici gli scendono addosso come le pieghe di una veste che striscia: a che giro, da che altezza, quanto si allargano in fondo, di quanto girano. Davanti la veste è aperta
RADICI_PATRI = ((23, 0.600, 0.98, 14), (47, 0.540, 1.10, -10), (78, 0.660, 0.96, 12), (110, 0.560, 1.10, 16), (144, 0.680, 1.00, -12), (178, 0.600, 1.14, 10), (212, 0.700, 0.96, 14), (243, 0.560, 1.08, -14), (277, 0.660, 1.00, 12), (309, 0.580, 1.12, -12), (336, 0.520, 0.94, -12))
BASTONE_PATRI = (V(0.690, -0.030, 0.600), V(0.640, 1.120, 0.500))          # il bastone da pellegrino: lui ci si è appoggiato, e il ramo gli è cresciuto attorno


def _radice_patri(k):
    g, alto, largo, torce = RADICI_PATRI[k]; a, b = np.radians(g), np.radians(g + torce); q = lambda ang, r, y: (np.sin(ang) * r, y, np.cos(ang) * r - 0.06); m = 0.80 + 0.35 * ((k * 0.618) % 1.0)
    return Tubo([q(a, 0.215, alto + 0.090), q(a, 0.300, alto - 0.030), q(a + 0.05, 0.335, alto * 0.58), q((a + b) / 2, 0.385 * largo, 0.200), q(b, 0.470 * largo, 0.060), q(b + 0.10, 0.580 * largo, 0.012), q(b + 0.16, 0.640 * largo, -0.050)], [0.040 * m, 0.064 * m, 0.072 * m, 0.068 * m, 0.056 * m, 0.032, 0.007], 4)


# le spaccature del tronco, dietro la barba (come SPACCATE_SALTA)
SPACCATE_PATRI = (([(0.185, 0.060), (0.285, -0.036), (0.352, 0.030), (0.445, -0.058), (0.530, 0.022), (0.625, -0.020), (0.740, 0.052)], 0.044), ([(0.445, 0.140), (0.500, 0.092), (0.532, 0.024)], 0.020), ([(0.590, 0.116), (0.655, 0.160), (0.690, 0.146), (0.745, 0.184)], 0.018))


def patriarca_tronco():
    """Il tronco curvo, la gobba coperta di funghetti pallidi, le radici che fanno da gambe, il ramo che si è chiuso attorno a un bastone."""
    radici = [_radice_patri(k) for k in range(len(RADICI_PATRI))]; b0, b1 = BASTONE_PATRI; presa = b0 + (b1 - b0) * 0.475; su = (b1 - b0) / np.linalg.norm(b1 - b0)
    braccio = Tubo([(0.140, 0.640, 0.000), (0.330, 0.735, 0.080), (0.490, 0.690, 0.240), (0.590, 0.590, 0.420), tuple(presa + V(-0.030, 0.045, -0.040))], [0.105, 0.084, 0.064, 0.052, 0.044], 4)
    u = np.cross(su, V(0, 0, 1)); u /= np.linalg.norm(u); w = np.cross(u, su); dita = []
    for k, (da, giri, passo, r) in enumerate(((0.2, 1.25, 0.100, 0.0230), (2.2, 1.05, -0.110, 0.0200), (4.1, 1.15, 0.040, 0.0190))):
        t = np.linspace(0, 1, 9); dita.append(Tubo([tuple(presa + su * (0.035 - 0.030 * k + passo * v) + (u * np.cos(da + T * giri * v) + w * np.sin(da + T * giri * v)) * (0.044 - 0.006 * v)) for v in t], [r * (1.15 - 0.75 * v) for v in t], 1))
    monco = Tubo([(-0.180, 0.600, -0.120), (-0.380, 0.660, -0.200), (-0.520, 0.760, -0.220)], [0.085, 0.066, 0.052], 3)
    mensoline = ((0.62, 200, 0.165), (0.47, 172, 0.130), (0.73, 166, 0.105), (0.37, 224, 0.120), (0.55, 246, 0.095), (0.46, 84, 0.115), (0.33, 104, 0.085))
    def f(p):
        x, y, z = p.T; d = _corteccia(p, TRONCO_PATRI, 0.034, 3.0, 0.45, 0.070, 104); quale = np.zeros(len(p))
        for c, r in (((-0.235, 0.300, 0.050), 0.090), ((0.210, 0.440, -0.140), 0.095), ((0.060, 0.560, -0.330), 0.110), ((-0.170, 0.700, 0.060), 0.070)):          # i bitorzoli
            d = fondi(d, np.linalg.norm((p - V(*c)) * V(1, 0.8, 1), axis=1) - r - 0.022 * (rumore(p, 17.0, 107) - 0.5), 0.085)
        for t, k, taglio in ((braccio, 0.060, None), (monco, 0.060, ((-0.470, 0.760, -0.215), (-1.0, 0.7, -0.1)))):
            m = t.presso(p, 0.24)
            if m.any():
                q = np.full(len(p), 9.0); q[m] = _corteccia(p[m], t, 0.014, 1.8, 0.4, 0.11, 111); q[m] = q[m] if taglio is None else np.maximum(q[m], _taglio_rotto(p[m], *taglio, 112, 0.08)); d = fondi(d, q, k)
        for k, t in enumerate(radici):
            m = t.presso(p, 0.26)
            if m.any():
                q = np.full(len(p), 9.0); q[m] = _corteccia(p[m], t, 0.015, 1.7, 0.14, 0.12, 121 + k); d = fondi(d, q, 0.030)
        # le spaccature
        davanti = z > -0.02; taglio = np.full(len(p), 9.0)
        scaglie = liscio(0.44, 0.56, rumore(p * V(1, 0.55, 1), 22.0, 131))
        for dx, w0, fuori in _spezzata(p, SPACCATE_PATRI, 90):
            q = np.maximum(np.abs(dx) - w0, fuori); d = d - 0.022 * scaglie * np.exp(-((np.abs(dx) - w0 - 0.026) / 0.022) ** 2) * liscio(0.040, -0.030, fuori) * davanti; taglio = np.minimum(taglio, np.where(davanti, q, 9.0))
        d = togli(d, taglio, 0.006); d, quale = _unisci(d, quale, np.maximum(np.maximum(TRONCO_PATRI.misura(p)[0] + 0.078 + 0.040 * (rumore(p, 19.0, 132) - 0.5), np.abs(y - 0.48) - 0.25), -0.10 - z), 2)
        # i funghetti a mensola, pallidi, sulla gobba e sui fianchi
        for alto, g, r in mensoline:
            q, _, rt = TRONCO_PATRI.punto((alto - 0.12) / 0.90); v = (p - V(q[0], alto, q[2])) @ giro(1, g) - V(0, 0, rt * 0.94); l = np.hypot(v[:, 0] / 1.20, v[:, 2]); piatto = np.hypot(np.maximum(l - r * 0.80, 0), (v[:, 1] - 0.10 * l + 0.03) * (1 + 0.8 * (v[:, 1] < 0.0) * (l / r))) - 0.018 - 0.026 * np.clip(1 - l / r, 0, 1) - 0.004 * np.cos(l * 130)
            d, quale = _unisci(d, quale, piatto * 0.9, 1, 0.008)
        # il bastone, e le dita di radice che lo stringono
        d, quale = _unisci(d, quale, capsula(p, b0, b1, 0.0215, 0.0175) - 0.003 * np.cos(y * 31.0 + 1.0), 1)
        for t in dita:
            m = t.presso(p, 0.10); q = np.full(len(p), 9.0); q[m] = t.misura(p[m])[0]; d, quale = _unisci(d, quale, q, 0, 0.012)
        return d, _materie(quale)
    forma = scolpisci_fine(f, (-0.90, -0.14, -0.90), (0.90, 1.24, 0.90), 0.0135, 6600, luce=(0.022, 0.065, 0.170), largo=0.03, intera=60, peso_colori=0.5); forma = _rada(forma, 6400, 0.5); P = forma[0]; U = np.zeros((len(P), 2)); fuori = TRONCO_PATRI.misura(P)[0]
    for (dx, w0, a), quanto in zip(_spezzata(P, SPACCATE_PATRI, 90), (0.034, 0.016, 0.016)):
        U[:, 0] += np.where(P[:, 2] > 0, np.sign(dx) * quanto * np.exp(-(np.maximum(np.abs(dx) - w0, 0) / 0.060) ** 2) * liscio(0.02, -0.09, a) * liscio(-0.090, -0.025, fuori), 0.0)
    U[forma[2][:, 3] < 0.5] = 0.0; _calore(forma, _spezzata(P, SPACCATE_PATRI, 90), 133); caso = np.random.default_rng(42); fili = []
    for k in range(11):                                                                    # le radichette
        t = radici[k]; q, _, r = t.punto(caso.uniform(0.45, 0.75)); g = np.arctan2(q[0], q[2]) + caso.uniform(-0.9, 0.9); l = caso.uniform(0.12, 0.24); e = V(np.sin(g), 0, np.cos(g)); fili.append(_filo([q, q + e * l * 0.5 + V(0, 0.02, 0), q + e * l * 0.9 + V(0, -0.5 * q[1], 0), q + e * l + V(0, -q[1] - 0.03, 0)], [0.020, 0.015, 0.010, 0.004], 3, 0, 0.7, 1, k))
    return insieme5((*forma[:4], U), *fili)


TESCHIO_PATRI = (V(0.150, -0.012, 0.455), (-10, 15, -13), 0.94)          # nel morso della seconda tettoia, piantato nella prima: di chi si è seduto lì e non si è più alzato
# le tettoie: dove sta il mezzo, quanto sono larghe (davanti, di lato, dietro), quanto sale il centro, di quanto pendono (di lato, in avanti)
TETTOIE_PATRI = ((V(0.0, -0.030, 0.070), (0.80, 0.88, 0.70), 0.170, 0.036, (0.04, -0.07), 3), (V(-0.060, 0.130, 0.040), (0.58, 0.58, 0.52), 0.115, 0.030, (-0.12, -0.02), 5), (V(0.060, 0.272, 0.010), (0.36, 0.38, 0.34), 0.075, 0.026, (0.14, 0.02), 7))
MORSI_PATRI = (((-9, 17, 0.30), (52, 14, 0.20), (163, 13, 0.14), (-128, 8, 0.10)), ((19, 25, 0.34), (-96, 10, 0.14), (200, 12, 0.16)), ((-50, 18, 0.20), (110, 14, 0.16)))          # gradi, quanto è largo, quanto entra
CREPE_PATRI = ((-74, 3.6, 0.34), (-41, 3.0, 0.22), (22, 3.2, 0.26), (84, 3.8, 0.38), (118, 2.8, 0.20), (139, 3.2, 0.30), (-160, 3.4, 0.30))          # dove il fungo si è fenduto seccando: gradi, mezza larghezza, quanto entra (le altre tettoie le hanno girate)


def _giro_tettoia(k, a):
    """Fin dove arriva la tettoia k in quella direzione: larga, mai tonda, coi suoi morsi."""
    (av, la, di), sm = TETTOIE_PATRI[k][1], TETTOIE_PATRI[k][5]; c, s = np.cos(a), np.sin(a); R = np.sqrt((np.where(c > 0, av, di) * c) ** 2 + (la * s) ** 2); R = R * (1 + 0.040 * np.cos(4 * a + sm) + 0.14 * (rumore(np.stack([c * 2.4, s * 2.4, 0 * a], 1), 1.0, 140 + sm) - 0.5) + 0.085 * (rumore(np.stack([c * 9.0, s * 9.0, 0 * a], 1), 1.0, 145 + sm) - 0.5))
    for g, largo, quanto in MORSI_PATRI[k]:
        e = np.abs((a - np.radians(g) + np.pi) % T - np.pi); R = R - quanto * la * (1 - liscio(0.55, 1.0, e / np.radians(largo)))
    return R


def _crepe_tettoia(k, a, r, R):
    """Le fenditure dall'orlo verso il mezzo: positivo dove il fungo si è aperto."""
    d = np.full(len(a), -9.0)
    for g, mezza, quanto in CREPE_PATRI:
        storta = a - 0.05 * np.sin(r * 21.0 + g); e = np.abs((storta - np.radians(g + 47 * k) + np.pi) % T - np.pi); da = R - quanto * TETTOIE_PATRI[k][1][1]; d = np.maximum(d, np.where(r > da - 0.03, (np.radians(mezza) * np.clip((r - da) / np.maximum(R - da, 0.01), 0, 1) ** 0.7 - e) * np.maximum(r, 0.05), -9.0))
    return d


def _faccia_tettoia(p, k):
    """Quanto si è sopra la faccia di sopra (y), a che frazione del raggio, in che direzione, quant'è il raggio lì."""
    c, _, cono, sp, (ix, iz), sm = TETTOIE_PATRI[k]; x, y, z = (p - c).T; a = np.arctan2(x, z); r = np.hypot(x, z); R = _giro_tettoia(k, a); t = r / R; y = y - ix * x - iz * z
    anelli = (t * 6.3 + 0.9 * rumore(np.stack([x * 2.2, z * 2.2, 0 * x], 1), 1.0, 150 + sm)) % 1.0          # ogni stagione un gradino
    su = cono * (1 - np.clip(t, 0, 1.3) ** 1.5) - 0.024 * anelli * liscio(0.10, 0.30, t) - 0.020 * liscio(0.86, 1.0, t) + 0.040 * (rumore(p, 5.5, 155 + sm) - 0.5) + 0.016 * (rumore(p, 14.0, 157 + sm) - 0.5); return y - su, t, a, R, anelli, su


def patriarca_mensole():
    """Tre tettoie di fungo laccato, una sull'altra come i tetti di una pagoda in rovina, e in cima spunta il tronco rotto; sotto le lamelle, che davanti sono denti. Fra la prima e la seconda sono
    rimasti il cappello di paglia di un pellegrino e, da un'altra parte, la sua testa."""
    tronco = lambda p: np.maximum(capsula(p, V(0.0, -0.080, 0.060), V(0.010, 0.430, 0.010), 0.200, 0.100) + 0.034 * (rumore(p * V(1, 0.3, 1), 19.0, 161) - 0.5), _taglio_rotto(p, (0.010, 0.385, 0.010), (0.25, 1.0, 0.15), 162, 0.13))
    def f(p):
        d = tronco(p); quale = np.zeros(len(p))
        for k in range(3):
            h, t, a, R, _, su = _faccia_tettoia(p, k); sp = TETTOIE_PATRI[k][3]; sotto = sp * (1.35 + 1.3 * (1 - np.clip(t, 0, 1)))          # più spessa verso il tronco
            q = -fondi(-np.maximum(h, -h - sotto), -(t - 1) * R, 0.016); q = np.maximum(q, _crepe_tettoia(k, a, t * R, R)); d, quale = _unisci(d, quale, q * 0.80, 0, 0.020); quale = np.where((q * 0.80 <= d + 0.004) & (-h > sotto * 0.62) & (t < 0.965), 1.0, quale)
        return d, _materie(quale)
    forma = scolpisci_fine(f, (-1.10, -0.36, -0.86), (1.10, 0.66, 1.10), 0.0180, 0, luce=(0.022, 0.065, 0.170), largo=0.05, intera=80); forma = _rada(forma, 5400, 0.45, lambda g: np.where((g[1][:, 1] < -0.25) | (g[2][:, 1] < 0.5), 0.10, 1.0)); P, c = forma[0], forma[2]          # il rovescio non lo guarda quasi nessuno
    c[(c[:, 1] < 0.5) & (forma[1][:, 1] > -0.30), 1] = 1.0                                 # lamelle solo dove si guarda in giù: sull'orlo farebbero triangolini neri
    c[:, 2] *= 0.35                                                                        # B: quant'è giovane il fungo. L'orlo di ogni tettoia è pallido, il resto è lacca vecchia (le stagioni le fa lo shader); a 1 il legno nudo e l'osso
    for k in range(3):
        h, t, _, _, _, _ = _faccia_tettoia(P, k); m = (np.abs(h) < 0.050) & (t < 1.05) & (c[:, 3] > 0.5); c[m, 2] = np.maximum(c[m, 2], 0.86 * liscio(0.925, 0.99, t)[m])
    c[(np.abs(tronco(P)) < 0.016) & (P[:, 1] > 0.27), 2] = 0.90
    dove, gradi, mis = TESCHIO_PATRI; cranio = scolpisci_fine(lambda p: (_cranio_uomo(_a_posto(p, dove, gradi), mis), _materie(np.zeros(len(p)))), tuple(dove - V(0.15, 0.04, 0.17)), tuple(dove + V(0.15, 0.27, 0.17)), 0.0085, 760, luce=(0.010, 0.030, 0.070), largo=0.02, intera=40, peso_colori=0.3); cranio[2][:, 1:] = (1.0, 1.0, 1.0)
    # i denti: lamelle appuntite che pendono dall'orlo davanti
    caso = np.random.default_rng(44); denti = []; passo = 6.0
    for g in np.arange(-116, 122, passo):
        for fila in (0, 1):
            a = np.radians(g + passo * 0.5 * fila + caso.uniform(-1.6, 1.6)); R = float(_giro_tettoia(0, np.array([a]))[0]); t = 0.930 - 0.085 * fila; r = R * t; co = TETTOIE_PATRI[0][0]; q = co + V(np.sin(a) * r, 0, np.cos(a) * r); h, _, _, _, _, _ = _faccia_tettoia(q[None], 0); q[1] -= float(h[0]) + 0.030
            e = V(np.sin(a), 0, np.cos(a)); lato = V(e[2], 0, -e[0]); l = caso.uniform(0.060, 0.130) * (1.0 if fila == 0 else 0.75) * (1.15 if abs(g + 11) < 45 else 0.85); mezzo = 0.036; sp = 0.0125; A = [q + e * mezzo + V(0, 0.012, 0), q - e * mezzo + V(0, 0.012, 0), q + lato * sp + V(0, 0.012, 0), q - lato * sp + V(0, 0.012, 0), q - e * 0.012 + V(0, -l, 0) + lato * caso.uniform(-0.012, 0.012)]
            tri = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4)]; Pd = np.array([A[i] for tr in tri for i in tr]); Nd = np.repeat([np.cross(A[b] - A[a0], A[c0] - A[a0]) / np.linalg.norm(np.cross(A[b] - A[a0], A[c0] - A[a0])) for a0, b, c0 in tri], 3, 0); centro = (A[0] + A[1]) / 2; F = np.arange(12).reshape(4, 3)
            for i in range(4):
                if Nd[i * 3] @ (Pd[i * 3] - centro) < 0:
                    Nd[i * 3:i * 3 + 3] *= -1; F[i] = F[i][::-1]
            cd = np.tile([0.85, 0.0, 0.35, 1.0], (12, 1)); cd[[2, 5, 8, 11], 0] = 1.0; denti.append((Pd, Nd, cd, F, np.zeros((12, 2))))
    return insieme5(_senza_uv(forma), _senza_uv(cranio), _cappello_paglia((-0.400, 0.075, 0.455), (34, -41, 8)), *denti)


def _cappello_paglia(dove, gradi, R=0.230, H=0.145, giri=18, trecce=6):
    """Un cappello di paglia da pellegrino: trecce cucite a spirale attorno a una punta; da una parte è sfondato, la tesa è mangiata. Due facce, sopra e sotto. È la terza materia."""
    a = np.linspace(0, T, giri + 1); righe = []
    for k in range(trecce):                                                                # ogni treccia è un gradino: il dorso tondo e il punto dove si cuce alla prossima
        righe += [(k + 0.12, 0.000), (k + 0.55, 0.011)]
    righe.append((trecce, 0.002)); mangiata = 1 - 0.20 * np.clip(rumore(np.stack([np.cos(a) * 2.0, np.sin(a) * 2.0, 0 * a], 1), 1.0, 171) - 0.50, 0, 1) * 2 - 0.16 * np.exp(-(((a - 4.4 + np.pi) % T - np.pi) / 0.30) ** 2); G = giro(1, gradi[1]) @ giro(2, gradi[2]) @ giro(0, gradi[0]); pezzi = []
    for verso, sotto in ((1, 0.0), (-1, 0.014)):
        file = righe if verso > 0 else righe[::4] + [righe[-1]]; P = []
        for q, gonfio in file:
            t = q / trecce; r = R * t * np.where(t > 0.55, 1 + (mangiata - 1) * (t - 0.55) / 0.45, 1.0); y = H * (1 - t ** 0.92) + gonfio * verso - sotto - 0.055 * np.exp(-(((a - 0.9 + np.pi) % T - np.pi) / 0.55) ** 2) * np.sin(np.pi * min(t * 1.1, 1.0)); P.append(np.stack([np.sin(a) * r, y, np.cos(a) * r], 1))
        P = np.array(P); Q = _normali(P); Q = Q * np.sign((Q * V(0, 1, 0)).sum(2).mean()) * verso; C = _colori(P.shape[0] * P.shape[1], 2).reshape(P.shape[:2] + (4,)); C[..., 0] = 1 + np.array([0.28 if k % 2 == 0 else 1.0 for k in range(len(file))])[:, None] if verso > 0 else 1.30; C[..., 2] = 0.0; f = _griglia(P, Q, C); pezzi.append(_senza_uv(f[:4]))
    return _spostata(insieme5(*pezzi), dove, G)


def _striscia(q0, e, l, w, sporge, torce=0.0, nu=1, nv=5, coda=0.35):
    """Una ciocca di micelio: parte da q0, si scosta nel verso e e cade dritta."""
    lato = V(e[2], 0, -e[0])
    def pu(u, v):
        b = (2 * u - 1) * w * (1 - (1 - coda) * v); g = torce * v; return list(q0[:, None, None] + e[:, None, None] * (sporge * np.sin(np.minimum(v * 2.2, 1.57)) + b * np.sin(g)) + V(0, -1, 0)[:, None, None] * l * v + lato[:, None, None] * (b * np.cos(g) + 0.10 * w * np.sin(v * 7 + l * 30)))
    return _girato_in_fuori(_foglio(pu, nu, nv, lambda u, v: 1.0 - 0.25 * v), (0, 0))


def patriarca_barba():
    """La barba di un vecchio: micelio che cola da sotto la tettoia, scavalca le radici e in mezzo arriva quasi a terra. Davanti è rada: fra una ciocca e l'altra si vede la brace."""
    caso = np.random.default_rng(51); pezzi = []
    for k, g in enumerate((-96, -84, -74, -65, -57, -50, -44, -38, -33, -28, -23, -18, -12, -5, 9, 15, 20, 25, 30, 36, 42, 49, 57, 66, 76, 88)):
        y0 = caso.uniform(0.66, 0.78); a = np.radians(g + caso.uniform(-2, 2)); e = V(np.sin(a), 0, np.cos(a)); raggi = np.linspace(0.05, 0.55, 200); d = TRONCO_PATRI.misura(V(0, y0, 0) + e[None] * raggi[:, None])[0]; r = raggi[int(np.argmin(np.abs(d)))] - 0.010
        fondo = 0.07 + 0.34 * (abs(g) / 96) ** 1.6 + caso.uniform(0.0, 0.13); stretta = 0.55 if abs(g) < 16 else 1.0; pezzi.append(_striscia(V(0, y0, 0) + e * r, e, y0 - fondo, caso.uniform(0.030, 0.054) * stretta, caso.uniform(0.17, 0.25) - 0.05 * (abs(g) > 70), caso.uniform(-0.7, 0.7), 1, 6, 0.38))
        if k % 4 == 0:
            q = V(0, y0 - 0.03, 0) + e * r; pezzi.append(_filo([q, q + e * 0.16 + V(0, -0.14, 0), q + e * 0.21 + V(0.01, -0.34, 0), q + e * 0.20 + V(0, -(y0 - 0.06), 0)], [0.007, 0.006, 0.005, 0.002], 3, 0, 0.9, 1, k))
    return insieme5(*pezzi)


def patriarca_frange():
    """Il micelio che pende dall'orlo delle tettoie, ai lati e dietro: da lontano sono i capelli bianchi sotto il cappello."""
    caso = np.random.default_rng(52); pezzi = []
    for k in range(30):
        g = ((-148, -108, -80, -56, 78, 104, 136, 178)[k % 8] + caso.uniform(-13, 13)); a = np.radians(g); R = float(_giro_tettoia(0, np.array([a]))[0]); e = V(np.sin(a), 0, np.cos(a)); q = TETTOIE_PATRI[0][0] + e * R * 0.90; q[1] -= float(_faccia_tettoia(q[None], 0)[0][0]) + 0.040; pezzi.append(_striscia(q, e, caso.uniform(0.16, 0.52), caso.uniform(0.016, 0.040), 0.02, caso.uniform(-0.9, 0.9), 1, 4, 0.35))
    for g in (-120, -60, 62, 84, 190):
        a = np.radians(g); R = float(_giro_tettoia(1, np.array([a]))[0]); e = V(np.sin(a), 0, np.cos(a)); q = TETTOIE_PATRI[1][0] + e * R * 0.92; q[1] -= float(_faccia_tettoia(q[None], 1)[0][0]) + 0.030; pezzi.append(_striscia(q, e, caso.uniform(0.10, 0.17), caso.uniform(0.035, 0.060), 0.03, caso.uniform(-0.5, 0.5), 1, 3, 0.40))
    return insieme5(*pezzi)


def _ad_anello(r, grosso, lati, giri, schiaccia=1.0, da=0.0, a=T, materia=0):
    """Un anello di ferro o di bronzo, in piedi nel piano x-y, col mezzo nell'origine."""
    t = np.linspace(da, a, giri + 1); pieno = abs(a - da - T) < 1e-6; f = Tubo([(np.sin(v) * r, np.cos(v) * r * schiaccia, 0.0) for v in t], [grosso] * (giri + 1), 1, 0.0).pelle(lati, 0.9, not pieno); f[2][:, 1] = 0.0 if materia == 1 else 1.0; return _senza_uv(f)


def patriarca_bronzo():
    """La testa del bastone: il puntale, l'anello grande, la gemma di bronzo in cima. Origine dove finisce il legno."""
    gambo = _senza_uv(_tornio([(0.0, -0.060), (0.027, -0.058), (0.030, -0.030), (0.022, -0.020), (0.024, 0.012), (0.014, 0.022), (0.012, 0.040), (0.0, 0.046)], 8)); cima = _senza_uv(_tornio([(0.0, 0.205), (0.016, 0.209), (0.010, 0.222), (0.020, 0.238), (0.010, 0.262), (0.0, 0.282)], 7))
    return insieme5(gambo, _spostata(_ad_anello(0.088, 0.0110, 5, 14, 1.02), (0, 0.120, 0)), cima)


def patriarca_anelli():
    """Gli anelli infilati nella testa del bastone: suonano a ogni passo. Origine dove sono appesi."""
    pezzi = []
    for x, g in ((-0.050, 28), (0.045, -35), (0.060, 62)):
        pezzi.append(_spostata(_ad_anello(0.044, 0.0068, 4, 9), (x, -0.038, 0.0), giro(1, g)))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ Fiore di Luna: un ramo nero che nasce da un cranio, e in cima un fiore di pelle secca con una luce fredda in fondo
STELO_LUNA = Tubo([(0.020, 0.150, -0.110), (0.105, 0.400, -0.045), (-0.085, 0.730, 0.050), (0.070, 1.060, -0.035), (-0.015, 1.330, 0.005), (0.0, 1.500, 0.0)], [0.088, 0.070, 0.060, 0.054, 0.060, 0.090], 5)
COMPAGNO_LUNA = Tubo([(0.090, 0.060, -0.190), (-0.060, 0.330, -0.100), (0.070, 0.620, 0.075), (0.040, 0.900, -0.070), (-0.055, 1.120, 0.050), (0.110, 1.290, 0.090), (0.235, 1.370, 0.115)], [0.046, 0.040, 0.034, 0.030, 0.025, 0.018, 0.005], 4)
CUORE_LUNA = V(0.0, 1.740, 0.0)
ROTTURA_LUNA = (0.065, 0.300, -0.075)          # dove il ramo si spezza quando lo abbattono: il gioco lo fa girare qui (funghi.gd, Fiore.ROTTURA)


def _legno_luna(p, tubi, grosso=0.0):
    """Rami neri fusi insieme: [(tubo, quanto si fonde)]."""
    legno = np.full(len(p), 9.0)
    for t, k in tubi:
        m = t.presso(p, 0.14)
        if m.any():
            q = np.full(len(p), 9.0); q[m] = _corteccia(p[m], t, 0.014 if t is STELO_LUNA else 0.007, 1.9 if t is STELO_LUNA else 1.5, 1.3 if t is STELO_LUNA else 1.0, 0.16 if t is STELO_LUNA else 0.13, 201 if t is STELO_LUNA else 211) - grosso; legno = fondi(legno, q, k)
    return legno


def luna_base():
    """Il cranio di una bestia mezzo sepolto; le radici gli escono dalla fronte spaccata e dalle orbite, e in mezzo c'è il moncone scheggiato da cui sale il ramo."""
    radici = [Tubo([(0.020 + 0.05 * np.sin(g), 0.260, -0.110 + 0.05 * np.cos(g)), (np.sin(g) * 0.17, y, -0.10 + np.cos(g) * 0.20), (np.sin(g + 0.25) * 0.31 * l, 0.060, -0.05 + np.cos(g + 0.25) * 0.33 * l), (np.sin(g + 0.5) * 0.47 * l, -0.050, np.cos(g + 0.5) * 0.47 * l)], [0.046, 0.038, 0.026, 0.006], 4) for g, y, l in ((0.5, 0.235, 1.0), (1.7, 0.170, 1.1), (2.9, 0.150, 0.9), (4.0, 0.160, 1.1), (5.5, 0.240, 1.0))]
    def f(p):
        osso, corna = _cranio_bestia(_a_posto(p, (0.0, -0.045, 0.075), (-7, 12, 4)), 0.94); moncone = np.maximum(_legno_luna(p, [(STELO_LUNA, 0.0), (COMPAGNO_LUNA, 0.016)], 0.012), _taglio_rotto(p, (0.065, 0.345, -0.075), (0.15, 1.0, -0.1), 205, 0.11))
        d, quale = _unisci(np.minimum(osso, corna), np.ones(len(p)), fondi(moncone, _legno_luna(p, [(t, 0.030) for t in radici]), 0.035), 0); return d, _materie(quale)
    forma = scolpisci_fine(f, (-0.66, -0.12, -0.66), (0.66, 0.66, 0.72), 0.0110, 2700, luce=(0.015, 0.045, 0.120), largo=0.04, intera=60, peso_colori=0.5); return _senza_uv(_rada(forma, 2700, 0.5))


def luna_ramo():
    """Il ramo nero che si torce fino in cima e lì si apre come una mano; fra le dita, il cuore freddo del fiore e i suoi stami."""
    dita = []
    for k in range(6):                                                                     # le dita che tengono il fiore: una è spezzata
        g = T * k / 6 + 0.35; e = lambda r, y, gg=0.0, g=g: (np.sin(g + gg) * r, y, np.cos(g + gg) * r); fine = (1.0, 0.86, 1.06, 0.58, 0.94, 1.02)[k]
        dita.append(Tubo([e(0.030, 1.440), e(0.130, 1.520, 0.1), e(0.225, 1.620, 0.25), e(0.262, 1.620 + 0.145 * fine, 0.36), e(0.240, 1.620 + 0.290 * fine, 0.42)], [0.046, 0.036, 0.027, 0.018, 0.004], 4))
    caso = np.random.default_rng(71); spine = []
    for k in range(10):
        q, v, r = STELO_LUNA.punto(0.24 + 0.066 * k); g = k * 2.4 + caso.uniform(-0.4, 0.4); e = V(np.sin(g), 0.35, np.cos(g)); e = e - v * (e @ v); e /= np.linalg.norm(e); l = caso.uniform(0.055, 0.110); spine.append((q + e * r * 0.55, q + e * (r + l) + V(0, caso.uniform(-0.01, 0.05), 0)))
    def f(p):
        d = _legno_luna(p, [(STELO_LUNA, 0.0), (COMPAGNO_LUNA, 0.016)] + [(t, 0.020) for t in dita])
        for a, b in spine:
            d = fondi(d, capsula(p, a, b, 0.0150, 0.0035), 0.014)
        d = np.maximum(d, _taglio_rotto(p, (0.065, 0.225, -0.085), (-0.1, -1.0, 0.1), 206, 0.09)); cuore = capsula(p, CUORE_LUNA + V(0, -0.050, 0), CUORE_LUNA + V(0.012, 0.300, -0.008), 0.108, 0.042) - 0.050 * (rumore(p, 13.0, 221) - 0.5); d, quale = _unisci(d, np.zeros(len(p)), cuore, 2); return d, _materie(quale)
    forma = scolpisci_fine(f, (-0.42, 0.14, -0.42), (0.42, 2.16, 0.42), 0.0110, 3700, luce=(0.015, 0.045, 0.120), largo=0.02, intera=60, peso_colori=0.5); forma = _rada(forma, 3700, 0.5); P, c = forma[0], forma[2]; m = c[:, 3] < 0.5; c[m, 0] = np.clip(0.10 + 1.0 * liscio(0.30, 0.70, rumore(P, 15.0, 222)), 0, 1)[m]; fili = []
    for k in range(9):                                                                     # gli stami: fili neri con la testa pallida
        g = k * 2.4; e = V(np.sin(g), 0, np.cos(g)); r = 0.085 + 0.040 * ((k * 0.618) % 1); alto = 0.26 + 0.14 * ((k * 0.382) % 1); fili.append(_filo([CUORE_LUNA + e * r * 0.6 + V(0, 0.07, 0), CUORE_LUNA + e * r + V(0, alto * 0.6, 0), CUORE_LUNA + e * r * 1.7 + V(0, alto, 0)], [0.007, 0.006, 0.010], 3, 0, 0.8, 2, k))
    return insieme5(_senza_uv(forma), *fili)


# i petali: a che giro; di quanto pendono in fuori (gradi dalla verticale: in basso, a metà, in punta); quanto sono lunghi e larghi; di quanto si avvitano. Prima quelli di dentro, chiusi come dita; poi quelli di
# fuori, con la punta che si rovescia, uno già corto; l'ultimo si è rotto e pende sul ramo
PETALI_LUNA = ((20, 30, 0, -27, 0.82, 0.160, 10), (112, 33, 2, -20, 0.90, 0.172, -14), (200, 28, -2, -30, 0.78, 0.158, 8), (290, 34, 1, -14, 0.86, 0.168, -10),
               (62, 46, 9, 62, 0.98, 0.225, 14), (150, 51, 17, 84, 0.86, 0.220, -18), (238, 48, 7, 50, 1.02, 0.235, 12), (322, 53, 21, 40, 0.58, 0.215, -12), (4, 66, 104, 158, 0.86, 0.22, 26))


def luna_petali():
    """I petali, chiusi a metà: a coppa, con le pieghe lunghe della pelle seccata. Le nervature, i morsi e le bruciature li fa lo shader (creatura_antica_petalo)."""
    pezzi = []
    for k, (g, da, meta, a, l, w, avvita) in enumerate(PETALI_LUNA):
        e0 = V(np.sin(np.radians(g)), 0, np.cos(np.radians(g))); passi = np.linspace(0, 1, 33); ang = np.radians(np.interp(passi, [0, 0.18, 0.55, 0.78, 1.0], [da, da * 0.85 + meta * 0.15, meta, (meta + a) / 2, a])); ang = np.convolve(np.pad(ang, 3, "edge"), np.ones(7) / 7, "valid"); x = np.concatenate([[0], np.cumsum(np.sin(ang[1:]) * l / 32)]); y = np.concatenate([[0], np.cumsum(np.cos(ang[1:]) * l / 32)]); ph = np.random.default_rng(300 + k).uniform(0, T, 3)
        def pu(u, v, e0=e0, x=x, y=y, w=w, avvita=avvita, ph=ph, ang=ang):
            b = 2 * u - 1; largo = w * ((0.26 + 0.74 * liscio(0.0, 0.42, v)) * (1 - v ** 2.8) ** 0.72 + 0.012) * (1 + 0.06 * np.sin(v * 13 + ph[0] + 2 * b)); t = np.radians(avvita) * v; lato = V(e0[2], 0, -e0[0]); r = 0.060 + np.interp(v, passi, x); h = 1.500 + np.interp(v, passi, y); pend = np.interp(v, passi, ang)
            conca = -0.42 * largo * b ** 2 + 0.022 * np.cos(b * 9.4 + ph[1]) * np.sin(np.pi * v) + 0.034 * np.sin(v * 17 + ph[2]) * np.abs(b) ** 3; s = b * largo; fuori = conca + s * np.sin(t); dl = s * np.cos(t); return list(e0[:, None, None] * (r + fuori * np.cos(pend)) + V(0, 1, 0)[:, None, None] * (h - fuori * np.sin(pend)) + lato[:, None, None] * dl)
        pezzi.append(_girato_in_fuori(_foglio(pu, 8, 12, lambda u, v: 0.95 - 0.30 * v), (0, 0)))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ le figure: pezzo → dove il gioco lo appende a figura ferma, e i colori dell'anteprima (prima, seconda, terza)
FIGURE = {
    "saltatore": {"saltatore_ceppo": ((0, 0, 0), ("5c4029", "a38c56", "ff7a1c")), "saltatore_cappella": ((0, 0.72, 0), ("6e3a20", "8a7450", "17110d")), "saltatore_lembi": ((0, 0.72, 0), ("7c4526", "8a7450", "17110d")),
                  "saltatore_campana": ((0.385, 0.545, 0.300), ("8a6a34", "a38c56", "000000"))},
    "luna": {"luna_base": ((0, 0, 0), ("2c2622", "a89a78", "000000")), "luna_ramo": ((0, 0, 0), ("2c2622", "a89a78", "3a86b4")), "luna_petali": ((0, 0, 0), ("8a7656", "a89a78", "3a86b4"))},
    "patriarca": {"patriarca_tronco": ((0, 0, 0), ("4a3a2a", "9a8a66", "c81e0c")), "patriarca_mensole": ((0, 0.90, 0), ("573020", "9a8660", "a38c56")), "patriarca_barba": ((0, 0, 0), ("8a8266", "9a8a66", "000000")), "patriarca_frange": ((0, 0.90, 0), ("8a8266", "9a8a66", "000000")),
                  "patriarca_bronzo": ((0.640, 1.120, 0.500), ("8a6a34", "a38c56", "000000")), "patriarca_anelli": ((0.640, 1.170, 0.500), ("8a6a34", "a38c56", "000000"))},
    "sporifero": {"sporifero_gambo": ((0, 0, 0), ("4a4230", "6a5a3c", "000000")), "sporifero_vescia": ((0, 1.30, 0), ("7a6238", "a38c56", "93a51e")), "sporifero_lembi": ((0, 1.30, 0), ("6a5632", "a38c56", "000000")), "sporifero_sigillo": ((0, 1.30, 0), ("a89468", "1c1410", "000000"))},
}


# ------------------------------------------------------------------ la luce vera della figura montata, e l'anteprima
def _punti(forma, quanti, caso):
    """Punti sparsi sulla superficie, tanti quanti ne chiede l'area: posizione, normale, colore."""
    P, N, C, F = forma[:4]; a = np.linalg.norm(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), axis=1); i = caso.choice(len(F), quanti, p=a / a.sum()); u, v = caso.random(quanti), caso.random(quanti); m = u + v > 1; u[m], v[m] = 1 - u[m], 1 - v[m]; w = np.stack([1 - u - v, u, v], 1)
    return [np.einsum("ij,ijk->ik", w, x[F[i]]) for x in (P, N, C)]


def _aria(P, N, folla, quante=110, lato=170):
    """Quanto cielo vede ogni punto della figura intera: la si guarda da tante parti, e ogni volta chi sta dietro a qualcosa resta al buio. `folla`: punti sparsi su tutti i pezzi."""
    somma, peso = np.zeros(len(P)), np.zeros(len(P)); k = np.arange(quante) + 0.5
    for y, g in zip(1 - 2 * k / quante, k * 2.399963):
        if y < -0.45:
            continue
        w = V(np.sqrt(1 - y * y) * np.cos(g), y, np.sqrt(1 - y * y) * np.sin(g)); u = np.cross(w, V(0.31, 0.90, 0.17)); u /= np.linalg.norm(u); v = np.cross(w, u); q = np.stack([folla @ u, folla @ v], 1); mn = q.min(0); sc = (lato - 3) / (q.max(0) - mn).max()
        i = ((q - mn) * sc).astype(int) + 1; mappa = np.full(lato * lato, -9e9); np.maximum.at(mappa, i[:, 0] * lato + i[:, 1], folla @ w)
        j = np.clip(((np.stack([P @ u, P @ v], 1) - mn) * sc).astype(int) + 1, 0, lato - 1); c = np.clip(N @ w, 0, 1); vede = (P @ w) > mappa[j[:, 0] * lato + j[:, 1]] - (1.2 + 1.6 * np.sqrt(1 - c * c) / np.maximum(c, 0.15)) / sc; c = c * (0.55 + 0.45 * y); somma += vede * c; peso += c
    return somma / np.maximum(peso, 1e-9)


def _sfuma(forma, valore, giri=2):
    """Leviga un numero per vertice coi vicini della stessa materia: un vertice solo più scuro farebbe una macchia a triangolo."""
    P, C, F = forma[0], forma[2], forma[3]; stesso = (C[:, 1] > 0.5) * 2 + (C[:, 3] > 0.5); lati = np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]); lati = lati[stesso[lati[:, 0]] == stesso[lati[:, 1]]]; A, B = np.concatenate([lati, lati[:, ::-1]]).T
    for _ in range(giri):
        somma, conta = np.zeros(len(P)), np.zeros(len(P)); np.add.at(somma, A, valore[B]); np.add.at(conta, A, 1.0); valore = np.where(conta > 0, 0.45 * valore + 0.55 * somma / np.maximum(conta, 1), valore)
    return valore


def _illumina(nome, pezzi):
    """Mette nei colori (R) la luce della figura montata, insieme a quella delle pieghe che ogni pezzo ha già. Un punto con R oltre 1 ha la sua ombra disegnata apposta (R - 1: le trecce del cappello): quella
    resta netta, non si sfuma coi vicini."""
    caso = np.random.default_rng(3); posti = FIGURE[nome]; quanti = {k: np.linalg.norm(np.cross(f[0][f[3][:, 1]] - f[0][f[3][:, 0]], f[0][f[3][:, 2]] - f[0][f[3][:, 0]]), axis=1).sum() for k, f in pezzi.items()}; tutti = sum(quanti.values())
    folla = np.concatenate([_punti(_spostata(f, posti[k][0]), int(190000 * quanti[k] / tutti) + 400, caso)[0] for k, f in pezzi.items()]); esce = {}
    for k, f in pezzi.items():
        P = f[0] + V(*posti[k][0]); a = 0.13 + 1.07 * np.maximum(_aria(P, f[1], folla), 0.75 * _aria(P, -f[1], folla) if k in SOTTILI else 0.0) ** 0.85; c = f[2].copy(); r = c[:, 0]; netta = r > 1.001; r = np.where(netta, r - 1, r)
        c[:, 0] = np.where((c[:, 3] < 0.5) & (k in BRACI), r, np.clip(np.where(netta, r * _sfuma(f, a), _sfuma(f, np.clip(np.maximum((0.30 + 0.70 * r) * a, MINIMA.get(k, 0.0) * r), 0, 1))), 0, 1)); esce[k] = (f[0], f[1], c, *f[3:])
    return esce


SOTTILI = ("saltatore_lembi", "sporifero_lembi", "sporifero_sigillo", "patriarca_barba", "patriarca_frange", "luna_petali")          # a una faccia sola: vale la luce della parte più chiara
MINIMA = {"patriarca_barba": 0.62, "patriarca_frange": 0.50, "sporifero_lembi": 0.40, "luna_petali": 0.55}          # non meno chiare di così, anche dove non arriva luce
BRACI = ("saltatore_ceppo", "sporifero_vescia", "patriarca_tronco", "luna_ramo")            # la terza materia è la brace: R dice quanto scotta


def _anteprima(dove, nome, pezzi, lato, viste, vicino=None):
    """La figura montata, coi colori di massima e le macchie a quadretti: per giudicarla senza accendere il gioco."""
    from PIL import Image
    caso = np.random.default_rng(1); posti = FIGURE[nome]; tinta = lambda s: (np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0) ** 2.2; P, N, C = [], [], []
    tutto = np.concatenate([f[0] + V(*posti[k][0]) for k, f in pezzi.items()]); centro = (tutto.min(0) + tutto.max(0)) / 2; grande = max(np.ptp(tutto[:, 1]), np.hypot(np.ptp(tutto[:, 0]), np.ptp(tutto[:, 2])) * 0.82) * 1.06
    if vicino:
        centro, grande = V(*vicino[:3]), vicino[3]
    for k, f in pezzi.items():
        if k in BRACI:
            f = (f[0] + np.concatenate([f[4], np.zeros((len(f[0]), 1))], 1) * 0.8, *f[1:])
        p, n, c = _punti(_spostata(f, posti[k][0]), int(lato * lato * (4.5 if len(f[3]) > 900 else 0.5)), caso); uno, due, tre = [tinta(x) for x in posti[k][1]]
        m1, m2 = c[:, 1:2] < 0.5, c[:, 3:4] < 0.5; base = np.where(m2, tre, np.where(m1, due, uno)); grana = 0.45 + 1.1 * (0.6 * rumore(np.floor((p + 9) * 36), 0.31, 2) + 0.4 * rumore(np.floor((p + 9) * 36), 1.0, 3)); o = np.floor(c[:, 0] * 5 + 0.5) / 5
        su = 0.58 + 0.50 * liscio(-0.55, 0.85, n[:, 1]); brace = (m2[:, 0]) & (np.array(tre).max() > 0.3); b = base * (grana * (0.14 + 0.86 * o) * su)[:, None] * (1 + 0.5 * c[:, 2:3]); b[brace] = base[brace] * (0.35 + 0.9 * grana[brace])[:, None]; P.append(p); N.append(n); C.append(np.concatenate([b, brace[:, None] * 1.0], 1))
    P, N, C = np.concatenate(P), np.concatenate(N), np.concatenate(C); tela = []
    for yaw, su in viste:
        a, b = np.radians(yaw), np.radians(su); w = V(np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)); ds = np.cross(V(0, 1, 0), w); ds /= np.linalg.norm(ds); up = np.cross(w, ds); q = P - centro; sc = lato / grande; x = np.round(q @ ds * sc + lato / 2).astype(int); y = np.round(lato / 2 - q @ up * sc).astype(int); z = q @ w
        ok = (x >= 0) & (x < lato) & (y >= 0) & (y < lato); i = y[ok] * lato + x[ok]; L = up * 0.80 + w * 0.42 - ds * 0.55; L /= np.linalg.norm(L); nn = N[ok] * np.sign((N[ok] @ w))[:, None]; col = C[ok]; tono = np.where(col[:, 3] > 0.5, 1.0, 0.16 + 1.25 * np.clip(nn @ L, 0, 1)); rgb = col[:, :3] * tono[:, None]
        ordine = np.argsort(z[ok], kind="stable"); im = np.zeros((lato * lato, 3)) + np.array((0.030, 0.030, 0.034)); im[i[ordine]] = rgb[ordine]; tela.append((np.clip(im * 1.9, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8).reshape(lato, lato, 3))
    os.makedirs(dove, exist_ok=True); Image.fromarray(np.concatenate(tela, 1)).save(os.path.join(dove, nome + ".png"))


def _uno(chi):
    nome, o = chi; casa = os.path.join(o.tieni, nome + ".pkl") if o.tieni else ""
    if casa and os.path.exists(casa) and nome not in o.rifai.split(","):
        with open(casa, "rb") as fh:
            return pickle.load(fh)
    forma = _finita(globals()[nome]())
    if casa:
        os.makedirs(o.tieni, exist_ok=True)
        with open(casa, "wb") as fh:
            pickle.dump(forma, fh)
    return forma


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default="", help="figure, non pezzi"); a.add_argument("--foto", default="", help="cartella delle anteprime"); a.add_argument("--uscita", default=USCITA); a.add_argument("--dentro", action="store_true", help="con --solo: le rifà dentro il file che c'è già")
    a.add_argument("--insieme", type=int, default=3, help="quanti pezzi per volta"); a.add_argument("--tieni", default="", help="cartella dove tenere i pezzi già scolpiti"); a.add_argument("--rifai", default="", help="con --tieni: i pezzi da rifare"); a.add_argument("--lato", type=int, default=620)
    a.add_argument("--viste", default="20:8,-65:10,180:10", help="giro:su, … dell'anteprima (0 = di faccia)"); a.add_argument("--vicino", default="", help="x,y,z,largo: l'anteprima da vicino"); o = a.parse_args()
    figure = [x for x in o.solo.split(",") if x] or list(FIGURE); nomi = [p for f in figure for p in FIGURE[f]]
    with multiprocessing.get_context("fork").Pool(min(o.insieme, len(nomi))) as squadra:
        forme = dict(zip(nomi, squadra.map(_uno, [(n, o) for n in nomi], 1)))
    fatte = {}
    for f in figure:
        pezzi = _illumina(f, {p: forme[p] for p in FIGURE[f]}); fatte.update(pezzi); tutti = 0
        for p, x in pezzi.items():
            tutti += len(x[3]); print("  %-22s %6d vertici %6d triangoli  da %s a %s" % (p, len(x[0]), len(x[3]), np.round(x[0].min(0), 2).tolist(), np.round(x[0].max(0), 2).tolist()))
        print("%-12s %d pezzi, %d triangoli" % (f, len(pezzi), tutti), flush=True)
        if o.foto:
            _anteprima(o.foto, f, pezzi, o.lato, [tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")], [float(k) for k in o.vicino.split(",")] if o.vicino else None)
    if o.solo and not o.dentro:
        return
    prima = leggi_glb(o.uscita) if o.dentro and os.path.exists(o.uscita) else {}; prima.update(fatte); scrivi_glb(o.uscita, {p: prima[p] for f in FIGURE for p in FIGURE[f] if p in prima})
    print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB")


if __name__ == "__main__":
    main()
