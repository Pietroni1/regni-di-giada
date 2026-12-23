"""Le musiche del mondo dei Regni: partiture (come si scrivono e chi le suona: orchestra.py).

Tutte nascono dal motivo della soglia (tema.py), `la re fa~mi`: tre note che salgono e una che ricade senza arrivare a casa.
  · **villaggio di giorno** «Tre tetti rossi»: lo stesso motivo in tono maggiore, a passo di mercato (la re … fa mi re do);
  · **villaggio di notte** «Quando si accendono i lumi»: il motivo com'è, cullato in tre;
  · **terre di giorno** «La via dei tre regni»: il motivo diventa un richiamo di corni, un'ottava sotto e a passo di marcia;
  · **terre di notte** «Lucciole e vecchie strade»: quasi solo silenzio; un flauto fa la domanda, un violoncello ci pensa su;
  · **boss** «Il giuramento spezzato»: il motivo largo negli ottoni, sopra un'ostinazione che inciampa sul mi bemolle.
I momenti (vittoria, caduta, livello, missione, luogo nuovo) durano pochi secondi. Solo la **vittoria** arriva davvero sul re."""
from orchestra import Brano, arpeggio, ritmo

VILLAGGIO = dict(t60=((125, 1.9), (500, 2.0), (2000, 1.7), (8000, 0.9)), durata=3.4, anticipo=0.018, cresce=0.020, taglio=210.0)
VALLE = dict(t60=((125, 3.0), (500, 3.2), (2000, 2.5), (8000, 1.1)), durata=5.2, anticipo=0.034, cresce=0.045, taglio=200.0)
SALA = dict(t60=((125, 2.0), (500, 2.1), (2000, 1.7), (8000, 0.9)), durata=3.6, anticipo=0.022, cresce=0.024, taglio=170.0)


# ------------------------------------------------------------------ villaggio, di giorno
def villaggio_giorno():
    b = Brano('villaggio_giorno', 'Tre tetti rossi', 44, [(1, 96), (4, 98), (5, 100), (28, 99), (29, 101), (40, 100), (42, 92), (44, 74)], coda=6.0, sala=VILLAGGIO)
    F, Dm, Bb, FA = 'fa3 do4 sol4 la4 do5', 're3 la3 fa4 la4 do5', 'sib2 fa3 re4 la4 do5', 'la2 fa3 do4 la4 do5'
    C = 'do3 sol3 fa4 sol4 do5 / do3 sol3 mi4 sol4 do5'
    Bb6, Gm, GC, Am, Cm = 'sib2 fa3 re4 fa4 sol4', 'sol2 re3 sib3 re4 fa4', 'sol2 re3 sib3 re4 fa4 / do3 sol3 mi4 sol4 re5', 'la2 mi3 do4 sol4 do5', 'do3 sol3 mi4 sol4 do5'
    giro = [F, Dm, Bb, C, FA, Bb6, GC, F]
    tre = '0 2 4 1 3 4 2 3'                                        # tre e tre e due: il passo del mercato
    colpi = [1.0, .55, .70, .95, .55, .70, .88, .60]

    koto = b.parte('koto', 'koto', livello=-25.5, lato=-.34, spazio=-10)
    koto.scrivi(1, arpeggio([F, F, Bb, C], tre, .5, .50, colpi))
    koto.scrivi(5, arpeggio(giro, tre, .5, .52, colpi))
    koto.scrivi(13, arpeggio(giro, tre, .5, .46, colpi))
    koto.scrivi(21, arpeggio([Bb, Cm, Am, Dm, Gm, FA, Bb, C], '0 1 2 3 4 3 2 1', .5, .50, [1, .6, .7, .75, .9, .7, .7, .6]))
    koto.scrivi(33, arpeggio(giro, tre, .5, .56, colpi))
    koto.scrivi(41, arpeggio([F, Bb], tre, .5, .46, colpi)).scrivi(43, arpeggio([F], '0 1 2 3 4 . . .', .5, .40))

    canto = '''%62 la4 re5:.5/m do5:.5 la4 do5 | re5:1.5 fa5:.5 mi5:.5 re5:.5 do5 | la4 re5:.5 do5:.5 la4:.5 sol4:.5 fa4 | %56 sol4:3 - |
               %64 la4 re5:.5/m do5:.5 la4 do5 | %68 re5:1.5 fa5:.5 sol5:.5 fa5:.5 re5 | %64 fa5:.5 re5:.5 do5 la4:.5 do5:.5 sol4 | %58 fa4:3 -'''
    sopra = '''%46 do6:2 la5:2 | la5:2.5 sol5:.5 la5 | fa5:2 la5:2 | sol5:2 mi5 re5 ' | %50 do6:2 la5 do6 | re6:3 do6 | la5:2 sol5:2 | la5:3 -'''
    flauto = b.parte('flauto', 'flauto', livello=-19.5, lato=.14, spazio=-7)
    flauto.scrivi(5, canto)
    flauto.scrivi(33, sopra, quanto=1.10)
    flauto.scrivi(31, "%52 - re5:.5/n fa5:.5 sol5 la5 | sol5:1.5 fa5:.5 re5:.5 do5:1.5 |")
    flauto.scrivi(41, "%48 la5 re6:.5 do6:.5 la5:2 | %42 sol5:3.5 -:.5 | - la4:.5 do5:.5 re5:2 | %34 do5:4")

    # seconda strofa: il canto passa al salterio, e la cetra risponde nei respiri
    salterio = b.parte('salterio', 'salterio', livello=-22.5, lato=.30, spazio=-9)
    salterio.scrivi(13, '''%66 la4 re5:.5 do5:.5 la4 do5 | re5:1.5 fa5:.5 mi5:.5 re5:.5 do5 | la4 re5:.5 do5:.5 la4:.5 sol4:.5 fa4 | %50 sol4:3/f - |
                           %68 la4 re5:.5 do5:.5 la4 do5 | re5:1.5 fa5:.5 sol5:.5 fa5:.5 re5 | fa5:.5 re5:.5 do5 la4:.5 do5:.5 sol4 | %50 fa4:3/f -''')
    salterio.scrivi(33, arpeggio(['fa4 la4 do5 fa5', 'fa4 la4 re5 fa5', 'fa4 la4 re5 fa5', 'sol4 do5 re5 sol5', 'fa4 la4 do5 fa5', 'fa4 sib4 re5 fa5', 'fa4 sib4 re5 sol5 / mi4 sol4 do5 sol5', 'fa4 la4 do5 fa5'],
                                 '. 3 2 1 . 3 2 1 . 3 2 1 0 1 2 3', .25, .40))
    pizz = b.parte('pizzicati', 'violini_pizzicati', livello=-27, spazio=-8, largo=.8)
    pizz.scrivi(13, canto.replace('/m', ''), quanto=.9)
    cetra = b.parte('cetra', 'cetra', livello=-22.5, lato=-.12, spazio=-9)
    cetra.scrivi(16, "- - %56 sol4:.5 do5:.5 re5 | - - - - |").scrivi(20, "- - %58 do5:.5 re5:.5 fa5 |")
    cetra.scrivi(29, "%62 - la4 re5:2 | fa5~mi5:2.5 re5:.5 do5 | ").scrivi(32, "- - %54 la4:.5 do5:.5 re5:.5 fa5:.5")
    cetra.scrivi(42, "- - %46 la4 re5 | fa5~mi5:4 | %40 fa3+do4+sol4+la4+do5+re5:4/r")

    # ritornello: gli archi cantano largo
    violini = b.parte('violini', 'archi_canto', livello=-20.5, spazio=-6, lato=-.08)
    ritorna = '''%60 fa5:3 sol5 | la5:2 sol5 mi5 | sol5:3 mi5:.5 do5:.5 | re5:4 | %66 re5 fa5 sol5 la5 | do6:2.5 la5:.5 fa5 | %62 sol5:1.5 fa5:.5 re5 fa5 | %58 sol5:4'''
    violini.scrivi(21, ritorna)
    violini.scrivi(33, canto.replace('/m', ''), quanto=1.02)
    b.parte('violini_sotto', 'secondi', livello=-27, spazio=-5, lato=-.2).scrivi(21, ritorna, quanto=.85)
    celli = b.parte('celli', 'celli', livello=-26.5, spazio=-7, lato=.22)
    celli.scrivi(13, "%46 do3:4 | re3:4 | re3:4 | do3:4 | do3:4 | re3:4 | re3:2 mi3:2 | fa3:4")
    celli.scrivi(21, "%58 re4:2 do4:2 | mi4:3 sol3 | mi4:2 do4:2 | la3:2 do4:2 | sib3:4 | la3:2 do4:2 | re4:4 | fa4:2 mi4:2")
    celli.scrivi(33, "%52 la3:4 | la3:2 do4:2 | re4:4 | do4:4 | do4:4 | re4:2 fa4:2 | re4:2 mi4:2 | fa4:4 | %40 do4:4 | re4:4 | %34 do4:8")
    viole = b.parte('viole', 'viole', livello=-29, spazio=-6, lato=.10)
    viole.scrivi(13, "%44 la3:4 | la3:4 | la3:4 | sol3:4 | la3:4 | sib3:4 | sib3:2 sol3:2 | la3:4 | %50 fa3+sib3:4 | sol3+do4:4 | sol3+do4:4 | fa3+la3:4 | sib3+re4:4 | la3+do4:4 | la3+re4:4 | sol3+do4:4")
    viole.scrivi(33, "%50 fa3+do4:4 | fa3+la3:4 | fa3+re4:4 | sol3+do4:4 | fa3+do4:4 | fa3+sib3:4 | fa3+sib3:2 sol3+do4:2 | fa3+la3:4 | %36 fa3+la3:4 | fa3+re4:4 | %30 fa3+la3:8")
    secondi = b.parte('secondi', 'secondi', livello=-30, spazio=-5, lato=-.25)
    secondi.scrivi(13, "%42 fa4:4 | fa4:4 | fa4:4 | fa4:2 mi4:2 | fa4:4 | fa4:4 | fa4:2 mi4:2 | fa4:4")
    secondi.scrivi(33, "%48 fa4+la4:4 | fa4+la4:4 | fa4+la4:4 | sol4:2 mi4:2 | fa4+la4:4 | fa4+sib4:4 | fa4+sib4:2 mi4:2 | fa4+la4:4")
    corni = b.parte('corni', 'corni', livello=-28, spazio=-4, lato=.28, eq=[('ripiano_alto', 2200, .7, -5)])
    corni.scrivi(21, "%46 fa3+re4:4 | sol3+mi4:4 | sol3+mi4:4 | fa3+la3:4 | sib3+re4:4 | do4+fa4:4 | la3+re4:4 | sol3+do4:4").scrivi(37, "%50 do4+fa4:4 | sib3+re4:4 | sib3+re4:2 sib3+mi4:2 | la3+fa4:4")
    bassi = b.parte('bassi', 'bassi_pizzicati', livello=-26, spazio=-14, largo=.5)
    fondo = "%62 fa2:1.5 do3:1.5 fa2 | re2:1.5 la2:1.5 re2 | sib1:1.5 fa2:1.5 sib1 | do2:1.5 sol2:1.5 do2 | la1:1.5 fa2:1.5 la1 | sib1:1.5 fa2:1.5 sib1 | sol1:2 do2:2 | fa1:1.5 do2:1.5 fa1"
    bassi.scrivi(3, "%50 sib1:1.5 fa2:1.5 sib1 | do2:1.5 sol2:1.5 do2").scrivi(5, fondo).scrivi(13, fondo).scrivi(33, fondo)
    bassi.scrivi(21, "%60 sib1:2 fa2:2 | do2:2 sol2:2 | la1:2 mi2:2 | re2:2 la2:2 | sol1:2 re2:2 | la1:2 fa2:2 | sib1:2 fa2:2 | do2:2 sol2:2")
    bassi.scrivi(41, "%50 fa1:1.5 do2:1.5 fa1 | sib1:4 | %42 fa1:4")

    b.parte('celli_pizzicati', 'celli_pizzicati', livello=-29, spazio=-11, lato=.12, largo=.7).scrivi(5, fondo, ottava=1).scrivi(13, fondo, ottava=1).scrivi(33, fondo, ottava=1)

    # il ponte: il liuto dei cortili, sopra un passo di danza
    liuto = b.parte('liuto', 'liuto', livello=-24, lato=.36, spazio=-11, eq=[('alto', 160, .7)])
    liuto.scrivi(29, '''%70 re4:.5/a re4:.5 la4:.5 re4:.5 do5:.5/a la4:.5 sol4 | re4:.5/a re4:.5 la4:.5 sol4:.5 fa4:.5/a sol4:.5 la4 |
                        sib3:.5/a re4:.5 fa4:.5 sib3:.5 la4:.5/a sol4:.5 fa4 | do4:.5/a sol4:.5 do5:.5 sol4:.5 mi4:.5/a sol4:.5 do5''', quanto=.9)
    bassi.scrivi(29, "%64 re2:1.5 re2:1.5 la1 | do2:1.5 do2:1.5 sol1 | sib1:1.5 sib1:1.5 fa1 | do2:1.5 do2:1.5 sol1")
    b.parte('celli_ponte', 'celli', livello=-30, spazio=-6, lato=.2).scrivi(29, "%50 la3:4 | sol3:4 | fa3:4 | sol3:4")

    # percussioni leggere
    legni = b.parte('legnetti', 'legnetti', livello=-34, lato=.42, spazio=-9)
    legni.scrivi(2, ritmo('..3..3.2', 79, volte=3)).scrivi(5, ritmo('..5..5.3', 79, volte=16)).scrivi(29, ritmo('5.35.35.', 79, volte=4)).scrivi(33, ritmo('..6..6.4', 79, volte=8)).scrivi(41, ritmo('..4..4.2..2.....', 79))
    legni.scrivi(5, ritmo('5..3..4.', 72, volte=16)).scrivi(29, ritmo('6..4..5.', 72, volte=4)).scrivi(33, ritmo('6..4..5.', 72, volte=8))
    sonagli = b.parte('sonagli', 'percussioni', livello=-39, lato=-.45, spazio=-9)
    sonagli.scrivi(5, ritmo('5232423252324233', 70, .25, volte=16)).scrivi(29, ritmo('6232523262325243', 70, .25, volte=12))
    sonagli.scrivi(29, ritmo('..5...6.', 54, volte=12))
    pelle = b.parte('tamburello', 'taiko', livello=-30.5, lato=-.06, spazio=-8, eq=[('ripiano_alto', 2500, .7, 3)])
    pelle.scrivi(5, ritmo('6..2..4.', 're3', volte=16)).scrivi(29, ritmo('7.27.24.', 're3', volte=4)).scrivi(33, ritmo('7..3.25.', 're3', volte=7)).scrivi(40, ritmo('7..3..76', 're3')).scrivi(41, ritmo('5..2..3.4.......', 're3'))
    pelle.scrivi(21, ritmo('5.......', 'la2', volte=8)).scrivi(28, ritmo('....3456', 're3'))
    giada = b.parte('giada', 'giada', livello=-35, lato=.2, spazio=-2)
    giada.scrivi(1, "%50 la5:4 | -:4 | re6:4 | -:4 |").scrivi(13, "%40 do6:4").scrivi(21, "%50 fa6:4").scrivi(29, "%45 la5:4").scrivi(33, "%50 do6:4").scrivi(44, "%40 la6:4")
    b.canta(('flauto', 5, 12), ('salterio', 13, 20), ('violini', 21, 28), ('liuto', 29, 32), ('violini', 33, 40), ('flauto', 33, 40))
    return b


