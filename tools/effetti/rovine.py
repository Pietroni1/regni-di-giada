#!/usr/bin/env python3
"""Le rovine delle Vestigia del Trono Vuoto, scolpite come le statue (statue.py) e le rocce (rocce.py): la Porta dei Giuramenti con le due braccia di pietra, le
colonne del tempio e le costole della volta crollata, il trono e il mantello che nessuno ha più raccolto, l'anello spezzato, le case sventrate, la torre mozza,
l'acquedotto, e poi plinti, gradini, cordoli, lampioni, macerie.

    python3 tools/effetti/rovine.py                                   scrive godot/modelli/rovine.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/rovine.py --solo trono --foto cartella      l'anteprima di quelle dette
    python3 tools/effetti/rovine.py --solo trono --dentro             le rifà dentro il file, senza toccare le altre

Nei colori dei vertici, come per le statue: R = luce nelle pieghe, G = 0 dove il materiale è un altro, B = spigoli, A = 0 il terzo materiale (le tegole).
Le fughe fra le pietre sono troppo sottili per lo scalpello: qui ogni concio sporge o rientra appena (`conci`), la fuga la dipinge scolpita.gdshader con gli
stessi corsi (`corsi` nella ricetta, in godot/script/vestigia.gd). Misure uguali agli ostacoli di shared/mappe.js (urtiMappe): si sbatte dove si vede.
Assi: y in alto, il piede a y = 0. Metri veri.
"""
import argparse, multiprocessing, os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, anello, capsula, catena, curva, drago_testa_formula, ellissoide, fondi, giro, palmo, scatola, scrivi_glb, togli  # noqa: E402
from rada import snellisci  # noqa: E402
from statue import Pezzi, foto, leggi_glb, liscio, rumore, scaglie, tubo  # noqa: E402
from statue import scolpisci as _scolpisci  # noqa: E402
from rocce import intera, lastroni  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "rovine.glb")
CORSO = (0.62, 1.30)          # i corsi di pietra: alti e lunghi così (metri); gli stessi in RICETTE di vestigia.gd


# ------------------------------------------------------------------ attrezzi
def a_fette(f, fetta=60000):
    """La stessa formula calcolata a fette: queste forme sono grandi, e così bastano due o trecento megabyte."""
    def g(p):
        if len(p) <= fetta:
            return f(p)
        pezzi = [f(p[i:i + fetta]) for i in range(0, len(p), fetta)]
        return np.concatenate([d for d, _ in pezzi]), {k: np.concatenate([m[k] for _, m in pezzi]) for k in pezzi[0][1]}
    return g


def scolpisci(f, mn, mx, passo):
    return _scolpisci(a_fette(f), mn, mx, passo)


def e(a, b, k=0.0):
    """Quello che sta in tutt'e due, con lo spigolo smussato di k."""
    return np.maximum(a, b) if k <= 0 else -fondi(-a, -b, k)


def caso(*n):
    """Un numero fra 0 e 1 per ogni terna di interi."""
    h = np.zeros(len(n[0]), dtype=np.int64)
    for v, k in zip(n, (73856093, 19349663, 83492791, 49979687)):
        h = h ^ (np.asarray(v).astype(np.int64) * k)
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
    return ((h ^ (h >> 16)) & 4095) / 4095.0


def consuma(d, p, quanto=0.03, grana=1.4, seme=0, schegge=0.0):
    """Il tempo: la superficie ondeggia appena, e a chiazze sono saltate via delle scaglie a facce nette. `schegge`: quanto sono fonde, in metri."""
    d = d + quanto * (rumore(p, grana, seme) * 0.6 + rumore(p, grana * 2.3, seme + 5) * 0.4 - 0.5)
    if np.max(schegge) <= 0:
        return d
    m = min(1.1, 0.95 / grana + 0.08)
    chi, fess = lastroni(p, (m, m * 0.7, m), seme + 9)
    chi2, fess2 = lastroni(p + 7.7, (m * 0.45, m * 0.35, m * 0.45), seme + 10)
    dove = liscio(0.50, 0.62, rumore(p, 0.32 * grana, seme + 11))                       # a chiazze: il resto della faccia è sano
    return d + schegge * dove * (1.25 * (chi > 0.80) * liscio(0.0, 0.10, fess) + 0.55 * (chi2 > 0.78) * liscio(0.0, 0.12, fess2))


def rottura(p, seme, asse=1, passo=0.85):
    """Dove la pietra si è spezzata: un taglio storto a facce nette, da -0,5 a 0,5. Non cambia lungo `asse` (il verso in cui la cosa è lunga): così niente pezzi per aria."""
    q = p.copy(); q[:, asse] = 0.37 * seme
    largo = rumore(q, 0.62 / passo, seme + 2)
    a, _ = lastroni(q, (passo, passo, passo), seme); b, _ = lastroni(q + 3.3, (passo * 0.36, passo * 0.36, passo * 0.36), seme + 1)
    return 0.62 * (largo - 0.5) * 1.5 + 0.27 * (a - 0.5) + 0.11 * (b - 0.5)


def quadro(p, mx, mz, canto=0.0):
    """Un pilastro quadro senza fine, coi canti tagliati."""
    a, b = np.abs(p[:, 0]) - mx, np.abs(p[:, 2]) - mz
    d = np.maximum(a, b)
    return np.maximum(d, (a + b + canto) * 0.7071) if canto > 0 else d


def lastra(p, mx, mz, y0, y1, tondo=0.06, c=(0.0, 0.0)):
    return scatola(p, (c[0], (y0 + y1) / 2, c[1]), (mx, (y1 - y0) / 2, mz), min(tondo, (y1 - y0) * 0.49))


def sul_lato(p):
    """Quanto si è lontani dalla mezzeria della faccia che si guarda (per le cose che girano attorno a un pilastro quadro)."""
    return np.where(np.abs(p[:, 0]) > np.abs(p[:, 2]), p[:, 2], p[:, 0])


def ripete(u, passo, sposta=0.0):
    """La coordinata dentro il suo passo: da -passo/2 a passo/2."""
    return ((u / passo + sposta) % 1.0 - 0.5) * passo


def concio(p, u, corso=CORSO):
    """In che pietra si è: fila, colonna e il suo centro (u, y)."""
    fila = np.floor(p[:, 1] / corso[0]); sf = 0.5 * (fila % 2)
    col = np.floor(u / corso[1] + sf)
    return fila, col, (col + 0.5 - sf) * corso[1], (fila + 0.5) * corso[0]


def conci(p, d, u, forte=0.05, seme=0, corso=CORSO):
    """La muratura: ogni pietra sporge o rientra di poco, e gli orli sono consumati."""
    fila, col, cu, cy = concio(p, u, corso)
    orlo = np.minimum(corso[0] * 0.5 - np.abs(p[:, 1] - cy), corso[1] * 0.5 - np.abs(u - cu))
    return d + forte * (caso(fila + 900, col + 900, np.full(len(p), seme)) - 0.5) + forte * 0.55 * (1 - liscio(0.0, 0.10, orlo))


def a_pietre(p, u, w, corso=CORSO, quanto=0.86):
    """Il punto spostato verso il centro della sua pietra: le brecce si aprono a pietre intere, non a morsi."""
    _, _, cu, cy = concio(p, u, corso)
    fw = (np.floor(w / 0.9) + 0.5) * 0.9
    return quanto * np.stack([cu, cy, fw], 1) + (1 - quanto) * np.stack([u, p[:, 1], w], 1)


def ogiva(u, y, mezzo, y0, y1, acuta=1.35):
    """Un'apertura ad arco acuto larga 2·mezzo: i fianchi dritti da y0 a y1, sopra i due archi. Negativa dentro."""
    r = mezzo * 2 * acuta / 1.35; c = r - mezzo
    su = np.maximum(np.hypot(u + c, y - y1), np.hypot(u - c, y - y1)) - r
    return np.maximum(np.where(y > y1, su, np.abs(u) - mezzo), y0 - y)


def gronda(p, y0, dentro, fuori, sale, alza, spesso=0.24, passo=0.50, curva_=1.7):
    """Un tetto a quattro falde che si incurva come le ali di un uccello: parte a `y0` sull'orlo (a `fuori` metri dal centro), sale di `sale` fino a `dentro`;
    agli angoli l'orlo si rialza di `alza`. Con le file di tegole e i colmi sugli spigoli."""
    x, y, z = p.T
    m = np.maximum(np.abs(x), np.abs(z)); mi = np.minimum(np.abs(x), np.abs(z)); ang = mi / np.maximum(m, 1e-6)
    t = np.clip((fuori - m) / (fuori - dentro), 0, 1.2)
    alto = y0 + sale * t ** curva_ + alza * ang ** 5 * (1 - np.clip(t, 0, 1)) ** 1.6
    pende = 1.0 / np.sqrt(1.0 + (sale * curva_ / (fuori - dentro) * np.maximum(t, 0.05) ** (curva_ - 1)) ** 2)
    lato = sul_lato(p)
    tegole = 0.075 * np.sqrt(np.clip(1 - (ripete(lato, passo) / (passo * 0.5)) ** 2, 0, 1))
    d = (np.abs(y - alto) - spesso * 0.5) * pende - tegole * (y > alto)
    d = np.maximum(np.maximum(d, (m - fuori - 0.55 * ang ** 4)), dentro - 0.35 - m)
    colmo = np.hypot((m - mi) * 0.7071, (y - alto - spesso * 0.5) * pende) - (0.20 + 0.05 * np.cos(m * 9.0))          # il colmo sullo spigolo
    colmo = np.maximum(np.maximum(colmo, m - fuori - 0.72), dentro - 0.1 - m)
    return fondi(d, colmo, 0.05)


def mensole(p, y0, da, a, file=3, alta=0.36, passo=0.92):
    """Le mensole a gradini che reggono una gronda: una fila sopra l'altra, ognuna più in fuori."""
    d = np.full(len(p), 9.0); lato = sul_lato(p); y = p[:, 1]
    for i in range(file):
        m = da + (a - da) * (i + 1) / file; yc = y0 + alta * (i + 0.5)
        blocco = np.maximum(np.abs(ripete(lato, passo, 0.5 * (i % 2))) - passo * 0.27, np.abs(y - yc) - alta * 0.36)
        d = np.minimum(d, np.maximum(blocco, quadro(p, m, m)))
        d = np.minimum(d, np.maximum(quadro(p, m - 0.10, m - 0.10), np.abs(y - yc - alta * 0.40) - alta * 0.13))
        d = np.minimum(d, np.maximum(quadro(p, da + (a - da) * i / file, da + (a - da) * i / file), np.abs(y - yc) - alta * 0.5))
    return d


def guglia(p, c, base, y0, y1, riccioli=True):
    """Una guglia a otto facce coi riccioli di pietra sugli spigoli, e il bocciolo in cima."""
    q = p - V(c[0], 0, c[1]); y = q[:, 1]; t = np.clip((y - y0) / (y1 - y0), 0, 1)
    ax, az = np.abs(q[:, 0]), np.abs(q[:, 2])
    r = np.maximum(np.maximum(ax, az), (ax + az) * 0.7071)
    d = np.maximum((r - base * (1 - t) ** 0.92 - 0.03) * 0.96, np.maximum(y0 - y, y - y1))
    if riccioli:
        diag = np.abs(ax - az) * 0.7071; lungo = (ax + az) * 0.7071
        passo = (y1 - y0) / 7.0; v = ripete(y - y0, passo, 0.5)
        ric = np.sqrt(diag ** 2 + (lungo - base * (1 - t) ** 0.92 - 0.02) ** 2 + (v * 1.1) ** 2) - np.maximum(base * 0.30 * (1 - t * 0.6), 0.055)
        d = fondi(d, np.maximum(ric, np.maximum(y0 + passo * 0.4 - y, y - y1 + passo * 0.8)), base * 0.10)
    return fondi(d, np.linalg.norm(q - V(0, y1 - base * 0.10, 0), axis=1) - base * 0.28, 0.03)


