"""Il flauto di canne impietrite (obelisco_canne) e la giada marcia (obelisco_giada_marcia): la Selva.
(Gli attrezzi sono in obelischi_attrezzi.py, il montaggio in obelischi.py.)"""
from obelischi_attrezzi import *  # noqa: F401, F403
from obelischi_attrezzi import _verso


# ------------------------------------------------------------------ il flauto
# una canna per riga: il piede (x, z), da che parte pende e di quanti gradi, raggio, altezza, da che parte guarda la bocca e a che altezza sta, i fori sopra la bocca, i nodi, da che parte è spezzata
CANNE = [dict(zip(("x", "z", "giu", "pende", "r", "alto", "guarda", "bocca", "fori", "nodi", "taglio"), q)) for q in (
    (0.00, 0.50, 0, 3.0, 0.47, 4.45, 0, None, (), (0.55, 1.55, 2.62, 3.62), 150),                              # la gola: aperta per il lungo, dentro c'è il nucleo
    (0.72, 0.22, 73, 8.0, 0.33, 3.15, 38, 1.62, (2.24, 2.48, 2.72), (0.42, 1.20, 2.06), 60),
    (0.67, -0.55, 130, 9.0, 0.36, 5.45, 62, 3.02, (3.72, 4.02, 4.32), (0.60, 1.55, 2.50, 3.50, 4.62), 200),
    (-0.02, -0.42, 180, 2.0, 0.42, 6.75, 8, 4.78, (5.48, 5.78, 6.08), (0.50, 1.40, 2.35, 3.32, 4.34, 5.30), 20),
    (-0.66, -0.42, 237, 10.0, 0.35, 4.85, -78, 2.66, (3.36, 3.64, 3.92), (0.62, 1.44, 2.26, 3.16, 4.16), -90),
    (-0.70, 0.27, 291, 8.5, 0.34, 3.62, -34, 1.90, (2.58, 2.84, 3.10), (0.45, 1.34, 2.34, 3.34), 10),
    (0.94, -0.16, 98, 8.0, 0.19, 4.15, 90, 2.10, (2.52, 2.72), (0.50, 1.15, 1.78, 2.40, 3.02, 3.62), 90),
    (-0.96, -0.06, 266, 7.0, 0.20, 2.45, -90, 1.42, (1.82,), (0.40, 0.98, 1.60, 2.20), -60),
    (-0.30, -0.92, 198, 10.5, 0.22, 5.60, 196, 3.30, (3.76, 3.98, 4.20), (0.55, 1.22, 1.90, 2.58, 3.32, 4.05, 4.78), 180))]
CANNE_TAPPATE = {1: 3, 3: 5, 4: 7, 5: 9}                             # quelle con uno straccio in bocca, e il suo seme


def _asse_canna(c):
    g = np.radians(c["giu"]); k = np.tan(np.radians(c["pende"])); return V(c["x"], 0, c["z"]), _verso(V(np.sin(g) * k, 1, np.cos(g) * k))


def _dalla_canna(c, h, gradi, r):
    """Un punto a `h` metri lungo la canna, dalla parte `gradi`, a `r` dall'asse; e il verso in fuori."""
    B, A = _asse_canna(c); g = np.radians(gradi); F = V(np.sin(g), 0, np.cos(g)); F = _verso(F - A * (F @ A)); return B + A * h + F * r, F


