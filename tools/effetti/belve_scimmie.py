"""Le scimmie, scolpite come il lupo: la scimmia di montagna e l'urlatrice. Gli attrezzi e le istruzioni stanno in belve.py, che raccoglie da sé il dizionario SPECIE.

    python3 tools/effetti/belve.py --solo scimmia         # come ogni altra specie (belve.py, in testa)

Lo scheletro è quello dei quadrupedi, ma qui sta seduto sulle anche con la schiena a 45 gradi: il tronco si disegna lungo la spina (`Locale` girato), le braccia
sono colonne lunghe, le mani poggiano sulle dita (il polso resta alto, il palmo scende alle nocche, le dita ad arco si aggrappano a terra: alzate sopra la testa
diventano artigli aperti), i piedi poggiano tutta la pianta e hanno l'alluce che si stacca. I pesi delle ossa hanno una funzione loro (`pesi_scimmia`): quella dei
quadrupedi divide davanti e dietro con la z, e qui il ginocchio sta più avanti dell'anca.
"""
import numpy as np

from belve import (FACCIA, INTERNO, PELO, SCURO, ZANNE, Locale, _oltre, artigli, graffi, guide_in, occhi, punta, trasporta)
from belve_rete import V, Lama, Palla, Tronco, Tubo, curva, giro, liscio, spiana, superficie, unito


# ------------------------------------------------------------------ il corpo
def assi(lungo, diritto):
    """Tre assi per un ellissoide schiacciato: di traverso, il diritto, il lungo."""
    d = unito(V(*lungo)); n = V(*diritto); n = unito(n - d * (n @ d))
    return np.stack([np.cross(n, d), n, d], 1)


def braccio(v, s, g, p, k=1.0, m=1.0):
    """Il braccio sinistro (l'altro è lo specchio): il deltoide è quasi una palla centrata sul giunto, così quando il braccio va sopra la testa la spalla resta tonda."""
    s, g, p = V(*s), V(*g), V(*p); u = lambda q: g * (1 - q) + p * q
    v.piu(Palla(s + V(-.050, .040, -.070) * k, V(.070 * m, .110, .095 * m) * k, giro(0, -40)), .050 * k, PELO, 'busto', due=True)                 # scapola
    v.piu(Palla(s + V(-.062, -.060, .024) * k, V(.066 * m, .080, .054 * m) * k, giro(0, 14)), .040 * k, PELO, 'busto', due=True)                  # pettorale
    v.piu(Palla(s + V(.006, -.006, .002) * k, V(.058 * m, .080, .068 * m) * k), .030 * k, PELO, 'spallaS', due=True)                              # deltoide
    v.piu(Tubo([s + V(.008, -.050, .002) * k, s * .5 + g * .5 + V(.006, 0, .006) * k, g + V(.002, .030, .004) * k], np.array([.056 * m, .050 * m, .042]) * k), .024 * k, PELO, 'braccioS', due=True)
    v.piu(Palla(s * .48 + g * .52 + V(.006, .010, -.030) * k, V(.038 * m, .118, .038 * m) * k, giro(0, 5)), .024 * k, PELO, 'braccioS', due=True)      # tricipite
    v.piu(Palla(s * .52 + g * .48 + V(.004, .000, .034) * k, V(.033 * m, .092, .032 * m) * k, giro(0, 2)), .024 * k, PELO, 'braccioS', due=True)       # bicipite
    v.piu(Palla(g + V(.002, .004, -.030) * k, V(.022, .034, .022) * k), .018 * k, PELO, 'braccioS', due=True)                                     # punta del gomito
    v.piu(Tubo([g + V(0, .004, .002) * k, u(.22) + V(.006, 0, .004) * k, u(.50) + V(.003, 0, .002) * k, u(.80), p], np.array([.042, .047 * m, .040, .030, .027]) * k, (1.0, 1, 1), n=8),
          .018 * k, PELO, 'braccioS', due=True)                                                                                                   # avambraccio
    v.piu(Palla(u(.26) + V(.012, 0, .014) * k, V(.032 * m, .090, .034 * m) * k, giro(0, -14)), .022 * k, PELO, 'braccioS', due=True)
    v.piu(Palla(p + V(0, .002, .002) * k, V(.030, .030, .025) * k), .014 * k, PELO, 'manoS', due=True)                                            # polso


def dita(v, basi, gruppo, k=1.0, arco=1.0, lungo=1.0):
    """Le dita, una per base (punto, gradi di lato, quanto lunga, raggio): nocca, prima falange quasi in piano, le altre due che scendono a terra. Rende dove
    spuntano le unghie."""
    esce = []
    for b, g, q, r in basi:
        R = giro(1, g); b = V(*b); q = q * k * lungo; r = r * k; y = b[1]
        p = [b, b + R @ V(0, .0080 * arco * k, .040 * q / k), b + R @ V(0, 0, .069 * q / k), b + R @ V(0, 0, .083 * q / k)]
        p[2][1] = y * .55 + r * .30; p[3][1] = r * .80
        v.piu(Tubo(p, np.array([1.06, 1.0, .90, .74]) * r, n=4), .0045 * k, SCURO, gruppo, due=True)
        v.piu(Palla(p[1], V(1.08, 1.10, 1.02) * r), .004 * k, SCURO, gruppo, due=True)                                  # la nocca di mezzo
        v.piu(Palla(p[2] + V(0, -r * .1, 0), V(1.0, 1.0, 1.0) * r), .004 * k, SCURO, gruppo, due=True)
        esce.append((p[3] + R @ V(0, r * .42, r * .20), R @ unito(V(0, -.42, 1.0))))
    return esce


def mano(v, p, n, k=1.0):
    """La mano sinistra: dal polso `p` il dorso scende alle nocche `n`, le quattro dita ad arco, il pollice corto dalla parte di dentro."""
    p, n = V(*p), V(*n); R = assi(n - p, (0, .5, .87)); l = np.linalg.norm(n - p)
    v.piu(Palla(p * .40 + n * .60, V(.045 * k, .0185 * k, l * .62), R), .018 * k, PELO, 'manoS', due=True)                                    # il dorso
    v.piu(Palla(p * .24 + n * .76 + R @ V(0, -.012, 0) * k, V(.042 * k, .0160 * k, l * .60), R), .008 * k, SCURO, 'manoS', due=True)            # il palmo, nudo fino alle dita: a braccia alzate si vede
    basi = [(n + V(x, y, z) * k, g, q, r) for x, y, z, g, q, r in ((-.0385, -.002, -.004, -15, .93, .0132), (-.0130, .002, .004, -5, 1.04, .0138), (.0130, .001, .003, 5, 1.0, .0134), (.0375, -.004, -.007, 16, .84, .0120))]
    for b, *_ in basi:
        v.piu(Tubo([p * .55 + b * .45 + R @ V(0, .008, 0) * k, b + R @ V(0, .003, 0) * k], np.array([.0085, .0120]) * k), .010 * k, PELO, 'manoS', due=True)      # i tendini fino alle nocche
        v.piu(Palla(b + R @ V(0, -.0095, -.0030) * k, V(.0150, .0105, .0170) * k, R), .005 * k, SCURO, 'manoS', due=True)                       # il cuscinetto sotto la nocca
    esce = dita(v, basi, 'manoS', k)
    t = [p * .62 + n * .38 + V(-.034, .000, -.004) * k, p * .30 + n * .70 + V(-.056, .000, .000) * k, V(n[0] - .071 * k, .030 * k, n[2] + .016 * k), V(n[0] - .076 * k, .011 * k, n[2] + .034 * k)]
    v.piu(Tubo(t, np.array([.0150, .0142, .0126, .0092]) * k, n=4), .008 * k, SCURO, 'manoS', due=True)                                       # pollice
    v.piu(Palla(t[2], V(.0134, .0134, .0134) * k), .004 * k, SCURO, 'manoS', due=True)
    return esce + [(t[3] + V(-.001, .004, .003) * k, unito(V(-.12, -.42, 1.0)))]


