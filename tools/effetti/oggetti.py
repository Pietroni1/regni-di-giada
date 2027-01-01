#!/usr/bin/env python3
"""Gli oggetti sparsi nelle terre aperte, scolpiti come le statue (statue.py) e le rocce (rocce.py): alberi morti, ossa e carcasse, tombe, pietre runiche…

    python3 tools/effetti/oggetti.py                              scrive godot/modelli/oggetti.glb e godot/dati/oggetti.json (poi tools/banco/importa.sh)
    python3 tools/effetti/oggetti.py --solo albero_storto --foto cartella      l'anteprima di quelli detti
    python3 tools/effetti/oggetti.py --solo albero_storto --dentro             li rifà dentro il file, senza toccare gli altri
    … --tieni CARTELLA [--rifai]    tiene da parte le forme costruite: le anteprime dopo la prima sono immediate (e --dentro le prende da lì)
    … --centro 0,2.5,0.2 --largo 1.7 --viste=0:4,35:6 --lato 700      l'anteprima di un pezzo da vicino

Tutte insieme ci mettono una mezz'ora; ogni processo (`--insieme`, due di solito) tiene meno di 300 MB: nella fila del banco basta un gettone a testa, `posto 2`.

Si scolpisce fitto (uno o due centimetri) e poi si snellisce (rada.py): i triangoli restano dove c'è un solco o uno spigolo. Nei colori dei vertici, come per le
statue: R = quanta luce arriva nelle pieghe, G = 0 dove il materiale è un altro (il legno nudo, il solco di una runa), B = quanto è spigolo, A = 0 dove ce n'è un
terzo (il legno bruciato, la corda). Il legno ha in più le coordinate della venatura (metri attorno, metri lungo): le usa godot/shader/tarlato.gdshader.
In oggetti.json i punti annotati: i «posatoi» (dove si può posare un corvo), le «fiamme» (gli stoppini) e il «piede» (dove tocca terra, preso dalla mesh finita: serve a
posare l'oggetto sui pendii). Le forme le mette nel mondo godot/script/scenografia.gd, con le materie di godot/script/scolpiti.gd (classe `Scolpiti`): una forma nuova va
aggiunta anche lì, in DI_CHE.

Assi come nel gioco: y in alto, il terreno a y = 0 (radici e piedi vanno sotto di un palmo: il terreno è in pendenza), il davanti verso +z. Metri veri.
"""
import argparse, json, multiprocessing, os, pickle, struct, sys
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, giro, scatola, scrivi_glb, togli, unisci  # noqa: E402
from statue import Pezzi, _volto, consuma, fra, liscio, ovale, rumore, specchia  # noqa: E402
from rocce import lastroni  # noqa: E402
from rada import Tubo, insieme5, scolpisci_fine, stendi  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "oggetti.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "oggetti.json")
POSATOI = {}                                             # nome della forma → dove si posano i corvi
FIAMME = {}                                              # nome della forma → gli stoppini accesi


# ------------------------------------------------------------------ gli alberi morti
def _verso(v):
    v = V(*v); return v / np.linalg.norm(v)


def _cresci(caso, da, verso, lungo, r0, r1, passi, storto=0.35, su=0.10, giu_alla_fine=0.0):
    """Un ramo secco: va avanti a scatti, cambiando verso a ogni nodo, e intanto cerca il cielo."""
    q = V(*da); v = _verso(verso); punti, raggi = [q.copy()], [r0]
    for i in range(passi):
        t = (i + 1) / passi
        v = v + caso.normal(size=3) * storto * (0.6 + 0.8 * caso.random()) + V(0, su - giu_alla_fine * t, 0); v = v / np.linalg.norm(v)
        q = q + v * lungo / passi * caso.uniform(0.8, 1.2)
        punti.append(q.copy()); raggi.append(r0 + (r1 - r0) * t ** 0.8)
    return punti, raggi


def _di_lato(caso, verso, gradi, fuori=None):
    """Un verso che si stacca da un altro di tanti gradi; `fuori`: da che parte, se si può."""
    a = caso.normal(size=3) if fuori is None else V(*fuori) + caso.normal(size=3) * 0.45
    a = a - verso * (a @ verso); a /= np.linalg.norm(a); g = np.radians(gradi)
    return verso * np.cos(g) + a * np.sin(g)


class Albero:
    """Cresce un pezzo per volta: i rami grossi si scolpiscono, i ramoscelli sono tubi che finiscono in punta vera."""
    def __init__(self, seme):
        self.caso = np.random.default_rng(seme); self.grossi = []; self.fili = []; self.posti = []

    def ramo(self, punti, raggi, k=0.06, n=3, avvita=0.5, solchi=11.0, prof=None):
        t = Tubo(punti, raggi, n, k); t.avvita = avvita; t.solchi = solchi; t.seme = len(self.grossi) + 3; t.prof = prof
        self.grossi.append(t); return t

    def ramoscello(self, da, verso, lungo, r, lati=3, passi=3, storto=0.34, su=0.10):
        pt, rg = _cresci(self.caso, da, verso, lungo, r, r * 0.25, passi, storto, su)
        t = Tubo(pt, rg, 1, 0.0); self.fili.append((t, lati)); return t

    def vesti(self, padre, da=0.30, quanti=4, livello=1, lungo=0.55, fuori=None, su=0.10):
        """I rami che nascono da un ramo, e da quelli i ramoscelli. L'ultimo continua la punta."""
        c = self.caso; tutto = padre.s[-1]
        posti = np.linspace(da, 0.96, quanti) + c.uniform(-0.05, 0.05, quanti)
        for i, t in enumerate(np.clip(posti, 0.1, 0.97)):
            q, v, r = padre.punto(t)
            esce = _di_lato(c, v, c.uniform(38, 68), fuori if fuori is not None else (c.uniform(-1, 1), 0.55, c.uniform(-1, 1)))
            l = tutto * (1.15 - 0.6 * t) * lungo * c.uniform(0.75, 1.2); rr = r * c.uniform(0.55, 0.74)
            if livello > 0 and rr > 0.024 and l > 0.4:
                pt, rg = _cresci(c, q, esce, l, rr, max(0.018, rr * 0.36), max(3, int(l / 0.24)), 0.34, su)
                f = self.ramo(pt, rg, k=rr * 0.9, n=2)
                self.vesti(f, 0.34, max(2, int(l / 0.30)), livello - 1, lungo * 0.95, None, su)
            else:
                f = self.ramoscello(q, esce, min(l, 0.95), min(rr, 0.020), 3, 4)
                q2, v2, r2 = f.punto(c.uniform(0.3, 0.7)); self.ramoscello(q2, _di_lato(c, v2, c.uniform(30, 60)), f.s[-1] * c.uniform(0.45, 0.7), max(r2 * 0.75, 0.007), 3, 2)
        q, v, r = padre.punto(1.0)
        f = self.ramoscello(q - v * r * 0.8, v, c.uniform(0.35, 0.6), r * 0.97, 4, 4, 0.28, su)
        q2, v2, r2 = f.punto(c.uniform(0.35, 0.6)); self.ramoscello(q2, _di_lato(c, v2, 45), f.s[-1] * 0.6, max(r2 * 0.7, 0.007), 3, 2)

    def legno(self, p, largo=0.42):
        """La distanza dal legno, coi solchi della corteccia; rende anche quanto si è vicini al tronco (serve a chi ci lavora sopra)."""
        d = np.full(len(p), 1.5)
        for t in self.grossi:
            m = t.presso(p, largo)
            if not m.any():
                continue
            q, s, a, r = t.misura(p[m])
            g = a + t.avvita * s; R = t.medio
            # le costole del tronco e, sopra, i solchi lunghi della corteccia che salgono girando
            if R > 0.10:
                q = q - r * (0.11 * np.cos(3 * g + t.seme) + 0.08 * np.cos(5 * g + 1.7 * t.seme + 0.6 * s))
            w = np.stack([np.cos(g) * R * t.solchi, s * 1.7, np.sin(g) * R * t.solchi], 1); prof = np.minimum(0.030, 0.15 * r) if t.prof is None else t.prof
            n1 = np.abs(rumore(w, 1.0, t.seme) - 0.5) * 2; n2 = np.abs(rumore(w * V(1.9, 2.3, 1.9) + 3.3, 1.0, t.seme + 20) - 0.5) * 2
            q = q + prof * (0.95 * (1 - liscio(0.0, 0.30, n1)) + 0.45 * (1 - liscio(0.0, 0.32, n2)) - 0.35 * n1)
            d[m] = fondi(d[m], q, t.k)
        return d

    def forma(self, f, mn, mx, passo, triangoli, tondi=()):
        """Scolpisce il grosso, ci stende la venatura, attacca i ramoscelli."""
        base = scolpisci_fine(f, mn, mx, passo, triangoli, luce=(0.05, 0.16, 0.42), largo=0.03, intera=400)
        salvi = []                                                          # i ramoscelli nati da un legno che non c'è più (tagliato, spezzato) resterebbero in aria
        for t, lati in self.fili:
            q = t.p[:1]
            if (f(q)[0][0] < 0.02 and np.linalg.norm(base[0] - q, axis=1).min() < 0.16) or any(u.misura(q)[0][0] < 0.012 for u, _ in salvi):
                salvi.append((t, lati))
        base = stendi(base, self.grossi)
        return insieme5(base, *[t.pelle(lati, 0.92, True, 0.10, i) for i, (t, lati) in enumerate(salvi)], *tondi)

    def posatoi(self, f, quanti=4):
        """Dove si posa un corvo: sopra un ramo né troppo grosso né in salita, col cielo libero sopra la testa."""
        voti = []
        for t in self.grossi[1:]:
            for u in np.linspace(0.3, 0.98, 12):
                q, v, r = t.punto(u)
                if 0.02 < r < 0.14 and abs(v[1]) < 0.62 and q[1] > 1.6:
                    cima = q + V(0, r * 1.02, 0)
                    libero = min(f(np.array([cima + V(0, h, 0)]))[0][0] - 0.55 * h for h in (0.14, 0.26, 0.38))
                    fili = min((np.linalg.norm(ff.p - cima - V(0, 0.2, 0), axis=1).min() for ff, _ in self.fili), default=9.0)
                    if libero > -0.10 and fili > 0.17:
                        voti.append((abs(v[1]) - 0.12 * q[1], cima))
        voti.sort(key=lambda x: x[0]); presi = []
        for _, q in voti:
            if all(np.linalg.norm(q - o) > 0.9 for o in presi):
                presi.append(q)
            if len(presi) >= quanti:
                break
        return [[round(float(x), 3) for x in q] for q in presi]


def _radici(a, piede, quante, r, lungo, seme=0.0, giu=-0.16):
    """Le radici che tengono il terreno: escono dal tronco a costola e poi si tuffano."""
    c = a.caso
    for k in range(quante):
        g = 2 * np.pi * (k + c.uniform(-0.22, 0.22)) / quante + seme; s, co = np.sin(g), np.cos(g); l = lungo * c.uniform(0.75, 1.25); st = c.uniform(-0.35, 0.35)
        x, z = piede
        su = c.uniform(0.75, 1.25)
        pt = [(x + 0.55 * r * s, su, z + 0.55 * r * co), (x + 0.78 * r * s, 0.52 * su, z + 0.78 * r * co), (x + 1.12 * r * s, 0.20, z + 1.12 * r * co),
              (x + (r + 0.42 * l) * s + st * 0.35 * co, 0.07, z + (r + 0.42 * l) * co - st * 0.35 * s), (x + (r + 0.75 * l) * s + st * 0.8 * co, 0.0, z + (r + 0.75 * l) * co - st * 0.8 * s),
              (x + (r + l) * s + st * 1.5 * co, giu - 0.06, z + (r + l) * co - st * 1.5 * s)]
        a.ramo(pt, [r * 0.14, r * 0.33, r * 0.40, r * 0.30, r * 0.20, r * 0.10], k=0.08, n=3, avvita=0.2, prof=0.018)
        if c.random() < 0.6:
            q, v, rr = a.grossi[-1].punto(0.55); v2 = _di_lato(c, v, 45, (co, 0, -s)); v2[1] = -0.10
            a.ramo([q, q + v2 * 0.28 * l, q + v2 * 0.55 * l + V(0, giu, 0)], [rr * 0.7, rr * 0.5, rr * 0.25], k=0.06, n=3, prof=0.012)


def _taglio_rotto(p, q, v, seme, fibra=0.16):
    """Dove il legno si è spezzato: un piano di traverso tutto schegge, lunghe nel verso della fibra. Positivo dalla parte che manca."""
    v = _verso(v); w = p - V(*q); s = w @ v; piatto = w - s[:, None] * v
    schegge = rumore(np.stack([piatto[:, 0], piatto[:, 1] + 0.06 * s, piatto[:, 2]], 1), 26.0, seme) * 0.6 + rumore(piatto, 11.0, seme + 1) * 0.4
    return s - fibra * (schegge - 0.45) * 2.0


def _nodo(p, d, tronco, t, gradi, largo, alto, fondo=0.30):
    """Il buco che lascia un ramo caduto da tanto: la corteccia ci è cresciuta attorno."""
    q, _, r = tronco.punto(t); w = (p - q) @ giro(1, gradi); r = r * 0.98
    lab = np.hypot(np.hypot(w[:, 0], w[:, 1] * largo / alto) - largo * 1.22, (w[:, 2] - r) * 0.8) - 0.050
    d = fondi(d, np.where(w[:, 2] > 0, lab + 0.016 * (rumore(p, 14.0, 5) - 0.5), 1.0), 0.09)
    cavo = np.maximum(ellissoide(w, (0, 0.0, r * 1.05), (largo, alto, fondo)), -w[:, 2] - 0.02)
    return togli(d, cavo, 0.025), cavo < 0.02


def _squarcio(p, d, asse, gradi, y0, y1, largo, seme):
    """Dove la corteccia è caduta: una ferita lunga, il legno liscio sotto, l'orlo sfrangiato."""
    z = (p - asse) @ giro(1, gradi); t = (p[:, 1] - y0) / (y1 - y0); m = np.clip(4 * t * (1 - t), 0, 1) ** 0.6
    sq = np.abs(z[:, 0] + 0.07 * np.sin(p[:, 1] * 2.6 + seme)) - largo * m + 0.018 + 0.075 * (rumore(p * V(1, 0.35, 1), 13.0, seme) - 0.5) + 0.03 * (rumore(p, 30.0, seme + 1) - 0.5)
    sq = np.where(z[:, 2] > 0, sq, 1.0)
    return d + 0.030 * liscio(0.012, -0.012, sq), sq


