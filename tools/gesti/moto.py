# -*- coding: utf-8 -*-
"""moto.py — strumenti per costruire i gesti delle persone, senza Blender (solo numpy). Come si usano: tools/gesti/LEGGIMI.md.

Assi del mondo, visti da chi fa il gesto:  x = la sua SINISTRA,  y = in alto,  z = avanti (verso il nemico). Metri sul corpo
dell'uomo (gli altri corpi usano le stesse rotazioni). Angoli in gradi:
    gira   = si volta verso la sua sinistra          avanti = si piega in avanti          piega = si inclina verso la sua sinistra
"""
import json, os, struct, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.dirname(os.path.dirname(QUI))
FPS = 60
np.seterr(invalid='ignore', divide='ignore')


# ------------------------------------------------------------------ quaternioni (x, y, z, w), anche a schiere
def qm(a, b):
    a, b = np.asarray(a, float), np.asarray(b, float)
    ax, ay, az, aw = np.moveaxis(a, -1, 0)
    bx, by, bz, bw = np.moveaxis(b, -1, 0)
    return np.stack([aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
                     aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz], -1)


def qi(a):
    return np.asarray(a, float) * np.array([-1.0, -1.0, -1.0, 1.0])


def qn(a):
    a = np.asarray(a, float)
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-12)


def qv(q, v):
    q, v = np.asarray(q, float), np.asarray(v, float)
    u, w = q[..., :3], q[..., 3:4]
    t = 2.0 * np.cross(u, v)
    return v + w * t + np.cross(u, t)


def giro(asse, gradi):
    """Rotazione di `gradi` attorno a un asse (uno solo, o uno per ogni fotogramma)."""
    asse = np.asarray(asse, float)
    asse = asse / np.maximum(np.linalg.norm(asse, axis=-1, keepdims=True), 1e-12)
    m = np.radians(np.asarray(gradi, float)) * 0.5
    return np.concatenate([asse * np.sin(m)[..., None], np.cos(m)[..., None]], -1)


def qlog(q):
    """Quaternione → vettore di rotazione (radianti), per la strada più corta."""
    q = np.asarray(q, float)
    q = np.where(q[..., 3:4] < 0, -q, q)
    n = np.linalg.norm(q[..., :3], axis=-1, keepdims=True)
    ang = 2.0 * np.arctan2(n, q[..., 3:4])
    return np.where(n > 1e-9, q[..., :3] / np.maximum(n, 1e-12) * ang, 2.0 * q[..., :3])


def qexp(v):
    v = np.asarray(v, float)
    a = np.linalg.norm(v, axis=-1, keepdims=True)
    s = np.where(a > 1e-9, np.sin(a * 0.5) / np.maximum(a, 1e-12), 0.5)
    return np.concatenate([v * s, np.cos(a * 0.5)], -1)


def slerp(a, b, t):
    t = np.asarray(t, float)
    return qm(a, qexp(qlog(qm(qi(a), b)) * (t[..., None] if t.ndim else t)))


def q_mat(q):
    q = np.asarray(q, float)
    return np.stack([qv(q, np.array([1.0, 0, 0])), qv(q, np.array([0, 1.0, 0])), qv(q, np.array([0, 0, 1.0]))], -1)


def mat_q(m):
    m = np.asarray(m, float)
    t = np.stack([1 + m[..., 0, 0] - m[..., 1, 1] - m[..., 2, 2], 1 - m[..., 0, 0] + m[..., 1, 1] - m[..., 2, 2],
                  1 - m[..., 0, 0] - m[..., 1, 1] + m[..., 2, 2], 1 + m[..., 0, 0] + m[..., 1, 1] + m[..., 2, 2]], -1)
    k = np.argmax(t, -1)
    r = np.zeros(m.shape[:-2] + (4,))
    a, b, c = m[..., 2, 1] - m[..., 1, 2], m[..., 0, 2] - m[..., 2, 0], m[..., 1, 0] - m[..., 0, 1]
    d, e, f = m[..., 0, 1] + m[..., 1, 0], m[..., 0, 2] + m[..., 2, 0], m[..., 1, 2] + m[..., 2, 1]
    scelte = [np.stack([t[..., 0], d, e, a], -1), np.stack([d, t[..., 1], f, b], -1),
              np.stack([e, f, t[..., 2], c], -1), np.stack([a, b, c, t[..., 3]], -1)]
    for i in range(4):
        r = np.where((k == i)[..., None], scelte[i], r)
    return qn(r)


def base_q(x=None, y=None, z=None):
    """Rotazione che porta gli assi su quelli dati (ne bastano due: il primo comanda)."""
    def u(v):
        v = np.asarray(v, float)
        return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
    if y is not None and x is not None:
        y = u(y); x = u(x - y * np.sum(x * y, -1, keepdims=True)); z = np.cross(x, y)
    elif y is not None:
        y = u(y); z = u(z - y * np.sum(z * y, -1, keepdims=True)); x = np.cross(y, z)
    else:
        z = u(z); x = u(x - z * np.sum(x * z, -1, keepdims=True)); y = np.cross(z, x)
    return mat_q(np.stack([x, y, z], -1))


def da_a(u, v):
    """La rotazione più corta che porta la direzione u su v."""
    u, v = np.asarray(u, float), np.asarray(v, float)
    u = u / np.maximum(np.linalg.norm(u, axis=-1, keepdims=True), 1e-12)
    v = v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)
    w = 1.0 + np.sum(u * v, -1, keepdims=True)
    return qn(np.concatenate([np.cross(u, v), np.maximum(w, 1e-6)], -1))


def verso(gira=0.0, avanti=0.0, piega=0.0):
    """Orientamento di un pezzo del corpo: prima si volta, poi si china, poi si inclina."""
    return qm(qm(giro((0, 1, 0), gira), giro((1, 0, 0), avanti)), giro((0, 0, 1), -np.asarray(piega, float)))


def angoli(q):
    """Il contrario di `verso`: (gira, avanti, piega) in gradi."""
    m = q_mat(q)
    return tuple(np.degrees(v) for v in (np.arctan2(m[..., 0, 2], m[..., 2, 2]), np.arcsin(np.clip(-m[..., 1, 2], -1, 1)),
                                         -np.arctan2(m[..., 1, 0], m[..., 1, 1])))


