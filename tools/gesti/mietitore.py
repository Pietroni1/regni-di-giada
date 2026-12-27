# -*- coding: utf-8 -*-
"""Gesti del Mietitore: una falce a due mani, alta più di lui. È la famiglia `falce` dei mostri (lunghe.py) in mano a chi gioca: stessa presa, stessi attrezzi
(`tiene`, `brandisci`), ma tempi più stretti, perché fra un colpo e l'altro c'è un secondo, e archi più larghi, perché si guarda di spalle.

Il peso sta in cima: prima gira il bacino, poi il busto, e il ferro arriva per ultimo e trascina tutti avanti. Le mani quasi non si vedono lavorare. Un
colpo di falce non si ferma sul nemico: gli passa attraverso e finisce dall'altra parte, e da lì comincia quello dopo."""
from moto import *
from gesti import gesto, guardia, sella
from lunghe import tiene, brandisci, AVVIO
import negromante as N

A = 'falce'


def _torna(g):
    """L'ultima posa prima della guardia: la falce di nuovo dritta, la sinistra che la lascia."""
    p = Posa(g).bacino(sinistra=0.03, su=-0.05, avanti=0.04, gira=-6).busto(gira=-2, avanti=1, piega=0)
    tiene(p, (-0.20, -0.16, 0.46), (0.04, 0.97, 0.22))
    return p.mano('L', (0.34, -0.36, 0.34), dita=(0.4, 0.1, 0.9)).dita('L', 'morbida')


def _leva(g, sin=0.08):
    p = Posa(g).bacino(sinistra=sin, su=-0.13, avanti=0.10, gira=26).busto(gira=44, avanti=6, piega=4)
    tiene(p, (0.06, 0.0, 0.56), (0.42, 0.88, 0.24), -0.36)
    return p.piede('L', sinistra=0.15, avanti=0.24, gira=14).piede('R', gira=-20, tallone=20)


# ------------------------------------------------------------------ colpi base
@gesto('falciata', A, segni=[0.40], scia=[0.27, 0.60], libero=0.80)
def falciata():
    """La falciata: il ferro cerca il fondo a destra, poi il bacino riparte e lui lo insegue da un fianco all'altro, all'altezza della vita, largo quanto le braccia."""
    g = guardia(A)
    via = Posa(g).bacino(sinistra=-0.06, su=-0.10, avanti=-0.05, gira=-34).busto(gira=-46, avanti=5, piega=-5)
    tiene(via, (-0.16, -0.20, 0.52), (-0.60, 0.79, 0.0))
    carica = Posa(g).bacino(sinistra=-0.13, su=-0.18, avanti=-0.12, gira=-54, china=2).busto(gira=-78, avanti=9, piega=-13).testa(gira=-12, avanti=2)
    tiene(carica, (-0.10, -0.24, 0.45), (-0.86, 0.24, -0.45), -0.60)
    carica.piede('L', tallone=26)
    mezzo = Posa(g).bacino(sinistra=0.04, su=-0.21, avanti=0.06, gira=-6, china=4).busto(gira=-36, avanti=13, piega=-7)
    tiene(mezzo, (-0.04, -0.28, 0.44), (-0.97, 0.0, 0.10), -0.55)
    mezzo.piede('L', sinistra=0.13, avanti=0.22, gira=14)
    colpo = Posa(g).bacino(sinistra=0.13, su=-0.25, avanti=0.16, gira=24, china=5).busto(gira=22, avanti=16, piega=1)
    tiene(colpo, (0.20, -0.22, 0.38), (-0.20, -0.18, 0.96), -0.48)
    colpo.piede('L', sinistra=0.13, avanti=0.22, gira=18).piede('R', gira=-20, tallone=28)
    segue = Posa(colpo).bacino(sinistra=0.06, su=0.02, avanti=0.02, gira=46, china=4).busto(gira=70, avanti=13, piega=8).testa(gira=10, avanti=2)
    tiene(segue, (0.22, -0.18, 0.36), (0.74, 0.02, 0.67), -0.40)
    segue.piede('R', gira=-4, tallone=36)
    fine = Posa(segue).bacino(sinistra=0.01, su=0.03, gira=54, china=3).busto(gira=90, avanti=11, piega=11).testa(gira=14, avanti=0)
    tiene(fine, (0.22, -0.14, 0.38), (0.95, 0.24, 0.20), -0.42)
    fine.piede('R', gira=4, tallone=38)
    return brandisci([(0.0, g), (0.12, via), (0.25, carica, 'ferma'), (0.335, mezzo), (0.405, colpo), (0.50, segue), (0.64, fine, 'ferma'), (0.86, _leva(g)), (1.02, _torna(g)), (1.25, g)],
                     frusta=1.2, prende=0.13, lascia=0.18, strada=[AVVIO, (0.75, (0.26, 0.02, 0.48), (0.74, 0.60, 0.30))])


def _gira(v, gradi):
    """Un vettore (sinistra, su, avanti) voltato a sinistra di tanti gradi."""
    r = np.radians(gradi)
    return np.array([v[0] * np.cos(r) + v[2] * np.sin(r), v[1], -v[0] * np.sin(r) + v[2] * np.cos(r)])


@gesto('mulinello', A, segni=[0.46], scia=[0.26, 0.72], libero=0.90, intero=0.76)
def mulinello():
    """Un giro intero verso sinistra, perno sul piede davanti: la falce sta ferma fra le mani, tesa, ed è il corpo che la porta attorno. In mezzo secondo passa su tutti."""
    g = guardia(A)
    q, b = g.risolvi()
    gp = CORPO.mondo(q[None], b[None])[1][0]
    perno, destro, fianchi = gp[O['foot_L']], gp[O['foot_R']], gp[O['hips']]

    def giro(a, su=-0.18, piega=0.0, stacca=0.0, tesa=0.0):
        """Il corpo voltato di `a` gradi attorno al piede sinistro: piede destro e fianchi gli girano intorno."""
        d, f = _gira(destro - perno, a + 24) - (destro - perno), _gira(fianchi - perno, a + 24) - (fianchi - perno)
        p = Posa(g).bacino(sinistra=f[0] * 0.75, su=su, avanti=f[2] * 0.75, gira=a, china=4).busto(gira=a - 14, avanti=13, piega=piega).testa(gira=a, avanti=4)
        tiene(p, (0.02, -0.20, 0.48 + tesa), _gira(np.array([-0.62, 0.02, 0.78]), a - 14), -0.52)
        return p.piede('L', 0.0, 0.0, gira=a + 24).piede('R', d[0], d[2], su=stacca, gira=a - 6)
    via = Posa(g).bacino(sinistra=-0.05, su=-0.10, avanti=-0.04, gira=-34).busto(gira=-46, avanti=5, piega=-5)
    tiene(via, (-0.16, -0.20, 0.52), (-0.60, 0.79, 0.0))
    carica = Posa(g).bacino(sinistra=-0.12, su=-0.19, avanti=-0.10, gira=-52, china=3).busto(gira=-76, avanti=10, piega=-12).testa(gira=-12, avanti=2)
    tiene(carica, (-0.10, -0.24, 0.45), (-0.90, 0.16, -0.40), -0.60)
    carica.piede('L', tallone=20)
    torna = giro(346, su=-0.06)
    tiene(torna, (-0.14, -0.18, 0.48), (-0.10, 0.96, 0.22))
    return brandisci([(0.0, g), (0.12, via), (0.24, carica, 'ferma'), (0.33, giro(30, stacca=0.05)), (0.42, giro(125, su=-0.20, stacca=0.10)), (0.51, giro(225, su=-0.20, stacca=0.10)), (0.60, giro(315, stacca=0.04)),
                      (0.72, giro(368, su=-0.16, piega=6), 'ferma'), (0.98, torna), (1.22, g)], frusta=0.4, prende=0.12, lascia=0.20)


