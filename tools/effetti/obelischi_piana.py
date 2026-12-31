"""La pietra che ulula (Piana, obelisco_minore) e il cuore nella gabbia di basalto (Altopiano, obelisco_abisso).
(Gli attrezzi sono in obelischi_attrezzi.py, il montaggio in obelischi.py.)"""
from obelischi_attrezzi import *  # noqa: F401, F403
from obelischi_attrezzi import _verso


# ------------------------------------------------------------------ la pietra che ulula
LUPO_K = 6.2                                                        # la testa è quella dei lupi di belve.py (38 cm, muso verso +z), tanto più grande
LUPO_O = V(-0.03, 4.28, -0.27)                                      # la radice del cranio
LUPO_GIRO = giro(1, 62) @ giro(0, -40)                              # rovesciata verso la luna e ben voltata da una parte: di fronte se ne vede il profilo, di lato la bocca spalancata
LUPO_APRE = 36                                                      # di quanti gradi è aperta la bocca
LUPO_CANNA = np.array([                                             # z, cima, fondo, mezza larghezza: nuca, fronte, scalino, canna, naso
    (-.060, .050, -.030, .046), (-.020, .090, -.052, .074), (.040, .112, -.060, .088), (.090, .117, -.060, .091), (.135, .113, -.058, .088), (.168, .101, -.056, .079), (.190, .080, -.056, .068),
    (.210, .063, -.056, .058), (.240, .057, -.056, .0525), (.285, .055, -.053, .0495), (.325, .053, -.046, .0465), (.348, .048, -.034, .0410), (.368, .034, -.010, .0270)]).T
LUPO_MANDIBOLA = np.array([(.010, .004, -.072, .046), (.060, -.010, -.092, .053), (.110, -.034, -.108, .056), (.175, -.050, -.110, .049), (.230, -.053, -.105, .043), (.280, -.050, -.097, .038), (.308, -.046, -.085, .031), (.328, -.045, -.064, .019)]).T
_LQ = (-0.8, 0.0, 0.8, 1.6, 2.4, 3.1, 3.8, 4.6)


def _lupo_asse(y):
    return (lungo(y, _LQ, (0.0, 0.0, 0.0, -0.01, -0.02, -0.02, -0.03, -0.03)), lungo(y, _LQ, (-0.04, -0.04, -0.02, 0.04, 0.05, -0.08, -0.24, -0.30)),
            lungo(y, _LQ, (0.92, 0.94, 0.93, 0.88, 0.80, 0.70, 0.60, 0.48)), lungo(y, _LQ, (0.92, 0.94, 0.94, 0.90, 0.85, 0.76, 0.63, 0.48)))


def _profilo(w, t, m):
    z = np.clip(w[:, 2], t[0, 0], t[0, -1]); d = sezione(np.stack([w[:, 0], w[:, 1] - (lungo(z, t[0], t[1]) + lungo(z, t[0], t[2])) / 2, z], 1), *[(lungo(z, t[0], t[1]) - lungo(z, t[0], t[2])) / 2] * 2, lungo(z, t[0], t[3]), m)
    return np.maximum(d, np.abs(w[:, 2] - (t[0, 0] + t[0, -1]) / 2) - (t[0, -1] - t[0, 0]) / 2)


def _allunga(w, da=.185, quanto=1.20):
    """Il muso è più lungo di quello dei lupi veri: nella pietra, da sotto in su, quello vero sembra spezzato."""
    return np.stack([w[:, 0], w[:, 1], np.where(w[:, 2] > da, da + (w[:, 2] - da) / quanto, w[:, 2])], 1)


