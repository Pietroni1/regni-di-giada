"""Il boccio d'alabastro (obelisco_ninfee) e la guglia al contrario (obelisco_specchio): il Lago del Cielo Capovolto.
(Gli attrezzi sono in obelischi_attrezzi.py, il montaggio in obelischi.py.)"""
from obelischi_attrezzi import *  # noqa: F401, F403
from obelischi_attrezzi import _verso


# ------------------------------------------------------------------ il boccio
_BQ = (0.25, 0.80, 1.50, 2.20, 3.00, 3.80, 4.60, 5.25, 5.80)          # il boccio chiuso: quanto è largo a ogni altezza
_BR = (0.50, 0.80, 1.02, 1.08, 0.98, 0.75, 0.47, 0.23, 0.05)
# i tre giri di petali: di quale rottura si aprono, fin dove arrivano, quanto stanno fuori, mezza larghezza, di quanti gradi si aprono, dove stanno. Davanti, nel giro di fuori, ne manca uno
# (spezzato) e quelli dietro lasciano una fessura: la gola
GIRI = ((2, 3.75, 0.150, 0.86, 48, (74, 145, 217, 288)), (3, 4.90, 0.060, 0.80, 30, (49, 116, 181, 245, 311)), (4, 5.80, -0.035, 0.68, 15, (60, 140, 222, 300)))