def _canna(p, c, seme):
    B, A = _asse_canna(c); q = p - B; h = q @ A; w = q - h[:, None] * A; rr = np.linalg.norm(w, axis=1); _, F = _dalla_canna(c, 0, c["guarda"], 0); L = np.cross(A, F); u = w @ L; f = w @ F; r = c["r"]; alto = c["alto"]; g = np.arctan2(u, f)
    gonfia = 0.0
    for n in c["nodi"]:                                                      # il nodo: un cordone, il solco, e la cicatrice della guaina sopra
        k = h - n; gonfia = gonfia + 0.115 * np.exp(-(k / 0.050) ** 2) + 0.060 * np.exp(-((k - 0.125) / 0.040) ** 2) - 0.045 * np.exp(-((k - 0.065) / 0.026) ** 2) - 0.020 * np.exp(-((k + 0.10) / 0.06) ** 2)
    R = r * (1 + gonfia + 0.05 * np.cos(2 * g + seme) + 0.030 * np.cos(h * 1.7 + seme * 2)) + 0.030 * (rumore(p, 1.4, seme) - 0.5); d = rr - R
    # in cima è spezzata: un taglio storto, coi denti di quando si strappa per il lungo
    _, T = _dalla_canna(c, 0, c["taglio"], 0); e = w @ T / r; o = np.arctan2(w @ np.cross(A, T), w @ T); giro_ = np.stack([np.cos(o) * 1.5, np.sin(o) * 1.5, o * 0 + seme * 1.3], 1)
    denti = 0.62 * np.maximum(rumore(giro_, 2.1, seme + 3) - 0.42, 0) + 0.34 * np.maximum(rumore(giro_, 5.2, seme + 4) - 0.45, 0); d = np.maximum(d, (h - alto - r * 0.95 * e - denti + 0.12) * 0.72)
    # vuota da poco sopra il piede in su: i diaframmi dei nodi li ha sfondati la voce
    d = np.maximum(d, -np.maximum(rr - r * (0.68 - 0.55 * np.maximum(gonfia, 0)), 0.95 - h))
    if c["bocca"] is not None:                                               # la bocca: la finestra, e sopra il labbro tagliato a sbieco
        hb = c["bocca"]; finestra = np.maximum(np.maximum(np.abs(u) - 0.56 * r, np.abs(h - hb) - 0.60 * r), 0.2 * r - f); k = (h - hb) / r - 0.60
        labbro = np.maximum(np.maximum(np.abs(u) - r * (0.56 - 0.05 * k), -k * r), (0.72 + 0.24 * k) * r - f); d = togli(d, np.minimum(finestra, labbro), 0.015)
        for n in c["fori"]:
            d = togli(d, np.maximum(np.hypot(h - n, u) - max(0.215 * r, 0.058) - 0.5 * np.maximum(f - 0.93 * r, 0), 0.2 * r - f), 0.012)
        # spaccata dall'alto per un tratto
        k = 0.075 * liscio(alto - 1.25, alto + 0.1, h); d = togli(d, np.maximum(np.maximum(np.abs(r * np.arctan2(np.sin(o - 2.2), np.cos(o - 2.2)) + 0.05 * np.sin(h * 6 + seme)) - k, 0.3 * r - rr), alto - 1.25 - h), 0.01)
    else:
        largo = lungo(h, (0.40, 0.62, 1.1, 2.0, 3.0, 3.9, 5.0), (-0.10, 0.02, 0.12, 0.17, 0.15, 0.10, 0.07)) + 0.09 * (rumore(p, 4.2, seme + 5) - 0.5); storta = 0.07 * np.sin(h * 1.7 + 0.8); d = togli(d, np.maximum(np.abs(u - storta) - largo, -f), 0.015)
    # la pietra si sfalda a lastre lungo la fibra
    return d + 0.030 * liscio(0.50, 0.68, rumore(p * V(1, 0.45, 1), 1.9, seme + 6)) * scheggiata(p, (0.20, 0.55, 0.20), seme + 7, 0.45, 0.5) + 0.006 * (rumore(p, 9.0, seme + 8) - 0.5)


def _foglia(p, da, verso, su, lunga, larga):
    """Una foglia di canna, di pietra: lunga e stretta, con la costola, che ricade."""
    v = _verso(V(*verso)); n = _verso(V(*su) - v * (V(*su) @ v)); t = np.cross(v, n); o = p - V(*da); e = o @ v / lunga; k = np.clip(e, 0, 1); u = o @ t; h = o @ n + 0.30 * lunga * k * k; m = np.maximum(larga * (np.sin(np.pi * np.minimum(k ** 0.62, 1.0)) * 0.95 + 0.04), 0.004)
    return np.maximum(np.maximum(np.abs(u) - m, np.abs(h - 0.25 * np.abs(u)) - 0.030 * (1.15 - 0.6 * k) + 0.10 * np.maximum(np.abs(u) - 0.02, 0) * 0.5) * 0.85, (np.abs(e - 0.5) - 0.5) * lunga)