def gamba(v, a, g, t, k=1.0, m=1.0):
    """La gamba accovacciata: coscia in avanti, ginocchio alto, stinco che torna indietro sul tallone."""
    a, g, t = V(*a), V(*g), V(*t); u = lambda q: g * (1 - q) + t * q; s = unito(t - g); n = unito(np.cross(V(1, 0, 0), s)); n = n * np.sign(-n[2])       # n: il dietro dello stinco
    v.piu(Palla(a + V(-.026, .000, -.024) * k, V(.074 * m, .098, .092 * m) * k, giro(0, 30)), .040 * k, PELO, 'cosciaS', due=True)                   # natica
    v.piu(Tubo([a + V(.002, -.006, .006) * k, a * .5 + g * .5 + V(.014, .006, .004) * k, g + V(.000, .004, -.016) * k], np.array([.080 * m, .070 * m, .049]) * k), .036 * k, PELO, 'cosciaS', due=True)
    v.piu(Palla(a * .5 + g * .5 + V(.002, -.044, -.030) * k, V(.048 * m, .062, .098) * k, assi(g - a, (0, 1, .6)) @ np.eye(3)), .034 * k, PELO, 'cosciaS', due=True)     # sotto la coscia
    v.piu(Palla(g + V(.001, .000, .002) * k, V(.041, .043, .041) * k), .026 * k, PELO, 'stincoS', due=True)                                          # ginocchio
    v.piu(Tubo([g + V(0, -.012, -.006) * k, u(.30), u(.65), t], np.array([.043, .040, .030, .025]) * k, n=8), .020 * k, PELO, 'stincoS', due=True)
    v.piu(Palla(u(.32) + n * .020 * k, V(.034 * m, .034, .080) * k, assi(s, n)), .022 * k, PELO, 'stincoS', due=True)                                 # polpaccio
    v.piu(Palla(t + V(0, .000, .000) * k, V(.028, .032, .029) * k), .014 * k, PELO, 'piedeS', due=True)                                               # caviglia


def piede_scimmia(v, t, n, k=1.0):
    """Il piede sinistro, tutta la pianta a terra: tallone, dorso, quattro dita lunghe e l'alluce staccato dalla parte di dentro. `n`: dove cominciano le dita."""
    t, n = V(*t), V(*n)
    v.piu(Tubo([t + V(0, .034, .026) * k, t + V(0, .002, -.012) * k, V(t[0] - .001, .046 * k, t[2] - .028 * k), V(t[0] - .001, .030 * k, t[2] - .022 * k)], np.array([.0210, .0235, .0265, .0270]) * k, n=5), .022 * k, PELO, 'piedeS', due=True)      # tendine e tallone
    v.piu(Palla(V(t[0], .046 * k, t[2] + .006 * k), V(.0240, .0350, .0460) * k), .016 * k, PELO, 'piedeS', due=True)                                   # sotto la caviglia è pieno
    v.piu(Tubo([t + V(0, -.010, .004) * k, V(t[0], .056 * k, t[2] + .040 * k), n + V(-.002, .010, -.020) * k, n], np.array([.0290, .0285, .0250, .0210]) * k, (.76, 1, 1), n=5), .018 * k, PELO, 'piedeS', due=True)
    v.piu(Palla(V(n[0] - .002, .014 * k, (t[2] + n[2]) / 2 - .010 * k), V(.033 * k, .0135 * k, abs(n[2] - t[2]) * .62)), .008 * k, SCURO, 'piedeS', due=True)     # la pianta
    basi = [(n + V(x, y, z) * k, g, q, r) for x, y, z, g, q, r in ((-.0170, .000, .004, -7, .84, .0122), (.0065, .001, .002, 1, .88, .0124), (.0290, -.001, -.004, 9, .82, .0118), (.0490, -.004, -.014, 19, .70, .0106))]
    esce = dita(v, basi, 'piedeS', k, .4)
    q = [V(t[0] - .018 * k, .038 * k, n[2] - .058 * k), V(t[0] - .043 * k, .031 * k, n[2] - .030 * k), V(t[0] - .056 * k, .022 * k, n[2] + .000 * k), V(t[0] - .058 * k, .012 * k, n[2] + .020 * k)]
    v.piu(Tubo(q, np.array([.0170, .0158, .0140, .0100]) * k, n=4), .010 * k, SCURO, 'piedeS', due=True)                                             # alluce
    return esce + [(q[3] + V(-.001, .004, .003) * k, unito(V(-.06, -.36, 1.0)))]


