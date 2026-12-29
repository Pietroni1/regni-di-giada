#!/usr/bin/env python3
"""I pezzi unici degli Esattori (shared/unici.js): le loro maschere, la campana, le tavolette e il pennello, alleggeriti per stare addosso a una persona, più quello che
agli Esattori non serviva: la falda di lacca del Velo e la tenda del Sipario.

    blender -b --factory-startup --python tools/effetti/unici.py      legge godot/modelli/esattori.glb, scrive godot/modelli/unici.glb (poi tools/banco/importa.sh)

Le misure restano quelle degli Esattori (una maschera è larga 0,8): le riduce il client (godot/script/unici.gd). Colori dei vertici come lì: R quanta luce arriva nelle
pieghe, G = 0 il secondo materiale, B gli spigoli, A = 0 il terzo. Normali e colori vengono dal vertice più vicino della scultura intera: a pochi triangoli resta il rilievo.
"""
import json, os, struct, sys
import numpy as np
import bpy
from mathutils import Vector
from mathutils.kdtree import KDTree

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from scolpisci import scrivi_glb  # noqa: E402

MODELLI = os.path.join(QUI, "..", "..", "godot", "modelli")
# nome: triangoli. Le maschere si vedono a un palmo dalla visuale; la campana è una sola; le tavolette sono già di 418.
RADE = {"maschera_hannya": 3600, "maschera_okina": 2200, "maschera_fanciulla": 1800, "maschera_tengu": 2200, "maschera_spettro": 1600, "kotoba_campana": 7000, "corda_sacra": 2600, "pennello": 1800, "campanella": 900, "tavoletta": 0}


def leggi(file):
    b = open(file, "rb").read(); n = struct.unpack_from("<I", b, 12)[0]; j = json.loads(b[20:20 + n]); base = 28 + n; fuori = {}
    tipi = {5126: ("<f4", 4), 5121: ("u1", 1), 5123: ("<u2", 2), 5125: ("<u4", 4)}; quanti = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}
    def acc(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; t, m = tipi[a["componentType"]]; k = quanti[a["type"]]
        return np.frombuffer(b, t, a["count"] * k, base + v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    for m in j["meshes"]:
        if m["name"] in RADE:
            p = m["primitives"][0]; at = p["attributes"]
            fuori[m["name"]] = (acc(at["POSITION"]).astype(float), acc(at["NORMAL"]).astype(float), acc(at["COLOR_0"]) / 255.0, acc(p["indices"]).reshape(-1, 3).astype(int))
    return fuori


def alleggerisci(forma, triangoli):
    p, n, c, f = forma
    if not triangoli or len(f) <= triangoli:
        return forma
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(v) for v in p], [], [tuple(int(k) for k in t) for t in f]); me.update()
    o = bpy.data.objects.new("m", me); bpy.context.collection.objects.link(o)
    mod = o.modifiers.new("rade", "DECIMATE"); mod.ratio = triangoli / len(f)
    mod.use_symmetry = False
    m2 = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); m2.calc_loop_triangles()
    q = np.array([v.co[:] for v in m2.vertices]); g = np.array([t.vertices[:] for t in m2.loop_triangles], int)
    kd = KDTree(len(p))
    for i, v in enumerate(p):
        kd.insert(Vector(v), i)
    kd.balance()
    vicino = np.array([kd.find(Vector(v))[1] for v in q])
    bpy.data.objects.remove(o, do_unlink=True)
    return q, n[vicino], c[vicino], g


def rete(fn, nu, nv, chiusa=False):
    """Una superficie da una funzione (u, v) in 0..1: punti, normali, colori, triangoli, UV. `chiusa`: u torna su sé stessa."""
    u, v = np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1), indexing="ij"); e = 1e-3
    P = fn(u, v); du = fn(u + e, v) - fn(u - e, v); dv = fn(u, v + e) - fn(u, v - e); N = np.cross(du, dv); N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-12
    k = lambda i, j: i * (nv + 1) + j
    f = [t for i in range(nu) for j in range(nv) for t in ((k(i, j), k(i + 1, j), k(i + 1, j + 1)), (k(i, j), k(i + 1, j + 1), k(i, j + 1)))]
    return P.reshape(-1, 3), N.reshape(-1, 3), u.reshape(-1), v.reshape(-1), np.array(f, int)


