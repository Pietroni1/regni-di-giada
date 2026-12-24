"""Le voci delle creature, i passi, gli oggetti e quello che si sente in giro (corvi, tuoni). Stessa forma di lotta.py: ogni suono è una
ricetta corta, con più versioni, e dice che cosa deve sembrare all'orecchio artificiale (orecchio.py).

**Le voci** non si scrivono a mano: nessuna raccolta libera ha dentro lupi e orsi, e una gola tutta calcolata sembra un giocattolo. Si parte
da registrazioni vere d'altro genere (un corvo, un rutto, una frenata, una risata: materia.py) rilette a velocità che cambia, e si cercano le
combinazioni che il riconoscitore scambia per un lupo, un orso, una pietra che striscia. Le combinazioni trovate stanno in creature.json, una
per versione; qui c'è come si suonano (`fai`), quanto sono forti e che cosa devono sembrare (VOCI).

**Quattro momenti** per ogni figura: `avvisa` (si accorge di te), `attacca`, `colpito`, `muore`. I giganti usano le stesse voci, più gravi:
l'intonazione la sceglie il client dalla taglia. I boss hanno le loro (`boss_…`).

Chi li suona, e quando: `godot/script/suoni_creature.gd`."""
import json
import os

import numpy as np

import materia as M
import sintesi as S
from materia import (aria, botta, curva, ferro, finisci, ghiaia, gola, gong, legge, macerie, mono, percosso, piastra, registrato, rilegge, rintocchi,
                     riverbera, rumore, satura, somma, taglia, tempo, tonfo, urto, vera, verso, vetri)
from materia import fiamma as vampa
from materia import tuono as schianto
from sintesi import SR, dolce

QUI = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(QUI, 'creature.json'), encoding='utf-8') as _f:
    TROVATE = json.load(_f)                                              # voce → una combinazione per versione

RICETTE = {}
# Come in lotta.py: di molti suoni si fanno dodici prese e si tiene la migliore (`creature.py --prese nome…`)
PRESE = {'arma_attacca_1': 11, 'arma_attacca_3': 10, 'boss_bestia_furia': 6, 'boss_bestia_lancia_2': 7, 'cinghiale_attacca_3': 9, 'cinghiale_colpito_1': 2, 'cinghiale_colpito_2': 3, 'cinghiale_colpito_3': 5,
         'equipaggia_veste_1': 3, 'equipaggia_veste_2': 7, 'forgia_fallisce': 1, 'fungo_avvisa_2': 3, 'fungo_colpito_1': 4, 'passo_legno_5': 5}


def _da_subito(x):
    """Toglie l'attesa: si parte dal primo istante in cui si sente qualcosa (chi suona il file conta da lì)."""
    x = np.atleast_2d(x)
    y = np.abs(x).max(axis=0)
    return x[:, max(0, int(np.argmax(y > 0.02 * y.max())) - int(0.005 * SR)):]


def _metti(nome, fa, forza, q=4, sembra=None, picco=-1.5, esce=0.03, alto=38.0, fila=None):
    def intero():
        x = fa(S.caso('creature ' + nome + (f' {PRESE[nome]}' if PRESE.get(nome) else '')))
        return finisci(_da_subito(x), forza, picco, alto, esce, 0.003), SR
    RICETTE[nome] = {'fa': intero, 'q': q, 'cartella': 'creature', 'sembra': sembra, 'fila': fila}


def ricetta(versioni=1, forza=-20.0, q=4, sembra=None, picco=-1.5, esce=0.03, alto=38.0):
    """Mette la funzione nel ricettario: `f(v, rng)` ritorna la versione v. Vedi lotta.py."""
    def dentro(f):
        for v in range(versioni):
            nome = f.__name__ + (f'_{v + 1}' if versioni > 1 else '')
            _metti(nome, lambda rng, v=v: f(v, rng), forza, q, sembra, picco, esce, alto)
        return f
    return dentro


# ------------------------------------------------------------------ come si suona una combinazione di creature.json
def fai(rng, p):
    p = dict(p)
    if 'strati' in p:
        return collage(rng, **p)
    if 'f1' in p:
        return voce(rng, **p)
    nome, durata = p.pop('src'), p.pop('d')
    if 'volte' in p:
        return raffica(rng, nome, durata, **p)
    if 'soffio' in p:
        return serpe(rng, nome, durata, **p)
    return verso(rng, nome, durata, **p)


def fermo(nome, k, d=9.0, da=0.0):
    """Una registrazione a velocità ferma, per `d` secondi al più."""
    m = tempo(min(d, (1 - da) * len(vera(nome)[0]) / SR / k - 0.01))
    return rilegge(nome, da, np.full(len(m), float(k))) * dolce((m[-1] - m) / min(0.04, m[-1] * 0.3))


def raffica(rng, nome, durata, da, k0, k1, k2, q1, volte, passo, sale, storto, **p):
    """Un verso ripetuto in fretta, ogni volta un poco più su (`sale`) e un poco diverso (`storto`): gli strepiti delle scimmie."""
    quante = max(1, int(round(volte)))
    y = np.zeros(int((passo * (quante - 1) + durata + 0.05) * SR) + 200)
    for i in range(quante):
        s = sale ** i * np.exp(storto * rng.normal())
        x = verso(rng, nome, durata * rng.uniform(0.85, 1.15), float(np.clip(da + 0.06 * rng.normal(), 0, 0.95)), k0 * s, k1 * s, k2 * s, q1, **p)
        a = int((i * passo * rng.uniform(0.95, 1.05)) * SR)
        n = min(len(x), len(y) - a)
        y[a:a + n] += x[:n] * (0.75 + 0.25 * i / max(1, quante - 1))
    return y


def serpe(rng, nome, durata, da, k0, k1, k2, q1, soffio, sq, fa_, fb, **p):
    """Il sonaglio (una registrazione granulosa) e sopra il fiato che sibila: da `fa_` a `fb` Hz e ritorno, col colmo a `sq` della durata."""
    x = verso(rng, nome, durata, da, k0, k1, k2, q1, **p)
    n = len(x)
    d = n / SR
    t = tempo(d)
    y = S.bande_mobili(n, SR, rng, np.interp(t, [0, d * sq, d], [fa_, fb, fa_]), 0.8, np.interp(t, [0, 0.02, d * sq, d], [0, 0.6, 1, 0]) ** 1.5, 1500, 15000, 4)
    return x / (x.std() + 1e-9) + soffio * y / (y.std() + 1e-9)


def voce(rng, d, n0, n1, n2, q1, ruv, sof, dop, inc, g0, f1, f2, a1, a2, sat, att, tiene, fiato, scuro, teso, ff=0):
    """Lo sforzo di una persona, senza parole: la gola che si stringe (nota n0 → n1 → n2 Hz), la vocale (`f1`, `f2`, le prime due risonanze;
    `a1`, `a2` quanto si aprono), il fiato che resta."""
    M.GOLE['sforzo'] = ((f1, 90 + f1 * 0.12, 1.0), (f2, 110 + f2 * 0.06, 0.7 * teso), (2500, 230, 0.35 * teso), (3400, 330, 0.22 * teso), (4400, 500, 0.10 * teso))
    x = gola(rng, d, ((0, n0), (d * q1, n1), (d, n2)), ((0, 0.0), (att, 1), (att + (d - att) * tiene, 0.75), (d, 0)), 'sforzo', (a1, 1.0, a2), ruv, sof, dop, inc, (g0, g0 * 2.5))
    x = satura(x, sat)
    t = tempo(d + 0.12)
    e = np.interp(t, [0, d * 0.5, d, d + 0.12], [0.2, 0.5, 1, 0]) ** 1.5
    y = sum(g * S.filtra(rng.standard_normal(len(t)), SR, ('banda', f, f / b)) for f, b, g in ((f1, 200, 1), (f2, 260, 1), (2600, 700, 0.8), (4300, 1200, 0.5))) * e
    z = np.zeros(len(t))
    z[:len(x)] = x / (x.std() + 1e-9)
    return S.filtra(z + fiato * y / (y.std() + 1e-9), SR, ('basso', scuro, 0.7))


