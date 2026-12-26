# -*- coding: utf-8 -*-
"""Gesti della Lama (spada): guardia, tre colpi normali, tecniche, sella."""
from moto import *
from moto import _due_ossa, _hermite, _orienta, _pendenze, _spline_q, _PIEGA_GOMITO
from gesti import gesto, guardia, sella

A = 'sword'


# ------------------------------------------------------------------ attrezzi della Lama
def _media(v, secondi):
    r = max(1, int(round(secondi * FPS)))
    k = np.hanning(2 * r + 3)[1:-1]
    return np.stack([np.convolve(np.pad(v[:, c], r, 'edge'), k / k.sum(), 'valid') for c in range(v.shape[1])], 1)


def peso(m, bacino=0.05, attesa=0.3):
    """Il bacino pesa: non parte e non si ferma mai in un fotogramma. I piedi restano dove sono; il primo e l'ultimo istante non cambiano."""
    piante = {s: m._pianta(s) for s in 'LR'}
    r = max(1, int(round(bacino * FPS)))
    lunga = _media(np.pad(m.p, ((2 * r, 2 * r), (0, 0)), 'edge'), bacino)          # prima e dopo il gesto il bacino sta fermo
    # in partenza la media guarda un po' indietro e all'arrivo un po' avanti: così si parte da fermi e si arriva fermi
    k = np.arange(len(m.p), dtype=float)
    u, z = 1 - liscio(k / (4.0 * r)), 1 - liscio((len(k) - 1 - k) / (4.0 * r))
    f = np.clip(k + r * attesa * (z - u) + 2 * r, 0, len(lunga) - 1)
    nuovo = np.stack([np.interp(f, np.arange(len(lunga)), lunga[:, c]) for c in range(3)], 1)
    m.p = nuovo + (m.p[0] - nuovo[0]) * u[:, None] + (m.p[-1] - nuovo[-1]) * z[:, None]
    m.cambiato()
    for s, (pos, ori) in piante.items():
        m.metti_piede(s, pos, ori)
    return m


def distendi(m, da, a, avvio=0.17, frena=0.10):
    """Stessa strada, altro passo: fra `da` e `a` la spada parte piano (`avvio` secondi) e poi corre sempre uguale, invece di buttarsi in posa e aspettare
    lì ferma; negli ultimi `frena` secondi riprende il passo di prima. Conta soprattutto nella carica: il client sfuma ogni gesto in 0,1 s sopra la guardia
    e i due moti si sommano, quindi una partenza a 25 m/s, che da sola sembra a posto, nel gioco è uno scatto a 40, veloce quanto il colpo."""
    i, n = int(round(da * FPS)), int(round(a * FPS))
    corre = lambda p: np.concatenate([[0], np.linalg.norm(np.diff(p, axis=0), axis=1)])
    # anche il corpo, l'altra mano e i piedi fanno strada: dove la spada aspetta ma loro si muovono, non si ha fretta
    fatica = corre(m.punta('R')) + 4.0 * corre(m.p) + 0.5 * corre(m.pugno('L')) + sum(corre(m._pianta(s)[0]) for s in 'LR') + 2e-3
    k = np.arange(n - i) + 0.5
    parte, torna = liscio(k / (avvio * FPS)), liscio((k - (n - i - frena * FPS)) / (frena * FPS))

    def cammina(svelta):
        f = [float(i)]
        for x, y in zip(parte, torna):
            passo = min(1.8, svelta * x / np.interp(f[-1] + 0.5, np.arange(len(fatica)), fatica))          # mai più di 1,8 volte com'è disegnato
            f.append(f[-1] + passo * (1 - y) + y)
        return np.array(f)
    lenta, svelta = 0.0, 3.0
    for _ in range(40):
        meta = 0.5 * (lenta + svelta)
        lenta, svelta = (meta, svelta) if cammina(meta)[-1] < n else (lenta, meta)
    f = cammina(svelta)
    f = np.maximum.accumulate(_media(np.concatenate([2 * f[0] - f[2:0:-1], f, 2 * f[-1] - f[-2:-4:-1]])[:, None], 2 / FPS)[2:-2, 0])
    f = np.clip(f + (i - f[0]) + (n - f[-1] - i + f[0]) * liscio(np.arange(n - i + 1) / (n - i)), i, n)
    return m.a(np.concatenate([np.arange(i), f, np.arange(n + 1, len(m.p))]) / FPS)


def in_punta(gradi):
    """Il tallone alzato di uno stivale: fa perno sulla punta, che resta a terra."""
    return dict(tallone=gradi, su=0.09 * np.sin(np.radians(gradi)))


def _attorno(asse, gradi):
    """Come `giro`, ma con un asse per ogni fotogramma."""
    asse = asse / np.maximum(np.linalg.norm(asse, axis=-1, keepdims=True), 1e-9)
    m = np.radians(np.broadcast_to(np.asarray(gradi, float), asse.shape[:-1])) * 0.5
    return np.concatenate([asse * np.sin(m)[..., None], np.cos(m)[..., None]], -1)


def _stendi(m, s, polso, ori, polo, w):
    """Braccio `s` col polso in `polso` e la mano voltata come `ori`, pesato `w` (0-1) fotogramma per fotogramma. La torsione dell'avambraccio si segue nel
    tempo: passando per mezzo giro non salta."""
    c, a, b, h = BRACCIO[s]
    gq, gp = m.mondo()
    prima = m.q.copy()
    qa, qb = _due_ossa(gp[:, a], polso, polo, L_BRACCIO, _PIEGA_GOMITO[s])
    d = qm(qm(qi(qb), ori), qi(CORPO.R[h]))
    gira = np.unwrap(2 * np.arctan2(d[:, 1], d[:, 3]))
    gira = gira - 2 * np.pi * np.round(np.median(gira[w > 0.5] if (w > 0.5).any() else gira) / (2 * np.pi))
    qb = qm(qb, giro((0, 1, 0), np.degrees(gira * 0.5)))
    m.q[:, a] = qn(qm(qi(gq[:, c]), qa))
    m.q[:, b] = qn(qm(qi(qa), qb))
    m.q[:, h] = qn(qm(qi(qb), ori))
    for o in (a, b, h):
        m.q[:, o] = slerp(prima[:, o], m.q[:, o], w)
    return m.cambiato()


def impugna(m, chiavi, sotto=0.16, gomito=(0.75, -0.60, 0.05)):
    """La mano sinistra sull'impugnatura, sotto la destra: chiavi [(t, 0..1), …]. Il gomito sta sempre dalla stessa parte del petto (`gomito`: sinistra,
    su, avanti), così non salta da un lato all'altro quando il braccio è quasi teso; la mano scivola attorno al manico fin dove il polso sta comodo; la
    spalla segue; dove la mano non tiene, il braccio resta quello del movimento."""
    w = np.clip(curva(chiavi, m.t), 0, 1)
    c, a, b, h = BRACCIO['L']
    r = O['hand_R']
    petto = O['chest']
    gq, gp = m.mondo()
    volta = verso(angoli(qm(gq[:, petto], qi(NEUTRO.gq[petto])))[0])
    lama, filo = qv(gq[:, r], PRESE[('R', A)]['lama']), qv(gq[:, r], PRESE[('R', A)]['filo'])
    meta = m.pugno('R') - lama * sotto
    meta = m.pugno('L') * (1 - w[:, None]) + meta * w[:, None]
    # la spalla si alza e si sporge verso l'impugnatura (le stesse regole di Posa)
    m.q[:, c] = slerp(m.q[:, c], np.broadcast_to(CORPO_SPALLE['L'], m.q[:, c].shape), w)
    m.cambiato()
    gq, gp = m.mondo()
    d = qv(qi(volta), meta - gp[:, a])
    dist = np.linalg.norm(d, axis=-1)
    lung = sum(L_BRACCIO)
    su = np.clip(np.degrees(np.arcsin(np.clip(d[:, 1] / np.maximum(dist, 1e-6), -1, 1))) + 10, 0, 90) * 0.33 * np.minimum(1.0, dist / lung) * w
    av = (np.clip(d[:, 2] / lung, -0.4, 1.0) * 17.0 + np.clip(-d[:, 0] / lung, 0, 1) * 14.0) * w
    g = qm(qm(volta, qm(giro((0, 0, 1), su), giro((0, 1, 0), -av))), qi(volta))
    m.q[:, c] = qn(qm(qi(gq[:, petto]), qm(g, gq[:, c])))
    m.cambiato()
    gq, gp = m.mondo()
    mia = PRESE[('L', A)]
    dritta = slerp(gq[:, h], _orienta(mia['lama'], mia['filo'], lama, filo), w)
    polo = qv(volta, np.asarray(gomito, float))
    # quanto la mano gira attorno al manico: il cammino più comodo, senza salti
    gradi = np.arange(-90, 91, 10.0)
    costo = []
    for k in gradi:
        ori = qm(_attorno(lama, k * w), dritta)
        polso = meta - qv(ori, PRESE[('L', 'fists')]['centro'])
        qa, qb = _due_ossa(gp[:, a], polso, polo, L_BRACCIO, _PIEGA_GOMITO['L'])
        tors, piega = torsione_polso('L', qb, ori)
        costo.append((np.abs(tors) / 80.0) ** 4 + (piega / 45.0) ** 2 + (k / 90.0) ** 2)
    costo = np.stack(costo, 1)
    salto = ((gradi[:, None] - gradi[None]) / 12.0) ** 2
    tot, da = costo[0].copy(), []
    for f in range(1, len(costo)):
        x = tot[None] + salto
        da.append(np.argmin(x, 1))
        tot = x.min(1) + costo[f]
    k = [int(np.argmin(tot))]
    for d_ in reversed(da):
        k.append(int(d_[k[-1]]))
    fi = _media(gradi[np.array(k[::-1])][:, None], 0.06)[:, 0]
    ori = qm(_attorno(lama, fi * w), dritta)
    polso = meta - qv(ori, PRESE[('L', 'fists')]['centro'])
    manca = np.linalg.norm(polso - gp[:, a], axis=-1) - lung
    m.manca = float(np.max(np.where(w > 0.99, manca, -1)))
    return _stendi(m, 'L', polso, ori, polo, np.clip(w * 4, 0, 1))


def guida(m, tempi, gomito=(-0.55, -0.80, -0.35), sfuma=0.05):
    """Fra il primo e l'ultimo dei `tempi` la destra non segue le giunture ma una strada diritta: il pugno e la lama passano da come stanno a quegli
    istanti senza giri (la punta di un affondo, la spada che si alza a punta in giù). `gomito`: da che parte sta, rispetto al petto."""
    f = [int(round(t * FPS)) for t in tempi]
    ks = np.array(f) / FPS
    gq, _ = m.mondo()
    h = O['hand_R']
    P, Q = m.pugno('R')[f], gq[f, h]
    t = np.clip(m.t, ks[0], ks[-1])
    pos = _hermite(ks, P, _pendenze(ks, P), t)
    ori = _spline_q(ks, Q, t)
    w = liscio((m.t - ks[0]) / sfuma) * liscio((ks[-1] - m.t) / sfuma)
    volta = verso(angoli(qm(gq[:, O['chest']], qi(NEUTRO.gq[O['chest']])))[0])
    return _stendi(m, 'R', pos - qv(ori, PRESE[('R', 'fists')]['centro']), ori, qv(volta, np.asarray(gomito, float)), w)


def _nastro(ks, v, t):
    """Per tutti i punti senza spigoli (Catmull-Rom). `_hermite` da sola si ferma dove la strada torna indietro: va bene per un corpo, non per un cappio."""
    d = np.empty_like(v)
    d[1:-1] = (v[2:] - v[:-2]) / (ks[2:] - ks[:-2])[:, None]
    d[0], d[-1] = (v[1] - v[0]) / (ks[1] - ks[0]), (v[-1] - v[-2]) / (ks[-1] - ks[-2])
    return _hermite(ks, v, d, np.clip(t, ks[0], ks[-1]))


def _filo(lama, gradi):
    """Dove guarda il filo di una spada inclinata da dritta fino a `lama` senza torcerla, e poi girata di `gradi` attorno a sé."""
    asse = np.stack([lama[:, 2], 0 * lama[:, 0], -lama[:, 0]], -1)
    q = qm(_attorno(lama, gradi), _attorno(asse, np.degrees(np.arccos(np.clip(lama[:, 1], -1, 1)))))
    return qv(q, np.array([0.0, 0.0, 1.0]))


def _gomito(m, volta, f, s='R'):
    """Da che parte sta il gomito al fotogramma `f`, visto dal petto: la direzione che `_stendi` vuole per rifare lo stesso braccio."""
    c, a, b, h = BRACCIO[s]
    gp = m.mondo()[1][f]
    su, giu = gp[b] - gp[a], gp[h] - gp[a]
    d = qv(qi(volta[f]), su - giu * (su @ giu) / (giu @ giu))
    return d / np.linalg.norm(d)


def conduci(m, strada, prima, dopo, gomiti, sfuma=0.03):
    """La destra porta la spada lungo una strada disegnata punto per punto: `strada` = [(t, pugno dalla spalla, lama, gradi del filo), …], `gomiti` =
    [(t, da che parte sta), …]. Agli istanti `prima` e `dopo` valgono il pugno e la lama che il movimento ha già, e al primo e all'ultimo anche il gomito:
    la strada entra ed esce liscia."""
    c, a, b, h = BRACCIO['R']
    pr = PRESE[('R', A)]
    gq, gp = m.mondo()
    f = [int(round(t * FPS)) for t in prima + dopo]
    lama, filo = qv(gq[f, h], pr['lama']), qv(gq[f, h], pr['filo'])
    dritto = _filo(lama, np.zeros(len(f)))
    gradi = np.degrees(np.arctan2(np.sum(np.cross(dritto, filo) * lama, -1), np.sum(dritto * filo, -1)))
    n = len(prima)
    for i, g in ((slice(0, n), strada[0][3]), (slice(n, None), strada[-1][3])):
        gradi[i] += 360 * np.round((g - gradi[i]) / 360)          # in un giro intero su sé stessi il filo ne fa uno anche lui
    ks = np.array([k / FPS for k in f[:n]] + [s[0] for s in strada] + [k / FPS for k in f[n:]])
    pugno, lama, gradi = (_nastro(ks, np.concatenate([x[:n], np.array([np.atleast_1d(s[j]) for s in strada], float), x[n:]]), m.t)
                          for j, x in ((1, m.pugno('R')[f] - gp[f, a]), (2, lama), (3, gradi[:, None])))
    lama = lama / np.linalg.norm(lama, axis=-1, keepdims=True)
    ori = _orienta(pr['lama'], pr['filo'], lama, _filo(lama, gradi[:, 0]))
    volta = verso(angoli(qm(gq[:, O['chest']], qi(NEUTRO.gq[O['chest']])))[0])
    tg, polo = zip((ks[0], _gomito(m, volta, f[0])), *gomiti, (ks[-1], _gomito(m, volta, f[-1])))
    polo = _nastro(np.array(tg), np.array(polo, float), m.t)
    w = liscio((m.t - ks[0]) / sfuma) * liscio((ks[-1] - m.t) / sfuma)
    return _stendi(m, 'R', gp[:, a] + pugno - qv(ori, PRESE[('R', 'fists')]['centro']), ori, qv(volta, polo / np.linalg.norm(polo, axis=-1, keepdims=True)), w)