# ------------------------------------------------------------------ colpi base delle due Vie (shared/vie.js)
@gesto('primo_taglio', A, segni=[0.40], scia=[0.27, 0.60], libero=0.80)
def primo_taglio():
    """Primo Taglio: rasoterra, come si falcia davvero. Scende tutto sulle gambe, il ferro corre basso all'altezza dei ginocchi, e finisce aperto a sinistra."""
    g = guardia(A)
    via = Posa(g).bacino(sinistra=-0.06, su=-0.16, avanti=-0.04, gira=-34, china=6).busto(gira=-46, avanti=16, piega=-5)
    tiene(via, (-0.14, -0.28, 0.48), (-0.74, 0.62, 0.0))
    carica = Posa(g).bacino(sinistra=-0.12, su=-0.27, avanti=-0.12, gira=-54, china=10).busto(gira=-78, avanti=20, piega=-14).testa(gira=-12, avanti=-6)
    tiene(carica, (-0.08, -0.30, 0.44), (-0.90, 0.12, -0.42), -0.60)
    carica.piede('L', tallone=26)
    mezzo = Posa(g).bacino(sinistra=0.04, su=-0.34, avanti=0.05, gira=-6, china=14).busto(gira=-34, avanti=32, piega=-7).testa(gira=0, avanti=-4)
    tiene(mezzo, (0.0, -0.40, 0.42), (-0.97, -0.08, 0.16), -0.55)
    mezzo.piede('L', sinistra=0.15, avanti=0.20, gira=16)
    colpo = Posa(g).bacino(sinistra=0.12, su=-0.38, avanti=0.13, gira=24, china=16).busto(gira=22, avanti=36, piega=2).testa(gira=0, avanti=-4)
    tiene(colpo, (0.20, -0.42, 0.34), (-0.20, -0.30, 0.93), -0.48)
    colpo.piede('L', sinistra=0.15, avanti=0.20, gira=20).piede('R', gira=-20, tallone=32)
    segue = Posa(colpo).bacino(sinistra=0.06, su=0.05, avanti=0.02, gira=46, china=11).busto(gira=68, avanti=28, piega=9).testa(gira=8, avanti=0)
    tiene(segue, (0.22, -0.34, 0.34), (0.78, -0.12, 0.61), -0.42)
    segue.piede('R', gira=-4, tallone=38)
    fine = Posa(segue).bacino(sinistra=0.01, su=0.05, gira=54, china=8).busto(gira=88, avanti=21, piega=11).testa(gira=14, avanti=0)
    tiene(fine, (0.22, -0.18, 0.40), (0.95, 0.20, 0.22), -0.42)
    fine.piede('R', gira=4, tallone=40)
    return brandisci([(0.0, g), (0.12, via), (0.25, carica, 'ferma'), (0.335, mezzo), (0.405, colpo), (0.50, segue), (0.64, fine, 'ferma'), (0.86, _leva(g)), (1.02, _torna(g)), (1.25, g)],
                     frusta=1.2, prende=0.13, lascia=0.18, strada=[AVVIO, (0.75, (0.26, 0.02, 0.50), (0.74, 0.60, 0.30))])


@gesto('vena_aperta', A, segni=[0.38], scia=[0.10, 0.30], libero=0.74, mano='L')
def vena_aperta():
    """Vena Aperta: il palmo sinistro passa sul filo della falce che tiene ritta di fianco; il braccio si raccoglie, e il sangue lo butta addosso al nemico a mano
    aperta, col busto che gli va dietro."""
    g = guardia(A)
    filo = Posa(g).bacino(su=-0.07, avanti=-0.02, gira=-16).busto(gira=-26, avanti=4, piega=-2).testa(gira=-4, avanti=4)
    filo.mano('R', (-0.16, -0.16, 0.44), lama=(0.30, 0.94, 0.14)).mano('L', (-0.06, 0.24, 0.46), dita=(-0.4, 0.7, 0.5), pollice=(-0.5, 0.4, -0.7)).dita('L', 'aperta')
    carica = Posa(g).bacino(sinistra=-0.05, su=-0.14, avanti=-0.10, gira=-40, china=2).busto(gira=-62, avanti=4, piega=-8).testa(gira=-8, avanti=2)
    carica.mano('R', (-0.40, -0.18, 0.26), lama=(-0.10, 0.99, 0.02)).mano('L', (-0.26, -0.04, 0.34), dita=(-0.8, 0.3, 0.2), pollice=(0.1, 0.7, -0.7)).dita('L', 'pugno')
    colpo = Posa(g).bacino(sinistra=0.08, su=-0.18, avanti=0.22, gira=10, china=10).busto(gira=20, avanti=20, piega=4).testa(gira=0, avanti=4)
    colpo.mano('R', (-0.54, -0.14, 0.06), lama=(-0.34, 0.92, -0.18)).mano('L', (0.20, 0.02, 0.70), dita=(0.35, 0.05, 0.93), pollice=(-0.1, 0.98, 0.0)).dita('L', 'aperta')
    colpo.piede('L', sinistra=0.08, avanti=0.32, gira=8).piede('R', gira=-28, tallone=24)
    fine = Posa(colpo).bacino(su=0.02, avanti=0.0, gira=20, china=8).busto(gira=36, avanti=17, piega=6).testa(gira=2, avanti=4)
    fine.mano('R', (-0.55, -0.12, 0.02), lama=(-0.36, 0.91, -0.20)).mano('L', (0.52, -0.02, 0.46), dita=(0.80, 0.05, 0.60), pollice=(0.0, 0.98, 0.0)).dita('L', 'aperta')
    return N.compone([(0.0, g), (0.13, filo), (0.26, carica, 'ferma'), (0.38, colpo), (0.48, fine), (0.60, fine, 'ferma'), (1.12, g)])


