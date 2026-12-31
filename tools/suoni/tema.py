"""«L'anello spezzato», il tema della soglia dei Regni (accesso, scelta e creazione del personaggio): la prima musica del gioco.

Il motto è «Tre regni, un giuramento, nessuna risposta», e il brano lo dice così:
  · **tre regni** — tre note che salgono (la, re, fa), tre frasi, tre colpi di tamburo lontano;
  · **un giuramento** — la sola volta in cui la melodia si ferma sulla nota di casa (il re più alto, battuta 15), tutti insieme;
  · **nessuna risposta** — la melodia finisce sul mi e lì resta: le risponde solo la sua eco sull'acqua, poi il silenzio.
La scala è la pentatonica minore di re (re fa sol la do). Il mi è la nota di passaggio: sulla cetra non c'è una corda che lo
dia, lo si trova soltanto piegandone un'altra. Nei bassi torna re-la-mi, tre quinte una sull'altra: un giro che non si chiude.

La partitura sta qui sotto in chiaro: (battuta, battito, nota, durata in battiti, forza 0-1[, modo]). `trascrivi()` la stampa.
Quattro battiti a battuta, da 54 a 63 al minuto (`RESPIRO`), 24 battute, circa 98 secondi; l'anello è chiuso sulla tela
circolare (vedi sintesi.py): riverbero e corde che ancora suonano alla fine rientrano dall'inizio."""
import numpy as np

import sintesi as S
from sintesi import SR, caso, dolce, hz, posa

TITOLO = "L'anello spezzato"
BATTUTE = 24
DURATA = 98.0
ATTESA = 0.15           # un filo di silenzio prima della prima nota: la giunta dell'anello cade lì, dove non suona quasi niente
# battiti al minuto di ogni battuta: rallenta alla fine di ogni frase, corre appena verso il giuramento
RESPIRO = [58, 58, 60, 60, 60, 57, 60, 61, 61, 58, 61, 62, 63, 61, 57, 59, 58, 55, 57, 54, 54, 55, 57, 57]

# ------------------------------------------------------------------ partitura
# modi della cetra: 'fa5~' = si pizzica con la corda premuta (o libera) su quella nota e si scivola sulla nota scritta;
# 'v' = vibrato della mano sinistra; 'lenta' = lo scivolo aspetta di più
CANTO = [
    # I. il primo regno: la domanda
    (3, 1, 'la4', 1, .58), (3, 2, 're5', 1, .66), (3, 3, 'mi5', 3, .76, 'fa5~ v'),
    (4, 3, 'do5', 1, .56), (4, 4, 'la4', .5, .50), (4, 4.5, 'sol4', .5, .48),
    (5, 1, 'la4', 1.5, .60, 'sol4~'), (5, 2.5, 'do5', .5, .52), (5, 3, 'la4', 4, .56, 'v'),
    # III. il terzo regno: la domanda riflessa nell'acqua (scende dove saliva, sale dove scendeva), poi si alza
    (11, 1, 're5', 1, .68), (11, 2, 'la4', 1, .62), (11, 3, 'sol4', 2, .70, 'fa4~ v'),
    (12, 3, 'la4', .5, .54), (12, 3.5, 'sol4', .5, .54), (12, 4, 'mi4', 1, .62, 're4~'),
    (13, 1, 'fa4', 1, .60), (13, 2, 'sol4', .5, .60), (13, 2.5, 'la4', .5, .63), (13, 3, 'do5', 1, .68), (13, 4, 're5', 1, .72),
    (14, 1, 'fa5', 1, .76), (14, 2, 'sol5', 1, .80),
    # il giuramento: un'ottava sotto il flauto
    (15, 1, 're5', 3, .84), (15, 4, 'do5', .5, .60), (15, 4.5, 're5', .5, .64),
    (16, 1, 'do5', 1.5, .66), (16, 2.5, 'la4', .5, .58), (16, 3, 'sol4', 2, .60),
    (17, 1, 'la4', 1.5, .60), (17, 2.5, 'sol4', .5, .52), (17, 3, 'mi4', 1, .58, 'fa4~'), (17, 4, 're4', .5, .46), (17, 4.5, 'mi4', 3, .52, 're4~'),
    # nessuna risposta: la domanda da sola, più lenta, con un vuoto in mezzo
    (19, 2, 'la4', 1, .48), (19, 3, 're5', 2, .54), (20, 1, 'mi5', 6, .62, 'fa5~ v lenta'),
]