def petalo(gira, alto, fuori, largo, seme, rotto=False, n=20, m=9):
    """Un petalo d'alabastro con le sue due facce: sta sulla pancia del boccio, un orlo sopra il vicino e l'altro sotto; in cima si piega in fuori. `rotto`: ne resta solo il piede.
    L'orlo l'ha smangiato il tempo. UV.y = 10 + di traverso (-1 … 1), UV2.y = 20 + quanto si è saliti (0 … 1): le nervature le incide lo shader."""
    caso = np.random.default_rng(seme); s = np.linspace(0, 1, n); t = np.linspace(-1, 1, m); t = np.sign(t) * np.abs(t) ** 0.85; Q, T = np.meshgrid(s, t, indexing="ij"); y0 = 0.22 + 0.03 * caso.random(); y = y0 + (alto - y0) * Q
    w = largo * (lungo(Q.ravel(), (0, 0.12, 0.30, 0.50, 0.70, 0.86, 0.96, 1), (0.40, 0.64, 0.92, 1.0, 0.82, 0.48, 0.16, 0.015)).reshape(Q.shape) if not rotto else lungo(y.ravel(), (0.2, 0.7, 1.4, 2.2), (0.40, 0.68, 0.96, 1.0)).reshape(Q.shape))
    if not rotto:                                                           # i morsi: qualche fila dell'orlo rientra, di qua o di là, mai uguale; e a qualcuno manca la punta
        morso = np.ones((n, 2)); lato = (T > 0).astype(int); righe = np.arange(n)[:, None].repeat(m, 1)
        for k in caso.choice(np.arange(5, n - 1), 7, replace=False):
            morso[k, caso.integers(2)] -= caso.uniform(0.07, 0.24)
        w = w * (1 - (1 - morso[righe, lato]) * np.abs(T) ** 0.5)
    if rotto:
        y = y0 + (alto - y0 + 0.40 * (rumore(np.stack([T.ravel() * 3.1, T.ravel() * 0 + seme, T.ravel() * 0], 1), 1.0, seme).reshape(Q.shape) - 0.5) * 2 + 0.10 * np.abs(np.sin(T * 9))) * Q
    R = lungo(y.ravel(), _BQ, _BR).reshape(Q.shape); onda = np.sin(Q * 11 + caso.uniform(0, 6)) * np.abs(T) ** 3; phi = np.clip(T * w / np.maximum(R + 0.10, 0.22), -1.45, 1.45)
    r = R + fuori * (1 - 0.55 * Q) + 0.055 * T * (1 - Q) + 0.030 * onda + 0.030 * np.exp(-(T / 0.10) ** 2) * (1 - Q) ** 0.5 - 0.050 * np.abs(T) ** 2.5 * Q + 0.30 * np.clip((Q - 0.80) / 0.20, 0, 1) ** 2 * (0 if rotto else 1); phi = phi + 0.04 * np.sin(Q * 3 + seme)
    g = np.radians(gira) + phi; A = np.stack([r * np.sin(g), y - (0.08 * np.clip((Q - 0.85) / 0.15, 0, 1) ** 2 if not rotto else 0), r * np.cos(g)], -1); du, dv = np.gradient(A, axis=0), np.gradient(A, axis=1); N = np.cross(du, dv); N /= np.maximum(np.linalg.norm(N, axis=-1), 1e-9)[..., None]; centro = np.stack([np.sin(np.radians(gira) + 0 * g), 0 * g, np.cos(np.radians(gira) + 0 * g)], -1); N = N * np.sign((N * centro).sum(-1).mean())
    vene = 0.016 * np.exp(-(T / 0.16) ** 2) * liscio(1.0, 0.6, Q); spesso = 0.030 + 0.075 * (1 - Q) ** 1.5 * (1 - 0.55 * np.abs(T) ** 2); fu = A + N * vene[..., None]; de = A - N * spesso[..., None]; P = np.concatenate([fu, de[:, ::-1]], 1); k = 2 * m; i = np.arange(n - 1)[:, None] * k + np.arange(k)[None]; j = np.arange(n - 1)[:, None] * k + (np.arange(k)[None] + 1) % k
    F = np.concatenate([np.stack([i, i + k, j], -1).reshape(-1, 3), np.stack([j, i + k, j + k], -1).reshape(-1, 3)]); P = P.reshape(-1, 3); capi = np.concatenate([np.array([(a, a + 1, k - 2 - a) for a in range(m - 1)] + [(a, k - 2 - a, k - 1 - a) for a in range(m - 1)]) + q for q in (0, (n - 1) * k)]); F = np.concatenate([F, capi])
    dentro = np.concatenate([(fu + de) / 2, ((fu + de) / 2)[:, ::-1]], 1).reshape(-1, 3); x = P[F]; verso = (np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0]) * (x.mean(1) - dentro[F].mean(1))).sum(1); q = len(F) - len(capi); g1 = np.cross(x[q:, 1] - x[q:, 0], x[q:, 2] - x[q:, 0]); T0 = du[0, m // 2]; T1 = du[-1, m // 2]; verso[q:] = (g1 * np.where(np.arange(len(capi))[:, None] < len(capi) // 2, -T0, T1)).sum(1); F = np.where((verso >= 0)[:, None], F, F[:, ::-1])
    n0 = np.zeros((len(P), 3)); u = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]); [np.add.at(n0, F[:, c], u) for c in range(3)]; n0 /= np.maximum(np.linalg.norm(n0, axis=1), 1e-9)[:, None]
    orlo = np.clip((np.abs(T) - 0.80) / 0.2, 0, 1) + np.clip((Q - 0.93) / 0.07, 0, 1); orlo = np.clip(orlo, 0, 1); caldo = np.exp(-((y - 2.2) / 1.25) ** 2); lf = np.clip(0.42 + 0.75 * Q + 0.25 * np.abs(T) + 9 * vene, 0.25, 1); ld = np.clip(0.30 + 0.55 * Q, 0, 1)
    luce = np.concatenate([lf, ld[:, ::-1]], 1).ravel(); sp = np.concatenate([orlo, orlo[:, ::-1]], 1).ravel(); vf = 0.16 * caldo * (0.6 + 0.8 * np.abs(T)) + 0.10 * orlo * caldo; vd = 0.22 + 1.1 * caldo; voce = np.concatenate([vf, vd[:, ::-1]], 1).ravel()
    gira2 = lambda x: np.concatenate([x, x[:, ::-1]], 1).ravel(); uno = np.ones(len(P)); return P, n0, np.stack([luce, uno, sp, uno], 1), F, np.stack([voce, 10 + gira2(T)], 1), np.stack([0 * voce, 20 + gira2(Q)], 1)


FOGLIE = ((38, 1.14, 0.30, 44, 0.74, 200), (-46, 1.12, 0.26, 40, 0.68, 150), (104, 1.10, 0.34, 50, 0.70, 170), (-112, 1.12, 0.30, 46, 0.76, 190), (176, 1.12, 0.28, 42, 0.72, 210))         # le foglie di pietra, alzate da sotto: dove, a quanto, quota, quanto pendono, raggio, dov'è il taglio