def simbolo(u, v, w, r, sp, spada=True):
    """Il segno del regno, in rilievo: l'anello spezzato in alto a destra e la spada che lo attraversa. (u, v) sul piano della faccia, w quanto se ne esce."""
    an = np.arctan2(u, v)
    d = np.hypot(np.hypot(u, v) - r, w) - sp
    d = np.maximum(d, -np.maximum(np.maximum(0.55 - an, an - 1.45), 0.4 * r - np.hypot(u, v)))
    if spada:
        lama = np.maximum(np.abs(u) - 0.10 * r * np.clip((v + 1.75 * r) / (0.5 * r), 0.02, 1), np.abs(w) - sp * 0.8)
        lama = np.maximum(lama, np.maximum(-1.75 * r - v, v - 0.95 * r))
        d = np.minimum(d, lama)
        d = np.minimum(d, np.maximum(np.maximum(np.abs(u) - 0.46 * r, np.abs(v - 0.62 * r) - 0.085 * r), np.abs(w) - sp))
        d = np.minimum(d, np.hypot(np.hypot(u, v - 1.13 * r), w) - 0.15 * r)
    return d


def cumulo(p, c, r, alto, seme, passo=(1.15, 0.72, 0.85)):
    """Un mucchio di pietre cadute: ogni pietra è storta a modo suo."""
    x, y, z = p.T
    chi, fess = lastroni(p @ giro(1, 23 * seme), passo, seme)
    m = np.hypot(x - c[0], z - c[1]) - r + np.maximum(y, 0) * r / alto * 0.86 + 1.5 * (chi - 0.5) + 0.40 * (1 - liscio(0.0, 0.20, fess))
    return np.maximum(m * 0.72, y - alto)


# ------------------------------------------------------------------ la Porta dei Giuramenti
def _pilone(p, alto=12.0, seme=1):
    """Il corpo di un pilone, che si stringe salendo: zoccolo a gradini, fasci di colonnine sugli spigoli, specchiature ad arco acuto davanti e dietro (la nicchia
    del lume, il segno del regno). Davanti = -z."""
    x, y, z = p.T
    s = Pezzi()
    m = 2.36 - 0.034 * np.clip(y - 1.3, 0, 12)
    s.piu(conci(p, np.maximum(quadro(p, m, m, 0.34), y - alto), sul_lato(p), 0.06, seme))
    for y0, y1, mm, t in ((-0.7, 0.46, 2.90, 0.07), (0.46, 0.80, 2.60, 0.16), (0.80, 1.12, 2.78, 0.09), (1.12, 1.44, 2.54, 0.12)):
        s.piu(lastra(p, mm, mm, y0, y1, t), 0.04)
    # le specchiature: davanti e dietro, incassate di venti centimetri
    faccia = np.abs(z); fondo = m - 0.24
    s.meno(np.maximum(ogiva(x, y, 1.30, 1.95, 9.4), fondo - faccia), 0.05)
    cornice = np.abs(ogiva(x, y, 1.40, 1.85, 9.4)) - 0.10
    s.piu(np.maximum(np.maximum(cornice, np.abs(faccia - m) - 0.11), y - 11.9), 0.04)
    s.piu(simbolo(x, y - 8.25, faccia - fondo, 0.80, 0.13), 0.03)
    # la nicchia col lume: arco acuto, la sua cornice, la mensola a coppa
    s.meno(np.maximum(ogiva(x, y, 0.60, 2.72, 4.10), fondo - 0.95 - faccia), 0.05)
    s.piu(np.maximum(np.abs(ogiva(x, y, 0.72, 2.66, 4.10)) - 0.085, np.abs(faccia - fondo) - 0.17), 0.03)
    q = p.copy(); q[:, 2] = faccia - fondo - 0.02
    s.piu(np.maximum(ellissoide(q, (0, 2.62, 0.05), (0.78, 0.62, 0.42)), y - 2.68), 0.06)
    # le colonnine sugli spigoli, coi loro anelli
    for k, r in ((0.02, 0.25), (0.42, 0.13)):
        for ax, az in ((m - k, m - 0.02), (m - 0.02, m - k)) if k > 0.1 else ((m - 0.10, m - 0.10),):
            f = np.hypot(np.abs(x) - ax, np.abs(z) - az) - r
            for yy in (3.9, 6.9, 9.9):
                f = np.minimum(f, np.maximum(np.hypot(np.abs(x) - ax, np.abs(z) - az) - r - 0.075, np.abs(y - yy) - 0.15))
            s.piu(np.maximum(np.maximum(f, y - alto), 1.3 - y), 0.05)
    return s


def pilone_intero():
    # le mensole, la gronda con un angolo caduto, il tempietto in cima e il puntale ad anelli
    def f(p):
        x, y, z = p.T
        s = _pilone(p, 12.0, 1)
        s.piu(mensole(p, 11.85, 2.0, 3.0), 0.04)
        s.piu(lastra(p, 3.05, 3.05, 12.93, 13.22, 0.07), 0.03)
        s.piu(np.maximum(quadro(p, 1.42, 1.42, 0.18), np.abs(y - 14.6) - 1.7), 0.05)
        for u, w in ((x, np.abs(z)), (z, np.abs(x))):                            # le finestrelle del tempietto
            s.meno(np.maximum(ogiva(u, y, 0.36, 14.95, 15.45), 1.10 - w), 0.04)
        s.piu(gronda(p, 13.30, 1.35, 4.15, 1.75, 1.15), 0.03, 2.0)
        s.piu(mensole(p, 15.85, 1.42, 1.85, 1, 0.30, 0.7), 0.03)
        s.piu(gronda(p, 16.25, 0.20, 2.55, 1.75, 0.75, 0.20, 0.44), 0.03, 2.0)
        r = np.hypot(x, z)                                                       # il puntale: nove anelli uno sull'altro
        s.piu(np.maximum(r - 0.30 + 0.035 * (y - 17.8), np.abs(y - 19.3) - 1.55), 0.06)
        for i in range(6):
            s.piu(np.hypot(r - 0.40 + 0.045 * i, (y - 18.35 - 0.36 * i) * 1.25) - 0.115, 0.03)
        s.piu(ellissoide(p, (0, 21.0, 0), (0.17, 0.42, 0.17)), 0.05)
        # l'angolo della gronda che è venuto giù, e qualche morso alle pietre in alto
        n = rumore(p, 0.9, 7)
        s.meno((np.linalg.norm((p - V(-3.6, 14.2, 3.4)) * V(1, 0.7, 1), axis=1) - 2.0 + 1.5 * (n - 0.5)) * 0.8, 0.03)
        s.meno((np.linalg.norm((p - V(2.9, 13.2, 4.6)) * V(0.8, 1, 1), axis=1) - 1.0 + 1.2 * (n - 0.5)) * 0.8, 0.03)
        s.d = consuma(s.d, p, 0.035, 1.3, 3, 0.06)
        return s.fine()
    return scolpisci(f, (-5.2, -0.8, -5.2), (5.2, 21.8, 5.2), 0.088)


def pilone_rotto():
    def f(p):
        x, y, z = p.T
        s = _pilone(p, 12.0, 2)
        b = a_pietre(p, sul_lato(p), np.where(np.abs(x) > np.abs(z), x, z))
        bx = np.where(np.abs(x) > np.abs(z), b[:, 2], b[:, 0]); bz = np.where(np.abs(x) > np.abs(z), b[:, 0], b[:, 2])
        n = rumore(b, 0.55, 12) * 0.6 + rumore(b, 1.3, 13) * 0.4
        s.meno(-(b[:, 1] - 7.4 - 0.62 * bx + 0.30 * bz + 3.0 * (n - 0.5)) * 0.62, 0.04)          # si è spezzato di sbieco, dalla parte della via
        s.d = consuma(s.d, p, 0.04, 1.3, 14, 0.08)
        return s.fine()
    return scolpisci(f, (-3.2, -0.8, -3.2), (3.2, 12.4, 3.2), 0.085)


MANO = palmo()[0]


def _mano(p, k, dita_rotte=()):
    """La mano aperta di scolpisci.py, girata: le dita verso +x, il pollice in su, il palmo verso -z. `k` = quanto è grande. `dita_rotte`: (quale, dove si spezza)."""
    q = np.stack([-p[:, 1], -p[:, 2], p[:, 0]], 1) / k
    d = MANO(q)[0]
    for i, dove in dita_rotte:
        bx = (-0.345, -0.118, 0.112, 0.335)[i]; v = np.radians((-9.0, -2.5, 4.0, 13.0)[i])
        lungo = (q[:, 0] - bx) * np.sin(v) + (q[:, 2] - 0.42) * np.cos(v); fuori = (q[:, 0] - bx) * np.cos(v) - (q[:, 2] - 0.42) * np.sin(v)
        via = np.maximum(np.abs(fuori) - 0.118, dove - lungo + 0.10 * (rumore(q, 7.0, 40 + i) - 0.5))
        d = np.maximum(d, -np.maximum(via, -0.6 - q[:, 1]))
    return d * k


def _braccio(p, dita_rotte=((0, 0.52), (2, 0.86)), manica=True):
    """Una manica di pietra che pende e la mano tesa: x lungo il braccio (0 = dove esce dal pilone), y in alto (0 = l'asse del braccio)."""
    x, y, z = p.T
    s = Pezzi()
    if not manica:                                   # solo l'avambraccio, col polsino
        s.piu(capsula(p, V(0.6, 0.0, 0), V(4.05, 0.05, 0), 0.92, 0.70))
        for xx, rr in ((3.05, 0.93), (3.42, 0.90)):
            s.piu(np.hypot(np.hypot(y - 0.03, z) - rr + 0.10, x - xx) - 0.15, 0.04)
        s.piu(np.maximum(np.hypot(y - 0.03, z) - 0.86, np.abs(x - 3.24) - 0.18), 0.03)
        return s.piu(_mano(p - V(4.95, 0.10, 0), 1.95, dita_rotte), 0.10)
    # la manica: larga, piena di pieghe, l'orlo più basso verso il polso
    fine = 3.45 - 0.10 * y
    su = 1.32 - 0.05 * x; giu = -1.65 - 0.46 * np.clip(x, -1, 4) - 0.10 * np.cos(x * 5.2)
    t = np.clip((y - giu) / (su - giu), 0, 1)
    pende = liscio(1.0, 0.15, t)
    piega = np.cos(2 * np.pi * (x + 0.20 * y) / 0.92 + 1.7 * np.sign(z)) * 0.6 + np.cos(2 * np.pi * (x + 0.34 * y) / 0.57 + 0.6 * np.sign(z)) * 0.4
    largo = 0.30 + 0.95 * t ** 1.15 + 0.17 * pende * piega + 0.05 * np.cos(2 * np.pi * (y - 0.35 * x) / 0.8) * liscio(0.4, 0.9, t)
    veste = e(e(np.abs(z) - largo, y - su, 0.95), giu - y, 0.22) * 0.80
    s.piu(np.maximum(veste, np.maximum(x - fine, -1.4 - x)))
    orlo = np.maximum(np.maximum(veste - 0.075, np.abs(x - fine + 0.17) - 0.20), -1.4 - x)                          # il bordo alto della manica
    s.piu(orlo, 0.03)
    s.piu(np.maximum(np.maximum(veste - 0.055, np.abs(y - giu - 0.24) - 0.20), np.maximum(x - fine, 0.2 - x)), 0.03)
    s.meno(np.maximum(np.maximum(e(e(np.abs(z) - largo + 0.24, y - su + 0.24, 0.8), giu + 0.26 - y, 0.2) * 0.8, 2.15 - x), x - 9), 0.05)       # dentro è vuota
    # il braccio e la mano
    s.piu(capsula(p, V(0.6, 0.0, 0), V(4.05, 0.05, 0), 0.92, 0.70), 0.05)
    s.piu(_mano(p - V(4.95, 0.10, 0), 1.95, dita_rotte), 0.10)
    return s


def braccio_teso():
    def f(p):
        s = _braccio(p); s.d = consuma(s.d, p, 0.045, 1.2, 21, 0.07)
        return s.fine()
    return scolpisci(f, (-1.6, -4.0, -2.2), (8.6, 3.0, 2.2), 0.080)


def mano_caduta():
    # l'altra: spezzata al polso, le dita intere, piantata a metà nella terra
    def f(p):
        s = _braccio(p, ((3, 0.30),), False)
        s.meno((p[:, 0] - 2.35 + 0.14 * p[:, 1] + 1.3 * rottura(p, 23, 0)) * 0.8, 0.02)
        s.d = consuma(s.d, p, 0.045, 1.2, 24, 0.08)
        return s.fine()
    return scolpisci(f, (1.0, -1.6, -1.6), (8.6, 3.0, 1.6), 0.072)