BASSI = [
    (1, 1, 're2', 8, .60), (1, 2, 'la2', 7, .50), (1, 3, 'mi3', 6, .54, 're3~'),
    (3, 1, 're3', 3, .42), (3, 3, 'la3', 2, .34),
    (4, 1, 'la2', 4, .40), (4, 2, 'mi3', 3, .34, 're3~'),
    (5, 1, 'fa2', 4, .44), (5, 2, 'do3', 3, .36), (5, 3, 'fa3', 2, .32),
    (6, 1, 're2', 5, .46), (6, 2, 'la2', 4, .40), (6, 3, 'mi3', 3, .42, 're3~'),
    (7, 1, 're3', 4, .44), (7, 1.5, 'la3', 3, .34), (7, 2, 're4', 2, .38), (7, 2.5, 'fa4', 1.5, .34), (7, 3.5, 'la3', 1.5, .30), (7, 4, 're4', 1, .32),
    (8, 1, 'do3', 4, .42), (8, 1.5, 'sol3', 3, .34), (8, 2, 'do4', 2, .36), (8, 2.5, 'mi4', 1.5, .34, 're4~'), (8, 3.5, 'sol3', 1.5, .30), (8, 4, 'do4', 1, .32),
    (9, 1, 'fa2', 2, .46), (9, 1.5, 'do3', 1.5, .36), (9, 2, 'la3', 1, .36), (9, 2.5, 'do4', 1, .34), (9, 3, 'do3', 2, .40), (9, 3.5, 'sol3', 1.5, .32), (9, 4, 'mi4', 1, .32, 're4~'),
    (10, 1, 'la2', 6, .44), (10, 1.5, 'mi3', 5, .34, 're3~'), (10, 2, 'la3', 4, .34), (10, 2.5, 'do4', 4, .32), (10, 3, 'mi4', 3, .34, 're4~'),
    (11, 1, 'fa2', 4, .48), (11, 2, 'do3', 3, .38), (11, 3, 'fa3', 2, .36),
    (12, 1, 'do3', 4, .44), (12, 2, 'sol3', 3, .36), (12, 3, 'do4', 2, .34),
    (13, 1, 're2', 4, .50), (13, 2, 'la2', 3, .40), (13, 3, 're3', 2, .42), (13, 4, 'la3', 1, .36),
    (14, 1, 'sol2', 2, .52), (14, 1.5, 're3', 1.5, .40), (14, 2, 'sol3', 1, .42), (14, 3, 'la2', 2, .54), (14, 3.5, 'mi3', 1.5, .42, 're3~'),
    (15, 1, 're2', 4, .78), (15, 1.04, 'la2', 4, .60), (15, 1.08, 're3', 4, .60), (15, 1.12, 'la3', 3, .54), (15, 1.16, 're4', 3, .52), (15, 1.20, 'la4', 2, .46),
    (15, 3, 'la3', 2, .36), (15, 3.5, 're4', 1.5, .34),
    (16, 1, 'fa2', 2, .50), (16, 1.5, 'do3', 1.5, .38), (16, 2, 'la3', 1, .38), (16, 3, 'do3', 2, .46), (16, 3.5, 'sol3', 1.5, .36), (16, 4, 'mi4', 1, .36, 're4~'),
    (17, 1, 'fa2', 2, .46), (17, 1.5, 'do3', 1.5, .36), (17, 2, 'la3', 1, .36), (17, 3, 'la2', 6, .44), (17, 3.5, 'mi3', 5, .34, 're3~'), (17, 4, 'la3', 4, .32),
    (18, 1.5, 'do4', 3, .28), (18, 2, 'la4', 3, .30),
    (19, 1, 're2', 6, .42),
    (20, 3, 'la2', 7, .36), (20, 4, 'mi3', 6, .36, 're3~'),
]

