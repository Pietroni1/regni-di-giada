"""Gli attrezzi del Giardino della Luna Sommersa (sale_giardino.py, sale_giardino_ali.py): le materie, i pezzi che si mettono insieme, foglie, fiori, schegge di luna, e quello che si fa a mano
invece che con la griglia: solidi di rotazione, blocchi smussati, grappoli, spine. Assi e colori dei vertici: vedi sale_giardino.py."""
import os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import sale_attrezzi as AT  # noqa: E402
from sale_attrezzi import V, Forma, Griglia, curva, fondi, giro, leggi, liscio, pelle, rumore, tubo, unite, _sfera  # noqa: E402,F401

PIETRA, LUNA, ROTTA, ORO, CORTECCIA, FOGLIA, FIORE, LEGNO, FERRO, COCCIO, VETRO, MUSCHIO, GAMBO, CAPPELLO, LAMELLE, GRAPPOLO = range(16)
AT.QUANTO_CONTA = np.array((0.9, 1.2, 0.9, 1.4, 1.0, 0.8, 1.0, 1.0, 1.3, 1.2, 1.0, 0.8, 1.0, 1.0, 1.0, 1.0))


# ------------------------------------------------------------------ i pezzi che si mettono insieme
class Pezzo:
    """Pelli e reti messe insieme, con i loro colori."""
    def __init__(self):
        self.q = []; self.n = 0

    def rete(self, p, n, m, f, piega=1.0, vivo=0.0, spigolo=0.5, uv=None, caso=0.5, vera=0.0):
        p = np.asarray(p, float); k = len(p); pieno = lambda a: np.broadcast_to(np.asarray(a, float), (k,)).copy()
        n = np.asarray(n, float); n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        self.q.append((p, n, np.stack([pieno(piega), pieno(vivo), pieno(spigolo), pieno(m) / 15.0], 1), np.zeros((k, 2)) if uv is None else np.asarray(uv, float), np.stack([pieno(caso), pieno(vera)], 1), np.asarray(f, np.int64) + self.n)); self.n += k
        return self

    def pelle(self, q, vivo=0.0, spigolo=None):
        """Una pelle di sale_attrezzi: (punti, normali, materie, facce, pieghe, spigoli)."""
        return self.rete(q[0], q[1], q[2], q[3], q[4], vivo, q[5] if spigolo is None else spigolo)

    def tutto(self):
        return tuple(np.concatenate([q[i] for q in self.q]) for i in range(6))

    def conta(self):
        return sum(len(q[5]) for q in self.q)

    def filo(self, punti, raggi, m, lati=5, giri=3, piega=0.85, vivo=0.0, spigolo=0.5):
        """Un ramo, una canna, un ferro: fatto a mano, senza griglia."""
        q = tubo(punti, raggi, m, lati, giri, piega); return self.rete(q[0], q[1], m, q[3], piega, vivo, spigolo)

    def ombra(self, f, da=0):
        """Scurisce le pieghe di quello che c'è già (dal pezzo `da` in poi): `f(punti, normali)` dice di quanto, da 0 a 1."""
        for q in self.q[da:]:
            q[2][:, 0] *= f(q[0], q[1])
        return self

    def sposta(self, dove, gira=None):
        G = np.eye(3) if gira is None else gira; self.q = [(p @ G.T + V(*dove), n @ G.T, c, uv, uv2, f) for p, n, c, uv, uv2, f in self.q]; return self

    def metti(self, altro, dove=(0, 0, 0), gira=None, misura=1.0):
        """Un pezzo già fatto, dentro questo."""
        G = np.eye(3) if gira is None else gira
        for p, n, c, uv, uv2, f in altro.q:
            self.q.append((p * misura @ G.T + V(*dove), n @ G.T, c.copy(), uv, uv2, f - f.min() + self.n)); self.n += len(p)
        return self

    def specchio(self):
        """La stessa cosa vista allo specchio (destra e sinistra): in un MultiMesh non si può fare con una misura negativa, le facce si rovesciano."""
        self.q = [(p * V(-1, 1, 1), n * V(-1, 1, 1), c, uv, uv2, f[:, ::-1]) for p, n, c, uv, uv2, f in self.q]; return self


