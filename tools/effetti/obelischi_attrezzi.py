"""Gli attrezzi degli obelischi (obelischi.py): pietra sbozzata, scheggiata e a gradini; le rotture; funi, catene, stoffe e ciotole; i cristalli del nucleo.
Le formule rendono la distanza dalla superficie, in metri; quello che non si scolpisce rende una forma già fatta: punti, normali, colori, facce, UV, UV2."""
import itertools, os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from scolpisci import V, catena, curva, ellissoide, fondi, giro, scatola, togli  # noqa: E402, F401
from statue import liscio  # noqa: E402
import scolpisci  # noqa: E402
from oggetti import _verso  # noqa: E402
from rada import scolpisci_fine  # noqa: E402
from spacca import posa, quota, unisci6  # noqa: E402, F401


def capsula(p, a, b, ra, rb, schiaccia=None):
    return scolpisci.capsula(p, V(*a), V(*b), ra, rb, schiaccia)


def solo(p, dove, f, altrove):
    """La formula f soltanto nei punti `dove` (è il conto che costa); gli altri valgono `altrove`, che dev'essere meno della distanza vera."""
    d = np.array(np.broadcast_to(altrove, len(p)), float)
    if dove.any():
        d[dove] = f(p[dove])
    return d


_L = 64
_N = np.random.default_rng(5).random((_L, _L, _L)).astype(np.float32); _N = np.pad(_N, ((0, 1),) * 3, mode="wrap").ravel(); _LN = _L + 1
_H = np.random.default_rng(12).random((3, _L, _L, _L)).astype(np.float32); _H = np.stack([np.pad(h, 1, mode="wrap").ravel() for h in _H]); _LH = _L + 2


def rumore(p, f, seme=0):
    """Rumore liscio fra 0 e 1 (come quello di statue.py, ma coi casi già pronti in una tabella: tre volte più svelto)."""
    q = p * f + V(17.31, 5.77, 11.13) * (seme % 97 + 1); i = np.floor(q); u = (q - i).astype(np.float32); u = u * u * (3 - 2 * u); i = i.astype(np.int64) & (_L - 1); k = (i[:, 0] * _LN + i[:, 1]) * _LN + i[:, 2]; a, b, c = u.T
    r = [_N[k + o] for o in (0, 1, _LN, _LN + 1, _LN * _LN, _LN * _LN + 1, _LN * _LN + _LN, _LN * _LN + _LN + 1)]; r = [r[j] + c * (r[j + 1] - r[j]) for j in (0, 2, 4, 6)]; x = r[0] + b * (r[1] - r[0]); y = r[2] + b * (r[3] - r[2])
    return (x + a * (y - x)).astype(float)


def scheggiata(p, misure, seme, conca=0.5, inclina=0.0):
    """Pietra lavorata a colpi: tante conche di scheggia, una accanto all'altra, che si toccano su spigoli vivi. Rende quanto scavare (0 sugli spigoli, 1 in fondo alle conche),
    in più `inclina`: ogni scheggia ha il suo piano storto."""
    q = p / np.asarray(misure, float) + V(7.3, 3.1, 12.7) * (seme % 89); i = np.floor(q); fx, fy, fz = (q - i).astype(np.float32).T; i = (i.astype(np.int64) & (_L - 1)) + 1; k = (i[:, 0] * _LH + i[:, 1]) * _LH + i[:, 2]
    uno = np.full(len(p), 9.0, np.float32); due = uno.copy(); piega = np.zeros(len(p), np.float32)
    for dx in (0, -1, 1):
        for dy in (0, -1, 1):
            for dz in (0, -1, 1):
                j = k + (dx * _LH + dy) * _LH + dz; hx, hy, hz = _H[0][j], _H[1][j], _H[2][j]; wx = fx - hx * 0.76 - (dx + 0.12); wy = fy - hy * 0.76 - (dy + 0.12); wz = fz - hz * 0.76 - (dz + 0.12); d = wx * wx + wy * wy + wz * wz
                if inclina:
                    np.copyto(piega, wx * (hy - 0.5) + wy * (hz - 0.5) + wz * (hx - 0.5), where=d < uno)
                due = np.minimum(due, np.maximum(uno, d)); uno = np.minimum(uno, d)
    return liscio(0.0, conca, (np.sqrt(due) - np.sqrt(uno)).astype(float)) + inclina * piega


def gradini(v, netto=0.10):
    """Come arrotondare in giù, ma lo scalino è una rampa corta: la mesh lo può seguire."""
    i = np.floor(v); return i + liscio(1 - netto, 1.0, v - i)


def lungo(y, quote, valori):
    """Un valore che cambia con l'altezza, liscio fra un punto e l'altro."""
    q = np.asarray(quote, float); v = np.asarray(valori, float); i = np.clip(np.searchsorted(q, y) - 1, 0, len(q) - 2)
    t = np.clip((y - q[i]) / (q[i + 1] - q[i]), 0, 1); m = np.gradient(v, q); h = q[i + 1] - q[i]
    return (2 * t ** 3 - 3 * t ** 2 + 1) * v[i] + (t ** 3 - 2 * t ** 2 + t) * h * m[i] + (-2 * t ** 3 + 3 * t ** 2) * v[i + 1] + (t ** 3 - t ** 2) * h * m[i + 1]


def sbozzata(p, asse, seme, lati=7, mosso=0.10, scalini=0.05, tondo=0.035, gira=0.0):
    """Una pietra ritta spaccata a mano: tante facce lunghe quasi a piombo, ognuna col suo andare, che ogni tanto fanno uno scalino dove è saltata una lastra.
    `asse(y)`: il centro (x, z) e le mezze misure (x, z) a quell'altezza."""
    x, y, z = p.T; cx, cz, rx, rz = asse(y); caso = np.random.default_rng(seme); d = None; nullo = y * 0
    for k in range(lati):
        g = gira + 2 * np.pi * (k + caso.uniform(-0.24, 0.24)) / lati; s, c = np.sin(g), np.cos(g); r = np.hypot(rx * s, rz * c)
        onda = rumore(np.stack([nullo, y * 0.75, nullo], 1), 1.0, seme * 7 + k) - 0.5
        salto = gradini(rumore(np.stack([(x * c - z * s) * 0.5, y * 0.85 + 0.18 * (x * c - z * s), nullo], 1), 1.0, seme * 7 + k + 30) * 4.0, 0.16) / 3.0 - 0.5
        piano = (x - cx) * s + (z - cz) * c - r * (0.955 + mosso * onda) + scalini * salto
        d = piano if d is None else -fondi(-d, -piano, tondo)
    return d * 0.96