def manica_caduta():
    def f(p):
        s = _braccio(p)
        n = rottura(p, 26, 0)
        s.meno((p[:, 0] - 0.35 - 0.25 * p[:, 1] + 1.7 * n) * 0.8, 0.02)
        s.meno((3.2 - p[:, 0] + 0.2 * p[:, 2] + 1.2 * n) * 0.8, 0.02)
        s.d = consuma(s.d, p, 0.045, 1.2, 27, 0.08)
        return s.fine()
    return scolpisci(f, (-1.6, -4.0, -2.2), (4.6, 2.2, 2.2), 0.085)


# ------------------------------------------------------------------ il tempio: colonne, costole della volta, architravi
ALTA = 13.05                  # dove finisce il capitello e comincia la costola


def _colonna(p, seme=1, fino=99.0):
    """Zoccolo, corona di petali di loto, fusto scanalato coi collari, capitello a mensole. +z è verso fuori."""
    x, y, z = p.T
    r = np.hypot(x, z); a = np.arctan2(x, z)
    s = Pezzi()
    s.piu(lastra(p, 1.46, 1.46, -0.7, 0.30, 0.06)).piu(lastra(p, 1.32, 1.32, 0.28, 0.46, 0.07), 0.03)
    for y0, h, r0, n, g in ((0.74, 0.34, 1.30, 12, 0.0), (1.10, 0.22, 1.12, 12, 0.5)):                          # due giri di petali, sfalsati
        pet = np.abs(np.cos((a * n / 2 / np.pi + 0.5 * g) * np.pi))
        s.piu(np.maximum(r - r0 + 0.16 * ((y - y0) / h) ** 2 + 0.13 * (1 - pet ** 0.6), np.abs(y - y0) - h) * 0.9, 0.03)
    fusto = r - (1.0 - 0.0135 * y + 0.05 * np.exp(-np.maximum(y - 1.1, 0) / 0.5))
    fusto = fusto + 0.062 * np.abs(np.cos(8 * a)) ** 0.7 * liscio(1.45, 1.75, y) * liscio(11.35, 11.05, y)                  # sedici scanalature
    s.piu(np.maximum(fusto, np.maximum(y - 11.7, 0.9 - y)), 0.03)
    for yy, h, g in ((4.35, 0.26, 0.10), (8.05, 0.26, 0.10), (11.35, 0.16, 0.13)):                                        # i collari, col segno dell'anello
        rr = 1.0 - 0.0135 * yy + g
        s.piu(np.maximum(r - rr, np.abs(y - yy) - h), 0.03)
        if h > 0.2:
            u = ripete(a * rr, 2 * np.pi * rr / 8)
            s.piu(np.hypot(np.hypot(u, y - yy) - 0.17, r - rr) - 0.055, 0.02)
    s.piu(mensole(p, 11.55, 0.92, 1.42, 2, 0.36, 0.72), 0.05)
    s.piu(lastra(p, 1.56, 1.56, 12.30, 12.62, 0.06), 0.03).piu(lastra(p, 1.44, 1.44, 12.60, 12.84, 0.05), 0.03).piu(lastra(p, 1.30, 1.30, 12.82, ALTA, 0.05), 0.03)
    if fino < 50:                                                                                                          # spezzata: la cima a pezzi
        s.meno((fino - y - 2.6 * rottura(p, seme) + 0.55 * x + 0.35 * z) * 0.75, 0.02)
    return s


def _fai_colonna(seme, fino=99.0, passo=0.074):
    def f(p):
        s = _colonna(p, seme, fino); s.d = consuma(s.d, p, 0.03, 1.4, seme + 3, 0.05)
        return s.fine()
    return scolpisci(f, (-1.8, -0.8, -1.8), (1.8, min(fino + 2.4, 13.4), 1.8), passo)


def colonna():
    return _fai_colonna(31)


def colonna_tronca():
    return _fai_colonna(35, 6.0)


def colonna_mozza():
    return _fai_colonna(39, 3.0)


def colonna_drago():
    """Le due dell'ingresso: un drago di pietra ci sale attorno e s'affaccia sulla scala (la testa verso +z)."""
    n = 90; spira, raggi = [], []
    for i in range(n):
        t = i / (n - 1); b = np.radians(-150 + 1230 * t)
        r = 1.24 + 0.05 * np.sin(t * 40)
        spira.append((np.sin(b) * r, 1.75 + 7.1 * t ** 1.02, np.cos(b) * r)); raggi.append(0.10 + 0.27 * np.sin(np.pi * min(1.0, t * 0.80 + 0.12)) ** 0.75)
    x0, y0, z0 = spira[-1]
    collo, rc = curva([spira[-3], spira[-1], (0.55, y0 + 0.60, 1.30), (0.12, y0 + 0.98, 1.85), (0.0, y0 + 0.62, 2.55)], [raggi[-3], raggi[-1], 0.33, 0.31, 0.30], 6)
    corpo = spira[:-1] + collo[7:]; rr = raggi[:-1] + rc[7:]
    testa = drago_testa_formula(False); capo = V(0.0, y0 + 0.55, 2.75); k = 0.86; gira = giro(0, 90 + 14)
    def f(p):
        s = _colonna(p, 41)
        x, y, z = p.T
        r = np.hypot(x, z)
        vicino = (r < 2.2) & (r > 0.5) & (y > 1.0) & (y < y0 + 2.2) | (z > 1.0) & (y > y0 - 0.8) & (y < y0 + 2.4)
        d = np.full(len(p), 9.0)
        q = p[vicino]; dd, strada, ang = tubo(q, corpo, rr)
        dd = dd - 0.050 * scaglie(strada, ang, 0.30, 12) * (np.abs(ang) < 2.2)
        ripa = np.abs(ripete(strada, 0.52)); cresta = np.maximum(np.abs(np.sin(ang)) * 0.30 - 0.055, 0) + ripa * 0.55              # la cresta di spine sul dorso
        dd = np.where(np.cos(ang) > 0, dd - np.clip(0.20 - cresta * 1.0, 0, 0.17), dd)
        d[vicino] = dd * 0.85
        s.piu(d, 0.05)
        te = np.full(len(p), 9.0); m = np.linalg.norm(p - capo - V(0, 0, 0.6), axis=1) < 2.4
        te[m] = testa(((p[m] - capo) @ gira) / k)[0] * k
        s.piu(te, 0.08)
        for t0, verso in ((0.30, 1), (0.62, -1)):                                                                         # le zampe, che stringono il fusto
            i = int(t0 * (n - 1)); c = V(*spira[i]); fuori = V(c[0], 0, c[2]); fuori /= np.linalg.norm(fuori); lato = V(fuori[2], 0, -fuori[0]) * verso
            g = c + fuori * 0.34 + V(0, 0.42, 0) + lato * 0.45; pi = c * V(0.80, 1, 0.80) + V(0, 0.86, 0) + lato * 0.98
            z_ = capsula(p, c, g, 0.24, 0.17); z_ = fondi(z_, capsula(p, g, pi, 0.17, 0.12), 0.05)
            for w in (-0.24, 0.0, 0.24):
                a_ = pi + V(0, 0.30, 0) + lato * w + fuori * 0.10
                z_ = fondi(z_, capsula(p, pi, a_, 0.085, 0.035), 0.03)
            s.piu(z_, 0.06)
        s.d = consuma(s.d, p, 0.03, 1.4, 44, 0.05)
        return s.fine()
    return scolpisci(f, (-2.3, -0.8, -2.3), (2.3, 13.4, 5.2), 0.066)


def rocchio():
    # un pezzo di fusto caduto, coricato lungo x
    def f(p):
        x, y, z = p.T
        q = np.stack([y - 0.80, x, z], 1); r = np.hypot(q[:, 0], z); a = np.arctan2(q[:, 0], z)
        s = Pezzi()
        n = rottura(p, 46, 0, 0.7)
        s.piu(np.maximum(r - 0.92 + 0.062 * np.abs(np.cos(8 * a)) ** 0.7, np.abs(x + 0.10 * y) - 1.30 - 1.0 * n * (x > 0)))
        s.d = consuma(s.d, p, 0.04, 1.5, 47, 0.08)
        return s.fine()
    return scolpisci(f, (-2.0, -0.4, -1.2), (2.2, 2.0, 1.2), 0.068)


VOLTA = [(-0.45, 12.4), (-0.10, 14.6), (-0.15, 17.2), (-1.0, 20.2), (-3.1, 23.2), (-6.4, 25.6), (-10.4, 27.1), (-14.8, 27.7)]       # (z, y) della costola intera


def _costola(p, fino, seme):
    """Una costola della volta: nervatura coi riccioli di pietra sul dorso, a conci, spezzata dopo `fino` metri. Il pinnacolo sta fuori, sul capitello."""
    pt, _ = curva([(0, y, z) for z, y in VOLTA], [1] * len(VOLTA), 8); pt = np.array(pt)[:, 1:]                          # (y, z)
    x, y, z = p.T; w = np.stack([y, z], 1)
    migliore = np.full(len(p), 1e9); st = np.zeros(len(p)); fu = np.zeros(len(p)); fatto = 0.0
    for a, b in zip(pt[:-1], pt[1:]):
        ab = b - a; l = np.linalg.norm(ab); t = np.clip(((w - a) @ ab) / (l * l), 0, 1); q = w - a - t[:, None] * ab
        dd = (q * q).sum(1); m = dd < migliore
        fuori = (q[:, 0] * ab[1] * -1 + q[:, 1] * ab[0]) / l                                                                # > 0 dalla parte del dorso (fuori e in alto)
        migliore = np.where(m, dd, migliore); st = np.where(m, fatto + l * t, st); fu = np.where(m, fuori, fu); fatto += l
    k = np.clip(st / fatto, 0, 1)
    hx = 0.66 - 0.34 * k; hr = 0.92 - 0.46 * k
    q = np.stack([x, fu, st * 0], 1)
    s = Pezzi()
    sbalzo = 0.05 * (caso(np.floor(st / 1.35), np.full(len(p), seme), np.zeros(len(p))) - 0.5)
    fuga = 0.05 * (1 - liscio(0.03, 0.12, np.abs(ripete(st, 1.35))))
    anima = np.maximum(np.abs(x) - hx * 0.58, np.abs(fu) - hr) + fuga + sbalzo
    s.piu(anima)
    s.piu(np.maximum(np.abs(x) - hx, np.abs(fu - hr * 0.70) - hr * 0.20) + fuga + sbalzo, 0.05)
    s.piu(np.hypot(x, fu + hr * 0.98) - hx * 0.46 + fuga * 0.6, 0.05)
    for sx in (-1, 1):
        s.piu(np.hypot(x - sx * hx * 0.60, fu + hr * 0.52) - hx * 0.20, 0.04)
    c = ripete(st, 1.35, 0.5)                                                                                                # i riccioli sul dorso
    s.piu(np.maximum(catena(np.stack([x, fu - hr * 0.9, c], 1), [(0, 0, -0.22), (0, 0.34, -0.10), (0, 0.50, 0.16), (0, 0.34, 0.30)], [0.20, 0.15, 0.13, 0.10], 0.05), 2.4 - st), 0.06)
    s.d = np.maximum(s.d, 0.02 - st)
    s.meno((fino - st - 1.7 * rottura(np.stack([x, st, fu], 1), seme, 1, 0.6) + 0.5 * x + 0.35 * fu) * 0.8, 0.02)
    # il pinnacolo: dado, frontoncini, guglia
    s.piu(np.maximum(quadro(p - V(0, 0, 1.12), 0.46, 0.46, 0.12), np.abs(y - 14.3) - 1.65), 0.03)
    for yy in (13.35, 15.95):
        s.piu(lastra(p, 0.58, 0.58, yy - 0.10, yy + 0.10, 0.05, (0, 1.12)), 0.03)
    for u, w in ((x, np.abs(z - 1.12)), (z - 1.12, np.abs(x))):
        s.meno(np.maximum(ogiva(u, y, 0.24, 13.75, 14.95), 0.38 - w), 0.03)
        s.piu(np.maximum(np.maximum(np.abs(u) * 1.15 + (y - 16.0) - 0.62, 15.95 - y) * 0.7, w - 0.52), 0.03)              # il frontoncino
    s.piu(guglia(p, (0, 1.12), 0.44, 16.1, 20.2), 0.03)
    return s


