#!/usr/bin/env python3
"""I guerrieri delle Mille Lanterne, scolpiti: vasi e bruciaprofumi a forma d'uomo, vuoti, con la brace dentro.

Non sono corpi umani tinti: ogni figura è fatta di gusci staccati (testa, busto, cosce, stinchi, dita…), ognuno legato a un osso solo, come le parti di un vaso
rotto e rimontato. Dove due gusci s'incontrano resta una fessura, e dentro si vede il fuoco. Per il disegno è un pezzo solo; quando il guerriero muore il client lo
separa di nuovo osso per osso e i cocci cadono (`godot/script/cocci.gd`).

    python3 tools/effetti/terrecotte.py                          scrive godot/modelli/terrecotte.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/terrecotte.py --foto cartella          anche un foglio di anteprima per ogni figura
    python3 tools/effetti/terrecotte.py --solo coccio_1 --foto cartella [--pezzi busto,testa] [--svelto]      soltanto l'anteprima
    python3 tools/effetti/terrecotte.py --capo shen              un capo solo: scrive godot/modelli/capo_shen.glb (con --svelto è una bozza: non si tiene)

I capi delle Prove (note/mostri.md, Blocco 33) hanno un modulo a testa, `capo_NOME.py`, con le loro FIGURE, PARTI, ARMI e TINTE, e un file a testa,
`godot/modelli/capo_NOME.glb`: il gioco lo carica solo quando quel capo c'è (Mostri.CAVI, voce `file`).

Si scolpisce nella posa a braccia aperte di `base_uomo.glb`, nelle sue misure (2,35 m da terra alla cima del capo): da lì si prendono le ossa, e nel gioco la pelle
si aggancia al suo scheletro, perciò camminano, combattono e impugnano le armi come tutti gli altri.
Colori dei vertici: R = luce nelle pieghe, G = 1 dentro al vuoto (dove si vede la brace), B = spigolo, A = 1 - fuliggine. UV = (materiale, parte del corpo):
materiali 0 argilla, 1 stoffa, 2 lamelle, 3 capelli e cuoio, 4 borchie; le parti in PARTI, servono al materiale per sapere come girano le file di piastre.
"""
import argparse, glob, hashlib, importlib, inspect, json, os, re, struct, sys, time
from concurrent.futures import ProcessPoolExecutor
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI); sys.path.insert(0, os.path.join(QUI, '..', 'gesti'))
import cavi_forme
from cavi_forme import V, giro, dita, falange, palmo, pezzo, specchiato
import cavi_argilla as A, cavi_bronzo as B, cavi_arenaria as R, cavi_prove as E
from belve_rete import disegna, tavola
from bestie_glb import Glb

RADICE = os.path.join(QUI, '..', '..', 'godot', 'modelli')


# ------------------------------------------------------------------ le figure
# Ogni figura: la famiglia delle sue parti e lo stile che le formule leggono. `destra`: le parti che da quel lato sono fatte in un altro modo (spezzate).
FIGURE = {
    'coccio_1': {'fam': 'argilla', 'seme': 0, 'testa': A.testa_nodo},
    'coccio_2': {'fam': 'argilla', 'seme': 3, 'testa': A.testa_rotta, 'sbreccia': 0.0060, 'buco': True, 'destra': {'braccio': {'monco': True}}},
    'bronzo_1': {'fam': 'bronzo', 'seme': 5, 'testa': B.testa_monte},
    'bronzo_2': {'fam': 'bronzo', 'seme': 8, 'testa': B.testa_calderone, 'grosso': True},
    'arenaria_1': {'fam': 'arenaria', 'seme': 2, 'testa': R.testa_velata},
    'arenaria_2': {'fam': 'arenaria', 'seme': 6, 'testa': R.testa_cobra, 'campione': True},
    'avaro_1': {'fam': 'avaro', 'seme': 4, 'testa': E.testa_moneta},
    'scoria_1': {'fam': 'scoria', 'seme': 1, 'testa': E.testa_scoria, 'dita': 1.6},
    'sigilli_1': {'fam': 'sigilli', 'seme': 7, 'testa': E.testa_campana, 'grosso': True},
}

