# -*- coding: utf-8 -*-
"""Gesti del Mistico (bastone)."""
from moto import *
from moto import _orienta, _spline_q, _hermite, _pendenze, _due_ossa, _PIEGA_GOMITO
from gesti import gesto, guardia, sella, costruisci

A = 'staff'
PRESA = {'R': PRESE[('R', A)], 'L': PRESE[('L', 'fists')]}


def _palmo(stacco):
    """La sinistra a palmo aperto contro l'asta, di traverso alle dita. La donna ha le spalle più strette dell'uomo di 7 cm per parte e le animazioni sono solo
    rotazioni: le sue mani si trovano 15 cm più vicine. Un pugno mancherebbe l'asta; un palmo la tocca comunque, l'uomo con le dita e la donna col polso.
    `stacco`: metri fra il centro del pugno e l'asta, dalla parte del palmo."""
    return dict(PRESA['L'], centro=PRESA['L']['centro'] + 0.050 * PRESA['L']['dita'] - stacco * qv(qi(CORPO.GQ[O['hand_L']]), np.array([0, 1.0, 0])))


# ------------------------------------------------------------------ il bastone fra le mani
# Il bastone vero, ai gradi alti, passa i tre metri e mezzo: conta la strada della CIMA, non quella del polso. Perciò qui la posa dice dove sta il pugno e dove
# guarda la cima; fra una posa e l'altra la cima fa l'arco più corto, il pugno gira attorno alla spalla, e la mano e il gomito si dispongono da soli nel
# modo più comodo lungo tutto il gesto (`_braccio_sciolto`).
def _asta(gq, gp, lato='R'):
    """Dove sta il bastone: centro del pugno e direzione della cima."""
    h, pr = O['hand_' + lato], PRESA[lato]
    return gp[..., h, :] + qv(gq[..., h, :], pr['centro']), qv(gq[..., h, :], pr['lama'])


def _petto(gq):
    return qm(gq[..., O['chest'], :], qi(NEUTRO.gq[O['chest']]))


def _strada(ks, dirs, t, ferme=()):
    """Una direzione che passa per quelle date facendo ogni volta l'arco più corto, liscia come le pose."""
    Q = [np.array([0, 0, 0, 1.0])]
    for a, b in zip(dirs[:-1], dirs[1:]):
        Q.append(qm(da_a(a, b), Q[-1]))
    # `_spline_q` lavora con le rotazioni a destra; qui sono nel mondo (a sinistra): si passa dall'inverso
    return qv(qi(_spline_q(np.asarray(ks, float), qi(np.stack(Q)), t, ferme)), dirs[0])


def _liscia1(v, r):
    n = np.hanning(2 * r + 3)[1:-1]
    return np.convolve(np.pad(v, r, 'edge'), n / n.sum(), 'valid')


_GIRI, _GOMITI = np.arange(0, 360, 10.0), np.arange(-80, 81, 20.0)


def _braccio_sciolto(m, lato, pugno, lama, peso=None, libera=False, presa=None, dita=None, extra=None):
    """La mano `lato` tiene il bastone: centro del pugno in `pugno`, cima verso `lama` (F, 3). Fra tutti i modi di girare la mano attorno all'asta e di
    tenere il gomito sceglie la strada migliore su tutto il gesto: polso naturale, gomito fuori dal busto, niente salti. `peso`: quanto la mano è
    sull'asta, fotogramma per fotogramma; `libera`: agli estremi non deve ritrovare la mano di partenza (è altrove); `dita`: dove devono guardare (F, 3);
    `extra`: una funzione degli orientamenti della mano provati (F, giri, gomiti, 4) che dice quanto costano in più (il verso del ferro: lunghe.py)."""
    c, a, b, h = BRACCIO[lato]
    v, pr, F = (1.0 if lato == 'L' else -1.0), presa or PRESA[lato], len(m.q)
    gq, gp = m.mondo()
    spalla = gp[:, a]
    # la mano trasportata lungo la strada della cima, senza girare attorno all'asta: da lì si misurano i giri
    T = [np.array([0, 0, 0, 1.0])]
    for i in range(1, F):
        T.append(qm(da_a(lama[i - 1], lama[i]), T[-1]))
    inizio = qm(da_a(qv(gq[0, h], pr['lama']), lama[0]), gq[0, h])
    ori0 = qm(np.stack(T), inizio)
    petto = _petto(gq)
    volta = verso(angoli(petto)[0], 0 * petto[:, 0], 0 * petto[:, 0])
    comodo = qv(volta, np.array([v * 0.55, -0.8, -0.35]))
    asse = pugno - spalla
    asse = asse / np.maximum(np.linalg.norm(asse, axis=-1, keepdims=True), 1e-9)

    def polo(gradi):
        g = np.radians(gradi)[..., None] / 2
        u = asse.reshape((F,) + (1,) * (gradi.ndim - 1) + (3,)) if gradi.ndim > 1 else asse
        k = comodo.reshape(u.shape)
        return qv(np.concatenate([np.broadcast_to(u, g.shape[:-1] + (3,)) * np.sin(g), np.cos(g)], -1), np.broadcast_to(k, g.shape[:-1] + (3,)))

    def mano(gradi):
        g = np.radians(gradi)[..., None] / 2
        u, k = (x.reshape((F,) + (1,) * (gradi.ndim - 1) + (x.shape[-1],)) for x in (lama, ori0))
        return qm(np.concatenate([np.broadcast_to(u, g.shape[:-1] + (3,)) * np.sin(g), np.cos(g)], -1), np.broadcast_to(k, g.shape[:-1] + (4,)))

    TH, FI = np.meshgrid(_GIRI, _GOMITI, indexing='ij')
    th, fi = np.broadcast_to(TH, (F,) + TH.shape), np.broadcast_to(FI, (F,) + FI.shape)
    ori = mano(th)
    polso = pugno[:, None, None] - qv(ori, pr['centro'])
    qa, qb = _due_ossa(np.broadcast_to(spalla[:, None, None], polso.shape), polso, polo(fi), L_BRACCIO, _PIEGA_GOMITO[lato])
    tors, piega = torsione_polso(lato, qb, ori)
    gomito = spalla[:, None, None] + qv(qa, np.array([0, L_BRACCIO[0], 0]))
    dentro = np.maximum(0.0, 0.20 - np.linalg.norm((gomito - gp[:, O['spine_1']][:, None, None])[..., [0, 2]], axis=-1))
    alto = np.maximum(0.0, gomito[..., 1] - np.maximum(spalla[:, 1], pugno[:, 1])[:, None, None] - 0.06)
    costo = (tors / 80.0) ** 4 + (piega / 48.0) ** 2 + (fi / 75.0) ** 2 * 0.5 + dentro * 30 + alto * 8
    if dita is not None:
        costo = costo + 6.0 * (1.0 - np.sum(qv(ori, pr['dita']) * qn(dita)[:, None, None], -1))
    if extra is not None:
        costo = costo + extra(ori)

    def estremo(f):
        """Com'è messa la mano nel fotogramma f, in questi stessi angoli."""
        d = qm(gq[f, h], qi(ori0[f]))
        g = np.degrees(2.0 * np.arctan2(np.sum(d[:3] * lama[f]), d[3]))
        u = asse[f]
        mezzo = gp[f, b] - (gp[f, a] + gp[f, h]) * 0.5
        p0, p1 = (x - u * np.dot(x, u) for x in (comodo[f], mezzo))
        return g, np.degrees(np.arctan2(np.dot(np.cross(p0, p1), u), np.dot(p0, p1)))
    capi = [estremo(0), estremo(-1)]
    if not libera:
        for f, (g, p) in ((0, capi[0]), (-1, capi[1])):
            costo[f] += (np.abs((TH - g + 180) % 360 - 180) / 10.0) ** 2 * 50 + (np.abs(FI - np.clip(p, -80, 80)) / 20.0) ** 2 * 50
    # la strada migliore su tutto il gesto
    dg = np.abs((_GIRI[:, None] - _GIRI[None] + 180) % 360 - 180)
    KG, KP = (dg / 10.0) ** 2 * 0.22, (np.abs(_GOMITI[:, None] - _GOMITI[None]) / 20.0) ** 2 * 0.5
    D, da = costo[0].copy(), []
    for f in range(1, F):
        x = D[:, None, :] + KP[None]                        # (giro, gomito nuovo, gomito vecchio)
        jp = x.argmin(-1)
        x = np.take_along_axis(x, jp[..., None], -1)[..., 0]
        y = x[None] + KG[..., None]                         # (giro nuovo, giro vecchio, gomito nuovo)
        ip = y.argmin(1)
        D = np.take_along_axis(y, ip[:, None], 1)[:, 0] + costo[f]
        da.append((ip, np.take_along_axis(jp, ip, 0)))
    i, j = np.unravel_index(D.argmin(), D.shape)
    via = [(i, j)]
    for ip, jp in da[::-1]:
        i, j = ip[i, j], jp[i, j]
        via.append((i, j))
    via = np.array(via[::-1])
    g, p = np.degrees(np.unwrap(np.radians(_GIRI[via[:, 0]]))), _GOMITI[via[:, 1]].astype(float)
    g, p = _liscia1(g, 5), _liscia1(p, 6)
    if not libera:
        w0, w1 = 1 - liscio(np.arange(F) / 7.0), 1 - liscio(np.arange(F)[::-1] / 9.0)
        for w, f, (g0, p0) in ((w0, 0, capi[0]), (w1, -1, capi[1])):
            g = g + w * ((g0 - g[f] + 180) % 360 - 180)
            p = p + w * (p0 - p[f])
        peso = liscio(np.arange(F) / 5.0) * liscio(np.arange(F)[::-1] / 7.0)
    # dove la mano non è (ancora) sua, il gomito resta quello dell'animazione
    w = (np.ones(F) if peso is None else peso)[:, None]
    mezzo = gp[:, b] - (gp[:, a] + gp[:, h]) * 0.5
    mezzo = mezzo / np.maximum(np.linalg.norm(mezzo, axis=-1, keepdims=True), 1e-9)
    prima = m.q[:, [a, b, h]].copy()
    ori = mano(g)
    m.metti_mano(lato, pugno + qv(ori, PRESA[lato]['centro'] - pr['centro']), ori, mezzo * (1 - w) + polo(p) * w, w[:, 0])
    if not libera:
        # (metti_mano dispone braccio e avambraccio a modo suo; i movimenti già pronti, come la sella, no: agli estremi si torna ai loro)
        for f, u in ((0, 1 - liscio(np.arange(F) / 7.0)), (F - 1, 1 - liscio(np.arange(F)[::-1] / 9.0))):
            for k, o in enumerate((a, b, h)):
                d = qlog(qm(qi(m.q[f, o]), prima[f, k]))
                m.q[:, o] = qm(m.q[:, o], qexp(u[:, None] * d))
        m.cambiato()
    return m


