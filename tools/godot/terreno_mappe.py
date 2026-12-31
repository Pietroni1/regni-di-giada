# I materiali delle mappe lontane (Selva, Distesa, Vestigia, Lago): gli otto riquadri di terreno_mappe.png e di terreno_mappe_notte.png. Li
# chiama texture_terreno.py, che scrive gli atlanti:
#   python3 tools/godot/texture_terreno.py --solo terreno_mappe,terreno_mappe_notte [--riquadri 3,5] [--anteprima cartella]
# Tutto è dipinto da codice (numpy): nessuna immagine presa altrove. Ordine dei riquadri (lo usano TerraLontana.STRATI e i passi):
#   0 muschio, 1 foglie di bambù, 2 terra umida, 3 roccia muschiosa, 4 sabbia rossa, 5 arenaria, 6 argilla crepata, 7 ghiaia del deserto
#
# Pittura a rilievo. Si lavora su una tela larga il doppio del riquadro. Ogni cosa che ci si posa (foglia, sasso, cuscino di muschio) ha
# la sua quota: copre quello che sta più in basso e gli fa ombra, come oggetti veri su un tavolo. Prima si fanno le forme (`_forme_…`), poi
# due tavolozze, il giorno e la notte, colorano le stesse: all'alba e al tramonto un'immagine sfuma nell'altra senza nuotare. Le quote
# sono in punti della tela (2,4 mm l'uno), la luce viene dall'alto a sinistra. Tre regole per i ritocchi:
#   - niente cose uniche (una pozza grande, un masso chiaro): ogni cinque metri tornano, e da lontano si contano;
#   - nell'altezza niente grana fine: il rilievo dello shader la fa friggere;
#   - di notte un punto chiaro e saturo fa luce (terreno.gdshader): poche luci, sottili, messe con `accesi` in `finisci`.
import math, sys
from functools import lru_cache
import numpy as np
from texture_terreno import N, PASSO, pari

TELA = N * 2
PT = TELA / PASSO                                                         # punti della tela per metro
LUCE = np.array([-0.50, -0.62, 0.60]) / math.sqrt(0.25 + 0.3844 + 0.36)   # da dove viene la luce dipinta: alto a sinistra


def _onde():
    return np.fft.fftfreq(TELA, 1 / TELA)[:, None], np.fft.rfftfreq(TELA, 1 / TELA)[None, :]


def nube(da, a, seme, pendenza=1.0, stira=1.0):
    """Rumore senza griglia né giunte: onde in ogni direzione, fra `da` e `a` per riquadro, le lunghe più forti delle corte. Media 0,
    scarto 1. `stira` > 1: macchie più larghe che alte."""
    fy, fx = _onde()
    f = np.hypot(fy, fx * stira); f[0, 0] = 1.0
    amp = f ** -(pendenza + 1.0) * (1 - np.exp(-(f / da) ** 6)) * np.exp(-(f / a) ** 4); amp[0, 0] = 0.0
    v = np.fft.irfft2(np.fft.rfft2(np.random.default_rng(seme).normal(size=(TELA, TELA))) * amp, s=(TELA, TELA))
    return (v / v.std()).astype(np.float32)


def sfoca(v, s):
    """Sfocatura gaussiana larga `s` punti, che avvolge ai bordi."""
    lato = v.shape[0]
    fy, fx = np.fft.fftfreq(lato)[:, None], np.fft.rfftfreq(lato)[None, :]
    return np.fft.irfft2(np.fft.rfft2(v) * np.exp(-2 * (np.pi * s) ** 2 * (fy * fy + fx * fx)), s=v.shape).astype(np.float32)


def leggi(v, x, y):
    """Il valore di `v` nei punti (x, y) della tela, anche a metà fra due e oltre i bordi."""
    x0, y0 = np.floor(x), np.floor(y)
    fx, fy = (x - x0).astype(np.float32), (y - y0).astype(np.float32)
    i0, j0 = x0.astype(np.int32) % TELA, y0.astype(np.int32) % TELA
    i1, j1 = (i0 + 1) % TELA, (j0 + 1) % TELA
    return (v[j0, i0] * (1 - fx) + v[j0, i1] * fx) * (1 - fy) + (v[j1, i0] * (1 - fx) + v[j1, i1] * fx) * fy


def scala(v, a, b):
    """Da 0 (v <= a) a 1 (v >= b), morbido; anche alla rovescia se a > b."""
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def rampa(t, tav):
    """Il colore lungo una tavolozza, dall'ombra (0) alla luce (1). `tav`: i colori in fila."""
    tav = np.asarray(tav, np.float32); k = len(tav) - 1
    p = np.clip(t, 0, 1) * k; i = np.minimum(p.astype(np.int32), k - 1); f = (p - i)[..., None]
    return tav[i] * (1 - f) + tav[i + 1] * f


def rampe(t, quale, tavole):
    """Come `rampa`, ma ogni punto ha la tavolozza sua (`quale` = numero della tavolozza; tutte lunghe uguali)."""
    tav = np.asarray(tavole, np.float32); k = tav.shape[1] - 1
    p = np.clip(t, 0, 1) * k; i = np.minimum(p.astype(np.int32), k - 1); f = (p - i)[..., None]
    return tav[quale, i] * (1 - f) + tav[quale, i + 1] * f


def vela(c, colore, t):
    """Un velo di colore sopra il dipinto, forte `t` (0..1)."""
    return c + (np.asarray(colore, np.float32) - c) * t[..., None]


def reticolo(nx, ny, seme, px=None, py=None, caso=0.75):
    """Cellule attorno a nx per ny semi sparsi (px, py: dove si legge, in punti della tela, per piegare il disegno). Ritorna distanza dal
    seme e dal bordo (in lati di cella), numero della cella e posizione rispetto al seme. Il bordo è misurato dritto: le fessure ricavate
    da lì hanno la stessa larghezza dappertutto."""
    r = np.random.default_rng(seme)
    sx, sy = 0.5 + caso * (r.random((ny, nx)) - 0.5), 0.5 + caso * (r.random((ny, nx)) - 0.5)
    if px is None:
        px, py = np.arange(TELA, dtype=np.float32)[None, :], np.arange(TELA, dtype=np.float32)[:, None]
    x, y = np.broadcast_arrays(px * nx / TELA, py * ny / TELA)
    ix, iy = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32)
    vicini = []
    d1 = np.full((TELA, TELA), 99.0, np.float32); num = np.zeros((TELA, TELA), np.int32)
    ax, ay = np.zeros_like(d1), np.zeros_like(d1)
    for dj in (-1, 0, 1):
        for di in (-1, 0, 1):
            j, i = (iy + dj) % ny, (ix + di) % nx
            ux, uy = (ix + di + sx[j, i] - x).astype(np.float32), (iy + dj + sy[j, i] - y).astype(np.float32)
            d = ux * ux + uy * uy
            piu = d < d1
            d1 = np.where(piu, d, d1); num = np.where(piu, j * nx + i, num); ax = np.where(piu, ux, ax); ay = np.where(piu, uy, ay)
            vicini.append((ux, uy))
    bordo = np.full((TELA, TELA), 9.0, np.float32)
    for ux, uy in vicini:
        wx, wy = ux - ax, uy - ay
        l = np.sqrt(wx * wx + wy * wy)
        b = np.where(l > 1e-3, ((ux + ax) * wx + (uy + ay) * wy) * 0.5 / np.maximum(l, 1e-3), 9.0)
        bordo = np.minimum(bordo, b)
    return np.sqrt(d1), bordo, num, -ax, -ay


def pendii(z):
    return (np.roll(z, -1, 1) - np.roll(z, 1, 1)) * 0.5, (np.roll(z, -1, 0) - np.roll(z, 1, 0)) * 0.5


def lume(gx, gy):
    """Quanto un pendio guarda la luce: 1 in piano, 0 di spalle, poco più di 1,6 in faccia."""
    return np.clip((LUCE[2] - gx * LUCE[0] - gy * LUCE[1]) / np.sqrt(1 + gx * gx + gy * gy) / LUCE[2], 0, None)


def lucido(gx, gy, stretto):
    """Il riflesso su una superficie liscia guardata dall'alto (0..1)."""
    m = LUCE + np.array([0, 0, 1.0]); m = m / np.linalg.norm(m)
    return np.clip((m[2] - gx * m[0] - gy * m[1]) / np.sqrt(1 + gx * gx + gy * gy), 0, 1) ** stretto


def ombra(z, lunga, morbida=3.0):
    """Ombra portata, 0..1: da ogni punto si risale verso la luce per `lunga` punti e si guarda se qualcosa la copre."""
    piano = math.hypot(LUCE[0], LUCE[1]); ux, uy, sale = LUCE[0] / piano, LUCE[1] / piano, LUCE[2] / piano
    out = np.zeros_like(z); s = 1.5
    while s <= lunga:
        q = np.roll(z, (-int(round(uy * s)), -int(round(ux * s))), axis=(0, 1))
        out = np.maximum(out, np.clip((q - z - s * sale) / (morbida + 0.10 * s), 0, 1))
        s = max(s + 1.5, s * 1.10)
    return out


def incavo(z, misure=(4, 12, 34)):
    """Quanto un punto sta in fondo a qualcosa, 0..1: più basso di quello che ha attorno, a più distanze."""
    return sum(np.clip((sfoca(z, s) - z) / (s * 0.55), 0, 1) for s in misure) / len(misure)


class Rilievo:
    """La tela: la quota `z` e, punto per punto, che cosa si vede (`n`, 0 = il fondo), dove siamo su quella cosa (`u`, `v`) e come pende
    (`gx`, `gy`)."""
    G = 480                                                               # margine: chi esce da un lato rientra dall'altro

    def __init__(self, fondo):
        self.z = np.pad(fondo.astype(np.float32), self.G, mode='wrap')
        self.n = np.zeros(self.z.shape, np.int32)
        self.u, self.v, self.gx, self.gy = [np.zeros(self.z.shape, np.float32) for _ in range(4)]
        self.cose = [{}]

    def posa(self, x, y, r, forma, **note):
        """Posa una cosa centrata in (x, y), che sta entro `r` punti (al più 235). `forma(dx, dy)` → quota, dove c'è, u, v, gx, gy. In `note`
        quello che serve per colorarla (`di`)."""
        x, y = x % TELA, y % TELA
        i0, j0, l = math.floor(x - r), math.floor(y - r), int(2 * r) + 3
        q, c, *canali = forma(np.arange(i0, i0 + l, dtype=np.float32)[None, :] - x, np.arange(j0, j0 + l, dtype=np.float32)[:, None] - y)
        self.cose.append(note)
        for ox in (0,) + ((TELA,) if i0 < 0 else ()) + ((-TELA,) if i0 + l > TELA else ()):
            for oy in (0,) + ((TELA,) if j0 < 0 else ()) + ((-TELA,) if j0 + l > TELA else ()):
                s = (slice(j0 + oy + self.G, j0 + oy + self.G + l), slice(i0 + ox + self.G, i0 + ox + self.G + l))
                su = c & (q > self.z[s])
                np.copyto(self.z[s], q, where=su); self.n[s][su] = len(self.cose) - 1
                for tela, val in zip((self.u, self.v, self.gx, self.gy), canali):
                    np.copyto(tela[s], np.asarray(val, np.float32), where=su)

    def quota(self, x, y):
        return self.z[int(y) % TELA + self.G, int(x) % TELA + self.G]

    def chiudi(self):
        """Toglie il margine; sul fondo la pendenza è quella della quota."""
        s = slice(self.G, -self.G)
        self.z, self.n, self.u, self.v, self.gx, self.gy = [q[s, s].copy() for q in (self.z, self.n, self.u, self.v, self.gx, self.gy)]
        px, py = pendii(self.z); f = self.n == 0
        self.gx[f], self.gy[f] = px[f], py[f]
        return self

    def di(self, nota, altrimenti=0.0):
        """La nota `nota` della cosa che si vede in ogni punto."""
        return np.array([c.get(nota, altrimenti) for c in self.cose])[self.n]


def riduci(v):
    """Dalla tela al riquadro: media di due per due e un filo appena di nitidezza (di più farebbe solo pesare il PNG)."""
    v = (v[0::2, 0::2] + v[1::2, 0::2] + v[0::2, 1::2] + v[1::2, 1::2]) * 0.25
    vicini = sum(np.roll(v, d, axis=a) for d in (1, -1) for a in (0, 1)) * 0.25
    return v + 0.10 * (v - vicini)


def scalini(v):
    """Colori e altezze a passi di due su 255: a occhio è lo stesso, e l'atlante pesa un quinto in meno (il limite è 16 MB)."""
    return np.clip(np.round(v * 127.5) / 127.5, 0, 1)


def livella(c, quanto=0.75, fino=3.0, tinte=0.25):
    """Attenua i chiari e gli scuri larghi quanto il riquadro: sono quelli che da lontano si riconoscono quando si ripete. Le tinte
    larghe si toccano poco (`tinte`): portate tutte al colore medio, le pietre fra il muschio diventavano rosa."""
    fy, fx = np.fft.fftfreq(N, 1 / N)[:, None], np.fft.rfftfreq(N, 1 / N)[None, :]
    f = np.hypot(fy, fx); passa = np.exp(-(f / fino) ** 4) * quanto; passa[0, 0] = 0

    def guadagno(v):
        m = v.mean()
        return np.clip(m / np.maximum(m + np.fft.irfft2(np.fft.rfft2(v) * passa, s=(N, N)), m * 0.3), 0.55, 1.8)
    luce = guadagno(c @ np.array([0.3, 0.59, 0.11], np.float32)) ** (1 - tinte)
    return np.stack([c[..., k] * luce * guadagno(c[..., k]) ** tinte for k in range(3)], axis=2)


def finisci(c, z, media, alt, accesi=(), livello=0.75, fino=3.0, tinte=0.25):
    """Dalla tela colorata al riquadro dell'atlante: colore medio `media`; altezza con media e scarto `alt`, senza la grana più fine (il
    rilievo dello shader la farebbe friggere). `accesi`: le luci della notte (dove, colore), messe per ultime: il loro colore non cambia."""
    c = livella(np.clip(riduci(c), 0, 1), livello, fino, tinte)
    if '--conti' in sys.argv:
        print('   colore medio dipinto', np.round(c.mean(axis=(0, 1)), 3), '→ voluto', media)
    c = pari(c, media)
    if accesi:                                                            # di notte si accende solo quello che si vuole: le punte del muschio, no
        alto, basso = c.max(axis=2), c.min(axis=2)
        troppo = scala(alto, 0.66, 0.84) * scala((alto - basso) / np.maximum(alto, 1e-3), 0.36, 0.54)
        c = c * (1 - troppo * (1 - 0.70 / np.maximum(alto, 0.70)))[..., None]
    for dove, colore in accesi:
        c = vela(c, colore, np.clip(riduci(np.asarray(dove, np.float32)), 0, 1))
    a = sfoca(riduci(z), 1.3)
    a = np.clip((a - a.mean()) / a.std(), -2.6, 2.6)
    return scalini(c), scalini(np.maximum(alt[0] + a * alt[1], 0.02))


