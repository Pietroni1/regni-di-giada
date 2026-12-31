"""La Serra dei Fiori di Vetro (Giardino della Luna Sommersa), più il cancello da cui si entra e la coppa del Ritorno. Come si lancia: vedi sale_giardino.py.

L'idea: nella Serra è morto tutto. Il Custode ha rifatto ogni fiore di vetro soffiato, uno per uno; l'ultimo vero se l'è messo sotto la campana che porta al posto della testa, e il piedistallo da
cui l'ha presa è rimasto vuoto in mezzo all'aiuola, coi fiori di vetro che lo guardano. Il ferro della serra è fatto a rami. Quello che è bianco e blu l'ha dipinto lui, e quando si rompe lo salda con
l'oro (pelle giardino_cobalto.png, con le UV vere: u gira attorno, v sale dal piede all'orlo)."""
from sale_giardino_attrezzi import *  # noqa: F401,F403
from sale_giardino_attrezzi import _giro  # noqa: F401

ROSA, LILLA, ACQUA, AMBRA, VERDE = 0.1, 0.3, 0.5, 0.7, 0.9      # le tinte del vetro (UV2.x)


# ------------------------------------------------------------------ gli attrezzi
def tornio(P, prof, lati, m, piega=0.95, dove=(0, 0, 0), misura=1.0, gira=None, giri=1.0, caso=0.5, vera=1.0, v=None, spigolo=0.5, storta=None):
    """Come `_giro`, ma con la cucitura e le UV: u gira attorno (`giri` volte il disegno), v sale lungo il profilo da 0 a 1 (o i valori di `v`)."""
    prof = np.asarray(prof, float) * misura; k = len(prof); n = lati + 1; g = np.arange(n) * 2 * np.pi / lati; p = np.stack([prof[:, None, 0] * np.cos(g), np.broadcast_to(prof[:, None, 1], (k, n)), prof[:, None, 0] * np.sin(g)], 2).reshape(-1, 3)
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(prof, axis=0), axis=1))]); vv = l / l[-1] if v is None else np.asarray(v, float); t = np.gradient(prof, axis=0); A, J = np.tile(g, k), np.repeat(np.arange(k), n)
    nn = np.stack([np.repeat(t[:, 1], n) * np.cos(A), -np.repeat(t[:, 0], n), np.repeat(t[:, 1], n) * np.sin(A)], 1); a = (np.arange(k - 1)[:, None] * n + np.arange(lati)[None]).reshape(-1); f = np.concatenate([np.stack([a, a + n + 1, a + 1], 1), np.stack([a, a + n, a + n + 1], 1)])
    if storta is not None:
        p = storta(p, A, J)
    q = p[f]; f = f[np.linalg.norm(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]), axis=1) > 1e-10]
    if gira is not None:
        p, nn = p @ gira.T, nn @ gira.T
    piega = np.asarray(piega, float); return P.rete(p + V(*dove), nn, m, f, np.repeat(piega, n) if piega.ndim else piega, 0.0, np.repeat(np.asarray(spigolo, float), n) if np.ndim(spigolo) else spigolo, np.stack([A / (2 * np.pi) * giri + caso * 7.3, 1 - vv[J]], 1), caso, vera)


def petalo(P, base, verso, su, lungo, largo, tinta, coppa=0.35, piegato=0.5, righe=4, colonne=3, punta=0.0, m=VETRO, piega=(0.45, 1.0), largo_dove=0.10):
    """Un petalo, o una foglia: un foglio curvo. `verso`: dove punta; `su`: la parte di dentro; `coppa`: quanto i fianchi si alzano; `piegato`: di quanti radianti gira verso il dentro andando verso la punta."""
    v = V(*verso); v = v / np.linalg.norm(v); s = V(*su); s = s - v * (s @ v); s = s / max(np.linalg.norm(s), 1e-6); t = np.cross(v, s); a = np.linspace(0, 1, righe + 1); b = np.linspace(-1, 1, colonne + 1); w = largo * 0.5 * np.sin(np.pi * np.clip(a * (0.90 - 0.0 * punta) + largo_dove, 0, 1)) ** (0.7 + 0.6 * punta)
    f_ = piegato * a; mezzo = (f_[1:] + f_[:-1]) / 2; passo = lungo / righe; c = np.concatenate([[V(0, 0, 0)], np.cumsum((v * np.cos(mezzo)[:, None] + s * np.sin(mezzo)[:, None]) * passo, 0)]); alza = -v * np.sin(f_)[:, None] + s * np.cos(f_)[:, None]
    p = (V(*base) + c)[:, None] + t * (w[:, None] * b)[..., None] + alza[:, None] * (coppa * w[:, None] * b * b)[..., None]; n = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0)); n = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    k = colonne + 1; i = (np.arange(righe)[:, None] * k + np.arange(colonne)[None]).reshape(-1); f = np.concatenate([np.stack([i, i + 1, i + k + 1], 1), np.stack([i, i + k + 1, i + k], 1)]); orlo = np.maximum(np.abs(b)[None] ** 3, a[:, None] ** 6)
    return P.rete(p.reshape(-1, 3), n.reshape(-1, 3), m, f, np.repeat(piega[0] + (piega[1] - piega[0]) * a ** 0.7, k), 0.0, (0.45 + 0.5 * orlo).reshape(-1), np.stack([np.tile((b + 1) / 2, righe + 1), np.repeat(a, k)], 1), tinta, 1.0)


def _assi(verso):
    v = V(*verso); v = v / np.linalg.norm(v); u = np.cross(v, V(0.31, 0.2, 0.93)); u /= np.linalg.norm(u); return v, u, np.cross(v, u)


def pallina(P, c, r, tinta, m=VETRO, lati=6):
    t = np.linspace(0, np.pi, 5); return tornio(P, np.stack([np.sin(t) * r, -np.cos(t) * r], 1), lati, m, [0.7, 0.9, 1, 1, 1], c, caso=tinta)


FINE = True                                     # i fiori piccoli degli scaffali si fanno con meno facce


def peonia(P, o, verso, r, tinta, seme=0):
    """Di vetro, aperta a metà: tre giri di petali."""
    v, u, w = _assi(verso); caso = np.random.default_rng(seme)
    for giro_, (k, apre, l, dentro) in enumerate(((7, 1.05, 1.00, 0.95), (6, 0.66, 0.84, 1.00), (4, 0.28, 0.66, 0.85)) if FINE else ((6, 0.95, 1.00, 0.95), (4, 0.45, 0.80, 0.90))):
        for i in range(k):
            g = (i + 0.5 * giro_) * 2 * np.pi / k + caso.normal(0, 0.05); e = np.cos(g) * u + np.sin(g) * w; a = apre + caso.normal(0, 0.05); petalo(P, V(*o) + e * r * 0.07, v * np.cos(a) + e * np.sin(a), v * np.sin(a) - e * np.cos(a), r * l, r * (1.02 if giro_ < 2 else 0.80), tinta, 0.42, dentro, (4 if giro_ < 2 else 3) if FINE else 2, 3 if giro_ < 2 and FINE else 2)
    return pallina(P, V(*o) + v * r * 0.22, r * 0.13, AMBRA)


