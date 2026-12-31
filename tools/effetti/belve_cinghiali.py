"""I cinghiali, scolpiti come il lupo: quello del prato e quello dalle zanne di ferro. Gli attrezzi e le istruzioni stanno in belve.py, che raccoglie da sé il
dizionario SPECIE in fondo.

    python3 tools/effetti/belve.py --solo cinghiale       # come ogni altra specie (belve.py, in testa)

Un cinghiale è un cuneo: tutto il peso davanti, la schiena che scende, le reni strette. Le setole ritte dalla fronte alle reni ne fanno la sagoma. Le misure sono
prese sulle ossa di `cinghiale`; `Misure` le porta su quelle dell'altro.

Le cose addosso (placche, cinghie, anelli) sono chiuse anche dove nessuno guarda: nei livelli lontani Godot non tocca un bordo aperto, e con le cinghie e le placche
aperte sotto il cinghiale di ferro in fondo al prato non scendeva sotto i 1750 triangoli (chiuse: 1250).
"""
import numpy as np

from belve import FACCIA, INTERNO, METALLO, PELO, SCURO, ZANNE, Locale, busto, cupola, graffi, guide_in, occhi, ossa_orecchie, punta, trasporta
from belve_canidi import Orecchia
from belve_rete import V, Lama, Palla, Taglio, Tronco, Tubo, appoggia, curva, giro, liscio, normali_di, unito


class Misure:
    """Porta un punto disegnato attorno allo scheletro di `cinghiale` attorno a quello della bestia che si scolpisce."""
    def __init__(self, o):
        self.kx, self.kz = o['leg_fL_up'][0] / .150, o['chest'][2] / .255; self.y = (o['leg_bL_up'][1] / .762, o['leg_fL_up'][1] / .776); self.k = (self.kx + self.kz + sum(self.y) / 2) / 3

    def __call__(self, x, y, z):
        return V(x * self.kx, y * self.alto(z), z * self.kz)

    def alto(self, z):
        return np.interp(z, (-.425, .425), self.y)

    def tronco(self, righe):
        return [(z * self.kz, su * self.alto(z), giu * self.alto(z), la * self.kx, *r) for z, su, giu, la, *r in righe]


# ------------------------------------------------------------------ zampe e zoccoli
def davanti(v, s, g, p, d, k=1.0):
    """Corta e potente in alto, sottile in basso: scapola larga, tricipite, avambraccio che si stringe di colpo, pastorale dritta."""
    s, g, p, d = V(*s), V(*g), V(*p), V(*d); u = lambda q: g * (1 - q) + p * q
    v.piu(Palla(s + V(-.022, .110, -.062) * k, V(.082, .225, .135) * k, giro(0, 22)), .060 * k, PELO, 'spallaS', due=True)
    v.piu(Palla(s + V(.012, -.045, .048) * k, V(.080, .135, .105) * k, giro(0, -16)), .055 * k, PELO, 'spallaS', due=True)
    v.piu(Palla(s * .46 + g * .54 + V(.012, .046, -.066) * k, V(.062, .150, .084) * k, giro(0, 14)), .036 * k, PELO, 'spallaS', due=True)
    v.piu(Tubo([s + V(.008, -.09, .02) * k, g + V(.002, .04, .0) * k, g + V(0, -.05, .006) * k], np.array([.092, .074, .062]) * k), .040 * k, PELO, 'gambaS', due=True)
    v.piu(Palla(g + V(.002, .020, -.056) * k, V(.026, .040, .026) * k), .026 * k, PELO, 'gambaS', due=True)
    v.piu(Tubo([g + V(.004, 0, .010) * k, u(.24) + V(.006, 0, .014) * k, u(.55) + V(.002, 0, .008) * k, u(.88), p], np.array([.060, .053, .037, .0285, .0305]) * k, n=8), .024 * k, PELO, 'gambaS', due=True)
    v.piu(Tubo([g + V(0, 0, -.026) * k, u(.30) + V(0, 0, -.018) * k, u(.62) + V(0, 0, -.014) * k], np.array([.040, .032, .020]) * k), .016 * k, PELO, 'gambaS', due=True)
    v.piu(Palla(p + V(0, .010, .006) * k, V(.0345, .040, .0335) * k), .016 * k, PELO, 'piedeS', due=True)
    v.piu(Tubo([p, p * .5 + d * .5 + V(0, .030, -.002) * k, d + V(0, .066, -.022) * k], np.array([.0285, .0265, .0310]) * k), .014 * k, PELO, 'piedeS', due=True)


def dietro(v, a, g, t, d, k=1.0):
    """Prosciutto stretto e lungo, ginocchio alto, garretto asciutto col suo sperone."""
    a, g, t, d = V(*a), V(*g), V(*t), V(*d); u = lambda q: g * (1 - q) + t * q
    v.piu(Palla(a + V(-.020, .000, -.018) * k, V(.090, .165, .160) * k, giro(0, 18)), .056 * k, PELO, 'cosciaS', due=True)
    v.piu(Palla(a * .44 + g * .56 + V(.010, .052, .012) * k, V(.078, .190, .108) * k, giro(0, -20)), .044 * k, PELO, 'cosciaS', due=True)
    v.piu(Tubo([a + V(-.018, .010, -.120) * k, a * .60 + g * .40 + V(.004, .000, -.118) * k, a * .28 + g * .72 + V(.002, .010, -.096) * k, u(.18) + V(0, .008, -.054) * k], np.array([.052, .064, .050, .028]) * k, n=6),
          .036 * k, PELO, 'cosciaS', due=True)
    v.piu(Palla(g + V(.002, .008, .012) * k, V(.046, .056, .042) * k), .042 * k, PELO, 'stincoS', due=True)
    v.piu(Tubo([g + V(0, -.01, 0) * k, u(.30), u(.62), u(.9), t], np.array([.056, .046, .034, .0275, .0290]) * k, n=8), .026 * k, PELO, 'stincoS', due=True)
    v.piu(Palla(u(.24) + V(.002, .024, -.036) * k, V(.040, .108, .038) * k, giro(0, 42)), .032 * k, PELO, 'stincoS', due=True)
    c = t + V(0, .032, -.038) * k
    v.piu(Tubo([u(.48) + V(0, .012, -.040) * k, u(.78) + V(0, .022, -.038) * k, c], np.array([.0170, .0140, .0165]) * k), .012 * k, PELO, 'stincoS', due=True)
    v.piu(Palla(c, V(.0190, .0260, .0190) * k), .012 * k, PELO, 'piedeS', due=True)
    v.piu(Palla(t + V(0, -.002, .002) * k, V(.0310, .040, .0325) * k), .016 * k, PELO, 'piedeS', due=True)
    v.piu(Tubo([t, t * .5 + d * .5 + V(0, .026, -.004) * k, d + V(0, .066, -.022) * k], np.array([.0270, .0250, .0300]) * k), .014 * k, PELO, 'piedeS', due=True)


