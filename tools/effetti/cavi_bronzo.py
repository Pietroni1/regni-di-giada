"""I guerrieri di bronzo: bruciaprofumi che si sono alzati in piedi. Le parti di `bronzo_1` (il lanciere, col coperchio a montagna per elmo) e `bronzo_2` (la sentinella, un
calderone con le anse ritte e tre bastoncini d'incenso accesi), e le armi di tutti i guerrieri vuoti (terrecotte.py).

Il busto è una campana, la vita la grata del braciere, i fianchi una conca con le anse, la gonna una fila di campanelle, i piedi zampe di belva come quelli dei vasi antichi.
Materiali: 0 bronzo, 1 bronzo con la greca, 3 ferro e legno scuri, 4 oro, 8 brace.
"""
from cavi_forme import *
from cavi_argilla import _lungo_stinco

ZC = -0.024


def _muso(p, c, misura, gira=None):
    """Il muso di belva fuso sul vaso: sopracciglia a ricciolo, occhi tondi, naso largo, i denti di sopra e niente mandibola. `misura` 1 = largo sedici centimetri.
    `p`: di traverso, in alto, in fuori (anche avvolti attorno al vaso: vedi `_avvolto`). Rende (rilievo, occhi da svuotare, oro)."""
    w = p - V(*c)
    if gira is not None:
        w = w @ gira
    w = w / misura; q = specchia(w); sc = lambda d: d * misura
    r = np.minimum(np.linalg.norm(q - V(0.034, 0.010, 0.0), axis=1) - 0.0215, ellissoide(w, (0, -0.012, 0.004), (0.020, 0.028, 0.017)))
    r = fondi(r, np.linalg.norm(q - V(0.0150, -0.028, 0.008), axis=1) - 0.0115, 0.006)
    r = fondi(r, catena(q, *curva([(0.005, 0.024, 0.010), (0.030, 0.043, 0.010), (0.064, 0.036, 0.003), (0.090, 0.050, 0.002), (0.092, 0.074, 0.002), (0.072, 0.080, 0.002), (0.064, 0.066, 0.002)], [0.0100, 0.0125, 0.0110, 0.0095, 0.0080, 0.0065, 0.0045]), 0.003), 0.004)
    r = fondi(r, catena(q, *curva([(0.0, -0.046, 0.008), (0.034, -0.052, 0.004), (0.064, -0.036, 0.002), (0.082, -0.006, 0.002), (0.074, 0.010, 0.002)], [0.0110, 0.0105, 0.0090, 0.0065, 0.0040]), 0.003), 0.005)
    oro = np.minimum(catena(q, *curva([(0.043, -0.052, 0.006), (0.050, -0.074, 0.010), (0.046, -0.092, 0.010)], [0.0092, 0.0068, 0.0015]), 0.002), catena(q, [(0.013, -0.054, 0.008), (0.014, -0.071, 0.009)], [0.0078, 0.0025]))
    return sc(r), sc(np.linalg.norm(q - V(0.034, 0.010, 0.022), axis=1) - 0.0150), sc(oro)


def _avvolto(p, corpo, zc, raggio, alto):
    """Le coordinate che girano attorno al vaso: di traverso lungo la parete, in alto, e quanto si sporge."""
    return np.stack([np.arctan2(p[:, 0], p[:, 2] - zc) * raggio, p[:, 1] - alto, corpo], 1)


def _pinna(largo, sporge, y, passo=0.046):
    """Una costola dentellata, come quelle lasciate dalle giunture dello stampo: `largo` distanza dal suo piano, `sporge` distanza dalla parete."""
    return np.maximum(np.abs(largo) - 0.0085, sporge - 0.021 - 0.010 * np.sign(np.cos(y * 2 * np.pi / passo)))


def _campanella(p, c, t, n, alto, basso, s=1.0):
    """Una campanella schiacciata appesa in c (t: di traverso, n: in fuori), piena ma con la bocca incavata: (metallo, borchie d'oro)."""
    w = p - c; u, v, y = w @ t, w @ n, p[:, 1]; k = np.clip((alto - y) / (alto - basso), 0, 1)
    ax, az = (0.042 + 0.026 * k ** 0.8) * s, (0.025 + 0.013 * k ** 0.8) * s; d = (np.sqrt((u / ax) ** 2 + (v / az) ** 2) - 1) * np.minimum(ax, az) * 1.15
    bocca = basso + 0.026 * np.clip(1 - (u / 0.066) ** 2, 0, 1)
    m = np.maximum(d, np.maximum(bocca - y, y - alto)); m = np.minimum(m, np.maximum(np.abs(d - 0.002) - 0.0085, np.abs(y - bocca - 0.012) - 0.012))
    m = np.minimum(m, np.maximum(np.abs(d - 0.001) - 0.0070, np.abs(y - alto + 0.050) - 0.0080)); m = np.maximum(m, -np.maximum(d + 0.013, y - bocca - 0.040))
    ansa = np.hypot(np.hypot(u, y - alto - 0.004) - 0.020, v) - 0.0095
    borchie_ = np.linalg.norm(np.stack([u, y - alto + 0.112, (v - az) * 1.3], 1), axis=1) - 0.0200
    return np.minimum(m, ansa), borchie_