def trema(m, da, a, quanto=1.0, volte=11.0, ossa=('chest', 'forearm_R')):
    """Un fremito che nasce e si spegne fra `da` e `a`: la forza che passa nel braccio."""
    t = m.t
    u = np.clip((t - da) / max(a - da, 1e-6), 0, 1)
    onda = np.sin(np.pi * u ** 0.6) ** 2 * quanto
    f = 2 * np.pi * volte * (t - da)
    for k, osso in enumerate(ossa):
        g = (0.5 if osso == 'chest' else 1.0) * onda
        m.ruota(osso, list(zip(t, zip(g * np.sin(f + k), g * 1.2 * np.sin(1.37 * f + 2 * k), 0 * t))), tieni=['head'] if osso == 'chest' else ())
    return m


def mulina(m, da, a, fase, giro_s, apre, centro=(-0.08, 0.46, 0.38), cerchio=0.15, gomito=(-0.80, -0.55, -0.10), sfuma=0.08):
    """La spada alta che rimescola l'aria sopra la testa, fra `da` e `a`: la lama fa un cono attorno alla verticale, avanti → destra → dietro → sinistra, ed è
    voltata in avanti a `fase` e ogni `giro_s` secondi. `apre` = [(t, gradi)…] quanto il cono è largo; `centro` del pugno rispetto alla spalla, `cerchio`
    quanto gira il pugno. La mano non si torce mai: il polso si piega solo da un lato e dall'altro."""
    c, sp, b, h = BRACCIO['R']
    gq, gp = m.mondo()
    volta = verso(angoli(qm(gq[:, O['chest']], qi(NEUTRO.gq[O['chest']])))[0])
    fi = 2 * np.pi * (fase - m.t) / giro_s
    largo = curva(apre, m.t)
    k = np.stack([np.sin(fi), 0 * fi, np.cos(fi)], -1)
    pr = PRESE[('R', A)]
    dritta = _orienta(pr['lama'], pr['filo'], np.array([0.0, 1.0, 0.0]), np.array([0.0, 0.0, 1.0]))
    ori = qm(_attorno(np.stack([k[:, 2], 0 * fi, -k[:, 0]], -1), largo), np.broadcast_to(dritta, (len(fi), 4)))
    pugno = gp[:, sp] + np.asarray(centro, float) + k * (cerchio * np.clip(largo / 40.0, 0, 1))[:, None]
    w = liscio((m.t - da) / sfuma) * liscio((a - m.t) / sfuma)
    return _stendi(m, 'R', pugno - qv(ori, PRESE[('R', 'fists')]['centro']), ori, qv(volta, np.asarray(gomito, float)), w)


def monta(chiavi, frusta=1.0, sotto=0.16, bacino=0.05, prende=0.14, lascia=0.18, gomito=(0.75, -0.60, 0.05), rette=(), destra=None, distese=()):
    """Dalle pose al gesto, come `componi`, più quello che serve a una spada pesante: il bacino non scatta mai (`peso`) e nelle pose con `due_mani()` la
    sinistra tiene davvero il manico (`impugna`): lo prende in `prende` secondi prima della prima, lo lascia in `lascia` dopo l'ultima. `rette`: gruppi
    (istanti, gomito) fra cui la destra va diritta (`guida`). `destra`: un ritocco alla mano destra (`mulina`, `conduci`) da fare prima che la sinistra
    prenda il manico. `distese`: i tratti da `distendi` (la carica, un ritorno lungo): lì dentro i tempi delle pose dicono solo l'ordine."""
    due = [k for k, x in enumerate(chiavi) if isinstance(x[1], Posa) and any('due' in v for v in x[1]._mani.values())]
    voci = {}
    for k in due:
        chiavi[k][1].dita('L', 'pugno')          # `due_mani()` porta la mano ma non la chiude
        chiavi[k][1].risolvi()
        voci[k] = chiavi[k][1]._mani.pop('L', None)      # None: la stessa posa ripetuta (una tenuta)
    m = componi(chiavi, frusta)
    for k in due:
        if voci[k] is not None:
            chiavi[k][1]._mani['L'] = voci[k]
    if destra:
        m = destra(m)
    for tempi, polo in rette:
        guida(m, tempi, polo)
    if due:
        w = []
        for i, k in enumerate(due):              # una presa per ogni tratto di pose consecutive a due mani
            if k == 0 or k - 1 not in due:
                w.append((max(0.0, chiavi[k][0] - prende), 1.0 if k == 0 else 0.0))
            w.append((chiavi[k][0], 1.0))
            if k + 1 < len(chiavi) and k + 1 not in due:
                w.append((min(chiavi[k][0] + lascia, chiavi[k + 1][0]), 0.0))
        impugna(m, sorted(set(w)), sotto, gomito)
    m = peso(m, bacino)
    for tratto in distese:
        m = distendi(m, *tratto)
    return m


@gesto('guardia_spada', A, anello=True)
def guardia_spada():
    return clip('ual1:Sword_Idle', A)


@gesto('spada_1', A, segni=[0.45], scia=[0.41, 0.58], libero=0.80)
def spada_1():
    """Fendente dall'alto a destra in basso a sinistra: la spada sale dietro la spalla, il corpo si torce e scarica col passo."""
    g = guardia(A)
    m = clip('ual1:Sword_Attack', A)
    # la fine del colpo si tiene; il movimento di partenza tornava su con un secondo colpo di rovescio (47 m/s): qui si torna in guardia passando bassi
    m = m.tempo([(0.0, 0.0), (0.27, 0.27), (0.345, 0.34), (0.45, 0.54), (0.70, 0.64), (0.76, 1.20)])
    # nel movimento di partenza l'affondo è lungo 1,4 m e scivola: qui avanza il piede davanti, quello dietro fa perno, il corpo scende meno
    m.sposta([(0.0, (0, 0, 0)), (0.32, (0, 0, -0.05)), (0.52, (0, 0.13, 0.26)), (0.62, (0, 0.13, 0.26)), (0.93, (0, 0, 0))], piedi=False)
    m.passi(g, [('L', 0.30, 0.45, 0.03, 0.42, 8), ('R', 0.34, 0.52, 0, 0, -38, 9), ('R', 0.64, 0.83, 0, 0), ('L', 0.72, 0.98, 0, 0)])
    # la spada finiva 13 cm sotto terra (mezzo metro, quelle lunghe dei gradi alti): braccio e polso si fermano prima, più larghi
    for osso in ('upper_arm_R', 'hand_R'):
        m.ruota(osso, [(0.0, (0, 0, 0)), (0.44, (0, 0, 0)), (0.57, (0, 0, -14)), (0.68, (0, 0, -14)), (0.93, (0, 0, 0))])
    m.dalla_guardia(g, 0.10).verso_guardia(g, 0.68)
    for osso, giri in (('upper_arm_R', (0, -18, -10)), ('hand_R', (0, -34, 0))):          # la punta non deve arare la terra
        m.ruota(osso, [(0.0, (0, 0, 0)), (0.70, (0, 0, 0)), (0.86, giri), (1.06, (0, 0, 0))])
    # la strada della spada: sale piano, respira un attimo dietro la spalla e scende restando indietro alla mano; la lama passa alta davanti, sennò
    # di spalle e dall'alto (la visuale di gioco) sta sulla linea dello sguardo e del taglio si vede un filo invece di una mezzaluna
    strada = [(0.21, (-0.45, 0.06, -0.51), (-0.85, 0.48, 0.23), -132), (0.25, (-0.33, 0.20, -0.51), (-0.74, 0.66, 0.08), -115), (0.29, (-0.30, 0.28, -0.53), (-0.55, 0.81, -0.18), -122),
              (0.325, (-0.38, 0.34, -0.49), (-0.25, 0.89, -0.39), -123), (0.355, (-0.48, 0.34, -0.34), (-0.04, 0.88, -0.47), -103), (0.38, (-0.53, 0.31, -0.13), (-0.24, 0.85, -0.46), -71),
              (0.405, (-0.50, 0.24, 0.14), (-0.57, 0.79, -0.22), -29), (0.43, (-0.38, 0.12, 0.41), (-0.69, 0.67, 0.28), 7), (0.455, (-0.18, 0.01, 0.58), (-0.36, 0.47, 0.80), 38),
              (0.48, (0.06, -0.09, 0.62), (0.33, 0.19, 0.92), 64), (0.505, (0.29, -0.18, 0.55), (0.80, -0.14, 0.58), 85), (0.535, (0.47, -0.26, 0.37), (0.91, -0.40, 0.10), 107),
              (0.565, (0.56, -0.31, 0.17), (0.87, -0.49, -0.10), 127)]
    gomiti = [(0.21, (-0.16, -0.31, -0.94)), (0.38, (-0.38, -0.41, -0.83)), (0.42, (-0.47, -0.52, -0.71)), (0.46, (-0.52, -0.57, -0.63)), (0.50, (-0.60, -0.50, -0.62)), (0.55, (-0.65, -0.38, -0.67))]
    return conduci(distendi(peso(m), 0.0, 0.35, frena=0.05), strada, [0.15, 0.1667], [0.60, 0.6333], gomiti)


@gesto('spada_2', A, segni=[0.51], scia=[0.40, 0.65], libero=0.87)
def spada_2():
    """Rovescio: la spada va a nascondersi oltre il fianco sinistro, come nel fodero, e torna larga verso destra aprendo il petto."""
    g = guardia(A)
    passa = Posa(g).bacino(sinistra=0.03, su=-0.05, avanti=-0.02, gira=-4, china=-2).busto(gira=4, avanti=20, piega=4)
    passa.mano('R', (0.12, -0.50, 0.34), lama=(0.60, -0.22, 0.77), filo=(0.10, -0.97, -0.20)).mano('L', (0.16, -0.42, 0.22), dita=(-0.2, -0.3, 0.9)).dita('L', 'morbida')
    # raccolta sul fianco sinistro: il peso sul piede avanti, la mano sinistra dove starebbe il fodero
    carica = Posa(g).bacino(sinistra=0.09, su=-0.12, avanti=-0.03, gira=22, china=4).busto(gira=58, avanti=25, piega=10)
    carica.mano('R', (0.47, -0.42, 0.00), lama=(0.70, 0.02, -0.71), filo=(0.71, 0.0, 0.70)).mano('L', (0.08, -0.52, -0.04), dita=(-0.5, -0.2, 0.8)).dita('L', 'pugno')
    carica.piede('R', 0.0, 0.0, gira=-30, **in_punta(26))
    # il bacino è già partito, il petto è ancora avvolto; i piedi si scambiano in un saltello: il destro passa davanti, il sinistro va a cercare terra dietro
    parte = Posa(carica).bacino(sinistra=-0.04, su=0.05, avanti=0.13, gira=4, china=4).busto(gira=60, avanti=25, piega=8)
    parte.mano('R', (0.47, -0.40, -0.02), lama=(0.62, 0.04, -0.78), filo=(0.78, 0.0, 0.62)).mano('L', (0.10, -0.52, -0.04), dita=(-0.5, -0.2, 0.8))
    parte.piede('R', -0.08, 0.40, su=0.10, gira=-24, tallone=12).piede('L', 0.0, -0.12, su=0.07, gira=-6, tallone=14)
    colpo = Posa(g).bacino(sinistra=-0.05, su=-0.11, avanti=0.29, gira=-18, china=6).busto(gira=-8, avanti=24, piega=-6)
    colpo.mano('R', (0.04, -0.12, 0.67), lama=(0.22, 0.05, 0.97), filo=(-0.96, 0.15, 0.22)).mano('L', (0.54, -0.30, -0.26), dita=(0.8, -0.3, -0.5)).dita('L', 'aperta')
    colpo.piede('R', -0.22, 0.92, gira=-28).piede('L', -0.02, -0.46, gira=-20, **in_punta(20))
    segue = Posa(colpo).bacino(sinistra=-0.06, su=-0.05, avanti=0.05, gira=-44, china=6).busto(gira=-64, avanti=14, piega=-16)
    segue.mano('R', (-0.67, 0.08, 0.10), lama=(-0.98, 0.14, 0.05), filo=(-0.05, 0.15, -0.98)).mano('L', (0.66, -0.12, -0.14), dita=(0.9, 0.0, -0.3)).dita('L', 'aperta')
    segue.piede('L', -0.01, -0.08, gira=-14, su=0.02, tallone=8)
    fine = Posa(segue).bacino(sinistra=-0.01, su=0.01, gira=-48, china=2).busto(gira=-72, avanti=14, piega=-16)
    fine.mano('R', (-0.66, 0.00, -0.02), lama=(-0.93, 0.02, -0.36), filo=(0.36, 0.0, -0.93)).mano('L', (0.64, -0.20, -0.08), dita=(0.9, -0.1, -0.1))
    torna = Posa(g).bacino(sinistra=-0.03, su=-0.07, avanti=0.09, gira=-16, china=2).busto(gira=-30, avanti=18, piega=-4)
    torna.mano('R', (-0.44, -0.34, 0.24), lama=(-0.82, -0.16, 0.55), filo=(-0.10, -0.95, -0.30)).mano('L', (0.44, -0.32, 0.06), dita=(0.6, -0.3, 0.6)).dita('L', 'morbida')
    torna.piede('R', -0.10, 0.28, su=0.09, gira=-26, tallone=14).piede('L', -0.03, -0.44, gira=-24, **in_punta(12))
    posa = Posa(g).bacino(sinistra=0.0, su=-0.03, avanti=0.02, gira=-6, china=0).busto(gira=-10, avanti=14, piega=0)
    posa.mano('R', (-0.30, -0.52, 0.10), lama=(-0.78, -0.30, 0.55)).mano('L', (0.36, -0.40, 0.14), dita=(0.4, -0.4, 0.7)).dita('L', 'morbida')
    posa.piede('R', 0.0, 0.0, gira=0).piede('L', -0.02, -0.16, su=0.06, gira=-8, tallone=10)
    return monta([(0.0, g), (0.21, passa), (0.36, carica), (0.43, parte), (0.51, colpo), (0.61, segue), (0.75, fine, 'ferma'), (0.96, torna), (1.09, posa), (1.22, g)], distese=[(0.0, 0.383, 0.17, 0.08)])


