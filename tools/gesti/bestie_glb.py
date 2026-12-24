"""Gli attrezzi di bestie.py: leggere un .glb e riscriverlo cambiando SOLO le animazioni, muovere le ossa, disegnare un foglio di prova.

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

    def pelle_mossa(self, g, limite=None):
        """I vertici di tutta la figura nelle pose `g`: (F, V, 3), con triangoli e osso che comanda ogni vertice."""
        j = self.glb.j
        punti, tri, capi, base = [], [], [], 0
        i_pelle = j['skins'].index(self.pelle)
        for n in j['nodes']:
            if n.get('skin') != i_pelle or 'mesh' not in n:
                continue
            for p in j['meshes'][n['mesh']]['primitives']:
                a = p['attributes']
                v = self.glb.accessor(a['POSITION']).astype(float)
                gi = np.array(self.ordine_pelle)[self.glb.accessor(a['JOINTS_0']).astype(int)]
                w = self.glb.accessor(a['WEIGHTS_0']).astype(float)
                m = self.sopra @ g @ self.ibm                                   # (F, J, 4, 4)
                vh = np.concatenate([v, np.ones((len(v), 1))], 1)
                out = np.zeros((len(g), len(v), 3))
                for k in range(4):
                    out += w[None, :, k, None] * np.einsum('fvab,vb->fva', m[:, gi[:, k]], vh)[..., :3]
                punti.append(out)
                tri.append(self.glb.accessor(p['indices']).astype(int).reshape(-1, 3) + base)
                capi.append(gi[np.arange(len(v)), np.argmax(w, 1)])
                base += len(v)
        return np.concatenate(punti, 1), np.concatenate(tri), np.concatenate(capi)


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
        self.nuovi = {}                    # accessor aggiunti: indice → (tabella, tipo, minimi e massimi)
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
                a = {'bufferView': vista(self.nuovi[i].tobytes()), **a}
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
        fuori = {'nodi': json.dumps(self.j['nodes']), 'scene': json.dumps([self.j.get('scene'), self.j['scenes'], self.j['asset']])}
        for k in ('materials', 'textures', 'samplers', 'extensionsUsed', 'extras'):
            fuori[k] = json.dumps(self.j.get(k))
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
def disegna(sk, g, colore, yaw, misura=(330, 270), largo=2.6, inclina=12.0, punta=None, scie=None, scritte=None, colonne=6, avanti=0.2):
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
        for u in np.arange(-3, 3.01, 0.25):
            for p0, p1 in (((u, 0, -3), (u, 0, 3)), ((-3, 0, u), (3, 0, u))):
                q, _ = su_foglio(np.array([p0, p1]))
                d.line([tuple(q[0]), tuple(q[1])], fill=(84, 92, 84) if abs(u) > 0.01 else (120, 130, 110))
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
