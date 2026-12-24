"""I canidi snelli, scolpiti come il lupo: lo sciacallo e la volpe. Gli attrezzi e le istruzioni stanno in belve.py, che raccoglie da sé il dizionario SPECIE in
fondo.

    python3 tools/effetti/belve.py --solo sciacallo       # come ogni altra specie (belve.py, in testa)

Lo sciacallo è pelle e ossa: pelo raso (ciocche solo sul collo, sul dorso e in coda), costole e anche che si contano, zampe asciutte coi tendini, due
orecchie grandi quasi come il muso, una mantellina scura e una cresta rada dalla nuca alle reni. La volpe è nata sulle sue ossa (`Glb.nuova_specie`), ma è
tutta pelo e luce: la indossano la volpe dei lumi e quella di luna.
"""
import numpy as np

from belve import (ARTIGLI, CRISTALLO, GUIDE_LUPO, GUIDE_TESTA_CANIDE, PELO, Locale, artigli, busto, guide_in, ossa_orecchie, piede, punta, specchio_rete, testa_di_canide, trasporta)
from belve_rete import V, Lama, Palla, Tronco, Tubo, appoggia, curva, giro, liscio, unito


# ------------------------------------------------------------------ zampe asciutte: si leggono muscoli, tendini, ossa
def davanti_fina(b, s, g, p, d, k=1.0):
    """La zampa davanti di chi corre: scapola con la sua spina, tricipite a cuneo, due fasci nell'avambraccio col solco in mezzo, il cuscinetto dietro il polso, lo sperone."""
    v = b.corpo; s, g, p, d = V(*s), V(*g), V(*p), V(*d); m = g * .5 + p * .5; u = lambda q: g * (1 - q) + p * q
    v.piu(Palla(s + V(-.014, .055, -.040) * k, V(.036, .128, .064) * k, giro(0, 24)), .034 * k, PELO, 'spallaS', due=True)
    q, _ = appoggia(v, [s + V(.040, .128, -.080) * k, s + V(.050, .062, -.040) * k, s + V(.050, -.004, .006) * k], -.0050 * k)
    v.piu(Tubo(q, np.array([.0085, .0125, .0125]) * k), .016 * k, PELO, 'spallaS', due=True)                                                                                             # spina della scapola
    v.piu(Palla(s + V(.008, -.045, .044) * k, V(.040, .064, .050) * k, giro(0, -20)), .034 * k, PELO, 'spallaS', due=True)                                                              # punta della spalla
    v.piu(Palla(s * .46 + g * .54 + V(.008, .034, -.046) * k, V(.036, .122, .056) * k, giro(0, 15)), .024 * k, PELO, 'spallaS', due=True)                                               # tricipite
    v.piu(Tubo([s + V(.006, -.07, .02) * k, g + V(.002, .04, -.002) * k, g + V(0, -.04, .004) * k], np.array([.045, .038, .033]) * k), .024 * k, PELO, 'gambaS', due=True)
    v.piu(Palla(g + V(.000, .020, -.043) * k, V(.015, .032, .017) * k, giro(0, -14)), .015 * k, PELO, 'gambaS', due=True)                                                               # gomito
    v.piu(Tubo([g + V(.007, .000, .014) * k, u(.24) + V(.009, 0, .018) * k, u(.56) + V(.003, 0, .010) * k, u(.86) + V(0, 0, .004) * k, p], np.array([.032, .032, .0235, .0190, .0210]) * k, n=8), .016 * k, PELO, 'gambaS', due=True)
    v.piu(Tubo([g + V(-.001, .004, -.020) * k, u(.26) + V(-.002, 0, -.013) * k, u(.60) + V(-.001, 0, -.012) * k, u(.92) + V(0, 0, -.016) * k], np.array([.027, .025, .0165, .0115]) * k, n=8), .010 * k, PELO, 'gambaS', due=True)
    v.piu(Palla(p + V(0, .006, .007) * k, V(.0265, .031, .026) * k), .012 * k, PELO, 'piedeS', due=True)                                                                                # polso
    v.piu(Palla(p + V(.001, -.008, -.025) * k, V(.012, .014, .011) * k), .008 * k, PELO, 'piedeS', due=True)                                                                            # cuscinetto del polso
    v.piu(Tubo([p, p * .5 + d * .5 + V(0, .006, .003) * k, d + V(0, .028, -.022) * k], np.array([.0220, .0230, .0300]) * k, (.90, 1, 1)), .012 * k, PELO, 'piedeS', due=True)
    q = p + V(-.020, -.040, .004) * k
    r = punta([q + V(.010, .010, 0) * k, q, q + V(-.004, -.012, .007) * k, q + V(-.001, -.020, .014) * k], np.array([.0060, .0056, .0036, 0]) * k, 5, .8)                             # sperone
    b.pezzo(r, ARTIGLI, 'paw_fL'); b.pezzo(specchio_rete(r), ARTIGLI, 'paw_fR')