def _foglie(p):
    d = np.full(len(p), 9.0)
    for k, (g, r, y0, giu, R, tg) in enumerate(FOGLIE):
        M = giro(1, g) @ giro(0, giu); w = (p - V(r * np.sin(np.radians(g)), y0, r * np.cos(np.radians(g)))) @ M; l = np.linalg.norm(w, axis=1)
        def una(q, R=R, k=k, tg=tg):
            a = np.arctan2(q[:, 0], q[:, 2]); rho = np.hypot(q[:, 0], q[:, 2]); f = rho / (R * (1 + 0.03 * np.sin(a * 5 + k))); h = 0.17 * np.clip(f, 0, 1.05) ** 7 + 0.05 * f * f + 0.03 * np.sin(a * 3 + k) * f; vena = np.abs(np.sin(a * 5.5 + 0.5 * k)); sp = 0.045 + 0.018 * np.exp(-(vena * f / 0.10) ** 2) * (f < 0.92); e = np.maximum((np.abs(q[:, 1] - h) - sp) * 0.72, rho - R * (1 + 0.03 * np.sin(a * 5 + k)))
            t = np.radians(tg); da = np.abs((a - t + np.pi) % (2 * np.pi) - np.pi); taglio = (da - 0.17) * np.maximum(rho, 0.05) * 0.95; return np.maximum(e, -np.maximum(taglio, 0.10 - rho)) if k % 2 else np.maximum(np.maximum(e, -np.maximum(taglio, 0.10 - rho)), (q[:, 0] * np.cos(t + 1.7) + q[:, 2] * np.sin(t + 1.7) - R * 0.74 + 0.12 * (rumore(q, 5.0, k) - 0.5)))
        d = np.minimum(d, solo(w, l < R + 0.20, una, np.maximum(l - R - 0.08, 0.10)))
    return d


def _cuore_di_loto(p):
    """In mezzo ai petali: il gambo corto, e la testa coi buchi dei semi da cui nasce il cristallo."""
    x, y, z = p.T; r = np.hypot(x, z); g = np.arctan2(x, z); d = np.maximum(r - lungo(y, (-0.7, 0.0, 0.35, 0.6, 1.0, 1.25), (0.72, 0.52, 0.38, 0.36, 0.52, 0.56)) - 0.022 * np.cos(g * 14), np.maximum(y - 1.27 - 0.05 * (1 - (r / 0.6) ** 2), -y - 0.7)) * 0.8
    for k in range(9):
        a, q = (0, 0) if k == 0 else (k * 2 * np.pi / 8, 0.37); d = togli(d, np.hypot(np.hypot(x - q * np.sin(a), z - q * np.cos(a)), (y - 1.32) * 0.6) - 0.085, 0.02)
    return d


def ninfee(p):
    d = np.minimum(_foglie(p), _cuore_di_loto(p)); m = np.maximum(massi(p, 91, 0.72, 1.26, 5, 0.26, 4), -p[:, 1] - 0.7); return materie(np.maximum(d, -p[:, 1] - 0.7), (m, "rupe"))


NINFEE_SCATOLA = ((-2.1, -0.75, -2.1), (2.1, 1.75, 2.1))


def _campanella(c, r, seme):
    """Una campanella di bronzo col suo batacchio."""
    p = [(0.0, -0.36), (0.20, -0.26), (0.12, 0.02), (0.86, 0.06), (1.0, 0.0), (0.74, 0.40), (0.62, 0.98), (0.36, 1.30), (0.13, 1.38), (0.0, 1.62)]; q = tornito([(a * r, b * r) for a, b in p], 8, c, giro(2, 9 * np.sin(seme)) @ giro(0, 8 * np.cos(seme * 2.1))); q[4][:, 0] = -3; return q