def albero_storto():
    """Il primo: un fusto che si avvita, il buco di un vecchio ramo, un braccio grosso verso est e la chioma tutta spine."""
    A = Albero(41)
    tr = A.ramo([(0.02, -0.30, 0.0), (0.0, 0.35, 0.02), (-0.10, 1.05, 0.06), (0.02, 1.75, -0.04), (0.24, 2.40, -0.10), (0.20, 3.00, 0.02)], [0.38, 0.315, 0.262, 0.250, 0.232, 0.19], k=0.12, avvita=0.95, solchi=9.5)
    _radici(A, (0.0, 0.0), 6, 0.33, 0.95, 0.4)
    # le tre braccia della forcella
    b1 = A.ramo([(0.16, 2.62, -0.05), (0.60, 3.02, 0.10), (1.02, 3.10, 0.34), (1.42, 3.42, 0.36), (1.66, 3.92, 0.60), (2.10, 4.12, 0.62)], [0.155, 0.128, 0.108, 0.085, 0.062, 0.040], k=0.10)
    b2 = A.ramo([(0.20, 2.80, 0.0), (0.02, 3.40, -0.12), (0.18, 3.92, -0.36), (-0.04, 4.42, -0.42), (0.10, 4.96, -0.62), (-0.06, 5.36, -0.60)], [0.165, 0.128, 0.105, 0.082, 0.058, 0.034], k=0.10)
    b3 = A.ramo([(0.10, 2.35, 0.0), (-0.36, 2.78, 0.20), (-0.62, 3.24, 0.12), (-1.06, 3.42, 0.36), (-1.24, 3.86, 0.24), (-1.62, 4.12, 0.34)], [0.135, 0.108, 0.088, 0.070, 0.052, 0.032], k=0.09)
    b4 = A.ramo([(-0.02, 3.35, -0.10), (-0.34, 3.72, -0.52), (-0.42, 4.06, -0.98), (-0.80, 4.30, -1.20)], [0.092, 0.070, 0.052, 0.032], k=0.07)
    A.vesti(b1, 0.30, 5, 1, 0.42, (0.3, 0.7, 0.2)); A.vesti(b2, 0.26, 5, 1, 0.42); A.vesti(b3, 0.32, 5, 1, 0.42, (-0.4, 0.7, 0.1)); A.vesti(b4, 0.34, 3, 1, 0.50)
    # due monconi: il ramo caduto davanti, uno corto dietro
    mo = Tubo([(-0.06, 1.62, 0.12), (-0.18, 1.80, 0.42), (-0.20, 1.92, 0.66)], [0.105, 0.088, 0.080], 3, 0.05)
    mo2 = Tubo([(0.18, 2.02, -0.16), (0.42, 2.16, -0.34), (0.58, 2.20, -0.46)], [0.070, 0.058, 0.050], 3, 0.04)
    A.grossi += [mo, mo2]
    for i, t in enumerate((mo, mo2)):
        t.avvita, t.solchi, t.seme, t.prof = 0.6, 17.0, 60 + i, 0.016
    def f(p):
        d = A.legno(p); nudo = np.zeros(len(p))
        for t, q, v, s in ((mo, (-0.19, 1.86, 0.55), (-0.1, 0.42, 1.0), 71), (mo2, (0.52, 2.18, -0.42), (0.75, 0.2, -0.6), 72)):
            taglio = _taglio_rotto(p, q, v, s, 0.10); vicino = np.linalg.norm(p - V(*q), axis=1) < 0.42
            taglio = np.where(vicino, taglio, -1.0); nudo = np.where(taglio > d - 0.004, 1.0, nudo); d = np.maximum(d, taglio)
        # il nodo cavo: un labbro di corteccia cresciuto attorno al buio
        # uno squarcio lungo: la corteccia è caduta e si vede il legno
        d, sq = _squarcio(p, d, V(0.03, 0, -0.05), -118, 0.62, 2.45, 0.115, 77); nudo = np.where(sq < 0, 1.0, nudo)
        d, buio = _nodo(p, d, tr, 0.47, 32, 0.105, 0.165); nudo = np.where(buio, 0.0, nudo)
        return np.maximum(d, -p[:, 1] - 0.34), {"gemma": nudo, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    forma = A.forma(f, (-2.9, -0.45, -2.6), (3.2, 6.0, 2.2), 0.018, 13000)
    POSATOI["albero_storto"] = A.posatoi(f)
    return forma


def albero_fulmine():
    """Il secondo: il fulmine l'ha aperto in due. Una metà finisce in schegge, l'altra si è piegata in fuori e regge ancora i rami; nella spaccatura il legno
    chiaro, attorno il nero della bruciatura."""
    A = Albero(58)
    tr = A.ramo([(0.0, -0.30, 0.0), (0.02, 0.40, 0.0), (0.0, 0.95, 0.02), (0.0, 1.35, 0.0)], [0.43, 0.36, 0.33, 0.26], k=0.12, avvita=0.35, solchi=9.5)
    _radici(A, (0.0, 0.0), 6, 0.37, 0.95, 0.1)
    sin = A.ramo([(-0.10, 0.75, 0.0), (-0.22, 1.50, 0.02), (-0.44, 2.20, 0.06), (-0.58, 2.95, 0.02), (-0.62, 3.30, 0.0)], [0.27, 0.245, 0.215, 0.185, 0.165], k=0.12, avvita=0.35, solchi=10)
    des = A.ramo([(0.10, 0.75, 0.0), (0.24, 1.50, -0.02), (0.52, 2.20, -0.04), (0.92, 2.80, 0.06), (1.10, 3.45, 0.02)], [0.28, 0.25, 0.225, 0.185, 0.140], k=0.12, avvita=0.35, solchi=10)
    b1 = A.ramo([(0.98, 2.95, 0.05), (1.48, 3.22, 0.30), (1.86, 3.12, 0.62), (2.30, 3.44, 0.78), (2.62, 3.40, 1.06)], [0.125, 0.098, 0.078, 0.058, 0.036], k=0.09)
    b2 = A.ramo([(1.06, 3.25, 0.02), (1.02, 3.86, -0.24), (1.34, 4.30, -0.30), (1.28, 4.84, -0.56), (1.60, 5.20, -0.58)], [0.130, 0.100, 0.080, 0.058, 0.034], k=0.09)
    b3 = A.ramo([(1.02, 3.05, 0.0), (1.40, 3.40, -0.42), (1.52, 3.84, -0.86), (1.96, 4.06, -1.16)], [0.095, 0.074, 0.054, 0.032], k=0.07)
    b4 = A.ramo([(0.66, 2.45, 0.02), (0.60, 2.86, 0.42), (0.78, 3.26, 0.66), (0.66, 3.70, 0.92)], [0.082, 0.064, 0.048, 0.030], k=0.06)
    b5 = A.ramo([(-0.56, 2.55, 0.04), (-1.02, 2.84, 0.22), (-1.28, 3.26, 0.16), (-1.74, 3.42, 0.32)], [0.090, 0.068, 0.050, 0.030], k=0.06)
    A.vesti(b1, 0.30, 5, 1, 0.42, (0.4, 0.8, 0.2)); A.vesti(b2, 0.28, 5, 1, 0.42); A.vesti(b3, 0.34, 4, 1, 0.45); A.vesti(b4, 0.40, 3, 0, 0.50); A.vesti(b5, 0.40, 3, 1, 0.45, (-0.3, 0.8, 0.2))
    schegge = [((-0.07, 0.95, 0.07), (-0.13, 1.92, 0.10), 0.052), ((0.05, 0.95, -0.08), (0.10, 1.68, -0.10), 0.046), ((0.02, 0.98, 0.14), (0.0, 1.52, 0.17), 0.036), ((-0.02, 0.95, -0.17), (-0.06, 1.58, -0.20), 0.034)]
    def f(p):
        x, y, z = p.T
        d = A.legno(p); nudo = np.zeros(len(p)); arso = np.zeros(len(p))
        # la spaccatura: si apre verso l'alto, le facce tutte fibre
        fib = rumore(p * V(1, 0.07, 1), 24.0, 81) - 0.5; onda = rumore(p * V(1, 0.4, 1), 3.4, 82) - 0.5
        lama = np.abs(x - 0.02 - 0.03 * (y - 1.1) + 0.10 * onda) - (0.015 + np.minimum(0.265 * np.maximum(y - 1.02, 0), 0.38) - 0.10 * np.maximum(1.02 - y, 0)) + 0.034 * fib
        lama = np.maximum(lama, np.maximum(0.86 - y, y - 4.2) + 0.10 * (rumore(p * V(1, 0.2, 1), 9.0, 83) - 0.5))
        lama = np.where(y < 4.0, lama, 1.0) * 0.8
        nudo = np.where(-lama > d - 0.006, 1.0, nudo); d = togli(d, lama, 0.012)
        for i, (a, b, r) in enumerate(schegge):                                   # le schegge rimaste in piedi
            q = capsula(p * V(1, 1, 1), V(*a), V(*b), r, 0.004, (1.0, 1.0, 1.9)) + 0.016 * (rumore(p * V(1, 0.1, 1), 30.0, 84 + i) - 0.5)
            nudo = np.where(q < d, 1.0, nudo); d = fondi(d, q, 0.02)
        # la metà di sinistra finisce qui
        q = V(-0.60, 3.12, 0.02); w = _taglio_rotto(p, q, (-0.35, 1.0, 0.25), 86, 0.30); w = np.where((x < -0.15) & (np.linalg.norm(p - q, axis=1) < 0.50), w, -1.0)
        nudo = np.where(w > d - 0.006, 1.0, nudo); d = np.maximum(d, w)
        # il fulmine è sceso fino a terra: una ferita lungo il tronco
        d, sq = _squarcio(p, d, V(0.0, 0, 0.0), 12, 0.16, 1.45, 0.080, 87); nudo = np.where((sq < 0) & (y < 1.25), 1.0, nudo)
        # il nero: sugli orli della spaccatura e in cima al troncone
        orlo = np.minimum(np.abs(lama) / 0.8, np.where(x < -0.15, np.abs(w), 1.0)); orlo = np.minimum(orlo, np.where(y < 1.45, np.abs(sq) * 1.6, 1.0))
        arso = liscio(0.11, 0.03, orlo + 0.16 * (rumore(p * V(1, 0.5, 1), 6.0, 88) - 0.5)) * (0.35 + 0.65 * (1 - nudo))
        arso = np.where(nudo > 0.5, arso * liscio(0.45, 0.62, rumore(p * V(1, 0.35, 1), 5.0, 89)), arso)
        return np.maximum(d, -y - 0.34), {"gemma": nudo * (1 - arso), "rupe": arso, "resta": np.ones(len(p))}
    forma = A.forma(f, (-2.6, -0.45, -2.6), (3.9, 6.0, 2.2), 0.018, 13000)
    POSATOI["albero_fulmine"] = A.posatoi(f)
    return forma


def _corda(punti, r, giri=9.0, trefoli=3, passo=0.045):
    """Una corda ritorta: tre trefoli che si avvolgono (ognuno un tubo)."""
    asse = Tubo(punti, [r] * len(punti), 4, 0.0); m = max(6, int(asse.s[-1] / passo)); esce = []
    for k in range(trefoli):
        pt = []
        for i in range(m + 1):
            q, v, _ = asse.punto(min(i / m, 0.9999)); j = min(int(np.searchsorted(asse.s, i / m * asse.s[-1])), len(asse.x)) - 1; j = max(j, 0)
            g = 2 * np.pi * (k / trefoli + giri * i / m * asse.s[-1]); pt.append(q + 0.52 * r * (np.cos(g) * asse.x[j] + np.sin(g) * asse.y[j]))
        t = Tubo(pt, [0.62 * r] * len(pt), 1, 0.0); P, N, c, F, U = t.pelle(5, 0.8, False); c[:, 3] = 0.0
        esce.append((P, N, c, F, U))
    return esce


def _sfilacci(caso, q, verso, lungo, r, quanti):
    esce = []
    for _ in range(quanti):
        v = _verso(V(*verso) + caso.normal(size=3) * 0.32); pt, rg = _cresci(caso, q + caso.normal(size=3) * r * 0.4, v, lungo * caso.uniform(0.6, 1.2), r * 0.30, r * 0.10, 3, 0.25, -0.15)
        P, N, c, F, U = Tubo(pt, rg, 1, 0.0).pelle(3, 0.85); c[:, 3] = 0.0; esce.append((P, N, c, F, U))
    return esce


def albero_corda():
    """Il terzo: il vento lo ha piegato tutto da una parte. Dal braccio lungo pende una corda strappata; sul fusto, le mensole dei funghi."""
    A = Albero(73)
    tr = A.ramo([(-0.12, -0.30, 0.0), (-0.10, 0.45, 0.0), (0.06, 1.15, -0.05), (0.02, 1.85, 0.06), (0.26, 2.45, 0.04), (0.62, 2.95, -0.06)], [0.36, 0.30, 0.265, 0.245, 0.215, 0.165], k=0.12, avvita=-0.8, solchi=10)
    _radici(A, (-0.11, 0.0), 6, 0.315, 1.0, 0.9)
    lungo = A.ramo([(0.16, 2.30, 0.05), (0.66, 2.66, 0.24), (1.24, 2.78, 0.34), (1.84, 2.96, 0.30), (2.40, 2.92, 0.46), (2.92, 3.14, 0.40)], [0.160, 0.128, 0.112, 0.090, 0.064, 0.038], k=0.11)
    b1 = A.ramo([(0.56, 2.90, -0.05), (0.98, 3.44, -0.16), (1.36, 3.70, -0.06), (1.78, 4.16, -0.20), (2.28, 4.32, -0.12), (2.68, 4.62, -0.24)], [0.150, 0.118, 0.098, 0.075, 0.054, 0.032], k=0.10)
    b2 = A.ramo([(0.42, 2.74, 0.0), (0.46, 3.32, 0.12), (0.80, 3.84, 0.22), (0.96, 4.36, 0.14), (1.36, 4.74, 0.30)], [0.118, 0.092, 0.072, 0.054, 0.032], k=0.09)
    b3 = A.ramo([(0.36, 2.60, -0.06), (0.58, 2.96, -0.52), (1.02, 3.18, -0.90), (1.42, 3.52, -1.14), (1.92, 3.58, -1.42)], [0.105, 0.084, 0.066, 0.050, 0.030], k=0.08)
    A.vesti(lungo, 0.42, 5, 1, 0.34, (0.5, 0.9, 0.1)); A.vesti(b1, 0.28, 5, 1, 0.38, (0.6, 0.7, 0.0)); A.vesti(b2, 0.32, 4, 1, 0.42, (0.7, 0.6, 0.1)); A.vesti(b3, 0.34, 4, 1, 0.42, (0.7, 0.5, -0.2))
    mo = Tubo([(-0.02, 1.95, 0.02), (-0.32, 2.20, 0.10), (-0.52, 2.30, 0.16)], [0.095, 0.080, 0.070], 3, 0.05); mo.avvita, mo.solchi, mo.seme, mo.prof = 0.6, 17.0, 63, 0.016; A.grossi.append(mo)
    funghi = [(0.50, -58, 0.195), (0.66, -26, 0.115), (0.74, -86, 0.150), (1.02, -46, 0.095), (1.12, -76, 0.140), (1.42, -58, 0.070)]
    def f(p):
        d = A.legno(p); nudo = np.zeros(len(p))
        taglio = np.where(np.linalg.norm(p - V(-0.46, 2.27, 0.14), axis=1) < 0.42, _taglio_rotto(p, (-0.42, 2.25, 0.13), (-1.0, 0.3, 0.25), 91, 0.10), -1.0)
        nudo = np.where(taglio > d - 0.004, 1.0, nudo); d = np.maximum(d, taglio)
        d, sq = _squarcio(p, d, V(-0.02, 0, 0.0), 165, 0.50, 1.95, 0.105, 92); nudo = np.where(sq < 0, 1.0, nudo)
        d, buio = _nodo(p, d, tr, 0.60, 48, 0.085, 0.135); nudo = np.where(buio, 0.0, nudo)
        for y, g, r in funghi:                                                    # mezzi piatti, l'orlo rotondo, sotto rientrano
            q, _, rt = tr.punto((y + 0.30) / 3.35); w = (p - V(q[0], y, q[2])) @ giro(1, g); w = w - V(0, 0, rt * 0.92)
            u = np.hypot(w[:, 0] / 1.15, w[:, 2]); piatto = np.hypot(np.maximum(u - r * 0.80, 0), (w[:, 1] - 0.05 * u + 0.03) * (1 + 0.8 * (w[:, 1] < 0.0) * (u / r))) - 0.026 - 0.030 * np.clip(1 - u / r, 0, 1)
            piatto = piatto - 0.004 * np.cos(u * 170); nudo = np.where(piatto < d, 1.0, nudo); d = fondi(d, piatto, 0.010)
        return np.maximum(d, -p[:, 1] - 0.34), {"gemma": nudo, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    q, _, r = lungo.punto(0.60); c = A.caso; giu = 1.42
    corda = _corda([q + V(0, r * 0.2, 0), q + V(0.01, -0.45, 0.0), q + V(0.03, -0.95, 0.01), q + V(0.0, -giu, 0.02)], 0.024)
    # il giro attorno al ramo e il nodo in fondo
    for s in (-0.03, 0.03):
        g = np.linspace(0, 2 * np.pi, 12); t = Tubo([q + V(s + 0.014 * np.cos(a), (r + 0.016) * np.cos(a), (r + 0.016) * np.sin(a)) for a in g], [0.020] * 12, 1, 0.0)
        P, N, cc, F, U = t.pelle(5, 0.8, False); cc[:, 3] = 0.0; corda.append((P, N, cc, F, U))
    fine = q + V(0.0, -giu, 0.02)
    for k in range(3):
        g = np.linspace(0, 2 * np.pi, 9) + k; t = Tubo([fine + V(0.030 * np.cos(a), 0.016 * (k - 1) + 0.012 * np.sin(a + k), 0.030 * np.sin(a)) for a in g], [0.018] * 9, 1, 0.0)
        P, N, cc, F, U = t.pelle(5, 0.8, False); cc[:, 3] = 0.0; corda.append((P, N, cc, F, U))
    forma = A.forma(f, (-1.9, -0.45, -2.6), (4.2, 5.9, 1.9), 0.018, 13000, corda + _sfilacci(c, fine + V(0, -0.02, 0), (0, -1, 0), 0.20, 0.024, 7))
    POSATOI["albero_corda"] = A.posatoi(f)
    return forma


# ------------------------------------------------------------------ le ossa
def _osso(p, tubo, piatto=0.5, consumo=0.05, seme=0):
    """Un osso piatto e curvo (una costola): largo lungo l'asse x della sua terna, sottile nell'altro verso. Rende anche a che punto si è."""
    d, s, a, r = tubo.misura(p)
    k = 1.0 / np.sqrt(np.cos(a) ** 2 + (np.sin(a) / piatto) ** 2)
    return (d + r - r * k) * (0.55 + 0.45 * k) + consumo * r * (rumore(p, 9.0, seme) - 0.5) * 2, s


def _osso_lungo(p, a, b, r, seme=0):
    """Femore e simili: il fusto stretto, le due teste a noce, un po' di curva."""
    a, b = V(*a), V(*b); v = b - a; l = np.linalg.norm(v); v = v / l; x = np.cross(v, V(0, 1, 0)); x = x / max(np.linalg.norm(x), 1e-6)
    d = catena(p, [tuple(a), tuple((a + b) / 2 + x * 0.04 * l), tuple(b)], [r * 1.15, r * 0.82, r * 1.15], 0.02)
    for q, s in ((a, -1), (b, 1)):
        for g in (-1, 1):
            d = fondi(d, np.linalg.norm(p - (q + v * s * r * 0.35 + x * g * r * (0.85 if s > 0 else 0.55)), axis=1) - r * 1.18, r * 0.8)
        d = togli(d, np.linalg.norm(p - (q + v * s * r * 1.7), axis=1) - r * 0.62, r * 0.4)
    return d + 0.10 * r * (rumore(p, 14.0, seme) - 0.5)


def _cranio_bestia(p, s=1.0, rotto=True):
    """Un cranio di bestia con le corna, lungo mezzo metro: guarda +z, poggia a y = 0. Rende la distanza dall'osso e quella dalle corna."""
    p = p / s; q = specchia(p); x, y, z = p.T; ax = q[:, 0]
    k = Pezzi()
    k.piu(ellissoide(p, (0, 0.165, -0.10), (0.118, 0.105, 0.150)))
    # il muso: una scatola lunga che si stringe, il dorso diritto, i denti sotto
    t = np.clip((z + 0.02) / 0.40, 0, 1); largo = 0.082 - 0.040 * t + 0.014 * np.clip((t - 0.72) / 0.28, 0, 1); alto = 0.165 - 0.075 * t; basso = 0.050 - 0.012 * t
    k.piu(np.maximum(np.maximum(np.hypot(np.maximum(ax - largo * 0.45, 0) / 0.55, np.maximum(y - (alto - 0.03), 0) / 0.55) - 0.055, basso - y), np.maximum(-z - 0.02, z - 0.375 + 1.2 * np.maximum(y - 0.06, 0))) * 0.8, 0.045)
    k.piu(capsula(q, V(0.0, 0.205, -0.06), V(0.0, 0.110, 0.30), 0.036, 0.020), 0.03)
    # l'arco dello zigomo e l'orlo dell'orbita
    k.piu(catena(q, [(0.076, 0.085, 0.13), (0.118, 0.098, 0.05), (0.140, 0.120, -0.05), (0.106, 0.130, -0.17)], [0.018, 0.018, 0.015, 0.018], 0.01), 0.025)
    w = (q - V(0.096, 0.182, 0.015)) @ giro(1, 58); k.piu(np.hypot(np.hypot(w[:, 0], w[:, 1] * 1.08) - 0.050, w[:, 2]) - 0.015, 0.025)
    k.meno(ellissoide(q, (0.104, 0.180, 0.020), (0.040, 0.041, 0.052)), 0.012)
    k.meno(ellissoide(q, (0.118, 0.150, -0.105), (0.026, 0.040, 0.055)), 0.02)                      # la fossa dietro l'occhio
    # le narici: un buco solo, lungo, con la lama d'osso in mezzo
    k.meno(np.maximum(ellissoide(p, (0, 0.105, 0.335), (0.032, 0.032, 0.085)), 0.0035 - ax), 0.008)
    for g in range(6):                                                                                 # i denti
        zz = 0.075 + 0.036 * g; xx = 0.060 - 0.0045 * g
        k.piu(capsula(q, V(xx, 0.055, zz), V(xx + 0.002, 0.012 + 0.004 * (g % 2), zz + 0.004), 0.0165, 0.010, (1.25, 1.0, 1.0)), 0.004)
    k.meno(capsula(p, V(0, 0.03, 0.02), V(0, 0.03, 0.30), 0.032, 0.022), 0.015)                          # il palato
    # le suture e una spaccatura sulla fronte
    sut = np.abs(x + 0.012 * np.sin(z * 95) + 0.006 * np.sin(z * 210)); k.d = k.d + 0.004 * liscio(0.007, 0.0, sut) * (y > 0.12)
    if rotto:
        cr = np.abs(x - 0.035 - 0.5 * (z + 0.05) - 0.05 * (rumore(p, 22.0, 7) - 0.5)) - 0.006; k.meno(np.maximum(np.maximum(cr, 0.17 - y), np.abs(z + 0.09) - 0.08), 0.0)
        k.meno(ellissoide(p, (0.055, 0.262, -0.115), (0.034, 0.030, 0.042)) + 0.02 * (rumore(p, 30.0, 8) - 0.5), 0.0)
    osso = k.d + 0.005 * (rumore(p, 18.0, 9) - 0.5)
    # le corna: escono dalla nuca, vanno in fuori e risalgono in avanti; quella destra è spezzata
    corna = np.full(len(p), 9.0)
    for lato in (1, -1):
        m = V(lato, 1, 1); pt, rg = curva([V(0.075, 0.235, -0.135) * m, V(0.180, 0.300, -0.175) * m, V(0.320, 0.300, -0.130) * m, V(0.430, 0.330, 0.000) * m, V(0.455, 0.440, 0.120) * m], [0.056, 0.050, 0.040, 0.026, 0.006], 4)
        c = Tubo(pt, rg, 1); d, l, a, r = c.misura(p); d = d - 0.0035 * np.cos(l * 210) * liscio(0.44, 0.10, l) - 0.05 * r * np.cos(3 * a)
        if lato < 0 and rotto:
            d = np.maximum(d, _taglio_rotto(p, pt[9], np.array(pt[10]) - np.array(pt[8]), 12, 0.028))
        corna = np.minimum(corna, d)
    return osso * s, corna * s


def _cranio_uomo(p, s=1.0):
    """Un teschio: guarda +z, il mento a y = 0, alto ventidue centimetri."""
    p = p / s; q = specchia(p); x, y, z = p.T; k = Pezzi()
    k.piu(ellissoide(p, (0, 0.145, -0.022), (0.074, 0.074, 0.092)))
    k.piu(ellissoide(p, (0, 0.085, 0.030), (0.052, 0.052, 0.050)), 0.03)
    k.piu(capsula(q, V(0.0, 0.128, 0.066), V(0.052, 0.126, 0.042), 0.013, 0.012), 0.015)                  # le sopracciglia
    k.piu(catena(q, [(0.040, 0.082, 0.052), (0.064, 0.088, 0.022), (0.068, 0.095, -0.020)], [0.012, 0.009, 0.007], 0.01), 0.012)     # gli zigomi
    k.meno(ellissoide(q, (0.030, 0.104, 0.070), (0.021, 0.019, 0.030)), 0.006)
    k.meno(np.maximum(ellissoide(p, (0, 0.074, 0.078), (0.011, 0.018, 0.020)), 0.0015 - q[:, 0]), 0.004)
    k.piu(catena(q, [(0.0, 0.012, 0.060), (0.028, 0.014, 0.048), (0.050, 0.030, 0.008), (0.056, 0.068, -0.012)], [0.015, 0.014, 0.012, 0.009], 0.01), 0.006)      # la mandibola
    k.meno(np.maximum(np.abs(y - 0.042) - 0.004, np.maximum(0.01 - z, q[:, 0] - 0.040)), 0.004)            # la bocca chiusa a metà
    dente = np.abs(((q[:, 0] / 0.0095) % 1) - 0.5); riga = np.maximum(np.maximum(np.abs(y - 0.046) - 0.017, q[:, 0] - 0.034), 0.03 - z)
    k.d = k.d + 0.0030 * liscio(0.32, 0.5, dente) * (riga < 0)
    k.meno(ellissoide(p, (-0.045, 0.190, 0.010), (0.022, 0.026, 0.024)) + 0.012 * (rumore(p, 40.0, 3) - 0.5), 0.0)     # il colpo che lo ha ucciso
    return k.d * s


def _a_posto(p, dove, gradi=(0, 0, 0)):
    """Le coordinate di un pezzo girato (x, poi z, poi y) e messo in un punto."""
    g = giro(1, gradi[1]) @ giro(2, gradi[2]) @ giro(0, gradi[0]); return (p - V(*dove)) @ g


def _suolo(d, p, altro=None):
    return np.maximum(d, -p[:, 1] - 0.16)


def ossa_bestia():
    """Una bestia abbattuta da tanto: il cranio con le corna, la lama che l'ha uccisa ancora piantata in fronte; dietro, il collo e le prime costole che escono
    dalla terra, e la mandibola finita più in là."""
    spina = Tubo([(-0.24, 0.02, 0.0), (-0.08, 0.035, -0.26), (0.20, 0.025, -0.47), (0.56, 0.005, -0.58), (0.98, -0.05, -0.60)], [0.05] * 5, 4)
    caso = np.random.default_rng(5); vert = []
    for k in range(7):
        q, v, _ = spina.punto(0.13 + 0.128 * k); vert.append((q + caso.normal(size=3) * 0.010, (caso.uniform(-12, 12), np.degrees(np.arctan2(v[0], v[2])) + caso.uniform(-14, 14), caso.uniform(-22, 22)), 0.92 + 0.05 * k))
    costole = []
    for k, (u, alta) in enumerate(((0.52, 0.42), (0.66, 0.56), (0.80, 0.62), (0.93, 0.50))):
        q, v, _ = spina.punto(u); fuori = _verso((v[2], 0, -v[0])); dietro = V(v[0], 0, v[2])
        for lato in (-1, 1):
            if (k, lato) in ((0, -1), (3, 1)):
                continue
            l = lato * fuori; costole.append((Tubo([q + V(0, 0.02, 0) + 0.05 * l, q + V(0, 0.05, 0) + 0.26 * l, q + V(0, 0.42 * alta, 0) + 0.44 * l + 0.03 * dietro, q + V(0, 0.82 * alta, 0) + 0.36 * l + 0.09 * dietro, q + V(0, alta, 0) + 0.14 * l + 0.15 * dietro],
                                                    [0.022, 0.030, 0.032, 0.028, 0.0195], 4), 12 if (k, lato) in ((1, 1), (2, -1)) else 0))
    def f(p):
        d = np.full(len(p), 1.0); corno = np.zeros(len(p))
        for i, (t, rotta) in enumerate(costole):
            m = t.presso(p, 0.35)
            if m.any():
                q, _ = _osso(p[m], t, 0.54, 0.07, 20 + i)
                if rotta:
                    q = np.maximum(q, _taglio_rotto(p[m], t.p[rotta], t.t[rotta], 33 + i, 0.035))
                d[m] = np.minimum(d[m], q)
        for dove, g, s in vert:
            m = np.linalg.norm(p - dove, axis=1) < 0.55
            if m.any():
                d[m] = np.minimum(d[m], _vertebra(_a_posto(p[m], dove, g) / s) * s)
        d = np.minimum(d, _osso_lungo(p, (0.18, 0.030, 0.34), (0.70, 0.055, 0.10), 0.036, 31))
        # la mandibola: due rami che si uniscono davanti, coi denti
        w = _a_posto(p, (-0.72, 0.030, 0.10), (6, 118, 8)); q = specchia(w)
        mand = np.minimum(catena(q, [(0.012, 0.020, 0.34), (0.045, 0.022, 0.20), (0.085, 0.030, 0.02), (0.098, 0.090, -0.06), (0.100, 0.170, -0.075)], [0.021, 0.024, 0.027, 0.024, 0.014], 0.01, (1.25, 1.0, 1.0)), np.full(len(p), 9.0))
        for g in range(5):
            mand = np.minimum(mand, capsula(q, V(0.076 - 0.010 * g, 0.03, 0.06 + 0.036 * g), V(0.076 - 0.010 * g, 0.064, 0.06 + 0.036 * g), 0.013, 0.009))
        d = np.minimum(d, mand)
        w = _a_posto(p, (-0.30, -0.030, 0.26), (-9, 22, 11)); o, c = _cranio_bestia(w, 1.38); cr = fondi(o, c, 0.012); corno = np.where((c < o) & (cr < d), 1.0, corno); d = np.minimum(d, cr)
        return _suolo(d, p), {"gemma": np.zeros(len(p)), "rupe": corno, "resta": np.ones(len(p))}
    ossa = scolpisci_fine(f, (-1.25, -0.25, -1.25), (1.35, 1.5, 0.95), 0.0080, 13500, luce=(0.025, 0.07, 0.18), largo=0.02, intera=250)
    # la lama entra dalla fronte: l'elsa è fasciata, il filo mangiato
    g = giro(1, 14) @ giro(2, -13); return unisci(ossa, _messa(_spada_antica(1.04, 0.058, 0.014, 0.012), (g @ giro(0, 26)).T, (-0.27, 0.26, 0.20)))


def _vertebra(p):
    """Una vertebra grossa come un pugno: il corpo a rocchetto, il buco, l'ala e la spina."""
    q = specchia(p); r = np.hypot(p[:, 0], p[:, 1])
    d = np.maximum(r - 0.052 - 0.35 * np.abs(p[:, 2]) ** 1.3, np.abs(p[:, 2]) - 0.042) * 0.85
    d = fondi(d, capsula(q, V(0.035, 0.045, -0.005), V(0.115, 0.070, -0.030), 0.020, 0.012, (1.0, 1.0, 1.0)), 0.02)
    d = fondi(d, capsula(p, V(0, 0.085, -0.01), V(0, 0.185, -0.055), 0.020, 0.012, (1.5, 1.0, 0.8)), 0.03)
    d = fondi(d, anello(p, (0, 0.062, -0.004), 2, 0.034, 0.014), 0.015)
    return d + 0.004 * (rumore(p, 26.0, 4) - 0.5)


def _spada_antica(lunga, larga, spess=0.013, denti=0.010, rotta=False):
    """Una spada d'altri tempi, un pezzo a sé: si scolpisce più fine del resto (il filo di una lama è più sottile della griglia delle ossa: veniva a denti di sega).
    La punta verso -y (a -0.35 della lunghezza), l'elsa in alto. Ferro (G = 0), più arrugginito verso la guardia; l'impugnatura è di cuoio (anche A = 0)."""
    y0 = -0.35 * lunga; y1 = 0.52 * lunga
    def f(p):
        x, y, z = p.T; t = np.clip((y - y0) / (y1 - y0), 0, 1); ax = np.abs(x)
        w = larga * (0.74 + 0.26 * t) * np.clip((y - y0) / (larga * 2.4), 0.02, 1) ** 0.8; w = w - denti * liscio(0.60, 0.82, rumore(np.stack([np.sign(x) * 3.7, y, y * 0], 1), 7.0, 6)) - 0.22 * denti * rumore(np.stack([np.sign(x) * 5.1, y, y * 0], 1), 21.0, 7)
        sp = 0.0042 + (spess - 0.0042) * np.clip((w - ax) / (0.62 * larga), 0, 1) ** 0.8 - 0.0045 * np.clip(1 - (x / (0.20 * larga)) ** 2, 0, 1) * liscio(y0 + 0.18, y0 + 0.30, y)
        lama = np.maximum(np.maximum((np.abs(z) - sp) * 0.95, (ax - w) * 0.9), np.maximum(y0 - y, y - y1))
        if rotta:
            lama = np.maximum(lama, _taglio_rotto(p, (0, 0.02, 0), (0.35, -1.0, 0), 58, 0.03))
        g = specchia(p); elsa = catena(g, *curva([(0, y1, 0), (0.050, y1 + 0.013, 0), (0.086, y1 + 0.008, 0), (0.114, y1 - 0.022, 0)], [0.022, 0.018, 0.0155, 0.0125], 4), 0.0, (1.0, 1.0, 1.15))
        elsa = fondi(elsa, scatola(p, (0, y1 + 0.004, 0), (0.030, 0.022, 0.022), 0.006), 0.008)
        elsa = np.minimum(elsa, np.maximum(np.hypot(np.hypot(x, z) - 0.006, y - y1 - 0.238) - 0.024, -9.0)); elsa = np.minimum(elsa, np.hypot(np.maximum(np.hypot(x, z) - 0.018, 0), y - y1 - 0.212) - 0.0075)
        presa = np.maximum(np.hypot(x, z) - 0.0195 - 0.0032 * np.cos(y * 2 * np.pi / 0.026 + np.arctan2(x, z)) - 0.0030 * np.cos((y - y1 - 0.11) * 22), np.abs(y - y1 - 0.114) - 0.100)
        ferro = np.minimum(lama, elsa); return np.minimum(ferro, presa), {"gemma": np.ones(len(p)), "rupe": np.where(presa < ferro, 1.0, 0.36 * liscio(y1 - 0.40 * lunga, y1 - 0.02, y)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.16, y0 - 0.02, -0.06), (0.16, y1 + 0.30, 0.06), 0.0052, 3000, luce=(0.012, 0.03, 0.08), largo=0.02, intera=40)


def _messa(forma, gira, dove, misura=1.0):
    """Una forma già scolpita, girata (le righe di `gira`: dove vanno i suoi assi x, y, z), ingrandita e portata a posto."""
    return ((forma[0] @ gira) * misura + V(*dove), forma[1] @ gira) + tuple(forma[2:])


def _elmo(w):
    """L'elmo di un soldato: coppa a spicchi col bottone in cima, tesa corta davanti, tre lame a coprire la nuca, il cimiero spezzato."""
    x, y, z = w.T; a = np.arctan2(x, z); q = np.hypot(x, z / 1.08)
    r = np.sqrt((x / 0.132) ** 2 + (y / 0.146) ** 2 + (z / 0.146) ** 2) * 0.138
    coste = 0.0042 * liscio(0.80, 1.0, np.cos(6 * a) ** 2) * liscio(0.03, 0.07, q)
    d = np.maximum(np.abs(r - 0.138 - coste) - 0.0085, -y - 0.010)
    d = np.maximum(d, -(np.linalg.norm(w - V(0.082, 0.120, 0.075), axis=1) - 0.040 - 0.018 * rumore(w, 40.0, 5)))                    # il colpo che l'ha sfondato
    d = np.minimum(d, np.hypot(q - 0.137, y - 0.004) - 0.0125)
    d = fondi(d, np.linalg.norm((w - V(0, 0.150, 0)) * V(1, 0.8, 1), axis=1) - 0.021, 0.008)
    dietro = np.cos(a) - 0.30                                                                                                    # dove stanno le lame della nuca
    for k in range(3):
        rk = 0.146 + 0.024 * k + 0.42 * np.clip(-(y + 0.004 + 0.034 * k), 0, 0.06)
        lama = np.maximum(np.abs(q - rk) - 0.0075, np.abs(y + 0.024 + 0.034 * k) - 0.0225)
        d = np.minimum(d, np.maximum(lama, dietro * 0.15 + 0.012 * k))
    tesa = np.maximum(np.maximum(np.abs(y + 0.010 + 0.45 * (q - 0.14)) - 0.0075, q - 0.196 + 0.030 * (1 - np.cos(a)) * 4), np.maximum(0.128 - q, 0.55 - np.cos(a)))
    d = np.minimum(d, tesa)
    g = specchia(w); corno = catena(g, [(0.016, 0.055, 0.148), (0.050, 0.120, 0.170), (0.066, 0.200, 0.176)], [0.012, 0.0105, 0.0065], 0.006, (1.0, 1.0, 1.5))
    corno = np.where(x < 0, np.maximum(corno, _taglio_rotto(w, (-0.052, 0.125, 0.170), (-0.4, 1.0, 0.1), 6, 0.012)), corno)
    return np.minimum(d, corno)


def ossa_guerriero():
    """Chi non è tornato: il teschio con l'elmo rotolato lì accanto, le costole che escono dalla terra con la freccia ancora in mezzo, il braccio teso, la mano
    chiusa sulla spada spezzata."""
    G = 1.22; costole = []
    for i in range(6):
        for lato in (-1, 1):
            z0 = -0.02 - 0.066 * i; g = 1.0 - 0.085 * abs(i - 1.8); a = lato * 0.182 * g
            costole.append(Tubo([(0.02 * lato, 0.030, z0 + 0.03), (0.62 * a, 0.050, z0 + 0.028), (a, 0.120 * g, z0), (0.84 * a, 0.225 * g, z0 - 0.030), (0.32 * a, 0.275 * g, z0 - 0.045)], [0.015, 0.0175, 0.0180, 0.0165, 0.0135], 3))
    spina = Tubo([(0.0, 0.02, 0.14), (0.004, 0.030, -0.05), (-0.006, 0.026, -0.25), (0.012, 0.014, -0.46), (0.03, -0.01, -0.62)], [0.020, 0.027, 0.029, 0.032, 0.030], 3)
    mano = V(0.585, 0.034, 0.545); via = _verso((0.80, 0.02, 0.60)); assi = np.stack([np.cross(-via, V(0, 1, 0)), -via, V(0, 1, 0)], 1)
    def f(p):
        p = p / G; d = np.full(len(p), 1.0); ferro = np.zeros(len(p)); cuoio = np.zeros(len(p))
        w = _a_posto(p, (-0.050, -0.022, 0.300), (-50, 24, 10)); d = np.minimum(d, _cranio_uomo(w, 1.28))
        q, s, _, _ = spina.misura(p); d = np.minimum(d, q - 0.0060 * np.cos(s * 128))
        for i, t in enumerate(costole):
            m = t.presso(p, 0.3)
            if m.any() and i not in (3, 8):
                q, _ = _osso(p[m], t, 0.64, 0.05, 40 + i)
                if i in (4, 7, 10):
                    q = np.maximum(q, _taglio_rotto(p[m], t.p[8], t.t[7], 43 + i, 0.018))
                d[m] = np.minimum(d[m], q)
        # il bacino, mezzo sotto terra; le braccia: una lungo il fianco, l'altra tesa
        for lato in (-1, 1):
            w = _a_posto(p, (0.110 * lato + 0.03, 0.040, -0.66), (28, 34 * lato, 38 * lato)); ala = ellissoide(w, (0, 0, 0), (0.105, 0.118, 0.028)); ala = togli(ala, ellissoide(w, (0.0, 0.035, 0.026), (0.070, 0.080, 0.022)), 0.01)
            d = np.minimum(d, togli(ala, ellissoide(w, (0.03 * lato, -0.075, 0), (0.028, 0.030, 0.06)), 0.008))
        sacro = ellissoide(_a_posto(p, (0.030, 0.045, -0.655), (24, 0, 0)), (0, 0, 0), (0.062, 0.034, 0.075)); d = fondi(d, sacro + 0.006 * np.cos(p[:, 2] * 150), 0.018)
        for a, b, r, s in (((0.215, 0.040, 0.085), (0.425, 0.046, 0.255), 0.0205, 51), ((0.450, 0.042, 0.280), (0.565, 0.040, 0.490), 0.0160, 52), ((0.425, 0.034, 0.298), (0.520, 0.026, 0.490), 0.0130, 53),
                           ((-0.220, 0.034, 0.045), (-0.280, 0.026, -0.235), 0.0205, 54), ((-0.288, 0.026, -0.268), (-0.225, 0.012, -0.475), 0.0155, 55), ((0.120, 0.022, -0.78), (0.205, 0.018, -1.16), 0.0255, 56), ((-0.080, 0.020, -0.79), (-0.245, 0.004, -1.12), 0.0255, 57)):
            d = np.minimum(d, _osso_lungo(p, a, b, r, s))
        # le dita chiuse sull'impugnatura della spada spezzata (che è un pezzo a parte)
        w = (p - mano) @ assi + V(0, 0.52 * 0.98 + 0.115, 0)
        for k in range(4):
            c = V(0, 0.52 * 0.98 + 0.070 + 0.026 * k, 0); q = catena(w - c, [(0.050, 0.0, -0.012), (0.034, 0.002, 0.022), (-0.006, 0.0, 0.032), (-0.030, -0.002, 0.012)], [0.0115, 0.0110, 0.0100, 0.0085], 0.004)
            d = np.minimum(d, q)
        h = _elmo(_a_posto(p, (-0.38, 0.085, 0.40), (-24, -34, 30)) / 1.12) * 1.12; ferro = np.where(h < d, 1.0, ferro); cuoio = np.where(h < d, 0.12, cuoio); d = np.minimum(d, h)
        # la freccia fra le costole
        a, b = V(-0.03, 0.02, -0.14), V(-0.21, 0.60, -0.31); v = _verso(b - a); fr = capsula(p, a, b, 0.0095, 0.0095); w = p - b; l = w @ v; ra = w - l[:, None] * v; e1 = _verso(np.cross(v, V(0, 0, 1))); e2 = np.cross(v, e1)
        g = np.arctan2(ra @ e1, ra @ e2); rr = np.linalg.norm(ra, axis=1); penne = np.maximum(np.maximum(rr - 0.036, np.abs(l + 0.070) - 0.060 + 0.5 * rr), rr * np.abs(np.sin(1.5 * g)) * 0.8 - 0.0062)
        fr = np.minimum(fr, penne); cuoio = np.where(fr < d, 1.0, cuoio); ferro = np.where(fr < d, 0.0, ferro); d = np.minimum(d, fr)
        return _suolo(d * G, p * G), {"gemma": ferro, "rupe": cuoio, "resta": np.ones(len(p))}
    ossa = scolpisci_fine(f, (-0.90, -0.25, -1.60), (1.75, 0.95, 1.30), 0.0076, 14000, luce=(0.025, 0.06, 0.16), largo=0.02, intera=200)
    return unisci(ossa, _messa(_spada_antica(0.98, 0.052, 0.012, 0.010, True), assi.T, (mano - V(0, 0.52 * 0.98 + 0.115, 0) @ assi.T) * G, G))


def _pelle_secca(p, a, b, da, fino, seme):
    """La pelle seccata fra due costole: un telo tirato, tutto buchi e brandelli. a, b: le due curve (stesso numero di punti)."""
    d = np.full(len(p), 1.0); n = len(a.p); i0, i1 = int(da * (n - 1)), int(fino * (n - 1))
    for i in range(i0, i1):
        p0, p1, q0, q1 = a.p[i], a.p[i + 1], b.p[i], b.p[i + 1]; c = (p0 + p1 + q0 + q1) / 4
        u = (p1 + q1 - p0 - q0) / 2; w = (q0 + q1 - p0 - p1) / 2; lu, lw = np.linalg.norm(u), np.linalg.norm(w); u, w = u / lu, w / lw; w = w - u * (u @ w); w /= np.linalg.norm(w); m = np.cross(u, w)
        r = p - c; x, y, z = r @ u, r @ w, r @ m; insella = 0.10 * lw * (1 - (2 * y / lw) ** 2)
        d = np.minimum(d, np.maximum(np.maximum(np.abs(z + insella) - 0.0135, np.abs(x) - lu * 0.52), np.abs(y) - lw * 0.52))
    buchi = rumore(p, 5.5, seme) * 0.6 + rumore(p, 13.0, seme + 1) * 0.4
    return np.maximum(d, 0.35 * (buchi - 0.56))


def carcassa():
    """Quel che resta di una bestia enorme: è caduta sul dorso, le costole stanno su come le ordinate di una barca. Il cranio guarda di lato, fra due costole è
    rimasta la pelle, una è caduta fuori."""
    spina = Tubo([(0.10, -0.02, -2.05), (0.03, 0.06, -1.45), (0.0, 0.10, -0.70), (0.0, 0.10, 0.10), (-0.05, 0.10, 0.80), (0.02, 0.09, 1.25), (0.20, 0.08, 1.62)], [0.07, 0.095, 0.105, 0.105, 0.098, 0.088, 0.080], 4)
    caso = np.random.default_rng(8); costole = {}
    for k in range(7):
        z0 = -0.98 + 0.315 * k; g = 1.0 - 0.055 * (k - 3) ** 2 * (1.0 if k < 3 else 0.72)
        for lato in (-1, 1):
            l = g * caso.uniform(0.94, 1.05); sb = caso.uniform(-0.05, 0.05); x = lambda v: lato * v * l
            costole[(k, lato)] = Tubo([(x(0.06), 0.10, z0), (x(0.36), 0.12 * l, z0 - 0.01), (x(0.68), 0.44 * l, z0 - 0.05 + sb), (x(0.74), 0.92 * l, z0 - 0.13 + sb), (x(0.56), 1.32 * l, z0 - 0.22 + 1.4 * sb), (x(0.24), 1.56 * l, z0 - 0.30 + 1.8 * sb)],
                                      [0.047, 0.063, 0.067, 0.062, 0.053, 0.037], 4)
    rotte = {(1, 1): 13, (4, -1): 15, (6, 1): 10}; manca = {(5, 1)}
    caduta = Tubo([(1.02, 0.02, 0.02), (1.26, 0.05, 0.34), (1.24, 0.06, 0.78), (0.98, 0.05, 1.10), (0.66, 0.02, 1.20)], [0.046, 0.062, 0.062, 0.054, 0.038], 4)
    def f(p):
        d = np.full(len(p), 1.5); pelle = np.zeros(len(p)); corno = np.zeros(len(p)); x, y, z = p.T
        # la spina: un rocchetto dopo l'altro, coi processi laterali; l'estremo dietro si perde sotto terra
        m = spina.presso(p, 0.5)
        if m.any():
            q, s, a, r = spina.misura(p[m]); u = (s / 0.155) % 1 - 0.5; k = np.floor(s / 0.155)
            corpo = q + 0.030 * liscio(0.30, 0.50, np.abs(u)) - 0.012 * np.cos(u * 2 * np.pi) + 0.006 * (rumore(p[m], 16.0, 3) - 0.5)
            ali = capsula(np.stack([np.abs(p[m][:, 0] - np.interp(s, spina.s, spina.p[:, 0])), p[m][:, 1], u * 0.155], 1), V(0.07, 0.115, 0), V(0.205, 0.145, 0.0), 0.030, 0.017)
            d[m] = np.minimum(d[m], fondi(corpo, ali + 0.02 * (rumore(np.stack([k, k * 0, k * 0], 1), 3.1, 5) - 0.5), 0.03))
        for (k, lato), t in costole.items():
            m = t.presso(p, 0.42)
            if (k, lato) in manca or not m.any():
                continue
            q, _ = _osso(p[m], t, 0.52, 0.07, 20 + k * 2 + (lato > 0))
            if (k, lato) in rotte:
                i = rotte[(k, lato)]; q = np.maximum(q, _taglio_rotto(p[m], t.p[i], t.t[i], 60 + k, 0.05))
            d[m] = np.minimum(d[m], q)
        q, _ = _osso(p, caduta, 0.52, 0.07, 41); d = np.minimum(d, q)
        # il bacino: due ali svasate coi loro fori
        for lato in (-1, 1):
            w = _a_posto(p, (0.24 * lato + 0.04, 0.24, -1.52), (18, 34 * lato, 30 * lato)); ala = ellissoide(w, (0, 0, 0), (0.24, 0.34, 0.050)); ala = togli(ala, ellissoide(w, (0, 0.06, 0.050), (0.17, 0.25, 0.040)), 0.02)
            ala = togli(ala, ellissoide(w, (0.03 * lato, -0.18, 0), (0.060, 0.085, 0.2)), 0.02); d = fondi(d, ala + 0.012 * (rumore(p, 11.0, 44) - 0.5), 0.05)
        for a, b, r, s in (((0.42, 0.06, -1.62), (1.02, 0.09, -1.18), 0.060, 45), ((1.08, 0.07, -1.10), (0.98, 0.04, -0.52), 0.048, 46), ((-0.50, 0.05, -1.68), (-0.98, 0.02, -2.06), 0.060, 47), ((-0.62, 0.05, 1.18), (-1.10, 0.03, 1.52), 0.052, 48)):
            d = np.minimum(d, _osso_lungo(p, a, b, r, s))
        w = _a_posto(p, (0.50, -0.06, 2.02), (-10, 50, 16)); o, c = _cranio_bestia(w, 2.15); cr = fondi(o, c, 0.02); corno = np.where((c < o) & (cr < d), 1.0, corno); d = np.minimum(d, cr)
        for (k, lato, da, fino, s) in ((2, -1, 0.10, 0.52, 71), (3, -1, 0.08, 0.40, 72), (1, -1, 0.10, 0.34, 73), (3, 1, 0.12, 0.44, 74)):
            q = _pelle_secca(p, costole[(k, lato)], costole[(k + 1, lato)], da, fino, s); pelle = np.where(q < d, 1.0, pelle); d = np.minimum(d, q)
        return np.maximum(d, -y - 0.22), {"gemma": pelle, "rupe": corno * (1 - pelle), "resta": np.ones(len(p))}
    POSATOI["carcassa"] = [[round(float(v), 3) for v in costole[(2, 1)].p[-2] + V(0, 0.03, 0)], [round(float(v), 3) for v in costole[(4, 1)].p[-2] + V(0, 0.03, 0)]]
    return scolpisci_fine(f, (-1.65, -0.35, -2.5), (1.75, 1.95, 3.2), 0.0145, 15000, luce=(0.05, 0.14, 0.40), largo=0.03, intera=300)


# ------------------------------------------------------------------ la pietra lavorata: segni, crepe, scheggiature
def _tratto(u, v, a, b):
    """Distanza, nel piano, da un tratto."""
    ax, ay, bx, by = a[0], a[1], b[0] - a[0], b[1] - a[1]; t = np.clip(((u - ax) * bx + (v - ay) * by) / np.maximum(bx * bx + by * by, 1e-12), 0, 1)
    return np.hypot(u - ax - t * bx, v - ay - t * by)


def _caso_cella(i, j, k, seme):
    n = (i * 73856093) ^ (j * 19349663) ^ (k * 83492791 + seme * 7919 + 13); n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def _arco_tratti(cx, cy, r, da, a, n=7):
    g = np.radians(np.linspace(da, a, n)); return [(cx + r * np.cos(x), cy + r * np.sin(x)) for x in g]


# La scrittura perduta dei tre regni, inventata: la stessa sulle pietre runiche (grande, e di notte fa luce) e sulle lapidi (piccola e mangiata). Ogni segno sta in
# una casella larga e alta 1: onde, archi, gocce. Niente frecce, forche, saette e croci: ricorderebbero rune e simboli veri; niente che si legga come una cifra.
GLIFI = [
    ([_arco_tratti(0.02, 0.22, 0.23, -90, 270, 11), [(0.02, -0.01), (0.02, -0.50)], [(0.02, -0.22), (-0.27, -0.40)]], [(0.02, 0.22)]),                        # l'occhio
    ([[(-0.36, 0.30), (-0.16, 0.44), (0.12, 0.26), (0.36, 0.40)], [(-0.36, -0.02), (-0.16, 0.12), (0.12, -0.06), (0.36, 0.08)]], [(-0.18, -0.36), (0.18, -0.36)]),   # la marea
    ([_arco_tratti(0.62, 0.0, 0.70, 136, 224, 6), [(-0.06, 0.18), (0.26, 0.42)], [(-0.08, -0.08), (-0.38, 0.12)]], [(0.22, -0.02), (0.30, -0.36)]),               # il ramo
    ([[(-0.30, -0.46)] + _arco_tratti(0, 0.12, 0.30, 180, 0, 7) + [(0.30, -0.46)]], [(0.0, 0.06), (0.0, -0.24)]),                                               # la porta
    ([_arco_tratti(0.04, 0.20, 0.30, 100, 300)], [(-0.26, -0.40), (0.02, -0.44), (0.30, -0.36), (0.12, 0.22)]),                                               # le tre gocce
    ([_arco_tratti(-0.46, 0.0, 0.38, -62, 62, 6), _arco_tratti(0.46, 0.0, 0.38, 118, 242, 6)], [(0.0, 0.42), (0.0, -0.42)]),                                    # la clessidra
    ([[(0.32 * (1 - k / 14) * np.cos(k * 0.72 + 2.2), 0.14 + 0.34 * (1 - k / 14) * np.sin(k * 0.72 + 2.2)) for k in range(14)]], [(-0.22, -0.40), (0.06, -0.44)]),    # la chiocciola
    ([_arco_tratti(-0.9, 0.0, 1.02, -29, 29, 5), [(0.10, 0.24), (0.36, 0.36)], [(0.12, 0.0), (-0.24, 0.12)], [(0.10, -0.26), (0.36, -0.14)]], []),                   # la spina
]


def _glifo(u, v, quale, misura):
    """Distanza dal glifo (metri), centrato nell'origine e alto `misura`."""
    linee, punti = GLIFI[quale % len(GLIFI)]; a, b = u / misura, v / misura; d = np.full(len(u), 9.0)
    for l in linee:
        for i in range(len(l) - 1):
            d = np.minimum(d, _tratto(a, b, l[i], l[i + 1]))
    for q in punti:
        d = np.minimum(d, np.hypot(a - q[0], b - q[1]) - 0.035)
    return d * misura


def _righe(u, v, largo, alto, seme, dove, misura=0.88):
    """Il campo di una lapide, scritto: un glifo per casella (la casella di mezzo sta a cavallo dell'origine), solo dove `dove` è vero."""
    d = np.full(len(u), 9.0); i = np.round(u / largo).astype(np.int64); j = np.round(v / alto).astype(np.int64)
    if dove.any():
        for a, b in np.unique(np.stack([i[dove], j[dove]], 1), axis=0):
            m = dove & (i == a) & (j == b); d[m] = _glifo(u[m] - a * largo, v[m] - b * alto, int(_caso_cella(a, b, 1, seme) * 7.999), min(largo, alto) * misura)
    return d


def _incidi(d, segno, mezzo, fondo):
    """Scava nella pietra (d) i segni dati come distanza nel piano: larghi due volte `mezzo`, profondi `fondo` (anche diverso da punto a punto: dove il tempo ha
    consumato il solco si spiana; a stringerlo si spezzava in fossette). Rende anche dove sta il solco."""
    solco = np.maximum(segno - mezzo, -d - fondo * np.clip(1.25 - segno / mezzo, 0.15, 1))
    return togli(d, solco, 0.3 * mezzo), (segno < mezzo * 1.25) & (d < -0.02 * fondo)


def _scheggia(d, p, voci, seme=0):
    """Gli angoli saltati: colpi a conchiglia nei punti detti [(centro, raggio)]; il centro sta sullo spigolo o appena fuori."""
    for k, (c, r) in enumerate(voci):
        q = p - V(*c); s = 1.0 / V(*np.random.default_rng(seme * 31 + k).uniform(0.75, 1.25, 3))
        d = togli(d, np.linalg.norm(q * s, axis=1) - r + 0.22 * r * (rumore(p, 1.1 / r, seme + k) - 0.5) + 0.06 * r * (rumore(p, 4.0 / r, seme + k + 9) - 0.5), 0.004)
    return d


def _crepa(d, x, y, z, da, a, seme, largo=0.007, fondo=0.05):
    """Una crepa che attraversa la faccia davanti e finisce in niente."""
    a, da = V(*a), V(*da); v = a - da; l = np.linalg.norm(v); v = v / l; s = (x - da[0]) * v[0] + (y - da[1]) * v[1]; q = np.abs(-(x - da[0]) * v[1] + (y - da[1]) * v[0] + 0.13 * l * (rumore(np.stack([s, s * 0, s * 0], 1), 7.0 / l, seme) - 0.5) + 0.03 * l * (rumore(np.stack([s, s * 0, s * 0], 1), 26.0 / l, seme + 1) - 0.5))
    w = largo * np.clip(1.15 - s / l, 0, 1) - np.maximum(-s, 0)
    return np.maximum(d, -np.maximum(np.maximum(q - w, s - l), -d - fondo))


def _smussata(p, c, mezzo, r):
    return scatola(p, c, mezzo, r)


# ------------------------------------------------------------------ le tombe
def _emblema(u, v, r):
    """Il cerchio spezzato dei tre regni: un anello aperto e il punto che ne è uscito."""
    q = np.hypot(u, v); a = np.arctan2(v, u); return np.where(np.abs(a - 0.75) < 0.42, 9.0, np.abs(q - r)), np.hypot(u - 1.05 * r * np.cos(0.75), v - 1.05 * r * np.sin(0.75))


def lapide_tonda():
    """La prima: la cima tonda col bordo in rilievo, il cerchio spezzato dei regni e tre colonne di nomi che il tempo ha mangiato."""
    def f(p):
        x, y, z = p.T; w, h = 0.285, 0.80
        q = np.where(y > h, np.hypot(x, y - h) - w, np.abs(x) - w - 0.012 * np.clip(1 - y / h, 0, 1)); d = -fondi(-q, -(np.abs(z) - 0.082), 0.018)
        orlo = np.where(y > h, np.abs(np.hypot(x, y - h) - w + 0.040), np.abs(np.abs(x) - w + 0.040)); dentro = (q < -0.055) & (z > 0)
        d = d + 0.014 * liscio(0.052, 0.066, -q) * (z > 0) * (y > 0.27)                                                     # il campo rientra, il bordo resta
        e, punto = _emblema(x, y - h - 0.085, 0.082); d, _ = _incidi(d, np.where((z > 0) & (y > 0.79), np.minimum(e, punto - 0.007), 9.0), 0.0120, 0.018)
        s = _righe(x - 0.0975, y - 0.350, 0.195, 0.190, 3, (z > 0) & dentro & (y > 0.258) & (y < 0.822) & (np.abs(x) < 0.194)); via = liscio(0.44, 0.70, rumore(p, 5.0, 4))
        d, _ = _incidi(d, s, 0.0098, 0.016 * (1 - 0.74 * via))
        d = fondi(d, _smussata(p, (0, 0.085, 0.015), (0.385, 0.090, 0.185), 0.016), 0.010); d = fondi(d, _smussata(p, (0, 0.20, 0.008), (0.325, 0.045, 0.125), 0.016), 0.010)
        d = _scheggia(d, p, [((0.30, 0.96, 0.10), 0.105), ((-0.41, 0.17, 0.22), 0.105), ((0.41, 0.15, -0.18), 0.115), ((-0.31, 0.50, 0.11), 0.055), ((0.06, 1.115, 0.10), 0.050), ((-0.24, 1.0, -0.10), 0.07)], 11)
        d = _crepa(d, x, y, z, (0.31, 0.60), (-0.14, 0.42), 12, 0.010); d = consuma(d, p, 0.010, 6.0, 13, 0.0)
        return np.maximum(d + 0.004 * (rumore(p, 22.0, 14) - 0.5), -y - 0.22), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.5, -0.3, -0.3), (0.5, 1.2, 0.35), 0.0068, 9500, luce=(0.012, 0.045, 0.14), largo=0.01, intera=200)


