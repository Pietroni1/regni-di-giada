#!/usr/bin/env python3
"""La Torre del Guardiano Muto (Blocco 36). Da lontano è una torre mozza fra i pini: tonda, a corsi di conci, coi merli in cima. Da vicino è la testa di un guerriero di pietra sepolto fino alle spalle: la torre è lui. Dietro la
celata c'è un camminamento, e qualcuno ci va avanti e indietro con un lume. La bocca era spalancata; gliel'hanno murata, coi mattoni, e per questo è muto.

    python3 tools/effetti/luogo_torre.py --solo torre_testa --tieni CARTELLA --foto CARTELLA --viste=0:4,35:6 [--rifai]        # poi --dentro, e tools/banco/importa.sh   (GROSSO=2: passo doppio, per le prove)

Metri veri, y in alto, il volto verso +z, il piede nell'origine. Colori dei vertici: G = 0 sui mattoni della bocca (il secondo materiale), A = 0 su radici, legno e sassi.
"""
import os, sys
QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from oggetti import *  # noqa: F401,F403,E402
from oggetti import _sassi_ai_piedi, _spacco, principale  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "luogo_torre.glb"); DATI = os.path.join(QUI, "..", "..", "godot", "dati", "luogo_torre.json")
GROSSO = float(os.environ.get("GROSSO", "1"))


def _caso(i, j, seme):
    """Un numero fra 0 e 1 per ogni concio."""
    h = np.sin(i * 127.1 + j * 311.7 + seme * 74.7) * 43758.5453; return h - np.floor(h)


def _sassi(d, p, voci):
    """Sassi mezzi affondati ai piedi della forma: [(x, z, raggio)]. Rende (la distanza, 0 dove c'è un sasso e 1 altrove)."""
    e = _sassi_ai_piedi(d.copy(), p, [((x, 0.10 * r, z), (r * 1.15, r * 0.72, r * 0.92), 170 + k) for k, (x, z, r) in enumerate(voci)]); return e, np.where(e < d - 1e-6, 0.0, 1.0)


def _conci(a, r, y, alto, largo, seme, fuga=0.030, mosso=0.035):
    """La muratura: corsi sfalsati di conci. `a` angolo, `r` raggio dove si misura la larghezza. Rende (quanto si scava nelle fughe, quanto sporge ogni concio)."""
    n = np.maximum(np.round(2 * np.pi * r / largo), 3); j = np.floor(y / alto); u = a / (2 * np.pi) * n + 0.5 * (j % 2) + 0.18 * (_caso(j, 0 * j, seme) - 0.5); i = np.floor(u); du = np.minimum(u - i, 1 - u + i) * 2 * np.pi * r / n; v = y / alto; dv = np.minimum(v - j, 1 - v + j) * alto
    return np.exp(-(np.minimum(du, dv) / fuga) ** 2), mosso * (_caso(i % n, j, seme + 1) - 0.5) + 0.35 * mosso * ((u - i - 0.5) * (_caso(i % n, j, seme + 2) - 0.5) + (v - j - 0.5) * (_caso(i % n, j, seme + 3) - 0.5)) * 2


# --- le misure del volto, tutte in un posto: servono alla testa, ai mattoni e al lume
BOCCA = V(0.0, 4.02, 2.62)                     # il mezzo della bocca spalancata
LARGA, ALTA = 0.98, 0.80                       # mezza larghezza e mezza altezza
FERITOIA = (0.42, 1.66, 7.04, 0.20, 0.25)      # la celata: da x a x, altezza al naso, di quanto scende verso fuori (è uno sguardo stanco), mezza altezza
CAMMINO = (1.20, 2.86)                         # il camminamento dietro la celata, fra questi due raggi: il lume corre a 2,45, alto 7,35, perché chi sta sotto lo veda dalle feritoie


def _piega_corno(l):
    """Il corno: esce dalla tempia, va in fuori e in avanti, poi sale."""
    return curva([(l * 2.75, 8.05, 0.25), (l * 3.75, 8.10, 0.42), (l * 4.62, 8.62, 0.72), (l * 5.02, 9.62, 0.95), (l * 4.88, 10.75, 1.02), (l * 4.42, 11.65, 0.88)], [0.66, 0.60, 0.51, 0.39, 0.24, 0.07])


def _corno(p, punti, raggi, seme):
    d = catena(p, punti, raggi, 0.03); P = np.array(punti); k = np.argmin(((p[:, None] - P[None]) ** 2).sum(-1), axis=1) / (len(P) - 1.0); L = np.linalg.norm(np.diff(P, axis=0), axis=1).sum(); return d - 0.030 * np.maximum(0, np.cos(2 * np.pi * k * L / 0.36)) ** 3 * (1 - 0.6 * k) + 0.012 * (rumore(p, 5.0, seme) - 0.5)