def dietro_fina(b, a, g, t, d, k=1.0, groppa=.10):
    """La zampa dietro di chi salta: quadricipite dall'anca alla rotula, il fascio dietro che scende dalla punta della natica, polpaccio, tendine staccato dallo stinco, garretto."""
    v = b.corpo; a, g, t, d = V(*a), V(*g), V(*t), V(*d); u = lambda q: g * (1 - q) + t * q
    v.piu(Palla(a + V(-.024, .000, -.008) * k, V(.056, .100, .116) * k, giro(0, 16)), .036 * k, PELO, 'cosciaS', due=True)                                                              # groppa
    v.piu(Tubo([a + V(-.018, .050, .042) * k, a * .55 + g * .45 + V(.004, .012, .024) * k, g + V(.000, .034, .008) * k], np.array([.042, .049, .031]) * k, n=6), .030 * k, PELO, 'cosciaS', due=True)       # davanti
    v.piu(Palla(a * .48 + g * .52 + V(.010, .034, -.034) * k, V(.042, .144, .070) * k, giro(0, -14)), .030 * k, PELO, 'cosciaS', due=True)                                              # fianco della coscia
    v.piu(Tubo([a + V(-.026, .018, -.104) * k, a * .66 + g * .34 + V(.002, .004, -.104) * k, a * .34 + g * .66 + V(.002, .014, -.086) * k, u(.16) + V(.000, .010, -.050) * k], np.array([.034, .046, .036, .018]) * k, n=6),
          .026 * k, PELO, 'cosciaS', due=True)                                                                                                                                           # dietro
    v.piu(Palla(g + V(.001, .008, .010) * k, V(.030, .036, .030) * k, giro(0, -20)), .036 * k, PELO, 'stincoS', due=True)                                                               # rotula
    v.piu(Tubo([g + V(.001, -.01, .000) * k, u(.30) + V(0, 0, .004) * k, u(.62) + V(0, 0, .004) * k, u(.9), t], np.array([.038, .031, .0225, .0190, .0210]) * k, n=8), .020 * k, PELO, 'stincoS', due=True)
    v.piu(Palla(u(.24) + V(.003, .022, -.028) * k, V(.030, .094, .029) * k, giro(0, 44)), .026 * k, PELO, 'stincoS', due=True)                                                          # polpaccio
    c = t + V(0, .027, -.033) * k
    v.piu(Tubo([u(.16) + V(0, .006, -.020) * k, u(.40) + V(0, .011, -.026) * k, u(.62) + V(0, .015, -.028) * k, u(.84) + V(0, .021, -.031) * k, c], np.array([.0080, .0098, .0092, .0100, .0128]) * k, n=5), .020 * k, PELO, 'stincoS', due=True)     # tendine: nasce dentro il polpaccio
    v.piu(Tubo([u(.30) + V(0, .006, -.012) * k, u(.64) + V(0, .010, -.018) * k, c + V(0, -.006, .017) * k], np.array([.0190, .0165, .0160]) * k, (.42, 1, 1), n=5), .012 * k, PELO, 'stincoS', due=True)     # la pelle fra tendine e stinco
    v.piu(Palla(g + V(.001, .030, -.044) * k, V(.0130, .052, .030) * k, giro(0, 18)), .016 * k, PELO, 'stincoS', due=True)                                                               # e quella dietro il ginocchio
    v.piu(Palla(c, V(.0145, .0200, .0160) * k, giro(0, 24)), .016 * k, PELO, 'piedeS', due=True)
    v.piu(Palla(t + V(0, -.004, .002) * k, V(.0235, .031, .0255) * k), .012 * k, PELO, 'piedeS', due=True)
    v.piu(Tubo([t, t * .5 + d * .5 + V(0, .004, -.004) * k, d + V(0, .028, -.022) * k], np.array([.0205, .0200, .0265]) * k, (.95, 1, 1)), .012 * k, PELO, 'piedeS', due=True)