def ciuffi(u, v, largo, alto, seme, sopra=1.6, solchi=26.0):
    """Pelo scolpito a ciocche, file che si coprono come tegole: `v` va dalla radice alla punta. Rende quanto sporge (0-1)."""
    h = np.zeros(len(u)); r0 = np.floor(v / alto)
    for dr in (-1, 0):
        r = r0 + dr; t = v / alto - r; off = 0.5 * (r % 2); c0 = np.floor(u / largo - off)
        for dc in (0, 1, -1):
            c = c0 + dc; n = (r * 157.31 + c * 71.17 + seme * 13.7); a = np.modf(np.abs(np.sin(n) * 43758.5453))[0]; b = np.modf(np.abs(np.sin(n * 1.7 + 3.0) * 24634.6345))[0]
            lunga = sopra * (0.74 + 0.40 * a); q = u / largo - off - c - 0.5 - (b - 0.5) * 0.45 * t ** 1.5
            mezza = 0.66 * np.clip(1 - (np.clip(t, 0, 9) / lunga) ** 1.7, 0, 1) ** 0.85; orlo = liscio(1.0, 0.72, np.abs(q) / np.maximum(mezza, 1e-3)) * (t < lunga) * liscio(0.0, 0.45, t)
            h = np.maximum(h, orlo * ((0.30 + 0.70 * t / sopra) * (1 - 0.40 * (np.abs(q) / np.maximum(mezza, 1e-3)) ** 2) + 0.07 * np.cos(q * solchi + a * 6) * liscio(0, 0.4, t)))
    return h


def sezione(q, su, giu, lato, m=2.6):
    """Una forma lunga data a fette: q = (di lato, su, lungo); `su`, `giu`, `lato`: quanto è alta, bassa e larga lì. m: 2 ovale, di più squadrata."""
    a = np.maximum(lato, 1e-3); b = np.where(q[:, 1] > 0, np.maximum(su, 1e-3), np.maximum(giu, 1e-3)); u = np.abs(q[:, 0]) / a + 1e-4; v = np.abs(q[:, 1]) / b + 1e-4
    k = (u ** m + v ** m) ** (1 / m); return (k - 1) / np.maximum(np.hypot(u ** (m - 1) / a, v ** (m - 1) / b) * k ** (1 - m), 0.5)


def massi(p, seme, dentro, fuori, quanti=4, alto=0.50, zolle=4):
    """La roccia di sotto, che la pietra ha spaccato venendo su: pochi massi grossi, ognuno storto per conto suo e coi vuoti in mezzo, e qualche zolla ribaltata."""
    def qui(p):
        caso = np.random.default_rng(seme); d = None; scaglie = scheggiata(p @ giro(1, 20), (0.42, 0.34, 0.42), seme, 0.45, 0.7)
        for k in range(quanti + zolle):
            masso = k < quanti; j, n = (k, quanti) if masso else (k - quanti + 0.5, zolle); g = 2 * np.pi * (j + caso.uniform(-0.20, 0.20)) / n + 0.3; u = V(np.sin(g), 0, np.cos(g)); grande = caso.uniform(0.80, 1.22)
            mezzo = V(0.62, alto * 1.15, 0.40) * grande if masso else V(0.27, 0.10, 0.30) * grande
            R = giro(1, np.degrees(g)) @ giro(0, caso.uniform(8, 30) if masso else caso.uniform(20, 65)) @ giro(2, caso.uniform(-17, 17)) @ giro(1, caso.uniform(-18, 18)); c = u * (fuori - (0.34 if masso else 0.20) + caso.uniform(-0.07, 0.07)) + V(0, caso.uniform(-0.30, -0.10) * grande if masso else 0.02, 0)
            w = (p - c) @ R; q = np.abs(w) - mezzo; b = np.maximum(np.maximum(q[:, 0], q[:, 1]), q[:, 2])
            for _ in range(7 if masso else 3):
                v = _verso(caso.uniform(-1, 1, 3) * V(1, 0.8, 1)); b = -fondi(-b, -(w @ v - (np.abs(v) * mezzo).sum() * caso.uniform(0.60, 0.80)), 0.03)
            b = b + (0.055 * scaglie if masso else 0) - 0.02; d = b if d is None else np.minimum(d, b)
        return d + 0.07 * (rumore(p, 2.3, seme + 61) - 0.5) + 0.022 * (rumore(p, 11.0, seme + 62) - 0.5)
    return solo(p, p[:, 1] < 1.15, qui, np.maximum(p[:, 1] - 1.0, 0.1))


def blocco(p, c, mezzo, M, seme, colpi=6, taglia=(0.62, 0.86)):
    """Un masso solo, tagliato a facce piane: la scatola `mezzo` (girata di M) a cui si tolgono gli angoli."""
    caso = np.random.default_rng(seme); w = (p - V(*c)) @ np.asarray(M); m = V(*mezzo); q = np.abs(w) - m; b = np.maximum(np.maximum(q[:, 0], q[:, 1]), q[:, 2])
    for _ in range(colpi):
        v = _verso(caso.uniform(-1, 1, 3) * V(1, 0.9, 1)); b = np.maximum(b, w @ v - (np.abs(v) * m).sum() * caso.uniform(*taglia))
    return b


def materie(d, *altre):
    """Il più vicino vince: `altre` = (distanza, nome) di quello che non è la pietra: "rupe" la roccia di sotto, "gemma" il bavaglio, "coccio" le due insieme (terracotta, funghi).
    Rende la coppia che vuole lo scultore di mesh."""
    m = {"gemma": np.zeros(len(d)), "rupe": np.zeros(len(d)), "resta": np.ones(len(d))}
    for q, nome in altre:
        qui = (q < d).astype(float); d = np.minimum(d, q)
        for k in m:
            m[k] = m[k] * (1 - qui) + (qui if k == nome or (nome == "coccio" and k != "resta") else 0)
    return d, m