def _ninfee():
    pet = []; punti = []
    for k, (te, alto, fuori, largo, apre, dove) in enumerate(GIRI):
        for j, g in enumerate(dove):
            f = petalo(g, alto - 0.18 * ((j * 0.62 + 0.3 * k) % 1.0), fuori, largo, 10 * k + j); punti.append(f[0]); a = np.radians(g); caso = np.random.default_rng(10 * k + j + 50)
            pet.append(dict(forma=f, tempo=te, apre=np.radians(apre + caso.uniform(-6, 6)), perno=[0.56 * np.sin(a), 0.34, 0.56 * np.cos(a)], verso=g + caso.uniform(-22, 22), quanto=0.75 + 0.55 * caso.random() + 0.25 * k, gradi=(82, 108)))
    pet.append(dict(forma=petalo(2, 1.22, 0.14, 0.84, 77, rotto=True), poggia=True, fermo=True)); punti.append(pet[-1]["forma"][0]); tutti = np.concatenate(punti); ang, rag = np.degrees(np.arctan2(tutti[:, 0], tutti[:, 2])), np.hypot(tutti[:, 0], tutti[:, 2])
    def cinge(quota_, giri, da, r, seme):
        g = np.arange(0, giri * 360 + 4, 8.0); y = np.array([quota_(x / 360) for x in g]); R = np.array([max([*rag[(np.abs((ang - a - da + 180) % 360 - 180) < 13) & (np.abs(tutti[:, 1] - h) < 0.24)], 0.3]) for a, h in zip(g, y)])
        for _ in range(12):
            R = np.maximum(R, (np.concatenate([R[:1], R[:-1]]) + np.concatenate([R[1:], R[-1:]])) / 2)
        a = np.radians(g + da); o = np.stack([np.sin(a), 0 * a, np.cos(a)], 1); return o * (R + r * 0.8)[:, None] + V(0, 1, 0) * y[:, None], o
    pezzi = list(pet); terra = lambda p: (np.minimum(_foglie(p), massi(p, 91, 0.72, 1.26, 5, 0.26, 4)), None)
    for n, (quota_, giri, da, r, campane) in enumerate(((lambda g: 1.52 + 0.42 * g + 0.16 * np.sin(6.283 * g + 1.0), 1.55, 20, 0.046, (0.08, 0.30, 0.55, 0.80, 0.97)), (lambda g: 3.30 + 0.22 * g + 0.10 * np.sin(6.283 * g), 1.20, 150, 0.040, (0.10, 0.42, 0.74)))):
        via, o = cinge(quota_, giri, da, r, n); coda = np.array([via[-1] + o[-1] * 0.07 + V(0, -0.22, 0), via[-1] + o[-1] * 0.10 + V(0, -0.60, 0), via[-1] + o[-1] * 0.08 + V(0, -0.98, 0)]); via = np.concatenate([via, coda]); fune = corda(via, r, 0.23, None); numero = [fune, sfilacci(via[-1], V(0, -1, 0), 7, 0.24, 5 + n, 0.35, 0.013)]
        numero = [q if len(q) > 5 else q + (np.stack([np.full(len(q[0]), fune[5][:, 0].max()), np.zeros(len(q[0]))], 1),) for q in numero]
        for c, t in enumerate(campane):
            i = int(t * (len(o) - 1)); vicino = int(np.linalg.norm(fune[0] - via[i], axis=1).argmin()); q = _campanella(via[i] + o[i] * 0.05 + V(0, -0.27, 0), 0.105 - 0.012 * (c % 3), 3 * n + c); numero.append(q + (np.stack([np.full(len(q[0]), fune[5][vicino, 0]), np.zeros(len(q[0]))], 1),))
        pezzi.append(dict(forma=unisci6(*numero), tempo=1, verso=-35 + 150 * n, quanto=1.35, gradi=(-14, 14)))
    return dict(
        f=ninfee, scatola=NINFEE_SCATOLA, passo=0.020, triangoli=5000, terra=terra, altezza=5.8, rotture=[], aggiunte=pezzi, carte=[],
        cuore=cristalli([((0.0, 2.25, 0.0), (0.05, 1, 0.03), 0.98, 0.205, 5), ((0.15, 1.78, 0.10), (0.36, 1, 0.24), 0.56, 0.140, 2), ((-0.14, 1.86, 0.04), (-0.34, 1, 0.12), 0.56, 0.130, 2), ((0.04, 1.70, -0.15), (0.10, 1, -0.40), 0.46, 0.110, 1), ((-0.05, 1.62, 0.17), (-0.12, 1, 0.45), 0.38, 0.095, 1)], 113), centro=(0.0, 2.2, 0.0),
        fonti=[(0.0, y, 0.0, 0.14) for y in np.linspace(1.5, 3.0, 6)], luce=(0.0, 2.2, 1.25))


# ------------------------------------------------------------------ la guglia al contrario: una montagna capovolta
_caso = np.random.default_rng(17)
FACCE = []                                                          # sette facce piane, ognuna con due pendenze: sotto si stringe in fretta, sopra meno
for _k in range(7):
    _g = 2 * np.pi * (_k + _caso.uniform(-0.17, 0.17)) / 7 + 0.42
    for _y, _r, _p in ((0.02, 0.035, 0.270 + _caso.uniform(-0.025, 0.025)), (2.45, 0.69 + _caso.uniform(-0.04, 0.04), 0.125 + _caso.uniform(-0.025, 0.025))):
        _n = V(np.sin(_g), -_p, np.cos(_g)); FACCE.append((_n / np.linalg.norm(_n), V(_r * np.sin(_g), _y, _r * np.cos(_g))))