# ----------------------------------------------------------------------------------------------------- le cose che si posano, e altri aiuti
def ciottolo(r, a, su, sfaccia=0.6, tondo=(0.62, 0.95)):
    """La forma di un sasso tondeggiante lungo 2 a (punti): contorno appena irregolare, dorso bombato, qualche faccia spianata dal vento.
    `su` = quota del centro. Ritorna la funzione per `Rilievo.posa` e quanto è larga."""
    b, c = a * r.uniform(*tondo), a * r.uniform(0.42, 0.66)
    g = r.random() * 6.283; cg, sg = math.cos(g), math.sin(g); p = r.uniform(2.0, 2.8)
    arm = [(k, r.normal(0, s), r.random() * 6.283) for k, s in ((2, 0.05), (3, 0.045), (4, 0.03), (6, 0.015))]
    facce = [(r.normal(0, 0.36), r.normal(0, 0.36), r.uniform(0.62, 0.92)) for _ in range(int(r.integers(1, 4)))] if r.random() < sfaccia else []

    def forma(dx, dy):
        u, v = (dx * cg + dy * sg) / a, (dy * cg - dx * sg) / b
        t = np.arctan2(v, u)
        ro = (np.abs(u) ** p + np.abs(v) ** p) ** (1 / p) * (1 + sum(q * np.cos(k * t + f) for k, q, f in arm))
        h = np.sqrt(np.clip(1 - ro * ro, 0, 1)) ** 0.8
        for fu, fv, fh in facce:
            h = np.minimum(h, np.maximum(fh - fu * u - fv * v, 0.68 * h))
        h = np.where(ro < 1, h, 0)
        q = (su + h * c).astype(np.float32)
        gy, gx = np.gradient(q)
        return q, ro < 1, u, v, np.clip(gx, -2.5, 2.5), np.clip(gy, -2.5, 2.5)
    return forma, max(a, b) * 1.16 + 2


def lastra(r, a, su, alta):
    """Una lastrina rotta larga circa 2 a (punti) e spessa `alta`: contorno a spigoli, faccia piana un poco inclinata, spesso una crepa che la
    spezza in due pezzi. `su` = quota del suolo. Ritorna la funzione per `Rilievo.posa` e quanto è larga."""
    k = int(r.integers(5, 8)); ang = np.sort((np.arange(k) + r.uniform(-0.32, 0.32, k)) * 6.283 / k + r.random() * 6.283); lato = a * r.uniform(0.55, 0.98, k)
    px, py = r.normal(0, 0.10, 2); c, s = math.cos(ang[0] + 0.7), math.sin(ang[0] + 0.7); o = r.uniform(-0.25, 0.25) * a; rotta = r.random() < 0.6
    qx, qy = r.normal(0, 0.10, 2); fase, passo = r.random() * 6.283, a * r.uniform(0.25, 0.5)

    def forma(dx, dy):
        mosso = 0.045 * a * np.sin((dx * 1.3 + dy * 0.7) / passo * 1.5 + fase) + 0.02 * a * np.sin((dy * 1.7 - dx) / passo * 2 + fase * 2)
        bordo = np.min([l - (dx * math.cos(g) + dy * math.sin(g)) for g, l in zip(ang, lato)], axis=0) + mosso
        q = su + px * dx + py * dy + np.minimum(alta, bordo * 1.9)
        if rotta:                                                        # i due pezzi si sono mossi: uno pende di suo, in mezzo la crepa
            t = dx * c + dy * s - o + 1.5 * mosso
            q = np.where(t > 0, q + qx * t + qy * (dy * c - dx * s) * 0.5, q) - np.maximum(alta + 2, 5) * np.exp(-(t / 1.7) ** 2)
        q = q.astype(np.float32); gy, gx = np.gradient(q)
        return q, bordo > 0, dx / a, dy / a, gx, gy
    return forma, a * 1.12 + 2


def libero(T, r, m, prove=14, sopra=0.0):
    """Un punto dove una cosa di raggio `m` non finisce addosso a quelle già posate (o, con probabilità `sopra`, dove capita)."""
    for _ in range(prove):
        x, y = r.random() * TELA, r.random() * TELA
        if r.random() < sopra or all(T.n[int(y + s * m * 0.8) % TELA + T.G, int(x + c * m * 0.8) % TELA + T.G] == 0
                                     for c, s in ((0, 0), (1, 0), (0.5, 0.87), (-0.5, 0.87), (-1, 0), (-0.5, -0.87), (0.5, -0.87))):
            return x, y
    return None


def foglia(r, a, lu, la, su, curva=0.045, piega=0.45, alza=0.10):
    """Una foglia stretta (bambù) lunga `lu` e larga `la`, girata di `a`, col picciolo in alto o in basso di quanto capita: le due metà
    si piegano lungo la nervatura, sicché una prende luce e l'altra no. Centro in (0, 0), `su` = quota del centro."""
    ca, sa = math.cos(a), math.sin(a)
    cu, pi0, pi1 = r.normal(0, curva), r.normal(0, piega), r.normal(0, piega * 0.6)
    pende, arco = r.normal(0, alza), r.normal(0.03, alza * 0.8)
    onda, fase = r.uniform(0, 0.10), r.random() * 6.283

    def forma(dx, dy):
        u = (dx * ca + dy * sa) / lu + 0.5
        w = np.clip(u, 0, 1)
        v = dy * ca - dx * sa - cu * lu * ((w - 0.5) ** 2 * 4 - 0.33)
        mezza = la * 0.63 * (1 - w) ** 0.8 * (1 - np.exp(-13 * w)) + 0.35
        s = v / mezza
        pi = pi0 + pi1 * (w - 0.5) * 2
        q = su + pende * lu * (w - 0.5) + arco * lu * (1 - (2 * w - 1) ** 2) + pi * np.abs(v)
        gu = pende + arco * -4 * (2 * w - 1) + onda * np.cos(w * 14 + fase); gv = pi * np.sign(v) * np.minimum(np.abs(v), 1.0)
        return q.astype(np.float32), (u > 0) & (u < 1) & (np.abs(s) < 1), w, s, gu * ca - gv * sa, gu * sa + gv * ca
    return forma, lu * 0.5 + la + 2


def bastoncino(r, T, x, y, a, lungo, grosso, piega=0.5, **note):
    """Un rametto posato per terra: tratti dritti che si assottigliano, coi nodi."""
    passo = max(1.5, grosso * 0.35); k = int(lungo / passo); a0 = a
    nodi = sorted(r.random(int(r.integers(1, 4))))
    for i in range(k):
        t = i / k
        if any(abs(t - n) < 0.5 / k for n in nodi):
            a = a0 + r.normal(0, piega * 0.5)
        g = grosso * (1 - 0.55 * t); na, nb = -math.sin(a), math.cos(a)
        base = T.quota(x, y) if i == 0 else base + (T.quota(x, y) + g * 0.3 - base) * 0.12

        def forma(dx, dy, g=g, base=base, na=na, nb=nb, t=t):
            d = np.sqrt(dx * dx + dy * dy) / g; v = (dx * na + dy * nb) / g
            h = np.sqrt(np.clip(1 - v * v, 0, 1)); pend = np.clip(-v / np.maximum(h, 0.25), -2, 2)
            return (base + g * (h - 0.02 * d)).astype(np.float32), d < 1, np.full_like(d, t * lungo / PT), v, pend * na, pend * nb
        T.posa(x, y, g + 1, forma, **note)
        x += math.cos(a) * passo; y += math.sin(a) * passo


def tubo(r, T, x, y, a, lungo, grosso, livello, giri=0.02, punta=0.45, **note):
    """Una radice (o un ramo) che serpeggia mezza sepolta: tondi uno in fila all'altro che si assottigliano. `livello(x, y)` = quota del suo asse."""
    passo = max(1.2, grosso * 0.28); k = int(lungo / passo); curva = r.normal(0, giri)
    for i in range(k):
        t = i / k; g = grosso * (1 - (1 - punta) * t) * (1 + 0.10 * math.sin(i * passo / grosso * 0.9 + 3 * t))
        if t > 0.86:
            g *= 1 - ((t - 0.86) / 0.14) ** 2 * 0.8
        na, nb = -math.sin(a), math.cos(a); base = livello(x, y)

        def forma(dx, dy, g=g, base=base, na=na, nb=nb, u=i * passo):
            d = np.sqrt(dx * dx + dy * dy) / g; v = (dx * na + dy * nb) / g
            h = np.sqrt(np.clip(1 - v * v, 0, 1)); pend = np.clip(-v / np.maximum(h, 0.3), -2, 2)
            return (base + g * h - 0.4 * d * d).astype(np.float32), d < 1, u + dx * nb - dy * na, v, pend * na, pend * nb
        T.posa(x, y, g + 1, forma, **note)
        curva = curva * 0.97 + r.normal(0, giri * 0.35); a += curva * passo / 3
        x += math.cos(a) * passo; y += math.sin(a) * passo
    return x, y, a


def fogliolina(a, lu, la, su, sale=0.0, conca=0.35):
    """Una fogliolina a mandorla che parte dal centro e va verso `a` (pinne di felce, trifogli, germogli)."""
    ca, sa = math.cos(a), math.sin(a)

    def forma(dx, dy):
        u, v = (dx * ca + dy * sa) / lu, dy * ca - dx * sa
        w = np.clip(u, 0, 1); mezza = la * 0.5 * np.sqrt(np.sin(np.pi * w ** 0.75).clip(0)) + 0.4; s = v / mezza
        pi = -conca * np.sign(v) * np.minimum(np.abs(v), 1)
        return (su + sale * lu * w - conca * np.abs(v)).astype(np.float32), (u > 0) & (u < 1) & (np.abs(s) < 1), w, s, sale * ca - pi * sa, sale * sa + pi * ca
    return forma, lu + 2


def cuscino(r, a, su, alto, lobi=0.07):
    """Un cuscino di muschio (o una zolla): cupola larga `a` e alta `alto`, dal contorno a lobi."""
    b = a * r.uniform(0.72, 1.0); g = r.random() * 6.283; cg, sg = math.cos(g), math.sin(g)
    arm = [(k, r.normal(0, lobi * s), r.random() * 6.283) for k, s in ((2, 0.8), (3, 1.0), (4, 0.8), (5, 0.7), (7, 0.5), (9, 0.35))]

    def forma(dx, dy):
        u, v = (dx * cg + dy * sg) / a, (dy * cg - dx * sg) / b
        t = np.arctan2(v, u)
        ro = np.sqrt(u * u + v * v) * (1 + sum(q * np.cos(k * t + f) for k, q, f in arm))
        q = (su + alto * np.clip(1 - ro * ro, 0, 1) ** 0.6).astype(np.float32)
        gy, gx = np.gradient(q)
        return q, ro < 1, ro, t, np.clip(gx, -1.6, 1.6), np.clip(gy, -1.6, 1.6)
    return forma, a * 1.28 + 2


def lucine(punti):
    """Le piccole luci della notte: dischetti chiari, `punti` = [(x, y, raggio, forza), …]. Sotto i due pixel di raggio dal vero non se ne
    vede più nessuna: a due metri di distanza un pixel dello schermo ne copre già due o tre di questi."""
    v = np.zeros((TELA, TELA), np.float32)
    for x, y, m, forza in punti:
        k = int(m) + 2; i, j = np.arange(int(y) - k, int(y) + k + 1), np.arange(int(x) - k, int(x) + k + 1)
        d = np.hypot(i[:, None] - y, j[None, :] - x) / m
        qui = np.ix_(i % TELA, j % TELA); v[qui] = np.maximum(v[qui], forza * np.clip(1.5 * (1 - d * d), 0, 1))
    return v


def velluto(T, molle, tipo, largo, seme):
    """Fonde i cuscini di muschio posati (dove `molle`) in un tappeto: quota e tinta sfumano dall'uno all'altro, e sopra cresce il pelo.
    Ritorna quanto pesa ognuna delle cinque tinte, la pendenza del pelo e il pelo stesso."""
    basso = np.where(molle, sfoca(np.where(molle, T.z, 0), largo) / np.maximum(sfoca(molle.astype(np.float32), largo), 0.05), T.z)
    pelo = (0.62 * nube(110, 340, seme, -0.6) + 0.8 * nube(34, 110, seme + 1, 0.0)) * molle
    T.z = basso + pelo; gx, gy = pendii(basso); T.gx, T.gy = np.where(molle, gx, T.gx), np.where(molle, gy, T.gy)
    mx, my = pendii(sfoca(pelo, 0.8))
    pesi = np.stack([sfoca(((tipo == k) & molle).astype(np.float32), largo + 1) for k in range(5)], axis=2) + 1e-4
    return pesi / pesi.sum(axis=2, keepdims=True), mx, my, pelo


def schegge(nx, ny, seme, px, py, salto, pende):
    """Una faccia di roccia rotta: piani di misure diverse, ognuno un poco più in fuori o più in dentro (`salto`) e girato per conto suo."""
    _, bordo, num, ax, ay = reticolo(nx, ny, seme, px, py, 1.0)
    v = np.random.default_rng(seme + 1).normal(0, 1, (3, nx * ny)).astype(np.float32)[:, num]
    return v[0] * salto + (v[1] * ax * TELA / nx + v[2] * ay * TELA / ny) * pende, bordo, num


def fili(quanti, da, a, seme, pendenza=1.0):
    """`quanti` profili a una dimensione che si richiudono su se stessi, media 0 e scarto 1: l'ondeggiare di un confine lungo la parete."""
    f = np.fft.rfftfreq(TELA, 1 / TELA); f[0] = 1.0
    amp = f ** -(pendenza + 0.5) * (1 - np.exp(-(f / da) ** 6)) * np.exp(-(f / a) ** 4); amp[0] = 0
    v = np.fft.irfft(np.fft.rfft(np.random.default_rng(seme).normal(size=(quanti, TELA)), axis=1) * amp, n=TELA, axis=1)
    return (v / v.std(axis=1, keepdims=True)).astype(np.float32)


def cola(v, lunga):
    """Trascina `v` verso il basso, sempre più debole: polvere e acqua che scendono da un gradino (`lunga` = quanto, in punti)."""
    f = np.fft.rfftfreq(TELA, 1 / TELA)[:, None]
    return np.fft.irfft(np.fft.rfft(v, axis=0) / (1 + 2j * np.pi * f * lunga / TELA), n=TELA, axis=0).astype(np.float32)


