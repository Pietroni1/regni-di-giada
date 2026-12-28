"""I suoni del combattimento: colpi, lame, elementi, tecniche. Ognuno è una ricetta corta che mescola tre cose: registrazioni vere di
pubblico dominio, percussioni vere (materia.py) e suoni calcolati. I dB degli strati sono «quanto si sente», non quanto è alta l'onda.

Come è fatto un colpo che si sente: un **attacco** secco di pochi millesimi (dice «adesso»), un **corpo** fra 150 e 400 Hz (dice
quanto pesa, e si sente anche da un telefono), una **materia** (carne, ferro, pietra) e una **coda** corta. Nessuno ha una nota
riconoscibile, sennò dopo cento colpi sembra una canzone; ogni suono frequente ha più versioni, che il gioco alterna a caso.

Chi li suona, e quando: `godot/script/suoni_lotta.gd`."""
import numpy as np

import sintesi as S
from materia import (allarga, aria, botta, curva, ferro, finisci, ghiaia, gola, gong, legge, macerie, mono, percosso, piastra, registrato, rintocchi,
                     riverbera, rumore, satura, scarica, somma, spegne, taglia, tempo, tonfo, tuono, uno, urto, vetri)
from materia import fiamma as vampa
from sintesi import SR, dolce

RICETTE = {}
# Di alcuni suoni si fanno più prese e si tiene la migliore, come fa un fonico: qui il numero di quella scelta (`lotta.py --prese nome`)
PRESE = {'su_metallo_1': 3, 'su_metallo_2': 7, 'su_metallo_3': 9, 'su_pietra_1': 6, 'veleno': 2, 'ciclone': 11, 'bronzo': 9, 'drago_ruggito': 7,
         'lancia_luce_1': 2, 'raggio': 9, 'luce_colpo_1': 7, 'luce_colpo_2': 9, 'luce_colpo_3': 1, 'luce_colpo_4': 3, 'risveglio_lama': 3, 'onda_1': 4,
         'onda_2': 1, 'scossa_1': 8, 'scossa_2': 4, 'scossa_3': 4, 'frecce_pioggia': 10, 'ombra_passo_1': 8, 'ombra_passo_2': 9, 'pugnale_1': 11,
         'pugnale_2': 2, 'pugnale_3': 1, 'pugnale_4': 8, 'arco_1': 6, 'arco_2': 9, 'arco_3': 2, 'su_molle_1': 11, 'su_molle_2': 7, 'critico_1': 9,
         'critico_2': 10, 'critico_3': 6, 'parata_2': 8, 'vortice': 10, 'pugno_fuoco_3': 4, 'marchio_scoppia_1': 11, 'marchio_scoppia_2': 11,
         'raccoglie_1': 9, 'raccoglie_2': 3}


def ricetta(versioni=1, forza=-17.0, q=4, sembra=None, picco=-1.5, esce=0.03, alto=38.0):
    """Mette la funzione nel ricettario: `f(v, rng)` ritorna la versione v (0, 1, 2…). `sembra` = che cosa deve sembrarci all'orecchio
    artificiale (inizio dei nomi delle categorie, vedi orecchio.py)."""
    def dentro(f):
        for v in range(versioni):
            nome = f.__name__ + (f'_{v + 1}' if versioni > 1 else '')

            def fa(v=v, nome=nome):
                x = f(v, S.caso('lotta ' + nome + (f' {PRESE[nome]}' if PRESE.get(nome) else '')))
                return finisci(x, forza, picco, alto, esce), SR
            RICETTE[nome] = {'fa': fa, 'q': q, 'cartella': 'lotta', 'sembra': sembra}
        return f
    return dentro


# ------------------------------------------------------------------ lame e pugni nell'aria (il gesto: il culmine arriva a metà)
@ricetta(4, -19.0, sembra=('Whoosh', 'Arrow'))
def fendente(v, rng):
    """Lo spadone: un colpo di frusta grave e largo, col filo che fischia appena."""
    vera = legge(registrato('perc_swash'), (0.80, 0.90, 0.74, 0.98)[v])
    p = 0.095
    return somma(0.36, (vera, 0.012, 0), (aria(rng, 0.36, p, (820, 960, 720, 1050)[v], 0.6), 0, -3), (aria(rng, 0.30, p, 3600, 0.35, 0.7), 0, -15),
                 (taglia(percosso('piatti', 93), 0.3 + 0.2 * v, 0.5 + 0.2 * v, 0.06, 0.12), 0.03, -26))


@ricetta(4, -20.0, sembra=('Whoosh', 'Arrow', 'Whip', 'Whack'), alto=170)
def pugnale(v, rng):
    """Il pugnale: più stretto e più alto dello spadone."""
    vera = legge(registrato('perc_swash'), (1.30, 1.42, 1.55, 1.22)[v])
    return somma(0.25, (vera, 0.0, 0), (aria(rng, 0.25, 0.060, (1700, 2000, 2300, 1550)[v], 0.75), 0, -4), (aria(rng, 0.22, 0.060, 5600, 0.5, 0.8), 0, -11))


@ricetta(4, -20.0, sembra=('Whoosh', 'Arrow', 'Whack'))
def pugno(v, rng):
    """Il braccio e la manica del Monaco: aria spostata, stoffa che schiocca."""
    return somma(0.26, (legge(registrato('perc_swash'), (1.0, 1.12, 0.92, 1.2)[v]), 0.0, 0), (aria(rng, 0.26, 0.06, (430, 520, 380, 600)[v], 0.8), 0, -2), (botta(rng, 700, 4200, 0.020, 0.10, 0.005), 0.066, -11))


@ricetta(3, -19.0, sembra=('Arrow', 'Whoosh', 'Whack', 'Whip'))
def arco(v, rng):
    """La corda che scatta, il legno che si raddrizza, la freccia che se ne va."""
    corda = S.corda((98, 104, 93)[v], 0.30, 0.9, rng, t60=0.16, t60_alto=0.04, pizzico=0.5, unghia=0.25, tesa=60)
    legno = S.legno((310, 335, 290)[v], rng, t60=0.04, duro=0.5)
    return somma(0.34, (urto(rng, 330, 190, 0.016, 0.018, 900, 5200, 0, -4, -20), 0, 0), (corda, 0, -9), (legno, 0.003, -9), (legge(registrato('perc_swash'), (1.25, 1.35, 1.15)[v]), 0.012, 0),
                 (aria(rng, 0.32, 0.05, (2100, 2400, 1900)[v], 0.7, 1.5), 0.01, -7))


# ------------------------------------------------------------------ l'arma sul bersaglio
def _fradicio(rng, durata, da, a, cala):
    """Carne e stoffa che cedono: rumore a grumi."""
    n = int(durata * SR)
    grumi = np.clip(S.rumore(n, SR, rng, S.banda(18, 90, 1.0)), 0, 3) ** 1.5
    return botta(rng, da, a, cala, durata, 0.002, -3) * (0.35 + grumi)


@ricetta(4, -16.0, sembra=('Slap', 'Whack', 'Thump', 'Whip', 'Smash', 'Chop'))
def taglio(v, rng):
    """La lama che entra: il peso dello spadone, lo schiocco, lo strappo che lo segue, un filo di ferro."""
    peso = urto(rng, (300, 330, 270, 350)[v], (105, 115, 95, 120)[v], 0.050, 0.040, 700, 4600, -2, -5)
    schiocco = legge(taglia(percosso('batteria', 28), 0, 0.10, 0.0003, 0.07), (0.62, 0.70, 0.56, 0.78)[v])
    lama = ferro(rng, (610, 660, 570, 700)[v], 0.25, 0.10, duro=0.9)
    return riverbera(somma(0.34, (peso, 0, 0), (schiocco, 0.001, -8), (_fradicio(rng, 0.22, 700, 5200, 0.055), 0.014, -5), (lama, 0.001, -17)), 'corto', -22, 0.42)


@ricetta(4, -17.5, sembra=('Slap', 'Whack', 'Thump', 'Whip', 'Chop', 'Thunk', 'Finger'))
def punta(v, rng):
    """Il pugnale che affonda: secco, corto, più acuto."""
    peso = urto(rng, (430, 470, 400, 500)[v], (190, 210, 175, 220)[v], 0.026, 0.030, 1100, 6500, 0, -3, -16)
    return riverbera(somma(0.24, (peso, 0, 0), (_fradicio(rng, 0.14, 1200, 6500, 0.032), 0.010, -5), (ferro(rng, (1350, 1450, 1250, 1550)[v], 0.12, 0.05), 0, -19)), 'corto', -24, 0.30)