def costole(v, zz, alto, basso, dentro=.0055, r=.0115, k=.012):
    """Costole che si contano: archi posati sulla pelle del fianco, dalla schiena in giù e all'indietro."""
    for z in zz:
        q = np.array([(.060, alto - .015, z + .012), (.120, alto - .085, z), (.130, (alto + basso) / 2 - .01, z - .018), (.100, basso + .045, z - .034)])
        q, _ = appoggia(v, q, -dentro)
        v.piu(Tubo(q, np.array([.7, 1.0, 1.0, .6]) * r, n=5), k, PELO, 'busto', due=True)


# ------------------------------------------------------------------ orecchie da deserto
class Orecchia:
    """Un orecchio grande: la spina (dalla radice alla punta), larghezze e spessori lungo di lei, da che parte guarda la conca. Misure nello spazio della testa."""
    def __init__(self, asse, largo, spesso, verso=(.52, .05, .85), fondo=.0115):
        self.o = curva(np.array(asse, float), n=4); t = self.t = np.linspace(0, 1, len(self.o)); g = lambda a: np.interp(t, np.linspace(0, 1, len(a)), a)
        n0 = unito(V(*verso)); tg = unito(np.gradient(self.o, axis=0)); self.no = unito(n0 - (tg @ n0)[:, None] * tg); self.di = np.cross(tg, self.no)      # di: di traverso
        self.di *= np.sign(-self.di[0, 0]); self.la, self.sp, self.fondo = g(largo), g(spesso), fondo
        self.cavo = fondo * np.interp(t, [0, .15, .8, 1], [.9, 1.0, .85, .35])                                                              # quanto sta davanti alla spina il fondo della conca

    def a(self, t, x=0.0, z=0.0):
        """Un punto dell'orecchio: a che altezza (0 … 1), quanto di traverso (-1 … 1, positivo verso la mezzeria), quanto davanti alla spina."""
        f = lambda q: np.array([np.interp(t, self.t, q[:, i]) for i in range(3)]); return f(self.o) + f(self.di) * x * np.interp(t, self.t, self.la) + f(self.no) * z

    def scolpisci(self, b, L):
        v = b.corpo; e = np.clip((self.t - .02) / .98, 0, 1)
        L.piu(v, Lama(self.o, self.no, self.la, self.sp, .0), .016, gruppo='orecchio', due=True)
        den = np.maximum(self.la - np.interp(self.t, [0, .2, .7, 1], [.022, .0110, .0085, .004]), .0010)
        L.meno(v, Lama(self.o + self.no * self.cavo[:, None], self.no, den, np.maximum(self.sp * .92 * np.interp(e, [0, .1, 1], [.8, 1, .8]), .0012), .0), .003, PELO, 'orecchio', due=True)
        for t, r in ((.10, .060), (.34, .066), (.62, .056), (.88, .040)):
            b.vietate.append((L(self.a(t, 0, .006)), r * L.k))
        b.orecchie_nude = np.bool_(True)
        b.cura += [(L(self.a(.30)), .075 * L.k, 2.4), (L(self.a(.72)), .070 * L.k, 2.8)]

    def guide(self, fuori=(.45, .12), dentro=(.94, .82)):
        """Il verso del pelo: sale verso la punta. Il tono lo mette `tinge`: dietro e dentro sono troppo vicini perché le guide li tengano separati."""
        self.toni = fuori, dentro; su = lambda t: self.a(min(t + .1, 1)) - self.a(t); m = lambda t: np.interp(t, [.15, .85], (np.array(fuori) + dentro) / 2)
        return [(self.a(t), su(t), 0, .02, 0, .1, m(t)) for t in (.18, .52, .88)]

    def tinge(self, L):
        """Per `b.tinta`: il dorso di un colore e la conca di un altro, coll'orlo netto, sfumati dalla radice alla punta; il giro dell'orecchio è del colore del dorso."""
        o, t = np.array(self.o), self.t
        def tinta(P, tono):
            q = L.raddrizza((np.asarray(P, float) - L.o) @ L.R / L.k); q[:, 0] = np.abs(q[:, 0]); d2 = ((q[:, None] - o[None]) ** 2).sum(2); i = d2.argmin(1); d = np.sqrt(d2[np.arange(len(q)), i])
            su = t[i]; davanti = ((q - o[i]) * self.no[i]).sum(1); f = np.interp(su, [.15, .85], self.toni[0]); c = np.interp(su, [.15, .85], self.toni[1])
            orlo = liscio(self.la[i] - .0125, self.la[i] - .0065, np.abs(((q - o[i]) * self.di[i]).sum(1))) * liscio(.12, .30, su)
            suo = liscio(self.la[i] * 1.45 + .016, self.la[i] * 1.20 + .010, d) * liscio(.07, .20, su) * liscio(.030, .020, davanti)
            return tono * (1 - suo) + (f + (c - f) * liscio(-.25, .25, (davanti + .96 * self.sp[i]) / self.cavo[i] - .62) * (1 - orlo)) * suo
        return tinta

    def ciuffi(self, pe, L, file=((.74, .56, -.30, .0085), (.40, .64, -.18, .0090), (.05, .50, .10, .0085), (-.45, .38, .35, .0075)), tono=.92):
        """Il pelo chiaro che chiude la conca sul davanti: sale dai due orli, più lungo quello di dentro."""
        t = np.linspace(0, 1, 6)
        for lato, alto, piega, largo in file:
            q = np.array([self.a(.05 + (alto - .05) * s, lato * (1 - .35 * s) + piega * s ** 1.4, self.fondo * 1.5 * (1 - .20 * s)) for s in t])
            for s in (1, -1):
                pe.posa(L(q * V(s, 1, 1)), L.verso(self.no[2] * V(s, 1, 1)), largo * L.k, .0046 * L.k, tono); pe.lame[-1][0].orecchio = True


