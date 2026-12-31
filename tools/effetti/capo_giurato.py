"""Il Giurato Senza Riposo (`giurato_1`), il custode del Tempio dei Giuramenti Infranti: lo desta il rito dei tre bracieri.

È la statua del tempio, quella in ginocchio e senza testa (statue.py: `giurato`, `giurato_spada`), che si è alzata. Il disegno è lo stesso, pezzo per pezzo: la corazza con
la costola in mezzo e il sigillo a losanga, le tre fasce sul ventre, la cintura con la fibbia ovale, il panno fra le gambe, gli spallacci a tre lame con la cresta, i bracciali a
tre anelli col gomito a punta, i ginocchi con la cresta, lo schiniere con la costola, le scarpe a lame, il mantello a pieghe, la crepa che lo attraversa di sbieco. In più c'è
quello che gli è successo: il ginocchio su cui è rimasto mille anni è consumato fino a diventare piatto, sotto a un piede ha ancora un pezzo del basamento, il mantello si è
spezzato quando si è alzato, e sulla schiena porta incatenata la lastra su cui aveva giurato, rotta in due. La pioggia gli batteva sempre dallo stesso lato: lì è verde.

Materiali: 0 la pietra, 1 la pietra del mantello e del panno, 2 l'ardesia della lastra, 3 il ferro arrugginito delle catene, 4 quello che è inciso e fa luce (il sigillo, la
gola della spada), 6 la pietra rotta di fresco (il basamento, le fratture; nel nido le uova), 7 i rami del nido, 8 il vuoto con la fiamma dentro.
Parti: 0 busto, 1 braccio (con due lame dello spallaccio), 2 coscia, 3 fianchi, 4 avambraccio, 5 il collo mozzo, 6 mani, 7 stinco, 9 la spada, 10 piede, 11 la lastra sulla schiena,
12 il mantello sotto alla vita, 13 ventre, 14 la lama alta dello spallaccio (sull'osso della spalla: resta ferma quando il braccio si alza), 15 le catene, 16 il nido.
La fiamma al posto della testa la mette capi.gd.
"""
from cavi_forme import *
from cavi_argilla import _lungo_stinco

# quanto è grande la statua nelle misure di base_uomo: di traverso, in altezza, dove sta la sua cintura, e l'asse del busto
KX, KY, Y0, ZC = 0.205, 0.244, 1.330, -0.028
PIOGGIA = V(0.62, 0.50, -0.60)             # da dove batteva la pioggia: alle spalle, dal suo lato sinistro (lo stesso verso è in capo_giurato.gdshader)
# la lastra sulla schiena: il centro e di quanto è storta (gli stessi numeri sono in capo_giurato.gdshader, che ci scrive il giuramento)
LASTRA, STORTA, CHINA = V(0.0, 1.835, -0.352), 7.0, -4.0


# ------------------------------------------------------------------ attrezzi
def _statua(p):
    """I punti nelle misure del busto della statua (`_giurato` in statue.py): metri suoi, dalla cintura in su."""
    return np.stack([p[:, 0] / KX, (p[:, 1] - Y0) / KY, (p[:, 2] - ZC) / KX], 1)


def _torace(p):
    """La corazza della statua, con la costola in mezzo; in cima le spalle scendono verso il collo."""
    b = _statua(p); t = np.clip(b[:, 1] / 2.6, 0, 1); k = liscio(2.30, 2.85, b[:, 1])
    rx = (0.98 + 0.62 * np.sin(t * np.pi * 0.60) ** 1.3) * (1 - 0.46 * k); rz = (0.78 + 0.34 * np.sin(t * np.pi * 0.66)) * (1 - 0.42 * k)
    return (ovale(b, (0, 0), rx, rz) - 0.09 * np.exp(-(b[:, 0] / 0.09) ** 2) * (b[:, 2] > 0)) * KX


def _petto(p):
    """La corazza coi pettorali."""
    return fondi(_torace(p), ellissoide(specchia(p) @ giro(2, -10), (0.127 * 0.985 - 1.812 * 0.174, 1.812 * 0.985 + 0.127 * 0.174, ZC + 0.150), (0.142, 0.118, 0.094)), 0.009)


def _davanti(x, y, fuori=0.0):
    """La z del petto in (x, y), `fuori` metri più avanti: per posarci sopra le catene."""
    a, b = 0.0, 0.5
    for _ in range(22):
        m = (a + b) / 2
        if _petto(np.array([[x, y, m]]))[0] < fuori:
            a = m
        else:
            b = m
    return (a + b) / 2


def _crepa(p):
    """La crepa della statua, dalla spalla destra al fianco sinistro. Passa sul sigillo."""
    x, y, _ = p.T; d = np.abs(y - 1.716 + 0.80 * x - 0.115 * (rumore(p, 6.5, 63) - 0.5) - 0.070 * (rumore(p, 15.0, 64) - 0.5)) * 0.74
    return d - 0.0140 * liscio(0.330, 0.200, np.abs(x - 0.01)) * (0.80 + 0.45 * rumore(p, 16.0, 65))


def _manto(p):
    """Il mantello di pietra: scende dalle spalle e si allarga, con le pieghe della statua."""
    x, y, z = p.T; t = np.clip(y / 2.02, 0, 1); a = np.arctan2(x, z - ZC + 0.02)
    om = (2.0 * np.abs(np.cos(a * 5.5 + 0.25 * np.sin(y * 4.2))) ** 0.75 - 1.1) * 0.62 + 0.40 * np.cos(a * 21 + 1.0 + 0.6 * np.sin(y * 6.0))
    return ovale(p, (0, ZC + 0.016), 0.291 + 0.195 * (1 - t) ** 1.1, 0.201 + 0.200 * (1 - t) ** 1.1) - (0.010 + 0.030 * (1 - t)) * om