@ricetta(4, -15.5, sembra=('Thump', 'Whack', 'Slap', 'Thunk', 'Hands'))
def percossa(v, rng):
    """Il pugno di ferro: tutto corpo, col sacco che cede."""
    peso = urto(rng, (250, 275, 230, 290)[v], (88, 95, 80, 100)[v], 0.058, 0.044, 600, 3300, -3, -7, -9)
    sacco = legge(taglia(registrato('perc_impact1'), 0, 0.16, 0.0003, 0.10), (1.15, 1.28, 1.05, 1.4)[v])
    return riverbera(somma(0.34, (peso, 0, 0), (sacco, 0, -8), (legge(taglia(registrato('perc_snap2'), 0, 0.06, 0.0003, 0.04), 0.62), 0.002, -14)), 'corto', -20, 0.42)


@ricetta(4, -17.0, sembra=('Arrow', 'Thunk', 'Thump', 'Whack', 'Chop', 'Knock'))
def freccia(v, rng):
    """La freccia che si pianta e vibra."""
    asta = S.legno((470, 520, 430, 560)[v], rng, t60=0.13, duro=0.6)
    asta = asta * (1.0 + 0.8 * np.sin(2 * np.pi * (38, 42, 35, 46)[v] * np.arange(len(asta)) / SR))
    return riverbera(somma(0.28, (urto(rng, (360, 390, 330, 420)[v], (150, 165, 140, 175)[v], 0.030, 0.026, 900, 5600, -1, -4, -14), 0, 0), (asta, 0.003, -11), (_fradicio(rng, 0.10, 700, 3600, 0.025), 0.006, -9)), 'corto', -24, 0.34)


# ------------------------------------------------------------------ di che cosa è fatto il bersaglio (si aggiunge al colpo dell'arma)
@ricetta(3, -19.0, sembra=('Clang', 'Chink', 'Ding', 'Zing', 'Smash', 'Breaking', 'Whack', 'Metal', 'Hammer'))
def su_metallo(v, rng):
    """Armature e ferraglia: la lama che rimbalza."""
    lastra = piastra(rng, (930, 840, 1030)[v], 0.90, 0.72, 21, 0.62, 0.74)
    return riverbera(somma(0.90, (lastra, 0, 0), (botta(rng, 1800, 13000, 0.005, 0.08), 0, -6), (legge(taglia(percosso('piatti', 81), 0, 0.38, 0.0003, 0.25), 1.2), 0, -13), (urto(rng, 420, 170, 0.03, 0.03, 900, 6000), 0, -4)), 'corto', -14, 1.0)


@ricetta(3, -18.0, sembra=('Smash', 'Breaking', 'Crushing', 'Crack', 'Knock', 'Chop', 'Whack', 'Thunk', 'Crunch'))
def su_pietra(v, rng):
    """Terracotta, statue, golem: il coccio che si scheggia."""
    coccio = S.rintocco((690, 760, 610)[v], 0.10, rng, SR, [(1, 1), (1.83, .8), (2.9, .6), (4.3, .4)], 0.045, 0.8, 0.003, 1.0)
    return riverbera(somma(0.55, (urto(rng, 380, 160, 0.03, 0.035, 700, 4200), 0, 0), (coccio, 0, -7), (ghiaia(rng, 0.5, 700, 4800, 40, 0.10), 0, -3), (macerie(rng, 0.45, 14, 700, 3000, 1.5, 0.85), 0.03, -11)), 'corto', -18, 0.7)


@ricetta(3, -19.0, sembra=('Whoosh', 'Wind', 'Breathing', 'Sound effect', 'Singing bowl', 'Chime', 'Gasp', 'Sigh'))
def su_spirito(v, rng):
    """Spettri e lanterne: la lama ci passa dentro, e qualcosa ansima."""
    t = tempo(0.55)
    fiato = S.bande_mobili(len(t), SR, rng, curva(0.55, (0, 1500), (0.10, 760), (0.55, 380)), 0.45, dolce(t / 0.02) * np.exp(-t / 0.13))
    vetro = rintocchi(rng, 0.55, [(415, 440, 392)[v], (587, 622, 554)[v]], S.VETRO, 0.5, 0.35, 0.02) * dolce(t / 0.03)
    return riverbera(somma(0.55, (fiato, 0, 0), (vetro, 0, -8), (aria(rng, 0.30, 0.06, 620, 0.7), 0, -4)), 'aperto', -13, 0.9)


@ricetta(3, -18.0, sembra=('Wood', 'Knock', 'Chop', 'Whack', 'Thunk', 'Tap', 'Crack', 'Breaking'))
def su_legno(v, rng):
    """Manichini, tronchi, scudi di legno."""
    return riverbera(somma(0.32, (S.legno((300, 335, 270)[v], rng, t60=0.09, duro=0.67), 0, 0), (S.legno((485, 560, 450)[v], rng, t60=0.05, duro=0.7), 0, -7), (botta(rng, 750, 3400, 0.022, 0.2), 0, -5), (urto(rng, 300, 130, 0.03, 0.03), 0, 0),
                           (macerie(rng, 0.12, 6, 600, 2600, 1, 0.8), 0.004, -15)), 'corto', -18, 0.42)


@ricetta(2, -18.0, sembra=('Squish', 'Splash', 'Splat', 'Slap', 'Whack', 'Plop', 'Chewing', 'Crunch', 'Liquid'))
def su_molle(v, rng):
    """Funghi e creature di melma."""
    n = int(0.34 * SR)
    y = np.zeros(n)
    for _ in range(26):
        q = 0.2 * rng.random() ** 1.6
        b = S.bolla(rng.uniform(420, 1900), rng, SR, sale=0.25) * rng.uniform(0.3, 1.0)
        i = int(q * SR)
        y[i:i + len(b)] += b[:n - i]
    return riverbera(somma(0.34, (y, 0.004, -2), (_fradicio(rng, 0.26, 260, 2600, 0.06), 0, 0), (urto(rng, 240, 100, 0.03, 0.03, 400, 2200), 0, -3)), 'corto', -22, 0.42)


@ricetta(3, -16.0, sembra=('Whip', 'Whack', 'Slap', 'Smash', 'Breaking', 'Crack', 'Gunshot', 'Clang', 'Burst'))
def critico(v, rng):
    """In più sopra al colpo, quando è critico: lo schiocco, l'osso, un colpo di sole basso e il filo che canta."""
    schiocco = botta(rng, 1600, 11000, 0.012, 0.12)
    osso = ghiaia(rng, 0.12, 700, 3800, 60, 0.04)
    canta = piastra(rng, (1350, 1500, 1230)[v], 0.70, 0.55, 14, 0.5, 0.7) * dolce(tempo(0.70) / 0.010)
    return riverbera(somma(0.75, (schiocco, 0, 0), (osso, 0.004, -2), (tonfo(150, 46, 0.09, 0.03, 2.4), 0, -4), (urto(rng, 340, 110, 0.055, 0.050), 0, 0), (taglia(percosso('sparo', 60), 0, 0.5, 0.0005, 0.2), 0, -7), (canta, 0.012, -12)), 'corto', -16, 0.85)


@ricetta(3, -17.0, sembra=('Thump', 'Whack', 'Slap', 'Thunk', 'Knock', 'Smash'))
def subito(v, rng):
    """Un colpo preso: cupo, vicino, con le piastre che sbattono."""
    piastre = sum(np.pad(piastra(rng, rng.uniform(900, 1500), 0.10, 0.06), (int(q * SR), int(0.36 * SR)))[:int(0.36 * SR)] * g for q, g in ((0.004, 1.0), (0.034, 0.6), (0.071, 0.35)))
    return riverbera(somma(0.36, (urto(rng, (230, 255, 210)[v], (80, 88, 74)[v], 0.062, 0.040, 420, 2600, -3, -10, -10), 0, 0), (piastre, 0, -17), (_fradicio(rng, 0.14, 240, 1500, 0.04), 0.01, -9)), 'corto', -20, 0.45)


@ricetta(2, -18.0, sembra=('Glass', 'Chink', 'Clang', 'Ding', 'Bell', 'Chime', 'Whack', 'Singing bowl'))
def parata(v, rng):
    """Uno scudo di giada che incassa."""
    return riverbera(somma(0.7, (rintocchi(rng, 0.7, [(740, 831)[v], (1109, 1245)[v]], S.GIADA, 0.45, 0.7, 0.5), 0, 0), (urto(rng, 260, 110, 0.035, 0.03), 0, -2), (macerie(rng, 0.25, 12, 2600, 8000), 0.01, -12)), 'corto', -16, 0.8)