def giglio(P, o, verso, r, tinta, seme=0):
    """Una tromba con sei punte che si rovesciano, e i pistilli."""
    v, u, w = _assi(verso)
    for i in range(6):
        g = i * np.pi / 3 + seme; e = np.cos(g) * u + np.sin(g) * w; a = 0.36 + 0.10 * (i % 2); petalo(P, V(*o) + e * r * 0.05, v * np.cos(a) + e * np.sin(a), v * np.sin(a) - e * np.cos(a), r * 1.55, r * 0.56, tinta, 0.30, -1.45, 5 if FINE else 3, 2, 1.0, largo_dove=0.06)
    for i in range(4 if FINE else 0):
        g = i * np.pi / 2 + 0.4; e = np.cos(g) * u + np.sin(g) * w; q = V(*o) + v * r * 1.05 + e * r * 0.20; P.filo([V(*o) + v * r * 0.1, q], [r * 0.020, r * 0.014], VETRO, 3, 1, 0.9, 0.0, 0.7); pallina(P, q, r * 0.055, AMBRA, lati=4)
    return P


def campanula(P, o, verso, r, tinta, seme=0):
    """Una campanella a testa in giù, con l'orlo a cinque lobi e la goccia accesa dentro. `o` è dove si attacca."""
    v, u, w = _assi(verso); G = np.stack([u, v, np.cross(u, v)], 1); prof = [(0.03, 0.0), (0.24, 0.06), (0.36, 0.26), (0.38, 0.52), (0.46, 0.78), (0.66, 1.00)]; lobi = np.array((0, 0, 0.02, 0.05, 0.10, 0.20))
    tornio(P, prof, 15 if FINE else 10, VETRO, (0.55, 0.7, 0.8, 0.9, 1, 1), o, r, G, caso=tinta, spigolo=(0.5, 0.5, 0.5, 0.5, 0.6, 1.0), storta=lambda p, A, J: p * (1 + V(1, 0, 1) * (lobi[J] * np.cos(A * 5 + seme))[:, None]) + V(0, 1, 0) * (r * lobi[J] * 0.5 * np.cos(A * 5 + seme))[:, None])
    return pallina(P, V(*o) + v * r * 0.62, r * 0.15, AMBRA)


def soffione(P, o, r, tinta, seme=0, quanti=26):
    """Un soffione che non volerà mai via."""
    pallina(P, o, r * 0.16, AMBRA)
    for i in range(quanti):
        y = 1 - 2 * (i + 0.5) / quanti; g = i * 2.39996 + seme; e = V(np.sqrt(1 - y * y) * np.cos(g), y, np.sqrt(1 - y * y) * np.sin(g)); q = V(*o) + e * r; P.filo([V(*o) + e * r * 0.14, q], [r * 0.016, r * 0.010], VETRO, 3, 1, 0.9, 0.0, 0.8); a, b, c = _assi(e)
        k = 5; h = np.arange(k) * 2 * np.pi / k + i; p = np.concatenate([[q], q + a * r * 0.13 + (b * np.cos(h)[:, None] + c * np.sin(h)[:, None]) * r * 0.19]); P.rete(p, np.tile(a, (k + 1, 1)), VETRO, [(0, 1 + j, 1 + (j + 1) % k) for j in range(k)], [0.7] + [1.0] * k, 0.0, [0.5] + [1.0] * k, None, tinta, 1.0)
    return P


FIORI = (peonia, giglio, campanula, soffione)


def fiore(P, piede, testa, r, quale, tinta, seme=0, guarda=None, foglie_=2):
    """Un fiore intero: lo stelo che si piega, le foglie, la corolla (che guarda `guarda`, se c'è)."""
    a, b = V(*piede), V(*testa); caso = np.random.default_rng(seme); l = np.linalg.norm(b - a); lato = np.cross((b - a) / l, caso.normal(0, 1, 3)); lato /= np.linalg.norm(lato); m1 = a + (b - a) * 0.40 + lato * l * 0.09 + V(0, l * 0.06, 0); m2 = a + (b - a) * 0.80 + lato * l * 0.02 + V(0, l * 0.08, 0)
    P.filo([a, m1, m2, b], [0.020 + 0.008 * l, 0.017 + 0.005 * l, 0.014, 0.013], VETRO, 5 if FINE else 3, 3 if FINE else 1, 0.8, 0.0, 0.6); P.q[-1][4][:, 0] = VERDE; verso = (b - m2) if guarda is None else (V(*guarda) - b); verso = verso / np.linalg.norm(verso)
    for i in range(foglie_):
        t = 0.12 + 0.20 * i; g = caso.random() * 6.283 if i == 0 else g + 2.6; e = V(np.cos(g), 0, np.sin(g)); q = a + (m1 - a) * t / 0.4; petalo(P, q, e * 0.55 + V(0, 0.85, 0), -e + V(0, 0.4, 0), l * caso.uniform(0.34, 0.46), 0.05 + 0.055 * l, VERDE, 0.5, -1.25, 5 if FINE else 3, 2 if FINE else 1, 1.0, largo_dove=0.12)
    if quale == 3:
        return soffione(P, b, r, tinta, seme)
    if quale == 2:                                                                                                                 # la campanula pende: il gambo gira ancora un poco
        e = V(verso[0], 0, verso[2]); e = e / max(np.linalg.norm(e), 0.01); q = b + e * r * 0.55 + V(0, r * 0.25, 0); P.filo([b, b + e * r * 0.3 + V(0, r * 0.35, 0), q], [0.013, 0.011, 0.010], VETRO, 4, 2, 0.8); P.q[-1][4][:, 0] = VERDE; return campanula(P, q, V(0, -1, 0) + e * 0.35, r * 1.15, tinta, seme)
    return FIORI[quale](P, b, verso, r, tinta, seme)


VASI = {                                                                                                                           # profili: raggio, quota (alti uno)
    "spalle": [(0.0, 0.0), (0.19, 0.0), (0.21, 0.03), (0.25, 0.25), (0.35, 0.56), (0.39, 0.74), (0.33, 0.87), (0.16, 0.935), (0.145, 0.965), (0.18, 1.0), (0.12, 0.97)],
    "zenzero": [(0.0, 0.0), (0.24, 0.0), (0.27, 0.05), (0.40, 0.30), (0.42, 0.50), (0.30, 0.70), (0.26, 0.735), (0.33, 0.755), (0.30, 0.85), (0.13, 0.925), (0.055, 0.945), (0.06, 0.985), (0.0, 1.0)],
    "bottiglia": [(0.0, 0.0), (0.17, 0.0), (0.19, 0.03), (0.33, 0.16), (0.35, 0.28), (0.24, 0.43), (0.10, 0.56), (0.065, 0.72), (0.065, 0.90), (0.115, 1.0), (0.07, 0.97)],
    "coccio": [(0.0, 0.0), (0.27, 0.0), (0.29, 0.04), (0.37, 0.60), (0.42, 0.90), (0.48, 0.92), (0.48, 1.0), (0.40, 1.0), (0.36, 0.86), (0.0, 0.84)],
    "scodella": [(0.0, 0.0), (0.20, 0.0), (0.22, 0.12), (0.40, 0.40), (0.52, 0.80), (0.55, 1.0), (0.50, 0.98), (0.30, 0.50), (0.0, 0.34)],
}