# ------------------------------------------------------------------ i collage: pietra, ferro, spiriti, lanterne non hanno gola
def _calcolata(nome, rng, d):
    """Le materie calcolate che un collage può usare accanto alle registrazioni (None = è il nome di una registrazione)."""
    lungo = max(d, 0.1)
    n = int(lungo * SR)
    if nome == 'ghiaia':
        return ghiaia(rng, lungo, 300, 2600, 26, lungo * 0.5)
    if nome == 'ghiaia_fina':
        return ghiaia(rng, lungo, 1500, 9000, 60, lungo * 0.5)
    if nome == 'macerie':
        return macerie(rng, lungo, int(60 * d + 8), 600, 4200, 1.5, 0.5)
    if nome == 'vetri':
        return vetri(rng, lungo, int(40 * d + 6))
    if nome == 'soffio':
        return S.bande_mobili(n, SR, rng, np.full(n, 900.0), 1.6, np.ones(n), 80, 12000, 4)
    if nome == 'soffio_alto':
        return S.bande_mobili(n, SR, rng, np.full(n, 4000.0), 1.4, np.ones(n), 200, 15000, 4)
    if nome == 'soffio_basso':
        return S.bande_mobili(n, SR, rng, np.full(n, 260.0), 1.4, np.ones(n), 40, 6000, 4)
    if nome == 'piastra':
        return piastra(rng, rng.uniform(900, 2200), max(d, 0.3), rng.uniform(0.3, 0.9))
    if nome == 'tonfo':
        return tonfo(rng.uniform(110, 190), rng.uniform(45, 80), 0.07, 0.03, 1.6, max(d, 0.3))
    if nome == 'urto':
        return urto(rng)
    if nome == 'fiamma':
        return vampa(rng, max(d, 0.3), max(d, 0.3) * 0.3, 420, 1.4, 0.8, 0.5)
    if nome.startswith('p_'):                                            # p_coro_48: uno strumento della raccolta, e la nota
        _, strumento, nota = nome.split('_')
        return mono(percosso(strumento, int(nota), 110, 2.5))
    return None


def _strato(rng, s, D):
    d = min(s['d'], D - s['t0'])
    if d < 0.02:
        return None
    x = _calcolata(s['src'], rng, d * max(s['k'], s['kf']) + 0.05)
    t = tempo(d)
    k = np.exp(np.interp(t, [0, d], np.log([s['k'], s['kf']])))
    if x is None:
        y = rilegge(s['src'], s['da'], k)
    else:
        x = np.pad(x, (4, max(8, int(k.sum()) + 16 - len(x))))
        q = np.clip(np.cumsum(k), 1, len(x) - 3)
        i = q.astype(int)
        y = x[i] * (1 - q + i) + x[i + 1] * (q - i)
    if s['alto'] > 60:
        y = S.filtra(y, SR, ('alto', s['alto'], 0.7))
    if s['basso'] < 14000:
        y = S.filtra(y, SR, ('basso', s['basso'], 0.7))
    y = y * np.interp(t, [0, min(s['att'], d * 0.5), d], [0, 1, 1]) * np.exp(-np.maximum(t - s['att'], 0) / s['cala']) * dolce((d - t) / min(0.03, d * 0.3))
    return None if np.abs(y).max() < 1e-7 else (y, s['t0'], s['db'])


def collage(rng, D, strati, sat=0):
    """Strati uno sull'altro per `D` secondi. Di ognuno: che cosa (`src`), da che punto (`da`, 0-1), per quanto (`d`), a che velocità (`k` → `kf`),
    quando (`t0`), quanto forte (`db`), quanto ci mette ad aprirsi e a spegnersi (`att`, `cala`), fra quali Hz (`alto`, `basso`)."""
    x = somma(D, *[z for z in (_strato(rng, s, D) for s in strati) if z is not None])
    if sat > 0.3:
        x = satura(x, sat)
    t = np.arange(len(x)) / SR
    return x * dolce((D - t) / min(0.05, D * 0.2))


# ------------------------------------------------------------------ le voci di ogni figura
FORZA = {'avvisa': -21.0, 'attacca': -22.0, 'colpito': -21.5, 'muore': -20.0}       # stanno sotto ai colpi: un colpo base è a -16,5
# figura: (sotto quanti Hz si taglia, che cosa devono sembrare avvisa, attacca, colpito, muore)
VOCI = {
    'lupo': (60, ('Dog', 'Growling', 'Canidae'), ('Dog', 'Growling', 'Canidae'), ('Dog', 'Yip', 'Whimper'), ('Dog', 'Whimper', 'Howl')),
    'cinghiale': (60, ('Pig', 'Oink'), ('Pig', 'Oink'), ('Pig', 'Oink', 'Squeal'), ('Pig', 'Oink', 'Squeal')),
    'orso': (45, ('Roar', 'Growling'), ('Roar', 'Growling'), ('Growling', 'Grunt', 'Roar'), ('Roar', 'Growling')),
    'tigre': (55, ('Roaring cats',), ('Roaring cats',), ('Roaring cats', 'Growling'), ('Roaring cats',)),
    'scimmia': (120, ('Wild animals', 'Animal', 'Squawk'), ('Wild animals', 'Animal', 'Squawk'), ('Wild animals', 'Animal', 'Squawk'), ('Wild animals', 'Animal', 'Squawk')),
    'serpe': (300, ('Snake', 'Hiss'), ('Snake', 'Hiss'), ('Snake', 'Hiss'), ('Snake', 'Hiss')),
    'fungo': (70, ('Frog', 'Croak', 'Squish', 'Gurgling'), ('Frog', 'Croak', 'Squish', 'Gurgling'), ('Frog', 'Croak', 'Squish'), ('Frog', 'Croak', 'Squish', 'Gurgling')),
    'uomo': (90, ('Grunt', 'Shout', 'Yell', 'Groan'), ('Grunt', 'Shout', 'Yell', 'Gasp'), ('Grunt', 'Groan', 'Gasp'), ('Groan', 'Grunt', 'Gasp', 'Sigh')),
    'morto': (60, ('Groan', 'Growling', 'Wail'), ('Groan', 'Grunt', 'Growling'), ('Groan', 'Grunt', 'Gasp'), ('Groan', 'Wail', 'Sigh')),
    'pietra': (40, ('Crushing', 'Scrape', 'Rumble', 'Crack', 'Breaking'), ('Crushing', 'Scrape', 'Rumble', 'Crack', 'Breaking'), ('Crushing', 'Crack', 'Breaking', 'Scrape'), ('Breaking', 'Crushing', 'Smash', 'Crack')),
    'armatura': (90, ('Creak', 'Scrape', 'Clatter', 'Clang'), ('Clang', 'Clatter', 'Dishes', 'Hammer', 'Rattle'), ('Clang', 'Clatter', 'Dishes', 'Hammer', 'Rattle'), ('Clatter', 'Smash', 'Clang', 'Dishes', 'Breaking')),
    'spirito': (70, ('Groan', 'Sigh', 'Wail', 'Whispering'), ('Sigh', 'Gasp', 'Breathing', 'Whispering'), ('Groan', 'Sigh', 'Gasp'), ('Groan', 'Sigh', 'Gasp', 'Wail')),
    'lanterna': (80, ('Fire', 'Crackle', 'Whoosh', 'Wind chime'), ('Fire', 'Crackle', 'Whoosh'), ('Glass', 'Chink', 'Crackle'), ('Glass', 'Shatter', 'Breaking', 'Chink')),
    'obelisco': (35, ('Roar', 'Rumble', 'Scrape', 'Crushing', 'Thunder'), None, ('Crushing', 'Breaking', 'Crack', 'Rumble'), ('Breaking', 'Smash', 'Crushing', 'Rumble')),
}
for _figura, (_alto, *_sembra) in VOCI.items():
    for _momento, _che in zip(FORZA, _sembra):
        for _v, _p in enumerate(TROVATE.get(f'{_figura}_{_momento}', [])):
            _metti(f'{_figura}_{_momento}_{_v + 1}', lambda rng, p=_p: riverbera(mono(fai(rng, p)), 'corto', -21, None), FORZA[_momento], sembra=_che, alto=_alto)


def _nell_elmo(rng, x, quanto=-6.0):
    """Una voce chiusa in un elmo: la lamiera attorno le risponde."""
    lamiera = piastra(rng, 330, 0.5, 0.16, 13, 0.8, 0.7) + 0.6 * piastra(rng, 610, 0.5, 0.10, 11, 0.7, 0.7)
    y = S.convolvi(mono(x), lamiera / np.sqrt((lamiera ** 2).sum()))
    return somma(len(y) / SR, (S.filtra(mono(x), SR, ('basso', 2400, 0.8)), 0, 0), (y, 0, quanto))


def _piastre(rng, d, quante, entro, da=700, a=2600, t60=(0.03, 0.12), fitte=1.6):
    """Le piastre di un'armatura che si urtano (o le schegge che cadono): tante lamiere piccole, più fitte all'inizio."""
    y = np.zeros(int(d * SR))
    for _ in range(quante):
        x = piastra(rng, da * (a / da) ** rng.random(), 0.35, rng.uniform(*t60))
        k = int(entro * rng.random() ** fitte * SR)
        m = min(len(x), len(y) - k)
        y[k:k + m] += x[:m] / np.abs(x).max() * rng.uniform(0.3, 1.0) * (1 - 0.5 * k / len(y))
    return y