# ------------------------------------------------------------------ il fulmine e il ferro (Lama)
@ricetta(2, -14.5, sembra=('Thunder', 'Explosion', 'Eruption', 'Burst', 'Artillery', 'Gunshot'))
def tuono_colpo(v, rng):
    """Un fulmine che cade lì: lo strappo, lo schianto, il brontolio che se ne va."""
    strappo = scarica(rng, 0.10, 2600, 0.05, 900, 13000, 0.2)
    colpo = taglia(percosso('sparo', (43, 48)[v]), 0, 1.3, 0.0005, 0.5)
    return somma(2.0, (strappo, 0, -2), (tuono(rng, 2.0, 22, 1700, 5, 0.0030, 0.62), 0.028, 0), (colpo, 0.03, -5), (tonfo(120, 38, 0.24, 0.06, 2.6), 0.03, -4))


@ricetta(3, -18.0, sembra=('Electric', 'Crackle', 'Burst', 'Static', 'Buzz', 'Firecracker', 'Fireworks', 'Whip', 'Zipper', 'Sizzle', 'Spray', 'Cap gun'))
def scossa(v, rng):
    """Un arco elettrico fra due punti."""
    d = 0.55
    y = scarica(rng, d, (900, 830, 760)[v], (0.15, 0.17, 0.16)[v], 600, 9000, 0.25, 1.6)
    y = y * (0.4 + 0.6 * np.clip(S.rumore(len(y), SR, rng, S.banda(24, 95, 1.0)), 0, 3) ** 1.5)
    return riverbera(somma(d, (y, 0, 0), (botta(rng, 700, 9000, 0.016, 0.2), 0, -4), (tonfo(190, 80, 0.03), 0, -10)), 'corto', -18, 0.65)


@ricetta(2, -15.5, sembra=('Smash', 'Breaking', 'Crushing', 'Explosion', 'Rumble', 'Burst', 'Eruption', 'Thump', 'Boom'))
def roccia(v, rng):
    """La terra che scoppia: il botto sotto, le lastre che si alzano, i sassi che ricadono."""
    botto = legge(registrato('perc_impact1'), (0.74, 0.84)[v])
    return riverbera(somma(1.5, (taglia(percosso('sparo', (36, 43)[v]), 0, 1.2, 0.0005, 0.5), 0, -4), (urto(rng, 280, 85, 0.085, 0.080, 350, 4000), 0, 0), (tonfo(110, 38, 0.19, 0.05, 2.4), 0, -3), (botto, 0, -7),
                           (ghiaia(rng, 1.4, 260, 3400, 30, 0.36), 0.01, -1), (macerie(rng, 1.2, 60, 320, 2600, 1.8, 0.9), 0.05, -11)), 'aperto', -15, 2.1)


@ricetta(1, -16.0, sembra=('Rumble', 'Smash', 'Breaking', 'Crushing', 'Explosion', 'Crack', 'Thunder', 'Crunch', 'Eruption', 'Burst'))
def terra(v, rng):
    """Radici del Monte: il suolo che si fende tutto attorno, uno schianto dietro l'altro, e sotto trema."""
    y = np.zeros(int(1.8 * SR))
    for i, q in enumerate(np.cumsum(rng.uniform(0.05, 0.13, 8))):
        c = somma(0.45, (urto(rng, rng.uniform(280, 420), 110, 0.05, 0.06, 320, 3600), 0, 0), (ghiaia(rng, 0.45, 300, 3200, 38, 0.13), 0, -2), (taglia(percosso('sparo', 48 + int(rng.integers(0, 10))), 0, 0.4, 0.0005, 0.2), 0, -7))
        k = int(q * SR)
        y[k:k + len(c)] += c[:len(y) - k] * (1.0 - 0.07 * i) * rng.uniform(0.6, 1.0)
    trema = rumore(1.8, rng, 28, 130, 0.8, -3) * curva(1.8, (0, 0.2), (0.25, 1), (0.9, 0.7), (1.8, 0))
    return riverbera(somma(1.8, (y, 0, 0), (trema, 0, -6), (tonfo(90, 36, 0.20, 0.06, 2.2), 0, -3), (ghiaia(rng, 1.6, 240, 2400, 24, 0.5), 0.1, -5)), 'aperto', -15, 2.4)


@ricetta(2, -15.5, sembra=('Clang', 'Smash', 'Breaking', 'Gong', 'Whack', 'Thunk', 'Metal', 'Explosion', 'Bell', 'Zing', 'Hammer', 'Burst'))
def lama_cade(v, rng):
    """Una spada alta come una casa che si pianta: l'aria che fende, il ferro che canta, la terra che cede."""
    scende = aria(rng, 0.22, 0.16, 1500, 0.6, 1.4)
    canta = piastra(rng, (560, 640)[v], 1.6, 1.3, 20, 0.8, 0.86)
    p = 0.15
    return riverbera(somma(1.9, (scende, 0, -9), (urto(rng, 280, 82, 0.075, 0.060, 500, 4600), p, 0), (taglia(percosso('sparo', (48, 43)[v]), 0, 1.0, 0.0005, 0.4), p, -4), (tonfo(120, 42, 0.13, 0.04, 2.2), p, -3), (canta, p, -4),
                           (botta(rng, 1500, 12000, 0.014, 0.2), p, -4), (ghiaia(rng, 1.2, 300, 3400, 34, 0.25), p, -5)), 'aperto', -16, 2.3)


@ricetta(1, -14.5, sembra=('Clang', 'Smash', 'Breaking', 'Explosion', 'Burst', 'Hammer', 'Thunk', 'Boom', 'Eruption', 'Whack', 'Artillery'))
def martello(v, rng):
    """Martello del Monte: un'incudine grande come una stalla."""
    incudine = piastra(rng, 760, 1.4, 1.1, 18, 0.7, 0.82)
    return riverbera(somma(1.8, (tonfo(135, 36, 0.22, 0.05, 2.8), 0, -1), (urto(rng, 300, 78, 0.10, 0.08, 420, 4600), 0, 0), (taglia(percosso('sparo', 36), 0, 1.4, 0.0005, 0.6), 0, -2), (incudine, 0, -7), (ghiaia(rng, 1.6, 260, 3400, 28, 0.45), 0.01, -2)), 'aperto', -14, 2.5)


@ricetta(2, -18.0, sembra=('Whoosh', 'Wind', 'Arrow', 'Sound effect'))
def carica(v, rng):
    """Una carica, uno slancio: l'aria che si apre davanti."""
    vera = legge(registrato('ambi_swoosh'), (1.9, 2.2)[v])
    return somma(0.70, (aria(rng, 0.70, 0.26, (520, 600)[v], 0.95, 1.1), 0, 0), (taglia(vera, 0.05, 0.75, 0.02, 0.3), 0, -5), (legge(registrato('perc_swash'), 0.62), 0.08, -4))


# ------------------------------------------------------------------ il fuoco e il respiro (Monaco)
@ricetta(2, -17.0, sembra=('Fire', 'Whoosh', 'Explosion', 'Burst', 'Eruption', 'Crackle', 'Wind', 'Roar', 'Arrow'))
def fiamma(v, rng):
    """Una vampata."""
    d = 1.15
    return riverbera(somma(d, (vampa(rng, d, 0.10, (470, 560)[v], 1.15, 0.9, 0.80), 0, 0), (botta(rng, 120, 1400, 0.05), 0, -4), (taglia(percosso('sparo', 48), 0, 0.8, 0.002, 0.3), 0, -11), (tonfo(130, 60, 0.05), 0, -9)), 'aperto', -19, 1.5)


@ricetta(3, -16.0, sembra=('Whack', 'Thump', 'Explosion', 'Fire', 'Burst', 'Whoosh', 'Slap', 'Eruption', 'Thunk'))
def pugno_fuoco(v, rng):
    """Il pugno che lascia la fiamma addosso."""
    return riverbera(somma(0.75, (urto(rng, (260, 285, 240)[v], (86, 94, 80)[v], 0.060, 0.046, 550, 3400, -2, -6, -10), 0, 0), (vampa(rng, 0.72, 0.05, (520, 590, 470)[v], 1.2, 0.8, 0.8), 0.012, -3), (taglia(percosso('sparo', 55), 0, 0.4, 0.0005, 0.2), 0, -9)), 'corto', -18, 0.85)


@ricetta(2, -17.0, sembra=('Whoosh', 'Wind', 'Arrow', 'Explosion', 'Sound effect', 'Fire'))
def onda(v, rng):
    """L'onda del respiro che parte dalle mani: un muro d'aria calda."""
    return riverbera(somma(0.95, (legge(registrato('perc_swash'), (0.55, 0.62)[v]), 0, 0), (legge(registrato('perc_swash'), (0.95, 1.05)[v]), 0.05, -3), (aria(rng, 0.70, 0.12, (620, 700)[v], 0.9, 1.0), 0, -4), (vampa(rng, 0.90, 0.20, 460, 1.2, 0.7, 0.4), 0.05, -9)), 'aperto', -19, 1.3)


