# Regni di Giada — anteprima senza GPU dei capi addosso a un corpo: pochi secondi, prima di ricostruire tutto e passare da Godot.
#   python3 tools/blender/anteprima_capi.py corpo.glb mistico_base,mistico_4 uscita.png [--da 1.2] [--a 9] [--viste fronte,lato,dietro]
#       [--px 700] [--capelli lunghi_u]
# `corpo.glb` è quello appena costruito (SOLO_CORPO=base_uomo … importa_eroi.py) o quello del progetto (client/assets/modelli). Si vede
# solo la parte fra le quote --da e --a (metri). Un colore per parte; niente materiali: serve per giudicare la forma.
import argparse
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
from anteprima import disegna

COLORI = {'stoffa': (0.86, 0.84, 0.80), 'stoffa2': (0.45, 0.50, 0.62), 'fascia': (0.25, 0.42, 0.62), 'regno': (0.72, 0.16, 0.14),
          'cuoio': (0.42, 0.28, 0.18), 'suola': (0.2, 0.15, 0.12), 'piastre': (0.45, 0.60, 0.58), 'lamelle': (0.55, 0.2, 0.18),
          'bordo': (0.88, 0.70, 0.32), 'grani': (0.40, 0.26, 0.16), 'gemma': (0.4, 0.85, 1.0), 'carta': (0.92, 0.84, 0.60),
          'cordone': (0.62, 0.18, 0.16), 'nappa': (0.62, 0.18, 0.16), 'piume': (0.14, 0.14, 0.17), 'ciocche': (0.30, 0.28, 0.32)}

a = argparse.ArgumentParser()
a.add_argument('corpo')
a.add_argument('capi')
a.add_argument('uscita')
a.add_argument('--da', type=float, default=1.2)
a.add_argument('--a', type=float, default=9.0)
a.add_argument('--viste', default='fronte,tre_quarti,lato,dietro')
a.add_argument('--px', type=int, default=700)
a.add_argument('--capelli', default='')
o = a.parse_args()
voluti = [f'capo_{c}__' for c in o.capi.split(',') if c] + ([f'capo_capelli_{o.capelli}__'] if o.capelli else [])

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=o.corpo)
V, T, C, n = [], [], [], 0
for ob in bpy.data.objects:
    if ob.type != 'MESH' or not ob.vertex_groups:            # (le forme delle ossa non c'entrano)
        continue
    capo = ob.name.startswith('capo_')
    if capo and not any(ob.name.startswith(p) for p in voluti):
        continue
    me = ob.data
    me.calc_loop_triangles()
    v = np.array([ob.matrix_world @ x.co for x in me.vertices], float)
    t = np.array([tuple(x.vertices) for x in me.loop_triangles], int)
    q = v[t][:, :, 2]
    t = t[(q.min(axis=1) > o.da) & (q.max(axis=1) < o.a)]
    if not len(t):
        continue
    parte = ob.name.rsplit('__', 1)[-1].split('.')[0] if capo else ''
    colore = np.tile(np.array(COLORI.get(parte, (0.7, 0.7, 0.7)) if capo else (0.80, 0.58, 0.46)), (len(t), 1))
    print(f'{ob.name}: {len(t)} triangoli')
    V.append(v)
    T.append(t + n)
    C.append(colore)
    if capo:                                   # le stoffe si vedono anche dal rovescio
        T.append(t[:, ::-1] + n)
        C.append(colore * 0.62)
    n += len(v)
V, T, C = np.concatenate(V), np.concatenate(T), np.concatenate(C)
usati = np.unique(T)
nuovo = -np.ones(len(V), int)
nuovo[usati] = np.arange(len(usati))
disegna(o.uscita, V[usati], nuovo[T], C, viste=o.viste.split(','), px=o.px)
