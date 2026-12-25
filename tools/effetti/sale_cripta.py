#!/usr/bin/env python3
"""Le sale della Cripta delle Mille Lanterne, scolpite: «qui dormono tutti, tranne uno» (Blocco 35).

Il principe Shen giurò di non chiudere gli occhi finché le lanterne bruciavano, e le tiene accese: per questo chi dorme qui non si sveglia. Nei muri si aprono grandi occhi con la
palpebra che si abbassa; dentro, dove starebbe la pupilla, qualcuno dorme e regge un lume. La cera di mille anni è colata su tutto. Nell'ultima sala uno solo ha gli occhi aperti.

  python3 tools/effetti/sale_cripta.py --solo veglia --foto CARTELLA      un pezzo, con la foto (non scrive il file)
  python3 tools/effetti/sale_cripta.py --solo veglia,occhio --dentro      rifà quelli dentro il file che c'è già
  python3 tools/effetti/sale_cripta.py                                    tutto da capo (un quarto d'ora)

y in alto, metri veri. I pezzi da muro contano da dove comincia la stanza: z = 0 il filo della pianta, la faccia del muro a z = +0,15, le nicchie scavate fino a -0,58.
Escono godot/modelli/sale_cripta.glb e godot/script/sale_cripta_lumi.gd (dove stanno i lumi di ogni pezzo: servono allo shader e alle fiammelle).
"""
import argparse, functools, os, sys, time
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from sale_attrezzi import CARNE, CERA, LUCE, METALLO, PIETRA, STOFFA, VESTE, V, Forma, base, borchia, cuoci, curva, dentro_a, dito, fondi, foto, giro, impacca, leggi, liscio, pelle, piastre, posa, rumore, scrivi, solchi, spigola, spoglia, sposta, taglia, tornito, tubo, unite, uovo  # noqa: E402
import dormienti as D  # noqa: E402

RADICE = os.path.normpath(os.path.join(QUI, "..", ".."))
USCITA = os.path.join(RADICE, "godot", "modelli", "sale_cripta.glb")
LUMI_GD = os.path.join(RADICE, "godot", "script", "sale_cripta_lumi.gd")
UNO = np.eye(3)


# ------------------------------------------------------------------ chi mette insieme un pezzo
@functools.lru_cache(maxsize=None)
def _viso(chi, inquieto, triangoli):
    return D.viso_pelle(chi, inquieto, triangoli, 0.0036)


def _tieni(s, tipo):
    """Le mani a coppa col lume; "sola": la lanterna appesa, senza mani."""
    if tipo != "sola":
        D.mani(s, (0, 0, 0), 0.080)
    D.lanterna(s, (0, 0, 0), 0.080, 0.165, "esa" if tipo == "sola" else tipo)


@functools.lru_cache(maxsize=None)
def _mani_lume(tipo, triangoli):
    """Fatte a mano (`mani_fatte`, `lanterna_fatta`): `triangoli` dice solo se si guardano da vicino."""
    fini = triangoli > 700; l = D.lanterna_fatta(0.080, 0.165, "esa" if tipo == "sola" else tipo, lati=14 if fini else 10); return l if tipo == "sola" else unite(D.mani_fatte(0.080, CARNE, 5, 2 if fini else 1), l)


def tinte_lumi(c, centri):
    """A ogni lanterna la sua tinta: `centri` = [(x, y, z, a, b)…], a e b da 0 a 1 (lo shader: a scalda verso il rosso, b verso la giada)."""
    P = np.array([q[:3] for q in centri]); T = np.array([q[3:5] for q in centri]); m = c[2] == LUCE; c.append(np.zeros((len(m), 2)))
    if m.any():
        c[7][m] = T[((c[0][m][:, None] - P[None]) ** 2).sum(2).argmin(1)]
    return c


VISI = 1.7                                                # chi gioca passa rasente ai muri: i volti si guardano da due metri


class Lumi(list):
    """I lumi di un pezzo; `chi`: dove sta ognuno di quelli che ci dormono (x, y, z, scala; scala negativa = sdraiato): lo shader dà a ciascuno il suo mantello. `fiammelle`: gli stoppini (x, y, z, grossezza): le fiamme le disegna il gioco.
    `occhi`: dove stanno gli occhi aperti."""
    chi = (); fiammelle = (); occhi = ()


class Scena:
    """Un pezzo: la massa (`fa`, scolpita col passo grosso), chi ci dorme dentro, volti e mani scolpiti a parte e più fini, i lumi per cuocere la luce."""
    def __init__(self, fa=None):
        self.fa = fa; self.corpi = []; self.visi = []; self.mani = []; self.lumi = []; self.dopo = None; self.pronti = []; self.chi = []; self.sciolti = []; self.tardi = []; self.occhi = []; self.largo_occhi = 0.0; self.ombre = []     # `ombre`: forme che non si scolpiscono ma fermano la luce (quello che si è fatto a mano, detto alla buona)

    def dorme(self, dove, scala, chi="quieta", seme=0, yaw=0.0, china=24.0, piega=0.0, gira=0.0, pende=0.0, lume="esa", raggio=3.0, inquieto=0.0, triangoli=900, figura=D.in_piedi, sfera=((0, 0.92, 0), 1.06), **altro):
        """`pende`: quanto si appoggia di lato tutta la figura (gradi). `lume`: "esa", "tonda" o "" (le braccia sotto il mantello)."""
        b = (giro(1, yaw) @ giro(2, pende), V(*dove), scala); arg = dict(seme=seme, china=china, piega=piega, gira=gira, lume="mani" if lume else "", **altro)
        t, c = figura(Forma(np.zeros((1, 3)) + 60.0), **arg); self.corpi.append((lambda g: figura(g, **arg), b, sfera))
        self.visi.append((chi, inquieto, dentro_a(b, t), int(triangoli * VISI))); self.chi.append((dove[0], dove[1], dove[2], -scala if figura is D.sdraiata else scala))
        if lume:
            m = dentro_a(b, (UNO, c, 1.0)); self.mani.append((lume, m)); w = m[1] + m[0] @ V(0, 0.10, 0) * scala; self.lumi.append((w[0], w[1], w[2], raggio, 0.085 * scala))
        return self

    def massa(self, s):
        if self.fa:
            self.fa(s)
        for f, b, (c, r) in self.corpi:
            s.metti(f, b, c, r, 0.0)
        if self.dopo:
            self.dopo(s)

    def tutto(self, s):
        self.massa(s)
        for chi, inq, t, _ in self.visi:
            s.metti(lambda g: D.volto(g, chi, inq), t, (0, 0, 0), 0.17)
        for _, t, f in self.pronti:
            s.metti(f, t, (0, 0, 0), 0.17)
        for tipo, m in self.mani:
            s.metti(lambda g: _tieni(g, tipo), m, (0, 0.10, 0), 0.28)
        for f in self.ombre:
            f(s)

    def iridi(self, c):
        """Gli occhi aperti non hanno il colore di un lume: allo shader lo dicono le UV2 a uno."""
        if self.occhi:
            m = (c[2] == LUCE) & (c[5] < 0.9) & (np.min([np.linalg.norm(c[0] - V(*w), axis=1) for w in self.occhi], axis=0) < self.largo_occhi); c = c[:7] + [c[7] if len(c) > 7 else np.zeros((len(c[0]), 2))]; c[7][m] = 1.0
        return c

    def fatta(self, mn, mx, passo, triangoli, tieni=None, luce=(0.03, 0.08, 0.20), passo_luce=0.045, raggi=40, peso=None, mani=1000, aria=0.9, cotta=True, butta=None):
        t0 = time.time(); D.FIAMMELLE.clear(); butta = butta or ((lambda c: c[:, 2] < -0.72) if mn is BLOCCO[0] else None); q = pelle(self.massa, mn, mx, passo, int(triangoli * MAGRO), luce=luce, peso=peso, butta=butta)
        if tieni:
            q = taglia(q, tieni)
        for fa in self.tardi:
            self.sciolti += fa(self.tutto)
        pezzi = [q] + [sposta(_viso(chi, inq, tri), t) for chi, inq, t, tri in self.visi] + [sposta(_mani_lume(tipo, mani), m) for tipo, m in self.mani] + [sposta(k, t) for k, t, _ in self.pronti] + self.sciolti; q = unite(*pezzi); t1 = time.time()
        c = cuoci(q, self.tutto, self.lumi, mn, mx, passo_luce, raggi, aria) if cotta else q + [np.ones((len(q[0]), 2)) * V(1, 0)]
        print("   massa %d, in tutto %d triangoli; %.0f s la pelle, %.0f s la luce" % (len(pezzi[0][3]), len(q[3]), t1 - t0, time.time() - t1), flush=True)
        l = Lumi(self.lumi); l.chi = list(self.chi); l.fiammelle = [k + (r,) for k, r in D.FIAMMELLE.items()]; l.occhi = [tuple(w) for w in self.occhi]; return self.iridi(c), l


# ------------------------------------------------------------------ il muro che dorme: un occhio nella pietra, con la palpebra che si abbassa
W, HB, FONDO = 2.25, 5.0, -0.58                          # mezza larghezza e altezza di una campata scolpita, fondo della nicchia


def _campo(fa, p):
    g = Forma(p); fa(g); return g.d


def coltre(s, su, da, a, gocce, davanti, c, r, sp=0.050, k=0.060, fascia=0.09, dietro=-0.34, seme=0, unione=0.13, storta=0.05, labbro=0.045, piega=None, sopra=None):
    """Cera che trabocca da un orlo (`su(x)`, da `da` ad `a`) e scende sulla pietra: una pelle continua e tonda, spessa `sp`, che finisce a festoni. `gocce` = [(x, mezza larghezza, fin dove scende)…].
    Su che cosa cola: `sopra`, la forma stessa (la cera ne segue ogni gradino), oppure `davanti(x, y)`, dov'è la sua faccia. `piega`: i punti → (lungo l'orlo, altezza, in fuori), quando l'orlo gira
    attorno a qualcosa. Mai pezzi staccati: grumi e bastoncini, da lontano, parevano ossa."""
    g = np.random.RandomState(seme + 40); fasi = g.uniform(0, 6.28, len(gocce)); alti = [float(np.asarray(su(np.array([x]))).reshape(-1)[0]) for x, *_ in gocce]
    def campo(p):
        x, y, z = (p if piega is None else piega(p)).T; q = su(x); onda = 0.5 + 0.5 * np.sin(x * 5.1 + seme) * np.sin(x * 2.3 + seme * 1.7); gonfio = np.zeros(len(p))
        d = np.maximum(np.maximum(y - q - labbro, q - fascia * (0.6 + 0.8 * onda) - y), np.maximum(da - x, x - a))
        for (xj, rj, fino), fj, q0 in zip(gocce, fasi, alti):
            cy = np.clip(y, fino + rj, max(q0, fino + rj)); w = np.clip((q0 - cy) / max(q0 - fino, 0.05), 0, 1); xc = xj + storta * np.sin(fj + cy * 2.6) * np.sqrt(w)
            d = fondi(d, np.hypot(x - xc, y - cy) - rj * (0.70 + 0.75 * (1 - w) ** 3 + 0.36 * w ** 6), unione); gonfio += np.exp(-((x - xc) / rj) ** 2) * (0.35 + 0.65 * np.exp(-((y - fino - rj * 0.95) / (rj * 1.15)) ** 2))
        fuori = z - davanti(x, y) if sopra is None else _campo(sopra, p)
        return np.maximum(-fondi(-d, -(fuori - sp * (0.72 + 0.75 * np.minimum(gonfio, 1.0))), k), dietro - z) * 0.8
    s.piu(campo, c, r, 0.02, CERA)


class Occhio:
    """`a` mezza larghezza, `yc` dove stanno gli angoli, `hu` e `hl` quanto sale e quanto scende, `cala` quanto resta aperto (1 = spalancato)."""
    def __init__(self, a=1.80, yc=1.45, hu=2.75, hl=1.05, cala=0.76, seme=0, forte=1.0, orlo="pietra"):
        """`orlo`: di che è fatto il margine della palpebra ("pietra", "bronzo", "rami")."""
        self.a, self.yc, self.hu, self.hl, self.cala, self.seme, self.forte, self.orlo = a, yc, hu, hl, cala, seme, forte, orlo; g = np.random.RandomState(seme + 11); self.grumi = []; x = -a * 0.90
        while x < a * 0.88:                                                              # dove la cera si è fermata sul margine: grumi piccoli, mai a passo uguale, e da ognuno qualche goccia
            largo = g.uniform(0.055, 0.135); self.grumi.append((x, largo, [(x + g.uniform(-0.8, 0.8) * largo, (g.uniform(0.05, 0.16) + 0.34 * g.rand() ** 4) * (0.65 + 0.6 * abs(x / a)), g.uniform(0.013, 0.022)) for _ in range(1 + int(largo * 16 * g.rand() + 0.5))])); x += largo + g.uniform(0.08, 0.40)

    def su(self, x, quanto=1.0):
        return self.yc + self.hu * quanto * (1 - np.minimum(np.abs(x) / self.a, 1.6) ** 2.1)

    def giu(self, x):
        return self.yc - self.hl * (1 - np.minimum(np.abs(x) / self.a, 1.6) ** 2.1)

    def bordo(self, x, y):
        u = np.minimum(np.abs(x) / self.a, 1.6) ** 1.1 * 2.1 / self.a
        return np.maximum((y - self.su(x)) / np.sqrt(1 + (self.hu * u) ** 2), (self.giu(x) - y) / np.sqrt(1 + (self.hl * u) ** 2))

    def rilievo(self, x, y):
        """La pietra attorno come la pelle attorno a un occhio: l'orlo, la piega, il sopracciglio, la borsa di sotto; ai lati si spegne nel muro liscio."""
        d = self.bordo(x, y); su = liscio(-0.2, 0.5, y - self.yc - 0.15 * np.abs(x)); g = lambda c, l: np.exp(-((d - c) / l) ** 2)
        storto = 0.05 * (rumore(np.stack([x * 1.3, y * 1.3, np.zeros_like(x)], 1), 1.0, self.seme) - 0.5)
        h = 0.12 * g(0.075, 0.080) + su * (0.085 * g(0.33 + storto, 0.085) - 0.030 * g(0.21, 0.05) + 0.17 * self.forte * g(0.64 + storto * 1.5, 0.125)) + (1 - su) * (0.055 * g(0.30 + storto, 0.10) + 0.030 * g(0.56, 0.12))
        return h * liscio(W - 0.02, W - 0.42, np.abs(x)) + 0.012 * (rumore(np.stack([x * 2.6, y * 2.6, np.zeros_like(x) + 4], 1), 1.0, self.seme + 5) - 0.5)

    def muro(self, s):
        def pieno(p):
            x, y, z = p.T; q = np.abs(x) < W + 0.3
            z0 = 0.15 + np.where(q, self.rilievo(x, y), 0) + 0.10 * liscio(0.46, 0.34, y)
            return np.maximum.reduce([(z - z0) * 0.80, np.abs(x) - W, y - HB, -0.10 - y, -0.80 - z])
        s.piu(pieno, (0, HB / 2, -0.2), 3.0, 0, PIETRA)
        def cavo(p):
            x, y, z = p.T; return -fondi(-self.bordo(x, y), z - FONDO, 0.34)
        s.meno(cavo, (0, self.yc + 0.8, -0.1), 2.6, 0.05)
        # la palpebra: un guscio tondo che scende dall'arco e si ferma sul margine, orlato di bronzo
        zc, rz, zeta = -0.46, 0.98, self.zeta
        def palpebra(p):
            x, y, z = p.T; w = np.stack([x / (self.a * 1.04), (y - self.yc) / (self.hu * 1.06), (z - zc) / rz], 1); k = np.linalg.norm(w, axis=1); gr = np.linalg.norm(w / V(self.a * 1.04, self.hu * 1.06, rz), axis=1)
            return np.maximum(np.abs(k * (k - 1) / np.maximum(gr, 1e-6)) - 0.055, (self.su(x, self.cala) - y) * 0.8)
        s.piu(palpebra, (0, self.yc + self.hu * 0.6, -0.1), 2.35, 0.05, PIETRA)
        xx = np.linspace(-self.a * 0.97, self.a * 0.97, 17); yy = self.su(xx, self.cala); zz = np.maximum(zeta(xx, yy), 0.02) + 0.012
        if self.orlo == "bronzo":
            s.cat([(a, b, c) for a, b, c in zip(xx, yy, zz)], [0.024 + 0.020 * (1 - abs(a / self.a) ** 3) for a in xx], 0.012, METALLO)
        else:                                                                            # la pietra stessa, che si ingrossa come il margine di una palpebra vera
            s.cat([(a, b + 0.02, c - 0.01) for a, b, c in zip(xx, yy, zz)], [0.040 + 0.045 * (1 - abs(a / self.a) ** 3) for a in xx], 0.09, PIETRA)

    def pende(self, x):
        """Di quanti gradi sale il margine in quel punto."""
        return float(np.degrees(np.arctan2(self.su(x + 0.02, self.cala) - self.su(x - 0.02, self.cala), 0.04)))

    def margine(self, x):
        """Il davanti del margine, da dove pendono le gocce."""
        y = float(self.su(x, self.cala)); return V(x, y, max(float(self.zeta(x, y)), 0.02) + 0.012 + (0.024 + 0.030 * (1 - min(abs(x / self.a), 1.0) ** 3)) * 0.8)

    def ciglia(self, tutto=None):
        """Le ciglia: le gocce di cera rapprese sotto il margine, sottili, che finiscono tonde. E se il margine è di rami, i rami: tre che si sono intrecciati, coi germogli."""
        pelli = []; g = np.random.RandomState(self.seme + 31)
        for _, _, gocce in self.grumi:
            for x, lungo, r in gocce:
                q = self.margine(x); w = 0.10 * lungo * np.sin(x * 37); pelli.append(tubo([tuple(q + V(0, 0.025, -0.006)), tuple(q + V(w * 0.2, -lungo * 0.30, 0.008)), tuple(q + V(w * 0.7, -lungo * 0.74, 0.004)), tuple(q + V(w, -lungo, 0.002)), tuple(q + V(w, -lungo - r * 1.3, 0.002))], [r * 2.6, r * 1.10, r * 0.60, r * 1.08, r * 0.25], CERA, 6, 2))
        if self.orlo == "rami":
            xx = np.linspace(-self.a * 1.02, self.a * 1.02, 34)
            for j in range(3):
                q, r = [], []
                for i, x in enumerate(xx):
                    m = self.margine(np.clip(x, -self.a, self.a)); an = np.radians(self.pende(np.clip(x, -self.a * 0.98, self.a * 0.98))); f = j * 2.09 + i * 0.55 + 0.5 * np.sin(i * 0.7 + j); R = 0.040 + 0.010 * np.sin(i * 0.9 + 2 * j); q.append(V(x, m[1], m[2] - 0.012) + V(-np.sin(an), np.cos(an), 0) * R * np.cos(f) + V(0, 0, 1) * R * np.sin(f)); r.append(0.032 - 0.010 * abs(x / self.a) + 0.004 * np.sin(i * 1.7 + j))
                pelli.append(tubo(q, r, PIETRA, 6, 1, 0.75))
            for i in range(11):
                x = self.a * (-0.88 + 0.176 * i + g.uniform(-0.05, 0.05)); m = self.margine(x); su = 1 if g.rand() < 0.7 else -1; di = g.choice((-1, 1)); l = g.uniform(0.13, 0.26); p1 = m + V(di * l * 0.55, su * l * 0.30, 0.02); p2 = m + V(di * l * 0.85, su * l * 0.85, 0.035)
                pelli += [tubo([tuple(m), tuple(p1), tuple(p2)], [0.020, 0.013, 0.006], PIETRA, 5, 2, 0.8), tubo([tuple(p2 - V(0, su * 0.012, 0)), tuple(p2 + V(di * 0.004, su * 0.018, 0)), tuple(p2 + V(di * 0.010, su * 0.055, 0))], [0.006, 0.019, 0.003], METALLO, 6, 2, 0.9)]
        return pelli

    def zeta(self, x, y):
        """Quanto viene avanti la palpebra di sopra."""
        return -0.46 + 0.98 * np.sqrt(np.clip(1 - (x / (self.a * 1.04)) ** 2 - ((y - self.yc) / (self.hu * 1.06)) ** 2, 0.0, 1))

    def giostrina(self, tutto=None):
        """Sopra una culla: campanelle, gocce e dischetti di bronzo appesi al margine con un filo, uno più lungo dell'altro."""
        pelli = []; g = np.random.RandomState(self.seme + 57)
        for i, x in enumerate(np.linspace(-0.62, 0.62, 7) * self.a):
            x = x + g.uniform(-0.04, 0.04); q = self.margine(x); l = g.uniform(0.20, 0.34) + 0.16 * (1 - abs(x / self.a)); r = g.uniform(0.042, 0.056); f = q + V(0, -l, -0.02); pelli.append(tubo([tuple(q), tuple(f)], [0.0055, 0.0055], METALLO, 4, 1))
            alti, larghi = (((0.0, 0.12, 0.60, 1.15, 1.45, 1.50, 1.30), (0.10, 0.45, 0.62, 0.78, 1.05, 0.98, 0.10)), ((0.0, 0.25, 0.80, 1.25, 1.55), (0.08, 0.42, 0.80, 0.55, 0.05)), ((0.0, 0.10, 0.20, 0.34, 0.44), (0.08, 0.95, 1.05, 0.95, 0.08)))[i % 3]
            pelli.append(tubo([tuple(f - V(0, h * r, 0)) for h in alti], [w * r for w in larghi], METALLO, 9, 1, 0.9))
            if i % 3 == 0:
                pelli.append(tubo([tuple(f - V(0, r * 1.3, 0)), tuple(f - V(0, r * 1.7, 0)), tuple(f - V(0, r * 2.0, 0))], [0.004, 0.013, 0.003], METALLO, 5, 1))
        return pelli

    def davanti(self, x, y):
        """Dove sta la faccia della pietra (z)."""
        return 0.15 + self.rilievo(x, y) + 0.10 * liscio(0.46, 0.34, y)

    def fili(self, quanti, salta=lambda x: False):
        """Fili di cera sottili che scendono dalla palpebra di sotto e seguono la pietra, ognuno con la sua goccia."""
        def fa(tutto):
            g = np.random.RandomState(self.seme + 77); pelli = []
            for x in np.linspace(-0.88, 0.88, quanti) * self.a + g.uniform(-0.09, 0.09, quanti):
                y0 = float(self.giu(np.array([x]))[0]) - 0.03; l = min(0.14 + 0.62 * g.rand() ** 2.0, y0 - 0.04); r = g.uniform(0.011, 0.019)
                if l < 0.10 or salta(x):
                    continue
                y = y0 + 0.05 - (l + 0.05) * np.linspace(0, 1, 8); q = posa(tutto, np.stack([x + 0.014 * np.sin(y * 15 + x * 9), y, 0 * y + 0.9], 1), (0, 0, -1), 0.3, 70)
                if (q[:, 2] > 0.85).any() or np.abs(np.diff(q[:, 2])).max() > 0.16:
                    continue
                pelli.append(tubo(q + V(0, 0, r * 0.30), [r * k for k in (2.3, 1.30, 0.95, 0.80, 0.75, 0.90, 1.35, 0.45)], CERA, 6, 1))
            return pelli
        return fa

    def lacrime(self, s, da, a, gocce, letto=None, terra=True, fina=1.0):
        """La cera che trabocca dalla palpebra di sotto: `gocce` = [(x, larga, fin dove scende)…]; quelle che arrivano a terra fanno una pozza. `letto(s)`: quello che sporge dalla nicchia, e su cui cola."""
        def pietra(g):
            self.muro(g)
            if letto:
                letto(g)
        coltre(s, self.giu, da, a, gocce, None, ((da + a) / 2, self.yc - self.hl * 0.7, 0.05), (a - da) / 2 + 1.3, seme=self.seme, fascia=0.09 * fina, unione=0.12 * fina ** 2, labbro=0.10, sopra=pietra, sp=0.050 * fina)
        if terra:
            for x, r, fino in gocce:
                if fino < 0.05:
                    s.ell((x, 0.0, 0.29), (r * 2.4, 0.050, 0.17), 0.10, CERA, onda=lambda p: 0.012 * np.cos(np.arctan2(p[:, 0] - x, p[:, 2] - 0.29) * 5 + self.seme))


