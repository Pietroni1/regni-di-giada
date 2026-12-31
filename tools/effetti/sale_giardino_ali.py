"""Le ali del Giardino della Luna Sommersa: il Bosco dei Funghi (ovest), il Viale dei Glicini (centro), il Campo dei Senza Luna (est), la Serra dei Fiori di Vetro. Le sale comuni, e come si
lancia, stanno in sale_giardino.py."""
from sale_giardino_attrezzi import *  # noqa: F401,F403
from sale_giardino_attrezzi import _radici, _giro  # noqa: F401


# ------------------------------------------------------------------ il Bosco dei Funghi Lucenti
def _mensola(F, c, verso, r, alto=0.13):
    """Un fungo a mensola, cresciuto di fianco sul tronco: sopra a zone, sotto le lamelle."""
    o = V(*c); v = V(*verso); v = v / np.linalg.norm(v); l = np.cross(V(0, 1, 0), v); l /= np.linalg.norm(l)
    def corpo(p):
        w = p - o; a, b, h = w @ v, w @ l, w[:, 1]; q = np.hypot(a * 0.92, b) / r; su = alto * np.sqrt(np.clip(1 - q ** 2, 0, 1)) + 0.05 * r * np.cos(q * 14) * q; return np.maximum(np.maximum(h - su, -(h + 0.05 * r - 0.10 * r * q)), np.hypot(a * 0.92, b) - r * (1 + 0.05 * np.cos(np.arctan2(b, a) * 7))) * 0.7
    F.piu(corpo, o, r * 1.2, 0.03, CAPPELLO)
    F.piu(lambda p: np.maximum(np.maximum((p - o)[:, 1] + 0.02 * r, -((p - o)[:, 1] + 0.15 * r)), np.hypot((p - o) @ v * 0.92, (p - o) @ l) - r * 0.90) * 0.7, o, r * 1.1, 0.0, LAMELLE)


def _tronco(F, seme, storto, con_luna):
    def corteccia(p):                                                                                                              # le coste della corteccia, che girano salendo
        a = np.arctan2(p[:, 0], p[:, 2] + 0.38); g = a * 5 + p[:, 1] * 0.55 + 2.2 * rumore(p, 0.9, seme); return 0.075 * (np.abs(np.sin(g)) ** 0.7 - 0.6) + 0.05 * (rumore(p * V(1, 0.4, 1), 4.0, seme + 1) - 0.5)
    s = storto; F.cur([(0, -0.3, -0.36), (0.08 * s, 1.3, -0.38), (-0.14 * s, 3.2, -0.36), (0.16 * s, 5.2, -0.42), (0.02 * s, 7.2, -0.46)], [0.66, 0.50, 0.44, 0.42, 0.40], 0.0, CORTECCIA, onda=corteccia)
    leg = lambda p: 0.04 * (rumore(p, 3.1, seme + 5) - 0.5) + 0.02 * (rumore(p, 8.0, seme + 6) - 0.5)
    for i, (x1, x2, h) in enumerate(((1.0, 2.5, 0.92), (-1.1, -2.7, 1.05), (0.7, 1.5, 1.55), (-0.6, -1.4, 1.65))):                  # le radici, a gradini lungo il piede del muro
        z = -0.16 + 0.05 * i; F.cur([(x1 * 0.25, h, -0.30), (x1 * 0.75, h * 0.62, z), (x1 * 1.15, h * 0.40, z + 0.05), (x2 * 0.85, h * 0.18, z + 0.06), (x2, -0.12, z + 0.05)], [0.34 - 0.04 * i, 0.26 - 0.03 * i, 0.20 - 0.02 * i, 0.15, 0.08], 0.14, CORTECCIA, onda=leg, sch=(1.0, 0.82, 1.15))
    F.cur([(0.16 * s, 0.85, -0.02), (0.24 * s, 0.40, 0.10), (0.42 * s, -0.10, 0.16)], [0.20, 0.13, 0.07], 0.12, CORTECCIA, onda=leg)
    for q, r in (([(0.02 * s, 6.5, -0.46), (0.75 * s, 7.4, -0.38), (1.9 * s, 8.0, -0.20), (3.1 * s, 7.9, -0.35)], [0.33, 0.25, 0.16, 0.05]), ([(0.02 * s, 6.8, -0.46), (-0.5 * s, 7.8, -0.60), (-1.6 * s, 8.6, -0.75), (-2.5 * s, 9.2, -0.95)], [0.33, 0.24, 0.15, 0.05]), ([(0.0, 7.0, -0.46), (0.15 * s, 8.2, -0.30), (0.5 * s, 9.3, -0.15)], [0.30, 0.19, 0.05])):
        F.cur(q, r, 0.12, CORTECCIA, onda=leg)
    for a, y, r in ((0.5, 2.75, 0.44), (0.1, 3.35, 0.33), (-0.7, 4.15, 0.48), (-0.25, 4.75, 0.30), (0.75, 5.35, 0.38)):
        a *= s; _mensola(F, (0.40 * np.sin(a) + 0.02, y, -0.40 + 0.40 * np.cos(a)), (np.sin(a), 0, np.cos(a)), r)
    if con_luna:                                                                                                                  # la scheggia fra le radici
        scheggia(F, (-0.66 * s, 0.42, -0.10), 0.42, [((0.3, 1, 0.3), 0.26), ((-0.8 * s, 0.4, 0.4), 0.26), ((0.9 * s, 0.1, 0.1), 0.30)], [((0, 0.2, 1), 0.13), ((-0.4, -0.1, 1), 0.09), ((0.35, -0.2, 1), 0.08)], None, 0.18, seme)


def tronco(seme, storto, con_luna):
    fa = lambda F: _tronco(F, seme, storto, con_luna); q = scolpita(fa, (-3.3, -0.16, -1.25), (3.3, 9.5, 0.62), 0.072, 4300, cavo=0.8, luce=(0.03, 0.10, 0.25), terra=0.0, butta=lambda c: (c[:, 2] < -0.72) & (c[:, 1] < 6.0)); P = Pezzo().pelle(q); caso = np.random.default_rng(seme)
    # le foglie in cima ai rami e le barbe di lichene che pendono
    s = storto
    for a, b in (((1.2 * s, 7.8, -0.3), (3.0 * s, 8.1, -0.3)), ((-0.9 * s, 8.3, -0.6), (-2.5 * s, 9.3, -0.9)), ((0.2 * s, 8.6, -0.3), (0.5 * s, 9.5, -0.1))):
        k = 60; t = caso.random(k); p = V(*a) + (V(*b) - V(*a)) * t[:, None] + caso.normal(0, 0.24, (k, 3)); foglie(P, p, caso.normal(0, 0.7, (k, 3)) + V(0, -0.25, 0.2), 0.34, 0.42, seme + int(a[1] * 9))
    k = 16; t = caso.random(k); p = V(1.0 * s, 7.6, -0.3) + V(2.0 * s, 0.35, 0.0) * t[:, None] + caso.normal(0, 0.10, (k, 3)); foglie(P, p, np.tile(V(0, -1, 0), (k, 1)) + caso.normal(0, 0.05, (k, 3)), 0.95, 0.10, seme + 80, piega=(0.6, 0.9), arriccia=0.0)
    return P.sposta((0, 0, 0.22))                                                                                                  # il davanti esce dalla siepe quanto un pilastro