def lapide_tetto():
    """La seconda: un cippo col suo tetto di pietra dagli angoli in su, uno spezzato; nella nicchia, la cera di tante candele."""
    def f(p):
        x, y, z = p.T; m = np.maximum(np.abs(x), np.abs(z)); mi = np.minimum(np.abs(x), np.abs(z)); s = Pezzi()
        fusto = _smussata(p, (0, 0.50, 0), (0.175 - 0.018 * 1, 0.46, 0.155), 0.014); campo = np.maximum(np.abs(x) - 0.118, np.abs(y - 0.40) - 0.215)
        fusto = fusto + 0.013 * liscio(0.0, -0.014, campo) * (z > 0.05); seg = _righe(x, y - 0.300, 0.215, 0.205, 29, (z > 0) & (campo < -0.010)); fusto, _ = _incidi(fusto, seg, 0.0104, 0.017)
        s.piu(fusto).piu(_smussata(p, (0, 0.055, 0), (0.300, 0.075, 0.275), 0.014), 0.008).piu(_smussata(p, (0, 0.165, 0), (0.235, 0.045, 0.210), 0.014), 0.008)
        nic = np.maximum(np.where(y > 0.785, np.hypot(x, y - 0.785) - 0.072, np.abs(x) - 0.072), np.maximum(0.700 - y, 0.045 - z)); s.meno(nic, 0.006)
        for cx, cz, ch, r in ((-0.022, 0.105, 0.050, 0.020), (0.030, 0.090, 0.030, 0.023), (0.006, 0.128, 0.018, 0.026)):       # la cera colata
            s.piu(np.maximum(np.hypot(x - cx, z - cz) - r - 0.010 * np.clip(1 - (y - 0.70) / ch, 0, 1), np.maximum(y - 0.700 - ch, 0.69 - y)), 0.010, 1.0)
        # il tetto: quattro falde concave che si rialzano agli angoli, i coppi a file, i colmi tondi che finiscono in un ricciolo, la cornice sotto la gronda; il bottone in cima
        ax, az = np.abs(x) / 0.305, np.abs(z) / 0.305; u = np.maximum(ax, az); ang = np.clip(np.minimum(ax, az), 0, 1.08) ** 5
        su = 0.948 + 0.205 * np.clip(1 - u, 0, 1) ** 1.45 + 0.080 * ang; sotto = np.minimum(su - 0.045, 0.938 + 0.080 * ang)
        coppi = 0.0085 * np.cos(2 * np.pi * np.where(ax > az, z, x) / 0.07625) + 0.0080 * ((u * 3.3) % 1.0)
        tetto = np.maximum(np.maximum((y - su - coppi) * 0.80, (sotto - y) * 0.80), (u - 1.0) * 0.305 + 0.008 * (rumore(p, 14.0, 22) - 0.5))
        colmi = np.maximum(np.hypot(np.abs(ax - az) * 0.2157, (y - su - 0.012) * 0.85) - 0.0215, (u - 1.02) * 0.305)
        ricci = np.linalg.norm(np.stack([np.abs(x) - 0.300, y - 1.050, np.abs(z) - 0.300], 1), axis=1) - 0.0285
        s.piu(np.minimum(tetto, np.minimum(np.where(u > 0.05, colmi, 9.0), ricci)), 0.008).piu(_smussata(p, (0, 0.925, 0), (0.205, 0.024, 0.185), 0.010), 0.006)
        s.piu(ellissoide(p, (0, 1.195, 0), (0.047, 0.042, 0.047)), 0.012).piu(ellissoide(p, (0, 1.250, 0), (0.026, 0.040, 0.026)), 0.012)
        d = _scheggia(s.d, p, [((0.330, 1.02, 0.325), 0.165), ((-0.32, 0.11, 0.30), 0.105), ((0.25, 0.20, -0.22), 0.080), ((-0.17, 0.64, 0.16), 0.050), ((-0.34, 0.98, -0.10), 0.070)], 23)
        d = _crepa(d, x, y, z, (-0.19, 0.42), (0.09, 0.66), 24, 0.008); d = consuma(d, p, 0.009, 6.5, 25, 0.0)
        return np.maximum(d + 0.004 * (rumore(p, 24.0, 26) - 0.5), -y - 0.22), {"gemma": s.m, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    FIAMME["lapide_tetto"] = [[-0.022, 0.756, 0.105], [0.030, 0.736, 0.090]]
    return scolpisci_fine(f, (-0.42, -0.3, -0.42), (0.42, 1.35, 0.42), 0.0068, 12000, luce=(0.012, 0.045, 0.14), largo=0.02, intera=150)


def lapide_spezzata():
    """La terza: si è spaccata di traverso; la metà di sopra è caduta sull'erba, con la faccia in su."""
    def lastra(p):
        x, y, z = p.T; w, h = 0.255, 0.98
        q = np.maximum(np.abs(x) - w, np.maximum(y - h, (np.abs(x) * 0.80 + (y - h) * 0.60) - 0.140)); d = -fondi(-q, -(np.abs(z) - 0.078), 0.016)
        d = d + 0.012 * liscio(0.040, 0.054, -q) * (z > 0) * (y > 0.24)
        e, punto = _emblema(x, y - 0.855, 0.072); d, _ = _incidi(d, np.where(z > 0, np.minimum(e, punto - 0.007), 9.0), 0.0100, 0.016)
        s = _righe(x - 0.0925, y - 0.345, 0.185, 0.185, 33, (z > 0) & (np.abs(x) < 0.184) & (y > 0.255) & (y < 0.755)) ; d, _ = _incidi(d, s, 0.0098, 0.016 * (1 - 0.74 * liscio(0.46, 0.70, rumore(p, 5.0, 34))))
        return _scheggia(d, p, [((0.27, 0.84, 0.09), 0.080), ((-0.27, 0.70, 0.09), 0.065), ((-0.27, 0.32, -0.09), 0.070)], 35)
    def rottura(p):
        x, y, z = p.T; return y - 0.500 - 0.42 * x - 0.055 * np.sign(z) * liscio(0.0, 0.05, np.abs(z)) - 0.085 * (rumore(p, 7.0, 36) - 0.5) - 0.040 * (rumore(p, 19.0, 37) - 0.5)
    def f(p):
        d = np.maximum(lastra(p), rottura(p)); d = fondi(d, _smussata(p, (0, 0.070, 0.01), (0.350, 0.085, 0.175), 0.016), 0.010)
        w = (p - V(0.20, 0.052, 0.44)) @ giro(1, 34) @ giro(2, -5) @ giro(0, -83); w = w + V(0.0, 0.74, 0.0); su = np.maximum(lastra(w), -rottura(w)); d = np.minimum(d, su)
        for c, r, s in (((-0.24, 0.02, 0.33), 0.075, 3), ((0.42, 0.02, 0.12), 0.055, 4), ((-0.06, 0.015, 0.24), 0.045, 5)):                       # i pezzi più piccoli
            q = p - V(*c); caso = np.random.default_rng(s); m = np.linalg.norm(q * V(1, 1.5, 1), axis=1) - r
            for _ in range(7):
                n = _verso(caso.normal(size=3)); m = np.maximum(m, q @ n - r * caso.uniform(0.45, 0.8))
            d = np.minimum(d, m)
        d = _scheggia(d, p, [((0.37, 0.15, 0.19), 0.090), ((-0.37, 0.15, -0.16), 0.100)], 38); d = consuma(d, p, 0.009, 6.0, 39, 0.0)
        return np.maximum(d + 0.004 * (rumore(p, 22.0, 40) - 0.5), -p[:, 1] - 0.22), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.5, -0.3, -0.3), (0.80, 0.95, 1.10), 0.0068, 9500, luce=(0.012, 0.045, 0.14), largo=0.03, intera=150)


def lapide_rozza():
    """La quarta: una pietra di fiume piantata in piedi, spianata solo davanti, con un nome solo."""
    def f(p):
        x, y, z = p.T; caso = np.random.default_rng(7); t = np.clip(y / 1.1, 0, 1)
        d = (np.linalg.norm((p - V(0.02, 0.42, -0.01)) / V(0.310 - 0.05 * 0, 0.72, 0.200), axis=1) - 1) * 0.200
        for _ in range(9):
            n = _verso(caso.normal(size=3) * V(1, 0.55, 0.8)); d = -fondi(-d, -(((p - V(0.02, 0.42, 0)) @ n) - np.linalg.norm(V(0.29, 0.66, 0.18) * n) * caso.uniform(0.80, 0.94)), 0.012)
        d = -fondi(-d, -(z - 0.105 + 0.05 * (y - 0.5) - 0.010 * (rumore(p, 5.0, 41) - 0.5)), 0.010)
        s = _righe(x, y - 0.420, 0.235, 0.235, 47, (z > 0) & (np.abs(x) < 0.117) & (y > 0.305) & (y < 1.005)) ; d, _ = _incidi(d, s, 0.0118, 0.019 * (1 - 0.65 * liscio(0.46, 0.72, rumore(p, 5.0, 43))))
        d = _crepa(d, x, y, z, (0.26, 0.86), (0.02, 0.60), 44, 0.010); d = consuma(d, p, 0.016, 4.5, 45, 0.0)
        for c, m, s in (((-0.28, 0.0, 0.10), (0.13, 0.10, 0.11), 6), ((0.27, 0.0, 0.14), (0.15, 0.09, 0.12), 7), ((0.03, -0.02, 0.23), (0.12, 0.08, 0.09), 8), ((0.10, 0.0, -0.22), (0.16, 0.10, 0.11), 9)):       # i sassi che la rincalzano
            q = p - V(*c); caso = np.random.default_rng(s); k = (np.linalg.norm(q / V(*m), axis=1) - 1) * min(m)
            for _ in range(7):
                n = _verso(caso.normal(size=3)); k = -fondi(-k, -(q @ n - np.linalg.norm(V(*m) * n) * caso.uniform(0.66, 0.9)), 0.008)
            d = np.minimum(d, k)
        return np.maximum(d + 0.006 * (rumore(p, 17.0, 46) - 0.5), -y - 0.22), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.5, -0.3, -0.42), (0.5, 1.25, 0.42), 0.0072, 8000, luce=(0.012, 0.045, 0.14), largo=0.01, intera=200)


def tumulo():
    """I sassi ammucchiati su chi è sepolto, e la ciotola delle offerte che qualcuno ha lasciato, sbeccata."""
    caso = np.random.default_rng(12); sassi = []
    for giro_, (quanti, rx, rz, y, g) in enumerate(((15, 0.36, 0.72, 0.02, 0.150), (10, 0.22, 0.52, 0.12, 0.140), (5, 0.09, 0.30, 0.20, 0.125))):
        for k in range(quanti):
            a = 2 * np.pi * (k + caso.uniform(-0.25, 0.25)) / quanti + giro_ * 0.3; m = V(caso.uniform(0.85, 1.25), caso.uniform(0.55, 0.75), caso.uniform(0.80, 1.15)) * g
            sassi.append((V(np.sin(a) * rx, y + caso.uniform(-0.02, 0.02), np.cos(a) * rz), m, giro(1, caso.uniform(0, 360)) @ giro(0, caso.uniform(-18, 18)), [(_verso(caso.normal(size=3) * V(1, 0.9, 1)), caso.uniform(0.66, 0.90)) for _ in range(8)]))
    sassi += [(V(x, 0.0, z), V(0.26, 0.16, 0.30), np.eye(3), []) for x, z in ((0, 0.3), (0, -0.3), (0, 0))]
    def f(p):
        d = np.full(len(p), 1.0); m2 = np.zeros(len(p))
        for c, m, g, tagli in sassi:
            q = p - c; v = np.linalg.norm(q, axis=1) < m.max() + 0.22
            if not v.any():
                continue
            q = q[v] @ g; k = (np.linalg.norm(q / m, axis=1) - 1) * m.min()
            for n, u in tagli:
                k = -fondi(-k, -(q @ n - np.linalg.norm(m * n) * u), 0.010)
            d[v] = np.minimum(d[v], k)
        d = d + 0.012 * (rumore(p, 9.0, 51) - 0.5) + 0.006 * (rumore(p, 23.0, 52) - 0.5)
        w = _a_posto(p, (0.10, 0.235, 0.50), (8, 0, -7)); q = np.hypot(w[:, 0], w[:, 2]); cio = np.maximum(np.abs(np.linalg.norm(w * V(1, 1.35, 1) - V(0, 0.055, 0), axis=1) - 0.100) - 0.0115, w[:, 1] - 0.032)
        cio = np.minimum(cio, np.hypot(q - 0.098, w[:, 1] - 0.032) - 0.0135); cio = np.maximum(cio, -(np.linalg.norm(w - V(0.09, 0.045, 0.045), axis=1) - 0.036)); m2 = np.where(cio < d, 1.0, m2); d = np.minimum(d, cio)
        return np.maximum(d, -p[:, 1] - 0.20), {"gemma": m2, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.62, -0.28, -0.98), (0.62, 0.48, 0.98), 0.0105, 7000, luce=(0.02, 0.06, 0.16), largo=0.02, intera=150)


def _cero(p, x, z, y, alto, r, seme):
    """Un cero consumato: la cima a conca, l'orlo da cui è colata la cera, la colata che si allarga al piede. Rende (cera, stoppino)."""
    w = p - V(x, y, z); q = np.hypot(w[:, 0], w[:, 2]); a = np.arctan2(w[:, 2], w[:, 0]); orlo = alto - 0.35 * r * (rumore(np.stack([np.cos(a) * 1.3, np.sin(a) * 1.3, a * 0], 1), 1.0, seme) - 0.2)
    gocce = 0.16 * r * np.clip(np.cos(a * 3 + seme) + 0.4 * np.cos(a * 5 + 2 * seme), 0, 1) * liscio(alto, alto * 0.55, w[:, 1]); piede = r * 0.75 * np.exp(-np.maximum(w[:, 1], 0) / (0.35 * r))
    cera = np.maximum(np.maximum(q - r - gocce - piede, w[:, 1] - orlo - 0.10 * r), -w[:, 1] - 0.012); cera = togli(cera, np.linalg.norm(w - V(0, alto + 0.50 * r, 0), axis=1) - 0.80 * r, 0.15 * r)
    return cera, capsula(w, V(0, alto - 0.4 * r, 0), V(0.12 * r, alto + 0.42 * r, 0), 0.0055, 0.0045)


def ceri():
    """Cinque ceri di altezze diverse colati su una pietra piatta: qualcuno torna ogni sera ad accenderne uno."""
    voci = [(0.00, 0.00, 0.190, 0.034, 1), (-0.085, 0.040, 0.105, 0.030, 2), (0.080, 0.050, 0.070, 0.036, 3), (0.045, -0.075, 0.135, 0.027, 4), (-0.050, -0.070, 0.045, 0.032, 5)]; base = 0.045
    def f(p):
        caso = np.random.default_rng(3); d = (np.linalg.norm((p - V(0, 0.0, 0)) / V(0.205, 0.062, 0.170), axis=1) - 1) * 0.062
        d = -fondi(-d, -(p[:, 1] - base), 0.010)
        for _ in range(8):
            n = _verso(caso.normal(size=3) * V(1, 0.3, 1)); d = -fondi(-d, -(p @ n - np.linalg.norm(V(0.205, 0.05, 0.170) * n) * caso.uniform(0.78, 0.95)), 0.006)
        d = d + 0.006 * (rumore(p, 26.0, 91) - 0.5); cera = np.full(len(p), 9.0); filo = np.full(len(p), 9.0)
        for x, z, alto, r, s in voci:
            a, b = _cero(p, x, z, base, alto, r, s); cera = fondi(cera, a, 0.012); filo = np.minimum(filo, b)
        tutta = np.minimum(np.minimum(d, cera), filo); m = np.where(np.minimum(cera, filo) < d, 1.0, 0.0)
        return np.maximum(tutta, -p[:, 1] - 0.06), {"gemma": m, "rupe": np.where((filo < cera) & (filo < d), 1.0, 0.0), "resta": np.ones(len(p))}
    FIAMME["ceri"] = [[round(x + 0.12 * r, 3), round(base + alto + 0.40 * r, 3), z] for x, z, alto, r, s in voci if s != 5]
    return scolpisci_fine(f, (-0.26, -0.10, -0.24), (0.26, 0.30, 0.24), 0.0035, 3200, luce=(0.006, 0.022, 0.07), largo=0.01, intera=60)


# ------------------------------------------------------------------ il Campo dei Senza Nome
# Pietre lisce: nessuno ha cancellato un nome, non ce l'hanno mai scritto. Ai piedi, il piattino di coccio per il lume.
def _piattino(p, c, r=0.062, cera=True, seme=0):
    """Un piattino di coccio con un dito di cera e lo stoppino. Rende (tutto, dov'è cera)."""
    w = p - V(*c); q = np.hypot(w[:, 0], w[:, 2]); y = w[:, 1]; fondo = 0.030 * np.clip(q / r, 0, 1.4) ** 2.2
    d = np.maximum(np.abs(y - 0.008 - fondo) - 0.0075, q - r); d = np.minimum(d, np.hypot(q - r, y - 0.040) - 0.0085); d = np.minimum(d, np.maximum(q - 0.55 * r, np.abs(y - 0.004) - 0.010))
    if not cera:
        return d, np.zeros(len(p))
    ce = np.maximum(q - 0.72 * r - 0.004 * np.cos(3 * np.arctan2(w[:, 2], w[:, 0]) + seme), np.abs(y - 0.018) - 0.013); mozzo = np.maximum(np.hypot(w[:, 0] - 0.004, w[:, 2]) - 0.017, np.abs(y - 0.036) - 0.020)
    ce = fondi(ce, mozzo, 0.012); ce = np.minimum(ce, capsula(w, V(0.004, 0.05, 0), V(0.008, 0.072, 0.002), 0.0050, 0.0042)); return np.minimum(d, ce), np.where(ce < d, 1.0, 0.0)


def muta_tonda():
    """La cima tonda col bordo in rilievo e, dentro, il campo liscio: consumato in mezzo, all'altezza della mano, da chi ci si è appoggiato."""
    def f(p):
        x, y, z = p.T; w, h = 0.300, 0.86
        q = np.where(y > h, np.hypot(x, y - h) - w, np.abs(x) - w - 0.014 * np.clip(1 - y / h, 0, 1)); d = -fondi(-q, -(np.abs(z) - 0.088), 0.030)
        d = d + 0.017 * liscio(0.050, 0.070, -q) * (z > 0) * (y > 0.30); d = d + 0.010 * np.exp(-((x + 0.03) / 0.13) ** 2 - ((y - 0.80) / 0.17) ** 2) * (z > 0)
        d = fondi(d, _smussata(p, (0, 0.080, 0.055), (0.415, 0.090, 0.245), 0.020), 0.014); d = fondi(d, _smussata(p, (0, 0.215, 0.006), (0.345, 0.055, 0.135), 0.018), 0.012)
        d = _sbrecco(d, p, [((-0.27, 1.02, 0.09), 0.055), ((0.41, 0.16, 0.29), 0.075), ((-0.41, 0.14, -0.18), 0.070), ((0.31, 0.55, -0.09), 0.035)], 471)
        d = consuma(d, p, 0.011, 5.0, 472, 0.0) + 0.004 * (rumore(p, 20.0, 473) - 0.5); m, ce = _piattino(p, (-0.02, 0.168, 0.215), seme=1)
        return np.maximum(np.minimum(d, m), -y - 0.22), {"gemma": np.where(m < d, ce, 0.0), "rupe": np.where((m < d) & (ce < 0.5), 1.0, 0.0), "resta": np.ones(len(p))}
    FIAMME["muta_tonda"] = [[-0.013, 0.242, 0.217]]
    return scolpisci_fine(f, (-0.52, -0.3, -0.32), (0.52, 1.27, 0.40), 0.0070, 9000, luce=(0.012, 0.045, 0.14), largo=0.01, intera=200)


def muta_rozza():
    """Una pietra di fiume piantata in piedi: davanti l'acqua l'aveva già fatta liscia, e l'hanno lasciata così."""
    def f(p):
        x, y, z = p.T; caso = np.random.default_rng(23); c = V(-0.02, 0.44, -0.01); m = V(0.300, 0.74, 0.205)
        d = (np.linalg.norm((p - c) / m, axis=1) - 1) * 0.205
        for _ in range(7):
            n = _verso(caso.normal(size=3) * V(1, 0.5, 0.7)); d = -fondi(-d, -(((p - c) @ n) - np.linalg.norm(m * n) * caso.uniform(0.84, 0.96)), 0.035)
        d = -fondi(-d, -(z - 0.120 + 0.06 * (y - 0.5) + 0.02 * x - 0.010 * (rumore(p, 3.0, 481) - 0.5)), 0.028); d = _crepa(d, x, y, z, (-0.27, 0.80), (0.03, 0.42), 482, 0.010); d = consuma(d, p, 0.013, 4.0, 483, 0.0)
        for k, (cc, mm) in enumerate((((-0.30, 0.0, 0.08), (0.14, 0.10, 0.12)), ((0.27, 0.0, 0.06), (0.13, 0.11, 0.13)), ((0.02, -0.02, 0.255), (0.16, 0.085, 0.125)), ((-0.12, 0.0, -0.22), (0.15, 0.09, 0.10)))):
            q = p - V(*cc); caso = np.random.default_rng(31 + k); s = (np.linalg.norm(q / V(*mm), axis=1) - 1) * min(mm)
            for _ in range(7):
                n = _verso(caso.normal(size=3)); s = -fondi(-s, -(q @ n - np.linalg.norm(V(*mm) * n) * caso.uniform(0.68, 0.9)), 0.010)
            s = np.maximum(s, y - 0.052) if k == 2 else s; d = np.minimum(d, s)
        d = d + 0.005 * (rumore(p, 17.0, 484) - 0.5); pi, ce = _piattino(p, (0.02, 0.050, 0.250), seme=2)
        return np.maximum(np.minimum(d, pi), -y - 0.22), {"gemma": np.where(pi < d, ce, 0.0), "rupe": np.where((pi < d) & (ce < 0.5), 1.0, 0.0), "resta": np.ones(len(p))}
    FIAMME["muta_rozza"] = [[0.027, 0.124, 0.252]]
    return scolpisci_fine(f, (-0.5, -0.3, -0.42), (0.5, 1.25, 0.44), 0.0074, 8000, luce=(0.012, 0.045, 0.14), largo=0.01, intera=200)


def muta_bassa():
    """La più piccola: un cuscino di pietra con la conca in mezzo per l'acqua piovana, dove bevono gli uccelli. Il lume sta su un angolo."""
    def f(p):
        x, y, z = p.T; w = p @ giro(1, 6).T; d = scatola(w, (0, 0.12, 0), (0.30, 0.205, 0.235), 0.075); d = togli(d, (np.linalg.norm((p - V(-0.03, 0.395, 0.0)) / V(0.175, 0.105, 0.140), axis=1) - 1) * 0.105, 0.022)
        d = fondi(d, _smussata(p, (0, -0.01, 0), (0.385, 0.075, 0.315), 0.022), 0.016); d = _sbrecco(d, p, [((0.28, 0.29, 0.21), 0.050), ((-0.37, 0.05, 0.30), 0.070), ((-0.28, 0.27, -0.21), 0.050)], 491)
        d = consuma(d, p, 0.012, 5.0, 492, 0.0) + 0.004 * (rumore(p, 19.0, 493) - 0.5); m, ce = _piattino(p, (0.285, 0.062, 0.235), 0.055, seme=3)
        return np.maximum(np.minimum(d, m), -y - 0.20), {"gemma": np.where(m < d, ce, 0.0), "rupe": np.where((m < d) & (ce < 0.5), 1.0, 0.0), "resta": np.ones(len(p))}
    FIAMME["muta_bassa"] = [[0.292, 0.136, 0.237]]
    return scolpisci_fine(f, (-0.46, -0.28, -0.42), (0.46, 0.42, 0.42), 0.0070, 5000, luce=(0.012, 0.045, 0.14), largo=0.01, intera=200)


ALTEZZA_CORDA, LUCE_CORDA, CALA_CORDA = 1.18, 2.195, 0.21           # dove passa la corda dello steccato, quanto c'è da un picchetto all'altro, di quanto cala in mezzo


def picchetto():
    """Un paletto dello steccato: il ramo spaccato a metà e piantato, la testa rotta di sbieco, due giri di corda e il nodo."""
    A = Albero(101); A.ramo([(0.0, -0.40, 0.0), (0.02, 0.35, 0.01), (-0.015, 0.90, -0.01), (0.015, 1.56, 0.01)], [0.092, 0.080, 0.072, 0.066], k=0.02, avvita=0.3, solchi=15.0, prof=0.008)
    A.ramo([(0.0, 0.62, 0.0), (0.10, 0.72, 0.05), (0.145, 0.77, 0.07)], [0.034, 0.028, 0.024], k=0.04, prof=0.004); corde = []
    for s in (-0.017, 0.017):
        g = np.linspace(0, 2 * np.pi, 14); corde.append(Tubo([V(0.088 * np.cos(a), ALTEZZA_CORDA + s + 0.010 * np.sin(a), 0.088 * np.sin(a)) for a in g], [0.0165] * 14, 1, 0.0))
    corde.append(Tubo([(0.02, ALTEZZA_CORDA + 0.01, 0.085), (0.045, ALTEZZA_CORDA - 0.07, 0.105), (0.03, ALTEZZA_CORDA - 0.17, 0.098)], [0.0165, 0.0145, 0.018], 3, 0.0))
    def f(p):
        d = A.legno(p); nudo = np.zeros(len(p)); d, nudo = _tagliata(p, d, _taglio_rotto(p, (0.0, 1.43, 0.0), (0.35, 1.0, 0.20), 501, 0.045), nudo); d, nudo = _tagliata(p, d, np.where(np.linalg.norm(p - V(0.14, 0.77, 0.07), axis=1) < 0.12, _taglio_rotto(p, (0.128, 0.752, 0.062), (0.8, 0.5, 0.4), 502, 0.015), -1.0), nudo)
        d, nudo = _tagliata(p, d, np.where(p[:, 1] > -0.1, 0.030 - 0.018 * p[:, 1] * 0 - (p @ _verso(V(0.25, 0, 1.0)) + 0.072) + 0.008 * rumore(p * V(30, 2.0, 30), 1.0, 503), -1.0), nudo)      # il lato spaccato
        co = np.full(len(p), 9.0)
        for t in corde:
            m = t.presso(p, 0.08)
            if m.any():
                q, s, a, r = t.misura(p[m]); co[m] = np.minimum(co[m], q + 0.0026 * np.cos(2 * np.pi * s / 0.034 + a))
        c = np.where(co < d, 1.0, 0.0); return np.maximum(np.minimum(d, co), -p[:, 1] - 0.34), {"gemma": nudo * (1 - c), "rupe": c, "resta": np.ones(len(p))}
    return stendi(scolpisci_fine(f, (-0.18, -0.42, -0.18), (0.24, 1.62, 0.20), 0.0085, 2600, luce=(0.015, 0.05, 0.12), largo=0.03, intera=60), A.grossi + corde)


def corda_tesa():
    """La corda fra due picchetti: tre trefoli ritorti, molle in mezzo. Va da -x a +x; le strisce si appendono sulla stessa curva (Luoghi._cimitero)."""
    m = 0.5 * LUCE_CORDA; return insieme5(*_corda([(x * m, -CALA_CORDA * (1 - x * x), 0.0) for x in np.linspace(-1, 1, 11)], 0.021, 7.0, 3, 0.062))


def _ciottolo(p, c, m, seme, tagli=6):
    """Un sasso di fiume: un uovo schiacciato, con qualche faccia che l'acqua ha spianato."""
    q = p - V(*c); caso = np.random.default_rng(seme); s = (np.linalg.norm(q / V(*m), axis=1) - 1) * min(m)
    for _ in range(tagli):
        n = _verso(caso.normal(size=3) * V(1, 0.7, 1)); s = -fondi(-s, -(q @ n - np.linalg.norm(V(*m) * n) * caso.uniform(0.80, 0.94)), 0.45 * min(m))
    return s


def pila_sassi():
    """Chi passa posa un sasso sopra quello di prima. Sette, di tre pietre diverse, il più piccolo in cima e un po' fuori piombo."""
    voci = [((0.0, 0.035, 0.0), (0.225, 0.070, 0.185), 0, 0), ((0.022, 0.138, 0.012), (0.172, 0.052, 0.140), 1, 9), ((-0.014, 0.222, -0.006), (0.136, 0.045, 0.118), 2, -7), ((0.026, 0.298, 0.010), (0.102, 0.041, 0.086), 0, 11),
            ((0.004, 0.363, 0.0), (0.078, 0.033, 0.068), 1, -10), ((0.022, 0.420, 0.004), (0.052, 0.030, 0.047), 0, 8), ((0.012, 0.468, 0.002), (0.031, 0.024, 0.029), 2, 0),
            ((-0.275, 0.012, 0.115), (0.078, 0.046, 0.064), 2, 14), ((0.255, 0.006, 0.150), (0.062, 0.040, 0.075), 1, -12)]                     # (e due che sono rotolati giù)
    def f(p):
        d = np.full(len(p), 9.0); quale = np.zeros(len(p))
        for k, (c, m, che, gradi) in enumerate(voci):
            s = _ciottolo((p - V(*c)) @ giro(2, gradi).T, (0, 0, 0), m, 610 + k); quale = np.where(s < d, che, quale); d = np.minimum(d, s)
        d = d + 0.004 * (rumore(p, 21.0, 621) - 0.5); return np.maximum(d, -p[:, 1] - 0.09), {"gemma": (quale == 2).astype(float), "rupe": (quale == 1).astype(float), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.42, -0.14, -0.30), (0.42, 0.53, 0.32), 0.0052, 3000, luce=(0.010, 0.035, 0.10), largo=0.01, intera=60)


def pietra_passo():
    """Una pietra del sentiero: una lastra di fiume affondata nell'erba, con la conca di chi ci ha posato il piede."""
    def f(p):
        x, y, z = p.T; d = _ciottolo(p, (0, -0.030, 0), (0.44, 0.105, 0.33), 631, 9); d = -fondi(-d, -(y - 0.046 + 0.012 * x - 0.008 * z - 0.010 * (rumore(p, 3.5, 632) - 0.5)), 0.020)
        d = d + 0.016 * np.exp(-((x - 0.04) / 0.22) ** 2 - ((z + 0.02) / 0.15) ** 2) * (y > 0); d = _crepa(d, x, z, y, (-0.34, 0.02), (0.02, 0.22), 633, 0.007); d = consuma(d, p, 0.008, 6.0, 634, 0.0) + 0.0035 * (rumore(p, 24.0, 635) - 0.5)
        return np.maximum(d, -y - 0.10), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.52, -0.16, -0.42), (0.52, 0.10, 0.42), 0.0075, 1500, luce=(0.010, 0.035, 0.10), largo=0.01, intera=40)