def _muro_pulito(c, n):
    """Il retro, i fianchi, il sotto e il sopra stanno dentro gli altri pezzi: via."""
    return ~((c[:, 2] < -0.72) | ((np.abs(c[:, 0]) > W - 0.05) & (np.abs(n[:, 0]) > 0.75)) | ((c[:, 1] > HB - 0.05) & (n[:, 1] > 0.75)) | ((c[:, 1] < 0.02) & (n[:, 1] < -0.5)))


BLOCCO = ((-W - 0.06, -0.14, -0.86), (W + 0.06, HB + 0.06, 0.74))


def veglia(I=0.0):
    """Tre che si sono addormentati in piedi, appoggiati uno all'altro: chi sta in mezzo regge il lume per tutti. `I`: quanto è inquieto il sonno (0-1), qui e nelle altre: la palpebra di
    pietra si alza, le ciglia si aggrottano, la testa ricade."""
    o = Occhio(seme=1, cala=0.76 + 0.09 * I, orlo="pietra")
    def fa(s):
        o.muro(s); s.sca((0, 0.10, -0.22), (1.75, 0.34, 0.42), 0.12, 0.10, CERA, onda=lambda p: 0.05 * (rumore(p * 3.0, 1.0, 3) - 0.5)); o.lacrime(s, -1.42, 1.50, [(-1.34, 0.050, 0.86), (-1.16, 0.060, 0.34), (-1.02, 0.075, 0.0), (-0.86, 0.085, 0.0), (-0.70, 0.060, 0.16), (-0.42, 0.050, 0.30), (-0.08, 0.060, 0.20), (0.24, 0.050, 0.30), (0.56, 0.065, 0.14), (0.84, 0.050, 0.44), (1.10, 0.075, 0.36), (1.32, 0.050, 0.74)])
    q = Scena(fa)
    q.dorme((0.10, 0.40, -0.10), 1.60, "quieta", 2, yaw=-4 + 6 * I, china=27 - 12 * I, piega=7 + 9 * I, fondo=0.66, raggio=3.6, inquieto=I)
    q.dorme((0.98, 0.40, -0.14), 1.44, "forte", 5, yaw=-20, china=22 + 8 * I, piega=24, pende=7, lume="", fondo=0.62, largo=0.98, inquieto=I)
    q.dorme((-0.80, 0.42, -0.02), 1.02, "bimbo", 8, yaw=20, china=16, piega=-22, pende=-6, lume="", fondo=0.72, triangoli=800, inquieto=I * 0.7)
    q.tardi += [o.ciglia, o.fili(11)]
    return q.fatta(*BLOCCO, 0.024, 8800, _muro_pulito)


def giaciglio(I=0.0):
    """L'occhio largo: chi dorme è sdraiato fra le palpebre, e la coperta scende sul muro come una lacrima."""
    o = Occhio(a=2.04, yc=1.70, hu=1.90, hl=0.72, cala=0.66 + 0.10 * I, seme=4, orlo="rami")
    def fa(s):
        letto = lambda g: g.sca((0, 0.72, -0.22), (1.85, 0.42, 0.46), 0.10, 0.06, PIETRA)
        o.muro(s); letto(s); o.lacrime(s, -1.86, -1.16, [(-1.74, 0.036, 1.22), (-1.54, 0.046, 0.72), (-1.30, 0.036, 1.04)], letto, fina=0.72); o.lacrime(s, 1.24, 1.86, [(1.34, 0.036, 1.00), (1.58, 0.046, 0.84), (1.78, 0.034, 1.24)], letto, fina=0.72)
        for x, z, h, r in ((1.72, 0.06, 0.20, 0.055), (1.80, -0.12, 0.13, 0.050), (-1.80, -0.02, 0.24, 0.060)):
            D.candela(s, (x, 1.36, z), h, r, seme=x * 9)
    q = Scena(fa); q.dorme((0.06, 1.12, -0.09), 1.84, "quieta", 6, lume="tonda", raggio=3.6, china=6 + 10 * I, inquieto=I, triangoli=1200, figura=D.sdraiata, sfera=((0.0, 0.0, 0.05), 1.10), cade=0.50, telo=(-0.44, 0.78)); q.tardi += [o.ciglia, o.fili(9, lambda x: -0.95 < x < 1.45)]
    return q.fatta(*BLOCCO, 0.024, 8800, _muro_pulito)


def montagna(I=0.0):
    """Una sola, enorme, seduta: il mantello come una montagna, la cera sulle spalle e sulle ginocchia, i ceri accesi addosso."""
    o = Occhio(a=1.84, yc=1.35, hu=2.85, hl=0.98, cala=0.78 + 0.08 * I, seme=9, orlo="bronzo"); info = {}
    def fa(s):
        letto = lambda g: g.sca((0, 0.08, -0.20), (1.75, 0.34, 0.44), 0.12, 0.10, PIETRA)
        o.muro(s); letto(s); o.lacrime(s, -1.50, 1.46, [(-1.36, 0.050, 0.82), (-1.14, 0.060, 0.50), (-0.86, 0.065, 0.26), (-0.55, 0.050, 0.32), (-0.20, 0.060, 0.18), (0.12, 0.050, 0.28), (0.42, 0.060, 0.16), (0.64, 0.070, 0.0), (0.80, 0.085, 0.0), (0.98, 0.060, 0.20), (1.26, 0.060, 0.54)], letto)
    q = Scena(fa); q.dorme((0, 0.40, -0.30), 2.22, "forte", 3, china=30 - 16 * I, piega=-5 - 11 * I, inquieto=I, raggio=3.8, triangoli=1500, figura=D.seduta, sfera=((0, 0.60, 0.05), 1.06), fondo=0.52, largo=0.94)
    def ceri(s):
        if "su" not in info:
            corpo = lambda g: g.metti(q.corpi[0][0], q.corpi[0][1], *q.corpi[0][2]); giu = [(-0.60, 2.6, -0.26), (-0.82, 2.4, -0.16), (0.58, 2.6, -0.28), (0.80, 2.4, -0.18), (1.02, 2.0, -0.10), (-1.10, 1.6, -0.08), (1.24, 1.6, -0.06)]
            info["su"] = posa(corpo, giu, (0, -1, 0), 1.0)
        for j, (w, h, r) in enumerate(zip(info["su"], (0.26, 0.16, 0.30, 0.20, 0.12, 0.18, 0.14), (0.055, 0.050, 0.058, 0.052, 0.046, 0.055, 0.050))):
            D.candela(s, tuple(w - V(0, 0.03, 0)), h, r, seme=j * 1.9, k=0.03); s.ell(tuple(w - V(0, 0.02, 0)), (r * 2.2, 0.045, r * 2.0), 0.05, CERA)
            s.cat([tuple(w + V(0.02 * j - 0.05, 0, r)), tuple(w + V(0.02 * j - 0.05, -0.16, r + 0.05)), tuple(w + V(0.02 * j - 0.06, -0.34 - 0.05 * (j % 3), r + 0.085))], [r * 0.7, r * 0.5, r * 0.62], 0.04, CERA)
    q.dopo = ceri; q.tardi += [o.ciglia, o.fili(11)]
    return q.fatta(*BLOCCO, 0.024, 9400, _muro_pulito)


def culla(I=0.0):
    """Due in piedi, e un bimbo in braccio: chi lo tiene si è addormentata cantando, chi le sta accanto le ha posato la testa sulla testa e regge il lume."""
    o = Occhio(a=1.78, yc=1.50, hu=2.70, hl=1.08, cala=0.78 + 0.08 * I, seme=15, orlo="pietra")
    def fa(s):
        o.muro(s); s.sca((0, 0.10, -0.22), (1.75, 0.34, 0.42), 0.12, 0.10, CERA, onda=lambda p: 0.05 * (rumore(p * 3.0, 1.0, 7) - 0.5)); o.lacrime(s, -1.48, 1.40, [(-1.30, 0.050, 0.74), (-1.05, 0.060, 0.40), (-0.78, 0.055, 0.28), (-0.46, 0.060, 0.18), (-0.15, 0.050, 0.32), (0.14, 0.060, 0.16), (0.36, 0.055, 0.22), (0.52, 0.070, 0.0), (0.68, 0.085, 0.0), (0.86, 0.060, 0.24), (1.02, 0.050, 0.48), (1.20, 0.055, 0.66)])
        s.metti(lambda g: (g.ell((0.015, 1.150, 0.215), (0.185, 0.235, 0.150), 0, VESTE, gira=giro(2, 16), onda=lambda p: 0.007 * np.cos(p[:, 1] * 50 + p[:, 0] * 30)),
                           g.cur([(-0.20, 1.02, 0.10), (-0.02, 0.985, 0.335), (0.17, 1.030, 0.235)], [0.075, 0.066, 0.050], 0.02, STOFFA, onda=lambda p: 0.006 * np.cos(p[:, 0] * 60)), g.cur([(0.25, 1.12, 0.05), (0.20, 1.14, 0.285), (0.03, 1.200, 0.355)], [0.075, 0.060, 0.044], 0.02, STOFFA, onda=lambda p: 0.006 * np.cos(p[:, 1] * 60))), (giro(1, 14) @ giro(2, -4), V(-0.55, 0.40, -0.10), 1.50), (0, 1.10, 0.2), 0.50, 0.0)
    q = Scena(fa)
    q.dorme((0.62, 0.40, -0.12), 1.62, "vecchio", 12, yaw=-12, china=24, piega=20, pende=3, fondo=0.64, raggio=3.6, lume="tonda", inquieto=I)
    q.dorme((-0.55, 0.40, -0.10), 1.50, "quieta", 21, yaw=14, china=25, piega=-13, pende=-4, lume="", fondo=0.66, inquieto=I * 0.6)
    R = giro(1, 14) @ giro(2, -4); t = (R @ giro(1, 20) @ giro(2, -30) @ giro(0, 8), V(-0.55, 0.40, -0.10) + R @ (V(-0.075, 1.395, 0.285) * 1.50), 1.50 * 0.66)
    q.visi.append(("bimbo", 0, t, 700)); q.corpi.append((lambda g: D.il_cappuccio(g, 4), t, ((0, 0.02, -0.03), 0.23))); q.tardi += [o.ciglia, o.giostrina, o.fili(10)]
    return q.fatta(*BLOCCO, 0.024, 6200, _muro_pulito)


MAGRO = 1.0


def _inquieta(fa):
    """Le stesse nicchie nell'ultima sala, dove il sonno è agitato: più leggere, che là si guarda il gigante."""
    def magra():
        global MAGRO
        MAGRO = 0.62
        try:
            return fa(1.0)
        finally:
            MAGRO = 1.0
    return magra


veglia_i, giaciglio_i, montagna_i, culla_i = (_inquieta(f) for f in (veglia, giaciglio, montagna, culla))


# ------------------------------------------------------------------ il resto del muro: lesene, cornice, gru
def _goccia(s, x, y, z, r, lungo, k=0.03, m=CERA):
    """Una colata che scende da un orlo: nasce da una chiazza, e finisce tonda."""
    s.ell((x, y + r * 0.15, z - r * 0.7), (r * 2.9, r * 0.85, r * 1.9), k, m)
    s.cat([(x, y, z), (x, y - lungo * 0.35, z + r * 0.3), (x, y - lungo * 0.72, z + r * 0.2), (x, y - lungo, z + r * 0.1)], [r * 1.25, r, r * 0.55, r * 0.80], k, m, dentro=r * 0.4)


def _cero(s, x, z, r, y0, h, seme=0, colate=7, k=0.045):
    """Un cero vero: tondo, appena più largo in basso, la cima consumata a coppa, le colate che scendono a lunghezze diverse e finiscono in una goccia."""
    g = np.random.RandomState(seme); al = np.sort(g.uniform(-np.pi, np.pi, colate)); fin = h - (h - y0) * np.clip(g.uniform(0.12, 1.05, colate) ** 1.3, 0.10, 1.0); lar = g.uniform(0.17, 0.32, colate); w = g.uniform(0, 6.28)
    def f(p):
        a = np.arctan2(p[:, 0] - x, p[:, 2] - z); y = p[:, 1]; d = np.hypot(p[:, 0] - x, p[:, 2] - z); gr = r * (1.0 + 0.13 * np.clip((h - y) / max(h - y0, 0.1), 0, 1)) + 0.006 * np.cos(a * 3 + y * 2.0 + w); su = np.zeros(len(p))
        for aj, fj, lj in zip(al, fin, lar):
            t = np.angle(np.exp(1j * (a - aj - 0.10 * np.sin(y * 2.1 + aj * 5)))); gi = liscio(fj - 0.02, fj + 0.09, y); su = np.maximum(su, np.exp(-(t / lj) ** 2) * gi * (0.62 + 0.38 * liscio(h - 0.8, h, y)) + 0.55 * np.exp(-(t / (lj * 1.15)) ** 2 - ((y - fj - 0.05) / 0.055) ** 2))
        cima = y - h - 0.045 * np.cos(a - w) * np.minimum(d / r, 1.0) - 0.03 * np.exp(-((d - r * 0.9) / (r * 0.30)) ** 2) + 0.16 * np.exp(-(d / (r * 0.62)) ** 2)
        return np.maximum(np.maximum(d - gr - 0.30 * r ** 0.8 * 0.55 * su, y0 - y), cima) * 0.72
    s.piu(f, (x, (y0 + h) / 2, z), (h - y0) / 2 + 0.25, k, CERA)


def _fascetta(y, a=0.415, h=0.055, z=0.186):
    """Una reggetta piatta attorno al montante."""
    p = V((-a, y - h, 0.0), (-a, y - h, z), (a, y - h, z), (a, y - h, 0.0), (-a, y + h, 0.0), (-a, y + h, z), (a, y + h, z), (a, y + h, 0.0)); q, n, f = [], [], []
    for i, j, m in ((0, 1, (-1, 0, 0.2)), (1, 2, (0, 0, 1)), (2, 3, (1, 0, 0.2))):
        k = len(q); q += [p[i], p[j], p[4 + j], p[4 + i]]; n += [V(*m) / np.linalg.norm(m)] * 4; f += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    k = len(q); q += [p[5], p[6], V(a, y + h, z - 0.04), V(-a, y + h, z - 0.04)]; n += [V(0, 1, 0)] * 4; f += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
    return [np.array(q), np.array(n), np.full(len(q), METALLO), np.array(f, np.int64), np.full(len(q), 0.75), np.full(len(q), 0.45)]


GRU = V(0.0, 2.36, 0.47)                                  # dove sta la gru sulla sua lesena (la stessa misura sta in sale_cripta.gd)


def _lesena(ceri, seme):
    """Fra un occhio e l'altro: un cero alto quasi quanto il muro, nel suo candeliere di bronzo; in mille anni ne è colata tanta da coprire il piedistallo. `ceri` = [(x, z, raggio, cima)…], il primo è acceso.
    Senza ceri: il montante nudo, con la cera caduta dalla ciotola della gru che ci dorme davanti."""
    def fa(s):
        s.sca((0, 2.5, -0.16), (0.40, 2.55, 0.33), 0.03, 0, PIETRA); s.sca((0, 0.20, 0.0), (0.45, 0.21, 0.42), 0.04, 0.02, PIETRA); s.sca((0, 4.86, 0.0), (0.46, 0.15, 0.42), 0.05, 0.02, PIETRA); s.sca((0, 4.62, -0.03), (0.38, 0.10, 0.32), 0.07, 0.04, PIETRA)
        if ceri:
            s.piu(lambda p: np.maximum(np.hypot(p[:, 0], (p[:, 2] - 0.16) * 1.12) - np.interp(p[:, 1], [0.40, 0.46, 0.52, 0.60, 0.66, 0.70], [0.300, 0.250, 0.215, 0.265, 0.330, 0.342]) - 0.012 * np.cos(np.arctan2(p[:, 0], p[:, 2] - 0.16) * 14) * liscio(0.56, 0.66, p[:, 1]), np.abs(p[:, 1] - 0.55) - 0.155) * 0.75, (0, 0.55, 0.16), 0.42, 0.012, METALLO)
            s.ane((0, 0.705, 0.16), 1, 0.338, 0.022, 0.006, METALLO, sch=1.0)
        else:
            coltre(s, lambda x: 1.98 - 0.5 * x * x, -0.21, 0.21, [(-0.15, 0.042, 1.40), (-0.02, 0.055, 0.86), (0.13, 0.040, 1.58)], lambda x, y: 0.17 + 0 * x, (0, 1.5, 0.2), 0.75, sp=0.034, k=0.05, fascia=0.06, dietro=0.10, seme=seme, unione=0.06, storta=0.03); s.ell((-0.02, 0.43, 0.24), (0.24, 0.060, 0.13), 0.08, CERA)
        for j, (x, z, r, h) in enumerate(ceri):
            _cero(s, x, z, r, 0.66, h, seme + j * 7, colate=9 if j == 0 else 5)
        g = np.random.RandomState(seme); coltre(s, lambda x: (0.72 if ceri else 0.45) + 0 * x, -0.34, 0.34, [(-0.27, 0.060, 0.20), (-0.09, 0.095, 0.0), (0.07, 0.070, 0.14), (0.20, 0.060, 0.26), (0.30, 0.070, 0.06)] if seme % 2 else [(-0.29, 0.070, 0.08), (-0.16, 0.060, 0.24), (0.00, 0.070, 0.16), (0.15, 0.095, 0.0), (0.29, 0.060, 0.22)], lambda x, y: np.where(y > 0.42, 0.42 - 0.9 * x * x, 0.425), (0, 0.4, 0.3), 0.66, sp=0.032, k=0.05, fascia=0.15, dietro=0.05, seme=seme, unione=0.11, storta=0.02)
    q = Scena(fa); x, z, r, h = ceri[0] if ceri else (GRU[0] - 0.06, GRU[2] + 0.05, 0, GRU[1] + 1.04); q.lumi.append((x, h + 0.16, z, 2.9, 0.06))
    for y in (1.00, 4.22):                                                                # le fasce di ferro battuto, coi chiodi
        q.sciolti.append(_fascetta(y)); q.sciolti += [borchia((bx, y + 0.004 * j, 0.186), (0, 0, 1), 0.026, METALLO) for j, bx in enumerate((-0.33, -0.20, 0.21, 0.34) if y < 2 else (-0.33, -0.20, -0.02, 0.18, 0.33))]
    c, l = q.fatta((-0.56, -0.05, -0.30), (0.56, 5.06, 0.62), 0.0185, 3300 if ceri else 1700, lambda c, n: ~((c[:, 2] < 0.10) & (np.abs(n[:, 0]) < 0.7)) & (c[:, 1] > 0.004) & ~((c[:, 1] > 4.99) & (n[:, 1] > 0.7)), luce=(0.02, 0.05, 0.14), passo_luce=0.035)
    l.fiammelle = [(x, h - 0.06, z, r) for x, z, r, h in ceri[:1]]; return c, l


