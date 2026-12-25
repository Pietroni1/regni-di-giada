"""Il Custode della Serra (`serra_1`), élite del Giardino della Luna Sommersa: guarda lo Scrigno dei Fiori di Vetro.

È il giardiniere di porcellana di una serra che non c'è più. Si è rotto tante volte, e tante volte l'hanno rimesso insieme con l'oro; dove i cocci mancano è cresciuto il
glicine, ed è lui che lo tiene in piedi (la vita è un fascio di radici intrecciate, dalla spalla spezzata esce il ramo in fiore). Per testa ha l'ultima campana di vetro
della serra, col pomo d'oro, e dentro l'ultimo fiore vivo, che fa luce. Sulla schiena porta quello che ha salvato: una serra piccola, coi vetri accesi e i vasetti.
Addosso ha solo cose sue: scodelle rovesciate per spallacci e ginocchi, un grembiule con le cesoie nella tasca, l'annaffiatoio al fianco, e per piedi gli sgabelli di
legno intagliato su cui stavano i vasi. L'arma è uno svettatoio: due lame di vetro aperte a cesoia in cima a una canna di bambù.

Materiali: 0 porcellana, 1 stoffa indaco, 2 i vetri accesi della serra, 3 legno, radici e ferro scuro, 4 oro, 5 foglie, 6 glicine, 7 il fiore, 8 il vuoto con la luce.
Parti (il materiale le usa per sapere che cosa dipingere): 0 busto, 1 braccio, 2 coscia, 3 fianchi, 4 avambraccio, 5 testa, 6 mani, 7 stinco, 10 piede, 11 la serra sulla
schiena, 12 il ramo, 13 vita e collo, 9 l'arma. Il vetro della campana lo mette capi.gd.
"""
from cavi_forme import *
from cavi_argilla import _lungo_stinco

ZC = -0.024
# il vaso del petto: altezze e mezzi assi
YB = np.array([1.460, 1.500, 1.560, 1.650, 1.740, 1.820, 1.880, 1.935, 1.985])
XB = np.array([0.190, 0.204, 0.234, 0.280, 0.312, 0.318, 0.290, 0.216, 0.130])
ZB = np.array([0.160, 0.174, 0.198, 0.228, 0.248, 0.248, 0.222, 0.168, 0.114])
SQUARCIO = V(0.118, 1.634, 0.182)          # il buco sul petto, a sinistra, da cui esce il tralcio
# la campana e il fiore: gli stessi numeri stanno in capi.gd (il vetro) e in capo_serra.gdshader (il fiore)
CAMPANA, VETRO = (0.0, -0.012), (0.190, 2.352, 0.186)          # x e z del suo asse; raggio, fin dove sale dritta, quanto è alta la cupola
FIORE, PIEGA = V(0.0, 2.326, 0.008), 38.0  # il centro del fiore, e di quanti gradi si china verso chi guarda


# ------------------------------------------------------------------ attrezzi
def _terna(verso, su):
    """Tre assi: lungo `verso`, di traverso, e il più vicino a `su`."""
    t = V(*verso); t = t / np.linalg.norm(t); n = V(*su) - t * (V(*su) @ t); n = n / np.linalg.norm(n); return t, np.cross(n, t), n


def _presso(p, c, r, f, margine=0.036):
    """`f` calcolata solo vicino a c (la forma sta tutta entro r): foglie e fiori sono tanti e piccoli, la griglia è grande."""
    esce = np.linalg.norm(p - V(*c), axis=1) - r; m = esce < margine
    if m.any():
        esce[m] = f(p[m])
    return esce


def _foglia(p, da, verso, su, lungo, largo, sp=0.0120, arco=0.22):
    """Una foglia a mandorla, piegata a barchetta lungo la nervatura, che ricade verso la punta."""
    t, b, n = _terna(verso, su); da = V(*da)
    def f(q):
        w = q - da; u, v = w @ t / lungo, w @ b; c = np.clip(u, 0, 1); mezza = largo * 0.5 * np.sin(np.pi * c ** 0.78) ** 0.80 + 0.003
        k = w @ n + arco * lungo * c * c - 0.30 * np.abs(v); return np.maximum(np.maximum(np.abs(k) - sp * (0.55 + 0.45 * np.sin(np.pi * c) ** 0.5), (np.abs(v) - mezza) * 0.85), np.maximum(-u, u - 1.0) * lungo)
    return _presso(p, da + t * lungo * 0.5 - n * arco * lungo * 0.3, lungo * 0.56 + 0.02, f)


def _foglie(s, quali, k=0.004):
    """Un ciuffo: [(da, verso, su, lungo, largo), …]."""
    for da, verso, su, lungo, largo in quali:
        s.piu(_foglia(s.p, da, verso, su, lungo, largo), k, 5)


def _grappolo(p, cima, lungo, r, fase=0.0, verso=(0, -1, 0)):
    """Un grappolo di glicine: file sfalsate di fiorellini, grossi in alto e piccoli in punta."""
    t, b, n = _terna(verso, (0.1, 0.0, 1.0)); cima = V(*cima); h = 0.0290
    def f(q):
        w = q - cima; giu, u, v = w @ t, w @ b, w @ n; ro, an = np.hypot(u, v), np.arctan2(u, v) + fase; fila = np.clip(np.round(giu / h), 0, np.floor(lungo / h)); k = fila * h / lungo
        R = r * np.interp(k, [0, 0.10, 0.28, 0.65, 1.0], [0.42, 0.86, 1.0, 0.62, 0.14]); g = an * 6 / (2 * np.pi) + 0.5 * (fila % 2); g = (g - np.round(g)) * (2 * np.pi / 6) * R
        fiori = np.sqrt(g * g + (giu - fila * h) ** 2 + (ro - R) ** 2) - (0.0125 + 0.0065 * R / r); return np.minimum(fiori, np.maximum(ro - R * 0.95, np.maximum(-giu, giu - lungo)))
    return _presso(p, cima + t * lungo * 0.5, lungo * 0.5 + r + 0.022, f)


def _intreccio(punti, raggi, capi=2, giri=2.0, largo=0.72, n=5, fase=0.0):
    """Le strade dei tralci che si avvolgono uno sull'altro lungo una curva: [(punti, raggi), …], da dare a `catena`."""
    q, r = curva(punti, raggi, n); q, r = np.array(q), np.array(r); t = np.gradient(q, axis=0); t = t / np.linalg.norm(t, axis=1)[:, None]; u = np.cross(t[0], V(0.31, 0.95, 0.17)); assi = []
    for i in range(len(q)):
        u = u - t[i] * (u @ t[i]); u = u / np.linalg.norm(u); assi.append((u, np.cross(t[i], u)))
    esce = []
    for c in range(capi):
        f = fase + 2 * np.pi * (c / capi + giri * np.linspace(0, 1, len(q))); esce.append(([tuple(q[i] + r[i] * largo * (np.cos(f[i]) * assi[i][0] + np.sin(f[i]) * assi[i][1])) for i in range(len(q))], list(r * (0.80 if capi == 2 else 0.66))))
    return esce