def _lupo_testa(p):
    """Il lupo che ulula: canna corta e alta, lo scalino della fronte, la bocca aperta di 33 gradi, gli occhi strizzati, le orecchie coricate sulla nuca."""
    nudo = (p - LUPO_O) @ LUPO_GIRO / LUPO_K; w = _allunga(nudo); a = np.abs(w[:, 0]); s = np.stack([a, w[:, 1], w[:, 2]], 1); d = _profilo(w, LUPO_CANNA, 2.7)
    c = lambda q, punti, raggi, k=0.006, sch=None: catena(q, [V(*x) for x in punti], raggi, k, sch)
    d = fondi(d, c(s, [(0, .074, .180), (0, .050, .235), (0, .044, .345)], [.028, .021, .019]), .012); d = fondi(d, ellissoide(s, (.056, -.006, .110), (.044, .054, .070)), .030)                    # la canna del naso, la guancia
    d = togli(d, ellissoide(s, (.074, .012, .262), (.028, .018, .050)), .016); d = fondi(d, ellissoide(s, (.033, -.022, .330), (.019, .026, .028)), .014)                                       # il cavo davanti all'occhio, il rilievo della zanna
    d = fondi(d, ellissoide(s, (0, .024, .366), (.031, .024, .024)), .004); d = togli(d, ellissoide(s, (.0175, .022, .388), (.0072, .0066, .0120)), .002)                                      # il naso
    # la mandibola: la stessa, girata sul suo perno
    perno = V(0, -.024, .062); m = _allunga((nudo - perno) @ giro(0, LUPO_APRE) + perno); ms = np.stack([a, m[:, 1], m[:, 2]], 1); g = _profilo(m, LUPO_MANDIBOLA, 2.6); d = fondi(d, g, .026)
    for su_, giu_, r in (((.049, -.048, .216), (.044, -.052, .204), .012), ((.055, -.040, .180), (.048, -.048, .176), .015), ((.058, -.030, .142), (.050, -.040, .140), .018), ((.050, -.020, .105), (.048, -.030, .100), .020), ((.052, -.045, .198), (.046, -.050, .190), .014), ((.057, -.035, .161), (.049, -.044, .158), .017)):
        q = (V(*giu_) - perno) @ giro(0, LUPO_APRE).T + perno; d = fondi(d, capsula(s, su_, q, r, r * 1.05), .012)
    # la gola aperta: il foro va fino in fondo, da lì esce la voce
    asse = lambda gr, l: perno + V(0, 0, 0) + l * V(0, np.sin(np.radians(gr)), np.cos(np.radians(gr)))
    d = togli(d, c(w * V(0.92, 1, 1), [asse(-17, .035), asse(-17, .11), asse(-17, .18), asse(-17, .33)], [.017, .027, .038, .070], 0.0), .006)
    # la lingua, inarcata e con la punta che si arriccia; le grinze del palato
    li = c(m * V(.72, 1, 1), [(0, -.052, .110), (0, -.024, .165), (0, -.014, .215), (0, -.026, .262), (0, -.020, .292)], [.016, .0175, .0165, .0140, .0085], .004); d = np.minimum(d, li + .003 * np.exp(-(w[:, 0] / .0032) ** 2) + .004)
    pal = np.sin(w[:, 2] * 300) * liscio(.030, .018, a) * liscio(.13, .16, w[:, 2]) * liscio(.31, .29, w[:, 2]) * liscio(-.075, -.060, w[:, 1]) * liscio(-.030, -.045, w[:, 1]); d = d + .0016 * pal
    # il labbro, che copre mezzi denti; quattro zanne, e il resto piccolo
    lab = [(.0128, -.034, .3575), (.0290, -.044, .3400), (.0425, -.053, .3050), (.0480, -.058, .2550), (.0530, -.056, .2050), (.0590, -.046, .1650)]; d = fondi(d, c(s, lab, [.0095, .0115, .0125, .0125, .0120, .010]), .006)
    lm = [(.0118, -.047, .3220), (.0250, -.049, .3080), (.0345, -.053, .2780), (.0405, -.056, .2300), (.0460, -.054, .1900)]; d = fondi(d, c(ms, lm, [.0085, .0100, .0108, .0108, .0095]), .005)
    d = fondi(d, capsula(s, (.0300, -.040, .336), (.0285, -.088, .342), .0125, .0025), .003); d = fondi(d, capsula(ms, (.0235, -.046, .302), (.0245, .000, .309), .0125, .0025), .003)
    for x, y, z in ((.012, -.044, .351), (.0400, -.063, .296), (.0430, -.067, .268), (.0460, -.068, .240), (.0480, -.066, .214)):
        d = fondi(d, capsula(s, (x, y + .012, z), (x - .002, y - .007, z), .0085, .0040), .002)
    for x, y, z in ((.010, -.040, .317), (.0310, -.045, .272), (.0345, -.047, .246), (.0375, -.047, .220)):
        d = fondi(d, capsula(ms, (x, y - .012, z), (x - .001, y + .006, z), .0080, .0040), .002)
    # le orecchie: triangoli coricati all'indietro sulla nuca; quella di là ha perso la punta
    for lato, l in ((-1, .128), (1, .074)):
        r = V(.056 * lato, .088, .030); v = _verso(V(.16 * lato, .74, -.66)); n = _verso(np.cross(v, np.cross(V(.90 * lato, .10, .42), v))); o = w - r; e = o @ v; o = o - e[:, None] * v; h = o @ n; di = np.linalg.norm(o - h[:, None] * n, axis=1)
        q = lungo(e, (-.06, -.02, .015, .06, .10, .130), (.050, .052, .049, .034, .016, .002)); h = h + 4.0 * di * di
        ore = np.maximum(np.maximum(np.hypot(h / .42, di) - q, e - l + (.030 * (rumore(w, 32.0, 3) - 0.5) if lato > 0 else 0)), -e - .05) * 0.65; ore = np.maximum(ore, -(np.hypot((h - .017) / .55, di) - q * .68 + np.maximum(.004 - e, 0) * 2) * 0.5); d = fondi(d, ore, .009)
    # gli occhi strizzati per lo sforzo: l'arcata che scende verso il naso, la palpebra chiusa, due grinze (di là, niente: nessuno li ha fatti)
    f = np.stack([-w[:, 0], w[:, 1], w[:, 2]], 1); d = togli(d, c(f, [(.052, .070, .212), (.071, .060, .185), (.086, .052, .150)], [.010, .016, .012]), .010)
    d = fondi(d, c(f, [(.038, .080, .212), (.059, .085, .188), (.076, .083, .158), (.085, .075, .125)], [.008, .0120, .0120, .007]), .016); d = fondi(d, c(f, [(.053, .060, .206), (.067, .060, .184), (.080, .054, .156)], [.007, .0135, .009]), .005)
    d = togli(d, c(f, [(.057, .058, .210), (.072, .049, .188), (.090, .048, .152)], [.0040, .0050, .0040]), .003)
    for h in (0, 1):
        d = togli(d, c(f, [(.052 + .006 * h, .040 - .016 * h, .222 - .012 * h), (.070 + .006 * h, .030 - .016 * h, .186 - .010 * h)], [.0040, .0045]), .006)
    # le guance: tre ciuffi grossi e piatti che vanno all'indietro, uno sopra l'altro, e la cresta fra le orecchie
    def lama(q, a, b, fuori, largo, spesso, curva_=0.0):
        a, b = V(*a), V(*b); l = np.linalg.norm(b - a); v = (b - a) / l; n = _verso(V(*fuori) - v * (V(*fuori) @ v)); t = np.cross(v, n); o = q - a; e = o @ v / l; k = np.clip(e, 0, 1); h = o @ n - curva_ * np.sin(np.pi * k); u = o @ t
        r = largo * np.where(e < .3, .80 + .667 * k, 1 - (np.maximum(k - .3, 0) / .7) ** 1.35); r = np.maximum(r, .002); g = spesso * (1 - .55 * k) * (1 - .35 * (u / r) ** 2) + spesso * .22 * np.cos(u / largo * 9.0) * liscio(.1, .5, k)
        return np.maximum(np.maximum(np.abs(u) - r, np.abs(h) - g) * .8, (np.abs(e - .5) - .5) * l)
    for x, y, fu, la in (((.060, -.050, .125), (.092, -.128, .010), (.9, -.3, 0), .036), ((.066, -.016, .118), (.128, -.066, -.040), (1, -.1, .2), .042), ((.066, .030, .105), (.128, .030, -.070), (1, .3, .2), .040)):
        d = fondi(d, lama(s, x, y, fu, la, .017, .010), .006)
    for x, y, la in (((0, .100, .075), (.004, .150, -.045), .034), ((0, .084, .010), (-.006, .138, -.105), .038)):
        d = fondi(d, lama(w, x, y, (0, 1, .4), la, .016, .006), .008)
    # i colpi dello scalpello: fitti e leggeri di qua, grossi di là
    q = w * LUPO_K; grossi = liscio(-.010, .040, w[:, 0]); return d * LUPO_K + 0.013 * scheggiata(q, (0.24, 0.24, 0.24), 41, 0.5, 0.5) * (1 - grossi) + 0.055 * grossi * scheggiata(q @ giro(0, 20), (0.44, 0.60, 0.44), 42, 0.40, 1.5) - 0.012