def braccio(p, go, po, dita_, dorso, k, rotte=(), pollice=None):
    """Un braccio ritto, la manica larga e la mano aperta: gomito, polso, dove vanno le dita, da che parte guarda il dorso, quanto è grande. `rotte`: (dito, dove si spezza); `pollice`: dove
    si spezza il pollice."""
    from rovine import _mano
    go, po = V(*go), V(*po); X = _verso(V(*dita_)); Z = _verso(V(*dorso) - X * (V(*dorso) @ X)); M = np.stack([X, np.cross(Z, X), Z], 1); c = po + X * 0.46 * k
    def qui(q):
        h = np.clip((q - go) @ (po - go) / ((po - go) @ (po - go)), 0, 1); b = capsula(q, go, po, 0.40 * k, 0.25 * k); asse = (po - go) / np.linalg.norm(po - go); lato = _verso(V(asse[2], 0, -asse[0]) + V(1e-3, 0, 0)); sotto = np.cross(lato, asse); o = q - go - ((q - go) @ asse)[:, None] * asse; g = np.arctan2(o @ lato, o @ sotto); cade = 0.5 - 0.5 * np.cos(g) if asse[1] < 0.97 else 0.5 + 0.35 * np.sin(g * 2)
        l = np.linalg.norm(po - go); e = (q - go) @ asse; orlo = l * 0.60 - 0.34 * k * cade - 0.10 * k * np.cos(g * 4 + 1); s = np.clip((e + 0.3 * k) / (l * 0.6 + 0.3 * k), 0, 1); R = k * (0.50 + 0.34 * s ** 1.6 + 0.055 * np.cos(g * 7 + 1.5 * s) * (0.4 + s)); manica = np.maximum((np.linalg.norm(o, axis=1) - R) * 0.86, np.maximum(e - orlo, -e - 0.45 * k))
        w = (q - c) @ M; mano = _mano(w, k, rotte); mano = mano if pollice is None else np.maximum(mano, w[:, 1] - pollice * k + 0.05 * k * (rumore(q, 14.0, 5) - 0.5)); return np.minimum(fondi(b, mano, 0.05 * k), np.maximum(manica, -np.maximum(np.linalg.norm(o, axis=1) - R + 0.115 * k, orlo - 0.40 * k - e)))
    m = (go + c) / 2 + X * 0.2; largo = np.linalg.norm(go - c) / 2 + 1.35 * k; l = np.linalg.norm(p - m, axis=1); return solo(p, l < largo + 0.15, qui, np.maximum(l - largo, 0.12))


# ------------------------------------------------------------------ le rotture
def conca(centro, verso, mezzo_u, mezzo_h, fondo, seme, pendio=1.5, gira=0.0, mosso=0.11, storto=None, sotto=None):
    """Il lastrone che si stacca: tutto quello che sta in una conca aperta verso fuori (`verso`), larga e alta due volte i suoi mezzi, coi fianchi svasati come nelle scaglie vere. `sotto`: la svasatura
    dalla parte di sotto, se dev'essere un'altra (più grande = più dritta)."""
    v = _verso(V(*verso)); a = _verso(np.cross(V(0, 1, 0), v)); b = np.cross(v, a); g = np.radians(gira); a, b = a * np.cos(g) + b * np.sin(g), b * np.cos(g) - a * np.sin(g); c = V(*centro); k = 1 / np.hypot(1, pendio)
    def s(p):
        p = p if storto is None else p @ storto; w = p - c; eu = np.abs(w @ a) - mezzo_u; hh = w @ b; eh = np.abs(hh) - mezzo_h; eh = eh if sotto is None else eh * np.where(hh < 0, sotto / pendio, 1.0); e = np.maximum(fondi(-eu, -eh, 0.10) * -1, 0)
        return (w @ v + fondo - pendio * e) * k + mosso * (rumore(p, 2.4, seme) - 0.5) + 0.45 * mosso * (rumore(p, 6.5, seme + 1) - 0.5) + 0.25 * mosso * (scheggiata(p, (0.22, 0.22, 0.22), seme, 0.5) - 0.5)
    return s, (v if storto is None else storto @ v)


def piano_rotto(centro, verso, seme, mosso=0.16, storto=None):
    """Tutto quello che sta oltre un piano spaccato male: la cima, una punta."""
    v = _verso(V(*verso)); c = V(*centro)
    def s(p):
        p = p if storto is None else p @ storto
        return (p - c) @ v + mosso * (rumore(p, 1.9, seme) - 0.5) + 0.55 * mosso * (rumore(p, 5.0, seme + 1) - 0.5) + 0.30 * mosso * (scheggiata(p, (0.20, 0.20, 0.20), seme, 0.5) - 0.5)
    return s, (v if storto is None else storto @ v)


def limita(taglio, dentro):
    """La stessa rottura, ma soltanto dove `dentro(p)` è positiva: una canna sola, una fetta sola."""
    s, v = taglio[:2]; return (lambda p: np.minimum(s(p), dentro(p))), v, (taglio[2] if len(taglio) > 2 else s)


# ------------------------------------------------------------------ le cose che non si scolpiscono: funi, ciotole
# Di che cosa sono fatte lo dice UV.x: da zero in su il bavaglio (fune, ferro, oro); -1 … -1,4 stoffa (e quanto si è di traverso); -2,t la sabbia che cola, che smette alla rottura t;
# -3 uno specchio; -4 la fetta che non c'è
def chiudi(P, F, luce, orlo, uv, f=None, quanto=0.10):
    """Da punti e facce a una forma del secondo materiale (G = 0), con l'ombra di chi le sta sotto."""
    n0 = np.zeros((len(P), 3)); u = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); [np.add.at(n0, F[:, k], u) for k in range(3)]; N = n0 / np.maximum(np.linalg.norm(n0, axis=1), 1e-9)[:, None]
    if f is not None:
        luce = luce * (0.22 + 0.78 * np.clip(f(P + N * quanto)[0] / quanto, 0, 1))
    return P, N, np.stack([luce, np.zeros(len(P)), orlo, np.ones(len(P))], 1), F, uv


