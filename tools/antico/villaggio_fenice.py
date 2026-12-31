# Le otto materie del Borgo delle Braci (regno della Fenice), nello stile antico: stessi attrezzi e stessa tavolozza di villaggio.py, che le mette nella tavola (riga sei).
#   python3 tools/antico/villaggio.py [copia_grande.png]
import numpy as np
import villaggio as V  # noqa: E402
from villaggio import D, G, N, NOMI, Quadro, caso, colature, crepe, fino, giu, gonfia, linea, liscia, nube, rumore, sassi, scatola, specchia, tondo, xx, yy  # noqa: E402


def rosse():
    """Le tegole della Fenice: la trama delle nere, terra rossa e bruna, affumicate a chiazze."""
    q = Quadro('lacca', 4.3); w = 10.667; h = 12.8
    for r in range(10):
        y0 = r * h; q.h += np.where((yy >= y0) & (yy < y0 + h), 0.3 + 1.7 * (yy - y0) / h, 0)
        for k in range(12):
            a, b, u, v = int(y0), int(y0 + h), int(k * w), int((k + 1) * w); q.b[a:b, u:v] += caso(-1.2, 1.2)
            if D.rng.random() < 0.34: q.m[a:b, u:v] = NOMI.index('terra'); q.b[a:b, u:v] -= 0.7
    c = np.abs((xx % w) - w / 2); q.h += np.sqrt(np.clip(1 - (c / 3.4) ** 2, 0, 1)) * 2.4; q.h += np.where(c < 3.6, 0, 0.5 * np.clip((c - 3.6) / 1.7, 0, 1)); q.tinta(giu((c > 3.4) & (c < 4.2)), None, piu=-2.0)
    for r in range(10): q.tinta(giu(np.abs(yy - r * h - 0.6) < 0.8), 'nero', 2.0)
    fumo = nube(32, 4); q.tinta(fumo > 0.61, 'nero', piu=0.8); q.b -= np.clip(fumo - 0.46, 0, 0.14) * 7; return q.finisci(0.92, 1.2, 1.7)


# ------------------------------------------------------------------ le penne di lamiera
def _penna(q, x0, materia, base, brace):
    """Una penna sola, larga 32 pixel e lunga tutta la texture, la radice in alto: la costola nel mezzo, le barbe incise che scendono verso i fili, i fili consumati e lucidi. `brace`: la costola è ancora calda."""
    d = np.abs(xx - x0 - 16); qui = (xx >= x0) & (xx < x0 + 32); m = giu(qui); q.m[m] = NOMI.index(materia); q.b[m] = base
    q.h = np.where(qui, 2.2 * np.sqrt(np.clip(1 - (d / 17) ** 2, 0, 1)), q.h)
    f = (yy - d * 1.15 + 1.6 * np.sin(yy * 0.31)) % 6.4; q.h = np.where(qui & (d > 2.6), q.h - 0.9 * (f < 1.1), q.h); q.b[giu(qui & (d > 2.6) & (f < 1.0))] -= 1.6
    q.h = np.where(qui, q.h + gonfia(d - 2.2, 1.6, 1.5), q.h); q.b[giu(qui & (d > 13.6))] += 3.2; q.b[giu(qui & (d > 14.9))] += 1.6
    for _ in range(5):                                                                    # tacche nei fili
        s = -1 if D.rng.random() < 0.5 else 1; y = caso(20, 120); t = linea([(x0 + 16 + s * 16, y), (x0 + 16 + s * caso(7, 11), y - caso(3, 6))], 0.7); q.h = np.where(qui, q.h - gonfia(t, 1.0, 1.6), q.h); q.b[giu(qui & (t < 0))] = 1.4
    fascia = qui & (yy < 9); q.h = np.where(fascia, 2.6 + gonfia(np.abs(yy - 4.5) - 4.4, 1.6, 0.8), q.h); q.m[giu(fascia)] = NOMI.index('nero'); q.b[giu(fascia)] = 6.4      # la fascetta che la tiene, coi due chiodi
    for s in (-8, 8): t = tondo(x0 + 16 + s, 4.5, 2.2); q.h += gonfia(t, 2.0, 1.4); q.tinta(giu(t < 0), 'grigio', 7.0)
    if brace:
        l = np.clip(1.15 - np.arange(N) / 100.0, 0, 1)[:, None] * np.clip(rumore(8)[:, :1] * 2.2 - 0.52 + (rumore(2)[:, x0:x0 + 1] - 0.5) * 0.9, 0, 1); viva = (np.abs(np.arange(N) - x0 - 15.5) < 1.6 + 0.0 * l) & (l > 0.12) & (np.arange(N) > 9)[:, None]
        q.m[viva] = NOMI.index('fuoco'); q.luce = np.where(viva, np.clip(0.01 + l * 0.17, 0, 0.17), q.luce)


