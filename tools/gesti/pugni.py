# -*- coding: utf-8 -*-
"""Gesti a mani nude (novizi e pellegrini, e chi non ha un'arma): guardia, quattro colpi, sella. Radicato, esplosivo, posizioni larghe e basse.

Il pugno parte dai piedi: prima gira il bacino, poi il busto, poi la spalla. Di spalle un pugno dritto si nasconde dietro il corpo, perciò a ogni colpo il
corpo esce dalla linea (`sinistra` del bacino, `piega` del busto) e il pugno resta a destra della testa. Le mani aperte restano aperte: le dita che
il gioco chiuderebbe le compensa genera.py (moto.py, POSE['fists'])."""
from moto import *
import moto as M
from gesti import gesto, guardia, sella

A = 'fists'
BR = {s: ['shoulder_' + s, 'upper_arm_' + s, 'forearm_' + s, 'hand_' + s] + [OSSA[k] for k in DITA[s]] for s in 'LR'}


# ------------------------------------------------------------------ attrezzi
def posa(base, bac=None, bus=None, tes=None, R=None, L=None, pR=None, pL=None):
    """Una posa in una riga. bac = (sinistra, su, avanti, gira, china, piega) del bacino; bus, tes = (gira, avanti, piega);
    R, L = (dita, dove dalla spalla, dita verso, pollice verso, gomito verso[, da]); con da = 'petto' non solo il posto ma anche le tre direzioni girano
    col busto (davanti al petto è sempre (0, 0, 1)). pR, pL = le voci di Posa.piede."""
    p = Posa(base)
    if bac is not None:
        p.bacino(*bac)
    if bus is not None:
        p.busto(*bus)
    if tes is not None:
        p.testa(*tes)
    volta = verso(bus[0] if bus is not None else angoli(qm(p.gq0[O['chest']], qi(M.NEUTRO.gq[O['chest']])))[0])
    for s, v in (('R', R), ('L', L)):
        if v is not None:
            da = v[5] if len(v) > 5 else 'spalla'
            d, u, g = (None if x is None else qv(volta, np.asarray(x, float)) if da == 'petto' else x for x in v[2:5])
            p.mano(s, v[1], dita=d, pollice=u, gomito=g, da=da).dita(s, v[0])
    for s, v in (('R', pR), ('L', pL)):
        if v is not None:
            p.piede(s, **v)
    return p


def a_fotogramma(chiavi):
    """Gli istanti delle pose sul fotogramma più vicino: una durata che non è un numero intero di sessantesimi guasta l'ultimo."""
    return [(round(c[0] * FPS) / FPS,) + tuple(c[1:]) for c in chiavi]


def monta(chiavi, frusta=1.0, bacino=0.07, salde=()):
    """`componi`, con gli istanti a fotogramma intero, i piedi fuori dal terreno, il bacino che pesa e gli occhi sul nemico (vedi `sguardo`). `bacino` =
    secondi su cui la sua corsa si ammorbidisce (vedi `morbido`); `salde` = gli istanti in cui dev'essere proprio dov'è disegnato (una mano a terra)."""
    chiavi = a_fotogramma(chiavi)
    return sguardo(morbido(componi(chiavi, frusta), bacino, salde).a_terra(), chiavi)


def sguardo(m, chiavi):
    """Chi picchia non perde di vista il bersaglio: fra una posa e l'altra la testa va da uno sguardo all'altro nel mondo, invece di farsi trascinare dal
    petto che gira (sarebbero 50 gradi di testa voltata a metà del colpo). Il collo fa quasi metà della strada, come in `Posa`."""
    h, n, c = O['head'], O['neck'], O['chest']
    pose = [k[1] if isinstance(k[1], Posa) else Posa(k[1]) for k in chiavi]
    mira = np.stack([p._mondo(*p.risolvi())[0][h] for p in pose])
    ferme = [i for i, k in enumerate(chiavi) if len(k) > 2 and 'ferma' in k[2]]
    mira = M._spline_q(np.array([k[0] for k in chiavi]), mira, m.t, ferme)
    gq = m.mondo()[0]
    collo = slerp(gq[:, n], qm(qm(mira, qi(gq[:, h])), gq[:, n]), 0.45)
    m.q[:, n] = qm(qi(gq[:, c]), collo)
    m.q[:, h] = qm(qi(collo), mira)
    return m.cambiato()