# ------------------------------------------------------------------ la testa
def testa_scimmia(v, m, L, barba=True):
    """Testa di scimmia nel suo spazio `L` (metri di una testa lunga 25 cm): v riceve cranio, maschera nuda e muso, m la mandibola. Fronte che fugge all'indietro,
    arcata a visiera che scende in mezzo, occhi piccoli e vicini in fondo a due buche, naso piatto, muso corto col labbro lungo e il rilievo dei canini. `barba`: la
    mandibola ha il pelo (sennò è pelle nuda, e le `guide_bocca` non servono)."""
    L.piu(v, Palla((0, .044, .044), (.083, .082, .098), giro(0, -14)), .045)                                          # cranio
    L.piu(v, Palla((.050, -.006, .066), (.037, .056, .056)), .034, due=True)                                          # masseteri: la guancia sotto il pelo
    L.piu(v, Palla((0, .020, .098), (.067, .073, .062)), .012, FACCIA)                                                # la maschera nuda
    L.piu(v, Tronco([(.085, .030, -.050, .060), (.130, .026, -.049, .059), (.165, .018, -.047, .055), (.195, .010, -.045, .051), (.218, .003, -.042, .045), (.235, -.005, -.038, .035), (.246, -.014, -.032, .018)], 2.5),
          .016, FACCIA)                                                                                               # muso
    L.piu(v, Palla((.036, -.014, .194), (.0155, .0270, .0250)), .014, FACCIA, due=True)                               # il rilievo del canino
    L.piu(v, Tubo([(0, .052, .152), (0, .034, .170), (0, .016, .198), (0, .007, .222)], [.0105, .0100, .0108, .0120], (.80, 1, 1), n=6), .010, FACCIA)          # canna del naso
    L.piu(v, Tubo([(.017, .030, .172), (.024, .018, .190), (.027, .006, .206)], [.0070, .0095, .0085], n=5), .010, FACCIA, due=True)      # i due rilievi accanto al naso, che il ringhio arriccia
    L.piu(v, Tubo([(.030, .014, .158), (.048, .014, .142), (.062, .021, .116), (.068, .030, .092)], [.0090, .0135, .0140, .0095], n=6), .018, FACCIA, due=True)   # zigomo
    L.meno(v, Palla((.070, -.012, .148), (.016, .018, .030), giro(1, -18)), .020, None, due=True)                     # la guancia scavata sotto
    L.piu(v, Tubo([(0, .061, .154), (.015, .066, .157), (.034, .074, .150), (.052, .077, .130), (.066, .069, .105), (.072, .052, .091), (.070, .036, .089)], [.0118, .0138, .0148, .0136, .0116, .0098, .0098], n=6), .016, FACCIA, due=True)      # arcata a visiera, che gira attorno all'occhio fino allo zigomo
    L.piu(v, Palla((.0505, .036, .104), (.0225, .0440, .0270), giro(1, 32)), .012, FACCIA, due=True)                   # la tempia: pelle nuda anche lì, sennò fra arcata e zigomo resta un'intaccatura
    L.piu(v, Tubo([(.063, .064, .113), (.0665, .049, .108), (.0660, .033, .106)], [.0080, .0110, .0085], n=5), .010, FACCIA, due=True)
    # l'occhio: buca fonda e buia, palpebre a mandorla che scendono verso il naso
    e, _ = L.su(v, [(.0310, .044, .160)]); e = e[0]; n = unito(V(.25, .02, .96))
    lungo = unito(np.cross(n, np.cross(V(.92, .29, -.28), n))); alto = np.cross(n, lungo); alto *= np.sign(alto[1])
    w, h = .0185, .0112
    sul = lambda a: e + lungo * (np.asarray(a, float)[:, :1] * w) + alto * (np.asarray(a, float)[:, 1:] * h)
    L.meno(v, Palla(e + n * .007, (.0245, .0160, .0140), np.stack([lungo, alto, n], 1)), .007, SCURO, due=True)
    fondo = lambda a: sul(a) - n * (.0030 + .0050 * (np.asarray(a, float)[:, :1] ** 2))
    L.piu(v, Tubo(fondo([(-1.15, -.34), (-.55, .44), (.10, .74), (.62, .70), (1.15, .24)]) + n * .0036, [.0032, .0052, .0062, .0054, .0032], n=5), .004, SCURO, due=True)
    L.piu(v, Tubo(fondo([(-1.15, -.34), (-.50, -.82), (.12, -.90), (.66, -.52), (1.15, .24)]) + n * .0010, [.0030, .0040, .0046, .0040, .0030], n=5), .004, SCURO, due=True)
    q, _ = L.su(v, [(.016, .026, .165), (.030, .019, .160), (.047, .022, .148), (.060, .032, .128)], [-.004, -.0015, -.0015, -.004]); L.piu(v, Tubo(q, [.0040, .0056, .0056, .0040], n=5), .005, FACCIA, due=True)      # la borsa sotto
    # naso piatto, due virgole per narici; le rughe fra le arcate, quelle del ringhio e la piega che dal naso gira attorno alla bocca
    L.piu(v, Palla((.0112, .0020, .2240), (.0114, .0092, .0120)), .006, FACCIA, due=True)
    L.meno(v, Palla((.0090, .0008, .2380), (.0046, .0062, .0095), giro(2, 24)), .002, SCURO, due=True)
    for fila, r, giu in (([(.022, .009, .216), (.036, .006, .202), (.050, -.006, .180), (.059, -.022, .152), (.062, -.036, .128)], .0036, -.0008), ([(.010, .036, .180), (.022, .033, .178), (.036, .024, .172)], .0030, -.0004),
                         ([(.012, .024, .196), (.026, .020, .194), (.040, .010, .184)], .0030, -.0004), ([(.0055, .080, .165), (.0065, .064, .172), (.0050, .050, .170)], .0032, -.0004)):
        q, _ = L.su(v, fila, giu); L.meno(v, Tubo(q, r * np.array([.5] + [1.0] * (len(q) - 2) + [.5]), n=4), .003, None, due=True)
    # labbro di sopra, orlato di scuro: sul canino si alza
    lab = np.array([(.000, -.0300, .2430), (.0150, -.0315, .2385), (.0300, -.0335, .2230), (.0425, -.0340, .1960), (.0525, -.0365, .1620), (.0600, -.0330, .1280), (.0635, -.0240, .1020)])
    L.piu(v, Tubo(lab, [.0070, .0080, .0092, .0094, .0085, .0075, .0055], n=5), .010, FACCIA, due=True)
    L.piu(v, Tubo(lab + V(.0004, -.0068, .0005), [.0040, .0044, .0048, .0048, .0046, .0042, .0034], n=5), .002, SCURO, due=True)
    L.meno(v, Tronco([(.060, -.004, -.12, .046), (.120, -.010, -.12, .048), (.180, -.012, -.12, .041), (.215, -.015, -.12, .031), (.234, -.021, -.12, .016)], 3.0), .004, INTERNO)     # palato
    # la guancia fra le due labbra: carne dentro, pelle fuori. Metà va con la testa e metà con la mandibola (gruppo «guancia»): a bocca spalancata si tende
    L.piu(v, Palla((.0415, -.0545, .1000), (.0038, .0235, .0320)), .003, INTERNO, 'guancia', due=True)
    L.piu(v, Palla((.0458, -.0510, .0985), (.0036, .0260, .0330)), .003, FACCIA, 'guancia', due=True)
    # l'orecchio: tondo e piccolo, girato in fuori
    c = V(.0905, .056, .026); n2 = unito(V(.74, .06, .67)); su = V(.16, .96, -.22); su = unito(su - n2 * (su @ n2)); R = np.stack([np.cross(su, n2), su, n2], 1)
    L.piu(v, Palla(c - n2 * .012, (.0155, .0205, .0160), R), .012, PELO, due=True)                                    # la radice, pelosa
    L.piu(v, Palla(c, (.0255, .0325, .0105), R), .006, FACCIA, due=True)
    L.meno(v, Palla(c + n2 * .0118, (.0172, .0235, .0110), R), .004, FACCIA, due=True)
    # la mandibola, col mento quadrato
    L.piu(m, Tronco([(.045, -.014, -.072, .040), (.085, -.034, -.088, .050), (.130, -.044, -.091, .049), (.170, -.047, -.089, .044), (.202, -.046, -.085, .038), (.224, -.043, -.077, .030), (.240, -.040, -.062, .015)], 2.6), 0, PELO if barba else FACCIA)
    L.piu(m, Palla((0, -.0580, .1960), (.0445, .0275, .0500)), .006, FACCIA)                                          # mento e labbro: pelle
    L.meno(m, Tronco([(.070, .02, -.060, .038), (.130, .02, -.066, .040), (.175, .02, -.064, .035), (.205, .02, -.061, .028), (.231, .02, -.054, .013)], 2.8), .004, INTERNO)
    lb = np.array([(.000, -.0400, .2410), (.0140, -.0412, .2365), (.0280, -.0440, .2190), (.0385, -.0480, .1880), (.0450, -.0480, .1500), (.0490, -.0400, .1100)])
    L.piu(m, Tubo(lb, [.0052, .0056, .0062, .0062, .0058, .0050], n=5), .003, SCURO, due=True)
    L.piu(m, Lama([(0, -.058, .080), (0, -.052, .125), (0, -.048, .170), (0, -.051, .206), (0, -.055, .223)], np.tile(V(0, 1, 0), (5, 1)), [.022, .0240, .0215, .0155, .006], [.012, .011, .009, .006, .003], .0), .003, INTERNO)
    return dict(occhio=(e, n, lungo, alto), orecchio=(c, n2, su))


def denti_scimmia(b, L, lunghi=1.0, rotto=None):
    """Canini da pugnale (quelli di sopra escono sempre dal labbro), incisivi a pala, molari. `rotto`: 1 o -1, il lato del canino spezzato."""
    def due(punti, raggi, osso, lati=5, piatto=1.0, su=(0, 0, 1)):
        for s in (1, -1):
            q = np.asarray(punti, float) * V(s, 1, 1); g = np.array(raggi, float)
            if rotto == s and osso == 'head' and raggi[0] > .0080:                                                     # spezzato a metà, di sbieco
                q = np.array([q[0], q[1], q[1] * .55 + q[2] * .45, q[1] * .50 + q[2] * .50 + V(s * .002, -.0040, -.0030)]); g = np.array([g[0], g[1], g[1] * .80, 0])
            b.pezzo(punta(L(q), g * L.k, lati, piatto, L.verso(V(*su))), ZANNE, osso)
    a = lunghi
    due([(.0350, -.012, .200), (.0395, -.038, .208), (.0408, -.038 - .024 * a, .206), (.0392, -.038 - .044 * a, .196)], [.0084, .0078, .0052, 0], 'head', 6)
    due([(.0235, -.060, .212), (.0255, -.040, .219), (.0258, -.040 + .014 * a, .218), (.0250, -.040 + .026 * a, .212)], [.0068, .0058, .0036, 0], 'jaw', 6)
    for x, z, g in ((.0066, .2310, -.0480), (.0194, .2255, -.0470)):
        due([(x, -.014, z - .004), (x, -.036, z), (x * 1.02, g, z - .001), (x * 1.02, g - .0030, z - .002)], [.0066, .0070, .0058, 0], 'head', 5, .55, (1, 0, 0))
    for x, z in ((.0052, .2240), (.0150, .2205)):
        due([(x, -.058, z - .003), (x, -.042, z + .001), (x, -.032, z + .002), (x, -.0295, z + .002)], [.0052, .0056, .0046, 0], 'jaw', 5, .55, (1, 0, 0))
    for x, z, g, r in ((.0345, .176, -.044, .0066), (.0355, .152, -.045, .0074), (.0360, .126, -.042, .0074)):
        due([(x, -.012, z), (x, -.034, z), (x, g, z)], [r, r * .95, .002], 'head', 5, .75)
    for x, z, g, r in ((.0280, .182, -.042, .0060), (.0300, .158, -.040, .0068), (.0310, .132, -.040, .0068)):
        due([(x, -.064, z), (x, -.052, z), (x, g, z)], [r, r * .95, .002], 'jaw', 5, .75)