# le armature vuote: dentro c'è ancora un fiato, e tutto quello che portano addosso suona
@ricetta(3, FORZA['attacca'], sembra=('Grunt', 'Groan', 'Clang', 'Clatter', 'Dishes', 'Rattle', 'Chink'), alto=90)
def armatura_attacca(v, rng):
    return riverbera(somma(0.75, (_nell_elmo(rng, fai(rng, TROVATE['morto_attacca'][v]), -12), 0.02, 0), (_piastre(rng, 0.5, 5, 0.2, 600, 2400), 0, -15)), 'corto', -22, None)


@ricetta(3, FORZA['colpito'], sembra=('Clang', 'Clatter', 'Dishes', 'Chink', 'Rattle', 'Hammer', 'Cutlery'), alto=90)
def armatura_colpito(v, rng):
    lamiera = (('perc_bell', 0.25), ('b_34', 0.36), ('perc_bell', 0.30))[v]
    return riverbera(somma(0.55, (fermo(*lamiera, 0.45), 0, 0), (fermo('glitch_perc3', 2.8, 0.4), 0.01, -4), (_piastre(rng, 0.5, 6, 0.16, 480, 2300), 0, -12), (_nell_elmo(rng, fai(rng, dict(TROVATE['morto_colpito'][v], d=0.34)), -12), 0.06, -9)), 'corto', -21, None)


# le armi che volano da sole: non hanno niente dentro, solo il filo. L'acciaio è una campana (`perc_bell`) molto rallentata
@ricetta(3, FORZA['avvisa'], sembra=('Clang', 'Ding', 'Zing', 'Chink', 'Whoosh'), alto=150)
def arma_avvisa(v, rng):
    """Si sveglia: un filo d'aria che stringe, e la lama canta."""
    nota, k = ((820, 0.50), (640, 0.42), (980, 0.58))[v]
    n = len(tempo(0.42))
    return riverbera(somma(0.95, (rumore(0.42, rng, 2200, 12000, 1.0, 0) * (np.arange(n) / n) ** 2, 0, -8), (fermo('perc_bell', k, 0.8), 0.38, 0), (ferro(rng, nota, 0.8, 0.5, duro=0.95), 0.38, -3)), 'corto', -18, None)


@ricetta(3, FORZA['attacca'], sembra=('Whoosh', 'Zing', 'Clang', 'Whip', 'Arrow'), alto=150)
def arma_attacca(v, rng):
    """La lama che gira nell'aria da sola."""
    k = (0.60, 0.55, 0.66)[v]
    return riverbera(somma(0.6, (fermo('perc_swash', k, 0.5), 0, 0), (ferro(rng, 900 * k, 0.5, 0.4, duro=0.9), 0.12, -14)), 'corto', -22, None)


@ricetta(3, FORZA['colpito'], sembra=('Clang', 'Ding', 'Chink'), alto=150)
def arma_colpito(v, rng):
    lama, urto_ = ((('perc_bell', 0.42), ('glitch_perc3', 2.8)), (('perc_bell', 0.50), ('b_81', 0.5)), (('b_34', 0.50), ('glitch_perc3', 2.4)))[v]
    return riverbera(somma(0.45, (fermo(*lama, 0.42), 0, 0), (fermo(*urto_, 0.3), 0, -5), (botta(rng, 700, 7000, 0.004, 0.05), 0, -4)), 'corto', -21, None)


@ricetta(3, FORZA['muore'], sembra=('Clang', 'Chink', 'Ding', 'Clatter', 'Breaking', 'Cutlery'), alto=120)
def arma_muore(v, rng):
    """Quello che la teneva su se ne va in un soffio, e la lama cade, rimbalza, si ferma."""
    k = (0.46, 0.50, 0.42)[v]
    st = [(fai(rng, _grossa('spirito_muore', v, 1.0, 0.8)), 0, -12)]
    for i, (q, g) in enumerate(((0, 0), (0.34, -5), (0.56, -9), (0.69, -13), (0.77, -17))):
        lama = fermo('perc_bell', k * (1, 1.31, 0.87, 1.52, 1.12)[i], 0.7)
        st += [(lama * np.exp(-np.arange(len(lama)) / SR / (0.22 if i else 0.35)), 0.12 + q, g), (fermo('glitch_perc3', 2.8 * (1 + 0.1 * i), 0.25), 0.12 + q, g - 3), (botta(rng, 700, 7000, 0.003, 0.04), 0.12 + q, g - 4)]
    return riverbera(somma(1.4, *st), 'corto', -18, None)


# ------------------------------------------------------------------ i boss: la stessa bestia, molto più grossa, in uno spazio grande
def _grossa(nome, v, k=0.7, lungo=1.6, **cambia):
    """Una voce già trovata, riletta più piano (`k`) e tenuta più a lungo."""
    tutte = TROVATE[nome]
    p = json.loads(json.dumps(tutte[v % len(tutte)]))
    if 'strati' in p:
        p['D'] *= lungo
        for s in p['strati']:
            for c, m in (('k', k), ('kf', k), ('d', lungo), ('t0', lungo), ('cala', lungo), ('att', lungo)):
                s[c] *= m
    else:
        p['d'] *= lungo
        for c in ('k0', 'k1', 'k2'):
            p[c] *= k
        p['basso'] = max(p.get('basso', 0), 0.5)
    p.update(cambia)
    return p


def _trema(rng, d, hz=70.0, punti=((0, 0), (0.3, 1), (1, 0))):
    """La terra che trema: rumore gravissimo a scatti. I punti della forza vanno da 0 a 1 della durata."""
    n = len(tempo(d))
    scatti = 0.35 + np.clip(S.rumore(n, SR, rng, S.banda(5, 18, 1.0)), 0, 3)
    return satura(S.bande_mobili(n, SR, rng, np.full(n, hz), 0.9, curva(d, *[(q * d, f) for q, f in punti]) * scatti, 32, 1200, 3), 1.2)


def _passo_enorme(rng, d=0.9, v=0):
    """Un piede da una tonnellata: il tonfo, e la pietra che si spacca sotto."""
    return somma(d, (tonfo(100, 40, 0.10, 0.05, 1.4, d), 0, 0), (fai(rng, TROVATE['pietra_attacca'][v % 3]), 0, 3), (_trema(rng, min(d, 0.7), 60, ((0, 0), (0.05, 1), (1, 0))), 0, -8))


@ricetta(1, -15.5, sembra=('Roar', 'Growling'), alto=30, esce=0.3)
def boss_bestia_entra(v, rng):
    """La Madre delle Canne: un ruggito lungo che sale, si strappa e si perde nella valle."""
    d = 2.1
    return riverbera(somma(d, (fai(rng, _grossa('tigre_avvisa', 1, 0.78, 1.9, ruv=0.5)), 0.05, 0), (fai(rng, _grossa('orso_avvisa', 1, 0.8, 1.9)), 0.0, -4), (_trema(rng, 1.8), 0.1, -11)), 'aperto', -12, 3.2)


@ricetta(2, -16.5, sembra=('Roar', 'Growling'), alto=30, esce=0.15)
def boss_bestia_lancia(v, rng):
    """Raccoglie il fiato e ringhia prima di colpire."""
    d = 1.15
    return riverbera(somma(d, (fai(rng, _grossa('tigre_avvisa', 2 * v, 0.80, 1.25)), 0, 0), (fai(rng, _grossa('orso_attacca', v, 0.72, 1.5)), 0.06, -4)), 'aperto', -14, 1.9)


@ricetta(1, -15.0, sembra=('Roar', 'Growling'), alto=30, esce=0.3)
def boss_bestia_furia(v, rng):
    """In furia: due ruggiti uno sull'altro, la terra che risponde."""
    d = 2.2
    return riverbera(somma(d, (fai(rng, _grossa('tigre_attacca', 0, 0.80, 1.5, ruv=0.7, sat=3.2)), 0, -1), (fai(rng, _grossa('tigre_muore', 0, 0.86, 1.15, ruv=0.6, sat=3.4)), 0.62, 0), (_trema(rng, 2.0, 60, ((0, 0), (0.35, 1), (1, 0))), 0.1, -8)), 'aperto', -11, 3.4)


@ricetta(1, -15.5, sembra=('Roar', 'Growling', 'Groan'), alto=30, esce=0.35)
def boss_bestia_muore(v, rng):
    """L'ultimo ruggito che si spegne, il corpo che cade."""
    d = 2.9
    return riverbera(somma(d, (fai(rng, _grossa('tigre_muore', 1, 0.72, 1.7)), 0, 0), (fai(rng, _grossa('orso_muore', 1, 0.75, 1.4)), 0.3, -6), (_passo_enorme(rng), 1.75, -3)), 'aperto', -12, 3.8)


