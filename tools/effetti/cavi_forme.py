"""Gli attrezzi dei guerrieri vuoti (terrecotte.py): il guscio, i tubi tappati, le piastrine, gli squarci, le ossa di base_uomo, e la strada dalla formula alla pelle."""
import os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI); sys.path.insert(0, os.path.join(QUI, '..', 'gesti'))
from scolpisci import V, fondi, togli, capsula, catena, curva, ellissoide, scatola, anello, giro
from statue import rumore, liscio, specchia, consuma, ovale, fra, cerchio, _volto, Pezzi
from belve_rete import _spigoli, INTORNO, semplifica, normali_di, tieni_grandi, compatta, unito

CHI = ['?']                                                   # che cosa si sta scolpendo, per gli avvisi
SP = 0.015                                                    # quanto è spesso il coccio

# dove stanno le ossa del corpo d'uomo nella posa a braccia aperte
ANCA, GINOCCHIO, CAVIGLIA = V(0.148, 1.267, -0.046), V(0.148, 0.713, -0.047), V(0.148, 0.124, -0.113)
SPALLA, GOMITO, POLSO = V(0.274, 1.892, -0.084), V(0.598, 1.892, -0.094), V(0.912, 1.892, -0.084)
CRANIO, SCALA_T = V(0.0, 2.212, -0.012), 1.30


# ------------------------------------------------------------------ il pezzo
class Coccio(Pezzi):
    """Un guscio: la forma di fuori (come `Pezzi`: `piu`, `meno`, con il materiale), poi il vuoto. Materiali: 0 argilla, 1 stoffa, 2 lamelle, 3 capelli, 4 borchie."""
    def __init__(self, p):
        super().__init__(); self.p = p; self.vuoto = None

    def scava(self, d):
        """Aggiunge un volume al vuoto interno."""
        self.vuoto = d if self.vuoto is None else np.minimum(self.vuoto, d); return self

    def fine(self, sbreccia=0.0, seme=0, grana=9.0, schegge=None):
        d, p = self.d, self.p
        if sbreccia > 0:
            d = consuma(d, p, sbreccia, grana, seme, sbreccia * 1.6 if schegge is None else schegge)
        brace = np.zeros(len(p)); fuliggine = np.zeros(len(p))
        if self.vuoto is not None:
            v = self.vuoto
            fuliggine = np.clip(1.0 - np.abs(v) / 0.045, 0, 1)                  # il nero di fumo attorno alle bocche
            brace = np.where(-v > d - 0.0008, 1.0, 0.0)
            d = togli(d, v, 0.003)
        return d, {'m': self.m, 'brace': brace, 'fuliggine': fuliggine}


def tappi(d, u, u0, u1, fondo0=0.0, fondo1=0.0, sp=SP):
    """Un tubo (distanza d) tagliato fra u0 e u1, e il vuoto dentro ai due capi: rende (fuori, vuoto)."""
    fuori = np.maximum(d, np.maximum(u0 - u, u - u1)); vuoto = None
    for capo, fondo, segno in ((u0, fondo0, 1.0), (u1, fondo1, -1.0)):
        if fondo <= 0:
            continue
        q = np.maximum(d + sp, (u - capo) * segno - fondo); vuoto = q if vuoto is None else np.minimum(vuoto, q)
    return fuori, vuoto


def lamelle(d, u, giro_, fila, colonne, alza=0.010, k0=0.0):
    """File di piastrine che si coprono: nella rete ci sono solo i gradini fra una fila e l'altra (fanno la sagoma); le piastre, i lacci e le borchie li disegna
    `cotto.gdshader` con gli stessi numeri. u: metri lungo la fila, giro_: 0…1 attorno (qui serve solo a non farle tutte dritte)."""
    r = u / fila + k0; f = r - np.floor(r)
    return d - alza * (0.10 + 0.90 * f) + 0.0016 * np.cos(giro_ * 2 * np.pi * colonne)


def squarcio(o, seme, r0, r1, punte=9):
    """Un buco a schegge visto di fronte (o: due coordinate dal centro): distanza dall'orlo, un poligono dalle punte lunghe e corte a caso."""
    dado = np.random.default_rng(seme); an = np.arctan2(o[:, 1], o[:, 0]) / (2 * np.pi) % 1.0
    a = (np.arange(punte) + dado.uniform(-0.32, 0.32, punte)) / punte; r = dado.uniform(r0, r1, punte); r[::2] = r0 + (r[::2] - r0) * 0.35
    a = a % 1.0; i = np.argsort(a); a, r = a[i], r[i]
    return np.hypot(o[:, 0], o[:, 1]) - np.interp(an, np.concatenate([[a[-1] - 1], a, [a[0] + 1]]), np.concatenate([[r[-1]], r, [r[0]]]))


