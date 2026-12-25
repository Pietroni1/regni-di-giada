# -*- coding: utf-8 -*-
"""Gesti del Monaco (armi da pugno): guardia, quattro colpi normali, tecniche, sella. Radicato, esplosivo, posizioni larghe e basse.

Il pugno parte dai piedi: prima gira il bacino, poi il busto, poi la spalla. Di spalle un pugno dritto si nasconde dietro il corpo, perciò a ogni colpo il
corpo esce dalla linea (`sinistra` del bacino, `piega` del busto) e il pugno resta a destra della testa. Le mani aperte restano aperte: le dita che
il gioco chiuderebbe le compensa genera.py (moto.py, POSE['fists'])."""
from moto import *
import moto as M
from gesti import gesto, guardia, sella

A = 'fists'
BR = {s: ['shoulder_' + s, 'upper_arm_' + s, 'forearm_' + s, 'hand_' + s] + [OSSA[k] for k in DITA[s]] for s in 'LR'}


# ------------------------------------------------------------------ attrezzi del Monaco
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
@gesto('pugno_ferro', A, segni=[0.32], scia=[0.20, 0.44], libero=0.72, mano='R')
def pugno_ferro():
    """Affondo profondo: il pugno parte da dietro la schiena, passa dal fianco e arriva con tutta l'anca; l'altro gomito tira indietro, alto, come chi tende un arco."""
    g = guardia(A)
    carica = posa(g, bac=(-0.08, -0.08, -0.08, -66, 6, 0), bus=(-94, 6, 0), tes=(-4, 2),
                  L=('pugno', (0.06, 0.12, 0.44), (0, 1, 0.2), (-1, 0, 0), (0.7, -1, 0)),
                  R=('pugno', (-0.16, -0.36, -0.32), None, (-1, 0.4, 0), (-0.5, 0.4, -1)))
    colpo = posa(g, bac=(0.08, -0.17, 0.35, 18, 6, 2), bus=(54, 18, 10), tes=(-2, 0, 3),
                 R=('pugno', (-0.14, -0.06, 0.70), (0, 0, 1), (1, 0.3, 0), (-0.9, -0.3, 0)),
                 L=('pugno', (0.06, -0.02, 0.18), None, (0, 1, 0), (1, 0.25, -0.8)),
                 pL=dict(sinistra=0.06, avanti=0.40, gira=2), pR=dict(avanti=0.12, gira=-34, tallone=36))
    fine = posa(colpo, bac=(0, -0.01, 0.02, 22, 6, 2), bus=(58, 19, 10), tes=(-2, 0, 3))
    m = monta([(0.0, g), (0.165, carica, 'ferma'), (0.32, colpo), (0.42, fine, 'ferma'), (1.0, g)], bacino=0.09)
    return sfasa(m, BR['L'], [(0, 0), (0.165, 0.15), (0.32, 0.28), (1.0, 1.0)])


ALA_R = ('unite', (-0.70, 0.42, -0.14), (-1, 0.15, -0.1), (0, 0, 1), (0, -0.4, -1), 'petto')
ALA_L = ('unite', (0.80, 0.20, -0.10), (1, 0.0, -0.1), (0, 0, 1), (0, -0.4, -1), 'petto')


@gesto('calcio_gru', A, segni=[0.40], scia=[0.0, 0.0], libero=0.84, intero=0.74, mano='piede_R')
def calcio_gru():
    """La gru: si avvolge, salta girando su se stessa verso destra con le braccia spalancate ad ala e la gamba tesa falcia all'altezza della testa."""
    g = guardia(A)
    avvolta = posa(g, bac=(0.04, -0.05, 0.03, -14, 8, 0), bus=(16, 16, 4), tes=(-6, 6),
                   R=('unite', (0.16, -0.16, 0.36), (1, -0.2, 0.1), (0, 0.3, 1), (-0.8, -0.6, 0), 'petto'),
                   L=('unite', (0.42, -0.06, -0.26), (0.4, -0.4, -1), (-1, 0, 0), (1, 0.2, 0), 'petto'))
    stacca = posa(g, bac=(0.08, 0.20, 0.07, -80, 2, 4), bus=(-100, 4, 6), tes=(-52, 4), R=ALA_R, L=ALA_L, pL=dict(gira=-40))
    apre = posa(g, bac=(0.10, 0.37, 0.10, -168, 0, 12), bus=(-192, 2, 20), tes=(-172, 2, 6), R=ALA_R, L=ALA_L, pL=dict(gira=-120))
    colpo = posa(g, bac=(0.10, 0.38, 0.12, -252, 0, 20), bus=(-270, 2, 34), tes=(-300, 0, 14), R=ALA_R, L=ALA_L, pL=dict(gira=-220))
    dopo = posa(g, bac=(0.05, 0.22, 0.08, -330, 4, 10), bus=(-342, 6, 16), tes=(-362, 4, 4), R=ALA_R, L=ALA_L, pL=dict(gira=-368))
    atterra = posa(g, bac=(0.0, -0.10, 0.03, -392, 8, 0), bus=(-396, 14, 0), tes=(-368, 4),
                   R=('unite', (-0.62, -0.02, 0.10), (-1, -0.3, 0.2), (0, 0, 1), (0, -0.6, -1), 'petto'), L=('unite', (0.60, 0.08, 0.26), (0.8, 0.1, 0.6), (-0.4, 0, 1), (0.3, -1, -0.3), 'petto'))
    m = monta([(0.0, g), (0.12, avvolta, 'ferma'), (0.21, stacca), (0.30, apre), (0.40, colpo), (0.517, dopo), (0.63, atterra, 'ferma'), (1.1, g)], bacino=0.10)
    m = perno(m, 'L', [(0.0, -10, 0), (0.09, -8, 6), (0.17, -22, 24)])
    m = gamba(m, 'L', 0.165, 0.56, [(0.22, (0.08, -1, -0.05), 0.80, (0.1, 0.1, 1), 45), (0.32, (0.06, -1, 0.10), 0.72, (0.2, 0.2, 1), 45), (0.46, (0.06, -1, 0.08), 0.76, (0.2, 0.2, 1), 40)],
              stacca=0.07, poggia=0.10, col_bacino=True)
    return gamba(m, 'R', 0.12, 0.70, [(0.20, (-0.40, -0.62, 0.34), 0.60, (-0.4, 0.4, 1), 30), (0.31, (-0.90, -0.02, 0.28), 0.76, (0, 0.6, 1), 35), (0.40, (-1, 0.30, -0.08), 0.985, (0.1, 0.6, 1), 40),
                                      (0.48, (-0.95, 0.05, -0.36), 0.94, (0.1, 0.5, 1), 40), (0.59, (-0.55, -0.70, -0.25), 0.76, (-0.3, 0.2, 1), 30)], stacca=0.10, poggia=0.13, col_bacino=True)


