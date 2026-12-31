"""La musica dei posti lontani, seconda parte: Selva, Distesa, Vestigia e Lago (di giorno e di notte), le tre Prove del Sigillo, l'Arena.
Sono partiture scritte per i Regni di Giada, battuta per battuta; la notazione è spiegata in testa a orchestra.py, i brani dei villaggi e
delle terre stanno in brani.py.

Il filo è lo stesso, il **motivo dei Regni** (la re fa~mi: quinto, primo, terzo e chiude sul secondo grado). Ma ogni posto gli fa una cosa sola,
sempre diversa, e quella cosa è l'idea del brano:
  selva      il motivo passa di canna in canna; il suo scivolo (fa~mi) è la cerniera fra due scale di cinque note, e il bosco inverdisce
  distesa    il caldo lo storce: la terza sale, il secondo grado scende
  vestigia   non arriva in fondo: dove dovrebbe esserci l'ultima nota c'è il trono vuoto. Nessuno la suona, fino alla fine
  lago       ha il suo riflesso nell'acqua: ogni nota sopra il sol4 ne ha una sotto, alla stessa distanza. Di notte si sta dall'altra parte
  cripta     i passi di chi non c'è: sta nel basso, a brandelli, finché qualcuno accende i lumi
  forgia     è il ritmo del martello: due, due, tre
  giardino   gira a valzer, e non si posa mai
  arena      tre schiere di tamburi, ognuna col suo passo, che alla fine battono insieme
In fondo c'è il boss di una Prova: è quello del mondo, contro il tempo."""
import brani
from orchestra import SR, Brano, Voce, altezza, arpeggio, ritmo, spartito
from sintesi import caso

BOSCO = dict(t60=((125, 1.9), (500, 2.0), (2000, 1.8), (8000, 0.9)), durata=3.6, anticipo=0.018, cresce=0.022, taglio=230.0)          # fra i tronchi: corto e fitto


def alza(cosa, semitoni, tempo=4, forza=0.6):
    """La stessa musica, qualche semitono più su."""
    s = lambda n: None if n is None else n + semitoni
    voci = spartito(cosa, tempo, forza) if isinstance(cosa, str) else cosa
    return [Voce(v.b, [n + semitoni for n in v.note], v.dur, v.forza, v.segni, s(v.da), s(v.grazia), v.respiro) for v in voci]


def fiammelle(nome, giro, quante, passo=.25, forza=.5, tempo=4, dura=1.0):
    """Lumi che tremano: per ogni battuta una nota delle `giro[i]` accesa a caso (sempre lo stesso caso), a volte con la sua compagna subito dopo."""
    rng, voci, prima = caso('fiammelle ' + nome), [], None
    for k, accordo in enumerate(giro):
        note = [altezza(x) for x in accordo.split()]
        n = quante if isinstance(quante, int) else quante[k % len(quante)]
        for p in sorted(rng.choice(int(tempo / passo), n, replace=False)):
            prima = int(rng.choice([x for x in note if x != prima] or note))
            f = forza * rng.uniform(.55, 1.0)
            voci.append(Voce(k * tempo + p * passo, [prima], dura, f))
            if rng.random() < .3 and k * tempo + (p + 1) * passo < len(giro) * tempo:
                voci.append(Voce(k * tempo + (p + 1) * passo, [int(rng.choice([x for x in note if x != prima] or note))], dura, f * .55))
    return voci


# ------------------------------------------------------------------ la Selva dei Mille Steli
# la melodia della Selva, di giorno e di notte: ogni volta che il motivo scivola (fa~mi) l'armonia cambia scala
SELVA_TEMA = ("%60 la4 re5:2/a fa5~mi5:3 | %54 re5:2 si4:2 la4:2 | %58 si4 re5:2 mi5:3 | %52 re5:4 ' - - | %62 la4 re5:2/a fa5~mi5:3 | %60 sol5:2 mi5:2 re5:2 | "
              "%64 mi5 sol5:2 la5:3/a | %58 sol5:2 mi5:3 ' - | %70 do6 la5:2 sol5:3 | %62 fa5:2 sol5:2 la5:2 | %60 sol5 fa5:2 re5:3 | %54 do5:2 re5:3 ' - | "
              "%64 la4 re5:2/a sol5:3 | %70 la5:2 sol5:2 mi5:2 | %66 re5 fa5:2 sol5:3 | %60 fa5~mi5:5/m -")


def selva_giorno():
    """Di giorno nella Selva: legni che s'incastrano fra sinistra e destra (3+3 e 2+2+2 a battute alterne), quattro canne che si passano
    il motivo, le scimmie che lo rifanno sbagliato, e in fondo al bosco qualcosa di grosso che respira."""
    b = Brano('selva_giorno', 'Mille steli', 86, tempo=6, respiro=[(1, 218), (5, 250), (9, 262), (42, 262), (44, 206), (47, 212), (58, 236), (61, 264), (76, 262), (82, 236), (86, 176)],
              sala=BOSCO, aria=2.0, coda=3.2)
    canna1 = b.parte('canna_lontana', 'flauto_di_pan', livello=-24.5, lato=-0.75, spazio=-5)
    canna2 = b.parte('canna_destra', 'ocarina', livello=-25, lato=0.70, spazio=-6, eq=[('ripiano_alto', 3000, .7, -3)])
    canna3 = b.parte('canna_sinistra', 'flauto_dolce', livello=-24.5, lato=-0.35, spazio=-7)
    flauto = b.parte('flauto', 'flauto', livello=-19.5, lato=0.12, spazio=-10)
    violini = b.parte('violini', 'archi_canto', livello=-21, lato=-0.25, largo=0.8, spazio=-10)
    tubi = b.parte('tubi', 'tubi', livello=-23.5, lato=-0.60, spazio=-12, curva=[(1, 2), (10, 1), (15, 0), (30, -1), (44, -5), (60, -2), (61, 1), (76, 0), (86, -4)])
    marimba = b.parte('marimba', 'marimba', livello=-24.5, lato=0.60, largo=0.6, spazio=-12, curva=[(1, 2), (10, 1), (15, 0), (30, -1), (60, -2), (61, 1), (76, 0), (86, -4)])
    kalimba = b.parte('kalimba', 'kalimba', livello=-30, lato=0.25, largo=0.8, spazio=-7)
    clarinetto = b.parte('clarinetto', 'clarinetto', livello=-24, lato=0.42, spazio=-10)
    fagotto = b.parte('fagotto', 'fagotto', livello=-25, lato=-0.40, spazio=-10)
    xilofono = b.parte('xilofono', 'xilofono', livello=-31, lato=0.55, spazio=-10)
    pizzichi = b.parte('pizzichi', 'secondi_pizzicati', livello=-29, lato=-0.2, spazio=-9)
    violoncello = b.parte('violoncello', 'violoncello', livello=-21.5, lato=-0.12, spazio=-9, eq=[('campana', 230, .8, -2)])
    corni = b.parte('corni', 'corni', livello=-24.5, lato=0.20, spazio=-6)
    viole = b.parte('viole', 'viole', livello=-29.5, lato=0.15, spazio=-7)
    tremolo = b.parte('tremolo', 'violini_tremolo', livello=-33, lato=-0.3, spazio=-5)
    celli = b.parte('celli', 'celli_pizzicati', livello=-25.5, lato=0.10, largo=0.7, spazio=-11)
    bassi = b.parte('bassi', 'bassi_pizzicati', livello=-24.5, lato=0.05, largo=0.5, spazio=-13)
    fondo = b.parte('fondo', 'bassi', livello=-27.5, spazio=-10)
    arpa = b.parte('arpa', 'arpa', livello=-29, lato=0.3, spazio=-7)
    legnetti = b.parte('legnetti', 'legnetti', livello=-31, lato=-0.62, spazio=-10)
    blocchi = b.parte('legnetti_acuti', 'legnetti', livello=-32, lato=0.66, spazio=-10)
    tamburone = b.parte('tamburone', 'tamburone', livello=-25, spazio=-8)
    taiko = b.parte('taiko', 'taiko', livello=-26, lato=-0.1, largo=0.7, spazio=-8)
    sonagli = b.parte('sonagli', 'percussioni', livello=-37, lato=0.4, spazio=-9)
    piatti = b.parte('piatti', 'percussioni', livello=-37, lato=-0.3, spazio=-6)

    # 1-6 · il vento trova una canna, poi un'altra: il motivo dei Regni, una nota per ciascuna, da quattro posti diversi
    canna1.scrivi(1, "%42 la4:5 - | - - - - - - | - - - - la4:2 | -:6 | - - %36 re5 do5:3 | la4:3 -:3")
    canna2.scrivi(1, "-:2 %44 re5:4 | - - - - - - | -:6 | re5:2 -:4 | -:3 %36 sol4:3 | -:3 %34 do5 la4:2")
    canna3.scrivi(1, "-:6 | %46 fa5:2 -:4 | -:6 | -:2 %46 fa5:2 -:2 | -:6 | %36 re4 fa4 sol4 -:3")
    flauto.scrivi(1, "-:6 | -:2 %50 fa5~mi5:4 | -:6 | -:4 %52 fa5~mi5:2 | mi5:3 -:3 | -:6")
    blocchi.scrivi(1, ritmo('...... .....2 ...... 3..... .....2 ..3.2.', 93, passo=1))
    legnetti.scrivi(1, ritmo('...... ...2.. ....3. ...... ..2... 4..3.2', 45, passo=1))
    viole.scrivi(2, "%30>42 re4+la4:18 | %40 re4+sol4:12", forza=.35)
    arpa.scrivi(6, "%30>52 re4:.5 fa4:.5 sol4:.5 la4:.5 do5:.5 re5:.5 fa5:.5 sol5:.5 la5:.5 do6:.5 re6:.5 fa6:.5")

    # 7-14 · i legni s'incastrano: a sinistra chi segna il passo, a destra chi riempie i buchi
    REm, SOLre, LAm, SOLsi = 're4 sol4 la4 do5 re5', 're4 sol4 si4 re5 mi5', 'mi4 sol4 la4 do5 mi5', 're4 sol4 si4 re5 sol5'
    PASSO, PASSO2, PASSO3 = '0 . . 3 . . 2 . 4 . 1 .', '0 . . 2 . . 4 . 3 . 1 .', '0 . 1 3 . . 2 . 4 3 1 .'
    BUCHI, BUCHI2, BUCHI3 = '. 1 2 . 4 1 . 3 . 2 . 0', '. 2 1 . 3 4 . 1 . 2 . 3', '. 2 4 . 1 2 . 4 . 1 2 3'
    ACC = [1, .62, .7, .92, .6, .7, .95, .62, .85, .62, .85, .66]
    tubi.scrivi(7, arpeggio([REm, SOLre, REm, LAm], PASSO, 1, .60, ACC))
    marimba.scrivi(7, arpeggio([REm, SOLre], '. . . . 4 1 . . . 2 . .', 1, .44, ACC)).scrivi(11, arpeggio([REm, LAm], BUCHI, 1, .50, ACC))
    canna1.scrivi(7, "-:6 | -:6 | -:6 | %40 si4:2 re5:2 mi5:2 | re5:3 -:3 | -:6 | -:6 | -:6")
    canna2.scrivi(7, "-:6 | %40 fa5:2 re5:2 do5:2 | -:6 | -:6 | -:6 | -:2 %42 fa5 mi5 re5 do5 | -:6 | -:6")
    canna3.scrivi(13, "%44 mi5 sol5 la5 sol5:3 | %40>50 mi5:2 re5:2 do5:2")
    kalimba.scrivi(13, "-:3 %50 la5 sol5 mi5 | re5 mi5 sol5 la5 do6 mi6")

    # 15-30 · la melodia: ogni volta che il motivo scivola (fa~mi) l'armonia passa dalla scala scura a quella verde
    flauto.scrivi(15, SELVA_TEMA)
    b.canta(('flauto', 15, 30))
    DO, FA, SIb, RE5 = 'do4 mi4 sol4 re5 mi5', 'do4 fa4 la4 do5 fa5', 're4 fa4 sib4 re5 fa5', 're4 la4 re5 mi5 la5'
    GIRO = [f'{REm} / {SOLre}', f'{SOLsi} / {RE5}', f'{REm} / {DO}', f'{LAm} / {LAm}', f'{FA} / {REm}', f'{SIb} / {DO}', f'{RE5} / {DO}', f'{SIb} / {LAm}']
    tubi.scrivi(15, arpeggio(GIRO[:3], PASSO, 1, .56, ACC)).scrivi(21, arpeggio(GIRO[3:4], PASSO3, 1, .60, ACC)).scrivi(23, arpeggio(GIRO[4:7], PASSO2, 1, .58, ACC)).scrivi(29, arpeggio(GIRO[7:], PASSO3, 1, .62, ACC))
    marimba.scrivi(15, arpeggio(GIRO[:2], BUCHI, 1, .46, ACC)).scrivi(19, arpeggio(GIRO[2:4], BUCHI2, 1, .48, ACC)).scrivi(23, arpeggio(GIRO[4:6], BUCHI3, 1, .50, ACC)).scrivi(27, arpeggio(GIRO[6:], BUCHI2, 1, .50, ACC))
    BASSO = ("%56 re2:3 la2:3 | sol2:2 re3:2 si2:2 | si2:3 sol2:3 | re2:4 la2:2 | re2:3 la2:3 | do3:2 sol2:2 mi2:2 | la2:3 mi2:3 | la2:2 mi2:2 sol2:2 | "
             "fa2:3 do3:3 | re2:2 la2:2 re3:2 | sib2:3 fa2:3 | do3:2 sol2:2 do3:2 | re2:3 la2:3 | do3:2 sol2:2 mi2:2 | sib2:3 fa2:3 | la2:2 mi2:2 la2:2")
    bassi.scrivi(11, "%50 re2:3 la2:3 | re3:2 la2:2 re2:2 | la2:3 mi2:3 | la2:2 mi2:2 sol2:2").scrivi(15, BASSO)
    viole.scrivi(15, "%40 la3+re4:6 | si3+re4:6 | re4+sol4:6 | la3+re4:6 | la3+re4:6 | sol3+mi4:6 | do4+mi4:12 | %48 do4+fa4:6 | la3+fa4:6 | sib3+re4:6 | sol3+re4:6 | %44 la3+re4:6 | sol3+mi4:6 | fa3+re4:6 | sol3+do4:6")
    canna2.scrivi(18, "-:4 %40 la5 sol5 | -:6 | -:6 | -:6 | -:4 %42 sol5 la5 | -:6 | -:6 | -:6 | -:3 %44 sol5 la5 do6")
    canna1.scrivi(26, "-:3 %40 fa5 sol5 la5")
    kalimba.scrivi(23, arpeggio(['fa5 la5 do6 fa6 / re5 la5 do6 re6', 'sib4 re5 fa5 sib5 / do5 mi5 sol5 do6'], '. 2 . 1 . 3 . 2 . 3 . 1', 1, .42))
    TOC, TAC = '7..4..5.4.4.', '..3.2..3.2.3'
    legnetti.scrivi(9, ritmo(TOC, 45, passo=1, forza=.62, volte=3)).scrivi(15, ritmo(TOC, 45, passo=1, forza=.75, volte=7)).scrivi(29, ritmo('7..4..5.4455', 45, passo=1, forza=.8))
    blocchi.scrivi(11, ritmo(TAC, 93, passo=1, forza=.6, volte=2)).scrivi(15, ritmo(TAC + '..3.2..3.43.', 93, passo=1, forza=.75, volte=4))
    sonagli.scrivi(19, ritmo('..3..3 .3.3.3', 70, passo=1, forza=.6, volte=6))
    taiko.scrivi(15, ritmo('5..... ......', 're3', passo=1, forza=.5, volte=4)).scrivi(23, ritmo('6..... ..3.3.', 're3', passo=1, forza=.6, volte=4))

    # 31-42 · le scimmie urlatrici: rifanno il verso al flauto, mezzo tono più su, poi gli rubano la melodia e scappano
    flauto.scrivi(31, "%62 la4 re5:2 fa5~mi5:3 | -:6 | %60 re5:2 si4:2 la4:2/s | -:6 | %66 la4 re5 mi5 -:3 | %68 la5 sol5 mi5 -:3")
    clarinetto.scrivi(32, "%64 sib4/s mib5/s - solb5/s fa5/s - | -:6 | %66 mib5/s do5/s sib4/s - mib5/s - | -:3 %68 sib4/s mib5/s fa5/s | -:3 %72 sib5/s lab5/s fa5/s | "
                          "%74 solb5:.5/s fa5:.5/s mib5:.5/s reb5:.5/s sib4:.5/s lab4:.5/s sib4/s - - | -:3 %76 lab4:.5/s sib4:.5/s reb5:.5/s mib5:.5/s fa5:.5/s lab5:.5/s | sib5:2/a - - - -")
    xilofono.scrivi(32, "%60 sib4 mib5 - solb5 fa5 - | -:6 | mib5 do5 sib4 - mib5 - | -:3 sib4 mib5 fa5 | -:3 sib5 lab5 fa5 | -:6 | -:6 | %80 sib5 lab5 fa5 mib5 reb5 sib4 | %70 lab4 - sib4 - lab4 -")
    fagotto.scrivi(34, "-:3 %62 mib3/s do3/s sib2/s | -:6 | -:6 | -:3 %70 mib4:.5/s reb4:.5/s sib3:.5/s lab3:.5/s solb3:.5/s mib3:.5/s | %72 fa3/s - reb3/s - sib2/s - | %76 mib3:.5/s fa3:.5/s lab3:.5/s sib3:.5/s reb4:.5/s mib4:.5/s fa4/s - - | %60 mib3/s - sib2/s - lab2/s -")
    canna2.scrivi(37, "-:6 | -:6 | -:3 %60 sib5:.5 lab5:.5 fa5:.5 mib5:.5 reb5 | -:6")
    pizzichi.scrivi(31, "%56 re4+la4 - - do4+fa4 - - | sib3+mib4 - fa4 - sib3 - | re4+sol4 - - si3+re4 - - | mib4 - sib3 - fa4 - | re4+la4 - - sib3+mib4 - - | mi4+la4 - - do4+fa4 - - | "
                        "%64>78 mib4 solb4 sib4 mib4 solb4 sib4 | fa4 lab4 reb5 fa4 lab4 reb5 | %84 sib4+mib5 - lab4+reb5 - solb4+sib4 - | %56 fa4 - mib4 - reb4 -")
    bassi.scrivi(31, "%60 re2:3 la2:3 | mib2:2 sib2:2 mib2:2 | sol2:3 re2:3 | mib2:2 sib2:2 fa2:2 | re2:3 mib2:3 | la2:3 sib2:3 | %68 mib2:2 sib2:2 mib3:2 | reb3:2 lab2:2 fa2:2 | %74 mib2:2 fa2:2 solb2:2 | %60 lab2:2 fa2:2 mib2:2")
    legnetti.scrivi(31, ritmo('6..4..' '......' '6..4..' '...5.4' '6..5..' '6..5..' '6.45.4' '6.45.4' '7.6.5.' '5.4.3.', 45, passo=1, forza=.85))
    blocchi.scrivi(31, ritmo('......' '66.55.' '......' '555.4.' '...566' '...677' '.5.5.5' '.5.5.5' '.6.5.4' '.4.3.2', 93, passo=1, forza=.9))
    # …e un ringhio: tutto il bosco tace di colpo
    tamburone.scrivi(41, ritmo('9.....', 're1', passo=1)).scrivi(41, ritmo('8.....', 'la1', passo=1))
    fondo.scrivi(41, "%80 re2+la2:7")
    corni.scrivi(41, "%62 re3+mib3:5/a")
    piatti.scrivi(41, ritmo('5', 57, passo=1))
    blocchi.scrivi(42, ritmo('....3.', 93, passo=1, forza=.6))

    # 43-60 · il cuore della selva: la tigre. Il motivo cammina adagio nel violoncello; intorno gocce, richiami, una pelle che pulsa
    violoncello.scrivi(43, "-:6 | %54 la2:3 re3:3 | re3:6 | %60 fa3:3 mi3:3/g | mi3:5 ' - | %62 re3:2 mi3 fa3:3 | %66 sol3:4 la3:2 | %70 sib3:3 la3:3/g | %62 la3:5 ' - | "
                           "%64 la3:3 re4:3 | re4:6 | %74 fa4:3 mi4:3/g | %70 do4:4 re4:2 | %66 sib3:3 sol3:3 | %70 la3:6 | %74>86 sib3:3 do4:3 | re4:3 mi4:3")
    b.canta(('violoncello', 44, 58))
    fondo.scrivi(44, "%46 re2:12 | re2:12 | sib1:12 | la1:12 | re2:12 | sib1:12 | sol1:6 | la1:6 | %56>74 sib1:6 | la1:6 | la1:6")
    tremolo.scrivi(43, "%30>44 la5:6 | la5+re6:12 | la5+mi6:12 | %40 sib5+re6:12 | la5+do#6:12 | la5+re6:12 | %44 sib5+re6:12 | sol5+re6:6 | la5+do#6:6 | %54>76 sib5+re6:6 | do#6+mi6:6 | do#6+mi6:6")
    kalimba.scrivi(43, "-:4 %46 la5 - | -:6 | - - re6 - - la5 | -:6 | -:3 mi6:3 | -:6 | - re6 - - - sib5 | -:6 | -:4 do#6 la5 | -:6 | - la5 re6 - - - | -:3 re6 - - | -:6 | sib5 - re6 - sol6 -", forza=.45)
    canna1.scrivi(47, "%34 -:3 re5 fa5~mi5:2 | -:6 | -:6 | -:6 | -:2 %36 la4 re5:3 | fa5:2 -:4")
    canna3.scrivi(56, "%38 -:4 sib4 re5 | mi5:3 -:3")
    tamburone.scrivi(44, ritmo('5..... 3.....', 're1', passo=1, forza=.8, volte=5)).scrivi(54, ritmo('6....4 4..3..', 're1', passo=1, forza=.9, volte=2)).scrivi(58, ritmo('7..5.. 7..5.. 7.5.6.', 're1', passo=1))
    taiko.scrivi(56, ritmo('3..3.. 3.33.. 4.444. 5.5566 6.6778', 're3', passo=1, forza=.8))
    corni.scrivi(48, "%36>48 sib2+fa3:12 | la2+mi3:11 - | -:6 | -:6 | %44 sib2+fa3:12 | sol2+re3:6 | la2+mi3:6 | %56>78 sib2+re3+fa3:6 | la2+do#3+mi3:12")
    LAg, SIb3, SOLm = 'la3 mi4 la4 do#5', 'sib3 fa4 sib4 re5', 'sol3 re4 sol4 sib4'
    tubi.scrivi(50, arpeggio([LAg, 're4 la4 re5 la5', SIb3], '0 . . 2 . . 1 . 3 . 2 .', 1, .34)).scrivi(56, arpeggio([f'{SOLm} / {LAg}', f'{SIb3} / {LAg}'], '0 . 1 2 . 1 3 . 2 3 1 2', 1, .50, ACC))
    marimba.scrivi(56, arpeggio([f'{SOLm} / {LAg}', f'{SIb3} / {LAg}'], '. 2 . . 3 . . 1 . . 2 .', 1, .52, ACC)).scrivi(60, arpeggio([f'{LAg} / {LAg}'], '0 1 2 3 1 2', .5, .62)[:12])
    arpa.scrivi(60, "%44>74 la3:.5 do#4:.5 mi4:.5 la4:.5 do#5:.5 mi5:.5 la5:.5 do#6:.5 mi6:.5 la6:.5 -")

    # 61-76 · la melodia torna alla luce: archi e flauto insieme, i corni la guardano dal basso
    META = SELVA_TEMA.index('%70 do6')
    violini.scrivi(61, SELVA_TEMA[:META], quanto=1.12)
    violini.scrivi(69, "%74 do6 la5:2 do6:3/a | %70 re6:2 do6:2 la5:2 | %74 sib5 re6:2 fa6:3/a | mi6:2 re6:2 do6:2 | %88 la5 re6:2/a fa6~mi6:3/a | %78 re6:2 do6:2 sol5:2 | %80 sib5 re6:2 do6:3 | %70 la5 sol5 mi5:4")
    flauto.scrivi(61, SELVA_TEMA, quanto=1.08)
    corni.scrivi(61, "%58 la3:3 re4:3 | si3:6 | re4:3 si3:3 | la3:5 - | %62 la3:3 re4:3 | mi4:6 | do4:3 mi4:3 | re4:2 do4:4 | %70 do4:3 fa4:3 | re4:4 do4:2 | sib3:3 re4:3 | mi4:6 | %74 re4:3 la3:3 | do4:3 mi4:3 | %80 fa4:3 re4:3 | do4:2 mi4:4")
    b.canta(('violini', 61, 76))
    tubi.scrivi(61, arpeggio(GIRO[:3], PASSO3, 1, .62, ACC)).scrivi(67, arpeggio(GIRO[3:6], PASSO, 1, .66, ACC)).scrivi(73, arpeggio(GIRO[6:], PASSO3, 1, .72, ACC))
    marimba.scrivi(61, arpeggio(GIRO[:4], BUCHI3, 1, .54, ACC)).scrivi(69, arpeggio(GIRO[4:], BUCHI, 1, .60, ACC))
    kalimba.scrivi(61, arpeggio(['re5 la5 do6 re6 / si4 re5 sol5 si5', 'si4 re5 sol5 si5 / re5 la5 re6 la6', 're5 sol5 la5 re6 / do5 mi5 sol5 do6', 'do5 mi5 la5 do6 / mi5 sol5 do6 mi6',
                                 'fa5 la5 do6 fa6 / re5 la5 do6 re6', 'sib4 re5 fa5 sib5 / do5 mi5 sol5 do6', 're5 la5 re6 mi6 / do5 mi5 sol5 do6', 'sib4 re5 fa5 sib5 / la4 mi5 sol5 do6'], '. 2 . 1 . 3 . 2 . 3 . 1', 1, .46))
    bassi.scrivi(61, BASSO, quanto=1.2)
    celli.scrivi(61, BASSO, quanto=1.0)
    viole.scrivi(61, "%52 la3+re4:6 | si3+re4:6 | re4+sol4:6 | la3+re4:6 | la3+re4:6 | sol3+mi4:6 | do4+mi4:12 | %58 do4+fa4:6 | la3+fa4:6 | sib3+re4:6 | sol3+re4:6 | %60 la3+re4:6 | sol3+mi4:6 | %66 fa3+re4:6 | sol3+do4:6")
    legnetti.scrivi(61, ritmo(TOC, 45, passo=1, forza=.9, volte=7)).scrivi(75, ritmo('7..5..6.5566', 45, passo=1, forza=.95))
    blocchi.scrivi(61, ritmo(TAC + '..3.2..3.43.', 93, passo=1, forza=.9, volte=4))
    sonagli.scrivi(61, ritmo('..4..4 .4.4.4', 70, passo=1, forza=.75, volte=8))
    taiko.scrivi(61, ritmo('8..... ..4.4.' '7..... ..4.44', 're3', passo=1, forza=.72, volte=3)).scrivi(73, ritmo('8..4.. ..5.5.' '8..5.. 6.6677', 're3', passo=1, forza=.8))
    tamburone.scrivi(61, ritmo('8..... ......', 're1', passo=1, forza=.85, volte=8))
    piatti.scrivi(60, ritmo('.....4', 57, passo=1, forza=.6)).scrivi(61, ritmo('6', 57, passo=1)).scrivi(75, ritmo('5', 57, passo=1))
    arpa.scrivi(72, "-:3 %54>70 do5:.5 re5:.5 mi5:.5 sol5:.5 do6:.5 mi6:.5")

    # 77-86 · i legni escono uno alla volta, le canne si restituiscono il motivo; l'ultima nota resta al vento
    tubi.scrivi(77, arpeggio([REm, SOLre], PASSO, 1, .50, ACC)).scrivi(81, arpeggio([REm], '0 . . 3 . . 2 . . . . .', 1, .40, lascia=True))
    marimba.scrivi(77, arpeggio([REm, SOLre], '. . . . 4 1 . . . 2 . .', 1, .42, ACC))
    kalimba.scrivi(79, "%40 -:3 re6 si5 sol5 | -:4 mi5 re5 | -:6 | - la5 - - re6 - | -:6 | -:6 | -:2 mi6:4")
    bassi.scrivi(77, "%50 re2:3 la2:3 | re3:2 la2:2 re2:2 | sol2:3 re2:3 | si2:2 sol2:2 re2:2 | re2:6 | -:6 | -:6 | -:6 | %42 re2:6")
    legnetti.scrivi(77, ritmo(TOC, 45, passo=1, forza=.55, volte=2)).scrivi(81, ritmo('4..... ....2.', 45, passo=1, forza=.6))
    blocchi.scrivi(79, ritmo('..3... .3.... ...... .....2 ...... ..2...', 93, passo=1, forza=.6))
    canna3.scrivi(78, "-:2 %44 fa5:2 re5:2 | -:6 | -:6 | -:6 | -:6 | %40 fa5:2 -:4")
    canna1.scrivi(80, "-:2 %42 si4:2 re5:2 | -:6 | %42 la4:4 -:2")
    canna2.scrivi(82, "-:3 %42 re5:3")
    flauto.scrivi(77, "-:6 | -:6 | -:6 | -:6 | -:6 | -:6 | -:2 %46 fa5~mi5:4 | mi5:6 | %38 mi5:5 -", forza=.45)
    viole.scrivi(77, "%40 la3+re4:12 | si3+re4:12 | %36 la3+re4:12 | la3+mi4:12 | %32 sol3+re4:12", forza=.36)
    fondo.scrivi(81, "%36 re2+la2:12 | re2+la2:12 | re2:11 -")
    tremolo.scrivi(83, "%26 la5+re6:12 | re6+mi6:11 -")
    return b