# ------------------------------------------------------------------ le mani: il palmo e le dita snodate, una falange per osso
def dita(sk):
    """[(osso, da, a, raggio da, raggio a)] di tutte le falangi della mano sinistra."""
    esce = []
    for dito, r in (('index', 0.0225), ('middle', 0.0235), ('ring', 0.0225), ('pinky', 0.0200)):
        for i in (1, 2, 3):
            esce.append(('hand_L_%s%d' % (dito, i), sk['hand_L_%s%d' % (dito, i)], sk['hand_L_%s%d' % (dito, i + 1)], r * (1.06 - 0.06 * i), r * (1.0 - 0.07 * i)))
    for i in (1, 2, 3):
        esce.append(('hand_L_thumb%d' % i, sk['hand_L_thumb%d' % i], sk['hand_L_thumb%d' % (i + 1)], 0.0265 - 0.002 * i, 0.0245 - 0.002 * i))
    return esce


def palmo(p, st):
    s = Coccio(p); x, y, z = p.T
    s.piu(ellissoide(p, (0.985, 1.888, -0.076), (0.092, 0.033, 0.066)))
    s.piu(scatola(p, (1.012, 1.886, -0.080), (0.054, 0.022, 0.058), 0.018), 0.012)
    s.piu(ellissoide(p, (0.966, 1.868, -0.040), (0.044, 0.028, 0.032)), 0.012)
    s.piu(capsula(p, V(0.895, 1.892, -0.084), V(0.95, 1.890, -0.080), 0.040, 0.036), 0.010)
    for zz in (-0.032, -0.065, -0.100, -0.129):                # le nocche
        s.piu(ellissoide(p, (1.056, 1.898, zz), (0.020, 0.018, 0.016)), 0.006, 0)
    return s.fine(0.0015, 111 + st['seme'], 14.0)


def falange(p, da, a, ra, rb):
    d = capsula(p, da, da + (a - da) * 0.94, ra, rb) ; u = (p - da) @ (a - da) / ((a - da) @ (a - da))
    d = d - 0.0022 * np.exp(-((u - 0.04) / 0.10) ** 2)
    return d, {'m': np.zeros(len(p)), 'brace': np.zeros(len(p)), 'fuliggine': np.zeros(len(p))}


# ------------------------------------------------------------------ dalla formula alla pelle
def pelle(f, mn, mx, passo):
    """Punti e triangoli della superficie f = 0, coi punti portati proprio sulla superficie."""
    mn, mx = V(*mn), V(*mx); n = np.ceil((mx - mn) / passo).astype(int) + 1
    g = np.stack(np.meshgrid(*[mn[i] + passo * np.arange(n[i]) for i in range(3)], indexing='ij'), -1).reshape(-1, 3)
    D = np.concatenate([f(g[i:i + 400000])[0] for i in range(0, len(g), 400000)]).reshape(n)
    lati = [k for k, q in (('-x', D[0]), ('+x', D[-1]), ('-y', D[:, 0]), ('+y', D[:, -1]), ('-z', D[:, :, 0]), ('+z', D[:, :, -1])) if q.min() < 0]
    if lati:
        print('  attenzione: %s tocca il bordo della griglia: %s' % (CHI[0], ' '.join(lati)), file=sys.stderr)
    N = n + 1; tutte = []
    for a, i, fuori, dove in _spigoli(D < 0, D, mn, passo):
        u, w = [(1, 2), (2, 0), (0, 1)][a]; quattro = []
        for du, dw in INTORNO:
            c = i.copy(); c[:, u] += du; c[:, w] += dw; quattro.append((c[:, 0] * N[1] + c[:, 1]) * N[2] + c[:, 2])
        tutte.append((np.stack(quattro, 1), fuori, dove))
    q, fuori, dove = (np.concatenate([t[k] for t in tutte]) for k in range(3))
    _, ind = np.unique(q, return_inverse=True); ind = ind.reshape(q.shape); nv = ind.max() + 1; conta = np.bincount(ind.ravel(), minlength=nv)
    P = np.stack([np.bincount(ind.ravel(), np.repeat(dove[:, k], 4), nv) for k in range(3)], 1) / conta[:, None]
    ind = np.where(fuori[:, None], ind[:, ::-1], ind)
    corta = (np.linalg.norm(P[ind[:, 0]] - P[ind[:, 2]], axis=1) <= np.linalg.norm(P[ind[:, 1]] - P[ind[:, 3]], axis=1))[:, None]
    T = np.concatenate([np.where(corta, ind[:, [0, 1, 2]], ind[:, [1, 2, 3]]), np.where(corta, ind[:, [0, 2, 3]], ind[:, [1, 3, 0]])])
    T = T[(T[:, 0] != T[:, 1]) & (T[:, 1] != T[:, 2]) & (T[:, 2] != T[:, 0])]
    return tieni_grandi(posa(f, P, passo), T, 40)


