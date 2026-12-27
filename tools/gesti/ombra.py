# -*- coding: utf-8 -*-
"""Gesti dell'Ombra (pugnali e arco): guardie, colpi normali, tecniche, sella."""
from moto import *
import moto as _M
from gesti import gesto, guardia, sella

A = 'daggers'
B = 'bow'


# ------------------------------------------------------------------ strumenti comuni
def _vive(posa, dura, molle=1.0, giro_=1.0, mani=1.0, fase_sx=0.0):
    """Una guardia che non sta mai ferma: il peso passa da un piede all'altro, le ginocchia molleggiano due volte a giro, il petto respira e le mani
    disegnano un piccolo cerchio. Ad anello."""
    m = posa.moto(dura)
    f = 2 * np.pi * m.t / dura
    piante = {s: m._pianta(s) for s in 'LR'}
    m.p = m.p + molle * np.stack([0.016 * np.sin(f), -0.011 * (1 - np.cos(2 * f)), 0.012 * np.sin(f + 0.5)], 1)
    m.cambiato()
    z = np.zeros(len(f))
    m.ruota('hips', list(zip(m.t, zip(1.6 * giro_ * np.sin(f), z, 0.8 * giro_ * np.sin(f)))), tieni=['head'])
    m.ruota('spine_1', list(zip(m.t, zip(-2.2 * giro_ * np.sin(f + 0.3), 1.3 * np.sin(f + 0.2), z))), tieni=['head'])
    m.ruota('chest', list(zip(m.t, zip(z, -1.4 * np.sin(f + 0.7), 0.5 * np.sin(f)))), tieni=['head'])
    for s, k in (('L', fase_sx), ('R', np.pi * 0.8)):
        m.ruota('upper_arm_' + s, list(zip(m.t, zip(1.5 * mani * np.sin(f + k), 2.0 * mani * np.cos(f + k), z))))
        m.ruota('hand_' + s, list(zip(m.t, zip(3.0 * mani * np.sin(f + k + 0.6), 4.0 * mani * np.cos(f + k + 0.6), z))))
        m.metti_piede(s, *piante[s])
    m.q[-1], m.p[-1] = m.q[0], m.p[0]
    return m.cambiato()


# Dove stanno i piedi nelle due guardie: caviglia a piede piatto (metri, da terra sotto il corpo), dove guarda la punta, di quanto è alzato il tallone.
PIEDI = {A: {'R': (-0.33, -0.49, -52.0, 14.0), 'L': (0.28, 0.36, 4.0, 0.0)},
         B: {'R': (-0.27, -0.46, -76.0, 0.0), 'L': (0.17, 0.34, -14.0, 0.0)}}
_DITO = 0.09                                                 # dalla pianta alla punta del piede


def _giro(assi, gradi):
    """Come `giro`, ma con un asse diverso per ogni fotogramma."""
    assi = np.asarray(assi, float)
    return qexp(assi / np.maximum(np.linalg.norm(assi, axis=-1, keepdims=True), 1e-9) * np.radians(np.asarray(gradi, float))[..., None])


def _pianta_a(s, x, z, gira, tallone, su):
    """Caviglia e orientamento del piede (schiere): la pianta sta dove si è detto e il tallone si alza attorno a lei, senza che la punta affondi."""
    f = O['foot_' + s]
    v, n = verso(gira, 0 * gira, 0 * gira), len(gira)
    ori = qm(v, np.repeat(NEUTRO.gq[f][None], n, 0))
    cav = np.stack([x, np.full(n, NEUTRO.gp[f][1]), z], 1)
    pianta = cav + qv(ori, np.repeat(SUOLA[s][1][None], n, 0))
    k = _giro(qv(v, np.repeat(np.array([[1.0, 0, 0]]), n, 0)), tallone)
    cav = pianta + qv(k, cav - pianta)
    alza = np.maximum(0.0, _DITO * np.sin(np.radians(np.maximum(tallone, 0.0))) - 0.016)
    cav[:, 1] += su + alza
    return cav, qm(k, ori)


def _piedi(m, voci=(), casa=A):
    """I piedi del gesto, comandati del tutto: partono dalla guardia e restano piantati, salvo quello che si dice. voci =
    [(piede, da, a, sinistra, avanti, gira, tallone[, alto]), …]: fra `da` e `a` la pianta va a (sinistra, avanti) metri da dov'era in guardia, con la
    punta voltata di `gira` (None = com'era in guardia) e il tallone alzato di `tallone` (None = com'era). Se la pianta si sposta il piede si stacca
    da terra; le dita si piegano da sole quando il tallone è alto."""
    for s in 'LR':
        x0, z0, g0, t0 = PIEDI[casa][s]
        n = len(m.t)
        x, z, g, t, su = (np.full(n, float(v)) for v in (x0, z0, g0, t0, 0.0))
        ora = np.array([x0, z0, g0, t0])
        for v in sorted([v for v in voci if v[0] == s], key=lambda v: v[1]):
            _, da, a, sx, av = v[:5]
            gira = g0 if len(v) < 6 or v[5] is None else v[5]
            tal = t0 if len(v) < 7 or v[6] is None else v[6]
            meta = np.array([x0 + sx, z0 + av, gira, tal])
            u = liscio((m.t - da) / max(a - da, 1e-6))
            dopo = m.t >= da
            lungo = np.hypot(meta[0] - ora[0], meta[1] - ora[1])
            perno = abs(meta[2] - ora[2]) > 12 or abs(meta[3] - ora[3]) > 8              # girando sul posto il piede si alleggerisce appena
            alto = v[7] if len(v) > 7 else min(0.12, 0.03 + lungo * 0.15) if lungo > 0.03 else 0.035 if perno else 0.0
            for c, serie in enumerate((x, z, g, t)):
                serie[dopo] = (ora[c] + (meta[c] - ora[c]) * u)[dopo]
            su[dopo] = (alto * np.sin(np.pi * u))[dopo]
            ora = meta
        pos, ori = _pianta_a(s, x, z, g, t, su)
        m.metti_piede(s, pos, ori)
    return _dita_piedi(m)


def _gambe(m, voci, casa=A):
    """Le gambe nei salti: voci = {'R': [(t, sinistra, su, avanti, gira, tallone), …], 'L': …}, la caviglia (metri, da terra sotto il corpo) che passa
    liscia per i punti detti; (t, None) = il suo posto in guardia. Fuori dai punti resta dov'è."""
    for s in 'LR':
        x0, z0, g0, t0 = PIEDI[casa][s]
        ch = [(v[0], (x0, 0.0, z0, g0, t0) if v[1] is None else tuple(float(c) for c in v[1:])) for v in voci[s]]
        c = curva(ch, m.t)
        pos, ori = _pianta_a(s, c[:, 0], c[:, 2], c[:, 3], c[:, 4], c[:, 1])
        m.metti_piede(s, pos, ori)
    return _dita_piedi(m)


def _volta(m):
    """Di quanto è voltato il bacino, fotogramma per fotogramma, senza salti a 180 gradi (due giri = 720)."""
    gq, _ = m.mondo()
    return np.degrees(np.unwrap(np.radians(angoli(qm(gq[:, O['hips']], qi(NEUTRO.gq[O['hips']])[None]))[0])))


def _gambe_giro(m, voci):
    """Le gambe mentre il corpo gira su sé stesso. voci = {'R': (terra, corpo, peso), 'L': …}: `terra` = [(t, sinistra, su, avanti, gira, tallone), …] da
    terra come in `_gambe` (qui `gira` conta anche i giri interi); `corpo` = lo stesso ma attorno al bacino e voltato con lui; `peso` = [(t, 0..1), …]
    quanto vale il secondo: 0 il piede sta piantato, 1 gira col corpo."""
    th = _volta(m)
    v = verso(th, 0 * th, 0 * th)
    for s in 'LR':
        terra, corpo, peso = voci[s]
        a, b = (curva([(c[0], tuple(float(x) for x in c[1:])) for c in voce], m.t) for voce in (terra, corpo))
        w = np.asarray(curva(peso, m.t)).reshape(-1, 1)
        giro_ = qv(v, np.stack([b[:, 0], 0 * th, b[:, 2]], 1))
        b = np.stack([m.p[:, 0] + giro_[:, 0], b[:, 1], m.p[:, 2] + giro_[:, 2], b[:, 3] + th, b[:, 4]], 1)
        c = a * (1 - w) + b * w
        pos, ori = _pianta_a(s, c[:, 0], c[:, 2], c[:, 3], c[:, 4], c[:, 1])
        m.metti_piede(s, pos, ori)
    return _dita_piedi(m)


def _mani(p, R=None, L=None, gira=None):
    """Le due mani armate: ognuna (dove dalla spalla, lama). Con `gira` le direzioni sono quelle di un corpo voltato di tanti gradi."""
    for s, voce in (('R', R), ('L', L)):
        if voce is not None:
            dove, lama = (np.asarray(x, float) for x in voce)
            if gira is not None:
                dove, lama = qv(verso(gira), dove), qv(verso(gira), lama)
            p.mano(s, dove, lama=lama)
    return p


def _specchio(dove, lama):
    """La stessa cosa per l'altra mano."""
    k = np.array([-1.0, 1.0, 1.0])
    return np.asarray(dove, float) * k, np.asarray(lama, float) * k


def _dita_piedi(m):
    """Le punte dei piedi si piegano quando il tallone è alzato e il piede è a terra, come in uno stivale vero."""
    for s in 'LR':
        gq, gp = m.mondo()
        f, d = O['foot_' + s], O['toe_' + s]
        tal, pia = gp[:, f] + qv(gq[:, f], SUOLA[s][0]), gp[:, f] + qv(gq[:, f], SUOLA[s][1])
        av = pia - tal
        pend = np.degrees(np.arctan2(-av[:, 1], np.linalg.norm(av[:, [0, 2]], axis=1)))          # quanto il piede scende verso la punta
        vicino = 1.0 - liscio((np.maximum(pia[:, 1], 0) - 0.03) / 0.08)
        resta = np.degrees(np.arcsin(np.clip(np.maximum(pia[:, 1], 0) / _DITO, 0, 0.9)))
        gradi = np.clip(pend - resta, 0, 55) * vicino
        asse = np.stack([av[:, 2], 0 * av[:, 0], -av[:, 0]], 1)                                  # l'asse che attraversa il piede
        k = _giro(asse, -gradi)
        m.q[:, d] = qn(qm(qi(gq[:, f]), qm(k, gq[:, d])))
        m.cambiato()
    return m


def _molla(m, da, su=0.0, busto=(0, 0, 0), mani=0.0, periodo=0.24, smorza=8.0, a=None):
    """L'assestamento dopo un colpo: da `da` in poi bacino (metri), busto (gradi: gira, avanti, piega) e polsi (gradi) rimbalzano sempre meno."""
    u = np.maximum(m.t - da, 0.0)
    onda = np.sin(2 * np.pi * u / periodo) * np.exp(-smorza * u) * (1.0 if a is None else 1.0 - liscio((m.t - a) / 0.12))
    if su:
        m.sposta(list(zip(m.t, np.stack([0 * onda, -su * onda, 0 * onda], 1))))
    if any(busto):
        m.ruota('spine_1', list(zip(m.t, onda[:, None] * np.array(busto, float)[None])), tieni=['head'])
    if mani:
        for s, v in (('R', 1.0), ('L', -1.0)):
            m.ruota('hand_' + s, list(zip(m.t, np.stack([0.3 * v * mani * onda, mani * onda, 0 * onda], 1))))
    return m


def _peso(m, r=3):
    """Il bacino pesa: la sua strada si smussa su qualche fotogramma, così non parte e non si ferma mai di colpo."""
    nucleo = np.hanning(2 * r + 3)[1:-1]
    nucleo /= nucleo.sum()
    da, a = m.p[0].copy(), m.p[-1].copy()
    m.p = np.stack([np.convolve(np.pad(m.p[:, c], r, 'edge'), nucleo, 'valid') for c in range(3)], 1)
    m.p += (da - m.p[0]) * (1.0 - liscio(m.t / 0.08))[:, None] + (a - m.p[-1]) * liscio((m.t - m.dura + 0.08) / 0.08)[:, None]
    return m.cambiato()


def _fai(chiavi, passi=(), frusta=1.0, molla=None, casa=A, peso=3):
    """Un gesto intero: le pose, il peso del bacino, l'assestamento, i piedi."""
    m = _peso(componi(chiavi, frusta), peso)
    for v in ([molla] if isinstance(molla, dict) else molla or []):
        _molla(m, **v)
    return _piedi(m, passi, casa)


# ------------------------------------------------------------------ l'arco
RIPOSO = 0.24                                                # quanto sta dietro l'impugnatura la corda non tesa


def _su(mira, tilt):
    """La direzione «in alto lungo l'arco»: perpendicolare alla freccia, coricata a destra di `tilt` gradi (90 = arco orizzontale)."""
    mira = np.asarray(mira, float) / np.linalg.norm(mira)
    lato = np.cross(np.array([0, 1.0, 0]), mira)             # la sua sinistra
    lato = lato / max(np.linalg.norm(lato), 1e-6) if np.linalg.norm(lato) > 0.15 else np.array([1.0, 0, 0])
    su = np.cross(mira, lato)
    a = np.radians(tilt)
    return su * np.cos(a) - lato * np.sin(a)


def _punta_arco(p, alto=0.0, lato=0.0, tilt=14.0, tesa=1.0, braccio=0.69, guancia=(-0.09, -0.03, 0.08), sguardo=True, gomito=(-0.55, 0.12, -0.8)):
    """L'arco puntato in una posa: la freccia va dalla guancia destra al bersaglio (`alto` = gradi verso il cielo, `lato` = gradi a sinistra), il braccio
    sinistro steso, la destra sulla corda; `tesa` 0 = corda a riposo (si incocca), 1 = alla guancia. Così la mano sta davvero sulla corda e la freccia
    passa dall'impugnatura. Rende (impugnatura, mira)."""
    a, l = np.radians(alto), np.radians(lato)
    mira = np.array([np.sin(l) * np.cos(a), np.sin(a), np.cos(l) * np.cos(a)])
    if sguardo:
        p.testa(gira=lato, avanti=-alto * 0.8)
    q, b = p.risolvi()
    gq, gp = p._mondo(q, b)
    ancora = gp[O['head']] + qv(verso(lato, -alto), np.asarray(guancia, float))
    w = ancora - gp[O['upper_arm_L']]
    k = float(w @ mira)
    d = -k + np.sqrt(max(k * k - (w @ w - braccio ** 2), 0.0))                   # fin dove arriva il braccio sinistro lungo la linea di mira
    impugna = ancora + mira * d
    su = _su(mira, tilt)
    p.mano('L', impugna, lama=su, filo=mira, da='mondo')
    corda = impugna - mira * (RIPOSO + tesa * (d - RIPOSO))
    p.mano('R', corda, dita=mira - 0.12 * su, pollice=su, gomito=gomito, da='mondo').dita('R', 'aperta')
    return impugna, mira


def _incocca(p, dove=(0.02, -0.24, 0.52), alto=-24.0, lato=0.0, tilt=-55.0, gomito=(-0.6, -0.5, -0.5)):
    """La mano destra sulla corda a riposo, l'arco abbassato davanti al petto e coricato a sinistra (la freccia poggia sul pollice, come nel tiro
    d'oriente; mentre si tende l'arco si raddrizza): `dove` = l'impugnatura, dalla spalla sinistra."""
    a, l = np.radians(alto), np.radians(lato)
    mira = np.array([np.sin(l) * np.cos(a), np.sin(a), np.cos(l) * np.cos(a)])
    su = _su(mira, tilt)
    q, b = p.risolvi()
    impugna = p._mondo(q, b)[1][O['upper_arm_L']] + np.asarray(dove, float)
    p.mano('L', impugna, lama=su, filo=mira, da='mondo')
    p.mano('R', impugna - mira * RIPOSO, dita=mira - 0.12 * su, pollice=su, gomito=gomito, da='mondo').dita('R', 'aperta')
    return impugna, mira