@ricetta(1, -17.5, sembra=('Gong', 'Singing bowl', 'Bell', 'Clang', 'Church bell', 'Chime', 'Tubular'))
def bronzo(v, rng):
    """Pelle di Bronzo: un gong che si accorda alla pelle."""
    d = 2.3
    velo = piastra(rng, 212, d, 2.4, 9, 0.34, 0.82, 0.003)
    return riverbera(somma(d, (gong(d), 0, 0), (velo, 0, -3), (urto(rng, 220, 80, 0.05, 0.03), 0, -7)), 'aperto', -11, 3.0)


@ricetta(1, -18.0, sembra=('Wind', 'Whoosh', 'Sound effect', 'Rumble', 'Hum'))
def vortice(v, rng):
    """Vortice Interiore: l'aria che gira e si stringe verso il centro."""
    d = 1.25
    t = tempo(d)
    giro = 0.35 + 0.65 * np.sin(np.pi * np.cumsum(curva(d, (0, 3.0), (d, 9.0))) / SR) ** 2
    y = S.bande_mobili(len(t), SR, rng, curva(d, (0, 420), (0.95, 1300), (d, 1700)), 0.9, giro * curva(d, (0, 0.08), (0.85, 1.0), (1.0, 0.9), (d, 0)))
    return riverbera(somma(1.5, (y, 0, 0), (legge(registrato('perc_swash'), 0.7)[::-1], 0.72, -3), (urto(rng, 260, 90, 0.06, 0.05), 1.10, -2), (tonfo(70, 110, 0.4, 0.5, 1.2, 1.0) * dolce(tempo(1.0) / 0.5), 0.1, -12)), 'aperto', -18, 1.9)


@ricetta(1, -19.0, sembra=('Singing bowl', 'Bell', 'Chime', 'Gong', 'Music'), esce=0.4)
def meditazione(v, rng):
    """La ciotola di chi medita."""
    d = 2.6
    t = tempo(d)
    ciotola = rintocchi(rng, d, [196.0, 293.7], [(1.0, 1.0), (2.71, 0.42), (5.04, 0.16), (8.0, 0.05)], 4.5, 0.4, 0.03, 0.35)
    fiato = S.bande_mobili(len(t), SR, rng, curva(d, (0, 420), (1.2, 760), (d, 380)), 0.7, np.sin(np.pi * np.clip(t / d, 0, 1)) ** 2)
    return riverbera(somma(d, (ciotola, 0, 0), (fiato, 0, -11)), 'aperto', -11, 3.0)


def _ruggito(rng, d, nota, sale, spazio='aperto', coda=-13.0, bocca=(0.72, 1.05, 1.0, 0.72)):
    """Due gole insieme, una un'ottava sotto: la nota sale quasi del doppio mentre la bocca si apre."""
    punti = ((0, 0), (0.08 * d, 0.6), (0.24 * d, 1.0), (0.60 * d, 0.85), (d, 0))
    alto = gola(rng, d, ((0, nota * 0.7), (0.2 * d, nota * sale), (0.55 * d, nota * sale * 0.9), (d, nota * 0.6)), punti, 'drago', bocca, 0.93, 0.21, 0.12, 0.10, (22, 85))
    basso = gola(rng, d, ((0, nota * 0.35), (0.2 * d, nota * sale * 0.5), (0.55 * d, nota * sale * 0.45), (d, nota * 0.3)), punti, 'orso', (0.65, 0.95, 0.65), 0.74, 0.4, 0.3, 0.10, (22, 85))
    return riverbera(somma(d, (satura(alto, 3.2), 0, 0), (satura(basso, 2.5), 0, -8), (rumore(d, rng, 35, 140, 0.8, -3) * np.sin(np.pi * tempo(d) / d), 0, -18)), spazio, coda, d + 1.1)


@ricetta(1, -14.0, sembra=('Roar', 'Growling', 'Roaring', 'Animal', 'Bellow', 'Wild animals'))
def drago_ruggito(v, rng):
    """Il drago in cima alla spira: apre la bocca e la valle trema."""
    return _ruggito(rng, 1.75, 160.0, 1.86)


# ------------------------------------------------------------------ la luce e la giada (Mistico)
def _scintille(rng, durata, quante, da=1900.0, a=6800.0, stringe=1.3, t60=0.35):
    """Polvere di vetro che cade: tante note altissime, ognuna un soffio."""
    n = int(round(durata * SR))
    y = np.zeros(n)
    for _ in range(quante):
        i = int(durata * 0.85 * rng.random() ** stringe * SR)
        x = S.rintocco(da * (a / da) ** rng.random(), 0.45, rng, SR, S.VETRO, t60 * rng.uniform(0.5, 1.3), 0.3, 0.002, 0.03) * rng.uniform(0.25, 1.0) ** 1.5
        y[i:i + len(x)] += x[:n - i]
    return y


def _coro(rng, durata, note, forza, tratto=((620, 90, 1.0), (1080, 110, 0.55), (2600, 220, 0.16))):
    """Un velo di voci su una «a» lontana: il caldo che sta sotto alla luce."""
    t = tempo(durata)
    y = np.zeros(len(t))
    for f0 in note:
        for _ in range(3):
            f = f0 * 2 ** ((rng.uniform(-9, 9) + 9 * np.sin(2 * np.pi * rng.uniform(4.4, 5.8) * t + rng.uniform(0, 6))) / 1200)
            fase = 2 * np.pi * np.cumsum(f) / SR
            for k in range(1, 15):
                y += np.sin(k * fase + rng.uniform(0, 6)) * sum(g / (1 + ((k * f0 - c) / b) ** 2) for c, b, g in tratto) / k ** 0.7
    return y * curva(durata, *forza)


def _zing(durata, f0, f1, armoniche=((1, 1.0), (1.5, 0.5), (2.01, 0.35), (3.02, 0.2))):
    """Una nota che scivola: la scia di qualcosa che cade dal cielo."""
    t = tempo(durata)
    f = f0 * (f1 / f0) ** (t / durata)
    fase = 2 * np.pi * np.cumsum(f) / SR
    return sum(g * np.sin(k * fase) for k, g in armoniche) * dolce(t / (durata * 0.5)) * dolce((durata - t) / 0.012)


@ricetta(2, -25.0, sembra=('Chime', 'Singing bowl', 'Music', 'Hum', 'Choir', 'Whoosh', 'Wind', 'Synthesizer', 'Glass', 'Tinkle', 'Harp'), picco=-6.0, esce=0.06)
def raccoglie(v, rng):
    """La luce che si raccoglie nelle mani di chi lancia: sale, si stringe, e finisce dove comincia il dardo (1,15 s)."""
    d = 1.25
    t = tempo(d)
    sale = curva(d, (0, 0.0), (0.25, 0.25), (1.15, 1.0), (d, 0.0))
    fiato = S.bande_mobili(len(t), SR, rng, 420.0 * 3.4 ** (t / d), 0.8, sale ** 1.3)
    polvere = _scintille(rng, d, 26, 1900, 6400, 0.75, 0.30)[:len(t)] * sale
    voci = _coro(rng, d, ((293.7, 440.0), (329.6, 493.9))[v], ((0, 0), (0.4, 0.3), (1.15, 1), (d, 0)))
    return riverbera(somma(d, (voci, 0, 0), (fiato, 0, -5), (polvere, 0, -5)), 'aperto', -17, 1.6)


@ricetta(3, -19.5, sembra=('Whoosh', 'Arrow', 'Zing', 'Chime', 'Glass', 'Sound effect', 'Ding', 'Tinkle', 'Chink'))
def luce_dardo(v, rng):
    """Una scheggia di luce che parte dalla mano."""
    d = 0.34
    return riverbera(somma(d + 0.2, (legge(registrato('perc_swash'), (1.45, 1.6, 1.3)[v]), 0, 0), (aria(rng, d, 0.05, (2600, 3000, 2300)[v], 0.6, 1.2), 0, -5), (_zing(0.16, (880, 988, 784)[v], (1760, 1976, 1568)[v]), 0, -9),
                           (rintocchi(rng, 0.5, [(1760, 1976, 1568)[v]], S.VETRO, 0.35, 0.35, 0.03), 0.02, -8)), 'aperto', -17, 0.9)