# ------------------------------------------------------------------------------------- tavolozze: cinque colori l'una, dall'ombra alla luce
# La notte. Il blu e il viola li mettono già la luna e la passata finale, che satura: un grigio neutro nella Distesa esce malva, un viola
# dipinto esce neon, e sotto 0,2 è tutto nero (misurato con una carta di tinte). Perciò pietre, sabbia e argilla sono quasi grigie, un filo
# fredde nell'ombra e un filo calde in luce, e più chiare di come le si vorrebbe vedere; di colore pieno restano muschio, spore e braci.
TERRA_F_GIORNO = ((0.045, 0.030, 0.018), (0.095, 0.066, 0.040), (0.14, 0.10, 0.06), (0.22, 0.17, 0.10), (0.32, 0.26, 0.16))
TERRA_F_NOTTE = ((0.07, 0.075, 0.12), (0.115, 0.125, 0.175), (0.175, 0.19, 0.25), (0.26, 0.28, 0.345), (0.37, 0.395, 0.455))
FOGLIE_GIORNO = (                                                         # paglia, ruggine, bruna, grigia, oliva, verde
    ((0.13, 0.085, 0.035), (0.36, 0.265, 0.11), (0.62, 0.50, 0.23), (0.81, 0.70, 0.39), (0.95, 0.88, 0.62)),
    ((0.10, 0.05, 0.02), (0.29, 0.155, 0.055), (0.51, 0.30, 0.115), (0.70, 0.47, 0.21), (0.87, 0.68, 0.38)),
    ((0.065, 0.04, 0.022), (0.17, 0.108, 0.06), (0.32, 0.21, 0.12), (0.47, 0.34, 0.205), (0.64, 0.50, 0.34)),
    ((0.08, 0.07, 0.05), (0.21, 0.18, 0.135), (0.38, 0.335, 0.255), (0.55, 0.50, 0.395), (0.73, 0.69, 0.57)),
    ((0.06, 0.07, 0.02), (0.20, 0.215, 0.065), (0.39, 0.405, 0.135), (0.58, 0.60, 0.245), (0.78, 0.79, 0.43)),
    ((0.035, 0.08, 0.02), (0.11, 0.225, 0.06), (0.245, 0.41, 0.125), (0.42, 0.59, 0.235), (0.65, 0.78, 0.43)))
FOGLIE_NOTTE = (                                                          # argento, malva, ardesia fonda, ardesia, acqua, turchese
    ((0.13, 0.145, 0.19), (0.28, 0.32, 0.375), (0.48, 0.54, 0.585), (0.68, 0.755, 0.785), (0.88, 0.94, 0.95)),
    ((0.12, 0.09, 0.155), (0.26, 0.205, 0.31), (0.42, 0.345, 0.47), (0.59, 0.505, 0.635), (0.79, 0.715, 0.82)),
    ((0.08, 0.085, 0.14), (0.17, 0.185, 0.255), (0.28, 0.305, 0.385), (0.41, 0.445, 0.525), (0.59, 0.63, 0.70)),
    ((0.10, 0.11, 0.155), (0.21, 0.24, 0.295), (0.345, 0.395, 0.45), (0.51, 0.57, 0.62), (0.72, 0.785, 0.815)),
    ((0.07, 0.125, 0.16), (0.15, 0.275, 0.32), (0.27, 0.47, 0.50), (0.44, 0.66, 0.67), (0.68, 0.87, 0.85)),
    ((0.045, 0.135, 0.145), (0.09, 0.30, 0.27), (0.175, 0.49, 0.41), (0.345, 0.70, 0.57), (0.61, 0.90, 0.76)))
MUSCHIO_GIORNO = {
    'pelo': (((0.03, 0.055, 0.012), (0.085, 0.15, 0.035), (0.19, 0.31, 0.075), (0.36, 0.50, 0.14), (0.60, 0.71, 0.27)),          # giallo verde
             ((0.02, 0.05, 0.018), (0.055, 0.135, 0.04), (0.125, 0.27, 0.08), (0.25, 0.44, 0.14), (0.46, 0.64, 0.26)),            # verde pieno
             ((0.015, 0.045, 0.025), (0.04, 0.11, 0.055), (0.09, 0.22, 0.10), (0.18, 0.36, 0.17), (0.36, 0.55, 0.30)),            # verde fondo
             ((0.04, 0.05, 0.015), (0.11, 0.13, 0.04), (0.23, 0.26, 0.08), (0.39, 0.42, 0.15), (0.60, 0.61, 0.28)),               # oliva
             ((0.025, 0.06, 0.012), (0.09, 0.19, 0.035), (0.22, 0.39, 0.075), (0.41, 0.59, 0.15), (0.67, 0.79, 0.31))),           # tenero
    'humus': ((0.015, 0.018, 0.008), (0.045, 0.045, 0.02), (0.10, 0.085, 0.04), (0.18, 0.14, 0.07), (0.30, 0.24, 0.13)),
    'radice': ((0.04, 0.028, 0.018), (0.13, 0.09, 0.055), (0.27, 0.195, 0.125), (0.43, 0.33, 0.22), (0.63, 0.52, 0.38)),
    'felce': ((0.02, 0.055, 0.01), (0.06, 0.16, 0.03), (0.135, 0.31, 0.06), (0.26, 0.48, 0.11), (0.47, 0.68, 0.23)),
    'trifoglio': ((0.02, 0.06, 0.02), (0.06, 0.18, 0.05), (0.14, 0.36, 0.10), (0.29, 0.55, 0.18), (0.55, 0.77, 0.36)),
    'fungo': ((0.16, 0.07, 0.03), (0.42, 0.21, 0.09), (0.69, 0.43, 0.20), (0.87, 0.67, 0.40), (0.99, 0.91, 0.72)),
    'foglia': FOGLIE_GIORNO[0], 'capsula': ((0.14, 0.05, 0.015), (0.36, 0.15, 0.045), (0.60, 0.30, 0.09), (0.80, 0.50, 0.18), (0.95, 0.75, 0.40))}
MUSCHIO_NOTTE = {
    'pelo': (((0.05, 0.12, 0.13), (0.085, 0.225, 0.20), (0.145, 0.375, 0.30), (0.27, 0.575, 0.43), (0.52, 0.80, 0.62)),
             ((0.045, 0.10, 0.13), (0.07, 0.19, 0.20), (0.115, 0.32, 0.285), (0.215, 0.50, 0.415), (0.44, 0.73, 0.60)),
             ((0.045, 0.09, 0.14), (0.07, 0.165, 0.215), (0.11, 0.275, 0.305), (0.20, 0.43, 0.425), (0.40, 0.64, 0.60)),
             ((0.07, 0.105, 0.13), (0.12, 0.20, 0.20), (0.20, 0.335, 0.28), (0.34, 0.51, 0.40), (0.57, 0.73, 0.59)),
             ((0.045, 0.13, 0.12), (0.08, 0.25, 0.19), (0.14, 0.43, 0.29), (0.29, 0.65, 0.42), (0.56, 0.87, 0.62))),
    'humus': ((0.055, 0.065, 0.11), (0.09, 0.11, 0.16), (0.15, 0.175, 0.235), (0.23, 0.265, 0.32), (0.35, 0.39, 0.44)),
    'radice': ((0.08, 0.08, 0.13), (0.165, 0.16, 0.22), (0.285, 0.275, 0.345), (0.43, 0.42, 0.49), (0.64, 0.63, 0.69)),
    'felce': ((0.045, 0.11, 0.13), (0.07, 0.21, 0.195), (0.115, 0.35, 0.28), (0.21, 0.53, 0.40), (0.42, 0.74, 0.57)),
    'trifoglio': ((0.04, 0.12, 0.14), (0.07, 0.24, 0.23), (0.12, 0.41, 0.34), (0.26, 0.61, 0.49), (0.53, 0.83, 0.69)),
    'fungo': ((0.08, 0.12, 0.24), (0.18, 0.28, 0.42), (0.33, 0.50, 0.62), (0.55, 0.75, 0.81), (0.82, 0.96, 0.96)),
    'foglia': FOGLIE_NOTTE[0], 'capsula': ((0.04, 0.14, 0.16), (0.08, 0.28, 0.29), (0.16, 0.47, 0.45), (0.32, 0.68, 0.61), (0.60, 0.90, 0.80))}
FANGO_GIORNO = {'fango': ((0.055, 0.036, 0.022), (0.135, 0.092, 0.055), (0.245, 0.175, 0.102), (0.375, 0.28, 0.17), (0.55, 0.44, 0.29)),
                'lustro': (0.74, 0.70, 0.60),
                'cielo': ((0.045, 0.036, 0.026), (0.080, 0.074, 0.058), (0.150, 0.157, 0.133), (0.29, 0.315, 0.285), (0.66, 0.72, 0.67))}
FANGO_NOTTE = {'fango': ((0.085, 0.08, 0.13), (0.15, 0.145, 0.205), (0.245, 0.235, 0.30), (0.365, 0.355, 0.42), (0.54, 0.53, 0.59)),
               'lustro': (0.66, 0.74, 0.86),
               'cielo': ((0.055, 0.065, 0.125), (0.09, 0.115, 0.205), (0.15, 0.205, 0.325), (0.27, 0.38, 0.52), (0.60, 0.77, 0.89))}
ROCCIA_M_GIORNO = (                                                       # grigio verde, grigio caldo, grigio azzurro
    ((0.07, 0.08, 0.065), (0.19, 0.21, 0.17), (0.36, 0.385, 0.32), (0.55, 0.58, 0.49), (0.80, 0.82, 0.71)),
    ((0.075, 0.075, 0.06), (0.20, 0.20, 0.162), (0.375, 0.37, 0.308), (0.565, 0.56, 0.475), (0.81, 0.80, 0.70)),
    ((0.065, 0.078, 0.07), (0.18, 0.205, 0.185), (0.345, 0.378, 0.34), (0.53, 0.57, 0.515), (0.77, 0.81, 0.74)))
ROCCIA_M_NOTTE = (
    ((0.09, 0.10, 0.13), (0.19, 0.21, 0.25), (0.345, 0.375, 0.415), (0.53, 0.565, 0.605), (0.79, 0.82, 0.85)),
    ((0.095, 0.10, 0.125), (0.205, 0.21, 0.24), (0.37, 0.375, 0.405), (0.56, 0.565, 0.59), (0.81, 0.815, 0.835)),
    ((0.085, 0.105, 0.125), (0.18, 0.215, 0.24), (0.325, 0.38, 0.40), (0.505, 0.57, 0.59), (0.765, 0.825, 0.84)))
SABBIA_GIORNO = ((0.33, 0.115, 0.055), (0.52, 0.225, 0.105), (0.68, 0.355, 0.175), (0.84, 0.53, 0.285), (0.98, 0.765, 0.485))
SABBIA_NOTTE = ((0.13, 0.15, 0.255), (0.215, 0.228, 0.335), (0.342, 0.33, 0.408), (0.53, 0.487, 0.52), (0.81, 0.75, 0.73))
ARENARIA_GIORNO = (                                                       # crema, arancio, mattone, vino, miele, rosa
    ((0.27, 0.13, 0.07), (0.50, 0.285, 0.16), (0.73, 0.475, 0.29), (0.88, 0.67, 0.455), (0.98, 0.86, 0.67)),
    ((0.24, 0.095, 0.045), (0.46, 0.22, 0.105), (0.68, 0.38, 0.195), (0.84, 0.56, 0.32), (0.96, 0.77, 0.53)),
    ((0.19, 0.07, 0.04), (0.39, 0.165, 0.09), (0.59, 0.29, 0.16), (0.75, 0.44, 0.265), (0.90, 0.65, 0.45)),
    ((0.14, 0.05, 0.035), (0.29, 0.115, 0.075), (0.46, 0.215, 0.14), (0.62, 0.345, 0.235), (0.79, 0.54, 0.40)),
    ((0.24, 0.105, 0.045), (0.47, 0.245, 0.11), (0.70, 0.42, 0.21), (0.86, 0.60, 0.34), (0.97, 0.81, 0.56)),
    ((0.23, 0.09, 0.055), (0.46, 0.215, 0.13), (0.68, 0.375, 0.24), (0.83, 0.55, 0.385), (0.95, 0.76, 0.60)))
ARENARIA_NOTTE = (                                                        # perla, malva, prugna, indaco, ardesia, rosa spenta
    ((0.15, 0.14, 0.185), (0.285, 0.27, 0.32), (0.455, 0.435, 0.48), (0.635, 0.615, 0.645), (0.85, 0.835, 0.84)),
    ((0.125, 0.105, 0.165), (0.24, 0.20, 0.275), (0.385, 0.32, 0.40), (0.545, 0.465, 0.535), (0.76, 0.68, 0.73)),
    ((0.11, 0.085, 0.145), (0.215, 0.165, 0.235), (0.345, 0.27, 0.345), (0.50, 0.40, 0.47), (0.71, 0.61, 0.665)),
    ((0.09, 0.085, 0.13), (0.175, 0.168, 0.225), (0.285, 0.272, 0.335), (0.42, 0.405, 0.465), (0.62, 0.605, 0.66)),
    ((0.125, 0.122, 0.16), (0.24, 0.236, 0.28), (0.385, 0.38, 0.42), (0.55, 0.545, 0.58), (0.76, 0.76, 0.78)),
    ((0.13, 0.10, 0.15), (0.26, 0.205, 0.265), (0.41, 0.33, 0.39), (0.57, 0.475, 0.525), (0.78, 0.69, 0.715)))
ARGILLA_GIORNO = (                                                        # rosata, ocra, chiara
    ((0.17, 0.07, 0.045), (0.40, 0.21, 0.135), (0.63, 0.385, 0.255), (0.80, 0.555, 0.39), (0.95, 0.78, 0.60)),
    ((0.18, 0.075, 0.035), (0.42, 0.225, 0.115), (0.65, 0.41, 0.225), (0.82, 0.59, 0.35), (0.95, 0.80, 0.55)),
    ((0.18, 0.09, 0.055), (0.43, 0.27, 0.175), (0.67, 0.47, 0.325), (0.83, 0.64, 0.47), (0.96, 0.84, 0.68)))
ARGILLA_NOTTE = (                                                         # malva, ardesia, cenere
    ((0.115, 0.085, 0.15), (0.24, 0.185, 0.265), (0.385, 0.31, 0.39), (0.555, 0.465, 0.53), (0.79, 0.71, 0.75)),
    ((0.105, 0.10, 0.165), (0.215, 0.205, 0.29), (0.345, 0.335, 0.425), (0.505, 0.49, 0.575), (0.745, 0.735, 0.795)),
    ((0.125, 0.11, 0.165), (0.265, 0.24, 0.31), (0.43, 0.40, 0.465), (0.605, 0.57, 0.615), (0.83, 0.80, 0.82)))
PIETRE_GIORNO = (                                                          # sette pietre: vernice scura, bruna, mattone, ocra, crema, grigio viola, rosa
    ((0.06, 0.035, 0.035), (0.14, 0.085, 0.075), (0.25, 0.16, 0.13), (0.40, 0.28, 0.23), (0.68, 0.56, 0.50)),
    ((0.09, 0.045, 0.03), (0.21, 0.115, 0.075), (0.37, 0.22, 0.145), (0.54, 0.35, 0.24), (0.76, 0.58, 0.44)),
    ((0.13, 0.04, 0.025), (0.30, 0.11, 0.065), (0.50, 0.21, 0.12), (0.67, 0.34, 0.21), (0.85, 0.55, 0.39)),
    ((0.16, 0.08, 0.03), (0.36, 0.20, 0.09), (0.58, 0.36, 0.18), (0.75, 0.53, 0.30), (0.91, 0.75, 0.52)),
    ((0.20, 0.12, 0.09), (0.44, 0.30, 0.23), (0.68, 0.51, 0.41), (0.84, 0.70, 0.59), (0.97, 0.89, 0.80)),
    ((0.10, 0.07, 0.09), (0.22, 0.17, 0.20), (0.38, 0.31, 0.34), (0.55, 0.47, 0.49), (0.77, 0.70, 0.70)),
    ((0.18, 0.07, 0.05), (0.40, 0.19, 0.13), (0.61, 0.33, 0.24), (0.78, 0.49, 0.37), (0.93, 0.71, 0.58)))