def _sulla_corda(m, da, a, sfuma=0.05, dopo=0.04):
    """Fra `da` e `a` (incocco e scocca) la destra sta esattamente dietro l'impugnatura, sulla linea della freccia: la corda la segue e la freccia passa
    dall'arco in ogni fotogramma, non solo nelle pose."""
    gq, gp = m.mondo()
    h, pr = O['hand_L'], PRESE[('L', 'bow')]
    imp, filo = gp[:, h] + qv(gq[:, h], pr['centro']), qv(gq[:, h], pr['filo'])
    r = m.pugno('R')
    d = np.maximum(np.sum((imp - r) * filo, 1), RIPOSO)
    w = liscio((m.t - (da - sfuma)) / sfuma) * (1.0 - liscio((m.t - a) / dopo))
    prima = m.q.copy()
    m.metti_mano('R', imp - filo * d[:, None], gq[:, O['hand_R']], None, w)
    for n in BRACCIO['R'][1:]:                               # fuori da quel tratto il braccio resta quello delle pose, torsione compresa
        k = O[n] if isinstance(n, str) else n
        m.q[:, k] = slerp(prima[:, k], m.q[:, k], np.clip(w * 3, 0, 1))
    return m.cambiato()


# ------------------------------------------------------------------ le due guardie
@gesto('guardia_arco', B, anello=True)
def guardia_arco():
    """Di profilo, piedi larghi, l'arco a mezz'altezza davanti; la destra aperta vicino al fianco, pronta a prendere una freccia."""
    p = Posa(clip('gioco:fermo', B))
    p.bacino(sinistra=0.0, su=-0.17, avanti=0.0, gira=-46, china=3).busto(gira=-62, avanti=10, piega=3).testa(gira=-6, avanti=3)
    p.mano('L', (0.24, -0.40, 0.42), lama=(0.30, 0.90, 0.32), filo=(0.25, -0.35, 0.90)).mano('R', (-0.24, -0.46, 0.06), dita=(-0.1, -0.75, 0.65), pollice=(0.5, 0.5, 0.6)).dita('R', 'morbida')
    return _vive(Posa(_piedi(p.moto(0.0), casa=B)), 2.4, molle=0.8, mani=0.8)


@gesto('guardia_pugnali', A, anello=True)
def guardia_pugnali():
    """Accucciata di tre quarti: il pugnale sinistro avanti e basso, il destro indietro, fuori dal fianco, pronto a scattare."""
    p = Posa(clip('gioco:fermo', A))
    p.bacino(sinistra=0.03, su=-0.28, avanti=0.05, gira=-30, china=8).busto(gira=-42, avanti=24, piega=8).testa(gira=-4, avanti=4)
    p.mano('L', (0.38, -0.34, 0.36), lama=(-0.30, 0.38, 0.88)).mano('R', (-0.38, -0.32, -0.22), lama=(-0.60, -0.35, 0.45))
    p.dita('L', 'unite').dita('R', 'unite')              # il pugno sull'impugnatura lo chiude il gioco (posa_arma.gd)
    return _vive(Posa(_piedi(p.moto(0.0))), 2.0)


# ------------------------------------------------------------------ attacchi normali coi pugnali
@gesto('pugnali_1', A, segni=[0.35], scia=[0.24, 0.49], libero=0.68, mano='R')
def pugnali_1():
    """Il destro sale dietro la spalla e taglia di traverso, dall'alto a destra in basso a sinistra, col passo; il sinistro para e poi si apre indietro."""
    g = guardia(A)
    carica = Posa(g).bacino(sinistra=-0.03, su=0.03, avanti=-0.09, gira=-54, china=2).busto(gira=-84, avanti=6, piega=-10)
    carica.mano('R', (-0.30, 0.36, -0.32), lama=(-0.1, 0.75, -0.65)).mano('L', (0.14, 0.02, 0.58), lama=(-0.4, 0.5, 0.75))
    colpo = Posa(g).bacino(sinistra=0.02, su=-0.08, avanti=0.21, gira=0, china=14).busto(gira=16, avanti=32, piega=10)
    colpo.mano('R', (0.12, -0.06, 0.64), lama=(0.10, 0.45, 0.88)).mano('L', (0.44, -0.16, -0.02), lama=(0.8, 0.45, 0.3))
    segue = Posa(colpo).bacino(avanti=0.03, su=-0.03, gira=14).busto(gira=52, avanti=36, piega=16)
    segue.mano('R', (0.44, -0.44, 0.22), lama=(0.85, -0.45, 0.10)).mano('L', (0.46, 0.10, -0.34), lama=(0.55, 0.65, -0.45))
    return _fai([(0.0, g), (0.21, carica, 'ferma'), (0.36, colpo), (0.48, segue, 'ferma'), (1.03, g)],
                [('R', 0.02, 0.16, 0, 0, None, 2), ('L', 0.02, 0.16, 0, 0, 4, 14), ('L', 0.20, 0.34, 0, 0.30, 6, 0), ('R', 0.22, 0.36, -0.02, -0.16, -30, 46, 0.03),
                 ('R', 0.53, 0.75, 0, 0), ('L', 0.65, 0.93, 0, 0)],
                molla=dict(da=0.48, su=0.012, busto=(2.5, 1.5, 0), mani=5, a=0.84))


@gesto('pugnali_2', A, segni=[0.31, 0.47], scia=[0.20, 0.60], libero=0.74, mano='R')
def pugnali_2():
    """Uno-due all'altezza del petto: il destro spazza da destra, il busto si riavvolge e il sinistro ripassa da sinistra."""
    g = guardia(A)
    carica = Posa(g).bacino(sinistra=-0.02, avanti=-0.07, su=-0.05, gira=-50, china=6).busto(gira=-80, avanti=14, piega=-6)
    carica.mano('R', (-0.50, 0.00, -0.34), lama=(-0.5, 0.6, -0.6)).mano('L', (-0.02, -0.10, 0.52), lama=(-0.75, 0.45, 0.45))
    uno = Posa(g).bacino(avanti=0.17, su=-0.08, gira=2, china=12).busto(gira=20, avanti=24, piega=2)
    uno.mano('R', (0.08, -0.08, 0.66), lama=(0.30, 0.45, 0.85)).mano('L', (0.52, -0.04, 0.05), lama=(0.8, 0.55, 0.2))
    volta = Posa(uno).bacino(su=0.0, avanti=0.02, gira=8).busto(gira=36, avanti=24, piega=4)
    volta.mano('R', (0.40, -0.16, 0.42), lama=(0.9, 0.25, 0.2)).mano('L', (0.60, 0.06, -0.18), lama=(0.6, 0.65, -0.5))
    due = Posa(uno).bacino(su=-0.02, avanti=0.06, gira=-16).busto(gira=-20, avanti=26, piega=-2)
    due.mano('R', (-0.12, -0.36, 0.30), lama=(-0.2, 0.2, 0.95)).mano('L', (0.00, 0.00, 0.68), lama=(-0.25, 0.45, 0.85))
    segue = Posa(due).bacino(gira=-32).busto(gira=-60, avanti=26, piega=-4)
    segue.mano('R', (-0.54, -0.16, -0.24), lama=(-0.8, 0.3, 0.1)).mano('L', (-0.34, -0.06, 0.44), lama=(-0.9, 0.35, -0.1))
    return _fai([(0.0, g), (0.18, carica, 'ferma'), (0.31, uno), (0.38, volta), (0.48, due), (0.59, segue, 'ferma'), (1.05, g)],
                [('R', 0.02, 0.14, 0, 0, None, 4), ('L', 0.18, 0.30, 0.04, 0.26, 8, 0), ('R', 0.20, 0.32, -0.02, -0.14, -28, 44, 0.03), ('R', 0.38, 0.52, -0.02, -0.14, -50, 26),
                 ('L', 0.68, 0.94, 0, 0), ('R', 0.70, 0.90, 0, 0)],
                molla=dict(da=0.59, su=0.012, busto=(-2.5, 1.5, 0), mani=5, a=0.90))


@gesto('pugnali_3', A, segni=[0.36], scia=[0.25, 0.50], libero=0.72, mano='R')
def pugnali_3():
    """Si gira col fianco raccogliendo il piede sinistro, poi le gambe si scambiano di colpo in un affondo lunghissimo (destro avanti, sinistro teso
    indietro) e la stoccata va bassa al ventre con tutto il corpo in fila dietro la lama; il pugnale sinistro resta alto alle spalle come un'ala."""
    g = guardia(A)
    carica = Posa(g).bacino(sinistra=0.02, avanti=-0.12, su=-0.07, gira=-58, china=6).busto(gira=-92, avanti=18, piega=-4)
    carica.mano('R', (-0.30, -0.24, -0.46), lama=(-0.1, 0.45, 0.9)).mano('L', (0.02, -0.16, 0.58), lama=(-0.5, 0.45, 0.75))
    colpo = Posa(g).bacino(sinistra=0.04, avanti=0.36, su=-0.08, gira=30, china=18).busto(gira=60, avanti=36, piega=8)
    colpo.mano('R', (0.06, -0.24, 0.66), lama=(0.05, 0.25, 0.97)).mano('L', (0.30, 0.18, -0.56), lama=(0.1, 0.75, -0.65))
    segue = Posa(colpo).bacino(avanti=-0.02, su=-0.03).busto(gira=60, avanti=37, piega=8)
    segue.mano('R', (0.06, -0.27, 0.65), lama=(0.10, 0.20, 0.98)).mano('L', (0.26, 0.30, -0.54), lama=(-0.1, 0.8, -0.6))
    return _fai([(0.0, g), (0.20, carica, 'ferma'), (0.36, colpo), (0.47, segue, 'ferma'), (1.05, g)],
                [('L', 0.02, 0.15, 0.00, -0.34, 14, 0), ('R', 0.02, 0.14, 0, 0, None, 4), ('R', 0.16, 0.34, 0.34, 1.36, 2, 0), ('L', 0.18, 0.34, -0.16, -1.12, 28, 56, 0.05),
                 ('L', 0.50, 0.74, 0, 0), ('R', 0.62, 0.94, 0, 0)],
                molla=dict(da=0.47, su=0.014, busto=(2, 2, 0), mani=4, a=0.80), peso=5)


# ------------------------------------------------------------------ tecniche coi pugnali
@gesto('colpo_rapido', A, segni=[0.28], scia=[0.17, 0.42], libero=0.60, mano='L')
def colpo_rapido():
    """Un passo dentro e un taglio netto di rovescio: il sinistro si carica sulla spalla destra e si apre di scatto, il corpo resta aperto a croce."""
    g = guardia(A)
    carica = Posa(g).bacino(sinistra=-0.03, avanti=-0.06, su=-0.05, gira=-50, china=10).busto(gira=-82, avanti=22, piega=-4)
    carica.mano('L', (-0.36, 0.02, 0.10), lama=(-0.55, 0.65, -0.5)).mano('R', (-0.40, -0.26, -0.28), lama=(-0.6, 0.2, 0.1))
    colpo = Posa(g).bacino(avanti=0.24, su=-0.08, gira=-8, china=12).busto(gira=-8, avanti=24, piega=2)
    colpo.mano('L', (0.14, 0.02, 0.69), lama=(-0.10, 0.45, 0.88)).mano('R', (-0.52, -0.12, -0.26), lama=(-0.75, 0.45, 0.0))
    segue = Posa(colpo).bacino(avanti=0.03, su=-0.02, gira=10).busto(gira=36, avanti=18, piega=6)
    segue.mano('L', (0.68, 0.10, 0.10), lama=(0.80, 0.50, -0.30)).mano('R', (-0.50, 0.04, -0.42), lama=(-0.65, 0.65, -0.35))
    piena = Posa(carica).bacino(avanti=-0.01, su=-0.01, gira=-53).busto(gira=-86, avanti=23, piega=-4)
    return _fai([(0.0, g), (0.145, carica), (0.19, piena, 'ferma'), (0.285, colpo), (0.39, segue, 'ferma'), (0.95, g)],
                [('R', 0.02, 0.13, 0, 0, None, 4), ('L', 0.13, 0.26, 0.02, 0.34, 8, 0), ('R', 0.17, 0.29, -0.02, -0.16, -30, 46, 0.03),
                 ('R', 0.46, 0.66, 0, 0), ('L', 0.58, 0.85, 0, 0)],
                molla=dict(da=0.39, su=0.012, busto=(2.5, -1, 0), mani=5, a=0.76), peso=5)


# La catena dei pugnali (27 dicembre): sinistro che si apre → sinistro che ripassa → destro in affondo; ognuno comincia dove quello prima è finito (`CATENE` in personaggio.gd).
@gesto('ritorno_lame', A, segni=[0.24], scia=[0.12, 0.38], libero=0.58, mano='L', catena=True)
def ritorno_lame():
    """Il sinistro è già aperto in fuori: il busto si riavvolge e lui ripassa da sinistra all'altezza della gola. È il secondo tempo di pugnali_2, senza il primo."""
    return pugnali_2().tempo([(0.35, 0.0), (0.40, 0.13), (0.475, 0.24), (0.59, 0.37), (0.75, 0.55), (1.05, 0.92)])


@gesto('affondo_ombra', A, segni=[0.27], scia=[0.15, 0.42], libero=0.66, mano='R', catena=True)
def affondo_ombra():
    """Il corpo è già voltato e carico: le gambe si scambiano e la stoccata va al ventre con tutto il peso. È pugnali_3 senza la strada per girarsi."""
    return pugnali_3().tempo([(0.13, 0.0), (0.24, 0.12), (0.36, 0.27), (0.47, 0.39), (0.72, 0.66), (1.05, 1.00)])


# Con l'arco, tre tiri diversi: basso e coricato (colpo_rapido), alla guancia, alto e aperto. La mano che scappa indietro dalla corda va già alla faretra.
@gesto('ritorno_lame__arco', B, segni=[0.33], corda=[0.16, 0.33], freccia=0.05, libero=0.64, catena=True)
def ritorno_lame_arco():
    """Tiro alla guancia, ritto: arco_1 con la freccia già in mano."""
    return arco_1().tempo([(0.10, 0.0), (0.28, 0.16), (0.42, 0.27), (0.50, 0.33), (0.605, 0.43), (0.76, 0.58), (1.35, 1.10)])


@gesto('affondo_ombra__arco', B, segni=[0.36], corda=[0.15, 0.36], freccia=0.04, libero=0.68, catena=True)
def affondo_ombra_arco():
    """Tiro largo: l'arco scende dall'alto mentre le braccia si aprono, e alla scocca la gamba dietro spinge. È il finale di prima (taglio_netto) preso da metà."""
    return taglio_netto_arco().tempo([(0.06, 0.0), (0.25, 0.15), (0.42, 0.29), (0.50, 0.36), (0.635, 0.48), (0.78, 0.63), (1.30, 1.10)])