@gesto('spada_3', A, segni=[0.50], scia=[0.39, 0.62], libero=0.88)
def spada_3():
    """A due mani: la spada gira lenta attorno alla schiena, da destra a sinistra, risale sopra la spalla e scende davanti con tutto il peso; le ginocchia
    cedono sotto il colpo. Il giro serve a chi guarda da dietro: un colpo calato a piombo lascia solo un filo di luce, questo apre una mezzaluna."""
    g = guardia(A)
    # il peso va indietro e a destra insieme alla lama; la sinistra passa davanti al petto a cercare il manico
    alza = Posa(g).bacino(sinistra=-0.02, su=-0.05, avanti=-0.05, gira=-20, china=-4).busto(gira=-26, avanti=4, piega=-2)
    alza.mano('R', (-0.18, 0.01, 0.09), lama=(-0.86, 0.44, -0.26)).mano('L', (-0.12, -0.16, 0.42), dita=(-0.6, 0.3, 0.6)).dita('L', 'morbida')
    # tutto il corpo è un arco: tallone su, petto aperto, i pugni sopra la nuca, la lama che passa dietro la schiena
    carica = Posa(g).bacino(sinistra=0.0, su=0.05, avanti=-0.09, gira=-8, china=-12).busto(gira=4, avanti=-12, piega=7)
    carica.mano('R', (0.28, 0.45, 0.0), lama=(0.01, -0.12, -0.99), filo=(0.0, 0.99, -0.12)).due_mani()
    carica.piede('L', 0.0, 0.03, su=0.03, tallone=14).testa(gira=-4, avanti=4)
    # il bacino e il petto sono già caduti in avanti, le mani passano sopra la fronte e la lama è ancora dietro la spalla sinistra
    alto = Posa(g).bacino(sinistra=0.01, su=0.02, avanti=0.10, gira=-7, china=-2).busto(gira=4, avanti=4, piega=7)
    alto.mano('R', (0.36, 0.27, 0.31), lama=(0.47, 0.66, -0.59), filo=(0.43, 0.55, 0.72)).due_mani()
    alto.piede('L', 0.0, 0.20, su=0.06, punta=8).piede('R', 0.0, 0.0, gira=-34, **in_punta(16))
    colpo = Posa(g).bacino(sinistra=0.0, su=-0.13, avanti=0.20, gira=-6, china=12).busto(gira=-10, avanti=32, piega=-2)
    colpo.mano('R', (0.18, -0.14, 0.62), lama=(0.05, 0.06, 1.0), filo=(-0.54, -0.84, 0.07)).due_mani()
    colpo.piede('L', 0.0, 0.30).piede('R', 0.0, 0.0, gira=-30, **in_punta(24))
    segue = Posa(colpo).bacino(sinistra=-0.02, su=-0.12, avanti=0.04, gira=-14, china=20).busto(gira=-26, avanti=46, piega=-10)
    segue.mano('R', (0.02, -0.56, 0.36), lama=(-0.44, -0.30, 0.85), filo=(-0.40, -0.80, -0.45)).due_mani()
    segue.piede('R', 0.0, 0.0, gira=-28, **in_punta(34))
    fine = Posa(segue).bacino(su=0.02, avanti=0.0, gira=-16, china=18).busto(gira=-30, avanti=43, piega=-10)
    fine.mano('R', (0.0, -0.54, 0.36), lama=(-0.52, -0.26, 0.81), filo=(-0.40, -0.80, -0.45)).due_mani()
    # il giro punto per punto (pugno dalla spalla, lama, gradi del filo): 12 m/s per un terzo di secondo, poi scatta
    strada = [(0.06, (-0.28, -0.50, -0.24), (-0.95, -0.24, 0.18), -84), (0.12, (-0.25, -0.24, -0.08), (-0.99, 0.12, 0.05), -43), (0.18, (-0.17, 0.0, 0.10), (-0.86, 0.44, -0.26), 10),
              (0.235, (-0.02, 0.25, 0.16), (-0.64, 0.36, -0.67), 52), (0.285, (0.14, 0.44, 0.06), (-0.36, 0.04, -0.93), 65), (0.33, (0.28, 0.47, 0.0), (0.0, -0.11, -0.99), 58),
              (0.37, (0.38, 0.44, 0.08), (0.26, 0.14, -0.96), 43), (0.41, (0.38, 0.32, 0.27), (0.45, 0.56, -0.69), 24), (0.44, (0.34, 0.16, 0.43), (0.42, 0.90, -0.14), 4),
              (0.47, (0.25, -0.04, 0.53), (0.20, 0.69, 0.69), -17)]
    gomiti = [(0.12, (-0.17, -0.45, -0.88)), (0.20, (-0.42, -0.80, -0.43)), (0.28, (-0.74, -0.67, 0.02)), (0.37, (-0.85, -0.49, 0.20)), (0.43, (-0.71, -0.69, -0.11)), (0.50, (-0.21, -0.59, -0.78))]
    return monta([(0.0, g), (0.18, alza), (0.33, carica), (0.42, alto), (0.50, colpo), (0.59, segue), (0.72, fine, 'ferma'), (1.22, g)], prende=0.15,
                 destra=lambda m: conduci(m, strada, [0.0], [0.50, 0.59], gomiti))


@gesto('squarcio', A, segni=[0.37], scia=[0.27, 0.51], libero=0.73)
def squarcio():
    """Il colpo base: la spada tirata indietro larga, la mano sinistra che prende la mira, poi una spazzata da destra a sinistra che volta tutto il petto."""
    g = guardia(A)
    carica = Posa(g).bacino(sinistra=-0.06, su=-0.08, avanti=-0.07, gira=-48, china=2).busto(gira=-80, avanti=12, piega=-10)
    carica.mano('R', (-0.56, 0.03, -0.34), lama=(-0.84, 0.26, -0.48), filo=(-0.50, 0.0, 0.86)).mano('L', (0.02, -0.04, 0.68), dita=(0, 0.3, 1), pollice=(-0.4, 1, 0)).dita('L', 'aperta')
    carica.piede('L', 0.0, 0.02, gira=2, punta=10)
    parte = Posa(carica).bacino(sinistra=0.03, su=-0.01, avanti=0.09, gira=-26, china=4).busto(gira=-76, avanti=15, piega=-8)
    parte.mano('R', (-0.60, 0.0, -0.26), lama=(-0.93, 0.16, -0.32), filo=(-0.33, 0.0, 0.94)).mano('L', (0.10, -0.08, 0.64), dita=(0.1, 0.3, 1), pollice=(-0.4, 1, 0))
    parte.piede('L', 0.04, 0.18, su=0.04, gira=10)
    colpo = Posa(g).bacino(sinistra=0.05, su=-0.13, avanti=0.18, gira=2, china=8).busto(gira=6, avanti=22, piega=4)
    colpo.mano('R', (0.0, -0.12, 0.70), lama=(-0.10, 0.0, 0.99), filo=(0.99, 0.0, 0.10)).mano('L', (0.38, -0.22, -0.30), dita=(0.6, -0.2, -0.8)).dita('L', 'aperta')
    colpo.piede('L', 0.06, 0.26, gira=14).piede('R', 0.0, 0.0, gira=-24, **in_punta(20))
    segue = Posa(colpo).bacino(sinistra=0.03, su=-0.02, avanti=0.02, gira=24, china=8).busto(gira=56, avanti=20, piega=12)
    segue.mano('R', (0.64, -0.10, 0.30), lama=(0.96, 0.10, 0.26), filo=(0.26, 0.0, -0.96)).mano('L', (0.22, -0.24, -0.60), dita=(0.2, -0.2, -0.9))
    segue.piede('R', 0.0, 0.0, gira=-14, **in_punta(36))
    fine = Posa(segue).bacino(su=0.0, gira=28, china=6).busto(gira=64, avanti=20, piega=12)
    fine.mano('R', (0.65, -0.06, 0.20), lama=(0.97, 0.22, 0.06), filo=(0.06, 0.0, -0.97)).mano('L', (0.20, -0.28, -0.58), dita=(0.2, -0.3, -0.9))
    torna = Posa(g).bacino(sinistra=0.02, su=-0.04, avanti=0.07, gira=-2, china=-2).busto(gira=6, avanti=14, piega=2)
    torna.mano('R', (0.06, 0.18, 0.50), lama=(0.10, 0.90, 0.42), filo=(-0.6, -0.3, 0.7)).mano('L', (0.30, -0.36, 0.10), dita=(0.1, -0.3, 0.9)).dita('L', 'morbida')
    return monta([(0.0, g), (0.20, carica), (0.28, parte), (0.37, colpo), (0.47, segue), (0.58, fine, 'ferma'), (0.80, torna), (1.05, g)], distese=[(0.0, 0.217), (0.58, 1.05, 0.10, 0.15)])


@gesto('fendente', A, segni=[0.50], scia=[0.36, 0.66], libero=0.90, intero=0.62)
def fendente():
    """Fendente Rotante: volta le spalle al nemico e il corpo si avvolge attorno alla spada, che resta quasi ferma nell'aria finché non gli è rimasta
    indietro, contro il fianco sinistro; lì la molla scatta e la lama fa tutto il giro in due decimi, sempre più larga: colpisce chiunque gli stia attorno."""
    g = guardia(A)
    raccoglie = Posa(g).bacino(sinistra=0.05, su=-0.09, avanti=0.04, gira=-34, china=2).busto(gira=-50, avanti=22, piega=2)
    raccoglie.mano('R', (-0.24, -0.54, 0.02), lama=(-0.95, -0.25, 0.20)).mano('L', (0.10, -0.40, 0.30), dita=(-0.6, -0.2, 0.7)).dita('L', 'morbida').testa(gira=-10, avanti=10)
    raccoglie.piede('L', 0.0, 0.0, gira=-24)
    volta = Posa(g).bacino(sinistra=0.12, su=-0.13, avanti=0.13, gira=-104, china=4).busto(gira=-106, avanti=22, piega=0)
    volta.mano('R', (-0.40, -0.45, -0.22), lama=(-0.90, -0.10, 0.42)).mano('L', (-0.24, -0.44, -0.10), dita=(-0.9, -0.2, -0.3)).dita('L', 'pugno').testa(gira=-60, avanti=8)
    volta.piede('L', 0.0, 0.0, gira=-108).piede('R', 0.32, 0.18, su=0.14, gira=-116)
    dietro = Posa(g).bacino(sinistra=0.13, su=-0.15, avanti=0.19, gira=-232, china=4).busto(gira=-228, avanti=20, piega=0)
    dietro.mano('R', (-0.02, -0.36, -0.52), lama=(-0.26, 0.0, -0.97)).mano('L', (0.10, -0.46, 0.06), dita=(0.8, -0.2, 0.3)).dita('L', 'pugno').testa(gira=-288, avanti=8)
    dietro.piede('L', 0.0, 0.0, gira=-232).piede('R', 0.40, 0.62, su=0.13, gira=-240)
    colpo = Posa(g).bacino(sinistra=0.05, su=-0.19, avanti=0.12, gira=-338, china=6).busto(gira=-338, avanti=20, piega=-4)
    colpo.mano('R', (0.06, -0.12, 0.69), lama=(0.10, 0.02, 0.99), filo=(-0.99, 0.0, 0.10)).mano('L', (0.44, -0.26, -0.40), dita=(0.7, -0.2, -0.7)).dita('L', 'aperta').testa(gira=-358, avanti=8)
    colpo.piede('L', 0.0, 0.0, gira=-338).piede('R', -0.05, 0.24, su=0.08, gira=-350)
    segue = Posa(g).bacino(sinistra=-0.04, su=-0.21, avanti=0.02, gira=-384, china=6).busto(gira=-414, avanti=22, piega=-12)
    segue.mano('R', (-0.70, 0.04, 0.06), lama=(-0.99, 0.10, 0.0), filo=(0.0, 0.0, -1.0)).mano('L', (0.66, -0.14, -0.12), dita=(0.9, 0.0, -0.3)).dita('L', 'aperta').testa(gira=-366, avanti=9)
    segue.piede('L', 0.0, 0.0, gira=-366).piede('R', -0.24, -0.02, gira=-400)
    fine = Posa(segue).bacino(su=-0.01, sinistra=-0.01, gira=-388, china=5).busto(gira=-422, avanti=22, piega=-13)
    fine.mano('R', (-0.68, -0.04, -0.08), lama=(-0.94, -0.02, -0.34), filo=(0.34, 0.0, -0.94)).mano('L', (0.64, -0.22, -0.06), dita=(0.9, 0.0, -0.1))
    # la spada punto per punto (pugno dalla spalla, lama, gradi del filo): 5 m/s mentre lui si volta, poi 15, 25, 40
    strada = [(0.07, (-0.27, -0.56, -0.22), (-0.94, -0.29, 0.20), -110), (0.12, (-0.31, -0.53, -0.02), (-0.93, -0.24, 0.29), -110), (0.17, (-0.40, -0.49, 0.07), (-0.88, -0.17, 0.43), -121),
              (0.23, (-0.46, -0.45, -0.08), (-0.91, -0.10, 0.40), -151), (0.29, (-0.23, -0.42, -0.34), (-0.99, -0.05, -0.16), -200), (0.35, (0.19, -0.39, -0.37), (-0.46, -0.02, -0.89), -264),
              (0.40, (0.39, -0.33, -0.14), (0.53, 0.0, -0.85), -325), (0.44, (0.33, -0.26, 0.15), (1.00, 0.02, -0.02), -374), (0.475, (0.09, -0.19, 0.40), (0.61, 0.04, 0.79), -417),
              (0.505, (-0.19, -0.14, 0.50), (-0.12, 0.05, 0.99), -456)]
    gomiti = [(0.10, (0.03, -0.22, -0.97)), (0.17, (-0.08, -0.48, -0.87)), (0.25, (-0.10, -0.69, -0.71)), (0.33, (-0.10, -0.85, -0.51)), (0.42, (-0.06, -0.95, -0.32)), (0.50, (0.32, -0.95, -0.08))]
    return monta([(0.0, g), (0.13, raccoglie), (0.245, volta), (0.405, dietro), (0.525, colpo), (0.625, segue), (0.76, fine, 'ferma'), (1.27, g)],
                 destra=lambda m: conduci(m, strada, [0.0], [0.525, 0.625], gomiti))