def zoccolo(v, d, k=1.0, gruppo='piedeS'):
    """Lo zoccolo spaccato: due unghie a cuneo col solco in mezzo, la corona di pelo sopra, i due speroni dietro. `d`: dove tocca terra."""
    d = V(d[0], 0, d[2]); P = lambda x, y, z: d + V(x, y, z) * k
    v.piu(Palla(P(0, .068, -.018), V(.0335, .030, .0345) * k), .014 * k, PELO, gruppo, due=True)
    for s in (1, -1):
        v.piu(Taglio(Tubo([P(.0165 * s, .066, -.016), P(.0180 * s, .040, .006), P(.0200 * s, .020, .030), P(.0170 * s, .010, .055)], np.array([.0180, .0200, .0185, .0085]) * k), (0, .002, 0), (0, -1, 0)), .004 * k, SCURO, gruppo, due=True)
        v.piu(Tubo([P(.0190 * s, .098, -.040), P(.0235 * s, .078, -.056), P(.0235 * s, .060, -.060)], np.array([.0115, .0095, .0040]) * k), .006 * k, SCURO, gruppo, due=True)


# ------------------------------------------------------------------ la testa
def testa_cinghiale(v, m, L):
    """Testa di cinghiale nel suo spazio `L` (metri di una testa lunga 40 cm): un cuneo alto dietro, la fronte dritta fino al grugno, il disco col suo orlo e le narici, guance
    pesanti, occhi piccoli e fondi. v riceve cranio e grugno, m la mandibola."""
    L.piu(v, Tronco([(-.075, .085, -.050, .062, 0, 2.2), (-.030, .122, -.078, .092, 0, 2.2), (.020, .138, -.090, .104, 0, 2.2), (.070, .135, -.090, .104, 0, 2.3), (.115, .122, -.084, .094, 0, 2.4),
                     (.155, .105, -.077, .080, 0, 2.4), (.195, .088, -.070, .066, 0, 2.5), (.240, .073, -.062, .0540, 0, 2.6), (.285, .062, -.053, .0470, 0, 2.7), (.325, .056, -.043, .0435, 0, 2.7),
                     (.358, .055, -.035, .0440, 0, 2.6), (.382, .053, -.027, .0440, 0, 2.4), (.394, .046, -.020, .0400, 0, 2.2)], 2.4), .060)
    L.piu(v, Palla((.074, -.030, .070), (.052, .078, .086)), .040, due=True)                                           # guancia
    L.piu(v, Tubo([(0, .086, .060), (0, .098, .130), (0, .086, .190), (0, .070, .250), (0, .057, .318), (0, .040, .350)], [.030, .0300, .0245, .0205, .0190, .0170], (.70, 1, 1), n=6), .024)          # canna
    L.meno(v, Palla((.074, .020, .235), (.024, .026, .062), giro(1, -10)), .024, due=True)                             # il cavo lungo il grugno
    # l'occhio
    e, _ = L.su(v, [(.072, .067, .154)], .0010); e = e[0]; n = unito(V(.70, .20, .69))
    lungo = unito(np.cross(n, np.cross(V(.52, .30, -.80), n))); alto = np.cross(n, lungo); alto *= np.sign(alto[1])
    w, h = .0200, .0142
    sul = lambda a: e + lungo * (np.asarray(a, float)[:, :1] * w) + alto * (np.asarray(a, float)[:, 1:] * h)
    L.meno(v, Palla(e + n * .005, (.0285, .0195, .0140), np.stack([lungo, alto, n], 1)), .012, due=True)
    q, _ = L.su(v, sul([(-2.4, .2), (-1.4, 1.2), (-.4, 1.9), (.7, 2.2), (1.9, 1.8), (3.0, .8)]), [-.003, .0040, .0070, .0070, .0040, -.004])
    L.piu(v, Tubo(q, [.0090, .0135, .0165, .0165, .0140, .0100], n=6), .012, due=True)                                 # arcata
    fondo = lambda a: sul(a) - n * (.0028 + .0050 * (np.asarray(a, float)[:, :1] ** 2))
    L.piu(v, Tubo(fondo([(-1.12, -.25), (-.55, .42), (.10, .66), (.62, .58), (1.12, .18)]) + n * .0038, [.0028, .0048, .0054, .0048, .0028], n=5), .004, SCURO, due=True)
    L.piu(v, Tubo(fondo([(-1.12, -.25), (-.50, -.72), (.12, -.78), (.66, -.44), (1.12, .18)]), [.0026, .0034, .0038, .0034, .0026], n=5), .004, SCURO, due=True)
    for a, b_ in ((-1.9, .0032), (-2.9, .0028)):                                                                       # le pieghe sotto l'occhio
        q, _ = L.su(v, sul([(-1.6, a + .7), (-.4, a), (1.0, a + .1), (2.2, a + .9)]), -.0008); L.meno(v, Tubo(q, np.array([.5, 1, 1, .5]) * b_, n=5), .003, None, due=True)
    # il grugno: disco, orlo, narici, le grinze dietro
    R = giro(0, 8); D = lambda x, y, z=0.0: V(0, .0130, .3960) + R @ V(x, y, z); giri = np.linspace(0, 2 * np.pi, 17)
    L.piu(v, Palla(D(0, 0), (.0480, .0415, .0145), R), .005, FACCIA)
    L.piu(v, Tubo([D(.0440 * np.sin(t), .0375 * np.cos(t), .0050) for t in giri], [.0062 + .0016 * np.cos(t) for t in giri], n=2), .004, FACCIA)
    L.piu(v, Palla(D(0, .010, .010), (.0085, .0230, .0080), R), .008, FACCIA)
    L.meno(v, Palla(D(.0195, .0020, .0160), (.0088, .0125, .0170), R @ giro(2, -14)), .0025, SCURO, due=True)
    for z, r in ((.3610, .0034), (.3400, .0030), (.3170, .0026)):
        q, _ = L.su(v, [(.034, .030, z), (.020, .052, z - .002), (0, .058, z - .003), (-.020, .052, z - .002), (-.034, .030, z)], -.0006); L.meno(v, Tubo(q, np.array([.5, 1, 1, 1, .5]) * r, n=5), .003, None)
    # le labbra: di sopra pesante, sollevata attorno alle zanne
    lab = np.array([(.000, -.0230, .3830), (.0180, -.0260, .3780), (.0330, -.0340, .3560), (.0430, -.0440, .3200), (.0500, -.0570, .2700), (.0580, -.0680, .2150), (.0680, -.0730, .1650), (.0760, -.0670, .1300)])
    L.piu(v, Tubo(lab, [.0080, .0095, .0115, .0130, .0135, .0135, .0125, .0090], n=5), .013, due=True)
    L.piu(v, Tubo(lab[3:] + V(-.0110, .0150, 0), [.0085, .0110, .0125, .0125, .0100], (.80, 1.25, 1), n=5), .008, due=True)      # la gengiva: senza, fra guancia e labbro resta una fessura aperta
    L.piu(v, Tubo(lab + V(.0005, -.0095, .0005), [.0048, .0052, .0058, .0062, .0062, .0062, .0058, .0046], n=5), .002, SCURO, due=True)
    L.piu(v, Palla((.0430, -.0300, .3000), (.0200, .0220, .0330), giro(1, 12)), .014, due=True)                        # il rigonfio della zanna
    L.meno(v, Tronco([(.105, -.022, -.090, .044), (.170, -.034, -.112, .040), (.210, -.034, -.15, .0375), (.260, -.030, -.15, .034), (.320, -.022, -.15, .028), (.362, -.018, -.15, .015)], 3.0), .004, INTERNO)
    # la mandibola
    L.piu(m, Tronco([(.062, -.022, -.110, .056, .0), (.110, -.052, -.126, .064, .05), (.170, -.074, -.122, .0540, .08), (.230, -.072, -.108, .0440, .08), (.285, -.060, -.092, .0370, .08), (.325, -.048, -.076, .0310, .05),
                     (.358, -.036, -.056, .0200, .0)], 2.6))
    L.meno(m, Tronco([(.110, .02, -.090, .042), (.200, .02, -.086, .0330), (.285, .02, -.074, .0230), (.345, .02, -.050, .012)], 2.6), .004, INTERNO)
    lb = np.array([(.000, -.0350, .3600), (.0150, -.0370, .3550), (.0270, -.0450, .3300), (.0350, -.0560, .2900), (.0410, -.0700, .2350), (.0500, -.0800, .1750), (.0590, -.0790, .1300)])
    L.piu(m, Tubo(lb, [.0050, .0054, .0064, .0068, .0068, .0066, .0058], n=5), .003, SCURO, due=True)
    L.piu(m, Lama([(0, -.084, .120), (0, -.074, .185), (0, -.064, .255), (0, -.054, .318), (0, -.050, .340)], np.tile(V(0, 1, 0), (5, 1)), [.028, .0290, .0250, .018, .007], [.013, .011, .009, .006, .003], .0), .003, INTERNO)
    return dict(occhio=(e, n, lungo, alto))