def _fai_costola(fino, seme):
    def f(p):
        s = _costola(p, fino, seme); s.d = consuma(s.d, p, 0.03, 1.5, seme + 4, 0.05)
        return s.fine()
    z0 = -15.6 if fino > 20 else (-5.8 if fino > 11 else -1.9); y1 = 29.2 if fino > 20 else (25.6 if fino > 11 else 20.9)
    return scolpisci(f, (-1.0, 12.3, z0), (1.0, y1, 2.1), 0.080)


def costola_lunga():
    return _fai_costola(23.0, 51)


def costola_media():
    return _fai_costola(12.6, 55)


def costola_corta():
    return _fai_costola(4.6, 59)


LUCE = 12.1                   # fra il centro di una colonna e quello della vicina


def _architrave(p, seme):
    """La trave fra due colonne: tre fasce che sporgono una sull'altra, il fregio con gli anelli, la cornice a dentelli. x lungo la trave, y = 0 sul capitello."""
    x, y, z = p.T; f = np.abs(z)
    s = Pezzi(); mezza = LUCE / 2 + 0.62
    for y0, y1, m in ((0.0, 0.34, 0.74), (0.30, 0.66, 0.82), (0.62, 1.34, 0.72), (1.30, 1.52, 0.98), (1.50, 1.74, 1.12)):
        s.piu(scatola(p, (0, (y0 + y1) / 2, 0), (mezza, (y1 - y0) / 2, m), 0.04), 0.02)
    u = ripete(x, 1.21)
    s.piu(np.hypot(np.hypot(u, y - 0.99) - 0.24, f - 0.73) - 0.065, 0.02)
    s.piu(np.maximum(np.maximum(np.abs(ripete(x, 0.62)) - 0.17, np.abs(y - 1.22) - 0.13), f - 0.94), 0.02)
    s.d = np.maximum(s.d, np.abs(x) - mezza)
    n = rumore(p, 0.6, seme) * 0.6 + rumore(p, 1.7, seme + 1) * 0.4
    s.meno((np.linalg.norm((p - V(1.6, -0.5, -0.7)) * V(0.55, 1, 1), axis=1) - 0.62 + 0.9 * (n - 0.5)) * 0.7, 0.03)              # i morsi sotto e sopra
    s.meno((np.linalg.norm((p - V(-3.4, 2.0, 0.9)) * V(0.5, 1, 1), axis=1) - 0.75 + 0.9 * (n - 0.5)) * 0.7, 0.03)
    return s, n


def architrave():
    def f(p):
        s, _ = _architrave(p, 61); s.d = consuma(s.d, p, 0.03, 1.4, 62, 0.06); return s.fine()
    return scolpisci(f, (-7.0, -0.3, -1.4), (7.0, 2.1, 1.4), 0.075)


def architrave_rotta():
    # resta attaccata da una parte (x < 0) e finisce nel vuoto
    def f(p):
        s, n = _architrave(p, 64)
        s.meno((0.6 - p[:, 0] - 0.55 * p[:, 1] + 3.0 * rottura(p, 67, 0)) * 0.7, 0.02)
        s.d = consuma(s.d, p, 0.03, 1.4, 66, 0.06); return s.fine()
    return scolpisci(f, (-7.0, -0.3, -1.4), (2.6, 2.1, 1.4), 0.075)


# ------------------------------------------------------------------ il trono vuoto, il mantello, la corona, l'anello spezzato
def _lama(p, xc, zc, mezzo, y1, spess, bordo=0.13):
    """Una delle lame di pietra dello schienale: ad arco acuto, orlata, col costolone in mezzo. Rende la distanza e la quota della punta."""
    x, y, z = p.T; u = x - xc
    o = ogiva(u, y, mezzo, 0.8, y1); w = np.abs(z - zc)
    d = np.maximum(o, w - spess * 0.62)
    d = fondi(d, np.maximum(np.abs(o + bordo * 0.8) - bordo, w - spess), 0.02)
    d = fondi(d, np.maximum(np.maximum(np.hypot(u, w - spess * 0.60) - bordo * 0.9, o), 1.0 - y), 0.02)
    return d, y1 + mezzo * 1.73


def trono():
    """Guarda verso +z. La pedana e il seggio stanno dentro 11 x 6,4 metri (l'ostacolo); lo schienale è un fascio di lame di pietra, quella di mezzo col segno
    del regno: l'anello è un foro vero, da cui passano la luna e il fascio di luce."""
    def f(p):
        x, y, z = p.T; ax = np.abs(x); q = p.copy(); q[:, 0] = ax
        s = Pezzi()
        for mx, mz, cz, y0, y1 in ((5.5, 3.2, 0.0, -0.7, 0.50), (4.7, 2.6, -0.3, 0.40, 1.00), (3.9, 2.0, -0.6, 0.90, 1.50)):
            s.piu(scatola(p, (0, (y0 + y1) / 2 - 0.03, cz), (mx - 0.08, (y1 - y0) / 2 - 0.03, mz - 0.08), 0.05), 0.02)
            s.piu(scatola(p, (0, y1 - 0.09, cz), (mx, 0.09, mz), 0.06), 0.02)
            n = np.hypot(np.hypot(ripete(x, 0.62), y - y1 + 0.32) - 0.12, z - cz - mz + 0.09) - 0.035                     # una fila d'anelli sull'alzata
            s.piu(np.maximum(n, ax - mx + 0.35), 0.01)
            s.meno(ellissoide(p, (0.15, y1 + 0.33, cz + mz + 0.10), (1.9, 0.40, 0.42)), 0.10)                                # consumati nel mezzo da chi si inchinava
        # il seggio
        s.piu(scatola(p, (0, 2.22, -0.8), (1.80, 0.78, 1.36), 0.05), 0.03)
        s.piu(scatola(p, (0, 3.10, -0.76), (2.0, 0.15, 1.52), 0.07), 0.03)
        s.piu(simbolo(x, y - 2.24, z - 0.57, 0.40, 0.075, False), 0.02)
        for sx in (-1.18, 1.18):
            s.piu(np.maximum(np.maximum(np.abs(x - sx) - 0.09, np.abs(y - 2.25) - 0.62), np.abs(z - 0.56) - 0.09), 0.03)
        # i braccioli: due bestie accucciate ridotte all'osso, una voluta davanti e la zampa artigliata
        s.piu(scatola(q, (2.22, 2.75, -0.95), (0.27, 1.30, 1.35), 0.08), 0.04)
        s.piu(catena(q, [(2.22, 4.55, -2.1), (2.22, 4.28, -1.0), (2.22, 4.12, 0.1), (2.22, 4.22, 0.55)], [0.42, 0.36, 0.34, 0.36], 0.1), 0.08)
        vo = q - V(2.22, 4.02, 0.66)
        an = np.arctan2(vo[:, 1], vo[:, 2]); rr = np.hypot(vo[:, 1], vo[:, 2])
        s.piu(np.maximum(rr - 0.50, np.abs(vo[:, 0]) - 0.36) * 0.9, 0.06)
        s.meno(np.maximum(np.abs(((rr - 0.145 * (an / np.pi)) / 0.29) % 1.0 - 0.5) * 0.29 * -1 + 0.105, np.maximum(0.29 - np.abs(vo[:, 0]), rr - 0.46)) * 0.8, 0.02)
        s.piu(catena(q, [(2.22, 3.75, 0.72), (2.22, 3.0, 0.86), (2.22, 2.25, 0.60), (2.22, 1.72, 0.72)], [0.33, 0.27, 0.20, 0.26], 0.08), 0.06)
        for w in (-0.20, 0.0, 0.20):
            s.piu(catena(q, [(2.22 + w, 1.74, 0.80), (2.22 + 1.25 * w, 1.72, 1.10), (2.22 + 1.3 * w, 1.54, 1.28)], [0.14, 0.12, 0.05], 0.03), 0.04)
        # lo schienale: le lame, dalla più alta alle più basse; una è spezzata
        for xc, zc, mezzo, y1, sp in ((4.55, -2.52, 0.32, 4.7, 0.26), (3.72, -2.46, 0.42, 7.1, 0.30), (2.62, -2.40, 0.66, 9.9, 0.36)):
            d, cima = _lama(q, xc, zc, mezzo, y1, sp)
            g = guglia(q, (xc, zc), mezzo * 0.62, cima - mezzo * 0.55, cima + mezzo * 2.9)
            d = fondi(d, g, 0.04)
            rotta = np.where((x < 0) & (xc < 3), (y - 8.1 - 0.75 * (x + 2.6) + 1.3 * (rumore(p, 1.2, 72) - 0.5)) * 0.75, -9.0)
            s.piu(np.maximum(d, rotta), 0.05)
        d, cima = _lama(p, 0.0, -2.36, 1.78, 13.0, 0.46, 0.17)
        s.piu(d, 0.05)
        s.piu(guglia(p, (0.0, -2.36), 0.62, cima - 0.9, cima + 3.0), 0.05)
        w = np.abs(z + 2.36)
        s.meno(np.hypot(x, y - 12.75) - 1.02, 0.04)                                                                           # il foro
        s.piu(simbolo(x, y - 12.75, w - 0.36, 1.18, 0.20, False), 0.03)
        lama = np.maximum(np.abs(x) - 0.30 * np.clip((y - 4.6) / 1.4, 0.05, 1), w - 0.50 + 0.25 * np.abs(x))                   # la spada, sotto l'anello, la punta in giù
        s.piu(np.maximum(lama, np.maximum(4.6 - y, y - 10.6)), 0.03)
        s.piu(np.maximum(catena(np.stack([ax, y, w], 1), [(0, 10.55, 0.36), (0.75, 10.50, 0.36), (1.12, 10.86, 0.36)], [0.20, 0.17, 0.13], 0.04), -w), 0.04)
        s.piu(np.maximum(np.maximum(np.abs(x) - 0.13, np.abs(y - 11.15) - 0.55), w - 0.46), 0.03)
        s.piu(np.linalg.norm(np.stack([x, y - 10.55, w - 0.50], 1), axis=1) - 0.21, 0.02, 1.0)                                 # la gemma nella guardia
        s.d = consuma(s.d, p, 0.03, 1.5, 73, 0.05)
        return s.fine()
    return scolpisci(f, (-5.8, -0.8, -3.5), (5.8, 19.6, 3.5), 0.080)


def _filo(p, punti, fitto=0):
    """Una curva nel piano (z, y): strada percorsa e quanto si sta sopra (> 0) o sotto."""
    if fitto:
        pt, _ = curva([(0, y, z) for z, y in punti], [1] * len(punti), fitto); pt = np.array(pt)[:, [2, 1]]
    else:
        pt = np.array(punti, float)
    w = p[:, [2, 1]]; migliore = np.full(len(p), 1e9); st = np.zeros(len(p)); su = np.zeros(len(p)); fatto = 0.0
    for a, b in zip(pt[:-1], pt[1:]):
        ab = b - a; l = np.linalg.norm(ab); t = np.clip(((w - a) @ ab) / (l * l), 0, 1); q = w - a - t[:, None] * ab
        dd = np.linalg.norm(q, axis=1); m = dd < migliore - 1e-9
        lato = (ab[0] * (w[:, 1] - a[1]) - ab[1] * (w[:, 0] - a[0])) / l
        migliore = np.where(m, dd, migliore); st = np.where(m, fatto + l * t, st); su = np.where(m, np.sign(lato) * dd, su); fatto += l
    return st, su, fatto


