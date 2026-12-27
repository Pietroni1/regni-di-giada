# -*- coding: utf-8 -*-
"""Gesti dei mostri con un'arma lunga: `asta` (lance e alabarde), `falce` (falcioni, scettri, pastorali), `maglio` (martelli e spadoni). Sono fatti per chi è
enorme, corazzato, lento a partire e terribile quando arriva; si guardano da davanti, non di spalle. Regole e misure: note/gesti.md, «Le armi lunghe»."""
from moto import *
from moto import _hermite, _pendenze
from gesti import gesto as _gesto, guardia
from negromante import _asta, _petto, _strada, _liscia1, _tardi, _braccio_sciolto, DITA_PUGNO


PIEDI = 0.65          # fin qui le gambe fanno il gesto anche se lui è appena arrivato di corsa: la figura si ferma mezzo secondo dopo che il server l'ha fermata


def gesto(nome, arma, **misure):
    """Come negli altri file, ma con le gambe dal principio (`intero`). Se il mostro sta ancora rincorrendo il gioco le lascia correre (Personaggio.fai, Personaggio.spostato)."""
    return _gesto(nome, arma, **{'intero': PIEDI, **misure})


# ------------------------------------------------------------------ due mani su un'asta di tre metri
def tiene(p, dove, lama, sinistra=None):
    """In questa posa il pugno destro è in `dove` (metri dal petto, voltati con lui: sinistra, su, avanti) e la cima guarda verso `lama` (nel mondo). `sinistra`: a
    quanti metri dal destro sta l'altra mano sull'asta (+ verso la cima, - verso il puntale); None: è libera, la si dice a parte."""
    p.mano('R', dove, lama=lama, da='petto')
    p._sull_asta = sinistra
    if sinistra is not None:
        q, b = p.risolvi()
        gq, gp = CORPO.mondo(q[None], b[None])
        o, l = _asta(gq[0], gp[0])
        p.mano('L', o + l * sinistra, lama=l, da='mondo').dita('L', 'pugno')
    return p


def _verso_del_ferro(arma, pugno, lama, forza, due_versi):
    """Quanto costa, a ogni modo di girare la mano, un ferro che non arriva di taglio (o un maglio che non arriva di faccia): conta solo mentre la cima corre."""
    cima = pugno + lama * MISURE[arma][0] * 0.85
    v = np.gradient(cima, axis=0) * FPS
    v = np.stack([_liscia1(v[:, k], 2) for k in range(3)], 1)
    v = v - lama * np.sum(v * lama, -1, keepdims=True)
    corre = np.linalg.norm(v, axis=-1)
    va, w = v / np.maximum(corre, 1e-6)[:, None], liscio((corre - 5.0) / 12.0) * forza
    ta = PRESE[('R', arma)]['taglio']

    def costo(ori):
        c = np.sum(qv(ori, ta) * va[:, None, None], -1)
        return w[:, None, None] * (1.0 - (np.maximum(c, -0.75 * c) if due_versi else c))
    return costo


def _collo(m, fino=15.0, oltre=0.25):
    """La testa resta sul bersaglio, ma il collo non si spezza: chi si butta in avanti la segue con gli occhi solo fino a un certo punto, poi guarda dove ha colpito. Serve anche a chi
    porta qualcosa di rigido sulla schiena: con la testa voltata all'indietro di 50° la corona del re bucava lo schienale del trono."""
    gq, gp = m.mondo()
    n, h, c = O['neck'], O['head'], O['chest']
    rc = qm(gq[:, c], qi(CORPO.GQ[c]))
    su = qv(qi(rc), qv(qm(gq[:, h], qi(CORPO.GQ[h])), np.array([0.0, 1.0, 0.0])))
    dietro = np.degrees(np.arctan2(-su[:, 2], su[:, 1]))
    riposo = max(dietro[0], fino)
    troppo = np.where(dietro > riposo, (dietro - riposo) * (1 - oltre), 0.0)
    troppo = _liscia1(troppo, 3)
    asse = qv(rc, np.array([1.0, 0.0, 0.0]))
    a = np.radians(troppo) * 0.5
    for quanto, j in ((0.5, n), (1.0, h)):
        giro = np.concatenate([asse * np.sin(a * quanto)[:, None], np.cos(a * quanto)[:, None]], -1)
        gq[:, j] = qm(giro, gq[:, j])
    m.q[:, h] = qm(qi(gq[:, n]), gq[:, h])
    m.q[:, n] = qm(qi(gq[:, c]), gq[:, n])
    m.cambiato()


def brandisci(chiavi, frusta=1.0, tardi=None, strada=(), prende=0.13, lascia=0.18, forza=4.0, due_versi=False, fremito=()):
    """Dalle pose al gesto, per un'arma tenuta con `tiene`. Come `compone` del Negromante la CIMA va da una posa all'altra per la strada più corta, il pugno gira
    attorno alla spalla e le mani si dispongono da sole; in più il ferro arriva di taglio, e la sinistra prende e lascia l'asta quando lo dicono le pose.
    tardi: (quando, quanto): l'arma pesa e parte dopo il corpo      strada: [(t, dove, lama), …] punti in più per la sola arma
    prende, lascia: secondi per afferrare l'asta e per lasciarla    forza: quanto conta il verso del ferro      due_versi: va bene anche l'altro filo
    fremito: [(da, a, gradi, volte al secondo), …] l'arma levata trema, e le braccia con lei"""
    arma = chiavi[0][1].arma
    m = componi([c[:3] for c in chiavi], frusta, arma)
    # il bacino pesa: non cambia passo da un fotogramma all'altro (i piedi restano dove li vuole la posa)
    piante = {s: m._pianta(s) for s in 'LR'}
    capi = m.p[0].copy(), m.p[-1].copy()
    m.p = np.stack([_liscia1(m.p[:, k], 4) for k in range(3)], 1)
    F = len(m.p)
    f = np.arange(F)[:, None]
    m.p = m.p + (1 - liscio(f / 6.0)) * (capi[0] - m.p[0]) + (1 - liscio((F - 1 - f) / 6.0)) * (capi[1] - m.p[-1])
    m.cambiato()
    for s, (pos, ori) in piante.items():
        m.metti_piede(s, pos, ori)
    m.a_terra()
    if arma != CANNA:                                   # chi soffia tiene il mento alto: la bocca è sulla canna
        _collo(m)
    ks, t = [c[0] for c in chiavi], m.t
    ferme = {c[0] for c in chiavi if len(c) > 2 and 'ferma' in c[2]}
    ris = [c[1].risolvi() for c in chiavi]
    gq, gp = CORPO.mondo(np.stack([r[0] for r in ris]), np.stack([r[1] for r in ris]))
    pugni, lame = _asta(gq, gp)
    d = list(qv(qi(_petto(gq)), pugni - gp[:, O['upper_arm_R']]))
    lame = list(lame)
    mq, mp = m.mondo()
    for (quando, dove, lama) in strada:
        i = min(int(round(quando * FPS)), F - 1)
        petto = _petto(mq[i])
        pugno = mp[i, O['chest']] + qv(verso(angoli(petto)[0]), np.asarray(dove, float))
        ks.append(quando)
        d.append(qv(qi(petto), pugno - mp[i, O['upper_arm_R']]))
        lame.append(qn(lama))
    ordine = np.argsort(ks)
    ks, d, lame = np.array(ks, float)[ordine], np.stack(d)[ordine], np.stack(lame)[ordine]
    ferme = [i for i, k in enumerate(ks) if k in ferme]
    r = np.linalg.norm(d, axis=-1)
    tb = t if tardi is None else _tardi(t, *tardi)
    d = _strada(ks, d / r[:, None], tb, ferme) * _hermite(ks, r[:, None], _pendenze(ks, r[:, None], ferme), tb)
    pugno = mp[:, O['upper_arm_R']] + qv(_petto(mq), d)
    lama = _strada(ks, lame, tb, ferme)
    for (da, a, gradi, volte) in fremito:
        u = np.clip((t - da) / (a - da), 0, 1)
        w, fi = np.radians(gradi) * np.sin(np.pi * u ** 0.7) ** 1.5, 2 * np.pi * volte * (t - da)
        trema = np.stack([np.sin(fi), 0.6 * np.sin(1.31 * fi + 0.7), 0.8 * np.sin(0.83 * fi + 1.9)], -1) * w[:, None]
        lama = qn(lama + trema)
        pugno = pugno - trema * 0.12
    _braccio_sciolto(m, 'R', pugno, lama, extra=_verso_del_ferro(arma, pugno, lama, forza, due_versi))
    # la sinistra: sull'asta nelle pose che lo dicono; fra due pose che la tengono ci resta, e scorre se cambia posto
    dove = [getattr(c[1], '_sull_asta', None) for c in chiavi]
    if any(x is not None for x in dove):
        w, q = [], []
        for i, x in enumerate(dove):
            k = chiavi[i][0]
            if x is None:
                continue
            q.append((k, x))
            if i and dove[i - 1] is None:
                w.append((max(chiavi[i - 1][0], k - prende), 0.0))
            w.append((k, 1.0))
            if i + 1 < len(dove) and dove[i + 1] is None:
                w.append((min(chiavi[i + 1][0], k + lascia), 0.0))
        w = curva(sorted(set(w)), t)
        q = curva(q, t) if len(q) > 1 else np.full(F, q[0][1])
        o, l = _asta(*m.mondo())
        _braccio_sciolto(m, 'L', o + l * q[:, None], l, w, True)
        m.q[:, DITA['L']] = slerp(m.q[:, DITA['L']], np.broadcast_to(DITA_PUGNO, m.q[:, DITA['L']].shape), np.repeat(liscio(w * 1.3)[:, None], len(DITA['L']), 1))
        m.cambiato()
        m.sinistra = w
    return m


AVVIO = (0.08, (-0.35, -0.28, 0.40), (-0.12, 0.99, 0.05))         # in guardia il puntale sta dietro la gamba destra: prima gira al largo della coscia, poi l'asta si piega