PIETRE_NOTTE = (
    ((0.07, 0.07, 0.115), (0.135, 0.135, 0.20), (0.225, 0.23, 0.305), (0.36, 0.375, 0.45), (0.68, 0.70, 0.77)),
    ((0.10, 0.08, 0.13), (0.19, 0.155, 0.215), (0.31, 0.26, 0.325), (0.455, 0.395, 0.455), (0.69, 0.63, 0.68)),
    ((0.125, 0.085, 0.125), (0.245, 0.17, 0.225), (0.385, 0.285, 0.335), (0.535, 0.42, 0.46), (0.75, 0.64, 0.665)),
    ((0.11, 0.125, 0.165), (0.21, 0.24, 0.295), (0.33, 0.375, 0.435), (0.48, 0.535, 0.59), (0.71, 0.765, 0.80)),
    ((0.185, 0.175, 0.23), (0.355, 0.34, 0.405), (0.535, 0.52, 0.58), (0.70, 0.69, 0.73), (0.88, 0.875, 0.89)),
    ((0.10, 0.105, 0.15), (0.20, 0.21, 0.275), (0.32, 0.335, 0.405), (0.465, 0.485, 0.55), (0.69, 0.71, 0.76)),
    ((0.145, 0.105, 0.155), (0.285, 0.22, 0.285), (0.44, 0.36, 0.425), (0.60, 0.51, 0.56), (0.81, 0.73, 0.765)))
SABBIA_G_GIORNO = ((0.26, 0.11, 0.06), (0.46, 0.23, 0.12), (0.64, 0.37, 0.21), (0.78, 0.50, 0.30), (0.90, 0.66, 0.43))
SABBIA_G_NOTTE = ((0.13, 0.115, 0.175), (0.215, 0.19, 0.265), (0.33, 0.295, 0.375), (0.465, 0.425, 0.495), (0.65, 0.61, 0.65))
# ------------------------------------------------------------------------------------------------------------------------------- 0, muschio
def felce(r, T, x, y, lunga, fronde, **note):
    """Una piccola felce che spunta fra due cuscini: poche fronde ad arco aperte da una parte sola (a raggiera erano stelline che da
    lontano si contavano), lunghe diverse, ognuna con le sue pinne a coppie che scemano verso la punta."""
    su0 = T.quota(x, y); a0 = r.random() * 6.283
    for f in range(fronde):
        a = a0 + (f - (fronde - 1) / 2) * r.uniform(0.45, 0.75) + r.normal(0, 0.12); L = lunga * r.uniform(0.45, 1.1)
        curva = r.normal(0, 0.7); px, py = x, y; paia = max(9, int(L / 5.0)); tono = r.normal(-0.02, 0.06)
        for i in range(paia):
            t = (i + 0.6) / paia; aa = a + curva * t
            px += math.cos(aa) * L / paia; py += math.sin(aa) * L / paia
            alta = su0 + 6 + 20 * math.sin(math.pi * min(1, t * 0.72 + 0.10)) * L / 110
            pinna = L * 0.17 * math.sin(math.pi * (0.14 + 0.86 * t) ** 0.8) ** 0.9 + 1.5
            for lato in (-1, 1):
                forma, largo = fogliolina(aa + lato * (1.25 - 0.40 * t), pinna, min(4.8, pinna * 0.22 + 2.0), alta, -0.12)
                T.posa(px, py, largo, forma, cosa=3, tono=tono + 0.05 * lato + 0.16 * t - 0.08, caso=r.random(), **note)
            forma, largo = fogliolina(aa, L / paia * 1.6, 2.4, alta + 1.0, 0, 0.5)
            T.posa(px - math.cos(aa) * L / paia, py - math.sin(aa) * L / paia, largo, forma, cosa=3, tono=tono + 0.10, caso=0.5, **note)


def funghetti(r, T, x, y, quanti, grandi, **note):
    """Un gruppetto di funghi minuscoli: cappelli lisci, con l'umbone più scuro e l'orlo chiaro."""
    for _ in range(quanti):
        px, py = x + r.normal(0, 2.1) * grandi, y + r.normal(0, 2.1) * grandi; a = grandi * r.uniform(0.55, 1.1)
        su = T.quota(px, py) + a * r.uniform(0.8, 1.5)
        forma, largo = cuscino(r, a, su, a * 0.75, 0.02)
        T.posa(px, py, largo, forma, cosa=4, tono=r.normal(0, 0.06), caso=r.random(), **note)


@lru_cache(1)
def _forme_muschio():
    r = np.random.default_rng(1000)
    terreno = 7.0 * nube(3, 10, 1001, 1.0) + 1.5 * nube(20, 120, 1002, 0.6)
    piano = lambda x, y: terreno[int(y) % TELA, int(x) % TELA]
    T = Rilievo(terreno)
    for _ in range(6):                                                    # radici che affiorano, coi rami
        x, y, a, g = r.random() * TELA, r.random() * TELA, r.random() * 6.283, r.uniform(10, 19)
        for ramo in range(int(r.integers(2, 4))):
            tubo(r, T, x, y, a + r.normal(0, 0.45) * (ramo > 0), r.uniform(0.9, 2.2) * PT * (1 if ramo == 0 else 0.5), g * (1 if ramo == 0 else 0.6),
                 lambda px, py: piano(px, py) + 12, 0.007, 0.35, cosa=2, tono=r.normal(0, 0.05), caso=r.random())
    for quanti, da, a, sopra, gobba in ((62, 0.24, 0.42, 0.12, 0.22), (300, 0.10, 0.22, 0.30, 0.26), (1150, 0.035, 0.10, 0.42, 0.34)):
        for _ in range(quanti):
            m = r.uniform(da, a) * PT; dove = libero(T, r, m, 24, sopra)
            if dove is None:
                continue
            x, y = dove; su = piano(x, y) - 2 + r.normal(0, 1.5)
            if T.n[int(y) + T.G, int(x) + T.G]:                           # sopra un altro cuscino: un bernoccolo che ne sporge
                su = T.quota(x, y) - m * gobba * 0.55
            forma, largo = cuscino(r, m, su, m * gobba * r.uniform(0.8, 1.2), 0.05)
            T.posa(x, y, largo, forma, cosa=1, tipo=int(r.choice(5, p=(0.30, 0.27, 0.16, 0.11, 0.16))), tono=r.normal(0, 0.05), caso=r.random())
    for _ in range(11):
        felce(r, T, r.random() * TELA, r.random() * TELA, r.uniform(0.20, 0.36) * PT, int(r.integers(2, 5)))
    for _ in range(34):                                                   # trifogli
        gx, gy = r.random() * TELA, r.random() * TELA
        for _ in range(int(r.integers(2, 7))):
            x, y, a0, m = gx + r.normal(0, 20), gy + r.normal(0, 20), r.random() * 6.283, r.uniform(6.5, 10)
            su = T.quota(x, y) + r.uniform(5, 10); tono = r.normal(0.02, 0.05)
            for i in range(3):
                forma, largo = fogliolina(a0 + i * 2.094 + r.normal(0, 0.1), m, m * 1.05, su, 0.1, 0.25)
                T.posa(x, y, largo, forma, cosa=5, tono=tono, caso=r.random())
    for _ in range(10):
        funghetti(r, T, r.random() * TELA, r.random() * TELA, int(r.integers(3, 8)), r.uniform(7, 11))
    for _ in range(30):                                                   # qualche foglia di bambù portata dal vento
        x, y = r.random() * TELA, r.random() * TELA; lu = r.uniform(0.13, 0.26) * PT
        forma, largo = foglia(r, r.random() * 6.283, lu, lu * r.uniform(0.10, 0.14), T.quota(x, y) + 9, alza=0.05)
        T.posa(x, y, largo, forma, cosa=6, tono=r.normal(0, 0.06), caso=r.random())
    spore = ([], [])                                                      # verdi, azzurre
    for _ in range(46):                                                   # gli steli del muschio con la capsula in cima: di notte qualcuna è una spora accesa
        gx, gy, largo = r.random() * TELA, r.random() * TELA, r.uniform(14, 60); quale = spore[int(r.random() < 0.3)]
        for _ in range(int(r.integers(5, 17))):
            x, y = gx + r.normal(0, largo), gy + r.normal(0, largo); m = r.uniform(1.7, 2.9)
            if T.cose[T.n[int(y) % TELA + T.G, int(x) % TELA + T.G]].get('cosa') != 1:
                continue
            forma, l = cuscino(r, m, T.quota(x, y) + r.uniform(4, 9), m, 0.0)
            T.posa(x, y, l, forma, cosa=7, tono=r.normal(0, 0.08), caso=r.random())
            if r.random() < 0.42:
                quale.append((x, y, 3.2 + 7.5 * r.random() ** 2.4, r.uniform(0.70, 1.0)))
    T.chiudi()
    cosa = T.di('cosa', 0).astype(int); molle = cosa <= 1
    # i cuscini si toccano morbidi: quota, tinta e tono si sfumano gli uni negli altri (non le foglie e le radici che ci stanno sopra)
    basso = np.where(molle, T.z, sfoca(np.where(molle, T.z, 0), 12) / np.maximum(sfoca(molle.astype(np.float32), 12), 0.05))
    liscio = sfoca(basso, 5)
    tipo = T.di('tipo', 0).astype(int)
    pesi = np.stack([sfoca(((tipo == k) & (cosa == 1)).astype(np.float32), 8) for k in range(5)] + [sfoca((cosa == 0).astype(np.float32), 3)], axis=2)
    pesi = np.clip(pesi, 0, 1) ** 1.5; pesi /= pesi.sum(axis=2, keepdims=True) + 1e-4
    tono = np.where(molle, sfoca(np.where(cosa == 1, T.di('tono'), 0), 6), T.di('tono'))
    # il pelo: ciuffetti minuti, più ritti in cima ai cuscini
    pelo = nube(110, 340, 1003, -0.6); radi = nube(34, 110, 1004, 0.0)
    d1, _, num, _, _ = reticolo(230, 230, 1006, None, None, 1.0)
    punte = scala(d1, 0.42, 0.05) * (np.random.default_rng(1007).random(230 * 230) ** 2).astype(np.float32)[num]
    su = (0.62 * pelo + 0.9 * radi + 1.6 * punte) * molle
    T.z = np.where(molle, liscio + su, T.z)
    mx, my = pendii(sfoca(su, 0.8)); gx, gy = pendii(liscio)
    T.gx, T.gy = np.where(molle, gx, T.gx), np.where(molle, gy, T.gy)
    return (T, cosa, pesi, tono, mx, my, pelo, radi, punte, ombra(T.z, 70, 4.0), incavo(T.z, (4, 12, 34)), nube(3, 9, 1009),
            nube(9, 60, 1010, 0.8), [lucine(q) for q in spore])


def muschio(notte):
    """Muschio: cuscini morbidi col loro pelo, radici che affiorano, felci piccole, trifogli, funghi minuscoli."""
    T, cosa, pesi, tono, mx, my, pelo, radi, punte, om, inc, lento, chiazze, spore = _forme_muschio()
    P = MUSCHIO_NOTTE if notte else MUSCHIO_GIORNO
    grande = lume(T.gx * 1.15, T.gy * 1.15); fino = lume(mx * 1.5, my * 1.5)
    t = 0.44 + 0.46 * (grande - 1) + 0.15 * (fino - 1) + 0.035 * pelo + 0.035 * radi + 0.20 * punte - 0.20 * om - 0.31 * inc + tono + 0.02 * lento
    c = sum(rampa(t, P['pelo'][k]) * pesi[..., k:k + 1] for k in range(5)) + rampa(t - 0.06, P['humus']) * pesi[..., 5:6]
    lu = lume(T.gx, T.gy)
    dritto = 0.52 + 0.42 * (lu - 1) - 0.32 * om - 0.26 * inc + tono + 0.02 * pelo
    scorza = 0.08 * np.sin(T.v * 9 + 1.5 * chiazze) + 0.07 * radi
    foglia_ = dritto - 0.10 * scala(np.abs(T.v), 0.6, 1.0) + 0.10 * np.exp(-(T.v / 0.2) ** 2)
    c = np.where((cosa == 2)[..., None], rampa(dritto + scorza - 0.02, P['radice']), c)
    c = vela(c, P['pelo'][1][2], ((cosa == 2) * scala(chiazze - T.v * 0.8, 0.5, 1.2) * 0.8).astype(np.float32))    # la radice è mezza inverdita
    c = np.where((cosa == 3)[..., None], rampa(foglia_ + 0.02, P['felce']), c)
    tf = dritto + 0.12 * scala(T.u, 0.55, 0.95) - 0.10 * scala(T.u, 0.45, 0.05) + 0.25 * lucido(T.gx, T.gy, 30)
    c = np.where((cosa == 4)[..., None], rampa(tf, P['fungo']), c)
    c = np.where((cosa == 5)[..., None], rampa(foglia_ + 0.06 - 0.10 * scala(T.u, 0.35, 0.1), P['trifoglio']), c)
    c = np.where((cosa == 6)[..., None], rampa(foglia_ + 0.05, P['foglia']), c)
    c = np.where((cosa == 7)[..., None], rampa(dritto + 0.15, P['capsula']), c)
    accesi = ()
    if notte:
        orlo = ((cosa == 4) * scala(T.u, 0.35, 1.0) * 0.6).astype(np.float32)
        alone = np.clip(sfoca(spore[0] + spore[1], 9) * 2.6 + sfoca(orlo, 9) * 1.6, 0, 1)
        accesi = [(alone * 0.55 * (0.4 + 0.6 * np.clip(fino * grande, 0, 1.3)), (0.10, 0.66, 0.58)), (orlo, (0.45, 0.95, 0.88)),
                  (spore[0], (0.10, 1.0, 0.60)), (spore[1], (0.14, 0.78, 1.0))]
    return finisci(c, T.z, (0.105, 0.340, 0.285) if notte else (0.132, 0.236, 0.074), (0.57, 0.12), accesi, fino=6)