def _un_fungo(P, dove, alto, R, tipo, china=0.0, seme=1):
    """Un fungo gigante, al tornio: gambo a coste con l'anello strappato, cappello (tipo 0 = ombrello, 1 = campana) con le verruche, e sotto le lamelle una per una: sono la sua luce."""
    o = V(*dove); y0 = alto * (0.80 if tipo == 0 else 0.60); H = alto - y0; piega = V(china, 0, china * 0.6); caso = np.random.default_rng(seme)
    asse = lambda y: piega * (np.clip(y / y0, 0, 1.4) ** 1.6)[:, None] + V(0.05, 0, 0.03) * np.sin(y * 2.4 + seme)[:, None] * np.clip(y, 0, 1)[:, None]
    yy = np.linspace(-0.12, y0 + H * 0.45, 13); t = np.clip(yy / y0, 0, 1); r = (0.21 - 0.10 * t ** 0.7 + 0.13 * np.clip(1 - yy / 0.35, 0, 1.2) ** 2) * R + 0.05
    P_ = lambda q, A, J: o + (q + asse(q[:, 1]) + np.stack([np.cos(A), 0 * A, np.sin(A)], 1) * (0.016 * np.cos(A * 9 + q[:, 1] * 0.8) + 0.035 * (rumore(q, 2.2, seme) - 0.5))[:, None]); _giro(P, np.stack([r, yy], 1), 20, GAMBO, 0.45 + 0.55 * np.clip(yy / 0.5, 0, 1), 0.4, caso.random(), P_)
    esp = 2.4 if tipo == 0 else 1.7; giu = 0.11 if tipo == 0 else 0.17; sopra = lambda t: H * (1 - t ** esp) - giu * R * liscio(0.62, 1.03, t)
    onda = lambda A: 1 + 0.030 * np.sin(A * 5 + seme) + 0.018 * np.sin(A * 9 + seme * 2)
    verruche = caso.uniform(0, 1, (13, 3))
    def cap_(q, A, J):
        rr = np.hypot(q[:, 0], q[:, 2]); t = rr / R; b = np.zeros(len(q))
        for a, c, d in verruche:
            e = np.linalg.norm(q[:, [0, 2]] - V(np.cos(a * 6.283), np.sin(a * 6.283)) * (0.12 + 0.72 * c) * R, axis=1) / ((0.055 + 0.06 * d) * R); b += 0.035 * R * np.clip(1 - e, 0, 1) ** 0.5
        w = q * np.stack([onda(A), np.ones(len(A)), onda(A)], 1); w[:, 1] += b + 0.030 * R * np.sin(A * 3 + seme) * t ** 3; w[:, 1] *= 1.0; return o + w + V(0, y0, 0) + piega
    tt = np.array([0.0, 0.10, 0.22, 0.34, 0.46, 0.57, 0.68, 0.78, 0.87, 0.94, 0.985, 1.0]); prof = [(R * max(x, 0.004), sopra(x)) for x in tt] + [(R * 1.0, sopra(1.0) - 0.035 * R), (R * 0.965, sopra(1.0) - 0.050 * R), (R * 0.93, sopra(1.0) - 0.030 * R)]
    macchie = np.array([0.95] * 12 + [0.8, 0.6, 0.4]); k0 = len(P.q); _giro(P, prof, 44, CAPPELLO, macchie, 0.4, caso.random(), cap_, True)
    q = P.q[k0]; w = q[0] - o - V(0, y0, 0) - piega; alza = np.zeros(len(w))                                                        # B = quanto è verruca (fa luce anche di sopra)
    for a, c, d in verruche:
        e = np.linalg.norm(w[:, [0, 2]] - V(np.cos(a * 6.283), np.sin(a * 6.283)) * (0.12 + 0.72 * c) * R, axis=1) / ((0.055 + 0.06 * d) * R); alza = np.maximum(alza, np.clip(1.25 - e, 0, 1))
    q[2][:, 2] = alza
    # il soffitto delle lamelle e le lamelle
    sotto = lambda t: sopra(t) - (0.050 + 0.10 * np.clip(1 - t, 0, 1)) * R - 0.16 * H * np.clip(1 - t, 0, 1); dentro = lambda q, A, J: o + q * np.stack([onda(A), np.ones(len(A)), onda(A)], 1) + V(0, y0, 0) + piega
    ts = np.array([0.95, 0.70, 0.42, 0.13]); _giro(P, [(R * x, sotto(x)) for x in ts], 30, LAMELLE, [0.55, 0.5, 0.45, 0.35], 0.5, 0.2, dentro, True)
    quante = 46; p, n, f, pg = [], [], [], []; xs = np.array([0.13, 0.34, 0.56, 0.78, 0.955])
    for i in range(quante):
        g = i * 2 * np.pi / quante; e = V(np.cos(g), 0, np.sin(g)); l = V(-np.sin(g), 0, np.cos(g)); da = 0 if i % 2 == 0 else 2; b = len(p); on = float(onda(np.array([g]))[0])
        for x in xs[da:]:
            alt = 0.155 * R * np.sin(np.pi * np.clip(x, 0, 1) ** 0.85) ** 0.8 + 0.01; q0 = o + V(0, y0, 0) + piega + e * R * x * on; p += [q0 + V(0, sotto(x) + 0.01, 0), q0 + V(0, sotto(x) - alt, 0)]; n += [l, l * 0.8 - V(0, 0.6, 0)]; pg += [0.45, 1.0]
        for j in range(len(xs) - da - 1):
            a = b + j * 2; f += [(a, a + 1, a + 3), (a, a + 3, a + 2)]
    P.rete(np.array(p), np.array(n), LAMELLE, np.array(f), pg, 0.0, 0.5, None, 0.8)
    if tipo == 0:                                                                                                                 # l'anello, strappato
        ya = y0 * 0.76; r0 = 0.13 * R + 0.04; _giro(P, [(r0, ya + 0.05), (r0 + 0.10 * R, ya), (r0 + 0.20 * R, ya - 0.12 * R), (r0 + 0.17 * R, ya - 0.13 * R), (r0, ya - 0.01)], 26, GAMBO, [0.9, 1, 1, 0.7, 0.5], 0.5, 0.4, lambda q, A, J: o + q + asse(q[:, 1]) + V(0, 1, 0) * (0.05 * R * np.sin(A * 4 + seme) * (J > 1))[:, None], True)


def fungo(quali):
    P = Pezzo()
    for i, q in enumerate(quali):
        _un_fungo(P, *q, seme=11 + 7 * i)
    return P


def funghetti(seme, quanti, lungo=0.0):
    """Un ciuffo di funghi piccoli, fatti al tornio: il più alto arriva a mezzo metro. `lungo`: sparsi in fila contro un muro."""
    P = Pezzo(); caso = np.random.default_rng(seme); lati = 9
    for i in range(quanti):
        h = caso.uniform(0.14, 0.50) * (0.6 if i > quanti * 0.6 else 1.0); R = h * caso.uniform(0.36, 0.62); o = V(caso.uniform(-lungo, lungo) if lungo else caso.normal(0, 0.24), 0, caso.uniform(-0.06, 0.12) if lungo else caso.normal(0, 0.20)); china = caso.normal(0, 0.16, 2) * h; g = np.arange(lati) * 2 * np.pi / lati + caso.random()
        for m, prof in ((GAMBO, [(0.030 + 0.10 * R, -0.03, 0.0), (0.020 + 0.07 * R, h * 0.55, 0.5), (0.018 + 0.07 * R, h * 0.88, 1.0)]), (CAPPELLO, [(0.0, h * 1.10, 1.0), (R * 0.55, h * 1.05, 0.96), (R * 0.92, h * 0.90, 0.9), (R, h * 0.76, 0.86)]), (LAMELLE, [(R * 0.98, h * 0.765, 0.9), (R * 0.45, h * 0.84, 0.95), (0.02, h * 0.86, 1.0)])):
            p, n, uv, f = [], [], [], []
            for j, (r, y, t) in enumerate(prof):
                a, b = prof[max(j - 1, 0)], prof[min(j + 1, len(prof) - 1)]; d = V(b[0] - a[0], b[1] - a[1]); d /= np.linalg.norm(d) + 1e-9
                for k in g:
                    e = V(np.cos(k), 0, np.sin(k)); p.append(o + e * r + V(china[0] * t, y, china[1] * t)); n.append(e * d[1] * (1 if m == GAMBO else -1) + V(0, d[0] * (-1 if m == GAMBO else 1), 0)); uv.append((k / 6.2832 % 1, r / max(R, 0.01)))
            for j in range(len(prof) - 1):
                for k in range(lati):
                    a, b = j * lati + k, j * lati + (k + 1) % lati; f += [(a, b, b + lati), (a, b + lati, a + lati)]
            f = np.array(f); f = f if m == GAMBO else f[:, ::-1]; p, n = np.array(p), np.array(n); v = p[f]; giusto = np.einsum("ij,ij->i", np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]), n[f].sum(1)); f = np.where((giusto < 0)[:, None], f[:, ::-1], f); P.rete(p, n, m, f, 0.95 if m != GAMBO else np.repeat([0.45, 0.8, 0.9], lati), 0.0, 0.5 if m != CAPPELLO else np.repeat([0.5, 0.56, 0.70, 0.86], lati), uv, caso.random())
    return P


def stella_di_terra():
    """La bocca delle spore: un fungo a stella, otto lembi carnosi aperti per terra e in mezzo la vescia, col suo buco."""
    def fa(F):
        def lembi(p):
            r = np.hypot(p[:, 0], p[:, 2]); a = np.arctan2(p[:, 2], p[:, 0]); u = np.abs((a * 4 / np.pi) % 1 - 0.5) * 2; R = 1.55 * (1 - 0.62 * u ** 0.75) + 0.05 * np.sin(np.floor(a * 4 / np.pi) * 5.0); alto = 0.10 + 0.05 * np.sin(np.clip(r / 1.5, 0, 1) * np.pi) - 0.07 * liscio(0.9, 1.5, r) + 0.02 * np.cos(r * 16); return np.maximum(np.maximum(r - R, p[:, 1] - alto), -0.15 - p[:, 1]) * 0.6
        F.piu(lembi, (0, 0, 0), 1.75, 0.0, CAPPELLO, onda=lambda p: 0.02 * (rumore(p, 4.0, 5) - 0.5))
        F.ell((0, 0.17, 0), (0.50, 0.24, 0.50), 0.05, GAMBO, onda=lambda p: 0.02 * np.abs(np.sin(np.arctan2(p[:, 2], p[:, 0]) * 9)) + 0.03 * (rumore(p, 3.0, 9) - 0.5)); F.piu(lambda p: np.abs(np.hypot(np.hypot(p[:, 0], p[:, 2]) - 0.13, p[:, 1] - 0.42)) - 0.05, (0, 0.42, 0), 0.25, 0.03, GAMBO)
        F.meno(lambda p: np.hypot(p[:, 0], p[:, 2]) - 0.10, (0, 0.42, 0), 0.24, 0.02); F.ell((0, 0.33, 0), (0.14, 0.07, 0.14), 0.0, LAMELLE)
    return Pezzo().pelle(scolpita(fa, (-1.75, -0.18, -1.75), (1.75, 0.55, 1.75), 0.042, 1900, cavo=0.3, luce=(0.015, 0.04, 0.1), terra=0.0))