def vaso(P, dove, alto, quale, seme=0, lati=12, giri=1.0):
    p = VASI[quale]; piega = [0.45, 0.55] + [0.95] * (len(p) - 3) + [0.45 if quale in ("spalle", "bottiglia", "coccio", "scodella") else 1.0]; l = np.linspace(0.0, 1.0, len(p)); return tornio(P, p, lati, COCCIO, piega, dove, alto, giro(1, seme * 77.0), giri, fract(seme * 0.618), 1.0, l)


def fract(x):
    return x - np.floor(x)


# ------------------------------------------------------------------ la serra: ferro battuto a rami, e i vetri
def _ricciolo(P, da, verso, su, r, spessore=0.022, giri=1.15, m=FERRO):
    """Un ferro che finisce a ricciolo: parte da `da` lungo `verso` e si avvolge verso `su`."""
    v = V(*verso); v = v / np.linalg.norm(v); s = V(*su); s = s - v * (s @ v); s /= np.linalg.norm(s); t = np.linspace(0, 1, 9); g = t * giri * 2 * np.pi; q = r * (1 - 0.72 * t); c = V(*da) + s * r
    return P.filo(c - s * (q * np.cos(g))[:, None] + v * (q * np.sin(g))[:, None], np.linspace(spessore, spessore * 0.55, 9), m, 4, 1, 0.95, 0.0, 0.6)


def _ramo(P, punti, r0, r1, lati=5, giri=2):
    return P.filo(punti, np.linspace(r0, r1, len(punti)), FERRO, lati, giri, 0.95, 0.0, 0.6)


def _foglie_ferro(P, dove, versi, lunga, seme):
    return foglie(P, dove, versi, lunga, 0.44, seme, FERRO, (0.8, 1.0), 0.25, 0.0, tinta=np.full(len(dove), 0.75))


CAMPO = 1.10; ALTO = 5.5                       # mezza larghezza di un'arcata di rami; dove finiscono i muri della serra


def _alberello(P, x, z, caso):
    """Un albero di ferro: il fusto sale e si apre a sesto acuto fino a toccare i suoi vicini."""
    h = 0.92; _ramo(P, [(x, h, z), (x + 0.02, 1.9, z), (x - 0.02, 2.95, z)], 0.075, 0.060, 6)
    for s in (-1, 1):
        _ramo(P, [(x, 2.90, z), (x + s * 0.18, 3.55, z), (x + s * 0.62, 4.35, z), (x + s * CAMPO, 5.28, z)], 0.056, 0.038); _ramo(P, [(x + s * 0.26, 3.72, z), (x + s * 0.22, 4.30, z), (x + s * 0.36, 4.95, z), (x + s * 0.30, 5.46, z)], 0.036, 0.022, 4)
        q = 1.55 + 0.35 * caso.random() + (0.45 if s > 0 else 0.0); _ramo(P, [(x, q, z), (x + s * 0.30, q + 0.42, z), (x + s * 0.72, q + 0.62, z)], 0.040, 0.026, 4); _ricciolo(P, (x + s * 0.72, q + 0.62, z), (s, 0.25, 0), (0, 1, 0), 0.17, 0.028); _ricciolo(P, (x + s * 0.55, 4.24, z), (-s * 0.4, 1, 0), (-s, 0, 0), 0.13, 0.024)
        D = [(x + s * 0.30, q + 0.42, z), (x + s * 0.50, q + 0.54, z), (x + s * 0.22, 3.62, z), (x + s * 0.44, 4.02, z), (x + s * 0.80, 4.68, z), (x + s * 0.30, 4.62, z)]; W = [(s * 0.5, -0.8, 0.25), (s * 0.3, 0.9, 0.2), (s, -0.3, 0.3), (-s * 0.2, 1, 0.3), (s, -0.4, 0.2), (-s, 0.6, 0.2)]; _foglie_ferro(P, D, W, 0.27, int(caso.integers(1, 9999)))


def serra_muro(seme=3):
    """Una campata: lo zoccolo di pietra con la fascia di piastrelle dipinte (nessuna uguale a quella accanto: le ha cambiate una per volta), tre alberi di ferro, la gronda coi riccioli."""
    P = Pezzo(); caso = np.random.default_rng(seme); x = -3.44
    while x < 3.40:                                                                                                                # la pietra
        l = min(caso.uniform(1.0, 1.7), 3.44 - x); l = l if 3.44 - x - l > 0.5 else 3.44 - x; blocco(P, (l / 2 - 0.006, 0.23, 0.17), PIETRA, (x + l / 2, 0.15, -0.20), None, 0.035, int(x * 91) + 500, 0.010, piega=lambda p: 0.55 + 0.45 * liscio(0.0, 0.35, p[:, 1]), caso=caso.random()); x += l
    for i in range(13):                                                                                                            # le piastrelle
        a = -3.38 + i * 0.52; b = a + 0.505; z = -0.075 + caso.normal(0, 0.006); u, v = caso.random(), caso.choice((0.27, 0.225, 0.30)); y0, y1 = 0.385, 0.80; t = caso.normal(0, 0.006, 4); P.rete([(a, y0, z + t[0]), (b, y0, z + t[1]), (b, y1, z + t[2]), (a, y1, z + t[3])], np.tile(V(0, 0, 1) + caso.normal(0, 0.05, 3), (4, 1)), COCCIO, [(0, 1, 2), (0, 2, 3)], (0.70, 0.70, 0.86, 0.86), 0.0, 0.5, [(u, 1 - v), (u + 0.42, 1 - v), (u + 0.42, 0.58 - v), (u, 0.58 - v)], caso.random(), 1.0)
    P.rete([(-3.44, 0.37, -0.10), (3.44, 0.37, -0.10), (3.44, 0.82, -0.10), (-3.44, 0.82, -0.10)], np.tile(V(0, 0, 1), (4, 1)), PIETRA, [(0, 1, 2), (0, 2, 3)], 0.35)
    for i in range(3):
        blocco(P, (1.14, 0.05, 0.20), PIETRA, ((i - 1) * 2.293, 0.865, -0.20), None, 0.022, i + 40, 0.006, piega=0.95, caso=caso.random())
    for x in (-2.2, 0.0, 2.2):
        _alberello(P, x, -0.22, caso)
    _ramo(P, [(-3.45, ALTO, -0.22), (0, ALTO + 0.01, -0.22), (3.45, ALTO, -0.22)], 0.080, 0.080, 6, 1); _ramo(P, [(-3.45, 3.12, -0.24), (3.45, 3.12, -0.24)], 0.030, 0.030, 4, 1); _ramo(P, [(-3.45, 0.96, -0.22), (3.45, 0.96, -0.22)], 0.030, 0.030, 4, 1)
    for i in range(7):                                                                                                             # la cresta sulla gronda
        x = -3.0 + i; _ricciolo(P, (x, ALTO + 0.05, -0.22), (1 if i % 2 else -1, 0.1, 0), (0, 1, 0), 0.19, 0.028, 0.95)
    k = 46; x = caso.choice([-2.9, 1.3, 3.0], k) + caso.normal(0, 0.24, k); y = np.abs(caso.normal(0, 1.3, k)) + 0.85; foglie(P, np.stack([x, np.minimum(y, 5.2), caso.uniform(-0.12, 0.02, k)], 1), caso.normal(0, 0.55, (k, 3)) + V(0, -0.5, 0.6), 0.17, 0.66, 8); return P