# ------------------------------------------------------------------ la Selva, di notte
def selva_notte():
    """Di notte la stessa melodia, una quarta sotto: prima in una canna sola, poi in un clarinetto basso. L'acqua riempie un bambù finché si
    rovescia e batte: quel colpo è l'orologio del bosco, e a ogni colpo cambia qualcosa. La tigre c'è ancora, ma passa e basta."""
    b = Brano('selva_notte', 'Mille steli, al buio', 37, tempo=6, respiro=[(1, 108), (6, 120), (14, 128), (21, 124), (23, 106), (28, 110), (30, 122), (34, 114), (37, 80)],
              sala=dict(t60=((125, 2.4), (500, 2.7), (2000, 2.4), (8000, 1.1)), durata=4.4, anticipo=0.024, cresce=0.026, taglio=210.0), lufs=-21.5, aria=2.0, coda=4.0)
    canna = b.parte('canna', 'shakuhachi', livello=-20.5, lato=-0.12, spazio=-6)
    clarinetto = b.parte('clarinetto', 'clarinetto', livello=-21, lato=0.18, spazio=-7)
    violoncello = b.parte('violoncello', 'violoncello', livello=-22, lato=-0.20, spazio=-7)
    civetta = b.parte('civetta', 'ocarina', livello=-27, lato=0.75, spazio=-1, eq=[('ripiano_alto', 2500, .7, -5)])
    bambu = b.parte('bambu', 'tubi', livello=-24.5, lato=-0.58, spazio=-5)
    arpa = b.parte('arpa', 'arpa', livello=-22.5, lato=0.20, spazio=-8)
    kalimba = b.parte('kalimba', 'kalimba', livello=-28.5, lato=0.50, largo=0.8, spazio=-6)
    celesta = b.parte('celesta', 'celesta', livello=-31.5, lato=-0.45, spazio=-5)
    vetro = b.parte('vetro', 'vetro', livello=-33, lato=-0.35, spazio=-3)
    viole = b.parte('viole', 'viole', livello=-28.5, lato=0.22, spazio=-7)
    celli = b.parte('celli', 'celli_pizzicati', livello=-26, lato=0.10, largo=0.6, spazio=-9)
    fondo = b.parte('fondo', 'bassi', livello=-27.5, spazio=-9)
    tremolo = b.parte('tremolo', 'violini_tremolo', livello=-29.5, lato=-0.30, spazio=-5)
    voci = b.parte('voci', 'voci', livello=-30.5, largo=1.2, spazio=-4)
    rane1 = b.parte('rane', 'legnetti', livello=-35, lato=-0.70, spazio=-7)
    rane2 = b.parte('rane_lontane', 'legnetti', livello=-37, lato=0.68, spazio=-4)
    cuore = b.parte('cuore', 'tamburone', livello=-28, spazio=-9)

    def colpo(battuta, nota='mi3', forza=1.0):
        """Il bambù pieno d'acqua che si rovescia: un colpo, il rimbalzo, il rimbalzo del rimbalzo."""
        n = altezza(nota)
        bambu.scrivi(battuta, [Voce(0, [n], 1, .85 * forza), Voce(.62, [n], 1, .34 * forza), Voce(.98, [n], 1, .17 * forza)])

    META = SELVA_TEMA.index('%70 do6')
    # 1-5 · il primo colpo. Le rane si rispondono da una sponda all'altra, e lontano c'è una civetta che sa due note del motivo
    colpo(1); colpo(5, 'la3', .8)
    fondo.scrivi(1, "%40 la1+mi2:18 | %44 la1+mi2:12", forza=.42)
    viole.scrivi(2, "%26>40 mi3+la3:12 | %40 mi3+la3:12")
    rane1.scrivi(1, ritmo('...... 3.3... ...... 4.4..3 .3....', 72, passo=1, forza=.8)).scrivi(6, ritmo('...... 3.3... ...... ......', 72, passo=1, forza=.6, volte=2))
    rane2.scrivi(1, ritmo('...... ...3.3 ...... ....2. 2.....', 84, passo=1, forza=.8)).scrivi(6, ritmo('...... ...... ...3.3 ......', 84, passo=1, forza=.6, volte=2))
    civetta.scrivi(2, "-:4 %40 do5~si4:2 | -:6 | -:2 %46 do5:.5 -:.5 do5~si4:2.5 -:.5")
    kalimba.scrivi(3, "%44 - la5 - mi6 - - | - - re6 - si5 - | %50 la4:.5 re5:.5 mi5:.5 sol5:.5 la5:.5 si5:.5 re6:.5 mi6:.5 -:2")
    vetro.scrivi(4, "%40 mi6:6")
    # 6-13 · la canna canta la prima metà
    canna.scrivi(6, alza(SELVA_TEMA[:META], -5, 6))
    b.canta(('canna', 6, 13))
    CORDE = ['la2 mi3 la3 re4 mi4', 'la2 re3 la3 re4 fa#4', 'fa#2 re3 la3 re4 fa#4', 'la2 mi3 la3 si3 mi4', 'la2 mi3 la3 re4 mi4', 'sol2 re3 sol3 si3 re4', 'mi2 si2 mi3 sol3 si3', 'mi2 si2 sol3 re4 mi4',
             'do3 sol3 do4 mi4 sol4', 'la2 mi3 la3 do4 mi4', 'fa2 do3 la3 do4 fa4', 'sol2 re3 sol3 si3 re4', 'la2 mi3 la3 si3 mi4', 'sol2 re3 si3 re4 sol4', 'fa2 do3 la3 do4 sol4', 'mi2 si2 mi3 la3 si3']
    LUMI = ['la5 mi6 re6', 'la5 re6 fa#6', 're6 la5', 'mi6 la5 si5', 'la5 re6 mi6', 'si5 re6 sol5', 'si5 mi6 sol5', 'si5 re6 mi6', 'sol5 mi6 do6', 'mi6 la5 do6', 'la5 do6', 'si5 re6', 'mi6 la5', 're6 sol5 si5', 'la5 do6', 'si5 mi6']
    PASSO = ('0 . 2 3 . 4', '0 . 3 2 4 .', '0 2 . 4 . 3', '0 . 2 . 3 1')
    OMBRE = [1, .6, .72, .8, .62, .74]

    def notte(battuta, da, quante, forza=.44, corde=.38, gravi=.44):
        """Arpa, pizzicati e archi sotto le battute `da`… della melodia."""
        for i in range(quante):
            corda = CORDE[da + i].split()
            arpa.scrivi(battuta + i, arpeggio([CORDE[da + i]], PASSO[i % 4], 1, forza, OMBRE))
            celli.scrivi(battuta + i, f'%{int(gravi * 100)} {corda[0]}:3 {corda[1]}:3' if i % 2 else f'%{int(gravi * 100)} {corda[0]}:6')
    notte(6, 0, 8)
    MEZZO = "%{0} mi3+la3:6 | fa#3+la3:6 | la3+re4:6 | mi3+la3:6 | mi3+la3:6 | re3+si3:6 | sol3+si3:12"
    MEZZO2 = "%{0} sol3+do4:6 | mi3+do4:6 | fa3+la3:6 | re3+sol3:6 | mi3+la3:6 | re3+si3:6 | la3+do4:6 | mi3+si3:6"
    BASSI = "%{0} la1:6 | la1:6 | fa#1:6 | la1:6 | la1:6 | sol1:6 | mi1:12"
    viole.scrivi(6, MEZZO.format(34))
    fondo.scrivi(6, BASSI.format(40))
    kalimba.scrivi(6, fiammelle('selva di notte uno', LUMI[:8], (1, 0, 2, 1), 1, .46, 6, 2))
    celesta.scrivi(9, "-:3 %40 mi6 si5 la5 | -:6 | -:6 | -:6 | -:3 si5 re6 mi6")
    civetta.scrivi(13, "-:2 %38 do5~si4:2.5 -:1.5")
    colpo(13, 'mi3', .75)
    # 14-21 · il clarinetto, basso e vicino, dice la seconda; la canna gli lascia in alto qualche nota lunga
    clarinetto.scrivi(14, alza(SELVA_TEMA[META:], -5, 6), quanto=1.05)
    b.canta(('clarinetto', 14, 21))
    notte(14, 8, 8, .50, .44, .50)
    viole.scrivi(14, MEZZO2.format(40))
    fondo.scrivi(14, "%46 do2:6 | la1:6 | fa1:6 | sol1:6 | la1:6 | sol1:6 | fa1:6 | mi1:6")
    canna.scrivi(15, "-:6 | %40 la5:4 -:2 | si5:5 - | -:6 | %44 re6:3 si5:2 - | la5:5 - | %36 si5:4 -:2", quanto=.8)
    kalimba.scrivi(14, fiammelle('selva di notte due', LUMI[8:], (2, 1, 2, 3), 1, .52, 6, 2))
    voci.scrivi(18, "%34 mi4+la4:6 | re4+sol4:6 | fa4+la4:6 | mi4+si4:6")
    vetro.scrivi(16, "-:3 %42 la5:3 | -:6 | mi6:6 | -:6 | -:3 do6:3")
    cuore.scrivi(14, ritmo('5..... ......', 'la1', passo=1, forza=.7, volte=4))
    # 22-28 · un colpo, e tutto tace: qualcosa passa fra i tronchi. Le rane aspettano
    colpo(22, 'mi3', 1.1)
    fondo.scrivi(22, "%36 mi1:6 | %48 la1:12 | la1:12 | fa1:6 | mi1:6")
    tremolo.scrivi(22, "%24>42 mi6:12 | %42 la5+mi6:12 | si5+mi6:6 | %46 la5+do6:6 | %40>24 sol#5+mi6:6")
    violoncello.scrivi(23, "%58 mi2:3 la2:3 | la2:6 | %66 do3:3 si2:3/g | si2:5 ' - | %68 fa3:3 mi3:3/g | %56 mi3:5 ' -")
    b.canta(('violoncello', 23, 28))
    cuore.scrivi(23, ritmo('6...4. ......', 'mi1', passo=1, forza=.9, volte=3))
    arpa.scrivi(24, "-:3 %34 la3 mi4 si4 | -:6 | -:3 mi3 si3 fa#4 | -:6 | -:2 %40 mi3 si3 mi4 sol#4")
    kalimba.scrivi(23, "-:6 | -:5 %36 mi6 | -:6 | - - si5 - - - | -:6 | -:4 %40 mi6 si5")
    # 29-37 · passata. Le rane ricominciano, la canna e il clarinetto finiscono insieme quello che era cominciato
    colpo(29, 'la3', .9)
    fondo.scrivi(29, "%42 la1:6 | la1:6 | sol1:6 | mi1:12 | fa1:6 | mi1:6 | la1+mi2:12")
    viole.scrivi(29, "%36 mi3+la3:6 | mi3+la3:6 | re3+si3:6 | sol3+si3:12 | la3+do4:6 | mi3+si3:6 | mi3+la3:11 -")
    arpa.scrivi(29, arpeggio(['la2 mi3 la3 re4 mi4'], '0 1 2 3 4 3', 1, .40, OMBRE))
    notte(30, 4, 4, .48, .4, .48)
    notte(34, 14, 2, .44, .4, .44)
    canna.scrivi(30, "%62 mi4 la4:2/a do5~si4:3 | %58 re5:2 si4:2 la4:2 | %62 si4 re5:2 mi5:3/a | %54 re5:2 si4:3 ' - | %56 la4 do5:2 re5:3 | %50 do5~si4:5/m -")
    clarinetto.scrivi(30, "%46 do4 mi4:2 mi4:3 | si3:2 sol3:2 re4:2 | sol3 si3:2 si3:3 | si3:2 mi4:3 - | %44 fa4:3 la3:3 | sol3:5 -", quanto=.9)
    b.canta(('canna', 30, 35))
    voci.scrivi(32, "%30 si3+mi4:12 | do4+fa4:6 | si3+mi4:6 | la3+mi4:10 -:2")
    kalimba.scrivi(29, fiammelle('selva di notte tre', ['la5 mi6'] + LUMI[4:8] + LUMI[14:], (1, 2, 1), 1, .46, 6, 2))
    rane1.scrivi(29, ritmo('...... 4.4... ...... 3.3..3 .3.... ...... 3.3...', 72, passo=1, forza=.8))
    rane2.scrivi(29, ritmo('...... ...3.3 ...... ...... 2.2... ...... ......', 84, passo=1, forza=.8))
    civetta.scrivi(35, "-:6 | -:2 %42 do5:.5 -:.5 do5~si4:2.5 -:.5")
    arpa.scrivi(36, "%40 la2 mi3 la3 re4 mi4 la4 | %30 la2+mi3:6/r")
    vetro.scrivi(36, "-:3 %40 mi6:3 | -:6")
    colpo(37, 'mi3', .8)
    return b


# ------------------------------------------------------------------ la Distesa dei Venti Rossi
def distesa_giorno():
    """Di giorno nel deserto, in cinque: due passi che affondano e tre che trascinano. Il caldo ha storto il motivo (la terza alzata, il
    secondo grado abbassato). In mezzo un miraggio: tutto si ferma, il motivo torna diritto e dolce… poi una nota cede. E arrivano i predoni."""
    b = Brano('distesa_giorno', 'Il vento cancella i passi', 45, tempo=5, respiro=[(1, 78), (4, 80), (5, 97), (14, 99), (22, 97), (23, 86), (29, 84), (30, 80), (31, 120), (39, 126), (40, 120), (41, 92), (45, 70)],
              sala=dict(t60=((125, 2.2), (500, 2.3), (2000, 2.0), (8000, 0.9)), durata=4.2, anticipo=0.045, cresce=0.040, taglio=210.0), aria=1.5, coda=3.2,
              forma=[(1, 0), (22.9, 0), (23.5, -1.5), (30, -1.5), (31, 0), (36, 0), (38, -1.5), (40.95, -2.5), (41.05, 0), (46, 0)])
    ancia = b.parte('ancia', 'ancia', livello=-21, lato=-0.14, spazio=-8)
    viella = b.parte('viella', 'viella', livello=-21, lato=0.18, spazio=-9)
    flauto = b.parte('flauto', 'flauto', livello=-22, lato=-0.05, spazio=-5)
    violini = b.parte('violini', 'archi_canto', livello=-21.5, lato=-0.28, largo=0.8, spazio=-9)
    calore = b.parte('calore', 'violini_tremolo', livello=-34.5, lato=0.10, spazio=-5)
    secondi = b.parte('secondi', 'secondi_svelti', livello=-24, lato=-0.35, largo=0.7, spazio=-11)
    viole = b.parte('viole', 'viole', livello=-30, lato=0.25, spazio=-8)
    viole_svelte = b.parte('viole_svelte', 'viole_svelte', livello=-25, lato=0.30, largo=0.7, spazio=-11)
    celli = b.parte('celli', 'celli_svelti', livello=-22, lato=0.18, largo=0.7, spazio=-12)
    bassi = b.parte('bassi', 'bassi_svelti', livello=-22, spazio=-13)
    bordone = b.parte('bordone', 'celli', livello=-27.5, lato=0.05, spazio=-8, curva=[(1, 0), (5, -1), (23, -1), (41, 1), (46, 0)])
    fondo = b.parte('fondo', 'bassi', livello=-28, spazio=-10)
    pizzichi = b.parte('pizzichi', 'celli_pizzicati', livello=-23.5, lato=0.08, largo=0.6, spazio=-12)
    liuto = b.parte('liuto', 'liuto', livello=-26, lato=-0.48, spazio=-11)
    salterio = b.parte('salterio', 'salterio', livello=-27, lato=0.52, spazio=-7)
    arpa = b.parte('arpa', 'arpa', livello=-24, lato=0.22, spazio=-7)
    vetro = b.parte('vetro', 'vetro', livello=-34, lato=-0.4, spazio=-4)
    voci = b.parte('voci', 'voci', livello=-30.5, largo=1.2, spazio=-4)
    corni = b.parte('corni', 'corni', livello=-15.5, lato=0.22, spazio=-8)
    trombe = b.parte('trombe', 'trombe', livello=-18.5, lato=0.05, spazio=-7, eq=[('ripiano_alto', 3500, .7, -2.5)])
    tromboni = b.parte('tromboni', 'tromboni', livello=-22, lato=-0.2, spazio=-8)
    tamburone = b.parte('tamburone', 'tamburone', livello=-24, spazio=-9)
    mani = b.parte('mani', 'percussioni', livello=-26.5, lato=-0.22, spazio=-11)
    tamburello = b.parte('tamburello', 'percussioni', livello=-36, lato=0.42, spazio=-9)
    taiko = b.parte('taiko', 'taiko', livello=-20.5, lato=0.10, largo=0.8, spazio=-10)
    taiko_alto = b.parte('taiko_alto', 'tom', livello=-24, lato=0.45, spazio=-10)
    piatti = b.parte('piatti', 'percussioni', livello=-34, spazio=-6)

    # 1-4 · la canna chiama, da sola, sopra due note che tremano di caldo: il motivo, storto
    ancia.scrivi(1, "- %52 si4:4 | %62 mi5:2 sol#5~fa5:3/m | %54 fa5 mi5/m re5 do5:2 | %46 si4:4 ' -")
    bordone.scrivi(1, "%44 mi2+si2:10 | %50 mi2+si2:10")
    fondo.scrivi(1, "%44 mi1:10 | mi1:10")
    calore.scrivi(1, "%30>46 si5+mi6:10 | %44 do6+mi6:5 | %40 si5+mi6:5")
    salterio.scrivi(1, "%26>40 mi4:3/f fa4:2/f | mi4:3/f fa4:2/f | %50>28 mi6:.25 do6:.25 si5:.25 la5:.25 sol#5:.25 fa5:.25 mi5:.25 do5:.25 si4 -:2 | %42 mi4:5/f")
    tamburone.scrivi(1, ritmo('6....', 'mi1', passo=1)).scrivi(3, ritmo('5..4.', 'mi1', passo=1))
    # 5-22 · il passo della carovana
    MI5, LAm, REm, FA5, MI6 = ("mi2 si2:.5 mi3:.5 mi2 fa3:.5 mi3:.5 do3:.5 si2:.5", "la2 mi3:.5 la3:.5 la2 do4:.5 si3:.5 la3:.5 mi3:.5", "re2 la2:.5 re3:.5 re2 fa3:.5 mi3:.5 re3:.5 la2:.5",
                               "fa2 do3:.5 fa3:.5 fa2 la3:.5 sol#3:.5 fa3:.5 do3:.5", "mi2 si2:.5 mi3:.5 mi2:.5 mi2:.5 sol#3:.5 la3:.5 sol#3:.5 fa3:.5")
    PASSI = [MI5, MI6, MI5, LAm, REm, MI6, MI5, LAm, FA5, MI6, MI5, MI6, FA5, MI6, MI5, REm, LAm, MI5]
    for i, r in enumerate(PASSI):
        pizzichi.scrivi(5 + i, '%62 ' + r)
        liuto.scrivi(5 + i, '%50 ' + r, ottava=1 if i % 4 == 3 else 0, quanto=0.9 if i < 10 else 1.05)
    CORDE = {MI5: 'mi2+si2', MI6: 'mi2+si2', LAm: 'la2+mi3', REm: 're2+la2', FA5: 'fa2+do3'}
    BASSE = {MI5: 'mi1', MI6: 'mi1', LAm: 'la1', REm: 're2', FA5: 'fa1'}
    for i, r in enumerate(PASSI):
        bordone.scrivi(5 + i, f'%44 {CORDE[r]}:5')
        fondo.scrivi(5 + i, f'%44 {BASSE[r]}:5')
    viole.scrivi(7, "%38 si3+mi4:5 | do4+mi4:5 | la3+re4:5 | si3+mi4:5 | si3+mi4:5 | do4+mi4:5 | la3+do4:5 | si3+mi4:5 | %44 si3+mi4:5 | si3+mi4:5 | do4+fa4:5 | si3+mi4:5 | si3+mi4:5 | la3+fa4:5 | la3+mi4:5 | si3+mi4:5")
    for i in range(18):
        piu = 0.75 + 0.25 * min(i / 10.0, 1.0)
        tamburone.scrivi(5 + i, ritmo(('9.......5...........', '8.......5.......3...', '9.......5...........', '8.......5...4...5...')[i % 4], 'mi1', passo=.25, forza=piu))
        mani.scrivi(5 + i, ritmo(('8.......6.3.........', '8.......6.3...4.....', '8.......6.3.........', '8.....4.6.3...4...5.')[i % 4], 64, passo=.25, forza=piu))
        mani.scrivi(5 + i, ritmo(('....5.......4...5...', '....5.......5...4.6.', '....5.......4...5...', '....5...5...5.5.6.6.')[i % 4], 62, passo=.25, forza=piu))
        mani.scrivi(5 + i, ritmo(('...2..32......32..33', '...2..32....2.3...34', '..32..32......32..33', '...2..32...33..4.4.5')[i % 4], 60, passo=.25, forza=piu))
    tamburello.scrivi(9, ritmo('..4...3.4.' '..4...4.34', 54, passo=.5, forza=.8, volte=7))
    # la viella canta, con la polvere in gola
    viella.scrivi(7, "%62 si4 mi5:2/a sol#5~fa5:2 | %56 mi5:2.5 fa5:.5 mi5:.5 re5:.5 do5 | %60 re5:1.5 do5:.5 si4 la4 do5 | %54 si4:4 ' - | "
                     "%64 si4 mi5:2/a sol#5 la5 | %72 si5:2.5/a la5:.5 do6 si5 | %66 la5 sol#5:.5 fa5:.5 la5 sol#5~fa5:2 | %58 mi5:4/m ' -")
    b.canta(('viella', 7, 14))
    salterio.scrivi(8, "-:3 %40 do5:.25 re5:.25 mi5:.25 la5:.25 do6 | -:5 | %44 si5:.25 la5:.25 sol#5:.25 fa5:.25 mi5:.5 -:1.5 mi4:2/f | -:5 | -:3 %42 mi5:.25 la5:.25 si5:.25 do6:.25 mi6 | -:5 | %44 -:2 mi4:3/f")
    # la canna risponde da più in alto; la viella le cammina sotto
    ancia.scrivi(15, "%66 mi5:1.5 fa5:.5 sol#5 la5:2/m | %72 si5:3/a la5:.5 sol#5:.5 la5 | %68 fa5:2 sol#5 la5:.5 sol#5:.5 fa5 | %62 mi5:3 ' - - | "
                     "%70 si4 mi5:2/a sol#5~fa5:2 | %74 la5:1.5 sol#5:.5 fa5 mi5 re5 | %66 do5 re5:.5 do5:.5 si4 la4 do5 | %56 si4:5")
    b.canta(('ancia', 15, 22))
    viella.scrivi(17, "-:5 | -:3 %56 si4:.5 do5:.5 re5:.5 mi5:.5 | %50 sol#4:3 la4:2 | fa4:2 la4:3 | mi4:3 fa4:2 | %44 mi4:5", quanto=.9)
    violini.scrivi(19, "%40 si5:5 | la5:5 | la5:5 | %36>24 sol#5:5", quanto=.62)
    salterio.scrivi(15, "-:5 | -:5 | %46 do6:.25 la5:.25 fa5:.25 do5:.25 la4 -:3 | -:5 | -:3 %44 mi5:.25 sol#5:.25 si5:.25 mi6:.25 fa6 | -:5 | -:5 | %40 mi4:5/f")

    # 23-30 · il miraggio: spariscono i passi, il secondo grado torna al suo posto, l'acqua luccica dove non c'è
    flauto.scrivi(23, "%50 si4 mi5:2 sol#5~fa#5:2 | %54 mi5:2 sol#5 si5:2 | %60 do#6:2 si5 sol#5:2 | %52 fa#5:4 ' - | %56 si4 mi5:2 sol#5 si5 | %62 do#6:1.5 si5:.5 sol#5 fa#5:2 | %56 mi5 fa#5:2 sol#5:2 | %50 fa#5:2 fa#5~fa5:3")
    b.canta(('flauto', 23, 30))
    ONDA = '0 1 2 3 4 5 4 3 2 1'
    arpa.scrivi(23, arpeggio(['mi3 si3 fa#4 sol#4 si4 mi5', 'do#3 sol#3 mi4 si4 do#5 mi5', 'la2 mi3 do#4 mi4 si4 do#5', 'si2 fa#3 si3 mi4 fa#4 si4', 'sol#2 mi3 si3 fa#4 sol#4 si4', 'do#3 sol#3 mi4 si4 do#5 mi5',
                              'la2 mi3 si3 fa#4 la4 do#5'], ONDA, .5, .50, [1, .6, .66, .7, .8, .95, .75, .68, .62, .58]))
    arpa.scrivi(30, arpeggio(['si2 fa#3 la3 mi4 fa#4 la4'], '0 1 2 3', .5, .46)).scrivi(30.4, "%44 fa2 do3:.5 la3:.5 do4")
    celli_lunghi = bordone
    celli_lunghi.scrivi(23, "%40 mi2+si2:5 | do#3+sol#3:5 | la2+mi3:5 | si2+fa#3:5 | sol#2+mi3:5 | do#3+sol#3:5 | la2+mi3:5 | si2+fa#3:2 fa2+do3:3")
    viole.scrivi(23, "%36 si3+sol#4:5 | si3+mi4:5 | do#4+mi4:5 | si3+mi4:5 | si3+sol#4:5 | si3+mi4:5 | la3+do#4:5 | la3+fa#4:2 la3+do4:3")
    voci.scrivi(23, "%40 si4:5 | si4:5 | la4:5 | fa#4:5 | %46 mi4+si4:5 | mi4+si4:5 | mi4+la4:5 | %40 fa#4+la4:2 fa4+la4:3")
    calore.scrivi(23, "%36 si5+fa#6:5 | si5+mi6:5 | do#6+mi6:5 | si5+fa#6:5 | si5+mi6:5 | do#6+sol#6:5 | do#6+mi6:5 | la5+fa#6:2 %40>66 la5+fa6:3")
    vetro.scrivi(23, "-:4 %50 si5 | -:5 | -:4 mi6 | - - fa#6 - si5 | -:4 sol#6 | -:5 | - - - do#6 - | -:5")
    ancia.scrivi(26, "-:3 %34 si4 do#5 | -:5 | -:5 | -:5 | -:2 %40 fa5:3")
    tamburone.scrivi(30, ritmo('........3.44556678', 'mi1', passo=.25)).scrivi(23, ritmo('4', 'mi1', passo=1))
    taiko.scrivi(30, ritmo('..........' '..3344' '5678', 're3', passo=.25))

    # 31-40 · i predoni: sbucano dalla cresta della duna, tutti insieme
    CORSA, CORSAF = "mi4:.5/a fa4:.5 sol#4:.5 la4:.5 si4:.5/a la4:.5 sol#4:.5 la4:.5 sol#4:.5 fa4:.5", "fa4:.5/a la4:.5 do5:.5 la4:.5 fa4:.5/a sol#4:.5 la4:.5 do5:.5 la4:.5 sol#4:.5"
    CORSAA = "mi4:.5/a la4:.5 do5:.5 si4:.5 la4:.5/a mi4:.5 la4:.5 do5:.5 mi5:.5 do5:.5"
    MOTO = {'E': "mi2:.5/a mi2:.5/s si2:.5/s mi3:.5 mi2:.5/a mi2:.5/s fa2:.5/s mi2:.5/s sol#2:.5 si2:.5", 'F': "fa2:.5/a fa2:.5/s do3:.5/s fa3:.5 fa2:.5/a fa2:.5/s la2:.5/s fa2:.5/s mi2:.5 fa2:.5",
            'D': "re2:.5/a re2:.5/s la2:.5/s re3:.5 re2:.5/a re2:.5/s fa2:.5/s re2:.5/s mi2:.5 fa2:.5", 'A': "la2:.5/a la2:.5/s mi3:.5/s la3:.5 la2:.5/a la2:.5/s do3:.5/s la2:.5/s si2:.5 do3:.5"}
    for i, a in enumerate('EEEFDEEAF'):
        c = {'E': CORSA, 'F': CORSAF, 'D': CORSAF, 'A': CORSAA}[a]
        secondi.scrivi(31 + i, '%62 ' + c, quanto=.8 + .03 * i)
        viole_svelte.scrivi(31 + i, '%60 ' + c, ottava=-1, quanto=.8 + .03 * i)
        celli.scrivi(31 + i, '%74 ' + MOTO[a])
        bassi.scrivi(31 + i, '%74 ' + MOTO[a], ottava=-1 if a in 'AF' else 0)
    corni.scrivi(33, "%82 si3 mi4:2/a sol#4:2/a | %78 fa4:3 mi4 fa4 | %84 la4:2/a sol#4 fa4:2 | %76 mi4:4 - | %84 si3+mi4:3/a do4+mi4 si3+mi4 | la3+mi4:2 si3+mi4 do4+mi4:2 | %90 do4+fa4:2/a si3+fa4 do4+la4 do4+la4")
    b.canta(('corni', 33, 35), ('trombe', 37, 39))
    trombe.scrivi(36, "-:2 %76 mi4:.5 fa4:.5 sol#4 la4 | %88 si4:3/a do5 si4 | %84 la4:2 sol#4 la4:2 | %92 do5:2/a si4 la4:.5 si4:.5 do5")
    tromboni.scrivi(33, "%70 mi2+si2:5 | fa2+do3:5 | re2+la2:5 | %74 mi2+si2:3/a mi2+si2:2 | mi2+si2:5 | la2+mi3:5 | %82 fa2+do3:5")
    violini.scrivi(31, "-:5 | -:3 %66 mi5:.25 fa5:.25 sol#5:.25 la5:.25 si5:.25 do6:.25 re6:.25 mi6:.25 | %58 mi6:5/f | fa6:5/f | %62 fa6:3/f re6:2/f | mi6:3/f %72 mi5:.5 fa5:.5 sol#5:.5 la5:.5 | "
                       "%84 si5:3/a do6 si5 | %80 la5:2 sol#5 la5:2 | %90 do6:2/a si5 la5:.5 si5:.5 do6")
    COLPI = "%80 mi:.5/a -:1.5 fa:.5/a -:.5 mi:.5/a mi:.5/a -"
    for parte, n1, n2 in ((secondi, 'mi4+si4', 'fa4+do5'), (viole_svelte, 'si3+mi4', 'do4+fa4'), (celli, 'mi2+si2', 'fa2+do3'), (bassi, 'mi1', 'fa1'), (corni, 'si3+mi4', 'do4+fa4'), (trombe, 'mi4+si4', 'fa4+do5'),
                          (tromboni, 'mi2+si2+mi3', 'fa2+do3+fa3'), (violini, 'mi5+si5', 'fa5+do6'), (pizzichi, 'mi2+si2', 'fa2+do3'), (liuto, 'mi3+si3', 'fa3+do4')):
        parte.scrivi(40, ' '.join((n1 + x[2:] if x.startswith('mi') else n2 + x[2:] if x.startswith('fa') else x) for x in COLPI.split()))
    for i in range(9):
        k = .80 + .025 * i
        taiko.scrivi(31 + i, ritmo('9...3.5.9.3.5...7.5.' if i % 2 == 0 else '9..5..5.9.3.5.5.7.77', 're3', passo=.25, forza=k))
        taiko_alto.scrivi(31 + i, ritmo('..4.6..4..4.6.44.6.6' if i % 2 == 0 else '..4.6.44..4.6.4.6.88', 'mi4', passo=.25, forza=k * .9))
        mani.scrivi(31 + i, ritmo('53465346534653465767', 60, passo=.25, forza=k)).scrivi(31 + i, ritmo('8...4...8.4...4.6...', 64, passo=.25, forza=k))
        tamburone.scrivi(31 + i, ritmo('9.......8.......5...', 'mi1', passo=.25, forza=k))
        tamburello.scrivi(31 + i, ritmo('5.5.8.5.5.5.8.5.8.5.', 54, passo=.25, forza=k))
    for parte, n in ((taiko, 're3'), (tamburone, 'mi1'), (taiko_alto, 'la3')):
        parte.scrivi(40, ritmo('9...9.99..', n, passo=.5, forza=.85))
    piatti.scrivi(31, ritmo('8', 57, passo=1)).scrivi(33, ritmo('6', 57, passo=1)).scrivi(37, ritmo('7', 57, passo=1)).scrivi(40, ritmo('8.7.', 57, passo=1))

    # 41-45 · il vento ripassa: i passi si sentono sempre meno, e la canna richiama con quello che resta del motivo
    salterio.scrivi(40, "-:4 %56>20 mi6:.125 re6:.125 do6:.125 si5:.125 la5:.125 sol#5:.125 fa5:.125 mi5:.125 | %30 mi4:5/f | %26 mi4:3/f fa4:2/f | %22 mi4:5/f | mi4:4/f -")
    calore.scrivi(41, "%46>30 si5+mi6:10 | %30>18 si5+mi6:14 -")
    bordone.scrivi(41, "%46 mi2+si2:10 | %40 mi2+si2:14 -")
    fondo.scrivi(41, "%44 mi1:10 | %38 mi1:14 -")
    for i, k in enumerate((.62, .46, .30, .18)):
        tamburone.scrivi(41 + i, ritmo('9.......5...........', 'mi1', passo=.25, forza=k))
        mani.scrivi(41 + i, ritmo('8.......6.3.........', 64, passo=.25, forza=k)).scrivi(41 + i, ritmo('....5.......4...5...', 62, passo=.25, forza=k))
    ancia.scrivi(41, "-:2 %56 si4:3 | %60 mi5:4 ' - | %54 si4 mi5:2 sol#5:2 | %50 sol#5~fa5:5 | %40 fa5:4 -")
    vetro.scrivi(45, "-:2 %44 mi6")
    return b