# le guglie minori, tutte con la punta in giù: dove, a quanto dall'asse, dove finisce la punta, quanto sono larghe in alto (a 4,7 m)
AGHI = ((52, 0.98, 2.28, 0.40), (112, 1.12, 3.10, 0.35), (164, 1.00, 2.52, 0.40), (262, 1.04, 2.24, 0.42), (212, 1.14, 2.95, 0.35), (316, 1.12, 3.34, 0.31), (84, 1.52, 3.86, 0.24), (188, 1.50, 3.76, 0.26), (238, 1.54, 3.94, 0.22), (140, 1.54, 4.02, 0.22), (290, 1.52, 3.90, 0.22))
SCHEGGE = ((24, 0.86, 0.34, 26, 0.80, 0.30, 14), (-40, 1.02, 0.26, 36, 0.62, 0.34, -20), (82, 1.00, 0.30, 32, 0.74, 0.28, 10), (-96, 0.90, 0.36, 24, 0.86, 0.32, -12), (142, 1.02, 0.26, 38, 0.60, 0.36, 22), (-150, 0.94, 0.32, 28, 0.76, 0.30, -8))   # le schegge di specchio piantate attorno


def _guglia(p):
    return np.maximum(np.max([(p - c) @ n for n, c in FACCE], 0), p[:, 1] - 4.9)


def _ago(p, k):
    g, r, giu, largo = AGHI[k]; a = np.radians(g); c = V(r * np.sin(a), giu, r * np.cos(a)); caso = np.random.default_rng(190 + k); o = p - c; o = o - V(-0.05 * np.sin(a), 0, -0.05 * np.cos(a)) * o[:, 1:2]; s = largo / (4.7 - giu); d = np.full(len(p), -9.0); g0 = caso.uniform(0, 6.28)
    for i in range(5):
        b = g0 + 2 * np.pi * (i + caso.uniform(-0.16, 0.16)) / 5; n = V(np.sin(b), -s * caso.uniform(0.85, 1.12), np.cos(b)); d = np.maximum(d, o @ (n / np.linalg.norm(n)))
    return np.maximum(d, p[:, 1] - 4.9)


def _aghi(p):
    return np.min([_ago(p, k) for k in range(len(AGHI))], 0)


def _ago_solo(k, seme):
    """La rottura che stacca una guglia minore: cade di punta e resta piantata per terra."""
    g, r, giu, largo = AGHI[k]; a = np.radians(g); asse = V(np.sin(a), 0, np.cos(a)); s, v = piano_rotto((r * np.sin(a), 3.72, r * np.cos(a)), tuple(asse * 0.35 + V(0, -1, 0)), seme, 0.10); return (lambda p: np.minimum(s(p), 0.06 - _ago(p, k))), v, s


def _in_alto(taglio):
    """La montagna di sopra si porta via anche le punte piccole che le pendono attorno."""
    s, v = taglio[:2]; return (lambda p: s(p) + 1.6 * np.maximum(np.hypot(p[:, 0], p[:, 2]) - 1.16, 0)), v


BLOCCHI = (((0.42, 5.62, -0.42), (0.60, 0.92, 0.50), (8, 30, -12)), ((-0.58, 5.40, -0.26), (0.50, 0.74, 0.44), (-12, 72, 9)), ((0.02, 5.24, 0.60), (0.62, 0.50, 0.40), (14, 15, 7)))
# gli strati della roccia, dal basso: da che quota a che quota, quanto sporgono, quante facce ha il loro orlo spezzato
STRATI = ((4.18, 4.56, 1.16, 7), (4.50, 4.86, 1.58, 9), (4.80, 5.10, 1.80, 10), (5.04, 5.42, 1.46, 8), (5.36, 5.72, 1.02, 6))


