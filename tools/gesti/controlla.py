# -*- coding: utf-8 -*-
"""controlla.py — esamina i gesti coi numeri: quello che l'occhio perde in un foglio di fotogrammi.
  python3 tools/gesti/controlla.py                 tutti        python3 tools/gesti/controlla.py lama        un file
  python3 tools/gesti/controlla.py squarcio …      quelli detti
Una riga per gesto; sotto, i difetti trovati con l'istante. Esce con 1 se ce n'è almeno uno grave (✗). Gli avvisi (!) si guardano e si decide."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import moto as M
import gesti as G
from moto import O, PRESE, MANI, MISURE, qv, qm, qi
import anteprima as A

GRANDI = [n for n in M.OSSA if n in ('hips', 'spine', 'spine_1', 'chest', 'neck', 'head') or n.split('_')[0] in ('shoulder', 'upper', 'forearm', 'thigh', 'shin', 'foot')
          or n in ('hand_L', 'hand_R')]
IDX = [O[n] for n in GRANDI]


def _segm(p, a, b):
    """Distanza del punto p dal segmento ab (a schiere)."""
    d = b - a
    t = np.clip(np.sum((p - a) * d, -1) / np.maximum(np.sum(d * d, -1), 1e-9), 0, 1)
    return np.linalg.norm(p - (a + d * t[..., None]), axis=-1)


def _quando(m, dove):
    f = np.flatnonzero(dove)
    pezzi = np.split(f, np.flatnonzero(np.diff(f) > 1) + 1) if len(f) else []
    return ', '.join('%.2f–%.2f' % (x[0] / M.FPS, x[-1] / M.FPS) if len(x) > 1 else '%.2f' % (x[0] / M.FPS) for x in pezzi) + ' s' if len(f) else ''


def _tratti(m, dove, minimo):
    """Il tratto continuo più lungo in cui `dove` è vero, se dura almeno `minimo` secondi."""
    meglio, i = (0, 0), 0
    while i < len(dove):
        if dove[i]:
            k = i
            while k + 1 < len(dove) and dove[k + 1]:
                k += 1
            if k - i > meglio[1] - meglio[0]:
                meglio = (i, k)
            i = k
        i += 1
    if (meglio[1] - meglio[0]) / M.FPS >= minimo:
        r = np.zeros(len(dove), bool)
        r[meglio[0]:meglio[1] + 1] = True
        return r
    return np.zeros(len(dove), bool)


def colpisce(m, voce):
    """La strada del punto che colpisce (punta dell'arma, nocche, piede)."""
    k = voce.get('mano')
    if k and k.startswith('piede'):
        s = k[-1]
        gq, gp = m.mondo()
        f = O['foot_' + s]
        return gp[:, f] + qv(gq[:, f], M.SUOLA[s][1])
    if k in ('R', 'L'):
        return m.punta(k, m.arma if k in MANI.get(m.arma, '') else 'fists')
    if m.arma == 'bow':
        return m.pugno('R')
    if m.arma in ('daggers', 'fists'):
        a, b = m.punta('R'), m.punta('L')
        va, vb = (np.linalg.norm(np.diff(x, axis=0), axis=1).max() for x in (a, b))
        return a if va >= vb else b
    return m.punta('R')


def visto(m, t):
    """Quanta parte dell'arma (o del pugno) si vede guardando il personaggio di spalle, come in gioco; le armi lunghe sono dei mostri, che si guardano da davanti."""
    f = min(int(round(t * M.FPS)), len(m.q) - 1)
    gq, gp = (x[f] for x in m.mondo())
    cam = A.Camera('fronte', 60, 460, 460, (0, 1.4, 0.2)) if m.arma in M.LUNGHE else A.Camera('dietro', 60, 260, 260, (0, 1.1, 0.2))
    tela = A.Tela(cam)
    A.figura(tela, gq, gp, '')
    si = tot = 0
    for s in MANI.get(m.arma, '') or 'RL':
        pr = PRESE[(s, m.arma or 'fists')]
        h = O['hand_' + s]
        o, l = gp[h] + qv(gq[h], pr['centro']), qv(gq[h], pr['lama'])
        su, giu = MISURE[m.arma]
        pts = [o + qv(gq[h], pr['dita']) * 0.05] if m.arma in ('', 'fists') else [o + l * k for k in np.linspace(-giu * 0.8, su, 14)]
        for p in pts:
            q = cam(p)
            x, y = int(q[0]), int(q[1])
            if 0 <= x < cam.w and 0 <= y < cam.h:
                tot += 1
                si += q[2] + 0.05 * cam.pxm > tela.z[y, x]
    return si / max(tot, 1)


def lunga(m, voce, gq, gp, avvisi):
    """Le armi lunghe: la sinistra che dice di tenere l'asta la tiene davvero; l'asta non passa attraverso ciò che chi le usa porta sulla schiena
    (lo schienale di pietra del re delle Vestigia: A.SCHIENA); il ferro corre di taglio, il maglio di faccia. Rende fin dove arriva: metri dal centro della
    figura, a scala 1, a cui tocca ancora chi gioca (un palo di 20 cm dritto davanti)."""
    pr, h, k = PRESE[('R', m.arma)], O['hand_R'], O['chest']
    o, l = gp[:, h] + qv(gq[:, h], pr['centro']), qv(gq[:, h], pr['lama'])
    su, giu = MISURE[m.arma]
    tiene = getattr(m, 'sinistra', None)
    if tiene is not None:
        d = m.pugno('L') - o
        t = (tiene > 0.97) & (np.linalg.norm(d - l * np.sum(d * l, -1, keepdims=True), axis=-1) > 0.055)
        if t.sum() > 2:
            avvisi.append('la sinistra non arriva all\'asta a %s' % _quando(m, t))
    r = qm(gq[:, k], qi(M.CORPO.GQ[k]))
    vicino = np.full(len(m.q), 9.0)
    for a, b, q in A.SCHIENA:
        pa, pb = (gp[:, k] + qv(r, np.array(z) - M.CORPO.GP[k]) for z in (a, b))
        for x in np.linspace(0, 1, 13):
            vicino = np.minimum(vicino, _segm(pa * (1 - x) + pb * x, o - l * giu, o + l * su))
    if vicino.min() < 0.075:
        avvisi.append('l\'asta passa a %.0f cm dallo schienale a %s' % (100 * vicino.min(), _quando(m, vicino < 0.075)))
    if voce['scia'] and m.arma != 'asta':
        v = np.gradient(o + l * su * 0.85, axis=0) * M.FPS
        v = v - l * np.sum(v * l, -1, keepdims=True)
        corre = np.linalg.norm(v, axis=-1)
        c = np.sum(v * qv(gq[:, h], pr['taglio']), -1) / np.maximum(corre, 1e-6)
        t = (np.arange(len(c)) >= voce['scia'][0] * M.FPS) & (np.arange(len(c)) <= voce['scia'][1] * M.FPS) & (corre > 14)
        if t.any() and c[t].min() < 0.6:
            avvisi.append('il ferro arriva di piatto (%.2f) a %s' % (c[t].min(), _quando(m, t & (c < 0.6))))
    if not voce['scia']:
        return 0.0
    # fra un fotogramma e l'altro il ferro fa anche 70 cm: in mezzo si interpola
    t = np.arange(voce['scia'][0], voce['scia'][1] + 0.03, 1 / 480)
    oo, ll = (np.stack([np.interp(t, np.arange(len(q)) / M.FPS, q[:, i]) for i in range(3)], 1) for q in (o, l))
    p = oo[:, None] + M.qn(ll)[:, None] * np.linspace(su - 0.45, su, 12)[None, :, None]
    lato = np.abs(p[..., 0])
    arriva = float(np.where(lato < 0.2, p[..., 2] + np.sqrt(np.maximum(0.04 - lato ** 2, 0)), 0.0).max())
    if voce['fino'] and arriva < voce['fino']:
        avvisi.append('dice di arrivare a %.2f m (`fino`), ma il ferro si ferma a %.2f' % (voce['fino'], arriva))
    return arriva


def esamina(nome):
    voce, m = G.GESTI[nome], G.costruisci(nome)
    gravi, avvisi = [], []
    gq, gp = m.mondo()
    F = len(m.q)
    if not np.isfinite(m.q).all() or not np.isfinite(m.p).all():
        return ['numeri non validi'], [], {}
    # comincia e finisce dove deve
    if voce['anello']:
        d = np.degrees(np.linalg.norm(M.qlog(qm(qi(m.q[0]), m.q[-1])), axis=-1)).max()
        if d > 1.0 or np.linalg.norm(m.p[0] - m.p[-1]) > 0.005:
            gravi.append('l\'anello non si chiude: %.0f°, %.1f cm' % (d, 100 * np.linalg.norm(m.p[0] - m.p[-1])))
    else:
        ossa = [k for k in M.PARTE_ALTA if '_' not in M.OSSA[k][6:] or not M.OSSA[k].startswith('hand_')] if voce['sella'] else [O[n] for n in GRANDI]
        for f, quale in ((0, 'non parte'), (-1, 'non finisce'))[1 if voce.get('catena') else 0:]:
            rq, rp = (G.inizio(nome) if f == 0 else G.sella() if voce['sella'] else G.guardia(voce['arma'])).risolvi()
            d = np.degrees(np.linalg.norm(M.qlog(qm(qi(m.q[f][ossa]), rq[ossa])), axis=-1))
            b = 0 if voce['sella'] else np.linalg.norm(m.p[f] - rp) * 100
            if d.max() > 3 or b > 2:
                gravi.append('%s in guardia: %s fuori di %.0f°, bacino di %.1f cm' % (quale, M.OSSA[ossa[int(np.argmax(d))]], d.max(), b))
    # strappi: un osso che cambia velocità di colpo
    w = np.degrees(M.qlog(qm(qi(m.q[:-1]), m.q[1:]))) * M.FPS
    a = np.linalg.norm(np.diff(w, axis=0), axis=-1)[:, IDX]
    limite = np.array([900.0 if n in ('hips', 'spine', 'spine_1', 'chest', 'neck', 'head') else 2600.0 if n.startswith('hand') else 1900.0 for n in GRANDI])
    r = a / limite
    if r.size and r.max() > 1:
        f, k = np.unravel_index(np.argmax(r), r.shape)
        (gravi if r.max() > 1.8 else avvisi).append('strappo di %s a %.2f s (%.1f volte il limite)' % (GRANDI[k], (f + 1) / M.FPS, r.max()))
    a = np.linalg.norm(np.diff(m.p, 2, axis=0), axis=1) * M.FPS
    if len(a) and a.max() > 0.9:
        (gravi if a.max() > 1.8 else avvisi).append('il bacino parte o si ferma di colpo a %.2f s (%.1f m/s in un fotogramma)' % ((np.argmax(a) + 1) / M.FPS, a.max()))
    # il colpo
    st = colpisce(m, voce)
    v = np.linalg.norm(np.gradient(st, axis=0), axis=1) * M.FPS
    dati = {'dura': m.dura, 'max': float(v.max()), 'quando': float(np.argmax(v) / M.FPS)}
    if voce['segni'] and not voce['anello']:
        s = voce['segni'][0]
        i = int(round(s * M.FPS))
        if i >= F:
            gravi.append('segno %.2f oltre la fine' % s)
            i = F - 1
        if voce['arma'] != 'bow' and not voce['corda']:
            x0, x1 = max(0, i - 12), min(F, i + 10)
            avanti = x0 + int(np.argmax(st[x0:x1, 2]))
            dati['avanti'] = avanti / M.FPS
            if abs(avanti - i) > 4 and abs(int(np.argmax(v[x0:x1])) + x0 - i) > 4:
                avvisi.append('segno detto a %.2f, ma il colpo è più avanti a %.2f e più veloce a %.2f' % (s, avanti / M.FPS, (x0 + int(np.argmax(v[x0:x1]))) / M.FPS))
        prima = v[:max(1, i - 6)]
        if prima.size > 6 and v[max(0, i - 5):i + 5].max() < 2.0 * np.median(prima) and not voce['corda']:
            avvisi.append('il colpo non scatta: %.0f m/s contro %.0f della carica' % (v[max(0, i - 5):i + 5].max(), np.median(prima)))
        limite = {'sword': 55, 'staff': 45, 'daggers': 34, 'fists': 24, 'asta': 44, 'falce': 44}.get(m.arma, 40)
        if voce['arma'] != 'bow' and v.max() > limite:
            avvisi.append('il colpo è troppo veloce per vederlo: %.0f m/s (al più %d): allarga il tratto del colpo' % (v.max(), limite))
        dati['visto'] = float(np.mean([visto(m, t) for t in np.clip(np.array([s - 0.18, s - 0.08, s, s + 0.08]), 0, m.dura)]))
        if dati['visto'] < 0.45:
            avvisi.append('%s l\'arma si vede poco: %d%%' % ('da davanti' if m.arma in M.LUNGHE else 'di spalle', 100 * dati['visto']))
    # i piedi
    if not voce['sella']:
        for s in 'LR':
            q = m.suola(s)
            if q.min() < -0.02:
                (gravi if q.min() < -0.05 else avvisi).append('piede %s sotto terra di %.0f cm a %.2f s' % (s, -100 * q.min(), np.argmin(q) / M.FPS))
            # scivola il punto della suola che tocca terra, non la caviglia: chi gira sulla pianta, o alza il tallone, sta fermo dove poggia
            f = O['foot_' + s]
            pts = np.stack([gp[:, f] + qv(gq[:, f], p) for p in M.SUOLA[s]], 1)
            vp = np.linalg.norm(np.gradient(pts, axis=0)[:, :, [0, 2]], axis=-1) * M.FPS
            vp = np.where(pts[:, :, 1] < q[:, None] + 0.012, vp, np.inf).min(1)
            sc = _tratti(m, (q < 0.012) & (vp > 0.35), 0.07)
            if sc.any():
                strada = vp[sc].sum() / M.FPS
                if strada > 0.04:
                    (gravi if strada > 0.15 else avvisi).append('piede %s scivola di %.0f cm a %s' % (s, 100 * strada, _quando(m, sc)))
        aria = np.minimum(m.suola('L'), m.suola('R'))
        dati['aria'] = float(aria.max())
    # l'arma attraverso il corpo o il terreno
    torso = (gp[:, O['hips']], gp[:, O['neck']])
    for s in MANI.get(m.arma, ''):
        pr = PRESE[(s, m.arma)]
        h = O['hand_' + s]
        o, l = gp[:, h] + qv(gq[:, h], pr['centro']), qv(gq[:, h], pr['lama'])
        su, giu = MISURE[m.arma]
        basso = np.minimum((o + l * su)[:, 1], (o - l * giu)[:, 1])
        if m.arma == 'maglio':          # la testa del maglio è lunga: tocca terra prima della cima
            f = qv(gq[:, h], pr['taglio'])
            basso = np.min([basso] + [(o + l * k + f * z)[:, 1] for k in (1.05, 1.42) for z in (-0.28, 0.28)], 0)
        if basso.min() < -0.05 and not voce['sella']:
            avvisi.append('arma sotto terra di %.0f cm a %.2f s' % (-100 * basso.min(), np.argmin(basso) / M.FPS))
        ks = np.linspace(-giu, su, 16) if m.arma != 'bow' else np.linspace(-0.4, 0.4, 7)
        for cosa, (p0, p1), raggio in (('busto', torso, 0.115), ('testa', (gp[:, O['head']], gp[:, O['head']] + np.array([0, 0.16, 0])), 0.10),
                                       ('coscia R', (gp[:, O['thigh_R']], gp[:, O['shin_R']]), 0.055), ('coscia L', (gp[:, O['thigh_L']], gp[:, O['shin_L']]), 0.055)):
            if voce['sella'] and cosa.startswith('coscia'):
                continue
            d = np.min([_segm(o + l * k, p0, p1) for k in ks if abs(k) > 0.06], 0)
            t = d < raggio
            if t.any():
                (gravi if d.min() < raggio * 0.55 and t.sum() > 2 else avvisi).append('l\'arma (%s) entra nel corpo: %s, a %s' % (s, cosa, _quando(m, t)))
    if m.arma in M.LUNGHE:
        dati['arriva'] = lunga(m, voce, gq, gp, avvisi)
    for s in 'LR':
        t = _segm(m.pugno(s), *torso) < 0.13
        if t.sum() > 2:
            avvisi.append('mano %s dentro il busto a %s' % (s, _quando(m, t)))
        c, a_, b, h = M.BRACCIO[s]
        tors, piega = M.torsione_polso(s, gq[:, b], gq[:, h])
        # la torsione vera è doppia di quella rimasta alla mano: l'altra metà l'ha presa l'avambraccio
        t = piega > 82
        if t.sum() > 3:
            avvisi.append('polso %s piegato di %.0f° a %s' % (s, piega.max(), _quando(m, t)))
        t = np.abs(tors) > 85
        if t.sum() > 3:
            avvisi.append('polso %s torto di %.0f° a %s' % (s, np.abs(tors).max(), _quando(m, t)))
    # lo sguardo
    if voce['segni'] and not voce['sella']:
        n = min(F, int(round((voce['segni'][-1] + 0.1) * M.FPS)))
        g = M.angoli(qm(gq[:n, O['head']], qi(M.NEUTRO.gq[O['head']])[None]))[0]
        t = np.abs(g) > 55
        if t.mean() > 0.35:
            avvisi.append('la testa non guarda il nemico a %s' % _quando(m, t))
    return gravi, avvisi, dati


def main():
    detti = sys.argv[1:]
    nomi = [n for n, v in G.GESTI.items() if not detti or n in detti or v['file'][:-3] in detti]
    tanti = 0
    for n in nomi:
        gravi, avvisi, d = esamina(n)
        v = G.GESTI[n]
        tanti += len(gravi)
        print('%s %-24s %-8s %.2f s  segni %-16s punta %4.0f m/s a %.2f%s%s' % ('✗' if gravi else '!' if avvisi else '✓', n, v['arma'], d.get('dura', 0),
              ' '.join('%.2f' % s for s in v['segni']) or '—', d.get('max', 0), d.get('quando', 0), '  si vede %d%%' % (100 * d['visto']) if 'visto' in d else '',
              '  arriva a %.2f m' % d['arriva'] if d.get('arriva') else ''))
        for g in gravi:
            print('    ✗', g)
        for a in avvisi:
            print('    !', a)
    print('%d gesti, %d difetti gravi' % (len(nomi), tanti))
    sys.exit(1 if tanti else 0)


if __name__ == '__main__':
    main()