# ------------------------------------------------------------------ tecniche potenti
@gesto('onda_chi', A, segni=[0.50], scia=[0.40, 0.56], libero=1.0, mano='R')
def onda_chi():
    """Le due mani aperte raccolgono l'aria in un giro largo e la chiudono in una sfera davanti al ventre, col peso tutto dietro; poi un passo e i due palmi
    spingono, staccati, e reggono finché il fascio corre."""
    g = guardia(A)
    apre = posa(g, bac=(-0.03, 0.02, -0.05, -40, 2, 0), bus=(-36, -4, 0), tes=(-6, 2),
                R=('aperta', (-0.68, 0.16, 0.12), (-0.9, 0.2, 0.4), (0, 1, 0.3), (0, -1, -0.5), 'petto'),
                L=('aperta', (0.66, 0.24, 0.20), (0.9, 0.3, 0.4), (0, 1, 0.3), (0, -1, -0.5), 'petto'))
    sfera = posa(g, bac=(-0.09, -0.12, -0.13, -60, 8, 0), bus=(-72, 16, -4), tes=(-6, 6),
                 R=('morbida', (-0.10, -0.46, 0.32), (0.9, 0.1, 0.4), (-0.3, 0, 1), (-1, -0.2, -0.5), 'petto'),
                 L=('morbida', (0.04, -0.06, 0.42), (-0.9, 0.05, 0.4), (-0.4, 0, -1), (1, 0.4, 0), 'petto'), pR=dict(gira=-72))
    colpo = posa(g, bac=(0.05, -0.12, 0.24, -4, 6, 0), bus=(-2, 14, 0), tes=(-2, 2), pL=dict(sinistra=0.04, avanti=0.26, gira=0), pR=dict(gira=-44, tallone=16),
                 **specchio('aperta', (0.21, 0.10, 0.80), (0.28, 0.82, 0.60), (-1, 0.35, 0), (1, -0.4, 0)))
    regge = posa(colpo, bac=(0, 0.0, -0.05, -4, 5, 0), bus=(-2, 11, 0), tes=(-2, 3), **specchio('aperta', (0.22, 0.12, 0.75), (0.28, 0.82, 0.60), (-1, 0.35, 0), (1, -0.4, 0)))
    m = monta([(0.0, g), (0.17, apre), (0.38, sfera, 'ferma'), (0.50, colpo), (0.92, regge, 'ferma'), (1.3, g)])
    return trema(m, 0.50, 0.96, 1.0)


@gesto('palmo_chi', A, segni=[0.24], scia=[0.15, 0.32], libero=0.56, mano='R')
def palmo_chi():
    """Mezzo passo e palmo destro al petto: il braccio sinistro si tende dietro, aperto, e fa col destro una linea sola."""
    g = guardia(A)
    carica = posa(g, bac=(-0.04, -0.03, -0.05, -58, 3, 0), bus=(-78, 2, 2), tes=(-4, 4),
                  R=('aperta', (-0.18, 0.06, -0.10), (-0.1, 1, 0.1), (0.6, 0, -0.8), (-0.7, -0.6, -0.8)),
                  L=('aperta', (0.10, 0.02, 0.58), (0.0, 0.9, 0.4), (-1, 0, 0), (0.6, -1, 0)))
    colpo = posa(g, bac=(0.12, -0.08, 0.20, 16, 4, 2), bus=(48, 10, 12), tes=(-2, 4, 3),
                 R=('aperta', (-0.16, 0.10, 0.68), (-0.1, 1, 0.25), (1, 0.1, 0), (-1, -0.4, 0)),
                 L=('aperta', (0.40, -0.14, -0.52), (0.6, -0.1, -0.8), (0, 1, 0), (0.6, -0.4, 0.6)),
                 pL=dict(sinistra=0.05, avanti=0.14, gira=0), pR=dict(sinistra=0.04, avanti=0.20, gira=-32, tallone=22))
    fine = posa(colpo, bac=(0, -0.01, 0.015, 20, 4, 2), bus=(53, 11, 12), tes=(-2, 4, 3))
    return monta([(0.0, g), (0.13, carica, 'ferma'), (0.24, colpo), (0.32, fine, 'ferma'), (0.8, g)], bacino=0.09)