def _tardi(t, quando, quanto):
    """Il bastone pesa: parte un attimo dopo il corpo (al più `quanto` secondi, attorno a un terzo di `quando`) e lo riprende a `quando`."""
    s = np.clip(t / quando, 0, 1)
    return t - quanto * 6.75 * s * (1 - s) ** 2


def compone(chiavi, frusta=1.0, sinistra=None, quota=0.0, contro=False, cima=None, palmo=None, stacco=0.006, tardi=None):
    """Come `componi`, ma il bastone va da una posa all'altra per la strada della cima (vedi sopra).
    sinistra: [(t, 0..1), …] quanto la mano sinistra è sull'asta, a `quota` metri dal pugno destro (+ verso la cima; anche [(t, metri), …]);
    contro: la sinistra impugna al rovescio (pollici uno verso l'altro)    cima: la strada della cima detta a parte, una funzione dei tempi (F) → (F, 3)
    palmo: la sinistra non stringe, sta aperta contro l'asta: dove guardano le dita, visto dal petto (x = sinistra, y = su, z = avanti); `stacco`: vedi `_palmo`
    tardi: (quando, quanto): vedi `_tardi`"""
    m = componi(chiavi, frusta, A)
    # il bacino pesa: non cambia passo da un fotogramma all'altro (i piedi restano dove li vuole la posa)
    piante = {s: m._pianta(s) for s in 'LR'}
    capi = m.p[0].copy(), m.p[-1].copy()
    m.p = np.stack([_liscia1(m.p[:, k], 3) for k in range(3)], 1)
    f, F = np.arange(len(m.p))[:, None], len(m.p)
    w0, w1 = 1 - liscio(f / 5.0), 1 - liscio((F - 1 - f) / 5.0)
    m.p = m.p + w0 * (capi[0] - m.p[0]) + w1 * (capi[1] - m.p[-1])
    m.cambiato()
    for s, (pos, ori) in piante.items():
        m.metti_piede(s, pos, ori)
    m.a_terra()
    ks, t = np.array([c[0] for c in chiavi], float), m.t
    ferme = [i for i, c in enumerate(chiavi) if len(c) > 2 and 'ferma' in c[2]]
    ris = [c[1].risolvi() for c in chiavi]
    gq, gp = CORPO.mondo(np.stack([r[0] for r in ris]), np.stack([r[1] for r in ris]))
    pugni, lame = _asta(gq, gp)
    # il pugno gira attorno alla spalla, visto dal petto
    d = qv(qi(_petto(gq)), pugni - gp[:, O['upper_arm_R']])
    r = np.linalg.norm(d, axis=-1)
    mq, mp = m.mondo()
    tb = t if tardi is None else _tardi(t, *tardi)
    pugno = mp[:, O['upper_arm_R']] + qv(_petto(mq), _strada(ks, d / r[:, None], tb, ferme) * _hermite(ks, r[:, None], _pendenze(ks, r[:, None], ferme), tb))
    lama = _strada(ks, lame, tb, ferme) if cima is None else cima(tb)
    _braccio_sciolto(m, 'R', pugno, lama)
    if sinistra is not None:
        w = curva(sinistra, t)
        q = curva(quota, t) if isinstance(quota, (list, tuple)) else np.full(len(t), float(quota))
        verso_dita = None if palmo is None else qv(_petto(m.mondo()[0]), np.asarray(palmo, float))
        _braccio_sciolto(m, 'L', pugno + lama * q[:, None], lama * (-1.0 if contro else 1.0), w, True, None if palmo is None else _palmo(stacco), verso_dita)
        strette = DITA_PUGNO if palmo is None else DITA_PALMO
        m.q[:, DITA['L']] = slerp(m.q[:, DITA['L']], np.broadcast_to(strette, m.q[:, DITA['L']].shape), np.repeat(liscio(w * 1.3)[:, None], len(DITA['L']), 1))
        m.cambiato()
    return m


DITA_PUGNO, DITA_PALMO = (Posa(clip('gioco:fermo')).dita('L', k).risolvi()[0][DITA['L']] for k in ('pugno', 'unite'))


def posa_di(nome, t=0.0):
    return Posa(costruisci(nome), t, A)


def _base():
    return Posa(clip('gioco:fermo', A))


# ------------------------------------------------------------------ guardia e lancio
@gesto('guardia_bastone', A, scia=[0, 0], anello=True)
def guardia_bastone():
    p = _base().bacino(su=-0.06, avanti=0.02, gira=-18, china=0).busto(gira=-20, avanti=-6, piega=0).testa(gira=0, avanti=-5)
    p.mano('R', (-0.32, -0.44, 0.16), lama=(-0.10, 0.94, 0.33))
    p.mano('L', (0.42, -0.26, 0.28), dita=(0.55, 0.35, 0.76), pollice=(0.66, 0.42, -0.62)).dita('L', 'morbida')
    return respiro(p, 2.4)


@gesto('lancio', A, scia=[0, 0], anello=True)
def lancio():
    """La sinistra raccoglie luce a piccoli cerchi, alta e fuori dal fianco; la cima del bastone le risponde disegnandone uno più lento."""
    p = Posa(guardia(A)).bacino(su=-0.03, avanti=0.02, gira=-16).busto(gira=-14, avanti=-5, piega=2).testa(gira=0, avanti=-4)
    p.mano('R', (-0.30, -0.24, 0.34), lama=(0.06, 0.90, 0.43))
    p.mano('L', (0.36, 0.06, 0.38), dita=(0.10, 0.72, 0.68), pollice=(0.80, 0.30, -0.45)).dita('L', 'morbida')
    m = respiro(p, 1.2, 0.8)
    f = 2 * np.pi * m.t / m.dura
    m.ruota('spine_1', list(zip(m.t, zip(3.0 * np.sin(f), 1.2 * (1 - np.cos(f)), -1.5 * np.sin(f)))), tieni=['head'])
    gq, gp = m.mondo()
    # il bastone: la cima si inclina avanti disegnando un cerchio, il pugno la accompagna
    o, l = _asta(gq, gp)
    l2 = qn(l + np.stack([0.15 * np.sin(f), -0.055 * (1 - np.cos(f)), 0.10 * (1 - np.cos(f))], -1))
    m.metti_mano('R', o + np.stack([0.016 * np.sin(f), 0.022 * (1 - np.cos(f)), 0 * f], -1), qm(da_a(l, l2), gq[:, O['hand_R']]))
    # la mano: due cerchi per ogni giro della cima, col palmo che segue
    gq, gp = m.mondo()
    c = np.stack([0.065 * np.sin(2 * f), 0.065 * (1 - np.cos(2 * f)), 0.040 * np.sin(2 * f + 1.2) - 0.040 * np.sin(1.2)], -1)
    k = qm(giro((0, 1, 0), 9 * np.sin(2 * f)), giro((1, 0, 0), -7 * (1 - np.cos(2 * f))))
    m.metti_mano('L', m.pugno('L') + c, qm(k, gq[:, O['hand_L']]))
    m.q[-1], m.p[-1] = m.q[0], m.p[0]
    return m.cambiato()