# ------------------------------------------------------------------ la catena (27 dicembre): la falce non si ferma, è lei che porta in giro lui
@gesto('giro_falce', A, segni=[0.42], scia=[0.04, 0.60], libero=0.78, intero=0.44, catena=True)
def giro_falce():
    """La falce ha finito il taglio a sinistra e non si ferma: gli fa fare un giro intero su sé stesso e ripassa davanti, rasoterra. Metà del Mulinello e poi il Primo Taglio."""
    giro = mulinello().tempo([(0.40, 0.0), (0.51, 0.12), (0.60, 0.21), (0.72, 0.32)])
    taglio = primo_taglio().tempo([(0.25, 0.0), (0.335, 0.10), (0.405, 0.18), (0.50, 0.28), (0.64, 0.42), (0.86, 0.64), (1.25, 1.02)])
    return giro.poi(taglio, sfuma=0.09, accosta=False)


@gesto('calata_falce', A, segni=[0.35], scia=[0.20, 0.50], libero=0.76, catena=True)
def calata_falce():
    """La falce sale di slancio da sinistra, scavalca la testa e cala davanti col suo peso. È la Mietitura presa da metà."""
    return mietitura().tempo([(0.17, 0.0), (0.30, 0.14), (0.42, 0.27), (0.50, 0.35), (0.62, 0.48), (0.83, 0.70), (1.42, 1.22)])


@gesto('mulinello_via', A, segni=[0.29], scia=[0.06, 0.55], libero=0.74, intero=0.62, catena=True)
def mulinello_via():
    """Un altro giro senza tornare in guardia: il Mulinello da quando la falce è già tesa a destra, che è dove il giro prima l'ha lasciata."""
    return mulinello().tempo([(0.21, 0.0), (0.26, 0.08), (0.33, 0.16), (0.42, 0.26), (0.51, 0.35), (0.60, 0.44), (0.72, 0.56), (0.98, 0.84), (1.22, 1.08)])


@gesto('vena_lama', A, segni=[0.31], scia=[0.18, 0.50], libero=0.70, catena=True)
def vena_lama():
    """Vena Aperta, il secondo colpo: il braccio è già aperto in fuori, e il sangue adesso lo lancia la falce, passando da un fianco all'altro. È la Falciata presa da metà."""
    return falciata().tempo([(0.14, 0.0), (0.25, 0.13), (0.335, 0.24), (0.405, 0.32), (0.50, 0.42), (0.64, 0.56), (0.86, 0.78), (1.25, 1.12)])


# ------------------------------------------------------------------ colpi finali
@gesto('mietitura', A, segni=[0.50], scia=[0.38, 0.66], libero=0.94)
def mietitura():
    """Dall'alto: la falce sale sopra la spalla destra, resta lassù un respiro, e viene giù di traverso col corpo che le crolla dietro."""
    g = guardia(A)
    via = Posa(g).bacino(sinistra=-0.05, su=-0.10, avanti=-0.05, gira=-30).busto(gira=-40, avanti=7, piega=-6)
    tiene(via, (-0.18, -0.10, 0.52), (-0.34, 0.93, 0.10))
    carica = Posa(g).bacino(sinistra=-0.11, su=-0.03, avanti=-0.17, gira=-44, china=-5).busto(gira=-58, avanti=-9, piega=-16).testa(gira=-8, avanti=6)
    tiene(carica, (0.10, 0.47, 0.15), (-0.60, 0.70, -0.39), -0.53)
    carica.piede('L', sinistra=0.03, avanti=0.02, su=0.10, gira=4, tallone=24)
    mezzo = Posa(g).bacino(sinistra=0.03, su=-0.13, avanti=0.11, gira=-8, china=5).busto(gira=-16, avanti=10, piega=-6)
    tiene(mezzo, (0.05, 0.18, 0.48), (-0.64, 0.56, 0.52), -0.52)
    mezzo.piede('L', sinistra=0.09, avanti=0.34, su=0.02, gira=8)
    colpo = Posa(g).bacino(sinistra=0.11, su=-0.29, avanti=0.24, gira=20, china=9).busto(gira=30, avanti=28, piega=5)
    tiene(colpo, (0.20, -0.27, 0.33), (-0.04, -0.20, 0.97), -0.49)
    colpo.piede('L', sinistra=0.10, avanti=0.36, gira=14).piede('R', gira=-22, tallone=32)
    segue = Posa(colpo).bacino(sinistra=0.04, su=-0.03, avanti=0.02, gira=34, china=10).busto(gira=62, avanti=30, piega=11).testa(gira=4, avanti=2)
    tiene(segue, (0.17, -0.30, 0.38), (0.56, -0.36, 0.74), -0.42)
    segue.piede('R', gira=-10, tallone=36)
    fine = Posa(segue).bacino(su=0.012, gira=37, china=9).busto(gira=70, avanti=27, piega=12).testa(gira=6, avanti=2)
    tiene(fine, (0.16, -0.30, 0.38), (0.66, -0.32, 0.68), -0.42)
    return brandisci([(0.0, g), (0.13, via), (0.31, carica, 'ferma'), (0.43, mezzo), (0.505, colpo), (0.59, segue), (0.76, fine, 'ferma'), (1.02, _leva(g)), (1.18, _torna(g)), (1.42, g)],
                     prende=0.18, lascia=0.22, strada=[AVVIO, (0.90, (0.20, 0.03, 0.52), (0.70, 0.40, 0.58))])