def denti_cinghiale(b, L, spezzata=0, sotto=True):
    """Le zanne: quelle di sotto escono di fianco e salgono ad arco, quelle di sopra, corte, le affilano. `spezzata`: 1 o -1, il lato di quella che ha perso la punta."""
    def due(punti, raggi, osso, lati=5, piatto=1.0, su=(0, 0, 1)):
        for s in (1, -1):
            q = np.asarray(punti, float) * V(s, 1, 1); g = np.asarray(raggi, float)
            if spezzata == s and osso == 'jaw' and raggi[0] > .013:
                q = np.concatenate([q[:4], q[3:4] * .42 + q[4:5] * .58, q[3:4] * .24 + q[4:5] * .76 + V(s * .003, 0, .002)]); g = np.append(g[:4], [.0082, 0])       # tronca, un po' di sbieco
            b.pezzo(punta(L(q), g * L.k, lati, piatto, L.verso(V(*su))), ZANNE, osso)
    if sotto:
        due(V(.0330, -.052, .3080) + np.array([(0, 0, 0), (.0190, .0110, .0060), (.0360, .0330, .0060), (.0440, .0640, -.0040), (.0410, .0960, -.0220), (.0300, .1200, -.0440)]), [.0135, .0132, .0122, .0100, .0066, 0], 'jaw', 7, .82)
    due(V(.0400, -.030, .2880) + np.array([(0, 0, 0), (.0200, -.0080, .0030), (.0340, .0030, .0030), (.0385, .0220, -.0020)]), [.0140, .0136, .0100, 0], 'head', 7, .85)
    for x, z in ((.0050, .3500), (.0140, .3440)):
        due([(x, -.048, z - .012), (x, -.036, z), (x * .9, -.024, z + .010)], [.0052, .0046, 0], 'jaw', 4)
    for x, z in ((.0060, .3640), (.0165, .3580)):
        due([(x, -.018, z), (x, -.030, z), (x, -.040, z - .003)], [.0052, .0048, 0], 'head', 4)
    for x, z, giu, r in ((.0345, .238, -.066, .0084), (.0380, .206, -.072, .0106), (.0425, .172, -.074, .0114)):       # nascono dietro il labbro: più in fuori spuntano sopra
        due([(x - .003, -.031, z), (x, -.050, z), (x + .0006, giu, z - .002)], [r * .8, r * .95, 0], 'head', 5, .60)
    for x, z, su, r in ((.0290, .245, -.052, .0084), (.0330, .213, -.056, .0108), (.0385, .180, -.058, .0112)):
        due([(x, -.086, z), (x, -.070, z), (x - .0004, su, z - .002)], [r, r * .95, 0], 'jaw', 5, .60)


# ------------------------------------------------------------------ il ferro addosso: placche, cinghie, catene, la lancia rimasta nel fianco
def _altezza(v, q, n):
    """Di quanto la pelle sta sopra il piano che passa per i punti q, guardando lungo n."""
    p = q + n * .16
    for _ in range(30):
        p = p - n * np.clip(v.in_punti(p, margine=.12).astype(float) * .85, -.02, .04)[:, None]
    return (p - q) @ n