# ------------------------------------------------------------------ attacchi normali
@gesto('bastone_1', A, segni=[0.45], scia=[0.30, 0.56], libero=0.80)
def bastone_1():
    """Il bastone passa dietro la testa, gira largo da destra e si ferma puntato: la scheggia corre lungo l'asta."""
    g = guardia(A)
    via = Posa(g).bacino(su=-0.03, avanti=-0.04, gira=-28).busto(gira=-32, avanti=-7)
    via.mano('R', (-0.30, -0.16, 0.22), lama=(0.34, 0.92, 0.06)).mano('L', (0.26, -0.14, 0.50), dita=(0.1, 0.5, 0.86), pollice=(-0.9, 0.4, 0)).dita('L', 'aperta')
    carica = Posa(g).bacino(sinistra=-0.07, su=-0.09, avanti=-0.15, gira=-50).busto(gira=-74, avanti=-9, piega=-8)
    carica.mano('R', (-0.42, 0.09, 0.05), lama=(-0.03, 0.57, -0.82)).mano('L', (0.08, -0.02, 0.67), dita=(0, 0.5, 0.86), pollice=(-0.95, 0.2, 0)).dita('L', 'aperta')
    carica.piede('L', tallone=16)
    mezzo = Posa(g).bacino(su=-0.11, avanti=0.04, gira=-22).busto(gira=-26, avanti=0, piega=-5)
    mezzo.mano('R', (-0.34, -0.08, 0.42), lama=(-0.84, 0.50, -0.12)).mano('L', (0.38, -0.12, 0.34), dita=(0.5, 0.3, 0.8)).dita('L', 'aperta')
    mezzo.piede('L', avanti=0.28, gira=0)
    colpo = Posa(g).bacino(sinistra=0.04, su=-0.12, avanti=0.20, gira=6, china=2).busto(gira=22, avanti=3, piega=-1)
    colpo.mano('R', (-0.13, -0.34, 0.58), lama=(0.05, 0.17, 0.98)).mano('L', (0.50, -0.16, -0.18), dita=(0.8, -0.2, -0.5)).dita('L', 'aperta')
    colpo.piede('L', avanti=0.36, gira=2).piede('R', gira=-32, tallone=24)
    segue = Posa(colpo).bacino(su=-0.02, avanti=0.02, gira=10).busto(gira=30, avanti=4, piega=1)
    segue.mano('R', (-0.05, -0.36, 0.57), lama=(0.22, 0.13, 0.96)).mano('L', (0.52, -0.12, -0.28), dita=(0.85, -0.1, -0.55)).dita('L', 'aperta')
    torna = Posa(g).bacino(su=0.02, avanti=0.01, gira=-16).busto(gira=-16, avanti=-7)
    torna.mano('R', (-0.34, -0.40, 0.18), lama=(-0.15, 0.97, 0.20)).mano('L', (0.44, -0.24, 0.22), dita=(0.55, 0.25, 0.8), pollice=(0.7, 0.45, -0.5)).dita('L', 'morbida')
    return compone([(0.0, g), (0.12, via), (0.27, carica), (0.365, mezzo), (0.45, colpo), (0.57, segue, 'ferma'), (1.0, torna), (1.25, g)], tardi=(0.27, 0.03))


@gesto('bastone_2', A, segni=[0.51], scia=[0.40, 0.63], libero=0.86)
def bastone_2():
    """Di rovescio: raccolto a sinistra con due mani, la cima bassa dietro il fianco; passo della destra e il bastone risale aprendo il petto."""
    g = guardia(A)
    via = Posa(g).bacino(sinistra=0.03, su=-0.04, avanti=0.02, gira=2).busto(gira=14, avanti=0, piega=2)
    via.mano('R', (0.02, -0.34, 0.44), lama=(0.42, 0.62, 0.66)).mano('L', (0.30, -0.30, 0.34), dita=(0.4, -0.1, 0.9), pollice=(-0.5, 0.8, 0.2)).dita('L', 'aperta')
    carica = Posa(g).bacino(sinistra=0.07, su=-0.12, avanti=0.02, gira=26).busto(gira=48, avanti=5, piega=7)
    carica.mano('R', (0.30, -0.42, 0.24), lama=(0.74, -0.18, -0.65)).mano('L', (0.22, -0.50, -0.04), dita=(0.5, -0.6, 0.5)).dita('L', 'pugno')
    carica.piede('R', tallone=22, gira=-20)
    tiene = Posa(carica).bacino(su=-0.012, gira=29).busto(gira=52, avanti=6, piega=9)
    tiene.mano('R', (0.32, -0.44, 0.20), lama=(0.68, -0.20, -0.70)).mano('L', (0.22, -0.50, -0.04), dita=(0.5, -0.6, 0.5)).dita('L', 'pugno')
    tiene.piede('R', tallone=26, gira=-20)
    mezzo = Posa(g).bacino(sinistra=0.02, su=-0.13, avanti=0.14, gira=6).busto(gira=20, avanti=3, piega=2)
    mezzo.mano('R', (0.16, -0.38, 0.56), lama=(0.86, -0.12, 0.50)).mano('L', (0.42, -0.36, 0.10), dita=(0.7, -0.4, 0.4)).dita('L', 'aperta')
    mezzo.piede('R', sinistra=-0.02, avanti=0.42, su=0.05, gira=-12, tallone=10)
    colpo = Posa(g).bacino(sinistra=-0.05, su=-0.13, avanti=0.30, gira=-30).busto(gira=-34, avanti=0, piega=-3)
    colpo.mano('R', (-0.16, -0.16, 0.62), lama=(-0.03, 0.16, 0.99)).mano('L', (0.44, -0.10, -0.30), dita=(0.75, 0.0, -0.6)).dita('L', 'aperta')
    colpo.piede('R', sinistra=-0.03, avanti=0.80, gira=-14).piede('L', gira=22, tallone=28, su=0.02)
    segue = Posa(colpo).bacino(su=-0.02, avanti=0.02, gira=-36).busto(gira=-46, avanti=-2, piega=-4)
    segue.mano('R', (-0.30, -0.10, 0.60), lama=(-0.26, 0.28, 0.92)).mano('L', (0.42, -0.06, -0.36), dita=(0.7, 0.1, -0.7)).dita('L', 'aperta')
    torna = Posa(g).bacino(su=0.01, avanti=0.04, gira=-22).busto(gira=-26, avanti=-7)
    torna.mano('R', (-0.48, -0.30, 0.22), lama=(-0.10, 0.96, 0.26)).mano('L', (0.44, -0.20, 0.16), dita=(0.6, 0.25, 0.7), pollice=(0.66, 0.42, -0.62)).dita('L', 'morbida')
    return compone([(0.0, g), (0.15, via), (0.335, carica), (0.40, tiene, 'ferma'), (0.47, mezzo), (0.53, colpo), (0.645, segue, 'ferma'), (1.02, torna),
                    (1.25, g)], sinistra=[(0.10, 0), (0.28, 1), (0.35, 1), (0.50, 0)], quota=0.42, tardi=(0.33, 0.035))


# ------------------------------------------------------------------ colpi base: partono dal lancio
@gesto('dardo_luce', A, segni=[0.16], scia=[0.07, 0.24], libero=0.50, da='lancio')
def dardo_luce():
    """Dal lancio: un respiro indietro, poi tutta la persona si stende dietro la cima; il bastone resta puntato."""
    g, l = guardia(A), posa_di('lancio')
    dietro = Posa(l).bacino(su=-0.04, avanti=-0.03, gira=-26).busto(gira=-36, avanti=-7, piega=-3)
    dietro.mano('R', (-0.42, -0.16, 0.04), lama=(0.10, 0.64, 0.76)).mano('L', (0.20, 0.00, 0.58), dita=(0.05, 0.6, 0.8), pollice=(-0.9, 0.3, 0)).dita('L', 'aperta')
    colpo = Posa(l).bacino(sinistra=0.02, su=-0.09, avanti=0.13, gira=4).busto(gira=18, avanti=1, piega=0)
    colpo.mano('R', (-0.12, -0.18, 0.66), lama=(0.03, 0.10, 0.99)).mano('L', (0.50, -0.14, -0.14), dita=(0.8, 0.0, -0.4)).dita('L', 'aperta')
    colpo.piede('L', avanti=0.20, gira=0).piede('R', gira=-36, tallone=18)
    rincula = Posa(colpo).bacino(avanti=0.03, gira=2).busto(gira=10, avanti=-3)
    rincula.mano('R', (-0.14, -0.14, 0.60), lama=(0.03, 0.27, 0.96)).mano('L', (0.52, -0.08, -0.12), dita=(0.85, 0.15, -0.35)).dita('L', 'aperta')
    regge = Posa(rincula).bacino(gira=-1).busto(gira=8, avanti=-2)
    regge.mano('R', (-0.14, -0.17, 0.61), lama=(0.03, 0.20, 0.98)).mano('L', (0.52, -0.10, -0.06), dita=(0.85, 0.1, -0.2)).dita('L', 'aperta')
    return compone([(0.0, l), (0.075, dietro), (0.16, colpo), (0.25, rincula, 'ferma'), (0.40, regge, 'ferma'), (0.85, g)])


