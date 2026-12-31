"""Gli attrezzi delle canne (la Madre delle Canne Cantanti, gigante_madre.py): canne piegate lungo una curva, tagliate di sbieco, coi nodi; foglie; legature. Non passano dalla griglia
come il resto: una canna è tonda e liscia, e messa così, anello per anello, costa poche decine di triangoli e resta netta.

Ogni punto porta, oltre a quello che portano i giganti (colori, materiale e parte), la seconda UV: x = a che nodo siamo lungo la canna (gli interi sono i nodi), o quanto si è lungo la foglia (0…1);
y = un numero intero per ogni canna più quanto si è girati attorno a lei (0…1), o da che parte della foglia si è. E un punto di riferimento e un gruppo, da cui si leggono i pesi delle ossa: tutto un
anello prende quelli del centro della canna, sennò piegandosi si schiaccia."""
import numpy as np
from belve_rete import unito


def V(*a):
    return np.array(a, float)


class Fascio:
    """Le reti messe insieme, una dopo l'altra: punti, normali, colori (4), (materiale, parte), seconda UV, triangoli, dove si leggono i pesi, gruppo."""
    def __init__(self):
        self.voci, self.n, self.quante = [], 0, 0

    def metti(self, P, N, C, U, S, T, R, gruppo):
        k = len(P); f = lambda x, m: np.broadcast_to(np.asarray(x, float), (k, m)).copy()
        self.voci.append((np.asarray(P, float), unito(np.asarray(N, float)), f(C, 4), f(U, 2), f(S, 2), np.asarray(T, int).reshape(-1, 3) + self.n, f(R, 3), np.full(k, gruppo, dtype=object))); self.n += k

    def numero(self):
        self.quante += 1; return self.quante

    def rete(self):
        return tuple(np.concatenate([v[i] for v in self.voci]) for i in range(8))

    def triangoli(self):
        return sum(len(v[5]) for v in self.voci)


def lungo(p):
    """Quanta strada c'è fino a ogni punto di una curva."""
    return np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])


def fitta(p, n, *altro):
    """La curva ripassata con `n` punti alla stessa distanza (Catmull-Rom sui punti dati), e con lei quello che le va dietro."""
    p = np.asarray(p, float); s = lungo(p); t = np.linspace(0, s[-1], n)
    def una(x):
        x = np.asarray(x, float); d = np.gradient(x, s, axis=0); i = np.clip(np.searchsorted(s, t, side='right') - 1, 0, len(s) - 2); h = s[i + 1] - s[i]; u = (t - s[i]) / h
        if x.ndim > 1:
            h, u = h[:, None], u[:, None]
        return (2 * u ** 3 - 3 * u ** 2 + 1) * x[i] + (u ** 3 - 2 * u ** 2 + u) * h * d[i] + (3 * u ** 2 - 2 * u ** 3) * x[i + 1] + (u ** 3 - u ** 2) * h * d[i + 1]
    return (una(p),) + tuple(una(x) for x in altro)


def telaio(p, su):
    """Lungo la curva: dove va, da che parte guarda (il più vicino a `su`), di fianco."""
    t = unito(np.gradient(p, axis=0)); su = np.broadcast_to(np.asarray(su, float), p.shape); n = su - t * (su * t).sum(1)[:, None]
    piatto = np.linalg.norm(n, axis=1) < 1e-3
    if piatto.any():
        altro = np.broadcast_to(V(0.31, 0.17, 0.93), p.shape); n = np.where(piatto[:, None], altro - t * (altro * t).sum(1)[:, None], n)
    n = unito(n); return t, n, np.cross(t, n)


