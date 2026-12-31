"""Gli attrezzi del Dormiente del Lago e delle altre figure vive (giganti.py): un volto sereno, foglie, felci, conchiglie, chiome di pino, tavole di legno."""
import numpy as np
from giganti_forme import V, fondi, togli, capsula, catena, curva, ellissoide, scatola, anello, giro, rumore, liscio, specchia, Massa


def terna(verso, su):
    """Tre assi, a colonne: di traverso, il più vicino a `su`, lungo `verso`."""
    z = V(*verso) / np.linalg.norm(V(*verso)); y = V(*su) - z * (V(*su) @ z); y /= np.linalg.norm(y); return np.stack([np.cross(y, z), y, z], 1)


# ------------------------------------------------------------------ il volto sereno (origine nel mezzo del cranio, metri di una persona: 24 cm dal mento alla cima)
OCCHIO = V(0.0325, 0.0000, 0.0745)                                # il centro della palpebra sinistra


def volto_sereno(p, aperti=False):
    """Un volto bello e quieto, né uomo né donna, a occhi chiusi: ovale pieno, sopracciglia ad arco, palpebre a mandorla, naso dritto, un'ombra di sorriso. Con `aperti` le palpebre non ci sono
    e resta l'incavo in cui sta l'occhio. Rende (distanza, incavo degli occhi)."""
    q = specchia(p); s = Massa(p); x, y, z = q.T
    s.piu(ellissoide(p, (0, 0.024, -0.014), (0.080, 0.104, 0.099))); s.piu(ellissoide(p, (0, -0.030, 0.024), (0.0660, 0.080, 0.068)), 0.030)                                     # il cranio, l'ovale
    s.piu(ellissoide(p, (0, 0.034, 0.040), (0.060, 0.050, 0.0540)), 0.022); s.piu(ellissoide(p, (0, -0.050, 0.052), (0.040, 0.050, 0.0470)), 0.026)                            # la fronte, il mezzo del volto
    s.piu(ellissoide(p, (0, -0.1010, 0.0660), (0.0190, 0.0145, 0.0165)), 0.022); s.piu(ellissoide(q, (0.040, -0.028, 0.060), (0.024, 0.026, 0.0265)), 0.022)                    # il mento, le guance
    s.meno(ellissoide(q, (0.0335, 0.0050, 0.1060), (0.0265, 0.0145, 0.0215)), 0.016); s.meno(ellissoide(q, (0.0110, 0.0040, 0.1060), (0.0080, 0.0200, 0.0120)), 0.010)          # l'orbita, e l'incavo ai lati del naso
    occhio = np.linalg.norm((q - OCCHIO) * V(0.92, 1.0, 1), axis=1) - 0.0182                                                                                             # il globo
    # le palpebre: la mandorla chiusa, con l'orlo delle ciglia che scende dolce, e la piega sopra
    s.piu(occhio, 0.0045)
    arco = curva([(0.0135, -0.0015, 0.0855), (0.0225, -0.0072, 0.0920), (0.0345, -0.0090, 0.0932), (0.0460, -0.0060, 0.0880), (0.0560, 0.0005, 0.0770)], [0.0016, 0.0025, 0.0030, 0.0027, 0.0013])
    s.piu(catena(q, *arco, 0.001), 0.0030); s.meno(catena(q - V(0, -0.0034, 0.0012), *curva([(0.0140, -0.0010, 0.0865), (0.0345, -0.0084, 0.0942), (0.0550, 0.0005, 0.0780)], [0.0008, 0.0015, 0.0008]), 0.001), 0.0022)
    s.meno(catena(q, *curva([(0.0130, 0.0060, 0.0880), (0.0230, 0.0128, 0.0945), (0.0350, 0.0146, 0.0940), (0.0470, 0.0118, 0.0870), (0.0575, 0.0050, 0.0755)], [0.0006, 0.0012, 0.0014, 0.0012, 0.0006]), 0.001), 0.0036)
    # le sopracciglia: un arco solo, che continua il naso
    s.piu(catena(q, *curva([(0.0085, 0.0165, 0.0935), (0.0190, 0.0262, 0.0950), (0.0340, 0.0312, 0.0905), (0.0490, 0.0280, 0.0785), (0.0620, 0.0195, 0.0625)], [0.0046, 0.0048, 0.0042, 0.0034, 0.0016]), 0.002), 0.0095)
    s.piu(catena(p, *curva([(0, 0.0260, 0.0880), (0, 0.0060, 0.0930), (0, -0.0130, 0.1020), (0, -0.0270, 0.1090)], [0.0082, 0.0074, 0.0082, 0.0092]), 0.002), 0.0110)                                                        # il naso
    s.piu(ellissoide(q, (0.0105, -0.0315, 0.0985), (0.0078, 0.0070, 0.0100)), 0.0060); s.meno(ellissoide(q, (0.0060, -0.0385, 0.1035), (0.0032, 0.0030, 0.0050)), 0.0018)
    s.meno(capsula(p, V(0, -0.0440, 0.1035), V(0, -0.0530, 0.1045), 0.0018, 0.0026), 0.0060)                                                                               # il solco sotto il naso
    # la bocca: il labbro di sopra ad arco, quello di sotto pieno, gli angoli appena in su
    s.piu(catena(q, *curva([(0.0, -0.0590, 0.0985), (0.0065, -0.0572, 0.0982), (0.0150, -0.0600, 0.0945), (0.0240, -0.0620, 0.0870)], [0.0056, 0.0058, 0.0046, 0.0016]), 0.001), 0.0040)
    s.piu(catena(q, *curva([(0.0, -0.0702, 0.0970), (0.0090, -0.0695, 0.0950), (0.0195, -0.0648, 0.0885)], [0.0066, 0.0058, 0.0018]), 0.001), 0.0042)
    s.meno(catena(q, *curva([(0.0, -0.0656, 0.1040), (0.0080, -0.0645, 0.1024), (0.0170, -0.0644, 0.0968), (0.0275, -0.0608, 0.0864)], [0.0010, 0.0013, 0.0014, 0.0010]), 0.001), 0.0024)
    s.meno(ellissoide(p, (0, -0.0840, 0.0990), (0.0150, 0.0048, 0.0080)), 0.0090)                                                                                           # sotto il labbro
    # le orecchie, coi lobi lunghi di chi ascolta da mille anni
    s.piu(ellissoide(q, (0.0810, 0.000, -0.010), (0.0085, 0.0300, 0.0190), giro(0, -10)), 0.004); s.meno(ellissoide(q, (0.0900, 0.004, -0.004), (0.0055, 0.0180, 0.0100), giro(0, -10)), 0.003)
    s.piu(catena(q, *curva([(0.0800, -0.022, -0.002), (0.0800, -0.044, 0.004), (0.0780, -0.060, 0.008)], [0.0070, 0.0068, 0.0082]), 0.002), 0.003)
    # l'occhio aperto: la mandorla scavata attorno al globo (il client ci mette davanti le palpebre)
    u, v = (x - 0.0342), y - 0.0006 - 0.0030 * (x - 0.0342) / 0.022; mandorla = np.maximum(np.hypot(u / 1.0, v + 0.0150) - 0.0262, np.hypot(u / 1.0, v - 0.0170) - 0.0262); buco = np.maximum(mandorla, 0.050 - z)
    if aperti:
        s.meno(np.maximum(mandorla, 0.066 - z), 0.0010)
    return s.d, buco, occhio


