"""Le musiche dell'ultimo scontro e dei due finali (note/finale.md); come si scrivono e chi le suona: orchestra.py.

  · **tegata** «Di proprio pugno»: è la melodia del villaggio di giorno (brani.py), quella che si sente al livello 1, sopra un passo che zoppica e accordi che non le vogliono bene. Chi combatte
    ha davanti sé stesso, e anche la musica è la sua;
  · **finale_no** «Una risposta»: il motivo di tutto il gioco, `la re fa~mi`, che sale tre volte e ricade senza arrivare a casa. Qui, dopo il coro e dopo un silenzio, arriva;
  · **finale_si** «Il garante»: lo stesso motivo, basso, nelle voci. Non arriva. In fondo tre campane, e poi una quarta."""
from orchestra import Brano, arpeggio, ritmo
from brani import SALA, VALLE

FOGLIO = dict(t60=((125, 2.6), (500, 2.7), (2000, 2.0), (8000, 0.9)), durata=4.4, anticipo=0.030, cresce=0.035, taglio=180.0)


# ------------------------------------------------------------------ lo scontro
def tegata():
    b = Brano('tegata', 'Di proprio pugno', 40, [(1, 138), (24, 138), (25, 132), (31, 134), (33, 142), (40, 142)], giro=True, sala=SALA, lufs=-18.5, aria=4.0)
    # il passo: tre, tre e due, con un gradino di mezzo tono sotto il piede
    trova = {'Dm': ('re2 - - re2 - - la2 sib2', 're2 - re3 mib3 - re3 la2 sib2'), 'Bb': ('sib1 - - sib1 - - fa2 la2', 'sib1 - sib2 la2 - fa2 sib1 do2'), 'Gm': ('sol1 - - sol1 - - re2 mib2', 'sol1 - sol2 la2 - sib2 re2 mib2'),
             'Eb': ('mib2 - - mib2 - - sib2 do3', 'mib2 - mib3 re3 - sib2 sol2 sib2'), 'A': ('la1 - - la1 - - mi2 fa2', 'la1 - la2 sib2 - la2 sol2 mi2'), 'F': ('fa2 - - fa2 - - do3 re3', 'fa2 - la2 do3 - la2 fa2 do2'), 'C': ('do2 - - do2 - - sol2 la2', 'do2 - do3 re3 - do3 sol2 la2')}
    colpi = [1.0, .6, .72, .96, .6, .72, .86, .78]

    def passo(accordi, forza):
        righe = []
        for i, a in enumerate(accordi):
            righe.append(' '.join('-:.5' if n == '-' else '%{} {}:.5/s'.format(int(100 * forza * c), n) for n, c in zip(trova[a][i % 2].split(), colpi)))
        return ' | '.join(righe)
    I = ['Dm'] * 8
    canto_su = ['Dm', 'Bb', 'Gm', 'Eb', 'Dm', 'Bb', 'Gm', 'A']
    III = ['Bb', 'C', 'Dm', 'Dm', 'Gm', 'Eb', 'A', 'A']
    fa_posto = [(1, 0), (8.9, 0), (9, -3), (24.9, -3), (25, -2), (32.9, 0), (33, -2.5), (41, -2.5)]
    celli = b.parte('celli', 'archi_gravi', livello=-21.5, lato=.20, spazio=-11, articola=.6, curva=fa_posto, eq=[('campana', 1800, .8, 3), ('campana', 620, .9, -2.5)])
    celli.scrivi(1, passo(I, .78)).scrivi(9, passo(canto_su, .80)).scrivi(17, passo(III, .82)).scrivi(33, passo(canto_su, .90))
    bassi = b.parte('bassi', 'bassi_svelti', livello=-24, spazio=-13, largo=.6, articola=.6, curva=fa_posto)
    bassi.scrivi(1, passo(I, .78)).scrivi(9, passo(canto_su, .80)).scrivi(17, passo(III, .82)).scrivi(33, passo(canto_su, .90))
    # la melodia del villaggio: prima un flauto da lontano, che non sa ancora dove si trova
    casa = '''%62 la4 re5:.5 do5:.5 la4 do5 | re5:1.5 fa5:.5 mib5:.5 re5:.5 do5 | la4 re5:.5 do5:.5 la4:.5 sol4:.5 fa4 | %56 sol4:3 - |
              %66 la4 re5:.5 do5:.5 la4 do5 | %70 re5:1.5 fa5:.5 sol5:.5 fa5:.5 re5 | fa5:.5 re5:.5 do5 sib4:.5 re5:.5 sol4 | %64 la4:3 -'''
    b.parte('flauto', 'flauto', livello=-22.5, lato=.16, spazio=-2).scrivi(3, "%50 - la4 re5:.5 do5:.5 la4 | do5 re5:2 - | - la4 re5:.5 do5:.5 la4 | %44 sib4:3 -")
    corni = b.parte('corni', 'corni', livello=-18, lato=-.16, spazio=-6, eq=[('campana', 1150, .8, 3)])
    corni.scrivi(9, casa.replace('%62', '%82').replace('%56', '%76').replace('%66', '%86').replace('%70', '%90').replace('%64', '%84'), ottava=-1)
    corni.scrivi(17, "%64 fa3+re4:4 | sol3+mi4:4 | la3+fa4:4 | la3+fa4:4 | sib3+sol4:4 | sib3+sol4:4 | la3+mi4:4 | la3+do#4:4")
    corni.scrivi(33, casa.replace('%62', '%90').replace('%56', '%84').replace('%66', '%94').replace('%70', '%96').replace('%64', '%92'), ottava=-1)
    trombe = b.parte('trombe', 'trombe', livello=-23, lato=.08, spazio=-6, eq=[('ripiano_alto', 4500, .7, -3)])
    trombe.scrivi(33, casa.replace('%62', '%78').replace('%56', '%72').replace('%66', '%84').replace('%70', '%86').replace('%64', '%82')).scrivi(16, "%62 - - la4:.5/s la4:.5/s la4:.5/s la4:.5/s")
    tromboni = b.parte('tromboni', 'tromboni', livello=-24, lato=.24, spazio=-7)
    acc = "{0} re3+la3:4 | sib2+fa3:4 | sol2+re3:4 | mib3+sib3:4 | re3+la3:4 | sib2+fa3:4 | sol2+re3:4 | {1} la2+mi3:4"
    tromboni.scrivi(9, acc.format('%72', '%80')).scrivi(17, "%66 sib2+fa3:4 | do3+sol3:4 | re3+la3:4 | re3+la3:4 | sol2+re3:4 | mib3+sib3:4 | la2+mi3:4 | %80 la2+mi3:4").scrivi(33, acc.format('%86', '%92'))
    # gli archi corrono, il coro conta le firme
    corsa = {'Dm': 're4 la4 re5 mib5 re5 la4 fa4 la4', 'Bb': 're4 fa4 sib4 re5 fa5 re5 sib4 fa4', 'Gm': 'sol4 sib4 re5 sol5 re5 sib4 sol4 re4', 'Eb': 'mib4 sol4 sib4 mib5 sol5 mib5 sib4 sol4', 'A': 'la3 do#4 mi4 la4 do#5 la4 mi4 do#4', 'C': 'do4 mi4 sol4 do5 mi5 do5 sol4 mi4'}
    corri = lambda a, f: ' | '.join(' '.join('%{} {}:.25/s'.format(int(100 * f * (1.0 if i % 8 in (0, 3, 6) else .66)), n) for i, n in enumerate(corsa[x].split() * 2)) for x in a)
    b.parte('violini', 'archi_canto', livello=-26, lato=-.12, spazio=-8, articola=.8, anticipa=.6, eq=[('campana', 2600, .8, 2)]).scrivi(17, corri(III, .74)).scrivi(33, corri(canto_su, .70))
    b.parte('tremolo', 'violini_tremolo', livello=-28.5, lato=-.05, spazio=-5).scrivi(5, "%38>62 re5:4 | mib5:4 | re5:4 | do#5+la4:4").scrivi(25, "%40>74 la4+re5:8 | sol4+mib5:8 | la4+re5:8 | sib4+mib5:4 | la4+do#5:4")
    coro = b.parte('coro', 'coro', livello=-20, spazio=-4, largo=1.2, eq=[('campana', 1000, .7, 3), ('alto', 160, .7)], curva=[(1, 0), (24.9, 0), (25, -4), (33, -4), (41, -4)])
    coro.scrivi(17, "%68 fa3+re4+fa4+re5:4 | sol3+mi4+sol4+do5:4 | la3+fa4+la4+re5:4 | la3+fa4+la4+fa5:4 | sib3+sol4+sib4+re5:4 | sib3+sol4+sib4+mib5:4 | la3+mi4+la4+mi5:4 | la3+do#4+la4+mi5:4")
    coro.scrivi(33, "%74 la3+re4+la4:4 | sib3+re4+fa4+sib4:4 | sol3+re4+sol4+sib4:4 | sol3+mib4+sib4:4 | la3+re4+fa4+la4:4 | sib3+re4+fa4+sib4:4 | sol3+re4+sol4+sib4:4 | %84 la3+do#4+mi4+la4:4")
    # in mezzo resta un koto da solo, con la melodia com'era a casa sua. Sotto, un cuore
    koto = b.parte('koto', 'koto', livello=-20, lato=-.10, spazio=-5)
    koto.scrivi(25, "%66 la4 re5:.5 do5:.5 la4 do5 | re5:1.5 fa5:.5 mi5:.5 re5:.5 do5 | la4 re5:.5 do5:.5 la4:.5 sol4:.5 fa4 | %58 sol4:4 | %66 la4 re5:.5 do5:.5 la4 do5 | re5:1.5 fa5:.5 mib5:.5 re5:.5 sib4 | %72 mib5:.5 re5:.5 sib4 sol4:.5 sib4:.5 mib4 | %60 la4:4")
    b.parte('voce', 'voce_sola', livello=-26, lato=.12, spazio=-2).scrivi(29, "%44 re4:4 | mib4:4 | %54 mib4:4 | %60 mi4:4")
    liuto = b.parte('liuto', 'liuto', livello=-25, lato=.34, spazio=-11, eq=[('alto', 160, .7)])
    f2 = {'Dm': ('re4', 'la4'), 'Bb': ('sib3', 'fa4'), 'Gm': ('sol3', 're4'), 'Eb': ('mib4', 'sib4'), 'A': ('la3', 'mi4')}
    taglia = lambda a: ' | '.join('{0}+{1}:.5/a -:.5 {0}:.5 {0}+{1}:.5/a -:.5 {0}:.5 {0}+{1}:.5/a {1}:.5/a'.format(*f2[x]) for x in a)
    liuto.scrivi(5, '%66 ' + taglia(['Dm'] * 4)).scrivi(9, '%72 ' + taglia(canto_su)).scrivi(33, '%84 ' + taglia(canto_su))
    # i tamburi
    basso = b.parte('taiko', 'taiko', livello=-21, spazio=-10, eq=[('campana', 90, .9, 2)])
    d1, d2, d3 = '9.....8.....7.6.', '9.....8.....7879', '9..5..8..5..9.78'
    basso.scrivi(1, ritmo(d1 * 3 + d2, 'do2', volte=2)).scrivi(9, ritmo(d3 * 3 + d2, 'do2', volte=2)).scrivi(17, ritmo(d3 * 3 + d2, 'do2', volte=2)).scrivi(25, ritmo('8..5............', 'do2', volte=6)).scrivi(31, ritmo('8..5..8..5..8..58.8.8.8.88888999', 'do2')).scrivi(33, ritmo(d3 * 3 + d2, 'do2', volte=2, forza=1.0))
    alto = b.parte('taiko_alto', 'taiko', livello=-26, spazio=-9, lato=-.34)
    alto.scrivi(5, ritmo('...5..5...5.5.6.', 'sol3', volte=4)).scrivi(9, ritmo('...6.56...6.5676', 'sol3', volte=8)).scrivi(17, ritmo('5.35.35.5.35.655', 'sol3', volte=8)).scrivi(33, ritmo('6.46.46.6.46.767', 'sol3', volte=8))
    b.parte('taiko_fitto', 'taiko', livello=-30.5, spazio=-9, lato=.36).scrivi(17, ritmo('6343534363435346', 'mi4', .25, volte=8)).scrivi(32, ritmo('3344455566677788', 'mi4', .25)).scrivi(33, ritmo('7354635473546367', 'mi4', .25, volte=8))
    b.parte('legnetti', 'legnetti', livello=-32, spazio=-8, lato=.44).scrivi(1, ritmo('..5..5.3', 79, volte=8)).scrivi(25, ritmo('....5...', 72, volte=6))
    b.parte('grancassa', 'grancassa', livello=-26, spazio=-7).scrivi(1, ritmo('9', 'do2')).scrivi(9, ritmo('9', 'do2')).scrivi(17, ritmo('9', 'do2')).scrivi(21, ritmo('7', 'do2')).scrivi(33, ritmo('9', 'do2')).scrivi(37, ritmo('8', 'do2'))
    piatti = b.parte('piatti', 'percussioni', livello=-29, spazio=-5, lato=.1)
    for q, f in ((9, 7), (17, 8), (33, 9), (37, 6)):
        piatti.scrivi(q, ritmo(str(f), 57))
    b.parte('campana', 'campana', livello=-27, spazio=-2, lato=-.2).scrivi(1, "%60 re4:4 | -:4 | -:4 | -:4 | re4:4").scrivi(25, "%54 re4:4 | -:4 | -:4 | -:4 | mib4:4").scrivi(33, "%70 re4:4")
    b.canta(('flauto', 3, 6), ('corni', 9, 16), ('coro', 17, 24), ('koto', 25, 32), ('corni', 33, 40))
    return b