# le statue non hanno una gola, ma quando si muovono la pietra ci fa sopra un ruggito: l'orso, molto più grave, dentro lo scricchiolio
PIETRA_CHE_RUGGISCE = ('Roar', 'Growling', 'Crushing', 'Crack', 'Breaking', 'Rumble', 'Scrape')


@ricetta(1, -15.5, sembra=PIETRA_CHE_RUGGISCE, alto=28, esce=0.3)
def boss_pietra_entra(v, rng):
    """Una montagna che si alza: la pietra che striscia, la voce che le sale da dentro, il primo passo."""
    return riverbera(somma(2.4, (fai(rng, _grossa('pietra_avvisa', 0, 0.9, 1.4)), 0, 0), (fai(rng, _grossa('orso_attacca', 0, 0.55, 2.4)), 0.5, -1), (_passo_enorme(rng, 1.0), 1.45, 0)), 'aperto', -14, 3.3)


@ricetta(2, -16.5, sembra=PIETRA_CHE_RUGGISCE, alto=28, esce=0.15)
def boss_pietra_lancia(v, rng):
    """La pietra che si carica prima di colpire."""
    return riverbera(somma(1.2, (fai(rng, _grossa('orso_avvisa', 2 * v, 0.6, 1.4)), 0, 0), (fai(rng, _grossa('pietra_avvisa', v, 1.0, 1.2)), 0, -3)), 'aperto', -18, 1.9)


@ricetta(1, -15.0, sembra=PIETRA_CHE_RUGGISCE, alto=28, esce=0.3)
def boss_pietra_furia(v, rng):
    """In furia: ruggisce due volte, le crepe si aprono, il piede batte."""
    return riverbera(somma(2.3, (fai(rng, _grossa('orso_avvisa', 0, 0.60, 1.4)), 0, 0), (fai(rng, _grossa('orso_avvisa', 0, 0.65, 1.55)), 0.8, 1), (fai(rng, _grossa('pietra_avvisa', 0, 0.95, 1.3)), 0, -5), (_passo_enorme(rng, 1.0, 1), 1.35, -7)), 'aperto', -16, 3.2)


@ricetta(1, -15.0, sembra=PIETRA_CHE_RUGGISCE, alto=28, esce=0.4)
def boss_pietra_muore(v, rng):
    """Crolla: l'ultimo ruggito, poi tutto in due volte, poi i sassi."""
    return riverbera(somma(3.0, (fai(rng, _grossa('orso_attacca', 0, 0.52, 2.4)), 0, -3), (fai(rng, _grossa('pietra_muore', 0, 0.95, 1.3)), 0.8, 0), (_passo_enorme(rng, 1.0, 2), 1.05, -3), (fai(rng, _grossa('pietra_muore', 1, 0.9, 1.3)), 1.4, -1),
                           (macerie(rng, 1.6, 60, 500, 3800, 1.5, 0.5), 1.3, -4)), 'aperto', -20, 3.7)


def _passo_ferrato(rng, d=0.6):
    """Il passo di un gigante in armatura: il peso, e le piastre che si assestano."""
    return somma(d, (tonfo(110, 48, 0.08, 0.04, 1.6, d), 0, 0), (fermo('perc_bell', rng.uniform(0.2, 0.24), 0.4), 0, -2), (fermo('glitch_perc3', 2.0, 0.4), 0.02, -7), (_piastre(rng, d, 7, 0.2, 420, 1500, (0.05, 0.14)), 0.005, -10))


@ricetta(1, -15.5, sembra=('Clang', 'Clatter', 'Growling', 'Roar', 'Groan', 'Thump', 'Creak', 'Grunt'), alto=32, esce=0.3)
def boss_armatura_entra(v, rng):
    """Un generale che si alza: due passi di ferro, e la voce dentro l'elmo."""
    d = 2.5
    grido = _nell_elmo(rng, fai(rng, _grossa('morto_avvisa', 0, 0.72, 1.6, ruv=0.8)))
    return riverbera(somma(d, (fai(rng, _grossa('armatura_avvisa', 0, 0.7, 1.4)), 0, -7), (_passo_ferrato(rng), 0.10, -2), (_passo_ferrato(rng), 0.72, 0), (grido, 0.95, 1)), 'aperto', -12, 3.4)


@ricetta(2, -16.5, sembra=('Clang', 'Clatter', 'Growling', 'Roar', 'Groan', 'Grunt'), alto=32, esce=0.15)
def boss_armatura_lancia(v, rng):
    """Alza l'arma: il fiato nell'elmo che cresce, il ferro che canta."""
    d = 1.2
    grido = _nell_elmo(rng, fai(rng, _grossa('morto_attacca', v, 0.75, 1.6, ruv=0.7)))
    return riverbera(somma(d, (grido, 0.06, 0), (ferro(rng, (240, 275)[v], 1.0, 0.7, duro=0.75), 0, -10), (aria(rng, 0.7, 0.4, 520, 0.8), 0.1, -8)), 'aperto', -14, 2.0)


@ricetta(1, -15.0, sembra=('Clang', 'Clatter', 'Growling', 'Roar', 'Groan', 'Grunt', 'Shout', 'Gong'), alto=32, esce=0.3)
def boss_armatura_furia(v, rng):
    """In furia: l'arma battuta sullo scudo, e un grido."""
    d = 2.3
    grido = _nell_elmo(rng, fai(rng, _grossa('morto_attacca', 0, 0.85, 2.2, ruv=0.9, sat=3.5)), -4)
    return riverbera(somma(d, (_passo_ferrato(rng), 0, -1), (_passo_ferrato(rng), 0.34, 0), (grido, 0.52, 3), (_trema(rng, 1.6, 65), 0.4, -12)), 'aperto', -13, 3.2)


@ricetta(1, -15.5, sembra=('Roar', 'Hammer', 'Clang', 'Clatter', 'Smash', 'Groan', 'Grunt', 'Dishes', 'Breaking', 'Thump'), alto=32, esce=0.35)
def boss_armatura_muore(v, rng):
    """Il fiato che esce dall'elmo, le ginocchia, e un'armatura vuota che cade."""
    d = 3.0
    fiato = _nell_elmo(rng, fai(rng, _grossa('uomo_muore', 0, 0.62, 1.5)))
    return riverbera(somma(d, (fiato, 0, 0), (_passo_ferrato(rng), 0.95, 0), (fai(rng, _grossa('armatura_muore', 0, 0.75, 1.3)), 1.35, 1), (_passo_enorme(rng, 0.8), 1.38, -3)), 'aperto', -12, 3.8)


@ricetta(1, -16.0, sembra=('Groan', 'Sigh', 'Wail', 'Choir', 'Wind', 'Breathing', 'Whispering', 'Howl'), alto=45, esce=0.4)
def boss_spirito_entra(v, rng):
    """La Dama della Luna: un coro lontano che inspira, un sospiro grande come una stanza."""
    d = 2.6
    coro = mono(percosso('voci', 62, 80, 3.0, 2.0))
    return riverbera(somma(d, (fai(rng, _grossa('spirito_muore', 1, 0.90, 1.4)), 0, 0), (fai(rng, _grossa('spirito_muore', 2, 0.82, 1.3)), 0.95, -2), (taglia(coro, 0, 2.4, 0.9, 0.9), 0.1, -16), (rintocchi(rng, 2.0, [587.3, 880.0], S.VETRO, 1.8, 0.35, 0.03, 0.21), 0.5, -24)), 'aperto', -14, 3.6)


@ricetta(2, -17.0, sembra=('Groan', 'Sigh', 'Gasp', 'Wail', 'Breathing', 'Whispering', 'Choir', 'Wind'), alto=45, esce=0.2)
def boss_spirito_lancia(v, rng):
    """Inspira la luce prima di lasciarla andare."""
    d = 1.3
    return riverbera(somma(d, (fai(rng, _grossa('spirito_attacca', v, 0.85, 1.8)), 0.05, 0), (rintocchi(rng, 1.2, ([440.0, 659.3], [392.0, 587.3])[v], S.VETRO, 1.2, 0.35, 0.03, 0.12), 0.1, -18)), 'aperto', -14, 2.2)


@ricetta(1, -15.5, sembra=('Groan', 'Wail', 'Sigh', 'Screaming', 'Howl', 'Wind', 'Choir'), alto=45, esce=0.35)
def boss_spirito_furia(v, rng):
    """In furia: il lamento si apre e i vetri tremano."""
    d = 2.4
    return riverbera(somma(d, (fai(rng, _grossa('spirito_colpito', 0, 0.9, 1.8)), 0, -1), (fai(rng, _grossa('spirito_avvisa', 0, 1.05, 1.6)), 0.45, 0), (fai(rng, _grossa('spirito_attacca', 1, 0.8, 1.8)), 1.0, -2), (vetri(rng, 1.4, 40, 2600, 9000, 1.3, 0.12), 0.35, -17), (_trema(rng, 1.8, 90), 0.2, -15)), 'aperto', -12, 3.4)