# le frasi del flauto, un fiato l'una: (battuta, battito, nota, durata, forza[, opzioni])
FLAUTO = [
    # II. il secondo regno: la stessa domanda, che poi sale e resta aperta sul quinto grado
    [(7, 1, 'la4', 1, .60), (7, 2, 're5', 1, .66), (7, 3, 'fa5', .5, .72), (7, 3.5, 'mi5', 2.5, .70, {'porta': .09})],
    [(8, 2.5, 'mi5', .5, .60), (8, 3, 'sol5', 1, .68), (8, 4, 'la5', 2.5, .78), (9, 2.5, 'do6', .5, .78), (9, 3, 'la5', .5, .72), (9, 3.5, 'sol5', .5, .68),
     (9, 4, 'mi5', 1, .66), (10, 1, 'sol5', .5, .64), (10, 1.5, 'la5', 2.7, .68, {'porta': .08})],
    # III. note lunghe sopra la cetra
    [(11, 3, 'la5', 2, .46), (12, 1, 'sol5', 2, .50), (12, 3, 'mi5', 1.8, .50, {'porta': .09})],
    [(13, 1, 'fa5', 2, .56), (13, 3, 'la5', 2, .64), (14, 1, 'do6', 2.4, .74)],
    # il giuramento
    [(14, 4.70, 'la5', .15, .62), (14, 4.85, 'do6', .15, .72), (15, 1, 're6', 3, .92, {'lingua': 1}), (15, 4, 'do6', .5, .78), (15, 4.5, 're6', .5, .82),
     (16, 1, 'do6', 1.5, .80), (16, 2.5, 'la5', .5, .72), (16, 3, 'sol5', 1.8, .70)],
    [(17, 1, 'la5', 1.5, .68), (17, 2.5, 'sol5', .5, .60), (17, 3, 'mi5', 1, .62, {'porta': .08}), (17, 4, 're5', .5, .52), (17, 4.5, 'mi5', 3, .56, {'porta': .09})],
    # nessuna risposta: l'eco, dall'altra parte del lago
    [(21, 3, 'fa5', .5, .34), (21, 3.5, 'mi5', 2.7, .32, {'porta': .11})],
]

# (battuta, battito, nota, forza, materia)
RINTOCCHI = [(2, 1, 'la5', .50, 'giada'), (6, 4, 're6', .36, 'vetro'), (10, 4, 'mi6', .34, 'vetro'), (15, 1, 're6', .46, 'vetro'), (15, 1.06, 'la6', .30, 'giada'),
             (18, 4, 'la5', .26, 'giada'), (23, 1, 'mi6', .40, 'vetro')]

TAMBURO = [(3, 1, .55), (7, 1, .55), (11, 1, .62), (14, 3, .22), (14, 3.5, .28), (14, 4, .36), (14, 4.33, .42), (14, 4.67, .50), (15, 1, 1.0), (15, 3, .36)]

# le corate: tutte le corde in fila, su (accelera) e giù (rallenta). (battuta, battito, durata, corde, forza da, forza a)
CORDE_LIBERE = ['re4', 'fa4', 'sol4', 'la4', 'do5', 're5', 'fa5', 'sol5', 'la5', 'do6', 're6']
CORATE = [(14, 3, 1.9, CORDE_LIBERE, .28, .62), (18, 3, 1.7, ['re6', 'do6', 'la5', 'sol5', 'fa5', 're5', 'do5', 'la4', 'sol4', 'fa4', 're4', 'do4', 'la3'], .30, .16)]
# il tremolo fitto della mano destra sul re del giuramento: (battuta, battito, durata, nota, forza)
TREMOLO = [(15, 1.6, 2.3, 're5', .34)]


# ------------------------------------------------------------------ tempo
_passi = np.repeat([60.0 / b for b in RESPIRO], 4)
_liscio = np.convolve(np.concatenate([_passi[-2:], _passi, _passi[:2]]), np.array([1, 2, 3, 2, 1]) / 9.0, 'valid')
_BATTITI = np.concatenate([[0.0], np.cumsum(_liscio)]) * (DURATA / _liscio.sum())


def istante(battuta, battito=1.0):
    """Secondi dall'inizio, col respiro del brano."""
    return float(np.interp((battuta - 1) * 4 + battito - 1, np.arange(len(_BATTITI)), _BATTITI))


def _fino(battuta, battito, durata):
    return istante(battuta, battito + durata) - istante(battuta, battito)