def piume():
    """Le penne di lamiera. A sinistra due penne lunghe, una di ferro ancora calda nella costola e una di bronzo (chi le usa prende un quarto di texture); a destra le penne corte a file sovrapposte, che si ripetono ogni due metri."""
    q = Quadro('nero', 7.6); _penna(q, 0, 'nero', 8.6, True); _penna(q, 32, 'oro', 4.9, False)
    p = 128 / 6; destra = xx >= 64
    for r in range(6, -2, -1):                                                            # da sotto in su: ogni fila copre la testa di quella sotto
        for k in range(-1, 5):
            cx = 64 + (k + (0.5 if r % 2 else 0.0)) * 16 + 8; y0 = r * p; t = (yy - y0) / (p * 1.62); mezza = 8.1 * np.where(t < 0.42, 1.0, 1 - np.clip((t - 0.42) / 0.58, 0, 1) ** 1.7); d = np.abs(xx - cx)
            dentro = destra & (t >= 0) & (t < 1) & (d < mezza); f = (yy - d * 1.2) % 4.3; h = 0.3 + 2.0 * t + 1.1 * np.sqrt(np.clip(1 - (d / 8.6) ** 2, 0, 1)) + gonfia(d - 1.2, 1.0, 1.0) - 0.6 * ((f < 0.9) & (d > 1.4)); q.h = np.where(dentro, h, q.h)
            m = giu(dentro); q.m[m] = NOMI.index('oro' if (r * 5 + k * 3) % 7 else 'nero'); q.b[m] = 4.3 + caso(-0.9, 0.9); q.b[giu(dentro & (mezza - d < 1.5))] += 2.4; q.b[giu(destra & (t >= 0.9) & (t < 1.12) & (d < 8) & ~dentro)] -= 1.0
    fumo = nube(32, 4); q.tinta((fumo > 0.62) & (np.arange(N) >= 32)[None, :] & (q.luce == 0), 'nero', piu=0.6); ruggine = nube(16, 4) > 0.64; q.tinta(ruggine & (np.arange(N) < 32)[None, :] & (q.luce == 0), 'terra', piu=-1.2)
    r = q.finisci(1.05, 1.1, 1.5); viva = r[..., 3] > 0; r[viva, :3] = D.TAV[NOMI.index('fuoco'), np.clip(np.round(4.6 + q.luce[viva] * 22), 0, 15).astype(int)]; return r      # la costola calda è arancio scuro: più chiara, di giorno, sembra dipinta di bianco


# ------------------------------------------------------------------ la fenice
def _foglia(a, b, larga, alto=0.38):
    """Una penna corta da `a` alla punta `b`: larga `larga` nel punto `alto` della sua lunghezza."""
    (x0, y0), (x1, y1) = a, b; vx, vy = x1 - x0, y1 - y0; l = np.hypot(vx, vy); t = ((xx - x0) * vx + (yy - y0) * vy) / (l * l); d = np.abs((xx - x0) * vy - (yy - y0) * vx) / l
    w = larga * np.where(t < alto, 0.55 + 0.45 * np.clip(t / alto, 0, 1), np.clip(1 - np.clip((t - alto) / (1 - alto), 0, 1) ** 1.5, 0, 1)); return np.where((t > -0.02) & (t < 1), d - w, 9.0)