def mantello():
    """Il mantello del re: cade dallo schienale sul seggio, poi scivola giù teso sugli spigoli dei gradini e si apre a terra. Le pieghe partono dal seggio e si aprono a
    ventaglio: creste strette, valli larghe. (Seguendo i gradini uno per uno, coi rigonfi, sembrava un materasso.) Stessi assi del trono."""
    strada = [(-1.78, 6.9), (-1.66, 5.6), (-1.48, 4.1), (-1.05, 3.44), (-0.1, 3.34), (0.62, 3.36), (0.98, 3.06), (1.06, 2.35), (1.22, 1.80), (1.58, 1.56), (2.44, 1.05), (3.36, 0.54),
              (3.92, 0.20), (4.6, 0.06), (5.9, 0.03)]
    def f(p):
        x, y, z = p.T
        st, su, tutto = _filo(p, strada, 4)
        t = st / tutto
        giu = liscio(0.40, 0.98, t)                                                                                            # dal seggio in giù si apre
        largo = 0.95 + 0.42 * liscio(0.10, 0.35, t) + 1.30 * giu
        q = x + 0.16 * np.sin(st * 0.75 + x * 0.8) * liscio(0.15, 0.6, t) + 0.05 * np.sin(st * 2.1 + x * 3.0)
        fase = q / largo * np.pi * 3.5 + 0.7
        cresta = (0.5 + 0.5 * np.cos(fase)) ** 2.1                                                                             # sette pieghe grandi, ognuna alta a modo suo
        quale = np.round(fase / (2 * np.pi)); cresta = cresta * (0.62 + 0.38 * np.sin(quale * 2.4 + 1.0))
        fine = (0.5 + 0.5 * np.cos(q / largo * np.pi * 9.0 + 1.1 * np.sin(st * 0.9))) ** 1.6                                  # e quelle piccole in mezzo
        alta = 0.09 + 0.10 * liscio(0.05, 0.25, t) * (1 - liscio(0.26, 0.40, t)) + 0.20 * giu
        d = e(su - 0.05 - alta * cresta - (0.030 + 0.03 * giu) * fine, -(su + 0.42), 0.03)
        orlo = np.abs(x + 0.14 * np.sin(st * 0.9)) - largo - 0.05 * np.sin(st * 1.7 + 1.0) * giu
        fondo = st - tutto + 0.62 - 0.55 * cresta + 0.22 * np.cos(x * 1.3 + 0.8)                                               # in fondo le creste arrivano più avanti delle valli
        bordo = e(orlo, fondo, 0.30)
        d = e(d, bordo, 0.07)
        s = Pezzi(); s.piu(d * 0.8)
        oro = np.maximum(np.maximum(d - 0.022, np.maximum(-bordo - 0.20, bordo + 0.045)), 0.8 - st)                            # il gallone d'oro lungo l'orlo
        s.piu(oro * 0.8, 0.008, 1.0)
        n = rumore(p, 5.5, 75); m = rumore(p * V(1, 0.6, 1), 2.6, 76)                                                         # il collo di pelo
        col = catena(p, [(-1.10, 6.25, -1.62), (-0.55, 6.72, -1.60), (0, 6.86, -1.60), (0.55, 6.72, -1.60), (1.10, 6.25, -1.62)], [0.26, 0.36, 0.38, 0.36, 0.26], 0.05)
        s.piu(col + 0.16 * (n - 0.5) + 0.16 * (m - 0.5), 0.05, 2.0)
        return s.fine()
    return scolpisci(f, (-3.4, -0.6, -2.4), (3.4, 7.5, 6.4), 0.048)


def corona():
    """La corona posata sul seggio: otto punte, una rotta. Larga novanta centimetri: chi la portava era alto sette metri."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z)
        s = Pezzi()
        apre = 0.40 + 0.10 * y
        s.piu(np.maximum(np.abs(r - apre) - 0.026, np.abs(y - 0.13) - 0.13))
        for yy in (0.03, 0.235):
            s.piu(np.hypot(r - apre - 0.012, y - yy) - 0.032, 0.008)
        k = np.round(a / (np.pi / 4)); u = (a - k * np.pi / 4) * apre
        alta = np.where(k % 2 == 0, 0.52, 0.36); alta = np.where(k == 1, 0.30, alta)
        t = np.clip((y - 0.24) / alta, 0, 1)
        punta = np.maximum(np.maximum(np.abs(u) - 0.125 * (1 - t) ** 0.7 * (1 + 0.55 * np.sin(np.pi * t)), np.abs(r - apre) - 0.026), np.maximum(0.2 - y, y - 0.24 - alta))
        s.piu(punta * 0.9, 0.012)
        sf = np.sqrt(u ** 2 + (r - apre) ** 2 + (y - 0.24 - alta) ** 2) - np.where(k == 1, 0.0, 0.040)
        s.piu(sf, 0.01)
        s.piu(np.sqrt((u * 0.8) ** 2 + ((r - apre - 0.03) * 1.4) ** 2 + (y - 0.13) ** 2) - np.where(k % 2 == 0, 0.062, 0.036), 0.004, 1.0)                     # le gemme
        s.d = consuma(s.d, p, 0.008, 6.0, 77)
        return s.fine()
    return scolpisci(f, (-0.62, -0.05, -0.62), (0.62, 0.86, 0.62), 0.0165)


RAGGIO = 10.5                 # l'anello spezzato, col centro a 12,5 metri


def _rune(a, r, seme=0, quante=26):
    """Il giro di lettere incise sulla faccia dell'anello: di ognuna due o tre tratti. Rende la distanza (nel piano) dal tratto più vicino."""
    k = np.floor(a / (2 * np.pi) * quante); u = ((a / (2 * np.pi) * quante) % 1.0 - 0.5) * 2 * np.pi * RAGGIO / quante; v = r - RAGGIO
    n = lambda j: caso(k + 50, np.full(len(a), j), np.full(len(a), seme))
    def tratto(x0, y0, x1, y1, quando):
        ab = V(x1 - x0, y1 - y0); q = np.stack([u - x0, v - y0], 1); t = np.clip((q @ ab) / (ab @ ab), 0, 1)
        return np.where(quando, np.linalg.norm(q - t[:, None] * ab, axis=1), 9.0)
    d = tratto(-0.02, -0.34, 0.02, 0.36, n(1) > 0.25)
    d = np.minimum(d, tratto(-0.36, 0.30, 0.36, 0.12, n(2) > 0.45)); d = np.minimum(d, tratto(-0.34, -0.30, 0.30, 0.04, n(3) > 0.55))
    d = np.minimum(d, tratto(0.34, -0.34, 0.30, 0.36, n(4) > 0.62)); d = np.minimum(d, tratto(-0.36, -0.10, -0.30, 0.34, n(5) > 0.62))
    d = np.minimum(d, np.where(n(6) > 0.66, np.abs(np.hypot(u, v) - 0.26), 9.0))
    return d


def _anello(a, r, w):
    """La sezione dell'anello: due gole, i bordi che sporgono, le rune in rilievo (il secondo materiale: di notte fanno luce)."""
    v = np.abs(r - RAGGIO); f = np.abs(w)
    s = Pezzi()
    s.piu(np.maximum(v - 0.74, f - 0.50)).piu(np.maximum(np.abs(v - 0.66) - 0.13, f - 0.64), 0.03)
    s.piu(np.hypot(v - 0.80, f) - 0.20, 0.04)
    s.meno(np.maximum(np.abs(ripete(a * RAGGIO, 2 * np.pi * RAGGIO / 26)) - 0.045, 0.44 - np.maximum(f, v * 0.62)), 0.03)
    s.piu(np.maximum(np.maximum(_rune(a, r) - 0.075, f - 0.57), 0.40 - f), 0.0, 1.0)
    return s


def anello_spezzato():
    # intero per tre quarti; manca in alto a destra. Sta su una base lunga, fra tre selle di pietra
    def f(p):
        x, y, z = p.T; yy = y - 12.5
        a = np.arctan2(x, yy) % (2 * np.pi); r = np.hypot(x, yy)
        s = _anello(a, r, z)
        s.meno(np.maximum(0.55 - a, a - 1.62) * RAGGIO * 0.8 + 2.0 * rottura(np.stack([r, a * RAGGIO, z], 1), 81, 1, 0.7), 0.02)
        for sx, su in ((-6.4, 4.15), (6.4, 4.15), (0.0, 2.0)):                                                                # le selle
            m = 1.05 - 0.05 * y
            gamba = np.maximum(np.maximum(np.maximum(np.abs(x - sx) - m, np.abs(z) - m * 0.92), (np.abs(x - sx) + np.abs(z)) * 0.7071 - m * 1.12), y - su + 0.10)
            s.piu(gamba, 0.05)
            s.piu(scatola(p, (sx, su - 0.55, 0), (1.15, 0.13, 1.08), 0.06), 0.03)
        s.piu(scatola(p, (0, 0.0, 0), (8.0, 0.55, 1.45), 0.08), 0.03).piu(scatola(p, (0, 0.62, 0), (7.6, 0.14, 1.22), 0.05), 0.03)
        s.d = consuma(s.d, p, 0.03, 1.3, 83, 0.06)
        return s.fine()
    return scolpisci(f, (-11.8, -0.6, -1.7), (11.8, 24.2, 1.7), 0.078)


def anello_pezzo():
    # un tratto caduto: coricato a terra, la faccia con le rune in su
    def f(p):
        x, y, z = p.T
        a = np.arctan2(x, z + RAGGIO) % (2 * np.pi); a = np.where(a > np.pi, a - 2 * np.pi, a); r = np.hypot(x, z + RAGGIO)
        s = _anello(a + 3.1, r, y)
        s.d = np.maximum(s.d, (np.abs(x) - 2.15 + 2.2 * rottura(p, 84, 0) + 0.2 * y) * 0.8)
        s.d = consuma(s.d, p, 0.035, 1.3, 86, 0.08)
        return s.fine()
    return scolpisci(f, (-3.6, -0.8, -1.8), (3.6, 0.8, 1.3), 0.070)