def distendi(punti, passo):
    """Gli stessi punti, a passi uguali lungo la strada, con una curva liscia."""
    q = np.asarray(punti, float); t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); n = max(3, int(round(t[-1] / passo)) + 1); u = np.linspace(0, t[-1], n)
    m = np.gradient(q, t, axis=0); i = np.clip(np.searchsorted(t, u) - 1, 0, len(t) - 2); h = (t[i + 1] - t[i])[:, None]; w = ((u - t[i]) / (t[i + 1] - t[i]))[:, None]
    return (2 * w ** 3 - 3 * w ** 2 + 1) * q[i] + (w ** 3 - 2 * w ** 2 + w) * h * m[i] + (3 * w ** 2 - 2 * w ** 3) * q[i + 1] + (w ** 3 - w ** 2) * h * m[i + 1], u


_anelli_dati = itertools.count(1, 1000)


def corda(punti, r, passo=0.12, f=None, trefoli=3, grossa=None):
    """Una fune di tre trefoli ritorti che segue i punti: il solco fra un trefolo e l'altro è vero. UV = (trefolo, metri). `grossa(t)`: quanto è spessa lungo la strada (0-1).
    UV2.x = il numero dell'anello: quando cade, ogni anello scende per conto suo su quello che trova sotto (`adagia`)."""
    Q, u = distendi(punti, passo); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; a = np.cross(T[0], V(0.3, 1, 0.2)); a /= np.linalg.norm(a); A = [a]
    for k in range(1, len(Q)):
        a = A[-1] - T[k] * (A[-1] @ T[k]); A.append(a / np.linalg.norm(a))
    A = np.array(A); B = np.cross(T, A); ang = np.concatenate([np.array([0, 38, 82]) * (3 / trefoli) + 360 / trefoli * k for k in range(trefoli)]); ra = np.tile([0.60, 1.0, 1.0], trefoli); m = len(ang); fase = u * 0.50 / r
    g = np.radians(ang)[None] + fase[:, None]; t = u / u[-1]; gr = np.ones(len(u)) if grossa is None else grossa(t); gr = gr * np.where((np.arange(len(u)) == 0) | (np.arange(len(u)) == len(u) - 1), 0.55, 1.0); R_ = (r * gr)[:, None] * ra[None]
    P = (Q[:, None] + (np.cos(g) * R_)[..., None] * A[:, None] + (np.sin(g) * R_)[..., None] * B[:, None]).reshape(-1, 3); i = np.arange(len(u) - 1)[:, None] * m + np.arange(m)[None]; j = np.arange(len(u) - 1)[:, None] * m + (np.arange(m)[None] + 1) % m
    F = np.concatenate([np.stack([i, j, i + m], -1).reshape(-1, 3), np.stack([j, j + m, i + m], -1).reshape(-1, 3)]); capi = len(P); P = np.concatenate([P, Q[:1] - T[:1] * r * 0.3 * gr[0], Q[-1:] + T[-1:] * r * 0.3 * gr[-1]]); k = np.arange(m); z = (len(u) - 1) * m
    F = np.concatenate([F, np.stack([(k + 1) % m, k, np.full(m, capi)], 1), np.stack([z + k, z + (k + 1) % m, np.full(m, capi + 1)], 1)])
    luce = np.concatenate([np.tile(np.tile([0.22, 0.95, 0.95], trefoli), len(u)), [0.6, 0.6]]); orlo = np.concatenate([np.tile(np.tile([0.0, 0.6, 0.6], trefoli), len(u)), [0.6, 0.6]]); uv = np.stack([np.concatenate([np.tile(np.repeat(np.arange(trefoli), 3) + np.tile([0.0, 0.33, 0.67], trefoli), len(u)), [0, 0]]), np.concatenate([np.repeat(u, m), [0, u[-1]]])], 1)
    v = P[F]; verso = (np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]) * (v.mean(1) - Q[np.clip(np.concatenate([np.repeat(np.arange(len(u) - 1), m)] * 2 + [np.zeros(m, int), np.full(m, len(u) - 1)]), 0, len(u) - 1)])).sum(1); F = np.where((verso > 0)[:, None], F, F[:, ::-1])
    n = len(u); da = next(_anelli_dati); return chiudi(P, F, luce, orlo, uv, f) + (np.stack([da + np.concatenate([np.repeat(np.arange(n), m), [0, n - 1]]), np.zeros(len(P))], 1).astype(float),)


def sfilacci(punto, verso, quanti, lungo, seme, apre=0.8, r=0.016, cade=0.7):
    """I fili di una fune consumata: escono da un punto, si aprono a ventaglio attorno a `verso` e ricadono."""
    caso = np.random.default_rng(seme); v = _verso(V(*verso)); a = _verso(np.cross(v, V(0.31, 0.17, 0.94))); b = np.cross(v, a); fili = []
    for k in range(quanti):
        g = 2 * np.pi * (k + caso.uniform(-0.3, 0.3)) / quanti; l = lungo * caso.uniform(0.5, 1.0); u = a * np.cos(g) + b * np.sin(g); d = _verso(v + u * apre * caso.uniform(0.4, 1.1)); p = V(*punto) + u * r * 2.2; q = [p - v * 0.05, p]
        for i in range(3):
            q.append(q[-1] + d * l / 3); d = _verso(d + V(0, -cade * caso.uniform(0.6, 1.3), 0) + u * caso.uniform(-0.3, 0.3))
        fili.append(corda(q, r, l / 3, None, 1, lambda t: 1 - 0.6 * t))
    return unisci6(*fili)


def verso_y(v, gira=0.0):
    """La matrice che porta l'asse y su v (le colonne: di lato, v, di fronte)."""
    v = _verso(V(*v)); a = _verso(np.cross(v, V(0.31, 0.17, 0.94))); b = np.cross(a, v); g = np.radians(gira); return np.stack([a * np.cos(g) + b * np.sin(g), v, b * np.cos(g) - a * np.sin(g)], 1)