@gesto('affondo_ira', A, segni=[0.49], scia=[0.39, 0.59], libero=0.89)
def affondo_ira():
    """Affondo dell'Ira: di profilo, la spada tirata indietro alla spalla e già puntata; poi il corpo si allunga tutto dietro la punta e ci resta."""
    g = guardia(A)
    punta = Posa(g).bacino(sinistra=-0.04, su=-0.05, avanti=-0.08, gira=-42, china=0).busto(gira=-54, avanti=12, piega=-2)
    punta.mano('R', (-0.20, -0.26, 0.18), lama=(-0.24, 0.06, 0.96)).mano('L', (0.04, -0.20, 0.54), dita=(-0.2, 0.2, 1.0), pollice=(-0.5, 0.8, 0)).dita('L', 'due')
    punta.piede('R', -0.02, -0.10, su=0.03, gira=-50)
    # il piede dietro è andato a cercare terra più lontano: tutto il peso lì, il petto di fianco, il gomito destro alto dietro la spalla, e due dita
    # della sinistra che segnano il bersaglio sopra la lama
    carica = Posa(g).bacino(sinistra=-0.08, su=-0.14, avanti=-0.22, gira=-60, china=2).busto(gira=-78, avanti=8, piega=-10)
    carica.mano('R', (-0.30, -0.08, 0.02), lama=(0.10, -0.04, 1.0), gomito=(-0.75, 0.10, -0.70)).mano('L', (-0.02, -0.02, 0.70), dita=(-0.05, 0.05, 1.0), pollice=(-0.4, 0.9, 0)).dita('L', 'due')
    carica.piede('L', 0.0, 0.0, gira=0, punta=14).piede('R', -0.02, -0.20, gira=-56).testa(gira=-6, avanti=10)
    parte = Posa(g).bacino(sinistra=-0.03, su=-0.18, avanti=0.08, gira=-40, china=6).busto(gira=-70, avanti=16, piega=-6)
    parte.mano('R', (-0.24, -0.28, 0.20), lama=(0.09, 0.05, 1.0), gomito=(-0.75, -0.30, -0.60)).mano('L', (0.06, -0.06, 0.68), dita=(0.05, 0.0, 1.0), pollice=(-0.4, 0.9, 0)).dita('L', 'due')
    parte.piede('L', 0.0, 0.30, su=0.07, gira=2, punta=12).piede('R', -0.02, -0.20, gira=-50, **in_punta(8)).testa(gira=-4, avanti=8)
    colpo = Posa(g).bacino(sinistra=0.0, su=-0.28, avanti=0.42, gira=10, china=14).busto(gira=36, avanti=30, piega=2)
    colpo.mano('R', (0.10, -0.04, 0.72), lama=(0.02, 0.06, 1.0), filo=(0.0, -1.0, 0.06)).mano('L', (0.40, 0.06, -0.58), dita=(0.5, 0.1, -0.85)).dita('L', 'aperta')
    colpo.piede('L', 0.0, 0.56, gira=2).piede('R', -0.02, -0.20, gira=-38, **in_punta(20)).testa(gira=0, avanti=4)
    oltre = Posa(colpo).bacino(sinistra=0.0, su=-0.02, avanti=0.06, gira=16, china=16).busto(gira=46, avanti=33, piega=3)
    oltre.mano('R', (0.10, -0.03, 0.73), lama=(0.0, 0.07, 1.0), filo=(0.0, -1.0, 0.07)).mano('L', (0.36, 0.14, -0.60), dita=(0.4, 0.2, -0.85)).dita('L', 'aperta')
    oltre.piede('R', 0.0, 0.0, gira=-36, **in_punta(24)).testa(gira=0, avanti=4)
    fine = Posa(oltre).bacino(su=0.01, avanti=-0.02, gira=13, china=14).busto(gira=42, avanti=31, piega=3)
    fine.mano('R', (0.10, -0.05, 0.72), lama=(0.0, 0.04, 1.0), filo=(0.0, -1.0, 0.04)).mano('L', (0.40, 0.08, -0.58), dita=(0.5, 0.1, -0.85)).testa(gira=0, avanti=5)
    # si spinge via dal piede davanti e torna col corpo, prima ancora che si abbassi la spada
    torna = Posa(g).bacino(sinistra=-0.02, su=-0.10, avanti=0.08, gira=-8, china=4).busto(gira=-10, avanti=20, piega=2)
    torna.mano('R', (-0.10, -0.36, 0.48), lama=(-0.36, -0.06, 0.93)).mano('L', (0.34, -0.36, -0.10), dita=(0.4, -0.4, 0.5)).dita('L', 'morbida')
    torna.piede('L', 0.0, 0.20, su=0.07, gira=2, punta=6).piede('R', -0.02, -0.16, gira=-42, **in_punta(8))
    return monta([(0.0, g), (0.19, punta), (0.32, carica), (0.40, parte), (0.49, colpo), (0.56, oltre), (0.70, fine, 'ferma'), (0.97, torna), (1.32, g)], bacino=0.07, rette=[((0.19, 0.32, 0.40, 0.49, 0.56, 0.70), (-0.75, -0.25, -0.60))],
                 distese=[(0.0, 0.25)])


@gesto('lama_tuono', A, segni=[0.53], scia=[0.42, 0.63], libero=0.93)
def lama_tuono():
    """Lama del Tuono: la spada dritta al cielo a chiamare il fulmine, tutto il corpo in punta di piedi; poi la abbassa davanti come un comando."""
    g = guardia(A)
    sale = Posa(g).bacino(sinistra=0.02, su=0.02, avanti=0.02, gira=-22, china=-6).busto(gira=-30, avanti=6, piega=2)
    sale.mano('R', (-0.22, 0.02, 0.44), lama=(-0.30, 0.90, 0.30), filo=(0.1, -0.3, 0.95)).mano('L', (0.22, -0.52, 0.18), dita=(0.4, -0.8, 0.4)).dita('L', 'aperta')
    cielo = Posa(g).bacino(sinistra=0.05, su=0.14, avanti=0.04, gira=-30, china=-10).busto(gira=-44, avanti=-10, piega=8)
    cielo.mano('R', (-0.04, 0.70, 0.08), lama=(0.0, 1.0, 0.04), filo=(0.0, -0.04, 1.0)).mano('L', (0.34, -0.56, -0.12), dita=(0.6, -0.75, -0.2)).dita('L', 'aperta')
    cielo.piede('R', 0.06, 0.16, gira=-40, **in_punta(24)).piede('L', 0.0, 0.0, gira=0, **in_punta(10)).testa(gira=-10, avanti=-26)
    tiene = Posa(cielo).bacino(su=0.03, avanti=0.03, gira=-31, china=-11).busto(gira=-46, avanti=-12, piega=9)
    tiene.mano('R', (-0.03, 0.715, 0.02), lama=(0.04, 1.0, -0.06), filo=(0.0, 0.06, 1.0)).mano('L', (0.38, -0.54, -0.16), dita=(0.65, -0.7, -0.25)).testa(gira=-8, avanti=-24)
    colpo = Posa(g).bacino(sinistra=0.0, su=-0.08, avanti=0.22, gira=0, china=8).busto(gira=22, avanti=20, piega=0)
    colpo.mano('R', (0.05, -0.01, 0.73), lama=(0.0, 0.03, 1.0), filo=(0.0, -1.0, 0.03)).mano('L', (0.34, -0.36, -0.44), dita=(0.5, -0.4, -0.75)).dita('L', 'aperta')
    colpo.piede('L', 0.0, 0.34, gira=2).piede('R', 0.0, 0.0, gira=-34, **in_punta(20)).testa(gira=0, avanti=6)
    segue = Posa(colpo).bacino(su=-0.08, avanti=0.05, gira=4, china=10).busto(gira=30, avanti=24, piega=0)
    segue.mano('R', (0.06, -0.12, 0.71), lama=(-0.02, -0.10, 0.99), filo=(0.0, -0.99, -0.10)).mano('L', (0.34, -0.32, -0.48), dita=(0.5, -0.3, -0.8)).testa(gira=0, avanti=6)
    fine = Posa(segue).bacino(su=0.01, avanti=-0.01, gira=2, china=9).busto(gira=27, avanti=21, piega=0)
    fine.mano('R', (0.05, -0.05, 0.72), lama=(-0.02, -0.02, 1.0), filo=(0.0, -1.0, -0.02)).mano('L', (0.36, -0.34, -0.45), dita=(0.5, -0.35, -0.78)).testa(gira=0, avanti=6)
    m = monta([(0.0, g), (0.23, sale), (0.36, cielo), (0.42, tiene), (0.525, colpo), (0.60, segue), (0.71, fine), (0.82, fine, 'ferma'), (1.37, g)], bacino=0.07, distese=[(0.0, 0.40, 0.17, 0.08)])
    # il fulmine passa per il braccio, prima dal cielo e poi verso il nemico
    return trema(trema(m, 0.34, 0.45, 0.9), 0.54, 1.05, 1.1)


@gesto('radici_monte', A, segni=[0.48], scia=[0.39, 0.49], libero=0.88, intero=0.60, mano='piede_L')
def radici_monte():
    """Radici del Monte: la gamba sinistra si alza larga di fianco, la spada levata a punta in giù; il piede batte, le due mani piantano la lama e lui ci mette
    radici, largo e basso, ginocchia e gomiti in fuori. (`controlla.py` avvisa che l'arma va sotto terra: è piantata apposta.)"""
    g = guardia(A)
    prende = Posa(g).bacino(sinistra=-0.10, su=0.02, avanti=-0.02, gira=-14, china=-3).busto(gira=-18, avanti=6, piega=-3)
    prende.mano('R', (-0.02, -0.18, 0.40), lama=(-0.02, -0.86, 0.50), filo=(0.66, 0.36, 0.66), gomito=(-0.75, 0.50, -0.10)).mano('L', (0.08, -0.06, 0.44), dita=(-0.6, -0.2, 0.8), gomito=(0.80, 0.30, 0.0)).dita('L', 'aperta')
    prende.piede('L', 0.06, -0.12, su=0.20, gira=38, tallone=14)
    alto = Posa(g).bacino(sinistra=-0.24, su=0.10, avanti=-0.05, gira=4, china=-6, piega=-14).busto(gira=-2, avanti=-4, piega=-18)
    alto.mano('R', (0.16, 0.20, 0.38), lama=(0.0, -0.95, 0.30), filo=(0.77, 0.19, 0.61), gomito=(-0.75, 0.65, -0.10)).due_mani()
    alto.piede('L', 0.36, -0.20, su=0.55, gira=72, tallone=12).piede('R', 0.0, 0.10, gira=-34).testa(gira=0, avanti=2)
    colpo = Posa(g).bacino(sinistra=-0.02, su=-0.18, avanti=0.02, gira=0, china=2).busto(gira=0, avanti=14, piega=0)
    colpo.mano('R', (0.17, -0.38, 0.42), lama=(0.0, -0.99, 0.10), filo=(0.70, 0.07, 0.71), gomito=(-0.75, 0.65, -0.10)).due_mani()
    colpo.piede('L', 0.24, -0.08, gira=42).piede('R', -0.14, 0.14, gira=-48).testa(gira=0, avanti=12)
    radici = Posa(colpo).bacino(su=-0.18, avanti=0.0, gira=0, china=4).busto(gira=0, avanti=22, piega=0)
    radici.mano('R', (0.17, -0.34, 0.44), lama=(0.0, -0.99, 0.12), filo=(0.70, 0.07, 0.71), gomito=(-0.75, 0.65, -0.10)).due_mani().testa(gira=0, avanti=14)
    fine = Posa(radici).bacino(su=0.03, avanti=0.0, gira=0, china=0).busto(gira=0, avanti=12, piega=0)
    fine.mano('R', (0.17, -0.38, 0.44), lama=(0.0, -0.99, 0.12), filo=(0.70, 0.07, 0.71), gomito=(-0.75, 0.65, -0.10)).due_mani().testa(gira=0, avanti=2)
    return monta([(0.0, g), (0.23, prende), (0.355, alto), (0.48, colpo), (0.57, radici), (0.74, fine), (0.88, fine, 'ferma'), (1.32, g)],
                 gomito=(0.75, 0.65, -0.10), bacino=0.06, lascia=0.24, rette=[((0.23, 0.355, 0.48, 0.57, 0.74, 0.88), (-0.75, 0.65, -0.10))],
                 distese=[(0.0, 0.30)])