# ------------------------------------------------------------------ villaggio, di notte
def villaggio_notte():
    b = Brano('villaggio_notte', 'Quando si accendono i lumi', 46, [(1, 63), (4, 66), (8, 64), (9, 68), (12, 65), (13, 68), (20, 62), (21, 69), (28, 62), (29, 69), (40, 64), (42, 60), (46, 50)],
              tempo=3, coda=7.0, sala=dict(VALLE, taglio=230.0), aria=4.5)
    Dm9, Bbm, FA, C, Dm = 're3 la3 mi4 fa4 la4', 'sib2 fa3 la3 re4 fa4', 'la2 fa3 la3 do4 fa4', 'do3 sol3 re4 mi4 sol4', 're3 la3 re4 fa4 la4'
    Am, Gm, As, Bb6 = 'la2 mi3 sol3 do4 mi4', 'sol2 re3 fa3 sib3 re4', 'la2 mi3 sol3 re4 mi4', 'sib2 fa3 re4 fa4 sol4'
    strofa = [Dm9, Bbm, FA, C, Dm9, Bb6, Am, Dm, Bbm, C, FA, Dm, Gm, C, As, As]
    onda, respiro = '0 1 2 3 4 3', [1.0, .62, .74, .80, .86, .70]
    arpa = b.parte('arpa', 'arpa', livello=-24.5, lato=-.30, spazio=-8)
    arpa.scrivi(1, arpeggio([Dm9, Bbm, Dm9, As], onda, .5, .46, respiro))
    arpa.scrivi(5, arpeggio(strofa, onda, .5, .50, respiro))
    arpa.scrivi(21, arpeggio([Bbm, C, Dm9, Dm, Bbm, C, Gm, As], '0 2 3 4 3 2', .5, .46, respiro))
    arpa.scrivi(29, arpeggio(strofa[:12], onda, .5, .54, respiro))
    arpa.scrivi(41, arpeggio([Gm, As, Dm9, Bbm, Dm9], onda, .5, .44, respiro)).scrivi(46, "%40 re2+la2+re3+la3+mi4+fa4:3/r")

    prima_ = "%58 la4:2 re5 | fa5:2 mi5/g | re5:1.5 do5:.5 la4 | sol4:3 ' |"
    canto = (prima_ + " %60 la4:2 re5 | %66 sol5:2/n fa5 | mi5:1.5 re5:.5 do5 | re5:3 ' | %70 fa5:2 sol5 | la5:2/n sol5 | fa5:1.5 mi5:.5 do5 | re5:3 ' |"
             " %60 sib4:1.5 do5:.5 re5 | mi5:2/n do5 | %52 la4:5 -")
    viella = b.parte('viella', 'viella', livello=-20, lato=.10, spazio=-5)
    viella.scrivi(5, canto)
    viella.scrivi(29, "%64 la4:2 re5 | fa5:2 mi5/g | re5:1.5 do5:.5 la4 | sol4:3 ' | %68 la4:2 re5 | %74 sol5:2/n fa5 | mi5:1.5 re5:.5 do5 | re5:3 ' | %80 fa5:2 sol5 | la5:2/n sol5 | fa5:1.5 mi5:.5 do5 | re5:3 ' |"
                      " %60 sib4:1.5 do5:.5 re5 | %52 mi5:2 re5 | %48 la4:2 re5 | %44 fa5~mi5:5.5")

    # il cortile vuoto: flauto e cetra si parlano
    flauto = b.parte('flauto', 'flauto', livello=-22.5, lato=-.12, spazio=-4)
    flauto.scrivi(21, "%50 fa5 re5 do5 | mi5:2 sol5 | la5:3 | - - - | %54 fa5 sol5 la5 | do6:2 la5 | sol5:1.5 fa5:.5 re5 | mi5:3")
    cetra = b.parte('cetra', 'cetra', livello=-23.5, lato=.24, spazio=-7)
    cetra.scrivi(8, "- %44 do5 re5").scrivi(12, "- %46 la4 re5").scrivi(16, "- %46 fa5 mi5").scrivi(20, "- %44 mi5 la5")
    cetra.scrivi(23, "- - %56 la4 | re5 fa5~mi5:2 | -:3 | -:3 | - - %50 re5 | la4 do5 mi5")
    cetra.scrivi(32, "- %48 do5 re5").scrivi(36, "- %50 la4 re5").scrivi(40, "- %48 fa5 la5").scrivi(45, "- - %40 la4 | re5:3")

    celesta = b.parte('celesta', 'celesta', livello=-31, lato=.38, spazio=-4)
    celesta.scrivi(1, "%50 - la5 re6 | fa6 mi6:2 | - la5 re6 | mi6:3").scrivi(8, "- - %36 re6:.5 mi6:.5").scrivi(24, "%40 - la5:.5 re6:.5 fa6:.5 mi6:.5")
    celesta.scrivi(29, "%38 la5:2 re6 | fa6:2 mi6 | re6:1.5 do6:.5 la5 | sol5:3 | la5:2 re6 | sol6:2 fa6 | mi6:1.5 re6:.5 do6 | re6:3").scrivi(43, "%38 - la5 re6 | mi6:3 | - - la5 | re6:3")

    # gli archi: un tappeto che si muove appena, voce per voce
    ps = b.parte('violini', 'violini', livello=-30, spazio=-3, lato=-.15, curva=[(1, -4), (13, 0), (20, -3), (29, 1), (37, 2), (41, -2), (46, -8)])
    ps.scrivi(13, "%42 la4:3 | sol4:3 | la4:3 | la4:3 | sib4:3 | sol4:3 | sol4:3 | mi4:3 |").scrivi(29, "%50 mi5:3 | re5:3 | do5:3 | re5:3 | mi5:3 | re5:3 | do5:3 | la4:3 | re5:3 | mi5:3 | fa5:3 | re5:3 | re5:3 | mi5:3 | la4:12")
    se = b.parte('secondi', 'secondi', livello=-29, spazio=-4, lato=-.28)
    se.scrivi(5, "%40 re4:3 | re4:3 | fa4:3 | mi4:3 | re4:3 | re4:3 | mi4:3 | fa4:3 | re4:3 | mi4:3 | fa4:3 | fa4:3 | re4:3 | mi4:3 | re4:6").scrivi(21, "%38 re4:3 | mi4:3 | re4:3 | fa4:3 | fa4:3 | mi4:3 | re4:3 | re4:3")
    se.scrivi(29, "%46 re4+la4:3 | fa4:3 | fa4+la4:3 | mi4:3 | re4+la4:3 | fa4:3 | mi4+sol4:3 | fa4:3 | fa4+la4:3 | mi4+sol4:3 | fa4+la4:3 | fa4+la4:3 | re4+fa4:3 | re4+sol4:3 | %38 re4:12")
    vi = b.parte('viole', 'viole', livello=-28.5, spazio=-5, lato=.12)
    vi.scrivi(5, "%42 la3:3 | la3:3 | do4:3 | sol3:3 | la3:3 | sib3:3 | sol3:3 | la3:3 | la3:3 | sol3:3 | la3:3 | la3:3 | sib3:3 | sol3:3 | sol3:6").scrivi(21, "%40 la3:3 | sol3:3 | la3:3 | la3:3 | la3:3 | do4:3 | sib3:3 | sol3:3")
    vi.scrivi(29, "%46 la3:3 | re4:3 | do4:3 | do4:3 | la3:3 | re4:3 | do4:3 | la3:3 | re4:3 | do4:3 | do4:3 | la3:3 | sib3:3 | la3:3 | %36 la3:12")
    ce = b.parte('celli', 'celli', livello=-25.5, spazio=-6, lato=.26)
    ce.scrivi(5, "%46 re3:3 | sib2:3 | la2:3 | do3:3 | re3:3 | sib2:3 | la2:3 | re3:3 | sib2:3 | do3:3 | la2:3 | re3:3 | sol2:3 | do3:3 | la2:6").scrivi(21, "%42 sib2:3 | do3:3 | re3:6 | sib2:3 | do3:3 | sol2:3 | la2:3")
    # seconda volta: il violoncello risponde sotto alla viella
    ce.scrivi(29, "%46 re3:3 | sib2:3 | la2:3 | do3:3 | re3:3 | sib2:3 | la2:3 | re3:3 | sib2:3 | do3:3 | la2:3 | re3:3 | sol2:3 | la2:3 | re3:3 | sib2:3 | re3:6")
    vc = b.parte('violoncello', 'violoncello', livello=-24.5, spazio=-5, lato=.20, eq=[('ripiano_alto', 3000, .7, -3)])
    vc.scrivi(29, "%48 - fa3 la3 | re4:2 la3 | - do4 fa3 | sol3 do4:2 | - fa3 la3 | re4:2 sib3 | sol3 do4:2 | la3:3 | - re4 do4 | mi4:2 do4 | la3 do4:2 | la3:3")
    ba = b.parte('bassi', 'bassi', livello=-30, spazio=-9, lato=.05, largo=.6)
    ba.scrivi(5, "%44 re2:3 | sib1:3 | la1:3 | do2:3 | re2:3 | sib1:3 | la1:3 | re2:3 | sib1:3 | do2:3 | la1:3 | re2:3 | sol1:3 | do2:3 | la1:6")
    ba.scrivi(29, "%50 re2:3 | sib1:3 | la1:3 | do2:3 | re2:3 | sib1:3 | la1:3 | re2:3 | sib1:3 | do2:3 | la1:3 | re2:3 | sol1:3 | la1:3 | re2:3 | sib1:3 | re2:6")
    vt = b.parte('vetro', 'vetro', livello=-36, lato=-.4, spazio=0)
    vt.scrivi(4, "- - %50 la5").scrivi(12, "- %40 re6:2").scrivi(20, "- - %45 la6").scrivi(24, "%40 re6:3").scrivi(28, "%40 - mi6:2").scrivi(40, "- - %45 la6").scrivi(46, "%45 - re6:2")
    b.canta(('viella', 5, 20), ('flauto', 21, 28), ('viella', 29, 45), ('violoncello', 29, 40))
    return b