def cratere(seme=5):
    """In mezzo alla radura: qui era caduto un pezzo, e i funghi gli sono cresciuti attorno. Lian se l'è portato via: restano le zolle alzate, le radici strappate, le schegge piccole che non ha raccolto. Tutto
    sotto i quindici centimetri: ci si cammina sopra (il fosso, il solco e le orme li disegna il pavimento)."""
    P = Pezzo(); caso = np.random.default_rng(seme)
    n = 72; g = np.arange(n + 1) * 2 * np.pi / n; onda = lambda k, f0: sum(np.sin(g * j + f0 * j * 1.7 + j * j) / j ** 0.7 for j in k)
    alto = np.clip(0.062 + 0.050 * onda((2, 3, 5, 7), 1.0), -0.05, 0.17); raggio = 2.35 + 0.15 * onda((2, 3, 5, 9), 2.0); largo = 0.40 + 0.10 * onda((2, 5, 9), 3.0)                  # il labbro di terra: alto dieci centimetri, a tratti niente
    for u, m in ((np.linspace(-1, 0.05, 6), CORTECCIA), (np.linspace(0.05, 1, 5), MUSCHIO)):                                       # dentro la terra, fuori l'erba: due pelli, sennò fra una materia e l'altra ne esce una terza
        k = len(u); R = raggio[:, None] + u[None] * largo[:, None]; bozzi = 0.030 * np.sin(g[:, None] * 23 + u[None] * 5) * np.sin(g[:, None] * 13 - u[None] * 7) * (1 - u[None] ** 2); Y = alto[:, None] * (1 - np.abs(u[None] + 0.18) ** 1.7).clip(-0.6) * 1.25 + bozzi - 0.030 - 0.06 * (np.abs(u[None]) > 0.97)
        p = np.stack([np.cos(g)[:, None] * R, Y, np.sin(g)[:, None] * R], 2); nn = np.cross(np.gradient(p, axis=1), np.gradient(p, axis=0)); nn *= np.sign(nn[..., 1:2]); nn /= np.linalg.norm(nn, axis=2, keepdims=True); i_, j_ = np.meshgrid(np.arange(n), np.arange(k - 1), indexing="ij"); v0 = (i_ * k + j_).reshape(-1)
        f_ = np.concatenate([np.stack([v0, v0 + k + 1, v0 + 1], 1), np.stack([v0, v0 + k, v0 + k + 1], 1)]); c_ = p.reshape(-1, 3)[f_]; f_ = f_ if np.cross(c_[:, 1] - c_[:, 0], c_[:, 2] - c_[:, 0])[:, 1].mean() > 0 else f_[:, ::-1]
        P.rete(p.reshape(-1, 3), nn.reshape(-1, 3), m, f_, np.clip(0.45 + 4.0 * Y.reshape(-1), 0.3, 1.0), 0.0, np.clip(3.0 * Y.reshape(-1), 0, 0.6))
    for i in range(26):                                                                                                            # le zolle rotolate, e l'erba che pende dall'orlo
        g = caso.random() * 6.283; r = 2.35 + caso.normal(0, 0.42); k = caso.uniform(0.05, 0.13); c = V(np.cos(g) * r, k * 0.55 + (0.06 if abs(r - 2.35) < 0.3 else 0), np.sin(g) * r); blocco(P, (k, k * 0.72, k * 0.85), CORTECCIA, c, giro(1, caso.uniform(0, 360)) @ giro(0, caso.uniform(-35, 35)), k * 0.55, i + 60, 0.16, piega=0.8, caso=caso.random())
    k = 190; g = caso.random(k) * 6.283; r = np.interp(g, np.arange(n + 1) * 2 * np.pi / n, raggio) + np.abs(caso.normal(0, 0.24, k)) + 0.02; foglie(P, np.stack([np.cos(g) * r, np.interp(g, np.arange(n + 1) * 2 * np.pi / n, np.maximum(alto, 0)) * 0.6, np.sin(g) * r], 1), np.stack([np.cos(g) * 0.7 + caso.normal(0, 0.4, k), 0.75 + 0 * g, np.sin(g) * 0.7 + caso.normal(0, 0.4, k)], 1), 0.15, 0.34, 90, arriccia=0.40)
    for i in range(7):                                                                                                             # le radici strappate
        g = i * 0.9 + caso.normal(0, 0.2); e = V(np.cos(g), 0, np.sin(g)); r = caso.uniform(1.35, 1.75); P.filo([e * (r + 0.95) + V(0, 0.02, 0), e * (r + 0.5) + V(0, 0.10, 0), e * r + V(0.05 * np.sin(g * 5), 0.075, 0.05), e * (r - 0.28) + V(0, 0.15, 0)], [0.045, 0.038, 0.026, 0.008], CORTECCIA, 5, 2, 0.8)
    for i in range(13):                                                                                                            # le schegge che non ha raccolto
        g = caso.random() * 6.283; r = 1.9 * np.sqrt(caso.random()); k = caso.uniform(0.045, 0.115); c = V(np.cos(g) * r, k * 0.45, np.sin(g) * r); G = giro(1, caso.uniform(0, 360)) @ giro(0, caso.uniform(-75, 75)); p = np.array([(0, 1.5, 0), (0.8, 0.1, 0.1), (-0.1, 0.2, 0.75), (-0.8, -0.1, 0), (0.1, -0.1, -0.7), (0.1, -1.0, 0.1)]) * k @ G.T; f = np.array([(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)])
        P.rete((p[f] + c).reshape(-1, 3), np.repeat(np.cross(p[f][:, 1] - p[f][:, 0], p[f][:, 2] - p[f][:, 0]), 3, 0), ROTTA, np.arange(24).reshape(-1, 3), 1.0, 0.0, 0.8, None, caso.random())
    return P


# ------------------------------------------------------------------ il Viale dei Glicini
def _fogliame(P, dove, seme, lunga=0.30, larga=0.30, giu=-0.35):
    """Le foglie del glicine: lunghe e strette, che pendono."""
    caso = np.random.default_rng(seme); k = len(dove); return foglie(P, dove, caso.normal(0, 0.75, (k, 3)) + V(0, giu, 0), lunga, larga, seme + 1)


def _lungo(rami, quanti, seme, dal=0.3):
    """Punti a caso lungo dei rami (file di punti), dal tratto `dal` in poi."""
    caso = np.random.default_rng(seme); r = []
    for _ in range(quanti):
        q = np.asarray(rami[caso.integers(0, len(rami))], float); t = (dal + (1 - dal) * caso.random()) * (len(q) - 1); i = min(int(t), len(q) - 2); r.append(q[i] + (q[i + 1] - q[i]) * (t - i))
    return np.array(r)


def glicine(seme, vaso, raggio=3.5, alto=4.35, quanti=58):
    """Un glicine vecchio, a ombrello: due tronchi che si avvitano, i rami in fuori, i grappoli che pendono. Nel vaso di pietra c'è la sua scheggia, stretta dalle radici."""
    base = 0.42 if vaso else 0.0; P = Pezzo(); caso = np.random.default_rng(seme)
    def fa(F):
        for k in (0, 1):
            t = np.linspace(0, 1, 9); a = k * np.pi + t * 4.4 + seme; r = 0.27 * (1 - t) ** 0.8 + 0.09; F.cur(np.stack([np.cos(a) * r, base - 0.25 + (alto - 0.55 - base) * t, np.sin(a) * r], 1), 0.245 - 0.085 * t, 0.04, CORTECCIA, onda=lambda p: 0.030 * (np.abs(np.sin(np.arctan2(p[:, 2], p[:, 0]) * 4 + p[:, 1] * 2.2)) - 0.5) + 0.03 * (rumore(p, 4.0, seme) - 0.5))
        for i in range(6):                                                                                                         # le radici, che scavalcano il pezzo di luna
            a = i * np.pi / 3 + 0.4; c, s = np.cos(a), np.sin(a); R = 1.30 if vaso else 1.0; F.cur([(0.15 * c, base + 0.55, 0.15 * s), (0.45 * c, base + 0.26, 0.45 * s), (R * 0.75 * c + 0.12 * s, base + 0.12, R * 0.75 * s - 0.12 * c), (R * c, base - 0.12, R * s)], [0.17, 0.14, 0.095, 0.05], 0.09, CORTECCIA)
        if vaso:
            scheggia(F, (0.72, base + 0.02, 0.62), 0.56, [((0.5, 0.9, 0.4), 0.38), ((-0.8, 0.4, 0.3), 0.40), ((0.9, 0.1, -0.5), 0.42)], [((0.3, 0.3, 1), 0.16), ((0.7, 0.1, 0.8), 0.11), ((0.0, 0.6, 0.8), 0.10)], None, 0.17, seme)
    P.pelle(scolpita(fa, (-1.5, base - (0.12 if vaso else 0.28), -1.5), (1.5, alto - 0.2, 1.5), 0.055, 2300, cavo=0.7, luce=(0.02, 0.07, 0.2), terra=base)); rami = []
    for i in range(6):
        g = i * np.pi / 3 + caso.uniform(-0.25, 0.25); c, s = np.cos(g), np.sin(g); R = raggio * caso.uniform(0.86, 1.06); h = alto + caso.uniform(-0.1, 0.2); q = [(0.08 * c, alto - 0.75, 0.08 * s), (0.28 * R * c, h - 0.10, 0.28 * R * s), (0.62 * R * c + 0.2 * s, h + 0.12, 0.62 * R * s - 0.2 * c), (R * c, h - 0.22, R * s)]; P.filo(q, [0.150, 0.115, 0.075, 0.030], CORTECCIA, 6, 3, 0.75); rami.append(curva(q, [1] * 4, 4)[0])
        for v in (-1, 1):
            e = V(-s, 0, c) * v; o = V(*q[1]) * 0.45 + V(*q[2]) * 0.55; w = [o, o + e * 0.55 + V(c, 0.2, s) * 0.35, o + e * 1.05 * caso.uniform(0.8, 1.2) + V(c, 0.02, s) * 0.95]; P.filo(w, [0.062, 0.045, 0.018], CORTECCIA, 4, 2, 0.75); rami.append(curva(w, [1] * 3, 4)[0])
    da = _lungo(rami, quanti, seme + 1, 0.25); da = da[np.hypot(da[:, 0], da[:, 2]) > 0.9]; grappoli(P, da - V(0, 0.03, 0), caso.uniform(0.62, 1.30, len(da)), seme + 2); f = _lungo(rami, 230, seme + 3, 0.15); _fogliame(P, f + caso.normal(0, 0.14, f.shape) + V(0, 0.10, 0), seme + 4)
    if vaso:                                                                                                                       # il vaso: pietre a mezzaluna, la terra e un po' di verde
        for i in range(11):
            blocco(P, (1.62 * np.pi / 11 - 0.012, 0.30, 0.17), PIETRA, (0, 0.22, 0), None, 0.05, seme + i, 0.016, (3, 1, 1), attorno(1.62, i * 2 * np.pi / 11 + seme), lambda p: 0.5 + 0.5 * liscio(0.0, 0.3, p[:, 1]), (i * 0.37) % 1)
        _giro(P, [(0.02, 0.44), (0.9, 0.43), (1.52, 0.36)], 20, MUSCHIO, [0.6, 0.85, 0.45], 0.5, 0.5, None, True); a = caso.uniform(0, 6.283, 46); r = caso.uniform(0.75, 1.45, 46); foglie(P, np.stack([np.cos(a) * r, np.full(46, 0.40), np.sin(a) * r], 1), np.stack([np.cos(a) * 0.5, np.full(46, 1.0), np.sin(a) * 0.5], 1) + caso.normal(0, 0.4, (46, 3)), 0.24, 0.30, seme + 7, arriccia=0.4)
        a = caso.uniform(0, 6.283, 9); r = caso.uniform(0.9, 1.45, 9); fiori(P, np.stack([np.cos(a) * r, np.full(9, 0.56), np.sin(a) * r], 1), np.stack([np.cos(a) * 0.5, np.full(9, 1.0), np.sin(a) * 0.5], 1), 0.12, seme)
    return P


