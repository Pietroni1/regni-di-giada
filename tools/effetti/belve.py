"""Bestie scolpite: rifà la mesh di una specie dentro client/assets/modelli/mostri.glb, attorno allo scheletro che c'è già.

    python3 tools/effetti/belve.py --solo lupo                            # rifà il lupo nel file (2-5 minuti, 2 GB: mai più di due insieme)
    python3 tools/effetti/belve.py --solo lupo --prova --foto cartella    # non scrive nulla: tre fogli da guardare (corpo, testa, da lontano)
    python3 tools/effetti/belve.py --solo lupo --bozza --foto cartella    # la forma prima di togliere triangoli, un minuto e mezzo: per provare
    python3 tools/effetti/belve.py                                        # tutte quelle di SPECIE. Con OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1
    poi, sempre: python3 tools/gesti/bestie.py · npm run --silent godot:dati · tools/banco/importa.sh

Nel file cambiano solo la mesh di quella specie e, se ha la mandibola, il suo osso `jaw` (in coda allo scheletro): nodi, altre ossa, posa di riposo e altre
specie restano uguali byte per byte, e la riga «cambiati: …» lo dice. Tocca anche godot/modelli/mostri.glb.import (vedi `livelli_lontani`). Gli attrezzi
(volumi, griglia, semplificazione) stanno in belve_rete.py.

Una bestia è una somma di volumi (la carne) su cui crescono le ciocche. Le ciocche non si mettono una per una: si danno delle GUIDE, poche righe che dicono
qui il pelo va di là, è lungo tanto, si stacca tanto, è di questo colore; in mezzo si sfuma. Da lì si ricava la pelle su una griglia fine (800 mila triangoli),
se ne tolgono quasi tutti dove la forma è piatta, e normali, pieghe, ombre, verso del pelo e pesi delle ossa si leggono dalle formule.

COME SI FA UNA SPECIE NUOVA (lo sciacallo, l'orso…): una funzione come `lupo(b)`, e il suo nome nel dizionario SPECIE, qui o in un file belve_<gruppo>.py (li
raccoglie `raccogli`; da lì si importa: `from belve import Bestia, testa_di_canide, trasporta, …`). Una specie che nel file non c'è si scrive
`'volpe': (volpe, 'sciacallo')`: nasce copiando scheletro, passo, corsa e gesti dello sciacallo (`Glb.nuova_specie`), poi ha la mesh sua.
  1. Le ossa. `b.o` dice dove stanno a riposo: tutto si appoggia lì (`b.o['leg_fL_up']`…), non a numeri inventati. Le misure sono metri, il muso va verso
     +z, y in alto, x positiva è la sua sinistra; si disegna la parte sinistra, l'altra è lo specchio.
  2. La carne in `b.corpo`: `busto` (il profilo: per ogni z cima, fondo e mezza larghezza), `zampa_davanti`, `zampa_dietro` (k = quanto grossa, muscoli),
     `piede` (rende dove spuntano gli artigli) e `artigli`, un Tronco per il collo, un Tubo per la coda, con un cono fino in punta. L'ultima lettera del nome
     del gruppo ('spallaS', 'gambaS', 'cosciaS', 'stincoS', 'piedeS', 'coda', 'testa'…) dice ai pesi a che ossa va: S diventa D nello specchio.
  3. La testa in uno spazio suo (`Locale`: muso verso +z, origine sull'osso, una testa lunga 38 cm). Per un canide basta `testa_di_canide`, e la tabella
     `piega` la fa lunga e fina o corta e quadrata; per orso, tigre, cinghiale e scimmia se ne scrive una nuova sul suo esempio: cranio e muso in `b.corpo`,
     mandibola in `b.bocca` (un corpo a parte che gira su `b.cerniera`), occhi, denti, `b.cura` dove servono più triangoli, `b.vietate` dove niente pelo.
     Senza `b.bocca` niente osso `jaw`, e va bene lo stesso.
  4. Il pelo in `b.guide`: si parte da quelle di un'altra specie con `trasporta` (seguono le ossa) e si ritoccano. Lunga 0 = lì niente ciocche, ma il verso e
     il tono servono lo stesso: li usa lo shader per dipingere. Ciò che le guide non fanno (cresta, ciuffi nelle orecchie, punta della coda) in `b.ciocche`.
  5. `--bozza --foto` finché la sagoma è giusta, poi la passata intera, poi Godot: il giudizio si dà lì, a 9 metri e in movimento.
  6. I gesti: bestie.py misura la mesh nuova (dove poggia, dove morde) e scrive la bocca (`fauci=[(quando, gradi)…]` in GESTI, `FAUCI` per passo e corsa).
  7. Le orecchie, se si devono muovere: i loro volumi nel gruppo 'orecchio' e `ossa_orecchie(b, L, radice, cima)`; il movimento lo scrive tools/gesti/orecchie.py.
  8. Quello che porta addosso (placche, cinghie, una lancia) è fatto di `b.pezzo`: il ferro rigido su un osso solo, il cuoio con `osso=None`, che segue la pelle.
     Le ciocche nate lì attorno lo bucano da sotto: `b.vietate` attorno, e via quelle che ci passano sotto (`scopri` in belve_cinghiali.py).
  9. I colori: le ricette in godot/script/mostri.gd (BESTIE). `criniera` e `ventre` contano più di prima, `punte` stacca le ciocche una dall'altra (serve alle
     bestie nere), `faccia` è la pelle nuda. Si guardano tutte le varianti della specie, anche quelle senza ricetta.

TRAPPOLE (ognuna è costata una passata)
  - Un particolare vuole tre passi di griglia nel punto più sottile: 15 mm sul corpo (`b.passo` 5 mm), 7 mm sulla testa (lì il passo è la metà).
  - L'ordine conta: si scava dopo aver aggiunto, e quello che sta sulla pelle (palpebre, labbra, cicatrici) si porta con `L.su`, che la cerca dov'è adesso.
  - Una ciocca più corta di due volte la sua larghezza è un bozzo (non nasce); una che gira attorno a un orlo è un ricciolo (si stacca e ricade); una che
    scavalca il gomito e segue la pelle, quando la zampa si piega è un anello (resta con la sua radice). `alza` alto di fianco fa un riccio di mare: ritto solo in cima.
  - Lame coi bordi a filo escono a denti di sega: la sezione è ovale, lo spigolo che prende luce sta in mezzo. Più lunghe di sei volte la larghezza sono fili
    che pendono: `cresce` le accorcia da sé.
  - Una normale sola su un orlo o in un solco ombreggia a macchie scure, come buchini: `spigoli` (belve_rete.py) sdoppia il punto dove la rete piega più di 100
    gradi, e `assesta` non riporta sulla formula i punti che così ribalterebbero un triangolo. È quello che fa leggere le ciocche una per una. Ne restano un migliaio
    girate al contrario, e da vicino qualcuna è un rombo nero: `b.concordi = 85, 70, 55, 42, 30, 20` apre anche quelle, con un decimo di punti in più.
  - Quei punti doppi fermano i livelli di dettaglio di Godot al primo, e dalle foto non si vede: le copie devono avere le stesse UV e l'importazione l'angolo di
    fusione a 180 gradi e niente tangenti. Ci pensa l'attrezzo; `tools/banco/bestie.sh` controlla (riga «scolpita: …»).
  - Li fermano anche i bordi aperti, che Godot non tocca: ciò che la bestia porta addosso si chiude pure dove nessuno guarda. Un dente o una borchia aperti alla
    radice costano pochi triangoli, ma li costano fino in fondo al prato.
  - Una guida con `lunga` 0 vuol dire «niente pelo» anche tutt'attorno (la groppa del cinghiale, vicino alla coda, restava nuda): lì le ciocche si mettono a mano, in
    coda a `b.ciocche`, che le altre non si spostano. E nessuna deve finire sotto terra: a riposo la zampa più bassa sta a zero.
  - Il pelo raso (sciacallo, zampe) non si fa con le ciocche: corte e distese sono verruche. Pelle liscia, che lo shader dipinge a pennellate, e poche ciocche lunghe
    e fitte dove la sagoma le vuole (collo, dorso, coda), con `b.corta` a 2,3-2,6.
  - Due colori vicini con l'orlo netto (il dorso e la conca di un orecchio) le guide li mescolano: `b.tinta`.
  - Un muso più stretto di quello del lupo si tira dietro i denti: i ferini bucano il labbro (`dentro` in `testa_di_canide`).
  - Dove lo scavo della bocca passa a meno di 5 mm da un solco di fuori (sopra il labbro) la parete si buca e si vede dentro: da vicino e di tre quarti, sennò sfugge.
    Uno spessore in più da dentro (la «gengiva» in belve_cinghiali.py) e la volta del palato più bassa.
  - Occhi piccoli e dentro: la palla sta 2 mm sotto la pelle; pupilla e iride le dipinge lo shader attorno allo sguardo (`verso` dei loro punti).
  - Sotto i 20 mila triangoli le ciocche si mangiano: 28-30 mila sono 23-25 mila vertici (con gli spigoli sdoppiati) e 1,6 MB nel file.
  - Il pelo nasce a caso ma sempre uguale (`b.seme`): cambiare di una guida solo `lunga` e `alza` lascia le ciocche dov'erano; cambiare `passo`, `larga`, `b.vietate`
    o la carne le rimescola tutte, e i difetti trovati a occhio vanno ricercati da capo.

I dati di ogni vertice (li legge godot/shader/bestia.gdshaderinc): UV.x casella della parte, UV.y piega (0,5 = piano), UV2.x tono del mantello (0 criniera, 0,5
pelo, 1 ventre), UV2.y luce, COLOR.rgb verso del pelo (0,5 + 0,5 v), COLOR.a quanto si è in punta (0,5 = pelle nuda, 1 = punta), quattro ossa al più.
"""
import argparse
import json
import sys
import time
from pathlib import Path

import numpy as np

QUI = Path(__file__).resolve()
sys.path.insert(0, str(QUI.parent))
sys.path.insert(0, str(QUI.parents[1] / 'gesti'))
from belve_rete import (V, Lama, Palla, Posta, Specchio, Taglio, Tronco, Tubo, Volumi, appoggia, assesta, curva, disegna, giro, liscio, normali_di, presta, semplifica,  # noqa: E402
                        spiana, spigoli, superficie, tavola, tieni_grandi, unito, vicino)
from bestie_glb import Glb  # noqa: E402

FILE = QUI.parents[2] / 'client/assets/modelli/mostri.glb'
IMPORTA = QUI.parents[2] / 'godot/modelli/mostri.glb.import'
PELO, VENTRE, SCURO, OCCHI, ZANNE, CRINIERA, INTERNO, FACCIA, CRISTALLO, METALLO, ARTIGLI = range(11)