# ------------------------------------------------------------------ le pietre runiche
def _monolito(p, alto, largo, spesso, cima, seme, colpi=9, stretta=0.26):
    """Una pietra sbozzata: davanti e dietro spianata, i fianchi e la cima lavorati a colpi, ognuno una conchiglia che si è staccata dallo spigolo."""
    x, y, z = p.T; t = np.clip(y / alto, -0.2, 1); caso = np.random.default_rng(seme); k = 1 - stretta * np.maximum(t, 0) ** 1.5
    storta = 0.035 * np.sin(y * 1.7 + seme); sx = largo * k + 0.045 * (rumore(np.stack([np.sign(x) * 3.3, y * 1.1, 0 * y], 1), 1.0, seme) - 0.5); sz = spesso * (1 - 0.7 * stretta * np.maximum(t, 0))
    d = np.maximum(np.abs(x - storta) - sx, np.abs(z) - sz) * 0.93; d = -fondi(-d, -((np.abs(x - storta) - sx + np.abs(z) - sz) * 0.70 + 0.030), 0.012)
    d = -fondi(-d, -((y - alto + cima[0] * x + cima[1] * z) * 0.84), 0.014); d = -fondi(-d, -((y - alto + 0.10 - 1.25 * cima[0] * (x + 0.12) + 0.5 * np.abs(z)) * 0.62), 0.014)
    for g in (-1, 1):
        for lato in (-1, 1):                                                 # i colpi, uno sotto l'altro lungo i quattro spigoli
            yy = -0.1 + caso.uniform(0, 0.3)
            while yy < alto + 0.1:
                r = caso.uniform(0.17, 0.42); fondo = r * caso.uniform(0.16, 0.30); tt = np.clip(yy / alto, 0, 1); w = largo * (1 - stretta * tt ** 1.5); s = spesso * (1 - 0.7 * stretta * tt)
                c = V(lato * (w + 0.80 * (r - fondo)), yy, g * (s + 0.42 * (r - fondo))); q = (p - c) * V(1.0, caso.uniform(0.65, 1.0), 1.0)
                m = np.linalg.norm(q, axis=1) - r; d = togli(d, m + 0.006 * np.cos(m * 70), 0.005); yy += r * caso.uniform(0.8, 1.5)
    fianco = liscio(0.55, 0.95, np.abs(x - storta) / sx)
    strati = rumore(np.stack([x * 1.3, (y + 0.22 * x) * 11.0, z * 1.3], 1), 1.0, seme + 4)
    return d + (0.006 + 0.026 * fianco) * (strati - 0.5) + 0.018 * (rumore(p, 2.4, seme + 5) - 0.5) + 0.007 * (rumore(p, 13.0, seme + 6) - 0.5)


def _rune(d, p, voci, mezzo=0.0205, fondo=0.036):
    """Incide i glifi: [(faccia +1 davanti / -1 dietro, x, y, quale, misura)]. Rende la pietra, dove c'è luce, e l'alone attorno."""
    x, y, z = p.T; davanti = np.full(len(p), 9.0); dietro = np.full(len(p), 9.0)
    for lato, cx, cy, quale, mis in voci:
        m = (np.abs(x - cx) < mis * 0.9 + 0.1) & (np.abs(y - cy) < mis * 0.9 + 0.1) & (z * lato > 0)
        if m.any():
            g = _glifo((x[m] - cx) * lato, y[m] - cy, quale, mis)
            if lato > 0:
                davanti[m] = np.minimum(davanti[m], g)
            else:
                dietro[m] = np.minimum(dietro[m], g)
    s = np.where(z > 0, davanti, dietro) + 0.008 * (rumore(p, 26.0, 9) - 0.5); alone = liscio(0.130, 0.0, s) * liscio(-0.12, -0.02, d)
    d, solco = _incidi(d, s, mezzo, fondo)
    return d, solco.astype(float), np.where(solco, 0.0, alone)


def _sassi_ai_piedi(d, p, voci):
    for c, m, s in voci:
        q = p - V(*c); caso = np.random.default_rng(s); v = np.linalg.norm(q, axis=1) < max(m) + 0.4
        if not v.any():
            continue
        q = q[v]; k = (np.linalg.norm(q / V(*m), axis=1) - 1) * min(m)
        for _ in range(9):
            n = _verso(caso.normal(size=3)); k = -fondi(-k, -(q @ n - np.linalg.norm(V(*m) * n) * caso.uniform(0.62, 0.86)), 0.014)
        d[v] = np.minimum(d[v], k + 0.012 * (rumore(p[v], 9.0, s) - 0.5))
    return d


def runica_alta():
    """La prima: un dito di pietra alto tre metri, i glifi in colonna davanti e dietro."""
    voci = [(1, 0.02 - 0.03 * (k % 2), 0.66 + 0.50 * k, (0, 1, 2, 5, 6)[k], 0.40 - 0.018 * k) for k in range(5)] + [(-1, 0.02 * (k % 2), 0.74 + 0.54 * k, (3, 7, 4, 1)[k], 0.42 - 0.018 * k) for k in range(4)]
    def f(p):
        d = _monolito(p, 3.05, 0.42, 0.25, (0.55, 0.10), 61); d, luce, alone = _rune(d, p, voci)
        d = _crepa(d, p[:, 0], p[:, 1], p[:, 2], (-0.40, 1.92), (0.12, 1.42), 63, 0.014, 0.09)
        d = _sassi_ai_piedi(d, p, [((0.52, 0.02, 0.22), (0.24, 0.17, 0.20), 64), ((-0.44, 0.0, 0.32), (0.20, 0.13, 0.17), 65), ((0.16, 0.0, 0.46), (0.13, 0.09, 0.12), 66), ((-0.34, 0.02, -0.40), (0.26, 0.18, 0.19), 67), ((0.66, 0.0, -0.14), (0.13, 0.09, 0.11), 68)])
        return np.maximum(d, -p[:, 1] - 0.40), {"gemma": luce, "rupe": alone, "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.95, -0.5, -0.9), (1.0, 3.5, 0.9), 0.0120, 12000, luce=(0.022, 0.07, 0.20), largo=0.03, intera=300, peso_colori=0.8)


def runica_forata():
    """La seconda: più bassa e larga, con un foro che la passa da parte a parte e i glifi in giro attorno."""
    cy = 1.60; voci = []
    for k in range(6):
        a = np.radians(90 + 60 * k + 30); voci.append((1, 0.475 * np.cos(a), cy + 0.475 * np.sin(a), (0, 4, 7, 2, 5, 1)[k], 0.27))
    voci += [(1, 0.0, 0.62, 6, 0.42), (-1, 0.0, 0.70, 5, 0.44), (-1, 0.50, 1.60, 2, 0.34), (-1, -0.50, 1.60, 1, 0.34)]
    def f(p):
        x, y, z = p.T; d = _monolito(p, 2.46, 0.78, 0.225, (-0.16, 0.05), 71, stretta=0.10); q = np.hypot(x, y - cy)
        d = -fondi(-d, -((np.hypot(x, (y - cy) * 0.96) - 0.84 - 1.4 * np.maximum(cy - y, 0)) * 0.7), 0.05)                       # le spalle tonde
        d = d - 0.018 * liscio(0.055, 0.020, np.abs(q - 0.255)); d = togli(d, q - 0.180 - 0.55 * np.abs(z) ** 1.6 + 0.020 * (rumore(p, 6.0, 72) - 0.5), 0.035)
        d, luce, alone = _rune(d, p, voci, 0.0180, 0.032)
        cerchio = np.where((z > 0) & (np.abs(((np.arctan2(y - cy, x) / (2 * np.pi)) % 1) - 0.30) > 0.045), np.abs(q - 0.298), 9.0); d2, l2 = _incidi(d, cerchio, 0.0155, 0.028); luce = np.maximum(luce, l2); d = d2
        alone = np.where(luce > 0, 0, np.maximum(alone, liscio(0.10, 0.0, cerchio) * liscio(-0.12, -0.02, d)))
        d = _crepa(d, x, y, z, (0.80, 1.12), (0.22, 1.36), 74, 0.014, 0.09)
        d = _sassi_ai_piedi(d, p, [((0.86, 0.02, 0.20), (0.26, 0.17, 0.20), 75), ((-0.74, 0.0, 0.30), (0.22, 0.14, 0.17), 76), ((0.26, 0.0, 0.42), (0.15, 0.10, 0.13), 77), ((-0.42, 0.02, -0.38), (0.26, 0.17, 0.19), 78)])
        return np.maximum(d, -y - 0.40), {"gemma": luce, "rupe": alone, "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-1.25, -0.5, -0.9), (1.30, 2.85, 0.9), 0.0120, 13000, luce=(0.022, 0.07, 0.20), largo=0.03, intera=300, peso_colori=0.8)


def _spezzata(p):
    """La terza pietra, prima che si rompesse: (distanza, luce dei glifi, alone, taglio); la fila dei glifi continua dal moncone alla cima."""
    voci = [(1, 0.0, 0.60, 7, 0.42), (1, 0.02, 1.14, 4, 0.42), (1, 0.0, 1.70, 0, 0.40), (1, 0.01, 2.22, 2, 0.38), (1, 0.0, 2.70, 1, 0.34), (-1, 0.0, 0.74, 2, 0.44), (-1, 0.0, 1.30, 6, 0.42)]
    return (*_rune(_monolito(p, 3.15, 0.45, 0.24, (-0.50, -0.12), 81), p, voci), (p[:, 1] - 1.92 - 0.50 * p[:, 0] - 0.16 * (rumore(p, 3.4, 82) - 0.5) - 0.05 * (rumore(p, 12.0, 83) - 0.5)) * 0.85)


def runica_rotta():
    """Il moncone della terza."""
    def f(p):
        d, luce, alone, tg = _spezzata(p); luce, alone = [np.where(tg > d - 0.02, 0.0, q) for q in (luce, alone)]
        d = _sassi_ai_piedi(np.maximum(d, tg), p, [((-0.54, 0.0, 0.22), (0.22, 0.14, 0.18), 86), ((-0.18, 0.0, 0.42), (0.13, 0.09, 0.11), 87), ((-0.34, 0.02, -0.38), (0.26, 0.17, 0.19), 88), ((0.32, 0.0, -0.40), (0.16, 0.11, 0.14), 89)])
        return np.maximum(d, -p[:, 1] - 0.40), {"gemma": luce, "rupe": alone, "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-1.0, -0.5, -0.9), (0.95, 2.6, 0.9), 0.0120, 9000, luce=(0.022, 0.07, 0.20), largo=0.03, intera=300, peso_colori=0.8)


def runica_cima():
    """La sua cima, caduta di schiena lì accanto. Una forma a sé: sui pendii si posa sul terreno che ha sotto (attaccata al moncone restava per aria)."""
    u = _verso((0.88, 0.07, 0.47)); n = V(-0.10, 0.90, 0.42); n = _verso(n - u * (n @ u)); assi = np.stack([np.cross(u, n), u, n], 1)
    def f(p):
        d, luce, alone, tg = _spezzata((p - V(0, 0.17, 0)) @ assi + V(0, 2.50, 0)); luce, alone = [np.where(-tg > d - 0.02, 0.0, q) for q in (luce, alone)]
        d = _sassi_ai_piedi(np.maximum(d, -tg), p, [((-0.62, 0.02, 0.30), (0.18, 0.13, 0.15), 85)])
        return np.maximum(d, -p[:, 1] - 0.30), {"gemma": luce, "rupe": alone, "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-1.05, -0.4, -0.95), (1.15, 0.85, 1.05), 0.0110, 5500, luce=(0.022, 0.07, 0.20), largo=0.03, intera=200, peso_colori=0.8)


# ------------------------------------------------------------------ le spade dei giganti
def _anelli(p, punti, R=0.056, r=0.0205, h=0.046, seme=0, aperti=()):
    """Una catena vera lungo una curva: ogni anello è un ovale di ferro grosso, girato di un quarto rispetto a quello prima. `aperti`: anelli spezzati."""
    asse = Tubo(punti, [r] * len(punti), 5, 0.0); passo = 2 * h + 2 * R - 2.1 * r; n = int(asse.s[-1] / passo); d = np.full(len(p), 9.0); caso = np.random.default_rng(seme)
    for i in range(n):
        c, v, _ = asse.punto((i + 0.5) / n); j = int(np.clip(np.searchsorted(asse.s, (i + 0.5) / n * asse.s[-1]) - 1, 0, len(asse.t) - 1)); g = (i % 2) * np.pi / 2 + caso.uniform(-0.25, 0.25)
        lato = np.cos(g) * asse.x[j] + np.sin(g) * asse.y[j]; lato = lato - v * (lato @ v); lato /= np.linalg.norm(lato); fuori = np.cross(v, lato); w = p - c; m = np.linalg.norm(w, axis=1) < h + R + r + 0.14
        if not m.any():
            continue
        w = w[m]; u, s, o = w @ v, w @ lato, w @ fuori; q = np.hypot(np.hypot(np.maximum(np.abs(u) - h, 0), s) - R, o) - r
        if i in aperti:
            q = np.maximum(q, 0.035 - np.hypot(u - h * 0.3, s - R))
        d[m] = np.minimum(d[m], q)
    return d


def _filo(w, y, x, tacche, seme):
    """La mezza larghezza di una lama consumata: le tacche dei colpi parati [(lato, y, quanto entra, quanto è alta)], e l'orlo mangiato."""
    s = np.sign(x); k = np.stack([s * 3.7, y * 1.0, y * 0], 1); w = w - 0.020 * liscio(0.58, 0.80, rumore(k, 5.0, seme)) - 0.008 * rumore(k, 17.0, seme + 1)
    for lato, yy, fondo, alta in tacche:
        w = w - np.where(s == lato, fondo * np.clip(1 - np.abs(y - yy - 0.25 * (np.abs(x) - 0.25)) / alta, 0, 1) ** 0.8, 0)
    return w


def _spadone(p, tacche, seme, cima=4.40):
    """La lama dritta a due fili, piantata: la gola in mezzo, il piatto scritto vicino alla guardia. La punta sta sotto terra."""
    x, y, z = p.T; w = _filo(0.300 + 0.045 * np.clip(y / cima, 0, 1) + 0.030 * liscio(cima - 0.62, cima - 0.50, y), y, x, tacche, seme); ax = np.abs(x)
    spesso = 0.004 + 0.054 * np.clip((w - ax) / 0.135, 0, 1) ** 0.85; gola = liscio(cima - 1.00, cima - 1.22, y)
    spesso = spesso - 0.026 * np.clip(1 - (x / 0.066) ** 2, 0, 1) * gola + 0.007 * np.exp(-((ax - 0.080) / 0.012) ** 2) * gola
    d = np.maximum((np.abs(z) - spesso) * 0.86, (ax - w) * 0.9); d = np.maximum(d, y - cima - 0.05)
    s = np.where(np.abs(z) > 0.01, _righe(x * np.sign(z), y - cima + 0.42, 0.30, 0.31, seme + 4, (np.abs(x) < 0.15) & (y > cima - 0.88) & (y < cima - 0.265)), 9.0); d, _ = _incidi(d, s, 0.0150, 0.016)
    return d + 0.007 * (rumore(p, 7.0, seme + 2) - 0.5) + 0.004 * (rumore(p, 21.0, seme + 3) - 0.5)


def _elsa_grande(p, y0):
    """Guardia a corna di nube, impugnatura fasciata di cuoio, pomo ad anello: il cerchio spezzato dei regni, coi capi a pomello. Rende (ferro, cuoio)."""
    q = p - V(0, y0, 0); g = specchia(q); x, y, z = q.T
    corno, grosso = curva([(0.06, 0.07, 0), (0.34, 0.03, 0), (0.60, 0.09, 0), (0.75, 0.25, 0), (0.70, 0.42, 0), (0.56, 0.42, 0), (0.55, 0.31, 0)], [0.115, 0.098, 0.082, 0.066, 0.052, 0.041, 0.033], 4)
    ferro = catena(g, corno, grosso, 0.0, (1.0, 1.0, 1.25))
    ferro = ferro - 0.010 * np.cos(np.clip(np.abs(x), 0.16, 0.56) * 78.0) * liscio(0.16, 0.22, np.abs(x)) * liscio(0.62, 0.52, np.abs(x)) * (y < 0.2)
    ferro = fondi(ferro, scatola(q, (0, 0.07, 0), (0.155, 0.150, 0.115), 0.035), 0.03); e, punto = _emblema(x * np.sign(z), y - 0.07, 0.085)
    ferro, _ = _incidi(ferro, np.where(np.abs(z) > 0.06, np.minimum(e, punto - 0.010), 9.0), 0.0150, 0.020)
    for yy, r in ((0.235, 0.112), (1.215, 0.106)):                             # le due ghiere
        ferro = np.minimum(ferro, np.hypot(np.maximum(np.hypot(x, z * 1.15) - r + 0.035, 0), y - yy) - 0.038)
    a = np.arctan2(y - 1.475, x); q2 = np.hypot(x, y - 1.475); gira = np.hypot(q2 - 0.185, z) - (0.046 + 0.006 * np.cos(a * 14)); apri = np.abs((a - 1.15 + np.pi) % (2 * np.pi) - np.pi) * q2 - 0.075
    ferro = np.minimum(ferro, np.maximum(gira, -apri)); ferro = np.minimum(ferro, np.min([np.linalg.norm(q - V(0.185 * np.cos(b), 1.475 + 0.185 * np.sin(b), 0), axis=1) for b in (1.15 - 0.47, 1.15 + 0.47)], axis=0) - 0.062); ferro = np.minimum(ferro, capsula(q, V(0, 1.20, 0), V(0, 1.32, 0), 0.070, 0.055))
    eli = np.cos(2 * np.pi * (y / 0.082 + np.arctan2(z, x) / (2 * np.pi))); eli2 = np.cos(2 * np.pi * (y / 0.082 - np.arctan2(z, x) / (2 * np.pi)))
    cuoio = np.maximum(np.hypot(x, z * 1.18) - 0.084 - 0.0085 * np.maximum(eli, eli2) - 0.010 * np.cos((y - 0.72) * 3.2), np.abs(y - 0.72) - 0.50)
    return ferro, cuoio


def _ruggine(p, cima, gola=0.066):
    """Quanto è arrugginito il ferro di una spada grande (0-0,5, va nell'alfa): sotto la guardia dove ristagna l'acqua, nella gola, vicino a terra."""
    x, y, _ = p.T; return 0.5 * np.clip(0.85 * liscio(cima - 1.1, cima - 0.05, y) * liscio(cima + 0.6, cima + 0.2, y) + 0.45 * np.exp(-(x / gola) ** 2) + 0.75 * liscio(0.75, 0.05, y) + 0.25 * liscio(cima + 0.9, cima + 1.3, y), 0, 1)


def _terra_smossa(p, voci):
    """Le zolle e i sassi che la lama ha alzato entrando."""
    return _sassi_ai_piedi(np.full(len(p), 9.0), p, voci)


def spada_intera():
    """Piantata fino a un terzo e legata con una catena che gira attorno alla lama e finisce sotto terra: qualcuno non voleva che la si riprendesse."""
    tacche = [(1, 0.82, 0.090, 0.10), (1, 2.62, 0.070, 0.07), (-1, 1.36, 0.110, 0.13), (-1, 3.10, 0.060, 0.06), (1, 3.48, 0.050, 0.05), (-1, 0.42, 0.06, 0.07), (-1, 2.36, 0.045, 0.05), (1, 1.72, 0.055, 0.05)]
    giri_ = [(-0.30, 2.42, 0.11), (0.02, 2.34, 0.14), (0.34, 2.26, 0.10), (0.41, 2.20, 0.0), (0.33, 2.13, -0.10), (0.0, 2.05, -0.14), (-0.33, 1.97, -0.10), (-0.41, 1.90, 0.0), (-0.33, 1.83, 0.10), (0.0, 1.75, 0.14), (0.34, 1.66, 0.12), (0.45, 1.50, 0.10),
             (0.52, 1.10, 0.13), (0.60, 0.62, 0.20), (0.74, 0.22, 0.32), (0.98, 0.05, 0.48), (1.26, 0.03, 0.56), (1.50, -0.08, 0.50)]
    def f(p):
        lama = _spadone(p, tacche, 101); ferro, cuoio = _elsa_grande(p, 4.45); cat = _anelli(p, giri_, seme=4)
        terra = _terra_smossa(p, [((0.30, 0.0, 0.26), (0.22, 0.13, 0.17), 105), ((-0.34, 0.0, 0.22), (0.24, 0.15, 0.18), 106), ((0.04, 0.0, -0.30), (0.30, 0.14, 0.18), 107), ((-0.08, 0.0, 0.36), (0.15, 0.09, 0.12), 108), ((0.46, 0.0, -0.14), (0.16, 0.10, 0.14), 109)])
        d = np.minimum(np.minimum(np.minimum(lama, ferro), cat), np.minimum(cuoio, terra)); altri = np.minimum(np.minimum(lama, ferro), cat)
        return np.maximum(d, -p[:, 1] - 0.35), {"gemma": np.where((cuoio < altri) & (cuoio < terra), 1.0, 0.0), "rupe": np.where((terra < altri) & (terra < cuoio), 1.0, _ruggine(p, 4.45)), "resta": np.ones(len(p))}
    POSATOI["spada_intera"] = [[-0.02, 6.13, 0.0]]
    return scolpisci_fine(f, (-1.05, -0.45, -0.75), (1.75, 6.35, 0.95), 0.0125, 14000, luce=(0.025, 0.08, 0.22), largo=0.03, intera=200, peso_colori=0.5)


def _moncone_e_punta():
    return [(1, 0.70, 0.100, 0.11), (-1, 1.18, 0.080, 0.09), (-1, 0.36, 0.060, 0.06), (1, 1.86, 0.085, 0.08), (-1, 2.05, 0.050, 0.05), (1, 3.30, 0.075, 0.08), (-1, 3.62, 0.060, 0.06)]


def _rottura_lama(p, y0, seme):
    """Dove si è spezzata (positiva sopra): di traverso, a gradini, col taglio che cambia fra le due facce."""
    x, y, z = p.T; return (y - y0 - 0.55 * x - 0.16 * np.abs(((x * 5.2 + 0.3) % 1) - 0.5) - 0.10 * (rumore(p, 6.0, seme) - 0.5) - 0.05 * np.sign(z) * liscio(0, 0.03, np.abs(z))) * 0.80


def spada_moncone():
    """Quel che è rimasto piantato di un'altra: spezzata di netto a tre metri, una crepa che scende, la catena strappata."""
    tacche = _moncone_e_punta()
    cat_ = [(-0.36, 1.62, 0.08), (0.0, 1.55, 0.14), (0.35, 1.47, 0.10), (0.41, 1.42, 0.0), (0.33, 1.36, -0.10), (0.0, 1.28, -0.14), (-0.33, 1.20, -0.11), (-0.44, 1.05, -0.04), (-0.48, 0.60, 0.02), (-0.55, 0.20, 0.10), (-0.76, 0.05, 0.22), (-1.02, 0.03, 0.26)]
    def f(p):
        lama = np.maximum(_spadone(p, tacche, 111), _rottura_lama(p, 2.62, 112)); lama = _crepa(lama, p[:, 0], p[:, 1], p[:, 2], (0.14, 2.75), (-0.10, 1.90), 113, 0.016, 0.2); cat = _anelli(p, cat_, seme=5, aperti=(int(16),))
        terra = _terra_smossa(p, [((0.32, 0.0, 0.24), (0.24, 0.15, 0.18), 115), ((-0.32, 0.0, 0.26), (0.20, 0.12, 0.16), 116), ((0.10, 0.0, -0.30), (0.28, 0.14, 0.18), 117), ((0.52, 0.0, 0.02), (0.15, 0.09, 0.12), 118), ((-0.50, 0.0, -0.20), (0.17, 0.11, 0.14), 119)])
        d = np.minimum(np.minimum(lama, cat), terra); return np.maximum(d, -p[:, 1] - 0.35), {"gemma": np.zeros(len(p)), "rupe": np.where(terra < np.minimum(lama, cat), 1.0, _ruggine(p, 4.45)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-1.35, -0.45, -0.75), (1.0, 3.25, 0.75), 0.0125, 9000, luce=(0.025, 0.08, 0.22), largo=0.03, intera=200, peso_colori=0.5)


def spada_elsa():
    """L'altra metà della spada spezzata, caduta: l'elsa e un metro e mezzo di lama, coricata su una delle corna della guardia. Il pomo guarda verso +z."""
    tacche = _moncone_e_punta(); u = _verso((0.10, 0.055, 1.0)); n = _verso(np.cross(u, _verso(np.cross(V(0.42, 1.0, 0.0), u)))); assi = np.stack([np.cross(u, n), u, n], 1)
    def f(p):
        w = (p - V(0, 0.20, 0.55)) @ assi + V(0, 4.55, 0); lama = np.maximum(_spadone(w, tacche, 111), -_rottura_lama(w, 2.62, 112)); ferro, cuoio = _elsa_grande(w, 4.45); d = np.minimum(np.minimum(lama, ferro), cuoio)
        terra = _terra_smossa(p, [((-0.58, 0.0, 0.62), (0.22, 0.12, 0.18), 125), ((0.28, 0.0, 0.42), (0.18, 0.10, 0.14), 126), ((0.36, 0.0, -1.10), (0.20, 0.11, 0.16), 127)])
        return np.maximum(np.minimum(d, terra), -p[:, 1] - 0.22), {"gemma": np.where((cuoio < np.minimum(lama, ferro)) & (cuoio < terra), 1.0, 0.0), "rupe": np.where(terra < d, 1.0, _ruggine(w, 4.45)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-1.0, -0.32, -1.75), (1.0, 1.30, 2.55), 0.0125, 9000, luce=(0.025, 0.08, 0.22), largo=0.03, intera=200, peso_colori=0.5)


def sciabola():
    """Una sciabola larga, a un filo solo, coi cerchi di ferro infilati nel dorso: col vento suonavano. Uno è caduto, uno è rimasto aperto."""
    fori = [(0.62 + 0.62 * k) for k in range(5)]; cima = 4.05
    centro = lambda y: 0.34 * np.sin(np.pi * np.clip((y + 0.6) / 5.0, 0, 1)) - 0.20
    tacche = [(1, 0.95, 0.120, 0.13), (1, 1.62, 0.060, 0.06), (1, 2.35, 0.095, 0.10), (1, 3.02, 0.055, 0.06), (1, 0.40, 0.070, 0.06), (1, 1.98, 0.040, 0.04)]
    def f(p):
        x, y, z = p.T; u = x - centro(y); t = np.clip(y / cima, 0, 1); w = _filo(0.42 - 0.17 * t ** 0.8, y, u, tacche, 131); dorso = -(0.235 - 0.055 * t + 0.022 * np.abs(((y / 0.62) % 1) - 0.5))
        spesso = 0.005 + 0.058 * np.clip((w - u) / 0.34, 0, 1) ** 0.8; spesso = spesso - 0.020 * np.clip(1 - ((u + 0.055) / 0.050) ** 2, 0, 1) * liscio(cima - 0.25, cima - 0.5, y) * liscio(0.0, 0.3, y)
        lama = np.maximum(np.maximum((np.abs(z) - spesso) * 0.86, u - w), np.maximum(dorso - u, y - cima - 0.05)); anelli_ = np.full(len(p), 9.0)
        for k, yy in enumerate(fori):
            cx = centro(np.array([yy]))[0] - 0.235 + 0.055 * yy / cima + 0.060; lama = togli(lama, np.hypot(x - cx, y - yy) - 0.046, 0.006)
            if k == 1:
                continue
            # il cerchio passa nel foro (lì corre lungo z) e gira attorno al dorso: pende in fuori e in giù, un po' voltato
            giu = _verso((-0.80, -0.60, 0)); g = np.radians((38, 0, -34, 42, -40)[k]); via = np.cos(g) * V(0, 0, 1) + np.sin(g) * np.cross(giu, V(0, 0, 1)); q = p - V(cx, yy, 0) - 0.128 * giu
            s1, s2 = q @ giu, q @ via; a = np.hypot(np.hypot(s1, s2) - 0.128, q @ np.cross(giu, via)) - 0.0235
            anelli_ = np.minimum(anelli_, a if k != 3 else np.maximum(a, 0.060 - np.hypot(s1 - 0.10, s2 - 0.075)))
        q = p - V(centro(np.array([cima]))[0] + 0.02, cima, 0); disco = fondi(np.maximum(np.hypot(q[:, 0], q[:, 2] * 1.15) - 0.285 - 0.014 * np.cos(8 * np.arctan2(q[:, 2], q[:, 0])), np.abs(q[:, 1] - 0.08 - 0.45 * np.hypot(q[:, 0], q[:, 2]) ** 2) - 0.042), scatola(q, (0, 0.02, 0), (0.17, 0.10, 0.085), 0.03), 0.03)
        a, b = V(0, 0.10, 0), V(-0.16, 1.18, 0); s = np.clip((q @ (b - a)) / ((b - a) @ (b - a)), 0, 1); piega = q - V(0.05, 0, 0) * np.sin(np.pi * s)[:, None]; asse = _verso(b - a); h = (piega - a) @ asse; v = piega - a - h[:, None] * asse; r = np.hypot(v @ V(asse[1], -asse[0], 0), v[:, 2] * 1.15); g = np.arctan2(v[:, 2], v @ V(asse[1], -asse[0], 0))
        cuoio = np.maximum(r - 0.080 - 0.009 * np.maximum(np.cos(2 * np.pi * (h / 0.085 + g / (2 * np.pi))), np.cos(2 * np.pi * (h / 0.085 - g / (2 * np.pi)))), np.maximum(-h, h - 1.06))
        c = b + asse * 0.17; w2 = q - c; pomo = np.hypot(np.hypot(w2[:, 0], w2[:, 1]) - 0.135, w2[:, 2]) - 0.043; pomo = np.minimum(pomo, np.hypot(np.maximum(r - 0.075, 0), h - 1.06) - 0.036); pomo = np.minimum(pomo, np.hypot(np.maximum(r - 0.075, 0), h - 0.04) - 0.036)
        ferro = np.minimum(np.minimum(lama, disco), np.minimum(pomo, anelli_)) + 0.006 * (rumore(p, 7.0, 133) - 0.5) + 0.004 * (rumore(p, 21.0, 134) - 0.5)
        w3 = (p - V(-0.72, 0.030, 0.30)) @ giro(0, 82) @ giro(2, 20); ferro = np.minimum(ferro, np.hypot(np.hypot(w3[:, 0], w3[:, 1]) - 0.128, w3[:, 2]) - 0.0235)
        terra = _terra_smossa(p, [((0.42, 0.0, 0.22), (0.24, 0.15, 0.18), 135), ((-0.34, 0.0, 0.22), (0.20, 0.13, 0.17), 136), ((0.06, 0.0, -0.30), (0.30, 0.14, 0.18), 137), ((0.14, 0.0, 0.36), (0.14, 0.09, 0.12), 138), ((0.66, 0.0, -0.10), (0.16, 0.10, 0.13), 139)])
        d = np.minimum(np.minimum(ferro, cuoio), terra); return np.maximum(d, -y - 0.35), {"gemma": np.where((cuoio < ferro) & (cuoio < terra), 1.0, 0.0), "rupe": np.where((terra < ferro) & (terra < cuoio), 1.0, _ruggine(p - V(1, 0, 0) * (centro(y) - 0.055)[:, None], cima)), "resta": np.ones(len(p))}
    POSATOI["sciabola"] = [[round(float(centro(np.array([cima]))[0]) + 0.02 - 0.185, 3), 5.62, 0.0]]
    return scolpisci_fine(f, (-1.05, -0.45, -0.75), (1.05, 5.80, 0.75), 0.0125, 12000, luce=(0.025, 0.08, 0.22), largo=0.03, intera=200, peso_colori=0.5)


# ------------------------------------------------------------------ le Nove Lame dell'Altopiano
# Una lama di pietra per ogni capitano, piantata di punta attorno alla piazza; ad altezza d'occhi, la sua faccia di coccio. Cinque se le è prese il Generale Senza Volto: restano l'impronta nella
# malta (al rovescio: chi le gira attorno si sente seguito con lo sguardo) e le grappe di bronzo strappate. Le quattro rimaste non provano niente: a lui servono quelle che sentono qualcosa.
CIMA_LAMA, VISO_Y, FUORI_LAMA = 6.30, 2.55, 0.262            # dove comincia la guardia, il mezzo della faccia, dove sta la faccia davanti della pietra
TACCHE_LAMA = [(1, 1.10, 0.14, 0.20), (-1, 1.75, 0.10, 0.13), (1, 3.55, 0.16, 0.22), (-1, 4.30, 0.12, 0.16), (-1, 0.55, 0.09, 0.12), (1, 5.25, 0.08, 0.12), (-1, 5.70, 0.07, 0.10)]


def _ovale(p):
    """Quanto si è lontani dal mezzo della faccia, in raggi del suo ovale (1 = l'orlo)."""
    return np.hypot(p[:, 0] / 0.385, (p[:, 1] - VISO_Y) / 0.530)


def _lama_di_pietra(p, seme, segni=(0, 3, 6)):
    x, y, z = p.T; t = np.clip(y / CIMA_LAMA, -0.2, 1); w = _filo(0.70 + 0.07 * t, y, x, TACCHE_LAMA, seme); ax = np.abs(x)
    spesso = 0.060 + 0.202 * np.clip((w - ax) / 0.27, 0, 1) ** 0.75; spesso = spesso - 0.055 * np.clip(1 - (x / 0.135) ** 2, 0, 1) ** 0.6 * liscio(3.75, 4.05, y)
    d = np.maximum(np.maximum((np.abs(z) - spesso) * 0.84, ax - w), y - CIMA_LAMA); s = np.full(len(p), 9.0)
    for k, q in enumerate(segni):                                            # il nome del capitano, in colonna sotto la faccia (e consumato)
        s = np.minimum(s, _glifo(x, y - 1.60 + 0.40 * k, q, 0.32))
    vivo = liscio(0.30, 0.55, rumore(p, 2.2, seme + 5)); d, _ = _incidi(d, np.where(z > 0, s, 9.0) + 0.006 * (rumore(p, 22.0, 9) - 0.5), 0.018, 0.034 * (0.35 + 0.65 * vivo))
    d = d + 0.024 * (rumore(p, 1.9, seme + 6) - 0.5) + 0.010 * (rumore(p, 7.0, seme + 7) - 0.5); return d


def _guardia_lama(p):
    """La guardia a due riccioli di nuvola, il disco dei tre regni, l'impugnatura a fune, l'anello aperto in cima."""
    x, y, z = p.T; q = specchia(p); y0 = CIMA_LAMA; d = _smussata(p, (0, y0 + 0.10, 0), (0.86, 0.13, 0.335), 0.05); d = fondi(d, _smussata(p, (0, y0 - 0.12, 0), (0.80, 0.07, 0.300), 0.03), 0.02)
    corno = catena(q * V(1, 1, 0.92), *curva([(0.0, y0 + 0.30, 0), (0.60, y0 + 0.26, 0), (1.10, y0 + 0.38, 0), (1.42, y0 + 0.74, 0), (1.33, y0 + 1.12, 0), (1.04, y0 + 1.16, 0), (0.96, y0 + 0.93, 0)], [0.27, 0.250, 0.215, 0.175, 0.140, 0.105, 0.070]), 0.02)
    corno = corno + 0.014 * np.cos(np.clip(np.abs(z) / 0.055, 0, 9) * np.pi) * liscio(0.42, 0.62, np.abs(x)) * liscio(0.24, 0.19, np.abs(z)); d = fondi(d, corno, 0.05)          # le coste che corrono lungo il ricciolo
    disco = np.maximum(np.hypot(x, y - y0 - 0.34) - 0.43, np.abs(z) - 0.355); d = fondi(d, disco, 0.025); an, pu = _emblema(np.where(z > 0, x, -x), y - y0 - 0.34, 0.255)
    d = togli(d, np.maximum(np.minimum(an - 0.034, pu - 0.050), 0.325 - np.abs(z)), 0.012)
    a = np.arctan2(z * 1.05, x); r = np.hypot(x, z * 1.05); fune = np.maximum(np.cos(2 * np.pi * (y / 0.235 + a / np.pi)), -0.75)
    d = fondi(d, np.maximum(r - 0.205 - 0.022 * fune + 0.020 * np.cos((y - y0 - 1.45) * 2.6), np.abs(y - y0 - 1.42) - 0.80), 0.02)
    for yy, rr in ((y0 + 0.80, 0.265), (y0 + 2.18, 0.250)):
        d = np.minimum(d, np.hypot(np.maximum(r - rr + 0.07, 0), y - yy) - 0.078)
    c = y - y0 - 2.62; g = np.arctan2(c, x); an = np.hypot(np.hypot(x, c) - 0.300, z) - 0.092 - 0.012 * np.cos(9 * g); an = np.maximum(an, 0.10 - np.abs((g - 1.05 + np.pi) % (2 * np.pi) - np.pi) * 0.30); d = fondi(d, an, 0.03)
    return d + 0.018 * (rumore(p, 2.6, 41) - 0.5) + 0.008 * (rumore(p, 9.0, 42) - 0.5)


def _cornice_viso(p, d):
    """L'orlo in rilievo attorno al posto della faccia."""
    e = _ovale(p); return fondi(d, np.hypot((e - 1.17) * 0.42, p[:, 2] - FUORI_LAMA + 0.01) - 0.052, 0.018)


def _grappe(p, strappate):
    """Le sei grappe di bronzo che tenevano la faccia: chiuse sul coccio, o aperte a forza."""
    d = np.full(len(p), 9.0)
    for k in range(6):
        g = np.radians(30 + 60 * k); v = V(np.cos(g), np.sin(g), 0); P = V(0.385 * 1.17 * np.cos(g), VISO_Y + 0.530 * 1.17 * np.sin(g), FUORI_LAMA)
        if strappate and k in (1, 4):                                         # di due resta solo il moncone
            d = np.minimum(d, capsula(p, P - V(0, 0, 0.05), P + V(0, 0, 0.062), 0.034, 0.028)); continue
        fine = ([P + V(0, 0, 0.09) + v * 0.02, P + V(0, 0, 0.17) + v * 0.13, P + V(0.02, 0, 0.17) + v * 0.24] if strappate else [P + V(0, 0, 0.085) - v * 0.02, P + V(0, 0, 0.105) - v * 0.09, P + V(0, 0, 0.115) - v * 0.155])
        d = np.minimum(d, catena(p, [P - V(0, 0, 0.05)] + fine, [0.036, 0.036, 0.032, 0.020], 0.01)); d = np.minimum(d, np.maximum(np.linalg.norm((p - P) * V(1, 1, 1.7), axis=1) - 0.072, FUORI_LAMA - 0.03 - p[:, 2]))
    return d


def _nicchia(p):
    """Il vuoto ovale dove stava la faccia."""
    e = _ovale(p); return np.maximum((e - 1.03) * 0.40, FUORI_LAMA - 0.235 - p[:, 2])


def _impronta(umore):
    """La malta rimasta nella nicchia, con dentro la faccia al rovescio: ognuna è una di quelle che il Generale porta sulla schiena (stesse forme: capo_generale.py), e ne resta solo la pelle
    che si vede da davanti."""
    from capo_generale import _faccia
    def f(p):
        s, kz = 0.985, 0.60; w = np.stack([p[:, 0] / s, (p[:, 1] - VISO_Y) / s, (FUORI_LAMA + 0.012 - p[:, 2]) / (s * kz) - 0.045], 1); e = _ovale(p)
        v = _faccia(w, umore)[0] * s * kz + 0.006 * (rumore(p, 16.0, 51) - 0.5) + 0.010 * liscio(0.62, 0.80, rumore(p, 5.0, 52)); blocco = np.maximum((e - 1.075) * 0.40, np.maximum(p[:, 2] - FUORI_LAMA + 0.022, FUORI_LAMA - 0.30 - p[:, 2]))
        d = togli(blocco, np.maximum(v, FUORI_LAMA - 0.220 - p[:, 2]), 0.012)                                                      # il naso si ferma prima del fondo della nicchia
        d = _crepa(d, p[:, 0], p[:, 1], p[:, 2], (0.30, VISO_Y + 0.40), (-0.10, VISO_Y + 0.02), 53, 0.008, 0.05)
        return d, {"gemma": np.zeros(len(p)), "rupe": np.ones(len(p)), "resta": np.ones(len(p))}
    p, n, c, t = scolpisci_fine(f, (-0.47, VISO_Y - 0.62, -0.08), (0.47, VISO_Y + 0.62, 0.32), 0.0085, 6400, luce=(0.03, 0.09, 0.20), peso_colori=0.35)[:4]
    t = t[(_ovale(p) < 1.056)[t].any(1) & (p[:, 2] > FUORI_LAMA - 0.283)[t].all(1)]; tenuti = np.unique(t); dove = np.zeros(len(p), int); dove[tenuti] = np.arange(len(tenuti))
    return p[tenuti], n[tenuti], c[tenuti], dove[t]


def _viso(p, seme):
    """La faccia di coccio di un capitano che non prova niente: gli occhi chiusi, la bocca dritta."""
    d = np.full(len(p), 9.0); m = (np.abs(p[:, 0]) < 0.62) & (np.abs(p[:, 1] - VISO_Y) < 0.80) & (p[:, 2] > 0.0)
    if m.any():
        q = p[m]; s, kz = 4.10, 0.86; w = np.stack([q[:, 0] / s, (q[:, 1] - VISO_Y) / s + 0.003, (q[:, 2] - FUORI_LAMA) / (s * kz) + 0.048], 1); v = _volto(w, Pezzi())
        v.piu(ellissoide(specchia(w), (0.0335, 0.0075, 0.0735), (0.0215, 0.0125, 0.0175)), 0.003)                                     # le palpebre calate
        c = catena(specchia(w), *curva([(0.0070, 0.0250, 0.0985), (0.024, 0.0362, 0.1005), (0.046, 0.0408, 0.0915), (0.070, 0.0285, 0.0705)], [0.0086, 0.0104, 0.0092, 0.0040]), 0.003)
        v.piu(np.maximum(c, (0.0265 + 0.30 * np.abs(w[:, 0]) - w[:, 1]) * 0.90), 0.007)                                               # le sopracciglia: due colpi di sgorbia, lisce sopra e col filo sotto
        e = (_ovale(q) - 1.0) * 0.40; f = np.maximum(v.d * s * kz, e); lastra = np.maximum(e, np.abs(q[:, 2] - FUORI_LAMA + 0.02) - 0.085); f = fondi(f, lastra, 0.03)
        f = _crepa(f, q[:, 0], q[:, 1], q[:, 2], (-0.36, VISO_Y + 0.17), (-0.02, VISO_Y + 0.40), seme, 0.009, 0.05); d[m] = f + 0.005 * (rumore(q, 14.0, seme) - 0.5)
    return d


def _rottura_pietra(p, y0=4.72):
    """Dove la lama si è spezzata: di sbieco, a gradoni. Positiva sopra."""
    x, y, z = p.T; return (y - y0 - 0.62 * x - 0.24 * np.abs(((x * 2.3 + 0.35) % 1) - 0.5) - 0.20 * (rumore(p, 2.4, 61) - 0.5) - 0.09 * (rumore(p, 7.0, 62) - 0.5)) * 0.78


PIEDE_LAMA = [((0.72, 0.02, 0.46), (0.36, 0.20, 0.28), 71), ((-0.66, 0.0, 0.52), (0.40, 0.17, 0.30), 72), ((0.10, 0.0, -0.58), (0.44, 0.19, 0.27), 73), ((-0.80, 0.0, -0.30), (0.30, 0.16, 0.34), 74), ((0.96, 0.0, -0.22), (0.27, 0.14, 0.24), 75), ((0.12, 0.0, 0.66), (0.24, 0.11, 0.20), 76)]


def _nona(p, viso, rotta, seme):
    d = _cornice_viso(p, _lama_di_pietra(p, seme))
    if not rotta:
        d = np.minimum(d, _guardia_lama(p))
    else:
        d = np.maximum(d, _rottura_pietra(p)); d = _crepa(d, p[:, 0], p[:, 1], p[:, 2], (-0.42, 4.30), (-0.16, 3.35), 63, 0.022, 0.12)
    d = _crepa(d, p[:, 0], p[:, 1], p[:, 2], (0.62, 3.98), (0.10, 3.40), seme + 8, 0.016, 0.10)
    if viso:
        co = np.full(len(p), 9.0)                                             # la faccia è una forma a parte (`viso_capitano`): la si guarda da due passi e vuole triangoli più piccoli
    else:
        d = togli(d, _nicchia(p), 0.010); co = np.full(len(p), 9.0)
    gr = _grappe(p, not viso); terra = _sassi_ai_piedi(np.full(len(p), 9.0), p, PIEDE_LAMA); pieno = np.minimum(np.minimum(d, terra), np.minimum(co, gr))
    return np.maximum(pieno, -p[:, 1] - 0.45), {"gemma": (gr <= pieno + 1e-9).astype(float), "rupe": (co <= pieno + 1e-9).astype(float), "resta": np.ones(len(p))}


def _fai_lama(viso, rotta, seme, triangoli):
    return scolpisci_fine(lambda p: _nona(p, viso, rotta, seme), (-1.70, -0.55, -0.98), (1.70, 5.75 if rotta else 9.45, 1.08), 0.0135, triangoli, luce=(0.03, 0.11, 0.32), largo=0.03, intera=300, peso_colori=0.9)


def lama_vuota():
    """Una delle cinque: la faccia non c'è più, è rimasta la sua impronta."""
    POSATOI["lama_vuota"] = [[1.36, 7.60, 0.0], [-1.36, 7.60, 0.0]]; return _fai_lama(False, False, 201, 12000)


def lama_volto():
    """Una delle quattro che lui non ha voluto: le grappe sono ancora chiuse sulla faccia di coccio (`viso_capitano`, che va messa allo stesso posto)."""
    FIAMME["lama_volto"] = [[0.0, 0.35, 1.25]]; POSATOI["lama_volto"] = [[1.36, 7.60, 0.0], [-1.36, 7.60, 0.0]]; return _fai_lama(True, False, 221, 12000)


def viso_capitano():
    """La faccia di coccio dei quattro rimasti: sta nelle coordinate della sua lama, col dietro affondato nella pietra."""
    def f(p):
        return _viso(p, 230), {"gemma": np.zeros(len(p)), "rupe": np.ones(len(p)), "resta": np.ones(len(p))}
    p, n, c, t = scolpisci_fine(f, (-0.47, VISO_Y - 0.62, 0.10), (0.47, VISO_Y + 0.62, 0.62), 0.0080, 7600, luce=(0.02, 0.06, 0.16), peso_colori=0.3)[:4]
    t = t[(p[:, 2] > FUORI_LAMA - 0.085)[t].all(1)]; tenuti = np.unique(t); dove = np.zeros(len(p), int); dove[tenuti] = np.arange(len(tenuti)); return p[tenuti], n[tenuti], c[tenuti], dove[t]          # il dietro non si vede


def lama_rotta():
    """Spezzata a metà: anche a questa ha preso la faccia."""
    POSATOI["lama_rotta"] = [[0.50, 5.20, 0.0]]; return _fai_lama(False, True, 241, 8500)


def impronta_urlo():
    return _impronta("urlo")


def impronta_riso():
    return _impronta("riso")


def impronta_ira():
    return _impronta("ira")


def impronta_pianto():
    return _impronta("pianto")


def impronta_sonno():
    return _impronta("sonno")


def _spada_soldato(p, h, seme):
    """Una spada vera, piantata: un metro scarso fuori da terra. `h`: dove sta la guardia (se la lama è spezzata, la guardia non c'è)."""
    x, y, z = p.T; w = 0.031 - 0.006 * liscio(0.35, 0.80, rumore(np.stack([np.sign(x) * 3.7, y, y * 0], 1), 14.0, seme)); d = np.maximum(np.maximum((np.abs(z) - 0.0085 * np.clip((w - np.abs(x)) / 0.016, 0.12, 1)) * 0.8, np.abs(x) - w), y - h)
    q = specchia(p); g = catena(q, [V(0, h + 0.012, 0), V(0.075, h + 0.010, 0), V(0.115, h + 0.034, 0), V(0.108, h + 0.060, 0)], [0.019, 0.016, 0.013, 0.010], 0.01); m = np.maximum(np.hypot(x, z) - 0.0175 - 0.0025 * np.cos((y - h) * 210), np.abs(y - h - 0.105) - 0.092)
    pomo = np.linalg.norm((p - V(0, h + 0.212, 0)) * V(1, 1, 1.25), axis=1) - 0.027; e = np.minimum(np.minimum(g, m), pomo); return np.minimum(d, e), (m <= np.minimum(d, np.minimum(g, pomo)) + 1e-9).astype(float)


def spada_soldato():
    """Le spade della compagnia: i soldati le hanno piantate ai piedi del loro capitano."""
    def f(p):
        d, legno = _spada_soldato(p, 0.80, 261); return np.maximum(d, -p[:, 1] - 0.14), {"gemma": legno, "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.16, -0.18, -0.06), (0.16, 1.07, 0.06), 0.0052, 900, luce=(0.012, 0.03, 0.08), intera=60, peso_colori=0.2)


def spada_soldato_rotta():
    """Di questa è rimasta la metà che sta sotto terra."""
    def f(p):
        d, _ = _spada_soldato(p, 1.2, 263); x, y, z = p.T; taglio = y - 0.47 - 1.5 * x - 0.022 * np.abs(((x * 60) % 2) - 1); return np.maximum(np.maximum(d, taglio * 0.55), -y - 0.14), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.06, -0.18, -0.03), (0.06, 0.62, 0.03), 0.0046, 260, luce=(0.012, 0.03, 0.08), intera=60, peso_colori=0.2)


def lama_caduta():
    """L'altra metà di quella spezzata: la guardia, l'impugnatura e un pezzo di lama, distesa col pomo verso +z e affondata di un palmo."""
    u = _verso((0.05, 0.030, 1.0)); n = _verso(np.cross(u, _verso(np.cross(V(0.16, 1.0, 0.0), u)))); assi = np.stack([np.cross(u, n), u, n], 1)
    def f(p):
        w = (p - V(0, 0.16, 0)) @ assi + V(0, 6.70, 0); d = np.minimum(np.maximum(_lama_di_pietra(w, 241), -_rottura_pietra(w)), _guardia_lama(w)); t = _sassi_ai_piedi(np.full(len(p), 9.0), p, [((-0.92, 0.0, -1.55), (0.34, 0.17, 0.26), 81), ((0.84, 0.0, -1.80), (0.26, 0.13, 0.22), 82), ((0.62, 0.0, 1.9), (0.24, 0.12, 0.20), 83)])
        return np.maximum(np.minimum(d, t), -p[:, 1] - 0.34), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-1.75, -0.44, -2.75), (1.75, 1.10, 2.75), 0.0160, 8000, luce=(0.03, 0.11, 0.32), largo=0.03, intera=300, peso_colori=0.45)


# ------------------------------------------------------------------ le rovine: colonne, arco, conci
def _spacco(p, q, v, seme, mosso=0.16):
    """Dove la pietra si è spezzata: un piano storto, a conchiglie larghe e scaglie piccole. Positivo dalla parte che manca."""
    v = _verso(v); s = (p - V(*q)) @ v
    return (s - mosso * (rumore(p, 2.6, seme) - 0.5) - 0.36 * mosso * (rumore(p, 8.0, seme + 1) - 0.5) - 0.13 * mosso * (rumore(p, 23.0, seme + 2) - 0.5)) * 0.86


def _sbrecco(d, p, voci, seme=0, asse=(0.0, 0.0), su=0.30):
    """Gli angoli saltati della pietra squadrata: a ogni colpo manca una scaglia a facce piane, aperta verso l'esterno (con una sfera venivano morsi di gelato, con un
    poliedro qualunque restavano labbra a sbalzo). [(centro, raggio)]; l'esterno è il verso che va dall'asse del pezzo (x, z) al colpo, `su` quanto guarda in alto."""
    for k, (c, r) in enumerate(voci):
        r = 1.4 * r; q = p - V(*c); m = np.linalg.norm(q, axis=1) < 2.6 * r
        if not m.any():
            continue
        q = q[m]; caso = np.random.default_rng(seme * 31 + k); n = V(c[0] - asse[0], 0, c[2] - asse[1]); n = _verso(_verso(n + 1e-9) + V(0, su * caso.uniform(0.6, 1.4), 0)); a = _verso(np.cross(n, V(0.31, 0.9, 0.17))); b = np.cross(n, a)
        h = q @ n; s = -h - r * caso.uniform(0.30, 0.48); g0 = caso.uniform(0, 6.28)
        for i in range(5):
            g = g0 + 2 * np.pi * (i + caso.uniform(-0.25, 0.25)) / 5; be = np.radians(caso.uniform(28, 62)); s = np.maximum(s, ((q @ a) * np.cos(g) + (q @ b) * np.sin(g)) * np.cos(be) - h * np.sin(be) - r * caso.uniform(0.40, 0.72))
        d[m] = togli(d[m], s + 0.16 * r * (rumore(p[m], 1.8 / r, seme + k) - 0.5) + 0.06 * r * (rumore(p[m], 6.0 / r, seme + k + 9) - 0.5), 0.004)
    return d


def _fusto(p, alta, giunti, seme, r0=0.335, r1=0.285, mosse=(), canne=16):
    """Il fusto scanalato, a rocchi: le canne si fermano prima dei due capi e quasi spariscono dove la pietra è consumata; coi secoli i rocchi si sono spostati l'uno
    sull'altro. `mosse`: [(quale rocchio, dx, dz, gradi)]. Va da y = 0 ad `alta` (i capi li taglia chi lo usa)."""
    y = p[:, 1]; caso = np.random.default_rng(seme); n = len(giunti) + 1; j = np.searchsorted(np.array(giunti), y) if len(giunti) else np.zeros(len(p), np.int64)
    via = caso.uniform(-0.010, 0.010, (n, 2)); gira = caso.uniform(-0.05, 0.05, n)
    for k, dx, dz, g in mosse:
        via[k] += (dx, dz); gira[k] += np.radians(g)
    x = p[:, 0] - via[j, 0]; z = p[:, 2] - via[j, 1]; a = np.arctan2(x, z) + gira[j]; q = np.hypot(x, z); t = np.clip(y / alta, 0, 1); r = r0 + (r1 - r0) * t + 0.012 * np.sin(np.pi * t)
    vivo = liscio(0.34, 0.56, rumore(p, 1.25, seme + 3)); canna = 0.033 * np.abs(np.sin(canne / 2 * a)) ** 0.8 * liscio(0.04, 0.12, np.minimum(y, alta - y)) * (0.30 + 0.70 * vivo)
    d = (q - r + canna) * 0.86 - 0.004 + 0.012 * (rumore(p, 4.6, seme + 4) - 0.5) + 0.005 * (rumore(p, 19.0, seme + 5) - 0.5)
    for g in giunti:                                                        # il giunto è una fessura coi labbri sbrecciati
        sbrecci = 0.009 + 0.050 * np.clip(rumore(np.stack([np.cos(a) * 2.4, y * 0 + g, np.sin(a) * 2.4], 1), 1.0, seme + 6) - 0.52, 0, 1); d = np.maximum(d, -np.maximum((np.abs(y - g) - sbrecci) * 0.9, r - 0.055 - q))
    return d


def _base_colonna(p, seme):
    """Il plinto con gli angoli mangiati e il giro di petali rovesciati su cui posa il fusto (che comincia a y = 0,40)."""
    x, y, z = p.T; a = np.arctan2(x, z); q = np.hypot(x, z)
    pl = scatola(p, (0, -0.03, 0), (0.47, 0.24, 0.47), 0.022); caso = np.random.default_rng(seme); colpi = [((lx * 0.48, 0.20, lz * 0.48), caso.uniform(0.07, 0.19)) for lx in (-1, 1) for lz in (-1, 1)] + [((caso.uniform(-0.3, 0.3), 0.215, 0.49), 0.075), ((0.49, 0.21, caso.uniform(-0.3, 0.3)), 0.090)]
    pl = _sbrecco(pl, p, colpi, seme); u = np.abs(((a * 12 / (2 * np.pi)) % 1) - 0.5) * 2                                          # 0 in mezzo al petalo, 1 fra un petalo e l'altro
    s = np.clip((0.372 - y) / 0.168, 0, 1.3); pet = np.maximum((q - 0.340 - 0.112 * s ** 0.85 - 0.026 * np.sqrt(np.clip(1 - u * u, 0, 1)) - 0.007 * np.exp(-(u / 0.13) ** 2)) * 0.72, np.maximum(0.372 - 0.168 * (1 - 0.42 * u ** 2.4) - y, y - 0.384))
    sotto = np.maximum(q - 0.335 - 0.075 * s, np.maximum(0.15 - y, y - 0.384)); tondo = np.hypot(np.maximum(q - 0.318, 0), y - 0.388) - 0.030
    return np.minimum(np.minimum(pl, np.minimum(pet, sotto)), tondo) + 0.008 * (rumore(p, 5.0, seme + 7) - 0.5) + 0.004 * (rumore(p, 21.0, seme + 8) - 0.5)


def _capitello(p, seme):
    """Il capitello a loto: il collarino, la campana piena che si allarga, otto petali larghi scolpiti in rilievo e altri otto che spuntano dietro, con le punte che si piegano
    in fuori sotto la tavoletta. I petali sono spessori della campana, mai lamine staccate: con le punte libere sembrava carta stropicciata. L'origine è in cima al fusto."""
    x, y, z = p.T; a = np.arctan2(x, z); q = np.hypot(x, z); t = np.clip(y / 0.43, 0, 1); campana = 0.262 + 0.030 * liscio(0.0, 0.35, t) + 0.062 * t ** 2.2; sopra = np.zeros(len(p))
    for fase, y0, y1, largo, alto, punta in ((0.5, 0.02, 0.402, 0.98, 0.020, 0.034), (0.0, -0.02, 0.292, 1.02, 0.046, 0.052)):          # prima quelli dietro
        b = (((a / (np.pi / 4)) + fase + 0.5) % 1 - 0.5) * np.pi / 4; k = np.clip((y - y0) / (y1 - y0), 0, 1); mezzo = np.pi / 8 * largo * (1 - k ** 2.4) ** 0.72
        orlo = (mezzo - np.abs(b)) * campana; orlo = np.where(y > y1, -(y - y1) - 0.004, orlo); dentro = liscio(0.0, 0.020, orlo); gonfio = 1 - (b / np.maximum(mezzo, 0.02)) ** 2
        petalo = alto * (0.62 + 0.38 * np.clip(gonfio, 0, 1)) + punta * k ** 3 + 0.009 * np.exp(-((b * campana) / 0.013) ** 2) - 0.007 * np.exp(-((orlo - 0.020) / 0.010) ** 2); petalo = petalo * liscio(0.02, 0.10, y)          # (nascono dal collarino)
        sopra = np.where(dentro > 0, np.maximum(sopra * (1 - dentro) + petalo * dentro, sopra * (1 - dentro)), sopra)
    d = np.maximum((q - campana - sopra) * 0.62, np.maximum(-y - 0.03, y - 0.448)); d = _sbrecco(d, p, [((0.30, 0.30, 0.30), 0.12), ((0.02, 0.30, -0.42), 0.10), ((-0.41, 0.29, 0.02), 0.07)], seme + 3)
    d = np.minimum(d, np.hypot(np.maximum(q - 0.283, 0), y - 0.012) - 0.038)
    d = np.minimum(d, scatola(p, (0, 0.436, 0), (0.332, 0.022, 0.332), 0.010))
    tav = _sbrecco(scatola(p, (0, 0.496, 0), (0.385, 0.052, 0.385), 0.014), p, [((0.39, 0.52, 0.39), 0.15), ((-0.39, 0.50, 0.38), 0.07), ((-0.38, 0.53, -0.39), 0.10)], seme)
    return np.minimum(d, tav) + 0.007 * (rumore(p, 6.0, seme + 1) - 0.5) + 0.004 * (rumore(p, 23.0, seme + 2) - 0.5)


def _solo_pietra(d, p, sotto=0.26):
    return np.maximum(d, -p[:, 1] - sotto), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}