def lesena_a():
    return _lesena([(0.0, 0.20, 0.175, 3.62), (-0.235, 0.20, 0.090, 2.20), (0.225, 0.24, 0.078, 1.42)], 5)


def lesena_b():
    return _lesena([(0.05, 0.20, 0.160, 2.72), (-0.20, 0.17, 0.120, 3.30), (0.26, 0.23, 0.070, 1.15), (-0.04, 0.35, 0.062, 1.02)], 12)


def lesena_c():
    return _lesena([], 9)


def cornice():
    """Sopra gli occhi, lungo tutto il muro: una fascia di palpebre chiuse, di bronzo, sotto una gronda da cui cola la cera. Larga tre metri: i due capi si continuano."""
    def fa(s):
        s.piu(lambda p: np.maximum(np.abs(p[:, 1] - 0.30) - 0.30, p[:, 2] - 0.20), (0, 0.3, 0), 1.75, 0, PIETRA)
        s.cat([(-1.8, 0.02, 0.21), (1.8, 0.02, 0.21)], [0.050, 0.050], 0.015, PIETRA); s.piu(lambda p: np.maximum(np.abs(p[:, 1] - 0.58) - 0.075, p[:, 2] - 0.36 + 0.5 * np.abs(p[:, 1] - 0.62)), (0, 0.58, 0), 1.75, 0.02, PIETRA)
        for i in range(5):
            x = -1.2 + 0.6 * i; g = np.radians(np.linspace(-62, 62, 7)); s.cat([(x + 0.235 * np.sin(a), 0.415 - 0.20 * np.cos(a), 0.205 + 0.03 * np.cos(a)) for a in g], [0.008, 0.017, 0.023, 0.026, 0.023, 0.017, 0.008], 0.004, METALLO)
            s.ell((x, 0.345, 0.185), (0.185, 0.105, 0.050), 0.02, PIETRA)
            for a in (-44, -22, 0, 22, 44):
                w = np.radians(a); u = V(x + 0.235 * np.sin(w), 0.415 - 0.20 * np.cos(w), 0.232); s.cap(tuple(u), tuple(u + V(np.sin(w) * 0.052, -0.050 * np.cos(w), 0.006)), 0.013, 0.007, 0.004, METALLO)
        coltre(s, lambda x: 0.63 + 0 * x, -1.8, 1.8, [(-1.36, 0.045, 0.40), (-1.10, 0.070, 0.12), (-0.92, 0.040, 0.36), (-0.46, 0.055, 0.30), (-0.20, 0.038, 0.42), (0.16, 0.066, 0.20), (0.36, 0.042, 0.36), (0.86, 0.050, 0.38), (1.08, 0.040, 0.22), (1.30, 0.060, 0.42)], lambda x, y: np.where(y > 0.54, 0.36 - 0.5 * np.abs(y - 0.62), 0.315), (0, 0.45, 0.25), 1.9, sp=0.024, k=0.040, fascia=0.10, dietro=0.23, seme=3, unione=0.09, storta=0.02, labbro=0.05)
    q = Scena(fa); return q.fatta((-1.5, -0.10, -0.02), (1.5, 0.74, 0.46), 0.0165, 2300, lambda c, n: ~((np.abs(c[:, 0]) > 1.46) & (np.abs(n[:, 0]) > 0.7)) & (c[:, 2] > 0.06), cotta=False, luce=(0.012, 0.03, 0.08))


def gru():
    """La torcia: una gru di bronzo che dorme su una zampa, la testa sotto l'ala, e sulla schiena regge la ciotola del fuoco. Di profilo lungo il muro, i piedi sulla mensola (y = 0)."""
    def fa(s):
        s.piu(lambda p: np.maximum(np.maximum(np.hypot(p[:, 0], p[:, 2] - 0.02) - 0.30 - 0.32 * np.clip(p[:, 1] + 0.10, -0.5, 0.0), p[:, 1]), -p[:, 1] - 0.42), (0, -0.2, 0.02), 0.45, 0.0, PIETRA)
        s.ane((0, -0.03, 0.02), 1, 0.292, 0.024, 0.008, METALLO)
        for a, l in ((0.4, 0.16), (1.2, 0.26), (2.0, 0.13), (-0.5, 0.21), (-1.4, 0.15)):
            _goccia(s, 0.30 * np.sin(a), -0.02, 0.02 + 0.30 * np.cos(a), 0.026, l, 0.03)
        s.cat([(0.02, 0.0, 0.03), (0.025, 0.21, 0.03), (0.0, 0.44, 0.03)], [0.016, 0.021, 0.030], 0.01, METALLO); s.ell((0.025, 0.215, 0.03), (0.030, 0.028, 0.028), 0.012, METALLO)
        for a in (-0.3, 0.55, 1.35, 3.3):
            s.cap((0.02, 0.012, 0.03), (0.02 + 0.120 * np.cos(a), 0.008, 0.03 + 0.100 * np.sin(a)), 0.015, 0.008, 0.008, METALLO)
        s.cur([(0.05, 0.47, 0.055), (0.13, 0.36, 0.085), (0.05, 0.30, 0.085)], [0.030, 0.019, 0.013], 0.015, METALLO)                     # l'altra zampa, raccolta
        # il corpo, il petto alto, la coda di piume che ricade
        s.cur([(-0.33, 0.44, 0.03), (-0.14, 0.555, 0.03), (0.08, 0.60, 0.03), (0.235, 0.640, 0.03)], [0.075, 0.160, 0.185, 0.130], 0.03, METALLO, sch=(1, 1, 1.18))
        for i in range(6):
            for zz in (-1, 1):
                h = 0.62 - 0.030 * i; s.cur([(0.12 - 0.030 * i, h, 0.03 + zz * (0.145 - 0.004 * i)), (-0.14 - 0.022 * i, h - 0.055 - 0.012 * i, 0.03 + zz * (0.150 - 0.006 * i)), (-0.36 - 0.012 * i, h - 0.20 - 0.022 * i, 0.03 + zz * (0.075 - 0.008 * i))], [0.030, 0.038, 0.014], 0.010, METALLO, sch=(1, 1, 1.7))
        for i in range(5):
            w = (i - 2) * 0.030; s.cur([(-0.26, 0.47, 0.03 + w), (-0.42, 0.37 - 0.012 * abs(i - 2), 0.03 + w * 1.7), (-0.475, 0.225 + 0.02 * abs(i - 2), 0.03 + w * 2.1)], [0.036, 0.028, 0.010], 0.010, METALLO)
        # il collo sale, si piega all'indietro e la testa va sotto l'ala
        s.cur([(0.250, 0.650, 0.035), (0.330, 0.800, 0.045), (0.255, 0.925, 0.075), (0.110, 0.880, 0.125), (0.035, 0.760, 0.170)], [0.082, 0.050, 0.043, 0.041, 0.043], 0.022, METALLO)
        s.ell((0.010, 0.712, 0.188), (0.055, 0.048, 0.042), 0.012, METALLO, gira=giro(2, 42)); s.cap((-0.02, 0.690, 0.198), (-0.135, 0.600, 0.200), 0.018, 0.006, 0.008, METALLO)
        s.cur([(0.036, 0.728, 0.229), (0.012, 0.712, 0.233), (-0.012, 0.716, 0.228)], [0.0045, 0.0065, 0.0045], 0.002, PIETRA)                            # l'occhio chiuso
        # la ciotola sulla schiena, piena di cera
        s.piu(lambda p: np.maximum(np.abs(np.linalg.norm((p - V(-0.06, 0.985, 0.03)) * V(1, 1.15, 1), axis=1) - 0.225) - 0.017, p[:, 1] - 0.975), (-0.06, 0.90, 0.03), 0.28, 0.012, METALLO); s.ane((-0.06, 0.975, 0.03), 1, 0.226, 0.023, 0.006, METALLO)
        s.ell((-0.06, 0.945, 0.03), (0.200, 0.045, 0.200), 0.01, CERA); s.ell((-0.06, 0.985, 0.03), (0.065, 0.024, 0.065), 0.01, LUCE)
        for a, l in ((0.1, 0.20), (1.1, 0.12), (-0.9, 0.16), (2.5, 0.15)):
            _goccia(s, -0.06 + 0.232 * np.sin(a), 0.98, 0.03 + 0.232 * np.cos(a), 0.021, l, 0.02)
    q = Scena(fa); q.lumi.append((-0.06, 1.20, 0.05, 2.0, 0.10)); return q.fatta((-0.56, -0.46, -0.36), (0.46, 1.10, 0.42), 0.0125, 3600, luce=(0.012, 0.035, 0.09), passo_luce=0.03)


# ------------------------------------------------------------------ le colonne
def colonna():
    """Quattro schiena contro schiena reggono il soffitto dormendo, ognuno col suo lume. Raggio 1 (per il server è un cerchio): si ingrandisce tutta."""
    def fa(s):
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.98 + 0.10 * liscio(0.14, 0.20, p[:, 1]), np.abs(p[:, 1] - 0.15) - 0.17), (0, 0.15, 0), 1.02, 0.0, PIETRA)
        def fusto(p):
            a = np.arctan2(p[:, 0], p[:, 2]); y = p[:, 1]; r = np.interp(y, [0, 3.0, 3.35, 3.72, 4.02, 4.10, 4.45, 8.2], [0.42, 0.46, 0.66, 0.96, 1.00, 0.76, 0.66, 0.60]); r = r + 0.035 * np.cos(a * 12) * liscio(4.2, 4.5, y) + 0.05 * np.cos(a * 4 + np.pi) * np.exp(-((y - 3.6) / 0.35) ** 2)
            return np.maximum(np.hypot(p[:, 0], p[:, 2]) - r, y - 8.05) * 0.72
        s.piu(fusto, (0, 4.0, 0), 4.25, 0.03, PIETRA); s.ane((0, 4.06, 0), 1, 0.955, 0.055, 0.02, METALLO); s.ane((0, 4.62, 0), 1, 0.665, 0.040, 0.02, METALLO)
        r = np.random.RandomState(8)
        for i in range(17):
            a = i * 2 * np.pi / 17 + r.uniform(-0.12, 0.12); _goccia(s, 0.985 * np.sin(a), 4.05, 0.985 * np.cos(a), r.uniform(0.032, 0.062), r.uniform(0.15, 0.40) + 0.55 * r.rand() ** 4, 0.05)
        for i in range(9):
            a = i * 0.698 + 0.3; D.candela(s, (0.83 * np.sin(a), 4.10, 0.83 * np.cos(a)), 0.10 + 0.20 * r.rand(), 0.052, i * 1.7)
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.93 - 0.04 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 7), np.abs(p[:, 1] - 4.12) - 0.045), (0, 4.12, 0), 1.0, 0.05, CERA)
    q = Scena(fa)
    for k, (chi, sc, ch, pi_, lu) in enumerate((("quieta", 1.50, 25, 5, "esa"), ("vecchio", 1.44, 30, -9, "tonda"), ("forte", 1.54, 22, -4, "esa"), ("quieta", 1.42, 28, 12, "tonda"))):
        a = 45 + 90 * k; q.dorme((0.42 * np.sin(np.radians(a)), 0.30, 0.42 * np.cos(np.radians(a))), sc, chi, 31 + 7 * k, yaw=a, china=ch, piega=pi_, fondo=0.72, largo=0.98, lume=lu, raggio=2.9, triangoli=800)
    return q.fatta((-1.12, -0.04, -1.12), (1.12, 8.08, 1.12), 0.026, 7400, lambda c, n: (c[:, 1] > 0.004) & (c[:, 1] < 8.02), passo_luce=0.05, mani=850)


# ------------------------------------------------------------------ i varchi: in chiave un volto che dorme, ai lati due che vegliavano
def _fascio(s, punti, raggi, n, largo, seme=0, k=0.016, m=CERA, corte=0.0):
    """Capelli di cera: `n` ciocche affiancate lungo una linea (nel piano del muro), che ogni tanto passano una sopra l'altra. `corte`: quanto, in fondo, finiscono ad altezze diverse."""
    p, r = curva(punti, raggi, 5); p = np.array(p); r = np.array(r); t = np.linspace(0, 1, len(p)); d = np.gradient(p, axis=0); u = np.stack([-d[:, 1], d[:, 0], 0 * t], 1); u /= np.maximum(np.linalg.norm(u, axis=1), 1e-6)[:, None]; g = np.random.RandomState(seme)
    for i in range(n):
        f, v, w = g.uniform(0, 6.28, 3); q = (i - (n - 1) / 2) / max(n - 1, 1) * largo; e = p + u * (q * (0.72 + 0.28 * np.sin(np.pi * np.clip(t * 1.1, 0, 1))) + 0.030 * np.sin(t * 9 + f))[:, None]; e[:, 2] += 0.045 * np.sin(t * 7 + v) + 0.035 * np.cos(q / largo * 3.0)
        fin = len(p) - int(round(corte * len(p) * g.uniform(0, 1))); fin = max(fin, 6); rr = r[:fin] * (1.0 + 0.16 * np.sin(t[:fin] * 13 + w)); rr[-3:] *= (0.86, 0.66, 0.52) if corte else (1, 1, 1); s.cat(e[:fin], rr, k, m, dentro=0.010)


def _ciocca(s, punti, r, k=0.05, m=CERA, seme=0):
    s.cur(punti, r, k, m, n=4, onda=lambda p: 0.018 * np.cos(p[:, 0] * 9 + p[:, 1] * 11 + seme) + 0.010 * np.cos(p[:, 1] * 23 - p[:, 0] * 17 + seme * 2))


# le mani sulle orecchie: la destra di chi sta in chiave (l'altra è il suo riflesso). Il polso è qui, le dita vanno verso la tempia, il dorso guarda in fuori e in avanti
POLSO, TEMPIA, DORSO, MANO = V(1.20, 5.20, 0.27), V(0.70, 6.42, 0.36), V(0.52, 0.16, 0.84), 7.1


def _base_mano():
    y = TEMPIA - POLSO; y /= np.linalg.norm(y); z = DORSO - y * (DORSO @ y); z /= np.linalg.norm(z); return np.stack([np.cross(y, z), y, z], 1), POLSO, MANO


def _mano(s, m=CARNE):
    """Una mano aperta vista dal dorso, nelle misure di una mano: le dita unite, appena piegate a seguire la tempia, il pollice sulla guancia; dal polso l'avambraccio va in fuori, dentro la manica."""
    R, o, k = _base_mano(); giu = lambda *w: tuple((V(*w) - o) @ R / k)
    s.sca((0.0, 0.050, 0.0), (0.0365, 0.043, 0.0125), 0.012, 0, m); s.ell((0.001, 0.058, 0.003), (0.0360, 0.046, 0.0165), 0.012, m); s.ell((-0.026, 0.030, -0.004), (0.0175, 0.032, 0.0155), 0.012, m)
    s.cur([(0.002, 0.030, 0.0), (0.001, 0.004, -0.001), giu(1.52, 5.04, 0.30), giu(2.02, 4.98, 0.26)], [0.0270, 0.0225, 0.0250, 0.0290], 0.014, m, n=4, sch=(1.0, 1.0, 1.12))
    for x, storto, lungo, r in ((-0.0272, -8, 0.073, 0.0096), (-0.0091, -2, 0.084, 0.0101), (0.0094, 3, 0.078, 0.0097), (0.0268, 10, 0.060, 0.0086)):
        a = np.radians(storto); v = V(np.sin(a), np.cos(a), 0); q = [V(x * 0.96, 0.070, 0.002), V(x, 0.091, 0.0045)] + [V(x, 0.091, 0.0045) + v * lungo * u + V(0, 0, z) for u, z in ((0.44, -0.002), (0.76, -0.0095), (1.0, -0.0215))]
        s.cur([tuple(w) for w in q], [r * 0.9, r * 1.10, r, r * 0.95, r * 0.74], 0.0032, m, n=3); s.ell((x, 0.092, 0.0100), (r * 0.95, 0.0105, 0.0058), 0.006, m); s.ell(tuple(q[3] + V(0, 0, r * 0.35)), (r * 0.92, 0.0075, 0.0065), 0.004, m)
    s.cur([(-0.028, 0.024, -0.002), (-0.047, 0.050, -0.004), (-0.054, 0.076, -0.010), (-0.052, 0.096, -0.018)], [0.0150, 0.0125, 0.0112, 0.0082], 0.008, m, n=3)


@functools.lru_cache(None)
def _mano_fatta():
    R, o, k = _base_mano(); fine = lambda p: 1.0 + 1.6 * liscio(0.050, 0.085, p[:, 1])
    q = pelle(_mano, (-0.085, -0.085, -0.075), (0.150, 0.195, 0.075), 0.0028, 1500, luce=(0.003, 0.008, 0.02), peso=fine, intera=30); return taglia(q, lambda c: (c @ R.T * k + o)[:, 0] < 1.98)


def _mani_orecchie(q):
    b = _base_mano(); a = (SPECCHIO @ b[0], SPECCHIO @ b[1], b[2])
    for t in (b, a):
        q.pronti.append((_mano_fatta(), t, _mano))