# ------------------------------------------------------------------ cetra
def _curva(modo, nota, battito_s):
    """La mano sinistra: scivolo dalla nota `xx~` a quella scritta e vibrato. None se la corda resta libera."""
    pezzi = modo.split()
    da = next((p[:-1] for p in pezzi if p.endswith('~')), None)
    if da is None and 'v' not in pezzi:
        return None
    salto = 1200.0 * np.log2(hz(da) / hz(nota)) if da else 0.0
    if salto > 0:                                   # corda già premuta che si rilascia: scende
        tieni, passa = (1.05 if 'lenta' in pezzi else 0.60) * battito_s, (0.42 if 'lenta' in pezzi else 0.26)
    else:                                           # si preme dopo il pizzico: sale
        tieni, passa = 0.05, 0.15
    dopo = (tieni + passa) if da else 0.25

    def c(t):
        y = salto * (1.0 - dolce((t - tieni) / passa)) if da else np.zeros(len(t))
        if 'v' in pezzi:
            u = t - dopo
            y = y + 13.0 * np.sin(2 * np.pi * 5.1 * np.maximum(u, 0) * (1 - 0.02 * np.maximum(u, 0))) * dolce(u / 0.45) * np.exp(-np.maximum(u - 0.5, 0) / 1.5)
        return y
    return c


def pizzica(nota, durata, forza, rng, modo='', battito_s=1.0, canto=False):
    """Una nota della cetra (mono), smorzata dopo `durata` secondi."""
    f = hz(nota)
    smorza = 0.45 if canto else 0.30
    lunga = durata + smorza * 2.5
    y = S.corda(f, lunga, forza, rng, t60=11.5 * (73.4 / f) ** 0.5, t60_alto=1.6 if canto else 0.9, pizzico=0.085 if canto else 0.13,
                unghia=0.15 if canto else 0.07, curva=_curva(modo, nota, battito_s))
    if canto:                                       # le corde corte cantano di meno: la mano le aiuta
        y *= (f / 440.0) ** 0.38
    t = np.arange(len(y)) / SR
    return y * np.exp(-np.maximum(t - durata, 0) / (smorza / 2.2)) * np.minimum(1.0, (lunga - t) / 0.03)


def lato(nota):
    """Le corde gravi a sinistra, le acute a destra."""
    return float(np.clip(np.log2(hz(nota) / hz('la4')) * 0.22, -0.42, 0.34))


def _cetra(n):
    canto, bassi = np.zeros((2, n)), np.zeros((2, n))
    rng = caso('tema cetra')
    for parte, tela, in ((CANTO, canto), (BASSI, bassi)):
        for voce in parte:
            b, q, nota, dur, forza = voce[:5]
            modo = voce[5] if len(voce) > 5 else ''
            suona = _fino(b, q, dur) + (1.1 if parte is CANTO else 0.0)            # le corde del canto si lasciano suonare
            y = pizzica(nota, suona, forza * rng.uniform(0.95, 1.05), rng, modo, 60.0 / RESPIRO[b - 1], parte is CANTO)
            posa(tela, y, istante(b, q) + rng.normal(0, 0.007), SR, lato(nota))
    for b, q, dur, corde, da, a in CORATE:
        t0, lunga, su = istante(b, q), _fino(b, q, dur), hz(corde[-1]) > hz(corde[0])
        for i, nota in enumerate(corde):
            u = i / len(corde)
            quando = t0 + lunga * (u ** 0.72 if su else u ** 1.12) + rng.normal(0, 0.006)
            y = pizzica(nota, 1.5 if su else 1.9, da + (a - da) * u ** 1.3, rng, canto=True)
            posa(canto, y, quando, SR, lato(nota) * 1.5)
    for b, q, dur, nota, forza in TREMOLO:
        t, fine = istante(b, q), istante(b, q + dur)
        t0 = t
        while t < fine:
            u = (t - t0) / (fine - t0)
            f = forza * (0.55 + 0.45 * np.sin(np.pi * u ** 0.7)) * rng.uniform(0.82, 1.1)
            y = pizzica(nota, 0.10, f, rng, canto=True)
            posa(canto, y, t, SR, lato(nota))
            t += rng.uniform(0.104, 0.124)
    return canto, bassi