class Bestia:
    """Una specie mentre la si scolpisce. `o`: dove stanno le ossa a riposo (nome → punto). `corpo` e `bocca` (la mandibola) sono volumi; `pezzi` i corpi a
    parte coi bordi netti (occhi, denti, artigli); `guide` il pelo; `testa` lo spazio suo della testa; `ossicini` le ossa in più, oltre alla mandibola: per ora le
    orecchie, (nome, padre, perno, verso, quanto è lunga): comandano ciò che sta nel gruppo 'orecchio' dalla loro parte, sempre di più verso la punta. `corta`: sotto
    quante volte la sua larghezza una ciocca non nasce (chi ha il pelo raso ne vuole poche e vere: 2,6). `tinta(punti, toni)` ritocca
    il tono del mantello dove le guide, che sfumano, non bastano: la conca chiara di un orecchio dal dorso nero. `inguine` (metri, 0 = no): dove la coscia nuda
    si attacca al fianco la pelle resta al tronco, sfumata per tanto; senza, in corsa le spunta un corno sopra l'anca (sotto il pelo del lupo non si vede)."""
    def __init__(self, nome, glb):
        self.nome, self.glb = nome, glb; self.o = self.ossa_di(nome); self.cura = []
        self.corpo, self.bocca, self.pezzi, self.guide, self.guide_bocca, self.vietate = Volumi(), Volumi(), [], [], [], []
        self.testa = None; self.seme = 7; self.triangoli = 27000; self.passo = .0050; self.vento = .22; self.corta = 1.9; self.bozza = False
        self.ossicini, self.orecchie_nude, self.tinta, self.inguine = [], np.bool_(False), None, 0.0

    briciole = 60           # le isole più piccole di così (triangoli della griglia) si buttano: sono punte di pelo staccate dalla loro ciocca
    muscoli = None          # pelo raso: quanto la luce dipinta segna i solchi fra un muscolo e l'altro (funzione dei punti, 0…1)
    pesi = None             # chi non sta come un quadrupede dà la sua funzione dei pesi, al posto di `pesi_quadrupede` (le scimmie: la schiena quasi ritta, il sacco della gola)
    tono_min = 0.0          # fin dove scende il tono: l'orlo di una faccia nuda lo vuole sotto zero, sennò lo shader, che lo muove di un quarto, lo sfrangia
    concordi = ()           # gradi, dal più largo: dove la normale di un punto guarda dall'altra parte di una sua faccia lo spigolo si apre, finché vanno d'accordo

    def ossa_di(self, nome):
        """Dove stanno a riposo le ossa di una specie: nome → punto."""
        sk = self.glb.scheletro(nome + '_scheletro'); g = sk.globali(sk.t0[None], sk.r0[None], sk.s0[None])[0]
        return {n: g[i, :3, 3].copy() for n, i in sk.indice.items()}

    def pezzo(self, rete, parte, osso, tono=.5, verso=(0, 0, -1), piega=.1, luce=.95):
        """Un corpo a parte: (punti, normali, triangoli), di che colore, a che osso è attaccato (None = segue la pelle che ha sotto: una cinghia). `verso`: per un
        occhio è lo sguardo. `piega` e `luce`: uno per tutti o uno per punto (l'orlo consumato di una placca, il fondo di un'ammaccatura)."""
        self.pezzi.append((*rete, parte, osso, tono, V(*verso), piega, luce))


# ------------------------------------------------------------------ corpi a parte: poligoni messi uno per uno
def punta(punti, raggi, lati=6, piatto=1.0, su=(0, 1, 0)):
    """Un dente, un artiglio: tubo lungo una curva che finisce a punta. Il primo raggio è quello della radice (resta aperta: sta dentro la carne)."""
    p = np.asarray(punti, float); r = np.asarray(raggi, float); tg = unito(np.gradient(p, axis=0)); a = np.linspace(0, 2 * np.pi, lati, endpoint=False)
    P, N = [], []
    for i in range(len(p) - 1):
        l = unito(np.cross(V(*su), tg[i])) if abs(tg[i] @ unito(V(*su))) < .98 else V(1, 0, 0); h = np.cross(tg[i], l)
        d = np.cos(a)[:, None] * l * piatto + np.sin(a)[:, None] * h
        k = (r[i] - r[min(i + 1, len(r) - 1)]) / max(np.linalg.norm(p[min(i + 1, len(p) - 1)] - p[i]), 1e-6)
        P.append(p[i] + d * r[i]); N.append(unito(unito(np.cos(a)[:, None] * l / piatto + np.sin(a)[:, None] * h) + tg[i] * k))
    P.append(p[-1:]); N.append(tg[-1:]); P, N = np.concatenate(P), np.concatenate(N); T = []
    for i in range(len(p) - 2):
        for j in range(lati):
            q = (j + 1) % lati; T += [(i * lati + j, i * lati + q, (i + 1) * lati + q), (i * lati + j, (i + 1) * lati + q, (i + 1) * lati + j)]
    f = (len(p) - 2) * lati; T += [(f + j, f + (j + 1) % lati, len(P) - 1) for j in range(lati)]
    T = np.array(T); n = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    if (n * N[T].sum(1)).sum() < 0:
        T = T[:, ::-1]
    return P, N, T


def cupola(c, verso, r, quanto=100.0, giri=5, lati=12, piatto=1.0):
    """La parte di una palla che si vede (un occhio): centro, verso, raggio, quanti gradi dalla cima."""
    n = unito(V(*verso)); u = unito(np.cross(n, V(0, 1, .01))); w = np.cross(n, u)
    P = [n[None]]
    for i in range(1, giri + 1):
        a = np.radians(quanto) * i / giri; b = np.linspace(0, 2 * np.pi, lati, endpoint=False) + (i % 2) * np.pi / lati
        P.append(np.cos(a) * n + np.sin(a) * (np.cos(b)[:, None] * u + np.sin(b)[:, None] * w))
    N = np.concatenate(P); T = [(0, 1 + j, 1 + (j + 1) % lati) for j in range(lati)]
    for i in range(giri - 1):
        for j in range(lati):
            a, b = 1 + i * lati + j, 1 + i * lati + (j + 1) % lati; k = (i % 2); c0 = 1 + (i + 1) * lati
            e, f = c0 + j, c0 + (j + 1) % lati
            T += [(a, e, f), (a, f, b)]
    T = np.array(T); P = V(*c) + (N * r - (N @ n)[:, None] * n * r * (1 - piatto))
    m = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    return P, N, np.where(((m * N[T].mean(1)).sum(1) < 0)[:, None], T[:, ::-1], T)


def specchio_rete(r):
    P, N, T = r
    return P * V(-1, 1, 1), N * V(-1, 1, 1), T[:, ::-1]


# ------------------------------------------------------------------ le parti
def busto(v, righe, quadro=2.0):
    v.piu(Tronco(righe, quadro), 0, PELO, 'busto')


def zampa_davanti(v, spalla, gomito, polso, dita, k=1.0, muscoli=1.0):
    """La zampa davanti (sinistra, e l'altra allo specchio): scapola, spalla, gomito che sporge indietro, avambraccio che si assottiglia, polso, pastoia."""
    s, g, p, d = V(*spalla), V(*gomito), V(*polso), V(*dita)
    m = muscoli
    v.piu(Palla(s + V(-.014, .055, -.055) * k, V(.050 * m, .150, .078 * m) * k, giro(0, 24)), .040 * k, PELO, 'spallaS', due=True)        # scapola
    v.piu(Palla(s + V(.006, -.050, .050) * k, V(.050 * m, .100, .076 * m) * k, giro(0, -18)), .050 * k, PELO, 'spallaS', due=True)      # punta della spalla
    v.piu(Palla((s * .42 + g * .58) + V(.008, .025, -.052) * k, V(.046 * m, .130, .066 * m) * k, giro(0, 14)), .030 * k, PELO, 'spallaS', due=True)   # tricipite
    v.piu(Tubo([s + V(.006, -.08, .02) * k, g + V(.002, .03, -.004) * k, g + V(0, -.055, .006) * k], np.array([.062 * m, .056 * m, .050]) * k), .030 * k, PELO, 'gambaS', due=True)
    v.piu(Palla(g + V(.002, .016, -.047) * k, V(.022, .036, .024) * k), .022 * k, PELO, 'gambaS', due=True)                              # punta del gomito
    mz = g * .5 + p * .5
    v.piu(Tubo([g + V(.002, -.01, .008) * k, g * .72 + p * .28 + V(.004, 0, .010) * k, mz + V(0, 0, .004) * k, p + V(0, .03, 0) * k, p],
               np.array([.055, .049 * m, .040, .034, .035]) * k, (1.10, 1, 1), n=8), .020 * k, PELO, 'gambaS', due=True)                 # avambraccio
    v.piu(Palla(p + V(0, .008, .006) * k, V(.034, .036, .032) * k), .016 * k, PELO, 'piedeS', due=True)                                   # polso
    v.piu(Tubo([p, p * .5 + d * .5 + V(0, .006, .002) * k, d + V(0, .026, -.018) * k], np.array([.033, .035, .042]) * k, (.88, 1, 1)), .016 * k, PELO, 'piedeS', due=True)


def zampa_dietro(v, anca, ginocchio, garretto, dita, k=1.0, muscoli=1.0):
    """La zampa dietro: coscia a goccia, ginocchio, polpaccio, tendine col solco davanti, garretto che sporge indietro, metatarso."""
    a, g, t, d = V(*anca), V(*ginocchio), V(*garretto), V(*dita)
    m = muscoli
    v.piu(Palla(a + V(-.018, -.030, -.010) * k, V(.066 * m, .125, .125 * m) * k, giro(0, 20)), .040 * k, PELO, 'cosciaS', due=True)      # natica
    v.piu(Palla(a * .42 + g * .58 + V(.010, .038, .010) * k, V(.062 * m, .168, .088 * m) * k, giro(0, -22)), .034 * k, PELO, 'cosciaS', due=True)   # davanti della coscia
    v.piu(Palla(a * .40 + g * .60 + V(.006, .016, -.085) * k, V(.050 * m, .160, .064 * m) * k, giro(0, 2)), .034 * k, PELO, 'cosciaS', due=True)   # dietro della coscia
    v.piu(Palla(g + V(.002, .006, .010) * k, V(.042, .048, .040) * k), .030 * k, PELO, 'stincoS', due=True)                               # ginocchio
    u = lambda q: g * (1 - q) + t * q
    v.piu(Tubo([g + V(0, -.01, -.004) * k, u(.30), u(.62), u(.9), t], np.array([.053 * m, .047, .036, .029, .030]) * k, (1.08, 1, 1), n=8), .022 * k, PELO, 'stincoS', due=True)
    v.piu(Palla(u(.25) + V(.002, .026, -.040) * k, V(.036 * m, .112, .038 * m) * k, giro(0, 40)), .036 * k, PELO, 'stincoS', due=True)    # polpaccio
    c = t + V(0, .024, -.034) * k
    v.piu(Tubo([u(.48) + V(0, .010, -.040) * k, u(.78) + V(0, .018, -.034) * k, c], np.array([.020, .0165, .018]) * k), .018 * k, PELO, 'stincoS', due=True)   # tendine
    v.piu(Palla(c, V(.021, .024, .020) * k), .014 * k, PELO, 'piedeS', due=True)                                                         # punta del garretto
    v.piu(Palla(t + V(0, -.004, .002) * k, V(.031, .037, .032) * k), .016 * k, PELO, 'piedeS', due=True)
    v.piu(Tubo([t, t * .5 + d * .5 + V(0, .004, -.004) * k, d + V(0, .028, -.018) * k], np.array([.030, .029, .038]) * k, (.95, 1, 1)), .014 * k, PELO, 'piedeS', due=True)


def piede(v, d, largo, lungo, alto, gruppo='piedeS', k=1.0):
    """Il piede: quattro dita grosse con la nocca alta e i solchi in mezzo, i cuscinetti sotto. Rende dove spuntano gli artigli: [(punto, verso)]."""
    d = V(*d)
    v.piu(Palla(d + V(0, alto * .14, -lungo * .08), V(largo * .42, alto * .56, lungo * .36)), .016 * k, PELO, gruppo, due=True)
    artigli = []
    for x, z, g, q in ((-.33, .24, -14, .92), (-.115, .36, -4, 1.0), (.115, .36, 4, 1.0), (.33, .24, 14, .92)):
        R = giro(1, g); r = largo * .150 * q
        n = d + V(x * largo, alto * .10, z * lungo * .62)                                  # la nocca, alta
        v.piu(Palla(n, V(r * 1.04, alto * .42 * q, lungo * .20), R @ giro(0, 24)), .0055 * k, PELO, gruppo, due=True)
        t = n + R @ V(0, 0, lungo * .15); t[1] = r * .86
        v.piu(Palla(t, V(r * .96, r * .90, lungo * .125), R @ giro(0, 10)), .005 * k, PELO, gruppo, due=True)
        artigli.append((t + R @ V(0, r * .20, lungo * .085), R @ unito(V(0, -.22, 1.0))))
        v.piu(Palla(t + V(0, -r * .50, 0), V(r * .62, r * .42, lungo * .085), R), .003 * k, SCURO, gruppo, due=True)
    v.piu(Palla(V(d[0], alto * .13, d[2] - lungo * .02), V(largo * .27, alto * .17, lungo * .17)), .004 * k, SCURO, gruppo, due=True)
    return artigli