def placca(b, dove, fuori, su, sagoma, osso, stacco=.013, spesso=.012, botte=(), angoli=(), chiodi=3, costa=0.0, seme=1):
    """Una placca di ferro battuto posata sul pelo: rigida, piegata a freddo sulla curva del corpo e non a filo. `sagoma`: gli spigoli del contorno, (di
    traverso, in alto) in metri attorno a `dove`, girando in senso antiorario per chi la guarda da `fuori`; `botte`: ammaccature (x, y, raggio, fondo);
    `angoli`: dove il ferro si è aperto (x, y, raggio, quanto si alza); `chiodi`: uno ogni tanti punti del bordo; `costa`: quanto è alto lo spigolo in mezzo."""
    v, caso = b.corpo, np.random.default_rng(seme); n = unito(V(*fuori)); w = unito(np.cross(V(*su), n)); u = np.cross(n, w)
    a = np.array(sagoma, float); lati = np.linalg.norm(np.roll(a, -1, 0) - a, axis=1); bordo = []
    for i, l in enumerate(lati):                                                               # ogni lato a tratti di 4 cm, appena storti; lo spigolo smussato
        q, c = a[i], a[(i + 1) % len(a)]; m = max(int(round(l / .040)), 2); t = np.linspace(0, 1, m, endpoint=False); t[0] = .10; t = np.append(t, .90) if m > 2 else np.array([.12, .5, .88])
        bordo.append(q + (c - q) * t[:, None] + caso.normal(0, .0016, (len(t), 2)))
    bordo = np.concatenate(bordo); m = len(bordo); cen = bordo.mean(0); giri = np.array([.18, .36, .54, .71, .85, .955, 1.0])
    g = np.concatenate([cen[None]] + [cen + (bordo - cen) * t for t in giri]); k = np.concatenate([[0]] + [np.full(m, t) for t in giri])
    h = _altezza(v, V(*dove) + g[:, :1] * w + g[:, 1:] * u, n); base = lambda q: np.stack([np.ones(len(q)), q[:, 0], q[:, 1], q[:, 0] ** 2, q[:, 0] * q[:, 1], q[:, 1] ** 2], 1)
    x = np.linalg.lstsq(base(g), h, rcond=None)[0]; sopra = np.percentile(h - base(g) @ x, 90) + stacco; semi = cen + caso.uniform(-1, 1, (90, 2)) * np.abs(a - cen).max(0); forza = caso.uniform(.0006, .0021, 90)
    def buche(q):
        f = np.zeros(len(q))
        for x_, y, r, quanto in botte:
            d = ((q - V(x_, y)) ** 2).sum(1) / r ** 2; f += quanto * (np.exp(-d ** 1.5) - .20 * np.exp(-(np.sqrt(d) - 1.45) ** 2 / .09))
        return f
    def alta(q):                                                                               # la lamiera: la curva, le martellate, le botte, gli angoli aperti
        f = base(q) @ x + sopra - buche(q) - (np.exp(-((q[:, None] - semi[None]) ** 2).sum(2) / .017 ** 2) * forza).sum(1) + costa * np.maximum(1 - np.abs(q[:, 0] - cen[0]) / .055, 0)
        for x_, y, r, quanto in angoli:
            f += quanto * liscio(1, 0, np.sqrt(((q - V(x_, y)) ** 2).sum(1)) / r)
        return f
    f = np.maximum(alta(g), h + .0045); e = .006; P = V(*dove) + g[:, :1] * w + g[:, 1:] * u + n * f[:, None]
    N = unito(n - w * ((alta(g + V(e, 0)) - alta(g - V(e, 0))) / (2 * e))[:, None] - u * ((alta(g + V(0, e)) - alta(g - V(0, e))) / (2 * e))[:, None])
    T = [(0, 1 + j, 1 + (j + 1) % m) for j in range(m)]
    for i in range(len(giri) - 1):
        c, d = 1 + i * m, 1 + (i + 1) * m; T += [t for j in range(m) for t in ((c + j, d + j, d + (j + 1) % m), (c + j, d + (j + 1) % m, c + (j + 1) % m))]
    T = np.array(T)
    if (np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) @ n).sum() < 0:
        T = T[:, ::-1]
    q = buche(g); piega = np.where(k > .99, .95, np.where(k > .9, .40, 0)) - 28 * q + caso.normal(0, .08, len(g)); b.pezzo((P, N, T), METALLO, osso, piega=np.clip(piega, -1, 1), luce=1 - .42 * np.clip(q / .02, 0, 1))
    # il taglio della lamiera e il rovescio
    o = P[-m:]; giu = o - n * spesso; largo = unito(o - (P[0] + n * ((o - P[0]) @ n)[:, None])); dentro = P[1 + 3 * m:1 + 4 * m] - n * spesso
    Q = np.concatenate([o, giu, giu, dentro, P[:1] - n * spesso]); M = np.concatenate([largo, largo, np.tile(-n, (2 * m + 1, 1))]); j = np.arange(m); q = (j + 1) % m
    R = np.concatenate([np.stack([j, j + m, q + m], 1), np.stack([j, q + m, q], 1), np.stack([j + 2 * m, j + 3 * m, q + 3 * m], 1), np.stack([j + 2 * m, q + 3 * m, q + 2 * m], 1)])
    R = np.concatenate([R, np.stack([j + 3 * m, np.full(m, 4 * m), q + 3 * m], 1)])                                                      # … fino in mezzo
    gi = (np.cross(Q[R[:, 1]] - Q[R[:, 0]], Q[R[:, 2]] - Q[R[:, 0]]) * M[R].sum(1)).sum(1) < 0; R[gi] = R[gi][:, ::-1]
    b.pezzo((Q, M, R), METALLO, osso, piega=np.append(np.repeat([.8, .2, -.3, -.6], m), -.6), luce=np.append(np.repeat([.9, .6, .4, .25], m), .2))
    b.vietate += [(q, .050, 'solo di qua') for q in P[(k < .99) & (np.arange(len(P)) % 3 == 0)]] + [(q + V(0, 0, .055), .045, 'solo di qua') for q in o[::2]]      # sotto niente pelo, e chi nasce lì davanti la bucherebbe
    giro_ = np.arctan2(*(bordo - cen).T[::-1]); i = np.argsort(giro_); lontano = np.linalg.norm(bordo - cen, axis=1)[i]; giro_ = giro_[i]
    def sotto(Q):                                                                              # quali punti stanno sotto la lamiera, o a filo
        Q = np.asarray(Q, float) - V(*dove); q = np.stack([Q @ w, Q @ u], 1) - cen; r_ = np.interp(np.arctan2(q[:, 1], q[:, 0]), giro_, lontano, period=2 * np.pi); z = Q @ n
        return (np.linalg.norm(q, axis=1) < r_ * .98) & (z < alta(q + cen) + .010) & (z > alta(q + cen) - .14)
    b.placche.append(sotto)
    r = 1 + 4 * m + np.arange(0, m, chiodi) if chiodi else []                                  # chiodi ribattuti
    for i in r:
        b.pezzo(cupola(P[i] + N[i] * -.002, N[i], .0125, 88, 2, 7, .62), METALLO, osso, piega=.55)
    return lambda x, y, z=0.0: P[np.argmin(((g - V(x, y)) ** 2).sum(1))] + n * z                # un punto sulla placca: lì si attacca la catena


def scopri(b, pe):
    """Via le ciocche che finiscono sotto una placca: o non si vedono, o la bucano da sotto. Quelle che ci cadono sopra restano."""
    for sotto in b.placche:
        pe.lame = [l for l in pe.lame if not sotto(l[0].piedi).any()]