def morbido(m, quanto, salde=()):
    """Il bacino pesa: la sua strada passa vicino a quella delle pose con meno strappi possibile, e ai due capi è ferma in guardia. I piedi restano dove
    sono. `quanto`: su quanti secondi, più o meno, si spalma una partenza."""
    if quanto <= 0:
        return m
    piante = {s: m._pianta(s) for s in 'LR'}
    n = len(m.q)
    peso = np.ones(n)
    for t in salde:
        peso[int(round(t * FPS))] = 60.0
    peso[[0, 1, -2, -1]] = 1e4
    meta = m.p.copy()
    meta[1], meta[-2] = meta[0], meta[-1]
    D = np.diff(np.eye(n), 2, axis=0)
    m.p = np.linalg.solve(np.diag(peso) + (quanto * FPS * 0.6) ** 4 * (D.T @ D), peso[:, None] * meta)
    m.p[0], m.p[-1] = meta[0], meta[-1]
    m.cambiato()
    for s, (pos, ori) in piante.items():
        m.metti_piede(s, pos, ori)
    return m


def sfasa(m, ossa, coppie):
    """Le ossa dette fanno lo stesso movimento con un altro passo, [(istante di prima, istante nuovo), …]: una mano che parte prima dell'altra."""
    return m.strato(m.copia().tempo(coppie), ossa)


def _tende(s):
    """+1 se girare il piede sul suo asse x tende la punta (la mette in linea con la gamba)."""
    f, t = O['foot_' + s], O['toe_' + s]
    giu = qv(qi(CORPO.GQ[f]), CORPO.GP[f] - CORPO.GP[O['shin_' + s]])
    punta = qv(qi(CORPO.GQ[f]), CORPO.GP[t] - CORPO.GP[f])
    return 1.0 if qv(giro(M._X, 10.0), punta).dot(giu) > punta.dot(giu) else -1.0


TENDE = {s: _tende(s) for s in 'LR'}
LUNGA = sum(M.L_GAMBA) * 0.997


def gamba(m, s, da, a, chiavi, stacca=0.11, poggia=0.12, col_bacino=False):
    """Una gamba in aria fra `da` (si stacca) e `a` (è di nuovo piantata dov'è nel movimento), comandata dall'anca:
    chiavi = [(t, verso, lungo, ginocchio, caviglia), …]
        verso      direzione dall'anca alla caviglia (sinistra, su, avanti)
        lungo      quanto è distesa: 1 = dritta, 0,5 = raccolta
        ginocchio  da che parte guarda il ginocchio
        caviglia   gradi di punta tesa: 0 = come in piedi, 50 = in linea con la gamba, -15 = tallone in fuori
    `stacca`, `poggia`: in quanti secondi lascia il suolo e ci torna; prima si alza e poi va, prima arriva sul posto e poi scende: così non striscia.
    `col_bacino`: le direzioni girano col bacino (per i calci in giro), sennò sono quelle del mondo."""
    gq, gp = m.mondo()
    c, g, f = M.GAMBA[s]
    i0, i1 = int(round(da * FPS)), min(int(round(a * FPS)), len(m.q) - 1)
    t = np.arange(i0, i1 + 1) / FPS
    volta = verso(angoli(qm(gq[i0:i1 + 1, O['hips']], qi(M.NEUTRO.gq[O['hips']])))[0])
    if not col_bacino:
        volta = np.broadcast_to(np.array([0, 0, 0, 1.0]), volta.shape)
    ks = np.array([k[0] for k in chiavi], float)
    Q, F = [], []
    for k in chiavi:
        u = np.asarray(k[1], float) / np.linalg.norm(k[1])
        gin = np.asarray(k[3], float)
        Q.append(base_q(y=u, z=gin - u * u.dot(gin)))
        F.append(qm(CORPO.R[f], giro(M._X, TENDE[s] * k[4])))
    q, pie = M._spline_q(ks, np.stack(Q), t), M._spline_q(ks, np.stack(F), t)
    lung = (curva([(k[0], k[2]) for k in chiavi], t) if len(chiavi) > 1 else np.full(len(t), float(chiavi[0][2]))) * LUNGA
    anca = gp[i0:i1 + 1, c]
    d, polo = qv(volta, qv(q, np.array([0, 1.0, 0]))), qv(volta, qv(q, np.array([0, 0, 1.0])))
    aria = anca + d * lung[:, None]
    qa, qb = M._due_ossa(anca, aria, polo, M.L_GAMBA, M._PIEGA_GINOCCHIO[s])
    ori = qm(qb, pie)
    # dal suolo e verso il suolo: la quota anticipa lo stacco e ritarda l'appoggio
    wv = np.minimum(liscio((t - da) / (stacca * 0.8)), liscio((a - t) / poggia))
    wh = np.minimum(liscio((t - da - 0.15 * stacca) / stacca), liscio((a - 0.3 * poggia - t) / poggia))
    w3 = np.stack([wh, wv, wh], 1)
    pos = gp[i0:i1 + 1, f] * (1 - w3) + aria * w3
    ori = slerp(gq[i0:i1 + 1, f], ori, wh)
    sotto = np.min([qv(ori, x)[:, 1] for x in SUOLA[s]], 0)
    pos[:, 1] = np.maximum(pos[:, 1], 0.08 * np.minimum(liscio((t - da) / stacca), liscio((a - t) / poggia)) - sotto)
    gin = gp[i0:i1 + 1, g] - anca
    gin = gin / np.maximum(np.linalg.norm(gin, axis=1, keepdims=True), 1e-6)
    polo = gin * (1 - wh[:, None]) + polo * wh[:, None]
    qa, qb = M._due_ossa(anca, pos, polo, M.L_GAMBA, M._PIEGA_GINOCCHIO[s])
    m.q[i0:i1 + 1, c] = qn(qm(qi(gq[i0:i1 + 1, CORPO.padre[c]]), qa))
    m.q[i0:i1 + 1, g] = qn(qm(qi(qa), qb))
    m.q[i0:i1 + 1, f] = qn(qm(qi(qb), ori))
    return m.cambiato()