def _tralcio(s, punti, raggi, capi=2, giri=2.0, k=0.004, fase=0.0, n=5):
    """Un ramo di glicine: due o tre fusti attorcigliati."""
    P = np.array(punti); c = (P.min(0) + P.max(0)) / 2; r = np.linalg.norm(P - c, axis=1).max() + max(raggi) * 2.2 + 0.01
    for q, rr in _intreccio(punti, raggi, capi, giri, fase=fase, n=n):
        s.piu(_presso(s.p, c, r, lambda w: catena(w, q, rr, 0.002)), k, 3)


def _vaso(p):
    y = p[:, 1]; return ovale(p, (0, ZC), np.interp(y, YB, XB), np.interp(y, YB, ZB))


def _pulito(s, *rovina):
    """La porcellana non fa fuliggine: di quella che `Coccio.fine` mette attorno alle bocche resta metà, quel tanto che lascia trasparire il chiarore del fiore."""
    d, e = s.fine(*rovina); e['fuliggine'] = 0.55 * e['fuliggine']; return d, e


def _nube(a):
    """Dove finisce il bavero a nuvole, tutt'attorno: quattro lobi (la stessa riga è in capo_serra.gdshader)."""
    return 1.884 - 0.066 * np.abs(np.cos(2.0 * a)) ** 0.55


# ------------------------------------------------------------------ il corpo
def busto_serra(p, st):
    """Un vaso dalle spalle larghe, col bavero a nuvole e le cinghie della serra. A sinistra due buchi con l'orlo indorato: uno sul petto, uno in cima alla spalla."""
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z - ZC); corpo = _vaso(p); bocca = 1.500 + 0.034 * np.clip(1 - (x / 0.19) ** 2, 0, 1)
    s.piu(np.maximum(corpo, np.maximum(bocca - y, y - 1.988))); s.piu(np.maximum(np.abs(corpo - 0.004) - 0.0135, np.abs(y - bocca - 0.011) - 0.0125), 0.003, 4)
    nube = _nube(a); s.piu(np.maximum(corpo - 0.012, np.maximum(nube - y, y - 1.990)), 0.002, 0); s.piu(np.maximum(np.hypot(corpo - 0.011, (y - nube) * 0.85) - 0.0105, y - 1.95), 0.002, 4)
    # le cinghie: vanno sopra le spalle e girano sotto le braccia
    xs = 0.146 + 0.150 * liscio(1.90, 1.50, y) ** 1.3; cinghia = np.maximum(np.abs(np.abs(x) - xs) - 0.0215, np.abs(corpo - 0.010) - 0.0135); s.piu(np.maximum(cinghia, np.maximum(1.545 - y, y - 1.974)), 0.003, 1)
    for l in (1, -1):                                          # le fibbie
        c = V(l * 0.170, 1.800, 0.0); c[2] = ZC + 0.248 * np.sqrt(1 - (c[0] / 0.318) ** 2) + 0.022; w = (p - c) @ giro(1, l * 34); s.piu(np.maximum(scatola(w, (0, 0, 0), (0.0330, 0.0270, 0.0110), 0.006), -scatola(w, (0, 0, 0), (0.0175, 0.0125, 0.05), 0.004)), 0.002, 4)
    # il collo del vaso, con l'orlo d'oro
    s.piu(np.maximum(np.abs(np.hypot(x, (z + 0.036) * 1.04) - 0.116 - 0.30 * np.clip(y - 1.965, 0, 1)) - 0.012, np.maximum(1.935 - y, y - 2.016)), 0.010); s.piu(anello(p * V(1, 1, 1.04) - V(0, 0, -0.0374), (0, 2.016, 0), 1, 0.132, 0.0110), 0.003, 4)
    # il buco sul petto e quello della spalla
    g = giro(1, 32); o = (p - SQUARCIO) @ g; via = squarcio(o[:, :2] * V(1.0, 1.0), 23, 0.050, 0.104, 11) - 0.008 * (rumore(p, 40.0, 78) - 0.5); s.piu(np.maximum(np.abs(via) - 0.0065, np.maximum(np.abs(corpo) - 0.0125, -o[:, 2] - 0.09)), 0.002, 4)
    w = p - V(0.262, 1.925, -0.050); t, b, n = _terna((0.80, -0.60, 0.0), (0.55, 0.80, 0.24)); spalla = squarcio(np.stack([w @ t, w @ b], 1), 31, 0.052, 0.092, 9)
    s.scava(np.maximum(corpo + 0.020, y - 1.80)); s.scava(np.maximum(via, -o[:, 2] - 0.10)); s.scava(np.maximum(spalla, -(w @ n) - 0.07))
    s.scava(np.maximum(np.linalg.norm(specchia(p) - V(0.312, 1.886, -0.086), axis=1) - 0.092, 0.226 - np.abs(x))); s.scava(np.maximum(np.hypot(x, z + 0.040) - 0.100, 1.90 - y))
    return _pulito(s, 0.0014, 611 + st['seme'], 14.0)


def vita_serra(p, st):
    """Fra il petto e i fianchi la porcellana non c'è più: ci sono le radici, in due versi, e in mezzo la luce."""
    s = Coccio(p); x, y, z = p.T; zc = -0.022; a = np.arctan2(x, z - zc); h = y - 1.440; e = ovale(p, (0, zc), 0.140 + 0.9 * h * h, 0.112 + 0.9 * h * h)
    for verso, n, r, g, f0 in ((1, 6, 0.0300, 5.0, 0.0), (-1, 5, 0.0200, 3.6, 0.3)):
        f = (a - verso * g * h) * n / (2 * np.pi) + f0; f = (f - np.round(f)) * 2 * np.pi / n * 0.140 / np.hypot(1, g * 0.14); s.piu(np.maximum(np.hypot(f, e - (0.006 if verso < 0 else 0)) - r - 0.0025 * np.cos((y + 0.4 * f) * 150 + a * 3), fra(p, 1.325, 1.610)), 0.005, 3)
    d, u = s.fine(0.002, 621 + st['seme'], 16.0); cuore = np.maximum(ovale(p, (0, zc), 0.112, 0.084), fra(p, 1.340, 1.590)); q = cuore < d; u['brace'] = np.where(q, 1.0, u['brace']); return np.minimum(d, cuore), u