# ------------------------------------------------------------------ falce: falcioni, scettri, pastorali
@gesto('falce_1', 'falce', segni=[0.54], scia=[0.38, 0.78], libero=1.08)
def falce_1():
    """La mietitura: il ferro va a cercare il fondo a destra, il bacino e le spalle ripartono da soli e lui li insegue, largo e basso, da un fianco all'altro."""
    g = guardia('falce')
    via = Posa(g).bacino(sinistra=-0.05, su=-0.08, avanti=-0.05, gira=-30).busto(gira=-40, avanti=3, piega=-4)
    tiene(via, (-0.16, -0.18, 0.54), (-0.50, 0.85, 0.02))
    carica = Posa(g).bacino(sinistra=-0.14, su=-0.19, avanti=-0.14, gira=-54, china=2).busto(gira=-76, avanti=9, piega=-13).testa(gira=-12, avanti=2)
    tiene(carica, (-0.10, -0.24, 0.45), (-0.86, 0.27, -0.43), -0.60)
    carica.piede('L', tallone=24)
    tesa = Posa(carica).bacino(sinistra=-0.014, su=-0.02, avanti=-0.01, gira=-57).busto(gira=-81, avanti=10, piega=-15).testa(gira=-12, avanti=2)
    tiene(tesa, (-0.12, -0.23, 0.44), (-0.82, 0.26, -0.51), -0.60)
    tesa.piede('L', tallone=30)
    mezzo = Posa(g).bacino(sinistra=0.04, su=-0.22, avanti=0.06, gira=-6, china=4).busto(gira=-36, avanti=13, piega=-7)
    tiene(mezzo, (-0.04, -0.30, 0.44), (-0.97, -0.08, 0.06), -0.55)
    mezzo.piede('L', sinistra=0.15, avanti=0.24, gira=14)
    colpo = Posa(g).bacino(sinistra=0.14, su=-0.27, avanti=0.17, gira=24, china=5).busto(gira=22, avanti=17, piega=1)
    tiene(colpo, (0.20, -0.24, 0.37), (-0.20, -0.31, 0.93), -0.48)
    colpo.piede('L', sinistra=0.15, avanti=0.24, gira=18).piede('R', gira=-20, tallone=28)
    segue = Posa(colpo).bacino(sinistra=0.06, su=0.02, avanti=0.02, gira=44, china=4).busto(gira=66, avanti=14, piega=8).testa(gira=10, avanti=2)
    tiene(segue, (0.22, -0.21, 0.36), (0.68, -0.06, 0.73), -0.40)
    segue.piede('R', gira=-4, tallone=36)
    fine = Posa(segue).bacino(sinistra=0.01, su=0.03, avanti=0.0, gira=56, china=3).busto(gira=94, avanti=11, piega=12).testa(gira=14, avanti=0)
    tiene(fine, (0.22, -0.16, 0.38), (0.95, 0.16, 0.28), -0.42)
    fine.piede('R', sinistra=0.05, avanti=0.12, gira=8, tallone=40)
    leva = Posa(g).bacino(sinistra=0.08, su=-0.13, avanti=0.10, gira=26).busto(gira=44, avanti=6, piega=4)
    tiene(leva, (0.06, 0.0, 0.56), (0.42, 0.88, 0.24), -0.36)
    leva.piede('L', sinistra=0.15, avanti=0.24, gira=14).piede('R', gira=-20, tallone=20)
    torna = Posa(g).bacino(sinistra=0.03, su=-0.05, avanti=0.04, gira=-6).busto(gira=-2, avanti=1, piega=0)
    tiene(torna, (-0.20, -0.16, 0.46), (0.04, 0.97, 0.22))
    torna.mano('L', (0.34, -0.36, 0.34), dita=(0.4, 0.1, 0.9)).dita('L', 'morbida')
    return brandisci([(0.0, g), (0.15, via), (0.30, carica), (0.375, tesa, 'ferma'), (0.465, mezzo), (0.545, colpo), (0.65, segue), (0.85, fine, 'ferma'), (1.05, leva), (1.27, torna), (1.58, g)], frusta=1.25, prende=0.24, lascia=0.24,
                     strada=[AVVIO, (0.95, (0.26, 0.02, 0.48), (0.74, 0.60, 0.30))])


# ------------------------------------------------------------------ maglio: martelli e spadoni
@gesto('maglio_1', 'maglio', segni=[0.55], scia=[0.42, 0.63], libero=1.12, terra=0.60)
def maglio_1():
    """Il maglio sale sopra la testa a due mani tirandosi dietro tutto il corpo, un ginocchio alto, resta lassù un momento; poi cade, il piede batte, e il corpo gli cade addosso."""
    g = guardia('maglio')
    via = Posa(g).bacino(sinistra=-0.04, su=-0.16, avanti=-0.04, gira=-28).busto(gira=-36, avanti=15, piega=-5)
    tiene(via, (-0.14, -0.14, 0.56), (-0.52, 0.84, 0.12))
    carica = Posa(g).bacino(sinistra=-0.10, su=0.0, avanti=-0.18, gira=-30, china=-8).busto(gira=-38, avanti=-14, piega=-12).testa(gira=-2, avanti=8)
    tiene(carica, (0.02, 0.50, 0.24), (-0.66, 0.68, -0.32), -0.54)
    carica.piede('L', sinistra=0.02, avanti=0.04, su=0.20, gira=2, tallone=20)
    tesa = Posa(carica).bacino(su=0.012, avanti=-0.014, china=-10).busto(gira=-41, avanti=-18, piega=-14).testa(gira=-2, avanti=6)
    tiene(tesa, (0.03, 0.53, 0.20), (-0.70, 0.58, -0.42), -0.54)
    tesa.piede('L', avanti=0.02, su=0.05, gira=2, tallone=24)
    monta = Posa(g).bacino(sinistra=-0.03, su=-0.02, avanti=0.04, gira=-16, china=0).busto(gira=-22, avanti=-8, piega=-8)
    tiene(monta, (0.02, 0.38, 0.44), (-0.42, 0.90, 0.08), -0.53)
    monta.piede('L', sinistra=0.03, avanti=0.24, su=0.14, gira=0)
    mezzo = Posa(g).bacino(sinistra=0.02, su=-0.14, avanti=0.19, gira=0, china=8).busto(gira=4, avanti=16, piega=-2)
    tiene(mezzo, (0.10, 0.02, 0.52), (-0.24, 0.65, 0.72), -0.51)
    mezzo.piede('L', sinistra=0.05, avanti=0.40, su=0.02, gira=4)
    colpo = Posa(g).bacino(sinistra=0.04, su=-0.28, avanti=0.29, gira=14, china=12).busto(gira=26, avanti=34, piega=3).testa(gira=0, avanti=4)
    tiene(colpo, (0.09, -0.35, 0.35), (-0.15, -0.20, 0.97), -0.50)
    colpo.piede('L', sinistra=0.05, avanti=0.42, gira=8).piede('R', gira=-26, tallone=32, su=0.02)
    segue = Posa(colpo).bacino(su=-0.06, avanti=0.03, gira=16, china=15).busto(gira=30, avanti=43, piega=4).testa(gira=0, avanti=6)
    tiene(segue, (0.09, -0.41, 0.30), (-0.13, -0.41, 0.90), -0.50)
    segue.piede('R', gira=-26, tallone=36, su=0.02)
    balza = Posa(segue).bacino(su=0.016, china=14).busto(gira=29, avanti=40, piega=4).testa(gira=0, avanti=5)
    tiene(balza, (0.09, -0.38, 0.32), (-0.13, -0.33, 0.935), -0.50)
    regge = Posa(segue).bacino(su=0.006, china=14).busto(gira=29, avanti=41, piega=4).testa(gira=0, avanti=5)
    tiene(regge, (0.09, -0.41, 0.30), (-0.13, -0.405, 0.905), -0.50)
    leva = Posa(g).bacino(sinistra=0.03, su=-0.22, avanti=0.16, gira=6, china=8).busto(gira=10, avanti=20, piega=0)
    tiene(leva, (0.10, -0.06, 0.54), (-0.26, 0.33, 0.91), -0.50)
    leva.piede('L', sinistra=0.05, avanti=0.42, gira=6).piede('R', gira=-30, tallone=18)
    torna = Posa(g).bacino(sinistra=-0.01, su=-0.08, avanti=0.04, gira=-14, china=2).busto(gira=-18, avanti=5, piega=-3)
    tiene(torna, (-0.18, -0.12, 0.52), (-0.14, 0.96, 0.24), -0.46)
    return brandisci([(0.0, g), (0.14, via), (0.31, carica), (0.38, tesa, 'ferma'), (0.45, monta), (0.51, mezzo), (0.565, colpo), (0.62, segue, 'ferma'), (0.70, balza), (0.84, regge, 'ferma'), (1.04, leva), (1.28, torna), (1.64, g)], prende=0.24, lascia=0.26, strada=[AVVIO])


# ------------------------------------------------------------------ asta: lance e alabarde
def _molla(g):
    """L'affondo comincia così: l'asta scende in riga e arretra oltre il fianco destro, tutto il corpo tirato indietro con lei."""
    via = Posa(g).bacino(sinistra=-0.03, su=-0.07, avanti=-0.07, gira=-34).busto(gira=-46, avanti=1, piega=-5)
    tiene(via, (-0.30, -0.14, 0.32), (-0.30, 0.76, 0.58))
    carica = Posa(g).bacino(sinistra=-0.07, su=-0.18, avanti=-0.23, gira=-56, china=-2).busto(gira=-78, avanti=-1, piega=-13).testa(gira=-10, avanti=2)
    tiene(carica, (-0.50, -0.02, 0.18), (-0.26, 0.13, 0.955), 0.94)
    carica.piede('L', sinistra=0.0, avanti=-0.06, su=0.06, gira=0, tallone=14)
    tesa = Posa(carica).bacino(su=-0.012, avanti=-0.02).busto(gira=-83, avanti=-2, piega=-15).testa(gira=-10, avanti=2)
    tiene(tesa, (-0.55, 0.0, 0.16), (-0.27, 0.10, 0.955), 0.94)
    tesa.piede('L', avanti=-0.04, su=0.02, gira=0, tallone=12)
    return via, carica, tesa


def _strappa(g, passo):
    """… e finisce così: l'asta si strappa via all'indietro e torna dritta (`passo`: dov'è rimasto il piede davanti)."""
    esce = Posa(g).bacino(sinistra=-0.02, su=-0.18, avanti=0.06, gira=-44, china=0).busto(gira=-66, avanti=1, piega=-9)
    tiene(esce, (-0.48, -0.06, 0.20), (-0.10, 0.10, 0.99), 0.82)
    esce.piede('L', sinistra=0.02, avanti=passo, gira=0)
    torna = Posa(g).bacino(su=-0.04, avanti=0.0, gira=-24).busto(gira=-32, avanti=-1, piega=-2)
    tiene(torna, (-0.32, -0.20, 0.28), (-0.20, 0.82, 0.53), 0.54)
    return esce, torna