# ------------------------------------------------------------------ foglie, felci, conchiglie
def presso(p, c, r, f, margine=0.036):
    """`f` calcolata solo vicino a `c` (la forma sta tutta entro `r`)."""
    esce = np.linalg.norm(p - V(*c), axis=1) - r; m = esce < margine
    if m.any():
        esce[m] = f(p[m])
    return esce


def foglia(p, da, verso, su, lungo, largo, sp=0.010, arco=0.22, piega=0.30, punta=0.78):
    """Una foglia a mandorla piegata a barchetta lungo la nervatura, che ricade verso la punta."""
    R = terna(verso, su); da = V(*da); b, n, t = R.T
    def f(q):
        w = q - da; u, v = w @ t / lungo, w @ b; c = np.clip(u, 0, 1); mezza = largo * 0.5 * np.sin(np.pi * c ** punta) ** 0.80 + 0.003
        k = w @ n + arco * lungo * c * c - piega * np.abs(v); return np.maximum(np.maximum(np.abs(k) - sp * (0.55 + 0.45 * np.sin(np.pi * c) ** 0.5), (np.abs(v) - mezza) * 0.85), np.maximum(-u, u - 1.0) * lungo)
    return presso(p, da + t * lungo * 0.5 - n * arco * lungo * 0.3, lungo * 0.56 + 0.02, f)


def felce(p, da, verso, su, lungo, largo, arco=0.45, coppie=7, sp=0.0065):
    """Una fronda di felce: la nervatura che si inarca e ricade, e ai lati i denti che si accorciano verso la punta."""
    R = terna(verso, su); da = V(*da); b, n, t = R.T
    def f(q):
        w = q - da; u, v = w @ t / lungo, w @ b; c = np.clip(u, 0, 1); k = w @ n + arco * lungo * (c * c - 0.35 * c); av = np.abs(v)
        onda = (c * coppie - 0.55 * av / largo) % 1.0; dente = 0.5 + 0.5 * np.cos((onda - 0.5) * 2 * np.pi); mezza = largo * 0.5 * np.sin(np.pi * np.clip(0.10 + 0.90 * c, 0, 1) ** 0.62) ** 0.85 * (0.42 + 0.58 * dente ** 0.6)
        lama = np.maximum(np.maximum(np.abs(k + 0.25 * av * av / largo - 0.18 * av) - sp, (av - mezza) * 0.55), np.maximum(-u, u - 1.0) * lungo)
        return np.minimum(lama, np.maximum(np.hypot(v, k) - sp * 1.5 * (1.15 - 0.6 * c), np.maximum(-u, u - 0.95) * lungo))
    return presso(p, da + t * lungo * 0.48 - n * arco * lungo * 0.22, lungo * 0.60 + 0.03, f)