# nome: (numero per il materiale, osso, formula, angoli della griglia, passo, triangoli, si specchia)
PARTI = {
    'argilla': {
        'busto': (0, 'chest', A.busto, (-0.36, 1.38, -0.30), (0.36, 2.09, 0.28), 0.0078, 2600, False),
        'vita': (6, 'spine', A.vita, (-0.25, 1.30, -0.23), (0.25, 1.62, 0.20), 0.0085, 420, False),
        'bacino': (3, 'hips', A.bacino, (-0.31, 0.95, -0.32), (0.31, 1.45, 0.28), 0.0078, 1000, False),
        'coscia': (2, 'thigh_L', A.coscia, (-0.03, 0.64, -0.42), (0.42, 1.30, 0.34), 0.0080, 1500, True),
        'stinco': (7, 'shin_L', A.stinco, (0.00, 0.08, -0.29), (0.30, 0.86, 0.14), 0.0070, 800, True),
        'piede': (7, 'foot_L', A.piede, (0.03, -0.03, -0.25), (0.28, 0.24, 0.25), 0.0070, 420, True),
        'braccio': (1, 'upper_arm_L', A.braccio, (0.17, 1.66, -0.32), (0.64, 2.12, 0.16), 0.0072, 1300, True),
        'avambraccio': (4, 'forearm_L', A.avambraccio, (0.52, 1.74, -0.25), (0.95, 2.05, 0.07), 0.0065, 600, True),
        'collo': (6, 'neck', A.collo, (-0.14, 1.92, -0.16), (0.14, 2.16, 0.12), 0.0080, 160, False),
        'testa': (8, 'head', None, (-0.21, 2.00, -0.22), (0.21, 2.50, 0.20), 0.0052, 2800, False),
        'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
    },
    'bronzo': {
        'busto': (0, 'chest', B.busto, (-0.40, 1.44, -0.34), (0.40, 2.05, 0.34), 0.0078, 3600, False),
        'vita': (6, 'spine', B.vita, (-0.25, 1.30, -0.23), (0.25, 1.66, 0.20), 0.0075, 1100, False),
        'bacino': (3, 'hips', B.bacino, (-0.34, 0.99, -0.36), (0.34, 1.44, 0.28), 0.0078, 1100, False),
        'coscia': (2, 'thigh_L', B.coscia, (-0.02, 0.62, -0.38), (0.46, 1.32, 0.32), 0.0078, 1700, True),
        'stinco': (7, 'shin_L', B.stinco, (-0.02, 0.08, -0.24), (0.32, 0.88, 0.18), 0.0070, 1000, True),
        'piede': (7, 'foot_L', B.piede, (0.00, -0.03, -0.27), (0.31, 0.26, 0.26), 0.0068, 700, True),
        'braccio': (1, 'upper_arm_L', B.braccio, (0.02, 1.64, -0.34), (0.64, 2.24, 0.16), 0.0074, 1700, True),
        'avambraccio': (4, 'forearm_L', B.avambraccio, (0.52, 1.72, -0.27), (0.96, 2.07, 0.09), 0.0065, 700, True),
        'collo': (6, 'neck', B.collo, (-0.15, 1.92, -0.17), (0.15, 2.16, 0.13), 0.0075, 260, False),
        'testa': (5, 'head', None, (-0.28, 2.00, -0.26), (0.28, 2.68, 0.24), 0.0058, 4200, False),
        'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
    },
    'arenaria': {
        'busto': (0, 'chest', R.busto, (-0.42, 1.28, -0.34), (0.42, 2.09, 0.29), 0.0080, 3200, False),
        'vita': (6, 'spine', R.vita, (-0.24, 1.30, -0.20), (0.24, 1.63, 0.17), 0.0080, 600, False),
        'bacino': (3, 'hips', R.bacino, (-0.28, 0.85, -0.40), (0.28, 1.45, 0.31), 0.0080, 1300, False),
        'coscia': (2, 'thigh_L', R.coscia, (-0.03, 0.64, -0.41), (0.41, 1.34, 0.34), 0.0082, 1700, True),
        'stinco': (7, 'shin_L', R.stinco, (-0.01, 0.08, -0.29), (0.31, 0.88, 0.17), 0.0072, 900, True),
        'piede': (7, 'foot_L', R.piede, (0.04, -0.03, -0.24), (0.26, 0.24, 0.21), 0.0068, 480, True),
        'braccio': (1, 'upper_arm_L', R.braccio, (0.13, 1.68, -0.31), (0.66, 2.20, 0.14), 0.0076, 1500, True),
        'avambraccio': (4, 'forearm_L', R.avambraccio, (0.52, 1.75, -0.24), (0.95, 2.04, 0.06), 0.0065, 700, True),
        'collo': (6, 'neck', R.collo, (-0.14, 1.92, -0.16), (0.14, 2.16, 0.12), 0.0080, 160, False),
        'testa': (5, 'head', None, (-0.35, 1.86, -0.27), (0.35, 2.65, 0.31), 0.0058, 4200, False),
        'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
    },
}