def drappo(seme):
    """Il glicine salito sulla siepe: il tralcio che ne segue la cima, e i grappoli davanti alle foglie. Una campata; niente sotto i due metri e mezzo."""
    P = Pezzo(); caso = np.random.default_rng(seme); x = np.linspace(-3.2, 3.2, 9); q = np.stack([x, 4.55 + 0.32 * np.sin(x * 1.3 + seme) + caso.normal(0, 0.08, 9), 0.20 + 0.07 * np.sin(x * 2 + seme)], 1); P.filo(q, np.linspace(0.085, 0.030, 9), CORTECCIA, 6, 3, 0.8); q2 = np.stack([x[1:7], 3.75 + 0.22 * np.cos(x[1:7] * 1.1 + seme), np.full(6, 0.24)], 1); P.filo(q2, np.linspace(0.055, 0.022, 6), CORTECCIA, 5, 2, 0.8); rami = [q, q, q2]
    da = _lungo(rami, 27, seme + 1, 0.0); grappoli(P, da + V(0, -0.04, 0.10) + caso.normal(0, 0.04, da.shape), caso.uniform(0.50, 1.10, len(da)), seme + 2, 0.16); f = _lungo(rami, 105, seme + 3, 0.0); _fogliame(P, f + caso.normal(0, 0.16, f.shape) * V(1, 1, 0.4) + V(0, 0.06, 0.08), seme + 4); return P


def pergola(seme, mezza=3.86):
    """Un arco della pergola, da muro a muro (largo otto metri): due montanti di legno curvo che si toccano in cima, i traversi, il glicine. Sotto i cinque metri, in mezzo, non pende niente."""
    P = Pezzo(); caso = np.random.default_rng(seme); archi = []
    for s in (-1, 1):
        blocco(P, (0.27, 0.24, 0.46), PIETRA, (s * (mezza - 0.12), 0.20, 0), None, 0.05, seme + 3 + s, 0.012, piega=lambda p: 0.6 + 0.4 * liscio(0, 0.4, p[:, 1]))
        for z in (-0.24, 0.24):
            q = [(s * (mezza - 0.10), 0.40, z), (s * (mezza - 0.02), 2.2, z * 1.05), (s * (mezza - 0.35), 4.0, z * 1.1), (s * (mezza - 1.35), 5.25, z * 1.1), (s * 1.2, 5.85, z), (0, 6.0, z * 0.6)]; P.filo(q, [0.125, 0.105, 0.100, 0.095, 0.085, 0.075], LEGNO, 7, 3, 0.9); archi.append(curva(q, [1] * 6, 3)[0])
    a, b = np.array(archi[1]), np.array(archi[0]); c, d = np.array(archi[3]), np.array(archi[2])
    for u, w in ((a, b), (c, d)):                                                                                                   # i pioli
        for i in range(5, len(u) - 1, 2):
            v = (u[i] - w[i]) * 0.28; P.filo([u[i] + v, w[i] - v], [0.048, 0.048], LEGNO, 5, 1, 0.9)
    for s in (-1, 1):                                                                                                              # il tronco del glicine che si avvita al montante
        t = np.linspace(0, 1, 9); g = t * 9 + seme; x = np.interp(t, [0, 0.45, 0.75, 1], [mezza - 0.14, mezza - 0.10, mezza - 0.75, mezza - 1.9]); y = np.interp(t, [0, 0.45, 0.75, 1], [0.0, 2.6, 4.75, 5.75]); P.filo(np.stack([s * x + 0.17 * np.cos(g), y, 0.30 * np.sin(g)], 1), np.linspace(0.115, 0.045, 9), CORTECCIA, 6, 3, 0.8)
    rami = [q[len(q) // 3:] for q in archi]; da = _lungo(rami, 74, seme + 1, 0.0); da = da[np.abs(da[:, 0]) > 1.55][:46]; corto = np.where(np.abs(da[:, 0]) > 2.5, 1.0, 0.62); grappoli(P, da + V(0, -0.08, 0) + caso.normal(0, 0.12, da.shape) * V(0.4, 0.2, 1), caso.uniform(0.60, 1.15, len(da)) * corto, seme + 2); f = _lungo(rami, 170, seme + 3, 0.0); _fogliame(P, f + caso.normal(0, 0.20, f.shape) * V(1, 0.6, 1.2) + V(0, 0.08, 0), seme + 4)
    return P


def _rovo(P, punti, raggi, seme, spina=0.15, fitte=5.0, lati=6):
    """Un rovo: il ramo, le spine d'oro, qualche foglia."""
    lungo = np.linalg.norm(np.diff(np.asarray(punti, float), axis=0), axis=1).sum(); P.filo(punti, raggi, CORTECCIA, lati, 4, 0.85); spine(P, punti, raggi, int(lungo * fitte), seme, spina); k = int(lungo * 3.2); f = _lungo([np.array(curva(punti, raggi, 4)[0])], k, seme + 1, 0.0); caso = np.random.default_rng(seme); return foglie(P, f + caso.normal(0, 0.06, f.shape), caso.normal(0, 1, f.shape), 0.21, 0.55, seme + 2)


def _bocciolo(P, dove, r, seme=0):
    """Un fiore di luna ancora chiuso: cinque petali avvolti a spirale."""
    o = V(*dove); t = np.linspace(0, 1, 13); prof = np.stack([r * (np.sin(np.pi * np.clip(t * 0.93 + 0.03, 0, 1)) ** 0.75) * (1.12 - 0.42 * t), r * (t * 2.35 - 0.95)], 1); piega = lambda A, J: 0.45 + 0.55 * np.abs(np.sin((A * 5 + t[J] * 5.5) / 2 + seme)) ** 0.6
    _giro(P, prof, 30, FIORE, piega, 0.5, 0.6, lambda q, A, J: o + q * (1 + 0.13 * (np.abs(np.sin((A * 5 + t[J] * 5.5) / 2 + seme)) ** 0.6 - 0.6))[:, None] ** V(1, 0, 1)); P.q[-1][3][:, 1] = np.repeat(0.10 + 0.62 * t, 30); g = np.arange(6) * np.pi / 3
    return foglie(P, o + np.stack([np.cos(g) * 0.10, 0 * g - r * 0.92, np.sin(g) * 0.10], 1), np.stack([np.cos(g), 0 * g + 0.75, np.sin(g)], 1), r * 1.25, 0.5, seme, arriccia=-0.25)


def cancello_spine():
    """Il Cancello delle Spine: due rovi, uno per parte, che si sono presi per mano; in mezzo, fra le spine, il bocciolo che fa da serratura. Largo sei metri; aperto, torna sotto terra."""
    P = Pezzo(); caso = np.random.default_rng(12); x = np.linspace(-2.95, 2.95, 9)
    for s in (-1, 1):                                                                                                              # i ceppi, contro i muri
        _rovo(P, [(s * 2.90, -0.2, 0.0), (s * 2.55, 0.9, 0.12), (s * 2.80, 2.2, -0.10), (s * 2.35, 3.5, 0.08), (s * 1.55, 4.45, 0.0), (s * 0.55, 4.75, 0.05), (-s * 0.45, 4.35, -0.06)], [0.27, 0.24, 0.21, 0.17, 0.13, 0.09, 0.05], 20 + s, 0.20, 5.5, 8)
        _rovo(P, [(s * 2.75, -0.2, 0.18), (s * 2.05, 0.7, -0.10), (s * 1.25, 1.10, 0.10), (s * 0.80, 1.95, -0.05), (s * 0.95, 2.85, 0.10), (s * 0.35, 3.60, -0.05), (-s * 0.70, 3.75, 0.08), (-s * 1.60, 3.30, 0.0)], [0.22, 0.19, 0.16, 0.14, 0.12, 0.10, 0.075, 0.035], 30 + s, 0.17, 6.0, 7)
        _rovo(P, [(s * 2.60, 1.35, 0.1), (s * 1.75, 1.75, -0.12), (s * 1.65, 2.60, 0.10), (s * 0.95, 3.30, 0.12), (s * 0.05, 3.10, 0.16), (-s * 0.65, 2.55, 0.18), (-s * 0.55, 1.80, 0.16)], [0.14, 0.13, 0.115, 0.10, 0.085, 0.07, 0.04], 40 + s, 0.15, 6.5, 6)
        _rovo(P, [(s * 1.95, -0.2, -0.1), (s * 1.30, 0.45, 0.12), (s * 0.30, 0.62, -0.05), (-s * 0.60, 1.05, 0.10), (-s * 1.45, 0.75, -0.08), (-s * 2.30, 1.15, 0.05)], [0.16, 0.14, 0.12, 0.10, 0.08, 0.05], 50 + s, 0.15, 6.0, 6)
    _bocciolo(P, (0, 2.42, 0.05), 0.46, 2)
    for x, y, r in ((-1.75, 3.10, 0.15), (1.60, 1.35, 0.14), (2.35, 2.65, 0.13), (-2.10, 1.55, 0.14), (0.75, 4.30, 0.15), (-0.85, 0.95, 0.13)):
        _bocciolo(P, (x, y, 0.20), r, int(x * 10) + 40)
    return P


def frana_rovi(seme):
    """La strada chiusa: la porta a luna presa dai rovi, con un tronco caduto di traverso e la scheggia che lo ha buttato giù. Riempie il cerchio (raggio 3,6 a due metri da terra)."""
    P = Pezzo(); caso = np.random.default_rng(seme)
    def fa(F):
        F.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 2.0) - 3.72, np.abs(p[:, 2] + 0.55) - 0.20 - 0.22 * rumore(p, 1.3, seme)) * 0.8, (0, 2.0, -0.55), 3.9, 0.0, FOGLIA, onda=lambda p: 0.22 * (rumore(p, 1.1, seme + 1) - 0.5) + 0.10 * (rumore(p, 3.2, seme + 2) - 0.5))
        F.cur([(-3.1, 3.35, -0.10), (-1.6, 2.45, 0.08), (0.3, 1.50, 0.12), (2.0, 0.65, 0.10), (3.0, 0.05, 0.05)], [0.24, 0.32, 0.37, 0.42, 0.50], 0.02, CORTECCIA, onda=lambda p: 0.05 * (np.abs(np.sin(np.arctan2(p[:, 2], p[:, 1] - 1.6 + 0.5 * p[:, 0]) * 6 + rumore(p, 1.5, 7) * 3)) - 0.5) + 0.03 * (rumore(p, 5.0, 8) - 0.5))
        scheggia(F, (-1.15, 0.62, -0.10), 0.98, [((0.4, 0.9, 0.5), 0.55), ((-0.9, 0.4, 0.2), 0.66), ((0.3, -1, 0.2), 0.62), ((0.9, -0.1, -0.1), 0.72)], [((0.1, 0.2, 1.0), 0.24), ((-0.45, -0.1, 1), 0.17), ((0.5, -0.25, 1), 0.15), ((-0.15, -0.45, 0.9), 0.12)], None, 0.16, seme)
    P.pelle(scolpita(fa, (-3.75, -0.10, -0.95), (3.75, 5.75, 0.95), 0.080, 3600, cavo=0.9, luce=(0.04, 0.12, 0.3), terra=0.0, butta=lambda c: c[:, 2] < -0.72))
    for i, q in enumerate(([(-3.3, 0.0, 0.10), (-2.6, 1.5, 0.35), (-1.2, 2.8, 0.30), (0.6, 3.3, 0.38), (2.2, 2.7, 0.30), (3.1, 1.6, 0.20)], [(3.2, 0.2, 0.12), (2.5, 1.9, 0.32), (1.4, 3.4, 0.25), (-0.2, 4.3, 0.30), (-1.9, 4.2, 0.22), (-2.9, 3.3, 0.10)], [(-2.9, 2.2, 0.15), (-1.7, 1.4, 0.40), (0.0, 0.75, 0.52), (1.5, 1.9, 0.48), (2.4, 3.6, 0.25)], [(1.1, 0.0, 0.40), (0.5, 1.2, 0.44), (1.0, 2.5, 0.42), (0.2, 3.9, 0.30), (0.9, 5.0, 0.15)], [(-0.6, 0.0, 0.42), (-1.6, 1.0, 0.46), (-2.2, 2.6, 0.42), (-1.3, 3.8, 0.28), (-1.6, 4.9, 0.10)])):
        _rovo(P, q, np.linspace(0.13, 0.05, len(q)) * (1.15 if i < 2 else 0.9), seme + i * 3, 0.15, 5.0, 6)
    k = 210; a = caso.uniform(0, 6.283, k); r = 3.45 * np.sqrt(caso.random(k)); foglie(P, np.stack([np.cos(a) * r, np.maximum(2.0 + np.sin(a) * r, 0.1), caso.uniform(-0.45, -0.12, k)], 1), caso.normal(0, 0.8, (k, 3)) + V(0, -0.2, 0.7), 0.24, 0.55, seme + 30); k = 9; a = caso.uniform(0, 6.283, k); r = 2.7 * np.sqrt(caso.random(k)); fiori(P, np.stack([np.cos(a) * r, 2.2 + np.sin(a) * r * 0.9, np.full(k, 0.28)], 1), np.tile(V(0, 0.3, 1), (k, 1)), 0.15, seme); return P