def sacco(v, L):
    """Il sacco della gola dell'urlatrice: pende dalla mandibola a pera, due lobi in basso, e lo rigano pieghe a raggiera, dall'alto al fondo: davanti strette e di carne viva,
    sui lati larghe e dolci (vene e grinze di 3-4 mm la semplificazione le riduce a schegge, e la pelle pare intagliata)."""
    L.piu(v, Palla((0, -.112, .098), (.078, .062, .082), giro(0, 12)), .036, FACCIA, 'gola')
    L.piu(v, Palla((0, -.162, .092), (.088, .066, .076), giro(0, 16)), .030, FACCIA, 'gola')
    L.piu(v, Palla((.040, -.182, .090), (.050, .052, .062), giro(0, 16)), .022, FACCIA, 'gola', due=True)
    for gradi, r, fuori, k, che in ((0, .0050, -.0010, .006, INTERNO), (13, .0044, -.0010, .006, INTERNO), (27, .0050, -.0010, .006, INTERNO), (43, .0082, .0004, .009, None), (61, .0088, .0004, .010, None), (81, .0082, .0004, .010, None)):
        q = [(np.sin(np.radians(gradi * m)) * R, y, .095 + np.cos(np.radians(gradi * m)) * R) for y, m, R in ((-.086, .72, .095), (-.112, .88, .100), (-.150, 1.0, .100), (-.186, 1.0, .100), (-.218, .90, .070))]
        q, _ = L.su(v, q, fuori); L.meno(v, Tubo(q, np.array([.45, .95, 1.1, 1.05, .45]) * r, n=5), k, che, 'gola', due=gradi > 0)


def collare(pe, L, lunga=.135, larga=.040, alza=.78, tono=.04, arriccia=10, apre=15, cala=0.0):
    """Il collare: due corone di ciocche attorno alla maschera nuda, aperte a raggiera: vista di fronte, la faccia sta in mezzo al pelo. In fronte sono corte e tirate
    indietro, sulle guance lunghe e larghe; dove c'è l'orecchio si interrompe, così spunta. `cala`: quanto
    ricade, invece di stare a raggiera (0…1)."""
    prima = len(pe.lame)
    for fila, (z, r, k, a, gradi) in enumerate(((.086, .079, 1.0, 1.0, (-46, -33, -20, -7, 6, 23, 41, 55, 68, 82)), (.048, .086, 1.25, .74, (-52, -38, -24, -10, 4, 57, 74)))):
        for s in (1, -1):
            for g in gradi:
                t = np.radians(g + pe.caso.uniform(-3, 3)); c, q = np.cos(t), np.sin(t)
                m = np.interp(g, [-52, -26, 6, 23, 41, 56, 82], [.76, 1.10, 1.00, .54, .52, .84, .66]); su = np.interp(g, [-52, -28, 6, 42, 82], [.55, .92, .95, .70, .42])
                pe.cresce(L([(s * r * c, .012 + (r + .006) * q, z + .022 * max(q, 0))]), verso=L.verso(V(s * c * (.9 - .30 * cala), q * (.85 if q > 0 else .55) - .10 - .80 * cala, -.62 - .32 * max(q, 0) - .50 * max(-q, 0))),
                          misure=(lunga * k * m * L.k, larga * L.k * (.62 + .38 * m), alza * a * su), tono=tono + .05 * fila, arriccia=arriccia, apre=apre)
    for j in range(prima, len(pe.lame)):                                                                              # sulle guance una lama che risale pare un corno, una che torna in avanti un ragno: scendono sempre
        la, k, parte = pe.lame[j]; d = np.diff(la.p, axis=0); l = np.linalg.norm(d, axis=1, keepdims=True)
        if ((la.p[0] - L.o) @ L.R)[1] < .050 * L.k:
            d[:, 1] = np.minimum(d[:, 1], (.05 - .90 * cala) * np.hypot(d[:, 0], d[:, 2])); d[:, 2] = np.minimum(d[:, 2], -.12 * np.abs(d[:, 1]))
            p = np.concatenate([np.zeros((1, 3)), np.cumsum(unito(d) * l, 0)]); p = la.p[0] + p * min(1.0, .225 * L.k / abs(la.p[0, 0] + p[-1, 0])); n = Lama(p, la.n, la.l, la.h, la.cresta)      # nessuna sporge molto più delle altre: una sola, lunga e sottile, pareva una spina
            n.ciocca, n.piedi, n.verso, n.scarto, n.tono = la.ciocca, la.piedi, unito(np.gradient(p, axis=0)), la.scarto, la.tono; pe.lame[j] = (n, k, parte)