def rosone():
    """Il cerchio di lastre incise al centro della terrazza: affiora di una spanna, qualche lastra manca."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z) % (2 * np.pi); n = 28
        k = np.floor(a / (2 * np.pi) * n); u = ((a / (2 * np.pi) * n) % 1.0 - 0.5) * 2 * np.pi * r / n
        c = caso(k, k * 0 + 3, k * 0 + 1); storta = 0.05 * (c - 0.5) * (u + r - 11.0)
        s = Pezzi()
        d = np.maximum(np.maximum(np.abs(u) - np.pi * r / n + 0.07, np.abs(r - 11.0) - 0.92), y - 0.10 - storta)
        d = np.where(c > 0.86, 9.0, d)
        s.piu(np.maximum(d, -0.4 - y))
        s.meno(np.maximum(np.minimum(np.abs(np.hypot(u, r - 11.0) - 0.46), np.where(c > 0.45, np.abs(u), 9.0)) - 0.075, np.maximum(0.045 + storta - y, np.abs(r - 11.0) - 0.72)), 0.01)
        for r0, l in ((9.65, 0.20), (12.35, 0.20)):
            s.piu(np.maximum(np.maximum(np.abs(r - r0) - l, y - 0.085), -0.4 - y))
        m = rumore(p, 0.55, 88)
        s.meno((m - 0.29) * 1.6, 0.02)
        s.d = consuma(s.d, p, 0.02, 2.0, 89, 0.03)
        return s.fine()
    return scolpisci(f, (-13.0, -0.3, -13.0), (13.0, 0.3, 13.0), 0.075)


# ------------------------------------------------------------------ le case sventrate (larghe 9, profonde 7: chi le mette le stira)
def _muro(p, u, w, da, a, cima, seme, spesso=0.55, forte=0.06):
    """Un muro lungo u, col piano in w = 0. `cima(u, n)` dice fin dove arriva: è spezzato a pietre intere. Rende la distanza e la quota della cima."""
    y = p[:, 1]
    d = np.maximum(np.maximum(np.abs(w) - spesso - 0.03 * np.maximum(2.6 - y, 0), np.maximum(da - u, u - a)), -0.8 - y)
    d = conci(p, d, u, forte, seme)
    b = a_pietre(p, u, w); n = rumore(b, 0.55, seme) * 0.6 + rumore(b, 1.4, seme + 1) * 0.4 - 0.5
    alto = cima(b[:, 0], n)
    return np.maximum(d, (b[:, 1] - alto) * 0.7), alto


def _tetto_rimasto(p, u, w, y0, da, a, seme, sale=0.62, lungo=2.9):
    """Una falda di tegole rimasta appoggiata al muro: sale verso l'interno (w > 0), l'orlo in fuori si incurva in su. Rende (tegole, travi)."""
    y = p[:, 1]; t = w + 1.0
    alto = y0 + sale * t + 0.16 * np.clip(0.6 - t, 0, 2) ** 2
    pende = 1.0 / np.sqrt(1 + sale * sale)
    teg = 0.075 * np.sqrt(np.clip(1 - (ripete(u, 0.46) / 0.23) ** 2, 0, 1))
    n = rumore(np.stack([u, y * 0, w], 1), 0.8, seme) * 0.6 + rumore(np.stack([u, y * 0, w], 1), 2.4, seme + 1) * 0.4 - 0.5
    fin = np.maximum(da - u + 0.9 * n, u - a + 1.9 * n + 0.45 * t)
    d = np.maximum((np.abs(y - alto) - 0.11) * pende - teg * (y > alto), np.maximum(np.maximum(-0.35 - t, t - lungo - 1.1 * n), fin))
    trav = np.maximum(np.maximum(np.abs(ripete(u, 1.15)) - 0.10, np.abs(y - alto + 0.26) * pende - 0.13), np.maximum(np.maximum(-0.1 - t, t - lungo - 0.55 + 0.5 * n), np.maximum(da - u + 0.1, u - a - 0.8)))
    return d * 0.9, trav


def _casa(p, quale):
    """Muro di fondo sul piano z = 3,5 e muro di lato sul piano x = -4,5 (spessi 1,1: gli ostacoli); il resto sono macerie."""
    x, y, z = p.T
    s = Pezzi()
    fondo, lato = z - 3.5, x + 4.5
    if quale == 0:                                                               # la casa della porta-luna: il tondo spezzato è il segno del regno
        cima = lambda u, n: 6.3 + 2.2 * n - 2.3 * liscio(0.6, 3.6, u)
        m, _ = _muro(p, x, fondo, -5.0, 4.75, cima, 91)
        s.piu(m)
        t = np.hypot(x - 0.1, y - 2.75); an = np.arctan2(x - 0.1, y - 2.75)
        s.meno(t - 1.72, 0.03)
        s.piu(np.maximum(np.maximum(np.abs(t - 1.86) - 0.20, np.abs(fondo) - 0.70), -np.maximum(np.maximum(0.35 - an, an - 1.35), 0.5 - t)), 0.03)
        s.piu(np.maximum(np.abs(np.abs(t - 1.86) - 0.13) - 0.05, np.maximum(np.abs(fondo) - 0.76, -np.maximum(np.maximum(0.35 - an, an - 1.35), 0.5 - t))), 0.02)
        s.meno(np.maximum(np.maximum(0.45 - an, an - 1.25) * 1.6, 1.4 - t) + 0.5 * (rumore(p, 1.4, 92) - 0.5), 0.03)
        lati = lambda u, n: 5.9 + 1.8 * n - 0.62 * np.clip(3.2 - u, 0, 9)
        m, _ = _muro(p, z, lato, -3.6, 4.0, lati, 93); s.piu(m, 0.02)
        s.meno(np.maximum(ogiva(z - 0.7, y, 0.48, 1.7, 2.7), -9 - y), 0.03)
        s.piu(np.maximum(np.abs(ogiva(z - 0.7, y, 0.60, 1.62, 2.7)) - 0.09, np.abs(lato) - 0.66), 0.03)
        tegole, travi = _tetto_rimasto(p, x, -fondo, 5.75, -5.7, -1.7, 94)
        s.piu(travi, 0.0, 1.0).piu(tegole, 0.0, 2.0)
        s.piu(cumulo(p, (3.1, 1.2), 2.1, 1.25, 1), 0.05).piu(cumulo(p, (4.4, -1.6), 1.3, 0.8, 2), 0.05).piu(cumulo(p, (-2.7, -2.2), 1.2, 0.6, 3), 0.05)
    elif quale == 1:                                                             # la casa alta: due piani, le finestre a lancia, il solaio che pende
        cima = lambda u, n: 8.7 + 2.4 * n - 1.25 * np.clip(-0.4 - u, 0, 9) - 0.7 * np.clip(u - 3.2, 0, 9)
        m, _ = _muro(p, x, fondo, -5.0, 4.9, cima, 101)
        s.piu(m)
        for xc in (-0.35, 1.25, 2.85):
            s.meno(ogiva(x - xc, y, 0.46, 4.75, 6.5), 0.03)
            s.piu(np.maximum(np.abs(ogiva(x - xc, y, 0.58, 4.68, 6.5)) - 0.09, np.abs(fondo) - 0.66), 0.03)
        s.piu(np.maximum(np.maximum(np.abs(y - 4.10) - 0.17, np.abs(fondo) - 0.72), np.maximum(-4.9 - x, x - 4.6)), 0.03)          # la fascia del solaio
        s.meno(np.maximum(ogiva(x - 1.3, y, 0.95, 0.0, 1.5), -0.1 - (-fondo)), 0.04)                                             # il focolare, dentro il muro
        s.piu(np.maximum(np.abs(ogiva(x - 1.3, y, 1.12, -0.1, 1.5)) - 0.12, np.abs(fondo + 0.55) - 0.24), 0.03)
        s.piu(np.maximum(quadro(p - V(4.9, 0, 3.5), 0.62, 0.85, 0.12), np.abs(y - 2.9) - 3.7 - 0.8 * (rumore(p, 1.1, 102) - 0.5)), 0.04)         # il contrafforte
        lati = lambda u, n: 3.9 + 1.7 * n - 0.45 * np.clip(2.6 - u, 0, 9)
        m, _ = _muro(p, z, lato, -3.6, 4.0, lati, 103); s.piu(m, 0.02)
        for k, xc in enumerate((-3.0, -1.45, 0.1, 1.65, 3.2)):                                                                   # le travi: due ancora al loro posto, le altre giù
            if k in (1, 3):
                q = np.stack([x - xc, y - 3.95, z - 1.1], 1); s.piu(scatola(q, (0, 0, 0), (0.15, 0.17, 2.5), 0.03), 0.0, 1.0)
            else:
                g = giro(0, 34 + 7 * k) @ giro(1, 9 * (k - 2)); s.piu(scatola((p - V(xc, 1.75 + 0.1 * k, 1.3)), (0, 0, 0), (0.15, 0.17, 2.4), 0.03, g), 0.0, 1.0)
        assi = np.maximum(np.maximum(np.abs(y - 4.17) - 0.05, np.abs(x - 0.1) - 1.95 - 0.7 * (caso(np.floor(z / 0.34), z * 0 + 5, z * 0) - 0.5)), np.maximum(1.5 - z, np.abs(ripete(z, 0.34)) - 0.145))
        s.piu(assi, 0.0, 1.0)
        s.piu(cumulo(p, (-2.6, 1.0), 1.9, 1.15, 4), 0.05).piu(cumulo(p, (3.4, -1.0), 1.7, 0.95, 5), 0.05)
    else:                                                                        # la casa della torretta
        cima = lambda u, n: 4.6 + 2.0 * n - 0.40 * np.clip(u + 1.0, 0, 9)
        m, _ = _muro(p, x, fondo, -5.0, 4.75, cima, 111)
        s.piu(m)
        s.meno(ogiva(x - 1.4, y, 0.62, 1.15, 2.2), 0.03)
        s.piu(np.maximum(np.abs(ogiva(x - 1.4, y, 0.76, 1.05, 2.2)) - 0.10, np.abs(fondo) - 0.67), 0.03)
        lati = lambda u, n: 4.1 + 1.6 * n - 0.55 * np.clip(2.2 - u, 0, 9)
        m, _ = _muro(p, z, lato, -3.6, 4.0, lati, 113); s.piu(m, 0.02)
        c = p - V(-4.5, 0, 3.5); r = np.hypot(c[:, 0], c[:, 2]); an = np.arctan2(c[:, 0], c[:, 2])                                      # la torretta d'angolo
        guscio = conci(p, np.maximum(r - 1.55, 0.95 - r), an * 1.55, 0.06, 114)
        b = np.stack([np.floor(an * 1.55 / 1.3), np.floor(y / 0.62), r * 0], 1); n = rumore(b, 0.7, 115) - 0.5
        guscio = np.maximum(guscio, (np.floor(y / 0.62) * 0.62 + 0.3 - 9.4 - 1.5 * n - 1.25 * np.cos(an - 2.4)) * 0.7)
        s.piu(np.maximum(guscio, -0.8 - y), 0.02)
        for yy, h, sp in ((5.6, 0.16, 0.16), (8.1, 0.18, 0.20)):
            s.piu(np.maximum(np.maximum(r - 1.55 - sp, 1.2 - r), np.abs(y - yy) - h), 0.04)
        for g in (0.0, 1.57, 3.14, 4.71):
            u = r * np.sin(an - g - 0.4); s.meno(np.maximum(ogiva(u, y, 0.24, 6.25, 7.1), -np.cos(an - g - 0.4)), 0.02)
        lato8 = np.pi / 4; ang8 = np.abs(ripete(an, lato8)) / (lato8 / 2)                                                            # la gronda, rimasta per metà
        rr = r * (1 - 0.055 * (1 - ang8 ** 2)); t = np.clip((2.75 - rr) / 1.9, 0, 1.3); alto = 8.35 + 1.25 * t ** 1.6 + 0.42 * ang8 ** 4 * (1 - np.clip(t, 0, 1)) ** 1.5
        teg = 0.06 * np.abs(np.cos(an * 14))
        falda = np.maximum(np.maximum((np.abs(y - alto) - 0.10) * 0.85 - teg * (y > alto), rr - 2.75), 0.9 - r)
        s.piu(np.maximum(falda, (np.cos(an - 2.4) + 0.05 + 0.9 * (rumore(p, 1.3, 116) - 0.5)) * -1.0), 0.02, 2.0)
        s.piu(cumulo(p, (2.8, 1.3), 1.9, 1.1, 6), 0.05).piu(cumulo(p, (-1.4, -2.0), 1.6, 0.8, 7), 0.05)
    s.piu(np.maximum(np.maximum(np.abs(x - 4.5) - 0.5, np.abs(z - 2.0) - 1.15), y - 0.95 - 0.9 * (rumore(p, 1.2, 117) - 0.5)), 0.03)          # il moncone dell'altro lato
    s.d = consuma(s.d, p, 0.04, 1.5, 118 + quale, 0.07)
    return s.fine()


def casa_luna():
    return scolpisci(lambda p: _casa(p, 0), (-6.6, -0.8, -4.4), (6.4, 9.2, 5.2), 0.088)


def casa_alta():
    return scolpisci(lambda p: _casa(p, 1), (-6.0, -0.8, -4.4), (6.4, 10.6, 5.0), 0.088)


def casa_torretta():
    return scolpisci(lambda p: _casa(p, 2), (-7.6, -0.8, -4.4), (6.2, 11.6, 6.6), 0.090)


# ------------------------------------------------------------------ la torre mozza
def torre_mozza():
    """Tonda, alta ventidue metri: la breccia (verso +x) mostra la scala a chiocciola; di due gronde resta qualche falda; due finestre fanno luce."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); an = np.arctan2(z, x)                       # 0 = verso +x
        s = Pezzi()
        R = 4.30 - 0.036 * y + 0.62 * np.exp(-np.maximum(y, 0) / 1.1)
        guscio = conci(p, np.maximum(r - R, R - 1.0 - r), an * 4.1, 0.07, 121, (0.62, 1.29))
        fila = np.floor(y / 0.62); col = np.floor(an * 4.1 / 1.29 + 0.5 * (fila % 2))
        n = rumore(np.stack([col, fila, col * 0], 1), 0.45, 122) * 0.6 + rumore(np.stack([col, fila, col * 0], 1), 1.1, 123) * 0.4 - 0.5
        yb = (fila + 0.5) * 0.62; ab = an * 0.3 + 0.7 * (col + 0.5 - 0.5 * (fila % 2)) * 1.29 / 4.1
        guscio = np.maximum(guscio, (yb - 17.2 - 4.6 * np.cos(ab - 2.2) - 3.4 * n) * 0.7)
        s.piu(np.maximum(guscio, -0.8 - y))
        s.meno((np.hypot(ab / 0.62, (yb - 9.6) / 5.6) - 1.0 + 1.0 * n) * 1.7, 0.03)                                                  # la breccia
        for yy, h, sp in ((1.55, 0.20, 0.26), (6.3, 0.17, 0.22), (13.2, 0.17, 0.22)):
            s.piu(np.maximum(np.maximum(r - R - sp, R - 0.6 - r), np.maximum(np.abs(y - yy) - h, (0.35 - np.abs(an)) * 4 * (yy > 5))), 0.05)
        # la scala: gradini a spicchio attorno al fuso
        giri = 4.4; k = np.floor(an / (2 * np.pi) * 18) / 18; h = ripete(y - k * giri, giri)
        gradini = np.maximum(np.maximum(np.abs(h) - 0.17, r - 3.35), 0.3 - r)
        s.piu(np.maximum(np.maximum(gradini, y - 16.0), 0.4 - y), 0.02)
        s.piu(np.maximum(r - 0.42, y - 17.0), 0.05)
        ang = np.abs(ripete(an + 0.2, np.pi / 4)) / (np.pi / 8)
        for y0, m0 in ((6.55, 0.4), (13.45, 2.5)):                                                                                   # le gronde a otto spicchi
            rr = r * (1 - 0.06 * (1 - ang ** 2)); fuori = 6.3; t = np.clip((fuori - rr) / 2.4, 0, 1.3)
            alto = y0 + 1.35 * t ** 1.6 + 0.70 * ang ** 4 * (1 - np.clip(t, 0, 1)) ** 1.5
            teg = 0.075 * np.sqrt(np.clip(1 - (ripete(an * 5.4, 0.50) / 0.25) ** 2, 0, 1))
            falda = np.maximum(np.maximum((np.abs(y - alto) - 0.13) * 0.85 - teg * (y > alto), rr - fuori), R - 0.4 - r)
            nn = rumore(p, 0.55, 124) * 0.6 + rumore(p, 1.6, 125) * 0.4 - 0.5
            resta = np.maximum(-np.cos(an - 2.2 - m0 * 0.5) - 0.15 + 1.5 * nn, (0.75 - np.abs(an)) * 1.5)
            s.piu(np.maximum(falda, resta * 1.6), 0.02, 2.0)
            mens = np.maximum(np.maximum(np.abs(ripete(an * 4.6, 0.95)) - 0.16, np.abs(y - y0 - 0.10 + 0.42 * (r - 4.2) * -1 + 0.35) - 0.17), np.maximum(r - 5.6, R - 0.3 - r))
            s.piu(np.maximum(mens, (resta - 0.25) * 1.6), 0.03)
        for g, yy, luce in ((1.75, 3.6, 0), (3.05, 8.6, 1), (4.35, 10.4, 0), (-1.55, 4.4, 1), (2.45, 15.0, 0)):                            # le feritoie
            u = R * np.sin(an - g); davanti = np.cos(an - g) > 0
            q = np.where(davanti, ogiva(u, y, 0.27, yy, yy + 1.05), 9.0)
            s.meno(np.maximum(q, R - 0.55 - r), 0.03, float(luce))
            c = np.where(davanti, np.abs(ogiva(u, y, 0.40, yy - 0.10, yy + 1.05)) - 0.09, 9.0)
            s.piu(np.maximum(c, np.abs(r - R) - 0.12), 0.03)
        s.piu(cumulo(p, (5.6, -1.4), 2.6, 1.5, 8, (1.3, 0.8, 0.95)), 0.05).piu(cumulo(p, (4.6, 2.6), 2.0, 1.1, 9), 0.05)
        s.d = consuma(s.d, p, 0.045, 1.2, 126, 0.08)
        return s.fine()
    return scolpisci(f, (-6.9, -0.8, -6.9), (8.8, 25.5, 6.9), 0.112)