def fenice():
    """La formella: un rapace di fronte, di bronzo su ferro nero. Il becco adunco nel mezzo, le arcate che cadono verso il naso, la cresta di fiamme."""
    q = Quadro('nero', 5.4); q.h += gonfia(scatola(1, 1, 127, 127, 3), 5, 1.5) - gonfia(scatola(9, 9, 119, 119, 4), 3, 1.6); q.tinta(giu(scatola(10, 10, 118, 118, 4) < 0), 'nero', 3.0)
    for x in (5, 44, 84, 123):
        for y in (5, 123):
            for t in (tondo(x, y, 2.4), tondo(y, x, 2.4)): q.h += gonfia(t, 2, 1.4); q.tinta(giu(t < 0), 'grigio', 6.8)
    def strato(d, bordo, alto, materia, base):                                              # si posa sopra quello che c'è già, col suo orlo in ombra
        q.b[giu((d > 0) & (d < 1.7))] = 1.4; q.h = np.where(d < 0, 1.2 + gonfia(d, bordo, alto), q.h); q.tinta(giu(d < 0), materia, base)
    for k, a in enumerate((74, 56, 38, 19, 0)):                                             # la cresta: le ultime stanno davanti
        b = np.radians(a); l = (47, 49, 52, 55, 57)[k]; d = specchia(_foglia((64 - np.sin(b) * 14, 66 - np.cos(b) * 14), (64 - np.sin(b) * l, 66 - np.cos(b) * l), 7.2, 0.45)); strato(d, 5, 1.7, 'lacca' if k % 2 == 0 else 'oro', 7.0 if k % 2 == 0 else 5.4)
        c = specchia(linea([(64 - np.sin(b) * 20, 66 - np.cos(b) * 20), (64 - np.sin(b) * (l - 7), 66 - np.cos(b) * (l - 7))], 0.6)); q.h -= gonfia(c, 0.9, 1.0)
    for k, a in enumerate((102, 122, 142, 160)):                                            # le penne del collo
        b = np.radians(a); l = (48, 50, 51, 52)[k]; d = specchia(_foglia((64 - np.sin(b) * 14, 66 - np.cos(b) * 14), (64 - np.sin(b) * l, 66 - np.cos(b) * l), 7.4, 0.5)); strato(d, 5, 1.6, 'oro', 4.2)
    strato(specchia(tondo(64, 62, 25.5, 0.98, 1.0)), 16, 2.6, 'oro', 4.8)
    conca = specchia(tondo(47, 61, 8.6, 1.12, 0.86)); q.h -= gonfia(conca, 4, 2.6); q.tinta(giu(conca < 0), 'nero', 1.6)
    occhio = specchia(tondo(47.6, 62, 4.9, 1.12, 0.92)); q.tinta(giu(occhio < 0), 'fuoco', 9.0); q.luce[giu(occhio < 0)] = 0.62; pupilla = specchia(tondo(48.6, 62, 1.5, 0.8, 1.7)); q.tinta(giu(pupilla < 0), 'nero', 0.8); q.luce[giu(pupilla < 0)] = 0
    ciglio = specchia(np.minimum(_foglia((61, 68), (22, 36), 6.4, 0.30), _foglia((58, 62), (34, 32), 4.6, 0.34))); strato(ciglio, 4.8, 3.0, 'oro', 7.4)
    # la bocca aperta: il fondo acceso, il becco di sotto, poi quello di sopra che lo scavalca con l'uncino
    bocca = specchia(np.maximum(tondo(64, 80, 17.5, 1.0, 0.86), 74 - yy)); q.h = np.where(bocca < 0, 0.2, q.h); q.tinta(giu(bocca < 0), 'fuoco', 5.0); fuoco = giu(bocca < -1.2); q.luce[fuoco] = 0.34
    sotto = specchia(np.where(yy > 84, np.abs(xx - 64) - 10.5 * np.clip(1 - (yy - 84) / 22, 0, 1) ** 0.62, 9)); q.luce[giu(sotto < 1.4)] = 0; strato(sotto, 4, 1.4, 'oro', 4.0)
    y = np.clip((yy - 52) / 52, 0, 1); mezza = np.interp(y, (0, 0.14, 0.32, 0.50, 0.70, 0.86, 1.0), (4.0, 9.5, 12.6, 11.4, 7.6, 4.0, 0.4)); becco = np.where((yy > 52) & (yy < 104), np.abs(xx - 64) - mezza, 9); q.luce[giu(becco < 1.5)] = 0; strato(becco, 9, 3.8, 'oro', 7.8)
    q.h += gonfia(np.where((yy > 53) & (yy < 100), np.abs(xx - 64) - 1.6, 9), 1.6, 1.0); narice = specchia(linea([(56.5, 68), (59.0, 65.5)], 1.3)); q.h -= gonfia(narice, 1.2, 1.8); q.tinta(giu(narice < 0), 'nero', 1.0)
    crepe(q, 3); colature(q, 6, da=70, lunghe=50); return q.finisci(1.05, 1.1, 1.3)