@ricetta(4, -17.5, sembra=('Glass', 'Chink', 'Shatter', 'Breaking', 'Ding', 'Chime', 'Clang', 'Tinkle', 'Smash'))
def luce_colpo(v, rng):
    """La luce che arriva: un vetro sottile che scoppia, e sotto un colpo vero."""
    f = (1175, 1319, 1047, 1397)[v]
    return riverbera(somma(0.60, (urto(rng, 360, 140, 0.034, 0.034, 900, 5600), 0, 0), (vetri(rng, 0.45, 24, 2700, 10500, 1.6, 0.11), 0, -2), (rintocchi(rng, 0.6, [f, f * 1.5], S.VETRO, 0.45, 0.55, 0.15), 0, -8), (_scintille(rng, 0.5, 9), 0.03, -11)), 'aperto', -17, 1.0)


@ricetta(2, -16.0, sembra=('Glass', 'Shatter', 'Breaking', 'Smash', 'Explosion', 'Clang', 'Zing', 'Chime', 'Whoosh', 'Burst'))
def lancia_luce(v, rng):
    """Una lancia di luce che scende e si pianta."""
    p = 0.13
    return riverbera(somma(1.2, (_zing(0.135, (3300, 3700)[v], (980, 1100)[v]), 0, -10), (aria(rng, 0.20, 0.13, 2600, 0.7, 1.5), 0, -7), (urto(rng, 330, 100, 0.060, 0.055, 700, 5200), p, 0), (tonfo(140, 50, 0.09), p, -7), (botta(rng, 1600, 12000, 0.012, 0.2), p, -4),
                           (taglia(percosso('sparo', 60), 0, 0.6, 0.0005, 0.25), p, -6), (vetri(rng, 0.8, 50, 2300, 10500, 1.9, 0.16), p, -2), (rintocchi(rng, 1.0, [(784, 880)[v], (1175, 1319)[v]], S.VETRO, 0.9, 0.55, 0.1), p, -9)), 'aperto', -15, 2.0)


@ricetta(1, -19.0, sembra=('Wind chime', 'Chime', 'Tinkle', 'Jingle', 'Ding', 'Glass', 'Bell', 'Chink'))
def stelle(v, rng):
    """Una manciata di stelle."""
    return riverbera(somma(1.5, (_scintille(rng, 1.4, 42, 1500, 6200, 1.1, 0.5), 0, 0), (taglia(percosso('batteria', 84, 90, 2.5), 0.1, 1.5, 0.05, 0.6), 0, -5)), 'aperto', -13, 2.2)


@ricetta(1, -18.0, sembra=('Chime', 'Singing bowl', 'Bell', 'Harp', 'Music', 'Tinkle', 'Choir', 'Ding'), esce=0.3)
def cura(v, rng):
    """La vita che torna: cinque lastre di giada che salgono, un fiato caldo, polvere di vetro."""
    d = 1.7
    return riverbera(somma(d, (rintocchi(rng, d, [293.7, 392.0, 440.0, 587.3, 784.0], S.GIADA, 1.4, 0.35, 0.03, 0.065), 0, 0), (_coro(rng, d, (293.7, 440.0), ((0, 0), (0.35, 1), (0.8, 0.7), (d, 0))), 0, -7), (_scintille(rng, 1.2, 16), 0.3, -11)), 'aperto', -12, 2.4)


@ricetta(1, -17.5, sembra=('Singing bowl', 'Bell', 'Chime', 'Ding', 'Glass', 'Gong', 'Music', 'Whoosh'), esce=0.2)
def scudo(v, rng):
    """Lo scudo di giada che si chiude attorno: l'aria che gira e una coppa che risuona."""
    d = 1.4
    return riverbera(somma(d, (aria(rng, 0.5, 0.22, 900, 0.9, 1.1), 0, -4), (rintocchi(rng, d, [349.2, 523.3, 698.5], S.GIADA, 1.4, 0.55, 0.08, 0.03), 0.16, 0), (urto(rng, 260, 110, 0.04, 0.03), 0.16, -6), (_scintille(rng, 0.7, 10), 0.2, -12)), 'aperto', -13, 2.0)


@ricetta(1, -16.5, sembra=('Shatter', 'Glass', 'Breaking', 'Smash', 'Chink', 'Dishes'))
def scudo_rompe(v, rng):
    """Lo scudo che va in pezzi."""
    return riverbera(somma(1.0, (urto(rng, 380, 140, 0.045, 0.035, 900, 6500), 0, -2), (vetri(rng, 0.95, 60, 2300, 11000, 2.0, 0.14), 0, 0), (piastra(rng, 1900, 0.8, 0.30, 18, 0.45, 0.9), 0, -5), (botta(rng, 2500, 14000, 0.012, 0.2), 0, -4)), 'corto', -14, 1.3)


def _scivola(y, semitoni, in_quanto):
    """La nota che cade: si rilegge sempre più piano."""
    t = tempo(len(y) / SR)
    return legge(y, 2.0 ** (-semitoni / 12.0 * dolce(t / in_quanto)))


@ricetta(1, -14.5, sembra=('Thump', 'Thunk', 'Boom', 'Bass', 'Drum', 'Bang'), esce=0.2)
def barcolla(v, rng):
    """Un colpo grosso preso in pieno, da una zona che si è aperta a terra: un tonfo sordo e una corda bassa che si allenta. Tutto si ferma."""
    y = S.corda(S.hz('re3'), 1.1, 1.0, rng, t60=1.1, t60_alto=0.15, pizzico=0.3, unghia=0.2, tesa=40)
    x = somma(1.0, (urto(rng, 260, 70, 0.10, 0.07, 400, 3000), 0, 0), (tonfo(120, 38, 0.16, 0.05, 2.2, 0.8), 0, 0), (_scivola(y, 9, 0.7), 0.01, -7))
    return riverbera(mono(x), 'corto', -17)


@ricetta(1, -17.0, sembra=('Gong', 'Drum', 'Thump', 'Cymbal', 'Music', 'Whoosh', 'Timpani', 'Knock'))
def sigillo(v, rng):
    """Il Sigillo del Silenzio: l'aria che si richiude, un colpo di legno, e poi niente."""
    dentro = taglia(percosso('rovescio', 60, 100, 2.5), 0.0, None)
    k = int(np.argmax(np.abs(dentro)))
    dentro = taglia(dentro[max(0, k - int(0.42 * SR)):k], 0, None, 0.1, 0.004)
    p = len(dentro) / SR
    return somma(1.1, (dentro, 0, -3), (urto(rng, 260, 86, 0.06, 0.03, 420, 2600), p, 0), (S.legno(196, rng, t60=0.16, duro=0.6), p, -3), (tonfo(98, 49, 0.12, 0.05, 1.8), p, -4), (rintocchi(rng, 0.6, [147.0, 220.0], S.GIADA, 0.35, 0.6, 0.1), p, -7))


@ricetta(1, -17.5, sembra=('Wind', 'Whoosh', 'Storm'), esce=0.3)
def ciclone(v, rng):
    """L'Occhio del Ciclone: il vento che gira attorno a chi lo tiene."""
    d = 2.2
    t = tempo(d)
    g = np.sin(2 * np.pi * 3.2 * t)
    trema = np.clip(1 + 0.45 * S.rumore(len(t), SR, rng, S.banda(7, 28, 1.0)), 0.1, 3)
    vento = S.bande_mobili(len(t), SR, rng, 230 * (1 + 0.24 * g) * curva(d, (0, 0.7), (0.5, 1.25), (d, 0.7)), 1.7, (0.74 + 0.26 * g) * trema * curva(d, (0, 0), (0.3, 1), (1.5, 0.8), (d, 0)), 40, 12000, 6)
    return riverbera(vento, 'aperto', -24, 2.5)


@ricetta(1, -16.5, sembra=('Hum', 'Zing', 'Choir', 'Music', 'Synthesizer', 'Explosion', 'Whoosh', 'Glass'), esce=0.2)
def raggio(v, rng):
    """Un fascio di luce che scende dal cielo e brucia."""
    d = 1.2
    t = tempo(d)
    fuoco = S.bande_mobili(len(t), SR, rng, curva(d, (0, 2800), (0.2, 1700), (d, 800)), 1.1, curva(d, (0, 0.2), (0.06, 1), (0.6, 0.7), (d, 0)))
    return riverbera(somma(d, (urto(rng, 340, 90, 0.07, 0.06, 600, 5200), 0.03, 0), (taglia(percosso('sparo', 55), 0, 0.9, 0.0005, 0.4), 0.03, -6), (fuoco, 0, -1), (_coro(rng, d, (220.0, 330.0, 440.0), ((0, 0.3), (0.05, 1), (0.6, 0.8), (d, 0))), 0, -9),
                           (vetri(rng, 1.0, 40, 2300, 10500, 1.4, 0.16), 0.03, -8)), 'aperto', -15, 2.0)