def torre_cima():
    # il pezzo di cima venuto giù, riverso: coricato lungo x, vuoto dentro
    def f(p):
        x, y, z = p.T; q = np.stack([y - 2.6, x, z], 1); r = np.hypot(q[:, 0], z); an = np.arctan2(q[:, 0], z)
        fila = np.floor(x / 0.62); col = np.floor(an * 3.4 / 1.29 + 0.5 * (fila % 2))
        n = rumore(np.stack([col, fila, col * 0], 1), 0.5, 131) - 0.5
        s = Pezzi()
        d = np.maximum(np.maximum(r - 3.35, 2.45 - r), np.abs(fila * 0.62 + 0.31) - 2.7 - 2.6 * n)
        d = d + 0.07 * (caso(fila + 90, col + 90, col * 0) - 0.5)
        s.piu(np.maximum(d, (np.sin(an - 0.5) * 3.2 - 2.0 + 3.0 * n) * 0.6))
        s.piu(cumulo(p, (3.0, 1.8), 1.8, 0.9, 10), 0.05).piu(cumulo(p, (-2.8, 2.6), 1.6, 0.8, 11), 0.05)
        s.d = consuma(s.d, p, 0.045, 1.2, 132, 0.08)
        return s.fine()
    return scolpisci(f, (-5.4, -0.8, -4.4), (5.6, 6.4, 5.2), 0.105)


# ------------------------------------------------------------------ l'acquedotto all'orizzonte (y = 0 è il filo dell'acqua: i piloni scendono di 44 metri)
CAMPATA = 23.5


def _pila(p, seme):
    x, y, z = p.T
    s = Pezzi()
    for y0, y1, m in ((-46, -30, 2.75), (-30, -15.5, 2.35), (-15.5, -1.2, 2.0)):
        mm = m + 0.018 * (y1 - y)
        d = np.maximum(quadro(p, mm, mm * 1.16, 0.5), np.maximum(y0 - y, y - y1))
        s.piu(conci(p, d, sul_lato(p), 0.16, seme, (1.05, 1.9)), 0.05)
        s.piu(np.maximum(quadro(p, m + 0.42, (m + 0.34) * 1.16, 0.3), np.abs(y - y1) - 0.42), 0.08)
    return s


def _volte(p, da=None):
    """Gli archi fra due piloni, su due ordini, e il canale in cima. `da`: dove si spezza (metri dal pilone di sinistra)."""
    x, y, z = p.T; u = x - CAMPATA / 2; mezzo = CAMPATA / 2 - 1.9
    s = Pezzi()
    s.piu(np.maximum(np.maximum(np.maximum(np.abs(u) - CAMPATA / 2, np.abs(z) - 1.75), np.abs(y + 6.2) - 6.2), -ogiva(u, y, mezzo, -60, -13.6, 1.0)))
    s.piu(np.maximum(np.maximum(np.abs(ogiva(u, y, mezzo + 0.35, -60, -13.6, 1.0)) - 0.42, np.abs(z) - 1.98), -13.6 - y), 0.05)
    s.piu(np.maximum(np.maximum(np.abs(u) - CAMPATA / 2, np.abs(z) - 2.25), np.abs(y + 0.55) - 0.36), 0.05)
    s.piu(np.maximum(np.maximum(np.abs(u) - CAMPATA / 2, np.abs(np.abs(z) - 1.62) - 0.34), np.abs(y - 0.35) - 0.75), 0.05)
    for ux in (-8.9, 8.9):                                                                          # gli occhi nei fianchi
        s.piu(np.maximum(np.hypot(u - ux, y + 4.6) - 1.45, np.abs(z) - 1.95), 0.05); s.meno(np.hypot(u - ux, y + 4.6) - 1.0, 0.05)
    basso = np.maximum(np.maximum(np.maximum(np.abs(u) - CAMPATA / 2, np.abs(z) - 1.25), np.abs(y + 21.2) - 2.6), -ogiva(u, y, mezzo - 0.2, -60, -32.0, 0.80))
    s.piu(basso, 0.05)
    if da is not None:
        b = a_pietre(p, x, z, (1.05, 1.9)); n = rumore(b, 0.26, 141) * 0.6 + rumore(b, 0.7, 142) * 0.4 - 0.5
        s.meno((da - b[:, 0] - 0.25 * b[:, 1] + 6.0 * n) * 0.7, 0.05)
    return s


def pila():
    def f(p):
        s = _pila(p, 143); s.d = consuma(s.d, p, 0.12, 0.6, 144, 0.2); return s.fine()
    return scolpisci(f, (-4.4, -44, -5.0), (4.4, 0.6, 5.0), 0.26)


def pila_rotta():
    def f(p):
        s = _pila(p, 145); b = a_pietre(p, sul_lato(p), p[:, 0], (1.05, 1.9)); n = rumore(b, 0.3, 146) - 0.5
        s.meno((-15.0 - b[:, 1] + 0.8 * p[:, 0] + 9.0 * n) * 0.7, 0.05)
        s.d = consuma(s.d, p, 0.12, 0.6, 147, 0.2); return s.fine()
    return scolpisci(f, (-4.4, -44, -5.0), (4.4, -6.0, 5.0), 0.26)


def campata():
    def f(p):
        s = _volte(p); s.d = consuma(s.d, p, 0.10, 0.6, 148, 0.18); return s.fine()
    return scolpisci(f, (-0.6, -24.4, -2.9), (24.1, 1.7, 2.9), 0.24)


def campata_rotta():
    def f(p):
        s = _volte(p, 7.5); s.d = consuma(s.d, p, 0.10, 0.6, 149, 0.18); return s.fine()
    return scolpisci(f, (-0.6, -24.4, -2.9), (15.0, 1.7, 2.9), 0.24)


# ------------------------------------------------------------------ le cose piccole
def plinto():
    # sotto i re: 3,3 metri per lato, il piano a 1,70
    def f(p):
        x, y, z = p.T; u = sul_lato(p); w = np.maximum(np.abs(x), np.abs(z))
        s = Pezzi()
        for y0, y1, m, t in ((-0.7, 0.30, 1.65, 0.05), (0.28, 0.50, 1.52, 0.10), (0.48, 1.32, 1.36, 0.04), (1.28, 1.46, 1.50, 0.08), (1.44, 1.70, 1.62, 0.05)):
            s.piu(lastra(p, m, m, y0, y1, t), 0.03)
        s.meno(np.maximum(np.maximum(np.abs(u) - 1.08, np.abs(y - 0.90) - 0.30), 1.30 - w), 0.02)
        s.piu(np.maximum(np.hypot(np.hypot(ripete(u, 0.66), y - 0.90) - 0.19, w - 1.31) - 0.05, np.abs(u) - 1.0), 0.02)
        for sx in (-1.22, 1.22):
            s.piu(np.maximum(np.maximum(np.abs(u - sx) - 0.10, np.abs(y - 0.90) - 0.42), w - 1.45), 0.02)
        n = rumore(p, 1.6, 151)
        s.meno((np.linalg.norm(p - V(1.62, 1.72, 1.5), axis=1) - 0.42 + 0.5 * (n - 0.5)) * 0.8, 0.02); s.meno((np.linalg.norm(p - V(-1.7, 0.4, 1.7), axis=1) - 0.36 + 0.5 * (n - 0.5)) * 0.8, 0.02)
        s.d = consuma(s.d, p, 0.025, 1.8, 152, 0.05)
        return s.fine()
    return scolpisci(f, (-1.95, -0.7, -1.95), (1.95, 1.9, 1.95), 0.052)


def _cordolo(seme, rotto):
    def f(p):
        x, y, z = p.T
        s = Pezzi()
        for k, (a, b) in enumerate(((-1.55, -0.52), (-0.50, 0.55), (0.57, 1.55))):
            if rotto and k == 2:
                continue
            g = 0.05 * (caso(np.full(len(p), k), np.full(len(p), seme), x * 0) - 0.5)
            s.piu(scatola(p @ giro(1, 90 * g[0]), ((a + b) / 2, 0.02 + g[0], 2 * g[0]), ((b - a) / 2, 0.30, 0.27), 0.08), 0.01)
        s.meno(np.maximum(np.abs(y - 0.22) - 0.022, 0.235 - np.abs(z)), 0.02)
        s.d = consuma(s.d, p, 0.035, 2.4, seme, 0.06)
        return s.fine()
    return scolpisci(f, (-1.8, -0.4, -0.45), (1.8, 0.45, 0.45), 0.036)


def cordolo():
    return _cordolo(161, False)


def cordolo_rotto():
    return _cordolo(164, True)