@gesto('asta_1', 'asta', segni=[0.50], scia=[0.38, 0.62], libero=1.02, fino=2.85)
def asta_1():
    """L'affondo: tutto il corpo tirato indietro con l'asta, poi il passo la porta dentro, all'altezza del petto di chi gli sta davanti, e si strappa via. Arriva a 2,8 m."""
    g = guardia('asta')
    via, carica, tesa = _molla(g)
    mezzo = Posa(g).bacino(sinistra=-0.01, su=-0.19, avanti=0.06, gira=-46, china=2).busto(gira=-66, avanti=6, piega=-9)
    tiene(mezzo, (-0.48, -0.06, 0.26), (-0.06, 0.07, 1.0), 0.34)
    mezzo.piede('L', sinistra=0.02, avanti=0.46, su=0.08, gira=0)
    colpo = Posa(g).bacino(sinistra=0.03, su=-0.26, avanti=0.53, gira=-32, china=6).busto(gira=-27, avanti=15, piega=-3)
    tiene(colpo, (-0.20, -0.26, 0.40), (0.16, 0.08, 1.0), 0.23)
    colpo.piede('L', sinistra=0.02, avanti=0.88, gira=2).piede('R', gira=-44, tallone=32, su=0.02)
    dentro = Posa(colpo).bacino(su=-0.035, avanti=0.07, gira=-29).busto(gira=-20, avanti=18, piega=-3)
    tiene(dentro, (-0.16, -0.28, 0.44), (0.18, 0.09, 1.0), 0.19)
    dentro.piede('R', gira=-42, tallone=38, su=0.02)
    esce, torna = _strappa(g, 0.50)
    return brandisci([(0.0, g), (0.13, via), (0.29, carica), (0.365, tesa, 'ferma'), (0.44, mezzo), (0.52, colpo), (0.61, dentro, 'ferma'), (0.84, esce), (1.14, torna), (1.44, g)], due_versi=True, prende=0.22, lascia=0.26)


@gesto('asta_1_lungo', 'asta', segni=[0.52], scia=[0.38, 0.63], libero=1.08)
def asta_1_lungo():
    """L'affondo su chi sta più in là: il passo è più lungo, il busto si volta di fronte e le braccia si distendono tutte e due dietro la punta; resta dentro un attimo, poi si
    strappa via. Arriva a 3,3 m: di più non si può senza spezzare i polsi."""
    g = guardia('asta')
    via, carica, tesa = _molla(g)
    mezzo = Posa(g).bacino(sinistra=-0.02, su=-0.21, avanti=0.13, gira=-44, china=3).busto(gira=-64, avanti=8, piega=-9)
    tiene(mezzo, (-0.40, -0.08, 0.30), (-0.06, 0.07, 1.0), 0.24)
    mezzo.piede('L', sinistra=0.02, avanti=0.62, su=0.08, gira=0)
    colpo = Posa(g).bacino(sinistra=0.03, su=-0.31, avanti=0.64, gira=-17, china=7).busto(gira=-18, avanti=23, piega=-3)
    tiene(colpo, (-0.02, -0.18, 0.60), (0.06, 0.08, 1.0), 0.15)
    colpo.piede('L', sinistra=0.02, avanti=1.06, gira=2).piede('R', avanti=0.05, gira=-42, tallone=38, su=0.02)
    dentro = Posa(colpo).bacino(su=-0.025, avanti=0.08, gira=-12).busto(gira=-10, avanti=26, piega=-2)
    tiene(dentro, (0.04, -0.18, 0.66), (0.06, 0.09, 1.0), 0.13)
    dentro.piede('R', avanti=0.03, gira=-40, tallone=44, su=0.02)
    regge = Posa(dentro).bacino(su=0.012, avanti=-0.03).busto(gira=-14, avanti=24, piega=-2)
    tiene(regge, (0.01, -0.17, 0.63), (0.06, 0.09, 1.0), 0.15)
    tira = Posa(g).bacino(sinistra=0.0, su=-0.26, avanti=0.30, gira=-34, china=3).busto(gira=-38, avanti=12, piega=-6)
    tiene(tira, (-0.30, -0.12, 0.46), (-0.03, 0.09, 1.0), 0.20)
    tira.piede('L', sinistra=0.02, avanti=0.98, gira=1).piede('R', gira=-44, tallone=26, su=0.01)
    esce, torna = _strappa(g, 0.62)
    return brandisci([(0.0, g), (0.13, via), (0.29, carica), (0.36, tesa, 'ferma'), (0.44, mezzo), (0.525, colpo), (0.61, dentro, 'ferma'), (0.70, regge, 'ferma'), (0.80, tira), (0.93, esce), (1.22, torna), (1.52, g)],
                     due_versi=True, prende=0.22, lascia=0.26)


@gesto('falce_2', 'falce', segni=[0.53], scia=[0.41, 0.70], libero=1.08)
def falce_2():
    """La calata di sbieco: l'arma sale dritta sopra la spalla destra, tutta l'altezza che ha, e viene giù dalla spalla al fianco opposto con il busto che le crolla dietro."""
    g = guardia('falce')
    via = Posa(g).bacino(sinistra=-0.05, su=-0.10, avanti=-0.05, gira=-30).busto(gira=-40, avanti=7, piega=-6)
    tiene(via, (-0.18, -0.10, 0.52), (-0.34, 0.93, 0.10))
    carica = Posa(g).bacino(sinistra=-0.11, su=-0.05, avanti=-0.16, gira=-44, china=-4).busto(gira=-56, avanti=-7, piega=-15).testa(gira=-8, avanti=6)
    tiene(carica, (0.10, 0.45, 0.17), (-0.60, 0.72, -0.35), -0.53)
    carica.piede('L', sinistra=0.03, avanti=0.02, su=0.08, gira=4, tallone=24)
    tesa = Posa(carica).bacino(su=0.012, avanti=-0.014, gira=-46).busto(gira=-61, avanti=-10, piega=-17).testa(gira=-8, avanti=6)
    tiene(tesa, (0.11, 0.49, 0.13), (-0.64, 0.62, -0.45), -0.53)
    tesa.piede('L', avanti=0.02, su=0.03, gira=4, tallone=24)
    mezzo = Posa(g).bacino(sinistra=0.03, su=-0.13, avanti=0.10, gira=-8, china=5).busto(gira=-16, avanti=10, piega=-6)
    tiene(mezzo, (0.05, 0.18, 0.48), (-0.64, 0.56, 0.52), -0.52)
    mezzo.piede('L', sinistra=0.09, avanti=0.30, su=0.02, gira=8)
    colpo = Posa(g).bacino(sinistra=0.11, su=-0.27, avanti=0.20, gira=20, china=9).busto(gira=30, avanti=26, piega=5)
    tiene(colpo, (0.20, -0.27, 0.33), (-0.04, -0.22, 0.97), -0.49)
    colpo.piede('L', sinistra=0.10, avanti=0.32, gira=14).piede('R', gira=-22, tallone=30)
    segue = Posa(colpo).bacino(sinistra=0.04, su=-0.03, avanti=0.02, gira=34, china=10).busto(gira=62, avanti=29, piega=11).testa(gira=4, avanti=2)
    tiene(segue, (0.17, -0.30, 0.38), (0.56, -0.38, 0.73), -0.42)
    segue.piede('R', gira=-10, tallone=36)
    fine = Posa(segue).bacino(su=0.012, gira=37, china=9).busto(gira=70, avanti=26, piega=12).testa(gira=6, avanti=2)
    tiene(fine, (0.16, -0.30, 0.38), (0.66, -0.34, 0.67), -0.42)
    leva = Posa(g).bacino(sinistra=0.08, su=-0.14, avanti=0.11, gira=24, china=3).busto(gira=42, avanti=9, piega=4)
    tiene(leva, (0.05, 0.04, 0.57), (0.40, 0.88, 0.26), -0.36)
    leva.piede('L', sinistra=0.10, avanti=0.32, gira=12).piede('R', gira=-20, tallone=20)
    torna = Posa(g).bacino(sinistra=0.03, su=-0.05, avanti=0.04, gira=-6).busto(gira=-2, avanti=1, piega=0)
    tiene(torna, (-0.20, -0.16, 0.46), (0.04, 0.97, 0.22))
    torna.mano('L', (0.34, -0.36, 0.34), dita=(0.4, 0.1, 0.9)).dita('L', 'morbida')
    return brandisci([(0.0, g), (0.15, via), (0.31, carica), (0.385, tesa, 'ferma'), (0.465, mezzo), (0.54, colpo), (0.625, segue), (0.80, fine, 'ferma'), (1.10, leva), (1.32, torna), (1.62, g)], prende=0.24, lascia=0.24,
                     strada=[AVVIO, (0.96, (0.20, 0.03, 0.52), (0.70, 0.40, 0.58))])