# ------------------------------------------------------------------ bordone
def _bordone(n):
    """Un filo di voci basse, quasi un respiro: re2, la2, re3 e un'ombra di la3. Ogni parziale fa un numero intero di giri
    nell'anello, e così anche il suo salire e scendere: si scrive direttamente nello spettro."""
    rng = caso('tema bordone')
    k = n // 2 + 1
    spettro = np.zeros((2, k), dtype=complex)
    passo = SR / n
    for nota, peso in (('re2', .70), ('la2', .72), ('re3', .62), ('la3', .26)):
        for p in range(1, 13):
            f = hz(nota) * p
            a = peso * p ** -1.15 / (1.0 + (f / 600.0) ** 2.2)
            for cent, q in ((-3.2, .8), (0.0, 1.0), (3.4, .8)):
                i = int(round(f * 2 ** (cent / 1200.0) / passo))
                for c in range(2):
                    fase = rng.uniform(0, 2 * np.pi)
                    spettro[c, i] += a * q * np.exp(1j * fase)
                    for m in (2, 3, 5, 7):                                         # sale e scende piano (da 14 a 49 secondi)
                        v, g = rng.uniform(0.10, 0.24), rng.uniform(0, 2 * np.pi)
                        spettro[c, i + m] += a * q * v * np.exp(1j * (fase + g))
                        spettro[c, i - m] += a * q * v * np.exp(1j * (fase - g))
    return np.fft.irfft(spettro, n) * n / 2


# ------------------------------------------------------------------ esecuzione
def suona():
    """Le parti già disposte da sinistra a destra, asciutte: {nome: 2×n}."""
    n = int(DURATA * SR)
    parti = {}
    parti['canto'], parti['bassi'] = _cetra(n)
    rng = caso('tema flauto')
    parti['flauto'], parti['eco'] = np.zeros((2, n)), np.zeros((2, n))
    for j, frase in enumerate(FLAUTO):
        t0 = istante(*frase[0][:2])
        note = [(istante(v[0], v[1]) - t0, istante(v[0], v[1] + v[3]) - t0, hz(v[2]), v[4], v[5] if len(v) > 5 else {}) for v in frase]
        y, prima = S.flauto(note, rng, vibrato=14.0 if j < 6 else 9.0, soffio=1.0 if j < 6 else 1.5, respiro=0.013 if j < 6 else 0.0)
        posa(parti['eco' if j == 6 else 'flauto'], y, t0 - prima, SR, 0.16)
    parti['giada'] = np.zeros((2, n))
    rng = caso('tema giada')
    for i, (b, q, nota, forza, materia) in enumerate(RINTOCCHI):
        y = S.rintocco(hz(nota), 6.0, rng, modi=S.VETRO if materia == 'vetro' else S.GIADA, t60=5.2 if materia == 'vetro' else 3.6, duro=0.45)
        posa(parti['giada'], y * forza, istante(b, q), SR, [-0.55, 0.5, -0.4, 0.35, -0.2, 0.45, -0.3][i])
    parti['tamburo'] = np.zeros((2, n))
    rng = caso('tema tamburo')
    for b, q, forza in TAMBURO:
        posa(parti['tamburo'], S.tamburo(54.0 * rng.uniform(0.99, 1.01), 3.0, rng) * forza ** 1.3, istante(b, q) + rng.normal(0, 0.006), SR, 0.0)
    parti['bordone'] = _bordone(n)
    return parti


# quanto sta forte ogni parte (LUFS della parte asciutta) e quanto va nel riverbero (dB rispetto alla parte)
LIVELLI = {'canto': (-20.0, -9.0), 'bassi': (-25.0, -12.0), 'flauto': (-20.5, -5.5), 'eco': (-35.0, 5.0), 'giada': (-31.0, 1.0), 'tamburo': (-31.0, 2.0),
           'bordone': (-41.0, -8.0)}