def _annaffiatoio(p, s, c):
    """L'annaffiatoio di rame: la pancia, il manico ad arco, il becco lungo con la rosetta."""
    c = V(*c); w = p - c; x, y, z = w.T; ro = np.hypot(x, z)
    s.piu(np.maximum(ro - np.interp(y, [-0.060, 0.0, 0.050], [0.062, 0.056, 0.046]), np.abs(y) - 0.056), 0.0, 4)
    for h, r in ((-0.052, 0.064), (0.050, 0.049), (0.012, 0.057)):
        s.piu(np.maximum(np.abs(ro - r) - 0.0090, np.abs(y - h) - 0.0085), 0.002, 4)
    s.piu(catena(w, *curva([(0.0, 0.048, -0.040), (0.0, 0.100, -0.020), (0.0, 0.104, 0.030), (0.0, 0.052, 0.040)], [0.0095, 0.0105, 0.0105, 0.0095]), 0.002), 0.004, 4)
    s.piu(catena(w, *curva([(0.0, -0.030, 0.040), (-0.006, 0.004, 0.100), (-0.012, 0.062, 0.146), (-0.018, 0.090, 0.172)], [0.0200, 0.0150, 0.0120, 0.0125]), 0.002), 0.006, 4)
    t, b, n = _terna((-0.10, 0.62, 0.78), (0, 1, 0)); q = w - V(-0.021, 0.102, 0.186); k = q @ t; r = np.hypot(q @ b, q @ n); s.piu(np.maximum(r - 0.020 - 0.5 * np.clip(k + 0.016, 0, 0.03), np.abs(k) - 0.0155), 0.002, 4)


def bacino_serra(p, st):
    """I fianchi: una conca di porcellana, la fascia col nodo, il grembiule con la tasca degli attrezzi, l'annaffiatoio."""
    s = Coccio(p); x, y, z = p.T; zc = -0.036; h = [1.130, 1.180, 1.260, 1.330, 1.385]
    corpo = ovale(p, (0, zc), np.interp(y, h, [0.150, 0.204, 0.246, 0.250, 0.232]), np.interp(y, h, [0.120, 0.166, 0.200, 0.204, 0.186])); fuori, vuoto = tappi(corpo, y, 1.150, 1.392, 0.0, 0.10); s.piu(fuori)
    for hh, g, l in ((1.334, 3.5, 0.0370), (1.292, -4.0, 0.0290)):          # due giri di fascia, uno di sbieco sull'altro
        w = (p - V(0, hh, zc)) @ giro(2, g); s.piu(np.maximum(np.abs(ovale(w, (0, 0), 0.256, 0.210)) - 0.0150 - 0.0026 * np.cos(w[:, 1] * 210), np.abs(w[:, 1]) - l), 0.004, 1)
    w = (p - V(0, 1.338, zc)) @ giro(2, 3.5); s.piu(np.hypot(ovale(w, (0, 0), 0.271, 0.225), w[:, 1]) - 0.0105 - 0.0024 * np.cos(np.arctan2(w[:, 0], w[:, 2]) * 46 + w[:, 1] * 260), 0.002, 4)          # il cordone
    # il nodo sul fianco sinistro, con le due code
    c = V(0.196, 1.318, 0.118); s.piu(ellissoide(p, c, (0.040, 0.034, 0.030)), 0.008, 1)
    for dx, l, gr in ((0.018, 0.27, 7), (-0.022, 0.20, -6)):
        q = (p - c) @ giro(1, 52) @ giro(2, gr); k = np.clip(-q[:, 1] / l, 0, 1); s.piu(np.maximum(np.maximum(np.abs(q[:, 0] - dx) - 0.022 - 0.016 * k, np.abs(q[:, 2] - 0.012 - 0.030 * k - 0.006 * np.cos(q[:, 0] * 120 + 3 * k)) - 0.0110), np.maximum(-l - 0.02 * np.abs(q[:, 0] - dx) / 0.03 - q[:, 1], q[:, 1])), 0.004, 1)
    # il grembiule
    t = np.clip((1.290 - y) / 0.36, 0, 1.3); fronte = zc + 0.232 * np.sqrt(np.clip(1 - (x / 0.290) ** 2, 0.05, 1)) + 0.085 * t; pieghe = 0.0085 * t * np.cos(x * 44 + 0.7); piano = (z - fronte - pieghe) * 0.94; mezza = 0.116 + 0.036 * t; orlo = 0.925 + 0.010 * np.cos(x * 44 + 0.7)
    s.piu(np.maximum(np.maximum(np.abs(piano) - 0.0115, np.abs(x) - mezza), np.maximum(orlo - y, y - 1.300)), 0.003, 1); s.piu(np.maximum(np.maximum(np.abs(piano - 0.003) - 0.0125, np.abs(y - orlo - 0.012) - 0.0125), np.abs(x) - mezza), 0.002, 4)
    tasca = np.maximum(np.abs(x) - 0.090, np.abs(y - 1.075) - 0.062); s.piu(np.maximum(np.abs(piano - 0.016) - 0.0130, tasca), 0.004, 1); s.piu(np.maximum(np.maximum(np.abs(piano - 0.020) - 0.0135, np.abs(y - 1.134) - 0.0100), np.abs(x) - 0.092), 0.002, 4)
    # nella tasca: le cesoie coi due anelli, la paletta, un germoglio
    zt = zc + 0.232 + 0.085 * 0.42 + 0.018; u = p - V(-0.004, 1.196, zt)
    for l in (1, -1):
        s.piu(anello(u @ giro(2, l * 12), (l * 0.030, 0.012, 0.004), 2, 0.0245, 0.0095), 0.002, 4); s.piu(capsula(u, V(l * 0.020, -0.014, 0.004), V(-l * 0.010, -0.085, 0.0), 0.0115, 0.0125), 0.004, 3)
    s.piu(capsula(p, V(-0.066, 1.110, zt - 0.006), V(-0.080, 1.222, zt + 0.006), 0.0130, 0.0150), 0.002, 3); s.piu(ellissoide(p, (-0.081, 1.232, zt + 0.007), (0.0180, 0.0140, 0.0180)), 0.002, 4)
    _foglie(s, (((0.058, 1.120, zt - 0.006), (0.35, 1.0, 0.25), (0, 0.2, 1), 0.115, 0.050), ((0.066, 1.125, zt - 0.004), (0.95, 0.62, 0.35), (0, 0.4, 1), 0.085, 0.042)))
    s.piu(catena(p, *curva([(-0.236, 1.312, 0.060), (-0.292, 1.292, 0.046), (-0.318, 1.262, 0.036)], [0.0130, 0.0120, 0.0120]), 0.002), 0.003, 1); _annaffiatoio(p, s, (-0.322, 1.156, 0.034))
    s.scava(vuoto)
    return _pulito(s, 0.0012, 631 + st['seme'], 14.0)


def _petalo(p, s, b, alto, basso, largo, fuori, mat, orlo=True, piatto=2.0):
    """Una falda a petalo di loto che pende dai fianchi: larga in basso, con la punta che si apre. `b`: a che angolo, `fuori`: quanto sta scostata."""
    n = V(np.sin(b), 0, np.cos(b)); t = V(np.cos(b), 0, -np.sin(b)); w = p - V(np.sin(b) * 0.250, 0, -0.040 + np.cos(b) * 0.206); y = p[:, 1]; k = np.clip((alto - y) / (alto - basso), 0, 1.15)
    mezza = largo * np.interp(k, [0, 0.22, 0.58, 0.84, 0.97, 1.03], [0.60, 0.88, 1.0, 0.66, 0.20, 0.0]); u = w @ t; v = w @ n - fuori - 0.028 * k - 0.026 * np.sin(np.pi * np.clip(k, 0, 1)) + piatto * u * u
    lato = (np.abs(u) - mezza) * 0.82; s.piu(np.maximum(np.maximum(np.maximum(np.abs(v) - 0.0115, lato), y - alto), 0.010 - p[:, 0]), 0.002, mat)
    if orlo:
        s.piu(np.maximum(np.maximum(np.hypot(lato + 0.002, v) - 0.0098, np.maximum(y - alto, basso - 0.004 - y)), 0.012 - p[:, 0]), 0.002, 4)