def _uccello(cx, cy, m):
    """La fenice degli stendardi, un segno solo: le ali alzate, il corpo, tre penne di coda che si arricciano. Torna la distanza."""
    f = np.full((G, G), 9.0); x = lambda a: cx + a * m; y = lambda b: cy + b * m
    for s in (-1, 1):
        for k, (a, l) in enumerate(((16, 21), (34, 22), (52, 22), (71, 20), (92, 16))):
            b = np.radians(a); f = np.minimum(f, _foglia((x(s * (3.5 + k * 0.9)), y(-1 + k * 0.8)), (x(s * (3.5 + np.sin(b) * l)), y(-2 - np.cos(b) * l)), 2.5 * m, 0.55))
        p = [(x(s * a), y(b)) for a, b in ((0.5, 8), (3.5, 17), (9, 26), (14, 29), (17.5, 25.5), (15.0, 22))]; f = np.minimum(f, linea(p, 1.35 * m))
    f = np.minimum(f, linea([(x(0), y(8)), (x(0.4), y(20)), (x(-0.6), y(31)), (x(0), y(38))], 1.25 * m)); f = np.minimum(f, tondo(x(0), y(38.5), 2.7 * m, 0.8, 1.4))
    f = np.minimum(f, np.hypot((xx - x(0)) / 0.72, yy - y(3)) - 7.0 * m); f = np.minimum(f, linea([(x(0), y(-2)), (x(1.6), y(-8)), (x(0.4), y(-13))], 1.9 * m)); f = np.minimum(f, tondo(x(0.6), y(-14.5), 3.0 * m)); f = np.minimum(f, linea([(x(2.4), y(-15)), (x(6.0), y(-13.6)), (x(6.2), y(-11.4))], 0.9 * m))
    for a in (-34, -8, 18): b = np.radians(a); f = np.minimum(f, _foglia((x(0), y(-16)), (x(np.sin(b) * 8.5), y(-16 - np.cos(b) * 8.5)), 1.3 * m, 0.5))
    return f


