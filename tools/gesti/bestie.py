#!/usr/bin/env python3
"""I gesti delle bestie e delle creature importate: attacchi, lanci, sobbalzi, morti, e il passo e la corsa di mostri.glb. Disegnati qui, scritti nei .glb.

    python3 tools/gesti/bestie.py                                  # rifà tutto: client/assets/{animali,modelli/mostri,modelli/creatura_*}.glb
                                                                     # e godot/dati/gesti_bestie.json; poi npm run --silent godot:dati, tools/banco/importa.sh
    python3 tools/gesti/bestie.py --foglio=cartella lupo:attacco … # solo i fogli di prova (di lato e da dietro), senza Godot e senza scrivere nulla
    python3 tools/gesti/bestie.py --foglio=cartella --viste=90,150,0 --istanti=6 --misura=330x250 --colonne=6 lupo:passo lupo:corsa
    python3 tools/gesti/bestie.py --controlla                      # quello che c'è nei file è quello che scriverebbe questo script?

Nei .glb si toccano SOLO le animazioni che stanno in GESTI, il passo e la corsa di chi sta in andature.py (e in tutte le sue azioni una traccia ferma per le
due spalle, che in passo e corsa scivolano: vedi SCARTO); a passo e corsa delle creature importate si aggiunge il fotogramma che mancava in fondo
(Glb.chiudi_ciclo), e a fermo, passo e corsa delle bestie scolpite (effetti/belve.py) la traccia della mandibola (FAUCI); in tutte le azioni di chi ne ha le
ossa, quella delle orecchie (orecchie.py). Mesh, pelli, texture e il resto restano uguali byte per byte (lo script lo verifica prima di scrivere). Dopo aver
rifatto una bestia con belve.py va rilanciato: dove poggia, dove morde, come cade e come cammina si misurano dalla sua pelle; la riga di ogni andatura dice
quanto affonda e scivola, e «! NON VA» se è troppo.
Regole e misure: note/gesti.md, sezione «Bestie».

Come si disegna un gesto. È una tabella di pose nel tempo; ogni comando passa liscio da una posa all'altra (Hermite monotona: agli estremi si ferma,
in mezzo corre) e quello che una posa non nomina segue le sue. Le lunghezze sono in altezze di spalla, gli angoli in gradi, tutto rispetto alla
posa di partenza, che è il primo fotogramma di «fermo»: perciò {} all'inizio e alla fine vuol dire «come da fermo».
    bacino (lato, su, avanti) · bacino_r, dorso, petto, collo, testa (muso in su, gira a sinistra, pende a destra) · coda, coda2 (su, a destra)
    as ad ps pd (zampa anteriore/posteriore sinistra/destra: lato, su, avanti rispetto a dov'era piantata) · as_f… (gradi: tallone su) ·
    as_s… (0 = piantata a terra, 1 = va col corpo)
La bocca sta in una fila a parte del gesto, `fauci=[(quando, gradi), …]`: scatta più svelta del corpo, e una posa in più prima del colpo ne sposterebbe
l'istante «a segno». La muove solo chi ha la mandibola (l'osso `jaw`): si spalanca nel caricamento e si serra sul colpo.
Le zampe le piega lo script: restano dove sono piantate qualunque cosa faccia il corpo, e se il corpo va troppo in là si alza il tallone; quelle
alzate piegano gomito e polso solo finché la pelle regge (`tenuta`, `polso`).
Passo e corsa non sono pose ma ruote: quando e dove poggia ogni zampa, e come ondeggia il corpo. Stanno in andature.py, che spiega come si scrivono.

Nelle misure (gesti_bestie.json): `segni` l'istante del colpo, `osso` e `punta` chi colpisce e dove, `alza` le zampe davanti che il gesto stacca da terra (chi
attacca correndo galoppa con le altre), `va` i metri al secondo di passo e corsa a ritmo 1 e grandezza 1.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import andature  # noqa: E402
import orecchie  # noqa: E402
from bestie_glb import Glb, disegna, fra_due, giro, mat_q, q_mat, unito  # noqa: E402

RADICE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FPS = 30


# ------------------------------------------------------------------ le curve
def curva(chiavi, tempi):
    """Hermite monotona per chiavi (tempo, valore, frusta): agli estremi si ferma. `frusta` > 0: ci arriva ancora in corsa e va un poco oltre."""
    k = np.array([c[0] for c in chiavi], float); v = np.array([c[1] for c in chiavi], float)
    if len(k) == 1:
        return np.full(len(tempi), v[0])
    h = np.diff(k); d = np.diff(v) / h
    m = np.zeros(len(k))
    for i in range(1, len(k) - 1):
        if d[i - 1] * d[i] > 0:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
    for i, c in enumerate(chiavi):
        if i and len(c) > 2 and c[2]:
            m[i] = c[2] * d[i - 1]
    i = np.clip(np.searchsorted(k, tempi, side='right') - 1, 0, len(k) - 2)
    u = np.clip((tempi - k[i]) / h[i], 0, 1)
    return ((1 + 2 * u) * (1 - u) ** 2 * v[i] + u * (1 - u) ** 2 * h[i] * m[i] + u * u * (3 - 2 * u) * v[i + 1] + u * u * (u - 1) * h[i] * m[i + 1])


NULLA = (0.0, 0.0, 0.0)
CORPO = {'bacino': NULLA, 'bacino_r': NULLA, 'dorso': NULLA, 'petto': NULLA, 'collo': NULLA, 'testa': NULLA}


def zampe(*quali):
    return {k: v for z in quali for k, v in ((z, NULLA), (z + '_f', (0.0,)), (z + '_s', (0.0,)))}


def comandi(pose, tempi, quali, ritardi=None, resta=False):
    """Dalle pose alle serie: {comando: (F, n)}. La posa del colpo (quella col terzo valore) ci arriva in corsa e va un poco oltre; le zampe no: si
    fermano dove devono. `resta`: alla fine non si torna alla partenza (la morte)."""
    fine = pose[-1][0]
    fuori = {}
    for nome, riposo in quali.items():
        n = len(riposo)
        ch = [[] for _ in range(n)]
        for p in pose:
            t, d = p[0], p[1]
            if nome not in d and (t not in (0, fine) or (resta and t)):
                continue
            v = d.get(nome, riposo)
            v = v if isinstance(v, (tuple, list)) else (v,)
            rit = (ritardi or {}).get(nome, 0.0) if 0 < t < fine else 0.0
            frusta = p[2] if len(p) > 2 and not nome[:2] in ('as', 'ad', 'ps', 'pd') else 0.0
            for i in range(n):
                ch[i].append((min(t + rit, fine - 0.02) if 0 < t < fine else t, v[i], frusta))
        fuori[nome] = np.stack([curva(c, tempi) for c in ch], 1)
    return fuori


def rotazione(pir):
    """(muso in su, gira a sinistra, pende a destra) in gradi → matrici (F, 3, 3)."""
    return giro(1, pir[:, 1]) @ giro(0, -pir[:, 0]) @ giro(2, pir[:, 2])


def terna(dire, norm):
    return np.stack([dire, norm, np.cross(dire, norm)], -1)


def dondola(da, a):
    """La rotazione più corta che porta la direzione `da` sulla `a` (serie)."""
    asse = np.cross(da, a); sen = np.linalg.norm(asse, axis=1); cos = np.sum(da * a, 1)
    ang = np.arctan2(sen, cos); asse = np.where(sen[:, None] < 1e-6, np.array([[1.0, 0, 0]]), asse / np.maximum(sen, 1e-9)[:, None])
    return q_mat(np.concatenate([asse * np.sin(ang / 2)[:, None], np.cos(ang / 2)[:, None]], 1))


def polso(avambraccio, piede, quanto):
    """La zampa alzata non si piega sul polso oltre questi gradi (0 = come a terra, 90 = dritta in fila con l'avambraccio): più in là la pelle si
    schiaccia e la zampa pare appesa a un filo. `quanto` (0…1): a terra comanda la terra, e il limite non c'è."""
    lento, massimo = 60.0, 95.0
    q = mat_q(np.swapaxes(avambraccio, -1, -2) @ piede)
    q = np.where(q[:, 3:] < 0, -q, q)
    ang = 2 * np.degrees(np.arctan2(np.linalg.norm(q[:, :3], axis=1), q[:, 3]))
    oltre = np.maximum(0, ang - lento)
    tenuto = np.where(ang > lento, lento + (massimo - lento) * np.tanh(oltre / (massimo - lento)), ang)
    giusto = np.radians(ang + (tenuto - ang) * quanto) / 2
    asse = q[:, :3] / np.maximum(np.linalg.norm(q[:, :3], axis=1, keepdims=True), 1e-9)
    return avambraccio @ q_mat(np.concatenate([asse * np.sin(giusto)[:, None], np.cos(giusto)[:, None]], 1))


def tenuta(d, l1, l2, a0, b0, c0):
    """Lo stesso per il gomito: quanto deve star lontana la caviglia dalla spalla perché si pieghi al più di 85 gradi da come sta a terra."""
    aperto = np.arccos(np.clip(np.dot(unito(a0 - b0), unito(c0 - b0)), -1, 1))
    lento, minimo = (np.sqrt(l1 * l1 + l2 * l2 - 2 * l1 * l2 * np.cos(max(aperto - np.radians(x), 0.2))) for x in (50.0, 85.0))
    return np.where(d < lento, lento - (lento - minimo) * np.tanh((lento - d) / (lento - minimo)), d)


def gamba(A, T, piede, alza, s, a0, b0, c0, t0, corpo, segue, per_aria=0.5):
    """Una zampa a due ossa: dall'attacco `A` al punto a terra `T`. Piega sempre dalla sua parte; se la terra è troppo lontana si alza il tallone quanto
    basta (mai a chi va col corpo per più di `per_aria`). Rende caviglia, ginocchio, rotazione del piede, normale del piano (e quella di riposo), metri che mancano."""
    f = len(A)
    l1, l2 = np.linalg.norm(b0 - a0), np.linalg.norm(c0 - b0)
    tutto = (l1 + l2) * 0.997
    for k in range(f):
        for _ in range(60):
            C = T[k] - piede[k] @ giro(0, alza[k]) @ (t0 - c0)
            if np.linalg.norm(C - A[k]) <= tutto or s[k, 0] > per_aria or alza[k] > 75:
                break
            alza[k] += 1.5
    Rp = piede @ giro(0, alza)
    C = T - np.einsum('fab,b->fa', Rp, t0 - c0)
    d = np.linalg.norm(C - A, axis=1)
    manca = np.maximum(0, d - tutto)
    verso = unito(C - A)
    d = np.clip(d, abs(l1 - l2) * 1.02 + 1e-4, tutto)
    d = d + (tenuta(d, l1, l2, a0, b0, c0) - d) * s[:, 0] * np.clip((C[:, 1] - c0[1]) / (0.6 * l1), 0, 1)      # (vicino a terra no: la spingerebbe sotto)
    C = A + verso * d[:, None]
    n0 = unito(np.cross(c0 - a0, b0 - a0))
    guida = fra_due(np.repeat(np.eye(3)[None], f, 0), corpo, segue + (1 - segue) * s[:, 0])
    n = np.einsum('fab,b->fa', guida, n0)
    n = unito(n - verso * np.sum(n * verso, 1, keepdims=True))
    cosa = np.clip((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d), -1, 1)
    B = A + verso * (l1 * cosa)[:, None] + np.cross(n, verso) * (l1 * np.sqrt(1 - cosa ** 2))[:, None]
    return C, B, Rp, n, n0, manca


# ------------------------------------------------------------------ i quadrupedi
SCARTO = 1e-4          # un decimo di millimetro: una traccia ferma dov'è l'osso a riposo Godot la butta, e chi smette di correre resterebbe con la spalla spostata
ZAMPE = {'as': ('leg_fL_up', 'leg_fL_low', 'paw_fL', 'chest'), 'ad': ('leg_fR_up', 'leg_fR_low', 'paw_fR', 'chest'),
         'ps': ('leg_bL_up', 'leg_bL_low', 'paw_bL', 'hips'), 'pd': ('leg_bR_up', 'leg_bR_low', 'paw_bR', 'hips')}


class Quadrupede:
    """Muove le 19 ossa di animali.glb e mostri.glb dai comandi delle pose."""
    largo = 3.9                        # la casella del foglio, in altezze di spalla
    quali = {**CORPO, 'coda': NULLA[:2], 'coda2': NULLA[:2], **zampe('as', 'ad', 'ps', 'pd')}

    def __init__(self, sk, fermo, scarto=0.0):
        self.sk = sk; self.scarto = scarto
        sk.parti_da(fermo)
        for osso in ('leg_fL_up', 'leg_fR_up') if scarto else ():                      # (la spalla a riposo, che lo scarto ci sia già o no)
            sk.base_t[sk.indice[osso]] = sk.t0[sk.indice[osso]]
        self.orecchie = [o for o in ('ear_L', 'ear_R') if o in sk.indice]               # chi le ha: qui stanno ferme sulla testa, le muove poi orecchie.py
        for osso in self.orecchie:
            sk.base_r[sk.indice[osso]] = sk.r0[sk.indice[osso]]
        g = sk.globali(sk.base_t[None], sk.base_r[None], sk.base_s[None])[0]
        self.P, self.R = g[:, :3, 3], g[:, :3, :3]
        self.i = sk.indice
        self.H = float(self.P[self.i['leg_fL_up']][1])
        v, tri, capi = sk.pelle_mossa(g[None]); v = v[0]
        self.suolo = float(v[:, 1].min()); self.regge, self.affonda = sk.che_regge()
        self.dita, self.punte = {}, {}
        for z, (_, _, c, _) in ZAMPE.items():                    # il punto della zampa che sta a terra, e la punta delle dita
            p = v[capi == self.i[c]]
            bassi = p[p[:, 1] < p[:, 1].min() + 0.03 * self.H]
            self.dita[z] = np.array([self.P[self.i[c]][0], p[:, 1].min(), bassi[:, 2].mean() + 0.02])
            self.punte[c] = np.array([p[:, 0].mean(), p[:, 1].min() + 0.03, p[:, 2].max()])
        t = v[capi == self.i['head']]
        davanti = t[t[:, 2] > t[:, 2].max() - 0.05 * self.H]
        self.punte['head'] = np.array([0, davanti[:, 1].mean(), t[:, 2].max()])

    def punta(self, osso):
        """Dove morde o colpisce, nello spazio dell'osso."""
        i = self.i[osso]
        return self.R[i].T @ (self.punte[osso] - self.P[i])

    def tronco(self, c):
        """Dai comandi del corpo alle ossa senza le zampe: quanto è girato ognuno rispetto alla posa di partenza, e dove sta."""
        P, i = self.P, self.i
        D, Q = {'hips': rotazione(c['bacino_r'])}, {'hips': P[i['hips']] + c['bacino'] * self.H}

        def attacca(figlio, padre, giri):
            D[figlio] = D[padre] @ giri
            Q[figlio] = Q[padre] + np.einsum('fab,b->fa', D[padre], P[i[figlio]] - P[i[padre]])
        for figlio, padre, com in (('spine', 'hips', 'dorso'), ('chest', 'spine', 'petto'), ('neck', 'chest', 'collo'), ('head', 'neck', 'testa')):
            attacca(figlio, padre, rotazione(c[com]))
        if 'jaw' in i:                                                                 # la mandibola gira sulla sua cerniera, sotto le orecchie
            attacca('jaw', 'head', giro(0, c['fauci']))
        for o in self.orecchie:
            attacca(o, 'head', np.eye(3)[None])
        for figlio, padre, com in (('tail1', 'hips', 'coda'), ('tail2', 'tail1', 'coda2')):
            attacca(figlio, padre, rotazione(np.stack([-c[com][:, 0], c[com][:, 1], np.zeros(len(c[com]))], 1)))
        return D, Q

    def muovi(self, c):
        """Comandi (serie) → (t, r, s) locali delle ossa, più di quanto scivolano le zampe piantate (metri)."""
        P, R, i, H = self.P, self.R, self.i, self.H
        f = len(c['bacino'])
        D, Q = self.tronco(c)
        self.scivola, self.tallone = {}, {}
        for z, (su, giu, zampa, padre) in ZAMPE.items():
            a0, b0, c0, t0 = P[i[su]], P[i[giu]], P[i[zampa]], self.dita[z]
            Dp = D[padre]
            A = Q[padre] + np.einsum('fab,fb->fa', Dp, a0 - P[i[padre]] + self.scapola(c, z))
            s = np.clip(c[z + '_s'], 0, 1)
            mano = t0 + c[z] * H                                                       # dove si vuole la zampa
            if 'andatura' not in c:                                                    # (passo e corsa misurano da sé dov'è il terreno)
                mano[:, 1] = np.where(s[:, 0] < 0.02, np.maximum(mano[:, 1], t0[1]), mano[:, 1])
            T = mano * (1 - s) + (Q[padre] + np.einsum('fab,fb->fa', Dp, mano - P[i[padre]])) * s
            piede = fra_due(np.repeat(np.eye(3)[None], f, 0), Dp, s[:, 0])
            alza = c[z + '_f'][:, 0].copy()
            C, B, Rp, n, n0, manca = gamba(A, T, piede, alza, s, a0, b0, c0, t0, Dp, 0.35, 0.02 if 'andatura' in c else 0.5)
            self.tallone[z] = alza - c[z + '_f'][:, 0]                                 # quanto si è dovuto alzare in più per arrivarci
            manca = manca * ((s[:, 0] < 0.02) & (c[z][:, 1] < 0.004))
            if manca.max() > 0.005:
                self.scivola[z] = (float(manca.max()), int(np.argmax(manca)))
            D[su] = terna(unito(B - A), n) @ terna(unito(b0 - a0), n0).T
            D[giu] = terna(unito(C - B), n) @ terna(unito(c0 - b0), n0).T
            Q[su], Q[giu], Q[zampa] = A, B, C
            D[zampa] = polso(D[giu], Rp, s[:, 0])
        sk = self.sk
        t = np.repeat(sk.base_t[None], f, 0); r = np.empty((f, len(sk.nodi), 4)); s = np.repeat(sk.base_s[None], f, 0)
        G = np.stack([D[n] @ R[i[n]] for n in sk.nomi], 1)
        for k, p in enumerate(sk.padri):
            r[:, k] = mat_q(G[:, k] if p < 0 else np.swapaxes(G[:, p], -1, -2) @ G[:, k])
            t[:, k] = Q[sk.nomi[k]] if p < 0 else t[:, k]
        for z in ('as', 'ad'):
            k = i[ZAMPE[z][0]]; t[:, k] += self.scapola(c, z) @ R[sk.padri[k]] + self.scarto
        return t, r, s

    def scapola(self, c, z):
        """Quanto la spalla è scivolata sul torace (metri): `as_o`, `ad_o`, (su, avanti). La muovono solo passo e corsa (andature.py)."""
        o = c.get(z + '_o')
        return np.zeros((len(c['bacino']), 3)) if o is None else np.concatenate([np.zeros((len(o), 1)), o], 1) * self.H


# ------------------------------------------------------------------ le creature importate
class Creatura:
    """Muove le 24 ossa delle creature importate (golem, yeti, mannaro, servo). Oltre al corpo e ai piedi (ps, pd come i quadrupedi) ha
        bs bd (il braccio dalla spalla al gomito) · vs vd (l'avambraccio): dove puntano, (in fuori, in su, avanti) rispetto al busto · ms md (gradi: polso su)
    «Muso in su» per loro vuol dire piegarsi indietro. Le lunghezze sono in altezze del bacino."""
    largo = 2.7

    def __init__(self, sk, fermo='fermo'):
        self.sk = sk
        sk.parti_da(fermo)
        g = sk.sopra @ sk.globali(sk.base_t[None], sk.base_r[None], sk.base_s[None])[0]
        self.P = g[:, :3, 3]
        self.R = np.stack([unito(m[:3, :3].T).T for m in g])
        self.i = i = sk.indice
        self.H = float(self.P[i['Hips']][1])
        v, tri, capi = sk.pelle_mossa(sk.globali(sk.base_t[None], sk.base_r[None], sk.base_s[None])); v = v[0]
        self.suolo = float(v[:, 1].min()); self.regge, self.affonda = sk.che_regge()
        self.punte = {}
        for m in ('LeftHand', 'RightHand'):                        # la mano: il centro delle dita
            p = v[capi == i[m]]
            verso = unito(self.P[i[m]] - self.P[i[m.replace('Hand', 'ForeArm')]])
            lungo = (p - self.P[i[m]]) @ verso
            self.punte[m] = p[lungo > np.quantile(lungo, 0.7)].mean(0)
        t = v[capi == i['Head']]
        self.punte['Head'] = t[t[:, 2] > np.quantile(t[:, 2], 0.95)].mean(0)
        self.quali = {**CORPO, **zampe('ps', 'pd'), 'ms': (0.0,), 'md': (0.0,)}
        for lato, segno, l in (('Left', 1, 's'), ('Right', -1, 'd')):
            for a, b, nome in (('Arm', 'ForeArm', 'b'), ('ForeArm', 'Hand', 'v')):
                d = unito(self.P[i[lato + b]] - self.P[i[lato + a]])
                self.quali[nome + l] = (d[0] * segno, d[1], d[2])

    def punta(self, osso):
        i = self.i[osso]
        return self.R[i].T @ (self.punte[osso] - self.P[i]) / self.sk.sopra[0, 0]

    def muovi(self, c):
        P, R, i, H = self.P, self.R, self.i, self.H
        f = len(c['bacino'])
        uno = np.repeat(np.eye(3)[None], f, 0)
        D, Q = {}, {}
        D['Hips'] = rotazione(c['bacino_r']); Q['Hips'] = P[i['Hips']] + c['bacino'] * H

        def attacca(figlio, padre, giri=None):
            D[figlio] = D[padre] if giri is None else D[padre] @ giri
            Q[figlio] = Q[padre] + np.einsum('fab,b->fa', D[padre], P[i[figlio]] - P[i[padre]])
        attacca('Spine02', 'Hips', rotazione(c['dorso'] * 0.5)); attacca('Spine01', 'Spine02', rotazione(c['dorso'] * 0.5))
        attacca('Spine', 'Spine01', rotazione(c['petto']))
        attacca('neck', 'Spine', rotazione(c['collo'])); attacca('Head', 'neck', rotazione(c['testa']))
        attacca('head_end', 'Head'); attacca('headfront', 'Head')

        for lato, segno, l in (('Left', 1, 's'), ('Right', -1, 'd')):
            sp, br, av, ma = lato + 'Shoulder', lato + 'Arm', lato + 'ForeArm', lato + 'Hand'
            busto = D['Spine']
            verso = lambda k: unito(c[k + l] * np.array([segno, 1, 1]))
            b0, v0 = unito(P[i[av]] - P[i[br]]), unito(P[i[ma]] - P[i[av]])
            # il braccio va alla sua direzione passando da un punto comodo davanti alla spalla: girando per la via più corta, col braccio dritto in alto
            # (l'opposto di quando pende) basta un grado perché la mano si rivolti di colpo
            davanti = np.repeat(unito(np.array([0.45 * segno, -0.15, 0.88]))[None], f, 0)
            riposo = np.repeat(b0[None], f, 0)
            uno_, due_ = dondola(riposo, davanti), dondola(davanti, verso('b'))
            attacca(sp, 'Spine')
            D[sp] = busto @ fra_due(uno, due_, np.full(f, 0.24)) @ fra_due(uno, uno_, np.full(f, 0.24))      # la spalla accompagna il braccio
            Q[br] = Q[sp] + np.einsum('fab,b->fa', D[sp], P[i[br]] - P[i[sp]]); D[br] = busto @ due_ @ uno_
            Q[av] = Q[br] + np.einsum('fab,b->fa', D[br], P[i[av]] - P[i[br]])
            D[av] = busto @ dondola(np.einsum('fab,b->fa', due_ @ uno_, v0), verso('v')) @ due_ @ uno_
            Q[ma] = Q[av] + np.einsum('fab,b->fa', D[av], P[i[ma]] - P[i[av]]); D[ma] = D[av] @ giro(0, -c['m' + l][:, 0])
        self.scivola = {}
        for lato, z in (('Left', 'ps'), ('Right', 'pd')):
            su, giu, pie, dita = lato + 'UpLeg', lato + 'Leg', lato + 'Foot', lato + 'ToeBase'
            a0, b0, c0, t0 = (P[i[x]] for x in (su, giu, pie, dita))
            A = Q['Hips'] + np.einsum('fab,b->fa', D['Hips'], a0 - P[i['Hips']])
            s = np.clip(c[z + '_s'], 0, 1)
            dove = t0 + c[z] * H
            T = dove * (1 - s) + (Q['Hips'] + np.einsum('fab,fb->fa', D['Hips'], dove - P[i['Hips']])) * s
            piede = fra_due(uno, D['Hips'], s[:, 0])
            alza = c[z + '_f'][:, 0].copy()
            C, B, Rp, n, n0, manca = gamba(A, T, piede, alza, s, a0, b0, c0, t0, D['Hips'], 0.35)
            piantata = (s[:, 0] < 0.02) & (c[z][:, 1] < 0.004)
            if (manca * piantata).max() > 0.005:
                self.scivola[z] = (float((manca * piantata).max()), int(np.argmax(manca * piantata)))
            Q[su], Q[giu], Q[pie] = A, B, C
            D[su] = terna(unito(B - A), n) @ terna(unito(b0 - a0), n0).T
            D[giu] = terna(unito(C - B), n) @ terna(unito(c0 - b0), n0).T
            D[pie] = Rp
            Q[dita] = C + np.einsum('fab,b->fa', Rp, t0 - c0)
            D[dita] = fra_due(Rp, piede, np.full(f, 0.8) * (1 - s[:, 0]))            # le dita restano piatte quando si alza il tallone
        sk = self.sk
        t = np.repeat(sk.base_t[None], f, 0); r = np.empty((f, len(sk.nodi), 4)); sc = np.repeat(sk.base_s[None], f, 0)
        G = np.stack([D[n] @ R[i[n]] for n in sk.nomi], 1)
        giu_su = np.linalg.inv(sk.sopra)
        for k, p in enumerate(sk.padri):
            r[:, k] = mat_q(np.linalg.inv(unito(sk.sopra[:3, :3].T).T) @ G[:, k] if p < 0 else np.swapaxes(G[:, p], -1, -2) @ G[:, k])
            if p < 0:
                t[:, k] = (giu_su[:3, :3] @ Q[sk.nomi[k]].T).T + giu_su[:3, 3]
        return t, r, sc


# ------------------------------------------------------------------ misura
def a_segno(punto, tempi, carica, colpo):
    """Quando arriva il colpo. Lo scatto è la strada dal punto più raccolto (attorno a `carica`) a dove si vuole colpire (`colpo`): arriva a segno
    nell'istante in cui ne ha fatti i nove decimi, cioè quando la bocca o la zampa è quasi tutta avanti e corre ancora. Rende (istante, m/s allora)."""
    da, a = (int(np.argmin(np.abs(tempi - x))) for x in (carica, colpo))
    fin = min(len(tempi) - 1, a + int(round(0.10 / (tempi[1] - tempi[0]))))
    verso = unito(punto[a] - punto[da])
    fatta = (punto[da:fin + 1] - punto[da]) @ verso
    k = da + int(np.argmax(fatta >= 0.9 * fatta.max()))
    v = np.linalg.norm(np.gradient(punto, tempi, axis=0), axis=1)
    return float(tempi[k]), float(v[k])


# ------------------------------------------------------------------ i gesti
CODA_LENTA = {'coda': 0.05, 'coda2': 0.10, 'testa': 0.015}


def gesto(dura, colpisce, pose, ritardi=CODA_LENTA, resta=False, cade=None, tieni=None, fauci=None):
    """`resta`: finisce nell'ultima posa invece di tornare alla partenza. `cade`: [(da, 0), (tocca, 0), (rimbalzo, quanto), …]: da lì in poi l'altezza del corpo
    non è quella scritta ma quella a cui la pelle tocca terra, qualunque sia la mole della bestia. `tieni`: (da, a), il tratto dei lanci in cui la creatura
    trattiene il colpo: il gioco lo fa durare quanto la barra di quel lancio (bestia.gd). `fauci`: [(quando, gradi), …], quanto si apre la bocca (0 = come da
    fermo): una fila sua, perché scatta più svelta del corpo; la muove solo chi ha la mandibola (l'osso `jaw`, che mette effetti/belve.py)."""
    return {'dura': dura, 'colpisce': colpisce, 'pose': pose, 'ritardi': ritardi, 'resta': resta, 'cade': cade, 'tieni': tieni, 'fauci': fauci}


def varia(g, dura=None, forza=1.0, **altro):
    """Lo stesso gesto più lento o più svelto, più ampio o più raccolto. `altro`: comandi da moltiplicare a parte (collo=1.3)."""
    k = (dura or g['dura']) / g['dura']
    pose = []
    for p in g['pose']:
        d = {}
        for n, v in p[1].items():
            m = 1.0 if n.endswith('_s') or n in BRACCIA else forza * altro.get(n, 1.0)
            d[n] = tuple(x * m for x in v) if isinstance(v, tuple) else v * m
        pose.append((round(p[0] * k, 4), d) + tuple(p[2:]))
    return {**g, 'dura': pose[-1][0], 'pose': pose, 'cade': [(t * k, y) for t, y in g['cade']] if g['cade'] else None,
            'tieni': tuple(t * k for t in g['tieni']) if g['tieni'] else None, 'fauci': [(t * k, x) for t, x in g['fauci']] if g['fauci'] else None}


def specchia(g):
    """Lo stesso gesto fatto dall'altra parte."""
    lati = {'as': 'ad', 'ad': 'as', 'ps': 'pd', 'pd': 'ps', 'bs': 'bd', 'bd': 'bs', 'vs': 'vd', 'vd': 'vs', 'ms': 'md', 'md': 'ms'}
    pose = []
    for p in g['pose']:
        d = {}
        for n, v in p[1].items():
            n = lati.get(n[:2], n[:2]) + n[2:]
            if isinstance(v, tuple) and n not in BRACCIA:
                v = (v[0], -v[1]) + tuple(-x for x in v[2:]) if n.endswith('_r') or n in ('dorso', 'petto', 'collo', 'testa', 'coda', 'coda2') else (-v[0],) + v[1:]
            d[n] = v
        pose.append((p[0], d) + tuple(p[2:]))
    c = g['colpisce']
    if c:
        c = {'paw_fL': 'paw_fR', 'paw_fR': 'paw_fL', 'LeftHand': 'RightHand', 'RightHand': 'LeftHand'}.get(c, c)
    return {**g, 'colpisce': c, 'pose': pose}


def ritocca(g, da, **comandi):
    """Lo stesso gesto con questi comandi al posto dei suoi, nelle pose dall'istante `da` in poi."""
    return {**g, 'pose': [(p[0], {**p[1], **comandi}) + tuple(p[2:]) if p[0] >= da else p for p in g['pose']]}


def aggiusta(g, *cambi):
    """Lo stesso gesto con qualche comando in più, o diverso, in certe pose: (istante, {comandi}), …"""
    nuovi = dict(cambi); assert set(nuovi) <= {p[0] for p in g['pose']}, 'pose che non ci sono'
    return {**g, 'pose': [(p[0], {**p[1], **nuovi.get(p[0], {})}) + tuple(p[2:]) for p in g['pose']]}


BRACCIA = ('bs', 'bd', 'vs', 'vd')
GESTI = {}
# La bocca nelle azioni che vengono da Blender, a frazioni del ciclo: respira da fermo, ansima di passo e di corsa. Ci vuole in OGNI azione di chi ha la mandibola:
# il lettore di Godot un osso senza traccia non lo rimette a posto, e chi ha morso resterebbe a bocca aperta.
FAUCI = {'fermo': [(0, 0), (.32, 3.2), (.55, 3.5), (1, 0)], 'passo': [(0, 5), (.25, 8), (.5, 5), (.75, 8), (1, 5)], 'corsa': [(0, 14), (.25, 20), (.5, 14), (.75, 20), (1, 14)]}
FAUCI_DI = {f: {'passo': [(0, 2), (.25, 5), (.5, 2), (.75, 5), (1, 2)], 'corsa': [(0, 5), (.25, 9), (.5, 5), (.75, 9), (1, 5)]} for f in ('cinghiale', 'cinghiale_ferro')}      # non ansima: carica a denti stretti

# --- lupi, segugi, volpi -------------------------------------------------------------------------------------------------------------------
# Il lupo si schiaccia, porta le spalle indietro, e si butta a mordere: le zampe davanti saltano in avanti, strattona, e torna un passo alla volta.
GESTI['lupo:attacco'] = gesto(1.1, 'head', [
    (0.00, {}),
    (0.12, {'bacino': (0, -.07, -.08), 'collo': (8, 0, 0), 'testa': (-4, 0, 0)}),
    (0.33, {'bacino': (0, -.21, -.25), 'bacino_r': (-6, 0, 0), 'dorso': (-6, 0, 0), 'petto': (4, 0, 0), 'collo': (26, 0, 0), 'testa': (-14, 0, 0), 'coda': (26, 0), 'coda2': (8, 0), 'as': (0, 0, 0), 'ad': (0, 0, 0)}),
    (0.44, {'bacino': (0, .04, .38), 'bacino_r': (12, 0, 0), 'dorso': (6, 0, 0), 'petto': (-3, 0, 0), 'collo': (-22, 0, 0), 'testa': (2, 0, 0), 'coda': (-14, 0), 'coda2': (-12, 0),
            'as': (0, .34, .66), 'as_f': 10, 'ad': (0, .24, .56), 'ad_f': 20}, 0.8),
    (0.53, {'bacino': (0, -.08, .40), 'bacino_r': (-4, 0, 0), 'dorso': (-4, 0, 0), 'petto': (-3, 0, 0), 'collo': (-18, 6, 6), 'testa': (-4, 9, 18), 'as': (0, 0, .56), 'as_f': 0, 'ad': (0, 0, .46), 'ad_f': 0}),
    (0.63, {'bacino': (0, -.13, .28), 'bacino_r': (-6, 0, 0), 'collo': (-2, -7, -6), 'testa': (-6, -10, -18), 'coda': (12, 0), 'coda2': (6, 0), 'as': (0, 0, .56)}),
    (0.74, {'bacino': (0, -.10, .16), 'bacino_r': (-4, 0, 0), 'dorso': (-1, 0, 0), 'petto': (0, 0, 0), 'collo': (6, 0, 0), 'testa': (-3, 0, 0), 'as': (0, .12, .30), 'as_f': 25, 'ad': (0, 0, .46)}),
    (0.84, {'bacino': (0, -.06, .06), 'as': (0, 0, 0), 'as_f': 0, 'ad': (0, .11, .24), 'ad_f': 25}),
    (0.95, {'bacino': (0, -.01, .01), 'ad': (0, 0, 0), 'ad_f': 0}),
    (1.10, {}),
], fauci=[(0, 0), (.14, 6), (.33, 31), (.385, 37), (.445, 2), (.63, 3), (.76, 11), (.92, 5), (1.10, 0)])

# La zampata: si alza davanti, apre la zampa destra accanto al muso e la cala di traverso, col busto che gira dentro.
GESTI['lupo:attacco_2'] = gesto(1.1, 'paw_fR', [
    (0.00, {}),
    (0.12, {'bacino': (.03, -.06, -.07), 'collo': (6, 0, 0)}),
    (0.33, {'bacino': (.05, -.10, -.18), 'bacino_r': (22, -9, -7), 'dorso': (8, -8, -4), 'petto': (4, -7, 0), 'collo': (2, 9, 0), 'testa': (-28, 8, 0), 'coda': (12, 14), 'coda2': (8, 10),
            'ad': (-.22, .70, .38), 'ad_f': 30, 'ad_s': 1, 'as': (0, .20, .10), 'as_f': 45, 'as_s': 1}),
    (0.44, {'bacino': (.03, -.02, .20), 'bacino_r': (6, 10, 6), 'dorso': (-3, 10, 5), 'petto': (-6, 8, 3), 'collo': (-6, -9, 0), 'testa': (4, -8, 0), 'coda': (0, -12), 'coda2': (0, -12),
            'ad': (.22, .30, .76), 'ad_f': -15, 'ad_s': .3, 'as': (0, .10, .12), 'as_f': 20, 'as_s': .3}, 0.8),
    (0.52, {'bacino': (.03, -.14, .24), 'bacino_r': (-5, 9, 5), 'dorso': (-5, 7, 2), 'petto': (-6, 6, 2), 'collo': (-8, -10, 0), 'testa': (6, -8, 0), 'ad': (.26, 0, .48), 'ad_f': 0, 'ad_s': 0, 'as': (0, 0, .12), 'as_f': 0, 'as_s': 0}),
    (0.69, {'bacino': (.02, -.11, .14), 'bacino_r': (-3, 3, 2), 'dorso': (-1, 2, 0), 'petto': (0, 2, 0), 'collo': (2, -3, 0), 'testa': (-2, 0, 0), 'ad': (.26, 0, .48), 'coda': (4, 0), 'coda2': (4, 0)}),
    (0.81, {'bacino': (.02, -.06, .05), 'ad': (.12, .14, .22), 'ad_f': 25, 'as': (0, 0, .12)}),
    (0.92, {'bacino': (0, -.02, 0), 'ad': (0, 0, 0), 'ad_f': 0, 'as': (0, .07, .05), 'as_f': 15}),
    (1.01, {'bacino': (0, 0, 0), 'as': (0, 0, 0), 'as_f': 0}),
    (1.10, {}),
], fauci=[(0, 0), (.14, 5), (.33, 20), (.46, 29), (.62, 24), (.82, 9), (1.10, 0)])
GESTI['lupo_capo:attacco'] = varia(GESTI['lupo:attacco'], 1.15, 1.0, testa=1.15)
GESTI['lupo_capo:attacco_2'] = varia(GESTI['lupo:attacco_2'], 1.15, 1.05)
GESTI['sciacallo:attacco'] = varia(GESTI['lupo:attacco'], 1.0, .95)

# La volpe salta: si siede sulle zampe di dietro, scatta in alto e ricade di muso e di zampe, poi balza indietro.
GESTI['sciacallo:attacco_2'] = gesto(1.15, 'head', [
    (0.00, {}),
    (0.25, {'bacino': (0, -.26, -.22), 'bacino_r': (7, 0, 0), 'dorso': (-6, 0, 0), 'petto': (-6, 0, 0), 'collo': (14, 0, 0), 'testa': (-12, 0, 0), 'coda': (-6, 0), 'coda2': (10, 0),
            'as': (0, 0, 0), 'ad': (0, 0, 0), 'ps': (0, 0, 0), 'pd': (0, 0, 0), 'ps_s': 0, 'pd_s': 0, 'as_s': 0, 'ad_s': 0}),
    (0.37, {'bacino': (0, .46, .16), 'bacino_r': (14, 0, 0), 'dorso': (-2, 0, 0), 'petto': (-6, 0, 0), 'collo': (-4, 0, 0), 'testa': (-26, 0, 0), 'coda': (24, 0), 'coda2': (18, 0),
            'as': (0, .30, .02), 'as_f': 60, 'as_s': 1, 'ad': (0, .36, .08), 'ad_f': 65, 'ad_s': 1, 'ps': (0, .02, -.34), 'ps_f': 45, 'ps_s': 1, 'pd': (0, .06, -.42), 'pd_f': 50, 'pd_s': 1}),
    (0.47, {'bacino': (0, .20, .44), 'bacino_r': (-14, 0, 0), 'dorso': (-8, 0, 0), 'petto': (-6, 0, 0), 'collo': (-18, 0, 0), 'testa': (14, 0, 0), 'coda': (34, 0), 'coda2': (14, 0),
            'as': (0, .10, .58), 'as_f': 10, 'as_s': .2, 'ad': (0, .14, .52), 'ad_f': 15, 'ad_s': .2, 'ps': (0, .08, -.10), 'ps_f': 30, 'ps_s': .8, 'pd': (0, .12, -.16), 'pd_f': 35, 'pd_s': .8}, 0.6),
    (0.56, {'bacino': (0, -.12, .44), 'bacino_r': (-9, 0, 0), 'dorso': (-8, 0, 0), 'petto': (-4, 0, 0), 'collo': (-14, 0, 0), 'testa': (0, 0, 12), 'coda': (10, 0), 'coda2': (-6, 0),
            'as': (0, 0, .52), 'as_f': 0, 'as_s': 0, 'ad': (0, 0, .46), 'ad_f': 0, 'ad_s': 0, 'ps': (0, 0, .30), 'ps_f': 0, 'ps_s': 0, 'pd': (0, 0, .24), 'pd_f': 0, 'pd_s': 0}),
    (0.72, {'bacino': (0, -.20, .30), 'bacino_r': (-3, 0, 0), 'dorso': (-4, 0, 0), 'petto': (0, 0, 0), 'collo': (4, 0, 0), 'testa': (-4, 0, 0), 'coda': (4, 0), 'coda2': (8, 0),
            'as': (0, 0, .52), 'ad': (0, 0, .46), 'ps': (0, 0, .30), 'pd': (0, 0, .24)}),
    (0.85, {'bacino': (0, .06, .12), 'bacino_r': (4, 0, 0), 'as': (0, .16, .22), 'as_f': 30, 'ad': (0, .20, .18), 'ad_f': 30, 'ps': (0, .10, .14), 'ps_f': 20, 'pd': (0, .13, .10), 'pd_f': 20}),
    (0.97, {'bacino': (0, -.10, -.02), 'bacino_r': (-2, 0, 0), 'dorso': (0, 0, 0), 'as': (0, 0, 0), 'as_f': 0, 'ad': (0, 0, 0), 'ad_f': 0, 'ps': (0, 0, 0), 'ps_f': 0, 'pd': (0, 0, 0), 'pd_f': 0}),
    (1.15, {}),
], fauci=[(0, 0), (.25, 9), (.40, 33), (.45, 37), (.51, 2), (.72, 4), (.88, 11), (1.15, 0)])

# --- sobbalzi e morti dei quadrupedi ----------------------------------------------------------------------------------------------------------
# Il sobbalzo: la testa scatta via, le spalle incassano sulle zampe piantate, e in mezzo secondo è di nuovo su.
SOBBALZO = gesto(0.45, None, [
    (0.00, {}),
    (0.10, {'bacino': (.05, -.12, -.10), 'bacino_r': (1, -3, 4), 'dorso': (0, -5, 3), 'petto': (3, -6, 3), 'collo': (17, -12, 6), 'testa': (6, -10, 12), 'coda': (-14, 8), 'coda2': (-10, 6)}),
    (0.19, {'bacino': (.03, -.12, -.06), 'bacino_r': (-3, -2, 2), 'dorso': (-2, -3, 1), 'petto': (0, -3, 1), 'collo': (2, -7, 3), 'testa': (-8, -6, 6)}),
    (0.45, {}),
], ritardi={'coda': 0.03, 'coda2': 0.06}, fauci=[(0, 0), (.09, 24), (.20, 15), (.45, 0)])

# La morte: il colpo la fa alzare di testa, le zampe davanti cedono, il corpo si piega su un fianco, cade, rimbalza appena; la testa e la coda
# arrivano ultime.
MORTE = gesto(1.5, None, [
    (0.00, {}),
    (0.13, {'bacino': (0, -.08, -.08), 'bacino_r': (3, 0, 0), 'collo': (20, -6, 0), 'testa': (10, -6, 0), 'coda': (-10, 0), 'as': (0, 0, 0), 'ad': (0, 0, 0), 'ps': (0, 0, 0), 'pd': (0, 0, 0), 'as_s': 0, 'ad_s': 0, 'ps_s': 0, 'pd_s': 0}),
    (0.42, {'bacino': (-.03, -.18, .03), 'bacino_r': (-13, 2, 8), 'dorso': (-4, 0, 3), 'petto': (-3, 0, 3), 'collo': (-8, 4, 4), 'testa': (-12, 6, 6), 'coda': (12, 0), 'coda2': (10, 0),
            'as': (0, 0, 0), 'ad': (0, 0, 0), 'ps': (0, 0, 0), 'pd': (0, 0, 0), 'as_s': 0, 'ad_s': 0, 'ps_s': 0, 'pd_s': 0}),
    (0.66, {'bacino': (-.14, -.46, .04), 'bacino_r': (-5, 4, 46), 'dorso': (-2, 0, 6), 'collo': (6, 4, -16), 'testa': (-4, 0, -12), 'coda': (8, 6), 'as_s': .6, 'ad_s': .7, 'ps_s': .6, 'pd_s': .7}),
    (0.80, {'bacino': (-.26, -.58, .04), 'bacino_r': (0, 5, 86), 'dorso': (0, 2, 3), 'petto': (0, 3, 2), 'collo': (4, 10, -10), 'testa': (0, 8, -8), 'coda': (-6, -6), 'coda2': (0, -6),
            'as': (-.10, .22, .20), 'as_f': 45, 'as_s': 1, 'ad': (.03, .14, .28), 'ad_f': 40, 'ad_s': 1, 'ps': (-.10, .16, .10), 'ps_f': 30, 'ps_s': 1, 'pd': (.03, .10, .18), 'pd_f': 25, 'pd_s': 1}),
    (0.90, {'bacino': (-.27, -.545, .04), 'bacino_r': (0, 5, 80), 'collo': (0, -4, 2), 'testa': (-4, -6, 2), 'as': (-.02, .28, .16), 'ps': (-.02, .22, .08)}),
    (1.02, {'bacino': (-.27, -.58, .04), 'bacino_r': (0, 5, 86), 'collo': (-4, -9, 4), 'testa': (-8, -8, 4), 'coda': (-10, 26), 'coda2': (-6, -9)}),
    (1.50, {'bacino': (-.27, -.59, .04), 'bacino_r': (0, 5, 87), 'dorso': (-2, 0, 2), 'petto': (-2, -2, 2), 'collo': (-8, -9, 4), 'testa': (-10, -8, 4), 'coda': (-12, 26), 'coda2': (-8, -9),
            'as': (-.12, .10, .14), 'as_f': 55, 'ad': (.02, .08, .24), 'ad_f': 50, 'ps': (-.12, .08, .04), 'ps_f': 40, 'pd': (.02, .06, .12), 'pd_f': 35}),
], ritardi={}, resta=True, cade=[(0.25, 0), (0.80, 0), (0.90, .05), (1.02, 0), (1.5, 0)], fauci=[(0, 0), (.14, 28), (.42, 12), (.70, 22), (.82, 13), (.92, 21), (1.06, 15), (1.5, 18)])
for _s in ('lupo', 'lupo_capo', 'sciacallo'):
    GESTI[_s + ':colpito'] = SOBBALZO
    GESTI[_s + ':morte'] = MORTE

# --- cinghiali --------------------------------------------------------------------------------------------------------------------------------
# Abbassa il muso, raspa una volta con lo zoccolo destro, e parte: le zanne entrano dal basso e strappano verso l'alto.
GESTI['cinghiale:attacco'] = gesto(1.2, 'head', [
    (0.00, {}),
    (0.13, {'bacino': (.02, -.05, -.08), 'collo': (-8, 0, 0), 'testa': (-6, 0, 0), 'ad': (0, .13, .16), 'ad_f': 10}),
    (0.24, {'bacino': (.03, -.08, -.14), 'collo': (-14, 0, 0), 'testa': (-10, 0, 0), 'ad': (0, .01, -.16), 'ad_f': 40}),
    (0.36, {'bacino': (0, -.15, -.24), 'bacino_r': (-5, 0, 0), 'dorso': (-4, 0, 0), 'petto': (-3, 0, 0), 'collo': (-17, 0, 0), 'testa': (-15, 0, 0), 'coda': (30, 0), 'as': (0, 0, 0), 'ad': (0, 0, 0), 'ad_f': 0}),
    (0.47, {'bacino': (0, -.02, .34), 'bacino_r': (7, 0, 0), 'dorso': (6, 0, 0), 'petto': (6, 0, 0), 'collo': (15, 4, 0), 'testa': (20, 4, 8), 'coda': (-20, 0),
            'as': (0, .16, .52), 'as_f': 25, 'ad': (0, .10, .42), 'ad_f': 25}, 0.8),
    (0.56, {'bacino': (0, -.06, .36), 'bacino_r': (1, 0, 0), 'dorso': (4, 0, 0), 'petto': (4, 0, 0), 'collo': (13, -6, 0), 'testa': (12, -8, -12), 'as': (0, 0, .46), 'as_f': 0, 'ad': (0, 0, .36), 'ad_f': 0}),
    (0.68, {'bacino': (0, -.12, .26), 'bacino_r': (-4, 0, 0), 'dorso': (-2, 0, 0), 'petto': (0, 0, 0), 'collo': (-2, 3, 0), 'testa': (-4, 4, 6), 'as': (0, 0, .46), 'ad': (0, 0, .36), 'coda': (10, 0)}),
    (0.80, {'bacino': (0, -.08, .14), 'bacino_r': (-2, 0, 0), 'collo': (-4, 0, 0), 'testa': (-3, 0, 0), 'as': (0, .09, .24), 'as_f': 30, 'ad': (0, 0, .36)}),
    (0.90, {'bacino': (0, -.05, .06), 'as': (0, 0, 0), 'as_f': 0, 'ad': (0, .09, .18), 'ad_f': 30}),
    (1.02, {'bacino': (0, -.01, 0), 'ad': (0, 0, 0), 'ad_f': 0}),
    (1.20, {}),
], ritardi={'coda': 0.05, 'coda2': 0.08}, fauci=[(0, 0), (.14, 4), (.32, 13), (.44, 3), (.54, 21), (.68, 16), (.86, 6), (1.20, 0)])      # chi incorna strilla dopo il colpo

# La testata di fianco: gira il muso tutto a sinistra, si pianta, e la tira a destra con le spalle dietro.
GESTI['cinghiale:attacco_2'] = gesto(1.1, 'head', [
    (0.00, {}),
    (0.14, {'bacino': (.03, -.05, -.06), 'collo': (-6, 10, 0), 'testa': (-4, 5, 0)}),
    (0.34, {'bacino': (.08, -.12, -.16), 'bacino_r': (-3, 6, -4), 'dorso': (-3, 8, -4), 'petto': (-3, 10, -3), 'collo': (-14, 22, -8), 'testa': (-10, 14, -10), 'coda': (20, -14), 'as': (0, 0, 0), 'ad': (0, 0, 0)}),
    (0.45, {'bacino': (-.04, -.12, .18), 'bacino_r': (0, -8, 3), 'dorso': (1, -9, 3), 'petto': (3, -10, 3), 'collo': (6, -24, 10), 'testa': (12, -14, 14), 'coda': (-6, 16),
            'ad': (-.18, .12, .30), 'ad_f': 25, 'as': (0, 0, 0)}, 0.8),
    (0.54, {'bacino': (-.05, -.10, .18), 'bacino_r': (-2, -7, 3), 'dorso': (0, -8, 3), 'petto': (1, -8, 3), 'collo': (0, -20, 6), 'testa': (4, -10, 8), 'ad': (-.20, 0, .26), 'ad_f': 0, 'as': (0, 0, 0)}),
    (0.72, {'bacino': (-.02, -.08, .08), 'bacino_r': (-1, -3, 1), 'dorso': (0, -3, 1), 'petto': (0, -2, 0), 'collo': (-4, -4, 0), 'testa': (-3, -2, 0), 'ad': (-.20, 0, .26), 'coda': (6, 0)}),
    (0.84, {'bacino': (0, -.04, .02), 'ad': (-.10, .10, .12), 'ad_f': 28}),
    (0.94, {'bacino': (0, -.01, 0), 'ad': (0, 0, 0), 'ad_f': 0}),
    (1.10, {}),
], ritardi={'coda': 0.05, 'coda2': 0.08}, fauci=[(0, 0), (.14, 4), (.32, 13), (.43, 3), (.53, 18), (.70, 12), (.88, 4), (1.10, 0)])
GESTI['cinghiale_ferro:attacco'] = varia(GESTI['cinghiale:attacco'], 1.2, 1.05)
GESTI['cinghiale_ferro:attacco_2'] = varia(GESTI['cinghiale:attacco_2'], 1.15, 1.05)
for _s in ('cinghiale', 'cinghiale_ferro'):
    GESTI[_s + ':colpito'] = varia(SOBBALZO, .45, .8)
    GESTI[_s + ':morte'] = MORTE

# --- orso -------------------------------------------------------------------------------------------------------------------------------------
# (un comando che una posa non dice va dritto dalla posa prima a quella dopo: chi poggia dice perciò anche `_f: 0` e `_s: 0`, sennò il tallone comincia ad alzarsi mentre
# la zampa regge ancora il peso, e con le zampe grosse e gli artigli lunghi di orso, tigre e leone le dita andavano cinque centimetri sotto terra)
# Si alza sulle zampe di dietro, apre la destra in alto e la cala con tutto il peso; atterra pesante e ci mette un attimo a rialzarsi.
GESTI['orso:attacco'] = gesto(1.2, 'paw_fR', [
    (0.00, {}),
    (0.12, {'bacino': (.02, -.07, -.05), 'bacino_r': (-3, 0, 0), 'collo': (-6, 0, 0), 'testa': (-2, 0, 0)}),
    (0.38, {'bacino': (.03, .02, -.10), 'bacino_r': (40, -9, -6), 'dorso': (10, -8, -4), 'petto': (6, -8, -2), 'collo': (-4, 8, 0), 'testa': (-40, 9, 0),
            'ad': (-.32, .92, .58), 'ad_f': 20, 'ad_s': 1, 'as': (.04, .34, .16), 'as_f': 45, 'as_s': 1}),
    (0.50, {'bacino': (.02, -.04, .22), 'bacino_r': (10, 9, 6), 'dorso': (0, 10, 5), 'petto': (-4, 9, 4), 'collo': (-6, -8, 0), 'testa': (0, -10, 0),
            'ad': (.24, .30, .86), 'ad_f': -15, 'ad_s': .3, 'as': (0, .14, .16), 'as_f': 20, 'as_s': .3}, 0.7),
    (0.59, {'bacino': (.02, -.19, .24), 'bacino_r': (-6, 8, 5), 'dorso': (-6, 7, 2), 'petto': (-6, 6, 2), 'collo': (-10, -8, 0), 'testa': (4, -8, 0), 'ad': (.26, 0, .52), 'ad_f': 0, 'ad_s': 0, 'as': (0, 0, .14), 'as_f': 0, 'as_s': 0}),
    (0.74, {'bacino': (.02, -.16, .18), 'bacino_r': (-5, 5, 3), 'dorso': (-3, 4, 0), 'petto': (-2, 3, 0), 'collo': (-2, -4, 0), 'testa': (-2, -3, 0), 'ad': (.26, 0, .52), 'ad_f': 0, 'as': (0, 0, .14)}),
    (0.88, {'bacino': (.02, -.08, .07), 'bacino_r': (-2, 2, 0), 'ad': (.12, .12, .24), 'ad_f': 25, 'as': (0, 0, .14), 'as_f': 0}),
    (0.99, {'bacino': (.01, -.03, .02), 'ad': (0, 0, 0), 'ad_f': 0, 'as': (0, .06, .07), 'as_f': 15}),
    (1.08, {'bacino': (0, -.01, 0), 'as': (0, 0, 0), 'as_f': 0}),
    (1.20, {}),
], ritardi={}, fauci=[(0, 0), (.12, 6), (.30, 27), (.40, 31), (.50, 21), (.60, 9), (.80, 4), (1.2, 0)])

# Il manrovescio: carica sulla destra, la zampa sinistra larga di fuori all'altezza delle spalle, e passa davanti al petto da parte a parte.
GESTI['orso:attacco_2'] = gesto(1.15, 'paw_fL', [
    (0.00, {}),
    (0.13, {'bacino': (-.04, -.07, -.05), 'bacino_r': (-2, 2, 2), 'collo': (-4, 3, 0)}),
    (0.36, {'bacino': (-.07, -.17, -.10), 'bacino_r': (-3, 10, 8), 'dorso': (-1, 10, 9), 'petto': (-1, 10, 7), 'collo': (6, -11, -7), 'testa': (-4, -13, -7),
            'as': (.62, .74, .34), 'as_f': 30, 'as_s': 1, 'ad': (0, 0, 0), 'ad_s': 0}),
    (0.47, {'bacino': (-.05, -.13, .18), 'bacino_r': (-1, -8, -3), 'dorso': (-2, -9, -3), 'petto': (-3, -11, -2), 'collo': (2, 11, 0), 'testa': (4, 11, 0),
            'as': (-.18, .46, .88), 'as_f': 0, 'as_s': .45, 'ad': (0, 0, 0)}, 0.8),
    (0.56, {'bacino': (-.03, -.20, .20), 'bacino_r': (-5, -7, -4), 'dorso': (-4, -7, -3), 'petto': (-5, -7, -2), 'collo': (-6, 10, 0), 'testa': (4, 9, 0), 'as': (-.26, 0, .50), 'as_f': 0, 'as_s': 0, 'ad': (0, 0, 0)}),
    (0.72, {'bacino': (-.02, -.14, .13), 'bacino_r': (-3, -5, -2), 'dorso': (-2, -4, 0), 'petto': (-1, -3, 0), 'collo': (0, 4, 0), 'testa': (-2, 3, 0), 'as': (-.26, 0, .50), 'as_f': 0}),
    (0.86, {'bacino': (-.01, -.06, .04), 'as': (-.12, .13, .22), 'as_f': 25}),
    (0.98, {'bacino': (0, -.02, 0), 'as': (0, 0, 0), 'as_f': 0}),
    (1.15, {}),
], ritardi={}, fauci=[(0, 0), (.14, 5), (.34, 15), (.47, 27), (.60, 21), (.80, 8), (1.15, 0)])

# Il lancio («Zampata Sismica»): dritto sulle zampe di dietro, ruggisce con le due zampe in alto, e le cala a terra insieme.
GESTI['orso:lancio'] = gesto(1.9, 'paw_fR', [
    (0.00, {}),
    (0.16, {'bacino': (0, -.12, -.06), 'bacino_r': (-6, 0, 0), 'dorso': (-4, 0, 0), 'collo': (-10, 0, 0), 'testa': (-4, 0, 0)}),
    (0.55, {'bacino': (0, .05, -.12), 'bacino_r': (56, 0, 0), 'dorso': (10, 0, 0), 'petto': (8, 0, 0), 'collo': (4, 0, 0), 'testa': (-28, 0, 0),
            'ad': (-.30, .86, .52), 'ad_f': 10, 'ad_s': 1, 'as': (.30, .86, .52), 'as_f': 10, 'as_s': 1}),
    (0.72, {'bacino': (.02, .03, -.13), 'bacino_r': (59, 2, 2), 'dorso': (12, 0, 0), 'petto': (9, 0, 0), 'collo': (10, 4, 0), 'testa': (-22, 7, 5)}),
    (0.88, {'bacino': (-.02, .04, -.13), 'bacino_r': (58, -2, -2), 'dorso': (12, 0, 0), 'collo': (9, -4, 0), 'testa': (-24, -7, -5)}),
    (1.04, {'bacino': (0, .06, -.14), 'bacino_r': (61, 0, 0), 'dorso': (13, 0, 0), 'petto': (10, 0, 0), 'collo': (12, 0, 0), 'testa': (-26, 0, 0),
            'ad': (-.32, .98, .52), 'ad_f': 5, 'ad_s': 1, 'as': (.32, .98, .52), 'as_f': 5, 'as_s': 1}),
    (1.17, {'bacino': (0, -.08, .20), 'bacino_r': (6, 0, 0), 'dorso': (-2, 0, 0), 'petto': (-6, 0, 0), 'collo': (-6, 0, 0), 'testa': (4, 0, 0),
            'ad': (.02, .06, .62), 'ad_f': -5, 'ad_s': 0, 'as': (-.02, .06, .62), 'as_f': -5, 'as_s': 0}, 0.7),
    (1.23, {'bacino': (0, -.17, .22), 'bacino_r': (-6, 0, 0), 'dorso': (-5, 0, 0), 'petto': (-5, 0, 0), 'collo': (-3, 0, 0), 'testa': (4, 0, 0), 'ad': (.02, 0, .56), 'ad_f': 0, 'as': (-.02, 0, .56), 'as_f': 0}),
    (1.40, {'bacino': (0, -.15, .20), 'bacino_r': (-5, 0, 0), 'dorso': (-3, 0, 0), 'petto': (-2, 0, 0), 'collo': (2, 0, 0), 'testa': (0, 0, 0), 'ad': (.02, 0, .56), 'ad_f': 0, 'as': (-.02, 0, .56)}),
    (1.53, {'bacino': (0, -.13, .15), 'bacino_r': (-4, 0, 0), 'ad': (.02, .11, .28), 'ad_f': 25, 'as': (-.02, 0, .56), 'as_f': 0}),
    (1.65, {'bacino': (0, -.08, .07), 'bacino_r': (-2, 0, 0), 'ad': (0, 0, 0), 'ad_f': 0, 'as': (0, .11, .28), 'as_f': 25}),
    (1.77, {'bacino': (0, -.02, .01), 'as': (0, 0, 0), 'as_f': 0}),
    (1.90, {}),
], ritardi={}, tieni=(0.55, 1.04), fauci=[(0, 0), (.16, 6), (.50, 30), (.72, 37), (.88, 33), (1.04, 39), (1.17, 16), (1.25, 9), (1.45, 14), (1.70, 5), (1.9, 0)])
GESTI['orso:colpito'] = varia(SOBBALZO, .5, .7)
# La caduta di chi ha le zampe grosse: finché reggono il peso la pianta resta tutta giù; mentre il corpo si rovescia si raccolgono, e quelle di sotto (la destra) si
# scostano dall'erba, sennò la spinta del fianco le manda dieci centimetri sotto terra.
MORTE_PESANTE = aggiusta(MORTE, *((t, {'as_f': 0, 'ad_f': 0, 'ps_f': 0, 'pd_f': 0}) for t in (0.13, 0.42)),
                         (0.66, {'as': (0, .12, .10), 'as_f': 12, 'as_s': .3, 'ad': (0, .16, .12), 'ad_f': 12, 'ad_s': .35, 'ps_f': 8, 'ps_s': .4, 'pd': (.12, .18, .08), 'pd_f': 8, 'pd_s': .45}),
                         (0.80, {'ad': (.08, .14, .28), 'pd': (.18, .10, .18)}), (1.02, {'ad': (.06, .12, .27), 'pd': (.12, .09, .165)}))
GESTI['orso:morte'] = varia(ritocca(MORTE_PESANTE, 1.02, collo=(-7, -16, 4), testa=(-10, -14, 4)), 1.6)       # il fianco è alto: la testa deve scendere di più

# --- tigri e leoni ------------------------------------------------------------------------------------------------------------------------------
# La zampata: il gatto si raccoglie di lato, la zampa va larga e alta e passa di netto davanti al muso; il corpo ci va dietro.
GESTI['tigre:attacco'] = gesto(1.05, 'paw_fR', [
    (0.00, {}),
    (0.11, {'bacino': (.03, -.09, -.06), 'collo': (4, 0, 0), 'testa': (-4, 0, 0)}),
    (0.31, {'bacino': (.08, -.13, -.20), 'bacino_r': (14, -13, -9), 'dorso': (6, -12, -6), 'petto': (4, -10, -4), 'collo': (0, 13, 4), 'testa': (-20, 14, 4), 'coda': (10, 26), 'coda2': (20, 20),
            'ad': (-.44, .84, .40), 'ad_f': 10, 'ad_s': 1, 'as': (.02, .10, .06), 'as_f': 30, 'as_s': .6}),
    (0.41, {'bacino': (.02, -.08, .24), 'bacino_r': (5, 13, 7), 'dorso': (-2, 14, 6), 'petto': (-4, 13, 4), 'collo': (-6, -14, 0), 'testa': (2, -14, 0), 'coda': (4, -24), 'coda2': (10, -20),
            'ad': (.34, .42, .84), 'ad_f': -10, 'ad_s': .35, 'as': (.02, .10, .12), 'as_f': 15, 'as_s': .5}, 0.9),
    (0.49, {'bacino': (.02, -.19, .27), 'bacino_r': (-5, 12, 4), 'dorso': (-6, 10, 2), 'petto': (-5, 8, 2), 'collo': (-10, -13, 0), 'testa': (6, -12, 0), 'ad': (.34, 0, .52), 'ad_f': 0, 'ad_s': 0, 'as': (.02, 0, .08), 'as_f': 0, 'as_s': 0}),
    (0.64, {'bacino': (.02, -.16, .18), 'bacino_r': (-4, 6, 2), 'dorso': (-3, 5, 0), 'petto': (-1, 4, 0), 'collo': (0, -6, 0), 'testa': (-2, -4, 0), 'ad': (.34, 0, .52), 'as': (.02, 0, .08), 'coda': (8, 10), 'coda2': (10, 10)}),
    (0.77, {'bacino': (.01, -.09, .07), 'bacino_r': (-1, 2, 0), 'ad': (.16, .15, .24), 'ad_f': 25, 'as': (.02, 0, .08)}),
    (0.88, {'bacino': (0, -.03, .01), 'ad': (0, 0, 0), 'ad_f': 0, 'as': (.01, .05, .04), 'as_f': 10}),
    (0.96, {'as': (0, 0, 0), 'as_f': 0}),
    (1.05, {}),
], fauci=[(0, 0), (.11, 5), (.29, 22), (.41, 29), (.55, 20), (.75, 8), (1.05, 0)])

# Il balzo: si acquatta fino a terra, scatta con le due zampe davanti e il muso in mezzo, atterra, tira a sé e si ritira.
GESTI['tigre:attacco_2'] = gesto(1.15, 'paw_fL', [
    (0.00, {}),
    (0.14, {'bacino': (0, -.13, -.10), 'collo': (4, 0, 0), 'testa': (-3, 0, 0)}),
    (0.34, {'bacino': (0, -.32, -.26), 'bacino_r': (-3, 0, 0), 'dorso': (-6, 0, 0), 'petto': (3, 0, 0), 'collo': (18, 0, 0), 'testa': (-10, 0, 0), 'coda': (12, 12), 'coda2': (18, 12), 'as': (0, 0, 0), 'as_s': 0, 'ad': (0, 0, 0), 'ad_s': 0}),
    (0.45, {'bacino': (0, .08, .40), 'bacino_r': (19, 0, 0), 'dorso': (8, 0, 0), 'petto': (-2, 0, 0), 'collo': (-10, 0, 0), 'testa': (-10, 0, 0), 'coda': (-18, -8), 'coda2': (-14, -8),
            'as': (.10, .80, .92), 'as_f': 0, 'as_s': .2, 'ad': (-.10, .72, .88), 'ad_f': 0, 'ad_s': .2}, 0.6),
    (0.56, {'bacino': (0, -.12, .42), 'bacino_r': (-5, 0, 0), 'dorso': (-6, 0, 0), 'petto': (-4, 0, 0), 'collo': (-18, 5, 5), 'testa': (4, 8, 14), 'coda': (10, 6), 'coda2': (14, 6),
            'as': (.05, 0, .62), 'as_f': 0, 'as_s': 0, 'ad': (-.05, 0, .56), 'ad_f': 0, 'ad_s': 0}),
    (0.67, {'bacino': (0, -.20, .30), 'bacino_r': (-6, 0, 0), 'dorso': (-4, 0, 0), 'petto': (-2, 0, 0), 'collo': (-6, -6, -4), 'testa': (-4, -8, -14), 'as': (.05, 0, .62), 'as_f': 0, 'ad': (-.05, 0, .56)}),
    (0.79, {'bacino': (0, -.15, .18), 'bacino_r': (-4, 0, 0), 'dorso': (-1, 0, 0), 'petto': (0, 0, 0), 'collo': (4, 0, 0), 'testa': (-3, 0, 0), 'as': (.02, .13, .32), 'as_f': 25, 'ad': (-.05, 0, .56), 'ad_f': 0}),
    (0.90, {'bacino': (0, -.09, .08), 'as': (0, 0, 0), 'as_f': 0, 'ad': (-.02, .12, .28), 'ad_f': 25}),
    (1.01, {'bacino': (0, -.02, .01), 'ad': (0, 0, 0), 'ad_f': 0}),
    (1.15, {}),
], fauci=[(0, 0), (.14, 4), (.32, 10), (.42, 34), (.47, 38), (.54, 4), (.67, 3), (.80, 10), (.95, 5), (1.15, 0)])

# Il lancio («Ruggito di Pietra», il canto della Madre): prende fiato a testa alta, trattiene, e ruggisce buttando avanti il collo e battendo le zampe.
GESTI['tigre:lancio'] = gesto(1.9, 'head', [
    (0.00, {}),
    (0.18, {'bacino': (0, -.10, .02), 'bacino_r': (-3, 0, 0), 'collo': (-14, 0, 0), 'testa': (-8, 0, 0), 'coda': (10, 0), 'coda2': (10, 0)}),
    (0.52, {'bacino': (0, -.33, -.15), 'bacino_r': (6, 0, 0), 'dorso': (2, 0, 0), 'petto': (2, 0, 0), 'collo': (32, 0, 0), 'testa': (14, 0, 0), 'coda': (34, 0), 'coda2': (26, 0),
            'as': (.06, 0, .04), 'ad': (-.06, 0, .04)}),
    (0.70, {'bacino': (0, -.35, -.16), 'collo': (34, 4, 0), 'testa': (12, 5, 4), 'coda': (36, 8), 'coda2': (28, 10), 'as': (.06, 0, .04), 'ad': (-.06, 0, .04)}),
    (0.86, {'bacino': (0, -.34, -.17), 'as': (.06, 0, .04), 'as_f': 0, 'ad': (-.06, 0, .04), 'ad_f': 0, 'collo': (35, -4, 0), 'testa': (12, -5, -4), 'coda': (36, -8), 'coda2': (28, -10), 'bacino_r': (6, 0, 0), 'dorso': (2, 0, 0), 'petto': (2, 0, 0)}),
    (1.02, {'bacino': (0, -.34, -.18), 'bacino_r': (13, 0, 0), 'dorso': (6, 0, 0), 'petto': (5, 0, 0), 'collo': (36, 0, 0), 'testa': (14, 0, 0), 'coda': (38, 0), 'coda2': (30, 0),
            'as': (.08, .22, .12), 'as_f': 40, 'ad': (-.08, .22, .12), 'ad_f': 40}),
    (1.15, {'bacino': (0, -.17, .20), 'bacino_r': (-5, 0, 0), 'dorso': (-6, 0, 0), 'petto': (-2, 0, 0), 'collo': (-10, 0, 0), 'testa': (18, 0, 0), 'coda': (-6, 0), 'coda2': (-10, 0),
            'as': (.12, 0, .34), 'as_f': 0, 'ad': (-.12, 0, .34), 'ad_f': 0}, 0.6),
    (1.27, {'bacino': (0, -.19, .22), 'collo': (-9, 5, 0), 'testa': (18, 6, 7), 'as': (.12, 0, .34), 'ad': (-.12, 0, .34)}),
    (1.38, {'bacino': (0, -.19, .21), 'collo': (-8, -5, 0), 'testa': (17, -6, -7), 'coda': (10, 0), 'coda2': (12, 0)}),
    (1.50, {'bacino': (0, -.17, .16), 'bacino_r': (-4, 0, 0), 'dorso': (-3, 0, 0), 'petto': (0, 0, 0), 'collo': (-4, 0, 0), 'testa': (6, 0, 0), 'as': (.12, 0, .34), 'as_f': 0, 'ad': (-.12, 0, .34)}),
    (1.62, {'bacino': (0, -.10, .08), 'as': (.05, .10, .16), 'as_f': 22, 'ad': (-.12, 0, .34), 'ad_f': 0}),
    (1.72, {'bacino': (0, -.05, .03), 'as': (0, 0, 0), 'as_f': 0, 'ad': (-.05, .10, .16), 'ad_f': 22}),
    (1.82, {'bacino': (0, -.01, 0), 'ad': (0, 0, 0), 'ad_f': 0}),
    (1.90, {}),
], tieni=(0.52, 1.02), fauci=[(0, 0), (.18, 6), (.52, 4), (1.02, 8), (1.13, 36), (1.22, 42), (1.38, 38), (1.52, 20), (1.70, 6), (1.9, 0)])
GESTI['tigre:colpito'] = varia(SOBBALZO, .45, .9)
GESTI['tigre:morte'] = ritocca(MORTE_PESANTE, 1.02, coda=(-12, 14), coda2=(-8, -6))       # la coda è lunga: si posa sull'erba (a 20 gradi ci spariva sotto per tre quarti)
for k in [k for k in GESTI if k.startswith('tigre:')]:                             # il leone di giada sta sullo scheletro della tigre (`Glb.nuova_specie`) e si muove come lei
    GESTI['leone:' + k.split(':')[1]] = GESTI[k]
# Da morto non si corica sulla criniera come su un cuscino (il fianco restava a dieci centimetri da terra): i riccioli si schiacciano sotto il collo.
GESTI['leone:morte'] = {**ritocca(GESTI['tigre:morte'], 1.02, coda=(-12, 11)), 'cade': [(0.25, 0), (0.80, -.10), (0.90, -.05), (1.02, -.10), (1.5, -.10)]}

# --- scimmie --------------------------------------------------------------------------------------------------------------------------------------
# Due pugni dall'alto: si alza sulle gambe con le braccia sopra la testa e le pesta davanti a sé.
GESTI['scimmia:attacco'] = gesto(1.1, 'paw_fR', [
    (0.00, {}),
    (0.11, {'bacino': (0, -.05, -.04), 'bacino_r': (-6, 0, 0), 'collo': (-6, 0, 0)}),
    (0.32, {'bacino': (0, .10, -.06), 'bacino_r': (26, 0, 0), 'dorso': (16, 0, 0), 'petto': (12, 0, 0), 'collo': (-8, 0, 0), 'testa': (-34, 0, 0), 'coda': (20, 0), 'coda2': (16, 0),
            'as': (.12, 1.05, .92), 'as_f': -40, 'as_s': 1, 'ad': (-.12, 1.05, .92), 'ad_f': -40, 'ad_s': 1}),
    (0.43, {'bacino': (0, -.02, .16), 'bacino_r': (-6, 0, 0), 'dorso': (-10, 0, 0), 'petto': (-10, 0, 0), 'collo': (4, 0, 0), 'testa': (12, 0, 0), 'coda': (-16, 0), 'coda2': (-20, 0),
            'as': (-.06, .06, .52), 'as_f': 0, 'as_s': 0, 'ad': (.06, .06, .52), 'ad_f': 0, 'ad_s': 0}, 0.7),
    (0.50, {'bacino': (0, -.08, .16), 'bacino_r': (-10, 0, 0), 'dorso': (-12, 0, 0), 'petto': (-10, 0, 0), 'collo': (4, 0, 0), 'testa': (14, 0, 0), 'as': (-.06, 0, .48), 'ad': (.06, 0, .48)}),
    (0.62, {'bacino': (0, -.09, .15), 'bacino_r': (-9, 0, 0), 'dorso': (-11, 0, 0), 'petto': (-8, 0, 0), 'collo': (5, 0, 0), 'testa': (10, 0, 0), 'as': (-.06, 0, .48), 'ad': (.06, 0, .48), 'coda': (8, 0), 'coda2': (8, 0)}),
    (0.72, {'bacino': (0, -.08, .13), 'bacino_r': (-8, 0, 0), 'dorso': (-9, 0, 0), 'petto': (-7, 0, 0), 'as': (-.02, .14, .22), 'as_f': 25, 'ad': (.06, 0, .48)}),
    (0.82, {'bacino': (0, -.05, .08), 'bacino_r': (-5, 0, 0), 'dorso': (-6, 0, 0), 'petto': (-4, 0, 0), 'as': (0, 0, 0), 'as_f': 0, 'ad': (.02, .14, .24), 'ad_f': 25}),
    (0.92, {'bacino': (0, -.01, .02), 'bacino_r': (-1, 0, 0), 'ad': (0, 0, 0), 'ad_f': 0}),
    (1.10, {}),
], fauci=[(0, 0), (.11, 9), (.29, 36), (.37, 38), (.44, 5), (.54, 13), (.72, 8), (.92, 3), (1.10, 0)])

# La manata: si dondola a destra, il braccio lungo parte da dietro e spazza davanti, il corpo gli gira attorno.
GESTI['scimmia:attacco_2'] = gesto(1.05, 'paw_fR', [
    (0.00, {}),
    (0.11, {'bacino': (-.03, -.05, -.02), 'dorso': (-3, 0, 0)}),
    (0.31, {'bacino': (.07, -.06, -.04), 'bacino_r': (3, -16, -9), 'dorso': (-1, -14, -8), 'petto': (-2, -14, -6), 'collo': (4, 18, 6), 'testa': (-2, 20, 6), 'coda': (6, 24), 'coda2': (10, 20),
            'ad': (-.62, .62, -.18), 'ad_f': 10, 'ad_s': 1, 'as': (0, 0, 0)}),
    (0.42, {'bacino': (.02, -.05, .14), 'bacino_r': (2, 16, 6), 'dorso': (-6, 16, 5), 'petto': (-6, 16, 4), 'collo': (2, -20, 0), 'testa': (6, -18, 0), 'coda': (0, -26), 'coda2': (0, -20),
            'ad': (.40, .40, .72), 'ad_f': -10, 'ad_s': .3, 'as': (0, 0, 0)}, 0.9),
    (0.50, {'bacino': (.02, -.09, .14), 'bacino_r': (-4, 16, 4), 'dorso': (-9, 14, 3), 'petto': (-8, 13, 2), 'collo': (2, -18, 0), 'testa': (8, -16, 0), 'ad': (.52, .02, .34), 'ad_f': 0, 'ad_s': 0, 'as': (0, 0, 0)}),
    (0.62, {'bacino': (.02, -.09, .12), 'bacino_r': (-4, 13, 3), 'dorso': (-8, 11, 2), 'petto': (-7, 10, 1), 'collo': (1, -14, 0), 'testa': (6, -13, 0), 'ad': (.52, 0, .34), 'coda': (6, 8), 'coda2': (6, 8)}),
    (0.75, {'bacino': (.01, -.05, .05), 'bacino_r': (-2, 5, 1), 'dorso': (-3, 5, 0), 'petto': (-3, 4, 0), 'collo': (0, -5, 0), 'testa': (2, -5, 0), 'ad': (.22, .15, .16), 'ad_f': 25, 'as': (0, 0, 0)}),
    (0.89, {'bacino': (0, -.01, 0), 'ad': (0, 0, 0), 'ad_f': 0}),
    (1.05, {}),
], fauci=[(0, 0), (.11, 5), (.31, 20), (.40, 33), (.52, 28), (.72, 9), (1.05, 0)])
# L'urlatrice fa gli stessi due, ma urlando: la bocca si spalanca di più e resta aperta più a lungo.
GESTI['scimmia_urlatrice:attacco'] = {**varia(GESTI['scimmia:attacco'], 1.1), 'fauci': [(0, 0), (.10, 14), (.26, 44), (.37, 48), (.44, 14), (.56, 24), (.76, 11), (.94, 4), (1.10, 0)]}
GESTI['scimmia_urlatrice:attacco_2'] = {**varia(GESTI['scimmia:attacco_2'], 1.05), 'fauci': [(0, 0), (.10, 10), (.30, 34), (.40, 46), (.54, 40), (.74, 14), (1.05, 0)]}
# Cadono come gli altri, ma chi ha le braccia non resta lì con le zampe tese in aria: la mano di sotto si affloscia sull'erba; il braccio e la gamba di sopra, sbalzati in su
# dal tonfo, ricadono per ultimi davanti al corpo, palmo e pianta a terra, e la mano rimbalza una volta.
MORTE_SCIMMIA = {**MORTE, 'pose': sorted([(t, {k: v for k, v in c.items() if t < .9 or k[:2] not in ('as', 'ad', 'ps')}) for t, c in MORTE['pose']] + [
    (1.02, {'ad': (.02, -.08, .20), 'ad_f': 5, 'ad_s': .6}),
    (0.90, {'as': (.06, .30, .16), 'as_f': 45, 'as_s': 1, 'ps': (.02, .24, .10), 'ps_f': 30, 'ps_s': 1}),
    (1.10, {'as': (-.14, 0, .08), 'as_f': 0, 'as_s': 0, 'ps': (.02, 0, .22), 'ps_f': 0, 'ps_s': 0}),
    (1.18, {'as': (-.14, .035, .08), 'as_f': 6}),
    (1.27, {'as': (-.14, 0, .08), 'as_f': 0})], key=lambda p: p[0])}
for _s in ('scimmia', 'scimmia_urlatrice'):
    GESTI[_s + ':colpito'] = varia(SOBBALZO, .45, .95)
    GESTI[_s + ':morte'] = MORTE_SCIMMIA

# --- cavallo (solo in animali.glb) ------------------------------------------------------------------------------------------------------------------
GESTI['cavallo:attacco'] = gesto(1.2, 'paw_fR', [
    (0.00, {}),
    (0.14, {'bacino': (0, -.08, -.04), 'bacino_r': (-3, 0, 0), 'collo': (-6, 0, 0)}),
    (0.38, {'bacino': (0, -.03, -.12), 'bacino_r': (30, 0, 0), 'dorso': (5, 0, 0), 'petto': (3, 0, 0), 'collo': (-6, 0, 0), 'testa': (-22, 0, 0), 'coda': (-14, 0),
            'as': (0, .46, .12), 'as_f': 60, 'as_s': 1, 'ad': (0, .60, .20), 'ad_f': 60, 'ad_s': 1}),
    (0.49, {'bacino': (0, -.02, .10), 'bacino_r': (15, 0, 0), 'dorso': (0, 0, 0), 'petto': (-2, 0, 0), 'collo': (-12, 0, 0), 'testa': (-4, 0, 0), 'coda': (8, 0),
            'as': (0, .30, .30), 'as_f': 50, 'as_s': .8, 'ad': (0, .46, .66), 'ad_f': 10, 'ad_s': .5}, 0.7),
    (0.62, {'bacino': (0, -.09, .10), 'bacino_r': (-3, 0, 0), 'dorso': (-2, 0, 0), 'collo': (-12, 0, 0), 'testa': (2, 0, 0), 'as': (0, 0, .12), 'as_f': 0, 'as_s': 0, 'ad': (0, 0, .26), 'ad_f': 0, 'ad_s': 0}),
    (0.82, {'bacino': (0, -.06, .05), 'bacino_r': (-1, 0, 0), 'collo': (-2, 0, 0), 'as': (0, 0, .12), 'ad': (0, .10, .13), 'ad_f': 25}),
    (0.94, {'bacino': (0, -.02, .01), 'ad': (0, 0, 0), 'ad_f': 0, 'as': (0, .06, .06), 'as_f': 15}),
    (1.04, {'as': (0, 0, 0), 'as_f': 0}),
    (1.20, {}),
])
GESTI['cavallo:colpito'] = varia(SOBBALZO, .45, .7)
GESTI['cavallo:morte'] = varia(MORTE, 1.6)

# --- golem: statua di muschio, guardiano delle porte, colosso, dormiente ----------------------------------------------------------------------------
# Il maglio: un passo di piombo col sinistro, il braccio destro tirato su dietro la testa, e tutto il busto che lo porta giù.
GESTI['golem:attacco'] = gesto(1.2, 'RightHand', [
    (0.00, {}),
    (0.14, {'bacino': (-.04, -.05, -.01), 'dorso': (-4, -5, 0), 'collo': (0, 4, 0), 'bd': (.70, -.35, .40), 'vd': (.30, .30, .85), 'ps': (0, .05, .06), 'ps_f': 12}),
    (0.35, {'bacino': (-.05, -.03, -.07), 'bacino_r': (7, -15, 0), 'dorso': (10, -16, -5), 'petto': (6, -14, -4), 'collo': (-6, 14, 0), 'testa': (-10, 16, 0),
            'bd': (.55, .85, -.10), 'vd': (.05, .80, -.60), 'bs': (.45, -.60, .65), 'vs': (.05, .05, 1.0), 'ps': (.02, .08, .27), 'ps_f': 0}),
    (0.50, {'bacino': (.02, -.17, .15), 'bacino_r': (-9, 13, 0), 'dorso': (-14, 14, 4), 'petto': (-12, 12, 4), 'collo': (8, -10, 0), 'testa': (10, -12, 0),
            'bd': (.10, -.20, 1.0), 'vd': (-.05, -.45, .90), 'bs': (.65, -.80, -.12), 'vs': (.40, -.80, .30), 'pd_f': 8, 'ps': (.02, 0, .34)}, 0.6),
    (0.59, {'bacino': (.02, -.22, .16), 'bacino_r': (-12, 12, 0), 'dorso': (-18, 12, 3), 'petto': (-14, 10, 3), 'collo': (12, -9, 0), 'testa': (12, -10, 0),
            'bd': (.05, -.32, .95), 'vd': (-.10, -.65, .80), 'ps': (.02, 0, .34), 'pd_f': 14}),
    (0.76, {'bacino': (.02, -.19, .14), 'bacino_r': (-10, 9, 0), 'dorso': (-14, 9, 2), 'petto': (-10, 7, 2), 'collo': (9, -6, 0), 'testa': (8, -7, 0),
            'bd': (.12, -.50, .85), 'vd': (0, -.75, .70), 'bs': (.60, -.80, 0), 'vs': (.32, -.80, .38), 'ps': (.02, 0, .34), 'pd_f': 8}),
    (0.94, {'bacino': (0, -.09, .05), 'bacino_r': (-4, 3, 0), 'dorso': (-5, 3, 0), 'petto': (-3, 2, 0), 'collo': (3, -2, 0), 'testa': (2, -2, 0), 'ps': (.01, .07, .15), 'ps_f': 20, 'pd_f': 0}),
    (1.07, {'bacino': (0, -.03, .01), 'ps': (0, 0, 0), 'ps_f': 0}),
    (1.20, {}),
], ritardi={'testa': 0.02})

# La spazzata: il braccio sinistro parte da dietro la schiena e attraversa davanti, col busto che ruota sul passo destro.
GESTI['golem:attacco_2'] = gesto(1.2, 'LeftHand', [
    (0.00, {}),
    (0.14, {'bacino': (.04, -.05, -.01), 'dorso': (-3, 6, 0), 'bs': (.75, -.55, .10), 'vs': (.60, -.50, .45), 'pd': (0, .05, .06), 'pd_f': 12}),
    (0.35, {'bacino': (.05, -.07, -.05), 'bacino_r': (2, 17, 2), 'dorso': (3, 18, 5), 'petto': (3, 14, 4), 'collo': (-1, -15, 0), 'testa': (-3, -17, 0),
            'bs': (.90, .15, -.50), 'vs': (.80, .10, -.50), 'bd': (.45, -.65, .55), 'vd': (-.35, .05, .95), 'pd': (-.02, .08, .24), 'pd_f': 0}),
    (0.49, {'bacino': (-.02, -.14, .12), 'bacino_r': (-4, -17, -2), 'dorso': (-6, -19, -4), 'petto': (-6, -16, -3), 'collo': (2, 15, 0), 'testa': (4, 15, 0),
            'bs': (.10, -.20, 1.0), 'vs': (-.45, -.20, .90), 'bd': (.65, -.80, -.12), 'vd': (.40, -.80, .30), 'pd': (-.02, 0, .30)}, 0.8),
    (0.58, {'bacino': (-.03, -.17, .13), 'bacino_r': (-6, -20, -2), 'dorso': (-9, -20, -3), 'petto': (-8, -16, -2), 'collo': (3, 17, 0), 'testa': (6, 17, 0),
            'bs': (-.30, -.45, .85), 'vs': (-.80, -.35, .50), 'pd': (-.02, 0, .30)}),
    (0.76, {'bacino': (-.02, -.13, .10), 'bacino_r': (-4, -12, 0), 'dorso': (-6, -12, 0), 'petto': (-5, -9, 0), 'collo': (2, 10, 0), 'testa': (3, 10, 0),
            'bs': (.05, -.75, .65), 'vs': (-.40, -.70, .60), 'bd': (.60, -.75, -.15), 'vd': (.35, -.80, .30), 'pd': (-.02, 0, .30)}),
    (0.94, {'bacino': (0, -.07, .04), 'bacino_r': (-1, -3, 0), 'dorso': (-2, -3, 0), 'petto': (-1, -2, 0), 'pd': (-.01, .07, .13), 'pd_f': 20}),
    (1.07, {'bacino': (0, -.02, .01), 'pd': (0, 0, 0), 'pd_f': 0}),
    (1.20, {}),
], ritardi={'testa': 0.02})

# Il lancio (Schianto delle Porte, Pugno del Vulcano, Marea, Palmo di Pietra): raccoglie da terra, alza i due pugni uniti, li tiene, li schianta.
LARGHE = {'ps': (.05, 0, .02), 'pd': (-.05, 0, .02)}
GESTI['golem:lancio'] = gesto(1.9, 'RightHand', [
    (0.00, {}),
    (0.20, {'bacino': (0, -.16, .02), 'bacino_r': (-6, 0, 0), 'dorso': (-14, 0, 0), 'petto': (-8, 0, 0), 'collo': (6, 0, 0), 'testa': (6, 0, 0),
            'bs': (.40, -.75, .55), 'vs': (-.10, -.75, .65), 'bd': (.40, -.75, .55), 'vd': (-.10, -.75, .65), **LARGHE}),
    (0.38, {'bs': (.65, .10, .75), 'vs': (.05, .60, .80), 'bd': (.65, .10, .75), 'vd': (.05, .60, .80), **LARGHE}),
    (0.56, {'bacino': (0, -.02, -.04), 'bacino_r': (7, 0, 0), 'dorso': (10, 0, 0), 'petto': (8, 0, 0), 'collo': (-4, 0, 0), 'testa': (-8, 0, 0),
            'bs': (.50, 1.0, .20), 'vs': (-.42, 1.0, 0), 'bd': (.50, 1.0, .20), 'vd': (-.42, 1.0, 0)}),
    (0.73, {'bacino': (.01, -.03, -.05), 'bacino_r': (8, 2, 1), 'dorso': (11, 2, 1), 'petto': (9, 0, 0), 'testa': (-9, -3, 0)}),
    (0.89, {'bacino': (-.01, -.02, -.05), 'bacino_r': (8, -2, -1), 'dorso': (12, -2, -1), 'petto': (9, 0, 0), 'testa': (-9, 3, 0)}),
    (1.05, {'bacino': (0, -.01, -.07), 'bacino_r': (10, 0, 0), 'dorso': (15, 0, 0), 'petto': (12, 0, 0), 'collo': (-6, 0, 0), 'testa': (-12, 0, 0),
            'bs': (.48, 1.0, .05), 'vs': (-.42, .95, -.25), 'bd': (.48, 1.0, .05), 'vd': (-.42, .95, -.25), **LARGHE}),
    (1.18, {'bacino': (0, -.28, .12), 'bacino_r': (-12, 0, 0), 'dorso': (-22, 0, 0), 'petto': (-16, 0, 0), 'collo': (12, 0, 0), 'testa': (12, 0, 0),
            'bs': (.22, -.05, 1.0), 'vs': (-.22, -.35, .95), 'bd': (.22, -.05, 1.0), 'vd': (-.22, -.35, .95), **LARGHE}, 0.5),
    (1.27, {'bacino': (0, -.35, .13), 'bacino_r': (-14, 0, 0), 'dorso': (-26, 0, 0), 'petto': (-18, 0, 0), 'collo': (16, 0, 0), 'testa': (14, 0, 0),
            'bs': (.20, -.15, 1.0), 'vs': (-.22, -.52, .85), 'bd': (.20, -.15, 1.0), 'vd': (-.22, -.52, .85)}),
    (1.47, {'bacino': (0, -.32, .11), 'bacino_r': (-12, 0, 0), 'dorso': (-22, 0, 0), 'petto': (-14, 0, 0), 'collo': (12, 0, 0), 'testa': (10, 0, 0),
            'bs': (.24, -.28, .95), 'vs': (-.14, -.62, .80), 'bd': (.24, -.28, .95), 'vd': (-.14, -.62, .80), **LARGHE}),
    (1.72, {'bacino': (0, -.09, .03), 'bacino_r': (-3, 0, 0), 'dorso': (-5, 0, 0), 'petto': (-3, 0, 0)}),
    (1.90, {}),
], ritardi={'testa': 0.02}, tieni=(0.56, 1.05))

# --- yeti: il Vegliardo delle Nevi --------------------------------------------------------------------------------------------------------------------
# Le due braccia lunghe sopra la testa e giù insieme, con un passo avanti.
GESTI['yeti:attacco'] = gesto(1.2, 'RightHand', [
    (0.00, {}),
    (0.13, {'bacino': (0, -.09, 0), 'bacino_r': (-4, 0, 0), 'dorso': (-9, 0, 0), 'petto': (-5, 0, 0), 'bs': (.45, -.60, .60), 'vs': (.05, -.25, .95), 'bd': (.45, -.60, .60), 'vd': (.05, -.25, .95), 'pd': (0, .04, .05), 'pd_f': 10}),
    (0.35, {'bacino': (0, .02, -.05), 'bacino_r': (7, 0, 0), 'dorso': (12, 0, 0), 'petto': (10, 0, 0), 'collo': (-6, 0, 0), 'testa': (-12, 0, 0),
            'bs': (.55, .95, .10), 'vs': (-.20, .95, -.35), 'bd': (.55, .95, .10), 'vd': (-.20, .95, -.35), 'pd': (0, .07, .24), 'pd_f': 5}),
    (0.49, {'ps_f': 24, 'bacino': (0, -.13, .17), 'bacino_r': (-10, 0, 0), 'dorso': (-18, 0, 0), 'petto': (-14, 0, 0), 'collo': (8, 0, 0), 'testa': (12, 0, 0),
            'bs': (.25, -.12, 1.0), 'vs': (-.10, -.38, .95), 'bd': (.25, -.12, 1.0), 'vd': (-.10, -.38, .95), 'pd': (0, 0, .32), 'pd_f': 0}, 0.6),
    (0.58, {'ps_f': 32, 'bacino': (0, -.16, .19), 'bacino_r': (-12, 0, 0), 'dorso': (-22, 0, 0), 'petto': (-16, 0, 0), 'collo': (12, 0, 0), 'testa': (14, 0, 0),
            'bs': (.22, -.25, .95), 'vs': (-.08, -.58, .80), 'bd': (.22, -.25, .95), 'vd': (-.08, -.58, .80), 'pd': (0, 0, .32)}),
    (0.75, {'ps_f': 26, 'bacino': (0, -.14, .15), 'bacino_r': (-9, 0, 0), 'dorso': (-16, 0, 0), 'petto': (-11, 0, 0), 'collo': (9, 0, 0), 'testa': (9, 0, 0),
            'bs': (.28, -.48, .85), 'vs': (0, -.70, .70), 'bd': (.28, -.48, .85), 'vd': (0, -.70, .70), 'pd': (0, 0, .32)}),
    (0.93, {'ps_f': 0, 'bacino': (0, -.09, .05), 'bacino_r': (-3, 0, 0), 'dorso': (-5, 0, 0), 'petto': (-3, 0, 0), 'pd': (0, .07, .14), 'pd_f': 20}),
    (1.06, {'bacino': (0, -.02, .01), 'pd': (0, 0, 0), 'pd_f': 0}),
    (1.20, {}),
], ritardi={'testa': 0.02})
GESTI['yeti:attacco_2'] = varia(specchia(GESTI['golem:attacco_2']), 1.2, 1.05)

# L'«Urlo della Valanga»: si chiude su di sé, si apre prendendo fiato con le braccia larghe, trattiene, e urla buttando avanti la testa.
URLO = gesto(1.9, 'Head', [
    (0.00, {}),
    (0.22, {'bacino': (0, -.13, .01), 'bacino_r': (-5, 0, 0), 'dorso': (-14, 0, 0), 'petto': (-10, 0, 0), 'collo': (-8, 0, 0), 'testa': (-12, 0, 0),
            'bs': (.35, -.65, .60), 'vs': (-.65, .05, .75), 'bd': (.35, -.65, .60), 'vd': (-.65, .05, .75), **LARGHE}),
    (0.56, {'bacino': (0, -.04, -.06), 'bacino_r': (7, 0, 0), 'dorso': (13, 0, 0), 'petto': (11, 0, 0), 'collo': (5, 0, 0), 'testa': (8, 0, 0),
            'bs': (.95, .05, -.25), 'vs': (.70, .55, .30), 'bd': (.95, .05, -.25), 'vd': (.70, .55, .30), **LARGHE}),
    (0.73, {'bacino': (.01, -.04, -.06), 'bacino_r': (8, 1, 1), 'dorso': (14, 1, 1), 'collo': (5, 3, 0), 'testa': (9, 4, 3)}),
    (0.89, {'bacino': (-.01, -.04, -.06), 'bacino_r': (8, -1, -1), 'dorso': (14, -1, -1), 'collo': (5, -3, 0), 'testa': (9, -4, -3)}),
    (1.05, {'bacino': (0, -.02, -.08), 'bacino_r': (10, 0, 0), 'dorso': (17, 0, 0), 'petto': (14, 0, 0), 'collo': (7, 0, 0), 'testa': (10, 0, 0),
            'bs': (.90, .20, -.40), 'vs': (.65, .70, .15), 'bd': (.90, .20, -.40), 'vd': (.65, .70, .15), **LARGHE}),
    (1.17, {'bacino': (0, -.18, .10), 'bacino_r': (-12, 0, 0), 'dorso': (-18, 0, 0), 'petto': (-12, 0, 0), 'collo': (10, 0, 0), 'testa': (24, 0, 0),
            'bs': (.75, -.50, -.45), 'vs': (.60, -.65, .10), 'bd': (.75, -.50, -.45), 'vd': (.60, -.65, .10), **LARGHE}, 0.6),
    (1.27, {'bacino': (0, -.19, .11), 'collo': (11, 5, 0), 'testa': (24, 6, 6)}),
    (1.36, {'bacino': (0, -.19, .11), 'collo': (11, -5, 0), 'testa': (24, -6, -6)}),
    (1.46, {'bacino': (0, -.18, .10), 'bacino_r': (-10, 0, 0), 'dorso': (-15, 0, 0), 'petto': (-9, 0, 0), 'collo': (8, 0, 0), 'testa': (16, 0, 0),
            'bs': (.70, -.60, -.30), 'vs': (.55, -.70, .15), 'bd': (.70, -.60, -.30), 'vd': (.55, -.70, .15), **LARGHE}),
    (1.72, {'bacino': (0, -.06, .02), 'bacino_r': (-2, 0, 0), 'dorso': (-3, 0, 0), 'petto': (-2, 0, 0)}),
    (1.90, {}),
], ritardi={'testa': 0.02}, tieni=(0.56, 1.05))
GESTI['yeti:lancio'] = URLO

# --- mannaro: il Lupo Anziano -------------------------------------------------------------------------------------------------------------------------
# L'artigliata: si abbassa di lato, la destra alta dietro l'orecchio, e taglia in diagonale fino al fianco opposto.
GESTI['mannaro:attacco'] = gesto(1.1, 'RightHand', [
    (0.00, {}),
    (0.12, {'bacino': (-.03, -.08, -.02), 'bacino_r': (-3, -4, 0), 'dorso': (-5, -5, 0), 'collo': (4, 5, 0), 'bd': (.75, -.35, .15), 'vd': (.45, .20, .80), 'ps': (0, .05, .07), 'ps_f': 12}),
    (0.32, {'bacino': (-.05, -.13, -.07), 'bacino_r': (-3, -17, -3), 'dorso': (-2, -18, -5), 'petto': (3, -14, -4), 'collo': (4, 18, 0), 'testa': (2, 17, 0),
            'bd': (.80, .60, -.25), 'vd': (.10, .95, .05), 'bs': (.50, -.55, .60), 'vs': (.10, .15, 1.0), 'ps': (.02, .08, .30), 'ps_f': 0}),
    (0.42, {'bacino': (.02, -.18, .17), 'bacino_r': (-10, 15, 2), 'dorso': (-12, 17, 5), 'petto': (-9, 15, 4), 'collo': (12, -14, 0), 'testa': (12, -14, 0),
            'bd': (.05, -.10, 1.0), 'vd': (-.40, -.40, .85), 'bs': (.60, -.85, -.10), 'vs': (.40, -.55, .60), 'ps': (.02, 0, .38), 'pd_f': 20}, 0.8),
    (0.51, {'bacino': (.03, -.21, .18), 'bacino_r': (-12, 18, 2), 'dorso': (-14, 18, 4), 'petto': (-10, 15, 3), 'collo': (13, -16, 0), 'testa': (13, -15, 0),
            'bd': (-.25, -.55, .80), 'vd': (-.80, -.50, .35), 'ps': (.02, 0, .38), 'pd_f': 25}),
    (0.67, {'bacino': (.02, -.17, .13), 'bacino_r': (-8, 10, 1), 'dorso': (-9, 10, 2), 'petto': (-6, 8, 1), 'collo': (9, -9, 0), 'testa': (8, -8, 0),
            'bd': (.10, -.75, .60), 'vd': (-.40, -.55, .70), 'bs': (.55, -.85, .05), 'vs': (.32, -.60, .60), 'ps': (.02, 0, .38), 'pd_f': 10}),
    (0.83, {'bacino': (0, -.08, .05), 'bacino_r': (-3, 3, 0), 'dorso': (-3, 3, 0), 'petto': (-2, 2, 0), 'ps': (.01, .08, .16), 'ps_f': 22, 'pd_f': 0}),
    (0.95, {'bacino': (0, -.03, .01), 'ps': (0, 0, 0), 'ps_f': 0}),
    (1.10, {}),
], ritardi={'testa': 0.015})

# Il morso: si raccoglie con le braccia indietro, si butta addosso ad artigli aperti e azzanna; strattona e torna sui suoi piedi.
GESTI['mannaro:attacco_2'] = gesto(1.1, 'Head', [
    (0.00, {}),
    (0.13, {'bacino': (0, -.09, -.03), 'bacino_r': (-5, 0, 0), 'dorso': (-8, 0, 0), 'collo': (6, 0, 0), 'bs': (.55, -.80, -.10), 'vs': (.35, -.55, .55), 'bd': (.55, -.80, -.10), 'vd': (.35, -.55, .55)}),
    (0.33, {'bacino': (0, -.27, -.12), 'bacino_r': (-10, 0, 0), 'dorso': (-14, 0, 0), 'petto': (-4, 0, 0), 'collo': (16, 0, 0), 'testa': (12, 0, 0),
            'bs': (.70, -.40, -.60), 'vs': (.45, -.10, .70), 'bd': (.70, -.40, -.60), 'vd': (.45, -.10, .70), 'pd': (0, .03, .06), 'pd_f': 14}),
    (0.43, {'bacino': (0, -.12, .32), 'bacino_r': (-20, 0, 0), 'dorso': (-19, 0, 0), 'petto': (-12, 0, 0), 'collo': (20, 0, 0), 'testa': (16, 0, 0),
            'bs': (.85, .35, .50), 'vs': (-.15, .60, .80), 'bd': (.85, .35, .50), 'vd': (-.15, .60, .80), 'pd': (0, .06, .42), 'pd_f': 0, 'ps_f': 30}, 0.7),
    (0.52, {'bacino': (0, -.20, .33), 'bacino_r': (-22, 3, 0), 'dorso': (-20, 4, 0), 'petto': (-12, 4, 0), 'collo': (15, 6, 6), 'testa': (8, 8, 14),
            'bs': (.75, .15, .60), 'vs': (-.55, .45, .65), 'bd': (.75, .15, .60), 'vd': (-.55, .45, .65), 'pd': (0, 0, .46), 'ps_f': 34}),
    (0.63, {'bacino': (0, -.21, .25), 'bacino_r': (-16, -3, 0), 'dorso': (-14, -4, 0), 'petto': (-8, -4, 0), 'collo': (12, -6, -6), 'testa': (4, -9, -14),
            'bs': (.65, -.15, .65), 'vs': (-.45, .20, .80), 'bd': (.65, -.15, .65), 'vd': (-.45, .20, .80), 'pd': (0, 0, .46), 'ps_f': 26}),
    (0.76, {'bacino': (0, -.16, .16), 'bacino_r': (-8, 0, 0), 'dorso': (-8, 0, 0), 'petto': (-4, 0, 0), 'collo': (8, 0, 0), 'testa': (4, 0, 0),
            'bs': (.50, -.75, .30), 'vs': (.15, -.55, .75), 'bd': (.50, -.75, .30), 'vd': (.15, -.55, .75), 'pd': (0, 0, .46), 'ps_f': 8}),
    (0.88, {'bacino': (0, -.08, .06), 'bacino_r': (-3, 0, 0), 'dorso': (-3, 0, 0), 'pd': (0, .08, .20), 'pd_f': 22, 'ps_f': 0}),
    (0.99, {'bacino': (0, -.02, .01), 'pd': (0, 0, 0), 'pd_f': 0}),
    (1.10, {}),
], ritardi={'testa': 0.015})
GESTI['mannaro:lancio'] = varia(URLO, 1.9, 1.0, testa=1.6, collo=1.8)

# --- servo senza nome ---------------------------------------------------------------------------------------------------------------------------------
# La manata di un morto: il braccio pesa, se lo butta addosso con tutto il corpo e gli va dietro barcollando.
GESTI['servo:attacco'] = gesto(1.2, 'RightHand', [
    (0.00, {}),
    (0.15, {'bacino': (-.03, -.03, -.01), 'bacino_r': (-2, -6, 3), 'dorso': (-6, -8, 4), 'collo': (-6, 0, -8), 'testa': (-6, 4, -10), 'bd': (.60, -.75, -.25), 'vd': (.50, -.75, .10)}),
    (0.38, {'bacino': (-.05, -.06, -.07), 'bacino_r': (5, -18, 5), 'dorso': (8, -20, 6), 'petto': (6, -16, 4), 'collo': (-8, 14, -10), 'testa': (-10, 16, -14),
            'bd': (.70, .60, -.30), 'vd': (.35, .85, -.25), 'bs': (.25, -.95, .15), 'vs': (.10, -.95, .30), 'ps': (.01, .05, .20), 'ps_f': 8}),
    (0.49, {'bacino': (.02, -.13, .18), 'bacino_r': (-12, 14, -4), 'dorso': (-16, 18, -4), 'petto': (-12, 16, -2), 'collo': (4, -8, 8), 'testa': (10, -10, 10),
            'bd': (.05, -.05, 1.0), 'vd': (-.20, -.40, .90), 'bs': (.42, -.95, -.05), 'vs': (.28, -.90, .20), 'ps': (.01, 0, .34), 'ps_f': 0, 'pd_f': 22}, 0.8),
    (0.60, {'bacino': (.04, -.17, .22), 'bacino_r': (-16, 18, -4), 'dorso': (-20, 18, -3), 'petto': (-14, 14, -2), 'collo': (-2, -4, 10), 'testa': (2, -8, 14),
            'bd': (-.10, -.60, .75), 'vd': (-.45, -.75, .45), 'ps': (.01, 0, .34), 'pd_f': 30}),
    (0.78, {'bacino': (.02, -.12, .15), 'bacino_r': (-11, 9, -1), 'dorso': (-14, 9, 0), 'petto': (-10, 7, 0), 'collo': (-6, 0, 4), 'testa': (-6, -2, 6),
            'bd': (.10, -.85, .45), 'vd': (-.10, -.90, .40), 'bs': (.32, -.95, .10), 'vs': (.18, -.90, .35), 'ps': (.01, 0, .34), 'pd_f': 14}),
    (0.95, {'bacino': (0, -.06, .05), 'bacino_r': (-4, 2, 0), 'dorso': (-5, 2, 0), 'petto': (-3, 1, 0), 'ps': (0, .06, .15), 'ps_f': 20, 'pd_f': 0}),
    (1.07, {'bacino': (0, -.02, .01), 'ps': (0, 0, 0), 'ps_f': 0}),
    (1.20, {}),
], ritardi={'testa': 0.03, 'vd': 0.01})

# Si butta addosso con le due mani e morde.
GESTI['servo:attacco_2'] = gesto(1.2, 'Head', [
    (0.00, {}),
    (0.16, {'bacino': (0, -.04, -.03), 'bacino_r': (3, 0, 3), 'dorso': (4, 3, 3), 'collo': (-8, 0, 6), 'testa': (-10, 0, 10), 'bs': (.35, -.85, .25), 'vs': (.10, -.60, .75), 'bd': (.35, -.85, .25), 'vd': (.10, -.60, .75)}),
    (0.38, {'bacino': (0, -.10, -.12), 'bacino_r': (6, 0, -3), 'dorso': (9, 0, -3), 'petto': (7, 0, 0), 'collo': (8, 0, -4), 'testa': (12, 0, -8),
            'bs': (.55, .05, .75), 'vs': (.10, .85, .35), 'bd': (.60, -.10, .70), 'vd': (.10, .80, .45), 'pd': (0, .04, .10), 'pd_f': 10}),
    (0.49, {'bacino': (0, -.11, .22), 'bacino_r': (-16, 0, 0), 'dorso': (-18, 0, 0), 'petto': (-12, 0, 0), 'collo': (12, 0, 0), 'testa': (18, 0, 6),
            'bs': (.30, .60, .80), 'vs': (-.10, .75, .80), 'bd': (.35, .50, .85), 'vd': (-.10, .65, .85), 'pd': (0, 0, .40), 'pd_f': 0, 'ps_f': 26}, 0.8),
    (0.60, {'bacino': (0, -.18, .24), 'bacino_r': (-20, 3, 2), 'dorso': (-22, 4, 3), 'petto': (-14, 3, 2), 'collo': (8, 4, 6), 'testa': (10, 8, 14),
            'bs': (.35, .30, .85), 'vs': (-.40, .50, .80), 'bd': (.40, .20, .85), 'vd': (-.40, .40, .85), 'pd': (0, 0, .40), 'ps_f': 32}),
    (0.78, {'bacino': (0, -.13, .16), 'bacino_r': (-12, 0, 0), 'dorso': (-14, 0, 0), 'petto': (-9, 0, 0), 'collo': (-6, -3, -3), 'testa': (-6, -4, -6),
            'bs': (.30, -.75, .50), 'vs': (0, -.75, .60), 'bd': (.30, -.80, .45), 'vd': (0, -.80, .55), 'pd': (0, 0, .40), 'ps_f': 12}),
    (0.95, {'bacino': (0, -.06, .05), 'bacino_r': (-4, 0, 0), 'dorso': (-5, 0, 0), 'petto': (-3, 0, 0), 'pd': (0, .06, .17), 'pd_f': 20, 'ps_f': 0}),
    (1.07, {'bacino': (0, -.02, .01), 'pd': (0, 0, 0), 'pd_f': 0}),
    (1.20, {}),
], ritardi={'testa': 0.03})
GESTI['servo:lancio'] = varia(URLO, 1.9, .9)

# --- sobbalzi e morti di chi sta su due gambe -----------------------------------------------------------------------------------------------------------
# Il busto si torce via dal colpo, un ginocchio cede appena.
SOBBALZO_DRITTO = gesto(0.5, None, [
    (0.00, {}),
    (0.10, {'bacino': (.03, -.05, -.05), 'bacino_r': (6, -6, 3), 'dorso': (7, -9, 4), 'petto': (6, -8, 3), 'collo': (-8, 8, 4), 'testa': (-10, 8, 6)}),
    (0.21, {'bacino': (.02, -.07, -.04), 'bacino_r': (1, -4, 2), 'dorso': (-3, -5, 2), 'petto': (-2, -4, 1), 'collo': (2, 3, 2), 'testa': (3, 3, 2)}),
    (0.50, {}),
], ritardi={})

# In avanti (golem, mannaro): incassa, le ginocchia cedono, resta un attimo in bilico e va giù di petto; un braccio finisce accanto alla testa.
FERMI = {'ps': (0, 0, 0), 'pd': (0, 0, 0), 'ps_s': 0, 'pd_s': 0, 'ps_f': 0, 'pd_f': 0}
MORTE_AVANTI = gesto(1.8, None, [
    (0.00, {}),
    (0.14, {'bacino': (0, -.04, -.05), 'bacino_r': (8, -5, 0), 'dorso': (8, -5, 0), 'petto': (6, -4, 0), 'collo': (8, 0, 0), 'testa': (10, 0, 0), 'bs': (.60, -.75, .10), 'vs': (.45, -.60, .55), 'bd': (.60, -.75, .10), 'vd': (.45, -.60, .55), **FERMI}),
    (0.50, {'bacino': (0, -.40, .06), 'bacino_r': (-4, 0, 2), 'dorso': (-14, 2, 3), 'petto': (-12, 2, 2), 'collo': (-10, 0, 0), 'testa': (-16, 0, 4), 'bs': (.50, -.80, .35), 'vs': (.20, -.45, .85), 'bd': (.55, -.80, .30), 'vd': (.25, -.50, .80), **FERMI}),
    (0.72, {'bacino': (0, -.46, .14), 'bacino_r': (-16, 4, 4), 'dorso': (-14, 3, 4), 'petto': (-10, 2, 3), 'collo': (-8, 4, 0), 'testa': (-12, 6, 4), 'bs': (.45, -.60, .60), 'vs': (.10, -.35, .90), 'bd': (.45, -.75, .45), 'vd': (.20, -.45, .85), **FERMI, 'ps_f': 12, 'pd_f': 12}),
    (1.00, {'bacino': (-.02, -.84, .40), 'bacino_r': (-86, 8, 6), 'dorso': (3, 3, 0), 'petto': (5, 3, 0), 'collo': (14, 12, 0), 'testa': (10, 16, 0), 'bs': (.75, .60, .10), 'vs': (.15, 1.0, .10), 'bd': (.60, -.80, .05), 'vd': (.35, -.90, .15),
            'ps': (.03, -.07, -.05), 'ps_s': 1, 'ps_f': 65, 'pd': (-.03, -.03, -.03), 'pd_s': 1, 'pd_f': 60}),
    (1.10, {'bacino_r': (-83, 8, 6), 'collo': (8, 14, 0), 'testa': (2, 18, 0)}),
    (1.22, {'bacino_r': (-87, 8, 6), 'dorso': (0, 3, 0), 'petto': (0, 3, 0), 'collo': (4, 16, 0), 'testa': (0, 20, 0), 'bs': (.79, .55, .16), 'vs': (.20, .97, .20)}),
    (1.80, {'bacino': (-.02, -.86, .40), 'bacino_r': (-88, 8, 6), 'dorso': (0, 3, 0), 'petto': (0, 3, 0), 'collo': (2, 17, 0), 'testa': (-2, 22, 0), 'bs': (.79, .55, .16), 'vs': (.20, .97, .20), 'bd': (.60, -.80, .02), 'vd': (.35, -.90, .08),
            'ps': (.04, -.08, -.06), 'ps_f': 72, 'pd': (-.04, -.04, -.04), 'pd_f': 68}),
], ritardi={}, resta=True, cade=[(0.62, 0), (1.00, 0), (1.10, .03), (1.22, 0), (1.8, 0)])

# All'indietro (yeti, servo): un passo a vuoto, si siede, il busto va giù e le braccia arrivano dopo.
MORTE_INDIETRO = gesto(1.8, None, [
    (0.00, {}),
    (0.14, {'bacino': (0, -.03, -.06), 'bacino_r': (6, 4, 0), 'dorso': (-8, 5, 0), 'petto': (-8, 4, 0), 'collo': (-10, 0, 0), 'testa': (-12, 0, 0), 'bs': (.55, -.70, .35), 'vs': (.10, -.40, .85), 'bd': (.55, -.70, .35), 'vd': (.10, -.40, .85), **FERMI}),
    (0.40, {'bacino': (.02, -.22, -.22), 'bacino_r': (10, 6, -3), 'dorso': (4, 5, -3), 'petto': (4, 3, 0), 'collo': (-6, 0, 0), 'testa': (-8, 4, 0), 'bs': (.75, -.35, .45), 'vs': (.35, .10, .90), 'bd': (.75, -.25, .50), 'vd': (.35, .20, .90), **FERMI}),
    (0.66, {'bacino': (.04, -.62, -.42), 'bacino_r': (26, 7, -4), 'dorso': (-8, 4, -3), 'petto': (-8, 2, 0), 'collo': (-14, 0, 0), 'testa': (-10, 4, 0), 'bs': (.70, -.20, .65), 'vs': (.20, .35, .85), 'bd': (.70, -.10, .65), 'vd': (.20, .45, .80), **FERMI}),
    (0.96, {'bacino': (.05, -.86, -.46), 'bacino_r': (84, 8, -5), 'dorso': (2, 2, 0), 'petto': (3, 0, 0), 'collo': (6, 6, 0), 'testa': (10, 10, 0), 'bs': (.90, .15, .15), 'vs': (.70, .45, .35), 'bd': (.85, -.45, .10), 'vd': (.55, -.60, .40),
            'ps': (.04, 0, 0), 'ps_s': 0, 'pd': (-.04, 0, 0), 'pd_s': 0}),
    (1.06, {'bacino_r': (80, 8, -5), 'collo': (-6, 8, 0), 'testa': (-6, 12, 0)}),
    (1.18, {'bacino_r': (86, 8, -5), 'dorso': (0, 2, 0), 'petto': (0, 0, 0), 'collo': (2, 10, 0), 'testa': (6, 16, 0), 'bs': (.90, .25, -.10), 'vs': (.75, .60, -.05), 'bd': (.85, -.50, -.10), 'vd': (.65, -.70, 0), 'ps': (.05, 0, .06), 'pd': (-.05, 0, .03)}),
    (1.45, {'ps': (.10, 0, .24), 'pd': (-.07, 0, .12)}),
    (1.80, {'bacino': (.05, -.88, -.46), 'bacino_r': (87, 8, -5), 'dorso': (0, 2, 0), 'petto': (0, 0, 0), 'collo': (2, 12, 0), 'testa': (6, 20, 0), 'bs': (.90, .25, -.12), 'vs': (.75, .60, -.08), 'bd': (.85, -.50, -.12), 'vd': (.65, -.70, -.05),
            'ps': (.10, 0, .25), 'ps_s': 0, 'pd': (-.07, 0, .13), 'pd_s': 0}),
], ritardi={}, resta=True, cade=[(0.50, 0), (0.96, 0), (1.06, .03), (1.18, 0), (1.8, 0)])
for _s, _m, _f in (('golem', MORTE_AVANTI, .75), ('yeti', MORTE_INDIETRO, .85), ('mannaro', specchia(MORTE_AVANTI), 1.0), ('servo', specchia(MORTE_INDIETRO), 1.25)):
    GESTI[_s + ':colpito'] = varia(SOBBALZO_DRITTO, .5, _f)
    GESTI[_s + ':morte'] = _m
GESTI['golem:morte'] = varia(MORTE_AVANTI, 2.0)
# (il mannaro è più smilzo: coi numeri del golem il braccio e i piedi restavano sospesi a una spanna da terra)
GESTI['mannaro:morte'] = varia(specchia(ritocca(MORTE_AVANTI, 1.22, bs=(.76, .58, .22), vs=(.20, .97, .28), ps=(.04, -.08, .05), ps_f=30, pd=(-.04, -.04, .07), pd_f=26)), 1.6)


# ------------------------------------------------------------------ dai gesti alle ossa
# Le specie nate sulle ossa di un'altra fanno i suoi gesti finché qui non hanno i loro.
for _nuova, _come in andature.COME.items():
    for _n in [n for n in GESTI if n.startswith(_come + ':')]:
        GESTI.setdefault(_nuova + _n[len(_come):], GESTI[_n])

COLORI = {'lupo': (176, 178, 186), 'cinghiale': (150, 118, 92), 'orso': (120, 92, 74), 'tigre': (222, 160, 92), 'scimmia': (170, 140, 104), 'sciacallo': (206, 158, 104), 'volpe': (222, 142, 78)}


def tempi_di(g):
    return np.linspace(0, g['dura'], int(round(g['dura'] * FPS)) + 1)


def muovi(corpo, g, tempi):
    c = comandi(g['pose'], tempi, corpo.quali, g['ritardi'], g['resta'])
    c['fauci'] = curva(g['fauci'] or [(0, 0)], tempi)
    if g['cade']:
        da, tocca = g['cade'][0][0], g['cade'][1][0]
        salto = curva(g['cade'], tempi)
        quanto = np.clip((tempi - da) / (tocca - da), 0, 1); quanto = quanto * quanto
        for _ in range(3):                                          # le zampe seguono il corpo: due o tre giri e il punto più basso sta a terra
            sotto = np.partition(corpo.sk.pelle_mossa(corpo.sk.globali(*corpo.muovi(c)))[0][:, corpo.regge, 1], corpo.affonda, 1)[:, corpo.affonda] - corpo.suolo
            manca = salto - sotto / corpo.H
            c['bacino'][:, 1] += np.where(manca > 0, manca * np.clip((tempi - da) / 0.08, 0, 1), manca * quanto)
    return corpo.muovi(c)


def misura(corpo, g):
    """dura, a segno, libero; la punta che colpisce lungo il gesto (per i fogli)."""
    sk = corpo.sk
    tt = tempi_di(g)
    t, r, s = muovi(corpo, g, tt)
    fitti = np.arange(0, g['dura'] + 1e-6, 1 / 240)
    dove = fitti / tt[1]
    k = np.clip(dove.astype(int), 0, len(tt) - 2); u = np.clip(dove - k, 0, 1)[:, None, None]
    q = r[k] * (1 - u) + np.where(np.sum(r[k] * r[k + 1], -1, keepdims=True) < 0, -1, 1) * r[k + 1] * u
    q /= np.linalg.norm(q, axis=-1, keepdims=True)
    G = sk.globali(t[k] * (1 - u) + t[k + 1] * u, q, s[k])
    esito = {'dura': g['dura'], 'scivola': corpo.scivola}
    if g['colpisce']:
        o = corpo.i[g['colpisce']]
        punto = np.einsum('fab,b->fa', G[:, o], np.append(corpo.punta(g['colpisce']), 1))[:, :3]
        punto = (sk.sopra[:3, :3] @ punto.T).T + sk.sopra[:3, 3]
        k = [len(p) > 2 for p in g['pose']].index(True)
        a, veloce = a_segno(punto, fitti, g['pose'][k - 1][0], g['pose'][k][0])
        esito.update(segno=a, veloce=veloce, punto=punto)
        if g['colpisce'] in ('paw_fL', 'paw_fR'):                                      # quali zampe davanti stacca da terra: chi attacca correndo non le fa correre
            y = {z: G[:int((a + 0.03) * 240), corpo.i[z], 1, 3] for z in ('paw_fL', 'paw_fR')}
            esito['alza'] = [z for z in y if y[z].max() - y[z][0] > 0.5 * corpo.H]
    esito['G'] = G
    return esito


def istanti_di(g, segno, quanti):
    """Gli istanti da guardare: fitti attorno al colpo, larghi dove il gesto si ricompone."""
    if segno is None:
        return np.linspace(0, g['dura'], quanti), None
    c = [p[0] for p in g['pose']][[len(p) > 2 for p in g['pose']].index(True) - 1]
    prima = quanti // 3
    tt = list(np.linspace(0, c, prima)) + [(c + segno) / 2, segno, segno + 0.05, segno + 0.12]
    tt += list(np.linspace(segno + 0.12, g['dura'], quanti - len(tt) + 1)[1:])
    return np.array(tt), prima + 1


VISTE = (90, 150, 30)               # di lato, di tre quarti da dietro, di tre quarti di fronte (chi gioca vede arrivare i mostri così)


def foglio(corpo, nome, g, dove, istanti=12, viste=VISTE):
    from PIL import Image
    m = misura(corpo, g)
    tt, k0 = istanti_di(g, m.get('segno'), istanti)
    G = m['G'][np.clip(np.round(tt * 240).astype(int), 0, len(m['G']) - 1)]
    sc = ['%.2f' % x + ('  A SEGNO' if k == k0 else '') for k, x in enumerate(tt)]
    pezzi = [disegna(corpo.sk, G, COLORI.get(nome.split(':')[0], (180, 170, 160)), yaw, scritte=sc, largo=corpo.H * corpo.largo, avanti=corpo.H * 0.3, misura=(330, 250),
                     punta=None if k0 is None else (m['punto'][int(round(m['segno'] * 240))], k0), scie=m.get('punto')) for yaw in viste]
    f = Image.new('RGB', (pezzi[0].width, sum(p.height for p in pezzi)))
    y = 0
    for p in pezzi:
        f.paste(p, (0, y)); y += p.height
    os.makedirs(dove, exist_ok=True)
    f.save(os.path.join(dove, nome.replace(':', '_') + '.png'))
    v = corpo.sk.pelle_mossa(m['G'][::4])[0][:, corpo.regge]
    print('%-26s dura %.2f  a segno %.3f (%.1f m/s)  sotto terra %.1f cm%s' % (
        nome, g['dura'], m.get('segno', -1), m.get('veloce', 0), max(0, corpo.suolo - v[..., 1].min()) * 100,
        ''.join('  ! %s non ci arriva: %.0f cm a %.2f' % (z, x * 100, k / FPS) for z, (x, k) in m['scivola'].items())))


def foglio_andatura(corpo, nome, a, dove, istanti=12, viste=VISTE, misura=(330, 250), colonne=6):
    """Lo stesso per il passo e la corsa: un ciclo a istanti uguali, col terreno che scorre sotto (una zampa piantata sta sempre sulla stessa riga)."""
    from PIL import Image
    tempi, pose, c = andature.ciclo(corpo, a, ZAMPE); dura = tempi[-1]; tt = np.arange(istanti) / istanti * dura
    k = np.clip((tt / tempi[1]).astype(int), 0, len(tempi) - 2); u = (tt / tempi[1] - k)[:, None, None]; t, r, s = pose
    q = r[k] * (1 - u) + np.where(np.sum(r[k] * r[k + 1], -1, keepdims=True) < 0, -1, 1) * r[k + 1] * u
    G = corpo.sk.globali(t[k] * (1 - u) + t[k + 1] * u, q / np.linalg.norm(q, axis=-1, keepdims=True), s[k])
    pezzi = [disegna(corpo.sk, G, COLORI.get(nome.split(':')[0].split('_')[0], (180, 170, 160)), yaw, scritte=['%.2f' % x for x in tt / dura], largo=corpo.H * corpo.largo, avanti=corpo.H * 0.1,
                     misura=misura, colonne=colonne, scorre=a['va'] * tt) for yaw in viste]
    f = Image.new('RGB', (pezzi[0].width, sum(p.height for p in pezzi)))
    for i, p in enumerate(pezzi):
        f.paste(p, (0, sum(x.height for x in pezzi[:i])))
    os.makedirs(dove, exist_ok=True); f.save(os.path.join(dove, nome.replace(':', '_') + '.png')); racconta(corpo, nome, a, tempi, pose, True)


def racconta(corpo, nome, a, tempi, pose, tutto=False):
    """Una riga coi numeri che contano; con `tutto` anche zampa per zampa (affonda/scivola in centimetri, quanta parte del ciclo sta a terra)."""
    e = andature.esamina(corpo, tempi, pose, a['va'], ZAMPE); giu, via = (100 * max(x[i] for x in e.values()) for i in (0, 1))
    print('  %-24s %.3f s a %.1f m/s, falcata %.2f m  affonda %.1f cm, scivola %.1f cm%s%s%s%s' % (nome, tempi[-1], a['va'], a['va'] * tempi[-1], giu, via,
        '  (%s)' % '  '.join('%s %.1f/%.1f, a terra il %.0f%%' % (z, 100 * x[0], 100 * x[1], 100 * x[2]) for z, x in e.items()) if tutto else '',
        ''.join('  %s abbassate di %.1f cm' % (k, -100 * x * corpo.H) for k, x in corpo.cala.items() if x),
        ''.join('  ! %s non ci arriva: %.1f cm al quadro %d' % (z, 100 * x, k) for z, (x, k) in corpo.scivola.items()),
        '  ! NON VA' if giu > 2 or via > 6 or min(x[2] for x in e.values()) < .12 else ''))


FILE = {'mostri': 'client/assets/modelli/mostri.glb', 'animali': 'client/assets/animali.glb'}
CREATURE = ('golem', 'yeti', 'mannaro', 'servo')
FILE.update({c: 'client/assets/modelli/creatura_%s.glb' % c for c in CREATURE})


def corpo_di(famiglia, glb, file=''):
    """Il corpo da muovere, dal file aperto; il nome delle sue azioni nel file comincia con `famiglia:` nei file con più bestie."""
    if famiglia in CREATURE:
        return Creatura(glb.scheletro('scheletro'))
    return Quadrupede(glb.scheletro(famiglia + '_scheletro'), famiglia + ':fermo', SCARTO if file == 'mostri' and andature.di(famiglia) else 0.0)


MISURE = 'godot/dati/gesti_bestie.json'


def scrivi_tutto(prova=False):
    """Rifà tutti i gesti dentro i .glb e le loro misure. Prima di scrivere controlla che il resto del file esca uguale; con `prova` non scrive nulla e
    dice se quello che c'è è già così. Rende True se era tutto a posto."""
    import tempfile
    misure, uguali = {}, True
    for f, percorso in FILE.items():
        percorso = os.path.join(RADICE, percorso)
        glb = Glb(percorso)
        prima = glb.impronta()
        azioni = glb.nomi_animazioni()
        corpi, mie = {}, []
        for nome, g in GESTI.items():
            fam, azione = nome.split(':')
            if (fam != f) if (fam in CREATURE or f in CREATURE) else (fam + ':fermo' not in azioni):
                continue
            if fam not in corpi:
                corpi[fam] = corpo_di(fam, glb, f)
            corpo = corpi[fam]
            tt = tempi_di(g)
            nel_file = azione if fam in CREATURE else nome
            mie.append('azione ' + nel_file)
            glb.metti(nel_file, corpo.sk, tt, *muovi(corpo, g, tt))
            m = misura(corpo, g)
            riga = {'dura': round(g['dura'], 3), 'segni': []}
            if g['colpisce']:
                riga.update(segni=[round(m['segno'], 3)], libero=round(min(g['dura'], m['segno'] + 0.35), 3), osso=g['colpisce'],
                            punta=[round(float(x), 3) for x in corpo.punta(g['colpisce'])])
            if g['tieni']:
                riga['tieni'] = [round(x, 3) for x in g['tieni']]
            if 'alza' in m:
                riga['alza'] = m['alza']
            if nome in misure and any(abs(x - y) > 0.01 for x, y in zip(misure[nome]['segni'], riga['segni'])):       # la stessa specie nei due file
                print('  attenzione, %s arriva a segno in un altro istante in %s: %s / %s' % (nome, f, misure[nome]['segni'], riga['segni']))
            misure.setdefault(nome, riga)
        for fam, corpo in corpi.items() if f == 'mostri' else ():
            for nome, a in andature.di(fam).items():
                tempi, pose, c = andature.ciclo(corpo, a, ZAMPE); mie.append('azione ' + nome)
                glb.metti(nome, corpo.sk, tempi, *pose); misure[nome] = {'dura': round(float(tempi[-1]), 4), 'va': a['va']}
                racconta(corpo, nome, a, tempi, pose)
            if not corpo.scarto:
                print('  attenzione, %s non ha righe in andature.py: passo e corsa restano quelli del file' % fam)
        for fam, corpo in corpi.items():
            if f == 'mostri' and corpo.scarto:                                          # (le azioni di Blender: la spalla torna al suo posto anche lì)
                mie.append('azione %s:fermo' % fam)
                for osso in ('leg_fL_up', 'leg_fR_up'):
                    glb.posa_osso(fam + ':fermo', corpo.sk, osso, corpo.sk.t0[corpo.i[osso]] + SCARTO)
            for azione, chiavi in {**FAUCI, **FAUCI_DI.get(fam, {})}.items() if 'jaw' in corpo.sk.indice else ():
                glb.metti_osso('%s:%s' % (fam, azione), corpo.sk, 'jaw', lambda tt, dura: mat_q(corpo.R[corpo.i['head']].T @ giro(0, curva([(x * dura, y) for x, y in chiavi], tt)) @ corpo.R[corpo.i['jaw']]))
                mie.append('azione %s:%s' % (fam, azione))
            mie += ['azione ' + n for n in orecchie.scrivi(glb, fam, corpo, misure)]     # (per ultime: sentono come si muove la testa)
        for ciclo in ('passo', 'corsa') if f in CREATURE else ():
            manca = glb.chiudi_ciclo(ciclo)
            if manca >= 1.0:
                mie.append('azione ' + ciclo)
                print('  %s:%s non si chiudeva: mancavano %.0f gradi, un fotogramma' % (f, ciclo, manca))
        fd, nuovo = tempfile.mkstemp(suffix='.glb', dir=os.path.dirname(percorso)); os.close(fd)
        try:
            glb.scrivi(nuovo)
            dopo = Glb(nuovo).impronta()
            cambiati = Glb.differenze(prima, dopo)
            estranei = [x for x in cambiati if x not in mie]
            assert not estranei, 'non doveva cambiare: %s' % estranei
            stesso = not cambiati
            uguali = uguali and stesso
            print('%-28s %d gesti, %s; il resto è identico (%d pezzi)' % (os.path.relpath(percorso, RADICE), len(mie), 'già così' if stesso else '%d cambiati' % len(cambiati), len(dopo) - len(mie)))
            if not prova and not stesso:
                os.chmod(nuovo, os.stat(percorso).st_mode & 0o777)
                os.replace(nuovo, percorso)
        finally:
            if os.path.exists(nuovo):
                os.remove(nuovo)
    testo = '{\n' + ',\n'.join('\t%s: %s' % (json.dumps(k), json.dumps(v)) for k, v in misure.items()) + '\n}\n'
    dove = os.path.join(RADICE, MISURE)
    prima = open(dove).read() if os.path.exists(dove) else ''
    if prova:
        uguali = uguali and prima == testo
        print('%s: %s' % (MISURE, 'già così' if prima == testo else 'diverso'))
    else:
        open(dove, 'w').write(testo)
        print('%s: %d gesti misurati' % (MISURE, len(misure)))
    return uguali


def main():
    arg = [a for a in sys.argv[1:] if not a.startswith('--')]
    opz = dict((a[2:].split('=', 1) + [''])[:2] for a in sys.argv[1:] if a.startswith('--'))
    if 'foglio' in opz:
        aperti, corpi = {}, {}
        for nome in arg or GESTI:
            fam = nome.split(':')[0]
            f = fam if fam in CREATURE else (opz.get('file') or ('animali' if fam == 'cavallo' else 'mostri'))
            if f not in aperti:
                aperti[f] = Glb(os.path.join(RADICE, FILE[f]))
            if fam not in CREATURE and fam + ':fermo' not in aperti[f].nomi_animazioni():
                continue
            if fam not in corpi:
                corpi[fam] = corpo_di(fam, aperti[f], f)
            come = int(opz.get('istanti') or 12), [float(x) for x in opz['viste'].split(',')] if 'viste' in opz else VISTE
            if nome in andature.di(fam):
                foglio_andatura(corpi[fam], nome, andature.di(fam)[nome], opz['foglio'], *come, *(tuple(int(x) for x in opz['misura'].split('x')), int(opz.get('colonne') or 6)) if 'misura' in opz else ())
            else:
                foglio(corpi[fam], nome, GESTI[nome], opz['foglio'], *come)
    elif 'controlla' in opz:
        sys.exit(0 if scrivi_tutto(prova=True) else 1)
    else:
        scrivi_tutto()


if __name__ == '__main__':
    main()