def _chiave():
    """Il volto sopra il varco: capelli di cera spartiti in mezzo, che gli scendono ai lati fin sotto l'architrave, e le mani sulle orecchie (le braccia sono un pezzo a parte, `ciocche`, che si stira col varco)."""
    b = (giro(0, 14), V(0, 5.72, -0.30), 8.4)
    def fa(s):
        # dietro, un medaglione a palpebra col suo cordone: niente squadrato
        largo = lambda y: 1.46 * np.sqrt(np.clip(1 - ((y - 5.35) / 1.72) ** 2, 0.0004, 1)); medaglia = lambda p: np.maximum(np.maximum((np.abs(p[:, 0]) - largo(p[:, 1])) * 0.62, np.maximum(4.60 - p[:, 1], p[:, 1] - 7.04)), np.maximum(p[:, 2] - 0.16, -0.90 - p[:, 2]))
        s.piu(medaglia, (0, 5.8, -0.35), 2.05, 0, PIETRA); s.piu(lambda p: np.hypot(np.maximum(np.abs((np.abs(p[:, 0]) - largo(p[:, 1])) * 0.62), np.maximum(4.62 - p[:, 1], p[:, 1] - 7.03)), p[:, 2] - 0.15) - 0.062, (0, 5.8, 0.1), 2.05, 0.02, PIETRA)
        s.ell((0, 6.02, -0.34), (0.90, 1.12, 0.62), 0.10, CERA, onda=lambda p: 0.030 * np.cos(np.arctan2(p[:, 0], p[:, 1] - 5.4) * 13 + 3 * p[:, 2]))
        s.ell((0, 6.45, -0.06), (0.80, 0.66, 0.50), 0.08, CERA, onda=lambda p: 0.020 * np.cos(np.arctan2(p[:, 0], p[:, 1] - 5.6) * 21 + 4 * p[:, 2]))
        def attaccatura(p):                                                               # i capelli sulla fronte: seguono il cranio, spartiti in mezzo, e scoprono le tempie
            w = (p - b[1]) @ b[0] / b[2]; g = Forma(w); D.volto(g, "quieta"); x = np.abs(w[:, 0]); riga = np.interp(x, [0.0, 0.010, 0.040, 0.062, 0.078], [0.108, 0.097, 0.083, 0.062, 0.030])
            return np.maximum(g.d * b[2] - 0.050 - 0.016 * np.cos(x * 420 + w[:, 1] * 160 + 2 * np.sin(w[:, 1] * 90)) * liscio(0.0, 0.02, x), (riga - w[:, 1]) * b[2] * 0.6)
        s.piu(attaccatura, (0, 6.3, 0.05), 1.15, 0.05, CERA)
        for sx in (-1, 1):
            for i in range(7):                                                            # dalla scriminatura giù per la tempia, dietro la mano, e fuori di sotto
                w = 0.06 * np.sin(i * 2.3 + sx); fine = 4.98 - 0.13 * ((i * 5 + (sx > 0)) % 4) - 0.03 * i
                _ciocca(s, [(sx * (0.05 + 0.04 * i), 7.10 - 0.035 * i, 0.06 - 0.02 * i), (sx * (0.44 + 0.055 * i), 6.98 - 0.075 * i, 0.26 - 0.030 * i), (sx * (0.74 + 0.060 * i), 6.45 - 0.055 * i, 0.24 - 0.035 * i), (sx * (0.80 + 0.075 * i + w * 0.5), 5.80 - 0.02 * i, 0.17 - 0.025 * i),
                            (sx * (0.79 + 0.090 * i + w), 5.32, 0.19 - 0.015 * i), (sx * (0.80 + 0.100 * i + w), fine, 0.20 - 0.010 * i)], [0.085, 0.110, 0.112, 0.105, 0.088, 0.040], 0.045, seme=i * 1.3 + sx)
        # la fascia sulla fronte, col lume spento che non serve più: bronzo; e un bracciale per polso
        s.cur([(-0.80, 6.36, 0.10), (-0.42, 6.60, 0.42), (0, 6.68, 0.53), (0.42, 6.60, 0.42), (0.80, 6.36, 0.10)], [0.050, 0.062, 0.070, 0.062, 0.050], 0.01, METALLO); s.ell((0, 6.69, 0.58), (0.115, 0.145, 0.075), 0.01, METALLO)
        for sx in (-1, 1):
            for x, y, r in ((1.35, 5.115, 0.036), (1.45, 5.075, 0.024)):
                s.ell((sx * x, y, 0.292), (r, 0.216, 0.200), 0.004, METALLO, gira=giro(2, -sx * 24))
        for x, y, l in ((-1.08, 4.78, 0.34), (0.98, 4.74, 0.46), (1.30, 4.92, 0.22)):       # le gocce che pendono dai capelli
            _goccia(s, x, y, 0.22, 0.045, l, 0.06)
    return fa, b


def _senza_collo(q):
    return taglia(q, lambda c: ~((c[:, 1] < -0.100) & (c[:, 2] < 0.050)))


def _in_chiave(q):
    _mani_orecchie(q); q.lumi += [(-1.25, 4.05, 1.05, 4.6, 0.12), (1.25, 4.05, 1.05, 4.6, 0.12)]
    return q.fatta((-1.76, 4.20, -0.95), (1.76, 7.42, 0.92), 0.026, 5400, lambda c, n: c[:, 2] > -0.84, passo_luce=0.05)


def chiave():
    fa, b = _chiave(); q = Scena(fa); q.pronti.append((_senza_collo(D.viso_pelle("quieta", 0, 3600, 0.0030)), b, lambda g: D.volto(g, "quieta"))); return _in_chiave(q)


def ciocche():
    """Le braccia di chi sta in chiave, che si tappa le orecchie per non sentire crepitare le lanterne: due maniche larghe, posate sull'architrave come su un davanzale, coi gomiti sugli stipiti; la cera
    di mille anni ci è colata sopra. Per un varco largo sei metri: si stirano, e il polso esce un po' di più."""
    asse = np.array([(1.18, 5.10, 0.28), (1.75, 5.00, 0.27), (2.50, 4.93, 0.25), (3.10, 4.90, 0.20), (3.46, 4.93, 0.04), (3.66, 5.00, -0.22)]); xs = asse[:, 0]; grosso = 0.265
    mezzi = lambda x: (np.interp(x, xs, asse[:, 1]), np.interp(x, xs, asse[:, 2]), np.interp(x, [1.2, 2.5, 3.2, 3.7], [0.250, 0.265, 0.285, 0.24]), np.interp(x, [1.2, 1.40, 1.85, 2.5, 3.2, 3.7], [0.60, 0.66, 0.56, 0.42, 0.33, 0.24]))
    def pieghe(x, y, lato):                                                               # partono tutte dal gomito, dove la stoffa è presa, e si aprono verso il polso
        a = np.arctan2(y - 5.20, 3.36 - x); d = np.hypot(3.36 - x, y - 5.20); return (0.050 * np.cos(a * 15 + 0.7 * np.sin(d * 3 + lato) + lato) + 0.016 * np.cos(a * 34 + d * 2 + 2 * lato)) * liscio(0.15, 0.80, d) * liscio(2.35, 1.90, d)
    def manica(p, dentro=0.0):
        x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; cy, cz, su, giu = mezzi(x); r = np.where(y > cy, su, giu) - dentro; f = pieghe(x, y, np.sign(p[:, 0])) * (z > cz - 0.05) if dentro == 0 else 0.0
        return ((np.hypot((y - cy) / r, (z - cz) / (grosso - dentro)) - 1) * np.minimum(r, grosso - dentro)) * 0.72 - f
    def fuori(x, y, lato):
        cy, cz, su, giu = mezzi(x); return cz + grosso * np.sqrt(np.clip(1 - ((y - cy) / np.where(y > cy, su, giu)) ** 2, 0.02, 1)) + pieghe(x, y, lato)
    def fa(s):
        c, r = (0, 4.9, 0.1), 3.95; s.piu(lambda p: np.maximum(manica(p), np.maximum(1.20 - np.abs(p[:, 0]), np.abs(p[:, 0]) - 3.70)), c, r, 0, STOFFA)
        s.piu(lambda p: np.maximum(manica(p) - 0.013, np.abs(np.abs(p[:, 0]) - 1.240) - 0.050), c, r, 0.004, METALLO)
        s.meno(lambda p: np.maximum(manica(p, 0.085), np.abs(p[:, 0]) - 1.66), c, r, 0.01)
        for sx in (-1, 1):
            # la cera sopra: si è fermata nelle pieghe alte, a chiazze, e di lì cola lungo la stoffa
            for x, l, gr in ((1.42, 0.20, 0.10), (1.74, 0.26, 0.12), (2.12, 0.24, 0.11), (2.66, 0.34, 0.13), (3.16, 0.27, 0.13)):
                s.ell((sx * (x + 0.03 * sx), 5.215 - 0.02 * x, 0.30), (l, 0.080, gr * 1.5), 0.06, CERA, onda=lambda p: 0.016 * np.cos(p[:, 0] * 17 + p[:, 2] * 13))
            for k, (x, fino, gr) in enumerate(((1.62, 4.22, 0.044), (2.02, 4.82, 0.036), (2.60, 4.36, 0.046), (2.98, 4.72, 0.038))):
                fino += 0.10 * np.sin(k * 2.7 + sx); y = np.linspace(5.17, fino, 7); xx = x + 0.035 * np.sin(y * 7 + k + sx); s.cat([(sx * a, b, float(fuori(np.array(a), np.array(b), sx)) + 0.004 if b > 4.52 else 0.30 + 0.04 * k % 0.09) for a, b in zip(xx, y)], [gr * u for u in (1.75, 1.25, 1.0, 0.88, 0.80, 0.84, 1.18)], 0.045, CERA, dentro=0.012)
            for k, (x, fino, gr) in enumerate(((3.34, 4.18, 0.046), (3.50, 2.98, 0.060), (3.66, 3.66, 0.050), (3.80, 4.36, 0.040))):          # e dal gomito giù per lo stipite, ognuna per conto suo
                fino += 0.16 * np.sin(k * 1.9 + sx * 2); y = np.linspace(5.08 - 0.06 * k, fino, 7); s.cat([(sx * (x + 0.045 * np.sin(b * 4 + k)), b, 0.185 + 0.10 * np.exp(-((b - 5.0) / 0.22) ** 2)) for b in y], [gr * u for u in (1.7, 1.25, 1.0, 0.86, 0.80, 0.86, 1.22)], 0.05, CERA, dentro=0.014)
    q = Scena(fa); q.lumi += [(-3.55, 2.35, 0.95, 4.4, 0.12), (3.55, 2.35, 0.95, 4.4, 0.12)]
    return q.fatta((-3.95, 2.60, -0.36), (3.95, 5.72, 0.84), 0.0265, 6600, lambda c, n: c[:, 2] > -0.24, passo_luce=0.05)


def _portiere(chi, seme, piega, tipo, scala, inquieto=0.0):
    def fa(s):
        s.sca((0, 0.20, 0.0), (0.66, 0.24, 0.46), 0.05, 0, PIETRA); s.sca((0, 0.40, 0.0), (0.58, 0.06, 0.40), 0.03, 0.02, METALLO)
        r = np.random.RandomState(seme)
        for x in (-0.50, -0.18, 0.22, 0.47):
            _goccia(s, x, 0.44, 0.42, 0.040, r.uniform(0.14, 0.40), 0.05)
        s.ell((0, 0.42, 0.10), (0.56, 0.09, 0.32), 0.06, CERA)
    q = Scena(fa); q.dorme((0, 0.44, 0.0), scala, chi, seme, china=26, piega=piega, fondo=0.66, lume=tipo, raggio=3.4, triangoli=1100, inquieto=inquieto)
    return q.fatta((-0.86, -0.05, -0.50), (0.86, 3.45, 0.80), 0.021, 4600, lambda c, n: (c[:, 1] > 0.004) & (c[:, 2] > -0.20), passo_luce=0.04)


def portiere_a():
    return _portiere("forte", 41, 9, "esa", 1.50)


def portiere_b():
    return _portiere("quieta", 52, -10, "tonda", 1.45)


# ------------------------------------------------------------------ ovest, le Catacombe dei Sussurri: loculi nel tufo, radici
SPECCHIO = D.SPECCHIO


def _loculi(chi, seme):
    """Letti scavati uno sull'altro; `chi`: per ogni loculo [(altezza dell'angolo, mezza larghezza, verso della testa, volto, seme, tipo di lume)]."""
    occhi = [Occhio(a=a, yc=y, hu=0.66, hl=0.34, seme=seme + i) for i, (y, a, *_) in enumerate(chi)]
    def fa(s):
        def pieno(p):
            x, y, z = p.T; h = np.zeros(len(p))
            for o in occhi:
                d = o.bordo(x, y); h += 0.075 * np.exp(-((d - 0.045) / 0.050) ** 2) + 0.045 * np.exp(-((d - 0.17) / 0.07) ** 2) * (y > o.yc)
            n = 0.10 * (rumore(np.stack([x * 1.2, y * 2.1, x * 0], 1), 1.0, seme) - 0.5) + 0.05 * (rumore(np.stack([x * 3.1, y * 5.5, x * 0 + 3], 1), 1.0, seme + 1) - 0.5); f = liscio(W - 0.02, W - 0.35, np.abs(x))
            return np.maximum.reduce([(z - 0.15 - (h + n) * f - 0.08 * liscio(0.30, 0.18, y)) * 0.8, np.abs(x) - W, y - HB, -0.10 - y, -0.80 - z])
        s.piu(pieno, (0, HB / 2, -0.2), 3.0, 0, PIETRA)
        for o in occhi:
            s.meno(lambda p, o=o: -fondi(-o.bordo(p[:, 0], p[:, 1]), p[:, 2] - FONDO, 0.22), (0, o.yc + 0.15, -0.1), o.a + 0.3, 0.05)
            s.sca((0, o.yc - 0.28, -0.24), (o.a * 0.86, 0.13, 0.34), 0.06, 0.05, PIETRA)
        r = np.random.RandomState(seme)
        for o in occhi:                                                                  # la cera dei lumini, dal bordo del letto
            for _ in range(3):
                x = r.uniform(-0.75, 0.75) * o.a; _goccia(s, x, float(o.giu(np.array([x]))[0]) + 0.02, 0.19, r.uniform(0.030, 0.050), r.uniform(0.14, 0.38), 0.05)
        # le radici: entrano dall'alto e si infilano fra un letto e l'altro
        for j in range(5):
            x = -1.9 + 0.95 * j + r.uniform(-0.2, 0.2); punti = [(x, HB + 0.1, 0.16)]; y = HB
            while y > 0.5 + 0.9 * (j % 3):
                y -= r.uniform(0.35, 0.60); x += r.uniform(-0.20, 0.20) + (0.10 if abs(x) > 0.9 else 0.42) * (np.sign(x) or 1.0); punti.append((np.clip(x, -2.0, 2.0), y, 0.20 + r.uniform(-0.02, 0.05)))
            n = len(punti); s.cur(punti, [0.070 * (1 - 0.75 * i / (n - 1)) + 0.010 for i in range(n)], 0.030, METALLO, n=3)
    q = Scena(fa)
    for (y, a, verso, volto, sm, lume), o in zip(chi, occhi):
        q.dorme((0.04 * verso, y - 0.16, -0.17), a * 0.83, volto, sm, lume=lume, raggio=1.9, china=4, triangoli=750, figura=D.sdraiata, sfera=((0.0, 0.0, 0.05), 1.10), cade=0.10 if sm % 2 else 0.0, telo=(-0.30, 0.45), ginocchia=0.07)
        if verso < 0:
            b = lambda t: (SPECCHIO @ t[0], V(-t[1][0], t[1][1], t[1][2]), t[2]); f, bb, sf = q.corpi[-1]; q.corpi[-1] = (f, b(bb), sf); v = q.visi[-1]; q.visi[-1] = (v[0], v[1], b(v[2]), v[3]); m = q.mani[-1]; q.mani[-1] = (m[0], b(m[1])); l = q.lumi[-1]; q.lumi[-1] = (-l[0],) + l[1:]; k = q.chi[-1]; q.chi[-1] = (-k[0], k[1], k[2], k[3] - 10.0)      # (meno dieci: per lo shader ha la testa a destra)
    return q.fatta(*BLOCCO, 0.024, 8600, _muro_pulito, mani=560)


def loculi_a():
    return _loculi([(0.86, 1.86, 1, "vecchio", 3, "tonda"), (2.20, 1.74, -1, "quieta", 6, "esa"), (3.56, 1.82, 1, "bimbo", 9, "tonda")], 61)


def loculi_b():
    return _loculi([(1.02, 1.80, -1, "forte", 14, "esa"), (2.44, 1.90, 1, "bimbo", 17, "tonda"), (3.74, 1.62, -1, "vecchio", 22, "tonda")], 72)


def radici():
    """Le radici hanno preso in braccio chi si era seduto a riposare: una culla di rami, un ramo di traverso sulle ginocchia come una coperta, e a un altro è appeso il suo lume."""
    o = Occhio(a=1.94, yc=1.90, hu=2.42, hl=1.40, seme=81)
    def fa(s):
        def pieno(p):
            x, y, z = p.T; n = 0.16 * (rumore(np.stack([x * 1.1, y * 1.7, x * 0], 1), 1.0, 81) - 0.5) + 0.06 * (rumore(np.stack([x * 3.1, y * 4.5, x * 0 + 3], 1), 1.0, 82) - 0.5)
            return np.maximum.reduce([(z - 0.15 - n * liscio(W - 0.02, W - 0.35, np.abs(x)) - 0.07 * np.exp(-((o.bordo(x, y) - 0.08) / 0.09) ** 2)) * 0.8, np.abs(x) - W, y - HB, -0.10 - y, -0.80 - z])
        s.piu(pieno, (0, HB / 2, -0.2), 3.0, 0, PIETRA); s.meno(lambda p: -fondi(-o.bordo(p[:, 0], p[:, 1]), p[:, 2] - FONDO, 0.45), (0, 2.4, -0.1), 2.7, 0.08)
        t = lambda punti, r, k=0.05: s.cur(punti, r, k, METALLO, n=4, onda=lambda p: 0.012 * np.cos(p[:, 0] * 21 + p[:, 1] * 13) + 0.008 * np.cos(p[:, 1] * 31 - p[:, 0] * 9))
        t([(-1.35, 5.2, 0.10), (-1.20, 4.35, 0.22), (-1.52, 3.40, 0.24), (-1.66, 2.40, 0.20), (-1.40, 1.45, 0.22), (-0.60, 0.98, 0.30), (0.45, 0.94, 0.30), (1.30, 1.26, 0.20), (1.74, 2.00, 0.08)], [0.30, 0.25, 0.21, 0.19, 0.18, 0.165, 0.14, 0.11, 0.06])
        t([(-1.05, 5.2, 0.08), (-0.55, 4.55, 0.20), (0.45, 4.36, 0.24), (1.30, 3.80, 0.22), (1.74, 2.90, 0.20), (1.80, 1.90, 0.16), (1.58, 0.95, 0.20), (1.72, 0.20, 0.26)], [0.24, 0.20, 0.165, 0.150, 0.135, 0.125, 0.135, 0.16])
        t([(-1.60, 2.60, 0.10), (-1.76, 1.60, 0.18), (-1.52, 0.75, 0.24), (-1.77, 0.05, 0.28)], [0.14, 0.15, 0.17, 0.22])
        t([(-1.30, 1.40, 0.10), (-0.88, 0.76, 0.28), (-0.36, 0.40, 0.30), (-0.48, -0.05, 0.34)], [0.12, 0.11, 0.10, 0.14]); t([(0.55, 0.98, 0.14), (0.95, 0.62, 0.24), (0.72, 0.32, 0.30), (0.92, -0.05, 0.34)], [0.10, 0.095, 0.09, 0.12])
        # i due che lo abbracciano: uno sulle ginocchia, uno dietro la spalla. Finiscono sottili, senza punte
        t([(-1.62, 2.10, 0.06), (-1.12, 1.56, 0.34), (-0.52, 1.30, 0.56), (0.16, 1.22, 0.64), (0.74, 1.34, 0.56), (1.06, 1.58, 0.40)], [0.115, 0.098, 0.082, 0.066, 0.046, 0.022]); t([(-0.80, 1.38, 0.50), (-0.42, 1.10, 0.62), (0.05, 1.02, 0.60), (0.36, 1.10, 0.56)], [0.050, 0.040, 0.030, 0.014], 0.03)
        t([(1.74, 2.95, 0.02), (1.30, 2.62, 0.20), (0.95, 2.28, 0.26), (0.72, 2.06, 0.30)], [0.10, 0.082, 0.056, 0.024])
        t([(0.86, 4.10, 0.22), (1.02, 3.86, 0.34), (0.98, 3.62, 0.36), (0.90, 3.58, 0.34)], [0.085, 0.052, 0.034, 0.018], 0.03)
        r = np.random.RandomState(4)
        for j in range(9):
            x = r.uniform(-1.3, 1.4); y = 4.45 - 0.30 * abs(x) + r.uniform(-0.1, 0.2); l = r.uniform(0.35, 0.80); t([(x, y, 0.16), (x + r.uniform(-0.1, 0.1), y - l * 0.5, 0.20), (x + r.uniform(-0.16, 0.16), y - l, 0.18)], [0.040, 0.026, 0.010], 0.03)
    q = Scena(fa); q.dorme((-0.10, 0.98, -0.20), 1.90, "bimbo", 26, yaw=5, lume="", china=20, piega=-19, gira=8, pende=-4, triangoli=1500, figura=D.seduta, sfera=((0, 0.60, 0.05), 1.06), fondo=0.60, largo=0.88)
    m = (UNO, V(0.96, 2.86, 0.35), 1.70); q.mani.append(("sola", m)); q.lumi.append((0.96, 2.86 + 0.17, 0.35, 3.9, 0.15))
    q.dopo = lambda s: s.cap((0.96, 3.26, 0.35), (0.97, 3.62, 0.36), 0.014, 0.014, 0.004, METALLO)
    return q.fatta(*BLOCCO, 0.024, 9800, _muro_pulito)