def cinghia(b, punti, largo=.046, spesso=.009, alza=.011, parte=INTERNO, osso=None, chiusa=False, borchie=0, seme=1):
    """Una cinghia di cuoio tirata sul corpo lungo una fila di punti messi a occhio: si appoggia alla pelle, scavalca gli incavi, segue la pelle quando la bestia
    si muove. `borchie`: una ogni tanti punti."""
    q = np.asarray(punti, float); q = curva(np.concatenate([q[-1:], q, q[:2]]) if chiusa else q, n=5); q = q[5:-5] if chiusa else q
    p, _ = appoggia(b.corpo, q, alza)
    for _ in range(4):
        z = p.copy(); p[1:-1] = p[1:-1] * .5 + (p[:-2] + p[2:]) * .25
        if chiusa:
            p[0] = p[-1] = z[0] * .5 + (z[1] + z[-2]) * .25
        d = b.corpo.in_punti(p, margine=.1).astype(float); n = unito(b.corpo.pendenza(p, .012, margine=.1)); p += n * np.maximum(alza - d, 0)[:, None]
    t = unito(np.gradient(p, axis=0))
    if chiusa:
        t[0] = t[-1] = unito(p[1] - p[-2])
    n = unito(n - (n * t).sum(1)[:, None] * t); l = np.cross(n, t); m = len(p)
    largo = largo * (1 + .10 * np.sin(np.arange(m) * 1.7 + seme) * np.sin(np.arange(m) * .6))[:, None]; largo[-1] = largo[0] if chiusa else largo[-1]
    righe = [(-.50, -.7, -1, .1), (-.50, .5, -1, .1), (-.50, .5, -.5, 1), (-.40, 1, -.10, 1), (.40, 1, .10, 1), (.50, .5, .5, 1), (.50, .5, 1, .1), (.50, -.7, 1, .1)]
    P = np.concatenate([p + l * x * largo + n * y * spesso for x, y, _, _ in righe]); N = np.concatenate([unito(l * x + n * y) for _, _, x, y in righe]); T = []
    for a in (0, 2, 3, 4, 6):
        i = np.arange(m - 1) + a * m; T += [np.stack([i, i + 1, i + m + 1], 1), np.stack([i, i + m + 1, i + m], 1)]
    T = np.concatenate(T); gi = (np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) * N[T].sum(1)).sum(1) < 0; T[gi] = T[gi][:, ::-1]
    i = np.arange(m - 1); z = i + 7 * m; z = np.concatenate([np.stack([z, z + 1, i + 1], 1), np.stack([z, i + 1, i], 1)]); T = np.concatenate([T, z[:, ::-1] if gi.mean() > .5 else z])      # chiusa anche sotto
    b.pezzo((P, N, T), parte, osso, piega=np.repeat([-.4, .3, .8, .1, .1, .8, .3, -.4], m), luce=np.repeat([.35, .55, .70, 1, 1, .70, .55, .35], m))
    for i in range(1, m - 1, borchie) if borchie else ():
        b.pezzo(cupola(p[i] + n[i] * spesso * .7, n[i], .0140, 88, 2, 7, .6), METALLO, osso, piega=.55)
    b.vietate += [(q + V(0, 0, z), .034, 'solo di qua') for q in p[::2] for z in (0, .045)]; return p, n, t                                           # il pelo riparte da dietro la cinghia


def anello(c, lungo, largo, filo, asse, piano, n=11, m=5):
    """Un anello allungato: centro, mezza lunghezza lungo `asse`, mezza larghezza nel `piano`, grossezza del ferro."""
    a = unito(V(*asse)); w = unito(V(*piano) - (V(*piano) @ a) * a); u = np.cross(a, w); g = np.linspace(0, 2 * np.pi, n, endpoint=False); h = np.linspace(0, 2 * np.pi, m, endpoint=False)
    o = V(*c) + np.sign(np.cos(g))[:, None] * np.abs(np.cos(g))[:, None] ** .75 * lungo * a + np.sin(g)[:, None] * largo * w; t = unito(np.roll(o, -1, 0) - np.roll(o, 1, 0)); f = np.cross(t, u)
    N = (np.cos(h)[None, :, None] * f[:, None] + np.sin(h)[None, :, None] * u); P = (o[:, None] + N * filo).reshape(-1, 3); N = N.reshape(-1, 3)
    i, j = np.meshgrid(np.arange(n), np.arange(m), indexing='ij'); q = lambda x, y: (x % n) * m + y % m
    T = np.concatenate([np.stack([q(i, j), q(i + 1, j), q(i + 1, j + 1)], -1).reshape(-1, 3), np.stack([q(i, j), q(i + 1, j + 1), q(i, j + 1)], -1).reshape(-1, 3)])
    if (np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) * N[T].sum(1)).sum() < 0:
        T = T[:, ::-1]
    return P, N, T


def catena(b, punti, osso, passo=.050, largo=.0225, filo=.0082):
    """Una catena lungo una curva: un anello di piatto e uno di taglio. Finisce dove finisce la curva: l'ultimo anello penzola."""
    q = curva(np.array(punti, float), n=12); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]); x = np.arange(passo * .5, s[-1], passo)
    c = np.stack([np.interp(x, s, q[:, i]) for i in range(3)], 1); t = np.stack([np.interp(x + .01, s, q[:, i]) - np.interp(x - .01, s, q[:, i]) for i in range(3)], 1)
    for i, (o, d) in enumerate(zip(c, t)):
        l = unito(np.cross(d, V(1, 0, .15))); b.pezzo(anello(o, passo * .72, largo, filo, d, l if i % 2 else np.cross(unito(d), l)), METALLO, osso, piega=.35)


def lancia(b, dove, verso, lunga, osso, grossa=.0155):
    """La lancia di chi non ce l'ha fatta: l'asta spezzata a schegge, il cordino che teneva il ferro, uno straccio annodato."""
    a, d = V(*dove), unito(V(*verso)); u = unito(np.cross(d, V(0, 0, 1))); w = np.cross(d, u); f = a + d * lunga
    b.pezzo(punta([a - d * .07, a + d * lunga * .33, a + d * lunga * .66, f, f + d * .008], np.array([1, 1.04, .98, 1.0, 0]) * grossa, 8, su=(0, 0, 1)), PELO, osso, .74, d)      # legno: il mantello dipinto lungo l'asta fa le venature
    for g, l, q in ((10, .085, .62), (105, .045, .55), (190, .062, .58), (285, .030, .50)):                                                # le schegge
        g = np.radians(g); o = f + (u * np.cos(g) + w * np.sin(g)) * grossa * .52
        b.pezzo(punta([o - d * .03, o + d * l * .4, o + d * l + (u * np.cos(g) + w * np.sin(g)) * .006], np.array([q, q * .8, 0]) * grossa, 4, su=(0, 0, 1)), ZANNE, osso)
    for x in (.055, .072, .089, .106):
        g = np.linspace(0, 2 * np.pi, 9); o = a + d * x + (u * np.cos(g)[:, None] + w * np.sin(g)[:, None]) * grossa * 1.05 + d * (g / 6.28 * .017)[:, None]
        b.pezzo(punta(o, np.array([1] * 8 + [0]) * .0072, 4, su=d), INTERNO, osso)
    for l, g, q in ((.17, 20, .030), (.12, -25, .024)):                                                                                    # i due capi dello straccio
        x = np.linspace(0, 1, 6)[:, None]; e = a + d * lunga * .62; c = e + (V(-np.sign(a[0]) * -.10, -1, -.55 + g / 90) * x + V(0, .22, -.10) * np.sin(x * np.pi)) * l; n = unito(np.cross(V(0, -1, -.3), d))
        t = unito(np.gradient(c, axis=0)); s = d * q * np.array([.6, 1, .95, .9, .75, .15])[:, None] * .5; P = np.concatenate([c - s, c + s]); i = np.arange(5)
        T = np.concatenate([np.stack([i, i + 1, i + 7], 1), np.stack([i, i + 7, i + 6], 1)]); m = unito(np.cross(t, d)); m = np.concatenate([m, m])
        T = T[:, ::-1] if (np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]) * m[T].sum(1)).sum() < 0 else T
        b.pezzo((np.concatenate([P + m * .0012, P - m * .0012]), np.concatenate([m, -m]), np.concatenate([T, T[:, ::-1] + 12])), FACCIA, osso, piega=0)