# ------------------------------------------------------------------ la Distesa, di notte
def distesa_notte():
    """Di notte il freddo raddrizza il motivo: le frasi del giorno, un'ottava sotto in un violoncello, con la terza e il secondo grado tornati al
    loro posto. Le stelle sono cinque note sempre uguali, che non si spostano mai mentre sotto cambia tutto. A metà un fuoco: lì fa ancora
    caldo, il motivo si storce di nuovo, e finché si guarda la fiamma le stelle non si vedono."""
    b = Brano('distesa_notte', 'Le stelle non si spostano', 22, tempo=5, respiro=[(1, 54), (4, 59), (11, 60), (12, 68), (17, 68), (18, 57), (20, 55), (22, 42)],
              sala=dict(t60=((125, 2.6), (500, 3.0), (2000, 2.8), (8000, 1.3)), durata=5.0, anticipo=0.055, cresce=0.045, taglio=190.0), lufs=-21.5, aria=2.0, coda=5.0)
    violoncello = b.parte('violoncello', 'violoncello', livello=-20.5, lato=-0.10, spazio=-7)
    ancia = b.parte('ancia', 'ancia', livello=-23.5, lato=0.34, spazio=-3, eq=[('ripiano_alto', 2200, .7, -4)])
    stelle = b.parte('stelle', 'celesta', livello=-29.5, lato=0.42, largo=1.2, spazio=-4)
    stelle2 = b.parte('stelle_lontane', 'vetro', livello=-33, lato=-0.50, spazio=-2)
    arpa = b.parte('arpa', 'arpa', livello=-23, lato=-0.30, spazio=-7)
    salterio = b.parte('salterio', 'salterio', livello=-29, lato=0.55, spazio=-4)
    gelo = b.parte('gelo', 'violini_tremolo', livello=-34.5, lato=0.10, largo=1.2, spazio=-4)
    viole = b.parte('viole', 'viole', livello=-28, lato=0.24, spazio=-7)
    celli = b.parte('celli', 'celli', livello=-28, lato=0.12, spazio=-8)
    bassi = b.parte('bassi', 'bassi', livello=-26.5, spazio=-9)
    voci = b.parte('voci', 'voci', livello=-29, largo=1.2, spazio=-4)
    liuto = b.parte('liuto', 'liuto', livello=-26, lato=0.18, spazio=-8)
    mani = b.parte('mani', 'percussioni', livello=-31, lato=0.40, spazio=-7)
    tamburone = b.parte('tamburone', 'tamburone', livello=-26.5, lato=0.10, spazio=-8)
    sabbia = b.parte('sabbia', 'percussioni', livello=-41, lato=-0.6, spazio=-6)

    # la costellazione: cinque punti fermi (il battito in cui si accende ognuna, e la nota). Vanno d'accordo con tutto quello che passa sotto
    STELLE = ((0.0, 'si5', .50), (1.5, 'mi6', .42), (2.25, 'fa#6', .34), (3.5, 'si6', .28), (4.25, 'mi6', .24))

    def cielo(battuta, quante=5, forza=1.0, salta=()):
        stelle.scrivi(battuta, [Voce(p, [altezza(n)], 1.0, f * forza) for i, (p, n, f) in enumerate(STELLE) if i < quante and i not in salta])

    # 1-3 · si accendono una alla volta
    for i, n in enumerate((1, 3, 4)):
        cielo(1 + i, n)
    stelle2.scrivi(1, "%46 si5:5 | - - fa#6:3 | %42 mi6:5")
    gelo.scrivi(1, "%22>36 si5+fa#6:10 | %36 si5+mi6:5")
    bassi.scrivi(1, "%40 mi1:10 | mi1:5")
    celli.scrivi(2, "%28>40 mi2+si2:10")
    salterio.scrivi(1, "-:2 %30 mi4:3/f | -:5 | -:1 %34 mi4:4/f")
    arpa.scrivi(3, "-:2 %40 mi3 si3 mi4")
    # 4-11 · il violoncello: chi non dorme. Il motivo dritto, freddo, e la melodia della carovana senza i passi
    CARO = ("%60 si3 mi4:2/a sol4~fa#4:2 | %56 mi4:2.5 fa#4:.5 mi4:.5 re4:.5 do4 | %58 re4:1.5 do4:.5 si3 la3 do4 | %52 si3:4 ' - | "
            "%62 si3 mi4:2/a sol4 la4 | %72 si4:2.5/a la4:.5 do5 si4 | %66 la4 sol4:.5 fa#4:.5 la4 sol4~fa#4:2 | %56 mi4:4/m ' -")
    violoncello.scrivi(4, CARO)
    b.canta(('violoncello', 4, 11))
    CORDE = ['mi2 si2 sol3 si3 mi4', 'do2 sol2 mi3 sol3 mi4', 'la2 mi3 la3 mi4 la4', 'si2 fa#3 si3 re4 fa#4', 'mi2 si2 sol3 si3 mi4', 'sol2 re3 si3 re4 sol4', 're3 la3 re4 fa#4 la4', 'mi2 si2 mi3 sol3 si3']
    ONDA, ONDA2 = '0 . 1 . 2 . 3 . 4 .', '0 . 1 2 . 3 . 4 . 3'
    for i, c in enumerate(CORDE):
        cielo(4 + i, 5, .9)
        arpa.scrivi(4 + i, arpeggio([c], ONDA2 if i % 4 == 3 else ONDA, .5, .46, [1, .6, .7, .6, .78, .6, .82, .6, .74, .6]))
    bassi.scrivi(4, "%42 mi1:5 | do2:5 | la1:5 | si1:5 | mi1:5 | sol1:5 | re2:5 | mi1:5")
    celli.scrivi(4, "%36 mi2+si2:5 | do3+sol3:5 | la2+mi3:5 | si2+fa#3:5 | %42 mi2+si2:5 | sol2+re3:5 | re3+la3:5 | mi2+si2:5")
    viole.scrivi(5, "%30 sol3+mi4:5 | mi3+la3:5 | fa#3+re4:5 | %38 sol3+mi4:5 | si3+re4:5 | la3+re4:5 | sol3+si3:5")
    gelo.scrivi(4, "%28 si5+mi6:10 | mi6+la6:5 | si5+fa#6:5 | %34 si5+mi6:10 | la5+fa#6:5 | si5+mi6:5", quanto=.9)
    salterio.scrivi(7, "-:2 %36 si3:3/f | -:5 | -:5 | -:5 | -:2 %36 mi4:3/f")
    sabbia.scrivi(5, ritmo('....2.....' '......2...', 70, passo=.5, volte=3))
    # 12-17 · l'accampamento: qualcuno suona vicino al fuoco, e per un po' è di nuovo giorno
    PASSO = "mi2 si2:.5 mi3:.5 mi2 fa3:.5 mi3:.5 do3:.5 si2:.5"
    PASSO_LA = "la2 mi3:.5 la3:.5 la2 do4:.5 si3:.5 la3:.5 mi3:.5"
    PASSO_FA = "fa2 do3:.5 fa3:.5 fa2 la3:.5 sol#3:.5 fa3:.5 do3:.5"
    for i, r in enumerate((PASSO, PASSO, PASSO_LA, PASSO_FA, PASSO)):
        liuto.scrivi(12 + i, '%54 ' + r)
        k = (.62, .8, .85, .85, .62)[i]
        tamburone.scrivi(12 + i, ritmo('8.......4...........', 'mi1', passo=.25, forza=k))
        mani.scrivi(12 + i, ritmo(('7.......5.3.........', '7.......5.3...4.....')[i % 2], 64, passo=.25, forza=k)).scrivi(12 + i, ritmo('....5.......4...5...', 62, passo=.25, forza=k))
        mani.scrivi(12 + i, ritmo('..............2...33', 60, passo=.25, forza=k))
    ancia.scrivi(13, "%62 si4 mi5:2/a sol#5~fa5:2 | %66 la5:1.5 sol#5:.5 fa5 mi5 re5 | %60 do5 re5:.5 do5:.5 si4 la4 do5 | %52 si4:4 ' -")
    b.canta(('ancia', 13, 16))
    voci.scrivi(13, "%30 mi4+si4:5 | mi4+la4:5 | fa4+la4:5 | mi4+si4:5")
    bassi.scrivi(12, "%36 mi1:10 | la1:5 | fa1:5 | mi1:10")
    celli.scrivi(12, "%30 mi2+si2:10 | la2+mi3:5 | fa2+do3:5 | mi2+si2:10")
    # il fuoco si abbassa, e si rivedono
    liuto.scrivi(17, "%40 mi2 si2:.5 mi3:.5 mi2:3")
    tamburone.scrivi(17, ritmo('5.........', 'mi1', passo=.5, forza=.8))
    cielo(17, 5, .6, salta=(0, 1))
    gelo.scrivi(17, "%20>30 si5+fa#6:5")
    # 18-22 · il motivo un'ultima volta, più largo; le stelle si spengono nell'ordine in cui si erano accese
    violoncello.scrivi(18, "%60 si3 mi4:2/a sol4:2 | %64 la4 si4:2 sol4~fa#4:2 | %56 mi4:2 re4 mi4:2 | %58 sol4:2 sol4~fa#4:3/g | %44 fa#4:4 -")
    b.canta(('violoncello', 18, 21))
    for i, via in enumerate(((), (0,), (0, 1), (0, 1, 2))):
        cielo(18 + i, 5, .9 - .1 * i, salta=via)
    for i, c in enumerate(('mi2 si2 sol3 si3 mi4', 'do2 sol2 mi3 si3 mi4', 'la2 mi3 la3 si3 mi4', 'si2 fa#3 la3 re4 fa#4')):
        arpa.scrivi(18 + i, arpeggio([c], ONDA, .5, .44 - .03 * i, [1, .6, .7, .6, .78, .6, .82, .6, .74, .6]))
    arpa.scrivi(22, "%30 mi2+si2+fa#3:4/r -")
    bassi.scrivi(18, "%42 mi1:5 | do2:5 | la1:5 | si1:5 | %34 mi1:5")
    celli.scrivi(18, "%38 mi2+si2:5 | do3+sol3:5 | la2+mi3:5 | si2+fa#3:5 | %28 mi2+si2:5")
    viole.scrivi(18, "%34 sol3+mi4:5 | sol3+mi4:5 | mi3+la3:5 | la3+re4:5 | %26 fa#3+si3:5")
    gelo.scrivi(18, "%30 si5+mi6:10 | mi6+la6:5 | %28>18 la5+fa#6:5 | si5+fa#6:5")
    voci.scrivi(19, "%28 mi4+si4:5 | mi4+la4:5 | fa#4+la4:5 | %22 fa#4+si4:5", forza=.28)
    stelle2.scrivi(22, "- %46 fa#6:4")
    return b


# ------------------------------------------------------------------ le Vestigia del Trono Vuoto
def _affretta(primo, quanti, passo, stringe, nota, da=.35, a=.9):
    """Il legno che chiama la corte: colpi sempre più fitti (ogni attesa è `stringe` volte la prima) e sempre più forti."""
    voci, t, p = [], primo, passo
    for i in range(quanti):
        voci.append(Voce(t, [nota if isinstance(nota, int) else altezza(nota)], .5, da + (a - da) * i / (quanti - 1)))
        t, p = t + p, max(p * stringe, .17)
    return voci


def vestigia_giorno():
    """La corte di un regno che non c'è più. Il motivo si ferma sempre a tre note: al posto della quarta c'è il trono, vuoto, e tutti
    tacciono un momento. In tutto il brano **nessuno suona il mi**, nemmeno negli accordi; alla fine lo canta una voce, lontana."""
    b = Brano('vestigia_giorno', 'La nota che manca', 31, respiro=[(1, 56), (5, 57), (13, 59), (18, 59), (20, 63), (24, 68), (25, 58), (28, 55), (31, 50)],
              sala=dict(t60=((125, 3.6), (500, 3.5), (2000, 2.7), (8000, 1.1)), durata=5.5, anticipo=0.055, cresce=0.045, taglio=180.0), coda=4.5,
              forma=[(1, 0), (20, 0), (24.9, -1.5), (25.1, 0), (32, 0)])
    ancia = b.parte('ancia', 'ancia', livello=-21, lato=-0.10, spazio=-6)
    viella = b.parte('viella', 'viella', livello=-22, lato=0.20, spazio=-7)
    violoncello = b.parte('violoncello', 'violoncello', livello=-22.5, lato=0.12, spazio=-6)
    voce = b.parte('voce', 'voce_sola', livello=-28, lato=0.0, largo=0.5, spazio=2, eq=[('ripiano_alto', 3000, .7, -4)])
    canne = b.parte('canne', 'organetto', livello=-31.5, lato=-0.30, largo=1.0, spazio=-5, eq=[('ripiano_alto', 2400, .7, -7)],
                    curva=[(1, -30), (2, -30), (3, 0), (3.9, -6), (4.9, -20), (5, -8), (12.6, -4), (13, -30), (25.4, -30), (27, -8), (30, -5), (32, -12)])
    violini = b.parte('violini', 'archi_canto', livello=-20, lato=-0.25, largo=0.9, spazio=-8)
    secondi = b.parte('secondi', 'secondi_tremolo', livello=-27.5, lato=-0.35, spazio=-7)
    viole = b.parte('viole', 'viole', livello=-28, lato=0.20, spazio=-7)
    celli = b.parte('celli', 'celli', livello=-25.5, lato=0.15, spazio=-9)
    bassi = b.parte('bassi', 'bassi', livello=-25.5, spazio=-10)
    corni = b.parte('corni', 'corni', livello=-21, lato=0.25, spazio=-6)
    tromboni = b.parte('tromboni', 'tromboni', livello=-23, lato=-0.15, spazio=-7)
    tuba = b.parte('tuba', 'tuba', livello=-26, spazio=-9)
    coro = b.parte('coro', 'coro', livello=-24, largo=1.2, spazio=-5)
    voci = b.parte('voci', 'voci', livello=-28.5, largo=1.2, spazio=-3)
    carillon = b.parte('carillon', 'carillon', livello=-23, lato=0.45, largo=0.6, spazio=-8)
    pizzichi = b.parte('pizzichi', 'viole_pizzicate', livello=-24.5, lato=-0.35, spazio=-9)
    fondi = b.parte('fondi', 'celli_pizzicati', livello=-23.5, lato=0.10, largo=0.6, spazio=-9)
    arpa = b.parte('arpa', 'arpa', livello=-25, lato=0.30, spazio=-8)
    campana = b.parte('campana', 'campana', livello=-26.5, lato=-0.2, spazio=-4)
    vetro = b.parte('vetro', 'vetro', livello=-34, lato=0.4, spazio=-3)
    legno = b.parte('legno', 'legnetti', livello=-24.5, lato=0.35, spazio=-4)
    tamburone = b.parte('tamburone', 'tamburone', livello=-23, spazio=-7)
    taiko = b.parte('taiko', 'taiko', livello=-25, lato=-0.15, largo=0.8, spazio=-8)
    timpani = b.parte('timpani', 'timpani', livello=-24.5, lato=-0.1, spazio=-8)
    piatti = b.parte('piatti', 'percussioni', livello=-33, spazio=-5)

    # 1-4 · il legno chiama la corte, e la corte si alza: un accordo di canne che cresce, la campana
    legno.scrivi(1, _affretta(.5, 19, 1.5, .87, 'do3'))
    campana.scrivi(1, "%62 re2:4 | -:4 | %50 la2:4 | -:4")
    tamburone.scrivi(3, ritmo('9...', 're1', passo=1)).scrivi(4, ritmo('7.5.', 're1', passo=1))
    canne.scrivi(2, "%60 re5+sol5+la5+do6:7 -")
    bassi.scrivi(3, "%46 re2:4 | re2:4")
    celli.scrivi(4, "%40 re2+la2:4")
    # 5-12 · la processione davanti al trono: tre note, un vuoto, e qualcuno più in basso che continua
    ancia.scrivi(5, "%62 la4 re5 fa5:1.5 -:.5 | -:2 %50 do5:.5 la4:.5 sol4 | %64 la4 re5 fa5:1.5/m -:.5 | -:2 %52 re5:.5 do5:.5 la4 | %62 sib4:1.5 la4:.5 sol4 fa4 | %58 sol4:1.5 la4:.5 do5 la4 ' | "
                    "%70 la4 re5 sol5:2 | %66 fa5:3/m -")
    b.canta(('ancia', 5, 12))
    canne.scrivi(5, "%50 la4+re5+fa5+la5:3.5 -:.5 | -:2 fa4+sib4+re5+la5:2 | la4+re5+fa5+la5:3.5 -:.5 | -:2 la4+do5+fa5+sol5:2 | sib4+re5+fa5+sol5:4 | sol4+do5+re5+sol5:2 la4+do5+fa5:2 | la4+re5+sol5:4 | la4+re5+fa5+la5:4")
    PASSI = "%56 re2+la2 re3 la2+re3 -:1 | -:2 sib1+fa2 fa3 | re2+la2 re3 la2+re3 -:1 | -:2 fa2+do3 la3 | sol2+re3 sib3 sol2 re3 | do2+sol2 re3 fa2 do3 | re2+la2 sol3 re3 sol3 | re2+la2 fa3 la3 re4"
    arpa.scrivi(5, PASSI)
    fondi.scrivi(5, "%58 re2:2 re2 -:1 | -:2 sib2:2 | re2:2 re2 -:1 | -:2 fa2:2 | sol2:2 sol2 re2 | do2:2 fa2:2 | re2:2 re2 la2 | re2:4")
    bassi.scrivi(5, "%44 re2:3.5 -:.5 | -:2 sib1:2 | re2:3.5 -:.5 | -:2 fa1:2 | sol1:4 | do2:2 fa1:2 | re2:4 | re2:4")
    viole.scrivi(9, "%42 re4+fa4:4 | do4+sol4:2 do4+fa4:2 | re4+sol4:4 | re4+fa4:4")
    tamburone.scrivi(5, ritmo('8..4 5... 8..4 5... 8..4 8.4. 8..4 7.45', 're1', passo=1, forza=.9))
    taiko.scrivi(5, ritmo('..3...5. ....3.5. ..3...5. ....3.5. ..3.3.5. ..3.3.5. ..3.3.5. 5.3.4556', 're3', passo=.5, forza=.75))
    campana.scrivi(6, "%26 la3:4 | -:4 | %28 la3:4 | -:4 | -:4 | -:4 | %44 re3:4")
    # 13-18 · i servi senza nome continuano a servire: un gesto sempre uguale, a cui ogni volta manca una nota. La viella li guarda
    carillon.scrivi(13, "%50 re5:.5 la5:.5 fa5:.5 la5:.5 re5:.5 -:.5 sol5:.5 la5:.5 | re5:.5 sib5:.5 sol5:.5 sib5:.5 fa5:.5 sib5:.5 -:.5 re5:.5 | do5:.5 la5:.5 fa5:.5 -:.5 do5:.5 la5:.5 fa5:.5 sol5:.5 | "
                        "re5:.5 sib5:.5 -:.5 sib5:.5 re5:.5 sib5:.5 la5:.5 fa5:.5 | re5:.5 -:.5 sol5:.5 sib5:.5 re5:.5 sib5:.5 sol5:.5 fa5:.5 | do5:.5 sol5:.5 do6:.5 sol5:.5 re5:.5 -:.5 do6:.5 re6:.5")
    pizzichi.scrivi(13, "%50 -:.5 la3+fa4 -:1 la3+fa4:.5 - | -:.5 sib3+re4 -:1 sib3+re4:.5 - | -:.5 la3+do4 -:1 la3+do4:.5 - | -:.5 sib3+fa4 -:1 sib3+fa4:.5 - | -:.5 sib3+re4 -:1 sib3+re4:.5 - | -:.5 sol3+do4 -:1 sol3+do4:.5 -")
    fondi.scrivi(13, "%54 re2:2 la2:2 | sol2:2 re3:2 | fa2:2 do3:2 | sib2:2 fa2:2 | sol2:2 sib2:2 | do3:2 sol2:2")
    viella.scrivi(13, "%60 la5:3 sol5:.5 fa5:.5 | %54 sol5:2 re5:2/g | %60 fa5:1.5 sol5:.5 la5 do6 | %68 sib5:3/m la5:.5 sol5:.5 | %60 la5:2/g sol5 fa5 | %52 re5:3 ' -")
    b.canta(('viella', 13, 18))
    celli.scrivi(13, "%34 re3+la3:4 | re3+sib3:4 | do3+la3:4 | fa3+sib3:4 | re3+sib3:4 | re3+sol3:4", forza=.34)
    voci.scrivi(15, "%30 la4+do5:4 | sib4+re5:4 | %40 sib4+re5:4 | sol4+do5:4")
    # 19-24 · il ricordo della gloria: tutta la corte in piedi, sempre più su, fino alla nota che…
    violini.scrivi(19, "%66 la4 re5 fa5:1.5 sol5:.5 | %68 la5 sol5:.5 fa5:.5 re5:2 | %74 sib4 re5 sol5:1.5 la5:.5 | %78 do6 sib5:.5 la5:.5 fa5:2 | %84 re5 sol5 sib5:1.5 do6:.5 | %92 la5 re6 %98 fa6:1.7/a -:.3")
    corni.scrivi(19, "%66 la3 re4 fa4:2 | %66 fa4 re4:.5 do4:.5 la3:2 | %72 sib3 re4 sol4:2 | %76 fa4+la4 fa4+sib4:.5 do4+la4:.5 do4+fa4:2 | %84 re4 sol4 sol4+sib4:2 | %94 la3+la4 re4+re5 %99 fa4+fa5:1.7/a -:.3")
    b.canta(('violini', 19, 24))
    tromboni.scrivi(20, "%58 fa2+do3+la3:2 re3+fa3+la3:2 | %66 sol2+re3+sib3:4 | %72 fa2+do3+la3:2 re3+la3:2 | %80 mib3+sol3+sib3:2 sol2+re3+sib3:2 | %90 sib2+fa3+la3:2 %98 sib2+re3+fa3:1.7/a -:.3")
    tuba.scrivi(21, "%66 sol1:4 | %70 la1:2 re2:2 | %80 mib2:2 sol1:2 | %90 sib1:3.7/a -:.3")
    coro.scrivi(21, "%60 re4+sol4+sib4:4 | %66 do4+fa4+la4:2 re4+fa4+la4:2 | %78 mib4+sol4+sib4:2 re4+sol4+sib4:2 | %92 fa4+la4+re5:2 %98 fa4+sib4+re5:1.7 -:.3")
    secondi.scrivi(19, "%46 fa4+la4:4 | %50 fa4+do5:2 fa4+la4:2 | %56 re4+sib4:4 | %62 fa4+do5:2 fa4+la4:2 | %72 sol4+sib4:4 | %84 fa4+la4:2 %94 fa4+re5:1.7 -:.3")
    viole.scrivi(19, "%46 re4+fa4:4 | la3+fa4:4 | %54 sib3+sol4:4 | %60 do4+fa4:2 re4+fa4:2 | %70 sib3+sol4:4 | %82 re4+la4:2 re4+fa4:1.7 -:.3")
    celli.scrivi(19, "%52 re2+la2:4 | %54 la2+fa3:2 re3+la3:2 | %60 sol2+re3:4 | %66 la2+fa3:2 re3+la3:2 | %76 mib3+sib3:2 sol2+re3:2 | %90 sib2+fa3:3.7 -:.3")
    bassi.scrivi(19, "%52 re2:4 | la1:2 re2:2 | %62 sol1:4 | %68 la1:2 re2:2 | %78 mib2:2 sol1:2 | %92 sib1:3.7 -:.3")
    arpa.scrivi(19, "%60 re2:.5 la2:.5 re3:.5 fa3:.5 la3:.5 re4:.5 fa4:.5 la4:.5 | la2:.5 do3:.5 fa3:.5 la3:.5 re3:.5 la3:.5 re4:.5 fa4:.5 | sol2:.5 re3:.5 sol3:.5 sib3:.5 re4:.5 sol4:.5 sib4:.5 re5:.5 | "
                    "la2:.5 fa3:.5 la3:.5 do4:.5 re3:.5 la3:.5 re4:.5 fa4:.5 | %70 mib3:.5 sol3:.5 sib3:.5 mib4:.5 sol3:.5 sib3:.5 re4:.5 sol4:.5")
    tamburone.scrivi(19, ritmo('7...5... 7...5... 8...6.4. 8...6.4. 9...7.5. 9..5', 're1', passo=.5))
    taiko.scrivi(19, ritmo('5..3..3. 5..3..4. 6..4..4. 6..4.445 7.44.556', 're3', passo=.5)).scrivi(24, ritmo('3344455566677889', 're3', passo=.25)).scrivi(24.98, ritmo('9', 're2', passo=1))
    timpani.scrivi(19, "%56 re3 -:2 la2 | la2 - re3 - | %64 sol2 -:2 sol2:.5 sol2:.5 | la2 - re3 - | %74 mib3 - sol2 sol2:.5 sol2:.5 | %60>96 sib2:3.6/f")
    piatti.scrivi(19, ritmo('4', 57, passo=1)).scrivi(23, ritmo('6', 57, passo=1)).scrivi(24.5, ritmo('9', 57, passo=1))
    voci.scrivi(23, "%50 sib4+re5:4 | %60 la4+re5:3.7 -:.3")
    # 25 · …non c'è. Il trono è vuoto: si sente solo la sala
    # 26-31 · chi è rimasto riprova piano. E l'ultima nota la canta qualcuno che non si vede
    campana.scrivi(26, "%46 re2:4 | -:4 | -:4 | %34 la2:4")
    bassi.scrivi(26, "%36 re2:8 | sib1:4 | re2:12")
    celli.scrivi(26, "%30 re2+la2:8 | sib1+fa2:4 | re2+la2:12".replace('sib1+fa2', 'fa2+sib2'), forza=.32)
    violoncello.scrivi(26, "-:1 %56 la3 re4:2 | %58 fa4:3/m -")
    b.canta(('violoncello', 26, 27))
    voci.scrivi(28, "%32 fa4+sib4:4 | %28 fa4+la4:12", forza=.3)
    canne.scrivi(28, "%36 fa4+sib4+do5:4 | la4+re5:12", forza=.34)
    ancia.scrivi(28, "-:3 %46 la4 | re5:2 fa5:1.8 -:.2", forza=.45)
    voce.scrivi(30, "%60 fa5~mi5:7/g -")
    arpa.scrivi(30, "%36 re3:.5 la3:.5 re4:.5 la4:.5 re5:2 | -:2 %30 re3+la3:2")
    vetro.scrivi(30, "-:2 %44 la5:2 | - %38 re6:3")
    return b