def _rametto(p, c, h, gradi, seme, quante=4, lungo_=0.42):
    da, F = _dalla_canna(c, h, gradi, c["r"] * 0.9); caso = np.random.default_rng(seme); v = _verso(F + V(0, 0.75, 0)); a = da + v * lungo_ * 0.5 + V(0, 0.02, 0); b = da + v * lungo_ + F * 0.10
    def qui(p):
        d = catena(p, [da, a, b], [0.050, 0.040, 0.032], 0.01)
        for k in range(quante):
            t = (k + 0.6) / quante; q = da + (b - da) * (0.45 + 0.55 * t); g = np.radians(gradi + (k - (quante - 1) / 2) * 52 + caso.uniform(-10, 10)); w = _verso(V(np.sin(g), caso.uniform(-0.10, 0.45), np.cos(g))); d = fondi(d, _foglia(p, q, w, (0, 1, 0), caso.uniform(0.55, 0.80), caso.uniform(0.085, 0.11)), 0.015)
        return d
    lontano = np.linalg.norm(p - b, axis=1); return solo(p, lontano < 1.25, qui, np.maximum(lontano - 1.0, 0.1))


def _germoglio(p, x, z, alto, r, gradi, seme):
    """Un germoglio appena uscito: un cono fatto di guaine, una dentro l'altra."""
    g = np.radians(gradi); A = _verso(V(np.sin(g) * 0.25, 1, np.cos(g) * 0.25)); q = p - V(x, -0.10, z); h = q @ A; w = q - h[:, None] * A; rr = np.linalg.norm(w, axis=1); o = np.arctan2(w[:, 0], w[:, 2]); k = np.clip(h / alto, 0, 1); s = h / 0.19 + o / (2 * np.pi) * 1.0 + seme
    return np.maximum((rr - r * (1 - k ** 1.6) - 0.028 * (1 - (s - gradini(s, 0.22)))) * 0.8, h - alto)


def canne_pietra(p):
    d = np.full(len(p), 9.0)
    for k, c in enumerate(CANNE):
        B, A = _asse_canna(c); q = p - B; h = q @ A; rr = np.linalg.norm(q - h[:, None] * A, axis=1); fuori = np.maximum(rr - c["r"] * 1.22, h - c["alto"] - 1.0); d = fondi(d, solo(p, fuori < 0.18, lambda x: _canna(x, c, 11 + 7 * k), np.maximum(fuori, 0.12)), 0.018)
    for c, h, g, seme in ((3, 5.36, -58, 1), (4, 4.22, 250, 2), (2, 4.68, 120, 3)):
        d = fondi(d, _rametto(p, CANNE[c], h, g, seme), 0.02)
    for x, z, a, r, g, s in ((1.30, 0.86, 0.95, 0.17, 60, 0.2), (0.98, 1.22, 0.60, 0.13, 30, 0.6), (-1.30, 0.62, 0.72, 0.15, -70, 0.4), (-0.92, -1.36, 0.85, 0.16, 215, 0.1)):
        d = fondi(d, solo(p, (np.abs(p[:, 0] - x) < 0.6) & (np.abs(p[:, 2] - z) < 0.6) & (p[:, 1] < 1.3), lambda q: _germoglio(q, x, z, a, r, g, s), 0.2), 0.02)
    return d


def canne(p):
    return materie(np.maximum(canne_pietra(p), -p[:, 1] - 0.7), (np.maximum(massi(p, 19, 0.80, 1.30, 4, 0.36, 5), -p[:, 1] - 0.7), "rupe"))


CANNE_SCATOLA = ((-2.8, -0.75, -2.8), (2.8, 7.9, 2.6))