@ricetta(1, -15.5, sembra=('Groan', 'Sigh', 'Wail', 'Glass', 'Chime', 'Wind chime', 'Gasp', 'Choir'), alto=45, esce=0.5)
def boss_spirito_muore(v, rng):
    """Un sospiro lunghissimo, e la luce che si rompe in schegge che cadono."""
    d = 3.2
    return riverbera(somma(d, (fai(rng, _grossa('spirito_muore', 0, 0.85, 1.6)), 0, 0), (vetri(rng, 1.8, 60, 2200, 9500, 1.9, 0.16), 1.2, -9), (rintocchi(rng, 2.0, [880.0, 659.3, 440.0, 293.7], S.VETRO, 2.0, 0.4, 0.03, 0.16), 1.2, -14)), 'aperto', -11, 4.0)


@ricetta(3, -18.0, sembra=('Heart', 'Pulse', 'Throbbing', 'Whoosh'), alto=35, esce=0.04)
def avviso(v, rng):
    """«Togliti di lì»: un battito di cuore, e l'aria che si gonfia sopra il cerchio."""
    return riverbera(somma(0.75, (fermo('gs_heartbeat', (0.95, 0.88, 1.02)[v]), 0, 0), (fermo('perc_swash', (0.5, 0.46, 0.54)[v], 0.7)[::-1], 0, -4)), 'corto', -24, 0.85)


# ------------------------------------------------------------------ i passi
def _grani(rng, d, da, a, al_secondo, cala, duri=0.6):
    """Tanti scricchiolii piccolissimi (neve, sabbia, foglie secche), sempre più radi."""
    n = int(d * SR)
    y = np.zeros(n)
    for _ in range(max(1, int(al_secondo * cala * 1.2))):
        f = da * (a / da) ** rng.random()
        m = int(min(0.012, 9 / f) * SR)
        i = int((rng.exponential(cala) + 0.004 * rng.random()) * SR)
        if i + m >= n:
            continue
        u = np.arange(m) / SR
        y[i:i + m] += (np.sin(2 * np.pi * f * u + 6.28 * rng.random()) * (1 - duri) + duri * rng.standard_normal(m)) * np.exp(-u * f / 3) * min(rng.pareto(1.6) + 0.1, 4)
    return y


def passo(rng, d=0.26, nota=150, fondo=70, cala=0.03, g_ton=-60, tda=1200, ta=6000, tcala=0.004, g_toc=-60, sda=700, sa=6000, scala=0.05, ssale=0.01, grana=60, gforza=0.8, g_suo=-60, pq=0.09, pcala=0.05,
          g_pun=-60, gda=900, ga=6000, gsec=500, gcala=0.05, g_gra=-60, lnota=230, lt60=0.09, g_leg=-60, vera_='gs_footstep', vk=1.0, g_ver=-60, bolle=0, g_bol=-60, bda=500, ba=2500):
    """Un piede che si posa: il tonfo del tallone (`ton`), il tocco secco della suola (`toc`), la suola che preme (`suo`) e un attimo dopo la
    punta (`pun`); poi quello che c'è sotto: grani (`gra`: sabbia, neve, foglie), legno (`leg`), bolle (`bol`), e una registrazione (`ver`).
    I `g_…` sono dB."""
    t = tempo(d)
    n = len(t)

    def suola(quando, spegne, sale):
        g = np.clip(1 + gforza * S.rumore(n, SR, rng, S.banda(grana * 0.5, grana * 2, 1.0)), 0.02, 4)
        u = np.maximum(t - quando, 0)
        return rumore(d, rng, sda, sa, 1.0, -2) * g * dolce(u / sale) * np.exp(-u / spegne) * (t >= quando)
    st = []
    if g_ton > -40:
        st.append((tonfo(nota * rng.uniform(0.93, 1.07), fondo, cala, 0.02, 1.4, d), 0, g_ton))
    if g_toc > -40:
        st.append((botta(rng, tda, ta, tcala, 0.05), 0, g_toc))
    if g_suo > -40:
        st.append((suola(0, scala, ssale), 0, g_suo))
    if g_pun > -40:
        st.append((suola(pq * rng.uniform(0.9, 1.1), pcala, ssale * 1.5), 0, g_suo + g_pun))
    if g_gra > -40:
        st.append((_grani(rng, d, gda, ga, gsec, gcala), 0, g_gra))
    if g_leg > -40:
        st += [(S.legno(lnota * rng.uniform(0.95, 1.05), rng, SR, t60=lt60, colpo=0.3), 0, g_leg), (S.legno(lnota * 2.6 * rng.uniform(0.94, 1.06), rng, SR, t60=lt60 * 0.5, colpo=0.2), 0, g_leg - 9)]
    if g_ver > -40:
        m = tempo(min(d, len(vera(vera_)[0]) / SR / vk - 0.01))
        st.append((rilegge(vera_, 0, np.full(len(m), vk * rng.uniform(0.95, 1.05))) * dolce((m[-1] - m) / 0.02), 0, g_ver))
    if bolle >= 1:
        y = np.zeros(n)
        for _ in range(int(bolle)):
            b = S.bolla(bda * (ba / bda) ** rng.random(), rng, SR)
            i = int((0.01 + 0.13 * rng.random() ** 1.3) * SR)
            m = min(len(b), n - i)
            y[i:i + m] += b[:m] * rng.uniform(0.3, 1)
        st.append((y, 0, g_bol))
    return somma(d, *st) * dolce((d - t) / 0.04)


# su che cosa si cammina, e che cosa deve sembrare. Un passo solo è un tocco qualunque: si giudica in fila con gli altri (`fila`: quando cade ognuno)
PASSI = {'erba': ('Walk', 'Run', 'Rustle', 'Shuffle', 'Crunch'), 'terra': ('Walk', 'Run', 'Shuffle', 'Crunch'), 'sabbia': ('Walk', 'Shuffle', 'Crunch', 'Run'), 'pietra': ('Walk', 'Run', 'Tap', 'Clip-clop'),
         'legno': ('Walk', 'Run', 'Wood', 'Knock', 'Thump'), 'neve': ('Crunch', 'Walk', 'Crushing', 'Crumpling'), 'acqua': ('Splash', 'Slosh', 'Walk', 'Water')}
ZOCCOLI = {'terra': ('Clip-clop', 'Horse'), 'pietra': ('Clip-clop', 'Horse'), 'neve': ('Clip-clop', 'Horse', 'Run', 'Walk')}
CORSA = (0, 0.31, 0.62, 0.93)
CAVALCATA = (0, 0.21, 0.42, 0.63, 0.90, 1.0, 1.07, 1.17, 1.36, 1.46, 1.53, 1.63)            # quattro battute di passo, poi due di galoppo
for _t, _che, _quando, _forza in [(f'passo_{t}', c, CORSA, -26.0) for t, c in PASSI.items()] + [(f'zoccolo_{t}', c, CAVALCATA, -24.5) for t, c in ZOCCOLI.items()]:
    _p = TROVATE.get(_t, [])
    for _v in range(5 if _p else 0):
        _metti(f'{_t}_{_v + 1}', lambda rng, p=_p[_v % len(_p)]: passo(rng, **p), _forza, 3, _che, alto=45, esce=0.03, fila=_quando)


# ------------------------------------------------------------------ oggetti e gesti
def _monete(rng, d, quante, passo_, nota=3100.0, t60=0.16):
    """Monete che si toccano: ogni volta suonano in due, coi modi stonati di un dischetto di metallo."""
    y = np.zeros(int(d * SR))
    q = 0.0
    note = nota * np.exp(rng.uniform(-0.3, 0.45, 6))
    for i in range(quante):
        for f in rng.choice(note, 2, replace=False):
            x = sum(a * np.sin(2 * np.pi * f * m * tempo(0.4) * (1 + 0.002 * rng.normal()) + 6.28 * rng.random()) * np.exp(-6.9 * tempo(0.4) / (t60 * rng.uniform(0.6, 1.4) / m ** 0.7))
                    for m, a in ((1.0, 1.0), (1.51, 0.6), (1.73, 0.7), (2.33, 0.55), (2.98, 0.35), (3.91, 0.25)) if f * m < 16000)
            a = int(q * SR)
            n = min(len(x), len(y) - a)
            if n > 0:
                y[a:a + n] += x[:n] * rng.uniform(0.4, 1.0) * (1.0 - 0.5 * i / quante)
        k = int(q * SR)
        c = botta(rng, 3500, 14000, 0.0012, 0.01)
        n = min(len(c), len(y) - k)
        if n > 0:
            y[k:k + n] += c[:n] * 0.8
        q += passo_ * rng.uniform(0.35, 1.7)
    return y