def aria(q, fa, mn, mx, passo, raggi=36, lunga=0.9, quanta=0.75, terra=None):
    """Il buio delle cavità: da ogni punto si guarda attorno e si conta quanto cielo si vede."""
    p, n, m, fac, piega, spig = q; g = Griglia(fa, mn, mx, passo); som = np.zeros(len(p)); peso = np.zeros(len(p))
    for u in _sfera(raggi):
        c = n @ u; vivi = np.where(c > 0.05)[0]; t = np.full(len(vivi), passo * 1.5); lib = np.ones(len(vivi)); corre = np.arange(len(vivi))
        for _ in range(14):
            if not len(corre):
                break
            w = p[vivi[corre]] + u * t[corre, None]; h = g(w)
            if terra is not None:
                h = np.minimum(h, w[:, 1] - terra)
            colpo = h < passo * 0.45; lib[corre[colpo]] = np.minimum(1.0, t[corre[colpo]] / lunga); t[corre] += np.maximum(h * 0.9, passo * 0.6); corre = corre[~colpo & (t[corre] < lunga)]
        som[vivi] += c[vivi] * lib; peso[vivi] += c[vivi]
    cielo = np.clip(som / np.maximum(peso, 1e-6) * 1.1, 0, 1); return [p, n, m, fac, piega * (1 - quanta + quanta * cielo), spig]


def scolpita(fa, mn, mx, passo, triangoli, cavo=0.9, luce=(0.02, 0.06, 0.15), terra=None, **altro):
    return aria(pelle(fa, mn, mx, passo, triangoli, luce=luce, **altro), fa, mn, mx, max(passo * 1.3, 0.04), lunga=cavo, terra=terra)


def foglie(P, dove, versi, lunga, larga=0.46, seme=0, m=FOGLIA, piega=(0.72, 1.0), arriccia=0.10, trema=1.0, tinta=None, mosso=None):
    """Foglie vere, una per una: quattro punti e due facce piegate lungo la nervatura. `versi`: dove punta ognuna; stanno un poco di traverso, ognuna a modo suo."""
    k = len(dove); caso = np.random.default_rng(seme); v = np.asarray(versi, float); v = v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 1e-9); l = np.broadcast_to(np.asarray(lunga, float), (k,)) * caso.uniform(0.8, 1.25, k)
    t = np.cross(v, caso.normal(0, 1, (k, 3))); t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9); su = np.cross(t, v); w = (larga * l * caso.uniform(0.85, 1.15, k))[:, None] * 0.5; L = l[:, None]
    a = np.asarray(dove, float); punta = a + v * L - su * L * arriccia; fianco = a + v * L * 0.44 + su * L * 0.10
    p = np.stack([a, fianco + t * w - su * w * 0.35, punta, fianco - t * w - su * w * 0.35], 1).reshape(-1, 3); nn = np.stack([su, su + t * 0.55, su + v * 0.35, su - t * 0.55], 1).reshape(-1, 3)
    b = np.arange(k)[:, None] * 4; f = np.concatenate([b + V(0, 1, 2).astype(int), b + V(0, 2, 3).astype(int)]); quale = np.repeat(caso.random(k), 4)
    vivo = np.tile((0.1 * trema, 0.5 * trema, trema, 0.5 * trema), k) if mosso is None else np.repeat(np.broadcast_to(np.asarray(mosso, float), (k,)), 4)
    return P.rete(p, nn, m, f, np.tile((piega[0], sum(piega) / 2, piega[1], sum(piega) / 2), k), vivo, quale if tinta is None else np.repeat(np.asarray(tinta, float), 4), np.tile(np.array([[0.5, 0.0], [1.0, 0.44], [0.5, 1.0], [0.0, 0.44]]), (k, 1)), quale, 1.0)


def fiori(P, dove, versi, largo=0.13, seme=0, petali=5, m=FIORE):
    """I fiori di luna: cinque petali larghi, aperti a trombetta; si aprono solo dove sotto c'è una scheggia."""
    caso = np.random.default_rng(seme)
    for a, v in zip(np.asarray(dove, float), np.asarray(versi, float)):
        v = v / np.linalg.norm(v); u = np.cross(v, V(0.3, 1, 0.1)); u /= np.linalg.norm(u); w = np.cross(v, u); r = largo * caso.uniform(0.75, 1.2); g = caso.random() * 6.28; p, n, uv = [a], [v], [(0.5, 0.0)]; f = []
        for i in range(petali * 2):
            q = g + i * np.pi / petali; e = np.cos(q) * u + np.sin(q) * w; lungo = 1.0 if i % 2 == 0 else 0.62; p.append(a + e * r * lungo + v * r * (0.42 if i % 2 == 0 else 0.34)); n.append(v - e * 0.55); uv.append((0.5 + 0.5 * (i % 2), 1.0 * lungo))
        for i in range(petali * 2):
            f.append((0, 1 + i, 1 + (i + 1) % (petali * 2)))
        k = len(p); quale = caso.random(); P.rete(p, n, m, f, [0.55] + [1.0] * (k - 1), [0.2] + [0.6] * (k - 1), quale, uv, quale, 1.0)
    return P


