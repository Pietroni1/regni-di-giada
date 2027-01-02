#!/usr/bin/env python3
"""Quello che gira attorno a chi si sceglie un'aura (godot/script/aura_via.gd): le facce di Omote e la campana di Kotoba alleggerite fino a stare in sei o sette per volta, la lanterna di carta nera,
il petalo di loto, l'anello della catena e il ceppo spezzato.

    python3 tools/effetti/aure.py [--foto cartella]        legge godot/modelli/esattori.glb, scrive godot/modelli/aure.glb (poi tools/banco/importa.sh). Vuole il modulo `bpy`.

Un'aura sta addosso a una persona e ce ne possono essere dieci insieme: in tutto non passa i quattromila triangoli dei teschi del Negromante. Colori dei vertici: R quanta luce arriva nelle pieghe,
G = 0 il secondo materiale, B gli spigoli, A = 0 il terzo. Le UV: nelle maschere x e y della faccia (lo shader ci dipinge il trucco), nelle cose tonde il giro (0-1) e l'altezza, nel petalo di traverso
(-1…1) e per il lungo, nella catena i metri attorno e lungo il ferro. Assi come nel gioco: y in alto, il davanti verso +z.
"""
import argparse, os, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from bottino import _colori, _griglia, _lamina, _posa, _tornio  # noqa: E402
from oggetti import leggi_glb  # noqa: E402
from rada import insieme5, raddrizza, snellisci  # noqa: E402
from scolpisci import V, curva, giro, scrivi_glb  # noqa: E402
from statue import foto, liscio  # noqa: E402

MODELLI = os.path.join(QUI, "..", "..", "godot", "modelli")
T = 2 * np.pi
MASCHERE = {"hannya": 780, "okina": 700, "fanciulla": 560, "tengu": 700, "spettro": 760}


def _solo_fuori(p, n, c, f, soglia=0.16):
    """Via la pelle di dentro di un guscio: da davanti non si vede, e dal rovescio basta quella di fuori vista da dietro. La metà dei triangoli."""
    import bpy  # noqa: F401  (mathutils arriva con lui)
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    albero = BVHTree.FromPolygons([tuple(v) for v in p], [tuple(int(k) for k in t) for t in f])
    i = np.arange(48) + 0.5; z = 1 - 1.15 * i / 48; a = i * 2.39996; r = np.sqrt(1 - z * z); versi = [Vector((r[k] * np.cos(a[k]), r[k] * np.sin(a[k]), z[k])) for k in range(48)]
    fn = np.cross(p[f[:, 1]] - p[f[:, 0]], p[f[:, 2]] - p[f[:, 0]]); fn /= np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None]; m = p[f].mean(1) + fn * 0.004
    tieni = np.zeros(len(f), bool)
    for k in range(len(f)):
        q = Vector(m[k]); davanti = [v for v in versi if v.dot(Vector(fn[k])) > 0.05]; liberi = sum(albero.ray_cast(q, v, 4.0)[0] is None for v in davanti)
        tieni[k] = liberi > soglia * max(len(davanti), 8)
    f = f[tieni]; usa = np.unique(f); nuovi = np.zeros(len(p), int); nuovi[usa] = np.arange(len(usa))
    return p[usa], n[usa], c[usa], nuovi[f]


def _rada(forma, triangoli, colori=0.35):
    p, n, c, f = forma[:4]; k = (p.max(0) - p.min(0)).max(); tieni, g = snellisci(p / k, n, c, f, triangoli, colori); return p[tieni], raddrizza(p[tieni] / k, n[tieni], g, 0.55), c[tieni], g


def maschera(E, nome):
    p, n, c, f = _rada(_solo_fuori(*E["maschera_" + nome][:4]), MASCHERE[nome]); return p, n, c, f, p[:, :2].copy()


