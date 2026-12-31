# Le texture dei villaggi nello stile antico: la stessa mano, la stessa tavolozza e la stessa misura delle mura della Cripta (dipingi.py: 128 pixel ogni quattro metri), ma le
# materie di fuori: pietra a secco, assi nere inchiodate, intonaco sporco nel telaio, tegole, canne, stendardi, brace. Disegni nostri.
#   python3 tools/antico/villaggio.py [copia_grande.png]      (serve numpy; una decina di secondi)
# Scrive godot/texture/antico/villaggio.png (otto caselle per riga; l'alfa dice che cosa fa luce da sé). L'ordine è quello di `enum` in godot/script/cantiere.gd: si aggiunge in coda.
# Le ultime tre righe sono dei villaggi della Fenice e del Drago e del Borgo dell'Aurora: villaggio_fenice.py, villaggio_drago.py, villaggio_aurora.py, otto materie a testa.
# Una riga in più: `slices/vertical` in godot/texture/antico/villaggio.png.import.
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
import dipingi as D  # noqa: E402
from dipingi import G, N, NOMI, S, Quadro, colature, conci, crepe, gonfia, greca, linea, liscia, nube, rimpicciolisci, rumore, scatola, spirale, specchia, tondo, xx, yy  # noqa: E402

def giu(m): return rimpicciolisci(np.asarray(m, float)) > 0.5
def giro(d): return np.minimum(np.minimum(d, np.roll(d, G, 1)), np.roll(d, -G, 1))
def caso(a, b): return a + D.rng.random() * (b - a)
def fino(m): return np.kron(m, np.ones((S, S)))


def sassi(quanti, storto=0.9, seme=0):
    """Pietre a secco: ogni punto è un sasso, i bordi stanno a metà strada fra due. Torna la distanza dal bordo (pixel, positiva dentro) e il numero del sasso."""
    k = int(round(np.sqrt(quanti))); w = 128 / k; P = []
    for i in range(k):
        for j in range(k): P.append((((i + 0.5 * (j % 2)) + 0.5 + caso(-0.5, 0.5) * storto) * w, (j + 0.5 + caso(-0.5, 0.5) * storto) * w))
    P = np.array(P); f1 = np.full((G, G), 1e9); f2 = f1.copy(); chi = np.zeros((G, G), int); schiaccia = 0.82
    for n, (a, b) in enumerate(P):
        for ox in (-128, 0, 128):
            for oy in (-128, 0, 128):
                d = np.hypot((xx - a - ox) * schiaccia, yy - b - oy); meglio = d < f1; f2 = np.where(meglio, f1, np.minimum(f2, d)); chi = np.where(meglio, n, chi); f1 = np.where(meglio, d, f1)
    return (f2 - f1) * 0.5, chi, len(P)


# ------------------------------------------------------------------ pietra
def pietra():
    q = Quadro('grigio', 5.6); conci(q, [36, 28, 36, 28], [3, 2, 3, 4], 2.0, 3.4, 1.25); crepe(q, 6); colature(q, 14, lunghe=80)
    q.tinta(nube(32, 4) > 0.64, 'pietra', piu=-0.4); return q.finisci(1.0, 1.4, 2.0)