# ------------------------------------------------------------------ terre aperte, di giorno
def terre_giorno():
    b = Brano('terre_giorno', 'La via dei tre regni', 54, [(1, 100), (4, 104), (20, 103), (21, 104), (36, 104), (37, 101), (39, 106), (46, 104), (48, 98), (54, 76)], coda=6.5, sala=VALLE)
    # il passo: pizzicati e liuto, come zoccoli
    passo = {'Dm': 're3 la3 re4 fa4', 'C': 'do3 sol3 do4 mi4', 'Bb': 'sib2 fa3 sib3 re4', 'F': 'fa3 do4 fa4 la4', 'FA': 'la2 fa3 do4 fa4', 'Gm': 'sol2 re3 sib3 re4', 'As': 'la2 mi3 re4 mi4',
             'Am': 'la2 mi3 do4 mi4', 'D2': 're3 la3 re4 mi4', 'A': 'la2 mi3 do#4 mi4'}
    strofa = ['Dm', 'C', 'Bb', 'F', 'FA', 'Dm', 'Gm', 'As', 'Dm', 'C', 'Bb', 'F', 'Bb', 'C', 'D2', 'Dm']
    mezzo = ['F', 'Am', 'Bb', 'C', 'Bb', 'FA', 'Gm', 'C', 'Dm', 'Bb', 'F', 'C', 'Bb', 'C', 'Gm', 'As', 'A']
    trotto, zoccoli = '0 2 1 2 0 3 1 2', [1.0, .55, .75, .55, .90, .60, .75, .60]
    corde = lambda a: arpeggio([passo[x] for x in a], trotto, .5, .55, zoccoli, dura=.5)
    vp = b.parte('viole_pizzicate', 'viole_pizzicate', livello=-25, spazio=-9, lato=.18)
    vp.scrivi(1, corde(['Dm', 'Dm', 'Dm', 'Dm'])).scrivi(5, corde(strofa)).scrivi(21, corde(mezzo[:8]), quanto=.8).scrivi(29, corde(mezzo[8:16])).scrivi(37, corde(['As', 'A']), quanto=1.05)
    vp.scrivi(39, corde(strofa[8:]), quanto=1.1).scrivi(47, corde(['Dm', 'C', 'Bb', 'F']), quanto=.85).scrivi(51, corde(['Dm', 'Dm']), quanto=.65)
    liuto = b.parte('liuto', 'liuto', livello=-26.5, lato=-.36, spazio=-10, eq=[('alto', 150, .7)])
    batte = "%62 re4:.5/a re4:.5 la4:.5 re4:.5 re4:.5/a la4:.5 re4:.5 re4:.5 | "
    liuto.scrivi(3, batte + batte)
    voce_ = {'Dm': ('re4', 'la4'), 'C': ('do4', 'sol4'), 'Bb': ('fa4', 're5'), 'F': ('fa4', 'do5'), 'FA': ('fa4', 'la4'), 'Gm': ('re4', 'sol4'), 'As': ('mi4', 'la4'), 'Am': ('mi4', 'la4'), 'D2': ('re4', 'la4'), 'A': ('mi4', 'la4')}
    riga = lambda a: ' | '.join('%58 {0}:.5/a {0}:.5 {1}:.5 {0}:.5 {0}:.5/a {1}:.5 {0}:.5 {0}:.5'.format(*voce_[x]) for x in a)
    liuto.scrivi(5, riga(strofa)).scrivi(29, riga(mezzo[8:16])).scrivi(37, riga(['As', 'A'])).scrivi(39, riga(strofa[8:]), quanto=1.1).scrivi(47, riga(['Dm', 'C', 'Bb', 'F']), quanto=.8)

    # il richiamo
    tema = '''%66 re4:3 fa4 | mi4:1.5 re4:.5 do4:2 | re4:1.5 mi4:.5 fa4 sol4 | la4:4 | %70 do5:2 la4 sol4 | la4:1.5 sol4:.5 fa4 re4 | sol4:1.5 fa4:.5 re4 fa4 | mi4:3 la3 |
              %72 re4:3 fa4 | sol4:1.5 fa4:.5 mi4:2 | re4:1.5 fa4:.5 la4 do5 | do5:3 la4 | %80 re5:3 do5 | sol4:1.5 la4:.5 do5:2 | re5:4 | %66 re5:3'''
    corni = b.parte('corni', 'corni', livello=-19.5, lato=.12, spazio=-5, eq=[('ripiano_alto', 2600, .7, -3), ('campana', 420, .9, 1.5)])
    corni.scrivi(4, "- - - %64 la3").scrivi(5, tema)
    corni.scrivi(29, "%46 fa3+la3:4 | fa3+sib3:4 | la3+do4:4 | sol3+do4:4 | sib3+re4:4 | do4+mi4:4 | sib3+re4:4 | la3+re4:4 | %60 la3+mi4:3 la3")
    corni.scrivi(39, "%78 re4:3 fa4 | sol4:1.5 fa4:.5 mi4:2 | re4:1.5 fa4:.5 la4 do5 | do5:3 la4 | %84 re5:3 do5 | sol4:1.5 la4:.5 do5:2 | re5:4 | re5:3", quanto=1.0)
    celli = b.parte('celli', 'archi_gravi', livello=-23.5, spazio=-7, lato=.24)
    celli.scrivi(4, "- - - %60 la2").scrivi(5, tema, ottava=-1, quanto=.92)
    celli.scrivi(29, "%60 fa3:2 la3:2 | sib3:2 re4:2 | do4:2 la3:2 | sol3:2 mi3:2 | sib2:2 re3:2 | mi3:2 sol3:2 | sib3:2 sol3:2 | la3:4 | %66 la2:4")
    celli.scrivi(39, "%70 la3:3 re4 | mi4:3 do4 | fa3:2 re4:2 | la3:4 | sib3:3 fa3 | sol3:2 mi3:2 | la3:4 | la3:3")

    # la sosta: flauto e cetra, poi gli archi che risalgono
    flauto = b.parte('flauto', 'flauto', livello=-20, lato=-.10, spazio=-6)
    flauto.scrivi(20, "- - - %56 la4:.5 do5:.5").scrivi(21, '''%62 do5^re5:1.5 do5:.5 fa5:2 | mi5:1.5 re5:.5 do5:2 ' | re5:1.5 fa5:.5 la5:2 | sol5:4 ' |
        %68 la5:1.5 sol5:.5 fa5 re5 | do5 fa5 la5 do6 | sol5:1.5 fa5:.5 re5 fa5 | sol5:3.5 -:.5''')
    flauto.scrivi(39, "%60 re6:3 do6 | do6:2 sol5:2 | la5:3 do6 | do6:4 ' | re6:3 do6 | do6:2 sol5:2 | la5:4 | la5:3")
    cetra = b.parte('cetra', 'cetra', livello=-23, lato=.22, spazio=-8)
    cetra.scrivi(21, arpeggio(['fa3 do4 la4 do5 fa5', 'la3 mi4 sol4 do5 mi5', 'sib3 fa4 la4 re5 fa5', 'do4 sol4 do5 re5 sol5', 'sib3 fa4 re5 fa5 la5', 'la3 fa4 do5 fa5 la5', 'sol3 re4 sib4 re5 fa5', 'do4 sol4 do5 re5 sol5'],
                              '0 1 2 3 4 3 2 1', .5, .44, [1, .7, .75, .8, .9, .7, .7, .6]))
    cetra.scrivi(47, "%60 - la4 re5:2 | fa5~mi5:3 do5 | re5:1.5 fa5:.5 la5:2 | sol5:2 mi5:2 | %50 - la4 re5 fa5~mi5:5 | - ")
    cetra.scrivi(54, "%42 re3+la3+re4+mi4+la4:4/r")
    violini = b.parte('violini', 'archi_canto', livello=-21, spazio=-5, lato=-.10)
    canta = "%60 la5:3 fa5 | sol5:1.5 fa5:.5 re5:2 | fa5:1.5 sol5:.5 la5 do6 | sol5:4 | %66 re6:2 do6 la5 | sol5 la5 do6:2 | re6:4 | %70 re6:2 la5:2 | mi6:3"
    violini.scrivi(29, canta).scrivi(38, "- - - %70 la4")
    violini.scrivi(39, "%78 re5:3 fa5 | sol5:1.5 fa5:.5 mi5:2 | re5:1.5 fa5:.5 la5 do6 | do6:3 la5 | %86 re6:3 do6 | sol5:1.5 la5:.5 do6:2 | re6:4 | %70 re6:3")
    b.parte('violini_larghi', 'violini', livello=-27, spazio=-4, lato=-.2).scrivi(29, canta, quanto=.8).scrivi(39, "%60 re5:3 fa5 | sol5:2 mi5:2 | re5:2 la5:2 | do6:4 | re6:4 | sol5:2 do6:2 | re6:7")
    secondi = b.parte('secondi', 'secondi', livello=-28, spazio=-5, lato=-.26)
    armonia = "%44 fa4:4 | mi4:4 | re4+fa4:4 | do4+fa4:4 | do4+fa4:4 | re4+fa4:4 | re4+sib3:4 | re4+mi4:4 | fa4:4 | mi4:4 | re4+fa4:4 | do4+fa4:4 | fa4:4 | mi4:4 | mi4:4 | fa4:4"
    secondi.scrivi(5, armonia).scrivi(21, "%40 la4:4 | sol4:4 | fa4:4 | mi4+sol4:4 | fa4:4 | fa4:4 | re4+sol4:4 | mi4+sol4:4 | %50 re4+la4:4 | re4+fa4:4 | fa4+la4:4 | mi4+sol4:4 | fa4+sib4:4 | mi4+sol4:4 | re4+sib4:4 | re4+la4:4 | mi4+la4:4 | %60 do#4+mi4+la4:4")
    secondi.scrivi(39, "%58 fa4+la4:4 | mi4+sol4:4 | re4+fa4+la4:4 | fa4+la4:4 | re4+fa4+sib4:4 | mi4+sol4:4 | mi4+la4:4 | fa4+la4:4 | %40 fa4+la4:4 | mi4+sol4:4 | re4+fa4:4 | do4+fa4:4 | re4+la4:12")
    viole = b.parte('viole', 'viole', livello=-28, spazio=-6, lato=.10)
    viole.scrivi(5, "%44 la3:4 | sol3:4 | sib3:4 | la3:4 | la3:4 | la3:4 | sol3:4 | la3:4 | la3:4 | sol3:4 | sib3:4 | la3:4 | sib3:4 | sol3:4 | la3:4 | la3:4 | %40 do4:4 | do4:4 | sib3:4 | do4:4 | re4:4 | do4:4 | sib3:4 | do4:4 | %50 la3:4 | sib3:4 | do4:4 | do4:4 | re4:4 | do4:4 | sib3:4 | la3:4 | la3:8")
    viole.scrivi(39, "%56 la3+re4:4 | sol3+do4:4 | fa3+sib3:4 | la3+do4:4 | fa3+sib3:4 | sol3+do4:4 | la3+re4:4 | la3+re4:4 | %38 la3:4 | sol3:4 | sib3:4 | la3:4 | la3:12")
    bassi = b.parte('bassi', 'bassi_svelti', livello=-25, spazio=-9, largo=.6)
    giu = "%60 re2:4 | do2:4 | sib1:4 | fa1:4 | la1:4 | re2:4 | sol1:4 | la1:4 | re2:4 | do2:4 | sib1:4 | fa1:4 | sib1:4 | do2:4 | re2:4 | re2:4"
    bassi.scrivi(1, "%46 re2:16").scrivi(5, giu).scrivi(21, "%46 fa1:4 | la1:4 | sib1:4 | do2:4 | sib1:4 | la1:4 | sol1:4 | do2:4 | %58 re2:4 | sib1:4 | fa1:4 | do2:4 | sib1:4 | do2:4 | sol1:4 | la1:4 | la1:8")
    bassi.scrivi(39, "%74 re2:4 | do2:4 | sib1:4 | fa1:4 | sib1:4 | do2:4 | re2:4 | re2:4 | %48 re2:4 | do2:4 | sib1:4 | fa1:4 | %40 re2:12")
    coro = b.parte('coro', 'coro', livello=-29, spazio=-2, largo=1.2)
    coro.scrivi(35, "%44 re4+sol4:4 | re4+la4:4 | mi4+la4:4 | %56 do#4+mi4+la4:4 | %60 re4+la4:4 | mi4+sol4:4 | re4+fa4+la4:4 | fa4+la4+do5:4 | %66 fa4+sib4+re5:4 | mi4+sol4+do5:4 | mi4+la4+re5:4 | la4+re5:3")

    # tamburi
    grande = b.parte('taiko', 'taiko', livello=-27, spazio=-7)
    grande.scrivi(1, ritmo('6.......', 're2', volte=4)).scrivi(5, ritmo('8...3.4.', 're2', volte=16)).scrivi(29, ritmo('7...3.5.', 're2', volte=8)).scrivi(37, ritmo('8..8..8.8.8.8888', 're2'))
    grande.scrivi(39, ritmo('9..5..7.9.5.7.57', 're2', volte=4)).scrivi(47, ritmo('6...2.3.', 're2', volte=4)).scrivi(51, ritmo('4.......', 're2', volte=2))
    piccolo = b.parte('taiko_piccolo', 'taiko', livello=-32, spazio=-7, lato=-.3)
    piccolo.scrivi(3, ritmo('..3..3.3', 'la3', volte=2)).scrivi(5, ritmo('..4.24.3', 'la3', volte=16)).scrivi(29, ritmo('..5.25.4', 'la3', volte=8)).scrivi(39, ritmo('4.6.46.57.4.6567', 'la3', volte=4)).scrivi(47, ritmo('..4..3.2', 'la3', volte=4))
    b.parte('sonagli', 'percussioni', livello=-40, spazio=-8, lato=.4).scrivi(5, ritmo('5231423151314232', 70, .25, volte=16)).scrivi(29, ritmo('5231423151314232', 70, .25, volte=18))
    timpani = b.parte('timpani', 'timpani', livello=-29, spazio=-5, lato=.1)
    timpani.scrivi(38, ritmo('34456678', 'la2', .5)).scrivi(39, "%80 re3:2 - - | do3:2 - - | sib2:2 - - | fa2:2 - - | sib2:2 - - | do3:2 - - | re3:2 la2 la2 | re3:2 - -")
    piatti = b.parte('piatti', 'percussioni', livello=-34, spazio=-3, lato=-.15)
    piatti.scrivi(39, [*ritmo('7', 57)]).scrivi(43, [*ritmo('6', 57)]).scrivi(21, [*ritmo('3', 81)]).scrivi(29, [*ritmo('4', 81)])
    b.parte('giada', 'giada', livello=-36, lato=-.25, spazio=-1).scrivi(1, "%50 re6:4").scrivi(21, "%50 do6:4 | -:4 | -:4 | sol5:4").scrivi(47, "%50 la5:4").scrivi(53, "%45 - - re6:2")
    b.canta(('corni', 5, 20), ('flauto', 21, 28), ('violini', 29, 37), ('corni', 39, 46), ('violini', 39, 46), ('cetra', 47, 53))
    return b