def sulla_pelle(q, quante, seme, peso):
    """Punti a caso su una pelle, più fitti dove `peso(punti, normali)` è alto. Escono punti e normali."""
    p, n, _, f = q[:4]; c = p[f].mean(1); nn = n[f].mean(1); a, b = p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]; area = np.linalg.norm(np.cross(a, b), axis=1); w = area * np.maximum(peso(c, nn), 0); w = w / w.sum()
    caso = np.random.default_rng(seme); i = caso.choice(len(f), quante, p=w); r, s = np.sqrt(caso.random(quante)), caso.random(quante); return p[f[i, 0]] + a[i] * (r * (1 - s))[:, None] + b[i] * (r * s)[:, None], nn[i] / np.maximum(np.linalg.norm(nn[i], axis=1, keepdims=True), 1e-9)


# ------------------------------------------------------------------ i pezzi di luna
def scheggia(F, c, r, tagli, conche, gira=None, crosta=0.16, seme=0, k=0.0, morso=None):
    """Un pezzo di luna: la crosta di fuori, tonda e piena di conche, e dentro la pietra rotta che fa luce. `r` il raggio della luna da cui viene (metri), `c` il suo centro; `tagli`: i piani della rottura
    [(verso, distanza dal centro)], `conche`: [(verso, raggio)]. La crosta sporge sulla rottura di due dita: è lì che la luce esce più forte."""
    o = V(*c); G = np.eye(3) if gira is None else gira; tagli = [(G @ (V(*v) / np.linalg.norm(V(*v))), d) for v, d in tagli]; conche = [(G @ (V(*v) / np.linalg.norm(V(*v))), q) for v, q in conche]
    def rotta(p, dentro):
        d = np.full(len(p), -99.0)
        if morso is not None:                                                                                                  # il pezzo che manca è tondo: quello che resta è una falce
            d = morso[1] - np.linalg.norm(p - o - G @ V(*morso[0]), axis=1) + dentro + 0.050 * r * (rumore(p / r * 3.0, 1.9, seme + 70) - 0.5) + 0.035 * r * np.abs(rumore(p / r * 3.0, 5.0, seme + 71) - 0.5)
        for i, (v, h) in enumerate(tagli):
            d = np.maximum(d, (p - o) @ v - h + dentro + 0.055 * r * 0.35 * (rumore(p / r * 3.0, 1.6, seme + i) - 0.5) * 2 + 0.030 * r * 0.35 * np.abs(rumore(p / r * 3.0, 4.3, seme + i + 9) - 0.5))
        return d
    def fuori(p):
        w = p - o; l = np.linalg.norm(w, axis=1); d = l - r - 0.010 * r * (rumore(p / r * 3, 2.0, seme + 40) - 0.5)
        for v, q in conche:
            e = np.linalg.norm(w - v * r, axis=1) / q; d = d + q * (0.30 * (1 - liscio(0.25, 1.0, e)) - 0.09 * np.exp(-((e - 1.05) / 0.16) ** 2))
        return d
    guscio = lambda p: np.maximum(np.maximum(fuori(p), rotta(p, 0.0)), (1 - crosta) * r - np.linalg.norm(p - o, axis=1))
    cuore = lambda p: np.maximum(np.linalg.norm(p - o, axis=1) - r * (1 - crosta * 0.55), rotta(p, 0.022 * r + 0.008))
    F.piu(guscio, o, r * 1.12, k, LUNA); F.piu(cuore, o, r, 0.0, ROTTA); return F


def _radici(P, capi, seme, r=0.045):
    """Radici che scendono e stringono: ognuna per una fila di punti."""
    for i, punti in enumerate(capi):
        k = len(punti); q = tubo(punti, np.linspace(r, r * 0.35, k), CORTECCIA, 5, 2, 0.8); P.rete(q[0], q[1], CORTECCIA, q[3], 0.85, 0.0, 0.4)
    return P