@gesto('martello_monte', A, segni=[0.52], scia=[0.40, 0.64], libero=0.94, intero=0.72)
def martello_monte():
    """Martello del Monte: si accovaccia caricandosi la spada sulla spalla destra come una mazza, salta, resta un istante sospeso e cala tutto il peso di
    traverso, verso il ginocchio sinistro (a piombo, da dietro non si vedrebbe); atterra largo e resta giù col colpo."""
    g = guardia(A)
    schiaccia = Posa(g).bacino(sinistra=-0.03, su=-0.15, avanti=-0.04, gira=-22, china=6).busto(gira=-32, avanti=24, piega=-4)
    schiaccia.mano('R', (-0.21, -0.03, 0.06), lama=(-0.87, 0.32, -0.38)).mano('L', (-0.14, -0.12, 0.40), dita=(-0.7, 0.4, 0.5)).dita('L', 'morbida')
    stacca = Posa(g).bacino(sinistra=0.0, su=0.11, avanti=0.02, gira=-18, china=-4).busto(gira=-28, avanti=2, piega=-2)
    stacca.mano('R', (-0.12, 0.39, 0.05), lama=(-0.47, 0.08, -0.88), filo=(0.0, 1.0, 0.09)).due_mani()
    stacca.piede('L', 0.0, 0.0, su=0.06, tallone=40).piede('R', 0.0, 0.0, su=0.06, gira=-34, tallone=40)
    cima = Posa(g).bacino(sinistra=0.0, su=0.29, avanti=0.08, gira=-14, china=-14).busto(gira=-22, avanti=-18, piega=-6)
    cima.mano('R', (-0.07, 0.55, 0.10), lama=(-0.40, 0.06, -0.91), filo=(0.0, 1.0, 0.06)).due_mani()          # accanto alla testa, non sopra
    cima.piede('L', 0.02, -0.10, su=0.30, gira=6, tallone=40).piede('R', -0.02, 0.10, su=0.36, gira=-24, tallone=55).testa(gira=0, avanti=6)
    cala = Posa(g).bacino(sinistra=0.0, su=0.14, avanti=0.18, gira=-10, china=4).busto(gira=-20, avanti=14, piega=-6)
    cala.mano('R', (0.0, 0.31, 0.31), lama=(-0.62, 0.53, -0.58), filo=(-0.10, 0.70, 0.70)).due_mani()
    cala.piede('L', 0.06, 0.14, su=0.14, gira=10, punta=4).piede('R', -0.06, 0.30, su=0.16, gira=-26, tallone=20).testa(gira=0, avanti=14)
    colpo = Posa(g).bacino(sinistra=0.0, su=-0.22, avanti=0.20, gira=0, china=22).busto(gira=2, avanti=50, piega=0)
    colpo.mano('R', (0.17, -0.40, 0.58), lama=(0.02, -0.03, 1.0), filo=(0.46, -0.88, -0.04)).due_mani()
    colpo.piede('L', 0.18, 0.26, gira=26).piede('R', -0.20, 0.36, gira=-34).testa(gira=0, avanti=22)
    giu = Posa(colpo).bacino(sinistra=0.02, su=-0.15, avanti=-0.02, gira=6, china=26).busto(gira=16, avanti=58, piega=6)
    giu.mano('R', (0.30, -0.55, 0.44), lama=(0.48, -0.26, 0.84), filo=(0.40, -0.80, -0.44)).due_mani().testa(gira=0, avanti=22)
    fine = Posa(giu).bacino(su=0.03, avanti=-0.01, gira=8, china=24).busto(gira=20, avanti=53, piega=6)
    fine.mano('R', (0.32, -0.53, 0.44), lama=(0.58, -0.23, 0.78), filo=(0.40, -0.80, -0.44)).due_mani().testa(gira=0, avanti=14)
    # la spada punto per punto (pugno dalla spalla, lama, gradi del filo): 10 m/s mentre si carica, quasi ferma in cima al salto, 43 nel colpo
    strada = [(0.06, (-0.28, -0.48, -0.24), (-0.97, -0.22, 0.12), -82), (0.12, (-0.27, -0.24, -0.10), (-0.99, 0.10, -0.08), -45), (0.18, (-0.21, -0.03, 0.06), (-0.87, 0.32, -0.38), -8),
              (0.235, (-0.21, 0.17, 0.13), (-0.68, 0.27, -0.68), 22), (0.285, (-0.12, 0.39, 0.05), (-0.47, 0.08, -0.88), 40), (0.335, (-0.09, 0.55, 0.04), (-0.35, -0.04, -0.94), 48),
              (0.375, (-0.07, 0.55, 0.13), (-0.42, 0.10, -0.90), 48), (0.41, (-0.03, 0.42, 0.25), (-0.57, 0.37, -0.73), 45), (0.44, (0.04, 0.19, 0.36), (-0.66, 0.66, -0.36), 40),
              (0.465, (0.12, -0.07, 0.42), (-0.59, 0.78, 0.19), 34), (0.49, (0.19, -0.29, 0.44), (-0.32, 0.53, 0.78), 29)]
    gomiti = [(0.12, (-0.03, -0.45, -0.89)), (0.20, (-0.21, -0.83, -0.51)), (0.28, (-0.36, -0.93, 0.02)), (0.38, (-0.44, -0.90, 0.07)), (0.45, (-0.38, -0.90, -0.23)), (0.54, (-0.29, -0.83, -0.48))]
    return monta([(0.0, g), (0.18, schiaccia), (0.285, stacca), (0.365, cima), (0.425, cala), (0.52, colpo), (0.60, giu), (0.78, fine, 'ferma'), (1.37, g)], bacino=0.08, prende=0.15,
                 destra=lambda m: conduci(m, strada, [0.0], [0.52, 0.60], gomiti))


@gesto('carica', A, segni=[0.24], scia=[0.13, 0.38], libero=0.56, intero=0.50)
def carica():
    """Carica: un balzo basso con la spalla sinistra in testa e la spada che striscia dietro; il piede si pianta e la lama sale di traverso sul nemico."""
    g = guardia(A)
    slancio = Posa(g).bacino(sinistra=0.0, su=-0.13, avanti=0.02, gira=-44, china=14).busto(gira=-60, avanti=33, piega=-4)
    slancio.mano('R', (-0.44, -0.38, -0.32), lama=(-0.66, -0.12, -0.74), filo=(-0.2, -0.95, 0.2)).mano('L', (-0.16, -0.16, 0.42), dita=(-0.8, 0.3, 0.4)).dita('L', 'pugno')
    slancio.piede('L', 0.0, 0.12, su=0.12, gira=2, punta=6).piede('R', 0.0, -0.10, su=0.06, gira=-36, tallone=48).testa(gira=0, avanti=6)
    volo = Posa(g).bacino(sinistra=0.0, su=-0.08, avanti=0.08, gira=-36, china=18).busto(gira=-60, avanti=40, piega=-4)
    volo.mano('R', (-0.50, -0.36, -0.26), lama=(-0.78, -0.18, -0.60), filo=(-0.2, -0.95, 0.2)).mano('L', (-0.14, -0.12, 0.46), dita=(-0.8, 0.3, 0.4)).dita('L', 'pugno')
    volo.piede('L', 0.0, 0.34, su=0.16, gira=2, punta=10).piede('R', 0.0, -0.24, su=0.18, gira=-30, tallone=66).testa(gira=0, avanti=6)
    colpo = Posa(g).bacino(sinistra=0.02, su=-0.20, avanti=0.13, gira=-4, china=8).busto(gira=-16, avanti=27, piega=4)
    colpo.mano('R', (-0.18, -0.36, 0.60), lama=(-0.58, -0.20, 0.79), filo=(0.62, 0.55, 0.56)).mano('L', (0.26, -0.28, 0.22), dita=(0.2, -0.3, 0.9)).dita('L', 'aperta')
    colpo.piede('L', 0.02, 0.36, gira=8).piede('R', 0.02, -0.16, gira=-28, **in_punta(40)).testa(gira=0, avanti=2)
    segue = Posa(g).bacino(sinistra=0.06, su=-0.10, avanti=0.16, gira=30, china=0).busto(gira=52, avanti=6, piega=12)
    segue.mano('R', (0.42, 0.42, 0.42), lama=(0.72, 0.68, 0.10), filo=(0.6, -0.66, -0.4)).mano('L', (0.30, -0.34, -0.46), dita=(0.4, -0.4, -0.8)).dita('L', 'aperta')
    segue.piede('L', 0.02, 0.36, gira=8).piede('R', 0.02, -0.16, gira=-16, **in_punta(34)).testa(gira=4, avanti=0)
    fine = Posa(segue).bacino(su=-0.03, avanti=0.01, gira=34, china=0).busto(gira=58, avanti=6, piega=13)
    fine.mano('R', (0.44, 0.44, 0.34), lama=(0.72, 0.68, -0.12), filo=(0.6, -0.66, -0.4)).mano('L', (0.28, -0.36, -0.46), dita=(0.4, -0.4, -0.8)).testa(gira=4, avanti=0)
    torna = Posa(g).bacino(sinistra=0.01, su=-0.04, avanti=0.03, gira=0, china=-4).busto(gira=6, avanti=12, piega=3)
    torna.mano('R', (0.04, 0.16, 0.52), lama=(0.06, 0.90, 0.42), filo=(-0.6, -0.3, 0.7)).mano('L', (0.30, -0.38, 0.06), dita=(0.1, -0.3, 0.9)).dita('L', 'morbida')
    torna.piede('L', 0.0, 0.02).piede('R', 0.02, -0.16, gira=-30, **in_punta(20))
    return monta([(0.0, g), (0.09, slancio), (0.17, volo), (0.245, colpo), (0.345, segue), (0.46, fine, 'ferma'), (0.68, torna), (0.90, g)], frusta=0.7, bacino=0.06)


# ------------------------------------------------------------------ le due Vie (shared/vie.js)
@gesto('folgorata', A, segni=[0.34], scia=[0.24, 0.46], libero=0.70)
def folgorata():
    """Folgorata: due dita segnano il nemico, la spada già puntata all'altezza dell'occhio; la gamba davanti scatta e la punta arriva dritta, secca, e trema."""
    g = guardia(A)
    carica = Posa(g).bacino(sinistra=-0.06, su=-0.11, avanti=-0.14, gira=-54, china=0).busto(gira=-74, avanti=4, piega=-8)
    carica.mano('R', (-0.29, 0.0, 0.03), lama=(0.10, -0.03, 1.0), gomito=(-0.75, 0.10, -0.70)).mano('L', (0.0, 0.02, 0.69), dita=(0.0, 0.05, 1.0), pollice=(-0.4, 0.9, 0)).dita('L', 'due')
    carica.piede('L', 0.0, -0.04, su=0.05, gira=0, punta=10).testa(gira=-6, avanti=6)
    parte = Posa(g).bacino(sinistra=-0.02, su=-0.15, avanti=0.08, gira=-34, china=5).busto(gira=-52, avanti=12, piega=-5)
    parte.mano('R', (-0.20, -0.06, 0.28), lama=(0.08, 0.0, 1.0), gomito=(-0.75, -0.10, -0.65)).mano('L', (0.14, 0.0, 0.66), dita=(0.1, 0.05, 1.0), pollice=(-0.4, 0.9, 0)).dita('L', 'due')
    parte.piede('L', 0.0, 0.24, su=0.07, gira=2, punta=12).piede('R', -0.02, -0.10, gira=-44, **in_punta(10)).testa(gira=-3, avanti=6)
    colpo = Posa(g).bacino(sinistra=0.02, su=-0.20, avanti=0.34, gira=6, china=10).busto(gira=32, avanti=20, piega=2)
    colpo.mano('R', (0.08, 0.06, 0.73), lama=(0.0, 0.02, 1.0), filo=(0.0, -1.0, 0.02)).mano('L', (0.46, -0.02, -0.46), dita=(0.7, 0.1, -0.7)).dita('L', 'aperta')
    colpo.piede('L', 0.0, 0.44, gira=2).piede('R', -0.02, -0.10, gira=-36, **in_punta(22)).testa(gira=0, avanti=4)
    fine = Posa(colpo).bacino(su=0.02, avanti=0.02, gira=9, china=9).busto(gira=37, avanti=21, piega=3)
    fine.mano('R', (0.08, 0.05, 0.73), lama=(0.02, 0.05, 1.0), filo=(0.0, -1.0, 0.05)).mano('L', (0.44, 0.04, -0.48), dita=(0.7, 0.15, -0.7)).testa(gira=0, avanti=4)
    m = monta([(0.0, g), (0.19, carica), (0.265, parte), (0.345, colpo), (0.41, fine), (0.53, fine, 'ferma'), (1.05, g)], bacino=0.08, rette=[((0.19, 0.265, 0.345, 0.41, 0.53), (-0.75, -0.20, -0.62))])
    return trema(m, 0.36, 0.62, 0.9)


# ------------------------------------------------------------------ la catena (26 dicembre: «voglio flow flow flow»)
# Il colpo base della Lama non è più lo stesso gesto ogni secondo: ognuno comincia dove quello prima è finito, senza passare dalla guardia (`CATENE` in personaggio.gd). Fulmine e chi non ha
# ancora la Via: folgorata (o squarcio) → strappo → calata. Montagna: martello_monte → rimbalzo.
@gesto('strappo', A, segni=[0.26], scia=[0.15, 0.40], libero=0.60, catena=True)
def strappo():
    """La spada è già a sinistra: torna indietro larga, a strappo, e apre il petto. È il rovescio dell'attacco normale (spada_2) senza la strada per arrivare sul fianco."""
    return spada_2().tempo([(0.24, 0.0), (0.36, 0.11), (0.43, 0.18), (0.51, 0.26), (0.61, 0.36), (0.75, 0.50), (0.96, 0.74), (1.22, 1.02)])


@gesto('calata', A, segni=[0.32], scia=[0.20, 0.44], libero=0.68, catena=True)
def calata():
    """La spada è a destra e alta: gira dietro la schiena senza fermarsi e cala davanti a due mani. È il terzo colpo normale (spada_3) preso da metà."""
    return spada_3().tempo([(0.20, 0.0), (0.33, 0.145), (0.42, 0.24), (0.50, 0.32), (0.59, 0.41), (0.72, 0.54), (1.22, 1.04)])


@gesto('rimbalzo', A, segni=[0.24], scia=[0.13, 0.38], libero=0.60)
def rimbalzo():
    """Il martello ha battuto a terra e la spada rimbalza: risale di traverso da sotto e solleva il nemico. È il taglio che chiude la Carica."""
    return carica().tempo([(0.0, 0.0), (0.09, 0.08), (0.17, 0.165), (0.245, 0.24), (0.345, 0.35), (0.46, 0.50), (0.68, 0.76), (0.90, 1.0)])