# ------------------------------------------------------------------ le Vestigia, di notte
def vestigia_notte():
    """Di notte la corte balla ancora. Il motivo è diventato un giro in tre, con lo stesso buco: sul terzo passo della seconda battuta tutti si
    fermano, dove una volta il re faceva un cenno. Un carillon caricato da qualcuno, pizzicati, archi con la sordina. Poi la molla si
    scarica, e si ferma una nota prima della fine. Nemmeno qui c'è un mi: nessuno si ricorda più com'era."""
    b = Brano('vestigia_notte', 'La corte balla ancora', 56, tempo=3, respiro=[(1, 92), (5, 100), (21, 104), (29, 98), (37, 106), (44, 108), (47, 96), (51, 74), (54, 52), (56, 40)],
              sala=dict(t60=((125, 3.4), (500, 3.6), (2000, 3.0), (8000, 1.3)), durata=5.5, anticipo=0.050, cresce=0.045, taglio=190.0), lufs=-21.5, aria=2.0, coda=1.5)
    carillon = b.parte('carillon', 'carillon', livello=-22, lato=0.30, largo=0.7, spazio=-7)
    flauto = b.parte('flauto', 'flauto', livello=-22.5, lato=-0.20, spazio=-5)
    violini = b.parte('violini', 'archi_canto', livello=-22, lato=-0.26, largo=0.9, spazio=-6, eq=[('ripiano_alto', 2600, .7, -4)])
    viella = b.parte('viella', 'viella', livello=-22, lato=0.16, spazio=-6)
    violoncello = b.parte('violoncello', 'violoncello', livello=-24, lato=0.12, spazio=-7)
    pizzichi = b.parte('pizzichi', 'viole_pizzicate', livello=-25, lato=-0.38, largo=0.7, spazio=-8)
    fondi = b.parte('fondi', 'celli_pizzicati', livello=-23.5, lato=0.10, largo=0.6, spazio=-9)
    bassi = b.parte('bassi', 'bassi_pizzicati', livello=-24.5, spazio=-10)
    arpa = b.parte('arpa', 'arpa', livello=-26, lato=0.42, spazio=-7)
    viole = b.parte('viole', 'viole', livello=-29, lato=0.22, spazio=-6)
    celli = b.parte('celli', 'celli', livello=-29, lato=0.10, spazio=-7)
    voci = b.parte('voci', 'voci', livello=-28.5, largo=1.25, spazio=-3)
    vetro = b.parte('vetro', 'vetro', livello=-32, lato=-0.45, spazio=-2)
    corni = b.parte('corni', 'corni', livello=-26, lato=0.28, spazio=-4)
    campana = b.parte('campana', 'campana', livello=-26, lato=-0.25, spazio=-3)
    molla = b.parte('molla', 'legnetti', livello=-36, lato=0.45, spazio=-6)
    stoffe = b.parte('stoffe', 'percussioni', livello=-41, lato=-0.3, spazio=-6)
    timpani = b.parte('timpani', 'timpani', livello=-30, lato=-0.1, spazio=-6)
    campanelli = b.parte('campanelli', 'campanelli', livello=-37, lato=0.5, spazio=-5)

    # il giro: otto battute, col buco nella seconda e nella sesta. Poi la risposta, che di giorno era il ricordo della gloria
    GIRO = "%58 la4 re5:2/a | %62 fa5:2/m - | %52 do5 re5:.5 do5:.5 la4 | %48 sol4:2 ' - | %60 la4 re5:2/a | %66 sol5:2/m - | %56 fa5 re5:.5 do5:.5 la4 | %52 re5:2 ' -"
    GLORIA = "%60 la4 re5 fa5 | %66 la5:2 sol5:.5 fa5:.5 | %56 re5:3 | %62 sib4 re5 sol5 | %70 do6:2 sib5:.5 la5:.5 | %60 fa5:2 ' - | %66 sib5 la5 sol5 | %62 la5:2 ' -"
    # accordo: basso, l'altro basso, coppia dei pizzicati, tre note degli archi. Mai un mi, mai un accordo che lo voglia
    C = {'re': ('re3', 'la2', 'la3+fa4', 're4+fa4+la4'), 'fa': ('fa2', 'do3', 'la3+fa4', 'do4+fa4+la4'), 'sol': ('sol2', 're3', 'sib3+re4', 're4+sol4+sib4'), 'sib': ('sib2', 'fa2', 'sib3+fa4', 'fa4+sib4+re5'),
         'vuoto': ('re3', 'la2', 'la3+re4', 'la3+re4+la4'), 'la': ('la2', 're3', 'la3+re4', 're4+sol4+la4')}
    ARM_G, ARM_L = 're re fa sol re sol sib vuoto', 're fa re sol fa sib sol la'

    def danza(battuta, giro, forza=.5, buchi=(1, 5), corde=0.0, arpe=0.0, canto=0.0):
        """Basso sul primo passo, coppie sugli altri due; nei buchi il terzo passo non c'è per nessuno."""
        for i, a in enumerate(giro.split()):
            q, (f, g, coppia, tre), buco = battuta + i, C[a], i in buchi
            basso = f if i % 2 == 0 else (g if giro.split()[i - 1] == a else f)
            fondi.scrivi(q, f'%{int(forza * 100)} {basso}:{2 if buco else 3}')
            bassi.scrivi(q, f'%{int(forza * 90)} {basso}:{2 if buco else 3}', ottava=-1 if altezza(basso) >= 45 else 0)
            pizzichi.scrivi(q, f'%{int(forza * 92)} - {coppia}/s ' + ('-' if buco else f'{coppia}/s'))
            if corde:
                x, y, _ = tre.split('+')
                viole.scrivi(q, f'%{int(corde * 100)} {x}+{y}:{2 if buco else 3}')
                celli.scrivi(q, f'%{int(corde * 100)} {basso}:{2 if buco else 3}')
            if arpe:
                arpa.scrivi(q, arpeggio([f'{f} {tre.replace("+", " ")}'], '0 1 2 3' if buco else '0 1 2 3 2 1', .5, arpe, [1, .6, .75, .8, .7, .6]))
            if canto:
                voci.scrivi(q, f'%{int(canto * 100)} {tre}:{2 if buco else 3}')

    # 1-4 · qualcuno gira la chiave: tanti scatti di legno. Poi la molla parte da sola
    molla.scrivi(1, ritmo('4.4.5.5.6...' + '4.4.5.5.6.6.7...' + '........', 72, passo=.25, forza=.9))
    campana.scrivi(1, "%46 re2:9")
    carillon.scrivi(3, "-:2 %40 la5 | %50 la5:.5 re6:.5 fa6:.5 la5:.5 re6:.5 la5:.5")
    # 5-20 · primo giro: il carillon, poi la risposta negli archi con la sordina
    carillon.scrivi(5, GIRO, ottava=1)
    b.canta(('carillon', 5, 12), ('violini', 13, 20))
    danza(5, ARM_G, .50)
    danza(13, ARM_L, .54, (5, 7), corde=.34)
    violini.scrivi(13, GLORIA)
    carillon.scrivi(13, "%46 - la5:.5 re6:.5 fa6 | -:3 | - fa5:.5 la5:.5 re6 | - sol5:.5 sib5:.5 re6 | -:3 | re6:.5 fa6:.5 re6 - | -:3 | - la5:.5 re6:.5 sol6")
    vetro.scrivi(6, "- - %38 la5 | -:3 | -:3 | -:3 | - - re6 | -:3 | - - %30 la5")
    stoffe.scrivi(13, ritmo('..3.3.', 70, passo=.5, volte=8))
    # 21-28 · i servi passano fra i ballerini: il gesto di sempre, a cui manca una nota; la viella li segue
    carillon.scrivi(21, "%48 re5:.5 la5:.5 fa5:.5 la5:.5 -:.5 la5:.5 | re5:.5 sib5:.5 sol5:.5 -:.5 re5:.5 sib5:.5 | do5:.5 la5:.5 -:.5 la5:.5 fa5:.5 la5:.5 | re5:.5 -:.5 fa5:.5 sib5:.5 re5:.5 sib5:.5 | "
                        "re5:.5 sib5:.5 sol5:.5 sib5:.5 -:.5 sib5:.5 | do5:.5 la5:.5 fa5:.5 -:.5 do5:.5 la5:.5 | re5:.5 sol5:.5 -:.5 sib5:.5 re5:.5 sol5:.5 | la4:.5 re5:.5 sol5:.5 la5:.5 re6 ")
    danza(21, 're sol fa sib sol fa sol la', .48, (7,), arpe=0)
    viella.scrivi(21, "%60 la5:2 sol5:.5 fa5:.5 | %56 sol5 re5:2/g | %60 fa5 sol5:.5 la5:.5 do6 | %68 sib5:2/m la5:.5 sol5:.5 | %60 sib5 sol5:2/g | %58 fa5 la5 fa5 | %54 sol5 fa5:.5 sol5:.5 re5 | %48 re5:2 ' -")
    b.canta(('viella', 21, 28))
    voci.scrivi(25, "%26 sol4+sib4:3 | fa4+la4:3 | sol4+sib4:3 | re4+sol4:2 -")
    # 29-46 · secondo giro: la sala si riempie. Per un momento c'erano davvero tutti
    violini.scrivi(29, GIRO, quanto=1.12)
    carillon.scrivi(29, GIRO, ottava=1, quanto=.8)
    b.canta(('violini', 29, 44))
    danza(29, ARM_G, .56, corde=.42, arpe=.44, canto=.30)
    violoncello.scrivi(29, "-:3 | -:2 %56 la3/g | %56 fa3:3 | sol3:2 re3 | %58 fa3:3 | sol3:2 %60 sib3 | re4:2 sib3 | %56 la3:2 -")
    timpani.scrivi(29, ritmo('5.. ...', 're3', passo=1, forza=.9, volte=4))
    danza(37, ARM_L, .64, (5, 7), corde=.50, arpe=.50, canto=.40)
    violini.scrivi(37, GLORIA, quanto=1.24)
    flauto.scrivi(37, "%50 -:3 | - do6:.5 sib5:.5 la5 | %54 fa5:.5 la5:.5 re6:2 | re6:.5 sib5:.5 sol5 - | %60 -:.5 la5:.5 do6 fa6 | re6:2 ' - | %56 re6 do6 sib5 | re6:2 ' -")
    corni.scrivi(37, "%50 fa3+la3:3 | la3+do4:3 | fa3+la3:3 | sol3+re4:3 | %60 la3+fa4:3 | sib3+fa4:2 - | %54 sol3+re4:3 | re4+sol4:2 -")
    campanelli.scrivi(41, "%46 do6:.5 fa6:.5 la6:2 | -:3 | sib6 la6 sol6 | la6:2 -")
    timpani.scrivi(37, "%50 re3:3 | fa2:3 | re3:3 | sol2:3 | %60 fa2:3 | sib2:2 - | %54 sol2:3 | la2:2 -")
    stoffe.scrivi(21, ritmo('..3.3.', 70, passo=.5, volte=24))
    campana.scrivi(37, "%42 re3:6 | -:3 | -:3 | %46 fa2:6")
    vetro.scrivi(30, "- - %40 la5 | -:3 | -:3 | -:3 | - - re6 | -:3 | - - re6")
    # 45-56 · se ne vanno. La molla si scarica: ogni giro è più lento, e l'ultimo non arriva in fondo
    danza(45, 're re fa sol', .46, (1,), corde=.30)
    carillon.scrivi(45, "%54 la5 re6:2/a | %58 fa6:2/m - | %48 do6 re6:.5 do6:.5 la5 | %44 sol5:2 ' - | %52 la5 re6:2 | %56 fa6:2 - | -:3 | %46 la5 re6:2 | %50 fa6:3 | -:3 | %40 la5 re6 fa6 | -:3")
    b.canta(('carillon', 45, 48))
    danza(49, 're vuoto', .38, (1,))
    fondi.scrivi(52, "%30 re3:3")
    pizzichi.scrivi(52, "- %28 la3+re4/s -")
    viole.scrivi(49, "%26 la3+re4:9 | %22 la3+re4:11 -")
    voci.scrivi(51, "%24 re4+la4:9 | -:3", forza=.24)
    campana.scrivi(49, "%36 re2:12")
    molla.scrivi(50, ritmo('....2.....3...2.......2...............2.......................2', 72, passo=.25, forza=.9))
    return b


# ------------------------------------------------------------------ il Lago del Cielo Capovolto
SOL = 67                                                                  # il sol4: il pelo dell'acqua


def riflesso(cosa, tempo, ritardo=0.0, quanto=1.0, forza=0.6, ottava=0):
    """Lo spartito visto nell'acqua: ogni nota sta sotto il sol4 di quanto quella vera sta sopra (la re fa mi → fa do la sib), e arriva
    `ritardo` battiti dopo, come un'onda. La scala di fa si capovolge in sé stessa: il fa maggiore diventa re minore e nessuna nota stona."""
    capovolta = lambda n: None if n is None else 2 * SOL - n + 12 * ottava
    voci = spartito(cosa, tempo, forza) if isinstance(cosa, str) else cosa
    return [Voce(v.b + ritardo, [capovolta(n) for n in v.note], v.dur, v.forza * quanto, v.segni.replace('m', ''), capovolta(v.da), capovolta(v.grazia), v.respiro) for v in voci]


def pelo_acqua(parte, battuta, quante, forza, tempo=9):
    """Il sol4 che c'è sempre. Il vetro strofinato si spegne in un paio di secondi: si ritocca due volte a battuta, la seconda più piano,
    e invece di una nota ferma viene un respiro."""
    parte.scrivi(battuta, [Voce((k + p) * tempo, [SOL], tempo * dura, forza * f) for k in range(quante) for p, dura, f in ((0.0, .85, 1.0), (.5, .75, .74))])


# la melodia del lago: parte dal pelo dell'acqua, si apre come un cerchio e ci torna
LAGO_A = ("%54 sol4:3 la4:2 do5 re5:3 | %60 fa5:4 sol5:2/m re5:3 | %56 do5:3 la4:2 do5 sol4:3 | %50 sol4:6 ' -:3 | "
          "%60 la4:3 re5:3/a fa5~mi5:3 | %64 sol5:4 re5:2 do5:3 | %58 re5:3 la4:3 do5:2 la4 | %50 sol4:6 ' -:3")
LAGO_B = ("%60 do5:3 re5:2 fa5 sol5:3 | %66 la5:5 sol5 fa5:3 | %68 sol5:3 do6:3/a la5:2 sol5 | %62 fa5:3 sol5:3 re5:3 | "
          "%70 la5:3 re6:3/a do6:3 | %66 la5:4 sol5:2 fa5:3 | %60 re5:3 fa5:2 re5 do5:3 | %54 la4:3 sol4:6")

# l'arpa a due mani, che vanno sempre in direzioni opposte: i cerchi si aprono dal sol4 e si richiudono; quella di sotto un'onda dopo.
# Il sol sta in tutti gli accordi. (mano di sopra, mano di sotto, basso, violoncelli, viole)
FA = ('sol4 la4 do5 fa5 la5 do6', 'sol4 fa4 do4 la3 fa3 do3', 'fa2', 'fa2+do3', 'do4+la4')
RE = ('sol4 la4 re5 fa5 la5 re6', 'sol4 fa4 re4 la3 fa3 re3', 're2', 're2+la2', 're4+la4')
REM = ('sol4 la4 re5 sol5 la5 re6', 'sol4 fa4 re4 la3 re3 la2', 're2', 're2+la2', 're4+la4')
DO = ('sol4 do5 mi5 sol5 do6 mi6', 'sol4 re4 do4 sol3 do3 sol2', 'do2', 'do2+sol2', 'do4+sol4')
DOs = ('sol4 do5 re5 sol5 do6 re6', 'sol4 re4 do4 sol3 do3 sol2', 'do2', 'do2+sol2', 'do4+sol4')
SIb = ('sol4 re5 fa5 sol5 re6 fa6', 'sol4 fa4 re4 do4 fa3 re3', 'sib1', 'sib2+fa3', 're4+fa4')
SIM = ('sol4 la4 re5 sol5 la5 re6', 'sol4 fa4 re4 do4 fa3 re3', 'sib1', 'sib2+fa3', 're4+fa4')
SO = ('sol4 sib4 re5 sol5 sib5 re6', 'sol4 re4 sib3 sol3 re3 sol2', 'sol1', 'sol2+re3', 're4+sol4')
LAm = ('sol4 la4 mi5 sol5 la5 do6', 'sol4 mi4 do4 la3 mi3 la2', 'la1', 'la2+mi3', 'do4+mi4')
SOs = ('sol4 la4 re5 fa5 la5 re6', 'sol4 fa4 re4 sol3 re3 sol2', 'sol1', 'sol2+re3', 're4+fa4')
CERCHIO, CERCHIO2, PIENO = '0 1 2 3 4 5 4 3 2', '0 2 1 3 2 4 3 5 1', '0 1 3 2 4 5 3 4 2'
ONDE = [1, .60, .68, .84, .72, .92, .76, .64, .58]


def lago_giorno():
    """Di giorno sul Lago: tutto quello che canta sopra ha il suo riflesso sotto, alla stessa distanza dal pelo dell'acqua (un sol4 che
    trema dall'inizio alla fine). A metà si va a testa in giù: comincia il riflesso e il cielo gli risponde. In fondo si toccano."""
    b = Brano('lago_giorno', 'Come in cielo', 46, tempo=9, respiro=[(1, 170), (5, 190), (13, 196), (20, 192), (21, 184), (28, 186), (30, 204), (38, 206), (41, 184), (46, 140)],
              sala=dict(t60=((125, 2.8), (500, 3.2), (2000, 2.9), (8000, 1.4)), durata=5.0, anticipo=0.035, cresce=0.030, taglio=210.0), aria=2.0, coda=3.2)
    flauto = b.parte('flauto', 'flauto', livello=-19.5, lato=-0.12, spazio=-8)
    violini = b.parte('violini', 'archi_canto', livello=-20, lato=-0.22, largo=0.9, spazio=-8)
    violoncello = b.parte('violoncello', 'violoncello', livello=-21.5, lato=0.16, spazio=-8)
    su = b.parte('arpa_su', 'arpa', livello=-25, lato=-0.30, spazio=-8)
    giu = b.parte('arpa_giu', 'arpa', livello=-26, lato=0.34, spazio=-6)
    celesta = b.parte('celesta', 'celesta', livello=-29.5, lato=0.40, spazio=-6)
    pelo = b.parte('pelo', 'vetro_strofinato', livello=-31.5, largo=1.3, spazio=-4)
    vetro = b.parte('vetro', 'vetro', livello=-31, lato=-0.35, spazio=-3)
    viole = b.parte('viole', 'viole', livello=-29, lato=0.22, spazio=-7)
    celli = b.parte('celli', 'celli', livello=-28, lato=0.12, spazio=-8)
    bassi = b.parte('bassi', 'bassi', livello=-27, spazio=-10)
    pizzichi = b.parte('pizzichi', 'bassi_pizzicati', livello=-26.5, lato=0.05, largo=0.5, spazio=-10)
    corni = b.parte('corni', 'corni', livello=-24.5, lato=0.28, spazio=-6)
    voci = b.parte('voci', 'voci', livello=-28, largo=1.25, spazio=-4)
    coro = b.parte('coro', 'coro', livello=-26, largo=1.2, spazio=-5)
    campana = b.parte('campana', 'campana', livello=-29, lato=-0.45, spazio=-4)
    campanelli = b.parte('campanelli', 'campanelli', livello=-37, lato=0.5, spazio=-6)
    timpani = b.parte('timpani', 'timpani', livello=-28, lato=-0.1, spazio=-7)
    taiko = b.parte('taiko', 'taiko', livello=-27.5, lato=0.1, largo=0.8, spazio=-7)
    piatti = b.parte('piatti', 'percussioni', livello=-36, spazio=-5)

    def acqua(battuta, giro, schema, forza=.46, sotto=.8, tardi=1.0, gravi=.5, corde=.40, mezzo=.36):
        for i, (a, z, basso, coppia, viola) in enumerate(giro):
            q = schema if isinstance(schema, str) else schema[i % len(schema)]
            su.scrivi(battuta + i, arpeggio([a], q, 1, forza, ONDE))
            giu.scrivi(battuta + i, [Voce(v.b + tardi, v.note, v.dur, v.forza * sotto) for v in arpeggio([z], q, 1, forza, ONDE)])
            if gravi:
                pizzichi.scrivi(battuta + i, f"%{int(gravi * 100)} {dict(sib1='sib2', sol1='sol2').get(basso, basso)}:6 {coppia.split('+')[1]}:3")
                bassi.scrivi(battuta + i, f"%{int(gravi * 80)} {basso}:9")
            if corde:
                celli.scrivi(battuta + i, f"%{int(corde * 100)} {coppia}:9")
            if mezzo:
                viole.scrivi(battuta + i, f"%{int(mezzo * 100)} {viola}:9")

    # 1-4 · una goccia sul pelo dell'acqua, e i cerchi
    pelo_acqua(pelo, 1, 4, .44)
    vetro.scrivi(1, "%62 sol5:9 | -:3 %40 la5:6 | %50 sol5:9 | -:6 %40 do6:3")
    su.scrivi(1, "%50 sol4:3 -:6 | %44 sol4:1 la4:1 do5:1 re5:2 -:4")
    giu.scrivi(2, riflesso("%44 sol4:1 la4:1 do5:1 re5:2 -:4", 9, 1.0, .8))
    acqua(3, [FA, FA], CERCHIO, .44, .8, 1.0, .40, .32, .30)
    celesta.scrivi(4, "-:5 %40 do6 re6 fa6 la6")
    # 5-12 · la melodia, e un'onda più tardi il suo riflesso nel violoncello
    pelo_acqua(pelo, 5, 8, .36)
    flauto.scrivi(5, LAGO_A)
    violoncello.scrivi(5, riflesso(LAGO_A, 9, 3.0, .86))
    b.canta(('flauto', 5, 12))
    acqua(5, [FA, RE, FA, DO, REM, SO, SIb, DOs], [CERCHIO, CERCHIO, CERCHIO2, CERCHIO])
    celesta.scrivi(8, "-:3 %42 sol5 do6 re6 mi6 re6 do6 | -:9 | -:9 | -:9 | -:3 sol5 la5 do6 mi6 re6 do6")
    vetro.scrivi(9, "%40 re6:9 | -:9 | -:6 la5:3 | %44 sol5:9")
    # 13-20 · i portali sull'acqua: uno dopo l'altro, sempre più grandi. Una campana, i corni, un tamburo lontano
    pelo_acqua(pelo, 13, 8, .36)
    violini.scrivi(13, LAGO_B.replace("'", ''), quanto=.92)
    flauto.scrivi(17, LAGO_B[LAGO_B.index('%70 la5'):], quanto=.95)
    violoncello.scrivi(13, riflesso(LAGO_B, 9, 3.0, .92))
    b.canta(('violini', 13, 20))
    acqua(13, [FA, RE, DO, SIb, RE, FA, SOs, DOs], [CERCHIO, CERCHIO2, CERCHIO, PIENO], .52, .85, 1.0, .58, .46, .44)
    corni.scrivi(13, "%40>50 fa3+do4:9 | fa3+re4:9 | %50>60 mi3+do4:9 | fa3+re4:9 | %58 fa3+re4:9 | %52 fa3+do4:9 | sol3+re4:9 | %44 sol3+do4:6 -:3")
    campana.scrivi(13, "%50 fa3:18 | %54 do3:18 | %56 re3:18 | %48 sol3:9 | do3:9")
    taiko.scrivi(13, ritmo('5........' '......3..' '5........' '......3.3' '6.....3..' '6.....3..' '5.....3..' '5.....2..', 're3', passo=1, forza=.8))
    celesta.scrivi(14, "-:6 %44 fa6 re6 do6 | -:9 | -:6 re6 fa6 sol6 | -:9 | -:6 do6 re6 fa6 | -:9 | -:3 mi6 re6 do6 sol5:3")
    voci.scrivi(17, "%36 la4+re5:9 | la4+do5:9 | la4+re5:9 | sol4+do5:9")
    # 21-28 · sotto: adesso è il riflesso a cominciare, e il cielo che gli risponde. Il fa maggiore è diventato re minore
    pelo_acqua(pelo, 21, 8, .46)
    violoncello.scrivi(21, riflesso(LAGO_A, 9, 0.0, 1.12))
    b.canta(('violoncello', 21, 28))
    flauto.scrivi(21, [Voce(v.b + 3.0, v.note, v.dur, v.forza * .72, v.segni, v.da, v.grazia, v.respiro) for v in spartito(LAGO_A, 9)])
    acqua(21, [RE, FA, RE, SOs, SIM, DO, FA, SOs], [CERCHIO2, CERCHIO, PIENO, CERCHIO], .40, 1.05, 1.0, .46, .36, .34)
    voci.scrivi(21, "%40 fa4+la4:9 | fa4+do5:9 | fa4+la4:9 | sol4+re5:9 | %46 fa4+re5:9 | sol4+do5:9 | fa4+la4:9 | sol4+re5:9")
    vetro.scrivi(21, "-:4 %50 la5:5 | -:9 | -:4 re6:5 | -:9 | -:4 fa6:5 | -:9 | -:4 re6:5 | -:9")
    timpani.scrivi(28, "%30>60 sol2:8.5/f -:.5")
    piatti.scrivi(28.4, ritmo('5', 57, passo=1))
    su.scrivi(28.56, "%50>72 do5:.5 re5:.5 fa5:.5 sol5:.5 la5:.5 do6:.5 re6:.5 fa6:.5")
    # 29-40 · il grande albero in fiore: cielo e riflesso insieme, senza più ritardo, e fra i due si apre tutto lo spazio
    violini.scrivi(29, LAGO_B.replace("'", ''), quanto=1.18).scrivi(37, "%86 fa6:3/a mi6:2 re6 do6:3 | %82 re6:3 do6:3 la5:3 | %76 sol5:3 la5:2 do6 la5:3 | %70 sol5:6 fa5:3")
    violoncello.scrivi(29, riflesso(LAGO_B, 9, 0.0, 1.05)).scrivi(37, riflesso("%80 fa6:3/a mi6:2 re6 do6:3 | %76 re6:3 do6:3 la5:3 | %70 sol5:3 la5:2 do6 la5:3 | %64 sol5:6 fa5:3", 9))
    b.canta(('violini', 29, 40))
    flauto.scrivi(29, "%56 la5 do6 la5 fa5 la5 fa5 do5 fa5 la5 | re6:3 -:6 | sol5 do6 re6 mi6 re6 do6 sol5 do6 mi6 | fa6:3 -:6 | %60 re6 fa6 re6 la5 re6 la5 fa5 la5 re6 | do6:3 -:6 | "
                      "la5 re6 la5 fa5 la5 fa5 re5 fa5 la5 | do6 sol5 re5 sol5 do6 re6 mi6:3 | %64 la5 do6 la5 fa5 la5 fa5 do5 fa5 la5 | %58 re6:3 -:6")
    acqua(29, [FA, RE, DO, SIb, RE, FA, SOs, DOs, FA, SIb, SOs, DOs], [PIENO, CERCHIO, PIENO, CERCHIO2], .62, .92, 0.0, .72, .60, .58)
    corni.scrivi(29, "%60 do4:3 fa4:6 | re4:3 la3:6 | %66 mi4:3 sol4:6 | fa4:3 re4:6 | %72 re4+fa4:3 fa4+la4:6 | fa4+la4:9 | re4+sol4:9 | do4+sol4:9 | %76 fa4+la4:9 | %68 fa4+sib4:9 | re4+fa4:9 | %56 do4+sol4:9")
    coro.scrivi(29, "%50 fa4+la4+do5:9 | fa4+la4+re5:9 | %58 mi4+sol4+do5:9 | fa4+sol4+re5:9 | %66 fa4+la4+re5:9 | fa4+la4+do5:9 | fa4+la4+re5:9 | sol4+do5:9 | %72 fa4+la4+do5:9 | %62 re4+fa4+sib4:9 | %54 re4+fa4+la4:9 | %44 sol4+do5:9")
    timpani.scrivi(29, "%60 fa2:6 do3:3 | re3:6 la2:3 | do3:6 sol2:3 | sib2:6 fa2:3 | %66 re3:6 la2:3 | fa2:6 do3:3 | sol2:6 re3:3 | do3:6 sol2:3 | %70 fa2:6 do3:3 | sib2:6 fa2:3 | %56 sol2:9 | %46 do3:9")
    taiko.scrivi(29, ritmo('7.....4..' '7..4..4..' '7.....4..' '7..4..4.5' '8.....5..' '8..4..5..' '7.....4..' '7..4.45.6' '8.....5..' '7..4..4..' '6.....3..' '5........', 're3', passo=1, forza=.9))
    campana.scrivi(29, "%54 fa3:18 | do3:18 | %58 re3:18 | sol3:9 | do3:9 | %60 fa3:18 | sol3:9 | do3:9")
    campanelli.scrivi(29, "%56 do6:3 re6:2 fa6 sol6:3 | la6:5 sol6 fa6:3 | -:9 | -:9 | la5:3 re6:3 do6:3 | la5:4 sol5:2 fa5:3 | -:9 | -:9 | %60 fa6:3 mi6:2 re6 do6:3 | re6:3 do6:3 la5:3")
    piatti.scrivi(29, ritmo('6', 57, passo=1)).scrivi(33, ritmo('6', 57, passo=1)).scrivi(37, ritmo('7', 57, passo=1))
    pelo_acqua(pelo, 29, 12, .52)
    # 41-46 · i cerchi si richiudono: il cielo scende, il riflesso sale, e si toccano sul pelo dell'acqua (che di fa è il secondo grado)
    pelo_acqua(pelo, 41, 6, .46)
    flauto.scrivi(41, "%58 re5:3 do5:3 la4:3 | %50 sol4:6 ' -:3 | %54 la4:3 re5:3 fa5~mi5:3 | %46 do5:3 la4:3 sol4:3 | sol4:7 -:2")
    violoncello.scrivi(41, riflesso("%58 re5:3 do5:3 la4:3 | %50 sol4:6 ' -:3 | %50 la4:3 re5:3 fa5~mi5:3 | %44 do5:3 la4:3 sol4:3 | sol4:7 -:2", 9, 0.0))
    acqua(41, [FA, DOs, SIM, FA], CERCHIO, .40, .85, 1.0, .42, .34, .36)
    su.scrivi(45, "%36 sol4 la4 do5 fa5 la5 do6 -:3 | -:9")
    giu.scrivi(45, riflesso("%32 sol4 la4 do5 fa5 la5 do6 -:3", 9, 1.0))
    bassi.scrivi(45, "%34 fa2:13 -:5")
    celli.scrivi(45, "%30 fa2+do3:13 -:5")
    viole.scrivi(45, "%30 do4+la4:12 -:6")
    voci.scrivi(43, "%34 fa4+re5:9 | %30 fa4+la4:18", forza=.32)
    celesta.scrivi(42, "-:3 %42 sol5 la5 do6 mi6 re6 do6 | -:9 | -:6 la5 do6 re6 | -:3 %34 sol6:6")
    vetro.scrivi(45, "-:9 | %56 sol5:9")
    return b