def _radice(p):
    """In alto quello che stava sotto: la montagna strappata dalla terra. Strati di roccia uno sull'altro, ognuno rotto per conto suo, a facce dritte, e in cima tre massi che le sono rimasti attaccati."""
    def qui(p):
        x, y, z = p.T; h = y + 0.13 * x - 0.07 * z + 0.12 * (rumore(p, 0.7, 174) - 0.5); d = np.full(len(p), 9.0)
        for k, (da, a, R, lati) in enumerate(STRATI):
            caso = np.random.default_rng(230 + k); bordo = np.full(len(p), -9.0)
            for i in range(lati):
                g = 2 * np.pi * (i + caso.uniform(-0.30, 0.30)) / lati + k; pende_ = caso.uniform(-0.45, 0.20); n = V(np.sin(g), pende_, np.cos(g)); n = n / np.linalg.norm(n); bordo = np.maximum(bordo, p @ n - n[1] * (da + a) / 2 - R * caso.uniform(0.80, 1.04))
            d = np.minimum(d, np.maximum(bordo, np.abs(h - (da + a) / 2) - (a - da) / 2))
        for k, (c, m, gi) in enumerate(BLOCCHI):
            d = np.minimum(d, blocco(p, c, m, giro(1, gi[1]) @ giro(0, gi[0]) @ giro(2, gi[2]), 200 + k, 7, (0.58, 0.80)))
        sbecca = liscio(0.50, 0.70, rumore(p, 1.5, 176)); return d + 0.10 * sbecca * scheggiata(p, (0.40, 0.26, 0.40), 177, 0.5, 0.8) + 0.05 * (rumore(p, 1.9, 178) - 0.5) + 0.020 * liscio(0.10, 0.04, np.abs(np.modf(h / 0.155 + 9)[0] - 0.5)) - 0.01
    return solo(p, p[:, 1] > 3.75, qui, np.maximum(3.9 - p[:, 1], 0.12))


def _schegge(p):
    d = np.full(len(p), 9.0)
    for k, (g, r, y0, giu, alta, largo, st) in enumerate(SCHEGGE):
        M = giro(1, g) @ giro(0, giu) @ giro(2, st); w = (p - V(r * np.sin(np.radians(g)), y0, r * np.cos(np.radians(g)))) @ M; x, y, z = w.T; d = np.minimum(d, np.maximum(np.maximum(np.abs(z) - 0.060, (np.abs(x + 0.05 * y) - largo * (1 - 0.75 * np.clip((y + 0.3) / (alta + 0.3), 0, 1))) * 0.9), np.maximum((y - alta + 0.7 * x) * 0.80, -y - 0.9)))
    return d


def specchio_pietra(p):
    d = np.minimum(_guglia(p), _aghi(p)); x, y, z = p.T; w = lungo(y, (0.85, 1.2, 2.0, 2.9, 3.6, 4.1, 4.4), (-0.05, 0.05, 0.12, 0.17, 0.13, 0.05, -0.05)) + 0.06 * (rumore(p, 4.2, 178) - 0.5); d = togli(d, np.maximum(np.abs(x - 0.06 * np.sin(y * 2.6) - 0.02) - w, -z), 0.015); d = togli(d, ellissoide(p, (0.0, 2.85, 0.0), (0.40, 1.40, 0.38)) + 0.06 * scheggiata(p, (0.34, 0.5, 0.34), 179, 0.5), 0.03)
    return d


def specchio(p):
    sp = np.maximum(np.minimum(specchio_pietra(p), _schegge(p)), -p[:, 1] - 0.7); r = np.hypot(p[:, 0], p[:, 2]); buca = (p[:, 1] - 0.10 - 0.16 * np.exp(-((r - 0.62) / 0.30) ** 2) + 0.20 * np.exp(-(r / 0.32) ** 2) + 0.13 * np.maximum(r - 0.8, 0) - 0.10 * (rumore(p * V(1, 0, 1), 1.9, 180) - 0.5) + 1.6 * np.maximum(r - 1.55, 0)) * np.where(r > 1.55, 0.55, 0.8)
    return materie(sp, (np.minimum(_radice(p), np.maximum(np.minimum(buca, massi(p, 97, 0.80, 1.30, 4, 0.24, 4)), -p[:, 1] - 0.7)), "rupe"))


SPECCHIO_SCATOLA = ((-2.25, -0.75, -2.25), (2.25, 6.95, 2.25))