def ciuffo(seme):
    """Dove manca un pezzo dell'intarsio qualcosa è cresciuto: un ciuffo basso (trenta centimetri), felci e fiori di luna."""
    P = Pezzo(); caso = np.random.default_rng(seme); k = 34; a = caso.uniform(0, 6.283, k); r = 0.75 * np.sqrt(caso.random(k)); foglie(P, np.stack([np.cos(a) * r, 0 * a, np.sin(a) * r], 1), np.stack([np.cos(a) * 0.7, 0 * a + 0.8, np.sin(a) * 0.7], 1) + caso.normal(0, 0.25, (k, 3)), 0.27, 0.28, seme + 1, arriccia=0.45); k = 8; a = caso.uniform(0, 6.283, k); r = 0.7 * np.sqrt(caso.random(k)); return fiori(P, np.stack([np.cos(a) * r, caso.uniform(0.14, 0.26, k), np.sin(a) * r], 1), np.stack([np.cos(a) * 0.4, 0 * a + 1, np.sin(a) * 0.4], 1), 0.10, seme)


def petalo():
    """Un petalo che cade (lo muove lo shader)."""
    P = Pezzo(); return foglie(P, np.array([[0.0, 0.0, -0.05]]), np.array([[0.0, 0.0, 1.0]]), 0.125, 0.86, 1, GRAPPOLO, (0.9, 1.0), 0.25, 0.0)


# ------------------------------------------------------------------ il Campo dei Senza Luna, lo stagno, la cappella
def _ruvida(f, seme, a=2.6, b=7.0):
    return lambda p: f * (rumore(p, a, seme) - 0.5) + f * 0.55 * (rumore(p, b, seme + 1) - 0.5)


def lapide(seme, tipo):
    """La pietra di uno dei Senza Luna: in alto la conca dove andava la sua scheggia, vuota. «c» è l'unica che ce l'ha ancora; «b» si è spezzata."""
    n = _ruvida(0.030, seme)
    def fa(F):
        F.sca((0, 0.09, 0.02), (0.66, 0.17, 0.42), 0.06, m=PIETRA, onda=n); F.sca((0, 0.30, 0), (0.54, 0.09, 0.30), 0.05, m=PIETRA, onda=_ruvida(0.02, seme + 4))
        def lastra(p):
            x, y, z = p[:, 0], p[:, 1], np.abs(p[:, 2]); largo = 0.47 - 0.04 * np.clip((y - 0.3) / 1.2, 0, 1); lato = np.where(y > 1.24, np.hypot(x, y - 1.24) - 0.44, np.abs(x) - largo); d = np.maximum(np.maximum(lato, 0.28 - y), z - 0.145)
            return np.maximum(d, (y - 1.18 - 0.62 * x + 0.10 * (rumore(p, 4.0, seme) - 0.5)) * 0.85) if tipo == "b" else d
        F.piu(lastra, (0, 0.95, 0), 0.95, 0.0, PIETRA, onda=n)
        F.piu(lambda p: np.hypot(np.hypot(p[:, 0], p[:, 1] - 1.20) - 0.315, p[:, 2] - 0.140) - 0.036 + (0.2 * np.clip(p[:, 1] - 1.14 - 0.62 * p[:, 0], 0, 1) if tipo == "b" else 0.0), (0, 1.20, 0.14), 0.40, 0.02, PIETRA); F.meno(lambda p: np.linalg.norm(p - V(0, 1.20, 0.20), axis=1) - 0.285, (0, 1.20, 0.2), 0.32, 0.02)
        for i in range(3):                                                                                                         # il nome, in tre righe di segni
            x = -0.20 + 0.20 * i
            for j in range(3 - (i == 2)):
                y = 0.74 - 0.145 * j; g = (i * 5 + j * 3 + seme) % 4; F.meno((lambda p, x=x, y=y: np.maximum(np.abs(np.hypot(p[:, 0] - x, p[:, 1] - y) - 0.045) - 0.014, np.abs(p[:, 2] - 0.15) - 0.03)) if g < 2 else (lambda p, x=x, y=y, g=g: np.maximum(np.maximum(np.abs(p[:, 0] - x) - (0.055 if g == 2 else 0.015), np.abs(p[:, 1] - y) - (0.015 if g == 2 else 0.055)), np.abs(p[:, 2] - 0.15) - 0.03)), (x, y, 0.15), 0.08, 0.01)
        if tipo == "c":
            scheggia(F, (0, 1.20, 0.10), 0.27, [((0.5, 0.7, 0.5), 0.16), ((-0.6, 0.3, 0.7), 0.20), ((0.1, -0.9, 0.5), 0.18)], [((-0.15, 0.1, 1), 0.08), ((0.4, -0.2, 0.9), 0.06), ((0.1, 0.5, 0.9), 0.05)], None, 0.2, seme)
        if tipo == "b":                                                                                                            # il pezzo caduto, appoggiato al piede
            G = giro(0, -74) @ giro(2, 28); F.piu(lambda p: (lambda w: np.maximum(np.maximum(np.hypot(w[:, 0], w[:, 1]) - 0.40, np.abs(w[:, 2]) - 0.13), 0.02 - w[:, 1] - 0.4 * w[:, 0]))((p - V(0.36, 0.30, 0.52)) @ G), (0.36, 0.30, 0.52), 0.48, 0.0, PIETRA, onda=n)
    P = Pezzo().pelle(scolpita(fa, (-0.78, -0.24, -0.50), (0.86, 1.82, 0.98), 0.036, 1900, cavo=0.4, luce=(0.012, 0.04, 0.12), terra=0.0)); caso = np.random.default_rng(seme)
    _giro(P, [(0.055, 0.30), (0.115, 0.36), (0.125, 0.42), (0.105, 0.42), (0.03, 0.365)], 12, COCCIO, [0.6, 0.9, 1.0, 0.7, 0.4], 0.5, 0.4, lambda q, A, J: q + V(-0.24 if tipo != "b" else -0.36, 0.02, 0.33 - 0.06 * (tipo == "b")))                                            # la ciotola di chi viene a trovarli
    k = 30; a = caso.uniform(0, 6.283, k); dove = np.stack([np.cos(a) * 0.72, 0 * a, np.sin(a) * 0.46 + 0.02], 1); foglie(P, dove, np.stack([np.cos(a) * 0.55, 0 * a + 0.8, np.sin(a) * 0.55], 1) + caso.normal(0, 0.25, (k, 3)), 0.24, 0.22, seme + 5, arriccia=0.45)
    if tipo != "b":
        k = 5; a = caso.uniform(0.3, 2.8, k); fiori(P, np.stack([np.cos(a) * 0.66, 0.20 + 0.08 * caso.random(k), np.sin(a) * 0.46], 1), np.stack([np.cos(a) * 0.4, 0 * a + 0.8, np.sin(a) * 0.6], 1), 0.085, seme)
    return P