def tinge(pe, L, salta=(), regola=None):
    """Il tono del mantello dove le guide, che sfumano a macchie larghe, non hanno mira. Lungo tutto l'orlo della faccia nuda scende sotto zero (fin dove lo lascia `b.tono_min`):
    di qua e di là c'è solo il colore della criniera, che nemmeno il rumore dello shader (0,25) macchia, e il confine, che è una spezzata di triangoli, non si vede. `salta`:
    (centro, raggio) dove l'orlo non conta (le orecchie). `regola(punti, toni)`: il resto. E nella criniera nessuna ciocca è più chiara delle altre: una sola, bionda, pareva un corno."""
    v, campo = pe.v, pe.campo; P, T = superficie(v, .008); _, c = v.in_punti(P, margine=.004, chi=True)
    nuda = np.array([q.parte == FACCIA and q.gruppo in ('testa', 'guancia') for q in v.voci] + [False])[c]; pelo = np.array([q.parte in (PELO, None) for q in v.voci] + [True])[c]
    s = np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]); orlo = P[s[nuda[s[:, 0]] & pelo[s[:, 1]]]].mean(1)
    for q, r in salta:
        orlo = orlo[np.linalg.norm(np.abs(orlo) - np.abs(q), axis=1) > r]

    def nuovo(p):
        d, m = campo(p); p = np.asarray(p, float); m = m.copy(); t = m[:, 4] if regola is None else regola(p, m[:, 4])
        lontano = np.concatenate([np.sqrt(((q[:, None] - orlo[None]) ** 2).sum(2).min(1)) for q in np.array_split(p, len(p) // 2000 + 1)]) / L.k
        s = liscio(.005, .021, lontano); m[:, 4] = np.where(t > 0, t * s, t) - .25 * (1 - s); return d, m
    pe.campo = nuovo
    for la, _, _ in pe.lame:
        la.scarto = min(la.scarto, float(np.interp(nuovo(la.piedi)[1][:, 4].mean() if la.tono is None else la.tono, [.08, .30], [0, .12])))


def pennello(pe, via, larga, tono=.02):
    """Il pennello in punta alla coda: ciocche disegnate che continuano la coda oltre l'osso (quelle che crescono da sole, finita la coda, si accorciano e
    si sbriciolano). `via`: la strada della ciocca di mezzo, da dentro la coda fino in punta: è tonda e piena, sennò chi ha davanti la bestia ci vede dentro e la coda finisce a bocca
    di serpente. Le altre nascono sotto la pelle, le girano attorno a spirale e si staccano una dopo l'altra: in cima resta una punta sola."""
    p = np.array(via, float); x = np.linspace(0, 1, len(p)); strada = lambda s: np.stack([np.prod([(s - y) / (q - y) for y in x if y != q], 0) for q in x], 1) @ p
    lato = unito(np.cross(p[-1] - p[0], V(0, 1, 0))); s = np.linspace(0, 1, 6); pieno = larga * .54
    pe.posa(strada(s), unito(np.cross(lato, p[-1] - p[0])), pieno, pieno * .94, tono, cresta=0)
    for i in range(8):
        u = .068 * i + .44 * s; a = np.radians(40 + 137.5 * i); q = strada(u); f = np.cross(lato, unito(np.gradient(q, axis=0))) * np.cos(a) + lato * np.sin(a)
        r = pieno * np.interp(u, s, [.62, 1, .92, .66, .36, .06]) * (.30 + .66 * liscio(0, .40, s)) + larga * .36 * s ** 2; w = larga * (.60 - .032 * i)
        pe.posa(q + f * r[:, None], f[2], w, w * .42, tono, cresta=.42)


def sfoltisci(pe, o, brutte=()):
    """Via le ciocche che da vicino sono difetti. Quelle che non si staccano dalla pelle: corte e distese sono verruche, e la semplificazione ne fa schegge; attorno a polsi e
    caviglie devono staccarsi di più, sul dorso di mani e piedi (lì il pelo è raso, e lo dipinge lo shader) non ne resta nessuna, e nemmeno di quelle che toccano terra. Quelle
    che le altre coprono quasi per intero: ne spuntava un moncone. E le `brutte`, scelte guardando le foto, dette col punto della radice. Si tolgono per ultime: così il resto
    del pelo nasce come se ci fossero."""
    p = np.array([la.p for la, _, _ in pe.lame]); m, n = p.shape[:2]; su = pe.v.in_punti(p.reshape(-1, 3), margine=.06).reshape(m, n).max(1); _, y, z = p[:, 0].T
    f, d = o['paw_fL'], o['paw_bL']; h = o['hips'][1] / .44; dorso = ((y < f[1] * 1.08) & (z > f[2])) | ((y < d[1] * 1.15) & (z > d[2] + .012 * h) & (z < 0))
    via = dorso | (su < np.interp(y, [.17 * h, .21 * h], [.012, .0095 * h])) | (p[:, :, 1].min(1) < .010 * h)
    for r in brutte:
        c = np.linalg.norm(p[:, 0] - r, axis=1) < .004; assert c.any(), 'nessuna ciocca nasce più in %s: il pelo è cambiato, si riguardano le foto' % (r,); via |= c
    pe.lame = [la for la, q in zip(pe.lame, via) if not q]; s, sei = np.linspace(0, 1, 61), np.linspace(0, 1, n)
    riga = [np.stack([np.interp(s, sei, la.p[:, k]) for k in range(3)], 1) for la, _, _ in pe.lame]; lu = np.array([np.linalg.norm(np.diff(q, axis=0), axis=1).sum() for q in riga]); resta = set(range(len(riga)))
    for i in np.argsort(lu, kind='stable'):                                                                              # dalla più corta: chi se ne va non copre più le altre
        q = riga[i]; sotto = pe.v.in_punti(q, margine=.05) < 0
        for la in (pe.lame[k][0] for k in sorted(resta - {i})):
            if (la.mn < q.max(0)).all() and (la.mx > q.min(0)).all():
                sotto |= la.dista(*q.T.astype(np.float32)) < 0
        if (~sotto).mean() * lu[i] < .020 * h:
            resta.discard(i)
    pe.lame = [pe.lame[k] for k in sorted(resta)]


# ------------------------------------------------------------------ i pesi delle ossa
def pesi_scimmia(b, P, T, gruppo, giri=20):
    """Come `pesi_quadrupede`, ma davanti e dietro li dice il gruppo (braccio, mano / coscia, stinco, piede) e non la z, le sfumature sono strette (il tronco è corto) e la
    coda sale: il giunto a metà guarda in su."""
    o = b.o; nomi = [n for n in o if n != 'jaw'] + ['jaw']; W = {n: np.zeros(len(P)) for n in nomi}; g = np.asarray(gruppo); L = b.testa; h = o['hips'][1] / .44
    a1 = _oltre(P, o['spine'], o['hips'], o['chest'], .12 * h); a2 = _oltre(P, o['chest'], o['spine'], o['neck'], .09 * h)
    a3 = _oltre(P, o['neck'], o['chest'], o['head'], .075 * h) * liscio(o['neck'][1] - .15 * h, o['neck'][1] - .01, P[:, 1]); a4 = _oltre(P, o['head'], o['neck'], L((0, 0, .35)), .055 * h)
    te = g == 'testa'; a4 = np.where(te, np.maximum(a4, .35), a4)
    tr = {'hips': 1 - a1, 'spine': a1 * (1 - a2), 'chest': a1 * a2 * (1 - a3), 'neck': a1 * a2 * a3 * (1 - a4), 'head': a1 * a2 * a3 * a4}
    tr['head'] = np.where(te, np.maximum(tr['head'], a4), tr['head'])
    sul = np.zeros(len(P)); per = {}
    for lato, s in (('L', 'S'), ('R', 'D')):
        for z, alto, basso in (('f', 'spalla', ('braccio', 'mano')), ('b', 'coscia', ('stinco', 'piede'))):
            su, me, gi = o['leg_%s%s_up' % (z, lato)], o['leg_%s%s_low' % (z, lato)], o['paw_%s%s' % (z, lato)]
            m = np.where(np.isin(g, [q + s for q in basso]), 1.0, 0.0); asse = unito(me - su); q = (P - su) @ asse
            m = np.where(g == alto + s, .15 + .85 * liscio(-.06 * h, .09 * h, q), m)
            terra = V(gi[0], .04 * h, gi[2] + (.07 if z == 'f' else .10) * h)
            e1 = _oltre(P, me, su, gi, .045 * h); e2 = _oltre(P, gi, me, terra, .030 * h)
            for n, w in (('leg_%s%s_up' % (z, lato), 1 - e1), ('leg_%s%s_low' % (z, lato), e1 * (1 - e2)), ('paw_%s%s' % (z, lato), e1 * e2)):
                per[n] = m * w
            sul = np.maximum(sul, m)
    go = g == 'gola'; q = (P - L.o) @ L.R / L.k; me = np.where(go, .80 * liscio(.01, .10, q[:, 2]) * liscio(-.235, -.095, q[:, 1]), 0)      # il sacco della gola segue la mandibola, meno in fondo
    me = np.where(g == 'guancia', .85 * liscio(-.028, -.072, q[:, 1]), me)
    co = g == 'coda'; c1 = _oltre(P, o['tail1'], o['hips'], o['tail2'], .05 * h); c2 = _oltre(P, o['tail2'], o['tail1'], o['tail2'] + V(0, .20, .10), .10 * h)
    for n in tr:
        W[n] = tr[n] * (1 - sul) * ~co
    for n, w in per.items():
        W[n] = w * ~co
    seco = np.where(go, (1 - me) * .85 * liscio(-.03, .08, q[:, 2]), 0)                                                  # il resto del sacco va con la testa, sennò quando la bestia si torce resta indietro
    for n in W:
        W[n] = W[n] * (1 - me - seco)
    W['jaw'] = me; W['head'] = W['head'] + seco
    W['hips'] = np.where(co, 1 - c1, W['hips']); W['tail1'] = np.where(co, c1 * (1 - c2), 0); W['tail2'] = np.where(co, c1 * c2, 0)
    M = np.stack([W[n] for n in nomi], 1); M /= np.maximum(M.sum(1, keepdims=True), 1e-9)
    return spiana(M, T, giri, .6), nomi


# ------------------------------------------------------------------ il pelo
#         dove                 verso               lunga larga alza  passo tono
GUIDE_SCIMMIA = [
    ((.000, 1.000, .130), (.00, -.40, -.92), .175, .045, .40, .066, .10),     # gobba: la criniera
    ((.000, .930, .010), (.00, -.62, -.78), .180, .047, .32, .071, .08),
    ((.000, .800, -.070), (.00, -.70, -.71), .154, .047, .20, .080, .16),     # dorso
    ((.000, .675, -.160), (.00, -.70, -.71), .133, .041, .14, .075, .24),
    ((.000, .530, -.275), (.00, -.75, -.66), .117, .040, .14, .074, .30),     # groppa
    ((.095, .960, .130), (.42, -.55, -.72), .175, .047, .32, .069, .12),      # gobba, di lato
    ((.150, .890, .140), (.40, -.85, -.35), .180, .049, .22, .071, .20),      # ricade sulla spalla
    ((.190, .840, .240), (.30, -.94, .05), .148, .044, .18, .066, .28),       # spalla, davanti
    ((.120, .850, .030), (.25, -.78, -.57), .164, .048, .15, .075, .28),      # dorso, di lato
    ((.140, .720, .030), (.10, -.82, -.56), .148, .047, .11, .082, .42),      # costato
    ((.115, .600, -.070), (.08, -.80, -.60), .133, .043, .19, .078, .48),     # fianco
    ((.110, .480, -.230), (.06, -.85, -.52), .119, .040, .19, .076, .44),     # anca
    ((.000, .800, .310), (.00, -1.0, -.10), .133, .041, .22, .063, .72),      # gola e petto, in alto
    ((.045, .690, .255), (.05, -1.0, -.12), .138, .043, .20, .072, .88),      # petto
    ((.000, .580, .150), (.00, -.85, -.52), .125, .042, .20, .084, .95),      # ventre
    ((.045, .470, .000), (.05, -.75, -.66), .112, .042, .20, .086, .92),
    ((.205, .740, .215), (.12, -.99, -.05), .143, .043, .18, .060, .34),      # braccio, di fuori
    ((.190, .640, .225), (.10, -.99, -.05), .122, .038, .16, .057, .40),
    ((.180, .620, .165), (.08, -.92, -.38), .156, .041, .38, .056, .26),      # tricipite: frangia
    ((.128, .640, .225), (-.05, -1.0, .00), .095, .035, .10, .082, .56),      # braccio, di dentro
    ((.180, .530, .275), (.05, -1.0, .05), .085, .032, .12, .066, .44),       # bicipite
    ((.180, .480, .185), (.05, -.86, -.50), .150, .039, .46, .052, .24),      # gomito
    ((.208, .380, .250), (.28, -.94, -.20), .111, .034, .26, .053, .36),      # avambraccio, di fuori
    ((.172, .340, .215), (.10, -.82, -.56), .156, .039, .48, .052, .22),      # avambraccio, dietro: frangia lunga
    ((.170, .340, .315), (.05, -1.0, .10), .070, .030, .10, .072, .50),       # avambraccio, davanti
    ((.160, .210, .260), (.05, -.90, -.42), .108, .034, .38, .049, .40),      # polso, dietro
    ((.158, .150, .345), (.05, -1.0, .35), .066, .027, .16, .056, .44),       # polso, davanti
    ((.158, .060, .400), (.00, -.40, 1.0), .000, .020, .00, .050, .46),       # mano: niente ciocche
    ((.205, .420, -.120), (.10, -.95, -.20), .133, .041, .19, .074, .42),     # coscia
    ((.190, .345, -.030), (.08, -.96, -.25), .106, .035, .19, .066, .46),     # sopra il ginocchio
    ((.095, .380, -.080), (-.06, -.95, -.30), .106, .042, .19, .095, .62),    # coscia, di dentro
    ((.145, .290, .035), (.00, -1.0, -.10), .092, .032, .18, .046, .46),      # ginocchio
    ((.130, .330, -.270), (.05, -.92, -.40), .134, .042, .36, .066, .34),     # dietro della coscia
    ((.172, .225, -.080), (.10, -.90, -.42), .106, .032, .26, .051, .40),     # stinco
    ((.115, .225, -.090), (-.10, -.90, -.42), .100, .034, .20, .064, .46),    # stinco, di dentro
    ((.140, .170, -.215), (.02, -.92, -.38), .111, .031, .40, .047, .28),     # polpaccio: una frangia fino al tallone
    ((.140, .125, -.150), (.06, -.94, -.30), .076, .029, .24, .062, .44),     # collo del piede
    ((.132, .075, -.265), (.00, -1.0, -.10), .053, .026, .20, .060, .42),     # tallone
    ((.140, .045, -.110), (.00, -.40, 1.0), .000, .020, .00, .050, .46),      # piede: niente ciocche
    ((.000, .540, -.340), (.05, .35, -.94), .092, .030, .26, .055, .26),      # coda, in basso
    ((.020, .600, -.500), (.15, .50, -.86), .092, .028, .28, .052, .30),
    ((.020, .760, -.630), (.15, .95, -.28), .092, .029, .28, .052, .26),      # coda, che sale
    ((.020, .930, -.655), (.15, .98, .10), .094, .029, .30, .049, .16),
    ((.020, 1.070, -.600), (.15, .70, .70), .106, .031, .30, .050, .06),      # verso la punta
]
#         le stesse, per la testa: nel suo spazio (muso verso +z, origine sull'osso)
GUIDE_TESTA_SCIMMIA = [
    ((.000, .010, .215), (.00, .35, -1.0), .000, .020, .00, .100, .46),       # naso
    ((.000, .045, .165), (.00, .60, -.80), .000, .020, .00, .100, .52),       # attacco del naso
    ((.040, -.015, .195), (.50, .10, -.85), .000, .020, .00, .100, .50),      # muso, di fianco
    ((.000, -.030, .240), (.00, -1.0, .10), .000, .020, .00, .100, .40),      # labbro
    ((.031, .046, .150), (.40, .10, -.90), .000, .020, .00, .100, .62),       # occhi: pelle più chiara
    ((.030, .080, .150), (.20, .60, -.80), .000, .020, .00, .100, .34),       # arcata
    ((.052, .010, .140), (.70, .00, -.70), .000, .020, .00, .100, .50),       # zigomo
    ((.066, .020, .110), (.80, .00, -.60), .000, .020, .00, .100, .12),       # orlo della maschera
    ((.068, -.012, .098), (.80, -.10, -.60), .000, .020, .00, .040, .06),
    ((.056, -.040, .100), (.70, -.45, -.55), .000, .020, .00, .040, .06),
    ((.092, .056, .032), (.60, .50, -.60), .000, .020, .00, .040, .40),       # orecchio
    ((.000, .100, .120), (.00, .42, -.91), .062, .025, .30, .029, .10),       # sopra l'arcata
    ((.040, .100, .105), (.30, .45, -.84), .066, .025, .30, .030, .10),
    ((.000, .128, .050), (.00, .20, -.98), .092, .030, .38, .036, .14),       # cranio
    ((.070, .080, .080), (.62, .38, -.70), .080, .026, .38, .029, .18),       # tempia
    ((.082, .035, .078), (.80, .02, -.60), .080, .028, .40, .036, .10),       # guancia, sotto il collare (che fa `collare`)
    ((.082, -.010, .070), (.78, -.30, -.55), .090, .029, .40, .036, .08),
    ((.070, -.046, .070), (.58, -.72, -.40), .100, .030, .38, .036, .08),
    ((.030, -.060, .060), (.25, -.95, -.20), .115, .032, .34, .038, .40),     # sotto la guancia
    ((.000, -.050, .040), (.00, -1.0, -.10), .110, .032, .28, .042, .70),     # gola
    ((.080, .050, -.020), (.62, .05, -.78), .130, .037, .36, .046, .10),      # dietro le orecchie
    ((.000, .100, -.040), (.00, .10, -1.0), .132, .038, .38, .050, .10),      # nuca
]
GUIDE_BOCCA_SCIMMIA = [
    ((.000, -.050, .230), (.00, -.60, -.80), .000, .020, .00, .100, .44),     # labbro di sotto
    ((.042, -.046, .160), (.30, -.50, -.80), .000, .020, .00, .060, .34),     # sotto il labbro e all'angolo della bocca pelo corto: le ciocche lì colavano come cera
    ((.050, -.040, .105), (.50, -.30, -.80), .000, .020, .00, .060, .06),
    ((.040, -.030, .055), (.50, -.30, -.80), .000, .020, .00, .060, .06),
    ((.000, -.088, .186), (.00, -.80, -.60), .086, .025, .32, .021, .16),     # la barba, solo lungo l'orlo di sotto
    ((.030, -.086, .160), (.24, -.78, -.58), .096, .026, .34, .022, .12),
    ((.042, -.082, .115), (.42, -.72, -.55), .092, .027, .30, .024, .06),
    ((.000, -.092, .110), (.00, -.80, -.60), .080, .028, .26, .032, .30),
]


CONCORDI = 85, 70, 55, 42, 30, 20      # gradi: dove la normale di un punto guarda dall'altra parte di una sua faccia, lo spigolo si apre un poco alla volta finché vanno d'accordo


def scimmia(b):
    v, o = b.corpo, b.o; b.triangoli = 29000; b.passo = .0036; b.pesi = pesi_scimmia; b.concordi = CONCORDI
    d = Locale(giro(0, -45), o['hips'])                                                                               # lo spazio del tronco: z lungo la spina, y verso la schiena
    d.piu(v, Tronco([(-.110, .030, -.050, .040), (-.080, .070, -.080, .084), (-.020, .098, -.100, .112), (.080, .120, -.106, .115), (.180, .146, -.116, .118), (.290, .172, -.134, .131), (.400, .198, -.150, .148),
                     (.500, .216, -.154, .156), (.580, .206, -.140, .144), (.650, .168, -.112, .118), (.710, .115, -.080, .080), (.745, .062, -.045, .038)], 2.1), 0, PELO, 'busto')
    braccio(v, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'])
    gamba(v, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'])
    v.piu(Tubo([(0, .850, .150), (0, .905, .240), (0, .950, .325)], [.118, .104, .086], n=5), .055, PELO, 'collo')
    artigli(b, mano(v, o['paw_fL'], (.158, .053, .370), 1.10), 'paw_f', .026, .0068)
    artigli(b, piede_scimmia(v, o['paw_bL'], (.136, .032, -.104)), 'paw_b', .020, .0060)
    v.piu(Tubo([(0, .475, -.225), (0, .512, -.330), (0, .585, -.480), (0, .720, -.612), (0, .900, -.656), (0, 1.040, -.622), (0, 1.130, -.535), (0, 1.165, -.435)], [.036, .028, .023, .021, .021, .022, .019, .008], n=5), .030, PELO, 'coda')
    L = Locale(giro(0, 5), o['head'], 1.10, [(-.06, -.06, 1.0, 1.0), (.095, .095, 1.0, 1.0), (.165, .160, 1.05, 1.03), (.250, .229, 1.12, 1.08)]); t = testa_scimmia(v, b.bocca, L); occhi(b, L, t, .0158); denti_scimmia(b, L, .92)
    b.testa, b.cerniera, b.triangoli_bocca = L, L((0, -.014, .045)), 1800
    b.guide = GUIDE_SCIMMIA + guide_in(L, GUIDE_TESTA_SCIMMIA); b.guide_bocca = guide_in(L, GUIDE_BOCCA_SCIMMIA)
    b.vietate += [(L((.031, .046, .150)), .040 * L.k), (L(t['orecchio'][0]), .030 * L.k)]
    b.cura += [(L((0, .000, .225)), .034 * L.k, 4.0), (L((.009, .001, .237)), .015 * L.k, 160.0), (L((.031, .046, .155)), .036 * L.k, 3.0), (V(.150, .045, .400), .080, 2.0), (L(t['orecchio'][0]), .040 * L.k, 1.2)]

    def ciocche(pe):
        collare(pe, L, cala=.22)
        pennello(pe, [(0, 1.118, -.556), (0, 1.170, -.470), (0, 1.186, -.385), (0, 1.160, -.295)], .038)
        sfoltisci(pe, o, [V(-.090, .517, -.049)])                                                             # nell'inguine una nasceva contropelo
    b.ciocche = ciocche


def urlatrice(b):
    """L'urlatrice: vecchia, grossa davanti, la gobba più alta della testa, il muso largo e la gola gonfia come un sacco. Criniera arruffata, un canino spezzato, un
    orecchio strappato, le artigliate sul muso."""
    v, o = b.corpo, b.o; b.triangoli = 29300; b.passo = .0038; b.seme = 13; b.vento = .34; b.pesi = pesi_scimmia; b.tono_min = -.25; b.concordi = CONCORDI
    d = Locale(giro(0, -47), o['hips'])
    d.piu(v, Tronco([(-.125, .034, -.056, .048), (-.090, .082, -.092, .098), (-.020, .115, -.128, .138), (.090, .146, -.162, .156), (.210, .182, -.188, .172), (.340, .226, -.200, .186), (.470, .272, -.198, .198),
                     (.585, .300, -.186, .204), (.680, .286, -.166, .188), (.760, .226, -.132, .152), (.830, .146, -.092, .100), (.870, .074, -.050, .046)], 2.1), 0, PELO, 'busto')
    braccio(v, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'], 1.20, 1.10)
    gamba(v, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'], 1.15, 1.08)
    v.piu(Tubo([(0, .990, .170), (0, 1.050, .270), (0, 1.095, .365)], [.150, .130, .106], n=5), .065, PELO, 'collo')
    artigli(b, [(p + V(0, .006, 0), V(d[0], -.25 * d[2], d[2])) for p, d in mano(v, o['paw_fL'], (.185, .064, .412), 1.36)], 'paw_f', .046, .0094)      # lunghi: escono quasi in piano, sennò le punte vanno sotto terra e la bestia sta sollevata
    artigli(b, piede_scimmia(v, o['paw_bL'], (.159, .038, -.112), 1.20), 'paw_b', .025, .0074)
    v.piu(Tubo([(0, .535, -.255), (0, .575, -.370), (0, .665, -.540), (0, .820, -.688), (0, 1.015, -.735), (0, 1.160, -.700), (.020, 1.235, -.610), (.050, 1.235, -.520)], [.044, .034, .028, .025, .024, .024, .020, .008], n=5), .034, PELO, 'coda')
    L = Locale(giro(0, 7), o['head'], 1.20, [(-.06, -.06, 1.0, 1.0), (.09, .09, 1.04, 1.04), (.165, .163, 1.13, 1.08), (.250, .243, 1.28, 1.16)]); t = testa_scimmia(v, b.bocca, L, False); occhi(b, L, t, .0165); denti_scimmia(b, L, 1.30, rotto=-1)
    L.piu(v, Tubo([(0, .108, .098), (0, .124, .050), (0, .118, -.010), (0, .096, -.060)], [.014, .019, .019, .014], n=5), .034)                            # la cresta d'osso sul cranio
    L.piu(v, Palla((.060, -.040, .070), (.032, .050, .052)), .030, due=True)                                          # guance che cascano
    sacco(v, L)
    L.meno(v, Tronco([(.050, -.036, -.068, .035), (.130, -.038, -.074, .039), (.190, -.038, -.071, .034), (.226, -.038, -.062, .018)], 2.8), .004, INTERNO, 'gola')      # sopra il sacco, dentro la bocca, è carne (mai fino al palato: verrebbe giù con la mandibola)
    # i conti vecchi
    c, n2, su = t['orecchio']; L.meno(v, Palla(c * V(-1, 1, 1) + V(-.004, .030, .012), (.030, .016, .030), giro(2, 28)), .003, FACCIA)
    conti = [[(.052, .094, .130), (.045, .076, .154), (.044, .064, .161)], [(.053, .020, .150), (.051, .008, .166), (.047, -.003, .182)],     # la prima salta l'occhio e riprende sotto
             [(.068, .080, .110), (.062, .050, .132), (.066, .018, .124), (.064, -.002, .140)], [(-.020, .098, .140), (-.012, .070, .166), (-.003, .040, .176)]]
    graffi(v, L, conti, .0040, .0010)                                                                                 # solchi nella pelle; il rosso sta nel tono (`tinte`): una parte a sé, così sottile, nella rete si spezzava in scaglie
    file = [curva(np.array(f, float), n=6) for f in conti]; segni = np.concatenate([L(L.su(v, q)[0]) for q in file]); grossi = np.concatenate([np.maximum(np.sin(np.linspace(.30, np.pi - .20, len(q))), .40) for q in file])
    b.testa, b.cerniera, b.triangoli_bocca = L, L((0, -.014, .045)), 1900
    b.vietate += [(L((.031, .046, .150)), .040 * L.k), (L(c), .034 * L.k)]
    b.cura += [(L((0, .000, .225)), .034 * L.k, 4.0), (L((.009, .001, .237)), .015 * L.k, 160.0), (L((.031, .046, .155)), .036 * L.k, 3.0), (V(.176, .055, .450), .100, 2.0), (L(c), .040 * L.k, 1.2), (L((0, -.150, .130)), .120 * L.k, 4.0), (L((.066, -.150, .085)), .085 * L.k, 4.0)]
    b.cura += [(p, .013 * L.k, 500.0) for p in segni[::2]]                                                              # (fitta: il rosso lo portano i punti in fondo al solco)
    g = []; sue = {n: p for n, p in b.ossa_di('scimmia').items() if n != 'jaw'}                                     # la mandibola c'è solo nel file già montato: contandola il pelo cambierebbe da una passata all'altra
    for dove, verso, lunga, larga, alza, passo, tono in trasporta(GUIDE_SCIMMIA, sue, o, 1.16):             # la criniera: più lunga, più ritta, più rada; e tutto il pelo più lungo e a ciocche più grosse
        m = float(liscio(.62, .92, dove[1]) * liscio(.36, .20, dove[2])) * (tono < .35)
        g.append((dove, verso, lunga * (1.10 + .35 * m), larga * (1.08 + .14 * m), alza * (1 + .40 * m), passo * (1.14 + .08 * m), .06 if tono > .68 else tono * (1 - .7 * m)))      # petto e ventre come la criniera: di là (tono 1) si arriva solo passando dal colore del corpo
    g.append(((.034, 1.236, -.585), (.25, -.05, .97), .125, .036, .20, .066, .04))                                  # la coda che si china
    te = [(*q[:6], q[6] * .15 if q[2] or q[6] < .30 else q[6]) for q in GUIDE_TESTA_SCIMMIA]                # sulla testa solo criniera: lo shader muove il tono di 0,2, e fra maschera e collare veniva una toppa del colore del corpo
    b.guide = g + guide_in(L, te) + guide_in(L, GUIDE_GOLA)

    def ciocche(pe):
        z = np.linspace(.32, -.16, 9); x = np.where(np.arange(9) % 2, .034, -.034)                                    # il pelo ritto, dalla nuca a metà schiena
        pe.cresce(np.stack([x, np.full(9, 1.25), z], 1), verso=(0, .10, -1), lunga=np.interp(z, [-.16, .06, .24, .34], [.80, 1.1, 1.0, .65]), alza=np.interp(z, [-.16, .10, .34], [.70, .95, .62]), misure=(.230, .062, .46), apre=15, tono=.02, arriccia=12)
        pennello(pe, [(.014, 1.228, -.636), (.036, 1.254, -.540), (.062, 1.226, -.440), (.082, 1.150, -.365)], .052)
        collare(pe, L, .165, .046, .62, .02, 11, 15, .62)
        tinge(pe, L, [(L(c), .042 * L.k)], tinte)
        sfoltisci(pe, o, [V(-.172, .920, .321)])                                                              # sulla spalla destra una correva di traverso a filo della pelle, e l'orlo veniva a denti

    def tinte(p, t):
        y, z = p[:, 1], p[:, 2]; collo = liscio(.70, .92, y) * liscio(.09, .03, ((p - L.o) @ L.R)[:, 2] / L.k); t = t * (1 - .75 * collo * liscio(.66, .46, t))      # collo e spalle (il muso no): dal rosso della criniera a quello del petto il tono passa per il colore del corpo, e in mezzo al collo restavano ciocche bionde
        t = t + (np.interp(y, [.58, .70, .95, 1.10], [.42, .32, .14, .03]) - t) * liscio(-.38, -.46, z) * (y > .5)      # la coda arrossa a poco a poco, non da una ciocca all'altra
        k = np.nonzero(np.linalg.norm(p - segni.mean(0), axis=1) < .20)[0]
        if len(k):                                                                                            # i conti vecchi: rossi sulla pelle scura, più larghi in mezzo e senza un orlo
            d = (np.linalg.norm(p[k, None] - segni[None], axis=2) / grossi).min(1) / L.k; t = t.copy(); t[k] += (.92 - t[k]) * liscio(.0090, .0035, d)
        return t
    b.ciocche = ciocche


GUIDE_GOLA = [                                                                                                        # dell'urlatrice. Il sacco: niente pelo, il tono lo fa più acceso in mezzo
    ((.000, -.150, .185), (.00, -1.0, .10), .000, .020, .00, .100, .95),
    ((.045, -.140, .165), (.10, -1.0, .10), .000, .020, .00, .100, .86),
    ((.000, -.205, .110), (.00, -.60, -.80), .000, .020, .00, .100, .74),
    ((.078, -.130, .110), (.30, -1.0, .00), .000, .020, .00, .100, .40),
    ((.000, -.095, .200), (.00, -1.0, .10), .000, .020, .00, .100, .60),
    ((.030, -.072, .160), (.00, -.60, -.80), .000, .020, .00, .060, .46),     # la mandibola, nuda e scura
    ((.046, -.058, .104), (.00, -.60, -.80), .000, .020, .00, .060, .46),
    ((.034, -.080, .100), (.00, -.60, -.80), .000, .020, .00, .060, .46),
    ((.000, .084, .140), (.00, .60, -.80), .000, .020, .00, .029, .00),       # sull'arcata la criniera arriva fino alla pelle
    ((.040, .092, .130), (.30, .55, -.80), .000, .020, .00, .029, .00),
    ((.094, -.048, .082), (.75, -.45, -.50), .100, .032, .36, .036, .00),     # le guance che cascano
    ((.084, -.080, .066), (.60, -.70, -.40), .110, .033, .34, .038, .00),
    ((.080, -.086, .094), (.60, -.70, -.40), .000, .020, .00, .038, -.40),
    ((.077, -.010, .122), (.80, -.05, -.60), .000, .020, .00, .036, -.40),     # l'orlo fra la guancia e la pelle: tutto criniera, che sfuma sul muso (sotto zero: tira giù anche il tono delle vicine, e lo zero lo fa belve.py)
    ((.079, -.044, .124), (.75, -.30, -.60), .000, .020, .00, .036, -.40),
    ((.066, -.062, .128), (.70, -.45, -.55), .000, .020, .00, .036, -.40),
    ((.074, -.084, .114), (.60, -.65, -.45), .000, .020, .00, .036, -.40),
]


SPECIE = {'scimmia': scimmia, 'scimmia_urlatrice': urlatrice}