def _fiamma(cx, cy, m):
    """Una fiamma: cinque lingue che partono dallo stesso ceppo e si piegano dalla stessa parte, la più alta nel mezzo; dentro, il vuoto della goccia."""
    f = np.hypot((xx - cx) / 1.0, (yy - cy - 12 * m) / 0.86) - 11.5 * m
    for p, larga in ((((0, 14), (-6, 2), (-3, -10), (4, -20), (1, -38)), 8.6), (((-6, 14), (-13, 4), (-14, -6), (-9, -14), (-13, -24)), 5.4), (((7, 14), (13, 4), (11, -5), (14, -12), (11, -21)), 5.4), (((-10, 16), (-18, 9), (-20, 0), (-17, -8)), 3.6), (((10, 16), (18, 10), (20, 2), (18, -5)), 3.6)):
        pp = np.array(p, float) * m; n = 16; s = np.linspace(0, len(p) - 1, n); xs = np.interp(s, range(len(p)), pp[:, 0]) + cx; ys = np.interp(s, range(len(p)), pp[:, 1]) + cy
        for i in range(n - 1): f = np.minimum(f, linea([(xs[i], ys[i]), (xs[i + 1], ys[i + 1])], larga * m * (1 - i / (n - 1)) ** 0.9))
    goccia = np.minimum(np.hypot((xx - cx - 1.0 * m) / 0.9, (yy - cy - 13 * m) / 1.1) - 4.6 * m, _foglia((cx + 1.0 * m, cy + 13 * m), (cx - 1.5 * m, cy - 6 * m), 4.4 * m, 0.1)); return np.maximum(f, -goccia)


def drappi():
    """Due stendardi da due metri per quattro: la fenice d'oro sul vermiglio, la fiamma rossa sul nero."""
    q = Quadro('sangue', 8.4); q.tinta(giu(xx >= 64), 'nero', 7.2); V._stoffa(q, 0, 64, 'oro', 7.4); V._stoffa(q, 64, 128, 'sangue', 9.0); grana = (fino(rumore(4)) - 0.5) * 1.0
    f = _uccello(32, 58, 1.34) + grana; q.tinta(giu(f < 0), 'oro', 9.0); q.tinta(giu((f < 0) & (f > -1.1)), 'oro', 6.0)
    f = _fiamma(96, 58, 1.22) + grana; q.tinta(giu(f < 0), 'sangue', 11.0); q.tinta(giu((f < 0) & (f > -1.2)), 'sangue', 8.0)
    for x0 in (0, 64):
        for y in (104, 112): m = giu((np.abs(yy - y) < 1.4) & (xx > x0 + 6) & (xx < x0 + 58) & ((xx + yy) % 8 < 5)); q.m[m] = NOMI.index('oro' if x0 == 0 else 'sangue'); q.b[m] = 7.6
    q.b += (rumore(2) - 0.5) * 1.8; colature(q, 14, da=60, lunghe=66); q.tinta(nube(16, 3) > 0.71, 'nero', piu=-2.4); return q.finisci(0.5, 1.2, 2.4)


def drappi_arsi():
    """Due teli passati nel fuoco: il rosso stinge nel bruno e nel nero, e l'orlo arde ancora."""
    q = Quadro('sangue', 8.0); V._stoffa(q, 0, 64, 'sangue', 6.0, 4); V._stoffa(q, 64, 128, 'nero', 5.0, 4); alto = np.arange(N)[:, None] / N; q.m[:, 64:] = NOMI.index('lacca'); q.b[:, 64:] -= 0.8
    q.b += (rumore(2) - 0.5) * 1.8; q.b -= alto * 2.6; arso = alto + (nube(32, 4) - 0.5) * 0.95; bruno = arso > 0.50; nero = arso > 0.64; q.tinta(bruno & ~nero, 'terra', 4.6); q.tinta(nero, 'nero', 4.4)
    buchi = nube(16, 3) + 0.16 * alto > 0.80; q.tinta(buchi, 'nero', 0.8); orlo = (np.abs(arso - 0.655) < 0.016) | (np.roll(buchi, 1, 0) ^ buchi); vivo = orlo & (rumore(4) > 0.62) & (alto > 0.3); q.tinta(vivo, 'fuoco', 5.0); q.luce[vivo] = 0.10
    colature(q, 14, da=30, lunghe=80); return q.finisci(0.5, 1.2, 2.0)


