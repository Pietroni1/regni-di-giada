#!/usr/bin/env python3
"""Chi dorme nella Cripta delle Mille Lanterne: volti con gli occhi chiusi, mani, lanterne, mantelli, cera. Sono i pezzi con cui sale_cripta.py compone nicchie,
colonne e varchi; ogni figura si scolpisce nelle misure di una persona alta un metro e ottanta e poi si ingrandisce.

Un volto si scolpisce una volta sola, fitto, e si rimette dove serve (`testa_pelle`): sono quattro persone diverse, non una con quattro cappelli.
"""
import numpy as np

from sale_attrezzi import CARNE, CERA, LUCE, METALLO, PIETRA, STOFFA, VESTE, V, Forma, base, borchia, curva, dito, giro, liscio, pelle, piastre, posa, rumore, solchi, sposta, spigola, tornito, tubo, unite, uovo

SPECCHIO = np.diag([-1.0, 1.0, 1.0])

# come cambia un volto dall'altro: mascella (larga/stretta), guance, naso, labbra, età
CHI = {
    "quieta": {"masc": 0.92, "guance": 1.06, "naso": 0.94, "labbra": 1.10, "eta": 0.0, "ciglio": 1.0},
    "forte": {"masc": 1.08, "guance": 0.92, "naso": 1.10, "labbra": 0.96, "eta": 0.25, "ciglio": 1.25},
    "vecchio": {"masc": 1.00, "guance": 0.80, "naso": 1.14, "labbra": 0.86, "eta": 1.0, "ciglio": 1.45},
    "bimbo": {"masc": 0.94, "guance": 1.24, "naso": 0.74, "labbra": 1.00, "eta": -0.6, "ciglio": 0.7},
}


def _occhio_chiuso(s, kw):
    s.ell((0.0345, 0.0045, 0.0610), (0.0238, 0.0182, 0.0250), 0.0040, **kw)
    ciglia = [(0.0140, 0.0010, 0.0815), (0.0240, -0.0075, 0.0850), (0.0355, -0.0105, 0.0842), (0.0470, -0.0075, 0.0782), (0.0580, 0.0010, 0.0675)]
    s.cur(ciglia, [0.0018, 0.0032, 0.0038, 0.0034, 0.0018], 0.0022, **kw)
    s.cur([(a, b - 0.0054, c + 0.0010) for a, b, c in ciglia], [0.0014, 0.0024, 0.0028, 0.0025, 0.0014], 0.0024, due=True, togli=True)
    s.cur([(0.0135, 0.0140, 0.0870), (0.0255, 0.0232, 0.0880), (0.0415, 0.0238, 0.0815), (0.0575, 0.0140, 0.0680)], [0.0016, 0.0026, 0.0026, 0.0014], 0.0040, due=True, togli=True)      # la piega di sopra


UNCINI = ((0.0225, 0.0170), (0.0345, 0.0228), (0.0465, 0.0182))        # dove la palpebra è presa (x, y), da una parte


def _occhio_desto(s, kw):
    """Spalancato: il bulbo d'alabastro (iride e pupilla le fa `iridi`), la palpebra raccolta in su, sotto la borsa di chi non dorme da mille anni."""
    s.ell((0.0350, 0.0030, 0.0585), (0.0226, 0.0202, 0.0262), 0.0008, CARNE, True)
    su = [(0.0125, 0.0000, 0.0800), (0.0225, 0.0165, 0.0868), (0.0345, 0.0222, 0.0876), (0.0470, 0.0178, 0.0812), (0.0592, 0.0010, 0.0668)]; giu = [(0.0125, -0.0004, 0.0800), (0.0225, -0.0125, 0.0856), (0.0345, -0.0166, 0.0852), (0.0470, -0.0126, 0.0796), (0.0592, 0.0008, 0.0668)]
    s.cur(su, [0.0022, 0.0036, 0.0040, 0.0036, 0.0020], 0.0022, **kw); s.cur([(a, b + 0.0068, c - 0.0010) for a, b, c in su], [0.0016, 0.0034, 0.0038, 0.0034, 0.0016], 0.0030, **kw); s.cur(giu, [0.0018, 0.0028, 0.0032, 0.0028, 0.0018], 0.0022, **kw)
    s.cur([(0.0160, -0.0150, 0.0880), (0.0345, -0.0250, 0.0860), (0.0530, -0.0160, 0.0735)], [0.0016, 0.0034, 0.0014], 0.0050, **kw); s.cur([(0.0160, -0.0205, 0.0895), (0.0345, -0.0305, 0.0885), (0.0540, -0.0210, 0.0750)], [0.0012, 0.0022, 0.0010], 0.0045, due=True, togli=True)
    for x, y in UNCINI:
        s.ell((x, y + 0.0040, 0.0872 - 0.10 * abs(x - 0.0290)), (0.0030, 0.0052, 0.0036), 0.0035, **kw)


UNCINI_STANCHI = ((0.0222, 0.0196), (0.0345, 0.0262), (0.0472, 0.0206))


def _occhio_stanco(s, kw):
    """Quello del gigante: le palpebre vorrebbero chiudersi, e i fili le tirano su in tre punte, come un telo appeso a tre chiodi. Fra una punta e l'altra la palpebra ricade sull'iride; sotto,
    due borse. Lo sguardo è un poco in giù: guarda chi entra."""
    s.ell((0.0350, 0.0020, 0.0585), (0.0226, 0.0212, 0.0262), 0.0008, CARNE, True); z = lambda x, y: 0.0884 - 0.16 * max(x - 0.0300, 0.0) - 0.05 * abs(y - 0.004)
    su = [(0.0125, -0.0010, 0.0800), (0.0170, 0.0068, 0.0845)] + [(x, y, z(x, y)) for x, y in ((0.0222, 0.0178), (0.0284, 0.0102), (0.0345, 0.0244), (0.0408, 0.0100), (0.0472, 0.0186))] + [(0.0532, 0.0074, 0.0762), (0.0594, -0.0004, 0.0668)]
    giu = [(0.0125, -0.0014, 0.0800), (0.0225, -0.0142, 0.0860), (0.0345, -0.0188, 0.0856), (0.0472, -0.0146, 0.0798), (0.0594, -0.0006, 0.0668)]
    s.cat(su, [0.0022, 0.0034, 0.0032, 0.0040, 0.0034, 0.0040, 0.0032, 0.0034, 0.0020], 0.0014, dentro=0.0020, **kw); s.cur(giu, [0.0018, 0.0030, 0.0036, 0.0030, 0.0018], 0.0022, **kw)
    # il telo: dalla riga delle ciglia in su, fin sotto l'arcata; ogni punta tira una piega che si assottiglia salendo lungo il suo filo
    s.cur([(0.0135, 0.0080, 0.0790), (0.0240, 0.0200, 0.0838), (0.0345, 0.0240, 0.0838), (0.0470, 0.0200, 0.0772), (0.0585, 0.0076, 0.0650)], [0.0036, 0.0070, 0.0078, 0.0068, 0.0032], 0.0040, **kw)
    for (x, y), via in zip(UNCINI_STANCHI, (-0.0016, 0.0002, 0.0022)):
        s.cat([(x, y - 0.0030, z(x, y) + 0.0002), (x + via * 0.4, y + 0.0058, z(x, y) + 0.0022), (x + via, y + 0.0150, z(x, y) + 0.0016)], [0.0036, 0.0027, 0.0010], 0.0036, dentro=0.0010, **kw)
        for lato in (-1, 1):                                                              # le grinze che partono dalla punta
            s.cat([(x + lato * 0.0010, y + 0.0020, z(x, y) + 0.0038), (x + lato * 0.0052, y - 0.0050, z(x + lato * 0.005, y - 0.005) + 0.0036)], [0.0009, 0.0004], 0.0022, due=True, togli=True)
    for y, g, r in ((-0.0262, 0.0022, 0.0040), (-0.0356, 0.0010, 0.0030)):                # le borse, una sotto l'altra, con la loro riga
        s.cur([(0.0165, y + 0.0100, 0.0880), (0.0345, y, 0.0862 + g), (0.0540, y + 0.0092, 0.0738)], [0.0014, r, 0.0012], 0.0050, **kw); s.cur([(0.0165, y + 0.0046, 0.0896), (0.0345, y - 0.0056, 0.0890 + g), (0.0540, y + 0.0040, 0.0752)], [0.0010, 0.0021, 0.0009], 0.0040, due=True, togli=True)


def fili(fascia=0.110, grosso=0.00215):
    """I fili d'oro del gigante: dalla punta della palpebra, dove un gancio la prende, su dritti fino alla fascia, aperti a ventaglio. Tesi: si vede che tirano."""
    q = []
    for sx in (-1, 1):
        for x, y in UNCINI_STANCHI:
            z = 0.0884 - 0.16 * max(x - 0.0300, 0.0); u = np.linspace(0, 1, 9); su = V(sx * x * 1.16, fascia, z - 0.0010); giu = V(sx * x, y + 0.0040, z + 0.0050)
            tese = np.array([giu + (su - giu) * k for k in u]); pelle_ = posa(lambda g: volto(g, "forte", 0.0, CARNE, "stanco"), tese, (0, 0, -1), 0.12, 80)[:, 2] + grosso * 1.05; alza = np.maximum(pelle_ - tese[:, 2], 0.0)
            for _ in range(2):                                                            # (teso: non segue le conche, passa sui punti che sporgono)
                alza[1:-1] = np.maximum(alza[1:-1], (alza[:-2] + alza[2:]) / 2)
            tese[:, 2] += np.where((u > 0) & (u < 1), alza, np.clip(alza, 0, 0.004)); q.append(tubo([(sx * x, y - 0.0068, z - 0.0030), (sx * x, y - 0.0082, z + 0.0034), (sx * x, y - 0.0030, z + 0.0066), tuple(giu)] + [tuple(p) for p in tese[1:]], [grosso * k for k in (0.35, 0.80, 1.10, 1.0)] + [grosso * (0.88 + 0.14 * k) for k in u[1:]], METALLO, 6, 2))
            q.append(uovo(tuple(giu + V(0, 0.0016, 0)), (grosso * 1.9, grosso * 1.5, grosso * 1.9), METALLO, lati=7, fette=4))
    return q


