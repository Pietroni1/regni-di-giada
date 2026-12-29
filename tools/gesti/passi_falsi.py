# -*- coding: utf-8 -*-
"""Passi falsi: il corpo che perde l'appoggio (note/mano.md). Due per arma, uguali per tutti nell'idea:
  inciampo_ARMA   il colpo finale a vuoto, che rimbalza: il piede davanti scivola, il busto cade in avanti, l'arma se ne va larga, l'altro piede arriva a riprenderlo
  barcolla_ARMA   chi prende in pieno un colpo grosso: spinto indietro sui talloni, il petto aperto, le braccia che cercano l'equilibrio
Partono e finiscono nella guardia della loro arma, come tutti. Durano poco: finiscono quando si può lanciare la tecnica dopo."""
from moto import *
from gesti import gesto, guardia
from lama import peso
from lunghe import tiene

# dove va la mano dell'arma mentre si cade in avanti, e mentre si è spinti indietro: (dove, lama) rispetto alla spalla; None = segue il busto
CADE = {'sword': ((-0.42, -0.44, 0.22), (-0.78, -0.30, 0.55)), 'daggers': ((-0.46, -0.36, 0.22), (-0.62, -0.25, 0.74)), 'bow': (None, None), 'fists': ((-0.50, -0.34, 0.22), None), 'staff': ((-0.44, -0.24, 0.26), (-0.62, 0.72, 0.32)),
        'falce': ((-0.30, -0.16, 0.54), (-0.86, 0.46, 0.10))}
SPINTO = {'sword': ((-0.46, -0.10, 0.12), (-0.70, 0.60, 0.38)), 'daggers': ((-0.46, 0.00, 0.14), (-0.60, 0.55, 0.58)), 'bow': (None, None), 'fists': ((-0.52, 0.10, 0.16), None), 'staff': ((-0.46, -0.06, 0.18), (-0.40, 0.89, 0.22)),
          'falce': ((-0.40, 0.02, 0.50), (-0.34, 0.94, -0.02))}


def _arma(p, voce, s='R'):
    dove, lama = voce
    if voce in (CADE['falce'], SPINTO['falce']):          # la falce si tiene come nei suoi gesti: l'asta storta, il ferro che tira
        return tiene(p, dove, lama)
    if dove is not None and lama is not None:
        p.mano(s, dove, lama=lama)
    elif dove is not None:
        p.mano(s, dove).dita(s, 'aperta')
    return p


def inciampo(a):
    g = guardia(a)
    # di spalle un busto che si china non si vede: conta che caschi di lato, col bacino giù e l'arma che tira verso terra
    scivola = Posa(g).bacino(sinistra=-0.04, su=-0.13, avanti=0.13).busto(gira=8, avanti=24, piega=-15).testa(gira=0, avanti=14, piega=-9).piede('L', avanti=0.13, sinistra=0.05, punta=9)
    _arma(scivola, CADE[a])
    cade = Posa(g).bacino(sinistra=-0.10, su=-0.29, avanti=0.24).busto(gira=22, avanti=36, piega=-27).testa(gira=8, avanti=26, piega=-16).piede('L', avanti=0.15, sinistra=0.05).piede('R', avanti=0.24, sinistra=-0.10, su=0.05, tallone=16)
    _arma(cade, CADE[a])
    if a in ('sword', 'staff', 'fists', 'falce'):
        cade.mano('L', (0.54, 0.14, 0.18)).dita('L', 'aperta')
    ripiglia = Posa(g).bacino(sinistra=-0.03, su=-0.16, avanti=0.16).busto(gira=4, avanti=20, piega=-6).testa(gira=0, avanti=8, piega=-3).piede('L', avanti=0.13, sinistra=0.03).piede('R', avanti=0.28, sinistra=-0.07)
    return peso(componi([(0.0, g), (0.15, scivola), (0.31, cade, 'ferma'), (0.52, ripiglia), (0.84, g)]), 0.05)


def barcolla(a):
    g = guardia(a)
    colpo = Posa(g).bacino(sinistra=-0.02, su=-0.06, avanti=-0.15).busto(gira=-14, avanti=-15, piega=-6).testa(gira=-8, avanti=-14, piega=-4).piede('L', avanti=-0.02, punta=14)
    _arma(colpo, SPINTO[a])
    cede = Posa(g).bacino(sinistra=-0.05, su=-0.22, avanti=-0.32).busto(gira=-20, avanti=-9, piega=-19).testa(gira=-6, avanti=6, piega=-10).piede('L', avanti=-0.13, punta=5).piede('R', avanti=-0.32, sinistra=-0.05)
    _arma(cede, SPINTO[a])
    if a in ('sword', 'staff', 'fists', 'falce'):
        cede.mano('L', (0.56, 0.16, 0.16)).dita('L', 'aperta')
    regge = Posa(g).bacino(su=-0.12, avanti=-0.20).busto(gira=-6, avanti=11, piega=-2).testa(gira=0, avanti=6).piede('L', avanti=-0.10).piede('R', avanti=-0.26, sinistra=-0.03)
    return peso(componi([(0.0, g), (0.12, colpo), (0.29, cede, 'ferma'), (0.50, regge), (0.82, g)]), 0.05, 0.0)


for _a, _n in (('sword', 'spada'), ('daggers', 'pugnali'), ('bow', 'arco'), ('fists', 'pugni'), ('staff', 'bastone'), ('falce', 'falce')):
    def _fa(f, a=_a):
        def fai():
            return f(a)
        fai.__code__ = fai.__code__.replace(co_filename=__file__)
        return fai
    gesto('inciampo_' + _n, _a, libero=0.74, intero=0.55)(_fa(inciampo))
    gesto('barcolla_' + _n, _a, libero=0.60, intero=0.55)(_fa(barcolla))