def colonna_alta():
    """L'unica rimasta in piedi: il fusto intero, il capitello a loto e sopra ancora un pezzo dell'architrave che reggeva."""
    def f(p):
        w = p - V(0, 0.40, 0); fu = np.maximum(_fusto(w, 2.56, (0.90, 1.74), 201, mosse=((1, 0.022, -0.012, 3),)), np.maximum(-w[:, 1], w[:, 1] - 2.56)); fu = _sbrecco(fu, w, [((0.30, 0.90, 0.12), 0.13), ((-0.24, 1.74, 0.20), 0.10), ((0.05, 1.30, 0.34), 0.09)], 202)
        fu = _crepa(fu, w[:, 0], w[:, 1], w[:, 2], (-0.05, 1.72), (0.14, 0.95), 203, 0.011, 0.05); d = np.minimum(np.minimum(_base_colonna(p, 204), fu), _capitello(p - V(0, 2.96, 0), 205))
        w = _a_posto(p, (0.06, 3.680, 0.0), (0, 4, 0)); arch = scatola(w, (0, 0, 0), (0.80, 0.175, 0.30), 0.018); arch = np.minimum(arch, scatola(w, (0, 0.135, 0), (0.80, 0.045, 0.345), 0.012)); arch = np.maximum(arch, _spacco(w, (0.50, 0, 0), (1, 0.45, 0.2), 206, 0.20))
        arch = np.maximum(arch, _spacco(w, (-0.62, 0, 0), (-1, 0.2, -0.3), 207, 0.14)); d = np.minimum(d, arch + 0.008 * (rumore(w, 5.0, 208) - 0.5)); return _solo_pietra(d, p)
    POSATOI["colonna_alta"] = [[-0.20, 3.86, 0.0]]
    return scolpisci_fine(f, (-0.80, -0.34, -0.60), (0.80, 3.95, 0.60), 0.0125, 14000, luce=(0.03, 0.09, 0.26), largo=0.03, intera=300)


def colonna_rotta():
    """Spezzata di traverso all'altezza di un uomo: il rocchio di sopra ha ruotato e si è spostato, e sta su da solo."""
    def f(p):
        w = p - V(0, 0.40, 0); fu = np.maximum(_fusto(w, 2.56, (0.64, 1.16), 211, mosse=((1, -0.020, 0.012, -4), (2, 0.058, 0.022, 11))), -w[:, 1]); fu = np.maximum(fu, _spacco(w, (0, 1.62, 0), (0.55, 1.0, -0.22), 212, 0.26))
        fu = _sbrecco(fu, w, [((-0.30, 0.64, 0.12), 0.12), ((0.20, 1.16, 0.30), 0.15), ((0.32, 0.30, -0.10), 0.11), ((-0.10, 1.16, -0.32), 0.10)], 213); fu = _crepa(fu, w[:, 0], w[:, 1], w[:, 2], (0.04, 1.62), (-0.12, 0.72), 214, 0.013, 0.05)
        return _solo_pietra(np.minimum(_base_colonna(p, 215), fu), p)
    return scolpisci_fine(f, (-0.60, -0.34, -0.60), (0.60, 2.45, 0.60), 0.0125, 9500, luce=(0.03, 0.09, 0.26), largo=0.03, intera=300)


def colonna_bassa():
    """Di questa resta il primo rocchio: in cima, in mezzo alla faccia piana, il foro quadro del perno che teneva quello di sopra."""
    def f(p):
        w = p - V(0, 0.40, 0); fu = np.maximum(_fusto(w, 2.56, (), 221), np.maximum(-w[:, 1], w[:, 1] - 0.62 - 0.010 * (rumore(w, 9.0, 222) - 0.5))); fu = _sbrecco(fu, w, [((0.28, 0.62, 0.20), 0.20), ((-0.33, 0.62, -0.05), 0.13), ((0.02, 0.63, -0.34), 0.11), ((-0.15, 0.62, 0.31), 0.08)], 223)
        fu = togli(fu, scatola(w, (0.01, 0.62, 0.0), (0.050, 0.075, 0.050), 0.006), 0.008); return _solo_pietra(np.minimum(_base_colonna(p, 225), fu), p)
    return scolpisci_fine(f, (-0.60, -0.34, -0.60), (0.60, 1.15, 0.60), 0.0120, 6500, luce=(0.03, 0.09, 0.26), largo=0.03, intera=300)


def fusto_caduto():
    """Una colonna caduta intera: i rocchi si sono staccati rotolando, e in fondo il capitello è finito a faccia in giù nell'erba."""
    def f(p):
        a = _a_posto(p, (-1.42, 0.235, 0.02), (7, 0, -88)); d1 = np.maximum(_fusto(a, 2.56, (), 231), np.maximum(-a[:, 1], a[:, 1] - 1.06)); d1 = _sbrecco(d1, a, [((0.20, 1.06, 0.26), 0.16), ((-0.30, 0.02, 0.15), 0.12), ((0.33, 0.45, -0.08), 0.10)], 232)
        d1 = togli(d1, scatola(a, (0.0, 0.0, 0.0), (0.045, 0.07, 0.045), 0.006), 0.006); b = _a_posto(p, (-0.24, 0.215, 0.05), (60, -11, -93)); d2 = np.maximum(_fusto(b, 2.56, (), 233, 0.318, 0.278), np.maximum(-b[:, 1], _spacco(b, (0, 0.80, 0), (0.25, 1, 0.3), 234, 0.18)))
        d2 = _sbrecco(d2, b, [((-0.26, 0.0, 0.20), 0.13), ((0.30, 0.30, 0.10), 0.09)], 235); c = _a_posto(p, (1.62, 0.36, 0.20), (22, 24, 118)); d3 = _capitello(c, 236); return _solo_pietra(np.minimum(np.minimum(d1, d2), d3), p, 0.20)
    return scolpisci_fine(f, (-1.55, -0.28, -0.75), (2.20, 0.95, 0.95), 0.0125, 12500, luce=(0.03, 0.09, 0.26), largo=0.03, intera=300)


def concio():
    """Un blocco squadrato caduto da un muro: gli spigoli mangiati, una modanatura su un lato, il foro della tenaglia che lo aveva alzato."""
    def f(p):
        w = _a_posto(p, (0, 0.10, 0), (5, 0, -7)); d = scatola(w, (0, 0, 0), (0.335, 0.225, 0.265), 0.020); d = np.minimum(d, scatola(w, (0, 0.165, 0.02), (0.350, 0.055, 0.290), 0.014)); d = togli(d, scatola(w, (0.05, 0.225, -0.05), (0.060, 0.060, 0.024), 0.006), 0.006)
        d = _sbrecco(d, w, [((0.35, 0.22, 0.29), 0.17), ((-0.35, 0.21, 0.28), 0.10), ((0.34, 0.20, -0.27), 0.12), ((-0.34, -0.05, 0.27), 0.09), ((-0.35, 0.22, -0.26), 0.13), ((0.0, 0.23, 0.30), 0.06)], 241)
        return _solo_pietra(d + 0.012 * (rumore(p, 5.0, 242) - 0.5) + 0.005 * (rumore(p, 21.0, 243) - 0.5), p, 0.16)
    return scolpisci_fine(f, (-0.50, -0.24, -0.42), (0.50, 0.44, 0.42), 0.0105, 2600, luce=(0.03, 0.08, 0.20), largo=0.02, intera=200)


def _pilastro_a_corsi(p, cx, corsi, mezzo, seme):
    """Un pilastro di blocchi: ogni corso è un po' più in fuori o in dentro di quello sotto, uno sì e uno no è fatto di due pezzi."""
    d = np.full(len(p), 9.0); caso = np.random.default_rng(seme)
    for k in range(len(corsi) - 1):
        a, b = corsi[k], corsi[k + 1]; o = caso.uniform(-0.011, 0.011, 2); m = mezzo + caso.uniform(-0.008, 0.008); vicino = (p[:, 1] > a - 0.2) & (p[:, 1] < b + 0.2)
        if not vicino.any():
            continue
        q = p[vicino] - V(cx + o[0], (a + b) / 2, o[1]); bl = scatola(q, (0, 0, 0), (m, (b - a) / 2 - 0.002, m + 0.015), 0.020)
        if k % 2:
            t = (0.10, -0.12, 0.06)[k % 3]; bl = np.maximum(bl, -np.maximum(np.abs(q[:, 0] - t) - 0.010, m - 0.045 - np.abs(q[:, 2])))
        d[vicino] = np.minimum(d[vicino], bl)
    return d