def _giro(P, prof, lati, m, piega, spigolo=0.5, caso=0.5, storta=None, gira=False):
    """Un solido di rotazione: `prof` (raggio, quota) × file, dal basso in alto sul fuori (`gira` per i soffitti e le cose fatte dal mezzo in fuori); `storta(p, angolo, fila)` lo sposta. Le normali escono
    dalla rete."""
    prof = np.asarray(prof, float); k = len(prof); g = np.arange(lati) * 2 * np.pi / lati; p = np.stack([prof[:, None, 0] * np.cos(g), np.broadcast_to(prof[:, None, 1], (k, lati)), prof[:, None, 0] * np.sin(g)], 2).reshape(-1, 3); A = np.tile(g, k); J = np.repeat(np.arange(k), lati)
    if storta is not None:
        p = storta(p, A, J)
    f = []
    for j in range(k - 1):
        for i in range(lati):
            a, b = j * lati + i, j * lati + (i + 1) % lati; f += [(a, b + lati, b), (a, a + lati, b + lati)]
    f = np.array(f)[:, ::-1] if gira else np.array(f); v = p[f]; nf = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]); n = np.zeros_like(p); [np.add.at(n, f[:, i], nf) for i in range(3)]; vivo = np.linalg.norm(nf, axis=1) > 1e-9
    piega = np.asarray(piega(A, J) if callable(piega) else piega, float); return P.rete(p, n, m, f[vivo], np.repeat(piega, lati) if piega.size == k and piega.ndim else piega, 0.0, spigolo, None, caso)


def blocco(P, misura, m, dove=(0, 0, 0), gira=None, smusso=0.03, seme=None, storto=0.012, fette=(1, 1, 1), mappa=None, piega=1.0, caso=0.5, spigolo=0.5):
    """Una pietra squadrata, fatta a mano: quarantaquattro facce, e la luce scivola sugli spigoli perché ogni faccia tiene la sua normale e lo smusso le lega. `misura`: le mezze misure; `storto`: di quanto
    ogni angolo è fuori posto; `fette`: in quante parti è diviso ogni lato, per curvarlo con `mappa` (che porta i punti dove devono stare)."""
    h = V(*misura); b = min(smusso, h.min() * 0.9); q, nn, idx, f = [], [], {}, []; tot = 0
    def quadri(A, B, C, D):
        A, B, C, D = (x.reshape(-1) for x in (A, B, C, D)); f.append(np.stack([A, B, C], 1)); f.append(np.stack([A, C, D], 1))
    for a in range(3):
        u, w = [k for k in range(3) if k != a]; gu, gw = (np.linspace(-(h[k] - b), h[k] - b, fette[k] + 1) for k in (u, w))
        for s in (0, 1):
            p = np.zeros((len(gu), len(gw), 3)); p[..., a] = h[a] * (2 * s - 1); p[..., u] = gu[:, None]; p[..., w] = gw[None]; n = np.zeros_like(p); n[..., a] = 2 * s - 1; A = np.arange(p[..., 0].size).reshape(p.shape[:2]) + tot
            idx[a, s] = A; tot += A.size; q.append(p.reshape(-1, 3)); nn.append(n.reshape(-1, 3)); quadri(A[:-1, :-1], A[1:, :-1], A[1:, 1:], A[:-1, 1:])
    orlo = lambda a, s, b_, t: (lambda A, primo: A[-1 if t else 0] if primo else A[:, -1 if t else 0])(idx[a, s], [k for k in range(3) if k != a][0] == b_)
    for a, b_ in ((0, 1), (0, 2), (1, 2)):
        for s in (0, 1):
            for t in (0, 1):
                x, y = orlo(a, s, b_, t), orlo(b_, t, a, s); quadri(x[:-1], x[1:], y[1:], y[:-1])
    for s in (0, 1):
        for t in (0, 1):
            for r in (0, 1):
                f.append(np.array([[idx[0, s][-t, -r], idx[1, t][-s, -r], idx[2, r][-s, -t]]]))
    p, n, f = np.concatenate(q), np.concatenate(nn), np.concatenate(f); v = p[f]; giusto = np.einsum("ij,ij->i", np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), n[f].sum(1)); f = np.where((giusto < 0)[:, None], f[:, ::-1], f)
    if storto and seme is not None:
        c = np.random.default_rng(seme).normal(0, storto, (2, 2, 2, 3)); t = np.clip((p / h + 1) / 2, 0, 1)
        p = p + sum(c[i, j, k] * ((t[:, 0] if i else 1 - t[:, 0]) * (t[:, 1] if j else 1 - t[:, 1]) * (t[:, 2] if k else 1 - t[:, 2]))[:, None] for i in (0, 1) for j in (0, 1) for k in (0, 1))
    if gira is not None:
        p, n = p @ gira.T, n @ gira.T
    p = p + V(*dove)
    if mappa is not None:
        w = mappa(p); n = mappa(p + n * 0.01) - w; p = w; v = p[f]; giusto = np.einsum("ij,ij->i", np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), n[f].sum(1)); f = np.where((giusto < 0)[:, None], f[:, ::-1], f)
    return P.rete(p, n, m, f, piega(p) if callable(piega) else piega, 0.0, spigolo, None, caso)