@gesto('scossa_monte', A, segni=[0.42], scia=[0.30, 0.43], libero=0.82, intero=0.56)
def scossa_monte():
    """Scossa: la spada sale a due mani con la punta in giù, davanti al petto; un mezzo passo largo e la pianta nel suolo fra i piedi, con tutta la schiena.
    (`controlla.py` avvisa che l'arma va sotto terra: è piantata apposta.)"""
    g = guardia(A)
    alza = Posa(g).bacino(sinistra=0.0, su=0.07, avanti=-0.03, gira=-8, china=-6).busto(gira=-10, avanti=-12, piega=0)
    alza.mano('R', (0.14, 0.30, 0.38), lama=(0.0, -0.97, 0.22), filo=(0.72, 0.15, 0.67), gomito=(-0.80, 0.55, -0.10)).due_mani()
    alza.piede('L', 0.05, 0.0, su=0.0, gira=8, tallone=18).piede('R', 0.0, 0.06, gira=-36, **in_punta(16)).testa(gira=0, avanti=-8)
    colpo = Posa(g).bacino(sinistra=0.0, su=-0.30, avanti=0.08, gira=0, china=14).busto(gira=0, avanti=38, piega=0)
    colpo.mano('R', (0.17, -0.46, 0.52), lama=(0.0, -0.99, 0.06), filo=(0.70, 0.05, 0.71), gomito=(-0.85, 0.35, -0.10)).due_mani()
    colpo.piede('L', 0.20, 0.14, gira=34).piede('R', -0.18, 0.16, gira=-46).testa(gira=0, avanti=20)
    giu = Posa(colpo).bacino(su=-0.10, avanti=-0.01, china=18).busto(gira=0, avanti=46, piega=0)
    giu.mano('R', (0.17, -0.44, 0.54), lama=(0.0, -0.99, 0.10), filo=(0.70, 0.07, 0.71), gomito=(-0.85, 0.35, -0.10)).due_mani().testa(gira=0, avanti=16)
    return monta([(0.0, g), (0.27, alza), (0.42, colpo), (0.49, giu), (0.64, giu, 'ferma'), (1.22, g)], gomito=(0.80, 0.50, -0.10), bacino=0.07, lascia=0.22, distese=[(0.0, 0.24)])


@gesto('frana', A, segni=[0.46], libero=0.88, mano='L', intero=0.58)
def frana():
    """Frana: raccoglie il braccio libero dietro la spalla come chi solleva un macigno, il peso sul piede dietro, poi lo scaglia davanti a mano aperta e il corpo
    gli va dietro; la spada resta bassa di fianco, a fare da contrappeso."""
    g = guardia(A)
    prende = Posa(g).bacino(sinistra=0.06, su=-0.14, avanti=-0.06, gira=20, china=4).busto(gira=34, avanti=14, piega=8)
    prende.mano('L', (0.44, -0.44, -0.06), dita=(0.5, -0.6, 0.3), pollice=(0.2, 0.7, 0.6)).dita('L', 'aperta').mano('R', (-0.20, -0.40, 0.34), lama=(-0.45, -0.20, 0.87))
    carica = Posa(g).bacino(sinistra=0.10, su=-0.10, avanti=-0.16, gira=44, china=-4, piega=8).busto(gira=74, avanti=-8, piega=16)
    carica.mano('L', (0.22, 0.40, -0.40), dita=(0.1, 0.75, -0.6), pollice=(-0.8, 0.3, 0.2)).dita('L', 'aperta').mano('R', (-0.12, -0.26, 0.52), lama=(-0.30, 0.10, 0.95))
    carica.piede('L', 0.04, -0.10, su=0.05, gira=26, tallone=10).testa(gira=6, avanti=-6)
    colpo = Posa(g).bacino(sinistra=-0.02, su=-0.20, avanti=0.32, gira=-34, china=14).busto(gira=-52, avanti=28, piega=-6)
    colpo.mano('L', (0.02, 0.08, 0.72), dita=(-0.1, 0.55, 0.83), pollice=(-0.9, 0.0, 0.3)).dita('L', 'aperta').mano('R', (-0.48, -0.32, -0.34), lama=(-0.55, -0.35, -0.75))
    colpo.piede('L', 0.06, 0.40, gira=6).piede('R', -0.02, -0.02, gira=-40, **in_punta(20)).testa(gira=0, avanti=6)
    fine = Posa(colpo).bacino(su=-0.05, avanti=0.05, gira=-37, china=17).busto(gira=-58, avanti=32, piega=-7)
    fine.mano('L', (-0.02, -0.06, 0.72), dita=(-0.2, 0.25, 0.95), pollice=(-0.9, 0.0, 0.3)).mano('R', (-0.50, -0.26, -0.36), lama=(-0.60, -0.28, -0.75)).testa(gira=0, avanti=6)
    return monta([(0.0, g), (0.17, prende), (0.32, carica, 'ferma'), (0.46, colpo), (0.55, fine), (0.70, fine, 'ferma'), (1.28, g)], bacino=0.07)


@gesto('monte_cade', A, segni=[0.62, 1.04, 1.46], scia=[0.48, 0.74], libero=1.72, intero=1.50)
def monte_cade():
    """La Montagna Cade, Suprema: si china a prendere qualcosa di enorme da terra, lo solleva a fatica sopra la testa a braccia tese, inarcato, in punta di piedi;
    poi se lo tira addosso al nemico cadendo in ginocchio, e resta giù mentre la montagna rotola: a ogni caduta le spalle sobbalzano."""
    g = guardia(A)
    prende = Posa(g).bacino(sinistra=0.0, su=-0.28, avanti=0.02, gira=-4, china=20).busto(gira=-4, avanti=46, piega=0)
    prende.mano('R', (-0.10, -0.52, 0.42), lama=(-0.62, 0.10, 0.78), filo=(0.2, -0.9, 0.2)).mano('L', (0.10, -0.54, 0.42), dita=(0.4, -0.3, 0.85), pollice=(0.3, 0.9, 0.0)).dita('L', 'aperta')
    prende.piede('L', 0.14, 0.02, gira=22).piede('R', -0.12, 0.12, gira=-40).testa(gira=0, avanti=20)
    alza = Posa(g).bacino(sinistra=0.0, su=0.02, avanti=0.02, gira=0, china=-6).busto(gira=0, avanti=-12, piega=0)
    alza.mano('R', (-0.14, 0.66, 0.22), lama=(-0.30, 0.92, -0.25), filo=(0.0, 0.25, 0.97)).mano('L', (0.14, 0.66, 0.22), dita=(-0.1, 0.25, 0.95), pollice=(0.9, 0.2, 0.0)).dita('L', 'aperta')
    alza.piede('L', 0.14, 0.02, gira=20, **in_punta(8)).piede('R', -0.12, 0.12, gira=-34, **in_punta(14)).testa(gira=0, avanti=-26)
    regge = Posa(alza).bacino(su=0.05, avanti=0.03, china=-9).busto(gira=0, avanti=-17, piega=0)
    regge.mano('R', (-0.12, 0.70, 0.10), lama=(-0.25, 0.92, -0.32), filo=(0.0, 0.32, 0.95)).mano('L', (0.12, 0.70, 0.10), dita=(-0.1, 0.15, 0.97), pollice=(0.9, 0.2, 0.0)).testa(gira=0, avanti=-24)
    colpo = Posa(g).bacino(sinistra=0.0, su=-0.38, avanti=0.24, gira=0, china=22).busto(gira=0, avanti=52, piega=0)
    colpo.mano('R', (-0.12, -0.44, 0.54), lama=(-0.10, -0.28, 0.95), filo=(0.1, -0.95, -0.28)).mano('L', (0.14, -0.46, 0.54), dita=(0.1, -0.35, 0.93), pollice=(-0.9, 0.2, 0.0)).dita('L', 'aperta')
    colpo.piede('L', 0.16, 0.34, gira=18).piede('R', -0.12, 0.10, gira=-30, **in_punta(24)).testa(gira=0, avanti=18)
    regge2 = Posa(colpo).bacino(su=0.05, avanti=-0.01, china=18).busto(gira=0, avanti=44, piega=0).testa(gira=0, avanti=8)
    regge2.mano('R', (-0.13, -0.40, 0.56), lama=(-0.12, -0.20, 0.97), filo=(0.1, -0.97, -0.20)).mano('L', (0.15, -0.42, 0.56), dita=(0.1, -0.2, 0.97), pollice=(-0.9, 0.2, 0.0))
    return monta([(0.0, g), (0.20, prende), (0.40, alza), (0.50, regge), (0.62, colpo), (0.84, regge2), (1.04, colpo), (1.24, regge2), (1.46, colpo), (1.66, regge2, 'ferma'), (2.25, g)], bacino=0.08, distese=[(0.0, 0.18)])


@gesto('giudizio_tuoni', A, segni=[0.45, 0.73, 1.01, 1.29], scia=[0.32, 1.68], libero=1.84, intero=0.60)
def giudizio_tuoni():
    """Suprema: uno scatto raso terra e un montante che apre il cielo; la spada alta rimescola il temporale, un giro per ondata, sempre più largo e col corpo
    sempre più basso; l'ultimo giro non si ferma: passa dietro la schiena, risale sopra la spalla sinistra e cala a due mani, di traverso, insieme alla spada
    maestra. Si rimescola in senso orario perché così, attorno al bersaglio, cadono le spade di fulmine."""
    g = guardia(A)
    scatta = Posa(g).bacino(sinistra=0.0, su=-0.17, avanti=0.04, gira=-40, china=18).busto(gira=-60, avanti=40, piega=-4)
    scatta.mano('R', (-0.46, -0.40, -0.26), lama=(-0.62, -0.16, -0.77), filo=(-0.2, -0.95, 0.2)).mano('L', (0.10, -0.40, 0.44), dita=(-0.2, -0.3, 0.9)).dita('L', 'aperta')
    scatta.piede('L', 0.0, 0.24, su=0.14, gira=2, punta=8).piede('R', 0.0, -0.18, su=0.12, gira=-32, tallone=56).testa(gira=0, avanti=4)
    basso = Posa(g).bacino(sinistra=0.02, su=-0.29, avanti=0.06, gira=-36, china=14).busto(gira=-66, avanti=38, piega=-10)
    basso.mano('R', (-0.40, -0.48, -0.22), lama=(-0.55, -0.12, -0.82), filo=(-0.2, -0.97, 0.05)).mano('L', (0.08, -0.38, 0.50), dita=(-0.2, -0.2, 0.95)).dita('L', 'aperta')
    basso.piede('L', 0.02, 0.32, gira=6).piede('R', -0.06, -0.10, gira=-36, **in_punta(18)).testa(gira=0, avanti=2)
    apre = Posa(g).bacino(sinistra=0.02, su=-0.05, avanti=0.11, gira=-6, china=-4).busto(gira=-6, avanti=2, piega=4)
    apre.mano('R', (-0.05, 0.18, 0.64), lama=(-0.20, 0.70, 0.69), filo=(-0.15, -0.70, 0.68)).mano('L', (0.36, -0.42, 0.16), dita=(0.5, -0.5, 0.6)).dita('L', 'aperta')
    apre.piede('L', 0.02, 0.32, gira=10).piede('R', -0.06, -0.10, gira=-36, **in_punta(24)).testa(gira=0, avanti=-14)

    def alta(giu, lato=0.0, spinge=0.0):
        """La spada levata: `giu` quanto cedono le ginocchia, `lato` verso dove pende il petto, `spinge` quanto la sinistra preme avanti."""
        p = Posa(g).bacino(sinistra=0.03 * lato, su=0.06 - giu, avanti=0.08, gira=-10 + 6 * lato, china=-8 + 40 * giu).busto(gira=-16 + 12 * lato, avanti=-13 + 80 * giu, piega=6 * lato)
        p.mano('R', (-0.08, 0.46, 0.38), lama=(0.0, 1.0, 0.0), filo=(0.0, 0.0, 1.0))
        p.mano('L', (0.46, 0.04 - 0.16 * spinge, 0.30 + 0.12 * spinge), dita=(0.35, 0.90 - 0.4 * spinge, 0.2 + 0.4 * spinge), pollice=(-0.9, 0.3, 0.2)).dita('L', 'aperta')
        p.piede('L', 0.04, 0.32, gira=14).piede('R', -0.12, -0.08, gira=-40, **in_punta(6))
        return p.testa(gira=0, avanti=-24 + 60 * giu)
    carica = Posa(g).bacino(sinistra=0.0, su=0.06, avanti=-0.03, gira=-8, china=-14).busto(gira=4, avanti=-16, piega=6)
    carica.mano('R', (0.20, 0.50, -0.05), lama=(0.36, -0.06, -0.93), filo=(0.0, 0.99, -0.06)).due_mani()
    carica.piede('L', 0.02, 0.34, su=0.12, gira=8, punta=8).piede('R', -0.12, -0.08, gira=-38, **in_punta(16)).testa(gira=0, avanti=-4)
    cala = Posa(g).bacino(sinistra=0.01, su=0.02, avanti=0.13, gira=-5, china=2).busto(gira=4, avanti=12, piega=7)
    cala.mano('R', (0.24, 0.48, 0.28), lama=(0.33, 0.55, -0.77), filo=(0.40, 0.66, 0.64)).due_mani()
    cala.piede('L', 0.02, 0.44, su=0.08, gira=8, punta=6).piede('R', -0.12, -0.08, gira=-34, **in_punta(24)).testa(gira=0, avanti=6)
    finale = Posa(g).bacino(sinistra=0.0, su=-0.24, avanti=0.22, gira=-4, china=18).busto(gira=-10, avanti=44, piega=-2)
    finale.mano('R', (0.18, -0.34, 0.60), lama=(0.0, 0.0, 1.0), filo=(-0.50, -0.87, 0.0)).due_mani()
    finale.piede('L', 0.08, 0.50, gira=12).piede('R', -0.18, -0.08, gira=-34, **in_punta(34)).testa(gira=0, avanti=16)
    giu = Posa(finale).bacino(sinistra=-0.02, su=-0.10, avanti=0.0, gira=-14, china=22).busto(gira=-28, avanti=54, piega=-10)
    giu.mano('R', (0.02, -0.58, 0.40), lama=(-0.46, -0.30, 0.84), filo=(-0.42, -0.79, -0.45)).due_mani().testa(gira=0, avanti=18)
    resta = Posa(giu).bacino(su=0.03, gira=-16, china=20).busto(gira=-32, avanti=49, piega=-10)
    resta.mano('R', (0.0, -0.56, 0.40), lama=(-0.54, -0.26, 0.80), filo=(-0.42, -0.79, -0.45)).due_mani().testa(gira=0, avanti=10)
    torna = Posa(g).bacino(sinistra=0.02, su=-0.12, avanti=0.04, gira=-14, china=2).busto(gira=-22, avanti=30, piega=2)
    torna.mano('R', (-0.12, -0.56, 0.16), lama=(-0.66, -0.36, 0.66)).mano('L', (0.14, -0.46, 0.38), dita=(-0.1, -0.5, 0.85)).dita('L', 'morbida')
    torna.piede('L', 0.0, 0.04).piede('R', -0.12, -0.08, gira=-38, **in_punta(22))
    ultima = alta(0.20, 1, 0.8).mano('L', (0.34, 0.02, 0.48), dita=(0.15, 0.70, 0.6), pollice=(-0.9, 0.3, 0.2))       # chiama l'ultima ondata, ma sale già verso il manico
    # l'ultimo giro, punto per punto (pugno dalla spalla, lama, gradi del filo): cercato perché il polso resti sotto i 70° e la lama lontana dalla testa
    strada = [(1.285, (-0.02, 0.46, 0.49), (-0.03, 0.64, 0.77), 13), (1.31, (-0.06, 0.47, 0.42), (-0.52, 0.60, 0.62), 31), (1.34, (-0.04, 0.50, 0.27), (-0.91, 0.41, 0.12), 55),
              (1.37, (0.08, 0.52, 0.11), (-0.89, 0.07, -0.45), 70), (1.40, (0.21, 0.50, 0.03), (-0.52, -0.20, -0.83), 70), (1.43, (0.33, 0.44, 0.05), (-0.05, -0.15, -0.99), 59),
              (1.46, (0.40, 0.33, 0.16), (0.31, 0.21, -0.93), 44), (1.49, (0.39, 0.14, 0.31), (0.45, 0.74, -0.49), 22), (1.52, (0.30, -0.10, 0.45), (0.25, 0.87, 0.42), -4)]
    gomiti = [(1.30, (-0.76, -0.43, 0.48)), (1.36, (-0.51, -0.65, 0.57)), (1.42, (-0.67, -0.64, 0.39)), (1.48, (-0.77, -0.64, 0.09)), (1.55, (-0.73, -0.65, -0.22))]

    def destra(m):
        mulina(m, 0.50, 1.36, 0.73, 0.28, [(0.50, 2), (0.73, 34), (1.01, 43), (1.29, 52), (1.36, 70)], sfuma=0.04)
        return conduci(m, strada, [1.217, 1.233, 1.25], [1.56, 1.64], gomiti)
    m = monta([(0.0, g), (0.14, scatta), (0.29, basso), (0.44, apre), (0.56, alta(0.0)), (0.66, alta(-0.02)), (0.74, alta(0.10, 1, 0.6)), (0.89, alta(0.01)),
               (1.02, alta(0.16, -1, 0.8)), (1.17, alta(0.04)), (1.29, ultima), (1.42, carica), (1.48, cala), (1.56, finale), (1.64, giu),
               (1.80, resta, 'ferma'), (2.0, torna), (2.20, g)], bacino=0.06, prende=0.17, destra=destra)
    return trema(m, 0.56, 1.30, 0.6)