def campana(E):
    """La campana di Kotoba alta 1: la bocca in giù a y = -1, il drago che la regge con la testa a zero. Le bocche che urlano, le borchie e le scritte le dipinge lo shader."""
    pr = [(0.455, 0.000), (0.500, 0.006), (0.498, 0.030), (0.440, 0.075), (0.405, 0.190), (0.412, 0.212), (0.392, 0.236), (0.348, 0.500), (0.360, 0.522), (0.338, 0.548), (0.322, 0.690), (0.296, 0.735), (0.175, 0.790), (0.0, 0.800)]
    dentro = [(0.0, 0.700), (0.250, 0.660), (0.325, 0.420), (0.380, 0.140), (0.455, 0.000)]
    def gira(profilo, buio):
        x = _tornio(profilo, 12); a = np.tile(np.linspace(0, 1, 13), 2 * (len(profilo) - 1)); c = x[2].copy(); c[:, 0] = 0.30 if buio else np.clip(0.55 + 0.45 * liscio(0.0, 0.3, x[0][:, 1]), 0, 1)
        return x[0] - V(0, 1, 0), x[1], c, x[3], np.stack([a, x[0][:, 1]], 1)
    fuori, sotto = gira(pr, False), gira(dentro, True)
    p, n, c, f = E["kotoba_campana"][:4]; alto = p[:, 1].max(); m = (p[f][:, :, 1].min(1) > alto * 0.775) & (c[f][:, :, 1].max(1) < 0.5); f = f[m]; usa = np.unique(f); nuovi = np.zeros(len(p), int); nuovi[usa] = np.arange(len(usa))
    d = _rada((p[usa], n[usa], c[usa], nuovi[f]), 150); q = d[0] / alto - V(0, 1, 0)
    return insieme5(fuori, sotto, (q, d[1], d[2], d[3], np.stack([np.full(len(q), 0.5), q[:, 1] + 1], 1)))


def lanterna():
    """Un bariletto di carta nera sulle stecche, alto poco più di mezzo metro, appeso al suo filo: lo zero è dove il filo finisce nel niente. R del colore 1 = carta; G = 0 il legno; A = 0 la nappa e il filo."""
    v = np.linspace(0, 1, 8); r = 0.105 + 0.105 * np.sin(np.pi * (v * 0.94 + 0.03)) ** 0.65; carta = _tornio(list(zip(r, -0.86 + 0.50 * v)), 12); giri = np.tile(np.linspace(0, 1, 13), 14)
    carta = (*carta[:4], np.stack([giri, np.clip((carta[0][:, 1] + 0.86) / 0.50, 0, 1)], 1))
    def legno(pr):
        x = _tornio(pr, 12, 1); return (*x[:4], np.stack([np.tile(np.linspace(0, 1, 13), 2 * (len(pr) - 1)), x[0][:, 1]], 1))
    su = legno([(0.100, -0.372), (0.142, -0.366), (0.150, -0.345), (0.060, -0.305), (0.0, -0.300)]); giu = legno([(0.0, -0.905), (0.085, -0.900), (0.128, -0.872), (0.122, -0.852), (0.095, -0.850)])
    nappa = _tornio([(0.0, -1.20), (0.040, -1.19), (0.026, -1.02), (0.034, -0.965), (0.012, -0.90)], 6, 2); filo = _tornio([(0.0075, -0.31), (0.0075, -0.15), (0.0050, 0.0)], 3, 2)
    q = lambda x: (*x[:4], np.stack([np.arctan2(x[0][:, 0], x[0][:, 2]) / T + 0.5, x[0][:, 1]], 1))
    return insieme5(carta, su, giu, q(nappa), q(filo))


def _largo(v):
    """Mezza larghezza del petalo: stretto all'attacco, pieno a metà, e la punta che si chiude con una linea cava."""
    return 0.055 + 0.265 * np.sin(np.pi * np.clip(v, 0, 1) ** 0.92) ** 0.9 - 0.050 * np.clip(v, 0, 1) ** 3 - 0.035 * np.exp(-((v - 0.90) / 0.07) ** 2)