def attorno(raggio, angolo, piano="terra", centro=(0, 0, 0)):
    """La mappa che piega un blocco lungo un cerchio: x corre sull'arco. «terra»: il cerchio è steso, z va in fuori; «muro»: il cerchio è in piedi, y va in fuori e l'angolo si conta dalla cima."""
    c = V(*centro)
    if piano == "terra":
        return lambda p: c + np.stack([np.cos(angolo + p[:, 0] / raggio) * (raggio + p[:, 2]), p[:, 1], np.sin(angolo + p[:, 0] / raggio) * (raggio + p[:, 2])], 1)
    return lambda p: c + np.stack([np.sin(angolo + p[:, 0] / raggio) * (raggio + p[:, 1]), np.cos(angolo + p[:, 0] / raggio) * (raggio + p[:, 1]), p[:, 2]], 1)


def grappoli(P, dove, lunghi, seme=0, largo=0.17, fitti=38, m=None, grande=0.182):
    """Grappoli di glicine: ogni fiore è un petalo vero, messo a spirale; in cima sono aperti e chiari, in punta ancora chiusi e scuri (la tinta sta nel colore B: 0 in cima, 1 in punta)."""
    caso = np.random.default_rng(seme); D, W, L, T = [], [], [], []; lunghi = np.broadcast_to(np.asarray(lunghi, float), (len(dove),))
    for a, l in zip(np.asarray(dove, float), lunghi):
        k = max(7, int(l * fitti)); t = (np.arange(k) + caso.uniform(0, 0.8, k)) / k; g = np.arange(k) * 2.39996 + caso.random() * 6.28; r = largo * np.minimum(t / 0.16, 1) ** 0.6 * (1.02 - t) ** 0.75 * (0.7 + 0.3 * l); e = np.stack([np.cos(g), 0 * g, np.sin(g)], 1)
        D.append(a + e * (r * 0.45)[:, None] - V(0, 1, 0) * (t * l)[:, None]); W.append(e + V(0, -0.62, 0) + caso.normal(0, 0.16, (k, 3))); L.append(grande * (1.05 - 0.55 * t)); T.append(t)
    T = np.concatenate(T); return foglie(P, np.concatenate(D), np.concatenate(W), np.concatenate(L), 0.86, seme + 1, GRAPPOLO if m is None else m, (0.62, 1.0), 0.22, 1.0, T, 0.25 + 0.75 * T)


def spine(P, punti, raggi, quante, seme=0, lunga=0.15, m=None, giri=4):
    """Spine d'oro su un ramo: piramidi storte, che puntano in fuori e un poco indietro."""
    p, r = curva(punti, raggi, giri); p, r = np.array(p, float), np.array(r, float); d = np.gradient(p, axis=0); caso = np.random.default_rng(seme); i = caso.integers(1, len(p) - 1, quante); Q, N, F = [], [], []
    for k, j in enumerate(i):
        v = d[j] / np.linalg.norm(d[j]); e = np.cross(v, caso.normal(0, 1, 3)); e /= np.linalg.norm(e); l = np.cross(v, e); s = lunga * caso.uniform(0.7, 1.35); w = s * 0.24; o = p[j] + e * r[j] * 0.85; b = len(Q)
        Q += [o + v * w * 1.3, o - v * w * 0.6 + l * w, o - v * w * 0.6 - l * w, o + e * s - v * s * 0.35]; N += [v + e * 0.4, -v * 0.4 + l + e * 0.3, -v * 0.4 - l + e * 0.3, e]; F += [(b, b + 1, b + 3), (b + 1, b + 2, b + 3), (b + 2, b, b + 3)]
    Q, N, F = np.array(Q), np.array(N), np.array(F); v = Q[F]; giusto = np.einsum("ij,ij->i", np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), N[F].sum(1)); F = np.where((giusto < 0)[:, None], F[:, ::-1], F); return P.rete(Q, N, ORO if m is None else m, F, np.tile((0.6, 0.6, 0.6, 1.0), quante), 0.0, 0.6)