PARTI['avaro'] = {**PARTI['argilla'],
    'busto': (5, 'chest', E.busto_giara, (-0.40, 1.33, -0.36), (0.40, 2.06, 0.42), 0.0080, 5600, False),
    'vita': (6, 'spine', E.vita_avaro, (-0.23, 1.28, -0.20), (0.23, 1.51, 0.17), 0.0100, 160, False),
    'bacino': (5, 'hips', E.bacino_avaro, (-0.32, 0.92, -0.28), (0.33, 1.44, 0.34), 0.0080, 3000, False),
    'coscia': (5, 'thigh_L', E.coscia_avaro, (-0.03, 0.64, -0.42), (0.43, 1.30, 0.36), 0.0080, 1800, True),
    'braccio': (5, 'upper_arm_L', E.braccio_avaro, (0.08, 1.74, -0.30), (0.64, 2.14, 0.12), 0.0072, 3400, True),
    'avambraccio': (5, 'forearm_L', E.avambraccio_avaro, (0.52, 1.72, -0.27), (0.96, 2.07, 0.09), 0.0072, 700, True),
    'collo': (6, 'neck', E.collo_monete, (-0.12, 1.95, -0.14), (0.12, 2.18, 0.10), 0.0072, 420, False),
    'testa': (5, 'head', None, (-0.46, 2.06, -0.16), (0.46, 2.68, 0.14), 0.0064, 3200, False),
}
PARTI['scoria'] = {
    'busto': (5, 'chest', E.busto_scoria, (-0.50, 1.40, -0.72), (0.50, 2.42, 0.30), 0.0098, 6200, False),
    'vita': (6, 'spine', E.vita_scoria, (-0.26, 1.28, -0.24), (0.26, 1.64, 0.20), 0.0095, 800, False),
    'bacino': (5, 'hips', E.bacino_scoria, (-0.36, 0.84, -0.38), (0.36, 1.47, 0.32), 0.0095, 2200, False),
    'coscia': (5, 'thigh_L', E.coscia_scoria, (-0.02, 0.62, -0.27), (0.47, 1.45, 0.18), 0.0095, 1200, True),
    'stinco': (7, 'shin_L', E.stinco_scoria, (-0.03, 0.08, -0.32), (0.37, 0.86, 0.28), 0.0090, 1200, True),
    'piede': (7, 'foot_L', E.piede_scoria, (-0.01, -0.03, -0.26), (0.34, 0.25, 0.29), 0.0085, 700, True),
    'braccio': (5, 'upper_arm_L', E.braccio_scoria, (0.06, 1.72, -0.30), (0.64, 2.28, 0.14), 0.0090, 1500, True),
    'avambraccio': (5, 'forearm_L', E.avambraccio_scoria, (0.50, 1.66, -0.33), (1.00, 2.20, 0.15), 0.0085, 1400, True),
    'testa': (5, 'head', None, (-0.34, 1.96, -0.42), (0.34, 2.62, 0.24), 0.0072, 3600, False),
    'palmo': (6, 'hand_L', E.palmo_scoria, (0.85, 1.78, -0.21), (1.13, 1.98, 0.06), 0.0080, 260, True),
}
PARTI['sigilli'] = {**PARTI['bronzo'],
    'busto': (0, 'chest', E.busto_sigilli, (-0.40, 1.44, -0.36), (0.40, 2.05, 0.32), 0.0078, 4200, False),
    'testa': (5, 'head', None, (-0.22, 1.92, -0.22), (0.22, 2.64, 0.20), 0.0058, 4200, False),
}