def _canne():
    pietra = lambda p: (np.maximum(canne_pietra(p), -p[:, 1] - 0.7), None); sfina = lambda t: 1 - 0.45 * liscio(0.85, 1.0, t); logora = lambda dove: lambda t: 1 - sum(0.52 * liscio(0.16, 0.0, np.abs(t - x)) for x in dove)
    # due funi che stringono il fascio, e gli stracci nelle bocche
    pezzi = []; carte = []
    for quota_, giri, r, da, tagli, seme in ((1.16, 2.3, 0.085, 35.0, (0.0, 0.40, 0.72, 1.0), 3), (3.44, 1.7, 0.070, -30.0, (0.0, 0.52, 1.0), 8)):
        via, fuori = attorno(pietra, lambda g: quota_ + 0.08 * np.sin(6.283 * g + seme) + 0.12 * g, giri, 10.0, r, da=da, liscia=16, fuori=2.0); n = len(via)
        for k in range(len(tagli) - 1):
            q = via[int(tagli[k] * (n - 1)):int(tagli[k + 1] * (n - 1)) + 1]; x = corda(q, r, 0.23, pietra, grossa=logora([e for e, vero in ((0, k > 0), (1, k < len(tagli) - 2)) if vero]))
            x = unisci6(x, *[sfilacci(q[i], _verso(q[i] - q[i - (1 if i else -1)]), 4, 0.34, seme * 10 + k + (3 if i else 0), 1.2) for i in (0, -1)]); g = np.degrees(np.arctan2(q[len(q) // 2][0], q[len(q) // 2][2])); pezzi.append(dict(forma=x, tempo=1, verso=g, quanto=1.75, gradi=(-25, 25)))
        for t_ in np.linspace(0.05, 0.95, 5 if giri < 2 else 7):
            i = int(t_ * (n - 1)); v = _verso(fuori[i] * V(1, 0, 1)); carte.append(dict(da=via[i] + v * 0.07 - V(0, 0.03, 0), fuori=v, largo=0.16 + 0.05 * ((i * 7) % 3), lungo=0.45 + 0.10 * ((i * 5) % 4), tempo=1))
    for k, seme in CANNE_TAPPATE.items():
        c = CANNE[k]; dove, F = _dalla_canna(c, c["bocca"], c["guarda"], c["r"] * 0.86); pezzi.append(dict(forma=straccio(dove, F, c["r"] * 0.66, seme), tempo=1, verso=c["guarda"], quanto=2.3 + 0.1 * (seme % 4), gradi=(20, 150)))
    dentro = lambda k, quanto=1.24: (lambda p: quanto * CANNE[k]["r"] - np.linalg.norm((p - _asse_canna(CANNE[k])[0]) - ((p - _asse_canna(CANNE[k])[0]) @ _asse_canna(CANNE[k])[1])[:, None] * _asse_canna(CANNE[k])[1], axis=1))
    def di_canna(k, taglio):                                                 # la rottura riguarda una canna sola: le altre non si toccano
        s, v = taglio; solo_ = dentro(k); return (lambda p: np.minimum(s(p), solo_(p))), v, s
    su = lambda k, h, seme, storto=0.35: di_canna(k, piano_rotto(_dalla_canna(CANNE[k], h, 0, 0)[0], _asse_canna(CANNE[k])[1] + V(np.sin(seme), 0, np.cos(seme)) * storto, seme, 0.20))
    asse = [_asse_canna(c) for c in CANNE]; luci = [(0.0, y, 0.56, 0.085) for y in np.linspace(1.15, 3.35, 9)]
    for k, c in enumerate(CANNE[1:], 1):
        luci += [tuple(asse[k][0] + asse[k][1] * h) + (0.36 * c["r"] ** 2,) for h in [c["bocca"]] + [c["fori"][len(c["fori"]) // 2], c["alto"] - 0.45]]
    def conta(p):
        q = np.full(len(p), 0.0); fuori = np.full(len(p), 9.0)
        for k, c in enumerate(CANNE):
            B, A = asse[k]; w = p - B; h = w @ A; rr = np.linalg.norm(w - h[:, None] * A, axis=1) / c["r"]; fuori = np.minimum(fuori, rr); q = np.maximum(q, (rr < 1.3) * (4.0 * liscio(0.9, 0.3, np.abs(h - c["alto"])) + (0 if c["bocca"] is None else 5.0 * liscio(1.0, 0.6, np.abs(h - c["bocca"] - 0.2)))))
        return (0.9 + q) * (0.25 + 0.75 * liscio(0.66, 0.86, fuori)) * (0.03 + 0.97 * liscio(-0.22, 0.0, p[:, 1]))
    return dict(
        f=canne, scatola=CANNE_SCATOLA, passo=0.022, triangoli=10800, terra=lambda p: materie(massi(p, 19, 0.80, 1.30, 4, 0.36, 5)), altezza=6.9, importa=conta, note=[[c["x"], c["z"], float(a[0] / a[1]), float(a[2] / a[1]), c["r"]] for c, (_, a) in zip(CANNE, asse)],
        rotture=[dict(taglio=di_canna(0, conca((-0.34, 2.60, 0.80), (-0.72, 0.03, 0.69), 0.27, 0.72, 0.30, 11)), tempo=2, verso=-32, quanto=1.75), dict(taglio=su(2, 3.80, 12), tempo=2, verso=118, quanto=2.0, gradi=(75, 100)),
                 dict(taglio=su(3, 4.05, 13, 0.25), tempo=3, sospeso=0.42, verso=158, quanto=2.1, gradi=(80, 100)),
                 dict(taglio=di_canna(0, conca((0.36, 1.95, 0.80), (0.74, 0.0, 0.67), 0.26, 0.62, 0.30, 14)), tempo=4, verso=33, quanto=1.8), dict(taglio=su(2, 2.42, 15), tempo=4, verso=88, quanto=1.9, gradi=(75, 100)), dict(taglio=su(4, 2.95, 16), tempo=4, verso=-96, quanto=2.0, gradi=(75, 100))],
        aggiunte=pezzi, carte=carte,
        cuore=cristalli([((0.0, 2.10, 0.60), (0.04, 1, 0.05), 0.92, 0.155, 5), ((0.09, 1.72, 0.66), (0.26, 1, 0.10), 0.46, 0.105, 2), ((-0.09, 2.52, 0.60), (-0.22, 1, 0.06), 0.46, 0.095, 2), ((0.05, 2.80, 0.55), (0.18, 1, -0.10), 0.32, 0.072, 1), ((-0.07, 1.45, 0.58), (-0.3, 1, 0.0), 0.28, 0.070, 1)], 33), centro=(0.0, 2.10, 0.60),
        fonti=luci, luce=(0.0, 2.1, 1.15))


# ------------------------------------------------------------------ la giada marcia
def _giada_mezzi(y):
    q = (-0.8, 0.5, 2.5, 4.4, 5.4, 6.4); return lungo(y, q, (0.99, 0.98, 0.94, 0.87, 0.84, 0.82)), lungo(y, q, (0.68, 0.67, 0.64, 0.59, 0.56, 0.52))


def _nuvole(u, v, passo=0.72):
    """Il fregio di nuvole: ricci a spirale, uno in su e uno in giù, legati da una voluta che corre. `v` da -0,42 a 0,42. Rende quanto sporge (0-1)."""
    k = np.round(u / passo); s = np.where(k % 2 == 0, 1.0, -1.0); a = (u - k * passo) * s; b = v * s; dx, dy = a + 0.03, b - 0.10; rho = np.hypot(dx, dy); th = np.arctan2(dy, dx) / (2 * np.pi)
    q = (rho - 0.030) / 0.098 - th; riga = np.abs(q - np.round(q)) * 0.098; riccio = liscio(0.036, 0.020, riga) * liscio(0.265, 0.235, rho); gobba = liscio(0.050, 0.028, rho)
    onda = -0.235 + 0.075 * np.cos(2 * np.pi * (a + 0.06) / passo) + 0.05 * np.sin(4 * np.pi * a / passo); coda = np.maximum(liscio(0.040, 0.022, np.abs(b - onda)), liscio(0.034, 0.018, np.abs(b - onda - 0.095)) * liscio(0.10, 0.22, np.abs(a)))
    return np.maximum(np.maximum(riccio, gobba), coda * (rho > 0.24))


def _marcio(p):
    """Dove la giada è marcia (0-1): tutta la parte destra, con un orlo che sale e scende."""
    return liscio(0.02, 0.50, p[:, 0] + 0.22 * np.sin(p[:, 1] * 1.35 + 0.4) + 0.55 * (rumore(p, 1.25, 51) - 0.5) - 0.10 * liscio(5.0, 3.5, p[:, 1]))


_MORSI = (((1.16, 1.30, 0.20), (0.50, 0.42, 0.62)), ((1.24, 2.42, -0.05), (0.92, 0.66, 1.05)), ((1.12, 3.72, 0.30), (0.52, 0.44, 0.66)), ((1.16, 4.78, -0.10), (0.92, 0.56, 1.00)), ((0.70, 5.98, 0.05), (0.46, 0.50, 0.80)), ((1.10, 0.35, -0.55), (0.40, 0.45, 0.42)))


def _giada_nuda(p):
    x, y, z = p.T; hx, hz = _giada_mezzi(y); r = 0.15; qx, qz = np.abs(x) - hx + r + 0.035 * (z / hz) ** 2, np.abs(z) - hz + r + 0.030 * (x / hx) ** 2; d = np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - r
    punta = np.maximum((y - 6.38 + 1.02 * np.abs(x - 0.05)) * 0.70, (y - 6.62 + 0.62 * np.abs(z)) * 0.85); d = -fondi(-d, -punta, 0.07)
    # il filetto che segue l'orlo della punta, la luna in rilievo, il fregio di nuvole fra due cordoni, la fascia in basso
    davanti = np.abs(z) > hz - 0.14; orlo = np.where(davanti, (6.38 - y) * 0.70 - 1.02 * np.abs(x - 0.05) * 0.70, 9.0); luna = np.hypot(x - 0.02, y - 4.86); ri = liscio(0.040, 0.022, np.abs(orlo - 0.17)) * (y > 4.45) + davanti * (liscio(0.042, 0.024, np.abs(luna - 0.265)) + liscio(0.085, 0.060, luna))
    u = np.arctan2(x / hx, z / hz) * 0.82; v = y - 3.52; ri = np.maximum(ri, _nuvole(u, v) * (np.abs(v) < 0.44)); ri = np.maximum(ri, liscio(0.050, 0.028, np.abs(np.abs(v) - 0.50))); ri = np.maximum(ri, liscio(0.045, 0.025, np.abs(np.abs(y - 0.92) - 0.11)))
    return d - 0.042 * np.clip(ri, 0, 1)


def giada_marcia_pietra(p):
    d = _giada_nuda(p); m = _marcio(p); x, y, z = p.T
    for c, r in _MORSI:                                                    # mangiata: grandi morsi tondi, uno sopra l'altro
        d = togli(d, (ellissoide(p, c, r) + 0.16 * (rumore(p, 3.1, 52) - 0.5)) * 0.9, 0.05)
    # e dentro, un favo: buchi fondi con le pareti sottili, grossi in mezzo e piccoli verso la giada sana
    celle_ = scheggiata(p + 0.10 * (rumore(p, 2.0, 53) - 0.5)[:, None], (0.36, 0.30, 0.36), 54, 0.46); piccole = scheggiata(p, (0.17, 0.15, 0.17), 55, 0.50); d = d + 0.27 * m * liscio(0.18, 0.95, celle_) + 0.055 * liscio(0.08, 0.35, m) * liscio(0.9, 0.5, m) * liscio(0.3, 1.0, piccole) - 0.02 * m
    d = d + 0.012 * (rumore(p, 5.0, 56) - 0.5) * m + 0.004 * (rumore(p, 2.2, 57) - 0.5)
    # le colature: la giada che si scioglie e riga la faccia sana
    for x0, y0, lu, r in ((-0.06, 2.86, 0.95, 0.040), (0.10, 3.00, 0.60, 0.046), (0.30, 2.70, 1.15, 0.044), (-0.30, 2.94, 0.42, 0.034), (-0.66, 2.92, 0.62, 0.036)):
        q = p - np.stack([y * 0 + x0 + 0.03 * np.sin(y * 5 + x0 * 9), y * 0, _giada_mezzi(y)[1] - 0.012], 1); k = np.clip((y0 - y) / lu, 0, 1); d = fondi(d, np.where(z > 0, np.maximum(np.hypot(q[:, 0], q[:, 2]) - r * (0.75 + 0.55 * k ** 2), np.abs(y - y0 + lu / 2) - lu / 2), 9.0), 0.020); d = fondi(d, ellissoide(p, (x0 + 0.03 * np.sin((y0 - lu) * 5 + x0 * 9), y0 - lu, float(_giada_mezzi(np.array([y0 - lu]))[1][0]) + 0.005), (r * 1.65, r * 2.4, r * 1.5)), 0.015)
    # la gola: una crepa a zig-zag dalla fascia in basso fino alle nuvole
    storta = 0.02 + 0.13 * (np.abs(((y * 0.62 + 0.1) % 1.0) - 0.5) * 4 - 1) + 0.05 * (rumore(np.stack([y * 0, y, y * 0], 1), 4.0, 58) - 0.5); w = lungo(y, (0.3, 0.7, 1.4, 2.3, 3.2, 4.0, 4.5), (-0.06, 0.03, 0.10, 0.15, 0.12, 0.06, -0.05)) + 0.05 * (rumore(p, 5.0, 59) - 0.5)
    d = togli(d, np.maximum(np.maximum(np.abs(x - storta) - w, -z), y - 4.5), 0.015); return togli(d, ellissoide(p, (0.02, 2.25, -0.02), (0.50, 1.75, 0.40)) + 0.10 * (rumore(p, 3.0, 60) - 0.5), 0.04)


# le mensole di funghi: da che parte (gradi), a che altezza, quanto sono larghe, quanto pendono
MENSOLE = ((58, 0.86, 0.52, 7), (84, 1.12, 0.36, 4), (40, 1.18, 0.26, 6), (70, 1.72, 0.62, 9), (104, 1.92, 0.44, 5), (48, 2.02, 0.30, 7), (72, 3.10, 0.70, 7), (44, 3.30, 0.34, 6), (104, 3.42, 0.46, 4), (60, 3.66, 0.30, 9), (132, 2.86, 0.40, 7), (78, 4.18, 0.56, 9), (108, 4.02, 0.36, 5), (146, 1.36, 0.46, 8), (88, 5.36, 0.40, 8), (62, 5.22, 0.24, 6))
_MENSOLE_FATTE = []


def _funghi(p):
    if not _MENSOLE_FATTE:                                                 # attaccate alla pelle vera, dovunque sia arrivato il morso
        for g, y, R, pe in MENSOLE:
            a = np.radians(g); u = V(np.sin(a), 0, np.cos(a)); q = tocca(lambda w: (giada_marcia_pietra(w),), u * 2.0 + V(0, y, 0), -u, 1.9); _MENSOLE_FATTE.append((q - u * 0.04, u, R, np.radians(pe)))
    d = np.full(len(p), 9.0)
    for k, (c, u, R, pe) in enumerate(_MENSOLE_FATTE):
        def uno(q):
            w = q - c; f = w @ u; l = w[:, 0] * u[2] - w[:, 2] * u[0]; h = w[:, 1] + np.tan(pe) * f - 0.03 * R; g = np.arctan2(l, f); rho = np.hypot(f * 0.92, l); orlo = R * (1 + 0.07 * np.sin(g * 5 + k) + 0.04 * np.sin(g * 11 + 2 * k)); e = rho / orlo
            cima = 0.10 * R * (1 - e * e) + 0.014 * np.cos(rho * 2 * np.pi / 0.085) * liscio(0.05, 0.12, rho); spesso = 0.055 + 0.60 * R * np.clip(1 - e, 0, 1) ** 1.6            # sopra a cerchi, sotto grossa dove si attacca
            return np.maximum(np.maximum(rho - orlo, h - cima), cima - spesso - h) * 0.75
        lontano = np.linalg.norm(p - c, axis=1) - R * 1.15; d = fondi(d, solo(p, lontano < 0.15, uno, np.maximum(lontano, 0.10)), 0.012)
    return d


def giada_marcia(p):
    return materie(np.maximum(giada_marcia_pietra(p), -p[:, 1] - 0.7), (np.maximum(massi(p, 41, 0.86, 1.34, 4, 0.40, 4), -p[:, 1] - 0.7), "rupe"), (np.maximum(_funghi(p), -p[:, 1] - 0.6), "coccio"))


GIADA_MARCIA_SCATOLA = ((-2.0, -0.75, -2.0), (2.2, 6.75, 2.2))


def _giada_marcia():
    pietra = lambda p: (np.maximum(giada_marcia_pietra(p), -p[:, 1] - 0.7), None); davanti = lambda x, y: tocca(lambda p: (_giada_nuda(p),), (x, y, 1.6), (0, 0, -1), 1.6)
    storta = lambda y: 0.02 + 0.13 * (abs(((y * 0.62 + 0.1) % 1.0) - 0.5) * 4 - 1)
    # le graffe d'oro: dove la giada si è spaccata qualcuno l'ha ricucita, con le code di rondine che si usano per le pietre dei templi: piatte, larghe ai capi, strette sulla crepa, un chiodo per
    # parte. Una ha già ceduto: ne resta mezza, storta in fuori
    pezzi = []; chiodo = [(0.0, 0.0), (0.050, 0.0), (0.050, 0.012), (0.034, 0.030), (0.0, 0.036)]; su_ = V(0, 0, 1)
    for k, (y, mezza, storto, largo) in enumerate(((0.64, 0.33, 0.03, 0.25), (1.12, 0.37, -0.05, 0.27), (1.62, 0.35, 0.05, 0.25), (2.14, 0.40, -0.03, 0.29), (2.66, 0.36, 0.04, 0.26), (4.12, 0.31, -0.04, 0.24))):
        x = storta(y); u = np.array([-1.0, -0.72, -0.36, 0.0, 0.36, 0.72, 1.0]); punti = [davanti(x + mezza * e * (0.90 if e > 0 else 1.0), y + storto * e) + su_ * 0.014 for e in u]; larghi = largo * (0.36 + 0.64 * np.abs(u) ** 1.15); n = [V(0.10 * e, 0, 1) for e in u]
        for i in range(1, 6):                                               # tesa: scavalca i solchi
            punti[i][2] = max(punti[i][2], (punti[i - 1][2] + punti[i + 1][2]) / 2)
        if k == 3:                                                          # quella rotta
            punti, n, larghi = punti[:3] + [punti[3] + V(-0.02, 0.03, 0.09), punti[3] + V(0.04, 0.07, 0.21)], n[:3] + [V(-0.7, 0.1, 1), V(-1.0, 0.2, 0.7)], np.r_[larghi[:3], largo * 0.36, largo * 0.30]
        barra = nastro_duro(punti, n, larghi, 0.050, pietra); teste = [tornito(chiodo, 8, q + su_ * 0.020, verso_y((0, 0, 1))) for q in ([punti[0] * 0.75 + punti[1] * 0.25, punti[-1] * 0.75 + punti[-2] * 0.25] if k != 3 else [punti[0] * 0.75 + punti[1] * 0.25])]
        pezzi.append(dict(forma=unisci6(barra, *teste)[:5], tempo=1, verso=-28 + 13 * k, quanto=1.85 + 0.14 * ((k * 2) % 3), gradi=(60, 125)))
    def conta(p):
        m = _marcio(p); nuvole = liscio(0.62, 0.50, np.abs(p[:, 1] - 3.52)) * liscio(0.05, -0.05, _giada_nuda(p) - 0.02 + 9 * (m > 0.6)); fu = liscio(0.06, 0.0, _funghi(p)); dentro = liscio(-0.10, -0.25, _giada_nuda(p)) * liscio(0.5, 0.2, m)
        return (0.7 + 3.2 * nuvole + 1.6 * m + 1.2 * fu + 2.0 * liscio(4.45, 4.7, p[:, 1])) * (1 - 0.7 * dentro) * (0.03 + 0.97 * liscio(-0.22, 0.0, p[:, 1]))
    return dict(
        f=giada_marcia, scatola=GIADA_MARCIA_SCATOLA, passo=0.022, triangoli=12500, morsi=[[list(c) + [0.0], list(r) + [0.0]] for c, r in _MORSI], terra=lambda p: (massi(p, 41, 0.86, 1.34, 4, 0.40, 4), None), altezza=6.4, importa=conta,
        rotture=[dict(taglio=conca((0.46, 2.72, 0.52), (0.50, 0.05, 0.86), 0.32, 0.40, 0.34, 61), tempo=2, verso=36, quanto=1.70), dict(taglio=conca((0.46, 1.62, 0.50), (0.55, -0.02, 0.83), 0.32, 0.34, 0.34, 62), tempo=2, verso=66, quanto=1.75),
                 dict(taglio=piano_rotto((0, 4.52, 0.0), (-0.16, 1, 0.10), 63), tempo=3, sospeso=0.40, verso=-128, quanto=1.95, gradi=(80, 115)),
                 dict(taglio=conca((-0.44, 2.62, 0.52), (-0.50, 0.05, 0.86), 0.32, 0.46, 0.34, 64), tempo=4, verso=-40, quanto=1.70), dict(taglio=conca((-0.46, 1.45, 0.50), (-0.52, -0.05, 0.85), 0.32, 0.38, 0.34, 65), tempo=4, verso=-18, quanto=1.80)],
        aggiunte=pezzi, carte=[],
        cuore=cristalli([((0.02, 2.15, 0.02), (0.06, 1, 0.04), 0.88, 0.185, 5), ((0.14, 1.78, 0.10), (0.36, 1, 0.20), 0.46, 0.125, 2), ((-0.12, 2.52, 0.03), (-0.30, 1, 0.10), 0.46, 0.115, 2), ((0.08, 2.78, -0.02), (0.26, 1, -0.1), 0.32, 0.085, 1), ((-0.08, 1.55, 0.02), (-0.4, 1, -0.1), 0.28, 0.080, 1)], 63), centro=(0.02, 2.15, 0.02),
        fonti=[(0.02, y, 0.03, 0.125) for y in np.linspace(1.35, 2.95, 8)], luce=(0.05, 2.2, 0.85))