def falda():
    """Il cappello di lacca: raggio 1, una cupola bassa che si apre in una falda larga coi raggi sotto pelle, l'orlo che ricade appena e un pomo in cima."""
    def alto(r):
        return 0.46 * np.exp(-(r / 0.24) ** 2) + 0.20 * (1.0 - r) + 0.03 * np.cos(r * 9.0) * (1 - r) - 0.10 * np.clip(r - 0.80, 0, 1) ** 1.4 * 4.0
    def sopra(u, v):
        a = u * 2 * np.pi; r = 0.012 + 0.988 * v; costole = 0.010 * np.maximum(np.cos(a * 24), 0) ** 6 * np.clip((r - 0.22) * 3, 0, 1); orlo = 1.0 + 0.022 * np.sin(a * 5 + 0.6) * r
        return np.stack([np.sin(a) * r * orlo, alto(r) + costole, np.cos(a) * r * orlo], -1)
    def sotto(u, v):
        p = sopra(u, 1.0 - v); p[..., 1] -= 0.030 * np.clip(1.4 - 1.4 * (1.0 - v), 0.25, 1); return p
    pezzi = []
    for fn, dentro in ((sopra, 0), (sotto, 1)):
        p, n, u, v, f = rete(fn, 96, 14); r = np.hypot(p[:, 0], p[:, 2])
        if n[:, 1].mean() * (1 if not dentro else -1) < 0:
            n = -n; f = f[:, ::-1]
        c = np.ones((len(p), 4)); c[:, 0] = (0.55 + 0.45 * np.clip(r * 1.6, 0, 1)) if not dentro else 0.35 + 0.35 * r
        c[:, 2] = np.clip((r - 0.93) * 12, 0, 1); c[:, 1] = np.where((r > 0.955) | (r < 0.05), 0.0, 1.0)         # l'orlo e il pomo d'ottone
        pezzi.append((p, n, c, f))
    t = len(pezzi[0][0]); a, b = pezzi
    return np.vstack([a[0], b[0]]), np.vstack([a[1], b[1]]), np.vstack([a[2], b[2]]), np.vstack([a[3], b[3] + t])


def tenda(giro=False):
    """Il sipario: pieghe fonde, più larghe in basso, l'orlo a onde. Largo uno e alto uno (o un giro intero di raggio uno). UV: x lungo la stoffa, y dall'alto in basso."""
    pieghe = 26 if giro else 9
    def fn(u, v):
        onda = np.cos(u * 2 * np.pi * pieghe) * (0.35 + 0.65 * v) + 0.35 * np.sin(u * 2 * np.pi * (3 if giro else 2) + 1.3) * v; y = -v * (1.0 + 0.03 * np.cos(u * 2 * np.pi * pieghe + 1.0))
        if giro:
            a = u * 2 * np.pi; r = 1.0 + 0.045 * onda; return np.stack([np.sin(a) * r, y, np.cos(a) * r], -1)
        return np.stack([u - 0.5 + 0.012 * np.sin(u * 2 * np.pi * pieghe), y, 0.042 * onda], -1)
    p, n, u, v, f = rete(fn, 208 if giro else 72, 10)
    c = np.ones((len(p), 4)); c[:, 0] = 0.30 + 0.70 * (0.5 + 0.5 * np.cos(u * 2 * np.pi * pieghe)) ** 0.8; c[:, 2] = np.clip((v - 0.94) * 14, 0, 1)
    return p, n, c, f, np.stack([u, v], -1)


def main():
    forme = {k: alleggerisci(v, RADE[k]) for k, v in leggi(os.path.join(MODELLI, "esattori.glb")).items()}
    manca = set(RADE) - set(forme)
    if manca:
        sys.exit("in esattori.glb mancano: " + ", ".join(sorted(manca)))
    forme["falda"] = falda(); forme["tenda"] = tenda(); forme["tenda_giro"] = tenda(True)
    dove = os.path.join(MODELLI, "unici.glb"); scrivi_glb(dove, forme)
    for k, v in forme.items():
        print("%-20s %6d vertici %6d triangoli" % (k, len(v[0]), len(v[3])))
    print("scritto", os.path.normpath(dove), os.path.getsize(dove) // 1024, "KB")


main()
