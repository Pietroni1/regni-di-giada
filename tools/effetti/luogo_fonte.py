#!/usr/bin/env python3
"""Il Giardino della Fonte Lunare (Blocco 36), la pietra: la vasca, le coppe con le fasi della luna, i glicini diventati pietra che fanno gli archi, i cordoli delle aiuole, i due conigli con la lanterna. Il lastricato, i
grappoli e i fiori stanno in luogo_giardino.py; l'acqua è negli shader (fonte_luna, fonte_filo).

    python3 tools/effetti/luogo_fonte.py --solo fonte_glicine_a --tieni CARTELLA --foto CARTELLA --viste=0:4,40:8 [--rifai]        # poi --dentro, e tools/banco/importa.sh   (GROSSO=2: passo doppio, per le prove)

Metri veri, y in alto, il piede nell'origine, il davanti verso +z (il mezzo del giardino). Colori dei vertici: G = 0 dove la pietra è lustra e di notte fa luce (la parte chiara delle lune, il lume), A = 0 sui sassi e la terra.
"""
import os, sys
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from oggetti import *  # noqa: F401,F403,E402
from oggetti import _sassi_ai_piedi, _spacco, principale  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "luogo_fonte.glb"); DATI = os.path.join(QUI, "..", "..", "godot", "dati", "luogo_fonte.json")
GROSSO = float(os.environ.get("GROSSO", "1"))
CAMPATA = 2 * 12.5 * np.sin(np.radians(12))    # da un pilastro all'altro (shared/luoghi.js: sei pilastri a 24 gradi, a dodici metri e mezzo dal mezzo)
MEZZA = (CAMPATA / 2 * np.cos(np.radians(12)), CAMPATA / 2 * np.sin(np.radians(12)))          # il mezzo della campata visto da un pilastro: di fianco, e un po' verso il giardino


def _sassi(d, p, voci, s0=270):
    e = _sassi_ai_piedi(d.copy(), p, [((x, 0.10 * r, z), (r * 1.15, r * 0.72, r * 0.92), s0 + k) for k, (x, z, r) in enumerate(voci)]); return e, np.where(e < d - 1e-6, 0.0, 1.0)