# ------------------------------------------------------------------ il corpo
def busto(p, st):
    """Un grande vaso dalle spalle larghe. Il lanciere ha le borchie di una campana, la sentinella un muso di belva che gli occupa il petto."""
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z - ZC); g = 1.05 if st.get('grosso') else 1.0
    yy = np.array([1.46, 1.50, 1.56, 1.65, 1.74, 1.82, 1.88, 1.935, 1.985]); Rx = np.array([0.226, 0.226, 0.238, 0.268, 0.292, 0.294, 0.264, 0.196, 0.120]) * g; Rz = np.array([0.188, 0.186, 0.193, 0.210, 0.224, 0.220, 0.196, 0.152, 0.108]) * g
    rx, rz = np.interp(y, yy, Rx), np.interp(y, yy, Rz); corpo = ovale(p, (0, ZC), rx, rz)
    bocca = 1.478 + 0.034 * np.clip(1 - (x / 0.20) ** 2, 0, 1)
    s.piu(np.maximum(corpo, np.maximum(bocca - y, y - 1.988)))
    s.piu(np.maximum(np.abs(corpo - 0.007) - 0.016, np.abs(y - bocca - 0.017) - 0.017), 0.005)                         # l'orlo di sotto, ad arco: lascia vedere la grata
    for h, sp in ((1.850, 0.0110),):
        s.piu(np.maximum(np.abs(corpo - 0.005) - 0.011, np.abs(y - h) - sp), 0.003)
    if st.get('grosso'):
        muso, occhi, oro = _muso(_avvolto(p, corpo, ZC, 0.262, 1.690), (0, 0.010, 0.004), 1.98); fuori = np.maximum(-z, 0) * 4
        s.piu(muso + fuori, 0.006); s.piu(oro + fuori, 0.001, 4); s.scava(occhi + fuori)
        s.piu(np.maximum(np.maximum(_pinna(x, corpo, y), -z), fra(p, 1.735, 1.850)), 0.003)
        s.m = np.where((y > 1.530) & (y < 1.838) & (np.abs(corpo) < 0.010), 1, s.m)
    else:
        lati = np.abs(np.abs(x) - 0.060); s.piu(np.maximum(np.maximum(np.abs(corpo - 0.004) - 0.010, lati - 0.0075), fra(p, 1.640, 1.850)), 0.003)
        s.piu(np.maximum(np.abs(corpo - 0.005) - 0.011, np.abs(y - 1.640) - 0.0085), 0.003)
        w = np.stack([np.abs(x), y, np.abs(z - ZC)], 1)
        for h in (1.700, 1.790):                               # le borchie della campana, grosse: due file da tre per ogni quarto
            for b in (0.45, 0.82, 1.19):
                r1, r2 = np.interp(h, yy, Rx), np.interp(h, yy, Rz); q = V(np.sin(b) * r1, h, np.cos(b) * r2); n = V(np.sin(b) / r1, 0, np.cos(b) / r2); n = n / np.linalg.norm(n)
                s.piu(capsula(w, q - n * 0.004, q + n * 0.022, 0.0330, 0.0220), 0.004); s.piu(np.linalg.norm(w - q - n * 0.030, axis=1) - 0.0185, 0.001, 4)
        s.m = np.where((np.abs(x) < 0.052) & (y > 1.650) & (y < 1.839) & (np.abs(corpo) < 0.012), 1, s.m)
        muso, occhi, oro = _muso(_avvolto(p, corpo, ZC, 0.215, 1.580), (0, 0, 0.004), 1.06); fuori = np.maximum(-z, 0) * 4; s.piu(muso + fuori, 0.004); s.piu(oro + fuori, 0.001, 4); s.scava(occhi + fuori)
    s.piu(np.maximum(np.maximum(_pinna(x, corpo, y), z), fra(p, 1.530, 1.900)), 0.003)
    # il collo del vaso
    s.piu(np.maximum(np.abs(np.hypot(x, (z + 0.036) * 1.04) - 0.118 - 0.30 * np.clip(y - 1.965, 0, 1)) - 0.012, np.maximum(1.935 - y, y - 2.012)), 0.010)
    s.piu(anello(p * V(1, 1, 1.04) - V(0, 0, -0.0374), (0, 2.012, 0), 1, 0.134, 0.0105), 0.003)
    s.scava(np.maximum(corpo + 0.020, y - 1.80))
    s.scava(np.maximum(np.linalg.norm(specchia(p) - V(0.300, 1.886, -0.086), axis=1) - 0.092, 0.215 - np.abs(x)))
    s.scava(np.maximum(np.hypot(x, z + 0.040) - 0.100, 1.90 - y))
    return s.fine(0.0022, 211 + st['seme'], 14.0)