# ----------------------------------------------------------------------------------------------------------------------- 1, foglie di bambù
@lru_cache(1)
def _forme_foglie():
    r = np.random.default_rng(1100)
    terreno = 3.0 * nube(4, 60, 1101, 0.8)
    T = Rilievo(terreno)
    corr = nube(2, 5, 1102)                                               # le foglie cadono in ogni verso, ma il vento ne raccoglie qualcuna
    rado = scala(nube(5, 12, 1103, 0.8), 0.9, 1.7)                        # dove il letto è sottile e si vede la terra
    for strato, (quante, corta, lunga) in enumerate(((2300, 0.15, 0.34), (1900, 0.17, 0.38), (1250, 0.22, 0.45), (560, 0.27, 0.52))):
        for _ in range(quante):
            x, y = r.random() * TELA, r.random() * TELA
            if r.random() < rado[int(y), int(x)] * (0.55 + 0.15 * strato):
                continue
            lu = r.uniform(corta, lunga) * PT; la = lu * r.uniform(0.115, 0.175)      # a venti centimetri sembravano fieno
            a = r.random() * 6.283 if r.random() < 0.7 else corr[int(y), int(x)] * 1.3 + r.normal(0, 0.5)
            su = 2 + 6.0 * strato + r.uniform(0, 9) + terreno[int(y), int(x)]
            forma, largo = foglia(r, a, lu, la, su, piega=0.40 + 0.05 * strato, alza=0.06 + 0.012 * strato)
            # in basso le foglie vecchie, scure e brune; in alto quelle appena cadute, paglia, oliva e qualcuna ancora verde
            tipo = int(r.choice(6, p=((0.05, 0.20, 0.42, 0.27, 0.05, 0.01), (0.20, 0.27, 0.27, 0.16, 0.08, 0.02), (0.38, 0.24, 0.13, 0.09, 0.12, 0.04),
                                      (0.44, 0.17, 0.06, 0.06, 0.17, 0.10))[strato]))
            T.posa(x, y, largo, forma, tipo=tipo, tono=r.normal(0, 0.06) - 0.10 + 0.05 * strato, strato=strato + 1, caso=r.random(), larga=la)
        if strato == 1:
            for _ in range(26):
                bastoncino(r, T, r.random() * TELA, r.random() * TELA, r.random() * 6.283, r.uniform(0.18, 0.5) * PT, r.uniform(1.6, 3.2),
                           tipo=2 if r.random() < 0.6 else 4, tono=r.normal(-0.02, 0.05), strato=9)
    T.chiudi()
    return T, ombra(T.z, 46, 2.0), incavo(T.z, (3, 8, 20)), nube(80, 500, 1104, 0.1), nube(10, 60, 1105)


def foglie_bambu(notte):
    """Il letto di foglie cadute sotto i bambù: quattro strati, in fondo quelle marce e la terra, in cima la paglia e qualche verde."""
    T, om, inc, grana, medio = _forme_foglie()
    tav, terra_ = (FOGLIE_NOTTE, TERRA_F_NOTTE) if notte else (FOGLIE_GIORNO, TERRA_F_GIORNO)
    lu = lume(T.gx, T.gy); f = T.n == 0
    c = rampa(0.66 + 0.45 * (lu - 1) - 0.28 * om - 0.24 * inc + 0.07 * grana + 0.05 * medio, terra_)
    caso, strato, tipo, larga = T.di('caso'), T.di('strato'), T.di('tipo', 0).astype(int), T.di('larga', 0.0)
    ramo = strato == 9
    t = 0.60 + 0.40 * (lu - 1) - 0.28 * om - 0.30 * inc + T.di('tono') + 0.03 * grana
    t = t - 0.12 * scala(np.abs(T.v), 0.72, 1.0) + 0.05 * np.sin(T.v * 9 + caso * 6)                                    # orlo e fibre
    t = t - 0.16 * scala(T.u, 0.72, 1.0) * (caso > 0.45) - 0.10 * scala(nube(30, 90, 1106), 0.9, 1.6) * (caso < 0.5)           # punte secche, macchie
    nerv = np.exp(-(T.v / 0.17) ** 2) * (1 - 0.7 * T.u) * (larga > 7) * ~ramo
    foglie_ = rampe(t + 0.10 * nerv, tipo, tav)
    c = np.where(f[..., None], c, foglie_)
    accesi = ()
    if notte:                                                             # poche foglie di quelle in cima hanno la nervatura che fa luce
        viva = np.exp(-(T.v / 0.20) ** 2) * ((strato == 4) & (caso > 0.94)) * scala(T.u, 0.0, 0.08) * scala(T.u, 0.95, 0.55) * (1 - 0.8 * om)
        accesi = [(viva * 0.92, (0.34, 1.0, 0.84))]
    return finisci(c, T.z, (0.250, 0.285, 0.330) if notte else (0.292, 0.242, 0.120), (0.47, 0.19), accesi, fino=5)


# --------------------------------------------------------------------------------------------------------------------------- 2, terra umida
@lru_cache(1)
def _forme_fango():
    r = np.random.default_rng(1200)
    # il fango: gobbe molli, l'acqua si ferma nei punti bassi
    conche, gobbe = 6.6 * nube(3, 10, 1201, 0.3), 2.6 * nube(10, 34, 1202, 0.8); molle = conche + gobbe + 0.30 * nube(40, 150, 1203, 0.9)
    piano = lambda x, y: molle[int(y) % TELA, int(x) % TELA]
    T = Rilievo(molle)
    for _ in range(9):                                                    # radici sottili, mezze affogate
        x, y, a, g = r.random() * TELA, r.random() * TELA, r.random() * 6.283, r.uniform(6, 12)
        for ramo in range(int(r.integers(2, 5))):
            tubo(r, T, x, y, a + r.normal(0, 0.6) * (ramo > 0), r.uniform(0.6, 1.7) * PT * (1 if ramo == 0 else 0.55), g * (1 if ramo == 0 else 0.55),
                 lambda px, py: piano(px, py) - 1, 0.010, 0.3, cosa=2, tono=r.normal(0, 0.05), caso=r.random())
    for quanti, da, a in ((60, 0.018, 0.036), (330, 0.008, 0.018), (420, 0.004, 0.009)):         # sassolini affondati
        for _ in range(quanti):
            x, y = r.random() * TELA, r.random() * TELA; m = r.uniform(da, a) * PT
            forma, largo = ciottolo(r, m, piano(x, y) - m * r.uniform(0.10, 0.42), 0.3)
            T.posa(x, y, largo, forma, cosa=3, tipo=int(r.integers(0, 3)), tono=r.normal(-0.10, 0.07), caso=r.random())
    T.chiudi()
    # le impronte delle radici che non ci sono più: solchi lisci coi bordi rialzati, che si stampano nel fango
    I = Rilievo(np.zeros((TELA, TELA), np.float32)); r2 = np.random.default_rng(1204)
    for _ in range(11):
        x, y, a, g = r2.random() * TELA, r2.random() * TELA, r2.random() * 6.283, r2.uniform(8, 15)
        for ramo in range(int(r2.integers(2, 5))):
            tubo(r2, I, x, y, a + r2.normal(0, 0.6) * (ramo > 0), r2.uniform(0.6, 1.6) * PT * (1 if ramo == 0 else 0.55), g * (1 if ramo == 0 else 0.6),
                 lambda px, py: 0.0, 0.010, 0.3)
    I.chiudi(); solco = sfoca(I.z, 1.6); orlo = np.clip(sfoca(I.z, 6) - solco * 0.55, 0, 9)
    fango = T.n == 0; solchi = np.where(fango, 0.8 * orlo - 0.85 * solco, 0); T.z = T.z + solchi
    # Le pozze: conche larghe con la riva mangiata dal fango, un ottavo del riquadro. Cercate nei punti più bassi finivano nei solchi, strette e
    # a mandorla, e da in piedi sembravano grandi foglie. `riva`: quota sopra l'acqua, sotto zero è pozza
    riva = conche + 0.35 * gobbe + 1.4 * nube(22, 120, 1215, 0.9); livello = float(np.quantile(riva, 0.135)); riva = riva - livello
    T.z = T.z + scala(riva, 10, 1) * (livello + 0.9 * riva - molle - solchi)
    fonda = livello - T.z; pozza = (fonda > 0) & (riva < 0); T.z = np.where(pozza, livello, T.z)
    gx, gy = pendii(sfoca(T.z, 1.0)); T.gx, T.gy = np.where(fango | pozza, gx, T.gx), np.where(fango | pozza, gy, T.gy)
    # sopra: foglie di bambù bagnate, qualche filo di muschio
    F = Rilievo(T.z); r3 = np.random.default_rng(1205); voglia = nube(4, 14, 1206, 0.6)
    for _ in range(230):
        x, y = r3.random() * TELA, r3.random() * TELA; lu = r3.uniform(0.09, 0.27) * PT
        forma, largo = foglia(r3, r3.random() * 6.283, lu, lu * r3.uniform(0.09, 0.14), F.quota(x, y) + 2.5, piega=0.25, alza=0.02)
        F.posa(x, y, largo, forma, cosa=1, tipo=int(r3.choice(6, p=(0.22, 0.27, 0.27, 0.12, 0.08, 0.04))), tono=r3.normal(-0.05, 0.06), caso=r3.random())
    for _ in range(16000):
        x, y = r3.random() * TELA, r3.random() * TELA; i, j = int(x), int(y)
        if voglia[j, i] < 1.15 + 0.13 * r3.random() or riva[j, i] < 1.5:
            continue
        m = r3.uniform(0.009, 0.034) * PT
        forma, largo = cuscino(r3, m, F.quota(x, y) - 0.8, m * r3.uniform(0.20, 0.34), 0.05)
        if F.cose[F.n[j + F.G, i + F.G]].get('cosa') != 1:                 # non sopra le foglie
            F.posa(x, y, largo, forma, cosa=4, tipo=int(r3.choice(5, p=(0.30, 0.28, 0.14, 0.12, 0.16))), tono=r3.normal(0, 0.05), caso=r3.random())
    F.chiudi(); sopra = F.n > 0
    for k in ('gx', 'gy', 'u', 'v'):
        setattr(F, k, np.where(sopra, getattr(F, k), getattr(T, k)).astype(np.float32))
    cosa = np.where(sopra, F.di('cosa', 0), T.di('cosa', 0)).astype(int); pozza = pozza & ~sopra
    tipo, tono, caso = [np.where(sopra, F.di(k), T.di(k)) for k in ('tipo', 'tono', 'caso')]
    pesi, mx, my, pelo = velluto(F, cosa == 4, tipo.astype(int), 6, 1212)
    # sulla sponda lontana dalla luce l'acqua luccica, a tratti
    ax, ay = pendii(sfoca(riva, 2.5)); verso = (ax * LUCE[0] + ay * LUCE[1]) / np.maximum(np.hypot(ax, ay), 1e-3)
    filo = scala(np.abs(riva + 0.5), 0.9, 0.2) * scala(verso, 0.2, 0.8) * scala(nube(20, 90, 1217, 0.5), 0.3, 1.1) * (cosa == 0)
    # il cielo nell'acqua, che si apre al centro; e in qualche pozza i cerchi di una goccia appena caduta
    onda = nube(5, 22, 1208, 0.8); cielo = 0.27 + 0.05 * onda + 0.30 * scala(nube(5, 13, 1213, 0.6) + 0.2 * onda, -0.3, 1.5)
    ys, xs = np.nonzero(pozza & (fonda > np.quantile(fonda[pozza], 0.60))); r4 = np.random.default_rng(1214); messi = []
    for k in r4.permutation(len(ys)):
        x, y = xs[k], ys[k]
        if len(messi) == 5:
            break
        if any(math.hypot((x - a + TELA / 2) % TELA - TELA / 2, (y - b + TELA / 2) % TELA - TELA / 2) < 330 for a, b in messi):
            continue
        messi.append((x, y)); ampio, passo = r4.uniform(45, 75), r4.uniform(17, 23); q = int(ampio * 1.2)
        i, j = np.arange(y - q, y + q + 1), np.arange(x - q, x + q + 1); d = np.hypot(i[:, None] - y, j[None, :] - x)
        cielo[np.ix_(i % TELA, j % TELA)] += (0.24 * np.clip(np.cos(d / passo * 6.283), 0, 1) ** 5 - 0.03) * scala(d, ampio * 1.15, ampio * 0.35)
    return (F, cosa, tipo.astype(int), tono, caso, pozza, riva, fonda, cielo, pesi, mx, my, pelo, filo, orlo, ombra(F.z, 50, 3.0), incavo(F.z, (4, 12, 34)),
            nube(60, 420, 1209, 0.0), nube(6, 30, 1210, 0.8))


def fango(notte):
    """Terra umida: fango scuro e lucido, pozze basse che riflettono il cielo, solchi di radici, foglie bagnate, sassolini."""
    T, cosa, tipo, tono, caso, pozza, riva, fonda, cielo, pesi, mx, my, pelo, filo, orlo, om, inc, grana, medio = _forme_fango()
    P, tav, foglie_, sassi = ((MUSCHIO_NOTTE, FANGO_NOTTE, FOGLIE_NOTTE, ROCCIA_M_NOTTE) if notte else
                              (MUSCHIO_GIORNO, FANGO_GIORNO, FOGLIE_GIORNO, ROCCIA_M_GIORNO)); radice = P['radice']
    lu = lume(T.gx, T.gy); bagnato = scala(riva, 15, 0) ** 1.5
    lustro = lucido(T.gx * 1.5, T.gy * 1.5, 26)                           # il fango bagnato riluce sulle gobbe
    t = 0.50 + 0.48 * (lu - 1) - 0.30 * om - 0.28 * inc + 0.012 * grana + 0.035 * medio - 0.30 * bagnato + 0.012 * orlo
    c = rampa(t, tav['fango'])
    c = vela(c, tav['lustro'], np.clip(0.36 * scala(lustro, 0.40, 1.0) * scala(lu, 1.0, 1.35) * (0.45 + 0.55 * bagnato) * (1 - 0.8 * om), 0, 1))
    dritto = 0.50 + 0.46 * (lu - 1) - 0.32 * om - 0.28 * inc + tono + 0.02 * grana
    c = np.where((cosa == 2)[..., None], rampa(dritto - 0.03 + 0.07 * np.sin(T.v * 9 + 1.5 * medio) + 0.25 * lucido(T.gx, T.gy, 30), radice), c)
    c = np.where((cosa == 3)[..., None], rampe(dritto + 0.02 + 0.30 * lucido(T.gx, T.gy, 26), tipo % 3, sassi), c)
    # le pozze: a riva si vede ancora il fondo bagnato, e solo al centro si apre il cielo. Con l'orlo netto o la tinta piena, vista di sbieco,
    # l'acqua pareva una lastra di pietra o una foglia posata sul fango
    acqua = rampa(cielo, tav['cielo']); vista = scala(fonda, -0.5, 6.5)[..., None] * 0.94
    c = np.where(pozza[..., None], rampa(0.21 + 0.3 * (t - 0.21), tav['fango']) * (1 - vista) + acqua * vista, c)
    c = vela(c, tav['lustro'], 0.42 * filo)
    tf = (0.56 + 0.40 * (lu - 1) - 0.28 * om - 0.28 * inc + tono + 0.09 * np.exp(-(T.v / 0.17) ** 2) - 0.10 * scala(np.abs(T.v), 0.7, 1.0)
          + 0.22 * lucido(T.gx, T.gy, 34))
    c = np.where((cosa == 1)[..., None], rampe(tf, tipo, foglie_), c)
    tm = 0.44 + 0.44 * (lu - 1) + 0.15 * (lume(mx * 1.5, my * 1.5) - 1) - 0.24 * om - 0.32 * inc + tono + 0.045 * pelo
    c = np.where((cosa == 4)[..., None], sum(rampa(tm, P['pelo'][k]) * pesi[..., k:k + 1] for k in range(5)), c)
    accesi = ()
    if notte:                                                             # le stelle nelle pozze
        r = np.random.default_rng(1211); st = np.zeros((TELA, TELA), np.float32); ys, xs = np.nonzero(pozza & (fonda > 2.2))
        for k in r.permutation(len(ys))[:150]:
            st[ys[k], xs[k]] = r.uniform(0.35, 1.0) ** 1.5
        st = np.clip(sfoca(st, 1.35) * 13, 0, 1)
        accesi = [(st * pozza, (0.86, 0.95, 1.0))]
    return finisci(c, T.z, (0.225, 0.235, 0.300) if notte else (0.205, 0.160, 0.097), (0.44, 0.15), accesi, fino=5)