@gesto('falce_3', 'falce', segni=[0.53], scia=[0.41, 0.76], libero=1.08)
def falce_3():
    """Dal basso: si accuccia a destra col ferro rasoterra dietro di sé, poi spinge con le gambe e lo strappa in su, di traverso, fino ad aprirsi tutto con l'arma alta a sinistra."""
    g = guardia('falce')
    via = Posa(g).bacino(sinistra=-0.05, su=-0.12, avanti=-0.05, gira=-30).busto(gira=-40, avanti=8, piega=-6)
    tiene(via, (-0.16, -0.20, 0.52), (-0.66, 0.74, -0.06))
    carica = Posa(g).bacino(sinistra=-0.15, su=-0.31, avanti=-0.12, gira=-50, china=6).busto(gira=-74, avanti=20, piega=-14).testa(gira=-12, avanti=-4)
    tiene(carica, (-0.02, -0.38, 0.35), (-0.82, -0.17, -0.55), -0.56)
    carica.piede('L', tallone=26)
    tesa = Posa(carica).bacino(sinistra=-0.012, su=-0.03, gira=-53).busto(gira=-79, avanti=22, piega=-16).testa(gira=-13, avanti=-4)
    tiene(tesa, (-0.03, -0.40, 0.34), (-0.78, -0.24, -0.58), -0.56)
    tesa.piede('L', tallone=30)
    mezzo = Posa(g).bacino(sinistra=0.0, su=-0.28, avanti=0.04, gira=-6, china=4).busto(gira=-34, avanti=17, piega=-7)
    tiene(mezzo, (0.10, -0.22, 0.44), (-0.92, -0.24, 0.30), -0.54)
    mezzo.piede('L', sinistra=0.12, avanti=0.20, gira=12)
    colpo = Posa(g).bacino(sinistra=0.12, su=-0.16, avanti=0.15, gira=24, china=2).busto(gira=24, avanti=7, piega=2)
    tiene(colpo, (0.12, -0.16, 0.45), (-0.20, 0.0, 0.98), -0.50)
    colpo.piede('L', sinistra=0.12, avanti=0.20, gira=16).piede('R', gira=-20, tallone=30)
    segue = Posa(colpo).bacino(sinistra=0.05, su=0.14, avanti=0.02, gira=42, china=-2).busto(gira=62, avanti=-4, piega=6).testa(gira=4, avanti=2)
    tiene(segue, (0.14, 0.0, 0.47), (0.54, 0.56, 0.63), -0.46)
    segue.piede('R', gira=-4, tallone=44)
    fine = Posa(segue).bacino(sinistra=0.01, su=0.02, avanti=-0.01, gira=48, china=-4).busto(gira=72, avanti=-11, piega=9).testa(gira=6, avanti=4)
    tiene(fine, (0.25, 0.18, 0.39), (0.50, 0.84, 0.23), -0.46)
    fine.piede('R', gira=2, tallone=46)
    leva = Posa(g).bacino(sinistra=0.07, su=-0.06, avanti=0.08, gira=24).busto(gira=42, avanti=0, piega=4)
    tiene(leva, (0.12, 0.10, 0.54), (0.32, 0.92, 0.22), -0.38)
    leva.piede('L', sinistra=0.12, avanti=0.20, gira=12).piede('R', gira=-20, tallone=18)
    torna = Posa(g).bacino(sinistra=0.03, su=-0.04, avanti=0.03, gira=-6).busto(gira=-2, avanti=0, piega=0)
    tiene(torna, (-0.20, -0.14, 0.46), (0.04, 0.97, 0.22))
    torna.mano('L', (0.34, -0.36, 0.34), dita=(0.4, 0.1, 0.9)).dita('L', 'morbida')
    return brandisci([(0.0, g), (0.15, via), (0.33, carica), (0.40, tesa, 'ferma'), (0.475, mezzo), (0.545, colpo), (0.64, segue), (0.86, fine, 'ferma'), (1.08, leva), (1.29, torna), (1.60, g)], prende=0.24, lascia=0.24,
                     strada=[AVVIO])


@gesto('maglio_2', 'maglio', segni=[0.55], scia=[0.44, 0.76], libero=1.14)
def maglio_2():
    """Il giro largo: il maglio pende basso dietro a destra, poi parte trascinato dai fianchi e se li porta via; il busto si butta indietro per reggerlo e il piede dietro deve seguirlo."""
    g = guardia('maglio')
    via = Posa(g).bacino(sinistra=-0.05, su=-0.11, avanti=-0.05, gira=-30).busto(gira=-40, avanti=8, piega=-6)
    tiene(via, (-0.16, -0.20, 0.52), (-0.66, 0.74, -0.06))
    carica = Posa(g).bacino(sinistra=-0.15, su=-0.24, avanti=-0.12, gira=-50, china=5).busto(gira=-74, avanti=17, piega=-15).testa(gira=-12, avanti=-3)
    tiene(carica, (0.06, -0.31, 0.38), (-0.84, -0.22, -0.50), -0.52)
    carica.piede('L', tallone=26)
    tesa = Posa(carica).bacino(sinistra=-0.012, su=-0.025, gira=-54).busto(gira=-80, avanti=19, piega=-17).testa(gira=-13, avanti=-3)
    tiene(tesa, (0.05, -0.33, 0.37), (-0.78, -0.29, -0.55), -0.52)
    tesa.piede('L', tallone=30)
    mezzo = Posa(g).bacino(sinistra=0.02, su=-0.22, avanti=0.08, gira=0, china=2).busto(gira=-32, avanti=8, piega=-7)
    tiene(mezzo, (0.10, -0.20, 0.43), (-0.95, -0.14, 0.28), -0.51)
    mezzo.piede('L', sinistra=0.14, avanti=0.26, gira=14)
    colpo = Posa(g).bacino(sinistra=0.13, su=-0.18, avanti=0.20, gira=28, china=-2).busto(gira=22, avanti=-1, piega=-1)
    tiene(colpo, (0.17, -0.12, 0.45), (-0.28, 0.02, 0.96), -0.50)
    colpo.piede('L', sinistra=0.14, avanti=0.26, gira=20).piede('R', gira=-20, tallone=32)
    segue = Posa(colpo).bacino(sinistra=0.06, su=0.01, avanti=0.03, gira=48, china=-3).busto(gira=62, avanti=-5, piega=3).testa(gira=6, avanti=2)
    tiene(segue, (0.18, -0.12, 0.45), (0.58, 0.12, 0.80), -0.48)
    segue.piede('R', sinistra=0.08, avanti=0.20, su=0.07, gira=6, tallone=30)
    fine = Posa(segue).bacino(sinistra=0.02, su=-0.02, avanti=0.05, gira=60, china=0).busto(gira=88, avanti=2, piega=9).testa(gira=14, avanti=0)
    tiene(fine, (0.20, -0.13, 0.42), (0.88, 0.22, 0.42), -0.46)
    fine.piede('R', sinistra=0.12, avanti=0.36, su=0.0, gira=24, tallone=0)
    leva = Posa(g).bacino(sinistra=0.09, su=-0.13, avanti=0.13, gira=30).busto(gira=48, avanti=5, piega=4)
    tiene(leva, (0.08, 0.02, 0.55), (0.42, 0.88, 0.24), -0.38)
    leva.piede('L', sinistra=0.14, avanti=0.26, gira=14).piede('R', sinistra=0.06, avanti=0.20, su=0.05, gira=-10, tallone=16)
    torna = Posa(g).bacino(sinistra=0.03, su=-0.06, avanti=0.04, gira=-6).busto(gira=-2, avanti=2, piega=0)
    tiene(torna, (-0.20, -0.15, 0.47), (0.04, 0.97, 0.22))
    torna.mano('L', (0.34, -0.36, 0.34), dita=(0.4, 0.1, 0.9)).dita('L', 'morbida')
    return brandisci([(0.0, g), (0.15, via), (0.34, carica), (0.415, tesa, 'ferma'), (0.49, mezzo), (0.56, colpo), (0.67, segue), (0.90, fine, 'ferma'), (1.15, leva), (1.37, torna), (1.68, g)], frusta=1.2, prende=0.24, lascia=0.24,
                     strada=[AVVIO, (1.02, (0.26, 0.02, 0.49), (0.72, 0.60, 0.34))])


@gesto('asta_2', 'asta', segni=[0.46], scia=[0.34, 0.64], libero=0.98, fino=2.55)
def asta_2():
    """Il fendente di punta: la lancia si apre a destra a due mani e spazza davanti a sé all'altezza del petto, col passo che la segue."""
    g = guardia('asta')
    via = Posa(g).bacino(sinistra=-0.04, su=-0.07, avanti=-0.05, gira=-28).busto(gira=-38, avanti=2, piega=-4)
    tiene(via, (-0.20, -0.12, 0.50), (-0.58, 0.80, 0.16))
    carica = Posa(g).bacino(sinistra=-0.10, su=-0.14, avanti=-0.13, gira=-46).busto(gira=-66, avanti=3, piega=-10).testa(gira=-10, avanti=2)
    tiene(carica, (-0.02, -0.20, 0.47), (-0.90, 0.27, -0.35), -0.52)
    carica.piede('L', avanti=0.02, su=0.03, tallone=20)
    tesa = Posa(carica).bacino(sinistra=-0.01, su=-0.012, gira=-48).busto(gira=-71, avanti=3, piega=-12).testa(gira=-10, avanti=2)
    tiene(tesa, (-0.02, -0.20, 0.47), (-0.86, 0.27, -0.43), -0.52)
    tesa.piede('L', avanti=0.03, su=0.02, tallone=22)
    mezzo = Posa(g).bacino(sinistra=0.02, su=-0.17, avanti=0.10, gira=-8, china=2).busto(gira=-30, avanti=8, piega=-5)
    tiene(mezzo, (0.02, -0.17, 0.47), (-0.92, 0.10, 0.38), -0.51)
    mezzo.piede('L', sinistra=0.08, avanti=0.32, su=0.02, gira=8)
    colpo = Posa(g).bacino(sinistra=0.10, su=-0.19, avanti=0.22, gira=20, china=3).busto(gira=20, avanti=10, piega=0)
    tiene(colpo, (0.15, -0.13, 0.45), (-0.16, 0.0, 0.99), -0.48)
    colpo.piede('L', sinistra=0.08, avanti=0.34, gira=12).piede('R', gira=-24, tallone=24)
    segue = Posa(colpo).bacino(sinistra=0.03, su=0.01, avanti=0.02, gira=34, china=2).busto(gira=54, avanti=9, piega=6).testa(gira=8, avanti=2)
    tiene(segue, (0.24, -0.08, 0.40), (0.56, -0.05, 0.83), -0.42)
    segue.piede('R', gira=-12, tallone=30)
    fine = Posa(segue).bacino(sinistra=0.01, su=0.02, gira=42, china=1).busto(gira=74, avanti=7, piega=8).testa(gira=10, avanti=0)
    tiene(fine, (0.26, -0.06, 0.40), (0.76, 0.06, 0.65), -0.42)
    leva = Posa(g).bacino(sinistra=0.06, su=-0.10, avanti=0.09, gira=20).busto(gira=36, avanti=5, piega=3)
    tiene(leva, (0.05, 0.03, 0.56), (0.40, 0.88, 0.24), -0.36)
    leva.piede('L', sinistra=0.08, avanti=0.34, gira=10).piede('R', gira=-26, tallone=16)
    torna = Posa(g).bacino(sinistra=0.02, su=-0.04, avanti=0.03, gira=-8).busto(gira=-6, avanti=0, piega=0)
    tiene(torna, (-0.22, -0.14, 0.46), (0.02, 0.97, 0.22))
    torna.mano('L', (0.34, -0.34, 0.34), dita=(0.4, 0.1, 0.9)).dita('L', 'morbida')
    return brandisci([(0.0, g), (0.13, via), (0.28, carica), (0.335, tesa, 'ferma'), (0.405, mezzo), (0.475, colpo), (0.565, segue), (0.74, fine, 'ferma'), (0.97, leva), (1.16, torna), (1.44, g)], due_versi=True, prende=0.20, lascia=0.22,
                     strada=[(0.07, AVVIO[1], AVVIO[2]), (0.86, (0.26, 0.08, 0.51), (0.57, 0.38, 0.73))])


