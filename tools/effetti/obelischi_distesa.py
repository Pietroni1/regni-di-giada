"""L'ocarina di arenaria (obelisco_sabbia) e il fulmine di vetro (obelisco_miraggio): la Distesa.
(Gli attrezzi sono in obelischi_attrezzi.py, il montaggio in obelischi.py.)"""
from obelischi_attrezzi import *  # noqa: F401, F403
from obelischi_attrezzi import _verso


# ------------------------------------------------------------------ l'ocarina
_SQ = (-0.8, 0.0, 1.2, 2.4, 3.5, 4.4, 5.1, 5.7, 6.2)                 # la pinna: orlo di sinistra, orlo di destra, mezzo spessore, a ogni altezza. In cima si piega col vento come un'onda
_SL = (-1.16, -1.14, -1.08, -1.03, -0.90, -0.64, -0.24, 0.42, 1.30)
_SR = (1.14, 1.10, 0.92, 0.84, 0.92, 1.14, 1.50, 1.86, 1.96)
_SZ = (0.76, 0.72, 0.62, 0.56, 0.48, 0.40, 0.31, 0.22, 0.12)
FORI = ((-0.44, 4.18, 0.165, -10), (0.08, 4.66, 0.215, 6), (0.74, 5.04, 0.250, -4), (0.42, 3.62, 0.310, 8), (-0.50, 3.18, 0.245, -6), (0.62, 1.42, 0.190, 12), (-0.72, 1.28, 0.150, -14))      # x, y, raggio, quanto è storto


def _volta(y):
    """La pinna si avvita salendo: di quanti radianti è girata a ogni altezza. Così da qualunque parte se ne vede un po' di piatto, coi fori."""
    return np.radians(68) * liscio(1.9, 6.1, y)


def _spiana(p):
    """I punti del mondo, nella pinna ancora piatta."""
    a = _volta(p[:, 1]); c, s = np.cos(a), np.sin(a); return np.stack([p[:, 0] * c + p[:, 2] * s, p[:, 1], p[:, 2] * c - p[:, 0] * s], 1)


def _avvita(q, y=None):
    """E ritorno: un punto della pinna piatta (o un verso, se si dice a che altezza sta)."""
    a = float(_volta(np.array([q[1] if y is None else y], float))[0]); c, s = np.cos(a), np.sin(a); return V(q[0] * c - q[2] * s, q[1], q[0] * s + q[2] * c)


def _strato(h, seme=7):
    """Le fasce dell'arenaria: ognuna spessa e dura a modo suo. Rende quanto sporge (-1 … 1), e quanto si è vicini a una giuntura."""
    caso = np.random.default_rng(seme); spessi = caso.uniform(0.11, 0.36, 48); q = np.concatenate([[-1.4], -1.4 + np.cumsum(spessi)]); duro = caso.uniform(-1, 1, 49); i = np.clip(np.searchsorted(q, h) - 1, 0, 47); a, b = h - q[i], q[i + 1] - h; t = a / spessi[i]
    vicino = np.minimum(a, b); lato = np.where(a < b, np.maximum(i - 1, 0), np.minimum(i + 1, 47)); mezzo = 0.5 * (duro[i] + duro[lato]); return duro[i] + (mezzo - duro[i]) * liscio(0.05, 0.0, vicino) + 0.45 * (1 - (2 * t - 1) ** 2), vicino


