#!/usr/bin/env python3
"""Le lanterne spiritate e il mantice della Forgia, nello stile antico: fuochi che qualcuno ha lasciato accesi troppo a lungo.

    python3 tools/effetti/creature_lanterne.py                                       scrive godot/modelli/creature_lanterne.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/creature_lanterne.py --solo spirito_carta --foto cartella  l'anteprima dei pezzi detti
    python3 tools/effetti/creature_lanterne.py --solo spirito --foto cartella        … o di tutta la figura, coi pezzi al loro posto (il nome senza il pezzo)
    … --tieni CARTELLA   tiene da parte i pezzi già scolpiti, sennò ogni volta si rifanno tutti

Ogni specie ha la sua sigla (`spirito_`, `cripta_`, `olla_`, `eco_`, `fornace_`, `canna_`, `lume_`, `campana_`, `anima_`, `mantice_`) e tutti i suoi pezzi stanno nelle stesse coordinate: l'origine è il mezzo della
figura, dove fluttua (`quota` in lanterne.gd), y in alto, il davanti verso +z. Una lanterna sta fra -1,2 e +0,85; a scala 1 è alta quanto un uomo basso. Chi le monta è godot/script/lanterne.gd.
Colori dei vertici: R luce nelle pieghe, G = 0 la seconda materia, B spigolo (sulla carta: quanto è bruciata), A = 0 la terza.
UV dei pezzi sottili (`_carta`, `_stracci`): y = 0 dov'è attaccato, 1 all'orlo che se ne va a brandelli. UV delle cose appese (`_appesi`): x da dove comincia il suo dondolio, y quanti metri sta sotto il suo chiodo
(creatura_antica_pende.gdshader fa dondolare ognuna attorno al suo).
"""
import os
import pickle
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from bottino import T, _colori, _cordone, _di, _fai, _griglia, _normali, _posa, _tornio, _tratto  # noqa: E402,F401
from oggetti import _ciottolo, _verso, principale  # noqa: E402,F401
from ossa import _teschio  # noqa: E402,F401
from rada import Tubo, insieme5  # noqa: E402
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, giro, scatola, togli  # noqa: E402,F401
from statue import consuma, liscio, rumore, specchia  # noqa: E402,F401

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "creature_lanterne.glb")
DATI = os.devnull                                     # `principale` scrive anche i punti d'appoggio degli oggetti del mondo: qui non servono


# ------------------------------------------------------------------ gli attrezzi di queste figure
def _materia(forma, m, luce=None, spigolo=None):
    """La stessa forma in un'altra materia (0, 1, 2)."""
    c = forma[2].copy(); c[:, 1] = 0.0 if m == 1 else 1.0; c[:, 3] = 0.0 if m == 2 else 1.0
    if luce is not None:
        c[:, 0] *= luce
    if spigolo is not None:
        c[:, 2] = spigolo
    return (forma[0], forma[1], c, *forma[3:])


def _uv(forma, u, v):
    """Le UV scritte a mano: numeri, o una misura per punto."""
    k = np.zeros((len(forma[0]), 2)); k[:, 0] = u; k[:, 1] = v; return (*forma[:4], k)


def _tubo(punti, raggi, lati=4, m=0, n=1, luce=0.9, punta=False, spigolo=0.35):
    """Un filo, una costola, una radice: pochi lati, per quello che è troppo sottile da scolpire."""
    r = [raggi] * len(punti) if np.isscalar(raggi) else list(raggi)
    f = Tubo([tuple(q) for q in punti], r, n).pelle(lati, luce, punta); return _materia(f, m, None, spigolo)


def _appeso(forma, chiodo, fase):
    """Una cosa appesa: quanti metri sta sotto il suo chiodo, e da dove comincia il suo dondolio."""
    return _uv(forma, fase, np.maximum(chiodo[1] - forma[0][:, 1], 0.0))


def _lembo(punti, larghi, verso, n=8, lati=2, piega=0.3, m=0, fase=0.0, luce=1.0, avvita=0.0, da=0.0):
    """Una striscia di stoffa o di carta lungo una linea (un foglio solo, si vede dalle due parti). `verso`: da che parte sta la larghezza; `piega`: quanto è incavata; `avvita`: di quanti giri si torce."""
    pt, la = curva([tuple(V(*q)) for q in punti], list(larghi), max(1, int(np.ceil(n / (len(punti) - 1))))); pt, la = np.array(pt), np.array(la); k = len(pt); t = np.linspace(0, 1, k); tg = np.gradient(pt, axis=0); tg /= np.maximum(np.linalg.norm(tg, axis=1, keepdims=True), 1e-9)
    w = V(*verso)[None] - tg * (tg @ V(*verso))[:, None]; w /= np.maximum(np.linalg.norm(w, axis=1, keepdims=True), 1e-9); nn = np.cross(w, tg); an = T * avvita * t[:, None]; w, nn = w * np.cos(an) + nn * np.sin(an), nn * np.cos(an) - w * np.sin(an)
    x = np.linspace(-1, 1, lati + 1); P = pt[:, None] + w[:, None] * (x[None, :, None] * la[:, None, None]) + nn[:, None] * ((1 - x[None, :, None] ** 2) * piega * la[:, None, None]); C = _colori(P.shape[0] * P.shape[1], m).reshape(P.shape[:2] + (4,)); C[..., 0] = luce
    g = _griglia(P, _normali(P), C); uv = np.zeros((len(g[0]), 2)); uv[:, 0] = np.tile(fase + x * 0.05, k); uv[:, 1] = np.repeat(da + (1 - da) * t, lati + 1); return (*g[:4], uv)


def _anelli(punti, grossi=0.011, passo=0.075, m=0, largo=0.62, luce=1.0, segni=8):
    """Una catena lungo una linea: anelli veri, uno di piatto e uno di taglio."""
    t = Tubo([tuple(q) for q in punti], [grossi] * len(punti), 4); quanti = max(2, int(round(t.s[-1] / passo))); pezzi = []; a = np.linspace(0, T, segni + 1)
    for i in range(quanti):
        q, v, _ = t.punto((i + 0.5) / quanti); u = _verso(np.cross(v, V(0.28, 0.21, 0.93))); w = np.cross(v, u); u, w = (u, w) if i % 2 else (w, -u)
        L = passo * 0.5 + grossi; st = np.stack([q + v * (np.cos(b) * L) + u * (np.sign(np.sin(b)) * abs(np.sin(b)) ** 0.7 * L * largo) for b in a]); pezzi.append(_tubo(st, grossi, 4, m, 1, luce))
    return insieme5(*pezzi)


def _tavola(w, h, d, punta=0.0, m=0, inchiostro=None, seme=0, righe=3):
    """Una tavoletta di legno appesa per la cima (il chiodo è l'origine, lei sta sotto): il tetto a punta e i segni a pennello, che non sono lettere di nessuna lingua."""
    pr = np.array([(0, 0.0), (w, -punta), (w * 0.94, -h), (-w * 0.94, -h), (-w, -punta)]); pezzi = []
    for s in (1, -1):
        P = np.array([(x, y, s * d) for x, y in pr]); F = np.array([(0, 1, 2), (0, 2, 3), (0, 3, 4)]); c = _colori(5, m, 1.0, 0.25); pezzi.append((P, np.tile([0, 0, s], (5, 1)).astype(float), c, F if s < 0 else F[:, ::-1], np.zeros((5, 2))))
    for i in range(5):
        a, b = pr[i], pr[(i + 1) % 5]; n = _verso(V(-(b - a)[1], (b - a)[0], 0)) * (1 if i else 1); P = np.array([(a[0], a[1], d), (b[0], b[1], d), (b[0], b[1], -d), (a[0], a[1], -d)]); n = n if (P.mean(0) - V(0, -h / 2, 0)) @ n > 0 else -n
        pezzi.append((P, np.tile(n, (4, 1)), _colori(4, m, 0.9, 0.8), np.array([(0, 1, 2), (0, 2, 3)]), np.zeros((4, 2))))
    if inchiostro is not None:
        caso = np.random.default_rng(seme)
        for s in (1, -1):
            for k in range(righe):
                c = -punta - (h - punta) * (0.16 + 0.72 * (k + 0.5) / righe); q = (h - punta) * 0.72 / righe
                for a, b, g in (((-0.52 * caso.uniform(0.7, 1), c + q * 0.20), (0.52 * caso.uniform(0.7, 1), c + q * caso.uniform(0.10, 0.28)), 0.085), ((caso.uniform(-0.2, 0.2), c + q * 0.36), (caso.uniform(-0.3, 0.3), c - q * 0.36), 0.095), ((-0.4, c - q * 0.10), (0.45 * caso.choice([-1, 1]), c - q * 0.30), 0.075))[:3 if k % 2 == 0 else 2]:
                    a, b = V(a[0] * w, a[1]), V(b[0] * w, b[1]); ab = _verso(V(*(b - a), 0))[:2]; l = V(-ab[1], ab[0]) * g * w; P = np.array([(*(a + l), 0), (*(b + l * 0.55), 0), (*(b - l * 0.55), 0), (*(a - l), 0)]) + V(0, 0, s * (d + 0.0012))
                    pezzi.append((P, np.tile([0, 0, s], (4, 1)).astype(float), _colori(4, inchiostro), np.array([(0, 1, 2), (0, 2, 3)]), np.zeros((4, 2))))
    f = insieme5(*pezzi); g = np.einsum("ij,ij->i", np.cross(f[0][f[3][:, 1]] - f[0][f[3][:, 0]], f[0][f[3][:, 2]] - f[0][f[3][:, 0]]), f[1][f[3]].mean(1)) < 0; f[3][g] = f[3][g][:, [0, 2, 1]]; return f


def _pelle_rotta(qui, manca, nu, nv, orlo, arriccia=0.0, colore=None, m=0):
    """Una pelle chiusa attorno (carta su costole) con quello che ne manca. qui(a, v) → x, y, z (a da -pi a pi, 0 davanti; v dal basso in alto); manca(a, v, P) → metri dall'orlo più vicino, negativi dov'è strappata.
    L'orlo vero lo mangia lo shader: UV.y arriva a 1 dove la carta finisce, e comincia a salire `orlo` metri prima."""
    a, v = np.meshgrid(np.linspace(-np.pi, np.pi, nu + 1), np.linspace(0, 1, nv + 1)); P = np.stack(qui(a, v), 2); Q = _normali(P); Q[:, 0] = Q[:, -1] = (Q[:, 0] + Q[:, -1]) / 2; Q *= np.sign(np.einsum("ijk,ijk->ij", Q, P * V(1, 0, 1)).sum())          # un verso solo per tutta la pelle: punto per punto, un capo chino in avanti si rovescia
    d = manca(a, v, P); k = np.clip(1 - d / orlo, 0, 1); P = P + Q * (arriccia * k ** 3 * (0.3 + 1.1 * rumore(P.reshape(-1, 3), 7.0, 5).reshape(k.shape)))[..., None]; Q2 = _normali(P); Q2[:, 0] = Q2[:, -1] = (Q2[:, 0] + Q2[:, -1]) / 2; Q2[np.einsum("ijk,ijk->ij", Q2, Q) < 0] *= -1
    C = _colori(k.size, m).reshape(k.shape + (4,)); C[..., 2] = np.clip(1.15 * np.exp(-np.maximum(d, 0) / 0.055), 0, 1)
    if colore is not None:
        l, b = colore(a, v, P); C[..., 0] = l; C[..., 2] = np.maximum(C[..., 2], b)
    g = _griglia(P, Q2, C); F = g[3][(d.reshape(-1)[g[3]] > 0).any(1)]; usa = np.unique(F); nuovi = np.zeros(len(g[0]), int); nuovi[usa] = np.arange(len(usa)); uv = np.stack([(a / T).reshape(-1), k.reshape(-1)], 1)
    return g[0][usa], g[1][usa], g[2][usa], nuovi[F], uv[usa]


def _profilo(punti):
    """(raggio, altezza) dal basso in alto, addolcito: rende una funzione di v (0 … 1)."""
    q = np.array(curva([(a, b, 0.0) for a, b in punti], [0.0] * len(punti), 8)[0]); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); t /= t[-1]
    return lambda v: (np.interp(v, t, q[:, 0]), np.interp(v, t, q[:, 1]))


def _linea(punti, n=5):
    """La linea di una cosa fatta al tornio, (raggio, altezza) dal basso in alto, addolcita."""
    return np.array(curva([(a, b, 0.0) for a, b in punti], [0.0] * len(punti), n)[0])[:, :2]


def _girata(r, y, linea):
    """Quanto si è lontani da quella linea."""
    q = np.stack([r, y], 1); d = np.full(len(q), 9.0)
    for i in range(len(linea) - 1):
        d = np.minimum(d, _tratto(q, linea[i], linea[i + 1]))
    return d


def _rumore2(a, v, f, seme):
    """Un rumore sulla pelle (angolo, altezza), che si richiude dietro."""
    s = np.shape(a); p = np.stack([np.cos(a).ravel() * 0.4, np.ravel(v), np.sin(a).ravel() * 0.4], 1); return rumore(p, f, seme).reshape(s)


# ------------------------------------------------------------------ spirito_lanterna: la lanterna che qualcuno portava in mano. È rimasta accesa dopo di lui
# Il bastone spezzato c'è ancora, con la fascia della mano che lo stringeva; la carta è bruciata dal basso e dallo strappo si vedono le costole e il moccolo.
_SPIRITO = _profilo([(0.165, -0.350), (0.285, -0.300), (0.375, -0.190), (0.415, -0.040), (0.405, 0.095), (0.350, 0.215), (0.255, 0.305), (0.160, 0.350)])
CERCHI = 10


def _spirito_qui(a, v, fuori=0.0):
    """Un punto della lanterna di carta: la gabbia si è storta, un fianco è ammaccato e fra una costola e l'altra la carta si insacca."""
    r, y = _SPIRITO(v); r = r + fuori - 0.085 * np.exp(-((a + 2.05) / 0.50) ** 2 - ((y - 0.06) / 0.15) ** 2) + 0.012 * np.sin(3 * a + 7 * y); y = y + 0.022 * np.sin(a + 0.9 + 8 * y) * np.sin(np.pi * v) + 0.010 * np.sin(2 * a + 23 * y) * np.sin(np.pi * v)
    return r * np.sin(a) + 0.07 * y, y, r * np.cos(a) - 0.03 * y