def _lupo_zampa(p):
    """La zampa finita: esce dalla pietra a mezzo rilievo, le dita e le unghie sul bordo."""
    x = -0.47; d = catena(p, [(x, 2.45, 0.42), (x - 0.03, 1.75, 0.72), (x - 0.02, 1.52, 0.75), (x, 0.92, 0.86), (x, 0.60, 0.88)], [0.40, 0.255, 0.225, 0.175, 0.20], 0.05)
    d = fondi(d, capsula(p, (x, 2.2, 0.50), (x - 0.04, 1.42, 0.50), 0.36, 0.16), 0.08); d = fondi(d, ellissoide(p, (x, 0.50, 0.97), (0.31, 0.20, 0.31)), 0.05)
    for k in range(4):
        u = x + (k - 1.5) * 0.150; g = (k - 1.5) * 0.02; d = fondi(d, capsula(p, (u, 0.52, 1.04), (u + g, 0.41, 1.25), 0.096, 0.084), 0.010); d = fondi(d, capsula(p, (u + g, 0.42, 1.28), (u + g, 0.31, 1.40), 0.044, 0.010), 0.01)
    lana = liscio(0.75, 1.0, p[:, 1]) * liscio(2.5, 2.2, p[:, 1]); d = d - 0.05 * lana * ciuffi((p[:, 0] - x) * 1.0 + 0.1, 2.6 - p[:, 1], 0.22, 0.42, 21, 1.6, 20.0)
    return d + 0.018 * scheggiata(p, (0.26, 0.34, 0.26), 43, 0.5, 0.5)


def lupo_pietra(p):
    x, y, z = p.T; cx, cz, rx, rz = _lupo_asse(y); g = np.arctan2(x - cx, z - cz); dietro = np.abs(g)
    d = np.maximum(sbozzata(p, _lupo_asse, 4, 7, 0.16, 0.09, 0.02), y - 4.35)
    te = solo(p, y > 2.9, _lupo_testa, np.maximum(3.3 - y, 0.3)); collo = d; d = fondi(d, te, 0.10); testa = liscio(0.10, -0.02, te - collo)
    # la criniera: ciocche che scendono dietro il collo e ai lati, e sul petto; in basso nessuno le ha più scolpite
    zona = liscio(0.62, 1.15, dietro) * liscio(2.0, 2.5, y + 0.40 * np.sin(g * 3 + 1.0)) * (1 - testa); petto = liscio(0.80, 0.50, dietro) * liscio(2.0, 2.3, y) * liscio(4.0, 3.6, y) * (1 - testa)
    d = d - 0.21 * zona * ciuffi(g * 0.80, 5.0 - y, 0.44, 0.72, 3) + 0.06 * zona - 0.15 * petto * ciuffi(g * 0.75, 4.3 - y, 0.36, 0.58, 8) + 0.04 * petto
    # la roccia: piani larghi, qualche conca di scheggia sugli spigoli, più grezza dal lato che nessuno ha finito
    grezzo = (1 - testa) * (1 - 0.85 * np.maximum(zona, petto)); g1 = scheggiata(p @ giro(2, 14), (0.95, 1.55, 0.95), 31, 0.55, 0.5); g2 = scheggiata(p @ giro(0, -17), (0.34, 0.50, 0.34), 32, 0.40, 0.5); dove = liscio(0.50, 0.72, rumore(p, 1.1, 39) + 0.12 * liscio(-0.5, 0.6, x))
    d = d + grezzo * (0.08 * g1 + 0.034 * dove * g2 - 0.04) + 0.05 * (rumore(p, 1.6, 33) - 0.5) * grezzo + (0.005 + 0.012 * grezzo) * (rumore(p, 8.0, 34) - 0.5)
    # la zampa finita ha il suo solco tutt'attorno; dall'altra parte, niente: solo la pietra
    za = solo(p, (y < 2.95) & (z > 0) & (x < 0.2), _lupo_zampa, 0.25); d = np.minimum(np.maximum(d, -(za - 0.09 * liscio(2.5, 1.9, y))), za)
    # i segni delle unghie: quattro solchi per volta
    for x0, y0, gg, al in ((0.60, 1.70, 24, 1.15),):
        q = (p - V(x0, y0, 0)) @ giro(2, gg)
        for k in range(4):
            u = q[:, 0] - (k - 1.5) * 0.135 - 0.03 * np.sin(q[:, 1] * 3 + k); lu = al * (0.5 - 0.08 * abs(k - 1.4)); d = d + 0.060 * np.exp(-(u / 0.032) ** 2) * liscio(lu, lu - 0.18, np.abs(q[:, 1] + 0.05 * k)) * liscio(0.1, 0.3, z)
    # la gola: lo squarcio davanti e la camera
    storta = 0.07 * np.sin(y * 1.9 + 0.6) + 0.10 * (rumore(np.stack([y * 0, y, y * 0], 1), 2.6, 35) - 0.5)
    w = lungo(y, (0.2, 0.55, 1.1, 2.0, 2.8, 3.4, 4.0), (-0.10, 0.04, 0.13, 0.20, 0.18, 0.10, -0.02)) + 0.11 * (rumore(p, 4.0, 36) - 0.5)
    d = togli(d, np.maximum(np.maximum(np.abs(x - storta) - w, -z), y - 3.7), 0.025)
    d = togli(d, ellissoide(p, (0, 2.05, 0.02), (0.46, 1.70, 0.44)) + 0.12 * (rumore(p, 3.0, 37) - 0.5), 0.04)
    return togli(d, catena(p, [(0.0, 3.0, -0.05), (-0.02, 3.7, -0.24), tuple(LUPO_O + LUPO_GIRO @ V(0, -.030, .090) * LUPO_K)], [0.26, 0.20, 0.11], 0.0), 0.05)