def iridi_stanche(spicchi=64):
    """Le iridi del gigante: raggi, non cerchi. Attorno a una pupilla piccola la luce esce dal fondo, calda, e verso l'orlo si spegne; ogni raggio è lungo e chiaro a modo suo (la `piega` dice quanto).
    Un puntino bagnato in alto le fa vive."""
    fatte = []; a = np.linspace(0, 2 * np.pi, spicchi, endpoint=False); g = np.random.RandomState(5); forte = g.uniform(0, 1, spicchi) * 0.75 + 0.25 * (np.arange(spicchi) % 2); ox, oy = 0.0336, 0.0012
    r_ = [0.0022, 0.0034, 0.0056, 0.0084, 0.0104, 0.0116]; luce = [np.full(spicchi, 1.0), 0.90 + 0.10 * forte, 0.55 + 0.32 * forte, 0.26 + 0.34 * forte ** 1.5, 0.10 + 0.12 * forte, np.full(spicchi, 0.02)]
    def cupola(sx, x, y, raggi, z, m, piega):
        n = len(a); P = np.concatenate([np.stack([sx * x + r * np.cos(a), y + r * np.sin(a), z + 0.0024 * (1 - (r / 0.0125) ** 2) + 0 * a], 1) for r in raggi]); N = np.concatenate([np.stack([r * 30 * np.cos(a), r * 30 * np.sin(a), 1 + 0 * a], 1) for r in raggi]); N /= np.linalg.norm(N, axis=1)[:, None]
        F = [q for i in range(len(raggi) - 1) for j in range(n) for q in ((i * n + j, (i + 1) * n + j, (i + 1) * n + (j + 1) % n), (i * n + j, (i + 1) * n + (j + 1) % n, i * n + (j + 1) % n))]; return [P, N, np.full(len(P), m), np.array(F, np.int64), np.asarray(piega, float), np.full(len(P), 0.5)]
    for sx in (-1, 1):
        fatte.append(cupola(sx, ox, oy, r_, 0.0850, LUCE, np.concatenate(luce))); fatte.append(cupola(sx, ox, oy, (0.0002, 0.0014, 0.0023), 0.0853, PIETRA, np.zeros(3 * spicchi)))
        fatte.append(uovo((sx * 0.0350, 0.0020, 0.0576), (0.0225, 0.0211, 0.0262), CARNE, lati=16, fette=9, piega=0.42, spigolo=0.2))                              # il bulbo, a mano: fra la palpebra e l'iride non resta mai un buco
        x, y = sx * ox - 0.0036, oy + 0.0040; fatte.append(uovo((x, y, 0.0869), (0.0011, 0.0009, 0.0006), LUCE, lati=8, fette=4, piega=1.0, spigolo=1.0))      # (lo spigolo dice a `Scena.iridi` che non è iride: resta del colore del lume)
    return fatte


def iridi(lati=30):
    """L'iride che fa luce e la pupilla nera, nelle misure del volto: cupoline fatte a mano sul davanti del bulbo (con la griglia verrebbero sfrangiate)."""
    fatte = []; a = np.linspace(0, 2 * np.pi, lati, endpoint=False)
    for sx in (-1, 1):
        for rr, z, m, piega in (((0.0047, 0.0080, 0.0113), 0.0850, LUCE, 0.9), ((0.0002, 0.0030, 0.0051), 0.0853, PIETRA, 0.0)):
            P = np.concatenate([np.stack([sx * 0.0336 + r * np.cos(a), 0.0024 + r * np.sin(a), z + 0.0024 * (1 - (r / 0.0125) ** 2) + 0 * a], 1) for r in rr]); N = np.concatenate([np.stack([r * 30 * np.cos(a), r * 30 * np.sin(a), 1 + 0 * a], 1) for r in rr]); N /= np.linalg.norm(N, axis=1)[:, None]
            F = [q for i in range(2) for j in range(lati) for q in ((i * lati + j, (i + 1) * lati + j, (i + 1) * lati + (j + 1) % lati), (i * lati + j, (i + 1) * lati + (j + 1) % lati, i * lati + (j + 1) % lati))]
            fatte.append([P, N, np.full(len(P), m), np.array(F, np.int64), np.full(len(P), piega), np.full(len(P), 0.5)])
    return fatte


def uncini(fascia=0.0800, grosso=1.0):
    """I ferri che tengono aperti gli occhi, nelle misure del volto: sei uncini, dall'orlo della palpebra alla fascia sulla fronte. Reti fatte a mano (`tubo`)."""
    q = []
    for sx in (-1, 1):
        for x, y in UNCINI:
            z = 0.0888 - 0.16 * max(x - 0.0290, 0.0); q.append(tubo([(sx * x, y - 0.0042, z - 0.0040), (sx * x, y - 0.0050, z + 0.0030), (sx * x, y + 0.0010, z + 0.0062), (sx * x * 1.01, y + 0.0120, z + 0.0068), (sx * x * 1.03, 0.0520, z + 0.0050), (sx * x * 1.05, fascia, z - 0.0010)],
                                                                         [0.0006 * grosso, 0.0013 * grosso, 0.0017 * grosso, 0.0016 * grosso, 0.0016 * grosso, 0.0018 * grosso], METALLO, 6, 3))
    return q


def volto(s, chi="quieta", inquieto=0.0, m=CARNE, desto=False):
    """Un volto che dorme. Origine nel mezzo del cranio, faccia verso +z, alto 0,23 dal mento alla cima (si scolpisce in quelle misure e si ingrandisce).
    `inquieto` (0-1): le ciglia si aggrottano, la bocca si apre. `desto`: l'unico che non dorme: gli occhi spalancati, con la palpebra pizzicata in tre punti (gli uncini: `uncini`)."""
    o = CHI[chi]; J, G, N, L, E, C = o["masc"], o["guance"], o["naso"], o["labbra"], o["eta"], o["ciglio"]; I = inquieto; giu = 0.010 * I
    kw = {"m": m, "due": True}
    # le masse: il cranio, la fronte, la mascella, il muso su cui posano le labbra. Prima queste, e che stiano bene da sole
    s.ell((0, 0.030, -0.014), (0.0790, 0.1030, 0.0980), 0, m)
    s.ell((0, 0.0560, 0.0260), (0.0600, 0.0500, 0.0600), 0.030, m)
    s.ell((0, -0.0340 - giu * 0.5, 0.0240), (0.0585 * J, 0.0800 + giu * 0.6, 0.0640), 0.034, m)
    s.ell((0.0420 * J, -0.0600 - giu, 0.0220), (0.0215, 0.0300, 0.0360), 0.028, **kw)
    s.ell((0, -0.0590 - giu * 0.6, 0.0500), (0.0370 * (0.6 + 0.4 * J), 0.0320, 0.0470), 0.026, m)
    s.ell((0, -0.0985 - giu, 0.0690), (0.0220 * J, 0.0165, 0.0200), 0.022, m)
    s.ell((0.0420, -0.0230, 0.0590), (0.0245, 0.0230 * G, 0.0200 * (0.6 + 0.4 * G)), 0.022, **kw)
    if E > 0.5:
        s.ell((0.0475, -0.0530, 0.0870), (0.0150, 0.0240, 0.0170), 0.022, due=True, togli=True)                                  # le guance del vecchio
    # l'arcata: non un verme appoggiato, una cresta che nasce dalla fronte e fa da tetto all'occhio
    if desto:                                                                                                                     # chi non può dormire: le sopracciglia salgono verso il centro
        s.cur([(0.0075, 0.0330, 0.0900), (0.0225, 0.0400, 0.0885), (0.0415, 0.0385, 0.0795), (0.0620, 0.0240, 0.0610)], [0.0050 * C, 0.0060 * C, 0.0060 * C, 0.0038], 0.0130, **kw)
    else:
        s.cur([(0.0070, 0.0190 - 0.006 * I, 0.0890), (0.0225, 0.0330 + 0.004 * I, 0.0880), (0.0415, 0.0365, 0.0790), (0.0610, 0.0260, 0.0610)], [0.0046 * C, 0.0062 * C, 0.0064 * C, 0.0040], 0.0130, **kw)
    s.ell((0.0335, 0.0100, 0.1005), (0.0245, 0.0185, 0.0215), 0.0110, due=True, togli=True)
    s.ell((0.0170, 0.0080, 0.0985), (0.0090, 0.0120, 0.0130), 0.0080, due=True, togli=True)
    # la palpebra: un guscio tondo e liscio, chiuso; le ciglia disegnano un arco che pende
    if desto:
        (_occhio_stanco if desto == "stanco" else _occhio_desto)(s, kw)
    else:
        _occhio_chiuso(s, kw)
    # il naso, dritto: la radice si perde nell'arcata
    s.cur([(0, 0.0250, 0.0850), (0, 0.0080, 0.0860), (0, -0.0095, 0.0870 + 0.0080 * N), (0, -0.0245, 0.0900 + 0.0165 * N)], [0.0080, 0.0068 * N, 0.0078 * N, 0.0098 * N], 0.0100, m)
    s.ell((0.0118 * N, -0.0300, 0.0985), (0.0070 * N, 0.0070, 0.0100), 0.0055, **kw)
    s.ell((0.0066 * N, -0.0380, 0.1035), (0.0040, 0.0032, 0.0062), 0.0018, due=True, togli=True)
    s.cat([(0, -0.0410, 0.1060), (0, -0.0500, 0.1060)], [0.0028, 0.0032], 0.0040, togli=True)
    # le labbra: piene, ferme, con gli angoli appena in su. Se il sonno è inquieto si schiudono
    a = 0.0052 * I; giu_ = 0.0042 if desto else 0.0
    s.cur([(0, -0.0560, 0.0985), (0.0068, -0.0542, 0.0990), (0.0165, -0.0578, 0.0935), (0.0250, -0.0604 - giu_, 0.0845)], [0.0052 * L, 0.0060 * L, 0.0046 * L, 0.0016], 0.0030, **kw)
    s.cur([(0, -0.0692 - 2 * a, 0.0965), (0.0095, -0.0684 - 2 * a, 0.0950), (0.0205, -0.0638 - a, 0.0870)], [0.0072 * L, 0.0064 * L, 0.0026], 0.0030, **kw)
    s.cur([(0, -0.0624 - a, 0.1050), (0.0070, -0.0610 - a, 0.1050), (0.0170, -0.0614 - a, 0.0985), (0.0272, -0.0598 - giu_ * 1.4, 0.0870)], [0.0020 + a, 0.0018 + a, 0.0019 + a * 0.7, 0.0016], 0.0014, due=True, togli=True)
    s.ell((0, -0.0830 - giu, 0.1040), (0.0180, 0.0062, 0.0090), 0.0120, togli=True)
    if I > 0:                                                                                                                     # la fronte che si stringe
        s.cat([(0.0052, 0.0180, 0.1000), (0.0076, 0.0420, 0.0960)], [0.0030 * I, 0.0016 * I], 0.005, due=True, togli=True)
    if E > 0.4:                                                                                                                  # il tempo: ai lati della bocca, sulla fronte, sotto gli occhi
        s.cur([(0.0205, -0.0310, 0.0985), (0.0320, -0.0480, 0.0915), (0.0350, -0.0690, 0.0800)], [0.0030 * E, 0.0036 * E, 0.0012], 0.006, due=True, togli=True)
        s.cur([(0.0180, -0.0190, 0.0890), (0.0350, -0.0245, 0.0850), (0.0520, -0.0170, 0.0720)], [0.0012, 0.0024 * E, 0.0010], 0.005, due=True, togli=True)
        if E > 0.6:
            for h in (0.056, 0.070, 0.084):
                s.cur([(0, h + 0.002, 0.0915), (0.022, h, 0.0870), (0.044, h - 0.005, 0.0700)], [0.0017, 0.0016, 0.0006], 0.006, due=True, togli=True)
    # le orecchie coi lobi lunghi
    s.ell((0.0790, -0.0020, -0.0120), (0.0080, 0.0290, 0.0185), 0.004, gira=giro(1, 20), **kw); s.ell((0.0870, 0.0020, -0.0070), (0.0050, 0.0165, 0.0095), 0.003, due=True, gira=giro(1, 20), togli=True)
    s.ell((0.0780, -0.0350, -0.0040), (0.0065, 0.0145, 0.0080), 0.004, **kw)
    s.cat([(0, -0.070, -0.010), (0, -0.150, -0.022)], [0.044, 0.052], 0.016, m)                                                    # il collo


