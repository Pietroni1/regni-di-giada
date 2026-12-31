"""Le bestie grandi, scolpite come il lupo: orso, tigre e leone di giada. Gli attrezzi e le istruzioni stanno in belve.py, che raccoglie da sé il dizionario SPECIE
in fondo.

    python3 tools/effetti/belve.py --solo orso            # come ogni altra specie (belve.py, in testa)

Un orso non è un lupo più grosso: poggia tutta la pianta dietro, ha cinque dita in fila, la gobba dei muscoli della spalla più alta della testa, il cranio largo col
muso corto. Per questo zampe, piedi e testa hanno funzioni loro.
"""
import numpy as np

from belve import (FACCIA, INTERNO, METALLO, PELO, SCURO, VENTRE, ZANNE, Locale, artigli, busto, graffi, guide_in, occhi, piede, punta)
from belve_rete import V, Lama, Palla, Tronco, Tubo, appoggia, giro, liscio, superficie, unito


# ------------------------------------------------------------------ l'orso
def zampa_davanti_orso(v, s, g, p, d):
    """Una colonna: scapola e spalla enormi, gomito largo, avambraccio dritto che non si assottiglia, polso grosso."""
    s, g, p, d = V(*s), V(*g), V(*p), V(*d)
    v.piu(Palla(s + V(-.040, .165, -.080), V(.140, .270, .175), giro(0, 22)), .090, PELO, 'spallaS', due=True)            # scapola: è lei che fa la gobba
    v.piu(Palla(s + V(.030, -.020, .070), V(.138, .205, .152), giro(0, -14)), .080, PELO, 'spallaS', due=True)            # punta della spalla
    v.piu(Palla(s * .45 + g * .55 + V(.030, .030, -.095), V(.112, .220, .128), giro(0, 12)), .060, PELO, 'spallaS', due=True)      # tricipite
    v.piu(Tubo([s + V(.022, -.10, .025), g + V(.012, .04, .0), g + V(.006, -.07, .010)], [.152, .138, .126]), .060, PELO, 'gambaS', due=True)
    v.piu(Palla(g + V(.010, .010, -.106), V(.052, .072, .050)), .046, PELO, 'gambaS', due=True)                           # punta del gomito
    m = g * .5 + p * .5
    v.piu(Tubo([g + V(.008, -.01, .012), g * .70 + p * .30 + V(.012, 0, .024), m + V(.008, 0, .012), p + V(.002, .05, .004), p], [.132, .128, .116, .105, .102], n=8), .036, PELO, 'gambaS', due=True)
    v.piu(Palla(p + V(0, .004, .008), V(.106, .080, .096)), .030, PELO, 'piedeS', due=True)
    v.piu(Tubo([p, p * .5 + d * .5 + V(0, .014, -.004), d + V(0, .070, -.056)], [.098, .100, .102], (1.0, 1, 1)), .030, PELO, 'piedeS', due=True)


def zampa_dietro_orso(v, a, g, t, d):
    """Coscia larga e bassa, ginocchio che sporge appena, stinco corto; il tallone poggia: dal garretto la gamba scende dritta fin sulla pianta."""
    a, g, t, d = V(*a), V(*g), V(*t), V(*d); u = lambda q: g * (1 - q) + t * q
    v.piu(Palla(a + V(-.022, .010, -.045), V(.150, .240, .205), giro(0, 16)), .080, PELO, 'cosciaS', due=True)            # natica
    v.piu(Palla(a * .42 + g * .58 + V(.010, .055, .030), V(.122, .255, .150), giro(0, -24)), .060, PELO, 'cosciaS', due=True)
    v.piu(Palla(a * .42 + g * .58 + V(.008, .000, -.125), V(.104, .235, .112), giro(0, 6)), .060, PELO, 'cosciaS', due=True)
    v.piu(Palla(g + V(.004, .005, .018), V(.106, .108, .098)), .054, PELO, 'stincoS', due=True)
    v.piu(Tubo([g + V(.002, -.01, -.004), u(.35), u(.70), t], [.132, .120, .106, .098], n=8), .040, PELO, 'stincoS', due=True)
    v.piu(Palla(u(.32) + V(.002, .030, -.066), V(.086, .180, .080), giro(0, 38)), .054, PELO, 'stincoS', due=True)       # polpaccio
    v.piu(Palla(t + V(0, .002, -.010), V(.098, .094, .098)), .034, PELO, 'piedeS', due=True)
    v.piu(Tubo([t + V(0, 0, -.018), V(t[0], .170, t[2] - .014), V(t[0], .092, t[2] - .004)], [.097, .100, .092]), .036, PELO, 'piedeS', due=True)
    v.piu(Palla(V(t[0], .062, t[2] - .012), V(.086, .062, .096)), .036, PELO, 'piedeS', due=True)                         # tallone


def piede_orso(v, d, largo, lungo, alto, dietro=0.0, dentro=0.0, gruppo='piedeS'):
    """Largo, basso, cinque dita quasi in fila, il palmo pieno. `dietro`: quanto la pianta continua verso il tallone; `dentro`: di quanti gradi le punte guardano
    in dentro, come cammina un orso. Rende dove spuntano gli artigli."""
    d = V(*d); fuori = []; G = giro(1, -dentro)
    v.piu(Palla(d + G @ V(0, alto * .34, -lungo * .10 - dietro * .30), V(largo * .455, alto * .60, lungo * .42 + dietro * .5), G), .030, PELO, gruppo, due=True)
    for x, z, g, q in ((-.395, .135, -13, .90), (-.205, .235, -6, .98), (0, .270, 0, 1.0), (.205, .240, 6, 1.0), (.395, .150, 13, .92)):
        R = G @ giro(1, g); r = largo * .118 * q; n = d + G @ V(x * largo, 0, z * lungo) + V(0, alto * .30, 0)
        v.piu(Palla(n, V(r * 1.02, alto * .40 * q, lungo * .19), R @ giro(0, 22)), .010, PELO, gruppo, due=True)           # la nocca
        t = n + R @ V(0, 0, lungo * .150); t[1] = r * .92
        v.piu(Palla(t, V(r * 1.00, r * .96, lungo * .110), R @ giro(0, 10)), .008, PELO, gruppo, due=True)
        fuori.append((t + R @ V(0, r * .38, lungo * .070), R @ unito(V(0, -.16, 1.0))))
        v.piu(Palla(t + V(0, -r * .52, -.004), V(r * .66, r * .44, lungo * .075), R), .004, SCURO, gruppo, due=True)
    v.piu(Palla(d + G @ V(0, 0, -lungo * .06) + V(0, alto * .11 - d[1], 0), V(largo * .36, alto * .14, lungo * .17), G), .005, SCURO, gruppo, due=True)
    return fuori


def testa_orso(v, m, L):
    """Testa d'orso nel suo spazio `L` (metri di una testa lunga 38 cm): v riceve cranio e muso, m la mandibola. Cranio largo e tondo, la fronte scende con un salto
    sul muso corto e grosso, occhi piccoli e vicini al muso, guance piene, orecchie tonde ai due angoli."""
    L.piu(v, Tronco([(-.070, .056, -.074, .072, 0, 2.2), (-.020, .110, -.100, .108, 0, 2.2), (.030, .136, -.108, .126, 0, 2.2), (.080, .141, -.106, .128, 0, 2.3), (.125, .133, -.100, .118, 0, 2.4),
                     (.160, .116, -.090, .100, 0, 2.5), (.188, .093, -.080, .080, 0, 2.6), (.212, .074, -.072, .066, 0, 2.7), (.250, .064, -.066, .058, -.05, 2.9), (.298, .062, -.060, .054, -.08, 3.0),
                     (.335, .060, -.051, .050, -.08, 3.0), (.356, .051, -.036, .044, -.05, 2.8), (.374, .037, -.014, .032, 0, 2.4)], 2.5), .060)
    L.piu(v, Palla((.080, -.024, .084), (.056, .070, .080)), .045, due=True)                                           # guancia
    L.piu(v, Palla((.046, .112, .062), (.050, .040, .078)), .034, due=True)                                            # i muscoli della tempia, col solco in mezzo
    L.piu(v, Tubo([(0, .098, .182), (0, .071, .226), (0, .060, .285), (0, .058, .345)], [.026, .0220, .0205, .0195], (.62, 1, 1), n=6), .014)      # canna
    L.meno(v, Palla((.078, .026, .262), (.026, .024, .050), giro(1, -6)), .022, due=True)                              # il cavo davanti all'occhio
    L.piu(v, Palla((.036, -.020, .334), (.0185, .0300, .0300)), .016, due=True)                                        # il rilievo del canino
    # l'occhio: piccolo, infossato, sotto un'arcata pesante che scende verso il naso
    e, _ = L.su(v, [(.057, .084, .194)]); e = e[0]; n = unito(V(.58, .24, .78))
    lungo = unito(np.cross(n, np.cross(V(.70, .30, -.62), n))); alto = np.cross(n, lungo); alto *= np.sign(alto[1])
    w, h = .0225, .0140
    sul = lambda a: e + lungo * (np.asarray(a, float)[:, :1] * w) + alto * (np.asarray(a, float)[:, 1:] * h)
    L.meno(v, Palla(e + n * .004, (.0300, .0200, .0140), np.stack([lungo, alto, n], 1)), .012, due=True)
    L.meno(v, Palla((.046, .078, .236), (.016, .020, .030), giro(1, 14)), .014, due=True)                              # un solco fra occhio e canna: di fronte lo sguardo si vede
    q, _ = L.su(v, sul([(-2.0, .55), (-1.2, 1.25), (-.3, 1.75), (.7, 2.05), (1.8, 1.90), (2.9, 1.1)]), [-.004, .0025, .0060, .0065, .0035, -.004])
    L.piu(v, Tubo(q, [.0090, .0135, .0170, .0175, .0150, .0110], n=6), .014, due=True)                                 # arcata
    fondo = lambda a: sul(a) - n * (.0030 + .0050 * (np.asarray(a, float)[:, :1] ** 2))
    L.piu(v, Tubo(fondo([(-1.12, -.30), (-.55, .40), (.10, .64), (.62, .56), (1.12, .16)]) + n * .0040, [.0030, .0052, .0058, .0052, .0030], n=5), .004, SCURO, due=True)
    L.piu(v, Tubo(fondo([(-1.12, -.30), (-.50, -.74), (.12, -.80), (.66, -.46), (1.12, .16)]), [.0028, .0036, .0040, .0036, .0028], n=5), .004, SCURO, due=True)
    q, _ = L.su(v, [(.052, .022, .222), (.076, .020, .180), (.098, .024, .130), (.108, .028, .085)], [-.010, -.008, -.008, -.012])
    L.piu(v, Tubo(q, [.012, .017, .019, .013], n=6), .034, due=True)                                                   # zigomo
    # il naso: piatto in cima, due ali ai lati, le narici che si aprono a virgola verso fuori e il solco in mezzo
    L.piu(v, Palla((0, .0415, .3655), (.0365, .0165, .0265), giro(0, 10)), .006, SCURO)
    L.piu(v, Palla((.0205, .0290, .3715), (.0172, .0182, .0192)), .006, SCURO, due=True)
    L.piu(v, Palla((0, .0230, .3740), (.0125, .0200, .0155)), .005, SCURO)
    L.meno(v, Palla((.0170, .0275, .3925), (.0088, .0092, .0170), giro(1, 16)), .003, SCURO, due=True)
    L.meno(v, Tubo([(.0200, .0245, .3925), (.0315, .0220, .3800), (.0400, .0255, .3660)], [.0054, .0044, .0026]), .002, SCURO, due=True)
    L.meno(v, Tubo([(0, .0340, .3960), (0, .0120, .3925), (0, -.0260, .3750)], [.0026, .0027, .0022]), .002, None)
    # labbro di sopra, pesante, orlato di scuro
    lab = np.array([(.000, -.0250, .3630), (.0160, -.0320, .3585), (.0335, -.0405, .3420), (.0475, -.0520, .3050), (.0530, -.0635, .2550), (.0610, -.0710, .2050), (.0705, -.0725, .1600), (.0765, -.0650, .1300)])
    L.piu(v, Tubo(lab, [.0085, .0105, .0135, .0145, .0145, .0140, .0125, .0090], n=5), .013, due=True)
    L.piu(v, Tubo(lab + V(.0005, -.0100, .0005), [.0052, .0058, .0064, .0066, .0066, .0064, .0060, .0048], n=5), .002, SCURO, due=True)
    L.meno(v, Tronco([(.105, -.004, -.14, .048), (.180, -.014, -.14, .045), (.260, -.020, -.14, .040), (.315, -.022, -.14, .033), (.350, -.028, -.14, .016)], 3.0), .004, INTERNO)     # palato
    L.piu(v, Palla((.0470, -.0680, .1240), (.0060, .0390, .0390)), .004, INTERNO, due=True)                            # la guancia da dentro: a bocca chiusa sta nella mandibola, aperta chiude il buco
    # le orecchie: due conchiglie tonde, larghe quanto alte, girate un poco in fuori
    c = V(.104, .128, .010); n2 = unito(V(.46, .10, .88)); su = V(.52, .85, -.04); su = unito(su - n2 * (su @ n2)); R = np.stack([np.cross(su, n2), su, n2], 1)
    L.piu(v, Palla(c, (.0400, .0460, .0215), R), .022, due=True)
    L.meno(v, Palla(c + n2 * .0235 + su * .003, (.0235, .0290, .0170), R), .006, PELO, due=True)
    # la mandibola: larga, col labbro che pende
    L.piu(m, Tronco([(.066, -.018, -.102, .054, .0), (.110, -.046, -.120, .062, .05), (.175, -.066, -.120, .0540, .08), (.235, -.070, -.113, .0455, .08), (.290, -.067, -.106, .0400, .08),
                     (.322, -.060, -.094, .0315, .05), (.346, -.055, -.077, .0190, .0)], 2.5))
    L.piu(m, Palla((0, -.0780, .3260), (.0245, .0190, .0230)), .012)                                                   # mento
    L.meno(m, Tronco([(.110, .02, -.080, .040), (.200, .02, -.087, .0330), (.290, .02, -.083, .0250), (.337, .02, -.070, .013)], 2.6), .004, INTERNO)
    lb = np.array([(.000, -.0520, .3500), (.0145, -.0545, .3460), (.0275, -.0595, .3300), (.0365, -.0670, .2900), (.0425, -.0755, .2350), (.0505, -.0825, .1800), (.0590, -.0800, .1300)])
    L.piu(m, Tubo(lb, [.0044, .0048, .0058, .0062, .0062, .0062, .0056], n=5), .003, SCURO, due=True)
    L.piu(m, Lama([(0, -.082, .120), (0, -.073, .185), (0, -.067, .255), (0, -.070, .312), (0, -.075, .334)], np.tile(V(0, 1, 0), (5, 1)), [.030, .0320, .0285, .020, .008], [.014, .012, .010, .007, .003], .0),
          .003, INTERNO)
    return dict(occhio=(e, n, lungo, alto), orecchio=(c, n2, su))