@gesto('decapitazione', A, segni=[0.54], scia=[0.38, 0.78], libero=1.00, intero=0.66)
def decapitazione():
    """All'altezza del collo. Si raccoglie tutto a destra e basso, il ferro nascosto dietro la schiena; poi un passo, e il taglio passa dritto da una spalla
    all'altra, con le braccia distese, e finisce alto dietro di lui, il mento sulla spalla, a guardare cadere."""
    g = guardia(A)
    via = Posa(g).bacino(sinistra=-0.06, su=-0.12, avanti=-0.06, gira=-36).busto(gira=-48, avanti=8, piega=-6)
    tiene(via, (-0.16, -0.18, 0.52), (-0.66, 0.74, -0.08))
    carica = Posa(g).bacino(sinistra=-0.15, su=-0.27, avanti=-0.15, gira=-60, china=4).busto(gira=-88, avanti=14, piega=-14).testa(gira=-14, avanti=0)
    tiene(carica, (-0.06, -0.16, 0.44), (-0.70, 0.16, -0.70), -0.58)
    carica.piede('L', tallone=30)
    tesa = Posa(carica).bacino(sinistra=-0.012, su=-0.02, gira=-63).busto(gira=-93, avanti=15, piega=-16).testa(gira=-14, avanti=0)
    tiene(tesa, (-0.06, -0.15, 0.44), (-0.62, 0.16, -0.77), -0.58)
    tesa.piede('L', tallone=34)
    mezzo = Posa(g).bacino(sinistra=0.03, su=-0.17, avanti=0.12, gira=-4, china=2).busto(gira=-32, avanti=9, piega=-6)
    tiene(mezzo, (0.02, 0.0, 0.50), (-0.97, 0.13, 0.22), -0.55)
    mezzo.piede('L', sinistra=0.12, avanti=0.38, gira=12)
    colpo = Posa(g).bacino(sinistra=0.13, su=-0.17, avanti=0.27, gira=26, china=2).busto(gira=22, avanti=6, piega=1)
    tiene(colpo, (0.16, 0.05, 0.52), (-0.16, 0.10, 0.98), -0.50)
    colpo.piede('L', sinistra=0.12, avanti=0.40, gira=18).piede('R', gira=-20, tallone=34)
    segue = Posa(colpo).bacino(sinistra=0.05, su=0.03, avanti=0.02, gira=50, china=0).busto(gira=74, avanti=0, piega=6).testa(gira=8, avanti=2)
    tiene(segue, (0.18, 0.06, 0.48), (0.80, 0.16, 0.58), -0.44)
    segue.piede('R', gira=-2, tallone=42)
    fine = Posa(segue).bacino(sinistra=0.0, su=0.04, avanti=-0.01, gira=58, china=-3).busto(gira=98, avanti=-7, piega=9).testa(gira=20, avanti=4)
    tiene(fine, (0.24, 0.12, 0.40), (0.86, 0.50, -0.08), -0.44)
    fine.piede('R', gira=6, tallone=46)
    leva = Posa(g).bacino(sinistra=0.08, su=-0.08, avanti=0.13, gira=28).busto(gira=46, avanti=2, piega=4)
    tiene(leva, (0.10, 0.06, 0.55), (0.42, 0.88, 0.22), -0.38)
    leva.piede('L', sinistra=0.12, avanti=0.36, gira=12).piede('R', gira=-20, tallone=20)
    return brandisci([(0.0, g), (0.14, via), (0.31, carica), (0.38, tesa, 'ferma'), (0.47, mezzo), (0.545, colpo), (0.64, segue), (0.88, fine, 'ferma'), (1.12, leva), (1.30, _torna(g)), (1.56, g)],
                     frusta=1.25, prende=0.18, lascia=0.22, strada=[AVVIO, (1.0, (0.26, 0.10, 0.50), (0.70, 0.68, 0.20))])


@gesto('luna_sangue', A, segni=[0.50], scia=[0.36, 0.74], libero=0.96)
def luna_sangue():
    """Da terra: il ferro graffia il suolo dietro di lui, poi le gambe spingono e la falce sale di traverso fino ad aprirgli le braccia; dalla punta si stacca la luna."""
    g = guardia(A)
    via = Posa(g).bacino(sinistra=-0.05, su=-0.12, avanti=-0.05, gira=-30).busto(gira=-40, avanti=8, piega=-6)
    tiene(via, (-0.16, -0.20, 0.52), (-0.66, 0.74, -0.06))
    carica = Posa(g).bacino(sinistra=-0.15, su=-0.31, avanti=-0.12, gira=-52, china=6).busto(gira=-78, avanti=21, piega=-15).testa(gira=-12, avanti=-4)
    tiene(carica, (-0.02, -0.38, 0.35), (-0.80, -0.20, -0.56), -0.56)
    carica.piede('L', tallone=28)
    mezzo = Posa(g).bacino(sinistra=0.0, su=-0.28, avanti=0.04, gira=-6, china=4).busto(gira=-34, avanti=17, piega=-7)
    tiene(mezzo, (0.10, -0.22, 0.44), (-0.92, -0.24, 0.30), -0.54)
    mezzo.piede('L', sinistra=0.12, avanti=0.20, gira=12)
    colpo = Posa(g).bacino(sinistra=0.12, su=-0.15, avanti=0.16, gira=24, china=2).busto(gira=24, avanti=7, piega=2)
    tiene(colpo, (0.12, -0.14, 0.46), (-0.20, 0.06, 0.98), -0.50)
    colpo.piede('L', sinistra=0.12, avanti=0.22, gira=16).piede('R', gira=-20, tallone=30)
    segue = Posa(colpo).bacino(sinistra=0.05, su=0.14, avanti=0.02, gira=42, china=-2).busto(gira=62, avanti=-4, piega=6).testa(gira=4, avanti=2)
    tiene(segue, (0.14, 0.02, 0.47), (0.54, 0.58, 0.61), -0.46)
    segue.piede('R', gira=-4, tallone=44)
    fine = Posa(segue).bacino(sinistra=0.01, su=0.02, avanti=-0.01, gira=48, china=-4).busto(gira=72, avanti=-12, piega=9).testa(gira=6, avanti=4)
    tiene(fine, (0.25, 0.18, 0.39), (0.50, 0.84, 0.23), -0.46)
    fine.piede('R', gira=2, tallone=46)
    leva = Posa(g).bacino(sinistra=0.07, su=-0.06, avanti=0.08, gira=24).busto(gira=42, avanti=0, piega=4)
    tiene(leva, (0.12, 0.10, 0.54), (0.32, 0.92, 0.22), -0.38)
    leva.piede('L', sinistra=0.12, avanti=0.20, gira=12).piede('R', gira=-20, tallone=18)
    return brandisci([(0.0, g), (0.14, via), (0.33, carica, 'ferma'), (0.44, mezzo), (0.51, colpo), (0.60, segue), (0.80, fine, 'ferma'), (1.0, leva), (1.18, _torna(g)), (1.44, g)],
                     prende=0.18, lascia=0.22, strada=[AVVIO])