# ------------------------------------------------------------------ la testa di un canide
class Locale:
    """Uno spazio suo per disegnare una parte (la testa: muso verso +z, origine sull'osso) e metterla al suo posto girata e ingrandita. `piega` ne cambia le
    proporzioni senza ridisegnarla: righe (z, dove va quella z, quanto più larga, quanto più alta), così lo stesso muso è corto e quadrato o lungo e fino."""
    def __init__(self, gira, dove, k=1.0, piega=None):
        self.R, self.o, self.k = np.asarray(gira, float), V(*dove), k; self.t = np.array(piega or [(0, 0, 1, 1), (1, 1, 1, 1)], float); self.dritta = piega is None

    def storce(self, p):
        p = np.asarray(p, float); t = self.t; z = p[..., 2]; k = np.clip(z, t[0, 0], t[-1, 0])
        return np.stack([p[..., 0] * np.interp(k, t[:, 0], t[:, 2]), p[..., 1] * np.interp(k, t[:, 0], t[:, 3]), np.interp(k, t[:, 0], t[:, 1]) + z - k], -1)

    def raddrizza(self, p):
        """Il contrario di `storce`."""
        p = np.asarray(p, float); t = self.t; z = p[..., 2]; k = np.clip(z, t[0, 1], t[-1, 1]); q = np.interp(k, t[:, 1], t[:, 0])
        return np.stack([p[..., 0] / np.interp(q, t[:, 0], t[:, 2]), p[..., 1] / np.interp(q, t[:, 0], t[:, 3]), q + z - k], -1)

    def __call__(self, p):
        return self.storce(p) * self.k @ self.R.T + self.o

    def _qui(self, forma):
        return forma if self.dritta else forma.mossa(self.storce)

    def verso(self, d):
        return np.asarray(d, float) @ self.R.T

    def su(self, v, punti, alza=0.0):
        """Punti messi a occhio, portati sulla pelle di `v` e alzati di tanto: (punti, normali), sempre nello spazio della parte."""
        p, n = appoggia(v, self(np.atleast_2d(punti)), np.asarray(alza, float) * self.k)
        return self.raddrizza((p - self.o) @ self.R / self.k), n @ self.R

    def piu(self, v, forma, k=0.0, parte=PELO, gruppo='testa', due=False):
        forma = self._qui(forma); v.piu(Posta(forma, self.R, self.o, self.k), k * self.k, parte, gruppo)
        if due:
            v.piu(Posta(Specchio(forma), self.R, self.o, self.k), k * self.k, parte, gruppo)

    def meno(self, v, forma, k=0.0, parte=None, gruppo='testa', due=False):
        forma = self._qui(forma); v.meno(Posta(forma, self.R, self.o, self.k), k * self.k, parte, gruppo)
        if due:
            v.meno(Posta(Specchio(forma), self.R, self.o, self.k), k * self.k, parte, gruppo)


def testa_canide(v, m, L, orecchie=1.0):
    """Testa di lupo nel suo spazio `L` (metri di una testa lunga 38 cm): v riceve cranio e muso, m la mandibola (un corpo a parte: gira sull'osso `jaw`)."""
    # il profilo: nuca, fronte, arcata, salto, canna quasi in piano, naso
    L.piu(v, Tronco([(-.045, .062, -.030, .046, 0, 2.2), (-.010, .092, -.050, .071, 0, 2.2), (.040, .110, -.058, .083, 0, 2.3), (.090, .113, -.058, .085, 0, 2.4), (.135, .107, -.057, .083, 0, 2.5),
                     (.170, .096, -.054, .076, 0, 2.5), (.193, .083, -.051, .066, 0, 2.5), (.214, .066, -.049, .0540, 0, 2.6), (.240, .058, -.048, .0475, -.06, 2.9), (.285, .055, -.047, .0445, -.10, 3.0),
                     (.328, .052, -.042, .0420, -.12, 3.0), (.348, .047, -.032, .0380, -.08, 2.8), (.366, .036, -.012, .0270, 0, 2.4)], 2.5), .050)
    L.piu(v, Tubo([(0, .074, .186), (0, .053, .232), (0, .045, .290), (0, .041, .345)], [.022, .0170, .0158, .0150], (.66, 1, 1), n=6), .010)          # canna
    L.piu(v, Palla((.054, -.010, .108), (.038, .048, .066)), .034, due=True)                                           # guancia
    L.meno(v, Palla((.066, .010, .268), (.026, .018, .046), giro(1, -8)), .016, due=True)                              # il cavo davanti all'occhio
    L.piu(v, Palla((.029, -.018, .334), (.0150, .0240, .0260)), .014, due=True)                                        # il rilievo del canino
    # l'occhio: incavo, palpebre a mandorla, arcata severa che scende verso il naso e gli fa ombra
    e, n = L.su(v, [(.052, .058, .199)]); e, n = e[0], n[0]
    lungo = unito(np.cross(n, np.cross(V(.60, .42, -.68), n))); alto = np.cross(n, lungo); alto *= np.sign(alto[1])
    w, h = .0245, .0155
    sul = lambda a: e + lungo * (np.asarray(a, float)[:, :1] * w) + alto * (np.asarray(a, float)[:, 1:] * h)
    L.meno(v, Palla(e + n * .003, (.0300, .0190, .0125), np.stack([lungo, alto, n], 1)), .010, due=True)
    q, _ = L.su(v, sul([(-2.7, -.35), (-1.7, .75), (-.6, 1.55), (.5, 1.95), (1.6, 1.75), (2.6, 1.0)]), [-.001, .0030, .0050, .0055, .0030, -.004])
    L.piu(v, Tubo(q, [.0090, .0125, .0150, .0150, .0125, .0090], n=6), .010, due=True)
    fondo = lambda a: sul(a) - n * (.0020 + .0060 * (np.asarray(a, float)[:, :1] ** 2))
    L.piu(v, Tubo(fondo([(-1.10, -.25), (-.55, .38), (.10, .62), (.62, .58), (1.10, .22)]) + n * .0035, [.0026, .0046, .0052, .0046, .0026], n=5), .004, SCURO, due=True)
    L.piu(v, Tubo(fondo([(-1.10, -.25), (-.50, -.66), (.12, -.70), (.66, -.36), (1.10, .22)]), [.0024, .0031, .0034, .0031, .0024], n=5), .004, SCURO, due=True)
    q, _ = L.su(v, [(.047, .020, .218), (.066, .022, .180), (.080, .028, .135), (.084, .032, .090)], [-.006, -.005, -.006, -.009])
    L.piu(v, Tubo(q, [.010, .013, .014, .010], n=6), .026, due=True)                                                   # zigomo
    # tartufo, narici, solco del labbro
    L.piu(v, Palla((0, .021, .364), (.0270, .0215, .0225)), .005, SCURO)
    L.piu(v, Palla((.0155, .019, .370), (.0135, .0145, .0155)), .004, SCURO, due=True)
    L.meno(v, Palla((.0128, .0195, .3860), (.0072, .0062, .0125), giro(1, 20)), .002, SCURO, due=True)
    L.meno(v, Tubo([(.0165, .0175, .3845), (.0265, .0110, .3730)], [.0030, .0018]), .001, SCURO, due=True)
    # labbro di sopra, orlato di scuro, che copre la mandibola
    lab = np.array([(.000, -.0215, .3620), (.0128, -.0275, .3575), (.0264, -.0375, .3415), (.0385, -.0455, .3050), (.0430, -.0500, .2550), (.0510, -.0490, .2050), (.0590, -.0370, .1580), (.0630, -.0230, .1320)])
    L.piu(v, Tubo(lab, [.0075, .0085, .0105, .0115, .0115, .0110, .0095, .0070], n=5), .012, due=True)
    L.piu(v, Tubo(lab + V(.0005, -.0080, .0005), [.0045, .0048, .0052, .0054, .0054, .0052, .0050, .0040], n=5), .002, SCURO, due=True)
    L.meno(v, Tubo([(0, .010, .388), (0, -.022, .3715)], [.0020, .0020]), .002, None)
    L.meno(v, Tronco([(.105, -.004, -.12, .040), (.180, -.012, -.12, .036), (.260, -.016, -.12, .031), (.315, -.018, -.12, .025), (.346, -.022, -.12, .013)], 3.0), .004, INTERNO)     # palato
    if orecchie:                                                                       # le orecchie: guscio e incavo (0 = la specie ha le sue)
        a = orecchie
        o = curva([(.047, .066, .044), (.054, .066 + .040 * a, .046), (.062, .066 + .076 * a, .043), (.069, .066 + .104 * a, .036), (.073, .066 + .122 * a, .029)], n=3); t = np.linspace(0, 1, len(o))
        no = np.tile(unito(V(.50, .08, .86)), (len(o), 1)); g = lambda *a: np.interp(t, np.linspace(0, 1, len(a)), a)
        L.piu(v, Lama(o, no, g(.043, .047, .0360, .0205, .0045), g(.024, .018, .0140, .011, .0050), .0), .020, gruppo='orecchio', due=True)
        L.meno(v, Lama(o + no * .0165 + V(.001, .002, 0), no, g(.018, .0335, .0255, .0125, .0010), g(.016, .0165, .0150, .0115, .0010), .0), .003, PELO, 'orecchio', due=True)
    # la mandibola
    L.piu(m, Tronco([(.066, -.014, -.078, .044, .0), (.110, -.038, -.094, .050, .05), (.175, -.054, -.095, .0430, .08), (.235, -.056, -.090, .0360, .08), (.290, -.053, -.084, .0315, .08),
                     (.322, -.047, -.076, .0265, .05), (.344, -.042, -.060, .0165, .0)], 2.5))
    L.meno(m, Tronco([(.110, .02, -.066, .032), (.200, .02, -.071, .0255), (.290, .02, -.068, .0190), (.334, .02, -.057, .010)], 2.6), .004, INTERNO)
    lb = np.array([(.000, -.0420, .3455), (.0118, -.0440, .3415), (.0222, -.0480, .3255), (.0295, -.0540, .2880), (.0345, -.0570, .2350), (.0415, -.0560, .1800), (.0480, -.0430, .1300)])
    L.piu(m, Tubo(lb, [.0045, .0046, .0052, .0055, .0055, .0055, .0050], n=5), .003, SCURO, due=True)
    L.piu(m, Lama([(0, -.066, .120), (0, -.058, .185), (0, -.053, .255), (0, -.056, .312), (0, -.060, .332)], np.tile(V(0, 1, 0), (5, 1)), [.024, .0255, .0225, .016, .006], [.012, .010, .008, .006, .003], .0),
          .003, INTERNO)
    return dict(occhio=(e, n, lungo, alto))


# ------------------------------------------------------------------ il pelo
def _onde(p, seme):
    """Un disordine dolce, fra -1 e 1: tre onde messe di traverso."""
    a = np.random.default_rng(100 + seme).normal(size=(3, 4))
    return sum(np.sin(p @ a[i, :3] + a[i, 3] * 6) for i in range(3)) / 3