def denti_orso(b, L):
    """Canini grossi come un pollice, incisivi in fila, molari larghi di chi mangia di tutto."""
    def due(punti, raggi, osso, lati=5, piatto=1.0, su=(0, 0, 1)):
        for s in (1, -1):
            b.pezzo(punta(L(np.asarray(punti, float) * V(s, 1, 1)), np.asarray(raggi) * L.k, lati, piatto, L.verso(V(*su))), ZANNE, osso)
    due([(.0325, -.008, .326), (.0368, -.050, .337), (.0378, -.075, .3325), (.0362, -.096, .318)], [.0108, .0092, .0060, 0], 'head', 7)
    due([(.0215, -.080, .328), (.0240, -.055, .338), (.0245, -.036, .337), (.0238, -.020, .331)], [.0092, .0080, .0048, 0], 'jaw', 7)
    for x, z, u in ((.0056, .3480, -.0480), (.0160, .3455, -.0490), (.0250, .3400, -.0510)):
        due([(x, -.008, z - .005), (x, -.036, z), (x * 1.02, u, z - .001)], [.0054, .0050, 0], 'head', 4)
    for x, z in ((.0046, .3350), (.0118, .3330), (.0172, .3290)):
        due([(x, -.074, z - .002), (x, -.062, z + .001), (x, -.047, z + .002)], [.0046, .0042, 0], 'jaw', 4)
    for x, z, giu, r in ((.0395, .286, -.052, .0072), (.0425, .254, -.058, .0098), (.0465, .218, -.061, .0125), (.0520, .182, -.054, .0120)):
        due([(x, -.012, z), (x, -.040, z), (x + .0006, giu, z - .002)], [r, r * .95, 0], 'head', 5, .60)
    for x, z, su, r in ((.0285, .290, -.050, .0068), (.0310, .260, -.046, .0094), (.0345, .224, -.042, .0120), (.0390, .188, -.047, .0114)):
        due([(x, -.080, z), (x, -.064, z), (x - .0004, su, z - .002)], [r, r * .95, 0], 'jaw', 5, .60)


#         dove                 verso               lunga larga alza  passo tono
GUIDE_ORSO = [
    ((.000, 1.330, .800), (.00, .00, -1.0), .190, .084, .12, .119, .12),      # nuca
    ((.150, 1.290, .700), (.25, -.05, -1.0), .310, .092, .25, .131, .20),     # collo, in alto
    ((.000, 1.440, .460), (.00, .08, -1.0), .360, .098, .36, .136, .03),      # gobba
    ((.170, 1.370, .360), (.22, -.15, -1.0), .340, .098, .28, .142, .10),     # gobba, di lato
    ((.000, 1.280, .120), (.00, .02, -1.0), .310, .092, .20, .151, .10),      # dorso
    ((.000, 1.250, -.380), (.00, -.04, -1.0), .280, .088, .14, .155, .16),    # groppa
    ((.270, 1.090, .660), (.34, -.50, -.80), .340, .096, .34, .138, .38),     # collo, di fianco
    ((.220, .860, .740), (.22, -.85, -.45), .310, .090, .30, .134, .50),      # collare, in basso
    ((.000, .900, .880), (.00, -.90, -.30), .230, .076, .20, .117, .55),      # gola
    ((.080, .740, .770), (.06, -1.0, -.10), .240, .080, .17, .119, .52),      # petto: disteso e in ordine, ci sta la mezzaluna
    ((.080, .580, .620), (.05, -.80, -.60), .230, .074, .22, .123, .52),      # petto, sotto
    ((.370, 1.030, .470), (.05, -.50, -.86), .330, .100, .15, .153, .34),     # spalla
    ((.360, .800, .590), (.00, -.92, -.35), .270, .088, .13, .146, .38),      # spalla, in basso
    ((.300, .620, .390), (.05, -.80, -.60), .260, .072, .46, .098, .32),      # gomito
    ((.360, .980, .110), (.00, -.30, -.95), .330, .100, .08, .157, .36),      # costato
    ((.310, .680, .060), (.05, -.55, -.83), .290, .088, .20, .142, .46),      # costato, in basso
    ((.190, .500, .040), (.05, -.55, -.83), .250, .076, .36, .110, .50),      # orlo della pancia: pende
    ((.000, .425, -.040), (.00, -.20, -.98), .150, .066, .16, .114, .44),     # ventre
    ((.000, .620, -.600), (.00, -.55, -.83), .170, .066, .24, .117, .50),     # ventre, dietro
    ((.350, 1.000, -.270), (.00, -.34, -.94), .320, .098, .08, .157, .36),    # vita
    ((.340, .980, -.560), (.00, -.60, -.80), .310, .098, .12, .151, .33),     # natica
    ((.270, .720, -.730), (.05, -.90, -.40), .280, .080, .34, .114, .36),     # dietro della coscia
    ((.120, .640, -.580), (-.10, -.92, -.35), .170, .070, .20, .131, .46),    # interno della coscia
    ((.340, .740, -.420), (.00, -.84, -.54), .260, .086, .12, .136, .33),     # davanti della coscia
    ((.300, .580, -.360), (.00, -.90, -.42), .190, .072, .14, .119, .26),     # ginocchio
    ((.320, .430, -.560), (.00, -.92, -.38), .190, .066, .26, .104, .22),     # polpaccio
    ((.310, .290, -.660), (.00, -1.0, -.10), .140, .056, .22, .089, .18),     # garretto
    ((.260, .140, -.690), (.00, -1.0, .10), .105, .046, .22, .078, .14),      # tallone
    ((.225, .070, -.500), (.00, -.60, .80), .000, .046, .00, .200, .12),      # piede dietro: niente ciocche
    ((.330, .560, .580), (.00, -1.0, .05), .200, .072, .14, .117, .26),       # avambraccio, davanti
    ((.300, .420, .420), (.00, -.95, -.30), .210, .064, .40, .095, .20),      # avambraccio, dietro
    ((.110, .460, .540), (-.05, -1.0, -.10), .150, .060, .16, .112, .30),     # avambraccio, dentro
    ((.320, .270, .610), (.00, -1.0, .10), .140, .056, .16, .091, .16),       # polso
    ((.230, .180, .440), (.00, -1.0, -.12), .135, .050, .30, .078, .14),      # polso, dietro
    ((.215, .070, .680), (.00, -.60, .80), .000, .046, .00, .200, .12),       # piede davanti: niente ciocche
    ((.000, 1.080, -.820), (.05, -.55, -.83), .160, .062, .26, .098, .18),    # coda
]
#         le stesse, per la testa: nel suo spazio (muso verso +z, origine sull'osso)
GUIDE_TESTA_ORSO = [
    ((.000, .062, .310), (.00, .10, -1.0), .000, .020, .00, .100, .76),       # canna del naso: muso chiaro, niente ciocche
    ((.050, .000, .300), (.00, .10, -1.0), .000, .020, .00, .100, .86),       # muso, di fianco
    ((.000, .030, .370), (.00, .10, -1.0), .000, .020, .00, .100, .80),       # naso
    ((.000, -.012, .372), (.00, -1.0, -.12), .000, .020, .00, .100, .84),     # sotto il naso: scende e si apre ai lati
    ((.030, -.018, .356), (.55, -.80, -.25), .000, .020, .00, .100, .86),
    ((.060, -.050, .220), (.00, .10, -1.0), .000, .020, .00, .100, .90),      # labbra
    ((.060, .084, .194), (.00, .20, -1.0), .000, .020, .00, .100, .36),       # occhi
    ((.045, .112, .180), (.10, .30, -1.0), .000, .020, .00, .100, .52),       # arcate
    ((.000, .092, .215), (.00, .30, -1.0), .000, .020, .00, .100, .46),       # attacco del naso
    ((.100, .130, -.010), (.20, .90, -.30), .000, .020, .00, .100, .08),      # orecchie, dietro
    ((.120, .170, .005), (.20, .90, -.30), .000, .020, .00, .100, .03),
    ((.106, .130, .035), (.15, .90, -.10), .000, .020, .00, .100, .86),       # orecchie, dentro
    ((.000, .128, .140), (.00, .28, -1.0), .000, .028, .00, .100, .34),       # fronte: liscia, dipinta
    ((.000, .142, .080), (.00, .20, -1.0), .000, .038, .00, .100, .26),
    ((.000, .140, .010), (.00, .15, -1.0), .120, .046, .26, .062, .16),       # cranio, dietro
    ((.095, .088, .120), (.45, .05, -1.0), .000, .034, .00, .100, .36),       # tempia
    ((.100, .020, .160), (.45, -.15, -1.0), .000, .034, .00, .100, .50),      # zigomo
    ((.126, .050, .105), (.50, -.05, -1.0), .105, .044, .24, .050, .40),      # guancia, in alto
    ((.128, .000, .095), (.50, -.38, -.80), .140, .048, .34, .050, .46),
    ((.112, -.050, .095), (.42, -.65, -.62), .155, .050, .36, .050, .52),     # guancia
    ((.078, -.096, .080), (.22, -.90, -.40), .150, .050, .34, .056, .56),     # sotto la guancia
    ((.000, -.100, .050), (.00, -.95, -.35), .130, .050, .26, .070, .56),     # gola
    ((.122, .085, .010), (.45, -.02, -1.0), .165, .054, .30, .060, .30),      # dietro le orecchie
    ((.000, .130, -.050), (.00, .15, -1.0), .160, .056, .32, .076, .12),
]
GUIDE_BOCCA_ORSO = [
    ((.000, -.066, .345), (.00, -.40, -1.0), .000, .020, .00, .100, .86),     # mento
    ((.000, -.106, .290), (.00, -.35, -1.0), .058, .030, .14, .044, .72),
    ((.036, -.112, .210), (.15, -.45, -1.0), .074, .036, .20, .050, .60),     # sotto
    ((.056, -.104, .120), (.25, -.65, -.80), .110, .044, .30, .056, .52),     # verso la guancia
]