# ------------------------------------------------------------------ la vasca e le coppe
def vasca():
    """La vasca: il bordo è un'onda sola che gira e si morde la coda; fuori, sotto, le creste scolpite di tante onde. Dentro è fonda e scura (l'acqua la mette lo script, a 0,52)."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z); R = np.interp(y, [-0.3, 0.05, 0.16, 0.40, 0.58, 0.70], [2.36, 2.36, 2.22, 2.14, 2.24, 2.36]); u = a / (2 * np.pi) * 26; v = (y - 0.12) / 0.40; riga = np.floor(v * 2); w = np.mod(u + 0.5 * riga, 1) - 0.5; vv = np.mod(v * 2, 1)
        cresta = np.maximum(0, 1 - np.hypot(w * 2.1 + 0.55 * vv, (vv - 0.45) * 1.7) ** 2) * ((v > 0) & (v < 1)); ricc = np.maximum(0, 1 - ((np.hypot(w * 2.1 + 0.15, (vv - 0.45) * 1.7) - 0.52) / 0.20) ** 2) * ((v > 0) & (v < 1))
        d = np.maximum((r - R - 0.030 * cresta - 0.022 * ricc) * 0.9, np.maximum(y - 0.66, -y - 0.30)); orlo = np.hypot(r - 2.20, y - 0.64) - 0.115 - 0.022 * np.cos(a * 13 + 5 * (r - 2.20) - 2.2 * np.sin(a)); d = fondi(d, orlo, 0.06)
        d = np.maximum(d, -np.maximum(r - 2.02, 0.10 - y)); d = np.minimum(d, np.maximum(np.hypot(r - 2.36, y + 0.02) - 0.10, -y - 0.3)); d = consuma(d, p, 0.020, 2.4, 271, 0.02); d, s = _sassi(d, p, [(2.35, 0.75, 0.15), (-1.85, 1.62, 0.17), (0.5, -2.45, 0.16)]); return np.maximum(d, -y - 0.28), {"gemma": 0 * x, "rupe": 0.65 * liscio(2.03, 1.98, r) * (y < 0.60), "resta": s}
    return scolpisci_fine(f, (-2.62, -0.30, -2.62), (2.62, 0.86, 2.62), 0.026 * GROSSO, 15000, luce=(0.05, 0.14, 0.35), largo=0.08, intera=60)


def coppa(fase):
    """Una luna di pietra ritta sul bordo, che mostra la sua `fase` (0 = nuova, 1 = piena): la parte chiara è lustra e sporge, coi crateri; quella buia è incavata. Ai suoi piedi, dalla parte dell'acqua (-z), una conchiglia: da lì parte il filo."""
    seme = 280 + int(fase * 8); caso = np.random.default_rng(seme); cr = [(caso.uniform(-0.30, 0.30), caso.uniform(-0.30, 0.30), caso.uniform(0.045, 0.11)) for _ in range(9)]
    def f(p):
        x, y, z = p.T; cy = 0.62; u, v = x, y - cy; r = np.hypot(u, v); R = 0.42; luna = np.maximum(r - R, np.abs(z - 0.02) - 0.075) - 0.012; semi = np.sqrt(np.maximum(R * R - v * v, 0)); taglio = semi * (1 - 2 * fase)            # l'ombra: chiaro dove x è più a destra dell'ellisse
        chiaro = (u - taglio) if fase > 0.0 else -np.ones(len(p)); lato = liscio(-0.008, 0.012, chiaro); fronte = np.maximum(np.maximum(r - R + 0.030, np.abs(z - 0.02) - 0.108 - 0.030 * np.sqrt(np.maximum(0, 1 - (r / R) ** 2))), -chiaro) - 0.008; luna = np.where(r < R - 0.05, luna + 0.030 * (1 - lato), luna); d = np.minimum(luna, fronte) if fase > 0 else luna
        for cu, cv, cc in cr:
            q = np.hypot(u - cu, v - cv) / cc; d = d + (0.020 * liscio(1.0, 0.75, q) - 0.012 * np.exp(-((q - 1.05) / 0.14) ** 2)) * liscio(0.05, 0.09, np.abs(z - 0.02)) * lato
        ane = np.hypot(r - R - 0.012, z - 0.02) - 0.040 - 0.007 * np.cos(np.arctan2(u, v) * 30); d = np.minimum(d, ane)
        piede = np.maximum(np.hypot(np.maximum(np.abs(x) - 0.13, 0), np.maximum(np.abs(z) - 0.05, 0)) - 0.055 - 0.05 * liscio(0.16, 0.0, y), np.maximum(y - 0.24, -y - 0.10)); d = fondi(d, piede, 0.04)
        q = p - V(0, 0.115, -0.30); a = np.arctan2(q[:, 0], q[:, 2] - 0.22); rr = np.sqrt((q[:, 0] / 0.27) ** 2 + (q[:, 2] / 0.25) ** 2); con = np.maximum(np.abs(np.sqrt((q[:, 0] / 0.27) ** 2 + ((q[:, 1] - 0.10) / 0.19) ** 2 + (q[:, 2] / 0.25) ** 2) - 1) * 0.20 - 0.020 - 0.009 * np.cos(a * 17), q[:, 1] - 0.10 - 0.030 * np.cos(a * 17) * liscio(0.6, 1.0, rr)); d = np.minimum(d, con)
        d = consuma(d, p, 0.007, 6.0, seme, 0.0); g = lato * (np.abs(z - 0.02) > 0.045) * (r < R - 0.02) * (y > 0.14); return np.maximum(d, -y - 0.08), {"gemma": 1.0 * g, "rupe": 0.75 * (1 - lato) * (r < R - 0.035) * (np.abs(z - 0.02) > 0.05) * (y > 0.22), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.52, -0.09, -0.62), (0.52, 1.12, 0.26), 0.0125 * GROSSO, 3400, luce=(0.02, 0.07, 0.18), largo=0.04, intera=40)