# ---------------------------------------------------------------------------------------------------------------------- 3, roccia muschiosa
@lru_cache(1)
def _forme_roccia_muschiosa():
    r = np.random.default_rng(1300)
    qx, qy = np.arange(TELA, dtype=np.float32)[None, :], np.arange(TELA, dtype=np.float32)[:, None]
    # la parete: grandi blocchi spaccati, dentro blocchi minori, poi le schegge; ogni pezzo è un piano girato per conto suo
    sx, sy = 30 * nube(2, 7, 1301) + 3.0 * nube(16, 70, 1302, 0.6), 30 * nube(2, 7, 1303) + 3.0 * nube(16, 70, 1304, 0.6)
    z1, b1, n1 = schegge(4, 6, 1335, qx + sx, qy + sy, 12.0, 0.20)
    spinta = np.random.default_rng(1306).integers(0, TELA, (2, 24)).astype(np.float32)[:, n1]
    z2, b2, n2 = schegge(9, 14, 1337, qx + sx + spinta[0], qy + sy + spinta[1], 6.0, 0.22)
    dentro = np.random.default_rng(1308).integers(0, TELA, (2, 24 * 126)).astype(np.float32)[:, n1 * 126 + n2]
    z3, b3, n3 = schegge(26, 38, 1339, qx + sx + dentro[0], qy + sy + dentro[1], 1.0, 0.13)
    d1, d2, d3 = b1 * TELA / 5, b2 * TELA / 11.5, b3 * TELA / 32
    sorte = np.random.default_rng(1311).random((3, 24 * 126)).astype(np.float32)[:, n1 * 126 + n2]
    liscia = sorte[0] < 0.45                                              # certi pezzi sono lisci, altri scheggiati fitti
    w1 = np.clip(1.6 + 3.0 * nube(4, 18, 1312), 0, 9); w2 = np.clip(-0.7 + 2.3 * nube(5, 26, 1313), 0, 5)      # dove è zero la fessura è chiusa
    mossa, grana = nube(6, 40, 1314, 0.8), nube(60, 420, 1315, 0.0)
    z = z1 + z2 + z3 * np.where(liscia, 0.25, 1.0) + 1.4 * mossa + 0.32 * grana
    z = z - (2.5 + 1.2 * np.minimum(w1, 4)) * np.exp(-np.maximum(d1 - w1, 0) / 4.5) - (1.2 + 1.0 * np.minimum(w2, 3)) * np.exp(-np.maximum(d2 - w2, 0) / 2.6)
    z = np.where(d1 < w1, z - 22 * (1 - (d1 / np.maximum(w1, 0.1)) ** 2), z); z = np.where(d2 < w2, z - 12 * (1 - (d2 / np.maximum(w2, 0.1)) ** 2), z)
    z = sfoca(z, 0.75)
    # dove cresce il muschio: sui bordi che guardano in alto, nelle fessure e dove l'acqua si ferma; altrove la pietra resta nuda
    gx, gy = pendii(sfoca(z, 7)); alto = scala(-gy, 0.02, 0.42)           # -gy > 0: la faccia guarda verso l'alto
    umido = scala(incavo(z, (10, 26, 60)), 0.04, 0.30)
    voglia = 1.05 * sfoca(alto, 6) + 0.80 * sfoca(umido, 4) + 0.12 * nube(5, 15, 1316, 0.6) + 0.13 * nube(16, 90, 1317, 0.5) - 0.60
    folto = scala(voglia, 0.02, 0.42)
    T = Rilievo(z + 2.5 * scala(folto, 0.45, 0.8))
    for quanti, da, a in ((1500, 0.030, 0.066), (5200, 0.014, 0.034), (5200, 0.006, 0.015)):
        for _ in range(quanti):
            x, y = r.random() * TELA, r.random() * TELA; f = folto[int(y), int(x)]
            if r.random() > f * f * 1.3 + 0.004:
                continue
            m = r.uniform(da, a) * PT * (0.55 + 0.6 * f)
            forma, largo = cuscino(r, m, z[int(y), int(x)] + r.uniform(-1, 1.5), m * r.uniform(0.26, 0.42), 0.05)
            T.posa(x, y, largo, forma, cosa=1, tipo=int(r.choice(5, p=(0.30, 0.28, 0.14, 0.12, 0.16))), tono=r.normal(0, 0.045), caso=r.random())
    T.chiudi()
    molle = (T.di('cosa', 0) == 1) | (folto > 0.62)
    pesi, mx, my, pelo = velluto(T, molle, np.where(T.di('cosa', 0) == 1, T.di('tipo', 0), 1).astype(int), 4, 1318)
    colate = cola(folto * scala(nube(14, 80, 1320, 0.3, 0.25), 0.3, 1.8), 190) * 1.5     # le colature verdi e scure sotto il muschio
    vicino = scala(sfoca(molle.astype(np.float32), 10), 0.02, 0.75) * ~molle
    lichene = scala(nube(34, 170, 1321, 0.4), 0.9, 1.9) * scala(nube(4, 13, 1322, 0.5), 0.7, 1.6) * ~molle * (1 - vicino)
    spigolo = scala(np.minimum((d1 - w1) * 0.5, d2 - w2), 3.6, 0.3) * scala(-(T.gx * LUCE[0] + T.gy * LUCE[1]), -0.05, 0.25) * ~molle
    return (T, molle, pesi, mx, my, pelo, sorte, np.random.default_rng(1323).normal(0, 1, 24).astype(np.float32)[n1], spigolo, np.clip(colate, 0, 1), vicino,
            lichene, grana, mossa, ombra(T.z, 80, 3.0), incavo(T.z, (4, 12, 34)))


def roccia_muschiosa(notte):
    """Roccia muschiosa: parete spaccata a piani, muschio a cuscinetti sui bordi in alto e nelle fessure, colature, licheni."""
    T, molle, pesi, mx, my, pelo, sorte, grande, spigolo, colate, vicino, lichene, grana, mossa, om, inc = _forme_roccia_muschiosa()
    P, tav, lich = (MUSCHIO_NOTTE, ROCCIA_M_NOTTE, (0.45, 0.62, 0.62)) if notte else (MUSCHIO_GIORNO, ROCCIA_M_GIORNO, (0.62, 0.65, 0.44))
    lu = lume(T.gx * 0.95, T.gy * 0.95); fino = lume(mx * 1.5, my * 1.5)
    t = 0.55 + 0.36 * (lu - 1) - 0.23 * om - 0.21 * inc + 0.05 * grande + 0.07 * (sorte[1] - 0.5) + 0.028 * grana + 0.03 * mossa + 0.13 * spigolo
    tm = 0.52 + 0.38 * (lu - 1) + 0.15 * (fino - 1) + 0.045 * pelo - 0.16 * om - 0.20 * inc + T.di('tono')
    t = t - 0.34 * sfoca(molle.astype(np.float32), 55)                    # la pietra in mezzo al muschio è umida, più scura: `livella` la sbiancava
    t, tm = np.where(t > 0.70, 0.70 + (t - 0.70) * 0.4, t), np.where(tm > 0.60, 0.60 + (tm - 0.60) * 0.35, tm)     # i punti più chiari si contavano
    c = rampe(t, (sorte[2] * 2.999).astype(int), tav)
    c = vela(c, np.asarray(lich, np.float32), 0.55 * lichene * np.clip(lu, 0, 1) * (1 - 0.6 * om))
    c = vela(c, P['pelo'][1][1], 0.36 * colate + 0.42 * vicino)
    c = np.where(molle[..., None], sum(rampa(tm, P['pelo'][k]) * pesi[..., k:k + 1] for k in range(5)), c)
    accesi = ()
    if notte:                                                             # qualche crosta di lichene fa un filo di luce
        viva = scala(lichene, 0.45, 0.85) * scala(nube(12, 40, 1324, 0.4), 0.5, 1.2)
        accesi = [(np.clip(sfoca(viva, 7) * 1.4, 0, 1) * 0.40, (0.10, 0.58, 0.56)), (viva * 0.95, (0.14, 1.0, 0.78))]
    return finisci(c, T.z, (0.262, 0.348, 0.366) if notte else (0.272, 0.322, 0.236), (0.51, 0.15), accesi, 0.88, 7.0, 0.30)


# -------------------------------------------------------------------------------------------------------------------------- 4, sabbia rossa
def increspature(quante, sparse, verso, storte, seme):
    """Le onde che il vento lascia sulla sabbia: corrono quasi parallele, serpeggiano, si uniscono, si biforcano e qua e là si perdono.
    `quante` per riquadro, `sparse` = quanto variano passo e direzione (piccoli: creste lunghe, poche biforcazioni), `storte` = di quanti
    punti le piega il terreno. Ritorna la fase (0..1, cresce verso il basso) e la forza."""
    f = np.fft.fftfreq(TELA, 1 / TELA); fy, fx = f[:, None], f[None, :]
    a, b = fx * math.cos(verso) + fy * math.sin(verso), fy * math.cos(verso) - fx * math.sin(verso)         # a: lungo le creste, b: di traverso
    r = np.random.default_rng(seme); banda = np.exp(-((b - quante) / sparse[0]) ** 2 * 0.5 - (a / sparse[1]) ** 2 * 0.5)
    c = np.fft.ifft2((r.normal(size=(TELA, TELA)) + 1j * r.normal(size=(TELA, TELA))) * banda).astype(np.complex64)
    c = leggi(c, np.arange(TELA, dtype=np.float32)[None, :] + storte * nube(1, 6, seme + 1, 1.2),
              np.arange(TELA, dtype=np.float32)[:, None] + storte * nube(1, 6, seme + 2, 1.2))
    forza = np.abs(c)
    return (np.angle(c) / (2 * np.pi) % 1.0).astype(np.float32), (forza / forza.mean()).astype(np.float32)


def dorso(fase, cresta=0.70):
    """Il profilo di un'onda di sabbia: sale piano dalla parte del vento, ha la cresta viva e cade di colpo dall'altra."""
    sale, cade = fase / cresta, (1 - fase) / (1 - cresta)
    return np.where(fase < cresta, sale ** 1.35, np.clip(cade, 0, 1) ** 1.5)


@lru_cache(1)
def _forme_sabbia():
    r = np.random.default_rng(1400)
    f1, a1 = increspature(21, (2.3, 1.25), 0.04, 40, 1441)
    f2, a2 = increspature(60, (6.0, 4.0), -0.24, 30, 1421)
    calma = scala(nube(4, 9, 1431, 0.4), 0.35, 1.75)                      # i tratti dove il vento ha lisciato
    forte = scala(a1, 0.12, 0.85) * (1 - 0.72 * calma)
    forte = np.clip(forte * 0.62 / (sfoca(forte, 170) + 0.06), 0, 1.2)      # sparse alla pari: niente mucchi di creste che si riconoscono da lontano
    alte = 0.80 + 0.20 * np.clip(nube(4, 9, 1432, 0.5), -1.5, 1.5)             # non tutte alte uguali
    grossa = dorso(f1) * forte * alte
    fine = dorso(f2, 0.6) * scala(a2, 0.6, 1.5)
    alt = 13.0 * grossa + 1.7 * fine * (0.30 + 0.70 * (1 - forte)) + 2.6 * nube(4, 10, 1433)
    alt = sfoca(alt, 1.5)
    T = Rilievo(alt)
    for _ in range(170):                                                  # sassolini, col piede nella sabbia
        x, y = r.random() * TELA, r.random() * TELA; m = (0.0045 + 0.016 * r.random() ** 2.5) * PT
        forma, largo = ciottolo(r, m, alt[int(y), int(x)] - m * r.uniform(0.0, 0.3))
        T.posa(x, y, largo, forma, tipo=int(r.choice(7, p=(0.10, 0.22, 0.24, 0.18, 0.10, 0.06, 0.10))), tono=r.normal(0.05, 0.06), grande=m, caso=r.random())
    T.chiudi()
    cresta = np.exp(-((f1 - 0.675) / 0.05) ** 2) * forte * alte
    return T, cresta, grossa, forte, ombra(T.z, 36, 2.0), incavo(T.z, (4, 11, 26)), nube(110, 700, 1434, -0.4), nube(4, 11, 1435), nube(200, 900, 1436, -1.0)


def sabbia_rossa(notte):
    """Sabbia rossa: increspature del vento con la cresta viva e il fondo in ombra, tratti lisci in mezzo, granelli."""
    T, cresta, grossa, forte, om, inc, grana, lento, granelli = _forme_sabbia()
    tav, pietre = (SABBIA_NOTTE, PIETRE_NOTTE) if notte else (SABBIA_GIORNO, PIETRE_GIORNO)
    lu = lume(T.gx * 1.25, T.gy * 1.25); f = T.n == 0
    t = 0.48 + 0.52 * (lu - 1) - 0.33 * om - 0.26 * inc + 0.14 * (grossa - 0.4) + 0.22 * cresta + 0.026 * grana + 0.03 * lento
    t = t - 0.15 * scala(granelli, 2.4, 3.3) + 0.15 * scala(-granelli, 2.5, 3.3)                          # granelli scuri e chiari
    c = rampa(t, tav)
    ts = 0.46 + 0.50 * (lume(T.gx, T.gy) - 1) - 0.40 * om - 0.30 * inc + T.di('tono') + 0.25 * lucido(T.gx, T.gy, 24)
    c = np.where(f[..., None], c, rampe(ts, T.di('tipo', 0).astype(int), pietre))
    accesi = ()
    if notte:                                                             # pochi grani di quarzo che prendono la luna, sulle creste
        q = sfoca(((np.random.default_rng(1437).random((TELA, TELA)) > 1 - 6e-5) & f).astype(np.float32), 1.1) * 7
        accesi = [(np.clip(q, 0, 1) * scala(t, 0.42, 0.62), (0.80, 0.62, 1.0))]
    return finisci(c, T.z, (0.355, 0.332, 0.398) if notte else (0.640, 0.342, 0.175), (0.525, 0.125), accesi, fino=5)