@gesto('sfera_celeste', A, segni=[0.43], scia=[0, 0], libero=0.72, mano='L', da='lancio')
def sfera_celeste():
    """Dal lancio: la sinistra scende a prendere la sfera, la lancia in alto e avanti (0,18), la segue e la spezza chiudendosi (0,43)."""
    g, l = guardia(A), posa_di('lancio')
    prende = Posa(l).bacino(sinistra=0.03, su=-0.10, avanti=-0.03, gira=2).busto(gira=22, avanti=4, piega=8)
    prende.mano('R', (-0.34, -0.26, 0.24), lama=(0.02, 0.90, 0.42)).mano('L', (0.30, -0.42, 0.06), dita=(0.45, 0.10, 0.88), pollice=(0.88, 0.30, -0.35)).dita('L', 'morbida')
    lancia = Posa(l).bacino(sinistra=-0.01, su=-0.01, avanti=0.12, gira=-34).busto(gira=-48, avanti=-7, piega=-4).testa(gira=0, avanti=-12)
    lancia.mano('R', (-0.56, -0.28, -0.12), lama=(-0.30, 0.94, -0.14)).mano('L', (0.22, 0.38, 0.54), dita=(0.12, 0.68, 0.72), pollice=(0.85, 0.2, -0.1)).dita('L', 'aperta')
    lancia.piede('L', avanti=0.16, gira=0).piede('R', tallone=16)
    segue = Posa(lancia).bacino(su=0.01, avanti=0.01).busto(gira=-52, avanti=-9, piega=-4)
    segue.mano('R', (-0.57, -0.27, -0.16), lama=(-0.34, 0.92, -0.20)).mano('L', (0.23, 0.46, 0.50), dita=(0.15, 0.78, 0.60), pollice=(0.90, 0.1, -0.1)).dita('L', 'aperta')
    spezza = Posa(lancia).bacino(su=-0.08, avanti=0.02, gira=-20).busto(gira=-18, avanti=3, piega=4)
    spezza.mano('R', (-0.56, -0.30, -0.10), lama=(-0.36, 0.91, -0.18)).mano('L', (0.50, -0.02, 0.42), dita=(0.60, -0.10, 0.80), pollice=(-0.75, 0.30, 0.55)).dita('L', 'aperta')
    regge = Posa(spezza).busto(gira=-15, avanti=1, piega=4)
    regge.mano('R', (-0.55, -0.31, -0.06), lama=(-0.32, 0.93, -0.12)).mano('L', (0.53, -0.05, 0.38), dita=(0.66, -0.10, 0.74), pollice=(-0.75, 0.30, 0.55)).dita('L', 'aperta')
    return compone([(0.0, l), (0.085, prende), (0.20, lancia), (0.32, segue, 'ferma'), (0.43, spezza), (0.56, regge, 'ferma'), (0.95, g)])


# ------------------------------------------------------------------ i colpi grandi
@gesto('lancia_luce', A, segni=[0.46], scia=[0.33, 0.56], libero=0.86)
def lancia_luce():
    """Il bastone sale dritto fra le due mani, il corpo si allunga sulle punte; poi tutto cade avanti insieme alla lancia che scende dal cielo, e la sinistra,
    lasciata l'asta, cala larga col palmo in giù: è lei che la comanda."""
    g = guardia(A)
    prende = Posa(g).bacino(su=-0.07, avanti=-0.02, gira=-16).busto(gira=-14, avanti=1, piega=0)
    prende.mano('R', (-0.24, -0.16, 0.34), lama=(-0.02, 0.98, 0.16)).mano('L', (-0.10, -0.38, 0.42), dita=(-0.8, 0.3, 0.4)).dita('L', 'unite')
    alto = Posa(g).bacino(su=0.05, avanti=0.02, gira=-14, china=-4).busto(gira=-16, avanti=-15, piega=-2).testa(gira=0, avanti=-13)
    alto.mano('R', (-0.02, 0.46, 0.34), lama=(0.03, 0.95, -0.30)).mano('L', (-0.22, 0.06, 0.44), dita=(-0.8, 0.4, 0.3)).dita('L', 'unite')
    alto.piede('L', tallone=22, su=0.02).piede('R', tallone=18, su=0.015)
    mezzo = Posa(g).bacino(su=-0.06, avanti=0.14, gira=-12, china=2).busto(gira=-12, avanti=6, piega=0)
    mezzo.mano('R', (-0.10, 0.20, 0.50), lama=(0.06, 0.70, 0.71)).mano('L', (0.02, 0.10, 0.62), dita=(-0.10, 0.45, 0.88), pollice=(-0.95, 0.1, 0.0)).dita('L', 'aperta')
    mezzo.piede('L', avanti=0.34, su=0.04, gira=0)
    colpo = Posa(g).bacino(su=-0.21, avanti=0.27, gira=-10, china=6).busto(gira=-6, avanti=19, piega=0).testa(gira=0, avanti=1)
    colpo.mano('R', (-0.16, -0.34, 0.52), lama=(0.08, -0.16, 0.98)).mano('L', (0.42, -0.30, 0.40), dita=(0.50, -0.02, 0.86), pollice=(-0.86, 0.0, 0.50)).dita('L', 'aperta')
    colpo.piede('L', avanti=0.46, gira=0).piede('R', gira=-34, tallone=30, su=0.02)
    segue = Posa(colpo).bacino(su=-0.02, avanti=0.02).busto(gira=-4, avanti=21, piega=0)
    segue.mano('R', (-0.16, -0.36, 0.51), lama=(0.09, -0.20, 0.97)).mano('L', (0.53, -0.40, 0.16), dita=(0.68, -0.08, 0.72), pollice=(-0.72, 0.0, 0.68)).dita('L', 'aperta')
    torna = Posa(g).bacino(su=0.0, avanti=0.02, gira=-18).busto(gira=-20, avanti=-6)
    torna.mano('R', (-0.40, -0.36, 0.22), lama=(-0.10, 0.94, 0.33)).mano('L', (0.44, -0.30, 0.26), dita=(0.55, 0.30, 0.78), pollice=(0.66, 0.42, -0.62)).dita('L', 'morbida')
    return compone([(0.0, g), (0.13, prende), (0.30, alto, 'ferma'), (0.39, mezzo), (0.46, colpo), (0.60, segue, 'ferma'), (1.04, torna), (1.25, g)],
                   sinistra=[(0.0, 0), (0.24, 1), (0.30, 1), (0.41, 0)], quota=[(0.0, -0.40), (0.30, -0.46)], palmo=(-1.0, 0.0, 0.0), stacco=0.022)


@gesto('giudizio_cielo', A, segni=[0.52], scia=[0.40, 0.58], libero=0.92)
def giudizio_cielo():
    """Le braccia si aprono al cielo che si spalanca; poi il piede del bastone batte a terra, la sinistra cala come una sentenza."""
    g = guardia(A)
    stringe = Posa(g).bacino(su=-0.10, avanti=0.0, gira=-6).busto(gira=-6, avanti=7, piega=0).testa(gira=0, avanti=2)
    stringe.mano('R', (-0.16, -0.28, 0.34), lama=(0.10, 0.98, 0.12)).mano('L', (0.10, -0.36, 0.34), dita=(-0.2, 0.3, 0.9), pollice=(0.85, 0.35, 0.1)).dita('L', 'morbida')
    aperto = Posa(g).bacino(su=0.04, avanti=0.03, gira=-6, china=-5).busto(gira=-6, avanti=-17, piega=0).testa(gira=0, avanti=-20)
    aperto.mano('R', (-0.48, 0.40, 0.06), lama=(-0.26, 0.96, 0.06)).mano('L', (0.50, 0.42, 0.06), dita=(0.60, 0.78, 0.10), pollice=(0.1, 0.1, -1.0)).dita('L', 'aperta')
    aperto.piede('L', tallone=14)
    cala = Posa(g).bacino(sinistra=-0.01, su=-0.09, avanti=0.05, gira=-9, china=1).busto(gira=-10, avanti=0, piega=-1).testa(gira=0, avanti=-8)
    cala.mano('R', (-0.44, 0.28, 0.26), lama=(-0.10, 0.99, 0.06)).mano('L', (0.52, 0.30, 0.22), dita=(0.70, 0.60, 0.40), pollice=(-0.40, 0.20, -0.9)).dita('L', 'aperta')
    cala.piede('L', sinistra=0.07, avanti=0.05, su=0.03, gira=4).piede('R', sinistra=-0.02, avanti=-0.02, gira=-42)
    batte = Posa(g).bacino(sinistra=-0.02, su=-0.21, avanti=0.04, gira=-10, china=3).busto(gira=-12, avanti=13, piega=-2).testa(gira=0, avanti=0)
    batte.mano('R', (-0.62, 1.262, 0.36), lama=(0.0, 1.0, 0.0), da='mondo').mano('L', (0.50, -0.34, 0.24), dita=(0.55, -0.20, 0.80), pollice=(-0.80, -0.10, 0.55)).dita('L', 'aperta')
    batte.piede('L', sinistra=0.13, avanti=0.10, gira=8).piede('R', sinistra=-0.04, avanti=-0.04, gira=-40)
    regge = Posa(batte).bacino(su=0.02).busto(gira=-10, avanti=9, piega=-2)
    regge.mano('R', (-0.62, 1.275, 0.36), lama=(0.0, 1.0, 0.02), da='mondo').mano('L', (0.52, -0.30, 0.22), dita=(0.60, -0.10, 0.78), pollice=(-0.80, -0.10, 0.55)).dita('L', 'aperta')
    return compone([(0.0, g), (0.13, stringe), (0.35, aperto, 'ferma'), (0.455, cala), (0.52, batte, 'ferma'), (0.76, regge, 'ferma'), (1.35, g)])