def coscia_serra(p, st):
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x - 0.150, z + 0.047); r = np.interp(y, [0.66, 0.735, 0.80, 0.90, 1.02, 1.13, 1.20, 1.25], [0.070, 0.074, 0.100, 0.127, 0.136, 0.128, 0.106, 0.070]); r = r + 0.0085 * (np.abs(np.cos(np.arctan2(x - 0.150, z + 0.047) * 5)) ** 0.7 - 0.6) * liscio(0.745, 0.80, y)          # a spicchi
    fuori, vuoto = tappi(ro - r, y, 0.690, 1.236, 0.075, 0.0); s.piu(fuori); s.piu(np.maximum(np.abs(ro - r - 0.002) - 0.0110, np.abs(y - 0.744) - 0.0110), 0.003, 4)
    for g, alto, basso, largo, f in ((64, 1.215, 0.895, 0.070, 0.004), (124, 1.215, 0.895, 0.070, 0.004)):          # sotto, la stoffa; sopra, tre petali di porcellana
        _petalo(p, s, np.radians(g), alto, basso, largo, f, 1, False)
    for g, alto, basso, largo in ((34, 1.240, 0.955, 0.076), (94, 1.240, 0.925, 0.092), (154, 1.240, 0.955, 0.076)):
        _petalo(p, s, np.radians(g), alto, basso, largo, 0.028, 0)
    s.scava(vuoto)
    return _pulito(s, 0.0012, 641 + st['seme'], 14.0)


def stinco_serra(p, st):
    """Un vaso a zucca: la pancia al polpaccio, il collo stretto, la bocca svasata. Sul ginocchio una scodellina rovesciata."""
    s = Coccio(p); u, w, l = _lungo_stinco(p); ro = np.linalg.norm(w, axis=1); r = np.interp(u, [-0.08, 0.0, 0.07, 0.16, 0.25, 0.33, 0.41, 0.49, 0.55, 0.60], [0.064, 0.088, 0.106, 0.117, 0.104, 0.066, 0.056, 0.064, 0.082, 0.096])
    fuori, vuoto = tappi(ro - r, u, -0.020, 0.582, 0.085, 0.05); s.piu(fuori)
    for uu, sp in ((0.318, 0.0100), (0.572, 0.0115)):
        s.piu(np.maximum(np.abs(ro - r - 0.003) - 0.0115, np.abs(u - uu) - sp), 0.003, 4)
    c = GINOCCHIO + V(0.0, -0.004, 0.066); q = (p - c) @ giro(0, -8); bianco, oro, _ = _scodella(np.stack([q[:, 0], q[:, 2], -q[:, 1]], 1), 0.083, -0.004 - q[:, 2], 0.0105); s.piu(bianco, 0.003, 0); s.piu(oro, 0.002, 4)
    s.scava(vuoto)
    return _pulito(s, 0.0012, 651 + st['seme'], 14.0)


def piede_serra(p, st):
    """Lo sgabello di legno intagliato su cui stava il vaso: il piattello, quattro zampe a esse, la voluta sulla punta, la suola."""
    s = Coccio(p); x, y, z = p.T; cx, cz = 0.148, -0.108; ro = np.hypot(x - cx, z - cz); X = 0.150
    s.piu(np.maximum(ro - 0.094, np.abs(y - 0.169) - 0.0130), 0, 3); s.piu(np.hypot(ro - 0.093, y - 0.172) - 0.0115, 0.002, 4); s.piu(np.maximum(ro - np.interp(y, [0.09, 0.130, 0.158], [0.054, 0.062, 0.084]), fra(p, 0.080, 0.160)), 0.004, 3)
    s.piu(catena(p, *curva([(0.148, 0.094, -0.122), (0.149, 0.084, -0.040), (0.150, 0.064, 0.050), (0.151, 0.050, 0.112)], [0.050, 0.048, 0.042, 0.032]), 0.004), 0.010, 3)          # la cassa, stretta: le zampe le stanno staccate
    suola = (np.sqrt(((x - X) / (0.084 - 0.10 * np.clip(z - 0.02, 0, 0.2))) ** 2 + (np.abs(z + 0.004) / 0.158) ** 2.6) - 1) * 0.080; s.piu(np.maximum(suola, np.abs(y - 0.0125) - 0.0125), 0.003, 3); s.piu(np.hypot(suola, y - 0.0135) - 0.0092, 0.002, 4)
    for l in (1, -1):
        for zz, dz in ((0.040, 0.030), (-0.160, -0.016)):
            s.piu(catena(p, *curva([(X + l * 0.034, 0.128, zz - dz), (X + l * 0.080, 0.100, zz), (X + l * 0.070, 0.052, zz + dz * 0.5), (X + l * 0.074, 0.022, zz + dz)], [0.0220, 0.0270, 0.0165, 0.0190]), 0.003), 0.003, 3); s.piu(np.linalg.norm(p - V(X + l * 0.103, 0.100, zz), axis=1) - 0.0125, 0.002, 4)
    q = p - V(0.151, 0.070, 0.150); r = np.hypot(q[:, 1], q[:, 2]); an = np.arctan2(q[:, 1], -q[:, 2]) / (2 * np.pi) % 1.0          # la voluta
    chiocciola = np.minimum(np.abs(r - 0.044 + 0.026 * an), np.abs(r - 0.018 + 0.026 * an)); s.piu(np.maximum(np.maximum(chiocciola - 0.0105, np.abs(q[:, 0]) - 0.044), r - 0.058), 0.003, 3); s.piu(np.maximum(r - 0.0135, np.abs(q[:, 0]) - 0.053), 0.002, 4)
    s.d = np.maximum(s.d, -y); s.scava(np.maximum(ro - 0.062, 0.140 - y))
    return _pulito(s, 0.0010, 661 + st['seme'], 16.0)


A1, A2 = V(-0.60, 0.80, 0.0), V(0.80, 0.60, 0.0)               # lo spallaccio dritto quando il braccio pende (qui è teso di lato: «in su» è verso il collo)