@gesto('ventaglio', A, segni=[0.34], scia=[0.18, 0.44], libero=0.68)
def ventaglio():
    """Braccia incrociate sul petto, il corpo si chiude; poi si aprono di scatto e le lame partono a ventaglio.
    Le lame volano via a 0,24 (segno meno ARRIVO) e arrivano al segno: le mani sono già avanti quando partono."""
    g = guardia(A)
    carica = Posa(g).bacino(avanti=-0.10, su=-0.10, gira=-10, china=14).busto(gira=-6, avanti=36, piega=0).testa(avanti=10)
    carica.mano('R', (0.36, -0.04, 0.22), lama=(0.55, 0.75, -0.3)).mano('L', (-0.36, -0.10, 0.26), lama=(-0.55, 0.75, -0.3))
    colpo = Posa(g).bacino(avanti=0.14, su=0.04, gira=-4, china=2).busto(gira=0, avanti=4, piega=0)
    colpo.mano('R', (-0.40, 0.04, 0.58), lama=(-0.20, 0.60, 0.78)).mano('L', (0.40, 0.04, 0.58), lama=(0.20, 0.60, 0.78))
    segue = Posa(colpo).bacino(avanti=0.02, su=-0.02, gira=0).busto(gira=0, avanti=-4, piega=0)
    segue.mano('R', (-0.70, 0.10, 0.02), lama=(-0.85, 0.35, -0.40)).mano('L', (0.70, 0.10, 0.02), lama=(0.85, 0.35, -0.40))
    piena = Posa(carica).bacino(avanti=-0.03, su=-0.04).busto(gira=-4, avanti=40, piega=0).testa(avanti=12)
    return _fai([(0.0, g), (0.15, carica), (0.205, piena, 'ferma'), (0.30, colpo), (0.42, segue, 'ferma'), (1.0, g)],
                [('L', 0.02, 0.16, 0, -0.06, 2, 10), ('L', 0.18, 0.30, 0.03, 0.20, 6, 0), ('R', 0.16, 0.31, -0.04, 0, -40, 22),
                 ('L', 0.56, 0.84, 0, 0), ('R', 0.72, 0.92, 0, 0)],
                molla=dict(da=0.41, su=0.012, busto=(0, -2.5, 0), mani=5, a=0.82), peso=6)


@gesto('colpo_gola', A, segni=[0.22], scia=[0.13, 0.34], libero=0.52, mano='R')
def colpo_gola():
    """Stoccata alta alla gola: il destro parte dal fianco e sale dritto, il corpo si allunga; il sinistro resta davanti a coprire."""
    g = guardia(A)
    carica = Posa(g).bacino(avanti=-0.04, su=-0.06, gira=-46, china=8).busto(gira=-70, avanti=20, piega=-4)
    carica.mano('R', (-0.32, -0.26, -0.30), lama=(-0.15, 0.6, 0.75)).mano('L', (-0.04, -0.02, 0.50), lama=(-0.8, 0.5, 0.3))
    colpo = Posa(g).bacino(avanti=0.20, su=0.10, gira=8, china=4).busto(gira=36, avanti=10, piega=-6)
    colpo.mano('R', (0.10, 0.30, 0.62), lama=(0.0, 0.70, 0.72)).mano('L', (-0.10, -0.12, 0.40), lama=(-0.9, 0.4, 0.1))
    segue = Posa(colpo).bacino(avanti=-0.02, su=0.01).busto(gira=36, avanti=8, piega=-6)
    segue.mano('R', (0.10, 0.33, 0.60), lama=(0.05, 0.75, 0.65)).mano('L', (-0.12, -0.14, 0.38), lama=(-0.9, 0.4, 0.05))
    return _fai([(0.0, g), (0.10, carica, 'ferma'), (0.21, colpo), (0.31, segue, 'ferma'), (0.80, g)],
                [('L', 0.09, 0.21, 0, 0.22, 4, 0), ('R', 0.10, 0.24, 0, 0.04, -30, 40), ('R', 0.36, 0.56, 0, 0), ('L', 0.48, 0.72, 0, 0)],
                molla=dict(da=0.31, su=0.010, busto=(2, -1.5, 0), mani=4, a=0.62), peso=5)


@gesto('taglio_netto', A, segni=[0.44], scia=[0.33, 0.56], libero=0.86, mano='R', intero=0.60)
def taglio_netto():
    """Si raccoglie bassissima con le lame aperte indietro come ali, piomba in avanti con un balzo radente e le due lame si chiudono a forbice."""
    g = guardia(A)
    basso = Posa(g).bacino(su=-0.20, avanti=-0.10, gira=-22, china=24).busto(gira=-24, avanti=54, piega=0).testa(gira=-2, avanti=-2)
    _mani(basso, R=((-0.46, 0.02, -0.42), (-0.62, 0.50, -0.60)), L=((0.46, 0.02, -0.42), (0.62, 0.50, -0.60)))
    molla = Posa(basso).bacino(su=-0.03, avanti=-0.02).busto(gira=-24, avanti=58)
    aria = Posa(g).bacino(su=0.05, avanti=0.20, gira=-10, china=14).busto(gira=-8, avanti=26).testa(gira=0, avanti=2)
    _mani(aria, R=((-0.67, 0.20, 0.02), (-0.70, 0.62, -0.35)), L=((0.67, 0.20, 0.02), (0.70, 0.62, -0.35)))
    colpo = Posa(g).bacino(su=-0.12, avanti=0.42, gira=-4, china=18).busto(gira=0, avanti=36).testa(gira=0, avanti=6)
    _mani(colpo, R=((0.04, 0.06, 0.66), (0.20, 0.45, 0.87)), L=((-0.04, -0.08, 0.66), (-0.20, 0.45, 0.87)))
    segue = Posa(g).bacino(su=-0.20, avanti=0.44, gira=0, china=22).busto(gira=4, avanti=44).testa(gira=0, avanti=2)
    _mani(segue, R=((0.50, -0.02, 0.36), (0.95, 0.20, -0.05)), L=((-0.52, -0.18, 0.30), (-0.95, 0.20, -0.05)))
    m = componi([(0.0, g), (0.18, basso), (0.27, molla, 'ferma'), (0.37, aria), (0.45, colpo), (0.55, segue, 'ferma'), (1.20, g)])
    m.p[:, 1] = curva([(0.0, 0.0), (0.17, -0.19), (0.25, -0.22), (0.36, 0.03), (0.41, 0.0), (0.54, -0.20), (0.66, -0.20), (1.20, 0.0)], m.t) + m.p[0, 1]
    m = _peso(m, 5)
    _molla(m, 0.56, su=0.014, busto=(0, 2, 0), mani=5, a=0.92)
    return _gambe(m, {'R': [(0.0, None), (0.08, None), (0.17, -0.34, 0.0, -0.50, -48, 24), (0.28, -0.34, 0.0, -0.50, -44, 34), (0.37, -0.30, 0.16, -0.44, -40, 52), (0.45, -0.32, 0.0, -0.44, -34, 50),
                             (0.72, -0.32, 0.0, -0.44, -34, 50), (0.83, -0.33, 0.035, -0.47, -46, 20), (0.92, None), (1.20, None)],
                      'L': [(0.0, None), (0.27, None), (0.36, 0.27, 0.18, 0.62, 4, 10), (0.44, 0.27, 0.0, 0.84, 6, 0), (0.90, 0.27, 0.0, 0.84, 6, 0), (1.00, 0.28, 0.07, 0.58, 4, 6),
                             (1.09, None), (1.20, None)]})


@gesto('taglio_finale', A, segni=[0.46], scia=[0.34, 0.62], libero=0.90, mano='R')
def taglio_finale():
    """Le due lame si alzano sopra la testa come zanne, il corpo si inarca sulle punte; poi giù insieme in un affondo che è una linea sola
    dal tallone alle punte, e si strappano in fuori."""
    g = guardia(A)
    zanne = Posa(g).bacino(su=0.17, avanti=-0.04, gira=-10, china=-4).busto(gira=-10, avanti=-14).testa(gira=0, avanti=2)
    _mani(zanne, R=((-0.30, 0.56, -0.12), (-0.20, 0.62, -0.75)), L=((0.30, 0.56, -0.12), (0.20, 0.62, -0.75)))
    tese = Posa(zanne).bacino(su=0.02, avanti=-0.02).busto(gira=-10, avanti=-19).testa(gira=0, avanti=2)
    _mani(tese, R=((-0.27, 0.56, -0.20), (-0.15, 0.45, -0.88)), L=((0.27, 0.56, -0.20), (0.15, 0.45, -0.88)))
    colpo = Posa(g).bacino(su=-0.16, avanti=0.30, gira=-6, china=20).busto(gira=0, avanti=44).testa(gira=0, avanti=8)
    _mani(colpo, R=((-0.02, -0.12, 0.66), (0.12, 0.10, 0.98)), L=((0.02, -0.12, 0.66), (-0.12, 0.10, 0.98)))
    morde = Posa(colpo).bacino(su=-0.05, avanti=0.02).busto(gira=0, avanti=52).testa(gira=0, avanti=6)
    _mani(morde, R=((0.02, -0.34, 0.58), (0.10, -0.35, 0.93)), L=((-0.02, -0.34, 0.58), (-0.10, -0.35, 0.93)))
    strappa = Posa(colpo).bacino(su=-0.05, avanti=-0.02, gira=-4).busto(gira=-2, avanti=36).testa(gira=0, avanti=2)
    _mani(strappa, R=((-0.56, -0.24, -0.14), (-0.88, 0.10, -0.15)), L=((0.56, -0.24, -0.14), (0.88, 0.10, -0.15)))
    return _fai([(0.0, g), (0.23, zanne), (0.31, tese, 'ferma'), (0.46, colpo), (0.51, morde), (0.63, strappa, 'ferma'), (1.25, g)],
                [('R', 0.03, 0.18, 0.02, 0.04, -40, 36), ('L', 0.05, 0.20, 0, 0, 4, 28), ('L', 0.31, 0.45, 0.02, 0.48, 6, 0), ('R', 0.33, 0.47, -0.02, -0.34, -24, 54, 0.04),
                 ('R', 0.72, 0.94, 0, 0), ('L', 0.86, 1.12, 0, 0)],
                molla=dict(da=0.62, su=0.012, busto=(0, 2, 0), mani=5, a=0.96), peso=5)


@gesto('danza_lame', A, segni=[0.24, 0.54, 0.84, 1.14], scia=[0.14, 1.26], libero=1.28, mano='R', intero=1.30)
def danza_lame():
    """Quattro tagli in un respiro solo: il destro al petto, un giro su sé stessa col sinistro alla testa, il sinistro che torna alle gambe, e le due
    lame parallele che calano insieme in affondo."""
    g = guardia(A)
    c1 = Posa(g).bacino(avanti=-0.05, su=-0.01, gira=-48, china=10).busto(gira=-80, avanti=20, piega=-4)
    _mani(c1, R=((-0.52, 0.00, -0.28), (-0.62, 0.62, -0.46)), L=((-0.02, -0.08, 0.54), (-0.70, 0.50, 0.50)))
    t1 = Posa(g).bacino(avanti=0.14, su=-0.02, gira=10, china=10).busto(gira=28, avanti=20, piega=4)
    _mani(t1, R=((0.10, 0.02, 0.67), (0.25, 0.45, 0.86)), L=((0.16, -0.16, 0.42), (-0.20, 0.60, 0.75)))
    s1 = Posa(g).bacino(avanti=0.12, su=0.06, gira=66, china=6).busto(gira=98, avanti=12, piega=2)
    _mani(s1, R=((0.10, -0.06, 0.52), (0.50, 0.60, 0.62)), L=((-0.30, -0.02, 0.36), (-0.60, 0.65, 0.40)), gira=90)
    v1 = Posa(g).bacino(avanti=0.12, su=0.16, gira=165, china=2).busto(gira=190, avanti=4).testa(gira=215, avanti=0)
    _mani(v1, R=((-0.28, -0.22, 0.34), (-0.40, 0.45, 0.80)), L=((-0.32, 0.06, 0.34), (-0.55, 0.75, 0.30)), gira=185)
    v2 = Posa(g).bacino(avanti=0.12, su=0.17, gira=242, china=2).busto(gira=248, avanti=4).testa(gira=325, avanti=0)
    _mani(v2, R=((-0.42, -0.22, 0.14), (-0.75, 0.35, 0.40)), L=((0.30, 0.16, 0.50), (0.50, 0.50, 0.70)), gira=246)
    t2 = Posa(g).bacino(avanti=0.13, su=0.14, gira=302, china=2).busto(gira=304, avanti=4, piega=-3).testa(gira=352, avanti=0)
    _mani(t2, R=((-0.50, -0.14, -0.20), (-0.80, 0.35, -0.20)), L=((0.18, 0.20, 0.66), (0.15, 0.45, 0.88)))
    s2 = Posa(g).bacino(avanti=0.12, su=0.03, gira=344, china=6).busto(gira=370, avanti=10, piega=2).testa(gira=358, avanti=0)
    _mani(s2, R=((-0.40, -0.12, 0.20), (-0.60, 0.50, 0.55)), L=((0.66, 0.16, -0.02), (0.75, 0.55, -0.40)))
    c3 = Posa(g).bacino(avanti=0.10, su=-0.12, gira=360, china=16).busto(gira=394, avanti=28, piega=6).testa(gira=360, avanti=4)
    _mani(c3, R=((-0.14, -0.04, 0.48), (-0.20, 0.70, 0.68)), L=((0.58, -0.10, -0.30), (0.65, 0.40, -0.65)))
    t3 = Posa(g).bacino(avanti=0.16, su=-0.29, gira=342, china=24).busto(gira=326, avanti=52, piega=-4).testa(gira=358, avanti=4)
    _mani(t3, R=((-0.48, -0.02, 0.04), (-0.70, 0.55, 0.10)), L=((0.04, -0.50, 0.50), (-0.10, 0.05, 0.98)))
    s3 = Posa(g).bacino(avanti=0.09, su=-0.17, gira=320, china=16).busto(gira=288, avanti=26, piega=-6).testa(gira=354, avanti=2)
    _mani(s3, R=((-0.52, 0.12, -0.26), (-0.55, 0.65, -0.50)), L=((-0.38, -0.10, 0.40), (-0.92, 0.35, -0.05)))
    c4 = Posa(g).bacino(avanti=0.03, su=0.02, gira=312, china=4).busto(gira=276, avanti=0, piega=-10).testa(gira=356, avanti=0)
    _mani(c4, R=((-0.42, 0.42, -0.26), (-0.30, 0.75, -0.60)), L=((-0.34, 0.30, 0.28), (-0.50, 0.80, -0.25)))
    t4 = Posa(g).bacino(avanti=0.36, su=-0.12, gira=364, china=18).busto(gira=378, avanti=34, piega=6).testa(gira=360, avanti=4)
    _mani(t4, R=((0.06, -0.02, 0.67), (0.15, 0.45, 0.88)), L=((0.26, -0.08, 0.62), (0.35, 0.42, 0.84)))
    s4 = Posa(g).bacino(avanti=0.40, su=-0.17, gira=380, china=20).busto(gira=414, avanti=38, piega=10).testa(gira=362, avanti=4)
    _mani(s4, R=((0.48, -0.32, 0.26), (0.92, -0.15, 0.20)), L=((0.60, -0.22, -0.18), (0.80, 0.10, -0.55)))
    m = componi([(0.0, g), (0.13, c1, 'ferma'), (0.24, t1), (0.32, s1), (0.42, v1), (0.485, v2), (0.545, t2), (0.63, s2), (0.72, c3, 'ferma'), (0.85, t3), (0.93, s3), (1.02, c4, 'ferma'),
                 (1.155, t4), (1.26, s4, 'ferma'), (1.60, g)], 0.7)
    m = _peso(m, 5)
    _molla(m, 1.25, su=0.012, busto=(2, 2, 0), mani=5, a=1.42)
    giu = (-0.14, 0.17, -0.10, -20, 44)
    return _gambe_giro(m, {
        'R': ([(0.0, -0.33, 0.0, -0.49, -52, 14), (0.12, -0.33, 0.0, -0.49, -52, 12), (0.18, -0.33, 0.04, -0.48, -42, 26), (0.24, -0.33, 0.0, -0.47, -34, 38), (0.29, -0.33, 0.04, -0.46, -20, 44), (0.52, -0.34, 0.06, -0.42, 312, 30), (0.61, -0.34, 0.0, -0.42, 312, 10),
               (0.73, -0.34, 0.0, -0.42, 318, 26), (0.88, -0.34, 0.0, -0.42, 306, 16), (1.03, -0.34, 0.0, -0.42, 306, 18), (1.14, -0.34, 0.015, -0.60, 330, 48), (1.28, -0.34, 0.0, -0.62, 330, 48), (1.37, -0.33, 0.04, -0.54, 318, 26),
               (1.45, -0.33, 0.0, -0.49, 308, 14), (1.60, -0.33, 0.0, -0.49, 308, 14)],
              [(0.0, *giu), (1.6, *giu)], [(0.0, 0), (0.28, 0), (0.38, 1), (0.50, 1), (0.60, 0), (1.6, 0)]),
        'L': ([(0.0, 0.28, 0.0, 0.36, 4, 0), (0.12, 0.28, 0.0, 0.36, 4, 6), (0.18, 0.28, 0.06, 0.48, 8, 0), (0.235, 0.28, 0.0, 0.56, 16, 0), (0.27, 0.28, 0.0, 0.56, 18, 6), (0.32, 0.28, 0.045, 0.56, 50, 34), (0.36, 0.28, 0.06, 0.56, 80, 42), (0.56, 0.28, 0.08, 0.50, 362, 10),
               (0.65, 0.28, 0.0, 0.50, 366, 0), (1.03, 0.28, 0.0, 0.50, 366, 0), (1.08, 0.28, 0.08, 0.66, 366, 0), (1.14, 0.28, 0.0, 0.82, 366, 0), (1.34, 0.28, 0.0, 0.82, 366, 0), (1.44, 0.28, 0.07, 0.56, 364, 4),
               (1.54, 0.28, 0.0, 0.36, 364, 0), (1.60, 0.28, 0.0, 0.36, 364, 0)],
              [(0.0, 0.12, 0.15, 0.08, 8, 34), (1.6, 0.12, 0.15, 0.08, 8, 34)], [(0.0, 0), (0.31, 0), (0.41, 1), (0.51, 1), (0.63, 0), (1.6, 0)])})