# ------------------------------------------------------------------ il Lago, di notte
def lago_notte():
    """Di notte si sta dall'altra parte dell'acqua: canta il riflesso, e la melodia del giorno è quella che gli risponde da lassù, a puntini,
    come stelle. Dove c'era il fa maggiore c'è re minore, e anche l'arpa comincia dalla mano di sotto. In fondo le due linee si danno la
    mano sull'unica nota che è la stessa di qua e di là."""
    b = Brano('lago_notte', 'Così in terra', 32, tempo=9, respiro=[(1, 128), (4, 152), (12, 158), (19, 164), (24, 160), (28, 146), (32, 100)],
              sala=dict(t60=((125, 3.0), (500, 3.6), (2000, 3.3), (8000, 1.6)), durata=5.5, anticipo=0.040, cresce=0.035, taglio=200.0), lufs=-21.5, aria=2.0, coda=2.5)
    corno = b.parte('corno_inglese', 'corno_inglese', livello=-21, lato=0.10, spazio=-6)
    violoncello = b.parte('violoncello', 'violoncello', livello=-20.5, lato=0.16, spazio=-7, curva=[(1, 0), (11.9, 0), (12, 1), (19.9, 1), (20, 2.5), (23.5, 2.5), (24, 0), (33, 0)])
    viola = b.parte('viola', 'viola_sola', livello=-25, lato=-0.22, spazio=-6)
    flauto = b.parte('flauto', 'flauto', livello=-24, lato=-0.30, spazio=-3)
    stelle = b.parte('stelle', 'celesta', livello=-28, lato=0.45, largo=1.2, spazio=-5)
    stelle2 = b.parte('stelle_lontane', 'campanelli', livello=-38, lato=-0.55, spazio=-3)
    vetro = b.parte('vetro', 'vetro', livello=-31, lato=-0.35, spazio=-2)
    pelo = b.parte('pelo', 'vetro_strofinato', livello=-30.5, largo=1.3, spazio=-4)
    su = b.parte('arpa_su', 'arpa', livello=-26.5, lato=-0.32, spazio=-6)
    giu = b.parte('arpa_giu', 'arpa', livello=-24.5, lato=0.30, spazio=-7)
    pizzichi = b.parte('pizzichi', 'bassi_pizzicati', livello=-26.5, lato=0.05, largo=0.5, spazio=-9)
    viole = b.parte('viole', 'viole', livello=-28.5, lato=0.22, spazio=-7)
    celli = b.parte('celli', 'celli', livello=-28, lato=0.12, spazio=-8)
    bassi = b.parte('bassi', 'bassi', livello=-26, spazio=-9)
    voci = b.parte('voci', 'voci', livello=-28, largo=1.25, spazio=-3)
    corni = b.parte('corni', 'corni', livello=-26.5, lato=0.30, spazio=-4)
    campana = b.parte('campana', 'campana', livello=-28, lato=-0.45, spazio=-3)
    cuore = b.parte('cuore', 'tamburone', livello=-28, spazio=-8)

    def lassu(battuta, cosa, quanto=.8, ritardo=3.0, chi=None):
        """La melodia del giorno vista da sotto: un'ottava più su, punto per punto, una frazione d'onda più tardi."""
        for v in spartito(cosa, 9):
            (chi or stelle).scrivi(battuta, [Voce(v.b + ritardo, [n + 12 for n in v.note], min(v.dur, 2.0), v.forza * quanto)])

    def acqua(battuta, giro, schemi, forza=.44, su_=.72, gravi=.46, corde=.36, mezzo=.34, tardi=1.0):
        """Come di giorno, ma l'onda comincia sotto e arriva su dopo."""
        for i, (a, z, basso, coppia, corda) in enumerate(giro):
            q = schemi[i % len(schemi)]
            giu.scrivi(battuta + i, arpeggio([z], q, 1, forza, ONDE))
            su.scrivi(battuta + i, [Voce(v.b + tardi, v.note, v.dur, v.forza * su_) for v in arpeggio([a], q, 1, forza, ONDE)])
            pizzichi.scrivi(battuta + i, f"%{int(gravi * 100)} {dict(sib1='sib2', sol1='sol2').get(basso, basso)}:6 {coppia.split('+')[1]}:3")
            bassi.scrivi(battuta + i, f"%{int(gravi * 85)} {basso}:9")
            celli.scrivi(battuta + i, f"%{int(corde * 100)} {coppia}:9")
            viole.scrivi(battuta + i, f"%{int(mezzo * 100)} {corda}:9")

    # 1-3 · l'acqua ferma, nera. Una goccia, e la prima stella
    pelo_acqua(pelo, 1, 3, .46)
    bassi.scrivi(1, "%34 re2:27")
    vetro.scrivi(1, "%56 sol4:9 | -:3 %40 fa4:6 | -:4 %44 re5:5")
    giu.scrivi(2, "%44 sol4 fa4 re4 do4:2 -:4 | sol4 fa4 re4 la3 fa3 re3 -:3")
    su.scrivi(2, "- %34 sol4 la4 do5 re5:2 -:3 | - sol4 la4 do5 fa5 la5 re6 -:2")
    stelle.scrivi(3, "-:7 %42 do6 fa6")
    celli.scrivi(3, "%26 re2+la2:9")
    # 4-11 · il riflesso canta per primo; da lassù qualcuno gli rimanda la melodia di giorno
    pelo_acqua(pelo, 4, 8, .36)
    corno.scrivi(4, riflesso(LAGO_A, 9, 0.0, 1.05))
    b.canta(('corno_inglese', 4, 11))
    lassu(4, LAGO_A, .78)
    acqua(4, [RE, FA, RE, SOs, SIM, DO, FA, SOs], [CERCHIO, CERCHIO2, CERCHIO, CERCHIO])
    vetro.scrivi(7, "-:4 %40 re5:5 | -:9 | -:9 | -:9 | -:4 re5:5")
    campana.scrivi(4, "%44 re3:18 | re3:18")
    # 12-19 · più al largo, più a fondo: il violoncello, e una viola gli fa da ombra un'ottava sopra
    pelo_acqua(pelo, 12, 8, .38)
    violoncello.scrivi(12, riflesso(LAGO_B, 9, 0.0, 1.10))
    viola.scrivi(12, riflesso(LAGO_B, 9, 0.0, .85, ottava=1))
    b.canta(('violoncello', 12, 19))
    lassu(12, LAGO_B, .66)
    acqua(12, [RE, FA, SO, LAm, FA, RE, FA, DOs], [CERCHIO2, CERCHIO, CERCHIO2, PIENO], .50, .74, .56, .44, .42)
    voci.scrivi(14, "%30 sol4+sib4:9 | mi4+la4:9 | %40 fa4+do5:9 | fa4+la4:9 | fa4+do5:9 | sol4+do5:9")
    corni.scrivi(16, "%44 la3+do4:9 | la3+re4:9 | la3+do4:9 | %36 sol3+do4:6 -:3")
    campana.scrivi(12, "%46 re3:18 | sol3:9 | la2:9 | %50 fa3:18")
    cuore.scrivi(14, ritmo('5........ ......... 6.....3.. 6........ 5........', 're1', passo=1, forza=.9))
    # 20-27 · senza più ritardo: il cielo e il suo riflesso nello stesso momento
    pelo_acqua(pelo, 20, 8, .46)
    META = LAGO_B.index('%70 la5')
    violoncello.scrivi(20, riflesso(LAGO_B[META:], 9, 0.0, 1.15))
    flauto.scrivi(20, LAGO_B[META:], quanto=1.0)
    b.canta(('violoncello', 20, 22), ('corno_inglese', 24, 27))
    lassu(20, LAGO_B[META:], .70, 0.0, stelle2)
    acqua(20, [RE, FA, SOs, DOs], [PIENO, CERCHIO2], .56, .86, .60, .50, .48, 0.0)
    voci.scrivi(20, "%48 fa4+la4+re5:9 | fa4+la4+do5:9 | %44 re4+fa4+la4:9 | %38 sol4+do5:9")
    corni.scrivi(20, "%50 la3+re4:9 | la3+do4:9 | %42 fa3+re4:9 | sol3+do4:9")
    campana.scrivi(20, "%52 re3:9 | fa3:9 | %44 sol3:9 | do3:9 | %38 sib2:18")
    cuore.scrivi(20, ritmo('7.....4.. 7........ 5.....3.. 5........', 're1', passo=1, forza=.9))
    stelle.scrivi(21, "-:3 %46 do6 fa6 la6 do7 la6 fa6 | -:3 la5 re6 fa6 la6 fa6 re6 | -:3 sol5 do6 re6 sol6:3")
    A2 = LAGO_A[LAGO_A.index('%60 la4:3'):]
    corno.scrivi(24, riflesso(A2, 9, 0.0, .95))
    flauto.scrivi(24, A2, quanto=.72)
    acqua(24, [SIM, DOs, FA, SOs], [CERCHIO], .42, .80, .44, .34, .32, 0.0)
    # 28-32 · i cerchi si richiudono sul pelo dell'acqua
    pelo_acqua(pelo, 28, 5, .42)
    violoncello.scrivi(28, "%46 re3:3 fa3:3 la3:3 | %44 do4:3 re4:3 fa4:3 | %48 sol4:9/m | %36 sol4:6 -:3", quanto=.95)
    flauto.scrivi(28, "%44 do6:3 la5:3 fa5:3 | %42 re5:3 do5:3 la4:3 | %44 sol4:9/m | %32 sol4:6 -:3")
    acqua(28, [RE, REM], [CERCHIO], .38, .8, .40, .30, .28, 0.0)
    bassi.scrivi(30, "%34 re2:22 -:5")
    celli.scrivi(30, "%26 re2+la2:22 -:5")
    viole.scrivi(30, "%24 la3+re4:20 -:7")
    giu.scrivi(30, "%34 sol4 fa4 re4 la3 re3 -:4")
    su.scrivi(30, "%30 sol4 la4 re5 la5 re6 -:4")
    vetro.scrivi(31, "%40 re5:9 | %50 sol5:6 -:3")
    stelle.scrivi(29, "-:6 %40 la5 do6 re6 | -:3 sol6:6")
    return b


# ------------------------------------------------------------------ la Cripta delle Mille Lanterne
def cripta():
    """La Cripta: anello da combattere. I passi nel basso sono il motivo stesso (quinto, primo, terzo, secondo), rifatto su ogni accordo:
    si sentono prima di capirli. Lumi che tremano, ossa che battono, i guardiani negli ottoni; poi il vuoto sotto, e quando si riaccende
    tutto il motivo esce allo scoperto, in maggiore."""
    b = Brano('cripta', "I passi di chi non c'è", 64, giro=True, respiro=[(1, 112), (64, 112)],
              sala=dict(t60=((125, 2.6), (500, 2.7), (2000, 2.1), (8000, 0.9)), durata=4.5, anticipo=0.040, cresce=0.040, taglio=230.0), aria=2.0,
              forma=[(1, 0), (9, 0), (17, .5), (32.9, .5), (33.1, -4), (38, -3), (41, -1), (48, 0), (49, 1), (57, .5), (60, 0), (65, 0)])
    viella = b.parte('viella', 'viella', livello=-19.5, lato=0.16, spazio=-9)
    violini = b.parte('violini', 'archi_canto', livello=-20, lato=-0.26, largo=0.8, spazio=-10)
    trombe = b.parte('trombe', 'trombe', livello=-22.5, lato=0.08, spazio=-8, eq=[('ripiano_alto', 3500, .7, -2)])
    voce = b.parte('voce', 'voce_sola', livello=-22, lato=-0.05, largo=0.6, spazio=-3, eq=[('ripiano_alto', 3000, .7, -3)])
    flauto = b.parte('flauto', 'flauto', livello=-22, lato=-0.20, spazio=-6)
    corni = b.parte('corni', 'corni', livello=-20.5, lato=0.26, spazio=-8, curva=[(1, 0), (16.9, 0), (17, 4), (24.9, 4), (25, -1), (65, -1)])
    tromboni = b.parte('tromboni', 'tromboni', livello=-22.5, lato=-0.22, spazio=-9)
    tuba = b.parte('tuba', 'tuba', livello=-27, spazio=-11)
    secondi = b.parte('secondi', 'secondi_svelti', livello=-26, lato=-0.40, largo=0.6, spazio=-12)
    viole = b.parte('viole', 'viole_svelte', livello=-26, lato=0.36, largo=0.6, spazio=-12)
    tremolo = b.parte('tremolo', 'secondi_tremolo', livello=-30, lato=-0.2, spazio=-8)
    tappeto = b.parte('tappeto', 'viole', livello=-29, lato=0.15, spazio=-8)
    celli = b.parte('celli', 'celli_svelti', livello=-22.5, lato=0.14, largo=0.7, spazio=-13)
    bassi = b.parte('bassi', 'bassi_svelti', livello=-23, spazio=-14)
    pizzichi = b.parte('pizzichi', 'celli_pizzicati', livello=-24.5, lato=0.10, largo=0.6, spazio=-12)
    liuto = b.parte('liuto', 'liuto', livello=-24.5, lato=-0.42, spazio=-11)
    coro = b.parte('coro', 'coro', livello=-25.5, largo=1.2, spazio=-7)
    voci = b.parte('voci', 'voci', livello=-28, largo=1.2, spazio=-5)
    lumi = b.parte('lumi', 'celesta', livello=-28.5, lato=0.42, largo=0.8, spazio=-6)
    lumi2 = b.parte('lumi_lontani', 'kalimba', livello=-31, lato=-0.55, spazio=-5)
    vetro = b.parte('vetro', 'vetro', livello=-33, lato=-0.30, spazio=-4)
    campana = b.parte('campana', 'campana', livello=-26.5, lato=0.10, spazio=-6)
    ossa = b.parte('ossa', 'xilofono', livello=-30, lato=0.60, spazio=-10)
    nacchere = b.parte('nacchere', 'nacchere', livello=-32, lato=-0.60, spazio=-10)
    orologio = b.parte('orologio', 'legnetti', livello=-34, lato=0.25, spazio=-8)
    cuore = b.parte('cuore', 'grancassa', livello=-24.5, spazio=-12)
    taiko = b.parte('taiko', 'taiko', livello=-22.5, lato=-0.10, largo=0.8, spazio=-11)
    pelli = b.parte('pelli', 'tom', livello=-25.5, lato=0.40, largo=0.8, spazio=-10)
    timpani = b.parte('timpani', 'timpani', livello=-26, lato=-0.1, spazio=-10)
    piatti = b.parte('piatti', 'percussioni', livello=-34, spazio=-7)

    # i passi: radice, radice, e poi quinto-primo-terzo-secondo, su ogni accordo
    PASSI = {'Do': 'do2 do2 sol2 do3 mib3 re3', 'Do2': 'do2 do2 sol2 sib2 lab2 sol2', 'Lab': 'lab2 lab2 mib3 lab3 do4 sib3', 'Fa': 'fa2 fa2 do3 fa3 lab3 sol3', 'Reb': 'reb2 reb2 lab2 reb3 fa3 mib3',
             'Sol': 'sol2 sol2 re3 sol3 lab3 sol3', 'Sol2': 'sol2 sol2 re3 si2 re3 fa3', 'Mib': 'mib2 mib2 sib2 mib3 sol3 fa3', 'Sib': 'sib2 sib2 fa3 sib2 re3 do3'}
    CORDE = {'Do': 'do4 mib4 sol4 do5', 'Do2': 'do4 mib4 sol4 do5', 'Lab': 'do4 mib4 lab4 do5', 'Fa': 'do4 fa4 lab4 do5', 'Reb': 'reb4 fa4 lab4 reb5', 'Sol': 're4 sol4 si4 re5', 'Sol2': 're4 sol4 si4 fa5',
             'Mib': 'mib4 sol4 sib4 mib5', 'Sib': 're4 fa4 sib4 re5'}

    def passi(battuta, giro, chi, forza=.6, giu=True):
        for i, a in enumerate(giro.split()):
            n = PASSI[a].split()
            riga = f"{n[0]}:.5/a -:.5 {n[1]}:.5/s {n[2]}:.5/s -:.5 {n[3]}:.5/s {n[4]}:.5/s {n[5]}:.5/s"
            for p in chi:
                basso = p is bassi and giu and min(altezza(x) for x in n) >= 41
                p.scrivi(battuta + i, f"%{int(forza * 100)} " + riga, ottava=-1 if basso else 0, quanto=1.0 + .06 * (i % 4 == 3))

    CORSA, CORSA2, ACC = '0 2 1 2 3 2 1 2 0 2 1 2 3 1 2 1', '0 1 2 3 2 1 2 1 0 2 3 2 1 2 3 2', [1, .55, .6, .9, .55, .6, .85, .55, .9, .55, .6, .9, .55, .75, .8, .6]

    def corsa(battuta, giro, forza=.55, chi=None):
        for i, a in enumerate(giro.split()):
            v = arpeggio([CORDE[a]], CORSA if i % 2 == 0 else CORSA2, .25, forza, ACC, dura=.24)
            for p in chi or (secondi, viole):
                p.scrivi(battuta + i, v, ottava=-1 if p is viole and altezza(CORDE[a].split()[0]) >= 62 else 0, quanto=1.0 + .02 * i)

    # 1-8 · i passi, da soli. Lumi che tremano
    A = 'Do Do2 Do Do2 Lab Fa Do Sol2'
    passi(1, A, (celli,), .50)
    passi(1, A, (bassi,), .46)
    LUMI_DO, LUMI_RE, LUMI_LAB, LUMI_FA, LUMI_SOL, LUMI_REB, LUMI_MIB = 'sol5 do6 re6 mib6 sol6', 'sol5 do6 re6 sol6', 'sol5 do6 mib6 lab6 sib5', 'fa5 lab5 do6 sol6 fa6', 'sol5 si5 re6 fa6 sol6', 'fa5 lab5 do6 reb6 fa6', 'sib5 mib6 fa6 sol6 sib6'
    lumi.scrivi(1, fiammelle('uno', [LUMI_DO] * 4 + [LUMI_LAB, LUMI_FA, LUMI_DO, LUMI_SOL], (3, 4, 3, 5), forza=.55))
    lumi2.scrivi(1, fiammelle('due', ['do6 re6 sol5 mib6'] * 4 + ['do6 mib6 sol5', 'do6 lab5 fa6', 'do6 sol5 re6', 're6 sol5 si5'], (2, 3), forza=.5))
    tappeto.scrivi(1, "%30 do4+sol4:16 | %36 do4+mib4:4 | do4+fa4:4 | do4+sol4:4 | si3+fa4:4", forza=.32)
    cuore.scrivi(1, ritmo('7..5.... 6..4....', 'do2', passo=.5, forza=.8, volte=4))
    OSSA1, OSSA2 = '....5..3 ..4.....', '..3.5..4 ....4.32'
    ossa.scrivi(1, "-:2 %50 sol5:.5 -:1 do6:.5 | -:4 | -:2 sol5:.5 -:1 mib6:.5 | re6:.5 -:1.5 do6:.5 -:.5 sol5:.5 lab5:.5 | -:2 lab5:.5 -:1 do6:.5 | -:4 | -:2 sol5:.5 -:1 do6:.5 | si5:.5 re6:.5 -:1 sol5:.5 -:.5 fa5:.5 re5:.5")
    nacchere.scrivi(1, ritmo(OSSA1 + OSSA2, 40, passo=.5, forza=.8, volte=2))
    orologio.scrivi(1, ritmo('5.3.4.3.', 84, passo=.5, forza=.7, volte=8))
    # 9-16 · qualcuno piange, più avanti nel corridoio
    B = 'Do Lab Fa Sol Do Lab Reb Do2'
    passi(9, B, (celli, bassi), .56)
    LAMENTO = ("%62 sol4:1.5 do5:.5 mib5~re5:2 | %58 do5 re5:.5 do5:.5 lab4 do5 | %62 fa4 lab4:.5 do5:.5 fa5 mib5 | %56 re5:3 ' - | "
               "%68 mib5:1.5 fa5:.5 sol5 lab5/m | %66 sol5:2 fa5:.5 mib5:.5 do5 | %68 reb5:1.5/a mib5:.5 fa5 reb5 | %60 do5:3/m ' -")
    viella.scrivi(9, LAMENTO)
    b.canta(('viella', 9, 16))
    lumi.scrivi(9, fiammelle('tre', [LUMI_RE, LUMI_LAB, LUMI_FA, LUMI_SOL, LUMI_DO, LUMI_LAB, LUMI_REB, LUMI_DO], (2, 2, 2, 4), forza=.45))
    pizzichi.scrivi(9, "%48 -:1 do3+sol3:.5 -:1.5 do3+sol3:.5 -:.5 | -:1 do3+mib3:.5 -:1.5 do3+mib3:.5 -:.5 | -:1 do3+lab3:.5 -:1.5 do3+lab3:.5 -:.5 | -:1 si2+sol3:.5 -:1.5 re3+sol3:.5 -:.5 | "
                       "-:1 do3+sol3:.5 -:1.5 mib3+sol3:.5 -:.5 | -:1 do3+mib3:.5 -:1.5 do3+lab3:.5 -:.5 | -:1 reb3+lab3:.5 -:1.5 fa3+lab3:.5 -:.5 | -:1 do3+sol3:.5 -:1.5 mib3+sol3:.5 -:.5")
    tappeto.scrivi(9, "%38 do4+sol4:4 | do4+mib4:4 | do4+fa4:4 | si3+re4:4 | do4+sol4:4 | do4+mib4:4 | reb4+fa4:4 | do4+mib4:4")
    cuore.scrivi(9, ritmo('7..5.... 6..4....', 'do2', passo=.5, forza=.85, volte=4))
    taiko.scrivi(13, ritmo('6..3..4. 6..4.33. 6..4..4. 6.4.5566', 're3', passo=.5, forza=.8))
    nacchere.scrivi(9, ritmo('....4... ..4.....', 40, passo=.5, forza=.8, volte=4))
    orologio.scrivi(9, ritmo('5.3.4.3.', 84, passo=.5, forza=.6, volte=8))
    flauto.scrivi(12, "-:3 %44 sol5:.5 lab5:.5 | sol5:1.5 -:2.5 | -:4 | -:4 | -:2 %46 mib6:.5 re6:.5 do6:1", quanto=.9)
    # 17-24 · i guardiani si muovono
    C = 'Do Lab Fa Do2 Do Mib Fa Sol'
    passi(17, C, (celli, bassi), .72)
    corsa(17, C, .50)
    GUARDIA = "%76 do4:1.5/a do4:.5 mib4 re4 | %72 do4 lab3 sol3:2 | %76 fa3:1.5/a lab3:.5 do4 reb4 | %72 do4:2.5 -:1.5 | %80 sol4:1.5/a fa4:.5 mib4 re4 | %78 mib4 fa4 sol4:2 | %84 lab4:1.5/a sol4:.5 fa4 mib4 | %80 re4:2 sol4:1.5 -:.5"
    corni.scrivi(17, GUARDIA)
    tromboni.scrivi(17, GUARDIA, ottava=-1, quanto=.95)
    b.canta(('corni', 17, 24))
    tuba.scrivi(17, "%60 do2:3 -:1 | lab1:3 -:1 | fa1:3 -:1 | do2:3 -:1 | do2:3 -:1 | mib2:3 -:1 | fa1:3 -:1 | sol1:3 -:1")
    viella.scrivi(20, "-:2 %60 sol5:1.5/m -:.5 | -:4 | -:4 | -:4 | -:2 %62 fa5:.5 sol5:.5 lab5:.5 si5:.5")
    TAMB, TAMB2, TAMB3 = '8..4.5..7..4.44.', '8..4.5..7.5.5.66', '8..5.5.68..5.5.7'
    taiko.scrivi(17, ritmo(TAMB + TAMB + TAMB + TAMB2, 're3', passo=.25, forza=.9, volte=2))
    pelli.scrivi(17, ritmo('....5..3....5.33' + '....5..3....5.33' + '....5..3....5.33' + '....5.3.4.5.5667', 'mi4', passo=.25, forza=.85, volte=2))
    cuore.scrivi(17, ritmo('8..6....', 'do2', passo=.5, volte=8))
    nacchere.scrivi(17, ritmo('..4...4...4.4.4.', 40, passo=.25, forza=.8, volte=8))
    lumi.scrivi(17, fiammelle('quattro', [LUMI_DO, LUMI_LAB, LUMI_FA, LUMI_DO, LUMI_DO, LUMI_MIB, LUMI_FA, LUMI_SOL], (2, 3), forza=.5))
    piatti.scrivi(17, ritmo('6', 57, passo=1)).scrivi(21, ritmo('4', 57, passo=1))
    timpani.scrivi(17, "%66 do3 -:2 sol2:.5 sol2:.5 | lab2 -:3 | fa2 -:2 do3 | do3 -:2 sol2 | do3 -:2 sol2:.5 sol2:.5 | mib3 -:3 | fa2 -:2 fa2 | sol2 sol2:.5 sol2:.5 %60>84 sol2:2/f")
    # 25-32 · il lamento diventa un canto: gli archi, un'ottava più su
    D = 'Do Lab Fa Sol Do Lab Reb Sol2'
    passi(25, D, (celli, bassi), .76)
    corsa(25, D, .52, (viole,))
    violini.scrivi(25, "%78 sol5:1.5 do6:.5 mib6~re6:2 | %74 do6 re6:.5 do6:.5 lab5 do6 | %80 fa5 lab5:.5 do6:.5 fa6 mib6 | %76 re6:3 sol5 | %86 mib6:1.5 fa6:.5 sol6:1.5/a fa6:.5 | %82 mib6:2 do6 lab5 | %84 reb6:1.5/a do6:.5 lab5 fa5 | %80 sol5 si5 re6 fa6")
    b.canta(('violini', 25, 32))
    secondi.scrivi(25, "%60 mib4+sol4:4 | mib4+lab4:4 | fa4+lab4:4 | sol4+si4:4 | sol4+do5:4 | mib4+lab4:4 | fa4+lab4:4 | sol4+si4:4", quanto=.8)
    corni.scrivi(25, "%62 sol3+mib4:3 fa4 | mib4:2 lab4:2 | lab3+fa4:3 mib4 | re4:2 sol4:2 | %70 sol4:3 fa4 | mib4:2 lab4:2 | %76 fa4+lab4:3 fa4 | re4+sol4:3.5 -:.5")
    tromboni.scrivi(25, "%58 do3+sol3:4 | lab2+mib3:4 | fa2+do3:4 | sol2+re3:4 | %66 do3+sol3:4 | lab2+mib3:4 | %72 reb3+lab3:4 | sol2+re3:3.5 -:.5")
    coro.scrivi(29, "%60 do4+mib4+sol4:4 | do4+mib4+lab4:4 | %70 reb4+fa4+lab4:4 | %74 re4+sol4+si4:3.5 -:.5")
    taiko.scrivi(25, ritmo(TAMB + TAMB2 + TAMB + TAMB3, 're3', passo=.25, volte=2))
    pelli.scrivi(25, ritmo('....6..3....6.33' + '..3.6..3..3.6.44' + '....6..3....6.33' + '..3.6.4.4.6.6778', 'mi4', passo=.25, forza=.9, volte=2))
    cuore.scrivi(25, ritmo('9..6....', 'do2', passo=.5, volte=8))
    nacchere.scrivi(25, ritmo('..4...4...4.4.44', 40, passo=.25, forza=.9, volte=8))
    piatti.scrivi(25, ritmo('7', 57, passo=1)).scrivi(29, ritmo('6', 57, passo=1)).scrivi(32.75, ritmo('8', 57, passo=1))
    timpani.scrivi(25, "%72 do3 -:2 sol2:.5 sol2:.5 | lab2 -:3 | fa2 -:2 do3 | sol2 -:2 sol2:.5 sol2:.5 | do3 -:2 sol2 | lab2 -:3 | reb3 -:2 lab2 | %66>90 sol2:3.5/f -:.5")
    lumi.scrivi(25, fiammelle('cinque', [LUMI_RE, LUMI_LAB, LUMI_FA, 'si5 re6 fa6', LUMI_DO, LUMI_LAB, LUMI_REB, LUMI_SOL], (3, 2), forza=.55))
    # 33-40 · il vuoto sotto il ponte: i passi si fermano, resta l'orologio. Una voce canta il motivo dal fondo
    voce.scrivi(33, "%58 sol4:2 do5:2 | %62 mib5~re5:4/g | %56 do5:2 lab4:2 | %50 do5:3 ' - | %56 fa4:2 lab4:2 | %62 reb5:3 do5 | %56 do5:2 re5:2 | %60 si4:3.5 -:.5")
    b.canta(('voce', 33, 40))
    bassi.scrivi(33, "%50 lab1:8 | fa1:8 | %54 reb2:8 | sol1:8", quanto=.95)
    tappeto.scrivi(33, "%44 do4+mib4:8 | lab3+do4:8 | lab3+fa4:8 | sol3+do4:4 | sol3+re4:4")
    voci.scrivi(33, "%44 mib4+do5:8 | fa4+lab4:8 | %48 fa4+reb5:8 | %50 sol4+do5:4 | sol4+re5:4")
    lumi.scrivi(33, fiammelle('sei', ['do6 mib6 sib5', 'sol5 do6 sib5 re6', LUMI_FA, LUMI_FA, LUMI_REB, LUMI_REB, LUMI_SOL, LUMI_SOL], (4, 6, 5, 7), forza=.6))
    lumi2.scrivi(33, fiammelle('sette', ['mib6 do6 sib5', 'do6 sol5 re6'] + ['do6 lab5 fa6'] * 2 + ['reb6 lab5 fa6'] * 2 + ['re6 sol5 do6', 're6 sol5 si5'], (3, 4), forza=.55))
    campana.scrivi(33, "%62 lab2:4 | -:4 | %54 fa2:4 | -:4 | %58 reb3:4 | -:4 | %62 sol2:4 | -:4")
    cuore.scrivi(33, ritmo('8..5.... ........ 7..4.... ........ 8..5.... ........ 8..5.... 7..5.5..', 'do2', passo=.5, forza=.9))
    orologio.scrivi(33, ritmo('6.3.5.3.', 84, passo=.5, forza=.9, volte=8))
    vetro.scrivi(34, "-:2 %50 sol5:2 | -:4 | -:4 | -:4 | -:2 fa5:2 | -:4 | -:2 sol5:2")
    ossa.scrivi(36, "-:2 %44 lab5:.5 do6:.5 -:1 | -:4 | -:4 | -:2 %50 sol5:.5 -:.5 re6:.5 -:.5 | si5:.5 -:.5 sol5:.5 -:.5 re5:.5 -:1.5")
    tremolo.scrivi(39, "%40>58 re4+sol4:4 | %58>76 re4+si4:4")
    taiko.scrivi(40, ritmo('....3...4.4.5566', 're3', passo=.25))
    # 41-48 · si ricomincia a camminare, in punta di piedi e poi di corsa
    F = 'Do Do2 Lab Lab Fa Fa Sol Sol2'
    passi(41, F, (liuto,), .62)
    passi(41, F, (pizzichi,), .58)
    passi(45, 'Fa Fa Sol Sol2', (celli, bassi), .66)
    liuto.scrivi(41, "-:4 | -:3 %56 sol4:.5 do5:.5 | -:4 | -:2.5 %58 mib5:.5 re5:.5 do5:.5 | -:4 | -:2.5 %60 lab4:.5 do5:.5 fa5:.5 | -:4 | -:2 %64 si4:.5 re5:.5 fa5:.5 re5:.5")
    flauto.scrivi(41, "%56 sol5:.5 do6:.5 mib6~re6:1.5 -:1.5 | -:4 | %58 lab5:.5 do6:.5 mib6 re6:.5 do6:1.5 | -:4 | %62 fa5:.5 lab5:.5 do6:1 fa6:1 mib6:.5 re6:.5 | do6:2 -:2 | -:4 | -:4")
    b.canta(('flauto', 41, 45))
    corsa(45, 'Fa Fa Sol Sol2', .50)
    tremolo.scrivi(41, "%40 mib4+sol4:8 | mib4+lab4:8 | %46>60 fa4+lab4:8 | %60>84 sol4+si4:8")
    corni.scrivi(44, "-:2 %54 lab3 do4 | fa4:3 - | -:2 %60 do4 fa4 | %66 sol4:3 - | %70 sol3:.5 si3:.5 re4 sol4:1.5 -:.5")
    lumi.scrivi(41, fiammelle('otto', [LUMI_RE, LUMI_DO, LUMI_LAB, LUMI_LAB, LUMI_FA, LUMI_FA, LUMI_SOL, LUMI_SOL], (3, 4), forza=.5))
    orologio.scrivi(41, ritmo('5.3.4.3.', 84, passo=.5, forza=.8, volte=6))
    nacchere.scrivi(41, ritmo('....5..3..4.....' + '..3.5..4....4.32', 40, passo=.25, forza=.8, volte=2)).scrivi(45, ritmo('..4...4...4.4.44', 40, passo=.25, forza=.9, volte=4))
    cuore.scrivi(41, ritmo('8..5....', 'do2', passo=.5, forza=.9, volte=8))
    taiko.scrivi(43, ritmo('5.....3.4....3..', 're3', passo=.25, forza=.8, volte=2)).scrivi(45, ritmo('6..3.4..5..3.33.' + '6..4.4..6..4.44.' + '7..4.5..7..5.55.' + '7.5.6.6.77778899', 're3', passo=.25, forza=.95))
    pelli.scrivi(47, ritmo('....5..3....5.44' + '4.5.5.6.66667788', 'mi4', passo=.25, forza=.9))
    timpani.scrivi(47, "%60 sol2 -:2 sol2 | %60>92 sol2:3.8/f -:.2")
    # 49-56 · qualcuno ha acceso tutti i lumi: il motivo intero, allo scoperto, in maggiore
    G = 'Mib Do Lab Sib Do Lab Fa Sol'
    passi(49, G, (celli, bassi), .82)
    corsa(49, G, .58)
    LUCE = "%86 sib4 mib5/a sol5~fa5:2 | %82 mib5 fa5:.5 sol5:.5 sib5:2 | %84 lab5:1.5/a sol5:.5 fa5 mib5 | %80 fa5:2.5 re5:.5 fa5 | %90 sol5 do6/a mib6~re6:2 | %84 do6 sib5:.5 lab5:.5 sol5:2 | %88 fa5 lab5 do6 fa6 | %92 re6:2/a si5 sol5"
    violini.scrivi(49, LUCE)
    trombe.scrivi(49, "%78 sib3 mib4/a sol4~fa4:2 | %74 mib4 fa4:.5 sol4:.5 sib4:2 | %76 lab4:1.5/a sol4:.5 fa4 mib4 | %72 fa4:2.5 re4:.5 fa4 | %84 sol4 do5/a mib5~re5:2 | %78 do5 sib4:.5 lab4:.5 sol4:2 | %82 fa4 lab4 do5 fa5 | %88 re5:2/a si4 sol4")
    b.canta(('violini', 49, 56))
    corni.scrivi(49, "%74 sol3+mib4:4 | sol3+mib4:2 sol4:2 | lab3+mib4:2 do4+lab4:2 | sib3+fa4:3 re4 | %80 do4+sol4:3 fa4 | mib4+lab4:2 do4+mib4:2 | do4+fa4:2 fa4+lab4:2 | %84 re4+sol4:3.5 -:.5")
    tromboni.scrivi(49, "%72 mib3+sib3:4 | do3+sol3:4 | lab2+mib3:4 | sib2+fa3:4 | %78 do3+sol3:4 | lab2+mib3:4 | fa2+do3:4 | %82 sol2+re3:3.5 -:.5")
    tuba.scrivi(49, "%66 mib2:3.5 -:.5 | do2:3.5 -:.5 | lab1:3.5 -:.5 | sib1:3.5 -:.5 | do2:3.5 -:.5 | lab1:3.5 -:.5 | fa1:3.5 -:.5 | sol1:3.5 -:.5")
    coro.scrivi(49, "%70 mib4+sol4+sib4:4 | mib4+sol4+do5:4 | mib4+lab4+do5:4 | re4+fa4+sib4:4 | %78 mib4+sol4+do5:4 | mib4+lab4+do5:2 mib4+sol4+do5:2 | fa4+lab4+do5:4 | %82 re4+sol4+si4:3.5 -:.5")
    taiko.scrivi(49, ritmo(TAMB3 + TAMB + TAMB3 + TAMB2, 're3', passo=.25, volte=2))
    pelli.scrivi(49, ritmo('..4.7..4..4.7.44' + '..4.7..4..4.7.55' + '..4.7..4..4.7.44' + '..4.7.5.5.7.7788', 'mi4', passo=.25, forza=.95, volte=2))
    cuore.scrivi(49, ritmo('9..7..5.', 'do2', passo=.5, volte=8))
    nacchere.scrivi(49, ritmo('..5...5...5.5.55', 40, passo=.25, volte=8))
    lumi.scrivi(49, fiammelle('nove', [LUMI_MIB, LUMI_DO, LUMI_LAB, 'sib5 re6 fa6 sib6', LUMI_RE, 'do6 mib6 sib5 mib5', LUMI_FA, LUMI_SOL], (6, 7), forza=.75))
    piatti.scrivi(49, ritmo('8', 57, passo=1)).scrivi(53, ritmo('7', 57, passo=1)).scrivi(56, ritmo('5', 57, passo=1))
    timpani.scrivi(49, "%80 mib3 -:2 sib2:.5 sib2:.5 | do3 -:2 sol2 | lab2 -:2 lab2 | sib2 -:2 fa2:.5 fa2:.5 | do3 -:2 sol2:.5 sol2:.5 | lab2 -:3 | fa2 -:2 do3 | sol2 sol2 %76>90 sol2:1.5/f -:.5")
    # 57-64 · si passa oltre: i guardiani brontolano, i lumi si spengono dietro, tornano i passi
    passi(57, 'Do Do2 Lab Fa', (celli, bassi), .66)
    passi(61, 'Do Do2', (celli, bassi), .56)
    passi(63, 'Do Do2', (celli, bassi), .50)
    corsa(57, 'Do Do2 Lab Fa', .40, (viole,))
    tromboni.scrivi(57, "%64 do3:1.5/a do3:.5 mib3 re3 | do3:2.5 -:1.5 | %56 lab2:1.5/a do3:.5 mib3 reb3 | do3:2.5 -:1.5")
    corni.scrivi(58, "-:2 %52 sol3 lab3 | -:4 | -:2 %46 do4 reb4 | do4:3 -")
    viella.scrivi(59, "-:2 %58 sol5:.5 fa5:.5 mib5 | %54 fa5:1.5 do5:.5 ' -:2 | -:4 | -:2 %50 sol4 do5 | %52 mib5~re5:3/m -")
    taiko.scrivi(57, ritmo(TAMB + '6..3.4..5..3.33.' + '6..3.4..5..3....' + '5.....3.4....3..', 're3', passo=.25, forza=.85))
    pelli.scrivi(57, ritmo('....5..3....5.33' + '....4..2....4...', 'mi4', passo=.25, forza=.8))
    cuore.scrivi(57, ritmo('8..5.... 7..4....', 'do2', passo=.5, forza=.85, volte=4))
    nacchere.scrivi(57, ritmo('..4...4...4.4.4.' + '..4...4...4.....', 40, passo=.25, forza=.8)).scrivi(59, ritmo(OSSA1 + OSSA2, 40, passo=.5, forza=.8)).scrivi(61, ritmo(OSSA1 + OSSA2, 40, passo=.5, forza=.8))
    ossa.scrivi(60, "-:2 %48 sol5:.5 lab5:.5 -:1 | -:2 sol5:.5 -:1 do6:.5 | -:4 | -:2 sol5:.5 -:1 mib6:.5 | re6:.5 -:.5 lab5:.5 -:.5 sol5:.5 -:1.5")
    tappeto.scrivi(57, "%40 do4+sol4:8 | do4+mib4:4 | do4+fa4:4 | %32 do4+sol4:16")
    lumi.scrivi(57, fiammelle('dieci', [LUMI_DO, LUMI_DO, LUMI_LAB, LUMI_FA] + [LUMI_DO] * 4, (4, 3, 3, 4), forza=.5))
    lumi2.scrivi(59, fiammelle('undici', ['do6 mib6 sol5', 'do6 lab5 fa6'] + ['do6 re6 sol5 mib6'] * 4, (2, 3), forza=.5))
    orologio.scrivi(59, ritmo('5.3.4.3.', 84, passo=.5, forza=.7, volte=6))
    campana.scrivi(57, "%52 do3:4")
    return b