def serra_muro_vetri(seme=5):
    """I vetri della campata: dodici lastre, ognuna un poco storta. Il numero a caso dice allo shader com'è (sporca, incrinata, bucata)."""
    P = Pezzo(); caso = np.random.default_rng(seme)
    for i in range(6):
        for y0, y1 in ((0.94, 3.10), (3.13, ALTO)):
            a = -3.30 + i * 1.10; b = a + 1.10; t = caso.normal(0, 0.012, 4); P.rete([(a, y0, -0.25 + t[0]), (b, y0, -0.25 + t[1]), (b, y1, -0.25 + t[2]), (a, y1, -0.25 + t[3])], np.tile(V(0, 0, 1) + caso.normal(0, 0.05, 3), (4, 1)), VETRO, [(0, 1, 2), (0, 2, 3)], 1.0, 0.0, 0.5, [(0, 0), (1, 0), (1, 1), (0, 1)], caso.random(), 0.0)
    return P


def serra_palo():
    """Fra una campata e l'altra: il montante, che in alto si apre a chioma."""
    P = Pezzo(); caso = np.random.default_rng(2); blocco(P, (0.24, 0.48, 0.22), PIETRA, (0, 0.44, -0.16), None, 0.045, 7, 0.008, piega=lambda p: 0.55 + 0.45 * liscio(0, 0.4, p[:, 1])); blocco(P, (0.28, 0.06, 0.26), PIETRA, (0, 0.96, -0.16), None, 0.025, 8, 0.006)
    _giro(P, [(0.17, 1.0), (0.20, 1.05), (0.13, 1.13), (0.095, 1.22), (0.085, 2.6), (0.125, 2.66), (0.125, 2.74), (0.082, 2.80), (0.075, 4.7), (0.13, 4.78), (0.17, 4.95), (0.08, 5.02), (0.07, 5.75)], 8, FERRO, 0.95, 0.7, 0.4, lambda q, A, J: q + V(0, 0, -0.16))
    for i in range(6):
        g = i * np.pi / 3 + 0.3; e = V(np.cos(g), 0, np.sin(g)); o = V(0, 4.9, -0.16); _ramo(P, [o, o + e * 0.20 + V(0, 0.32, 0), o + e * 0.42 + V(0, 0.52, 0)], 0.040, 0.026, 4); _ricciolo(P, o + e * 0.42 + V(0, 0.52, 0), e, (0, -1, 0), 0.13, 0.024)
    g = caso.random(14) * 6.283; _foglie_ferro(P, np.stack([np.cos(g) * 0.10, caso.uniform(4.8, 5.3, 14), np.sin(g) * 0.10 - 0.16], 1), np.stack([np.cos(g), caso.uniform(0.2, 1.4, 14), np.sin(g)], 1), 0.24, 4); return P


LARGA, FONDA, COLMO = 22.0, 19.0, 10.4         # la stanza del tesoro, com'è nella pianta (lo script la stira se cambia)
_VOLTA = lambda t: np.array([5.55 + (COLMO - 5.55) * np.sin(t * np.pi / 2) ** 0.85, (1 - t) ** 1.0 * 1.0]).T if np.ndim(t) else (5.55 + (COLMO - 5.55) * np.sin(t * np.pi / 2) ** 0.85)


def _costola(t):
    """Da un fianco al colmo: quota e distanza dal mezzo (da 1 a 0)."""
    t = np.asarray(t, float); return 5.55 + (COLMO - 5.55) * np.sin(t * np.pi / 2) ** 0.9, np.cos(t * np.pi / 2) ** 0.95


def serra_tetto():
    """Le ossa del tetto: sette coppie di costole che salgono al colmo come rami, tre correnti per falda, il colmo con le foglie. Tutto sopra i cinque metri e mezzo."""
    P = Pezzo(); caso = np.random.default_rng(6); X = np.linspace(-LARGA / 2 + 0.2, LARGA / 2 - 0.2, 7); t = np.linspace(0, 1, 6); y, z = _costola(t); Z = FONDA / 2 - 0.2
    for i, x in enumerate(X):
        for s in (-1, 1):
            _ramo(P, np.stack([np.full(6, x), y, s * z * Z], 1), 0.110, 0.080, 6)
            for a, l in ((0.22, 1.0), (0.50, 1.15), (0.72, 0.9)):
                if (i + int(a * 10) + (s > 0)) % 2:
                    continue
                y0, z0 = _costola(a); y1, z1 = _costola(a + 0.14); y2, z2 = _costola(a + 0.20); d = (1 if (i % 2) == (s > 0) else -1) * (1 if 0 < i < 6 else (1 if i == 0 else -1)); _ramo(P, [(x, y0, s * z0 * Z), (x + d * l * 0.55, y1 - 0.02, s * z1 * Z), (x + d * l * 1.15, y2 - 0.05, s * z2 * Z)], 0.055, 0.032, 4); _ricciolo(P, (x + d * l * 1.15, y2 - 0.05, s * z2 * Z), (d, 0.1, 0), (0, -1, 0), 0.26, 0.032)
                k = 5; _foglie_ferro(P, np.stack([x + d * l * np.linspace(0.3, 1.1, k), np.linspace(y0, y2, k), s * Z * np.linspace(z0, z2, k)], 1), np.stack([d * caso.uniform(0.2, 1, k), caso.normal(-0.4, 0.6, k), caso.normal(0, 0.6, k)], 1), 0.34, i * 10 + int(a * 100))
    for a in (0.30, 0.62):
        y0, z0 = _costola(a)
        for s in (-1, 1):
            _ramo(P, [(-LARGA / 2 + 0.1, y0, s * z0 * Z), (LARGA / 2 - 0.1, y0, s * z0 * Z)], 0.036, 0.036, 4, 1)
    _ramo(P, [(-LARGA / 2 + 0.1, COLMO, 0), (LARGA / 2 - 0.1, COLMO, 0)], 0.085, 0.085, 6, 1); k = 60; _foglie_ferro(P, np.stack([caso.uniform(-10.5, 10.5, k), np.full(k, COLMO + 0.06), caso.normal(0, 0.05, k)], 1), np.stack([caso.normal(0, 0.8, k), caso.uniform(0.2, 1.2, k), caso.normal(0, 0.8, k)], 1), 0.40, 77)
    for s in (-1, 1):                                                                                                              # i due timpani: rami a ventaglio
        x = s * (LARGA / 2 - 0.12)
        for j in range(-3, 4):
            a = 1 - abs(j) / 4.0; y0, z0 = _costola(np.arccos(min(1.0, abs(j) / 4.0 + 0.0001)) * 2 / np.pi); _ramo(P, [(x, 5.5, j * 0.62), (x, 5.5 + (y0 - 5.5) * 0.55, j * 1.35), (x, y0 - 0.05, np.sign(j) * z0 * Z if j else 0.0)], 0.036, 0.026, 4)
    return P


