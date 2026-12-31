"""Gli attrezzi di bestie.py e di effetti/belve.py: leggere un .glb e riscriverlo cambiando SOLO le animazioni (o una mesh sola), muovere le ossa,
disegnare un foglio di prova.

Il resto del file (nodi, mesh, pelli, materiali, immagini, animazioni non toccate) esce uguale, byte per byte: `Glb.differenze` lo controlla.
Spazio dei modelli: Y in alto, le figure guardano verso +Z, +X è la loro sinistra. Quaternioni (x, y, z, w) come nel glTF.
"""
import json
import struct

import numpy as np

TIPI = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
QUANTI = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


# ------------------------------------------------------------------ rotazioni
def q_mat(q):
    """Quaternioni (…, 4) → matrici (…, 3, 3)."""
    q = np.asarray(q, float)
    x, y, z, w = q[..., 0], q[..., 1], q[..., 2], q[..., 3]
    m = np.empty(q.shape[:-1] + (3, 3))
    m[..., 0, 0] = 1 - 2 * (y * y + z * z); m[..., 0, 1] = 2 * (x * y - z * w); m[..., 0, 2] = 2 * (x * z + y * w)
    m[..., 1, 0] = 2 * (x * y + z * w); m[..., 1, 1] = 1 - 2 * (x * x + z * z); m[..., 1, 2] = 2 * (y * z - x * w)
    m[..., 2, 0] = 2 * (x * z - y * w); m[..., 2, 1] = 2 * (y * z + x * w); m[..., 2, 2] = 1 - 2 * (x * x + y * y)
    return m


def mat_q(m):
    """Matrici di rotazione (n, 3, 3) → quaternioni (n, 4), col segno che resta dalla stessa parte da un fotogramma all'altro."""
    m = np.asarray(m, float)
    fuori = np.empty((len(m), 4))
    for i, a in enumerate(m):
        t = a[0, 0] + a[1, 1] + a[2, 2]
        if t > 0:
            s = np.sqrt(t + 1.0) * 2
            q = [(a[2, 1] - a[1, 2]) / s, (a[0, 2] - a[2, 0]) / s, (a[1, 0] - a[0, 1]) / s, 0.25 * s]
        elif a[0, 0] > a[1, 1] and a[0, 0] > a[2, 2]:
            s = np.sqrt(1.0 + a[0, 0] - a[1, 1] - a[2, 2]) * 2
            q = [0.25 * s, (a[0, 1] + a[1, 0]) / s, (a[0, 2] + a[2, 0]) / s, (a[2, 1] - a[1, 2]) / s]
        elif a[1, 1] > a[2, 2]:
            s = np.sqrt(1.0 + a[1, 1] - a[0, 0] - a[2, 2]) * 2
            q = [(a[0, 1] + a[1, 0]) / s, 0.25 * s, (a[1, 2] + a[2, 1]) / s, (a[0, 2] - a[2, 0]) / s]
        else:
            s = np.sqrt(1.0 + a[2, 2] - a[0, 0] - a[1, 1]) * 2
            q = [(a[0, 2] + a[2, 0]) / s, (a[1, 2] + a[2, 1]) / s, 0.25 * s, (a[1, 0] - a[0, 1]) / s]
        q = np.array(q) / np.linalg.norm(q)
        if i and np.dot(q, fuori[i - 1]) < 0:
            q = -q
        fuori[i] = q
    return fuori


def giro(asse, gradi):
    """Rotazione di `gradi` (numero o serie) attorno a un asse: 0 = X, 1 = Y, 2 = Z."""
    a = np.radians(np.asarray(gradi, float))
    c, s = np.cos(a), np.sin(a)
    m = np.zeros(a.shape + (3, 3))
    i, j = [(1, 2), (2, 0), (0, 1)][asse]
    m[..., asse, asse] = 1
    m[..., i, i] = c; m[..., j, j] = c; m[..., i, j] = -s; m[..., j, i] = s
    return m


def fra_due(a, b, quanto):
    """Da una rotazione all'altra: quanto = 0 → a, 1 → b (serie di matrici)."""
    qa, qb = mat_q(a), mat_q(b)
    k = np.clip(np.asarray(quanto, float), 0, 1)[:, None]
    d = np.sum(qa * qb, axis=1, keepdims=True)
    qb = np.where(d < 0, -qb, qb); d = np.clip(np.abs(d), 0, 1)
    ang = np.arccos(d); s = np.sin(ang)
    q = np.where(s < 1e-5, qa * (1 - k) + qb * k, (np.sin((1 - k) * ang) * qa + np.sin(k * ang) * qb) / np.where(s < 1e-5, 1, s))
    return q_mat(q / np.linalg.norm(q, axis=1, keepdims=True))


