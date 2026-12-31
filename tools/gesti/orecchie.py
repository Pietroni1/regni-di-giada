"""Le orecchie delle bestie scolpite: dritte quando fiutano, tirate indietro in corsa, schiacciate quando mordono o vengono colpite.

Le ossa `ear_L` ed `ear_R` (figlie di `head`) le mette tools/effetti/belve.py (`ossa_orecchie`); tools/gesti/bestie.py, dopo aver scritto gesti, passo, corsa e
bocca, chiama `scrivi` e chi le ha riceve la loro traccia in OGNI sua azione: un osso senza traccia Godot non lo rimette a posto, e chi ha morso resterebbe a
orecchie basse. Si decidono da sole: il nome dell'azione dice l'umore (`UMORE`), l'istante del colpo quando si schiacciano, e il moto della testa ci aggiunge il
peso: un orecchio è una molla morbida, resta indietro quando la testa scatta e trema quando si ferma.

Una posa è (indietro, in fuori, girata) in gradi per l'orecchio sinistro; il destro è lo specchio. Indietro negativo = in avanti, tesa.
"""
import numpy as np

from bestie_glb import giro, mat_q, q_mat

LATI = (('ear_L', 1.0), ('ear_R', -1.0))
FREMITO = dict(freq=3.2, smorza=.34, forza=.55, tetto=17.0)      # la molla: cicli al secondo, quanto si spegne, quanto sente il moto, gradi al più

# (a che punto dell'azione, (indietro, in fuori, girata)): frazioni della durata; nei gesti che colpiscono 1 è l'istante del colpo e 2 la fine
UMORE = {
    'fermo': [(0, (0, 0, 0)), (.18, (-5, -2, 0)), (.55, (-4, -2, 4)), (.80, (1, 0, 0)), (1, (0, 0, 0))],
    'passo': [(0, (7, 3, 6)), (.5, (9, 3, 8)), (1, (7, 3, 6))],
    'corsa': [(0, (36, 8, 14)), (.5, (40, 9, 16)), (1, (36, 8, 14))],
    'colpisce': [(0, (0, 0, 0)), (.30, (-6, -2, 0)), (.72, (22, 6, 8)), (1, (44, 13, 18)), (1.30, (41, 12, 18)), (1.72, (12, 4, 4)), (2, (0, 0, 0))],
    'lancio': [(0, (0, 0, 0)), (.16, (-10, -3, 0)), (.38, (30, 9, 14)), (.80, (34, 10, 16)), (1, (0, 0, 0))],
    'colpito': [(0, (0, 0, 0)), (.16, (44, 14, 20)), (.50, (36, 12, 16)), (1, (0, 0, 0))],
    'morte': [(0, (0, 0, 0)), (.07, (44, 14, 20)), (.45, (30, 10, 14)), (1, (24, 16, 14))],
}
# Da fermo un orecchio per volta scatta a sentire: (a che punto, quale lato, indietro, girata, quanto dura in secondi)
SCATTI = [(.36, 1, 17, 26, .26), (.70, -1, 10, 34, .42)]
SPECIE = {'cinghiale': dict(fermo=(8, 6, 0), quanto=.78), 'cinghiale_ferro': dict(fermo=(8, 6, 0), quanto=.78), 'volpe': dict(quanto=.95)}      # a chi le porta già un po' indietro


def _segue(chiavi, t):
    """Le pose in fila, raccordate dolcemente: (F, 3)."""
    k = np.array([c[0] for c in chiavi], float); v = np.array([c[1] for c in chiavi], float); i = np.clip(np.searchsorted(k, t, side='right') - 1, 0, len(k) - 2)
    u = np.clip((t - k[i]) / (k[i + 1] - k[i]), 0, 1); u = u * u * (3 - 2 * u); return v[i] + (v[i + 1] - v[i]) * u[:, None]