def canna(f, punti, raggi, su=(0, 1, 0), mat=0, parte=0, lati=7, arco=360.0, passo=0.12, sfasa=0.0, gruppo='', radice=None, corpo=None, capi=(None, None), nodi=0.0, cavo=0.68, luce=1.0, verso=None):
    """Una canna. `su`: da che parte guarda il mezzo dell'arco (chi sta posata su un corpo non ha bisogno del dietro: `arco` 240 invece di 360). `corpo`: le normali del corpo che ha sotto, per l'ombra
    dove gli si appoggia. `passo`: metri fra un nodo e l'altro. `capi`: come finisce da una parte e dall'altra: None aperta (sta dentro qualcosa), un numero = tagliata, tanto di sbieco quanto dice (0 =
    dritta), 'punta' = chiusa. `nodi`: quanto si ingrossa ai nodi (0 = li fa solo la pelle, e la canna ha gli anelli dei `punti`). `cavo`: quanto è largo il buco del taglio."""
    p = np.asarray(punti, float); r = np.broadcast_to(np.asarray(raggi, float), (len(p),)).copy(); s = lungo(p) / passo + sfasa; su = np.broadcast_to(np.asarray(su, float), p.shape).copy()
    if nodi > 0:                                                                        # un anello a ogni nodo, più grosso, e uno in mezzo fra due: la canna fa le botticelle
        k = np.arange(np.ceil(s[0] + 0.12), s[-1] - 0.12); t = np.unique(np.round(np.concatenate([[s[0], s[-1]], k, (np.concatenate([[s[0]], k]) + np.concatenate([k, [s[-1]]])) / 2]), 6)); alto = np.where(np.isin(t, np.round(k, 6)), nodi, 0.0)
        P2 = np.stack([np.interp(t, s, p[:, i]) for i in range(3)], 1); su = np.stack([np.interp(t, s, su[:, i]) for i in range(3)], 1); corpo = None if corpo is None else np.stack([np.interp(t, s, np.broadcast_to(corpo, p.shape)[:, i]) for i in range(3)], 1)
        r = np.interp(t, s, r) * (1 + alto); p, s = P2, t
    n = len(p); tg, no, fi = telaio(p, su); chiusa = arco >= 359; m = lati + 1; a = np.radians(np.linspace(-arco / 2, arco / 2, m)); giro = np.linspace(0.02, 0.98, m); chi = f.numero() if verso is None else verso
    fuori = np.cos(a)[None, :, None] * no[:, None] + np.sin(a)[None, :, None] * fi[:, None]; P = p[:, None] + fuori * r[:, None, None]
    pende = np.gradient(r, np.maximum(lungo(p), 1e-9) if n > 1 else None) if n > 2 else np.zeros(n); pende = np.where(np.isfinite(pende), pende, 0); N = unito((fuori - tg[:, None] * np.clip(pende, -0.6, 0.6)[:, None, None]).reshape(-1, 3))
    for capo, i, w in ((capi[0], 0, -1.0), (capi[1], n - 1, 1.0)):                       # il taglio di sbieco: l'ultimo anello si inclina
        if isinstance(capo, (int, float)) and capo:
            P[i] += tg[i] * (w * capo * r[i] * np.cos(a))[:, None]
    ombra = np.ones((n, m)) if corpo is None else 0.16 + 0.84 * np.clip(((fuori * np.broadcast_to(corpo, p.shape)[:, None]).sum(2) + 0.42) / 1.05, 0, 1)
    C = np.stack([np.broadcast_to(ombra * np.broadcast_to(np.asarray(luce, float).reshape(-1, 1) if np.ndim(luce) else luce, (n, m)), (n, m)).ravel(), np.zeros(n * m), np.zeros(n * m), np.ones(n * m)], 1)
    S = np.stack([np.repeat(s, m), chi + np.tile(giro, n)], 1); i, j = np.meshgrid(np.arange(n - 1), np.arange(lati), indexing='ij'); q = (i * m + j).ravel(); T = np.concatenate([np.stack([q, q + 1, q + m + 1], 1), np.stack([q, q + m + 1, q + m], 1)])
    if ((np.cross(P.reshape(-1, 3)[T[:, 1]] - P.reshape(-1, 3)[T[:, 0]], P.reshape(-1, 3)[T[:, 2]] - P.reshape(-1, 3)[T[:, 0]]) * N[T[:, 0]]).sum(1)).sum() < 0:
        T = T[:, ::-1]
    R = np.repeat(p, m, 0) if radice is None else np.broadcast_to(np.asarray(radice, float), (n * m, 3)); f.metti(P.reshape(-1, 3), N, C, (mat, parte), S, T, R, gruppo)
    for capo, i, w in ((capi[0], 0, -1.0), (capi[1], n - 1, 1.0)):
        if capo is None:
            continue
        orlo = P[i]; c = p[i]; ns = tg[i] * w; rr = R[i * m:(i + 1) * m] if radice is None else R[:m]
        if capo == 'punta':
            f.metti(np.concatenate([orlo, [c + ns * r[i] * 0.7]]), np.concatenate([unito(fuori[i] + ns), [ns]]), (0.9, 0, 0.5, 1), (mat, parte), np.concatenate([S[i * m:(i + 1) * m], [[s[i], chi + 0.5]]]), _verso([(j, j + 1, m) for j in range(lati)], np.concatenate([orlo, [c + ns * r[i] * 0.7]]), ns), rr[0], gruppo)
            continue
        ns = unito(np.cross(orlo[lati // 3] - orlo[0], orlo[2 * lati // 3] - orlo[0])[None])[0]; ns = ns * np.sign(ns @ (tg[i] * w)); mezzo = orlo[:-1].mean(0) if chiusa else orlo.mean(0); dentro = mezzo + (orlo - mezzo) * cavo; fondo = dentro - tg[i] * w * r[i] * 1.5
        # l'orlo del taglio, chiaro; la parete dentro; il fondo buio
        k = np.arange(lati); P2 = np.concatenate([orlo, dentro, dentro, fondo, [mezzo - tg[i] * w * r[i] * 1.5]]); N2 = np.concatenate([np.broadcast_to(ns, (2 * m, 3)), -fuori[i], -fuori[i], [ns]])
        C2 = np.concatenate([np.tile([1.0, 0, 0.75, 1], (m, 1)), np.tile([0.92, 0, 0.2, 1], (m, 1)), np.tile([0.60, 0, 0, 1], (m, 1)), np.tile([0.0, 0, 0, 1], (m + 1, 1))]); S2 = np.concatenate([np.stack([np.zeros(m), chi + giro], 1), np.stack([np.ones(m), chi + giro], 1), np.stack([np.full(m, 1.2), chi + giro], 1), np.stack([np.full(m, 3.0), chi + giro], 1), [[3.0, chi + 0.5]]])
        T2 = np.concatenate([_verso(np.concatenate([np.stack([k, k + 1, m + k + 1], 1), np.stack([k, m + k + 1, m + k], 1)]), P2, ns)] + [_a_dentro(np.concatenate([np.stack([2 * m + k, 2 * m + k + 1, 3 * m + k + 1], 1), np.stack([2 * m + k, 3 * m + k + 1, 3 * m + k], 1)]), P2, N2)] + [_verso(np.stack([3 * m + k, 3 * m + k + 1, np.full(lati, 4 * m)], 1), P2, ns)])
        f.metti(P2, N2, C2, (11, parte), S2, T2, rr[0], gruppo)
    return chi


def _verso(T, P, n):
    """I triangoli girati in modo che guardino come `n`."""
    T = np.asarray(T, int); P = np.asarray(P); g = (np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) @ np.asarray(n)) < 0; return np.where(g[:, None], T[:, ::-1], T)


def _a_dentro(T, P, N):
    g = (np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) * N[T[:, 0]]).sum(1) < 0; return np.where(g[:, None], T[:, ::-1], T)


def foglia(f, radice, verso, su, lunga, larga, cade=0.6, torce=0.0, mat=5, parte=0, passi=5, piega=0.30, gruppo='', pesi=None, arriccia=0.0, luce=1.0, pancia=0.34, leggera=False):
    """Una foglia di bambù: una lancia sottile con la costa in mezzo, che esce verso `verso` e poi cade. `piega`: quanto è a grondaia; `torce`: quanto gira su sé stessa (gradi); `arriccia`: la punta secca che si
    avvolge. Una faccia sola: la pelle la disegna da tutte e due le parti. `leggera`: senza la riga di punti in mezzo, per le foglioline."""
    t = np.linspace(0, 1, passi + 1); d = unito(V(*verso)[None])[0]; g = unito((V(*su) - d * (V(*su) @ d))[None])[0]; p, tg = [V(*radice)], []; ds = lunga / passi
    for i in range(passi + 1):                                                          # la curva: la direzione si piega verso il basso un poco a ogni passo, la punta di più
        a = cade * (i / passi) ** 1.4 + arriccia * max(0.0, i / passi - 0.55) ** 1.5 * 3; q = unito((d * np.cos(a) - g * np.sin(a))[None])[0]; tg.append(q)
        if i < passi:
            p.append(p[-1] + q * ds)
    p, tg = np.array(p), np.array(tg); lato = np.cross(tg, g); lato = unito(lato); no = np.cross(lato, tg); w = larga * 0.5 * np.sin(np.pi * np.clip(t, 0, 1) ** (np.log(0.5) / np.log(pancia))) ** 0.8; w = np.maximum(w, larga * 0.05); w[-1] = 0.0006
    k = np.radians(torce) * t; l2 = lato * np.cos(k)[:, None] + no * np.sin(k)[:, None]; n2 = no * np.cos(k)[:, None] - lato * np.sin(k)[:, None]; chi = f.numero()
    P = np.stack([p - l2 * w[:, None] + n2 * (w * piega)[:, None], p, p + l2 * w[:, None] + n2 * (w * piega)[:, None]], 1); N = np.stack([n2 + l2 * piega, n2, n2 - l2 * piega], 1); m = 3; n = passi + 1; largo = np.array([0.02, 0.5, 0.98])
    if leggera:
        P, N, m, largo = P[:, ::2], N[:, ::2], 2, largo[::2]
    i, j = np.meshgrid(np.arange(passi), np.arange(m - 1), indexing='ij'); q = (i * m + j).ravel(); T = np.concatenate([np.stack([q, q + 1, q + m + 1], 1), np.stack([q, q + m + 1, q + m], 1)]); T = T[(np.linalg.norm(np.cross(P.reshape(-1, 3)[T[:, 1]] - P.reshape(-1, 3)[T[:, 0]], P.reshape(-1, 3)[T[:, 2]] - P.reshape(-1, 3)[T[:, 0]]), axis=1) > 1e-9)]
    T = _verso_punti(T, P.reshape(-1, 3), N.reshape(-1, 3)); C = np.stack([np.repeat(np.linspace(0.45, 1.0, n) * luce, m), np.zeros(n * m), np.tile(np.abs(largo - 0.5), n), np.ones(n * m)], 1)
    f.metti(P.reshape(-1, 3), N.reshape(-1, 3), C, (mat, parte), np.stack([np.repeat(t, m), chi + np.tile(largo, n)], 1), T, radice if pesi is None else pesi, gruppo)


def cartoccio(f, base, su, fronte, lungo_, raggio, mat, parte, gruppo, luce=1.0, passi=6, lati=7, apre=205.0):
    """Una guaina secca arrotolata a cono: larga in basso, aperta davanti, con la punta che si piega un poco indietro (l'orecchio della Madre)."""
    t = np.linspace(0, 1, passi + 1); a = np.radians(np.linspace(-apre / 2, apre / 2, lati + 1)); su, fronte = V(*su), V(*fronte); lato = np.cross(su, fronte); p = V(*base) + su * (t * lungo_)[:, None] - fronte * (0.16 * lungo_ * t ** 2)[:, None]; r = raggio * np.interp(t, [0, 0.25, 0.5, 0.8, 1.0], [0.72, 1.0, 0.92, 0.48, 0.03])
    stretto = np.interp(t, [0, 0.3, 1.0], [1.0, 0.95, 0.55]); P = np.stack([p + (np.sin(a_ * stretto)[:, None] * lato - np.cos(a_ * stretto)[:, None] * fronte) * r[:, None] for a_ in a], 1); N = np.stack([np.sin(a_ * stretto)[:, None] * lato - np.cos(a_ * stretto)[:, None] * fronte + su * 0.2 for a_ in a], 1); n, m = passi + 1, lati + 1; chi = f.numero()
    i, j = np.meshgrid(np.arange(passi), np.arange(lati), indexing='ij'); q = (i * m + j).ravel(); T = np.concatenate([np.stack([q, q + 1, q + m + 1], 1), np.stack([q, q + m + 1, q + m], 1)]); P, N = P.reshape(-1, 3), unito(N.reshape(-1, 3)); bordo = np.abs(np.linspace(-1, 1, m)) > 0.9
    C = np.stack([np.repeat(np.linspace(0.55, 1.0, n), m) * luce, np.zeros(n * m), np.tile(bordo * 0.8, n), np.ones(n * m)], 1); f.metti(P, N, C, (mat, parte), np.stack([np.repeat(t, m), chi + np.tile(np.linspace(0.02, 0.98, m), n)], 1), _verso_punti(T, P, N), V(*base), gruppo)


def conchiglia(f, c, fuori, su, r, gruppo, mat=9, parte=0, coste=7, righe=(0.0, 0.16, 0.42, 0.74, 1.0), alta=0.55):
    """Una conchiglia a ventaglio posata su una superficie: la cerniera in basso, le coste che si aprono, l'orlo a smerli; un'ultima riga le chiude il sotto."""
    z = unito(V(*fuori)[None])[0]; y = unito((V(*su) - z * (V(*su) @ z))[None])[0]; x = np.cross(y, z); m = coste * 2 + 1; an = np.radians(np.linspace(-66, 66, m)); cresta = np.where(np.arange(m) % 2 == 1, 1.0, -1.0); cresta[[0, -1]] = -0.4
    u = np.array(righe); n = len(u); largo = 1.72 - 0.40 * (np.abs(an) / an[-1]) ** 2.2 + 0.045 * cresta; ro = u[:, None] * largo[None]; alto = alta * np.interp(u, [0, 0.10, 0.30, 0.50, 0.75, 1.0], [0.42, 0.86, 1.08, 1.0, 0.70, 0.22])[:, None] * np.cos(an * 0.92)[None] ** 0.6 + 0.085 * cresta[None] * u[:, None] ** 0.8
    ro = np.concatenate([ro, ro[-1:] * 0.88]); alto = np.concatenate([alto, np.full((1, m), -0.16)]); q = V(*c)[None, None] + r * (np.sin(an)[None, :, None] * ro[..., None] * x + (np.cos(an)[None, :, None] * ro[..., None] - 0.85) * y + alto[..., None] * z); P = q.reshape(-1, 3); n += 1
    i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing='ij'); k = (i * m + j).ravel(); T = np.concatenate([np.stack([k, k + 1, k + m + 1], 1), np.stack([k, k + m + 1, k + m], 1)]); T = T[np.linalg.norm(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]), axis=1) > 1e-10]
    fa = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); T = T[:, ::-1] if (fa @ z).sum() < 0 else T; fa = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); N = np.zeros_like(P)
    for a in range(3):
        np.add.at(N, T[:, a], fa)
    N[:m] = N[m:2 * m].mean(0); lu = np.concatenate([np.interp(u, [0, 0.3, 1], [0.55, 0.85, 1.0]), [0.10]])[:, None] * np.where(cresta > 0, 1.0, 0.50)[None]
    C = np.stack([lu.ravel(), np.zeros(n * m), (np.arange(n) == n - 2).repeat(m) * 0.55, np.ones(n * m)], 1); f.metti(P, unito(N + z * 1e-6), C, (mat, parte), np.stack([np.concatenate([u, [1.05]]).repeat(m), f.numero() + np.tile(np.linspace(0.02, 0.98, m), n)], 1), T, c, gruppo)