@gesto('grido_guerra', A, segni=[0.48], libero=0.85, scia=[0.35, 0.53])
def grido_guerra():
    """Grido di Guerra: si chiude sul petto col ginocchio che sale, poi il piede batte e si apre tutto: dal pugno sinistro alla punta della spada una sola
    linea di traverso, il petto in fuori, la testa rovesciata a gridare."""
    g = guardia(A)
    chiude = Posa(g).bacino(sinistra=-0.04, su=-0.10, avanti=-0.04, gira=-8, china=8).busto(gira=8, avanti=30, piega=0)
    chiude.mano('R', (0.24, -0.24, 0.34), lama=(0.93, -0.12, 0.35), filo=(-0.35, 0.0, 0.93)).mano('L', (-0.18, -0.34, 0.32), dita=(-0.8, 0.1, 0.5)).dita('L', 'pugno')
    chiude.testa(gira=0, avanti=26)
    stringe = Posa(g).bacino(sinistra=-0.08, su=-0.07, avanti=-0.05, gira=-4, china=6).busto(gira=16, avanti=33, piega=0)
    stringe.mano('R', (0.30, -0.22, 0.30), lama=(0.96, -0.10, 0.10), filo=(-0.10, 0.0, 0.99)).mano('L', (-0.20, -0.32, 0.30), dita=(-0.8, 0.1, 0.5)).dita('L', 'pugno').testa(gira=0, avanti=32)
    stringe.piede('L', 0.0, 0.0, su=0.22, gira=6, tallone=6).piede('R', 0.0, 0.0, gira=-42)
    apre = Posa(g).bacino(sinistra=0.03, su=-0.08, avanti=0.04, gira=-4, china=-6).busto(gira=-10, avanti=-10, piega=4)
    apre.mano('R', (-0.46, 0.46, 0.12), lama=(-0.58, 0.81, 0.06), filo=(-0.3, -0.25, 0.92)).mano('L', (0.52, -0.40, -0.02), dita=(0.75, -0.6, 0.1), pollice=(0.2, 0.3, 0.9)).dita('L', 'pugno')
    apre.piede('L', 0.16, 0.04, gira=26).piede('R', -0.06, 0.0, gira=-46).testa(gira=0, avanti=-26)
    grida = Posa(apre).bacino(su=-0.07, avanti=0.02, gira=-4, china=-9).busto(gira=-12, avanti=-17, piega=6)
    grida.mano('R', (-0.50, 0.46, -0.02), lama=(-0.66, 0.74, -0.08), filo=(-0.3, -0.15, 0.94)).mano('L', (0.52, -0.42, -0.14), dita=(0.75, -0.6, -0.15), pollice=(0.2, 0.3, 0.9)).testa(gira=0, avanti=-36)
    resta = Posa(grida).bacino(su=0.02, avanti=0.02, gira=-4, china=-6).busto(gira=-10, avanti=-9, piega=5)
    resta.mano('R', (-0.49, 0.46, 0.02), lama=(-0.63, 0.77, -0.03), filo=(-0.3, -0.2, 0.93)).mano('L', (0.52, -0.42, -0.10), dita=(0.75, -0.6, -0.1), pollice=(0.2, 0.3, 0.9)).testa(gira=0, avanti=-20)
    m = monta([(0.0, g), (0.29, chiude), (0.36, stringe, 'ferma'), (0.48, apre), (0.57, grida), (0.83, resta, 'ferma'), (1.20, g)], bacino=0.06, distese=[(0.0, 0.35, 0.17, 0.08)])
    return trema(m, 0.49, 0.89, 1.3, 13.0, ('chest', 'forearm_R', 'forearm_L'))


@gesto('risveglio_drago', A, segni=[0.35], libero=1.16, scia=[0.48, 0.66])
def risveglio_drago():
    """Risveglio: si raggomitola fremendo attorno al respiro, sempre più basso, e poi esplode: il fiato lo solleva da terra, braccia spalancate e testa indietro;
    resta sospeso un istante e ricade piantato. (Il segno è il respiro, non il colpo: la regia parte 0,15 s prima e divampa a 0,55, quando lui esplode. Per
    questo `controlla.py` avvisa che il punto più veloce viene dopo.)"""
    g = guardia(A)
    raccoglie = Posa(g).bacino(sinistra=0.0, su=-0.16, avanti=-0.02, gira=-14, china=12).busto(gira=-14, avanti=36, piega=0)
    raccoglie.mano('R', (0.02, -0.44, 0.32), lama=(-0.55, -0.42, 0.72)).mano('L', (-0.14, -0.30, 0.32), dita=(-0.8, 0.2, 0.4)).dita('L', 'artiglio')
    raccoglie.testa(gira=0, avanti=30)
    nucleo = Posa(g).bacino(sinistra=0.0, su=-0.31, avanti=0.02, gira=-8, china=22).busto(gira=-6, avanti=58, piega=0)
    nucleo.mano('R', (0.12, -0.42, 0.26), lama=(-0.55, -0.25, 0.80)).mano('L', (-0.18, -0.28, 0.28), dita=(-0.8, 0.3, 0.3)).dita('L', 'artiglio')
    nucleo.piede('L', 0.02, 0.0, gira=6).piede('R', 0.0, 0.10, gira=-40, **in_punta(12)).testa(gira=0, avanti=44)
    esplode = Posa(g).bacino(sinistra=0.0, su=0.11, avanti=0.05, gira=-4, china=-10).busto(gira=-4, avanti=-18, piega=0)
    esplode.mano('R', (-0.60, -0.10, -0.24), lama=(-0.90, -0.22, -0.36), filo=(-0.3, -0.4, 0.86)).mano('L', (0.62, -0.06, -0.24), dita=(0.85, 0.05, -0.4), pollice=(0.2, 0.8, 0.5)).dita('L', 'aperta')
    esplode.piede('L', 0.02, 0.02, gira=10, **in_punta(40)).piede('R', -0.02, 0.14, gira=-32, **in_punta(44)).testa(gira=0, avanti=-34)
    sospeso = Posa(g).bacino(sinistra=0.0, su=0.27, avanti=0.04, gira=-2, china=-14).busto(gira=-2, avanti=-26, piega=0)
    sospeso.mano('R', (-0.62, 0.02, -0.30), lama=(-0.88, -0.02, -0.46), filo=(-0.3, -0.4, 0.86)).mano('L', (0.62, 0.06, -0.30), dita=(0.82, 0.25, -0.45), pollice=(0.2, 0.8, 0.5)).dita('L', 'aperta')
    sospeso.piede('L', -0.04, -0.06, su=0.22, gira=10, tallone=58).piede('R', 0.02, 0.10, su=0.26, gira=-26, tallone=66).testa(gira=0, avanti=-44)
    regge = Posa(sospeso).bacino(su=-0.02, gira=-3, china=-13).busto(gira=-3, avanti=-23, piega=0)
    regge.mano('R', (-0.62, 0.0, -0.28), lama=(-0.89, -0.05, -0.43), filo=(-0.3, -0.4, 0.86)).mano('L', (0.62, 0.04, -0.28), dita=(0.82, 0.2, -0.42), pollice=(0.2, 0.8, 0.5)).testa(gira=0, avanti=-40)
    tocca = Posa(g).bacino(sinistra=0.0, su=0.06, avanti=0.03, gira=-6, china=-4).busto(gira=-7, avanti=-4, piega=0)
    tocca.mano('R', (-0.61, -0.16, -0.16), lama=(-0.93, -0.18, -0.20), filo=(-0.25, -0.5, 0.82)).mano('L', (0.60, -0.14, -0.14), dita=(0.8, -0.1, -0.15), pollice=(0.15, 0.7, 0.7)).dita('L', 'aperta')
    tocca.piede('L', 0.08, 0.0, gira=14, **in_punta(30)).piede('R', -0.08, 0.04, gira=-44, **in_punta(34)).testa(gira=0, avanti=-14)
    pianta = Posa(g).bacino(sinistra=0.0, su=-0.17, avanti=0.02, gira=-8, china=8).busto(gira=-10, avanti=20, piega=0)
    pianta.mano('R', (-0.56, -0.38, -0.02), lama=(-0.92, -0.30, 0.24), filo=(-0.2, -0.6, 0.75)).mano('L', (0.54, -0.40, 0.04), dita=(0.7, -0.6, 0.3), pollice=(0.1, 0.4, 0.9)).dita('L', 'artiglio')
    pianta.piede('L', 0.08, 0.0, gira=14).piede('R', -0.08, 0.04, gira=-44).testa(gira=0, avanti=8)
    resta = Posa(pianta).bacino(su=0.05, avanti=0.0, gira=-8, china=2).busto(gira=-10, avanti=8, piega=0)
    resta.mano('R', (-0.54, -0.40, -0.06), lama=(-0.93, -0.30, 0.16), filo=(-0.2, -0.6, 0.75)).mano('L', (0.52, -0.42, 0.02), dita=(0.7, -0.6, 0.25), pollice=(0.1, 0.4, 0.9)).testa(gira=0, avanti=-4)
    m = monta([(0.0, g), (0.20, raccoglie), (0.44, nucleo), (0.56, esplode), (0.67, sospeso), (0.80, regge), (0.90, tocca), (1.00, pianta), (1.18, resta, 'ferma'), (1.50, g)], bacino=0.07, distese=[(0.0, 0.383)])
    return trema(trema(m, 0.16, 0.52, 1.5, 12.0, ('chest', 'forearm_R', 'forearm_L')), 0.58, 0.92, 0.9, 10.0, ('chest', 'forearm_R', 'forearm_L'))


# ------------------------------------------------------------------ in sella: solo dalla vita in su
def _redini(p, su=0.0, avanti=0.0, giu=0.0):
    """La sinistra resta alle redini (dove sta quando si cavalca), comunque si volti il petto. `giu`: le nocche si abbassano (se il petto si scosta molto)."""
    return p.mano('L', (0.25, 0.84 + su, -0.09 + avanti), dita=(-0.26, -0.21 - giu, 0.94), pollice=(-0.82, 0.56, -0.10), da='mondo').dita('L', 'pugno')


def _sopra_il_collo(g, gira=0, avanti=20, piega=-3):
    """A metà del ritorno la spada passa dritta in alto: per tornare in grembo dalla via più corta traverserebbe il collo del destriero."""
    p = _redini(Posa(g).busto(gira=gira, avanti=avanti, piega=piega))
    return p.mano('R', (-0.14, -0.24, 0.44), lama=(-0.06, 0.90, 0.42), filo=(-0.4, -0.38, 0.82)).testa(gira=0, avanti=2)