def perno(m, s, chiavi):
    """Il piede gira sulla pianta senza scivolare: chiavi [(t, gira, tallone alzato[, su]), …] in gradi (la voltata può superare il giro) e metri: `su` =
    il piede si stacca un poco per tornare al suo posto. La pianta resta dov'è nella prima chiave."""
    pos, ori = m._pianta(s)
    i0, i1 = int(round(chiavi[0][0] * FPS)), min(int(round(chiavi[-1][0] * FPS)), len(m.q) - 1)
    punto = pos[i0] + qv(ori[i0], SUOLA[s][1])
    t = np.arange(i0, i1 + 1) / FPS
    k = curva([(c[0], (c[1], c[2], c[3] if len(c) > 3 else 0.0)) for c in chiavi], t)
    v = verso(k[:, 0])
    o = qm(v, np.broadcast_to(M.NEUTRO.gq[O['foot_' + s]], (len(t), 4)))
    o = qm(giro(qv(v, M._X), k[:, 1]), o)
    ori[i0:i1 + 1] = o
    pos[i0:i1 + 1] = punto - qv(o, SUOLA[s][1]) + k[:, 2:3] * np.array([0, 1.0, 0])
    w = np.zeros(len(m.q))
    w[i0:i1 + 1] = 1
    return m.metti_piede(s, pos, ori, w).a_terra()


def punta_mano(m, s, da, a, dove, entra=0.05, esce=0.07):
    """La mano resta piantata in `dove` (nel mondo) fra `da` e `a`, mentre il corpo sopra si assesta; l'orientamento è quello che ha in `da`."""
    i = int(round(da * FPS))
    ori = m.mondo()[0][i, O['hand_' + s]]
    w = np.minimum(liscio((m.t - da + entra) / entra), liscio((a + esce - m.t) / esce))
    return m.metti_mano(s, np.asarray(dove, float), ori, None, w)


def trema(m, da, a, quanto=1.0):
    """Lo sforzo di chi regge un colpo che spinge: busto e braccia vibrano appena, fitte, fra `da` e `a`."""
    t = m.t
    w = quanto * np.minimum(liscio((t - da) / 0.08), liscio((a - t) / 0.12))
    onda = np.sin(2 * np.pi * 11.0 * t) + 0.6 * np.sin(2 * np.pi * 17.0 * t + 1.0)
    m.ruota('chest', [(x, (0.0, y, 0.0)) for x, y in zip(t, 0.45 * w * onda)], tieni=['head'])
    for s, f in (('R', 0.7), ('L', 2.1)):
        onda = np.sin(2 * np.pi * 13.0 * t + f)
        m.ruota('upper_arm_' + s, [(x, (0.5 * y, y, 0.0)) for x, y in zip(t, 0.6 * w * onda)])
    return m