# ------------------------------------------------------------------ centro, la Via dei Guardiani: portali di pietra verde, guerrieri di bronzo
def _portale(s, seme=0):
    """Il portale del Guardiano dei Sigilli: tre cornici una dentro l'altra, la campana in testa, la spirale quadrata sui fianchi."""
    alto = lambda x: 3.42 + 0.62 * np.clip(1 - (np.abs(x) / 1.02) ** 1.7, 0, 1) + 0.18 * np.exp(-(x / 0.16) ** 2)
    def luce(x, y):
        return np.maximum(np.abs(x) - 1.02, np.maximum((y - alto(x)) * 0.72, 0.42 - y))
    def pieno(p):
        x, y, z = p.T; d = luce(x, y); h = 0.0
        h = 0.05 * liscio(0.92, 0.90, d) + 0.07 * liscio(0.62, 0.60, d) + 0.09 * liscio(0.30, 0.28, d) - 0.055 * liscio(0.225, 0.210, d) * liscio(0.075, 0.090, d)
        return np.maximum.reduce([(z - 0.15 - h * liscio(W - 0.02, W - 0.10, np.abs(x)) - 0.10 * liscio(0.44, 0.40, y)) * 0.9, np.abs(x) - W, y - HB, -0.10 - y, -0.80 - z])
    s.piu(pieno, (0, HB / 2, -0.2), 3.0, 0, PIETRA)
    s.meno(lambda p: -fondi(-luce(p[:, 0], p[:, 1]), p[:, 2] - FONDO, 0.22), (0, 2.3, -0.1), 2.3, 0.02)
    for sx in (-1, 1):                                                                   # le spirali quadrate, di bronzo, una sopra l'altra sui fianchi
        for k, y in enumerate((0.92, 1.72, 2.52, 3.32)):
            c, q = V(sx * 1.625, y), 0.245; v = 1 if (k + (sx > 0)) % 2 else -1
            giri = [(-q, -q), (q, -q), (q, q), (-q * 0.62, q), (-q * 0.62, -q * 0.40), (q * 0.42, -q * 0.40), (q * 0.42, q * 0.38), (-0.02, q * 0.38)]
            s.cat([(c[0] + v * a, c[1] + b, 0.225) for a, b in giri], [0.021] * len(giri), 0.004, METALLO)
    s.piu(lambda p: np.hypot(np.abs(luce(p[:, 0], p[:, 1])) - 0.0, p[:, 2] - 0.355) - 0.034, (0, 2.3, 0.3), 2.4, 0.01, METALLO)


@functools.lru_cache(maxsize=None)
def _elmo_fino(lati=22):
    return D.elmo_fatto(lati)


def _armato(q, fondo, fini=True):
    """All'ultimo guerriero messo in `q`: l'elmo, le lamelle una per una, le mani sul pomo della spada."""
    corpo, b, _ = q.corpi[-1]; q.pronti.append((_elmo_fino(22 if fini else 14), q.visi[-1][2], D._elmo)); q.sciolti.append(sposta(D.corazza(fondo, lambda punti: posa(corpo, punti, (0, 0, -1), 0.5), *((6, 17) if fini else (5, 12))), b))
    q.pronti.append((D.mani_elsa_fatte(CARNE, 5, 2 if fini else 1), dentro_a(b, (UNO, V(0, 1.115, 0.325 * (0.5 + 0.5 * fondo)), 1.0)), D.mani_elsa))


def _guerriero(seme, chi, piega, yaw):
    def fa(s):
        _portale(s, seme); s.sca((0, 0.22, -0.10), (0.92, 0.24, 0.50), 0.03, 0.02, PIETRA); r = np.random.RandomState(seme)
        for x in (-0.72, -0.30, 0.18, 0.60):
            _goccia(s, x + r.uniform(-0.1, 0.1), 0.45, 0.40, 0.045, r.uniform(0.15, 0.40), 0.05)
    q = Scena(fa); q.dorme((0, 0.45, -0.20), 1.66, chi, seme, yaw=yaw, china=17, piega=piega, lume="", fondo=0.74, triangoli=1100, figura=D.guerriero, sfera=((0, 0.92, 0), 1.10))
    # il lume pende dall'elsa
    b = q.corpi[0][1]; w = b[1] + b[0] @ V(0.140, 0.52, 0.325 * 0.87 + 0.03) * 1.66; q.mani.append(("sola", (UNO, w, 1.32))); q.lumi.append((w[0], w[1] + 0.13, w[2], 4.4, 0.11))
    q.dopo = lambda s: s.cap(tuple(w + V(0, 0.33, 0)), tuple(w + V(0, 0.55, -0.03)), 0.012, 0.012, 0.004, METALLO)
    _armato(q, 0.74); return q.fatta(*BLOCCO, 0.022, 8600, _muro_pulito, luce=(0.02, 0.06, 0.16))


def guerriero_a():
    return _guerriero(3, "forte", 7, 6)


def guerriero_b():
    return _guerriero(11, "vecchio", -10, -8)


def vuota():
    """La nicchia di chi manca: il lume è rimasto a terra, acceso, fra le impronte nella cera; l'elmo a campana appoggiato lì accanto."""
    def fa(s):
        _portale(s, 5); s.sca((0, 0.22, -0.10), (0.92, 0.24, 0.50), 0.03, 0.02, PIETRA)
        s.ell((0, 0.44, -0.12), (0.80, 0.10, 0.42), 0.06, CERA, onda=lambda p: 0.012 * np.cos(p[:, 0] * 13) * np.cos(p[:, 2] * 11))
        for x in (-0.21, 0.21):
            s.ell((x, 0.56, 0.02), (0.095, 0.075, 0.20), 0.02, togli=True)
        for x, l in ((-0.70, 0.30), (-0.25, 0.42), (0.10, 0.22), (0.50, 0.36), (0.74, 0.20)):
            _goccia(s, x, 0.46, 0.40, 0.050, l, 0.05)
    q = Scena(fa); q.pronti.append((_elmo_fino(), (giro(1, 28) @ giro(0, -16), V(-0.60, 0.66, 0.05), 1.70), D._elmo)); w = V(0.52, 0.53, 0.10); q.mani.append(("sola", (giro(1, 20), w, 1.75))); q.lumi.append((w[0], w[1] + 0.17, w[2], 3.6, 0.15))
    return q.fatta(*BLOCCO, 0.022, 7600, _muro_pulito)


# ------------------------------------------------------------------ est, la Galleria delle Lanterne: uno scaffale di lacca, una lanterna per anima
def _lume_vario(s, c, r, h, quale, seme):
    """Una lanterna qualunque, fatta con poco: tonda, alta, a cassetta, a pera, a pesce."""
    x, y, z = c
    if quale == 0:
        s.piu(lambda p: (np.sqrt((np.hypot(p[:, 0] - x, p[:, 2] - z) / r) ** 2 + ((p[:, 1] - y - h * 0.5) / (h * 0.46)) ** 2) - 1) * r * 0.8, (x, y + h / 2, z), max(r, h / 2) * 1.05, 0, LUCE); a = 0.55
    elif quale == 1:
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0] - x, p[:, 2] - z) - r * 0.74 - 0.008 * np.cos((p[:, 1] - y) * 60), np.abs(p[:, 1] - y - h * 0.5) - h * 0.46), (x, y + h / 2, z), np.hypot(r, h / 2), 0, LUCE); a = 0.80
    elif quale == 2:
        s.sca((x, y + h * 0.5, z), (r * 0.72, h * 0.45, r * 0.72), 0.01, 0, LUCE)
        for i in (-1, 1):
            for j in (-1, 1):
                s.cap((x + i * r * 0.76, y, z + j * r * 0.76), (x + i * r * 0.76, y + h, z + j * r * 0.76), r * 0.12, r * 0.12, 0, METALLO)
        a = 0.92
    else:
        s.ell((x, y + h * 0.34, z), (r * 0.98, h * 0.35, r * 0.98), 0, LUCE); s.ell((x, y + h * 0.70, z), (r * 0.55, h * 0.27, r * 0.55), 0.04, LUCE); a = 0.45
    for yy, q in ((y + 0.012, a), (y + h * 0.965, a * 0.9)):
        s.piu(lambda p, yy=yy, q=q: np.maximum(np.hypot(p[:, 0] - x, p[:, 2] - z) - r * q, np.abs(p[:, 1] - yy) - h * 0.045), (x, yy, z), r * 1.1, 0.004, METALLO)
    s.ell((x, y + h * 1.03, z), (r * 0.16, r * 0.16, r * 0.16), 0.01, METALLO)


def _tinta(g):
    k = g.rand(); return (0.0, 0.0) if k < 0.45 else ((g.uniform(0.5, 1.0), 0.0) if k < 0.80 else (0.0, g.uniform(0.5, 1.0)))


def _scaffale(seme, letto):
    """Quattro ripiani pieni di lanterne accese; `letto`: il ripiano dove, fra le lanterne, si è addormentato chi le accendeva."""
    r = np.random.RandomState(seme); ripiani = [0.42, 1.44, 2.42, 3.34, 4.22]; lanterne = []
    for i, y in enumerate(ripiani[:-1]):
        if i == letto:
            continue
        x = -1.62
        while x < 1.60:
            q = r.randint(0, 4); ra = r.uniform(0.13, 0.215) * (0.86 if q == 1 else 1.0); h = min(r.uniform(1.7, 2.5) * ra * (1.35 if q == 1 else 1.0), ripiani[i + 1] - y - 0.20)
            if r.rand() < 0.10:
                x += 0.34; continue                                                      # un posto vuoto
            lanterne.append((x + ra, y + 0.045, r.uniform(-0.22, -0.02), ra, h, q)); x += 2 * ra + r.uniform(0.015, 0.075)
    def fa(s):
        s.piu(lambda p: np.maximum.reduce([p[:, 2] - 0.15, np.abs(p[:, 0]) - W, p[:, 1] - HB, -0.10 - p[:, 1], -0.80 - p[:, 2]]), (0, HB / 2, -0.2), 3.0, 0, PIETRA); s.meno(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 1.80, np.abs(p[:, 1] - 2.40) - 2.00), FONDO - p[:, 2]), (0, 2.4, -0.1), 2.8, 0.01)
        for y in ripiani[1:-1] + [0.40]:
            s.sca((0, y, -0.18), (1.84, 0.045, 0.40), 0.015, 0.004, PIETRA); s.cap((-1.82, y, 0.225), (1.82, y, 0.225), 0.030, 0.030, 0.004, METALLO)
        for x in (-1.87, 1.87):
            s.sca((x, 2.42, 0.10), (0.115, 2.36, 0.17), 0.03, 0.004, PIETRA)
            for y in (0.42, 1.44, 2.42, 3.34, 4.30):
                s.sca((x, y, 0.12), (0.150, 0.070, 0.20), 0.02, 0.004, METALLO)
        # la grata intagliata in alto e il frontone con le punte in su
        s.sca((0, 4.40, 0.06), (1.95, 0.10, 0.22), 0.03, 0.006, PIETRA)
        for sx in (-1, 1):
            s.cur([(sx * 0.05, 4.62, 0.12), (sx * 1.0, 4.66, 0.16), (sx * 1.75, 4.74, 0.20), (sx * 2.18, 4.92, 0.24)], [0.115, 0.110, 0.095, 0.040], 0.02, PIETRA); s.cur([(sx * 0.05, 4.75, 0.14), (sx * 1.0, 4.79, 0.18), (sx * 1.75, 4.86, 0.22), (sx * 2.20, 5.0, 0.26)], [0.034, 0.034, 0.034, 0.022], 0.006, METALLO)
        for i in range(-6, 7):
            x = i * 0.27; s.cap((x - 0.135, 4.08, 0.10), (x + 0.135, 4.30, 0.10), 0.018, 0.018, 0.003, PIETRA); s.cap((x + 0.135, 4.08, 0.10), (x - 0.135, 4.30, 0.10), 0.018, 0.018, 0.003, PIETRA)
    q = Scena(fa); q.ombre.append(lambda s: [_lume_vario(s, (x, y, z), ra, h, w, 0) for x, y, z, ra, h, w in lanterne])
    for x, y, z, ra, h, w in lanterne:
        q.sciolti += D.lanternina((x, y, z), ra, h, w)
    if letto is not None:
        q.dorme((0.0, ripiani[letto] + 0.10, -0.14), 1.62, "bimbo", seme, lume="tonda", raggio=2.2, china=8, triangoli=900, figura=D.sdraiata, sfera=((0.0, 0.0, 0.05), 1.10), cade=0.20, telo=(-0.25, 0.50), ginocchia=0.10)
    # sei lumi bastano per tutte: dove le lanterne sono più fitte
    for i, y in enumerate(ripiani[:-1]):
        if i != letto:
            suoi = [l for l in lanterne if abs(l[1] - y) < 0.1]
            for meta in ((lambda x: x < 0), (lambda x: x >= 0)):
                g = [l for l in suoi if meta(l[0])]
                if g and len(q.lumi) < 6:
                    q.lumi.append((float(np.mean([l[0] for l in g])), y + 0.36, 0.10, 1.9, 0.30))
    c, l = q.fatta(*BLOCCO, 0.022, 4600, _muro_pulito, luce=(0.015, 0.04, 0.12)); g = np.random.RandomState(seme + 1)
    return tinte_lumi(c, [(x, y + h * 0.5, z) + _tinta(g) for x, y, z, ra, h, _ in lanterne]), l


def scaffale_a():
    return _scaffale(7, None)


def scaffale_b():
    return _scaffale(19, 1)


def colonna_lanterne():
    """Un albero di lacca rossa: le lanterne appese tutto attorno, a spirale."""
    lum, quali = [], []
    def fa(s):
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.98 + 0.14 * liscio(0.24, 0.30, p[:, 1]), np.abs(p[:, 1] - 0.22) - 0.24), (0, 0.2, 0), 1.05, 0, PIETRA)
        s.piu(lambda p: (np.hypot(p[:, 0], p[:, 2]) - np.interp(p[:, 1], [0, 0.45, 0.9, 6.0, 8.2], [0.74, 0.62, 0.52, 0.47, 0.46]) - 0.014 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 16)) * 0.9, (0, 4.0, 0), 4.3, 0.02, PIETRA)
        for y, g in ((0.50, 0.66), (0.98, 0.545), (2.55, 0.520), (4.10, 0.505), (5.65, 0.490)):
            s.ane((0, y, 0), 1, g, 0.048, 0.006, METALLO)
        # una fascia d'oro che sale girando, e i rami con le lanterne
        a = np.linspace(0.4, 0.4 + 2 * np.pi * 2.2, 60); y = np.linspace(0.95, 5.8, 60); s.cat([(0.515 * np.sin(b), h, 0.515 * np.cos(b)) for b, h in zip(a, y)], [0.030] * 60, 0.004, METALLO)
        r = np.random.RandomState(6)
        for i in range(15):
            b = i * 2.399 + 0.3; h = 1.75 + 0.27 * i; ra = r.uniform(0.150, 0.205); d = 0.77; q = int(r.randint(0, 4)); al = ra * (2.6 if q == 1 else 2.0); u = V(np.sin(b), 0, np.cos(b)); e = u * d + V(0, h, 0)
            s.cur([tuple(u * 0.48 + V(0, h + 0.30, 0)), tuple(u * 0.66 + V(0, h + 0.42, 0)), tuple(e + V(0, 0.36, 0)), tuple(e + V(0, 0.22, 0))], [0.032, 0.026, 0.022, 0.014], 0.006, METALLO); lum.append((e[0], h + 0.20 - al * 0.5, e[2])); quali.append(((e[0], h + 0.20 - al, e[2]), ra, al, q))
    q = Scena(fa); fa(Forma(np.zeros((1, 3)) + 60.0)); fisse = tuple(quali[:15]); q.ombre.append(lambda s: [_lume_vario(s, *k, 0) for k in fisse]); q.sciolti += [k for c_, ra, al, w in fisse for k in D.lanternina(c_, ra, al, w, 14)]; q.lumi += [(0.9, 2.2, 0.5, 2.1, 0.3), (-0.8, 2.3, 0.6, 2.1, 0.3), (0.0, 2.2, -1.0, 2.1, 0.3), (0.95, 3.9, -0.1, 2.3, 0.3), (-0.6, 3.9, -0.75, 2.3, 0.3), (-0.4, 4.2, 0.9, 2.3, 0.3)]
    c, l = q.fatta((-1.06, -0.04, -1.06), (1.06, 8.08, 1.06), 0.024, 6200, lambda c, n: (c[:, 1] > 0.004) & (c[:, 1] < 8.02), luce=(0.015, 0.04, 0.12), passo_luce=0.05); g = np.random.RandomState(5)
    return tinte_lumi(c, [x + _tinta(g) for x in lum[:15]]), l


def _campana(y0, r, lati=24):
    """Una campana di tempio, larga `r` alla bocca: il labbro grosso, i fianchi dritti divisi in quattro riquadri di borchie, la spalla tonda. `y0`: l'altezza della bocca."""
    q = [tornito((0, y0, 0), [(a * r, b * r) for a, b in ((0.16, 0.80), (0.02, 0.88), (0.0, 0.955), (0.045, 1.0), (0.10, 0.985), (0.15, 0.905), (0.19, 0.880), (0.20, 0.900), (0.235, 0.895), (0.245, 0.862), (0.62, 0.825), (0.63, 0.850), (0.665, 0.845), (0.675, 0.812), (1.10, 0.770), (1.11, 0.800), (1.155, 0.790), (1.165, 0.750), (1.34, 0.700), (1.49, 0.600), (1.61, 0.430), (1.66, 0.22))], METALLO, lati)]
    for k in range(4):
        a = k * np.pi / 2
        for d in (-0.085, 0.085):
            q.append(tubo([(r * w * np.sin(a + d), y0 + h * r, r * w * np.cos(a + d)) for h, w in ((0.24, 0.875), (0.64, 0.840), (1.12, 0.788))], [0.020 * r] * 3, METALLO, 5, 1))
        for i in range(3):
            for j in range(3):
                b = a + np.pi / 4 + (j - 1) * 0.335; h = 0.765 + 0.122 * i; w = np.interp(h, [0.675, 1.10], [0.812, 0.770]); q.append(borchia((r * w * np.sin(b), y0 + h * r, r * w * np.cos(b)), (np.sin(b), 0.08, np.cos(b)), 0.044 * r, METALLO, 1.05, 7))
        q.append(borchia((r * 0.848 * np.sin(a + np.pi / 4), y0 + 0.43 * r, r * 0.848 * np.cos(a + np.pi / 4)), (np.sin(a + np.pi / 4), 0.08, np.cos(a + np.pi / 4)), 0.115 * r, METALLO, 0.30, 12))      # dove batteva il martello
    return q


def colonna_guerrieri():
    """Quattro guerrieri di bronzo dormono in piedi, schiena alla colonna; il capitello è una campana, come quella che hanno in testa. Raggio 1."""
    def fa(s):
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - np.interp(p[:, 1], [3.42, 3.60, 4.60, 4.95, 5.10], [0.90, 0.80, 0.70, 0.55, 0.30]), np.maximum(3.46 - p[:, 1], p[:, 1] - 5.10)) * 0.8, (0, 4.2, 0), 1.35, 0, METALLO)      # il pieno della campana: quello che si vede lo fa il tornio
        s.ell((0, 0.33, 0), (0.74, 0.045, 0.74), 0.03, CERA, onda=lambda p: 0.020 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 5) + 0.012 * np.cos(p[:, 0] * 13 + p[:, 2] * 9))
        g = np.random.RandomState(3)
        for i in range(9):
            a = i * 0.698 + 0.35; _goccia(s, 1.000 * np.sin(a), 3.36, 1.000 * np.cos(a), g.uniform(0.028, 0.045), g.uniform(0.10, 0.36), 0.04)
    # la base e il fusto a otto facce si fanno al tornio, con gli spigoli vivi; sul fusto, più su, la spirale quadrata
    def ottagono(p, r):
        a = np.arctan2(p[:, 0], p[:, 2]); g = np.round(a / (np.pi / 4)) * np.pi / 4; return p[:, 0] * np.sin(g) + p[:, 2] * np.cos(g) - r
    otto = lambda profilo: sposta(spigola(tornito((0, 0, 0), [(y, r * 1.0824) for y, r in profilo], PIETRA, 8), 28), (giro(1, 22.5), V(0, 0, 0), 1.0))
    q = Scena(fa); extra = []; fusto = [(0.30, 0.42), (3.40, 0.38), (3.60, 0.46)]
    for y in (5.28, 6.16, 7.04):
        fusto += [(y - 0.030, 0.46), (y - 0.018, 0.435), (y + 0.018, 0.435), (y + 0.030, 0.46)]
    q.sciolti += [otto([(-0.02, 0.90), (0.150, 0.90), (0.185, 0.865), (0.185, 0.800), (0.225, 0.800), (0.240, 0.830), (0.300, 0.830), (0.330, 0.800), (0.330, 0.0)]), otto(fusto + [(8.05, 0.46)])]
    q.ombre.append(lambda s: s.piu(lambda p: np.minimum(np.maximum(ottagono(p, 0.86), p[:, 1] - 0.33), np.maximum(ottagono(p, 0.42), p[:, 1] - 8.05)), (0, 4, 0), 4.3, 0, PIETRA))
    for i in range(8):
        R = giro(1, 45 * i); k = 0.115
        for y in (5.72, 6.60):
            giri = [(-k, -k), (k, -k), (k, k), (-k * 0.6, k), (-k * 0.6, -k * 0.35), (k * 0.35, -k * 0.35), (k * 0.35, k * 0.35)]; q.sciolti.append(tubo([tuple(R @ V(b, y + c_, 0.466)) for b, c_ in giri], [0.017] * 7, METALLO, 4, 1, 0.9))
    for k, (chi, sc, ch, pi_) in enumerate((("forte", 1.42, 18, 6), ("vecchio", 1.38, 24, -8), ("quieta", 1.44, 20, -5), ("forte", 1.40, 26, 10))):
        a = 45 + 90 * k; q.dorme((0.40 * np.sin(np.radians(a)), 0.32, 0.40 * np.cos(np.radians(a))), sc, chi, 61 + 7 * k, yaw=a, china=ch, piega=pi_, lume="", fondo=0.70, triangoli=520, figura=D.guerriero, sfera=((0, 0.92, 0), 1.10))
        b = q.corpi[-1][1]; w = b[1] + b[0] @ V(0.140, 0.52, 0.325 * 0.85 + 0.03) * sc; q.mani.append(("sola", (b[0], w, 1.20))); q.lumi.append((w[0], w[1] + 0.12, w[2], 3.0, 0.10)); _armato(q, 0.70, False); extra.append((w, b))
    q.dopo = lambda s: [s.cap(tuple(w + V(0, 0.30, 0)), tuple(w + V(0, 0.48, 0) - b[0] @ V(0, 0, 0.03)), 0.011, 0.011, 0.004, METALLO) for w, b in extra]
    q.sciolti += _campana(3.36, 1.0, 24); return q.fatta((-1.10, -0.04, -1.10), (1.10, 8.08, 1.10), 0.033, 5200, lambda c, n: (c[:, 1] > 0.004) & (c[:, 1] < 8.02), passo_luce=0.05, mani=560)