def _cerchio(r, y, alto, spesso, pende_, verso, seme, manca=0.0, da=0.0):
    """Un cerchio d'argento largo, col filo sui due orli e in mezzo la fascia scritta (i segni li incide lo shader: UV = metri lungo il cerchio, di traverso -1 … 1; fuori dalla fascia 3). Il tempo
    l'ha ammaccato. `manca`: quanti gradi ne mancano, dal capo `da`: lì è spezzato, coi labbri storti."""
    n = 46 if not manca else 40; aperto = manca > 0; g = np.radians(da + np.linspace(0, 360 - manca, n + 1)[: n + (1 if aperto else 0)]); n = len(g); caso = np.random.default_rng(300 + seme); fasi = caso.uniform(0, 6.28, 6)
    ammacca = 0.020 * np.sin(2 * g + fasi[0]) + 0.012 * np.sin(5 * g + fasi[1]) - 0.055 * np.exp(-((np.degrees(g) % 360 - caso.uniform(60, 300)) / 9) ** 2); torce = 0.10 * np.sin(g * 2 + fasi[2]) * alto; largo = 1 + 0.05 * np.sin(7 * g + fasi[3]); capo = np.zeros(n)
    if aperto:                                                              # i capi: l'argento si è aperto in fuori prima di cedere, e la rottura è di sbieco
        t = np.linspace(0, 1, n); capo = np.exp(-(t / 0.05) ** 2) + np.exp(-((1 - t) / 0.05) ** 2); ammacca = ammacca + 0.13 * capo; largo = largo * (1 - 0.25 * capo)
    prof = [(0, -1), (1, -1), (1, -0.74), (0.45, -0.66), (0.45, 0.66), (1, 0.74), (1, 1), (0, 1)]; m = len(prof); R = giro(1, verso) @ giro(0, pende_); sbieco = np.array([b * 0.045 for _, b in prof])
    P = np.stack([np.stack([(r + ammacca + a * spesso) * np.sin(g + (sb * capo * np.sign(np.linspace(-1, 1, n)))), b * alto * largo + torce, (r + ammacca + a * spesso) * np.cos(g + (sb * capo * np.sign(np.linspace(-1, 1, n))))], 1) for (a, b), sb in zip(prof, sbieco)]).reshape(-1, 3)
    i, j = np.meshgrid(np.arange(m), np.arange(n - (1 if aperto else 0)), indexing="ij"); a, b, c, d = i * n + j, i * n + (j + 1) % n, ((i + 1) % m) * n + j, ((i + 1) % m) * n + (j + 1) % n; F = np.concatenate([np.stack([a, b, c], -1).reshape(-1, 3), np.stack([b, d, c], -1).reshape(-1, 3)])
    mezzo = np.stack([(r + ammacca + 0.4 * spesso) * np.sin(g), torce, (r + ammacca + 0.4 * spesso) * np.cos(g)], 1); x = P[F]
    if (np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0]) * (x.mean(1) - mezzo[F % n].mean(1))).sum() < 0:
        F = F[:, ::-1]
    if aperto:                                                              # chiusi in fondo
        k = np.arange(1, m - 1); f0 = np.stack([k * 0, k, k + 1], 1) * n; capi = np.concatenate([f0, f0 + n - 1]); x = P[capi]; fuori = np.repeat([-1.0, 1.0], len(k))[:, None] * np.stack([np.cos(g[[0, -1]]), 0 * g[[0, -1]], -np.sin(g[[0, -1]])], 1)[np.repeat([0, 1], len(k))]; ok = (np.cross(x[:, 1] - x[:, 0], x[:, 2] - x[:, 0]) * fuori).sum(1) > 0; F = np.concatenate([F, np.where(ok[:, None], capi, capi[:, ::-1])])
    di_la = np.repeat([3, 3, 3, -1, 1, 3, 3, 3], n).astype(float); uv = np.stack([np.tile((g - g[0]) * r, m), di_la], 1); luce = np.repeat([0.6, 0.9, 1.0, 0.7, 0.7, 1.0, 0.95, 0.6], n)
    # la fascia ha i suoi vertici: sennò fra lei e il filo la scritta si stirerebbe
    fascia = np.isin(F, np.arange(3 * n, 5 * n)).all(1); vi = np.arange(3 * n, 5 * n); nuovi = np.arange(len(vi)) + len(P); F = F.copy(); q = F[~fascia]; F[~fascia] = np.where((q >= 3 * n) & (q < 5 * n), q + len(P) - 3 * n, q); P = np.concatenate([P, P[vi]]); luce = np.concatenate([luce, luce[vi]]); orlo = np.concatenate([np.repeat([0.3, 1, 1, 0.1, 0.1, 1, 1, 0.3], n), np.full(len(vi), 0.1)]); uv = np.concatenate([uv, np.stack([uv[vi, 0], np.full(len(vi), 3.0)], 1)]); del nuovi
    return chiudi(P @ R.T + V(0, y, 0), F, luce, orlo.astype(float), uv, None)