@gesto('sella_spada', A, segni=[0.45], scia=[0.33, 0.60], libero=0.82, sella=True)
def sella_spada():
    """Colpo normale in sella: la spada passa sopra la testa, si carica dietro la spalla sinistra e scende larga fuori dal fianco destro del destriero."""
    g = sella(A)
    alza = _redini(Posa(g).busto(gira=8, avanti=8, piega=-2))
    alza.mano('R', (0.12, 0.06, 0.44), lama=(0.62, 0.74, 0.25), filo=(-0.3, -0.1, 0.95)).testa(gira=0, avanti=2)
    carica = _redini(Posa(g).busto(gira=30, avanti=-6, piega=8))
    carica.mano('R', (0.20, 0.50, 0.06), lama=(0.52, 0.16, -0.84), filo=(0.1, 0.98, 0.25)).testa(gira=-8, avanti=4)
    parte = _redini(Posa(g).busto(gira=16, avanti=6, piega=0))
    parte.mano('R', (-0.02, 0.60, 0.26), lama=(0.10, 0.86, -0.50), filo=(-0.3, 0.45, 0.84)).testa(gira=-8, avanti=4)
    colpo = _redini(Posa(g).busto(gira=-14, avanti=24, piega=-14))
    colpo.mano('R', (-0.38, 0.04, 0.58), lama=(-0.52, 0.02, 0.85), filo=(-0.45, -0.84, -0.26)).testa(gira=-10, avanti=6)
    segue = _redini(Posa(g).busto(gira=-40, avanti=24, piega=-24), su=0.03, giu=0.35)
    segue.mano('R', (-0.62, -0.32, 0.06), lama=(-0.86, -0.50, 0.08), filo=(-0.40, 0.60, -0.70)).testa(gira=-12, avanti=8)
    fine = _redini(Posa(g).busto(gira=-46, avanti=22, piega=-23), su=0.03, giu=0.35)
    fine.mano('R', (-0.60, -0.38, -0.10), lama=(-0.84, -0.44, -0.32), filo=(-0.20, 0.75, -0.62)).testa(gira=-10, avanti=6)
    torna = _redini(Posa(g).busto(gira=-14, avanti=12, piega=-6))
    torna.mano('R', (-0.18, -0.34, 0.42), lama=(-0.22, 0.62, 0.75), filo=(-0.5, -0.6, 0.35)).testa(gira=2, avanti=2)
    return monta([(0.0, g), (0.15, alza), (0.30, carica), (0.385, parte), (0.455, colpo), (0.55, segue), (0.70, fine, 'ferma'), (0.97, torna), (1.20, g)], distese=[(0.0, 0.30)])


@gesto('falciata_sella', A, segni=[0.47], scia=[0.34, 0.61], libero=0.83, sella=True)
def falciata_sella():
    """Falciata dalla Sella: tutto il busto si volta indietro a destra, poi un taglio piatto all'altezza della testa, sopra le orecchie del destriero, fino
    oltre la spalla sinistra."""
    g = sella(A)
    alza = _redini(Posa(g).busto(gira=-24, avanti=4, piega=-2))
    alza.mano('R', (-0.24, 0.10, 0.46), lama=(-0.30, 0.88, 0.36), filo=(-0.4, -0.45, 0.8)).testa(gira=0, avanti=2)
    carica = _redini(Posa(g).busto(gira=-62, avanti=0, piega=-6), su=0.04)
    carica.mano('R', (-0.56, 0.24, -0.34), lama=(-0.66, 0.16, -0.73), filo=(-0.74, 0.0, 0.67)).testa(gira=-22, avanti=2)
    parte = _redini(Posa(g).busto(gira=-52, avanti=4, piega=-4), su=0.04)
    parte.mano('R', (-0.63, 0.24, -0.14), lama=(-0.92, 0.10, -0.38), filo=(-0.38, 0.0, 0.92)).testa(gira=-16, avanti=2)
    colpo = _redini(Posa(g).busto(gira=4, avanti=8, piega=0))
    colpo.mano('R', (-0.02, 0.30, 0.66), lama=(-0.10, 0.12, 0.99), filo=(0.99, 0.0, 0.10)).testa(gira=0, avanti=2)
    segue = Posa(g).busto(gira=54, avanti=6, piega=8)
    segue.mano('R', (0.60, 0.26, 0.32), lama=(0.94, 0.20, 0.26), filo=(0.26, 0.0, -0.96)).mano('L', (0.34, -0.34, -0.36), dita=(0.5, -0.4, -0.75)).dita('L', 'aperta').testa(gira=8, avanti=2)
    fine = Posa(g).busto(gira=63, avanti=6, piega=9)
    fine.mano('R', (0.63, 0.28, 0.20), lama=(0.94, 0.28, -0.18), filo=(-0.18, 0.0, -0.98)).mano('L', (0.30, -0.36, -0.40), dita=(0.45, -0.45, -0.75)).dita('L', 'aperta').testa(gira=10, avanti=2)
    torna = _redini(Posa(g).busto(gira=16, avanti=6, piega=2))
    torna.mano('R', (0.10, 0.10, 0.50), lama=(0.42, 0.84, 0.34), filo=(-0.5, -0.1, 0.86)).testa(gira=6, avanti=0)
    return monta([(0.0, g), (0.185, alza), (0.32, carica), (0.395, parte), (0.47, colpo), (0.56, segue), (0.69, fine, 'ferma'), (0.97, torna), (1.25, g)], distese=[(0.0, 0.35, 0.17, 0.08)])


@gesto('carica_travolgente', A, segni=[0.45], scia=[0.36, 0.63], libero=0.87, sella=True)
def carica_travolgente():
    """Carica Travolgente: la spada in resta come una lancia, tirata indietro sul fianco; poi tutto il busto si stende sul collo del destriero dietro la punta."""
    g = sella(A)
    leva = _redini(Posa(g).busto(gira=-16, avanti=8, piega=-2))
    leva.mano('R', (-0.22, -0.24, 0.34), lama=(-0.40, 0.42, 0.82), filo=(-0.3, -0.85, 0.3)).testa(gira=0, avanti=2)
    resta = _redini(Posa(g).busto(gira=-44, avanti=18, piega=-4), avanti=0.08)
    resta.mano('R', (-0.30, -0.12, -0.10), lama=(0.02, 0.06, 1.0), gomito=(-0.75, -0.10, -0.65)).testa(gira=-4, avanti=6)
    parte = _redini(Posa(g).busto(gira=-34, avanti=28, piega=-4), avanti=0.14)
    parte.mano('R', (-0.30, -0.14, -0.04), lama=(0.0, 0.05, 1.0), gomito=(-0.75, -0.18, -0.62)).testa(gira=-2, avanti=6)
    colpo = _redini(Posa(g).busto(gira=26, avanti=42, piega=-4), avanti=0.20, su=0.04)
    colpo.mano('R', (-0.12, -0.02, 0.72), lama=(-0.04, 0.02, 1.0), filo=(0.0, -1.0, 0.02)).testa(gira=0, avanti=6)
    oltre = _redini(Posa(g).busto(gira=34, avanti=46, piega=-4), avanti=0.22, su=0.04)
    oltre.mano('R', (-0.10, 0.00, 0.73), lama=(-0.04, 0.04, 1.0), filo=(0.0, -1.0, 0.04)).testa(gira=0, avanti=6)
    fine = _redini(Posa(g).busto(gira=30, avanti=42, piega=-4), avanti=0.20, su=0.03)
    fine.mano('R', (-0.11, -0.02, 0.72), lama=(-0.04, 0.02, 1.0), filo=(0.0, -1.0, 0.02)).testa(gira=0, avanti=5)
    m = monta([(0.0, g), (0.21, leva), (0.32, resta), (0.38, parte), (0.453, colpo), (0.53, oltre), (0.73, fine, 'ferma'), (0.99, _sopra_il_collo(g, 4)), (1.22, g)],
              rette=[((0.21, 0.32, 0.38, 0.453, 0.53, 0.73), (-0.75, -0.30, -0.55))], distese=[(0.0, 0.30)])
    return trema(m, 0.45, 0.83, 0.8)


@gesto('impennata_ferro', A, segni=[0.60], scia=[0.53, 0.72], libero=1.00, sella=True)
def impennata_ferro():
    """Impennata di Ferro: raccoglie le redini sul petto, il destriero sale e la spada sale con lui dritta al cielo; poi giù, spada e zoccoli insieme.
    Il taglio si apre in fuori, oltre la spalla destra del destriero: diritto davanti, dalla visuale di gioco sarebbe un filo."""
    g = sella(A)
    raccoglie = Posa(g).busto(gira=-10, avanti=24, piega=0)
    raccoglie.mano('R', (-0.14, -0.34, 0.40), lama=(-0.30, 0.52, 0.80), filo=(-0.2, -0.85, 0.48)).mano('L', (0.02, -0.36, 0.30), dita=(-0.4, 0.1, 0.9), pollice=(-0.5, 0.8, 0)).dita('L', 'pugno').testa(gira=0, avanti=12)
    # il destriero gli sale sotto (il dorso si inclina di una trentina di gradi): il busto si stende sul collo e la spada resta dritta al cielo
    sale = Posa(g).busto(gira=-16, avanti=26, piega=2)
    sale.mano('R', (-0.16, 0.42, 0.46), lama=(-0.14, 0.88, 0.46), filo=(0.0, -0.46, 0.88)).mano('L', (0.02, -0.30, 0.30), dita=(-0.5, 0.2, 0.85), pollice=(-0.5, 0.8, 0)).dita('L', 'pugno').testa(gira=0, avanti=6)
    cielo = Posa(g).busto(gira=-26, avanti=22, piega=6)
    cielo.mano('R', (-0.12, 0.64, 0.32), lama=(-0.08, 0.88, 0.47), filo=(0.0, -0.47, 0.88)).mano('L', (0.02, -0.28, 0.30), dita=(-0.5, 0.3, 0.8), pollice=(-0.5, 0.8, 0)).dita('L', 'pugno').testa(gira=-4, avanti=-2)
    volta = Posa(g).busto(gira=-22, avanti=24, piega=4)
    volta.mano('R', (-0.12, 0.62, 0.24), lama=(0.05, 0.93, -0.36), filo=(0.0, 0.36, 0.93)).mano('L', (0.04, -0.32, 0.32), dita=(-0.4, 0.1, 0.9), pollice=(-0.5, 0.8, 0)).dita('L', 'pugno').testa(gira=-2, avanti=6)
    colpo = _redini(Posa(g).busto(gira=8, avanti=42, piega=-12), avanti=0.12)
    colpo.mano('R', (-0.38, -0.22, 0.56), lama=(-0.63, -0.12, 0.77), filo=(-0.25, -0.97, -0.36)).testa(gira=0, avanti=16)
    giu = _redini(Posa(g).busto(gira=14, avanti=52, piega=-15), avanti=0.14)
    giu.mano('R', (-0.46, -0.48, 0.30), lama=(-0.67, -0.59, 0.46), filo=(-0.12, -0.52, -0.84)).testa(gira=0, avanti=20)
    fine = _redini(Posa(g).busto(gira=12, avanti=46, piega=-14), avanti=0.12)
    fine.mano('R', (-0.46, -0.47, 0.31), lama=(-0.69, -0.54, 0.48), filo=(-0.12, -0.56, -0.82)).testa(gira=0, avanti=12)
    m = monta([(0.0, g), (0.19, raccoglie), (0.35, sale), (0.45, cielo), (0.52, volta), (0.605, colpo), (0.69, giu), (0.88, fine, 'ferma'), (1.12, _sopra_il_collo(g)), (1.35, g)], distese=[(0.0, 0.483)])
    return trema(m, 0.60, 0.94, 0.9)


@gesto('galoppo_tuono', A, segni=[0.45, 0.85, 1.25], scia=[0.34, 1.40], libero=1.46, sella=True)
def galoppo_tuono():
    """Galoppo del Tuono: la spada alta contro il cielo a chiamare le saette, poi puntata avanti; a ogni ondata risale di
    traverso, fuori dalla spalla, e ricade sempre più a fondo."""
    g = sella(A)
    alza = _redini(Posa(g).busto(gira=-14, avanti=8, piega=0))
    alza.mano('R', (-0.14, 0.24, 0.50), lama=(-0.10, 0.95, 0.30), filo=(0.0, -0.3, 0.95)).testa(gira=0, avanti=-4)
    cielo = _redini(Posa(g).busto(gira=-26, avanti=-4, piega=6))
    cielo.mano('R', (-0.10, 0.70, 0.06), lama=(-0.04, 1.0, -0.06), filo=(0.0, 0.06, 1.0)).testa(gira=-4, avanti=-20)

    def punta(quanto):
        p = _redini(Posa(g).busto(gira=8 + 14 * quanto, avanti=20 + 20 * quanto, piega=-6 * quanto), avanti=0.10 + 0.08 * quanto)
        return p.mano('R', (-0.14, 0.14 - 0.16 * quanto, 0.70), lama=(0.08, 0.20 - 0.18 * quanto, 0.96), filo=(0.25, -0.95, 0.16 - 0.22 * quanto)).testa(gira=0, avanti=6)

    def su(quanto):
        p = _redini(Posa(g).busto(gira=-8 - 10 * quanto, avanti=14 - 12 * quanto, piega=3), avanti=0.06)
        return p.mano('R', (-0.28, 0.42 + 0.16 * quanto, 0.38 - 0.18 * quanto), lama=(-0.64, 0.76, 0.14 - 0.30 * quanto), filo=(0.45, -0.10, 0.90)).testa(gira=0, avanti=-6 - 8 * quanto)
    m = monta([(0.0, g), (0.20, alza), (0.30, cielo), (0.36, cielo), (0.45, punta(0.3)), (0.53, punta(0.4)), (0.70, su(0.3)), (0.85, punta(0.65)), (0.93, punta(0.75)), (1.10, su(1.0)),
               (1.25, punta(1.0)), (1.33, punta(1.15)), (1.46, punta(1.0), 'ferma'), (1.62, _sopra_il_collo(g, 2, 14)), (1.80, g)], distese=[(0.0, 0.35, 0.17, 0.06)])
    return trema(m, 0.42, 1.44, 0.8)