# ------------------------------------------------------------------ lo sciacallo
SCHIENA = [(-.585, .795), (-.548, .832), (-.490, .862), (-.405, .882), (-.300, .892), (-.190, .894), (-.085, .885), (.030, .878), (.140, .884), (.250, .906), (.350, .928), (.440, .950), (.530, .980), (.605, 1.002), (.670, 1.006)]


def sella(v, righe, buio=.03, chiaro=.50):
    """Il dorso scuro: una mantellina di pelo lungo e fitto coll'orlo netto, sul pelo raso. Guide a tre a tre: due scure sopra l'orlo e una chiara, nuda, sotto. `righe`: (z, di
    quanto scende dal filo della schiena)."""
    s = np.array(SCHIENA); g = []
    for z, giu in righe:
        alto = np.interp(z, s[:, 0], s[:, 1]); q, _ = appoggia(v, [(.050, alto - giu * .15, z), (.085, alto - giu * .75, z), (.112, alto - giu - .060, z)], 0)
        g += [(tuple(q[0]), (.05, -.12, -1.0), .120, .035, .20, .048, buio), (tuple(q[1]), (.05, -.34, -1.0), .120, .035, .17, .048, buio + .05), (tuple(q[2]), (.03, -.34, -1.0), 0, .030, .07, .056, chiaro)]
    return g