def _poligono(u, v, P):
    """Distanza con segno da un poligono (negativa dentro)."""
    P = np.array(P, float); d = np.full(len(u), 1e9); dentro = np.zeros(len(u), bool); n = len(P)
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]; e = b - a; wx, wy = u - a[0], v - a[1]; t = np.clip((wx * e[0] + wy * e[1]) / (e @ e), 0, 1)
        d = np.minimum(d, (wx - t * e[0]) ** 2 + (wy - t * e[1]) ** 2)
        if b[1] != a[1]:
            dentro ^= ((a[1] <= v) != (b[1] <= v)) & (u < a[0] + (v - a[1]) / (b[1] - a[1]) * e[0])
    return np.where(dentro, -1, 1) * np.sqrt(d)


def _spezzata(u, v, P):
    """Quanto si è lontani da una linea spezzata."""
    d = np.full(len(u), 9.0)
    for a, b in zip(P[:-1], P[1:]):
        ex, ey = b[0] - a[0], b[1] - a[1]; t = np.clip(((u - a[0]) * ex + (v - a[1]) * ey) / (ex * ex + ey * ey), 0, 1); d = np.minimum(d, np.hypot(u - a[0] - t * ex, v - a[1] - t * ey))
    return d


def _maglie(p, via, fuori, diritto=0.0205, tondo=0.0225, filo=0.0148, n=8):
    """Una catena lungo una curva: maglie ovali, una di piatto e una di taglio. `fuori`: per ogni punto della curva, il verso che guarda chi la vede (o uno per tutti)."""
    q = np.array(curva(via, [1.0] * len(via), n)[0]); l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); passo = 2 * (diritto + tondo - filo) + 0.002
    quante = max(1, int(round(l[-1] / passo))); fuori = np.array(fuori, float); fuori = np.tile(fuori, (len(via), 1)) if fuori.ndim == 1 else fuori; d = np.full(len(p), 9.0)
    for i in range(quante + 1):
        s = min(max(i / quante, 0.0), 1.0) * l[-1]; c = V(*[np.interp(s, l, q[:, k]) for k in range(3)]); t = V(*[np.interp(s + 0.01, l, q[:, k]) - np.interp(s - 0.01, l, q[:, k]) for k in range(3)]); t = t / np.linalg.norm(t)
        f = V(*[np.interp(s / l[-1], np.linspace(0, 1, len(via)), fuori[:, k]) for k in range(3)]); f = f - t * (f @ t); f = f / np.linalg.norm(f); b = np.cross(t, f)
        if i % 2:
            f, b = b, f
        w = p - c; m = (w * w).sum(1) < 0.100 ** 2
        if m.any():
            w = w[m]; d[m] = np.minimum(d[m], np.hypot(np.hypot(np.maximum(np.abs(w @ t) - diritto, 0), w @ b) - tondo, w @ f) - filo)
    return d


def _rigonfio(s, p, c, v, r, seme):
    """Dove la pietra fa conca il muschio si è alzato: un rigonfio basso, che finisce a niente. Non cambia materiale: il tappeto verde, col suo orlo sfrangiato, lo dipinge la pelle."""
    v = V(*v) / np.linalg.norm(v); w = p - V(*c); su = w @ v; via = np.linalg.norm(w - su[:, None] * v, axis=1) / r
    s.piu(np.maximum(np.maximum(su - 0.017 * np.clip(1 - via * via, 0, 1) - 0.007 * (rumore(p, 40.0, seme) - 0.5), -0.030 - su), (via - 1.0) * r), 0.016)


def _logora(s, seme, quanto=0.0045, schegge=0.0):
    """Il tempo: la pietra ondeggia appena e ogni tanto ne manca una scaglia. (Il bordo delle scaglie lo fanno tre rumori insieme: con uno solo, come in `fine`, segue i quadri del
    rumore, e su uno stinco liscio parevano finestrelle.)"""
    p = s.p; s.d = consuma(s.d, p, quanto, 5.0, 700 + seme)
    if schegge > 0:
        s.d = s.d + schegge * liscio(0.640, 0.700, 0.50 * rumore(p, 6.3, 770 + seme) + 0.30 * rumore(p @ giro(1, 31), 13.7, 771 + seme) + 0.20 * rumore(p @ giro(0, 40), 29.0, 772 + seme))
    return s.fine()


def _appeso(p):
    """Il braccio sinistro giù, come lo tiene la statua: le lame dello spallaccio si disegnano così, e poi si riportano sul braccio teso."""
    return (p - SPALLA) @ giro(2, -72).T + SPALLA


# lo spallaccio: per ogni lama il centro (a braccio giù) e il raggio
LAME = ((V(0.390, 1.985, -0.078), 0.206), (V(0.408, 1.899, -0.076), 0.1830), (V(0.424, 1.817, -0.074), 0.1590))


def _lama(p, k):
    """Una lama dello spallaccio: una mezza cupola col suo orlo tondo (piena: sotto la si vuota)."""
    c, r = LAME[k]; w = p - c; cupola = np.maximum((np.linalg.norm(w * V(1.0, 1.12, 1.0), axis=1) - r) * 0.94, -0.052 - w[:, 1])
    return cupola, np.hypot(np.hypot(w[:, 0], w[:, 2]) - np.sqrt(r * r - 0.0553 ** 2) - 0.003, w[:, 1] + 0.043) - 0.0155


def _cresta(p, c, r, asse, sp=0.0155):
    """La cresta della statua: un disco sottile messo di taglio (i raggi li incide il materiale), un po' più spesso sull'orlo. `asse`: lungo quale si schiaccia."""
    w = (p - V(*c)) / V(*r) * r[1]; a, b = [i for i in range(3) if i != asse]; ro = np.hypot(w[:, a], w[:, b]); m = min(r[a], r[b]) / r[1]; via = np.abs(p[:, asse] - c[asse])
    return np.minimum(np.maximum(via - sp * 0.80, (ro - r[1]) * m), np.maximum(via - sp * 1.15, np.abs(ro - r[1] + 0.010) * m - 0.0105))