# ------------------------------------------------------------------ interruzione e scatto
@gesto('uncino', A, segni=[0.26], scia=[0.10, 0.52], libero=0.66)
def uncino():
    """La falce parte in avanti con tutto il braccio (la catena la porta lontano), morde, e lui la strappa indietro al fianco con le due mani e il peso del corpo."""
    g = guardia(A)
    carica = Posa(g).bacino(sinistra=-0.05, su=-0.08, avanti=-0.08, gira=-40).busto(gira=-58, avanti=0, piega=-6).testa(gira=-6, avanti=2)
    tiene(carica, (-0.24, 0.10, 0.10), (-0.34, 0.86, -0.38))
    carica.mano('L', (0.10, -0.10, 0.52), dita=(0.0, 0.2, 1.0), pollice=(0.2, 1.0, 0.0)).dita('L', 'aperta')
    lancia = Posa(g).bacino(sinistra=0.06, su=-0.15, avanti=0.22, gira=16, china=4).busto(gira=30, avanti=18, piega=-4)
    tiene(lancia, (0.06, 0.02, 0.66), (0.0, 0.10, 0.99))
    lancia.mano('L', (0.50, -0.20, -0.16), dita=(0.8, -0.2, -0.4), pollice=(0.2, 1.0, 0.0)).dita('L', 'aperta')
    lancia.piede('L', sinistra=0.04, avanti=0.36, gira=4).piede('R', gira=-30, tallone=26)
    morde = Posa(lancia).bacino(su=-0.02, avanti=0.02).busto(gira=26, avanti=19, piega=-4)
    tiene(morde, (0.05, 0.0, 0.64), (-0.04, 0.06, 1.0), -0.42)
    strappa = Posa(g).bacino(sinistra=-0.08, su=-0.20, avanti=-0.12, gira=-46, china=-2).busto(gira=-62, avanti=-10, piega=-10).testa(gira=-4, avanti=4)
    tiene(strappa, (-0.14, -0.22, 0.34), (-0.06, 0.34, 0.94), -0.50)
    strappa.piede('L', sinistra=0.04, avanti=0.30, gira=4, tallone=-6).piede('R', gira=-46)
    return brandisci([(0.0, g), (0.12, carica), (0.26, lancia), (0.34, morde, 'ferma'), (0.48, strappa), (0.60, strappa, 'ferma'), (0.80, _torna(g)), (1.0, g)], due_versi=True, prende=0.08, lascia=0.18)


@gesto('balzo_corvo', A, segni=[0.31], scia=[0.18, 0.44], libero=0.78, intero=0.64, terra=0.33)
def balzo_corvo():
    """Un balzo con la falce sopra la testa e le ginocchia raccolte; cade col ferro davanti, un ginocchio a terra."""
    g = guardia(A)
    molla = Posa(g).bacino(su=-0.06, avanti=0.04, gira=-24, china=6).busto(gira=-36, avanti=14, piega=-4)
    tiene(molla, (-0.10, 0.0, 0.50), (-0.40, 0.90, 0.0))
    aria = Posa(g).bacino(su=0.20, avanti=0.13, gira=-20, china=-6).busto(gira=-30, avanti=-14, piega=-8).testa(gira=-2, avanti=6)
    tiene(aria, (0.06, 0.50, 0.20), (-0.44, 0.76, -0.48), -0.54)
    aria.piede('L', sinistra=0.02, avanti=0.32, su=0.40, gira=0, tallone=30).piede('R', avanti=-0.02, su=0.30, gira=-20, tallone=50)
    cade = Posa(g).bacino(sinistra=0.03, su=-0.04, avanti=0.22, gira=2, china=8).busto(gira=6, avanti=22, piega=0)
    tiene(cade, (0.10, 0.06, 0.50), (-0.22, 0.52, 0.82), -0.52)
    cade.piede('L', sinistra=0.06, avanti=0.46, su=0.16, gira=4).piede('R', su=0.14, gira=-24, tallone=40)
    colpo = Posa(g).bacino(sinistra=0.05, su=-0.40, avanti=0.30, gira=14, china=14).busto(gira=26, avanti=38, piega=3).testa(gira=0, avanti=6)
    tiene(colpo, (0.10, -0.34, 0.36), (-0.10, -0.24, 0.96), -0.50)
    colpo.piede('L', sinistra=0.07, avanti=0.52, gira=8).piede('R', gira=-26, tallone=46, su=0.02)
    regge = Posa(colpo).bacino(su=-0.03, gira=15, china=15).busto(gira=28, avanti=41, piega=3).testa(gira=0, avanti=6)
    tiene(regge, (0.10, -0.36, 0.35), (-0.09, -0.29, 0.95), -0.50)
    leva = Posa(g).bacino(sinistra=0.03, su=-0.20, avanti=0.18, gira=4, china=6).busto(gira=8, avanti=16, piega=0)
    tiene(leva, (0.08, -0.04, 0.54), (-0.12, 0.60, 0.79), -0.48)
    leva.piede('L', sinistra=0.06, avanti=0.50, gira=6).piede('R', gira=-30, tallone=20)
    return brandisci([(0.0, g), (0.09, molla), (0.19, aria), (0.265, cade), (0.335, colpo), (0.48, regge, 'ferma'), (0.70, leva), (0.88, _torna(g)), (1.10, g)], frusta=0.5, prende=0.09, lascia=0.18)


# ------------------------------------------------------------------ difesa, aura, Risveglio
def _pianta(g, alto=0.0, gira=-10):
    """La falce piantata davanti a sé, dritta, le due mani una sull'altra."""
    p = Posa(g).bacino(su=-0.10 + alto, avanti=0.06, gira=gira).busto(gira=gira + 2, avanti=6, piega=0).testa(gira=0, avanti=2)
    tiene(p, (0.16, -0.26 + alto, 0.50), (0.02, 1.0, 0.0), -0.16)
    return p


@gesto('sudario', A, segni=[0.32], scia=[0, 0], libero=0.80, terra=0.32)
def sudario():
    """La falce sale di un palmo e batte a terra col puntale, dritta davanti a lui: le spalle si chiudono, il mento scende. Un cancello che si serra."""
    g = guardia(A)
    su = Posa(g).bacino(su=0.02, avanti=0.02, gira=-12).busto(gira=-10, avanti=-7, piega=0).testa(gira=0, avanti=-4)
    tiene(su, (0.12, 0.08, 0.50), (0.02, 1.0, -0.04), -0.20)
    su.piede('R', tallone=16)
    batte = _pianta(g, -0.10).testa(gira=0, avanti=10).busto(gira=-8, avanti=13, piega=0)
    batte.piede('L', sinistra=0.08, avanti=0.10, gira=6).piede('R', sinistra=-0.08, gira=-30)
    tiene(batte, (0.16, -0.30, 0.46), (0.02, 1.0, -0.02), -0.16)
    regge = Posa(batte).bacino(su=0.012).busto(gira=-8, avanti=12, piega=0)
    tiene(regge, (0.16, -0.29, 0.46), (0.02, 1.0, -0.02), -0.16)
    return brandisci([(0.0, g), (0.18, su, 'ferma'), (0.32, batte), (0.66, regge, 'ferma'), (1.12, g)], forza=0.0, prende=0.12, lascia=0.26)