def zanne_ferrate(b, L, k=1.25):
    """Sulle zanne di sotto, segate, due punte di ferro: la ghiera ribattuta e una lama ricurva a spigolo vivo."""
    a = np.array([(0, 0, 0), (.0190, .0110, .0060), (.0360, .0330, .0060), (.0460, .0660, -.0020), (.0470, .1020, -.0200), (.0390, .1340, -.0440), (.0230, .1560, -.0720)]) * k + V(.0330, -.052, .3080)
    for s in (1, -1):
        q = curva(a * V(s, 1, 1), n=2); r = np.interp(np.linspace(0, 1, len(q)), np.linspace(0, 1, 7), [.0135, .0142, .0140, .0130, .0108, .0074, 0]) * (.5 + .5 * k)
        b.pezzo(punta(L(q[:7]), np.append(r[:5] * [1, 1, 1, 1, .9], [r[5] * .5, 0]) * L.k, 7, .85, L.verso(V(0, 0, 1))), ZANNE, 'jaw')
        b.pezzo(punta(L(q[4:]), np.append(r[4:-1] * np.linspace(1.12, 1.32, len(r) - 5), 0) * L.k, 6, .62, L.verso(V(0, 0, 1))), METALLO, 'jaw', piega=.6)
        t = unito(q[5] - q[3]); w = q[4] + t * np.array([-.013, -.012, .004, .010, .011])[:, None]; b.pezzo(punta(L(np.concatenate([w, w[-1:] + t * .0004])), np.append(r[4] * V(1.02, 1.34, 1.36, 1.30, 1.0), 0) * L.k, 8, .86, L.verso(V(0, 0, 1))), METALLO, 'jaw', piega=.35)
        for g in (.4, 2.5, 4.6):
            n = unito(np.cross(t, V(0, 0, 1))); n = n * np.cos(g) + np.cross(t, n) * np.sin(g); b.pezzo(cupola(L(q[4] - t * .003 + n * r[4] * 1.26), L.verso(n), .0042 * L.k, 88, 2, 6, .7), METALLO, 'jaw', piega=.6)


#         dove                 verso               lunga larga alza  passo tono
GUIDE_CINGHIALE = [
    ((.000, 1.130, .560), (.00, .15, -1.0), .190, .044, .50, .068, .04),      # nuca
    ((.100, 1.060, .560), (.25, -.10, -1.0), .205, .048, .32, .080, .24),     # collo, in alto
    ((.000, 1.160, .380), (.00, .10, -1.0), .200, .046, .46, .072, .03),      # gobba
    ((.130, 1.080, .330), (.25, -.22, -1.0), .205, .050, .22, .090, .26),     # gobba, di lato
    ((.000, 1.060, .040), (.00, .02, -1.0), .175, .044, .32, .078, .04),      # schiena
    ((.000, .970, -.380), (.00, -.10, -1.0), .150, .042, .20, .082, .14),     # groppa
    ((.100, .905, -.515), (.12, -.55, -.83), .155, .046, .17, .080, .24),     # groppa, ai lati della coda
    ((.110, .765, -.605), (.05, -.92, -.38), .145, .044, .19, .074, .36),     # sotto la coda
    ((.160, .940, .590), (.30, -.55, -.80), .200, .050, .32, .080, .44),      # collo, di fianco
    ((.130, .720, .620), (.20, -.85, -.45), .200, .048, .32, .078, .50),      # collare, in basso
    ((.000, .620, .630), (.00, -.90, -.35), .150, .042, .24, .072, .60),      # gola
    ((.000, .470, .480), (.00, -.75, -.65), .140, .040, .26, .074, .66),      # petto
    ((.225, .900, .400), (.05, -.45, -.90), .200, .052, .13, .096, .40),      # spalla
    ((.225, .700, .430), (.00, -.85, -.50), .150, .046, .11, .092, .44),      # spalla, in basso
    ((.195, .520, .360), (.05, -.75, -.65), .130, .036, .36, .058, .34),      # gomito
    ((.215, .860, .100), (.00, -.30, -.95), .200, .052, .10, .100, .42),      # costato
    ((.185, .600, .080), (.05, -.45, -.90), .170, .048, .16, .092, .50),      # costato, in basso
    ((.000, .440, .100), (.00, -.30, -.95), .130, .040, .30, .072, .60),      # pancia
    ((.165, .800, -.200), (.00, -.35, -.93), .180, .050, .10, .096, .42),     # vita
    ((.190, .780, -.420), (.00, -.60, -.80), .170, .050, .10, .090, .40),     # coscia
    ((.160, .620, -.560), (.05, -.90, -.42), .140, .040, .30, .064, .42),     # dietro della coscia
    ((.070, .580, -.420), (-.10, -.90, -.35), .080, .038, .18, .082, .56),    # interno della coscia
    ((.175, .600, -.310), (.00, -.80, -.60), .120, .044, .10, .082, .32),     # davanti della coscia
    ((.157, .490, -.280), (.00, -.90, -.44), .000, .050, .05, .100, .26),     # ginocchio: da qui in giù è fango
    ((.157, .400, -.420), (.00, -.80, -.60), .090, .030, .28, .054, .22),     # polpaccio
    ((.157, .330, .370), (.00, -.95, -.30), .080, .028, .28, .048, .20),      # dietro dell'avambraccio
    ((.157, .360, .450), (.00, -1.0, .00), .000, .030, .00, .200, .24),
    ((.150, .170, .440), (.00, -1.0, .00), .000, .030, .00, .200, .15),       # polso
    ((.150, .095, .430), (.00, -1.0, -.10), .060, .024, .28, .036, .09),      # pastorale: il ciuffo sopra lo zoccolo
    ((.150, .310, -.430), (.00, -.80, -.60), .000, .030, .00, .200, .19),     # stinco
    ((.150, .230, -.580), (.00, -1.0, -.10), .060, .024, .22, .038, .15),     # garretto
    ((.150, .095, -.530), (.00, -1.0, -.10), .058, .023, .28, .036, .09),
    ((.000, .850, -.600), (.00, -.60, -.80), .000, .030, .00, .100, .10),     # coda
    ((.000, .700, -.710), (.00, -1.0, -.10), .000, .030, .00, .100, .05),
]
GUIDE_TESTA_CINGHIALE = [
    ((.000, .064, .300), (.00, .15, -1.0), .000, .020, .00, .100, .24),       # canna del grugno
    ((.044, .000, .300), (.00, .05, -1.0), .000, .020, .00, .100, .46),
    ((.000, .012, .398), (.00, .10, -1.0), .000, .020, .00, .100, .50),       # disco
    ((.056, -.060, .200), (.10, -.10, -1.0), .000, .020, .00, .100, .70),     # labbra
    ((.074, .066, .146), (.10, .10, -1.0), .000, .020, .00, .100, .16),       # occhi
    ((.000, .118, .140), (.00, .30, -1.0), .065, .025, .28, .038, .10),       # fronte
    ((.000, .140, .050), (.00, .25, -1.0), .105, .032, .44, .044, .04),       # cranio
    ((.090, .085, .080), (.35, .10, -1.0), .065, .028, .16, .042, .22),       # tempia
    ((.094, .000, .130), (.40, -.30, -.90), .080, .030, .20, .042, .48),      # guancia
    ((.104, -.050, .070), (.45, -.60, -.70), .125, .038, .40, .046, .82),     # basetta chiara
    ((.064, -.096, .080), (.25, -.90, -.40), .115, .036, .34, .046, .72),     # sotto
    ((.000, -.090, .040), (.00, -.95, -.40), .100, .036, .28, .052, .64),     # gola
    ((.096, .060, -.010), (.45, .00, -1.0), .125, .040, .32, .052, .16),      # dietro le orecchie
    ((.000, .130, -.030), (.00, .20, -1.0), .140, .040, .46, .052, .04),
]
CIMA = [(-.625, .815), (-.530, .905), (-.440, .935), (-.340, .960), (-.220, .985), (-.090, 1.018), (.040, 1.060), (.170, 1.112), (.290, 1.162), (.390, 1.186), (.480, 1.178), (.560, 1.150), (.640, 1.112), (.720, 1.095)]