def guardiano():
    """Ai lati della porta da cui si entra: dovevano svegliare tutti se arrivava qualcuno. Dormono sulla spada."""
    def fa(s):
        s.sca((0, 0.12, 0.0), (0.80, 0.13, 0.70), 0.03, 0, PIETRA); s.sca((0, 0.34, 0.0), (0.70, 0.12, 0.60), 0.03, 0.02, PIETRA); s.sca((0, 0.235, 0.0), (0.735, 0.030, 0.635), 0.01, 0.004, METALLO); s.ell((0, 0.47, 0.08), (0.62, 0.08, 0.46), 0.06, CERA, onda=lambda p: 0.012 * np.cos(p[:, 0] * 11) * np.cos(p[:, 2] * 9))
        g = np.random.RandomState(7)
        for x in (-0.60, -0.34, -0.05, 0.27, 0.55):
            _goccia(s, x, 0.47, 0.60, g.uniform(0.040, 0.060), g.uniform(0.16, 0.44), 0.05)
    q = Scena(fa); q.dorme((0, 0.46, -0.06), 1.74, "vecchio", 17, china=21, piega=9, lume="", fondo=0.80, triangoli=1300, figura=D.guerriero, sfera=((0, 0.92, 0), 1.10))
    b = q.corpi[0][1]; w = b[1] + b[0] @ V(0.140, 0.52, 0.325 * 0.90 + 0.03) * 1.74; q.mani.append(("sola", (UNO, w, 1.42))); q.lumi.append((w[0], w[1] + 0.14, w[2], 4.4, 0.12)); _armato(q, 0.80)
    q.dopo = lambda s: s.cap(tuple(w + V(0, 0.36, 0)), tuple(w + V(0, 0.58, -0.03)), 0.013, 0.013, 0.004, METALLO)
    return q.fatta((-0.95, -0.04, -0.85), (0.95, 4.10, 0.95), 0.0225, 7600, lambda c, n: c[:, 1] > 0.004, passo_luce=0.04)


def portone():
    """La porta da cui si entra, chiusa alle spalle: due battenti di bronzo e, a cavallo della fessura, chi dorme. Le mani reggono la lanterna che fa da serratura; la cera colata dall'architrave gli fa da
    capelli e più sotto ha sigillato i battenti. z = 0 il piano dei battenti."""
    b = (giro(0, 9), V(0, 3.05, -0.52), 8.4); man = (giro(0, 4), V(0, 1.10, 0.40), 3.5)
    def fessura(s):
        s.meno(lambda p: np.maximum(np.abs(p[:, 0]) - 0.024, -0.03 - p[:, 2]), (0, 2.4, 0.3), 2.8, 0.012)
    def viso(g):
        D.volto(g, "forte", 0.0, METALLO); g.meno(lambda p: np.abs(p[:, 0]) - 0.0024, (0, 0, 0), 0.2, 0.0012)
    def fa(s):
        s.sca((1.98, 2.42, -0.02), (0.27, 2.46, 0.34), 0.05, 0, PIETRA, True); s.sca((1.98, 0.22, 0.0), (0.33, 0.23, 0.42), 0.04, 0.02, PIETRA, True); s.sca((0, 5.02, 0.0), (2.42, 0.33, 0.44), 0.06, 0.02, PIETRA)
        s.cat([(1.66, 0.45, 0.30), (1.66, 4.66, 0.30)], [0.035, 0.035], 0.01, METALLO, True)
        s.sca((0.86, 2.36, -0.04), (0.86, 2.36, 0.10), 0.02, 0, METALLO, True)
        for y in (0.16, 1.62, 4.52):                                                      # le fasce, coi chiodi a testa grossa
            s.sca((0.86, y, 0.05), (0.83, 0.095, 0.05), 0.02, 0.004, METALLO, True)
            for k in range(5):
                s.ell((0.20 + 0.33 * k, y, 0.10), (0.052, 0.052, 0.040), 0.006, METALLO, True)
        for x in (0.10, 1.58):
            s.sca((x, 2.36, 0.05), (0.070, 2.30, 0.04), 0.02, 0.004, METALLO, True)
        # il mantello: pieghe che scendono dal collo e si aprono sui battenti, le maniche che portano alle mani
        def mantello(p):
            x, y, z = p.T; w = np.interp(y, [0.10, 0.9, 1.55, 1.90, 2.06, 2.20], [1.36, 1.20, 1.06, 0.84, 0.52, 0.46]); u = np.clip(np.abs(x) / w, 0, 1.2); f = 0.045 * np.cos(np.abs(x) / w * 17 + 0.6 * np.sin(y * 2.2)) * liscio(0.10, 0.30, u) * liscio(2.12, 1.80, y)
            return np.maximum(np.maximum(z - 0.08 - 0.30 * np.sqrt(np.clip(1 - u ** 2, 0, 1)) * np.interp(y, [0.1, 1.2, 1.9, 2.2], [0.75, 1.0, 0.62, 0.70]) - f, (np.abs(x) - w) * 0.9), np.maximum(0.09 - y, y - 2.20 + 0.10 * np.exp(-(x / 0.16) ** 2))) * 0.75
        s.piu(mantello, (0, 1.3, 0.1), 1.95, 0.03, METALLO)
        def manica(p):                                                                   # la manica larga: sopra segue il braccio, sotto pende, con le pieghe che partono dal polso e il bordo più spesso
            x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]; su = np.interp(x, [0.26, 0.45, 0.70, 0.88, 1.00, 1.08], [1.20, 1.27, 1.52, 1.62, 1.50, 1.25]); giu = np.interp(x, [0.26, 0.38, 0.60, 0.80, 0.98, 1.08], [0.92, 0.56, 0.44, 0.52, 0.84, 1.20]); m, h = (su + giu) / 2, np.maximum((su - giu) / 2, 0.02); k = np.clip((y - m) / h, -1.3, 1.3)
            a = np.arctan2(y - 1.10, x - 0.20); lontano = np.hypot(x - 0.20, y - 1.10); f = 0.034 * np.cos(a * 11 + 2.2 * np.sin(lontano * 3.1)) * liscio(0.08, 0.40, lontano) + 0.022 * liscio(0.085, 0.060, y - giu)
            fz = np.interp(x, [0.26, 0.60, 1.02], [0.45, 0.38, 0.20]) + 0.14 * np.sqrt(np.clip(1 - k * k, 0, 1)) + f
            return np.maximum.reduce([z - fz, 0.05 - z, (np.abs(y - m) - h) * 0.8, 0.25 - x, x - 1.085]) * 0.70
        s.piu(manica, (0, 1.05, 0.30), 1.45, 0.05, METALLO); s.cat([(0.70, 1.92, 0.12), (0.88, 1.50, 0.20)], [0.20, 0.20], 0.12, METALLO, True)
        # la cera: dall'architrave attorno al viso, poi giù; e sotto la lanterna, sulla fessura
        s.ell((0, 3.46, -0.42), (0.86, 1.06, 0.50), 0.10, CERA, onda=lambda p: 0.026 * np.cos(np.arctan2(p[:, 0], p[:, 1] - 2.9) * 13 + 3 * p[:, 2]))
        for sx in (-1, 1):
            for i in range(6):
                w = 0.05 * np.sin(i * 2.3 + sx); _ciocca(s, [(sx * (0.08 + 0.11 * i), 4.72, 0.18 - 0.01 * i), (sx * (0.42 + 0.085 * i), 4.12 - 0.02 * i, 0.26 - 0.02 * i), (sx * (0.76 + 0.050 * i), 3.40 - 0.05 * i, 0.22 - 0.02 * i), (sx * (0.86 + 0.065 * i + w), 2.72, 0.22 - 0.015 * i), (sx * (0.84 + 0.105 * i + w), 2.10 - 0.16 * ((i * 5) % 4), 0.24 - 0.02 * i)], [0.085, 0.105, 0.100, 0.088, 0.045], 0.04, seme=i * 1.3 + sx)
        coltre(s, lambda x: 4.98 + 0.02 * np.sin(x * 3), -2.3, 2.3, [(-2.05, 0.070, 3.9), (-1.76, 0.050, 4.4), (1.70, 0.060, 4.2), (2.08, 0.085, 3.5), (1.42, 0.045, 4.55), (-1.40, 0.055, 4.5)], lambda x, y: np.where(y > 4.68, 0.44, 0.33), (0, 4.6, 0.3), 2.8, sp=0.045, k=0.06, fascia=0.16, dietro=0.05, seme=2, unione=0.12)
    def sigillo(s):
        fessura(s)
        s.cat([(0.0, 1.06, 0.50), (0.02, 0.80, 0.56), (-0.02, 0.45, 0.50), (0.01, 0.10, 0.52)], [0.10, 0.075, 0.065, 0.10], 0.06, CERA, dentro=0.03); s.cat([(-0.13, 1.06, 0.46), (-0.15, 0.78, 0.50), (-0.14, 0.52, 0.46)], [0.050, 0.038, 0.050], 0.04, CERA); s.cat([(0.14, 1.06, 0.46), (0.17, 0.88, 0.50), (0.16, 0.70, 0.48)], [0.045, 0.034, 0.045], 0.04, CERA)
        s.ell((0, 0.02, 0.50), (0.42, 0.09, 0.26), 0.06, CERA); s.ell((0, 1.10, 0.44), (0.20, 0.045, 0.16), 0.05, CERA)
    q = Scena(fa); q.dopo = sigillo; conta = lambda p: 1.0 + 5.0 * np.exp(-(((np.abs(p[:, 0]) - 0.035) / 0.030) ** 2 + (p[:, 1] / 0.020) ** 2)) + 5.0 * np.exp(-((p[:, 0] / 0.032) ** 2 + ((p[:, 1] + 0.058) / 0.024) ** 2)) - 0.6 * (p[:, 2] < 0.02)
    q.pronti.append((_senza_collo(taglia(pelle(viso, (-0.105, -0.16, -0.125), (0.105, 0.145, 0.135), 0.0029, 6500, luce=(0.004, 0.012, 0.03), peso=conta), lambda c: (c[:, 2] > -0.012) & (c[:, 1] < 0.112) & (np.abs(c[:, 0]) < 0.078))), b, viso))
    lume = lambda g: (D.mani(g, (0, 0, 0), 0.080, METALLO), D.lanterna(g, (0, 0, 0), 0.080, 0.165, "esa")); q.pronti.append((unite(D.mani_fatte(0.080, METALLO, 8, 3), D.lanterna_fatta()), man, lume)); w = man[1] + man[0] @ V(0, 0.10, 0) * 3.5; q.lumi.append((w[0], w[1], w[2], 4.4, 0.28))
    return q.fatta((-2.46, -0.04, -0.36), (2.46, 5.38, 1.05), 0.0235, 12500, lambda c, n: (c[:, 1] > 0.004) & (c[:, 2] > -0.16), passo_luce=0.045)