# ------------------------------------------------------------------ il corpo
def busto_giurato(p, st):
    """La corazza, il sigillo, il collare, le spalle del mantello, e la crepa che era già nella statua: adesso ci passa la luce."""
    s = Coccio(p); x, y, z = p.T; q = specchia(p); corpo = _petto(p); liscio_ = _torace(p); s.piu(np.maximum(corpo, np.maximum(1.592 - y, y - 1.995)))
    s.piu(np.maximum(np.abs(liscio_ - 0.004) - 0.0150, np.abs(y - 1.612) - 0.0160), 0.005)                                                       # l'orlo in basso
    # il sigillo: una losanga nel suo orlo, incavata; segue appena la curva del petto
    l_ = (np.abs(x) + np.abs(y - 1.752)) * 0.7071; zf = ZC + 0.272 - 1.15 * x * x
    s.piu(np.maximum(np.maximum(l_ - 0.1060, z - zf), zf - 0.110 - z), 0.008); s.piu(np.maximum(np.abs(l_ - 0.0935) - 0.0125, np.abs(z - zf) - 0.0095), 0.003); s.meno(np.maximum(l_ - 0.0720, zf - 0.024 - z), 0.002, 4)
    # il collare
    w = (p - V(0, 0, -0.036)) * V(1, 1, 1.20); s.piu(anello(w, (0, 1.992, 0), 1, 0.160, 0.0400), 0.010); s.piu(anello(w, (0, 2.030, 0), 1, 0.150, 0.0130), 0.004)
    # il mantello sulle spalle
    m = _manto(p); t = np.clip(y / 2.02, 0, 1); orlo = 1.190 + 0.050 * (rumore(p, 9.0, 41) - 0.5) + 0.020 * (rumore(p, 27.0, 42) - 0.5)
    s.piu(np.maximum(np.maximum(np.abs(m + 0.014) - 0.0170, z - (ZC - 0.030 - 0.041 * t)), np.maximum(orlo - y, y - 1.975)), 0.006, 1)
    # il vuoto: il petto, le braccia, il collo, e la crepa
    s.scava(np.maximum(liscio_ + 0.030, y - 1.850)); s.scava(np.maximum(np.linalg.norm(q - V(0.312, 1.886, -0.086), axis=1) - 0.090, 0.228 - np.abs(x))); s.scava(np.maximum(np.hypot(x, z + 0.040) - 0.086, 1.88 - y))
    s.scava(np.maximum(np.maximum(_crepa(p), -0.060 - corpo), np.maximum(-z, 1.605 - y)))
    return _logora(s, 11, 0.0050, 0.0070)


def ventre_giurato(p, st):
    """Le tre fasce sul ventre."""
    s = Coccio(p); x, y, z = p.T; corpo = ovale(p, (0, ZC), 0.214, 0.174); fuori, vuoto = tappi(corpo, y, 1.330, 1.640, 0.13, 0.13, 0.022); s.piu(fuori)
    h = y - 0.095 * np.sqrt(x * x + 0.0009) * (z > ZC) + 0.010                                                                                    # a punta, verso la fibbia
    for yy, rx, rz in ((1.408, 0.2300, 0.1920), (1.484, 0.2410, 0.2000), (1.560, 0.2520, 0.2080)):
        k = (h - yy) / 0.030; s.piu(np.maximum(np.abs(ovale(p, (0, ZC), rx + 0.007 * k, rz + 0.007 * k)) - 0.0145, np.abs(h - yy) - 0.0300), 0.004)
    s.scava(vuoto); return _logora(s, 21, 0.0040, 0.0050)


def fianchi_giurato(p, st):
    """Il bacino, la cintura con la fibbia, due lame sui fianchi, il panno fra le gambe: è spezzato, come tutto quello che arrivava a terra."""
    s = Coccio(p); x, y, z = p.T; zc = -0.034; s.piu(np.maximum(ellissoide(p, (0, 1.262, zc), (0.262, 0.172, 0.196)), y - 1.372))
    for yy, rx, rz in ((1.286, 0.2740, 0.2220), (1.222, 0.2960, 0.2380)):
        k = (y - yy) / 0.036; s.piu(np.maximum(np.abs(ovale(p, (0, zc), rx - 0.012 * k, rz - 0.010 * k)) - 0.0140, np.abs(y - yy) - 0.0360), 0.003); s.piu(np.hypot(ovale(p, (0, zc), rx + 0.013, rz + 0.012), y - yy + 0.028) - 0.0125, 0.003)
    f = ovale(p, (0, zc), 0.2460, 0.2080); s.piu(np.maximum(np.abs(f) - 0.0230, np.abs(y - 1.345) - 0.0400), 0.005)
    for h in (1.381, 1.309):
        s.piu(np.hypot(f - 0.018, y - h) - 0.0125, 0.003)
    c = V(0, 1.345, zc + 0.226); s.piu(ellissoide(p, c, (0.066, 0.062, 0.034)), 0.005); s.piu(anello((p - c) * V(1, 1.06, 1), (0, 0, 0.018), 2, 0.049, 0.0115), 0.003); l_ = (np.abs(x) + np.abs(y - 1.345)) * 0.7071; s.meno(np.maximum(l_ - 0.0165, c[2] + 0.020 - z), 0.002)
    # il panno
    g = np.clip(1.30 - y, 0, 1); pn = 0.0190 * (2 * np.abs(np.cos(x * 22 + 0.4 * np.sin(y * 8.2))) ** 0.75 - 1.1) + 0.0050 * np.cos(x * 102); mezza = 0.104 + 0.085 * g; piano = (z - (ZC + 0.226 + 0.085 * g) - pn) * 0.88
    orlo = 0.905 + 0.075 * (rumore(p, 12.0, 45) - 0.5) + 0.035 * (rumore(p, 31.0, 46) - 0.5) - 0.18 * x; s.piu(np.maximum(np.maximum(np.abs(piano) - 0.0200, np.abs(x) - mezza), np.maximum(orlo - y, y - 1.312)), 0.006, 1)
    q = specchia(p); s.scava(capsula(q, V(0.148, 1.215, -0.046), V(0.150, 1.02, -0.046), 0.092, 0.092)); s.scava(np.maximum(ellissoide(p, (0, 1.300, zc), (0.196, 0.130, 0.150)), 1.27 - y))
    return _logora(s, 31, 0.0040, 0.0060)