def testa():
    corno_p, corno_r = _piega_corno(1); mozzo_p, mozzo_r = _piega_corno(-1)
    def f(p):
        x, y, z = p.T; q = specchia(p); ax = q[:, 0]; a = np.arctan2(x, z); r = np.hypot(x, z); caso = rumore(p, 0.55, 141)
        # il collo: una torre vera, a corsi; sotto, il gorgiale largo che sta sulla terra
        rc = np.interp(y, [-0.6, 0.0, 0.7, 2.2, 3.4, 4.6], [2.78, 2.74, 2.58, 2.44, 2.46, 2.60]); collo = np.maximum(np.hypot(x, z / 0.97) - rc, np.maximum(y - 5.2, -y - 0.6))
        gola = np.maximum(np.hypot(r - 2.80, (y - 0.12) * 0.72) - 0.36, -y - 0.6); collo = np.minimum(collo, gola)
        # il volto: mascella larga, mento avanti, zigomi, le pieghe attorno alla bocca che urla
        volto = ellissoide(p, (0, 5.35, 0.40), (2.52, 3.10, 2.42)); volto = fondi(volto, ellissoide(p, (0, 3.55, 0.98), (1.95, 1.22, 1.95)), 0.55); volto = fondi(volto, ellissoide(p, (0, 3.00, 1.98), (0.95, 0.56, 1.02)), 0.34)
        volto = fondi(volto, ellissoide(q, (1.42, 5.55, 1.92), (0.74, 0.56, 0.70), giro(2, -14)), 0.30)                                                                # gli zigomi
        for s, b in ((-1, 0.0), (1, 0.0)):
            volto = fondi(volto, capsula(p, V(s * 0.52, 5.72, 2.92), V(s * 1.46, 4.32, 2.30), 0.17, 0.12), 0.24)                                                      # le pieghe dal naso agli angoli
            volto = togli(volto, capsula(p, V(s * 0.74, 5.66, 3.10), V(s * 1.70, 4.10, 2.40), 0.10, 0.09), 0.14)
        naso = catena(p, [(0, 7.25, 2.62), (0, 6.45, 2.98), (0, 5.78, 3.36), (0, 5.50, 3.36)], [0.24, 0.30, 0.38, 0.30], 0.10); naso = fondi(naso, ellissoide(q, (0.33, 5.52, 2.98), (0.25, 0.22, 0.36)), 0.12); volto = fondi(volto, naso, 0.12)
        volto = togli(volto, ellissoide(q, (0.21, 5.30, 3.14), (0.115, 0.10, 0.19)), 0.05)                                                                             # le narici
        # la bocca spalancata: le labbra tirate, il buco, i denti di sopra che premono sui mattoni
        bx, by = x / LARGA, (y - BOCCA[1]) / ALTA; g = np.hypot(bx, by); bocca = (g - 1) * ALTA * 0.94
        labbra = np.hypot(np.maximum(np.abs(bocca - 0.12) - 0.03, 0), np.maximum(np.abs(z - (2.72 - 0.30 * bx ** 2)) - 0.10, 0)) - 0.155; volto = fondi(volto, labbra, 0.10); volto = togli(volto, np.maximum(bocca, 1.90 - z), 0.06)
        dn = np.clip(np.round(x / 0.29), -3, 3); denti = np.maximum(np.hypot(np.maximum(np.abs(x - dn * 0.29) - 0.075, 0), np.maximum(np.abs(z - (2.56 - 0.22 * bx ** 2)) - 0.05, 0)) - 0.065, np.maximum(BOCCA[1] + 0.30 + 0.05 * _caso(dn, 0 * dn, 5) - y, y - 4.95)); denti = np.where(dn == 2, np.maximum(denti, BOCCA[1] + 0.47 - y), denti); volto = np.minimum(volto, denti)
        d = fondi(collo, volto, 0.10)
        # l'elmo: il coppo, la fascia, la celata che scende sul naso, le guance di pietra appese alle tempie
        coppo = np.maximum(ellissoide(p, (0, 7.35, 0.10), (2.96, 2.60, 2.86)), y - 9.05); tuba = np.maximum(np.hypot(x, z - 0.05) - np.interp(y, [6.3, 7.4, 8.4, 9.3], [2.86, 2.95, 2.86, 2.74]), np.maximum(6.35 - y + 0.0 * x, y - 9.30)); elmo = np.minimum(coppo, tuba)
        cel = np.maximum(np.hypot(x, z - 0.10) - 3.12, np.maximum(np.abs(a) - 1.18, np.maximum(y - 7.98, 6.42 - y + 0.52 * np.exp(-(x / 0.42) ** 2) * -1.0 + 0.10 * np.cos(np.clip(a, -1.2, 1.2) * 2.4)))); cel = cel - 0.02
        elmo = np.minimum(elmo, cel); fas = np.hypot(np.maximum(np.abs(np.hypot(x, z - 0.06) - 3.02) - 0.10, 0), np.maximum(np.abs(y - 8.18) - 0.15, 0)) - 0.075; elmo = np.minimum(elmo, fas)
        borchie = np.linalg.norm(np.stack([(np.mod(a / (2 * np.pi) * 22 + 0.5, 1) - 0.5) * 2 * np.pi * 3.15 / 22, y - 8.18, np.hypot(x, z - 0.06) - 3.17], 1), axis=1) - 0.150; elmo = np.minimum(elmo, borchie)
        cresta = np.maximum(np.hypot(np.maximum(np.abs(x) - 0.17, 0), 0 * x) - 0.06, np.maximum(np.hypot(y - 7.35, z - 0.10) - 3.42 - 0.13 * np.cos(np.arctan2(z, y - 7.35) * 22), 8.3 - y)); elmo = np.minimum(elmo, np.maximum(cresta, 0.6 - z))      # la cresta bassa sulla fronte
        gu = np.hypot(q[:, 0] - 0.0, z - 0.10); ag = np.arctan2(q[:, 0], z - 0.10); guancia = np.maximum(np.abs(gu - 2.86) - 0.15, np.maximum(y - 6.62, np.maximum(3.55 - y + 1.6 * np.abs(ag - 1.30) ** 1.5, np.abs(ag - 1.34) - 0.40 - 0.10 * np.sin((y - 3.5) * 1.7)))); guancia = np.where(p[:, 0] > 0, guancia, np.maximum(guancia, -_spacco(p, (-2.6, 5.05, 1.0), (0.15, -1, 0.25), 142, 0.30) * -1.0)); elmo = np.minimum(elmo, guancia)
        d = np.minimum(d, elmo)
        # gli occhi: due feritoie vere, che danno sul camminamento
        x0, x1, y0, giu, h = FERITOIA; t = np.clip((ax - x0) / (x1 - x0), 0, 1); occ = np.maximum(np.maximum(x0 - ax, ax - x1), np.abs(y - (y0 - giu * t ** 1.3)) - h * (1.0 - 0.30 * t)); occ = np.maximum(occ, 1.0 - z); d = togli(d, occ, 0.05)
        cavo = np.maximum(np.hypot(x, z) - CAMMINO[1], np.maximum(CAMMINO[0] - np.hypot(x, z), np.maximum(np.abs(y - 7.15) - 0.80, (np.abs(a) - 1.02) * 2.4))); d = np.maximum(d, -cavo)
        # in cima: il parapetto coi merli, mezzo crollato dietro a sinistra; dentro c'è terra, e ci è cresciuto un pino
        rr = np.hypot(x, z - 0.05); m = np.mod(a / (2 * np.pi) * 11, 1) - 0.5; par = np.maximum(np.abs(rr - 2.62) - 0.24, np.maximum(9.1 - y, y - 9.62)); merli = np.maximum(np.maximum(np.abs(rr - 2.66) - 0.27, np.abs(m) * 2 * np.pi * 2.66 / 11 - 0.47), np.maximum(9.1 - y, y - 10.50 - 0.10 * np.cos(m * 6)))
        cor = np.minimum(par, merli); cor = np.maximum(cor, _spacco(p, (-1.4, 9.55, -1.5), (-0.55, 0.62, -0.55), 143, 0.55)); men = np.maximum(np.abs(rr - 2.90) - 0.26, np.maximum(np.abs(np.mod(a / (2 * np.pi) * 22, 1) - 0.5) * 2 * np.pi * 2.9 / 22 - 0.17, np.maximum(8.50 - y + 0.9 * (rr - 2.62), y - 9.32))); d = np.minimum(d, np.minimum(cor, men))
        # i corni: quello di destra c'è ancora, dell'altro resta il mozzo
        d = np.minimum(d, _corno(p, corno_p, corno_r, 144)); mz = np.maximum(_corno(p, mozzo_p, mozzo_r, 145), _spacco(p, (-3.55, 8.10, 0.4), (-1, 0.25, 0.2), 146, 0.30)); d = np.minimum(d, mz)
        d = fondi(d, np.hypot(np.hypot(y - 8.05, z - 0.25) - 0.70, ax - 2.78) - 0.16, 0.05)                                                                            # il collare alla radice dei corni
        # la porta, nel collo sotto il mento: gli stipiti, l'arco, i gradini consumati
        px, py = np.abs(x), y; arco = np.where(py > 1.62, np.hypot(x, py - 1.62) - 0.66, px - 0.66); d = np.minimum(d, np.maximum(np.abs(arco - 0.20) - 0.17, np.maximum(np.abs(z - 2.42) - 0.42, -y - 0.5))); d = np.maximum(d, -np.maximum(arco, np.maximum(2.12 - z, -y + 0.16)))
        for k, (zz, h_) in enumerate(((3.32, 0.10), (2.92, 0.21))): d = np.minimum(d, np.hypot(np.maximum(np.hypot(x * 0.72, np.maximum(z - zz + 0.55, 0)) - 0.62, 0), np.maximum(np.abs(y - h_ / 2 + 0.16) - h_ / 2 - 0.16 + 0.045 * np.exp(-(x / 0.42) ** 2) + 0.05, 0)) - 0.05)
        # i corsi di conci: fitti sul collo, larghi e bassi sull'elmo, appena segnati sul volto
        su_volto = liscio(0.20, -0.08, volto - np.minimum(collo, elmo)) * (y > 2.6); f1, s1 = _conci(a, 2.5 + 0 * y, y + 0.03 * np.sin(a * 3), 0.52, 0.98, 147); f2, s2 = _conci(a, 2.9 + 0 * y, y - 0.12, 0.62, 1.24, 148); alto_ = y > 6.30; fuga = np.where(alto_, f2, f1); spo = np.where(alto_, s2, s1); liberi = np.minimum(np.abs(borchie), np.abs(_corno(p, corno_p, corno_r, 144))) > 0.03
        d = d + liberi * (0.050 * fuga * (1 - 0.62 * su_volto) - spo * (1 - 0.8 * su_volto)); d = consuma(d, p, 0.045, 1.5, 149, 0.10 * (1 - su_volto) * liscio(0.40, 0.52, caso))
        # le crepe grandi: una dalla tempia allo zigomo, l'altra che sale dal mento
        for pu, w in (([(-1.95, 8.0, 2.2), (-1.35, 6.9, 2.7), (-1.62, 6.1, 2.5), (-1.12, 5.2, 2.7), (-1.30, 4.6, 2.4)], 0.050), ([(0.55, 2.6, 2.9), (0.72, 3.1, 2.9), (1.12, 3.6, 2.6), (1.25, 4.4, 2.5)], 0.040)): d = togli(d, catena(p, pu, [w, w * 1.3, w, w * 0.9, w * 0.5][:len(pu)], 0.0, (1, 1, 0.16)) * 0.6, 0.03)
        # i mattoni che gli hanno messo in bocca e la porta sono a parte (`bocca_murata`, `porta`), a passo fine: qui restano i due vani
        # le radici del pino: gli scendono sulla fronte e sulle tempie come capelli
        rad = 9e9 + 0 * x
        for pu, ra in CAPELLI: rad = np.minimum(rad, catena(p, pu, ra, 0.02))
        rad = rad - 0.014 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 60 + y * 7); radice = rad < d; d = fondi(d, rad, 0.05); terra = np.maximum(np.hypot(x, z) - 2.45, np.maximum(8.6 - y, y - 9.42 - 0.30 * rumore(p, 0.9, 151))); d = np.minimum(d, terra)
        s_, resta = _sassi(d, p, [(2.95, 1.55, 0.42), (-2.55, 2.15, 0.36), (3.05, -0.9, 0.46), (-3.0, -0.6, 0.40), (0.6, -3.0, 0.42)])
        return np.maximum(s_, -y - 0.35), {"gemma": 0 * x, "rupe": np.where(radice, 1.0, np.where(terra < d + 0.03, 0.9, 0.0)), "resta": resta}
    FIAMME["torre_testa"] = [[0.0, 6.90, 0.0]]; POSATOI["torre_testa"] = [[1.9, 10.55, 1.85], [-0.75, 10.55, 2.55], [4.42, 11.68, 0.88], [2.62, 10.55, -0.35]]
    return scolpisci_fine(f, (-4.2, -0.4, -3.4), (5.5, 11.9, 4.0), 0.050 * GROSSO, 44000, luce=(0.10, 0.30, 0.80), largo=0.12, intera=60, peso_colori=0.6)