def _pugni(p):
    """Dove sono adesso i due pugni di una posa (metri, nel mondo): serve a lasciare le lame piantate mentre il corpo si muove."""
    q, b = p.risolvi()
    gq, gp = p._mondo(q, b)
    return {s: gp[O['hand_' + s]] + qv(gq[O['hand_' + s]], PRESE[(s, p.arma)]['centro']) for s in 'LR'}


@gesto('mille_ombre', A, segni=[0.34, 0.56, 0.78], scia=[0.22, 1.36], libero=1.42, mano='R', intero=1.36)
def mille_ombre():
    """Tre affondi: alto col destro, bassissimo col sinistro, e le due lame insieme nel petto. Restano piantate, il corpo tira indietro… e le strappa via
    di colpo, le braccia spalancate."""
    g = guardia(A)
    c1 = Posa(g).bacino(avanti=-0.12, su=-0.06, gira=-56, china=12).busto(gira=-92, avanti=22, piega=-4)
    _mani(c1, R=((-0.32, -0.04, -0.46), (-0.15, 0.55, 0.82)), L=((0.02, -0.04, 0.58), (-0.50, 0.50, 0.70)))
    a1 = Posa(g).bacino(avanti=0.28, su=-0.04, gira=18, china=10).busto(gira=54, avanti=18, piega=-2)
    _mani(a1, R=((0.04, 0.14, 0.69), (0.02, 0.48, 0.88)), L=((0.42, -0.10, -0.40), (0.55, 0.50, -0.65)))
    m1 = Posa(g).bacino(avanti=0.24, su=-0.16, gira=2, china=16).busto(gira=14, avanti=30, piega=0)
    _mani(m1, R=((-0.20, 0.02, 0.44), (-0.35, 0.70, 0.62)), L=((0.44, -0.34, -0.16), (0.25, 0.30, 0.90)))
    a2 = Posa(g).bacino(avanti=0.40, su=-0.26, gira=-54, china=16, piega=4).busto(gira=-84, avanti=34, piega=6)
    _mani(a2, R=((-0.34, 0.26, -0.48), (-0.35, 0.80, -0.50)), L=((-0.02, -0.28, 0.66), (0.0, 0.22, 0.97)))
    m2 = Posa(g).bacino(avanti=0.34, su=-0.04, gira=-24, china=8).busto(gira=-30, avanti=12, piega=0)
    _mani(m2, R=((-0.48, 0.12, -0.12), (-0.25, 0.80, 0.55)), L=((0.36, 0.06, 0.06), (0.25, 0.80, 0.55)))
    a3 = Posa(g).bacino(avanti=0.44, su=-0.20, gira=-6, china=18).busto(gira=-2, avanti=34, piega=0).testa(gira=0, avanti=6)
    _mani(a3, R=((0.12, 0.02, 0.60), (0.02, 0.42, 0.90)), L=((-0.10, -0.06, 0.60), (-0.02, 0.42, 0.90)))
    pianta = _pugni(a3)
    k1 = Posa(g).bacino(avanti=0.36, su=-0.22, gira=-6, china=22).busto(gira=-2, avanti=40, piega=0).testa(gira=0, avanti=4)
    k2 = Posa(g).bacino(avanti=0.26, su=-0.25, gira=-6, china=24).busto(gira=-2, avanti=47, piega=0).testa(gira=0, avanti=0)
    for k, dx in ((k1, 0.0), (k2, 0.03)):
        for s, v in (('R', -1), ('L', 1)):
            k.mano(s, pianta[s] + np.array([v * dx, -0.03, -0.02]), lama=(v * dx * 4, 0.42, 0.90), da='mondo')
    esce = Posa(g).bacino(avanti=0.17, su=-0.14, gira=-4, china=14).busto(gira=0, avanti=24).testa(gira=0, avanti=2)
    _mani(esce, R=((-0.40, -0.02, 0.54), (-0.42, 0.52, 0.74)), L=((0.40, -0.02, 0.54), (0.42, 0.52, 0.74)))
    via = Posa(g).bacino(avanti=0.02, su=0.02, gira=-6, china=0).busto(gira=-4, avanti=-6).testa(gira=0, avanti=4)
    _mani(via, R=((-0.70, 0.14, 0.02), (-0.80, 0.50, -0.30)), L=((0.70, 0.14, 0.02), (0.80, 0.50, -0.30)))
    ali = Posa(g).bacino(avanti=0.0, su=-0.06, gira=-8, china=8).busto(gira=-6, avanti=8).testa(gira=0, avanti=2)
    _mani(ali, R=((-0.58, 0.04, -0.42), (-0.72, 0.30, -0.62)), L=((0.58, 0.04, -0.42), (0.72, 0.30, -0.62)))
    return _fai([(0.0, g), (0.19, c1, 'ferma'), (0.34, a1), (0.45, m1), (0.565, a2, 'ferma'), (0.68, m2), (0.785, a3, 'ferma'), (0.95, k1), (1.07, k2, 'ferma'), (1.145, esce), (1.215, via), (1.32, ali, 'ferma'), (1.80, g)],
                [('L', 0.19, 0.33, 0.0, 0.32, 6, 0), ('R', 0.20, 0.33, 0.0, -0.18, -28, 50, 0.03), ('R', 0.42, 0.56, -0.10, 0.02, -74, 4), ('L', 0.64, 0.775, 0.02, 0.62, 2, 0),
                 ('R', 0.62, 0.78, -0.04, -0.20, -26, 54, 0.04), ('R', 0.86, 1.04, -0.08, -0.10, -46, 24), ('L', 1.10, 1.26, 0.0, 0.26, 4, 0), ('R', 1.12, 1.26, 0.0, 0.0, -52, 14), ('L', 1.46, 1.70, 0, 0)],
                molla=[dict(da=0.785, su=0.010, busto=(1.5, 2, 0), mani=0, a=0.98), dict(da=1.32, su=0.012, busto=(0, -2, 0), mani=5, a=1.55)], peso=5)


@gesto('passo_ombra', A, segni=[0.24], scia=[0.13, 0.36], libero=0.52, mano='R', intero=0.42)
def passo_ombra():
    """Ricompare acquattata col pugnale al fianco; sale di scatto col passo e la lama va dal ginocchio destro fin sopra la spalla sinistra del nemico."""
    g = guardia(A)
    basso = Posa(g).bacino(su=-0.13, avanti=-0.01, gira=-40, china=18).busto(gira=-62, avanti=42, piega=-8).testa(gira=0, avanti=0)
    _mani(basso, R=((-0.40, -0.42, -0.20), (-0.45, 0.15, 0.40)), L=((0.18, -0.26, 0.52), (-0.35, 0.45, 0.80)))
    sale = Posa(g).bacino(su=0.10, avanti=0.20, gira=6, china=2).busto(gira=22, avanti=8, piega=8).testa(gira=0, avanti=-2)
    _mani(sale, R=((0.06, 0.24, 0.64), (0.10, 0.72, 0.68)), L=((0.54, -0.24, 0.02), (0.80, 0.20, 0.25)))
    alto = Posa(sale).bacino(su=0.07, avanti=0.02, gira=16, china=-4).busto(gira=50, avanti=-6, piega=12).testa(gira=0, avanti=-4)
    _mani(alto, R=((0.30, 0.58, 0.20), (0.62, 0.70, -0.25)), L=((0.46, -0.32, -0.34), (0.55, 0.20, -0.70)))
    return _fai([(0.0, g), (0.11, basso, 'ferma'), (0.24, sale), (0.34, alto, 'ferma'), (0.85, g)],
                [('R', 0.0, 0.10, 0, 0, None, 24), ('L', 0.10, 0.23, 0, 0.22, 6, 0), ('R', 0.13, 0.28, 0.02, 0.06, -28, 46), ('L', 0.46, 0.70, 0, 0), ('R', 0.58, 0.80, 0, 0)],
                molla=dict(da=0.34, su=0.010, busto=(2, -1.5, 0), mani=5, a=0.66), peso=4)


@gesto('velo_ombra', A, segni=[0.45], scia=[0.29, 0.52], libero=0.76)
def velo_ombra():
    """Le lame si incrociano davanti al volto, il corpo si chiude dietro di loro; poi si aprono basse e larghe, e l'ombra esce dal petto."""
    g = guardia(A)
    chiude = Posa(g).bacino(su=-0.10, avanti=-0.06, gira=-12, china=12).busto(gira=-8, avanti=26).testa(gira=0, avanti=16)
    _mani(chiude, R=((0.30, 0.10, 0.34), (0.50, 0.85, 0.0)), L=((-0.32, 0.04, 0.38), (-0.50, 0.85, 0.0)))
    stretta = Posa(chiude).bacino(su=-0.03, avanti=-0.01).busto(gira=-6, avanti=30).testa(gira=0, avanti=20)
    _mani(stretta, R=((0.32, 0.12, 0.30), (0.55, 0.82, -0.1)), L=((-0.34, 0.06, 0.34), (-0.55, 0.82, -0.1)))
    apre = Posa(g).bacino(su=0.08, avanti=0.06, gira=-4, china=0).busto(gira=-2, avanti=-6).testa(gira=0, avanti=-4)
    _mani(apre, R=((-0.54, -0.22, 0.20), (-0.70, 0.25, 0.65)), L=((0.54, -0.22, 0.20), (0.70, 0.25, 0.65)))
    tiene = Posa(apre).bacino(su=-0.03, avanti=0.01, gira=-2).busto(gira=0, avanti=-10).testa(gira=0, avanti=-6)
    _mani(tiene, R=((-0.56, -0.38, -0.10), (-0.85, -0.35, 0.25)), L=((0.56, -0.38, -0.10), (0.85, -0.35, 0.25)))
    return _fai([(0.0, g), (0.19, chiude), (0.29, stretta, 'ferma'), (0.42, apre), (0.54, tiene, 'ferma'), (1.10, g)],
                [('R', 0.04, 0.20, 0.06, 0.06, -44, 10), ('L', 0.28, 0.42, 0.06, 0.06, 14, 0), ('R', 0.30, 0.46, -0.08, 0.04, -46, 6), ('L', 0.70, 0.88, 0, 0), ('R', 0.82, 1.02, 0, 0)],
                molla=dict(da=0.54, su=0.010, busto=(0, -2, 0), mani=5, a=0.86))


@gesto('eclissi', A, segni=[0.35], libero=1.05, intero=1.0)
def eclissi():
    """Si chiude su sé stessa fino a terra, le lame ripiegate sulle spalle; trattiene, e si spalanca verso il cielo tutta tesa."""
    g = guardia(A)
    chiude = Posa(g).bacino(su=-0.32, avanti=-0.02, gira=-8, china=30).busto(gira=-6, avanti=66).testa(gira=0, avanti=62)
    _mani(chiude, R=((0.36, -0.14, 0.24), (0.86, 0.30, -0.40)), L=((-0.38, -0.20, 0.28), (-0.86, 0.30, -0.40)))
    stretta = Posa(chiude).bacino(su=-0.05, avanti=0.0).busto(gira=-4, avanti=72).testa(gira=0, avanti=70)
    _mani(stretta, R=((0.40, -0.14, 0.18), (0.88, 0.22, -0.42)), L=((-0.42, -0.20, 0.22), (-0.88, 0.22, -0.42)))
    apre = Posa(g).bacino(su=0.17, avanti=0.04, gira=-2, china=-8).busto(gira=0, avanti=-20).testa(gira=0, avanti=-26)
    _mani(apre, R=((-0.50, 0.44, 0.06), (-0.55, 0.80, -0.10)), L=((0.50, 0.44, 0.06), (0.55, 0.80, -0.10)))
    tiene = Posa(apre).bacino(su=0.03, avanti=0.0).busto(gira=0, avanti=-25).testa(gira=0, avanti=-32)
    _mani(tiene, R=((-0.56, 0.42, -0.08), (-0.70, 0.65, -0.30)), L=((0.56, 0.42, -0.08), (0.70, 0.65, -0.30)))
    m = _fai([(0.0, g), (0.31, chiude), (0.46, stretta, 'ferma'), (0.63, apre), (0.78, tiene, 'ferma'), (0.96, Posa(tiene).bacino(su=-0.01), 'ferma'), (1.50, g)],
             [('R', 0.06, 0.26, 0.04, 0.10, -46, 30), ('L', 0.10, 0.28, 0.02, -0.06, 10, 14), ('L', 0.48, 0.62, 0.10, -0.04, 22, 6), ('R', 0.49, 0.64, -0.12, 0.12, -40, 22),
              ('R', 1.04, 1.24, 0, 0), ('L', 1.18, 1.38, 0, 0)],
             molla=dict(da=0.70, su=0.010, busto=(0, -2.5, 0), mani=6, a=1.02), peso=4)
    return m