# ------------------------------------------------------------------ cenere, forni, fregi
def cenere():
    """Il suolo attorno al rogo: cenere, tizzoni spenti, e sotto qualcuno che non si è spento."""
    q = Quadro('grigio', 6.2); mucchi = nube(32, 4); q.h += fino(mucchi) * 3.0; q.tinta(mucchi < 0.44, 'nero', 6.0); q.tinta((nube(16, 3) > 0.62), 'terra', piu=-1.6); d, chi, n = sassi(144, 1.0); via = D.rng.random(n) < 0.24; c = via[chi]; calda = (D.rng.random(n) < 0.36)[chi]
    t = np.where(c, -(d - 1.0), 9.0); q.h = np.where(t < 0, fino(mucchi) * 2.0 + gonfia(t, 2.6, 2.2), q.h); m = giu(t < 0); q.tinta(m, 'nero', 3.4)
    crosta = fino(rumore(2)) * 0.6 + fino(rumore(4)) * 0.4; fessura = giu((t < -0.4) & calda & (np.abs(crosta - 0.5) < 0.055)); q.tinta(fessura, 'fuoco', 4.0); q.luce[fessura] = 0.12
    for _ in range(26): x, y, a, l = caso(0, 128), caso(0, 128), caso(0, 3.14), caso(2, 5); s = np.minimum.reduce([linea([(x + ox - np.cos(a) * l, y + oy - np.sin(a) * l), (x + ox + np.cos(a) * l, y + oy + np.sin(a) * l)], 0.7) for ox in (-128, 0, 128) for oy in (-128, 0, 128)]); q.h = np.where(s < 0, q.h + 1.0, q.h); q.tinta(giu(s < 0), 'nero', 2.6)
    return q.finisci(0.9, 1.6, 2.0)


def fornace():
    """Una bocca di forno: il telaio di ferro, l'arco, cinque sbarre e il fuoco dietro (più chiaro in basso, dove stanno le braci)."""
    q = Quadro('nero', 6.4); q.h += gonfia(scatola(1, 1, 127, 127, 2), 3, 1.8); vano = np.where(yy > 58, np.abs(xx - 64) - 50, np.hypot(xx - 64, (yy - 58) * 1.04) - 50); vano = np.maximum(vano, yy - 119); q.h = np.where(vano < 0, 0.0, q.h); m = giu(vano < 0)
    q.h += gonfia(np.abs(vano - 3.4) - 2.6, 1.8, 1.4) * (yy < 120)
    for a in np.linspace(0, np.pi, 8): t = tondo(64 - np.cos(a) * 56, 58 - np.sin(a) * 54, 2.2); q.h += gonfia(t, 2, 1.4); q.tinta(giu(t < 0), 'grigio', 7.0)
    for y in (76, 98):
        for x in (7, 121): t = tondo(x, y, 2.2); q.h += gonfia(t, 2, 1.4); q.tinta(giu(t < 0), 'grigio', 7.0)
    a = np.arange(N)[:, None] / N; lingue_ = np.abs(((np.arange(N)[None, :] + 5 * np.sin(a * 17) + rumore(16) * 14) % 21.33) - 10.67) / 10.67; caldo = np.clip(1.18 * (a - 0.10) + (lingue_ - 0.5) * 0.62 * (1.1 - a) + (nube(16, 3) - 0.5) * 0.5, 0.03, 0.98)
    q.tinta(m, 'fuoco', 3.0); q.luce = np.where(m, np.clip(caldo * 0.92 - 0.26, 0.02, 0.86), 0); fondo = m & (caldo < 0.20); q.luce[fondo] = 0; q.tinta(fondo, 'fuoco', 1.6)
    d, chi, n = sassi(100, 0.9); ceppo = giu((d > 1.1) & (yy > 100) & (vano < 0)) & (D.rng.random(n) < 0.7)[chi[2::4, 2::4]]; q.tinta(ceppo, 'nero', 2.4); q.luce[ceppo] = 0
    sbarre = np.full((G, G), 9.0)
    for x in (26, 45, 64, 83, 102): sbarre = np.minimum(sbarre, np.abs(xx - x) - 2.3)
    for y in (50, 92): sbarre = np.minimum(sbarre, np.abs(yy - y) - 2.0)
    sbarre = np.where(vano < 0, sbarre, 9); q.h = np.where(sbarre < 0, 1.6 + gonfia(sbarre, 1.8, 1.4), q.h); s = giu(sbarre < 0); q.tinta(s, 'nero', 4.6); q.luce[s] = 0; return q.finisci(1.05, 0.8, 1.0)