def _capelli():
    """Le radici, dall'orlo in giù: davanti si aprono attorno alla celata, di lato e dietro scendono fino al collo."""
    caso = np.random.default_rng(152); tutti = []
    for a0, giu, r0 in ((-0.62, 6.55, 0.15), (-0.30, 7.75, 0.11), (0.16, 7.55, 0.13), (0.46, 6.75, 0.12), (0.95, 5.0, 0.17), (1.30, 6.2, 0.11), (-1.02, 4.7, 0.16), (-1.75, 3.6, 0.18), (1.95, 3.3, 0.19), (2.5, 4.4, 0.14), (3.05, 2.2, 0.20), (-2.35, 2.9, 0.17), (-2.9, 4.9, 0.13)):
        P, a = [], a0; ys = np.arange(9.75, giu, -0.42)
        for k, y in enumerate(ys):
            r = np.interp(y, [2.0, 3.4, 5.2, 6.4, 7.9, 8.2, 8.5, 9.2, 9.5, 9.8], [2.50, 2.50, 2.66, 3.08, 3.12, 3.24, 3.04, 3.18, 2.92, 2.55]) if abs(a) < 1.3 else np.interp(y, [2.0, 4.6, 6.3, 8.0, 8.2, 8.5, 9.2, 9.5, 9.8], [2.50, 2.66, 2.94, 2.96, 3.22, 2.98, 3.18, 2.92, 2.55]); a += caso.normal(0, 0.055); P.append((float(np.sin(a) * (r + 0.02)), float(y), float(np.cos(a) * (r + 0.02))))
        n = len(P); tutti.append(([(float(np.sin(a0) * 1.5), 9.72, float(np.cos(a0) * 1.5))] + P, [r0 * 1.25] + [r0 * (1 - 0.82 * k / n) for k in range(n)]))
        if n > 6:                                                                                  # un ramo che si stacca a metà
            m = n // 2; b, B = a0 + 0.10, []
            for k, y in enumerate(ys[m:m + 5]): b += 0.075 * (1 if a0 > 0 else -1); q = np.array(P[m + min(k, n - m - 1)]); r = np.hypot(q[0], q[2]); g = np.arctan2(q[0], q[2]) + 0.07 * (k + 0.2) * (1 if a0 > 0 else -1); B.append((float(np.sin(g) * r), float(y), float(np.cos(g) * r)))
            tutti.append((B, [r0 * 0.55 * (1 - 0.8 * k / 5) for k in range(len(B))]))
    return tutti