def specchio(come, dove, dita, pollice, gomito, da='petto'):
    """Le due mani uguali e simmetriche: si dice la sinistra, la destra è allo specchio. Per posa(…, **specchio(…))."""
    v = lambda x: None if x is None else (-x[0], x[1], x[2])
    return dict(L=(come, dove, dita, pollice, gomito, da), R=(come, v(dove), v(dita), v(pollice), v(gomito), da))


# ------------------------------------------------------------------ guardia
def _posa_guardia():
    """Larga e bassa, di tre quarti: il palmo sinistro aperto misura la distanza, il pugno destro è già carico al fianco."""
    p = Posa(clip('gioco:fermo', A))
    p.bacino(sinistra=-0.02, su=-0.24, avanti=0.02, gira=-40, china=2, piega=0).busto(gira=-50, avanti=5, piega=4).testa(gira=-8, avanti=4)
    p.mano('L', (0.16, 0.0, 0.48), dita=(0.10, 0.90, 0.40), pollice=(-1, 0.1, 0.1), gomito=(0.6, -0.9, 0)).dita('L', 'aperta')
    p.mano('R', (-0.10, -0.44, 0.10), dita=(0.15, 0.10, 1), pollice=(-1, 0.25, 0), gomito=(-0.6, 0, -1)).dita('R', 'pugno')
    p.piede('R', sinistra=-0.15, avanti=-0.12, gira=-66).piede('L', sinistra=0.03, avanti=0.20, gira=-10)
    return p


@gesto('guardia_pugni', A, anello=True)
def guardia_pugni():
    return respiro(_posa_guardia(), 2.2, 1.0)


# ------------------------------------------------------------------ attacchi normali
@gesto('pugni_1', A, segni=[0.30], scia=[0.23, 0.40], libero=0.62, mano='R')
def pugni_1():
    """Diretto destro: la mano aperta prende la mira, l'anca si torce tutta indietro e scarica il pugno col passo; la testa esce dalla linea, a sinistra,
    e l'altro pugno torna al fianco."""
    g = guardia(A)
    carica = posa(g, bac=(-0.05, 0.0, -0.08, -62, 2, 0), bus=(-86, 0, 2), tes=(-4, 4),
                  L=('aperta', (0.14, 0.04, 0.62), (0.05, 0.75, 0.65), (-1, 0.1, 0), (0.5, -1, 0)),
                  R=('pugno', (-0.18, -0.20, -0.14), None, (-0.8, 0.6, 0), (-0.6, 0.4, -1)))
    colpo = posa(g, bac=(0.15, -0.05, 0.17, 8, 4, 2), bus=(38, 10, 14), tes=(-4, 4, 3),
                 R=('pugno', (-0.17, 0.03, 0.69), (0, 0, 1), (1, 0.35, 0), (-0.9, -0.3, 0)),
                 L=('pugno', (0.16, -0.42, -0.04), None, (1, 0.3, 0), (0.6, 0, -1)),
                 pL=dict(sinistra=0.08, avanti=0.12, gira=-2), pR=dict(gira=-34, tallone=30))
    fine = posa(colpo, bac=(0, -0.01, 0.015, 12, 4, 2), bus=(43, 11, 14), tes=(-4, 4, 3))
    m = monta([(0.0, g), (0.20, carica, 'ferma'), (0.30, colpo), (0.38, fine, 'ferma'), (0.95, g)])
    return sfasa(m, BR['L'], [(0, 0), (0.20, 0.16), (0.30, 0.25), (0.95, 0.95)])