# le armi, nelle misure della mano che le impugna: l'impugnatura nell'origine, la lama o l'asta lungo +Y, le facce verso ±Z
ARMI = {
    'arma_spada': (B.spada, (-0.16, -0.26, -0.07), (0.16, 1.32, 0.07), 0.0068, 900),
    'arma_lancia': (B.lancia, (-0.16, -1.08, -0.10), (0.16, 1.98, 0.10), 0.0085, 900),
    'arma_alabarda': (B.alabarda, (-0.42, -1.10, -0.10), (0.42, 2.02, 0.10), 0.0088, 1300),
    'arma_maglio': (B.maglio, (-0.24, -0.92, -0.34), (0.24, 1.56, 0.34), 0.0095, 1200),
    'arma_scimitarra': (R.scimitarra, (-0.42, -0.27, -0.07), (0.16, 1.30, 0.07), 0.0068, 900),
    'arma_falcione': (R.falcione, (-0.30, -1.05, -0.10), (0.30, 2.00, 0.10), 0.0088, 1300),
    'arma_stadera': (E.stadera, (-0.23, -1.08, -0.23), (0.23, 1.66, 0.23), 0.0090, 1500),
    'arma_incudine': (E.incudine, (-0.19, -0.98, -0.32), (0.19, 1.62, 0.47), 0.0095, 1600),
    'arma_timbro': (E.timbro, (-0.19, -0.94, -0.24), (0.19, 1.56, 0.24), 0.0088, 1700),
}

SERBO = os.path.expanduser('~/.cache/regni/cavi')              # i pezzi già scolpiti: si rifanno solo quelli la cui formula è cambiata