def arco():
    """Mezzo arco di tempio: il pilastro intero, i conci dell'anello fino alla chiave che sporge nel vuoto, il moncone dell'altro. La chiave porta un segno inciso sulle due
    facce: è quello che la tiene su, e di notte si vede."""
    cy = 2.62; ri, re = 1.205, 1.800; giunti = np.radians([163, 146, 129, 113.5]); lati = np.radians(8.8)
    def f(p):
        x, y, z = p.T; q = np.hypot(x, y - cy); g = np.arctan2(y - cy, x)
        corsi = [-0.30, 0.26, 0.72, 1.12, 1.58, 1.98, 2.44]; sx = _pilastro_a_corsi(p, -1.505, corsi, 0.335, 251); sx = np.minimum(sx, scatola(p, (-1.505, -0.02, 0), (0.455, 0.26, 0.475), 0.022)); sx = np.minimum(sx, scatola(p, (-1.505, 2.535, 0), (0.405, 0.085, 0.425), 0.018)); sx = np.minimum(sx, scatola(p, (-1.505, 2.435, 0), (0.368, 0.040, 0.388), 0.014))
        dx = np.minimum(_pilastro_a_corsi(p, 1.505, corsi, 0.335, 252), scatola(p, (1.505, -0.02, 0), (0.455, 0.26, 0.475), 0.022)); dx = np.maximum(dx, _spacco(p, (1.505, 1.50, 0), (0.55, 1.0, 0.25), 253, 0.26))
        # l'anello: due coordinate tonde (raggio e spessore), poi le fessure fra un concio e l'altro
        u = np.abs(q - (ri + re) / 2) - (re - ri) / 2 + 0.022; v = np.abs(z) - 0.335 + 0.022; an = np.hypot(np.maximum(u, 0), np.maximum(v, 0)) + np.minimum(np.maximum(u, v), 0) - 0.022; an = np.maximum(an, np.maximum(cy - 0.02 - y, 0.0 - 9.0))
        for k, gg in enumerate(giunti):
            an = np.maximum(an, -(np.abs((g - gg + np.pi) % (2 * np.pi) - np.pi) * q - (0.020 + 0.014 * rumore(p, 3.0, 260 + k)) * np.clip(1 + an / 0.055, 0, 1)) * 0.9)
        an = np.maximum(an, _spacco(p, (0.66, cy + 1.40, 0), (1.0, -0.42, 0.15), 254, 0.24)); an = np.where((x > 0.9) & (y < cy + 0.9), 9.0, an)
        fascia = np.hypot(np.maximum(np.abs(q - re + 0.05) - 0.030, 0), np.maximum(np.abs(z) - 0.365, 0)) - 0.014; fascia = np.maximum(np.maximum(fascia, cy + 0.05 - y), np.maximum(an - 0.05, x - 0.10)); an = np.minimum(an, fascia)
        # la chiave: più grossa, a cuneo
        cu = np.abs(x) - q * np.sin(lati); an = np.maximum(an, 0.010 - cu); d = np.minimum(np.minimum(sx, dx), an)
        d = _sbrecco(d, p, [((-1.85, 1.12, 0.36), 0.14), ((-1.16, 0.72, 0.36), 0.12), ((-1.85, 1.98, -0.35), 0.16), ((-1.92, 2.60, 0.43), 0.15), ((-1.06, 0.24, 0.48), 0.14), ((-1.17, 1.60, -0.35), 0.13), ((-1.70, 3.32, 0.35), 0.12)], 255, (-1.505, 0.0), 0.1)
        d = _sbrecco(d, p, [((1.05, 0.22, 0.48), 0.18), ((1.97, 0.25, -0.47), 0.13), ((1.17, 0.75, 0.36), 0.12)], 256, (1.505, 0.0)); d = _sbrecco(d, p, [((-0.98, 4.10, 0.35), 0.15), ((0.40, 4.36, -0.34), 0.14), ((-0.26, 4.57, 0.41), 0.11)], 257, (-0.20, 0.0), 0.8)
        d = _crepa(d, x, y, z, (-1.62, 2.42), (-1.36, 1.05), 256, 0.013, 0.05); d = d + 0.013 * (rumore(p, 4.2, 257) - 0.5) + 0.006 * (rumore(p, 17.0, 258) - 0.5)
        return np.maximum(d, -y - 0.28), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    def chiave(p):
        x, y, z = p.T; q = np.hypot(x, y - cy); cu = np.abs(x) - q * np.sin(lati); piatta = np.maximum(np.abs(q - 1.550) - 0.420, cu); d = np.maximum(np.maximum(piatta, np.abs(z) - 0.405), cy - y); d = -fondi(-d, -(piatta + np.abs(z) - 0.405 + 0.030) * 0.7, 0.012)
        d = _sbrecco(d, p, [((-0.26, 4.57, 0.41), 0.09), ((0.24, 3.90, 0.41), 0.07), ((0.29, 4.56, -0.41), 0.10)], 258, (0.0, 0.0), 0.8); d = d + 0.010 * (rumore(p, 4.2, 257) - 0.5) + 0.005 * (rumore(p, 17.0, 258) - 0.5)
        d, solco, alone = _rune(d, p, [(1, 0.0, cy + 1.575, 0, 0.46), (-1, 0.0, cy + 1.575, 3, 0.46)]); return d, {"gemma": solco, "rupe": alone, "resta": np.ones(len(p))}
    POSATOI["arco"] = [[-1.12, 4.045, 0.0], [0.02, 4.60, 0.0]]
    return unisci(scolpisci_fine(f, (-2.10, -0.36, -0.62), (2.10, 4.75, 0.62), 0.0138, 12000, luce=(0.03, 0.10, 0.30), largo=0.03, intera=300), scolpisci_fine(chiave, (-0.42, 3.60, -0.48), (0.42, 4.68, 0.48), 0.0095, 3600, luce=(0.02, 0.06, 0.20), largo=0.03, intera=200))


# ------------------------------------------------------------------ l'edera
def _foglia(q, n, giu, m, gira, alza):
    """Una foglia d'edera di otto triangoli, a cinque punte, piegata lungo la nervatura."""
    t = giu - n * (giu @ n); t /= max(np.linalg.norm(t), 1e-6); l = np.cross(n, t); c, s = np.cos(gira), np.sin(gira); t, l = c * t + s * l, c * l - s * t; t2 = np.cos(alza) * t + np.sin(alza) * n; n2 = np.cos(alza) * n - np.sin(alza) * t
    punti = ((0, 0, 0), (-0.42, 0.10, 0.02), (-0.56, 0.46, 0.0), (-0.27, 0.55, 0.05), (0, 1.0, -0.06), (0.27, 0.55, 0.05), (0.56, 0.46, 0.0), (0.42, 0.10, 0.02), (0, 0.42, 0.11)); P = np.array([q + m * (a * l + b * t2 + h * n2) for a, b, h in punti])
    F = np.array([(8, i, (i + 1) % 8) for i in range(8)]); fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    if (fn @ n2).mean() < 0:
        F = F[:, ::-1].copy()
    N = np.array([n2 * 0.9 + (a * l * 0.7 + (b - 0.4) * t2 * 0.3) for a, b, h in punti]); return P, N / np.linalg.norm(N, axis=1)[:, None], F


def _edera(base, piedi, seme, misura=0.082, fitta=0.047, alto=9.0, rosse=0.16, pendenti=(), dolce=0.12):
    """L'edera che sale su una forma già scolpita: ogni gambo parte da un piede e va in su restando attaccato alla pietra; attorno le foglie si coprono l'una con
    l'altra come tegole, la punta in giù. `piedi`: [(punto, quanto è lungo il gambo, quanto tira di lato)]; `fitta`: quanto si lasciano di spazio; `pendenti`:
    [(punto, quanto pende)] i tralci che penzolano nel vuoto. Colori: G = 0 il gambo, A = 0 le foglie già rosse."""
    caso = np.random.default_rng(seme); P, N, C, F = [], [], [], []; o = 0; su = V(0, 1, 0); prese = {}
    # la pietra è snellita (sulle facce piane di vertici ce n'è pochi): ci si appoggia su punti sparsi fitti, uno ogni due centimetri
    tri = base[3]; a, b, c = (base[0][tri[:, k]] for k in range(3)); area = np.linalg.norm(np.cross(b - a, c - a), axis=1) * 0.5; chi = np.repeat(np.arange(len(tri)), caso.poisson(area / 0.0004)); u = caso.random((len(chi), 2)); u = np.where(u.sum(1, keepdims=True) > 1, 1 - u, u); w = np.stack([1 - u.sum(1), u[:, 0], u[:, 1]], 1)
    bp = (base[0][tri[chi]] * w[:, :, None]).sum(1); bn = (base[1][tri[chi]] * w[:, :, None]).sum(1); bn /= np.maximum(np.linalg.norm(bn, axis=1), 1e-9)[:, None]
    # le normali della pietra sono nette, spigolo per spigolo: chi sale vuole curve dolci (sennò si ferma al primo canto), e le si media a caselle di `dolce` metri
    _, casella = np.unique(np.floor(bp / dolce).astype(np.int64), axis=0, return_inverse=True); casella = casella.ravel(); media = np.zeros((casella.max() + 1, 3)); np.add.at(media, casella, bn); bn = media[casella]; bn /= np.maximum(np.linalg.norm(bn, axis=1), 1e-9)[:, None]
    def presso(q):
        i = int(np.argmin(((bp - q) ** 2).sum(1))); return bp[i], bn[i]
    def metti(p, n, c, f):
        nonlocal o
        P.append(p); N.append(n); C.append(c); F.append(f + o); o += len(p)
    def libera(q):                                                          # una foglia sola per casella: tanti posti tentati, si riempie senza ammucchiarsi
        k = tuple(np.floor(q / fitta).astype(int))
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                for c in (-1, 0, 1):
                    if any(((q - x) ** 2).sum() < fitta * fitta for x in prese.get((k[0] + a, k[1] + b, k[2] + c), ())):
                        return False
        prese.setdefault(k, []).append(q); return True
    def foglia(q, n, giu, s, alza, vecchia):
        a, b, d = _foglia(q, n, giu, s, caso.uniform(-0.45, 0.45), alza); b = b * 0.6 + n * 0.4
        c = np.tile([caso.uniform(0.55, 1.0), 1.0, caso.uniform(0, 0.55), 0.0 if caso.random() < rosse * vecchia else 1.0], (len(a), 1)); c[0, 0] *= 0.6; metti(a, b / np.linalg.norm(b, axis=1)[:, None], c, d)
    gambi = []; coda = [(*x, True) for x in piedi]
    while coda:
        piede, lungo, tira, figlia = coda.pop(0); q, n = presso(V(*piede)); punti, versi = [q + n * 0.006], [n]; fatti = 0.0; lato = tira
        while fatti < lungo and q[1] < alto:
            lato = np.clip(lato + caso.uniform(-0.55, 0.55), tira - 0.9, tira + 0.9); t = su - n * n[1]; t = t / max(np.linalg.norm(t), 0.2); q2, n2 = presso(q + 0.10 * _verso(t + np.cross(n, su) * lato * 0.6 + 1e-6))
            if np.linalg.norm(q2 - q) < 0.02 or (len(punti) > 1 and (q2 - q) @ (punti[-1] - punti[-2]) < 0):          # sotto uno sporto non c'è più dove salire
                break
            fatti += np.linalg.norm(q2 - q); q, n = q2, n2; punti.append(q + n * 0.008); versi.append(n)
            if figlia and caso.random() < 0.24:                             # una diramazione, che prende da un lato
                coda.append((tuple(q), lungo * caso.uniform(0.22, 0.45), tira + caso.choice([-1.7, 1.7]), False))
        if len(punti) > 2:
            gambi.append((punti, versi, 0.0130 if figlia else 0.0080))
    for punti, versi, r in gambi:
        m = len(punti); a, b, c, d, _ = Tubo(punti, list(np.linspace(r, r * 0.35, m)), 1, 0.0).pelle(4, 0.7, True, 0.1, seme); c = c.copy(); c[:, 1] = 0.0; metti(a, b, c, d)
        for i in range(1, m):
            w = 0.125 * (1.0 - 0.6 * i / m) * (1.0 if r > 0.01 else 0.7); fuori = np.cross(versi[i], su)
            for _ in range(24):
                g = caso.normal() * w; q, n = presso(punti[i] + fuori * g + su * caso.uniform(-0.06, 0.06))
                if (caso.random() < 0.18 and i < 0.3 * m) or not libera(q):
                    continue
                foglia(q + n * caso.uniform(0.012, 0.034), _verso(n + caso.normal(size=3) * 0.16 + su * 0.10), -su + fuori * 2.2 * g + n * 0.12, caso.uniform(0.72, 1.25) * misura * (1.0 - 0.35 * i / m), caso.uniform(0.12, 0.55), 0.4 + 1.6 * i / m)
    for q, lungo in pendenti:
        q, n = presso(V(*q)); m = max(4, int(lungo / 0.075)); v = caso.uniform(-0.5, 0.5, 2); punti = [q + n * 0.01 + V(0.05 * v[0] * np.sin(k * 0.7) + 0.03 * v[1] * k / m, -lungo * k / m, 0.05 * v[1] * np.sin(k * 0.9 + 1) + 0.02 * n[2]) for k in range(m + 1)]
        a, b, c, d, _ = Tubo(punti, list(np.linspace(0.0085, 0.0035, m + 1)), 1, 0.0).pelle(3, 0.7, True, 0.1, seme); c = c.copy(); c[:, 1] = 0.0; metti(a, b, c, d)
        for k in range(1, m + 1):
            for _ in range(3):                                              # un po' guardano da una parte e un po' dall'altra: da tutte e due se ne vede metà
                g = caso.uniform(0, 2 * np.pi); f = V(np.sin(g), 0.25, np.cos(g)); foglia(punti[k] + f * 0.012 + su * caso.uniform(0, 0.05), _verso(f), -su + f * 0.35, caso.uniform(0.70, 1.15) * misura * (1.05 - 0.45 * k / m), caso.uniform(0.0, 0.4), 0.6 + 1.6 * k / m)
    return np.concatenate(P), np.concatenate(N), np.clip(np.concatenate(C), 0, 1), np.concatenate(F)


def arco_edera():
    """L'edera dell'arco: sale dal pilastro intero e sul dorso dei conci, pende dall'intradosso e dalla frattura; un ciuffo anche sul moncone."""
    return _edera(_gia_fatta("arco"), [((-1.60, 0.05, 0.42), 3.4, -0.15), ((-1.84, 0.05, 0.10), 4.4, 0.10), ((-1.30, 0.05, 0.40), 2.0, 0.25), ((-1.70, 0.05, -0.40), 3.0, 0.10), ((1.62, 0.05, 0.40), 1.5, 0.0), ((1.85, 0.05, -0.12), 1.4, 0.1)], 271, 0.110, 0.056,
                  pendenti=[((-1.12, 3.02, 0.20), 0.62), ((-1.00, 3.24, -0.12), 0.95), ((-0.80, 3.48, 0.26), 0.55), ((-0.62, 3.62, -0.02), 1.15), ((-0.45, 3.70, 0.22), 0.42), ((0.58, 3.72, 0.10), 0.70), ((0.64, 3.80, -0.20), 0.45), ((-1.85, 2.45, 0.38), 0.50)])


def colonna_edera():
    """L'edera della colonna spezzata: tre gambi che si riuniscono in cima e ricadono."""
    return _edera(_gia_fatta("colonna_rotta"), [((0.30, 0.42, 0.20), 2.0, 0.5), ((-0.05, 0.42, 0.33), 1.6, 0.8), ((0.20, 0.42, -0.28), 1.8, -0.4)], 281, 0.098, 0.050, pendenti=[((0.33, 1.60, 0.02), 0.40), ((0.20, 1.72, 0.27), 0.55), ((-0.30, 1.86, 0.10), 0.35)])


def _gia_fatta(nome):
    """Una forma che serve da appoggio a un'altra (l'edera sale sulla pietra): da quelle appena scolpite, dal file, oppure la si scolpisce."""
    if nome not in FATTE:
        prima = leggi_glb(USCITA) if os.path.exists(USCITA) else {}
        FATTE[nome] = prima[nome] if nome in prima else FORME[nome]()
    return _finita(FATTE[nome])


def _finita(forma):
    """La forma come esce dal file (numeri a 32 bit, saldata): l'edera sorteggia i suoi punti sull'area dei triangoli, e per un'ultima cifra diversa cresceva un'altra edera a
    seconda che la pietra fosse appena scolpita o riletta."""
    return salda(tuple(np.asarray(x, np.float32).astype(float) if np.asarray(x).dtype.kind == "f" else x for x in forma))


FATTE = {}


# ------------------------------------------------------------------ il legno lavorato: ceppo, ascia, palo, lanterna, lancia, scudo
def _tagliata(p, d, taglio, nudo):
    """Toglie quel che sta dalla parte positiva di `taglio`; la faccia nuova è legno nudo."""
    nudo = np.where(taglio > d - 0.004, 1.0, nudo); return np.maximum(d, taglio), nudo


def ceppo():
    """Quel che resta di un albero abbattuto: il taglio a due altezze con le schegge in mezzo, gli anelli, una fessura che si apre, i funghi a mensola su un fianco."""
    A = Albero(67); tr = A.ramo([(0.0, -0.32, 0.0), (0.0, 0.10, 0.01), (0.015, 0.42, 0.0), (0.02, 0.95, 0.0)], [0.47, 0.41, 0.375, 0.36], k=0.10, avvita=0.25, solchi=9.0); _radici(A, (0.0, 0.0), 6, 0.41, 0.72, 0.25)
    funghi = [(118, 0.30, 0.125), (140, 0.215, 0.090), (96, 0.175, 0.080), (128, 0.120, 0.060)]
    def f(p):
        x, y, z = p.T; d = A.legno(p); nudo = np.zeros(len(p)); q = np.hypot(x - 0.03, z + 0.02)
        anelli_ = 0.0045 * np.cos(2 * np.pi * (q + 0.012 * (rumore(p, 5.0, 301) - 0.5)) / 0.046); alto = np.where(z > -0.09, 0.470 + 0.06 * x, 0.545 + 0.05 * x)
        d, nudo = _tagliata(p, d, (y - alto + anelli_) * 0.95, nudo)
        # la cerniera: la lama di fibre strappate dove il tronco si è piegato cadendo
        scheg = np.maximum(np.maximum(np.abs(z + 0.090 + 0.10 * (y - 0.5)) - 0.020 + 0.05 * np.clip(y - 0.55, 0, 1), y - 0.555 - 0.30 * np.clip(rumore(V(1, 0, 0) * (x * 11.0)[:, None], 1.0, 302) - 0.30, 0, 1) - 0.10 * rumore(V(1, 0, 0) * (x * 31.0)[:, None], 1.0, 303)), np.maximum(q - 0.335, 0.40 - y)); nudo = np.where(scheg < d, 1.0, nudo); d = np.minimum(d, scheg)
        for g, l, w in ((35, 0.40, 0.020), (205, 0.30, 0.014), (290, 0.26, 0.011)):              # le fessure del secco: a raggiera, larghe fuori e chiuse in mezzo
            u = V(np.sin(np.radians(g)), 0, np.cos(np.radians(g))); s = (p - V(0.03, 0, -0.02)) @ u; o = np.abs((p - V(0.03, 0, -0.02)) @ np.cross(u, V(0, 1, 0)) + 0.012 * np.sin(s * 25)); d = np.maximum(d, -np.maximum(np.maximum(o - w * np.clip(s / l, 0, 1), -s), 0.20 + 0.5 * (l - s) - y))
        fu = np.full(len(p), 9.0)
        for g, yy, r in funghi:
            u = V(np.sin(np.radians(g)), 0, np.cos(np.radians(g))); w = p - V(0, yy, 0) - u * (0.385 + 0.05 * (0.4 - yy)); m = (np.linalg.norm(w * V(1, 1.9, 1) - V(0, 0.35 * r, 0), axis=1) - r); m = np.maximum(m, -(np.linalg.norm(w * V(1, 1.2, 1) + V(0, 1.05 * r, 0), axis=1) - 1.02 * r)); fu = np.minimum(fu, m * 0.6 + 0.003 * np.cos(np.linalg.norm(w, axis=1) * 190))
        terzo = np.where(fu < d, 1.0, 0.0); d = np.minimum(d, fu); return np.maximum(d, -y - 0.30), {"gemma": nudo * (1 - terzo), "rupe": terzo, "resta": np.ones(len(p))}
    return stendi(scolpisci_fine(f, (-1.35, -0.38, -1.35), (1.35, 0.95, 1.35), 0.0125, 9000, luce=(0.03, 0.09, 0.24), largo=0.03, intera=300), A.grossi)


def ascia():
    """Un'ascia da boscaiolo rimasta piantata: l'origine è dove il filo morde il legno. Il manico è legno (il materiale principale), la testa ferro (G = 0), la presa cuoio."""
    G = giro(2, 38); manico = Tubo([(0.0, 0.118, 0), (0.20, 0.108, 0), (0.44, 0.122, 0), (0.62, 0.110, 0), (0.70, 0.088, 0)], [0.0165, 0.0170, 0.0165, 0.0185, 0.0225], 4)
    def f(p):
        w = p @ G; x, y, z = w.T; t = np.clip((y + 0.02) / 0.175, 0, 1); largo = 0.092 - 0.105 * t + 0.070 * t ** 2; sp = 0.0035 + 0.0200 * t ** 0.8
        testa = np.maximum(np.maximum(np.abs(x + 0.006 - 0.02 * t) - largo, np.abs(z) - sp), np.maximum(-0.045 - y + 1.6 * x * x, y - 0.158)) * 0.9; testa = np.minimum(testa, scatola(w, (0.0, 0.118, 0), (0.040, 0.036, 0.030), 0.008)); testa = np.maximum(testa, 0.030 - np.hypot(x + 0.115, y + 0.020))
        man, s, a, r = manico.misura(w); man = np.minimum(man, capsula(w, V(-0.052, 0.118, 0), V(0, 0.118, 0), 0.0165, 0.0165)); cuoio = np.maximum(man - 0.0050 - 0.0020 * np.cos(2 * np.pi * s / 0.024 + a), np.abs(s - 0.565) - 0.070)
        d = np.minimum(np.minimum(testa, man), cuoio); return d, {"gemma": np.where(np.minimum(testa, cuoio) < man, 1.0, 0.0), "rupe": np.where((cuoio < man) & (cuoio < testa), 1.0, np.where(testa < man, 0.30, 0.0)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.22, -0.10, -0.05), (0.70, 0.66, 0.05), 0.0055, 2600, luce=(0.012, 0.03, 0.08), largo=0.015, intera=60)


def palo():
    """Il palo storto delle lanterne e delle gabbie: un tronco scortecciato con due monconi di ramo, il braccio legato con la corda e puntellato da sotto. Il braccio
    va verso +z; quel che si appende pende da (0,013; 3,045; 0,98)."""
    A = Albero(83); A.ramo([(0.02, -0.42, 0.0), (0.04, 0.55, 0.02), (-0.03, 1.45, -0.03), (0.045, 2.35, 0.02), (0.0, 3.30, -0.01), (-0.015, 3.52, -0.02)], [0.112, 0.094, 0.083, 0.074, 0.062, 0.052], k=0.02, avvita=0.4, solchi=13.0, prof=0.008)
    A.ramo([(-0.01, 3.13, -0.34), (0.055, 3.17, -0.02), (0.050, 3.24, 0.48), (0.0, 3.19, 1.16)], [0.041, 0.048, 0.044, 0.033], k=0.0, avvita=0.3, solchi=15.0, prof=0.005); A.ramo([(0.01, 2.46, 0.035), (0.03, 2.76, 0.21), (0.05, 3.20, 0.62)], [0.040, 0.036, 0.031], k=0.02, avvita=0.2, solchi=15.0, prof=0.005)
    A.ramo([(0.0, 1.92, 0.0), (-0.13, 2.02, 0.03), (-0.20, 2.08, 0.05)], [0.040, 0.034, 0.030], k=0.05, prof=0.004); A.ramo([(0.0, 0.98, 0.0), (0.10, 1.05, -0.10), (0.14, 1.09, -0.14)], [0.036, 0.030, 0.027], k=0.05, prof=0.004)
    corde = []
    def giri(c, asse, r, quanti, passo, sp, storta=0.12):
        c, n = V(*c), _verso(asse); a = _verso(np.cross(n, V(0.3, 0.1, 0.9))); b = np.cross(n, a)
        corde.append(Tubo([c + n * passo * (k / 12 - quanti / 2) + (r + 0.004 * np.sin(k * 2.7)) * (np.cos(k * np.pi / 6) * a + np.sin(k * np.pi / 6) * b) + n * storta * r * np.cos(k * np.pi / 6) for k in range(12 * quanti + 1)], [sp] * (12 * quanti + 1), 1, 0.0))
    giri((0.012, 3.17, -0.005), (0.10, 1, 0.75), 0.088, 4, 0.026, 0.0125); giri((0.020, 3.17, -0.005), (-0.10, 1, -0.75), 0.090, 3, 0.027, 0.0125); giri((0.016, 2.535, 0.075), (0, 1, 0.35), 0.112, 3, 0.027, 0.0115, 0.3); giri((0.046, 3.215, 0.60), (0, 0.15, 1), 0.066, 3, 0.026, 0.0115, 0.2)
    corde.append(Tubo([(-0.075, 3.12, 0.08), (-0.115, 2.98, 0.10), (-0.105, 2.84, 0.12), (-0.120, 2.72, 0.115)], [0.0120, 0.0115, 0.0110, 0.0130], 4, 0.0))
    giri((0.013, 3.204, 0.98), (0.02, -0.07, 1), 0.043, 2, 0.022, 0.0100, 0.1); corde.append(Tubo([(0.040, 3.185, 0.985), (0.022, 3.140, 0.982), (0.013, 3.090, 0.980), (0.013, 3.045, 0.980)], [0.0100, 0.0100, 0.0100, 0.0115], 4, 0.0))          # il cappio a cui si appende
    def f(p):
        d = A.legno(p); nudo = np.zeros(len(p))
        for q, v, s in (((-0.185, 2.068, 0.046), (-1.0, 0.6, 0.2), 311), ((0.130, 1.082, -0.130), (0.7, 0.5, -0.7), 312), ((-0.012, 3.50, -0.02), (0.25, 1, -0.2), 313), ((-0.008, 3.135, -0.32), (0, -0.15, -1), 314), ((0.002, 3.193, 1.14), (0.1, 0, 1), 315)):
            m = np.linalg.norm(p - V(*q), axis=1) < 0.22; taglio = np.where(m, _taglio_rotto(p, q, v, s, 0.022), -1.0); d, nudo = _tagliata(p, d, taglio, nudo)
        co = np.full(len(p), 9.0)
        for t in corde:
            m = t.presso(p, 0.10)
            if m.any():
                q, s, a, r = t.misura(p[m]); co[m] = np.minimum(co[m], q + 0.0022 * np.cos(2 * np.pi * s / 0.030 + a))
        c = np.where(co < d, 1.0, 0.0); return np.maximum(np.minimum(d, co), -p[:, 1] - 0.36), {"gemma": nudo * (1 - c), "rupe": c, "resta": np.ones(len(p))}
    return stendi(scolpisci_fine(f, (-0.35, -0.46, -0.48), (0.35, 3.65, 1.28), 0.0095, 10000, luce=(0.02, 0.05, 0.14), largo=0.03, intera=60), A.grossi + corde)


def sassi():
    """Quattro sassi di campo messi attorno a un palo per tenerlo dritto."""
    def f(p):
        d = _sassi_ai_piedi(np.full(len(p), 9.0), p, [((0.19, 0.0, 0.10), (0.155, 0.105, 0.125), 321), ((-0.17, 0.0, 0.14), (0.135, 0.090, 0.150), 322), ((-0.06, 0.0, -0.21), (0.165, 0.115, 0.115), 323), ((0.17, -0.01, -0.15), (0.100, 0.075, 0.095), 324), ((0.02, -0.01, 0.27), (0.090, 0.060, 0.080), 325)])
        return _solo_pietra(d, p, 0.10)
    return scolpisci_fine(f, (-0.45, -0.18, -0.45), (0.45, 0.22, 0.45), 0.0105, 1500, luce=(0.02, 0.05, 0.14), largo=0.02, intera=120)


def lanterna():
    """La lanterna del viandante: gabbia di legno scuro a sei lati col tettuccio all'insù, la carta accesa (G = 0), il fiocco rosso sotto (A = 0). Si appende per l'anello:
    l'origine è lì."""
    ap = 0.118; h = np.sqrt(3) / 2
    def f(p):
        x, y, z = p.T; a = np.arctan2(x, z); k = (a / (np.pi / 3) + 0.5) % 1 - 0.5; b = k * np.pi / 3; q = np.hypot(x, z); fuori = q * np.cos(b); lato = q * np.sin(b); ang = np.abs(k) * 2                # `fuori`: verso la faccia; `lato`: lungo la faccia; ang 1 = sullo spigolo
        anello_ = np.hypot(np.hypot(x, y + 0.028) - 0.030, z) - 0.0085; punta = np.minimum(np.linalg.norm((p - V(0, -0.082, 0)) * V(1, 0.75, 1), axis=1) - 0.026, capsula(p, V(0, -0.06, 0), V(0, -0.14, 0), 0.010, 0.010))
        su = -0.225 + 0.150 * np.clip(1 - q / 0.235, 0, 1) ** 1.7 + 0.050 * np.clip(q / 0.235, 0, 1) ** 4 * ang ** 3; orlo = 0.196 + 0.045 * ang ** 4                # il tetto: concavo, le punte alzate
        tetto = np.maximum(np.maximum(y - su - 0.012, su - 0.013 - y) * 0.8, fuori - orlo); tetto = np.minimum(tetto, np.maximum(np.hypot(np.abs(lato) - fuori * np.tan(np.pi / 6), y - su - 0.010) - 0.0105, fuori - orlo)); tetto = np.minimum(tetto, np.maximum(np.abs(y + 0.232) - 0.012, fuori - ap - 0.024))
        mont = np.maximum(np.maximum(np.abs(np.abs(lato) - fuori * np.tan(np.pi / 6)) * h - 0.0125, np.abs(fuori - ap) - 0.0135), np.maximum(y + 0.225, -0.560 - y))
        rail = np.minimum(np.maximum(np.abs(y + 0.553) - 0.0135, fuori - ap - 0.020), np.maximum(np.abs(np.abs(y + 0.395) - 0.095) - 0.0060, np.abs(fuori - ap) - 0.0095))
        e, punto = _emblema(lato, y + 0.395, 0.034); segno = np.maximum(np.minimum(e, punto) - 0.0060, np.abs(fuori - ap) - 0.0085); legno = np.minimum(np.minimum(np.minimum(anello_, punta), np.minimum(tetto, mont)), np.minimum(rail, segno))
        carta = np.maximum(fuori - ap + 0.0015, np.maximum(y + 0.225, -0.560 - y)); fio = np.minimum(np.linalg.norm(p - V(0, -0.592, 0), axis=1) - 0.021, capsula(p, V(0, -0.555, 0), V(0, -0.60, 0), 0.0065, 0.0065)); r = 0.019 + 0.014 * np.clip((-0.61 - y) / 0.16, 0, 1); fio = np.minimum(fio, np.maximum((q - r - 0.0030 * np.cos(9 * a)) * 0.9, np.maximum(-0.785 + 0.012 * rumore(np.stack([np.cos(a) * 2, a * 0, np.sin(a) * 2], 1), 2.0, 331) - y, y + 0.600)))
        d = np.minimum(np.minimum(legno, carta), fio); return d, {"gemma": np.where((carta < legno) & (carta < fio), 1.0, 0.0), "rupe": np.where(fio < np.minimum(legno, carta), 1.0, 0.0), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.27, -0.82, -0.27), (0.27, 0.02, 0.27), 0.0050, 7000, luce=(0.012, 0.03, 0.08), largo=0.02, intera=60, peso_colori=0.7)


def lancia():
    """Una lancia piantata: l'asta di frassino (il materiale principale), la foglia di ferro con la costa e le due alette (G = 0), la fasciatura sotto (anche A = 0)."""
    lunga = 2.62; asta = Tubo([(0.0, -0.42, 0.0), (0.012, 0.50, 0.006), (-0.010, 1.35, -0.008), (0.006, 2.10, 0.004), (0.0, lunga - 0.30, 0.0)], [0.0200, 0.0205, 0.0195, 0.0180, 0.0165], 3)
    def f(p):
        x, y, z = p.T; h = y - lunga; t = np.clip((h + 0.24) / 0.38, 0, 1); w = 0.052 * np.sin(np.pi * np.clip(t, 0, 1) ** 0.62) ** 0.8 * (1 - 0.15 * t) + 0.002; w = w - 0.007 * liscio(0.55, 0.8, rumore(np.stack([np.sign(x) * 2.3, y, y * 0], 1), 16.0, 341))
        sp = 0.0035 + 0.0070 * np.clip(1 - np.abs(x) / np.maximum(w, 1e-3), 0, 1) + 0.0065 * np.exp(-(x / 0.0085) ** 2); foglia = np.maximum(np.maximum((np.abs(z) - sp) * 0.95, np.abs(x) - w), np.maximum(-0.24 - h, h - 0.14))
        gorbia = np.maximum(np.hypot(x, z) - 0.0165 - 0.0085 * np.clip((-0.20 - h) / 0.16, 0, 1), np.abs(h + 0.275) - 0.095); ali = capsula(specchia(p), V(0.0, lunga - 0.275, 0), V(0.078, lunga - 0.246, 0), 0.0145, 0.0085); ferro = np.minimum(np.minimum(foglia, gorbia), ali)
        fascia = np.maximum(np.hypot(x, z) - 0.0235 - 0.0030 * np.cos(2 * np.pi * h / 0.026 + np.arctan2(x, z)), np.abs(h + 0.445) - 0.072); d = np.minimum(ferro, fascia); return d, {"gemma": np.ones(len(p)), "rupe": np.where(fascia < ferro, 1.0, 0.22 + 0.2 * liscio(-0.10, -0.26, h)), "resta": np.ones(len(p))}
    testa = scolpisci_fine(f, (-0.11, lunga - 0.55, -0.05), (0.11, lunga + 0.17, 0.05), 0.0050, 1500, luce=(0.01, 0.025, 0.06), largo=0.015, intera=40); return unisci(testa, asta.pelle(7, 0.95, False, 0.04, 3)[:4])


def scudo():
    """Uno scudo tondo di assi, dipinto e scrostato: il cerchio e l'umbone di ferro (G = 0), un fendente che l'ha aperto fin quasi in mezzo, due frecce spezzate. Il davanti
    verso +z, l'origine al centro."""
    R = 0.50; frecce = [((-0.17, 0.13, 0.02), (-0.24, 0.20, 0.30)), ((0.13, -0.22, 0.02), (0.10, -0.15, 0.19))]
    def f(p):
        x, y, z = p.T; q = np.hypot(x, y); bomba = z + 0.30 * q * q                                                                  # leggermente a cupola
        assi = 0.010 * np.exp(-((np.abs(((x + 0.05) / 0.142) % 1 - 0.5) - 0.5) * 0.142 / 0.0090) ** 2); legno = np.maximum(np.abs(bomba) - 0.0190 + assi, q - R + 0.02)
        ta = np.abs((x - 0.10) * 0.94 + (y - 0.20) * 0.34 + 0.012 * np.sin(y * 34)) - 0.018 * np.clip((y - 0.02) / 0.35, 0, 1); taglio = np.maximum(ta, 0.02 - y); legno = np.maximum(legno, -taglio)
        orlo = np.maximum(np.hypot(np.maximum(np.abs(q - R + 0.022) - 0.020, 0), np.maximum(np.abs(bomba) - 0.022, 0)) - 0.0075, -np.maximum(taglio - 0.004, 0.36 - y)); umb = np.maximum(np.abs(np.linalg.norm(p - V(0, 0, -0.055), axis=1) - 0.135) - 0.011, 0.010 - bomba); umb = np.minimum(umb, np.maximum(np.abs(bomba - 0.022) - 0.0085, q - 0.148)); umb = np.minimum(umb, np.linalg.norm(p - V(0, 0, 0.086), axis=1) - 0.024)
        chi = np.full(len(p), 9.0)
        for k in range(8):
            g = 2 * np.pi * k / 8 + 0.2; chi = np.minimum(chi, np.linalg.norm(p - V(0.478 * np.cos(g), 0.478 * np.sin(g), 0.030 - 0.30 * 0.478 ** 2), axis=1) - 0.0165)
        ferro = np.minimum(np.minimum(orlo, umb), chi); fr = np.full(len(p), 9.0)
        for k, (a, b) in enumerate(frecce):
            v = _verso(V(*b) - V(*a)); fr = np.minimum(fr, np.maximum(capsula(p, V(*a), V(*b), 0.0085, 0.0085), _taglio_rotto(p, b, v + V(0.3, 0.2, 0), 351 + k, 0.03)))
        # quanto è consumata la vernice (le scaglie le fa lo shader, `scrosta`): all'orlo, soprattutto in basso dove lo si posa, attorno al fendente e alle frecce, e un'asse più dell'altra
        asse = np.array((0.08, -0.13, 0.05, -0.05, 0.13, -0.10, 0.02, 0.10))[np.floor((x + 0.05) / 0.142).astype(int) % 8]; usura = 0.31 + asse + 0.46 * (rumore(p * V(1, 0.30, 1), 9.0, 354) - 0.5)
        usura += 0.26 * liscio(0.33, 0.47, q) * (1.0 - 0.7 * y / R) + 0.34 * np.exp(-(np.maximum(taglio, 0) / 0.030) ** 2) * (y > 0) + 0.24 * np.exp(-(np.maximum(fr, 0) / 0.035) ** 2)
        d = np.minimum(np.minimum(legno, ferro), fr); return d, {"gemma": np.where(ferro < np.minimum(legno, fr), 1.0, 0.0), "rupe": np.where(ferro < np.minimum(legno, fr), 0.28 * liscio(0.2, 0.7, rumore(p, 6.0, 353)), np.where(fr < legno, 1.0, np.clip(usura, 0, 1))), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.56, -0.56, -0.16), (0.56, 0.56, 0.34), 0.0080, 5500, luce=(0.012, 0.03, 0.08), largo=0.02, intera=60)


