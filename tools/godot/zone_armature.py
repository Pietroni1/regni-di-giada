#!/usr/bin/env python3
"""Divide le armature antiche (godot/modelli/antiche_*.glb) in pezzi: spalle, petto, braccia, vita, gambe, piedi, mantello, dorso.

  python3 tools/godot/zone_armature.py GODOT [--foto cartella]        GODOT: il programma di Godot 4.4 (tools/banco/comune.sh, $G)

Nei modelli ogni capo è diviso per materia (piastre, cuoio, stoffa…), non per pezzo. Qui ogni isola di triangoli (una
spallina, uno spuntone, un drappo) va a un pezzo guardando a quali ossa è legata e dove sta. Godot importando riordina i vertici:
glieli si fa dire (zone_armature.gd) e si ritrovano dalla posizione. Esce godot/dati/zone_armature.json:
  { "base_uomo": { "lama_a4__piastre": [quanti vertici, prova, "p850 s266 …"] } }
lettera del pezzo e quanti vertici di fila; «prova» è la somma in millimetri di qualche vertice, per accorgersi se l'ordine è un altro.
Lo legge Antiche.ritaglia per il Guardaroba. **Si rilancia ogni volta che si rifanno i modelli** (`tools/prove/guardaroba.sh` lo controlla).
"""
import json, struct, subprocess, sys, os, tempfile
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)) + '/../../'
LETTERE = {'spalle': 's', 'petto': 'p', 'braccia': 'b', 'vita': 'v', 'gambe': 'g', 'piedi': 'i', 'mantello': 'm', 'dorso': 'd'}
STOFFE = ('stoffa', 'stoffa2', 'regno', 'cuoio', 'fascia', 'piume')


def leggi(f):
    b = open(f, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n])
    dati = b[20 + n + 8:]

    def acc(i):
        a = j['accessors'][i]
        v = j['bufferViews'][a['bufferView']]
        t = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a['componentType']]
        k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        x = np.frombuffer(dati, t, a['count'] * k, v.get('byteOffset', 0) + a.get('byteOffset', 0))
        return x.reshape(-1, k) if k > 1 else x
    ossa = [j['nodes'][i]['name'] for i in j['skins'][0]['joints']]
    pezzi = {}
    for m in j['meshes']:
        p = m['primitives'][0]
        A = p['attributes']
        pezzi[m['name']] = dict(v=acc(A['POSITION']), idx=acc(p['indices']).astype(int), b=acc(A['JOINTS_0']), w=acc(A['WEIGHTS_0']))
    return ossa, pezzi


def isole(v, idx):
    u = np.unique(np.round(v, 5), axis=0, return_inverse=True)[1].ravel()
    p = list(range(u.max() + 1))

    def t(a):
        while p[a] != a:
            p[a] = p[p[a]]
            a = p[a]
        return a
    for a, b, c in idx.reshape(-1, 3):
        x = t(u[a])
        for k in (b, c):
            p[t(u[k])] = x
    return np.array([t(k) for k in u])


def pezzo(parte, v, m, alta):
    """m: osso → peso medio dell'isola; v: i suoi vertici; alta: quanto è alta la figura."""
    def q(*nomi):
        return sum(x for n, x in m.items() if any(n.startswith(k) for k in nomi))
    lo, hi = v.min(0) / alta, v.max(0) / alta
    alto = hi[1] - lo[1]
    if q('foot', 'toe') > 0.12 or q('shin') > 0.4 and (hi[1] < 0.17 or alto < 0.07 and hi[1] < 0.30 and parte not in ('osso', 'piastre')):
        return 'piedi'                                # il risvolto e il cinturino dello stivale sono dello stivale
    un_lato = lo[0] > -0.04 or hi[0] < 0.04
    if un_lato and q('forearm', 'hand') > 0.55:
        return 'braccia'
    if un_lato and q('shoulder', 'upper_arm') > 0.5:
        return 'spalle' if q('forearm', 'hand') < 0.12 else 'braccia'
    if un_lato and q('shoulder', 'upper_arm', 'forearm', 'hand') > 0.6:
        return 'braccia'
    if parte in STOFFE and hi[2] < -0.03 and alto > 0.10 and hi[1] > 0.85 and hi[0] - lo[0] > 0.10:
        return 'mantello'
    fondo = (lo[2] + hi[2]) / 2
    if q('chest', 'neck', 'spine') > 0.85 and (hi[1] > 1.04 and fondo < -0.04 or q('chest') > 0.95 and fondo < -0.17):
        return 'dorso'                                # la corona di ferro, le falci d'osso, le mani: quello che sporge dietro le spalle
    sotto = q('hips', 'thigh', 'shin')
    if sotto > 0.90 and q('hips') < 0.06 and hi[1] < 0.58 and parte not in ('regno', 'stoffa', 'stoffa2'):
        return 'gambe'
    if sotto > 0.42 and hi[1] < 0.80 or sotto > 0.3 and alto < 0.10 and hi[1] < 0.80:
        return 'vita'
    return 'petto'