def _scodella(o, m, taglio, sp=0.0115):
    """Una scodella rovesciata, l'asse in su lungo y: la parete che si svasa, il fondo, il piedino ad anello, l'orlo. `m`: mezza bocca; `taglio`: metri oltre l'orlo.
    Rende (porcellana, oro, distanza dalla parete)."""
    h, rr = o[:, 1] / m, np.hypot(o[:, 0], o[:, 2]); H = [-0.55, -0.30, -0.05, 0.20, 0.45, 0.66, 0.78, 0.86]
    d = (rr - m * np.interp(h, H, [1.17, 1.07, 1.00, 0.93, 0.81, 0.62, 0.45, 0.32])) * np.interp(h, H, [0.92, 0.95, 0.97, 0.94, 0.84, 0.66, 0.56, 0.50])
    bianco = np.minimum(np.maximum(np.maximum(np.abs(d) - sp, taglio), o[:, 1] - 0.80 * m), np.maximum(rr - 0.44 * m, np.abs(o[:, 1] - 0.79 * m) - sp))
    bianco = np.minimum(bianco, np.maximum(np.abs(rr - 0.37 * m) - sp, np.maximum(0.76 * m - o[:, 1], o[:, 1] - 1.00 * m)))
    return bianco, np.minimum(np.maximum(np.abs(d - 0.002) - sp - 0.0040, np.abs(taglio + 0.012) - 0.0120), np.hypot(rr - 0.37 * m, o[:, 1] - 1.00 * m) - sp - 0.0010), d


def braccio_serra(p, st):
    """Il braccio, e sulla spalla una scodella rovesciata. Quella sinistra (`rotta`) si è spaccata, e ne esce il glicine."""
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.088; ro = np.hypot(h, f); r = np.interp(x, [0.24, 0.30, 0.40, 0.50, 0.58, 0.61], [0.070, 0.086, 0.099, 0.086, 0.066, 0.074])
    fuori, vuoto = tappi(ro - r, x, 0.268, 0.592, 0.05, 0.075); s.piu(fuori)
    s.piu(np.maximum(np.abs(ro - r - 0.003) - 0.0115, np.abs(x - 0.548) - 0.0105), 0.003, 4)
    o = p - V(0.270, 1.888, -0.088); o = np.stack([o @ A2, o @ A1, o[:, 2]], 1); an = np.arctan2(o[:, 2], o[:, 0])
    taglio = -0.034 - o[:, 1] - 0.052 * liscio(0.2, 1.0, np.cos(an)) + 0.062 * liscio(0.3, 1.0, -np.cos(an)); bianco, oro, e = _scodella(o, 0.178, taglio); s.piu(bianco, 0.003, 0); s.piu(oro, 0.002, 4)
    if st.get('rotta'):
        w = np.stack([o[:, 0] - 0.020, o[:, 2] - 0.020], 1); via = squarcio(w, 47, 0.058, 0.134, 11); s.piu(np.maximum(np.maximum(np.abs(via) - 0.0068, np.abs(e) - 0.0145), np.maximum(0.03 - o[:, 1], o[:, 1] - 0.142)), 0.002, 4); s.scava(np.maximum(via, 0.0 - o[:, 1]))
    s.scava(np.maximum(vuoto, 0.262 - x))
    return _pulito(s, 0.0012, 671 + st['seme'], 14.0)


def avambraccio_serra(p, st):
    """Un vaso a tromba, con la bocca verso il gomito; al polso il risvolto del guanto."""
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; ro = np.hypot(h, f); r = np.interp(x, [0.55, 0.572, 0.61, 0.68, 0.78, 0.86, 0.93], [0.128, 0.116, 0.094, 0.076, 0.064, 0.058, 0.058])
    fuori, vuoto = tappi(ro - r, x, 0.562, 0.916, 0.090, 0.05); s.piu(fuori); s.scava(vuoto); s.piu(np.maximum(np.abs(ro - r - 0.002) - 0.0125, np.abs(x - 0.570) - 0.0115), 0.003, 4); s.piu(np.maximum(np.abs(ro - r - 0.003) - 0.0115, np.abs(x - 0.700) - 0.0095), 0.003, 4)
    rg = np.interp(x, [0.82, 0.86, 0.93], [0.094, 0.076, 0.062]); s.piu(np.maximum(np.abs(ro - rg) - 0.0115, np.maximum(0.822 - x + 0.006 * np.cos(np.arctan2(h, f) * 5), x - 0.930)), 0.003, 1); s.piu(np.maximum(np.abs(ro - rg - 0.002) - 0.0120, np.abs(x - 0.834 + 0.006 * np.cos(np.arctan2(h, f) * 5)) - 0.0090), 0.002, 4)
    return _pulito(s, 0.0012, 681 + st['seme'], 14.0)


def collo_serra(p, st):
    """Il collo: tre tralci attorcigliati che salgono dal petto alla campana."""
    s = Coccio(p); x, y, z = p.T; zz = z + 0.034 - 0.18 * (y - 2.0); ro, a = np.hypot(x, zz), np.arctan2(x, zz); f = (a - 14.0 * (y - 2.0)) * 5 / (2 * np.pi); f = (f - np.round(f)) * 2 * np.pi / 5 * 0.052
    s.piu(np.maximum(np.minimum(np.hypot(f * 0.80, ro - 0.050) - 0.0240, ro - 0.045), fra(p, 1.930, 2.090)), 0, 3)
    return _pulito(s, 0.0015, 691 + st['seme'], 16.0)


# ------------------------------------------------------------------ la testa: la campana (senza il vetro) e il fiore
def _corolla(w, R, H, orlo, smerlo, petali, fase, sp=0.0088):
    """Un giro di petali: una coppa (mezzo ellissoide vuoto, R largo e H profondo) con l'orlo a smerli profondi, e ogni petalo un po' panciuto."""
    y, an = w[:, 1], np.arctan2(w[:, 0], w[:, 2]) + fase; c = np.abs(np.cos(an * petali / 2)); gonfio = 1.0 + 0.15 * (c - 0.6)
    q = np.stack([w[:, 0] / gonfio, y, w[:, 2] / gonfio], 1); d = ellissoide(q, (0, 0, 0), (R, H, R)); taglio = orlo - smerlo * (1 - c ** 0.42)
    return np.maximum(np.abs(d) - sp, y - taglio)