def unito(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


# ------------------------------------------------------------------ lo scheletro
class Scheletro:
    """Le ossa di una pelle del file, nell'ordine padre → figlio, con la posa di riposo e quella di partenza (`fermo`, primo fotogramma)."""

    def __init__(self, glb, pelle):
        j = glb.j
        self.glb = glb
        self.pelle = pelle
        self.nome = pelle['name']
        giunti = pelle['joints']
        padre = {c: i for i, n in enumerate(j['nodes']) for c in n.get('children', [])}
        prof = {}
        for g in giunti:
            k, p = g, 0
            while k in padre:
                k = padre[k]; p += 1
            prof[g] = p
        self.nodi = sorted(giunti, key=lambda g: (prof[g], giunti.index(g)))
        # Blender aggiunge «.001» quando due scheletri hanno ossa con lo stesso nome; nel file i nomi restano quelli nudi
        self.nomi = [j['nodes'][g]['name'] for g in self.nodi]
        self.indice = {n: i for i, n in enumerate(self.nomi)}
        self.padri = [self.nodi.index(padre[g]) if padre.get(g) in giunti else -1 for g in self.nodi]
        self.t0 = np.array([j['nodes'][g].get('translation', [0, 0, 0]) for g in self.nodi], float)
        self.r0 = np.array([j['nodes'][g].get('rotation', [0, 0, 0, 1]) for g in self.nodi], float)
        self.s0 = np.array([j['nodes'][g].get('scale', [1, 1, 1]) for g in self.nodi], float)
        # il nodo che regge lo scheletro (nelle creature importate è scalato: ossa in centimetri)
        r = padre.get(self.nodi[0])
        self.sopra = np.eye(4)
        while r is not None:
            n = j['nodes'][r]
            m = np.eye(4)
            m[:3, :3] = q_mat(n.get('rotation', [0, 0, 0, 1])) * np.array(n.get('scale', [1, 1, 1]), float)
            m[:3, 3] = n.get('translation', [0, 0, 0])
            self.sopra = m @ self.sopra
            r = padre.get(r)
        ibm = glb.accessor(pelle['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
        self.ibm = np.array([ibm[giunti.index(g)] for g in self.nodi])
        self.ordine_pelle = [self.nodi.index(g) for g in giunti]
        self.base_t, self.base_r, self.base_s = self.t0.copy(), self.r0.copy(), self.s0.copy()

    def parti_da(self, azione, a=0.0):
        """La posa di partenza (e d'arrivo) dei gesti: quella dell'azione all'istante `a`."""
        t, r, s = self.posa(azione, np.array([a]))
        self.base_t, self.base_r, self.base_s = t[0], r[0], s[0]

    def posa(self, azione, tempi):
        """Un'azione del file ai tempi dati, come la suona il motore: (F, J, 3), (F, J, 4), (F, J, 3)."""
        f = len(tempi)
        t = np.repeat(self.base_t[None], f, 0); r = np.repeat(self.base_r[None], f, 0); s = np.repeat(self.base_s[None], f, 0)
        an = self.glb.animazione(azione)
        for c in an['channels']:
            nodo = c['target'].get('node')
            if nodo not in self.nodi:
                continue
            i = self.nodi.index(nodo)
            sm = an['samplers'][c['sampler']]
            k = self.glb.accessor(sm['input']).astype(float).ravel(); v = self.glb.accessor(sm['output']).astype(float)
            j = np.clip(np.searchsorted(k, tempi, side='right') - 1, 0, max(0, len(k) - 2))
            if len(k) == 1:
                out = np.repeat(v, f, 0)
            else:
                u = np.clip((tempi - k[j]) / (k[j + 1] - k[j]), 0, 1)[:, None]
                a, b = v[j], v[j + 1]
                if sm.get('interpolation', 'LINEAR') == 'STEP':
                    out = np.where(u >= 1, b, a)
                elif c['target']['path'] == 'rotation':
                    d = np.sum(a * b, 1, keepdims=True); b = np.where(d < 0, -b, b); d = np.clip(np.abs(d), 0, 1)
                    ang = np.arccos(d); si = np.sin(ang)
                    out = np.where(si < 1e-4, a * (1 - u) + b * u, (np.sin((1 - u) * ang) * a + np.sin(u * ang) * b) / np.where(si < 1e-4, 1, si))
                else:
                    out = a * (1 - u) + b * u
            {'translation': t, 'rotation': r, 'scale': s}[c['target']['path']][:, i] = out
        return t, r, s

    def globali(self, t, r, s):
        """Le trasformazioni delle ossa nello spazio dello scheletro: (F, J, 4, 4)."""
        f = len(t)
        loc = np.zeros((f, len(self.nodi), 4, 4)); loc[..., 3, 3] = 1
        loc[..., :3, :3] = q_mat(r) * s[..., None, :]
        loc[..., :3, 3] = t
        g = np.empty_like(loc)
        for i, p in enumerate(self.padri):
            g[:, i] = loc[:, i] if p < 0 else g[:, p] @ loc[:, i]
        return g

    def pelle_grezza(self):
        """I vertici com'è scritta la figura, le quattro ossa di ognuno coi loro pesi, e l'osso che lo comanda."""
        j = self.glb.j; i_pelle = j['skins'].index(self.pelle); punti, ossa, pesi = [], [], []
        for n in j['nodes']:
            if n.get('skin') == i_pelle and 'mesh' in n:
                for p in j['meshes'][n['mesh']]['primitives']:
                    a = p['attributes']; punti.append(self.glb.accessor(a['POSITION']).astype(float))
                    ossa.append(np.array(self.ordine_pelle)[self.glb.accessor(a['JOINTS_0']).astype(int)]); pesi.append(self.glb.accessor(a['WEIGHTS_0']).astype(float))
        punti, ossa, pesi = (np.concatenate(x) for x in (punti, ossa, pesi))
        return punti, ossa, pesi, ossa[np.arange(len(punti)), pesi.argmax(1)]

    def pelle_di(self, g, punti, ossa, pesi):
        """Questi vertici soli nelle pose `g`: (F, V, 3)."""
        m = self.sopra @ g @ self.ibm; vh = np.concatenate([punti, np.ones((len(punti), 1))], 1); out = np.zeros((len(g), len(punti), 3))      # (F, J, 4, 4)
        for k in range(4):
            out += pesi[None, :, k, None] * np.einsum('fvab,vb->fva', m[:, ossa[:, k]], vh)[..., :3]
        return out

    def pelle_mossa(self, g):
        """I vertici di tutta la figura nelle pose `g`: (F, V, 3), con triangoli e osso che comanda ogni vertice."""
        j = self.glb.j; i_pelle = j['skins'].index(self.pelle); tri, base = [], 0
        for n in j['nodes']:
            if n.get('skin') == i_pelle and 'mesh' in n:
                for p in j['meshes'][n['mesh']]['primitives']:
                    tri.append(self.glb.accessor(p['indices']).astype(int).reshape(-1, 3) + base); base += j['accessors'][p['attributes']['POSITION']]['count']
        punti, ossa, pesi, capi = self.pelle_grezza()
        return self.pelle_di(g, punti, ossa, pesi), np.concatenate(tri), capi

    def che_regge(self):
        """Quali vertici di `pelle_mossa` tengono su il corpo quando è a terra. Nelle bestie scolpite il pelo si schiaccia e la coda si adagia: restano pelle,
        unghie e denti (la metà in punta di una ciocca effetti/belve.py la scrive nell'opacità del colore), e il mezzo per cento più basso affonda nell'erba
        (l'orecchio, un dito). Nelle altre figure tutti. Rende (quali, quanti possono affondare)."""
        j = self.glb.j; i_pelle = j['skins'].index(self.pelle); fuori = []; molle = False
        for n in j['nodes']:
            if n.get('skin') == i_pelle and 'mesh' in n:
                for p in j['meshes'][n['mesh']]['primitives']:
                    a = p['attributes']; si = np.ones(j['accessors'][a['POSITION']]['count'], bool)
                    if 'COLOR_0' in a:
                        molle = True; punta = self.glb.accessor(a['COLOR_0'])[:, 3]; w = self.glb.accessor(a['WEIGHTS_0'])
                        capo = np.array(self.ordine_pelle)[self.glb.accessor(a['JOINTS_0']).astype(int)][np.arange(len(w)), w.argmax(1)]
                        si = ((punta < .62) | (punta > .995)) & ~np.isin(capo, [self.indice[x] for x in ('tail1', 'tail2') if x in self.indice])
                    fuori.append(si)
        fuori = np.concatenate(fuori)
        return fuori, int(fuori.sum() * .005) if molle else 0


# ------------------------------------------------------------------ il file
class Glb:
    def __init__(self, percorso):
        self.percorso = str(percorso)
        d = open(percorso, 'rb').read()
        magia, versione, lungo = struct.unpack('<4sII', d[:12])
        assert magia == b'glTF' and versione == 2 and lungo == len(d), 'non è un .glb: %s' % percorso
        n, tipo = struct.unpack('<I4s', d[12:20]); assert tipo == b'JSON'
        self.j = json.loads(d[20:20 + n])
        o = 20 + n
        nb, tipo = struct.unpack('<I4s', d[o:o + 8]); assert tipo == b'BIN\0'
        self.b = d[o + 8:o + 8 + nb]
        self.nuovi = {}                    # accessor aggiunti: indice → tabella
        self.mete = {}                     # di quelli delle mesh: vertici (34962) o indici (34963)
        self._letti = {}

    def grezzo(self, i):
        """I byte di un accessor, com'è nel file (serve a confrontare)."""
        if i in self.nuovi:
            return self.nuovi[i].tobytes()
        a = self.j['accessors'][i]; v = self.j['bufferViews'][a['bufferView']]
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        return self.b[o:o + a['count'] * QUANTI[a['type']] * np.dtype(TIPI[a['componentType']]).itemsize]

    def accessor(self, i):
        if i in self._letti:
            return self._letti[i]
        a = self.j['accessors'][i]
        assert 'sparse' not in a and 'byteStride' not in self.j['bufferViews'][a.get('bufferView', 0)], 'accessor non previsto'
        x = np.frombuffer(self.grezzo(i), TIPI[a['componentType']]).reshape(a['count'], QUANTI[a['type']])
        if a.get('normalized'):
            x = x.astype(float) / np.iinfo(TIPI[a['componentType']]).max
        self._letti[i] = x
        return x

    def scheletro(self, nome):
        """Lo scheletro della pelle con quel nome (o la prima, se il file ne ha una sola)."""
        for p in self.j['skins']:
            if p['name'] == nome or len(self.j['skins']) == 1:
                return Scheletro(self, p)
        raise KeyError(nome)

    def animazione(self, nome):
        for a in self.j['animations']:
            if a['name'] == nome:
                return a
        raise KeyError(nome)

    def nomi_animazioni(self):
        return [a['name'] for a in self.j['animations']]

    def _aggiungi(self, x, tipo, limiti=False):
        x = np.asarray(x, np.float32)
        a = {'componentType': 5126, 'count': len(x), 'type': tipo}
        if limiti:
            a['max'] = [float(x.max())]; a['min'] = [float(x.min())]
        self.j['accessors'].append(a)
        i = len(self.j['accessors']) - 1
        self.nuovi[i] = x
        return i

    def metti(self, nome, sk, tempi, t, r, s):
        """Scrive un'animazione intera (tutte le ossa: spostamento, rotazione, scala): sostituisce quella con lo stesso nome o si mette in coda.
        Quello che non si muove è scritto a due chiavi, come fa Blender."""
        lin = self._aggiungi(tempi, 'SCALAR', True)
        due = self._aggiungi([tempi[0], tempi[-1]], 'SCALAR', True)
        canali, camp = [], []
        for i, nodo in enumerate(sk.nodi):
            for dove, x, tipo in (('translation', t[:, i], 'VEC3'), ('rotation', r[:, i], 'VEC4'), ('scale', s[:, i], 'VEC3')):
                fermo = np.abs(x - x[0]).max() < 1e-6
                camp.append({'input': due if fermo else lin, 'interpolation': 'STEP' if fermo else 'LINEAR',
                             'output': self._aggiungi(x[[0, -1]] if fermo else x, tipo)})
                canali.append({'sampler': len(camp) - 1, 'target': {'node': nodo, 'path': dove}})
        an = {'channels': canali, 'name': nome, 'samplers': camp}
        nomi = self.nomi_animazioni()
        if nome in nomi:
            self.j['animations'][nomi.index(nome)] = an
        else:
            self.j['animations'].append(an)

    def metti_osso(self, nome, sk, osso, giri, quadro=1 / 30):
        """Aggiunge a un'azione che c'è già la rotazione di un osso solo (o la rifà): `giri(tempi, dura)` rende i quaternioni. Gli altri canali non si toccano."""
        an = self.animazione(nome); nodo = sk.nodi[sk.indice[osso]]
        suoi = {c['sampler'] for c in an['channels'] if c['target'].get('node') == nodo}
        tieni = [i for i in range(len(an['samplers'])) if i not in suoi]
        an['channels'] = [{**c, 'sampler': tieni.index(c['sampler'])} for c in an['channels'] if c['target'].get('node') != nodo]
        an['samplers'] = [an['samplers'][i] for i in tieni]
        dura = max(float(self.accessor(s['input']).max()) for s in an['samplers']); tempi = np.linspace(0, dura, int(round(dura / quadro)) + 1)
        for dove, x, tipo in (('translation', np.tile(sk.t0[sk.indice[osso]], (2, 1)), 'VEC3'), ('rotation', giri(tempi, dura), 'VEC4')):
            an['samplers'].append({'input': self._aggiungi(tempi if len(x) > 2 else tempi[[0, -1]], 'SCALAR', True), 'interpolation': 'LINEAR' if len(x) > 2 else 'STEP', 'output': self._aggiungi(x, tipo)})
            an['channels'].append({'sampler': len(an['samplers']) - 1, 'target': {'node': nodo, 'path': dove}})

    def posa_osso(self, nome, sk, osso, dove):
        """In un'azione che c'è già l'osso sta fermo nel punto `dove` (rispetto a suo padre): cambia solo quel canale."""
        an = self.animazione(nome); nodo = sk.nodi[sk.indice[osso]]
        c = next(c for c in an['channels'] if c['target'].get('node') == nodo and c['target']['path'] == 'translation'); sm = an['samplers'][c['sampler']]
        k = self.accessor(sm['input']).ravel()
        an['samplers'].append({'input': self._aggiungi([k[0], k[-1]], 'SCALAR', True), 'interpolation': 'STEP', 'output': self._aggiungi(np.tile(dove, (2, 1)), 'VEC3')})
        an['channels'] = [{**x, 'sampler': len(an['samplers']) - 1} if x is c else x for x in an['channels']]
        usati = sorted({x['sampler'] for x in an['channels']})
        an['samplers'] = [an['samplers'][i] for i in usati]; an['channels'] = [{**x, 'sampler': usati.index(x['sampler'])} for x in an['channels']]

    def chiudi_ciclo(self, nome, quadro=1 / 30):
        """Un ciclo (passo, corsa) deve finire nella posa in cui comincia. Quelli delle creature importate si fermavano un fotogramma prima: a ogni
        falcata le gambe ne saltavano uno. Si aggiunge in fondo la prima posa. Rende i gradi che mancavano (sotto uno il ciclo era già chiuso)."""
        an = self.animazione(nome)
        manca = 0.0
        for c in an['channels']:
            if c['target']['path'] == 'rotation':
                v = self.accessor(an['samplers'][c['sampler']]['output']).astype(float)
                manca = max(manca, np.degrees(2 * np.arccos(np.clip(abs(np.dot(v[0], v[-1])), 0, 1))))
        if manca < 1.0:
            return manca
        tempi = {}                         # le chiavi sono in comune fra i canali: si allungano una volta sola
        for sm in an['samplers']:
            k, v = self.accessor(sm['input']).ravel(), self.accessor(sm['output'])
            if sm['input'] not in tempi:
                tempi[sm['input']] = self._aggiungi(np.append(k, k[-1] + quadro), 'SCALAR', True)
            sm['output'] = self._aggiungi(np.concatenate([v, v[:1]]), {3: 'VEC3', 4: 'VEC4'}[v.shape[1]])
            sm['input'] = tempi[sm['input']]
        return manca

    def dato(self, x, tipo, che=np.float32, meta=None, limiti=False, da_uno=False):
        """Un accessor qualunque (vertici, indici, matrici). `da_uno`: numeri fra 0 e 1 scritti come interi."""
        x = np.asarray(x)
        if da_uno:
            x = np.round(np.clip(x, 0, 1) * np.iinfo(che).max)
        x = np.ascontiguousarray(x.astype(che))
        a = {'componentType': [k for k, v in TIPI.items() if v == che][0], 'count': len(x), 'type': tipo}
        if da_uno:
            a['normalized'] = True
        if limiti:
            a['max'] = [float(v) for v in np.atleast_1d(x.max(0))]; a['min'] = [float(v) for v in np.atleast_1d(x.min(0))]
        self.j['accessors'].append(a)
        i = len(self.j['accessors']) - 1
        self.nuovi[i] = x
        if meta:
            self.mete[i] = meta
        return i

    def metti_mesh(self, nodo, P, N, UV, UV2, giunti, pesi, tri, colore=None):
        """Cambia la mesh di un nodo (una specie), e solo quella: nome, materiale e pelle restano i suoi."""
        assert len(P) < 65535, 'troppi vertici per gli indici a 16 bit: %d' % len(P)
        m = self.j['meshes'][next(n['mesh'] for n in self.j['nodes'] if n['name'] == nodo and 'mesh' in n)]
        a = {'POSITION': self.dato(P, 'VEC3', meta=34962, limiti=True), 'NORMAL': self.dato(N, 'VEC3', meta=34962), 'TEXCOORD_0': self.dato(UV, 'VEC2', meta=34962),
             'TEXCOORD_1': self.dato(UV2, 'VEC2', meta=34962), 'JOINTS_0': self.dato(giunti, 'VEC4', np.uint8, 34962), 'WEIGHTS_0': self.dato(pesi, 'VEC4', meta=34962)}
        if colore is not None:
            a['COLOR_0'] = self.dato(colore, 'VEC4', np.uint8, 34962, da_uno=True)
        pr = {k: v for k, v in m['primitives'][0].items() if k not in ('attributes', 'indices')}
        m['primitives'] = [{'attributes': a, 'indices': self.dato(np.asarray(tri).reshape(-1), 'SCALAR', np.uint16, 34963), **pr}]
        self._letti = {}

    def nuova_specie(self, da, nome):
        """Una specie nuova sulle ossa di un'altra: nodi, pelle, mesh e azioni di `da` copiati col nome nuovo (i dati restano in comune finché non li si cambia con
        `metti_mesh` e `metti`). Se nel file c'è già non fa nulla."""
        j = self.j; n = j['nodes']; copia = {}; dopo = lambda x: json.loads(json.dumps(x))
        if any(p['name'] == nome + '_scheletro' for p in j['skins']):
            return

        def giu(i):
            q = dopo(n[i]); copia[i] = len(n); n.append(q)
            if q['name'] in (da, da + '_scheletro'):
                q['name'] = nome + q['name'][len(da):]
            if 'mesh' in q:
                m = dopo(j['meshes'][q['mesh']]); m['name'] = m['name'].replace(da, nome); q['mesh'], q['skin'] = len(j['meshes']), len(j['skins']); j['meshes'].append(m)
            if 'children' in q:
                q['children'] = [giu(c) for c in q['children']]
            return copia[i]
        for sc in j['scenes']:
            sc['nodes'] += [giu(i) for i in sc['nodes'] if n[i]['name'] == da + '_scheletro']
        p = dopo(next(x for x in j['skins'] if x['name'] == da + '_scheletro')); p['name'] = nome + '_scheletro'; p['joints'] = [copia[g] for g in p['joints']]; j['skins'].append(p)
        for a in [x for x in j['animations'] if x['name'].startswith(da + ':')]:
            a = dopo(a); a['name'] = nome + a['name'][len(da):]; j['animations'].append(a)
            for c in a['channels']:
                c['target']['node'] = copia[c['target']['node']]

    def osso(self, pelle, nome, padre, dove):
        """Aggiunge (o rimette a posto) un osso in fondo a uno scheletro, figlio di `padre`, col giunto nel punto `dove` a riposo e gli assi di suo padre.
        Le altre ossa e i loro numeri non cambiano."""
        p = next(x for x in self.j['skins'] if x['name'] == pelle); sk = Scheletro(self, p)
        g = sk.globali(sk.t0[None], sk.r0[None], sk.s0[None])[0][sk.indice[padre]]
        t = np.linalg.inv(g) @ np.append(np.asarray(dove, float), 1); riposo = g.copy(); riposo[:3, 3] = dove
        ibm = self.accessor(p['inverseBindMatrices']).copy(); mat = np.linalg.inv(riposo).T.reshape(1, 16)
        if nome in sk.indice:
            nodo = sk.nodi[sk.indice[nome]]; ibm[p['joints'].index(nodo)] = mat
        else:
            nodo = len(self.j['nodes']); self.j['nodes'].append({'name': nome})
            su = self.j['nodes'][sk.nodi[sk.indice[padre]]]; su['children'] = su.get('children', []) + [nodo]
            p['joints'].append(nodo); ibm = np.concatenate([ibm, mat])
        self.j['nodes'][nodo]['translation'] = [float(np.float32(v)) for v in t[:3]]
        p['inverseBindMatrices'] = self.dato(ibm, 'MAT4')
        self._letti = {}
        return nodo

    def togli(self, nome):
        self.j['animations'] = [a for a in self.j['animations'] if a['name'] != nome]

    def scrivi(self, percorso):
        """Riscrive il file buttando i dati delle animazioni sostituite; il resto nell'ordine di prima."""
        j = json.loads(json.dumps(self.j))
        usati = set()
        for m in j['meshes']:
            for p in m['primitives']:
                usati |= set(p['attributes'].values()) | {p['indices']}
                for t in p.get('targets', []):
                    usati |= set(t.values())
        for p in j['skins']:
            usati.add(p['inverseBindMatrices'])
        for a in j['animations']:
            for c in a['samplers']:
                usati |= {c['input'], c['output']}
        viste, acc, nuovo_a, nuova_v = [], [], {}, {}
        corpo = bytearray()

        def vista(byte, originale=None):
            while len(corpo) % 4:
                corpo.append(0)
            v = {'buffer': 0, 'byteLength': len(byte), 'byteOffset': len(corpo)}
            if originale and 'target' in originale:
                v['target'] = originale['target']
            corpo.extend(byte)
            viste.append(v)
            return len(viste) - 1

        for i, a in enumerate(self.j['accessors']):
            if i not in usati:
                continue
            a = dict(a)
            if i in self.nuovi:
                a = {'bufferView': vista(self.nuovi[i].tobytes(), {'target': self.mete[i]} if i in self.mete else None), **a}
            else:
                k = a['bufferView']
                if k not in nuova_v:
                    o = self.j['bufferViews'][k]
                    nuova_v[k] = vista(self.b[o.get('byteOffset', 0):o.get('byteOffset', 0) + o['byteLength']], o)
                a['bufferView'] = nuova_v[k]
            nuovo_a[i] = len(acc); acc.append(a)
        for im in j.get('images', []):
            if 'bufferView' in im:
                o = self.j['bufferViews'][im['bufferView']]
                im['bufferView'] = vista(self.b[o.get('byteOffset', 0):o.get('byteOffset', 0) + o['byteLength']], o)
        for m in j['meshes']:
            for p in m['primitives']:
                p['attributes'] = {k: nuovo_a[v] for k, v in p['attributes'].items()}
                p['indices'] = nuovo_a[p['indices']]
                if 'targets' in p:
                    p['targets'] = [{k: nuovo_a[v] for k, v in t.items()} for t in p['targets']]
        for p in j['skins']:
            p['inverseBindMatrices'] = nuovo_a[p['inverseBindMatrices']]
        for a in j['animations']:
            for c in a['samplers']:
                c['input'] = nuovo_a[c['input']]; c['output'] = nuovo_a[c['output']]
        while len(corpo) % 4:
            corpo.append(0)
        j['accessors'], j['bufferViews'] = acc, viste
        j['buffers'] = [{'byteLength': len(corpo)}]
        testo = json.dumps(j, separators=(',', ':'), ensure_ascii=False).encode()
        testo += b' ' * (-len(testo) % 4)
        with open(percorso, 'wb') as f:
            f.write(struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(testo) + 8 + len(corpo)))
            f.write(struct.pack('<I4s', len(testo), b'JSON') + testo)
            f.write(struct.pack('<I4s', len(corpo), b'BIN\0') + bytes(corpo))

    def impronta(self):
        """Tutto quello che c'è nel file, con i dati al posto degli indici: due file uguali hanno la stessa impronta anche se i pezzi stanno in ordine diverso."""
        def dati(i):
            a = {k: v for k, v in self.j['accessors'][i].items() if k not in ('bufferView', 'byteOffset')}
            v = self.j['bufferViews'][self.j['accessors'][i]['bufferView']] if i not in self.nuovi else {}
            return (json.dumps(a, sort_keys=True), v.get('target'), self.grezzo(i))
        fuori = {'scene': json.dumps([self.j.get('scene'), self.j['scenes'], self.j['asset']])}
        for k in ('materials', 'textures', 'samplers', 'extensionsUsed', 'extras'):
            fuori[k] = json.dumps(self.j.get(k))
        for i, n in enumerate(self.j['nodes']):
            fuori['nodo %d %s' % (i, n.get('name'))] = json.dumps(n, sort_keys=True)
        for i, m in enumerate(self.j['meshes']):
            for n, p in enumerate(m['primitives']):
                resto = {k: v for k, v in p.items() if k not in ('attributes', 'indices', 'targets')}
                fuori['mesh %s %d' % (m['name'], n)] = (i, json.dumps(resto, sort_keys=True), dati(p['indices']),
                    sorted((k, dati(v)) for k, v in p['attributes'].items()))
        for i, p in enumerate(self.j['skins']):
            fuori['pelle %s' % p['name']] = (i, json.dumps({k: v for k, v in p.items() if k != 'inverseBindMatrices'}, sort_keys=True), dati(p['inverseBindMatrices']))
        for i, im in enumerate(self.j.get('images', [])):
            v = self.j['bufferViews'][im['bufferView']]
            fuori['immagine %d' % i] = (json.dumps({k: x for k, x in im.items() if k != 'bufferView'}, sort_keys=True),
                self.b[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']])
        for a in self.j['animations']:
            fuori['azione %s' % a['name']] = [(json.dumps(c['target'], sort_keys=True), a['samplers'][c['sampler']].get('interpolation'),
                dati(a['samplers'][c['sampler']]['input']), dati(a['samplers'][c['sampler']]['output'])) for c in a['channels']]
        return fuori

    @staticmethod
    def differenze(a, b):
        """Che cosa cambia fra due impronte: elenco di nomi (vuoto = uguali)."""
        return sorted(k for k in set(a) | set(b) if a.get(k) != b.get(k))


# ------------------------------------------------------------------ il foglio di prova
def disegna(sk, g, colore, yaw, misura=(330, 270), largo=2.6, inclina=12.0, punta=None, scie=None, scritte=None, colonne=6, avanti=0.2, scorre=None):
    """Ogni posa di `g` in una casella larga `largo` metri, vista un poco dall'alto (`inclina`) dalla parte `yaw` (0 = di fronte, 90 = di lato con la
    testa a destra, 150 = di tre quarti da dietro). Zampe e braccia di destra più fredde, di sinistra più calde. La griglia a terra è di 25 cm: ci si vede chi scivola."""
    from PIL import Image, ImageDraw
    v, tri, capi = sk.pelle_mossa(g)
    f = len(g)
    w, h = misura
    h = max(h, int((v[..., 1].max() * np.cos(np.radians(inclina)) + 0.42) * w / largo))     # chi si alza in piedi non esce dalla casella
    righe = (f + colonne - 1) // colonne
    foglio = Image.new('RGB', (w * colonne, h * righe), (58, 64, 60))
    a, b = np.radians(yaw), np.radians(inclina)
    ruota = giro(0, np.degrees(b)) @ giro(1, yaw)                        # il mondo gira davanti a chi guarda
    scala = w / largo
    centro = np.array([w * 0.5, h - 0.33 * scala]) - (np.array([0, 0, avanti]) @ ruota.T)[:2] * (scala, 0)

    def su_foglio(p):
        q = np.asarray(p) @ ruota.T
        return np.stack([centro[0] + q[..., 0] * scala, centro[1] - q[..., 1] * scala], -1), q[..., 2]

    base = np.array(colore, float)
    nomi = np.array(sk.nomi)
    tinta = np.ones((len(nomi), 3))
    for i, n in enumerate(nomi):
        if n.endswith('R_up') or n.endswith('R_low') or n.endswith('_fR') or n.endswith('_bR') or n.startswith('Right'):
            tinta[i] = (0.72, 0.86, 1.18)
        elif n.endswith('L_up') or n.endswith('L_low') or n.endswith('_fL') or n.endswith('_bL') or n.startswith('Left'):
            tinta[i] = (1.22, 0.98, 0.72)
    col = base[None] * tinta[capi[tri[:, 0]]]
    luce = unito(np.array([0.45, 0.8, 0.55]))
    for k in range(f):
        casella = Image.new('RGB', (w, h), (58, 64, 60))
        d = ImageDraw.Draw(casella)
        va = 0.0 if scorre is None else scorre[k]                         # il terreno passato sotto: chi corre sta fermo nel foglio, e una riga su quattro si riconosce
        for u in np.arange(-3, 3.01, 0.25):
            z = u - va % 1.0 + (1.0 if scorre is not None else 0.0)
            for p0, p1, segno in (((u, 0, -3), (u, 0, 3), abs(u) < 0.01), ((-3, 0, z), (3, 0, z), abs(u - round(u)) < 0.01 if scorre is not None else abs(u) < 0.01)):
                q, _ = su_foglio(np.array([p0, p1]))
                d.line([tuple(q[0]), tuple(q[1])], fill=(120, 130, 110) if segno else (84, 92, 84))
        if scie is not None:
            q, _ = su_foglio(scie[:max(2, int(len(scie) * (k + 1) / f))])
            d.line([tuple(x) for x in q], fill=(230, 200, 90), width=1)
        p = v[k]
        q, prof = su_foglio(p)
        e1, e2 = p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]]
        nn = unito(np.cross(e1, e2))
        verso = (nn @ ruota.T)[:, 2]
        vivi = np.where(verso > -0.02)[0]
        ordine = vivi[np.argsort(prof[tri[vivi]].mean(1))]
        chiaro = np.clip(0.34 + 0.66 * (nn @ (ruota.T @ unito(np.array([-0.35, 0.75, 0.6])))), 0.22, 1.0)
        tinte = np.clip(col * chiaro[:, None], 0, 255).astype(int)
        for t in ordine:
            d.polygon([tuple(q[i]) for i in tri[t]], fill=tuple(tinte[t]))
        if punta is not None and punta[1] == k:
            q, _ = su_foglio(punta[0])
            d.ellipse([q[0] - 6, q[1] - 6, q[0] + 6, q[1] + 6], outline=(255, 60, 40), width=3)
        if scritte:
            d.text((6, 4), scritte[k], fill=(255, 235, 190))
        foglio.paste(casella, ((k % colonne) * w, (k // colonne) * h))
    return foglio