def ossa():
    """Le ossa di base_uomo: nomi, padri, trasformazioni locali e la pelle, come stanno nel file."""
    g = Glb(os.path.join(RADICE, 'base_uomo.glb')); j = g.j; pelle_ = j['skins'][0]
    inv = g.accessor(pelle_['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    nomi = [j['nodes'][i]['name'] for i in pelle_['joints']]
    dove = {n: np.linalg.inv(m)[:3, 3] for n, m in zip(nomi, inv)}
    return g, pelle_, nomi, inv, dove


def _firma(f, *altro):
    """Le parole della formula, delle sue aiutanti (i nomi che comincia con _) e degli attrezzi: se non cambiano, il pezzo già scolpito va bene."""
    mod, visti, testi = sys.modules[f.__module__], set(), []
    def leggi(g):
        if g in visti:
            return
        visti.add(g); s = inspect.getsource(g); testi.append(s)
        for n in sorted(set(re.findall(r'\b[A-Za-z_][A-Za-z_0-9]*\b', s))):
            h = getattr(mod, n, None)
            if inspect.isfunction(h) and h.__module__ == f.__module__:
                leggi(h)
            elif n in mod.__dict__ and not hasattr(cavi_forme, n) and isinstance(h, (int, float, str, tuple, list, dict, np.ndarray)):
                testi.append(n + '=' + (repr(h.tolist()) if isinstance(h, np.ndarray) else repr(h)))          # le misure scritte fuori dalle formule contano anche loro
    leggi(f)
    if f.__closure__ or f.__defaults__:                          # le formule fatte in serie (uno stendardo per faccia) si distinguono solo da quello che si portano dentro
        testi.append(repr([getattr(c.cell_contents, '__name__', c.cell_contents) for c in f.__closure__ or ()] + list(f.__defaults__ or ())))
    if hasattr(f, 'importa'):                                    # chi conta di più quando si tolgono triangoli
        leggi(f.importa)
    testi.append(inspect.getsource(cavi_forme)); testi.append(repr(altro)); return hashlib.sha1('\n'.join(testi).encode()).hexdigest()[:20]


def _fatto(f, st, mn, mx, passo, meta):
    """Un guscio, dal serbo se la formula è la stessa."""
    pulito = {k: (v.__name__ if callable(v) else v) for k, v in st.items()}
    dove = os.path.join(SERBO, _firma(f, pulito, mn, mx, passo, meta) + '.npz')
    if os.path.exists(dove):
        z = np.load(dove); return tuple(z['a%d' % i] for i in range(5))
    z = pezzo(lambda p: f(p, st), mn, mx, passo, meta, getattr(f, 'importa', None)); os.makedirs(SERBO, exist_ok=True)
    np.savez(dove + '.%d.npz' % os.getpid(), **{'a%d' % i: q for i, q in enumerate(z)}); os.replace(dove + '.%d.npz' % os.getpid(), dove); return z


def _lavoro(q):
    nome, parte, st, svelto, lato = q; fam = FIGURE[nome]['fam']; numero, osso, f, mn, mx, passo, meta, doppio = PARTI[fam][parte]; t0 = time.time()
    cavi_forme.CHI[0] = nome + ' ' + parte
    z = _fatto(f or st['testa'], st, mn, mx, passo * (1.5 if svelto else 1.0), meta); return nome, parte, lato, z, time.time() - t0


def _arma(q):
    nome, svelto = q; f, mn, mx, passo, meta = ARMI[nome]; cavi_forme.CHI[0] = nome; t0 = time.time(); return nome, _fatto(f, {'seme': 0}, mn, mx, passo * (1.5 if svelto else 1.0), meta), time.time() - t0


def figure(nomi_f, dove, solo=None, svelto=False, fili=2, parla=True):
    """Tutti i gusci delle figure chieste, ognuno col suo osso: {figura: [(osso, numero della parte, P, n, colori, materiale, T)]}."""
    lavori = []
    for nome in nomi_f:
        st = FIGURE[nome]
        for parte in PARTI[st['fam']]:
            if solo and parte not in solo:
                continue
            lavori.append((nome, parte, st, svelto, 'L')); altro = st.get('destra', {}).get(parte)
            if altro:
                lavori.append((nome, parte, {**st, **altro}, svelto, 'R'))
    esce = {n: [] for n in nomi_f}; diversi = {(q[0], q[1]) for q in lavori if q[4] == 'R'}
    with ProcessPoolExecutor(max(1, fili)) as squadra:
        for nome, parte, lato, z, quanto in squadra.map(_lavoro, lavori):
            numero, osso, doppio = (PARTI[FIGURE[nome]['fam']][parte][i] for i in (0, 1, 7))
            if lato == 'L':
                esce[nome].append((osso, numero) + z)
            if doppio and (lato == 'R' or (nome, parte) not in diversi):
                esce[nome].append((osso[:-1] + 'R', numero) + specchiato(z))
            if parla:
                print('  %s %-12s %6d triangoli, %.1f s' % (nome, parte, len(z[4]), quanto), flush=True)
    if not solo or 'dita' in solo:
        for grosse in sorted({FIGURE[n].get('dita', 1.0) for n in nomi_f}):
            for osso, a, b, ra, rb in dita(dove):
                c0, c1 = np.minimum(a, b) - 0.04 * grosse, np.maximum(a, b) + 0.04 * grosse; z = pezzo(lambda p: falange(p, a, b, ra * grosse, rb * grosse), tuple(c0), tuple(c1), 0.0085 * grosse ** 0.6, 44)
                for nome in nomi_f:
                    if FIGURE[nome].get('dita', 1.0) == grosse:
                        esce[nome].append((osso, 6) + z); esce[nome].append((osso.replace('_L_', '_R_'), 6) + specchiato(z))
    return esce


def insieme(pezzi, nomi):
    """Tutto in una mesh sola: punti, normali, colori, (materiale, parte), triangoli, osso di ogni punto."""
    P, N, C, U, T, O = [], [], [], [], [], []; n = 0
    for osso, numero, p, nn, c, m, t in pezzi:
        P.append(p); N.append(nn); C.append(c); U.append(np.stack([m, np.full(len(p), float(numero))], 1)); T.append(t + n); O.append(np.full(len(p), nomi.index(osso))); n += len(p)
    return tuple(np.concatenate(x) for x in (P, N, C, U, T, O))


def scrivi(dove, tutte, armi, g, pelle_, inv):
    """Un .glb con lo scheletro di base_uomo e una mesh legata alle ossa per ogni figura; le armi, senza ossa."""
    j0 = g.j; buf = bytearray(); viste, acc, mesh = [], [], []
    def metti(x, tipo, comp, meta=None, limiti=False, norma=False):
        while len(buf) % 4:
            buf.append(0)
        v = {'buffer': 0, 'byteOffset': len(buf), 'byteLength': x.nbytes}
        if meta:
            v['target'] = meta
        viste.append(v); buf.extend(x.tobytes()); a = {'bufferView': len(viste) - 1, 'componentType': comp, 'count': len(x), 'type': tipo}
        if limiti:
            a['min'], a['max'] = [float(q) for q in x.min(0)], [float(q) for q in x.max(0)]
        if norma:
            a['normalized'] = True
        acc.append(a); return len(acc) - 1
    radici_sciolte = []; giunti = pelle_['joints']; tutti = set(giunti); radici = [i for i in giunti if not any(i in j0['nodes'][k].get('children', []) for k in tutti)]
    nuovo = {i: k + 1 for k, i in enumerate(giunti)}; nodi = [{'name': 'scheletro', 'children': [nuovo[i] for i in radici]}]
    for i in giunti:
        o = {k: v for k, v in j0['nodes'][i].items() if k in ('name', 'translation', 'rotation', 'scale')}
        figli = [nuovo[c] for c in j0['nodes'][i].get('children', []) if c in nuovo]
        if figli:
            o['children'] = figli
        nodi.append(o)
    # se la radice aveva un padre con una sua trasformazione, la si tiene
    padre = next((n for n in j0['nodes'] if radici[0] in n.get('children', [])), None)
    if padre:
        nodi[0].update({k: v for k, v in padre.items() if k in ('translation', 'rotation', 'scale')})
    im = metti(inv.transpose(0, 2, 1).astype('<f4').reshape(-1, 16), 'MAT4', 5126)
    for nome, (P, N, C, U, T, O) in tutte.items():
        W = np.zeros((len(P), 4), np.float32); W[:, 0] = 1; J = np.zeros((len(P), 4), np.uint8); J[:, 0] = O
        attr = {'POSITION': metti(P.astype('<f4'), 'VEC3', 5126, 34962, True), 'NORMAL': metti(N.astype('<f4'), 'VEC3', 5126, 34962), 'COLOR_0': metti(np.round(C * 255).astype(np.uint8), 'VEC4', 5121, 34962, norma=True),
                'TEXCOORD_0': metti(U.astype('<f4'), 'VEC2', 5126, 34962), 'JOINTS_0': metti(J, 'VEC4', 5121, 34962), 'WEIGHTS_0': metti(W, 'VEC4', 5126, 34962)}
        assert len(P) < 65535, nome
        mesh.append({'name': nome, 'primitives': [{'attributes': attr, 'indices': metti(T.reshape(-1).astype('<u2'), 'SCALAR', 5123, 34963)}]})
        nodi.append({'name': nome, 'mesh': len(mesh) - 1, 'skin': 0}); nodi[0]['children'].append(len(nodi) - 1)
    for nome, (P, N, C, m, T) in armi.items():
        U = np.stack([m, np.full(len(P), 9.0)], 1)
        attr = {'POSITION': metti(P.astype('<f4'), 'VEC3', 5126, 34962, True), 'NORMAL': metti(N.astype('<f4'), 'VEC3', 5126, 34962), 'COLOR_0': metti(np.round(C * 255).astype(np.uint8), 'VEC4', 5121, 34962, norma=True),
                'TEXCOORD_0': metti(U.astype('<f4'), 'VEC2', 5126, 34962)}
        mesh.append({'name': nome, 'primitives': [{'attributes': attr, 'indices': metti(T.reshape(-1).astype('<u2'), 'SCALAR', 5123, 34963)}]})
        nodi.append({'name': nome, 'mesh': len(mesh) - 1}); radici_sciolte.append(len(nodi) - 1)
    while len(buf) % 4:
        buf.append(0)
    j = {'asset': {'version': '2.0', 'generator': 'terrecotte.py'}, 'scene': 0, 'scenes': [{'nodes': [0] + radici_sciolte}], 'nodes': nodi, 'meshes': mesh, 'skins': [{'name': 'scheletro', 'joints': [nuovo[i] for i in giunti], 'inverseBindMatrices': im}],
         'accessors': acc, 'bufferViews': viste, 'buffers': [{'byteLength': len(buf)}]}
    b = json.dumps(j, separators=(',', ':')).encode(); b += b' ' * (-len(b) % 4)
    with open(dove, 'wb') as fh:
        fh.write(struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(b) + 8 + len(buf))); fh.write(struct.pack('<II', len(b), 0x4E4F534A) + b); fh.write(struct.pack('<II', len(buf), 0x004E4942) + bytes(buf))


# ------------------------------------------------------------------ l'anteprima
TINTE = {'coccio': ((0.42, 0.20, 0.115), (0.40, 0.085, 0.055), (0.20, 0.115, 0.085), (0.085, 0.060, 0.052), (0.46, 0.33, 0.15), (3.0, 0.85, 0.12)),
         'bronzo': ((0.30, 0.21, 0.11), (0.19, 0.15, 0.095), (0.26, 0.19, 0.10), (0.085, 0.080, 0.085), (0.62, 0.45, 0.18), (3.0, 0.85, 0.12)),
         'arenaria': ((0.52, 0.38, 0.23), (0.47, 0.33, 0.20), (0.44, 0.31, 0.19), (0.36, 0.25, 0.16), (0.70, 0.50, 0.20), (3.0, 1.7, 0.45))}
TINTE['arma'] = TINTE['sigilli'] = TINTE['bronzo']
TINTE['avaro'] = ((0.36, 0.22, 0.13), (0.27, 0.10, 0.16), (0.09, 0.22, 0.20), (0.075, 0.060, 0.055), (0.66, 0.47, 0.16), (3.0, 2.0, 0.6))
TINTE['scoria'] = ((0.085, 0.072, 0.072), (0.085, 0.072, 0.072), (0.1, 0.1, 0.1), (0.10, 0.09, 0.09), (0.26, 0.24, 0.24), (3.0, 0.75, 0.08))

# i capi: un modulo a testa, un file a testa
CAPI = {}
for _f in sorted(glob.glob(os.path.join(QUI, 'capo_*.py'))):
    _nome = os.path.basename(_f)[:-3]; _m = importlib.import_module(_nome); CAPI[_nome] = list(_m.FIGURE) + list(_m.ARMI)
    for _tutti, _suoi in ((FIGURE, _m.FIGURE), (PARTI, _m.PARTI), (ARMI, _m.ARMI), (TINTE, _m.TINTE)):
        assert not set(_tutti) & set(_suoi), 'nomi già usati: %s' % (set(_tutti) & set(_suoi)); _tutti.update(_suoi)
DI_CHI = {n: capo for capo, nomi_ in CAPI.items() for n in nomi_}          # figura o arma → il file in cui va (quelle che non ci sono: terrecotte.glb)


def in_posa(P, N, O, dove, nomi):
    """Le braccia giù, per guardarle come nel gioco: una posa di prova, senza animazioni."""
    P, N = P.copy(), N.copy()
    padri = {}
    for lato, s in (('L', 1.0), ('R', -1.0)):
        for osso, gradi, asse in (('upper_arm_' + lato, -72.0 * s, 2), ('forearm_' + lato, -14.0 * s, 1), ('thigh_' + lato, 13.0 * s, 0), ('shin_' + lato, 8.0, 0)):
            c = dove[osso]
            catena_ = [i for i, n in enumerate(nomi) if n == osso or (lato == n.split('_')[-1] or ('_%s_' % lato) in n) and ((osso.startswith('upper') and ('arm' in n or 'hand' in n)) or (osso.startswith('forearm') and ('hand' in n)) or (osso.startswith('thigh') and n.split('_')[0] in ('shin', 'foot', 'toe')) or (osso.startswith('shin') and n.split('_')[0] in ('foot', 'toe')))]
            m = np.isin(O, catena_)
            if osso.startswith('upper'):
                R = giro(asse, gradi)
            else:
                R = giro(asse, gradi)
            if osso.startswith('forearm'):                       # il gomito si piega prima che il braccio scenda: si fa a braccio teso
                continue
            P[m] = (P[m] - c) @ R.T + c; N[m] = N[m] @ R.T
    return P, N


def foto(dove, nome, fig, ossa_dove, nomi, posa_=True, viste=((25, 6), (-50, 8), (180, 8)), lato=(620, 900), largo=1.75, centro=(0, 1.22, 0)):
    P, N, C, U, T, O = fig
    if posa_:
        P, N = in_posa(P, N, O, ossa_dove, nomi)
    t = TINTE.get(nome) or TINTE.get(FIGURE.get(nome, {}).get('fam')) or TINTE[nome.split('_')[0]]; base = np.array(t[:-1])[np.round(U[:, 0]).astype(int)]
    base = base * (0.30 + 0.70 * C[:, 0:1]) * (0.35 + 0.65 * C[:, 3:4]) + 0.10 * C[:, 2:3] * V(1, 0.8, 0.6); luc = C[:, 1:2] * V(*t[-1]); base = base * (1 - C[:, 1:2])
    tavola([disegna(P, N, T, base, y, s, lato=lato, largo=largo, centro=centro, fondo=(52, 48, 58), lucore=luc) for y, s in viste], len(viste)).save(os.path.join(dove, nome + '.png'))


def main():
    a = argparse.ArgumentParser(); a.add_argument('--solo', default=''); a.add_argument('--foto', default=''); a.add_argument('--pezzi', default=''); a.add_argument('--svelto', action='store_true')
    a.add_argument('--viste', default=''); a.add_argument('--largo', type=float, default=1.75); a.add_argument('--centro', default='0,1.22,0'); a.add_argument('--tesa', action='store_true')
    a.add_argument('--fili', type=int, default=2); a.add_argument('--capo', default=''); a = a.parse_args()
    g, pelle_, nomi, inv, dove = ossa(); chieste = a.solo.split(',') if a.solo else (CAPI['capo_' + a.capo] if a.capo else list(FIGURE) + list(ARMI))
    v = tuple(tuple(float(q) for q in w.split(':')) for w in a.viste.split(',')) if a.viste else ((25, 6), (-50, 8), (180, 8))
    if a.foto:
        os.makedirs(a.foto, exist_ok=True)
    fatte = figure([n for n in chieste if n in FIGURE], dove, a.pezzi.split(',') if a.pezzi else None, a.svelto, a.fili); tutte, armi = {}, {}
    for nome, gusci in fatte.items():
        fig = insieme(gusci, nomi); tutte[nome] = fig; print('%s: %d punti, %d triangoli' % (nome, len(fig[0]), len(fig[4])))
        if a.foto:
            foto(a.foto, nome, fig, dove, nomi, not a.tesa, v, largo=a.largo, centro=tuple(float(q) for q in a.centro.split(',')))
    with ProcessPoolExecutor(max(1, a.fili)) as squadra:
        for nome, z, quanto in squadra.map(_arma, [(n, a.svelto) for n in chieste if n in ARMI]):
            armi[nome] = z; P, N, C, m, T = z; print('  %-16s %6d triangoli, %.1f s' % (nome, len(T), quanto))
            if a.foto:
                alto = P[:, 1].max() - P[:, 1].min(); foto(a.foto, nome, (P, N, C, np.stack([m, m], 1), T, np.zeros(len(P))), dove, nomi, False, ((0, 0), (35, 8), (90, 0)), (420, 1100), alto * 1.06 * 420 / 1100, (0, (P[:, 1].max() + P[:, 1].min()) / 2, 0))
    if not a.solo and not a.pezzi:
        for file in (['capo_' + a.capo] if a.capo else ['terrecotte'] + list(CAPI)):
            esce = os.path.join(RADICE, file + '.glb'); suoi = lambda d: {n: z for n, z in d.items() if DI_CHI.get(n, 'terrecotte') == file}
            scrivi(esce, suoi(tutte), suoi(armi), g, pelle_, inv); print('scritto', os.path.normpath(esce), '%.2f MB' % (os.path.getsize(esce) / 1e6), '(BOZZA: da rifare senza --svelto)' if a.svelto else '')


if __name__ == '__main__':
    main()