def petalo():
    """Un petalo di loto grasso, lungo 1 lungo +y, la faccia di dentro verso +z, appena a cucchiaio; quanto si apre lo decide lo shader, che lo piega. La costa gli corre sul dorso."""
    def fn(u, v):
        x = u * 2 - 1; largo = _largo(v); orlo = 1 + 0.035 * np.sin(v * 17 + x * 2) * np.abs(x) * (v > 0.2)
        return x * largo * orlo, v, 0.42 * largo * np.abs(x) ** 2.2 + 0.018 * np.cos(x * 9) * largo * 2 * np.sin(np.pi * v)
    x = _lamina(fn, 6, 8, lambda u, v: 0.050 * (1 - 0.72 * v) * (1 - 0.72 * np.abs(u * 2 - 1) ** 2.5) + 0.006, 0, 0, lambda u, v: 0.45 + 0.55 * np.clip(v * 1.5, 0, 1), True)
    p = x[0]; v = np.clip(p[:, 1], 0, 1); largo = _largo(v)
    return (*x[:4], np.stack([np.clip(p[:, 0] / largo, -1, 1), v], 1))


def _tubo(punti, raggi, lati, chiuso=False, materia=0, schiaccia=1.0):
    """Ferro tondo lungo una linea di punti. UV: metri attorno e metri lungo."""
    P = np.array(punti, float); R = np.array(raggi, float); m = len(P); d = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    if not chiuso:
        d[0] = P[1] - P[0]; d[-1] = P[-1] - P[-2]
    d /= np.linalg.norm(d, axis=1, keepdims=True); z = V(0, 0, 1); u = np.cross(d, z); u /= np.linalg.norm(u, axis=1, keepdims=True); w = np.cross(u, d)
    a = np.linspace(0, T, lati + 1); q = P[:, None] + (u[:, None] * np.cos(a)[None, :, None] + w[:, None] * np.sin(a)[None, :, None] * schiaccia) * R[:, None, None]; n = u[:, None] * np.cos(a)[None, :, None] + w[:, None] * np.sin(a)[None, :, None]
    l = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); uv = np.stack(np.broadcast_arrays(a[None] * R.mean(), l[:, None]), 2)
    if chiuso:
        q, n, uv = np.concatenate([q, q[:1]]), np.concatenate([n, n[:1]]), np.concatenate([uv, uv[:1] + V(0, l[-1] + np.linalg.norm(P[0] - P[-1]))])
    c = _colori(q.shape[0] * q.shape[1], materia).reshape(q.shape[0], q.shape[1], 4); c[..., 0] = np.clip(0.72 + 0.35 * np.cos(a)[None], 0, 1); c[..., 2] = np.clip(np.cos(a * 2)[None], 0, 1); x = _griglia(q, n, c); return (*x[:4], uv.reshape(-1, 2))


def _giro_anello(rotto):
    """Mezza ellisse, due fianchi: lungo 1 lungo y, largo sei decimi. Il ferro è consumato dove gli altri anelli tirano, in cima e in fondo."""
    a = (np.arange(10) + 0.5) / 10 * T; p = np.stack([np.sign(np.sin(a)) * np.abs(np.sin(a)) ** 0.80 * 0.215, np.sign(np.cos(a)) * np.abs(np.cos(a)) ** 0.72 * 0.400, 0.018 * np.sin(a * 2 + 0.6)], 1); r = 0.088 - 0.016 * np.abs(np.cos(a)) ** 3
    if rotto:                                                       # aperto di forza: un capo tirato in fuori, le punte strappate
        p = np.roll(p, 3, 0); r = np.roll(r, 3).copy(); k = np.linspace(0, 1, 10); p[:, 0] += 0.20 * k ** 3; p[:, 1] += 0.24 * k ** 4; p[:, 2] += 0.10 * k ** 3; r[0] *= 0.35; r[-1] *= 0.15
    return p, r


def anello(rotto=False):
    p, r = _giro_anello(rotto); return _tubo(p, r, 5, not rotto)