LUPO_STORTO = giro(2, 5) @ giro(0, -3)                              # non è venuta su dritta


def lupo(p):
    return materie(np.maximum(lupo_pietra(p @ LUPO_STORTO), -p[:, 1] - 0.7), (np.maximum(massi(p, 7, 0.82, 1.36), -p[:, 1] - 0.7), "rupe"))


def _lupo_conta(p):
    """Dove vanno i triangoli: denti, labbra, lingua e naso; poi il resto della testa e la zampa; quasi niente sotto terra e in fondo alla gola, che non si vedono."""
    w = (p - LUPO_O) @ LUPO_GIRO / LUPO_K; a = np.abs(w[:, 0]); testa = liscio(3.6, 4.1, p[:, 1]); bocca = testa * liscio(.10, .16, w[:, 2]) * liscio(.085, .060, a); occhio = np.exp(-((a - .066) ** 2 + (w[:, 1] - .060) ** 2 + (w[:, 2] - .185) ** 2) / .045 ** 2)
    zampa = np.exp(-((p[:, 0] + .47) ** 2 + (p[:, 1] - .45) ** 2 + (p[:, 2] - 1.1) ** 2) / .40 ** 2); fondo = liscio(0.80, 0.55, np.hypot(p[:, 0], p[:, 2])) * liscio(3.4, 3.0, p[:, 1])
    return (0.8 + 1.7 * testa + 14.0 * bocca + 8.0 * occhio * testa + 4.0 * zampa) * (1 - 0.75 * fondo) * (0.03 + 0.97 * liscio(-0.22, 0.0, p[:, 1]))


def lupo_testa(p):
    return materie(np.maximum(lupo_pietra(p), 3.0 - p[:, 1]))


LUPO_TESTA_SCATOLA = ((-1.4, 2.9, -1.9), (2.4, 6.7, 1.9))