def sabbia_pietra(p):
    p = _spiana(p); x, y, z = p.T; storta = 0.10 * (rumore(p, 0.7, 71) - 0.5); xl, xr = lungo(y, _SQ, _SL), lungo(y, _SQ, _SR); a = np.maximum((xr - xl) / 2, 0.05); b = np.maximum(lungo(y, _SQ, _SZ), 0.04); u = (x - (xl + xr) / 2) / a + storta; w = z / b; m = 2.35
    k = ((np.abs(u) + 1e-4) ** m + (np.abs(w) + 1e-4) ** m) ** (1 / m); d = (k - 1) / np.maximum(np.hypot((np.abs(u) + 1e-4) ** (m - 1) / a, (np.abs(w) + 1e-4) ** (m - 1) / b) * k ** (1 - m), 0.5) * 0.82; d = np.maximum(d, (y - 5.96 - 0.22 * (x - 1.3) + 0.22 * (rumore(p, 2.3, 72) - 0.5)) * 0.8)
    # gli strati, un poco inclinati; le conche lunghe scavate dal vento
    h = y + 0.20 * x - 0.06 * z + 0.22 * (rumore(p, 0.55, 73) - 0.5); s, giunta = _strato(h); dove = liscio(0.42, 0.68, rumore(p, 0.8, 74)); cresta = liscio(6.1, 5.4, y); d = d - (0.006 + 0.024 * dove) * s * cresta + 0.022 * np.exp(-(giunta / 0.020) ** 2) * dove * cresta + 0.01
    # il vento ci ha scavato conche lunghe, tutte dalla stessa parte
    for cx, cy, cz, lx, ly, seme in ((0.55, 2.55, 0.78, 0.62, 0.30, 1), (-0.62, 3.80, 0.62, 0.52, 0.24, 2), (0.30, 5.45, 0.42, 0.80, 0.20, 3), (-0.30, 2.55, -0.78, 0.72, 0.34, 4), (0.52, 4.35, -0.58, 0.66, 0.30, 5), (-0.85, 1.75, 0.80, 0.40, 0.30, 6), (0.95, 1.10, -0.60, 0.46, 0.30, 7)):
        q = p - V(cx, cy, cz); d = togli(d, ellissoide(q @ giro(2, 12), (0, 0, 0), (lx, ly, 0.24)), 0.09)
    d = d + 0.055 * scheggiata(p @ giro(2, -7), (1.10, 0.30, 0.70), 75, 0.55, 0.4) * liscio(0.40, 0.62, rumore(p, 0.9, 76)) + 0.05 * (rumore(p, 1.7, 77) - 0.5)
    # i fori: passano da parte a parte, svasati, più larghi dalla parte del vento
    for n, (fx, fy, r, st) in enumerate(FORI):
        q = x - fx - np.tan(np.radians(st)) * z; e = y - fy - 0.06 * z; g = np.arctan2(e, q); d = togli(d, (np.hypot(q * 0.94, e) - r * (1 + 0.45 * np.clip(np.abs(z) / b, 0, 1.4) ** 2 + 0.07 * np.sin(g * 3 + n) + 0.10 * (rumore(p, 3.2, 78 + n) - 0.5))) * 0.86, 0.045)
    # la bocca, e la camera
    w = lungo(y, (0.35, 0.7, 1.3, 2.0, 2.6, 3.0, 3.3), (-0.08, 0.05, 0.14, 0.21, 0.18, 0.08, -0.08)) + 0.07 * (rumore(p, 3.4, 86) - 0.5) + 0.035 * s; d = togli(d, np.maximum(np.abs(x + 0.02 - 0.07 * np.sin(y * 1.9)) - w, -z) * 0.9, 0.05)
    return togli(d, ellissoide(p, (0.0, 1.98, 0.0), (0.52, 1.42, 0.40)) + 0.10 * (rumore(p, 3.0, 87) - 0.5), 0.05) * 0.88


LASTRE = ((62, 1.02, 0.55, 30, 1.18, 8), (-104, 0.98, 0.50, 34, 1.36, -12), (158, 0.98, 0.42, 27, 1.05, 10), (-32, 1.12, 0.30, 44, 0.70, 16))          # dove, a quanto, quota, quanto pende in fuori, mezza altezza, quanto è storta


def _lastre(p):
    d = np.full(len(p), 9.0)
    for k, (g, r, y0, giu, alta, st) in enumerate(LASTRE):
        R = giro(1, g) @ giro(0, giu) @ giro(2, st); w = (p - V(r * np.sin(np.radians(g)), y0 - 0.25, r * np.cos(np.radians(g)))) @ R; l = np.linalg.norm(w, axis=1)
        def una(q, alta=alta, k=k):                                         # tre fogli di arenaria attaccati, ognuno rotto a modo suo: gli strati corrono lungo la lastra
            e = np.full(len(q), 9.0)
            for j, (z0, sp, m, sx) in enumerate(((-0.110, 0.075, 1.0, 0.0), (0.020, 0.064, 0.88, 0.05), (0.128, 0.055, 0.68, -0.07))):
                bordo = 0.16 * (rumore(q * V(1, 1, 0) + V(0, 0, 3 * j + 7 * k), 2.2, 61) - 0.5) + 0.035 * scheggiata(q * V(1, 1, 0) + V(0, 0, 3 * j), (0.30, 0.34, 0.3), 62 + k, 0.4); fianco = np.abs(q[:, 0] - sx) - 0.47 * m * (1 - 0.30 * np.clip(q[:, 1] / alta, -0.2, 1)); cima = (q[:, 1] - alta * m + 0.42 * (q[:, 0] - sx) * (1 if j != 1 else -1)) * 0.92
                e = np.minimum(e, np.maximum(np.maximum(np.maximum(fianco, cima) + bordo, -q[:, 1] - alta), np.abs(q[:, 2] - z0 - 0.02 * np.sin(q[:, 1] * 3 + k)) - sp))
            return e - 0.006
        d = np.minimum(d, solo(w, l < alta + 0.55, una, np.maximum(l - alta - 0.42, 0.12)))
    return d


def _duna(p):
    """La sabbia uscita dai fori, a mucchio attorno al piede: più alta da una parte, con le increspature."""
    x, y, z = p.T; r1 = np.hypot((x - 0.42) / 1.18, z - 0.62); r2 = np.hypot((x + 0.35) / 1.25, z + 0.55); h = -fondi(-(0.92 - 0.60 * r1), -(0.66 - 0.52 * r2), 0.18); h = h + 0.10 * (rumore(p * V(1, 0, 1), 1.3, 88) - 0.5); q = x * 0.6 + z * 0.8 + 0.16 * (rumore(p * V(1, 0, 1), 1.6, 89) - 0.5)
    return (y - h - 0.017 * np.sin(q * 2 * np.pi / 0.19) * liscio(0.75, 0.45, h) + 1.6 * np.maximum(np.hypot(x, z) - 1.62, 0)) * 0.80 / np.where(np.hypot(x, z) > 1.62, 1.5, 1.0)