def spirito_carta():
    """La carta: metà se n'è andata dal davanti verso destra (lo strappo fa da bocca), in alto a sinistra una bruciatura, sul dorso un taglio e due tarli."""
    def manca(a, v, P):
        s, y = a * 0.40, P[..., 1]; n = 0.13 * (_rumore2(a, v, 6.0, 11) - 0.5) + 0.09 * (_rumore2(a, v, 15.0, 12) - 0.5) + 0.05 * (_rumore2(a, v, 37.0, 14) - 0.5); d = np.full(s.shape, 9.0)
        for cs, cy, rs, ry, g in ((0.09, -0.035, 0.300, 0.078, 14), (0.33, -0.175, 0.200, 0.150, 0), (-0.205, 0.165, 0.052, 0.046, -24), (-0.46, -0.100, 0.022, 0.036, 0), (0.20, 0.235, 0.030, 0.018, 30), (-1.02, 0.02, 0.040, 0.210, 14), (0.99, 0.190, 0.055, 0.040, 0), (-0.80, -0.215, 0.090, 0.040, -8)):
            c, k = np.cos(np.radians(g)), np.sin(np.radians(g)); x, z = (s - cs) * c + (y - cy) * k, (y - cy) * c - (s - cs) * k; e = np.hypot(x / rs, z / ry); d = np.minimum(d, (e - 1) * min(rs, ry) * 1.1 + n * min(1.0, min(rs, ry) / 0.09) * np.clip(1.6 - 0.35 * e, 0.0, 1.0))
        return d
    def colore(a, v, P):
        costola = np.abs(np.cos(v * CERCHI * np.pi)) ** 5; luce = (1 - 0.50 * costola) * (1 - 0.45 * liscio(0.60, 1.0, v)) * (0.72 + 0.28 * liscio(0.0, 0.16, v)); return luce, 0.85 * liscio(0.62, 1.0, v + 0.35 * (_rumore2(a, v, 6.0, 13) - 0.5))
    def qui(a, v):
        return _spirito_qui(a, v, -0.020 * (1 - np.abs(np.cos(v * CERCHI * np.pi))) ** 0.8)
    c = _pelle_rotta(qui, manca, 60, 30, 0.26, 0.055, colore); pezzi = [c]
    # i brandelli che pendono dal labbro di sopra dello strappo
    for a, v, lungo, largo, fuori in ((-0.38, 0.545, 0.13, 0.026, 0.030), (0.02, 0.625, 0.20, 0.036, 0.045), (0.42, 0.700, 0.27, 0.044, 0.060), (0.80, 0.700, 0.17, 0.030, 0.035), (1.22, 0.600, 0.24, 0.044, 0.050)):
        x, y, z = (float(q) for q in _spirito_qui(a, v)); n = V(np.sin(a), 0, np.cos(a)); q = V(x, y, z); pezzi.append(_lembo([q + V(0, 0.03, 0) - n * 0.006, q - V(0, lungo * 0.35, 0) + n * fuori, q - V(0, lungo, 0) + n * fuori * 0.5], [largo * 1.25, largo, largo * 0.35], (np.cos(a), 0, -np.sin(a)), 5, 1, 0.0, 0, a, 0.8, 0.06, 0.15))
    f = insieme5(*pezzi); return f


def spirito_gabbia():
    """Le costole di bambù (tre si sono spezzate nello strappo e sporgono), i due cerchi di legno carbonizzato, il manico di ferro col bastone spezzato, il moccolo."""
    pezzi = []; rotte = {3: (0.10, 0.80, 0.14), 4: (-0.28, 0.30, 0.17), 5: (0.34, 0.72, 0.12)}
    for k in range(CERCHI + 1):
        v = k / CERCHI
        if k in rotte:
            da, a_, salta = rotte[k]; a = np.linspace(a_, da + T, 30); s = np.maximum(liscio(0.55, 0.0, a - a_), liscio(0.55, 0.0, da + T - a)) ** 1.6; x, y, z = _spirito_qui((a + np.pi) % T - np.pi, np.full(30, v), 0.004 + s * salta); pezzi.append(_tubo(np.stack([x, y - 0.05 * s * (1 if k != 6 else -1), z], 1), 0.0115, 4, 1, 1, 0.85, True))
        else:
            a = np.linspace(-np.pi, np.pi, 27); pezzi.append(_tubo(np.stack(_spirito_qui(a, np.full(27, v), 0.004), 1), 0.0115, 4, 1, 1, 0.85))
    for a in (0.18, 0.74, 1.28, 2.6, -1.1, -2.7):                                                                                # i fili che tenevano le costole alla distanza giusta
        v = np.linspace(0.02, 0.98, 9); pezzi.append(_tubo(np.stack(_spirito_qui(np.full(9, a), v, -0.010), 1), 0.0055, 3, 1, 1, 0.7))
    B = giro(2, -11) @ giro(0, 7); mn = curva([(0.010, 0.560, 0.004), (-0.030, 0.500, 0.030), (-0.070, 0.540, 0.036), (-0.010, 0.612, 0.010), (0.190, 0.690, -0.050), (0.470, 0.860, -0.120)], [0.011, 0.013, 0.015, 0.0175, 0.021, 0.024], 5)
    def f(p):
        x, y, z = p.T; r = np.hypot(x - 0.024, z + 0.010); a = np.arctan2(x - 0.024, z + 0.010); su = np.maximum(np.abs(r - 0.150) - 0.034, np.abs(y - 0.362) - 0.034); su = np.minimum(su, np.maximum(np.abs(r - 0.178) - 0.016, np.abs(y - 0.338) - 0.014)); su = np.maximum(su, -ellissoide(p, (-0.155, 0.405, 0.075), (0.070, 0.050, 0.060)))
        q = (p - V(-0.025, -0.372, 0.010)) @ B; rq = np.hypot(q[:, 0], q[:, 2]); giu = np.maximum(np.abs(rq - 0.145) - 0.036, np.abs(q[:, 1]) - 0.030); giu = np.minimum(giu, np.maximum(np.abs(rq - 0.170) - 0.016, np.abs(q[:, 1] - 0.026) - 0.013)); giu = np.minimum(giu, scatola(q, (0, -0.004, 0), (0.150, 0.014, 0.026), 0.004)); giu = np.maximum(giu, -ellissoide(q, (0.17, -0.02, 0.06), (0.05, 0.06, 0.05)))
        le = consuma(np.minimum(su, giu), p, 0.006, 11, 21, 0.004)
        moc = np.maximum(np.hypot(x + 0.018, z - 0.006) - 0.046 - 0.010 * np.cos(a * 3 + 2) * liscio(-0.33, -0.27, y), np.abs(y + 0.320) - 0.050 - 0.016 * np.cos(a * 2 + 1)); moc = np.minimum(moc, ellissoide(p, (-0.018, -0.362, 0.006), (0.086, 0.016, 0.086)))          # il moccolo, colato
        ma = catena(p, *mn); ta = (p - V(0.455, 0.850, -0.116)) @ _verso(V(0.28, 0.17, -0.07)) + 0.055 * (rumore(p * V(9, 9, 9), 5.0, 22) - 0.5) + 0.030 * np.cos(47 * (p @ _verso(V(-0.3, 0.6, 0.7)))); ma = np.maximum(ma, ta); t = p @ _verso(V(0.28, 0.17, -0.07)); ma = ma - 0.0045 * np.exp(-((t - 0.285) / 0.010) ** 2) - 0.0045 * np.exp(-((t - 0.420) / 0.010) ** 2)
        fe = catena(p, *curva([(-0.145, 0.360, 0.0), (-0.135, 0.470, 0.004), (-0.020, 0.552, 0.010), (0.110, 0.500, 0.004), (0.175, 0.360, -0.010)], [0.0100] * 5, 6)); fe = np.minimum(fe, np.minimum(ellissoide(p, (-0.145, 0.362, 0.0), (0.022, 0.026, 0.020)), ellissoide(p, (0.175, 0.362, -0.010), (0.022, 0.026, 0.020))))
        return _di((le, 0), (np.minimum(moc, ma), 1), (fe, 2))
    pezzi.append(_fai(f, (-0.26, -0.45, -0.24), (0.52, 0.92, 0.24), 0.0085, 2300, luce=(0.012, 0.04, 0.11), largo=0.02)); return insieme5(*pezzi)


def spirito_stracci():
    """Le strisce che le pendono sotto: carta e stoffa di chi le ha provato a rattoppare; e, sul bastone, la fascia della mano."""
    pezzi = []; caso = np.random.default_rng(31)
    for a, lungo, largo, m in ((0.35, 0.44, 0.045, 1), (1.45, 0.62, 0.062, 0), (2.50, 0.40, 0.052, 1), (-2.55, 0.70, 0.070, 0), (-1.35, 0.50, 0.050, 0), (-0.55, 0.30, 0.040, 1)):
        d = V(np.sin(a), 0, np.cos(a)); q = V(-0.025, -0.385, 0.010) + d * 0.150; pezzi.append(_lembo([q + V(0, 0.03, 0), q - V(0, lungo * 0.45, 0) + d * 0.035 * caso.uniform(0.2, 1), q - V(0, lungo, 0) + d * 0.02 + V(caso.normal() * 0.03, 0, caso.normal() * 0.03)], [largo * 0.8, largo, largo * 0.7], (np.cos(a), 0, -np.sin(a)), 7, 2, 0.35, m, caso.random(), 0.9, caso.uniform(-0.12, 0.12)))
    for lungo, fu in ((0.34, 0.03), (0.22, -0.04)):
        q = V(0.345, 0.775, -0.090); pezzi.append(_lembo([q, q + V(0.030, -lungo * 0.4, fu), q + V(0.055, -lungo, fu * 1.6)], [0.036, 0.040, 0.024], (0.55, 0.30, 0.75), 6, 2, 0.35, 0, caso.random(), 0.95, 0.1))
    v = _verso(V(0.28, 0.17, -0.07)); u = _verso(np.cross(v, V(0, 1, 0))); w = np.cross(v, u)                                       # la fascia avvolta
    for k in range(4):
        a = np.linspace(0, T, 9); c = V(0.300, 0.752, -0.080) + v * 0.027 * k; P = np.stack([np.stack([c + v * (s * 0.017 + 0.010 * np.sin(b + k)) + (u * np.cos(b) + w * np.sin(b)) * 0.0275 for b in a]) for s in (-1, 1)]); N = np.stack([np.stack([u * np.cos(b) + w * np.sin(b) for b in a])] * 2); g = _griglia(P, N, _colori(18, 0, 0.9).reshape(2, 9, 4)); pezzi.append(_uv(g, 0.0, 0.0))
    return insieme5(*pezzi)


def spirito_appesi():
    """Due cordini: uno con la tavoletta di chi la portava, l'altro col nodo e un sonaglio ammaccato."""
    pezzi = []
    for (x, z), lungo, fa, che in (((0.085, 0.120), 0.30, 0.1, "tavola"), ((-0.160, 0.040), 0.46, 0.55, "sonaglio"), ((0.02, -0.15), 0.25, 0.8, "")):
        c = V(x, -0.385, z); co = [_tubo([c, c - V(0.004, lungo * 0.5, 0.003), c - V(0, lungo, 0)], 0.0075, 3, 2, 2, 0.8)]; giu = c - V(0, lungo, 0)
        if che == "tavola":
            co.append(_posa(_tavola(0.052, 0.185, 0.010, 0.028, 1, 2, 5), giro(1, 24), tuple(giu)))
        elif che == "sonaglio":
            co.append(_materia(_posa(_tornio([(0.0, -0.066), (0.020, -0.064), (0.036, -0.048), (0.040, -0.030), (0.030, -0.008), (0.010, 0.002), (0.0, 0.004)], 9), giro(2, 9), tuple(giu)), 0))
        pezzi.append(_appeso(insieme5(*co), c, fa))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ lanterna_cripta: la lanterna di bronzo di un tempio sepolto. Ci hanno chiuso dentro qualcosa, e non dorme
# Sei lati, il tetto coi riccioli in su, le sbarre (due le ha forzate da dentro), i ceppi e le catene che si tira dietro. Nel fuoco c'è l'ombra di un teschio.
def _sesto(p, mezzo=0.0):
    """Le coordinate di uno dei sei spicchi: u di traverso, y, w in fuori. `mezzo` = 0 col mezzo sulla faccia, 1 sullo spigolo."""
    a = np.arctan2(p[:, 0], p[:, 2]); r = np.hypot(p[:, 0], p[:, 2]); k = np.pi / 3; b = np.mod(a + (k / 2 if mezzo == 0 else 0.0), k) - k / 2; return np.stack([r * np.sin(b), p[:, 1], r * np.cos(b)], 1), a


def cripta_bronzo():
    """La gabbia: base coi piedi a ricciolo, sei montanti, le sbarre, il tetto a coppi di bronzo, il bocciolo in cima con l'anello e due maglie di catena."""
    ric = curva([(0.0, 0.452, 0.060), (0.0, 0.345, 0.235), (0.0, 0.262, 0.400), (0.0, 0.232, 0.520), (0.0, 0.268, 0.615), (0.0, 0.345, 0.640), (0.0, 0.385, 0.590), (0.0, 0.362, 0.552)], [0.024, 0.024, 0.025, 0.027, 0.025, 0.021, 0.017, 0.013], 4); pie = curva([(0, -0.335, 0.300), (0, -0.385, 0.350), (0, -0.445, 0.352), (0, -0.472, 0.312), (0, -0.448, 0.285)], [0.026, 0.027, 0.024, 0.020, 0.013], 4)
    def f(p):
        q, a = _sesto(p); c, _ = _sesto(p, 1); u, y, w = q.T; au = np.abs(u); d = np.full(len(p), 9.0)
        # la base, a due gradini, e i piedi
        d = np.minimum(d, np.maximum(w - 0.298, np.abs(y + 0.352) - 0.026)); d = np.minimum(d, np.maximum(w - 0.322, np.abs(y + 0.336) - 0.010)); d = fondi(d, catena(c, *pie), 0.010)
        # i montanti, i telai, il fregio forato sotto il tetto
        d = np.minimum(d, np.maximum(np.hypot(c[:, 0], c[:, 2] - 0.300) - 0.0235, np.abs(y + 0.09) - 0.27))
        for yy, h in ((-0.305, 0.020), (0.050, 0.014), (0.160, 0.020)):
            d = np.minimum(d, np.maximum(np.abs(w - 0.262) - 0.018, np.abs(y - yy) - h))
        fr = np.maximum(np.abs(w - 0.262) - 0.009, np.abs(y - 0.105) - 0.045); fr = np.maximum(fr, -(np.hypot((np.mod(u + 0.036, 0.072) - 0.036) / 0.85, y - 0.105) - 0.026)); d = np.minimum(d, fr)
        # le sbarre: sul davanti le due di mezzo sono state forzate in fuori e spezzate
        davanti = np.abs(a) < np.pi / 6; sb = np.minimum(np.hypot(np.abs(au - 0.033), w - 0.262) + 9.0 * davanti, np.hypot(au - 0.099, w - 0.262)) - 0.0125; d = np.minimum(d, np.maximum(sb, np.abs(y + 0.125) - 0.18))
        for pt in ([(-0.033, -0.300, 0.262), (-0.040, -0.235, 0.275), (-0.070, -0.185, 0.330), (-0.088, -0.165, 0.392)], [(0.033, -0.300, 0.262), (0.036, -0.215, 0.268), (0.052, -0.145, 0.306), (0.064, -0.118, 0.352)], [(-0.033, 0.050, 0.262), (-0.036, 0.000, 0.272), (-0.050, -0.050, 0.322), (-0.060, -0.064, 0.386)], [(0.033, 0.050, 0.262), (0.030, 0.008, 0.266), (0.040, -0.030, 0.300), (0.062, -0.040, 0.338)]):
            d = np.minimum(d, catena(p, *curva(pt, [0.0125, 0.0125, 0.0120, 0.0075], 4)))
        # il tetto: cala dal mezzo, si alza agli spigoli, coi coppi; e sei costoloni che finiscono a ricciolo
        an = np.abs(u) / np.maximum(w, 1e-6) / np.tan(np.pi / 6); z = np.clip(w / 0.47, 0, 1.15); ys = 0.170 + 0.275 * np.maximum(1 - z, 0) ** 1.45 + 0.105 * liscio(0.45, 1.05, an) * z ** 3; co = 0.0085 * np.abs(np.cos(np.pi * u / 0.062)) * liscio(0.06, 0.16, w)
        te = np.maximum((np.abs(y - ys + 0.012) - 0.0145 - co) * 0.74, w - 0.470 - 0.045 * an ** 4); gr = np.maximum(np.abs(w - 0.462 - 0.045 * an ** 4) - 0.014, np.abs(y - ys + 0.022) - 0.020); d = np.minimum(d, np.minimum(te, gr * 0.9)); d = fondi(d, catena(c, *ric), 0.008)
        # un ricciolo se n'è andato con un pezzo di gronda; un altro lato è ammaccato
        k = np.radians(150); d = np.maximum(d, -(ellissoide(p, (0.585 * np.sin(k), 0.270, 0.585 * np.cos(k)), (0.150, 0.170, 0.150)) + 0.045 * (rumore(p, 14, 41) - 0.5)))
        # il bocciolo, l'anello, due maglie di catena
        r = np.hypot(p[:, 0], p[:, 2]); ci = np.maximum(np.abs(y - 0.452) - 0.018, r - 0.085 + 0.006 * np.cos(6 * a)); ci = np.minimum(ci, ellissoide(p, (0, 0.512, 0), (0.060, 0.050, 0.060))); ci = fondi(ci, capsula(p, V(0, 0.540, 0), V(0, 0.590, 0), 0.026, 0.008), 0.018); ci = np.minimum(ci, anello(p, (0, 0.632, 0), 2, 0.040, 0.0125)); d = np.minimum(d, ci)
        d = consuma(d, p, 0.0050, 12, 42, 0.003); ma = np.minimum(anello(p * V(1, 0.72, 1), (0.000, 0.706 * 0.72, 0.004), 0, 0.034, 0.0120) * 0.9, anello((p - V(0.016, 0.782, 0.002)) @ giro(2, -22) * V(1, 0.72, 1), (0, 0, 0), 2, 0.034, 0.0120) * 0.9)
        return _di((d, 0), (ma, 1))
    return _fai(f, (-0.72, -0.50, -0.72), (0.72, 0.86, 0.72), 0.0092, 8600, luce=(0.015, 0.05, 0.13), largo=0.03)