# ------------------------------------------------------------------ l'arco: colpi
@gesto('arco_1', B, segni=[0.50], corda=[0.28, 0.50], freccia=0.14, libero=0.92)
def arco_1():
    """La destra prende la freccia dietro la spalla, incocca, tende alla guancia; scocca, la mano scappa indietro e l'arco rincula."""
    g = guardia(B)
    prende = Posa(g).bacino(su=0.02, avanti=-0.03, gira=-54, china=0).busto(gira=-76, avanti=2, piega=4)
    prende.mano('R', (-0.10, 0.16, -0.24), dita=(0.35, 0.45, -0.55), pollice=(-0.2, 0.75, 0.3)).dita('R', 'morbida')
    prende.mano('L', (0.16, -0.30, 0.52), lama=(0.45, 0.82, 0.35))
    incocca = Posa(g).bacino(su=0.0, avanti=0.02, gira=-58, china=3).busto(gira=-78, avanti=8, piega=2)
    _incocca(incocca)
    tesa = Posa(g).bacino(su=0.03, avanti=0.02, gira=-64, china=-2).busto(gira=-88, avanti=0, piega=-2)
    _punta_arco(tesa, tilt=-8, braccio=0.71)
    mira_ = Posa(tesa).busto(gira=-91, avanti=-1, piega=-2)
    _punta_arco(mira_, tilt=-10, braccio=0.715)
    via = Posa(tesa).busto(gira=-95, avanti=-2, piega=-2)
    imp, mira = _punta_arco(via, tilt=0, braccio=0.71)
    via.mano('R', (-0.34, 0.04, -0.58), dita=(-0.45, 0.2, -0.85), pollice=(0, 1, 0)).dita('R', 'aperta')
    dopo = Posa(via).busto(gira=-90, avanti=0)
    dopo.mano('R', (-0.36, -0.02, -0.56), dita=(-0.45, 0.0, -0.85), pollice=(0, 1, 0)).mano('L', imp + np.array([0, -0.06, 0.0]), lama=_su((0, -0.1, 1), 6), filo=(0, -0.1, 1), da='mondo')
    m = _fai([(0.0, g), (0.15, prende, 'ferma'), (0.28, incocca, 'ferma'), (0.42, tesa), (0.50, mira_, 'ferma'), (0.605, via, 'ferma'), (0.76, dopo), (1.35, g)],
             [('R', 0.05, 0.22, -0.02, -0.06, -84, 0), ('L', 0.20, 0.38, 0, 0.08, -10, 0), ('L', 0.92, 1.18, 0, 0), ('R', 1.06, 1.28, 0, 0)],
             molla=dict(da=0.605, su=0.008, busto=(-1.5, -1, 0), a=1.0), casa=B)
    return _sulla_corda(m, 0.28, 0.50)


@gesto('colpo_rapido__arco', B, segni=[0.34], corda=[0.19, 0.34], freccia=0.08, libero=0.64)
def colpo_rapido_arco():
    """Tiro breve, basso, con l'arco coricato: la freccia viene dal fianco, mezza tensione al petto, via."""
    g = guardia(B)
    prende = Posa(g).bacino(su=-0.04, avanti=-0.04, gira=-52, china=4).busto(gira=-74, avanti=12, piega=-4)
    prende.mano('R', (-0.16, -0.46, -0.24), dita=(0.1, -0.8, -0.4), pollice=(-0.3, -0.2, 0.9)).mano('L', (0.14, -0.30, 0.52), lama=(0.62, 0.70, 0.35))
    incocca = Posa(g).bacino(su=-0.07, avanti=0.0, gira=-54, china=6).busto(gira=-74, avanti=14, piega=-8)
    _incocca(incocca, dove=(0.02, -0.20, 0.56), alto=-16, tilt=-66)
    tesa = Posa(g).bacino(su=-0.09, avanti=0.06, gira=-60, china=5, piega=3).busto(gira=-84, avanti=16, piega=6)
    _punta_arco(tesa, tilt=-56, tesa=0.95, braccio=0.70, guancia=(-0.12, -0.12, 0.05))
    via = Posa(tesa).bacino(avanti=0.02).busto(gira=-92, avanti=14, piega=4)
    imp, mira = _punta_arco(via, tilt=-46, braccio=0.70, guancia=(-0.12, -0.12, 0.05))
    via.mano('R', (-0.36, -0.16, -0.54), dita=(-0.5, -0.2, -0.8), pollice=(-0.2, 1, 0)).dita('R', 'aperta')
    return _sulla_corda(_fai([(0.0, g), (0.08, prende), (0.18, incocca), (0.33, tesa, 'ferma'), (0.44, via, 'ferma'), (1.0, g)],
                             [('L', 0.10, 0.26, 0.02, 0.20, -8, 0), ('R', 0.20, 0.34, 0, 0, -78, 12), ('L', 0.54, 0.80, 0, 0), ('R', 0.76, 0.94, 0, 0)],
                             molla=dict(da=0.42, su=0.010, busto=(-2, -1, 0), a=0.72), casa=B), 0.19, 0.34)


@gesto('ventaglio__arco', B, segni=[0.38], corda=[0.21, 0.38], freccia=0.09, libero=0.72)
def ventaglio_arco():
    """L'arco disteso, orizzontale davanti al petto: la tensione tira i gomiti in fuori, poi le braccia si aprono e il fascio parte a ventaglio."""
    g = guardia(B)
    prende = Posa(g).bacino(su=-0.05, avanti=-0.05, gira=-46, china=5).busto(gira=-60, avanti=14, piega=0)
    prende.mano('R', (-0.18, -0.46, -0.22), dita=(0.1, -0.8, -0.4), pollice=(-0.3, -0.2, 0.9)).mano('L', (0.10, -0.26, 0.52), lama=(0.80, 0.50, 0.30))
    incocca = Posa(g).bacino(su=-0.10, avanti=-0.03, gira=-40, china=8).busto(gira=-50, avanti=20, piega=0)
    _incocca(incocca, dove=(0.0, -0.16, 0.56), alto=-10, tilt=-86, gomito=(-0.9, 0.1, -0.4))
    tesa = Posa(g).bacino(su=-0.12, avanti=0.02, gira=-42, china=6).busto(gira=-62, avanti=12, piega=0)
    _punta_arco(tesa, tilt=-90, braccio=0.70, guancia=(-0.16, -0.20, 0.06), gomito=(-0.95, 0.05, -0.5))
    via = Posa(tesa).bacino(avanti=0.06, su=0.03, gira=-36).busto(gira=-58, avanti=4, piega=0)
    imp, mira = _punta_arco(via, tilt=-94, guancia=(-0.16, -0.16, 0.06))
    via.mano('L', imp + np.array([0.18, 0.02, -0.03]), lama=(0.95, 0.10, -0.25), filo=(0.25, 0.05, 0.97), da='mondo')
    via.mano('R', (-0.62, 0.04, -0.30), dita=(-0.9, 0.15, -0.4), pollice=(0.1, 1, 0.1)).dita('R', 'aperta')
    return _sulla_corda(_fai([(0.0, g), (0.10, prende), (0.21, incocca), (0.37, tesa, 'ferma'), (0.49, via, 'ferma'), (1.05, g)],
                             [('R', 0.06, 0.22, -0.10, -0.04, -66, 0), ('L', 0.22, 0.36, 0.08, 0.16, 0, 0), ('L', 0.60, 0.86, 0, 0), ('R', 0.80, 0.98, 0, 0)],
                             molla=dict(da=0.47, su=0.010, busto=(-1.5, -2, 0), a=0.78), casa=B), 0.21, 0.38)


@gesto('taglio_netto__arco', B, segni=[0.50], corda=[0.25, 0.50], freccia=0.10, libero=0.92)
def taglio_netto_arco():
    """Tensione lunga: il corpo si alza e l'arco sale coricato sopra la testa, poi scende mentre le braccia si aprono e il peso affonda sulla gamba
    dietro, il petto inarcato; alla scocca quella gamba spinge, tutto va avanti e le braccia si spalancano."""
    g = guardia(B)
    prende = Posa(g).bacino(su=0.06, avanti=-0.02, gira=-52, china=-2).busto(gira=-74, avanti=-2, piega=2)
    prende.mano('R', (-0.10, 0.18, -0.22), dita=(0.35, 0.45, -0.55), pollice=(-0.2, 0.75, 0.3)).dita('R', 'morbida')
    prende.mano('L', (0.18, -0.08, 0.57), lama=(0.24, 0.95, 0.14))
    alza = Posa(g).bacino(su=0.11, avanti=0.0, gira=-60, china=-3).busto(gira=-80, avanti=-8, piega=-6)
    _punta_arco(alza, alto=33, tilt=-56, tesa=0.0, braccio=0.70, gomito=(-0.9, 0.2, -0.3))
    tesa = Posa(g).bacino(sinistra=-0.05, su=-0.19, avanti=-0.16, gira=-70, china=-4, piega=-6).busto(gira=-96, avanti=-9, piega=-13)
    _punta_arco(tesa, alto=4, tilt=-18, braccio=0.71, guancia=(-0.09, 0.0, 0.02))
    piena = Posa(tesa).bacino(sinistra=-0.02, su=-0.03, avanti=-0.02).busto(gira=-100, avanti=-13, piega=-16)
    _punta_arco(piena, alto=4, tilt=-16, braccio=0.715, guancia=(-0.10, 0.0, -0.02))
    via = Posa(g).bacino(su=-0.08, avanti=0.17, gira=-58, china=4, piega=6).busto(gira=-78, avanti=8, piega=8)
    imp, mira = _punta_arco(via, alto=2, tilt=-4, braccio=0.71)
    via.mano('R', (-0.62, 0.04, -0.32), dita=(-0.85, 0.15, -0.5), pollice=(0.1, 0.95, 0.2)).dita('R', 'aperta')
    return _sulla_corda(_fai([(0.0, g), (0.10, prende), (0.25, alza), (0.42, tesa), (0.50, piena, 'ferma'), (0.635, via, 'ferma'), (0.78, Posa(via).bacino(avanti=-0.02, su=0.01)), (1.30, g)],
                             [('R', 0.14, 0.34, -0.02, -0.26, -88, 0), ('L', 0.10, 0.36, 0, 0.12, -10, 0, 0.10), ('R', 0.49, 0.63, 0, -0.18, -66, 40),
                              ('L', 0.88, 1.12, 0, 0), ('R', 1.00, 1.25, 0, 0)],
                             molla=dict(da=0.64, su=0.010, busto=(-1.5, 1.5, 0), a=1.0), casa=B, peso=5), 0.25, 0.50)


@gesto('colpo_gola__arco', B, segni=[0.28], corda=[0.15, 0.28], freccia=0.05, libero=0.56)
def colpo_gola_arco():
    """Tiro alto di scatto: mezzo passo, il corpo si alza sulle punte e la freccia parte quasi senza mirare, dritta alla gola."""
    g = guardia(B)
    prende = Posa(g).bacino(su=-0.03, avanti=0.0, gira=-52, china=3).busto(gira=-72, avanti=8, piega=2)
    prende.mano('R', (-0.10, -0.20, 0.10), dita=(0.1, 0.1, 0.9), pollice=(0.1, 0.7, 0.6)).mano('L', (0.14, -0.16, 0.57), lama=(0.38, 0.90, 0.20))
    incocca = Posa(g).bacino(su=0.0, avanti=0.04, gira=-56, china=2).busto(gira=-76, avanti=6, piega=0)
    _incocca(incocca, dove=(0.02, 0.0, 0.62), alto=2, tilt=-36)
    tesa = Posa(g).bacino(su=0.13, avanti=0.12, gira=-58, china=-2).busto(gira=-82, avanti=-4, piega=-2)
    _punta_arco(tesa, alto=13, tilt=-10, tesa=0.95, braccio=0.72, guancia=(-0.09, 0.02, 0.06))
    via = Posa(tesa).bacino(su=0.01, avanti=0.01).busto(gira=-88, avanti=-6, piega=-2)
    imp, mira = _punta_arco(via, alto=16, tilt=-6, braccio=0.72, guancia=(-0.09, 0.02, 0.06))
    via.mano('R', (-0.30, 0.24, -0.52), dita=(-0.4, 0.6, -0.6), pollice=(0.2, 0.7, 0.6)).dita('R', 'aperta')
    return _sulla_corda(_fai([(0.0, g), (0.06, prende), (0.145, incocca), (0.275, tesa, 'ferma'), (0.38, via, 'ferma'), (0.85, g)],
                             [('L', 0.05, 0.19, 0, 0.18, -6, 0), ('R', 0.12, 0.27, 0.02, 0.10, -66, 36), ('R', 0.42, 0.62, 0, 0), ('L', 0.54, 0.78, 0, 0)],
                             molla=dict(da=0.38, su=0.008, busto=(-2, -1, 0), a=0.64), casa=B), 0.15, 0.28)


@gesto('freccia_perforante', B, segni=[0.50], corda=[0.23, 0.50], freccia=0.09, libero=0.92)
def freccia_perforante():
    """Affondo bassissimo: la gamba davanti si piega a fondo, quella dietro si stende, l'arco si corica e il corpo fa una riga sola dal tallone alla freccia."""
    g = guardia(B)
    prende = Posa(g).bacino(su=0.0, avanti=-0.05, gira=-54, china=2).busto(gira=-76, avanti=6, piega=2)
    prende.mano('R', (-0.10, 0.14, -0.24), dita=(0.35, 0.45, -0.55), pollice=(-0.2, 0.75, 0.3)).dita('R', 'morbida')
    prende.mano('L', (0.14, -0.30, 0.52), lama=(0.45, 0.82, 0.35))
    incocca = Posa(g).bacino(su=-0.12, avanti=0.02, gira=-60, china=6).busto(gira=-80, avanti=14, piega=-2)
    _incocca(incocca, dove=(0.02, -0.14, 0.57), alto=-12, tilt=-50)
    tesa = Posa(g).bacino(su=-0.34, avanti=0.10, gira=-72, china=2, piega=10).busto(gira=-94, avanti=6, piega=12)
    _punta_arco(tesa, alto=3, tilt=34, braccio=0.70, guancia=(-0.09, 0.0, 0.03))
    piena = Posa(tesa).bacino(su=-0.03, avanti=-0.03).busto(gira=-98, avanti=5, piega=10)
    _punta_arco(piena, alto=3, tilt=34, braccio=0.71, guancia=(-0.10, 0.0, -0.01))
    via = Posa(tesa).bacino(su=-0.01, avanti=0.07).busto(gira=-100, avanti=6, piega=22)
    imp, mira = _punta_arco(via, alto=2, tilt=44, braccio=0.70)
    via.mano('R', (-0.22, 0.26, -0.60), dita=(-0.25, 0.5, -0.8), pollice=(0.1, 0.9, 0.4)).dita('R', 'aperta')
    return _sulla_corda(_fai([(0.0, g), (0.11, prende), (0.23, incocca), (0.39, tesa), (0.50, piena, 'ferma'), (0.615, via, 'ferma'), (0.74, Posa(via).bacino(avanti=-0.01, su=0.01)), (1.30, g)],
                             [('R', 0.12, 0.30, -0.04, -0.34, -82, 24), ('L', 0.22, 0.38, 0.04, 0.26, -6, 0), ('R', 0.76, 1.00, 0, 0), ('L', 0.94, 1.18, 0, 0)],
                             molla=dict(da=0.60, su=0.010, busto=(-1.5, 1.5, 0), a=1.0), casa=B), 0.23, 0.50)