def albero_appeso(seme=4):
    """L'albero secco del Campo: chi viene a trovare i Senza Luna ci lega un filo con un frammento, il più piccolo che ha trovato, perché ne abbiano uno in tanti."""
    def fa(F):
        F.cur([(0, -0.25, 0), (0.16, 0.9, 0.05), (-0.12, 1.9, 0.10), (0.18, 2.9, -0.02), (0.05, 3.6, 0.0)], [0.50, 0.38, 0.32, 0.27, 0.22], 0.0, CORTECCIA, onda=lambda p: 0.060 * (np.abs(np.sin(np.arctan2(p[:, 2], p[:, 0]) * 3.5 + p[:, 1] * 1.6)) ** 0.7 - 0.6) + 0.04 * (rumore(p * V(1, 0.5, 1), 4.0, 3) - 0.5))
        for i in range(6):
            a = i * 1.05 + 0.3; c, s = np.cos(a), np.sin(a); R = 1.05 + 0.15 * (i % 2); F.cur([(0.18 * c, 0.50, 0.18 * s), (0.50 * c, 0.20, 0.50 * s), (0.8 * R * c - 0.15 * s, 0.06, 0.8 * R * s + 0.15 * c), (R * 1.15 * c, -0.14, R * 1.15 * s)], [0.24, 0.17, 0.11, 0.05], 0.12, CORTECCIA)
        F.meno(lambda p: np.linalg.norm((p - V(0.05, 1.45, 0.42)) / V(1, 1.7, 1), axis=1) - 0.17, (0.05, 1.45, 0.42), 0.32, 0.05)                              # il cavo nel tronco
        scheggia(F, (0.04, 1.40, 0.26), 0.13, [((0.5, 0.8, 0.4), 0.08), ((-0.5, 0.2, 0.8), 0.09)], [((0.1, 0.1, 1), 0.04)], None, 0.2, 9)
    P = Pezzo().pelle(scolpita(fa, (-1.35, -0.26, -1.35), (1.35, 3.7, 1.35), 0.055, 2500, cavo=0.7, luce=(0.02, 0.06, 0.18), terra=0.0)); caso = np.random.default_rng(seme); rami = []
    def ramo(o, v, lungo, r, resto):
        o = V(*o); v = V(*v) / np.linalg.norm(V(*v)); q = [o]
        for i in range(4):
            v = v + caso.normal(0, 0.26, 3) + V(0, 0.10 if resto > 1 else -0.10, 0); v /= np.linalg.norm(v); q.append(q[-1] + v * lungo / 4)
        P.filo(q, np.linspace(r, r * 0.38, 5), CORTECCIA, 6 if resto > 1 else 4, 2 if resto > 0 else 1, 0.8); rami.append(np.array(q))
        if resto > 0:
            for i in (2, 3, 4) if resto > 1 else (2, 4):
                e = np.cross(v, caso.normal(0, 1, 3)); ramo(q[i], v * 0.7 + e * 0.75 + V(0, 0.15, 0), lungo * caso.uniform(0.50, 0.70), r * (0.62 - 0.07 * i), resto - 1)
    for i in range(5):
        a = i * 1.257 + 0.5; ramo((0.05, 2.9 + 0.15 * i, 0), (np.cos(a), 0.85, np.sin(a)), 2.3, 0.150, 2)
    bassi = [q for q in rami if len(q)]; da = _lungo(bassi, 60, seme, 0.5); da = da[(da[:, 1] > 2.9) & (np.hypot(da[:, 0], da[:, 2]) > 0.8)][:26]
    for d in da:                                                                                                                   # i fili, e in fondo il frammento
        l = caso.uniform(0.45, min(1.3, d[1] - 2.35)); w = d + V(caso.normal(0, 0.02), -l, caso.normal(0, 0.02)); P.filo([d, w], [0.007, 0.007], LEGNO, 3, 1, 0.9, 0.0); r = caso.uniform(0.055, 0.095); G = giro(1, caso.uniform(0, 360)) @ giro(0, caso.uniform(-30, 30)); p = np.array([(0, 1.5, 0), (0.8, 0.1, 0.1), (-0.1, 0.2, 0.75), (-0.8, -0.1, 0), (0.1, -0.1, -0.7), (0.1, -1.0, 0.1)]) * r @ G.T
        f = np.array([(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)]); P.rete((p[f] + w).reshape(-1, 3), np.repeat(np.cross(p[f][:, 1] - p[f][:, 0], p[f][:, 2] - p[f][:, 0]), 3, 0), ROTTA, np.arange(24).reshape(-1, 3), 1.0, 0.0, 0.8, None, caso.random())
    return P


def muro_vuoti():
    """Il muro dei nomi: file di conche rotonde, una per ognuno, quasi tutte vuote. In due c'è ancora un frammento."""
    n = _ruvida(0.035, 7); piene = {(1, 3), (0, 7), (2, 5)}; P = Pezzo(); caso = np.random.default_rng(5)
    def fa(F):
        F.sca((0, 0.09, -0.20), (3.62, 0.49, 0.42), 0.05, m=PIETRA, onda=n); F.sca((0, 1.70, -0.26), (3.62, 1.36, 0.36), 0.03, m=PIETRA, onda=n); F.sca((0, 3.16, -0.22), (3.62, 0.12, 0.47), 0.05, m=PIETRA, onda=_ruvida(0.05, 9, 1.4, 5.0))
        def conche(p):
            i = np.clip(np.round(p[:, 0] / 0.66 - 0.5), -5, 4); j = np.clip(np.round((p[:, 1] - 1.0) / 0.74), 0, 2); return np.linalg.norm((p - np.stack([(i + 0.5) * 0.66, 1.0 + j * 0.74, np.full(len(p), 0.13)], 1)) / V(1, 1, 1.15), axis=1) - 0.225
        def anelli(p):
            i = np.clip(np.round(p[:, 0] / 0.66 - 0.5), -5, 4); j = np.clip(np.round((p[:, 1] - 1.0) / 0.74), 0, 2); return np.hypot(np.hypot(p[:, 0] - (i + 0.5) * 0.66, p[:, 1] - 1.0 - j * 0.74) - 0.262, p[:, 2] - 0.095) - 0.036
        F.piu(anelli, (0, 1.75, 0.1), 4.0, 0.02, PIETRA); F.meno(conche, (0, 1.75, 0.13), 4.0, 0.015)
    P.pelle(scolpita(fa, (-3.42, -0.24, -0.30), (3.42, 3.36, 0.42), 0.050, 3000, cavo=0.35, luce=(0.015, 0.05, 0.14), terra=0.0, butta=lambda c: (np.abs(c[:, 0]) > 3.42) | (c[:, 2] < -0.12) & (c[:, 1] < 3.0)))
    for j, i in piene:
        o = V((i - 5 + 0.5) * 0.66, 0.92 + j * 0.74, 0.03); G = giro(1, i * 50) @ giro(2, j * 40); p = np.array([(0, 1.2, 0), (0.9, 0.1, 0.2), (0, 0.2, 0.9), (-0.9, 0.0, 0.1), (0, -0.1, -0.7), (0.1, -0.8, 0.1)]) * 0.115 @ G.T; f = np.array([(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)]); P.rete((p[f] + o).reshape(-1, 3), np.repeat(np.cross(p[f][:, 1] - p[f][:, 0], p[f][:, 2] - p[f][:, 0]), 3, 0), ROTTA, np.arange(24).reshape(-1, 3), 1.0, 0.0, 0.8)
    k = 90; x = caso.choice([-2.6, -0.9, 1.8, 2.9], k) + caso.normal(0, 0.30, k); foglie(P, np.stack([x, 3.28 - np.abs(caso.normal(0, 0.45, k)), caso.uniform(0.22, 0.32, k)], 1), caso.normal(0, 0.5, (k, 3)) + V(0, -0.6, 0.5), 0.17, 0.66, 31); return P


def _muro_a_corsi(P, seme, cima, finestra=None, alto=0.52):
    """Un muro di pietre a corsi, con i giunti sfalsati; `cima(x)`: fin dove sta ancora su."""
    caso = np.random.default_rng(seme); y = -0.05; fila = 0
    while y < 6.0:
        h = alto * caso.uniform(0.86, 1.14); x = -3.44 - (0.0 if fila % 2 else caso.uniform(0.3, 0.8))
        while x < 3.40:
            l = caso.uniform(0.85, 1.55); a, b = max(x, -3.44), min(x + l, 3.44); c = (a + b) / 2
            if b - a > 0.18 and y + h * 0.6 < cima(c) and (finestra is None or np.hypot(c - finestra[0], y + h / 2 - finestra[1]) > finestra[2]):
                blocco(P, ((b - a) / 2 - 0.006, h / 2 - 0.006, 0.31), PIETRA, (c, y + h / 2, -0.17 + caso.normal(0, 0.018)), giro(1, caso.normal(0, 0.5)) @ giro(2, caso.normal(0, 0.4)), 0.040, int(caso.integers(1, 999)), 0.012, piega=lambda p: 0.62 + 0.38 * liscio(0.0, 0.6, p[:, 1]), caso=caso.random())
            x += l
        y += h; fila += 1


def _macerie(P, seme, quante, x0, x1, z=0.22):
    caso = np.random.default_rng(seme)
    for i in range(quante):
        k = caso.uniform(0.12, 0.27); blocco(P, (k * caso.uniform(0.9, 1.6), k * 0.75, k), PIETRA, (caso.uniform(x0, x1), k * 0.55 * (1 + (i % 4 == 3)), z + caso.uniform(-0.12, 0.10)), giro(1, caso.uniform(0, 180)) @ giro(2, caso.normal(0, 14)), 0.045, i + seme, 0.03, piega=0.8, caso=caso.random())