def cripta_teschio():
    """Quello che c'è nel fuoco: un teschio piccolo, inclinato, scuro. Gli manca un pezzo di cranio."""
    G = giro(0, 12) @ giro(2, 9)
    def f(p):
        q = (p - V(0.004, -0.085, 0.010)) @ G; s, _ = _teschio(q / 1.36).fine(); s = s * 1.36; s = np.maximum(s, -(ellissoide(q, (0.060, 0.098, -0.010), (0.050, 0.045, 0.060)) + 0.02 * (rumore(q, 30, 43) - 0.5))); return _di((s, 2))
    return _fai(f, (-0.17, -0.32, -0.19), (0.17, 0.10, 0.19), 0.0075, 1000, luce=(0.01, 0.03, 0.07), largo=0.02)


def cripta_catene():
    """Le catene spezzate che si trascina: pendono dai piedi fino a terra, una finisce in un ceppo ancora chiuso, una in un ceppo aperto."""
    pezzi = []; caso = np.random.default_rng(44)
    for g, lungo, fa, che in ((30, 0.86, 0.05, "aperto"), (-90, 0.98, 0.42, "chiuso"), (150, 0.66, 0.77, ""), (-30, 0.34, 0.25, "")):
        a = np.radians(g); c = V(0.322 * np.sin(a), -0.420, 0.322 * np.cos(a)); giu = c - V(0.0, lungo, 0.0); co = [_anelli([c + V(0, 0.03, 0), c - V(caso.normal() * 0.012, lungo * 0.5, caso.normal() * 0.012), giu], 0.0125, 0.083, 1, 0.60, 0.9, 7)]
        if che:
            apre = 0.55 if che == "aperto" else 0.06; b = np.linspace(apre, T - apre, 13); G = giro(1, 40); cc = giu - V(0, 0.085, 0)
            for h in (-0.020, 0.020):
                co.append(_tubo(np.stack([cc + G @ V(0.078 * np.sin(x), 0.078 * np.cos(x), h) for x in b]), 0.0190, 4, 1, 1, 0.9))
        pezzi.append(_appeso(insieme5(*co), c, fa))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ lanterna_instabile: un'olla di coccio piena di brace viva. È già scoppiata: la tengono insieme le catene, i punti di ferro e le preghiere
_OLLA = _linea([(0.0, -0.405), (0.165, -0.400), (0.300, -0.330), (0.390, -0.190), (0.412, -0.040), (0.372, 0.110), (0.280, 0.215), (0.212, 0.268), (0.205, 0.305), (0.238, 0.340)])
_CUORE_OLLA = V(0, -0.060, 0)


def _olla_linea(p):
    return _girata(np.hypot(p[:, 0], p[:, 2]), p[:, 1], _OLLA)


def _semi_cocci(seme=61, lontani=0.262):
    caso = np.random.default_rng(seme); scelti = []
    for c in caso.normal(size=(900, 3)):
        c = _CUORE_OLLA + _verso(c) * V(0.405, 0.350, 0.405)
        if all(np.linalg.norm(c - x) > lontani for x in scelti):
            scelti.append(c)
    s = np.array(scelti); v = s - _CUORE_OLLA; v /= np.linalg.norm(v, axis=1, keepdims=True); return s, v, caso.uniform(0.0, 1.0, len(s)) ** 2 * 0.030


_SEMI, _VERSI, _SPINTI = _semi_cocci()


def _coccio(p):
    """Di che coccio è un punto, e quanto è lontano dalla crepa più vicina."""
    w = p + 0.055 * (np.stack([rumore(p, 7, 62), rumore(p, 7, 63), rumore(p, 7, 64)], 1) - 0.5) + 0.018 * (np.stack([rumore(p, 22, 65), rumore(p, 22, 66), rumore(p, 22, 67)], 1) - 0.5)
    d = np.linalg.norm(w[:, None] - _SEMI[None], axis=2); o = np.argpartition(d, 2, axis=1)[:, :2]; i = np.arange(len(p)); a, b = o[:, 0], o[:, 1]; g = d[i, a] > d[i, b]; a, b = np.where(g, b, a), np.where(g, a, b)
    return a, (d[i, b] ** 2 - d[i, a] ** 2) / (2 * np.linalg.norm(_SEMI[a] - _SEMI[b], axis=1))


def _su_olla(versi, fuori):
    """Dove passa una cosa stesa sull'olla: il punto più in fuori di ogni verso, staccato di `fuori`."""
    t = np.linspace(0.15, 0.80, 400); esce = []
    for v in versi:
        d = _olla_linea(_CUORE_OLLA + _verso(v) * t[:, None]); esce.append(_CUORE_OLLA + _verso(v) * t[np.where(d < fuori)[0].max()])
    return np.array(esce)


def _pezzi_staccati(forma):
    """A quale pezzo appartiene ogni punto, seguendo le facce."""
    k = np.arange(len(forma[0])); F = forma[3]
    while True:
        m = k[F].min(1); n = k.copy(); np.minimum.at(n, F.ravel(), np.repeat(m, 3)); n = n[n]
        if (n == k).all():
            return np.unique(k, return_inverse=True)[1]
        k = n


def olla_cocci():
    """I cocci, ognuno spinto in fuori dalla brace, e la brace; sulle crepe i punti di ferro di chi l'aveva già riparata. Ogni coccio è un corpo suo, staccato da tutto, perché quando scoppia volano via.
    UV: da che parte vola ogni coccio (giro, alzo); -1 la brace e i ferri, che stanno fermi."""
    davanti = _CUORE_OLLA + _verso(V(-0.30, 0.16, 1.0)) * 0.40; via = int(np.argmin(np.linalg.norm(_SEMI - davanti, axis=1))); spinti = _SPINTI + 0.030 * np.exp(-(np.linalg.norm(_SEMI - davanti, axis=1) / 0.30) ** 2); caso = np.random.default_rng(68); punti = []
    for v in ((0.55, 0.30, 0.8), (0.75, -0.25, 0.55), (-0.75, 0.05, 0.55), (0.10, -0.45, 0.85), (-0.35, 0.5, -0.8), (0.8, 0.1, -0.5), (-0.6, -0.2, -0.75), (0.2, 0.25, -0.95)):          # ogni grappa sta a cavallo della crepa più vicina
        t = _su_olla([_verso(V(*v)) + caso.normal(size=3) * 0.22 for _ in range(160)], 0.020); i, b = _coccio(t); k = int(np.argmin(b)); q = t[k]; vicino = np.argsort(np.linalg.norm(_SEMI - q, axis=1))[:2]; l = _SEMI[vicino[0]] - _SEMI[vicino[1]]; n = _verso((q - _CUORE_OLLA) * V(1, 0.9, 1)); l = _verso(l - n * (l @ n)); punti.append((q, l, n))
    def cocci(p):
        i, bo = _coccio(p); q = p - _VERSI[i] * spinti[i][:, None]; r = np.hypot(q[:, 0], q[:, 2]); g = np.minimum(_olla_linea(q) - 0.0165, np.hypot(r - 0.236, q[:, 1] - 0.334) - 0.025); g = g - 0.0035 * np.cos(q[:, 1] * 95) * liscio(0.24, 0.10, q[:, 1])
        crepa = 0.0110 + 0.018 * np.clip(rumore(p, 4.5, 69) - 0.3, 0, 1) + 0.008 * np.exp(-(np.linalg.norm(p - davanti, axis=1) / 0.28) ** 2); return np.where(i == via, crepa + bo, consuma(np.maximum(g, crepa - bo), p, 0.0040, 13, 70, 0.003))          # `via`: il coccio che manca
    def brace(p):
        br = ellissoide(p, (0, -0.066, 0), (0.338, 0.322, 0.338)) + 0.060 * (rumore(p, 9, 71) - 0.5) + 0.030 * (rumore(p, 24, 72) - 0.5); fe = np.full(len(p), 9.0)
        for c, l, n in punti:
            a, b = c - l * 0.052, c + l * 0.052; fe = np.minimum(fe, catena(p, [a - n * 0.03, a + n * 0.010, b + n * 0.010, b - n * 0.03], [0.0095] * 4))
        return fe, br * 0.8
    co = _fai(lambda p: _di((cocci(p), 0)), (-0.52, -0.52, -0.52), (0.52, 0.44, 0.52), 0.0088, 3300, luce=(0.010, 0.03, 0.08), largo=0.12, intera=60); be = _fai(lambda p: _di((brace(p)[0], 1), (brace(p)[1], 2)), (-0.52, -0.52, -0.52), (0.52, 0.44, 0.52), 0.0100, 1180, luce=(0.010, 0.03, 0.08), largo=0.08, intera=30)
    for q in (co, be):                                                                                                              # la luce nelle pieghe si guarda con tutto al suo posto
        q[2][:, 0] = sum(w * np.clip(np.minimum(cocci(q[0] + q[1] * h), np.minimum(*brace(q[0] + q[1] * h))) / h, 0, 1) for h, w in zip((0.010, 0.03, 0.08), (0.36, 0.34, 0.30)))
    di = _pezzi_staccati(co); i = _coccio(co[0])[0]; suo = np.array([np.bincount(i[di == k]).argmax() for k in range(di.max() + 1)])[di]; v = _VERSI[suo]
    return insieme5(_uv(co, np.arctan2(v[:, 0], v[:, 2]) / T, v[:, 1]), _uv(be, -1.0, 0.0))


def olla_catene():
    """Due giri di catena che si incrociano davanti, e il lucchetto che li chiude."""
    pezzi = []
    for n in ((0.62, 0.74, 0.16), (-0.66, 0.70, 0.18)):
        n = _verso(V(*n)); u = _verso(np.cross(n, V(0, 0, 1))); w = np.cross(n, u); b = np.linspace(0, T, 41); pt = _su_olla([u * np.cos(x) + w * np.sin(x) for x in b], 0.052); pezzi.append(_anelli(pt, 0.0130, 0.094, 0, 0.60, 0.95, 7))
    c = _su_olla([(0.01, 0.13, 1.0)], 0.062)[0]
    def f(p):
        q = (p - c) @ giro(0, -14) @ giro(2, 9); x, y, z = q.T; s = scatola(q, (0, -0.045, 0.012), (0.058, 0.052, 0.024), 0.012); s = np.minimum(s, np.maximum(np.abs(np.abs(y + 0.045) - 0.036) - 0.008, scatola(q, (0, -0.045, 0.012), (0.061, 0.055, 0.027), 0.012))); s = np.maximum(s, -np.minimum(np.maximum(np.hypot(x, y + 0.036) - 0.013, 0.024 - z), np.maximum(np.maximum(np.abs(x) - 0.006, np.abs(y + 0.055) - 0.020), 0.024 - z)))
        return _di((np.minimum(s, catena(q, *curva([(-0.036, 0.000, 0.010), (-0.036, 0.040, 0.010), (0.0, 0.068, 0.010), (0.036, 0.040, 0.010), (0.036, 0.000, 0.010)], [0.0125] * 5, 4))), 0))
    pezzi.append(_fai(f, tuple(c - 0.14), tuple(c + 0.14), 0.0060, 420, luce=(0.006, 0.02, 0.05))); return insieme5(*pezzi)


def olla_carte():
    """Le strisce votive incollate sopra, una sull'altra: la brace se le sta mangiando dal basso. I segni non sono di nessuna lingua."""
    pezzi = []; caso = np.random.default_rng(73); su = np.argsort(_OLLA[5:36, 1])
    def r(y):
        return np.interp(y, _OLLA[5:36, 1][su], _OLLA[5:36, 0][su])
    for a, da, a_, largo, sto in ((0.52, 0.300, -0.12, 0.056, 0.10), (-0.86, 0.285, -0.06, 0.050, -0.14), (1.55, 0.290, -0.20, 0.056, -0.06), (2.65, 0.300, -0.10, 0.058, 0.12), (-2.50, 0.285, -0.22, 0.052, 0.05), (-1.62, 0.235, -0.02, 0.046, 0.20), (0.02, 0.290, 0.085, 0.050, -0.10)):
        t = np.linspace(0, 1, 7); y = da + (a_ - da) * t; an = a + sto * t; rr = r(y) + 0.052 + 0.045 * t ** 4; P = np.stack([rr * np.sin(an), y, rr * np.cos(an)], 1); w = V(np.cos(a), 0, -np.sin(a)); pezzi.append(_lembo(P, [largo] * 7, w, 6, 2, 0.10, 0, caso.random(), 0.95))
        for k, (x0, t0, x1, t1) in enumerate(((-0.6, 0.16, 0.6, 0.13), (0.0, 0.10, 0.05, 0.34), (-0.5, 0.25, 0.55, 0.28), (-0.62, 0.45, 0.55, 0.41), (0.1, 0.38, -0.1, 0.62), (0.1, 0.52, 0.6, 0.62))):
            q = lambda x, tt: np.array([np.interp(tt, t, P[:, j]) for j in range(3)]) + w * (x + caso.uniform(-0.06, 0.06)) * largo + _verso(V(np.sin(a), 0.15, np.cos(a))) * 0.0065
            A, B = q(x0, t0), q(x1, t1); l = _verso(np.cross(B - A, V(np.sin(a), 0, np.cos(a)))) * 0.0062; n = np.tile(V(np.sin(a), 0, np.cos(a)), (4, 1)); Q = np.array([A + l, B + l * 0.6, B - l * 0.6, A - l]); F = np.array([(0, 1, 2), (0, 2, 3)]); F = F if np.cross(Q[1] - Q[0], Q[2] - Q[0]) @ n[0] > 0 else F[:, ::-1]; pezzi.append((Q, n, _colori(4, 1), F, np.zeros((4, 2))))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ eco_spirito: quello che resta di chi è caduto. Una maschera di legno spaccata, un lembo di sudario, un fuoco fatuo che li tiene su