@gesto('pioggia_frecce', B, segni=[0.88], corda=[0.21, 0.42], freccia=0.08, libero=0.98)
def pioggia_frecce():
    """Il corpo si inarca e l'arco mira al cielo; la salva sale, la mano resta alta e poi cala di colpo: è lei che fa cadere la pioggia."""
    g = guardia(B)
    prende = Posa(g).bacino(su=-0.02, avanti=-0.03, gira=-52, china=3).busto(gira=-72, avanti=8, piega=4)
    prende.mano('R', (-0.10, 0.14, -0.24), dita=(0.35, 0.45, -0.55), pollice=(-0.2, 0.75, 0.3)).dita('R', 'morbida')
    prende.mano('L', (0.16, -0.24, 0.54), lama=(0.42, 0.84, 0.32))
    incocca = Posa(g).bacino(su=-0.04, avanti=-0.02, gira=-58, china=2).busto(gira=-78, avanti=2, piega=2)
    _incocca(incocca, dove=(0.04, 0.02, 0.60), alto=16, tilt=-40)
    tesa = Posa(g).bacino(su=-0.02, avanti=0.02, gira=-68, china=0, piega=-14).busto(gira=-90, avanti=-4, piega=-40)
    _punta_arco(tesa, alto=62, tilt=-34, braccio=0.72, guancia=(-0.09, 0.02, 0.05))
    via = Posa(tesa).bacino(su=0.03).busto(gira=-94, avanti=-6, piega=-42)
    imp, mira = _punta_arco(via, alto=64, tilt=-26, braccio=0.72, guancia=(-0.09, 0.02, 0.05))
    via.mano('R', (-0.44, 0.34, -0.36), dita=(-0.6, 0.7, -0.4), pollice=(0.3, 0.5, 0.8)).dita('R', 'aperta')
    alta = Posa(g).bacino(su=0.05, avanti=-0.02, gira=-46, china=-4, piega=-4).busto(gira=-56, avanti=-12, piega=-14).testa(gira=-4, avanti=-34)
    alta.mano('R', (-0.10, 0.68, 0.04), dita=(0.0, 0.95, 0.2), pollice=(0.6, 0.0, -0.7)).dita('R', 'aperta')
    alta.mano('L', (0.34, 0.10, 0.56), lama=(0.30, 0.90, -0.1), filo=(0.2, 0.05, 0.97))
    cala = Posa(g).bacino(su=-0.12, avanti=0.12, gira=-20, china=10).busto(gira=-8, avanti=24, piega=4).testa(gira=0, avanti=4)
    cala.mano('R', (0.06, -0.10, 0.66), dita=(0.05, -0.35, 0.93), pollice=(0.9, 0.3, 0.0)).dita('R', 'unite')
    cala.mano('L', (0.52, -0.30, -0.10), lama=(0.25, 0.80, 0.5), filo=(0.75, -0.45, 0.4))
    m = _fai([(0.0, g), (0.09, prende), (0.21, incocca), (0.36, tesa), (0.42, Posa(tesa), 'ferma'), (0.52, via, 'ferma'), (0.72, alta, 'ferma'), (0.86, cala, 'ferma'), (0.95, Posa(cala).bacino(su=-0.01)), (1.40, g)],
             [('R', 0.08, 0.28, -0.06, -0.10, -84, 0), ('L', 0.72, 0.86, 0.06, 0.18, 0, 0), ('R', 0.70, 0.88, 0, 0, -50, 30), ('R', 0.98, 1.18, 0, 0), ('L', 1.12, 1.34, 0, 0)],
             molla=dict(da=0.87, su=0.010, busto=(1.5, 1.5, 0), a=1.12), casa=B)
    return _sulla_corda(m, 0.21, 0.42, sfuma=0.07)


@gesto('richiamo', B, segni=[0.40], libero=0.84, mano='R')
def richiamo():
    """Il Richiamo: l'arco giù di fianco, la mano destra si allunga aperta davanti come a prendere un filo che nessuno vede, lo stringe, e lo strappa al petto
    voltandosi tutto: di lì tornano le frecce."""
    g = guardia(B)
    cerca = Posa(g).bacino(su=-0.05, avanti=0.08, gira=6, china=6).busto(gira=22, avanti=12, piega=0).testa(gira=0, avanti=2)
    cerca.mano('R', (-0.04, 0.10, 0.71), dita=(0.0, 0.2, 0.98), pollice=(0.6, 0.7, 0.0)).dita('R', 'aperta')
    cerca.mano('L', (0.46, -0.44, 0.02), lama=(0.30, 0.80, 0.52), filo=(0.75, -0.45, 0.4))
    stringe = Posa(cerca).bacino(su=-0.02, avanti=0.03, gira=9).busto(gira=26, avanti=14, piega=0)
    stringe.mano('R', (-0.03, 0.09, 0.72), dita=(0.1, 0.1, 0.99), pollice=(0.6, 0.7, 0.0)).dita('R', 'pugno')
    strappa = Posa(g).bacino(su=-0.16, avanti=-0.16, gira=-58, china=-2).busto(gira=-84, avanti=-6, piega=-8).testa(gira=-6, avanti=2)
    strappa.mano('R', (-0.50, -0.04, -0.34), dita=(-0.3, 0.3, 0.9), pollice=(0.2, 0.9, -0.2)).dita('R', 'pugno')
    strappa.mano('L', (0.30, -0.10, 0.58), lama=(0.20, 0.95, 0.20), filo=(0.2, -0.2, 0.95))
    regge = Posa(strappa).bacino(su=0.02, avanti=0.02, gira=-55).busto(gira=-80, avanti=-4, piega=-7)
    regge.mano('R', (-0.46, 0.0, -0.32), dita=(-0.3, 0.4, 0.85), pollice=(0.2, 0.9, -0.2)).dita('R', 'pugno')
    return _fai([(0.0, g), (0.19, cerca), (0.27, stringe, 'ferma'), (0.40, strappa), (0.50, regge, 'ferma'), (0.70, Posa(regge).bacino(su=-0.01), 'ferma'), (1.20, g)],
                [('L', 0.04, 0.18, 0.02, 0.14, 0, 0), ('R', 0.28, 0.42, -0.02, -0.12, -70, 0), ('L', 0.30, 0.42, 0.0, 0.04, 0, 0), ('R', 0.76, 0.96, 0, 0), ('L', 0.92, 1.12, 0, 0)],
                molla=dict(da=0.41, su=0.010, busto=(2.5, 1.0, 0), a=0.70), casa=B)


@gesto('ala_vento', B, segni=[0.30], corda=[0.16, 0.30], freccia=0.04, libero=0.62, intero=0.72)
def ala_vento():
    """Un balzo portato dal vento: ginocchia raccolte, busto di profilo, la freccia parte in volo; atterra bassissima di lato e si rialza."""
    g = guardia(B)
    molla = Posa(g).bacino(su=-0.13, avanti=-0.03, gira=-52, china=8).busto(gira=-72, avanti=18, piega=2)
    molla.mano('R', (-0.10, -0.24, 0.10), dita=(0.1, 0.1, 0.9), pollice=(0.1, 0.7, 0.6)).mano('L', (0.14, -0.26, 0.55), lama=(0.42, 0.85, 0.30))
    volo = Posa(g).bacino(su=0.26, avanti=0.0, gira=-66, china=-2).busto(gira=-82, avanti=0, piega=-10)
    _incocca(volo, dove=(0.02, -0.04, 0.60), alto=-6, tilt=-44)
    tiro = Posa(g).bacino(su=0.40, avanti=0.0, gira=-74, china=0, piega=-4).busto(gira=-92, avanti=8, piega=-4)
    _punta_arco(tiro, alto=-6, tilt=-30, braccio=0.71)
    via = Posa(tiro).bacino(su=-0.10).busto(gira=-94, avanti=10, piega=2)
    imp, mira = _punta_arco(via, alto=-8, tilt=-22, braccio=0.70)
    via.mano('R', (-0.34, 0.20, -0.54), dita=(-0.4, 0.4, -0.8), pollice=(0.1, 0.9, 0.3)).dita('R', 'aperta')
    terra = Posa(g).bacino(su=-0.40, avanti=0.02, gira=-62, china=14).busto(gira=-70, avanti=32, piega=-6).testa(gira=-4, avanti=2)
    terra.mano('R', (-0.42, -0.36, -0.28), dita=(-0.6, -0.6, -0.4), pollice=(0.2, 0.2, 0.9)).dita('R', 'aperta')
    terra.mano('L', (0.22, -0.18, 0.60), lama=(-0.75, 0.55, 0.30), filo=(0.1, -0.35, 0.93))
    m = componi([(0.0, g), (0.07, molla), (0.17, volo), (0.28, tiro, 'ferma'), (0.40, via), (0.51, terra, 'ferma'), (0.95, g)])
    m.p[:, 1] = curva([(0.0, 0.0), (0.045, -0.030), (0.155, 0.19), (0.27, 0.36), (0.33, 0.32), (0.43, -0.08), (0.52, -0.34), (0.60, -0.33), (0.95, 0.0)], m.t) + m.p[0, 1]
    m = _peso(m, 3)
    _molla(m, 0.54, su=0.012, busto=(0, 2, 0), a=0.80)
    m = _gambe(m, {'R': [(0.0, None), (0.06, None), (0.16, -0.30, 0.24, -0.44, -72, 40), (0.28, -0.22, 0.52, -0.38, -72, 48), (0.37, -0.26, 0.24, -0.52, -72, 26), (0.45, -0.32, 0.0, -0.62, -76, 10),
                         (0.68, -0.32, 0.0, -0.62, -76, 10), (0.76, -0.30, 0.05, -0.53, -76, 6), (0.85, None), (0.95, None)],
                   'L': [(0.0, None), (0.07, None), (0.16, 0.16, 0.26, 0.32, -14, 30), (0.28, 0.14, 0.60, 0.36, -18, 26), (0.37, 0.16, 0.28, 0.42, -14, 4), (0.44, 0.18, 0.0, 0.46, -14, 0),
                         (0.78, 0.18, 0.0, 0.46, -14, 0), (0.85, 0.17, 0.05, 0.40, -14, 4), (0.92, None), (0.95, None)]}, B)
    return _sulla_corda(m, 0.16, 0.30, 0.04, 0.08)


def _impugna(p, dove, verso_, gomito=None):
    """La freccia stretta nel pugno destro come una lama: `verso_` = dove guarda la punta (nel gioco sta lungo il pollice)."""
    v = np.asarray(verso_, float) / np.linalg.norm(verso_)
    q, b = p.risolvi()
    braccio = np.asarray(dove, float) / max(np.linalg.norm(dove), 1e-6)
    dita = braccio - v * float(braccio @ v)                                      # il pugno prolunga l'avambraccio quanto può, restando di traverso alla freccia
    return p.mano('R', dove, dita=dita, pollice=v, gomito=gomito).dita('R', 'aperta')


@gesto('passo_ombra__arco', B, segni=[0.24], corda=[0.68, 0.68], freccia=0.02, libero=0.52, intero=0.42)
def passo_ombra_arco():
    """Ricompare bassa con la freccia stretta in pugno e sale fendendo, dal fianco alla spalla opposta; l'arco si apre dietro come un'ala."""
    g = guardia(B)
    basso = Posa(g).bacino(su=-0.14, avanti=-0.01, gira=-50, china=16).busto(gira=-70, avanti=40, piega=-6).testa(gira=0, avanti=0)
    _impugna(basso, (-0.36, -0.46, -0.16), (-0.35, 0.10, 0.60))
    basso.mano('L', (0.16, -0.24, 0.54), lama=(-0.40, 0.75, 0.50))
    sale = Posa(g).bacino(su=0.05, avanti=0.20, gira=2, china=2).busto(gira=20, avanti=10, piega=8).testa(gira=0, avanti=-2)
    _impugna(sale, (0.06, 0.22, 0.64), (0.08, 0.80, 0.60))
    sale.mano('L', (0.56, -0.16, 0.00), lama=(0.35, 0.90, 0.10))
    alto = Posa(sale).bacino(su=0.06, avanti=0.02, gira=14, china=-4).busto(gira=48, avanti=-4, piega=12).testa(gira=0, avanti=-4)
    _impugna(alto, (0.28, 0.58, 0.20), (0.62, 0.70, -0.20))
    alto.mano('L', (0.50, -0.18, -0.36), lama=(0.40, 0.88, -0.20))
    ripone = Posa(g).bacino(su=0.02, avanti=0.04, gira=-34, china=2).busto(gira=-50, avanti=8, piega=2)
    ripone.mano('R', (-0.34, -0.34, -0.22), dita=(-0.2, -0.8, -0.5), pollice=(0.2, -0.5, 0.8)).mano('L', (0.36, -0.30, 0.26), lama=(0.32, 0.90, 0.25), filo=(0.45, -0.40, 0.80))
    return _fai([(0.0, g), (0.11, basso, 'ferma'), (0.24, sale), (0.34, alto, 'ferma'), (0.66, ripone), (0.85, g)],
                [('R', 0.0, 0.11, -0.02, -0.04, -66, 20), ('L', 0.10, 0.23, 0.04, 0.22, 4, 0), ('R', 0.13, 0.28, -0.02, 0.02, -36, 44), ('L', 0.48, 0.70, 0, 0), ('R', 0.58, 0.80, 0, 0)],
                molla=dict(da=0.34, su=0.010, busto=(2, -1.5, 0), a=0.60), casa=B, peso=4)


@gesto('mille_ombre__arco', B, segni=[0.34, 0.56, 0.78], corda=[0.99, 1.20], freccia=0.06, libero=1.42, intero=1.36)
def mille_ombre_arco():
    """La freccia in pugno per la prima stoccata, il corno dell'arco per la seconda, la freccia dall'alto per la terza; poi incocca quella stessa freccia e la
    scocca a bruciapelo, e il contraccolpo le spalanca le braccia."""
    g = guardia(B)
    c1 = Posa(g).bacino(avanti=-0.12, su=-0.12, gira=-62, china=12).busto(gira=-92, avanti=20, piega=-4)
    _impugna(c1, (-0.36, 0.02, -0.44), (-0.10, 0.55, 0.82))
    c1.mano('L', (0.06, -0.14, 0.58), lama=(-0.30, 0.85, 0.40))
    a1 = Posa(g).bacino(avanti=0.26, su=-0.10, gira=14, china=10).busto(gira=50, avanti=18, piega=-2)
    _impugna(a1, (0.04, 0.12, 0.69), (0.02, 0.48, 0.88))
    a1.mano('L', (0.50, -0.20, -0.32), lama=(0.20, 0.84, -0.50))
    m1 = Posa(g).bacino(avanti=0.22, su=-0.20, gira=0, china=16).busto(gira=14, avanti=30, piega=0)
    _impugna(m1, (-0.30, 0.00, 0.32), (-0.30, 0.90, 0.25))
    m1.mano('L', (0.46, -0.38, -0.20), lama=(0.10, 0.66, -0.74))
    a2 = Posa(g).bacino(avanti=0.36, su=-0.30, gira=-54, china=14, piega=4).busto(gira=-82, avanti=28, piega=6)
    _impugna(a2, (-0.36, 0.30, -0.44), (-0.30, 0.85, -0.40))
    a2.mano('L', (0.04, -0.12, 0.66), lama=(0.05, 0.70, -0.71))
    m2 = Posa(g).bacino(avanti=0.32, su=-0.05, gira=-30, china=4).busto(gira=-44, avanti=2, piega=-4)
    _impugna(m2, (-0.34, 0.48, -0.14), (-0.10, 0.60, 0.70))
    m2.mano('L', (0.30, -0.02, 0.40), lama=(0.20, 0.90, -0.30))
    a3 = Posa(g).bacino(avanti=0.42, su=-0.14, gira=4, china=18).busto(gira=22, avanti=36, piega=4).testa(gira=0, avanti=6)
    _impugna(a3, (0.04, 0.00, 0.67), (0.03, 0.42, 0.90))
    a3.mano('L', (0.54, -0.12, -0.20), lama=(0.30, 0.90, -0.25))
    inc = Posa(g).bacino(avanti=0.12, su=-0.16, gira=-56, china=10).busto(gira=-76, avanti=22, piega=-2)
    _incocca(inc, dove=(0.02, -0.18, 0.57), alto=-14, tilt=-56)
    tesa = Posa(g).bacino(avanti=0.02, su=-0.24, gira=-66, china=6, piega=-3).busto(gira=-92, avanti=10, piega=-6)
    _punta_arco(tesa, alto=2, tilt=-44, braccio=0.71, guancia=(-0.10, 0.0, 0.0))
    via = Posa(tesa).bacino(avanti=-0.10, su=0.06).busto(gira=-100, avanti=4, piega=-14)
    imp, mira = _punta_arco(via, alto=8, tilt=-34, braccio=0.71)
    via.mano('R', (-0.30, 0.22, -0.62), dita=(-0.35, 0.45, -0.85), pollice=(0.1, 0.9, 0.35)).dita('R', 'aperta')
    m = _fai([(0.0, g), (0.19, c1, 'ferma'), (0.34, a1), (0.45, m1), (0.565, a2, 'ferma'), (0.68, m2), (0.785, a3, 'ferma'), (0.99, inc), (1.17, tesa), (1.20, Posa(tesa), 'ferma'), (1.31, via, 'ferma'), (1.80, g)],
             [('L', 0.19, 0.33, 0.06, 0.30, 4, 0), ('R', 0.20, 0.33, 0.0, -0.18, -32, 50, 0.03), ('R', 0.42, 0.56, -0.10, 0.0, -84, 4), ('R', 0.62, 0.77, -0.02, -0.14, -34, 52, 0.04),
              ('R', 0.84, 1.02, -0.08, -0.22, -82, 0), ('L', 0.92, 1.10, 0.04, 0.18, -8, 0), ('L', 1.40, 1.60, 0, 0), ('R', 1.50, 1.74, 0, 0)],
             molla=dict(da=1.31, su=0.012, busto=(-2, -1.5, 0), a=1.55), casa=B, peso=4)
    return _sulla_corda(m, 0.99, 1.20)