@ricetta(3, -19.0, sembra=('Coin', 'Chink', 'Jingle', 'Cash', 'Tinkle', 'Keys'), alto=300)
def moneta(v, rng):
    """I tael che finiscono nella borsa."""
    return somma(0.55, (_monete(rng, 0.55, (4, 5, 3)[v], 0.055, (3000, 2750, 3300)[v]), 0, 0), (botta(rng, 300, 2600, 0.03, 0.12, 0.01), 0.10, -14))


GRADI = ((), (69, 74), (62, 69, 76), (57, 62, 69, 76), (50, 57, 62, 69, 74, 78, 81))       # quinte larghe, sotto il do acuto: più su l'arpa sembra la suoneria di un telefono


def _stoffa(rng, d, da=700, a=9000):
    """Una borsa di tela, una manica: una strisciata morbida, che la trama fa tremare."""
    t = tempo(d)
    return rumore(d, rng, da, a, 1.2, -1) * np.sin(np.pi * (t / d) ** 0.7) * np.clip(1 + S.rumore(len(t), SR, rng, S.banda(5, 30, 1.0)), 0.05, 3)


def _corda(nota):
    """Una corda dell'arpa, che si spegne da sé."""
    return taglia(percosso('arpa', nota, 90, 2.5), 0, None, 0.0005, 1.2)


def _bottino(grado, rng):
    """Raccogliere: la mano nella borsa, e più la cosa è rara più corde dell'arpa si accendono (e per le ultime due, stelle e voci)."""
    d = (0.45, 0.9, 1.3, 1.9, 2.8)[grado]
    st = [(_stoffa(rng, 0.26), 0, -4 - 2 * grado), (S.legno(520, rng, SR, t60=0.06, colpo=0.35), 0.05, -5 - 2 * grado)]
    st += [(_corda(n), 0.06 + i * (0, 0.035, 0.045, 0.05, 0.055)[grado] + rng.uniform(0, 0.006), -1.5 * (len(GRADI[grado]) - 1 - i) / 2) for i, n in enumerate(GRADI[grado])]
    if grado >= 3:
        st.append((taglia(percosso('batteria', 84, 90, 2.5), 0.1, min(d, 2.2), 0.05, 0.8), 0.05, -10))
        st.append((rintocchi(rng, d, (1174.7, 1760.0), S.GIADA, 1.4, 0.3, 0.02, 0.09), 0.30, -12))
    if grado == 4:
        st.append((taglia(mono(percosso('coro', 62, 80, 2.6, 1.5)), 0, 2.4, 0.3, 1.0), 0.12, -10))
        st.append((gong(2.2, 0.5), 0.0, -16))
    x = somma(d, *st)
    return riverbera(x, 'aperto', -16 + grado, d + 0.25 * grado) if grado else riverbera(x, 'corto', -20, None)


for _g, _che in enumerate((('Coin', 'Wood', 'Tap', 'Rustle', 'Tick', 'Thunk', 'Knock'), *[('Music', 'Harp', 'Ding', 'Chime', 'Glockenspiel', 'Jingle')] * 4)):
    _metti(f'bottino_grado{_g}', lambda rng, g=_g: _bottino(g, rng), (-22.0, -21.0, -20.0, -19.0, -18.0)[_g], 5, _che, alto=60, esce=0.12)


def _sorso(hz, d=0.16):
    """La gola che manda giù: una nota bassa che scivola in su."""
    u = tempo(d) / d
    return np.sin(2 * np.pi * np.cumsum(hz * 2.0 ** (1.1 * u ** 2)) / SR) * np.sin(np.pi * u ** 0.7) ** 2


@ricetta(2, -20.5, sembra=('Drip', 'Pour', 'Gurgling', 'Liquid', 'Trickle', 'Water', 'Bubble', 'Fill', 'Plop'), alto=70)
def pozione(v, rng):
    """Il tappo di sughero, tre sorsi, e il calore che scende."""
    tappo = somma(0.12, (S.bolla((620, 560)[v], rng, SR, 60, 0.5), 0, 0), (botta(rng, 900, 5200, 0.004, 0.03), 0, -5))
    sorsi = [(_sorso((260, 245)[v] + 20 * i), 0.20 + 0.21 * i, -4.0 - i) for i in range(3)]
    return riverbera(somma(0.98, (tappo, 0, -2), (fermo('gs_bubbles', (1.0, 0.85)[v], 0.75, 0.05), 0.12, 0), *sorsi, (rintocchi(rng, 0.6, [440.0, 587.3], S.GIADA, 0.7, 0.3, 0.02, 0.07), 0.55, -14)), 'corto', -18, None)


def _incudine(rng):
    """Il martello sull'incudine: la botta, e l'acciaio che canta (una campana a un quarto della velocità)."""
    return somma(0.9, (fermo('perc_bell', rng.uniform(0.24, 0.26), 0.9), 0, 0), (piastra(rng, 1180, 0.6, 0.30, 15, 0.6, 0.85), 0, -7), (botta(rng, 900, 8000, 0.004, 0.05), 0, -5), (tonfo(210, 95, 0.03, 0.02, 1.5, 0.3), 0, -9))


@ricetta(1, -17.0, 5, sembra=('Clang', 'Ding', 'Harp', 'Music'), alto=45, esce=0.3)
def forgia_riesce(v, rng):
    """Riuscito: tre martellate, e dalla terza il pezzo prende luce: l'arpa sale in maggiore."""
    arpa = [(_corda(n), 0.66 + 0.06 * i, 0) for i, n in enumerate((62, 69, 74, 78, 81))]
    return riverbera(somma(2.3, (_incudine(rng), 0, -5), (_incudine(rng), 0.27, -3), (_incudine(rng), 0.58, 0), *arpa,
                           (rintocchi(rng, 1.5, (880.0, 1174.7), S.GIADA, 1.7, 0.4, 0.04, 0.09), 0.95, -14), (vampa(rng, 0.8, 0.12, 420, 1.2), 0.54, -14)), 'aperto', -14, 2.6)


@ricetta(1, -18.0, 4, sembra=('Clang', 'Ding', 'Thunk', 'Knock', 'Steam', 'Hiss'), alto=45, esce=0.15)
def forgia_fallisce(v, rng):
    """Fallito: una martellata buona, la seconda suona sorda come un ceppo, e il ferro si spegne nell'acqua."""
    buona = _incudine(rng)
    t = np.arange(len(buona)) / SR
    buona = buona * np.where(t < 0.16, 1, np.exp(-(t - 0.16) / 0.03))                    # la mano che la ferma
    sorda = somma(0.5, (fermo('gs_gtr_cut_up', 0.32, 0.4), 0, 0), (fermo('gs_str_slap', 0.4, 0.3), 0, -4), (S.filtra(fermo('perc_bell', 0.16, 0.25), SR, ('basso', 1100, 0.7)), 0, -10))
    vapore = fermo('ambi_lunar_land', 0.5, 1.0)
    vapore = vapore * curva(len(vapore) / SR, (0, 0), (0.04, 1), (0.30, 0.5), (0.99, 0))[:len(vapore)]
    return riverbera(somma(1.5, (buona, 0, 0), (sorda, 0.30, 1), (vapore, 0.40, -7)), 'corto', -19, 1.5)


@ricetta(1, -16.5, 4, sembra=('Breaking', 'Smash', 'Shatter', 'Clang', 'Glass', 'Clatter', 'Crack', 'Hammer'), alto=40, esce=0.2)
def forgia_rompe(v, rng):
    """Il pezzo va in frantumi: la martellata, lo schianto, le schegge di ferro che cadono e ballano."""
    d = 2.0
    return riverbera(somma(d, (_incudine(rng), 0, -5), (legge(registrato('glitch_perc3'), 1.0), 0.23, 0), (tonfo(190, 60, 0.09, 0.03, 2.0, 0.5), 0.23, -2), (vetri(rng, 0.7, 22, 1500, 6000, 1.8, 0.07), 0.24, -8), (_piastre(rng, 1.4, 15, 1.1, 900, 3200, (0.04, 0.16)), 0.28, -2)), 'corto', -15, d)


@ricetta(2, -21.0, sembra=('Scrape', 'Zing', 'Clang', 'Chink', 'Ding'), alto=120, esce=0.06)
def equipaggia_arma(v, rng):
    """L'arma che esce dal fodero e trova la mano: il fruscio che stringe, il filo che canta, l'impugnatura."""
    u = np.arange(len(tempo(0.24))) / len(tempo(0.24))
    fodero = rumore(0.24, rng, (2500, 2200)[v], 12000, 1.0, 0) * u ** 1.6 * (1 - u) ** 0.25
    return riverbera(somma(0.62, (fodero, 0, -5), (ferro(rng, (820, 760)[v], 0.55, 0.5, duro=0.95), 0.20, 0), (fermo('perc_bell', (0.50, 0.47)[v], 0.4), 0.20, -9), (S.legno(300, rng, SR, t60=0.05, colpo=0.4), 0.33, -10)), 'corto', -19, 0.95)