def testa(s, chi="quieta", inquieto=0.0, capo=""):
    """Il volto con quello che ha in testa. `capo`: "" (sta sotto un cappuccio), "crocchia", "lunghi", "calvo"."""
    volto(s, chi, inquieto)


def viso_pelle(chi="quieta", inquieto=0.0, triangoli=1500, passo=0.0032, desto=False):
    """Il volto che sta in un cappuccio: solo il davanti, coi triangoli dove si guarda (occhi, bocca, naso)."""
    conta = lambda p: 1.0 + 5.0 * np.exp(-(((np.abs(p[:, 0]) - 0.035) / 0.030) ** 2 + (p[:, 1] / 0.020) ** 2)) + 5.0 * np.exp(-((p[:, 0] / 0.032) ** 2 + ((p[:, 1] + 0.058) / 0.024) ** 2)) - 0.6 * (p[:, 2] < 0.02)
    from sale_attrezzi import taglia
    q = pelle(lambda s: volto(s, chi, inquieto, CARNE, desto), (-0.105, -0.16, -0.125), (0.105, 0.145, 0.135), passo, int(triangoli * 1.45), luce=(0.004, 0.012, 0.03), peso=conta)
    return taglia(q, lambda c: (c[:, 2] > -0.012) & (c[:, 1] < 0.112) & (np.abs(c[:, 0]) < 0.078))


# ------------------------------------------------------------------ mani e lanterne
def mani(s, c, r, m=CARNE):
    """Due mani a coppa attorno al piede di una lanterna larga `r`, coi pollici che la tengono. `c`: il centro del piede."""
    x0, y0, z0 = c
    s.ell((r * 0.80, y0 - 0.040, z0 - 0.022), (0.030, 0.046, 0.044), 0.012, m, True, giro(2, 24))
    for j in range(4):
        h = y0 - 0.056 + 0.0228 * j; rr = r + 0.007 - 0.006 * abs(j - 1.6) / 2
        punti = [(rr * np.sin(np.radians(g)), h + (0.012 - 0.004 * j) * k, z0 + rr * np.cos(np.radians(g))) for k, g in enumerate((104, 72, 42, 14 + 5 * j))]
        s.cur(punti, [0.0125, 0.0118, 0.0106, 0.0086], 0.003, m, True, n=2)
    s.cur([(r * 0.98, y0 - 0.010, z0 - 0.030), (r * 1.06, y0 + 0.030, z0 + 0.004), (r * 0.92, y0 + 0.058, z0 + 0.034)], [0.0150, 0.0128, 0.0092], 0.006, m, True, n=2)


def lanterna(s, c, r=0.080, h=0.165, tipo="esa", anello=True):
    """Il lume mai spento: `c` il centro del piede. "esa" a sei facce col tetto che si rialza sugli angoli, "tonda" di carta a spicchi."""
    x0, y0, z0 = c; alto = y0 + 0.014 + h
    if tipo == "esa":
        def facce(p):
            u, w = p[:, 0] - x0, p[:, 2] - z0; an = np.arctan2(u, w); g = np.round(an / (np.pi / 3)) * (np.pi / 3); return u * np.cos(g) - w * np.sin(g), u * np.sin(g) + w * np.cos(g)
        apo = r * 0.90; mezzo = apo * 0.57735; cy = y0 + 0.014 + h / 2
        s.piu(lambda p: np.maximum(facce(p)[1] - apo * 0.93, np.abs(p[:, 1] - cy) - h / 2), (x0, cy, z0), np.hypot(r, h / 2) * 1.05, 0, LUCE)
        def montanti(p):
            u, w = facce(p); return np.maximum(np.hypot(np.abs(u) - mezzo, np.maximum(np.abs(w - apo * 0.97), 0)) - 0.0105, np.abs(p[:, 1] - cy) - h / 2)
        s.piu(montanti, (x0, cy, z0), np.hypot(r, h / 2) * 1.1, 0.002, METALLO)
        s.piu(lambda p: np.maximum(np.abs(p[:, 1] - cy - h * 0.10) - 0.0050, facce(p)[1] - apo * 0.985), (x0, cy, z0), r * 1.3, 0.001, METALLO)
        for y in (y0 + 0.010, alto):
            s.piu(lambda p, y=y: np.maximum(np.abs(p[:, 1] - y) - 0.0125, facce(p)[1] - apo * 1.10), (x0, y, z0), r * 1.32, 0.002, METALLO)
        def tetto(p):
            u, w = facce(p); t = np.clip(w / apo, 0, 1.7); su = alto + apo * (0.62 * np.clip(1.32 - t, 0, 2) ** 1.6 + 0.34 * np.clip(np.abs(u) / mezzo - 0.55, 0, 1) ** 2 * liscio(0.7, 1.3, t))
            return np.maximum(np.maximum(p[:, 1] - su - 0.012, alto - 0.004 - p[:, 1]), w - apo * 1.36)
        s.piu(tetto, (x0, alto + 0.03, z0), r * 1.75, 0.002, METALLO); cima = alto + apo * 0.62 * 1.32 ** 1.6 + 0.012
    else:
        cy = y0 + h * 0.56
        def carta(p):
            u, w = p[:, 0] - x0, p[:, 2] - z0; a = np.arctan2(u, w); k = np.sqrt((np.hypot(u, w) / (r * 1.18)) ** 2 + ((p[:, 1] - cy) / (h * 0.56)) ** 2); return (k - 1.0) * r * 0.8 + 0.0050 * np.abs(np.cos(a * 5)) ** 4
        s.piu(carta, (x0, cy, z0), max(r * 1.2, h * 0.58), 0, LUCE); cima = cy + h * 0.56 + 0.022
        for y, su, giu in ((y0 + 0.010, 0.94, 0.52), (cy + h * 0.52, 0.50, 0.90)):          # il piattino e il cappello sporgono dalla carta: l'orlo che si vede è il loro, tondo
            s.piu(lambda p, y=y, su=su, giu=giu: np.maximum(np.hypot(p[:, 0] - x0, p[:, 2] - z0) - r * np.interp(p[:, 1], [y - 0.017, y + 0.017], [giu, su]), np.abs(p[:, 1] - y) - 0.017) * 0.8, (x0, y, z0), r * 1.02, 0.003, METALLO)
    s.ell((x0, cima, z0), (0.017, 0.017, 0.017), 0.004, METALLO)
    if anello:
        s.ane((x0, cima + 0.034, z0), 2, 0.024, 0.0068, 0.002, METALLO)
    return cima