def _molla(tempi, moto, ciclo, m=FREMITO):
    """Di quanti gradi (indietro, in fuori) resta indietro un orecchio se la sua punta è trascinata con l'accelerazione `moto` (F, 2). In un ciclo si gira finché si ripete."""
    w = 2 * np.pi * m['freq']; passo = 1 / 240; n = max(int(round(tempi[-1] / passo)), 1); t = np.linspace(0, tempi[-1], n + 1); h = t[1]
    a = np.stack([np.interp(t, tempi, moto[:, i]) for i in (0, 1)], 1); e = np.zeros(2); v = np.zeros(2); fuori = np.zeros((n + 1, 2))
    for _ in range(5 if ciclo else 1):
        for i in range(n + 1):
            fuori[i] = e; v = v + h * (-w * w * e - 2 * m['smorza'] * w * v + a[i]); e = e + h * v if i < n else e
    if ciclo:                                                    # l'ultimo decimo di grado che manca si spalma
        fuori -= (fuori[-1] - fuori[0]) * np.linspace(0, 1, n + 1)[:, None]
    f = np.degrees(fuori) * m['forza']; f = m['tetto'] * np.tanh(f / m['tetto']); return np.stack([np.interp(tempi, t, f[:, i]) for i in (0, 1)], 1)


def umore_di(azione, segno=None):
    """La fila di pose di un'azione, dal suo nome: `attacco…` schiaccia le orecchie sul colpo."""
    a = azione.split(':')[1]
    return a if a in UMORE else 'lancio' if a.startswith('lancio') else 'colpisce' if segno or a.startswith('attacco') else 'fermo'


def giri(corpo, azione, tempi, dura, lato, segno=None):
    """I quaternioni (rispetto alla testa) di un orecchio lungo un'azione già scritta nel file."""
    sk, fam = corpo.sk, azione.split(':')[0]; suo = SPECIE.get(fam, {}); u = umore_di(azione, segno); ciclo = u in ('fermo', 'passo', 'corsa')
    x = tempi / dura if u != 'colpisce' else np.interp(tempi, [0, segno or dura * .4, dura], [0, 1, 2]); g = _segue(UMORE[u], x) * suo.get('quanto', 1.0)
    if u == 'fermo':
        for quando, quale, dietro, gira, lungo in SCATTI:
            if quale == lato:
                q = np.clip((tempi - quando * dura) / lungo, 0, 1); b = np.where(q < .25, q / .25, 1 - (q - .25) / .75); b = b * b * (3 - 2 * b); g = g + b[:, None] * np.array([dietro, 0, gira])
    # il moto della testa: dove va la punta dell'orecchio, vista dalla testa stessa
    h, e = sk.indice['head'], sk.indice['ear_L' if lato > 0 else 'ear_R']; w = sk.globali(*sk.posa(azione, tempi)); alto = sk.t0[e] * 2.0; p = (w[:, h, :3, :3] @ alto) + w[:, h, :3, 3]
    if len(tempi) > 4:
        dt = tempi[1] - tempi[0]; q = np.concatenate([p[-3:-1], p, p[1:3]]) if ciclo else np.concatenate([p[:1], p[:1], p, p[-1:], p[-1:]]); ac = (q[3:-1] - 2 * q[2:-2] + q[1:-3]) / dt ** 2
        ac = np.einsum('fji,fj->fi', w[:, h, :3, :3] @ corpo.R[h].T, ac)                                     # negli assi della testa a riposo: x di lato, z in avanti
        tira = np.clip(np.stack([ac[:, 2], ac[:, 0] * lato], 1), -90, 90) / .20                              # un orecchio lungo venti centimetri; avanti lo lascia indietro
        g[:, :2] += _molla(tempi, tira, ciclo) * np.array([1, -1])
    r0 = corpo.R[h]; re = corpo.R[e]; f = np.array(suo.get('fermo', (0, 0, 0)), float)
    g = g + f; return mat_q(r0.T @ giro(1, lato * g[:, 2]) @ giro(2, -lato * g[:, 1]) @ giro(0, -g[:, 0]) @ re)


def scrivi(glb, fam, corpo, misure):
    """Le tracce delle due orecchie in tutte le azioni di una specie che ha le ossa per averle. Rende i nomi delle azioni toccate."""
    sk = corpo.sk
    if 'ear_L' not in sk.indice:
        return []
    fatte = [n for n in glb.nomi_animazioni() if n.startswith(fam + ':')]
    for n in fatte:
        segni = misure.get(n, {}).get('segni') or [None]
        for osso, lato in LATI:
            glb.metti_osso(n, sk, osso, lambda tt, dura: giri(corpo, n, tt, dura, lato, segni[0]))
    return fatte