def _cinghiale(b, ferro=False):
    v, o = b.corpo, b.o; M = Misure(o); k = M.k; b.placche = []
    busto(v, M.tronco([(-.625, .815, .745, .030, .0), (-.590, .866, .680, .073, .0), (-.530, .905, .620, .114, .0), (-.440, .935, .574, .143, -.05), (-.340, .960, .546, .154, -.10), (-.220, .985, .515, .163, -.12),
                       (-.090, 1.018, .478, .179, -.12), (.040, 1.060, .442, .196, -.12), (.170, 1.112, .420, .209, -.12), (.290, 1.162, .414, .208, -.12), (.390, 1.186, .426, .196, -.12), (.480, 1.176, .462, .176, -.10),
                       (.560, 1.140, .524, .148, -.05), (.620, 1.085, .600, .110, .0), (.655, 1.015, .700, .060, .0)]), 2.1)
    df, dd = M(.150, 0, .452), M(.150, 0, -.498)
    davanti(v, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'], df, k); dietro(v, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'], dd, k)
    zoccolo(v, df, k); zoccolo(v, dd, k * .92)
    v.piu(Tronco(M.tronco([(.330, 1.160, .520, .150, -.10), (.440, 1.170, .530, .168, -.10), (.550, 1.146, .586, .156, -.08), (.640, 1.108, .660, .134, .0), (.710, 1.062, .736, .108, .0), (.770, 1.005, .800, .074, .0)]), 2.1), .090 * k, PELO, 'collo')
    v.piu(Tubo([M(0, .838, -.560), M(0, .822, -.625), M(0, .765, -.686), M(0, .690, -.712), M(0, .620, -.716)], np.array([.050, .0240, .0135, .0110, .0070]) * k, n=5), .040 * k, PELO, 'coda')
    L = Locale(giro(0, 20), o['head'], 1.44 * k); d = testa_cinghiale(v, b.bocca, L); occhi(b, L, d, .0168); denti_cinghiale(b, L, -1, not ferro)
    if ferro:
        zanne_ferrate(b, L)
    b.testa, b.cerniera, b.triangoli_bocca = L, L((0, -.026, .080)), 1700
    e = Orecchia([(.078, .098, .012), (.091, .140, .004), (.108, .180, -.012), (.121, .214, -.034)], (.036, .047, .035, .005), (.022, .0160, .0125, .0050), (.62, -.05, .78)); e.scolpisci(b, L)
    for t, x, r, g in ((1.02, .25, (.030, .021, .06), -40), (.84, -.95, (.016, .0105, .06), 10), (.66, .98, (.013, .0080, .06), -25)):      # quello sinistro ha perso la punta, a morsi
        L.meno(v, Palla(e.a(t, x), r, giro(2, g)), .003, PELO, 'orecchio')
    for t, x, r, g in ((.56, -.98, (.022, .0110, .06), 24), (.80, .90, (.012, .0070, .06), -30)):                                           # quello destro due strappi
        L.meno(v, Palla(e.a(t, x) * V(-1, 1, 1), r, giro(2, g)), .003, PELO, 'orecchio')
    ossa_orecchie(b, L, e.a(.10), e.a(1)); b.vietate += [(L((.072, .067, .154)), .040 * L.k), (L((0, .110, .150)), .046 * L.k)]; b.cura.append((L((0, .012, .390)), .050 * L.k, 4.0)); b.guide_bocca = guide_in(L, [
        ((.000, -.060, .340), (.00, -.40, -1.0), .000, .020, .00, .100, .62), ((.000, -.095, .270), (.00, -.35, -1.0), .055, .022, .20, .034, .66), ((.034, -.110, .200), (.15, -.45, -1.0), .070, .026, .26, .038, .72),
        ((.056, -.110, .120), (.25, -.65, -.80), .095, .032, .36, .042, .78)])
    b.guide = trasporta(GUIDE_CINGHIALE, b.ossa_di('cinghiale'), o, k) + guide_in(L, GUIDE_TESTA_CINGHIALE) + guide_in(L, e.guide((.16, .06), (.60, .40)))
    b.orecchia = e; b.tinta = e.tinge(L)

    def ciocche(pe):
        e.ciuffi(pe, L, ((.60, .80, -.20, .0085), (.10, .70, .05, .0080), (-.45, .60, .25, .0075)), .62)
        s = np.array(CIMA); z = np.linspace(.70, -.46, 34); x = np.where(np.arange(34) % 2, .016, -.016)                # le setole ritte, dalla nuca alle reni
        pe.cresce(np.stack([M(a, np.interp(c, s[:, 0], s[:, 1]) + .01, c) for a, c in zip(x, z)]), verso=(0, .42, -1), lunga=np.interp(z, [-.46, -.10, .38, .70], [.55, .85, 1.22, .92]), misure=(.170 * k, .042 * k, .95), punte=(2, 3),
                  apre=11, tono=.02, arriccia=8)
        q = np.array([(0, .128, .110), (.012, .136, .070), (-.012, .138, .030), (0, .134, -.010)][2 * ferro:]); pe.cresce(L(q), verso=L.verso((0, .5, -1)), lunga=[.62, .8, 1, 1.1][2 * ferro:], misure=(.150 * k, .038 * k, .85), apre=12, tono=.03, arriccia=8)
        pe.cresce([M(0, .640, -.722), M(.008, .625, -.716), M(-.008, .625, -.716)], verso=(0, -1, -.15), misure=(.110 * k, .030 * k, .05), tono=.03, arriccia=9)
        for y, z, xx, giu, l in ((.915, -.490, (.040, .086), .30, .135), (.872, -.565, (.030, .074, .116), .62, .130), (.815, -.605, (.044, .090, .130), .84, .125), (.752, -.615, (.036, .080, .122), .94, .120),
                                 (.688, -.612, (.044, .088), .98, .110)):                                                # la groppa attorno alla coda, dove le guide (che sono quelle della coda) dicono «niente»
            for s in (1, -1):
                pe.cresce([M(*(V(s * x, y, z) + pe.caso.normal(0, .008, 3))) for x in xx], verso=(s * .12, -giu, giu - 1.05), misure=(l * k * 1.08, .044 * k, .27), tono=.34, apre=15, arriccia=12)
        scopri(b, pe); pe.lame = [l for l in pe.lame if l[0].piedi[:, 1].min() > .010]                                  # quelle nate basse sul pastorale finivano sotto terra
    b.ciocche = ciocche