def elmo():
    """L'elmo di chi teneva la lancia."""
    def f(p):
        w = p / 1.06; d = _elmo(w) * 1.06; return d, {"gemma": np.ones(len(p)), "rupe": 0.30 * liscio(0.35, 0.65, rumore(p, 9.0, 361)), "resta": np.ones(len(p))}
    return scolpisci_fine(f, (-0.30, -0.18, -0.30), (0.30, 0.28, 0.32), 0.0068, 4200, luce=(0.015, 0.04, 0.10), largo=0.02, intera=60)


# ------------------------------------------------------------------ lo spaventapasseri
def _cuciture(d, p, punti, normale, lungo=0.017, r=0.0052, ogni=0.030):
    """I punti di spago messi di traverso lungo una cucitura: `punti` la strada, `normale` da che parte guarda la stoffa."""
    q = np.array([V(*x) for x in punti]); l = np.linalg.norm(np.diff(q, axis=0), axis=1); s = np.concatenate([[0], np.cumsum(l)]); n = _verso(normale); caso = np.random.default_rng(len(punti) + int(1000 * abs(q[0, 1])))
    for t in np.arange(ogni * 0.5, s[-1], ogni):
        i = min(np.searchsorted(s, t) - 1, len(l) - 1); c = q[i] + (q[i + 1] - q[i]) * (t - s[i]) / l[i]; v = _verso(q[i + 1] - q[i]); w = np.cross(n, v) + v * caso.uniform(-0.5, 0.5); w = w * lungo / np.linalg.norm(w)
        m = np.linalg.norm(p - c, axis=1) < 0.06
        if m.any():
            d[m] = np.minimum(d[m], catena(p[m], [c - w - n * 0.004, c + n * 0.0045, c + w - n * 0.004], [r * 0.8, r, r * 0.8]))
    return d


SPAVENTA_BRACCIA = [(-0.99, 1.80, 0.02), (-0.45, 1.875, 0.0), (0.0, 1.915, -0.005), (0.48, 1.945, 0.01), (0.98, 2.01, 0.03)]


def _braccio_y(x):
    b = SPAVENTA_BRACCIA; return np.interp(x, [q[0] for q in b], [q[1] for q in b])


def giacca_strappata(p):
    """La giacca a maniche larghe infilata sulla croce di pali, da sola (distanza). La usa anche confine.py."""
    x, y, z = p.T; ax = np.abs(x); a = np.arctan2(x, z); by = _braccio_y(x); t = np.clip((1.93 - y) / 1.10, 0, 1.15); vita = np.exp(-((y - 1.40) / 0.085) ** 2)
    # il busto: un tubo ovale stretto in vita, che si allarga in pieghe verso l'orlo
    piega = lambda a: (0.006 + 0.034 * t ** 1.3) * np.cos(8 * a + 2.0 * np.sin(2 * a + 1.0) + 1.2 * y) + (0.004 + 0.012 * t) * np.cos(19 * a + 3.0 * np.sin(3 * a) + 2.0 * y) + 0.012 * vita * np.cos(23 * a)
    ripida = np.clip((piega(a + 0.02) - piega(a - 0.02)) / 0.04 / np.maximum(np.hypot(x, z), 0.18), -2.2, 2.2)                       # dov'è ripida la stoffa verrebbe sottile: si corregge la distanza
    ovo = ovale(p, (0, 0), 0.205 + 0.115 * t - 0.050 * vita, 0.120 + 0.105 * t - 0.028 * vita); dentro = ovo - 0.6 * (0.006 + 0.034 * t ** 1.3) * np.cos(8 * a + 2.0 * np.sin(2 * a + 1.0) + 1.2 * y) + 0.026 + 0.028 * t + 0.012 * vita
    corpo = (ovo - piega(a)) / np.sqrt(1 + ripida ** 2); corpo = -fondi(-corpo, -(y - by - 0.062 + 0.10 * ax ** 2), 0.05)
    # le maniche: larghe, appese al palo; le pieghe partono dalla spalla
    giu = by + 0.060 - y; lunga = 0.21 + 0.30 * np.clip((ax - 0.12) / 0.62, 0, 1) ** 1.2 + 0.03 * np.sin(x * 9); u = np.clip(giu / lunga, 0, 1); grosso = 0.052 + 0.050 * np.sin(np.pi * np.clip(u, 0, 1) ** 0.8) - 0.018 * u
    raggi = 0.013 * np.cos(26 * np.arctan2(giu + 0.02, ax - 0.02) + 4 * np.sign(x)) * np.clip(ax * 2.2, 0, 1) + 0.010 * np.cos(31 * x + 9 * giu)
    man = np.hypot(np.maximum(np.abs(z - 0.02 * x) - grosso + 0.030 - raggi, 0), np.maximum(np.abs(giu - lunga * 0.5) - lunga * 0.5 + 0.030, 0)) - 0.030; man = np.maximum(man, ax - 0.745); pieno = fondi(corpo, np.maximum(man, 0.05 - ax), 0.045)
    panno = np.maximum(pieno, -np.minimum(dentro, man + 0.0265))                                              # solo la stoffa, vuota dentro (dietro le pieghe più liscia)
    ang = np.stack([np.cos(a) * 3.1, np.sin(a) * 3.1, a * 0], 1); orlo = 0.90 - 0.17 * liscio(0.45, 0.80, rumore(ang, 1.0, 371)) + 0.10 * rumore(ang, 3.3, 372) + 0.06 * rumore(ang, 8.0, 373); panno = np.maximum(panno, orlo - y - np.where(ax > 0.42, 9.0, 0.0))
    panno = np.maximum(panno, ax - 0.735 + 0.045 * rumore(np.stack([y * 9, np.sign(z) * 2, np.sign(x) * 3], 1), 1.0, 374) + 0.05 * np.clip(u - 0.5, 0, 1)); sotto_man = np.where(ax > 0.30, u - 1.0 + 0.30 * liscio(0.55, 0.85, rumore(np.stack([x * 7, y * 0, np.sign(z) * 2], 1), 1.0, 375)), -1.0) * 0.4; panno = np.maximum(panno, sotto_man)
    collo = np.hypot(x / 1.25, z - 0.02) - 0.085; panno = np.maximum(panno, -np.maximum(collo, 1.86 - y))
    # i due lembi incrociati sul petto e la fascia del collo
    for g, s0 in ((1, 0.0), (-1, 0.010)):
        v = np.clip((1.97 - y) / 0.57, 0, 1.2); linea = g * (0.098 - 0.180 * v) - x; fascia = np.maximum(np.abs(linea) - 0.030, np.abs(pieno - 0.004 - s0) - 0.0135); fascia = np.where(z > 0, np.maximum(fascia, np.maximum(1.42 - y, y - by - 0.055)), 9.0); panno = np.minimum(panno, fascia)
    for c, r, s in (((0.16, 1.17, 0.20), (0.060, 0.095), 1), ((-0.52, 1.62, 0.10), (0.070, 0.050), 2), ((-0.13, 1.56, -0.17), (0.055, 0.080), 3), ((0.50, 1.66, -0.10), (0.080, 0.045), 4), ((0.62, 1.60, 0.10), (0.040, 0.050), 5)):
        m = np.linalg.norm(p - V(*c), axis=1) < 0.24; buco = (np.hypot((x[m] - c[0]) / r[0], (y[m] - c[1]) / r[1]) - 1) * min(r) + 0.05 * (rumore(p[m], 22.0, 380 + s) - 0.5); panno[m] = np.maximum(panno[m], -buco)
    # due toppe quadrate cucite sopra
    for c, m_, g, s in (((-0.15, 1.09, 0.0), 0.070, 14, 1), ((0.40, 1.74, 0.0), 0.058, -10, 1)):
        w = np.stack([x - c[0], y - c[1]], 1) @ giro(2, g)[:2, :2]; topp = np.maximum(np.maximum(np.abs(w[:, 0]), np.abs(w[:, 1])) - m_ - 0.008 * np.sin(w[:, 0] * 60 + 1), np.abs(pieno - 0.004) - 0.0125); panno = np.where(z * s > 0, np.minimum(panno, topp), panno)
    panno = panno + 0.004 * (rumore(p, 30.0, 376) - 0.5)
    return panno


def spaventa_panni():
    """Il vestito e la testa dello spaventapasseri. Il vestito è il materiale principale: una giacca a maniche larghe infilata sulla croce di pali, stretta in vita
    dalla corda, coi lembi strappati. Il sacco della testa è A = 0: gli occhi e la bocca tagliati e ricuciti fanno luce (G = 0)."""
    def f(p):
        return giacca_strappata(p), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    def capo(p):                                                                                                # la testa: un sacco pieno di paglia, legato al collo
        w = _a_posto(p, (0.012, 2.235, 0.012), (4, 0, -7)) / 1.12; wx, wy, wz = w.T; wa = np.arctan2(wx, wz); sacco = ellissoide(w, (0, 0.0, 0), (0.160, 0.195, 0.152)) - 0.011 * np.cos(11 * wa + 2 * np.sin(wa * 2)) * liscio(-0.05, -0.17, wy) + 0.030 * (rumore(p, 7.0, 377) - 0.5) + 0.006 * (rumore(p, 26.0, 378) - 0.5)
        gonna = np.abs(np.hypot(wx, wz) - 0.066 - 0.30 * np.clip(-0.175 - wy, 0, 0.12) - 0.012 * np.cos(9 * wa + 1)) - 0.0115; gonna = np.maximum(np.maximum(gonna, wy + 0.150), -0.262 + 0.035 * rumore(np.stack([np.cos(wa) * 2, np.sin(wa) * 2, wa * 0], 1), 2.0, 379) - wy); sacco = fondi(sacco, gonna, 0.018)
        cuc = np.abs(wx - 0.004 - 0.020 * np.sin(wy * 13)); sacco = np.where(wz > 0, sacco - 0.0055 * np.exp(-(cuc / 0.007) ** 2) * liscio(-0.16, -0.12, wy), sacco)
        luce = np.zeros(len(p)); tagli = np.full(len(p), 9.0)
        for g, r in ((1, 1.0), (-1, 1.18)):                                                                   # gli occhi: due tagli a mandorla che scendono verso il naso
            e = np.stack([wx * g - 0.066, wy - 0.022 - (0.006 if g < 0 else 0.0)], 1) @ giro(2, 24)[:2, :2]; tagli = np.minimum(tagli, (np.hypot(e[:, 0] / 1.75, e[:, 1] + 0.30 * np.maximum(e[:, 0], 0)) - 0.0205 * r))
        bocca = np.maximum(np.abs(wy + 0.086 - 2.6 * wx ** 2 - 0.006 * np.sin(wx * 95)) - 0.0110 * np.clip(1.15 - np.abs(wx) / 0.105, 0, 1), np.abs(wx) - 0.098); tagli = np.where(wz > 0, np.minimum(tagli, bocca), 9.0)
        dentro = (tagli < 0.0045) & (sacco < 0.004); sacco = togli(sacco, np.maximum(tagli, -sacco - 0.030), 0.004); luce = np.where(dentro & (sacco > -0.020), 1.0, 0.0)
        s2 = np.full(len(p), 9.0); m = np.linalg.norm(w, axis=1) < 0.30
        if m.any():
            q = w[m]; dd = np.full(len(q), 9.0); prof = lambda xx, yy: 0.152 * np.sqrt(max(1 - (xx / 0.160) ** 2 - (yy / 0.195) ** 2, 0.05)) + 0.003
            dd = _cuciture(dd, q, [(xx, -0.086 + 2.6 * xx ** 2, prof(xx, -0.086 + 2.6 * xx ** 2)) for xx in np.linspace(-0.088, 0.088, 9)], (0, 0, 1), 0.021, 0.0052, 0.027)
            dd = _cuciture(dd, q, [(0.004 + 0.020 * np.sin(yy * 13), yy, prof(0.0, yy)) for yy in np.linspace(-0.045, 0.150, 9)], (0, 0, 1), 0.016, 0.0050, 0.036); s2[m] = dd
        luce = np.where(s2 < sacco, 0.0, luce); return np.minimum(sacco, s2) * 1.12, {"gemma": luce, "rupe": np.where(luce < 0.5, 1.0, 0.0), "resta": np.ones(len(p))}
    vestito = scolpisci_fine(f, (-0.82, 0.66, -0.38), (0.82, 2.12, 0.38), 0.0078, 8500, luce=(0.012, 0.035, 0.10), largo=0.05, intera=120)
    return unisci(vestito, scolpisci_fine(capo, (-0.24, 1.90, -0.23), (0.27, 2.50, 0.25), 0.0056, 4500, luce=(0.010, 0.03, 0.08), largo=0.03, intera=60, peso_colori=2.0))


def spaventa_legno():
    """La croce di pali, il cappello sfondato, la paglia che esce da tutte le parti (legno nudo: G = 0), la corda in vita e al collo, il battaglio di canne che
    dovrebbe far paura ai corvi (A = 0)."""
    A = Albero(97); A.ramo([(0.03, -0.40, 0.0), (0.0, 0.45, 0.02), (-0.02, 1.25, -0.02), (0.0, 1.95, 0.0), (0.01, 2.40, 0.0)], [0.058, 0.050, 0.046, 0.043, 0.036], k=0.01, avvita=0.4, solchi=14.0, prof=0.006); A.ramo(SPAVENTA_BRACCIA, [0.030, 0.036, 0.038, 0.035, 0.028], k=0.01, avvita=0.3, solchi=15.0, prof=0.005)
    corde = []; caso = np.random.default_rng(12)
    def cinta(y, rx, rz, sp, giri, dy, storta=0.0):
        corde.append(Tubo([((rx + 0.003 * np.sin(k * 1.9)) * np.sin(k * np.pi / 10), y + dy * k / 20 + storta * np.cos(k * np.pi / 10), (rz + 0.003 * np.cos(k * 1.7)) * np.cos(k * np.pi / 10)) for k in range(20 * giri + 1)], [sp] * (20 * giri + 1), 1, 0.0))
    cinta(1.385, 0.232, 0.150, 0.0135, 2, 0.027, 0.012); nodo = V(0.035, 1.40, 0.170)
    corde.append(Tubo([nodo + V(-0.02, 0.01, 0), nodo + V(0.012, -0.02, 0.018), nodo + V(0.030, -0.13, 0.026), nodo + V(0.020, -0.27, 0.030), nodo + V(0.034, -0.37, 0.036)], [0.0135, 0.0135, 0.0125, 0.0120, 0.0145], 4, 0.0)); corde.append(Tubo([nodo + V(0.02, 0.01, 0), nodo + V(-0.018, -0.02, 0.018), nodo + V(-0.040, -0.12, 0.024), nodo + V(-0.034, -0.24, 0.028)], [0.0135, 0.0135, 0.0125, 0.0140], 4, 0.0))
    colla = [V(0.012, 2.225, 0.012) + (giro(1, 0) @ giro(2, -7) @ giro(0, 4)) @ V(0.074 * np.sin(g), -0.158 + 0.012 * k / 16, 0.070 * np.cos(g)) for k, g in enumerate(np.linspace(0, 4 * np.pi, 33))]; corde.append(Tubo(colla, [0.0095] * 33, 1, 0.0)); gx, gy, gz = -0.86, 1.80, 0.02
    corde.append(Tubo([(gx, gy + 0.03, gz + 0.034), (gx + 0.004, gy - 0.06, gz + 0.02), (gx, gy - 0.17, gz)], [0.0085, 0.0080, 0.0080], 3, 0.0)); corde.append(Tubo([(gx, gy + 0.036, gz + 0.030), (gx, gy + 0.048, gz), (gx, gy + 0.030, gz - 0.034), (gx, gy - 0.03, gz - 0.02), (gx, gy - 0.05, gz + 0.012)], [0.0085] * 5, 3, 0.0)); G = giro(2, 9); canne = []
    for k in range(3):
        cx = gx - 0.055 + 0.055 * k; canne.append(((cx, gy - 0.215 - 0.014 * k, gz + 0.028), (cx + 0.012 * (k - 1), gy - 0.345 - 0.03 * (k == 1), gz + 0.045 + 0.012 * k)))
    def f(p):
        d = A.legno(p); nudo = np.zeros(len(p)); w = _a_posto(p, (0.005, 2.360, -0.020), (-11, 24, 9)); wx, wy, wz = w.T; q = np.hypot(wx, wz); a = np.arctan2(wx, wz)
        largo = 0.405 + 0.018 * np.cos(3 * a + 1); su = 0.225 * np.clip(1 - q / largo, 0, 1) ** 1.12 - 0.045 * np.clip(q / largo, 0, 1.1) ** 3 + 0.012 * np.cos(4 * a + 2) * q / largo; ang = np.stack([np.cos(a) * 3, np.sin(a) * 3, q * 0], 1)
        cap = (np.abs(wy - su) - 0.0118 - 0.0042 * np.cos(2 * np.pi * q / 0.027) - 0.0018 * np.cos(a * 60)) * 0.86; cap = np.maximum(cap, q - largo + 0.050 * rumore(ang, 4.0, 391) + 0.02 * rumore(ang, 14.0, 392))
        strappo = np.maximum(np.abs((a - 0.62 + np.pi) % (2 * np.pi) - np.pi) * q - 0.075 - 0.10 * (rumore(p, 14.0, 393) - 0.5) - 0.12 * np.clip(q - 0.28, 0, 1), 0.200 + 0.05 * rumore(p, 11.0, 394) - q); cap = np.maximum(cap, -strappo); cap = np.maximum(cap, -(np.linalg.norm(w - V(-0.115, 0.165, -0.06), axis=1) - 0.062 - 0.03 * (rumore(p, 30.0, 395) - 0.5)))
        nudo = np.where(cap < d, 1.0, nudo); d = np.minimum(d, cap)
        for q_, v, s in (((-0.975, 1.802, 0.02), (-1.0, 0.05, 0.1), 396), ((0.965, 2.008, 0.03), (1.0, 0.2, 0), 397)):
            m = np.linalg.norm(p - V(*q_), axis=1) < 0.15; taglio = np.where(m, _taglio_rotto(p, q_, v, s, 0.02), -1.0); d, nudo = _tagliata(p, d, taglio, nudo)
        ass = scatola(p, (gx, gy - 0.195, gz), (0.086, 0.040, 0.0125), 0.005, G); d = np.minimum(d, ass); co = np.full(len(p), 9.0)
        for u, v in canne:
            d = np.minimum(d, capsula(p, V(*u), V(*v), 0.0125, 0.0115))
        for t in corde:
            m = t.presso(p, 0.08)
            if m.any():
                g, s, an, r = t.misura(p[m]); co[m] = np.minimum(co[m], g + 0.0020 * np.cos(2 * np.pi * s / 0.030 + an))
        c = np.where(co < d, 1.0, 0.0); return np.maximum(np.minimum(d, co), -p[:, 1] - 0.34), {"gemma": nudo * (1 - c), "rupe": c, "resta": np.ones(len(p))}
    base = stendi(scolpisci_fine(f, (-1.05, -0.44, -0.50), (1.05, 2.66, 0.50), 0.0078, 7500, luce=(0.012, 0.035, 0.10), largo=0.02, intera=60, peso_colori=0.5), A.grossi + corde); paglia = []
    def ciuffo(da, verso, quanti, lungo, largo, apri):
        for _ in range(quanti):
            o = V(*da) + caso.normal(size=3) * largo; v = _verso(_verso(verso) + caso.normal(size=3) * apri); l = lungo * caso.uniform(0.5, 1.15); v2 = _verso(v + caso.normal(size=3) * 0.35 + V(0, -0.30, 0)); r = caso.uniform(0.0034, 0.0056)
            t = Tubo([o - v * 0.04, o + v * l * 0.55, o + v * l * 0.55 + v2 * l * 0.45], [r, r * 0.85, r * 0.45], 1, 0.0); s = t.pelle(3, 0.95, True, 0.0, 1); s[2][:, 1] = 0.0; paglia.append(s)
    ciuffo((-0.73, 1.80, 0.01), (-1, -0.35, 0.1), 30, 0.26, 0.020, 0.30); ciuffo((0.73, 1.96, 0.02), (1, -0.25, 0.1), 28, 0.24, 0.020, 0.30); ciuffo((0.0, 2.03, 0.04), (0, 0.10, 1), 14, 0.15, 0.040, 0.60); ciuffo((0.0, 2.02, -0.05), (0, 0.10, -1), 9, 0.14, 0.040, 0.60)
    ciuffo((0.16, 1.17, 0.17), (0.5, -0.6, 1), 11, 0.15, 0.018, 0.40); ciuffo((-0.13, 1.56, -0.12), (-0.3, -0.5, -1), 9, 0.14, 0.018, 0.40); ciuffo((-0.08, 2.52, -0.06), (-0.3, 1, -0.3), 9, 0.13, 0.016, 0.40); ciuffo((0.0, 0.98, 0.06), (0.1, -1, 0.4), 22, 0.24, 0.075, 0.28); ciuffo((0.0, 0.98, -0.08), (-0.1, -1, -0.4), 16, 0.24, 0.075, 0.28)
    # dagli strappi trabocca un ciuffo folto che ricade: con dieci fili soli, da qualche passo sembrava un segno scritto sul petto
    ciuffo((0.16, 1.17, 0.165), (0.12, -0.75, 0.75), 34, 0.19, 0.024, 0.24); ciuffo((-0.13, 1.56, -0.125), (-0.10, -0.75, -0.75), 26, 0.17, 0.022, 0.24)
    POSATOI["spaventa_legno"] = [[0.90, 2.035, 0.027]]; return insieme5(base, *paglia)


# ------------------------------------------------------------------ il carro
class Assito:
    """Lavoro da falegname: assi appena storte coi capi consumati, e pali. Sa dire quanto dista il legno e stenderci sopra la venatura."""
    def __init__(self, seme, storte=1.0):
        self.assi = []; self.pali = []; self.seme = seme; self.storte = storte

    def asse(self, c, mezzo, gradi=(0, 0, 0), rotta=None, tondo=0.007):
        self.assi.append((V(*c), V(*mezzo), giro(1, gradi[1]) @ giro(2, gradi[2]) @ giro(0, gradi[0]), rotta, tondo))

    def palo(self, punti, raggi, n=4):
        self.pali.append(Tubo(punti, raggi, n, 0.0))

    def misura(self, p):
        """La distanza dal legno e dov'è appena spezzato."""
        d = np.full(len(p), 9.0); nudo = np.zeros(len(p))
        for i, (c, mz, g, rotta, tondo) in enumerate(self.assi):
            m = np.linalg.norm(p - c, axis=1) < np.linalg.norm(mz) + 0.12
            if not m.any():
                continue
            q = (p[m] - c) @ g; so, la, lu = np.argsort(mz); s = self.seme * 41 + i; q[:, so] += self.storte * (0.010 * np.sin(q[:, lu] * 2.6 + s) + 0.006 * np.sin(q[:, lu] * 7.1 + 2 * s))
            b = np.abs(q) - (mz - tondo); k = np.linalg.norm(np.maximum(b, 0), axis=1) + np.minimum(b.max(1), 0) - tondo; w = np.zeros_like(q); w[:, 0] = q[:, la] * 26; w[:, 1] = q[:, lu] * 1.6; w[:, 2] = np.sign(q[:, so]) * 2
            k = k + 0.0045 * (rumore(w, 1.0, s) - 0.5); w[:, 1] = np.sign(q[:, lu]) * 3; k = np.maximum(k, np.abs(q[:, lu]) - mz[lu] + 0.028 * rumore(w, 1.0, s + 7)); vivo = np.zeros(len(k))
            if rotta is not None:
                ta = _taglio_rotto(q, rotta[0], rotta[1], s, 0.07); vivo = np.where(ta > k - 0.004, 1.0, 0.0); k = np.maximum(k, ta)
            dm = d[m]; nudo[m] = np.where(k < dm, vivo, nudo[m]); d[m] = np.minimum(dm, k)
        for i, t in enumerate(self.pali):
            m = t.presso(p, 0.12)
            if m.any():
                k, s, a, r = t.misura(p[m]); k = k + 0.006 * (rumore(np.stack([np.cos(a) * 3, s * 1.5, np.sin(a) * 3], 1), 1.0, self.seme + 60 + i) - 0.5); dm = d[m]; nudo[m] = np.where(k < dm, 0.0, nudo[m]); d[m] = np.minimum(dm, k)
        return d, nudo

    def venatura(self, forma):
        return stendi(forma, self.pali, assi=[(c, m, g) for c, m, g, _, _ in self.assi])


def carro():
    """Il cassone di un carro da mercante finito nel fosso: il fianco di sinistra è quello che ha perso la ruota (il carro si mette storto da quella parte). Sopra ci
    restano due sacchi e un telo mezzo tirato via (A = 0). L'origine al centro del pianale; le stanghe verso +z."""
    B = Assito(5); caso = np.random.default_rng(31)
    for k in range(6):
        x = -0.625 + 0.25 * k; B.asse((x, 0.006 * (k % 2), 0.02 * caso.uniform(-1, 1)), (0.1245, 0.024 + 0.003 * (k % 3), 1.30), (0, 0, 0), ((0, 0, 0.30), (0.12, 0, 1)) if k == 3 else None)
    for z in (-0.95, 0.0, 0.95):
        B.asse((0, -0.062, z), (0.74, 0.040, 0.052))                                                               # le traverse
    for g in (-1, 1):
        for z in (-1.22, -0.42, 0.40, 1.20):
            B.asse((g * 0.735, 0.225, z), (0.030, 0.285, 0.036), (0, 0, -3 * g))
        B.asse((g * 0.772, 0.135, -0.01), (0.0185, 0.092, 1.31), (0, 0, -3 * g)); B.asse((g * 0.782, 0.375, -0.01) if g > 0 else (-0.795, 0.330, 0.03), (0.0185, 0.085, 1.29 if g > 0 else 1.22), (0, 0, -3 * g) if g > 0 else (7.5, 1.5, 3), ((0, 0, 0.92), (0, 0.3, 1)) if g > 0 else None)
    B.asse((0, 0.135, -1.285), (0.735, 0.092, 0.0185)); B.asse((0.02, 0.370, -1.30), (0.735, 0.080, 0.0185), (0, 0, 1.5))
    B.palo([(0.42, -0.10, -0.85), (0.44, -0.10, 0.6), (0.47, -0.08, 1.5), (0.44, 0.02, 2.35), (0.40, 0.09, 2.85)], [0.046, 0.046, 0.042, 0.036, 0.030]); B.palo([(-0.42, -0.10, -0.85), (-0.44, -0.10, 0.6), (-0.46, -0.10, 1.5), (-0.43, -0.04, 2.15), (-0.42, 0.0, 2.32)], [0.046, 0.046, 0.042, 0.038, 0.035]); B.palo([(-0.95, -0.150, -0.30), (0.0, -0.148, -0.30), (1.02, -0.150, -0.30)], [0.040, 0.052, 0.040])
    sacchi = [((-0.44, 0.20, -0.86), (0.250, 0.200, 0.290), 12, 401), ((-0.36, 0.19, -0.20), (0.235, 0.185, 0.275), -28, 402), ((0.02, 0.17, -0.80), (0.215, 0.165, 0.260), 40, 403)]
    def f(p):
        x, y, z = p.T; d, nudo = B.misura(p); ta = _taglio_rotto(p, (-0.42, 0.0, 2.27), (0.1, 0.2, 1), 77, 0.05); m = (x < 0) & (z > 2.0); nudo = np.where(m & (ta > d - 0.004), 1.0, nudo); d = np.where(m, np.maximum(d, ta), d)
        stoffa = np.full(len(p), 9.0)
        for c, r, g, s in sacchi:
            w = (p - V(*c)) @ giro(1, g); m = np.linalg.norm(w, axis=1) < 0.55
            if m.any():
                w = w[m]; k = (np.linalg.norm(w / V(*r), axis=1) - 1) * min(r); k = -fondi(-k, -(-w[:, 1] - r[1] * 0.80), 0.05); a = np.arctan2(w[:, 0], w[:, 1]); k = k + 0.028 * (rumore(p[m], 6.5, s) - 0.5) - 0.010 * np.cos(12 * a) * liscio(0.10, 0.24, w[:, 2])
                gola = np.hypot(np.hypot(w[:, 0], w[:, 1] - 0.03) - 0.046, w[:, 2] - r[2] * 0.985) - 0.013; bec = np.abs(np.hypot(w[:, 0], w[:, 1] - 0.03) - 0.040 - 0.55 * np.clip(w[:, 2] - r[2], 0, 0.2) - 0.010 * np.cos(7 * a)) - 0.0135; bec = np.maximum(bec, np.maximum(r[2] * 0.93 - w[:, 2], w[:, 2] - r[2] - 0.085)); k = np.minimum(fondi(k, bec, 0.03), gola); stoffa[m] = np.minimum(stoffa[m], k)
        # il telo: copre il fondo e scivola giù dal fianco basso
        u = x + 0.12 * np.sin(z * 2.3); alto = 0.43 + 0.055 * np.cos(4.3 * z + 1) * np.cos(3.1 * x) - 0.10 * np.clip(x - 0.05, 0, 1); alto = np.where(u < -0.80, 9.0, alto); sopra = np.abs(y - alto - 0.018 * np.cos(17 * z + 3 * x) * np.clip(-x, 0, 1) - 0.012 * np.cos(23 * x + 5 * z)) - 0.0145
        giu = np.abs(x + 0.850 + 0.020 * np.cos(14 * z + 2 * y) + 0.012 * np.cos(29 * z) - 0.05 * np.clip(0.2 - y, 0, 1)) - 0.0145; ang = np.hypot(x + 0.79, y - 0.385); telo = np.where(x > -0.79, sopra, np.where(y > 0.385, np.abs(ang - 0.052) - 0.0145, giu)); telo = np.minimum(telo, np.where((x < -0.72) & (y > 0.33), np.abs(ang - 0.052) - 0.0145, 9.0))
        orlo = np.maximum(np.maximum(-1.20 - z + 0.10 * rumore(p, 5.0, 411), z + 0.22 - 0.16 * rumore(p, 4.0, 412) - 0.25 * np.clip(-x - 0.3, 0, 1)), np.maximum(x - 0.30 + 0.22 * rumore(p, 4.0, 413), -0.36 + 0.24 * rumore(p * V(0, 0, 1), 7.0, 414) + 0.05 * rumore(p * V(0, 0, 1), 23.0, 415) - y)); telo = np.maximum(telo * 0.85, orlo * 0.7); stoffa = np.minimum(stoffa, telo)
        t = np.where(stoffa < d, 1.0, 0.0); return np.minimum(d, stoffa), {"gemma": nudo * (1 - t), "rupe": t, "resta": np.ones(len(p))}
    return B.venatura(scolpisci_fine(f, (-1.05, -0.45, -1.42), (1.08, 0.62, 2.95), 0.0118, 12000, luce=(0.02, 0.06, 0.16), largo=0.03, intera=80))


def ruota():
    """Una ruota di carro: sei gavelli, dodici raggi (uno spezzato, uno perso), il mozzo; il cerchione e le fasce di ferro sono A = 0. L'asse lungo z."""
    n = 12; T = [Tubo([(0.07 * np.sin(2 * np.pi * k / n), 0.07 * np.cos(2 * np.pi * k / n), 0), (0.55 * np.sin(2 * np.pi * k / n), 0.55 * np.cos(2 * np.pi * k / n), 0)], [0.0255, 0.0190], 1, 0.0) for k in range(n)]; cer = Tubo([(0.545 * np.sin(g), 0.545 * np.cos(g), 0) for g in np.linspace(0, 2 * np.pi, 37)], [0.042] * 37, 1, 0.0); moz = Tubo([(0, 0, -0.15), (0, 0, 0.15)], [0.085, 0.085], 1, 0.0)
    def f(p):
        x, y, z = p.T; q = np.hypot(x, y); a = np.arctan2(x, y); d = np.maximum(np.abs(q - 0.545) - 0.043, np.abs(z) - 0.036); d = np.hypot(np.maximum(np.abs(q - 0.545) - 0.034, 0), np.maximum(np.abs(z) - 0.028, 0)) + np.minimum(np.maximum(np.abs(q - 0.545) - 0.034, np.abs(z) - 0.028), 0) - 0.009
        giunta = np.abs(((a + 0.26) / (np.pi / 3) + 0.5) % 1 - 0.5) * (np.pi / 3) * q; d = np.maximum(d, -(giunta - 0.013 * np.clip(1 + d / 0.016, 0, 1))); nudo = np.zeros(len(p)); k = np.full(len(p), 9.0)
        for i, t in enumerate(T):
            if i == 7:
                continue
            m = t.presso(p, 0.05); s = np.full(len(p), 9.0); s[m] = capsula(p[m], t.p[0], t.p[1], 0.0265, 0.0190, None) * 0.98
            if i == 4:
                ta = _taglio_rotto(p, 0.31 * t.t[0], t.t[0], 421, 0.04); nudo = np.where((ta > s - 0.004) & (s < 0.02), 1.0, nudo); s = np.maximum(s, ta)
            k = np.minimum(k, s)
        moz_ = np.maximum(q - 0.078 - 0.020 * np.cos(np.clip(z / 0.15, -1, 1) * np.pi / 2), np.abs(z) - 0.140); moz_ = np.maximum(moz_, 0.034 - q); d = np.minimum(fondi(d, k, 0.008), moz_)
        d = d + 0.005 * (rumore(np.stack([np.cos(a) * 4, np.sin(a) * 4, z * 9], 1), 1.0, 422) - 0.5); ferro = np.hypot(np.maximum(np.abs(q - 0.594) - 0.004, 0), np.maximum(np.abs(z) - 0.034, 0)) - 0.0075; ferro = np.maximum(ferro, -(np.abs((a + 0.9 + np.pi) % (2 * np.pi) - np.pi) * q - 0.05)); fas = np.maximum(np.abs(q - 0.094) - 0.0135, np.abs(np.abs(z) - 0.098) - 0.017); ferro = np.minimum(ferro, fas)
        c = np.where(ferro < d, 1.0, 0.0); return np.minimum(d, ferro), {"gemma": nudo * (1 - c), "rupe": c, "resta": np.ones(len(p))}
    return stendi(scolpisci_fine(f, (-0.65, -0.65, -0.18), (0.65, 0.65, 0.18), 0.0095, 5000, luce=(0.012, 0.04, 0.12), largo=0.02, intera=60), T + [cer, moz])