# ------------------------------------------------------------------ terre aperte, di notte
def terre_notte():
    b = Brano('terre_notte', 'Lucciole e vecchie strade', 34, [(1, 56), (12, 58), (13, 60), (24, 58), (28, 55), (34, 46)], coda=8.0,
              sala=dict(t60=((125, 3.6), (500, 3.9), (2000, 3.0), (8000, 1.3)), durata=6.0, anticipo=0.040, cresce=0.060, taglio=220.0), lufs=-21.5, aria=5.5)
    # il buio: due quinte lente che si spostano ogni due battute
    va_via = [(1, 0), (30, 0), (34.9, -10)]
    bassi = b.parte('bassi', 'bassi', livello=-27.5, spazio=-8, largo=.7, curva=va_via)
    bassi.scrivi(1, "%46 re2:8 | sib1:8 | fa1:8 | la1:8 | re2:8 | sol1:8 | %50 sib1:4 do2:4 | re2:8 | sib1:4 do2:4 | la1:8 | sol1:4 la1:4 | %44 re2:8 | sib1:8 | la1:8 | re2:8 | re2:16")
    celli = b.parte('celli', 'celli', livello=-26.5, spazio=-6, lato=.22, curva=va_via)
    celli.scrivi(1, "%44 la2:8 | fa3:8 | do3:8 | mi3:8 | la2:8 | re3:8 | %48 fa3:4 sol3:4 | la2:8 | fa3:4 sol3:4 | mi3:8 | re3:4 mi3:4 | %42 la2:8 | fa3:8 | mi3:8 | la2:24")
    viole = b.parte('viole', 'viole', livello=-28, spazio=-4, lato=.05, curva=[(1, -8), (3, 0), (30, 0), (34.9, -8)])
    viole.scrivi(1, "%42 fa3+la3:8 | la3+re4:8 | la3+do4:8 | sol3+re4:8 | fa3+la3:8 | sib3+re4:8 | la3+re4:4 sol3+do4:4 | fa3+la3:8 | la3+re4:4 sol3+do4:4 | sol3+do4:8 | sib3+re4:4 sol3+re4:4 | fa3+la3:8 | la3+re4:8 | sol3+re4:8 | fa3+la3:24")
    alti = b.parte('violini', 'violini', livello=-34, spazio=0, lato=-.2, curva=[(1, -14), (5, 0), (12, -4), (14, 1), (24, 0), (34, -10)])
    alti.scrivi(1, "%36 mi5:8 | re5:8 | sol5:8 | mi5:8 | la5:8 | fa5:8 | %40 re5:4 mi5:4 | la5:8 | re6:4 do6:4 | sol5:8 | fa5:4 mi5:4 | mi5:8 | re5:8 | mi5:8 | la5:24")

    # la domanda, tre volte, sempre più vicina; alla fine torna uguale e resta aperta
    flauto = b.parte('flauto', 'flauto', livello=-21, lato=-.14, spazio=-2)
    flauto.scrivi(3, "- %50 la4 re5:1.5 mi5:.5 | fa5~mi5:3.5 -:.5 |").scrivi(5, "- - %46 do5^re5:.5 do5:.5 la4:2.5 -:.5 -")
    flauto.scrivi(8, "- - %50 la4:.5 do5:.5 re5 | %56 fa5:1.5 re5:.5 sol5:2 | mi5:3.5/g -:.5 | - %50 re5:.5 do5:.5 la4 sol4 | la4:3 -")
    flauto.scrivi(25, "- - %48 la5:1.5 sol5:.5 | %44 mi5 re5:2.5 -:.5 |").scrivi(28, "- %48 la4 re5:2 | %44 fa5~mi5:4.5 -:3.5").scrivi(32, "- %34 la4 re5:2 | %30 fa5~mi5:6")
    # il violoncello racconta la via dei regni come la ricorda
    vc = b.parte('violoncello', 'violoncello', livello=-20.5, lato=.16, spazio=-4, eq=[('ripiano_alto', 3200, .7, -3), ('alto', 60, .7)])
    vc.scrivi(12, "- - - %56 la2").scrivi(13, "%60 re3:3 fa3 | mi3:1.5 re3:.5 do3:2 | re3:1.5 mi3:.5 fa3 sol3 | la3:3 - | %66 do4:2 la3 sol3 | %62 la3:1.5 sol3:.5 fa3 re3 | sol3:1.5 fa3:.5 re3 fa3 | mi3:3 la2 |"
                                                 " %66 re3:2 fa3:2 | %60 sol3:1.5 fa3:.5 mi3:2 | %54 re3:4 | %44 re3:3")
    arpa = b.parte('arpa', 'arpa', livello=-26, lato=-.32, spazio=-5)
    arpa.scrivi(13, arpeggio(['sib2 fa3 re4 fa4 la4', 'do3 sol3 mi4 sol4 do5', 're3 la3 fa4 la4 re5*2', 'sib2 fa3 re4 fa4 la4', 'do3 sol3 mi4 sol4 do5', 'la2 mi3 do4 sol4 do5*2', 'sol2 re3 sib3 fa4 la4', 'la2 mi3 re4 sol4 la4', 're3 la3 re4 fa4 la4*2'],
                             '0 1 2 3 4 3 2 3', .5, .42, [1, .6, .7, .7, .85, .65, .6, .6]))
    arpa.scrivi(1, "%44 re3+la3+mi4+la4:8/r | - - - - | - - - - ").scrivi(5, "%40 fa3+do4+sol4+do5:8/r").scrivi(9, "%40 re3+la3+re4+fa4:8/r").scrivi(29, "%38 re3+la3+mi4+fa4:8/r").scrivi(33, "%36 re3+la3+re4+mi4+la4:8/r")
    # le lucciole
    lucciole = b.parte('lucciole', 'celesta', livello=-33, lato=.4, spazio=-1)
    lucciole.scrivi(2, "-:1.5 %40 la5:.5 -:.75 re6:.25 - | -:4 | -:3.5 %34 mi6:.5 | -:.5 sol5:.5 - - -:.75 do6:.25 | - - %38 fa6:.5 mi6:.5 - | -:4 | -:4 | -:4 | - %34 la5:.25 re6:.25 -:.5 - - | - -:.5 mi6:.5 - - ")
    lucciole.scrivi(16, "- - %34 la5:.5 re6:.5 mi6 ").scrivi(20, "- - - %34 mi6:.5 re6:.5").scrivi(24, "- %38 re6:.5 la5:.5 - mi6 | -:4 | - - -:.5 %34 fa6:.25 mi6:.25 - | -:2.5 %36 la5:.5 re6 | -:4 | -:4 | - - %34 sol6:.5 mi6:.5 - | - - - %32 la5 | -:4 | - - - %28 re6")
    vetro = b.parte('vetro', 'vetro', livello=-34, lato=-.45, spazio=1)
    vetro.scrivi(1, "%50 - - la5:2").scrivi(4, "- - - %36 mi6").scrivi(7, "%44 - la5:3").scrivi(11, "%40 - - re6:2").scrivi(17, "%40 la6:4").scrivi(24, "%44 - - - la5").scrivi(27, "%40 re6:4").scrivi(31, "%40 - mi6:3").scrivi(34, "%44 - - la6:2")
    b.parte('tamburone', 'tamburone', livello=-33, spazio=-1).scrivi(1, "%60 la1:4").scrivi(9, "%50 la1:4").scrivi(13, "%70 la1:4").scrivi(21, "%60 la1:4").scrivi(29, "%50 la1:4")
    b.canta(('flauto', 3, 11), ('violoncello', 12, 24), ('flauto', 25, 34))
    return b