def _lupo():
    G = LUPO_STORTO; pietra = lambda p: (np.maximum(lupo_pietra(p @ G), -p[:, 1] - 0.7), None); qua = lambda q: np.asarray(q) @ G.T
    # la fune dei villaggi: due giri e mezzo al collo, il nodo davanti, i capi che pendono; e la museruola, strappata
    collo, fuori = attorno(lambda p: pietra(qua(p)), lambda g: 3.14 + 0.10 * np.sin(6.283 * g + 0.6) + 0.13 * g, 2.5, 9.0, 0.105, da=20.0); n = len(collo); terzo = lambda a, b: collo[int(a * n):int(b * n) + 1]
    nodo = collo[0] + fuori[0] * 0.10; capo = lambda x, l, z: [nodo, nodo + V(x * 0.4, -0.10, 0.10), nodo + V(x, -0.42 * l, 0.12 + z), nodo + V(x * 1.15, -0.80 * l, 0.14 + z), nodo + V(x * 1.0, -1.15 * l, 0.10 + z)]
    J = LUPO_GIRO @ giro(0, LUPO_APRE); perno = V(0, -.024, .062); Oj = LUPO_O + LUPO_GIRO @ (LUPO_K * (perno - giro(0, LUPO_APRE) @ perno)) + J @ V(0, -.080 * LUPO_K, 0)      # lo spazio della mandibola: la museruola è rimasta lì
    muso, _ = attorno(lambda p: pietra(qua(p)), lambda g: 0.205 * LUPO_K + 0.05 * np.sin(6.283 * g) - 0.09 * g, 1.55, 15.0, 0.070, da=205.0, fuori=0.44, asse=(Oj, J @ np.array([[1, 0, 0], [0, 0, 1], [0, 1, 0]]) @ np.diag([-1.0, 1, 1]))); coda = muso[-1]
    muso = np.concatenate([muso, [coda + V(0.05, -0.26, 0.06), coda + V(0.09, -0.66, 0.06), coda + V(0.04, -1.05, 0.02)]])
    funi = [np.concatenate([[nodo + V(0.10, 0.04, 0.02)], terzo(0.0, 0.36)]), terzo(0.355, 0.70), terzo(0.695, 1.0), np.array(capo(-0.30, 0.95, 0.05)), np.array(capo(0.26, 0.70, 0.02)), muso]; sfina = lambda t: 1 - 0.45 * liscio(0.8, 1.0, t)
    # consumata: dove si strapperà è già mezza rotta, e dai capi escono i fili
    logora = lambda dove: lambda t: 1 - sum(0.52 * liscio(0.16, 0.0, np.abs(t - x)) for x in dove); filo = lambda q, i, quanti, lungo, seme, **k: sfilacci(qua(q[i]), G @ _verso(q[i] - q[i - (1 if i else -1)]), quanti, lungo, seme, **k)
    mette = lambda q, r, **k: corda(qua(q), r, **{"f": pietra, "passo": 0.155, **k}); a, b, c, d, e, m = mette(funi[0], 0.105, grossa=logora((1,))), mette(funi[1], 0.105, grossa=logora((0, 1))), mette(funi[2], 0.105, grossa=logora((0,))), mette(funi[3], 0.095, grossa=sfina), mette(funi[4], 0.095, grossa=sfina), mette(funi[5], 0.068, passo=0.12, grossa=sfina)
    a = unisci6(a, filo(funi[0], -1, 7, 0.42, 3, apre=1.3)); b = unisci6(b, filo(funi[1], 0, 7, 0.38, 4, apre=1.3), filo(funi[1], -1, 4, 0.30, 5, apre=1.2)); c = unisci6(c, filo(funi[2], 0, 4, 0.30, 6, apre=1.2)); d = unisci6(d, filo(funi[3], -1, 6, 0.34, 7, apre=0.45, cade=0.2)); e = unisci6(e, filo(funi[4], -1, 5, 0.30, 8, apre=0.45, cade=0.2)); m = unisci6(m, filo(funi[5], -1, 5, 0.26, 9, apre=0.45, cade=0.2))
    nocca = corda(qua(nodo + 0.13 * np.array([(np.cos(t), 0.75 * np.sin(t), 0.55 * np.sin(2 * t) + 0.2) for t in np.linspace(0, 5.6, 14)])), 0.085, 0.10, f=pietra)
    carte = []
    for k, t in enumerate(np.linspace(0.02, 0.985, 13)):
        i = int(t * (n - 1)); v = _verso(fuori[i] * V(1, 0, 1)); carte.append(dict(da=qua(collo[i] + v * 0.10 - V(0, 0.05, 0)), fuori=G @ v, largo=0.17 + 0.02 * (k % 3), lungo=0.62 + 0.09 * ((k * 5) % 4), tempo=1))
    coccio = lambda x: (x[2].__setitem__((slice(None), 3), 0.0), x[4].__setitem__(slice(None), 0.0), x)[2]
    ciotola = [(0.0, 0.0), (0.09, 0.0), (0.10, 0.03), (0.17, 0.08), (0.205, 0.15), (0.185, 0.155), (0.14, 0.09), (0.0, 0.06)]
    lastra = lastra_posata((0.42, 0.05, 1.86), (0.46, 0.055, 0.27), 12, 3)
    return dict(
        f=lupo, scatola=((-1.9, -0.75, -2.0), (2.3, 6.95, 2.3)), passo=0.021, triangoli=8900, storto=G, importa=lambda p: _lupo_conta(p @ G), terra=lambda p: materie(massi(p, 7, 0.82, 1.36)), altezza=6.2,
        rotture=[dict(taglio=conca((-0.50, 2.62, 0.45), (-0.52, 0.10, 0.85), 0.36, 0.34, 0.34, 11, storto=G), tempo=2, verso=-38, quanto=1.62), dict(taglio=conca((-0.50, 1.76, 0.55), (-0.52, -0.02, 0.85), 0.36, 0.42, 0.36, 12, storto=G, sotto=4.0), tempo=2, verso=-62, quanto=1.55),
                 dict(taglio=piano_rotto((0, 3.30, -0.1), (0.16, 1, 0.10), 13, storto=G), tempo=3, sospeso=0.36, verso=118, quanto=1.95, gradi=(85, 120)),
                 dict(taglio=conca((0.50, 2.45, 0.45), (0.58, 0.05, 0.82), 0.36, 0.46, 0.34, 14, storto=G), tempo=4, verso=52, quanto=1.60), dict(taglio=conca((0.52, 1.44, 0.50), (0.55, -0.05, 0.83), 0.34, 0.42, 0.34, 15, storto=G, sotto=3.0), tempo=4, verso=24, quanto=1.72)],
        aggiunte=[dict(forma=unisci6(a, nocca, d), tempo=1, verso=14, quanto=1.70, gradi=(-20, 60)), dict(forma=b, tempo=1, verso=105, quanto=1.75, gradi=(-25, 25)), dict(forma=c, tempo=1, verso=-125, quanto=1.70, gradi=(-25, 25)), dict(forma=e, tempo=1, verso=-18, quanto=2.0, gradi=(60, 110)),
                  dict(forma=m, tempo=1, verso=62, quanto=2.0, gradi=(0, 180)),
                  dict(forma=unisci6(lastra, coccio(tornito(ciotola, 14, (0.20, 0.10, 1.86))), coccio(tornito([(r * 0.8, h * 0.9) for r, h in ciotola], 14, (0.66, 0.10, 1.80)))), poggia=True), dict(forma=coccio(tornito([(r * 0.9, h) for r, h in ciotola], 14, (-0.62, 0.13, 1.95), giro(0, 118) @ giro(2, 20))), poggia=True)],
        cuore=cristalli([((0.02, 2.02, 0.05), (0.05, 1, 0.06), 0.84, 0.19, 5), ((0.12, 1.66, 0.14), (0.34, 1, 0.22), 0.46, 0.13, 2), ((-0.12, 2.38, 0.05), (-0.30, 1, 0.10), 0.44, 0.115, 2), ((0.08, 2.60, -0.03), (0.26, 1, -0.14), 0.32, 0.085, 1), ((-0.08, 1.45, 0.02), (-0.4, 1, -0.1), 0.28, 0.08, 1)], 21), centro=(0.0, 2.05, 0.05),
        fonti=[(0.0, y, 0.06, 0.125) for y in np.linspace(1.35, 2.75, 8)] + [tuple(LUPO_O + LUPO_GIRO @ V(0, -.034, .105) * LUPO_K) + (0.11,), tuple(LUPO_O + LUPO_GIRO @ V(0, -.040, .165) * LUPO_K) + (0.05,)], luce=(0.0, 2.1, 0.72), carte=carte)