@gesto('patto_sangue', A, segni=[0.40], scia=[0, 0], libero=1.0)
def patto_sangue():
    """La sinistra passa sul filo, si chiude a pugno e si porta al petto; poi si apre in basso, e quello che cade torna su."""
    g = guardia(A)
    filo = Posa(g).bacino(su=-0.08, avanti=0.02, gira=-10).busto(gira=-14, avanti=5, piega=0).testa(gira=-2, avanti=6)
    filo.mano('R', (-0.12, -0.18, 0.44), lama=(0.40, 0.90, 0.16)).mano('L', (0.02, 0.26, 0.46), dita=(-0.3, 0.7, 0.6), pollice=(-0.6, 0.4, -0.6)).dita('L', 'aperta')
    pugno = Posa(g).bacino(su=-0.12, avanti=0.0, gira=-8).busto(gira=-8, avanti=10, piega=0).testa(gira=0, avanti=14)
    pugno.mano('R', (-0.26, -0.26, 0.36), lama=(0.10, 0.99, 0.06)).mano('L', (-0.18, -0.06, 0.34), dita=(-0.6, 0.6, 0.3), pollice=(0.2, 0.6, -0.8)).dita('L', 'pugno')
    apre = Posa(g).bacino(su=0.02, avanti=0.05, gira=-14, china=-4).busto(gira=-16, avanti=-13, piega=-3).testa(gira=0, avanti=-16)
    apre.mano('R', (-0.52, -0.10, 0.24), lama=(-0.20, 0.97, 0.02)).mano('L', (0.54, -0.18, 0.20), dita=(0.80, -0.10, 0.50), pollice=(0.3, 0.2, -0.9)).dita('L', 'aperta')
    return N.compone([(0.0, g), (0.24, filo), (0.44, pugno, 'ferma'), (0.70, apre), (0.92, apre, 'ferma'), (1.40, g)])


@gesto('ali_corvo', A, segni=[0.45], scia=[0.20, 0.54], libero=0.80)
def ali_corvo():
    """Le braccia si aprono come ali, la falce da una parte e la mano vuota dall'altra: di lì partono i corvi."""
    return N.aura_anime()


@gesto('luna_rossa', A, segni=[0.35], scia=[0.44, 0.74], libero=1.12)
def luna_rossa():
    """Si piega sulla falce, stretta al petto con le due mani; poi la strappa in alto con una sola, il corpo inarcato, e il cielo diventa rosso."""
    g = guardia(A)
    chiude = Posa(g).bacino(su=-0.20, avanti=0.0, gira=-8, china=4).busto(gira=-6, avanti=22, piega=0).testa(gira=0, avanti=20)
    tiene(chiude, (0.12, -0.24, 0.40), (0.05, 0.98, 0.18), -0.24)
    trema = Posa(chiude).bacino(su=-0.02).busto(gira=-6, avanti=25, piega=0)
    tiene(trema, (0.12, -0.25, 0.39), (0.05, 0.97, 0.22), -0.24)
    alza = Posa(g).bacino(su=0.05, avanti=0.05, gira=-18, china=-6).busto(gira=-24, avanti=-17, piega=-6).testa(gira=0, avanti=-22)
    tiene(alza, (-0.26, 0.36, 0.42), (-0.10, 0.99, 0.02))
    alza.mano('L', (0.56, -0.16, 0.06), dita=(0.85, -0.3, 0.2), pollice=(0.2, 0.4, -0.9)).dita('L', 'aperta').piede('L', tallone=22, su=0.02).piede('R', tallone=16, su=0.012)
    regge = Posa(alza).bacino(su=0.006).busto(gira=-24, avanti=-18, piega=-6).testa(gira=0, avanti=-22)
    tiene(regge, (-0.26, 0.39, 0.41), (-0.12, 0.99, 0.0))
    regge.mano('L', (0.57, -0.14, 0.04), dita=(0.85, -0.26, 0.2), pollice=(0.2, 0.4, -0.9)).dita('L', 'aperta')
    return brandisci([(0.0, g), (0.20, chiude), (0.42, trema, 'ferma'), (0.66, alza), (1.02, regge, 'ferma'), (1.5, g)], forza=0.0, prende=0.16, lascia=0.12, fremito=[(0.20, 0.44, 1.6, 13.0)])


# ------------------------------------------------------------------ Suprema
@gesto('marea_rossa', A, segni=[0.56, 0.98, 1.40, 1.82], scia=[0, 0], libero=2.0, intero=1.9)
def marea_rossa():
    """Marea Rossa: si apre i polsi verso terra, chino, poi tira su l'onda con le due braccia, lento e a fatica, fino a stare inarcato con la falce in alto da una
    parte e la mano dall'altra; e la richiude quattro volte, un cenno per volta."""
    g = guardia(A)
    versa = Posa(g).bacino(su=-0.24, avanti=0.04, gira=-8, china=14).busto(gira=-8, avanti=36, piega=0).testa(gira=0, avanti=14)
    versa.mano('R', (-0.30, -0.44, 0.40), lama=(-0.40, 0.90, 0.16)).mano('L', (0.26, -0.50, 0.42), dita=(0.4, -0.7, 0.5), pollice=(0.7, 0.4, 0.3)).dita('L', 'aperta')
    versa.piede('L', sinistra=0.12, avanti=0.06, gira=16)
    su = Posa(g).bacino(su=0.02, avanti=0.02, gira=-10, china=-6).busto(gira=-10, avanti=-16, piega=0).testa(gira=0, avanti=-20)
    su.mano('R', (-0.42, 0.42, 0.24), lama=(-0.28, 0.95, 0.06)).mano('L', (0.44, 0.44, 0.24), dita=(0.4, 0.85, 0.2), pollice=(-0.4, 0.2, -0.9)).dita('L', 'aperta')
    su.piede('L', sinistra=0.12, avanti=0.06, gira=14, tallone=14).piede('R', tallone=12)
    giu = Posa(g).bacino(su=-0.10, avanti=0.12, gira=-6, china=8).busto(gira=-4, avanti=18, piega=0).testa(gira=0, avanti=4)
    giu.mano('R', (-0.30, 0.08, 0.58), lama=(-0.14, 0.92, 0.36)).mano('L', (0.26, 0.02, 0.66), dita=(0.1, -0.1, 0.99), pollice=(-0.9, 0.2, 0.0)).dita('L', 'aperta')
    giu.piede('L', sinistra=0.12, avanti=0.14, gira=12).piede('R', tallone=16)
    alta = Posa(g).bacino(su=-0.02, avanti=0.05, gira=-9, china=-1).busto(gira=-9, avanti=-4, piega=0).testa(gira=0, avanti=-8)
    alta.mano('R', (-0.40, 0.30, 0.38), lama=(-0.24, 0.95, 0.18)).mano('L', (0.40, 0.32, 0.40), dita=(0.3, 0.7, 0.6), pollice=(-0.6, 0.3, -0.6)).dita('L', 'aperta')
    alta.piede('L', sinistra=0.12, avanti=0.14, gira=12).piede('R', tallone=12)
    return N.compone([(0.0, g), (0.20, versa), (0.44, su), (0.56, giu), (0.80, alta), (0.98, giu), (1.22, alta), (1.40, giu), (1.64, alta), (1.82, giu), (1.96, giu, 'ferma'), (2.45, g)])