def mani_fatte(r=0.080, m=CARNE, lati=5, giri=2):
    """Le stesse mani di `mani`, fatte a mano: dito per dito, con le nocche e le punte tonde. Con la griglia, a questa misura, venivano due blocchi."""
    q = [uovo((r * 0.82, -0.038, -0.020), (0.029, 0.047, 0.043), m, giro(2, 24), lati + 2, 4), tubo([(r * 0.80, -0.050, -0.026), (r * 0.94, -0.082, -0.056), (r * 1.10, -0.112, -0.086)], [0.030, 0.033, 0.040], m, lati + 2, 1)]
    for j in range(4):
        h = -0.056 + 0.0228 * j; rr = r + 0.0085 - 0.006 * abs(j - 1.6) / 2; punti = [(rr * np.sin(np.radians(g)), h + (0.012 - 0.004 * j) * k, rr * np.cos(np.radians(g))) for k, g in enumerate((112, 80, 47, 17 + 6 * j))]; q.append(dito(punti, [0.0112, 0.0128, 0.0116, 0.0094], m, lati, giri))
    q.append(dito([(r * 0.98, -0.014, -0.034), (r * 1.10, 0.022, -0.002), (r * 1.00, 0.056, 0.030)], [0.0150, 0.0136, 0.0100], m, lati, giri)); a = unite(*q); return unite(a, sposta(a, (SPECCHIO, V(0, 0, 0), 1.0)))


def lanterna_fatta(r=0.080, h=0.165, tipo="esa", anello=True, lati=12):
    """La lanterna di `lanterna`, nelle stesse misure, fatta a mano: facce piane, montanti dritti, il tetto che si rialza sugli angoli."""
    q = []; o = (0, 0, 0); gira = (giro(1, 30), V(0, 0, 0), 1.0)
    if tipo == "esa":
        apo = r * 0.90; alto = 0.014 + h; R = lambda k: apo * k / np.cos(np.pi / 6); an = [np.radians(30 + 60 * k) for k in range(7)]; esa = lambda prof, m=METALLO, **k: spigola(sposta(tornito(o, prof, m, 6, **k), gira), 25)
        q.append(esa([(0.018, R(0.93)), (0.030, R(0.93)), (0.014 + h * 0.5, R(0.94)), (alto - 0.020, R(0.93)), (alto - 0.008, R(0.93))], LUCE)); q[-1][4][:] = np.interp(q[-1][0][:, 1], [0.018, 0.045, alto - 0.040, alto - 0.008], [0.55, 1.0, 0.95, 0.45])
        for a, b in zip(an[:-1], an[1:]):
            p = lambda g, k, y: (R(k) * np.sin(g), y, R(k) * np.cos(g)); q += [tubo([p(a, 0.97, 0.004), p(a, 0.97, alto)], [0.0085, 0.0080], METALLO, 4, 1), tubo([p(a, 0.965, 0.014 + h * 0.60), p(b, 0.965, 0.014 + h * 0.60)], [0.0052, 0.0052], METALLO, 4, 1)]
        q += [esa([(-0.004, 0.0), (-0.004, R(0.98)), (0.006, R(1.17)), (0.015, R(1.17)), (0.022, R(1.05)), (0.022, R(0.90))]), esa([(alto - 0.013, R(0.90)), (alto - 0.013, R(1.04)), (alto + 0.001, R(1.12))])]
        su = lambda t, spigolo: alto + apo * (0.66 * max(1.36 - t, 0.0) ** 1.6 + (0.42 * np.clip(t - 0.55, 0, 1) ** 2 if spigolo else 0.0)); giri = (1.42, 1.18, 0.86, 0.50, 0.14); P = []
        for t, giu in ((0.98, 1),) + tuple((t, 0) for t in giri):
            for k in range(12):
                g = np.radians(30 * k); d = apo * t / (np.cos(np.pi / 6) if k % 2 else 1.0); P.append((d * np.sin(g), su(1.36, False) - 0.002 if giu else su(t, k % 2), d * np.cos(g)))
        F = [f for i in range(5) for k in range(12) for f in ((i * 12 + k, i * 12 + (k + 1) % 12, i * 12 + 12 + (k + 1) % 12), (i * 12 + k, i * 12 + 12 + (k + 1) % 12, i * 12 + 12 + k))]; n = len(P); q.append(spigola([np.array(P), None, np.full(n, METALLO), np.array(F, np.int64), np.repeat([0.45] + [0.95] * 5, 12), np.full(n, 0.62)], 17)); cima = su(0.0, False) - 0.004
    else:
        cy = h * 0.56; a = np.radians(np.linspace(-68, 68, 8)); q.append(tornito(o, [(cy + h * 0.56 * np.sin(k), r * 1.18 * np.cos(k)) for k in a], LUCE, lati, True)); cima = cy + h * 0.56 + 0.016; b = cy + h * 0.52
        q += [tornito(o, [(-0.006, 0.0), (-0.006, r * 0.46), (0.002, r * 0.60), (0.018, r * 0.74), (0.024, r * 0.66)], METALLO, 10), tornito(o, [(b - 0.018, r * 0.80), (b - 0.012, r * 0.95), (b - 0.002, r * 0.88), (b + 0.014, r * 0.44), (b + 0.020, 0.0)], METALLO, 10)]
    q.append(tornito(o, [(cima - 0.012, 0.007), (cima - 0.002, 0.0155), (cima + 0.010, 0.0150), (cima + 0.020, 0.0)], METALLO, 7))
    if anello:
        q.append(tubo([(0.022 * np.sin(k), cima + 0.036 + 0.022 * np.cos(k), 0.0) for k in np.linspace(0, 2 * np.pi, 11)], [0.0058] * 11, METALLO, 5, 1))
    return unite(*q)


def lanternina(c, r, h, quale=0, lati=12):
    """Una lanterna qualunque fatta al tornio, larga `r` e alta `h`: tonda, alta a soffietto, a cassetta, a goccia. `c`: il centro del piede. Carta a spicchi, piede e cappello di metallo."""
    x, y, z = c
    if quale == 2:
        a = r * 0.70; P, N, F, R = [], [], [], []
        for k in range(4):
            g = giro(1, 90 * k); w = len(P)
            for u, v, q in ((-1, 0.07, 0.5), (1, 0.07, 0.5), (1, 0.90, 0.5), (-1, 0.90, 0.5), (0, 0.46, 1.0)):
                P.append(V(x, y, z) + g @ V(u * a, v * h, a)); N.append(g @ V(0.25 * u, 0, 1)); R.append(q)
            F += [(w + i, w + (i + 1) % 4, w + 4) for i in range(4)]
        N = np.array(N); N /= np.linalg.norm(N, axis=1)[:, None]; n = len(P); pelli = [[np.array(P), N, np.full(n, LUCE), np.array(F, np.int64), np.array(R), np.full(n, 0.5)]]
        pelli += [tubo([(x + i * a * 1.04, y, z + j * a * 1.04), (x + i * a * 1.04, y + h * 0.95, z + j * a * 1.04)], [r * 0.095] * 2, METALLO, 4, 1) for i in (-1, 1) for j in (-1, 1)]; larghi, sotto, gira = (a * 1.52, a * 1.44), 4, 45
    else:
        carta = {0: ((0.05, 0.50), (0.14, 0.80), (0.32, 0.99), (0.52, 1.0), (0.72, 0.86), (0.88, 0.50)), 1: ((0.05, 0.72), (0.19, 0.80), (0.33, 0.72), (0.47, 0.80), (0.61, 0.72), (0.75, 0.80), (0.91, 0.72)), 3: ((0.05, 0.42), (0.13, 0.78), (0.30, 1.0), (0.46, 0.93), (0.62, 0.63), (0.92, 0.35))}[quale]
        if quale != 1:                                                                   # un profilo tondo davvero: da due metri si vedono gli angoli
            p = np.array(curva([(u, w, 0) for u, w in carta], [1] * len(carta), 6)[0]); carta = [tuple(p[int(round(k))][:2]) for k in np.linspace(0, len(p) - 1, 9)]
        pelli = [tornito(c, [(h * u, r * w) for u, w in carta], LUCE, lati, quale != 1)]; larghi, sotto, gira = (r * carta[0][1], r * carta[-1][1]), 9, 0
    a, b = larghi; g = (giro(1, gira), V(x, y, z), 1.0); o = (0, 0, 0); liscia = (lambda q: q) if sotto > 4 else (lambda q: spigola(q, 30))
    pelli += [sposta(liscia(tornito(o, [(0.0, a * 0.55), (0.0, a * 1.02), (0.045 * h, a * 1.14), (0.080 * h, a * 0.96)], METALLO, sotto)), g), sposta(liscia(tornito(o, [(0.885 * h, b * 0.95), (0.915 * h, b * 1.18), (0.965 * h, b * 0.78), (1.02 * h, r * 0.17), (1.07 * h, r * 0.11), (1.09 * h, 0.0)], METALLO, sotto)), g)]
    return pelli


# ------------------------------------------------------------------ chi dorme in piedi, avvolto nel mantello, col lume fra le mani
_tav = np.interp
APRE_Y = [0.0, 0.30, 0.72, 0.98, 1.12, 1.26, 1.37, 1.46]
APRE = [0.150, 0.105, 0.112, 0.165, 0.200, 0.165, 0.085, 0.020]
MANT_Y = [0.0, 0.10, 0.45, 0.90, 1.12, 1.28, 1.40, 1.50]
MANT_X = [0.470, 0.415, 0.355, 0.330, 0.325, 0.290, 0.215, 0.110]
MANT_Z = [0.385, 0.325, 0.270, 0.245, 0.235, 0.205, 0.160, 0.100]
VEST_Y = [0.0, 0.12, 0.50, 0.90, 1.10, 1.30, 1.40, 1.46]
VEST = [0.275, 0.235, 0.200, 0.172, 0.178, 0.160, 0.110, 0.060]