# ------------------------------------------------------------------ l'ombra (Ombra)
def _risucchio(rng, durata, da=380.0, a=1500.0):
    """Il fiato tirato dentro: cresce, si schiarisce e si ferma di colpo."""
    t = tempo(durata)
    return S.bande_mobili(len(t), SR, rng, da * (a / da) ** (t / durata), 0.75, (t / durata) ** 2.2) * dolce((durata - t) / 0.006)


@ricetta(2, -19.0, sembra=('Whoosh', 'Breathing', 'Gasp', 'Arrow', 'Sound effect', 'Sigh', 'Wind'))
def ombra_passo(v, rng):
    """Sparire in un posto e uscire in un altro."""
    p = 0.17
    return riverbera(somma(0.60, (_risucchio(rng, p, (420, 360)[v], (1900, 1600)[v]), 0, -2), (legge(registrato('perc_swash'), (0.72, 0.64)[v]), p - 0.02, 0), (urto(rng, 210, 70, 0.05, 0.03, 300, 1600), p, -5)), 'aperto', -16, 1.1)


@ricetta(4, -18.0, sembra=('Whoosh', 'Arrow', 'Whip', 'Whack', 'Sound effect', 'Scrape'))
def ombra_lama(v, rng):
    """Un taglio d'ombra: più scuro di una lama, col ferro che striscia."""
    return riverbera(somma(0.42, (legge(registrato('perc_swash'), (0.95, 1.08, 0.86, 1.2)[v]), 0, 0), (aria(rng, 0.34, 0.07, (640, 740, 560, 830)[v], 0.8), 0, -3), (taglia(percosso('piatti', 93), 0.2 + 0.15 * v, 0.44 + 0.15 * v, 0.05, 0.12), 0.02, -13),
                           (botta(rng, 160, 700, 0.04), 0.06, -7)), 'corto', -18, 0.55)


@ricetta(1, -19.0, sembra=('Sizzle', 'Hiss', 'Frying', 'Steam', 'Spray', 'Liquid', 'Fizz', 'Boiling'))
def veleno(v, rng):
    """L'acido che frigge."""
    d = 1.4
    t = tempo(d)
    n = len(t)
    e = np.exp(-t / 1.4) * dolce(t / 0.02) * dolce((d - t) / 0.35)      # dura: un friggere corto l'orecchio lo prende per uno schiocco
    vapore = taglia(registrato('ambi_sauna'), 0.35, 0.35 + d)[:n]
    frigge = S.rumore(n, SR, rng, S.banda(2450, 7800, 0.8)) * (0.4 + np.clip(S.rumore(n, SR, rng, S.banda(150, 420, 1.0)), 0, 3) ** 1.55)
    bolle = np.zeros(n)
    for _ in range(20):
        b = S.bolla(rng.uniform(700, 3600), rng, SR, sale=0.2) * rng.uniform(0.2, 1)
        i = int(0.9 * rng.random() ** 1.4 * SR)
        bolle[i:i + len(b)] += b[:n - i]
    return somma(d, (np.pad(vapore, (0, n - len(vapore))) * e, 0, -4), (frigge * e, 0, -2), (bolle, 0, -32))


@ricetta(1, -20.0, sembra=('Tick', 'Knock', 'Whack', 'Thunk', 'Click', 'Drum', 'Music', 'Thump', 'Heart'))
def marchio(v, rng):
    """Un Marchio che si posa: un battito cupo e un'unghia di ferro."""
    return riverbera(somma(0.42, (tonfo(150, 74, 0.05, 0.03, 1.8), 0, 0), (urto(rng, 300, 120, 0.02, 0.018, 700, 3600), 0, -4), (piastra(rng, 1900, 0.25, 0.14), 0, -13), (_risucchio(rng, 0.10, 500, 1400), 0.10, -12)), 'corto', -16, 0.6)


@ricetta(2, -16.0, sembra=('Tearing', 'Explosion', 'Whack', 'Smash', 'Breaking', 'Burst', 'Whip', 'Whoosh', 'Zipper', 'Gunshot'))
def marchio_scoppia(v, rng):
    """I Marchi che si aprono tutti insieme: stoffa che si strappa e un colpo che rimbomba."""
    strappo = scarica(rng, 0.24, 2400, 0.10, 700, 7000, 0.0, 1.0) * dolce(tempo(0.24) / 0.02)
    return riverbera(somma(0.95, (_risucchio(rng, 0.07, 700, 2400), 0, -8), (strappo, 0.05, -2), (urto(rng, (330, 300)[v], 88, 0.07, 0.06, 500, 5000), 0.07, 0), (tonfo(130, 44, 0.12, 0.04, 2.2), 0.07, -3), (taglia(percosso('sparo', (55, 50)[v]), 0, 0.7, 0.0005, 0.3), 0.07, -7)), 'aperto', -15, 1.6)


@ricetta(1, -14.5, sembra=('Whack', 'Smash', 'Breaking', 'Explosion', 'Whip', 'Slap', 'Clang', 'Gunshot', 'Burst', 'Whoosh'))
def esecuzione(v, rng):
    """Il Taglio Finale: due lame che si incrociano, e il colpo."""
    p = 0.12
    return riverbera(somma(1.3, (legge(registrato('perc_swash'), 0.9), 0, -5), (legge(registrato('perc_swash'), 1.15), 0.045, -6), (urto(rng, 340, 80, 0.085, 0.070, 480, 5200), p, 0), (botta(rng, 1500, 12000, 0.016, 0.2), p, -3), (tonfo(140, 38, 0.18, 0.04, 2.6), p, -2),
                           (taglia(percosso('sparo', 48), 0, 0.9, 0.0005, 0.35), p, -6), (piastra(rng, 1250, 0.9, 0.7, 15, 0.5, 0.75), p, -11), (_fradicio(rng, 0.3, 600, 4600, 0.08), p + 0.02, -5)), 'aperto', -14, 2.0)


@ricetta(3, -18.0, sembra=('Whack', 'Chop', 'Knock', 'Thunk', 'Breaking', 'Chink', 'Clang', 'Slap', 'Arrow'))
def pugnale_pianta(v, rng):
    """Un pugnale che si pianta e trema."""
    lama = piastra(rng, (1500, 1700, 1350)[v], 0.34, 0.20, 12, 0.5)
    t = np.arange(len(lama)) / SR
    return riverbera(somma(0.38, (urto(rng, (400, 440, 370)[v], 170, 0.028, 0.030, 1000, 6000), 0, 0), (lama * (1 + 0.7 * np.sin(2 * np.pi * (46, 52, 41)[v] * t)), 0.002, -9), (_fradicio(rng, 0.12, 900, 5000, 0.03), 0.006, -7)), 'corto', -20, 0.5)


@ricetta(1, -17.0, sembra=('Whoosh', 'Arrow', 'Whack', 'Knock', 'Rain', 'Thunk', 'Sound effect', 'Bouncing', 'Whip'))
def frecce_pioggia(v, rng):
    """Una nuvola di frecce che arriva: fischi che scendono, poi la grandine dei colpi."""
    d = 1.6
    y, z = np.zeros(int(d * SR)), np.zeros(int(d * SR))
    for i in range(20):
        q = 0.10 + 1.05 * rng.random()
        f = legge(registrato('perc_swash'), rng.uniform(1.1, 1.8)) * rng.uniform(0.4, 1.0)
        c = somma(0.22, (urto(rng, rng.uniform(330, 460), rng.uniform(140, 190), 0.030, 0.022, 700, 3800, -4, -16), 0, 0), (S.legno(rng.uniform(330, 520), rng, t60=0.10, duro=0.6), 0.003, -4)) * rng.uniform(0.35, 1.0)
        a, b = int(max(0, q - 0.13) * SR), int(q * SR)
        y[a:a + len(f)] += f[:len(y) - a]
        z[b:b + len(c)] += c[:len(z) - b]
    return riverbera(somma(d, (z, 0, -7), (y, 0, 0)), 'aperto', -16, 2.0)


@ricetta(1, -16.5, sembra=('Whoosh', 'Arrow', 'Whip', 'Whack', 'Gunshot', 'Explosion', 'Sound effect'))
def freccia_potente(v, rng):
    """La Freccia Perforante: l'arco tirato fino in fondo."""
    return riverbera(somma(0.8, (urto(rng, 340, 120, 0.03, 0.03, 800, 6000), 0, 0), (legge(registrato('perc_swash'), 0.85), 0.01, 0), (aria(rng, 0.7, 0.06, 1900, 0.7, 1.9), 0.01, -4), (botta(rng, 1800, 12000, 0.010, 0.1), 0, -3), (taglia(percosso('sparo', 60), 0, 0.5, 0.0005, 0.2), 0, -8)), 'aperto', -16, 1.3)