@gesto('tocco_curativo', A, segni=[0.38], scia=[0, 0], libero=0.86, mano='L')
def tocco_curativo():
    """La sinistra raccoglie dal basso, sale fuori dal fianco col palmo in su fino al volto, il corpo con lei; poi offre."""
    g = guardia(A)
    raccoglie = Posa(g).bacino(sinistra=0.05, su=-0.13, avanti=0.0, gira=2).busto(gira=16, avanti=9, piega=9).testa(gira=8, avanti=8)
    raccoglie.mano('R', (-0.42, -0.36, 0.14), lama=(-0.16, 0.97, 0.16)).mano('L', (0.42, -0.56, 0.08), dita=(0.45, -0.35, 0.82), pollice=(0.84, 0.40, -0.30)).dita('L', 'morbida')
    sale = Posa(g).bacino(sinistra=0.0, su=0.045, avanti=0.05, gira=-14).busto(gira=-16, avanti=-13, piega=-3).testa(gira=6, avanti=-10)
    sale.mano('R', (-0.50, -0.32, 0.04), lama=(-0.22, 0.97, 0.06)).mano('L', (0.42, 0.28, 0.36), dita=(0.40, 0.30, 0.86), pollice=(0.86, 0.10, -0.45)).dita('L', 'morbida')
    sale.piede('L', tallone=18, su=0.015).piede('R', tallone=10, su=0.01)
    offre = Posa(g).bacino(sinistra=0.02, su=-0.10, avanti=0.15, gira=-28).busto(gira=-34, avanti=4, piega=3).testa(gira=4, avanti=2)
    offre.mano('R', (-0.52, -0.36, -0.04), lama=(-0.24, 0.96, -0.02)).mano('L', (0.32, 0.04, 0.59), dita=(0.20, 0.14, 0.97), pollice=(0.96, 0.18, -0.15)).dita('L', 'morbida')
    offre.piede('L', avanti=0.22, gira=0).piede('R', tallone=14)
    regge = Posa(offre).bacino(su=0.02).busto(gira=-32, avanti=1, piega=3)
    regge.mano('R', (-0.52, -0.35, -0.02), lama=(-0.23, 0.96, 0.0)).mano('L', (0.34, 0.09, 0.57), dita=(0.24, 0.26, 0.93), pollice=(0.95, 0.18, -0.15)).dita('L', 'aperta')
    return compone([(0.0, g), (0.16, raccoglie), (0.38, sale), (0.56, offre, 'ferma'), (0.78, regge, 'ferma'), (1.2, g)])


@gesto('scudo_giada', A, segni=[0.32], scia=[0.09, 0.24], libero=0.72)
def scudo_giada():
    """Il bastone di traverso, raccolto al petto e poi spinto avanti, un pugno e un palmo aperto: un muro."""
    g = guardia(A)
    raccoglie = Posa(g).bacino(su=-0.12, avanti=-0.05, gira=-14).busto(gira=-2, avanti=0, piega=0)
    raccoglie.mano('R', (-0.10, -0.52, 0.40), lama=(0.84, 0.52, 0.16)).mano('L', (0.02, -0.26, 0.46), dita=(0.0, 0.5, 0.8), pollice=(-0.8, -0.5, 0)).dita('L', 'unite')
    spinge = Posa(g).bacino(su=-0.13, avanti=0.18, gira=-8).busto(gira=6, avanti=5, piega=0)
    spinge.mano('R', (-0.06, -0.24, 0.62), lama=(0.85, 0.52, 0.08)).mano('L', (0.02, 0.10, 0.62), dita=(0.0, 0.4, 0.9), pollice=(-0.8, -0.5, 0)).dita('L', 'unite')
    spinge.piede('L', avanti=0.32, gira=0).piede('R', gira=-36, tallone=14)
    serra = Posa(spinge).bacino(su=-0.03, avanti=0.02).busto(gira=7, avanti=7, piega=0)
    serra.mano('R', (-0.06, -0.21, 0.63), lama=(0.87, 0.49, 0.06)).mano('L', (0.02, 0.10, 0.62), dita=(0.0, 0.4, 0.9), pollice=(-0.8, -0.5, 0)).dita('L', 'unite')
    regge = Posa(serra).bacino(su=0.01).busto(gira=7, avanti=6, piega=0)
    return compone([(0.0, g), (0.20, raccoglie, 'ferma'), (0.32, spinge), (0.47, serra, 'ferma'), (0.62, regge, 'ferma'), (1.0, g)],
                   sinistra=[(0.02, 0), (0.19, 1), (0.64, 1), (0.82, 0)], quota=0.55, contro=True, palmo=(-0.52, 0.85, 0.0), stacco=-0.004, tardi=(0.20, 0.025))


# ------------------------------------------------------------------ interruzione e scatto
@gesto('sigillo_silenzio', A, segni=[0.26], scia=[0, 0], libero=0.58, mano='L')
def sigillo_silenzio():
    """Due dita alte sopra la spalla, poi tese verso il nemico: il corpo si mette di fianco e il bastone resta dietro, in un'unica riga dalla cima alle dita."""
    g = guardia(A)
    segna = Posa(g).bacino(su=-0.04, avanti=-0.05, gira=-24).busto(gira=-22, avanti=-7, piega=-3).testa(gira=0, avanti=0)
    segna.mano('R', (-0.56, -0.28, 0.04), lama=(-0.06, 0.99, 0.08)).mano('L', (0.22, 0.42, 0.26), dita=(-0.10, 0.98, 0.10), pollice=(-0.5, 0.0, -0.85)).dita('L', 'due')
    punta = Posa(g).bacino(sinistra=0.0, su=-0.16, avanti=0.16, gira=-46).busto(gira=-58, avanti=1, piega=-2).testa(gira=0, avanti=0)
    punta.mano('R', (-0.62, -0.14, -0.25), lama=(-0.20, 0.74, -0.64)).mano('L', (0.25, 0.14, 0.65), dita=(-0.06, 0.0, 1.0), pollice=(0.10, 1.0, 0.0)).dita('L', 'due')
    punta.piede('L', avanti=0.36, gira=2).piede('R', gira=-58)
    regge = Posa(punta).bacino(su=0.01, avanti=0.0).busto(gira=-57, avanti=-1, piega=-2)
    regge.mano('R', (-0.62, -0.15, -0.24), lama=(-0.20, 0.76, -0.62)).mano('L', (0.25, 0.16, 0.64), dita=(-0.06, 0.04, 1.0), pollice=(0.10, 1.0, 0.0)).dita('L', 'due')
    return compone([(0.0, g), (0.175, segna, 'ferma'), (0.27, punta), (0.44, regge, 'ferma'), (0.85, g)])


@gesto('passo_luce', A, segni=[0.15], scia=[0.07, 0.42], libero=0.52, intero=0.55)
def passo_luce():
    """Ricompare dentro il giro che ha cominciato altrove: un volteggio intero sospeso da terra, il bastone largo come un raggio, e si posa di tre quarti."""
    g = guardia(A)
    vola = Posa(g).bacino(su=0.10, avanti=0.02, gira=-22, china=-2).busto(gira=-34, avanti=-8, piega=-4).testa(gira=-6, avanti=-6)
    vola.mano('R', (-0.50, -0.06, 0.44), lama=(-0.82, 0.40, -0.38)).mano('L', (0.52, 0.04, 0.16), dita=(0.85, 0.30, 0.35), pollice=(0.2, 0.5, -0.8)).dita('L', 'aperta')
    vola.piede('L', sinistra=-0.10, avanti=0.02, su=0.18, tallone=36, gira=-4).piede('R', sinistra=0.02, avanti=0.04, su=0.10, tallone=48, gira=-30)
    apre = Posa(vola).bacino(su=0.02).busto(gira=-40, avanti=-9, piega=-6)
    apre.mano('R', (-0.52, 0.02, 0.42), lama=(-0.84, 0.33, -0.42)).mano('L', (0.54, 0.10, 0.10), dita=(0.85, 0.40, 0.20), pollice=(0.2, 0.5, -0.8)).dita('L', 'aperta')
    apre.piede('L', sinistra=0.02, avanti=0.0, su=0.02, tallone=36, gira=-4).piede('R', sinistra=0.0, avanti=0.0, su=0.01, tallone=48, gira=-30)
    posa_ = Posa(g).bacino(sinistra=-0.02, su=-0.15, avanti=0.02, gira=-34, china=2).busto(gira=-50, avanti=3, piega=-3).testa(gira=0, avanti=0)
    posa_.mano('R', (-0.56, -0.10, 0.30), lama=(-0.80, 0.46, -0.38)).mano('L', (0.26, -0.10, 0.56), dita=(0.25, 0.25, 0.94), pollice=(-0.6, 0.7, 0.0)).dita('L', 'aperta')
    posa_.piede('L', avanti=0.08, gira=0)
    regge = Posa(posa_).bacino(su=0.02).busto(gira=-47, avanti=1, piega=-3)
    regge.mano('R', (-0.56, -0.13, 0.30), lama=(-0.76, 0.53, -0.36)).mano('L', (0.27, -0.12, 0.55), dita=(0.25, 0.25, 0.94), pollice=(-0.6, 0.7, 0.0)).dita('L', 'aperta')
    torna = Posa(g).bacino(sinistra=-0.01, su=-0.05, avanti=0.01, gira=-26).busto(gira=-34, avanti=-3, piega=-1)
    torna.mano('R', (-0.44, -0.30, 0.26), lama=(-0.14, 0.97, -0.10)).mano('L', (0.36, -0.20, 0.42), dita=(0.45, 0.30, 0.84), pollice=(0.2, 0.8, -0.4)).dita('L', 'morbida')
    m = compone([(0.0, g), (0.10, vola), (0.23, apre), (0.37, posa_), (0.46, regge, 'ferma'), (0.60, torna), (0.75, g)])
    return _volteggia(m, [(0.0, 0), (0.05, 14), (0.19, 180), (0.33, 344), (0.40, 360), (0.75, 360)])