CAPELLI = _capelli()


def bocca_murata():
    """I mattoni che gli hanno messo in bocca, nelle coordinate della testa: corsi storti, posati in fretta, la malta che trabocca e cola. Uno l'ha spinto fuori lui, e un altro non c'è più: di lì passa il fiato."""
    def f(p):
        x, y, z = p.T; bx, by = x / LARGA, (y - BOCCA[1]) / ALTA; vano = (np.hypot(bx, by) - 1) * ALTA * 0.94 - 0.06; H, W = 0.205, 0.43; piano = 2.36 - 0.20 * bx ** 2; mat = 9e9 + 0 * x
        yy = y - 3.02 + 0.045 * np.sin(x * 2.6 + 0.8); j = np.floor(yy / H); u = x / W + 0.5 * (j % 2) + 0.16 * np.sin(j * 2.3); i = np.floor(u); via = (i == 0) & (j == 5); fuori = (i == -2) & (j == 4)
        c1, c2, c3 = _caso(i, j, 11), _caso(i, j, 12), _caso(i, j, 13); lx, ly = (u - i - 0.5) * W, yy - (j + 0.5) * H; sto = 0.16 * (c1 - 0.5); rx, ry = lx + sto * ly, ly - sto * lx; rz = z - piano - 0.085 * (c2 - 0.45) - 0.24 * fuori + 0.22 * (c3 - 0.5) * lx
        mat = np.linalg.norm(np.maximum(np.abs(np.stack([rx, ry, rz], 1)) - V(W / 2 - 0.042, H / 2 - 0.036, 0.12), 0), axis=1) - 0.020; mat = consuma(mat, p, 0.012, 5.0, 160, 0.0); mat = np.where(via, 9.0, mat)
        malta = z - piano - 0.055 + 0.085 * rumore(p, 4.0, 161) - 0.075 * liscio(0.030, 0.0, np.minimum(W / 2 - np.abs(lx), H / 2 - np.abs(ly))) * liscio(0.35, 0.65, rumore(p, 2.2, 162)); buco = np.maximum(np.abs(rx) - W / 2 + 0.03, np.abs(ry) - H / 2 + 0.02); malta = np.where(via, np.maximum(malta, -np.maximum(buco, 1.72 - z)), malta)
        cola = 9e9 + 0 * x
        for cx, cy, lu in ((-0.52, 4.22, 0.34), (0.16, 3.80, 0.26), (0.55, 4.05, 0.40), (-0.22, 3.62, 0.18)): cola = np.minimum(cola, capsula(p, V(cx, cy, 2.36 - 0.20 * (cx / LARGA) ** 2 + 0.115), V(cx + 0.02, cy - lu, 2.36 - 0.20 * (cx / LARGA) ** 2 + 0.105), 0.022, 0.034))
        malta = fondi(malta, cola, 0.03); d = np.minimum(mat, malta); return np.maximum(np.maximum(d, vano), 1.62 - z), {"gemma": 1.0 * (mat <= malta), "rupe": 0 * x, "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-1.08, 3.14, 1.58), (1.08, 4.90, 2.86), 0.021 * GROSSO, 5200, luce=(0.03, 0.08, 0.20), largo=0.05, intera=60)


def porta():
    """La porta nel collo, sotto il mento: cinque tavole, due bandelle di ferro coi chiodi che finiscono a ricciolo, l'anello, e uno sportellino all'altezza degli occhi, chiuso. In basso il legno è marcito."""
    def f(p):
        x, y, z = p.T; arco = np.where(y > 1.62, np.hypot(x, y - 1.62) - 0.655, np.abs(x) - 0.655); T = 1.31 / 5; i = np.clip(np.floor((x + 0.655) / T), 0, 4); lx = x + 0.655 - (i + 0.5) * T; c = _caso(i, 0 * i, 21)
        ass = np.maximum(np.hypot(np.maximum(np.abs(lx) - T / 2 + 0.022, 0), np.maximum(np.abs(z - 2.185 - 0.020 * (c - 0.5)) - 0.045, 0)) - 0.016, arco); ass = ass + 0.007 * np.sin(lx * 95 + 6 * rumore(p * V(3, 0.7, 1), 1.0, 170) + i) * liscio(0.2, 0.7, rumore(p * V(2, 0.6, 1), 1.0, 171)); ass = np.maximum(ass, 0.17 + 0.13 * _caso(i, 0 * i, 22) * np.abs(np.sin(lx * 31 + i * 2.1)) - y)
        ferro = 9e9 + 0 * x
        for yb in (0.58, 1.56):
            ferro = np.minimum(ferro, np.maximum(np.hypot(np.maximum(np.abs(y - yb - 0.012 * np.sin(x * 9)) - 0.050 * liscio(0.52, -0.30, x) - 0.012, 0), np.maximum(np.abs(z - 2.262) - 0.012, 0)) - 0.010, np.maximum(arco + 0.03, x - 0.36)))
            for l in (-1, 1): ferro = np.minimum(ferro, np.hypot(np.hypot(x - 0.36, y - yb - l * 0.070) - 0.062, z - 2.262) - 0.017)
            for k in range(4): ferro = np.minimum(ferro, np.linalg.norm(p - V(-0.52 + 0.24 * k, yb, 2.282), axis=1) - 0.026)
        q = p - V(0.44, 1.06, 2.285); ferro = np.minimum(ferro, np.hypot(np.hypot(q[:, 0], q[:, 1] + 0.085) - 0.085, q[:, 2] - 0.012) - 0.015); ferro = np.minimum(ferro, np.maximum(np.hypot(q[:, 0], q[:, 1]) - 0.052, np.abs(q[:, 2] + 0.01) - 0.020)); sp = np.maximum(np.abs(x + 0.02) - 0.15, np.abs(y - 1.80) - 0.085)
        spo = np.minimum(np.maximum(sp, np.abs(z - 2.262) - 0.022), np.maximum(np.abs(sp) - 0.018, np.abs(z - 2.262) - 0.034)); d = np.minimum(ass, np.minimum(ferro, spo)); return np.maximum(d, 0.12 - y), {"gemma": 1.0 * (ferro <= ass), "rupe": 1.0 * (ass < ferro) * (spo > ass), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.70, 0.10, 2.08), (0.70, 2.32, 2.34), 0.0145 * GROSSO, 4200, luce=(0.02, 0.05, 0.14), largo=0.03, intera=60)