@ricetta(2, -21.5, sembra=('Rustle', 'Crumpling', 'Crunch', 'Tearing', 'Scrape', 'Rub', 'Zipper', 'Shuffle'), alto=90, esce=0.06)
def equipaggia_veste(v, rng):
    """L'armatura che si allaccia: il cuoio che scricchiola, la stoffa, due cinghie."""
    cinghie = [(S.legno(hz, rng, SR, t60=0.045, duro=0.4), q, g) for hz, q, g in ((210, 0.24, -13), (180, 0.45, -11))]
    return riverbera(somma(0.7, (mono(fai(rng, TROVATE['veste'][v])), 0, 0), (_stoffa(rng, 0.36, 500, 5000), 0, -13), (_stoffa(rng, 0.26, 500, 5000), 0.32, -14), *cinghie), 'corto', -24, None)


@ricetta(1, -17.0, 5, sembra=('Whoosh', 'Wind', 'Chime', 'Wind chime', 'Choir', 'Music', 'Sigh'), alto=45, esce=0.4)
def viaggio(v, rng):
    """Partire (e arrivare) per magia: l'aria che si avvita verso l'alto, un accordo di giada che resta dov'eri."""
    d = 2.1
    n = len(tempo(1.3))
    vortice = S.bande_mobili(n, SR, rng, np.geomspace(240, 2600, n) * np.exp(0.18 * np.sin(2 * np.pi * np.cumsum(np.linspace(3, 11, n)) / SR)), 0.7, curva(1.3, (0, 0), (0.55, 1), (0.85, 0.55), (1.3, 0)) ** 1.4, 100, 12000, 4)
    coro = taglia(mono(percosso('voci', 69, 70, 2.4, 1.4)), 0, 1.7, 0.35, 0.8)
    return riverbera(somma(d, (vortice, 0, 0), (legge(registrato('perc_swash'), 0.55), 0.18, -4), (rintocchi(rng, 1.7, [293.7, 440.0, 587.3, 880.0, 1174.7], S.GIADA, 1.8, 0.35, 0.03, 0.055), 0.36, -4), (coro, 0.2, -9)), 'aperto', -12, 3.0)


def _gira(nome, k, corsa, da=0.0):
    """Una registrazione che va avanti e indietro (così non finisce mai), veloce e forte quanto dice `corsa` (0-1): un verricello, una catena."""
    x = vera(nome)[0]
    giro = 2 * (len(x) - 2)
    p = (da * len(x) + np.cumsum(k * (0.35 + 0.65 * corsa))) % giro
    p = giro / 2 - np.abs(p - giro / 2)
    i = p.astype(int)
    u = p - i
    return (x[i] * (1 - u) + x[i + 1] * u) * (0.25 + 0.75 * corsa)


@ricetta(2, -17.0, 4, sembra=('Ratchet', 'Gears', 'Mechanisms', 'Thump', 'Thunk', 'Door', 'Slam', 'Creak', 'Scrape', 'Rumble'), alto=35, esce=0.25)
def porta(v, rng):
    """Il cancello di una Prova che scende nel pavimento (o il ponte che sale): la leva, il verricello, il ferro che gratta la pietra, il tonfo."""
    n = len(tempo(2.12))
    corsa = np.sin(np.pi * np.linspace(0, 1, n)) ** 0.7                    # va come il cancello che si vede: parte piano, corre, si ferma
    gratta = S.bande_mobili(n, SR, rng, np.full(n, (420.0, 360.0)[v]), 1.3, corsa * (0.3 + np.clip(S.rumore(n, SR, rng, S.banda(9, 30, 1.0)), 0, 3)), 70, 7000, 3)
    fondo = somma(0.7, (fermo('gs_gtr_cut_up', 0.25, 0.5), 0, 0), (fermo('gs_str_slap', 0.25, 0.5), 0, -3), (tonfo(110, 46, 0.10, 0.04, 1.6, 0.7), 0, -5), (ghiaia(rng, 0.6, 260, 2200, 24, 0.18), 0.02, -14))
    return riverbera(somma(2.85, (fermo('gs_gtr_cut_down', 0.5, 0.3), 0, -8), (_gira('b_58', (0.80, 0.72)[v], corsa), 0.08, 0), (gratta, 0.08, -8), (_trema(rng, 2.1, 75, ((0, 0), (0.5, 1), (1, 0))), 0.08, -14), (fondo, 2.18, 2)), 'pietra', -16, 3.4)


@ricetta(1, -28.0, 5, sembra=('Tick', 'Tap', 'Wood', 'Clicking', 'Knock'), alto=200, esce=0.01)
def clic(v, rng):
    """Due bacchette che si sfiorano: un pulsante piccolo."""
    return fermo('b_31', 0.62, 0.08)


@ricetta(1, -23.0, 5, sembra=('Knock', 'Wood', 'Tap', 'Thunk'), alto=90, esce=0.03)
def errore(v, rng):
    """«Non si può», in mezzo a una lotta: due nocche sul legno, piccole. Si sente molto spesso: non deve infastidire."""
    return S.filtra(somma(0.28, (fermo('gs_gtr_cut_up', 0.45, 0.2), 0, 0), (fermo('gs_gtr_cut_up', 0.40, 0.2), 0.09, -2)), SR, ('basso', 3400, 0.7))


@ricetta(1, -16.5, 4, sembra=('Thump', 'Thunk', 'Heart', 'Bass drum', 'Whack', 'Slap', 'Door'), alto=35, esce=0.4)
def morte(v, rng):
    """Chi gioca cade: le ginocchia, il corpo a terra, e il cuore che rallenta. Il gemito lo mette il client (`uomo_muore`), con la voce di chi cade."""
    d = 2.6
    cuore = fermo('gs_heartbeat', 0.8)
    st = [(botta(rng, 110, 1500, 0.03, 0.3), 0.44, -5), (botta(rng, 70, 900, 0.07, 0.5), 0.66, 0), (botta(rng, 200, 3200, 0.03, 0.3), 0.66, -9), (_stoffa(rng, 0.4), 0.45, -10), (piastra(rng, 720, 0.4, 0.10), 0.68, -12)]
    st += [(cuore, 1.15, -4), (cuore, 1.95, -8)]
    return riverbera(somma(d, *st), 'aperto', -13, 3.2)


@ricetta(3, -16.0, 4, sembra=('Thump', 'Crushing', 'Crack', 'Thunk', 'Rumble', 'Breaking'), alto=28, esce=0.1)
def passo_gigante(v, rng):
    """Il passo di un boss: si sente prima di vederlo."""
    return riverbera(_passo_enorme(rng, 0.9, v), 'aperto', -24, 1.3)


# ------------------------------------------------------------------ in giro per il mondo
@ricetta(3, -16.0, 4, sembra=('Crow', 'Caw'), alto=250, esce=0.08)
def corvo(v, rng):
    """Un corvo vero (davidworksonline, pubblico dominio): due o tre gridi, mai uguali."""
    n = len(vera('misc_crow')[0]) / SR
    gridi = [((0.0, 1.10), (0.62, 0.98)), ((0.0, 1.06), (0.46, 0.98)), ((0.0, 0.95), (0.42, 1.02), (0.86, 0.93))][v]
    st = []
    for q, k in gridi:
        m = len(tempo(n / k - 0.02))
        st.append((rilegge('misc_crow', 0, np.full(m, k * rng.uniform(0.98, 1.02))), q, rng.uniform(-3, 0)))
    return riverbera(somma(gridi[-1][0] + n / 0.9, *st), 'aperto', -15, None)


@ricetta(3, -16.0, 4, sembra=('Thunder',), alto=26, esce=0.8)
def tuono(v, rng):
    """Il tuono di un temporale, che rotola da una valle all'altra: è un fiume in piena a un quarto della velocità."""
    k, da, d, *punti = ((0.25, 0.30, 4.6, (0, 0.2), (0.06, 1), (0.5, 0.75), (1.4, 0.5), (2.2, 0.65), (4.6, 0)),          # vicino: lo schianto, poi il brontolio
                        (0.25, 0.15, 5.2, (0, 0), (0.5, 0.5), (1.1, 1), (2.0, 0.55), (3.0, 0.7), (5.2, 0)),              # lontano: arriva piano
                        (0.28, 0.10, 3.9, (0, 0.1), (0.04, 1), (0.35, 0.5), (0.8, 0.8), (1.8, 0.35), (3.9, 0)))[v]
    acqua = fermo('gs_river', k, d, da)
    x = acqua * curva(d, *punti)[:len(acqua)]
    if v == 0:
        x = somma(d, (x, 0, 0), (schianto(rng, 1.4, 700.0, 2600.0, 3.0, 0.0034, 0.5), 0, -8))
    return riverbera(x, 'aperto', -16, d + 0.5)