def manto_giurato(p, st):
    """Quello che resta del mantello sotto alla vita: si è spezzato quando si è alzato."""
    s = Coccio(p); x, y, z = p.T; m = _manto(p); t = np.clip(y / 2.02, 0, 1); a = np.arctan2(x, -z)
    orlo = np.interp(np.degrees(a), [-120, -84, -58, -34, -8, 22, 47, 70, 88, 120], [0.70, 0.56, 0.665, 0.80, 0.905, 0.84, 0.76, 0.60, 0.665, 0.72]) + 0.070 * (rumore(p, 7.5, 51) - 0.5) + 0.050 * (rumore(p, 19.0, 52) - 0.5)
    s.piu(np.maximum(np.maximum(np.abs(m + 0.016) - 0.0190, z - (ZC - 0.034 - 0.041 * t)), np.maximum(orlo - y, y - 1.270)), 0.0, 1)
    s.piu(np.maximum(np.maximum(np.abs(m + 0.016) - 0.0150, z - (ZC - 0.040 - 0.041 * t)), np.maximum(orlo - 0.010 - y, y - orlo - 0.012)), 0.002, 6)          # l'orlo rotto è chiaro
    return _logora(s, 41, 0.0060, 0.0110)


def coscia_giurato(p, st):
    """La coscia coi due anelli, e sul fianco due lame larghe col loro orlo."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x - 0.152, z + 0.047); r = np.interp(y, [0.66, 0.735, 0.80, 0.90, 1.02, 1.13, 1.20, 1.25], [0.118, 0.124, 0.132, 0.141, 0.147, 0.142, 0.118, 0.070])
    fuori, vuoto = tappi(ro - r, y, 0.690, 1.236, 0.075, 0.0, 0.022); s.piu(fuori)
    for h, g in ((0.848, 0.137), (0.934, 0.143)):
        s.piu(np.hypot(ro - g, y - h) - 0.0175, 0.004)
    a = np.degrees(np.arctan2(x - 0.02, z + 0.040)); f = ovale(p, (0.0, -0.040), 0.306 + 0.110 * (1.24 - y), 0.236 + 0.110 * (1.24 - y)); lato = np.abs(a - 92.0)
    for alto, basso, larga in ((1.236, 1.090, 58.0), (1.130, 0.975, 50.0)):
        c = np.clip((alto - y) / (alto - basso), 0, 1); giu = basso + 0.050 * (lato / 58.0) ** 2; fianco = (lato - larga + 6.0 * c) * 0.0052
        s.piu(np.maximum(np.maximum(np.abs(f - 0.004 - 0.014 * c) - 0.0135, np.maximum(y - alto, giu - y)), fianco), 0.003)
        s.piu(np.maximum(np.minimum(np.hypot(f - 0.022, y - giu - 0.012), np.hypot(f - 0.010 - 0.014 * c, fianco + 0.010)) - 0.0130, np.maximum(np.maximum(y - alto, giu - 0.004 - y), fianco - 0.004)), 0.003)
    s.scava(vuoto)
    return _logora(s, 51, 0.0045, 0.0060)


def stinco_giurato(p, st):
    """Lo schiniere con la costola e i due anelli, il ginocchio con la cresta. Quello che stava a terra (`terra`) mille anni l'hanno fatto piatto: la cresta non c'è più."""
    s = Coccio(p); u, w, l = _lungo_stinco(p); ro = np.linalg.norm(w, axis=1); r = np.interp(u, [-0.08, 0.0, 0.07, 0.17, 0.30, 0.44, 0.55, 0.60], [0.108, 0.126, 0.134, 0.138, 0.126, 0.104, 0.094, 0.098])
    fuori, vuoto = tappi(ro - r, u, -0.020, 0.580, 0.085, 0.05, 0.022); s.piu(fuori); s.piu(np.maximum(np.maximum(np.abs(w[:, 0]) - 0.0150, ro - r - 0.026), np.maximum(np.maximum(0.16 - u, u - 0.48), -w[:, 2])), 0.012)
    for h, g in ((0.158, 0.142), (0.498, 0.101)):
        s.piu(np.hypot(ro - g, u - h) - 0.0175, 0.004)
    c = GINOCCHIO + V(0.0, 0.008, 0.050); q = p - c; s.piu(ellissoide(q, (0, 0, 0), (0.138, 0.142, 0.106)), 0.006); cresta = _cresta(p, c, (0.10, 0.184, 0.150), 0, 0.0155)
    if st.get('terra'):
        n = V(0.06, -0.10, 0.99); n = n / np.linalg.norm(n); s.piu(np.maximum(cresta, 0.066 - q[:, 1]), 0.006); piano = 0.077 + 0.006 * (rumore(p, 15.0, 55) - 0.5) + 0.20 * np.clip(-q[:, 1] - 0.09, 0, 1); s.meno(np.maximum(piano - q @ n, np.linalg.norm(q, axis=1) - 0.20), 0.002, 6)
    else:
        s.piu(cresta, 0.006)
    s.scava(vuoto)
    return _logora(s, 61, 0.0045, 0.0060)


def piede_giurato(p, st):
    """La scarpa a lame, scolpita nella pietra. Quello che poggiava sul basamento (`zoccolo`) ne ha ancora un pezzo attaccato, l'angolo con
    la sua modanatura: il piede ci sta dentro, non sopra, così la figura resta a terra come le altre."""
    s = Coccio(p); x, y, z = p.T; h = np.hypot(x - CAVIGLIA[0], (z - CAVIGLIA[2]) * 0.95)
    s.piu(np.maximum(h - np.interp(y, [0.04, 0.11, 0.20], [0.084, 0.086, 0.098]), fra(p, 0.02, 0.200))); s.piu(scatola(p, (0.150, 0.066, -0.164), (0.068, 0.066, 0.050), 0.026), 0.014)
    for k in range(4):                                         # quattro lame, una sull'altra, e la punta
        c = V(0.151, 0.066 - 0.010 * k, -0.046 + 0.052 * k); r = V(0.108 - 0.012 * k, 0.086 - 0.012 * k, 0.074); q = p - c; s.piu(np.maximum(ellissoide(q, (0, 0, 0), r), q[:, 2] - 0.030), 0.002)
    s.piu(ellissoide(p, (0.151, 0.034, 0.128), (0.060, 0.034, 0.052)), 0.004); s.piu(np.hypot(h - 0.098, y - 0.190) - 0.0135, 0.003); s.d = np.maximum(s.d, 0.002 - y)
    if st.get('zoccolo'):
        n = rumore(p, 21.0, 59) - 0.5; P = [(0.022, -0.226), (0.092, -0.262), (0.150, -0.240), (0.214, -0.268), (0.306, -0.268), (0.306, 0.214), (0.262, 0.214), (0.214, 0.246), (0.150, 0.214), (0.092, 0.236), (0.030, 0.186), (0.052, 0.098), (0.018, 0.020), (0.044, -0.088)]
        rotto = np.where((x > 0.25) | (z < -0.225), 0.15, 1.0); o = _poligono(x + 0.016 * n * rotto, z + 0.016 * (rumore(p, 21.0, 60) - 0.5) * rotto, P)
        alto = 0.064 + 0.014 * (rumore(p, 9.0, 61) - 0.5) * liscio(0.02, 0.10, -o); s.piu(np.maximum(o + 0.55 * np.clip(0.026 - y, 0, 1) * rotto, np.maximum(-0.006 - y, y - alto)), 0.002, 6)
        s.piu(np.maximum(np.maximum(o - 0.015, np.abs(y - 0.048) - 0.0155), np.minimum(0.262 - x, z + 0.232)), 0.002, 6)          # la modanatura, solo sui due lati che sono ancora il basamento
    s.scava(np.maximum(h - np.interp(y, [0.12, 0.200], [0.058, 0.076]), 0.126 - y))
    return _logora(s, 71, 0.0040, 0.0060)


def spallaccio_giurato(p, st):
    """La lama alta dello spallaccio, con la cresta. Quella sinistra è scheggiata, come nella statua, ed è dove batteva la pioggia: ci è cresciuto il muschio."""
    s = Coccio(p); c, r = LAME[0]; w = p - c; rotta = st.get('scheggiato'); cupola, orlo = _lama(p, 0)
    fin_dove = -0.060 + 0.5 * np.clip(0.10 - w[:, 0], 0, 1) + (0.10 * liscio(0.05, 0.15, w[:, 0]) if rotta else 0.0)          # (dove la lama è rotta la cresta finisce con lei: ne restava un pezzo sottile, per aria)
    s.piu(cupola); s.piu(orlo, 0.004); s.piu(np.maximum(_cresta(p, c, (0.252, 0.245, 0.10), 2, 0.0165), fin_dove - w[:, 1]), 0.006); spessa = 0.100 if rotta else 0.028          # (sotto alla frattura piena: bucata, l'orlo del buco era carta)
    s.meno(np.maximum((np.linalg.norm(w * V(1.0, 1.12, 1.0), axis=1) - r + spessa) * 0.94, -0.085 - w[:, 1]), 0.004)
    if rotta:
        # la frattura va a facce e a spigoli, per due versi: solo ondulata pareva un foglio strappato
        a, b = w @ V(0.0, 0.707, -0.707), w @ V(-0.594, 0.566, 0.566); denti = 0.052 * np.abs((a * 8.2 + 0.40 * rumore(p, 9.0, 66)) % 1.0 - 0.5) + 0.044 * np.abs((b * 9.6 + 0.40 * rumore(p, 8.0, 69) + 0.3) % 1.0 - 0.5)
        rotto = 0.176 + 0.050 * np.exp(-np.clip(w[:, 1] + 0.014, 0, 1) / 0.036) - w @ V(0.80, 0.42, 0.42) - 0.050 * (rumore(p, 7.8, 65) - 0.5) - denti; s.meno(np.maximum(rotto, -0.014 - w[:, 1] + 0.024 * (rumore(p, 13.0, 67) - 0.5)), 0.0, 6)
        for a, b, rr, k in ((-122, 58, 0.085, 71), (100, 70, 0.060, 73)):          # ai due lati della cresta, dove l'acqua si fermava
            a, b = np.radians(a), np.radians(b); v = V(np.cos(b) * np.cos(a), np.sin(b) * 1.12, np.cos(b) * np.sin(a)); _rigonfio(s, p, c + V(np.cos(b) * np.cos(a), np.sin(b) / 1.12, np.cos(b) * np.sin(a)) * r, v, rr, k)
    return _logora(s, 81, 0.0050, 0.0070)


def braccio_giurato(p, st):
    """Il braccio, e le due lame basse dello spallaccio."""
    s = Coccio(p); x = p[:, 0]; ro = np.hypot(p[:, 1] - 1.892, p[:, 2] + 0.088); r = np.interp(x, [0.24, 0.30, 0.40, 0.50, 0.58, 0.61], [0.076, 0.100, 0.105, 0.096, 0.086, 0.086])
    fuori, vuoto = tappi(ro - r, x, 0.268, 0.592, 0.05, 0.075, 0.022); s.piu(fuori); h = _appeso(p)
    for k in (2, 1):
        cupola, orlo = _lama(h, k); s.piu(cupola, 0.004); s.piu(orlo, 0.004)
    c, r2 = LAME[2]; w = h - c; s.meno(np.maximum(np.maximum((np.linalg.norm(w * V(1.0, 1.12, 1.0), axis=1) - r2 + 0.024) * 0.94, -0.090 - w[:, 1]), 0.108 - ro), 0.004)
    s.scava(np.maximum(vuoto, 0.262 - x))
    return _logora(s, 91, 0.0040, 0.0050)


def avambraccio_giurato(p, st):
    """Il bracciale coi tre anelli e il gomito a punta."""
    s = Coccio(p); x = p[:, 0]; ro = np.hypot(p[:, 1] - 1.892, p[:, 2] + 0.090); r = np.interp(x, [0.55, 0.60, 0.68, 0.78, 0.86, 0.93], [0.098, 0.102, 0.095, 0.081, 0.071, 0.066])
    fuori, vuoto = tappi(ro - r, x, 0.562, 0.916, 0.090, 0.05, 0.022); s.piu(fuori)
    for h, g in ((0.662, 0.101), (0.748, 0.089), (0.852, 0.075)):
        s.piu(np.hypot(ro - g, x - h) - 0.0170, 0.004)
    c = GOMITO + V(0.004, 0.012, -0.006); s.piu(np.maximum(ellissoide(p, c, (0.096, 0.112, 0.112)), 0.02 - (p[:, 1] - 1.892) - 0.9 * np.clip(p[:, 2] + 0.09, -1, 0)), 0.010); s.piu(catena(p, [tuple(c + V(0.0, 0.055, -0.020)), tuple(c + V(-0.012, 0.150, -0.050))], [0.056, 0.012]), 0.016)
    s.scava(vuoto)
    return _logora(s, 101, 0.0040, 0.0050)


def mano_giurato(p, st):
    """La mano di ferro della statua: il dorso è una piastra, con la costa sulle nocche; al polso il risvolto."""
    s = Coccio(p); x, y, z = p.T; s.piu(ellissoide(p, (0.985, 1.888, -0.076), (0.094, 0.036, 0.070))); s.piu(scatola(p, (1.012, 1.886, -0.080), (0.056, 0.025, 0.062), 0.018), 0.012); s.piu(ellissoide(p, (0.966, 1.866, -0.036), (0.048, 0.031, 0.036)), 0.012)
    s.piu(np.maximum(ellissoide(p, (0.984, 1.896, -0.079), (0.092, 0.040, 0.078)), 1.899 - y), 0.003); s.piu(capsula(p, V(1.050, 1.910, -0.026), V(1.050, 1.910, -0.134), 0.0205, 0.0185), 0.006)
    ro = np.hypot(y - 1.892, z + 0.084); r = np.interp(x, [0.862, 0.900, 0.945], [0.090, 0.074, 0.062]); s.piu(np.maximum(np.abs(ro - r) - 0.0125, np.maximum(0.866 - x, x - 0.945)), 0.006); s.piu(np.hypot(ro - 0.089, x - 0.870) - 0.0125, 0.003); s.piu(capsula(p, V(0.90, 1.892, -0.084), V(0.96, 1.890, -0.080), 0.046, 0.040), 0.010)
    return _logora(s, 111, 0.0025, 0.0030)


def collo_giurato(p, st):
    """Il collo mozzo: la rottura è di sbieco, a denti, e chiara."""
    s = Coccio(p); x, y, z = p.T; asse = -0.050 + 0.16 * (y - 1.976); ro, a = np.hypot(x, z - asse), np.arctan2(x, z - asse)
    r = np.interp(y, [1.93, 2.02, 2.20], [0.122, 0.114, 0.104]); s.piu(np.maximum(ro - r, 1.930 - y)); s.piu(np.hypot(ro - 0.114, y - 2.046) - 0.0125, 0.006)
    rotto = 2.118 + 0.34 * x + 0.075 * (rumore(p, 11.0, 62) - 0.5) + 0.060 * np.abs(((a * 1.35 + 0.2 * rumore(p, 9.0, 68)) % 1.0) - 0.5) - y; s.meno(rotto, 0.0, 6)
    s.scava(np.maximum(ro - 0.078, 1.955 - y))
    return _logora(s, 121, 0.0035, 0.0040)


# ------------------------------------------------------------------ la lastra e le catene
G = 0.0135                                 # mezza fessura fra i due pezzi della lastra
ROTTURA = ((-0.350, -0.062), (-0.225, 0.028), (-0.120, 0.000), (-0.020, 0.090), (0.085, 0.072), (0.190, 0.150), (0.352, 0.128))
SOTTO = ((-0.335, -0.530), (-0.120, -0.565), (0.080, -0.540), (0.262, -0.575), (0.318, -0.490), (0.352, -0.455))
SOPRA = ((0.345, 0.330), (0.236, 0.372), (0.196, 0.486), (0.060, 0.512), (-0.010, 0.622), (-0.180, 0.655), (-0.300, 0.640), (-0.352, 0.560))


def _in_lastra(p):
    """Dentro alla lastra: x e y sulla sua faccia, z verso chi la guarda da dietro."""
    w = (p - LASTRA) @ (giro(2, STORTA) @ giro(0, CHINA)); return np.stack([w[:, 0], w[:, 1], -w[:, 2]], 1)


def lastra_giurato(p, st):
    """La lastra d'ardesia su cui aveva giurato, spezzata in due: i pezzi li tengono insieme le catene, e in mezzo passa la luce. In cima, dove manca l'angolo, un nido."""
    s = Coccio(p); w = _in_lastra(p); u, v, f = w.T; du, dv = 0.012 * (rumore(p, 13.0, 81) - 0.5) + 0.007 * (rumore(p, 37.0, 82) - 0.5), 0.012 * (rumore(p, 13.0, 83) - 0.5) + 0.007 * (rumore(p, 37.0, 84) - 0.5)
    c, k = np.cos(np.radians(3.2)), np.sin(np.radians(3.2)); a, b = u + 0.33, v + 0.055; us, vs = a * c + b * k - 0.33 - 0.010, -a * k + b * c - 0.055 - 0.012          # il pezzo di sopra, un po' scivolato
    giu = _poligono(u + du, v + dv, SOTTO + tuple((x, y - G) for x, y in ROTTURA[::-1])); su = _poligono(us + du, vs + dv, tuple((x, y + G) for x, y in ROTTURA) + SOPRA)
    onda = 0.0030 * (rumore(p, 7.0, 85) - 0.5)
    for q, g in ((giu, 0.0), (su, 0.006)):
        m = np.abs(f - g + onda) - 0.0440; s.piu(np.maximum(np.maximum(q, m), (q + m) * 0.7071 + 0.0045), 0.0, 2)
    # il muschio sull'orlo rotto, dal lato della pioggia: un tappeto basso che scavalca lo spigolo e scende sulle facce a lembi
    alto = _spezzata(us, vs, SOPRA[:5]); largo = 0.004 + 0.030 * liscio(0.30, 0.75, rumore(p, 15.0, 87)) * liscio(-0.060, 0.080, us); s.piu(np.hypot(alto, np.maximum(np.abs(f - 0.006) - 0.040, 0)) - largo, 0.010, 2)
    return s.fine(0.0018, 821 + st['seme'], 14.0, 0.0)


def nido_giurato(p, st):
    """Sullo scalino dove manca l'angolo della lastra: il nido che un corvo ci ha fatto quando era ancora una statua, con tre uova. Forme semplici: gli stecchi fini li dipinge la pelle."""
    s = Coccio(p); R = giro(2, STORTA) @ giro(0, CHINA); c = LASTRA + R @ V(0.288, 0.392, -0.006); w = p - c; ro, a, y = np.hypot(w[:, 0], w[:, 2]), np.arctan2(w[:, 0], w[:, 2]), w[:, 1]
    s.piu(np.hypot((ro - 0.060 - 0.10 * y) * 0.92, y - 0.006 * np.cos(a * 2 + 0.6)) - 0.0290 - 0.0035 * np.cos(a * 9 + y * 90), 0.0, 7); s.piu(np.maximum(ro - 0.060, np.abs(y + 0.014) - 0.0130), 0.004, 7)
    for i in range(10):                                        # gli stecchi grossi, di traverso all'orlo: ognuno esce da una parte
        b, su, l = i * 2.399 + 0.3, 0.30 * np.sin(i * 5.1), 0.070 + 0.018 * np.sin(i * 3.7); m = c + V(0.074 * np.sin(b), 0.006 + 0.014 * np.cos(i * 2.3), 0.074 * np.cos(b)); e = V(np.cos(b + 0.30), su, -np.sin(b + 0.30)); s.piu(capsula(p, m - e * l, m + e * l, 0.0100, 0.0070), 0.002, 7)
    for dx, dz in ((0.021, 0.012), (-0.022, 0.010), (0.002, -0.024)):
        s.piu(ellissoide(w, (dx, 0.018, dz), (0.0215, 0.0280, 0.0215)), 0.0, 6)
    return s.fine(0.0, 0)