# ------------------------------------------------------------------------------------------------------------------------------ 5, arenaria
@lru_cache(1)
def _forme_arenaria():
    r = np.random.default_rng(1500)
    qx, qy = np.arange(TELA, dtype=np.float32)[None, :], np.arange(TELA, dtype=np.float32)[:, None]
    # gli strati: di ogni spessore, da quattro a settanta centimetri, sparsi in modo che ogni metro di parete ne abbia di grossi e di fini
    # (col passo aureo). Tutti sottili, a cinquanta metri la parete pareva un tessuto; tre banchi grossi e il resto fine, un muro di mattoni
    spessi = []
    while sum(spessi) < TELA:
        spessi += [15 * 18 ** ((0.45 + 0.618 * len(spessi)) % 1) * r.uniform(0.85, 1.15)]
    s = np.array(spessi); n = len(s); s *= TELA / s.sum()
    # spacchi che scendono per un tratto: di qua e di là gli strati non combaciano più, poi lo spacco si richiude
    py = qy + 15 * nube(1, 4, 1502, 1.0) + 2.0 * nube(10, 40, 1503, 0.8)
    spacco = np.full((TELA, TELA), 999.0, np.float32); K = 6
    # vanno a scatti, come si spacca la pietra
    vaga = fili(K, 1, 14, 1501, 0.9) * r.uniform(10, 24, (K, 1)) + 5.0 * np.round(1.2 * fili(K, 9, 70, 1528, 0.2)) + 1.3 * fili(K, 60, 300, 1529, 0.0)
    vaga = vaga.astype(np.float32); bocca = np.clip(0.75 + 0.55 * fili(K, 6, 80, 1530, 0.3), 0, 2.2)
    for k in range(K):
        x0, y0, lungo = (k + r.random()) * TELA / K, r.random() * TELA, r.uniform(0.07, 0.22) * TELA
        dy = (qy - y0 + TELA / 2) % TELA - TELA / 2
        dx = (qx - x0 - vaga[k][:, None] - dy * r.normal(0, 0.14) + TELA / 2) % TELA - TELA / 2
        forte = np.sqrt(np.clip(1 - (dy / lungo) ** 2, 0, 1)).astype(np.float32)
        py = py + forte * r.uniform(5, 15) * r.choice((-1, 1)) * np.sign(dx) * np.exp(-np.abs(dx) / r.uniform(90, 260))
        largo = forte * r.uniform(2.6, 6.0) * bocca[k][:, None].astype(np.float32)
        spacco = np.minimum(spacco, np.where(forte > 0, np.abs(dx) / np.maximum(largo, 0.7) + 0.5 * (largo < 0.7), 999))      # < 1: dentro lo spacco
    # i confini fra strato e strato ondeggiano ognuno a modo suo: gli strati si gonfiano, si assottigliano e a volte finiscono
    nulla = np.zeros((1, TELA), np.float32)
    onde = fili(n - 1, 1, 9, 1504, 1.1) * (0.15 * np.minimum(s[:-1], s[1:]) + 6.0)[:, None]
    onde = onde + fili(n - 1, 14, 110, 1505, 0.3) * r.uniform(0.6, 2.0, (n - 1, 1))
    orli = np.concatenate([[0], np.cumsum(s)]).astype(np.float32)[:, None] + np.concatenate([nulla, onde, nulla]).astype(np.float32)
    orli = np.minimum(np.maximum.accumulate(orli, axis=0), TELA); orli[-1] = TELA
    y = py % TELA
    strato = np.zeros((TELA, TELA), np.int32)
    for k in range(1, n):
        strato += y >= orli[k][None, :]
    ix = np.broadcast_to(np.arange(TELA)[None, :], strato.shape)
    su, giu = y - orli[strato, ix], orli[strato + 1, ix] - y
    # duro o tenero: il duro sporge, il tenero è scavato. Si alternano, i sottili sono i più estremi; e lungo la parete tutto cambia un poco
    duro = (np.arange(n) + (r.random(n) < 0.22)) % 2 == 0
    # Quanto sporge cambia anche lungo lo strato, e nessun gradino è molto più fondo degli altri: un'ombra lunga tutta uguale si riconosce
    sporge = np.where(duro, r.uniform(15, 26, n), np.where(s < 45, r.uniform(0, 4, n), r.uniform(6, 13, n))) + np.where(s > 180, np.where(duro, -5, 7), 0)
    sporge = np.maximum(sporge[:, None] + fili(n, 2, 9, 1506, 0.5) * 7.0, -2).astype(np.float32)
    sporge = np.maximum(sporge, np.roll(sporge, 1, axis=0) - 15)
    tipo = np.array([int(r.choice(6, p=(0.06, 0.42, 0.06, 0.0, 0.24, 0.22) if d else (0.0, 0.36, 0.28, 0.08, 0.08, 0.20))) for d in duro])
    grossi = s > 70; tipo[grossi] = r.choice((1, 1, 4, 5), grossi.sum())  # i banchi grossi si somigliano: sono quelli che da lontano si contano
    tono = (r.normal(0, 0.03, n) + np.where(s < 25, np.where(duro, 0.01, -0.05), 0))[:, None]
    tono = tono + fili(n, 1, 7, 1507, 0.6) * np.where(s < 34, 0.065, 0.025)[:, None]
    # le fughe verticali dentro ogni strato: blocchi lunghi, certi usciti, certi rientrati, certi caduti; molte fughe sono chiuse
    fughe = np.clip(TELA / (s * r.uniform(1.5, 4.5, n) + 90), 4, 17).astype(np.int32); M = int(fughe.max())
    dove = r.uniform(0.08, 0.92, (n, M)).astype(np.float32); aperta = r.random((n, M)) < np.where(s > 180, 0.50, np.where(s > 30, 0.24, 0.10))[:, None]
    larga = (np.where(aperta, r.uniform(0.3, 1.0, (n, M)) ** 2 * np.clip(s * 0.06, 1.4, 6.5)[:, None], 0)).astype(np.float32)
    esce = (r.normal(0, 1, (n, M)) * np.where(s > 28, 2.4, 1.2)[:, None]).astype(np.float32); cade = (r.random((n, M)) < 0.17) & ((s > 30) & (s < 115))[:, None]
    tinta = r.normal(0, 0.026, (n, M)).astype(np.float32)
    for k in range(n):                                                    # una fuga chiusa non fa scalino: di qua e di là è lo stesso blocco
        m = int(fughe[k]); parte = int(np.argmax(aperta[k, :m]))
        for j in range(parte + 1, parte + m):
            if not aperta[k, j % m]:
                esce[k, (j + 1) % m], tinta[k, (j + 1) % m] = esce[k, j % m], tinta[k, j % m]
    # e le aperte corrono solo per un pezzo dello strato: intere, fanno un muro di conci
    r5 = np.random.default_rng(1532); arriva = r5.uniform(0.35, 1.7, (n, M)).astype(np.float32); scende = r5.random((n, M)) < 0.5
    nf = fughe[strato]; p = (qx + 9 * nube(5, 24, 1508, 0.8) + 2.2 * nube(40, 200, 1509, 0.5)) % TELA * nf / TELA
    c = np.floor(p).astype(np.int32); fuga = np.full((TELA, TELA), 1e3, np.float32)
    apre = np.zeros((TELA, TELA), np.float32); quale = np.zeros((TELA, TELA), np.int32)
    for d in (-1, 0, 1):
        j = (c + d) % nf; q = np.abs(p - (c + d) - dove[strato, j]) * TELA / nf
        q = np.where(larga[strato, j] > 0, q, 1e3); meno = q < fuga
        fuga = np.where(meno, q, fuga); apre = np.where(meno, larga[strato, j], apre); quale = np.where(meno, j, quale)
    blocco = (c + (p >= c + dove[strato, c % nf])) % nf
    caduto = cade[strato, blocco]; spesso = s[strato].astype(np.float32)
    lungo = np.clip(su / np.maximum(spesso, 1), 0, 1); lungo = np.where(scende[strato, quale], lungo, 1 - lungo)
    resta = scala(lungo, arriva[strato, quale], arriva[strato, quale] - 0.30); apre = apre * resta; fuga = fuga + 50 * (1 - resta)
    # la faccia della pietra: spaccata a piani grandi e piccoli, poca grana; solo qua e là le lamine sottili
    storta, storta2 = 6 * nube(8, 40, 1510), 6 * nube(8, 40, 1511)
    piani, b1, _ = schegge(13, 33, 1512, qx + storta, qy + storta2, 1.9, 0.075)
    minuti, b2, _ = schegge(32, 84, 1514, qx + storta2, qy + storta, 0.50, 0.085)
    # fra i tratti spaccati, tratti lisciati dal vento
    aspra = 0.22 + 0.78 * scala(nube(4, 13, 1531, 0.4), -0.1, 1.1); piani, minuti = piani * aspra, minuti * aspra
    mossa = nube(6, 36, 1516, 0.8); grana = nube(60, 420, 1517, 0.0)
    lamine = nube(50, 300, 1518, 0.2, 7.0) * scala(nube(4, 12, 1519), 0.2, 1.4)
    rotta = -13 + 2.2 * piani + 2.4 * minuti
    dentro = np.minimum(np.minimum(su, giu), np.maximum(fuga - apre, 0))
    z = sporge[strato, ix] + np.where(caduto, rotta, esce[strato, blocco] + piani + 0.8 * minuti)
    z = z + 1.6 * mossa + 0.6 * lamine + 0.30 * grana
    smusso = 2.6 + 3.4 * np.clip(0.5 + 0.5 * nube(10, 60, 1520, 0.5), 0, 1.5)                               # gli spigoli mangiati: ora vivi ora tondi
    z = z - 8.0 * np.exp(-su / smusso) - 5.0 * np.exp(-giu / 2.4) - 5.0 * np.exp(-np.maximum(fuga - apre, 0) / smusso)
    z = z - (~duro)[strato] * 4 * np.exp(-((su - giu) / (spesso * 0.6)) ** 2)
    # gli alveoli che il vento scava in certi banchi
    bucati = (r.random(n) < 0.35) & (s > 34)
    d1, _, na, _, _ = reticolo(64, 80, 1521, qx + 5 * nube(20, 80, 1522), qy, 0.95)
    rag = np.random.default_rng(1523).uniform(-0.25, 0.46, 64 * 80).astype(np.float32)[na] * bucati[strato] * scala(nube(4, 10, 1524), 0.1, 1.0)
    alveo = np.sqrt(np.clip(1 - (d1 / np.maximum(rag, 0.02)) ** 2, 0, 1)) * (dentro > 5) * (rag > 0.12)
    z = z - 11 * alveo
    z = np.where(fuga < apre, z - 15 * (1 - (fuga / np.maximum(apre, 0.1)) ** 2), z)
    z = z - 5 * scala(spacco, 1.9, 1.0) - 24 * scala(spacco, 1.0, 0.35)
    T = Rilievo(sfoca(z, 0.8))
    # i detriti: dove un blocco è caduto, e sui gradini che sporgono
    sotto = sporge[(strato + 1) % n, ix] - sporge[strato, ix]
    piede = (giu < 5) & (sotto > 6) & (caduto | (nube(9, 30, 1525) > 0.9))
    ys, xs = np.nonzero(piede)
    for k in r.permutation(len(ys))[:520]:
        m = (0.004 + 0.018 * r.random() ** 2.2) * PT; yy = ys[k] - m * 0.4
        forma, largo = ciottolo(r, m, T.quota(xs[k], yy) + m * 0.2, 1.0)
        T.posa(xs[k], yy, largo, forma, cosa=1, tipo=int(tipo[strato[ys[k], xs[k]]]), tono=r.normal(0.03, 0.06))
    T.chiudi()
    ciglio = np.exp(-su / 4) * scala(sporge[strato, ix] - sporge[strato - 1, ix], -2, 12)
    polvere = cola(ciglio * scala(nube(14, 70, 1526, 0.4, 0.3), 0.7, 2.0), 90) * 15
    vernice = cola(ciglio * scala(nube(10, 60, 1527, 0.4, 0.3), 0.6, 2.0), 150) * 17
    return (T, tipo[strato], (tono[strato, ix] + tinta[strato, blocco]).astype(np.float32), caduto, spacco,
            np.clip(polvere, 0, 1), np.clip(vernice, 0, 1), lamine, grana, mossa,
            scala(np.minimum(b1 * 2.2, b2 * 3), 0.14, 0.0) * aspra, ombra(T.z, 80, 3.0), incavo(T.z, (4, 12, 32)))


def arenaria(notte):
    """Arenaria: strati di ogni spessore, i duri che sporgono e i teneri scavati, spacchi, blocchi caduti, colate di polvere."""
    T, tipo, tono, caduto, spacco, polvere, vernice, lamine, grana, mossa, spigoli, om, inc = _forme_arenaria()
    tav, chiara, scura = (ARENARIA_NOTTE, (0.54, 0.49, 0.58), (0.13, 0.11, 0.19)) if notte else (ARENARIA_GIORNO, (0.86, 0.60, 0.38), (0.26, 0.11, 0.07))
    lu = lume(T.gx * 0.85, T.gy * 0.85); sasso = T.di('cosa', 0) == 1
    t = 0.50 + 0.40 * (lu - 1) - 0.36 * om - 0.30 * inc + tono + 0.028 * lamine + 0.022 * grana + 0.035 * mossa - 0.02 * caduto + 0.03 * spigoli
    c = rampe(t, tipo, tav)
    faccia = (1 - 0.8 * om) * (spacco > 1)
    c = vela(c, np.asarray(scura), 0.40 * vernice * faccia)
    c = vela(c, np.asarray(chiara), 0.45 * polvere * faccia * np.clip(lu, 0, 1))
    c = vela(c, tav[3][0], scala(spacco, 1.0, 0.3) * 0.85)
    ts = 0.52 + 0.46 * (lume(T.gx, T.gy) - 1) - 0.34 * om - 0.26 * inc + T.di('tono')
    c = np.where(sasso[..., None], rampe(ts, T.di('tipo', 0).astype(int), tav), c)
    return finisci(c, T.z, (0.345, 0.310, 0.358) if notte else (0.572, 0.331, 0.190), (0.55, 0.16), (), 0.95, 7.0, 0.7)


# ----------------------------------------------------------------------------------------------------------------------- 6, argilla crepata
def scaglia(r, a, su):
    """Una scaglia d'argilla staccata: sottile, a spigoli, con gli orli alzati."""
    k = int(r.integers(4, 7)); ang = np.sort(r.random(k) * 0.55 + np.arange(k)) / k * 6.283; dist = r.uniform(0.62, 1.0, k); g = r.random() * 6.283

    def forma(dx, dy):
        q = np.full(np.broadcast(dx, dy).shape, 9.0, np.float32)
        for t, d in zip(ang + g, dist):
            q = np.minimum(q, d * a - (dx * math.cos(t) + dy * math.sin(t)))
        ro2 = (dx * dx + dy * dy) / (a * a); z = (su + 0.22 * a * ro2).astype(np.float32)
        gy, gx = np.gradient(z)
        return z, (q > 0) & (ro2 < 1.7), q, ro2, gx, gy
    return forma, a * 1.3 + 2


