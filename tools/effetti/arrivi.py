#!/usr/bin/env python3
"""Gli arrivi di tre mappe lontane, scolpiti come le rovine delle Vestigia (rovine.py). Ognuna dice subito dove si è arrivati:

- la Selva dei Mille Steli: il Cantore, una faccia grande come una casa scavata nella rupe, a occhi chiusi, che canta; la via gli passa per la bocca, e la sua
  corona è un organo di canne;
- la Distesa dei Venti Rossi: lo scheletro di un cobra immenso, mezzo affondato nella sabbia. Si arriva fra le sue costole, dove le carovane fanno campo;
- il Lago del Cielo Capovolto: due loti di marmo alti come alberi che si inchinano a chi passa, e in mezzo al lago un mezzo anello di pietra riparato con
  l'oro: lo specchio dell'acqua gli dà l'altra metà.

    python3 tools/effetti/arrivi.py                                   scrive godot/modelli/arrivi.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/arrivi.py --solo cantore --foto cartella    l'anteprima di quelle dette
    python3 tools/effetti/arrivi.py --solo cantore --dentro           le rifà dentro il file, senza toccare le altre

Colori dei vertici come per le statue: R = luce nelle pieghe, G = 0 dove il materiale è un altro, B = spigoli, A = 0 il terzo materiale (radici, corde).
Assi: y in alto, il piede a y = 0, davanti = -z (chi arriva cammina verso +z). Metri veri.
"""
import argparse, multiprocessing, os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, giro, scatola, scrivi_glb, togli  # noqa: E402
from rada import snellisci  # noqa: E402
from statue import Pezzi, foto, leggi_glb, liscio, rumore, specchia, tubo  # noqa: E402
from rocce import intera, lastroni  # noqa: E402
from rovine import a_fette, caso, consuma, e, ripete, rottura  # noqa: E402
import statue  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "arrivi.glb")