@gesto('raffica', A, segni=[0.66], scia=[0.12, 0.78], libero=1.02, mano='R')
def raffica():
    """Piantato a cavallo, cinque pugni fitti a ventaglio, sinistro e destro, alti e bassi; sul quinto il destro si
    carica in alto, sopra la spalla, e cala avanti con tutto il corpo: il pugno enorme."""
    g = guardia(A)
    piedi = dict(pR=dict(sinistra=-0.10, avanti=0.24, gira=-40), pL=dict(sinistra=0.06, avanti=-0.02, gira=16))
    fianco = specchio('pugno', (0.30, -0.14, 0.14), None, (0.4, 1, 0), (0.7, 0, -1))

    def pugno(lato, dove, gira, piega, su=0.0):
        v = 1 if lato == 'L' else -1
        d = np.asarray(dove, float)
        b = {**fianco, lato: ('pugno', dove, tuple(d / np.linalg.norm(d)), (-v, 0.3, 0), (v, -0.4, 0))}
        return posa(g, bac=(0.02, -0.13 + su, 0.07, gira * 0.35 - 6, 5, 0), bus=(gira, 12, piega), tes=(-4, 2), **b, **piedi)
    uno, due = pugno('L', (0.20, 0.12, 0.62), -30, -5), pugno('R', (-0.22, 0.0, 0.64), 28, 5, -0.01)
    tre, quattro = pugno('L', (0.26, -0.12, 0.60), -30, -5, 0.01), pugno('R', (-0.18, 0.18, 0.62), 28, 5)
    cinque = posa(g, bac=(-0.04, -0.15, 0.03, -44, 8, 0), bus=(-76, 12, -2), tes=(-4, 2),
                  L=('pugno', (0.12, 0.04, 0.66), (0, 0, 1), (-1, 0.3, 0), (1, -0.4, 0)), R=('pugno', (-0.32, 0.22, -0.06), None, (0, 0.4, 1), (-1, 0.5, -0.5)), **piedi)
    enorme = posa(g, bac=(0.08, -0.21, 0.34, 20, 10, 2), bus=(54, 30, 14), tes=(-2, 6, 3),
                  R=('pugno', (-0.13, -0.06, 0.71), (0, -0.1, 1), (1, 0.3, 0), (-1, 0.2, 0)), L=('pugno', (0.42, 0.30, -0.34), None, (0, 0, 1), (0.4, 0.4, -1)),
                  pL=dict(sinistra=0.08, avanti=0.36, gira=2), pR=dict(sinistra=-0.04, avanti=0.20, gira=-34, tallone=34))
    fine = posa(enorme, bac=(0, -0.01, 0.01, 23, 10, 2), bus=(57, 32, 14), tes=(-2, 6, 3), R=('pugno', (-0.13, -0.08, 0.68), (0, -0.1, 1), (1, 0.3, 0), (-1, 0.2, 0)))
    return monta([(0.0, g), (0.18, uno), (0.267, due), (0.35, tre), (0.433, quattro), (0.533, cinque), (0.667, enorme), (0.77, fine, 'ferma'), (1.35, g)], frusta=0.7, bacino=0.09)


# ------------------------------------------------------------------ difesa e cura
@gesto('pelle_bronzo', A, segni=[0.30], scia=[0.0, 0.0], libero=0.80)
def pelle_bronzo():
    """Braccia incrociate davanti al petto e un ginocchio su; poi il piede batte a terra, i pugni scendono larghi ai fianchi e il petto si gonfia."""
    g = guardia(A)
    croce = posa(g, bac=(0.10, 0.06, 0.08, -16, 4, 0), bus=(-10, 12, 0), tes=(-4, 10),
                 R=('pugno', (0.15, 0.10, 0.30), (0.5, 1, 0.1), (-0.6, 0.3, -1), (-1, -0.6, 0.2), 'petto'), L=('pugno', (-0.15, 0.10, 0.37), (-0.5, 1, 0.1), (0.6, 0.3, -1), (1, -0.6, 0.2), 'petto'),
                 pL=dict(gira=8))
    alto = posa(croce, bac=(0.04, 0.06, 0.02, -8, 2, 4), bus=(0, 6, 4), tes=(-2, 6))
    batte = posa(g, bac=(0.0, -0.17, 0.06, -4, -2, 0), bus=(0, -8, 0), tes=(-2, 0), pR=dict(sinistra=-0.12, avanti=0.30, gira=-42), pL=dict(sinistra=0.06, gira=24),
                 **specchio('pugno', (0.50, -0.42, 0.10), (0.1, -1, 0.15), (-0.5, 0, 1), (1, 0.1, -0.5)))
    gonfia = posa(batte, bac=(0, 0.03, 0.0, -4, -3, 0), bus=(0, -14, 0), tes=(-2, -6), **specchio('pugno', (0.54, -0.38, 0.06), (0.15, -1, 0.15), (-0.5, 0, 1), (1, 0.1, -0.5)))
    m = monta([(0.0, g), (0.26, croce), (0.39, alto, 'ferma'), (0.49, batte), (0.76, gonfia, 'ferma'), (1.15, g)])
    su = (-0.42, -0.50, 0.62)
    return gamba(m, 'R', 0.14, 0.49, [(0.24, (-0.36, -0.70, 0.40), 0.66, (-0.5, 0.6, 1), 25), (0.36, su, 0.56, (-0.5, 0.6, 1), 15), (0.42, su, 0.56, (-0.5, 0.6, 1), 10)], stacca=0.13, poggia=0.075)