def corno_caduto():
    """Il corno che manca, in due pezzi, dove la frana l'ha portato. Quello grosso è disteso ad arco: ci si passa accanto, non sotto."""
    P, R = curva([(-1.55, 0.22, -0.30), (-0.75, 0.52, 0.02), (0.15, 0.66, 0.14), (1.00, 0.46, -0.05), (1.72, 0.10, -0.42)], [0.52, 0.47, 0.38, 0.26, 0.08])
    def f(p):
        d = _corno(p, P, R, 153); d = np.maximum(d, _spacco(p, (-1.45, 0.3, -0.25), (-1, 0.05, -0.35), 154, 0.32)); d = consuma(d, p, 0.03, 2.4, 155, 0.05); d, r = _sassi(d, p, [(-1.35, 0.45, 0.30), (0.4, -0.45, 0.26), (1.05, 0.42, 0.20)]); return np.maximum(d, -p[:, 1] - 0.30), {"gemma": 0 * p[:, 0], "rupe": 0 * p[:, 0], "resta": r}
    return scolpisci_fine(f, (-2.2, -0.32, -1.1), (2.0, 1.35, 0.95), 0.030 * GROSSO, 5200, luce=(0.06, 0.18, 0.45), largo=0.10, intera=40)


def merlo_caduto():
    """Un merlo intero venuto giù dal parapetto, piantato di spigolo, con due conci accanto."""
    def f(p):
        w = (p - V(0, 0.46, 0)) @ giro(2, 24) @ giro(0, 16); d = scatola(w, (0, 0, 0), (0.50, 0.66, 0.27), 0.05); d = np.minimum(d, scatola(w, (0, 0.62, 0), (0.56, 0.09, 0.33), 0.04)); d = np.maximum(d, _spacco(w, (0.12, -0.46, 0), (-0.45, -1, 0.1), 156, 0.25)); d = np.minimum(d, scatola((p - V(0.78, 0.14, 0.30)) @ giro(1, 34) @ giro(2, -9), (0, 0, 0), (0.34, 0.22, 0.24), 0.04)); d = np.minimum(d, scatola((p - V(-0.62, 0.08, -0.36)) @ giro(1, -20) @ giro(0, 14), (0, 0, 0), (0.28, 0.20, 0.23), 0.04))
        d = consuma(d, p, 0.030, 3.4, 157, 0.05); d, r = _sassi(d, p, [(-0.55, 0.42, 0.20), (0.35, -0.52, 0.18), (1.1, -0.12, 0.14)]); return np.maximum(d, -p[:, 1] - 0.30), {"gemma": 0 * p[:, 0], "rupe": 0 * p[:, 0], "resta": r}
    return scolpisci_fine(f, (-1.2, -0.32, -1.0), (1.45, 1.45, 0.9), 0.026 * GROSSO, 3200, luce=(0.05, 0.15, 0.36), largo=0.09, intera=40)