# ------------------------------------------------------------------ la Forgia del Drago Addormentato
def forgia():
    """La Forgia: anello in sette (due, due, tre). Il motivo è il ritmo del martello, e tre incudini accordate se lo passano; sopra, un
    canto di lavoro negli ottoni, che lascia sempre l'ultima parola al ferro. Sotto, ogni quattro battute, il respiro di chi dorme."""
    b = Brano('forgia', 'Due, due, tre', 72, tempo=7, giro=True, respiro=[(1, 236.25), (72, 236.25)],      # 128 secondi esatti
              sala=dict(t60=((125, 2.2), (500, 2.2), (2000, 1.8), (8000, 0.8)), durata=4.0, anticipo=0.035, cresce=0.030, taglio=220.0), aria=1.0)
    # il ferro si deve sentire anche quando cantano tutti: più il coro è pieno, più si batte forte
    piu = lambda *q: [x for a, z, v in zip((1, 9, 17, 25, 41, 49, 57, 65), (9, 17, 25, 41, 49, 57, 65, 73), q) for x in ((a, v), (z - .5, v))]
    ferro1 = b.parte('incudine_grande', 'incudine', livello=-27.5, lato=-0.70, spazio=-7, curva=piu(0, 0, 4, 0, 2, 4, 5, 0))
    ferro2 = b.parte('incudine_media', 'incudine', livello=-28.5, lato=0.05, spazio=-7, curva=piu(0, 3, 2, 0, 2, 4, 5, 0))
    ferro3 = b.parte('incudine_piccola', 'incudine', livello=-30, lato=0.72, spazio=-6, curva=piu(0, 3, 5, 0, 3, 6, 6.5, 0))
    corni = b.parte('corni', 'corni', livello=-20.5, lato=0.24, spazio=-9, curva=[(1, 0), (8.9, 0), (9, 2), (16.9, 2), (17, -1.5), (24.9, -1.5), (25, 0), (73, 0)])
    tromboni = b.parte('tromboni', 'tromboni', livello=-21.5, lato=-0.20, spazio=-10)
    trombe = b.parte('trombe', 'trombe', livello=-21.5, lato=0.06, spazio=-8, eq=[('ripiano_alto', 3500, .7, -2)], curva=[(1, 0), (16.9, 0), (17, 2.5), (24.9, 2.5), (25, 0), (56.9, 0), (57, 4), (64.9, 4), (65, 2.5), (73, 2.5)])
    tuba = b.parte('tuba', 'tuba', livello=-26, spazio=-11)
    violini = b.parte('violini', 'archi_canto', livello=-20.5, lato=-0.28, largo=0.8, spazio=-10, curva=[(1, 0), (56.9, 0), (57, -3), (73, -3)])
    violoncello = b.parte('violoncello', 'violoncello', livello=-20.5, lato=0.08, spazio=-7)
    secondi = b.parte('secondi', 'secondi_svelti', livello=-26, lato=-0.42, largo=0.6, spazio=-12)
    viole = b.parte('viole', 'viole_svelte', livello=-26, lato=0.38, largo=0.6, spazio=-12)
    celli = b.parte('celli', 'celli_svelti', livello=-22, lato=0.14, largo=0.7, spazio=-13)
    bassi = b.parte('bassi', 'bassi_svelti', livello=-22.5, spazio=-14)
    liuto = b.parte('liuto', 'liuto', livello=-25.5, lato=0.48, spazio=-11)
    soffi = [(k * 4 + q, v) for k in range(18) for q, v in ((1.0, -13), (2.6, 0), (3.0, -1), (4.9, -13))]
    mantice = b.parte('mantice', 'bassi_tremolo', livello=-27, spazio=-9, curva=soffi)
    respiro = b.parte('respiro', 'tuba', livello=-28, lato=-0.1, spazio=-8, curva=soffi, eq=[('basso', 700, .7)])
    tremolo = b.parte('tremolo', 'viole_tremolo', livello=-29.5, lato=0.25, spazio=-8)
    coro = b.parte('coro', 'coro', livello=-24.5, largo=1.2, spazio=-7)
    arpa = b.parte('arpa', 'arpa', livello=-26.5, lato=-0.25, spazio=-7)
    salterio = b.parte('salterio', 'salterio', livello=-29, lato=0.45, spazio=-7)
    campana = b.parte('campana', 'campana', livello=-27, spazio=-6)
    scintille = b.parte('scintille', 'campanelli', livello=-38, lato=0.35, spazio=-6)
    taiko = b.parte('taiko', 'taiko', livello=-21.5, lato=-0.10, largo=0.8, spazio=-11)
    pelli = b.parte('pelli', 'tom', livello=-25, lato=0.36, largo=0.8, spazio=-10)
    ceppo = b.parte('ceppo', 'grancassa', livello=-23.5, spazio=-12)
    sonagli = b.parte('sonagli', 'percussioni', livello=-36, lato=-0.45, spazio=-9)
    piatti = b.parte('piatti', 'percussioni', livello=-34, spazio=-7)
    timpani = b.parte('timpani', 'timpani', livello=-26, lato=-0.1, spazio=-10)

    def martelli(battuta, quale, volte=1, ogni=1, forza=1.0):
        """Il motivo battuto sul ferro. `tutto` = mi la do-si fra le tre incudini; le altre sono risposte."""
        fig = {'tutto': ("%80 mi5/a -:6", "-:2 %74 la5/a -:4", "-:4 %70 do6/a si5 -"), 'coda': ("-:7", "-:4 %66 la5 -:2", "-:5 %66 do6 si5"), 'due': ("%74 mi5/a -:6", "-:2 %64 la5 -:4", "-:7"),
               'fitto': ("%78 mi5/a -:3 mi5 -:2", "-:2 %72 la5/a - - la5:.5 la5:.5 -", "-:4 %70 do6/a - si5"), 'uno': ("%72 mi5/a -:6", "-:7", "-:7"),
               'corsa': ("%80 mi5/a - - mi5:.5 mi5:.5 -:3", "-:2 %76 la5/a -:2 la5 -", "- %60 do6:.5 do6:.5 -:2 %76 do6/a si5 do6")}[quale]
        for p, riga in zip((ferro1, ferro2, ferro3), fig):
            if set(riga.split()) != {'-:7'}:
                p.scrivi(battuta, riga, volte=volte, ogni=ogni, quanto=forza)

    GIRO = {'La': 'la2/a la2/s la2/a mi3/s do3/a si2/s sol2/s', 'La2': 'la2/a mi3/s la2/a la3/s sol3/a mi3/s si2/s', 'Fa': 'fa2/a fa2/s fa2/a do3/s la2/a sol2/s mi2/s', 'Sol': 'sol2/a sol2/s sol2/a re3/s si2/a la2/s fa2/s',
            'Mi': 'mi2/a mi2/s mi2/a si2/s sol2/a fa#2/s re2/s', 'Re': 're2/a re2/s re2/a la2/s fa2/a mi2/s do2/s', 'Do': 'do3/a do3/s do3/a sol2/s mi3/a re3/s si2/s', 'Sib': 'sib2/a sib2/s sib2/a fa2/s re3/a do3/s la2/s',
            'Mi7': 'mi2/a mi2/s sol#2/a si2/s re3/a do3/s si2/s'}
    CORDE = {'La': 'la4 do5 mi5 la5', 'La2': 'la4 do5 mi5 la5', 'Fa': 'la4 do5 fa5 la5', 'Sol': 'sol4 si4 re5 sol5', 'Mi': 'sol4 si4 mi5 sol5', 'Re': 'la4 re5 fa5 la5', 'Do': 'sol4 do5 mi5 sol5', 'Sib': 'sib4 re5 fa5 sib5', 'Mi7': 'sol#4 si4 re5 mi5'}

    def motore(battuta, giro, forza=.7, chi=None):
        for i, a in enumerate(giro.split()):
            for p in chi or (celli, bassi):
                sotto = p is bassi and a not in ('Re', 'Mi', 'Mi7', 'Do')
                p.scrivi(battuta + i, f'%{int(forza * 100)} ' + GIRO[a], ottava=-1 if sotto and min(altezza(x.split('/')[0]) for x in GIRO[a].split()) >= 41 or p is bassi and a == 'Do' and False else 0)

    CORSA, CORSA2 = '0 1 2 1 0 1 2 1 0 1 2 3 2 1', '0 2 1 2 0 2 1 2 3 2 1 2 0 1'
    ACC = [1, .55, .6, .55, .92, .55, .6, .55, .95, .55, .7, .85, .65, .6]

    def corsa(battuta, giro, forza=.55, chi=None):
        for i, a in enumerate(giro.split()):
            v = arpeggio([CORDE[a]], CORSA if i % 2 == 0 else CORSA2, .5, forza, ACC, dura=.48)
            for p in chi or (secondi, viole):
                p.scrivi(battuta + i, v, ottava=-1 if p is viole else 0)

    T1, T2, T3 = '9..37...8.4.3.', '9..37.4.8.4.55', '9.5.8.5.8.6.77'
    P1, P2, P3 = '..4.5...4.6.5.', '..4.5.4.4.6.66', '4.5.6.5.6.6777'

    # 1-8 · il ferro parla per primo. E qualcuno, sotto, respira
    martelli(1, 'tutto'); martelli(2, 'coda', forza=.8); martelli(3, 'tutto', forza=.95); martelli(4, 'due', forza=.8)
    martelli(5, 'tutto'); martelli(6, 'coda', forza=.85); martelli(7, 'fitto', forza=.9); martelli(8, 'corsa', forza=.85)
    mantice.scrivi(1, "%62 la1+mi2:28 | %66 la1+mi2:21 | sib1+fa2:7")
    respiro.scrivi(1, "%60 la1:27 - | la1:21 | sib1:6 -")
    ceppo.scrivi(1, ritmo('9...7...8.....', 'do2', passo=.5, volte=8))
    taiko.scrivi(3, ritmo('5...4...5.....' * 2 + '6...4...6.3...' + '6..34...6.4.3.' + '7..35...6.4.3.' + '7.4.6.5.7.6.77', 're3', passo=.5, forza=.9))
    motore(5, 'La La La Sib', .56)
    tremolo.scrivi(5, "%40>62 la3+mi4:21 | sib3+fa4:7")
    piatti.scrivi(8.5, ritmo('5', 57, passo=1))
    # 9-16 · il canto di lavoro: gli ottoni, poi la risposta del ferro
    CANTO = "%78 mi3:2 la3:2/a do4~si3:3 | %72 la3:2 sol3:2 mi3:3 | %76 mi3:2 la3:2 do4:3/a | %74 re4:4 -:3 | %82 mi4:2/a re4:2 do4:3 | %76 si3:2 do4:2 la3:3 | %78 sol3:2 la3:2 si3:3/a | %74 la3:4 -:3"
    ARMONIA = 'La Mi La2 Re Do Fa Sol La'
    corni.scrivi(9, CANTO)
    tromboni.scrivi(9, CANTO, ottava=-1, quanto=.95)
    b.canta(('corni', 9, 16))
    motore(9, ARMONIA, .70)
    martelli(12, 'coda'); martelli(16, 'coda')
    for i in range(8):
        taiko.scrivi(9 + i, ritmo((T1, T1, T2, T3)[i % 4], 're3', passo=.5, forza=.88))
        pelli.scrivi(9 + i, ritmo((P1, P1, P1, P2)[i % 4], 'mi4', passo=.5, forza=.8))
    ceppo.scrivi(9, ritmo('9...7...8.....', 'do2', passo=.5, volte=8))
    sonagli.scrivi(9, ritmo('..5...5...5.5.', 54, passo=.5, forza=.8, volte=8))
    STACCHI = {'La': 'la3+mi4', 'La2': 'la3+mi4', 'Mi': 'sol3+mi4', 'Re': 'la3+re4', 'Do': 'sol3+mi4', 'Fa': 'la3+fa4', 'Sol': 'si3+re4'}

    def stacchi(battuta, giro, forza=.6, code=None):
        """Il liuto fra un colpo e l'altro; alla fine della frase una discesa svelta."""
        for i, a in enumerate(giro.split()):
            q = STACCHI[a]
            coda = (code or {}).get(i, f'- {q}/s {q}/s')
            liuto.scrivi(battuta + i, f'%{int(forza * 100)} - {q}/s - {q}/s {coda}')

    stacchi(9, ARMONIA, .60, {3: 'la4:.5 fa4:.5 re4:.5 la3:.5 re4', 7: 'la4:.5 mi4:.5 do4:.5 si3:.5 la3'})
    mantice.scrivi(9, "%50 la1+mi2:21 | re2+la2:7 | do2+sol2:7 | fa1+do2:7 | sol1+re2:7 | la1+mi2:7")
    piatti.scrivi(9, ritmo('6', 57, passo=1))
    # 17-24 · seconda strofa: le trombe rispondono da più in alto, gli archi corrono
    CANTO2 = "%80 mi4:2 la4:2/a do5~si4:3 | %76 la4:2 sol4:2 mi4:3 | %80 fa4:2 la4:2 do5:3/a | %78 si4:2 la4:2 re4:3 | %84 mi4:2 sol4:2 do5:3/a | %80 la4:2 do5:2 fa4:3 | %84 sol4:2 si4:2 re5:3/a | %88 mi5:4 -:3"
    ARMONIA2 = 'La Mi Fa Re Do Fa Sol La2'
    trombe.scrivi(17, CANTO2)
    b.canta(('trombe', 17, 24))
    corni.scrivi(17, "%66 mi3+la3:4 la3:3 | sol3+mi4:4 si3:3 | la3+fa4:7 | la3+re4:4 fa4:3 | %70 sol3+mi4:7 | la3+fa4:4 do4:3 | si3+re4:4 sol4:3 | %76 la3+mi4:4 -:3")
    tromboni.scrivi(17, "%64 la2+mi3:7 | mi2+si2:7 | fa2+do3:7 | re3+la3:7 | %70 do3+sol3:7 | fa2+do3:7 | sol2+re3:7 | %76 la2+mi3:4 -:3")
    motore(17, ARMONIA2, .74)
    corsa(17, ARMONIA2, .50)
    martelli(17, 'uno'); martelli(20, 'coda'); martelli(21, 'uno'); martelli(24, 'corsa')
    for i in range(8):
        taiko.scrivi(17 + i, ritmo((T1, T2, T1, T3)[i % 4], 're3', passo=.5, forza=.95))
        pelli.scrivi(17 + i, ritmo((P1, P2, P1, P3)[i % 4], 'mi4', passo=.5, forza=.88))
    ceppo.scrivi(17, ritmo('9...7...8.....', 'do2', passo=.5, volte=8))
    sonagli.scrivi(17, ritmo('..5...5...5.5.', 54, passo=.5, forza=.9, volte=8))
    piatti.scrivi(17, ritmo('7', 57, passo=1)).scrivi(21, ritmo('5', 57, passo=1))
    timpani.scrivi(17, "%74 la2:4 mi3 -:2 | mi3:4 -:3 | fa2:4 do3 -:2 | re3:4 -:3 | do3:4 sol2 -:2 | fa2:4 -:3 | sol2:4 re3 -:2 | la2:2 la2:2 la2 la2 la2")
    # 25-32 · il drago si gira nel sonno: tutto scende, il respiro si fa enorme
    mantice.scrivi(17, "%46 la1+mi2:14 | fa1+do2:7 | re2+la2:7 | do2+sol2:7 | fa1+do2:7 | sol1+re2:7 | la1+mi2:7").scrivi(25, "%90 sib1+fa2:14 | la1+mi2:14 | %92 sol1+re2:14 | mi1+sib1:7 | mi1+si1:7")
    respiro.scrivi(25, "%92 sib1:14 | la1:13 - | %94 sol1:14 | mi1:13 -")
    tromboni.scrivi(25, "%80 sib2+re3+fa3:4/a -:3 | -:4 %66 do3:1.5 re3:1.5 | %82 la2+do3+mi3:4/a -:3 | -:7 | %82 sol2+sib2+re3:4/a -:3 | -:4 %66 la2:1.5 sib2:1.5 | %86 mi2+sib2+re3:4/a -:3 | %78>94 mi2+si2+sol#3:6.5 -:.5")
    tuba.scrivi(25, "%80 sib1:4/a -:3 | -:7 | la1:4/a -:3 | -:7 | sol1:4/a -:3 | -:7 | mi1:4/a -:3 | %84 mi1:6.5 -:.5")
    corni.scrivi(26, "%58>70 re4:2 do4:2 sib3:3/g | -:7 | %60>72 do4:2 si3:2 la3:3/g | -:7 | %64>78 sib3:2 la3:2 sol3:3/g | -:7 | %76>92 sol#3+mi4:6.5 -:.5")
    celli.scrivi(25, "%66 sib2/a -:3 fa2/s la2/s sib2/s | sib2/a -:6 | la2/a -:3 mi3/s sol2/s la2/s | la2/a -:6 | sol2/a -:3 re3/s fa2/s sol2/s | sol2/a -:6 | %76 mi2/a mi2/s sib2/a mi2/s re3/a do3/s sib2/s | %84 mi2/a mi2/s si2/a mi2/s re3/a do3/s si2/s")
    bassi.scrivi(25, "%66 sib1/a -:3 fa1/s la1/s sib1/s | sib1/a -:6 | la1/a -:3 mi2/s sol1/s la1/s | la1/a -:6 | sol1/a -:3 re2/s fa1/s sol1/s | sol1/a -:6 | %76 mi1/a mi1/s sib1/a mi1/s re2/a do2/s sib1/s | %84 mi1/a mi1/s si1/a mi1/s re2/a do2/s si1/s")
    tremolo.scrivi(25, "%50>74 re4+fa4:14 | %50>74 do4+mi4:14 | %54>80 re4+sol4:14 | %70 re4+mi4:7 | %80>94 mi4+sol#4:6.5 -:.5")
    violini.scrivi(27, "-:7 | -:4 %64 mi5 la5 do6 | %70 si5:7/g | -:7 | -:4 %70 sib5 la5 sol5 | %78 mi5:3.5 sol#5:3 -:.5", quanto=.9)
    ceppo.scrivi(25, ritmo('9.....' + '........' + '..............' + '9...7...8.....' + '..............', 'do2', passo=.5, volte=2))
    taiko.scrivi(25, ritmo('9...7...8.....' + '......3.4.4.55' + '9...7...8.....' + '....3.4.4.5566', 're3', passo=.5)).scrivi(29, ritmo('9...7...8.....' + '......3.4.4.55' + T1 + '7.7.7.7.888899', 're3', passo=.5))
    pelli.scrivi(31, ritmo(P1 + '5.5.6.6.777788', 'mi4', passo=.5))
    piatti.scrivi(25, ritmo('8', 57, passo=1)).scrivi(29, ritmo('6', 57, passo=1)).scrivi(32.4, ritmo('6', 57, passo=1))
    martelli(26, 'coda', forza=.6); martelli(30, 'due', forza=.6)
    timpani.scrivi(32, "%60>90 mi3:6.5/f -:.5")
    # 33-40 · dentro il sogno: il canto di lavoro, lentissimo, in un violoncello solo. Un martello lontano non ha mai smesso
    violoncello.scrivi(33, "%62 mi3:4 la3:3 | %70 do4~si3:7/g | %64 la3:4 sol3:3 | %58 fa3:6 ' - | %66 la3:2 re4:2 fa4:3 | %74 mi4:4 re4:3/g | %68 mi4:2 re4:2 si3:3 | %70 si3:3 sol#3:3.5/g -:.5")
    b.canta(('violoncello', 33, 40))
    coro.scrivi(33, "%46 la3+mi4:14 | %50 la3+do4+fa4:14 | %54 la3+re4+fa4:14 | %58 si3+mi4+sol4:7 | si3+mi4+sol#4:7")
    bassi.scrivi(33, "%50 la1:14 | fa1:14 | re2:14 | mi1:14", quanto=.85)
    arpa.scrivi(33, arpeggio(['la2 mi3 la3 mi4 la4 mi5', 'la2 mi3 la3 mi4 si4 mi5', 'fa2 do3 la3 do4 fa4 la4', 'fa2 do3 la3 do4 sol4 la4', 're3 la3 re4 fa4 la4 re5', 're3 la3 re4 la4 re5 mi5', 'mi2 si2 mi3 la3 si3 mi4', 'mi2 si2 mi3 sol#3 si3 mi4'],
                             '0 . 2 3 4 5 3', 1, .44, [1, .6, .7, .7, .8, .9, .6]))
    salterio.scrivi(34, "-:4 %44 mi5 si5 mi6 | -:7 | -:3 %40 la5 mi5 do5 la4 | -:7 | -:4 %46 la5 re6 la6 | -:7 | -:3 %50 si5 sol#5 mi5 si4")
    ferro3.scrivi(33, "%34 -:4 do6 si5 - | -:7 | -:4 do6 si5 - | -:7 | -:4 do6 si5 - | -:7 | %44 -:4 do6 si5 - | %54 -:4 do6 si5 -")
    ferro2.scrivi(37, "%34 -:2 la5 -:4 | -:7 | %44 -:2 la5 -:4 | %54 -:2 la5 -:4")
    ferro1.scrivi(39, "%44 mi5 -:6 | %56 mi5 -:6")
    campana.scrivi(33, "%56 la2:14 | fa2:14 | re3:14 | mi2:14")
    mantice.scrivi(33, "%52 la1+mi2:14 | fa1+do2:14 | re2+la2:14 | mi1+si1:14")
    respiro.scrivi(33, "%56 la1:14 | fa1:13 - | re2:14 | mi1:13 -")
    ceppo.scrivi(33, ritmo('6...5...5.....' + '..............', 'do2', passo=.5, forza=.8, volte=4))
    scintille.scrivi(35, "-:5 %50 mi6:.5 si6:.5 - | -:7 | -:2 la6:.5 mi6:.5 -:4 | -:7 | -:5 si6:.5 sol#6:.5 -")
    # 41-48 · i martelli ripartono, uno alla volta; sul ferro torna il fuoco
    martelli(41, 'uno', 2); martelli(43, 'due', 2); martelli(45, 'tutto', 2); martelli(47, 'fitto'); martelli(48, 'corsa', forza=1.1)
    motore(43, 'La La Fa Sol', .58, (celli,)); motore(45, 'Fa Sol', .56, (bassi,)); motore(47, 'Mi7 Mi7', .72)
    motore(41, 'La La', .50, (celli,))
    liuto.scrivi(41, "%56 la3/a - la3/s mi4/s do4/a si3/s sol3/s | la3/a - la3/s mi4/s sol4/a mi4/s si3/s | %62 la3/a la3/s la3/a mi4/s do4/a si3/s sol3/s | la3/a la4/s la3/a mi4/s sol4/a mi4/s si3/s | "
                     "%66 fa3/a fa3/s fa3/a do4/s la3/a sol3/s mi3/s | sol3/a sol3/s sol3/a re4/s si3/a la3/s fa3/s | %74 mi3/a mi4/s sol#3/a si3/s re4/a do4/s si3/s | mi4/a re4/s si3/a sol#3/s mi3/a si3:.5 re4:.5 mi4")
    corni.scrivi(45, "%56 fa3+do4:7 | sol3+re4:7 | %66 sol#3+re4:7 | %76>90 sol#3+mi4:6.5 -:.5")
    viole.scrivi(45, "%50 do4+la4:7 | re4+si4:7 | %60 si3+sol#4:7 | %70>88 re4+si4:6.5 -:.5")
    ceppo.scrivi(41, ritmo('9...7...8.....', 'do2', passo=.5, volte=8))
    taiko.scrivi(43, ritmo('5...4...5.....' + '5..34...5.3...' + '6..35...6.4.3.' + '6..35.3.6.4.44' + T1 + T3, 're3', passo=.5, forza=.92))
    pelli.scrivi(45, ritmo(P1 + P1 + P2 + P3, 'mi4', passo=.5, forza=.85))
    sonagli.scrivi(45, ritmo('..5...5...5.5.', 54, passo=.5, forza=.8, volte=4))
    mantice.scrivi(41, "%50 la1+mi2:28 | %58 fa1+do2:7 | sol1+re2:7 | mi1+si1:14")
    timpani.scrivi(48, "%50>88 mi3:6.5/f -:.5")
    piatti.scrivi(48.5, ritmo('6', 57, passo=1))
    # 49-64 · tutta la Forgia al lavoro: due strofe, la seconda più in alto
    corni.scrivi(49, CANTO, quanto=1.12)
    tromboni.scrivi(49, CANTO, ottava=-1, quanto=1.1)
    violini.scrivi(49, "%80 la5:4/a mi5:3 | %76 sol5:4 si5:3 | %82 do6:4/a mi6:3 | %80 re6:2 do6:2 la5:3 | %86 sol5:4 mi6:3/a | %82 re6:2 do6:2 la5:3 | %86 si5:2 re6:2 sol6:3/a | %82 mi6:5 -:2")
    b.canta(('violini', 49, 56), ('trombe', 57, 64))
    motore(49, ARMONIA, .80)
    corsa(49, ARMONIA, .54)
    trombe.scrivi(52, "-:4 %80 la4 re5 mi5 | %76 mi5:3 -:4 | -:7 | -:7 | -:4 %82 mi4 la4 si4")
    tuba.scrivi(49, "%66 la1:4 -:3 | mi1:4 -:3 | la1:4 -:3 | re2:4 -:3 | do2:4 -:3 | fa1:4 -:3 | sol1:4 -:3 | la1:4 -:3")
    ALTO = "%88 mi4:2 la4:2/a do5~si4:3 | %84 re5:2 si4:2 sol4:3 | %88 fa4:2 la4:2 do5:3/a | %86 re5:4 la4:3 | %92 la4:2 do5:2 fa5:3/a | %88 mi5:2 re5:2 si4:3 | %92 mi5:4/a re5:3 | %94 si4:2 re5:2 mi5:2.5 -:.5"
    ARMONIA3 = 'La Sol Fa Re Fa Sol Mi7 Mi7'
    trombe.scrivi(57, ALTO)
    violini.scrivi(57, ALTO, ottava=1, quanto=.98)
    corni.scrivi(57, "%80 la3+mi4:7 | si3+re4:7 | la3+do4:4 fa4:3 | la3+re4:4 fa4:3 | %86 la3+do4:4 fa4:3 | si3+re4:4 sol4:3 | %90 si3+mi4:4 sol#4:3 | re4+sol#4:6.5 -:.5")
    tromboni.scrivi(57, "%80 la2+mi3:7 | sol2+re3:7 | fa2+do3:7 | re3+la3:7 | %86 fa2+do3:7 | sol2+re3:7 | %90 mi2+si2+sol#3:7 | mi2+si2+re3:6.5 -:.5")
    tuba.scrivi(57, "%74 la1:6 - | sol1:6 - | fa1:6 - | re2:6 - | fa1:6 - | sol1:6 - | mi1:6 - | mi1:6 -")
    coro.scrivi(57, "%72 la3+mi4+la4:7 | si3+re4+sol4:7 | la3+do4+fa4:7 | la3+re4+fa4:7 | %80 do4+fa4+la4:7 | re4+sol4+si4:7 | %86 re4+mi4+sol#4:7 | re4+sol#4+si4:6.5 -:.5")
    motore(57, ARMONIA3, .84)
    corsa(57, ARMONIA3, .58)
    martelli(49, 'uno'); martelli(52, 'coda'); martelli(53, 'uno'); martelli(56, 'corsa'); martelli(57, 'tutto', forza=.9); martelli(59, 'due', forza=.9); martelli(61, 'tutto', forza=.9); martelli(63, 'fitto'); martelli(64, 'corsa')
    for i in range(16):
        taiko.scrivi(49 + i, ritmo((T1, T2, T1, T3)[i % 4], 're3', passo=.5))
        pelli.scrivi(49 + i, ritmo((P1, P2, P1, P3)[i % 4], 'mi4', passo=.5, forza=.95))
    ceppo.scrivi(49, ritmo('9...7...8...4.', 'do2', passo=.5, volte=16))
    sonagli.scrivi(49, ritmo('..5...5...5.55', 54, passo=.5, volte=16))
    piatti.scrivi(49, ritmo('8', 57, passo=1)).scrivi(53, ritmo('5', 57, passo=1)).scrivi(57, ritmo('8', 57, passo=1)).scrivi(61, ritmo('6', 57, passo=1))
    timpani.scrivi(49, "%80 la2:4 mi3 -:2 | mi3:4 -:3 | la2:4 mi3 -:2 | re3:4 re3 -:2 | do3:4 sol2 -:2 | fa2:4 -:3 | sol2:4 re3 -:2 | la2:2 la2:2 la2 la2 la2 | la2:4 mi3 -:2 | sol2:4 -:3 | fa2:4 do3 -:2 | re3:4 -:3 | fa2:4 do3 -:2 | sol2:4 re3 -:2 | mi3:2 mi3:2 mi3 -:2 | %70>96 mi3:6.5/f -:.5")
    mantice.scrivi(49, "%46 la1+mi2:21 | re2+la2:7 | do2+sol2:7 | fa1+do2:7 | sol1+re2:7 | la1+mi2:14 | sol1+re2:7 | fa1+do2:7 | re2+la2:7 | fa1+do2:7 | sol1+re2:7 | mi1+si1:14")
    # 65-72 · si raffredda: vapore, l'ultimo ferro sull'acqua, e di nuovo quel respiro
    corni.scrivi(65, "%70 mi3:2 la3:2 do4~si3:3 | la3:4 -:3 | -:7 | -:7 | %54 mi3:2 la3:2 do4:3 | si3:6 - | -:7 | -:7")
    tromboni.scrivi(65, "%64 mi2:2 la2:2 do3~si2:3 | la2:4 -:3")
    motore(65, 'La La La Sib La La', .62)
    motore(71, 'La Sib', .52)
    martelli(66, 'coda'); martelli(68, 'fitto', forza=.9); martelli(70, 'coda', forza=.8); martelli(72, 'due', forza=.7)
    tremolo.scrivi(65, "%56>40 la3+mi4:21 | sib3+fa4:7 | %40>30 la3+mi4:21 | sib3+fa4:7")
    mantice.scrivi(65, "%62 la1+mi2:21 | sib1+fa2:7 | la1+mi2:21 | sib1+fa2:7")
    respiro.scrivi(65, "%62 la1:21 | sib1:7 | la1:21 | sib1:6 -")
    ceppo.scrivi(65, ritmo('9...7...8.....', 'do2', passo=.5, volte=8))
    taiko.scrivi(65, ritmo(T1 + T1 + '7..35...6.4.3.' + '7..35.3.6.4.44' + '6..34...6.3...' + '5...4...5.....' + '4...3...4.....', 're3', passo=.5))
    pelli.scrivi(65, ritmo(P1 + P1 + '..3.4...3.4...', 'mi4', passo=.5, forza=.8))
    liuto.scrivi(65, "%56 - la3+mi4/s - la3+mi4/s - la3+mi4/s la3+mi4/s | -:7 | - la3+mi4/s - la3+mi4/s - la3+mi4/s la3+mi4/s | -:4 fa4:.5 re4:.5 sib3:.5 fa3:.5 sib3")
    scintille.scrivi(65, "%64 la6:.5 mi6:.5 -:2 do7:.5 la6:.5 -:3 | -:7 | -:3 mi6:.5 si6:.5 -:3 | -:7 | -:5 la6:.5 mi6:.5 -")
    piatti.scrivi(65, ritmo('5', 57, passo=1))
    return b