def ceppo():
    """Un ceppo da caviglia, aperto: due mezze lune di ferro sul loro perno, l'occhio della catena a sinistra, la linguetta della serratura strappata. L'occhio sta a zero, il ceppo pende verso -y."""
    def luna(da, a, dove, gira):
        an = np.radians(np.linspace(da, a, 8)); su = []
        for r, y in ((0.43, -0.15), (0.52, -0.17), (0.52, 0.17), (0.43, 0.15), (0.43, -0.15)):
            su.append(np.stack([np.cos(an) * r, np.sin(an) * r, np.full(8, y)], 1))
        G = giro(2, gira); pezzi = []
        for k in range(4):
            P = np.stack([su[k], su[k + 1]]); m = V(0, 0, -1) if k == 0 else V(0, 0, 1)
            Q = np.stack([np.stack([np.cos(an), np.sin(an), 0 * an], 1) * (1 if k == 1 else -1) if k in (1, 3) else np.tile(m, (8, 1))] * 2); c = _colori(16).reshape(2, 8, 4); c[..., 0] = 0.45 if k == 3 else 0.95; c[..., 2] = 0.8 if k in (0, 2) else 0.2
            x = _griglia(P, Q, c); pezzi.append((*x[:4], np.stack([np.tile(an * 0.48, 2), np.repeat([0.0, 0.3], 8)], 1)))
        x = insieme5(*pezzi); return (x[0] @ G.T + V(*dove), x[1] @ G.T, *x[2:])
    alto = luna(20, 172, (0, -0.72, 0), 0); sotto = luna(-172, -14, (0.045, -0.80, 0), -34)
    occhio = _tubo([(0.16 * np.cos(a), -0.07 + 0.15 * np.sin(a), 0) for a in np.arange(7) / 7 * T], [0.060] * 7, 5, True)
    chiodo = _griglia(*_cilindro((-0.49, -0.685, 0), 0.062, 0.23, 6)); lingua = _tubo([(0.47, -0.60, 0), (0.56, -0.545, 0.01), (0.64, -0.560, 0.03)], [0.085, 0.060, 0.012], 4)
    return insieme5(alto, sotto, occhio, chiodo, lingua)


def _cilindro(c, r, mezzo, lati):
    """Un perno lungo z: i fianchi e le due teste."""
    a = np.linspace(0, T, lati + 1); g = np.stack([np.cos(a), np.sin(a), 0 * a], 1); z = V(0, 0, 1); P = np.stack([0 * g - z * mezzo, g * r - z * mezzo, g * r + z * mezzo, 0 * g + z * mezzo]) + V(*c); Q = np.stack([0 * g - z, g * 0.8 - z * 0.6, g * 0.8 + z * 0.6, 0 * g + z]); C = _colori(P.shape[0] * P.shape[1], 0, 0.9, 0.5).reshape(*P.shape[:2], 4); return P, Q, C


def main():
    a = argparse.ArgumentParser(); a.add_argument("--foto", default=""); o = a.parse_args(); E = leggi_glb(os.path.join(MODELLI, "esattori.glb"))
    forme = {"maschera_" + k: maschera(E, k) for k in MASCHERE}
    forme.update({"campana": campana(E), "lanterna": lanterna(), "petalo": petalo(), "anello": anello(), "anello_rotto": anello(True), "ceppo": ceppo()})
    for k, x in forme.items():
        print("%-20s %5d vertici %5d triangoli  da %s a %s" % (k, len(x[0]), len(x[3]), np.round(x[0].min(0), 2).tolist(), np.round(x[0].max(0), 2).tolist()))
        if o.foto:
            foto(o.foto, k, x, lato=360, viste=((25, 8), (-60, 12), (180, 10)))
    dove = os.path.join(MODELLI, "aure.glb"); scrivi_glb(dove, forme); print("scritto", os.path.normpath(dove), os.path.getsize(dove) // 1024, "KB")


if __name__ == "__main__":
    main()