@gesto('pugni_2', A, segni=[0.30], scia=[0.22, 0.42], libero=0.64, mano='L')
def pugni_2():
    """Gancio sinistro: il gomito si alza largo, poi tutto il corpo ruota sulla pianta del piede davanti e il pugno spazza da sinistra a destra."""
    g = guardia(A)
    carica = posa(g, bac=(0.10, -0.03, 0.05, -12, 3, 0), bus=(28, 8, 10), tes=(-2, 4),
                  L=('pugno', (0.44, -0.10, -0.06), None, (0, 1, 0), (0.6, 0.2, -1)),
                  R=('aperta', (0.02, -0.06, 0.34), (0.2, 1, 0.2), (0.3, 0, -1), (-0.5, -1, 0)), pL=dict(gira=14))
    colpo = posa(g, bac=(-0.04, -0.04, 0.05, -58, 2, 0), bus=(-66, 8, -8), tes=(-4, 4),
                 L=('pugno', (0.04, 0.10, 0.42), (-0.85, 0, 0.5), (0, 1, 0), (1, 0.25, -0.1)),
                 R=('pugno', (-0.10, 0.02, 0.34), None, (0, 1, 0), (-0.8, -1, 0), 'petto'), pL=dict(gira=-44, tallone=26), pR=dict(gira=-72))
    fine = posa(colpo, bac=(-0.03, -0.01, 0.0, -68, 2, 0), bus=(-88, 8, -8), tes=(-4, 4),
                L=('pugno', (-0.32, 0.06, 0.32), (-1, 0, -0.1), (0, 1, 0), (0.8, 0.3, 0.4)), pL=dict(gira=-54, tallone=30), pR=dict(gira=-72))
    m = monta([(0.0, g), (0.20, carica, 'ferma'), (0.30, colpo), (0.39, fine, 'ferma'), (0.95, g)])
    return perno(m, 'L', [(0.0, -10, 0), (0.18, 6, 3), (0.30, -46, 22), (0.39, -54, 26), (0.50, -52, 22), (0.64, -30, 12, 0.03), (0.80, -10, 0)])


@gesto('pugni_3', A, segni=[0.33], scia=[0.23, 0.45], libero=0.68, mano='R')
def pugni_3():
    """Montante destro: si accuccia fino quasi a terra, poi le gambe spingono e il pugno sale dritto oltre la testa."""
    g = guardia(A)
    carica = posa(g, bac=(-0.08, -0.19, 0.0, -58, 10, -4), bus=(-82, 26, -12), tes=(-6, -6),
                  L=('aperta', (0.12, 0.12, 0.48), (0.0, 1, 0.3), (-1, 0, 0), (0.6, -1, 0)),
                  R=('pugno', (-0.24, -0.62, 0.0), None, (-0.6, 0.2, 1), (-0.6, 0.2, -1)))
    colpo = posa(g, bac=(0.08, 0.08, 0.16, 4, -4, 2), bus=(30, -10, 10), tes=(-2, -8),
                 R=('pugno', (-0.06, 0.34, 0.46), (0, 1, 0.25), (-1, 0, 0), (-0.4, -1, 0.3)),
                 L=('pugno', (0.14, -0.40, -0.02), None, (1, 0.3, 0), (0.5, 0, -1)), pL=dict(avanti=0.06, gira=-4), pR=dict(gira=-28, tallone=36))
    fine = posa(colpo, bac=(0, 0.04, 0.0, 14, -4, 2), bus=(44, -14, 12), tes=(-2, -14),
                R=('pugno', (0.0, 0.64, 0.26), (0, 1, 0.1), (-1, 0, 0), (-0.6, -1, 0.5)))
    m = monta([(0.0, g), (0.20, carica, 'ferma'), (0.33, colpo), (0.43, fine, 'ferma'), (1.0, g)])
    return sfasa(m, BR['L'], [(0, 0), (0.20, 0.17), (0.33, 0.29), (1.0, 1.0)])