def _goccia(x, y):
    """La fiamma dei dischi: una lingua sola, panciuta sotto e con la punta che piega. Con tre lingue, da dieci metri, sembrava la zampa della Tigre."""
    s = np.linspace(0, 5, 26); via = [np.interp(s, range(6), k) for k in ((0.0, -1.3, -1.2, 0.5, 2.4, 2.4), (2.6, 0.7, -1.6, -3.5, -5.0, -7.2), (3.5, 3.1, 2.4, 1.7, 1.1, 0.5))]
    return np.minimum.reduce([tondo(x + a, y + b, r) for a, b, r in zip(*via)])


def lingue():
    """Le cimase della Fenice, a fasce come quelle delle nere (i dischi con la fiamma, le tegole piatte impilate), e sotto, alto due metri, il fregio: lingue di fiamma una dentro l'altra, di lacca su ferro."""
    q = Quadro('lacca', 3.9); q.h += gonfia(scatola(-2, 0.5, 130, 31.5, 0), 3, 1.0)
    for k in range(6):
        x = (k + 0.5) * 128 / 6; t = tondo(x, 16, 9.6); q.h += gonfia(t, 3, 1.6); q.h -= gonfia(np.abs(tondo(x, 16, 7.0)) - 0.7, 0.9, 0.9); f = _goccia(x, 16); q.h += gonfia(f, 1.6, 1.7); q.tinta(giu(f < 0), 'oro', 6.6)
    for k in range(5): a = 32 + k * 6.4; q.h += gonfia(scatola(-2, a + 0.4, 130, a + 6.0, 0), 1.6, 1.2 + 0.25 * (k % 2)); q.b[int(a):int(a + 6.4)] += caso(-0.9, 0.9)
    q.tinta((nube(32, 4) > 0.56) & (np.arange(N) < 64)[:, None], 'nero', piu=0.8)
    fregio = giu(yy >= 64); q.tinta(fregio, 'nero', 3.0)
    for y in (65, 119): q.h += gonfia(scatola(-1, y, 129, y + 7, 0), 3, 1.8); q.tinta(giu((yy >= y) & (yy < y + 7)), 'oro', 5.6)
    for k in range(-1, 5):
        for sx, forma, larga, materia, base in ((21, ((0, 0), (5, -9), (3, -17), (-3, -24), (-2, -31)), 5.6, 'oro', 4.8), (4, ((0, 0), (-6, -11), (-3, -23), (6, -32), (13, -38), (12, -45)), 9.0, 'lacca', 7.6), (12, ((0, 0), (3, -8), (9, -13), (9, -19)), 4.6, 'lacca', 6.0)):
            pp = np.array(forma, float); n = 18; s = np.linspace(0, len(forma) - 1, n); xs = np.interp(s, range(len(forma)), pp[:, 0]) + k * 32 + sx; ys = np.interp(s, range(len(forma)), pp[:, 1]) + 119
            d = np.minimum.reduce([linea([(xs[i], ys[i]), (xs[i + 1], ys[i + 1])], larga * (1 - i / (n - 1)) ** 0.85) for i in range(n - 1)]); d = np.where((yy > 72) & (yy < 119), d, 9)
            q.b[giu((d > 0) & (d < 1.8) & (yy > 73) & (yy < 118))] = 1.2; q.h = np.where(d < 0, 0.8 + gonfia(d, 5, 2.8), q.h); q.tinta(giu(d < 0), materia, base)
    crepe(q, 5, 24); q.tinta((nube(32, 4) > 0.68), 'nero', piu=-0.8); return q.finisci(1.1, 1.2, 1.4)


STRATI = [rosse, piume, fenice, drappi, drappi_arsi, cenere, fornace, lingue]