@gesto('falce_area', 'falce', segni=[1.50], scia=[1.28, 1.62], libero=2.12)
def falce_area():
    """Il colpo grosso attorno a sé: l'arma sale di traverso sopra la testa, a braccia tese e a gambe larghe, e resta lassù tremando mentre lui si carica sotto il suo peso;
    poi viene giù tutto insieme e il ferro si pianta in terra."""
    g = guardia('falce')
    raccoglie = Posa(g).bacino(sinistra=-0.04, su=-0.17, avanti=-0.03, gira=-28, china=3).busto(gira=-36, avanti=15, piega=-5)
    tiene(raccoglie, (-0.14, -0.17, 0.53), (-0.56, 0.83, 0.04))
    sale = Posa(g).bacino(sinistra=-0.02, su=-0.06, avanti=-0.03, gira=-20).busto(gira=-25, avanti=1, piega=-7)
    tiene(sale, (-0.03, 0.30, 0.43), (-0.78, 0.62, 0.02), -0.62)
    sale.piede('L', sinistra=0.12, avanti=0.02, su=0.05, gira=6)
    alta = Posa(g).bacino(sinistra=0.04, su=-0.05, avanti=-0.02, gira=-13, china=-3).busto(gira=-14, avanti=-9, piega=-6).testa(gira=0, avanti=8)
    tiene(alta, (0.0, 0.75, 0.05), (-0.92, 0.36, -0.10), -0.70)
    alta.piede('L', sinistra=0.22, avanti=0.04, gira=12).piede('R', sinistra=-0.07, avanti=0.02, gira=-10)
    peso = Posa(alta).bacino(su=-0.07, avanti=-0.02, gira=-15).busto(gira=-18, avanti=-12, piega=-8).testa(gira=0, avanti=9)
    tiene(peso, (0.0, 0.76, 0.03), (-0.93, 0.33, -0.16), -0.70)
    tesa = Posa(alta).bacino(su=-0.15, avanti=-0.05, gira=-18).busto(gira=-23, avanti=-15, piega=-10).testa(gira=0, avanti=10)
    tiene(tesa, (0.0, 0.76, 0.0), (-0.93, 0.29, -0.23), -0.70)
    monta = Posa(g).bacino(sinistra=0.03, su=-0.03, avanti=0.09, gira=-12, china=2).busto(gira=-17, avanti=-7, piega=-7).testa(gira=0, avanti=6)
    tiene(monta, (0.12, 0.62, 0.14), (-0.82, 0.52, 0.24), -0.60)
    monta.piede('L', sinistra=0.15, avanti=0.32, su=0.16, gira=6).piede('R', sinistra=-0.07, avanti=0.02, gira=-14)
    mezzo = Posa(g).bacino(sinistra=0.03, su=-0.17, avanti=0.24, gira=0, china=8).busto(gira=2, avanti=15, piega=-3)
    tiene(mezzo, (0.10, 0.10, 0.53), (-0.42, 0.44, 0.79), -0.53)
    mezzo.piede('L', sinistra=0.10, avanti=0.54, su=0.02, gira=6).piede('R', sinistra=-0.07, avanti=0.02, gira=-20, tallone=16)
    colpo = Posa(g).bacino(sinistra=0.05, su=-0.38, avanti=0.36, gira=14, china=14).busto(gira=25, avanti=37, piega=3).testa(gira=0, avanti=0)
    tiene(colpo, (0.10, -0.34, 0.37), (-0.10, -0.35, 0.93), -0.50)
    colpo.piede('L', sinistra=0.10, avanti=0.56, gira=8).piede('R', sinistra=-0.07, avanti=0.02, gira=-26, tallone=38, su=0.02)
    pianta = Posa(colpo).bacino(su=-0.05, avanti=0.02, gira=16, china=16).busto(gira=28, avanti=43, piega=4).testa(gira=0, avanti=-2)
    tiene(pianta, (0.10, -0.38, 0.34), (-0.09, -0.385, 0.92), -0.50)
    pianta.piede('R', tallone=4)
    regge = Posa(pianta).bacino(su=0.02, china=15).busto(gira=27, avanti=39, piega=4).testa(gira=0, avanti=-4)
    tiene(regge, (0.10, -0.37, 0.35), (-0.09, -0.385, 0.92), -0.50)
    leva = Posa(g).bacino(sinistra=0.04, su=-0.24, avanti=0.22, gira=6, china=8).busto(gira=10, avanti=20, piega=0)
    tiene(leva, (0.10, -0.06, 0.54), (-0.26, 0.36, 0.90), -0.50)
    leva.piede('L', sinistra=0.10, avanti=0.56, gira=6).piede('R', sinistra=-0.05, avanti=0.02, gira=-30, tallone=20)
    torna = Posa(g).bacino(sinistra=-0.01, su=-0.08, avanti=0.06, gira=-14, china=2).busto(gira=-18, avanti=5, piega=-3)
    tiene(torna, (-0.18, -0.12, 0.52), (-0.14, 0.96, 0.24), -0.46)
    torna.piede('L', sinistra=0.04, avanti=0.22, su=0.05, gira=2)
    return brandisci([(0.0, g), (0.15, raccoglie), (0.29, sale), (0.42, alta, 'ferma'), (0.80, peso), (1.19, tesa, 'ferma'), (1.29, monta), (1.40, mezzo), (1.495, colpo), (1.56, pianta, 'ferma'), (1.92, regge, 'ferma'), (2.12, leva), (2.36, torna), (2.70, g)],
                     prende=0.22, lascia=0.28, strada=[AVVIO], fremito=[(0.44, 1.20, 1.5, 10.0)])


@gesto('falce_mira', 'falce', segni=[1.50], scia=[1.37, 1.67], libero=2.06)
def falce_mira():
    """Il colpo grosso contro uno solo: la sinistra si tende aperta verso di lui e resta lì, a tenerlo fermo, mentre la destra leva l'arma di traverso più in alto che può, e trema;
    poi l'altra mano si chiude sull'asta e la calata arriva dove indicava."""
    g = guardia('falce')
    via = Posa(g).bacino(sinistra=-0.05, su=-0.11, avanti=-0.05, gira=-30).busto(gira=-38, avanti=7, piega=-5)
    tiene(via, (-0.16, -0.10, 0.53), (-0.44, 0.89, 0.10))
    via.mano('L', (0.40, -0.26, 0.40), dita=(-0.1, 0.5, 0.86), pollice=(-0.9, 0.2, -0.2)).dita('L', 'morbida')
    sale = Posa(g).bacino(sinistra=-0.06, su=-0.07, avanti=-0.10, gira=-28).busto(gira=-34, avanti=-4, piega=-3)
    tiene(sale, (0.04, 0.28, 0.40), (-0.74, 0.66, -0.12))
    sale.mano('L', (0.46, -0.02, 0.42), dita=(0.05, 0.70, 0.71), pollice=(-0.95, 0.1, -0.2)).dita('L', 'aperta')
    sale.piede('L', sinistra=0.10, avanti=0.12, su=0.05, gira=6)
    punta = Posa(g).bacino(sinistra=-0.08, su=-0.13, avanti=-0.10, gira=-18, china=-5).busto(gira=-12, avanti=-18, piega=4).testa(gira=-4, avanti=4)
    tiene(punta, (-0.27, 0.80, 0.10), (-0.95, 0.26, -0.18))
    punta.mano('L', (0.50, 0.10, 0.46), dita=(0.10, 0.78, 0.62), pollice=(-0.97, 0.1, -0.1)).dita('L', 'aperta')
    punta.piede('L', sinistra=0.20, avanti=0.20, gira=10)
    peso = Posa(punta).bacino(su=-0.04, avanti=-0.02, gira=-20).busto(gira=-14, avanti=-20, piega=4).testa(gira=-4, avanti=6)
    tiene(peso, (-0.27, 0.80, 0.09), (-0.95, 0.23, -0.22))
    peso.mano('L', (0.51, 0.11, 0.44), dita=(0.10, 0.80, 0.59), pollice=(-0.97, 0.1, -0.1)).dita('L', 'aperta')
    tesa = Posa(punta).bacino(su=-0.08, avanti=-0.04, gira=-23).busto(gira=-18, avanti=-22, piega=3).testa(gira=-4, avanti=6)
    tiene(tesa, (-0.26, 0.79, 0.09), (-0.94, 0.20, -0.27))
    tesa.mano('L', (0.52, 0.12, 0.42), dita=(0.10, 0.82, 0.56), pollice=(-0.97, 0.1, -0.1)).dita('L', 'aperta')
    monta = Posa(g).bacino(sinistra=-0.04, su=-0.08, avanti=0.02, gira=-24, china=0).busto(gira=-30, avanti=-5, piega=-6).testa(gira=-4, avanti=6)
    tiene(monta, (0.12, 0.62, 0.14), (-0.82, 0.52, 0.24), -0.58)
    monta.piede('L', sinistra=0.15, avanti=0.36, su=0.12, gira=8)
    mezzo = Posa(g).bacino(sinistra=0.03, su=-0.16, avanti=0.18, gira=-6, china=6).busto(gira=-10, avanti=12, piega=-5)
    tiene(mezzo, (0.07, 0.14, 0.50), (-0.60, 0.48, 0.64), -0.52)
    mezzo.piede('L', sinistra=0.12, avanti=0.52, su=0.02, gira=8)
    colpo = Posa(g).bacino(sinistra=0.11, su=-0.33, avanti=0.32, gira=22, china=10).busto(gira=32, avanti=28, piega=5)
    tiene(colpo, (0.20, -0.27, 0.33), (-0.02, -0.22, 0.97), -0.49)
    colpo.piede('L', sinistra=0.12, avanti=0.54, gira=14).piede('R', gira=-22, tallone=34)
    segue = Posa(colpo).bacino(sinistra=0.04, su=-0.04, avanti=0.02, gira=36, china=11).busto(gira=64, avanti=31, piega=11).testa(gira=4, avanti=2)
    tiene(segue, (0.17, -0.30, 0.38), (0.56, -0.36, 0.74), -0.42)
    segue.piede('R', gira=-10, tallone=40)
    fine = Posa(segue).bacino(su=0.012, gira=39, china=10).busto(gira=72, avanti=28, piega=12).testa(gira=6, avanti=2)
    tiene(fine, (0.16, -0.30, 0.38), (0.66, -0.32, 0.68), -0.42)
    leva = Posa(g).bacino(sinistra=0.08, su=-0.17, avanti=0.16, gira=24, china=3).busto(gira=42, avanti=9, piega=4)
    tiene(leva, (0.05, 0.04, 0.57), (0.40, 0.88, 0.26), -0.36)
    leva.piede('L', sinistra=0.12, avanti=0.46, gira=12).piede('R', gira=-20, tallone=22)
    torna = Posa(g).bacino(sinistra=0.03, su=-0.05, avanti=0.05, gira=-6).busto(gira=-2, avanti=1, piega=0)
    tiene(torna, (-0.20, -0.16, 0.46), (0.04, 0.97, 0.22))
    torna.mano('L', (0.34, -0.36, 0.34), dita=(0.4, 0.1, 0.9)).dita('L', 'morbida').piede('L', sinistra=0.04, avanti=0.20, su=0.04, gira=4)
    # dritta di lato alla testa la destra si strappa: prima la mano sale sopra la testa col gomito davanti, poi il gomito gira in fuori e il braccio si vede
    su = (0.36, (0.04, 0.70, 0.08), (-0.92, 0.36, -0.10))
    return brandisci([(0.0, g), (0.14, via), (0.24, sale), (0.56, punta, 'ferma'), (0.88, peso), (1.19, tesa, 'ferma'), (1.34, monta), (1.43, mezzo), (1.505, colpo), (1.595, segue), (1.80, fine, 'ferma'), (2.10, leva), (2.33, torna), (2.66, g)],
                     prende=0.20, lascia=0.24, strada=[AVVIO, su, (1.96, (0.22, 0.05, 0.54), (0.68, 0.44, 0.59))], fremito=[(0.52, 1.20, 1.3, 10.0)])