def testa_serra(p, st):
    s = Coccio(p); x, y, z = p.T; cx, cz = CAMPANA; ro, a = np.hypot(x - cx, z - cz), np.arctan2(x - cx, z - cz)
    # il piatto di legno, l'orlo d'oro, il muschio
    s.piu(np.maximum(ro - np.interp(y, [2.030, 2.060, 2.075, 2.100], [0.110, 0.156, 0.210, 0.214]), fra(p, 2.030, 2.098)), 0, 3); s.piu(np.hypot(ro - 0.211, y - 2.084) - 0.0145, 0.003, 4); s.piu(np.hypot(ro - 0.192, y - 2.107) - 0.0135, 0.002, 4)
    s.piu(ellissoide(p, (cx, 2.090, cz), (0.176, 0.054, 0.176)) - 0.010 * (rumore(p, 26.0, 7) - 0.4), 0.004, 5)
    # le costole d'oro della campana e il pomo
    prof = np.where(y < VETRO[1], ro - VETRO[0], (np.sqrt((ro / VETRO[0]) ** 2 + ((y - VETRO[1]) / VETRO[2]) ** 2) - 1) * VETRO[0])
    for b in (100.0, -100.0, 180.0):                           # tre costole d'oro, tutte dietro: davanti il vetro è libero
        b = np.radians(b); s.piu(np.maximum(np.maximum(np.hypot(prof, (x - cx) * np.cos(b) - (z - cz) * np.sin(b)) - 0.0095, -(x - cx) * np.sin(b) - (z - cz) * np.cos(b)), 2.10 - y), 0.003, 4)
    k = VETRO[1] + VETRO[2]; s.piu(np.maximum(ro - np.interp(y, [k - 0.016, k + 0.006, k + 0.020], [0.056, 0.036, 0.017]), fra(p, k - 0.014, k + 0.036)), 0.003, 4); s.piu(ellissoide(p, (cx, k + 0.058, cz), (0.038, 0.033, 0.038)), 0.004, 4); s.piu(ellissoide(p, (cx, k + 0.102, cz), (0.0135, 0.024, 0.0135)), 0.004, 4)
    # il gambo, le foglie, un petalo caduto
    s.piu(catena(p, *curva([(0.022, 2.110, -0.050), (0.012, 2.165, -0.062), (-0.004, 2.215, -0.050), tuple(FIORE + V(0, -0.052, -0.034))], [0.0135, 0.0120, 0.0120, 0.0140]), 0.002), 0.004, 5)
    _foglie(s, (((0.014, 2.140, -0.040), (1.0, 0.55, 0.35), (0, 1, 0.2), 0.120, 0.062), ((0.006, 2.150, -0.050), (-1.0, 0.50, 0.15), (0, 1, 0.2), 0.125, 0.062), ((0.010, 2.128, -0.030), (0.25, 0.42, 1.0), (0, 1, 0), 0.110, 0.058), ((0.0, 2.150, -0.060), (0.2, 0.60, -1.0), (0, 1, 0), 0.090, 0.054)))
    s.piu(_foglia(p, (-0.100, 2.142, 0.062), (0.75, 0.02, 0.65), (0, 1, 0), 0.062, 0.050, 0.0110, -0.35), 0.002, 7)
    # il fiore: tre giri di petali e il cuore, chino verso chi guarda
    w = (p - FIORE) @ giro(0, PIEGA); fiore = _corolla(w, 0.142, 0.082, 0.035, 0.062, 6, 0.0)
    for R, H, orlo, sm, n, f in ((0.109, 0.088, 0.060, 0.052, 5, 0.63), (0.074, 0.082, 0.078, 0.046, 4, 0.3)):
        fiore = np.minimum(fiore, _corolla(w, R, H, orlo, sm, n, f))
    s.piu(fiore, 0.002, 7); s.piu(_corolla(w, 0.150, 0.0965, -0.060, 0.030, 5, 0.31, 0.0095), 0.002, 5)          # (il calice: cinque sepali)
    s.piu(ellissoide(w, (0, 0.006, 0), (0.038, 0.046, 0.038)) - 0.0040 * np.cos(np.arctan2(w[:, 0], w[:, 2]) * 7), 0.002, 4)
    return _pulito(s)


# ------------------------------------------------------------------ quello che porta: la serra sulla schiena, il ramo
def _vasetto(p, s, c, r, seme, pianta='foglie'):
    """Un vasetto bianco e blu con dentro una piantina."""
    c = V(*c); w = p - c; y = w[:, 1]; ro = np.hypot(w[:, 0], w[:, 2]); s.piu(np.maximum(ro - r * np.interp(y / r, [-0.9, -0.2, 0.7, 0.9], [0.62, 0.90, 1.0, 1.10]), np.abs(y) - 0.9 * r), 0.002, 0); s.piu(np.hypot(ro - 1.05 * r, y - 0.86 * r) - 0.0095, 0.002, 4)
    dado = np.random.default_rng(seme)
    if pianta == 'foglie':
        for i in range(5):
            b = 2 * np.pi * (i + dado.uniform(-0.2, 0.2)) / 5; su = dado.uniform(0.7, 1.5); _foglie(s, ((tuple(c + V(0, 0.80 * r, 0)), (np.sin(b), su, np.cos(b)), (0, 1, 0), r * dado.uniform(1.7, 2.3), r * 0.95),))
    else:
        s.piu(ellissoide(p, tuple(c + V(0, 1.50 * r, 0)), (r * 1.02, r * 0.92, r * 1.02)) - 0.007 * (rumore(p, 60.0, seme) - 0.4), 0.003, 5)


GZ = -0.412                                                     # a che profondità sta il centro della serra


def gerla_serra(p, st):
    """La serra che ha salvato: una casetta di legno scuro coi vetri accesi, il tetto a due spioventi, il vassoio coi vasetti e quelli appesi alla gronda.
    I regoli hanno lo stesso materiale dei vetri: a dire che cosa è legno è lo shader, da quanto sporge (così il taglio è netto, e i vetri costano due triangoli)."""
    s = Coccio(p); x, y, z = p.T; ax, zz = np.abs(x), z - GZ; L, P = 0.215, 0.098; y0, y1, y2 = 1.460, 2.010, 2.246; pend = (y2 - y1) / L
    casa = np.maximum(np.maximum(ax - L, np.abs(zz) - P), np.maximum(y0 - y, (y - y2 + pend * ax) / np.hypot(1, pend))); s.piu(casa, 0, 2)
    def asta(d1, d2, r=0.0135):
        return np.maximum(np.abs(d1), np.abs(d2)) - r
    muro = np.maximum(y0 - y, y - y1); dietro = np.abs(np.abs(zz) - P); lato = np.abs(ax - L)
    s.piu(np.maximum(asta(lato, dietro, 0.0165), muro), 0.002, 2)                                                                    # i montanti
    for h in (1.640, 1.825, 2.010):
        s.piu(np.maximum(asta(dietro, y - h), ax - L), 0.002, 2); s.piu(np.maximum(asta(lato, y - h), np.abs(zz) - P), 0.002, 2)
    s.piu(np.maximum(asta(dietro, ax - 0.072, 0.0125), np.maximum(y0 - y, y - y2 + pend * ax)), 0.002, 2); s.piu(np.maximum(asta(lato, zz, 0.0125), muro), 0.002, 2)
    k = (y - y2 + pend * ax) / np.hypot(1, pend); s.piu(np.maximum(asta(dietro, k, 0.0165), np.maximum(y1 - 0.030 - y, ax - L - 0.034)), 0.002, 2)          # gli spioventi, sul davanti e sul dietro
    lungo = (ax * 1.0 - (y - y2) * pend) / np.hypot(1, pend)
    for u in (0.105, 0.215, 0.318):
        s.piu(np.maximum(asta(lungo - u, k, 0.0125 if u < 0.3 else 0.0150), np.abs(zz) - P - 0.012), 0.002, 2)
    s.piu(np.maximum(np.maximum(np.abs(x), np.abs(y - y2 - 0.004)) - 0.0165, np.abs(zz) - P - 0.030), 0.002, 4)                       # il colmo, d'oro
    for l in (1, -1):
        s.piu(ellissoide(p, (0, y2 + 0.034, GZ + l * (P + 0.012)), (0.018, 0.030, 0.018)), 0.004, 4)
        s.piu(np.linalg.norm(np.stack([ax - L - 0.034, y - y1 + 0.030, np.abs(zz) - P], 1), axis=1) - 0.0190, 0.003, 4)
    s.piu(scatola(p, (0, 1.440, GZ - 0.040), (0.262, 0.0190, 0.158), 0.008), 0.003, 3); s.piu(np.maximum(np.abs(scatola(p, (0, 1.440, GZ - 0.040), (0.262, 0.0190, 0.158), 0.008)) - 0.006, np.abs(y - 1.440) - 0.0085), 0.002, 4)          # il vassoio
    # i vasetti sul vassoio, dietro, e quelli appesi ai lati
    for i, (c, r, pi) in enumerate((((-0.170, 1.497, GZ - 0.150), 0.040, 'palla'), ((-0.052, 1.492, GZ - 0.152), 0.036, 'foglie'), ((0.060, 1.499, GZ - 0.150), 0.042, 'palla'), ((0.178, 1.494, GZ - 0.150), 0.038, 'foglie'))):
        _vasetto(p, s, c, r, 30 + i, pi)
    for l, h, pi in ((1, 1.800, 'foglie'), (-1, 1.770, 'palla')):
        c = V(l * 0.300, h, GZ); _vasetto(p, s, c, 0.043, 41 + l, pi)
        for dz in (0.036, -0.036):
            s.piu(capsula(p, c + V(0, 0.030, dz), V(l * 0.262, y1 - 0.020, GZ + dz * 0.3), 0.0080, 0.0080), 0.002, 4)
    # la stuoia arrotolata sotto il vassoio, legata due volte
    r = np.hypot(y - 1.378, z - GZ + 0.030); s.piu(np.maximum(r - 0.044 - 0.0025 * np.cos(np.arctan2(y - 1.378, z - GZ + 0.030) * 12), ax - 0.232), 0.002, 1); s.piu(np.maximum(np.abs(r - 0.046) - 0.0085, np.abs(ax - 0.140) - 0.0120), 0.002, 4)
    return _pulito(s)