def cassa():
    """Una cassa da carico larga 58 cm: assi inchiodate su un telaio, gli angoli fasciati di ferro (A = 0). Un'asse del coperchio è stata schiodata e lasciata di
    traverso: dentro è rimasta solo la paglia (G = 0)."""
    lx, ly, lz = 0.275, 0.222, 0.215; B = Assito(9, 0.35)
    for gx in (-1, 1):
        for gz in (-1, 1):
            B.asse((gx * (lx - 0.004), ly, gz * (lz - 0.004)), (0.027, ly - 0.004, 0.027), (0, 0, 0), None, 0.006)
    for g in (-1, 1):
        for k in range(3):
            B.asse((0.004 * g * (k - 1), 0.076 + 0.148 * k, g * lz), (lx + 0.004, 0.0742, 0.0135)); B.asse((g * lx, 0.076 + 0.148 * k, 0), (0.0135, 0.0742, lz + 0.004))
        B.asse((0, 0.224, g * (lz + 0.021)), (0.292, 0.026, 0.0125), (0, 0, 33 * g))                                  # la traversa in diagonale
    for k, z in enumerate((-0.176, -0.059, 0.059, 0.176)):
        if k != 2:
            B.asse((0.006 * (k - 1), 0.458, z), (0.300, 0.0140, 0.0586))
    B.asse((0.045, 0.492, 0.085), (0.296, 0.0135, 0.0560), (3, 24, -2.6), ((-0.27, 0, 0), (-1, 0.1, 0.3)))
    def f(p):
        x, y, z = p.T; d, nudo = B.misura(p); w = np.stack([x * 34, y * 9, z * 13], 1); pag = np.maximum(scatola(p, (0, 0.20, 0), (lx - 0.0075, 0.20, lz - 0.0075), 0.004), y - 0.385 - 0.050 * (rumore(w, 1.0, 431) - 0.4)); paglia = np.where(pag < d, 1.0, 0.0); d = np.minimum(d, pag)
        angolo = np.maximum(np.maximum(lx - 0.052 - np.abs(x), lz - 0.052 - np.abs(z)), np.minimum(np.abs(y - 0.050) - 0.034, np.abs(y - 0.394) - 0.034)); fer = np.maximum(scatola(p, (0, ly, 0), (lx + 0.0295, ly + 0.02, lz + 0.0295), 0.012), angolo); c = np.where(fer < d, 1.0, 0.0)
        return np.minimum(d, fer), {"gemma": np.maximum(nudo, paglia) * (1 - c), "rupe": c, "resta": np.ones(len(p))}
    return B.venatura(scolpisci_fine(f, (-0.40, -0.05, -0.36), (0.44, 0.60, 0.36), 0.0082, 5500, luce=(0.012, 0.04, 0.12), largo=0.03, intera=80))


def botte():
    """Un barile alto 86 cm: le doghe un po' ballate, il fondo incassato, i cerchi di ferro (A = 0), uno sceso di traverso; da una parte due doghe sono sfondate e si
    vede il buio di dentro. L'asse lungo y, da 0 a 0,86."""
    alta, n = 0.86, 17; caso = np.random.default_rng(17); mosso = caso.uniform(-0.0045, 0.0045, n); capo = caso.uniform(-0.011, 0.004, n)
    def f(p):
        x, y, z = p.T; q = np.hypot(x, z); a = np.arctan2(x, z); t = (y / alta - 0.5) * 2; r = 0.338 - 0.070 * t * t; k = (a * n / (2 * np.pi)) % n; i = np.minimum(k.astype(np.int64), n - 1); g = (0.5 - np.abs(k - i - 0.5)) * 2 * np.pi * r / n
        w = np.stack([np.cos(a) * 7, y * 1.3, np.sin(a) * 7], 1); rr = r + mosso[i] * liscio(0.0, 0.02, g) - 0.0105 * np.clip(1 - g / 0.0145, 0, 1) + 0.006 * (rumore(w, 1.0, 441) - 0.5); d = np.maximum((q - rr) * 0.96, np.abs(y - alta / 2) - alta / 2 - capo[i])
        fuga = 0.009 * np.clip(1 - np.abs((x + 0.045) % 0.115 - 0.0575) / 0.012, 0, 1); fondo = np.maximum(q - r + 0.036, alta / 2 - 0.052 - fuga - np.abs(y - alta / 2)); d = togli(d, fondo, 0.006)
        s = ((a - 0.75 + np.pi) % (2 * np.pi) - np.pi) * r; y0 = 0.41; alto = 0.075 + 0.165 * rumore(np.stack([a * 27, np.sign(y - y0) * 5, a * 0], 1), 1.0, 442); buco = np.maximum(np.abs(s + 0.018) - 0.066 - 0.014 * rumore(p, 13.0, 443), (np.abs(y - y0) - alto) * 0.62)
        scasso = np.maximum(buco, r - 0.040 - q); vano = np.maximum(ellissoide(p, (0.16, y0, 0.17), (0.17, 0.27, 0.17)), q - r + 0.034); nudo = np.where((-scasso > d - 0.005) & (q > r - 0.036), 1.0, 0.0); d = np.maximum(d, -np.minimum(scasso, vano)); fer = np.full(len(p), 9.0)
        for yc, sx, sz in ((0.070, 0, 0), (0.235, 0, 0), (0.655, 0.16, -0.10), (0.790, 0, 0)):
            fer = np.minimum(fer, np.maximum(np.abs(q - r - 0.0035) - 0.0085, np.abs(y - yc - sx * x - sz * z) - 0.0215))
        c = np.where(fer < d, 1.0, 0.0); return np.minimum(d, fer), {"gemma": nudo * (1 - c), "rupe": c, "resta": np.ones(len(p))}
    forma = scolpisci_fine(f, (-0.39, -0.04, -0.39), (0.39, 0.90, 0.39), 0.0080, 7500, luce=(0.018, 0.07, 0.24), largo=0.03, intera=80)
    return stendi(forma, [Tubo([(0, -0.02, 0), (0, alta / 2, 0), (0, alta + 0.02, 0)], [0.325, 0.338, 0.325], 1, 0.0)], assi=[(V(0, y, 0), V(0.279, 0.012, 0.280), np.eye(3)) for y in (0.052, alta - 0.052)])


# ------------------------------------------------------------------ la gabbia e l'edicola
def gabbia():
    """Una gabbia di ferro appesa, con lo sportello aperto e due sbarre forzate: chi c'era ne è uscito, chi c'è adesso no. Ossa in A = 0, il moccolo di cera in G = 0.
    L'origine è il gancio."""
    R = 0.355; y0, y1 = -1.70, -0.62; anelli_ = [(y0 + 0.03, 0.026), ((y0 + y1) / 2 + 0.05, 0.019), (y1, 0.024)]
    def sbarra(g, storta=0.0):
        s, c = np.sin(g), np.cos(g); r2 = R + 0.045 + storta; return [(R * s, y0, R * c), (r2 * s + 0.5 * storta * c, y0 + 0.36, r2 * c - 0.5 * storta * s), (r2 * s + 0.7 * storta * c, y0 + 0.74, r2 * c - 0.7 * storta * s), (R * s, y1, R * c), (0.72 * R * s, y1 + 0.155, 0.72 * R * c), (0.30 * R * s, y1 + 0.250, 0.30 * R * c), (0, y1 + 0.285, 0)]
    vie = [(2 * np.pi * k / 10, 0.0) for k in range(10) if k not in (0, 1)]; vie[3] = (vie[3][0] - 0.05, 0.075); vie[4] = (vie[4][0] + 0.06, 0.055); barre = [curva(sbarra(g, s), [0.0125] * 5 + [0.0120, 0.0120], 4) for g, s in vie]
    mezza = [curva(sbarra(2 * np.pi * k / 10)[3:], [0.0125, 0.0120, 0.0120, 0.0120], 4) for k in (0, 1)]
    def f(p):
        x, y, z = p.T; q = np.hypot(x, z); a = np.arctan2(x, z); d = np.full(len(p), 9.0)
        for h, sp in anelli_:
            gon = 0.045 if h == anelli_[1][0] else 0.0; an = np.hypot(np.maximum(np.abs(q - R - gon) - 0.0035, 0), np.maximum(np.abs(y - h) - sp + 0.004, 0)) - 0.0085
            if h == anelli_[1][0]:
                an = np.maximum(an, 0.30 - np.abs((a - 0.314 + np.pi) % (2 * np.pi) - np.pi))                          # davanti c'è la porta: l'anello di mezzo s'interrompe
            d = np.minimum(d, an)
        for pt, rg in barre + mezza:
            pa = np.array(pt); m = ((p > pa.min(0) - 0.11) & (p < pa.max(0) + 0.11)).all(1)
            if m.any():
                d[m] = np.minimum(d[m], catena(p[m], pt, rg))
        d = np.minimum(d, np.maximum(np.abs(y - y0 - 0.010) - 0.0115, q - R)); d = np.minimum(d, np.linalg.norm(p - V(0, y1 + 0.285, 0), axis=1) - 0.034); d = np.minimum(d, np.hypot(np.hypot(x, y - y1 - 0.345) - 0.036, z) - 0.0115)
        # lo sportello: gira attorno alla sbarra di destra e resta aperto
        gi = 0.70; w = (p - V(R * np.sin(gi), 0, R * np.cos(gi))) @ giro(1, np.degrees(gi) + 62); wx, wy, wz = w.T
        for k in range(3):
            d = np.minimum(d, capsula(w, V(0.012 + 0.130 * k, y0 + 0.10, 0), V(0.012 + 0.130 * k, y1 - 0.06, 0), 0.0115, 0.0115))
        for h in (y0 + 0.10, (y0 + y1) / 2, y1 - 0.06):
            d = np.minimum(d, scatola(w, (0.142, h, 0), (0.152, 0.017, 0.0095), 0.004))
        d = np.minimum(d, np.hypot(np.hypot(wx - 0.285, wy - (y0 + y1) / 2 + 0.045) - 0.030, wz - 0.012) - 0.0090)
        ferro = np.minimum(d, _anelli(p, [(0, 0.03, 0), (0, y1 + 0.40, 0)], 0.034, 0.0105, 0.030, 431)); osso = np.full(len(p), 9.0)
        w = _a_posto(p, (0.10, y0 + 0.105, 0.05), (-18, 38, 16)); m = np.linalg.norm(w, axis=1) < 0.24
        if m.any():
            r = _cranio_uomo(w[m], 0.95); osso[m] = r[0] if isinstance(r, tuple) else r
        for u, v, r, s in (((-0.22, y0 + 0.045, -0.10), (0.12, y0 + 0.050, -0.20), 0.0155, 1), ((-0.20, y0 + 0.050, -0.02), (0.02, y0 + 0.045, 0.24), 0.0140, 2), ((-0.02, y0 + 0.075, -0.24), (-0.10, y0 + 0.055, 0.12), 0.0130, 3)):
            osso = np.minimum(osso, _osso_lungo(p, u, v, r, s))
        cera, filo = _cero(p, -0.17, 0.17, y0 + 0.020, 0.075, 0.034, 5); cera = np.minimum(cera, filo); tutto = np.minimum(np.minimum(ferro, osso), cera); ru = 0.35 * liscio(0.35, 0.65, rumore(p, 6.0, 432))
        return tutto, {"gemma": np.where(cera < np.minimum(ferro, osso), 1.0, 0.0), "rupe": np.where((osso < ferro) & (osso < cera), 1.0, np.where(cera < ferro, 0.0, ru)), "resta": np.ones(len(p))}
    FIAMME["gabbia"] = [[-0.166, round(y0 + 0.020 + 0.075 + 0.014, 3), 0.17]]
    return scolpisci_fine(f, (-0.52, y0 - 0.04, -0.54), (0.66, 0.08, 0.72), 0.0066, 10000, luce=(0.010, 0.03, 0.09), largo=0.02, intera=80, peso_colori=0.5)


def _figurina(p):
    """Chi veglia sulla strada: una figuretta velata, senza volto, con le mani raccolte attorno a una ciotola."""
    x, y, z = p.T; a = np.arctan2(x, z); q = specchia(p); t = np.clip(y / 0.30, 0, 1); r = 0.098 - 0.052 * t ** 0.8 - 0.006 * np.sin(np.pi * t); d = np.maximum(ovale(p, (0, 0), r, r * 0.88) - (0.0065 * (1 - t) + 0.0015) * np.cos(9 * a + 5 * t), np.maximum(-y - 0.03, y - 0.30))
    velo = ellissoide(p, (0, 0.335, -0.004), (0.054, 0.066, 0.056)); velo = fondi(velo, capsula(q, V(0.020, 0.31, -0.014), V(0.072, 0.17, -0.012), 0.040, 0.030), 0.030); d = fondi(d, velo, 0.022); d = togli(d, ellissoide(p, (0, 0.328, 0.054), (0.030, 0.042, 0.032)), 0.008)
    d = fondi(d, catena(q, [(0.068, 0.235, 0.006), (0.074, 0.165, 0.040), (0.022, 0.158, 0.092)], [0.025, 0.026, 0.017], 0.01), 0.014); cio = np.maximum(np.linalg.norm(p - V(0, 0.190, 0.100), axis=1) - 0.038, y - 0.192); return np.minimum(d, np.maximum(cio, -(np.linalg.norm(p - V(0, 0.206, 0.100), axis=1) - 0.031)))


def edicola():
    """L'edicola di un crocicchio: un piedistallo col cerchio spezzato, la nicchia ad arco con la figuretta velata, il tetto di pietra a tegole con gli angoli
    all'insù, una ciotola di offerte e i ceri di chi passa."""
    def f(p):
        x, y, z = p.T; ax, az = np.abs(x), np.abs(z); d = scatola(p, (0, -0.02, 0), (0.56, 0.19, 0.52), 0.020); d = np.minimum(d, scatola(p, (0, 0.235, 0), (0.475, 0.080, 0.435), 0.018)); corpo = scatola(p, (0, 0.72, 0), (0.350, 0.430, 0.315), 0.014)
        pann = np.maximum(np.maximum(ax - 0.265, np.abs(y - 0.71) - 0.300), 0.293 - z); corpo = togli(corpo, pann, 0.006); fian = np.maximum(np.maximum(az - 0.225, np.abs(y - 0.71) - 0.300), 0.328 - ax); corpo = togli(corpo, fian, 0.006); d = np.minimum(d, corpo)
        d = np.minimum(d, scatola(p, (0, 1.155, 0), (0.435, 0.050, 0.395), 0.014)); d = np.minimum(d, scatola(p, (0, 1.105, 0), (0.390, 0.030, 0.352), 0.010)); casa = scatola(p, (0, 1.500, 0), (0.365, 0.320, 0.325), 0.012)
        arco_ = np.where(y > 1.485, np.hypot(x, y - 1.485) - 0.235, ax - 0.235); nic = np.maximum(np.maximum(arco_, 1.215 - y), -0.215 - z); casa = togli(casa, nic, 0.008); bordo = np.maximum(np.abs(np.where(y > 1.485, np.hypot(x, y - 1.485), ax) - 0.262) - 0.018, np.maximum(np.abs(z - 0.328) - 0.018, 1.205 - y)); d = np.minimum(np.minimum(d, casa), bordo)
        # il tetto: quattro falde concave, gli angoli che salgono, le tegole a file
        ux = (ax - 0.17) / 0.475; uz = az / 0.585; u = np.maximum(ux, uz); ang = np.clip(np.minimum(ux, uz), 0, 1.1); su = 1.835 + 0.375 * np.clip(1 - u, 0, 1) ** 1.55 + 0.115 * ang ** 5; fila = np.where(ux > uz, z, x); te = 0.0125 * np.cos(2 * np.pi * fila / 0.092); passo = 0.010 * ((u * 5.2) % 1.0)
        tet = np.maximum((y - su - te - passo) * 0.80, (su - 0.062 - y) * 0.80); tet = np.maximum(tet, (u - 1.0) * 0.475 + 0.012 * (rumore(p, 14.0, 441) - 0.5)); cre = np.abs(ux - uz) * 0.36; hip = np.maximum(np.hypot(cre, (y - su - 0.018) * 0.85) - 0.030, (u - 1.02) * 0.475); tet = np.minimum(tet, np.where(ax > 0.10, hip, 9.0)); d = np.minimum(d, tet)
        colmo = capsula(specchia(p), V(0, 2.235, 0), V(0.200, 2.240, 0), 0.043, 0.040); colmo = np.minimum(colmo, catena(specchia(p), [(0.19, 2.245, 0), (0.255, 2.285, 0), (0.262, 2.345, 0), (0.225, 2.360, 0)], [0.038, 0.033, 0.026, 0.020], 0.01)); goccia = (np.linalg.norm((p - V(0, 2.330, 0)) * V(1, 0.72, 1), axis=1) - 0.050); d = np.minimum(d, np.minimum(colmo, goccia))
        e, punto = _emblema(x, y - 0.73, 0.125); sol = np.where(z > 0.2, np.minimum(e, punto - 0.012), 9.0); d, _ = _incidi(d, sol, 0.0165, 0.022)
        for g in (-1, 1):
            m = (x * g > 0.25) & (y > 0.40) & (y < 1.02)
            if m.any():
                k = np.full(len(p), 9.0); k[m] = np.minimum(np.minimum(_glifo(z[m] * g, y[m] - 0.86, 2 if g > 0 else 5, 0.20), _glifo(z[m] * g, y[m] - 0.62, 0 if g > 0 else 6, 0.20)), 9.0); d, _ = _incidi(d, k, 0.0135, 0.018)
        d = _sbrecco(d, p, [((0.56, 0.16, 0.50), 0.10), ((-0.45, 0.31, 0.42), 0.07), ((0.42, 1.20, 0.38), 0.06), ((-0.56, 0.15, -0.30), 0.09), ((-0.36, 1.52, 0.33), 0.05)], 443); d = d + 0.010 * (rumore(p, 4.0, 444) - 0.5) + 0.005 * (rumore(p, 19.0, 445) - 0.5)
        return np.maximum(d, -y - 0.17), {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    def g(p):
        d = _figurina(p); return d, {"gemma": np.zeros(len(p)), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    def h(p):                                                                                                  # la ciotola con tre frutti secchi
        x, y, z = p.T; q = np.hypot(x, z); cio = np.maximum(np.linalg.norm((p - V(0, 0.075, 0)) * V(1, 1.15, 1), axis=1) - 0.088, y - 0.062); cio = np.maximum(cio, -(np.linalg.norm((p - V(0, 0.090, 0)) * V(1, 1.15, 1), axis=1) - 0.078)); cio = np.minimum(cio, np.maximum(np.abs(q - 0.036) - 0.010, np.abs(y - 0.004) - 0.012)); fr = np.full(len(p), 9.0)
        for a, r in ((0.3, 0.031), (2.4, 0.033), (4.4, 0.029)):
            fr = np.minimum(fr, np.linalg.norm(p - V(0.034 * np.cos(a), 0.052, 0.034 * np.sin(a)), axis=1) - r)
        fr = np.minimum(fr, np.linalg.norm(p - V(0, 0.092, 0), axis=1) - 0.030); return np.minimum(cio, fr), {"gemma": np.where(fr < cio, 1.0, 0.0), "rupe": np.zeros(len(p)), "resta": np.ones(len(p))}
    casa = scolpisci_fine(f, (-0.72, -0.20, -0.66), (0.72, 2.45, 0.66), 0.0128, 12000, luce=(0.02, 0.06, 0.18), largo=0.03, intera=200); figura = scolpisci_fine(g, (-0.13, -0.04, -0.12), (0.13, 0.42, 0.16), 0.0068, 2200, luce=(0.010, 0.03, 0.08), largo=0.02, intera=60); offerte = scolpisci_fine(h, (-0.11, -0.02, -0.11), (0.11, 0.14, 0.11), 0.0055, 900, luce=(0.008, 0.02, 0.06), largo=0.02, intera=40)
    return unisci(casa, _messa(figura, np.eye(3), (0.0, 1.215, -0.055), 1.05), _messa(offerte, giro(1, 20), (-0.30, 0.312, 0.33), 1.0))


FORME = {"ossa_bestia": ossa_bestia, "ossa_guerriero": ossa_guerriero, "carcassa": carcassa, "lapide_tonda": lapide_tonda, "lapide_tetto": lapide_tetto, "lapide_spezzata": lapide_spezzata, "lapide_rozza": lapide_rozza,
         "tumulo": tumulo, "ceri": ceri, "muta_tonda": muta_tonda, "muta_rozza": muta_rozza, "muta_bassa": muta_bassa, "picchetto": picchetto, "corda_tesa": corda_tesa, "pila_sassi": pila_sassi, "lama_vuota": lama_vuota, "lama_volto": lama_volto, "lama_rotta": lama_rotta, "lama_caduta": lama_caduta, "impronta_urlo": impronta_urlo, "impronta_riso": impronta_riso, "impronta_ira": impronta_ira, "impronta_pianto": impronta_pianto,
         "impronta_sonno": impronta_sonno, "viso_capitano": viso_capitano, "spada_soldato": spada_soldato, "spada_soldato_rotta": spada_soldato_rotta, "pietra_passo": pietra_passo, "runica_alta": runica_alta, "runica_forata": runica_forata, "runica_rotta": runica_rotta, "runica_cima": runica_cima,
         "spada_intera": spada_intera, "spada_moncone": spada_moncone, "spada_elsa": spada_elsa, "sciabola": sciabola,
         "colonna_alta": colonna_alta, "colonna_rotta": colonna_rotta, "colonna_bassa": colonna_bassa, "colonna_edera": colonna_edera, "fusto_caduto": fusto_caduto, "concio": concio, "arco": arco, "arco_edera": arco_edera,
         "ceppo": ceppo, "ascia": ascia, "palo": palo, "sassi": sassi, "lanterna": lanterna, "lancia": lancia, "scudo": scudo, "elmo": elmo,
         "spaventa_panni": spaventa_panni, "spaventa_legno": spaventa_legno, "carro": carro, "ruota": ruota, "cassa": cassa, "botte": botte, "gabbia": gabbia, "edicola": edicola,
         "albero_storto": albero_storto, "albero_fulmine": albero_fulmine, "albero_corda": albero_corda}


# ------------------------------------------------------------------ anteprima e file
def veduta(forma, yaw, su, lato=520, alto=None, pietra=(118, 104, 92), centro=None, misura=None, luce=(-0.55, 0.75, 0.45)):
    """Una vista ombreggiata (senza accendere il gioco): i triangoli si disegnano a gruppi di grandezza simile."""
    alto = alto or lato
    p, n, c, f = forma[:4]
    centro = (p.min(0) + p.max(0)) / 2 if centro is None else V(*centro)
    misura = misura or max(np.linalg.norm((p.max(0) - p.min(0))[[0, 2]]) / lato, (p.max(0) - p.min(0))[1] / alto) * 1.04
    a, b = np.radians(yaw), np.radians(su)
    guarda = -V(np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)); ds = np.cross(guarda, V(0, 1, 0)); ds /= np.linalg.norm(ds); up = np.cross(ds, guarda)
    q = (p - centro) / misura; x = q @ ds + lato / 2; y = alto / 2 - q @ up; z = q @ guarda
    L = ds * luce[0] + up * luce[1] - guarda * luce[2]; L /= np.linalg.norm(L)
    sole = np.clip(n @ L, 0, 1); cielo = 0.5 + 0.5 * n[:, 1]
    tono = (0.16 + 0.24 * cielo + 0.80 * sole) * (0.22 + 0.78 * c[:, 0] ** 1.2) * (1 + 0.30 * c[:, 2])
    base = np.array(pietra)[None] * c[:, 1:2] + np.array((205, 172, 120))[None] * (1 - c[:, 1:2]); base = base * c[:, 3:4] + np.array((60, 52, 50))[None] * (1 - c[:, 3:4])
    rgb = base * tono[:, None]
    prof = np.full(lato * alto, 1e9); im = np.zeros((lato * alto, 3)) + 30
    xx, yy = x[f], y[f]; det = (yy[:, 1] - yy[:, 2]) * (xx[:, 0] - xx[:, 2]) + (xx[:, 2] - xx[:, 1]) * (yy[:, 0] - yy[:, 2])
    x0, x1 = np.floor(xx.min(1)).astype(int), np.ceil(xx.max(1)).astype(int); y0, y1 = np.floor(yy.min(1)).astype(int), np.ceil(yy.max(1)).astype(int)
    vis = (np.abs(det) > 1e-9) & (x1 >= 0) & (y1 >= 0) & (x0 < lato) & (y0 < alto)
    classe = np.ceil(np.log2(np.maximum(np.maximum(x1 - x0, y1 - y0), 1))).astype(int)
    for k in np.unique(classe[vis]):
        o0 = np.where(vis & (classe == k))[0]; w = int((x1 - x0)[o0].max()) + 1; h = int((y1 - y0)[o0].max()) + 1
        t, X, Y, D, X0, Y0 = f[o0], xx[o0], yy[o0], det[o0], x0[o0], y0[o0]
        for j in range(h):
            for i in range(w):
                gx, gy = X0 + i, Y0 + j
                u = ((Y[:, 1] - Y[:, 2]) * (gx - X[:, 2]) + (X[:, 2] - X[:, 1]) * (gy - Y[:, 2])) / D
                v = ((Y[:, 2] - Y[:, 0]) * (gx - X[:, 2]) + (X[:, 0] - X[:, 2]) * (gy - Y[:, 2])) / D
                r = 1 - u - v; ok = (u >= -1e-3) & (v >= -1e-3) & (r >= -1e-3) & (gx >= 0) & (gx < lato) & (gy >= 0) & (gy < alto)
                if not ok.any():
                    continue
                o = np.where(ok)[0]; idx = gy[o] * lato + gx[o]; zz = u[o] * z[t[o, 0]] + v[o] * z[t[o, 1]] + r[o] * z[t[o, 2]]
                ordine = np.argsort(-zz); o, idx, zz = o[ordine], idx[ordine], zz[ordine]; m = zz < prof[idx]; o, idx, zz = o[m], idx[m], zz[m]
                prof[idx] = zz; im[idx] = u[o, None] * rgb[t[o, 0]] + v[o, None] * rgb[t[o, 1]] + r[o, None] * rgb[t[o, 2]]
    return np.clip(im, 0, 255).astype(np.uint8).reshape(alto, lato, 3)


def foto(dove, nome, forma, lato=520, viste=((25, 8), (-60, 12), (180, 10)), **voci):
    from PIL import Image
    os.makedirs(dove, exist_ok=True)
    Image.fromarray(np.concatenate([veduta(forma, a, b, lato, **voci) for a, b in viste], 1)).save(os.path.join(dove, nome + ".png"))


def leggi_glb(dove):
    """Le forme già scritte, con la loro venatura, per rifarne solo qualcuna."""
    with open(dove, "rb") as fh:
        dati = fh.read()
    lj = struct.unpack("<I", dati[12:16])[0]; g = json.loads(dati[20:20 + lj]); buf = dati[28 + lj:]
    def prendi(i):
        a = g["accessors"][i]; o = g["bufferViews"][a["bufferView"]]["byteOffset"]
        tipo, n = {5126: "<f4", 5121: np.uint8, 5123: "<u2"}[a["componentType"]], {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(buf, tipo, a["count"] * n, o).reshape(-1, n)
    fatte = {}
    for m in g["meshes"]:
        q = m["primitives"][0]; at = q["attributes"]
        forma = [prendi(at["POSITION"]).astype(float), prendi(at["NORMAL"]).astype(float), prendi(at["COLOR_0"]) / 255.0, prendi(q["indices"]).reshape(-1, 3).astype(np.int64)]
        if "TEXCOORD_0" in at:
            forma.append(prendi(at["TEXCOORD_0"]).astype(float))
        fatte[m["name"]] = tuple(forma)
    return fatte


def salda(forma):
    """Un punto solo dove ce n'erano due uguali, via i triangoli nulli e i doppioni: ne bastano una dozzina perché Godot rinunci ai livelli di dettaglio (l'arco si disegnava
    intero, quindicimila triangoli, anche a duecento metri). Chi ha la venatura tiene i punti doppi delle cuciture; l'edera, foglie staccate, resta com'è."""
    p, n, c, f = forma[:4]
    _, primo, dove = np.unique(np.round(p * 1e5).astype(np.int64), axis=0, return_index=True, return_inverse=True); dove = dove.ravel()
    rango = np.empty(len(primo), np.int64); rango[np.argsort(primo)] = np.arange(len(primo)); dove = rango[dove]; primo = np.sort(primo)       # nell'ordine di prima
    g = dove[f]; vivi = np.where((g[:, 0] != g[:, 1]) & (g[:, 1] != g[:, 2]) & (g[:, 0] != g[:, 2]))[0]
    verso = np.sign((g[vivi, 0] - g[vivi, 1]) * (g[vivi, 1] - g[vivi, 2]) * (g[vivi, 2] - g[vivi, 0]))
    _, uno, gruppo = np.unique(np.sort(g[vivi], 1), axis=0, return_index=True, return_inverse=True); somma = np.bincount(gruppo.ravel(), verso)
    vivi = vivi[np.sort(uno[somma != 0])]                                                                   # due facce schiena contro schiena non chiudono niente: via tutt'e due
    if len(forma) > 4:
        return p, n, c, f[vivi], forma[4]
    m = np.zeros((len(primo), 3)); np.add.at(m, dove, n); m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9)
    return p[primo], m, c[primo], g[vivi]


SENZA_PIEDE = ("arco_edera", "colonna_edera", "gabbia", "lanterna", "lancia", "elmo", "scudo", "ascia", "carro", "ruota", "cassa", "botte", "spaventa_legno", "spaventa_panni", "palo", "corda_tesa",
               "impronta_urlo", "impronta_riso", "impronta_ira", "impronta_pianto", "impronta_sonno", "viso_capitano")      # appesi, infissi, o messi di traverso


def piede(forma, maglia=0.18, alto=0.04, quanti=18):
    """Dove una forma tocca terra, per posarla sui pendii (Scenografia.posa): il punto più basso di ogni quadretto, se arriva a terra; di quelli, `quanti` ben sparsi."""
    p = forma[0]; q = np.round(p[:, (0, 2)] / maglia).astype(np.int64); ordine = np.lexsort((p[:, 1], q[:, 1], q[:, 0])); _, primo = np.unique(q[ordine], axis=0, return_index=True)
    b = p[ordine[primo]]; b = b[b[:, 1] < alto]
    if len(b) == 0:
        return None
    presi = [int(np.argmax(np.hypot(b[:, 0], b[:, 2])))]; lontano = np.full(len(b), 9e9)
    while len(presi) < min(quanti, len(b)):                                                                     # ogni volta il più lontano da quelli già presi
        lontano = np.minimum(lontano, np.hypot(*(b[:, (0, 2)] - b[presi[-1]][[0, 2]]).T)); presi.append(int(np.argmax(lontano)))
    return [[round(float(v), 3) for v in b[i]] for i in presi]


def appigli(forma, da=2.25, a=4.6, lontano=0.75, fra=0.24, quanti=64):
    """Dove si lega una striscia di stoffa a un albero: sotto i rami, staccato dal tronco, un punto ogni tanto."""
    p, n = forma[0], forma[1]; b = p[(n[:, 1] < -0.55) & (p[:, 1] > da) & (p[:, 1] < a) & (np.hypot(p[:, 0], p[:, 2]) > lontano)]
    presi = [int(np.argmin(b[:, 1]))]; d = np.full(len(b), 9e9)
    while len(presi) < quanti:
        d = np.minimum(d, np.linalg.norm(b - b[presi[-1]], axis=1)); k = int(np.argmax(d))
        if d[k] < fra:
            break
        presi.append(k)
    return [[round(float(v), 3) for v in b[i]] for i in presi]


def _una(chi):
    nome, dove, o = chi
    forme = _IN_USO["forme"]; tieni = os.path.join(o.tieni, nome + ".pkl") if o.tieni else ""
    if tieni and not o.rifai and os.path.exists(tieni):
        with open(tieni, "rb") as fh:
            forma, POSATOI[nome], FIAMME[nome] = pickle.load(fh)
    else:
        forma = forme[nome]()
        if tieni:
            os.makedirs(o.tieni, exist_ok=True)
            with open(tieni, "wb") as fh:
                pickle.dump((forma, POSATOI.get(nome), FIAMME.get(nome)), fh)
    p = forma[0]; print("%-18s %6d vertici %6d triangoli  da %s a %s  %s" % (nome, len(p), len(forma[3]), np.round(p.min(0), 2).tolist(), np.round(p.max(0), 2).tolist(), POSATOI.get(nome) or ""), flush=True)
    if dove:
        viste = tuple(tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")); vista = forma
        if o.centro:                                                                                              # da vicino: solo quel che sta nel cubo detto
            f = forma[3]; m = (np.abs(p - np.array([float(v) for v in o.centro.split(",")])) < o.largo / 2).all(1); f = f[m[f].any(1)]; usa = np.unique(f)
            nuovi = np.zeros(len(p), int); nuovi[usa] = np.arange(len(usa)); vista = (p[usa], forma[1][usa], forma[2][usa], nuovi[f])
        foto(dove, nome + ("_vicino" if o.centro else ""), vista, lato=o.lato, viste=viste)
    return forma, {"posatoi": POSATOI.get(nome), "fiamme": FIAMME.get(nome)}


_IN_USO = {}


def principale(forme, uscita, dati_in, senza_piede=(), legati=()):
    """Costruisce le forme (nome → funzione), le guarda, le scrive in un .glb coi punti annotati accanto. La usano anche i luoghi e i villaggi, ognuno col suo file (tools/effetti/luogo_*.py)."""
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default="", help="cartella delle anteprime"); a.add_argument("--uscita", default=uscita)
    a.add_argument("--insieme", type=int, default=2, help="quante forme per volta"); a.add_argument("--dentro", action="store_true", help="con --solo: rifà quelle dette dentro il file che c'è già")
    a.add_argument("--viste", default="25:8,-60:12,180:10", help="giro:su, … dell'anteprima (0 = di faccia)"); a.add_argument("--lato", type=int, default=560); a.add_argument("--centro", default="", help="x,y,z: l'anteprima da vicino, un cubo di --largo metri")
    a.add_argument("--largo", type=float, default=1.0); a.add_argument("--tieni", default="", help="cartella dove tenere le forme già costruite (e da dove riprenderle)"); a.add_argument("--rifai", action="store_true", help="con --tieni: le rifà")
    o = a.parse_args(); _IN_USO["forme"] = forme
    nomi = [x for x in o.solo.split(",") if x] or list(forme)
    nomi = [n for n in nomi if "edera" not in n] + [n for n in nomi if "edera" in n]; esce = []       # l'edera per ultima: sale sulla pietra già fatta
    for volta in ([n for n in nomi if "edera" not in n], [n for n in nomi if "edera" in n]):
        if volta:
            with multiprocessing.get_context("fork").Pool(min(o.insieme, len(volta))) as gruppo:
                fatte = gruppo.map(_una, [(n, o.foto, o) for n in volta], 1)
            FATTE.update({n: x[0] for n, x in zip(volta, fatte)}); esce += fatte
    if o.solo and not o.dentro:
        return
    prima = leggi_glb(o.uscita) if o.dentro and os.path.exists(o.uscita) else {}
    dati = json.load(open(dati_in)) if o.dentro and os.path.exists(dati_in) else {}
    for n, (forma, punti) in zip(nomi, esce):
        prima[n] = forma
        for k, v in punti.items():
            dati.setdefault(k, {}).pop(n, None)
            if v:
                dati[k][n] = v
    prima = {n: prima[n] if "edera" in n else _finita(prima[n]) for n in forme if n in prima}
    scrivi_glb(o.uscita, prima)
    dati["piede"] = {n: piede(x) for n, x in prima.items() if n not in senza_piede}
    dati["appigli"] = {n: appigli(prima[n]) for n in legati if n in prima}
    if o.uscita == uscita:
        with open(dati_in, "w") as fh:
            json.dump({k: {n: v[n] for n in forme if n in v} for k, v in dati.items()}, fh, separators=(",", ":"))
    print("scritto", os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB,", sum(len(x[3]) for x in prima.values()), "triangoli")


if __name__ == "__main__":
    principale(FORME, USCITA, DATI, SENZA_PIEDE, ("albero_corda",))