def secco():
    """Il piede dei castelli: massi spaccati e incastrati senza calce, e il muschio nelle fughe."""
    q = Quadro('grigio', 5.6); d, chi, n = sassi(25, 0.95); d = d + (fino(rumore(8)) - 0.5) * 2.2; q.h += gonfia(-(d - 0.9), 5.0, 2.0); toni = (D.rng.random(n) - 0.5) * 3.4; caldi = D.rng.random(n) < 0.34; piccolo = chi[S // 2::S, S // 2::S]; q.b += toni[piccolo]
    q.tinta(caldi[piccolo], 'pietra'); fuga = giu(d < 1.1); q.tinta(fuga, 'nero', 2.0); q.tinta(fuga & (nube(32, 3) > 0.52), 'muschio', 4.6); crepe(q, 7, 22, 0.6); return q.finisci(1.15, 1.5, 1.8)


def lastre():
    q = Quadro('grigio', 4.8); d, chi, n = sassi(16, 0.72); d = d + (fino(rumore(8)) - 0.5) * 1.6; q.h += gonfia(-(d - 0.8), 3.0, 1.1); q.b += ((D.rng.random(n) - 0.5) * 2.4)[chi[S // 2::S, S // 2::S]]; fuga = giu(d < 0.9); q.tinta(fuga, 'terra', 2.4)
    q.tinta(fuga & (nube(16, 3) > 0.55), 'muschio', 4.0); crepe(q, 9, 44, 0.9); q.b += (nube(64, 3) - 0.5) * 2.2; return q.finisci(0.95, 1.5, 1.8)


def ciottoli():
    q = Quadro('grigio', 4.8); d, chi, n = sassi(100, 0.8); q.h += gonfia(-(d - 0.6), 4.0, 1.6); q.b += ((D.rng.random(n) - 0.5) * 3.0)[chi[S // 2::S, S // 2::S]]; q.tinta((D.rng.random(n) < 0.25)[chi[S // 2::S, S // 2::S]], 'terra', piu=1.0); q.tinta(giu(d < 0.7), 'nero', 2.0); return q.finisci(1.1, 1.3, 1.6)


def graffi():
    """Una lastra sola con l'artigliata della Tigre: tre solchi, profondi come un braccio."""
    q = Quadro('grigio', 5.2); q.h += gonfia(scatola(1, 1, 127, 127, 2), 4, 1.3); crepe(q, 8, 50, 0.8); fondo = np.zeros((G, G))
    for k, (x, l) in enumerate(((30, 104), (60, 118), (91, 100))):
        p = [(x + 16 - t * 32 + 5 * np.sin(t * 3 + k), 8 + t * l) for t in np.linspace(0, 1, 14)]; t = np.clip((yy - 8) / l, 0, 1); d = linea(p, 0.0) - 6.4 * np.sin(np.pi * np.clip(t * 0.94 + 0.04, 0, 1)) ** 0.7
        q.h -= gonfia(d, 5, 3.0); q.h += gonfia(np.abs(d - 1.6) - 1.4, 1.4, 0.8); fondo = np.maximum(fondo, d < -2.6)
    q.tinta(giu(fondo), 'nero', 2.6); return q.finisci(1.1, 1.4, 1.8)


# ------------------------------------------------------------------ legno e intonaco
def assi():
    """Le assi nere dei castelli del nord: affumicate, sovrapposte, coi regoli ritti e i chiodi."""
    q = Quadro('nero', 9.0)
    for k in range(10):
        y0 = k * 12.8; q.h += np.where((yy >= y0) & (yy < y0 + 12.8), 0.4 + 1.5 * (yy - y0) / 12.8, 0); q.b[int(y0):int(y0 + 12.8)] += caso(-1.3, 1.3)
        for _ in range(2): x = caso(0, 128); q.h -= gonfia(np.maximum(np.abs((xx - x + 64) % 128 - 64) - 0.5, np.abs(yy - y0 - 6.4) - 6.2), 0.6, 0.9)
    vena = np.repeat(rumore(1)[:, :1], N, 1) * 0.6 + np.repeat(rumore(2)[:, ::16], 16, 1)[:, :N] * 0.4; q.b += (vena - 0.5) * 4.2; q.tinta(nube(32, 4) > 0.62, 'terra', piu=-2.4)
    for x in (16, 48, 80, 112):
        q.h += gonfia(np.abs(xx - x) - 2.2, 1.6, 1.5); q.tinta(giu(np.abs(xx - x) < 2.4), 'nero', 6.4)
        for k in range(10): t = tondo(x, k * 12.8 + 6.4, 1.5); q.h += gonfia(t, 1.4, 1.2); q.tinta(giu(t < 0), 'grigio', 7.0)
    return q.finisci(1.1, 1.2, 1.6)


def ritte():
    """Assi ritte, larghe, con le fasce di ferro: porte, cancelli, palizzate."""
    q = Quadro('terra', 5.6)
    for k in range(6): a, b = k * 128 / 6, (k + 1) * 128 / 6; q.h += gonfia(scatola(a + 0.6, -2, b - 0.6, 130, 0), 2.2, 1.3); q.b[:, int(a):int(b)] += caso(-1.2, 1.2)
    vena = np.repeat(rumore(1)[:1, :], N, 0) * 0.65 + np.repeat(rumore(2)[::16, :], 16, 0)[:N] * 0.35; q.b += (vena - 0.5) * 4.4; crepe(q, 4)
    for y in (18, 64, 110):
        d = np.abs(yy - y) - 5.0; q.h = np.where(d < 0, 2.2 + gonfia(d, 1.6, 0.8), q.h); q.tinta(giu(d < 0), 'nero', 6.6)
        for x in np.arange(8, 128, 16): t = tondo(x, y, 2.4); q.h += gonfia(t, 2.2, 1.4); q.tinta(giu(t < 0), 'grigio', 6.4)
    colature(q, 10, da=20, lunghe=50); return q.finisci(1.05, 1.2, 1.7)


def trave():
    q = Quadro('terra', 4.6)
    for k in range(4): q.h += gonfia(scatola(-1, k * 32 + 0.6, 129, k * 32 + 31.4, 0), 4, 1.8)
    vena = np.repeat(rumore(1)[:, :1], N, 1) * 0.6 + np.repeat(rumore(2)[:, ::16], 16, 1)[:, :N] * 0.4; q.b += (vena - 0.5) * 4.6; q.tinta(nube(32, 3) > 0.58, 'nero', piu=2.2); crepe(q, 5, 30); return q.finisci(1.1, 1.3, 1.5)


def _intonaco(q, buchi=0.70):
    q.h += fino(nube(16, 3)) * 1.0; largo = nube(64, 3); q.b += (largo - 0.5) * 3.6; crepe(q, 9, 46, 0.9); rotto = nube(32, 4) + 0.10 * np.linspace(-1, 1, N)[:, None] > buchi; q.h = np.where(fino(rotto) > 0.5, q.h - 1.4, q.h); q.tinta(rotto, 'terra', 5.0)
    canne = (np.arange(N) % 5 < 2)[None, :] & rotto; q.b[canne] += 1.6; colature(q, 20, 'terra', -1.5, lunghe=80); return q


def calce():
    q = Quadro('osso', 9.6); _intonaco(q); return q.finisci(1.0, 1.3, 2.4)


def telaio():
    """Intonaco dentro un telaio di travi nere, coi puntoni in croce."""
    q = Quadro('osso', 9.6); _intonaco(q, 0.74); legno = np.full((G, G), 9.0)
    for y in (0, 64, 128): legno = np.minimum(legno, np.abs(yy - y) - 4.6)
    for x in (0, 64, 128): legno = np.minimum(legno, np.abs(xx - x) - 4.2)
    legno = np.minimum(legno, linea([(4, 60), (60, 4)], 3.0)); legno = np.minimum(legno, linea([(68, 124), (124, 68)], 3.0)); q.h = np.where(legno < 0, 2.4 + gonfia(legno, 2.4, 1.2), q.h); q.tinta(giu(legno < 0), 'nero', 7.0)
    for x in (0, 64, 128):
        for y in (0, 64, 128): t = tondo(x, y, 2.2); q.h += gonfia(t, 2, 1.4); q.tinta(giu(t < 0), 'grigio', 7.0)
    return q.finisci(1.05, 1.3, 2.0)


# ------------------------------------------------------------------ tetti
def _tegole(materia, base, altra, quanta=0.60):
    q = Quadro(materia, base); w = 10.667; h = 12.8
    for r in range(10):
        y0 = r * h; dentro = (yy >= y0) & (yy < y0 + h); q.h += np.where(dentro, 0.3 + 1.7 * (yy - y0) / h, 0)
        for k in range(12): q.b[int(y0):int(y0 + h), int(k * w):int((k + 1) * w)] += caso(-1.1, 1.1)
    c = np.abs((xx % w) - w / 2); q.h += np.sqrt(np.clip(1 - (c / 3.4) ** 2, 0, 1)) * 2.4; q.h += np.where(c < 3.6, 0, 0.5 * np.clip((c - 3.6) / 1.7, 0, 1)); q.tinta(giu((c > 3.4) & (c < 4.2)), None, piu=-2.0)
    for r in range(10): q.tinta(giu(np.abs(yy - r * h - 0.6) < 0.8), 'nero', 2.4)
    m = nube(32, 4); q.tinta(m > quanta, altra, piu=-0.4); return q.finisci(1.05, 1.2, 1.8)


def tegole(): return _tegole('grigio', 3.7, 'muschio', 0.70)


def colmo():
    """Le cimase dei tetti, a fasce da 32 pixel: i dischi in fila (col segno dell'artiglio), le tegole piatte impilate, e di nuovo."""
    q = Quadro('grigio', 4.2)
    for y0 in (0, 64):
        q.h += gonfia(scatola(-2, y0 + 0.5, 130, y0 + 31.5, 0), 3, 1.0)
        for k in range(6):
            x = (k + 0.5) * 128 / 6; t = tondo(x, y0 + 16, 9.6); q.h += gonfia(t, 3, 1.6); q.h -= gonfia(np.abs(tondo(x, y0 + 16, 7.0)) - 0.7, 0.9, 0.9)
            for s in (-3.2, 0, 3.2): q.h += gonfia(linea([(x + s + 1.6, y0 + 11.5), (x + s - 1.6, y0 + 20.5)], 0.9), 1.0, 1.0)
        for k in range(5): a = y0 + 32 + k * 6.4; q.h += gonfia(scatola(-2, a + 0.4, 130, a + 6.0, 0), 1.6, 1.2 + 0.25 * (k % 2)); q.b[int(a):int(a + 6.4)] += caso(-0.9, 0.9)
    q.tinta(nube(32, 4) > 0.72, 'muschio', piu=-0.3); crepe(q, 4, 24); return q.finisci(1.1, 1.2, 1.5)


def paglia():
    q = Quadro('oro', 4.6)
    for r in range(5):
        y0 = r * 25.6; q.h += np.where((yy >= y0) & (yy < y0 + 25.6), 1.8 * (yy - y0) / 25.6, 0)
    fili = np.repeat(rumore(1)[:1, :], N, 0) * 0.5 + rumore(2) * 0.2 + np.repeat(rumore(1)[::8, :], 8, 0)[:N] * 0.3; q.b += (fili - 0.5) * 6.0; q.tinta(nube(32, 3) > 0.50, 'terra', piu=1.2); return q.finisci(1.1, 1.6, 2.0)


# ------------------------------------------------------------------ la tigre
def tigre():
    """Il ceffo della Tigre sulle teste dei tetti e sulle chiavi delle porte: di pietra, non una faccia allegra: arcate basse, naso arricciato, zanne lunghe, strisce incise."""
    q = Quadro('grigio', 5.0); q.h += gonfia(scatola(2, 2, 126, 126, 3), 5, 1.3) - gonfia(scatola(10, 10, 118, 118, 4), 3, 1.4); f = np.zeros((G, G))
    def su(d, bordo, alto):
        nonlocal f
        f = np.maximum(f, gonfia(d, bordo, alto))
    su(tondo(64, 60, 41, 1.0, 0.92), 24, 2.4); su(tondo(30, 26, 11, 0.9, 1.1), 7, 2.4); f = f - gonfia(tondo(30, 27, 6.4, 0.9, 1.1), 4, 1.4)                             # testa e orecchie tonde
    for k in range(5): a = -0.5 + k * 0.42; su(linea([(64 - np.cos(a) * 38, 66 + np.sin(a) * 34), (64 - np.cos(a) * 53, 68 + np.sin(a) * 47)], 3.6), 4, 1.9)             # i ciuffi delle guance
    su(linea([(26, 44), (40, 49), (52, 55), (60, 66)], 5.4), 5, 3.4); f = f - gonfia(tondo(45, 62, 8.4, 1.25, 0.72), 3, 1.8); f = f + gonfia(tondo(46, 62.5, 5.2, 1.2, 0.75), 4, 1.9)              # le arcate che cadono verso il naso
    su(linea([(64, 40), (64, 72)], 6.6), 6, 3.3); su(tondo(64, 77, 9.4, 1.15, 0.72), 5, 4.0); su(tondo(52, 87, 11.5, 1.1, 0.85), 8, 3.4)                                    # il ponte, il naso, i cuscini del muso
    for s in (0, 5, 10): f = f - gonfia(linea([(64, 56 + s), (54, 53 + s)], 0.9), 1.2, 0.8)                                                                                  # il naso arricciato
    bocca = scatola(40, 91, 88, 112, 6); f = f * (1 - liscia(1, -1, bocca)) + 0.2 * liscia(1, -1, bocca)
    for x, l, w in ((46.5, 21, 4.4), (55.5, 7, 2.9), (61.5, 7, 2.9)): d = np.where((yy > 90) & (yy < 91 + l), np.abs(xx - x) - w * np.clip(1 - (yy - 91) / l, 0, 1), 9); f = np.maximum(f, gonfia(d, 2, 2.6))
    d = np.where((yy > 98) & (yy < 112), np.abs(xx - 53) - 3.4 * np.clip((yy - 97) / 14, 0, 1), 9); f = np.maximum(f, gonfia(d, 2, 2.2)); f = specchia(f); pieno = giu(f > 0.35); q.h += f; q.tinta(pieno, 'grigio', 7.0)
    strisce = np.full((G, G), 9.0)
    for p in ([(64, 22), (64, 36)], [(56, 21), (53, 34)], [(48, 23), (43, 34)], [(22, 58), (33, 57)], [(21, 69), (32, 67)], [(25, 80), (35, 76)]): strisce = np.minimum(strisce, linea(p, 1.7))
    strisce = specchia(strisce); q.h -= gonfia(strisce, 1.5, 1.3); q.tinta(giu(strisce < -0.2) & pieno, 'nero', 3.4); q.tinta(giu((specchia(bocca) < -0.5) & (f < 0.6)), 'nero', 1.4)
    occhio = specchia(tondo(46, 62.5, 2.9, 1.2, 0.9)); q.tinta(giu(occhio < 0), 'fuoco'); q.luce[giu(occhio < 0)] = 0.5; crepe(q, 4); colature(q, 6, da=64, lunghe=60); return q.finisci(1.05, 1.2, 1.4)


def _artigliata(q, x0, chiaro, base):
    for k, (dx, a, b) in enumerate(((-13, 26, 92), (0, 18, 104), (13, 28, 90))):
        p = [(x0 + dx + 9 - t * 18 + 3 * np.sin(t * 3.2 + k), a + t * (b - a)) for t in np.linspace(0, 1, 12)]; t = np.clip((yy - a) / (b - a), 0, 1); d = linea(p, 0.0) - 4.3 * np.sin(np.pi * np.clip(t * 0.95 + 0.03, 0, 1)) ** 0.8; d = d + (fino(rumore(4)) - 0.5) * 2.0; q.tinta(giu(d < 0), chiaro, base)


def _stoffa(q, x0, x1, orlo, base_orlo, pieghe=3):
    d = np.arange(x0, x1); q.b[:, d] += np.sin((d - x0) / (x1 - x0) * 2 * np.pi * pieghe)[None, :] * 1.5
    for a in (x0 + 3, x1 - 4): q.tinta(giu(np.abs(xx - a) < 1.5), orlo, base_orlo)
    q.tinta(giu((yy < 5) & (xx > x0) & (xx < x1)), orlo, base_orlo)


def stendardi():
    """Due stendardi della Tigre Bianca, da due metri per quattro: l'artigliata di sangue sul bianco, e quella d'osso sul nero."""
    q = Quadro('osso', 10.4); q.tinta(giu(xx >= 64), 'nero', 7.0); _stoffa(q, 0, 64, 'nero', 5.0); _stoffa(q, 64, 128, 'sangue', 8.0); _artigliata(q, 32, 'sangue', 9.0); _artigliata(q, 96, 'osso', 11.0)
    q.b += (rumore(2) - 0.5) * 1.8; colature(q, 16, da=60, lunghe=66); q.tinta(nube(16, 3) > 0.70, 'terra', piu=-1.6); return q.finisci(0.5, 1.2, 2.4)


def tele():
    """Due tele chiare: il teschio della Tigre a inchiostro, e le strisce."""
    q = Quadro('osso', 10.0); _stoffa(q, 0, 64, 'nero', 5.0); _stoffa(q, 64, 128, 'sangue', 6.0); x = np.abs(xx - 32); f = np.minimum(np.hypot(x / 1.0, (yy - 44) / 0.9) - 17, np.maximum(x - (13 - (yy - 56) * 0.10), np.maximum(56 - yy, yy - 76)))
    f = np.minimum(f, np.hypot((x - 17) / 0.8, (yy - 52) / 0.6) - 9); f = np.maximum(f, -(np.hypot((x - 8.2) / 1.05, (yy - 48) / 0.8) - 6.2)); f = np.maximum(f, -np.maximum(x - (yy - 56) * 0.36, np.maximum(56 - yy, yy - 67))); denti = np.where((yy > 74) & (yy < 95), np.abs(x - 8.6) - 3.0 * np.clip(1 - (yy - 75) / 19, 0, 1), 9)
    for k in (2.0, 5.0): denti = np.minimum(denti, np.where((yy > 74) & (yy < 82), np.abs(x - k) - 1.2, 9))
    q.tinta(giu((np.minimum(f, denti) + (fino(rumore(4)) - 0.5) * 1.2 < 0) & (xx < 64)), 'nero', 3.4)
    for k in range(7):
        s = -1 if k % 2 else 1; y0 = 14 + k * 15; p = [(96 + s * 27 - s * t * 33, y0 + 7 * np.sin(t * 2.6)) for t in np.linspace(0, 1, 10)]; t = np.clip((96 + s * 27 - xx) * s / 33, 0, 1); q.tinta(giu((linea(p, 0.0) - 4.2 * np.sqrt(np.clip(1 - t, 0, 1)) < 0) & (xx > 66) & (xx < 126)), 'nero', 3.6)
    q.b += (rumore(2) - 0.5) * 1.6; q.tinta(nube(16, 3) > 0.68, 'terra', piu=-1.4); colature(q, 16, da=50, lunghe=76); return q.finisci(0.5, 1.2, 2.4)


# ------------------------------------------------------------------ porte, finestre, roba
def _grata(q, luce):
    q.h += gonfia(scatola(1, 1, 127, 127, 1), 3, 1.6); vano = np.minimum(scatola(9, 9, 61, 119, 0), scatola(67, 9, 119, 119, 0)); q.h = np.where(vano < 0, 0.0, q.h); carta = giu(vano < 0); q.tinta(carta, 'oro' if luce else 'osso', 9.0 if luce else 4.6)
    if luce:
        r = np.hypot((np.arange(N)[None, :] - 63.5) / 1.1, np.arange(N)[:, None] - 78) / 64; c = np.clip(0.86 - 0.62 * r + (nube(32, 3) - 0.5) * 0.5, 0.06, 0.95); q.luce = np.where(carta, c * 0.62, 0.0)
    else: q.b += (nube(32, 3) - 0.5) * 3.4; q.tinta(carta & (nube(16, 3) > 0.62), 'nero', 1.6)
    reg = np.full((G, G), 9.0)
    for x in (22, 35, 48, 80, 93, 106): reg = np.minimum(reg, np.abs(xx - x) - 1.5)
    for y in (31, 53, 75, 97): reg = np.minimum(reg, np.abs(yy - y) - 1.5)
    reg = np.where(vano < 0, reg, 9); q.h = np.where(reg < 0, 1.0 + gonfia(reg, 1.2, 0.8), q.h); m = giu(reg < 0); q.tinta(m, 'nero', 5.0); q.luce[m] = 0; return q


def finestra(): return _grata(Quadro('terra', 3.6), True).finisci(1.0, 1.0, 1.4)
def finestra_buia(): return _grata(Quadro('terra', 3.6), False).finisci(1.0, 1.2, 1.6)


def portone():
    """Due battenti fasciati di ferro, i chiodi a file, due anelli in bocca alla Tigre."""
    q = Quadro('terra', 5.2)
    for k in range(8): q.h += gonfia(scatola(k * 16 + 0.5, -2, k * 16 + 15.5, 130, 0), 1.8, 1.0); q.b[:, k * 16:k * 16 + 16] += caso(-1.0, 1.0)
    vena = np.repeat(rumore(1)[:1, :], N, 0); q.b += (vena - 0.5) * 3.6; q.h -= gonfia(np.abs(xx - 64) - 0.9, 1.0, 1.8); ferro = np.minimum(np.minimum(np.abs(xx - 4) - 4.5, np.abs(xx - 124) - 4.5), np.minimum(np.abs(xx - 56) - 4.0, np.abs(xx - 72) - 4.0))
    for y in (5, 34, 94, 123): ferro = np.minimum(ferro, np.abs(yy - y) - 5.0)
    q.h = np.where(ferro < 0, 1.8 + gonfia(ferro, 1.6, 0.8), q.h); q.tinta(giu(ferro < 0), 'nero', 6.8)
    for x in (14, 25, 36, 47, 81, 92, 103, 114):
        for y in (5, 34, 94, 123): t = tondo(x, y, 2.6); q.h += gonfia(t, 2.4, 1.6); q.tinta(giu(t < 0), 'grigio', 7.0)
    for x in (32, 96): t = tondo(x, 60, 9); q.h += gonfia(t, 4, 2.2); q.tinta(giu(t < 0), 'bronzo', 6.4); a = np.abs(tondo(x, 70, 8.5)) - 1.8; q.h = np.maximum(q.h, 3.0 * (a < 0) + gonfia(a, 1.6, 1.4)); q.tinta(giu(a < 0), 'nero', 8.0)
    colature(q, 12, da=36, lunghe=60); return q.finisci(1.05, 1.2, 1.6)


def canne():
    """Otto canne di bambù ritte, vecchie: il verde se n'è andato, restano i nodi e le bruciature."""
    q = Quadro('osso', 5.4)
    for k in range(8):
        a = k * 16; q.h += np.sqrt(np.clip(1 - ((xx - a - 8) / 7.8) ** 2, 0, 1)) * 3.4; m = ('osso', 'muschio', 'osso', 'terra')[(k * 3) % 4]; q.tinta(giu((xx >= a) & (xx < a + 16)), m, 5.6 + caso(-0.8, 0.8)); s = caso(0, 30)
        for j in range(5): y = (s + j * 29) % 128; d = np.maximum(np.abs((yy - y + 64) % 128 - 64) - 1.3, np.abs(xx - a - 8) - 7.8); q.h += gonfia(d, 1.4, 1.1); q.tinta(giu(d < 0), 'nero', 4.6)
    q.tinta(nube(32, 4) > 0.60, 'nero', piu=-1.0); vena = np.repeat(rumore(1)[:1, :], N, 0); q.b += (vena - 0.5) * 2.6; return q.finisci(1.05, 1.2, 1.6)


def tendone():
    q = Quadro('osso', 6.6); a = giu((xx % 32) < 16); q.tinta(a, 'sangue', 5.4); q.b += (rumore(2) - 0.5) * 1.6 + (nube(32, 3) - 0.5) * 4.0
    for x, y, w, h, m in ((12, 20, 26, 20, 'terra'), (70, 62, 24, 30, 'nero'), (98, 12, 20, 22, 'terra'), (28, 92, 30, 18, 'blu')):
        d = scatola(x, y, x + w, y + h, 1); q.tinta(giu(d < 0), m, 5.4); q.h += gonfia(d, 1.5, 0.7); punti = (np.abs(d + 1.6) < 0.7) & (((xx + yy) % 5) < 2.4); q.tinta(giu(punti), 'osso', 9)
    colature(q, 12, lunghe=70); return q.finisci(0.7, 1.3, 2.0)


def brace():
    q = Quadro('nero', 4.6); d, chi, n = sassi(64, 0.95); q.h += gonfia(-(d - 0.7), 4.0, 2.2); q.b += ((D.rng.random(n) - 0.5) * 2.4)[chi[S // 2::S, S // 2::S]]; caldo = rimpicciolisci(np.clip(1.5 - d, 0, 1.5)) / 1.5 * np.clip(nube(32, 3) * 2.6 - 0.95, 0, 1); m = caldo > 0.26; q.tinta(m, 'fuoco'); q.luce = np.where(m, np.clip(caldo * 0.7, 0.05, 0.7), 0); return q.finisci(1.1, 1.0, 1.2)


def carte():
    """Otto strisce di carta coi segni a pennello e il sigillo rosso (segni inventati): si incollano alle porte e pendono dalle corde."""
    q = Quadro('osso', 9.0); q.b += (rumore(2) - 0.5) * 1.6
    for k in range(8):
        x = k * 16 + 8; q.tinta(giu(np.abs(xx - x) > 6.6) & (np.abs(np.arange(N) - x + 0.5) <= 8)[None, :], 'nero', 1.5)
        for j in range(4):
            y = 16 + j * 22
            for _ in range(int(D.rng.integers(3, 6))): a = (x + caso(-4.2, 4.2), y + caso(-7, 7)); b = (np.clip(a[0] + caso(-6, 6), x - 5, x + 5), a[1] + caso(-6, 6)) if D.rng.random() < 0.6 else (np.clip(a[0] + caso(5, 9) * (1 if a[0] < x else -1), x - 5, x + 5), a[1] + caso(-1, 1)); q.tinta(giu(linea([a, b], caso(0.6, 1.1)) < 0), 'nero', 2.4)
        q.tinta(giu(scatola(x - 4, 106, x + 4, 114, 0.5) < 0), 'sangue', 9.0)
    q.tinta(nube(32, 3) > 0.62, 'terra', piu=2.4); return q.finisci(0.4, 1.0, 1.6)


def ceppi():
    q = Quadro('nero', 2.0)
    for r in range(6):
        for k in range(6):
            x, y, g = (k * 21.3 + (10.6 if r % 2 else 0) + caso(-1.5, 1.5)) % 128, r * 21.3 + 10 + caso(-1.5, 1.5), caso(8.6, 10.6)
            for ox in (-128, 0, 128):
                t = tondo(x + ox, y, g); m = giu(t < 0)
                if not m.any(): continue
                q.h = np.where(t < 0, gonfia(t, 3, 1.6), q.h); q.tinta(m, 'terra', 7.4 + caso(-1.2, 1.2)); q.tinta(giu(np.abs(t + 1.2) < 1.2), 'terra', 3.2)
                for a in (3.0, 5.4, 7.6): q.tinta(giu(np.abs(np.hypot(xx - x - ox - 0.8, yy - y) - a) < 0.55), None, piu=-1.8)
    return q.finisci(1.0, 1.2, 1.4)


def scaffale():
    """Tre ripiani con quello che si vende in un posto così: vasi, teschi piccoli, fasci d'erbe, coltelli. In ombra, dipinto."""
    q = Quadro('nero', 3.0); q.b += (nube(32, 3) - 0.5) * 1.6
    for r in range(3):
        y1 = (r + 1) * 42.6; d = scatola(-2, y1 - 5, 130, y1, 0); q.h = np.where(d < 0, 2.0 + gonfia(d, 1.5, 0.8), q.h); q.tinta(giu(d < 0), 'terra', 5.4); x = 5.0
        while x < 120:
            che = int(D.rng.integers(0, 5)); w = caso(9, 15)
            if che <= 1:
                h = caso(14, 26); t = np.minimum(np.hypot((xx - x - w / 2) / (w * 0.48), (yy - y1 + 5 + h * 0.42) / (h * 0.44)) * w * 0.48 - w * 0.48, scatola(x + w * 0.30, y1 - 5 - h, x + w * 0.70, y1 - 5 - h * 0.6, 1)); q.h = np.where(t < 0, 1.0 + gonfia(t, 5, 2.4), q.h); q.tinta(giu(t < 0), ('lacca', 'giada', 'pietra', 'blu')[int(D.rng.integers(0, 4))], 6.4)
            elif che == 2:
                t = np.minimum(tondo(x + w / 2, y1 - 14, 7.5), scatola(x + w / 2 - 4.4, y1 - 11, x + w / 2 + 4.4, y1 - 5, 2)); q.h = np.where(t < 0, gonfia(t, 5, 2.2), q.h); q.tinta(giu(t < 0), 'osso', 7.4); o = np.minimum(tondo(x + w / 2 - 3, y1 - 13, 2.1), tondo(x + w / 2 + 3, y1 - 13, 2.1)); q.tinta(giu(o < 0), 'nero', 1.0)
            elif che == 3:
                for j in range(5): a = x + 2 + j * (w - 4) / 4; t = linea([(a, y1 - 36), (x + w / 2 + (a - x - w / 2) * 1.3, y1 - 12)], 1.2); q.h = np.where(t < 0, gonfia(t, 1.2, 1.6), q.h); q.tinta(giu(t < 0), 'muschio', 6.6)
            else: t = np.where((yy > y1 - 32) & (yy < y1 - 12), np.abs(xx - x - w / 2) - 2.2 * np.clip((yy - y1 + 33) / 16, 0, 1), 9); q.h = np.where(t < 0, gonfia(t, 1.5, 2), q.h); q.tinta(giu(t < 0), 'grigio', 9.0); t = scatola(x + w / 2 - 1.8, y1 - 13, x + w / 2 + 1.8, y1 - 5, 0); q.tinta(giu(t < 0), 'terra', 5)
            x += w + caso(1, 4)
    return q.finisci(1.0, 1.1, 1.4)


def fregio():
    q = Quadro('grigio', 5.4)
    for y in (0, 64): q.h += gonfia(scatola(-1, y + 1, 129, y + 9, 0), 3, 1.6) + gonfia(scatola(-1, y + 55, 129, y + 63, 0), 3, 1.6); greca(q, y + 14, 36, 32, 4.4, 1.5)
    q.tinta(giu((yy % 64 > 11) & (yy % 64 < 53)), 'nero', 4.6); crepe(q, 5); return q.finisci(1.1, 1.2, 1.4)


# ------------------------------------------------------------------ la Bestia, e il bambù vivo
def osso():
    """L'osso grande: poroso, spaccato per il lungo, terra nelle crepe."""
    q = Quadro('osso', 9.8); vena = np.repeat(rumore(1)[:1, :], N, 0) * 0.35 + np.repeat(rumore(2)[::16, :], 16, 0)[:N] * 0.65; q.b += (vena - 0.5) * 3.0 + (nube(64, 3) - 0.5) * 3.4
    for _ in range(60): x, y, r = caso(0, 128), caso(0, 128), caso(0.6, 1.7); d = np.minimum.reduce([tondo(x + ox, y + oy, r, 1, 1.7) for ox in (-128, 0, 128) for oy in (-128, 0, 128)]); q.h -= gonfia(d, 1.0, 0.9)
    for _ in range(6):
        x, y = caso(0, 128), caso(0, 128); p = [(x + caso(-4, 4), y + k * 9) for k in range(int(caso(3, 8)))]; d = linea(p, 0.7); d = np.minimum(d, linea([(a, b - 128) for a, b in p], 0.7)); q.h -= gonfia(d, 1.0, 1.4); q.tinta(giu(d < 0.1), 'terra', 3.0)
    q.tinta(nube(32, 4) > 0.75, 'terra', piu=-1.0); return q.finisci(1.1, 1.3, 2.0)


def corteccia():
    q = Quadro('nero', 6.6); d, chi, n = sassi(64, 0.9); solchi = np.abs(((xx + 5 * np.sin(yy / 128 * 4 * np.pi) + fino(nube(16, 3)) * 14) % 12.8) - 6.4); q.h += np.clip(solchi / 4, 0, 1) * 1.8 + gonfia(-(d - 0.5), 4, 0.8)
    q.tinta(giu(solchi < 1.0), 'nero', 2.6); q.tinta(nube(32, 4) > 0.56, 'terra', piu=-1.0); q.tinta(nube(32, 4) > 0.68, 'muschio', piu=-0.8); return q.finisci(1.1, 1.3, 1.6)


def foglie():
    """Un ramo di bambù: foglie lunghe che pendono. È la materia ritagliata (Cantiere.FOGLIE): dove l'alfa è zero non c'è niente."""
    q = Quadro('muschio', 5.4); pieno = np.zeros((N, N), bool)
    for giro_ in range(3):
        for k in range(26):
            x0, y0 = 64 + caso(-44, 44), 10 + caso(0, 66); a = caso(0.15, 1.35) * (1 if x0 > 64 + caso(-20, 20) else -1); l = caso(22, 40); p = [(x0 + np.sin(a) * l * t, y0 + np.cos(a * (1 - 0.4 * t)) * l * t) for t in np.linspace(0, 1, 8)]
            t = np.clip(np.hypot(xx - x0, yy - y0) / l, 0, 1); d = linea(p, 0.0) - 2.9 * np.sin(np.pi * np.clip(t * 0.94 + 0.05, 0, 1)) ** 0.8; m = giu(d < 0); m[:, :2] = m[:, -2:] = False; m[:2] = m[-2:] = False
            q.h = np.where(fino(m) > 0.5, gonfia(d, 2.2, 1.2), q.h); q.b[m] = 4.2 + giro_ * 1.3 + caso(-0.8, 0.8); q.m[m] = NOMI.index('muschio' if D.rng.random() < 0.8 else 'oro'); pieno |= m
    for a, b in (((64, 0), (58, 60)), ((60, 26), (24, 58)), ((61, 34), (104, 66))): m = giu(linea([a, b], 0.9) < 0); q.tinta(m & ~pieno, 'terra', 5.0); pieno |= m
    im = q.finisci(0.8, 1.0, 1.0); im[..., 3] = np.where(pieno, 255, 0); im[~pieno, :3] = (20, 26, 8); return im


def corda():
    """La fune di paglia dei luoghi che non si attraversano: trefoli storti."""
    q = Quadro('osso', 6.0); f = ((xx + yy * 1.0) % 21.333) / 21.333; q.h += np.sqrt(np.clip(1 - ((f - 0.5) * 2.05) ** 2, 0, 1)) * 3.0; fili = rumore(2) * 0.4 + rumore(1) * 0.6; q.b += (fili - 0.5) * 4.0; q.tinta(giu((f < 0.06) | (f > 0.95)), 'terra', 2.4); q.tinta(nube(32, 3) > 0.6, 'terra', piu=1.0); return q.finisci(1.0, 1.4, 1.6)


def acqua_nera():
    q = Quadro('ardesia', 2.6); y, x = np.mgrid[0:N, 0:N] * 2 * np.pi / N; c = sum(np.sin(a * x + b * y + f + 1.1 * np.sin(b * x - a * y + f)) for a, b, f in ((1, 2, 0), (2, -1, 1.7), (-1, 3, 4), (3, 1, 2.2))); q.b += np.clip(0.5 - np.abs(c) / 3, 0, 1) * 5; return q.finisci(0.0, 0.8, 1.0)


# ------------------------------------------------------------------ comuni agli altri due villaggi
def lacca():
    """Legno laccato di rosso: la vernice si è spaccata lungo la vena e dove manca si vede il nero di sotto."""
    q = Quadro('lacca', 8.0); vena = np.repeat(rumore(1)[:1, :], N, 0) * 0.5 + np.repeat(rumore(2)[:1, :], N, 0) * 0.5; q.b += (vena - 0.5) * 2.6 + (nube(64, 3) - 0.5) * 2.4
    for x in (0, 42.6, 85.3): d = giro(np.abs(xx - x) - 0.9); q.h -= gonfia(d, 1.2, 1.6); q.tinta(giu(d < 0), 'nero', 2.6)
    via = nube(16, 4) * 0.6 + np.repeat(rumore(2)[:1, :], N, 0) * 0.4; m = via > 0.68; q.tinta(m, 'nero', 5.6); q.h -= fino(m) * 0.9; colature(q, 12, lunghe=70); return q.finisci(1.0, 1.2, 1.6)


def carbone():
    """Assi bruciate apposta: il fuoco le ha chiuse, la crosta è spaccata di traverso come il dorso di un animale, e non marciscono più."""
    q = Quadro('nero', 7.4); crepa = np.full((G, G), 9.0)
    for k in range(4):
        a = k * 32.0; q.h += gonfia(scatola(-9, a + 0.8, 137, a + 31.2, 0), 5.0, 3.0); q.b[int(a):int(a + 32)] += caso(-1.0, 1.0); x = caso(0, 6)
        while x < 128:
            alto = caso(0, 1) < 0.5; l = caso(9, 25); y0, y1 = (a + 2, a + 2 + l) if alto else (a + 30 - l, a + 30); p = [(x + caso(-1.6, 1.6), y0 + (y1 - y0) * t) for t in np.linspace(0, 1, 4)]; d = linea(p, 0.35)
            for ox in (-128, 128): d = np.minimum(d, linea([(u + ox, w) for u, w in p], 0.35))
            crepa = np.minimum(crepa, d); x += caso(4.2, 9.5)
        for _ in range(3): x, y = caso(0, 100), a + caso(8, 24); crepa = np.minimum(crepa, linea([(x, y), (x + caso(10, 26), y + caso(-1.5, 1.5))], 0.2))
    q.h -= gonfia(crepa - 0.7, 1.8, 2.6); q.tinta(giu(crepa < 0.25), 'nero', 1.6)
    for x in (10, 74):
        for k in range(4): t = tondo(x, k * 32 + 16, 1.9); q.h += gonfia(t, 1.5, 2.2); q.tinta(giu(t < 0), 'grigio', 6.0)
    q.tinta((nube(32, 4) > 0.66) & ~giu(crepa < 0.6), 'grigio', piu=-0.6); return q.finisci(1.1, 1.3, 1.6)


def rame():
    """Lastre di rame ribattute, verdi di mare dove l'acqua ci corre."""
    q = Quadro('bronzo', 6.6); q.h += gonfia(scatola(1, 1, 63, 63, 1), 2.4, 1.2) + gonfia(scatola(65, 1, 127, 63, 1), 2.4, 1.2) + gonfia(scatola(-31, 65, 31, 127, 1), 2.4, 1.2) + gonfia(scatola(33, 65, 95, 127, 1), 2.4, 1.2) + gonfia(scatola(97, 65, 159, 127, 1), 2.4, 1.2)
    for y, xs in ((6, (6, 32, 58, 70, 96, 122)), (58, (6, 32, 58, 70, 96, 122)), (70, (0, 26, 38, 64, 90, 102, 128)), (122, (0, 26, 38, 64, 90, 102, 128))):
        for x in xs: t = tondo(x, y, 2.0); q.h += gonfia(t, 2, 1.4)
    q.tinta(nube(32, 4) > 0.50, 'giada', piu=-1.0); q.tinta(nube(16, 4) > 0.68, 'nero', piu=-1.0); colature(q, 16, lunghe=80); return q.finisci(1.0, 1.3, 1.6)


def vuoto(): return Quadro('nero', 1.0).finisci(0.0, 0.4, 0.4)


STRATI = [pietra, secco, D.zoccolo, assi, ritte, calce, telaio, trave,
          tegole, colmo, tigre, finestra, finestra_buia, portone, D.ferro, D.bronzo,
          canne, paglia, lastre, ciottoli, D.terra_ossa, stendardi, tele, tendone,
          fregio, D.teschi, D.muro_alto, brace, carte, ceppi, scaffale, graffi,
          osso, corteccia, foglie, corda, acqua_nera, lacca, carbone, rame]


def tutti():
    """Le materie di tutti, poi le otto di ogni altro villaggio: ognuno le sue, nel suo file."""
    import villaggio_aurora, villaggio_drago, villaggio_fenice
    assert len(villaggio_fenice.STRATI) == len(villaggio_drago.STRATI) == len(villaggio_aurora.STRATI) == 8
    return STRATI + villaggio_fenice.STRATI + villaggio_drago.STRATI + villaggio_aurora.STRATI


def uno(i):
    D.rng = np.random.default_rng(3100 + i * 17); return tutti()[i]()


if __name__ == '__main__':
    from multiprocessing import Pool
    col = 8; quanti = len(tutti()); righe = (quanti + col - 1) // col; tutto = np.zeros((righe * N, col * N, 4), np.uint8)
    with Pool(min(4, os.cpu_count() or 1)) as p: fatti = p.map(uno, range(quanti), chunksize=1)
    for i, im in enumerate(fatti): r, c = divmod(i, col); tutto[r * N:(r + 1) * N, c * N:(c + 1) * N] = im
    D.png(os.path.join(D.FUORI, 'villaggio.png'), tutto)
    if len(sys.argv) > 1: D.png(sys.argv[1], tutto[..., :3].repeat(2, 0).repeat(2, 1))
    print('fatto', tutto.shape)