def pende(a, b, freccia, quanti=9, passa=()):
    """I punti di una catena (o di un cordone) appesa fra a e b, che scende di `freccia` in mezzo. `passa`: (t, x, z) dove invece deve girare al largo."""
    t = np.linspace(0, 1, quanti)[:, None]; p = V(*a) + (V(*b) - V(*a)) * t; p[:, 1] -= freccia * (4 * t * (1 - t))[:, 0]
    for q, x, z in passa:
        k = np.exp(-((t[:, 0] - q) / 0.22) ** 2); m = V(*a) + (V(*b) - V(*a)) * q; p[:, 0] += k * (x - m[0]); p[:, 2] += k * (z - m[2])
    return p


def catena_vera(punti, R=0.070, r=0.019, f=None, seme=0, giri=8, lati=4):
    """Una catena di anelli veri, uno dentro l'altro: ognuno è ovale e girato di un quarto rispetto a quello prima. UV = (0, metri); UV2.x = il numero dell'anello (`adagia`)."""
    passo = 2 * (1.5 * R - r) * 0.94; Q, u = distendi(punti, passo); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; a = np.cross(T[0], V(0.3, 1, 0.2)); a /= np.linalg.norm(a); A = [a]; caso = np.random.default_rng(seme)
    for k in range(1, len(Q)):
        a = A[-1] - T[k] * (A[-1] @ T[k]); A.append(a / np.linalg.norm(a))
    A = np.array(A); B = np.cross(T, A); n = len(Q); g = np.radians(np.arange(n) % 2 * 90 + caso.uniform(-14, 14, n))[:, None]; X = A * np.cos(g) + B * np.sin(g); Y = np.cross(T, X)
    t = 2 * np.pi * np.arange(giri) / giri; s = 2 * np.pi * (np.arange(lati) + 0.5) / lati; ct, st = np.cos(t), np.sin(t); no = np.stack([ct * 0.92, st * 1.5], 1); no /= np.linalg.norm(no, axis=1)[:, None]
    lungo_ = (1.5 * R * ct)[:, None] + r * no[:, :1] * np.cos(s); largo = (0.92 * R * st)[:, None] + r * no[:, 1:] * np.cos(s); alto = np.broadcast_to(r * np.sin(s), (giri, lati))
    P = (Q[:, None, None] + lungo_[None, ..., None] * T[:, None, None] + largo[None, ..., None] * X[:, None, None] + alto[None, ..., None] * Y[:, None, None]).reshape(-1, 3); i, j = np.meshgrid(np.arange(giri), np.arange(lati), indexing="ij"); q = lambda i, j: (i % giri * lati + j % lati).ravel()
    F = np.concatenate([np.stack([q(i, j), q(i + 1, j), q(i, j + 1)], 1), np.stack([q(i, j + 1), q(i + 1, j), q(i + 1, j + 1)], 1)]); F = (F[None] + (np.arange(n) * giri * lati)[:, None, None]).reshape(-1, 3); centro = np.repeat(Q, 2 * giri * lati, 0)
    c = (Q[:, None] + (1.5 * R * ct)[None, :, None] * T[:, None] + (0.92 * R * st)[None, :, None] * X[:, None]).reshape(-1, 3); c = np.repeat(c, lati, 0); v = P[F]; verso = (np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]) * (v.mean(1) - c[F].mean(1))).sum(1); F = np.where((verso > 0)[:, None], F, F[:, ::-1]); m = giri * lati; del centro
    return chiudi(P, F, np.tile(np.repeat(0.70 + 0.30 * np.abs(st), lati), n), np.full(len(P), 0.35), np.stack([np.zeros(len(P)), np.repeat(u, m)], 1), f) + (np.stack([next(_anelli_dati) + np.repeat(np.arange(n), m), np.zeros(len(P))], 1).astype(float),)


def lancia_ferro(coda, punta, r=0.030, lati=7, f=None, lama=0.62):
    """Una lancia tutta di ferro: il puntale, due nodi, l'asta e la lama larga e piatta. `coda`, `punta`: i due capi."""
    a, b = V(*coda), V(*punta); l = np.linalg.norm(b - a); M = verso_y(b - a); asta = tornito([(0.0, 0.0), (r * 0.8, 0.02), (r * 1.7, 0.10), (r * 1.7, 0.16), (r, 0.22), (r * 0.95, l * 0.42), (r * 1.55, l * 0.42 + 0.04), (r * 1.55, l * 0.42 + 0.11), (r * 0.95, l * 0.42 + 0.15), (r * 0.9, l - lama - 0.10), (r * 2.0, l - lama - 0.05), (r * 1.6, l - lama), (0.0, l - lama + 0.02)], lati, a, M, f)
    ferro = tornito([(0.0, l - lama - 0.02), (0.045, l - lama), (0.105, l - lama * 0.72), (0.080, l - lama * 0.35), (0.0, l)], 4, a, M @ np.diag([1.0, 1.0, 0.24]), f); return unisci6(asta, ferro)[:5]


def tocca(f, da, verso, fin=3.0, passo=0.02):
    """Dove un raggio che parte da `da` tocca la pelle di f (il primo punto dentro)."""
    v = _verso(V(*verso)); t = np.arange(0, fin, passo); q = V(*da) + t[:, None] * v; m = np.asarray(f(q)[0]) < 0; return q[m.argmax()] if m.any() else q[-1]