def eco_maschera():
    """La maschera: laccata di bianco tanto tempo fa, gli occhi due fessure ad arco, la bocca che si lamenta; un quarto di fronte se n'è andato. Dietro è vuota, e di spalle si vede il legno nudo."""
    G = giro(0, 8) @ giro(2, 7); K = 1.34
    def f(p):
        q = (p - V(0.005, 0.030, 0.060)) @ G / K; x, y, z = q.T; w = q * np.stack([1 + 0.34 * liscio(0.02, -0.22, y), np.ones(len(p)), np.ones(len(p))], 1); m = specchia(w); mx = m[:, 0]
        d = ellissoide(w, (0, 0, -0.030), (0.176, 0.238, 0.145)); d = fondi(d, ellissoide(w, (0, 0.110, 0.035), (0.120, 0.085, 0.080)), 0.050); d = fondi(d, catena(m, *curva([(0.014, 0.070, 0.110), (0.055, 0.094, 0.108), (0.108, 0.070, 0.078), (0.140, 0.015, 0.040)], [0.013, 0.019, 0.016, 0.010], 4)), 0.022)
        d = fondi(d, capsula(w, V(0, 0.060, 0.112), V(0, -0.045, 0.142), 0.012, 0.020), 0.018); d = fondi(d, ellissoide(m, (0.082, -0.048, 0.072), (0.046, 0.036, 0.040)), 0.030); d = fondi(d, ellissoide(w, (0, -0.200, 0.066), (0.050, 0.030, 0.034)), 0.026)
        bo = (np.hypot((w[:, 0] - 0.004) / 0.040, (w[:, 1] + 0.118 + 2.5 * w[:, 0] ** 2) / 0.030) - 1) * 0.030; bo = np.maximum(bo, 0.02 - z); d = fondi(d, np.maximum(np.abs(d) - 0.007, np.abs(bo - 0.008) - 0.009), 0.008)
        oc = np.maximum(np.abs(w[:, 1] - 0.030 + 8.0 * (mx - 0.062) ** 2) - 0.0150 * np.clip(1 - ((mx - 0.074) / 0.050) ** 2, 0, 1), np.maximum(np.abs(mx - 0.074) - 0.050, 0.0 - z)) * 0.8
        gu = np.maximum(d, -(d + 0.018)); gu = np.maximum(gu, -oc); gu = np.maximum(gu, -bo); gu = np.maximum(gu, -0.012 - z)
        ta = q @ _verso(V(0.74, 0.67, 0.0)) - 0.118 + 0.060 * (rumore(q * V(1, 0.35, 1), 24, 81) - 0.5) + 0.030 * (rumore(q, 40, 82) - 0.5); gu = np.maximum(gu, ta); gu = np.maximum(gu, -(q @ _verso(V(0.90, 0.42, 0.0)) + 0.172 + 0.05 * (rumore(q, 26, 83) - 0.5)))
        cr = np.maximum(np.abs(x + 0.062 + 0.030 * (rumore(q, 9, 84) - 0.5) + 0.12 * (y - 0.1)) - 0.0042, 0.055 - y); cr = np.minimum(cr, np.maximum(np.abs(x - 0.012 - 0.35 * (y + 0.16) + 0.02 * (rumore(q, 14, 85) - 0.5)) - 0.0036, y + 0.150)); gu = np.maximum(gu, -cr); gu = consuma(gu, q, 0.0022, 20, 86)
        return _di((gu * K, 0), (np.maximum(gu * K - 0.0010, np.minimum(d * K + 0.016, -(ta * K + 0.012))), 1))
    return _fai(f, (-0.30, -0.36, -0.09), (0.32, 0.44, 0.34), 0.0078, 2600, luce=(0.010, 0.032, 0.09), largo=0.02)


def eco_sudario():
    """Il lembo di sudario, impigliato nella spaccatura della fronte: le copre la nuca da una parte sola e strascica dietro, sempre più stretto."""
    u, v = np.meshgrid(np.linspace(0, 1, 19), np.linspace(0, 1, 21)); a = np.pi + 1.75 - u * (2.75 - 1.15 * v); r = np.interp(v, [0, 0.06, 0.16, 0.32, 0.60, 1.0], [0.030, 0.150, 0.236, 0.250, 0.190, 0.070]) * (1 + (0.05 + 0.24 * v) * np.sin(a * 5.5 + 2.0 * v) + 0.04 * np.sin(a * 12 + 3)); y = np.interp(v, [0, 0.06, 0.16, 0.32, 0.60, 1.0], [0.385, 0.372, 0.285, 0.080, -0.350, -1.020]) + 0.03 * np.sin(a * 3)
    P = np.stack([r * np.sin(a) + 0.09 * v ** 2 * np.sin(3.5 * v), y, r * np.cos(a) * 1.05 - 0.02 - 0.34 * v ** 2.2], 2); Q = _normali(P); Q[0] = V(0, 1, 0); Q[np.einsum("ijk,ijk->ij", Q, P * V(1, 0, 1) + V(0, 0.02, 0)) < 0] *= -1; C = _colori(u.size).reshape(u.shape + (4,)); C[..., 0] = 0.55 + 0.45 * np.clip(0.5 + 0.5 * np.sin(a * 5.5 + 2.0 * v), 0, 1); C[..., 2] = 0
    g = _griglia(P, Q, C); return _uv(g, u.reshape(-1), np.maximum(v, liscio(0.74, 1.0, np.abs(u * 2 - 1)) * (0.55 + 0.45 * v)).reshape(-1) * 0.999)


def eco_appesi():
    """I lacci della maschera, e a uno il rosario di chi l'ha pianto: otto grani e la nappa."""
    c = V(-0.225, 0.040, 0.060); co = [_tubo([c, c + V(-0.014, -0.10, 0.004), c + V(-0.010, -0.44, 0.0)], 0.0070, 3, 1, 3, 0.8)]
    for k, r in enumerate((0.019, 0.021, 0.021, 0.027, 0.021, 0.021, 0.019)):
        co.append(_materia(_posa(_tornio([(0.0, -r), (r * 0.86, -r * 0.5), (r * 0.86, r * 0.5), (0.0, r)], 7), np.eye(3), tuple(c + V(-0.013, -0.155 - 0.044 * k, 0.003))), 0))
    co.append(_materia(_posa(_tornio([(0.0, -0.110), (0.022, -0.100), (0.014, -0.030), (0.018, -0.012), (0.0, 0.0)], 7), np.eye(3), tuple(c + V(-0.010, -0.44, 0.0))), 2)); d = V(0.205, -0.030, 0.065); al = [_tubo([d, d + V(0.016, -0.08, 0.0), d + V(0.010, -0.26, 0.004)], 0.0070, 3, 1, 3, 0.8)]
    return insieme5(_appeso(insieme5(*co), c, 0.2), _appeso(insieme5(*al), d, 0.7))


# ------------------------------------------------------------------ spirito_fornace: il crogiolo che nessuno ha più tolto dal fuoco. Il metallo è traboccato, si è rappreso sui fianchi, e sotto arde ancora
_CROGIOLO = _linea([(0.0, -0.470), (0.190, -0.465), (0.300, -0.405), (0.352, -0.240), (0.374, -0.040), (0.394, 0.130), (0.420, 0.235)])
_BECCO = np.radians(64)                                                                                                            # da che parte versa


def _crogiolo(p, a):
    """Il raggio come se il becco non ci fosse."""
    b = np.angle(np.exp(1j * (a - _BECCO))); return np.hypot(p[:, 0], p[:, 2]) - 0.170 * np.exp(-(b / 0.25) ** 2) * liscio(0.00, 0.25, p[:, 1])


def fornace_corpo():
    """Il crogiolo di ferro: due cerchi ribaditi, la bocca a grata col telaio (una sbarra si è piegata dal caldo), il becco, i perni e il giogo con l'occhio, tre piedi; e il metallo rappreso che gli è colato addosso."""
    gio = curva([(-0.462, 0.010, 0), (-0.474, 0.190, 0), (-0.418, 0.440, 0), (-0.215, 0.640, 0), (0.0, 0.700, 0), (0.215, 0.640, 0), (0.418, 0.440, 0), (0.474, 0.190, 0), (0.462, 0.010, 0)], [0.030] * 9, 3); su = curva([(0.0, 0.775, 0.0), (0.050, 0.800, 0.030), (0.062, 0.862, 0.030), (0.0, 0.905, 0.012), (-0.058, 0.868, -0.004), (-0.062, 0.815, -0.004)], [0.020, 0.021, 0.021, 0.021, 0.019, 0.012], 4)
    su_l = _CROGIOLO[6:]; ang = lambda x: np.abs(np.angle(np.exp(1j * x)))
    croste = ((12, 116, 0.150), (142, 190, 0.165), (-150, -104, 0.185)); dita = ((38, -0.06, 0.034), (54, -0.46, 0.042), (66, -0.30, 0.048), (79, -0.47, 0.044), (94, -0.02, 0.032), (108, -0.24, 0.038), (146, -0.46, 0.038), (160, -0.10, 0.032), (178, -0.33, 0.042), (-140, -0.16, 0.034), (-125, -0.47, 0.046), (-111, -0.03, 0.030)); gocce = ((54, 0.30, -0.66), (79, 0.31, -0.84), (146, 0.30, -0.63), (-125, 0.30, -0.76), (-20, 0.16, -0.60))
    def f(p):
        x, y, z = p.T; a = np.arctan2(x, z); r = _crogiolo(p, a); li = _girata(r, y, _CROGIOLO); ve = li - 0.021; ve = np.minimum(ve, np.hypot(r - 0.421, y - 0.236) - 0.033)
        for yb, n in ((0.095, 15), (-0.285, 13)):
            ve = np.minimum(ve, np.maximum(np.abs(y - yb) - 0.026, np.abs(li) - 0.034)); h = T / n; am = np.mod(a, h) - h / 2; rb = np.interp(yb, su_l[:, 1], su_l[:, 0]); ve = np.minimum(ve, np.sqrt((r - rb - 0.034) ** 2 + (am * rb) ** 2 + (y - yb) ** 2) - 0.0175)
        bo = np.maximum(np.maximum(np.abs(x) - 0.190, -0.235 - y), np.hypot(x, np.maximum(y + 0.130, 0)) - 0.190); dav = np.where(z > 0, 0.0, 9.0); ve = np.maximum(ve, -np.maximum(bo, -z)); ve = np.minimum(ve, np.maximum(np.abs(bo) - 0.022, np.abs(li) - 0.040) + dav)
        xs = x + 0.055 * np.exp(-((x - 0.045) / 0.055) ** 2) * liscio(0.05, -0.13, y) * liscio(-0.235, -0.13, y); sb = np.hypot(np.mod(xs + 0.0375, 0.075) - 0.0375, li) - 0.0145; sb = np.minimum(sb, np.hypot(y + 0.100, li) - 0.0125); ve = np.minimum(ve, np.maximum(sb, bo) + dav)
        ax = np.abs(x); pe = np.maximum(np.hypot(y - 0.030, z) - 0.036, np.abs(ax - 0.425) - 0.075); pe = np.minimum(pe, np.maximum(np.hypot(y - 0.030, z) - 0.060, np.abs(ax - 0.505) - 0.014)); gi = catena(p * V(1, 1, 0.72), [(q[0], q[1], q[2] * 0.72) for q in gio[0]], gio[1]); gi = np.minimum(gi, anello(p, (0, 0.752, 0), 2, 0.046, 0.0185)); gi = np.minimum(gi, catena(p, *su))
        an = np.mod(a + np.pi / 3 + np.pi / 3, T / 3) - np.pi / 3; rq = np.hypot(x, z); q = np.stack([rq * np.sin(an), y, rq * np.cos(an)], 1); pi = catena(q, *curva([(0, -0.420, 0.225), (0, -0.500, 0.300), (0, -0.585, 0.318), (0, -0.640, 0.300), (0, -0.650, 0.352)], [0.038, 0.034, 0.028, 0.026, 0.016], 3))
        fe = consuma(np.minimum(np.minimum(ve, pi), np.minimum(pe, gi)), p, 0.0065, 11, 92, 0.004)
        co = np.full(len(p), 9.0); lc = 1.5 * (li - 0.018 - 0.016 * liscio(0.16, 0.22, y))
        for da, a_, giu in croste:
            s = np.maximum(ang(a - np.radians((da + a_) / 2)) - np.radians((a_ - da) / 2) - 0.30 * (rumore(p, 8, 98) - 0.5), 0) * 0.42; co = np.minimum(co, np.sqrt(np.maximum(s, 0) ** 2 + np.maximum(giu + 0.13 * (rumore(p, 10, 96) - 0.5) - y, 0) ** 2 + lc ** 2) - 0.014 - 0.024 * rumore(p * V(1, 0.4, 1), 12, 97))
        for k, (g, fino, largo) in enumerate(dita):
            s = ang(a - np.radians(g) - 0.07 * np.sin(y * 13 + 2.1 * k)) * np.maximum(r, 0.05); co = fondi(co, np.sqrt(s ** 2 + np.maximum(fino - y, 0) ** 2 + lc ** 2) - largo * (0.56 + 0.44 * np.exp(-((y - fino) / 0.05) ** 2) + 0.25 * liscio(0.08, 0.22, y)), 0.022)
        co = np.maximum(co, y - 0.30)
        for g, rr, fino in gocce:
            v = V(np.sin(np.radians(g)), 0, np.cos(np.radians(g))); q = v * rr + V(0, -0.425, 0); co = fondi(co, catena(p, [tuple(q), tuple(q * V(0.98, 1, 0.98) + V(0, (fino + 0.425) * 0.45, 0)), tuple(v * rr * 0.97 + V(0, fino + 0.03, 0)), tuple(v * rr * 0.97 + V(0, fino, 0))], [0.040, 0.023, 0.0115, 0.0165]), 0.020)
        co = co + 0.016 * (rumore(p * V(1, 0.5, 1), 15, 93) - 0.5); co = np.where(dav < 1.0, np.maximum(co, 0.030 - bo), co)
        me = np.maximum(r - 0.405, np.abs(y - 0.130 - 0.030 * rumore(p, 9, 94)) - 0.030); me = np.minimum(me, ellissoide(p, (0, -0.330, 0), (0.300, 0.105, 0.300)) + 0.060 * (rumore(p, 16, 95) - 0.5))
        sb, cb = np.sin(_BECCO), np.cos(_BECCO); me = np.minimum(me, catena(p, *curva([(0.30 * sb, 0.160, 0.30 * cb), (0.50 * sb, 0.222, 0.50 * cb), (0.605 * sb, 0.225, 0.605 * cb), (0.640 * sb, 0.120, 0.640 * cb), (0.640 * sb, -0.060, 0.640 * cb)], [0.060, 0.042, 0.034, 0.024, 0.012], 4)))
        return _di((fe, 0), (co, 1), (me, 2))
    return _fai(f, (-0.72, -0.94, -0.72), (0.74, 0.96, 0.72), 0.0098, 11000, luce=(0.014, 0.045, 0.12), largo=0.04)