def serra_tetto_vetri():
    """Quello che resta dei vetri del tetto: più di metà non c'è più."""
    P = Pezzo(); caso = np.random.default_rng(15); X = np.linspace(-LARGA / 2 + 0.2, LARGA / 2 - 0.2, 13); Z = FONDA / 2 - 0.2; T = (0.0, 0.30, 0.62, 1.0)
    for i in range(12):
        for j in range(3):
            for s in (-1, 1):
                if caso.random() < 0.56 + 0.10 * j:
                    continue
                (y0, z0), (y1, z1) = _costola(T[j]), _costola(T[j + 1]); y0, z0, y1, z1 = float(y0), float(z0) * Z * s, float(y1), float(z1) * Z * s; a, b = X[i] + 0.02, X[i + 1] - 0.02; q = np.array([(a, y0, z0), (b, y0, z0), (b, y1, z1), (a, y1, z1)]) + V(0, 0.07, 0) + caso.normal(0, 0.02, (4, 3)) * V(0, 1, 0); n = np.cross(q[1] - q[0], q[2] - q[0]); f = [(0, 1, 2), (0, 2, 3)]
                n = -n if n[1] < 0 else n; f = f if np.cross(q[1] - q[0], q[2] - q[0])[1] > 0 else [(0, 2, 1), (0, 3, 2)]; P.rete(q, np.tile(n / np.linalg.norm(n) + caso.normal(0, 0.05, 3), (4, 1)), VETRO, f, 1.0, 0.0, 0.5, [(0, 0), (1, 0), (1, 1), (0, 1)], caso.random(), 0.0)
    return P


# ------------------------------------------------------------------ gli arredi della serra
def scaffale(seme):
    """Uno scaffale del Custode: due montanti di ferro, tre assi, e sopra i suoi vasi. Qualche fiore di vetro è già nel coccio, qualche coccio aspetta. Profondo 34 centimetri."""
    P = Pezzo(); caso = np.random.default_rng(seme); L = 1.28; global FINE
    for s in (-1, 1):
        for z in (0.03, 0.29):
            _ramo(P, [(s * L, 0.0, z), (s * L * 1.005, 1.0, z), (s * L, 2.05 - 0.30 * (z > 0.1), z)], 0.022, 0.018, 5, 1)
        _ricciolo(P, (s * L, 2.05, 0.03), (0, 1, 0), (-s, 0, 0), 0.13, 0.017); _ramo(P, [(s * L, 0.62, 0.03), (s * L, 0.78, 0.29)], 0.012, 0.012, 4, 1); _ramo(P, [(s * L, 1.30, 0.03), (s * L, 1.44, 0.29)], 0.012, 0.012, 4, 1)
    _ramo(P, [(-L, 2.04, 0.03), (-0.5, 2.26, 0.03), (0, 2.30, 0.03), (0.5, 2.26, 0.03), (L, 2.04, 0.03)], 0.018, 0.018, 4); _foglie_ferro(P, [(-0.6, 2.24, 0.03), (-0.2, 2.29, 0.03), (0.2, 2.29, 0.03), (0.6, 2.24, 0.03), (0, 2.30, 0.03)], [(-1, 0.6, 0.3), (-0.6, 1, 0.3), (0.6, 1, 0.3), (1, 0.6, 0.3), (0, 1, 0.3)], 0.20, seme)
    FINE = False
    for i, y in enumerate((0.26, 0.93, 1.58)):
        blocco(P, (L + 0.03, 0.022, 0.150), LEGNO, (0, y, 0.165), None, 0.010, seme + i, 0.006, piega=0.9, caso=caso.random()); x = -L + 0.17; ombra_ = len(P.q)
        while x < L - 0.12:
            quale = ("spalle", "zenzero", "bottiglia", "coccio", "scodella", "coccio")[int(caso.integers(0, 6))]; h = {"scodella": 0.13, "coccio": 0.22}.get(quale, 0.38) * caso.uniform(0.85, 1.20); r = {"scodella": 0.55, "coccio": 0.48, "zenzero": 0.42, "spalle": 0.39, "bottiglia": 0.35}[quale] * h
            if x + r > L - 0.03:
                break
            x += r; vaso(P, (x, y + 0.022, 0.165 + caso.normal(0, 0.008)), h, quale, int(caso.integers(1, 999)), 9)
            if quale == "coccio" and caso.random() < 0.72:
                t = caso.choice((ROSA, LILLA, ACQUA, AMBRA)); fiore(P, (x, y + h * 0.80, 0.165), (x + caso.normal(0, 0.03), y + h + caso.uniform(0.14, 0.22), 0.175), 0.075, int(caso.choice((0, 1, 2))), t, seme * 10 + i, foglie_=1)
            x += r + caso.uniform(0.015, 0.11)
        P.ombra(lambda p, n, y=y: 0.60 + 0.40 * liscio(0.0, 0.16, p[:, 1] - y) * liscio(0.70, 0.45, p[:, 1] - y), ombra_)
    FINE = True; return P


def campana(quale):
    """Una campana appesa: il piattino, il fiore di vetro, la catena che sale ai correnti del tetto (il vetro è a parte: campana_vetro). Il piattino sta a y = 0."""
    P = Pezzo(); _giro(P, [(0.02, -0.13), (0.05, -0.10), (0.10, -0.055), (0.34, -0.035), (0.385, -0.010), (0.385, 0.020), (0.33, 0.028), (0.0, 0.028)], 16, FERRO, [0.9, 0.9, 0.9, 0.9, 1, 1, 0.8, 0.6], 0.7); tinta = {"a": ROSA, "b": ACQUA, "c": LILLA}[quale]
    if quale == "a":
        fiore(P, (0, 0.02, 0), (0.03, 0.44, 0.02), 0.22, 0, tinta, 4)
    elif quale == "b":
        for i, (x, z, h) in enumerate(((0.02, 0.03, 0.56), (-0.09, -0.05, 0.40), (0.10, -0.08, 0.34))):
            fiore(P, (x * 0.4, 0.02, z * 0.4), (x, h, z), 0.13, 1, tinta if i else LILLA, 7 + i, foglie_=1)
    else:
        fiore(P, (0, 0.02, 0), (-0.02, 0.50, 0.0), 0.21, 3, tinta, 9)
    _giro(P, [(0.0, 0.905), (0.05, 0.91), (0.065, 0.945), (0.03, 0.975), (0.045, 1.01), (0.0, 1.05)], 8, ORO, 0.95, 0.7, 0.5); P.filo([(0, 1.03, 0), (0.01, 2.4, 0.01), (0, 4.9, 0)], [0.013, 0.011, 0.011], FERRO, 4, 2, 0.9)
    for g in (0.3, 0.3 + 2 * np.pi / 3, 0.3 + 4 * np.pi / 3):
        e = V(np.cos(g), 0, np.sin(g)); P.filo([e * 0.375 + V(0, 0.01, 0), e * 0.40 + V(0, 0.45, 0), e * 0.27 + V(0, 0.82, 0), e * 0.03 + V(0, 0.98, 0)], [0.011] * 4, FERRO, 4, 2, 0.95, 0.0, 0.7)
    return P


CAMPANA = [(0.340, 0.028), (0.352, 0.10), (0.355, 0.36), (0.330, 0.58), (0.265, 0.76), (0.150, 0.875), (0.050, 0.905), (0.0, 0.908)]


def campana_vetro():
    return tornio(Pezzo(), CAMPANA, 22, VETRO, 1.0, caso=0.02, vera=1.0)