def catene_giurato(p, st):
    """Le catene sul davanti: dalle spalle scendono attorno al sigillo fino a un anello, e girano sotto le braccia fino alla lastra."""
    s = Coccio(p); q = specchia(p); petto = [(0.172, 2.062, -0.075), (0.180, 2.040, 0.040)]
    for x, y in ((0.196, 1.950), (0.198, 1.830), (0.182, 1.740), (0.112, 1.652), (0.038, 1.588)):
        petto.append((x, y, _davanti(x, y, 0.014)))
    s.piu(_maglie(q, petto, [(0.3, 1, 0), (0.2, 0.8, 0.6), (0.1, 0.4, 1), (0.1, 0.1, 1), (0, 0, 1), (0, 0, 1), (0, 0, 1)]), 0.0, 3)
    z0 = _davanti(0.0, 1.596, 0.018); s.piu(anello(p, (0, 1.554, z0), 2, 0.0440, 0.0165), 0.0, 3)
    for l, y1, y2 in ((1, 1.500, 1.580), (-1, 1.462, 1.474)):
        s.piu(_maglie(p, [(l * 0.036, 1.532, z0 - 0.002), (l * 0.120, 1.500, 0.188), (l * 0.208, 1.474, 0.112), (l * 0.262, 1.466, -0.020), (l * 0.272, y1, -0.170), (l * 0.318, y2, -0.300)],
                      [(0, 0, 1), (l * 0.3, 0, 1), (l * 0.8, 0, 0.6), (l, 0, 0), (l, 0, -0.3), (l, 0, -0.6)]), 0.0, 3)
    return s.fine(0.0, 0)