class Pelliccia:
    """Le ciocche. Si danno delle guide, messe a mano sul corpo: (dove, verso, lunga, larga, alza, passo, tono): che verso ha il pelo lì, quanto è lunga e
    larga una ciocca, quanto si stacca in punta (0 = distesa, 1 = 45 gradi), quanto distano fra loro (lunga 0 = lì niente ciocche) e di che colore è il
    mantello (0 = criniera, 0,5 = pelo, 1 = ventre). In mezzo si sfuma da una guida all'altra. Le guide stanno dalla parte sinistra (x positiva): la destra
    è lo specchio, ma le ciocche no, sennò il pelo pare stampato."""
    def __init__(self, v, guide, seme=1, vento=.22, corta=1.9):
        self.v, self.caso, self.vento, self.corta = v, np.random.default_rng(seme), vento, corta
        self.gp = np.array([V(*g[0]) for g in guide]); self.gd = np.array([unito(V(*g[1])) for g in guide]); self.gm = np.array([g[2:7] for g in guide], float)
        d = np.linalg.norm(self.gp[:, None] - self.gp[None], axis=2) + 9 * np.eye(len(guide))
        self.gr = np.clip(np.sort(d, 1)[:, :2].mean(1) * .62, .025, .16)                      # ognuna comanda fin verso le vicine
        self.lame = []; self.ciocche = 0; self.vietate = []                                   # (centro, raggio[, da un lato solo]): lì niente radici

    def campo(self, p):
        """Verso del pelo e misure nei punti p."""
        p = np.asarray(p, float); lato = np.where(p[:, 0] < 0, -1.0, 1.0); q = p.copy(); q[:, 0] = np.abs(q[:, 0])
        e = -((q[:, None] - self.gp[None]) ** 2).sum(2) / (2 * self.gr[None] ** 2)
        w = np.exp(e - e.max(1, keepdims=True)); w /= w.sum(1, keepdims=True)
        d = w @ self.gd; d[:, 0] *= lato
        d = unito(d) + self.vento * np.stack([_onde(p * 9.0, i) for i in range(3)], 1)                # vicine piegate insieme: non è un pettine
        return unito(d), w @ self.gm

    def semina(self, P):
        """Le radici: punti sparsi sulla pelle P, a distanza varia ma mai troppo vicini."""
        mis = self.campo(P)[1]; passo = np.maximum(mis[:, 3], .012); libero = mis[:, 0] > np.maximum(.036, self.corta * mis[:, 1])      # più corta di così è un bozzo
        for c, r, *uno in self.vietate:
            libero &= ((P - V(*c) if uno else np.abs(P) - np.abs(V(*c))) ** 2).sum(1) > r * r
        semi = []
        while libero.any():
            i = self.caso.choice(np.flatnonzero(libero)); semi.append(i)
            libero &= ((P - P[i]) ** 2).sum(1) > (passo[i] * self.caso.uniform(.82, 1.12)) ** 2
        return P[semi]

    def cresce(self, radici, gira=0.0, lunga=1.0, larga=1.0, alza=1.0, spessa=1.0, parte=PELO, punte=(2, 3), apre=17.0, n=6, cresta=.42, k=.018, verso=None, arriccia=20.0,
               misure=None, tono=None):
        """Fa crescere una ciocca da ogni radice: due o tre lame che partono insieme e si dividono in punta. `gira`: gradi, di lato; `verso`: uno fisso
        al posto di quello delle guide, e `misure` (lunga, larga, alza, in metri) e `tono` al posto dei loro: per le ciocche messe a mano, dove le guide
        dicono «niente»; `arriccia`: di quanti gradi si piega, a caso, dalla radice alla punta."""
        r = np.atleast_2d(np.asarray(radici, float)); caso = self.caso; m = len(r)
        L, G, S, A, Z, O, C, H0 = [], [], [], [], [], [], [], []
        gira, lunga, larga, alza = (np.broadcast_to(np.asarray(q, float), (m,)) for q in (gira, lunga, larga, alza))
        for i in range(m):                                                                     # quante lame, ognuna col suo scarto
            q = caso.integers(punte[0], punte[1] + 1); g0 = gira[i] + caso.normal(0, 7); l0 = lunga[i] * caso.uniform(.78, 1.25); a0 = alza[i] * caso.uniform(.70, 1.3)
            s0 = larga[i] * caso.uniform(.78, 1.28); h0 = caso.normal(0, .055)
            lati = [0.0] if q == 1 else ([0.0, caso.choice((-1.0, 1.0))] if q == 2 else [0.0, -1.0, 1.0])
            for h, lt in enumerate(lati):
                L.append(l0 * (1 if h == 0 else caso.uniform(.58, .86))); G.append(g0 + lt * caso.uniform(.65, 1.25) * apre)
                S.append(s0 * (1 if h == 0 else caso.uniform(.60, .84))); A.append(a0 * (1 if h == 0 else caso.uniform(.55, 1.05)))
                Z.append(r[i]); O.append(lt); C.append(self.ciocche + i); H0.append(h0 + caso.normal(0, .02))
        L, G, S, A, Z, O, C, H0 = (np.array(q, float) for q in (L, G, S, A, Z, O, C, H0))
        self.ciocche += m
        if not len(Z):                     # niente radici (guide tutte corte, come sotto un muso raso): niente ciocche
            return
        d, mis = self.campo(Z)
        if verso is not None:
            d = np.tile(unito(V(*verso)), (len(Z), 1))
        if misure is not None:
            mis = np.tile(V(*misure, 0, 0), (len(Z), 1))
        q, nor = appoggia(self.v, Z)
        L = np.minimum(L * mis[:, 0], 6.0 * S * mis[:, 1]); W = S * mis[:, 1] * .5; H = A * mis[:, 2]; B = W * .52 * spessa * (.62 + .8 * np.minimum(H, .5))
        d = unito(d - (d * nor).sum(1)[:, None] * nor); b = np.cross(nor, d)
        q = q + (b * (O * W * .55)[:, None]); passo = L / (n - 1); an = np.radians(G); ric = np.radians(caso.normal(0, arriccia, len(L))); cam = prima = d; libera = np.zeros(len(L), bool)
        piedi, norm = [q], [nor]
        for i in range(1, n):
            dd = d if verso is not None else self.campo(q)[0]
            dd = dd - (dd * nor).sum(1)[:, None] * nor; bb = np.cross(nor, dd)
            a = (an * (1 if i < 3 else .45) + ric * i / (n - 1)) * np.where(libera, .35, 1)
            dd = unito(dd * np.cos(a)[:, None] + bb * np.sin(a)[:, None])
            cam = unito(cam * .45 + dd * .55); cam = unito(cam - (cam * nor).sum(1)[:, None] * nor * .8)
            cam = np.where(libera[:, None], unito(np.array(prima) + V(0, -.30, 0)), cam); prima = cam      # chi pende segue la sua strada e il peso
            q = q + cam * passo[:, None]
            di = self.v.in_punti(q, margine=.06).astype(float); gr = unito(self.v.pendenza(q, .006, margine=.06))
            vic = (np.abs(di) < .05) & ((gr * nor).sum(1) > .30) & ~libera                      # dove il corpo finisce (sotto il petto, al gomito, in punta alla coda) si stacca
            q = np.where(vic[:, None], q - gr * np.clip(di, -.03, .03)[:, None], q); nor = unito(np.where(vic[:, None], nor * .35 + gr * .65, nor))
            libera |= ~vic; passo = np.where(libera, passo * .70, passo); piedi.append(q); norm.append(nor)
        piedi, norm = np.array(piedi), np.array(norm)                                          # (n, lame, 3)
        t = np.linspace(0, 1, n)
        forma = np.interp(t, [0, .18, .45, .75, 1], [.70, 1.0, .82, .46, .04]); grosso = np.interp(t, [0, .25, .6, .85, 1], [.70, 1.0, .74, .42, .06])
        fuori = np.interp(t, [0, .2, .42, 1], [-1.05, -.05, .42, .50])                         # nasce da sotto la pelle: la radice non si deve vedere
        punti = piedi + norm * (fuori[:, None] * B[None] + H[None] * L[None] * t[:, None] ** 1.7)[..., None]
        for j in range(len(L)):
            tg = unito(np.gradient(punti[:, j], axis=0)); no = norm[:, j] - (norm[:, j] * tg).sum(1)[:, None] * tg
            la = Lama(punti[:, j], no, np.maximum(W[j] * forma, .0022), np.maximum(B[j] * grosso, .0020), cresta)
            la.ciocca, la.piedi, la.verso, la.scarto, la.tono = int(C[j]), piedi[:, j], tg, H0[j], tono
            self.lame.append((la, k * min(1.0, W[j] / .03), parte))
        return self

    def posa(self, punti, normali, larga, spessa, tono, parte=PELO, k=.004, cresta=.3):
        """Una ciocca disegnata punto per punto (6 punti in fila, o meno: si infittiscono), dove le guide non bastano: un ciuffo nell'orecchio, un baffo."""
        p = np.asarray(punti, float); x, y = np.linspace(0, 1, 6), np.linspace(0, 1, len(p)); p = np.stack([np.interp(x, y, p[:, i]) for i in range(3)], 1) if len(p) != 6 else p
        no = np.tile(unito(V(*normali)), (6, 1)); la = Lama(p, no, np.maximum(larga * np.array([.62, 1, .92, .66, .36, .06]), .0018), np.maximum(spessa * np.array([.8, 1, .86, .62, .4, .1]), .0016), cresta)
        la.ciocca, la.piedi, la.verso, la.scarto, la.tono = self.ciocche, p, unito(np.gradient(p, axis=0)), 0.0, tono; self.ciocche += 1; self.lame.append((la, k, parte))
        return self


# ------------------------------------------------------------------ i pesi delle ossa
def _oltre(p, giunto, prima, dopo, r):
    """Quanto un punto sta di là da un giunto (0 … 1): il piano passa per il giunto, a metà fra le due ossa, ed è sfumato per r metri."""
    a, b = unito(giunto - prima), unito(dopo - giunto)
    return liscio(-r, r, (p - giunto) @ unito(a + b))


def pesi_quadrupede(b, P, T, gruppo, giri=26):
    """I pesi della pelle nuda per lo scheletro di mostri.glb: il tronco si sfuma lungo la spina, le zampe comandano dove i volumi dicono «zampa» (salendo
    sulla spalla e sulla coscia sempre meno), poi tutto si distende lungo la pelle: niente strappi fra coscia e fianco."""
    o = b.o; nomi = list(o); W = {n: np.zeros(len(P)) for n in nomi}
    naso = b.testa((0, 0, .35)) if b.testa else o['head'] + V(0, -.05, .4)
    a1 = _oltre(P, o['spine'], o['hips'], o['chest'], .16); a2 = _oltre(P, o['chest'], o['spine'], o['neck'], .13)
    a3 = _oltre(P, o['neck'], o['chest'], o['head'], .11) * liscio(o['neck'][1] - .24, o['neck'][1] - .02, P[:, 1])      # la pettorina resta col torace
    a4 = _oltre(P, o['head'], o['neck'], naso, .055); g = np.asarray(gruppo)
    te = np.isin(g, ['testa', 'orecchio']); a3 = np.where(te, np.maximum(a3, a4), a3)                                   # un muso tenuto più basso del collo non è pettorina: tutto alla testa
    tr = {'hips': 1 - a1, 'spine': a1 * (1 - a2), 'chest': a1 * a2 * (1 - a3), 'neck': a1 * a2 * a3 * (1 - a4), 'head': a1 * a2 * a3 * a4}
    tr['head'] = np.where(te, np.maximum(tr['head'], a4), tr['head'])
    co = g == 'coda'
    c1 = _oltre(P, o['tail1'], o['hips'], o['tail2'], .06); c2 = _oltre(P, o['tail2'], o['tail1'], o['tail2'] + V(0, -.24, -.12), .10)
    sul = np.zeros(len(P)); per = {}
    for lato, s in (('L', 1), ('R', -1)):
        suo = lambda *q: np.isin(g, [x + ('S' if (o['leg_f%s_up' % lato][0] > 0) else 'D') for x in q])
        for z, alto, basso in (('f', 'spalla', ('gamba', 'piede')), ('b', 'coscia', ('stinco', 'piede'))):
            su, me, gi = o['leg_%s%s_up' % (z, lato)], o['leg_%s%s_low' % (z, lato)], o['paw_%s%s' % (z, lato)]
            vic = np.abs(P[:, 2] - su[2]) < .42                                                # «piede» vale per davanti e dietro: si guarda la z
            meta = (o['leg_f%s_up' % lato][2] + o['leg_b%s_up' % lato][2]) / 2
            vic &= (P[:, 2] > meta) == (z == 'f')
            m = np.where(suo(*basso) & vic, 1.0, 0.0)
            m = np.where(suo(alto) & vic, .10 + .90 * liscio(su[1] + .16, su[1] - .13, P[:, 1]), m)
            if z == 'b' and b.inguine:                                                         # davanti all'anca la pelle resta al fianco: a gamba raccolta la coscia ci entra sotto
                m = m * liscio(-b.inguine, b.inguine, (P - su) @ unito(unito((me - su) * V(0, 1, 1)) - unito(V(0, .05, 1))))
            e1 = _oltre(P, me, su, gi, .05); e2 = _oltre(P, gi, me, V(gi[0], .03, gi[2] + .06), .035)
            for n, w in (('leg_%s%s_up' % (z, lato), 1 - e1), ('leg_%s%s_low' % (z, lato), e1 * (1 - e2)), ('paw_%s%s' % (z, lato), e1 * e2)):
                per[n] = m * w
            sul = np.maximum(sul, m)
    for n in tr:
        W[n] = tr[n] * (1 - sul) * ~co
    for n, w in per.items():
        W[n] = w * ~co
    W['hips'] = np.where(co, 1 - c1, W['hips']); W['tail1'] = np.where(co, c1 * (1 - c2), 0); W['tail2'] = np.where(co, c1 * c2, 0)
    M = np.stack([W[n] for n in nomi], 1); M /= np.maximum(M.sum(1, keepdims=True), 1e-9)
    return spiana(M, T, giri, .6), nomi