def spalla():
    """La spalla che esce dalla collina: lo spallaccio a tre lame coi chiodi, la faccia di una bestia sul davanti, e l'erba che ci è cresciuta sopra (il dorso resta piatto e terroso: la copre il prato)."""
    def f(p):
        x, y, z = p.T; r = np.sqrt((x / 1.95) ** 2 + ((y + 0.55) / 1.95) ** 2 + (z / 2.55) ** 2); d = (r - 0.93) * 1.9; u = np.arctan2(-x, y + 0.55)
        for k, (g, s) in enumerate(((0.10, 1.03), (0.62, 1.00), (1.10, 0.965))): lam = np.maximum((r - s) * 1.9, np.maximum(u - g - 0.60, -u + g - (9.0 if k == 0 else 0.10))); orlo = np.hypot((r - s) * 1.95, (u - g - 0.60) * 1.9) - 0.075; ch = np.linalg.norm(np.stack([(r - s) * 1.95, (u - g - 0.44) * 1.9, (np.mod(z / 0.56, 1) - 0.5) * 0.56], 1), axis=1) - 0.085; d = np.minimum(d, np.minimum(lam, np.minimum(orlo, ch)))
        muso = (p - V(-0.55, 0.62, 2.02)) @ giro(1, -14) @ giro(0, 22) / 1.35; mx = np.abs(muso[:, 0]); m = ellissoide(muso, (0, 0, 0), (0.52, 0.44, 0.40)); m = fondi(m, ellissoide(muso, (0, -0.14, 0.28), (0.30, 0.20, 0.30)), 0.10); mq = np.stack([mx, muso[:, 1], muso[:, 2]], 1); m = fondi(m, capsula(mq, V(0.10, 0.17, 0.34), V(0.42, 0.28, 0.16), 0.085, 0.060), 0.05); m = togli(m, ellissoide(mq, (0.21, 0.08, 0.33), (0.105, 0.065, 0.10)), 0.03); m = fondi(m, ellissoide(mq, (0.40, 0.42, -0.02), (0.13, 0.20, 0.09), giro(2, -24)), 0.05); m = togli(m, capsula(muso, V(-0.22, -0.22, 0.50), V(0.22, -0.22, 0.50), 0.030, 0.030), 0.03); m = np.minimum(m, np.hypot(np.hypot(muso[:, 0], muso[:, 1] + 0.42) - 0.20, muso[:, 2] - 0.42) - 0.048); d = fondi(d, m * 1.35, 0.05)            # il mascherone, con l'anello in bocca
        d = consuma(d, p, 0.035, 2.2, 158, 0.06); terra = np.maximum((r - 1.055 - 0.05 * rumore(p, 1.6, 159)) * 1.9, np.maximum(-(x * 0.75 + y * 0.15 - z * 0.30 - 0.35 - 0.5 * (rumore(p, 0.9, 160) - 0.5)), -9)); erba = terra < d; d = np.minimum(d, terra); d, s = _sassi(d, p, [(-1.7, 1.2, 0.34), (-1.95, -0.4, 0.28), (-0.6, 2.45, 0.30)]); return np.maximum(d, -y - 0.35), {"gemma": 0 * x, "rupe": 1.0 * erba, "resta": s}
    return scolpisci_fine(f, (-2.4, -0.38, -2.9), (2.3, 1.75, 2.95), 0.036 * GROSSO, 9000, luce=(0.07, 0.22, 0.55), largo=0.11, intera=60)