def _volteggia(m, chiavi):
    """Tutto il corpo gira sul posto (verso la sua sinistra): gradi [(t, quanto), …]."""
    y, r, h = giro((0, 1, 0), curva(chiavi, m.t)), CORPO.GQ[O['root']], O['hips']
    m.p = qv(y, m.p)
    m.q[:, h] = qn(qm(qi(r), qm(y, qm(r, m.q[:, h]))))
    return m.cambiato()


# ------------------------------------------------------------------ Suprema
@gesto('collera_cielo', A, segni=[0.50, 0.85, 1.20, 1.55, 1.90], scia=[2.17, 2.44], libero=2.62)
def collera_cielo():
    """Il bastone di traverso levato al cielo con due mani larghe: a ogni ondata il corpo affonda e ne scaglia su un capo, ora l'uno ora l'altro, sempre più in
    alto; in fondo (2,33, quando scende la lancia maestra) strappa giù il cielo fino alle ginocchia."""
    g, LARGO = guardia(A), 0.84

    def barra(p, alto, avanti, pende=0.0, gira=0.0):
        """Le mani a `alto` metri sopra le spalle e `avanti` davanti; `pende`: la cima (a sinistra) più su, `gira`: più avanti. Il bastone gira con le spalle."""
        l = np.array([1.0, pende, gira - np.tan(np.radians(p._busto[0]))])
        l = l / np.linalg.norm(l)
        p.mano('R', (-0.21, alto - l[1] * LARGO / 2, avanti - l[2] * LARGO / 2), lama=l)
        return p.mano('L', (0.21, alto + l[1] * LARGO / 2, avanti + l[2] * LARGO / 2), dita=(-0.1, 0.5, 0.85), pollice=(-1.0, 0.0, 0.0)).dita('L', 'pugno')

    stringe = Posa(g).bacino(su=-0.17, avanti=0.0, gira=-6).busto(gira=-5, avanti=15, piega=0).testa(gira=0, avanti=5)
    barra(stringe, -0.47, 0.37, -0.06)

    def su(q, lato):
        """Un capo del bastone sale di scatto verso il cielo, il fianco da quella parte si allunga."""
        p = Posa(g).bacino(sinistra=0.045 * lato, su=0.05 + 0.02 * q, avanti=0.05, gira=-6 + 3 * lato, china=-4).busto(gira=-4 + 8 * lato, avanti=-10 - 5 * q, piega=-(9 + 3 * q) * lato)
        p.testa(gira=4 * lato, avanti=-20 - 5 * q)
        barra(p, 0.55 + 0.045 * q, 0.14, (0.40 + 0.08 * q) * lato)
        sale, resta = ('L', 'R') if lato > 0 else ('R', 'L')
        return p.piede(resta, tallone=24 + 8 * q, su=0.02 + 0.015 * q).piede(sale, tallone=14 + 8 * q, su=0.012 + 0.015 * q)

    def giu(q, lato):
        """Fra un'ondata e l'altra: si raccoglie, col bastone ancora un poco inclinato da dov'era."""
        p = Posa(g).bacino(sinistra=0.01 * lato, su=-0.12 - 0.05 * q, avanti=0.02, gira=-6, china=1).busto(gira=-5 + 4 * lato, avanti=3 + 2 * q, piega=-4 * lato).testa(gira=0, avanti=-12)
        return barra(p, 0.27 - 0.03 * q, 0.35, 0.22 * lato)
    chiavi = [(0.0, g), (0.22, stringe)]
    for i, w in enumerate((0.50, 0.85, 1.20, 1.55, 1.90)):
        q, lato = i / 4.0, (1, -1)[i % 2]
        if i:
            chiavi.append((w - 0.15, giu(q, -lato)))
        chiavi.append((w, su(q, lato)))
    carica = Posa(g).bacino(su=0.085, avanti=0.0, gira=-6, china=-7).busto(gira=-8, avanti=-21, piega=-7).testa(gira=0, avanti=-16)
    barra(carica, 0.63, -0.02, 0.24)
    carica.piede('L', tallone=30, su=0.035).piede('R', tallone=26, su=0.03)
    mezzo = Posa(g).bacino(su=-0.10, avanti=0.15, gira=-6, china=4).busto(gira=-5, avanti=8, piega=-2).testa(gira=0, avanti=-5)
    barra(mezzo, 0.20, 0.60, 0.05)
    mezzo.piede('L', sinistra=0.08, avanti=0.32, su=0.05, gira=2)
    colpo = Posa(g).bacino(su=-0.34, avanti=0.20, gira=-6, china=9).busto(gira=-2, avanti=30, piega=5).testa(gira=0, avanti=5)
    barra(colpo, -0.52, 0.40, -0.20, 0.10)
    colpo.piede('L', sinistra=0.13, avanti=0.40, gira=6).piede('R', sinistra=-0.10, gira=-40, tallone=26, su=0.02)
    segue = Posa(colpo).bacino(su=-0.02, avanti=0.01).busto(gira=-1, avanti=32, piega=6)
    barra(segue, -0.53, 0.38, -0.22, 0.12)
    torna = Posa(g).bacino(su=0.0, avanti=0.03, gira=-18).busto(gira=-20, avanti=-7)
    torna.mano('R', (-0.44, -0.36, 0.20), lama=(-0.08, 0.95, 0.30)).mano('L', (0.38, -0.28, 0.30), dita=(0.5, 0.35, 0.78), pollice=(0.66, 0.42, -0.62)).dita('L', 'morbida')
    chiavi += [(2.12, carica, 'ferma'), (2.25, mezzo), (2.33, colpo), (2.52, segue, 'ferma'), (2.84, torna), (3.05, g)]
    return compone(chiavi, sinistra=[(0.04, 0), (0.22, 1), (2.56, 1), (2.78, 0)], quota=LARGO, contro=True, tardi=(0.22, 0.02))


# ------------------------------------------------------------------ mosse, aura, Risveglio
@gesto('occhio_ciclone', A, segni=[0.35], scia=[0.12, 1.02], libero=0.80)
def occhio_ciclone():
    """Il pugno alto mescola il cielo: la cima gira larga sopra la testa, due volte, e il corpo le va dietro come attorno a un perno."""
    g = guardia(A)
    asse, ap = qn(np.array([0.32, 0.88, -0.34])), np.radians(37.0)
    fuori = np.array([-0.10, 0.94, 0.33])                     # la cima com'è in guardia: il giro comincia e finisce da quella parte
    e1 = qn(fuori - asse * np.dot(fuori, asse))
    e2 = np.cross(asse, e1)
    giri = [(0.0, 0.0), (0.10, 0.0), (0.35, 210.0), (0.70, 540.0), (1.03, 720.0), (1.25, 720.0)]

    def cima(t):
        f, a = np.radians(curva(giri, t))[:, None], curva([(0.0, np.arccos(np.dot(qn(fuori), asse))), (0.24, ap), (0.90, ap), (1.25, np.arccos(np.dot(qn(fuori), asse)))], t)[:, None]
        return asse * np.cos(a) + (e1 * np.cos(f) + e2 * np.sin(f)) * np.sin(a)
    ch = [(0.0, g)]
    for t in (0.20, 0.31, 0.42, 0.53, 0.64, 0.75, 0.86, 0.97):
        f = float(np.radians(curva(giri, np.array([t]))[0]))
        l = cima(np.array([t]))[0]
        k = 1.0 if t < 0.9 else 0.6
        dx, dz = l[0] - 0.32, l[2] + 0.34                       # da che parte pende la cima: il corpo le fa da contrappeso
        p = Posa(g).bacino(sinistra=-0.075 * k * dx, su=0.0 - 0.02 * (1 - k), avanti=0.04 - 0.075 * k * dz, gira=-14 + 14 * dx).busto(gira=-16 + 22 * dx, avanti=-9 + 9 * k * dz, piega=9 * k * dx)
        p.testa(gira=0, avanti=-11)
        p.mano('R', (-0.24 + 0.12 * k * dx, 0.34, 0.44 + 0.12 * k * dz), lama=l)
        p.mano('L', (0.52, -0.14 - 0.10 * k * dz, 0.18), dita=(0.82, -0.05, 0.50), pollice=(-0.50, -0.10, 0.85)).dita('L', 'aperta')
        ch.append((t, p))
    return compone(ch + [(1.25, g)], cima=cima)