# ------------------------------------------------------------------ «No»
def finale_no():
    b = Brano('finale_no', 'Una risposta', 21, [(1, 66), (2, 66), (3, 84), (5, 100), (6, 60), (8, 60), (9, 74), (14, 76), (16, 66), (18, 70), (20, 62), (21, 48)], testa=.03, coda=6.0, sala=dict(VALLE, durata=5.0), lufs=-18.0, aria=5.0)
    # la domanda, com'è sempre stata: sale e ricade
    b.parte('flauto', 'flauto', livello=-20, lato=.12, spazio=-3).scrivi(1, "%56 - la4 re5:2 | %60 fa5~mi5:4").scrivi(16, "%50 la4 re5:.5/m do5:.5 la4 do5 | re5:1.5 fa#5:.5 mi5:.5 re5:.5 do5 | %54 la4 re5:.5 do5:.5 la4:.5 sol4:.5 fa#4 | %46 mi4:3 - | %50 la4 re5 fa#5 mi5 | %44 re5:4")
    b.parte('cetra', 'cetra', livello=-23, lato=-.22, spazio=-6).scrivi(1, "%50 re3+la3+re4:4/r | la2+mi3+do4:4/r").scrivi(9, "%62 re3+la3+re4+fa#4:4/r | -:4 | sol3+re4+si4:4/r | -:4 | re3+la3+fa#4+la4:4/r").scrivi(20, "%46 re3+la3+re4+fa#4:4/r | %44 re3+la3+re4+fa#4+la4+re5:4/r")
    # il coro dei «no»: uno, poi due, poi tutti
    b.parte('taiko', 'taiko', livello=-21.5, spazio=-8, eq=[('campana', 90, .9, 2)]).scrivi(3, ritmo('5.......6.......', 'do2')).scrivi(4, ritmo('6...6...7...7...', 'do2')).scrivi(5, ritmo('7.7.8.8.8.899999', 'do2')).scrivi(9, ritmo('9.......', 'do2')).scrivi(13, ritmo('8.......', 'do2'))
    b.parte('celli', 'celli', livello=-23, lato=.2, spazio=-6).scrivi(3, "%44>70 re3:4 | mib3:4 | %80 mi3:2 fa3:2").scrivi(9, "%74 re3+la3:4 | si2+fa#3:4 | sol2+re3:4 | la2+mi3:4 | re3+la3:4 | sol2+re3:4 | %60 la2+mi3:4").scrivi(16, "%44 re3:4 | sib2:4 | fa#3:4 | la2:4 | %40 re3+la3:4 | re3+la3:4")
    b.parte('bassi', 'bassi', livello=-25, spazio=-8).scrivi(4, "%60 re2:4 | %76 re2:4").scrivi(9, "%74 re2:4 | si1:4 | sol1:4 | la1:4 | re2:4 | sol1:4 | %56 la1:4").scrivi(20, "%40 re2:8")
    voci = b.parte('coro', 'coro', livello=-20, spazio=-3, largo=1.3, eq=[('campana', 1000, .7, 2.5), ('alto', 150, .7)])
    voci.scrivi(3, "%30>46 la3+re4:4 | %50>66 la3+mib4+sol4:4 | %74>92 la3+re4+fa4+la4:2 la3+mi4+sol4+do5:2")
    # il silenzio: resta un filo di violini, poi la voce del re, una nota sola
    b.parte('filo', 'violini', livello=-31, spazio=-1, lato=-.1).scrivi(6, "%30 la5:8").scrivi(8, "%26 la5:4")
    b.parte('campana', 'campana', livello=-20, spazio=0).scrivi(7, "%70 re3:4").scrivi(21, "%50 re4:4")
    voci.scrivi(7, "%40 re3:8")
    # e adesso arriva: la re fa# … re
    risposta = "%84 la4 re5:2 fa#5 | %88 fa#5:3 mi5 | %84 re5:1.5 mi5:.5 fa#5 la5 | %80 mi5:4 | %88 la4 re5:2 fa#5 | %92 si5:2 la5 fa#5 | %72 mi5:3 fa#5:.5 mi5:.5"
    b.parte('violini', 'archi_canto', livello=-19.5, spazio=-5, lato=-.08).scrivi(9, risposta).scrivi(16, "%50 re5:4")
    b.parte('secondi', 'secondi', livello=-25, spazio=-5, lato=-.25).scrivi(9, "%66 fa#4+la4:4 | re4+fa#4:4 | re4+si4:4 | do#4+la4:4 | fa#4+la4:4 | si4+re5:4 | %56 la4+do#5:4").scrivi(16, "%40 fa#4+la4:4 | re4+fa4:4 | la3+fa#4:4 | la3+do#4:4 | %36 fa#4+la4:8")
    b.parte('corni', 'corni', livello=-22, lato=.16, spazio=-5).scrivi(9, "%74 - la3 re4:2 | fa#4:3 mi4 | re4:4 | la3:4 | %80 - la3 re4:2 | %84 sol4:3 fa#4 | %64 mi4:4")
    voci.scrivi(9, "%74 la3+re4+fa#4+la4:4 | si3+re4+fa#4+si4:4 | si3+re4+sol4+si4:4 | la3+do#4+mi4+la4:4 | la3+re4+fa#4+la4:4 | si3+re4+sol4+si4:4 | %58 la3+do#4+mi4+la4:4").scrivi(20, "%34 la3+re4+fa#4+la4:8")
    b.parte('timpani', 'timpani', livello=-25, spazio=-6).scrivi(9, "%80 re3:4").scrivi(13, "%72 re3:4")
    b.parte('piatti', 'percussioni', livello=-28, spazio=-4).scrivi(9, ritmo('7', 57)).scrivi(13, ritmo('4', 57))
    b.parte('arpa', 'arpa', livello=-25, lato=.3, spazio=-6).scrivi(9, arpeggio(['re3 la3 re4 fa#4 la4', 'si2 fa#3 si3 re4 fa#4', 'sol2 re3 si3 re4 sol4', 'la2 mi3 la3 do#4 mi4', 're3 la3 re4 fa#4 la4', 'sol2 re3 si3 re4 sol4', 'la2 mi3 la3 do#4 mi4'], '0 1 2 3 4 3 2 1', .5, .50))
    # il villaggio, da lontano: è mattina
    b.parte('koto', 'koto', livello=-25, lato=-.3, spazio=-5).scrivi(16, arpeggio(['re3 la3 fa#4 la4 re5', 'sib2 fa3 re4 la4 re5', 're3 la3 fa#4 la4 re5', 'la2 mi3 do#4 la4 mi5'], '0 2 4 1 3 4 2 3', .5, .38))
    b.parte('campanelli', 'campanelli', livello=-33, lato=.35, spazio=-1).scrivi(9, "%50 re6 la5 fa#6:2").scrivi(18, "%36 la5:2 re6:2").scrivi(21, "%40 re6+la6:4")
    b.canta(('flauto', 1, 2), ('coro', 3, 5), ('violini', 9, 15), ('flauto', 16, 21))
    return b