def chiocciola(f, c, asse, su, r, gruppo, mat=9, parte=1, anelli=17, lati=5):
    """Una chiocciola piatta di lago: due giri che si stringono verso il centro."""
    z = unito(V(*asse)[None])[0]; y = unito((V(*su) - z * (V(*su) @ z))[None])[0]; x = np.cross(y, z); t = np.linspace(0, 1, anelli); a = t * 2 * np.pi * 2.0; g = 0.84 * np.exp(-1.75 * t); p = V(*c) + r * (np.cos(a)[:, None] * g[:, None] * x + np.sin(a)[:, None] * g[:, None] * y + (0.14 + 0.44 * t)[:, None] * z); fu = np.cos(a)[:, None] * x + np.sin(a)[:, None] * y
    canna(f, p, r * np.interp(t, [0, 0.04, 1], [0.26, 0.37, 0.07]), unito(fu * 0.5 + z), mat, parte, lati=lati, arco=260, passo=r * 0.8, gruppo=gruppo, radice=V(*c), corpo=np.broadcast_to(z, (anelli, 3)), capi=('punta', 'punta'))


def _verso_punti(T, P, N):
    g = (np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) * N[T[:, 0]]).sum(1) < 0; return np.where(g[:, None], T[:, ::-1], T)


def fascia(f, punti, normali, largo, alto=0.006, mat=3, parte=0, gruppo='', chiusa=True, luce=1.0):
    """Una legatura: un nastro di corda avvolta attorno a una curva chiusa, bombato in mezzo; i giri della corda li disegna la pelle. `normali`: verso fuori."""
    p = np.asarray(punti, float); n = unito(np.asarray(normali, float)); m = len(p); q = np.concatenate([p, p[:1]]) if chiusa else p; k = np.concatenate([n, n[:1]]) if chiusa else n
    tg = unito(np.roll(p, -1, 0) - np.roll(p, 1, 0)) if chiusa else unito(np.gradient(p, axis=0)); tg = np.concatenate([tg, tg[:1]]) if chiusa else tg; lato = unito(np.cross(tg, k)); chi = f.numero(); s = lungo(q); h = len(q)
    P = np.stack([q - lato * largo * 0.5 - k * alto * 0.4, q - lato * largo * 0.28 + k * alto, q + lato * largo * 0.28 + k * alto, q + lato * largo * 0.5 - k * alto * 0.4], 1); N = np.stack([k * 0.5 - lato, k - lato * 0.25, k + lato * 0.25, k * 0.5 + lato], 1)
    i, j = np.meshgrid(np.arange(h - 1), np.arange(3), indexing='ij'); u = (i * 4 + j).ravel(); T = np.concatenate([np.stack([u, u + 1, u + 5], 1), np.stack([u, u + 5, u + 4], 1)]); P, N = P.reshape(-1, 3), unito(N.reshape(-1, 3))
    C = np.stack([np.tile([0.35, 1.0, 1.0, 0.35], h) * luce, np.zeros(h * 4), np.tile([0, 0.3, 0.3, 0], h), np.ones(h * 4)], 1)
    f.metti(P, N, C, (mat, parte), np.stack([np.repeat(s, 4), chi + np.tile([0.04, 0.27, 0.73, 0.96], h)], 1), _verso_punti(T, P, N), np.repeat(q, 4, 0), gruppo)