@gesto('grande_messe', A, segni=[0.55, 1.10, 1.65], scia=[0.38, 1.92], libero=2.10, intero=1.95)
def grande_messe():
    """Tre falciate enormi, quasi tutte della figura che gli si alza alle spalle: lui dà la prima di diritto, poi leva il ferro sopra la testa, e con l'ultima lo pianta."""
    g = guardia(A)
    via = Posa(g).bacino(sinistra=-0.06, su=-0.12, avanti=-0.06, gira=-36).busto(gira=-48, avanti=8, piega=-6)
    tiene(via, (-0.16, -0.18, 0.52), (-0.66, 0.74, -0.08))
    destra = Posa(g).bacino(sinistra=-0.15, su=-0.24, avanti=-0.13, gira=-58, china=3).busto(gira=-86, avanti=12, piega=-14).testa(gira=-14, avanti=0)
    tiene(destra, (-0.08, -0.18, 0.44), (-0.76, 0.22, -0.61), -0.58)
    destra.piede('L', tallone=30)
    uno = Posa(g).bacino(sinistra=0.13, su=-0.23, avanti=0.20, gira=24, china=4).busto(gira=20, avanti=14, piega=1)
    tiene(uno, (0.18, -0.16, 0.44), (-0.20, -0.06, 0.98), -0.49)
    uno.piede('L', sinistra=0.14, avanti=0.28, gira=16).piede('R', gira=-20, tallone=30)
    sinistra = Posa(g).bacino(sinistra=0.19, su=-0.19, avanti=0.18, gira=56, china=2).busto(gira=92, avanti=8, piega=11).testa(gira=16, avanti=0)
    tiene(sinistra, (0.24, -0.06, 0.38), (0.88, 0.30, -0.36), -0.42)
    sinistra.piede('L', sinistra=0.14, avanti=0.28, gira=22).piede('R', gira=6, tallone=42)
    due = Posa(g).bacino(sinistra=0.08, su=-0.10, avanti=0.14, gira=20, china=0).busto(gira=30, avanti=0, piega=4).testa(gira=0, avanti=0)
    tiene(due, (0.06, 0.20, 0.50), (0.30, 0.95, 0.10), -0.44)
    due.piede('L', sinistra=0.14, avanti=0.28, gira=12).piede('R', gira=-24, tallone=18)
    alta = Posa(g).bacino(sinistra=-0.10, su=-0.02, avanti=-0.06, gira=-44, china=-6).busto(gira=-58, avanti=-13, piega=-15).testa(gira=-8, avanti=8)
    tiene(alta, (0.08, 0.50, 0.14), (-0.56, 0.72, -0.41), -0.54)
    alta.piede('L', sinistra=0.06, avanti=0.20, su=0.14, gira=4, tallone=20).piede('R', gira=-40)
    mezzo = Posa(g).bacino(sinistra=0.0, su=-0.14, avanti=0.14, gira=-8, china=5).busto(gira=-16, avanti=10, piega=-6)
    tiene(mezzo, (0.05, 0.18, 0.48), (-0.64, 0.56, 0.52), -0.52)
    mezzo.piede('L', sinistra=0.08, avanti=0.42, su=0.06, gira=6)
    tre = Posa(g).bacino(sinistra=0.08, su=-0.36, avanti=0.32, gira=16, china=13).busto(gira=28, avanti=36, piega=4).testa(gira=0, avanti=6)
    tiene(tre, (0.13, -0.32, 0.36), (-0.08, -0.24, 0.96), -0.50)
    tre.piede('L', sinistra=0.09, avanti=0.52, gira=10).piede('R', gira=-26, tallone=42, su=0.02)
    regge = Posa(tre).bacino(su=-0.03, gira=17, china=14).busto(gira=30, avanti=39, piega=4).testa(gira=0, avanti=6)
    tiene(regge, (0.13, -0.34, 0.35), (-0.07, -0.29, 0.95), -0.50)
    leva = Posa(g).bacino(sinistra=0.04, su=-0.18, avanti=0.18, gira=6, china=6).busto(gira=10, avanti=14, piega=0)
    tiene(leva, (0.08, -0.02, 0.54), (-0.10, 0.66, 0.74), -0.48)
    leva.piede('L', sinistra=0.09, avanti=0.50, gira=8).piede('R', gira=-30, tallone=18)
    return brandisci([(0.0, g), (0.15, via), (0.36, destra, 'ferma'), (0.55, uno), (0.78, sinistra, 'ferma'), (1.08, due), (1.42, alta, 'ferma'), (1.56, mezzo), (1.655, tre), (1.92, regge, 'ferma'), (2.16, leva), (2.36, _torna(g)), (2.62, g)],
                     frusta=1.1, prende=0.18, lascia=0.22, strada=[AVVIO, (0.92, (0.26, 0.04, 0.50), (0.74, 0.62, 0.26))])


# ------------------------------------------------------------------ in sella (contano solo dalla vita in su)
def _raccolta(g):
    p = Posa(g).busto(gira=-4, avanti=4, piega=0).testa(gira=0, avanti=0)
    return p.mano('R', (-0.20, -0.40, 0.32), lama=(0.05, 0.96, 0.26))