# ------------------------------------------------------------------ i boss
def boss():
    b = Brano('boss', 'Il giuramento spezzato', 40, [(1, 144), (24, 144), (25, 141), (31, 141), (32, 146), (33, 146), (40, 146)], giro=True, sala=SALA, lufs=-18.5, aria=4.0)
    # l'ostinazione: gira su re, inciampa sul mi bemolle
    A = 're2 re2 la2 re2 re2 sib2 re2 la2'
    B = 're2 re2 la2 re2 mib3 re3 sib2 la2'
    trova = {'Dm': (A, B), 'Bb': ('sib1 sib1 fa2 sib1 sib1 la2 sib1 fa2', 'sib1 sib1 fa2 sib1 re3 do3 sib2 fa2'), 'FA': ('la1 la1 fa2 la1 la1 do3 la1 fa2',) * 2, 'Gm': ('sol1 sol1 re2 sol1 sol1 sib2 sol1 re2', 'sol1 sol1 re2 sol1 re3 do3 sib2 re2'),
             'Eb': ('mib2 mib2 sib2 mib2 mib2 sol2 mib2 sib2',) * 2, 'C': ('do2 do2 sol2 do2 do2 mi3 do2 sol2',) * 2, 'A': ('la1 la1 mi2 la1 la1 do#3 la1 mi2', 'la1 la1 mi2 la1 sib2 la2 sol2 mi2'),
             'Cm': ('do2 do2 sol2 do2 do2 re3 do2 sol2',) * 2}
    colpi = [1.0, .62, .72, .95, .62, .74, .92, .70]

    def ostinato(accordi, forza):
        righe = []
        for i, a in enumerate(accordi):
            righe.append(' '.join('%{} {}:.5/s'.format(int(100 * forza * c), n) for n, c in zip(trova[a][i % 2].split(), colpi)))
        return ' | '.join(righe)
    I, II = ['Dm'] * 8, ['Dm', 'Bb', 'FA', 'Gm', 'Dm', 'Eb', 'C', 'A']
    III = ['Dm', 'Cm', 'Bb', 'A', 'Gm', 'FA', 'Eb', 'A']
    V = ['Dm', 'Bb', 'FA', 'Gm', 'Dm', 'Eb', 'C', 'A']
    tutto = I + II + III
    fa_posto = [(1, 0), (8.9, 0), (9, -3), (24.9, -3), (25, 0), (32.9, 0), (33, -3), (41, -3)]        # quando cantano gli altri
    celli = b.parte('celli', 'archi_gravi', livello=-21.5, lato=.20, spazio=-11, articola=.6, curva=fa_posto, eq=[('campana', 1800, .8, 3), ('campana', 620, .9, -2.5)])
    celli.scrivi(1, ostinato(tutto, .80)).scrivi(33, ostinato(V, .88))
    bassi = b.parte('bassi', 'bassi_svelti', livello=-24, spazio=-13, largo=.6, articola=.6, curva=fa_posto)
    bassi.scrivi(1, ostinato(tutto, .80), ottava=0).scrivi(33, ostinato(V, .88))
    viole = b.parte('viole', 'viole_svelte', livello=-25, lato=.05, spazio=-10, articola=.6, curva=fa_posto, eq=[('campana', 2200, .8, 3), ('campana', 700, .9, -3)])
    viole.scrivi(3, ostinato(tutto[2:], .72), ottava=1).scrivi(33, ostinato(V, .82), ottava=1)

    # il motivo, largo, negli ottoni
    motto = '''%80 la3:2 re4:2 | fa4:3 mi4 | re4:1.5 do4:.5 la3:2 | sib3:4 | %86 la3:2 re4:2 | sol4:3 fa4 | mi4:1.5 fa4:.5 sol4:2 | la4:4'''
    corni = b.parte('corni', 'corni', livello=-18, lato=-.16, spazio=-6, eq=[('campana', 1150, .8, 3)], curva=[(1, 0), (16.9, 0), (17, -5), (24.9, -5), (25, 0), (41, 0)])
    corni.scrivi(9, motto)
    corni.scrivi(17, "%62 fa3+la3:4 | sol3+do4:4 | fa3+re4:4 | mi3+do#4:4 | sol3+re4:4 | la3+fa4:4 | sib3+sol4:4 | la3+mi4:4")
    corni.scrivi(33, motto.replace('%80', '%88').replace('%86', '%94'))
    tromboni = b.parte('tromboni', 'tromboni', livello=-24, lato=.24, spazio=-7)
    tromboni.scrivi(7, "%40 la2:4 | %60 la2:2 re3:2").scrivi(9, "%74 re3+la3:4 | sib2+fa3:4 | la2+fa3:4 | sol2+re3:4 | re3+la3:4 | mib3+sib3:4 | do3+sol3:4 | %84 la2+mi3:4")
    tromboni.scrivi(25, "%60 re3:4 | -:4 | mib3:4 | -:4").scrivi(33, "%84 re3+la3:4 | sib2+fa3:4 | la2+fa3:4 | sol2+re3:4 | re3+la3:4 | mib3+sib3:4 | do3+sol3:4 | %92 la2+mi3:4")
    trombe = b.parte('trombe', 'trombe', livello=-23.5, lato=.06, spazio=-6, eq=[('ripiano_alto', 4500, .7, -3)])
    trombe.scrivi(13, "%62 la4:2 re5:2 | sol5:3 fa5 | mi5:1.5 fa5:.5 sol5:2 | %72 la5:2 la4:.5/s la4:.5/s la4:.5/s la4:.5/s").scrivi(33, "%80 - - re5 mi5 | fa5:3 mi5 | re5:1.5 do5:.5 la4:2 | sib4:2 re5:2 | %84 la4:2 re5:2 | sol5:3 fa5 | mi5:1.5 fa5:.5 sol5:2 | %90 la5:3 -")

    # gli archi corrono, il coro li guarda dall'alto
    corsa = {'Dm': 're4 fa4 la4 re5 fa5 re5 la4 fa4', 'Cm': 'do4 sol4 do5 re5 sol5 re5 do5 sol4', 'Bb': 'sib3 re4 fa4 sib4 re5 sib4 fa4 re4', 'A': 'la3 do#4 mi4 la4 do#5 la4 mi4 do#4',
             'Gm': 'sol3 re4 sol4 sib4 re5 sib4 sol4 re4', 'FA': 'la3 do4 fa4 la4 do5 fa5 do5 la4', 'Eb': 'sib3 mib4 sol4 sib4 mib5 sib4 sol4 mib4', 'C': 'do4 mi4 sol4 do5 mi5 do5 sol4 mi4'}
    corri = lambda a, f: ' | '.join(' '.join('%{} {}:.25/s'.format(int(100 * f * (1.0 if i % 4 == 0 else .7)), n) for i, n in enumerate(corsa[x].split() * 2)) for x in a)
    vs = b.parte('violini', 'archi_canto', livello=-26, lato=-.12, spazio=-8, articola=.8, anticipa=.6, eq=[('campana', 2600, .8, 2)])
    vs.scrivi(17, corri(III, .70))
    vs.scrivi(9, "%60 - - la4:.5/s re5:.5/s fa5:.5/s la5:.5/s | %66 fa5:3/a mi5 | -:4 | - - sol4:.5/s sib4:.5/s re5:.5/s sol5:.5/s | -:4 | %70 sol5:3/a fa5 | -:4 | %76 la5:4/f")
    se = b.parte('secondi', 'secondi_svelti', livello=-27.5, lato=-.3, spazio=-8, articola=.8, anticipa=.6)
    se.scrivi(33, corri(V, .74))
    tremolo = b.parte('tremolo', 'violini_tremolo', livello=-28, lato=-.05, spazio=-5)
    tremolo.scrivi(5, "%40>64 re5:4 | re5:4 | mib5:4 | re5:4").scrivi(25, "%46>80 la4+re5:8 | sib4+mib5:8 | la4+re5:8 | sib4+mib5:4 | la4+do#5:4").scrivi(33, "%64 re5+la5:4 | re5+sib5:4 | do5+fa5:4 | re5+sol5:4 | re5+la5:4 | mib5+sol5:4 | mi5+sol5:4 | mi5+la5:4")
    coro = b.parte('coro', 'coro', livello=-20, spazio=-4, largo=1.2, eq=[('campana', 1000, .7, 3), ('alto', 160, .7)], curva=[(1, 0), (24.9, 0), (25, -3), (33, -4.5), (41, -4.5)])
    coro.scrivi(17, "%66 la3+re4+la4+re5:4 | sol3+mib4+sol4+do5:4 | fa3+re4+fa4+re5:4 | mi3+la3+mi4+do#5:4 | sol3+re4+sib4+re5:4 | la3+do4+la4+fa5:4 | sib3+sol4+sib4+sol5:4 | la3+do#4+la4+mi5:4")
    coro.scrivi(29, "%40 la3+re4:8 | sib3+mib4:4 | %60 la3+do#4+mi4:4").scrivi(33, "%74 la3+re4+la4:4 | fa3+re4+sib4+re5:4 | fa3+do4+fa4+la4:4 | sol3+re4+sol4+sib4:4 | la3+re4+la4+re5:4 | sol3+mib4+sib4+mib5:4 | sol3+do4+sol4+mi5:4 | la3+do#4+la4+mi5:4")

    # il vuoto in mezzo: resta una viella, sopra la corda che trema
    viella = b.parte('viella', 'viella', livello=-20.5, lato=.12, spazio=-4)
    viella.scrivi(25, "%74 - la4 re5:2 | %84 fa5~mi5:4 ' | - sib4 mib5 fa5 | %90 sol5:1.5 fa5:.5 mib5:2 ' | %84 la5:3/n sol5 | fa5:1.5 mib5:.5 re5:2 ' | %80 mib5:3 sib4 | la4:4")
    cetra = b.parte('cetra', 'cetra', livello=-24, lato=-.22, spazio=-9)
    cetra.scrivi(25, "%70 re3+la3+re4:4/r | - - la4:2/f | mib4+sib4:4/r | - - sib4:2/f | re4+la4+re5:4/r | - - re5:2/f | mib4+sib4+mib5:4/r | la4:4/f")
    liuto = b.parte('liuto', 'liuto', livello=-25, lato=.34, spazio=-11, eq=[('alto', 160, .7)])
    fondo_ = {'Dm': ('re4', 'la4'), 'Bb': ('sib3', 'fa4'), 'FA': ('la3', 'fa4'), 'Gm': ('sol3', 're4'), 'Eb': ('mib4', 'sib4'), 'C': ('do4', 'sol4'), 'A': ('la3', 'mi4'), 'Cm': ('do4', 'sol4')}
    taglia = lambda a: ' | '.join('{0}+{1}:.5/a -:.5 {0}:.5 {0}+{1}:.5/a -:.5 {0}:.5 {0}+{1}:.5/a {0}:.5'.format(*fondo_[x]) for x in a)
    gira = '%80 re4:.5/a -:.5 re4:.5 la4:.5/a -:.5 re4:.5 sib4:.5/a la4:.5 | re4:.5/a -:.5 re4:.5 la4:.5/a mib5:.5 re5:.5 sib4:.5 la4:.5 |'
    liuto.scrivi(3, gira, volte=3, ogni=2).scrivi(9, '%74 ' + taglia(II)).scrivi(17, '%60 ' + taglia(III), quanto=.85).scrivi(33, '%84 ' + taglia(V))

    # tamburi: tre taiko, la grancassa, i piatti
    basso = b.parte('taiko', 'taiko', livello=-21.5, spazio=-10, eq=[('campana', 90, .9, 2)])
    d1, d2 = '9..6..8.9.5.8.68', '9..6..8.9.679789'
    basso.scrivi(1, ritmo('9.......8.......', 'do2', volte=1)).scrivi(3, ritmo(d1 + d1 + d2, 'do2')).scrivi(9, ritmo(d1 * 3 + d2, 'do2')).scrivi(17, ritmo(d1 * 3 + d2, 'do2'))
    basso.scrivi(25, ritmo('9...............9...............9.......8.......9...7...8.7.8888', 'do2')).scrivi(33, ritmo(d1 * 3 + d2, 'do2', forza=1.0))
    alto = b.parte('taiko_alto', 'taiko', livello=-26, spazio=-9, lato=-.34)
    e1, e2 = '..5.35..6.35.35.', '..5.35.56.576787'
    alto.scrivi(3, ritmo(e1 * 2 + e2, 'sol3')).scrivi(9, ritmo(e1 * 3 + e2, 'sol3')).scrivi(17, ritmo('5.35.35.5.35.355', 'sol3', volte=3)).scrivi(23, ritmo(e2, 'sol3')).scrivi(31, ritmo('3.3.4.4.55667788', 'sol3', .5)).scrivi(33, ritmo(e1 * 3 + e2, 'sol3'))
    fitto = b.parte('taiko_fitto', 'taiko', livello=-30, spazio=-9, lato=.36)
    fitto.scrivi(9, ritmo('6343534363435346', 'mi4', .25, volte=8)).scrivi(17, ritmo('6343534363435346', 'mi4', .25, volte=8)).scrivi(32, ritmo('3344455566677788', 'mi4', .25)).scrivi(33, ritmo('7354635473546367', 'mi4', .25, volte=8))
    gc = b.parte('grancassa', 'grancassa', livello=-26, spazio=-7)
    gc.scrivi(1, ritmo('9', 'do2')).scrivi(9, ritmo('9', 'do2')).scrivi(13, ritmo('7', 'do2')).scrivi(17, ritmo('9', 'do2')).scrivi(21, ritmo('7', 'do2')).scrivi(25, ritmo('9.......', 'do2', volte=6, passo=1.0)).scrivi(33, ritmo('9.......', 'do2', volte=4))
    piatti = b.parte('piatti', 'percussioni', livello=-29, spazio=-5, lato=.1)
    for q, f in ((1, 7), (9, 8), (13, 5), (17, 8), (25, 6), (33, 9), (37, 7)):
        piatti.scrivi(q, ritmo(str(f), 57))
    timpani = b.parte('timpani', 'timpani', livello=-26, spazio=-7, lato=-.1)
    timpani.scrivi(9, "%80 re3:4 | sib2:4 | fa2:4 | sol2:4 | re3:4 | mib3:4 | do3:4 |").scrivi(16, ritmo('8..8..8.', 'la2')).scrivi(24, ritmo('8..8..8.', 'la2')).scrivi(32, ritmo('45566778', 'la2')).scrivi(33, "%88 re3:4 | sib2:4 | fa2:4 | sol2:4 | re3:4 | mib3:4 | do3:4 |").scrivi(40, ritmo('8..8..88', 'la2'))
    b.canta(('celli', 1, 8), ('corni', 9, 16), ('coro', 17, 24), ('viella', 25, 32), ('corni', 33, 40))
    return b


