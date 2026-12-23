# -*- coding: utf-8 -*-
"""Gesti della Lama (spada): guardia, tre colpi normali, tecniche, sella."""
from moto import *
from gesti import gesto, guardia, sella

A = 'sword'


@gesto('guardia_spada', A, anello=True)
def guardia_spada():
    return clip('ual1:Sword_Idle', A)


@gesto('spada_1', A, segni=[0.45], scia=[0.34, 0.58])
def spada_1():
    """Fendente dall'alto a destra in basso a sinistra: la spada sale dietro la spalla, il corpo si torce e scarica col passo."""
    g = guardia(A)
    m = clip('ual1:Sword_Attack', A)
    m = m.tempo([(0.0, 0.0), (0.27, 0.27), (0.345, 0.34), (0.45, 0.54), (0.70, 0.78), (1.53, 1.32)])
    # nel movimento di partenza l'affondo è lungo 1,4 m e scivola: qui avanza il piede davanti, quello dietro fa perno, il corpo scende meno
    m.sposta([(0.0, (0, 0, 0)), (0.32, (0, 0, -0.05)), (0.52, (0, 0.13, 0.26)), (0.74, (0, 0.13, 0.26)), (1.05, (0, 0, 0))], piedi=False)
    m.passi(g, [('L', 0.30, 0.45, 0.03, 0.42, 8), ('R', 0.34, 0.52, 0, 0, -38, 14), ('R', 0.76, 0.95, 0, 0), ('L', 0.84, 1.10, 0, 0)])
    return m.dalla_guardia(g, 0.10).verso_guardia(g, 0.90)


@gesto('prova_pose', A, segni=[0.45], scia=[0.34, 0.60])
def prova_pose():
    """Lo stesso colpo costruito dalle pose, per provare `componi`."""
    g = guardia(A)
    carica = Posa(g).bacino(sinistra=-0.02, su=-0.03, avanti=-0.10, gira=-55, china=4).busto(gira=-80, avanti=-4, piega=-6)
    carica.mano('R', (-0.12, 0.34, -0.22), lama=(0.25, 0.75, -0.65)).mano('L', (0.05, -0.12, 0.52), dita=(0, 0.2, 1), pollice=(0, 1, 0)).dita('L', 'aperta')
    colpo = Posa(g).bacino(sinistra=0.02, su=-0.12, avanti=0.16, gira=-10, china=8).busto(gira=8, avanti=18, piega=6)
    colpo.mano('R', (0.10, -0.02, 0.62), lama=(0.25, 0.15, 0.95), filo=(0.6, -0.8, 0)).mano('L', (0.28, -0.25, -0.10)).piede('L', avanti=0.16)
    segue = Posa(colpo).bacino(su=-0.03, gira=8).busto(gira=38, avanti=24, piega=8)
    segue.mano('R', (0.38, -0.42, 0.34), lama=(0.65, -0.60, 0.10), filo=(0.2, -0.6, -0.8)).mano('L', (0.30, -0.20, -0.30))
    return componi([(0.0, g), (0.34, carica, 'ferma'), (0.45, colpo), (0.60, segue, 'ferma'), (1.25, g)])