def aiuola_vetro():
    """L'aiuola in mezzo alla serra. Nel piedistallo c'era la campana col fiore vero: adesso ce l'ha in testa il Custode, e qui restano il cerchio nella polvere e tre petali secchi. Tutti i fiori di vetro
    guardano lì. Sotto la terra c'è ancora la scheggia."""
    P = Pezzo(); caso = np.random.default_rng(31); tornio(P, [(1.50, -0.12), (1.56, 0.02), (1.60, 0.10), (1.585, 0.36), (1.625, 0.42), (1.62, 0.50), (1.52, 0.52), (1.44, 0.47), (1.42, 0.34)], 40, COCCIO, (0.40, 0.55, 0.85, 0.95, 0.95, 1.0, 1.0, 0.8, 0.45), giri=7.0, caso=0.3, v=(0.0, 0.02, 0.05, 0.70, 0.75, 0.89, 0.90, 0.955, 1.0))
    _giro(P, [(0.0, 0.52), (0.5, 0.50), (0.95, 0.43), (1.44, 0.37)], 20, MUSCHIO, [0.6, 0.8, 0.9, 0.5], 0.5, 0.4, lambda q, A, J: q + V(0, 1, 0) * (0.05 * np.sin(A * 5 + J) * (J > 0) * (J < 3))[:, None], True)
    P.pelle(scolpita(lambda F: scheggia(F, (0.52, 0.30, 0.55), 0.46, [((0.3, 1, 0.5), 0.30), ((-0.9, 0.3, 0.2), 0.26), ((0.7, 0.3, -0.7), 0.30)], [((0.1, 0.4, 1), 0.15), ((0.6, 0.2, 0.8), 0.11), ((-0.3, 0.1, 1), 0.10)], None, 0.18, 12), (0.0, 0.32, 0.0), (1.05, 0.86, 1.08), 0.034, 620, cavo=0.3, luce=(0.012, 0.04, 0.1), terra=0.42))
    tornio(P, [(0.34, 0.40), (0.33, 0.50), (0.21, 0.60), (0.155, 0.72), (0.145, 0.98), (0.19, 1.12), (0.34, 1.20), (0.44, 1.215), (0.445, 1.26)], 20, COCCIO, (0.4, 0.8, 0.8, 0.85, 0.95, 0.85, 0.9, 1, 1), giri=2.0, caso=0.7, v=(0.0, 0.10, 0.16, 0.22, 0.70, 0.76, 0.88, 0.90, 0.98))
    _giro(P, [(0.445, 1.255), (0.462, 1.275), (0.445, 1.295), (0.395, 1.290), (0.385, 1.268), (0.0, 1.268)], 24, ORO, [0.9, 1, 1, 0.8, 0.6, 0.75], 0.7, 0.5); P.q[-1][2][-24:, 3] = COCCIO / 15.0; tornio(P, [(0.385, 1.266), (0.36, 1.272), (0.0, 1.273)], 20, COCCIO, (0.45, 0.70, 0.80), caso=0.1, vera=0.0, v=(0, 0.5, 1.0))
    petalo(P, (0.10, 1.280, 0.06), (1, 0.02, 0.3), (0, 1, 0), 0.17, 0.13, AMBRA, 0.5, 0.7, m=FIORE); petalo(P, (-0.14, 1.280, -0.05), (-0.4, 0.02, 1), (0, 1, 0), 0.15, 0.12, AMBRA, 0.6, 0.9, m=FIORE); petalo(P, (0.05, 1.280, -0.16), (0.2, 0.02, -1), (0, 1, 0), 0.13, 0.11, AMBRA, 0.6, 0.6, m=FIORE)
    che = [(0.2, 0.95, 2.35, 0, ROSA, 0.34), (0.95, 1.10, 1.75, 1, ACQUA, 0.23), (1.75, 0.98, 2.10, 3, LILLA, 0.30), (2.55, 1.12, 1.65, 0, AMBRA, 0.25), (3.2, 0.95, 2.50, 1, LILLA, 0.28), (3.85, 1.15, 1.70, 2, ACQUA, 0.27), (4.5, 0.90, 2.20, 0, LILLA, 0.31), (5.1, 1.12, 1.60, 3, ACQUA, 0.23), (5.75, 1.05, 2.00, 2, ROSA, 0.30)]
    for i, (g, r, h, quale, t, k) in enumerate(che):
        fiore(P, (np.cos(g) * r, 0.42, np.sin(g) * r), (np.cos(g) * r * (0.92 if h > 2 else 1.12), h, np.sin(g) * r * (0.92 if h > 2 else 1.12)), k, quale, t, 60 + i, (0, 1.45, 0))
    return P


def _cassa(P, righe, lati, m, dove=(0, 0, 0), piega=0.95, giri=4.0, caso=0.5, v=None, tondo=4.0, spigolo=0.5, vera=1.0):
    """Una scatola dagli spigoli tondi: `righe` di (mezza larghezza, quota, mezza profondità), dal basso; le UV come nel `tornio`."""
    righe = np.asarray(righe, float); k = len(righe); n = lati + 1; g = np.arange(n) * 2 * np.pi / lati + np.pi / 4; c, s = np.cos(g), np.sin(g); q = 1 / (np.abs(c) ** tondo + np.abs(s) ** tondo) ** (1 / tondo); u = np.concatenate([[0], np.cumsum(np.hypot(np.diff(c * q), np.diff(s * q)))]); u /= u[-1]
    p = np.stack([righe[:, None, 0] * (c * q), np.broadcast_to(righe[:, None, 1], (k, n)), righe[:, None, 2] * (s * q)], 2); nn = np.cross(np.gradient(p, axis=0), np.gradient(p, axis=1)); nn[:, 0] = nn[:, -1] = nn[:, 0] + nn[:, -1]; nn = nn / np.maximum(np.linalg.norm(nn, axis=2, keepdims=True), 1e-9)
    alt = np.concatenate([[0], np.cumsum(np.hypot(np.diff(righe[:, 0]), np.diff(righe[:, 1])))]); vv = alt / alt[-1] if v is None else np.asarray(v, float); a = (np.arange(k - 1)[:, None] * n + np.arange(lati)[None]).reshape(-1); f = np.concatenate([np.stack([a, a + n + 1, a + 1], 1), np.stack([a, a + n, a + n + 1], 1)]); t = p.reshape(-1, 3)[f]
    f = f[np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1) > 1e-10]; piega = np.asarray(piega, float); return P.rete(p.reshape(-1, 3) + V(*dove), nn.reshape(-1, 3), m, f, np.repeat(piega, n) if piega.ndim else piega, 0.0, spigolo, np.stack([np.tile(u * giri, k) + caso, 1 - np.repeat(vv, n)], 1), caso, vera)