def vita(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.018; a = np.arctan2(x, z - zc); k = 11
    corpo = ovale(p, (0, zc), 0.176, 0.147); fuori, vuoto = tappi(corpo, y, 1.335, 1.630, 0.16, 0.16, 0.017)
    s.piu(fuori, 0, 3)
    for h in (1.392, 1.598):
        s.piu(np.maximum(np.abs(corpo - 0.006) - 0.012, np.abs(y - h) - 0.013), 0.004)
    arco = (np.mod(a * k / (2 * np.pi), 1.0) - 0.5) * (2 * np.pi / k) * 0.163
    s.piu(np.maximum(np.maximum(np.abs(corpo - 0.004) - 0.008, 0.032 - np.abs(arco)), fra(p, 1.392, 1.598)), 0.003, 0)                 # le sbarre, più grosse della parete
    finestra = np.maximum(np.maximum(np.abs(arco) - 0.0255, np.abs(corpo) - 0.032), np.maximum(1.412 - y, y - 1.574 + 0.018 * (np.abs(arco) / 0.0255) ** 2))
    s.scava(vuoto); s.scava(finestra)
    return s.fine(0.0018, 221 + st['seme'], 14.0)


def bacino(p, st):
    s = Coccio(p); x, y, z = p.T; zc = -0.036; h = [1.150, 1.195, 1.275, 1.355, 1.40]; q = specchia(p)
    corpo = ovale(p, (0, zc), np.interp(y, h, [0.160, 0.212, 0.240, 0.246, 0.250]), np.interp(y, h, [0.126, 0.170, 0.196, 0.202, 0.206]))
    fuori, vuoto = tappi(corpo, y, 1.160, 1.392, 0.0, 0.14, 0.017)
    s.piu(fuori)
    s.piu(np.maximum(np.abs(corpo - 0.004) - 0.018, np.abs(y - 1.382) - 0.013), 0.004)
    for hh in (1.258, 1.346):
        s.piu(np.maximum(np.abs(corpo - 0.003) - 0.008, np.abs(y - hh) - 0.0065), 0.002, 4)
    s.m = np.where((y > 1.268) & (y < 1.336) & (np.abs(corpo) < 0.014), 1, s.m)
    # le anse: un anello che pende dal muso di belva, ai due fianchi
    muso, occhi, oro = _muso(q, (0.252, 1.312, zc), 0.62, giro(1, 90))
    s.piu(muso, 0.004); s.piu(anello(q @ giro(2, 0), (0.274, 1.250, zc), 0, 0.044, 0.0085), 0.002, 4)
    # la pietra sonante che pende davanti e dietro: una piastra ad arco, orlata
    for dz, giu in ((0.176, 1.02), (-0.252, 1.03)):
        v = z - dz - 0.16 * (1.30 - y) * np.sign(dz); forma = np.maximum(np.abs(x) - 0.078 - 0.10 * (1.28 - y), np.maximum(giu + 0.045 * np.clip(1 - (x / 0.085) ** 2, 0, 1) - y, y - 1.300))
        s.piu(np.maximum(forma, np.abs(v) - 0.0105), 0.002, 1); s.piu(np.maximum(np.abs(forma + 0.010) - 0.0095, np.abs(v) - 0.0165), 0.002, 0)
        s.piu(np.linalg.norm(np.stack([x, y - 1.20, (v - 0.010 * np.sign(dz))], 1) * V(1, 1, 1.3), axis=1) - 0.024, 0.003, 4)
    s.scava(vuoto)
    return s.fine(0.0020, 231 + st['seme'], 14.0)


def coscia(p, st):
    s = Coccio(p); x, y, z = p.T; hx, hz = 0.150, -0.047; ro = np.hypot(x - hx, z - hz); an = np.arctan2(x - hx, z - hz)
    r = np.interp(y, [0.66, 0.74, 0.86, 1.00, 1.12, 1.20, 1.25], [0.072, 0.080, 0.098, 0.118, 0.122, 0.104, 0.070])
    fuori, vuoto = tappi(ro - r, y, 0.690, 1.236, 0.075, 0.0, 0.017); s.piu(fuori)
    for h in (0.760, 0.905):
        s.piu(np.maximum(np.abs(ro - r - 0.003) - 0.008, np.abs(y - h) - 0.008), 0.003)
    s.m = np.where((y > 0.772) & (y < 0.895) & (np.abs(ro - r) < 0.012), 1, s.m)
    for g in (45, 135, 225, 315):
        b = np.radians(g); lungo = (x - hx) * np.sin(b) + (z - hz) * np.cos(b); largo = (x - hx) * np.cos(b) - (z - hz) * np.sin(b)
        s.piu(np.maximum(np.maximum(_pinna(largo, ro - r, y, 0.040), -lungo), fra(p, 0.775, 1.050)), 0.003)
    # la gonna di campanelle: cinque per lato, dal davanti al dietro
    zc = -0.040
    for i, g in enumerate((16, 51, 87, 123, 159)):
        b = np.radians(g); n = V(np.sin(b), 0, np.cos(b)); t = V(np.cos(b), 0, -np.sin(b)); c = V(np.sin(b) * 0.272, 0, zc + np.cos(b) * 0.226)
        m, o = _campanella(p, c, t, n, 1.226, 0.985 + 0.012 * (i % 2)); s.piu(np.maximum(m, 0.010 - x)); s.piu(np.maximum(o, 0.012 - x), 0.001, 4)
    s.scava(vuoto)
    return s.fine(0.0020, 241 + st['seme'], 14.0)


def stinco(p, st):
    s = Coccio(p); u, w, l = _lungo_stinco(p); ro = np.linalg.norm(w, axis=1); y = p[:, 1]
    r = np.interp(u, [-0.08, 0.0, 0.06, 0.16, 0.26, 0.36, 0.48, 0.55, 0.60], [0.070, 0.092, 0.099, 0.094, 0.071, 0.057, 0.056, 0.070, 0.086])
    fuori, vuoto = tappi(ro - r, u, -0.020, 0.580, 0.085, 0.05, 0.016); s.piu(fuori)
    for uu, sp in ((0.262, 0.010), (0.300, 0.007), (0.470, 0.007), (0.538, 0.010)):
        s.piu(np.maximum(np.abs(ro - r - 0.004) - 0.010, np.abs(u - uu) - sp), 0.003)
    s.m = np.where((u > 0.312) & (u < 0.460) & (np.abs(ro - r) < 0.012), 1, s.m)
    # la testa di belva sul ginocchio, con le corna che girano attorno, e la costola sul polpaccio
    c = GINOCCHIO + V(0, -0.022, 0.094); muso, occhi, oro = _muso(p, c, 1.20); s.piu(muso, 0.006); s.piu(oro, 0.001, 4)
    q = specchia(p - GINOCCHIO)
    s.piu(catena(q, *curva([(0.030, 0.034, 0.090), (0.078, 0.058, 0.060), (0.116, 0.100, 0.020), (0.110, 0.146, 0.000)], [0.0175, 0.0170, 0.0120, 0.0040]), 0.003), 0.006)
    s.piu(np.maximum(np.maximum(_pinna(p[:, 0] - 0.148, ro - r, u, 0.044), p[:, 2] + 0.05), np.maximum(0.05 - u, u - 0.250)), 0.003)
    s.scava(vuoto); s.scava(occhi)
    return s.fine(0.0018, 251 + st['seme'], 14.0)


def piede(p, st):
    s = Coccio(p); x, y, z = p.T; c = CAVIGLIA
    s.piu(ellissoide(p, (0.148, 0.070, -0.070), (0.074, 0.072, 0.090))); s.piu(ellissoide(p, (0.154, 0.056, 0.030), (0.084, 0.052, 0.082)), 0.030)
    for dx, zz in ((-0.056, 0.098), (0.0, 0.124), (0.056, 0.098)):
        a, b = V(0.154 + dx * 0.72, 0.056, 0.020), V(0.154 + dx * 1.22, 0.036, zz); s.piu(capsula(p, a, b, 0.036, 0.033), 0.012)
        s.piu(np.linalg.norm(p - (a * 0.35 + b * 0.65) - V(0, 0.016, 0), axis=1) - 0.031, 0.008)
        t = b + V(dx * 0.05, 0.004, 0.026); s.piu(catena(p, *curva([tuple(t), tuple(t + V(dx * 0.10, 0.002, 0.026)), tuple(t + V(dx * 0.16, -0.026, 0.046))], [0.0170, 0.0125, 0.0025]), 0.002), 0.003, 4)
    h = np.hypot(x - c[0], (z - c[2]) * 0.95)
    s.piu(np.maximum(h - np.interp(y, [0.04, 0.11, 0.20], [0.068, 0.074, 0.088]), fra(p, 0.03, 0.194)), 0.022)
    s.piu(np.maximum(np.abs(h - 0.090) - 0.011, np.abs(y - 0.184) - 0.013), 0.003)
    d, e = s.d, 0.004 - y; s.d = np.maximum(d, e)                      # piatto sotto
    s.scava(np.maximum(h - np.interp(y, [0.12, 0.194], [0.054, 0.074]), 0.126 - y))
    return s.fine(0.0018, 261 + st['seme'], 14.0)


def braccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.088; ro = np.hypot(h, f)
    r = np.interp(x, [0.24, 0.32, 0.45, 0.60], [0.078, 0.086, 0.080, 0.070]); d = ro - r - 0.0085 * np.abs(np.cos(x * np.pi / 0.040)) ** 0.8
    fuori, vuoto = tappi(d, x, 0.268, 0.590, 0.05, 0.075); s.piu(fuori, 0, 3)
    # lo spallaccio: mezza campana posata sulla spalla, a gradini. Il braccio qui è teso di lato: «in su» quando pende è verso il collo, perciò l'asse è piegato in là
    g = 1.13 if st.get('grosso') else 1.02; o = p - V(0.268, 1.892, -0.088); A1, A2 = V(-0.60, 0.80, 0), V(0.80, 0.60, 0); o = np.stack([o @ A2, o @ A1, o[:, 2]], 1)
    e = ellissoide(o / g, (0, -0.010, 0), (0.158, 0.150, 0.164)) * g; lat = np.arccos(np.clip(o[:, 1] / np.maximum(np.linalg.norm(o, axis=1), 1e-6), -1, 1)); an = np.arctan2(o[:, 2], o[:, 0])
    taglio = -0.030 - o[:, 1] - 0.050 * liscio(0.2, 1.0, np.cos(an)) + 0.060 * liscio(0.3, 1.0, -np.cos(an))              # scende di più verso il gomito, si alza verso il collo
    s.piu(np.maximum(np.abs(e - 0.0055 * np.cos(lat * 9.0)) - 0.0110, taglio), 0.003); s.piu(np.maximum(np.abs(e - 0.005) - 0.018, np.abs(taglio + 0.013) - 0.013), 0.003)
    s.m = np.where((lat > 0.62) & (lat < 1.12) & (np.abs(e) < 0.020), 1, s.m)
    s.piu(np.maximum(_pinna(o[:, 2], e, lat * 0.16, 0.050), taglio + 0.03), 0.003)                                      # la cresta dentellata
    for b in np.arange(8) * np.pi / 4 + 0.39:
        q = V(np.sin(1.26) * np.sin(b), np.cos(1.26), np.sin(1.26) * np.cos(b)) * V(0.158, 0.150, 0.164) * g * 1.035 - V(0, 0.010, 0); s.piu(np.linalg.norm(o - q, axis=1) - 0.0155, 0.002, 4)
    if st.get('grosso'):                                       # l'ansa ritta sulla spalla, come quelle dei calderoni
        w = o - V(-0.030, 0.150 * g + 0.040, 0); s.piu(np.maximum(scatola(w, (0, 0, 0), (0.019, 0.078, 0.064), 0.008), -scatola(w, (0, 0.006, 0), (0.05, 0.044, 0.034), 0.010)), 0.004)
    else:
        s.piu(ellissoide(o, (0, 0.158, 0), (0.030, 0.034, 0.030)), 0.006, 4)
    s.scava(np.maximum(vuoto, 0.262 - x))
    return s.fine(0.0020, 271 + st['seme'], 14.0)


def avambraccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; ro = np.hypot(h, f)
    r = np.interp(x, [0.55, 0.60, 0.68, 0.78, 0.86, 0.90, 0.93], [0.104, 0.099, 0.082, 0.068, 0.064, 0.068, 0.080])
    fuori, vuoto = tappi(ro - r, x, 0.566, 0.916, 0.090, 0.05); s.piu(fuori); s.scava(vuoto)
    for u, sp in ((0.576, 0.010), (0.672, 0.007), (0.856, 0.007), (0.906, 0.009)):
        s.piu(np.maximum(np.abs(ro - r - 0.004) - 0.010, np.abs(x - u) - sp), 0.003, 4 if u in (0.672, 0.856) else 0)
    s.m = np.where((x > 0.684) & (x < 0.846) & (np.abs(ro - r) < 0.012), 1, s.m)
    s.piu(np.maximum(np.maximum(_pinna(f, ro - r, x, 0.038), -h), np.maximum(0.600 - x, x - 0.850)), 0.003)
    return s.fine(0.0018, 281 + st['seme'], 14.0)


def collo(p, st):
    s = Coccio(p); x, y, z = p.T; zz = z + 0.040 - 0.10 * (y - 2.0)
    fuori, vuoto = tappi(np.hypot(x, zz) - 0.074 - 0.010 * np.abs(np.cos(y * np.pi / 0.036)), y, 1.950, 2.125, 0.05, 0.05); s.piu(fuori, 0, 3); s.scava(vuoto)
    return s.fine(0.0015, 291 + st['seme'], 14.0)


# ------------------------------------------------------------------ le teste
def _picco(w, b, raggio, alto, largo, piega, base=0.018, solchi=0.0022):
    """Un picco del coperchio: una lingua di bronzo, larga e sottile, che sale piegandosi verso il centro."""
    u = w[:, 0] * np.cos(b) - w[:, 2] * np.sin(b); v = w[:, 0] * np.sin(b) + w[:, 2] * np.cos(b); k = np.clip((w[:, 1] - base) / (alto - base), 0, 1)
    la = largo * (1 - k) ** 0.75 * (1 + 0.55 * np.sin(k * np.pi)) + 0.002; sp = 0.020 * (1 - k) ** 0.5 + 0.0035; r = raggio + 0.012 * np.sin(k * np.pi) - piega * k ** 1.7
    d = (np.sqrt((u / la) ** 2 + ((v - r) / sp) ** 2) - 1) * np.minimum(la, sp) * 1.1 - 0.0045 * np.clip(1 - np.abs(u) / 0.011, 0, 1) * (v > r) - solchi * np.cos(u * 300) * (v > r)
    return np.maximum(d, np.maximum(base - 0.02 - w[:, 1], w[:, 1] - alto))


def testa_monte(p, st):
    """Una coppa, una fessura tutt'attorno piena di fuoco, un muso di belva per faccia, e per elmo il coperchio di un bruciaprofumi: una montagna di picchi, e fra i picchi la luce."""
    s = Coccio(p); C = V(0, 2.205, -0.010); w = p - C; x, y, z = w.T; ro = np.hypot(x, z); a = np.arctan2(x, z)
    coppa = np.maximum(ellissoide(w, (0, -0.024, 0), (0.142, 0.136, 0.146)) - 0.0055 * np.abs(np.cos(a * 5)) ** 0.7 * liscio(-0.15, -0.06, y), y + 0.034)
    s.piu(coppa); s.piu(anello(w, (0, -0.040, 0), 1, 0.144, 0.0125), 0.003)
    s.piu(np.maximum(ro - 0.108, np.abs(y + 0.006) - 0.045), 0.0, 8)                                                    # il fuoco che si vede dalla fessura
    for g in (62, 100, 140, 180, -62, -100, -140):
        b = np.radians(g); s.piu(capsula(w, V(np.sin(b) * 0.130, -0.044, np.cos(b) * 0.132), V(np.sin(b) * 0.130, 0.020, np.cos(b) * 0.132), 0.0125, 0.0125), 0.004)
    s.piu(np.maximum(np.maximum(ro - 0.150, 0.030 - ro), np.abs(y - 0.028) - 0.012)); s.piu(anello(w, (0, 0.028, 0), 1, 0.148, 0.0135), 0.003)
    cupola = (ro - 0.122 * np.sqrt(np.clip(1 - ((y - 0.028) / 0.200) ** 2, 0, 1))) * 0.8; s.piu(np.maximum(cupola, 0.028 - y), 0.006)
    s.scava(np.maximum(cupola + 0.018, np.maximum(0.042 - y, y - 0.19)))
    for i in range(8):                                         # i fori, fra un picco e l'altro
        b = 2 * np.pi * (i + 0.5) / 8; f = V(np.sin(b), 0, np.cos(b)); s.scava(capsula(w, f * 0.05 + V(0, 0.092, 0), f * 0.22 + V(0, 0.108, 0), 0.0200, 0.0220))
    dado = np.random.default_rng(17)
    for i in range(8):
        alto = 0.178 * dado.uniform(0.90, 1.16) * (1.12 if i == 0 else 1.0); s.piu(_picco(w, 2 * np.pi * i / 8, 0.128, alto, 0.036, 0.026), 0.004)
    for i in range(6):
        s.piu(_picco(w, 2 * np.pi * (i + 0.5) / 6, 0.084, 0.262 * dado.uniform(0.92, 1.10), 0.034, 0.036, 0.060), 0.004)
    s.piu(catena(w, *curva([(0, 0.150, -0.004), (0, 0.250, -0.006), (0.003, 0.345, -0.014), (0, 0.420, -0.030)], [0.0420, 0.0300, 0.0150, 0.0030]), 0.003) - 0.0030 * np.cos(a * 5 + y * 20), 0.006); s.piu(anello(w, (0, 0.268, -0.007), 1, 0.027, 0.0085), 0.002, 4)
    muso, occhi, oro = _muso(np.stack([np.arctan2(x, z) * 0.140, y, ro - 0.142], 1), (0, 0.004, 0.006), 1.42); fuori = np.maximum(-z, 0) * 4
    s.piu(np.maximum(np.maximum(np.abs(ro - 0.140) - 0.012, np.hypot(x * 0.95, y - 0.002) - 0.074), -z), 0.004); s.piu(muso + fuori, 0.005); s.piu(oro + fuori, 0.001, 4); s.scava(occhi + fuori)
    s.scava(np.maximum(np.hypot(p[:, 0], p[:, 2] + 0.030) - 0.078, p[:, 1] - 2.10))
    return s.fine(0.0014, 301 + st['seme'], 16.0)


def testa_calderone(p, st):
    """Un calderone quadro, con le due anse ritte come corna, il muso di belva per faccia, le braci a cielo aperto e tre bastoncini d'incenso piantati dentro."""
    s = Coccio(p); C = V(0, 2.232, -0.012); w = p - C; x, y, z = w.T; q = specchia(w)
    pancia = scatola(w, (0, -0.012, 0), (0.166, 0.120, 0.156), 0.072); s.piu(pancia)
    s.piu(scatola(w, (0, 0.110, 0), (0.182, 0.016, 0.172), 0.010), 0.006)                                              # il labbro
    s.piu(np.maximum(np.abs(pancia - 0.004) - 0.009, np.abs(y - 0.072) - 0.0070), 0.002, 4); s.piu(np.maximum(np.abs(pancia - 0.004) - 0.009, np.abs(y + 0.074) - 0.0070), 0.002, 4)
    s.m = np.where((np.abs(y) < 0.062) & (np.abs(pancia) < 0.014), 1, s.m)
    # le costole dentellate ai quattro spigoli
    for sz in (1.0, -1.0):
        lungo = (q[:, 0] - 0.10 + (z * sz - 0.09)) / np.sqrt(2); largo = (q[:, 0] - 0.10 - (z * sz - 0.09)) / np.sqrt(2)
        s.piu(np.maximum(np.maximum(_pinna(largo, pancia, y, 0.044), -lungo), np.abs(y) - 0.088), 0.003)
    muso, occhi, oro = _muso(w, (0, 0.000, 0.156), 1.62); s.piu(muso, 0.006); s.piu(oro, 0.001, 4)
    # le anse
    o = (q - V(0.166, 0.112, -0.004)) @ giro(2, 13); dentro_ = scatola(o, (0, 0.104, 0), (0.06, 0.070, 0.036), 0.014)
    s.piu(np.maximum(scatola(o, (0, 0.104, 0), (0.0195, 0.112, 0.070), 0.008), -dentro_), 0.004); s.piu(np.maximum(scatola(o, (0, 0.104, 0), (0.0255, 0.101, 0.059), 0.006), -(dentro_ - 0.012)), 0.001, 4)
    # il collo sotto
    s.piu(np.maximum(np.hypot(x, z + 0.010) - np.interp(y, [-0.20, -0.14, -0.10], [0.096, 0.086, 0.110]), np.maximum(-0.185 - y, y + 0.09)), 0.014)
    # l'incenso
    for bx, bz, tx, tz, hh in ((-0.034, 0.012, -0.062, 0.020, 0.330), (0.028, 0.022, 0.040, 0.050, 0.365), (0.004, -0.032, 0.012, -0.056, 0.300)):
        a, b = V(bx, 0.02, bz), V(tx, hh, tz); v = (b - a) / np.linalg.norm(b - a); s.piu(capsula(w, a, b, 0.0092, 0.0082), 0.0, 3); s.piu(capsula(w, b, b + v * 0.022, 0.0098, 0.0080), 0.0, 8)
    pozzo = scatola(w, (0, 0.115, 0), (0.146, 0.080, 0.136), 0.040); s.scava(np.maximum(pozzo, -np.minimum.reduce([capsula(w, V(-0.034, 0.02, 0.012), V(-0.062, 0.330, 0.020), 0.0092, 0.0082), capsula(w, V(0.028, 0.02, 0.022), V(0.040, 0.365, 0.050), 0.0092, 0.0082), capsula(w, V(0.004, 0.02, -0.032), V(0.012, 0.300, -0.056), 0.0092, 0.0082)]) + 0.0005))
    s.scava(occhi); s.scava(np.maximum(np.hypot(x, z + 0.018) - 0.074, y + 0.125))
    return s.fine(0.0016, 311 + st['seme'], 16.0)


# ------------------------------------------------------------------ le armi: la mano nell'origine, la punta verso +Y, le facce verso ±Z
def _rombo(x, z, w, t):
    w = np.maximum(w, 0.0015); return (np.abs(x) * t + np.abs(z) * w - w * t) / np.sqrt(w * w + t * t)


def _tacche(p, seme, quanto=0.010):
    """Il filo smangiato: quanto rientra a questa altezza."""
    y = p[:, 1]; n = rumore(np.stack([np.zeros(len(p)), y, np.sign(p[:, 0]) * 3.0], 1), 17.0, seme); return quanto * liscio(0.62, 0.86, n)


def _asta(p, s, giu, su, r=0.0185):
    x, y, z = p.T; ro = np.hypot(x, z); s.piu(np.maximum(ro - r - 0.0012 * np.cos(np.arctan2(x, z) * 6), np.maximum(giu + 0.10 - y, y - su)), 0, 3)
    s.piu(np.maximum(ro - np.interp(y, [giu, giu + 0.06, giu + 0.14], [0.004, 0.026, 0.023]), np.maximum(giu - y, y - giu - 0.14)), 0.002)
    for h in (giu + 0.145, su - 0.30, su - 0.62):
        s.piu(np.maximum(ro - 0.0255, np.abs(y - h) - 0.010), 0.002, 4)


def spada(p, st):
    """La spada a foglia: larga in mezzo, la costola al centro, il pomo a disco."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z)
    w = np.interp(y, [0.06, 0.12, 0.30, 0.55, 0.85, 1.08, 1.21, 1.275], [0.052, 0.040, 0.037, 0.047, 0.058, 0.046, 0.022, 0.0]) - _tacche(p, 61)
    lama = np.maximum(_rombo(x, z, w, 0.0150), np.maximum(0.06 - y, y - 1.275)); s.piu(lama); s.piu(np.maximum(_rombo(x, z, np.full(len(p), 0.013), 0.0195), np.maximum(0.06 - y, y - 1.12)), 0.004)
    s.piu(np.maximum(ro - 0.0205 - 0.0022 * np.cos(y * 2 * np.pi / 0.020), np.maximum(-0.20 - y, y - 0.07)), 0.002, 3)
    for h in (-0.035, 0.018):
        s.piu(np.maximum(ro - 0.030, np.abs(y - h) - 0.008), 0.002, 4)
    s.piu(ellissoide(p, (0, -0.215, 0), (0.044, 0.018, 0.034)), 0.004); s.piu(anello(p, (0, -0.222, 0), 1, 0.030, 0.0085), 0.002, 4)
    q = specchia(p); s.piu(catena(q, *curva([(0.0, 0.070, 0), (0.050, 0.074, 0), (0.092, 0.092, 0), (0.108, 0.126, 0)], [0.0260, 0.0220, 0.0165, 0.0060]), 0.003), 0.004)
    s.piu(np.linalg.norm(p - V(0, 0.074, 0.020), axis=1) - 0.0165, 0.003, 4); s.piu(np.linalg.norm(p - V(0, 0.074, -0.020), axis=1) - 0.0165, 0.003, 4)
    return s.fine(0.0010, 401, 18.0)


def lancia(p, st):
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z); _asta(p, s, -1.05, 1.46)
    s.piu(np.maximum(ro - np.interp(y, [1.36, 1.44, 1.56], [0.032, 0.029, 0.022]), np.maximum(1.36 - y, y - 1.58)), 0.003); s.piu(np.maximum(ro - 0.040, np.abs(y - 1.385) - 0.012), 0.003, 4)
    w = np.interp(y, [1.50, 1.545, 1.60, 1.68, 1.80, 1.90, 1.955], [0.020, 0.052, 0.078, 0.080, 0.050, 0.020, 0.0]) - _tacche(p, 62, 0.012)
    s.piu(np.maximum(_rombo(x, z, w, 0.0180), np.maximum(1.50 - y, y - 1.955)), 0.003); s.piu(np.maximum(_rombo(x, z, np.full(len(p), 0.014), 0.0230), np.maximum(1.50 - y, y - 1.86)), 0.004)
    q = specchia(p); s.piu(catena(q, *curva([(0.010, 1.470, 0), (0.060, 1.482, 0), (0.092, 1.452, 0), (0.086, 1.410, 0)], [0.0150, 0.0140, 0.0110, 0.0040]), 0.002), 0.004)
    # il fiocco, fuso anche lui
    a = np.arctan2(x, z); s.piu(np.maximum(ro - np.interp(y, [1.14, 1.20, 1.30, 1.355], [0.062, 0.058, 0.044, 0.026]) - 0.0045 * np.cos(a * 11 + 9 * (y - 1.2)), np.maximum(1.150 + 0.010 * np.cos(a * 5) - y, y - 1.36)), 0.003, 1)
    return s.fine(0.0010, 411, 18.0)


def alabarda(p, st):
    """La lunga ascia della sentinella: punta di lancia, una mezzaluna da un lato e il becco dall'altro."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z); _asta(p, s, -1.07, 1.66, 0.0200)
    s.piu(np.maximum(ro - 0.034, fra(p, 1.22, 1.62)), 0.004); s.piu(np.maximum(ro - 0.044, np.abs(y - 1.235) - 0.014), 0.003, 4); s.piu(np.maximum(ro - 0.044, np.abs(y - 1.605) - 0.014), 0.003, 4)
    w = np.interp(y, [1.62, 1.68, 1.75, 1.86, 1.96, 1.995], [0.022, 0.050, 0.056, 0.036, 0.012, 0.0]); s.piu(np.maximum(_rombo(x, z, w, 0.0170), np.maximum(1.60 - y, y - 1.995)), 0.004)
    # la mezzaluna: spessa di dentro, il filo di fuori
    fuori = np.hypot(x - 0.130, y - 1.420) - 0.225 + _tacche(p[:, [1, 0, 2]], 63, 0.012); dentro_ = np.hypot(x - 0.010, y - 1.420) - 0.214; luna = np.maximum(fuori, -dentro_)
    sp = np.clip(-fuori * 0.30, 0.0, 0.0165); s.piu(np.maximum(np.maximum(luna, np.abs(z) - sp - 0.0025), 0.10 - x), 0.002)
    for h in (1.335, 1.505):
        s.piu(np.maximum(np.maximum(np.abs(y - h - 0.10 * (x - 0.1) * np.sign(1.42 - h)) - 0.017, np.abs(z) - 0.0145), np.maximum(-x, x - 0.250)), 0.005)
    s.piu(catena(p, *curva([(-0.010, 1.420, 0), (-0.100, 1.440, 0), (-0.190, 1.400, 0), (-0.240, 1.330, 0)], [0.0340, 0.0300, 0.0200, 0.0040]), 0.003, schiaccia=(1, 1, 1.7)), 0.006)
    muso, occhi, oro = _muso(p, (0, 1.420, 0.030), 0.62); s.piu(muso, 0.003); m2, o2, r2 = _muso(p * V(1, 1, -1), (0, 1.420, 0.030), 0.62); s.piu(m2, 0.003); s.scava(occhi); s.scava(o2)
    return s.fine(0.0010, 421, 18.0)


def maglio(p, st):
    """Il maglio: un tamburo di bronzo pieno di brace, che si vede dalle feritoie."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z); _asta(p, s, -0.90, 1.52, 0.0230)
    h = y - 1.26; r = np.hypot(x, h); a = np.arctan2(x, h); az = np.abs(z)
    s.piu(np.maximum(r - 0.142 - 0.016 * liscio(0.10, 0.24, az), az - 0.265)); s.piu(np.maximum(r - 0.172, np.abs(az - 0.245) - 0.026), 0.006); s.piu(np.maximum(np.abs(r - 0.146) - 0.012, np.abs(az - 0.128) - 0.010), 0.003, 4)
    for i in range(10):
        b = 2 * np.pi * i / 10; s.piu(np.linalg.norm(np.stack([x - np.sin(b) * 0.172, h - np.cos(b) * 0.172, az - 0.245], 1), axis=1) - 0.0165, 0.003, 4)
    s.piu(np.maximum(np.abs(r - 0.075) - 0.010, np.abs(az - 0.270) - 0.010), 0.003); s.piu(ellissoide(p, (0, 1.26 + 0.158, 0), (0.036, 0.024, 0.052)), 0.006); s.piu(ellissoide(p, (0, 1.26 + 0.30, 0) if False else (0, 1.50, 0), (0.030, 0.034, 0.030)), 0.004, 4)
    s.scava(np.maximum(r - 0.118, az - 0.105)); arco = (np.mod(a * 8 / (2 * np.pi), 1.0) - 0.5) * (2 * np.pi / 8) * 0.14
    s.scava(np.maximum(np.maximum(np.abs(arco) - 0.020, az - 0.088), np.abs(r - 0.140) - 0.040))
    s.piu(np.maximum(ro - 0.030, np.abs(h) - 0.19), 0.0, 0)
    return s.fine(0.0014, 431, 16.0)
