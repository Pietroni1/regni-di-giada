# -*- coding: utf-8 -*-
"""Il gesto di chi raccoglie (note/mestieri.md): un ginocchio a terra, la sinistra che cerca lo stelo in basso, lo stringe e lo tira su. Uno per arma, `cogli_ARMA`, perché l'altra mano l'arma la tiene.
Le vene e i cristalli non hanno un gesto loro: si spaccano con l'arma che si ha in mano, coi colpi di sempre (godot/script/raccolta.gd)."""
from moto import *
from gesti import gesto, guardia
from lama import peso
from lunghe import tiene

# dove sta la mano dell'arma mentre l'altra lavora: (dove, lama) dalla spalla destra. L'arco sta nella sinistra: coglie la destra.
POSATA = {'sword': ((-0.34, -0.42, -0.06), (-0.62, -0.30, -0.72)), 'daggers': ((-0.36, -0.40, 0.04), (-0.60, -0.42, -0.68)), 'fists': ((-0.22, -0.50, 0.24), None), 'staff': ((-0.52, -0.10, 0.24), (-0.10, 0.98, 0.10)), 'falce': ((-0.42, 0.08, 0.44), (-0.26, 0.96, 0.04))}


def cogli(a):
    g = guardia(a); s, o = ('R', 'L') if a == 'bow' else ('L', 'R'); v = 1 if s == 'L' else -1

    def giu(p, mano, scende, chino):
        p.bacino(sinistra=-0.03 * v, su=scende, avanti=0.02).busto(gira=-14 * v, avanti=chino, piega=5 * v).testa(gira=6 * v, avanti=chino * 0.82)
        p.piede('L', avanti=0.20, sinistra=0.04).piede('R', avanti=-0.16, sinistra=-0.05, su=0.055, tallone=46)
        if mano is not None:
            p.mano(s, mano, dita=(0.0, -0.9, 0.45)).dita(s, 'morbida')
        if a == 'falce':
            tiene(p, *POSATA[a])
        elif a != 'bow':
            dove, lama = POSATA[a]
            p.mano(o, dove, lama=lama) if lama else p.mano(o, dove)
        return p
    scende = giu(Posa(g), (0.02 * v, -0.44, 0.44), -0.34, 26)
    cerca = giu(Posa(g), (-0.10 * v, -0.60, 0.34), -0.60, 44)
    stringe = giu(Posa(g), (-0.12 * v, -0.62, 0.36), -0.62, 48).dita(s, 'pugno')
    tira = giu(Posa(g), (0.05 * v, -0.30, 0.40), -0.50, 26).dita(s, 'pugno')
    guarda = giu(Posa(g), (0.02 * v, -0.10, 0.44), -0.20, 10).dita(s, 'pugno')
    return peso(componi([(0.0, g), (0.20, scende), (0.42, cerca, 'ferma'), (0.66, stringe, 'ferma'), (0.86, tira), (1.04, guarda), (1.36, g)]), 0.04, 0.0)


for _a, _n in (('sword', 'spada'), ('daggers', 'pugnali'), ('bow', 'arco'), ('fists', 'pugni'), ('staff', 'bastone'), ('falce', 'falce')):
    def _fa(a=_a):
        def fai():
            return cogli(a)
        fai.__code__ = fai.__code__.replace(co_filename=__file__)
        return fai
    gesto('cogli_' + _n, _a, libero=1.05, intero=1.30)(_fa())