def in_piedi(s, seme=0, china=26.0, piega=0.0, gira=0.0, largo=1.0, fondo=1.0, lume="esa", fitte=8, corto=0.0, orlo=METALLO):
    """Alto un metro e ottanta, i piedi a y = 0, la faccia verso +z. `lume`: "esa", "tonda", "mani" (le mani giunte, il lume si scolpisce a parte), "" (le braccia restano sotto il
    mantello). `fondo` < 1 lo schiaccia: chi sta contro un muro. Rende la base della testa (per metterci il viso) e il piede del lume."""
    apre = lambda y: (_tav(y, APRE_Y, APRE) + 0.010 * np.sin(y * 8.0 + seme * 1.7)) * (1.0 if lume else 0.55)
    MX, MZ, VZ = np.array(MANT_X) * largo, np.array(MANT_Z) * fondo, np.array(VEST) * fondo
    def mantello(p):
        x, y, z = p.T; a = np.arctan2(x, z / fondo); rx = _tav(y, MANT_Y, MX); rz = _tav(y, MANT_Y, MZ)
        amp = _tav(y, [0, 0.20, 0.80, 1.22, 1.42], [0.046, 0.040, 0.026, 0.013, 0.004]) * (0.5 + 0.5 * fondo)
        d = (np.sqrt((x / rx) ** 2 + (z / rz) ** 2) - 1.0) * np.minimum(rx, rz) * 0.92 - amp * solchi(a, fitte, seme, 0.42, y)
        d = np.maximum(d, np.minimum(apre(y) - np.abs(x), z - 0.02)); return np.maximum(np.maximum(d, corto - y), y - 1.50)
    s.piu(mantello, (0, 0.74, 0), 0.98, 0.0, STOFFA)
    # la veste di sotto: pieghe fitte e dritte, la cintura annodata, il collo incrociato
    def veste(p):
        x, y, z = p.T; a = np.arctan2(x, z / fondo); rx = _tav(y, VEST_Y, VEST); rz = _tav(y, VEST_Y, VZ) + 0.022
        d = (np.sqrt((x / rx) ** 2 + (z / rz) ** 2) - 1.0) * np.minimum(rx, rz) * 0.92 - _tav(y, [0, 0.86, 0.96, 1.3], [0.018, 0.010, 0.004, 0.002]) * solchi(a, 19, seme + 3, 0.20, y * 0.4); return np.maximum(np.maximum(d, -y), y - 1.47)
    s.piu(veste, (0, 0.72, 0), 0.82, 0.0, VESTE)
    zc = _tav(0.905, VEST_Y, VZ) + 0.022
    s.piu(lambda p: np.maximum(np.abs((np.sqrt((p[:, 0] / 0.176) ** 2 + (p[:, 2] / (zc + 0.004)) ** 2) - 1.0) * 0.18) - 0.015, np.abs(p[:, 1] - 0.905) - 0.042), (0, 0.905, 0), 0.24, 0.006, METALLO)
    if lume:
        s.cat([(0.012, 0.90, zc + 0.020), (0.038, 0.70, zc + 0.042), (0.024, 0.44, zc + 0.052)], [0.022, 0.019, 0.030], 0.006, sch=(0.8, 1, 1.5)); s.cat([(-0.012, 0.90, zc + 0.020), (-0.040, 0.74, zc + 0.040), (-0.048, 0.55, zc + 0.046)], [0.022, 0.018, 0.026], 0.006, sch=(0.8, 1, 1.5))
        s.ell((0, 0.905, zc + 0.022), (0.034, 0.030, 0.022), 0.006)
    zp = _tav(1.30, VEST_Y, VZ) + 0.022
    if lume:                                                                      # il collo incrociato: si vede solo se il mantello è aperto
        s.cur([(0.108, 1.415, zp * 0.45), (0.052, 1.310, zp - 0.004), (-0.050, 1.140, zp + 0.012)], [0.024, 0.027, 0.024], 0.004, STOFFA, sch=(1, 1, 1.4)); s.cur([(-0.108, 1.415, zp * 0.45), (-0.050, 1.312, zp + 0.004), (0.034, 1.180, zp + 0.020)], [0.024, 0.027, 0.024], 0.004, STOFFA, sch=(1, 1, 1.4))
    # l'orlo del mantello: due righe che scendono dal collo a terra e incorniciano il lume
    yy = np.array([1.435, 1.36, 1.25, 1.12, 0.98, 0.80, 0.60, 0.40, 0.20, corto + 0.03]); ww = apre(yy); zz = _tav(yy, MANT_Y, MZ) * np.sqrt(np.clip(1 - (ww / _tav(yy, MANT_Y, MX)) ** 2, 0.02, 1)) + 0.006
    s.cat([(a, b, c) for a, b, c in zip(ww, yy, zz)], [0.0175] * len(yy), 0.004, orlo, True)
    # le braccia escono dal mantello, con le maniche larghe che pendono dai polsi
    c = V(0.0, 1.055, 0.335 * (0.35 + 0.65 * fondo))
    if lume:
        z = c[2]
        s.cur([(0.285 * largo, 1.13, 0.05), (0.215, 1.02, z - 0.130), (0.094, 1.028, z - 0.034)], [0.090, 0.086, 0.058], 0.035, STOFFA, True, onda=lambda p: 0.007 * np.cos(p[:, 1] * 70 + p[:, 0] * 46 + seme))
        s.ell((0.150, 0.905, z - 0.072), (0.060, 0.145, 0.070), 0.045, STOFFA, True, gira=giro(2, -14), onda=lambda p: 0.008 * np.cos(p[:, 2] * 74 + p[:, 0] * 40 + 1.3 * seme))
        s.ell((0.092, 1.020, z - 0.032), (0.034, 0.038, 0.040), 0.008, VESTE, True)
        if lume != "mani":
            mani(s, c, 0.080); lanterna(s, c, 0.080, 0.165, lume)
    if corto <= 0:
        s.ell((0.080, 0.028, _tav(0.0, VEST_Y, VZ) + 0.045), (0.050, 0.038, 0.085), 0.008, PIETRA, True)                          # le scarpe
    # il collo del mantello e il cappuccio, che va dove va la testa
    s.ell((0, 1.430, -0.010), (0.235 * largo, 0.110, 0.180 * (0.4 + 0.6 * fondo)), 0.055, STOFFA, onda=lambda p: 0.008 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 11 + seme + p[:, 1] * 26))
    t = capo_di(gira, china, piega)
    s.metti(lambda g: il_cappuccio(g, seme), t, (0, 0.02, -0.03), 0.23, 0.030)
    return t, c


def capo_di(gira, china, piega, perno=(0, 1.475, 0.0)):
    R = giro(1, gira) @ giro(2, piega) @ giro(0, china); return R, V(*perno) + R @ V(0, 0.150, 0.030), 1.0


def il_cappuccio(s, seme=0):
    """Nelle misure della testa: la punta che ricade dietro, l'orlo grosso attorno al viso, le pieghe che partono dalla fronte."""
    on = lambda p: 0.0065 * np.cos(np.arctan2(p[:, 0], p[:, 1] - 0.02) * 9 + 14 * p[:, 2] + seme) * liscio(0.10, -0.02, p[:, 2])
    s.ell((0, 0.030, -0.022), (0.1240, 0.1500, 0.1420), 0, STOFFA, onda=on); s.cur([(0, 0.130, -0.050), (0, 0.140, -0.130), (0.012, 0.085, -0.190)], [0.070, 0.052, 0.022], 0.060, STOFFA)
    s.cat([(0.085, -0.060, 0.010), (0.110, -0.170, 0.012)], [0.052, 0.070], 0.040, STOFFA, True)
    s.ell((0, -0.008, 0.105), (0.0820, 0.1290, 0.1200), 0.010, togli=True); s.cat([(0, -0.10, 0.06), (0, -0.20, 0.10)], [0.070, 0.085], 0.02, togli=True)
    orlo = [(np.sin(a) * 0.0930, 0.000 + 0.1360 * np.cos(a), 0.070 - 0.052 * np.sin(a) ** 2 + 0.012 * np.cos(a)) for a in np.linspace(0, 2.35, 9)]
    s.cat(orlo, [0.0165] * 9, 0.008, STOFFA, True)


# ------------------------------------------------------------------ la cera
def colate(s, inizi, k=0.012):
    """Le gocce di mille anni: ogni colata è una fila di punti già posati sulla forma (`posa`), con la goccia in fondo più grossa."""
    for punti, r in inizi:
        n = len(punti); s.cat(punti, [r * (1.25 - 0.55 * np.sin(np.pi * min(i / (n - 1), 1.0) ** 0.8) + (0.45 if i == n - 1 else 0.0)) for i in range(n)], k, CERA, dentro=r * 0.5)


FIAMMELLE = {}                                            # gli stoppini accesi del pezzo che si sta scolpendo: (x, y, z) → grossezza. Le legge `Scena.fatta`


def candela(s, dove, alta, r, seme=0, k=0.012, accesa=True):
    """Un mozzicone: il bordo sciolto da una parte, le gocce lungo i fianchi, in cima l'orlo che si accende."""
    x0, y0, z0 = dove; pende = 0.25 * np.sin(seme * 2.3)
    def corpo(p):
        a = np.arctan2(p[:, 0] - x0, p[:, 2] - z0); ro = np.hypot(p[:, 0] - x0, p[:, 2] - z0); h = np.clip((p[:, 1] - y0) / alta, 0, 1)
        return np.maximum(np.maximum(ro - r * (1.0 + 0.22 * (1 - h) ** 2) - r * 0.13 * np.cos(a * 5 + seme) * h, y0 - 0.05 - p[:, 1]), p[:, 1] - y0 - alta - pende * r * np.cos(a - seme))
    s.piu(corpo, (x0, y0 + alta / 2, z0), np.hypot(alta / 2 + 0.06, r * 1.5), k, CERA)
    for j in range(3):
        a = seme * 1.7 + 2.1 * j; g = alta * (0.35 + 0.22 * ((j * 7 + seme) % 3)); c = V(x0 + np.sin(a) * r * 1.02, y0 + alta * 0.98, z0 + np.cos(a) * r * 1.02); s.cap(tuple(c), tuple(c - V(0, g, 0)), r * 0.22, r * 0.34, r * 0.25, CERA)
    if accesa:
        s.ell((x0, y0 + alta, z0), (r * 0.80, r * 0.55, r * 0.80), 0.0, LUCE); FIAMMELLE[(round(float(x0), 3), round(float(y0 + alta), 3), round(float(z0), 3))] = float(r)