def ventaglio(p, c, fuori, su, r, coste=7, sp=0.42):
    """Una conchiglia a ventaglio, d'acqua dolce: la cerniera in basso con le due orecchie, le coste grosse che si aprono, l'orlo a smerli staccato da dove poggia."""
    R = terna(fuori, su); c = V(*c)
    def f(q):
        w = (q - c) @ R / r; x, y, z = w.T; ro, an = np.hypot(x, y + 0.80), np.arctan2(x, y + 0.80); a = np.clip(np.abs(an) / 1.12, 0, 1); costa = np.cos(an * np.pi * coste / 1.12 * 0.5); largo = (1.74 - 0.42 * a ** 2.2) * (1 + 0.035 * costa)
        u = np.clip(ro / largo, 0, 1); alto = sp * (1.75 * np.sin(np.pi * np.clip(u, 0, 1) ** 0.62) ** 0.75 + 0.30) + 0.105 * costa * u
        d = np.maximum(np.maximum((ro - largo) * 0.9, (np.abs(an) - 1.12) * ro), (z - alto) * 0.72); d = np.maximum(d, (alto - 0.60 - z) * 0.72 * (u > 0.75) - 9 * (u <= 0.75)); d = np.maximum(d, -z - 0.30)
        return fondi(d, np.maximum(np.maximum(np.abs(x) - 0.42, np.abs(y + 0.78) - 0.12), np.abs(z - 0.16) - 0.24) , 0.06) * r
    return presso(p, c, r * 1.45, f, 0.03)


def chiocciola(p, c, asse, su, r):
    """Una chiocciola piatta, di lago: due giri che si stringono attorno al centro, col solco che li divide."""
    R = terna(asse, su); c = V(*c); punti, raggi = [], []
    for i in range(26):
        t = i / 25; a = t * 2 * np.pi * 2.1; g = 0.84 * np.exp(-1.75 * t); punti.append(c + R @ V(np.cos(a) * g, np.sin(a) * g, 0.16 + 0.42 * t) * r); raggi.append(r * 0.35 * g / 0.84)
    return presso(p, c, r * 1.6, lambda q: np.minimum(catena(q, punti, raggi, r * 0.012), ellissoide(q, tuple(c + R[:, 2] * r * 0.22), (r * 0.62, r * 0.62, r * 0.30), R)), 0.03)


def chioma(p, c, su, largo, alto, seme):
    """Un palco di aghi di pino: un cuscino piatto sotto e a gobbe sopra, coi ciuffi che sporgono dall'orlo."""
    R = terna((1, 0, 0.001), su); c = V(*c)
    def f(q):
        w = (q - c) @ R; z, y, x = w[:, 2], w[:, 1], w[:, 0]; an = np.arctan2(x, z); ro = np.hypot(x, z); orlo = largo * (1 + 0.14 * np.sin(an * 3 + seme) + 0.10 * np.sin(an * 5 + seme * 2.3) + 0.05 * np.sin(an * 11 + seme * 1.7))
        gobbe = 0.24 * alto * np.cos(x / largo * 7.5 + seme) * np.cos(z / largo * 7.0 + seme * 1.6); tetto = alto * np.sqrt(np.clip(1 - (ro / orlo) ** 2, 0, 1)) + gobbe * np.clip(1 - ro / orlo, 0, 1) ** 0.4
        return np.maximum(np.maximum((ro - orlo) * 0.75, (y - tetto) * 0.62), -y - 0.22 * alto - 0.10 * alto * np.sin(an * 9 + seme)) - 0.004
    return presso(p, c, max(largo, alto) * 1.35, f, 0.05)


def tavola(q, lungo, largo, sp, seme=0, rotto=0.0):
    """Una tavola consumata: x per il lungo (da 0 a `lungo`), z di traverso, y lo spessore. `rotto`: quanto è scheggiata in fondo."""
    x, y, z = q.T; fine = lungo - rotto * (0.5 + 0.5 * np.sin(z / largo * 9 + seme) * np.cos(z / largo * 23 + seme * 2)); w = largo * 0.5 * (1 + 0.04 * np.sin(x * 21 + seme))
    return np.maximum(np.maximum(np.abs(z) - w, np.abs(y + 0.010 * np.sin(x * 6 + seme) * largo * 8) - sp * 0.5), np.maximum(-x, x - fine))