def quanto_osso(ossicino, P):
    """Quanto un punto va con l'osso di un orecchio: niente alla radice, tutto da metà in su."""
    _, _, perno, su, lungo = ossicino; return liscio(-.10 * lungo, .55 * lungo, (P - perno) @ unito(su))


def pesi_ossicini(b, P, T, W, nomi, gruppo):
    """Le ossa di `b.ossicini` (le orecchie) prendono al loro padre la pelle del gruppo 'orecchio' dalla loro parte."""
    for o in b.ossicini:
        n, padre, perno = o[:3]
        if n not in nomi:
            nomi = nomi + [n]; W = np.concatenate([W, np.zeros((len(W), 1))], 1)
        i, j = nomi.index(n), nomi.index(padre); q = quanto_osso(o, P) * ((gruppo == 'orecchio') & (P[:, 0] * perno[0] > 0))
        W[:, i] = W[:, j] * q; W[:, j] -= W[:, i]
    return (spiana(W, T, 4, .5) if b.ossicini else W), nomi


def ossa_orecchie(b, L, radice, cima):
    """Dà un osso a ciascun orecchio (`ear_L`, `ear_R`), dalla radice alla punta, punti nello spazio della testa (quello di sinistra). Li muove tools/gesti/orecchie.py."""
    for n, s in (('ear_L', 1), ('ear_R', -1)):
        a, c = L(V(*radice) * V(s, 1, 1)), L(V(*cima) * V(s, 1, 1)); b.ossicini.append((n, 'head', a, c - a, float(np.linalg.norm(c - a))))


def quattro(W):
    """Al più quattro ossa per punto, i pesi sommano a uno."""
    i = np.argsort(-W, 1, kind='stable')[:, :4]; w = np.take_along_axis(W, i, 1); w[w < .012] = 0; w /= w.sum(1, keepdims=True)
    return np.where(w > 0, i, 0), w


# ------------------------------------------------------------------ dalla forma alla rete
RAGGI = np.concatenate([[(0, 0, 1)], [(np.cos(a) * .62, np.sin(a) * .62, .785) for a in np.arange(5) * 2 * np.pi / 5], [(np.cos(a) * .93, np.sin(a) * .93, .37) for a in (np.arange(6) + .5) * 2 * np.pi / 6]])


def luce_e_pieghe(v, P, N, misure=(.010, .028, .070, .150), raggi=RAGGI, muscoli=None):
    """Quanta luce arriva a ogni punto (1 = tutta, per dodici direzioni e quattro distanze) e quanto è sporgente (+) o incavato (-)."""
    u = unito(np.cross(N, np.where(np.abs(N[:, 1:2]) < .9, V(0, 1, 0), V(1, 0, 0)))); w = np.cross(N, u); lu = np.zeros(len(P)); tot = 0
    for r in raggi:
        d = u * r[0] + w * r[1] + N * r[2]; chiuso = np.zeros(len(P))
        for m in misure:
            s = v.in_punti(P + N * .004 + d * m, margine=.02).astype(float)
            chiuso = np.maximum(chiuso, np.clip(1 - s / (m * .55), 0, 1) * np.interp(m, [.01, .15], [1.0, .55]))
        lu += (1 - chiuso) * r[2]; tot += r[2]
    e = .0065
    cv = sum(v.in_punti(P + q * e).astype(float) for q in (u, -u, w, -w)) / (4 * e); lu = lu / tot
    if muscoli is not None:                                                                    # lo stesso, guardato a quattro centimetri: gonfio il muscolo, incavato il solco
        largo = sum(v.in_punti(P + q * .042, margine=.05).astype(float) for q in (u, -u, w, -w)) / (4 * .042)
        lu = lu * (1 + muscoli(P) * np.clip((largo - .06) / .14, -1, .25))
    return np.clip(lu, 0, 1), np.clip(cv * 1.5, -1, 1)