def fornace_appesi():
    """Le tenaglie di chi ci lavorava, ancora infilate nel perno."""
    c = V(-0.505, 0.050, 0.030); pezzi = []
    for s in (1, -1):
        pezzi.append(_tubo([c + V(-0.010 + 0.006 * s, 0.020, 0.030 * s), c + V(-0.028, -0.10, 0.026 * s), c + V(-0.030 + 0.006 * s, -0.330, 0.010 * s), c + V(-0.030 + 0.006 * s, -0.420, -0.012 * s), c + V(-0.030, -0.500, -0.052 * s), c + V(-0.030, -0.590, -0.040 * s), c + V(-0.030, -0.640, 0.0)], [0.013, 0.014, 0.014, 0.022, 0.018, 0.016, 0.010], 5, 0, 2, 0.9))
    pezzi.append(_posa(_tornio([(0.0, -0.030), (0.026, -0.026), (0.026, 0.026), (0.0, 0.030)], 8), giro(2, 90), tuple(c + V(-0.030, -0.415, 0.0)))); return _appeso(insieme5(*pezzi), c, 0.3)


# ------------------------------------------------------------------ spirito_canna: la nassa di un pescatore di palude. Ha preso un fuoco fatuo invece delle anguille, e si è messa a camminare
def _nassa(y):
    """Quanto è larga a ogni altezza: stretta in basso, panciuta, di nuovo stretta al collo, e poi le canne si aprono."""
    return np.interp(y, [-0.90, -0.76, -0.64, -0.44, -0.18, 0.06, 0.26, 0.40, 0.52, 0.63, 0.90], [0.130, 0.060, 0.082, 0.195, 0.268, 0.276, 0.220, 0.135, 0.084, 0.118, 0.270])


def canna_nassa():
    """Dodici canne spaccate coi loro nodi (due si sono rotte sul davanti e si vede dentro), i vimini intrecciati e cinque giri di corda."""
    caso = np.random.default_rng(101); pezzi = []; N = 12
    def canna(a, y0, y1, r, storto=0.0, fuori=(0.0, 0.0)):
        nodi = np.arange(y0 + caso.uniform(0.05, 0.16), y1 - 0.03, 0.215); yy = np.sort(np.concatenate([[y0, y1], nodi - 0.013, nodi, nodi + 0.013, (nodi + 0.105)[nodi + 0.105 < y1 - 0.02]])); j = caso.normal(size=3); t = (yy - y0) / (y1 - y0)
        rr = _nassa(yy) + 0.007 * np.sin(7 * yy + 9 * j[0]) + fuori[0] * np.clip(1 - t * 2.4, 0, 1) ** 2 + fuori[1] * np.clip(t * 2.4 - 1.4, 0, 1) ** 2; an = a + storto * (yy - y0) + 0.022 * np.sin(6 * yy + 9 * j[1]); P = np.stack([rr * np.sin(an), yy, rr * np.cos(an)], 1)
        t = Tubo([tuple(q) for q in P], [r * (1.26 if np.abs(nodi - y).min() < 0.001 else 0.95) for y in yy], 1); pezzi.append(_materia(t.pelle(5, 0.95, False), 0, None, 0.30))
        for i, k in ((-1, -2), (0, 1)):                                                                                              # in cima e in fondo è spaccata: le fibre si aprono a scopa, e in mezzo è vuota
            c, v = t.p[i], _verso(t.p[i] - t.p[k]); u = _verso(np.cross(v, V(0.3, 0.2, 0.9))); w = np.cross(v, u); g0 = caso.uniform(0, T)
            for h in range(3):
                g = g0 + T * h / 3; l = caso.uniform(0.035, 0.150); d = u * np.cos(g) + w * np.sin(g); q = np.cross(v, d) * r; x = caso.uniform(0.15, 0.55); A, B, C = c - v * 0.01 + d * r * 0.90, c + v * l * 0.55 + d * (r + l * x * 0.30), c + v * l + d * (r + l * x) + q * caso.uniform(-1, 1)
                Q = np.array([A + q * 0.85, A - q * 0.85, B + q * 0.60, B - q * 0.45, C]); F = np.array([(0, 1, 2), (1, 3, 2), (2, 3, 4)]); F = F if np.cross(Q[1] - Q[0], Q[2] - Q[0]) @ d > 0 else F[:, ::-1]; n = np.tile(_verso(d - v * x * 0.5), (5, 1)); pezzi.append((Q, n, _colori(5, 0, 1.0, 0.8), F, np.zeros((5, 2)))); pezzi.append((Q - d * 0.002, -n, _colori(5, 0, 0.45, 0.1), F[:, ::-1], np.zeros((5, 2))))
            D = np.array([c + (u * np.cos(T * h / 5) + w * np.sin(T * h / 5)) * r * 0.94 for h in range(5)]); F = np.array([(0, h, h + 1) for h in range(1, 4)]); F = F if np.cross(D[1] - D[0], D[2] - D[0]) @ v > 0 else F[:, ::-1]; pezzi.append((D, np.tile(v, (5, 1)), _colori(5, 2, 0.15, 0.0), F, np.zeros((5, 2))))
    for k in range(N):
        a = T * k / N + 0.12 + caso.normal() * 0.05; r = caso.uniform(0.0215, 0.0275); giu, su = caso.uniform(-0.98, -0.84), caso.uniform(0.66, 0.90)
        if k in (0, 11):                                                                                                             # quelle rotte: un moncone da sotto e uno da sopra, piegati in fuori
            y0, y1 = (-0.06, 0.20) if k == 0 else (-0.22, 0.10); canna(a, giu, y0, r, 0.0, (0.0, 0.13)); canna(a, y1, su, r, 0.0, (0.17, 0.0))
        else:
            canna(a, giu, su, r, 0.10)
    for y, fa in ((-0.50, 0), (-0.34, 1), (0.13, 1), (0.23, 0), (0.33, 1)):                                            # i vimini, dentro e fuori
        n = N * 2 + 1; a = np.linspace(0.20, T - 0.12, n) if y > -0.30 else np.linspace(0, T, n); rr = _nassa(y) + 0.027 * np.cos(a * N / 2 + np.pi * fa); pezzi.append(_tubo(np.stack([rr * np.sin(a + 0.12), y + 0.008 * np.sin(5 * a + fa), rr * np.cos(a + 0.12)], 1), 0.0085, 3, 0, 1, 0.8))
    def f(p):
        d = np.full(len(p), 9.0)
        for y, giri, r in ((-0.755, 3, 0.0175), (-0.085, 2, 0.0165), (0.525, 4, 0.0180)):
            n = 9 * giri; a = np.linspace(0, T * giri, n); rr = _nassa(y) + 0.040; d = np.minimum(d, _cordone(p, [(rr * np.sin(b), y + 0.032 * (b / T - giri / 2), rr * np.cos(b)) for b in a], r, 15.0))
        for c, l in ((V(0.10, 0.485, 0.085), 0.17), (V(-0.16, -0.095, 0.268), 0.13)):                                              # i nodi, coi capi che avanzano
            d = np.minimum(d, ellissoide(p, tuple(c), (0.034, 0.030, 0.030)) + 0.010 * np.sin(p @ V(160, 120, 90)) * 0.5); d = np.minimum(d, _cordone(p, [tuple(c), tuple(c + V(0.035, -l * 0.5, 0.03)), tuple(c + V(0.02, -l, 0.035))], 0.0135, 15.0))
        return _di((d, 1))
    pezzi.append(_fai(f, (-0.36, -0.84, -0.36), (0.36, 0.62, 0.41), 0.0080, 2200, luce=(0.008, 0.025, 0.07), largo=0.03)); return insieme5(*pezzi)


def _spina(c, lunga=0.36):
    """Una lisca di pesce appesa per la coda: la spina, le coste, la testa con l'occhio vuoto."""
    o = [_tubo([c, c - V(0, lunga * 0.5, 0.006), c - V(0, lunga, 0)], [0.006, 0.009, 0.011], 4, 0, 2, 0.9)]
    for k in range(7):
        t = (k + 1.5) / 9; w = 0.070 * np.sin(np.pi * (0.22 + 0.70 * t)); q = c - V(0, lunga * t, 0)
        for s in (1, -1):
            o.append(_tubo([q, q + V(s * w * 0.6, 0.010, 0), q + V(s * w, 0.036, 0)], [0.0062, 0.0052, 0.003], 3, 0, 1, 0.9, True))
    for s in (1, -1):
        o.append(_tubo([c, c + V(s * 0.030, 0.030, 0), c + V(s * 0.052, 0.072, 0)], [0.007, 0.006, 0.003], 3, 0, 1, 0.9, True))
    g = c - V(0, lunga, 0); P = np.array([(0, 0.020, 0), (0.044, -0.014, 0), (0.030, -0.070, 0), (0.0, -0.112, 0), (-0.030, -0.070, 0), (-0.044, -0.014, 0)])
    for s in (1, -1):
        Q = np.vstack([P, [(0, -0.040, 0.024 * s)]]) + g; F = np.array([(6, i, (i + 1) % 6) for i in range(6)]); n = np.cross(Q[F[:, 1]] - Q[F[:, 0]], Q[F[:, 2]] - Q[F[:, 0]]); F = np.where((n[:, 2] * s < 0)[:, None], F[:, ::-1], F); N = np.tile([0, 0, s], (7, 1)).astype(float); N[:6] += P / 0.07; N /= np.linalg.norm(N, axis=1, keepdims=True); o.append((Q, N, _colori(7, 0, 1.0, 0.4), F, np.zeros((7, 2))))
        e = g + V(0.012, -0.030, 0.022 * s); D = np.array([e + V(0.013 * np.cos(x), 0.013 * np.sin(x), 0.004 * s) for x in np.linspace(0, T, 7)[:-1]]); F = np.array([(0, i, i + 1) for i in range(1, 5)]); o.append((D, np.tile([0, 0, s], (6, 1)).astype(float), _colori(6, 2, 0.1), F if s > 0 else F[:, ::-1], np.zeros((6, 2))))
    return o


def canna_appesi():
    """Quello che le hanno legato addosso per farla suonare: ossicini, cannucce di tutte le lunghezze, una lisca; sotto, il teschio d'un airone; al collo, la zucchetta che la teneva a galla."""
    pezzi = []; caso = np.random.default_rng(103)
    for a, lungo, che, mis in ((0.62, 0.17, "osso", 0.150), (1.15, 0.28, "canna", 0.200), (1.60, 0.12, "canna", 0.150), (2.20, 0.34, "osso", 0.125), (2.90, 0.20, "canna", 0.240), (-2.60, 0.10, "osso", 0.170), (-1.95, 0.30, "canna", 0.170), (-1.35, 0.16, "osso", 0.130), (-0.78, 0.06, "lisca", 0.0)):
        c = V(0.326 * np.sin(a), -0.095, 0.326 * np.cos(a)); giu = c - V(0, lungo, 0); co = [_tubo([c, (c + giu) / 2 + V(0.004, 0, 0.003), giu], 0.0062, 3, 2, 1, 0.8)]; G = giro(1, np.degrees(a))
        if che == "osso":
            r = mis * 0.085; co.append(_posa(_tornio([(0.0, -mis), (r * 1.45, -mis + r * 0.5), (r * 1.55, -mis + r * 1.5), (r * 0.85, -mis + r * 3.2), (r * 0.72, -mis * 0.5), (r * 0.85, -r * 3.0), (r * 1.6, -r * 1.4), (r * 1.2, -r * 0.2), (0.0, 0.0)], 6, 0), G @ giro(2, caso.uniform(-9, 9)), tuple(giu)))
        elif che == "canna":
            r = caso.uniform(0.0135, 0.0175); co.append(_posa(_tornio([(r * 0.4, -mis * 0.985), (r, -mis), (r * 0.94, -mis * 0.66), (r * 1.22, -mis * 0.60), (r * 0.94, -mis * 0.54), (r, 0.0), (r * 0.3, 0.004)], 6, 1), G, tuple(giu)))
        else:
            co += [_posa(x, G, tuple(giu)) for x in _spina(V(0, -0.07, 0))]
        pezzi.append(_appeso(insieme5(*co), c, caso.random()))
    c = V(0.0, -0.80, 0.02); q0 = V(0.0, -1.040, 0.030); G = giro(0, 24)
    def t(p):
        q = (p - q0) @ G; x, y, z = q.T; m = specchia(q); d = ellissoide(q, (0, 0, -0.030), (0.046, 0.046, 0.058)); d = fondi(d, catena(q, *curva([(0, 0.004, 0.010), (0, -0.004, 0.090), (0, -0.018, 0.210)], [0.030, 0.0165, 0.004], 4)), 0.020); d = togli(d, ellissoide(m, (0.040, 0.006, -0.002), (0.022, 0.021, 0.022)), 0.006); d = togli(d, ellissoide(m, (0.014, 0.014, 0.062), (0.006, 0.006, 0.020)), 0.003); d = np.maximum(d, -np.maximum(np.abs(y + 0.010 + 0.06 * np.maximum(z, 0)) - 0.0035, 0.035 - z)); return _di((d, 0))
    te = _fai(t, tuple(q0 - V(0.10, 0.14, 0.12)), tuple(q0 + V(0.10, 0.10, 0.24)), 0.0060, 620, luce=(0.006, 0.02, 0.05)); pezzi.append(_appeso(insieme5(_tubo([c, c - V(0.004, 0.08, 0), q0 + V(0, 0.035, -0.03)], 0.0075, 3, 2, 1, 0.8), te), c, 0.45))
    c = V(-0.115, 0.500, 0.030); z = _posa(_tornio([tuple(q) for q in _linea([(0.0, -0.215), (0.060, -0.200), (0.086, -0.150), (0.062, -0.090), (0.036, -0.064), (0.047, -0.030), (0.016, 0.000), (0.012, 0.030)], 2)], 9, 1), giro(2, -14), tuple(c + V(-0.050, -0.100, 0.02))); pezzi.append(_appeso(insieme5(_tubo([c, c + V(-0.040, -0.020, 0.012), c + V(-0.050, -0.080, 0.02)], 0.0100, 3, 2, 1, 0.8), z), c, 0.9)); return insieme5(*pezzi)