def muro_cappella(quale):
    """I muri della cappella: «a» con la finestra a luna, «b» crollato a sella, «c» crollato da una parte."""
    P = Pezzo(); caso = np.random.default_rng(ord(quale))
    if quale == "a":
        _muro_a_corsi(P, 3, lambda x: 5.15 + 0.35 * np.sin(x * 2.3) - 0.9 * liscio(2.0, 3.3, x), (0, 3.0, 1.42))
        for i in range(14):                                                                                                        # la finestra: conci, e dentro la falce di pietra che la divide
            blocco(P, (1.30 * np.pi / 14 - 0.008, 0.21, 0.36), PIETRA, (0, 0, -0.15), None, 0.045, i + 9, 0.012, (2, 1, 1), attorno(1.30, i * 2 * np.pi / 14, "muro", (0, 3.0, 0)), 0.9, (i * 0.4) % 1)
        t = np.linspace(-0.62, 0.62, 13) * np.pi; P.filo(np.stack([-0.18 + 0.80 * np.cos(t) * 0.9, 3.0 + 1.02 * np.sin(t) * 0.98, np.full(13, -0.15)], 1), 0.05 + 0.075 * np.cos(t / 1.25) ** 2, PIETRA, 7, 1, 0.9)
        for g in (0.9, 2.2, 4.1, 5.3):
            P.filo([(np.cos(g) * 0.55, 3.0 + np.sin(g) * 0.55, -0.15), (np.cos(g) * 1.12, 3.0 + np.sin(g) * 1.12, -0.15)], [0.035, 0.045], PIETRA, 5, 1, 0.9)
        giu = [(-2.7, 5.0, 1.0), (2.2, 4.9, 1.0)]
    elif quale == "b":
        _muro_a_corsi(P, 5, lambda x: 2.05 + 0.30 * np.abs(x) ** 1.9 + 0.25 * np.sin(x * 5)); _macerie(P, 6, 13, -1.7, 1.6); giu = [(-2.6, 4.6, 0.7), (2.9, 4.7, 0.8)]
    else:
        _muro_a_corsi(P, 8, lambda x: 3.35 - 0.62 * x + 0.3 * np.sin(x * 4)); _macerie(P, 9, 10, 0.4, 3.0); giu = [(-2.4, 4.7, 1.1)]
    for x, y, l in giu:                                                                                                            # l'edera
        k = 70; foglie(P, np.stack([x + caso.normal(0, 0.42, k), y - np.abs(caso.normal(0, l * 0.8, k)), caso.uniform(0.17, 0.27, k)], 1), caso.normal(0, 0.55, (k, 3)) + V(0, -0.6, 0.6), 0.19, 0.68, int(x * 10) + 60)
    x = caso.uniform(-3.1, 3.1, 24); foglie(P, np.stack([x, 0 * x, 0 * x + 0.22], 1), np.stack([caso.normal(0, 0.6, 24), 0 * x + 0.8, 0 * x + 0.3], 1), 0.30, 0.22, 70, arriccia=0.45); return P


def altare():
    """L'altare della cappella: due gradini, la mensa, e dietro il disco di pietra spezzato. Nella coppa c'è dell'acqua, e ci si è fermata una scheggia che nessuno ha saputo a chi dare."""
    P = Pezzo(); n = _ruvida(0.03, 4)
    for i in range(12):
        blocco(P, (1.22 * np.pi / 12 - 0.006, 0.12, 0.30), PIETRA, (0, 0.06, 0), None, 0.04, i, 0.012, (2, 1, 1), attorno(1.22, i * np.pi / 6), lambda p: 0.6 + 0.4 * liscio(0, 0.18, p[:, 1]), (i * 0.37) % 1)
    _giro(P, [(0.02, 0.17), (0.98, 0.17)], 24, PIETRA, [0.8, 0.7], 0.5, 0.3, None, True); blocco(P, (0.80, 0.09, 0.52), PIETRA, (0, 0.26, 0), None, 0.03, 31, 0.008); blocco(P, (0.58, 0.32, 0.32), PIETRA, (0, 0.66, 0), None, 0.05, 32, 0.010, piega=lambda p: 0.55 + 0.45 * liscio(0.3, 0.7, p[:, 1])); blocco(P, (0.94, 0.085, 0.54), PIETRA, (0, 1.05, 0), None, 0.04, 33, 0.012)
    def fa(F):
        def disco(p):                                                                                                              # dietro: la luna di pietra, con uno spacco e un pezzo in meno
            x, y = p[:, 0], p[:, 1] - 2.35; r = np.hypot(x, y); d = np.maximum(r - 1.12, np.abs(p[:, 2] + 0.62) - 0.12 - 0.05 * np.sqrt(np.clip(1 - (r / 1.12) ** 2, 0, 1))); crepa = np.abs(x * 0.86 + y * 0.5 + 0.09 * np.sin(y * 6) - 0.12) - 0.030; return np.maximum(np.maximum(d, -crepa), (y * 0.75 - x * 0.66 - 0.72 + 0.10 * (rumore(p, 3.0, 5) - 0.5)))
        F.piu(disco, (0, 2.35, -0.62), 1.25, 0.0, LUNA, onda=n); F.sca((0, 1.16, -0.62), (0.52, 0.20, 0.22), 0.05, 0.03, PIETRA, onda=n)
        for x, y, r in ((-0.45, 2.75, 0.24), (0.30, 2.05, 0.30), (-0.42, 1.95, 0.17), (0.62, 2.55, 0.15), (0.0, 2.62, 0.12)):
            F.meno(lambda p, x=x, y=y, r=r: np.linalg.norm(p - V(x, y, -0.42 + 0.55 * r), axis=1) - r, (x, y, -0.4), r * 1.2, 0.03)
        _coppa = lambda p: np.maximum(np.abs(np.linalg.norm((p - V(0, 1.52, 0.02)) * V(1, 1.25, 1), axis=1) - 0.30) - 0.032, p[:, 1] - 1.53); F.piu(_coppa, (0, 1.40, 0.02), 0.36, 0.0, COCCIO); F.cap((0, 1.13, 0.02), (0, 1.24, 0.02), 0.13, 0.075, 0.03, COCCIO)
        scheggia(F, (0.02, 1.52, 0.02), 0.19, [((0.5, 0.9, 0.3), 0.09), ((-0.8, 0.3, 0.3), 0.12)], [((0.1, 0.2, 1), 0.05), ((-0.4, 0.1, 0.9), 0.05)], None, 0.2, 3)
    P.pelle(scolpita(fa, (-1.25, 1.02, -0.95), (1.25, 3.55, 0.45), 0.042, 2600, cavo=0.4, luce=(0.012, 0.05, 0.14)))
    for x, z, r, h in ((-0.62, 0.20, 0.060, 0.12), (-0.46, 0.30, 0.050, 0.09), (0.58, 0.24, 0.065, 0.10), (0.70, 0.02, 0.045, 0.16)):                                         # tazze e vasetti lasciati
        _giro(P, [(r * 0.6, 1.135), (r, 1.135 + h * 0.45), (r * 0.9, 1.135 + h), (r * 0.72, 1.135 + h), (0.01, 1.135 + h * 0.5)], 10, COCCIO, [0.6, 0.95, 1, 0.6, 0.35], 0.5, r * 10 % 1, lambda q, A, J, x=x, z=z: q + V(x, 0, z))
    caso = np.random.default_rng(2); k = 16; a = caso.uniform(0, 3.14, k); foglie(P, np.stack([caso.uniform(-0.8, 0.8, k), np.full(k, 1.15), caso.uniform(0.25, 0.48, k)], 1), np.stack([np.cos(a), 0 * a + 0.12, np.sin(a)], 1), 0.13, 0.7, 5, GRAPPOLO, tinta=caso.random(k), mosso=0.0); return P


def riva(seme):
    """L'orlo dello stagno, visto dalla riva: sassi tondi, canne, foglie di iris. Tre metri; sta tutto dalla parte dell'acqua."""
    P = Pezzo(); caso = np.random.default_rng(seme); x = -1.62
    while x < 1.5:
        l = caso.uniform(0.34, 0.72); h = caso.uniform(0.14, 0.26); blocco(P, (l / 2, h, caso.uniform(0.22, 0.34)), PIETRA, (x + l / 2, h - 0.12, -0.16 + caso.normal(0, 0.05)), giro(1, caso.normal(0, 16)) @ giro(2, caso.normal(0, 6)), h * 0.72, int(x * 100) + seme + 400, 0.035, piega=lambda p: 0.55 + 0.45 * liscio(-0.1, 0.2, p[:, 1]), caso=caso.random()); x += l * 0.94
    for c in caso.uniform(-1.3, 1.3, 3):                                                                                           # i ciuffi: foglie a spada, e due o tre pannocchie
        k = int(caso.integers(13, 19)); g = caso.uniform(0, 6.283, k); r = 0.20 * np.sqrt(caso.random(k)); foglie(P, np.stack([c + np.cos(g) * r, np.full(k, -0.50), -0.52 + np.sin(g) * r], 1), np.stack([np.cos(g) * 0.20, 0 * g + 1, np.sin(g) * 0.20], 1), caso.uniform(1.1, 1.75, k), 0.050, seme + int(c * 50) + 90, arriccia=0.16)
        for i in range(2):
            q = V(c + caso.normal(0, 0.12), -0.5, -0.55 + caso.normal(0, 0.08)); w = q + V(caso.normal(0, 0.10), caso.uniform(1.5, 1.95), caso.normal(0, 0.10)); P.filo([q, (q + w) / 2 + V(0.02, 0, 0), w], [0.012, 0.011, 0.008], GAMBO, 4, 1, 0.8, 0.3); u = (w - q) / np.linalg.norm(w - q); P.filo([w - u * 0.34, w - u * 0.32, w - u * 0.12, w - u * 0.10], [0.012, 0.038, 0.036, 0.008], CORTECCIA, 7, 1, 0.9, 0.5)
    return P


def sponda_assi():
    """L'orlo della passerella, tre metri: la trave, il palo che scende nell'acqua, la corda doppia che pende fino al palo dopo."""
    P = Pezzo(); blocco(P, (1.57, 0.09, 0.09), LEGNO, (0, -0.03, -0.06), None, 0.02, 3, 0.010, (3, 1, 1)); blocco(P, (1.57, 0.10, 0.07), LEGNO, (0, -0.30, -0.10), None, 0.02, 4, 0.008)
    P.filo([(-1.55, -2.2, -0.10), (-1.54, 0.3, -0.08), (-1.55, 1.12, -0.09)], [0.105, 0.095, 0.085], LEGNO, 8, 2, 0.9); _giro(P, [(0.10, 1.08), (0.115, 1.12), (0.09, 1.19), (0.01, 1.21)], 8, FERRO, 1.0, 0.7, 0.5, lambda q, A, J: q + V(-1.55, 0, -0.09)); P.filo([(-1.55, -0.55, -0.10), (-0.4, -0.10, -0.10)], [0.05, 0.05], LEGNO, 6, 1, 0.7)
    t = np.linspace(-1, 1, 11)
    for y, giu, r in ((0.98, 0.24, 0.026), (0.58, 0.17, 0.021)):
        P.filo(np.stack([t * 1.55, y - giu * (1 - t * t) + 0.01 * np.sin(t * 40), np.full(11, -0.09)], 1), np.full(11, r), LEGNO, 5, 1, 0.95)
        for x in (-1.55,):
            P.filo([(x - 0.02, y - 0.05, 0.02), (x + 0.10, y, -0.02), (x + 0.02, y + 0.05, -0.19), (x - 0.10, y + 0.01, -0.12), (x - 0.02, y - 0.05, 0.02)], [r * 1.1] * 5, LEGNO, 4, 2, 0.8)
    return P