# ------------------------------------------------------------------ i glicini
def glicine(quale):
    """Un pilastro: due fusti di glicine attorcigliati uno all'altro, che a tre metri si aprono in due braccia; ognuna va a incontrare a mezza campata quella del vicino e le si avvolge attorno. Erano vivi: sono diventati pietra,
    e il glicine vero ci è tornato sopra. Dove pendono i grappoli è annotato (`fiamme`)."""
    seme = 300 + 40 * quale; A = Albero(seme); caso = np.random.default_rng(seme + 1); t = np.linspace(0, 1, 9); rami = []; mx, mz = MEZZA
    for f0, r0, l in ((0.0 + quale * 1.1, 0.34, 1), (np.pi + quale * 1.1, 0.30, -1)):
        giri_ = 2.3 * np.pi * (1 if quale == 0 else -1); P = [(0.25 * (1 - 0.30 * u) * np.sin(f0 + giri_ * u), -0.25 + 3.45 * u, 0.25 * (1 - 0.30 * u) * np.cos(f0 + giri_ * u)) for u in t]; q = P[-1]
        P += [(q[0] * 0.5 + l * 0.42, 3.72, q[2] * 0.6 + 0.04), (l * 1.02, 4.26, 0.10), (l * 1.72, 4.66, 0.26), (l * mx, 4.84 + 0.10 * (l > 0), mz + 0.13 * l), (l * (mx + 0.62), 4.72 - 0.16 * (l > 0), mz + 0.30 - 0.20 * l), (l * (mx + 1.10), 4.92 + 0.05 * l, mz + 0.42 + 0.10 * l), (l * (mx + 1.40), 5.14, mz + 0.46)]
        R = [r0 * 1.35, r0 * 1.08, r0, r0 * 0.97, r0 * 0.95, r0 * 0.92, r0 * 0.90, r0 * 0.88, r0 * 0.85, 0.235, 0.215, 0.190, 0.165, 0.125, 0.080, 0.035]; rami.append((l, A.ramo(P, R, k=0.10, n=3, avvita=1.1, solchi=5.0, prof=0.030)))
        for s_ in range(3):                                                                    # i rametti secchi, e quelli che salgono
            u = caso.uniform(0.60, 0.90); w, v, r = rami[-1][1].punto(u); g = caso.uniform(-0.6, 0.6); A.ramo([tuple(w), tuple(w + V(l * 0.18, 0.34, g * 0.3)), tuple(w + V(l * 0.42, 0.60, g * 0.7)), tuple(w + V(l * 0.55, 0.95, g * 0.8))], [r * 0.45, r * 0.32, r * 0.20, 0.012], k=0.05, n=3, avvita=0.4, solchi=3.0, prof=0.01)
    posti = []
    for l, b in rami:
        for u in np.linspace(0.62, 0.985, 11):
            w, v, r = b.punto(u); posti.append([float(c) for c in w + V(caso.uniform(-0.10, 0.10), -r - 0.01, caso.uniform(-0.12, 0.12))])
    FIAMME["fonte_glicine_" + "ab"[quale]] = [[round(c, 3) for c in q] for q in posti]
    def f(p):
        x, y, z = p.T; d = A.legno(p); a = np.arctan2(x, z)
        for k in range(6):                                                                     # le radici aggrappate a un plinto rotondo
            g = 2 * np.pi * k / 6 + quale; s_, c_ = np.sin(g), np.cos(g); L = (0.95, 0.80, 1.0, 0.85, 0.9, 0.78)[k]; d = fondi(d, catena(p, *curva([(0.24 * s_, 0.55, 0.24 * c_), (0.48 * s_, 0.24, 0.48 * c_), (L * s_ * 0.92 + 0.10 * c_, 0.17, L * c_ * 0.92), (L * s_ + 0.16 * c_, -0.10, L * c_)], [0.15, 0.13, 0.085, 0.045]), 0.04), 0.09)
        pli = np.maximum(np.hypot(x, z) - 0.90 + 0.035 * (np.abs(np.mod(a / (2 * np.pi) * 8, 1) - 0.5) > 0.47), np.maximum(y - 0.15, -y - 0.35)); pli = consuma(pli, p, 0.030, 2.2, seme + 2, 0.03); d = np.minimum(d, pli)
        d = consuma(d, p, 0.020, 2.6, seme + 3, 0.02); d, s = _sassi(d, p, [(0.92, 0.40, 0.16), (-0.75, -0.66, 0.18), (-0.62, 0.80, 0.13)], seme + 4); return np.maximum(d, -y - 0.28), {"gemma": 0 * x, "rupe": 0 * x, "resta": s}
    POSATOI["fonte_glicine_" + "ab"[quale]] = A.posatoi(f, 2) or [[0.0, 3.9, 0.0]]; return A.forma(f, (-4.3, -0.30, -1.3), (4.3, 5.9, 1.9), 0.027 * GROSSO, 15000)