# ------------------------------------------------------------------ il Giardino della Luna Sommersa
def giardino():
    """Il Giardino: anello, un valzer di notte che non si posa mai. Ogni frase finisce sul secondo grado o sulla dominante, e la frase dopo
    è già cominciata. L'arpa gira a crome, le lucciole sono celesta; a metà lo stagno e la Dama; poi il giro riparte e sale di tono."""
    b = Brano('giardino', 'La Dama non si posa', 128, tempo=3, giro=True, respiro=[(1, 168), (128, 168)],
              sala=dict(t60=((125, 2.2), (500, 2.5), (2000, 2.3), (8000, 1.2)), durata=4.2, anticipo=0.030, cresce=0.028, taglio=230.0), aria=2.0,
              forma=[(1, 0), (96, 0), (98, -1), (112.9, -1), (113.1, 0), (129, 0)])
    viella = b.parte('viella', 'viella', livello=-19.5, lato=0.16, spazio=-9)
    violini = b.parte('violini', 'archi_canto', livello=-19.5, lato=-0.25, largo=0.85, spazio=-9)
    flauto = b.parte('flauto', 'flauto', livello=-20.5, lato=-0.18, spazio=-8)
    voce = b.parte('voce', 'voce_sola', livello=-21, lato=0.05, largo=0.6, spazio=-4, eq=[('ripiano_alto', 3000, .7, -3)])
    violoncello = b.parte('violoncello', 'violoncello', livello=-23, lato=0.20, spazio=-8)
    clarinetto = b.parte('clarinetto', 'clarinetto', livello=-24, lato=0.35, spazio=-9)
    ocarina = b.parte('ocarina', 'ocarina', livello=-23.5, lato=-0.42, spazio=-8, eq=[('ripiano_alto', 3000, .7, -3)])
    corni = b.parte('corni', 'corni', livello=-22.5, lato=0.26, spazio=-7)
    tromboni = b.parte('tromboni', 'tromboni', livello=-24.5, lato=-0.15, spazio=-8)
    arpa = b.parte('arpa', 'arpa', livello=-23.5, lato=-0.34, spazio=-10)
    koto = b.parte('koto', 'koto', livello=-26, lato=0.42, spazio=-10)
    celesta = b.parte('celesta', 'celesta', livello=-27, lato=0.48, spazio=-7)
    lucciole = b.parte('lucciole', 'campanelli', livello=-36, lato=-0.55, spazio=-6)
    vetro = b.parte('vetro', 'vetro', livello=-32, lato=0.30, spazio=-4)
    pizzichi = b.parte('pizzichi', 'viole_pizzicate', livello=-26, lato=0.22, largo=0.7, spazio=-10)
    pizzichi2 = b.parte('pizzichi_alti', 'secondi_pizzicati', livello=-27.5, lato=-0.38, largo=0.7, spazio=-10)
    bassi = b.parte('bassi', 'bassi_pizzicati', livello=-23, lato=0.04, largo=0.5, spazio=-13)
    celli = b.parte('celli', 'celli_pizzicati', livello=-24.5, lato=0.14, largo=0.6, spazio=-12)
    fondo = b.parte('fondo', 'bassi', livello=-27.5, spazio=-10)
    tappeto = b.parte('tappeto', 'viole', livello=-28.5, lato=0.18, spazio=-8)
    secondi = b.parte('secondi', 'secondi', livello=-28.5, lato=-0.32, spazio=-8)
    coro = b.parte('coro', 'coro', livello=-25.5, largo=1.2, spazio=-6)
    campana = b.parte('campana', 'campana', livello=-27, lato=-0.1, spazio=-5)
    taiko = b.parte('taiko', 'taiko', livello=-23, lato=-0.08, largo=0.8, spazio=-11)
    pelli = b.parte('pelli', 'tom', livello=-28, lato=0.36, largo=0.8, spazio=-10)
    legnetti = b.parte('legnetti', 'legnetti', livello=-32, lato=-0.50, spazio=-10)
    sonagli = b.parte('sonagli', 'percussioni', livello=-35, lato=0.40, spazio=-9)
    triangolo = b.parte('triangolo', 'percussioni', livello=-39, lato=-0.30, spazio=-6)
    timpani = b.parte('timpani', 'timpani', livello=-25.5, lato=-0.1, spazio=-10)
    piatti = b.parte('piatti', 'percussioni', livello=-34, spazio=-7)

    # accordo: (basso, l'altro basso, sei corde dell'arpa, coppia di mezzo, coro)
    C = {'mi': ('mi2', 'si2', 'mi3 si3 mi4 sol4 si4 mi5', 'sol3+mi4', 'mi4+sol4+si4'), 'mi9': ('mi2', 'si2', 'mi3 si3 fa#4 si4 mi5 fa#5', 'si3+mi4', 'mi4+fa#4+si4'),
         'do': ('do2', 'sol2', 'do3 sol3 mi4 sol4 do5 mi5', 'sol3+mi4', 'mi4+sol4+do5'), 'do7': ('do2', 'sol2', 'do3 sol3 mi4 sol4 si4 mi5', 'sol3+mi4', 'mi4+sol4+si4'),
         'sol': ('sol2', 're3', 'sol2 re3 si3 re4 sol4 si4', 'si3+re4', 're4+sol4+si4'), 'la': ('la2', 'mi3', 'la2 mi3 do4 mi4 la4 do5', 'la3+do4', 'mi4+la4+do5'), 'la9': ('la2', 'mi3', 'la2 mi3 la3 mi4 si4 mi5', 'la3+mi4', 'mi4+la4+si4'),
         'si': ('si2', 'fa#2', 'si2 fa#3 la3 re#4 fa#4 la4', 'la3+re#4', 're#4+fa#4+la4'), 're/fa': ('fa#2', 'la2', 'fa#2 re3 la3 re4 fa#4 la4', 'la3+re4', 're4+fa#4+la4'),
         'fa#': ('fa#2', 'do3', 'fa#2 do3 la3 do4 mi4 la4', 'do4+mi4', 'mi4+la4+do5'), 're': ('re2', 'la2', 're3 la3 re4 fa#4 la4 re5', 'la3+fa#4', 're4+fa#4+la4'),
         're7': ('re2', 'la2', 're3 la3 do4 fa#4 la4 re5', 'do4+fa#4', 're4+fa#4+do5'), 'sim': ('si2', 'fa#2', 'si2 fa#3 re4 fa#4 si4 re5', 'fa#3+re4', 're4+fa#4+si4'),
         'fa': ('fa2', 'do3', 'fa2 do3 la3 mi4 la4 si4', 'la3+mi4', 'mi4+la4+do5'), 'mib': ('mib2', 'sib2', 'mib3 sib3 sol4 sib4 re5 sol5', 'sol3+mib4', 'sol4+sib4+re5')}
    GIRI = ('0 1 2 3 4 5', '0 2 4 5 4 2', '0 1 3 2 4 3', '0 3 2 4 3 5')
    ACC = [1, .58, .70, .62, .80, .62]

    def valzer(battuta, accordi, arpe=.5, basso=.6, coppie=.5, alti=0.0, corde=0.0, voci_=0.0, su=0, emiolia=()):
        """L'accompagnamento: il basso sul primo tempo, le coppie sugli altri due, l'arpa a crome (un giro diverso a ogni battuta). Dove c'è
        `emiolia`, due battute diventano tre passi da due: il giro inciampa e riprende."""
        for i, nome in enumerate(accordi.split()):
            q, (f, g, corda, coppia, canto) = battuta + i, C[nome]
            if arpe:
                (koto if i % 8 in (6, 7) else arpa).scrivi(q, alza(arpeggio([corda], GIRI[(i * 3 + i // 4) % 4], .5, arpe, ACC), su), quanto=1.0 + .10 * (i % 4 == 3))
            if basso:
                giu = alza(f'{f}:2 {g}:1' if i % 4 == 3 else f'{f}:3', su, 3, basso)
                bassi.scrivi(q, giu)
                celli.scrivi(q, giu, ottava=1 if altezza(f) + su < 41 else 0, quanto=.85)
            if coppie:
                if i in emiolia:
                    pizzichi.scrivi(q, alza(f'- - {coppia}/s', su, 3, coppie))
                elif i - 1 in emiolia:
                    pizzichi.scrivi(q, alza(f'- {coppia}/s -', su, 3, coppie))
                else:
                    pizzichi.scrivi(q, alza(f'- {coppia}/s {coppia}/s', su, 3, coppie))
            if alti:
                a, z = canto.split('+')[-2:]
                pizzichi2.scrivi(q, alza(f'- {a}+{z}/s {a}+{z}/s' if i % 2 == 0 else f'- {a}+{z}/s {a}:.5/s {z}:.5/s', su, 3, alti))
            if corde:
                tappeto.scrivi(q, alza(f'{coppia}:3', su, 3, corde))
                secondi.scrivi(q, alza(f"{canto.split('+')[-1]}:3", su, 3, corde * .9))
            if voci_:
                coro.scrivi(q, alza(f'{canto}:3', su, 3, voci_))

    def passo(battuta, quante, disegni, forza, pelle=None, son=None):
        for i in range(quante):
            taiko.scrivi(battuta + i, ritmo(disegni[i % len(disegni)], 're3', passo=.5, forza=forza))
            if pelle:
                pelli.scrivi(battuta + i, ritmo(pelle[i % len(pelle)], 'mi4', passo=.5, forza=forza))
            if son:
                sonagli.scrivi(battuta + i, ritmo(son[i % len(son)], 70, passo=.5, forza=forza))

    VALZER1 = ("%62 si4 mi5:2/a | %66 sol5~fa#5:3 | %60 mi5 fa#5 sol5 | %66 si5:2 la5 | %62 sol5:2 mi5 | %70 do6:3/m | %64 si5:2 la5 | %58 fa#5:3 ' | "
               "%64 si4 mi5:2/a | %68 sol5~fa#5:3 | %66 la5 si5 do6 | %76 mi6:2/a re6 | %70 do6:2 si5 | %66 la5:2 fa#5 | %62 sol5 fa#5 re#5 | %60 fa#5:3 '")
    ARM1 = 'mi mi9 do sol do la mi si mi re/fa la do la fa# si si'
    # 1-16 · si gira piano: arpa, lucciole, e il motivo che passa in alto senza fermarsi
    ARM0 = 'mi mi9 do do la la si si mi mi9 do sol la fa# si si'
    valzer(1, ARM0, .46, .50, .42)
    celesta.scrivi(1, "%56 si5 mi6:2 | sol6 fa#6:2 | -:3 | - sol5 si5 | -:3 | -:3 | %50 si5 la5 fa#5 | re#5:2 - | %58 si5 mi6:2 | sol6 fa#6:2 | -:3 | - re6 si5 | do6 mi6:2 | -:3 | %54 fa#6 re#6 si5 | la5 fa#5 re#5")
    flauto.scrivi(5, "%56 mi5 la5:2 | %60 do6~si5:3 | %54 la5:3 ' | -:3")
    flauto.scrivi(13, "%58 la5 do6:2 | %62 mi6:2 re6 | %58 do6:2 si5 | %54 la5 si5 re#6 '")
    lucciole.scrivi(1, fiammelle('giardino uno', ['si5 mi6 sol6', 'fa#6 si5 sol6', 'mi6 sol6 do6', 'sol6 mi6', 'mi6 la5 do6', 'do6 mi6', 'fa#6 la5', 're#6 fa#6'] * 2, (1, 0, 2, 1), .5, .5, 3))
    tappeto.scrivi(1, "%30 sol3+mi4:6 | sol3+mi4:6 | la3+do4:6 | la3+re#4:6 | sol3+mi4:6 | sol3+mi4:3 | si3+re4:3 | la3+do4:3 | do4+mi4:3 | la3+re#4:6", forza=.32)
    passo(1, 16, ('5....3', '4..2..'), .62, None, ('..3.3.', '..3.33'))
    triangolo.scrivi(1, ritmo('5.. ... ... ...', 81, passo=1, volte=4))
    # 17-32 · la viella balla da sola
    valzer(17, ARM1, .52, .60, .52, corde=.36)
    viella.scrivi(17, VALZER1)
    b.canta(('viella', 17, 32))
    celesta.scrivi(20, "- %48 re6 si5 | -:3 | - mi6 do6 | -:3 | - la5 re#6 | -:3 | -:3 | -:3 | - sol6 mi6 | -:3 | - do6 la5 | -:3 | %54 re#6 fa#6 si6")
    passo(17, 16, ('6..3.4', '5..2.3', '6..3.4', '5..3.3'), .75, ('....3.', '..3.4.'), ('..4.4.', '..4.44'))
    triangolo.scrivi(17, ritmo('6.. ... ... ...', 81, passo=1, volte=4))
    lucciole.scrivi(17, fiammelle('giardino due', ['si5 mi6 sol6', 'fa#6 si5', 'mi6 sol6', 'sol6 si5', 'mi6 sol5', 'mi6 la5', 'sol6 mi6', 'fa#6 si5'] * 2, (0, 1, 1), .5, .5, 3))
    # 33-48 · gli archi la raggiungono, il flauto le gira intorno
    valzer(33, ARM1, .56, .70, .58, alti=.46, corde=.46, emiolia=(6, 14))
    violini.scrivi(33, VALZER1.replace("'", ''), quanto=1.10)
    b.canta(('violini', 33, 48))
    flauto.scrivi(34, "- %56 si5 re6 | %60 mi6:3 | re6:2 si5 | do6:2 si5 | la5:3 | %56 mi5 fa#5 sol5 | la5 si5 re#6 | %62 mi6:3 | re6:2 la5 ' | -:3 | %56 sol5:3 | mi5:2 re5 | do5 mi5 la5 | %60 si5:2 la5 | si5 do#6 re#6")
    corni.scrivi(33, "%46 sol3+mi4:6 | mi4:3 | re4:3 | mi4:3 | %52 do4:3 | si3:3 | la3:3 | %50 sol3+mi4:3 | la3+re4:3 | do4+mi4:3 | %56 do4+sol4:3 | do4+mi4:3 | la3+mi4:3 | la3+re#4:6")
    passo(33, 16, ('7..4.5', '6..3.4', '7..4.5', '6..4.55'[:6]), .85, ('..4.5.', '..4.54'), ('..5.5.', '..5.55'))
    triangolo.scrivi(33, ritmo('7.. ... 5.. ...', 81, passo=1, volte=4))
    timpani.scrivi(33, "%56 mi2:3 | -:3 | do3:3 | -:3 | do3:3 | la2:3 | -:3 | si2:2 si2 | mi2:3 | -:3 | la2:3 | -:3 | la2:3 | fa#2:3 | %64 si2 si2 si2 | si2:2.6/f -:.4".replace('mi2', 'mi3'))
    piatti.scrivi(33, ritmo('4', 57, passo=1))
    # 49-64 · le lucciole: legni in punta di piedi, a due contro tre
    ARM2 = 'sol sol la re sol re/fa re7 sol mi sim do sol la mi fa# si'
    valzer(49, ARM2, .42, .54, .50, emiolia=(4, 12))
    clarinetto.scrivi(49, "%64 re5/s sol5:.5/s la5:.5/s si5/s | %60 la5/s sol5/s re5/s | %64 mi5/s la5:.5/s si5:.5/s do6/s | %60 si5/s la5/s fa#5/s | -:3 | -:3 | %64 si5 la5:.5/s sol5:.5/s fa#5/s | sol5:2/m - | "
                          "-:3 | -:3 | %68 mi6/s re6:.5/s do6:.5/s si5/s | %64 re6/s si5/s sol5/s | -:3 | -:3 | %66 la5/s do6/s mi6/s | re#6:2/a -")
    ocarina.scrivi(53, "%62 re6/s si5/s sol5/s | do6/s la5/s fa#5/s | -:3 | -:3 | %66 mi6/s si5:.5/s la5:.5/s sol5/s | %62 fa#5/s si5/s re6/s | -:3 | -:3 | %66 do6/s si5:.5/s la5:.5/s mi5/s | %62 sol5/s si5/s mi6/s")
    b.canta(('clarinetto', 49, 52), ('ocarina', 53, 54), ('clarinetto', 59, 60))
    pizzichi2.scrivi(49, "%54 si4/s - re5/s | - si4/s - | do5/s - mi5/s | - do5/s - | re5/s - si4/s | - la4/s - | fa#4/s - la4/s | si4/s - - | mi5/s - si4/s | - fa#4/s - | sol4/s - do5/s | - re5/s - | mi5/s - do5/s | - si4/s - | la4/s - do5/s | re#5/s la4/s fa#4/s")
    lucciole.scrivi(49, fiammelle('giardino tre', ['si5 re6 sol6', 're6 sol6', 'mi6 la5', 'fa#6 la5 re6', 're6 sol6', 'la5 re6 fa#6', 're6 la5', 'sol6 si5', 'mi6 si5 sol6', 'fa#6 re6', 'sol6 mi6', 're6 si5', 'mi6 la5', 'sol6 si5', 'mi6 la5', 'fa#6 si5'], (2, 1, 2, 3), .6, .5, 3))
    legnetti.scrivi(49, ritmo('5..3.4 ..4.3.', 60, passo=.5, forza=.9, volte=8))
    passo(49, 16, ('5....3', '3..3..'), .7, ('..3...', '....3.'), ('..3.3.', '..3.33'))
    triangolo.scrivi(49, ritmo('6.. ... ..5 ...', 81, passo=1, volte=4))
    # 65-80 · lo stagno: la luna è sotto. Il giro continua piano nell'arpa, e la Dama canta a passi lunghi
    ARM3 = 'do7 do7 sim sim la la mi mi9 fa fa do7 do fa# fa# si si'
    valzer(65, ARM3, .36, 0, 0)
    voce.scrivi(65, "%58 mi5:3 | %62 sol5:3 | %56 fa#5:6/g | %58 mi5:2 fa#5 | sol5:2 la5 | %66 si5:6 | %64 la5:3 | %58 mi5:3/g | %60 sol5:6 | %62 fa#5:2 sol5 | %66 la5:2 do6 | %72 si5:3 | %66 la5:2 fa#5")
    violoncello.scrivi(65, "%50 mi3:3 | sol3:3 | fa#3:6/g | mi3:2 fa#3 | sol3:2 la3 | %58 si3:6 | %56 la3:3 | mi3:3/g | %52 sol3:6 | fa#3:2 sol3 | %58 la3:2 do4 | %64 si3:3 | %58 la3:2 fa#3")
    b.canta(('voce', 65, 80))
    fondo.scrivi(65, "%50 do2:6 | si1:6 | la1:6 | mi2:6 | fa1:6 | do2:6 | fa#1:6 | si1:6")
    coro.scrivi(65, "%40 mi4+sol4:6 | re4+fa#4:6 | mi4+la4:6 | mi4+si4:6 | %46 mi4+la4:6 | mi4+sol4:6 | %52 mi4+la4:6 | %58 re#4+fa#4:6")
    tappeto.scrivi(65, "%40 sol3+si3:6 | fa#3+re4:6 | la3+do4:6 | sol3+si3:6 | la3+do4:6 | sol3+do4:6 | %48 la3+do4:6 | la3+re#4:6")
    vetro.scrivi(65, "-:3 | %54 si5:3 | -:3 | re6:3 | -:3 | la5:3 | -:3 | fa#6:3 | -:3 | la5:3 | -:3 | mi6:3 | -:3 | do6:3 | -:3 | re#6:3")
    campana.scrivi(65, "%54 do3:6 | si2:6 | la2:6 | mi3:6 | %50 fa2:6 | do3:6 | fa#3:6 | %56 si2:6")
    lucciole.scrivi(65, fiammelle('giardino quattro', ['si5 mi6 sol6'] * 2 + ['fa#6 si5 re6'] * 2 + ['mi6 la5'] * 2 + ['si5 sol6'] * 2 + ['mi6 la5'] * 2 + ['sol6 mi6'] * 2 + ['mi6 la5'] * 2 + ['si5 re#6'] * 2, (1, 1, 2), .5, .5, 3))
    passo(65, 16, ('6.....', '......', '4..3..', '......'), .8, None, ('..2.2.',))
    # 81-96 · il giro si rialza: i corni chiamano, gli archi salgono un gradino a battuta, e si cambia tono
    valzer(81, 'mi mi9 do do la la9 re re/fa', .48, .56, .48, alti=.36)
    valzer(89, 'mi mi do sol la la re7 re7', .58, .72, .60, alti=.52, corde=.50, voci_=.46, emiolia=(2, 6))
    corni.scrivi(81, "%62 si3 mi4:2/a | sol4 fa#4:2 | -:3 | -:3 | %66 mi4 la4:2/a | do5 si4:2 | -:3 | -:3 | %72 si3 mi4:2/a | sol4 si4:2 | %70 do4+sol4:3 | si3+sol4:3 | %76 do4+mi4:3 | mi4+la4:3 | %80 fa#4+la4:3 | %88 fa#4+do5:2.5 -:.5")
    b.canta(('corni', 81, 82), ('corni', 85, 86))
    violini.scrivi(83, "%52 sol5:2 mi5 | do5:3 | -:3 | -:3 | %56 fa#5:2 re5 | la4:2 re5 | %62 mi5:3 | fa#5:3 | %68 sol5:3 | si5:3 | %74 la5:3 | do6:3 | %82 re6:3 | %88 la5 do6 fa#6")
    flauto.scrivi(84, "%54 mi6:.5 re6:.5 do6 sol5 | -:3 | -:3 | %58 la5:.5 re6:.5 fa#6 re6 | %60 fa#6 mi6:.5 re6:.5 la5 | %62 si5:.5 mi6:.5 sol6 mi6 | si5:3 ' | -:3 | %66 re6:.5 si5:.5 sol5 si5 | %68 do6:.5 mi6:.5 la6:2 ' | -:3 | %72 re6:.5 do6:.5 la5 fa#5 | %76 la5:.5 re6:.5 fa#6:2")
    tromboni.scrivi(89, "%54 mi3+si3:6 | do3+sol3:3 | sol2+re3:3 | %62 la2+mi3:6 | %72 re3+la3:5.5 -:.5")
    passo(81, 8, ('6..3.4', '5..3.3'), .78, ('....3.', '..3.4.'), ('..4.4.', '..4.44'))
    passo(89, 8, ('7..4.5', '6..4.4', '8..5.5', '7.4.55'), .92, ('..4.5.', '..4.55', '..5.5.', '4.5566'), ('..5.5.', '..5.55'))
    timpani.scrivi(89, "%60 mi3:3 | -:3 | do3:3 | sol2:3 | %68 la2:3 | la2:2 la2 | %74 re3 re3 re3 | %60>92 re3:2.7/f -:.3")
    celesta.scrivi(81, "%50 si5 mi6:2 | sol6 fa#6:2 | -:3 | -:3 | mi5 la5:2 | do6 si5:2")
    triangolo.scrivi(81, ritmo('6.. ... 5.. ...', 81, passo=1, volte=4))
    piatti.scrivi(95, ritmo('..5', 57, passo=1))
    # 97-112 · tre semitoni più su, tutti in pista
    valzer(97, ARM1, .64, .82, .66, alti=.60, corde=.62, voci_=.64, su=3, emiolia=(6, 14))
    violini.scrivi(97, alza(VALZER1.replace("'", ''), 3, 3), quanto=1.32)
    viella.scrivi(97, alza(VALZER1, 3, 3), quanto=1.0)
    b.canta(('violini', 97, 112))
    corni.scrivi(97, "%72 sol3+re4:3 | la3+re4:3 | sol3+mib4:3 | sib3+fa4:3 | mib4+sol4:3 | %78 do4+mib4:3 | re4+sol4:3 | do4+fa#4:3 | %76 sib3+sol4:3 | do4+fa4:3 | mib4+sol4:3 | %84 mib4+sib4:3 | %80 sol4+mib4:3 | mib4+do4:3 | %82 do4+fa#4:3 | fa#4+la4:2.6 -:.4")
    tromboni.scrivi(97, "%68 sol2+re3:6 | mib3+sib3:3 | sib2+fa3:3 | mib3+sib3:3 | do3+sol3:3 | sol2+re3:3 | re3+la3:3 | %72 sol2+re3:3 | la2+fa3:3 | do3+sol3:3 | %78 mib3+sib3:3 | do3+sol3:3 | la2+mib3:3 | %76 re3+la3:5.6 -:.4")
    flauto.scrivi(98, "- %66 re6 fa6 | %70 sol6:3 | fa6:2 re6 | mib6:2 re6 | do6:3 | %64 sol5 la5 sib5 | do6 re6 fa#6 | %72 sol6:3 | fa6:2 do6 ' | -:3 | %66 sib5:3 | sol5:2 fa5 | mib5 sol5 do6 | %70 re6:2 do6 | re6 mi6 fa#6")
    fondo.scrivi(97, "%58 sol1:6 | mib2:3 | sib1:3 | mib2:3 | do2:3 | sol1:3 | re2:3 | sol1:3 | la1:3 | do2:3 | mib2:3 | do2:3 | la1:3 | re2:6")
    passo(97, 16, ('9..5.6', '7..4.5', '8..5.6', '7..5.66'[:6]), 1.0, ('..5.6.', '..5.65', '..5.6.', '.5.677'), ('..6.6.', '..6.66'))
    timpani.scrivi(97, "%72 sol2:3 | re3:3 | mib3:3 | sib2:3 | mib3:3 | do3:3 | sol2:3 | re3:2 re3 | sol2:3 | la2:3 | do3:3 | mib3:3 | do3:3 | la2:3 | %78 re3 re3 re3 | %66>90 re3:2.6/f -:.4")
    piatti.scrivi(97, ritmo('7', 57, passo=1)).scrivi(105, ritmo('6', 57, passo=1)).scrivi(108, ritmo('4', 57, passo=1))
    triangolo.scrivi(97, ritmo('8.. ... 6.. ...', 81, passo=1, volte=4))
    celesta.scrivi(97, fiammelle('giardino cinque', ['re6 sol6 sib6', 'la5 re6 sib5', 'sol6 mib6', 'fa6 re6 sib5', 'sol6 mib6', 'sol6 mib6', 'sib5 re6 sol6', 'la5 fa#6 re6', 're6 sol6 sib5', 'la5 do6 fa6', 'mib6 sol6', 'sol6 mib6 sib5', 'mib6 sol6', 'mib6 do6', 'fa#6 la5', 'fa#6 do6 la5'], 2, .5, .7, 3))
    # 113-128 · e si torna giù, a cerchi sempre più larghi, da dove si era partiti
    valzer(113, 'mib mib do do la la si si', .50, .60, .50, corde=.40)
    valzer(121, 'mi mi9 do do la fa# si si', .46, .52, .42, corde=.32)
    viella.scrivi(113, "%64 re5 sol5:2 | %68 sib5~la5:3 | %58 sol5:3 ' | -:3")
    flauto.scrivi(115, "-:3 | - %54 sol5 do6 | %60 mi5 la5:2 | %64 do6~si5:3 | %58 la5:3 | %54 fa#5:3 '")
    b.canta(('viella', 113, 115), ('flauto', 117, 120))
    celesta.scrivi(121, "%54 si5 mi6:2 | sol6 fa#6:2 | -:3 | - mi6 sol5 | -:3 | - do6 mi6 | %48 fa#6 re#6 si5 | la5 fa#5 re#5")
    lucciole.scrivi(113, fiammelle('giardino sei', ['re6 sol6', 'sib5 re6', 'mi6 sol6', 'sol6 mi6', 'mi6 la5', 'do6 mi6', 'fa#6 la5', 're#6 fa#6', 'si5 mi6 sol6', 'fa#6 si5', 'mi6 sol6', 'sol6', 'mi6 la5', 'mi6 do6', 'fa#6 la5', 're#6'], (1, 2, 1), .55, .5, 3))
    corni.scrivi(113, "%50 sol3+sib3:6 | %44 sol3+mi4:6 | mi4:6 | re#4:5 -")
    passo(113, 8, ('6..3.4', '5..3.3'), .78, ('....3.', '..3.4.'), ('..4.4.', '..4.44'))
    passo(121, 8, ('5....3', '4..2..'), .66, None, ('..3.3.', '..3.33'))
    triangolo.scrivi(113, ritmo('6.. ... ... ...', 81, passo=1, volte=4))
    timpani.scrivi(113, "%50 mib3:3")
    return b


# ------------------------------------------------------------------ l'Arena del Loto Cremisi
def arena():
    """L'Arena: anello breve. Tre schiere di tamburi, una per regno, ognuna col suo passo (tre, quattro, cinque crome): non vanno d'accordo
    che una volta ogni sessanta crome, e lì battono insieme. In mezzo il liuto e il koto si sfidano a botta e risposta."""
    b = Brano('arena', 'Senza bandiere', 40, giro=True, respiro=[(1, 126), (40, 126)],
              sala=dict(t60=((125, 1.7), (500, 1.7), (2000, 1.4), (8000, 0.7)), durata=3.2, anticipo=0.045, cresce=0.028, taglio=230.0), aria=1.0)
    ancia = b.parte('ancia', 'ancia', livello=-19, lato=-0.10, spazio=-8)
    trombe = b.parte('trombe', 'trombe', livello=-20.5, lato=0.30, spazio=-7, eq=[('ripiano_alto', 3500, .7, -2)])
    corni = b.parte('corni', 'corni', livello=-20.5, lato=-0.32, spazio=-7, curva=[(1, 0), (25.9, 0), (26, 3.5), (26.95, 3.5), (27, 0), (41, 0)])
    tromboni = b.parte('tromboni', 'tromboni', livello=-21.5, lato=0.12, spazio=-8)
    violini = b.parte('violini', 'archi_canto', livello=-18, lato=-0.15, largo=0.9, spazio=-10)
    liuto = b.parte('liuto', 'liuto', livello=-21, lato=-0.52, spazio=-9)
    koto = b.parte('koto', 'koto', livello=-22, lato=0.55, spazio=-9)
    celli = b.parte('celli', 'celli_svelti', livello=-23, lato=0.16, largo=0.6, spazio=-13)
    bassi = b.parte('bassi', 'bassi_svelti', livello=-23, spazio=-14)
    pizzichi = b.parte('pizzichi', 'viole_pizzicate', livello=-27, lato=0.30, largo=0.7, spazio=-10)
    tremolo = b.parte('tremolo', 'viole_tremolo', livello=-28, lato=0.20, spazio=-8)
    secondi = b.parte('secondi', 'secondi_svelti', livello=-27, lato=-0.38, largo=0.6, spazio=-11)
    sotto = [(1, 0), (24.9, 0), (25, -2.5), (32.9, -2.5), (33, 0), (41, 0)]      # quando si aprono le porte i tamburi lasciano il posto agli ottoni e agli archi
    rosso = b.parte('taiko', 'taiko', livello=-20.5, lato=-0.48, largo=0.8, spazio=-10, curva=sotto)
    bianco = b.parte('pelli', 'tom', livello=-22.5, lato=0.05, largo=0.8, spazio=-10, curva=sotto)
    nero = b.parte('tamburone', 'tamburone', livello=-21, lato=0.50, largo=0.8, spazio=-10, curva=sotto)
    legni = b.parte('legnetti', 'legnetti', livello=-31, lato=0.62, spazio=-9)
    nacchere = b.parte('nacchere', 'nacchere', livello=-33, lato=-0.62, spazio=-9)
    cuore = b.parte('cuore', 'grancassa', livello=-22, spazio=-11)
    timpani = b.parte('timpani', 'timpani', livello=-25, spazio=-9)
    piatti = b.parte('piatti', 'percussioni', livello=-33, spazio=-7)

    colpi = lambda disegno, nota, passo=.25, **come: ritmo(disegno, nota, passo=passo, **come)

    def schiera(cella, sedicesimi):
        """La cella ripetuta fino a riempire tanti sedicesimi, tagliata dove cade."""
        return (cella * (sedicesimi // len(cella) + 1))[:sedicesimi]

    INSIEME = '9...9...'          # l'unico momento in cui le tre schiere battono lo stesso colpo (la sessantesima croma, e quella dopo)

    def schiere(battuta, forza, entra=(0, 0, 0), celle=('8..45.', '7.3.5.34', '8...6.44..'), chiude=INSIEME):
        """Otto battute: tre celle di 6, 8 e 10 sedicesimi, partite insieme. `entra`: da quale battuta si sente ognuna."""
        for p, nota, cella, da in zip((rosso, bianco, nero), ('re3', 'mi4', 'do3'), celle, entra):
            d = schiera(cella, 120) + chiude
            p.scrivi(battuta + da, colpi(d[da * 16:], nota, forza=forza))

    BASSO = {'Sol': 'sol2/a - sol2/s sol2/a - re3/s sib2/a la2/s', 'Mib': 'mib2/a - mib2/s mib2/a - sib2/s sol2/a fa2/s', 'Do': 'do3/a - do3/s do3/a - sol2/s mib3/a re3/s', 'Re': 're2/a - re2/s re2/a - la2/s do3/a la2/s',
             'Fa': 'fa2/a - fa2/s fa2/a - do3/s la2/a sol2/s', 'Sib': 'sib2/a - sib2/s sib2/a - fa2/s re3/a do3/s', 'Lab': 'lab2/a - lab2/s lab2/a - mib2/s do3/a lab2/s'}
    mezzi = lambda t: ' '.join('-:.5' if x == '-' else (x.replace('/', ':.5/') if '/' in x else x + ':.5') for x in t.split())

    def motore(battuta, giro, forza=.7, chi=None):
        for i, a in enumerate(giro.split()):
            for p in chi or (celli, bassi):
                p.scrivi(battuta + i, f'%{int(forza * 100)} ' + mezzi(BASSO[a]))

    CORDA = {'Sol': 'sol3 re4 sol4 la4 sib4', 'Mib': 'sol3 mib4 sol4 sib4 mib5', 'Do': 'sol3 do4 sol4 do5 mib5', 'Re': 'la3 re4 la4 do5 re5', 'Fa': 'la3 do4 fa4 la4 do5', 'Sib': 'sib3 re4 fa4 sib4 re5', 'Lab': 'lab3 mib4 lab4 do5 mib5', 'Vuoto': 'sol3 re4 sol4 la4 re5'}

    def corda(battuta, giro, forza=.6, chi=None, schema='0 2 1 3 2 4 3 1'):
        """Una corda sola che non sta ferma: otto crome, accenti a tre, tre, due."""
        for i, a in enumerate(giro.split()):
            (chi or liuto).scrivi(battuta + i, arpeggio([CORDA[a]], schema, .5, forza, [1, .55, .6, .95, .55, .6, .9, .6], dura=.48))

    # 1-8 · le schiere entrano una alla volta, ognuna col suo passo
    schiere(1, .86, (0, 2, 4))
    legni.scrivi(5, colpi(schiera('7...5.....', 56), 60, forza=.8))
    corda(1, 'Vuoto Vuoto Vuoto Vuoto Sol Sol Lab Sol', .56)
    bassi.scrivi(1, "%66 sol1:.5/a -:3.5 | -:4 | sol1:.5/a -:3.5 | -:2 re2:.5/s -:.5 fa2:.5/s -:.5")
    motore(5, 'Sol Sol Lab Sol', .62)
    tremolo.scrivi(3, "%36>54 sol3+re4:8 | %54>66 sol3+re4:8 | lab3+mib4:4 | %66 la3+re4:3 -")
    tromboni.scrivi(5, "%72 re3 sol3 sib3~la3:2/a | sol3:3 - | %78 mib3 lab3 do4~sib3:2/a | %82 la3:2.5 -:1.5")
    b.canta(('tromboni', 5, 7))
    cuore.scrivi(1, colpi('9.......', 'do2', passo=1, volte=4))
    piatti.scrivi(1, colpi('6', 57, passo=1))
    timpani.scrivi(8, "-:2 %76>92 re3/a re3/a")
    # 9-16 · da una porta qualcuno chiama; dall'altra gli rispondono
    CHIAMA = "%82 re4 sol4:1.5/a la4:.5 sib4 | sib4~la4:2.5/a sol4:.5 la4 | %80 sib4:.5 do5:.5 re5:1.5/a do5:.5 sib4 | la4:3 ' - | %86 re4 sol4:1.5/a la4:.5 sib4 | do5:1.5/a sib4:.5 la4 fa4 | %88 mib4 sol4 do5:1.5/a sib4:.5 | sib4~la4:3 ' -"
    ancia.scrivi(9, CHIAMA)
    b.canta(('ancia', 9, 16))
    GIRO = 'Sol Re Mib Re Sol Fa Do Re'
    motore(9, GIRO, .70)
    corda(9, GIRO, .50)
    schiere(9, .92)
    legni.scrivi(9, colpi(schiera('7...5.....', 120) + '7...7...', 60, forza=.85))
    trombe.scrivi(12, "-:2.5 %78 re4:.5/s sol4:.5/s la4:.5/a").scrivi(16, "-:2 %84 re4:.5/s sol4:.5/s la4:.5/s sib4:.5/a")
    pizzichi.scrivi(9, "%60 - sib3+re4/s - sib3+re4/s | - la3+re4/s - la3+re4/s | - sol3+mib4/s - sol3+mib4/s | - la3+re4/s - fa#3+re4/s | - sib3+re4/s - sib3+re4/s | - la3+do4/s - la3+do4/s | - sol3+do4/s - sol3+do4/s | - la3+re4/s - fa#3+re4/s")
    cuore.scrivi(9, colpi('9.....7.8.......', 'do2', volte=8, forza=.85))
    piatti.scrivi(9, colpi('6', 57, passo=1))
    timpani.scrivi(9, "%66 sol2:3 re3 | re3:4 | mib3:3 sib2 | re3:2 re3:2 | sol2:3 re3 | fa2:3 do3 | do3:3 sol2 | re3:2 %80 re3 re3")
    # 17-24 · si guardano: resta un cuore solo, e le due corde a botta e risposta, sempre più vicine
    tremolo.scrivi(17, "%50 sol3+re4:8 | lab3+mib4:8 | %58 sol3+re4:4 | lab3+do4:4 | %66>88 la3+re4:7.5 -:.5")
    liuto.scrivi(17, "%78 re4:.5/a sol4:.5 -:.5 sol4:.25 la4:.25 sib4:.5/a la4:.5 sol4:.5 re4:.5 | sol3/a - -:2 | %82 mib4:.5/a lab4:.5 -:.5 lab4:.25 sib4:.25 do5:.5/a sib4:.5 lab4:.5 mib4:.5 | lab3/a - -:2 | "
                     "%84 re4:.25/a mib4:.25 re4:.25 sib3:.25 sol3 -:2 | %86 do4:.25/a mib4:.25 lab4:.25 sol4:.25 lab4 -:2 | %88 re4:.25/a fa#4:.25 la4:.25 re4:.25 - re4:.25/a fa#4:.25 la4:.25 re4:.25 - | %92 la3:.25/a re4:.25 fa#4:.25 re4:.25 la3:.25/a re4:.25 fa#4:.25 re4:.25 la3:.25/a re4:.25 fa#4:.25 re4:.25 la4:.25/a fa#4:.25 re4:.25 la3:.25")
    koto.scrivi(17, "-:4 | %78 re5:.5/a la4:.5 -:.5 la4:.25 sol4:.25 re4:.5/a sol4:.5 la4:.5 re5:.5 | sol5/a - -:2 | %82 mib5:.5/a do5:.5 -:.5 do5:.25 sib4:.25 lab4:.5/a sib4:.5 do5:.5 mib5:.5 | "
                    "-:2 %84 sol5:.25/a la5:.25 sol5:.25 re5:.25 sib4 | -:2 %86 lab5:.25/a mib5:.25 do5:.25 mib5:.25 lab4 | %88 - la5:.25/a fa#5:.25 re5:.25 la5:.25 - la5:.25/a fa#5:.25 re5:.25 la5:.25 | %92 re5:.25/a la4:.25 fa#4:.25 la4:.25 re5:.25/a la4:.25 fa#4:.25 la4:.25 re5:.25/a la4:.25 fa#4:.25 la4:.25 re5:.25/a fa#5:.25 la5:.25 re6:.25")
    b.canta(('liuto', 17, 17), ('koto', 18, 18), ('liuto', 19, 19), ('koto', 20, 20))
    cuore.scrivi(17, colpi('8.5.....8.5.....' * 6 + '8.5.8.5.8.5.8.5.' + '8.5.8.5.........', 'do2', forza=.95))
    nacchere.scrivi(17, colpi('......5.......5.' * 4 + '..5...5...5...5.' * 2 + '..5...5...5...5.' + '5.5.5.5.55555555', 60, forza=.9))
    bassi.scrivi(17, "%58 sol1:.5/a -:3.5 | sol1:.5/a -:3.5 | lab1:.5/a -:3.5 | lab1:.5/a -:3.5 | %66 sol1:.5/a -:1.5 sol1:.5/a -:1.5 | lab1:.5/a -:1.5 lab1:.5/a -:1.5 | %76 re2:.5/a -:.5 re2:.5/a -:.5 re2:.5/a -:.5 re2:.5/a -:.5 | %86 re2:.5/a re2:.5/s re2:.5/a re2:.5/s re2:.5/a re2:.5/s re2:.5/a -:.5")
    rosso.scrivi(23, colpi('........4...4...' + '5.5.5.5.66778899', 're3'))
    nero.scrivi(23, colpi('................' + '5.5.5.5.66778899', 'do3'))
    bianco.scrivi(24, colpi('........55667788', 'mi4'))
    corni.scrivi(21, "%46>64 re4:4 | mib4:4 | %64>86 fa#3+re4:7.5 -:.5")
    # 25-32 · si aprono le porte: il motivo da tre parti, ogni volta su un accordo suo, e poi tutti insieme
    trombe.scrivi(25, "%90 re4 sol4 sib4~la4:2/a | sol4:3 - | -:2 %84 sol4 do5 | %90 la4 re5 fa5~mi5:2/a | %92 re4 sol4 sib4~la4:2/a | do5:1.5 la4:.5 fa4 la4 | sol4:1.5 do5:.5 mib5 re5 | %96 re5:2/a fa#5:1.5 -:.5")
    corni.scrivi(25, "%74 sol3+re4:4 | %90 sib3 mib4 sol4~fa4:2/a | mib4:3 - | %80 la3+re4:4 | sib3+re4:4 | la3+do4:4 | sol3+mib4:4 | %90 la3+re4:2/a fa#3+re4:1.5 -:.5")
    violini.scrivi(25, "%80 re5:.5 sib4:.5 sol4 - re5 | mib5:.5 sib4:.5 sol4 -:2 | %90 sol4 do5 mib5~re5:2/a | %84 re5:2 la5:2 | %92 re5 sol5 sib5~la5:2/a | la5:1.5 sol5:.5 fa5 la5 | sol5:1.5 fa5:.5 mib5 sol5 | %96 fa#5:2/a la5:1.5 -:.5")
    b.canta(('trombe', 25, 25), ('corni', 26, 26), ('violini', 27, 27), ('trombe', 28, 28), ('violini', 29, 32))
    tromboni.scrivi(25, "%74 sol2+re3:4 | mib3+sib3:4 | do3+sol3:4 | re3+la3:4 | %80 sol2+re3:4 | fa2+do3:4 | do3+sol3:4 | %88 re3+la3:3.5/a -:.5")
    motore(25, 'Sol Mib Do Re Sol Fa Do Re', .82)
    for i, a in enumerate('Sol Mib Do Re Sol Fa Do Re'.split()):
        secondi.scrivi(25 + i, arpeggio([CORDA[a]], '1 2 3 2 4 3 2 3', .5, .58, [1, .55, .6, .95, .55, .6, .9, .6], dura=.45))
    corda(25, 'Sol Mib Do Re Sol Fa Do Re', .62, schema='1 3 2 4 3 4 2 1')
    corda(25, 'Sol Mib Do Re Sol Fa Do Re', .50, koto, schema='4 2 3 1 4 3 1 2')
    schiere(25, 1.0, celle=('9..56.', '8.4.6.45', '9...7.55..'))
    legni.scrivi(25, colpi(schiera('8...6.....', 120) + '8...8...', 60))
    nacchere.scrivi(25, colpi(schiera('5..5..', 120) + '7...7...', 60))
    cuore.scrivi(25, colpi('9.....7.8.......', 'do2', volte=8))
    timpani.scrivi(25, "%84 sol2:3 re3 | mib3:3 sib2 | do3:3 sol2 | re3:3 la2 | sol2:3 re3 | fa2:3 do3 | do3:3 sol2 | %92 re3:2 re3 re3")
    piatti.scrivi(25, colpi('8', 57, passo=1)).scrivi(29, colpi('7', 57, passo=1))
    # 33-40 · nessuno ha vinto: la chiamata più in alto, poi le tre schiere imparano per un momento lo stesso passo
    ancia.scrivi(33, "%88 re5:1.5/a do5:.5 sib4 la4 | sib4:.5 la4:.5 sol4 re4:2 | %84 mib4 sol4 sib4~la4:2/a | re4:3 ' -")
    trombe.scrivi(34, "-:2 %76 re4:.5/s sol4:.5/s sib4/a | -:4 | -:2 %80 fa#4:.5/s la4:.5/s re5/a")
    b.canta(('ancia', 33, 36))
    motore(33, 'Sol Sol Mib Re', .72)
    corda(33, 'Sol Sol Mib Re', .54)
    for p, nota, cella in ((rosso, 're3', '8..45.'), (bianco, 'mi4', '7.3.5.34'), (nero, 'do3', '8...6.44..')):
        p.scrivi(33, colpi(schiera(cella, 60) + '9...', nota, forza=.95))
    pizzichi.scrivi(33, "%60 - sib3+re4/s - sib3+re4/s | - sib3+re4/s - sib3+re4/s | - sol3+mib4/s - sol3+mib4/s | - la3+re4/s - fa#3+re4/s")
    cuore.scrivi(33, colpi('9.....7.8.......', 'do2', volte=4)).scrivi(37, colpi('9.....8.....8...' * 2 + '9...8...9...8...' + '9...............', 'do2'))
    legni.scrivi(33, colpi(schiera('7...5.....', 64), 60, forza=.85))
    PASSI = ('8.....8.....8...', '8..3..8..3..8.5.', '8.4.8.4.8.4.8.4.', '8.8.8.8.99......')
    for p, nota, forza in ((rosso, 're3', 1.0), (bianco, 'mi4', .85), (nero, 'do3', 1.0)):
        p.scrivi(37, colpi(''.join(PASSI), nota, forza=forza))
    rosso.scrivi(40, colpi('............4.67', 're3'))             # uno solo non si ferma, e porta gli altri al giro dopo
    nero.scrivi(40, colpi('..............5.', 'do3'))
    liuto.scrivi(37, "%70 sol3+re4:.5/a -:1 sol3+re4:.5/a -:1 sol3+re4:.5/a re4:.5 | lab3+mib4:.5/a -:1 lab3+mib4:.5/a -:1 lab3+mib4:.5/a do4:.5 | %78 la3+re4:.5/a re4:.5 la3+re4:.5/a re4:.5 la3+re4:.5/a re4:.5 la3+re4:.5/a re4:.5 | %84 la3+re4:.5/a la3+re4:.5 la3+re4:.5/a la3+re4:.5 fa#4+la4:.5/a -:1.5")
    for p in (celli, bassi):
        p.scrivi(37, "%74 sol2:.5/a -:1 sol2:.5/a -:1 sol2:.5/a fa2:.5/s | lab2:.5/a -:1 lab2:.5/a -:1 lab2:.5/a sol2:.5/s | %82 re2:.5/a re2:.5/s re2:.5/a re2:.5/s re2:.5/a re2:.5/s re2:.5/a re2:.5/s | %90 re2:.5/a re2:.5/s re2:.5/a re2:.5/s re2:.5/a -:1.5")
    tremolo.scrivi(37, "%50>70 sib3+re4:4 | do4+mib4:4 | %70>92 la3+re4:4 | la3+re4:2.5 -:1.5")
    tromboni.scrivi(37, "%62 re3:1.5/a sol3:1.5/a sib3~la3/a | sol3:1.5/a lab3:1.5/a do4~sib3/a | %74>92 re3+la3:4 | re3+fa#3:2.5 -:1.5")
    timpani.scrivi(37, "%76 sol2:1.5 sol2:1.5 sol2 | lab2:1.5 lab2:1.5 lab2 | %60>94 re3:4/f | %94 re3 re3 re3/a -")
    piatti.scrivi(37, colpi('5', 57, passo=1))
    return b


# ------------------------------------------------------------------ il boss di una Prova
def boss_prova():
    """Il boss di una Prova: è il brano dei boss (brani.py), ma qui c'è il tempo che corre. Va più svelto, e sotto batte un orologio di legno,
    lo stesso della Cripta: dove tutti tacciono (25-32) resta lui, con un cuore, e prima che rientrino gli altri raddoppia."""
    mondo = brani.boss()
    b = Brano('boss_prova', 'Il giuramento, contro il tempo', 40, giro=True, respiro=[(1, 155), (24, 155), (25, 151), (31, 151), (32, 157), (40, 157)],
              sala=mondo.sala, lufs=mondo.lufs, aria=mondo.aria)
    b._b *= 2744000 / SR / b._b[-1]                                 # una lunghezza comoda per le trasformate (62,2 secondi)
    b.parti, b.canti = mondo.parti, mondo.canti
    for p in b.parti:
        p.brano = b
    orologio = b.parte('orologio', 'legnetti', livello=-29, lato=0.30, spazio=-7, curva=[(1, 0), (24.9, -1), (25, 5), (31, 5), (32.9, 7), (33, 0), (41, 0)])
    orologio.scrivi(1, ritmo('8...5...7...5...', 84, .25, volte=24)).scrivi(25, ritmo('9...6...8...6...', 84, .25, volte=6))
    orologio.scrivi(31, ritmo('9.6.8.6.9.6.8.6.', 84, .25, volte=2)).scrivi(33, ritmo('8.4.6.4.7.4.6.4.', 84, .25, volte=8))
    cuore = b.parte('cuore', 'tamburone', livello=-28, lato=-0.10, spazio=-9)
    cuore.scrivi(25, ritmo('9..6............9..6....9..6....', 'do3', .25, volte=3)).scrivi(31, ritmo('9..6....9..6....' * 2, 'do3', .25))
    return b


BRANI = {'selva_giorno': selva_giorno, 'selva_notte': selva_notte, 'distesa_giorno': distesa_giorno, 'distesa_notte': distesa_notte, 'vestigia_giorno': vestigia_giorno, 'vestigia_notte': vestigia_notte, 'lago_giorno': lago_giorno, 'lago_notte': lago_notte, 'cripta': cripta, 'forgia': forgia, 'giardino': giardino, 'arena': arena, 'boss_prova': boss_prova}