def lampione():
    """Di ferro battuto, alto 4,6 metri: il braccio va verso -x e regge la gabbia (il lume sta a (-1,15, 3,47))."""
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z)
        s = Pezzi()
        s.piu(scatola(p, (0, 0.02, 0), (0.30, 0.20, 0.30), 0.05), 0, 0.0)
        s.piu(np.maximum(np.maximum(np.abs(x), np.abs(z)) - 0.21 + 0.09 * y, np.abs(y - 0.45) - 0.35), 0.04)
        torto = 0.012 * np.cos(4 * a + 9.0 * y)
        s.piu(np.maximum(r - 0.082 + 0.004 * y - torto, np.abs(y - 2.55) - 2.1), 0.04)
        for yy in (0.95, 2.6, 4.15):
            s.piu(np.hypot(r - 0.085, (y - yy) * 0.8) - 0.045, 0.02)
        s.piu(guglia(p, (0, 0), 0.085, 4.62, 5.15, False), 0.02)
        s.piu(catena(p, *curva([(0, 4.05, 0), (-0.32, 4.38, 0), (-0.80, 4.62, 0), (-1.15, 4.50, 0), (-1.24, 4.30, 0), (-1.12, 4.22, 0)], [0.060, 0.055, 0.050, 0.046, 0.040, 0.028], 5)), 0.03)
        s.piu(catena(p, *curva([(0, 3.45, 0), (-0.30, 3.62, 0), (-0.46, 3.92, 0), (-0.34, 4.14, 0), (-0.20, 4.02, 0), (-0.27, 3.90, 0)], [0.040, 0.038, 0.035, 0.032, 0.027, 0.018], 5)), 0.02)
        s.piu(catena(p, [(-1.15, 4.46, 0), (-1.15, 4.06, 0)], [0.030, 0.030]), 0.01)                                  # la catena
        for k in range(3):
            q = p - V(-1.15, 4.36 - 0.13 * k, 0); q = q if k % 2 else q[:, [2, 1, 0]]
            s.piu(np.hypot(np.hypot(q[:, 0], q[:, 1] * 0.8) - 0.050, q[:, 2]) - 0.020, 0.0)
        g = p - V(-1.15, 0, 0); gr = np.hypot(g[:, 0], g[:, 2]); ga = np.arctan2(g[:, 0], g[:, 2])                          # la gabbia a sei stecche, bombata
        panc = 0.17 + 0.095 * np.sin(np.clip((y - 3.36) / 0.62, 0, 1) * np.pi)
        u = ripete(ga, np.pi / 3) * panc
        s.piu(np.maximum(np.hypot(u, gr - panc) - 0.021, np.abs(y - 3.67) - 0.32), 0.0)
        for yy, rr in ((3.36, 0.18), (3.67, 0.268), (3.98, 0.18)):
            s.piu(np.hypot(gr - rr, y - yy) - 0.024, 0.01)
        s.piu(np.maximum(gr - 0.19, np.abs(y - 3.35) - 0.028), 0.01)
        s.piu(np.maximum(gr - 0.235 * np.clip((4.20 - y) / 0.22, 0, 1), np.abs(y - 4.09) - 0.11), 0.01)
        s.piu(capsula(p, V(-1.15, 3.33, 0), V(-1.15, 3.20, 0), 0.030, 0.010), 0.01)
        return s.fine()
    return scolpisci(f, (-1.55, -0.2, -0.42), (0.42, 5.3, 0.42), 0.0165)


def braciere():
    # la coppa di ferro su un fusto di pietra a petali: la fiamma sta a 1,45
    def f(p):
        x, y, z = p.T; r = np.hypot(x, z); a = np.arctan2(x, z)
        s = Pezzi()
        s.piu(np.maximum(r - 0.72 + 0.03 * np.abs(np.cos(4 * a)), np.abs(y + 0.15) - 0.32), 0).piu(np.maximum(r - 0.60, np.abs(y - 0.24) - 0.09), 0.03)
        s.piu(np.maximum(r - 0.33 - 0.09 * np.cos((y - 0.62) * 5.0) ** 2 + 0.03 * np.abs(np.cos(6 * a)), np.abs(y - 0.62) - 0.36), 0.05)
        coppa = np.maximum(np.abs(np.hypot(r, (y - 1.55) * 1.55) - 0.92) - 0.055, y - 1.46)
        s.piu(coppa, 0.02, 1.0).piu(np.hypot(r - 0.93, y - 1.45) - 0.075, 0.02, 1.0)
        k = np.round(a / (np.pi / 3)); u = (a - k * np.pi / 3) * 0.95
        s.piu(catena(np.stack([u, y, r], 1), [(0, 1.30, 0.93), (0, 1.52, 1.10), (0, 1.80, 1.06), (0, 1.94, 0.94)], [0.055, 0.055, 0.045, 0.018], 0.02), 0.02, 1.0)     # sei artigli sull'orlo
        n = lastroni(p, (0.22, 0.20, 0.22), 171)[0]
        s.piu(np.maximum(np.maximum(r - 0.86, y - 1.32 - 0.16 * n + 0.10 * r), 1.12 - y), 0.01)                                                                                           # la brace spenta
        s.d = consuma(s.d, p, 0.012, 2.6, 172, 0.02)
        return s.fine()
    return scolpisci(f, (-1.3, -0.4, -1.3), (1.3, 2.1, 1.3), 0.034)


def _gradino(seme, rotto):
    """Un gradone della scala grande, largo 17 metri (chi lo mette lo stira), consumato nel mezzo."""
    def f(p):
        x, y, z = p.T; k = np.floor(x / 1.7 + 0.5 * seme); c = caso(k + 60, k * 0 + seme, k * 0)
        s = Pezzi()
        y1 = 0.35 + 0.05 * (c - 0.5) - 0.10 * np.exp(-(x / 3.4) ** 2) + 0.02 * (caso(k + 60, k * 0 + 7, k * 0) - 0.5) * z
        d = e(np.maximum(np.abs(x) - 8.5, np.abs(z + 0.04 * (c - 0.5)) - 1.05), y - y1, 0.09)
        s.piu(np.maximum(d, -0.6 - y))
        s.piu(np.maximum(np.maximum(np.abs(x) - 8.5, np.abs(z + 1.02) - 0.09), np.abs(y - y1 + 0.12) - 0.08), 0.03)
        s.meno(np.maximum(np.abs(ripete(x, 1.7, 0.5 * seme)) - 0.035, y1 - 0.13 - y), 0.05)
        n = rumore(p, 0.7, seme + 180) * 0.6 + rumore(p, 1.9, seme + 181) * 0.4
        s.meno((n - (0.27 if rotto else 0.20)) * 1.5 + 0.25 * np.clip(0.2 - y, 0, 1), 0.04)
        s.d = consuma(s.d, p, 0.03, 1.7, seme + 182, 0.05)
        return s.fine()
    return scolpisci(f, (-8.8, -0.6, -1.35), (8.8, 0.65, 1.35), 0.070)


def gradone():
    return _gradino(1, False)


def gradone_rotto():
    return _gradino(2, True)


def spalletta():
    # il parapetto ai lati della scala: un tratto di due metri (z), col suo pilastrino
    def f(p):
        x, y, z = p.T
        s = Pezzi()
        s.piu(scatola(p, (0, 0.25, 0), (0.40, 0.75, 1.12), 0.04))
        s.piu(scatola(p, (0, 1.06, 0), (0.55, 0.12, 1.14), 0.06), 0.03)
        s.meno(np.maximum(np.maximum(np.abs(z + 0.10) - 0.62, np.abs(y - 0.55) - 0.25), 0.33 - np.abs(x)), 0.02)
        s.piu(np.hypot(np.hypot(z + 0.10, y - 0.55) - 0.16, np.abs(x) - 0.34) - 0.045, 0.02)
        q = p - V(0, 0, 0.86)
        s.piu(scatola(q, (0, 0.45, 0), (0.50, 0.95, 0.26), 0.05), 0.03).piu(scatola(q, (0, 1.42, 0), (0.60, 0.10, 0.36), 0.05), 0.02)
        s.piu(ellissoide(q, (0, 1.74, 0), (0.26, 0.28, 0.26)), 0.03).piu(ellissoide(q, (0, 2.02, 0), (0.09, 0.16, 0.09)), 0.04)
        s.d = consuma(s.d, p, 0.025, 1.9, 191, 0.05)
        return s.fine()
    return scolpisci(f, (-0.8, -0.6, -1.3), (0.8, 2.3, 1.4), 0.042)


def _macerie(seme, r, alto, pezzi_):
    """Un mucchio di pietre squadrate, coi resti di quello che erano: mezzo capitello, un pezzo d'anello."""
    def f(p):
        x, y, z = p.T
        s = Pezzi(); g = np.random.default_rng(seme)
        s.piu(cumulo(p, (0.0, 0.0), r * 0.92, alto * 0.72, seme % 13 + 1, (0.95, 0.60, 0.72)))
        for k in range(pezzi_):
            t = (k + 0.5) / pezzi_; an = g.uniform(0, 2 * np.pi); d = r * np.sqrt(t) * 0.86
            m = V(g.uniform(0.32, 0.66), g.uniform(0.20, 0.32), g.uniform(0.24, 0.44)) * (1.15 - 0.35 * t)
            c = V(np.sin(an) * d, max(0.10, alto * (1 - t) * 0.72 + g.uniform(-0.05, 0.10)), np.cos(an) * d)
            gira = giro(1, g.uniform(0, 180)) @ giro(0, g.uniform(-28, 28)) @ giro(2, g.uniform(-30, 30))
            s.piu(scatola(p, tuple(c), tuple(m), 0.045, gira), 0.012)
        s.d = consuma(s.d, p, 0.03, 2.2, seme + 3, 0.05)
        return s.fine()
    b = r + 0.7
    return scolpisci(f, (-b, -0.4, -b), (b, alto + 0.7, b), 0.056)


def macerie_a():
    return _macerie(201, 1.6, 0.95, 11)


def macerie_b():
    return _macerie(207, 2.3, 1.3, 16)


def macerie_c():
    return _macerie(213, 1.1, 0.55, 6)


FORME = {n: globals()[n] for n in ("pilone_intero", "pilone_rotto", "braccio_teso", "mano_caduta", "manica_caduta", "colonna", "colonna_tronca", "colonna_mozza", "colonna_drago", "rocchio",
         "costola_lunga", "costola_media", "costola_corta", "architrave", "architrave_rotta", "trono", "mantello", "corona", "anello_spezzato", "anello_pezzo", "rosone", "casa_luna", "casa_alta",
         "casa_torretta", "torre_mozza", "torre_cima", "pila", "pila_rotta", "campata", "campata_rotta", "plinto", "cordolo", "cordolo_rotto", "lampione", "braciere", "gradone", "gradone_rotto",
         "spalletta", "macerie_a", "macerie_b", "macerie_c")}
# quanta parte dei triangoli resta (rada.py, `snellisci`): dove la pietra è piana ne bastano pochi, spigoli e rilievi tengono i loro. Sotto la metà le cose che si guardano da
# vicino cominciano a sfaccettarsi. Mai più di 120 mila (65 mila vertici per forma).
RESTA = {"pilone_intero": 0.28, "pilone_rotto": 0.36, "trono": 0.26, "mantello": 0.32, "corona": 0.40, "anello_spezzato": 0.26, "anello_pezzo": 0.45, "rosone": 0.20, "casa_luna": 0.35, "casa_alta": 0.35,
         "casa_torretta": 0.35, "torre_mozza": 0.20, "torre_cima": 0.32, "pila": 0.24, "pila_rotta": 0.24, "campata": 0.22, "campata_rotta": 0.30, "cordolo": 0.22, "cordolo_rotto": 0.26, "gradone": 0.24,
         "gradone_rotto": 0.24, "lampione": 0.20, "braciere": 0.30, "spalletta": 0.28, "plinto": 0.24, "architrave": 0.32, "architrave_rotta": 0.36, "colonna": 0.34, "colonna_drago": 0.36,
         "macerie_a": 0.34, "macerie_b": 0.34, "macerie_c": 0.40}
TINTE = {"mantello": (120, 40, 44), "corona": (190, 150, 70), "lampione": (90, 92, 100)}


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
    tieni, facce = snellisci(p, n, c, f, min(120000, int(len(f) * RESTA.get(nome, 0.55))))
    forma = (p[tieni], n[tieni], c[tieni], facce)
    print("%-16s %6d triangoli, ne restano %6d (%d vertici)" % (nome, len(f), len(facce), len(tieni)), flush=True)
    if dove:
        foto(dove, nome, forma, grande, ((205, 8), (150, 14), (20, 10)), TINTE.get(nome, (150, 146, 156)))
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