# ------------------------------------------------------------------ chi dorme seduto: il mantello come una montagna
SED_Y = [0.0, 0.10, 0.30, 0.55, 0.76, 0.88, 0.97]
SED_X = [0.760, 0.690, 0.585, 0.430, 0.330, 0.235, 0.120]
SED_Z = [0.520, 0.480, 0.420, 0.300, 0.215, 0.165, 0.100]


def seduta(s, seme=0, china=30.0, piega=0.0, gira=0.0, lume="esa", fondo=1.0, largo=1.0, fitte=9):
    """Alta 1,3 m da terra alla punta del cappuccio, le gambe incrociate sotto il mantello, il lume in grembo. Come `in_piedi`: rende la base della testa e il piede del lume."""
    X, Z = np.array(SED_X) * largo, np.array(SED_Z) * fondo; apre = lambda y: _tav(y, [0.0, 0.16, 0.40, 0.62, 0.80, 0.90], [0.30, 0.275, 0.215, 0.175, 0.105, 0.03])
    def mantello(p):
        x, y, z = p.T; a = np.arctan2(x, z / fondo); rx = _tav(y, SED_Y, X); rz = _tav(y, SED_Y, Z)
        amp = _tav(y, [0, 0.12, 0.55, 0.80, 0.92], [0.052, 0.046, 0.030, 0.014, 0.004])
        d = (np.sqrt((x / rx) ** 2 + (z / rz) ** 2) - 1.0) * np.minimum(rx, rz) * 0.80 - amp * solchi(a, fitte, seme, 0.45, y * 1.5)
        d = np.maximum(d, np.minimum(apre(y) - np.abs(x), z - 0.06)); return np.maximum(np.maximum(d, -y), y - 0.96)
    s.piu(mantello, (0, 0.46, 0), 0.95, 0.0, STOFFA)
    onda = lambda p: 0.009 * np.cos(p[:, 0] * 34 + p[:, 1] * 16 + seme)
    zk = 0.34 * fondo
    s.ell((0, 0.40, -0.02), (0.235, 0.52, 0.215 * fondo + 0.02), 0, VESTE, onda=lambda p: 0.006 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 17 + seme))
    s.cur([(0.10, 0.19, 0.02), (0.40, 0.165, zk * 0.72), (0.20, 0.115, zk + 0.07), (-0.06, 0.095, zk + 0.08)], [0.160, 0.140, 0.105, 0.080], 0.07, STOFFA, True)      # le ginocchia, sotto il mantello
    s.piu(lambda p: np.maximum(np.maximum((np.sqrt((p[:, 0] / 0.44) ** 2 + ((p[:, 2] - 0.02) / (zk + 0.15)) ** 2) - 1) * 0.30, p[:, 1] - 0.105), -p[:, 1]), (0, 0.05, 0.1), 0.55, 0.05, STOFFA)
    # l'orlo del mantello scende dal collo e si apre sulle ginocchia
    yy = np.array([0.90, 0.80, 0.68, 0.54, 0.40, 0.26, 0.13, 0.03]); ww = apre(yy); zz = _tav(yy, SED_Y, Z) * np.sqrt(np.clip(1 - (ww / _tav(yy, SED_Y, X)) ** 2, 0.02, 1)) + 0.012
    s.cat([(a, b, c) for a, b, c in zip(ww, yy, zz)], [0.0185] * len(yy), 0.004, METALLO, True)
    s.cur([(0.105, 0.90, 0.075 * fondo), (0.050, 0.80, 0.160 * fondo + 0.01), (-0.045, 0.64, 0.200 * fondo + 0.01)], [0.024, 0.027, 0.024], 0.004, STOFFA, sch=(1, 1, 1.4)); s.cur([(-0.105, 0.90, 0.075 * fondo), (-0.048, 0.80, 0.168 * fondo + 0.01), (0.034, 0.67, 0.206 * fondo + 0.01)], [0.024, 0.027, 0.024], 0.004, STOFFA, sch=(1, 1, 1.4))
    c = V(0.0, 0.330, zk + 0.075)
    if lume:
        s.cur([(0.275 * largo, 0.69, 0.02), (0.300, 0.44, c[2] - 0.17), (0.110, 0.312, c[2] - 0.045)], [0.092, 0.098, 0.058], 0.04, STOFFA, True, onda=lambda p: 0.007 * np.cos(p[:, 1] * 62 + p[:, 0] * 50 + seme))
        s.ell((0.165, 0.235, c[2] - 0.055), (0.085, 0.085, 0.080), 0.05, STOFFA, True); s.ell((0.096, 0.300, c[2] - 0.034), (0.036, 0.040, 0.042), 0.008, VESTE, True)
        if lume != "mani":
            mani(s, c, 0.080); lanterna(s, c, 0.080, 0.165, lume)
    s.ell((0, 0.915, -0.010), (0.235 * largo, 0.105, 0.180 * (0.4 + 0.6 * fondo)), 0.055, STOFFA, onda=lambda p: 0.008 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 11 + seme + p[:, 1] * 26))
    t = capo_di(gira, china, piega, (0, 0.960, 0.0)); s.metti(lambda g: il_cappuccio(g, seme), t, (0, 0.02, -0.03), 0.23, 0.030)
    return t, c


# ------------------------------------------------------------------ chi dorme sdraiato, sotto la coperta
CORPO_X = [-0.52, -0.44, -0.30, -0.10, 0.055, 0.18, 0.42, 0.58, 0.74, 0.86]          # chi è sdraiato: lungo il corpo, quanto è alto…
CORPO_H = [0.170, 0.225, 0.262, 0.240, 0.205, 0.232, 0.190, 0.160, 0.125, 0.150]
CORPO_W = [0.095, 0.175, 0.190, 0.172, 0.150, 0.172, 0.140, 0.120, 0.105, 0.105]    # …e quanto è largo