def ramo_serra(p, st):
    """Il glicine: esce dalla spalla spezzata, fa un arco e ricade coi grappoli; un tralcio più piccolo si affaccia dal buco sul petto."""
    s = Coccio(p)
    _tralcio(s, ((0.190, 1.830, -0.030), (0.236, 1.950, -0.030), (0.300, 2.080, -0.050), (0.400, 2.190, -0.075), (0.510, 2.205, -0.080), (0.590, 2.130, -0.066)), (0.034, 0.033, 0.030, 0.026, 0.021, 0.014), 2, 2.4)
    _tralcio(s, ((0.300, 2.080, -0.050), (0.320, 2.190, -0.010), (0.388, 2.250, 0.050), (0.470, 2.222, 0.110), (0.510, 2.160, 0.130)), (0.020, 0.019, 0.017, 0.015, 0.011), 2, 1.5, fase=1.0)
    _tralcio(s, ((0.270, 2.030, -0.045), (0.236, 2.130, -0.110), (0.262, 2.236, -0.170), (0.350, 2.280, -0.205), (0.420, 2.230, -0.220)), (0.019, 0.018, 0.017, 0.014, 0.011), 2, 1.5, fase=2.0)
    for cima, l, r, f in (((0.585, 2.135, -0.066), 0.330, 0.052, 0.0), ((0.482, 2.190, -0.082), 0.285, 0.048, 0.8), ((0.508, 2.165, 0.128), 0.300, 0.050, 1.5), ((0.408, 2.225, 0.078), 0.205, 0.042, 2.1), ((0.416, 2.235, -0.220), 0.265, 0.046, 0.4)):
        s.piu(_grappolo(p, cima, l, r, f), 0.002, 6)
    _foglie(s, (((0.396, 2.200, -0.070), (-0.10, 1.0, 0.45), (-0.6, 0.3, 1), 0.150, 0.066), ((0.440, 2.215, -0.090), (0.75, 0.80, -0.35), (0, 0.8, 0.5), 0.150, 0.066), ((0.520, 2.205, -0.076), (0.90, 0.35, 0.55), (0, 1, 0.3), 0.140, 0.062),
                ((0.330, 2.120, -0.040), (0.30, 0.55, 0.95), (0, 1, 0), 0.140, 0.064), ((0.300, 2.230, -0.190), (-0.45, 1.0, -0.25), (0.3, 0.4, 1), 0.140, 0.062), ((0.392, 2.258, 0.056), (-0.30, 0.95, 0.60), (0, 0.5, 1), 0.130, 0.058),
                ((0.470, 2.226, 0.112), (0.95, 0.45, 0.35), (0, 1, 0.3), 0.125, 0.056), ((0.255, 2.010, 0.010), (-0.35, 0.75, 0.85), (0, 1, 0), 0.115, 0.056), ((0.350, 2.282, -0.205), (0.70, 0.75, -0.55), (0, 1, 0.3), 0.120, 0.056)))
    # il tralcio del petto
    c = SQUARCIO; _tralcio(s, (tuple(c + V(-0.010, 0.030, -0.110)), tuple(c + V(0.000, 0.026, -0.020)), tuple(c + V(0.030, 0.010, 0.050)), tuple(c + V(0.066, -0.052, 0.082))), (0.020, 0.018, 0.015, 0.011), 2, 1.2, fase=0.5)
    s.piu(_grappolo(p, tuple(c + V(0.066, -0.052, 0.082)), 0.190, 0.040, 1.0), 0.002, 6)
    _foglie(s, ((tuple(c + V(0.004, 0.022, 0.010)), (-0.80, 0.35, 0.75), (0, 1, 0.6), 0.118, 0.056), (tuple(c + V(0.018, 0.014, 0.030)), (0.35, 0.95, 0.70), (0, 0.3, 1), 0.112, 0.054), (tuple(c + V(0.034, 0.004, 0.052)), (0.95, 0.35, 0.55), (0, 1, 0.5), 0.115, 0.054), (tuple(c + V(0.010, 0.006, 0.010)), (-0.45, -0.70, 0.80), (0, 0.6, 1), 0.105, 0.052)))
    return _pulito(s)