def dividi(file):
    ossa, pezzi = leggi(file)
    alta = max(d['v'][:, 1].max() for n, d in pezzi.items() if '_a' in n and '_ae' not in n)
    fuori = {}
    for nome, d in pezzi.items():
        capo, parte = nome[5:].split('__')
        if '_ae' in capo or capo.endswith('_base'):
            continue
        r = isole(d['v'], d['idx'])
        zone = np.empty(len(r), 'U1')
        for i in set(r):
            s = r == i
            m = {}
            for k in range(4):
                for o, w in zip(d['b'][s, k], d['w'][s, k]):
                    if w > 0:
                        m[ossa[o]] = m.get(ossa[o], 0) + w / s.sum()
            zone[s] = LETTERE[pezzo(parte, d['v'][s], m, 2.0)]
        fuori[nome[5:]] = (d, zone)
    return fuori


def foto(tutte, file):
    from PIL import Image, ImageDraw
    tinte = {'s': (230, 80, 60), 'p': (90, 140, 230), 'b': (240, 200, 60), 'v': (120, 200, 90), 'g': (190, 100, 220), 'i': (240, 140, 40), 'm': (70, 200, 200), 'd': (250, 250, 250)}
    classi = ['lama', 'ombra', 'mietitore', 'negromante']
    L, H = 260, 300
    im = Image.new('RGB', (L * 10, H * 4), (24, 22, 20))
    dr = ImageDraw.Draw(im)
    for ic, c in enumerate(classi):
        for g in range(5):
            for dietro in (0, 1):
                tr = []
                for n, (d, z) in tutte.items():
                    if n.split('__')[0] != '%s_a%d' % (c, g):
                        continue
                    v = d['v']
                    for a, b, e in d['idx'].reshape(-1, 3):
                        p = v[[a, b, e]]
                        nn = np.cross(p[1] - p[0], p[2] - p[0])
                        nn = nn / (np.linalg.norm(nn) + 1e-9)
                        tr.append((p[:, 2].mean() * (-1 if dietro else 1), p, z[a], 0.45 + 0.55 * abs(nn[2])))
                tr.sort(key=lambda x: x[0])
                ox, oy = (g * 2 + dietro) * L + L / 2, (ic + 1) * H - 14
                for _, p, z, l in tr:
                    s = -1 if dietro else 1
                    dr.polygon([(ox + s * q[0] * 125, oy - q[1] * 125) for q in p], fill=tuple(int(x * l) for x in tinte[z]))
    im.save(file)


def di_godot(programma):
    """corpo → { capo__parte: vertici nell'ordine di Godot }"""
    dove = tempfile.mkdtemp()
    subprocess.run([programma, '--headless', '--path', QUI + 'godot', '-s', QUI + 'tools/godot/zone_armature.gd', '--', dove], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=200)
    tutti = {}
    for chi in ('uomo', 'donna'):
        b = open('%s/vertici_%s.bin' % (dove, chi), 'rb').read()
        i, voci = 0, {}
        while i < len(b):
            n = struct.unpack_from('<I', b, i)[0]
            nome = b[i + 4:i + 4 + n].rstrip(b'\0').decode()
            i += 4 + n
            n = struct.unpack_from('<I', b, i)[0]
            voci[nome[5:]] = np.frombuffer(b, np.float32, n * 3, i + 4).reshape(-1, 3)
            i += 4 + n * 12
        tutti[chi] = voci
    return tutti


def prova(v):
    """La stessa somma che rifà Antiche.ritaglia."""
    passo = max(1, len(v) // 8)
    return int(sum(round(float(v[i][1]) * 1000) * (k + 1) for k, i in enumerate(range(0, len(v), passo))))


def fai(chi, suoi):
    t = dividi(QUI + 'godot/modelli/antiche_%s.glb' % chi)
    if '--foto' in sys.argv:
        foto(t, sys.argv[sys.argv.index('--foto') + 1] + '/zone_%s.png' % chi)
    voci, lontani = {}, 0.0
    for n, (d, z) in t.items():
        g, v = suoi[n], d['v']
        s = []
        for i in range(0, len(g), 256):
            dd = ((g[i:i + 256, None, :] - v[None, :, :]) ** 2).sum(2)
            k = dd.argmin(1)
            lontani = max(lontani, float(dd.min(1).max()) ** 0.5)
            s.append(z[k])
        s = ''.join(np.concatenate(s))
        tratti, i = [], 0
        while i < len(s):
            k = i
            while k < len(s) and s[k] == s[i]:
                k += 1
            tratti.append('%s%d' % (s[i], k - i))
            i = k
        voci[n] = [len(s), prova(g), ' '.join(tratti)]
    return voci, lontani


if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor
    suoi = di_godot(sys.argv[1])
    with ProcessPoolExecutor(2) as due:
        u, d = due.submit(fai, 'uomo', suoi['uomo']), due.submit(fai, 'donna', suoi['donna'])
        u, d = u.result(), d.result()
    json.dump({'base_uomo': u[0], 'base_donna': d[0]}, open(QUI + 'godot/dati/zone_armature.json', 'w'), separators=(',', ':'))
    print(os.path.getsize(QUI + 'godot/dati/zone_armature.json'), 'byte; vertice più lontano dal suo', round(max(u[1], d[1]), 5), 'm')