# ------------------------------------------------------------------ il cuore
# colonne di basalto che salgono dal fondo e si chiudono come costole attorno a un cuore di cristallo. Una riga per costola: da che parte sta (gradi), quanto è alta, il raggio, quanto sta
# larga, come è girato l'esagono, da che parte è spezzata, di quanto piega di lato arrivando in cima. Grosse e sottili si alternano; la più alta è la più storta; una era già rotta
COSTOLE = [dict(zip(("g", "alta", "r", "largo", "gira", "taglio", "piega"), q)) for q in (
    (40, 4.75, .165, 1.00, 10, 60, 0.12), (79, 5.75, .255, 1.03, 35, -20, -0.18), (118, 5.00, .145, 1.00, 0, 40, 0.24), (152, 6.00, .225, 0.98, 22, 0, -0.14),
    (184, 6.95, .335, 0.92, 15, 0, 0.66), (217, 5.45, .150, 0.98, 40, 0, -0.26), (250, 2.45, .285, 1.02, 5, 35, 0.0), (287, 5.90, .185, 1.03, 28, 0, 0.16), (322, 4.05, .235, 1.00, 50, 0, -0.10))]
CADUTA = (((-1.60, 0.42, 0.62), (-1.98, 0.20, -0.42), .235), ((-1.92, 0.16, -0.62), (-1.52, 0.02, -1.52), .210))      # quello che manca alla costola rotta: due rocchi, per terra da tanto tempo
_CQ = (-0.8, 0.0, 1.0, 2.1, 3.2, 4.2, 5.0, 5.7, 6.4, 7.2)
_CR = (0.80, 0.80, 0.88, 1.09, 1.30, 1.25, 0.99, 0.64, 0.24, 0.06)


def _in_costola(p, c):
    """Le coordinate di una costola: in fuori, di lato, metri lungo la curva."""
    g = np.radians(c["g"]); y = p[:, 1]; rho = p[:, 0] * np.sin(g) + p[:, 2] * np.cos(g); w = p[:, 0] * np.cos(g) - p[:, 2] * np.sin(g); R = lungo(y, _CQ, _CR) * c["largo"]; k = (lungo(y + 0.06, _CQ, _CR) - lungo(y - 0.06, _CQ, _CR)) * c["largo"] / 0.12
    s = np.clip(y / c["alta"], 0, 1.1); w = w - c["piega"] * (s * s + (0.30 * np.sin(6.283 * s) if abs(c["piega"]) > 0.4 else 0.0)); cs = 1 / np.hypot(1, k); return (rho - R) * cs, w, y * 1.05 + (rho - R) * k * cs


def _esagono(u, w, r, tondo=0.018):
    d = None
    for k in range(3):
        s, c = np.sin(np.pi * k / 3), np.cos(np.pi * k / 3); q = np.abs(u * c + w * s) - r; d = q if d is None else -fondi(-d, -q, tondo)
    return d


def _costola(p, c, seme):
    """Una colonna di basalto: esagonale, a rocchi un po' scostati l'uno dall'altro, che si piega in dentro come una costola; in cima è rotta."""
    u, w, h = _in_costola(p, c); caso = np.random.default_rng(seme); lunghi = caso.uniform(0.85, 1.75, 16); quote = np.concatenate([[-0.9], -0.9 + np.cumsum(lunghi)]); alta = c["alta"] * 1.05
    i = np.clip(np.searchsorted(quote, h) - 1, 0, 14); da = h - quote[i]; a = quote[i + 1] - h; giunto = np.minimum(da, a)
    spo = caso.uniform(-1, 1, (17, 3)); misto = lambda k: spo[i, k] + (np.where(da < a, (spo[np.maximum(i - 1, 0), k] - spo[i, k]) * 0.5 * liscio(0.03, 0, da), (spo[i + 1, k] - spo[i, k]) * 0.5 * liscio(0.03, 0, a)))
    u = u - 0.030 * misto(0); w = w - 0.030 * misto(1); g = np.radians(c["gira"] + 7 * misto(2)); u, w = u * np.cos(g) + w * np.sin(g), w * np.cos(g) - u * np.sin(g); r = c["r"] * lungo(np.clip(h / alta, -0.2, 1.1), (-0.2, 0.3, 0.6, 0.85, 1.0, 1.1), (1.22, 1.12, 1.0, 0.76, 0.46, 0.34))
    d = _esagono(u, w, r, 0.012) + 0.026 * np.exp(-(giunto / 0.022) ** 2) + 0.060 * scheggiata(p, (0.20, 0.34, 0.20), seme, 0.45, 0.4) * liscio(0.62, 0.80, rumore(p, 1.5, seme) + 0.30 * np.exp(-(giunto / 0.12) ** 2)) - 0.004
    t = np.radians(c["taglio"]); return np.maximum(d, (h - alta - 1.9 * (u * np.sin(t) + w * np.cos(t)) + 0.25 * (rumore(p, 3.4, seme + 2) - 0.5) + 0.08 * scheggiata(p, (0.16, 0.16, 0.16), seme + 3, 0.5)) * 0.45)


def _rocchio(p, a, b, r, seme):
    """Un pezzo di colonna a sei facce, coi capi spezzati."""
    a, b = V(*a), V(*b); l = np.linalg.norm(b - a); w = (p - (a + b) / 2) @ verso_y(b - a, 40 * seme); return np.maximum(_esagono(w[:, 0], w[:, 2], r, 0.012) + 0.05 * scheggiata(p, (0.22, 0.22, 0.22), seme, 0.45, 0.4) * liscio(0.55, 0.75, rumore(p, 1.6, seme)), (np.abs(w[:, 1] + 0.25 * w[:, 0]) - l / 2 + 0.22 * (rumore(p, 3.0, seme + 1) - 0.5)) * 0.85)