def sabbia(p):
    pi = np.minimum(sabbia_pietra(p), _lastre(p)); return materie(np.maximum(pi, -p[:, 1] - 0.7), (np.maximum(_duna(p), -p[:, 1] - 0.7), "rupe"))


SABBIA_SCATOLA = ((-2.2, -0.75, -2.1), (2.6, 6.5, 2.2))


def _rotolo(c, verso, r, mezzo, seme, m=16, giri=3):
    """Una tenda arrotolata e legata, infilata in un foro da parte a parte: ai capi si vede la spirale, e l'ultimo giro si è un po' allentato."""
    F_ = _verso(V(*verso)); L = _verso(np.cross(V(0, 1, 0), F_)); M = np.stack([L, np.cross(F_, L), F_], 1); g = 2 * np.pi * np.arange(m + 1) / m; lembo = g / (2 * np.pi)
    s = mezzo * np.array([-1.0, -0.84, -0.70, -0.64, -0.56, -0.20, 0.20, 0.56, 0.64, 0.70, 0.84, 1.0]); capo = liscio(0.70, 1.0, np.abs(s) / mezzo); legato = np.where(np.abs(np.abs(s) / mezzo - 0.64) < 0.01, 1.0, 0.0)
    R = (r * (0.92 + 0.10 * capo) - 0.045 * legato)[:, None] + 0.045 * lembo[None] + (0.013 * np.sin(5 * g[None] + 6 * s[:, None] + seme)) * (1 + legato)[:, None]; storto = s[:, None] + 0.035 * np.sin(2 * g[None] + seme) * np.sign(s)[:, None] * capo[:, None]
    punti = [np.stack([R * np.cos(g), R * np.sin(g) - 0.10 * (s[:, None] / mezzo) ** 2 * r / 0.2, storto], -1).reshape(-1, 3)]; k = m + 1; i = (np.arange(len(s) - 1)[:, None] * k + np.arange(m)[None]).ravel(); facce_ = [np.stack([i, i + 1, i + k], 1), np.stack([i + 1, i + k + 1, i + k], 1)]
    i = np.arange(len(s) - 1) * k; facce_ += [np.stack([i + m, i, i + m + k], 1), np.stack([i, i + k, i + m + k], 1)]       # il lembo: dall'ultimo giro a quello di sotto
    luce, orlo = [np.tile(0.85 - 0.30 * legato, (k, 1)).T.ravel()], [np.tile(0.6 * (capo > 0.9), (k, 1)).T.ravel()]; uv = [np.stack([-1.02 - 0.36 * np.tile((s / mezzo + 1.1) / 2.2, (k, 1)).T.ravel(), (R * g[None]).ravel()], 1)]; da = len(punti[0])
    for lato in (-1, 1):                                                    # ogni capo: la griglia segue la spirale, un cerchio di punti sul lembo della stoffa e uno in fondo al solco
        j = np.arange(2 * giri + 1, -1, -1); su = R[0 if lato < 0 else -1]; rho = np.maximum(np.clip((j[:, None] / 2 + lembo[None] - 0.4) / (giri + 0.1), 0.02, 0.985) * su[None], 0.004); rho[0] = su; solco = ((j % 2 == 1) & (j < 2 * giri))[:, None] * 0.055 * np.clip(rho / 0.05, 0, 1); z = lato * (np.abs(storto[0 if lato < 0 else -1])[None] + 0.03 * (1 - rho / su[None]) - solco)
        punti.append(np.stack([rho * np.cos(g), rho * np.sin(g) - 0.10 * r / 0.2, z], -1).reshape(-1, 3)); i = da + (np.arange(2 * giri + 1)[:, None] * k + np.arange(m)[None]).ravel(); q = [np.stack([i, i + 1, i + k], 1), np.stack([i + 1, i + k + 1, i + k], 1)]; facce_ += q if lato > 0 else [x[:, ::-1] for x in q]
        luce.append(np.repeat(np.where((j % 2 == 1) & (j < 2 * giri), 0.22, 0.95), k)); orlo.append(np.repeat(np.where((j % 2 == 1) & (j < 2 * giri), 0.0, 0.8), k)); uv.append(np.stack([np.full(rho.size, -1.02 if lato < 0 else -1.38), rho.ravel() * 6], 1)); da += rho.size
    P = np.concatenate(punti) @ M.T + V(*c); return chiudi(P, np.concatenate(facce_), np.concatenate(luce), np.concatenate(orlo), np.concatenate(uv))