def giro_giurato(p, st):
    """Le catene che stringono la lastra: quella di sopra viene avanti sulle spalle, quella di sotto si perde fra la lastra e i fianchi. Due capi pendono spezzati."""
    s = Coccio(p); R = giro(2, STORTA) @ giro(0, CHINA); posto = lambda u, v, f: tuple(LASTRA + R @ V(u, v, -f))
    for v0, dv, sopra in ((-0.300, 0.030, False), (0.292, -0.026, True)):
        via = [posto(-0.345, v0 - 0.02, -0.050), posto(-0.388, v0 - 0.01, 0.010), posto(-0.330, v0, 0.066), posto(-0.12, v0 + dv, 0.060), posto(0.12, v0 + dv, 0.062), posto(0.330, v0 + 0.012, 0.066), posto(0.388, v0 + 0.02, 0.010), posto(0.345, v0 + 0.03, -0.050)]
        verso = [(1, 0, 0), (1, 0, -0.5), (0.3, 0, -1), (0, 0, -1), (0, 0, -1), (-0.3, 0, -1), (-1, 0, -0.5), (-1, 0, 0)]
        if sopra:
            via = [(-0.172, 2.062, -0.075), (-0.212, 2.080, -0.175)] + via + [(0.218, 2.118, -0.180), (0.172, 2.062, -0.075)]; verso = [(0, 1, 0), (0, 1, 0)] + verso + [(0, 1, 0), (0, 1, 0)]
        s.piu(_maglie(p, via, verso), 0.0, 3)
    for x, n, y0 in ((0.352, 0.40, 1.470), (-0.338, 0.24, 1.560)):
        s.piu(_maglie(p, [(x, y0, -0.392), (x * 1.03, y0 - n * 0.5, -0.408), (x * 1.02, y0 - n, -0.402)], (0, 0, -1)), 0.0, 3)
    return s.fine(0.0, 0)