# ------------------------------------------------------------------ i guerrieri vuoti che vanno in pezzi (godot/script/cocci.gd)
COCCIO = [(1, 1), (1.83, .8), (2.71, .6), (4.2, .4), (5.9, .25)]


def _coccio(rng, nota, d=0.24, t60=0.055):
    """Un pezzo di terracotta che tocca terra: una nota corta e sorda, coi modi di una conca, e lo scatto secco dell'urto. (Con la nota più lunga o più pulita
    sembra una moneta.)"""
    return somma(d, (S.rintocco(nota, d, rng, SR, COCCIO, t60, 0.8, 0.012, 1.0), 0, 0), (urto(rng, nota * 0.6, nota * 0.3, 0.014, 0.016, 700, 5200, g_nota=-20), 0, 1), (botta(rng, 1100, 6500, 0.004, 0.05), 0, -3))


@ricetta(3, -16.0, sembra=('Breaking', 'Smash', 'Crack', 'Shatter', 'Dishes', 'Crushing', 'Glass'), alto=70)
def coccio_rompe(v, rng):
    """Una statua di coccio che va in pezzi: lo schianto del vaso grosso, poi i cocci che rimbalzano, sempre più radi."""
    grosso = S.rintocco((178, 214, 156)[v], 0.4, rng, SR, COCCIO, 0.13, 0.85, 0.004, 1.0)
    st = [(urto(rng, 320, 130, 0.05, 0.05, 700, 4600), 0, 0), (grosso, 0, -3), (macerie(rng, 1.0, 46, 700, 4200, 1.9, 0.75), 0.01, -4), (ghiaia(rng, 0.8, 700, 4600, 34, 0.24), 0.03, -12)]
    for _ in range(18):
        q = 0.03 + 0.95 * rng.random() ** 1.5
        st.append((_coccio(rng, 360 * 6.0 ** rng.random(), 0.24, rng.uniform(0.035, 0.09)), q, -7 - 9 * rng.random() - 7 * q))
    return riverbera(somma(1.35, *st), 'corto', -18, None)


@ricetta(4, -21.0, sembra=('Breaking', 'Crack', 'Chink', 'Dishes', 'Clatter', 'Knock', 'Tap', 'Glass'), alto=90)
def coccio_cade(v, rng):
    """Un coccio solo: tocca, rimbalza una volta o due, si ferma."""
    nota = (430, 560, 350, 650)[v]
    st = [(_coccio(rng, nota, 0.24, 0.04), 0, 0), (macerie(rng, 0.30, 16, 900, 4600, 1.5, 0.85), 0.004, -4), (ghiaia(rng, 0.3, 800, 5000, 40, 0.07), 0.004, -9)]
    for q, g in ((0.105, -5), (0.170, -10))[:1 + v % 2]:
        st += [(_coccio(rng, nota * rng.uniform(1.04, 1.25), 0.2, 0.03), q, g), (macerie(rng, 0.15, 6, 1100, 4800, 1.5, 0.85), q, g - 5)]
    return riverbera(somma(0.55, *st), 'corto', -20, None)


def _spento(x, cala):
    """Un suono che tocca terra e si smorza."""
    return x * np.exp(-np.arange(x.shape[-1]) / SR / cala)


def _campana_rotta(rng, k, d):
    """Un vaso di bronzo che si spacca: la campana vera delle armature, riletta piano, e venti modi fitti sopra (con pochi modi larghi è un campanaccio)."""
    return somma(d, (fermo('perc_bell', k, d), 0, 0), (fermo('b_34', k * 1.35, d), 0.004, -4), (piastra(rng, 1250 * k / 0.2, d, 0.5, 23, 0.7, 0.8), 0, -8), (fermo('glitch_perc3', 2.4, 0.4), 0, -3))


@ricetta(3, -16.0, sembra=('Clang', 'Clatter', 'Smash', 'Dishes', 'Breaking', 'Hammer', 'Gong', 'Chink'), alto=70)
def bronzo_rompe(v, rng):
    """Il bruciaprofumi che crolla: la campana rotta, poi le piastre che rotolano."""
    st = [(urto(rng, 260, 110, 0.05, 0.05, 600, 3800), 0, -3), (_campana_rotta(rng, (0.21, 0.18, 0.24)[v], 1.3), 0, 0), (_piastre(rng, 1.4, 20, 1.05, 720, 2700, (0.05, 0.16), 1.5), 0.05, -5), (macerie(rng, 0.9, 20, 700, 3800, 1.7, 0.7), 0.04, -10)]
    for q in (0.22, 0.41, 0.55, 0.74):
        st.append((fermo('glitch_perc3', rng.uniform(2.0, 3.4), 0.3), q + 0.06 * rng.random(), -6 - 9 * q))
        st.append((_spento(fermo('perc_bell', rng.uniform(0.30, 0.55), 0.35), 0.10), q, -7 - 9 * q))
    return riverbera(somma(1.7, *st), 'corto', -17, None)


@ricetta(3, -21.0, sembra=('Clang', 'Clatter', 'Chink', 'Dishes', 'Hammer', 'Ding'), alto=90)
def bronzo_cade(v, rng):
    """Una piastra sola che rimbalza."""
    k = (0.42, 0.33, 0.52)[v]
    st = []
    for i, (q, g) in enumerate(((0, 0), (0.13, -6), (0.21, -11))):
        st += [(_spento(fermo('perc_bell', k * (1, 1.22, 0.9)[i], 0.45), 0.13), q, g), (fermo('glitch_perc3', 2.6 + 0.3 * i, 0.3), q, g - 2), (_piastre(rng, 0.3, 4, 0.05, 900, 3000, (0.03, 0.09)), q, g - 8), (botta(rng, 700, 6500, 0.003, 0.05), q, g - 4)]
    return riverbera(somma(0.8, *st), 'corto', -20, None)


@ricetta(3, -16.0, sembra=('Crushing', 'Breaking', 'Rumble', 'Crack', 'Smash', 'Thump'), alto=45)
def arenaria_rompe(v, rng):
    """La statua di arenaria che si sbriciola: blocchi sordi e una cascata di sabbia."""
    st = [(tonfo((150, 128, 170)[v], 58, 0.11, 0.04, 1.8), 0, -1), (urto(rng, 240, 100, 0.07, 0.07, 400, 2600), 0, 0), (macerie(rng, 1.2, 52, 260, 2200, 1.7, 0.85), 0.01, -2), (ghiaia(rng, 1.4, 380, 3400, 24, 0.5), 0.05, -7), (rumore(1.4, rng, 1500, 9000, 1.0, 0) * curva(1.4, (0, 0), (0.12, 1), (0.5, 0.5), (1.4, 0)), 0.02, -19)]
    return riverbera(somma(1.6, *st), 'corto', -18, None)


@ricetta(3, -21.0, sembra=('Thump', 'Crushing', 'Crack', 'Breaking', 'Knock', 'Thud'), alto=60)
def arenaria_cade(v, rng):
    st = [(tonfo((190, 150, 230)[v], 80, 0.045, 0.02, 1.7), 0, -5), (urto(rng, 300, 140, 0.03, 0.03, 500, 2800), 0, -1), (macerie(rng, 0.40, 24, 400, 2600, 1.6, 0.85), 0.01, 0), (ghiaia(rng, 0.45, 600, 3600, 30, 0.14), 0.02, -7)]
    return riverbera(somma(0.55, *st), 'corto', -20, None)


def main():
    """creature.py --prese nome… : dodici prese di ogni suono, giudicate dall'orecchio; stampa la riga da mettere in PRESE."""
    import sys
    from orecchio import Orecchio
    from lotta import RIDICOLI
    o = Orecchio()
    scelte = {}
    for nome in sys.argv[2:]:
        r = RICETTE[nome]
        voti = []
        for k in range(12):
            PRESE[nome] = k
            x = mono(r['fa']()[0])
            y = np.interp(np.arange(int(len(x) * 16000 / SR)) * SR / 16000, np.arange(len(x)), S.filtra(x, SR, ('basso', 7600, 0.7)))
            v = o.senti(o.in_fila([y], r['fila']) if r['fila'] else y)
            voti.append((o.sicuro(v, r['sembra'])[1] - o.sicuro(v, RIDICOLI)[1], k, o.dice(v, 4)))
        voti.sort(reverse=True)
        scelte[nome] = voti[0][1]
        print(f'{nome:22s} presa {voti[0][1]:2d}: {voti[0][2]}   (mediana {sorted(voti)[6][0]:.2f})', flush=True)
    print({k: v for k, v in scelte.items() if v})


if __name__ == '__main__':
    main()