@gesto('velo_ombra__arco', B, segni=[0.45], libero=0.76)
def velo_ombra_arco():
    """L'arco ritto davanti al volto con la mano aperta sopra, come una porta chiusa; poi arco e mano si aprono bassi ai due lati."""
    g = guardia(B)
    chiude = Posa(g).bacino(su=-0.10, avanti=-0.05, gira=-22, china=10).busto(gira=-14, avanti=22).testa(gira=0, avanti=14)
    chiude.mano('L', (-0.18, 0.02, 0.50), lama=(0.10, 0.98, 0.10)).mano('R', (0.22, 0.12, 0.34), dita=(0.55, 0.82, 0.10), pollice=(-0.75, 0.45, -0.40)).dita('R', 'unite')
    stretta = Posa(chiude).bacino(su=-0.03, avanti=-0.01).busto(gira=-10, avanti=27).testa(gira=0, avanti=18)
    stretta.mano('L', (-0.20, 0.04, 0.46), lama=(0.06, 0.99, 0.06)).mano('R', (0.24, 0.14, 0.30), dita=(0.60, 0.80, 0.05), pollice=(-0.75, 0.50, -0.40)).dita('R', 'unite')
    apre = Posa(g).bacino(su=0.05, avanti=0.05, gira=-12, china=0).busto(gira=-6, avanti=-6).testa(gira=0, avanti=-4)
    apre.mano('L', (0.60, -0.14, 0.24), lama=(0.28, 0.95, 0.10)).mano('R', (-0.56, -0.16, 0.24), dita=(-0.70, 0.20, 0.68), pollice=(-0.10, 0.95, -0.30)).dita('R', 'aperta')
    tiene = Posa(apre).bacino(su=-0.03, avanti=0.01, gira=-8).busto(gira=0, avanti=-11).testa(gira=0, avanti=-6)
    tiene.mano('L', (0.62, -0.28, -0.04), lama=(0.35, 0.93, 0.05)).mano('R', (-0.58, -0.32, -0.04), dita=(-0.85, -0.20, 0.45), pollice=(-0.25, 0.90, 0.30)).dita('R', 'aperta')
    return _fai([(0.0, g), (0.19, chiude), (0.29, stretta, 'ferma'), (0.42, apre), (0.54, tiene, 'ferma'), (1.10, g)],
                [('R', 0.04, 0.20, 0.02, 0.06, -52, 12), ('L', 0.28, 0.42, 0.12, 0.04, 14, 0), ('R', 0.30, 0.46, -0.12, 0.04, -52, 6), ('L', 0.70, 0.88, 0, 0), ('R', 0.82, 1.02, 0, 0)],
                molla=dict(da=0.54, su=0.010, busto=(0, -2, 0), a=0.86), casa=B)


@gesto('eclissi__arco', B, segni=[0.35], libero=1.05, intero=1.0)
def eclissi_arco():
    """Si chiude a terra attorno all'arco, tenuto di traverso davanti alle ginocchia; poi si spalanca: l'arco ritto al cielo, la mano aperta dall'altra parte."""
    g = guardia(B)
    chiude = Posa(g).bacino(su=-0.40, avanti=-0.02, gira=-16, china=28).busto(gira=-10, avanti=62).testa(gira=0, avanti=56)
    chiude.mano('L', (-0.14, -0.26, 0.42), lama=(0.90, 0.42, 0.05)).mano('R', (0.30, -0.12, 0.30), dita=(0.85, 0.45, -0.20), pollice=(-0.40, 0.80, -0.40)).dita('R', 'unite')
    stretta = Posa(chiude).bacino(su=-0.05, avanti=0.0).busto(gira=-6, avanti=68).testa(gira=0, avanti=64)
    stretta.mano('L', (-0.16, -0.24, 0.38), lama=(0.92, 0.36, 0.0)).mano('R', (0.32, -0.10, 0.27), dita=(0.88, 0.42, -0.25), pollice=(-0.40, 0.80, -0.40)).dita('R', 'unite')
    apre = Posa(g).bacino(su=0.07, avanti=0.04, gira=-10, china=-8).busto(gira=-4, avanti=-20).testa(gira=0, avanti=-26)
    apre.mano('L', (0.40, 0.54, 0.12), lama=(-0.62, 0.78, 0.05), filo=(0.70, 0.60, 0.35)).mano('R', (-0.50, 0.44, 0.06), dita=(-0.55, 0.82, 0.10), pollice=(0.45, 0.40, -0.80)).dita('R', 'aperta')
    tiene = Posa(apre).bacino(su=0.03, avanti=0.0).busto(gira=-2, avanti=-25).testa(gira=0, avanti=-32)
    tiene.mano('L', (0.46, 0.52, 0.00), lama=(-0.72, 0.69, 0.0), filo=(0.69, 0.70, 0.18)).mano('R', (-0.56, 0.42, -0.08), dita=(-0.70, 0.70, -0.10), pollice=(0.40, 0.40, -0.80)).dita('R', 'aperta')
    return _fai([(0.0, g), (0.31, chiude), (0.46, stretta, 'ferma'), (0.63, apre), (0.78, tiene, 'ferma'), (0.96, Posa(tiene).bacino(su=-0.01), 'ferma'), (1.50, g)],
                [('R', 0.06, 0.26, 0.02, 0.10, -58, 30), ('L', 0.10, 0.28, 0.06, -0.06, 4, 14), ('L', 0.48, 0.62, 0.18, -0.02, 18, 6), ('R', 0.49, 0.64, -0.16, 0.10, -46, 22),
                 ('R', 1.04, 1.24, 0, 0), ('L', 1.18, 1.38, 0, 0)],
                molla=dict(da=0.70, su=0.010, busto=(0, -2.5, 0), a=1.02), casa=B, peso=4)


# ------------------------------------------------------------------ in sella: solo dalla vita in su, le armi fuori dal collo del destriero
def _rialza(s, gira=0.0, avanti=4.0, piega=0.0, R=((-0.24, -0.34, 0.24), (-0.20, 0.95, 0.10)), L=((0.24, -0.34, 0.24), (0.20, 0.95, 0.10))):
    """A metà del rientro le lame stanno ritte: così passano sopra il collo del destriero invece che attraverso."""
    return _mani(Posa(s).busto(gira=gira, avanti=avanti, piega=piega).testa(gira=0, avanti=0), R=R, L=L)


def _in_sella(chiavi, frusta=1.0, molla=None):
    """Un gesto in sella: le pose e l'assestamento, senza piedi (le gambe restano sul destriero)."""
    m = componi(chiavi, frusta)
    for v in ([molla] if isinstance(molla, dict) else molla or []):
        _molla(m, **v)
    return m


@gesto('sella_pugnali', A, segni=[0.36], scia=[0.25, 0.50], libero=0.68, mano='R', sella=True)
def sella_pugnali():
    """Il destro sale alto dietro la spalla, il busto si sporge a destra e la lama cala lungo il fianco del destriero, tonda come una falce."""
    s = sella(A)
    carica = Posa(s).busto(gira=-52, avanti=-6, piega=-6).testa(gira=-6, avanti=2)
    _mani(carica, R=((-0.28, 0.48, -0.26), (-0.15, 0.72, -0.68)), L=((0.12, -0.22, 0.48), (-0.30, 0.65, 0.68)))
    colpo = Posa(s).busto(gira=4, avanti=30, piega=-24).testa(gira=-4, avanti=6)
    _mani(colpo, R=((-0.20, -0.14, 0.67), (-0.12, 0.36, 0.92)), L=((0.42, -0.16, 0.24), (0.55, 0.65, 0.50)))
    segue = Posa(s).busto(gira=26, avanti=36, piega=-32).testa(gira=-4, avanti=8)
    _mani(segue, R=((-0.32, -0.60, 0.10), (-0.28, -0.48, 0.80)), L=((0.60, 0.06, -0.14), (0.75, 0.55, -0.35)))
    piena = Posa(carica).busto(gira=-57, avanti=-9, piega=-6)
    return _in_sella([(0.0, s), (0.17, carica), (0.25, piena, 'ferma'), (0.36, colpo), (0.47, segue, 'ferma'),
                      (0.76, _rialza(s, 8, 14, -8, R=((-0.38, -0.36, 0.22), (-0.35, 0.86, 0.36)))), (1.0, s)], molla=dict(da=0.47, busto=(2, 2, 0), mani=5, a=0.72))


@gesto('sella_arco', B, segni=[0.48], corda=[0.27, 0.48], freccia=0.12, libero=0.88, sella=True)
def sella_arco():
    """Voltato di fianco sulla sella, l'arco coricato col corno basso a sinistra del collo del destriero: tende alla guancia e scocca al galoppo."""
    s = sella(B)
    prende = Posa(s).busto(gira=-56, avanti=0, piega=2).testa(gira=0, avanti=0)
    prende.mano('R', (-0.10, 0.14, -0.24), dita=(0.35, 0.45, -0.55), pollice=(-0.2, 0.75, 0.3)).dita('R', 'morbida')
    prende.mano('L', (0.27, -0.06, 0.52), lama=(-0.36, 0.91, -0.18))
    incocca = Posa(s).busto(gira=-66, avanti=6, piega=2)
    _incocca(incocca, dove=(0.20, -0.02, 0.56), alto=-2, lato=3, tilt=32)
    tesa = Posa(s).busto(gira=-82, avanti=0, piega=2)
    _punta_arco(tesa, alto=4, lato=10, tilt=40, braccio=0.71)
    piena = Posa(tesa).busto(gira=-86, avanti=-2, piega=0)
    _punta_arco(piena, alto=4, lato=10, tilt=40, braccio=0.715, guancia=(-0.10, -0.03, 0.04))
    via = Posa(tesa).busto(gira=-92, avanti=0, piega=2)
    imp, mira = _punta_arco(via, alto=4, lato=10, tilt=50, braccio=0.71)
    via.mano('R', (-0.34, 0.08, -0.56), dita=(-0.45, 0.25, -0.85), pollice=(0, 1, 0)).dita('R', 'aperta')
    torna = Posa(s).busto(gira=-40, avanti=0, piega=2).testa(gira=0, avanti=0)
    torna.mano('L', (0.34, -0.04, 0.46), lama=(-0.42, 0.78, -0.46)).mano('R', (-0.32, -0.20, -0.24), dita=(-0.4, -0.1, -0.7), pollice=(0.1, 0.9, 0.3)).dita('R', 'aperta')
    m = _in_sella([(0.0, s), (0.14, prende, 'ferma'), (0.27, incocca), (0.42, tesa), (0.48, piena, 'ferma'), (0.59, via, 'ferma'), (0.92, torna), (1.25, s)],
                  molla=dict(da=0.57, busto=(-2, -1, 0), a=0.86))
    return _sulla_corda(m, 0.27, 0.48)


@gesto('lame_galoppo', A, segni=[0.36], scia=[0.22, 0.48], libero=0.70, mano='R', sella=True)
def lame_galoppo():
    """Un lancio largo, di fianco: il busto si avvolge a destra con le due lame dalla stessa parte e si srotola tutto a sinistra, le braccia aperte."""
    s = sella(A)
    carica = Posa(s).busto(gira=-68, avanti=2, piega=-6).testa(gira=-4, avanti=0)
    _mani(carica, R=((-0.58, 0.14, -0.34), (-0.70, 0.55, -0.45)), L=((-0.32, 0.08, 0.38), (-0.70, 0.67, 0.18)))
    colpo = Posa(s).busto(gira=10, avanti=16, piega=0).testa(gira=0, avanti=0)
    _mani(colpo, R=((-0.12, 0.12, 0.68), (-0.05, 0.46, 0.88)), L=((0.52, 0.10, 0.36), (0.68, 0.52, 0.50)))
    segue = Posa(s).busto(gira=46, avanti=8, piega=6).testa(gira=0, avanti=0)
    _mani(segue, R=((0.34, 0.12, 0.56), (0.80, 0.48, 0.25)), L=((0.60, 0.08, -0.32), (0.55, 0.55, -0.62)))
    piena = Posa(carica).busto(gira=-74, avanti=2, piega=-7)
    return _in_sella([(0.0, s), (0.17, carica), (0.25, piena, 'ferma'), (0.355, colpo), (0.46, segue, 'ferma'),
                      (0.73, _rialza(s, 14, 6, 2, R=((0.0, -0.16, 0.44), (0.30, 0.94, -0.10)))), (1.0, s)], molla=dict(da=0.46, busto=(2.5, 1, 0), mani=5, a=0.70))


@gesto('lame_galoppo__arco', B, segni=[0.42], corda=[0.20, 0.36], freccia=0.08, libero=0.70, sella=True)
def lame_galoppo_arco():
    """L'arco disteso sopra il collo del destriero, tensione corta coi gomiti in fuori; il fascio parte e le braccia si aprono come ali.
    (Il fascio dell'effetto parte 0,06 prima del segno: è lì che scatta la corda.)"""
    s = sella(B)
    prende = Posa(s).busto(gira=-40, avanti=6, piega=-2).testa(gira=0, avanti=0)
    prende.mano('R', (-0.20, -0.44, -0.20), dita=(0.1, -0.8, -0.4), pollice=(-0.3, -0.2, 0.9)).mano('L', (0.20, -0.28, 0.50), lama=(0.24, 0.09, -0.97))
    incocca = Posa(s).busto(gira=-42, avanti=10, piega=0)
    _incocca(incocca, dove=(0.02, 0.0, 0.58), alto=0, lato=2, tilt=-86, gomito=(-0.9, 0.1, -0.4))
    tesa = Posa(s).busto(gira=-58, avanti=4, piega=0)
    _punta_arco(tesa, alto=4, lato=2, tilt=-88, braccio=0.70, guancia=(-0.16, -0.14, 0.06), gomito=(-0.95, 0.05, -0.5))
    via = Posa(s).busto(gira=-50, avanti=-4, piega=0)
    imp, mira = _punta_arco(via, alto=6, lato=4, tilt=-92, guancia=(-0.16, -0.12, 0.06))
    via.mano('L', imp + np.array([0.20, 0.03, -0.04]), lama=(0.95, 0.20, -0.22), filo=(0.25, 0.08, 0.97), da='mondo')
    via.mano('R', (-0.62, 0.10, -0.28), dita=(-0.9, 0.2, -0.4), pollice=(0.1, 1, 0.1)).dita('R', 'aperta')
    torna = Posa(s).busto(gira=-22, avanti=2, piega=0).testa(gira=0, avanti=0)
    torna.mano('L', (0.23, 0.21, 0.36), lama=(-0.44, 0.42, -0.79)).mano('R', (-0.40, -0.26, 0.04), dita=(-0.4, -0.3, 0.8), pollice=(0.1, 1, 0.1)).dita('R', 'aperta')
    return _sulla_corda(_in_sella([(0.0, s), (0.10, prende), (0.20, incocca), (0.35, tesa, 'ferma'), (0.475, via, 'ferma'), (0.75, torna), (1.0, s)], molla=dict(da=0.45, busto=(-2, -1.5, 0), a=0.70)), 0.20, 0.36)