def _tromba(c, verso, r, lungo_, seme):
    """Una tromba lunga da carovana, piantata a forza nel foro con la bocca in fuori: adesso è il vento che la suona."""
    prof = [(0.0, -0.62), (0.16, -0.64), (0.19, -0.60), (0.17, -0.56), (0.13, -0.50), (0.14, -0.30), (0.20, -0.29), (0.20, -0.25), (0.15, -0.24), (0.18, 0.10), (0.27, 0.11), (0.27, 0.16), (0.21, 0.17), (0.30, 0.55), (0.46, 0.80), (0.74, 0.93), (1.0, 1.0), (1.03, 1.015), (0.98, 1.02), (0.70, 0.95), (0.42, 0.80), (0.22, 0.52), (0.0, 0.40)]
    q = tornito([(a * r, b * lungo_) for a, b in prof], 14, c, verso_y(_verso(V(*verso)), 20 * seme)); q[4][:, 0] = -3; return q


def _sabbia():
    pietra = lambda p: (np.maximum(sabbia_pietra(p), -p[:, 1] - 0.7), None); terra = lambda p: (np.minimum(_duna(p), _lastre(p)), None)
    # le tende della carovana: una striscia girata due volte attorno alla bocca, legata con due corde, e i rotoli ficcati nei fori
    pezzi = []; giro_, fuori = attorno(pietra, lambda g: 1.62 + 1.02 * g + 0.10 * np.sin(6.283 * g), 1.55, 9.0, 0.05, da=-150.0, fuori=2.4, liscia=14); n = len(giro_); alto = np.array([V(0, 1, 0)] * n); del alto
    for k, (a, b) in enumerate(((0.0, 0.36), (0.35, 0.70), (0.69, 1.0))):
        q, o = giro_[int(a * (n - 1)):int(b * (n - 1)) + 1], fuori[int(a * (n - 1)):int(b * (n - 1)) + 1]; m = o[len(o) // 2]; capo = q[-1] - q[-2]
        if k == 2:                                                          # il capo che pende
            q = np.concatenate([q, [q[-1] + capo * 0.8 + V(0, -0.16, 0) + o[-1] * 0.05, q[-1] + capo * 1.0 + V(0, -0.52, 0) + o[-1] * 0.10, q[-1] + capo * 0.8 + V(0, -0.98, 0) + o[-1] * 0.08]]); o = np.concatenate([o, [o[-1]] * 3])
        pezzi.append(dict(forma=benda(q, o, 0.44, pietra, 20 + k), tempo=1, verso=np.degrees(np.arctan2(m[0], m[2])), quanto=1.95, gradi=(70, 110), tela=True))
    for k, (q0, giri, r) in enumerate(((1.98, 1.12, 0.040), (2.94, 1.10, 0.036))):
        via, fu = attorno(pietra, lambda g: q0 + 0.05 * np.sin(6.283 * g + k), giri, 11.0, r + 0.03, da=30.0 - 50 * k, fuori=2.4, liscia=14); via = np.concatenate([via, [via[-1] + fu[-1] * 0.05 + V(0.05, -0.22, 0), via[-1] + fu[-1] * 0.08 + V(0.02, -0.55, 0)]]); pezzi.append(dict(forma=corda(via, r, 0.17, pietra), tempo=1, verso=40 - 110 * k, quanto=1.6, gradi=(-20, 20)))
    buco = lambda n_, z: _avvita((FORI[n_][0] + np.tan(np.radians(FORI[n_][3])) * z, FORI[n_][1] + 0.06 * z, z)); asse = lambda n_: _avvita((np.tan(np.radians(FORI[n_][3])), 0.06, 1), FORI[n_][1])
    for k, (n_, forma, verso, quanto) in enumerate(((3, _rotolo(buco(3, 0.10), asse(3) + V(0, 0.10, 0), 0.250, 0.80, 1), 58, 1.95), (4, _rotolo(buco(4, 0.02), asse(4) + V(0, -0.12, 0), 0.195, 0.72, 2), -62, 2.0), (1, _tromba(buco(1, 0.10), asse(1) + V(0, 0.34, 0), 0.30, 0.86, 1), 8, 2.05))):
        pezzi.append(dict(forma=forma, tempo=1, verso=verso, quanto=quanto, gradi=(20, 150)))
    # la sabbia che cola: dai fori che nessuno ha tappato, e dalla bocca
    for fx, fy, r, te in ((-0.44, 4.18, 0.165, 3), (0.74, 5.04, 0.250, 3), (-0.72, 1.28, 0.150, 5), (0.0, 0.78, 0.10, 5)):
        z = float(lungo(np.array([fy - r]), _SQ, _SZ)[0]); a = _avvita((fx, fy - r * 0.92, z * 0.86), fy); b = _avvita((fx + 0.04, 0, z + 0.34 + 0.05 * (fy - 1)), fy); h = np.arange(1.6, -0.2, -0.02); q = np.stack([h * 0 + b[0], h, h * 0 + b[2]], 1); b[1] = h[(terra(q)[0] < 0).argmax()] if (terra(q)[0] < 0).any() else 0.0; pezzi.append(dict(forma=colata(a, b - V(0, 0.05, 0), r * 0.30, r * 0.30 + 0.02 + 0.012 * fy, te, 3), poggia=True))
    def conta(p):
        p = _spiana(p); x, y = p[:, 0], p[:, 1]; bordo = sum(np.exp(-((np.hypot(x - fx, y - fy) - r * 1.2) / (0.4 * r)) ** 2) for fx, fy, r, _ in FORI); dentro = liscio(-0.12, -0.30, sabbia_pietra(p) * 0 + ellissoide(p, (0.0, 1.98, 0.0), (0.75, 1.65, 0.62)))
        return (0.9 + 1.6 * np.clip(bordo, 0, 1.5)) * (1 - 0.7 * dentro) * (0.03 + 0.97 * liscio(-0.22, 0.0, y))
    return dict(
        f=sabbia, scatola=SABBIA_SCATOLA, passo=0.022, triangoli=11500, terra=terra, altezza=6.1, importa=conta,
        rotture=[dict(taglio=conca((-0.44, 2.28, 0.44), (-0.34, 0.04, 0.94), 0.34, 0.50, 0.28, 91), tempo=2, verso=-30, quanto=1.75), dict(taglio=conca(_avvita((-1.02, 3.05, 0.0)), _avvita((-1, 0.12, 0.10), 3.05), 0.42, 0.42, 0.26, 92), tempo=2, verso=-104, quanto=1.95),
                 dict(taglio=piano_rotto(_avvita((0.1, 3.98, 0.0)), _avvita((-0.24, 1, 0.06), 3.98), 93), tempo=3, sospeso=0.42, verso=70, quanto=2.1, gradi=(80, 115)),
                 dict(taglio=conca((0.46, 2.10, 0.44), (0.36, 0.02, 0.93), 0.34, 0.60, 0.28, 94), tempo=4, verso=30, quanto=1.80), dict(taglio=conca((0.98, 2.55, 0.0), (1, 0.08, 0.08), 0.40, 0.50, 0.26, 95), tempo=4, verso=88, quanto=1.95)],
        aggiunte=pezzi, carte=[],
        cuore=cristalli([((0.0, 1.95, 0.02), (0.06, 1, 0.04), 0.78, 0.185, 5), ((0.13, 1.62, 0.10), (0.36, 1, 0.20), 0.42, 0.125, 2), ((-0.12, 2.30, 0.03), (-0.30, 1, 0.10), 0.42, 0.115, 2), ((0.08, 2.52, -0.02), (0.26, 1, -0.1), 0.28, 0.085, 1), ((-0.08, 1.42, 0.02), (-0.4, 1, -0.1), 0.26, 0.080, 1)], 73), centro=(0.0, 1.95, 0.02),
        fonti=[(0.0, y, 0.03, 0.125) for y in np.linspace(1.20, 2.70, 7)], luce=(0.0, 1.95, 0.80))


# ------------------------------------------------------------------ il fulmine di vetro
def _u(g):
    g = np.radians(g); return V(np.sin(g), 0, np.cos(g))


# Il fulmine: quattro scheggioni di vetro storti, uno sopra l'altro. Pendono tutti forte, e ognuno ricomincia una spanna di fianco a dove finisce quello di sotto: è lo scatto del lampo, col
# gradino da una parte e lo spigolo che sporge dall'altra. Ognuno pende cinquanta gradi più in là, così lo scatto si vede da ogni parte. Quota di sotto e di sopra, da che parte pende, quanto sta
# in fuori sotto e sopra, i due raggi. Ne manca uno: MANCA
SCHEGGIONI = ((-0.80, 1.66, 20, -0.66, 0.40, 0.56, 0.43), (1.62, 2.92, 70, -0.40, 0.40, 0.41, 0.40), (4.10, 5.24, 170, -0.38, 0.38, 0.36, 0.33), (5.20, 6.90, 220, -0.36, 0.34, 0.31, 0.012))
MANCA = (2.96, 4.10, 120, -0.38, 0.38, 0.39, 0.37)
# i rami, dritti e sottili come quelli dei lampi: dove il fulmine ha scartato, un ramo ha tirato dritto. Da quale scheggione, a che punto della sua lunghezza, da che parte (rispetto a dove pende:
# 180 è lo spigolo che sporge di sotto), quanto vanno in fuori, quanto lunghi, quanto grossi
RAMI = ((1, 0.06, 180, 0.12, 1.20, 0.135), (2, 0.06, 180, 0.12, 1.30, 0.120), (3, 0.05, 180, 0.14, 1.25, 0.105), (0, 0.80, 100, 0.62, 0.95, 0.105), (1, 0.62, -80, 0.62, 1.00, 0.095), (2, 0.60, 85, 0.62, 1.05, 0.085), (3, 0.40, -60, 0.60, 0.85, 0.060))


def _capi(q):
    return V(0, q[0], 0) + _u(q[2]) * q[3], V(0, q[1], 0) + _u(q[2]) * q[4]


def _strada(ramo):
    """La spezzata di un ramo (dritto, uno scatto breve, di nuovo dritto) e quella del rametto che gli nasce a mezza via."""
    k, t_, gira, fuori, l, r = ramo; A, B = _capi(SCHEGGIONI[k]); v = _verso(B - A); n = _u(SCHEGGIONI[k][2] + gira); n = _verso(n - v * (n @ v)); d = _verso(n * fuori - v * (1 - 0.4 * fuori)); s = _verso(np.cross(d, v) + 1e-3)
    P = A + (B - A) * t_ + n * 0.72 * (SCHEGGIONI[k][5] * (1 - t_) + SCHEGGIONI[k][6] * t_); m = P + d * l * 0.46
    return ((tuple(P - d * 0.14), r), (tuple(m), r * 0.64), (tuple(m + V(0, -0.09 * l, 0) + s * 0.09 * l), r * 0.54), (tuple(P + d * l + V(0, -0.08 * l, 0) + s * 0.05 * l), 0.004)), ((tuple(m - d * 0.06 * l), r * 0.50), (tuple(m + _verso(n * 0.9 - v * 0.55 - s * 0.35) * l * 0.44), 0.004))


def _prismi(p, strada, lati=5, seme=0, magro=1.0):
    """Una spezzata di vetro: ogni tratto è un prisma che si stringe, girato a modo suo, e nei gomiti gli spigoli si incontrano (i nodi in comune stanno dentro tutti e due: il gomito resta vivo)."""
    d = np.full(len(p), 9.0); caso = np.random.default_rng(seme)
    for (a, r0), (b, r1) in zip(strada[:-1], strada[1:]):
        a, b = V(*a), V(*b); l = np.linalg.norm(b - a); v = (b - a) / l; x = np.cross(v, V(0, 0, 1) if abs(v[2]) < 0.8 else V(1, 0, 0)); x /= np.linalg.norm(x); z = np.cross(v, x); o = p - a; e = o @ v; r = (r0 + (r1 - r0) * np.clip(e / l, -0.25, 1.25)) * magro; u, w = o @ x, o @ z; k = np.full(len(p), -9.0); g0 = caso.uniform(0, 6.28)
        for i in range(lati):
            g = g0 + 2 * np.pi * (i + caso.uniform(-0.20, 0.20)) / lati; k = np.maximum(k, u * np.cos(g) + w * np.sin(g) - r * caso.uniform(0.80, 1.0))
        s = r0 * 0.42; d = np.minimum(d, np.maximum(k, np.maximum(-e - s, e - l - r1 * 0.42)))
    return d


def _scheggione(p, q, seme):
    """Uno scheggione: facce lunghe e piane, più largo dalla parte in cui pende, spezzato di sbieco sopra e sotto. È vuoto dentro, come i sassi che i fulmini lasciano nella sabbia, e aperto davanti."""
    A, B = _capi(q); ra, rb = q[5:]; l = np.linalg.norm(B - A); v = (B - A) / l; lean = _u(q[2]); x_ = _verso(lean - v * (lean @ v)); z_ = np.cross(v, x_); o = p - A; e = o @ v; u, w = o @ x_ / 1.16, o @ z_ / 0.86; caso = np.random.default_rng(seme); g0 = caso.uniform(-0.2, 0.2)
    r = ra + (rb - ra) * np.clip(e / l, -0.3, 1.3); d = np.full(len(p), -9.0); dentro = d.copy()
    for i in range(6):
        g = g0 + 2 * np.pi * (i + caso.uniform(-0.14, 0.14)) / 6; k = u * np.cos(g) + w * np.sin(g); c = caso.uniform(0.82, 1.0); d = np.maximum(d, k - r * c); dentro = np.maximum(dentro, k - 0.42 * r * c)
    n = _verso(V(0, 1, 0) - 0.34 * lean); m = _verso(V(0, 1, 0) - 0.42 * lean + 0.10 * z_); d = np.maximum(d * 0.88, (p - B) @ n if rb > 0.05 else e - l)
    if q[0] > 0:
        d = np.maximum(d, (A - p) @ m)
    d = d + 0.024 * scheggiata(p, (0.42, 0.62, 0.42), 102, 0.35, 0.8) - 0.008
    if rb < 0.05:
        dentro = np.maximum(dentro, e - 0.45 * l)
    d = togli(d, dentro, 0.015); s = np.clip((p[:, 1] - max(q[0], -0.1)) / (q[1] - max(q[0], -0.1)), 0, 1); asse = A + (B - A) * ((p[:, 1] - q[0]) / (q[1] - q[0]))[:, None]; largo = 0.17 * r * liscio(1.05, 0.72 if rb > 0.05 else 0.5, s) + 0.045 * (rumore(p, 5.0, 105) - 0.5) - (0.05 * liscio(0.12, 0.0, s) if q[0] < 0 else 0)
    return togli(d, np.maximum(np.abs(p[:, 0] - asse[:, 0]) - largo, asse[:, 2] - p[:, 2]), 0.012)


def _fetta(p, k):
    """Una delle quattro, coi suoi rami."""
    q = SCHEGGIONI[k]; A, B = _capi(q); c = (A + B) / 2; m = np.linalg.norm(B - A) / 2 + 1.2 * max(q[5], q[6]) + 0.1; lontano = np.linalg.norm(p - c, axis=1) - m; d = solo(p, lontano < 0.12, lambda x: _scheggione(x, q, 5 + 3 * k), np.maximum(lontano, 0.10))
    for n, ramo in enumerate(RAMI):
        if ramo[0] == k:
            for j, strada in enumerate(_strada(ramo)):
                c = V(*np.mean([x for x, _ in strada], 0)); lontano = np.linalg.norm(p - c, axis=1) - max(np.linalg.norm(V(*x) - c) + r for x, r in strada); d = np.minimum(d, solo(p, lontano < 0.12, lambda x: _prismi(x, strada, 4, 31 + 2 * n + j), np.maximum(lontano, 0.10)))
    return d


def _sola_fetta(k, taglio=None):
    """La rottura che si porta via una scheggia intera (o, col `taglio`, solo quello che il taglio ne stacca): le altre non le tocca, perché fra una e l'altra c'è il vuoto."""
    mia = lambda p: np.clip(0.5 * (np.minimum(np.min([_fetta(p, j) for j in range(4) if j != k], 0), _corona_vetro(p)) - _fetta(p, k)), -0.3, 0.3)
    return (mia, _verso(V(0, 1, 0))) if taglio is None else limita(taglio, mia)


def _corona_vetro(p):
    """Dove il fulmine è entrato la sabbia è schizzata in su, come fa il latte quando ci cade una goccia, e si è gelata così: una corona di vetro, con le punte."""
    def qui(p):
        x, y, z = p.T; g = np.arctan2(x, z); rho = np.hypot(x, z); q = g + 0.16 * np.sin(g * 2 + 1.0) + 0.10 * np.sin(g * 5 + 0.4); giri_ = np.stack([np.cos(g) * 1.4, np.sin(g) * 1.4, g * 0], 1); alte = 0.55 + 0.75 * rumore(giri_, 1.0, 107); H = 0.46 + 0.70 * alte * (0.5 + 0.5 * np.cos(q * 8)) ** 1.5; t = np.clip(y / 1.0, -0.4, 1.3); muro = 0.76 + 0.44 * np.maximum(t, 0) ** 1.6 + 0.05 * np.cos(q * 8)
        return np.maximum((np.abs(rho - muro) - (0.085 - 0.045 * np.clip(t, 0, 1))) * 0.80, (y - H) * 0.42) + 0.010 * scheggiata(p, (0.24, 0.30, 0.24), 108, 0.5, 0.6)
    return solo(p, (p[:, 1] < 1.35) & (np.hypot(p[:, 0], p[:, 2]) < 1.75), qui, np.maximum(p[:, 1] - 1.2, 0.12))


def miraggio_pietra(p):
    return np.min([_fetta(p, k) for k in range(4)], 0)


def miraggio(p):
    r = np.hypot(p[:, 0], p[:, 2]); sabbia_ = (p[:, 1] - 0.26 + 0.26 * np.maximum(r - 0.6, 0) + 1.6 * np.maximum(r - 1.45, 0) - 0.12 * (rumore(p * V(1, 0, 1), 1.5, 108) - 0.5)) * np.where(r > 1.45, 0.6, 0.9); return materie(np.maximum(np.minimum(miraggio_pietra(p), _corona_vetro(p)), -p[:, 1] - 0.7), (np.maximum(np.minimum(sabbia_, massi(p, 71, 0.95, 1.50, 3, 0.26, 3)), -p[:, 1] - 0.7), "rupe"))


MIRAGGIO_SCATOLA = ((-2.1, -0.75, -1.9), (2.1, 7.05, 1.9))


def _miraggio():
    pietra = lambda p: (np.maximum(miraggio_pietra(p), -p[:, 1] - 0.7), None); terra = lambda p: (np.maximum(np.minimum((p[:, 1] - 0.26 + 0.26 * np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.6, 0)) * 0.9, _corona_vetro(p)), -9), None)
    # la scheggia che manca: ogni tanto si vede, come un miraggio
    f = lambda p: (_scheggione(p, MANCA, 41), {"gemma": np.ones(len(p)), "rupe": np.zeros(len(p)), "resta": np.zeros(len(p))}); P, N, C, F = scolpisci_fine(f, (-1.0, 2.70, -1.0), (1.0, 4.55, 1.0), 0.05, 520, luce=(0.05, 0.12, 0.25)); C[:, 1] = 0; ombra = (P, N, C, F, np.stack([np.full(len(P), -4.0), P[:, 1]], 1))
    pezzi = [dict(forma=ombra, poggia=True)]
    # le catene d'oro, da un ramo all'altro, con gli specchietti (in mezzo girano al largo del vetro: gradi, quanto)
    su = lambda r, alto=0.08: V(*_strada(RAMI[r])[0][1][0]) + V(0, alto, 0); specchio = [(0.0, 0.0), (0.118, 0.0), (0.135, 0.014), (0.118, 0.028), (0.0, 0.028)]
    for c, (a, b, fr, largo, seme) in enumerate(((su(2), su(5), 0.45, (300, 1.05), 1), (su(5), su(1), 0.42, (320, 1.05), 2), (su(1), su(0), 0.40, (290, 1.20), 3), (su(4), su(3), 0.35, (180, 1.20), 4), (su(6), su(2), 0.40, (100, 0.95), 5))):
        g = np.radians(largo[0]); passa = ((0.5, largo[1] * np.sin(g), largo[1] * np.cos(g)),); verso = largo[0]
        q = pende(a, b, fr, 11, passa); forma = catena_vera(q, 0.052, 0.0150, pietra, seme, 7, 3); numero = [forma]
        for j in (2, 5, 8) if c < 3 else (4, 7):
            u = _verso(q[j] * V(1, 0, 1)); M = verso_y(_verso(u + V(0, 0.25, 0)), 20 * j); s = tornito(specchio, 8, q[j] - V(0, 0.20, 0) + u * 0.02, M, pietra); s[4][:, 0] = -3; i = int(np.linalg.norm(forma[0] - q[j], axis=1).argmin()); numero.append(s + (np.stack([np.full(len(s[0]), forma[5][i, 0]), np.zeros(len(s[0]))], 1),))
        pezzi.append(dict(forma=unisci6(*numero), tempo=1, verso=verso, quanto=1.95, gradi=(-15, 15)))
    def sta(k, y):
        A, B = _capi(SCHEGGIONI[k]); s = (y - SCHEGGIONI[k][0]) / (SCHEGGIONI[k][1] - SCHEGGIONI[k][0]); return A + (B - A) * s
    c0 = V(0.12, 3.52, 0.16)
    def conta(p):                                                           # dentro il vetro non guarda nessuno; le schegge in alto si vedono in controluce
        fondo = np.min([np.linalg.norm(p - sta(k, 0)[None] * V(1, 0, 1) - V(0, 1, 0) * p[:, 1:2] - (sta(k, 1)[None] - sta(k, 0)[None]) * V(1, 0, 1) * p[:, 1:2], axis=1) for k in range(4)], 0)
        return (1.0 + 1.2 * liscio(3.5, 4.0, p[:, 1])) * (0.03 + 0.97 * liscio(-0.22, 0.0, p[:, 1])) * np.where(fondo < 0.13, 0.4, 1.0)
    return dict(
        f=miraggio, scatola=MIRAGGIO_SCATOLA, passo=0.021, triangoli=11000, terra=terra, altezza=6.9, importa=conta,
        rotture=[dict(taglio=_sola_fetta(1, conca(sta(1, 2.24) + V(0.03, 0, 0.24), (0.12, 0.0, 1.0), 0.34, 0.52, 0.17, 111, mosso=0.05)), tempo=2, verso=12, quanto=1.75), dict(taglio=_sola_fetta(3), tempo=3, sospeso=0.62, libero=0.06, verso=140, quanto=1.95, gradi=(80, 115)), dict(taglio=_sola_fetta(2), tempo=3, sospeso=0.34, libero=0.05, verso=-118, quanto=1.85, gradi=(75, 110)),
                 dict(taglio=_sola_fetta(1), tempo=4, libero=0.03, verso=-58, quanto=1.90, gradi=(60, 110)), dict(taglio=_sola_fetta(0, conca(sta(0, 1.25) + V(0.20, 0, 0.26), (0.55, 0.30, 0.80), 0.30, 0.34, 0.22, 112, mosso=0.08)), tempo=4, verso=42, quanto=1.75)],
        aggiunte=pezzi, carte=[],
        cuore=cristalli([(c0, (0.16, 1, 0.04), 0.56, 0.170, 5), (c0 + V(0.14, -0.16, 0.07), (0.75, 1, 0.20), 0.34, 0.105, 2), (c0 + V(-0.14, 0.10, 0.02), (-0.85, 1, 0.10), 0.34, 0.100, 2), (c0 + V(0.03, 0.18, -0.12), (0.2, 1, -0.9), 0.26, 0.080, 1), (c0 + V(-0.05, -0.20, 0.12), (-0.3, -1, 0.8), 0.24, 0.075, 1)], 83), centro=tuple(c0),
        fonti=[tuple(c0 + V(x, y, z)) + (0.16,) for x, y, z in ((-0.04, -0.26, 0.0), (0.0, 0.0, 0.1), (0.02, 0.0, -0.1), (0.04, 0.26, 0.0))] + [tuple(sta(k, y)) + (0.045,) for k, y in ((0, 0.75), (0, 1.25), (1, 1.85), (1, 2.4), (2, 4.5), (2, 5.0), (3, 5.6))], luce=tuple(c0 + V(0, 0, 0.55)))