# ------------------------------------------------------------------ il glicine vero: grappoli e foglie, fogli piegati lungo la costola
class _Fogli:
    """Raccoglie petali e foglie: ognuno un foglio con due facce, i colori dei vertici (R luce, G 0 = secondo materiale)."""
    def __init__(self): self.P, self.Q, self.K, self.F, self.o = [], [], [], [], 0

    def metti(self, v, n, c, f):
        n = np.asarray(n, float); self.P.append(np.asarray(v, float)); self.Q.append(n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]); self.K.append(np.asarray(c, float)); self.F.append(np.asarray(f, int) + self.o); self.o += len(v)

    def petalo(self, base, verso, su, lungo, largo, colma, chiaro, g=1.0, punta=0.55):
        """Sei punti: la base, due spalle, due fianchi alti e la punta tonda. `verso`: dove va; `su`: il dritto; `colma`: quanto si imbarca."""
        d, u = np.asarray(verso, float), np.asarray(su, float); d = d / np.linalg.norm(d); u = u - d * (u @ d); u /= np.linalg.norm(u); w = np.cross(u, d); c = V(*base)
        v = np.array([c, c + d * lungo * 0.45 + w * largo * 0.5 + u * colma, c + d * lungo * 0.45 - w * largo * 0.5 + u * colma, c + d * lungo * 0.86 + w * largo * punta * 0.5 + u * colma * 0.7, c + d * lungo * 0.86 - w * largo * punta * 0.5 + u * colma * 0.7, c + d * lungo])
        n = np.array([u, u - w * 0.5, u + w * 0.5, u - w * 0.35 + d * 0.3, u + w * 0.35 + d * 0.3, u + d * 0.5]); k = np.stack([chiaro * np.array([0.50, 0.92, 0.92, 1.0, 1.0, 1.0]), np.full(6, g), np.ones(6), np.ones(6)], 1); f = [(0, 1, 2), (1, 3, 2), (2, 3, 4), (3, 5, 4)]
        self.metti(v, n, k, f); self.metti(v - u * 0.002, -n, k * V(0.72, 1, 1, 1), [q[::-1] for q in f])

    def chiudi(self):
        P, Q, K, F = np.vstack(self.P), np.vstack(self.Q), np.vstack(self.K), np.vstack(self.F); fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); giu = (fn * Q[F].mean(1)).sum(1) < 0; F[giu] = F[giu][:, ::-1]; return P, Q, np.clip(K, 0, 1), F


def grappolo(quale):
    """Un grappolo di glicine che pende: i fiori grandi e aperti in cima, i boccioli in fondo. Ogni fiore è una vela tonda che si alza e una barchetta più chiara sotto (il secondo materiale: di notte fa un filo di luce)."""
    caso = np.random.default_rng(360 + quale); lu, la, n = ((1.35, 0.205, 46), (0.92, 0.200, 34), (1.80, 0.205, 60))[quale]; T = _Fogli()
    for k in range(n):
        t = (k + 0.5) / n; g = np.pi * (1 + 5 ** 0.5) * k + caso.normal(0, 0.15); r = la * (1 - 0.86 * t ** 1.5) * (0.72 + 0.28 * liscio(0.0, 0.10, t)); s = 0.225 * (1 - 0.62 * t) * caso.uniform(0.88, 1.12); c = V(np.sin(g) * r + 0.035 * np.sin(t * 5 + quale), -0.05 - lu * t, np.cos(g) * r + 0.035 * np.cos(t * 4)); f = V(np.sin(g), 0, np.cos(g)); lu_ = 0.62 + 0.38 * caso.random()
        if t < 0.80:
            T.petalo(c, f * 0.45 + V(0, 1, 0), f * 1.0 - V(0, 0.45, 0), s * 1.0, s * 1.18, s * 0.16, lu_, 1.0, 0.72); T.petalo(c, f * 1.0 - V(0, 0.55, 0), f * 0.55 + V(0, 1, 0), s * 0.78, s * 0.62, s * 0.20, lu_, 0.0, 0.60)
        else:
            T.petalo(c, f * 0.5 - V(0, 1, 0), f, s * 1.25, s * 0.85, s * 0.25, lu_ * 0.86, 1.0, 0.5)
    y = np.array([0.02, -0.25, -0.70, -0.98]) * lu; ra = np.array([0.012, 0.085, 0.052, 0.004]); g = np.arange(5) * 2 * np.pi / 5; v = np.stack([np.outer(ra, np.sin(g)) + 0.035 * np.sin(-y / lu * 5 + quale)[:, None], np.repeat(y[:, None], 5, 1), np.outer(ra, np.cos(g)) + 0.035 * np.cos(-y / lu * 4)[:, None]], -1).reshape(-1, 3); nn = np.tile(np.stack([np.sin(g), 0 * g, np.cos(g)], 1), (4, 1)); f = []
    for i in range(3):
        for j in range(5): a_, b_ = i * 5 + j, i * 5 + (j + 1) % 5; f += [(a_, a_ + 5, b_), (b_, a_ + 5, b_ + 5)]
    T.metti(v, nn, np.tile([0.30, 0.9, 1, 1], (20, 1)), f); return T.chiudi()