def cesta():
    """La cesta che chi sta lassù cala con la corda: dentro ci vuole il pane, la verdura, quello che uno gli porta. Appesa per il manico: l'origine è il nodo."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z); w = y + 0.52; R = np.interp(w, [-0.02, 0.05, 0.30], [0.150, 0.180, 0.235]); tr = 0.010 * np.cos(a * 22) * np.cos(np.pi * w / 0.034)
        d = np.maximum(np.maximum(r - R - tr, 0.018 - w * 0 + (R - 0.026 - r) * (w > 0.03) - 0.018), np.maximum(w - 0.29, -w)); orl = np.hypot(r - 0.238, w - 0.29) - 0.021 - 0.006 * np.cos(a * 30 + 4 * np.cos(a * 15)); d = np.minimum(d, orl)
        man = np.hypot(np.hypot(x / 0.235, np.maximum(y + 0.23, 0) / 0.225) - 1, 0 * z) * 0.22; man = np.hypot(np.where(y > -0.23, man, np.hypot(np.abs(x) - 0.235, y + 0.23)), z) - 0.017 - 0.004 * np.cos(np.arctan2(y + 0.23, x) * 40); d = np.minimum(d, man); d = np.minimum(d, ellissoide(p, (0, 0.01, 0), (0.040, 0.050, 0.036)))
        pane = np.minimum(capsula(p, V(-0.08, -0.29, -0.09), V(0.15, -0.17, 0.02), 0.062, 0.055), ellissoide(p, (-0.10, -0.26, 0.08), (0.10, 0.075, 0.085))); mele = np.minimum(np.linalg.norm(p - V(0.07, -0.225, 0.12), axis=1) - 0.052, np.linalg.norm(p - V(0.01, -0.235, 0.165), axis=1) - 0.047)
        e = np.minimum(d, np.minimum(pane, mele)); return e, {"gemma": 1.0 * (mele <= e), "rupe": 1.0 * (pane <= e), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.29, -0.56, -0.29), (0.29, 0.08, 0.29), 0.0065, 2600, luce=(0.012, 0.04, 0.12), largo=0.02, intera=40)


def corda():
    """Un metro di corda che pende dall'origine: chi la monta la allunga."""
    def f(p):
        x, y, z = p.T; a = np.arctan2(x, z); d = np.maximum(np.hypot(x, z) - 0.0165 - 0.0035 * np.cos(a * 3 + y * 60), np.maximum(y, -y - 1.0)); return d, {"gemma": 0 * x, "rupe": 0 * x, "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.03, -1.01, -0.03), (0.03, 0.01, 0.03), 0.005, 420, luce=(0.004, 0.01, 0.02), largo=0.01)


FORME = {"torre_testa": testa, "torre_bocca": bocca_murata, "torre_porta": porta, "torre_cesta": cesta, "torre_corda": corda, "torre_corno": corno_caduto, "torre_merlo": merlo_caduto, "torre_spalla": spalla}
if __name__ == "__main__":
    principale(FORME, USCITA, DATI)