@gesto('vortice_interiore', A, segni=[0.48], scia=[0.08, 0.60], libero=0.98)
def vortice_interiore():
    """Un cerchio largo con le due mani insieme, da sinistra in basso, sopra la testa, a destra; il peso passa da una gamba all'altra, poi i palmi scendono
    davanti e tengono giù la corrente."""
    g = guardia(A)
    basso = posa(g, bac=(0.07, -0.05, 0.05, -14, 6, 0), bus=(16, 14, 8), tes=(4, 6),
                 R=('aperta', (0.20, -0.30, 0.42), (0.9, 0.2, 0.5), (0, 1, 0), (-0.6, -1, 0), 'petto'), L=('aperta', (0.62, -0.22, 0.16), (0.9, 0.2, 0.3), (0, 1, 0), (0.4, -0.8, -0.6), 'petto'))
    alto = posa(g, bac=(0.02, 0.10, 0.02, -26, -2, 0), bus=(-16, -10, 0), tes=(-4, -8),
                R=('aperta', (-0.12, 0.74, 0.20), (0.2, 1, 0.1), (0.4, 0, -1), (-1, 0, 0.3), 'petto'), L=('aperta', (0.36, 0.78, 0.12), (0, 1, 0.1), (-0.4, 0, -1), (1, 0, 0.3), 'petto'))
    destra = posa(g, bac=(-0.10, -0.04, -0.06, -52, 2, 0), bus=(-66, 2, -8), tes=(-14, 0),
                  R=('aperta', (-0.68, 0.24, 0.16), (-0.7, 0.9, 0.2), (0.6, 0.4, -0.6), (-0.2, -1, -0.4), 'petto'), L=('aperta', (-0.12, 0.30, 0.44), (-0.3, 1, 0.2), (-0.6, 0, -1), (1, -0.5, 0.2), 'petto'))
    preme = posa(g, bac=(0.02, -0.16, 0.12, -6, 8, 0), bus=(-4, 18, 0), tes=(-2, 8), pR=dict(sinistra=-0.06, avanti=0.12, gira=-46), pL=dict(gira=8),
                 **specchio('aperta', (0.30, -0.16, 0.54), (0.2, 0.42, 0.9), (-1, 0, 0.1), (1, 0.1, -0.3)))
    tiene = posa(preme, bac=(0, -0.02, 0.01), bus=(-4, 20, 0), tes=(-2, 8), **specchio('aperta', (0.34, -0.22, 0.54), (0.2, 0.38, 0.9), (-1, 0, 0.1), (1, 0.1, -0.3)))
    return monta([(0.0, g), (0.13, basso), (0.24, alto), (0.35, destra), (0.48, preme), (0.84, tiene, 'ferma'), (1.3, g)], bacino=0.09)


@gesto('meditazione', A, segni=[0.35], scia=[0.0, 0.0], libero=1.18)
def meditazione():
    """Raccoglie i piedi e si alza; le braccia salgono in cerchio ai lati fin sopra la testa e le mani scendono a unirsi davanti al petto. Un respiro, e torna."""
    g = guardia(A)
    unito = dict(pR=dict(sinistra=0.14, avanti=0.44, gira=-26), pL=dict(sinistra=-0.10, avanti=-0.12, gira=18))
    apre = posa(g, bac=(0.05, 0.06, 0.04, -24, 2, 0), bus=(-22, 6, 0), tes=(-4, 8), **specchio('aperta', (0.44, -0.40, 0.24), (0.6, -0.4, 0.7), (0.6, 0.6, 0.2), (0.6, -0.4, -1)))
    lati = posa(g, bac=(0.04, 0.16, 0.06, -8, -2, 0), bus=(-6, -6, 0), tes=(-2, -4), **specchio('aperta', (0.90, 0.26, 0.02), (1, 0.3, 0), (0, 0, 1), (0, -1, -0.4)), **unito)
    sopra = posa(g, bac=(0.04, 0.22, 0.07, -2, -3, 0), bus=(-2, -10, 0), tes=(-2, -14), **specchio('unite', (0.13, 0.84, 0.14), (-0.35, 1, 0), (-0.3, -0.2, -1), (1, 0, 0.2)), **unito)
    mani = posa(g, bac=(0.04, 0.10, 0.06, 0, 4, 0), bus=(0, 10, 0), tes=(0, 18), **specchio('unite', (0.045, 0.10, 0.40), (-0.05, 1, 0.25), (0, 0.2, -1), (1, -0.75, 0)), **unito)
    respira = posa(mani, bac=(0, -0.035, 0.0, 0, 4, 0), bus=(0, 7, 0), tes=(0, 14), **specchio('unite', (0.045, 0.08, 0.42), (-0.05, 1, 0.28), (0, 0.2, -1), (1, -0.7, 0)))
    return monta([(0.0, g), (0.16, apre), (0.34, lati), (0.50, sopra), (0.70, mani, 'ferma'), (1.06, respira, 'ferma'), (1.5, g)])


# ------------------------------------------------------------------ scatto
@gesto('calcio_volante', A, segni=[0.28], scia=[0.0, 0.0], libero=0.72, intero=0.66, mano='piede_R')
def calcio_volante():
    """Un balzo e la gamba destra tesa come una lancia, di fianco, l'altra raccolta sotto; atterra basso, assorbe il colpo e torna in guardia."""
    g = guardia(A)
    molla = posa(g, bac=(0.04, 0.0, 0.05, -26, 10, 0), bus=(-44, 18, 0), tes=(-6, 2),
                 L=('pugno', (0.20, -0.10, 0.44), None, (0, 1, 0), (0.7, -1, 0)), R=('pugno', (-0.26, -0.34, -0.10), None, (0, 1, 0), (-0.4, 0.2, -1)))
    aria = posa(g, bac=(0.12, 0.27, 0.12, 26, -4, 8), bus=(10, 6, 14), tes=(-2, 4),
                L=('pugno', (0.36, 0.10, 0.28), None, (0, 1, 0.3), (0.8, -1, 0)), R=('pugno', (-0.42, -0.10, 0.10), None, (0, 1, 0.3), (-0.6, -0.4, -0.8)))
    colpo = posa(g, bac=(0.18, 0.44, 0.14, 60, -6, 18), bus=(46, -12, 36), tes=(8, 2, 12),
                 L=('pugno', (0.44, 0.34, 0.10), None, (0, 0.4, 1), (0.6, -0.4, -1)), R=('pugno', (-0.50, -0.26, -0.20), None, (0, 0.6, 1), (-0.4, 0.3, -1)))
    vola = posa(colpo, bac=(0, -0.03, 0.03, 62, -6, 18), bus=(48, -12, 34), tes=(8, 2, 12))
    scende = posa(g, bac=(0.12, 0.16, 0.14, 30, 4, 8), bus=(18, 10, 12), tes=(0, 2, 4),
                  L=('pugno', (0.42, 0.10, 0.28), None, (0, 1, 0.4), (0.7, -0.8, -0.4)), R=('pugno', (-0.50, -0.24, -0.10), None, (0, 1, 0.4), (-0.3, 0.3, -1)))
    atterra = posa(g, bac=(0.06, -0.12, 0.12, 0, 12, 0), bus=(-8, 24, 0), tes=(-4, -4),
                   L=('aperta', (0.24, -0.08, 0.46), (0.3, 0.8, 0.5), (-1, 0, 0), (0.7, -1, 0)), R=('pugno', (-0.40, -0.30, -0.10), None, (0, 1, 0.4), (-0.3, 0.3, -1)), pL=dict(gira=6), pR=dict(gira=-54))
    m = monta([(0.0, g), (0.07, molla), (0.17, aria), (0.28, colpo), (0.345, vola), (0.45, scende), (0.56, atterra, 'ferma'), (0.95, g)], frusta=0.4, bacino=0.09)
    m = gamba(m, 'L', 0.08, 0.49, [(0.17, (0.20, -0.90, 0.30), 0.64, (0.5, 0.4, 1), 40), (0.28, (0.30, -0.80, 0.10), 0.52, (0.7, 0.4, 0.7), 40), (0.38, (0.26, -0.95, 0.20), 0.62, (0.6, 0.3, 0.8), 30)],
              stacca=0.08, poggia=0.10)
    lancia = (-0.26, 0.04, 1.0)
    return gamba(m, 'R', 0.05, 0.62, [(0.13, (-0.36, -0.72, 0.25), 0.62, (-0.4, 0.8, 0.8), 25), (0.215, (-0.30, -0.34, 0.72), 0.47, (-0.5, 0.8, 0.6), 15), (0.283, lancia, 0.985, (-0.7, 0.6, 0), 0),
                                      (0.345, lancia, 0.975, (-0.7, 0.6, 0), 0), (0.47, (-0.42, -0.72, 0.05), 0.62, (-0.6, 0.4, 0.8), 25)], stacca=0.12, poggia=0.13)