# ------------------------------------------------------------------ lume_senza_nome: il lume di pietra di una tomba. Hanno scalpellato via il nome, poi l'hanno strappato da terra; lui è rimasto acceso
def _lume_pietra(p):
    """La pietra, prima del muschio: il bocciolo, il cappello spiovente con uno spigolo rotto, la camera con le finestrelle, la mensola, il fusto coi colpi di scalpello dov'era il nome."""
    x, y, z = p.T; ax, az = np.abs(x), np.abs(z); q = np.maximum(ax, az); an = np.minimum(ax, az) / np.maximum(q, 1e-6); qt = (np.maximum(ax, az) ** 8 + np.minimum(ax, az) ** 8) ** 0.125
    bo = ellissoide(p, (0, 0.722, 0), (0.088, 0.076, 0.088)); bo = fondi(bo, capsula(p, V(0, 0.770, 0), V(0.006, 0.845, 0), 0.034, 0.006), 0.030); bo = np.minimum(bo, np.maximum(np.hypot(x, z) - 0.112, np.abs(y - 0.634) - 0.018)); bo = fondi(bo, np.maximum(np.hypot(x, z) - 0.075, np.abs(y - 0.655) - 0.030), 0.012)
    su = 0.092 * liscio(0.45, 1.0, an) * np.clip(q / 0.43, 0, 1.1) ** 3; cima = 0.378 + 0.250 * np.clip(1 - q / 0.44, 0, 1) ** 1.35 + su; sotto = 0.318 + 0.75 * su - 0.022 * liscio(0.20, 0.42, q); ca = np.maximum(np.maximum((y - cima) * 0.78, sotto - y), qt - 0.440 - 0.020 * an ** 4)
    cm = np.maximum(qt - 0.212, np.abs(y - 0.190) - 0.145); cm = np.maximum(cm, -np.maximum(q - 0.160, np.abs(y - 0.190) - 0.118)); cm = np.maximum(cm, -np.maximum(np.maximum(ax - 0.108, np.abs(y - 0.186) - 0.100), 0.10 - az)); cm = np.maximum(cm, -np.maximum(np.maximum(np.hypot(z, y - 0.190) - 0.086, -np.hypot(z - 0.050, y - 0.215) + 0.072), 0.10 - ax))          # davanti e dietro la finestra quadra, ai lati lo spicchio di luna
    cm = np.minimum(cm, np.maximum(np.minimum(np.abs(x + 0.030) - 0.014, np.maximum(np.abs(y - 0.196) - 0.013, x + 0.020)), np.maximum(np.maximum(ax - 0.112, np.abs(y - 0.186) - 0.104), np.abs(z - 0.190) - 0.016)))                                                                     # sul davanti resta mezza grata di pietra
    me = np.maximum(qt - 0.300 - 0.022 * liscio(0.010, 0.035, y), np.abs(y - 0.008) - 0.036); me = np.minimum(me, np.maximum(qt - 0.285 + 1.15 * np.clip(-0.025 - y, 0, 1) ** 0.9, np.abs(y + 0.065) - 0.042)); me = me + 0.007 * np.abs(np.cos(np.pi * np.minimum(ax, az) / 0.083)) * liscio(-0.02, -0.04, y)
    fu = np.maximum(qt - 0.128 - 0.018 * liscio(-0.30, -0.48, y), np.abs(y + 0.300) - 0.210); fu = np.maximum(fu, -np.maximum(np.maximum(ax - 0.086, np.abs(y + 0.285) - 0.150), 0.120 - z))
    caso = np.random.default_rng(111); seg = np.full(len(p), 9.0)
    for a, b in (((-0.045, -0.165), (0.050, -0.160)), ((0.000, -0.150), (-0.006, -0.196)), ((-0.050, -0.405), (0.020, -0.410)), ((0.030, -0.392), (0.052, -0.420))):                 # quello che si legge ancora: la prima riga e l'ultima, a metà
        seg = np.minimum(seg, capsula(p, V(a[0], a[1], 0.124), V(b[0], b[1], 0.124), 0.0085, 0.0065))
    fu = np.maximum(fu, -seg)
    for k in range(11):                                                                                                              # i colpi di scalpello
        c = V(caso.uniform(-0.055, 0.055), -0.215 - 0.155 * (k + 0.5) / 11, 0.132); l = V(np.cos(0.9 + caso.normal() * 0.25), np.sin(0.9 + caso.normal() * 0.25), 0) * caso.uniform(0.030, 0.050); fu = np.maximum(fu, -capsula(p, c - l, c + l, 0.013, 0.019))
    d = np.minimum(np.minimum(bo, ca), np.minimum(cm, np.minimum(me, fu)))
    d = np.maximum(d, -(ellissoide(p, (0.455, 0.430, 0.400), (0.200, 0.170, 0.170)) + 0.075 * (rumore(p, 10, 112) - 0.5) + 0.02 * (rumore(p, 30, 113) - 0.5))); d = np.maximum(d, -(ellissoide(p, (-0.300, 0.000, 0.300), (0.085, 0.080, 0.085)) + 0.05 * (rumore(p, 16, 114) - 0.5)))
    cr = np.maximum(np.abs(x - 0.10 - 0.10 * (rumore(p, 6, 115) - 0.5) - 0.25 * (y - 0.5)) - 0.0045, 0.30 - y); d = np.maximum(d, -np.maximum(cr, -z)); return d


def lume_pietra():
    """Il lume col muschio dove l'acqua si ferma, e la zolla che si è portato via."""
    def f(p):
        d = _lume_pietra(p); al = _lume_pietra(p + V(0, 0.030, 0)) - d; d = consuma(d, p, 0.0085, 9, 116, 0.004); mu = d - 0.0040 - 0.020 * liscio(0.014, 0.026, al) * liscio(0.44, 0.58, rumore(p, 6.5, 117) + 0.25 * (rumore(p, 21, 118) - 0.5)) + 0.0080
        q = p - V(0.012, -0.560, 0.0); zo = ellissoide(q, (0, 0, 0), (0.235, 0.118, 0.215)) + 0.090 * (rumore(p, 7, 119) - 0.5) + 0.045 * (rumore(p, 17, 120) - 0.5); pi = np.minimum(ellissoide(p, (0.165, -0.600, 0.095), (0.062, 0.046, 0.054)), ellissoide(p, (-0.120, -0.640, -0.060), (0.070, 0.050, 0.058)))
        return _di((np.minimum(d, pi + 0.012 * (rumore(p, 20, 121) - 0.5)), 0), (zo, 1), (mu, 2))
    return _fai(f, (-0.56, -0.82, -0.56), (0.56, 0.88, 0.56), 0.0100, 9500, luce=(0.016, 0.05, 0.14), largo=0.04)


def lume_radici():
    """Le radici che lo tenevano, e che adesso cercano la terra."""
    caso = np.random.default_rng(122); pezzi = []
    for k in range(11):
        a = T * k / 11 + caso.normal() * 0.22; r0 = caso.uniform(0.06, 0.17); c = V(r0 * np.sin(a), -0.600, r0 * np.cos(a)); lungo = caso.uniform(0.26, 0.60); g = caso.uniform(0.015, 0.027); pt = [c + V(0, 0.05, 0)]
        for i in range(1, 6):
            pt.append(c + V(np.sin(a) * 0.10 * np.sin(2.2 * i / 5), -lungo * i / 5, np.cos(a) * 0.10 * np.sin(2.2 * i / 5)) + V(caso.normal(), 0, caso.normal()) * 0.022 * i / 2.5)
        co = [_tubo(pt, [g * (1 - 0.80 * i / 5) for i in range(6)], 4, 0, 2, 0.85, True)]
        for _ in range(2):
            i = int(caso.integers(2, 5)); v = V(caso.normal(), -0.9, caso.normal()); v = v / np.linalg.norm(v) * caso.uniform(0.08, 0.17); co.append(_tubo([pt[i], pt[i] + v * 0.5 + V(0, 0.012, 0), pt[i] + v], [g * 0.40, g * 0.26, 0.003], 3, 0, 1, 0.85, True))
        pezzi.append(_appeso(insieme5(*co), c, caso.random()))
    return insieme5(*pezzi)


def lume_fascia():
    """La striscia di tela che qualcuno gli ha annodato: al Campo dei Senza Nome se ne lega una per chi non si sa chiamare. Attorno al fusto sta ferma; i capi pendono."""
    pezzi = []; an = np.linspace(0, T, 17); R = lambda b: 0.147 / (np.abs(np.cos(b)) ** 7 + np.abs(np.sin(b)) ** 7) ** (1 / 7); P = np.stack([np.stack([V(R(b) * np.sin(b), -0.128 + 0.027 * s + 0.010 * np.sin(b * 2 + 1), R(b) * np.cos(b)) for b in an]) for s in (-1, 1)]); N = np.stack([np.stack([V(np.sin(b), 0, np.cos(b)) for b in an])] * 2)
    pezzi.append(_uv(_griglia(P, N, _colori(34, 0, 0.95).reshape(2, 17, 4)), 0.0, 0.0)); c = V(0.090, -0.128, 0.163)
    for s in (1, -1):                                                                                                                # il nodo, un fiocco solo
        pezzi.append(_uv(_lembo([c, c + V(0.045 * s, 0.020, 0.020), c + V(0.060 * s, -0.022, 0.016), c + V(0.004, -0.004, 0.006)], [0.020, 0.026, 0.024, 0.016], (0, 1, 0.3), 6, 1, 0.3, 0), 0.0, 0.0))
    for lungo, x, fa in ((0.40, 0.030, 0.2), (0.27, -0.022, 0.6)):
        pezzi.append(_lembo([c, c + V(x * 0.6, -lungo * 0.4, 0.020), c + V(x * 1.3, -lungo, 0.012)], [0.022, 0.031, 0.027], (1, 0, 0.25), 7, 2, 0.35, 0, fa, 0.95, 0.06))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ campana_errante: la campana dei voti. Chi chiedeva una grazia ci legava la sua tavoletta; poi il paese è finito sott'acqua, e nessuno le ha più sciolte
_CAMPANA = _linea([(0.372, -0.580), (0.368, -0.530), (0.344, -0.440), (0.316, -0.260), (0.302, -0.030), (0.288, 0.125), (0.246, 0.225), (0.150, 0.278), (0.0, 0.290)])


def campana_bronzo():
    """La campana con la sua spaccatura, le borchie, il disco dove batteva il tronco; l'occhio a due teste di drago; e il pezzo di trave che si è portata via, con la corda."""
    le = _CAMPANA[:, 1]; raggio = lambda y: np.interp(y, le, _CAMPANA[:, 0]); gira = 0.34
    sp = [(0.00, -0.68), (0.025, -0.47), (-0.050, -0.35), (0.030, -0.20), (-0.025, -0.09), (0.035, 0.03), (0.015, 0.13)]; la = [0.165, 0.110, 0.080, 0.062, 0.042, 0.022, 0.004]; occ = curva([(-0.118, 0.262, 0), (-0.122, 0.350, 0), (-0.070, 0.425, 0), (0, 0.446, 0), (0.070, 0.425, 0), (0.122, 0.350, 0), (0.118, 0.262, 0)], [0.036, 0.032, 0.030, 0.034, 0.030, 0.032, 0.036], 3); B = giro(2, -7) @ giro(1, 9); ct = V(-0.025, 0.545, 0.0)
    def f(p):
        x, y, z = p.T; a = np.arctan2(x, z); r = np.hypot(x, z); li = _girata(r, y, _CAMPANA); rr = raggio(y); d = li - 0.019; d = np.minimum(d, np.hypot(r - 0.366, y + 0.556) - 0.032)
        for yb, h in ((-0.470, 0.007), (-0.345, 0.010), (-0.318, 0.006), (-0.040, 0.010), (-0.014, 0.006), (0.158, 0.009)):
            d = np.minimum(d, np.maximum(np.abs(y - yb) - h, np.abs(li) - 0.027))
        am = np.mod(a - gira, T / 4) - T / 8; ve = np.abs(np.abs(am) - T / 8) * rr; d = np.minimum(d, np.maximum(np.maximum(np.abs(ve - 0.040) - 0.007, np.abs(li) - 0.026), np.maximum(y - 0.150, -0.330 - y)))
        for g in (0.0, np.pi):
            da = np.angle(np.exp(1j * (a - gira - T / 8 - g))) * rr; di = np.hypot(da, y + 0.190); d = np.minimum(d, np.maximum(di - 0.066 - 0.007 * np.cos(8 * np.arctan2(da, y + 0.190)), np.abs(li) - 0.034)); d = np.maximum(d, -np.maximum(di - 0.030, 0.027 - li * np.sign(r - rr)))
        s = np.angle(np.exp(1j * (a - 0.06))) * rr; q = np.stack([s, y, np.zeros(len(p))], 1); cr = np.full(len(p), 9.0)          # la spaccatura, sul davanti: larga in bocca, un filo sulla spalla
        for k in range(len(sp) - 1):
            cr = np.minimum(cr, capsula(q, V(*sp[k], 0), V(*sp[k + 1], 0), la[k], la[k + 1]))
        for (x0, y0), (x1, y1) in (((-0.060, -0.36), (-0.190, -0.26)), ((0.050, -0.21), (0.150, -0.12)), ((0.06, -0.50), (0.24, -0.66))):
            cr = np.minimum(cr, capsula(q, V(x0, y0, 0), V(x1, y1, 0), 0.016, 0.003))
        cr = cr + 0.030 * (rumore(p, 17, 131) - 0.5); d = np.maximum(d, -np.maximum(cr, 0.08 - r)); d = np.maximum(d, -(ellissoide(p, (-0.30, -0.600, -0.240), (0.110, 0.100, 0.110)) + 0.06 * (rumore(p, 15, 132) - 0.5)))
        oc = catena(p * V(1, 1, 0.80), occ[0], occ[1]); m = specchia(p); te = ellissoide(m, (0.150, 0.300, 0.0), (0.052, 0.034, 0.034)); te = fondi(te, capsula(m, V(0.165, 0.296, 0), V(0.222, 0.278, 0), 0.024, 0.014), 0.016); te = np.minimum(te, catena(m, *curva([(0.150, 0.325, 0.016), (0.120, 0.366, 0.026), (0.085, 0.380, 0.034)], [0.011, 0.009, 0.004], 3))); te = np.maximum(te, -np.maximum(np.abs(p[:, 1] - 0.282 + 0.25 * (m[:, 0] - 0.20)) - 0.005, 0.185 - m[:, 0])); oc = np.minimum(oc, te)
        d = consuma(np.minimum(d, oc), p, 0.0060, 11, 133, 0.004)
        q = (p - ct) @ B; xx, yy, zz = q.T; tr = np.maximum(np.maximum(np.abs(yy), np.abs(zz)) - 0.060 + 0.006 * np.cos(zz * 60 + yy * 40), np.abs(xx) - 0.500); tr = np.maximum(tr, (np.abs(yy) + np.abs(zz)) * 0.7071 - 0.076); tr = np.maximum(tr, -xx - 0.440 + 0.15 * (rumore(q * V(0.3, 1, 1), 26, 134) - 0.5) + 0.03 * np.sin(yy * 90)); tr = np.maximum(tr, -np.maximum(np.abs(zz - 0.02 * np.sin(xx * 9)) - 0.004, 0.025 - yy)); tr = tr + 0.004 * np.cos(yy * 190 + 6 * rumore(q * V(0.4, 1, 1), 9, 135))
        co = np.full(len(p), 9.0)
        for k in range(3):
            co = np.minimum(co, _cordone(p, [tuple(ct + B @ V(0.028 * (k - 1) + 0.012 * np.sin(b), (0.088 if np.cos(b) > 0 else 0.092) * np.cos(b), 0.084 * np.sin(b)) + V(0, -0.030 * (1 - np.cos(b)) * 0.5, 0)) for b in np.linspace(0, T, 11)], 0.0155, 15.0))
        co = np.minimum(co, _cordone(p, [tuple(ct + V(0.03, -0.085, 0.05)), tuple(ct + V(0.060, -0.17, 0.105)), tuple(ct + V(0.050, -0.27, 0.190))], 0.0145, 15.0)); fa = np.maximum(np.abs(xx - 0.400) - 0.030, np.maximum(np.maximum(np.abs(yy), np.abs(zz)) - 0.068, (np.abs(yy) + np.abs(zz)) * 0.7071 - 0.082)); d = np.minimum(d, fa)
        return _di((d, 0), (tr, 1), (co, 2))
    pezzi = [_fai(f, (-0.60, -0.66, -0.46), (0.58, 0.72, 0.46), 0.0088, 6600, luce=(0.012, 0.04, 0.11), largo=0.04)]
    for q in range(4):                                                                                                               # le borchie, tre per tre in ogni quarto; qualcuna è caduta, e dalla spaccatura sono saltate via
        for i in range(3):
            for k, y in enumerate((0.022, 0.072, 0.122)):
                rr = float(raggio(y)); a = gira + T / 8 + q * T / 4 + (i - 1) * 0.088 / rr
                if (abs(np.angle(np.exp(1j * (a - 0.06)))) * rr > 0.075 or y > 0.1) and (q * 9 + i * 3 + k) % 11 != 7:
                    n = _verso(V(np.sin(a), 0.10, np.cos(a))); w = _verso(np.cross(n, V(0, 1, 0))); pezzi.append(_posa(_tornio([(0.0185, -0.004), (0.0165, 0.010), (0.0090, 0.020), (0.0, 0.022)], 6), np.stack([w, n, np.cross(w, n)], 1), (rr * np.sin(a) + n[0] * 0.018, y, rr * np.cos(a) + n[2] * 0.018)))
    return insieme5(*pezzi)