def scrigno():
    """Lo scrigno della Serra: porcellana dipinta, rotta e saldata, su quattro piedi di ferro a radice. Dentro non c'è solo oro: sono i semi di luna che il giardiniere non ha più trovato dove piantare. Il
    davanti è verso +z."""
    P = Pezzo(); caso = np.random.default_rng(8); _cassa(P, [(0.72, 0.30, 0.42), (0.84, 0.34, 0.52), (0.93, 0.52, 0.60), (0.95, 0.74, 0.62), (0.90, 0.93, 0.575), (0.885, 1.00, 0.565)], 36, COCCIO, piega=(0.35, 0.55, 0.85, 1.0, 0.95, 0.85), v=(0.0, 0.05, 0.25, 0.55, 0.86, 0.98))
    _cassa(P, [(0.885, 0.985, 0.565), (0.925, 1.00, 0.605), (0.925, 1.045, 0.605), (0.875, 1.055, 0.555)], 36, ORO, piega=(0.6, 0.95, 1.0, 0.8), spigolo=0.75, vera=0.0); _cassa(P, [(0.86, 1.050, 0.545), (0.80, 0.90, 0.49), (0.60, 0.80, 0.32), (0.0, 0.80, 0.0)], 24, ORO, piega=(0.7, 0.30, 0.35, 0.4), vera=0.0)
    for sx in (-1, 1):                                                                                                             # i piedi: radici di ferro, e due che salgono a tenere i fianchi
        for sz in (-1, 1):
            o = V(sx * 0.70, 0.36, sz * 0.42); e = V(sx * 0.75, 0, sz * 0.62); _ramo(P, [o, o + e * 0.28 + V(0, -0.06, 0), o + e * 0.36 + V(0, -0.24, 0), o + e * 0.52 + V(0, -0.35, 0)], 0.062, 0.030, 6); _ramo(P, [o + V(0, -0.02, 0), o + e * 0.24 + V(-sx * 0.08, 0.20, 0), o + e * 0.31 + V(-sx * 0.05, 0.48, 0)], 0.036, 0.016, 5); _ricciolo(P, o + e * 0.31 + V(-sx * 0.05, 0.48, 0), (0, 1, 0), (-sx, 0, 0), 0.075, 0.016)
            _foglie_ferro(P, [o + e * 0.28 + V(0, 0.10, 0), o + e * 0.33 + V(0, 0.30, 0)], [(-sx, 0.6, sz * 0.5), (-sx, 0.8, sz * 0.5)], 0.17, 3)
    _ramo(P, [(-0.74, 0.34, 0.45), (0, 0.27, 0.50), (0.74, 0.34, 0.45)], 0.034, 0.034, 5); _ramo(P, [(-0.74, 0.34, -0.45), (0.74, 0.34, -0.45)], 0.030, 0.030, 4, 1)
    _giro(P, [(0.0, 0.0), (0.14, 0.0), (0.155, 0.015), (0.150, 0.040), (0.10, 0.050), (0.0, 0.052)], 18, ORO, [0.6, 0.7, 0.9, 1, 0.8, 0.9], 0.7, 0.3, lambda q, A, J: q @ giro(0, 90).T * V(1, -1, 1) + V(0, 0.93, 0.605)); P.filo([(0.0, 0.93, 0.665), (0.0, 0.87, 0.660)], [0.022, 0.012], FERRO, 5, 1, 0.2)
    for i in range(30):                                                                                                            # i semi di luna
        a, r = caso.random() * 6.283, np.sqrt(caso.random()); c = V(np.cos(a) * r * 0.68, 0.0, np.sin(a) * r * 0.38); c[1] = 0.93 + 0.16 * (1 - r * r) + caso.normal(0, 0.015); k = caso.uniform(0.055, 0.105); G = giro(1, caso.uniform(0, 360)) @ giro(0, caso.uniform(-70, 70)); p = np.array([(0, 1.5, 0), (0.8, 0.1, 0.1), (-0.1, 0.2, 0.75), (-0.8, -0.1, 0), (0.1, -0.1, -0.7), (0.1, -1.0, 0.1)]) * k @ G.T; f = np.array([(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)])
        P.rete((p[f] + c).reshape(-1, 3), np.repeat(np.cross(p[f][:, 1] - p[f][:, 0], p[f][:, 2] - p[f][:, 0]), 3, 0), ROTTA if i % 3 else ORO, np.arange(24).reshape(-1, 3), 0.9, 0.0, 0.8, None, caso.random())
    return P


def scrigno_coperchio():
    """Il coperchio, col cardine a z = 0 (dietro): si alza girando attorno a x. In cima un bocciolo di vetro."""
    P = Pezzo(); o = (0, 0, 0.565); _cassa(P, [(0.930, 0.0, 0.610), (0.945, 0.05, 0.625), (0.90, 0.17, 0.585), (0.74, 0.31, 0.46), (0.46, 0.395, 0.27), (0.12, 0.42, 0.07), (0.0, 0.421, 0.0)], 36, COCCIO, o, (0.8, 0.9, 1, 1, 1, 0.9, 0.8), v=(0.215, 0.25, 0.36, 0.56, 0.71, 0.74, 0.75), caso=0.35)
    _cassa(P, [(0.90, -0.004, 0.58), (0.80, 0.16, 0.50), (0.0, 0.30, 0.0)][::-1], 24, ORO, o, (0.35, 0.4, 0.8), vera=0.0); _cassa(P, [(0.925, -0.012, 0.605), (0.955, 0.0, 0.635), (0.955, 0.03, 0.635), (0.935, 0.045, 0.615)], 36, ORO, o, (0.6, 1, 1, 0.8), vera=0.0, spigolo=0.75)
    _giro(P, [(0.13, 0.405), (0.14, 0.43), (0.06, 0.455), (0.05, 0.48)], 12, ORO, 0.95, 0.7, 0.5, lambda q, A, J: q + V(*o)); c = V(*o) + V(0, 0.47, 0)
    for i in range(5):
        g = i * 2 * np.pi / 5; e = V(np.cos(g), 0, np.sin(g)); petalo(P, c + e * 0.02, e * 0.55 + V(0, 0.85, 0), -e + V(0, 0.5, 0), 0.24, 0.17, ROSA, 0.5, 1.15, 4, 2)
    return P