# ------------------------------------------------------------------ «Sì»
def finale_si():
    b = Brano('finale_si', 'Il garante', 15, [(1, 58), (3, 60), (8, 62), (12, 56), (14, 50), (15, 44)], testa=.03, coda=7.0, sala=dict(FOGLIO, durata=5.2), lufs=-18.5, aria=5.0)
    b.parte('campana', 'campana', livello=-19, spazio=0).scrivi(1, "%70 re3:4").scrivi(12, "%54 re4:4 | %54 la3:4 | %54 fa3:4 | %72 re3:4")          # tre, e la quarta sotto
    voci = b.parte('coro', 'coro', livello=-20, spazio=-3, largo=1.3, eq=[('campana', 900, .7, 2.5), ('alto', 130, .7)])
    voci.scrivi(1, "%40>56 re3+la3:8 | %58 re3+la3+fa4:4 | sib2+fa3+re4:4 | %64 sol2+re3+sib3:4 | la2+mi3+do#4:4 | %68 re3+la3+fa4+la4:4 | mib3+sib3+sol4:4 | %62 re3+la3+fa4:4 | sib2+fa3+re4+sol4:4 | %56 la2+mi3+la3+mi4:4 | %46 re3+la3+mi4:16")
    b.parte('viella', 'viella', livello=-20, lato=.12, spazio=-4).scrivi(3, "%64 - la3 re4:2 | %72 fa4~mi4:4 ' | - la3 re4 mi4 | %76 fa4:1.5 mi4:.5 do#4:2 ' | %78 la4:3/n sol4 | fa4:1.5 mib4:.5 re4:2 ' | %70 - la3 re4:2 | %74 sol4~fa4:4 | %60 mi4:4")
    b.parte('celli', 'celli', livello=-24, lato=.2, spazio=-6).scrivi(3, "%50 re3:4 | sib2:4 | sol2:4 | la2:4 | %58 re3:4 | mib3:4 | re3:4 | sib2:4 | %50 la2:4 | %42 re3:16")
    b.parte('bassi', 'bassi', livello=-25, spazio=-8).scrivi(1, "%46 re2:8").scrivi(7, "%60 re2:4 | mib2:4 | re2:4 | sib1:4 | la1:4 | %46 re2:16")
    b.parte('violini', 'violini_tremolo', livello=-30, spazio=-3, lato=-.1).scrivi(7, "%36>54 la5:4 | sib5:4 | la5:4 | sol5:4 | %44 mi5:4")
    b.parte('taiko', 'taiko', livello=-24, spazio=-7, eq=[('campana', 90, .9, 2)]).scrivi(3, ritmo('7.......5.......', 'do2', volte=4)).scrivi(7, ritmo('8.....5.6.......', 'do2', volte=4)).scrivi(15, ritmo('8', 'do2'))
    b.parte('cetra', 'cetra', livello=-24, lato=-.22, spazio=-7).scrivi(3, "%50 re3+la3+re4:4/r | -:4 | sol2+re3+sib3:4/r | -:4 | %58 re3+la3+re4:4/r")
    b.canta(('viella', 3, 11), ('coro', 12, 15))
    return b


BRANI = {'tegata': tegata, 'finale_no': finale_no, 'finale_si': finale_si}
