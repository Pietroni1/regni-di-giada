# -*- coding: utf-8 -*-
"""gesti.py — l'elenco dei gesti e come si costruiscono. Ogni classe ha il suo file (lama.py, ombra.py, mietitore.py, negromante.py), i mostri con un'arma lunga
il loro (lunghe.py): una funzione per gesto, con davanti `@gesto(nome, arma, …)`, che rende un Moto. Le regole e le misure: note/gesti.md; gli strumenti:
LEGGIMI.md."""
import importlib
import os
import numpy as np
import moto as M

CLASSI = ['lama', 'ombra', 'pugni', 'negromante', 'lunghe', 'mietitore', 'passi_falsi', 'raccolta']
GUARDIE = {'sword': 'guardia_spada', 'daggers': 'guardia_pugnali', 'bow': 'guardia_arco', 'fists': 'guardia_pugni', 'staff': 'guardia_bastone'}
GUARDIE.update({a: 'guardia_bastone' for a in M.LUNGHE + (M.CANNA,)})          # da fermi i mostri con un'arma lunga stanno come il Negromante: arma diritta, sinistra aperta
GESTI = {}
_fatti = {}


def gesto(nome, arma, segni=(), scia=None, libero=None, anello=False, sella=False, corda=None, freccia=None, mano=None, da=None, intero=None, terra=None, fino=None, catena=False):
    """Dichiara un gesto.  segni: quando arriva a segno (secondi; uno o più)   scia: [da, a] in cui l'arma lascia la scia   libero: da quando se ne può
    fare un altro (se non lo si dice: ultimo segno + 0,35)   anello: gira finché serve (guardie, `lancio`)   sella: solo dalla vita in su, seduti
    corda: [da, a] in cui la mano tiene la corda dell'arco   freccia: da quando la freccia è in mano (prima della corda)
    mano: che cosa colpisce, per i controlli ('R', 'L', 'piede_R', …; se non lo si dice: l'arma)
    da: il gesto ad anello da cui si parte, se non è la guardia (chi rilascia un incantesimo parte da `lancio`)
    intero: fino a quell'istante comanda anche le gambe pure se chi gioca cammina (scatti, salti, giri su sé stessi)
    terra: quando il ferro batte a terra, se non è lo stesso istante in cui arriva a segno: polvere, sassi e tonfo partono lì
    fino: fin dove arriva, in metri dal centro della figura a scala 1; chi sta più in là il gioco lo colpisce con `NOME_lungo`"""
    # catena: comincia dove finisce il gesto prima di lui, non dalla guardia (i controlli lo sanno)
    def dentro(f):
        GESTI[nome] = dict(fn=f, arma=arma, segni=[round(float(x), 3) for x in segni], scia=scia, libero=libero, anello=anello, sella=sella,
                           corda=corda, freccia=freccia, mano=mano, da=da, intero=intero, terra=terra, fino=fino, catena=catena, file=os.path.basename(f.__code__.co_filename))
        return f
    return dentro


def costruisci(nome):
    if nome not in _fatti:
        if nome not in GESTI:
            raise SystemExit('gesto «%s» sconosciuto. Ci sono: %s' % (nome, ', '.join(GESTI)))
        m = GESTI[nome]['fn']()
        m.arma = GESTI[nome]['arma']
        _fatti[nome] = m
    return _fatti[nome]


def guardia(arma):
    """La posa da cui partono e in cui finiscono tutti i gesti di un'arma: il primo istante della sua guardia ad anello."""
    m = costruisci(GUARDIE[arma])
    return M.Posa(m, 0.0, arma)


def sella(arma=''):
    """Seduti sul destriero, mani sulle redini: da qui partono i gesti in sella (contano solo dalla vita in su)."""
    return M.Posa(M.clip('gioco:sella'), 0.0, arma)


def inizio(nome):
    """La posa da cui deve partire un gesto."""
    v = GESTI[nome]
    return M.Posa(costruisci(v['da']), 0.0, v['arma']) if v['da'] else sella(v['arma']) if v['sella'] else guardia(v['arma'])


def misure(nome):
    """Quello che finisce in godot/dati/gesti.json."""
    v, m = GESTI[nome], costruisci(nome)
    d = {'dura': round(m.dura, 3)}
    if v['segni']:
        d['segni'] = v['segni']
    if not v['anello']:
        d['libero'] = round(min(m.dura, v['libero'] if v['libero'] is not None else (max(v['segni']) + 0.35 if v['segni'] else m.dura * 0.7)), 3)
    if v['scia']:
        d['scia'] = [round(float(x), 3) for x in v['scia']]
    if v['corda']:
        d['corda'] = [round(float(x), 3) for x in v['corda']]
    if v['intero'] is not None:
        d['intero'] = round(min(m.dura, float(v['intero'])), 3)
    if v['terra'] is not None:
        d['terra'] = round(float(v['terra']), 3)
    if v['fino'] is not None:
        d['fino'] = round(float(v['fino']), 3)
    if v['freccia'] is not None:
        d['freccia'] = round(float(v['freccia']), 3)
    due = due_mani(m, v['arma'])
    if due:
        d['due'] = due
    return d


def due_mani(m, arma):
    """[da, a]: il tratto in cui la sinistra tiene la stessa arma della destra (il pugno sta sull'asse). I gesti sono disegnati sulle spalle dell'uomo: agli
    altri corpi arrivano solo le rotazioni, e sulla donna la sinistra passava una spanna oltre il manico. Il client in quel tratto ce la riporta."""
    if arma not in ('sword', 'staff', M.CANNA) + M.LUNGHE:
        return None
    gq, _ = m.mondo()
    asse = M.qv(gq[:, M.O['hand_R']], M.PRESE[('R', arma)]['lama'])
    d = m.pugno('L') - m.pugno('R')
    lungo = np.sum(d * asse, -1)
    i = np.flatnonzero((np.linalg.norm(d - asse * lungo[:, None], axis=-1) < 0.025) & (np.abs(lungo) < 1.1))
    if not len(i):
        return None
    tratto = max(np.split(i, np.flatnonzero(np.diff(i) > 1) + 1), key=len)
    return [round(float(tratto[0]) / M.FPS, 3), round(float(tratto[-1]) / M.FPS, 3)] if len(tratto) > 0.15 * M.FPS else None


for _c in CLASSI:
    if os.path.exists(os.path.join(M.QUI, _c + '.py')):
        importlib.import_module(_c)