# ------------------------------------------------------------------ la Camera delle Offerte: tutto quello che la gente ha lasciato perché qualcuno si svegliasse
def _moneta(dove, su, r, giro_=0.0, storta=0.0):
    """Una moneta col buco quadro, posata: `su` è la sua faccia. Quaranta triangoli."""
    v = V(*su); v = v / np.linalg.norm(v); u = np.cross(v, V(0.3, 0.1, 1.0)); u /= np.linalg.norm(u); w = np.cross(v, u); u, w = np.cos(giro_) * u + np.sin(giro_) * w, np.cos(giro_) * w - np.sin(giro_) * u; o = V(*dove); g = np.linspace(0, 2 * np.pi, 12, endpoint=False) + np.pi / 4; sp = r * 0.17
    e = [np.cos(a) * u + np.sin(a) * w for a in g]; P = [o + r * q for q in e] + [o + r * q + v * sp for q in e] + [o + r * q + v * sp for q in e] + [o + r * 0.44 * e[k] + v * sp * 0.75 for k in (0, 3, 6, 9)]; N = e + e + [v] * 16; f = []
    for i in range(12):
        j = (i + 1) % 12; f += [(i, j, 12 + j), (i, 12 + j, 12 + i)]; k = 36 + (i // 3); f.append((24 + i, 24 + j, k if i % 3 < 2 else 36 + ((i // 3 + 1) % 4)))
        if i % 3 == 1:
            f.append((24 + j, 36 + ((i // 3 + 1) % 4), k))
    P, N = np.array(P), np.array(N); f = np.array(f, np.int64); fn = np.cross(P[f[:, 1]] - P[f[:, 0]], P[f[:, 2]] - P[f[:, 0]]); storti = (fn * N[f].mean(1)).sum(1) < 0; f[storti] = f[storti][:, ::-1]; n = len(P)
    return [P, N, np.full(n, METALLO), f, np.full(n, 0.78), np.full(n, 0.75)]


def _semina(fa, punti, verso, r, seme=0, storte=0.35, tieni=None):
    """Monete posate su una forma: `punti` da cui si lasciano cadere, `verso` dove cadono, `tieni(dove, faccia)` quali restano."""
    g = np.random.RandomState(seme); w = posa(fa, punti, verso, 1.0); e = 0.01; r_ = []
    def campo(q):
        f = Forma(q); fa(f); return f.d
    n = np.stack([campo(w + e * V(*[float(i == k) for k in range(3)])) - campo(w - e * V(*[float(i == k) for k in range(3)])) for i in range(3)], 1); n /= np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]; d = campo(w)
    for q, v, k in zip(w, n, d):
        if abs(k) < 0.025 and (tieni is None or tieni(q, v)):
            v = v + g.normal(0, storte * 0.5, 3); a = r * g.uniform(0.80, 1.15); r_.append(_moneta(q + v / np.linalg.norm(v) * a * 0.10, v, a, g.uniform(0, 6.28)))
    return r_


def offerte():
    """L'occhio pieno di monete: chi le contava ci si è addormentato sopra, e le monete sono traboccate dalla palpebra fino a terra. Attorno i doni: vasi col nastro, monete infilate a mazzi."""
    o = Occhio(a=1.92, yc=1.40, hu=2.70, hl=1.02, cala=0.76, seme=33)
    def oro(s):
        ruvido = lambda p: 0.030 * (rumore(p * 11.0, 1.0, 3) - 0.5) + 0.10 * (rumore(p * 2.6, 1.0, 5) - 0.5)
        s.ell((0.0, 0.35, -0.16), (1.72, 0.92, 0.50), 0.10, METALLO, onda=ruvido); s.ell((0.95, 0.80, -0.20), (0.62, 0.80, 0.34), 0.12, METALLO, onda=ruvido); s.ell((-1.02, 0.72, -0.22), (0.52, 0.56, 0.32), 0.12, METALLO, onda=ruvido)
        for x, y, z, r in ((-0.46, 0.36, 0.20, 0.54), (0.44, 0.20, 0.24, 0.42), (-0.16, 0.06, 0.27, 0.70), (0.98, 0.04, 0.24, 0.27), (-1.22, 0.03, 0.22, 0.20)):      # tre mucchi disuguali, scesi dal davanzale
            s.ell((x, y, z), (r, r * 0.62, 0.13), 0.12, METALLO, onda=ruvido)
    def fa(s):
        o.muro(s); oro(s)
        for x, y, z, r, h in ((-1.28, 1.16, 0.02, 0.19, 0.46), (1.36, 1.42, -0.04, 0.15, 0.36), (-0.92, 1.18, 0.12, 0.13, 0.27)):      # i vasi, col coperchio e il nastro
            s.piu(lambda p, x=x, y=y, z=z, r=r, h=h: np.maximum(np.hypot(p[:, 0] - x, p[:, 2] - z) - r * np.interp((p[:, 1] - y) / h, [0, 0.12, 0.45, 0.72, 0.86, 0.92, 1.0], [0.52, 0.72, 1.0, 0.82, 0.50, 0.58, 0.58]), np.abs(p[:, 1] - y - h / 2) - h / 2) * 0.8, (x, y + h / 2, z), h * 0.75, 0.01, CARNE); s.ell((x, y + h * 1.02, z), (r * 0.62, r * 0.24, r * 0.62), 0.01, STOFFA); s.ane((x, y + h * 0.89, z), 1, r * 0.54, r * 0.10, 0.004, VESTE)
        for x, y, z, l, a in ((0.62, 1.60, 0.02, 0.34, 0.5), (-0.46, 1.10, 0.30, 0.30, -0.7)):                                         # i mazzi: monete infilate in uno spago
            u = V(np.cos(a), 0.28, np.sin(a) * 0.5); u /= np.linalg.norm(u); n = 9
            for j in range(n):
                s.piu(lambda p, c=V(x, y, z) + u * l * (j / (n - 1) - 0.5): np.maximum(np.linalg.norm((p - c) - ((p - c) @ u)[:, None] * u, axis=1) - 0.078, np.abs((p - c) @ u) - 0.0125), tuple(V(x, y, z) + u * l * (j / (n - 1) - 0.5)), 0.09, 0.0, METALLO)
    q = Scena(fa); q.dorme((-0.02, 1.02, -0.18), 1.46, "vecchio", 9, china=27, piega=13, gira=-6, pende=3, raggio=3.8, triangoli=1300, figura=D.seduta, sfera=((0, 0.60, 0.05), 1.06), fondo=0.62, largo=0.92)
    g = np.random.RandomState(8); alto = [(x, 1.30, z) for x, z in zip(g.uniform(-1.42, 1.40, 260), g.uniform(-0.30, 0.42, 260))]; davanti = [(x, y, 1.2) for x, y in zip(g.uniform(-1.10, 1.15, 90), g.uniform(0.04, 0.62, 90))]
    q.tardi.append(lambda tutto: _semina(tutto, alto, (0, -1, 0), 0.084, 1, 0.22, lambda q, v: q[1] < 1.02 and v[1] > 0.62)[:78] + _semina(tutto, davanti, (0, 0, -1), 0.084, 2, 0.22, lambda q, v: v[1] > 0.34)[:24])      # coricate sui mucchi: né sull'arco né addosso a chi dorme
    return q.fatta(*BLOCCO, 0.024, 9600, _muro_pulito)



# ------------------------------------------------------------------ l'ultima sala: uno solo ha gli occhi aperti
def _gocce_a_caso(g, da, a, alto, giu, passo=(0.16, 0.34), larga=(0.035, 0.075), rare=2.2):
    """Le colate lungo un orlo, mai a passo uguale: [(dove, mezza larghezza, fin dove scende)…]; solo qualcuna arriva in fondo."""
    r, x = [], da + g.uniform(0.02, passo[0])
    while x < a - 0.02:
        lunga = g.rand() ** rare; r.append((x, g.uniform(*larga) * (1 + 0.5 * lunga), alto - (alto - giu) * (0.10 + 0.90 * lunga))); x += g.uniform(*passo)
    return r


def _monte(s, c, prof, strati, seme=0, k=0.05, giro_=0.74, passo=(0.16, 0.34), larga=(0.035, 0.075)):
    """Cera colata tutt'attorno a qualcosa, una mano sull'altra: `prof` = (altezze, raggi x, raggi z) del cuore; `strati` = [(da che altezza, fin dove arrivano le lingue più lunghe,
    spessore)…], dal più vecchio al più nuovo, che sta sopra agli altri e finisce prima."""
    cx, cz = c; Y, RX, RZ = [np.array(q, float) for q in prof]; R = float(RX.mean() + RZ.mean()) / 2; alto = float(Y[-1]); cc, rr = (cx, alto / 2, cz), np.hypot(alto / 2, max(RX.max(), RZ.max())) + 0.20
    def piano(p):
        x, y, z = p[:, 0] - cx, p[:, 1], p[:, 2] - cz; rx, rz = np.interp(y, Y, RX), np.interp(y, Y, RZ); e = np.sqrt((x / rx) ** 2 + (z / rz) ** 2)
        return np.stack([np.arctan2(x / rx, z / rz) * R, y, (e - 1) * np.minimum(rx, rz) * 0.92], 1)
    s.piu(lambda p: np.maximum(np.maximum(piano(p)[:, 2] - 0.012 * np.cos(np.arctan2(p[:, 0] - cx, p[:, 2] - cz) * 9 + p[:, 1] * 3), -p[:, 1]), p[:, 1] - alto) * 0.9, cc, rr, k, CERA)
    for i, (da, giu, sp) in enumerate(strati):
        g = np.random.RandomState(seme + i * 13); fine = np.pi * R * giro_; coltre(s, lambda x, da=da: da + 0.03 * np.sin(x * 2.1 + i), -fine, fine, _gocce_a_caso(g, -fine, fine, da, giu, passo, larga), lambda x, y: 0 * x, cc, rr, sp=sp, k=0.06, fascia=0.10, dietro=-0.30,
                                                                                    seme=seme + i, unione=0.10, storta=0.03, labbro=0.04, piega=piano)


def _catena(a, b, r=0.012, maglie=11, cala=0.05):
    """Una catena tesa, da `a` a `b`: un filo che a ogni maglia si gonfia."""
    a, b = V(*a), V(*b); n = maglie * 2 + 1; t = np.linspace(0, 1, n); q = a + (b - a) * t[:, None]; q[:, 1] -= cala * np.linalg.norm(b - a) * np.sin(np.pi * t); return tubo(q, [r * (1.35 if i % 2 else 0.62) for i in range(n)], METALLO, 5, 1, 0.9)


TESTA_G = (giro(0, 9), V(0, 1.74, 0.10), 5.6)             # la testa del gigante (uno vale cinque metri)
AUREOLA_G = V(0, 1.86, 0.07)


@functools.lru_cache(maxsize=None)
def _lacrime_viso(come=True):
    """Le lacrime di cera di chi non chiude gli occhi: dalla palpebra di sotto giù per la guancia, che seguono."""
    righe = []
    for da, a, y1, r in ((0.0290, 0.0265, -0.066, 0.0030), (0.0455, 0.0385, -0.094, 0.0040)):
        t = np.linspace(0, 1, 9); q = posa(lambda g: D.volto(g, "forte", 0.0, CARNE, come), np.stack([da + (a - da) * t + 0.0012 * np.sin(t * 7), -0.0165 + (y1 + 0.0165) * t, 0 * t], 1), (0, 0, -1), 0.16, 80); q[1:-1, 2] = (q[:-2, 2] + q[1:-1, 2] * 2 + q[2:, 2]) / 4
        righe.append(([tuple(w + V(0, 0, 0.0008)) for w in q], [r * k for k in (0.75, 0.95, 1.05, 0.95, 0.85, 0.85, 0.95, 1.25, 1.45)]))
    return righe


def _viso_desto(m, come=True):
    """Il volto di chi non può dormire, nelle misure di un volto: la fascia che regge gli uncini, gli occhi spalancati, le lacrime di cera."""
    def fa(g):
        D.volto(g, "forte", 0.0, m, come); g.cur([(-0.0850, 0.082, 0.004), (-0.056, 0.104, 0.062), (0, 0.113, 0.088), (0.056, 0.104, 0.062), (0.0850, 0.082, 0.004)], [0.0060, 0.0072, 0.0082, 0.0072, 0.0060], 0.002, METALLO); g.ell((0, 0.116, 0.093), (0.0135, 0.0175, 0.0090), 0.002, METALLO)
        for q, r in _lacrime_viso(come):
            g.cat(q, r, 0.0040, CERA, True, dentro=0.0015)
    return fa


def gigante():
    """L'unico che ha gli occhi aperti: un gigante di bronzo affogato nella cera fino al petto. Regge la prima lanterna; gli uncini gli tengono alzate le palpebre, le catene li tirano dall'aureola.
    È grande come tutta la parete: si scolpisce in misure da nicchia (uno vale cinque metri) e nel gioco si ingrandisce. Il suo bronzo è la «pietra» della materia."""
    mano = (giro(0, -5), V(0, 0.20, 1.03), 2.85); punti = []
    def corpo(s):
        s.cat([(0, 1.30, 0.0), (0, 0.86, -0.05)], [0.27, 0.36], 0, PIETRA); s.ell((0, 0.55, -0.05), (0.98, 0.58, 0.38), 0.12, PIETRA); s.cat([(0.24, 1.00, -0.03), (0.72, 0.93, -0.04), (1.06, 0.78, 0.02)], [0.20, 0.24, 0.25], 0.07, PIETRA, True)
        for i in range(3):                                                                # la gorgiera a falde
            s.ane((0, 1.06 - 0.080 * i, 0.0), 1, 0.41 + 0.085 * i, 0.034, 0.02, METALLO, sch=0.88)
        for i in range(4):                                                                # gli spallacci, ognuno col suo orlo
            w = giro(2, -14 - 9 * i); q = V(1.00 + 0.060 * i, 1.00 - 0.145 * i, 0.03); s.ell(tuple(q), (0.37 - 0.02 * i, 0.130, 0.42), 0.012, PIETRA, True, gira=w); s.ell(tuple(q + w @ V(0.03, -0.085, 0)), (0.378 - 0.02 * i, 0.030, 0.432), 0.004, METALLO, True, gira=w)
        s.cat([(1.12, 0.72, 0.06), (1.12, 0.30, 0.46)], [0.22, 0.20], 0.03, PIETRA, True); s.cat([(1.12, 0.28, 0.46), (0.68, 0.22, 0.84), (0.27, 0.20, 0.99)], [0.205, 0.165, 0.115], 0.03, PIETRA, True)
        for g, r in ((0.16, 0.176), (0.52, 0.160), (0.94, 0.138)):
            q = V(0.68, 0.22, 0.84) * (1 - g) + V(0.27, 0.20, 0.99) * g; s.ell(tuple(q), (0.036, r, r), 0.004, METALLO, True, gira=giro(1, 20))
        # la cera: tre mani, una sull'altra, che scendono dal petto e si allargano ai suoi piedi
        _monte(s, (0, -0.02), ([0.0, 0.14, 0.38, 0.62, 0.86], [1.72, 1.52, 1.28, 1.08, 0.66], [0.95, 0.82, 0.62, 0.47, 0.30]), [(0.34, 0.02, 0.045), (0.60, 0.10, 0.085), (0.84, 0.26, 0.110)], 5, 0.07)
        # i capelli: mille anni di colate, dalla scriminatura giù per le tempie, sulle spalle, sul petto
        s.ell((0, 1.95, 0.03), (0.585, 0.73, 0.44), 0.10, CERA, onda=lambda p: 0.020 * np.cos(np.arctan2(p[:, 0], p[:, 1] - 1.7) * 15 + 3 * p[:, 2]))
        for sx in (-1, 1):
            for i in range(9):
                w = 0.05 * np.sin(i * 2.3 + sx); r = 1.0 + 0.14 * np.sin(i * 1.7 + sx * 2)
                _ciocca(s, [(sx * (0.03 + 0.030 * i), 2.62 - 0.018 * i, 0.10 - 0.02 * i), (sx * (0.36 + 0.030 * i), 2.40 - 0.045 * i, 0.32 - 0.045 * i), (sx * (0.545 + 0.022 * i), 1.98 - 0.05 * i, 0.30 - 0.055 * i), (sx * (0.57 + 0.030 * i + w * 0.5), 1.50, 0.27 - 0.050 * i),
                            (sx * (0.55 + 0.060 * i), 1.14 - 0.02 * i, 0.32 - 0.030 * i), (sx * (0.52 + 0.095 * i + w), 0.92 - 0.04 * i - 0.10 * ((i * 5) % 3), 0.46 - 0.028 * i)], [0.055 * r, 0.074 * r, 0.074 * r, 0.070 * r, 0.066 * r, 0.036], 0.03, seme=i * 1.3 + sx)
    def candele(s):
        if not punti:
            giu = [(-0.34, 3.2, 0.06), (-0.17, 3.2, 0.12), (0.02, 3.2, 0.10), (0.21, 3.2, 0.14), (0.38, 3.2, 0.04), (0.78, 2.0, 0.10), (0.94, 2.0, 0.16), (1.12, 2.0, 0.04), (1.02, 2.0, -0.06), (-0.74, 2.0, 0.14), (-0.90, 2.0, 0.02), (-1.06, 2.0, 0.14), (-1.18, 2.0, 0.00)]; punti.extend(posa(corpo, giu, (0, -1, 0), 1.0))
        for j, (w, h, r) in enumerate(zip(punti, (0.13, 0.20, 0.27, 0.17, 0.11, 0.16, 0.26, 0.12, 0.19, 0.22, 0.13, 0.28, 0.15), (0.034, 0.038, 0.042, 0.036, 0.032) + (0.040, 0.046, 0.036, 0.040) * 2)):
            s.ell(tuple(w), (r * 2.0, 0.030, r * 1.9), 0.04, CERA); D.candela(s, tuple(w - V(0, 0.02, 0)), h, r, seme=j * 1.9, k=0.022)
    q = Scena(corpo); q.dopo = candele; viso = _viso_desto(PIETRA, "stanco")
    from sale_attrezzi import pelle as fatta
    conta = lambda p: 1.0 + 6.0 * np.exp(-(((np.abs(p[:, 0]) - 0.035) / 0.032) ** 2 + ((p[:, 1] - 0.004) / 0.030) ** 2)) + 4.0 * np.exp(-((p[:, 0] / 0.034) ** 2 + ((p[:, 1] + 0.055) / 0.026) ** 2)) - 0.6 * (p[:, 2] < 0.02)
    v = taglia(fatta(viso, (-0.108, -0.16, -0.125), (0.108, 0.150, 0.135), 0.0027, 9000, luce=(0.004, 0.012, 0.03), peso=conta, intera=30), lambda c: (c[:, 2] > -0.02) & (c[:, 1] > -0.125))
    q.pronti.append((v, TESTA_G, viso)); q.sciolti += [sposta(u, TESTA_G) for u in D.fili(0.110) + D.iridi_stanche()]; q.occhi = [TESTA_G[1] + TESTA_G[0] @ V(sx * 0.0335, 0.0012, 0.0800) * TESTA_G[2] for sx in (-1, 1)]; q.largo_occhi = 0.020 * TESTA_G[2]
    lume = lambda g: (D.mani(g, (0, 0, 0), 0.080, PIETRA), D.lanterna(g, (0, 0, 0), 0.080, 0.165, "esa")); q.pronti.append((unite(D.mani_fatte(0.080, PIETRA, 9, 4), D.lanterna_fatta()), mano, lume))
    for sx in (-1, 1):                                                                    # dalla fascia all'aureola: sei catene aperte a ventaglio
        for (x, _), g in zip(D.UNCINI_STANCHI, (15, 31, 47)):
            a = TESTA_G[1] + TESTA_G[0] @ V(sx * x * 1.16, 0.114, 0.090 - 0.16 * max(x - 0.029, 0)) * 5.6; q.sciolti.append(_catena(a, AUREOLA_G + V(sx * 1.00 * np.sin(np.radians(g)), 1.00 * np.cos(np.radians(g)), 0.0), 0.0125, 9, 0.03))
    w = mano[1] + mano[0] @ V(0, 0.10, 0) * 2.85; q.lumi += [(0, w[1], w[2], 3.1, 0.28), (0.02, 3.02, 0.12, 1.3, 0.06), (0.98, 1.58, 0.14, 1.2, 0.06), (-0.98, 1.60, 0.14, 1.2, 0.06)]
    return q.fatta((-1.86, -0.02, -0.30), (1.86, 3.14, 1.30), 0.0225, 14500, lambda c, n: (c[:, 2] > -0.05) & (c[:, 1] > 0.004), luce=(0.03, 0.08, 0.20), passo_luce=0.05)


def aureola():
    """Dietro la testa del gigante: due cerchi, dodici cornici a mandorla coi tre uncini e in ognuna un lume, i raggi disuguali, le maglie fra un cerchio e l'altro. Reti fatte a mano; uno vale cinque metri."""
    g = np.random.RandomState(12); pezzi, lum = [], []; giro_ = lambda r, a, z=0.0: V(r * np.sin(a), r * np.cos(a), z)
    for r, sp in ((0.84, 0.020), (1.00, 0.030), (1.045, 0.012)):
        a = np.linspace(0, 2 * np.pi, 73); pezzi.append(tubo([giro_(r, x, 0.02 if r == 1.0 else 0.0) for x in a], [sp] * 73, METALLO, 7, 1))
    for i in range(12):
        a = i * np.pi / 6 + np.pi / 12; alta = 0.36 if i % 2 else 0.29; c = 1.03 + alta / 2; u, v = giro_(1, a), giro_(1, a + np.pi / 2)
        for sx in (-1, 1):                                                                # la mandorla, spessa in basso e aguzza in cima
            t = np.linspace(0, 1, 10); pezzi.append(tubo([u * (1.03 + alta * k) + v * sx * 0.105 * np.sin(np.pi * k ** 0.80) for k in t], [0.017 - 0.009 * k for k in t], METALLO, 5, 1))
        pezzi.append(tubo([u * (1.03 + alta), u * (1.03 + alta + 0.075)], [0.010, 0.002], METALLO, 5, 1))
        for k in (-1, 0, 1):                                                              # i tre uncini, come quelli degli occhi
            b = u * (1.03 + alta * 0.86) + v * 0.030 * k; pezzi.append(tubo([b, b - u * 0.055 + v * 0.004 * k, b - u * 0.085 + v * 0.002 * k + V(0, 0, 0.018), b - u * 0.070 + V(0, 0, 0.034)], [0.0055, 0.0050, 0.0045, 0.0015], METALLO, 4, 2))
        s = pelle(lambda f: (f.ell((0, 0, 0), (0.036, 0.052, 0.036), 0, LUCE), f.ell((0, -0.050, 0), (0.030, 0.014, 0.030), 0.004, METALLO)), (-0.06, -0.09, -0.06), (0.06, 0.07, 0.06), 0.011, 90, intera=0)
        R = np.stack([v, u, V(0, 0, 1.0)], 1); R = R if np.linalg.det(R) > 0 else np.stack([-v, u, V(0, 0, 1.0)], 1); m = u * (1.03 + alta * 0.40) + V(0, 0, 0.01); pezzi.append(sposta(s, (R, m, 1.0))); lum.append(m)
        b = i * np.pi / 6; l = g.uniform(0.16, 0.40); pezzi.append(tubo([giro_(1.03, b), giro_(1.03 + l * 0.35, b), giro_(1.03 + l, b)], [0.030, 0.018, 0.002], METALLO, 6, 1)); pezzi.append(borchia(giro_(0.92, b, 0.0), (0, 0, 1), 0.036, METALLO, 0.7, 8))
        for k in (-1, 1):
            pezzi.append(tubo([giro_(0.84, b), giro_(0.92, b + k * 0.075, 0.012), giro_(1.0, b + k * 0.13, 0.0)], [0.010, 0.012, 0.010], METALLO, 5, 2))
    q = unite(*pezzi); d = np.min([np.linalg.norm(q[0] - m, axis=1) for m in lum], axis=0); l = Lumi([(m[0], m[1], m[2] + 0.02, 1.05, 0.04) for m in lum[::2]]); l.fiammelle = [(m[0], m[1] + 0.045, m[2] + 0.02, 0.045) for m in lum]
    return q + [np.stack([np.ones(len(d)), 0.45 * np.exp(-(d / 0.16) ** 2) + 0.05], 1)], l


def gradoni():
    """Ai piedi del gigante: tre terrazze tonde di pietra che la cera ha sommerso, e continua a scendere. Metri veri; z = 0 il muro di fondo. Stanno dov'erano i gradoni di prima."""
    giri = [(10.0, 3.45, 3.90, 0.0, 0.40), (8.0, 2.65, 3.30, 0.40, 0.80), (6.0, 1.85, 2.70, 0.80, 1.20)]      # mezza lunghezza, mezza profondità, centro, da che altezza, fin dove
    def piano(h, q, zc):
        def f(p):
            ax = np.maximum(np.abs(p[:, 0]) - (h - q), 0); dz = p[:, 2] - zc; return np.stack([np.sign(p[:, 0]) * (np.minimum(np.abs(p[:, 0]), h - q) + np.arctan2(ax, dz) * q), p[:, 1], np.hypot(ax, dz) - q], 1)
        return f
    def fa(s):
        for i, (h, q, zc, da, su) in enumerate(giri):
            f = piano(h, q, zc); g = np.random.RandomState(20 + i); fine = h - q + np.pi / 2 * q + 0.8; cc = (0, (da + su) / 2, zc)
            s.piu(lambda p, f=f, da=da, su=su: np.maximum(np.maximum(f(p)[:, 2] + 0.05 * liscio(da + 0.24, da + 0.20, p[:, 1]) * (da > 0), p[:, 1] - su), da - 0.3 - p[:, 1]), cc, np.hypot(h, 0.6) + 0.1, 0.01, PIETRA)
            s.piu(lambda p, f=f, su=su, i=i: np.maximum(np.abs(p[:, 1] - su - 0.01) - 0.045 - 0.05 * (rumore(p * V(0.9, 0.0, 0.9), 1.0, 30 + i) - 0.35), f(p)[:, 2] - 0.02) * 0.8, cc, h + 0.4, 0.06, CERA)
            coltre(s, lambda x, su=su: su + 0.01 + 0.012 * np.sin(x * 1.7), -fine, fine, _gocce_a_caso(g, -fine, fine, su, da + 0.02, (0.32, 1.25), (0.080, 0.190), 1.7), lambda x, y: 0 * x, cc, h + 0.6, sp=0.055, k=0.07, fascia=0.085, dietro=-0.35, seme=i * 3, unione=0.16, storta=0.05, labbro=0.05, piega=f)
            x = -fine + 0.5                                                               # le pozze, dove la cera tocca il gradino di sotto e si allarga
            while x < fine - 0.4:
                u = np.sign(x) * min(abs(x), h - q); a = max(abs(x) - (h - q), 0) / q * np.sign(x); s.ell((u + np.sin(a) * (q + 0.05), da + 0.005, zc + np.cos(a) * (q + 0.05)), (g.uniform(0.30, 0.62), g.uniform(0.045, 0.075), g.uniform(0.18, 0.34)), 0.07, CERA, gira=giro(1, np.degrees(a))); x += g.uniform(0.9, 2.1)
    q = Scena(fa); q.lumi += [(0.0, 2.6, 6.4, 9.0, 0.5), (-6.4, 1.7, 5.0, 5.0, 0.25), (6.4, 1.7, 5.0, 5.0, 0.25)]
    return q.fatta((-10.4, -0.05, 0.10), (10.4, 1.42, 7.72), 0.054, 14000, lambda c, n: (c[:, 1] > 0.006) & (c[:, 2] > 0.5), luce=(0.05, 0.14, 0.35), passo_luce=0.12)


def _ceri(lista, piede, seme=0):
    """Un mucchio di ceri fusi insieme: `lista` = [(x, z, raggio, altezza)…], `piede` = (mezza larghezza, mezza profondità) della cera colata per terra."""
    def fa(s):
        g = np.random.RandomState(seme); fasi = g.uniform(0, 6.28, 3)
        def pozza(p):
            a = np.arctan2(p[:, 0] / piede[0], p[:, 2] / piede[1]); r = 1.0 + 0.13 * np.sin(a * 3 + fasi[0]) + 0.08 * np.sin(a * 5 + fasi[1]) + 0.05 * np.sin(a * 8 + fasi[2]); d = (np.sqrt((p[:, 0] / piede[0]) ** 2 + (p[:, 2] / piede[1]) ** 2) / r - 1) * min(piede); return np.maximum(d, np.abs(p[:, 1]) - 0.040 * np.sqrt(np.clip(-d * 9, 0.0, 1)) - 0.004) * 0.8
        s.piu(pozza, (0, 0, 0), max(piede) * 1.35, 0, CERA)
        for j, (x, z, r, h) in enumerate(lista):
            s.ell((x, 0.02, z), (r * 1.9, 0.055 + 0.25 * r, r * 1.9), 0.06, CERA); D.candela(s, (x, 0.02, z), h, r, seme=seme + j * 1.7, k=0.022)
    q = Scena(fa); q.lumi += [(x, h + 0.02 + 1.5 * r, z, 0.55 + 1.3 * h ** 0.5, 0.04) for x, z, r, h in sorted(lista, key=lambda c: -c[3] * c[2])[:6]]; lx, lz = piede[0] * 1.35 + 0.05, piede[1] * 1.35 + 0.05
    return q.fatta((-lx, -0.03, -lz), (lx, max(c[3] for c in lista) + 0.12, lz), 0.0135, 1250 + 60 * len(lista), lambda c, n: ~((c[:, 1] < 0.004) & (n[:, 1] < -0.3)), luce=(0.012, 0.04, 0.10), passo_luce=0.03)


def ceri_a():
    return _ceri([(-0.27, 0.04, 0.068, 0.46), (0.02, -0.12, 0.084, 0.74), (0.27, 0.02, 0.060, 0.33), (-0.09, 0.20, 0.054, 0.21), (0.15, 0.24, 0.050, 0.13), (-0.42, -0.14, 0.048, 0.25), (0.43, -0.15, 0.056, 0.54)], (0.52, 0.34), 3)


def ceri_b():
    return _ceri([(-0.40, 0.02, 0.052, 0.16), (-0.24, -0.12, 0.060, 0.34), (-0.06, 0.06, 0.066, 0.24), (0.12, -0.12, 0.054, 0.40), (0.26, 0.10, 0.050, 0.11), (0.44, -0.04, 0.060, 0.28), (-0.16, 0.24, 0.044, 0.09), (0.08, 0.25, 0.046, 0.15)], (0.56, 0.33), 11)


def ceri_c():
    return _ceri([(-0.06, -0.05, 0.115, 1.22), (0.20, 0.04, 0.095, 0.82), (-0.28, 0.06, 0.085, 0.56), (0.05, 0.23, 0.056, 0.26), (0.36, 0.18, 0.050, 0.15), (-0.20, 0.27, 0.048, 0.12)], (0.46, 0.38), 23)


def colonna_ceri():
    """Le colonne dell'ultima sala: ceri alti come case, stretti in un fascio che regge il soffitto, accesi ognuno alla sua altezza. Raggio 1."""
    lista = [(0.56, 0.20, 0.26, 5.55), (-0.30, 0.55, 0.25, 4.05), (-0.60, -0.10, 0.27, 6.35), (0.16, -0.62, 0.24, 4.80), (0.30, 0.66, 0.17, 2.55), (-0.62, 0.38, 0.15, 2.05), (0.68, -0.28, 0.18, 3.10), (-0.42, -0.58, 0.18, 3.50), (0.02, 0.80, 0.12, 1.35), (0.74, 0.16, 0.10, 1.00), (-0.80, 0.08, 0.11, 1.50)]
    def fa(s):
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - np.interp(p[:, 1], [0, 0.5, 6.5, 7.4, 8.1], [0.62, 0.50, 0.44, 0.52, 0.80]) - 0.030 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 11 + p[:, 1] * 0.8), p[:, 1] - 8.05) * 0.85, (0, 4, 0), 4.3, 0, CERA)
        g = np.random.RandomState(4)
        for i in range(14):                                                               # dall'alto la cera scende in stalattiti
            a = i * 0.449 + g.uniform(-0.1, 0.1); r = g.uniform(0.50, 0.70); _goccia(s, r * np.sin(a), 7.75, r * np.cos(a), g.uniform(0.045, 0.080), 0.35 + 1.3 * g.rand() ** 2.5, 0.10)
        for j, (x, z, r, h) in enumerate(lista):
            _cero(s, x, z, r, 0.0, h, 30 + j * 5, colate=7 if r > 0.2 else 5, k=0.06)
        s.piu(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.93 - 0.05 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 5 + 1), np.abs(p[:, 1] - 0.03) - 0.10), (0, 0.05, 0), 1.0, 0.10, CERA)
    q = Scena(fa); q.lumi += [(x, h + 0.20, z, 2.7, 0.08) for x, z, r, h in lista[:4] + lista[4:5] + lista[7:8]]
    c, l = q.fatta((-1.04, -0.12, -1.04), (1.04, 8.08, 1.04), 0.026, 10500, lambda c, n: (c[:, 1] > -0.055) & (c[:, 1] < 8.02), passo_luce=0.05); l.fiammelle = [(x, h - 0.06, z, r) for x, z, r, h in lista]; return c, l