def sdraiata(s, seme=0, china=0.0, piega=0.0, gira=0.0, lume="esa", cade=0.0, telo=(-0.55, 0.62), ginocchia=0.06, orlo=METALLO):
    """La testa verso -x sul cuscino, i piedi verso +x, lungo un metro e settanta e centrato: il letto a y = 0, il davanti a +z. Vestito come chi sta in piedi: il mantello aperto sul petto con
    l'orlo d'oro, la veste sotto, la cintura stretta in vita, le mani in grembo attorno al lume. Dalla vita in giù il mantello copre le gambe e scende dal letto (`cade`: di quanto; `telo`: da
    dove a dove): le pieghe del fianco sono le stesse che arrivano all'orlo. `china` gira il viso verso chi guarda. Rende la base della testa e il piede del lume."""
    alto = lambda x: _tav(x, CORPO_X, CORPO_H) + ginocchia * np.exp(-((x - 0.44) / 0.15) ** 2); onde = lambda x: solchi(x * 1.6 + 1.3, 26 if cade > 0 else 15, seme, 0.7)          # (senza la falda che pende le pieghe del fianco, strette, parevano dita)
    def corpo(p, fuori=0.0, svasa=0.0):
        x, y, z = p.T; h = alto(x) + fuori; w = _tav(x, CORPO_X, CORPO_W) + fuori + svasa * np.exp(-np.maximum(y, 0) / 0.055); r = np.sqrt((z / w) ** 2 + (np.maximum(y, 0) / h) ** 2)
        return np.maximum((r - 1) * np.minimum(h, w) * 0.85, np.maximum(-0.02 - y, np.maximum(-0.50 - x, x - 0.875)))
    apre = lambda x: _tav(x, [-0.50, -0.42, -0.25, 0.02], [0.030, 0.066, 0.086, 0.074]); zm = 0.030        # la scollatura guarda un po' verso chi passa
    def manto(p):
        x, y, z = p.T; f = (0.008 + 0.020 * liscio(0.20, 0.05, y)) * (1.0 if cade > 0 else 0.55) * onde(x + 0.25 * z) + 0.009 * np.cos(np.arctan2(z, y + 0.05) * 13 + seme) * np.exp(-((x - 0.055) / 0.11) ** 2)
        d = corpo(p, 0.012, 0.055) - f; return np.maximum(d, np.where(x < 0.06, np.minimum(apre(x) - np.abs(z - zm), y - 0.10), -1.0) * 0.9)
    s.sca((0.02, 0.000, 0.0), (0.92, 0.050, 0.225), 0.045, 0.02, PIETRA); s.ell((-0.66, 0.055, 0.0), (0.24, 0.085, 0.19), 0, VESTE, onda=lambda p: 0.004 * np.cos(p[:, 0] * 40)); s.ell((-0.89, 0.060, 0.0), (0.028, 0.045, 0.045), 0.01, METALLO)
    s.piu(lambda p: np.maximum(corpo(p, 0.0) - 0.006 * np.cos(p[:, 2] * 85 + 2 * np.sin(p[:, 0] * 9)), p[:, 0] - 0.10), (-0.2, 0.12, 0), 0.42, 0.0, VESTE)
    s.piu(manto, (0.18, 0.12, 0), 0.80, 0.012, STOFFA); s.ell((0.835, 0.095, 0.052), (0.050, 0.098, 0.046), 0.035, STOFFA); s.ell((0.835, 0.095, -0.052), (0.050, 0.098, 0.046), 0.035, STOFFA)      # le punte dei piedi
    # la cintura col nodo, l'orlo d'oro del mantello ai lati del petto e giù per le gambe
    s.piu(lambda p: np.maximum(corpo(p, 0.021), np.abs(p[:, 0] - 0.055) - 0.034), (0.055, 0.11, 0), 0.26, 0.004, METALLO)
    sopra = lambda x, z, su=0.012: (x, float((alto(x) + su) * np.sqrt(max(1 - (z / (_tav(x, CORPO_X, CORPO_W) + su)) ** 2, 0.05))) + 0.004, z)
    for lato in (1, -1):
        s.cat([sopra(x, zm + lato * float(apre(x))) for x in (-0.49, -0.42, -0.33, -0.22, -0.10, 0.02)], [0.0145] * 6, 0.004, orlo)
    s.cat([sopra(x, z, 0.020) for x, z in ((0.10, 0.030), (0.24, 0.045), (0.38, 0.062), (0.52, 0.070), (0.66, 0.078), (0.79, 0.086))], [0.0165] * 6, 0.004, orlo)
    if cade > 0:
        def falda(p, grosso=0.024, orla=False):
            x, y, z = p.T; f = 0.036 * onde(x); sotto = -cade * (0.90 + 0.14 * rumore(np.stack([x * 3.2, x * 0, x * 0 + seme], 1), 1.0, 3)); fz = 0.235 + 0.035 * liscio(0.05, -cade, y) + f * liscio(0.10, -0.25, y); lati = np.maximum(telo[0] - x - 0.06 * y, x - telo[1] + 0.05 * y)
            if orla:
                return np.maximum(np.hypot(z - fz - 0.006, y - sotto - 0.016) - 0.030, lati) * 0.85
            return np.maximum(np.maximum(np.maximum(np.abs(z - fz) - grosso, lati), sotto - y), y - 0.075) * 0.85
        m, l = (telo[0] + telo[1]) / 2, (telo[1] - telo[0]) / 2; s.piu(falda, (m, -cade * 0.5, 0.25), np.hypot(l + 0.06, cade * 0.62) + 0.08, 0.05, STOFFA)
        s.piu(lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - 0.030) - 0.034 - 0.012 * onde(p[:, 0]), np.abs(p[:, 2] - 0.13) - 0.125), np.maximum(telo[0] - p[:, 0], p[:, 0] - telo[1])) * 0.8, (m, 0.03, 0.13), l + 0.16, 0.045, STOFFA)
        s.piu(lambda p: falda(p, orla=True), (m, -cade * 0.95, 0.28), l + 0.15, 0.004, orlo)
    # le braccia: maniche larghe che escono dal mantello, i polsini d'oro, le mani in grembo attorno al piede del lume
    c = V(0.0, 0.292, 0.030)
    if lume:
        w = lambda p: 0.008 * np.cos(p[:, 0] * 52 + p[:, 1] * 30 + seme)
        s.cur([(-0.415, 0.200, 0.130), (-0.235, 0.135, 0.252), (-0.095, 0.246, 0.090)], [0.078, 0.086, 0.060], 0.030, STOFFA, onda=w); s.ell((-0.150, 0.155, 0.185), (0.105, 0.090, 0.058), 0.045, STOFFA, onda=w); s.ell((-0.088, 0.246, 0.083), (0.017, 0.064, 0.058), 0.004, orlo, gira=giro(1, 48))
        s.cur([(-0.415, 0.200, -0.110), (-0.180, 0.150, -0.235), (0.062, 0.246, -0.058)], [0.076, 0.080, 0.056], 0.030, STOFFA, onda=w); s.ell((0.066, 0.248, -0.050), (0.056, 0.060, 0.017), 0.004, orlo, gira=giro(1, 24))
        if lume != "mani":
            mani(s, c, 0.080); lanterna(s, c, 0.080, 0.165, lume)
    # la cera, qua e là: una chiazza sul ginocchio e una sulla spalla, sottili, senza forma
    for x, z, r in ((0.43, 0.100, 0.058), (-0.42, 0.105, 0.042)):
        s.ell(sopra(x, z, 0.016), (r, 0.015, r * 0.75), 0.030, CERA, gira=giro(0, 30), onda=lambda p: 0.007 * np.sin(p[:, 0] * 71 + p[:, 2] * 53))
    # la testa: l'alto verso -x, il viso in su e verso chi guarda
    zt = V(0.10, np.sin(np.radians(30 - china)), np.cos(np.radians(30 - china))); zt /= np.linalg.norm(zt); yt = V(-0.96, 0.22, 0.06 + 0.01 * gira); yt = yt - zt * (yt @ zt); yt /= np.linalg.norm(yt); R = np.stack([np.cross(yt, zt), yt, zt], 1)
    if piega:
        R = R @ giro(2, piega)
    t = (R, V(-0.665, 0.215, 0.045), 1.0); s.metti(lambda g: il_cappuccio(g, seme), t, (0, 0.02, -0.03), 0.23, 0.030)
    return t, c


# ------------------------------------------------------------------ i guerrieri di bronzo: dormono in piedi, le mani sul pomo della spada
def _elmo(s):
    """Una campana in testa, nelle misure della testa: il labbro svasato sopra la fronte, le fasce, le borchie, l'anello in cima; guance e nuca coperte, il viso libero."""
    ov = lambda p: np.hypot(p[:, 0], (p[:, 2] + 0.010) * 0.90)
    def campana(p):
        y = p[:, 1]; giu = np.interp(y, [0.050, 0.064, 0.092, 0.140, 0.190, 0.226, 0.246], [0.164, 0.146, 0.128, 0.119, 0.104, 0.072, 0.020]); return np.maximum((ov(p) - giu) * 0.70, np.maximum(0.050 - y, y - 0.246))
    s.piu(campana, (0, 0.145, 0), 0.20, 0, METALLO)
    for y, r, g in ((0.060, 0.154, 0.0105), (0.112, 0.1245, 0.0080), (0.132, 0.1215, 0.0060), (0.196, 0.103, 0.0075)):
        s.piu(lambda p, y=y, r=r, g=g: np.hypot(ov(p) - r, p[:, 1] - y) - g, (0, y, 0), r * 1.25, 0.002, METALLO)
    for i in range(12):
        a = i * np.pi / 6 + 0.26; s.ell((0.116 * np.sin(a), 0.163, 0.127 * np.cos(a) - 0.010), (0.0100, 0.0100, 0.0100), 0.001, METALLO)
    s.ane((0, 0.272, -0.010), 2, 0.026, 0.0095, 0.004, METALLO)
    def guance(p):
        y = p[:, 1]; k = (0.055 - y) / 0.055; k = k - np.floor(k); d = np.abs(ov(p) - 0.110 - 0.16 * np.clip(-0.05 - y, 0, 0.2) - 0.013 * k ** 0.8) - 0.012
        return np.maximum(np.maximum(d, np.abs(y + 0.045) - 0.115), 0.066 + 0.18 * np.clip(y + 0.10, 0, 1) - np.where(p[:, 2] > 0, np.abs(p[:, 0]), 9.0))
    s.piu(guance, (0, -0.04, -0.01), 0.21, 0.004, METALLO)


def elmo_fatto(lati=22):
    """L'elmo a campana al tornio, nelle misure della testa: la tesa svasata, le fasce in rilievo, le borchie, l'anello; guance e nuca a tre file di lamelle."""
    f = 1 / 0.90; giu = (0, 0, -0.010); fini = lati >= 18; prof = [(0.078, 0.118), (0.052, 0.156), (0.052, 0.156), (0.049, 0.166), (0.055, 0.169), (0.060, 0.163), (0.070, 0.144), (0.092, 0.129), (0.106, 0.1255), (0.108, 0.1320), (0.118, 0.1310), (0.120, 0.1235), (0.140, 0.1195)] + ([(0.143, 0.1240), (0.149, 0.1235), (0.152, 0.1175)] if fini else []) + [(0.188, 0.1050), (0.191, 0.1100), (0.200, 0.1070), (0.203, 0.0990), (0.226, 0.0720), (0.242, 0.0330), (0.246, 0.0)]
    pelli = [tornito(giu, prof, METALLO, lati, fondo=f)]
    for i in range(12 if fini else 8):
        a = i * 2 * np.pi / (12 if fini else 8) + 0.26; pelli.append(borchia((0.110 * np.sin(a), 0.170, 0.110 * f * np.cos(a) - 0.010), (np.sin(a), 0.30, np.cos(a)), 0.0115, METALLO, 0.8, 6 if fini else 5))
    pelli.append(tubo([(0.024 * np.sin(k), 0.270 + 0.024 * np.cos(k), -0.010) for k in np.linspace(0, 2 * np.pi, 11)], [0.0085] * 11, METALLO, 5, 1))
    def punto(u, v):
        g = np.radians(48 + 264 * u); y = 0.058 - 0.215 * v; r = 0.111 + 0.16 * max(-0.05 - y, 0.0); return V(r * np.sin(g), y, r * f * np.cos(g) - 0.010), V(np.sin(g), 0.05, np.cos(g))
    return unite(*pelli, piastre(punto, 3, 11 if fini else 9, alza=0.014, colmo=0.004))