@ricetta(1, -18.0, sembra=('Whoosh', 'Arrow', 'Whip', 'Sound effect', 'Zipper'))
def ventaglio(v, rng):
    """Cinque lame lanciate insieme, una dietro l'altra di un soffio."""
    return riverbera(somma(0.55, *[(legge(registrato('perc_swash'), 1.1 + 0.13 * i), 0.030 * i, -1.5 * abs(i - 1)) for i in range(5)], (piastra(rng, 1700, 0.4, 0.22, 12), 0, -17)), 'corto', -18, 0.7)


# ------------------------------------------------------------------ le auree: si accendono e restano, quindi un gesto solo
@ricetta(1, -16.5, sembra=('Drum', 'Timpani', 'Gong', 'Percussion', 'Music', 'Thump', 'Explosion'))
def aura_lama(v, rng):
    """Grido di Guerra: due colpi di taiko, il ferro che vibra, un filo di fulmine."""
    return riverbera(somma(1.8, (percosso('taiko', 43, 120, 2.0), 0, 0), (percosso('taiko', 48, 100, 2.0), 0.19, -3), (urto(rng, 260, 84, 0.07, 0.05), 0.19, -4), (piastra(rng, 930, 1.4, 1.2, 18, 0.65, 0.8) * dolce(tempo(1.4) / 0.05), 0.19, -11),
                           (scarica(rng, 0.7, 900, 0.22, 700, 9000, 0.3, 1.4), 0.24, -12)), 'aperto', -13, 2.6)


@ricetta(1, -18.0, sembra=('Whoosh', 'Breathing', 'Wind', 'Sigh', 'Gasp', 'Sound effect', 'Thump', 'Arrow'))
def aura_ombra(v, rng):
    """Velo d'Ombra: il buio tirato addosso come un mantello."""
    d = 1.5
    t = tempo(d)
    stoffa = S.bande_mobili(len(t), SR, rng, curva(d, (0, 1700), (0.35, 700), (d, 330)), 0.8, curva(d, (0, 0.4), (0.05, 1), (0.5, 0.45), (d, 0)))
    return riverbera(somma(d + 0.3, (_risucchio(rng, 0.30, 330, 1500), 0, -2), (stoffa, 0.28, 0), (legge(registrato('perc_swash'), 0.58), 0.26, -2), (tonfo(92, 44, 0.16, 0.06, 2.0), 0.30, -4), (urto(rng, 230, 72, 0.06, 0.03, 300, 1500), 0.30, -4)), 'aperto', -13, 2.4)


@ricetta(1, -16.5, sembra=('Fire', 'Explosion', 'Whoosh', 'Eruption', 'Burst', 'Gong', 'Roar', 'Thunder'))
def aura_monaco(v, rng):
    """Respiro del Drago: un fiato profondo che prende fuoco."""
    fiato = S.bande_mobili(len(tempo(0.42)), SR, rng, curva(0.42, (0, 360), (0.42, 980)), 0.8, curva(0.42, (0, 0), (0.36, 1), (0.42, 0.3)))
    return riverbera(somma(1.9, (fiato, 0, -5), (vampa(rng, 1.35, 0.12, 480, 1.2, 0.8, 0.7), 0.36, 0), (urto(rng, 260, 84, 0.07, 0.06, 420, 3000), 0.38, -2), (gong(1.4, 0.34), 0.38, -9)), 'aperto', -15, 2.6)


@ricetta(1, -18.0, sembra=('Chime', 'Singing bowl', 'Bell', 'Music', 'Choir', 'Glass', 'Ding', 'Tinkle'), esce=0.4)
def aura_mistico(v, rng):
    """Benedizione degli Astri: una coppa di vetro, voci lontane, stelle."""
    d = 2.2
    return riverbera(somma(d, (rintocchi(rng, d, [220.0, 329.6, 440.0, 659.3], S.VETRO, 2.6, 0.45, 0.03, 0.05), 0, 0), (_coro(rng, d, (220.0, 329.6, 440.0), ((0, 0), (0.45, 1), (1.2, 0.7), (d, 0))), 0, -5), (_scintille(rng, 1.7, 34, 1900, 7000, 0.9, 0.5), 0.1, -8)), 'aperto', -11, 3.0)


@ricetta(1, -21.0, sembra=('Whoosh', 'Sigh', 'Breathing', 'Wind', 'Arrow', 'Sound effect'))
def aura_spenta(v, rng):
    """Qualunque aura che si spegne: un fiato lasciato andare."""
    d = 0.75
    y = S.bande_mobili(len(tempo(d)), SR, rng, curva(d, (0, 1100), (d, 300)), 0.9, curva(d, (0, 0), (0.09, 1), (0.35, 0.35), (d, 0)))
    return riverbera(somma(d, (y, 0, 0), (legge(registrato('perc_swash'), 0.8), 0, -4)), 'aperto', -18, 1.2)


# ------------------------------------------------------------------ i Risvegli (in due canali: riempiono lo schermo, devono riempire le orecchie)
@ricetta(1, -13.0, q=5, sembra=('Roar', 'Thunder', 'Explosion', 'Growling', 'Roaring', 'Animal', 'Eruption'), esce=0.5)
def risveglio_lama(v, rng):
    """Risveglio del Drago: la spada piantata, il fulmine che le risale addosso, il ruggito."""
    d = 3.1
    y = somma(d, (scarica(rng, 0.45, 1500, 0.4, 700, 10000, 0.4, 2) * np.linspace(0.1, 1, len(tempo(0.45))) ** 2, 0, -5), (urto(rng, 300, 78, 0.10, 0.08, 420, 4600), 0.42, 0), (tonfo(125, 36, 0.26, 0.05, 2.6), 0.42, -1),
              (tuono(rng, 2.4, 26, 1700, 5, 0.0030, 0.6), 0.44, -5), (piastra(rng, 760, 1.8, 1.5, 18, 0.7, 0.82), 0.42, -11), (mono(_ruggito(rng, 1.8, 156.0, 1.9)), 0.66, 0))
    return allarga(y, 'aperto', -13, 4.2)


@ricetta(1, -13.5, q=5, sembra=('Whoosh', 'Explosion', 'Sound effect', 'Thunder', 'Boom', 'Wind', 'Eruption', 'Arrow', 'Music'), esce=0.6)
def risveglio_ombra(v, rng):
    """Eclissi: tutto il suono risucchiato in un punto, un attimo di niente, e la notte che cade."""
    p = 0.72
    buio = legge(registrato('misc_cineboom'), 0.72)
    k = int(np.argmax(np.abs(buio)))
    buio = taglia(buio[max(0, k - int(0.05 * SR)):], 0, 2.9, 0.004, 1.6)
    y = somma(3.7, (_risucchio(rng, p - 0.06, 260, 2600), 0, -1), (legge(registrato('ambi_dark_woosh'), 1.0)[:int(0.9 * SR)][::-1], 0, -8), (buio, p, 0), (tonfo(78, 32, 0.45, 0.10, 2.2), p, -2), (urto(rng, 260, 66, 0.10, 0.06, 260, 1700), p, -2),
              (_risucchio(rng, 0.5, 300, 900)[::-1], p + 0.1, -7))
    return allarga(y, 'sala', -12, 4.6)


@ricetta(1, -13.0, q=5, sembra=('Explosion', 'Fire', 'Eruption', 'Heart', 'Thunder', 'Boom', 'Whoosh', 'Burst', 'Gong'), esce=0.5)
def risveglio_monaco(v, rng):
    """Cuore del Sole: due battiti, e il terzo è un'esplosione di fuoco."""
    battito = somma(0.34, (tonfo(92, 44, 0.07, 0.03, 2.4), 0, 0), (urto(rng, 200, 70, 0.04, 0.02, 200, 1200), 0, -3), (tonfo(80, 40, 0.06, 0.03, 2.0), 0.15, -4))
    p = 0.78
    y = somma(3.3, (battito, 0, -5), (battito, 0.39, -2), (vampa(rng, 2.2, 0.16, 500, 1.3, 0.8, 0.8), p, 0), (urto(rng, 300, 76, 0.11, 0.09, 400, 4200), p, 0), (tonfo(120, 34, 0.30, 0.06, 2.6), p, -1), (gong(2.3), p, -5), (taglia(percosso('sparo', 36), 0, 1.4, 0.0005, 0.6), p, -4))
    return allarga(y, 'aperto', -13, 4.2)