@gesto('pugni_4', A, segni=[0.33], scia=[0.23, 0.42], libero=0.70, mano='piede_R')
def pugni_4():
    """Calcio frontale alto e diretto sinistro insieme: il ginocchio destro sale al petto, l'anca spinge e la pianta del piede arriva alla testa; il pugno
    sinistro va avanti a bilanciare, il destro indietro. Correndo, quando le gambe non sono sue, resta il pugno."""
    g = guardia(A)
    ginocchio = posa(g, bac=(0.18, 0.05, 0.14, 2, 4, 0), bus=(18, 8, 4), tes=(-4, 4),
                     L=('pugno', (0.28, -0.12, -0.04), None, (0, 1, 0), (0.6, 0, -1)),
                     R=('aperta', (0.0, -0.04, 0.44), (0.1, 1, 0.3), (1, 0, 0), (-0.6, -1, 0)), pL=dict(gira=16))
    colpo = posa(g, bac=(0.24, 0.10, 0.20, 38, -16, 10), bus=(-18, -18, 22), tes=(2, 0, 6),
                 L=('pugno', (0.14, 0.03, 0.68), (0, 0, 1), (-1, 0.3, 0), (1, -0.3, 0)),
                 R=('pugno', (-0.42, -0.34, -0.24), None, (0, 0.4, 1), (-0.4, 0.2, -1)), pL=dict(gira=40, tallone=8))
    giu = posa(g, bac=(0.12, 0.0, 0.16, 2, 0, 0), bus=(-22, 4, 4), pL=dict(gira=20))
    m = monta([(0.0, g), (0.20, ginocchio), (0.33, colpo), (0.40, posa(colpo, bac=(0, 0, 0.01, 40, -16, 10), bus=(-22, -18, 22), tes=(2, 0, 6)), 'ferma'), (0.57, giu), (1.0, g)])
    m = perno(m, 'L', [(0.0, -10, 0), (0.18, 14, 0), (0.33, 40, 8), (0.42, 42, 6), (0.52, 38, 2), (0.66, 14, 2, 0.03), (0.82, -10, 0)])
    alto = (-0.26, 0.42, 1.0)
    return gamba(m, 'R', 0.05, 0.76, [(0.13, (-0.40, -0.70, 0.35), 0.62, (-0.3, 0.7, 1), 25), (0.235, (-0.34, -0.40, 0.64), 0.50, (-0.2, 1, 0.8), 20), (0.33, alto, 0.985, (-0.3, 1, 0), 5),
                                      (0.39, alto, 0.97, (-0.3, 1, 0), 5), (0.53, (-0.40, -0.30, 0.55), 0.62, (-0.2, 0.6, 1), 25)], stacca=0.15, poggia=0.20)


# ------------------------------------------------------------------ colpi base


# ------------------------------------------------------------------ in sella
def _in_sella(R, L=None, **corpo):
    """Una posa in sella: si dicono busto, testa e mano destra; le dita, dove non si dice, sono chiuse sulle redini."""
    return posa(sella(A), R=R, L=L, **corpo)


def al_galoppo(chiavi):
    """`monta` per chi sta in sella: gambe e bacino li muove il destriero."""
    chiavi = a_fotogramma(chiavi)
    return sguardo(componi(chiavi), chiavi)


def _seduto():
    return Posa(sella(A)).dita('L', 'pugno').dita('R', 'pugno')


def redini(m, tira=()):
    """La sinistra resta sulle redini mentre il busto si muove; `tira` = [(t, (sinistra, su, avanti)), …]: quanto le porta con sé."""
    gq, gp = m.mondo()
    h = O['hand_L']
    pugno = gp[0, h] + qv(gq[0, h], M.PRESE[('L', 'fists')]['centro'])
    dove = pugno + (curva([(t, v) for t, v in tira], m.t) if len(tira) else 0.0)
    n = m.copia().metti_mano('L', np.broadcast_to(dove, (len(m.q), 3)), gq[0, h], None)
    w = np.minimum(liscio(m.t / 0.10), liscio((m.dura - m.t) / 0.14))
    for k in BRACCIO['L'][1:]:
        m.q[:, k] = slerp(m.q[:, k], n.q[:, k], w)
    return m.cambiato()


@gesto('sella_pugni', A, segni=[0.32], scia=[0.22, 0.44], libero=0.62, sella=True, mano='R')
def sella_pugni():
    """In sella: il pugno si carica largo dietro la spalla, col busto torto; poi il cavaliere si sporge a destra e lo scarica dall'alto su chi sta a terra."""
    g = _seduto()
    carica = _in_sella(('pugno', (-0.30, 0.14, -0.22), None, (-0.4, 1, 0.3), (-0.9, 0.1, -0.7)), bus=(-54, 0, 6), tes=(-6, 6))
    colpo = _in_sella(('pugno', (-0.30, -0.26, 0.60), (-0.3, -0.4, 1), (0.9, 0.3, 0.3), (-1, 0.3, -0.2)), bus=(30, 24, -16), tes=(-4, 12, -4))
    fine = _in_sella(('pugno', (-0.22, -0.32, 0.60), (-0.2, -0.45, 1), (0.9, 0.3, 0.3), (-1, 0.3, -0.2)), bus=(38, 28, -17), tes=(-4, 12, -4))
    m = al_galoppo([(0.0, g), (0.20, carica, 'ferma'), (0.317, colpo), (0.40, fine, 'ferma'), (0.95, g)])
    return redini(m, [(0.0, (0, 0, 0)), (0.20, (-0.02, 0.03, 0.05)), (0.317, (0.02, 0.04, -0.05)), (0.95, (0, 0, 0))])
