# -*- coding: utf-8 -*-
"""genera.py — scrive i gesti nel gioco: godot/modelli/eroe_anim.glb (e la sorgente in client/assets/modelli) e le misure in godot/dati/gesti.json.
  python3 tools/gesti/genera.py                  tutto
  python3 tools/gesti/genera.py --solo lama      solo i gesti di un file (o quelli detti): gli altri restano com'erano nel file
Le animazioni di base (fermo, camminata, corsa, colpito, morte, sella) restano quelle di tools/blender/importa_eroi.py: se lo si rilancia, poi si rilancia
questo. Dopo: tools/banco/importa.sh."""
import json, os, struct, sys, time
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import moto as M
import gesti as G

SORGENTE = os.path.join(M.RADICE, 'client/assets/modelli/eroe_anim.glb')
GIOCO = os.path.join(M.RADICE, 'godot/modelli/eroe_anim.glb')
MISURE = os.path.join(M.RADICE, 'godot/dati/gesti.json')
# gesti di una volta, sostituiti da quelli nuovi: si tolgono quando i nuovi ci sono
VECCHI = {'pugnali': 'pugnali_1', 'pugni': 'pugni_1', 'pugni_2': 'pugni_1', 'calcio': 'pugni_4', 'arco': 'arco_1', 'bastone': 'bastone_1', 'magia': 'dardo_osso', 'guardia': 'guardia_spada'}
# le animazioni che non si disegnano qui (tools/blender/importa_eroi.py)
BASE = ('fermo', 'camminata', 'corsa', 'colpito', 'morte', 'sella')
TOLLERA = np.radians(0.12)


class Scrittore:
    def __init__(self):
        self.dati, self.viste, self.accessi, self._uguali = bytearray(), [], [], {}

    def metti(self, a, tipo, limiti=False):
        a = np.ascontiguousarray(a, np.float32)
        chiave = (tipo, a.tobytes())
        if chiave in self._uguali:
            return self._uguali[chiave]
        while len(self.dati) % 4:
            self.dati += b'\0'
        self.viste.append({'buffer': 0, 'byteOffset': len(self.dati), 'byteLength': a.nbytes})
        v = {'bufferView': len(self.viste) - 1, 'componentType': 5126, 'count': len(a), 'type': tipo}
        if limiti:
            v['min'], v['max'] = [float(a.min())], [float(a.max())]
        self.accessi.append(v)
        self.dati += a.tobytes()
        self._uguali[chiave] = len(self.accessi) - 1
        return len(self.accessi) - 1


def _sfoltisci(q):
    """Quante chiavi servono: una ogni 8, 4, 2 o 1 fotogrammi, quanto basta perché in mezzo l'errore resti sotto un ottavo di grado."""
    n = len(q)
    f = np.arange(n)
    if np.linalg.norm(M.qlog(M.qm(M.qi(q[:1]), q)), axis=1).max() < TOLLERA:
        return np.array([0])
    for passo in (8, 4, 2):
        k = np.unique(np.concatenate([np.arange(0, n, passo), [n - 1]]))
        i = np.clip(np.searchsorted(k, f, side='right') - 1, 0, len(k) - 2)
        u = (f - k[i]) / (k[i + 1] - k[i])
        r = M.slerp(q[k[i]], q[k[i + 1]], u)
        if np.linalg.norm(M.qlog(M.qm(M.qi(r), q)), axis=1).max() < TOLLERA:
            return k
    return f