@gesto('sella_falce', A, segni=[0.44], scia=[0.26, 0.62], libero=0.80, sella=True)
def sella_falce():
    """La sinistra alle redini; la falce scende larga dal fianco destro del destriero e passa davanti."""
    g = sella(A)
    su = Posa(g).busto(gira=-24, avanti=0, piega=-4).testa(gira=0, avanti=0)
    su.mano('R', (-0.36, -0.26, 0.20), lama=(0.08, 0.97, 0.16))
    carica = Posa(g).busto(gira=-62, avanti=2, piega=-10).testa(gira=-4, avanti=0)
    carica.mano('R', (-0.44, -0.04, 0.08), lama=(-0.52, 0.66, -0.54)).mano('L', (-0.02, -0.46, 0.36), dita=(-0.1, 0.0, 1.0)).dita('L', 'pugno')
    mezzo = Posa(g).busto(gira=-22, avanti=10, piega=-10).testa(gira=0, avanti=0)
    mezzo.mano('R', (-0.42, -0.26, 0.40), lama=(-0.96, -0.06, 0.26))
    colpo = Posa(g).busto(gira=22, avanti=16, piega=-6).testa(gira=0, avanti=0)
    colpo.mano('R', (-0.12, -0.34, 0.56), lama=(-0.14, -0.20, 0.97)).mano('L', (-0.02, -0.50, 0.16), dita=(-0.1, 0.1, 1.0)).dita('L', 'pugno')
    segue = Posa(g).busto(gira=38, avanti=13, piega=0).testa(gira=2, avanti=0)
    segue.mano('R', (0.06, -0.24, 0.54), lama=(0.66, 0.22, 0.72)).mano('L', (-0.02, -0.50, 0.14), dita=(-0.1, 0.1, 1.0)).dita('L', 'pugno')
    return N.compone([(0.0, g), (0.10, su), (0.27, carica, 'ferma'), (0.38, mezzo), (0.46, colpo), (0.62, segue, 'ferma'), (0.94, _raccolta(g)), (1.05, _raccolta(g)), (1.18, g)])


@gesto('solco', A, segni=[0.44], scia=[0.26, 0.62], libero=0.80, sella=True)
def solco():
    """La stessa falciata, più bassa: il taglio continua da solo per terra."""
    return sella_falce()


@gesto('zoccoli_pira', A, segni=[0.42], scia=[0, 0], libero=0.80, sella=True)
def zoccoli_pira():
    """La falce levata dritta al cielo, poi il puntale batte sulla staffa: gli zoccoli si accendono."""
    g = sella(A)
    alza = Posa(g).busto(gira=-20, avanti=-10, piega=4).testa(gira=0, avanti=-14)
    alza.mano('R', (-0.24, 0.30, 0.42), lama=(-0.02, 0.99, 0.08))
    batte = Posa(g).busto(gira=6, avanti=18, piega=-10).testa(gira=0, avanti=8)
    batte.mano('R', (-0.34, -0.40, 0.30), lama=(-0.06, 0.98, 0.16))
    return N.compone([(0.0, g), (0.22, alza), (0.30, alza, 'ferma'), (0.42, batte), (0.58, batte, 'ferma'), (0.92, _raccolta(g)), (1.1, g)])


@gesto('calata_boia', A, segni=[0.34], scia=[0.20, 0.44], libero=1.05, intero=1.05, terra=0.34)
def calata_boia():
    """Dalla sella: raccolto in aria (la capriola la fa il gioco), si apre all'ultimo e pianta la falce a terra; tiene, poi si raccoglie di nuovo per tornare su."""
    g = guardia(A)
    chiuso = Posa(g).bacino(su=0.10, avanti=0.0, gira=-6, china=24).busto(gira=-6, avanti=46, piega=0).testa(gira=0, avanti=26)
    tiene(chiuso, (0.06, -0.22, 0.34), (-0.10, 0.90, 0.42))
    chiuso.piede('L', sinistra=0.0, avanti=0.10, su=0.62, gira=0, tallone=30).piede('R', avanti=0.06, su=0.58, gira=-10, tallone=40)
    apre = Posa(g).bacino(su=0.06, avanti=0.06, gira=-14, china=4).busto(gira=-18, avanti=6, piega=-6)
    tiene(apre, (0.06, 0.42, 0.28), (-0.34, 0.86, -0.20), -0.52)
    apre.piede('L', sinistra=0.04, avanti=0.30, su=0.26, gira=4).piede('R', su=0.22, gira=-24, tallone=36)
    colpo = Posa(g).bacino(sinistra=0.05, su=-0.42, avanti=0.26, gira=14, china=14).busto(gira=26, avanti=40, piega=3).testa(gira=0, avanti=8)
    tiene(colpo, (0.10, -0.34, 0.36), (-0.10, -0.26, 0.96), -0.50)
    colpo.piede('L', sinistra=0.07, avanti=0.44, gira=8).piede('R', gira=-26, tallone=46, su=0.02)
    regge = Posa(colpo).bacino(su=-0.02, gira=15, china=15).busto(gira=27, avanti=42, piega=3).testa(gira=0, avanti=8)
    tiene(regge, (0.10, -0.36, 0.35), (-0.09, -0.30, 0.95), -0.50)
    return brandisci([(0.0, g), (0.13, chiuso), (0.24, apre), (0.355, colpo), (0.58, regge, 'ferma'), (0.78, chiuso), (0.88, chiuso, 'ferma'), (1.08, g)], frusta=0.4, prende=0.13, lascia=0.14)


@gesto('ruota_falci', A, segni=[0.16, 0.46, 0.76], scia=[0.10, 0.92], libero=1.25, intero=1.25)
def ruota_falci():
    """In piedi sulla sella, la falce tesa di lato a due mani, il corpo che le fa da contrappeso. Il giro lo fa il gioco; in fondo si riabbassa."""
    g = guardia(A)
    sale = Posa(g).bacino(su=-0.08, avanti=0.02, gira=-14).busto(gira=-20, avanti=8, piega=4)
    tiene(sale, (-0.10, -0.12, 0.48), (-0.70, 0.60, 0.20), -0.50)
    ruota = Posa(g).bacino(sinistra=0.05, su=-0.14, avanti=0.02, gira=-8, china=-2).busto(gira=-30, avanti=-4, piega=12).testa(gira=0, avanti=4)
    tiene(ruota, (-0.04, -0.12, 0.46), (-0.98, 0.10, -0.10), -0.54)
    ruota.piede('L', sinistra=0.10, gira=20).piede('R', sinistra=-0.10, gira=-34)
    piena = Posa(ruota).bacino(sinistra=0.015, su=-0.015).busto(gira=-32, avanti=-6, piega=14).testa(gira=0, avanti=4)
    tiene(piena, (-0.04, -0.10, 0.46), (-0.98, 0.14, -0.12), -0.54)
    cala = Posa(g).bacino(sinistra=-0.02, su=-0.10, gira=-22).busto(gira=-30, avanti=5, piega=2)
    tiene(cala, (-0.16, -0.18, 0.52), (-0.50, 0.86, 0.08))
    return brandisci([(0.0, g), (0.11, sale), (0.24, ruota), (0.50, piena, 'ferma'), (0.84, ruota, 'ferma'), (1.06, cala), (1.32, g)], frusta=0.5, prende=0.11, lascia=0.18)