def _specchio():
    pietra = lambda p: (np.maximum(specchio_pietra(p), -p[:, 1] - 0.7), None); terra = lambda p: (np.minimum(np.minimum(_schegge(p), massi(p, 97, 0.80, 1.30, 4, 0.24, 4)), p[:, 1] - 0.05), None); caso = np.random.default_rng(6)
    pezzi = [dict(forma=_cerchio(r, y, h, 0.050, p, v, k, manca, da), tempo=1, verso=v + 90, quanto=0.12 + 0.10 * k, gradi=(-14, 14), libero=0.07 + 0.02 * k) for k, (r, y, h, p, v, manca, da) in enumerate(((0.92, 1.58, 0.135, 12, 40, 0, 0), (1.46, 2.92, 0.165, 15, 200, 96, 118), (1.76, 3.78, 0.130, 10, 310, 0, 0)))]
    # il pezzo che manca al cerchio di mezzo sta per terra, contro una scheggia
    resto = _cerchio(1.46, 0.0, 0.165, 0.050, 0, 0, 7, 286, 0); c = resto[0].mean(0); M = giro(1, 118) @ giro(0, 62) @ giro(2, 8); q = (resto[0] - c) @ M.T + V(1.42, 0.30, 0.92); pezzi.append(dict(forma=(q, resto[1] @ M.T) + resto[2:], poggia=True))
    gocce = []
    for k in range(46):
        g = 2.39996 * k; r = 0.35 + 1.25 * np.sqrt((k * 0.7548) % 1.0); gocce.append(dict(da=[float(r * np.sin(g)), float(5.3 - 0.35 * r + 0.5 * caso.random()), float(r * np.cos(g))], fuori=[float(np.sin(g)), 0.0, float(np.cos(g))], largo=0.030 + 0.025 * caso.random(), lungo=0.09 + 0.09 * caso.random(), tempo=3))
    def conta(p):
        r = np.hypot(p[:, 0], p[:, 2]); return (0.9 + 0.5 * liscio(4.6, 4.9, p[:, 1]) + 1.2 * liscio(0.5, 0.1, p[:, 1]) * (r < 0.3)) * (0.03 + 0.97 * liscio(-0.22, 0.0, p[:, 1])) * np.where(np.abs(_guglia(p)) < 0.02, 0.55, 1.2)
    return dict(
        f=specchio, scatola=SPECCHIO_SCATOLA, passo=0.023, triangoli=11500, terra=terra, altezza=6.6, importa=conta,
        rotture=[dict(taglio=conca((-0.34, 2.90, 0.52), (-0.50, -0.20, 0.84), 0.36, 0.80, 0.20, 181, mosso=0.05), tempo=2, verso=-34, quanto=1.85), dict(taglio=_ago_solo(0, 186), tempo=2, verso=54, quanto=1.62, gradi=(6, 16), affonda=0.42),
                 dict(taglio=_in_alto(piano_rotto((0, 4.12, 0), (0.06, 1, -0.05), 182)), tempo=3, sospeso=0.55, verso=120, quanto=2.2, gradi=(65, 115)),
                 dict(taglio=conca((0.38, 2.70, 0.46), (0.62, -0.22, 0.76), 0.36, 0.76, 0.20, 183, mosso=0.05), tempo=4, verso=30, quanto=1.90), dict(taglio=_ago_solo(3, 187), tempo=4, verso=-96, quanto=1.58, gradi=(8, 18), affonda=0.46), dict(taglio=_ago_solo(1, 188), tempo=4, verso=128, quanto=1.66, gradi=(6, 18), affonda=0.40),
                 dict(taglio=piano_rotto((0, 0.86, 0), (-0.10, 1, 0.06), 185, 0.08), tempo=5, verso=-118, quanto=1.55, gradi=(80, 115))],
        aggiunte=pezzi, carte=gocce,
        cuore=cristalli([((0.0, 2.75, 0.02), (0.06, 1, 0.04), 0.86, 0.185, 5), ((0.13, 2.36, 0.10), (0.36, 1, 0.20), 0.46, 0.125, 2), ((-0.12, 3.12, 0.03), (-0.30, 1, 0.10), 0.46, 0.115, 2), ((0.08, 3.38, -0.02), (0.26, 1, -0.1), 0.32, 0.085, 1), ((-0.08, 2.12, 0.02), (-0.4, 1, -0.1), 0.26, 0.080, 1)], 123), centro=(0.0, 2.75, 0.02),
        fonti=[(0.0, y, 0.02, 0.125) for y in np.linspace(1.90, 3.75, 8)], luce=(0.0, 2.6, 1.30))