# ------------------------------------------------------------------ l'arma
def svettatoio(p, st):
    """Lo svettatoio: la canna di bambù con l'impugnatura di porcellana, e in cima una cesoia aperta, tagliata nei vetri della serra: la lama larga e il becco che le sta
    di fronte. Dietro, la leva d'oro e la corda che la chiude."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z); c = V(0.0, 1.352, 0.0)
    nodo = np.abs(((y + 1.02) / 0.232) % 1.0 - 0.5) * 0.232; canna = ro - 0.0245 - 0.0050 * np.exp(-((0.116 - nodo) / 0.010) ** 2); s.piu(np.maximum(canna, np.maximum(-1.00 - y, y - 1.290)), 0, 1)
    s.piu(np.maximum(ro - 0.0300 - 0.0035 * np.cos(y * np.pi / 0.30), np.abs(y) - 0.150), 0.002, 0)
    for h, r in ((0.152, 0.0390), (-0.152, 0.0390), (0.922, 0.0360), (1.250, 0.0430)):
        s.piu(np.maximum(ro - r, np.abs(y - h) - 0.0135), 0.003, 4)
    s.piu(np.maximum(ro - np.interp(y, [-1.050, -1.000, -0.950], [0.006, 0.032, 0.031]), fra(p, -1.050, -0.948)), 0.002, 4); s.piu(np.maximum(ro - 0.0330, fra(p, 1.25, 1.35)), 0.004, 3)
    # la lama grande: il filo verso +x, il dorso d'oro
    L = 0.690; k = np.clip((y - c[1]) / L, 0, 1); asse = 0.020 + 0.15 * k - 0.30 * k * k; mezza = np.interp(k, [0, 0.08, 0.22, 0.42, 0.66, 0.86, 0.96, 1.0], [0.036, 0.062, 0.092, 0.106, 0.092, 0.050, 0.020, 0.0]); t = (x - asse) / np.maximum(mezza, 1e-4)
    spessa = 0.0175 * np.clip((1 - t) * np.where(t > 0.25, 1.05, 0.79), 0, 1) + 0.0020; s.piu(np.maximum(np.maximum((np.abs(x - asse) - mezza) * 0.86, np.abs(z) - spessa), np.maximum(c[1] - y, y - c[1] - L)), 0.002, 2)
    s.piu(np.maximum(np.hypot((x - asse + mezza) * 0.90, z) - 0.0150 * (1 - 0.40 * k), np.maximum(c[1] - y, y - c[1] - L * 0.965)), 0.003, 4)
    # il becco
    via, r = curva([(0.012, 1.360, 0), (0.110, 1.378, 0), (0.200, 1.440, 0), (0.246, 1.545, 0), (0.232, 1.650, 0), (0.176, 1.722, 0)], [0.0300, 0.0360, 0.0360, 0.0310, 0.0210, 0.0060], 5); s.piu(catena(p, via, r, 0.002, schiaccia=(1, 1, 2.0)), 0.003, 2)
    via = np.array(via); n = np.gradient(via, axis=0); n = np.stack([n[:, 1], -n[:, 0], 0 * n[:, 0]], 1) / np.linalg.norm(n, axis=1)[:, None]; s.piu(catena(p, [tuple(q) for q in via + n * (np.array(r)[:, None] - 0.004)], list(0.0135 - 0.0055 * np.linspace(0, 1, len(r))), 0.002), 0.003, 4)
    # il perno a fiore, la leva, la corda
    w = p - c; r, an = np.hypot(w[:, 0], w[:, 1]), np.arctan2(w[:, 1], w[:, 0]); s.piu(np.maximum(r - 0.066 - 0.011 * np.cos(an * 6), np.abs(z) - 0.0280), 0.004, 4); s.piu(ellissoide(p, tuple(c), (0.028, 0.028, 0.044)), 0.003, 4)
    s.piu(catena(p, *curva([(0.0, 1.352, 0), (-0.070, 1.350, 0), (-0.132, 1.316, 0), (-0.158, 1.262, 0)], [0.0220, 0.0190, 0.0160, 0.0150]), 0.003), 0.004, 4); s.piu(anello(p, (-0.160, 1.238, 0), 2, 0.0220, 0.0095), 0.002, 4)
    s.piu(catena(p, *curva([(-0.160, 1.216, 0), (-0.120, 1.110, 0), (-0.062, 1.010, 0), (-0.036, 0.930, 0)], [0.0115, 0.0110, 0.0110, 0.0115]), 0.002), 0.002, 3)
    _foglie(s, (((0.016, 1.232, 0.022), (0.85, 0.42, 0.45), (0, 1, 0.6), 0.120, 0.054), ((0.0, 1.222, 0.022), (-0.35, 0.55, 0.85), (0, 1, 0.3), 0.105, 0.050)))
    s.piu(_grappolo(p, (0.048, 1.218, 0.026), 0.215, 0.038, 0.4, (0.10, -1.0, 0.06)), 0.002, 6)
    return _pulito(s)


FIGURE = {'serra_1': {'fam': 'serra', 'seme': 3, 'testa': testa_serra, 'rotta': True, 'dita': 1.12, 'destra': {'braccio': {'rotta': False}}}}
PARTI = {'serra': {
    'busto': (0, 'chest', busto_serra, (-0.40, 1.46, -0.34), (0.40, 2.08, 0.34), 0.0078, 5000, False),
    'vita': (13, 'spine', vita_serra, (-0.24, 1.30, -0.21), (0.24, 1.64, 0.17), 0.0095, 1000, False),
    'bacino': (3, 'hips', bacino_serra, (-0.42, 0.88, -0.30), (0.36, 1.43, 0.40), 0.0075, 4700, False),
    'coscia': (2, 'thigh_L', coscia_serra, (-0.02, 0.62, -0.38), (0.45, 1.29, 0.32), 0.0078, 1800, True),
    'stinco': (7, 'shin_L', stinco_serra, (0.00, 0.08, -0.24), (0.30, 0.86, 0.15), 0.0072, 1550, True),
    'piede': (10, 'foot_L', piede_serra, (0.01, -0.03, -0.26), (0.29, 0.22, 0.25), 0.0070, 1250, True),
    'braccio': (1, 'upper_arm_L', braccio_serra, (-0.02, 1.60, -0.38), (0.64, 2.30, 0.20), 0.0078, 2000, True),
    'avambraccio': (4, 'forearm_L', avambraccio_serra, (0.52, 1.72, -0.27), (0.96, 2.07, 0.09), 0.0072, 800, True),
    'collo': (13, 'neck', collo_serra, (-0.13, 1.90, -0.16), (0.13, 2.12, 0.12), 0.0075, 300, False),
    'testa': (5, 'head', None, (-0.25, 2.00, -0.26), (0.25, 2.70, 0.24), 0.0056, 6500, False),
    'gerla': (11, 'chest', gerla_serra, (-0.40, 1.30, -0.66), (0.40, 2.34, -0.22), 0.0084, 4400, False),
    'ramo': (12, 'chest', ramo_serra, (0.00, 1.28, -0.34), (0.70, 2.48, 0.40), 0.0080, 5600, False),
    'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
}}
ARMI = {'arma_serra': (svettatoio, (-0.22, -1.08, -0.10), (0.32, 2.08, 0.14), 0.0082, 4000)}
_T = ((0.74, 0.79, 0.86), (0.035, 0.050, 0.20), (0.55, 0.80, 0.78), (0.115, 0.058, 0.040), (0.80, 0.52, 0.14), (0.085, 0.26, 0.075), (0.34, 0.20, 0.62), (1.6, 0.42, 0.30), (3.0, 1.15, 0.70))
TINTE = {'serra': _T, 'arma_serra': (_T[0], (0.42, 0.44, 0.13), (0.38, 0.86, 0.95)) + _T[3:]}