def cinghiale(b):
    b.triangoli = 28500; b.seme = 3; b.corta = 2.3; _cinghiale(b)


def cinghiale_ferro(b):
    """Quello che è scappato: chi lo aveva preso gli ha segato le zanne e ci ha inchiodato il ferro, gli ha legato addosso lamiere e una catena; un altro ci ha
    lasciato la lancia. Le placche non sono a coppie: una grande a sinistra, due sovrapposte a destra, una sulla fronte, una in groppa."""
    b.triangoli = 29200; b.seme = 9; b.corta = 2.3; _cinghiale(b, True); v, L = b.corpo, b.testa; M = Misure(b.o)
    graffi(v, L, [[(.034, .080, .212), (.047, .056, .228), (.052, .032, .240)], [(.020, .076, .242), (.034, .054, .256), (.041, .030, .268)], [(-.092, .040, .110), (-.098, .010, .130), (-.092, -.020, .150)]], .0034)
    graffi(v, Locale(np.eye(3), (0, 0, 0)), [[M(.24, .86, .02), M(.24, .78, -.03), M(.24, .69, -.06)], [M(.24, .84, -.06), M(.24, .75, -.11), M(.24, .67, -.13)], [M(.24, .80, -.14), M(.24, .73, -.18), M(.24, .67, -.19)]], .0085, .0022, FACCIA, 'busto')
    b.vietate.append((M(.19, .78, -.06), .115, 'solo di qua'))
    placca(b, L((0, .118, .125)), L.verso((0, .90, .44)), L.verso((0, .44, -.90)), [(-.048, -.185), (.044, -.180), (.070, -.040), (.098, .080), (.046, .150), (-.040, .158), (-.100, .085), (-.072, -.035)], 'head',
           .008, .010, [(.045, .055, .034, .012)], [(-.100, .085, .06, .012)], 3, .010, 4)
    s = placca(b, M(.215, .945, .395), (.95, .32, .06), (.05, 1, -.06), [(-.175, -.145), (.080, -.205), (.205, -.060), (.180, .135), (-.030, .205), (-.195, .090)], 'chest', .014, .013,
               [(.060, .050, .062, .020), (-.085, -.060, .042, .013), (.120, -.110, .035, .009)], [(.205, -.060, .11, .030), (-.175, -.145, .07, .014)], 3, 0, 1)
    placca(b, M(-.200, .930, .130), (-.95, .34, -.05), (0, 1, 0), [(-.110, -.130), (.105, -.140), (.130, .100), (.030, .160), (-.120, .125)], 'chest', .010, .011, [(-.050, .020, .046, .014)], [(-.110, -.130, .09, .024)], 3, 0, 2)
    d = placca(b, M(-.215, .930, .385), (-.95, .32, .06), (-.03, 1, -.04), [(-.150, -.120), (-.020, -.185), (.130, -.135), (.165, .060), (.060, .180), (-.120, .150)], 'chest', .024, .012,
               [(.040, .030, .055, .017), (-.060, .090, .036, .010)], [(.060, .180, .08, .016)], 3, 0, 3)
    placca(b, M(.120, .930, -.370), (.62, .78, -.05), (-.55, .80, .0), [(-.120, -.070), (.020, -.110), (.125, -.050), (.110, .070), (-.030, .100), (-.130, .050)], 'hips', .010, .010, [(.030, .000, .040, .012)], [(.125, -.050, .07, .016)], 3, 0, 5)
    giro_ = lambda q: [M(*a) for a in q] + [M(-x, y, z) for x, y, z in q[::-1] if x > .01]
    cinghia(b, giro_([(0, 1.13, .215), (.120, 1.06, .208), (.205, .90, .182), (.215, .72, .186), (.170, .54, .160), (.060, .43, .150)]), .058, chiusa=True, seme=2)
    c, _, _ = cinghia(b, giro_([(0, 1.17, .490), (.120, 1.10, .520), (.180, .93, .570), (.175, .77, .600), (.100, .63, .620), (0, .585, .625)]), .054, chiusa=True, borchie=4)
    a = s(-.150, -.110, .012); f = c[np.argmin(((c - (a + V(-.04, -.10, .16))) ** 2).sum(1))] + V(.016, 0, .010); catena(b, [a, a * .72 + f * .28 + V(.022, -.055, 0), a * .4 + f * .6 + V(.020, -.070, .004), f], 'chest')
    a = d(-.110, -.110, .014); catena(b, [a, a + V(-.022, -.070, -.004), a + V(-.026, -.150, -.010), a + V(-.018, -.235, -.022), a + V(-.004, -.310, -.034)], 'chest')
    lancia(b, M(-.150, .965, -.130), (-.42, .66, -.62), .40, 'spine')


SPECIE = {'cinghiale': cinghiale, 'cinghiale_ferro': cinghiale_ferro}