def _basalto_basso(p, seme=3, s=0.60):
    """Il selciato di colonne tronche che il cuore ha spinto su: esagoni uno accanto all'altro, ognuno alto a modo suo, sempre più bassi e storti andando in fuori."""
    def qui(p):
        x, y, z = p.T; b = s * np.sqrt(3); vicini = [(k * s, 0.0) for k in (0, 1, -1)] + [(i * s / 2, j * b / 2) for i in (1, -1) for j in (1, -1)]
        i, j = np.round(x / s), np.round(z / b); ax, az = i * s, j * b; i2, j2 = np.round(x / s - 0.5), np.round(z / b - 0.5); bx, bz = (i2 + 0.5) * s, (j2 + 0.5) * b; primo = np.hypot(x - ax, z - az) < np.hypot(x - bx, z - bz); cx, cz = np.where(primo, ax, bx), np.where(primo, az, bz); d = np.full(len(p), 9.0)
        for ox, oz in vicini:
            qx, qz = cx + ox, cz + oz; n = np.round(qx * 20) * 157.31 + np.round(qz * 20) * 71.17 + seme * 13.7; a = np.modf(np.abs(np.sin(n) * 43758.5453))[0]; e = np.modf(np.abs(np.sin(n * 1.7 + 3.0) * 24634.6345))[0]; rho = np.hypot(qx, qz) + 1e-6
            alto = lungo(rho, (0.0, 0.55, 0.9, 1.2, 1.5, 1.8, 2.3), (1.05, 0.96, 0.66, 0.30, 0.02, -0.35, -0.9)) + 0.36 * (a - 0.5) - 0.16 * liscio(0.8, 0.95, qz / rho) * (rho > 0.5); storto = liscio(0.7, 1.6, rho)
            dx, dz = x - qx - storto * (0.18 + 0.20 * e) * (y - alto) * qx / rho, z - qz - storto * (0.18 + 0.20 * e) * (y - alto) * qz / rho; esa = _esagono(dx, dz, s / 2 - 0.012, 0.012); piano_ = y - alto + storto * 0.32 * (dx * qx + dz * qz) / rho - 0.25 * (dx * dx + dz * dz) + 0.05 * (a - 0.5) * dx / 0.2
            d = np.minimum(d, -fondi(-esa, -piano_, 0.02))
        return d + 0.040 * scheggiata(p, (0.32, 0.32, 0.32), seme + 5, 0.45, 0.5) * liscio(0.52, 0.70, rumore(p, 1.6, seme + 6)) - 0.006
    return solo(p, (p[:, 1] < 1.45) & (np.hypot(p[:, 0], p[:, 2]) < 2.1), qui, np.maximum(np.maximum(p[:, 1] - 1.30, np.hypot(p[:, 0], p[:, 2]) - 1.95), 0.1))


# la terracotta: le braccia (gomito, polso, dove vanno le dita, da che parte guarda il dorso, quanto è grande, dita rotte) e i volti (dove, da che parte guardano, quanto pendono, umore, altezza, taglio)
BRACCIA_COTTE = (((-0.26, 0.15, 1.42), (-0.17, 1.08, 1.20), (0.18, 1, -0.42), (-0.2, 0.35, 1.0), 0.37, ((3, 0.50),)), ((1.36, 0.05, 0.62), (1.24, 0.86, 0.50), (-0.35, 1, -0.10), (1.0, 0.2, 0.55), 0.33, ((1, 0.62), (2, 0.40))),
                 ((-0.95, 0.10, -1.20), (-0.98, 0.66, -1.12), (0.10, 1, 0.35), (-0.6, 0.2, -1.0), 0.33, ((0, 0.45),)))
VOLTI_COTTI = (((-1.02, 0.52, 0.98), (-0.55, 0.42, 0.75), 24, "urlo", 0.86, None), ((0.70, 0.36, 1.34), (0.42, 0.72, 0.80), -38, "pianto", 0.80, (0.8, 0.35, 0.0)), ((0.66, 0.50, -1.30), (0.40, 0.40, -0.85), 16, "urlo", 0.82, (-0.9, 0.2, 0.0)))


def _cotto(p):
    from capo_generale import _faccia
    d = np.full(len(p), 9.0)
    for q in BRACCIA_COTTE:
        d = np.minimum(d, braccio(p, *q))
    for c, guarda, pende_, umore, alto, taglio in VOLTI_COTTI:
        Z = _verso(V(*guarda)); X = _verso(np.cross(V(0, 1, 0), Z)); Y = np.cross(Z, X); g = np.radians(pende_); X, Y = X * np.cos(g) + Y * np.sin(g), Y * np.cos(g) - X * np.sin(g); M = np.stack([X, Y, Z], 1)
        def volto(q, c=c, umore=umore, alto=alto, taglio=taglio, M=M):
            w = (q - V(*c)) @ M / alto; e, buchi = _faccia(w, umore); e = np.maximum(e, -buchi)
            return (e if taglio is None else np.maximum(e, w @ _verso(V(*taglio)) - 0.10 + 0.16 * (rumore(q, 5.0, 8) - 0.5))) * alto
        l = np.linalg.norm(p - V(*c), axis=1); d = np.minimum(d, solo(p, l < 0.62 * alto + 0.2, volto, np.maximum(l - 0.62 * alto, 0.12)))
    return d


def abisso_pietra(p):
    d = _basalto_basso(p); y = p[:, 1]
    for k, c in enumerate(COSTOLE):
        u, w, h = _in_costola(p, c); fuori = np.maximum(np.hypot(u, w) - c["r"] * 1.30, h - c["alta"] * 1.05 - 0.5); d = np.minimum(d, solo(p, fuori < 0.16, lambda x: _costola(x, c, 5 + 11 * k), np.maximum(fuori, 0.10)))
    for k, (a, b, r) in enumerate(CADUTA):
        c = (V(*a) + V(*b)) / 2; l = np.linalg.norm(p - c, axis=1) - np.linalg.norm(V(*b) - V(*a)) / 2 - r; d = np.minimum(d, solo(p, l < 0.14, lambda x: _rocchio(x, a, b, r, 17 + k), np.maximum(l, 0.10)))
    return d