def fronda(quale):
    """Le foglie del glicine: da un nodo del ramo partono quattro o cinque fronde che ricadono, ognuna con le foglioline a coppie e una in punta."""
    caso = np.random.default_rng(380 + quale); T = _Fogli()
    for k in range(5):
        g = 2 * np.pi * k / 5 + caso.uniform(-0.35, 0.35); f = V(np.sin(g), 0, np.cos(g)); w = V(np.cos(g), 0, -np.sin(g)); L = caso.uniform(0.46, 0.74); lu_ = caso.uniform(0.68, 1.0)
        def asta(t): return f * L * (0.92 * t - 0.12 * t * t) + V(0, 0.20 * np.sin(np.pi * min(t * 0.9, 1)) - 0.42 * L * t * t, 0)
        for i in range(4):
            t = 0.26 + 0.22 * i; c = asta(t); av = asta(t + 0.05) - c; av /= np.linalg.norm(av); s = 0.175 * (1 - 0.10 * i)
            for l in (-1, 1): T.petalo(c, w * l * 0.95 + av * 0.55 - V(0, 0.75, 0), V(0, 1, 0) + w * l * 0.65, s * 1.15, s * 0.58, s * 0.10, lu_ * caso.uniform(0.82, 1.05), 1.0 if (i + k) % 4 else 0.0, 0.55)
        T.petalo(asta(1.0), asta(1.0) - asta(0.9), V(0, 1, 0) + f * 0.3, 0.20, 0.090, 0.018, lu_, 1.0, 0.55)
        q = np.array([asta(t) for t in (0, 0.35, 0.7, 1.0)]); T.metti(np.vstack([q + w * 0.007, q - w * 0.007]), np.tile(V(0, 1, 0), (8, 1)), np.tile([0.5, 1.0, 1, 1], (8, 1)), [(i, i + 1, i + 4) for i in range(3)] + [(i + 1, i + 5, i + 4) for i in range(3)])
    return T.chiudi()