# ------------------------------------------------------------------ Suprema
@gesto('drago_celeste', A, segni=[0.45, 0.85, 1.25], scia=[0.26, 1.38], libero=1.78, intero=1.86, mano='R')
def drago_celeste():
    """Affonda la mano ad artiglio nella terra e strappa fuori il drago: il braccio lo tira su con tutto il corpo, fino al cielo. Poi due pugni a terra, destro e
    sinistro, uno per ondata; alla fine spalanca le braccia e lo guarda ricadere in fiamme."""
    g = guardia(A)
    largo = dict(pR=dict(sinistra=-0.02, avanti=0.16, gira=-44), pL=dict(sinistra=0.06, avanti=0.06, gira=10))
    scava = posa(g, bac=(0.0, -0.42, 0.10, -20, 34, -8), bus=(-14, 74, -20), tes=(-8, 30),
                 R=('artiglio', (-0.24, 0.10, 0.62), (0.1, -1, 0.35), (1, 0.1, 0), (-1, 0.4, -0.2), 'mondo'), L=('aperta', (0.46, 0.18, -0.34), (0.6, 0.3, -0.7), (0, 1, 0), (1, 0.2, 0)), **largo)
    strappa = posa(g, bac=(0.05, -0.04, 0.12, 4, 0, 0), bus=(24, -2, 8), tes=(-2, -6),
                   R=('artiglio', (-0.14, 0.20, 0.56), (0, 1, 0.35), (-1, 0, 0), (-0.6, -1, 0.2)), L=('pugno', (0.20, -0.44, -0.10), None, (1, 0.3, 0), (0.6, 0, -1)), **largo)
    cielo = posa(g, bac=(0.05, 0.17, 0.10, 12, -5, 0), bus=(36, -16, 10), tes=(0, -26),
                 R=('artiglio', (-0.02, 0.70, 0.06), (0, 1, 0), (-1, 0, 0), (-1, -0.5, 0.4)), L=('aperta', (0.46, -0.40, -0.06), (0.6, -0.8, 0), (0, 0, 1), (0.6, 0, -1)),
                 pR=dict(sinistra=-0.02, avanti=0.16, gira=-30, tallone=30), pL=dict(sinistra=0.06, avanti=0.06, gira=4, tallone=16))
    terra1 = posa(g, bac=(0.04, -0.47, 0.13, 2, 40, -10), bus=(24, 80, -24), tes=(0, 20),
                  R=('pugno', (-0.18, 0.11, 0.70), (0.05, -1, 0.2), (0, 0.2, 1), (-1, 0.3, 0), 'mondo'), L=('pugno', (0.44, 0.40, -0.36), None, (0, 0, 1), (0.4, 0.4, -1)),
                  pR=dict(sinistra=-0.02, avanti=0.16, gira=-30, tallone=46), pL=dict(sinistra=0.06, avanti=0.06, gira=6))
    leva = posa(g, bac=(0.0, -0.25, 0.09, 12, 12, 0), bus=(42, 26, 2), tes=(0, 8),
                L=('pugno', (0.24, 0.56, 0.0), None, (1, 0, 0), (1, 0.2, -0.6)), R=('pugno', (-0.26, -0.32, 0.12), (0.05, -0.75, 0.8), (0.1, 0.7, 0.75), (-0.6, 0, -1)),
                pR=dict(sinistra=-0.02, avanti=0.16, gira=-32, tallone=24), pL=dict(sinistra=0.06, avanti=0.06, gira=8))
    terra2 = posa(g, bac=(-0.03, -0.47, 0.15, -14, 40, 10), bus=(-34, 80, 24), tes=(0, 20),
                  L=('pugno', (0.14, 0.11, 0.74), (-0.05, -1, 0.2), (0, 0.2, 1), (1, 0.3, 0), 'mondo'), R=('pugno', (-0.44, 0.40, -0.36), None, (0, 0, 1), (-0.4, 0.4, -1)),
                  pR=dict(sinistra=-0.02, avanti=0.70, gira=-14), pL=dict(sinistra=0.06, avanti=0.06, gira=10, tallone=46))
    raccoglie = posa(g, bac=(0.02, -0.22, 0.10, -8, 14, 0), bus=(-4, 34, 0), tes=(-2, 18), pR=dict(sinistra=-0.08, avanti=0.44, gira=-36), pL=dict(sinistra=0.08, avanti=0.02, gira=18),
                     R=('artiglio', (0.12, -0.30, 0.40), (0.7, -0.7, 0.2), (0, 0.4, 1), (-1, 0, 0), 'petto'), L=('artiglio', (-0.12, -0.26, 0.47), (-0.7, -0.7, 0.2), (0, 0.4, 1), (1, 0, 0), 'petto'))
    trionfo = posa(g, bac=(0.02, 0.08, 0.06, -2, -5, 0), bus=(0, -18, 0), tes=(0, -30), pR=dict(sinistra=-0.08, avanti=0.44, gira=-38), pL=dict(sinistra=0.08, avanti=0.02, gira=20),
                   **specchio('artiglio', (0.52, 0.65, -0.03), (0.6, 1, 0), (0, 0, -1), (0.6, -0.8, -0.6), 'spalla'))
    preme1 = posa(terra1, bac=(0, -0.01, 0.0, 4, 40, -10), bus=(28, 81, -24), tes=(0, 20), R=('pugno', (-0.18, 0.11, 0.70), (0.05, -1, 0.2), (0, 0.2, 1), (-1, 0.3, 0), 'mondo'))
    preme2 = posa(terra2, bac=(0, -0.01, 0.0, -16, 40, 10), bus=(-38, 81, 24), tes=(0, 20), L=('pugno', (0.14, 0.11, 0.74), (-0.05, -1, 0.2), (0, 0.2, 1), (1, 0.3, 0), 'mondo'))
    m = monta([(0.0, g), (0.25, scava, 'ferma'), (0.45, strappa), (0.583, cielo, 'ferma'), (0.85, terra1, 'ferma'), (0.917, preme1, 'ferma'), (1.083, leva), (1.25, terra2, 'ferma'),
               (1.317, preme2, 'ferma'), (1.50, raccoglie), (1.733, trionfo, 'ferma'), (1.80, posa(trionfo, bac=(0, 0.01, 0), bus=(0, -20, 0), tes=(0, -30)), 'ferma'), (2.2, g)],
              frusta=0.6, bacino=0.11, salde=[0.25, 0.85, 0.917, 1.25, 1.317])
    m = punta_mano(m, 'R', 0.85, 0.883, (-0.18, 0.11, 0.70), esce=0.08)
    return punta_mano(m, 'L', 1.25, 1.283, (0.14, 0.11, 0.74), esce=0.08)