class Rete:
    """Una rete pronta: punti, normali, triangoli, casella di ogni triangolo, e per ogni punto piega, luce, tono, verso del pelo, punta e pesi."""
    CAMPI = ('P', 'N', 'cv', 'lu', 'tono', 'verso', 'punta', 'W')

    def __init__(self, T, parte, **k):
        self.T, self.parte = np.asarray(T), np.asarray(parte)
        for c in self.CAMPI:
            setattr(self, c, np.asarray(k[c], float))

    @staticmethod
    def unisci(reti):
        b = np.cumsum([0] + [len(r.P) for r in reti])
        return Rete(np.concatenate([r.T + b[i] for i, r in enumerate(reti)]), np.concatenate([r.parte for r in reti]), **{c: np.concatenate([getattr(r, c) for r in reti]) for c in Rete.CAMPI})

    def per_casella(self):
        """I punti sul confine fra due colori vanno sdoppiati: la casella sta nelle UV."""
        k, ind = np.unique(self.T.ravel() * 16 + np.repeat(self.parte, 3), return_inverse=True)
        r = Rete(ind.reshape(-1, 3), self.parte, **{c: getattr(self, c)[k // 16] for c in self.CAMPI}); r.casella = k % 16
        return r


def rete_di(b, v, meta, passo, fine=None, peso=None, pelle=None, pe=None, osso=None, nomi=None, tono=None, parla=''):
    """Dai volumi alla rete finita. `pelle` = (punti, pesi) della pelle nuda; `pe` il pelo già cresciuto; `osso`: tutto rigido su quello."""
    t = time.time()
    P, T = superficie(v, passo, fine); P, T = tieni_grandi(P, T, b.briciole)
    _, c = v.in_punti(P[T].mean(1), margine=.004, chi=True)
    pv = np.array([PELO if q.parte is None else q.parte for q in v.voci] + [PELO]); parte = pv[c]
    n0 = len(T)
    if b.bozza:
        N = normali_di(P, T); di, T2 = np.arange(len(P)), T; lu, cv = luce_e_pieghe(v, P, N, (.02, .07), RAGGI[:6], None if osso else b.muscoli)
    else:
        P, T, parte = semplifica(P, T, meta, None if peso is None else peso(P), parte)
        P = assesta(v, P, T, passo * .9); di, T2, N = spigoli(P, T, unito(v.pendenza(P, .0030)), poi=b.concordi); lu, cv = luce_e_pieghe(v, P[di], N, muscoli=None if osso else b.muscoli)
        # delle copie di uno spigolo comanda la più in luce, che è quella che si vede: sta davanti alle altre e dà loro luce e piega. Con le stesse UV Godot le
        # rifonde in una sola per i livelli lontani (vedi `livelli_lontani`)
        o = np.lexsort((-lu, di)); primo = o[np.concatenate([[True], di[o][1:] != di[o][:-1]])]; altre = np.ones(len(di), bool); altre[primo] = False
        lu, cv = lu[primo][di], cv[primo][di]; o = np.concatenate([primo, np.flatnonzero(altre)]); dove = np.argsort(o); di, N, lu, cv, T2 = di[o], N[o], lu[o], cv[o], dove[T2]
    # chi comanda ogni punto: la pelle o una ciocca
    _, c = v.in_punti(P, margine=.004, chi=True)
    verso = np.tile(V(0, 0, -1), (len(P), 1)); to = np.full(len(P), .5); punta_ = np.full(len(P), .50); W = np.zeros((len(P), len(nomi)))
    if pe is not None:
        verso, mis = pe.campo(P); to = mis[:, 4].copy(); to = b.tinta(P, to) if b.tinta else to
    if osso:
        W[:, nomi.index(osso)] = 1
    else:
        W[:] = presta(P, *pelle)
    for i in np.unique(c):
        f = v.voci[i].forma if i >= 0 else None
        if not hasattr(f, 'piedi'):
            continue
        q = np.flatnonzero(c == i); s = f.lungo(*(P[q].T.astype(np.float32))).astype(float); x = np.linspace(0, 1, len(f.piedi)); ks = np.interp(s, f.strada, x)
        mix = lambda a: np.stack([np.interp(ks, x, a[:, j]) for j in range(a.shape[1])], 1)
        punta_[q] = .34 + .66 * s; verso[q] = unito(mix(f.verso))
        to[q] = np.interp(ks, x, f.toni) + f.scarto
        if not osso:
            W[q] = mix(f.pesi)
    if not osso:
        W = spiana(W, T, 2, .35)
    verso = verso[di]; verso = unito(verso - (verso * N).sum(1)[:, None] * N)                    # agli spigoli vivi il punto è doppio: posto e pesi uguali, normale e luce del suo lato
    print('  %s: %d triangoli dalla griglia, %d tenuti, %d punti, %d con gli spigoli (%.0f s)' % (parla, n0, len(T), len(P), len(di), time.time() - t), flush=True)
    return Rete(T2, parte, P=P[di], N=N, cv=cv, lu=lu, tono=np.clip(to, b.tono_min, 1)[di], verso=verso, punta=np.clip(punta_, 0, 1)[di], W=W[di])


def scolpisci(b):
    """Tutta la strada, dai volumi di una bestia alla sua rete."""
    t = time.time(); v = b.corpo
    P0, T0 = tieni_grandi(*superficie(v, .008)); _, c = v.in_punti(P0, margine=.004, chi=True); gruppo = np.array([q.gruppo for q in v.voci] + ['busto'])[c]
    pelosa = np.array([q.parte in (PELO, None) for q in v.voci] + [True])[c] & ((gruppo != 'orecchio') | ~b.orecchie_nude)
    W0, nomi = (b.pesi or pesi_quadrupede)(b, P0, T0, gruppo)
    if 'jaw' not in nomi:
        nomi = nomi + ['jaw']; W0 = np.concatenate([W0, np.zeros((len(W0), 1))], 1)
    W0, nomi = pesi_ossicini(b, P0, T0, W0, nomi, gruppo)
    pe = Pelliccia(v, b.guide, b.seme, b.vento, b.corta); pe.vietate = b.vietate; pe.cresce(pe.semina(P0[pelosa]))
    if hasattr(b, 'ciocche'):
        b.ciocche(pe)
    tutti = np.array([la.piedi for la, _, _ in pe.lame]); m, n = tutti.shape[:2]
    w = presta(tutti.reshape(-1, 3), P0, W0).reshape(m, n, -1); lontano = np.abs(v.in_punti(tutti.reshape(-1, 3), margine=.06)).reshape(m, n) > .035
    toni = pe.campo(tutti.reshape(-1, 3))[1][:, 4]; toni = (b.tinta(tutti.reshape(-1, 3), toni) if b.tinta else toni).reshape(m, n)
    for i in range(1, n):                                                                     # la punta che pende libera segue l'ultimo pezzo di pelle toccato
        w[:, i] = np.where(lontano[:, i, None], w[:, i - 1], w[:, i]); toni[:, i] = np.where(lontano[:, i], toni[:, i - 1], toni[:, i])
    salto = np.abs(w - w[:, :1]).sum(2) * .5                                                  # chi scavalca un giunto (gomito, ginocchio) resta con la radice: seguendo la pelle si torcerebbe ad anello
    w = w + (w[:, :1] - w) * (.25 + .65 * liscio(.25, .80, salto.max(1)))[:, None, None]
    for j in (j for j, (la, _, _) in enumerate(pe.lame) if getattr(la, 'orecchio', False)):    # i ciuffi dentro l'orecchio si piegano con lui, sennò quando si schiaccia restano ritti
        for o in (o for o in b.ossicini if o[2][0] * tutti[j, 0, 0] > 0):
            q = quanto_osso(o, tutti[j]); w[j] = 0; w[j][:, nomi.index(o[0])], w[j][:, nomi.index(o[1])] = q, 1 - q
    for j, (la, k, parte) in enumerate(pe.lame):
        la.pesi, la.toni = w[j], toni[j] if la.tono is None else np.full(n, la.tono); v.lama(la, k, .001, parte)
    print('%s: %d ciocche, %d lame (%.0f s)' % (b.nome, pe.ciocche, len(pe.lame), time.time() - t), flush=True)
    L = b.testa; reti = []
    ang = np.array([L((x, y, z)) for x in (-.13, .13) for y in (-.10, .21) for z in (-.02, .40)]) if L else None
    def peso(P):
        q = (P - L.o) @ L.R / L.k
        w = 1 + 3.2 * liscio(-.02, .06, q[:, 2]) * liscio(-.12, -.07, q[:, 1]) + 1.5 * liscio(.14, .20, q[:, 2]) + 3.5 * liscio(.12, .07, P[:, 1])
        for c, r, quanto in b.cura:
            w = w + quanto * liscio(r, r * .55, np.linalg.norm(np.abs(P) - np.abs(c), axis=1))
        return w
    pz = sum(len(p[2]) for p in b.pezzi); boc = 0
    if b.bocca.voci:
        pb = None
        if b.guide_bocca:
            P1, _ = superficie(b.bocca, .006); pb = Pelliccia(b.bocca, b.guide_bocca, b.seme + 1, b.vento); pb.cresce(pb.semina(P1))
            for la, k, parte in pb.lame:
                la.pesi, la.toni = np.zeros((len(la.piedi), len(nomi))), pb.campo(la.piedi)[1][:, 4]; b.bocca.lama(la, k, .001, parte)
        reti.append(rete_di(b, b.bocca, b.triangoli_bocca, .0050 if b.bozza else .0026, pe=pb or pe, osso='jaw', nomi=nomi, parla='mandibola')); boc = len(reti[0].T)
    reti.insert(0, rete_di(b, v, b.triangoli - pz - boc, b.passo, None if L is None else (ang.min(0), ang.max(0)), peso if L else None, (P0, W0), pe, nomi=nomi, parla='corpo'))
    for P, N, T, parte, osso, to, ve, piega, luce in b.pezzi:
        W = np.zeros((len(P), len(nomi))); u = np.ones(len(P))
        if osso is None:
            W[:] = presta(P, P0, W0)
        else:
            W[:, nomi.index(osso)] = 1
        reti.append(Rete(T, np.full(len(T), parte), P=P, N=N, cv=u * piega, lu=u * luce, tono=u * to, verso=np.tile(ve, (len(P), 1)), punta=u, W=W))
    r = Rete.unisci(reti).per_casella(); r.nomi = nomi
    print('%s: %d triangoli, %d punti (%.0f s)' % (b.nome, len(r.T), len(r.P), time.time() - t), flush=True)
    return r


# ------------------------------------------------------------------ nel file
def metti_nel_file(glb, b, r):
    """Mette la rete nel .glb al posto di quella della specie (e l'osso della mandibola, se non c'è ancora)."""
    pelle = b.nome + '_scheletro'
    if b.bocca.voci:
        glb.osso(pelle, 'jaw', 'head', b.cerniera)
    for n, padre, perno, *_ in b.ossicini:
        glb.osso(pelle, n, padre, perno)
    sk = next(p for p in glb.j['skins'] if p['name'] == pelle); ordine = [glb.j['nodes'][g]['name'] for g in sk['joints']]
    i, w = quattro(r.W); giunti = np.array([ordine.index(n) if n in ordine else 0 for n in r.nomi])[i]
    uv = np.stack([(r.casella + .5) / 16, .5 + .5 * r.cv], 1); uv2 = np.stack([r.tono, r.lu], 1)
    glb.metti_mesh(b.nome, r.P, r.N, uv, uv2, giunti, w, r.T, np.concatenate([r.verso * .5 + .5, r.punta[:, None]], 1))


# ------------------------------------------------------------------ occhi, denti, artigli
def occhi(b, L, d, r=.0200):
    """I due occhi: una palla incassata fra le palpebre. Pupilla e iride le dipinge lo shader attorno allo sguardo, che sta nel `verso` di quei punti."""
    e, n, _, _ = d['occhio']; c = e - n * (r - .0020); guarda = unito(n + V(-.01, .0, .07))
    for lato in (1, -1):
        m = V(lato, 1, 1)
        b.pezzo(cupola(L(c * m), L.verso(n * m), r * L.k, 88, 6, 14), OCCHI, 'head', verso=L.verso(guarda * m))
    b.cura.append((L(e), .042 * L.k, 11.0))


def denti_canide(b, L, rotto=None, dentro=0.0):
    """I denti di un canide, nello spazio della testa. `rotto`: 1 o -1, il lato del canino spezzato (i vecchi capi). `dentro`: di quanto rientrano i ferini di
    sopra (in un muso più stretto di quello del lupo bucherebbero il labbro)."""
    def due(punti, raggi, osso, lati=5, piatto=1.0, su=(0, 0, 1)):
        for s in (1, -1):
            q = np.asarray(punti, float) * V(s, 1, 1); g = list(raggi)
            if rotto == s and osso == 'head' and raggi[0] > .0080 and piatto == 1.0:            # il canino spezzato
                q = q[:3].copy(); q[-1] = q[1] * .55 + q[2] * .45; g = [raggi[0], raggi[1], raggi[1] * .45]
            b.pezzo(punta(L(q), np.asarray(g) * L.k, lati, piatto, L.verso(V(*su))), ZANNE, osso)
    due([(.0265, -.018, .329), (.0296, -.046, .334), (.0300, -.063, .329), (.0288, -.078, .319)], [.0084, .0074, .0047, 0], 'head', 6)
    due([(.0168, -.064, .327), (.0186, -.043, .335), (.0192, -.028, .334), (.0186, -.015, .329)], [.0070, .0060, .0036, 0], 'jaw', 6)
    for x, z, u in ((.0044, .3450, -.0400), (.0126, .3430, -.0410), (.0198, .3380, -.0430)):
        due([(x, -.018, z - .003), (x, -.030, z), (x * 1.02, u, z - .001)], [.0044, .0040, 0], 'head', 4)
    for x, z in ((.0036, .3310), (.0092, .3295), (.0134, .3260)):
        due([(x, -.060, z - .002), (x, -.050, z + .001), (x, -.038, z + .002)], [.0038, .0034, 0], 'jaw', 4)
    for x, z, giu, r in ((.0300, .300, -.043, .0062), (.0320, .276, -.046, .0074), (.0350, .250, -.050, .0090), (.0395, .222, -.054, .0108), (.0440, .194, -.046, .0095)):
        due([(x - dentro, -.018, z), (x - dentro, -.030, z), (x + .0006 - dentro, giu, z - .002)], [r, r * .95, 0], 'head', 5, .52)
    for x, z, su, r in ((.0215, .302, -.041, .0058), (.0232, .281, -.038, .0070), (.0256, .257, -.035, .0084), (.0290, .230, -.032, .0104), (.0330, .203, -.037, .0092)):
        due([(x, -.064, z), (x, -.053, z), (x - .0004, su, z - .002)], [r, r * .95, 0], 'jaw', 5, .52)


def artigli(b, dove, osso, lungo=.030, grosso=.0078):
    """Un artiglio adunco per ogni (punto, verso) reso da `piede` (parte sinistra), e quelli dell'altro lato."""
    for p, d in dove:
        d = unito(d); giu = V(0, -1, 0)
        q = [p - d * lungo * .45, p + d * lungo * .22, p + d * lungo * .66 + giu * lungo * .14, p + d * lungo * .95 + giu * lungo * .44]
        r = punta(q, np.array([.92, 1.0, .62, 0]) * grosso, 6, .72)
        b.pezzo(r, ARTIGLI, osso + 'L'); b.pezzo(specchio_rete(r), ARTIGLI, osso + 'R')


# ------------------------------------------------------------------ le specie
#         dove                 verso               lunga larga alza  passo tono
GUIDE_LUPO = [
    ((.000, .985, .700), (.00, .20, -1.0), .205, .046, .44, .062, .08),       # nuca
    ((.075, .950, .600), (.20, .08, -1.0), .235, .052, .36, .072, .20),       # collo, in alto
    ((.000, .925, .440), (.00, .20, -1.0), .240, .052, .38, .070, .05),       # garrese
    ((.000, .865, .150), (.00, .08, -1.0), .185, .048, .22, .080, .08),       # dorso
    ((.000, .870, -.350), (.00, -.05, -1.0), .150, .046, .15, .088, .12),     # groppa
    ((.130, .830, .620), (.34, -.42, -.85), .250, .054, .38, .072, .42),      # collo, di fianco
    ((.120, .680, .630), (.22, -.80, -.55), .250, .054, .40, .074, .68),      # collare, in basso
    ((.000, .720, .690), (.00, -.85, -.40), .165, .046, .26, .066, .96),      # gola
    ((.030, .600, .665), (.05, -1.0, -.10), .220, .052, .34, .070, .95),      # pettorina
    ((.060, .470, .590), (.10, -.80, -.55), .150, .044, .30, .072, .92),      # petto, sotto
    ((.165, .740, .430), (.05, -.45, -.88), .225, .058, .15, .088, .34),      # spalla
    ((.165, .590, .470), (.00, -.85, -.50), .150, .050, .08, .092, .52),      # spalla, in basso
    ((.130, .450, .395), (.05, -.70, -.75), .140, .036, .55, .046, .64),      # gomito
    ((.158, .720, .180), (.00, -.26, -.97), .225, .058, .07, .092, .36),      # costato
    ((.130, .540, .150), (.05, -.40, -.92), .175, .050, .14, .084, .64),      # costato, in basso
    ((.000, .440, .200), (.00, -.40, -.90), .140, .040, .34, .064, .96),      # ventre
    ((.040, .570, -.150), (.05, -.60, -.80), .130, .038, .38, .062, .96),     # ventre, dietro
    ((.110, .740, -.180), (.00, -.30, -.96), .200, .054, .07, .092, .40),     # vita
    ((.150, .750, -.450), (.00, -.55, -.83), .195, .054, .08, .082, .36),     # coscia
    ((.105, .620, -.600), (.05, -.85, -.55), .165, .042, .42, .054, .76),     # dietro della coscia
    ((.060, .600, -.480), (-.10, -.90, -.35), .100, .040, .20, .080, .96),    # interno della coscia
    ((.135, .610, -.360), (.00, -.78, -.62), .135, .046, .08, .076, .46),     # davanti della coscia
    ((.120, .480, -.350), (.00, -.88, -.48), .000, .050, .05, .100, .58),     # ginocchio: niente
    ((.115, .420, -.470), (.00, -.75, -.65), .100, .030, .32, .050, .68),     # polpaccio
    ((.112, .300, .415), (.00, -.95, -.30), .082, .026, .32, .042, .78),      # dietro dell'avambraccio
    ((.115, .360, .510), (.00, -1.0, .00), .000, .030, .00, .200, .40),       # davanti dell'avambraccio: niente, e la riga scura
    ((.110, .180, .450), (.00, -1.0, .00), .000, .030, .00, .200, .76),       # polso
    ((.110, .080, .500), (.00, -1.0, .30), .000, .030, .00, .200, .82),       # piede davanti
    ((.110, .330, -.440), (.00, -.80, -.60), .000, .030, .00, .200, .60),     # stinco
    ((.110, .245, -.635), (.00, -1.0, -.12), .072, .026, .24, .038, .72),     # garretto
    ((.110, .080, -.560), (.00, -1.0, .10), .000, .030, .00, .200, .82),      # piede dietro
    ((.000, .820, -.640), (.10, .05, -1.0), .180, .044, .24, .066, .12),      # attacco della coda
    ((.040, .765, -.860), (.25, -.25, -.95), .215, .048, .32, .066, .18),     # coda, sopra
    ((.030, .670, -.860), (.20, -.65, -.80), .215, .048, .32, .066, .84),     # coda, sotto
    ((.045, .600, -1.050), (.22, -.80, -.55), .215, .048, .28, .062, .40),    # coda, giù
    ((.025, .430, -1.135), (.01, -1.0, -.20), .150, .042, .08, .040, .03),    # punta della coda
]
#         le stesse, per la testa: nel suo spazio (muso verso +z, origine sull'osso)
GUIDE_TESTA_CANIDE = [
    ((.000, .046, .300), (.00, .10, -1.0), .000, .020, .00, .100, .30),       # canna del naso: niente ciocche
    ((.040, .000, .290), (.00, .10, -1.0), .000, .020, .00, .100, .86),       # muso, di fianco
    ((.000, .010, .370), (.00, .10, -1.0), .000, .020, .00, .100, .60),       # naso
    ((.055, -.045, .200), (.00, .10, -1.0), .000, .020, .00, .100, .95),      # labbra
    ((.052, .060, .200), (.00, .10, -1.0), .000, .020, .00, .100, .50),       # occhi
    ((.045, .088, .180), (.20, .30, -1.0), .000, .020, .00, .100, .62),       # arcate: due macchie chiare
    ((.052, .100, .026), (.10, .80, -.40), .000, .020, .00, .100, .14),       # orecchie, dietro
    ((.058, .150, .018), (.10, .80, -.40), .000, .020, .00, .100, .03),
    ((.064, .110, .062), (.15, .90, -.10), .000, .020, .00, .100, .92),       # orecchie, dentro
    ((.072, .155, .052), (.15, .90, -.10), .000, .020, .00, .100, .80),
    ((.000, .100, .160), (.00, .28, -1.0), .055, .024, .10, .034, .26),       # fronte
    ((.000, .112, .080), (.00, .22, -1.0), .080, .032, .24, .040, .16),       # cranio
    ((.076, .070, .125), (.40, .10, -1.0), .055, .026, .14, .036, .36),       # tempia
    ((.074, .010, .165), (.40, -.15, -1.0), .058, .026, .12, .034, .72),      # zigomo
    ((.088, .030, .090), (.52, -.12, -.85), .105, .038, .42, .042, .62),      # guancia, in alto
    ((.076, -.030, .100), (.46, -.60, -.70), .120, .040, .46, .042, .90),     # guancia
    ((.050, -.056, .070), (.25, -.90, -.45), .125, .040, .40, .044, .95),     # sotto la guancia
    ((.000, -.060, .050), (.00, -.95, -.40), .110, .040, .30, .052, .95),     # gola
    ((.080, .070, .010), (.45, .05, -1.0), .120, .042, .36, .048, .30),       # dietro le orecchie
    ((.000, .100, -.020), (.00, .25, -1.0), .130, .044, .38, .052, .10),
]
GUIDE_BOCCA_CANIDE = [
    ((.000, -.050, .345), (.00, -.40, -1.0), .000, .020, .00, .100, .95),     # mento
    ((.000, -.084, .290), (.00, -.35, -1.0), .050, .022, .18, .032, .95),
    ((.030, -.088, .210), (.15, -.45, -1.0), .062, .026, .24, .036, .95),     # sotto
    ((.046, -.080, .120), (.25, -.65, -.80), .085, .032, .36, .040, .95),     # verso la guancia
]


def guide_in(L, guide):
    """Le guide di una parte disegnata nel suo spazio, portate su quello del corpo."""
    return [(L(a), L.verso(b), l * L.k, w * L.k, h, q * L.k, t) for a, b, l, w, h, q, t in guide]


def trasporta(guide, da, a, k=1.0):
    """Le guide del pelo di una specie sul corpo di un'altra: ognuna segue le ossa che ha più vicine; lunghezze per `k`. Contano solo le ossa di partenza: la
    mandibola e le orecchie ce le mette questo programma, e il pelo verrebbe diverso secondo chi è già passato."""
    n = [x for x in da if x in a and x not in ('jaw', 'ear_L', 'ear_R')]; A, B = (np.array([o[x] for x in n]) for o in (da, a)); fuori = []
    for dove, verso, lunga, larga, alza, passo, tono in guide:
        w = 1 / (((V(*dove) - A) ** 2).sum(1) + 1e-4); w /= w.sum()
        fuori.append((V(*dove) + w @ (B - A), verso, lunga * k, larga * k, alza, passo * k, tono))
    return fuori


def testa_di_canide(b, L, orecchie=1.0, rotto=None, dentro=0.0):
    """Tutta la testa in un colpo: cranio, mandibola con la sua cerniera, occhi, denti, dove il pelo non cresce e dove servono più triangoli."""
    d = testa_canide(b.corpo, b.bocca, L, orecchie); occhi(b, L, d); denti_canide(b, L, rotto, dentro)
    b.testa, b.cerniera, b.triangoli_bocca = L, L((0, -.020, .078)), 1700; b.guide_bocca = guide_in(L, GUIDE_BOCCA_CANIDE)
    b.vietate.append((L((.052, .058, .199)), .048 * L.k)); b.cura.append((L((0, .015, .372)), .040 * L.k, 5.0))
    if orecchie:
        b.vietate += [(L((.058, .108, .044)), .050 * L.k), (L((.070, .165, .040)), .040 * L.k)]; b.cura.append((L((.064, .145, .040)), .085 * L.k, 2.4))
        ossa_orecchie(b, L, (.050, .070, .044), (.073, .066 + .122 * orecchie, .029))
    return d


def ciuffi_orecchie(pe, L, a=1.0):
    """Il pelo chiaro che chiude l'orecchio sul davanti: sale dai due orli della conca, più lungo da quello di dentro. `a`: quanto è alto l'orecchio."""
    no = unito(V(.50, .08, .86)); di = unito(np.cross(no, V(0, 1, 0)))                          # `di`: di traverso alla conca, verso la mezzeria
    di = di * np.sign(-di[0])
    for lato, alto, piega, largo in ((.023, .078, -.014, .0085), (.010, .094, -.006, .0090), (-.006, .070, .003, .0085), (-.022, .050, .012, .0075)):
        t = np.linspace(0, 1, 6)[:, None]
        q = V(.050, .074, .044) + no * (.026 - .006 * t) + di * (lato + piega * t ** 1.4) + V(.012, alto * a, -.010) * t
        for s in (1, -1):
            pe.posa(L(q * V(s, 1, 1)), L.verso(no * V(s, 1, 1)), largo * L.k, .0050 * L.k, .90); pe.lame[-1][0].orecchio = True


def graffi(v, L, file, largo=.0048, fondo=.0010, parte=FACCIA, gruppo='testa'):
    """Cicatrici d'artiglio: solchi lungo file di punti messi a occhio (nello spazio `L`) e portati sulla pelle; fondi in mezzo, sottili ai capi."""
    for fila in file:
        q, _ = L.su(v, curva(np.array(fila, float), n=4), -fondo); r = largo * np.maximum(np.sin(np.linspace(.30, np.pi - .20, len(q))), .35)
        L.meno(v, Tubo(q, r, retto=True), .0015, parte, gruppo)


def freccia(b, dove, verso, lunga, osso, penne=True):
    """Una vecchia freccia rimasta nel pelo: l'asta chiara e tre penne rosse; senza penne è un moncone spezzato."""
    a, d = V(*dove), unito(V(*verso)); u = unito(np.cross(d, V(0, 0, 1))); w = np.cross(d, u)
    b.pezzo(punta([a - d * .05, a + d * lunga * .5, a + d * lunga, a + d * (lunga + (.004 if penne else .022))], [.0080, .0080, .0076, 0], 6, su=(0, 0, 1)), ZANNE, osso)
    for g in np.radians((20, 140, 260)) if penne else ():
        r = np.cos(g) * u + np.sin(g) * w; n = np.cross(d, r)
        q = np.array([a + d * (lunga - x) + r * y for x, y in ((.120, .005), (.095, .030), (.030, .034), (.004, .026), (.012, .005))]); T = np.array([(0, 1, 2), (0, 2, 3), (0, 3, 4)])
        if (np.cross(q[1] - q[0], q[2] - q[0]) @ n) < 0:
            T = T[:, ::-1]
        b.pezzo((np.concatenate([q + n * .0014, q - n * .0014]), np.concatenate([np.tile(n, (5, 1)), np.tile(-n, (5, 1))]), np.concatenate([T, T[:, ::-1] + 5])), INTERNO, osso)


def lupo(b):
    v, o = b.corpo, b.o; b.triangoli = 28500
    busto(v, [(-.640, .775, .720, .030, .0), (-.600, .815, .672, .062, .0), (-.540, .848, .628, .092, .0), (-.450, .866, .600, .112, .0), (-.340, .866, .596, .112, .05),
              (-.220, .858, .592, .104, .10), (-.100, .850, .560, .110, .10), (.030, .850, .505, .130, .10), (.160, .862, .455, .150, .10), (.290, .886, .425, .158, .10),
              (.400, .908, .418, .152, .05), (.500, .908, .440, .136, .0), (.580, .890, .492, .112, .0), (.640, .850, .560, .082, .0), (.680, .800, .640, .040, .0)], 2.15)
    zampa_davanti(v, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'], (.110, .025, .545))
    zampa_dietro(v, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'], (.110, .025, -.525))
    artigli(b, piede(v, (.110, .030, .535), .124, .150, .070), 'paw_f')
    artigli(b, piede(v, (.110, .028, -.505), .108, .140, .064), 'paw_b', .026, .0070)
    # il collo, basso e in avanti: da predatore che punta
    v.piu(Tronco([(.360, .900, .560, .110, .0), (.500, .925, .560, .130, .0), (.610, .950, .620, .126, .0), (.700, .972, .700, .110, .0), (.780, .975, .755, .092, .0), (.840, .960, .800, .070, .0)], 2.1),
          .070, PELO, 'collo')
    v.piu(Tubo([(0, .795, -.575), (0, .772, -.700), (0, .725, -.840), (0, .610, -1.030), (0, .490, -1.108), (0, .410, -1.140), (0, .355, -1.152)], [.040, .048, .060, .060, .046, .028, .010], n=5), .040, PELO, 'coda')
    L = Locale(giro(0, 11), o['head'], 1.20, [(-.05, -.05, 1, 1), (.17, .17, 1, 1), (.24, .233, 1.05, 1.05), (.37, .345, 1.14, 1.12)]); testa_di_canide(b, L)
    b.guide = GUIDE_LUPO + guide_in(L, GUIDE_TESTA_CANIDE)

    def ciocche(pe):
        ciuffi_orecchie(pe, L)
        pe.cresce([(0, .47, -1.16), (.020, .45, -1.12), (-.020, .45, -1.12), (0, .41, -1.15)], verso=(0, -1, -.20), misure=(.155, .046, .06), tono=.02, arriccia=9)
    b.ciocche = ciocche


def lupo_capo(b):
    """Il capobranco: più grosso davanti che dietro, criniera fin sulle spalle con la cresta ritta, e i conti vecchi: tre artigliate sul muso, tre sulla spalla,
    un orecchio strappato, un canino spezzato, due frecce mai tolte."""
    v, o = b.corpo, b.o; b.triangoli = 30000; b.seme = 11
    busto(v, [(-.678, .842, .785, .034, .0), (-.634, .884, .735, .068, .0), (-.568, .918, .690, .100, .0), (-.474, .936, .660, .123, .0), (-.358, .934, .652, .123, .05),
              (-.232, .930, .642, .116, .10), (-.105, .934, .604, .126, .10), (.032, .948, .542, .152, .10), (.170, .978, .486, .178, .10), (.305, 1.018, .450, .191, .10),
              (.420, 1.046, .442, .186, .05), (.526, 1.044, .468, .166, .0), (.610, 1.016, .528, .136, .0), (.675, .966, .604, .098, .0), (.716, .905, .690, .048, .0)], 2.15)
    zampa_davanti(v, o['leg_fL_up'], o['leg_fL_low'], o['paw_fL'], (.120, .027, .572), 1.10, 1.14)
    zampa_dietro(v, o['leg_bL_up'], o['leg_bL_low'], o['paw_bL'], (.120, .027, -.552), 1.08, 1.06)
    artigli(b, piede(v, (.120, .033, .562), .144, .172, .080), 'paw_f', .036, .0092)
    artigli(b, piede(v, (.120, .030, -.530), .122, .156, .072), 'paw_b', .030, .0080)
    v.piu(Tronco([(.380, 1.040, .610, .136, .0), (.530, 1.064, .610, .160, .0), (.645, 1.086, .672, .154, .0), (.735, 1.102, .768, .132, .0), (.820, 1.100, .838, .108, .0), (.885, 1.082, .895, .082, .0)], 2.1),
          .080, PELO, 'collo')
    v.piu(Tubo([(0, .858, -.605), (0, .832, -.740), (0, .782, -.890), (0, .655, -1.095), (0, .520, -1.185), (0, .430, -1.225), (0, .365, -1.240)], [.046, .056, .070, .070, .054, .033, .011], n=5), .046, PELO, 'coda')
    L = Locale(giro(0, 9), o['head'], 1.37, [(-.05, -.05, 1.04, 1.04), (.17, .17, 1.04, 1.03), (.24, .230, 1.12, 1.10), (.37, .335, 1.26, 1.20)]); testa_di_canide(b, L, 1.10, rotto=-1)
    L.meno(v, Palla((.108, .206, .022), (.050, .034, .070), giro(2, -30)), .003, PELO)                               # l'orecchio sinistro: la punta strappata di sbieco e un morso
    L.meno(v, Palla((.113, .128, .010), (.032, .0110, .060), giro(2, 24)), .003, PELO)
    graffi(v, L, [[(-.018, .118, .135), (-.030, .106, .160), (-.041, .086, .184)], [(-.061, .032, .203), (-.061, .010, .222), (-.055, -.012, .242)],
                  [(-.043, .108, .118), (-.060, .088, .146), (-.071, .062, .162), (-.075, .034, .178), (-.069, .004, .204)], [(-.007, .100, .186), (-.023, .072, .212), (-.034, .046, .238), (-.040, .018, .262)]])
    fianco = Locale(np.eye(3), (0, 0, 0))
    graffi(v, fianco, [[(.26, .84, .555), (.26, .765, .520), (.26, .690, .470)], [(.26, .825, .490), (.26, .745, .455), (.26, .665, .405)], [(.26, .800, .425), (.26, .725, .390), (.26, .655, .345)]],
           .0120, .0030, FACCIA, 'spallaS')
    b.vietate.append((V(.18, .750, .465), .098, 'solo di qua'))
    freccia(b, (-.075, 1.02, .300), (-.40, .78, -.70), .350, 'chest'); freccia(b, (-.120, .96, .150), (-.75, .60, -.55), .190, 'chest', False)
    g = []
    for dove, verso, lunga, larga, alza, passo, tono in trasporta(GUIDE_LUPO, b.ossa_di('lupo'), o, 1.10):                  # la criniera: dalle spalle in su tutto è più lungo e più ritto
        m = float(liscio(.08, .42, dove[2]) * liscio(.52, .74, dove[1])) * (.35 if tono > .9 else 1); giu = float(liscio(.92, .76, dove[1]) * liscio(.42, .60, dove[2]))      # sul petto pende
        g.append((dove, verso, lunga * (1 + .55 * m) * (1 - .20 * giu), larga * (1 + .26 * m), alza * (1 + .45 * m if abs(dove[0]) < .06 else 1 - .30 * m) * (1 - .45 * giu), passo * (1 + .22 * m), tono * (1 - .35 * m)))
    b.guide = g + [(d, w, l * 1.35, q * 1.15, a, p * 1.12, t) if l > .09 else (d, w, l, q, a, p, t) for d, w, l, q, a, p, t in guide_in(L, GUIDE_TESTA_CANIDE)]

    def ciocche(pe):
        ciuffi_orecchie(pe, L, .95)
        z = np.linspace(.80, .18, 13); x = np.where(np.arange(13) % 2, .022, -.022)                                     # la cresta
        pe.cresce(np.stack([x, np.full(13, 1.16), z], 1), verso=(0, .16, -1), lunga=np.interp(z, [.18, .45, .70, .80], [.75, 1.1, 1.0, .70]), misure=(.300, .064, .62), apre=13, tono=.02, arriccia=10)
        pe.cresce([(0, .50, -1.24), (.024, .47, -1.20), (-.024, .47, -1.20), (0, .43, -1.235)], verso=(0, -1, -.20), misure=(.180, .054, .06), tono=.02, arriccia=9)
    b.ciocche = ciocche


SPECIE = {'lupo': lupo, 'lupo_capo': lupo_capo}


def raccogli():
    """Le altre specie stanno a gruppi in belve_<gruppo>.py, ognuno col suo dizionario SPECIE; lì si importa da `belve` quello che serve."""
    sys.modules.setdefault('belve', sys.modules[__name__])          # lanciato come programma questo file si chiama `__main__`: così non si carica due volte
    for f in sorted(QUI.parent.glob('belve_*.py')):
        if f.stem != 'belve_rete':
            SPECIE.update(__import__(f.stem).SPECIE)


# ------------------------------------------------------------------ l'anteprima
TINTE = {'pelo': (.185, .172, .162), 'ventre': (.56, .52, .46), 'criniera': (.055, .052, .055), SCURO: (.012, .010, .010), OCCHI: (.95, .50, .06), ZANNE: (.72, .62, .42), INTERNO: (.17, .035, .035),
         FACCIA: (.57, .17, .13), CRISTALLO: (.07, .79, .32), METALLO: (.08, .09, .11), ARTIGLI: (.02, .015, .012)}


def colora(r, tinte=TINTE):
    """All'incirca i colori che poi farà bestia.gdshaderinc: mantello dal tono, radici scure e punte chiare, ombre, spigoli."""
    a, m, c = (np.array(tinte[k]) for k in ('criniera', 'pelo', 'ventre')); t = r.tono[:, None]
    man = np.where(t < .5, a + (m - a) * liscio(.0, .42, t), m + (c - m) * liscio(.5, .95, t)) * (.62 + .62 * r.punta[:, None])
    col = np.where((r.casella == PELO)[:, None], man, np.array([tinte.get(k, (.2, .2, .2)) for k in range(11)])[r.casella])
    c = (unito(r.N) * unito(r.verso)).sum(1); buio = (r.casella == OCCHI) & ((c > .945) | (c < .62))
    col[buio] = (.01, .01, .012)
    return col * (.28 + .72 * r.lu[:, None]) * (1 + .22 * r.cv[:, None])


def fotografa(cartella, b, r, nome=None):
    """Foglio della rete finita: corpo, testa da vicino, alla distanza di gioco."""
    cartella = Path(cartella); cartella.mkdir(parents=True, exist_ok=True); nome = nome or b.nome
    col = colora(r); lu = np.where((r.casella == OCCHI)[:, None], col, 0)
    h = r.P[:, 1].max(); c = (0, h * .5, 0); k = h / 1.12
    f = 1 if b.bozza else 2
    tavola([disegna(r.P, r.N, r.T, col, y, s, (1000, 640), 2.5 * k, (0, h * .5, 0), lucore=lu, finezza=f) for y, s in ((90, 4), (38, 10), (0, 6), (215, 14))], 2).save(cartella / (nome + '.png'))
    if b.testa:
        c = b.testa((0, .01, .17)); g = .62 * b.testa.k / 1.18
        tavola([disegna(r.P, r.N, r.T, col, y, s, (760, 600), g, c, lucore=lu, finezza=f) for y, s in ((90, 3), (40, 8), (0, 4), (25, 38), (150, 18), (50, -22))], 3).save(cartella / (nome + '_testa.png'))
    tavola([disegna(r.P, r.N, r.T, col, y, 22, (420, 300), 5.2, (0, .5, 0), lucore=lu, finezza=f + 1) for y in (90, 35, 325, 215, 180, 0)], 3).save(cartella / (nome + '_lontano.png'))


def livelli_lontani(glb, nomi):
    """Nelle impostazioni d'importazione dice a Godot di rifondere, per i livelli di dettaglio, i punti sdoppiati agli spigoli: sennò si ferma al primo livello, e un
    lupo in fondo al prato costa 13 mila triangoli invece di 500. Le tangenti, che gli shader delle bestie non leggono, vanno tolte: il loro segno, a caso, tiene i
    punti separati."""
    s = IMPORTA.read_text(); a, resto = s.split('_subresources=', 1); dati, n = json.JSONDecoder().raw_decode(resto); mesh = dati.setdefault('meshes', {}); erano = json.dumps(dati)
    for q in glb.j['nodes']:
        if 'mesh' in q and q['name'] in nomi:
            mesh.setdefault('mostri_' + glb.j['meshes'][q['mesh']]['name'].replace('.', '_'), {})['lods/normal_merge_angle'] = 180.0
    if json.dumps(dati) != erano or 'ensure_tangents=true' in a:
        IMPORTA.write_text(a.replace('ensure_tangents=true', 'ensure_tangents=false') + '_subresources=' + json.dumps(dati, indent=0) + resto[n:]); print('importazione: livelli lontani di', ', '.join(nomi))


def main():
    a = argparse.ArgumentParser(); a.add_argument('--solo', default=''); a.add_argument('--foto'); a.add_argument('--file', default=str(FILE)); a.add_argument('--esce'); a.add_argument('--prova', action='store_true')
    a.add_argument('--bozza', action='store_true')
    raccogli(); a = a.parse_args(); glb = Glb(a.file); prima = glb.impronta(); a.prova |= a.bozza; nomi = a.solo.split(',') if a.solo else list(SPECIE)
    for nome in nomi:
        fa, da = SPECIE[nome] if isinstance(SPECIE[nome], tuple) else (SPECIE[nome], None)      # (funzione, specie): una specie che nel file non c'è, sulle ossa di quella
        if da:
            glb.nuova_specie(da, nome)
        b = Bestia(nome, glb); b.bozza = a.bozza; fa(b); b.passo *= 1.5 if a.bozza else 1; r = scolpisci(b)
        if a.foto:
            fotografa(a.foto, b, r)
        if not a.prova:
            metti_nel_file(glb, b, r)
    if not a.prova:
        esce = Path(a.esce or a.file); glb.scrivi(esce); print('cambiati:', ', '.join(Glb.differenze(prima, Glb(esce).impronta())))
        if esce.resolve() == FILE:
            livelli_lontani(glb, nomi)


if __name__ == '__main__':
    main()