# ------------------------------------------------------------------ momenti
def momento_vittoria():
    """Il boss è caduto. L'unica volta in cui la domanda trova la risposta: la re mi fa# … re."""
    b = Brano('momento_vittoria', 'La risposta', 3, [(1, 118), (2, 118), (3, 104)], testa=.04, coda=3.6, sala=dict(VALLE, durata=4.6), lufs=-17.0)
    b.parte('corni', 'corni', livello=-20, lato=.14, spazio=-6).scrivi(1, "%88 la3:.5 la3:.5 re4 mi4:.5 fa#4:.5 mi4 | %94 la4:3 re4 | %84 re4+la4:6")
    b.parte('trombe', 'trombe', livello=-22, lato=-.12, spazio=-6, eq=[('ripiano_alto', 4500, .7, -3)]).scrivi(1, "%84 la4:.5 la4:.5 re5 mi5:.5 fa#5:.5 mi5 | %92 la5:3 fa#5 | %80 re5+fa#5:6")
    b.parte('tromboni', 'tromboni', livello=-24, lato=.26, spazio=-7).scrivi(1, "%76 sib2+fa3:2 do3+sol3:2 | re3+la3:4 | re3+la3:6")
    b.parte('violini', 'archi_canto', livello=-24, lato=-.1, spazio=-6).scrivi(1, "%74 re5:.5 re5:.5 fa5 sol5 sol5 | %86 la5+re6:4 | %76 la5+re6:6").scrivi(1, "%60 fa5:2 mi5:2 | fa#5:4")
    b.parte('archi', 'celli', livello=-25, spazio=-6, lato=.2).scrivi(1, "%70 sib2:2 do3:2 | re3+la3+fa#4:10")
    b.parte('coro', 'coro', livello=-25, spazio=-3, largo=1.2).scrivi(1, "%60 re4+fa4:2 mi4+sol4:2 | %80 la3+re4+fa#4+la4:10")
    b.parte('cetra', 'cetra', livello=-24, lato=-.2, spazio=-7).scrivi(1.75, "%60 la3:.12 re4:.12 mi4:.12 fa#4:.12 la4:.12 re5:.12 mi5:.14 fa#5:.14 |".replace('|', '')).scrivi(3, "%70 re4+la4+re5+fa#5+la5:5/r")
    b.parte('campanelli', 'campanelli', livello=-31, lato=.35, spazio=-3).scrivi(2, "%70 la6:.5 fa#6:.5 re6 - - | %60 re6+la6:4")
    b.parte('taiko', 'taiko', livello=-23, spazio=-8).scrivi(1, ritmo('8.7.8.789...7...9', 'do2'))
    b.parte('timpani', 'timpani', livello=-25, spazio=-6).scrivi(1, "%76 sib2:2 do3:2 | %90 re3:1.5 la2:.5 re3:2 |").scrivi(3, "%84 re3:4")
    b.parte('piatti', 'percussioni', livello=-27, spazio=-4).scrivi(2, ritmo('8', 57)).scrivi(3, ritmo('5', 57))
    b.canta(('trombe', 1, 3))
    return b