def abisso(p):
    return materie(np.maximum(abisso_pietra(p), -p[:, 1] - 0.7), (np.maximum(massi(p, 23, 0.9, 1.62, 5, 0.34, 4), -p[:, 1] - 0.7), "rupe"), (np.maximum(_cotto(p), -p[:, 1] - 0.6), "coccio"))


ABISSO_SCATOLA = ((-2.4, -0.75, -2.3), (2.3, 7.4, 2.3))


def _abisso():
    pietra = lambda p: (np.maximum(np.minimum(abisso_pietra(p), _cotto(p)), -p[:, 1] - 0.7), None); capo = lambda g, r, y: V(np.sin(np.radians(g)) * r, y, np.cos(np.radians(g)) * r)
    # le lance: entrano fra una costola e l'altra, e la punta è nel cuore; una catena le tiene legate tutte insieme
    lance = [(59, 2.60, 4.15, (0.16, 3.10, 0.06)), (135, 2.50, 4.85, (0.12, 3.25, -0.12)), (200, 2.65, 3.35, (-0.02, 2.95, -0.16)), (233, 2.35, 5.25, (-0.14, 3.35, -0.08)), (304, 2.65, 3.70, (-0.18, 3.00, 0.08)), (-12, 1.75, 5.55, (-0.05, 3.35, 0.12))]
    pezzi = [dict(forma=lancia_ferro(capo(g, r, y), q, 0.034, f=pietra), tempo=1, verso=g, quanto=2.05 + 0.12 * (k % 3), gradi=(60, 125)) for k, (g, r, y, q) in enumerate(lance)]
    su = lambda k, t: V(*capo(*lance[k][:3])) * (1 - t) + V(*lance[k][3]) * t; giro_ = lambda g, r: (np.sin(np.radians(g)) * r, np.cos(np.radians(g)) * r)
    for a, b, fr, passa, seme in ((0, 1, 0.55, ((0.5, *giro_(97, 1.85)),), 1), (1, 3, 0.75, ((0.35, *giro_(168, 1.88)), (0.65, *giro_(200, 1.90))), 2), (3, 4, 0.40, ((0.5, *giro_(268, 1.90)),), 3), (4, 0, 0.62, ((0.5, *giro_(0, 1.80)),), 4)):
        pezzi.append(dict(forma=catena_vera(pende(su(a, 0.11), su(b, 0.11), fr, 11, passa), 0.086, 0.0245, pietra, seme, 7, 3), tempo=1, verso=(lance[a][0] + (lance[b][0] - lance[a][0]) / 2) if b else 2, quanto=1.95, gradi=(-15, 15)))
    dentro = lambda k: (lambda p: 1.75 * COSTOLE[k]["r"] - np.hypot(*_in_costola(p, COSTOLE[k])[:2]))
    def di_costola(k, y, seme, storto=0.30):
        g = np.radians(COSTOLE[k]["g"]); R = float(lungo(np.array([y]), _CQ, _CR)[0]); s, v = piano_rotto((np.sin(g) * R, y, np.cos(g) * R), (np.sin(seme) * storto, 1, np.cos(seme) * storto), seme, 0.20); solo_ = dentro(k); return (lambda p: np.minimum(s(p), solo_(p))), v, s
    def conta(p):
        cotto = liscio(0.10, 0.0, _cotto(p)); r = np.hypot(p[:, 0], p[:, 2]); return (0.8 + 5.0 * cotto) * (1 - 0.55 * liscio(1.0, 0.7, p[:, 1]) * (1 - cotto)) * (0.03 + 0.97 * liscio(-0.20, 0.02, p[:, 1])) * np.where((p[:, 1] < 0.9) & (r < 0.62), 0.25, 1.0)
    return dict(
        f=abisso, scatola=ABISSO_SCATOLA, passo=0.022, triangoli=12500, terra=lambda p: (np.minimum(np.minimum(_basalto_basso(p), massi(p, 23, 0.9, 1.62, 5, 0.34, 4)), _cotto(p)), None), altezza=6.9, importa=conta,
        rotture=[dict(taglio=di_costola(8, 1.55, 21), tempo=2, verso=-30, quanto=1.95, gradi=(70, 100)), dict(taglio=di_costola(7, 2.85, 22), tempo=2, verso=-80, quanto=2.05, gradi=(75, 105)),
                 dict(taglio=piano_rotto((0, 4.75, 0.0), (0.10, 1, 0.14), 23), tempo=3, sospeso=0.45, verso=172, quanto=2.0, gradi=(80, 120)),
                 dict(taglio=di_costola(0, 1.40, 24), tempo=4, verso=34, quanto=1.95, gradi=(70, 100)), dict(taglio=di_costola(1, 2.60, 25), tempo=4, verso=84, quanto=2.05, gradi=(75, 105))],
        aggiunte=pezzi, carte=[],
        cuore=cristalli([((-0.15, 3.12, 0.02), (0.42, 1, 0.05), 0.60, 0.35, 5), ((0.23, 3.20, -0.02), (-0.50, 1, 0.10), 0.50, 0.29, 4), ((0.03, 2.66, 0.04), (-0.12, 1, 0.0), 0.52, 0.24, 3), ((-0.07, 3.74, -0.04), (-0.20, 1, -0.1), 0.30, 0.11, 1), ((0.18, 3.76, 0.02), (0.35, 1, 0.1), 0.27, 0.10, 1), ((0.02, 3.70, 0.16), (0.05, 1, 0.5), 0.20, 0.07, 1)], 43), centro=(0.0, 3.05, 0.02),
        fonti=[(x, y, z, 0.18) for x, y, z in ((-0.17, 3.38, 0.05), (0.20, 3.42, 0.0), (0.0, 3.08, 0.14), (0.0, 3.08, -0.16), (-0.09, 2.74, 0.02), (0.11, 2.74, 0.02), (0.02, 2.38, 0.05))], luce=(0.0, 3.0, 1.0))