# ------------------------------------------------------------------ aura e Risveglio
@gesto('respiro_drago', A, segni=[0.45], scia=[0.0, 0.0], libero=0.84)
def respiro_drago():
    """I pugni si serrano contro il petto, il corpo si chiude e si carica; poi si spalanca: artigli larghi e bassi, petto in fuori, testa indietro."""
    g = guardia(A)
    chiude = posa(g, bac=(0.04, 0.02, 0.05, -12, 8, 0), bus=(-6, 28, 0), tes=(-2, 26), pR=dict(sinistra=-0.06, avanti=0.30, gira=-40), pL=dict(sinistra=0.04, avanti=-0.04, gira=22),
                  **specchio('pugno', (0.055, -0.02, 0.40), (-0.6, 0.8, 0), (0, 0.5, -1), (1, -0.1, 0)))
    apre = posa(g, bac=(0.0, -0.12, 0.06, -2, -4, 0), bus=(0, -16, 0), tes=(0, -20), pR=dict(sinistra=-0.12, avanti=0.30, gira=-44), pL=dict(sinistra=0.08, avanti=-0.04, gira=28),
                **specchio('artiglio', (0.72, -0.12, 0.10), (0.8, -0.2, 0.6), (0, 1, 0.2), (0, -0.6, -1)))
    tiene = posa(apre, bac=(0, 0.02, 0.0, -2, -5, 0), bus=(0, -20, 0), tes=(0, -24), **specchio('artiglio', (0.76, -0.06, 0.02), (0.9, -0.1, 0.5), (0, 1, 0.2), (0, -0.6, -1)))
    return monta([(0.0, g), (0.31, chiude, 'ferma'), (0.45, apre), (0.74, tiene, 'ferma'), (1.1, g)])


@gesto('cuore_sole', A, segni=[0.35], scia=[0.44, 0.70], libero=1.12)
def cuore_sole():
    """Le mani si chiudono sul cuore e il corpo si raccoglie attorno; poi esplode verso l'alto: in punta di piedi, braccia al cielo, volto al sole."""
    g = guardia(A)
    unito = dict(pR=dict(sinistra=0.04, avanti=0.36, gira=-32), pL=dict(sinistra=-0.02, avanti=-0.06, gira=16))
    cuore = posa(g, bac=(0.03, -0.12, 0.05, -10, 16, 0), bus=(-6, 40, 0), tes=(-2, 40),
                 R=('morbida', (0.02, -0.14, 0.40), (1, 0.5, 0), (0, 1, -0.4), (-1, -0.4, 0.1), 'petto'), L=('morbida', (-0.02, -0.08, 0.47), (-1, 0.5, 0), (0, 1, -0.4), (1, -0.4, 0.1), 'petto'), **unito)
    stretto = posa(cuore, bac=(0, -0.05, 0.0, -10, 18, 0), bus=(-6, 46, 0), tes=(-2, 44))
    sole = posa(g, bac=(0.03, 0.24, 0.06, 0, -6, 0), bus=(0, -20, 0), tes=(0, -34), pR=dict(sinistra=0.04, avanti=0.36, gira=-26, tallone=30), pL=dict(sinistra=-0.02, avanti=-0.06, gira=12, tallone=30),
                **specchio('aperta', (0.32, 0.78, 0.02), (0.35, 1, 0), (-0.6, 0.3, -0.7), (0.9, -0.5, -0.3), 'spalla'))
    largo = posa(g, bac=(0.03, 0.17, 0.06, 0, -5, 0), bus=(0, -17, 0), tes=(0, -26), pR=dict(sinistra=0.04, avanti=0.36, gira=-26, tallone=8), pL=dict(sinistra=-0.02, avanti=-0.06, gira=12, tallone=8),
                 **specchio('aperta', (0.62, 0.56, -0.10), (0.9, 0.8, 0), (-0.6, 0.3, -0.7), (0.6, -0.9, -0.5), 'spalla'))
    squarcia = posa(g, bac=(0.03, 0.06, 0.06, -4, 6, 0), bus=(-3, 8, 0), tes=(0, 2), **unito, **specchio('aperta', (0.36, 0.14, 0.46), (0.5, 0.7, 0.6), (-0.6, 0.5, -0.7), (1, -0.6, 0), 'petto'))
    return monta([(0.0, g), (0.28, cuore), (0.42, stretto, 'ferma'), (0.517, squarcia), (0.617, sole), (1.02, largo, 'ferma'), (1.5, g)])