def momento_caduta():
    """Si cade: il motivo al contrario, e il re non arriva."""
    b = Brano('momento_caduta', 'Il lume che si spegne', 2, [(1, 84), (2, 72)], testa=.05, coda=3.6, sala=VALLE, lufs=-20.0, aria=4.0)
    b.parte('viella', 'viella', livello=-20, lato=.05, spazio=-3).scrivi(1, "%74 fa5:1.2/n mi5:.8 re5 la4 | %58 do5^sib4:2 la4:3")
    b.parte('celli', 'celli', livello=-22, spazio=-6, lato=.2).scrivi(1, "%64 re3+la3:4 | %50 sol2+re3:2 la2+mi3:4")
    b.parte('viole', 'viole', livello=-26, spazio=-5).scrivi(1, "%50 fa4:4 | sib3+re4:2 sol3+re4:4")
    b.parte('bassi', 'bassi', livello=-25, spazio=-8, largo=.6).scrivi(1, "%64 re2:4 | sol1:2 la1:4")
    b.parte('tamburone', 'tamburone', livello=-23, spazio=-4).scrivi(1, "%95 la1:2 %50 la1:4")
    b.parte('vetro', 'vetro', livello=-32, spazio=0, lato=-.3).scrivi(2, "- - %60 la5 mi6")
    return b


