#!/usr/bin/env python3
"""La carpa che risale la cascata e diventa drago, e la porta che deve passare: è la salita di livello (salita.gd).

    python3 tools/effetti/carpa.py godot/modelli/carpa.glb [--foto CARTELLA]

Il corpo nasce diritto lungo -Y, da 0 (il muso) a -1 (dove attacca la coda), x di lato e z verso il dorso: lo piega lo shader lungo la sua strada, come il drago (fx_drago.gdshaderinc). Le pinne sono
veli lunghi, a raggi. UV = (giro 0-1 col dorso a 0, lungo) sul corpo; sulle pinne UV.x = 2 + quanto si è lontani dalla radice, UV.y = raggio; sugli occhi UV.x = 5. Colore: r = luce nelle pieghe,
g = quanto sventola, b = pinna.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from rada import scolpisci_fine  # noqa: E402
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, scatola, scrivi_glb  # noqa: E402
from statue import fra, specchia as a_specchio  # noqa: E402

LUNGO = np.array([0.0, 0.018, 0.05, 0.10, 0.17, 0.25, 0.35, 0.47, 0.60, 0.73, 0.85, 0.94, 1.0])
SU = np.array([0.012, 0.036, 0.062, 0.093, 0.128, 0.150, 0.158, 0.146, 0.118, 0.084, 0.060, 0.054, 0.060])
GIU = np.array([0.012, 0.030, 0.050, 0.075, 0.104, 0.124, 0.133, 0.126, 0.101, 0.071, 0.052, 0.050, 0.058])
LARGO = np.array([0.012, 0.040, 0.062, 0.084, 0.102, 0.110, 0.110, 0.100, 0.078, 0.052, 0.032, 0.020, 0.012])


def monotona(x, y, q):
    """Interpolazione liscia senza gobbe (Fritsch-Carlson)."""
    h = np.diff(x); d = np.diff(y) / h
    m = np.zeros_like(y); m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(x) - 1):
        m[i] = 0.0 if d[i - 1] * d[i] <= 0 else (h[i - 1] + h[i]) * 3 / ((2 * h[i] + h[i - 1]) / d[i - 1] + (h[i] + 2 * h[i - 1]) / d[i])
    k = np.clip(np.searchsorted(x, q, side="right") - 1, 0, len(x) - 2)
    t = (q - x[k]) / h[k]
    return ((2 * t**3 - 3 * t**2 + 1) * y[k] + (t**3 - 2 * t**2 + t) * h[k] * m[k] + (-2 * t**3 + 3 * t**2) * y[k + 1] + (t**3 - t**2) * h[k] * m[k + 1])


def normali(P, F):
    n = np.zeros_like(P)
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    f = np.cross(b - a, c - a)
    for i in range(3):
        np.add.at(n, F[:, i], f)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def corpo():
    n, lati = 92, 36
    v = np.linspace(0, 1, n) ** 1.15
    T, A = np.meshgrid(v, np.linspace(0, 1, lati + 1), indexing="ij")
    an = A * 2 * np.pi
    su, giu, w = (monotona(LUNGO, q, v)[:, None] for q in (SU, GIU, LARGO))
    c, s = np.cos(an), np.sin(an)
    e = 0.90                                                              # un poco squadrato: la schiena larga, i fianchi pieni
    z = np.where(c >= 0, su, giu) * np.sign(c) * np.abs(c) ** e
    x = w * np.sign(s) * np.abs(s) ** e
    y = -T
    # il muso: le labbra sporgono in basso, l'opercolo fa un gradino dietro la testa
    op = np.exp(-((T - (0.195 + 0.035 * np.cos(an))) / 0.012) ** 2) * np.clip(np.abs(s) * 1.4 - 0.25, 0, 1)
    x = x * (1 + 0.10 * np.where(T < 0.195 + 0.035 * np.cos(an), 1.0, 0.0) * np.clip(np.abs(s), 0, 1) * np.clip((T - 0.08) / 0.1, 0, 1))
    bocca = np.exp(-((T - 0.022) / 0.012) ** 2) * np.exp(-((an - np.pi) / 0.9) ** 2)
    z = z - bocca * 0.012
    P = np.stack([x, y, z], -1).reshape(-1, 3)
    i = np.arange(n * (lati + 1)).reshape(n, lati + 1)
    a, b, d, g = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    F = np.vstack([np.stack([a, d, b], 1), np.stack([a, g, d], 1)])
    N = normali(P, F)
    N[i[:, 0]] = N[i[:, -1]] = (N[i[:, 0]] + N[i[:, -1]]) / 2              # la cucitura sul dorso
    if (N * np.stack([s, 0 * s, c], -1).reshape(-1, 3)).sum() < 0:
        F = F[:, ::-1]; N = -N
    luce = 0.55 + 0.45 * np.clip(c * 0.5 + 0.5, 0, 1) - 0.45 * op - 0.5 * bocca
    C = np.stack([luce, 0 * c, 0 * c, 0 * c + 1], -1).reshape(-1, 4)
    return P, N, np.clip(C, 0, 1), F, np.stack([A, T], -1).reshape(-1, 2)


def pinna(radici, verso, piega, lunga, raggi=16, passi=14, frastaglio=0.16, seme=0):
    """Un velo a raggi. `radici`: due punti (dove attacca, davanti e dietro); `verso`: la direzione del primo e dell'ultimo raggio; `piega`: dove si incurvano le punte; `lunga`: funzione del raggio
    (0-1) -> metri."""
    rng = np.random.default_rng(seme)
    a = np.linspace(0, 1, raggi * 4 + 1); t = np.linspace(0, 1, passi)
    A, T = np.meshgrid(a, t, indexing="ij")
    R = np.array(radici[0])[None, None] * (1 - A[..., None]) + np.array(radici[1])[None, None] * A[..., None]
    D = np.array(verso[0])[None, None] * (1 - A[..., None]) + np.array(verso[1])[None, None] * A[..., None]
    D = D / np.linalg.norm(D, axis=-1, keepdims=True)
    L = np.array([lunga(q) for q in a])
    L = L * (1 - frastaglio * np.abs(np.sin(a * raggi * np.pi)) ** 1.6) * (1 + 0.13 * np.interp(a, np.linspace(0, 1, 6), rng.uniform(-1, 1, 6)))          # l'orlo a smerli
    P = R + D * (L[:, None] * T)[..., None] + np.array(piega)[None, None] * (L[:, None] * T ** 2.2)[..., None]
    # fra un raggio e l'altro il velo si gonfia
    lato = np.cross(D[0, 0], D[-1, 0]); lato = lato / max(np.linalg.norm(lato), 1e-9)
    P = P + lato * ((0.012 * np.cos(A * raggi * 2 * np.pi) * T ** 0.7) * (L[:, None] / 0.3))[..., None]
    n, m = A.shape
    P = P.reshape(-1, 3)
    i = np.arange(n * m).reshape(n, m)
    q0, q1, q2, q3 = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    F = np.vstack([np.stack([q0, q1, q2], 1), np.stack([q0, q2, q3], 1)])
    C = np.stack([0.75 + 0.25 * T, T ** 1.4, 0 * T + 1, 0 * T + 1], -1).reshape(-1, 4)
    return P, normali(P, F), C, F, np.stack([2 + T * 0.99, A * raggi], -1).reshape(-1, 2)


def specchia(f):
    P, N, C, F, U = f
    s = np.array([-1.0, 1, 1])
    return P * s, N * s, C, F[:, ::-1], U


def occhio(lato):
    u, v = np.meshgrid(np.linspace(0, np.pi, 9), np.linspace(0, 2 * np.pi, 13), indexing="ij")
    n = np.stack([np.sin(u) * np.cos(v), np.sin(u) * np.sin(v), np.cos(u)], -1).reshape(-1, 3)
    P = n * np.array([0.013, 0.017, 0.017]) + np.array([lato * 0.071, -0.088, 0.034])
    i = np.arange(9 * 13).reshape(9, 13)
    q0, q1, q2, q3 = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    F = np.vstack([np.stack([q0, q1, q2], 1), np.stack([q0, q2, q3], 1)])
    U = np.stack([np.full(len(P), 5.0), np.clip(n[:, 0] * lato, 0, 1)], -1)
    return P, n, np.tile([1.0, 0, 0, 1], (len(P), 1)), F, U


def barbiglio(lato, dietro):
    t = np.linspace(0, 1, 14)
    via = np.stack([lato * (0.034 + 0.05 * t + dietro * 0.012), -0.030 - dietro * 0.022 + 0.045 * t - 0.16 * t**2, -0.030 - 0.055 * t - 0.03 * np.sin(t * 5)], -1)
    P, F, T = [], [], []
    for k, (q, r) in enumerate(zip(via, 0.0055 * (1 - t) ** 0.7 + 0.0007)):
        for j in range(6):
            an = 2 * np.pi * j / 6
            P.append(q + r * np.array([np.cos(an), 0.0, np.sin(an)])); T.append(t[k])
        if k:
            o = k * 6
            for j in range(6):
                j1 = (j + 1) % 6
                F += [(o - 6 + j, o + j, o + j1), (o - 6 + j, o + j1, o - 6 + j1)]
    P, F, T = np.array(P), np.array(F), np.array(T)
    return P, normali(P, F), np.stack([0 * T + 0.9, T, 0 * T + 0.4, 0 * T + 1], -1), F, np.stack([0 * T + 0.1, 0 * T + 0.03], -1)


def carpa():
    voci = [corpo()]
    # la dorsale: alta davanti, lunga, spazzata all'indietro
    voci.append(pinna([(0, -0.30, 0.148), (0, -0.66, 0.098)], [(0, -0.45, 1.0), (0, -1.0, 0.42)], (0, -0.30, -0.06), lambda a: 0.215 * (1 - a) ** 0.55 + 0.085, 18, 12, 0.10, 1))
    # la coda: due lobi lunghi e un velo in mezzo
    voci.append(pinna([(0, -0.955, 0.050), (0, -0.985, -0.004)], [(0, -0.72, 0.60), (0, -1.0, 0.04)], (0, -0.20, -0.16), lambda a: 0.74 - 0.40 * a ** 0.55, 11, 20, 0.10, 2))
    voci.append(pinna([(0, -0.985, 0.004), (0, -0.955, -0.050)], [(0, -1.0, -0.04), (0, -0.72, -0.60)], (0, -0.20, 0.14), lambda a: 0.34 + 0.34 * a ** 1.7, 11, 20, 0.10, 3))
    # l'anale
    voci.append(pinna([(0, -0.735, -0.068), (0, -0.83, -0.050)], [(0, -0.55, -1.0), (0, -1.0, -0.45)], (0, -0.35, 0.05), lambda a: 0.19 - 0.09 * a, 8, 10, 0.12, 4))
    # le pettorali (grandi, come ali) e le ventrali
    pet = pinna([(0.092, -0.212, -0.058), (0.086, -0.262, -0.078)], [(1.0, -0.22, 0.06), (0.55, -1.0, -0.42)], (0.02, -0.42, -0.10), lambda a: 0.42 * (1 - 0.35 * a) * (0.86 + 0.14 * np.sin(a * np.pi)), 14, 14, 0.13, 5)
    ven = pinna([(0.055, -0.505, -0.102), (0.048, -0.55, -0.098)], [(0.75, -0.45, -0.60), (0.25, -1.0, -0.55)], (0.0, -0.40, 0.02), lambda a: 0.23 * (1 - 0.3 * a), 9, 10, 0.13, 6)
    for q in (pet, ven):
        voci += [q, specchia(q)]
    for lato in (1, -1):
        voci += [occhio(lato), barbiglio(lato, 0), barbiglio(lato, 1)]
    P, N, C, F, U = ([], [], [], [], []); k = 0
    for p, n, c, f, u in voci:
        P.append(p); N.append(n); C.append(c); F.append(np.asarray(f) + k); U.append(u); k += len(p)
    return tuple(np.vstack(q) for q in (P, N, C, F, U))


def porta():
    """La porta in cima alla cascata: due colonne sui loro piedi, tre travi, le mensole, il tetto con le punte all'insù, due code di pesce sul colmo e in mezzo la perla. L'origine è al centro del vano."""
    def f(p):
        q = a_specchio(p); x, y, z = q.T; az = np.abs(z); e = np.clip(x / 1.10, 0, 1)
        d = np.maximum(np.hypot(x - 0.66, z) - 0.060 + 0.010 * (y + 0.2), fra(p, -0.76, 0.70))
        d = np.minimum(d, scatola(q, (0.66, -0.755, 0), (0.115, 0.042, 0.115), 0.012)); d = fondi(d, anello(q, (0.66, -0.690, 0), 1, 0.060, 0.030), 0.012)
        for yy in (-0.42, -0.02):
            d = np.minimum(d, anello(q, (0.66, yy, 0), 1, 0.060, 0.013))                                              # i cerchi delle colonne
        d = np.minimum(d, scatola(q, (0, 0.395, 0), (0.790, 0.044, 0.050), 0.008)); d = np.minimum(d, ellissoide(q, (0.815, 0.392, 0), (0.060, 0.056, 0.046)))
        d = np.minimum(d, scatola(q, (0, 0.590, 0), (0.880, 0.036, 0.060), 0.008)); d = np.minimum(d, ellissoide(q, (0.900, 0.596, 0), (0.052, 0.046, 0.050)))
        d = np.minimum(d, scatola(q, (0.400, 0.492, 0), (0.030, 0.070, 0.036), 0.006))
        d = np.minimum(d, scatola(q, (0, 0.492, 0), (0.205, 0.070, 0.034), 0.008))                                      # la tavola col nome (che nessuno sa leggere)
        nome = np.maximum(scatola(q, (0, 0.492, 0), (0.170, 0.045, 0.044), 0.004), -9.0); d = np.minimum(d, nome)
        for i in range(5):
            xx = 0.215 * i; d = np.minimum(d, np.minimum(scatola(q, (xx, 0.655, 0), (0.030, 0.030, 0.085), 0.006), scatola(q, (xx, 0.705, 0), (0.062, 0.022, 0.150), 0.008)))      # le mensole
        d = np.minimum(d, scatola(q, (0, 0.800, 0), (1.020, 0.080, 0.105), 0.010))                                      # il tetto ci posa sopra
        yt = 0.965 - 0.74 * az + 0.75 * az * az + 0.20 * e ** 4                                                          # il tetto: due falde che si alzano in punta
        te = np.maximum((np.abs(y - yt - 0.011 * np.cos(x * 2 * np.pi / 0.088)) - 0.024) * 0.72, np.maximum(x - 1.10, az - 0.36 - 0.05 * e ** 3)); d = np.minimum(d, te)
        gr = np.maximum((np.abs(y - yt + 0.028) - 0.020) * 0.72, np.maximum(x - 1.08, np.abs(az - 0.33 - 0.05 * e ** 3) - 0.026)); d = np.minimum(d, gr)      # l'orlo della gronda
        d = np.minimum(d, catena(q, [(0, 0.985, 0), (0.45, 0.992, 0), (0.75, 1.032, 0), (0.95, 1.105, 0), (1.06, 1.180, 0)], [0.036, 0.036, 0.035, 0.034, 0.028], 0.01))
        co = curva([(0.90, 1.085, 0), (0.985, 1.180, 0), (0.965, 1.300, 0), (0.860, 1.365, 0), (0.780, 1.330, 0)], [0.050, 0.056, 0.044, 0.026, 0.008]); d = fondi(d, catena(q, co[0], co[1], 0.01), 0.02)
        for k in range(3):
            d = np.minimum(d, capsula(q, V(0.985 - 0.03 * k, 1.20 + 0.045 * k, 0), V(1.090 - 0.05 * k, 1.255 + 0.06 * k, 0), 0.020, 0.005))
        pe = np.linalg.norm(p - V(0, 1.085, 0), axis=1) - 0.064; d = np.minimum(d, pe)
        for k in range(3):
            fi = curva([(0.050 + 0.02 * k, 1.040, 0), (0.105 + 0.022 * k, 1.110 + 0.02 * k, 0), (0.075 + 0.02 * k, 1.200 + 0.05 * k, 0)], [0.016, 0.018, 0.004]); d = np.minimum(d, catena(q, fi[0], fi[1], 0.006))
        return d, {"gemma": ((pe < d + 1e-9) | (nome < d + 1e-9)).astype(float), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-1.18, -0.84, -0.50), (1.18, 1.45, 0.50), 0.0150, 9000, luce=(0.02, 0.06, 0.15), largo=0.03, intera=60)


def main():
    f = carpa()
    print("carpa: %d vertici, %d triangoli" % (len(f[0]), len(f[3])))
    g = porta()
    print("porta: %d vertici, %d triangoli" % (len(g[0]), len(g[3])))
    scrivi_glb(sys.argv[1], {"carpa": f, "porta": g})
    if "--foto" in sys.argv:
        from PIL import Image, ImageDraw
        cart = sys.argv[sys.argv.index("--foto") + 1]
        P, N, C, F = f[:4]
        W = 1500
        im = Image.new("RGB", (W, 1500), (28, 32, 40)); d = ImageDraw.Draw(im)
        def proietta(P, riga, assi, alto):
            x = P @ np.array(assi[0], float); y = P @ np.array(assi[1], float); z = P @ np.array(assi[2], float)
            s = 820
            return np.stack([W * 0.12 + x * s, alto - y * s], -1), z
        L = np.array([0.35, 0.3, 0.9]); L = L / np.linalg.norm(L)
        for assi, alto in (([(0, -1, 0), (0, 0, 1), (1, 0, 0)], 300), ([(0, -1, 0), (1, 0, 0), (0, 0, 1)], 780), ([(0.35, -0.92, 0.1), (0.25, 0.2, 0.95), (0.9, 0.3, -0.3)], 1230)):
            q, z = proietta(P, 0, assi, alto)
            prof = z[F].mean(1); base = np.stack(assi)
            for t in np.argsort(prof):
                n = N[F[t]].mean(0); n = base @ n / (np.linalg.norm(base, axis=1))
                l = 0.25 + 0.75 * abs(float(n[2])) * 0.7 + 0.2 * max(0.0, float(n[1]))
                b = C[F[t], 2].mean()
                col = (np.array([235, 170, 80]) * (1 - b) + np.array([250, 215, 160]) * b) * min(l, 1.0) * C[F[t], 0].mean()
                d.polygon([tuple(q[k]) for k in F[t]], fill=tuple(int(v) for v in col))
        im.save(os.path.join(cart, "carpa.png"))
        from statue import foto
        foto(cart, "porta", g, lato=640, viste=((0, 6), (35, 14), (90, 6)))


if __name__ == "__main__":
    main()