@gesto('maglio_area', 'maglio', segni=[1.50], scia=[1.30, 1.60], libero=2.16)
def maglio_area():
    """Il colpo grosso attorno a sé: a gambe larghe, il maglio levato sopra la testa a due mani, che lo piega all'indietro e trema; poi un ginocchio sale, il piede batte e la
    testa del maglio arriva a terra con tutto il corpo sopra."""
    g = guardia('maglio')
    raccoglie = Posa(g).bacino(sinistra=-0.04, su=-0.22, avanti=-0.04, gira=-28, china=4).busto(gira=-36, avanti=19, piega=-5)
    tiene(raccoglie, (-0.14, -0.17, 0.54), (-0.56, 0.82, 0.10))
    sale = Posa(g).bacino(sinistra=-0.03, su=-0.05, avanti=-0.05, gira=-20).busto(gira=-24, avanti=0, piega=-7)
    tiene(sale, (0.04, 0.32, 0.42), (-0.62, 0.78, 0.02), -0.54)
    sale.piede('L', sinistra=0.14, avanti=0.02, su=0.08, gira=8)
    alta = Posa(g).bacino(sinistra=0.05, su=-0.07, avanti=-0.05, gira=-9, china=-4).busto(gira=-10, avanti=-11, piega=-6).testa(gira=0, avanti=8)
    tiene(alta, (0.13, 0.62, 0.04), (-0.68, 0.72, -0.14), -0.52)
    alta.piede('L', sinistra=0.28, avanti=0.02, gira=16).piede('R', sinistra=-0.10, avanti=0.03, gira=-10)
    peso = Posa(alta).bacino(su=-0.08, avanti=-0.02, gira=-11).busto(gira=-13, avanti=-14, piega=-8).testa(gira=0, avanti=9)
    tiene(peso, (0.13, 0.62, 0.02), (-0.72, 0.66, -0.22), -0.52)
    tesa = Posa(alta).bacino(su=-0.17, avanti=-0.05, gira=-14).busto(gira=-17, avanti=-18, piega=-10).testa(gira=0, avanti=10)
    tiene(tesa, (0.13, 0.62, 0.0), (-0.75, 0.59, -0.30), -0.52)
    monta = Posa(g).bacino(sinistra=-0.02, su=0.02, avanti=0.04, gira=-10, china=0).busto(gira=-14, avanti=-9, piega=-7).testa(gira=0, avanti=8)
    tiene(monta, (0.08, 0.56, 0.26), (-0.58, 0.81, 0.02), -0.52)
    monta.piede('L', sinistra=0.18, avanti=0.26, su=0.30, gira=8).piede('R', sinistra=-0.10, avanti=0.03, gira=-14)
    mezzo = Posa(g).bacino(sinistra=0.03, su=-0.14, avanti=0.20, gira=0, china=8).busto(gira=4, avanti=14, piega=-2)
    tiene(mezzo, (0.10, 0.10, 0.52), (-0.28, 0.72, 0.63), -0.51)
    mezzo.piede('L', sinistra=0.10, avanti=0.40, su=0.03, gira=8).piede('R', sinistra=-0.10, avanti=0.03, gira=-20, tallone=14)
    colpo = Posa(g).bacino(sinistra=0.05, su=-0.30, avanti=0.30, gira=14, china=13).busto(gira=27, avanti=38, piega=3).testa(gira=0, avanti=4)
    tiene(colpo, (0.09, -0.40, 0.31), (-0.14, -0.33, 0.93), -0.50)
    colpo.piede('L', sinistra=0.08, avanti=0.42, gira=10).piede('R', sinistra=-0.10, avanti=0.03, gira=-26, tallone=36, su=0.02)
    pianta = Posa(colpo).bacino(su=-0.05, avanti=0.02, gira=16, china=15).busto(gira=30, avanti=44, piega=4).testa(gira=0, avanti=4)
    tiene(pianta, (0.09, -0.42, 0.28), (-0.13, -0.36, 0.92), -0.50)
    regge = Posa(pianta).bacino(su=0.014, china=15).busto(gira=29, avanti=44, piega=4).testa(gira=0, avanti=3)
    tiene(regge, (0.09, -0.41, 0.29), (-0.13, -0.375, 0.915), -0.50)
    leva = Posa(g).bacino(sinistra=0.03, su=-0.25, avanti=0.20, gira=6, china=8).busto(gira=10, avanti=21, piega=0)
    tiene(leva, (0.10, -0.06, 0.54), (-0.26, 0.33, 0.91), -0.50)
    leva.piede('L', sinistra=0.08, avanti=0.42, gira=8).piede('R', sinistra=-0.08, avanti=0.02, gira=-30, tallone=20)
    torna = Posa(g).bacino(sinistra=-0.01, su=-0.08, avanti=0.05, gira=-14, china=2).busto(gira=-18, avanti=5, piega=-3)
    tiene(torna, (-0.18, -0.12, 0.52), (-0.14, 0.96, 0.24), -0.46)
    torna.piede('L', sinistra=0.05, avanti=0.20, su=0.05, gira=2)
    return brandisci([(0.0, g), (0.16, raccoglie), (0.30, sale), (0.42, alta, 'ferma'), (0.80, peso), (1.19, tesa, 'ferma'), (1.30, monta), (1.41, mezzo), (1.49, colpo), (1.55, pianta, 'ferma'), (1.95, regge, 'ferma'), (2.16, leva), (2.40, torna), (2.76, g)],
                     prende=0.24, lascia=0.26, strada=[AVVIO], fremito=[(0.44, 1.20, 1.5, 9.0)])