@gesto('benedizione_astri', A, segni=[0.45], scia=[0.24, 0.54], libero=0.77)
def benedizione_astri():
    """Un arco largo sopra la testa, da un fianco all'altro, come a disegnare il cielo; e le braccia restano aperte."""
    g = guardia(A)
    parte = Posa(g).bacino(sinistra=0.05, su=-0.10, avanti=0.02, gira=8).busto(gira=26, avanti=4, piega=6).testa(gira=8, avanti=2)
    parte.mano('R', (0.22, -0.26, 0.44), lama=(0.92, 0.14, 0.36)).mano('L', (-0.02, -0.46, 0.28), dita=(-0.6, 0.0, 0.8), pollice=(0.6, 0.7, 0.3)).dita('L', 'morbida')
    colma = Posa(g).bacino(su=0.0, avanti=0.04, gira=-6).busto(gira=0, avanti=-9, piega=0).testa(gira=0, avanti=-14)
    colma.mano('R', (0.02, 0.38, 0.50), lama=(0.22, 0.97, 0.02)).mano('L', (0.26, -0.18, 0.46), dita=(0.2, 0.4, 0.9), pollice=(0.85, 0.3, 0.0)).dita('L', 'aperta')
    aperte = Posa(g).bacino(sinistra=-0.03, su=0.02, avanti=0.05, gira=-14, china=-4).busto(gira=-16, avanti=-15, piega=-4).testa(gira=0, avanti=-14)
    aperte.mano('R', (-0.54, 0.16, 0.34), lama=(-0.72, 0.62, -0.30)).mano('L', (0.60, 0.16, 0.14), dita=(0.88, 0.40, 0.20), pollice=(0.1, 0.3, -1.0)).dita('L', 'aperta')
    aperte.piede('L', sinistra=0.06, avanti=0.04, gira=4)
    regge = Posa(aperte).bacino(su=-0.01).busto(gira=-15, avanti=-14, piega=-3)
    regge.mano('R', (-0.54, 0.12, 0.34), lama=(-0.67, 0.69, -0.27)).mano('L', (0.60, 0.13, 0.15), dita=(0.90, 0.34, 0.22), pollice=(0.1, 0.3, -1.0)).dita('L', 'aperta')
    return compone([(0.0, g), (0.24, parte, 'ferma'), (0.37, colma), (0.47, aperte), (0.64, regge, 'ferma'), (1.1, g)], tardi=(0.24, 0.03))


@gesto('congiunzione', A, segni=[0.35], scia=[0, 0], libero=1.12)
def congiunzione():
    """Le braccia si aprono a prendere fiato, poi le mani si allineano davanti al volto lungo l'asta e il corpo si raccoglie (0,55); infine salgono, e la
    sinistra resta aperta in cima, sotto le stelle in fila (0,97)."""
    g = guardia(A)
    apre = Posa(g).bacino(su=-0.02, avanti=0.02, gira=-10).busto(gira=-8, avanti=-11, piega=0).testa(gira=0, avanti=-10)
    apre.mano('R', (-0.52, -0.06, 0.26), lama=(-0.24, 0.96, 0.08)).mano('L', (0.56, 0.10, 0.22), dita=(0.70, 0.58, 0.42), pollice=(0.15, 0.4, -0.9)).dita('L', 'aperta')
    allinea = Posa(g).bacino(su=-0.12, avanti=0.0, gira=-8).busto(gira=-6, avanti=8, piega=0).testa(gira=0, avanti=12)
    allinea.mano('R', (0.16, -0.12, 0.46), lama=(0.0, 1.0, -0.06)).mano('L', (-0.24, 0.04, 0.42), dita=(-0.35, 0.90, 0.2), pollice=(0.2, 0.3, -0.9)).dita('L', 'unite')
    fiato = Posa(g).bacino(su=-0.19, avanti=0.0, gira=-8).busto(gira=-6, avanti=13, piega=0).testa(gira=0, avanti=20)
    fiato.mano('R', (0.17, -0.13, 0.44), lama=(0.0, 1.0, -0.09)).mano('L', (-0.24, -0.02, 0.38), dita=(-0.35, 0.90, 0.2), pollice=(0.2, 0.3, -0.9)).dita('L', 'unite')
    sale = Posa(g).bacino(su=-0.04, avanti=0.03, gira=-10).busto(gira=-10, avanti=-4, piega=0).testa(gira=0, avanti=-6)
    sale.mano('R', (0.00, -0.02, 0.48), lama=(-0.05, 1.0, -0.03)).mano('L', (-0.12, 0.38, 0.38), dita=(-0.15, 0.97, 0.2), pollice=(0.3, 0.3, -0.9)).dita('L', 'aperta')
    cielo = Posa(g).bacino(su=0.06, avanti=0.05, gira=-16, china=-5).busto(gira=-20, avanti=-15, piega=-4).testa(gira=0, avanti=-26)
    cielo.mano('R', (-0.50, -0.02, 0.22), lama=(-0.14, 0.99, 0.02)).mano('L', (0.06, 0.70, 0.10), dita=(0.10, 0.99, 0.10), pollice=(0.3, 0.1, -0.95)).dita('L', 'aperta')
    cielo.piede('L', tallone=24, su=0.02).piede('R', tallone=18, su=0.015)
    regge = Posa(cielo).bacino(su=0.005).busto(gira=-20, avanti=-16, piega=-4)
    regge.mano('R', (-0.51, -0.01, 0.21), lama=(-0.15, 0.99, 0.01)).mano('L', (0.07, 0.71, 0.09), dita=(0.10, 0.99, 0.08), pollice=(0.3, 0.1, -0.95)).dita('L', 'aperta')
    return compone([(0.0, g), (0.17, apre), (0.42, allinea), (0.57, fiato, 'ferma'), (0.78, sale), (0.97, cielo), (1.12, regge, 'ferma'), (1.5, g)])


# ------------------------------------------------------------------ in sella (contano solo dalla vita in su)
@gesto('sella_bastone', A, segni=[0.42], scia=[0.28, 0.52], libero=0.74, sella=True)
def sella_bastone():
    """La sinistra alle redini; il bastone gira largo dal fianco del destriero e si punta."""
    g = sella(A)
    su = Posa(g).busto(gira=-22, avanti=0, piega=-3).testa(gira=0, avanti=0)
    su.mano('R', (-0.36, -0.26, 0.20), lama=(0.10, 0.97, 0.16))
    carica = Posa(g).busto(gira=-58, avanti=-5, piega=-7).testa(gira=-4, avanti=0)
    carica.mano('R', (-0.42, 0.05, 0.10), lama=(0.0, 0.64, -0.77)).mano('L', (-0.02, -0.46, 0.36), dita=(-0.1, 0.0, 1.0)).dita('L', 'pugno')
    mezzo = Posa(g).busto(gira=-20, avanti=2, piega=-5).testa(gira=0, avanti=0)
    mezzo.mano('R', (-0.34, -0.06, 0.44), lama=(-0.84, 0.50, -0.10))
    colpo = Posa(g).busto(gira=18, avanti=8, piega=-2).testa(gira=0, avanti=0)
    colpo.mano('R', (-0.18, -0.34, 0.56), lama=(0.05, 0.20, 0.98)).mano('L', (-0.02, -0.50, 0.16), dita=(-0.1, 0.1, 1.0)).dita('L', 'pugno')
    segue = Posa(g).busto(gira=22, avanti=8, piega=-1).testa(gira=0, avanti=0)
    segue.mano('R', (-0.14, -0.35, 0.56), lama=(0.14, 0.20, 0.97)).mano('L', (-0.02, -0.50, 0.14), dita=(-0.1, 0.1, 1.0)).dita('L', 'pugno')
    giu = Posa(g).busto(gira=-4, avanti=4, piega=0).testa(gira=0, avanti=0)
    giu.mano('R', (-0.20, -0.40, 0.32), lama=(0.05, 0.96, 0.26))
    return compone([(0.0, g), (0.09, su), (0.24, carica, 'ferma'), (0.34, mezzo), (0.42, colpo), (0.54, segue, 'ferma'), (0.90, giu), (1.0, giu), (1.1, g)])


@gesto('dardi_astri', A, segni=[0.30], scia=[0, 0], libero=0.66, mano='L', sella=True)
def dardi_astri():
    """Lasciate le redini, la sinistra passa da destra a sinistra sopra la fronte come a sfogliare il cielo: tre stelle si staccano dalle dita, una dopo l'altra."""
    g = sella(A)
    su = Posa(g).busto(gira=-18, avanti=1, piega=-2).testa(gira=0, avanti=0)
    su.mano('R', (-0.34, -0.38, 0.22), lama=(-0.02, 0.98, 0.18)).mano('L', (-0.14, -0.30, 0.34), dita=(-0.5, 0.3, 0.8), pollice=(0.2, 0.8, -0.5)).dita('L', 'morbida')
    raccoglie = Posa(g).busto(gira=-36, avanti=-2, piega=-5).testa(gira=-4, avanti=0)
    raccoglie.mano('R', (-0.46, -0.34, 0.08), lama=(-0.10, 0.98, 0.14)).mano('L', (-0.32, 0.10, 0.34), dita=(-0.65, 0.65, 0.40), pollice=(0.2, 0.7, -0.7)).dita('L', 'unite')
    primo = Posa(g).busto(gira=-14, avanti=-5, piega=-5).testa(gira=0, avanti=-6)
    primo.mano('R', (-0.50, -0.32, 0.04), lama=(-0.18, 0.97, 0.10)).mano('L', (-0.16, 0.51, 0.31), dita=(-0.35, 0.86, 0.38), pollice=(0.3, 0.45, -0.85)).dita('L', 'unite')
    apre = Posa(g).busto(gira=16, avanti=-3, piega=4).testa(gira=0, avanti=-6)
    apre.mano('R', (-0.53, -0.28, 0.00), lama=(-0.28, 0.95, 0.04)).mano('L', (0.42, 0.49, 0.18), dita=(0.62, 0.74, 0.26), pollice=(-0.4, 0.55, -0.73)).dita('L', 'aperta')
    regge = Posa(g).busto(gira=22, avanti=0, piega=6).testa(gira=0, avanti=-2)
    regge.mano('R', (-0.53, -0.28, 0.00), lama=(-0.30, 0.95, 0.04)).mano('L', (0.62, 0.24, 0.18), dita=(0.92, 0.30, 0.25), pollice=(-0.2, 0.9, -0.3)).dita('L', 'aperta')
    giu = Posa(g).busto(gira=4, avanti=4, piega=1).testa(gira=0, avanti=0)
    giu.mano('R', (-0.24, -0.42, 0.28), lama=(-0.02, 0.97, 0.22))
    return compone([(0.0, g), (0.08, su), (0.20, raccoglie), (0.31, primo), (0.40, apre), (0.55, regge, 'ferma'), (0.80, giu), (0.90, giu), (1.0, g)])


