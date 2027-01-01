"""I soldati della fossa (note/incontri.md, «Il viso al suo posto»): gli stessi guerrieri d'argilla di cavi_argilla.py, a cui hanno portato via la faccia. Un ovale netto, come fatto con uno stampo, e dentro il
fuoco. E chi li aveva messi in fila, il Capofila: lui sulla faccia ha legato lo stampo con cui le prendeva, e da davanti ci si vede un viso al rovescio.

    python3 tools/effetti/terrecotte.py --capo fossa            scrive godot/modelli/capo_fossa.glb (poi tools/banco/importa.sh)
"""
import numpy as np

import cavi_argilla as A, cavi_bronzo as B, cavi_arenaria as R
from cavi_forme import SCALA_T, V, palmo
from scolpisci import ellissoide, fondi, togli
from statue import rumore


def _vuoto(w):
    """Dentro al cranio: dove si vede la brace."""
    guscio = np.minimum(ellissoide(w, (0, 0.022, -0.012), (0.083, 0.106, 0.099)), ellissoide(w, (0, -0.040, 0.028), (0.063, 0.076, 0.064))); return np.maximum(guscio + 0.0125, w[:, 1] - 0.110)


def testa_vuota(p, st):
    """Crocchia, fascia e orecchie ci sono ancora; dalla fronte al mento è stata portata via la faccia, baffi compresi."""
    d, e = A.testa_nodo(p, st); w = A._capo(p); x, y, z = w.T; g = np.arctan2(x, y + 0.016)
    orlo = (np.hypot(x / 0.066, (y + 0.018) / 0.094) - 1.0) * 0.066 + 0.0030 * np.cos(9 * g + 1.0) + 0.007 * (rumore(w, 34.0, 133) - 0.5); via = np.minimum(np.maximum(orlo, 0.018 - z), np.maximum(np.maximum(0.070 - z, y - 0.046), np.abs(x) - 0.085)) * SCALA_T          # … e quel che ne sporgeva: il pizzo, le punte delle sopracciglia
    vuoto = _vuoto(w) * SCALA_T; e['brace'] = np.where(-vuoto > d - 0.0015, 1.0, e['brace']); d = togli(d, vuoto, 0.002)
    e['fuliggine'] = np.maximum(e['fuliggine'], np.clip(1.0 - np.abs(via) / 0.022, 0, 1) * (z > 0))
    return togli(d, via, 0.0015), e


def testa_stampo(p, st):
    """Il Capofila: davanti alla testa vuota porta legato un mattone d'argilla con l'impronta di un viso. È concavo: la faccia sembra seguire chi la guarda."""
    from capo_generale import _faccia
    d, e = testa_vuota(p, st); w = A._capo(p); x, y, z = w.T; yc, s, fuori = -0.012, 0.212, 0.150
    q = np.abs(np.stack([x, y - yc, z - 0.096], 1)) - V(0.088, 0.128, 0.050) + 0.016; blocco = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(1), 0) - 0.016 + 0.0035 * (rumore(w, 22.0, 141) - 0.5) + 0.006 * np.clip(rumore(w, 7.0, 142) - 0.62, 0, 1)
    u = np.stack([x / s, (y - yc) / s, (fuori - z) / (s * 0.72) - 0.055], 1); viso = _faccia(u, 'sonno')[0] * s * 0.72; stampo = togli(blocco, np.maximum(viso, 0.064 - z), 0.004)
    fune = np.full(len(p), 9.0)          # la corda che glielo tiene addosso, due giri dietro la nuca
    for h in (0.052, -0.066):
        giro = np.hypot(x / 1.02, (z - 0.012) / 1.12); fune = np.minimum(fune, np.hypot(giro - 0.1075 + 0.0016 * np.cos(np.arctan2(x, z) * 60), y - yc - h) - 0.0068)
    fune = np.maximum(fune, z - 0.088)          # davanti non passa: è legata ai fianchi del mattone
    fondo = viso < 0.006; d2 = np.minimum(stampo, fune) * SCALA_T; chi = d2 < d
    e['brace'] = np.where(chi, np.where(fondo & (stampo <= fune) & (z < 0.116), 1.0, 0.0), e['brace']); e['fuliggine'] = np.where(chi, np.where(fondo, 0.55, 0.10), e['fuliggine']); e['m'] = np.where(chi, np.where(fune < stampo, 3, 0), e['m'])
    return np.minimum(d, d2), e


# ------------------------------------------------------------------ le tabelle
FIGURE = {'vuoto_1': {'fam': 'fossa', 'seme': 0, 'testa': testa_vuota}, 'capofila_1': {'fam': 'fossa', 'seme': 3, 'testa': testa_stampo, 'sbreccia': 0.0060, 'buco': True}}
PARTI = {'fossa': {
    'busto': (0, 'chest', A.busto, (-0.36, 1.38, -0.30), (0.36, 2.09, 0.28), 0.0078, 2600, False),
    'vita': (6, 'spine', A.vita, (-0.25, 1.30, -0.23), (0.25, 1.62, 0.20), 0.0085, 420, False),
    'bacino': (3, 'hips', A.bacino, (-0.31, 0.95, -0.32), (0.31, 1.45, 0.28), 0.0078, 1000, False),
    'coscia': (2, 'thigh_L', A.coscia, (-0.03, 0.64, -0.42), (0.42, 1.30, 0.34), 0.0080, 1500, True),
    'stinco': (7, 'shin_L', A.stinco, (0.00, 0.08, -0.29), (0.30, 0.86, 0.14), 0.0070, 800, True),
    'piede': (7, 'foot_L', A.piede, (0.03, -0.03, -0.25), (0.28, 0.24, 0.25), 0.0070, 420, True),
    'braccio': (1, 'upper_arm_L', A.braccio, (0.17, 1.66, -0.32), (0.64, 2.12, 0.16), 0.0072, 1300, True),
    'avambraccio': (4, 'forearm_L', A.avambraccio, (0.52, 1.74, -0.25), (0.95, 2.05, 0.07), 0.0065, 600, True),
    'collo': (6, 'neck', A.collo, (-0.14, 1.92, -0.16), (0.14, 2.16, 0.12), 0.0080, 160, False),
    'testa': (8, 'head', None, (-0.21, 2.00, -0.22), (0.21, 2.50, 0.24), 0.0048, 4000, False),
    'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
}}
ARMI = {'arma_fossa': (B.spada, (-0.16, -0.26, -0.07), (0.16, 1.32, 0.07), 0.0068, 900), 'arma_capofila': (R.falcione, (-0.30, -1.05, -0.10), (0.30, 2.00, 0.10), 0.0088, 1300)}
_T = ((0.42, 0.20, 0.115), (0.40, 0.085, 0.055), (0.20, 0.115, 0.085), (0.085, 0.060, 0.052), (0.46, 0.33, 0.15), (3.0, 0.85, 0.12))
TINTE = {'vuoto': _T, 'capofila': _T, 'arma_fossa': _T, 'arma_capofila': _T}