def grad(f, p, e):
    return np.stack([f(p + e * np.eye(3)[i])[0] - f(p - e * np.eye(3)[i])[0] for i in range(3)], 1) / (2 * e)


def posa(f, P, passo, giri=3):
    casa = P.copy()
    for _ in range(giri):
        g = grad(f, P, passo * 0.3); P = P - (f(P)[0] / np.maximum((g * g).sum(1), 0.05))[:, None] * g
        P = casa + np.clip(P - casa, -passo * 0.6, passo * 0.6)
    return P


def _di_che(f, p):
    """Il materiale in ogni punto; 8 = dentro al vuoto."""
    e = f(p)[1]; return np.where(e['brace'] > 0.5, 8, np.round(e['m'])).astype(int)


def _rifila(f, P, T, parte, passo, giri=2):
    """I confini fra due materiali, e gli orli dei vuoti, seguono i quadretti della griglia: a scalini. Fra i due triangoli di ogni lato di confine si cerca dove il
    materiale cambia davvero (sei dimezzamenti), e lì si portano i punti. Gli occhi, i galloni e le borchie hanno così un bordo pulito."""
    P = P.copy(); nv = len(P); s = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1); t = np.tile(np.arange(len(T)), 3)
    k = s[:, 0] * nv + s[:, 1]; o = np.argsort(k, kind='stable'); k, s, t = k[o], s[o], t[o]
    u = np.flatnonzero((k[1:] == k[:-1]) & (parte[t[1:]] != parte[t[:-1]]))
    if not len(u):
        return P
    lati, chi = s[u], parte[t[u]]; quanti = np.bincount(lati.ravel(), minlength=nv); v = np.flatnonzero(quanti)
    for _ in range(giri):
        a, b = P[T[t[u]]].mean(1), P[T[t[u + 1]]].mean(1)
        for _ in range(6):
            m = (a + b) / 2; di_a = (_di_che(f, m) == chi)[:, None]; a, b = np.where(di_a, m, a), np.where(di_a, b, m)
        x = np.repeat((a + b) / 2, 2, 0); dove = np.stack([np.bincount(lati.ravel(), x[:, i], nv) for i in range(3)], 1)[v] / quanti[v, None]
        P[v] = posa(f, P[v] + np.clip(dove - P[v], -passo * 0.6, passo * 0.6), passo, 2)
    return P


def pezzo(f, mn, mx, passo, meta, importa=None):
    """Un guscio finito: punti, normali, colori (4), materiale di ogni punto, triangoli. `meta`: quanti triangoli tenere; `importa`: quanto conta ogni punto quando se ne
    tolgono (gli occhi più della nuca). Dove cambia il materiale, e sull'orlo dove comincia il vuoto, i punti sono doppi: lo spigolo resta vivo e il fuoco non sbava fuori."""
    P, T = pelle(f, mn, mx, passo)
    parte = _di_che(f, P[T].mean(1)); P = _rifila(f, P, T, parte, passo)
    if meta and len(T) > meta:
        P, T, parte = semplifica(P, T, meta, peso=np.ones(len(P)) if importa is None else importa(P), parte=parte)
    fuori = []; n0 = 0
    for k in np.unique(parte):
        p, t = compatta(P, T[parte == k]); nf = normali_di(p, t); g = unito(grad(f, p, passo * 0.5)); d = (g * nf).sum(1)[:, None]
        n = unito(nf + g * np.clip((d - 0.35) / 0.4, 0, 1) * 1.5)                                                      # dove la formula e la rete non vanno d'accordo comanda la rete
        luce = np.zeros(len(p))
        for h, w in ((2.0, 0.40), (5.0, 0.34), (11.0, 0.26)):
            luce += w * np.clip(f(p + n * passo * h)[0] / (passo * h), 0, 1)
        dentro = -f(p - n * passo * 1.6)[0] / (passo * 1.6); nero = f(p)[1]['fuliggine']
        c = np.stack([luce, np.full(len(p), float(k == 8)), np.clip(1.25 - dentro * 1.25, 0, 1), 1.0 - nero], 1)
        fuori.append((p, n, np.clip(c, 0, 1), np.full(len(p), 0.0 if k == 8 else float(k)), t + n0)); n0 += len(p)
    return tuple(np.concatenate([z[i] for z in fuori]) for i in range(5))


def specchiato(z):
    P, n, c, m, T = z; s = V(-1, 1, 1)
    return P * s, n * s, c, m, T[:, ::-1]