@gesto('velo_stelle', A, segni=[0.40], scia=[0.22, 0.50], libero=0.76, sella=True)
def velo_stelle():
    """Il bastone passa da un fianco all'altro sopra la testa, come a stendere un velo; la sinistra lo accompagna aprendosi."""
    g = sella(A)
    su = Posa(g).busto(gira=10, avanti=4, piega=2).testa(gira=2, avanti=0)
    su.mano('R', (-0.08, -0.32, 0.42), lama=(0.40, 0.86, 0.32))
    parte = Posa(g).busto(gira=30, avanti=3, piega=5).testa(gira=6, avanti=0)
    parte.mano('R', (0.16, -0.14, 0.50), lama=(0.86, 0.42, 0.30)).mano('L', (0.02, -0.36, 0.30), dita=(-0.4, 0.2, 0.9), pollice=(0.7, 0.6, 0.2)).dita('L', 'morbida')
    colma = Posa(g).busto(gira=0, avanti=-8, piega=0).testa(gira=0, avanti=-12)
    colma.mano('R', (-0.02, 0.30, 0.50), lama=(0.20, 0.97, -0.04)).mano('L', (0.24, 0.06, 0.48), dita=(0.2, 0.6, 0.75), pollice=(0.85, 0.3, 0.0)).dita('L', 'aperta')
    aperte = Posa(g).busto(gira=-24, avanti=-12, piega=-5).testa(gira=0, avanti=-10)
    aperte.mano('R', (-0.66, 0.10, 0.18), lama=(-0.48, 0.86, -0.18)).mano('L', (0.52, 0.30, 0.20), dita=(0.74, 0.64, 0.20), pollice=(0.2, 0.2, -1.0)).dita('L', 'aperta')
    regge = Posa(g).busto(gira=-23, avanti=-11, piega=-4).testa(gira=0, avanti=-8)
    regge.mano('R', (-0.66, 0.06, 0.19), lama=(-0.44, 0.88, -0.16)).mano('L', (0.54, 0.26, 0.22), dita=(0.78, 0.58, 0.22), pollice=(0.2, 0.2, -1.0)).dita('L', 'aperta')
    giu = Posa(g).busto(gira=-6, avanti=3, piega=0).testa(gira=0, avanti=0)
    giu.mano('R', (-0.24, -0.40, 0.30), lama=(-0.05, 0.97, 0.22))
    return compone([(0.0, g), (0.08, su), (0.22, parte, 'ferma'), (0.33, colma), (0.42, aperte), (0.60, regge, 'ferma'), (0.90, giu), (1.0, giu), (1.1, g)])


@gesto('cometa', A, segni=[0.72], scia=[0.58, 0.82], libero=1.02, sella=True)
def cometa():
    """La sinistra indica il cielo dietro, il bastone sale; quando la cometa arriva calano insieme sul bersaglio."""
    g = sella(A)
    su = Posa(g).busto(gira=-24, avanti=-2, piega=-3).testa(gira=0, avanti=-4)
    su.mano('R', (-0.36, -0.10, 0.24), lama=(0.00, 0.99, 0.10)).mano('L', (0.10, -0.16, 0.46), dita=(0.0, 0.5, 0.86), pollice=(-0.8, 0.4, 0.2)).dita('L', 'due')
    alto = Posa(g).busto(gira=-40, avanti=-15, piega=-6).testa(gira=-6, avanti=-16)
    alto.mano('R', (-0.26, 0.32, 0.36), lama=(0.05, 0.76, -0.65)).mano('L', (0.18, 0.50, 0.44), dita=(0.10, 0.80, 0.60), pollice=(-0.6, 0.5, -0.6)).dita('L', 'due')
    regge = Posa(g).busto(gira=-44, avanti=-17, piega=-7).testa(gira=-6, avanti=-15)
    regge.mano('R', (-0.27, 0.35, 0.33), lama=(0.06, 0.70, -0.71)).mano('L', (0.18, 0.52, 0.42), dita=(0.10, 0.84, 0.54), pollice=(-0.6, 0.5, -0.6)).dita('L', 'due')
    mezzo = Posa(g).busto(gira=-16, avanti=0, piega=-3).testa(gira=0, avanti=-4)
    mezzo.mano('R', (-0.30, 0.22, 0.54), lama=(-0.04, 0.80, 0.60)).mano('L', (0.26, 0.24, 0.52), dita=(0.2, 0.4, 0.9), pollice=(-0.8, 0.4, -0.2)).dita('L', 'due')
    colpo = Posa(g).busto(gira=14, avanti=16, piega=-2).testa(gira=0, avanti=2)
    colpo.mano('R', (-0.20, -0.30, 0.58), lama=(0.05, -0.14, 0.99)).mano('L', (0.42, -0.22, 0.06), dita=(0.7, -0.3, 0.3), pollice=(-0.4, 0.8, 0.3)).dita('L', 'aperta')
    segue = Posa(g).busto(gira=16, avanti=17, piega=-2).testa(gira=0, avanti=2)
    segue.mano('R', (-0.19, -0.32, 0.57), lama=(0.07, -0.17, 0.98)).mano('L', (0.44, -0.20, 0.02), dita=(0.75, -0.25, 0.2), pollice=(-0.4, 0.8, 0.3)).dita('L', 'aperta')
    giu = Posa(g).busto(gira=-2, avanti=6, piega=0).testa(gira=0, avanti=0)
    giu.mano('R', (-0.22, -0.40, 0.32), lama=(0.02, 0.96, 0.26))
    return compone([(0.0, g), (0.12, su), (0.36, alto), (0.52, regge, 'ferma'), (0.64, mezzo), (0.72, colpo), (0.86, segue, 'ferma'), (1.14, giu), (1.25, giu), (1.35, g)])


@gesto('pioggia_stelle', A, segni=[0.42, 0.92, 1.42], scia=[0.16, 0.50], libero=0.80, sella=True)
def pioggia_stelle():
    """Il bastone levato chiama la pioggia e la tiene; la sinistra sale a prendere ogni scroscio e lo tira giù, largo, di fianco."""
    g = sella(A)
    parte = Posa(g).busto(gira=-10, avanti=7, piega=0).testa(gira=0, avanti=4)
    parte.mano('R', (-0.24, -0.34, 0.34), lama=(0.02, 0.97, 0.22)).mano('L', (0.10, -0.36, 0.36), dita=(0.1, 0.1, 1.0), pollice=(0.8, 0.6, 0.0)).dita('L', 'morbida')
    # il richiamo: tutto verso l'alto
    chiama = Posa(g).busto(gira=-20, avanti=-15, piega=2).testa(gira=0, avanti=-18)
    chiama.mano('R', (-0.24, 0.34, 0.46), lama=(0.06, 0.99, 0.08)).mano('L', (0.40, 0.44, 0.26), dita=(0.45, 0.86, 0.20), pollice=(0.2, 0.2, -1.0)).dita('L', 'aperta')

    def prende(q):       # la mano sale sopra la testa, il bastone si piega dalla sua parte
        p = Posa(g).busto(gira=-24, avanti=-12 - 2 * q, piega=-4 - q).testa(gira=0, avanti=-16)
        return p.mano('R', (-0.28, 0.20, 0.44), lama=(0.20 + 0.03 * q, 0.97, 0.00)).mano('L', (0.26, 0.56 + 0.02 * q, 0.34), dita=(0.10, 0.95, 0.30), pollice=(-0.5, 0.2, -0.8)).dita('L', 'morbida')

    def tira(q):         # e cala larga, col palmo in giù; il bastone risale e si apre dall'altra
        p = Posa(g).busto(gira=2 + 4 * q, avanti=-3 + 7 * q, piega=6 + 2 * q).testa(gira=0, avanti=-8 + 5 * q)
        return p.mano('R', (-0.44, 0.22, 0.37), lama=(-0.28 - 0.04 * q, 0.95, 0.0)).mano('L', (0.64, -0.02 - 0.12 * q, 0.24), dita=(0.86, -0.20, 0.46), pollice=(-0.45, 0.1, 0.9)).dita('L', 'aperta')
    fine = Posa(g).busto(gira=-6, avanti=4, piega=0).testa(gira=0, avanti=0)
    fine.mano('R', (-0.24, -0.40, 0.30), lama=(-0.02, 0.97, 0.22))
    return compone([(0.0, g), (0.08, parte), (0.42, chiama), (0.70, prende(0.0)), (0.92, tira(0.0)), (1.20, prende(1.0)), (1.42, tira(1.0)), (1.60, tira(0.9), 'ferma'), (1.88, fine), (2.0, fine), (2.1, g)])