@ricetta(1, -14.0, q=5, sembra=('Chime', 'Choir', 'Music', 'Bell', 'Singing bowl', 'Explosion', 'Glass'), esce=0.7)
def risveglio_mistico(v, rng):
    """Congiunzione: tre note lontane che scivolano fino a diventare una, e lì si apre la luce."""
    p = 0.85
    t = tempo(p)
    tre = sum(np.sin(2 * np.pi * np.cumsum(curva(p, (0, a), (p * 0.92, 440.0), (p, 440.0))) / SR) * 0.6 + 0.25 * np.sin(4 * np.pi * np.cumsum(curva(p, (0, a), (p * 0.92, 440.0), (p, 440.0))) / SR) for a in (262.0, 587.0, 740.0)) * dolce(t / 0.3) * dolce((p - t) / 0.02)
    d = 2.6
    y = somma(3.6, (tre, 0, -7), (_risucchio(rng, p, 700, 5200), 0, -8), (urto(rng, 330, 88, 0.09, 0.07, 700, 5200), p, 0), (tonfo(110, 44, 0.24, 0.06, 2.0), p, -4), (rintocchi(rng, d, [220.0, 440.0, 659.3, 880.0, 1318.5], S.VETRO, 2.8, 0.5, 0.05), p, -1),
              (_coro(rng, d, (220.0, 330.0, 440.0, 554.4), ((0, 0.5), (0.2, 1), (1.2, 0.8), (d, 0))), p, -2), (_scintille(rng, 2.3, 60, 1700, 7200, 1.0, 0.6), p, -7))
    return allarga(y, 'sala', -11, 4.6)


# ------------------------------------------------------------------ le Supreme: la carica, e il colpo che chiude (i pezzi in mezzo sono suoni di sopra)
@ricetta(1, -17.0, q=5, sembra=('Whoosh', 'Wind', 'Sound effect', 'Arrow', 'Music', 'Rumble'))
def suprema_carica(v, rng):
    """Il mondo che trattiene il fiato."""
    d = 0.95
    t = tempo(d)
    y = somma(d, (_risucchio(rng, d, 240, 2400), 0, 0), (rumore(d, rng, 35, 150, 0.8, -3) * (t / d) ** 1.5, 0, -5), (gola(rng, d, ((0, 60), (d, 118)), ((0, 0), (d * 0.9, 1), (d, 0)), 'drago', (0.7, 1.1), 0.3, 1.2, 0.2), 0, -12))
    return allarga(y, 'aperto', -16, 1.6)


def _schianto(durata=3.2, k=1.0):
    """Il grande botto registrato (misc_cineboom), dal suo culmine in poi."""
    x = legge(registrato('misc_cineboom'), k)
    i = int(np.argmax(np.abs(x)))
    return taglia(x[max(0, i - int(0.03 * SR)):], 0, durata, 0.003, durata * 0.6)


@ricetta(1, -11.0, q=5, sembra=('Explosion', 'Thunder', 'Eruption', 'Artillery', 'Boom'), esce=0.8)
def suprema_lama(v, rng):
    """La spada maestra: dodici metri di ferro e fulmine."""
    y = somma(4.0, (scarica(rng, 0.16, 2600, 0.08, 800, 13000, 0.2), 0, -3), (_schianto(3.4), 0.04, 0), (tuono(rng, 3.6, 24, 2400, 5, 0.0032, 0.6), 0.05, -1), (urto(rng, 300, 72, 0.13, 0.10, 400, 5000), 0.04, 0), (tonfo(130, 30, 0.42, 0.06, 2.8), 0.04, -1),
              (piastra(rng, 520, 2.6, 2.2, 22, 0.85, 0.86), 0.04, -7), (ghiaia(rng, 2.6, 240, 3200, 26, 0.7), 0.1, -7))
    return allarga(y, 'aperto', -12, 5.2)


@ricetta(1, -11.5, q=5, sembra=('Explosion', 'Whoosh', 'Whack', 'Smash', 'Tearing', 'Thunder', 'Boom', 'Burst', 'Gunshot'), esce=0.8)
def suprema_ombra(v, rng):
    """Lo strappo: mille lame che escono insieme."""
    strappo = scarica(rng, 0.40, 2600, 0.22, 600, 8000, 0.0, 1.0) * dolce(tempo(0.40) / 0.03)
    lame = somma(0.6, *[(legge(registrato('perc_swash'), rng.uniform(0.8, 1.5)), rng.uniform(0, 0.16), rng.uniform(-6, 0)) for _ in range(9)])
    p = 0.10
    y = somma(3.8, (lame, 0, -3), (strappo, p - 0.05, -2), (urto(rng, 340, 74, 0.13, 0.10, 480, 5400), p, 0), (_schianto(3.2, 0.86), p, -2), (tonfo(120, 30, 0.40, 0.05, 2.8), p, -1), (piastra(rng, 1250, 1.8, 1.4, 18, 0.55, 0.78), p, -9), (_fradicio(rng, 0.5, 500, 4200, 0.13), p + 0.02, -5),
              (_risucchio(rng, 0.7, 260, 1100)[::-1], p + 0.15, -8))
    return allarga(y, 'sala', -13, 4.8)


@ricetta(1, -11.5, q=5, sembra=('Roar', 'Explosion', 'Roaring', 'Thunder', 'Eruption', 'Animal', 'Fire'), esce=0.8)
def suprema_monaco(v, rng):
    """Il Drago Celeste che si slancia: il ruggito sopra una colonna di fuoco."""
    y = somma(3.9, (urto(rng, 300, 72, 0.12, 0.10, 380, 4200), 0, -1), (_schianto(2.6, 0.94), 0, -5), (vampa(rng, 2.6, 0.18, 480, 1.3, 0.8, 0.8), 0.02, -8), (tonfo(120, 32, 0.40, 0.06, 2.6), 0, -3), (mono(_ruggito(rng, 2.2, 158.0, 1.95)), 0.16, 0))
    return allarga(y, 'aperto', -13, 5.0)


@ricetta(1, -12.0, q=5, sembra=('Explosion', 'Glass', 'Music', 'Chime', 'Choir', 'Thunder', 'Shatter', 'Smash', 'Boom'), esce=0.9)
def suprema_mistico(v, rng):
    """La lancia maestra: il cielo che si apre, un coro, e una cattedrale di vetro che va in pezzi."""
    d = 3.0
    y = somma(4.0, (_zing(0.13, 3600, 700), 0, -8), (urto(rng, 340, 80, 0.12, 0.10, 600, 5400), 0.12, 0), (_schianto(3.2, 1.08), 0.12, -3), (tonfo(118, 36, 0.36, 0.06, 2.4), 0.12, -2), (vetri(rng, 2.0, 170, 2000, 11000, 1.9, 0.20), 0.12, -3),
              (_coro(rng, d, (146.8, 220.0, 293.7, 440.0, 587.3), ((0, 0.7), (0.15, 1), (1.4, 0.8), (d, 0))), 0.12, -3), (rintocchi(rng, d, [293.7, 440.0, 587.3, 880.0, 1174.7], S.VETRO, 3.0, 0.55, 0.05), 0.12, -5), (_scintille(rng, 2.8, 70, 1700, 7200, 0.9, 0.6), 0.3, -9))
    return allarga(y, 'sala', -12, 5.2)


RIDICOLI = ('Fart', 'Burping', 'Cowbell', 'Boing', 'Toot', 'Typ', 'Plop', 'Toilet', 'Quack', 'Duck', 'Car alarm', 'Ringtone', 'Squeak', 'Vehicle horn', 'Snort')


def main():
    """lotta.py --prese nome… : dodici prese di ogni suono, giudicate dall'orecchio; stampa la riga da mettere in PRESE."""
    import sys
    from orecchio import Orecchio
    o = Orecchio()
    scelte = {}
    for nome in sys.argv[2:]:
        r = RICETTE[nome]
        voti = []
        for k in range(12):
            PRESE[nome] = k
            x = mono(r['fa']()[0])
            y = np.interp(np.arange(int(len(x) * 16000 / SR)) * SR / 16000, np.arange(len(x)), S.filtra(x, SR, ('basso', 7600, 0.7)))
            v = o.senti(y)
            brutto = o.sicuro(v, RIDICOLI)[1]
            voti.append((o.sicuro(v, r['sembra'])[1] - brutto, k, o.dice(v, 3)))
        voti.sort(reverse=True)
        scelte[nome] = voti[0][1]
        print(f'{nome:18s} presa {voti[0][1]:2d}: {voti[0][2]}   (mediana {sorted(voti)[6][0]:.2f})')
    print({k: v for k, v in scelte.items() if v})


if __name__ == '__main__':
    main()