@lru_cache(1)
def _forme_argilla():
    r = np.random.default_rng(1600)
    qx, qy = np.arange(TELA, dtype=np.float32)[None, :], np.arange(TELA, dtype=np.float32)[:, None]
    px, py = [q + 27 * nube(2, 6, s) + 4.6 * nube(14, 50, s + 1) + 0.9 * nube(80, 300, s + 2, 0.4) for q, s in ((qx, 1601), (qy, 1611))]
    # le crepe grandi; poi ogni placca si è spaccata per conto suo (il disegno minore è spostato placca per placca: gli incroci vengono a T)
    K1, K2, K3 = 7, 15, 40
    _, b1, n1, _, _ = reticolo(K1, K1, 1602, px, py, 0.9)
    sx, sy = r.integers(0, TELA, K1 * K1).astype(np.float32), r.integers(0, TELA, K1 * K1).astype(np.float32)
    _, b2, n2, ax, ay = reticolo(K2, K2, 1603, px + sx[n1], py + sy[n1], 0.95)
    _, b3, _, _, _ = reticolo(K3, K3, 1604, px + 2 * sx[n1], py + 2 * sy[n1], 0.95)
    d1, d2, d3 = b1 * TELA / K1, b2 * TELA / K2, b3 * TELA / K3           # distanze dal centro della crepa, in punti
    spezzata = r.random(K1 * K1) < 0.64
    w1 = np.clip(6.6 + 2.0 * nube(5, 20, 1605), 3.0, 12)
    w2 = np.where(spezzata[n1], 3.1 + 1.7 * nube(5, 22, 1606), -9.0)      # sotto zero la crepa si richiude e finisce lì
    d = np.minimum(d1 - w1, np.where(w2 > 0, d2 - w2, 99))
    placca = np.where(spezzata[n1], n1 * K2 * K2 + n2, n1 * K2 * K2)
    sorte = np.random.default_rng(1607).random((4, K1 * K1 * K2 * K2)).astype(np.float32)[:, placca]
    grande = np.random.default_rng(1608).normal(size=(2, K1 * K1)).astype(np.float32)[:, n1]
    alza, largo = 4.0 + 12.0 * sorte[0] ** 1.5, 9 + 22 * sorte[1]        # quanto si arriccia l'orlo, e da quanto lontano
    # qualche placca piccola è sprofondata e la sabbia l'ha riempita
    piena = (np.random.default_rng(1619).random(K1 * K1 * K2 * K2)[placca] < 0.10) & spezzata[n1]
    pende = (sorte[2] - 0.5) * 0.12 * ax * TELA / K2 + (sorte[3] - 0.5) * 0.12 * ay * TELA / K2
    dentro = np.maximum(d, 0)
    sopra = 21 + pende + alza * np.exp(-dentro / largo) - 5.5 * np.exp(-dentro / 1.7) + 0.55 * nube(30, 140, 1609, 0.4) + 0.18 * nube(150, 500, 1610, 0)
    capello = np.exp(-(d3 / 1.25) ** 2) * scala(nube(5, 18, 1612), 0.3, 1.2) * (d > 3)
    sopra = sopra - 1.8 * capello - 9.0 * piena
    fondo = -9 + 0.5 * np.maximum(np.minimum(d1, d2) - 2, 0) + 1.2 * nube(30, 160, 1613, 0.5)
    fondo = np.where(d1 - w1 < 1, fondo, fondo + 9)                       # le crepe minori sono meno profonde
    z = np.where(d > 0, sopra, fondo + (sopra - fondo) * np.exp(np.minimum(d, 0) / 1.6))
    sab = -1.0 + 7.5 * nube(4, 10, 1614, 0.6) + 15.0 * scala(sfoca(piena.astype(np.float32), 26), 0.05, 0.75) + 1.1 * nube(20, 90, 1615, 0.6)
    sabbia_ = sab > z
    T = Rilievo(np.maximum(z, sab))
    for quante, da, a, tipo in ((130, 0.008, 0.026, 'scaglia'), (260, 0.004, 0.013, 'sasso')):
        for _ in range(quante):
            x, y = r.random() * TELA, r.random() * TELA; m = (da + (a - da) * r.random() ** 2) * PT
            forma, l = scaglia(r, m, T.quota(x, y) + 0.5) if tipo == 'scaglia' else ciottolo(r, m, T.quota(x, y) - m * r.uniform(0, 0.25))
            T.posa(x, y, l, forma, cosa=1 if tipo == 'scaglia' else 2, tipo=int(r.choice(7, p=(0.16, 0.24, 0.18, 0.14, 0.12, 0.06, 0.10))),
                   tono=r.normal(0, 0.07), caso=r.random())
    T.chiudi()
    viva = scala(nube(4, 11, 1616, 0.4), 0.30, 1.25) * scala(sab, 3.0, -4.0) * (T.n == 0)       # le crepe che di notte covano la brace
    return (T, d, d1, w1, sabbia_, capello, sorte, grande, (n1 * 7 + n2 * 3) % 3, viva, ombra(T.z, 44, 2.0), incavo(T.z, (3, 9, 24)),
            nube(60, 420, 1617, 0.0), nube(9, 40, 1618, 0.8))


def argilla(notte):
    """Argilla seccata dal sole: placche di ogni misura con l'orlo arricciato, crepe profonde, sabbia che ne ha riempite alcune."""
    T, d, d1, w1, sabbia_, capello, sorte, grande, tipo, viva, om, inc, grana, medio = _forme_argilla()
    tav, sab, pietre, fossa = ((ARGILLA_NOTTE, SABBIA_NOTTE, PIETRE_NOTTE, (0.06, 0.045, 0.11)) if notte else
                               (ARGILLA_GIORNO, SABBIA_GIORNO, PIETRE_GIORNO, (0.13, 0.045, 0.025)))
    lu, f, cosa = lume(T.gx, T.gy), T.n == 0, T.di('cosa', 0).astype(int)
    dentro = np.maximum(d, 0)
    t = 0.50 + 0.46 * (lu - 1) - 0.36 * om - 0.30 * inc + 0.10 * (sorte[3] - 0.5) + 0.045 * grande[0] + 0.030 * grana + 0.035 * medio
    t = t + 0.12 * np.exp(-dentro / 8) - 0.15 * capello
    c = rampe(t, tipo, tav)
    c = vela(c, fossa, scala(d, 0.8, -2.5) * scala(T.z, 9, -6) * 0.92)
    ts = 0.50 + 0.44 * (lu - 1) - 0.30 * om - 0.24 * inc + 0.035 * grana + 0.03 * medio
    c = np.where((f & sabbia_)[..., None], rampa(ts, sab), c)
    # un velo di sabbia attorno a dove si è fermata
    polvere = scala(sfoca((f & sabbia_).astype(np.float32), 9), 0.10, 0.9) * (f & ~sabbia_) * scala(d, 0, 4)
    c = vela(c, sab[2], 0.55 * polvere)
    tc = 0.52 + 0.46 * (lu - 1) - 0.36 * om - 0.24 * inc + T.di('tono') + 0.03 * grana
    c = np.where((cosa == 1)[..., None], rampa(tc + 0.05, tav[2]), c)
    c = np.where((cosa == 2)[..., None], rampe(tc, T.di('tipo', 0).astype(int), pietre), c)
    accesi = ()
    if notte:
        filo = np.exp(-(d1 / 2.7) ** 2) * viva; alone = np.exp(-(d1 / (w1 * 1.35)) ** 2) * viva * scala(d, 10, -1)
        # il cuore è arancio, non giallo: il bagliore lo schiarisce ancora
        accesi = [(alone * 0.70, (0.56, 0.06, 0.13)), (scala(filo, 0.10, 0.70), (1.0, 0.36, 0.14)), (scala(filo, 0.70, 1.0) * 0.6, (1.0, 0.50, 0.18))]
    return finisci(c, T.z, (0.330, 0.303, 0.365) if notte else (0.605, 0.386, 0.238), (0.64, 0.16), accesi, fino=6)


# -------------------------------------------------------------------------------------------------------------------- 7, ghiaia del deserto
@lru_cache(1)
def _forme_ghiaia():
    r = np.random.default_rng(1700)
    dune = 2.6 * nube(7, 30, 1701, 0.9) + 0.22 * nube(80, 330, 1702, 0.2)
    T = Rilievo(dune)
    for _ in range(150):                                                  # lastrine rotte, più spesso a gruppi di due o tre pezzi
        m = (0.034 + 0.050 * r.random() ** 1.6) * PT; dove = libero(T, r, m, 6)
        for _ in range(int(r.integers(1, 4)) if dove else 0):
            x, y = dove; alta = r.uniform(5.0, 9.0) + m * 0.09
            forma, largo = lastra(r, m, dune[int(y) % TELA, int(x) % TELA] - r.uniform(-1.0, 2.0), alta)
            T.posa(x, y, largo, forma, cosa=2, tipo=int(r.choice(7, p=(0.16, 0.26, 0.12, 0.18, 0.04, 0.20, 0.04))), tono=r.normal(0, 0.05),
                   grande=m, caso=r.random(), verso=r.random() * 6.283)
            g = r.random() * 6.283; dove = (x + math.cos(g) * m * 1.7, y + math.sin(g) * m * 1.7); m *= r.uniform(0.45, 0.75)
    # poi i sassi, dal più grosso al più piccolo: i piccoli finiscono negli spazi fra i grossi. Nessuno più lungo di una mano: quelli grandi
    # come piatti, chiari e soli sulla cenere delle Vestigia, sembravano gocce di vernice
    for quanti, da, a, sotto in ((170, 0.040, 0.066, 0.20), (1000, 0.024, 0.042, 0.14), (3200, 0.012, 0.024, 0.06), (5600, 0.005, 0.012, 0.0)):
        for _ in range(quanti):
            m = (da + (a - da) * r.random() ** 1.5) * PT
            dove = libero(T, r, m, sopra=0.06 if a < 0.05 else 0.0)
            if dove is None:
                continue
            x, y = dove
            forma, largo = ciottolo(r, m, dune[int(y), int(x)] - m * r.uniform(sotto - 0.16, sotto + 0.16))
            T.posa(x, y, largo, forma, tipo=int(r.choice(7, p=(0.24, 0.21, 0.17, 0.13, 0.07, 0.11, 0.07))), tono=r.normal(0, 0.07), grande=m,
                   caso=r.random(), verso=r.random() * 6.283)
    T.chiudi()
    # la sabbia si è ammucchiata attorno ai sassi: un colletto morbido che ne copre il piede (solo l'orlo: se sale anche in mezzo, dei sassi più
    # sepolti resta un anello)
    orlo = sfoca((T.di('grande', 0.0) > 9).astype(np.float32), 5); colletto = dune + 12.0 * orlo * (1 - orlo)
    coperto = colletto > T.z
    T.z = np.where(coperto, colletto, T.z); T.n = np.where(coperto, 0, T.n)
    px, py = pendii(colletto); f = T.n == 0
    T.gx[f], T.gy[f] = px[f], py[f]
    # le fessure di brace: un reticolo minuto che si vede solo su pochi sassi scuri
    qx, qy = np.arange(TELA, dtype=np.float32)[None, :], np.arange(TELA, dtype=np.float32)[:, None]
    _, bordo, _, _, _ = reticolo(104, 104, 1705, qx + 6 * nube(12, 60, 1706), qy + 6 * nube(12, 60, 1707))
    punti = []
    for _ in range(17):                                                   # e tizzoni minuti sparsi a gruppetti fra i sassi
        gx, gy = r.random(2) * TELA
        for _ in range(int(r.integers(2, 7))):
            punti.append((gx + r.normal(0, 34), gy + r.normal(0, 34), 2.6 + 4.2 * r.random() ** 2, r.uniform(0.6, 1.0)))
    return T, ombra(T.z, 60, 2.0), incavo(T.z, (3, 9, 26)), bordo, nube(60, 500, 1708, 0.1), nube(8, 30, 1709), lucine(punti)


def ghiaia(notte):
    """Ghiaia del deserto: sassi tondeggianti lucidati dal vento, di ogni misura, mezzi sepolti nella sabbia che li fascia."""
    T, om, inc, bordo, grana, lento, tizzoni = _forme_ghiaia()
    pietre, sab = (PIETRE_NOTTE, SABBIA_G_NOTTE) if notte else (PIETRE_GIORNO, SABBIA_G_GIORNO)
    # la luce viene più dall'alto che negli altri riquadri: chi guarda dalla parte opposta la vede salire dal basso, e i sassi scuri coll'ombra
    # tutta da un lato parevano buchi. Il volume lo danno la cima più chiara, l'orlo più scuro e l'ombra di contatto tutt'attorno
    lu = lume(T.gx * 0.60, T.gy * 0.60)
    f = T.n == 0
    c = rampa(0.56 + 0.42 * (lu - 1) - 0.20 * om - 0.52 * inc + 0.05 * grana + 0.04 * lento, sab)
    verso, grande, caso = T.di('verso'), T.di('grande', 0.0), T.di('caso', 1.0)
    vene = np.sin((T.u * np.cos(verso) + T.v * np.sin(verso)) * 8 + 1.5 * lento + caso * 40)          # venature su un sasso su tre
    cima = scala(np.hypot(T.u, T.v), 1.0, 0.25)
    ts = 0.40 + 0.54 * (lu - 1) - 0.20 * om - 0.26 * inc + 0.17 * cima + T.di('tono') + 0.045 * grana + 0.06 * vene * (caso < 0.33) * (grande > 9)
    ts = ts + 0.34 * lucido(T.gx, T.gy, 24) * (grande > 6)
    c = np.where(f[..., None], c, rampe(ts, T.di('tipo', 0).astype(int), pietre))
    # la polvere: un velo di sabbia al piede dei sassi più sepolti, e a chiazze sulle lastrine
    c = vela(c, sab[2], 0.40 * scala(sfoca(f.astype(np.float32), 3), 0.3, 0.8) * ~f)
    c = vela(c, sab[2], (T.di('cosa', 0) == 2) * (0.22 + 0.45 * scala(nube(14, 70, 1712, 0.5), 0.1, 1.3)) * np.clip(lu, 0, 1))
    luce = scala(bordo, 0.085, 0.0) * scala(lento, -0.6, 0.6) * (~f) * (grande > 13) * (T.di('tipo', 0) < 2) * (caso < 0.10)
    luce = luce * scala(1 - np.hypot(T.u, T.v), 0.03, 0.4)
    c = vela(c, pietre[0][0], luce * 0.8)
    accesi = ()
    if notte:
        alone = np.clip(sfoca(luce, 4) * 0.9 * ~f + sfoca(tizzoni, 10) * 1.9, 0, 0.85); vivi = np.maximum(scala(luce, 0.2, 0.75), tizzoni)
        accesi = [(alone, (0.56, 0.06, 0.13)), (vivi, (1.0, 0.36, 0.15)), (scala(np.maximum(luce, tizzoni * 0.96), 0.80, 1.0) * 0.6, (1.0, 0.50, 0.18))]
    return finisci(c, T.z, (0.322, 0.296, 0.366) if notte else (0.53, 0.325, 0.20), (0.50, 0.17), accesi, fino=7)


MATERIALI = ((muschio, _forme_muschio), (foglie_bambu, _forme_foglie), (fango, _forme_fango), (roccia_muschiosa, _forme_roccia_muschiosa),
             (sabbia_rossa, _forme_sabbia), (arenaria, _forme_arenaria), (argilla, _forme_argilla), (ghiaia, _forme_ghiaia))


def riquadri(ore, quali=range(8)):
    """I riquadri chiesti per ogni ora di `ore` (False il giorno, True la notte): [[(colore, altezza), …], …]. Le forme di un materiale servono
    a tutte e due le ore e poi si buttano: tenute tutte e otto fino alla fine prendevano quasi quattro giga."""
    out = [[] for _ in ore]
    for k in quali:
        pittore, forme = MATERIALI[k]
        for fatti, notte in zip(out, ore):
            fatti.append(tuple(v.astype(np.float32) for v in pittore(notte)))
        forme.cache_clear()
    return out