# ------------------------------------------------------------------ le aiuole, i conigli
def aiuola():
    """Il cordolo di un'aiuola: un giro di mezze lune ritte, una dentro l'altra come scaglie, e la terra smossa in mezzo."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z); d = 9e9 + 0 * x; n = 18
        for fila in (0, 1):
            u = np.mod(a / (2 * np.pi) * n + 0.5 * fila, 1) - 0.5; w = u * 2 * np.pi * 1.80 / n; R = 1.72 + 0.10 * fila; q = np.hypot(w, y - 0.06 + 0.06 * fila) - 0.335; lun = np.maximum(np.maximum(q, np.abs(r - R) - 0.055), -(np.hypot(w - 0.0, y - 0.21 + 0.06 * fila) - 0.225) + 0.0 - 9 * (np.abs(r - R) > 0.030) * (r < R)); lun = np.maximum(q, np.abs(r - R) - 0.055 + 0.030 * liscio(0.02, -0.02, np.hypot(w, y - 0.17 + 0.06 * fila) - 0.20) * (r > R)); d = np.minimum(d, lun * 0.9)
        d = np.minimum(d, np.maximum(np.hypot(np.maximum(np.abs(r - 1.76) - 0.11, 0), np.maximum(np.abs(y - 0.02) - 0.05, 0)) - 0.03, -y - 0.3)); d = consuma(d, p, 0.016, 3.4, 330, 0.02); terra = np.maximum(r - 1.72, y - 0.24 - 0.09 * rumore(p, 1.7, 331) - 0.05 * rumore(p, 5.5, 332) + 0.10 * liscio(1.2, 1.7, r)); suolo = terra < d; return np.maximum(np.minimum(d, terra), -y - 0.25), {"gemma": 0 * x, "rupe": 1.0 * suolo, "resta": np.where(suolo, 0.55, 1.0)}
    return scolpisci_fine(f, (-1.98, -0.26, -1.98), (1.98, 0.48, 1.98), 0.024 * GROSSO, 6500, luce=(0.04, 0.12, 0.30), largo=0.07, intera=60)


def coniglio():
    """Un coniglio di pietra seduto dritto, con le orecchie indietro: tiene fra le zampe una lanterna tonda come la luna, più grande della sua testa, e la guarda da sopra. La lanterna è traforata: dentro c'è il lume."""
    def f(p):
        x, y, z = p.T; q = specchia(p)
        d = ellissoide(p, (0, 0.62, -0.10), (0.36, 0.46, 0.37)); d = fondi(d, ellissoide(p, (0, 0.98, -0.02), (0.27, 0.34, 0.27)), 0.16); d = fondi(d, ellissoide(q, (0.27, 0.44, 0.02), (0.20, 0.27, 0.34), giro(0, -12)), 0.08)                                          # il corpo, le cosce raccolte
        d = fondi(d, capsula(q, V(0.29, 0.245, 0.02), V(0.25, 0.235, 0.44), 0.085, 0.075), 0.05); d = fondi(d, np.linalg.norm(p - V(0, 0.44, -0.50), axis=1) - 0.125 - 0.02 * (rumore(p, 9.0, 340) - 0.5), 0.04)                                                          # i piedi lunghi, la coda
        te = (p - V(0, 1.46, 0.10)) @ giro(0, 16); tq = specchia(te); d = fondi(d, ellissoide(te, (0, 0, 0.02), (0.205, 0.200, 0.250)), 0.07); d = fondi(d, ellissoide(te, (0, -0.055, 0.215), (0.115, 0.100, 0.110)), 0.06); d = fondi(d, ellissoide(tq, (0.105, -0.055, 0.12), (0.085, 0.085, 0.110)), 0.05)       # la testa, il muso, le guance
        for l, pg, ro in ((1, 16, 0), (-1, 9, 1)):                                                                 # le orecchie: una dritta all'indietro, l'altra piegata a metà
            P, R = curva([(l * 0.085, 0.16, -0.04), (l * 0.125, 0.40, -0.13), (l * 0.17, 0.64, -0.26), (l * 0.17 + 0.0, 0.84, -0.40)] if not ro else [(l * 0.085, 0.16, -0.04), (l * 0.14, 0.40, -0.10), (l * 0.25, 0.58, -0.10), (l * 0.40, 0.50, 0.02)], [0.050, 0.088, 0.090, 0.022]); e = catena(te, P, R, 0.02, (1.0, 1.0, 1.9)); e2 = catena(te - V(0, 0.0, 0.045), P, [k_ * 0.62 for k_ in R], 0.02, (1.0, 1.0, 1.9)); d = fondi(d, togli(e, e2, 0.02), 0.035)
        occ = np.linalg.norm(tq - V(0.150, 0.040, 0.150), axis=1); d = togli(d, occ - 0.052, 0.018); d = np.minimum(d, occ - 0.040); d = fondi(d, capsula(tq, V(0.105, 0.105, 0.195), V(0.195, 0.085, 0.120), 0.018, 0.014), 0.02); nas = ellissoide(te, (0, -0.005, 0.318), (0.036, 0.024, 0.022)); d = fondi(d, nas, 0.012); d = togli(d, capsula(te, V(0, -0.035, 0.335), V(0, -0.10, 0.315), 0.007, 0.007), 0.010); d = togli(d, capsula(tq, V(0, -0.10, 0.318), V(0.055, -0.115, 0.285), 0.007, 0.006), 0.010)       # gli occhi, il naso, la bocca spaccata
        # la collana di campanelli, e le zampe davanti attorno alla lanterna
        L = p - V(0, 0.80, 0.46); lr = np.linalg.norm(L, axis=1); la, lb = np.arctan2(L[:, 0], L[:, 2]), np.arcsin(np.clip(L[:, 1] / np.maximum(lr, 1e-6), -1, 1)); guscio = np.abs(lr - 0.330) - 0.030; u = la / (2 * np.pi) * 10; fori = 9e9 + 0 * x
        for fila, (b0, r0) in enumerate(((0.0, 0.082), (0.62, 0.060), (-0.62, 0.060))): w = np.mod(u + 0.5 * (fila > 0), 1) - 0.5; fori = np.minimum(fori, np.maximum(np.hypot(w * 2 * np.pi * 0.33 * np.cos(b0) / 10, (lb - b0) * 0.33) - r0, -(np.hypot(w * 2 * np.pi * 0.33 * np.cos(b0) / 10 - r0 * 0.45, (lb - b0) * 0.33) - r0 * 0.80)))
        guscio = np.maximum(guscio, -(fori + 0.004)); guscio = np.minimum(guscio, np.maximum(np.hypot(L[:, 0], L[:, 2]) - 0.115, np.abs(np.abs(L[:, 1]) - 0.335) - 0.045)); lume = lr - 0.215; d = np.minimum(d, guscio); zam = catena(q, *curva([(0.24, 1.10, 0.08), (0.37, 0.92, 0.24), (0.33, 0.76, 0.47), (0.19, 0.60, 0.70)], [0.100, 0.085, 0.072, 0.062]), 0.03); d = fondi(d, zam, 0.045)
        for k in (-1, 0, 1): d = togli(d, capsula(q, V(0.15 + 0.030 * k, 0.560, 0.775), V(0.19 + 0.030 * k, 0.640, 0.765), 0.007, 0.007), 0.012)
        pel = 0.010 * np.cos(np.arctan2(x, z) * 26 + 8 * rumore(p, 3.0, 341)) * liscio(0.03, 0.09, np.abs(lr - 0.33)) * liscio(1.30, 1.15, y); base = np.maximum(np.hypot(x, (z - 0.12) * 0.86) - 0.50, np.maximum(y - 0.17, -y - 0.3)) - 0.02; ba = np.arctan2(x, z - 0.12); base = base + 0.022 * np.maximum(0, np.cos(ba * 9)) ** 6 * (y < 0.15); d = np.minimum(d + pel, base); d = consuma(d, p, 0.008, 5.0, 342, 0.0); luce_ = lume < d; e = np.minimum(d, lume)
        e, s = _sassi(e, p, [(0.50, 0.42, 0.10), (-0.52, -0.10, 0.12)], 343); return np.maximum(e, -y - 0.26), {"gemma": 1.0 * luce_, "rupe": 1.0 * (np.abs(occ - 0.040) < 0.006) * (occ < 0.050), "resta": s}
    FIAMME["fonte_coniglio"] = [[0.0, 0.80, 0.46]]
    return scolpisci_fine(f, (-0.66, -0.28, -0.72), (0.66, 2.40, 0.92), 0.0155 * GROSSO, 9500, luce=(0.03, 0.09, 0.24), largo=0.05, intera=60)


FORME = {"fonte_vasca": vasca, "fonte_glicine_a": lambda: glicine(0), "fonte_glicine_b": lambda: glicine(1), "fonte_aiuola": aiuola, "fonte_coniglio": coniglio, **{"fonte_grappolo_" + "abc"[k]: (lambda k=k: grappolo(k)) for k in range(3)}, "fonte_fronda_a": lambda: fronda(0), "fonte_fronda_b": lambda: fronda(1), **{"fonte_luna_%d" % k: (lambda k=k: coppa(k / 4)) for k in range(5)}}
if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