def sciacallo(b):
    v, o = b.corpo, b.o; b.triangoli = 28500; b.seme = 5; b.corta = 2.6; b.inguine = .10
    busto(v, [(-.585, .795, .752, .022, .0), (-.548, .832, .708, .046, .0), (-.490, .862, .678, .066, .0), (-.405, .882, .676, .076, .0), (-.300, .892, .696, .069, .05),
              (-.190, .894, .712, .059, .10), (-.085, .885, .680, .067, .10), (.030, .878, .608, .089, .10), (.140, .884, .546, .106, .10), (.250, .906, .508, .112, .10),
              (.350, .924, .504, .105, .05), (.440, .918, .532, .088, .0), (.510, .894, .588, .066, .0), (.562, .852, .660, .042, .0), (.592, .806, .716, .018, .0)], 2.1)
    costole(v, (.225, .160, .095, .030, -.035), .872, .560)
    v.piu(Palla((.046, .884, -.375), (.026, .015, .046), giro(1, 14)), .022, PELO, 'busto', due=True)                       # la punta dell'anca
    v.piu(Lama([(.044, .752, -.215), (.062, .690, -.252), (.078, .620, -.278), (.088, .555, -.292)], np.tile(unito(V(1, 0, .12)), (4, 1)), [.062, .056, .040, .022], [.017, .016, .015, .014], .0), .034, PELO, 'cosciaS', due=True)
    davanti_fina(b, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'], (.095, .023, .487))
    dietro_fina(b, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'], (.095, .023, -.478))
    artigli(b, piede(v, (.095, .026, .478), .092, .128, .054, k=.8), 'paw_f', .026, .0062)
    artigli(b, piede(v, (.095, .024, -.460), .080, .118, .050, k=.8), 'paw_b', .022, .0056)
    v.piu(Tronco([(.330, .912, .650, .070, .0), (.440, .950, .664, .076, .0), (.530, .980, .718, .069, .0), (.605, 1.002, .780, .061, .0), (.670, 1.006, .828, .056, .0), (.725, .992, .868, .049, .0)], 2.1),
          .066, PELO, 'collo')
    v.piu(Tubo([(0, .806, -.525), (0, .790, -.640), (0, .742, -.765), (0, .650, -.900), (0, .540, -.980), (0, .460, -1.012), (0, .410, -1.022)], [.037, .040, .043, .044, .035, .021, .009], n=5), .046, PELO, 'coda')
    L = Locale(giro(0, 8), o['head'], 1.06, [(-.05, -.05, .90, .96), (.10, .10, .89, .95), (.17, .172, .87, .92), (.24, .252, .77, .81), (.33, .364, .67, .73), (.37, .394, .74, .80)])
    L.piu(v, Palla((.024, -.046, .080), (.040, .044, .074), giro(0, -8)), .030, due=True)                                   # masseteri e gola: la mandibola ci nasce dentro
    testa_di_canide(b, L, 0, dentro=.0045); b.guide_bocca = [(a, d, 0, l, h, p, t) for a, d, _, l, h, p, t in b.guide_bocca]
    e = Orecchia([(.054, .068, .022), (.068, .130, .024), (.090, .200, .016), (.115, .262, .000), (.134, .306, -.018)], (.040, .060, .058, .038, .005), (.024, .0165, .0135, .0105, .004), (.46, .05, .88)); e.scolpisci(b, L)
    ossa_orecchie(b, L, e.a(.10), e.a(1)); b.orecchia = e; b.tinta = e.tinge(L); g = []
    for dove, verso, lunga, larga, alza, passo, tono in trasporta(GUIDE_LUPO, b.ossa_di('lupo'), o, .80):
        coda = dove[2] < -.57 and dove[1] > .35; collo = dove[2] > .38 and dove[1] > .56 and lunga > 0
        if collo:
            lunga, larga, passo, alza = lunga * (.55 if dove[1] < .76 else .80), larga * .82, passo * .92, alza * .70
        elif coda:
            lunga, larga = lunga * 1.10, larga * 1.06
        else:                                                                                                               # il resto è raso, anche la pancia: lo dipinge lo shader
            lunga = 0
        g.append((dove, verso, lunga, larga, alza, passo, tono))
    g += sella(v, ((.46, .130), (.35, .165), (.24, .150), (.13, .115), (.02, .095), (-.09, .085), (-.20, .085), (-.31, .095), (-.42, .100), (-.51, .060)))
    b.guide = g + guide_in(L, [(a, d, l * .72, w * .84, h * .7, p * .9, t) for a, d, l, w, h, p, t in GUIDE_TESTA_CANIDE if not (a[1] > .095 and a[0] > .05)]) + guide_in(L, e.guide())

    def ciocche(pe):
        e.ciuffi(pe, L)
        z = np.linspace(.63, -.34, 25); x = np.where(np.arange(25) % 2, .011, -.011); s = np.array(SCHIENA)               # la cresta: dalla nuca, più ritta sul garrese, si spegne sulle reni
        pe.cresce(np.stack([x, np.interp(z, s[:, 0], s[:, 1]) + .01, z], 1), verso=(0, .15, -1), lunga=np.interp(z, [-.34, -.10, .20, .42, .63], [.44, .60, .86, 1.15, .85]), alza=np.interp(z, [-.34, .05, .40, .63], [.42, .75, 1.1, .85]),
                  misure=(.140, .043, .60), punte=(2, 3), apre=13, tono=.02, arriccia=9)
        pe.cresce([(0, .52, -1.03), (.014, .50, -1.00), (-.014, .50, -1.00), (0, .46, -1.02)], verso=(0, -1, -.20), misure=(.125, .038, .06), tono=.02, arriccia=9)
    b.ciocche = ciocche


# ------------------------------------------------------------------ la volpe
#         dove                 verso               lunga larga alza  passo tono
GUIDE_CODA_VOLPE = [
    ((.000, .870, -.640), (.10, .08, -1.0), .190, .050, .30, .066, .38),      # attacco, sopra
    ((.070, .800, -.800), (.30, .02, -1.0), .250, .058, .34, .074, .34),
    ((.100, .660, -.860), (.30, -.35, -1.0), .250, .058, .34, .074, .56),
    ((.000, .800, -.960), (.05, .00, -1.0), .270, .060, .34, .076, .30),      # il grosso, sopra
    ((.110, .660, -1.020), (.25, -.10, -1.0), .280, .060, .32, .076, .40),    # di fianco
    ((.030, .500, -1.000), (.15, -.30, -1.0), .250, .058, .34, .074, .74),    # sotto
    ((.080, .580, -1.180), (.18, .15, -1.0), .250, .056, .26, .070, .78),
    ((.000, .660, -1.220), (.00, .40, -1.0), .230, .052, .24, .064, .92),     # verso la punta: bianca
    ((.020, .440, -1.150), (.10, .10, -1.0), .240, .056, .26, .070, .94),
    ((.020, .560, -1.340), (.00, .70, -.75), .180, .046, .12, .054, 1.0),
]


def fuoco_fatuo(b, c, alto, osso, piega=(0, 0, -.35)):
    """Una fiammella a goccia che non tocca niente: grassa sotto, la punta che si torce. La `piega` di un fuoco è quanto è in alto: lo shader lo fa guizzare di più."""
    x = np.array([0, .10, .25, .42, .60, .78, .91, 1.0]); q = V(*c) + np.stack([x * 0, x, x * 0], 1) * alto + V(*piega) * alto * (x ** 2.4)[:, None] + V(1, 0, 0) * (np.sin(x * 5.2) * .055 * alto * x)[:, None]
    b.pezzo(punta(q, np.array([.02, .13, .205, .215, .165, .095, .042, 0]) * alto, 9, su=(0, 0, 1)), CRISTALLO, osso, piega=np.append(np.repeat(.35 + .65 * x[:-1], 9), 1), luce=1)


def fiamma(b, c, alto, osso, lingue):
    """Un fuoco attaccato alla bestia, che sale dal punto `c`: una lingua per riga, (dove nasce, quanto è alta, quanto è grossa, da che parte si piega), in frazioni di `alto`."""
    x = np.array([0, .10, .24, .40, .56, .72, .87, 1.0]); r = np.array([.52, .92, 1.0, .82, .56, .33, .15, 0])
    for n, (dove, h, g, piega) in enumerate(lingue):
        q = V(*c) + (V(*dove) + V(0, 1, 0) * (x * h)[:, None] + V(*piega) * (x ** 1.7)[:, None] + V(1, 0, .5) * (np.sin(x * 7.2 + n * 2.1) * x * .085 * h)[:, None]) * alto
        b.pezzo(punta(q, r * g * alto, 8, su=(0, 0, 1)), CRISTALLO, osso, piega=np.append(np.repeat(x[:-1], 8), 1) * h ** .5, luce=1)


def segno_in_fronte(b, L, sagoma, c):
    """Un segno di luce posato sul pelo della fronte: il contorno (x, y) attorno a `c`, nello spazio della testa."""
    a = np.array(sagoma, float); n = len(a); m0 = a.mean(0); g = np.concatenate([[m0], m0 + (a - m0) * .40, m0 + (a - m0) * .72, a])
    q, m = L.su(b.corpo, V(*c) + np.stack([g[:, 0], g[:, 1] * .40, -g[:, 1] * .92], 1), .0030)
    j = np.arange(n); k = (j + 1) % n; T = np.concatenate([np.stack([0 * j, 1 + j, 1 + k], 1)] + [np.stack(t, 1) for i in (1, 1 + n) for t in ((i + j, i + n + j, i + n + k), (i + j, i + n + k, i + k))]); P, N = L(q), unito(L.verso(m))
    if (np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) * N[T].sum(1)).sum() < 0:
        T = T[:, ::-1]
    b.pezzo((P, N, T), CRISTALLO, 'head', piega=0, luce=1)


def volpe(b):
    """La volpe delle fiabe, sulle ossa dello sciacallo: musetto corto e fino fra due guance di pelo, orecchie a triangolo col dorso buio, collare da signora, calze
    scure, una coda grossa come lei. La luce (casella CRISTALLO: il colore lo dà la ricetta) è la fiamma in punta alla coda, il segno in fronte e tre fuochi che la seguono."""
    v, o = b.corpo, b.o; b.triangoli = 29000; b.seme = 8; b.vento = .26; b.corta = 2.3; b.inguine = .10
    busto(v, [(-.585, .800, .745, .026, .0), (-.545, .842, .692, .056, .0), (-.485, .872, .655, .080, .0), (-.400, .888, .642, .092, .0), (-.300, .892, .644, .090, .05),
              (-.190, .888, .640, .087, .10), (-.085, .882, .614, .092, .10), (.030, .882, .572, .102, .10), (.140, .892, .530, .114, .10), (.250, .910, .502, .118, .10),
              (.350, .924, .500, .111, .05), (.440, .920, .528, .095, .0), (.510, .898, .584, .074, .0), (.565, .860, .650, .048, .0), (.595, .812, .712, .020, .0)], 2.1)
    v.piu(Lama([(.050, .752, -.215), (.068, .690, -.252), (.082, .620, -.278), (.090, .555, -.292)], np.tile(unito(V(1, 0, .12)), (4, 1)), [.062, .056, .040, .022], [.017, .016, .015, .014], .0), .034, PELO, 'cosciaS', due=True)
    davanti_fina(b, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'], (.095, .023, .487), 1.04)
    dietro_fina(b, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'], (.095, .023, -.478), 1.06)
    artigli(b, piede(v, (.095, .026, .478), .096, .128, .056, k=.8), 'paw_f', .024, .0060)
    artigli(b, piede(v, (.095, .024, -.460), .084, .118, .052, k=.8), 'paw_b', .020, .0054)
    v.piu(Tronco([(.330, .915, .610, .088, .0), (.440, .950, .616, .100, .0), (.530, .980, .672, .094, .0), (.605, 1.000, .744, .080, .0), (.670, 1.004, .808, .068, .0), (.725, .990, .855, .055, .0)], 2.1),
          .066, PELO, 'collo')
    v.piu(Tubo([(0, .806, -.525), (0, .800, -.640), (0, .752, -.785), (0, .660, -.930), (0, .555, -1.060), (0, .505, -1.170), (0, .520, -1.275), (0, .585, -1.360)], [.030, .054, .090, .118, .116, .086, .048, .012], n=5), .040, PELO, 'coda')
    L = Locale(giro(0, 9), o['head'], 1.00, [(-.05, -.05, .98, .98), (.10, .10, 1.00, .98), (.17, .164, .96, .93), (.24, .222, .72, .77), (.33, .302, .55, .61), (.37, .328, .60, .66)])
    L.piu(v, Palla((.024, -.046, .080), (.042, .044, .074), giro(0, -8)), .030, due=True)
    testa_di_canide(b, L, 0, dentro=.0045); b.guide_bocca = [(a, d, l * .7, w * .8, h, p, t) for a, d, l, w, h, p, t in b.guide_bocca]
    e = Orecchia([(.050, .066, .028), (.063, .116, .034), (.080, .168, .031), (.096, .212, .020), (.105, .242, .007)], (.047, .057, .046, .025, .004), (.024, .0170, .0135, .0100, .004), (.48, .05, .87)); e.scolpisci(b, L)
    ossa_orecchie(b, L, e.a(.10), e.a(1)); b.orecchia = e; b.tinta = e.tinge(L); g = []
    for dove, verso, lunga, larga, alza, passo, tono in trasporta(GUIDE_LUPO, b.ossa_di('lupo'), o, .88):
        if dove[2] < -.62 and dove[1] > .35:                                                    # la coda ha le sue
            continue
        collo = dove[2] > .38 and dove[1] > .52 and lunga > 0
        if dove[1] < .40:                                                                       # le calze
            tono = .03
        elif dove[1] < .52 and lunga == 0:
            tono = .22
        elif tono < .22 and not collo:                                                          # il dorso ha il colore del pelo, solo la riga in mezzo è più scura
            tono = .30
        g.append((dove, verso, lunga * (1.22 if collo else .92), larga * (1.10 if collo else 1), alza * (1.10 if collo else 1.15), passo * (1.06 if collo else 1), tono))
    b.guide = g + GUIDE_CODA_VOLPE + guide_in(L, [(a, d, l * (1.32 if a[0] > .06 or a[1] < -.04 else .92), w, h, p, .40 if t < .30 else t) for a, d, l, w, h, p, t in GUIDE_TESTA_CANIDE if not (a[1] > .095 and a[0] > .05)]) \
        + guide_in(L, e.guide((.06, .01), (1.0, .92)))
    b.vietate += [(L((0, .108, .150)), .034 * L.k), (L((0, .096, .180)), .026 * L.k)]
    segno_in_fronte(b, L, [(0, .052), (.0085, .022), (.0150, .000), (.0125, -.017), (0, -.026), (-.0125, -.017), (-.0150, .000), (-.0085, .022)], (0, .098, .166))
    for x in (.027, -.027):
        segno_in_fronte(b, L, [(0, .015), (.0058, .001), (0, -.009), (-.0058, .001)], (x, .102, .146))
    fiamma(b, (0, .580, -1.325), .42, 'tail2', [((0, 0, 0), 1, .165, (.02, 0, -.30)), ((.075, .01, .02), .70, .125, (.24, 0, -.14)), ((-.075, 0, .01), .62, .125, (-.26, 0, -.10)),
                                                  ((.01, -.02, -.09), .58, .120, (-.05, 0, -.46)), ((-.02, .05, .11), .50, .105, (.05, 0, .12)), ((.045, 0, -.05), .40, .100, (.20, 0, -.36))])
    fuoco_fatuo(b, (.025, 1.040, -1.500), .110, 'tail2'); fuoco_fatuo(b, (.185, .760, -1.215), .150, 'tail2', (.05, 0, -.30)); fuoco_fatuo(b, (-.175, .865, -1.150), .125, 'tail2', (-.05, 0, -.30))

    def ciocche(pe):
        pe.lame = [x for x in pe.lame if np.linalg.norm(x[0].piedi[0] - V(0, .822, .768)) > .030]          # tre ciocche sole sotto il mento: un pizzetto
        e.ciuffi(pe, L, tono=1.0)
    b.ciocche = ciocche


SPECIE = {'sciacallo': sciacallo, 'volpe': (volpe, 'sciacallo')}