@gesto('maglio_mira', 'maglio', segni=[1.50], scia=[1.38, 1.72], libero=2.14)
def maglio_mira():
    """Il colpo grosso contro uno solo: il maglio va in fuori, teso all'altezza della spalla, e il corpo si attorciglia dietro di lui e trema per tenerlo; poi si srotola e il
    giro se lo porta via."""
    g = guardia('maglio')
    via = Posa(g).bacino(sinistra=-0.05, su=-0.11, avanti=-0.05, gira=-30).busto(gira=-40, avanti=6, piega=-6)
    tiene(via, (-0.16, -0.18, 0.52), (-0.64, 0.77, -0.02))
    carica = Posa(g).bacino(sinistra=-0.10, su=-0.14, avanti=-0.12, gira=-42).busto(gira=-60, avanti=5, piega=-10).testa(gira=-8, avanti=2)
    tiene(carica, (0.0, -0.20, 0.47), (-0.90, 0.36, -0.24), -0.52)
    carica.piede('L', sinistra=0.08, avanti=0.06, su=0.05, gira=6)
    alta = Posa(g).bacino(sinistra=-0.13, su=-0.16, avanti=-0.14, gira=-46, china=1).busto(gira=-67, avanti=4, piega=-12).testa(gira=-10, avanti=2)
    tiene(alta, (-0.02, -0.18, 0.47), (-0.90, 0.32, -0.29), -0.52)
    alta.piede('L', sinistra=0.13, avanti=0.12, gira=8, tallone=6)
    peso = Posa(alta).bacino(su=-0.04, avanti=-0.02, gira=-49).busto(gira=-72, avanti=5, piega=-13).testa(gira=-11, avanti=2)
    tiene(peso, (-0.02, -0.19, 0.47), (-0.88, 0.29, -0.38), -0.52)
    tesa = Posa(alta).bacino(sinistra=-0.03, su=-0.09, avanti=-0.05, gira=-52).busto(gira=-78, avanti=7, piega=-15).testa(gira=-12, avanti=2)
    tiene(tesa, (-0.02, -0.21, 0.47), (-0.84, 0.25, -0.48), -0.52)
    tesa.piede('L', sinistra=0.13, avanti=0.12, gira=8, tallone=20)
    scatta = Posa(g).bacino(sinistra=-0.04, su=-0.20, avanti=0.02, gira=-22, china=2).busto(gira=-56, avanti=8, piega=-9)
    tiene(scatta, (0.04, -0.22, 0.45), (-0.98, 0.04, -0.20), -0.52)
    scatta.piede('L', sinistra=0.14, avanti=0.34, su=0.07, gira=12)
    mezzo = Posa(g).bacino(sinistra=0.04, su=-0.22, avanti=0.16, gira=4, china=2).busto(gira=-30, avanti=8, piega=-7)
    tiene(mezzo, (0.10, -0.20, 0.43), (-0.93, -0.12, 0.34), -0.51)
    mezzo.piede('L', sinistra=0.14, avanti=0.42, gira=14)
    colpo = Posa(g).bacino(sinistra=0.13, su=-0.20, avanti=0.30, gira=28, china=-2).busto(gira=22, avanti=0, piega=-1)
    tiene(colpo, (0.17, -0.12, 0.45), (-0.28, 0.02, 0.96), -0.50)
    colpo.piede('L', sinistra=0.14, avanti=0.42, gira=20).piede('R', gira=-20, tallone=34)
    segue = Posa(colpo).bacino(sinistra=0.06, su=0.01, avanti=0.04, gira=50, china=-3).busto(gira=64, avanti=-4, piega=3).testa(gira=6, avanti=2)
    tiene(segue, (0.18, -0.12, 0.45), (0.58, 0.12, 0.80), -0.48)
    segue.piede('R', sinistra=0.08, avanti=0.30, su=0.08, gira=6, tallone=30)
    fine = Posa(segue).bacino(sinistra=0.02, su=-0.04, avanti=0.06, gira=62, china=0).busto(gira=90, avanti=3, piega=9).testa(gira=14, avanti=0)
    tiene(fine, (0.20, -0.13, 0.42), (0.90, 0.20, 0.38), -0.46)
    fine.piede('R', sinistra=0.12, avanti=0.52, su=0.0, gira=24, tallone=0)
    leva = Posa(g).bacino(sinistra=0.09, su=-0.14, avanti=0.22, gira=30).busto(gira=48, avanti=5, piega=4)
    tiene(leva, (0.08, 0.02, 0.55), (0.42, 0.88, 0.24), -0.38)
    leva.piede('L', sinistra=0.14, avanti=0.42, gira=14).piede('R', sinistra=0.06, avanti=0.28, su=0.05, gira=-10, tallone=16)
    torna = Posa(g).bacino(sinistra=0.03, su=-0.06, avanti=0.06, gira=-6).busto(gira=-2, avanti=2, piega=0)
    tiene(torna, (-0.20, -0.15, 0.47), (0.04, 0.97, 0.22))
    torna.mano('L', (0.34, -0.36, 0.34), dita=(0.4, 0.1, 0.9)).dita('L', 'morbida').piede('L', sinistra=0.05, avanti=0.18, su=0.05, gira=4)
    return brandisci([(0.0, g), (0.15, via), (0.29, carica), (0.42, alta, 'ferma'), (0.80, peso), (1.19, tesa, 'ferma'), (1.32, scatta), (1.42, mezzo), (1.505, colpo), (1.625, segue), (1.90, fine, 'ferma'), (2.16, leva), (2.39, torna), (2.72, g)], frusta=1.2,
                     prende=0.24, lascia=0.24, strada=[AVVIO, (2.03, (0.26, 0.02, 0.49), (0.72, 0.60, 0.34))], fremito=[(0.44, 1.20, 1.4, 9.0)])


@gesto('asta_mira', 'asta', segni=[1.50], scia=[1.38, 1.62], libero=2.04)
def asta_mira():
    """Il colpo grosso contro uno solo: l'asta arretra all'altezza del fianco, tutto il corpo tirato indietro come una molla, e trema in riga col bersaglio; poi un passo
    lungo la porta dentro fino in fondo."""
    g = guardia('asta')
    via = Posa(g).bacino(sinistra=-0.03, su=-0.09, avanti=-0.07, gira=-34).busto(gira=-46, avanti=2, piega=-5)
    tiene(via, (-0.30, -0.14, 0.32), (-0.34, 0.75, 0.56))
    carica = Posa(g).bacino(sinistra=-0.07, su=-0.17, avanti=-0.20, gira=-54, china=-2).busto(gira=-75, avanti=0, piega=-12).testa(gira=-10, avanti=2)
    tiene(carica, (-0.48, -0.06, 0.19), (-0.38, 0.14, 0.91), 0.92)
    carica.piede('L', sinistra=0.04, avanti=0.02, su=0.06, gira=0, tallone=6)
    punta = Posa(g).bacino(sinistra=-0.09, su=-0.21, avanti=-0.26, gira=-58, china=-2).busto(gira=-81, avanti=-1, piega=-14).testa(gira=-12, avanti=2)
    tiene(punta, (-0.52, -0.05, 0.17), (-0.36, 0.12, 0.92), 0.94)
    punta.piede('L', sinistra=0.05, avanti=0.10, gira=0)
    peso = Posa(punta).bacino(su=-0.05, avanti=-0.03, gira=-60).busto(gira=-84, avanti=-2, piega=-15).testa(gira=-12, avanti=2)
    tiene(peso, (-0.54, -0.04, 0.16), (-0.35, 0.10, 0.93), 0.94)
    tesa = Posa(punta).bacino(su=-0.10, avanti=-0.06, gira=-62).busto(gira=-87, avanti=-3, piega=-16).testa(gira=-12, avanti=2)
    tiene(tesa, (-0.56, -0.02, 0.15), (-0.33, 0.09, 0.94), 0.94)
    mezzo = Posa(g).bacino(sinistra=-0.01, su=-0.21, avanti=0.10, gira=-48, china=2).busto(gira=-71, avanti=5, piega=-9)
    tiene(mezzo, (-0.53, 0.0, 0.20), (-0.20, 0.05, 0.98), 0.66)
    mezzo.piede('L', sinistra=0.03, avanti=0.52, su=0.10, gira=0)
    colpo = Posa(g).bacino(sinistra=0.03, su=-0.31, avanti=0.62, gira=-26, china=6).busto(gira=-37, avanti=19, piega=-4)
    tiene(colpo, (-0.39, 0.0, 0.40), (0.05, -0.02, 1.0), 0.17)
    colpo.piede('L', sinistra=0.03, avanti=0.98, gira=2).piede('R', gira=-44, tallone=36, su=0.02)
    dentro = Posa(colpo).bacino(su=-0.04, avanti=0.07, gira=-22).busto(gira=-28, avanti=24, piega=-3)
    tiene(dentro, (-0.35, 0.02, 0.45), (0.07, -0.03, 1.0), 0.14)
    dentro.piede('R', gira=-42, tallone=42, su=0.02)
    regge = Posa(dentro).bacino(su=0.012, avanti=-0.02).busto(gira=-30, avanti=22, piega=-3)
    tiene(regge, (-0.36, 0.02, 0.44), (0.06, -0.02, 1.0), 0.15)
    esce = Posa(g).bacino(sinistra=-0.02, su=-0.20, avanti=0.10, gira=-44, china=0).busto(gira=-66, avanti=1, piega=-9)
    tiene(esce, (-0.48, -0.06, 0.20), (-0.10, 0.10, 0.99), 0.82)
    esce.piede('L', sinistra=0.03, avanti=0.60, gira=0)
    torna = Posa(g).bacino(su=-0.05, avanti=0.02, gira=-24).busto(gira=-32, avanti=-1, piega=-2)
    tiene(torna, (-0.32, -0.20, 0.28), (-0.20, 0.82, 0.53), 0.54)
    torna.piede('L', sinistra=0.02, avanti=0.24, su=0.06, gira=0)
    return brandisci([(0.0, g), (0.14, via), (0.29, carica), (0.42, punta, 'ferma'), (0.80, peso), (1.19, tesa, 'ferma'), (1.415, mezzo), (1.505, colpo), (1.62, dentro, 'ferma'), (1.80, regge, 'ferma'), (2.06, esce), (2.32, torna), (2.62, g)],
                     due_versi=True, prende=0.22, lascia=0.26, fremito=[(0.44, 1.20, 0.9, 11.0)])