def mescola(parti, solo=None):
    """Cassa di legno, corde che rispondono, distanza, riverbero: dal suono asciutto al brano finito (2×n), a giro chiuso."""
    n = parti['canto'].shape[1]
    cassa = S.cassa(SR, caso('tema cassa'))
    secco, spazio = np.zeros((2, n)), np.zeros((2, n))
    for nome, y in parti.items():
        if solo and nome not in solo:
            continue
        if nome in ('canto', 'bassi'):
            y = S.convolvi(y, cassa, giro=True)
            y = y + 0.13 * S.simpatia(y, SR, ['re3', 'la3', 're4', 'fa4', 'sol4', 'la4', 'do5', 're5', 'fa5', 'sol5', 'la5', 'do6', 're6'])
            y = S.filtra(y, SR, ('ripiano_alto', 2600, .7, 4.5), ('alto', 170 if nome == 'canto' else 58, .7), giro=True)
        elif nome == 'eco':                         # dall'altra riva: niente bassi, pochi acuti
            y = S.filtra(y, SR, ('basso', 2400, .6), ('alto', 420, .6), giro=True)
        elif nome == 'tamburo':
            y = S.filtra(y, SR, ('basso', 520, .6), giro=True)
        livello, manda = LIVELLI[nome]
        y = y * S.db(livello - S.lufs(y, SR))
        secco += y
        spazio += y * S.db(manda)
    spazio = S.ondeggia(spazio, SR, caso('tema onde'))
    coda = S.convolvi(spazio, S.riverbero(SR, caso('tema lago'), t60=((125, 3.4), (500, 3.6), (2000, 2.9), (8000, 1.2)), durata=6.0,
                                          anticipo=0.032, cresce=0.045, taglio=210.0), giro=True)
    y = secco + coda
    y = S.filtra(y, SR, ('alto', 34, .7), ('campana', 260, .8, -1.5), ('ripiano_alto', 5200, .7, 2.0), giro=True)
    return y


def genera():
    y = S.a_livello(S.accompagna(mescola(suona()), SR), SR, -20.0, -3.4, giro=True)
    return np.roll(y, int(ATTESA * SR), axis=1), SR


# ------------------------------------------------------------------ trascrizione
def _durata(d):
    nomi = {.5: 'croma', 1: 'semiminima', 1.5: 'semiminima col punto', 2: 'minima', 3: 'minima col punto', 4: 'semibreve'}
    return nomi.get(d, f'{d:g} battiti')


def trascrivi():
    """La partitura in chiaro, battuta per battuta."""
    voci = []
    for parte, nome in ((CANTO, 'cetra'), (BASSI, 'cetra, bassi')):
        for v in parte:
            modo = v[5].split() if len(v) > 5 else []
            come = [('premuta a ' if hz(m[:-1]) > hz(v[2]) else 'da ') + m[:-1] + (', si rilascia' if hz(m[:-1]) > hz(v[2]) else ' scivolando su') for m in modo if m.endswith('~')]
            come += ['vibrato'] if 'v' in modo else []
            voci.append((v[0], v[1], nome, v[2], v[3], v[4], ', '.join(come)))
    for i, frase in enumerate(FLAUTO):
        for v in frase:
            voci.append((v[0], v[1], 'flauto' if i < 6 else "flauto (l'eco)", v[2], v[3], v[4], ''))
    for b, q, nota, forza, materia in RINTOCCHI:
        voci.append((b, q, materia, nota, 0, forza, 'lascia suonare'))
    for b, q, forza in TAMBURO:
        voci.append((b, q, 'tamburo', '—', 0, forza, 'lontano'))
    for b, q, dur, corde, _, a in CORATE:
        voci.append((b, q, 'cetra', f'{corde[0]}→{corde[-1]}', dur, a, f'corata di {len(corde)} corde'))
    for b, q, dur, nota, forza in TREMOLO:
        voci.append((b, q, 'cetra', nota, dur, forza, 'tremolo fitto'))
    ordine = ['flauto', "flauto (l'eco)", 'cetra', 'cetra, bassi', 'giada', 'vetro', 'tamburo']
    righe = []
    for b in range(1, BATTUTE + 1):
        righe.append(f'battuta {b:2d}  ({istante(b):5.1f} s, {RESPIRO[b - 1]} al minuto)')
        for nome in ordine:
            sue = sorted(v for v in voci if v[0] == b and v[2] == nome)
            if sue:
                righe.append(f'    {nome:15s} ' + '  '.join(f'[{v[1]:g}] {v[3]}' + (f' {_durata(v[4])}' if v[4] else '') + (f' ({v[6]})' if v[6] else '') for v in sue))
    return '\n'.join(righe)


if __name__ == '__main__':
    print(trascrivi())