def nastro_duro(punti, fuori, largo, spesso, f=None, fine=1.0):
    """Una fascia di metallo piegata lungo i punti: le due facce, i fianchi smussati, i capi chiusi. `fuori`: da che parte guarda la faccia, punto per punto. `fine`: quanto si stringe ai capi.
    `largo`: un numero, o uno per punto."""
    Q = np.asarray(punti, float); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = np.asarray(fuori, float); N = N - T * (N * T).sum(1)[:, None]; N /= np.linalg.norm(N, axis=1)[:, None]; L = np.cross(N, T); n = len(Q); e = np.where((np.arange(n) == 0) | (np.arange(n) == n - 1), fine, 1.0)[:, None, None]
    c = np.array([(1, .4), (.80, 1), (-.80, 1), (-1, .4), (-1, -.4), (-.80, -1), (.80, -1), (1, -.4)]); la = np.broadcast_to(np.asarray(largo, float) / 2, n)[:, None, None]; P = (Q[:, None] + e * (la * c[None, :, :1] * L[:, None] + spesso / 2 * c[None, :, 1:] * N[:, None])).reshape(-1, 3); m = 8; i = np.arange(n - 1)[:, None] * m + np.arange(m)[None]; j = np.arange(n - 1)[:, None] * m + (np.arange(m)[None] + 1) % m
    F = np.concatenate([np.stack([i, j, i + m], -1).reshape(-1, 3), np.stack([j, j + m, i + m], -1).reshape(-1, 3)]); capi = len(P); P = np.concatenate([P, Q[:1], Q[-1:]]); k = np.arange(m); z = (n - 1) * m; F = np.concatenate([F, np.stack([(k + 1) % m, k, np.full(m, capi)], 1), np.stack([z + k, z + (k + 1) % m, np.full(m, capi + 1)], 1)])
    dentro = np.concatenate([np.repeat(Q[:-1] + Q[1:], m, 0) / 2] * 2 + [np.repeat(Q[:1] + T[:1] * 0.05, m, 0), np.repeat(Q[-1:] - T[-1:] * 0.05, m, 0)]); v = P[F]; verso = (np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]) * (v.mean(1) - dentro)).sum(1); F = np.where((verso > 0)[:, None], F, F[:, ::-1]); u = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(Q, axis=0), axis=1))])
    return chiudi(P, F, np.concatenate([np.tile([.9, 1, 1, .9, .5, .4, .4, .5], n), [.8, .8]]), np.concatenate([np.tile([.8, .5, .5, .8, .3, 0, 0, .3], n), [.5, .5]]), np.stack([np.zeros(len(P)), np.concatenate([np.repeat(u, m), [0, u[-1]]])], 1), f)


def benda(punti, fuori, largo, f=None, seme=0, grinze=0.035, spesso=0.020, passo=0.17):
    """Una striscia di stoffa a due facce, con le grinze per il lungo e l'orlo che non è mai dritto. UV = (-1 - 0,4 di traverso, metri)."""
    Q, u = distendi(punti, passo); N = distendi_versi(fuori, len(Q)); T = np.gradient(Q, axis=0); T /= np.linalg.norm(T, axis=1)[:, None]; N = N - T * (N * T).sum(1)[:, None]; N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]; L = np.cross(N, T); n = len(Q); v = np.linspace(-0.5, 0.5, 5); o = np.zeros
    w = largo * (0.86 + 0.34 * (rumore(np.stack([u * 1.3, o(n), o(n) + seme], 1), 1.0, seme) - 0.3)); storta = 0.10 * largo * (rumore(np.stack([u * 0.9, o(n) + 5, o(n) + seme], 1), 1.0, seme + 1) - 0.5) * 2
    U, W = np.meshgrid(u, v, indexing="ij"); piega = grinze * (rumore(np.stack([U.ravel() * 0.8, W.ravel() * 6.5, U.ravel() * 0 + seme], 1), 1.0, seme + 2) - 0.35).reshape(n, 5) * 2; riga = Q[:, None] + L[:, None] * (W * w[:, None] + storta[:, None])[..., None]
    su = riga + N[:, None] * (piega + spesso / 2)[..., None]; giu = riga + N[:, None] * (piega - spesso / 2)[..., None]; P = np.concatenate([su, giu[:, ::-1]], 1).reshape(-1, 3); m = 10; i = np.arange(n - 1)[:, None] * m + np.arange(m)[None]; j = np.arange(n - 1)[:, None] * m + (np.arange(m)[None] + 1) % m
    F = np.concatenate([np.stack([i, i + m, j], -1).reshape(-1, 3), np.stack([j, i + m, j + m], -1).reshape(-1, 3)]); capi = np.concatenate([np.array([(k, k + 1, 8 - k) for k in range(4)] + [(k, 8 - k, 9 - k) for k in range(4)]) + q for q in (0, (n - 1) * m)]); F = np.concatenate([F, capi])
    dentro = (np.concatenate([riga, riga[:, ::-1]], 1)).reshape(-1, 3); x = P[F]; verso = (np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0]) * (x.mean(1) - dentro[F].mean(1))).sum(1); lato = np.arange(len(F)) >= len(F) - 16; verso[lato] = (np.cross(x[lato][:, 1] - x[lato][:, 0], x[lato][:, 2] - x[lato][:, 0]) * np.where(np.arange(16)[:, None] < 8, -T[0], T[-1])).sum(1); F = np.where((verso > 0)[:, None], F, F[:, ::-1])
    luce = np.concatenate([0.72 + 5 * piega, 0.45 - 2 * piega[:, ::-1]], 1).ravel(); tv = np.concatenate([v, v[::-1]]) + 0.5; return chiudi(P, F, np.clip(luce, 0.2, 1), np.tile(np.where(np.abs(tv - 0.5) > 0.45, 0.7, 0.2), n), np.stack([-1 - 0.4 * np.tile(tv, n), np.repeat(u, m)], 1), f, 0.12)


def distendi_versi(v, n):
    """Tanti versi quanti ne servono, presi da quelli dati."""
    v = np.asarray(v, float); t = np.linspace(0, len(v) - 1, n); i = np.clip(t.astype(int), 0, len(v) - 2); w = (t - i)[:, None]; r = v[i] * (1 - w) + v[i + 1] * w; return r / np.maximum(np.linalg.norm(r, axis=1), 1e-9)[:, None]


def colata(da, a, largo0, largo1, tempo, seme=0):
    """La sabbia che cola: un velo che si apre cadendo. Si ferma alla rottura `tempo`."""
    n = 9; t = np.linspace(0, 1, n); Q = V(*da) + (V(*a) - V(*da)) * np.stack([t ** 0.55, t, t ** 0.55], 1); w = largo0 + (largo1 - largo0) * t ** 0.7; g = 2 * np.pi * np.arange(7) / 7; f = _verso((V(*a) - V(*da)) * V(1, 0, 1) + V(0, 0, 1e-4)); l = np.cross(V(0, 1, 0), f)
    P = (Q[:, None] + l * (np.cos(g)[None] * w[:, None])[..., None] + f * (np.sin(g)[None] * w[:, None] * 0.34)[..., None]).reshape(-1, 3); i = np.arange(n - 1)[:, None] * 7 + np.arange(7)[None]; j = np.arange(n - 1)[:, None] * 7 + (np.arange(7)[None] + 1) % 7; F = np.concatenate([np.stack([i, j, i + 7], -1).reshape(-1, 3), np.stack([j, j + 7, i + 7], -1).reshape(-1, 3)])
    x = P[F]; verso = (np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0]) * (x.mean(1) - np.repeat(Q, 7, 0)[F].mean(1))).sum(1); F = np.where((verso > 0)[:, None], F, F[:, ::-1]); return chiudi(P, F, np.ones(len(P)), np.zeros(len(P)), np.stack([np.full(len(P), -2 - tempo / 10), np.repeat(np.cumsum(np.concatenate([[0], np.linalg.norm(np.diff(Q, axis=0), axis=1)])), 7)], 1))