def main():
    t0 = time.time()
    solo = sys.argv[sys.argv.index('--solo') + 1:] if '--solo' in sys.argv else None
    j, b = M.leggi_glb(SORGENTE)
    prima = json.load(open(MISURE, encoding='utf-8')) if os.path.exists(MISURE) else {}
    nomi = [n for n, v in G.GESTI.items() if not n.startswith('prova_') and (solo is None or n in solo or v['file'][:-3] in solo)]
    nodo = {n: j['skins'][0]['joints'][k] for k, n in enumerate([j['nodes'][i]['name'] for i in j['skins'][0]['joints']])}
    w = Scrittore()
    pelle = dict(j['skins'][0])
    ibm = M.leggi_dati(j, b, pelle['inverseBindMatrices'])
    pelle['inverseBindMatrices'] = w.metti(ibm, 'MAT4')
    animazioni = []
    ci_sono = {a['name'] for a in j['animations']} | set(nomi)
    for a in j['animations']:
        if a['name'] not in G.GESTI and a['name'] not in BASE and a['name'] not in VECCHI:
            continue                                        # un gesto che non c'è più (le tecniche di una classe tolta)
        serve = a['name'] == 'guardia' and not all(g in ci_sono for g in G.GUARDIE.values())       # la guardia di una volta: finché manca quella di un'arma
        vecchia = VECCHI.get(a['name']) in ci_sono and a['name'] not in G.GESTI        # `pugni_2` è anche un gesto di oggi: con --solo su un altro file si perdeva
        if a['name'] in nomi or (vecchia and not serve) or a['name'].startswith('prova_'):
            continue
        campi, canali = [], []
        for c in a['channels']:
            if c['target']['path'] == 'scale':
                continue
            s = a['samplers'][c['sampler']]
            v = M.leggi_dati(j, b, s['output'])
            campi.append({'input': w.metti(M.leggi_dati(j, b, s['input']), 'SCALAR', True), 'interpolation': s.get('interpolation', 'LINEAR'),
                          'output': w.metti(v, 'VEC4' if c['target']['path'] == 'rotation' else 'VEC3')})
            canali.append({'sampler': len(campi) - 1, 'target': c['target']})
        animazioni.append({'name': a['name'], 'channels': canali, 'samplers': campi})
    misure = {n: v for n, v in prima.items() if n in ci_sono and n not in nomi and n in G.GESTI}
    for n in nomi:
        m = G.costruisci(n)
        q = M.con_posa_arma(m.q, m.arma, -1.0)              # posa_arma.gd, dopo l'animazione, riaggiunge le sue rotazioni
        p = M.qv(M.qi(M._RQ), m.p - M._RP) / M.SCALA
        for f in range(1, len(q)):                          # segno dei quaternioni continuo: Godot interpola per la strada corta, ma non si sa mai
            gira = np.sum(q[f] * q[f - 1], -1) < 0
            q[f][gira] *= -1
        t = m.t
        campi, canali = [], []
        sella = G.GESTI[n]['sella']
        for k, osso in enumerate(M.OSSA):
            if osso == 'root' or (sella and k in M.PARTE_BASSA) or osso.endswith('_end_L') or osso.endswith('_end_R'):
                continue
            ks = _sfoltisci(q[:, k])
            campi.append({'input': w.metti(t[ks], 'SCALAR', True), 'interpolation': 'LINEAR', 'output': w.metti(q[ks, k], 'VEC4')})
            canali.append({'sampler': len(campi) - 1, 'target': {'node': nodo[osso], 'path': 'rotation'}})
        if not sella:
            for passo in (4, 2, 1):                       # mezzo millimetro
                ks = np.unique(np.concatenate([np.arange(0, len(t), passo), [len(t) - 1]]))
                if np.abs(np.stack([np.interp(t, t[ks], p[ks, c]) for c in range(3)], 1) - p).max() < 0.0005:
                    break
            campi.append({'input': w.metti(t[ks], 'SCALAR', True), 'interpolation': 'LINEAR', 'output': w.metti(p[ks], 'VEC3')})
            canali.append({'sampler': len(campi) - 1, 'target': {'node': nodo['hips'], 'path': 'translation'}})
        if max(campi[c['sampler']]['input'] for c in canali) >= 0 and all(w.accessi[s['input']]['max'][0] < t[-1] - 1e-6 for s in campi):
            campi[0] = {'input': w.metti(np.array([0.0, t[-1]]), 'SCALAR', True), 'interpolation': 'LINEAR', 'output': w.metti(np.repeat(q[:1, 1], 2, 0), 'VEC4')}
        animazioni.append({'name': n, 'channels': canali, 'samplers': campi})
        misure[n] = G.misure(n)
    fuori = {'asset': {'version': '2.0', 'generator': 'tools/gesti/genera.py'}, 'scene': 0, 'scenes': j['scenes'], 'nodes': j['nodes'], 'animations': animazioni,
             'skins': [pelle], 'accessors': w.accessi, 'bufferViews': w.viste, 'buffers': [{'byteLength': len(w.dati)}]}
    testo = json.dumps(fuori, separators=(',', ':')).encode()
    testo += b' ' * (-len(testo) % 4)
    corpo = bytes(w.dati) + b'\0' * (-len(w.dati) % 4)
    glb = struct.pack('<4sII', b'glTF', 2, 28 + len(testo) + len(corpo)) + struct.pack('<I4s', len(testo), b'JSON') + testo + struct.pack('<I4s', len(corpo), b'BIN\0') + corpo
    for f in (SORGENTE, GIOCO):
        with open(f, 'wb') as h:
            h.write(glb)
    ordine = sorted(misure, key=lambda n: list(G.GESTI).index(n) if n in G.GESTI else 1e6)
    with open(MISURE, 'w', encoding='utf-8') as h:
        h.write('{\n' + ',\n'.join(' %s: %s' % (json.dumps(n), json.dumps(misure[n], ensure_ascii=False)) for n in ordine) + '\n}\n')
    print('%d gesti scritti, %d animazioni in tutto, %.2f MB, %.1f s' % (len(nomi), len(animazioni), len(glb) / 1e6, time.time() - t0))


if __name__ == '__main__':
    main()