def liscio(t):
    t = np.clip(t, 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def curva(chiavi, t):
    """Valori fra le chiavi [(t, v), …] con partenze e arrivi morbidi (PCHIP: non sfonda mai i valori dati)."""
    ks = np.array([k[0] for k in chiavi], float)
    vs = np.array([np.asarray(k[1], float) for k in chiavi], float)
    piatto = vs.ndim == 1
    if piatto:
        vs = vs[:, None]
    r = _hermite(ks, vs, _pendenze(ks, vs), np.asarray(t, float))
    return r[..., 0] if piatto else r


def _pendenze(ks, vs, ferme=()):
    n = len(ks)
    d = np.zeros_like(vs)
    if n < 3:
        return d
    h = np.diff(ks)[:, None]
    s = np.diff(vs, axis=0) / np.maximum(h, 1e-9)
    w1, w2 = 2 * h[1:] + h[:-1], h[1:] + 2 * h[:-1]
    ok = s[:-1] * s[1:] > 0
    d[1:-1] = np.where(ok, (w1 + w2) / np.where(ok, w1 / np.where(ok, s[:-1], 1) + w2 / np.where(ok, s[1:], 1), 1), 0.0)
    for i in ferme:
        d[i] = 0.0
    return d


def _hermite(ks, vs, d, t):
    i = np.clip(np.searchsorted(ks, t, side='right') - 1, 0, max(len(ks) - 2, 0))
    if len(ks) == 1:
        return np.repeat(vs[:1], np.size(t), 0)
    h = (ks[i + 1] - ks[i])
    u = np.clip((t - ks[i]) / np.maximum(h, 1e-9), 0, 1)[:, None]
    h = h[:, None]
    return ((1 + 2 * u) * (1 - u) ** 2 * vs[i] + u * (1 - u) ** 2 * h * d[i] + u * u * (3 - 2 * u) * vs[i + 1] + u * u * (u - 1) * h * d[i + 1])


# ------------------------------------------------------------------ file .glb
def leggi_glb(percorso):
    with open(percorso, 'rb') as f:
        d = f.read()
    n = struct.unpack('<I', d[12:16])[0]
    return json.loads(d[20:20 + n]), memoryview(d)[20 + n + 8:]


_TIPI = {5126: np.float32, 5123: np.uint16, 5121: np.uint8, 5122: np.int16, 5120: np.int8, 5125: np.uint32}
_QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


def leggi_dati(j, b, i):
    a = j['accessors'][i]
    v = j['bufferViews'][a['bufferView']]
    n = _QUANTI[a['type']]
    dt = np.dtype(_TIPI[a['componentType']])
    da = v.get('byteOffset', 0) + a.get('byteOffset', 0)
    passo = v.get('byteStride', 0)
    if passo and passo != dt.itemsize * n:
        r = np.stack([np.frombuffer(b, dt, n, da + k * passo) for k in range(a['count'])])
    else:
        r = np.frombuffer(b, dt, a['count'] * n, da).reshape(a['count'], n)
    r = r.astype(np.float64)
    if a.get('normalized') and dt != np.float32:
        r = r / np.iinfo(dt).max
    return r[:, 0] if n == 1 else r


class Scheletro:
    """Ossa di un corpo, dai genitori ai figli: nomi, padre, riposo locale (T, R) e nel mondo (GQ, GP)."""

    def __init__(self, percorso, nomi_gioco=False):
        j, b = leggi_glb(percorso)
        self.j, self.b, self.percorso = j, b, percorso
        nodi = j['nodes']
        padre = {c: i for i, n in enumerate(nodi) for c in n.get('children', [])}
        giunti = set(j['skins'][0]['joints'])
        ordine, coda = [], [i for i in j['skins'][0]['joints'] if padre.get(i) not in giunti]
        while coda:
            i = coda.pop(0)
            ordine.append(i)
            coda = [c for c in nodi[i].get('children', []) if c in giunti] + coda
        self.nodo = ordine
        self.nomi = [nome_gioco(nodi[i]['name']) if nomi_gioco else nodi[i]['name'] for i in ordine]
        self.i = {n: k for k, n in enumerate(self.nomi)}
        dove = {n: k for k, n in enumerate(ordine)}
        self.padre = [dove.get(padre.get(i), -1) for i in ordine]
        self.T = np.array([nodi[i].get('translation', [0, 0, 0]) for i in ordine], float)
        self.R = qn(np.array([nodi[i].get('rotation', [0, 0, 0, 1]) for i in ordine], float))
        self.GQ, self.GP = self.mondo(self.R[None], None)
        self.GQ, self.GP = self.GQ[0], self.GP[0]

    def mondo(self, q, bacino):
        """Orientamenti e posizioni nel mondo di tutte le ossa; `bacino` = dove sta l'osso `hips` (F, 3), None = a riposo."""
        n = len(self.nomi)
        gq, gp = np.zeros((len(q), n, 4)), np.zeros((len(q), n, 3))
        h = self.i['hips']
        for k in range(n):
            p = self.padre[k]
            if p < 0:
                gq[:, k], gp[:, k] = q[:, k], self.T[k]
            else:
                gq[:, k] = qm(gq[:, p], q[:, k])
                gp[:, k] = gp[:, p] + qv(gq[:, p], self.T[k])
            if k == h and bacino is not None:
                gp[:, k] = bacino
        return gq, gp


CENTRO = {'pelvis': 'hips', 'spine_01': 'spine', 'spine_02': 'spine_1', 'spine_03': 'chest', 'neck_01': 'neck', 'Head': 'head'}
LATO = {'clavicle': 'shoulder', 'upperarm': 'upper_arm', 'lowerarm': 'forearm', 'hand': 'hand', 'thigh': 'thigh', 'calf': 'shin',
        'foot': 'foot', 'ball': 'toe', 'ball_leaf': 'toe_end'}


def nome_gioco(n):
    """Dai nomi delle librerie Quaternius (stile Unreal) a quelli del gioco: gli stessi di tools/blender/importa_eroi.py."""
    if n in CENTRO:
        return CENTRO[n]
    if n[-2:] not in ('_l', '_r'):
        return n
    base, s = n[:-2], n[-1].upper()
    if base in LATO:
        return '%s_%s' % (LATO[base], s)
    d = base.replace('_leaf', '')
    if d[-3:-1] == '_0':
        return 'hand_%s_%s%s' % (s, d[:-3], d[-1])
    return n


CORPO = Scheletro(os.path.join(RADICE, 'client/assets/modelli/base_uomo.glb'))
ANIM = Scheletro(os.path.join(RADICE, 'client/assets/modelli/eroe_anim.glb'))
SCALA = np.linalg.norm(CORPO.T[CORPO.i['hips']]) / np.linalg.norm(ANIM.T[ANIM.i['hips']])      # come fa il client (`fatt`)
OSSA, O = CORPO.nomi, CORPO.i
N = len(OSSA)
_RQ, _RP = CORPO.GQ[O['root']], CORPO.GP[O['root']]
DORSO = ['spine', 'spine_1', 'chest']
PARTE_ALTA = [k for k, n in enumerate(OSSA) if n in DORSO + ['neck', 'head'] or n.split('_')[0] in ('shoulder', 'forearm', 'hand') or n.startswith('upper_arm')]
PARTE_BASSA = [k for k in range(N) if k not in PARTE_ALTA]
BRACCIO = {s: [O['shoulder_' + s], O['upper_arm_' + s], O['forearm_' + s], O['hand_' + s]] for s in 'LR'}
GAMBA = {s: [O['thigh_' + s], O['shin_' + s], O['foot_' + s]] for s in 'LR'}
DITA = {s: [k for k, n in enumerate(OSSA) if n.startswith('hand_%s_' % s)] for s in 'LR'}
L_BRACCIO = np.linalg.norm(CORPO.T[O['forearm_R']]), np.linalg.norm(CORPO.T[O['hand_R']])
L_GAMBA = np.linalg.norm(CORPO.T[O['shin_R']]), np.linalg.norm(CORPO.T[O['foot_R']])


# ------------------------------------------------------------------ l'arma nella mano (copia di Equip.impugna e di posa_arma.gd)
INCLINA = {'sword': 48.0, 'daggers': 18.0, 'bow': -60.0, 'staff': -12.0, 'fists': 0.0}
MANI = {'sword': 'R', 'daggers': 'RL', 'fists': 'RL', 'bow': 'L', 'staff': 'R', '': ''}
# le armi lunghe dei mostri: stanno in mano come il bastone (per il client sono «staff»), ma hanno un ferro, e il ferro ha un verso
LUNGHE = ('asta', 'falce', 'maglio')
CANNA = 'cerbottana'          # anche lei in mano sta come un bastone, ma si porta alla bocca
# lunghezza dell'arma dal pugno: verso la punta e verso il pomo (metri sul corpo dell'uomo)
MISURE = {'sword': (1.06, 0.20), 'daggers': (0.44, 0.10), 'fists': (0.10, 0.0), 'bow': (0.80, 0.80), 'staff': (1.05, 0.95), '': (0.0, 0.0),
          'asta': (1.92, 1.05), 'falce': (2.02, 1.06), 'maglio': (1.50, 0.93), CANNA: (1.30, 0.40)}
POSE = {'bow': {'L': {'roll': 60.0, 'flex': 30.0}}, 'staff': {'R': {'roll': 40.0, 'flex': 14.0, 'alza': 8.0}},
        'fists': {'R': {'curl': 1.0}, 'L': {'curl': 1.0}}}          # ai pugni il gioco chiude le dita di tutte e due le mani
for _t in LUNGHE + (CANNA,):
    INCLINA[_t], MANI[_t], POSE[_t] = INCLINA['staff'], 'R', POSE['staff']
CURL = {'': (64.0, 80.0, 52.0), 'thumb': (0.0, 25.0, 30.0)}          # posa_arma.gd: CURVE e pollice, gradi per falange


def _presa(lato, tipo):
    """Nello spazio dell'osso della mano: centro del pugno, direzione dell'arma (verso la punta), del filo, del pollice e delle dita. `taglio`: per le armi
    lunghe, da che parte colpisce il ferro (il filo della lama, +x dell'arma; la faccia del maglio, +z)."""
    h = O['hand_' + lato]
    dita = qv(CORPO.GQ[h], np.array([0, 1.0, 0]))
    pollice = np.array([0, 0, 1.0])
    pollice = pollice - dita * pollice.dot(dita)
    pollice /= np.linalg.norm(pollice)
    asse_x = np.cross(pollice, dita)
    a = np.radians(INCLINA.get(tipo, 0.0))
    lama = pollice * np.cos(a) + dita * np.sin(a)
    filo = -pollice * np.sin(a) + dita * np.cos(a)
    centro = dita * 0.095 + np.array([0, -0.028, 0])
    if tipo in ('staff', CANNA) + LUNGHE:      # RZ.staff: il bastone gira ancora attorno alle dita
        k = giro(filo, -52.0)
        lama, asse_x = qv(k, lama), qv(k, asse_x)
    r = qi(CORPO.GQ[h])
    return {k: qv(r, v) for k, v in dict(centro=centro, lama=lama, filo=filo, pollice=pollice, dita=dita, dorso=np.array([0, 1.0, 0]),
                                         taglio=filo if tipo == 'maglio' else asse_x).items()}


PRESE = {(s, t): _presa(s, t) for s in 'LR' for t in INCLINA}


def _segno(osso, asse, da, verso_):
    q = CORPO.GQ[O[osso]]
    return 1.0 if np.dot(np.cross(qv(q, asse), qv(q, da)), verso_) >= 0 else -1.0


_X, _Y = np.array([1.0, 0, 0]), np.array([0, 1.0, 0])
SEGNI_POSA = {s: {'roll': _segno('hand_' + s, _Y, np.array([0, 0, 1.0]), np.array([0, 1.0, 0])),
                  'flex': _segno('forearm_' + s, _X, _Y, np.array([0, 0, 1.0])),
                  'alza': _segno('upper_arm_' + s, _X, _Y, np.array([0, 0, 1.0]))} for s in 'LR'}
_GIRI_POSA = {'roll': ('hand_', _Y), 'flex': ('forearm_', _X), 'alza': ('upper_arm_', _X)}


def con_posa_arma(q, tipo, segno=1.0):
    """Le rotazioni che posa_arma.gd aggiunge dopo l'animazione (segno 1), o l'animazione che dopo quelle dà la posa voluta (segno -1)."""
    q = q.copy()
    for lato, voci in POSE.get(tipo, {}).items():
        for k, gradi in voci.items():
            if k == 'curl':                        # così una mano disegnata aperta resta aperta, e un pugno non si chiude due volte
                for i in DITA[lato]:
                    nome = OSSA[i].split('_')[2]
                    if int(nome[-1]) <= 3:
                        q[:, i] = qm(q[:, i], giro(_X, segno * gradi * CURL.get(nome[:-1], CURL[''])[int(nome[-1]) - 1]))
                continue
            osso, asse = _GIRI_POSA[k]
            i = O[osso + lato]
            q[:, i] = qm(q[:, i], giro(asse, segno * SEGNI_POSA[lato][k] * gradi))
    return q


# segno della piega di gomiti e ginocchia attorno all'asse x locale
_PIEGA_GOMITO = {s: SEGNI_POSA[s]['flex'] for s in 'LR'}
_PIEGA_GINOCCHIO = {s: _segno('shin_' + s, _X, _Y, np.array([0, 0, -1.0])) for s in 'LR'}


# ------------------------------------------------------------------ un movimento
class Moto:
    """Un movimento a 60 fotogrammi al secondo: q = rotazioni locali (F, ossa, 4), p = posizione del bacino nel mondo (F, 3)."""

    def __init__(self, q, p, arma=''):
        self.q, self.p, self.arma = np.asarray(q, float), np.asarray(p, float), arma
        self._m = None

    # -- letture
    @property
    def dura(self):
        return (len(self.q) - 1) / FPS

    @property
    def t(self):
        return np.arange(len(self.q)) / FPS

    def copia(self):
        return Moto(self.q.copy(), self.p.copy(), self.arma)

    def mondo(self):
        if self._m is None:
            self._m = CORPO.mondo(self.q, self.p)
        return self._m

    def cambiato(self):
        self._m = None
        return self

    def osso(self, nome):
        """Posizione di un osso nel mondo, fotogramma per fotogramma."""
        return self.mondo()[1][:, O[nome]]

    def pugno(self, lato='R'):
        gq, gp = self.mondo()
        h = O['hand_' + lato]
        return gp[:, h] + qv(gq[:, h], PRESE[(lato, 'fists')]['centro'])

    def punta(self, lato='R', arma=None, quanto=1.0):
        """Dov'è la punta dell'arma (o le nocche, a mani nude)."""
        arma = self.arma if arma is None else arma
        gq, gp = self.mondo()
        h = O['hand_' + lato]
        pr = PRESE[(lato, arma or 'fists')]
        if arma in ('', 'fists'):
            return gp[:, h] + qv(gq[:, h], pr['centro'] + pr['dita'] * 0.09)
        return gp[:, h] + qv(gq[:, h], pr['centro'] + pr['lama'] * MISURE[arma][0] * quanto)

    def posa(self, t):
        return Posa(self, t)

    # -- tempo
    def a(self, tempi):
        """Lo stesso movimento letto agli istanti dati (secondi)."""
        x = np.clip(np.asarray(tempi, float) * FPS, 0, len(self.q) - 1)
        i = np.minimum(x.astype(int), max(len(self.q) - 2, 0))
        f = x - i
        k = np.minimum(i + 1, len(self.q) - 1)
        q = slerp(self.q[i], self.q[k], np.repeat(f[:, None], N, 1))
        return Moto(q, self.p[i] * (1 - f[:, None]) + self.p[k] * f[:, None], self.arma)

    def taglia(self, da, a):
        return self.a(np.arange(da, a + 1e-6, 1.0 / FPS))

    def tempo(self, coppie):
        """Cambia il passo: [(istante di prima, istante nuovo), …]. Fra una coppia e l'altra il tempo scorre liscio, senza strappi."""
        v = np.array([c[0] for c in coppie], float)
        n = np.array([c[1] for c in coppie], float)
        t = np.arange(int(round(n[-1] * FPS)) + 1) / FPS
        s = np.diff(v) / np.maximum(np.diff(n), 1e-9)
        d = np.zeros(len(v))
        d[0], d[-1] = s[0], s[-1]
        for i in range(1, len(v) - 1):
            h0, h1 = n[i] - n[i - 1], n[i + 1] - n[i]
            d[i] = 3 * (h0 + h1) / ((2 * h1 + h0) / max(s[i - 1], 1e-6) + (h1 + 2 * h0) / max(s[i], 1e-6))
        d[0], d[-1] = min(d[0], 3 * s[0]), min(d[-1], 3 * s[-1])
        return self.a(_hermite(n, v[:, None], d[:, None], t)[:, 0])

    def veloce(self, volte):
        return self.a(np.arange(int(round(self.dura / volte * FPS)) + 1) / FPS * volte)

    def rovescio(self):
        return Moto(self.q[::-1].copy(), self.p[::-1].copy(), self.arma)

    # -- montaggio
    def poi(self, altro, sfuma=0.12, accosta=True):
        """Questo e poi l'altro, sfumati per `sfuma` secondi. `accosta`: l'altro comincia col bacino dove questo finisce (a terra)."""
        b = altro.copia()
        n = min(int(round(sfuma * FPS)), len(self.q) - 1, len(b.q) - 1)
        if accosta:
            d = self.p[-1 - n // 2] - b.p[n // 2]
            b.p = b.p + np.array([d[0], 0, d[2]])
        if n < 1:
            return Moto(np.concatenate([self.q, b.q[1:]]), np.concatenate([self.p, b.p[1:]]), self.arma)
        w = liscio(np.linspace(0, 1, n + 1))
        q = slerp(self.q[-n - 1:], b.q[:n + 1], np.repeat(w[:, None], N, 1))
        p = self.p[-n - 1:] * (1 - w[:, None]) + b.p[:n + 1] * w[:, None]
        return Moto(np.concatenate([self.q[:-n - 1], q, b.q[n + 1:]]), np.concatenate([self.p[:-n - 1], p, b.p[n + 1:]]), self.arma)

    def strato(self, sopra, ossa, peso=1.0):
        """Sostituisce le ossa dette con quelle di un altro movimento. `peso`: numero, o chiavi [(t, 0..1), …]."""
        s = sopra.a(np.minimum(self.t, sopra.dura))
        w = curva(peso, self.t) if isinstance(peso, (list, tuple)) else np.full(len(self.q), float(peso))
        idx = [O[o] if isinstance(o, str) else o for o in ossa]
        self.q[:, idx] = slerp(self.q[:, idx], s.q[:, idx], np.repeat(w[:, None], len(idx), 1))
        if O['hips'] in idx:
            self.p = self.p * (1 - w[:, None]) + s.p * w[:, None]
        return self.cambiato()

    def specchia(self):
        """Destra e sinistra scambiate."""
        gq, gp = self.mondo()
        d = qm(gq, qi(CORPO.GQ)[None])
        d = d * np.array([1.0, -1.0, -1.0, 1.0])
        g = np.zeros_like(gq)
        for k, n in enumerate(OSSA):
            altro = O[_altro(n)]
            g[:, altro] = qm(d[:, k], CORPO.GQ[altro])
        return Moto(_locali(g), self.p * np.array([-1.0, 1, 1]), self.arma)

    # -- ritocchi
    def ruota(self, osso, chiavi, tieni=()):
        """Aggiunge a un osso una rotazione nel mondo: chiavi [(t, (gira, avanti, piega)), …]. I figli lo seguono; quelli in `tieni`
        conservano il loro orientamento (la testa resta sul bersaglio)."""
        ang = curva(chiavi, self.t)
        gq, _ = self.mondo()
        k = O[osso]
        tenuti = {O[o]: gq[:, O[o]].copy() for o in tieni}
        nuovo = qm(verso(ang[:, 0], ang[:, 1], ang[:, 2]), gq[:, k])
        self.q[:, k] = qn(qm(qi(gq[:, CORPO.padre[k]]), nuovo))
        self.cambiato()
        for o, g in tenuti.items():
            gq, _ = self.mondo()
            self.q[:, o] = qn(qm(qi(gq[:, CORPO.padre[o]]), g))
            self.cambiato()
        return self

    def sposta(self, chiavi, piedi=True):
        """Sposta il bacino: [(t, (x, y, z)), …] in metri; i piedi restano dov'erano."""
        piante = {s: self._pianta(s) for s in 'LR'} if piedi else None
        self.p = self.p + curva(chiavi, self.t)
        self.cambiato()
        if piedi:
            for s, (pos, ori) in piante.items():
                self.metti_piede(s, pos, ori)
        return self

    def _pianta(self, s):
        gq, gp = self.mondo()
        return gp[:, O['foot_' + s]].copy(), gq[:, O['foot_' + s]].copy()

    def metti_piede(self, s, pos, ori=None, peso=1.0):
        """Porta la caviglia in `pos` (F, 3) piegando anca e ginocchio; `ori` = orientamento del piede nel mondo."""
        w = np.broadcast_to(np.asarray(peso, float), (len(self.q),))
        gq, gp = self.mondo()
        c, g, p = GAMBA[s]
        pos = gp[:, p] * (1 - w[:, None]) + np.broadcast_to(pos, gp[:, p].shape) * w[:, None]
        tieni = gq[:, p] if ori is None else slerp(gq[:, p], np.broadcast_to(ori, gq[:, p].shape), w)
        polo = qv(gq[:, O['hips']] if ori is None else slerp(gq[:, O['hips']], self._polo_piede(s, tieni), np.full(len(w), 0.6)),
                  qv(qi(CORPO.GQ[O['hips']]), np.array([0.25 if s == 'L' else -0.25, 0.0, 1.0])))
        qa, qb = _due_ossa(gp[:, c], pos, polo, L_GAMBA, _PIEGA_GINOCCHIO[s])
        self.q[:, c] = qn(qm(qi(gq[:, CORPO.padre[c]]), qa))
        self.q[:, g] = qn(qm(qi(qa), qb))
        self.q[:, p] = qn(qm(qi(qb), tieni))
        return self.cambiato()

    def _polo_piede(self, s, ori):
        """Un bacino immaginario voltato come il piede: il ginocchio guarda dove guarda la punta."""
        g = angoli(qm(ori, qi(NEUTRO.gq[O['foot_' + s]])))[0]
        return qm(verso(g, 0 * g, 0 * g), CORPO.GQ[O['hips']])

    def metti_mano(self, s, pos, ori, gomito=None, peso=1.0):
        """Porta il PUGNO in `pos` (F, 3) con la mano orientata `ori` (nel mondo), fotogramma per fotogramma."""
        w = np.broadcast_to(np.asarray(peso, float), (len(self.q),))
        gq, gp = self.mondo()
        c, a, b, m = BRACCIO[s]
        ori = slerp(gq[:, m], np.broadcast_to(ori, gq[:, m].shape), w)
        polso = np.broadcast_to(pos, gp[:, m].shape) - qv(ori, PRESE[(s, 'fists')]['centro'])
        polso = gp[:, m] * (1 - w[:, None]) + polso * w[:, None]
        if gomito is None:                     # il gomito resta dal lato in cui l'animazione lo teneva
            mezzo = (gp[:, a] + gp[:, m]) * 0.5
            gomito = gp[:, b] - mezzo
        qa, qb = _due_ossa(gp[:, a], polso, np.broadcast_to(gomito, polso.shape), L_BRACCIO, _PIEGA_GOMITO[s])
        qb = _gira_avambraccio(s, qb, ori)
        self.q[:, a] = qn(qm(qi(gq[:, c]), qa))
        self.q[:, b] = qn(qm(qi(qa), qb))
        self.q[:, m] = qn(qm(qi(qb), ori))
        return self.cambiato()

    def due_mani(self, chiavi, altra='L', sotto=0.17, gomito=None):
        """La mano libera prende l'impugnatura: chiavi [(t, 0..1), …] di quanto è salda; `sotto` = metri sotto l'altro pugno."""
        prima = 'R' if altra == 'L' else 'L'
        gq, gp = self.mondo()
        h = O['hand_' + prima]
        pr, mia = PRESE[(prima, self.arma)], PRESE[(altra, self.arma)]
        lama = qv(gq[:, h], pr['lama'])
        filo = qv(gq[:, h], pr['filo'])
        # il palmo dell'altra mano è rivolto al contrario: stesso asse, filo dalla stessa parte
        ori = _orienta(mia['lama'], mia['filo'], lama, filo)
        return self.metti_mano(altra, self.pugno(prima) - lama * sotto, ori, gomito, curva(chiavi, self.t))

    def a_terra(self, soglia=0.0):
        """Tiene i piedi fuori dal terreno (la pianta non scende sotto la quota di quando si sta fermi)."""
        for s in 'LR':
            pos, ori = self._pianta(s)
            sotto = self.suola(s)
            alza = np.maximum(0.0, -(sotto - soglia))
            if alza.max() > 0.001:
                pos[:, 1] += alza
                self.metti_piede(s, pos, ori)
        return self

    def suola(self, s):
        """Quota del punto più basso del piede (0 = appoggiato): fra tallone, pianta e punta."""
        gq, gp = self.mondo()
        f = O['foot_' + s]
        pts = [gp[:, f] + qv(gq[:, f], v) for v in SUOLA[s]]
        return np.min(np.stack([p[:, 1] for p in pts], 0), 0)

    def fissa_piedi(self, quota=0.035, passo=0.012):
        """Pianta i piedi che nel movimento di partenza sono a terra e scivolano: ogni appoggio diventa un punto fermo."""
        for s in 'LR':
            pos, ori = self._pianta(s)
            v = np.linalg.norm(np.gradient(pos, axis=0)[:, [0, 2]], axis=1)
            giu = (self.suola(s) < quota) & (v < passo)
            i = 0
            corr = np.zeros_like(pos)
            peso = np.zeros(len(pos))
            while i < len(giu):
                if giu[i]:
                    k = i
                    while k + 1 < len(giu) and giu[k + 1]:
                        k += 1
                    if k - i > 4:
                        corr[i:k + 1] = np.median(pos[i:k + 1], 0) - pos[i:k + 1]
                        corr[i:k + 1, 1] = 0
                        peso[i:k + 1] = 1
                    i = k + 1
                else:
                    i += 1
            nucleo = np.hanning(9)
            nucleo /= nucleo.sum()
            liscia = np.stack([np.convolve(np.pad(corr[:, c], 4, 'edge'), nucleo, 'valid') for c in range(3)], 1)
            self.metti_piede(s, pos + liscia, ori)
        return self

    def ancora(self, appoggi, quanto=1.0):
        """Toglie lo scivolare dei movimenti «sul posto»: appoggi = [(da quando, 'L' o 'R'), …], il piede che in quel tratto regge il peso. Quel
        piede sta fermo ed è il corpo ad andare avanti (un affondo diventa un affondo). `quanto` < 1: solo in parte, il resto lo fa il piede."""
        v = {s: np.gradient(self.osso('foot_' + s), axis=0) for s in 'LR'}
        w = np.stack([(self.t >= t0) & (self.t < (appoggi[k + 1][0] if k + 1 < len(appoggi) else 1e9)) for k, (t0, _) in enumerate(appoggi)], 0).astype(float)
        nucleo = np.hanning(2 * int(0.05 * FPS) + 3)[1:-1]          # il peso passa da un piede all'altro in un decimo di secondo, non di colpo
        r = len(nucleo) // 2
        w = np.stack([np.convolve(np.pad(x, r, 'edge'), nucleo / nucleo.sum(), 'valid') for x in w], 0)
        d = np.cumsum(-sum(w[k][:, None] * v[s] for k, (_, s) in enumerate(appoggi)), 0)
        d = (d - d[0]) * quanto
        d[:, 1] = 0
        # i piedi vanno dove devono all'istante giusto; il bacino, che pesa, ci arriva liscio
        piedi = {s: self._pianta(s) for s in 'LR'}
        nucleo = np.hanning(2 * int(0.075 * FPS) + 3)[1:-1]
        r = len(nucleo) // 2
        self.p = self.p + np.stack([np.convolve(np.pad(d[:, c], r, 'edge'), nucleo / nucleo.sum(), 'valid') for c in range(3)], 1)
        self.cambiato()
        for s, (pos, ori) in piedi.items():
            self.metti_piede(s, pos + d, ori)
        return self

    def passi(self, guardia, voci=(), alto=None):
        """I piedi li si comanda del tutto: partono da dove stanno nella guardia e restano piantati, salvo i passi detti. voci =
        [(piede, da, a, sinistra, avanti[, gira[, tallone]]), …]: fra `da` e `a` quel piede si stacca e va a posarsi a (sinistra, avanti) metri da dov'era in
        guardia (0, 0 = torna al suo posto), con la punta voltata di `gira` gradi (None = com'era) e il tallone alzato di `tallone`. Un passo di
        lunghezza zero fa girare il piede sul posto (perno). Serve coi movimenti già pronti, che «sul posto» fanno scivolare i piedi."""
        g = guardia if isinstance(guardia, Posa) else Posa(guardia, 0.0)
        gq, gp = g.risolvi()
        casa = Moto(gq[None], gp[None])
        for s in 'LR':
            p0, o0 = (x[0] for x in casa._pianta(s))
            g0 = float(angoli(qm(o0, qi(NEUTRO.gq[O['foot_' + s]])))[0])
            # in guardia un piede può avere il tallone un poco alzato: nei passi si tiene la sua inclinazione
            dritto = qm(qi(verso(g0)), o0)
            pos, ori = np.repeat(p0[None], len(self.q), 0), np.repeat(o0[None], len(self.q), 0)
            ora_p, ora_o = p0, o0
            for v in sorted([v for v in voci if v[0] == s], key=lambda v: v[1]):
                _, da, a, sx, av = v[:5]
                gira = v[5] if len(v) > 5 and v[5] is not None else g0
                tallone = v[6] if len(v) > 6 else 0.0
                meta_p, meta_o = p0 + np.array([sx, 0, av]), qm(verso(gira), dritto)
                if tallone:
                    k = giro(qv(verso(gira), _X), tallone)
                    c = meta_p + qv(meta_o, SUOLA[s][1])
                    meta_p, meta_o = c + qv(k, meta_p - c), qm(k, meta_o)
                u = liscio((self.t - da) / max(a - da, 1e-6))
                lungo = np.linalg.norm((meta_p - ora_p)[[0, 2]])
                dopo = self.t >= da
                pos[dopo] = (ora_p * (1 - u[:, None]) + meta_p * u[:, None])[dopo]
                arco = np.sin(np.pi * u) * ((min(0.13, 0.03 + lungo * 0.14) if lungo > 0.05 else 0.0) if alto is None else alto)
                pos[dopo, 1] += arco[dopo]
                ori[dopo] = slerp(np.broadcast_to(ora_o, ori.shape), np.broadcast_to(meta_o, ori.shape), u)[dopo]
                ora_p, ora_o = meta_p, meta_o
            self.metti_piede(s, pos, ori)
        return self

    def passo(self, s, da, a, alto=0.07):
        """Fra `da` e `a` il piede si stacca da terra: quello che era uno scivolare diventa un passo."""
        pos, ori = self._pianta(s)
        u = np.clip((self.t - da) / max(a - da, 1e-6), 0, 1)
        pos[:, 1] += alto * np.sin(np.pi * u) ** 1.5
        return self.metti_piede(s, pos, ori)

    def verso_guardia(self, guardia, da, a=None):
        """Torna nella posa di guardia fra `da` e `a` (fine): le ossa sfumano, ogni piede fuori posto fa il suo passetto."""
        a = self.dura if a is None else a
        return self._raccorda(guardia, da, a, True)

    def dalla_guardia(self, guardia, a):
        """Comincia dalla posa di guardia e in `a` secondi raggiunge il movimento."""
        return self._raccorda(guardia, 0.0, a, False)

    def _raccorda(self, guardia, da, a, fine):
        g = guardia if isinstance(guardia, Posa) else Posa(guardia, 0.0)
        gq, gp = g.risolvi()
        w = liscio((self.t - da) / max(a - da, 1e-6))
        w = w if fine else 1.0 - w
        piedi = {}
        for s in 'LR':
            pos, ori = self._pianta(s)
            meta = Moto(gq[None], gp[None])._pianta(s)
            d = np.linalg.norm((pos[-1 if fine else 0] - meta[0][0])[[0, 2]])
            # un piede alla volta, prima quello più fuori posto
            piedi[s] = [pos, ori, meta[0][0], meta[1][0], d]
        ordine = sorted('LR', key=lambda s: -piedi[s][4])
        self.q = qn(slerp(self.q, np.broadcast_to(gq, self.q.shape), np.repeat(w[:, None], N, 1)))
        self.p = self.p * (1 - w[:, None]) + gp * w[:, None]
        self.cambiato()
        for k, s in enumerate(ordine):
            pos, ori, mp, mo, d = piedi[s]
            if d > 0.05:
                x0, x1 = (0.0, 0.6) if k == 0 else (0.4, 1.0)
                if not fine:
                    x0, x1 = 1 - x1, 1 - x0
                u = liscio(((self.t - da) / max(a - da, 1e-6) - x0) / (x1 - x0))
            else:
                u = liscio((self.t - da) / max(a - da, 1e-6))
            arco = 4 * u * (1 - u) * min(0.10, 0.03 + d * 0.22) * (1.0 if d > 0.05 else 0.0)
            u = u if fine else 1.0 - u
            np_ = pos * (1 - u[:, None]) + mp * u[:, None]
            np_[:, 1] += arco
            self.metti_piede(s, np_, slerp(ori, np.broadcast_to(mo, ori.shape), u))
        return self

    def liscia(self, quanto=0.03, ossa=None):
        """Toglie gli strappi (media pesata su `quanto` secondi)."""
        r = max(1, int(round(quanto * FPS)))
        nucleo = np.hanning(2 * r + 3)[1:-1]
        nucleo /= nucleo.sum()
        idx = range(N) if ossa is None else [O[o] for o in ossa]
        for k in idx:
            q = self.q[:, k].copy()
            for f in range(1, len(q)):
                if np.dot(q[f], q[f - 1]) < 0:
                    q[f] = -q[f]
            self.q[:, k] = qn(np.stack([np.convolve(np.pad(q[:, c], r, 'edge'), nucleo, 'valid') for c in range(4)], 1))
        return self.cambiato()


def _altro(n):
    if n.endswith('_L') or '_L_' in n:
        return n.replace('_L', '_R')
    if n.endswith('_R') or '_R_' in n:
        return n.replace('_R', '_L')
    return n


def _locali(g):
    q = g.copy()
    for k in range(N):
        if CORPO.padre[k] >= 0:
            q[:, k] = qm(qi(g[:, CORPO.padre[k]]), g[:, k])
    return qn(q)


def _orienta(a0, b0, a1, b1):
    """Rotazione che porta la coppia di direzioni (a0, b0) sulla coppia (a1, b1): a comanda, b segue."""
    return qm(base_q(y=a1, x=b1), qi(base_q(y=a0, x=b0)))


def _due_ossa(spalla, meta, polo, lunghi, segno):
    """Braccio o gamba: orientamenti nel mondo dei due pezzi perché l'estremità arrivi in `meta` col gomito verso `polo`."""
    l1, l2 = lunghi
    d = meta - spalla
    dist = np.linalg.norm(d, axis=-1, keepdims=True)
    u = d / np.maximum(dist, 1e-9)
    dist = np.clip(dist, abs(l1 - l2) + 0.02, (l1 + l2) * 0.9985)
    x = np.clip((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1)
    perp = polo - u * np.sum(polo * u, -1, keepdims=True)
    perp = perp / np.maximum(np.linalg.norm(perp, axis=-1, keepdims=True), 1e-9)
    gomito = u * (l1 * x) + perp * (l1 * np.sqrt(1 - x * x))
    sotto = u * dist - gomito
    asse = np.cross(gomito, sotto)              # il pezzo di sopra, girando attorno a questo asse, va verso quello di sotto
    asse = asse / np.maximum(np.linalg.norm(asse, axis=-1, keepdims=True), 1e-9) * segno
    return base_q(y=gomito, x=asse), base_q(y=sotto, x=asse)


def _gira_avambraccio(s, qb, mano):
    """Metà della torsione del polso la prende l'avambraccio (gira sul suo asse: il gomito non si muove)."""
    rel = qm(qi(qb), mano)
    rip = CORPO.R[O['hand_' + s]]
    d = qm(rel, qi(rip))                         # scostamento della mano dal riposo, visto dall'avambraccio
    a = 2 * np.arctan2(d[..., 1], d[..., 3])
    a = (a + np.pi) % (2 * np.pi) - np.pi
    return qm(qb, giro(_Y, np.degrees(a * 0.5)))


def torsione_polso(s, qb, mano):
    """(torsione, piega) in gradi della mano rispetto all'avambraccio: per giudicare se una posa è naturale."""
    d = qm(qm(qi(qb), mano), qi(CORPO.R[O['hand_' + s]]))
    a = 2 * np.arctan2(d[..., 1], d[..., 3])
    a = (a + np.pi) % (2 * np.pi) - np.pi
    resto = qm(d, giro(_Y, -np.degrees(a)))
    return np.degrees(a), np.degrees(np.linalg.norm(qlog(resto), axis=-1))


# ------------------------------------------------------------------ i movimenti di partenza
_FILE = {'ual1': 'modelli/eroi/animazioni/UAL1_Standard.glb', 'ual2': 'modelli/eroi/animazioni/UAL2_Standard.glb',
         'mix': 'godot/modelli/mixamo_anim.glb', 'gioco': 'client/assets/modelli/eroe_anim.glb'}
_aperti = {}


def _apri(da):
    if da not in _aperti:
        _aperti[da] = Scheletro(os.path.join(RADICE, _FILE[da]), nomi_gioco=da.startswith('ual'))
    return _aperti[da]


def elenco(da):
    return [a['name'] for a in _apri(da).j['animations']]


def clip(nome, arma=''):
    """Un movimento già pronto: `ual1:Sword_Idle`, `ual2:Sword_Regular_A`, `mix:arco`, `gioco:fermo` (elenco: anteprima.py --elenco)."""
    da, n = nome.split(':')
    sk = _apri(da)
    a = next((x for x in sk.j['animations'] if x['name'] == n), None)
    if a is None:
        raise SystemExit('non c\'è «%s»: %s' % (nome, ', '.join(elenco(da))))
    dura = max(sk.j['accessors'][s['input']]['max'][0] for s in a['samplers'])
    t = np.arange(int(round(dura * FPS)) + 1) / FPS
    q = np.repeat(sk.R[None], len(t), 0)
    h = sk.i['hips']
    p = np.repeat(sk.T[h][None], len(t), 0)
    dove = {nodo: k for k, nodo in enumerate(sk.nodo)}
    for c in a['channels']:
        k = dove.get(c['target']['node'])
        come = c['target']['path']
        if k is None or (come != 'rotation' and not (come == 'translation' and k == h)):
            continue
        s = a['samplers'][c['sampler']]
        tk, v = leggi_dati(sk.j, sk.b, s['input']), leggi_dati(sk.j, sk.b, s['output'])
        i = np.clip(np.searchsorted(tk, t, side='right') - 1, 0, max(len(tk) - 2, 0))
        i2 = np.minimum(i + 1, len(tk) - 1)
        f = np.clip((t - tk[i]) / np.maximum(tk[i2] - tk[i], 1e-9), 0, 1) if len(tk) > 1 else np.zeros(len(t))
        if come == 'rotation':
            q[:, k] = slerp(qn(v[i]), qn(v[i2]), f)
        else:
            p = v[i] * (1 - f[:, None]) + v[i2] * f[:, None]
    if da == 'mix':
        return _da_mixamo(sk, q, p, arma)
    r = np.zeros((len(t), N, 4))
    for k, n_ in enumerate(OSSA):
        r[:, k] = q[:, sk.i[n_]] if n_ in sk.i else CORPO.R[k]
    r[:, O['root']] = CORPO.R[O['root']]
    return Moto(r, _RP + qv(_RQ, p * SCALA), arma)


def _da_mixamo(sk, q, p, arma):
    gq, gp = sk.mondo(q, p)
    d = qm(gq, qi(sk.GQ)[None])
    g = np.zeros((len(q), N, 4))
    g[:, O['root']] = CORPO.GQ[O['root']]
    figlio = {}
    for k in range(N):
        figlio.setdefault(CORPO.padre[k], k)
    for k, n in enumerate(OSSA):
        if n == 'root':
            continue
        if n not in sk.i:
            g[:, k] = qm(g[:, CORPO.padre[k]], CORPO.R[k])
            continue
        i = sk.i[n]
        allinea = np.array([0, 0, 0, 1.0])
        f = figlio.get(k)
        if f is not None and OSSA[f] in sk.i and n.split('_')[0] in ('upper', 'forearm', 'thigh', 'shin', 'hand', 'foot'):
            allinea = da_a(CORPO.GP[f] - CORPO.GP[k], sk.GP[sk.i[OSSA[f]]] - sk.GP[i])
        g[:, k] = qm(d[:, i], qm(allinea, CORPO.GQ[k]))
    s = CORPO.GP[O['hips']][1] / sk.GP[sk.i['hips']][1]
    m = Moto(_locali(g), gp[:, sk.i['hips']] * s, arma)
    # le gambe del corpo da eroe sono più lunghe: il bacino sale finché i piedi poggiano
    alza = np.minimum(m.suola('L'), m.suola('R'))
    m.p[:, 1] -= np.median(alza)
    return m.cambiato()


# ------------------------------------------------------------------ una posa
class _Neutro:
    """In piedi, fermo, rivolto in avanti: lo zero degli angoli di busto, bacino e testa."""

    def __init__(self):
        q = np.repeat(CORPO.R[None], 1, 0)
        f = clip('gioco:fermo')
        self.q = f.q[0].copy()
        gq, gp = CORPO.mondo(self.q[None], f.p[:1])
        self.gq, self.gp, self.p = gq[0], gp[0], f.p[0].copy()
        # il fermo non è del tutto dritto: lo zero di ogni pezzo è il suo orientamento senza la voltata
        for n in ['hips'] + DORSO + ['neck', 'head', 'foot_L', 'foot_R']:
            k = O[n]
            g = angoli(qm(self.gq[k], qi(CORPO.GQ[k])))[0]
            self.gq[k] = qm(verso(-g), self.gq[k])


NEUTRO = None
SUOLA = {}


def _prepara():
    global NEUTRO
    NEUTRO = _Neutro()
    for s in 'LR':
        # tallone, pianta, punta: nello spazio del piede, a quota zero quando si sta in piedi fermi
        f, t = O['foot_' + s], O['toe_' + s]
        q, c = NEUTRO.gq[f], NEUTRO.gp[f].copy()
        punta = NEUTRO.gp[t] - c
        av = np.array([punta[0], 0, punta[2]])
        av /= max(np.linalg.norm(av), 1e-9)
        lung = np.linalg.norm([punta[0], punta[2]])
        terra = -c[1]
        SUOLA[s] = [qv(qi(q), v) for v in (np.array([0, terra, 0]) - av * 0.07, np.array([0, terra, 0]) + av * lung, np.array([0, terra, 0]) + av * (lung + 0.09))]


class Posa:
    """Una posa da ritoccare: si parte da un'altra (di solito la guardia) e si dice dove vanno bacino, busto, mani, arma, piedi. L'ordine in
    cui lo si dice non conta. Quello che non si dice: le braccia seguono il busto, i piedi restano a terra dove sono, la testa resta sul bersaglio."""

    def __init__(self, base, t=0.0, arma=None):
        if isinstance(base, Posa):
            q, p = base.risolvi()
            self.arma = base.arma
        else:
            m = base.a([t])
            q, p = m.q[0], m.p[0]
            self.arma = base.arma
        if arma is not None:
            self.arma = arma
        self.q0, self.p0 = q.copy(), p.copy()
        gq, gp = CORPO.mondo(q[None], p[None])
        self.gq0, self.gp0 = gq[0], gp[0]
        self._bacino = self._bacino_rel = self._busto = self._busto_rel = self._testa = self._testa_rel = None
        self._sposta = np.zeros(3)
        self._dove = None
        self._mani, self._spalle, self._dita, self._piedi, self._gira_osso = {}, {}, {}, {}, []
        self._fatta, self.sforzo = None, {}

    def _tocca(self):
        self._fatta = None
        return self

    # -- tronco
    def bacino(self, sinistra=0.0, su=0.0, avanti=0.0, gira=None, china=None, piega=None, rel=True):
        """Sposta il bacino (metri rispetto alla posa di partenza) e, se si danno, ne fissa gli angoli (gira/china/piega: assoluti, 0 = dritto)."""
        self._sposta = np.array([sinistra, su, avanti], float)
        if any(v is not None for v in (gira, china, piega)):
            g = angoli(qm(self.gq0[O['hips']], qi(NEUTRO.gq[O['hips']])))
            self._bacino = tuple(float(v if v is not None else d) for v, d in zip((gira, china, piega), g))
        return self._tocca()

    def busto(self, gira=None, avanti=None, piega=None):
        """Orientamento delle spalle nel mondo (assoluto: 0, 0, 0 = dritto verso il nemico). La schiena si divide la torsione col bacino."""
        g = angoli(qm(self.gq0[O['chest']], qi(NEUTRO.gq[O['chest']])))
        self._busto = tuple(float(v if v is not None else d) for v, d in zip((gira, avanti, piega), g))
        return self._tocca()

    def testa(self, gira=0.0, avanti=0.0, piega=0.0):
        """Orientamento della testa nel mondo (assoluto). Se non lo si dice guarda dove guardava."""
        self._testa = (float(gira), float(avanti), float(piega))
        return self._tocca()

    # -- braccia
    def mano(self, lato, dove=None, lama=None, filo=None, dita=None, pollice=None, gomito=None, da='spalla'):
        """Porta il pugno in `dove` = (sinistra, su, avanti), metri dalla spalla di quel lato (`da='mondo'`: da terra sotto il corpo; `da='petto'`:
        dal petto, voltato col busto). Braccio teso = 0,73. `lama` = dove punta l'arma, `filo` = dove guarda il taglio; a mani nude `dita` (dove
        va il pugno) e `pollice`. Ne basta uno: l'altro lo sceglie il polso più comodo. `gomito` = da che parte sta il gomito."""
        if lato in 'LR':
            self._mani[lato] = dict(dove=None if dove is None else np.asarray(dove, float), lama=lama, filo=filo, dita=dita, pollice=pollice,
                                    gomito=None if gomito is None else np.asarray(gomito, float), da=da)
        return self._tocca()

    def due_mani(self, sotto=0.17, altra='L', gomito=None):
        """L'altra mano sull'impugnatura."""
        self._mani[altra] = dict(due=sotto, gomito=None if gomito is None else np.asarray(gomito, float))
        return self._tocca()

    def spalla(self, lato, su=0.0, avanti=0.0):
        """Alza o porta avanti la spalla (gradi), oltre a quello che fa da sola quando il braccio va lontano."""
        self._spalle[lato] = (float(su), float(avanti))
        return self._tocca()

    def dita(self, lato, come):
        """'pugno', 'aperta', 'artiglio', 'unite' (dita tese e strette), 'due' (indice e medio), 'morbida'."""
        self._dita[lato] = come
        return self._tocca()

    # -- gambe
    def piede(self, lato, sinistra=0.0, avanti=0.0, su=0.0, gira=None, tallone=0.0, punta=0.0, mondo=False):
        """Sposta il piede (metri rispetto alla posa di partenza; `mondo=True`: da terra sotto il corpo). `gira` = dove guarda la punta (assoluto),
        `tallone` = gradi di tallone alzato, `punta` = gradi di punta alzata."""
        self._piedi[lato] = dict(v=np.array([sinistra, su, avanti], float), gira=gira, tallone=float(tallone), punta=float(punta), mondo=mondo)
        return self._tocca()

    def osso(self, nome, gira=0.0, avanti=0.0, piega=0.0):
        """Per i ritocchi: gira un osso qualsiasi, nel mondo, dopo tutto il resto."""
        self._gira_osso.append((nome, gira, avanti, piega))
        return self._tocca()

    # -- soluzione
    def risolvi(self):
        if self._fatta is not None:
            return self._fatta
        q, p = self.q0.copy(), self.p0 + self._sposta
        n = NEUTRO.gq
        h = O['hips']
        if self._bacino is not None:
            q[h] = qm(qi(CORPO.GQ[O['root']]), qm(verso(*self._bacino), n[h]))
        gq, gp = self._mondo(q, p)
        if self._busto is not None:
            alto = verso(*self._busto)
            basso = qm(gq[h], qi(n[h]))
            for k, (o, f) in enumerate(zip(DORSO, (0.30, 0.65, 1.0))):
                g = qm(slerp(basso, alto, f), n[O[o]])
                q[O[o]] = qm(qi(self._padre(q, p, o)), g)
        # testa: dove si è detto, o dov'era (il collo fa metà strada)
        gq, gp = self._mondo(q, p)
        meta = qm(verso(*self._testa), n[O['head']]) if self._testa is not None else self.gq0[O['head']]
        collo = slerp(gq[O['neck']], qm(qm(meta, qi(gq[O['head']])), gq[O['neck']]), 0.45)
        q[O['neck']] = qm(qi(gq[O['chest']]), collo)
        q[O['head']] = qm(qi(collo), meta)
        for lato in sorted(self._mani, key=lambda s: 'due' in self._mani[s]):
            q = self._braccio(q, p, lato, self._mani[lato])
        for lato in 'LR':
            if lato in self._spalle and lato not in self._mani:
                q = self._clavicola(q, p, lato, None)
            if lato in self._dita:
                q[DITA[lato]] = _dita(lato, self._dita[lato])
            q = self._gamba(q, p, lato, self._piedi.get(lato))
        for nome, g, a, i in self._gira_osso:
            m = Moto(q[None], p[None], self.arma).ruota(nome, [(0.0, (g, a, i))])
            q = m.q[0]
        self._fatta = (qn(q), p)
        return self._fatta

    def _mondo(self, q, p):
        gq, gp = CORPO.mondo(q[None], p[None])
        return gq[0], gp[0]

    def _padre(self, q, p, osso):
        return self._mondo(q, p)[0][CORPO.padre[O[osso]]]

    def _clavicola(self, q, p, s, meta):
        """La spalla segue la mano: si alza quando il braccio va in alto, si sporge quando va lontano."""
        c, a, b, m = BRACCIO[s]
        gq, gp = self._mondo(q, p)
        su, av = self._spalle.get(s, (0.0, 0.0))
        v = 1.0 if s == 'L' else -1.0
        q[c] = CORPO_SPALLE[s] if meta is not None else q[c]
        gq, gp = self._mondo(q, p)
        if meta is not None:
            d = qv(qi(verso(angoli(qm(gq[O['chest']], qi(NEUTRO.gq[O['chest']])))[0])), meta - gp[a])
            r = np.linalg.norm(d)
            lung = sum(L_BRACCIO)
            su += np.clip(np.degrees(np.arcsin(np.clip(d[1] / max(r, 1e-6), -1, 1))) + 10, 0, 90) * 0.33 * min(1.0, r / lung)
            av += np.clip(d[2] / lung, -0.4, 1.0) * 17.0 + np.clip(-v * d[0] / lung, 0, 1) * 14.0
        g = qm(giro((0, 0, 1), v * su), giro((0, 1, 0), -v * av))
        volta = verso(angoli(qm(gq[O['chest']], qi(NEUTRO.gq[O['chest']])))[0])
        g = qm(qm(volta, g), qi(volta))
        q[c] = qm(qi(gq[O['chest']]), qm(g, gq[c]))
        return q

    def _braccio(self, q, p, s, voce):
        c, a, b, m = BRACCIO[s]
        gq, gp = self._mondo(q, p)
        v = 1.0 if s == 'L' else -1.0
        if 'due' in voce:
            altra = 'R' if s == 'L' else 'L'
            h = O['hand_' + altra]
            pr, mia = PRESE[(altra, self.arma)], PRESE[(s, self.arma)]
            lama, filo = qv(gq[h], pr['lama']), qv(gq[h], pr['filo'])
            pugno = gp[h] + qv(gq[h], pr['centro']) - lama * voce['due']
            oris = [_orienta(mia['lama'], mia['filo'], lama, filo)]
        else:
            arma = self.arma if s in MANI.get(self.arma, '') else 'fists'
            pr = PRESE[(s, arma or 'fists')]
            d = voce['dove']
            volta = angoli(qm(gq[O['chest']], qi(NEUTRO.gq[O['chest']])))[0]
            if d is None:
                pugno = gp[m] + qv(gq[m], PRESE[(s, 'fists')]['centro'])
            elif voce['da'] == 'mondo':
                pugno = d
            elif voce['da'] == 'petto':
                pugno = gp[O['chest']] + qv(verso(volta), d)
            else:
                pugno = gp[a] + d
            su_a, su_b = ('lama', 'filo') if voce['lama'] is not None or voce['filo'] is not None else ('dita', 'pollice')
            d1, d2 = voce[su_a], voce[su_b]
            if d1 is None and d2 is None:
                oris = [gq[m] if d is None else None]          # nessuna indicazione: la mano prosegue l'avambraccio
            elif d1 is not None and d2 is not None:
                oris = [_orienta(pr[su_a], pr[su_b], np.asarray(d1, float), np.asarray(d2, float))]
            else:
                k, u = (su_a, d1) if d1 is not None else (su_b, d2)
                base = qm(da_a(qv(gq[m], pr[k]), np.asarray(u, float)), gq[m])
                oris = [qm(giro(np.asarray(u, float), g), base) for g in range(0, 360, 10)]
        q = self._clavicola(q, p, s, pugno)
        gq, gp = self._mondo(q, p)
        spalla = gp[a]
        polo0 = voce.get('gomito')
        volta = verso(angoli(qm(gq[O['chest']], qi(NEUTRO.gq[O['chest']])))[0])
        comodo = qv(volta, np.array([v * 0.55, -0.8, -0.35]))
        meglio, scelta, sforzo = 1e9, None, None
        for ori in oris:
            for g in ([0.0] if polo0 is not None else [0.0, -25.0, 25.0, -50.0, 50.0]):
                libero = ori is None
                o = gq[m] if libero else ori
                for _ in range(3 if libero else 1):
                    polso = pugno - qv(o, PRESE[(s, 'fists')]['centro'])
                    asse = polso - spalla
                    polo = polo0 if polo0 is not None else qv(giro(asse, g), comodo)
                    qa, qb = _due_ossa(spalla[None], polso[None], np.asarray(polo, float)[None], L_BRACCIO, _PIEGA_GOMITO[s])
                    if libero:
                        o = qm(qb[0], CORPO.R[m])
                tors, piega = torsione_polso(s, qb[0], o)
                gom = spalla + qv(qa[0], np.array([0, L_BRACCIO[0], 0]))
                dentro = max(0.0, 0.17 - np.linalg.norm((gom - gp[O['spine_1']])[[0, 2]]))
                costo = (abs(tors) / 80.0) ** 4 + (piega / 45.0) ** 2 + (g / 70.0) ** 2 + dentro * 40
                if costo < meglio:
                    meglio, scelta, sforzo = costo, (qa[0], qb[0], o), (float(tors), float(piega), float(np.linalg.norm(pugno - spalla)))
        qa, qb, o = scelta
        qb = _gira_avambraccio(s, qb[None], o[None])[0]
        q[a] = qm(qi(gq[c]), qa)
        q[b] = qm(qi(qa), qb)
        q[m] = qm(qi(qb), o)
        self.sforzo[s] = sforzo                    # torsione e piega del polso (gradi), distanza del pugno dalla spalla: li guarda controlla.py
        return q

    def _gamba(self, q, p, s, voce):
        f = O['foot_' + s]
        pos, ori = self.gp0[f].copy(), self.gq0[f].copy()
        if voce is not None:
            if voce['mondo']:
                pos = np.array([voce['v'][0], NEUTRO.gp[f][1] + voce['v'][1], voce['v'][2]])
            else:
                pos = pos + voce['v']
            g0 = angoli(qm(ori, qi(NEUTRO.gq[f])))[0]
            g = g0 if voce['gira'] is None else voce['gira']
            ori = qm(verso(g), NEUTRO.gq[f])
            for gradi, perno in ((voce['tallone'], 1), (-voce['punta'], 0)):
                if abs(gradi) > 0.01:              # ruota attorno alla pianta (tallone su) o al tallone (punta su)
                    k = giro(qv(verso(g), _X), gradi)
                    c = pos + qv(ori, SUOLA[s][perno])
                    pos = c + qv(k, pos - c)
                    ori = qm(k, ori)
        m = Moto(q[None], p[None]).metti_piede(s, pos[None], ori[None])
        return m.q[0]

    def moto(self, dura=0.0):
        q, p = self.risolvi()
        n = int(round(dura * FPS)) + 1
        return Moto(np.repeat(q[None], n, 0), np.repeat(p[None], n, 0), self.arma)

    def dove(self):
        """Racconta la posa in numeri: utile per partire da una posa trovata in un movimento già pronto."""
        q, p = self.risolvi()
        gq, gp = self._mondo(q, p)
        r = ['bacino a %s, voltato (gira %.0f, china %.0f, piega %.0f)' % ((np.round(p, 2),) + angoli(qm(gq[O['hips']], qi(NEUTRO.gq[O['hips']])))),
             'busto gira %.0f, avanti %.0f, piega %.0f' % angoli(qm(gq[O['chest']], qi(NEUTRO.gq[O['chest']]))),
             'testa gira %.0f, avanti %.0f, piega %.0f' % angoli(qm(gq[O['head']], qi(NEUTRO.gq[O['head']])))]
        for s in 'RL':
            h, a = O['hand_' + s], O['upper_arm_' + s]
            arma = self.arma if s in MANI.get(self.arma, '') else 'fists'
            pr = PRESE[(s, arma or 'fists')]
            pugno = gp[h] + qv(gq[h], pr['centro'])
            nomi = ('lama', 'filo') if arma not in ('', 'fists') else ('dita', 'pollice')
            r.append('mano %s: %s dalla spalla, %s da terra; %s %s, %s %s' % (s, np.round(pugno - gp[a], 2), np.round(pugno, 2), nomi[0], np.round(qv(gq[h], pr[nomi[0]]), 2),
                                                                             nomi[1], np.round(qv(gq[h], pr[nomi[1]]), 2)))
        for s in 'RL':
            f = O['foot_' + s]
            r.append('piede %s: (%.2f, %.2f) da terra, quota %.2f, voltato di %.0f' % (s, gp[f][0], gp[f][2], gp[f][1] - NEUTRO.gp[f][1], angoli(qm(gq[f], qi(NEUTRO.gq[f])))[0]))
        return '\n'.join(r)


CORPO_SPALLE = {}


# ------------------------------------------------------------------ dita della mano libera (quella con l'arma la chiude posa_arma.gd)
_CURVE = {'pugno': (64, 80, 52, 0), 'aperta': (-4, 6, 4, 7), 'morbida': (16, 24, 16, 2), 'artiglio': (8, 48, 44, 9), 'unite': (2, 5, 3, -2)}


def _dita(s, come):
    r = CORPO.R[DITA[s]].copy()
    segno = None
    for k, i in enumerate(DITA[s]):
        nome = OSSA[i].split('_')[2]
        dito, falange = nome[:-1], int(nome[-1])
        if falange > 3:
            continue
        c = _CURVE.get(come, _CURVE['pugno'])
        if come == 'due':
            c = _CURVE['unite'] if dito in ('index', 'middle') else _CURVE['pugno']
        if dito == 'thumb':
            gradi = {1: 0, 2: 25, 3: 30}[falange] * (1.0 if come in ('pugno', 'due') else 0.2)
            largo = 0
        else:
            gradi = c[falange - 1]
            largo = c[3] * {'index': 1.0, 'middle': 0.25, 'ring': -0.6, 'pinky': -1.5}[dito] if falange == 1 else 0
        if segno is None:
            j = O['hand_%s_index1' % s]
            z = qv(CORPO.GQ[j], np.array([0, 0, 1.0]))
            segno = 1.0 if np.dot(np.cross(qv(CORPO.GQ[j], _X), qv(CORPO.GQ[j], _Y)), z) >= 0 else -1.0
        r[k] = qm(r[k], giro(_X, segno * gradi))
        if largo:
            r[k] = qm(r[k], giro(np.array([0, 0, 1.0]), largo * (1 if s == 'L' else -1)))
    return r


# ------------------------------------------------------------------ comporre un gesto dalle pose
ANTICIPO = {'hips': 0.055, 'spine': 0.045, 'spine_1': 0.035, 'chest': 0.025, 'shoulder': 0.015, 'upper': 0.008, 'forearm': 0.0, 'hand': -0.008}


def componi(chiavi, frusta=1.0, arma=None):
    """Dalle pose al movimento. chiavi = [(t, posa[, opzioni]), …]; la prima e l'ultima di solito sono la guardia. opzioni (un insieme di parole):
        'ferma'  il corpo si arresta in quella posa (in cima alla carica, alla fine dell'affondo)
    Senza opzioni ci passa attraverso senza fermarsi, se la direzione continua. `frusta`: quanto bacino e busto partono prima del braccio (0 = tutti
    insieme, 1 = colpo naturale, 1.5 = molto elastico). I piedi stanno piantati; se fra due pose cambiano posto fanno un passo."""
    ks = np.array([c[0] for c in chiavi], float)
    pose = [c[1] if isinstance(c[1], Posa) else Posa(c[1]) for c in chiavi]
    ferme = [i for i, c in enumerate(chiavi) if len(c) > 2 and 'ferma' in c[2]]
    ris = [x.risolvi() for x in pose]
    Q, P = np.stack([r[0] for r in ris]), np.stack([r[1] for r in ris])
    t = np.minimum(np.arange(int(round(ks[-1] * FPS)) + 1) / FPS, ks[-1])                # (arrotondata per eccesso, l'ultimo fotogramma aveva i piedi a zero)
    q = np.zeros((len(t), N, 4))
    segm = np.diff(ks)

    def tempi(osso):
        a = ANTICIPO.get(osso.split('_')[0] if osso not in ANTICIPO else osso, 0.0) * frusta
        k2 = ks.copy()
        for i in range(1, len(ks) - 1):
            k2[i] = np.clip(ks[i] - a, ks[i] - 0.4 * segm[i - 1], ks[i] + 0.4 * segm[i])
        return k2

    for k, n in enumerate(OSSA):
        q[:, k] = _spline_q(tempi(n), Q[:, k], t, ferme)
    p = _hermite(tempi('hips'), P, _pendenze(tempi('hips'), P, ferme), t)
    m = Moto(q, p, arma if arma is not None else pose[0].arma)
    # piedi: piantati dov'è la posa; dove cambia posto, un passo con l'arco
    for s in 'LR':
        f = O['foot_' + s]
        G = [CORPO.mondo(r[0][None], r[1][None]) for r in ris]
        fp, fo = np.stack([g[1][0, f] for g in G]), np.stack([g[0][0, f] for g in G])
        pos, ori = np.zeros((len(t), 3)), np.zeros((len(t), 4))
        for i in range(len(ks) - 1):
            dentro = (t >= ks[i] - 1e-9) & (t <= ks[i + 1] + 1e-9)
            u = (t[dentro] - ks[i]) / max(segm[i], 1e-9)
            d = np.linalg.norm((fp[i + 1] - fp[i])[[0, 2]])
            if d > 0.03:                      # il passo sta nella parte centrale dell'intervallo, mai più lento di 0,3 s
                largo = min(1.0, 0.32 / max(segm[i], 1e-9)) if segm[i] > 0.32 else 1.0
                u = np.clip((u - (0.5 - largo / 2)) / largo, 0, 1)
            w = liscio(u)
            pos[dentro] = fp[i] * (1 - w[:, None]) + fp[i + 1] * w[:, None]
            if d > 0.03:
                pos[dentro, 1] += np.sin(np.pi * w) * min(0.13, 0.03 + d * 0.16)
            ori[dentro] = slerp(np.broadcast_to(fo[i], (len(w), 4)), np.broadcast_to(fo[i + 1], (len(w), 4)), w)
        m.metti_piede(s, pos, ori)
    # due mani sull'arma in due pose vicine: ci restano anche in mezzo
    salde = [1.0 if any('due' in v for v in x._mani.values()) else 0.0 for x in pose]
    if max(salde) > 0:
        altra = next(s for x in pose for s, v in x._mani.items() if 'due' in v)
        sotto = next(v['due'] for x in pose for v in x._mani.values() if 'due' in v)
        m.due_mani(list(zip(ks, salde)), altra, sotto)
    return m


def _jr_inv(phi, w):
    """Velocità del vettore di rotazione, data la velocità angolare w, nel punto phi."""
    th = np.linalg.norm(phi, axis=-1, keepdims=True)
    c = np.where(th > 1e-4, 1.0 / np.maximum(th, 1e-9) ** 2 - (1 + np.cos(th)) / (2 * np.maximum(th, 1e-9) * np.where(np.abs(np.sin(th)) < 1e-6, 1e-6, np.sin(th))), 1.0 / 12.0)
    x = np.cross(phi, w)
    return w + 0.5 * x + c * np.cross(phi, x)


def _spline_q(ks, Q, t, ferme=()):
    """Fra gli orientamenti dati passa liscia (si ferma dove si inverte, come la PCHIP)."""
    n = len(ks)
    if n == 1:
        return np.repeat(Q[:1], len(t), 0)
    d = qlog(qm(qi(Q[:-1]), Q[1:]))
    h = np.diff(ks)[:, None]
    s = d / np.maximum(h, 1e-9)
    w = np.zeros((n, 3))
    if n > 2:
        a, b = s[:-1], s[1:]
        ab = np.sum(a * b, -1, keepdims=True)
        na, nb = np.linalg.norm(a, axis=-1, keepdims=True), np.linalg.norm(b, axis=-1, keepdims=True)
        w1, w2 = 2 * h[1:] + h[:-1], h[1:] + 2 * h[:-1]
        cosv = ab / np.maximum(na * nb, 1e-9)
        lun = (w1 + w2) / (w1 / np.maximum(na, 1e-6) + w2 / np.maximum(nb, 1e-6))
        dir_ = a / np.maximum(na, 1e-9) + b / np.maximum(nb, 1e-9)
        dir_ = dir_ / np.maximum(np.linalg.norm(dir_, axis=-1, keepdims=True), 1e-9)
        w[1:-1] = np.where((cosv > 0) & (na > 1e-6) & (nb > 1e-6), dir_ * lun * np.sqrt(np.clip(cosv, 0, 1)), 0.0)
    for i in ferme:
        w[i] = 0.0
    i = np.clip(np.searchsorted(ks, t, side='right') - 1, 0, n - 2)
    hi = h[i]
    u = np.clip((t - ks[i])[:, None] / np.maximum(hi, 1e-9), 0, 1)
    v0, v1 = w[i], _jr_inv(d[i], w[i + 1])
    phi = u * (1 - u) ** 2 * hi * v0 + u * u * (3 - 2 * u) * d[i] + u * u * (u - 1) * hi * v1
    return qn(qm(Q[i], qexp(phi)))


def respiro(posa, dura=2.6, quanto=1.0, arma=None, mani=1.0):
    """Una posa che vive: ad anello, il petto si alza, le ginocchia molleggiano, l'arma ondeggia appena."""
    m = posa.moto(dura)
    f = 2 * np.pi * m.t / dura
    piante = {s: m._pianta(s) for s in 'LR'}
    k = quanto
    m.p = m.p + np.stack([0.006 * k * np.sin(f + 0.6), -0.008 * k * (1 - np.cos(f)), 0.004 * k * np.sin(f)], 1)
    m.cambiato()
    for osso, g, a, i, fase in (('spine_1', 0.6, 0.9, 0.4, 0.0), ('chest', 0.8, -1.5, 0.3, 0.5), ('shoulder_L', 0.0, -0.8, 0.0, 0.7), ('shoulder_R', 0.0, -0.8, 0.0, 0.7)):
        m.ruota(osso, list(zip(m.t, zip(g * k * np.sin(f + fase), a * k * np.sin(f + fase), i * k * np.sin(f + fase)))), tieni=['head'] if osso in ('spine_1', 'chest') else ())
    for s in 'LR':
        m.ruota('forearm_' + s, list(zip(m.t, zip(1.2 * k * mani * np.sin(f + 1.1), 2.0 * k * mani * np.sin(f + 0.9), 0 * f))))
        m.metti_piede(s, *piante[s])
    m.q[-1], m.p[-1] = m.q[0], m.p[0]
    return m.cambiato()


_prepara()
for _s in 'LR':
    CORPO_SPALLE[_s] = NEUTRO.q[O['shoulder_' + _s]].copy()