# ------------------------------------------------------------------ in sella (conta solo dalla vita in su)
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


@gesto('onda_ardente', A, segni=[0.47], scia=[0.16, 0.36], libero=0.80, sella=True, mano='R')
def onda_ardente():
    """In sella: il palmo aperto raccoglie l'aria in basso, dietro l'anca, e la spinge avanti col busto che si allunga sul collo del destriero; resta teso
    finché l'onda corre."""
    g = _seduto()
    raccoglie = _in_sella(('aperta', (-0.44, -0.34, -0.26), (-0.7, -0.5, 0.3), (0.2, 0.5, 0.8), (-0.6, 0.3, -1)), bus=(-50, -4, -4), tes=(-6, 4))
    spinge = _in_sella(('aperta', (-0.20, 0.02, 0.66), (-0.15, 1, 0.3), (1, 0.1, 0), (-1, -0.4, 0)), bus=(30, 20, 4), tes=(-2, 6))
    tiene = _in_sella(('aperta', (-0.18, 0.02, 0.69), (-0.15, 1, 0.3), (1, 0.1, 0), (-1, -0.4, 0)), bus=(36, 25, 4), tes=(-2, 6))
    m = al_galoppo([(0.0, g), (0.167, raccoglie, 'ferma'), (0.283, spinge), (0.467, tiene, 'ferma'), (0.65, tiene, 'ferma'), (1.1, g)])
    m = redini(m, [(0.0, (0, 0, 0)), (0.167, (-0.02, 0.03, 0.06)), (0.283, (0.03, 0.02, -0.04)), (0.65, (0.03, 0.02, -0.04)), (1.1, (0, 0, 0))])
    return trema(m, 0.30, 0.66, 0.8)


@gesto('zoccoli_fiamma', A, segni=[0.42], scia=[0.10, 0.52], libero=0.78, sella=True, mano='R')
def zoccoli_fiamma():
    """In sella: il pugno sale dritto al cielo, il petto si apre e il volto lo segue; poi cala come un maglio accanto al collo del destriero, e gli zoccoli si
    accendono."""
    g = _seduto()
    leva = _in_sella(('pugno', (-0.14, 0.70, -0.04), (0, 1, 0), (0.5, 0, -1), (-1, -0.3, 0.2)), bus=(-20, -14, 6), tes=(-4, -14))
    cala = _in_sella(('pugno', (-0.26, -0.40, 0.44), (0.1, -0.35, 1), (0.1, 1, 0.3), (-1, 0.2, -0.4)), bus=(18, 40, -14), tes=(-2, 20))
    affonda = _in_sella(('pugno', (-0.26, -0.44, 0.42), (0.1, -0.4, 1), (0.1, 1, 0.3), (-1, 0.2, -0.4)), bus=(20, 45, -15), tes=(-2, 20))
    m = al_galoppo([(0.0, g), (0.217, leva), (0.283, leva, 'ferma'), (0.417, cala), (0.533, affonda, 'ferma'), (1.0, g)])
    return redini(m, [(0.0, (0, 0, 0)), (0.25, (-0.01, 0.07, -0.04)), (0.417, (0.02, 0.0, 0.03)), (0.533, (0.02, 0.0, 0.03)), (1.0, (0, 0, 0))])


# ------------------------------------------------------------------ a cavallo, ma con tutto il corpo
def _raccolto(g, **altro):
    """Ginocchia al petto e braccia chiuse sugli stinchi, col centro del corpo a 0,75 da terra: è lì che il gioco fa perno nella capriola."""
    return posa(g, bac=(0.0, -0.24, 0.0, -6, 34, 0), bus=(-4, 66, 0), tes=(-2, 62), R=('pugno', (-0.19, 0.60, 0.40), None, (0.4, 1, 0), (-1, 0.1, 0.2), 'mondo'),
                L=('pugno', (0.17, 0.60, 0.40), None, (-0.4, 1, 0), (1, 0.1, 0.2), 'mondo'), **altro)