# ------------------------------------------------------------------ attrezzi
def scolpisci(f, mn, mx, passo, largo=4, margine=2.6):
    """Come quella delle statue, ma la griglia fitta si calcola solo vicino alla superficie (lo dice una griglia `largo` volte più rada): sono forme grandi e
    quasi tutto è aria. `margine`: quanto ci si fida poco delle formule, che non sono distanze esatte."""
    f = a_fette(f); mn, mx = V(*mn), V(*mx)
    n = np.ceil((mx - mn) / passo).astype(int) + 1; m = (n - 1) // largo + 2
    g = np.stack([a.ravel() for a in np.meshgrid(*[mn[i] + passo * largo * np.arange(m[i]) for i in range(3)], indexing="ij")], 1)
    rada = f(g)[0].reshape(m)
    ang = [rada[i:m[0] - 1 + i, j:m[1] - 1 + j, k:m[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    vicino = (np.min([np.abs(a) for a in ang], 0) < passo * largo * margine) | (np.min(ang, 0) < 0) & (np.max(ang, 0) > 0)
    c = np.meshgrid(*[np.arange(n[i]) // largo for i in range(3)], indexing="ij")
    qui = vicino[c[0], c[1], c[2]]; d = rada[c[0], c[1], c[2]].copy()
    ijk = np.argwhere(qui); d[qui] = f(mn + passo * ijk)[0]
    tutti = int(n.prod()); d = d.ravel(); prima = [True]
    def svelta(p):
        if prima[0] and len(p) == tutti:
            prima[0] = False; return d, {}
        return f(p)
    return statue.scolpisci(svelta, mn, mx, passo)


def appoggia(f, punti, fuori, giri=6):
    """I punti di una radice (o di una corda) portati a `fuori` dalla superficie di f, seguendone la pendenza."""
    q = np.array(punti, float); h = 0.004 * np.ptp(q, axis=0).max()
    fuori = np.broadcast_to(np.asarray(fuori, float), (len(q),))
    for _ in range(giri):
        d = f(q); g = np.stack([f(q + h * np.eye(3)[i]) - f(q - h * np.eye(3)[i]) for i in range(3)], 1) / (2 * h)
        q = q - ((d - fuori) / np.maximum((g * g).sum(1), 0.2))[:, None] * g
    return [tuple(x) for x in q]


def ellisse(u, v, ru, rv):
    """Distanza (alla buona) dal bordo di un'ellisse, negativa dentro."""
    k = np.hypot(u / ru, v / rv); g = np.maximum(np.hypot(u / (ru * ru), v / (rv * rv)), 1e-6)
    return k * (k - 1.0) / g


def spirale(u, v, r, giri=2.2, spesso=0.16):
    """Un solco a chiocciola largo r: negativo dentro il solco."""
    rr = np.hypot(u, v); a = np.arctan2(v, u)
    passo = r / giri
    t = (rr / passo - a / (2 * np.pi)) % 1.0 - 0.5
    return np.maximum(np.abs(t) * passo - spesso * passo, rr - r)


def nodi(l, passo, sposta=0.0):
    """I nodi di una canna: quanto sporge a quella distanza dal piede."""
    t = np.abs(((l / passo + sposta) % 1.0) - 0.5) * 2.0                          # 1 sul nodo
    return liscio(0.80, 1.0, t)


# ------------------------------------------------------------------ la Selva: il Cantore
UC = 60.0                 # quanti metri vale un'unità del volto (le misure sono quelle dei guerrieri di statue.py: una testa alta 0,21)
TERRA = 0.140             # a che altezza del volto arriva la terra: il labbro di sotto è sepolto
BOCCA = (-0.118, 0.052, 0.074)          # il centro della bocca, mezza larghezza, mezza altezza


def _faccia(w):
    """Il cranio e la mascella larga di chi sta cantando."""
    d = ellissoide(w, (0, 0.022, -0.006), (0.085, 0.108, 0.093))
    d = fondi(d, ellissoide(w, (0, -0.062, 0.004), (0.099, 0.104, 0.090)), 0.050)
    q = specchia(w)
    d = fondi(d, ellissoide(q, (0.063, -0.036, 0.060), (0.030, 0.030, 0.026)), 0.030)                         # le guance gonfie
    return d


def _cantore(p):
    w = p * V(-1, 1, -1) / UC - V(0, TERRA, 0)
    q = specchia(w); x, y, z = w.T; ax = q[:, 0]
    s = Pezzi()
    pelle = _faccia(w)
    # dietro la faccia c'è la rupe da cui l'hanno tirata fuori: lastroni storti, più larga in basso
    chi, fess = lastroni(p @ giro(1, 24) @ giro(0, 12), (3.7, 5.6, 3.0), 71); chi2, fess2 = lastroni(p @ giro(2, 17) + 5.5, (1.5, 2.3, 1.3), 73)
    rupe = ellissoide(w, (0.004, -0.050, -0.018), (0.110, 0.168, 0.052)) - 0.030 * (chi - 0.5) - 0.008 * (chi2 - 0.5) + 0.006 * (1 - liscio(0.0, 0.10, fess)) + 0.0015 * (1 - liscio(0.0, 0.10, fess2))
    s.piu(np.maximum(pelle, -0.030 - z))
    s.piu(np.maximum(rupe, z - 0.012 + 0.010 * chi), 0.004)
    # la gola: un'ellisse che attraversa tutto, con gli anelli come quelli di una canna; in fondo si apre
    by, bx, bh = BOCCA
    dietro = liscio(0.0, -0.065, z)
    gola = ellisse(x, y - by, bx, bh) + 0.0022 * np.cos(z * 2 * np.pi / 0.0215) * liscio(0.075, 0.055, z) - 0.010 * dietro * (0.4 + 1.2 * rumore(p, 0.45, 72))
    s.meno(gola, 0.006)
    fronte = 0.004 + 0.090 * np.sqrt(np.clip(1 - (np.minimum(ax, 0.094) / 0.099) ** 2 - ((np.clip(y, -0.14, 0.02) + 0.062) / 0.104) ** 2, 0.03, 1))
    # le labbra: un orlo pieno attorno alla bocca, l'arco di quello di sopra
    orlo = ellisse(x, y - by - 0.0035 * liscio(0.030, 0.0, ax) * (y > by), bx, bh)
    s.piu(np.hypot(orlo - 0.0062, (z - fronte - 0.0015) * 0.80) - 0.0108, 0.008)
    s.meno(np.hypot(orlo - 0.0205, (z - fronte) * 0.7) - 0.0026, 0.006)                                      # il solco attorno
    s.meno(capsula(q, V(0, -0.0215, 0.1065), V(0, -0.0290, 0.1050), 0.0034, 0.0038), 0.008)                     # sotto il naso
    # le pieghe che scendono dal naso: la guancia tirata da chi tiene una nota lunga
    s.meno(catena(q, *curva([(0.0225, -0.018, 0.1010), (0.0430, -0.027, 0.0950), (0.0680, -0.056, 0.0800), (0.0810, -0.098, 0.0600), (0.0830, -0.135, 0.0470)], [0.0020, 0.0032, 0.0034, 0.0028, 0.0016]), 0.002), 0.008)
    # il naso: il dorso dritto, la punta larga, le ali, le narici
    s.piu(catena(w, *curva([(0, 0.050, 0.0880), (0, 0.030, 0.0975), (0, 0.008, 0.1085), (0, -0.0110, 0.1165)], [0.0085, 0.0092, 0.0112, 0.0140]), 0.003), 0.009)
    s.piu(ellissoide(w, (0, -0.0150, 0.1130), (0.0122, 0.0095, 0.0132)), 0.006)
    s.piu(ellissoide(q, (0.0180, -0.0170, 0.0990), (0.0112, 0.0098, 0.0155), giro(2, 16)), 0.0085)
    s.meno(ellissoide(q, (0.0115, -0.0265, 0.1090), (0.0066, 0.0070, 0.0095)), 0.002)
    # gli occhi chiusi: la palpebra è una cupola, le ciglia un arco che pende, la piega sopra
    s.meno(ellissoide(q, (0.040, 0.016, 0.0990), (0.030, 0.0190, 0.020)), 0.014)
    s.piu(ellissoide(q, (0.0390, 0.0120, 0.0660), (0.0235, 0.0175, 0.0225)), 0.004)
    ciglia = curva([(0.0155, 0.0085, 0.0880), (0.0270, -0.0005, 0.0915), (0.0400, -0.0025, 0.0905), (0.0530, 0.0020, 0.0830), (0.0640, 0.0105, 0.0710)], [0.0022, 0.0034, 0.0038, 0.0034, 0.0020])
    s.piu(catena(q, *ciglia, 0.001), 0.0015)
    s.meno(catena(q, [(a, b - 0.0050, c + 0.0010) for a, b, c in ciglia[0]], [r * 0.62 for r in ciglia[1]], 0.001), 0.0020)
    s.meno(catena(q, *curva([(0.0150, 0.0190, 0.0900), (0.0280, 0.0300, 0.0930), (0.0440, 0.0310, 0.0885), (0.0620, 0.0190, 0.0740)], [0.0014, 0.0024, 0.0024, 0.0014]), 0.001), 0.003)
    # due solchi sotto gli occhi: la pioggia di mille anni è passata sempre di lì
    s.meno(catena(q, *curva([(0.0360, -0.0070, 0.0950), (0.0395, -0.0200, 0.0960), (0.0470, -0.0360, 0.0950), (0.0550, -0.0560, 0.0885), (0.0600, -0.0800, 0.0800)], [0.0012, 0.0022, 0.0024, 0.0022, 0.0010]), 0.001), 0.004)
    # le sopracciglia alzate nel mezzo: chi canta così ha perso qualcuno
    s.piu(catena(q, *curva([(0.0085, 0.0560, 0.0935), (0.0230, 0.0530, 0.0965), (0.0440, 0.0460, 0.0900), (0.0660, 0.0310, 0.0740), (0.0800, 0.0120, 0.0560)], [0.0066, 0.0084, 0.0080, 0.0062, 0.0030]), 0.003)
          - 0.0005 * np.cos(ax * 330 + y * 200), 0.006)
    s.meno(capsula(q, V(0.0040, 0.0620, 0.0990), V(0.0140, 0.0780, 0.0930), 0.0026, 0.0012), 0.004)          # due rughe che salgono
    # le orecchie lunghe
    s.piu(ellissoide(q, (0.0930, 0.0060, -0.0040), (0.0120, 0.0330, 0.0230), giro(0, -10)), 0.006)
    s.meno(ellissoide(q, (0.1040, 0.0100, 0.0010), (0.0075, 0.0200, 0.0120), giro(0, -10)), 0.003)
    s.piu(catena(q, *curva([(0.0980, -0.0200, 0.0010), (0.1035, -0.0420, 0.0040), (0.1060, -0.0600, 0.0060)], [0.0085, 0.0070, 0.0100]), 0.003), 0.004)
    # il vento inciso sulle guance e in mezzo alla fronte
    for sx in (-1, 1):
        u = (w - V(sx * 0.0730, -0.0300, 0.0700)) @ giro(1, sx * 40)
        s.meno(np.maximum(spirale(u[:, 0] * sx, u[:, 1], 0.0210, 1.55, 0.21), np.maximum(np.abs(u[:, 2]) - 0.018, -0.0030 - pelle)), 0.0020)
    s.piu(np.maximum(np.maximum(np.hypot(x, y - 0.0770) - 0.0160, np.abs(pelle - 0.001) - 0.0040), 0.03 - z), 0.002)
    s.meno(np.maximum(np.maximum(spirale(x, y - 0.0770, 0.0135, 1.5, 0.22), 0.0014 - pelle), 0.03 - z), 0.0010, 1.0)
    s.d = s.d * UC
    # il tempo: una spaccatura dalla fronte alla guancia, gli orli consumati, qualche scaglia
    taglio = np.abs(x - 0.030 - 0.42 * (y - 0.05) - 0.030 * (rumore(p * V(0.3, 1, 1), 0.45, 75) - 0.5)) * UC - 0.15 * liscio(-0.06, 0.02, y) * liscio(0.135, 0.09, y)
    s.meno(np.maximum(taglio, np.maximum((0.012 - z) * UC, -0.5 - pelle * UC)), 0.10)
    s.d = consuma(s.d, p, 0.055, 0.9, 76, 0.075 * liscio(0.05, -0.01, z))
    # --- quello che gli hanno messo addosso, e quello che ci è cresciuto: gli anelli alle orecchie, la fascia, l'organo di canne (la più alta nel mezzo)
    s.piu(anello(q, (0.1075, -0.0800, 0.0070), 0, 0.0165, 0.0042) * UC, 0.0, 1.0)
    cranio = ellissoide(w, (0, 0.022, -0.006), (0.085, 0.108, 0.093))
    fascia = np.maximum(np.maximum(np.abs(cranio - 0.0040) - 0.0050, np.abs(y - 0.1015 + 0.05 * (z - 0.07)) - 0.0075), -0.012 - z)
    s.piu(fascia * UC, 0.08, 1.0)
    for i in range(-6, 7):
        a = np.radians(i * 13.6); r = 0.0085 - 0.00022 * abs(i)
        alto = (0.128 - 0.0102 * abs(i) + 0.005 * np.cos(i * 2.4)) * (0.45 if i == 4 else 0.70 if i == -5 else 1.0)
        fuori = V(np.sin(a), 0, np.cos(a)); lato = V(np.cos(a), 0, -np.sin(a))
        sotto = V(np.sin(a) * 0.0710, 0.0920 - 0.0020 * abs(i), np.cos(a) * 0.0790 - 0.010)
        verso = V(np.sin(a) * 0.30, 1.0, np.cos(a) * 0.06); verso /= np.linalg.norm(verso)
        t = (w - sotto) @ verso; c = w - sotto - t[:, None] * verso; rr = np.linalg.norm(c, axis=1)
        nodo = 0.13 * i
        canna = rr - r - 0.0012 * nodi(t, 0.0235, nodo) + 0.0008 * nodi(t + 0.0024, 0.0235, nodo)
        cima = (t - alto - 0.75 * (c @ lato)) * 0.8                                                          # il taglio di sbieco
        if i in (4, -5):
            cima = cima + 0.012 * rottura(p, 74 + i, 1, 1.1)
        canna = togli(np.maximum(np.maximum(canna, cima), -t), np.maximum(rr - r * 0.52, alto - 0.010 - t), 0.0008)            # in cima è cava
        labbro = np.maximum(np.abs(t - 0.030) - 0.0055, np.maximum(np.abs(c @ lato) - r * 0.50, r * 0.40 - c @ fuori))        # la fessura da cui esce la voce
        s.piu(togli(canna, labbro, 0.0008) * UC, 0.03, 1.0)
    # una legatura di corda che le tiene insieme
    giro_ = np.hypot(x * 0.86, (z + 0.010) * 0.88)
    for k in (0, 1):
        s.piu(np.maximum(np.hypot(giro_ - 0.0812, y - 0.1270 - 0.0062 * k + 0.0035 * np.sin(x * 40 + k)) - 0.0034 + 0.0004 * np.cos(x * 600 + y * 500), 0.004 - z) * UC, 0.04, 2.0)
    # le radici che gli scendono sul volto: marroni, prese alla pietra
    for i, (punti, raggi) in enumerate(RADICI_CANTORE):
        s.piu(catena(w, *curva(appoggia(_faccia, punti, np.array(raggi) * 0.40), raggi, 5), 0.0015) * UC + 0.10 * (rumore(p * V(1, 0.4, 1), 1.6, 80 + i) - 0.5), 0.10, 2.0)
    return s


RADICI_CANTORE = [
    ([(0.030, 0.118, 0.045), (0.052, 0.098, 0.062), (0.072, 0.066, 0.058), (0.084, 0.030, 0.050), (0.093, -0.008, 0.050), (0.098, -0.060, 0.050), (0.101, -0.110, 0.044), (0.108, -0.150, 0.040)],
     [0.0068, 0.0076, 0.0070, 0.0066, 0.0062, 0.0062, 0.0070, 0.0100]),
    ([(0.055, 0.094, 0.062), (0.062, 0.070, 0.070), (0.066, 0.046, 0.076), (0.072, 0.018, 0.074), (0.076, -0.008, 0.074)], [0.0054, 0.0050, 0.0044, 0.0036, 0.0022]),
    ([(0.093, -0.008, 0.050), (0.094, -0.044, 0.062), (0.095, -0.084, 0.056), (0.092, -0.120, 0.056), (0.098, -0.152, 0.052)], [0.0048, 0.0046, 0.0044, 0.0048, 0.0066]),
    ([(-0.036, 0.116, 0.040), (-0.060, 0.094, 0.050), (-0.078, 0.056, 0.044), (-0.088, 0.014, 0.036), (-0.095, -0.034, 0.040), (-0.100, -0.090, 0.040), (-0.106, -0.152, 0.034)],
     [0.0076, 0.0080, 0.0072, 0.0066, 0.0066, 0.0070, 0.0104]),
    ([(-0.062, 0.092, 0.050), (-0.066, 0.066, 0.066), (-0.062, 0.042, 0.078), (-0.070, 0.022, 0.074)], [0.0054, 0.0046, 0.0036, 0.0022]),
    ([(-0.095, -0.034, 0.040), (-0.090, -0.064, 0.064), (-0.090, -0.100, 0.062), (-0.094, -0.150, 0.056)], [0.0050, 0.0044, 0.0046, 0.0062]),
]


def cantore():
    def f(p):
        return _cantore(p).fine()
    return scolpisci(f, (-8.2, -1.2, -9.0), (8.2, 24.4, 7.0), 0.105)


# ------------------------------------------------------------------ la Selva: il riparo e i lumi
def _foglie(p, s, punta, verso, quante, lunga, seme, spesso=0.022, mat=2.0):
    """Un ciuffo di foglie di canna, sottili, che pendono."""
    c = np.random.default_rng(seme)
    for i in range(quante):
        a = c.uniform(0, 2 * np.pi); l = lunga * c.uniform(0.7, 1.15)
        d = V(np.cos(a), c.uniform(0.0, 0.7), np.sin(a)) * 0.8 + V(*verso); d /= np.linalg.norm(d)
        a0 = V(*punta); pt = [a0, a0 + d * l * 0.45, a0 + d * l * 0.85 - V(0, l * 0.22, 0), a0 + d * l * 1.05 - V(0, l * 0.55, 0)]
        s.piu(catena(p, *curva(pt, [spesso * 0.7, spesso * 1.5, spesso * 1.2, spesso * 0.5], 4), 0.004), 0.004, mat)


def _canna_cava(p):
    """Il riparo dei viandanti: una canna gigante tagliata a cinque metri, cava, con la porta, una finestra tonda di carta e un cappello di paglia per tetto."""
    s = Pezzi(); x, y, z = p.T
    r0 = 2.18 - 0.045 * y + 0.05 * np.sin(y * 0.8 + 1.0); rr = np.hypot(x, z); an = np.arctan2(x, -z)          # 0 = davanti, dove c'è la porta
    fibre = rumore(np.stack([np.sin(an) * 26.0, y * 0.55, np.cos(an) * 26.0], 1), 1.0, 301)
    nodo = nodi(y, 2.32, 0.18); sotto = nodi(y + 0.16, 2.32, 0.18)
    fuori = rr - r0 - 0.15 * nodo + 0.07 * sotto - 0.035 * (fibre - 0.5)
    cima = y - 5.05 - 0.20 * x
    s.piu(np.maximum(fuori, cima))
    s.meno(np.maximum(rr - r0 + 0.24, np.maximum(cima + 0.5, -y - 0.05)), 0.03)
    # la porta, con la soglia consumata e lo stipite di corda
    u = x; v = y - 1.55; porta = np.where(v > 0, np.hypot(u, v) - 0.82, np.abs(u) - 0.82 + 0.05 * np.minimum(v, 0))
    davanti = z
    s.meno(np.maximum(porta, davanti), 0.03)
    s.piu(np.maximum(np.hypot(porta - 0.06, np.maximum(np.abs(rr - r0 - 0.02) - 0.16, 0)) - 0.105 + 0.018 * np.cos(np.arctan2(u, v) * 26 + y * 9), davanti + 0.6), 0.02, 2.0)
    # la finestra tonda, di carta tesa su quattro stecche
    m = giro(1, -62); f = p @ m.T - V(0, 1.95, 0); uf, vf = f[:, 0], f[:, 1]; tondo = np.hypot(uf, vf); qui = -f[:, 2]
    s.meno(np.maximum(tondo - 0.56, -qui), 0.02)
    s.piu(np.maximum(np.maximum(tondo - 0.58, np.abs(rr - r0 + 0.10) - 0.075), -qui), 0.0, 1.0)
    s.piu(np.maximum(np.hypot(tondo - 0.60, np.maximum(np.abs(rr - r0) - 0.10, 0)) - 0.085, -qui), 0.02, 2.0)
    for k in (-0.19, 0.19):
        for w in (uf - k, vf - k):
            s.piu(np.maximum(np.maximum(np.hypot(w, rr - r0 + 0.02) - 0.042, tondo - 0.58), -qui), 0.0, 2.0)
    # il cappello: tre giri di paglia, storto quanto basta
    g = giro(2, 7) @ giro(0, -5); q = (p - V(0.08, 4.72, 0.0)) @ g.T; rq = np.hypot(q[:, 0], q[:, 2]); aq = np.arctan2(q[:, 0], q[:, 2])
    paglia = rumore(np.stack([np.sin(aq) * 34.0, rq * 0.9, np.cos(aq) * 34.0], 1), 1.0, 303)
    for k, (raggio, alto) in enumerate(((3.05, 0.0), (2.20, 0.60), (1.30, 1.22))):
        falda = raggio * (0.96 + 0.09 * paglia)
        pend = q[:, 1] - alto - 0.62 * (raggio - rq) - 0.10 * np.sin(rq * 2.0)
        s.piu(np.maximum(np.maximum(pend - 0.06 - 0.10 * (paglia - 0.5), rq - falda), -pend - 0.20) * 0.80, 0.03, 2.0)
    s.piu(np.maximum(np.hypot(q[:, 0], q[:, 2]) - 0.20 - 0.05 * np.cos(q[:, 1] * 24), np.abs(q[:, 1] - 2.15) - 0.24), 0.05, 2.0)
    s.d = consuma(s.d, p, 0.018, 1.6, 304, 0.03)
    # un getto giovane che è spuntato dal nodo
    pt, ra = curva([(1.95, 2.25, 0.75), (2.45, 2.75, 0.95), (2.75, 3.75, 1.05), (2.80, 4.60, 1.25)], [0.075, 0.085, 0.070, 0.045], 6)
    d, l, _ = tubo(p, pt, ra); s.piu(d - 0.016 * nodi(l, 0.55), 0.03)
    _foglie(p, s, (2.76, 3.85, 1.06), (0.4, 0.1, 0.1), 5, 0.85, 305, 0.030, 0.0); _foglie(p, s, (2.80, 4.58, 1.25), (0.2, 0.5, 0.1), 6, 0.95, 306, 0.030, 0.0)
    return s


def canna_cava():
    return scolpisci(lambda p: _canna_cava(p).fine(), (-3.6, -0.5, -3.6), (4.0, 7.8, 3.6), 0.050)


def _zucca(p, s, c):
    """Una lanterna di carta a forma di zucca, sulle sue stecche."""
    q = p - V(*c); rr = np.hypot(q[:, 0], q[:, 2]); a = np.arctan2(q[:, 0], q[:, 2])
    corpo = lambda y, r, h: ellissoide(np.stack([rr, q[:, 1], 0 * rr], 1), (0, y, 0), (r, h, r))
    s.piu(fondi(corpo(-0.06, 0.275, 0.24), corpo(0.20, 0.17, 0.16), 0.05) + 0.011 * np.cos(a * 9), 0.0, 1.0)
    for y0, r in ((0.37, 0.085), (-0.30, 0.10)):
        s.piu(np.maximum(rr - r, np.abs(q[:, 1] - y0) - 0.030), 0.008, 2.0)
    s.piu(np.hypot(rr - 0.180, q[:, 1] - 0.105) - 0.016, 0.004, 2.0)
    s.piu(capsula(q, V(0, -0.32, 0), V(0.01, -0.62, 0), 0.020, 0.034) - 0.006 * np.cos(a * 7), 0.0, 2.0)


def zucca():
    """Da appendere: il gancio è a y = 0."""
    def f(p):
        s = Pezzi(); s.piu(capsula(p, V(0, 0.02, 0), V(0, -0.62, 0), 0.024, 0.024), 0.0, 2.0); _zucca(p, s, (0.0, -0.98, 0.0)); return s.fine()
    return scolpisci(f, (-0.34, -1.72, -0.34), (0.34, 0.08, 0.34), 0.0165)


def _canna_lume(p):
    """Il lume della Selva: una canna piantata nel muschio che si piega sotto il peso di una lanterna a zucca, di carta sulle stecche."""
    s = Pezzi()
    pt, ra = curva([(0.0, -0.5, 0.0), (-0.05, 1.0, 0.02), (0.02, 2.3, 0.0), (0.40, 3.15, 0.0), (0.92, 3.32, 0.0), (1.22, 3.18, 0.0)], [0.078, 0.070, 0.060, 0.048, 0.036, 0.022], 6)
    d, l, _ = tubo(p, pt, ra); s.piu(d - 0.012 * nodi(l, 0.42) + 0.006 * nodi(l + 0.03, 0.42))
    s.piu(capsula(p, V(1.12, 3.24, 0), V(1.12, 2.90, 0), 0.026, 0.026), 0.0, 2.0)
    _zucca(p, s, (1.12, 2.52, 0.0))
    _foglie(p, s, (0.02, 2.30, 0.0), (-0.5, 0.2, 0.1), 4, 0.48, 311, 0.016, 0.0); _foglie(p, s, (0.42, 3.16, 0.0), (0.0, 0.8, 0.0), 5, 0.52, 312, 0.016, 0.0)
    # due sassi al piede
    s.piu(ellissoide(p, (0.16, 0.02, 0.10), (0.20, 0.15, 0.17)) - 0.03 * (rumore(p, 4.0, 313) - 0.5), 0.02); s.piu(ellissoide(p, (-0.14, 0.0, -0.10), (0.17, 0.12, 0.21)) - 0.03 * (rumore(p, 4.0, 314) - 0.5), 0.02)
    return s


def canna_lume():
    return scolpisci(lambda p: _canna_lume(p).fine(), (-0.75, -0.55, -0.65), (1.75, 3.95, 0.65), 0.0205)


# ------------------------------------------------------------------ la Distesa: il cobra immenso
def _osso(p, d, seme, quanto=0.05):
    """L'osso al sole da secoli: fili e spaccature nel verso della lunghezza li dà chi chiama, qui la superficie butterata."""
    return consuma(d, p, quanto, 1.5, seme, 0.05)


def _vertebra(p, s, c=(0.0, 0.0, 0.0), k=1.0, spina=True):
    """Una vertebra lunga due metri e mezzo: il rocchetto, l'arco, la spina che pende all'indietro, gli attacchi delle costole. L'asse è z."""
    q = (p - V(*c)) / k; x, y, z = q.T; m = specchia(q)
    r = 0.56 + 0.25 * np.clip(z / 1.1, -1.2, 1.2) ** 2
    s.piu(np.maximum(np.hypot(x, y * 1.05) - r, np.abs(z) - 1.14) * 0.86 * k, 0.05 * k)
    s.piu(ellissoide(q, (0, 0, 1.12), (0.60, 0.58, 0.34)) * k, 0.06 * k)                                     # la palla che entra in quella dopo
    s.meno(ellissoide(q, (0, 0, -1.22), (0.56, 0.54, 0.26)) * k, 0.05 * k)
    s.piu(ellissoide(q, (0, 0.62, 0.0), (0.46, 0.44, 0.92)) * k, 0.16 * k)
    if spina:
        zz = z + 0.42 * (y - 0.9)
        lama = np.maximum(np.maximum(np.abs(x) - 0.19 + 0.045 * (y - 0.7), np.abs(zz) - 0.80 + 0.20 * (y - 0.7)), np.maximum(y - 2.10 + 0.25 * np.abs(zz), 0.5 - y))
        s.piu((lama * 0.85 - 0.05) * k, 0.18 * k)
    s.piu(catena(m, [(0.30, 0.05, 0.1), (0.95, 0.22, 0.0), (1.28, 0.16, -0.05)], [0.40, 0.34, 0.36], 0.05) * k, 0.10 * k)
    for zz0, zz1 in ((0.55, 1.42), (-0.60, -1.30)):
        s.piu(capsula(m, V(0.36, 0.58, zz0), V(0.56, 0.70, zz1), 0.24, 0.15) * k, 0.10 * k)
    s.meno(capsula(q, V(0, 0.52, -1.6), V(0, 0.52, 1.7), 0.17, 0.17) * k, 0.04 * k)                           # il canale


COSTOLA = [(1.05, 8.52, -0.05), (2.55, 8.62, -0.15), (4.25, 7.65, -0.40), (5.20, 5.75, -0.70), (5.30, 3.60, -0.95), (4.85, 1.60, -1.10), (4.20, -0.20, -1.15), (3.90, -0.90, -1.15)]
GROSSA = [0.40, 0.37, 0.35, 0.33, 0.30, 0.27, 0.24, 0.20]
ALTA = 8.40               # a che altezza corre la schiena sopra chi arriva


def _una_costola(q, seme, manca=None):
    """Una costola (il lato x > 0): una lama d'osso larga nel verso della schiena, coi fili della crescita. `manca`: a che altezza si è spezzata."""
    pt, ra = curva(COSTOLA, GROSSA, 5)
    d, strada, ang = tubo(q * V(1, 1, 0.70), [(a, b, c * 0.70) for a, b, c in pt], ra)
    fili = rumore(np.stack([np.cos(ang) * 3.2, strada * 0.35, np.sin(ang) * 3.2], 1), 1.0, seme) - 0.5
    d = d * 0.86 + 0.085 * fili - 0.05 * liscio(0.35, 0.0, np.abs(ang)) * liscio(1.2, 3.0, strada)
    if manca is not None:
        taglio = 0.9 * rottura(q, seme + 3, 1, 0.42)
        d = np.maximum(d, (manca[0] - q[:, 1] + taglio) * 0.8 if manca[1] > 0 else (q[:, 1] - manca[0] + taglio) * 0.8)
    return d


def _costole(p, rotte=(None, None), seme=0):
    s = Pezzi()
    _vertebra(p, s, (0, ALTA, 0), 1.0)
    for i, sx in enumerate((1, -1)):
        q = p * V(sx, 1, 1)
        s.piu(_una_costola(q, seme + 11 * i, rotte[i]), 0.10)
    s.d = _osso(p, s.d, seme + 5)
    return s


def costole_a():
    return scolpisci(lambda p: _costole(p, (None, None), 100).fine(), (-6.2, -1.6, -2.4), (6.2, 11.2, 2.2), 0.075)


def costole_b():
    # quella di sinistra si è spezzata a mezza altezza
    return scolpisci(lambda p: _costole(p, (None, (5.4, 1)), 130).fine(), (-6.2, -1.6, -2.4), (6.2, 11.2, 2.2), 0.075)


def costole_c():
    # a questa manca il piede: la punta pende
    return scolpisci(lambda p: _costole(p, ((2.9, 1), None), 160).fine(), (-6.2, -1.6, -2.4), (6.2, 11.2, 2.2), 0.075)


def _vertebra_sola(p):
    s = Pezzi(); _vertebra(p, s); s.d = _osso(p, s.d, 190); return s


def vertebra():
    return scolpisci(lambda p: _vertebra_sola(p).fine(), (-2.0, -1.2, -2.0), (2.0, 2.7, 2.1), 0.060)


def _cappuccio(p):
    """Il collo coricato su un fianco: le costole lunghe del cappuccio stanno su come le stecche di un ventaglio."""
    s = Pezzi(); x, y, z = p.T
    for i in range(6):
        q = (p - V(0.10 * np.sin(i * 1.7), 0.20 + 0.10 * np.cos(i * 2.1), -5.2 + 2.05 * i)) @ giro(2, 74 + 6 * np.sin(i))
        t = Pezzi(); _vertebra(q, t, (0, 0, 0), 0.80 - 0.02 * i)
        s.piu(t.d, 0.02)
    for i, alto in enumerate((2.6, 4.2, 5.5, 6.5, 7.0, 6.9, 6.2, 5.0, 3.5)):
        z0 = -5.6 + 1.32 * i; apre = (i - 4) * 0.115
        pt, ra = curva([(0.25, 0.35, z0), (0.95, alto * 0.28, z0 + apre * alto * 0.25), (1.35, alto * 0.60, z0 + apre * alto * 0.62), (1.05, alto * 0.86, z0 + apre * alto * 0.92), (0.45, alto, z0 + apre * alto * 1.08)],
                       [0.30, 0.25, 0.20, 0.145, 0.07], 5)
        d, strada, ang = tubo(p * V(1, 1, 0.75), [(a, b, c * 0.75) for a, b, c in pt], ra)
        d = d * 0.88 + 0.05 * (rumore(np.stack([np.cos(ang) * 3, strada * 0.4, np.sin(ang) * 3], 1), 1.0, 200 + i) - 0.5)
        if i in (2, 7):
            d = np.maximum(d, (y - alto * (0.62 if i == 2 else 0.74) + 0.8 * rottura(p, 210 + i, 1, 0.4)) * 0.8)
        s.piu(d, 0.10)
    s.d = _osso(p, s.d, 205, 0.04)
    return s


def cappuccio():
    return scolpisci(lambda p: _cappuccio(p).fine(), (-2.4, -1.6, -9.4), (3.0, 7.8, 9.4), 0.070)


def _cranio_cobra(p):
    """Il cranio, lungo sette metri; davanti = -z. Si scolpisce la testa piena e poi la si svuota: quello che resta fra le finestre sono le ossa.
    L'origine sta sotto la mascella: le zanne arrivano a y = -1,35."""
    s = Pezzi(); x, y, z = p.T; m = specchia(p); ax = m[:, 0]
    pieno = fondi(ellissoide(p, (0, 1.42, 1.30), (2.36, 1.42, 2.40)), ellissoide(p, (0, 1.26, -1.85), (1.22, 0.92, 1.95)), 0.9)
    pieno = e(pieno, y - 2.42 - 0.05 * z, 0.7)                                                               # la testa è larga e piatta
    pieno = fondi(pieno, ellissoide(m, (0.92, 0.98, -2.55), (0.52, 0.52, 0.80)), 0.28)                       # dove si piantano le zanne
    s.piu(np.maximum(e(pieno, 0.50 - y - 0.10 * np.abs(z), 0.18), -(pieno + 0.42)))
    # le finestre: l'orbita grande che guarda in avanti, la fossa della tempia, due sul tetto, il palato, le narici
    s.meno(ellissoide(m, (1.62, 1.72, -0.95), (0.86, 0.60, 0.98), giro(1, 28)), 0.10)
    s.meno(ellissoide(m, (2.25, 1.55, 1.50), (0.95, 0.60, 1.02)), 0.10)
    s.meno(ellissoide(m, (0.88, 2.55, 1.85), (0.44, 0.80, 0.98), giro(1, -10)), 0.12)
    s.meno(ellissoide(p, (0, 0.55, -0.4), (0.86, 0.80, 2.3)), 0.12)
    s.meno(ellissoide(m, (0.46, 1.62, -3.42), (0.21, 0.24, 0.62), giro(0, -14)), 0.06)
    s.meno(ellissoide(m, (1.02, 1.42, -2.25), (0.50, 0.15, 0.30)), 0.06)
    s.meno(ellissoide(p, (0, 1.30, 3.75), (0.60, 0.50, 0.9)), 0.06)
    # la cresta in mezzo al tetto e gli scudi di corno sopra gli occhi, larghi e corti
    s.piu(catena(p, *curva([(0, 2.02, -2.4), (0, 2.30, -0.6), (0, 2.50, 1.4), (0, 2.42, 3.2)], [0.10, 0.20, 0.22, 0.30]), 0.05), 0.30)
    s.piu(catena(m, *curva([(0.70, 2.10, -2.05), (1.38, 2.30, -1.20), (1.92, 2.46, -0.15), (2.28, 2.78, 0.75), (2.40, 3.22, 1.35)], [0.20, 0.34, 0.36, 0.22, 0.05]), 0.05, (1.0, 1.35, 1.0)), 0.12)
    s.meno(catena(m, *curva([(0.95, 2.44, -1.75), (1.62, 2.66, -0.75), (2.08, 2.92, 0.30)], [0.04, 0.07, 0.03]), 0.02), 0.05)       # una riga che segue lo scudo
    # il quadrato e l'articolazione: ossa piatte che scendono dietro
    s.piu(catena(m, *curva([(1.85, 1.95, 2.35), (2.25, 1.35, 2.95), (2.42, 0.55, 3.35)], [0.36, 0.34, 0.42]), 0.05, (1.35, 1.0, 0.85)), 0.12)
    # le zanne: due davanti, lunghe due metri e mezzo; poi i denti piccoli, ognuno piegato all'indietro
    s.piu(catena(m, *curva([(0.95, 0.95, -2.70), (1.08, 0.25, -3.12), (1.04, -0.55, -3.02), (0.92, -1.38, -2.52)], [0.34, 0.27, 0.18, 0.045], 6), 0.02), 0.06)
    for i in range(6):
        a = V(1.14 + 0.16 * i, 0.72 - 0.01 * i, -1.62 + 0.58 * i)
        s.piu(catena(m, [a, a + V(-0.02, -0.36, 0.02), a + V(-0.06, -0.64 + 0.03 * i, 0.22)], [0.165, 0.115, 0.03], 0.02), 0.05)
    # la mandibola: due lame posate per terra, alte dietro
    s.piu(catena(m, *curva([(2.42, 0.30, 3.45), (2.34, -0.42, 2.55), (2.12, -0.86, 0.9), (1.66, -1.02, -0.9), (1.02, -1.02, -2.4), (0.34, -1.00, -3.35)], [0.46, 0.54, 0.50, 0.40, 0.32, 0.26]), 0.05, (1.55, 0.95, 1.0)), 0.05)
    s.piu(ellissoide(m, (2.20, -0.10, 1.75), (0.16, 0.62, 0.62), giro(0, 20)), 0.14)
    for i in range(6):
        a = V(1.86 - 0.24 * i, -0.62 - 0.03 * i, -0.35 - 0.50 * i)
        s.piu(catena(m, [a, a + V(-0.02, 0.32, 0.02), a + V(-0.05, 0.56 - 0.02 * i, 0.16)], [0.15, 0.10, 0.03], 0.02), 0.05)
    # le suture fra le placche, e il sole nero inciso in fronte da chi lo adorava
    _, fess = lastroni(p @ giro(1, 15), (1.9, 2.2, 1.7), 230)
    s.d = s.d + 0.055 * (1 - liscio(0.0, 0.05, fess)) * liscio(0.9, 1.6, y)
    q = (p - V(0, 2.10, -1.42)) @ giro(0, -22)
    s.piu(np.maximum(ellissoide(q, (0, 0, 0), (0.82, 0.30, 0.80)), -y), 0.10)
    rr = np.hypot(q[:, 0], q[:, 2]); an = np.arctan2(q[:, 0], q[:, 2])
    s.meno(np.maximum(np.minimum(np.abs(rr - 0.26) - 0.060, np.maximum(np.abs(rr - 0.52) - 0.12, np.abs(ripete(an, 2 * np.pi / 10)) * rr - 0.055)), np.maximum(0.13 - q[:, 1], q[:, 1] - 0.6)), 0.02, 1.0)
    # un buco nel cranio, dalla parte di dietro
    s.meno(ellissoide(p, (-1.25, 2.35, 2.75), (0.62, 0.60, 0.72)) + 0.55 * (rumore(p, 1.7, 231) - 0.5), 0.03)
    s.d = _osso(p, s.d, 232, 0.05)
    return s


def cranio_cobra():
    return scolpisci(lambda p: _cranio_cobra(p).fine(), (-3.4, -1.9, -4.4), (3.4, 4.2, 4.4), 0.058)


# ------------------------------------------------------------------ il Lago: i loti che si inchinano, l'anello della luna
def _base(asse):
    """Tre versi perpendicolari: l'asse e due attorno."""
    a = V(*asse); a = a / np.linalg.norm(a)
    u = np.cross(a, V(0, 0, 1) if abs(a[2]) < 0.9 else V(1, 0, 0)); u /= np.linalg.norm(u)
    return a, u, np.cross(a, u)


def _petali(p, s, c, asse, k, quanti, lungo, largo, apre, punta=0.0, sposta=0.0, seme=0, spesso=0.072, oro=0.052):
    """Un giro di petali di marmo: ognuno è un cucchiaio che esce dal fondo, si allarga di `apre` metri e in punta torna verso l'asse (o si rovescia, con
    `punta`). L'orlo è d'oro. `k` ingrandisce tutto; lo spessore resta in metri veri."""
    a, u, w = _base(asse); q = (p - V(*c)) / k
    v = q @ a; r = np.stack([q @ u, q @ w], 1); rr = np.linalg.norm(r, axis=1); an = np.arctan2(r[:, 1], r[:, 0])
    for i in range(quanti):
        g = 2 * np.pi * (i + sposta) / quanti + 0.10 * np.sin(i * 2.3 + seme); l = lungo * (1 + 0.05 * np.sin(i * 3.1 + seme))
        da = (an - g + np.pi) % (2 * np.pi) - np.pi
        vicino = np.abs(da) < 1.35
        if not vicino.any():
            continue
        x = rr[vicino] * np.sin(da[vicino]); y = rr[vicino] * np.cos(da[vicino]); vv = v[vicino]
        t = np.clip(vv / l, 0, 1)
        fuori = 0.16 + apre * np.sin(np.pi * 0.62 * t ** 0.85) + punta * liscio(0.72, 1.0, t) ** 1.5             # il profilo: esce, poi torna
        mezza = largo * np.sin(np.pi * np.clip(0.06 + 0.94 * t, 0, 1) ** 0.72) ** 0.85 + 0.02
        cavo = 0.55 * x * x / max(largo, 0.1)                                                                 # incavato come una mano
        riga = 0.018 * np.cos(x / np.maximum(mezza, 0.05) * 9.0) * liscio(1.0, 0.5, np.abs(x) / np.maximum(mezza, 0.05))
        d = np.maximum(np.abs(y - fuori + cavo) * 0.80 - spesso / k - riga * 0.5, np.maximum((np.abs(x) - mezza) * 0.75, np.maximum(vv - l, -0.02 - vv)))
        intera = np.full(len(p), 9.0); intera[vicino] = d
        s.piu(intera * k, 0.0)
        bordo = np.full(len(p), 9.0); bordo[vicino] = np.maximum(np.maximum(np.abs(y - fuori + cavo) * 0.80 - (spesso + 0.014) / k, np.maximum((np.abs(x) - mezza) * 0.75 - 0.012 / k, np.maximum(vv - l - 0.01, 0.42 * l - vv))),
                                                                  mezza - oro / k - np.abs(x))
        s.piu(bordo * k, 0.0, 1.0)


def _fiore(p, s, c, asse, k=1.0, seme=0):
    """Il loto mezzo aperto: tre giri di petali, il calice, il cuore d'oro coi semi (la luce la mette il gioco)."""
    a, u, w = _base(asse); q = p - V(*c); v = q @ a / k; rr = np.linalg.norm(q - (q @ a)[:, None] * a, axis=1) / k
    s.piu(ellissoide(np.stack([rr, v, 0 * v], 1), (0, 0.02, 0), (0.42, 0.34, 0.42)) * k, 0.05 * k)
    _petali(p, s, c, asse, k, 7, 2.05, 0.62, 1.42, 0.30, 0.0, seme)
    _petali(p, s, c, asse, k, 7, 2.30, 0.60, 0.98, 0.05, 0.5, seme + 1)
    _petali(p, s, c, asse, k, 5, 2.15, 0.52, 0.58, -0.10, 0.2, seme + 2)
    s.piu(np.maximum(rr - 0.24 - 0.22 * np.clip(v / 0.75, 0, 1), np.maximum(v - 0.78, 0.1 - v)) * k, 0.03 * k, 1.0)
    for i in range(9):                                                                                      # i semi
        g = 2 * np.pi * i / 8; r0 = 0.27 if i < 8 else 0.0
        s.meno(np.linalg.norm(q / k - (0.80 * a + r0 * np.cos(g) * u + r0 * np.sin(g) * w), axis=1) * k - 0.075 * k, 0.02 * k, 1.0)


def _loto_chino(p):
    """Un loto alto otto metri che si piega verso +x: dal gambo pende il fiore, rivolto a chi passa sotto."""
    s = Pezzi(); x, y, z = p.T
    pt, ra = curva([(0.0, -1.4, 0.0), (-0.42, 1.2, 0.10), (-0.60, 3.6, 0.05), (-0.30, 5.9, 0.0), (0.62, 7.75, 0.0), (2.00, 8.45, 0.0), (3.25, 8.00, 0.0), (3.86, 7.10, 0.0)], [0.36, 0.31, 0.28, 0.25, 0.22, 0.21, 0.21, 0.24], 6)
    d, strada, ang = tubo(p, pt, ra)
    s.piu(d * 0.92 - 0.022 * np.cos(ang * 7))
    for i in range(46):                                                                                     # le spine smussate del gambo, a spirale
        j = (i + 2) / 49.0 * (len(pt) - 1); a = int(j); c = V(*pt[a]) + (j - a) * (V(*pt[min(a + 1, len(pt) - 1)]) - V(*pt[a])); g = i * 2.4
        r = ra[a] + 0.02; t = V(*pt[min(a + 1, len(pt) - 1)]) - V(*pt[a]); _, u, w = _base(t if np.linalg.norm(t) > 0 else (0, 1, 0))
        n = np.cos(g) * u + np.sin(g) * w; s.piu(capsula(p, c + n * r * 0.8, c + n * (r + 0.13), 0.075, 0.03), 0.03)
    asse = V(0.50, -0.86, 0.0)
    _fiore(p, s, (3.90, 7.02, 0.0), asse, 1.28, 3)
    # i sepali rovesciati, dove il gambo diventa fiore
    _petali(p, s, (3.84, 7.16, 0.0), asse, 1.2, 5, 1.00, 0.32, 1.12, 0.60, 0.3, 9, 0.065)
    s.d = consuma(s.d, p, 0.018, 1.2, 241)
    return s


def loto_chino():
    return scolpisci(lambda p: _loto_chino(p).fine(), (-1.6, -1.8, -3.0), (7.9, 9.1, 3.0), 0.035)


def _foglia(p, s, c, r, gira, seme=0):
    """La foglia grande: un disco che ondeggia, le vene in rilievo sotto, l'orlo d'oro."""
    q = (p - V(*c)) @ gira; x, y, z = q.T; rr = np.hypot(x, z); an = np.arctan2(x, z); t = np.clip(rr / r, 0, 1.3)
    orlo = r * (1 + 0.035 * np.sin(an * 5 + seme) + 0.02 * np.sin(an * 11 + 2 * seme))
    alto = 0.36 * t ** 2.4 * r / 2.3 + (0.17 * np.cos(an * 5 + 1.0 + seme) + 0.08 * np.cos(an * 9 + seme)) * t ** 3 - 0.16 * np.exp(-(rr / 0.35) ** 2)
    vene = np.abs(((an / (2 * np.pi) * 17 + 0.5) % 1.0) - 0.5) * 2 * np.pi * rr / 17
    sotto = 0.075 * liscio(0.16, 0.0, vene) * liscio(0.12, 0.35, rr) * (1.1 - 0.6 * t) * (y < alto)
    d = np.maximum(np.abs(y - alto) * 0.86 - 0.062 - sotto, (rr - orlo) * 0.9)
    s.piu(d, 0.05)
    s.piu(np.hypot(rr - orlo + 0.02, (y - alto - 0.02)) * 0.86 - 0.052, 0.0, 1.0)


def _foglia_loto(p):
    s = Pezzi()
    pt, ra = curva([(0.35, -1.4, 0.2), (0.18, 0.8, 0.12), (0.04, 2.2, 0.02), (0.0, 3.05, 0.0)], [0.22, 0.19, 0.17, 0.20], 5)
    d, _, ang = tubo(p, pt, ra); s.piu(d * 0.92 - 0.016 * np.cos(ang * 6))
    _foglia(p, s, (0.0, 3.15, 0.0), 2.45, giro(0, 9) @ giro(2, -7), 1)
    s.d = consuma(s.d, p, 0.015, 1.2, 251)
    return s


def foglia_loto():
    return scolpisci(lambda p: _foglia_loto(p).fine(), (-3.0, -1.6, -3.0), (3.0, 4.5, 3.0), 0.034)


def _loto_lume(p):
    """Il lume dello spiazzo: un boccio appena aperto su un gambo corto, con due foglie ai piedi."""
    s = Pezzi()
    pt, ra = curva([(0.0, -0.4, 0.0), (0.05, 0.45, 0.02), (-0.02, 1.05, 0.0), (0.0, 1.45, 0.0)], [0.13, 0.095, 0.085, 0.11], 5)
    d, _, ang = tubo(p, pt, ra); s.piu(d * 0.92 - 0.008 * np.cos(ang * 6))
    s.piu(np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.52 + 0.20 * np.clip(p[:, 1], 0, 1), np.abs(p[:, 1]) - 0.17), 0.05)
    k = 0.34; c = (0.0, 1.48, 0.0)
    q = p - V(*c); rr = np.hypot(q[:, 0], q[:, 2]); s.piu(ellissoide(np.stack([rr, q[:, 1], 0 * rr], 1), (0, 0.0, 0), (0.17, 0.12, 0.17)), 0.03)
    _petali(p, s, c, (0, 1, 0), k, 6, 2.0, 0.66, 1.10, 0.25, 0.0, 5, 0.034, 0.030)
    _petali(p, s, c, (0, 1, 0), k, 6, 2.25, 0.62, 0.72, 0.0, 0.5, 6, 0.034, 0.030)
    for i, g in enumerate((40, 165, 290)):
        m = giro(1, g); f = p @ m.T
        _petali(f, s, (0.0, 0.10, 0.0), (0, 0.55, 0.85), 0.36, 1, 2.1, 0.72, 0.4, 0.5, 0.25, i, 0.036, 0.030)
    return s


def loto_lume():
    return scolpisci(lambda p: _loto_lume(p).fine(), (-1.3, -0.5, -1.3), (1.3, 2.6, 1.3), 0.026)


RA = 14.0                 # raggio dell'anello della luna, dal pelo dell'acqua


def _anello_luna(p):
    """Mezzo anello che esce dall'acqua: l'altra metà la fa lo specchio. In rilievo le fasi della luna, piena in cima; dov'era rotto, l'hanno riparato con l'oro."""
    s = Pezzi(); x, y, z = p.T
    r = np.hypot(x, y); an = np.degrees(np.arctan2(y, x)); an = np.where(an < -90, an + 360, an)                # 0 = a destra, 90 = in cima
    u = r - RA; arco = np.radians(an) * RA                                                                    # u: verso fuori; arco: metri lungo l'anello
    mezzo = 1.22; spesso = 0.80
    sez = np.maximum(np.maximum(np.abs(u) - mezzo, np.abs(z) - spesso), (np.abs(u) + np.abs(z) - mezzo - spesso + 0.26) * 0.7071)
    s.piu(sez)
    for k in (-1, 1):                                                                                          # due cordoni, dentro e fuori
        s.piu(np.hypot(u - k * (mezzo - 0.03), np.abs(z) - spesso * 0.60) - 0.155, 0.03)
    s.meno(np.maximum(np.abs(u) - mezzo + 0.30, spesso - 0.14 - np.abs(z)), 0.05)                              # la fascia incassata
    passo = 18.0; ce = np.clip(np.round((an - 90) / passo), -4, 4)
    da = arco - np.radians(90 + ce * passo) * RA; fondo = np.abs(z) - (spesso - 0.14)
    lunga = np.hypot(u, da); disco = lunga - 0.74
    # la parte illuminata: cresce da un lato, piena in mezzo, cala dall'altro (e da dietro si legge nello stesso verso)
    fase = np.abs(ce) / 4.6; lato = np.sign(ce)
    luna = np.where(ce == 0, disco, np.maximum(disco, 0.74 - np.hypot(u, da + lato * 1.48 * (1 - fase))))
    s.piu(np.maximum(np.abs(disco - 0.02) - 0.075, np.abs(fondo) - 0.12), 0.02)                                # il cerchio di ogni luna
    s.piu(np.maximum(luna + 0.06, np.abs(fondo) - 0.10), 0.02, 1.0)
    # fra una luna e l'altra, due riccioli di nube
    mezz = arco - np.radians(90 + (np.floor((an - 90) / passo) + 0.5) * passo) * RA
    for k in (-1, 1):
        ricc = np.maximum(np.hypot(mezz - k * 0.30, u - k * 0.34) - 0.52, np.abs(fondo) - 0.09)
        s.piu(np.maximum(ricc, -spirale((mezz - k * 0.30) * k, (u - k * 0.34) * k, 0.56, 1.35, 0.17)), 0.02)
    # riparato con l'oro: poche crepe, da un orlo all'altro
    _, fess = lastroni(np.stack([arco, u * 0.45 + 40, z * 0.35], 1) @ giro(2, 14), (6.4, 4.2, 5.0), 263)
    s.piu(np.maximum(fess * 5.0 - 0.055, sez - 0.045) * 0.8, 0.0, 1.0)
    s.d = consuma(s.d, p, 0.030, 1.1, 264, 0.05 * (rumore(p, 0.25, 265) > 0.55))
    # i piedi: un fiore di pietra a pelo d'acqua per parte
    for k in (-1, 1):
        q = p - V(k * RA, 0, 0); rr = np.hypot(q[:, 0], q[:, 2])
        s.piu(np.maximum(rr - 1.9, np.abs(y + 0.75) - 0.95), 0.06)
        _petali(p, s, (k * RA, -0.60, 0), (0, 1, 0), 1.0, 9, 1.90, 0.86, 2.35, 0.70, 0.0, 6 + k, 0.085)
        _petali(p, s, (k * RA, -0.50, 0), (0, 1, 0), 1.0, 9, 2.55, 0.80, 1.80, 0.25, 0.5, 7 + k, 0.085)
    return s


def _portale_rosso(p):
    """I portali delle passerelle: due fusti di lacca che si stringono verso l'alto, la trave coi capi che salgono, il tettuccio nero, la targa col loto, la corda."""
    s = Pezzi(); q = specchia(p); x, y, z = q.T; vero = p[:, 0]
    alto = 5.0; mezzo = 2.30
    cx = mezzo + 0.030 * (alto - y); r = 0.255 - 0.010 * y + 0.020 * np.cos(y * 1.1)
    fusto = np.maximum(np.hypot(x - cx, z) - r, np.abs(y - 2.45) - 2.65)
    s.piu(fusto)
    s.piu(np.maximum(np.hypot(x - cx, z) - 0.40 + 0.10 * np.clip(y - 0.3, -0.3, 0.3), np.abs(y - 0.02) - 0.50) - 0.02, 0.03, 2.0)            # il calzare di pietra scura
    for y0 in (0.78, 3.55):
        s.piu(np.maximum(np.hypot(x - cx, z) - r - 0.035, np.abs(y - y0) - 0.075), 0.01, 1.0)
    # le travi: quella di sotto passa i fusti da parte a parte, coi cunei; quella di sopra s'incurva e ha i capi all'insù
    s.piu(np.maximum(np.maximum(np.abs(y - 4.05) - 0.17, np.abs(z) - 0.125), x - 2.98) - 0.02, 0.02)
    s.piu(np.maximum(np.maximum(np.abs(x - cx - 0.36) - 0.075, np.abs(y - 4.05) - 0.26), np.abs(z) - 0.17) - 0.015, 0.01)
    su = 0.30 * np.clip((x - 1.2) / 2.2, 0, 1.2) ** 2.2
    s.piu(np.maximum(np.maximum(np.abs(y - 5.02 - su) - 0.20, np.abs(z) - 0.20), x + 0.25 * (y - 5.0) - 3.22) - 0.02, 0.03)
    tetto = y - 5.36 - su * 1.15 - 0.16 * liscio(0.42, 0.0, np.abs(z)) - 0.10 * liscio(3.0, 3.75, x)
    s.piu(np.maximum(np.maximum(tetto - 0.05, -tetto - 0.12 - 0.10 * liscio(0.42, 0.0, np.abs(z))), np.maximum(np.abs(z) - 0.43, x - 3.68)) - 0.015, 0.02, 2.0)
    s.piu(np.maximum(np.hypot(y - 5.58 - su * 1.15, z) - 0.075, x - 3.62) - 0.01, 0.02, 2.0)
    for k in range(-9, 10):                                                                                    # i coppi del tettuccio
        s.piu(np.maximum(np.maximum(np.hypot(vero - k * 0.385, (tetto - 0.05) * 1.0) - 0.050, np.abs(z) - 0.445), x - 3.66), 0.02, 2.0)
    s.piu(ellissoide(q, (3.70, 5.86, 0.0), (0.10, 0.16, 0.13)), 0.04, 1.0)
    # la targa col loto, davanti e dietro
    targa = np.maximum(np.maximum(np.abs(vero) - 0.36, np.abs(y - 4.52) - 0.42), np.abs(z) - 0.215)
    s.piu(targa - 0.02, 0.01, 2.0)
    s.piu(np.maximum(np.maximum(np.maximum(np.abs(vero) - 0.36, np.abs(y - 4.52) - 0.42), -np.maximum(np.abs(vero) - 0.29, np.abs(y - 4.52) - 0.35)), np.abs(z) - 0.265), 0.006, 1.0)
    u, v = vero, y - 4.40
    for g in (-62, -31, 0, 31, 62):
        a = np.radians(g); uu = u * np.cos(a) - v * np.sin(a); vv = u * np.sin(a) + v * np.cos(a)
        s.piu(np.maximum(np.hypot(uu / 0.42, (vv - 0.17) / 1.0) - 0.155, np.abs(np.abs(z) - 0.235) - 0.030) * 0.7, 0.0, 1.0)
    # la corda attorcigliata che pende fra i fusti
    yc = 3.62 - 0.42 * (1 - np.clip(vero / 2.3, -1, 1) ** 2); g = np.hypot(y - yc, z - 0.0)
    an = np.arctan2(z, y - yc); spessa = 0.052 + 0.075 * liscio(1.9, 0.0, x)
    s.piu(np.maximum((g - spessa - 0.022 * np.cos(an * 2 + vero * 11.0)) * 0.8, x - 2.28), 0.0, 1.0)
    for k in (-1.25, -0.42, 0.42, 1.25):                                                                       # i ciuffi
        y0 = 3.62 - 0.42 * (1 - (k / 2.3) ** 2)
        s.piu(np.maximum(np.hypot(vero - k, z) - 0.052 - 0.10 * np.clip(y0 - y, 0, 0.6) - 0.012 * np.cos(np.arctan2(z, vero - k) * 6), np.abs(y - y0 + 0.36) - 0.30), 0.02, 1.0)
    s.d = consuma(s.d, p, 0.012, 1.8, 271, 0.030 * liscio(1.2, 0.0, y))
    return s


def portale_rosso():
    return scolpisci(lambda p: _portale_rosso(p).fine(), (-4.1, -0.6, -0.62), (4.1, 6.3, 0.62), 0.034)


def anello_luna():
    return scolpisci(lambda p: _anello_luna(p).fine(), (-18.6, -1.9, -3.9), (18.6, 15.9, 3.9), 0.085)


# ------------------------------------------------------------------ il campo delle carovane: giare, sacchi, tappeti arrotolati
def _giara(q, s, alta, r, bocca, telo=False, rotta=0, k=0.0):
    """Una giara fatta al tornio, col piede a y = 0: ventre, collo, orlo, due manici, tre righe incise. `telo`: la bocca coperta da un panno legato; `rotta`: il seme della rottura."""
    rr = np.hypot(q[:, 0], q[:, 2]); y = q[:, 1]; a = np.arctan2(q[:, 0], q[:, 2])
    quote = (0, .05, .18, .36, .55, .70, .80, .88, .95, 1.0)
    fitti, raggi = curva([(t, 0, 0) for t in quote], [r * .52, r * .57, r * .78, r * .96, r, r * .85, r * .60, bocca, bocca * 1.05, bocca * 1.30], 10)
    qy = np.array([v[0] for v in fitti]); raggi = np.array(raggi)
    prof = np.interp(y / alta, qy, raggi); pende = np.interp(y / alta, (qy[1:] + qy[:-1]) / 2, np.diff(raggi) / np.maximum(np.diff(qy), 1e-6)) / alta
    righe = sum(0.010 * np.exp(-(((y / alta) - t) * alta / 0.016) ** 2) for t in (.585, .635, .745))
    fianco = (rr - prof) / np.sqrt(1 + pende ** 2)
    corpo = np.maximum(fianco + righe, np.maximum(-y, y - alta))
    if rotta:
        corpo = togli(corpo, np.maximum(fianco + 0.045, 0.05 - y), 0.01)
        corpo = np.maximum(corpo, y - alta * 0.60 - 0.62 * alta * rottura(q, rotta, 1, 0.42) - 0.30 * q[:, 0])
    else:
        corpo = togli(corpo, np.maximum(rr - bocca * 0.78, alta * 0.80 - y), 0.014)
    s.piu(corpo, k)
    if not rotta:
        for sx in (-1, 1):
            punti, rg = curva([(sx * bocca * 0.92, alta * .90, 0), (sx * (bocca + r * .40), alta * .925, 0), (sx * r * .97, alta * .82, 0), (sx * r * .90, alta * .67, 0)], [.022, .025, .025, .030], 5)
            s.piu(catena(q, punti, rg, 0.006), 0.018)
    if telo:
        s.piu(np.maximum(ellissoide(q, (0, alta - 0.01, 0), (bocca * 1.42, 0.075, bocca * 1.42)), alta - 0.05 - y), 0.0, 1.0)
        onda = np.cos(a * 9 + 0.6 * np.sin(a * 2)); giu = alta - 0.17 - 0.028 * np.cos(a * 4 + 0.8)
        gonna = np.abs(rr - (bocca * 1.33 + 0.30 * np.maximum(alta - 0.075 - y, 0) + 0.014 * onda * liscio(alta - 0.06, alta - 0.14, y))) - 0.021
        s.piu(np.maximum(gonna, np.maximum(giu - y, y - alta)) * 0.85, 0.012, 1.0)
        s.piu(np.hypot(rr - bocca * 1.36, y - alta + 0.075) - 0.019 - 0.004 * np.cos(a * 22 + 160 * (y - alta)), 0.004, 2.0)


def _giare(p):
    s = Pezzi()
    _giara(p - V(-0.42, 0, 0.14), s, 1.22, 0.43, 0.165, telo=True)
    _giara((p - V(0.46, -0.02, 0.26)) @ giro(2, -4), s, 0.86, 0.32, 0.135)
    _giara((p - V(0.12, 0, -0.42)) @ giro(1, 50), s, 0.54, 0.215, 0.092, telo=True)
    q = (p - V(0.80, 0.235, 0.00)) @ (giro(1, 28) @ giro(2, -96))                # quella rotta: coricata, mezza nella sabbia, la bocca verso i cocci
    r = Pezzi(); _giara(q, r, 0.84, 0.31, 0.13, rotta=5)
    s.piu(np.maximum(r.d, -p[:, 1] - 0.02), 0.0)
    for c, g, m in (((1.52, 0.02, -0.46), (24, 40, 10), 0.15), ((1.36, 0.02, 0.30), (-18, 110, 14), 0.12), ((0.72, 0.02, -0.62), (12, 200, -20), 0.10)):       # i cocci
        o = (p - V(*c)) @ (giro(1, g[1]) @ giro(0, g[0]) @ giro(2, g[2]))
        s.piu(np.maximum(np.abs(np.linalg.norm(o + V(0, 0.30, 0), axis=1) - 0.30) - 0.022, np.maximum(np.abs(o[:, 0] + 0.3 * o[:, 2]) - m, np.abs(o[:, 2] - 0.2 * o[:, 0]) - m * 0.8)), 0.0)
    s.d = np.maximum(s.d, -p[:, 1] - 0.02)
    return s.fine()


def giare():
    return scolpisci(_giare, (-0.98, -0.05, -0.80), (1.72, 1.34, 0.76), 0.0135)


def _sacco(q, s, rx, h, rz, seme, k=0.0, siede=True):
    """Un sacco pieno e legato: la pancia si siede, le pieghe salgono al nodo, sopra si apre il ciuffo."""
    y = q[:, 1]; a = np.arctan2(q[:, 0] / rx, q[:, 2] / rz); rr = np.hypot(q[:, 0], q[:, 2])
    corpo = ellissoide(q, (0, h * .46, 0), (rx, h * (.55 if siede else .50), rz))
    corpo = fondi(corpo, ellissoide(q, (0, h * .20, 0), (rx * 1.07, h * .27, rz * 1.08)) if siede else ellissoide(q, (0.07, h * .34, 0), (rx * .98, h * .36, rz * 1.06)), 0.12)
    corpo = fondi(corpo, capsula(q, V(0, h * .90, 0), V(0, h * 1.03, 0), 0.088, 0.056), 0.10)
    piega = 0.6 * np.cos(a * 7 + 3.0 * rumore(q, 2.6, seme)) + 0.4 * np.cos(a * 12 + 1.7 * seme + 2.0 * rumore(q, 3.1, seme + 4))
    corpo = corpo + 0.021 * piega * liscio(h * .42, h * .92, y) + 0.034 * (rumore(q, 4.2, seme + 9) - 0.5) + 0.010 * np.cos(a * 3 + seme) * np.cos(y * 17)
    s.piu(np.maximum(corpo, -y) if siede else corpo, k)
    alto = y - h * 1.04
    ciuffo = np.abs(rr - 0.050 - 0.62 * np.maximum(alto, 0) - 0.016 * np.cos(a * 6 + seme) * liscio(0, 0.10, alto)) - 0.021
    s.piu(np.maximum(ciuffo, np.maximum(-alto - 0.02, alto - 0.135 - 0.030 * np.cos(a * 4 + seme * 2.0))) * 0.8, 0.012)
    s.piu(np.hypot(rr - 0.066, y - h * 1.03) - 0.021 - 0.004 * np.cos(a * 11 + 130 * (y - h * 1.03)), 0.004, 2.0)


def _tappeto(q, s, lungo, r, seme):
    """Un tappeto arrotolato, coricato lungo x: la chiocciola alle punte, il disegno a fasce, le frange, due legacci."""
    x = q[:, 0]; rr = np.hypot(q[:, 1], q[:, 2]); a = np.arctan2(q[:, 1], q[:, 2])
    corpo = np.maximum(rr - r * (1 + 0.05 * np.cos(a * 2 + seme)) - 0.010 * np.cos(x * 9 + seme), np.abs(x) - lungo / 2)
    corpo = togli(corpo, np.maximum(spirale(q[:, 1], q[:, 2], r * 0.90, 2.2, 0.22), lungo / 2 - 0.045 - np.abs(x)), 0.008)
    lembo = np.maximum(np.abs(q[:, 2] - r * 0.55) - r * 0.62, np.abs(q[:, 1] - r * 0.86 + 0.5 * (q[:, 2] - r * 0.2)) - 0.020)        # il lembo libero, che non aderisce
    corpo = fondi(corpo, np.maximum(lembo, np.abs(x) - lungo / 2 + 0.01), 0.02)
    prima = np.full(len(q), 9.0) if s.d is None else s.d.copy()
    s.piu(corpo, 0.0, 1.0)
    t = np.abs(x) / (lungo / 2); fascia = (np.abs(t - 0.80) < 0.035) | (np.abs(t - 0.66) < 0.018) | (np.abs(t - 0.36 - 0.05 * np.cos(a * 6)) < 0.045)
    s.m = np.where((corpo <= prima) & fascia, 0.0, s.m)
    fr = np.maximum(np.abs(rr - r * 0.93) - 0.024, np.maximum(np.abs(x) - lungo / 2 - 0.075 - 0.02 * np.cos(a * 5 + seme), lungo / 2 - 0.02 - np.abs(x))) + 0.016 * (np.cos(a * 15) < -0.25)
    s.piu(fr, 0.0, 0.0)
    for sx in (-1, 1):
        s.piu(np.hypot(rr - r * 1.05, x - sx * lungo * 0.26 - 0.02 * np.sin(a)) - 0.022 - 0.004 * np.cos(a * 18 + 120 * x), 0.004, 2.0)


def _bagagli(p):
    s = Pezzi()
    _sacco(p - V(0.02, 0, -0.10), s, 0.37, 0.80, 0.33, 1)
    _sacco((p - V(-0.74, 0.0, -0.06)) @ giro(2, 9), s, 0.34, 0.68, 0.31, 2)
    q = (p - V(0.98, 0.265, -0.30)) @ (giro(1, 24) @ giro(2, 84))                 # quello caduto su un fianco
    r = Pezzi(); _sacco(q + V(0, 0.30, 0), r, 0.29, 0.62, 0.27, 3, siede=False)
    prima = s.d.copy(); s.piu(np.maximum(r.d, -p[:, 1])); s.m = np.where(r.d < prima, r.m, s.m)
    _tappeto((p - V(0.10, 0.168, 0.52)) @ giro(1, 5), s, 1.95, 0.170, 0)
    _tappeto((p - V(-0.12, 0.158, 0.86)) @ giro(1, -7), s, 1.70, 0.160, 2)
    _tappeto((p - V(0.06, 0.440, 0.69)) @ (giro(1, 11) @ giro(2, 3)), s, 1.80, 0.140, 4)
    s.d = np.maximum(s.d, -p[:, 1] - 0.02)
    return s.fine()


def _tavola(p):
    """Una tavola bassa coi piedi curvi e, sopra, il vassoio di rame: la teiera col becco lungo, tre bicchieri, i datteri."""
    s = Pezzi(); x, y, z = p.T; rr = np.hypot(x, z); a = np.arctan2(x, z)
    s.piu(np.maximum(rr - 0.425 - 0.013 * np.cos(a * 8), np.abs(y - 0.335) - 0.015) - 0.006)
    s.piu(np.maximum(np.abs(rr - 0.360) - 0.017, np.abs(y - 0.280) - 0.046) + 0.011 * liscio(0.35, 0.75, np.cos(a * 20)) * (np.abs(y - 0.278) < 0.030), 0.008)
    for k in range(4):
        u, v = np.sin(k * np.pi / 2 + 0.785), np.cos(k * np.pi / 2 + 0.785)
        punti, rg = curva([(0.345 * u, 0.29, 0.345 * v), (0.40 * u, 0.18, 0.40 * v), (0.345 * u, 0.06, 0.345 * v), (0.40 * u, 0.026, 0.40 * v)], [.036, .031, .021, .026], 5)
        s.piu(catena(p, punti, rg, 0.006), 0.012)
    s.piu(np.maximum(rr - 0.285, np.abs(y - 0.364) - 0.009), 0.0, 1.0)
    s.piu(np.hypot(rr - 0.283, y - 0.376) - 0.012 - 0.003 * np.cos(a * 36), 0.006, 1.0)
    t = p - V(-0.055, 0.372, 0.035); r1 = np.hypot(t[:, 0], t[:, 2]); b = np.arctan2(t[:, 0], t[:, 2])
    s.piu(ellissoide(t, (0, .082, 0), (.090, .078, .090)) + 0.0035 * np.cos(b * 10), 0.0, 1.0)
    s.piu(np.maximum(r1 - 0.056 + 0.9 * np.maximum(t[:, 1] - 0.002, 0), np.abs(t[:, 1] - 0.010) - 0.012), 0.006, 1.0)
    s.piu(np.maximum(r1 - 0.036 - 0.10 * np.maximum(t[:, 1] - 0.175, 0), np.abs(t[:, 1] - 0.172) - 0.028), 0.014, 1.0)
    s.piu(np.maximum(r1 - 0.046 + 0.62 * (t[:, 1] - 0.202), np.abs(t[:, 1] - 0.230) - 0.030) * 0.85, 0.003, 1.0)
    s.piu(ellissoide(t, (0, .272, 0), (.013, .017, .013)), 0.004, 1.0)
    punti, rg = curva([(.070, .062, 0), (.125, .078, 0), (.158, .150, 0), (.205, .188, 0)], [.021, .016, .011, .010], 6); s.piu(catena(t, punti, rg, 0.004), 0.012, 1.0)
    punti, rg = curva([(-.040, .178, 0), (-.105, .200, 0), (-.142, .135, 0), (-.110, .062, 0), (-.080, .052, 0)], [.009, .010, .011, .010, .009], 6); s.piu(catena(t, punti, rg, 0.003), 0.006, 1.0)
    for cx, cz in ((0.150, -0.150), (0.175, 0.105), (-0.120, -0.175)):
        o = p - V(cx, 0.372, cz); r2 = np.hypot(o[:, 0], o[:, 2]); q = 0.024 + 0.17 * o[:, 1]
        s.piu(togli(np.maximum(r2 - q, np.abs(o[:, 1] - 0.028) - 0.028), np.maximum(r2 - q + 0.009, 0.020 - o[:, 1]), 0.003), 0.0, 1.0)
        s.piu(np.maximum(r2 - q + 0.007, np.abs(o[:, 1] - 0.020) - 0.018), 0.0, 2.0)
    o = p - V(0.045, 0.372, -0.030); r2 = np.hypot(o[:, 0], o[:, 2])
    s.piu(np.maximum(np.abs(np.linalg.norm(o - V(0, 0.085, 0), axis=1) - 0.080) - 0.007, o[:, 1] - 0.045), 0.0, 1.0)
    for k in range(9):
        g = k * 2.4; r = 0.018 * np.sqrt(k)
        s.piu(ellissoide((o - V(np.sin(g) * r, 0.036 + 0.010 * (k % 3), np.cos(g) * r)) @ giro(1, 60 * k), (0, 0, 0), (0.021, 0.012, 0.012)), 0.0, 2.0)
    s.d = np.maximum(s.d, -y)
    return s.fine()


def tavola():
    return scolpisci(_tavola, (-0.47, -0.03, -0.47), (0.47, 0.70, 0.47), 0.0062)


def bagagli():
    return scolpisci(_bagagli, (-1.22, -0.05, -0.74), (1.60, 1.12, 1.16), 0.0135)


FORME = {"cantore": cantore, "canna_cava": canna_cava, "canna_lume": canna_lume, "zucca": zucca, "costole_a": costole_a, "costole_b": costole_b, "costole_c": costole_c, "vertebra": vertebra, "cappuccio": cappuccio, "cranio_cobra": cranio_cobra,
         "loto_chino": loto_chino, "foglia_loto": foglia_loto, "loto_lume": loto_lume, "anello_luna": anello_luna, "portale_rosso": portale_rosso, "giare": giare, "bagagli": bagagli, "tavola": tavola}
RESTA = {"cantore": 0.26, "canna_cava": 0.30, "canna_lume": 0.34, "costole_a": 0.30, "costole_b": 0.30, "costole_c": 0.30, "vertebra": 0.30, "cappuccio": 0.30, "cranio_cobra": 0.34, "loto_chino": 0.155, "foglia_loto": 0.15, "loto_lume": 0.34,
         "anello_luna": 0.28, "portale_rosso": 0.26, "zucca": 0.5, "giare": 0.16, "bagagli": 0.15, "tavola": 0.13}
TINTE = {"canna_cava": (150, 160, 96), "canna_lume": (150, 160, 96), "costole_a": (196, 178, 150), "costole_b": (196, 178, 150), "costole_c": (196, 178, 150), "vertebra": (196, 178, 150), "cappuccio": (196, 178, 150), "cranio_cobra": (196, 178, 150),
         "loto_chino": (206, 202, 200), "foglia_loto": (160, 180, 170), "loto_lume": (206, 202, 200), "anello_luna": (190, 190, 200), "portale_rosso": (190, 60, 48), "giare": (178, 110, 74), "bagagli": (176, 152, 110), "tavola": (120, 74, 44)}


def _una(chi):
    nome, dove, grande, deposito = chi
    da = os.path.join(deposito, nome + ".npz") if deposito else ""
    if da and os.path.exists(da):
        with np.load(da) as g:
            grezza = tuple(g[k] for k in "pncf")
    else:
        grezza = intera(FORME[nome](), 0.004)[:4]
        if da:
            np.savez(da, **dict(zip("pncf", grezza)))
    p, n, c, f = grezza
    tieni, facce = snellisci(p, n, c, f, min(120000, int(len(f) * RESTA.get(nome, 0.4))))
    forma = (p[tieni], n[tieni], c[tieni], facce)
    print("%-16s %6d triangoli, ne restano %6d (%d vertici)  da %s a %s" % (nome, len(f), len(facce), len(tieni), np.round(p.min(0), 2), np.round(p.max(0), 2)), flush=True)
    if dove:
        foto(dove, nome, forma, grande, ((205, 8), (180, 4), (20, 12)), TINTE.get(nome, (150, 146, 156)))
    return forma


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--insieme", type=int, default=2)
    a.add_argument("--grande", type=int, default=620); a.add_argument("--uscita", default=USCITA)
    a.add_argument("--dentro", action="store_true", help="con --solo: rifà quelle dette dentro il file che c'è già")
    a.add_argument("--deposito", default="", help="cartella dove tenere le forme intere già calcolate (si buttano a mano quando cambia la formula)")
    o = a.parse_args()
    nomi = [x for x in o.solo.split(",") if x] or list(FORME)
    with multiprocessing.Pool(max(1, o.insieme)) as squadra:
        fatte = dict(zip(nomi, squadra.map(_una, [(n, o.foto, o.grande, o.deposito) for n in nomi], chunksize=1)))
    if o.solo and not o.dentro:
        return
    if o.dentro and os.path.exists(o.uscita):
        vecchie = leggi_glb(o.uscita); vecchie.update(fatte); fatte = {n: vecchie[n] for n in FORME if n in vecchie}
    scrivi_glb(o.uscita, fatte)
    print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB,", sum(len(f[3]) for f in fatte.values()), "triangoli")


if __name__ == "__main__":
    main()