def mai_sotto_terra(pe, fino=.010):
    """Le ciocche che dal polso e dal garretto scendono fin sotto i piedi si accorciano: da ferma la bestia deve poggiare a zero (lo controlla tools/banco/bestie.sh)."""
    t = np.linspace(0, 1, 6)
    for i, (la, k, parte) in enumerate(pe.lame):
        s = 1.0; fino_a = lambda a: np.stack([np.interp(t * s, t, a[:, j]) for j in range(3)], 1)
        while s > .3 and (fino_a(la.p)[:, 1] - la.h).min() < fino:
            s -= .02
        if s < 1:
            n = Lama(fino_a(la.p), fino_a(la.n), la.l, la.h, la.cresta); n.ciocca, n.scarto, n.tono, n.piedi, n.verso = la.ciocca, la.scarto, la.tono, fino_a(la.piedi), fino_a(la.verso); pe.lame[i] = (n, k, parte)


def orso(b):
    v, o = b.corpo, b.o; b.triangoli = 28100; b.seme = 12; b.briciole = 900
    busto(v, [(-.810, 1.020, .840, .070, .0), (-.765, 1.110, .730, .170, .0), (-.690, 1.195, .640, .262, .0), (-.565, 1.250, .580, .328, .0), (-.420, 1.258, .535, .352, .05), (-.260, 1.232, .515, .350, .08),
              (-.100, 1.214, .500, .352, .08), (.060, 1.232, .490, .366, .08), (.200, 1.290, .485, .378, .06), (.330, 1.362, .495, .372, .02), (.440, 1.378, .525, .352, .0), (.550, 1.345, .570, .322, .0),
              (.650, 1.285, .630, .280, .0), (.740, 1.225, .700, .235, .0), (.820, 1.165, .775, .175, .0), (.865, 1.110, .860, .090, .0)], 2.2)
    v.piu(Palla((0, .690, -.060), (.262, .268, .500)), .090, VENTRE, 'busto')                                         # la pancia: la sua casella può brillare
    zampa_davanti_orso(v, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'], (.216, .030, .620))
    zampa_dietro_orso(v, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'], (.215, .030, -.540))
    artigli(b, piede_orso(v, (.218, .038, .625), .268, .268, .140, 0, 9), 'paw_f', .082, .0132)
    artigli(b, piede_orso(v, (.218, .036, -.520), .232, .250, .118, .10, 4), 'paw_b', .054, .0112)
    v.piu(Tronco([(.340, 1.320, .620, .290, .0), (.500, 1.360, .600, .306, .0), (.620, 1.345, .630, .296, .0), (.720, 1.318, .690, .276, .0), (.820, 1.298, .765, .246, .0), (.900, 1.275, .850, .205, .0), (.950, 1.240, .925, .145, .0), (.980, 1.190, 1.000, .070, .0)], 2.1), .110, PELO, 'collo')
    v.piu(Tubo([(0, 1.075, -.730), (0, 1.045, -.800), (0, .990, -.838)], [.066, .050, .026], n=5), .050, PELO, 'coda')
    L = Locale(giro(0, 12), o['head'], 1.52, [(-.07, -.07, 1.06, 1.04), (.17, .165, 1.06, 1.04), (.25, .232, 1.09, 1.07), (.374, .336, 1.14, 1.10)]); d = testa_orso(v, b.bocca, L); occhi(b, L, d, .0185); denti_orso(b, L)
    b.testa, b.cerniera, b.triangoli_bocca = L, L((0, -.028, .084)), 1700
    # i conti vecchi: un'artigliata che passa sull'occhio sinistro, due sul muso, un morso all'orecchio destro
    graffi(v, L, [[(.048, .138, .140), (.052, .124, .168), (.056, .108, .188)], [(.066, .066, .214), (.070, .042, .228), (.068, .012, .242), (.062, -.012, .256)],
                  [(.040, .078, .248), (.052, .050, .268), (.054, .018, .284), (.050, -.010, .300)], [(.028, .068, .286), (.044, .044, .302), (.048, .018, .318)]], .0052, .0012)
    c, n2, su = d['orecchio']; w = np.cross(su, n2)
    L.meno(v, Palla((c + su * .040 - w * .022) * V(-1, 1, 1), (.0170, .0150, .050), giro(1, -28)), .003, PELO)
    b.guide = GUIDE_ORSO + guide_in(L, GUIDE_TESTA_ORSO); b.guide_bocca = guide_in(L, GUIDE_BOCCA_ORSO)

    def ciocche(pe):
        P, _ = superficie(v, .014); _, q = v.in_punti(P, margine=.004, chi=True); parte = np.array([x.parte if x.parte is not None else PELO for x in v.voci] + [PELO])[q]
        n0 = len(pe.lame); pe.cresce(pe.semina(P[parte == VENTRE]), parte=VENTRE)                                      # la pancia: pelo suo, corto, della casella che brilla
        for la, _, _ in pe.lame[n0:]:                                                                                  # verso l'orlo il tono scende a quello della criniera: si scurisce, e la luce si spegne
            la.tono = .04 + .44 * float(liscio(1.05, .45, np.hypot(la.piedi[0][0] / .25, (la.piedi[0][2] + .06) / .50)))
        for s in (1, -1):                                                                                              # orecchie: un ciuffo nella conca e l'orlo peloso
            m = V(s, 1, 1)
            for x, alto, largo, tono in ((-.017, .050, .0125, .46), (-.004, .064, .0130, .54), (.010, .052, .0115, .46)):
                t = np.linspace(0, 1, 6)[:, None]
                pe.posa(L((c + n2 * (.0170 - .006 * t) + w * (x * (1 + .3 * t)) + su * (-.040 + alto * t)) * m), L.verso(n2 * m), largo * L.k, .0065 * L.k, tono)
        pe.cresce([(0, 1.075, -.815), (.034, 1.050, -.825), (-.034, 1.050, -.825), (0, 1.010, -.845)], verso=(0, -1, -.42), misure=(.165, .066, .16), tono=.16, arriccia=9)      # la coda, un ciuffo
        mai_sotto_terra(pe)
    b.ciocche = ciocche
    b.vietate += [(L((.056, .084, .196)), .044 * L.k), (L((.104, .128, .010)), .052 * L.k), (V(0, 1.030, -.820), .085)]
    b.cura += [(L((0, .026, .372)), .052 * L.k, 6.0), (L((.106, .140, .012)), .070 * L.k, 3.0), (L((.045, .095, .190)), .095 * L.k, 4.0), (L((.045, .015, .290)), .085 * L.k, 3.0)]


# ------------------------------------------------------------------ la tigre
def zampa_davanti_felino(v, s, g, p, d, k=1.0):
    """Potente e corta: la cresta della scapola si vede sotto la pelle e sporge sopra la schiena, spalla e tricipite sono divisi da un solco, l'avambraccio è grosso
    in alto e si stringe al polso, il piede è largo."""
    s, g, p, d = V(*s), V(*g), V(*p), V(*d); u = lambda q: g * (1 - q) + p * q
    v.piu(Tubo([s + V(-.044, .178, -.146) * k, s + V(-.010, .110, -.082) * k, s + V(.018, .014, .020) * k], np.array([.044, .056, .060]) * k, n=6), .050 * k, PELO, 'spallaS', due=True)      # la cresta
    v.piu(Palla(s + V(-.004, .070, -.160) * k, V(.056, .130, .088) * k, giro(0, -26)), .056 * k, PELO, 'spallaS', due=True)      # dietro la cresta
    v.piu(Palla(s + V(.022, -.040, .054) * k, V(.070, .114, .074) * k, giro(0, 12)), .030 * k, PELO, 'spallaS', due=True)        # punta della spalla
    v.piu(Palla(s * .50 + g * .50 + V(.028, .026, -.112) * k, V(.060, .160, .080) * k, giro(0, -13)), .020 * k, PELO, 'spallaS', due=True)      # tricipite
    v.piu(Tubo([s + V(.012, -.10, .030) * k, g + V(.006, .05, .004) * k, g + V(.002, -.05, .006) * k], np.array([.084, .077, .070]) * k), .036 * k, PELO, 'gambaS', due=True)
    v.piu(Palla(g + V(.004, .026, -.074) * k, V(.028, .046, .030) * k), .022 * k, PELO, 'gambaS', due=True)                       # punta del gomito
    v.piu(Tubo([g + V(.004, -.01, .006) * k, u(.26) + V(.008, 0, .010) * k, u(.54) + V(.006, 0, .007) * k, u(.84) + V(.002, 0, .002) * k, p + V(0, -.02, 0) * k], np.array([.077, .074, .060, .047, .047]) * k, (1.04, 1, 1), n=8), .020 * k, PELO, 'gambaS', due=True)
    v.piu(Palla(u(.19) + V(.026, 0, .032) * k, V(.032, .092, .032) * k, giro(0, -4)), .018 * k, PELO, 'gambaS', due=True)         # l'estensore: un fuso sul davanti, in alto
    v.piu(Palla(u(.20) + V(.004, 0, -.036) * k, V(.034, .100, .034) * k, giro(0, 9)), .034 * k, PELO, 'gambaS', due=True)         # i flessori, dietro
    v.piu(Palla(p + V(0, .002, .004) * k, V(.050, .048, .047) * k), .028 * k, PELO, 'piedeS', due=True)
    v.piu(Tubo([p, p * .5 + d * .5 + V(0, .012, -.002) * k, d + V(0, .044, -.022) * k], np.array([.046, .051, .060]) * k, (.94, 1, 1)), .034 * k, PELO, 'piedeS', due=True)


def zampa_dietro_felino(v, a, g, t, d, k=1.0):
    """Coscia larga e piatta, coi muscoli davanti e dietro divisi da un solco, ginocchio basso, garretto che sporge, metatarso forte."""
    a, g, t, d = V(*a), V(*g), V(*t), V(*d); u = lambda q: g * (1 - q) + t * q
    v.piu(Palla(a + V(-.010, .024, -.026) * k, V(.090, .156, .138) * k, giro(0, 24)), .044 * k, PELO, 'cosciaS', due=True)        # gluteo
    v.piu(Palla(a * .44 + g * .56 + V(.022, .034, .038) * k, V(.074, .194, .090) * k, giro(0, -24)), .028 * k, PELO, 'cosciaS', due=True)       # quadricipite
    v.piu(Palla(a * .46 + g * .54 + V(.020, .008, -.094) * k, V(.062, .190, .074) * k, giro(0, -2)), .018 * k, PELO, 'cosciaS', due=True)       # bicipite della coscia
    v.piu(Palla(g + V(.004, .004, .016) * k, V(.056, .062, .052) * k), .030 * k, PELO, 'stincoS', due=True)
    v.piu(Tubo([g + V(0, -.01, -.004) * k, u(.30), u(.64), u(.9), t], np.array([.070, .062, .049, .041, .043]) * k, (1.05, 1, 1), n=8), .026 * k, PELO, 'stincoS', due=True)
    v.piu(Palla(u(.26) + V(.004, .026, -.048) * k, V(.046, .130, .046) * k, giro(0, 40)), .030 * k, PELO, 'stincoS', due=True)     # polpaccio
    c = t + V(0, .022, -.040) * k
    v.piu(Tubo([u(.48) + V(0, .010, -.044) * k, u(.78) + V(0, .016, -.038) * k, c], np.array([.028, .023, .025]) * k), .020 * k, PELO, 'stincoS', due=True)
    v.piu(Palla(c, V(.029, .031, .027) * k), .018 * k, PELO, 'piedeS', due=True)                                                   # punta del garretto
    v.piu(Palla(t + V(0, -.004, .002) * k, V(.043, .052, .042) * k), .026 * k, PELO, 'piedeS', due=True)
    v.piu(Tubo([t, t * .5 + d * .5 + V(0, .004, -.008) * k, d + V(0, .040, -.022) * k], np.array([.042, .042, .050]) * k, (.98, 1, 1)), .032 * k, PELO, 'piedeS', due=True)


def testa_felino(v, m, L):
    """Testa di tigre nel suo spazio `L`: larga e corta, fronte che scende quasi dritta sul naso, i cuscini dei baffi gonfi, il mento forte, gli occhi davanti e stretti
    sotto l'arcata, la bocca che agli angoli scende."""
    L.piu(v, Tronco([(-.070, .050, -.066, .066, 0, 2.2), (-.020, .102, -.090, .104, 0, 2.2), (.030, .128, -.100, .124, 0, 2.2), (.078, .138, -.099, .131, 0, 2.2), (.116, .133, -.093, .127, 0, 2.3),
                     (.146, .121, -.086, .113, 0, 2.4), (.170, .107, -.079, .096, 0, 2.5), (.194, .094, -.074, .082, 0, 2.6), (.222, .082, -.068, .075, 0, 2.7), (.252, .071, -.061, .071, -.05, 2.8),
                     (.280, .060, -.053, .066, -.05, 2.8), (.302, .048, -.038, .054, 0, 2.6), (.317, .033, -.012, .036, 0, 2.4)], 2.5), .054)
    L.piu(v, Palla((.084, -.022, .092), (.050, .064, .070)), .050, due=True)                                           # guancia: il muscolo del morso
    L.piu(v, Palla((.044, .108, .058), (.050, .038, .078)), .034, due=True)                                            # tempie
    L.piu(v, Tubo([(0, .094, .162), (0, .081, .212), (0, .067, .262), (0, .056, .302)], [.030, .0290, .0275, .0255], (.90, 1, 1), n=6), .024)      # canna larga e piatta
    L.meno(v, Palla((.074, .026, .232), (.015, .020, .036), giro(1, -12)), .026, due=True)                             # il cavo dietro il cuscino dei baffi
    L.piu(v, Palla((.0370, -.0125, .287), (.0355, .0345, .0390), giro(1, 16)), .010, due=True)                         # i cuscini dei baffi
    # l'occhio, davanti e stretto: angolo interno basso e a punta
    e, _ = L.su(v, [(.056, .066, .188)]); e = e[0]; n = unito(V(.46, .20, .87))
    lungo = unito(np.cross(n, np.cross(V(.80, .36, -.50), n))); alto = np.cross(n, lungo); alto *= np.sign(alto[1])
    w, h = .0205, .0122
    sul = lambda a: e + lungo * (np.asarray(a, float)[:, :1] * w) + alto * (np.asarray(a, float)[:, 1:] * h)
    L.meno(v, Palla(e + n * .004, (.0280, .0175, .0140), np.stack([lungo, alto, n], 1)), .010, due=True)
    q, _ = L.su(v, sul([(-2.2, -.10), (-1.35, .95), (-.4, 1.62), (.7, 2.05), (1.9, 2.10), (3.1, 1.5)]), [-.004, .0030, .0062, .0068, .0036, -.004])
    L.piu(v, Tubo(q, [.0085, .0125, .0155, .0160, .0140, .0100], n=6), .012, due=True)                                 # arcata: pesante, scende verso il naso
    fondo = lambda a: sul(a) - n * (.0025 + .0050 * (np.asarray(a, float)[:, :1] ** 2))
    L.piu(v, Tubo(fondo([(-1.60, -.85), (-.95, .02), (-.30, .52), (.40, .66), (1.15, .30)]) + n * .0038, [.0024, .0040, .0050, .0048, .0028], n=5), .004, SCURO, due=True)
    L.piu(v, Tubo(fondo([(-1.60, -.85), (-.75, -.74), (.05, -.86), (.62, -.58), (1.15, .30)]), [.0024, .0032, .0032, .0032, .0026], n=5), .004, SCURO, due=True)
    q, _ = L.su(v, [(.060, .016, .212), (.084, .012, .172), (.106, .016, .126), (.116, .022, .085)], [-.010, -.007, -.006, -.010])
    L.piu(v, Tubo(q, [.012, .017, .019, .013], n=6), .034, due=True)                                                   # zigomo
    for a, r in (([(.020, .070, .226), (.036, .056, .238), (.050, .036, .244)], .0062), ([(.020, .062, .252), (.034, .050, .262), (.046, .034, .266)], .0056)):      # due pieghe ai lati della canna: un principio di ringhio
        q, _ = L.su(v, a, [-.0035, .0012, -.0030]); L.piu(v, Tubo(q, [r * .7, r, r * .7], n=5), .009, due=True)
    # il naso: un triangolo largo in alto, con le narici a virgola
    L.piu(v, Palla((0, .0365, .3130), (.0325, .0135, .0145)), .005, FACCIA)
    L.piu(v, Palla((0, .0240, .3180), (.0185, .0180, .0115)), .006, FACCIA)
    L.meno(v, Palla((.0175, .0270, .3300), (.0072, .0068, .0112), giro(1, 20)), .002, SCURO, due=True)
    L.meno(v, Tubo([(.0195, .0250, .3290), (.0325, .0295, .3150)], [.0035, .0020]), .001, SCURO, due=True)
    # labbro di sopra: dalla punta scende attorno al cuscino e torna indietro
    lab = np.array([(.000, -.0170, .3200), (.0130, -.0330, .3170), (.0310, -.0465, .3030), (.0490, -.0555, .2740), (.0575, -.0630, .2340), (.0660, -.0690, .1920), (.0740, -.0715, .1540), (.0790, -.0690, .1260)])
    L.piu(v, Tubo(lab, [.0080, .0105, .0135, .0140, .0140, .0130, .0115, .0085], n=5), .012, due=True)
    L.piu(v, Tubo(lab + V(.0005, -.0098, .0005), [.0038, .0044, .0048, .0048, .0046, .0044, .0040, .0032], n=5), .002, SCURO, due=True)
    L.piu(v, Tubo([(0, .010, .3268), (0, -.004, .3246), (0, -.020, .3238)], [.0028, .0024, .0026]), .001, SCURO)      # il solco sotto il naso, dentro fra i due cuscini
    L.meno(v, Tronco([(.105, -.010, -.14, .050), (.166, -.018, -.14, .046), (.222, -.022, -.14, .042), (.271, -.024, -.14, .035), (.303, -.030, -.14, .017)], 3.0), .004, INTERNO)     # palato
    L.piu(v, Palla((.0520, -.0690, .1180), (.0060, .0350, .0360)), .004, INTERNO, due=True)                            # la guancia da dentro, come l'orso
    # orecchie piccole e tonde, larghe ai lati
    c = V(.098, .132, .022); n2 = unito(V(.34, .16, .93)); su = V(.50, .86, -.08); su = unito(su - n2 * (su @ n2)); R = np.stack([np.cross(su, n2), su, n2], 1)
    L.piu(v, Palla(c, (.0400, .0470, .0195), R), .018, due=True)
    L.meno(v, Palla(c + n2 * .0210 + su * .003, (.0265, .0325, .0175), R), .005, PELO, due=True)
    # mandibola corta e quadrata, il mento bianco
    L.piu(m, Tronco([(.060, -.036, -.106, .060, .0), (.108, -.064, -.124, .067, .05), (.160, -.079, -.125, .0610, .08), (.206, -.078, -.120, .0540, .08), (.244, -.071, -.113, .0475, .08),
                     (.276, -.062, -.106, .0410, .05), (.297, -.051, -.084, .0280, .0)], 2.6))
    L.piu(m, Palla((0, -.082, .277), (.034, .025, .024)), .014)                                                        # mento
    L.meno(m, Tronco([(.100, .02, -.090, .045), (.176, .02, -.096, .0385), (.243, .02, -.088, .0300), (.285, .02, -.074, .017)], 2.6), .004, INTERNO)
    lb = np.array([(.000, -.0490, .2990), (.0150, -.0515, .2950), (.0290, -.0585, .2790), (.0400, -.0680, .2480), (.0470, -.0765, .2030), (.0560, -.0830, .1600), (.0660, -.0820, .1230)])
    L.piu(m, Tubo(lb, [.0042, .0046, .0052, .0054, .0052, .0050, .0046], n=5), .003, SCURO, due=True)
    L.piu(m, Lama([(0, -.096, .108), (0, -.086, .166), (0, -.077, .224), (0, -.075, .264), (0, -.079, .281)], np.tile(V(0, 1, 0), (5, 1)), [.032, .0340, .0300, .022, .009], [.014, .012, .010, .007, .003], .0),
          .003, INTERNO)
    return dict(occhio=(e, n, lungo, alto), orecchio=(c, n2, su))


def pelo_orecchio(pe, L, c, n2, su, m):
    """Il pelo chiaro dell'orecchio: nasce dall'orlo di dentro, dal basso in su, e si apre a ventaglio sulla conca, una ciocca sull'altra."""
    w = np.cross(su, n2); t = np.linspace(0, 1, 6)[:, None]
    for x, h, fuori, sale, lungo in ((-.003, -.037, .72, .69, .030), (-.012, -.035, .58, .81, .043), (-.019, -.029, .47, .88, .050), (-.025, -.020, .38, .92, .047), (-.029, -.009, .31, .95, .040), (-.031, .003, .26, .96, .030)):
        pe.posa(L((c + w * (x + fuori * lungo * t) + su * (h + sale * lungo * t) + n2 * (.0090 + .0085 * np.sin(t * 2.2))) * m), L.verso(n2 * m), .0074 * L.k, .0046 * L.k, .72)


def denti_felino(b, L):
    """Canini lunghissimi, incisivi piccoli in fila dritta, e dietro solo lame."""
    def due(punti, raggi, osso, lati=5, piatto=1.0, su=(0, 0, 1)):
        for s in (1, -1):
            b.pezzo(punta(L(np.asarray(punti, float) * V(s, 1, 1)), np.asarray(raggi) * L.k, lati, piatto, L.verso(V(*su))), ZANNE, osso)
    due([(.0305, -.008, .279), (.0335, -.060, .288), (.0338, -.087, .282), (.0322, -.110, .269)], [.0112, .0102, .0066, 0], 'head', 7)
    due([(.0215, -.082, .276), (.0232, -.056, .285), (.0238, -.034, .283), (.0230, -.016, .276)], [.0096, .0084, .0051, 0], 'jaw', 7)
    for x, z, u in ((.0044, .2965, -.0490), (.0126, .2950, -.0495), (.0200, .2905, -.0510)):
        due([(x, -.010, z - .005), (x, -.038, z), (x * 1.02, u, z - .001)], [.0042, .0038, 0], 'head', 4)
    for x, z in ((.0038, .2870), (.0098, .2855), (.0148, .2820)):
        due([(x, -.076, z - .002), (x, -.063, z + .001), (x, -.050, z + .002)], [.0036, .0032, 0], 'jaw', 4)
    for x, z, giu, r in ((.0400, .239, -.056, .0080), (.0450, .200, -.071, .0135), (.0500, .162, -.067, .0110)):
        due([(x, -.014, z), (x, -.046, z), (x + .0006, giu, z - .002)], [r, r * .95, 0], 'head', 5, .46)
    for x, z, su, r in ((.0300, .233, -.052, .0085), (.0345, .200, -.047, .0125), (.0390, .168, -.055, .0110)):
        due([(x, -.090, z), (x, -.073, z), (x - .0004, su, z - .002)], [r, r * .95, 0], 'jaw', 5, .46)


def baffi(b, L, colore=ZANNE):
    """Setole lunghe e chiare dai cuscini del muso e due sopra ogni occhio: tre lati, pochi triangoli."""
    for (x, y, z), (a, su), lungo in (((.060, -.002, .296), (62, 4), .150), ((.064, -.012, .288), (72, -4), .175), ((.066, -.022, .280), (80, -13), .165), ((.062, -.032, .276), (84, -24), .130),
                                      ((.058, .008, .286), (70, 14), .120), ((.050, .106, .180), (38, 58), .080), ((.060, .102, .174), (52, 46), .070)):
        d = V(np.sin(np.radians(a)) * np.cos(np.radians(su)), np.sin(np.radians(su)), np.cos(np.radians(a)) * np.cos(np.radians(su)))
        p = [V(x, y, z) - d * .012 + (d * t + V(.10, -.55, -.95) * .55 * t * t) * lungo for t in (0, .30, .62, 1.0)]
        for s in (1, -1):
            b.pezzo(punta(L(np.array(p) * V(s, 1, 1)), np.array([.0014, .0012, .0008, 0]) * L.k, 3), colore, 'head', tono=.9)


#         dove                 verso               lunga larga alza  passo tono
GUIDE_TIGRE = [
    ((.000, 1.080, .770), (.00, .08, -1.0), .112, .042, .11, .060, .24),      # nuca
    ((.100, 1.050, .720), (.22, -.04, -1.0), .118, .045, .10, .064, .36),     # collo, in alto
    ((.000, 1.010, .520), (.00, .04, -1.0), .092, .038, .09, .070, .22),      # garrese
    ((.000, .945, .200), (.00, .00, -1.0), .125, .044, .15, .076, .24),       # dorso: una riga di pelo ritto lungo la schiena
    ((.000, .950, -.350), (.00, -.04, -1.0), .110, .042, .12, .080, .26),     # groppa
    ((.095, .935, .100), (.05, -.10, -1.0), .000, .050, .08, .120, .43),      # fianchi della schiena: pelo corto, si vedono i muscoli
    ((.110, .930, -.420), (.05, -.16, -1.0), .000, .050, .08, .120, .43),
    ((.180, .960, .700), (.28, -.42, -.85), .134, .048, .13, .066, .52),      # collo, di fianco
    ((.150, .800, .750), (.18, -.82, -.50), .150, .050, .17, .068, .82),      # collare, in basso
    ((.000, .830, .850), (.00, -.90, -.30), .150, .052, .18, .074, .97),      # gola
    ((.050, .650, .750), (.05, -1.0, -.12), .140, .052, .13, .078, .97),      # petto
    ((.050, .480, .620), (.06, -.80, -.55), .120, .046, .18, .084, .96),      # petto, sotto
    ((.200, .900, .560), (.08, -.45, -.88), .000, .046, .06, .086, .47),      # dove il collare si perde sulla spalla
    ((.235, .840, .440), (.04, -.50, -.86), .000, .058, .08, .120, .48),      # spalla
    ((.220, .680, .600), (.00, -.88, -.40), .000, .056, .08, .120, .50),      # spalla, in basso
    ((.190, .470, .430), (.05, -.72, -.70), .130, .040, .38, .054, .60),      # gomito
    ((.235, .800, .150), (.00, -.30, -.95), .000, .058, .07, .120, .48),      # costato
    ((.205, .560, .130), (.05, -.50, -.86), .000, .054, .12, .110, .57),      # costato, in basso
    ((.110, .400, .180), (.06, -.62, -.78), .135, .044, .28, .070, .92),      # orlo della pancia
    ((.000, .390, .150), (.00, -.40, -.90), .120, .044, .26, .076, .98),      # ventre
    ((.050, .500, -.280), (.05, -.62, -.78), .135, .044, .30, .072, .97),     # ventre, dietro
    ((.150, .580, -.280), (.00, -.50, -.86), .000, .050, .10, .110, .55),     # la piega della coscia
    ((.190, .800, -.250), (.00, -.32, -.95), .000, .058, .07, .120, .48),     # vita
    ((.235, .820, -.560), (.00, -.58, -.80), .000, .058, .08, .120, .47),     # coscia
    ((.165, .640, -.710), (.06, -.88, -.45), .130, .042, .34, .058, .72),     # dietro della coscia
    ((.070, .620, -.560), (-.10, -.92, -.35), .100, .042, .18, .090, .96),    # interno della coscia
    ((.220, .640, -.420), (.00, -.82, -.56), .000, .054, .08, .120, .48),     # davanti della coscia
    ((.200, .450, -.440), (.00, -.90, -.42), .000, .050, .06, .120, .50),     # ginocchio
    ((.160, .390, -.610), (.00, -.85, -.50), .095, .034, .26, .056, .60),     # polpaccio
    ((.150, .240, -.690), (.00, -1.0, -.10), .000, .032, .16, .120, .56),     # garretto
    ((.145, .080, -.640), (.00, -1.0, .10), .000, .034, .00, .200, .64),      # piede dietro
    ((.205, .330, .600), (.00, -1.0, .03), .000, .034, .10, .120, .50),       # avambraccio, davanti
    ((.160, .300, .480), (.00, -.95, -.30), .095, .032, .26, .056, .62),      # avambraccio, dietro
    ((.080, .330, .560), (-.05, -1.0, -.10), .000, .034, .10, .120, .92),     # avambraccio, dentro
    ((.150, .160, .600), (.00, -1.0, .05), .000, .032, .10, .120, .60),       # polso
    ((.145, .070, .680), (.00, -.60, .80), .000, .034, .00, .200, .64),       # piede davanti
    ((.040, .860, -.800), (.20, -.15, -1.0), .125, .042, .11, .062, .34),     # attacco della coda
    ((.050, .640, -1.180), (.14, -.40, -.90), .120, .040, .10, .060, .40),    # coda
    ((.030, .560, -1.180), (.12, -.60, -.80), .120, .040, .12, .060, .88),    # coda, sotto
    ((.040, .500, -1.560), (.10, .06, -1.0), .110, .040, .10, .058, .42),     # coda, il gomito
    ((.030, .640, -1.760), (.03, .95, -.25), .120, .042, .10, .052, .10),     # punta
]
GUIDE_TESTA_TIGRE = [
    ((.000, .080, .260), (.00, .12, -1.0), .000, .020, .00, .100, .47),       # canna del naso
    ((.036, .034, .290), (.10, .05, -1.0), .000, .020, .00, .100, .62),
    ((.052, -.016, .290), (.30, .00, -1.0), .000, .020, .00, .100, .98),      # cuscini dei baffi, bianchi
    ((.068, -.050, .210), (.10, .00, -1.0), .000, .020, .00, .100, .98),      # labbra
    ((.056, .108, .176), (.10, .35, -1.0), .000, .020, .00, .100, .96),       # sopra gli occhi: due macchie bianche
    ((.066, .036, .196), (.20, .00, -1.0), .000, .020, .00, .100, .94),       # sotto gli occhi
    ((.000, .112, .155), (.00, .30, -1.0), .000, .020, .00, .100, .47),       # fronte
    ((.030, .134, .100), (.05, .24, -1.0), .000, .026, .00, .100, .46),
    ((.098, .125, .000), (.20, .90, -.30), .000, .020, .00, .100, .05),       # orecchie, dietro: nere
    ((.112, .160, .005), (.20, .90, -.30), .000, .020, .00, .100, .03),
    ((.102, .134, .042), (.15, .90, -.10), .000, .020, .00, .100, .95),       # orecchie, dentro
    ((.000, .136, .020), (.00, .15, -1.0), .095, .036, .20, .052, .42),       # cranio, dietro
    ((.110, .078, .118), (.42, .02, -1.0), .000, .034, .00, .100, .48),       # tempia
    ((.104, .012, .162), (.50, -.10, -1.0), .000, .034, .00, .100, .92),      # zigomo
    ((.124, .048, .128), (.60, .00, -.92), .092, .030, .22, .034, .50),       # il collare di pelo: comincia sullo zigomo, a file strette…
    ((.128, .000, .126), (.60, -.26, -.80), .118, .033, .26, .035, .90),
    ((.114, -.046, .126), (.54, -.56, -.68), .125, .034, .28, .036, .98),
    ((.140, .060, .080), (.64, .04, -.86), .150, .040, .32, .040, .50),       # … e dietro si allunga
    ((.146, .006, .080), (.64, -.28, -.78), .190, .045, .38, .041, .84),
    ((.134, -.048, .082), (.56, -.60, -.64), .205, .047, .40, .041, .97),
    ((.092, -.092, .088), (.34, -.80, -.60), .150, .043, .30, .041, .98),     # sotto la guancia
    ((.050, -.104, .070), (.16, -.92, -.46), .130, .042, .24, .048, .98),
    ((.000, -.102, .050), (.00, -.95, -.35), .135, .044, .26, .060, .98),     # gola
    ((.126, .092, .006), (.55, .04, -1.0), .155, .046, .28, .047, .44),       # dietro le orecchie
    ((.000, .118, -.050), (.00, .12, -1.0), .115, .042, .20, .062, .38),
]
GUIDE_BOCCA_TIGRE = [
    ((.000, -.070, .305), (.00, -.40, -1.0), .000, .020, .00, .100, .98),     # mento
    ((.000, -.110, .260), (.00, -.40, -1.0), .060, .026, .20, .038, .98),
    ((.042, -.112, .190), (.20, -.50, -1.0), .080, .032, .26, .042, .98),     # sotto
    ((.062, -.104, .115), (.35, -.65, -.75), .120, .040, .36, .048, .97),     # verso la guancia
]


def corpo_felino(b, k=1.24, largo=1.0, asciutto=True):
    """Tronco, zampe e piedi di un grande felino sullo scheletro della tigre: la tigre e il leone sono fratelli. `k`: quanto sono grosse le zampe, `largo` i piedi;
    `asciutto`: coi muscoli delle costole in vista."""
    v, o = b.corpo, b.o
    busto(v, [(-.780, .876, .765, .036, .0), (-.738, .914, .694, .086, .0), (-.660, .952, .622, .136, .0), (-.555, .972, .572, .168, .0), (-.430, .964, .544, .172, .05), (-.290, .938, .524, .160, .10),
              (-.140, .920, .490, .170, .12), (.040, .920, .442, .200, .12), (.200, .938, .402, .220, .10), (.350, .966, .384, .224, .06), (.490, .990, .392, .212, .0), (.600, .984, .430, .192, .0),
              (.690, .958, .492, .164, .0), (.760, .914, .572, .120, .0), (.808, .866, .655, .060, .0)], 2.2)
    v.piu(Tubo([(.054, .944, .440), (.056, .916, .120), (.056, .914, -.200), (.052, .934, -.500)], [.046, .050, .050, .046]), .034, PELO, 'busto', due=True)      # i muscoli della schiena, col solco in mezzo
    v.piu(Palla((.154, .772, .120), (.076, .124, .210), giro(0, -14)), .070, PELO, 'busto', due=True)                 # il gran dorsale, dietro la spalla
    for i, (y, z) in enumerate(((.560, .250), (.538, .150), (.532, .050), (.542, -.046)) if asciutto else ()):       # le dita del dentato: dove finiscono le costole
        v.piu(Palla((.164 - .010 * i, y, z), (.044, .086, .036), giro(0, 30)), .044, PELO, 'busto', due=True)
    v.piu(Tubo([(.084, .505, -.060), (.106, .512, -.240), (.146, .565, -.385)], [.034, .036, .044]), .070, PELO, 'busto', due=True)          # la piega di pelle fra pancia e coscia
    zampa_davanti_felino(v, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'], (.142, .028, .655), k)
    zampa_dietro_felino(v, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'], (.142, .028, -.640), k)
    v.meno(Tubo([(.226, .905, .262), (.250, .760, .268), (.246, .610, .318), (.226, .520, .372)], [.020, .028, .030, .022]), .046, None, due=True)      # il solco dietro la spalla
    artigli(b, piede(v, (.144, .0445 * largo, .656), .236 * largo, .228 * largo, .114 * largo, k=1.5), 'paw_f', .040, .0110)      # (la pianta poggia a zero: più di un centimetro sotto `bestie.sh` la rifiuta)
    v.piu(Palla((.092, .128, .634), (.018, .026, .022)), .016, PELO, 'piedeS', due=True)                              # lo sperone, dentro il polso
    artigli(b, [((.080, .114, .648), (-.22, -.62, .75))], 'paw_f', .032, .0090)
    artigli(b, piede(v, (.142, .0395 * largo, -.620), .202 * largo, .212 * largo, .102 * largo, k=1.4), 'paw_b', .034, .0096)


def tigre(b):
    v, o = b.corpo, b.o; b.triangoli = 29000; b.seme = 3; b.briciole = 900; b.muscoli = lambda P: .62 * liscio(.86, .68, P[:, 2]); corpo_felino(b)
    v.piu(Tronco([(.420, .965, .560, .170, .0), (.560, 1.000, .560, .184, .0), (.670, 1.030, .600, .182, .0), (.770, 1.056, .670, .170, .0), (.850, 1.070, .755, .148, .0), (.910, 1.060, .840, .110, .0), (.945, 1.030, .910, .060, .0)], 2.1),
          .080, PELO, 'collo')
    v.piu(Tubo([(.090, 1.020, .800), (.156, .905, .730), (.172, .760, .690)], [.056, .066, .058]), .050, PELO, 'collo', due=True)               # dal collo alla punta della spalla
    v.piu(Tubo([(0, .868, -.690), (0, .820, -.840), (0, .690, -1.080), (0, .565, -1.330), (0, .498, -1.520), (0, .515, -1.660), (0, .610, -1.755), (0, .715, -1.782)], [.070, .064, .057, .055, .054, .054, .050, .036], n=5), .050, PELO, 'coda')
    L = Locale(giro(0, 13), o['head'], 1.38, [(-.07, -.07, 1.02, 1.02), (.15, .150, 1.02, 1.02), (.23, .219, 1.07, 1.07), (.33, .304, 1.13, 1.13)]); d = testa_felino(v, b.bocca, L); occhi(b, L, d, .0180); denti_felino(b, L); baffi(b, L)
    b.testa, b.cerniera, b.triangoli_bocca = L, L((0, -.034, .078)), 1700
    b.guide = GUIDE_TIGRE + guide_in(L, GUIDE_TESTA_TIGRE); b.guide_bocca = guide_in(L, GUIDE_BOCCA_TIGRE); c, n2, su = d['orecchio']
    b.vietate += [(L((.056, .070, .190)), .046 * L.k), (L(c), .054 * L.k)]
    b.cura += [(L((0, .020, .312)), .050 * L.k, 5.0), (L(c), .066 * L.k, 2.0), (L((.040, -.010, .286)), .055 * L.k, 3.0), (L((.045, .070, .200)), .080 * L.k, 3.0)]

    def ciocche(pe):
        for s in (1, -1):                                                                                              # il pelo bianco nella conca dell'orecchio
            pelo_orecchio(pe, L, c, n2, su, V(s, 1, 1))
    b.ciocche = ciocche


# ------------------------------------------------------------------ il leone di giada
class Voluta(Lama):
    """Una ciocca che si avvolge: ha tutti i punti che chiede il giro, ma piedi, pesi e toni come una ciocca qualunque (sei: è quello che `scolpisci` si aspetta)."""
    def __init__(self, punti, normali, largo, spesso, piedi, cresta=.25):
        super().__init__(punti, normali, largo, spesso, cresta); self.vera = Lama(punti, normali, largo, spesso, cresta); t, x = self.strada, np.linspace(0, 1, 6)
        tg = unito(np.gradient(self.p, axis=0)); sei = lambda a: np.stack([np.interp(x, t, a[:, i]) for i in range(3)], 1)
        self.strada, self.piedi, self.verso, self.scarto = x, sei(np.broadcast_to(piedi, self.p.shape)), unito(sei(tg)), 0.0

    def dista_lungo(self, x, y, z):
        return self.vera.dista_lungo(x, y, z)


def chiocciola(pe, p, n, r, gira=1, da=0.0, giri=1.45, alto=.60, tono=None, k=.010):
    """Un ricciolo della criniera: entra dall'orlo e si avvolge salendo verso il centro. `r` il raggio, `da` da che parte entra (gradi, 0 = da sopra), `gira` +1 o -1."""
    n = unito(V(*n)); su = unito(V(0, 1, 0) - n * n[1]) if abs(n[1]) < .96 else unito(V(0, 0, 1) - n * n[2]); w = np.cross(su, n)
    t = np.linspace(0, 1, 16)[:, None]; a = np.radians(da) + gira * 2 * np.pi * giri * t; fuori = su * np.cos(a) + w * np.sin(a)
    q = V(*p) + fuori * r * (.70 * (1 - t) ** .92 + .08) + n * r * (alto * t ** 1.15 - .06); x = t[:, 0]
    la = Voluta(q, unito(n + fuori * .60 * (1 - t)), r * np.interp(x, [0, .14, .45, .8, 1], [.20, .31, .29, .22, .11]), r * np.interp(x, [0, .2, .7, 1], [.20, .27, .24, .12]), V(*p))
    la.ciocca, la.tono = pe.ciocche, tono; pe.ciocche += 1; pe.lame.append((la, k, PELO))


def volute(pe, righe, tono=None, giri=1.10, k=.012):
    """Ciocche lunghe che ondeggiano e si arricciano in punta come un'onda, tutte insieme. Una riga ognuna: (radice, verso, lunga, raggio del ricciolo, da che
    parte gira (+1 o -1), mezza larghezza, quanto si alza in punta[, piano]). Scorrono sulla pelle; con `piano` (la normale) stanno libere nell'aria: una
    cresta, una fiamma."""
    v = pe.v; m = len(righe); col = lambda i: np.array([r[i] for r in righe], float); sciolta = np.array([len(r) > 7 for r in righe])
    q, nor = appoggia(v, col(0)); q = np.where(sciolta[:, None], col(0), q); nor = np.where(sciolta[:, None], [unito(V(*r[7])) if len(r) > 7 else V(0, 1, 0) for r in righe], nor)
    d = np.array([unito(V(*r[1])) for r in righe]); d = unito(d - (d * nor).sum(1)[:, None] * nor); lunga, raggio, gira, larga, alza = (col(i) for i in range(2, 7)); f, n = 8, 24
    piedi, norm, prima, libera = [q], [nor], np.zeros(m), sciolta.copy()
    for i in range(1, n):
        if i <= f:                                                                             # il tratto disteso: una S leggera
            th = -gira * .55 * np.sin(np.pi * i / f); passo = lunga / f
        else:                                                                                  # la voluta: gira sempre più stretta
            u = (i - f) / (n - 1 - f); th = gira * 2 * np.pi * giri * u ** 1.10; passo = (th - prima) * gira * raggio * (1.0 - .78 * u)
        dt = th - prima; prima = th; d = d * np.cos(dt)[:, None] + np.cross(nor, d) * np.sin(dt)[:, None]; q = q + d * np.abs(passo)[:, None]
        di = v.in_punti(q, margine=.07).astype(float); gr = unito(v.pendenza(q, .006, margine=.07)); vic = (np.abs(di) < .055) & ((gr * nor).sum(1) > .30) & ~libera
        q = np.where(vic[:, None], q - gr * np.clip(di, -.03, .03)[:, None], q); nn = unito(np.where(vic[:, None], nor * .4 + gr * .6, nor)); libera |= ~vic
        d = unito(d - (d * nn).sum(1)[:, None] * nn); nor = nn; piedi.append(q); norm.append(nor)
    piedi, norm = np.array(piedi), np.array(norm); t = np.linspace(0, 1, n)
    lar = np.interp(t, [0, .12, .34, .7, 1], [.55, 1.0, .84, .50, .24]); spe = np.interp(t, [0, .2, .5, 1], [.62, 1.0, .80, .34]); su = np.interp(t, [0, .10, .30, 1], [-.95, .05, .45, .60])
    for j in range(m):
        W, B = larga[j], larga[j] * .62; p = piedi[:, j] + norm[:, j] * ((0 if sciolta[j] else su * B) + alza[j] * lunga[j] * t ** 1.5)[:, None]
        la = Voluta(p, norm[:, j], np.maximum(W * lar, .0060), np.maximum(B * spe, .0050), piedi[:, j]); la.ciocca, la.tono = pe.ciocche, tono; pe.ciocche += 1; pe.lame.append((la, k, PELO))


#         dove                 verso               lunga larga alza  passo tono
GUIDE_LEONE = [
    ((.000, 1.230, .740), (.00, .08, -1.0), .000, .044, .10, .120, .08),      # la criniera: la fanno i riccioli, qui c'è solo il colore di sotto
    ((.250, 1.060, .720), (.35, .00, -1.0), .000, .044, .10, .120, .08),
    ((.310, .880, .680), (.20, -.45, -.85), .000, .044, .10, .120, .08),
    ((.230, .680, .740), (.10, -.85, -.45), .000, .044, .10, .120, .10),
    ((.000, .580, .800), (.00, -1.0, -.20), .000, .044, .10, .120, .16),
    ((.000, 1.000, .420), (.00, .04, -1.0), .000, .042, .22, .100, .08),      # il filo della schiena, sotto la cresta
    ((.000, .945, .200), (.00, .00, -1.0), .000, .044, .24, .100, .20),
    ((.000, .930, -.100), (.00, .00, -1.0), .000, .044, .22, .100, .24),
    ((.000, .955, -.420), (.00, -.04, -1.0), .000, .044, .20, .100, .24),
    ((.095, .935, .100), (.05, -.10, -1.0), .000, .050, .08, .120, .44),
    ((.110, .930, -.420), (.05, -.16, -1.0), .000, .050, .08, .120, .44),
    ((.235, .840, .400), (.04, -.50, -.86), .000, .058, .08, .120, .45),      # spalla
    ((.220, .640, .560), (.00, -.88, -.40), .000, .056, .08, .120, .47),
    ((.190, .470, .430), (.05, -.72, -.70), .000, .040, .38, .120, .46),      # gomito
    ((.235, .800, .100), (.00, -.30, -.95), .000, .058, .07, .120, .47),      # costato
    ((.205, .560, .130), (.05, -.50, -.86), .000, .054, .12, .110, .56),
    ((.110, .400, .180), (.06, -.62, -.78), .000, .044, .28, .070, .90),      # ventre
    ((.000, .390, .150), (.00, -.40, -.90), .000, .044, .26, .076, .97),
    ((.050, .500, -.280), (.05, -.62, -.78), .000, .044, .30, .072, .95),
    ((.050, .480, .620), (.06, -.80, -.55), .000, .046, .18, .084, .80),      # petto, sotto
    ((.150, .580, -.280), (.00, -.50, -.86), .000, .050, .10, .110, .55),
    ((.190, .800, -.250), (.00, -.32, -.95), .000, .058, .07, .120, .47),     # vita
    ((.235, .820, -.560), (.00, -.58, -.80), .000, .058, .08, .120, .45),     # coscia
    ((.165, .640, -.710), (.06, -.88, -.45), .000, .042, .34, .120, .46),
    ((.070, .620, -.560), (-.10, -.92, -.35), .000, .042, .18, .120, .90),
    ((.220, .640, -.420), (.00, -.82, -.56), .000, .054, .08, .120, .46),
    ((.200, .450, -.440), (.00, -.90, -.42), .000, .050, .06, .120, .46),     # ginocchio
    ((.160, .390, -.610), (.00, -.85, -.50), .000, .034, .26, .120, .44),
    ((.150, .240, -.690), (.00, -1.0, -.10), .000, .032, .16, .120, .40),     # garretto
    ((.145, .080, -.640), (.00, -1.0, .10), .000, .034, .00, .200, .30),      # piedi: più scuri, come consumati dall'acqua
    ((.205, .330, .600), (.00, -1.0, .03), .000, .034, .10, .120, .44),
    ((.160, .300, .480), (.00, -.95, -.30), .000, .032, .26, .120, .44),
    ((.150, .160, .600), (.00, -1.0, .05), .000, .032, .10, .120, .38),
    ((.145, .070, .680), (.00, -.60, .80), .000, .034, .00, .200, .30),
    ((.040, .860, -.800), (.10, -.15, -1.0), .000, .042, .11, .062, .20),     # coda
    ((.040, .690, -1.120), (.10, -.30, -.90), .000, .040, .10, .060, .10),
    ((.040, .740, -1.340), (.03, .95, -.05), .000, .042, .10, .052, .06),     # la fiamma
    ((.030, .940, -1.380), (.03, .95, .10), .000, .042, .10, .052, .06),
]
GUIDE_TESTA_LEONE = [
    ((.000, .080, .260), (.00, .12, -1.0), .000, .020, .00, .100, .47),       # canna del naso
    ((.036, .034, .290), (.10, .05, -1.0), .000, .020, .00, .100, .58),
    ((.052, -.016, .290), (.30, .00, -1.0), .000, .020, .00, .100, .90),      # cuscini dei baffi
    ((.068, -.050, .210), (.10, .00, -1.0), .000, .020, .00, .100, .90),
    ((.056, .108, .176), (.10, .35, -1.0), .000, .020, .00, .100, .50),
    ((.066, .036, .196), (.20, .00, -1.0), .000, .020, .00, .100, .72),       # sotto gli occhi
    ((.000, .112, .155), (.00, .30, -1.0), .000, .020, .00, .100, .46),       # fronte
    ((.030, .134, .100), (.05, .24, -1.0), .000, .026, .00, .100, .40),
    ((.098, .125, .000), (.20, .90, -.30), .000, .020, .00, .100, .20),       # orecchie
    ((.112, .160, .005), (.20, .90, -.30), .000, .020, .00, .100, .10),
    ((.102, .134, .042), (.15, .90, -.10), .000, .020, .00, .100, .90),
    ((.000, .136, .020), (.00, .15, -1.0), .000, .036, .20, .120, .10),       # cranio, dietro
    ((.110, .078, .118), (.42, .02, -1.0), .000, .034, .00, .100, .46),       # tempia
    ((.104, .012, .162), (.50, -.10, -1.0), .000, .034, .00, .100, .60),      # zigomo
    ((.130, .000, .110), (.60, -.26, -.80), .000, .033, .26, .100, .40),
    ((.092, -.080, .110), (.34, -.80, -.60), .000, .043, .30, .100, .60),
    ((.000, .170, .010), (.00, .30, -1.0), .000, .044, .10, .100, .07),       # e tutt'attorno alla faccia la criniera, scura
    ((.085, .172, -.020), (.30, .20, -1.0), .000, .044, .10, .100, .07),
    ((.162, .070, .040), (.60, .10, -1.0), .000, .044, .10, .100, .07),
    ((.166, -.030, .050), (.60, -.30, -.90), .000, .044, .10, .100, .07),
    ((.120, -.115, .050), (.40, -.80, -.60), .000, .044, .10, .100, .07),
    ((.000, -.150, .040), (.00, -1.0, -.30), .000, .044, .10, .100, .09),
    ((.000, -.068, .300), (.00, -.40, -1.0), .000, .020, .00, .100, .90),     # mento
    ((.000, -.150, .290), (.00, -1.0, .10), .000, .026, .20, .100, -.25),     # la barba, scura come la criniera
    ((.032, -.152, .225), (.00, -1.0, .10), .000, .026, .20, .100, -.25),
    ((.042, -.112, .190), (.20, -.50, -1.0), .000, .032, .26, .100, .60),
]


def leone(b):
    """Il guardiano del santuario sceso dal suo piedistallo: corpo liscio di giada, criniera, sopracciglia, barba e coda a riccioli, un cordone rosso col sonaglio."""
    v, o = b.corpo, b.o; b.triangoli = 29900; b.seme = 4; b.briciole = 900; b.muscoli = lambda P: .50 * liscio(.80, .60, P[:, 2]); corpo_felino(b, 1.32, 1.10, False)
    v.piu(Palla((0, .640, -.060), (.176, .196, .420)), .090, PELO, 'busto')                                            # il ventre pieno: non è una bestia che ha fame
    v.piu(Palla((.088, .660, .720), (.112, .150, .110), giro(0, 18)), .060, PELO, 'busto', due=True)                 # petto largo, da chi monta la guardia
    v.piu(Tronco([(.400, 1.010, .600, .190, .0), (.500, 1.110, .540, .256, .0), (.610, 1.190, .500, .302, .0), (.720, 1.235, .505, .326, .0), (.820, 1.240, .570, .312, .0), (.900, 1.210, .665, .276, .0), (.965, 1.150, .770, .212, .0), (.990, 1.085, .840, .124, .0)], 2.1),
          .070, PELO, 'collo')                                                                                         # la massa della criniera
    v.piu(Tubo([(0, .868, -.690), (0, .835, -.830), (0, .750, -.980), (0, .680, -1.120), (0, .665, -1.240), (0, .720, -1.330)], [.074, .068, .060, .058, .062, .050], n=5), .050, PELO, 'coda')
    v.piu(Tubo([(0, .690, -1.290), (0, .780, -1.350), (0, .880, -1.370)], [.058, .060, .022], (1.15, 1, 1), n=5), .030, PELO, 'coda')      # il cuore della fiamma
    L = Locale(giro(0, 11), o['head'], 1.44, [(-.07, -.07, 1.02, 1.02), (.15, .150, 1.02, 1.02), (.23, .219, 1.10, 1.07), (.33, .300, 1.18, 1.13)]); d = testa_felino(v, b.bocca, L)
    # il naso grosso e tondo dei leoni di pietra, le sopracciglia pesanti che finiscono in un ricciolo
    L.piu(v, Palla((0, .0390, .3100), (.0400, .0230, .0230)), .010, FACCIA); L.piu(v, Palla((.0290, .0270, .3050), (.0190, .0180, .0220)), .006, FACCIA, due=True)
    L.meno(v, Palla((.0200, .0250, .3300), (.0088, .0080, .0130), giro(1, 18)), .002, SCURO, due=True)
    q, n = L.su(v, [(.018, .086, .212), (.040, .100, .200), (.066, .106, .184), (.090, .110, .160)], [.004, .009, .010, .006])
    L.piu(v, Tubo(q, [.0070, .0120, .0130, .0090], n=6), .010, due=True)
    for (x, y, z), l, r in (((0, -.104, .272), .050, .0170), ((.027, -.102, .254), .040, .0140)):                      # la barba: tre ganci sotto il mento, che si muovono con la mandibola
        g = [(x, y + .012, z - .004), (x, y - l * .45, z + .008), (x, y - l * 1.02, z + .002), (x, y - l * 1.30, z - l * .42), (x, y - l * 1.02, z - l * .80), (x, y - l * .66, z - l * .62), (x, y - l * .74, z - l * .36)]
        L.piu(b.bocca, Tubo(g, np.array([1.05, 1.0, .92, .78, .62, .46, .30]) * r, (.92, 1, 1), n=5), .006, due=x > 0)
    occhi(b, L, d, .0186); denti_felino(b, L)
    b.testa, b.cerniera, b.triangoli_bocca = L, L((0, -.034, .078)), 2100
    b.guide = GUIDE_LEONE + guide_in(L, GUIDE_TESTA_LEONE); c, n2, su = d['orecchio']
    # i riccioli, in cerchi attorno alla faccia: (z, altezza del centro, mezza larghezza, mezza altezza, raggio, angoli da sopra)
    messi = [((rx * np.sin(np.radians(a)), cy + ry * np.cos(np.radians(a)), z), r, a) for z, cy, rx, ry, r, angoli in (
        (.955, .975, .245, .245, .057, (0, 23, 68, 92, 116, 140, 164)), (.865, .920, .305, .315, .067, (12, 35, 58, 82, 105, 128, 152)),
        (.755, .880, .330, .355, .073, (0, 23, 46, 69, 92, 115, 138, 161)), (.635, .850, .315, .350, .074, (12, 36, 60, 84, 108))) for a in angoli]
    messi += [((.070, .470, .730), .052, 200), ((.150, .500, .690), .056, 160), ((.055, .640, -1.270), .044, 120)]      # il petto fra le zampe, il nodo della coda
    tutti = [(V(*p) * V(s, 1, 1), r, s, a * s) for p, r, a in messi for s in ((1, -1) if abs(p[0]) > 1e-6 else (1,))]
    P, N = appoggia(v, np.array([p for p, *_ in tutti])); b.riccioli = [(P[i], N[i], r, s, a) for i, (_, r, s, a) in enumerate(tutti)]
    for p, n, r, s, a in b.riccioli:
        t = unito(np.cross(n, V(0, 1, .01))); v.piu(Palla(p + n * r * .04, (r * .98, r * .98, r * .44), np.stack([t, np.cross(n, t), n], 1)), .012, PELO, 'coda' if p[2] < -.9 else 'collo')
    # il cordone rosso, e il sonaglio che pende sul petto
    q, _ = appoggia(v, [(.255, .790, .870), (.180, .680, .895), (.090, .610, .905), (0, .592, .905)], [.004, .022, .030, .032])
    v.piu(Tubo(q, [.0150, .0155, .0160, .0165], n=6), .002, INTERNO, 'busto', due=True); s0 = q[-1] + V(0, -.066, .024)
    v.piu(Palla(s0, (.058, .056, .058)), .002, METALLO, 'busto'); v.piu(Tubo([s0 + V(.062 * np.cos(a), .004, .062 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 13)], np.full(13, .0078), n=2), .002, METALLO, 'busto')
    v.meno(Tubo([s0 + V(-.032, -.034, .047), s0 + V(0, -.040, .054), s0 + V(.032, -.034, .047)], [.0080] * 3), .002, SCURO)
    b.vietate += [(L((.056, .070, .190)), .046 * L.k), (L(c), .054 * L.k)]
    b.cura += [(L((0, .020, .312)), .050 * L.k, 4.0), (L(c), .066 * L.k, 1.5), (L((.040, -.010, .286)), .055 * L.k, 2.0), (L((.045, .070, .200)), .080 * L.k, 3.0), (s0, .080, 2.0)] + [(p, r * 1.15, 2.6) for p, _, r, _, _ in b.riccioli if p[0] >= 0]
    lati = lambda righe: [tuple(V(*x) * V(s, 1, 1) if i in (0, 1) else x * s if i == 4 else V(*x) * V(1, s, s) if i == 7 else x for i, x in enumerate(r)) for r in righe for s in ((1, -1) if r[0][0] > 0 else (1,))]

    def ciocche(pe):
        for p, n, r, s, a in b.riccioli:
            chiocciola(pe, p + n * r * .30, n, r, s, a + 150 * s, tono=.05)
        qf, nf = L.su(v, [(0, .124, .146)]); chiocciola(pe, L(qf[0]), L.verso(nf[0]), .036 * L.k, 1, 180, tono=.05)      # in mezzo alla fronte
        volute(pe, lati([(L((.016, .088, .213)), L.verso(V(.86, .36, -.36)), .082 * L.k, .027 * L.k, 1, .0165 * L.k, .10)]), tono=.05, k=.006)      # le sopracciglia
        tondo = lambda a, z, rx=.300, ry=.325, cy=.845: (rx * np.sin(np.radians(a)), cy + ry * np.cos(np.radians(a)), z)
        for z, passo, m in ((.600, 12, (.190, .048, .30)), (.540, 13, (.180, .046, .24))):                             # la gonna della criniera: ciocche a fiamma che cadono sulle spalle…
            P = np.array([tondo(a, z) for a in np.arange(-120, 121, passo) + passo * .25 * (z < .55)]); pe.cresce(appoggia(v, P)[0], misure=m, tono=.05, punte=(1, 2), spessa=1.5, arriccia=30)
        volute(pe, lati([(tondo(a, .560), (.28 * np.sin(np.radians(a)), -.42 * np.sin(np.radians(a)) ** 2, -1.0), .175, .044, -1, .029, .16) for a in (20, 58, 96)]), tono=.05)      # … e fra le ciocche tre onde
        for r, m, d in (([(.185, .500, .440), (.195, .440, .465), (.170, .400, .490)], (.115, .036, .42), (.05, -.55, -1.0)),                            # i ciuffi: gomiti,
                        ([(.190, .680, -.715), (.185, .610, -.715), (.175, .540, -.700), (.165, .480, -.690)], (.135, .040, .40), (.05, -.60, -.90)),      # dietro le cosce,
                        ([(.152, .318, -.705)], (.120, .038, .30), (.00, -.75, -.80))):                                                                    # garretti
            for s in (1, -1):
                pe.cresce(np.array(r) * V(s, 1, 1), verso=V(*d) * V(s, 1, 1), misure=m, tono=.06, arriccia=22)
        volute(pe, lati([((.215, .900, -.440), (.05, -.10, -1.0), .190, .044, -1, .025, .05), ((.225, .820, -.440), (.05, -.45, -.90), .185, .040, -1, .024, .05), ((.225, .740, -.430), (.05, -.80, -.62), .160, .036, -1, .022, .05),
                         ((.245, .700, .420), (.05, -.62, -.80), .150, .038, -1, .023, .05), ((.235, .620, .470), (.05, -.90, -.45), .130, .034, -1, .021, .05)]), tono=.24, k=.018)      # onde intagliate sulle cosce e sulle spalle
        P = appoggia(v, [(0, 1.02, .430), (0, .98, .300), (0, .95, .175), (0, .93, .055), (0, .93, -.065), (0, .93, -.185), (0, .95, -.305), (0, .97, -.425), (0, .97, -.540)])[0]
        cresta = [(p * V(0, 1, 1) + V(.010 * (-1) ** i, -.004, 0), (0, .50, -1.0), g * .115, g * .035, 1, g * .030, 0, (1, .20 * (-1) ** i, 0)) for i, (p, g) in enumerate(zip(P, (1.10, 1.08, 1.05, 1.0, 1.0, 1.0, 1.0, .95, .88)))]
        volute(pe, cresta, tono=.05)                                                                                   # la cresta lungo la schiena, un'onda dietro l'altra
        volute(pe, lati([((0, .720, -1.345), (0, 1.0, .02), .270, .120, 1, .050, 0, (1, 0, 0)), ((0, .710, -1.375), (0, .92, -.45), .215, .100, -1, .044, 0, (1, 0, 0)), ((0, .730, -1.300), (0, .92, .42), .150, .080, 1, .038, 0, (1, 0, 0)),
                         ((.026, .720, -1.350), (.24, 1.0, -.10), .225, .110, 1, .044, 0, (1, -.25, 0)), ((.030, .715, -1.365), (.42, .85, -.42), .170, .090, -1, .040, 0, (.9, -.45, .1)), ((.028, .725, -1.315), (.36, .92, .22), .130, .080, 1, .034, 0, (1, -.4, 0)),
                         ((.030, .705, -1.360), (.70, .55, -.45), .115, .070, -1, .034, 0, (.6, -.8, .1))]), tono=.05, giri=.26)      # la coda: una fiamma…
        volute(pe, lati([((0, .690, -1.350), (0, .20, -1.0), .130, .044, -1, .031, 0, (1, 0, 0)), ((.030, .720, -1.330), (.72, .55, -.50), .130, .040, 1, .029, 0, (.55, -.80, .1)), ((0, .735, -1.270), (0, .85, .60), .095, .034, 1, .026, 0, (1, 0, 0))]), tono=.05)
    b.ciocche = ciocche


SPECIE = {'orso': orso, 'tigre': tigre, 'leone': (leone, 'tigre')}          # il leone nel file non c'era: nasce sulle ossa della tigre, e si muove come lei