def corazza(fondo=1.0, petto=None, file=6, colonne=17):
    """Quello che il guerriero ha addosso, fatto a mano: la gonna e gli spallacci a lamelle vere, la spirale quadrata sul petto (`petto(punti)` li posa sulla corazza). Nelle misure della figura."""
    f = 0.5 + 0.5 * fondo
    def gonna(u, v):
        a = (u - 0.5) * 4.1; y = 1.030 - 0.545 * v; r = _tav(y, [0.46, 0.75, 1.04], [0.335, 0.285, 0.195]) + 0.004; n = V(np.sin(a), 0.22, np.cos(a) / 0.9); return V(r * np.sin(a), y, r * 0.82 * f * np.cos(a)), n / np.linalg.norm(n)
    def spalla(u, v):
        a = (u - 0.5) * 2.9; e = 1.15 - 1.55 * v; d = V(np.cos(e) * np.cos(a), np.sin(e), -np.cos(e) * np.sin(a)); r = V(0.150, 0.135, 0.165 * f); n = d / r; return V(0.232, 1.372, 0.0) + d * r, n / np.linalg.norm(n)
    s = piastre(spalla, 4, 6 if colonne > 14 else 5, alza=0.013, colmo=0.004); pelli = [piastre(gonna, file, colonne), s, sposta(s, (SPECCHIO, V(0, 0, 0), 1.0))]
    z0 = 0.325 * f                                                                       # i bracciali: tre fasce in rilievo, svasati al gomito e al polso
    for sx, giu in ((1, 0.026), (-1, -0.030)):
        w = np.array(curva([(sx * 0.376, 1.152, 0.075 * f), (sx * 0.250, 1.126 + giu * 0.4, z0 - 0.098), (sx * 0.118, 1.129 + giu, z0 - 0.034)], [1, 1, 1], 8)[0]); t = np.linspace(0, 1, len(w)); u = (0.0, 0.05, 0.09, 0.30, 0.33, 0.39, 0.42, 0.64, 0.67, 0.73, 0.76, 0.93, 0.97, 1.0)
        pelli.append(spigola(tubo(np.stack([np.interp(u, t, w[:, i]) for i in range(3)], 1), [0.072, 0.083, 0.070, 0.066, 0.074, 0.074, 0.064, 0.057, 0.065, 0.065, 0.055, 0.048, 0.058, 0.050], METALLO, 9, 1), 50))
    if petto:
        giri = [(-0.070, 1.385), (0.070, 1.385), (0.070, 1.255), (-0.045, 1.255), (-0.045, 1.350), (0.032, 1.350), (0.032, 1.292), (-0.008, 1.292)]; q = petto([(x, y, 0.40) for x, y in giri]); q[:, 2] = q[:, 2] * 0.5 + q[:, 2].max() * 0.5; pelli.append(tubo([tuple(w + V(0, 0, 0.005)) for w in q], [0.0095] * len(giri), METALLO, 5, 1, 1.0))
    return unite(*pelli)


def mani_elsa(s, m=CARNE):
    """L'ombra di due mani una sull'altra sul pomo della spada; l'origine sta fra le due. Quelle che si vedono le fa `mani_elsa_fatte`."""
    for sx, giu, av in ((1, 0.026, 0.011), (-1, -0.030, 0.0)):
        s.ell((sx * 0.060, 0.008 + giu, 0.002 + av), (0.040, 0.047, 0.027), 0.0, m, gira=giro(2, -sx * 14)); s.cat([(sx * 0.088, 0.008 + giu, -0.008), (sx * 0.135, 0.020 + giu, -0.045)], [0.032, 0.037], 0.012, m); s.ell((0, 0.008 + giu, 0.036 + av), (0.050, 0.045, 0.012), 0.01, m)


def mani_elsa_fatte(m=CARNE, lati=5, giri=2):
    q = []
    for sx, giu, av in ((1, 0.026, 0.011), (-1, -0.030, 0.0)):
        q += [uovo((sx * 0.060, 0.008 + giu, 0.002 + av), (0.040, 0.047, 0.027), m, giro(2, -sx * 14), lati + 3, 4), tubo([(sx * 0.072, 0.008 + giu, -0.002), (sx * 0.135, 0.020 + giu, -0.045)], [0.032, 0.037], m, lati + 2, 1)]
        for j in range(4):
            y = 0.042 - 0.0228 * j + giu; q.append(dito([(sx * 0.062, y, 0.012 + av), (sx * 0.030, y + 0.004, 0.036 + av), (-sx * 0.008, y + 0.003, 0.045 + av), (-sx * 0.040, y - 0.004, 0.032 + av)], [0.0112, 0.0126, 0.0114, 0.0092], m, lati, giri))
        q.append(dito([(sx * 0.054, 0.044 + giu, 0.002), (sx * 0.026, 0.070 + giu, 0.014), (-sx * 0.006, 0.076 + giu, 0.016)], [0.0140, 0.0126, 0.0096], m, lati, giri))
    return unite(*q)


def guerriero(s, seme=0, china=24.0, piega=0.0, gira=0.0, lume="", fondo=1.0, manto=True, spada=True):
    """Alto un metro e novanta con l'elmo a campana; i piedi a y = 0, la spada piantata davanti. Lamelle, elmo e mani si fanno a parte (`corazza`, `elmo_fatto`, `mani_elsa_fatte`): qui c'è quello
    che ci sta sotto. Rende la base della testa e dove sta appeso il lume."""
    f = 0.5 + 0.5 * fondo
    s.ell((0.135, 0.045, 0.075 * f), (0.062, 0.050, 0.125), 0.0, METALLO, True); s.cat([(0.135, 0.08, 0.0), (0.140, 0.26, -0.012), (0.120, 0.50, 0.01)], [0.056, 0.076, 0.070], 0.02, METALLO, True); s.ell((0.128, 0.475, 0.055), (0.056, 0.066, 0.040), 0.01, METALLO, True)
    # la veste che spunta sotto le lamelle
    def gonna(p):
        x, y, z = p.T; a = np.arctan2(x, z / f); r = np.interp(y, [0.36, 0.60, 1.0], [0.310, 0.265, 0.190]); d = (np.sqrt((x / r) ** 2 + (z / (r * 0.80 * f)) ** 2) - 1) * r * 0.74; return np.maximum(d - 0.016 * solchi(a, 15, seme, 0.3, y * 0.5), np.maximum(0.36 - y, y - 1.0))
    s.piu(gonna, (0, 0.68, 0), 0.50, 0.0, VESTE)
    def lamelle(p):
        x, y, z = p.T; a = np.arctan2(x, z / f); r = np.interp(y, [0.46, 0.75, 1.04], [0.335, 0.285, 0.195]); d = (np.sqrt((x / r) ** 2 + (z / (r * 0.82 * f)) ** 2) - 1) * r * 0.76
        return np.maximum(np.maximum(d + 0.006, 0.50 - y), y - 1.05) * 0.9
    s.piu(lamelle, (0, 0.76, 0), 0.50, 0.0, METALLO)
    s.ell((0, 1.24, 0.0), (0.222, 0.285, 0.155 * f + 0.01), 0.03, METALLO); s.ell((0.088, 1.330, 0.085 * f), (0.112, 0.110, 0.080), 0.02, METALLO, True)
    # la fusciacca col nodo
    s.piu(lambda p: np.maximum(np.abs((np.sqrt((p[:, 0] / 0.208) ** 2 + (p[:, 2] / (0.168 * f + 0.004)) ** 2) - 1) * 0.18) - 0.020, np.abs(p[:, 1] - 1.035) - 0.040), (0, 1.035, 0), 0.25, 0.006, STOFFA)
    s.cat([(0.10, 1.03, 0.155 * f + 0.02), (0.135, 0.86, 0.215 * f + 0.02), (0.120, 0.62, 0.265 * f + 0.02)], [0.030, 0.026, 0.036], 0.008, STOFFA, sch=(0.8, 1, 1.6)); s.ell((0.10, 1.035, 0.160 * f + 0.02), (0.044, 0.038, 0.028), 0.008, STOFFA)
    # gli spallacci a quattro falde, le braccia, i bracciali svasati al gomito
    s.ell((0.232, 1.372, 0.0), (0.140, 0.125, 0.155 * f), 0.006, METALLO, True)
    c0 = V(0.0, 1.115, 0.325 * f)
    s.cat([(0.295, 1.36, 0.0), (0.365, 1.16, 0.090 * f)], [0.080, 0.070], 0.01, VESTE, True); s.cat([(0.372, 1.150, 0.080 * f), (0.245, 1.126, c0[2] - 0.095), (0.140, 1.125, c0[2] - 0.045)], [0.066, 0.052, 0.036], 0.01, METALLO, True)
    if spada:
        z = c0[2]; s.cap((0, 1.16, z), (0, 0.90, z), 0.019, 0.019, 0.003, METALLO); s.ane((0, 1.196, z), 2, 0.030, 0.0085, 0.004, METALLO); s.ell((0, 0.890, z), (0.074, 0.016, 0.056), 0.004, METALLO); s.ell((0, 0.868, z), (0.040, 0.022, 0.032), 0.006, METALLO)
        s.piu(lambda p: np.maximum((np.abs(p[:, 0]) / 0.058 + np.abs(p[:, 2] - z) / 0.018 - 1) * 0.0172, np.maximum(p[:, 1] - 0.88, -0.03 - p[:, 1])), (0, 0.42, z), 0.48, 0.0, METALLO)
    if manto:
        def cappa(p):
            x, y, z = p.T; a = np.arctan2(x, -z / f); rx = np.interp(y, [0, 0.5, 1.1, 1.45], [0.47, 0.40, 0.33, 0.24]); rz = np.interp(y, [0, 0.5, 1.1, 1.45], [0.34, 0.28, 0.21, 0.15]) * f
            d = np.abs((np.sqrt((x / rx) ** 2 + (z / rz) ** 2) - 1) * np.minimum(rx, rz) * 0.9 - _tav(y, [0, 0.9, 1.4], [0.045, 0.024, 0.006]) * solchi(a, 9, seme, 0.4, y)) - 0.018; return np.maximum(np.maximum(d, z - 0.045 * f), np.maximum(0.02 - y, y - 1.47))
        s.piu(cappa, (0, 0.74, -0.1), 0.95, 0.01, STOFFA); s.cur([(0.215, 1.495, -0.020), (0.150, 1.455, 0.110 * f), (0, 1.395, 0.170 * f)], [0.034, 0.040, 0.042], 0.02, STOFFA, True, onda=lambda p: 0.007 * np.sin(p[:, 0] * 40 + p[:, 1] * 60))
    s.cat([(0, 1.44, 0), (0, 1.56, 0.012)], [0.075, 0.062], 0.02, VESTE)
    t = capo_di(gira, china, piega, (0, 1.545, 0.0))
    return t, V(0.17, 0.60, c0[2] + 0.02)