# ------------------------------------------------------------------ la spada piantata davanti alla statua
def spada_giurato(p, st):
    """La spada della statua: la lama a losanga con la gola dove corre la luce, l'elsa che ricade, la gemma, il pomo ovale. Fin dove stava piantata nel basamento la pietra è
    rimasta chiara: lo segna la pelle."""
    s = Coccio(p); x, y, z = p.T; q = specchia(p); k = np.clip((y - 0.40) / 1.53, 0, 1); mezza = np.interp(k, [0, 0.10, 0.80, 0.90, 1.0], [0.146, 0.150, 0.166, 0.128, 0.0]); spessa = np.interp(k, [0, 0.8, 1.0], [0.0400, 0.0360, 0.0220])
    s.piu(np.maximum((np.abs(x) / np.maximum(mezza, 1e-3) + np.abs(z) / spessa - 1.0) * spessa * 0.80, np.maximum(0.38 - y, y - 1.925))); s.meno(np.maximum(np.abs(x) - 0.0240, np.maximum(0.0190 - np.abs(z), fra(p, 0.500, 1.640 - 0.6 * np.abs(x)))), 0.002, 4)
    s.piu(catena(q, *curva([(0, 0.370, 0), (0.160, 0.358, 0), (0.285, 0.402, 0), (0.345, 0.486, 0)], [0.0560, 0.0440, 0.0360, 0.0170]), 0.008), 0.010); s.piu(ellissoide(p, (0, 0.378, 0), (0.084, 0.092, 0.074)), 0.010); s.piu(ellissoide(specchia(p[:, ::-1])[:, ::-1], (0, 0.378, 0.062), (0.032, 0.038, 0.024)), 0.002, 4)
    s.piu(np.maximum(np.hypot(x, z) - 0.0315 - 0.0040 * np.cos(y * 2 * np.pi / 0.052), np.maximum(-0.900 - y, y - 0.34)), 0.006); s.piu(ellissoide(p, (0, -0.945, 0), (0.080, 0.074, 0.066)), 0.008)
    for h in (-0.868, 0.262):
        s.piu(np.hypot(np.hypot(x, z) - 0.034, y - h) - 0.0130, 0.004)
    return s.fine(0.0024, 831, 12.0, 0.0050)