def adagia(p, anelli, suolo, giri=14):
    """Una fune (o una catena) caduta: di quanto deve scendere ancora ogni anello per posarsi su quello che ha sotto, senza pieghe secche. `p`: i punti già al loro posto."""
    chi, i = np.unique(anelli, return_inverse=True); n = np.bincount(i); c = np.stack([np.bincount(i, p[:, k]) / n for k in range(3)], 1); r = np.bincount(i, np.linalg.norm(p - c[i], axis=1)) / n
    terra = suolo(c) + r * 0.8; y = terra.copy(); vicini = np.diff(chi) == 1
    for _ in range(giri):                                                       # tesa quanto basta: scavalca i buchi stretti
        s = y.copy(); k = np.where(vicini[:-1] & vicini[1:])[0] + 1; s[k] = (y[k - 1] + y[k + 1]) / 2; y = np.maximum(terra, 0.5 * y + 0.5 * s)
    return (c[:, 1] - y)[i]


def attorno(f, dove, giri, passo=8.0, r=0.10, da=0.0, fuori=2.2, asse=None, liscia=3, affonda=0.35):
    """La strada di una fune stretta attorno alla formula f: per ogni angolo si cerca la pelle dall'esterno. `dove(g)`: quota (e scarto) all'angolo g, in giri. `asse`: (origine, matrice) dello
    spazio in cui si gira attorno a y (la testa ha il suo)."""
    o, M = asse if asse is not None else (V(0, 0, 0), np.eye(3)); g = np.arange(0, giri * 360 + passo * 0.5, passo); a = np.radians(g + da); y = np.array([dove(x / 360.0) for x in g]); verso = np.stack([np.sin(a), a * 0, np.cos(a)], 1); base = np.stack([a * 0, y, a * 0], 1)
    l = np.arange(fuori, 0.05, -0.02); q = (base[:, None] + verso[:, None] * l[None, :, None]).reshape(-1, 3) @ M.T + o; d = f(q)[0].reshape(len(a), -1) < 0; d[:, -1] = True; rr = l[d.argmax(1)]
    for _ in range(liscia):                                                   # tesa: non entra nei solchi
        rr = np.maximum(rr, (np.concatenate([rr[:1], rr[:-1]]) + np.concatenate([rr[1:], rr[-1:]])) / 2)
    return (base + verso * (rr + r * (1 - affonda))[:, None]) @ M.T + o, verso @ M.T


def tornito(profilo, lati=16, dove=(0, 0, 0), gira=None, f=None):
    """Ciotole e vasetti: il profilo (raggio, quota) girato attorno all'asse. Le quote partono da fuori, sotto, e finiscono dentro."""
    pr = np.asarray(profilo, float); g = 2 * np.pi * np.arange(lati) / lati; P = np.stack([pr[:, :1] * np.sin(g), np.repeat(pr[:, 1:2], lati, 1), pr[:, :1] * np.cos(g)], -1).reshape(-1, 3); i = np.arange(len(pr) - 1)[:, None] * lati + np.arange(lati)[None]; j = np.arange(len(pr) - 1)[:, None] * lati + (np.arange(lati)[None] + 1) % lati
    F = np.concatenate([np.stack([i, j, i + lati], -1).reshape(-1, 3), np.stack([j, j + lati, i + lati], -1).reshape(-1, 3)]); F = F[(np.linalg.norm(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), axis=1) > 1e-9)]; t = np.repeat(np.linspace(0, 1, len(pr)), lati); alto = pr[:, 1].max(); dentro = np.repeat(np.arange(len(pr)) > pr[:, 1].argmax(), lati)
    luce = np.where(dentro, 0.35 + 0.6 * P[:, 1] / alto, 0.55 + 0.45 * np.clip(P[:, 1] / alto, 0, 1)); P = P if gira is None else P @ np.asarray(gira).T; P = P + V(*dove)
    return chiudi(P, F, luce, np.repeat((pr[:, 1] > alto * 0.95).astype(float), lati), np.stack([np.tile(np.arange(lati) / lati * 3, len(pr)), t], 1), f)


# ------------------------------------------------------------------ il nucleo
def _poliedro(piani):
    """Il solido chiuso fra i piani (n, h): n·x <= h. Rende le sue facce, ognuna coi vertici in fila e il numero del piano."""
    N = np.array([q for q, _ in piani]); H = np.array([h for _, h in piani]); t = np.array(list(itertools.combinations(range(len(piani)), 3))); M = N[t]; buoni = np.abs(np.linalg.det(M)) > 1e-4; t, M = t[buoni], M[buoni]
    x = np.linalg.solve(M, H[t][..., None])[..., 0]; x = x[(x @ N.T <= H + 1e-7).all(1)]; facce_ = []
    for k in range(len(piani)):
        q = x[np.abs(x @ N[k] - H[k]) < 1e-6]
        if len(q) < 3:
            continue
        q = q[np.unique(np.round(q * 1e5).astype(np.int64), axis=0, return_index=True)[1]]
        if len(q) < 3:
            continue
        c = q.mean(0); a = _verso(q[0] - c); b = np.cross(N[k], a); w = q - c; facce_.append((q[np.argsort(np.arctan2(w @ b, w @ a))], N[k], k))
    return facce_