def campana_voti():
    """Le tavolette dei voti: un giro legato alla spalla della campana, uno al labbro, il resto alla trave. Una è nuova: qualcuno ci crede ancora."""
    caso = np.random.default_rng(136); pezzi = []; le = _CAMPANA[:, 1]; B = giro(2, -7) @ giro(1, 9); ct = V(-0.025, 0.545, 0.0)
    def voto(c, fuori, lungo, w, h, m):
        giu = c - V(0, lungo, 0); G = giro(1, np.degrees(np.arctan2(fuori[0], fuori[2])) + caso.uniform(-16, 16)) @ giro(2, caso.uniform(-5, 5)); pezzi.append(_appeso(insieme5(_tubo([c, giu + V(0, 0.002, 0)], 0.0062, 3, 2, 1, 0.8), _posa(_tavola(w, h, 0.0075, w * 0.62, m, 2, int(caso.integers(1e6)), 2), G, tuple(giu))), c, caso.random()))
    for k in range(11):                                                                                                              # alla spalla: pendono sul fianco, non davanti alla spaccatura
        a = 0.62 + (T - 0.92) * k / 10 + caso.normal() * 0.05; l = caso.uniform(0.05, 0.25); w = caso.uniform(0.034, 0.046); h = caso.uniform(0.115, 0.165); rr = np.interp(0.165 - l - h, le, _CAMPANA[:, 0]) + 0.034; voto(V(rr * np.sin(a), 0.165, rr * np.cos(a)), V(np.sin(a), 0, np.cos(a)), l, w, h, int(k % 4 == 1))
    for k in range(8):
        a = 0.75 + (T - 1.10) * k / 7 + caso.normal() * 0.06; voto(V(0.362 * np.sin(a), -0.575, 0.362 * np.cos(a)), V(np.sin(a), 0, np.cos(a)), caso.uniform(0.04, 0.26), caso.uniform(0.036, 0.050), caso.uniform(0.13, 0.19), int(k % 3 == 2))
    for x, l, v in ((-0.400, 0.16, 1), (-0.345, 0.30, -1), (-0.290, 0.10, 1), (0.310, 0.22, 1), (0.355, 0.09, -1), (0.440, 0.34, 1)):
        voto(ct + B @ V(x, -0.055, 0.020 * v), V(0.25 * v, 0, 1), l, caso.uniform(0.036, 0.048), caso.uniform(0.13, 0.17), int(l > 0.28))
    a = np.linspace(0, T, 25); rr = np.interp(0.178, le, _CAMPANA[:, 0]) + 0.030; pezzi.append(_uv(_tubo(np.stack([rr * np.sin(a), 0.172 + 0.006 * np.sin(5 * a), rr * np.cos(a)], 1), 0.0110, 4, 2, 1, 0.85), 0.0, 0.0)); return insieme5(*pezzi)


# ------------------------------------------------------------------ esa_anima: un'anima che Nanashi si è ripresa (i raid). Il sudario c'è ancora, chi c'era dentro no: dal petto le hanno strappato il nome
# (altezza, quanto sta avanti, mezza larghezza, mezza profondità), dall'orlo alla cima del velo: va a capo chino, e quello che le resta sotto strascica dietro
_ANIMA = [(-1.080, -0.420, 0.190, 0.105), (-0.800, -0.275, 0.230, 0.145), (-0.450, -0.120, 0.212, 0.142), (-0.190, -0.025, 0.168, 0.118), (0.060, 0.030, 0.232, 0.140), (0.190, 0.046, 0.262, 0.134), (0.270, 0.078, 0.212, 0.144), (0.350, 0.108, 0.176, 0.160), (0.440, 0.136, 0.170, 0.186), (0.530, 0.140, 0.150, 0.172), (0.600, 0.138, 0.108, 0.120), (0.638, 0.134, 0.056, 0.060), (0.650, 0.132, 0.008, 0.009)]


def anima_sudario():
    """Il sudario vuoto: il capo chino sotto il velo, lo strappo dalla gola al ventre, la corda in vita, l'orlo a brandelli fin sopra le ginocchia; due maniche lunghe senza mani, una tesa avanti come se la tirassero e
    l'altra che ciondola. Sul viso il telo che si mette ai morti: è la cosa più chiara che ha, e dietro c'è il fuoco."""
    q = curva([(a, b, c) for a, b, c, _ in _ANIMA], [d for *_, d in _ANIMA], 6); pr = np.concatenate([np.array(q[0]), np.array(q[1])[:, None]], 1); t = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pr[:, [0, 3]], axis=0).T) * (1 + 1.3 * (pr[1:, 0] > 0.42)))]); t /= t[-1]          # gli anelli si infittiscono sul capo, che dev'essere tondo
    pieghe = lambda a, y: np.sin(a * 6 + 1.3 + 1.2 * np.sin(y * 3.1))
    def pelle(a, y, c, wx, wz, fuori=0.0):
        giu = 1 - liscio(-0.75, 0.20, y); vita = np.exp(-((y + 0.19) / 0.07) ** 2); d = np.cos(a); k = 1 + pieghe(a, y) * (0.034 + 0.150 * giu) * (1 - 0.45 * vita) + np.sin(a * 13 + y * 5) * (0.012 + 0.030 * giu + 0.020 * vita)
        k = 1 + (k - 1) * liscio(0.62, 0.54, y) + 0.045 * np.sin(a * 5 + 9 * y) * liscio(0.24, 0.36, y) * liscio(0.62, 0.50, y); tesa = 0.070 * np.clip(d, 0, 1) ** 1.3 * liscio(0.16, 0.40, y) * liscio(0.64, 0.42, y)                     # la tesa del velo, che sporge
        return (wx + fuori) * np.sin(a) * k, y - 0.018 * np.cos(a * 2) * liscio(0.10, 0.22, y) * liscio(0.32, 0.22, y), c + (wz + fuori) * d * k + tesa
    def qui(a, v):
        return pelle(a, *(np.interp(v, t, pr[:, i]) for i in range(4)))
    def manca(a, v, P):
        x, y, z = P[..., 0], P[..., 1], P[..., 2]; dav = np.where(np.cos(a) > 0, 0.0, 9.0); ro = _rumore2(a, v, 16.0, 7) - 0.5
        ca = (np.hypot(x / 0.108, (y - 0.384) / 0.158) - 1) * 0.115 + dav
        st = np.abs(x - np.interp(y, [-0.46, -0.30, -0.12, 0.05, 0.22], [0.060, -0.010, 0.045, -0.020, 0.015])) - np.interp(y, [-0.50, -0.42, -0.30, -0.22, -0.08, 0.06, 0.18, 0.27, 0.36, 0.48], [-0.09, 0.0, 0.050, 0.062, 0.118, 0.085, 0.060, 0.072, 0.03, -0.12]) + 0.05 * ro + dav
        br = np.sin(a * 4.5 + 0.8) * 0.35 + np.sin(a * 11 + 2.0) * 0.35 - np.cos(a) * 0.55; return np.minimum(np.minimum(ca, st), (y + 0.95 - 0.15 * br) * 0.30)                                       # e il fondo: lingue lunghe e corte
    def colore(a, v, P):
        return 0.50 + 0.50 * np.clip(0.5 + 0.5 * pieghe(a, P[..., 1]), 0, 1), np.zeros(a.shape)
    pezzi = [_pelle_rotta(qui, manca, 36, 38, 0.085, 0.014, colore)]
    for s, pu, alto in ((-1, ((0.150, 0.120, 0.050), (0.262, 0.060, 0.110), (0.270, -0.050, 0.270), (0.205, -0.045, 0.500)), 0.250), (1, ((0.150, 0.120, 0.050), (0.280, 0.010, 0.060), (0.318, -0.260, 0.035), (0.300, -0.520, -0.080)), 0.140)):
        n = 12; m = 14; c = np.array(curva([(s * x, y, z) for x, y, z in pu], [0.0] * 4, 4)[0]); c = c[np.linspace(0, len(c) - 1, n).round().astype(int)]; tg = np.gradient(c, axis=0); tg /= np.linalg.norm(tg, axis=1, keepdims=True); k = np.linspace(0, 1, n)[:, None]; b = np.linspace(0, T, m + 1)[None]
        la = np.cross(tg, V(0, 1, 0) if abs(tg[-1][1]) < 0.7 else V(0, 0, 1)); la /= np.linalg.norm(la, axis=1, keepdims=True); su = np.cross(la, tg)                # di taglio la manica è stretta, e sotto il polso pende
        gr = (0.060 + 0.036 * k) * (1 + 0.16 * np.sin(b * 3 + 5 * k)); h = np.sin(b) * (0.080 + 0.034 * k) * (1 + 0.10 * np.sin(b * 5 + 7 * k)) - np.clip(-np.sin(b), 0, 1) ** 0.8 * alto * k ** 1.3
        P = c[:, None] + la[:, None] * (np.cos(b) * gr)[..., None] + su[:, None] * h[..., None]; Q = _normali(P); Q[np.einsum("ijk,ijk->ij", Q, P - c[:, None] - su[:, None] * (h.min(1) / 2)[:, None, None]) < 0] *= -1; C = _colori(P.shape[0] * P.shape[1]).reshape(P.shape[:2] + (4,)); C[..., 0] = 0.50 + 0.50 * np.clip(0.5 + 0.5 * np.sin(b * 3 + 5 * k), 0, 1); C[..., 2] = 0
        pezzi.append(_uv(_griglia(P, Q, C), np.tile(b / T, (n, 1)).reshape(-1) + 0.3 * s, np.tile(np.clip((k - 0.40) / 0.60, 0, 0.999), (1, m + 1)).reshape(-1)))
    # il telo sul viso, in fondo al cappuccio (se sporge, di profilo diventa un becco): prende la forma di una fronte e di un naso che non ci sono più
    u, v = np.meshgrid(np.linspace(-1, 1, 9), np.linspace(0, 1, 9)); x = u * (0.100 + 0.012 * v); y = 0.540 - 0.375 * v + 0.010 * np.cos(u * 3); z = 0.292 + 0.018 * np.clip(v * 4, 0, 1) - 0.030 * v - 0.070 * np.abs(u) ** 2.2 + 0.016 * np.exp(-(u / 0.22) ** 2) * np.exp(-((v - 0.42) / 0.20) ** 2) + 0.012 * v * np.sin(u * 6 + 1); P = np.stack([x, y, z], 2)
    Q = _normali(P); Q[Q[..., 2] < 0] *= -1; C = _colori(u.size, 1).reshape(u.shape + (4,)); C[..., 0] = 0.72 + 0.28 * np.exp(-(u / 0.5) ** 2); C[..., 2] = 0; pezzi.append(_uv(_griglia(P, Q, C), u.reshape(-1) * 0.4 + 2.0, np.clip(np.maximum(v * 0.97, 0.9 * np.abs(u) ** 3 * (0.4 + 0.6 * v)), 0, 0.999).reshape(-1)))
    gi = []
    for a in np.linspace(0, T, 19):                                                                                                 # e la corda in vita, tre giri storti
        y = -0.190 + 0.014 * np.sin(a * 2 + 1); i = [np.interp(y, pr[:, 0], pr[:, k]) for k in (1, 2, 3)]; gi.append(V(*pelle(np.array(a), np.array(y), *i, fuori=0.014)))
    pezzi.append(_uv(_tubo(gi, 0.017, 4, 2, 1, 0.85), 0.0, 0.0)); return insieme5(*pezzi)


def anima_appesi():
    """Le strisce che le restano sotto, tutte indietro come se la tirassero via, i capi della corda; e al collo la tavoletta del nome: liscia, l'hanno raschiata."""
    caso = np.random.default_rng(23); st = []
    for k, (x, y, z, l, g) in enumerate(((-0.165, -0.700, -0.260, 0.74, 0.036), (-0.060, -0.820, -0.400, 0.92, 0.030), (0.060, -0.720, -0.380, 0.66, 0.040), (0.165, -0.760, -0.250, 0.80, 0.030), (0.015, -0.640, -0.090, 0.50, 0.032))):
        c = V(x, y, z); p = [c, c + V(0.02 * np.sin(k * 2.1), -0.34 * l, -0.22 * l), c + V(-0.03 * np.sin(k * 1.3), -0.60 * l, -0.52 * l), c + V(0.05 * np.sin(k * 3.7), -0.74 * l, -0.86 * l)]; f = _lembo(p, [g, g * 1.05, g * 0.8, g * 0.35], (1, 0, 0), 9, 1, 0.3, 0, caso.random(), 0.9, caso.uniform(-0.3, 0.3)); st.append(f)
    c = V(0.0, 0.215, 0.195); gi = _tubo([V(-0.115, 0.255, 0.085), V(-0.062, 0.235, 0.160), c, V(0.062, 0.235, 0.160), V(0.115, 0.255, 0.085)], 0.0075, 4, 2, 2, 0.8); ta = _posa(_tavola(0.046, 0.150, 0.008, 0.022, 1), giro(2, 7), tuple(c + V(0, -0.045, 0.004)))
    fi = _tubo([c, c + V(0, -0.047, 0.004)], 0.0060, 3, 2, 1, 0.8); co = []
    for x, l in ((0.030, 0.34), (0.062, 0.24)):
        d = V(x, -0.190, 0.120); co.append(_appeso(_tubo([d, d + V(0.010, -l * 0.5, 0.030), d + V(0.004, -l, 0.012)], [0.011, 0.010, 0.014], 4, 2, 2, 0.85), d, x * 9))
    return insieme5(*st, _uv(gi, 0.0, 0.0), _appeso(insieme5(fi, ta), c, 0.55), *co)


# ------------------------------------------------------------------ mantice_forgia: il mantice del fonditore. Ha soffiato sul fuoco finché il fuoco gli è entrato dentro; adesso respira da solo
# Lungo il doppio degli altri pezzi: una misura è un metro a scala 1,6 (Lanterne.Mantice). La bocca verso -x, il perno delle due tavole in _PERNO: il cuoio e la tavola di sopra hanno lì la loro origine.
_PERNO = V(-1.30, 0.47, 0)
ALZA = 0.40                                                                                                                         # quanto sale la tavola di sopra per ogni metro, a mantice gonfio