# ------------------------------------------------------------------ le tabelle
FIGURE = {'giurato_1': {'fam': 'giurato', 'seme': 2, 'dita': 1.36, 'zoccolo': True, 'scheggiato': True, 'destra': {'stinco': {'terra': True}, 'piede': {'zoccolo': False}, 'spallaccio': {'scheggiato': False}}}}
PARTI = {'giurato': {
    'busto': (0, 'chest', busto_giurato, (-0.42, 1.12, -0.36), (0.42, 2.08, 0.32), 0.0080, 5300, False),
    'ventre': (13, 'spine', ventre_giurato, (-0.30, 1.31, -0.27), (0.30, 1.66, 0.22), 0.0085, 1100, False),
    'fianchi': (3, 'hips', fianchi_giurato, (-0.34, 0.80, -0.32), (0.34, 1.42, 0.34), 0.0080, 2700, False),
    'manto': (12, 'hips', manto_giurato, (-0.52, 0.48, -0.54), (0.52, 1.30, 0.00), 0.0088, 2450, False),
    'coscia': (2, 'thigh_L', coscia_giurato, (-0.02, 0.62, -0.36), (0.48, 1.30, 0.34), 0.0080, 1900, True),
    'stinco': (7, 'shin_L', stinco_giurato, (-0.02, 0.08, -0.26), (0.32, 0.94, 0.24), 0.0076, 1700, True),
    'piede': (10, 'foot_L', piede_giurato, (-0.01, -0.04, -0.31), (0.35, 0.24, 0.28), 0.0074, 1000, True),
    'spallaccio': (14, 'shoulder_L', spallaccio_giurato, (0.10, 1.84, -0.34), (0.68, 2.28, 0.18), 0.0080, 1800, True),
    'braccio': (1, 'upper_arm_L', braccio_giurato, (0.12, 1.62, -0.31), (0.64, 2.24, 0.14), 0.0080, 1700, True),
    'avambraccio': (4, 'forearm_L', avambraccio_giurato, (0.47, 1.76, -0.24), (0.95, 2.10, 0.07), 0.0072, 1000, True),
    'collo': (5, 'neck', collo_giurato, (-0.17, 1.90, -0.22), (0.17, 2.26, 0.14), 0.0070, 900, False),
    'lastra': (11, 'chest', lastra_giurato, (-0.50, 1.20, -0.52), (0.50, 2.56, -0.22), 0.0085, 1500, False),
    'nido': (16, 'chest', nido_giurato, (0.10, 2.10, -0.58), (0.52, 2.38, -0.18), 0.0058, 2100, False),
    'catene': (15, 'chest', catene_giurato, (-0.38, 1.40, -0.36), (0.38, 2.12, 0.34), 0.0084, 3500, False),
    'giro': (15, 'chest', giro_giurato, (-0.50, 0.97, -0.51), (0.50, 2.32, 0.01), 0.0084, 3900, False),
    'palmo': (6, 'hand_L', mano_giurato, (0.83, 1.76, -0.22), (1.12, 2.02, 0.05), 0.0068, 560, True),
}}
ARMI = {'arma_giurato': (spada_giurato, (-0.42, -1.05, -0.12), (0.42, 1.97, 0.12), 0.0084, 3800)}
_T = ((0.33, 0.37, 0.45), (0.27, 0.32, 0.42), (0.10, 0.16, 0.22), (0.36, 0.14, 0.05), (0.25, 1.30, 1.05), (0.17, 0.30, 0.06), (0.52, 0.53, 0.55), (0.25, 0.16, 0.08), (0.45, 2.2, 1.8))
TINTE = {'giurato': _T, 'arma_giurato': _T}