@gesto('passaggio_tagliente', A, segni=[0.40], scia=[0.22, 0.66], libero=0.74, mano='R', sella=True)
def passaggio_tagliente():
    """Basso sul collo del destriero, poi tutto fuori dalla sella a destra, la lama tesa di lato che la corsa trascina dai nemici davanti a quelli dietro."""
    s = sella(A)
    carica = Posa(s).busto(gira=-34, avanti=34, piega=-8).testa(gira=0, avanti=6)
    _mani(carica, R=((-0.30, -0.06, 0.30), (-0.55, 0.65, 0.50)), L=((0.26, -0.22, 0.40), (0.20, 0.90, 0.38)))
    fuori = Posa(s).busto(gira=-4, avanti=30, piega=-40).testa(gira=-2, avanti=8)
    _mani(fuori, R=((-0.52, -0.22, 0.44), (-0.70, 0.15, 0.68)), L=((0.24, -0.26, 0.40), (0.30, 0.75, 0.55)))
    passa = Posa(s).busto(gira=-22, avanti=28, piega=-46).testa(gira=-4, avanti=8)
    _mani(passa, R=((-0.68, -0.24, 0.06), (-0.92, 0.22, 0.20)), L=((0.34, -0.20, 0.34), (0.40, 0.75, 0.45)))
    dietro = Posa(s).busto(gira=-52, avanti=18, piega=-36).testa(gira=-10, avanti=6)
    _mani(dietro, R=((-0.54, -0.18, -0.44), (-0.72, 0.38, -0.55)), L=((0.40, -0.12, 0.34), (0.40, 0.80, 0.35)))
    su = Posa(s).busto(gira=-34, avanti=2, piega=-8).testa(gira=-4, avanti=0)
    _mani(su, R=((-0.46, 0.40, -0.26), (-0.45, 0.80, -0.35)), L=((0.30, -0.26, 0.42), (0.20, 0.80, 0.50)))
    return _in_sella([(0.0, s), (0.17, carica, 'ferma'), (0.29, fuori), (0.40, passa), (0.52, dietro), (0.68, su, 'ferma'), (1.10, s)], 0.8, molla=dict(da=0.68, busto=(-1.5, 1.5, 0), mani=5, a=0.92))


@gesto('passaggio_tagliente__arco', B, segni=[0.40], corda=[0.86, 0.86], freccia=0.06, libero=0.74, sella=True)
def passaggio_tagliente_arco():
    """Lo stesso passaggio con la freccia stretta in pugno: la punta riga i nemici di fianco, l'arco fa da contrappeso dall'altra parte."""
    s = sella(B)
    carica = Posa(s).busto(gira=-34, avanti=30, piega=-8).testa(gira=0, avanti=6)
    _impugna(carica, (-0.30, -0.06, 0.30), (-0.28, 0.92, 0.26))
    carica.mano('L', (0.30, -0.14, 0.44), lama=(0.10, 0.96, 0.20))
    fuori = Posa(s).busto(gira=-4, avanti=28, piega=-40).testa(gira=-2, avanti=8)
    _impugna(fuori, (-0.52, -0.22, 0.44), (-0.70, 0.25, 0.60))
    fuori.mano('L', (0.46, 0.04, 0.36), lama=(0.05, 0.98, -0.18))
    passa = Posa(s).busto(gira=-22, avanti=26, piega=-46).testa(gira=-4, avanti=8)
    _impugna(passa, (-0.68, -0.24, 0.06), (-0.80, 0.45, 0.30))
    passa.mano('L', (0.52, 0.12, 0.30), lama=(0.02, 0.97, -0.22))
    dietro = Posa(s).busto(gira=-50, avanti=16, piega=-36).testa(gira=-10, avanti=6)
    _impugna(dietro, (-0.54, -0.18, -0.44), (-0.75, 0.50, -0.35))
    dietro.mano('L', (0.50, 0.08, 0.34), lama=(0.10, 0.93, -0.35))
    su = Posa(s).busto(gira=-34, avanti=2, piega=-8).testa(gira=-4, avanti=0)
    _impugna(su, (-0.46, 0.40, -0.26), (-0.18, 0.85, -0.50))
    su.mano('L', (0.34, -0.20, 0.42), lama=(0.20, 0.95, 0.20))
    ripone = Posa(s).busto(gira=-24, avanti=4, piega=-2)
    ripone.mano('R', (-0.24, -0.38, -0.26), dita=(-0.1, -0.75, -0.6), pollice=(0.2, -0.5, 0.8)).mano('L', (0.14, -0.42, 0.36), lama=(0.15, 0.95, 0.25))
    return _in_sella([(0.0, s), (0.17, carica, 'ferma'), (0.29, fuori), (0.40, passa), (0.52, dietro), (0.66, su, 'ferma'), (0.86, ripone), (1.15, s)], 0.8, molla=dict(da=0.66, busto=(-1.5, 1.5, 0), a=0.84))


@gesto('agguato_buio', A, segni=[0.45], scia=[0.32, 0.60], libero=0.84, mano='R', sella=True)
def agguato_buio():
    """Le due lame si levano nel fumo; quando ricompare calano insieme dall'alto, tutt'e due sullo stesso fianco, col busto che le segue fuori dalla sella."""
    s = sella(A)
    leva = Posa(s).busto(gira=-10, avanti=-14, piega=0).testa(gira=0, avanti=0)
    _mani(leva, R=((-0.26, 0.58, -0.12), (-0.18, 0.72, -0.66)), L=((0.26, 0.58, -0.12), (0.18, 0.72, -0.66)))
    tese = Posa(s).busto(gira=-6, avanti=-20, piega=0).testa(gira=0, avanti=0)
    _mani(tese, R=((-0.24, 0.58, -0.20), (-0.14, 0.56, -0.82)), L=((0.24, 0.58, -0.20), (0.14, 0.56, -0.82)))
    colpo = Posa(s).busto(gira=-22, avanti=32, piega=-22).testa(gira=-6, avanti=8)
    _mani(colpo, R=((-0.26, -0.10, 0.67), (-0.20, 0.36, 0.91)), L=((-0.30, -0.02, 0.62), (-0.32, 0.42, 0.84)))
    segue = Posa(s).busto(gira=-30, avanti=42, piega=-30).testa(gira=-10, avanti=10)
    _mani(segue, R=((-0.40, -0.54, 0.24), (-0.45, -0.42, 0.75)), L=((-0.36, -0.40, 0.44), (-0.70, -0.10, 0.65)))
    return _in_sella([(0.0, s), (0.21, leva), (0.32, tese, 'ferma'), (0.45, colpo), (0.56, segue, 'ferma'),
                      (0.78, _rialza(s, -18, 18, -12, R=((-0.40, -0.32, 0.22), (-0.35, 0.88, 0.30)), L=((-0.16, 0.04, 0.48), (-0.30, 0.95, 0.05)))), (1.20, s)],
                     molla=dict(da=0.56, busto=(-1.5, 2.5, 0), mani=5, a=0.76))


@gesto('agguato_buio__arco', B, segni=[0.45], corda=[0.26, 0.45], freccia=0.09, libero=0.84, sella=True)
def agguato_buio_arco():
    """Tende mentre è nel buio, alto sul bersaglio; ricompare con l'arco puntato in giù e la freccia parte dall'alto, a un braccio di distanza."""
    s = sella(B)
    prende = Posa(s).busto(gira=-46, avanti=-2, piega=2).testa(gira=0, avanti=0)
    prende.mano('R', (-0.20, -0.44, -0.20), dita=(0.1, -0.8, -0.4), pollice=(-0.3, -0.2, 0.9)).dita('R', 'morbida')
    prende.mano('L', (0.20, -0.20, 0.52), lama=(0.24, 0.12, -0.96))                 # l'arco lungo il collo del destriero, dalla sua parte
    incocca = Posa(s).busto(gira=-58, avanti=0, piega=4)
    _incocca(incocca, dove=(0.06, 0.10, 0.60), alto=0, lato=2, tilt=-84, gomito=(-0.9, 0.1, -0.4))
    tesa = Posa(s).busto(gira=-78, avanti=8, piega=10)
    _punta_arco(tesa, alto=-15, lato=0, tilt=-58, braccio=0.71)
    piena = Posa(tesa).busto(gira=-82, avanti=8, piega=8)
    _punta_arco(piena, alto=-15, lato=0, tilt=-56, braccio=0.715, guancia=(-0.10, -0.03, 0.04))
    via = Posa(tesa).busto(gira=-88, avanti=10, piega=14)
    imp, mira = _punta_arco(via, alto=-18, lato=0, tilt=-66, braccio=0.71)
    via.mano('R', (-0.32, 0.30, -0.52), dita=(-0.4, 0.6, -0.7), pollice=(0.1, 0.8, 0.5)).dita('R', 'aperta')
    torna = Posa(s).busto(gira=-34, avanti=4, piega=4).testa(gira=0, avanti=0)
    torna.mano('L', (0.23, 0.21, 0.38), lama=(-0.44, 0.42, -0.79)).mano('R', (-0.34, -0.14, -0.22), dita=(-0.4, 0.0, -0.7), pollice=(0.1, 0.9, 0.3)).dita('R', 'aperta')
    m = _in_sella([(0.0, s), (0.11, prende), (0.26, incocca), (0.385, tesa), (0.45, piena, 'ferma'), (0.56, via, 'ferma'), (0.90, torna), (1.20, s)],
                  molla=dict(da=0.55, busto=(-2, 1, 0), a=0.82))
    return _sulla_corda(m, 0.26, 0.45)


@gesto('branco_ombre', A, segni=[0.34, 0.74, 1.14, 1.54], scia=[0.22, 1.66], libero=0.80, mano='R', sella=True)
def branco_ombre():
    """Aizza il branco: la lama destra, la sinistra, la destra dall'alto e poi tutt'e due indicano la preda, una sagoma a ogni gesto; il busto si avvolge e si
    lancia ogni volta."""
    s = sella(A)

    def posa(gira, avanti, piega, R, L):
        return _mani(Posa(s).busto(gira=gira, avanti=avanti, piega=piega).testa(gira=0, avanti=0), R=R, L=L)
    c1 = posa(-50, -2, -4, ((-0.44, -0.04, -0.42), (-0.45, 0.65, -0.60)), ((0.12, -0.28, 0.46), (0.0, 0.70, 0.70)))
    s1 = posa(18, 18, 0, ((-0.06, 0.10, 0.69), (-0.02, 0.48, 0.88)), ((0.36, -0.24, 0.20), (0.45, 0.65, 0.60)))
    c2 = posa(48, -2, 4, ((-0.10, -0.24, 0.48), (0.0, 0.70, 0.70)), ((0.46, 0.0, -0.40), (0.45, 0.65, -0.60)))
    s2 = posa(-18, 18, 0, ((-0.36, -0.22, 0.20), (-0.45, 0.65, 0.60)), ((0.06, 0.10, 0.69), (0.02, 0.48, 0.88)))
    c3 = posa(-56, -8, -8, ((-0.30, 0.48, -0.26), (-0.15, 0.74, -0.65)), ((0.10, -0.12, 0.50), (0.0, 0.70, 0.70)))
    s3 = posa(16, 22, 0, ((-0.06, 0.04, 0.69), (-0.02, 0.44, 0.90)), ((0.46, -0.10, 0.02), (0.65, 0.65, 0.20)))
    c4 = posa(0, -14, 0, ((-0.52, 0.34, -0.26), (-0.50, 0.75, -0.42)), ((0.52, 0.34, -0.26), (0.50, 0.75, -0.42)))
    s4 = posa(0, 26, 0, ((-0.10, 0.08, 0.68), (-0.05, 0.46, 0.88)), ((0.10, 0.08, 0.68), (0.05, 0.46, 0.88)))
    return _in_sella([(0.0, s), (0.15, c1), (0.23, Posa(c1).busto(gira=-55, avanti=-4, piega=-4), 'ferma'), (0.34, s1), (0.55, c2), (0.74, s2), (0.96, c3), (1.14, s3), (1.36, c4, 'ferma'), (1.54, s4),
                      (1.63, Posa(s4).busto(gira=0, avanti=29), 'ferma'), (1.84, _rialza(s, 0, 12, 0)), (2.05, s)],
                     molla=dict(da=1.63, busto=(0, 2, 0), mani=4, a=1.80))


@gesto('branco_ombre__arco', B, segni=[0.34, 0.74, 1.14, 1.54], libero=0.80, sella=True)
def branco_ombre_arco():
    """Aizza il branco a mano aperta: la destra chiama, l'arco indica, la destra cala dall'alto, e alla fine si aprono e si lanciano tutt'e due."""
    s = sella(B)

    def posa(gira, avanti, piega, R, L, dita='aperta'):
        p = Posa(s).busto(gira=gira, avanti=avanti, piega=piega).testa(gira=0, avanti=0)
        return p.mano('R', R[0], dita=R[1], pollice=R[2]).dita('R', dita).mano('L', L[0], lama=L[1])
    c1 = posa(-50, -2, -4, ((-0.44, -0.02, -0.42), (-0.55, 0.55, -0.60), (0.4, 0.8, 0.2)), ((0.20, -0.20, 0.48), (-0.10, 0.96, 0.25)))
    s1 = posa(18, 18, 0, ((-0.06, 0.10, 0.69), (0.0, 0.05, 1.0), (0.9, 0.4, 0.0)), ((0.46, -0.14, 0.24), (0.25, 0.95, 0.15)), 'unite')
    c2 = posa(48, -2, 4, ((-0.10, -0.20, 0.48), (0.1, 0.1, 0.95), (0.7, 0.7, 0.0)), ((0.50, 0.0, -0.36), (0.30, 0.94, -0.15)))
    s2 = posa(-22, 14, 0, ((-0.40, -0.18, 0.10), (-0.6, -0.2, 0.7), (0.2, 0.9, 0.3)), ((0.10, 0.10, 0.68), (-0.50, 0.86, -0.06)))
    c3 = posa(-56, -8, -8, ((-0.30, 0.50, -0.24), (-0.25, 0.85, -0.45), (0.7, 0.5, 0.4)), ((0.24, -0.02, 0.50), (-0.19, 0.98, 0.0)))
    s3 = posa(16, 22, 0, ((-0.06, 0.02, 0.69), (0.0, -0.10, 0.99), (0.95, 0.2, 0.0)), ((0.54, -0.04, 0.06), (0.04, 1.00, -0.04)), 'unite')
    c4 = posa(0, -14, 0, ((-0.54, 0.34, -0.22), (-0.70, 0.65, -0.30), (0.4, 0.6, 0.6)), ((0.54, 0.34, -0.12), (-0.42, 0.86, -0.28)))
    s4 = posa(0, 24, 0, ((-0.12, 0.08, 0.68), (0.0, 0.05, 1.0), (0.95, 0.2, 0.0)), ((0.26, 0.10, 0.64), (-0.52, 0.85, -0.04)), 'unite')
    return _in_sella([(0.0, s), (0.15, c1), (0.23, Posa(c1).busto(gira=-55, avanti=-4, piega=-4), 'ferma'), (0.34, s1), (0.55, c2), (0.74, s2), (0.96, c3), (1.14, s3), (1.36, c4, 'ferma'), (1.54, s4),
                      (1.63, Posa(s4).busto(gira=0, avanti=27), 'ferma'), (2.05, s)],
                     molla=dict(da=1.63, busto=(0, 2, 0), a=1.85))