def _goccia(l, z):
    """La pianta delle tavole: stretta al perno, larga e tonda in fondo (l: metri dal perno)."""
    w = 0.20 + 0.52 * (np.clip(l, 0, 1.95) / 1.95) ** 0.85; return np.where(l < 1.95, np.maximum((np.abs(z) - w) * 0.94, -l), (np.hypot((l - 1.95) / 0.55, z / 0.72) - 1) * 0.58)


def _assi(d, l, z, y, seme):
    """Le assi affiancate e la vena bruciata del legno."""
    zz = z + 0.012 * np.sin(l * 3 + 1); k = np.abs(np.mod(zz + 0.12, 0.24) - 0.12); return np.maximum(d, 0.010 - k) + 0.006 * np.sin(z * 95 + 7 * rumore(np.stack([l * 0.5, y * 4, z * 4], 1), 2.2, seme)) + 0.022 * (rumore(np.stack([l, y, z * 2], 1), 3.2, seme + 1) - 0.5)


def mantice_telaio():
    """Quello che sta fermo: le traverse bruciate, la tavola di sotto, i due ritti col trave, la testa cerchiata, la bocca di ferro sul suo cavalletto; e dentro, sul legno, la brace."""
    def f(p):
        x, y, z = p.T; az = np.abs(z); l = x - _PERNO[0]; m = specchia(np.stack([z, y, x], 1)); m = np.stack([m[:, 2], m[:, 1], m[:, 0]], 1); lg = np.full(len(p), 9.0)
        for c, h, g in (((-0.10, 0.125, 0.600), (1.42, 0.110, 0.100), 1.5), ((0.92, 0.900, 0.850), (0.078, 0.820, 0.078), 0.0)):
            lg = np.minimum(lg, scatola(m, c, h, 0.018, giro(1, g)))
        for xx, g in ((-0.92, 2.0), (0.62, -3.0)):
            lg = np.minimum(lg, scatola(p, (xx, 0.285, 0.0), (0.095, 0.062, 0.800), 0.016, giro(1, g)))
        lg = np.minimum(lg, capsula(m, V(0.28, 0.22, 0.850), V(0.90, 1.02, 0.850), 0.052, 0.046)); lg = np.minimum(lg, np.maximum(np.hypot(x - 0.92, y - 1.660) - 0.082, az - 1.000)); lg = lg + 0.020 * (rumore(p * V(1, 1, 1), 5, 141) - 0.5) + 0.008 * np.cos(az * 60 + y * 40 + 5 * rumore(p, 4, 142)) * 0.5
        lg = np.minimum(lg, _assi(np.maximum(_goccia(l, z), np.abs(y - 0.405) - 0.052), l, z, y, 143)); lg = np.minimum(lg, scatola(p, (-1.40, 0.570, 0), (0.175, 0.205, 0.265), 0.030) + 0.012 * (rumore(p, 8, 144) - 0.5)); lg = np.maximum(lg, -(ellissoide(p, (1.33, 0.05, 0.66), (0.20, 0.18, 0.20)) + 0.14 * (rumore(p, 7, 145) - 0.5)))
        fe = np.full(len(p), 9.0)
        for xx in (-1.500, -1.310):
            fe = np.minimum(fe, np.maximum(scatola(p, (-1.40, 0.570, 0), (0.30, 0.228, 0.288), 0.030), np.abs(x - xx) - 0.030))
        q = (p - V(-1.56, 0.590, 0)) @ giro(2, 5); u = -q[:, 0]; r = np.hypot(q[:, 1], q[:, 2]); rr = np.interp(u, [-0.05, 0.05, 0.50, 0.80, 0.90, 1.02], [0.235, 0.215, 0.135, 0.108, 0.120, 0.185]); co = np.maximum(np.maximum((r - rr) * 0.95, u - 1.02), -0.05 - u); co = np.maximum(co, -np.maximum(r - rr + 0.040, 0.45 - u))
        for uu, h in ((0.16, 0.030), (0.48, 0.022), (0.80, 0.020)):
            co = np.minimum(co, np.maximum(np.abs(u - uu) - h, np.abs(r - np.interp(uu, [0.05, 0.50, 0.80], [0.215, 0.135, 0.108])) - 0.026))
        co = np.maximum(co, -(ellissoide(q, (-1.06, 0.13, 0.13), (0.10, 0.09, 0.09)) + 0.05 * (rumore(p, 16, 146) - 0.5))); fe = np.minimum(fe, co)
        fe = np.minimum(fe, catena(m, *curva([(-2.02, 0.445, 0.0), (-2.03, 0.405, 0.110), (-2.06, 0.220, 0.190), (-2.10, 0.020, 0.290), (-2.10, 0.018, 0.360)], [0.036, 0.034, 0.032, 0.034, 0.024], 3)))                                            # il cavalletto
        for c in ((0.92, 1.660, 0.700), (0.92, 1.660, 0.0), (0.92, 1.05, 0.850), (0.92, 0.30, 0.850)):
            h = np.maximum(np.hypot(x - 0.92, y - 1.660) - 0.100, np.abs(az - c[2]) - 0.035) if c[1] > 1.5 else scatola(m, c, (0.098, 0.035, 0.098), 0.012); fe = np.minimum(fe, h)
        fe = np.minimum(fe, anello(p, (0.92, 1.535, 0), 0, 0.052, 0.020)); k = np.abs(np.mod(l + 0.14, 0.28) - 0.14); w = -_goccia(l, z); fe = np.minimum(fe, np.where((l > 0.1) & (l < 2.3), np.sqrt(k ** 2 + (y - 0.405) ** 2 + np.maximum(-w, 0) ** 2 + np.maximum(w - 0.01, 0) ** 2) - 0.030, 9.0)); fe = fe + 0.012 * (rumore(p, 11, 147) - 0.5)
        br = ellissoide(p, (-0.05, 0.445, 0.0), (0.900, 0.170, 0.440)) + 0.090 * (rumore(p, 6, 148) - 0.5) + 0.045 * (rumore(p, 14, 149) - 0.5); br = np.minimum(br * 0.8, np.maximum(r - rr + 0.030, np.abs(u - 0.80) - 0.10)); return _di((lg, 0), (fe, 1), (br, 2))
    return _fai(f, (-2.68, -0.02, -1.06), (1.42, 1.80, 1.06), 0.0200, 6000, luce=(0.03, 0.10, 0.26), largo=0.06)


def _pianta(n):
    """Il giro del cuoio: n + 1 punti da un fianco del perno all'altro, a passi uguali, e quanti metri si è fatti."""
    l = np.concatenate([np.linspace(0.02, 1.95, 60), 1.95 + 0.55 * np.sin(np.linspace(0, np.pi / 2, 40))[1:]]); w = np.where(l <= 1.95, 0.20 + 0.52 * (np.minimum(l, 1.95) / 1.95) ** 0.85, 0.72 * np.sqrt(np.clip(1 - ((l - 1.95) / 0.55) ** 2, 0, 1))); g = np.concatenate([np.stack([l, w], 1), np.stack([l, -w], 1)[::-1][1:]]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(g, axis=0), axis=1))]); t = np.linspace(0, s[-1], n + 1); return np.interp(t, s, g[:, 0]), np.interp(t, s, g[:, 1]), t


def mantice_cuoio():
    """Il cuoio a pieghe fra le due tavole, a mantice gonfio; l'origine è il perno, e chi lo sgonfia lo schiaccia in y. Su un fianco è scoppiato: da lì si vede la brace. Una toppa cucita, più chiara."""
    n, righe, pieghe = 76, 16, 4; l, z, s = _pianta(n); v = np.linspace(0, 1, righe + 1); S, W = np.meshgrid(s, v); L, Z = np.meshgrid(l, z)[0][:1].repeat(righe + 1, 0), np.tile(z, (righe + 1, 1)); alto = 0.035 + ALZA * L; dx, dz = np.gradient(l, s), np.gradient(z, s); nx, nz = np.tile(dz * -1, (righe + 1, 1)), np.tile(dx, (righe + 1, 1))
    su = np.sign(nx[0, n // 2]); nx, nz = nx * (1 if su > 0 else -1), nz * (1 if su > 0 else -1); on = 1 - np.abs(np.mod(W * pieghe, 1.0) * 2 - 1); gonfio = 0.135 * np.clip(alto / 0.75, 0.10, 1.0) * (on ** 0.75 - 0.25) + 0.016 * np.sin(S * 9 + 6 * W) * on + 0.014 * np.sin(S * 23 + 2)
    P = np.stack([L + nx * (gonfio - 0.035), W * alto + 0.012 * np.sin(S * 7) * on, Z + nz * (gonfio - 0.035)], 2); Q = _normali(P); Q[np.einsum("ijk,ijk->ij", Q, np.stack([nx, nx * 0, nz], 2)) < 0] *= -1
    d = np.full(S.shape, 9.0)
    for cs, cy, rs, ry in ((s[-1] * 0.285, 0.43, 0.235, 0.115), (s[-1] * 0.315, 0.250, 0.085, 0.055), (s[-1] * 0.640, 0.52, 0.120, 0.050)):
        d = np.minimum(d, (np.hypot((S - cs) / rs, (W * alto - cy) / ry) - 1) * ry + 0.09 * (rumore(P.reshape(-1, 3), 8, 151).reshape(S.shape) - 0.5))
    k = np.clip(1 - d / 0.20, 0, 1); C = _colori(S.size).reshape(S.shape + (4,)); C[..., 0] = 0.34 + 0.66 * on; C[..., 2] = np.maximum(0.55 * on ** 3, np.clip(1.1 * np.exp(-np.maximum(d, 0) / 0.05), 0, 1)); C[..., 1] = np.where((np.abs(S - s[-1] * 0.735) < 0.19) & (np.abs(W - 0.56) < 0.22), 0.0, 1.0)
    g = _griglia(P, Q, C); F = g[3][(d.reshape(-1)[g[3]] > 0).any(1)]; return g[0], g[1], g[2], F, np.stack([(S / 1.5).reshape(-1), k.reshape(-1)], 1)


def mantice_asse():
    """La tavola di sopra, che va su e giù: le assi cerchiate e ribadite, la stanga consumata dalle mani, l'incudine legata sopra per peso. L'origine è il perno, la tavola è stesa lungo +x."""
    def f(p):
        l, y, z = p.T; g = _goccia(l, z); lg = _assi(np.maximum(g - 0.010, np.abs(y - 0.075) - 0.050), l, z, y, 161); lg = np.minimum(lg, catena(p, *curva([(1.85, 0.170, 0.0), (2.55, 0.195, 0.010), (3.10, 0.175, -0.010), (3.62, 0.205, 0.0)], [0.060, 0.056, 0.048, 0.052], 3)) + 0.010 * (rumore(p * V(0.5, 1, 1), 9, 162) - 0.5))
        fe = np.full(len(p), 9.0)
        for ll in (0.42, 1.10, 2.02):
            fe = np.minimum(fe, np.maximum(np.maximum(np.abs(l - ll) - 0.046, np.abs(y - 0.080) - 0.066), g - 0.030)); fe = np.minimum(fe, np.sqrt((l - ll) ** 2 + (y - 0.148) ** 2 + (np.mod(z + 0.11, 0.22) - 0.11) ** 2) - 0.027 + 9.0 * (g > -0.02))
        for ll in (2.02, 2.32):
            fe = np.minimum(fe, np.maximum(np.hypot(y - 0.175, z) - 0.088, np.abs(l - ll) - 0.030))
        fe = np.minimum(fe, anello(p, (3.56, 0.140, 0), 2, 0.048, 0.016)); fe = np.minimum(fe, np.maximum(np.abs(l - 3.56) - 0.022, np.abs(np.hypot(y - 0.203, z) - 0.060) - 0.012))
        q = (p - V(1.52, 0.130, 0.03)) @ giro(1, 14); a, b, c = q.T; inc = np.maximum(np.maximum(np.abs(a) - 0.190 + 0.34 * np.clip(b, 0, 0.16), np.abs(c) - 0.150 + 0.30 * np.clip(b, 0, 0.16)), np.maximum(-b, b - 0.20)); inc = np.minimum(inc, np.maximum(np.maximum(np.abs(a) - 0.105, np.abs(c) - 0.078), np.maximum(0.05 - b, b - 0.30))); te = np.maximum(np.maximum(np.abs(a + 0.03) - 0.260, np.abs(c) - 0.100), np.abs(b - 0.330) - 0.062); co = capsula(q * V(1, 1.15, 1), V(0.20, 0.335 * 1.15, 0), V(0.500, 0.372 * 1.15, 0), 0.088, 0.014); inc = np.minimum(fondi(inc, np.minimum(te, co), 0.030), 9.0); inc = np.maximum(inc, -np.maximum(np.maximum(np.abs(a + 0.215) - 0.018, np.abs(c) - 0.018), 0.34 - b)); fe = np.minimum(fe, inc); fe = fe + 0.012 * (rumore(p, 10, 163) - 0.5)
        cr = np.full(len(p), 9.0)
        for s in (-1, 1):                                                                                                            # la corda che la tiene ferma
            cr = np.minimum(cr, _cordone(p, [(1.52 + 0.10 * s, 0.10, -0.60), (1.52 + 0.06 * s, 0.170, -0.420), (1.52 + 0.04 * s, 0.335, -0.120), (1.52, 0.345, 0.030), (1.52 - 0.04 * s, 0.340, 0.180), (1.52 - 0.06 * s, 0.170, 0.480), (1.52 - 0.10 * s, 0.10, 0.640)], 0.0240, 9.0))
        return _di((lg, 0), (fe, 1), (cr, 2))
    return _fai(f, (-0.06, -0.06, -0.80), (3.74, 0.62, 0.80), 0.0170, 4200, luce=(0.025, 0.08, 0.20), largo=0.05)


def mantice_catena():
    """Dalla stanga pende la catena con la maniglia: nessuno la tira più."""
    c = V(3.56, 0.090, 0.0); g = c - V(0, 0.62, 0); return _appeso(insieme5(_anelli([c + V(0, 0.02, 0), c - V(0.01, 0.30, 0.01), g], 0.0165, 0.108, 1, 0.60, 0.9, 7), _materia(_tubo([g + V(0, -0.045, -0.135), g + V(0, -0.055, 0.0), g + V(0, -0.045, 0.135)], [0.024, 0.030, 0.024], 6, 0, 2, 0.95), 0)), c, 0.15)


FORME = {n: g for n, g in list(globals().items()) if callable(g) and getattr(g, "__module__", "") == __name__ and not n.startswith("_")}


def _figura(chi):
    """Tutti i pezzi di una specie insieme, al loro posto: serve solo a guardarla (con --tieni riprende quelli già scolpiti)."""
    def uno(n):
        da = os.path.join(sys.argv[sys.argv.index("--tieni") + 1], n + ".pkl") if "--tieni" in sys.argv else ""
        f = pickle.load(open(da, "rb"))[0] if os.path.exists(da) else FORME[n]()
        return f if not n.startswith("mantice_") or n == "mantice_telaio" else _posa(f, np.eye(3) if n == "mantice_cuoio" else giro(2, np.degrees(np.arctan(ALZA))), tuple(_PERNO))
    return lambda: insieme5(*[uno(n) for n in chi])


if __name__ == "__main__":
    forme = dict(FORME); per_specie = {}
    for n in FORME:
        per_specie.setdefault(n.split("_")[0], []).append(n)
    if any(x.startswith("--solo") for x in sys.argv) and "--dentro" not in sys.argv:
        forme.update({s: _figura(chi) for s, chi in per_specie.items()})
    principale(forme, USCITA, DATI, tuple(FORME))