def palo_assi():
    """Il palo dove la corda finisce."""
    P = Pezzo(); P.filo([(0, -2.2, -0.10), (0.01, 0.3, -0.08), (0, 1.12, -0.09)], [0.105, 0.095, 0.085], LEGNO, 8, 2, 0.9); return _giro(P, [(0.10, 1.08), (0.115, 1.12), (0.09, 1.19), (0.01, 1.21)], 8, FERRO, 1.0, 0.7, 0.5, lambda q, A, J: q + V(0, 0, -0.09))


def lanternina():
    """La lanternina della passerella: un ferro piegato sul palo, la gabbietta coi vetri, un frammento dentro."""
    P = Pezzo(); P.filo([(0, 1.12, 0), (0, 1.62, 0.02), (0.02, 1.86, 0.12), (0.02, 1.88, 0.28), (0.02, 1.74, 0.34)], [0.022, 0.020, 0.018, 0.016, 0.014], FERRO, 5, 3, 0.95); o = V(0.02, 1.44, 0.34)
    _giro(P, [(0.012, 0.27), (0.05, 0.245), (0.155, 0.17), (0.165, 0.15), (0.10, 0.155)], 6, FERRO, [1, 1, 0.9, 0.8, 0.4], 0.6, 0.5, lambda q, A, J: q + o, True); _giro(P, [(0.01, -0.16), (0.12, -0.155), (0.13, -0.13), (0.10, -0.125)], 6, FERRO, [0.6, 0.8, 0.9, 0.5], 0.6, 0.5, lambda q, A, J: q + o)
    for i in range(6):
        g = i * np.pi / 3; e = V(np.cos(g), 0, np.sin(g)); P.filo([o + e * 0.112 + V(0, -0.14, 0), o + e * 0.135 + V(0, 0.16, 0)], [0.010, 0.010], FERRO, 4, 1, 0.9)
    p = np.array([(0, 1.3, 0), (0.8, 0.1, 0.15), (0, 0.2, 0.8), (-0.8, 0.0, 0.1), (0, -0.1, -0.75), (0.1, -1.1, 0.1)]) * 0.085; f = np.array([(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)]); return P.rete((p[f] + o - V(0, 0.02, 0)).reshape(-1, 3), np.repeat(np.cross(p[f][:, 1] - p[f][:, 0], p[f][:, 2] - p[f][:, 0]), 3, 0), ROTTA, np.arange(24).reshape(-1, 3), 1.0, 0.0, 0.8)


def ninfee(seme):
    """Un gruppo di ninfee: foglie tonde col taglio, l'orlo appena rialzato, e un fiore chiaro."""
    P = Pezzo(); caso = np.random.default_rng(seme)
    for i in range(4):
        R = caso.uniform(0.30, 0.62); g0 = caso.random() * 6.283; o = V(*(caso.normal(0, 0.55, 2) if i else (0, 0))); k = 15; a = g0 + np.linspace(0.16, 6.283 - 0.16, k); p = [V(o[0], 0.015, o[1])]; n = [V(0, 1, 0)]; uv = [(0.5, 0.5)]
        for r, h in ((0.62, 0.012), (1.0, 0.045)):
            for t in a:
                p.append(V(o[0] + np.cos(t) * R * r * (1 + 0.04 * np.sin(t * 5)), h + 0.012 * np.sin(t * 4 + i) * r, o[1] + np.sin(t) * R * r)); n.append(V(np.cos(t) * -0.25 * r, 1, np.sin(t) * -0.25 * r))
        f = [(0, 2 + j, 1 + j) for j in range(k - 1)]
        for j in range(k - 1):
            f += [(1 + j, 2 + j, 2 + j + k), (1 + j, 2 + j + k, 1 + j + k)]
        P.rete(p, n, MUSCHIO, f, [0.55] + [0.85] * k + [1.0] * k, 0.0, 0.5, None, caso.random())
    o = V(0.25, 0.03, 0.18)
    for giri, (l, su) in enumerate(((0.26, 0.55), (0.21, 1.1), (0.14, 2.2))):
        a = np.arange(8 - giri) * 2 * np.pi / (8 - giri) + giri * 0.4; foglie(P, o + np.stack([np.cos(a) * 0.03, 0 * a, np.sin(a) * 0.03], 1), np.stack([np.cos(a), 0 * a + su, np.sin(a)], 1), l, 0.46, seme + giri, FIORE, (0.7, 1.0), -0.18, 0.0)
    return P


def luna_sommersa():
    """Il pezzo più grande è rimasto dov'è caduto: dall'acqua spuntano l'orlo della crosta e la rottura."""
    fa = lambda F: scheggia(F, (0, -2.3, 0), 5.4, [((-0.60, 1.0, -0.05), 3.90), ((-0.95, 0.70, 0.42), 4.10), ((-0.62, 0.85, -0.80), 4.05), ((0.9, 0.5, 0.75), 4.4)], [((0.25, 0.85, -0.6), 0.95), ((0.62, 0.72, 0.10), 0.80), ((0.05, 0.75, 0.85), 0.75), ((-0.35, 0.70, -0.85), 0.80), ((0.45, 0.62, -0.75), 0.45), ((0.80, 0.55, -0.35), 0.62), ((-0.62, 0.55, 0.72), 0.60), ((0.38, 0.80, 0.55), 0.38)], None, 0.13, 23)
    return Pezzo().pelle(scolpita(fa, (-5.4, -1.30, -5.6), (5.6, 3.2, 5.6), 0.115, 4200, cavo=1.6, luce=(0.05, 0.18, 0.5), terra=-0.62))


def fuochi_fatui():
    """La trappola della passerella: un buco fra le assi, e i fuochi freddi che ne escono."""
    P = Pezzo(); caso = np.random.default_rng(4)
    for i in range(13):                                                                                                            # le assi spezzate attorno al buco
        g = i * 2 * np.pi / 13 + caso.normal(0, 0.06); l = caso.uniform(0.30, 0.52); blocco(P, (l, 0.028, 0.115), LEGNO, (0, 0, 0), None, 0.012, i, 0.014, piega=0.8, caso=caso.random()); q = P.q[-1]; G = giro(1, -np.degrees(g)) @ giro(2, caso.uniform(-16, 6)); P.q[-1] = (q[0] @ G.T + V(np.cos(g) * (0.92 + l), 0.045, np.sin(g) * (0.92 + l)), q[1] @ G.T) + q[2:]
    _giro(P, [(0.02, 0.016), (1.12, 0.016)], 26, FERRO, [0.03, 0.05], 0.5, 0.1, None, True)
    for x, z, y, r in ((0, 0, 0.95, 0.21), (0.52, 0.22, 0.62, 0.15), (-0.40, 0.42, 1.22, 0.14), (-0.22, -0.52, 0.55, 0.16), (0.32, -0.42, 1.45, 0.11)):
        t = np.linspace(0, 1, 9); prof = np.stack([r * np.sin(np.pi * np.clip(t, 0.02, 0.985)) ** 0.8 * (1.15 - 0.75 * t), y + r * (t * 3.1 - 1.0)], 1); _giro(P, prof, 9, LAMELLE, np.linspace(0.75, 1.0, 9), 0.5, x + 0.5, lambda q, A, J, x=x, z=z: q + V(x, 0, z) + V(0.35, 0, 0.2) * (r * np.clip(t[J] - 0.45, 0, 1) ** 1.6 * np.sin(x * 9 + 1))[:, None]); P.q[-1][2][:, 1] = 0.35 + 0.65 * np.repeat(t, 9)                      # le fiamme si muovono, le assi no
    return P


FORME = {
    "tronco_a": lambda: tronco(5, 1, True), "tronco_b": lambda: tronco(9, -1, False), "fungo_a": lambda: fungo([((0, 0, 0), 2.95, 1.42, 0, 0.10), ((1.05, 0, 0.55), 0.95, 0.42, 0, 0.10)]), "fungo_b": lambda: fungo([((0.1, 0, 0), 2.80, 1.00, 1, -0.08), ((-0.95, 0, 0.35), 1.45, 0.58, 1, -0.12)]),
    "fungo_c": lambda: fungo([((0.38, 0, -0.1), 2.55, 1.12, 0, 0.22), ((-0.62, 0, 0.25), 1.75, 0.80, 0, -0.22)]), "funghetti_a": lambda: funghetti(3, 8), "funghetti_b": lambda: funghetti(8, 9, 0.75), "cratere": cratere, "stella_di_terra": stella_di_terra,
    "glicine_a": lambda: glicine(3, True), "glicine_b": lambda: glicine(8, False, 3.0, 4.6, 50), "drappo_a": lambda: drappo(5), "drappo_b": lambda: drappo(11), "pergola": lambda: pergola(4), "cancello_spine": cancello_spine,
    "frana_rovi": lambda: frana_rovi(6), "ciuffo": lambda: ciuffo(3), "petalo": petalo,
    "lapide_a": lambda: lapide(3, "a"), "lapide_b": lambda: lapide(8, "b"), "lapide_c": lambda: lapide(5, "c"), "albero_appeso": albero_appeso, "muro_vuoti": muro_vuoti, "muro_cappella_a": lambda: muro_cappella("a"), "muro_cappella_b": lambda: muro_cappella("b"),
    "muro_cappella_c": lambda: muro_cappella("c"), "altare": altare, "riva_a": lambda: riva(3), "riva_b": lambda: riva(17), "sponda_assi": sponda_assi, "palo_assi": palo_assi, "muro_cappella_cs": lambda: muro_cappella("c").specchio(), "lanternina": lanternina, "ninfee_a": lambda: ninfee(2), "ninfee_b": lambda: ninfee(9),
    "luna_sommersa": luna_sommersa, "fuochi_fatui": fuochi_fatui,
}