@gesto('asta_area', 'asta', segni=[1.50], scia=[1.28, 1.62], libero=2.10)
def asta_area():
    """Il colpo grosso attorno a sé: l'asta sopra la testa a due mani, e la punta va e viene in largo sempre più tesa, a mezzi giri; poi passa sopra la testa e si pianta a
    terra davanti."""
    g = guardia('asta')
    raccoglie = Posa(g).bacino(sinistra=-0.04, su=-0.15, avanti=-0.03, gira=-28, china=3).busto(gira=-36, avanti=13, piega=-5)
    tiene(raccoglie, (-0.14, -0.16, 0.53), (-0.56, 0.83, 0.04))
    sale = Posa(g).bacino(sinistra=-0.02, su=-0.05, avanti=-0.03, gira=-20).busto(gira=-25, avanti=1, piega=-7)
    tiene(sale, (-0.01, 0.33, 0.42), (-0.80, 0.60, 0.02), -0.62)
    sale.piede('L', sinistra=0.10, avanti=0.02, su=0.05, gira=6)
    giro = []
    for (su, gira, lama) in ((-0.05, -10, (-0.90, 0.36, 0.22)), (-0.08, -24, (-0.80, 0.34, -0.50)), (-0.10, -8, (-0.88, 0.32, 0.36)), (-0.14, -28, (-0.78, 0.28, -0.56))):
        p = Posa(g).bacino(sinistra=0.03, su=su, avanti=-0.03, gira=gira * 0.7, china=-3).busto(gira=gira, avanti=-10, piega=-7).testa(gira=0, avanti=8)
        tiene(p, (0.02, 0.72, 0.06), lama, -0.68)
        p.piede('L', sinistra=0.18, avanti=0.05, gira=10).piede('R', sinistra=-0.05, avanti=0.02, gira=-10)
        giro.append(p)
    monta = Posa(g).bacino(sinistra=0.03, su=-0.03, avanti=0.09, gira=-12, china=2).busto(gira=-17, avanti=-7, piega=-7).testa(gira=0, avanti=6)
    tiene(monta, (0.12, 0.62, 0.14), (-0.82, 0.52, 0.24), -0.60)
    monta.piede('L', sinistra=0.13, avanti=0.32, su=0.14, gira=6).piede('R', sinistra=-0.05, avanti=0.02, gira=-14)
    mezzo = Posa(g).bacino(sinistra=0.03, su=-0.17, avanti=0.24, gira=0, china=8).busto(gira=2, avanti=15, piega=-3)
    tiene(mezzo, (0.10, 0.10, 0.53), (-0.42, 0.44, 0.79), -0.53)
    mezzo.piede('L', sinistra=0.10, avanti=0.52, su=0.02, gira=6).piede('R', sinistra=-0.05, avanti=0.02, gira=-20, tallone=16)
    colpo = Posa(g).bacino(sinistra=0.05, su=-0.36, avanti=0.36, gira=14, china=14).busto(gira=25, avanti=36, piega=3)
    tiene(colpo, (0.10, -0.33, 0.37), (-0.10, -0.37, 0.92), -0.50)
    colpo.piede('L', sinistra=0.10, avanti=0.54, gira=8).piede('R', sinistra=-0.05, avanti=0.02, gira=-26, tallone=38, su=0.02)
    pianta = Posa(colpo).bacino(su=-0.05, avanti=0.02, gira=16, china=16).busto(gira=28, avanti=42, piega=4)
    tiene(pianta, (0.10, -0.37, 0.34), (-0.09, -0.41, 0.91), -0.50)
    regge = Posa(pianta).bacino(su=0.02, china=15).busto(gira=27, avanti=38, piega=4)
    tiene(regge, (0.10, -0.36, 0.35), (-0.09, -0.41, 0.91), -0.50)
    leva = Posa(g).bacino(sinistra=0.04, su=-0.24, avanti=0.22, gira=6, china=8).busto(gira=10, avanti=20, piega=0)
    tiene(leva, (0.10, -0.06, 0.54), (-0.26, 0.36, 0.90), -0.50)
    leva.piede('L', sinistra=0.10, avanti=0.54, gira=6).piede('R', sinistra=-0.04, avanti=0.02, gira=-30, tallone=20)
    torna = Posa(g).bacino(sinistra=-0.01, su=-0.08, avanti=0.06, gira=-14, china=2).busto(gira=-18, avanti=5, piega=-3)
    tiene(torna, (-0.18, -0.12, 0.52), (-0.14, 0.96, 0.24), -0.46)
    torna.piede('L', sinistra=0.04, avanti=0.22, su=0.05, gira=2)
    return brandisci([(0.0, g), (0.15, raccoglie), (0.29, sale), (0.42, giro[0]), (0.68, giro[1]), (0.94, giro[2]), (1.19, giro[3], 'ferma'), (1.29, monta), (1.40, mezzo), (1.495, colpo), (1.56, pianta, 'ferma'), (1.90, regge, 'ferma'), (2.10, leva), (2.34, torna), (2.68, g)],
                     due_versi=True, prende=0.22, lascia=0.26, strada=[AVVIO])


# ------------------------------------------------------------------ la cerbottana: non è lunga e non batte, ma sta in mano come loro e chi la usa si guarda in faccia
def _alla_bocca(p, verso_dove, sinistra=-0.22, stacco=0.0):
    """La canna alle labbra, puntata verso `verso_dove`: la destra la regge quattro decimi più avanti, la sinistra vicino alla bocca. `stacco`: metri fra le labbra e il bocchino."""
    q, b = p.risolvi()
    gq, gp = CORPO.mondo(q[None], b[None])
    h = O['head']
    testa = qm(gq[0, h], qi(NEUTRO.gq[h]))
    bocca = gp[0, h] + qv(testa, np.array([0.0, 0.052, 0.150]))
    l = qn(np.asarray(verso_dove, float))
    p.mano('R', bocca + l * (MISURE[CANNA][1] + stacco), lama=l, da='mondo')
    q, b = p.risolvi()
    gq, gp = CORPO.mondo(q[None], b[None])
    o, l = _asta(gq[0], gp[0])
    p._sull_asta = sinistra
    p.mano('L', o + l * sinistra, lama=l, da='mondo').dita('L', 'pugno')
    return p


@gesto('cerbottana_1', CANNA, segni=[0.53], libero=0.98)
def cerbottana_1():
    """Il soffio: la canna passa di traverso davanti al petto e sale alla bocca a due mani, il petto si gonfia e resta gonfio un momento; poi si svuota tutto in un colpo."""
    g = guardia(CANNA)
    mira, vicino = (0.0, -0.05, 1.0), -0.28
    sale = Posa(g).bacino(avanti=-0.03, su=-0.05, gira=6).busto(gira=9, avanti=-5, piega=0).testa(gira=0, avanti=-2)
    _alla_bocca(sale, mira, vicino, stacco=0.02)
    pieno = Posa(g).bacino(avanti=-0.12, su=-0.02, gira=8).busto(gira=12, avanti=-20, piega=0).testa(gira=0, avanti=-9).spalla('L', su=12).spalla('R', su=12)
    _alla_bocca(pieno, mira, vicino)
    soffia = Posa(g).bacino(avanti=0.07, su=-0.12, gira=4).busto(gira=6, avanti=18, piega=0).testa(gira=0, avanti=-8).spalla('L', su=-4, avanti=10).spalla('R', su=-4, avanti=10)
    _alla_bocca(soffia, mira, vicino)
    resta = Posa(soffia).busto(gira=6, avanti=14, piega=0).testa(gira=0, avanti=-7)
    _alla_bocca(resta, (0.0, 0.01, 1.0), vicino)
    # dritta verso la bocca il polso si spezzerebbe: la canna ci arriva da sinistra, quasi in piano, e se ne va per la stessa strada
    # (e il mento resta alto e la cima passa larga: porta un cappello con mezzo metro di tesa, sotto cui devono stare le mani)
    fuori, basso, alto = ((-0.38, -0.12, 0.36), (0.26, 0.86, 0.44)), ((-0.14, 0.14, 0.40), (0.85, 0.50, 0.10)), ((-0.06, 0.34, 0.46), (0.90, 0.12, 0.42))
    return brandisci([(0.0, g), (0.32, sale), (0.46, pieno, 'ferma'), (0.53, soffia, 'ferma'), (0.70, resta), (1.38, g)], frusta=0.4, prende=0.13, lascia=0.17, forza=0.0,
                     strada=[(0.07, *fuori), (0.15, *basso), (0.24, *alto), (0.82, *alto), (0.95, *basso), (1.14, *fuori)])


# ------------------------------------------------------------------ in ginocchio: la Postura che cede (Personaggio.cede)
def _cede(arma, mano, lama, sotto):
    """Le gambe mollano di colpo, il ginocchio destro batte a terra e l'arma si pianta a fare da stampella; ci resta appeso, il respiro lo scuote; poi fa forza sull'asta e si rialza.
    Il gioco allunga la sosta (fra 0,60 e 2,10) quanto dura lo Squilibrio: `segno` è quando torna in piedi."""
    g = guardia(arma)
    colpito = Posa(g).bacino(su=-0.05, avanti=-0.12, gira=-10).busto(gira=-8, avanti=-16, piega=5).testa(avanti=-14)
    tiene(colpito, (-0.22, -0.10, 0.42), (-0.10, 0.98, -0.12))
    colpito.mano('L', (0.50, -0.20, 0.12), dita=(0.8, 0.2, 0.5)).dita('L', 'aperta')
    giu = Posa(g).bacino(su=-0.62, avanti=0.02, gira=-12, china=10).busto(gira=-14, avanti=44, piega=-7).testa(gira=-6, avanti=46)
    giu.piede('L', sinistra=0.10, avanti=0.30, gira=10).piede('R', sinistra=-0.04, avanti=-0.52, gira=-8, tallone=62)
    tiene(giu, mano, lama, sotto)
    appeso = Posa(giu).bacino(su=0.03, avanti=0.01, gira=-13, china=8).busto(gira=-16, avanti=38, piega=-9).testa(gira=-10, avanti=40, piega=4)
    tiene(appeso, mano, lama, sotto)
    fiato = Posa(giu).bacino(su=0.0, avanti=0.0, gira=-11, china=11).busto(gira=-12, avanti=47, piega=-6).testa(gira=-2, avanti=52, piega=-5)
    tiene(fiato, mano, lama, sotto)
    guarda = Posa(giu).bacino(su=0.05, avanti=0.03, gira=-12, china=6).busto(gira=-12, avanti=26, piega=-6).testa(gira=0, avanti=2)
    tiene(guarda, mano, lama, sotto)
    sale = Posa(g).bacino(su=-0.22, avanti=0.10, gira=-14, china=4).busto(gira=-14, avanti=16, piega=-4).testa(avanti=0)
    sale.piede('L', sinistra=0.10, avanti=0.30, gira=10).piede('R', avanti=-0.20, su=0.04, gira=-8, tallone=30)
    tiene(sale, (-0.16, -0.06, 0.48), (-0.03, 1.0, 0.03), sotto)
    return brandisci([(0.0, g), (0.12, colpito), (0.40, giu, 'ferma'), (0.62, appeso, 'ferma'), (1.00, fiato, 'ferma'), (1.42, appeso, 'ferma'), (1.80, fiato, 'ferma'), (2.12, guarda, 'ferma'), (2.44, sale), (2.86, g)], frusta=0.6,
                     prende=0.2, lascia=0.24)


@gesto('falce_cede', 'falce', segni=[2.60], scia=[0.0, 0.01], libero=2.60, intero=2.60, terra=0.40)
def falce_cede():
    return _cede('falce', (-0.16, 0.08, 0.50), (-0.04, 1.0, 0.06), -0.40)


@gesto('maglio_cede', 'maglio', segni=[2.60], scia=[0.0, 0.01], libero=2.60, intero=2.60, terra=0.40)
def maglio_cede():
    return _cede('maglio', (-0.16, -0.02, 0.50), (-0.04, 1.0, 0.06), -0.40)


@gesto('asta_cede', 'asta', segni=[2.60], scia=[0.0, 0.01], libero=2.60, intero=2.60, terra=0.40)
def asta_cede():
    return _cede('asta', (-0.16, 0.08, 0.50), (-0.04, 1.0, 0.06), -0.40)