# ------------------------------------------------------------------ da dove si entra, e dove si torna
def cancello_ingresso():
    """Il cancello del giardino, chiuso alle spalle: due ante di ferro dentro la porta a luna. In mezzo il ferro fa una luna piena, che il cancello spezza a metà; i rovi l'hanno presa dall'alto."""
    P = Pezzo(); R, Y = 3.56, 2.0; caso = np.random.default_rng(17); arco = lambda r, a, b, n, cy=Y, z=0.0: np.stack([np.sin(np.linspace(a, b, n)) * r, cy + np.cos(np.linspace(a, b, n)) * r, np.full(n, z)], 1)
    fondo_ = np.arccos(-(Y - 0.06) / R)
    for s in (-1, 1):
        _ramo(P, arco(R, 0.012 * s, fondo_ * s, 18), 0.055, 0.055, 6, 1); _ramo(P, [(s * 0.055, 0.06, 0), (s * 0.055, Y + R, 0)], 0.042, 0.042, 6, 1); _ramo(P, [(s * 0.05, 0.10, 0), (s * np.sqrt(R * R - (Y - 0.1) ** 2), 0.10, 0)], 0.045, 0.045, 5, 1)
        _ramo(P, arco(1.34, 0.045 * s, (np.pi - 0.045) * s, 14, 2.55, 0.03), 0.045, 0.045, 6, 1); _ramo(P, arco(1.10, 0.055 * s, (np.pi - 0.055) * s, 14, 2.55, 0.03), 0.022, 0.022, 4, 1)
        for i in range(1, 8):                                                                                                      # le sbarre, che dentro la luna si fermano
            x = s * i * 0.43; su = Y + np.sqrt(max(R * R - x * x, 0)); giu = 0.10; q = 1.34 ** 2 - x * x
            for a, b in (((giu, 2.55 - np.sqrt(q)), (2.55 + np.sqrt(q), su)) if q > 0 else ((giu, su),)):
                _ramo(P, [(x, a, 0), (x, b, 0)], 0.019, 0.019, 4, 1)
        for y, x, v, r in ((0.75, 1.75, 1, 0.22), (0.75, 2.35, -1, 0.20), (3.75, 1.75, 1, 0.22), (4.05, 1.05, -1, 0.18), (1.7, 2.75, -1, 0.20), (3.1, 2.8, 1, 0.20)):
            _ricciolo(P, (s * x, y, 0.02), (s * v, 0.15, 0), (0, 1, 0), r, 0.020); _ricciolo(P, (s * x, y, 0.02), (-s * v, -0.15, 0), (0, -1, 0), r * 0.8, 0.018)
        _ramo(P, [(s * 0.10, 1.55, 0.05), (s * 0.55, 2.05, 0.06), (s * 0.35, 2.75, 0.05), (s * 0.75, 3.35, 0.05)], 0.034, 0.018, 5); _foglie_ferro(P, [(s * 0.40, 1.85, 0.06), (s * 0.52, 2.2, 0.06), (s * 0.42, 2.5, 0.05), (s * 0.45, 2.95, 0.05), (s * 0.62, 3.2, 0.05), (s * 0.75, 3.35, 0.05)], [(s, 0.2, 0.3), (-s, 0.7, 0.3), (s, 0.5, 0.3), (-s, 0.6, 0.3), (s, 0.3, 0.3), (s * 0.4, 1, 0.2)], 0.30, 4)
    _giro(P, [(0.0, 0.0), (0.21, 0.0), (0.24, 0.02), (0.235, 0.055), (0.17, 0.075), (0.0, 0.085)], 20, ORO, [0.6, 0.7, 0.9, 1, 0.85, 0.95], 0.7, 0.3, lambda q, A, J: q @ giro(0, 90).T * V(1, -1, 1) + V(0, 2.55, 0.05)); P.filo([(0, 2.58, 0.14), (0, 2.46, 0.135)], [0.034, 0.016], FERRO, 5, 1, 0.15)                    # la serratura
    for i, q in enumerate(([(-3.3, 3.3, 0.10), (-2.4, 4.3, 0.18), (-1.1, 4.55, 0.10), (-0.2, 5.1, 0.12), (0.9, 4.6, 0.16), (1.9, 4.4, 0.08)], [(3.4, 2.2, 0.12), (2.7, 3.3, 0.16), (2.9, 4.2, 0.08), (1.7, 4.9, 0.14), (0.6, 5.35, 0.10)], [(-3.35, 0.3, 0.12), (-2.8, 1.3, 0.16), (-3.0, 2.2, 0.06), (-2.2, 2.9, 0.12)])):
        r = np.linspace(0.075, 0.022, len(q)); P.filo(q, r, CORTECCIA, 6, 3, 0.85); spine(P, q, r, 16, i + 5, 0.13); c, _ = curva(q, r, 6); c = np.array(c, float); k = 34; j = caso.integers(0, len(c), k); foglie(P, c[j] + caso.normal(0, 0.08, (k, 3)), caso.normal(0, 0.6, (k, 3)) + V(0, 0.1, 0.5), 0.19, 0.58, 90 + i); k = 5; j = caso.integers(2, len(c) - 1, k); fiori(P, c[j] + V(0, 0, 0.10), caso.normal(0, 0.35, (k, 3)) + V(0, 0.1, 1), 0.15, 95 + i, 5)
    return P


def coppa_ritorno():
    """La coppa del Ritorno: un fiore di pietra sul suo stelo. Finché il gruppo non arriva, la scheggia che ci dorme dentro è spenta."""
    P = Pezzo(); caso = np.random.default_rng(6); blocco(P, (0.44, 0.14, 0.44), PIETRA, (0, 0.04, 0), giro(1, 20), 0.05, 3, 0.012, piega=0.7); _giro(P, [(0.36, 0.17), (0.34, 0.23), (0.17, 0.31), (0.125, 0.45), (0.115, 0.76), (0.17, 0.90), (0.26, 0.98), (0.30, 1.06)], 14, PIETRA, [0.6, 0.9, 0.7, 0.85, 0.95, 0.8, 0.6, 0.5], 0.5, 0.4)
    for giro_, (k, l, w, a) in enumerate(((6, 0.62, 0.46, 0.72), (6, 0.54, 0.40, 0.42))):
        for i in range(k):
            g = (i + 0.5 * giro_) * 2 * np.pi / k; e = V(np.cos(g), 0, np.sin(g)); q = e * (0.20 - 0.05 * giro_) + V(0, 0.96 + 0.03 * giro_, 0); v = e * np.sin(a) + V(0, np.cos(a), 0); s = V(0, np.sin(a), 0) - e * np.cos(a)
            petalo(P, q, v, s, l, w, caso.random(), 0.45, 0.40, 5, 3, m=PIETRA, piega=(0.35, 1.0)); petalo(P, q - s * 0.030, v, s, l * 1.015, w * 1.04, caso.random(), 0.45, 0.40, 5, 3, m=PIETRA, piega=(0.35, 0.95)); P.q[-1][1][:] *= -1; P.q[-1] = P.q[-1][:5] + (P.q[-1][5][:, ::-1],)
    k = 14; g = caso.random(k) * 6.283; foglie(P, np.stack([np.cos(g) * 0.45, 0 * g, np.sin(g) * 0.45], 1), np.stack([np.cos(g) * 0.5, 0 * g + 0.8, np.sin(g) * 0.5], 1), 0.22, 0.24, 3, arriccia=0.4); return P


def coppa_scheggia():
    """La scheggia della coppa, da sola: spenta, e poi accesa."""
    return Pezzo().pelle(scolpita(lambda F: scheggia(F, (0, 1.42, 0), 0.30, [((0.5, 0.8, 0.35), 0.14), ((-0.6, 0.55, -0.4), 0.17), ((0.2, -0.3, -0.9), 0.20)], [((-0.15, 0.1, 1), 0.09), ((0.4, -0.2, 0.9), 0.07), ((-0.9, 0.0, 0.3), 0.08), ((-0.4, -0.5, 0.7), 0.06)], None, 0.18, 21), (-0.33, 1.08, -0.33), (0.33, 1.76, 0.33), 0.026, 620, cavo=0.2, luce=(0.01, 0.03, 0.08)))


FORME = {
    "serra_muro": lambda: serra_muro(3), "serra_muro_b": lambda: serra_muro(11), "serra_muro_vetri": serra_muro_vetri, "serra_palo": serra_palo, "serra_tetto": serra_tetto, "serra_tetto_vetri": serra_tetto_vetri,
    "scaffale_a": lambda: scaffale(4), "scaffale_b": lambda: scaffale(9), "campana_a": lambda: campana("a"), "campana_b": lambda: campana("b"), "campana_c": lambda: campana("c"), "campana_vetro": campana_vetro,
    "aiuola_vetro": aiuola_vetro, "scrigno": scrigno, "scrigno_coperchio": scrigno_coperchio, "cancello_ingresso": cancello_ingresso, "coppa_ritorno": coppa_ritorno, "coppa_scheggia": coppa_scheggia,
}