@gesto('balzo_gru', A, segni=[0.34], scia=[0.24, 0.42], libero=1.05, intero=1.05, mano='R')
def balzo_gru():
    """Raccolto in aria (la capriola la fa il gioco); si apre all'ultimo col palmo destro in alto e lo sbatte a terra, un ginocchio basso, il braccio sinistro
    indietro ad ala di gru. Tiene, poi si raccoglie di nuovo per tornare in sella."""
    g = guardia(A)
    piedi = dict(pR=dict(sinistra=0.09, avanti=0.10, gira=-24, tallone=52), pL=dict(sinistra=-0.08, avanti=0.02, gira=6))
    terra = ('aperta', (-0.24, 0.045, 0.66), (-0.25, -0.30, 1), (1, 0, 0), (-1, 0.3, -0.3), 'mondo')
    apre = posa(g, bac=(0.01, -0.29, 0.03, -14, 24, 0), bus=(-20, 38, -4), tes=(-2, 20),
                R=('aperta', (-0.34, 0.15, 0.30), (-0.1, 1, 0.35), (1, 0.1, 0.0), (-0.9, -0.8, -0.3)), L=('unite', (0.50, -0.02, 0.10), (0.9, -0.2, 0.2), (0, 0.3, 1), (0.6, -0.6, -1)), **piedi)
    palmo = posa(g, bac=(0.04, -0.485, 0.11, -2, 40, -12), bus=(18, 82, -26), tes=(0, 12),
                 R=terra, L=('unite', (0.42, 0.42, -0.42), (0.6, 0.1, -0.8), (0.6, 0, 0.6), (0.5, -0.4, -1)), **piedi)
    sprofonda = posa(palmo, bac=(0.0, -0.02, 0.01, -2, 39, -12), bus=(21, 82, -27), tes=(0, 12), R=terra, L=('unite', (0.38, 0.50, -0.36), (0.6, 0.2, -0.8), (0.6, 0, 0.6), (0.5, -0.4, -1)))
    molla = posa(palmo, bac=(0.0, -0.01, 0.0, -2, 39, -12), bus=(17, 81, -26), tes=(0, 12), R=terra, L=('unite', (0.45, 0.37, -0.43), (0.6, 0.0, -0.8), (0.6, 0, 0.6), (0.5, -0.4, -1)))
    su, giu = _raccolto(g, **piedi), _raccolto(g)
    m = monta([(0.0, g), (0.15, su), (0.233, apre), (0.333, palmo), (0.433, sprofonda, 'ferma'), (0.60, molla, 'ferma'), (0.75, su),
               (0.867, giu, 'ferma'), (1.05, g)], frusta=0.5, bacino=0.085, salde=[0.333, 0.583])
    for s, v in (('L', 1), ('R', -1)):
        chiuso = ((v * 0.06, -0.62, 0.78), 0.43, (v * 0.15, 1, 0.75), 30)
        arriva = [(0.265, (-0.12, -0.36, -0.12), 0.36, (-0.1, 0.0, 1), 20)] if s == 'R' else []          # il ginocchio basso passa sotto l'anca
        m = gamba(m, s, 0.03, 0.333, [(0.10, (v * 0.10, -0.70, 0.55), 0.50, (v * 0.15, 0.7, 1), 30), (0.15,) + chiuso, (0.20,) + chiuso] + arriva, stacca=0.08, poggia=0.08)
        m = gamba(m, s, 0.60, 1.033, [(0.73,) + chiuso, (0.87,) + chiuso, (0.96, (v * 0.16, -0.92, 0.12), 0.60, (v * 0.2, 0.2, 1), 25)], stacca=0.10, poggia=0.11)
    return punta_mano(m, 'R', 0.333, 0.583, (-0.24, 0.05, 0.66))


@gesto('ruota_sole', A, segni=[0.16, 0.46, 0.76], scia=[0.0, 0.0], libero=1.25, intero=1.25, mano='piede_R')
def ruota_sole():
    """In piedi sulla sella su una gamba sola: l'altra tesa di lato all'altezza dell'anca, il busto pende dalla parte opposta, le braccia larghe bilanciano. Il giro
    lo fa il gioco. In fondo si riabbassa."""
    g = guardia(A)
    sotto = dict(pL=dict(sinistra=0.0, avanti=-0.05, gira=0, mondo=True))
    sale = posa(g, bac=(-0.03, 0.02, 0.03, -16, 8, 6), bus=(-14, 16, 10), tes=(-4, 6),
                R=('unite', (-0.40, -0.10, 0.30), (-0.5, -0.4, 0.8), (0, 0.4, 1), (-0.6, -0.6, -1), 'petto'), L=('unite', (0.44, -0.10, 0.24), (0.5, -0.4, 0.8), (0, 0.4, 1), (0.6, -0.6, -1), 'petto'), **sotto)
    ruota = posa(g, bac=(-0.06, 0.22, 0.05, 0, 2, 20), bus=(4, 6, 40), tes=(0, 4, 14),
                 R=('unite', (-0.50, 0.46, -0.10), (-1, 0.5, -0.1), (0, 0, 1), (0, -0.6, -1)), L=('unite', (0.54, -0.36, -0.10), (1, -0.4, -0.1), (0, 0, 1), (0, -0.6, -1)), **sotto)
    piena = posa(g, bac=(-0.07, 0.20, 0.05, 2, 2, 22), bus=(8, 8, 46), tes=(2, 4, 16),
                 R=('unite', (-0.44, 0.54, -0.06), (-1, 0.7, -0.1), (0, 0, 1), (0, -0.6, -1)), L=('unite', (0.54, -0.34, -0.16), (1, -0.3, -0.2), (0, 0, 1), (0, -0.6, -1)), **sotto)
    cala = posa(g, bac=(-0.04, 0.02, 0.05, -14, 10, 4), bus=(-16, 18, 6), tes=(-4, 6),
                R=('unite', (-0.56, -0.10, 0.20), (-0.8, -0.4, 0.4), (0, 0.4, 1), (-0.4, -0.6, -1), 'petto'), L=('unite', (0.56, 0.0, 0.24), (0.8, -0.2, 0.5), (0, 0.4, 1), (0.4, -0.6, -1), 'petto'), **sotto)
    m = monta([(0.0, g), (0.08, sale), (0.17, ruota), (0.50, piena, 'ferma'), (0.85, ruota, 'ferma'), (1.02, cala), (1.25, g)], frusta=0.5, bacino=0.08)
    return gamba(m, 'R', 0.017, 1.183, [(0.09, (-0.75, -0.45, 0.42), 0.62, (-0.5, 0.8, 0.8), 30), (0.167, (-1, -0.02, 0.08), 0.985, (0, 0.5, 1), 45), (0.50, (-1, 0.05, 0.04), 0.975, (0, 0.5, 1), 45),
                                        (0.85, (-1, -0.02, 0.08), 0.98, (0, 0.5, 1), 45), (1.02, (-0.70, -0.70, 0.10), 0.72, (-0.4, 0.4, 1), 30)], stacca=0.08, poggia=0.16)