def cristalli(quali, seme, smussi=5):
    """Il nucleo: cristalli veri, storti, uno attaccato all'altro, già in schegge (ognuna un solido chiuso: scoppia così). `quali`: (centro, verso, mezza lunghezza, raggio, in quante schegge).
    Colori: R = 1, B = quanto si è sull'orlo della faccia, A = 0 sulle facce di rottura. UV2.x = la scheggia; UV = la faccia, stesa."""
    caso = np.random.default_rng(seme); P, N, C, F, U, W = [], [], [], [], [], []; quante = 0
    for c, v, l, r, parti in quali:
        c = V(*c); v = _verso(V(*v)); a = _verso(np.cross(v, V(0.31, 0.17, 0.94))); b = np.cross(v, a); piani = []; n = int(caso.integers(5, 8)); g0 = caso.uniform(0, 6); gira = lambda g: a * np.cos(g) + b * np.sin(g)
        for k in range(n):
            piani.append((_verso(gira(g0 + 2 * np.pi * (k + caso.uniform(-0.25, 0.25)) / n) + v * caso.uniform(-0.12, 0.12)), r * caso.uniform(0.72, 1.05)))
        for segno in (1, -1):
            for k in range(4):
                q = _verso(gira(g0 + 2 * np.pi * (k + caso.uniform(-0.3, 0.3)) / 4) + segno * v * caso.uniform(0.35, 0.95)); piani.append((q, abs(q @ v) * l * caso.uniform(0.80, 1.0)))
        for _ in range(smussi):                                             # gli spigoli scheggiati
            i, j = caso.choice(n, 2, replace=False); j = (i + 1) % n; q = _verso(piani[i][0] + piani[j][0] + v * caso.uniform(-0.5, 0.5)); piani.append((q, max((x @ q) for f, _, _ in _poliedro(piani) for x in f) * caso.uniform(0.84, 0.95)))
        tagli = []
        for k in range(1, parti):
            q = _verso(v + gira(caso.uniform(0, 6)) * caso.uniform(0.15, 0.7)); tagli.append((q, (v * l * (1 - 2 * (k + caso.uniform(-0.2, 0.2)) / parti)) @ q))
        for k in range(parti):
            qui = piani + ([(tagli[k][0] * -1, -tagli[k][1])] if k < parti - 1 else []) + ([(tagli[k - 1][0], tagli[k - 1][1])] if k > 0 else [])
            for f, q, quale in _poliedro(qui):
                m = f.mean(0); a2 = _verso(f[0] - m); b2 = np.cross(q, a2); o = len(P); x = np.concatenate([[m], f]); P += [c + y for y in x]; N += [q] * len(x); C += [(1, 1, 0, 0 if quale >= len(piani) else 1)] + [(1, 1, 1, 0 if quale >= len(piani) else 1)] * len(f)
                U += [((y - m) @ a2, (y - m) @ b2) for y in x]; W += [(quante, 0.0)] * len(x); F += [(o, o + 1 + i, o + 1 + (i + 1) % len(f)) for i in range(len(f))]
            quante += 1
    return tuple(np.array(x, float) for x in (P, N, C)) + (np.array(F), np.array(U, float), np.array(W, float))


# ------------------------------------------------------------------ stracci e pietre posate
def straccio(c, fuori, r, seme, coda=0.55):
    """Uno straccio ficcato in una bocca a forza, col lembo che pende."""
    F = _verso(V(*fuori)); L = _verso(np.cross(V(0, 1, 0), F)); U = np.cross(F, L); M = np.stack([L, U, F], 1); c = V(*c)
    def f(p):
        q = (p - c) @ M; o = np.arctan2(q[:, 1], q[:, 0]); n = rumore(q, 5.0, seme); d = ellissoide(q, (0, 0, 0.0), (r, r * 0.95, r * 0.62)) + 0.060 * r / 0.2 * np.abs(np.sin(3.5 * o + 7 * n + 9 * q[:, 2])) - 0.03
        z = q[:, 2] - 0.42 * r - 0.035 * np.sin(q[:, 0] * 30 + q[:, 1] * 5 + seme) * liscio(0.0, -0.25, q[:, 1]) + 0.10 * liscio(-0.1, -coda, q[:, 1]); mezza = r * (0.62 - 0.30 * np.clip(-q[:, 1] / coda, 0, 1)) + 0.05 * (rumore(q, 7.0, seme + 1) - 0.5)
        lembo = np.maximum(np.maximum(np.abs(q[:, 0] + 0.10 * q[:, 1]) - mezza, np.abs(z) - 0.030), np.maximum(q[:, 1], -q[:, 1] - coda + 0.16 * rumore(np.stack([q[:, 0] * 14, q[:, 0] * 0, q[:, 0] * 0], 1), 1.0, seme + 2))); d = fondi(d, lembo * 0.8, 0.03)
        return d, {"gemma": np.ones(len(p)), "rupe": np.zeros(len(p)), "resta": np.zeros(len(p))}
    m = r + 0.12; p, n, k, fa = scolpisci_fine(f, c - V(m, coda + 0.12, m), c + V(m, m, m), 0.026, 340, luce=(0.03, 0.08, 0.16)); k[:, 1] = 0; return p, n, k, fa, np.stack([p[:, 0] * 0 - 1, p[:, 1]], 1)


def lastra_posata(c, mezzo, seme, colpi=3):
    """Una pietra piana posata per terra, della roccia di sotto."""
    caso = np.random.default_rng(seme); v = [_verso(caso.uniform(-1, 1, 3) * V(1, 0.4, 1)) for _ in range(colpi + 3)]
    def f(p):
        w = p - V(*c); q = np.abs(w) - V(*mezzo); d = q.max(1)
        for k in v:
            d = np.maximum(d, w @ k - (np.abs(k) * V(*mezzo)).sum() * 0.80)
        return d + 0.03 * (rumore(p, 4.0, seme) - 0.5), {"gemma": np.ones(len(p)), "rupe": np.zeros(len(p)), "resta": np.zeros(len(p))}
    p, n, k, fa = scolpisci_fine(f, V(*c) - V(*mezzo) - 0.08, V(*c) + V(*mezzo) + 0.08, 0.03, 260, luce=(0.04, 0.10, 0.2)); k[:, 1] = 1; k[:, 3] = 0; return p, n, k, fa, np.zeros((len(p), 2))