def momento_livello():
    """Un livello in più: la scala si apre verso l'alto, in tono maggiore."""
    b = Brano('momento_livello', 'Un gradino', 2, [(1, 116), (2, 104)], testa=.03, coda=2.6, sala=VILLAGGIO, lufs=-17.5)
    b.parte('arpa', 'arpa', livello=-22, lato=-.25, spazio=-7).scrivi(1, "%62 fa3:.125 la3:.125 do4:.125 re4:.125 fa4:.125 la4:.125 do5:.125 re5:.125 fa5:.125 la5:.125 do6:.125 re6:.125 %76 fa6+do6+la5:2.5")
    b.parte('cetra', 'cetra', livello=-22, lato=.2, spazio=-7).scrivi(1, "%70 do5:.5 re5:.5 fa5:.5 %84 la5:4")
    b.parte('corni', 'corni', livello=-23, spazio=-5, lato=.15).scrivi(1, "%62 sib3+re4:1.5 %78 la3+do4+fa4:3.5")
    b.parte('violini', 'archi_canto', livello=-24, spazio=-5, lato=-.15).scrivi(1, "%62 re5+fa5:1.5 %78 fa5+la5+do6:3.5")
    b.parte('celli', 'celli_svelti', livello=-25, spazio=-7, lato=.2).scrivi(1, "%66 sib2:1.5 %76 fa2+do3:3.5")
    b.parte('campanelli', 'campanelli', livello=-28, lato=.35, spazio=-3).scrivi(1, "-:1.5 %70 do6:.25 fa6:.25 la6:2")
    b.parte('taiko', 'taiko', livello=-26, spazio=-8).scrivi(1, ritmo('6.38', 're2'))
    b.parte('giada', 'giada', livello=-29, spazio=0, lato=-.4).scrivi(1, "-:1.5 %70 fa6:2")
    return b


def momento_missione():
    """Una missione finita: tre corde e un rintocco di giada."""
    b = Brano('momento_missione', 'Fatto', 1, [(1, 100)], testa=.02, coda=2.6, sala=VILLAGGIO, lufs=-19.0)
    b.parte('cetra', 'cetra', livello=-20, lato=-.1, spazio=-7).scrivi(1, "%66 la4:.33 do5:.33 re5:.34 %78 fa5:3")
    b.parte('koto', 'koto', livello=-25, lato=.25, spazio=-8).scrivi(1, "%50 - fa3+do4+la4:3/r")
    b.parte('giada', 'giada', livello=-26, lato=.3, spazio=-2).scrivi(1, "- %70 do6:2")
    b.parte('archi', 'viole', livello=-29, spazio=-4).scrivi(1, "%50 -:.8 fa3+do4+la4:2.4")
    return b


def momento_luogo():
    """Un luogo che non si era mai visto: il flauto lo nomina, gli archi lo aprono."""
    b = Brano('momento_luogo', 'Oltre la curva', 1, [(1, 76)], testa=.05, coda=5.0, sala=VALLE, lufs=-20.0)
    b.parte('flauto', 'flauto', livello=-20, lato=.1, spazio=-3).scrivi(1, "%62 la4:.66 re5:.67 fa5:.67 %70 sol5^la5:3.5")
    b.parte('arpa', 'arpa', livello=-25, lato=-.3, spazio=-5).scrivi(1, "%50 re3:.33 la3:.33 re4:.34 fa4:.33 la4:.33 re5:.34 %56 sib2+fa3+re4+la4+do5:4/r")
    b.parte('archi', 'violini', livello=-26, spazio=-4, lato=-.1).scrivi(1, "%44 re5:2 %62 re5+la5:4")
    b.parte('viole', 'viole', livello=-26, spazio=-5, lato=.1).scrivi(1, "%44 fa4+la4:2 %58 fa4+do5:4")
    b.parte('celli', 'celli', livello=-25, spazio=-6, lato=.2).scrivi(1, "%50 re3+la3:2 %60 sib2+fa3:4")
    b.parte('vetro', 'vetro', livello=-31, spazio=0, lato=.4).scrivi(1, "- - %70 la5:2")
    return b


BRANI = {
    'villaggio_giorno': villaggio_giorno, 'villaggio_notte': villaggio_notte, 'terre_giorno': terre_giorno, 'terre_notte': terre_notte, 'boss': boss,
    'momento_vittoria': momento_vittoria, 'momento_caduta': momento_caduta, 'momento_livello': momento_livello, 'momento_missione': momento_missione, 'momento_luogo': momento_luogo,
}