def chiave_aperta():
    """Sopra il varco dell'ultima sala: lo stesso volto, ma gli hanno aperto gli occhi. Gli uncini, la fascia, le catene che salgono nel muro."""
    fa, b = _chiave(); q = Scena(fa); viso = _viso_desto(CARNE); conta = lambda p: 1.0 + 6.0 * np.exp(-(((np.abs(p[:, 0]) - 0.035) / 0.032) ** 2 + ((p[:, 1] - 0.004) / 0.030) ** 2)) + 4.0 * np.exp(-((p[:, 0] / 0.034) ** 2 + ((p[:, 1] + 0.055) / 0.026) ** 2)) - 0.6 * (p[:, 2] < 0.02)
    v = taglia(pelle(viso, (-0.108, -0.16, -0.125), (0.108, 0.150, 0.135), 0.0028, 6200, luce=(0.004, 0.012, 0.03), peso=conta, intera=30), lambda c: (c[:, 2] > -0.02) & (c[:, 1] > -0.115)); q.pronti.append((_senza_collo(v), b, viso)); q.sciolti += [sposta(u, b) for u in D.uncini(0.110) + D.iridi()]; q.occhi = [b[1] + b[0] @ V(sx * 0.0335, 0.0022, 0.0800) * b[2] for sx in (-1, 1)]; q.largo_occhi = 0.020 * b[2]
    for sx in (-1, 1):
        for (x, _), g in zip(D.UNCINI, (0.22, 0.62, 1.02)):
            a = b[1] + b[0] @ V(sx * x * 1.05, 0.114, 0.090 - 0.16 * max(x - 0.029, 0)) * 8.4; q.sciolti.append(_catena(a, V(sx * g, 7.30, 0.30 - 0.12 * g), 0.018, 6, 0.02))
    return _in_chiave(q)



# ------------------------------------------------------------------ posate nel pavimento, al centro delle sale
A_TERRA = V((1, 0, 0), (0, 0, 1), (0, -1, 0))             # si scolpiscono in piedi (x a destra, y in su, z in fuori) e si sdraiano con la testa dall'altra parte rispetto a chi arriva
FILO = -0.012                                             # niente sale più su: un dito sotto il pavimento, che intorno ha il buco (`prova_pavimento`, `incavo`)


def _sdraia(c, l):
    c[0], c[1] = c[0] @ A_TERRA.T, c[1] @ A_TERRA.T; r = Lumi((x, z, -y, r, *q) for x, y, z, r, *q in l); r.fiammelle = [(x, z, -y, g) for x, y, z, g in l.fiammelle]; return c, r


def lastra():
    """Il muro liscio: un cubo di un metro, che si stira (davanti, sopra e fianchi)."""
    p, n, f = [], [], []
    for asse, verso in ((2, 1), (1, 1), (0, 1), (0, -1)):
        u, v = [i for i in range(3) if i != asse]; k = len(p)
        for a, b in ((-0.5, -0.5), (0.5, -0.5), (0.5, 0.5), (-0.5, 0.5)):
            q = [0, 0, 0]; q[asse] = 0.5 * verso; q[u] = a; q[v] = b; p.append(q); w = [0, 0, 0]; w[asse] = verso; n.append(w)
        e = np.cross(V(*p[k + 1]) - V(*p[k]), V(*p[k + 2]) - V(*p[k])) @ V(*n[k]); f += [[k, k + 1, k + 2], [k, k + 2, k + 3]] if e > 0 else [[k, k + 2, k + 1], [k, k + 3, k + 2]]
    p = V(*p); return [p, V(*n), np.zeros(len(p), int), np.array(f), np.ones(len(p)), np.zeros(len(p)), np.zeros((len(p), 2))], []


FORME = {"lastra": lastra, "veglia": veglia, "giaciglio": giaciglio, "montagna": montagna, "culla": culla, "lesena_a": lesena_a, "lesena_b": lesena_b, "lesena_c": lesena_c, "cornice": cornice, "gru": gru, "colonna": colonna, "chiave": chiave, "ciocche": ciocche,
         "portiere_a": portiere_a, "portiere_b": portiere_b, "loculi_a": loculi_a, "loculi_b": loculi_b, "radici": radici, "guerriero_a": guerriero_a, "guerriero_b": guerriero_b, "vuota": vuota,
         "scaffale_a": scaffale_a, "scaffale_b": scaffale_b, "colonna_lanterne": colonna_lanterne,
         "gigante": gigante, "aureola": aureola, "gradoni": gradoni, "ceri_a": ceri_a, "ceri_b": ceri_b, "ceri_c": ceri_c, "colonna_ceri": colonna_ceri, "chiave_aperta": chiave_aperta,
         "colonna_guerrieri": colonna_guerrieri, "guardiano": guardiano, "portone": portone, "offerte": offerte, "veglia_i": veglia_i, "giaciglio_i": giaciglio_i, "montagna_i": montagna_i, "culla_i": culla_i}


def scrivi_lumi(lumi):
    righe = ["class_name SaleCriptaLumi", "## Dei pezzi scolpiti, in metri del pezzo. LUMI: x, y, z della fiamma e fin dove arriva la luce. CHI: x, y, z e scala di ognuno che ci dorme (scala negativa: sdraiato).",
             "## FIAMME: x, y, z e grossezza degli stoppini accesi. OCCHI: x, y, z degli occhi aperti.",
             "## Lo scrive tools/effetti/sale_cripta.py: non si tocca a mano."]
    for nome, prendi in (("LUMI", lambda l: l), ("CHI", lambda l: getattr(l, "chi", ())), ("FIAMME", lambda l: getattr(l, "fiammelle", ())), ("OCCHI", lambda l: [tuple(w[:3]) + (0.0,) for w in getattr(l, "occhi", ())])):
        righe.append("const %s := {" % nome)
        for n, l in lumi.items():
            if len(prendi(l)) or nome == "LUMI":
                righe.append('\t"%s": [%s],' % (n, ", ".join("Vector4(%.3f, %.3f, %.3f, %.2f)" % tuple(q[:4]) for q in prendi(l))))
        righe.append("}")
    with open(LUMI_GD, "w") as f:
        f.write("\n".join(righe + [""]))


def leggi_lumi():
    import re
    if not os.path.exists(LUMI_GD):
        return {}
    r = {}; voci = lambda pezzo: [(n, [tuple(float(x) for x in q.split(",")) for q in re.findall(r"Vector4\(([^)]*)\)", l)]) for n, l in re.findall(r'\t"(\w+)": \[(.*)\],', pezzo)]
    prima, _, poi = open(LUMI_GD).read().partition("const CHI"); chi, _, poi = poi.partition("const FIAMME"); fiamme, _, occhi = poi.partition("const OCCHI")
    for n, l in voci(prima):
        r[n] = Lumi(l)
    for campo, pezzo in (("chi", chi), ("fiammelle", fiamme), ("occhi", occhi)):
        for n, l in voci(pezzo):
            if n in r:
                setattr(r[n], campo, l)
    return r


VISTE = {"": [((0, 2.6, 8.2), (0, 2.45, 0)), ((3.6, 2.4, 5.6), (0, 2.2, 0)), ((0.6, 2.7, 3.6), (0.1, 2.35, 0))], "lesena_a": [((0, 2.6, 8.2), (0, 2.5, 0)), ((1.6, 3.6, 3.0), (0, 3.2, 0)), ((1.4, 1.6, 2.6), (0, 0.9, 0))],
         "lesena_c": [((0.8, 2.6, 7.6), (0, 2.5, 0)), ((1.6, 1.8, 2.6), (0, 1.6, 0))], "lesena_b": [((0.8, 2.6, 7.6), (0, 2.5, 0)), ((1.6, 1.8, 2.6), (0, 1.6, 0))], "cornice": [((0.3, 0.2, 3.6), (0, 0.3, 0)), ((1.2, -0.6, 1.4), (0.3, 0.3, 0))], "gru": [((0, 0.6, 2.9), (0, 0.4, 0)), ((1.4, 0.9, 1.6), (0, 0.45, 0)), ((-1.3, 0.3, 1.7), (0, 0.45, 0))],
         "colonna": [((0, 3.2, 12.0), (0, 3.6, 0)), ((3.4, 2.4, 3.8), (0, 2.1, 0)), ((-1.0, 2.0, 5.0), (0, 1.9, 0))], "chiave": [((0, 4.6, 6.6), (0, 5.8, 0)), ((2.6, 4.2, 4.4), (0, 5.7, 0)), ((0.2, 4.4, 3.4), (0, 5.7, 0))], "ciocche": [((0, 3.8, 19.0), (0, 4.0, 0)), ((3.2, 3.2, 5.4), (2.6, 4.2, 0))],
         "portiere_a": [((0, 1.9, 5.6), (0, 1.75, 0)), ((2.2, 2.0, 3.4), (0, 1.75, 0)), ((0.3, 2.5, 2.1), (0, 2.45, 0))], "portiere_b": [((0, 1.9, 5.6), (0, 1.75, 0)), ((2.2, 2.0, 3.4), (0, 1.75, 0)), ((0.3, 2.5, 2.1), (0, 2.45, 0))],
         "colonna_lanterne": [((0, 3.2, 12.0), (0, 3.6, 0)), ((3.4, 2.4, 3.8), (0, 2.1, 0)), ((-1.0, 2.0, 5.0), (0, 1.9, 0))],
         "gigante": [((0, 0.9, 8.0), (0, 1.55, 0)), ((3.0, 0.8, 4.6), (0, 1.5, 0)), ((0.2, 1.3, 3.2), (0, 1.75, 0))], "aureola": [((0, 0, 5.2), (0, 0, 0)), ((0.6, 1.0, 1.6), (0.3, 1.0, 0))],
         "gradoni": [((0, 6.0, 24.0), (0, 0.8, 4)), ((3.0, 2.2, 12.5), (1.0, 0.6, 5)), ((9.0, 1.8, 11.0), (6.5, 0.5, 5))], "ceri_a": [((0.3, 1.0, 2.6), (0, 0.35, 0)), ((-1.0, 0.6, 1.3), (0, 0.3, 0))], "ceri_b": [((0.3, 1.0, 2.6), (0, 0.2, 0))], "ceri_c": [((0.3, 1.2, 3.2), (0, 0.6, 0))],
         "colonna_ceri": [((0, 3.2, 12.0), (0, 3.9, 0)), ((3.0, 1.8, 3.6), (0, 1.5, 0)), ((-2.4, 4.6, 4.6), (0, 4.6, 0))], "chiave_aperta": [((0, 4.6, 6.6), (0, 5.8, 0)), ((2.6, 4.2, 4.4), (0, 5.7, 0)), ((0.2, 4.4, 3.4), (0, 5.7, 0))],
         "colonna_guerrieri": [((0, 3.2, 12.0), (0, 3.6, 0)), ((3.4, 2.4, 3.8), (0, 2.1, 0)), ((-1.0, 2.0, 5.0), (0, 1.9, 0))], "guardiano": [((0, 2.2, 6.4), (0, 1.95, 0)), ((2.6, 2.2, 3.8), (0, 1.9, 0)), ((0.5, 2.9, 2.6), (0, 2.8, 0))],
         "portone": [((0, 2.8, 9.6), (0, 2.6, 0)), ((3.4, 2.4, 5.4), (0, 2.5, 0)), ((0.4, 2.6, 4.2), (0, 2.6, 0))], "giaciglio_i": [((0, 2.6, 8.2), (0, 2.45, 0)), ((3.6, 2.4, 5.6), (0, 2.0, 0)), ((-0.5, 2.2, 3.4), (-0.4, 1.7, 0))],
         "giaciglio": [((0, 2.6, 8.2), (0, 2.45, 0)), ((3.6, 2.4, 5.6), (0, 2.0, 0)), ((-0.5, 2.2, 3.4), (-0.4, 1.7, 0))]}

# quello che sta per terra e nella volta, e gli arredi, si scolpiscono in due file a parte (che usano gli attrezzi di questo: per loro si chiama sempre `sale_cripta`)
sys.modules.setdefault("sale_cripta", sys.modules[__name__])
import sale_cripta_arredi, sale_cripta_volte  # noqa: E402
for _m in (sale_cripta_volte, sale_cripta_arredi):
    FORME.update(_m.FORME); VISTE.update(_m.VISTE)


# da dove si può guardare ogni pezzo (gradi attorno, gradi dall'alto): il resto non si vede mai, e si butta (`spoglia`)
ATTORNO = list(range(0, 360, 30)); DAVANTI = [0] + [k * s for k in (20, 40, 58, 75) for s in (1, -1)]; DAI_LATI = [0] + [k * s for k in (20, 40, 60, 80, 100) for s in (1, -1)]
AL_MURO, IN_MEZZO, IN_ALTO, PER_TERRA = (DAVANTI, (-72, -48, -24, -8, 8, 24, 48, 72), True), (ATTORNO, (-60, -30, -8, 8, 30, 55, 82)), (ATTORNO, (-85, -60, -35, -12, 8, 28)), (ATTORNO, (6, 20, 42, 65, 85))
DA_DOVE = {**{n: IN_MEZZO for n in "gru colonna colonna_lanterne colonna_ceri colonna_guerrieri cancello palpebra urna letto_a letto_b pilastrino balaustra orlo funghi doni_a doni_b doni_c tripode ceri_a ceri_b ceri_c scrigno".split()},
           **{n: IN_ALTO for n in "costola costola_c costola_alta anello_volta catena_a catena_b catena_c radice_volta buco".split()}, **{n: PER_TERRA for n in "letto_terra conca orologio impronte occhio_ponte bocca_ponte mozziconi_a mozziconi_b gradoni".split()},
           **{n: (DAI_LATI, AL_MURO[1]) for n in "portiere_a portiere_b guardiano gigante aureola chiave chiave_aperta ciocche lesena_a lesena_b lesena_c tappo".split()}, "lastra": None, "vela": None, "vela_rotta": None, "lunetta": None}


def spogliata(nome, q):
    da = DA_DOVE.get(nome, AL_MURO); q = impacca(q) if len(q) in (7, 8) else q; return q if da is None else spoglia(q, *da)


def main():
    a = argparse.ArgumentParser(); a.add_argument("--spoglia", action="store_true", help="solo quelli che ci sono già nel file: via quello che non si vede"); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--dentro", action="store_true"); a.add_argument("--uscita", default=USCITA); a.add_argument("--giorno", action="store_true")
    o = a.parse_args(); nomi = [x for x in o.solo.split(",") if x] or list(FORME); fatte, lumi = {}, {}
    if o.spoglia:
        fatte = leggi(o.uscita)
        for n in [x for x in o.solo.split(",") if x] or list(fatte):
            prima = len(fatte[n][5]); fatte[n] = spogliata(n, fatte[n]); print("%-18s %6d -> %6d" % (n, prima, len(fatte[n][5])), flush=True)
        scrivi(o.uscita, fatte); print("scritto", os.path.getsize(o.uscita) // 1024, "KB,", sum(len(q[5]) for q in fatte.values()), "triangoli"); return
    for n in nomi:
        t0 = time.time(); fatte[n], lumi[n] = FORME[n](); tutti = len(fatte[n][3]); fatte[n] = spogliata(n, fatte[n]); print("%-14s %6d triangoli (%d con quelli che non si vedono), %d lumi, %.0f s" % (n, len(fatte[n][5]), tutti, len(lumi[n]), time.time() - t0), flush=True)
        if o.foto:
            v = VISTE.get(n, VISTE[""]); foto(o.foto, n, fatte[n], v, (620, 760), lumi=[l if len(l) == 5 else tuple(l) + (0.1,) for l in lumi[n]], giorno=0.05, fov=36)
            if o.giorno:
                foto(o.foto, n + "_g", fatte[n], v, (620, 760), giorno=0.9, fov=36)
    if o.solo and not o.dentro:
        return
    if o.dentro and os.path.exists(o.uscita):
        vecchie, lv = leggi(o.uscita), leggi_lumi(); vecchie.update(fatte); lv.update(lumi); fatte = {n: vecchie[n] for n in FORME if n in vecchie}; lumi = {n: lv.get(n, []) for n in fatte}
    scrivi(o.uscita, fatte); scrivi_lumi(lumi)
    print("scritto", o.uscita, os.path.getsize(o.uscita) // 1024, "KB,", sum(len(f[5] if len(f) == 6 else f[3]) for f in fatte.values()), "triangoli")


if __name__ == "__main__":
    main()
