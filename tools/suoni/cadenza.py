"""Gli strumenti della Cadenza (note/cadenza.md): ogni classe suona con l'arma la frase dei suoi colpi. Calcolati da sintesi.py; solo il liuto ha sotto
la voce vera di uno strumento della raccolta libera MuseScore General (MIT, vedi orchestra.py): da solo, calcolato, pareva un clacson.

  Lama     cetra     la stessa cetra della musica d'accesso, con un filo di ferro sull'attacco
  Ombra    liuto     tre corde corte su una pelle tesa: secco, che morde e tace subito
  Monaco   legni     canne di bambù battute sopra una ciotola di pietra
  Mistico  campane   coppe di vetro e lastre di giada

Le note sono quelle del motivo dei Regni (`la re fa~mi`, re minore pentatonico col mi di passaggio), così stanno sopra a qualunque musica del gioco; il
finale si preme sul mi e quando il colpo arriva suona la `chiusa`, un re vuoto (senza terza: né triste né allegro) su cinque corde.
Ogni strumento ha anche la corda `rotta`: quella di chi preme troppo presto. Di comune: la pelle e i sonagli che entrano sotto a chi è dentro,
il contrattempo, la botta.

    python3 tools/suoni/genera.py cadenza          tutti, in godot/suoni/lotta (cad_…)
    python3 tools/suoni/cadenza.py prova.wav       una lotta finta, per sentire (o misurare) come stanno insieme

Chi li suona, e quando: `nota`, `chiusa`, `barcolla` e `contrattempo` in godot/script/suoni_lotta.gd."""
import numpy as np

import sintesi as S
from materia import PERCUSSIONI, allarga, aria, botta, finisci, legge, mono, percosso, piastra, riverbera, rumore, satura, somma, taglia, tempo, tonfo, urto, vetri
from orchestra import altezza
from sintesi import SR, dolce, hz
from tema import pizzica

NOTE = ['la3', 'do4', 're4', 'mi4', 'fa4', 'sol4', 'la4', 'do5', 're5', 'fa5', 'mi5', 'sol5', 'la5', 'do6', 're6', 'fa6']
RICETTE = {}
PERCUSSIONI.setdefault('liuto', (0, 106))


# ------------------------------------------------------------------ gli strumenti: una nota
def cetra(nota, rng, forza=0.95):
    f = hz(nota)
    y = pizzica(nota, 1.05, forza, rng, canto=True)
    filo = S.rintocco(f * 2.0, 0.7, rng, SR, S.GIADA, 0.45, 0.8, 0.002, 0.35)
    return somma(1.75, (y, 0, 0), (filo, 0, -19), (tonfo(190, 95, 0.035, durata=0.2), 0, -13))


def liuto(nota, rng, forza=1.0):
    vero = percosso('liuto', altezza(nota), 115, 1.5)
    y = S.corda(hz(nota), 1.05, forza, rng, t60=1.6, t60_alto=0.40, pizzico=0.09, unghia=0.25, tesa=10)
    return somma(1.25, (vero, 0, 0), (y, 0, -6), (S.tamburo(150, 0.25, rng, SR, 0.12, 0.6), 0, -13))


def legni(nota, rng, forza=0.95):
    f = hz(nota)
    ciotola = S.rintocco(f * 0.5, 1.9, rng, SR, S.GIADA, 1.7, 0.25, 0.0016, 0.0) * dolce(tempo(1.9) / 0.012)
    return somma(1.9, (S.tubo(f, forza, rng), 0, 0), (S.tubo(f * 2.0, forza, rng), 0.004, -14), (ciotola, 0, -7), (S.legno(f * 1.5, rng, t60=0.05, duro=0.6), 0, -13))


def campane(nota, rng, forza=0.6):
    f = hz(nota) * 2.0
    return somma(2.1, (S.rintocco(f, 2.0, rng, SR, S.VETRO, 1.9 * (587.0 / f) ** 0.3, forza, 0.0012, 0.10), 0, 0),
                 (S.rintocco(f * 0.5, 1.6, rng, SR, S.GIADA, 1.3, 0.4, 0.0016, 0.05), 0.002, -7))


STRUMENTI = {'cetra': cetra, 'liuto': liuto, 'legni': legni, 'campane': campane}
FORZA = {'cetra': -17.5, 'liuto': -18.0, 'legni': -17.5, 'campane': -19.5}          # le campane bucano di più: più piano
SEMBRA = {'cetra': ('Plucked', 'Guitar', 'Zither', 'Harp', 'Banjo', 'Sitar', 'Musical', 'Music'), 'liuto': ('Plucked', 'Guitar', 'Zither', 'Banjo', 'Mandolin', 'Sitar', 'Ukulele', 'Musical', 'Music'),
          'legni': ('Marimba', 'Wood', 'Mallet', 'Percussion', 'Musical', 'Music', 'Tubular'), 'campane': ('Glockenspiel', 'Chime', 'Bell', 'Vibraphone', 'Mallet', 'Musical', 'Music', 'Singing bowl', 'Wind chime', 'Tuning fork', 'Ding')}


# ------------------------------------------------------------------ la corda che si rompe
def _scivola(y, semitoni, in_quanto):
    """La nota che cade: si rilegge sempre più piano."""
    t = tempo(len(y) / SR)
    return legge(y, 2.0 ** (-semitoni / 12.0 * dolce(t / in_quanto)))


def rotta_cetra(rng):
    y = S.corda(hz('mi4') * 0.97, 0.7, 1.0, rng, t60=0.42, t60_alto=0.10, pizzico=0.10, unghia=0.5, tesa=60)
    y2 = S.corda(hz('fa4') * 0.985, 0.6, 1.0, rng, t60=0.30, t60_alto=0.08, pizzico=0.3, unghia=0.4, tesa=80)
    return somma(0.62, (_scivola(y, 5, 0.25), 0, 0), (_scivola(y2, 7, 0.2), 0.012, -4), (botta(rng, 900, 6500, 0.018, 0.10), 0, -8), (tonfo(170, 70, 0.06, durata=0.35), 0, -5))


def rotta_liuto(rng):
    y = S.corda(hz('mi4') * 1.03, 0.5, 1.0, rng, t60=0.22, t60_alto=0.06, pizzico=0.05, unghia=0.7, tesa=90)
    return somma(0.48, (_scivola(y, 8, 0.16), 0, 0), (satura(_scivola(S.corda(hz('do4') * 0.98, 0.4, 1.0, rng, t60=0.2, t60_alto=0.06, unghia=0.5), 6, 0.2), 3.0), 0.01, -6), (S.tamburo(150, 0.3, rng, SR, 0.14, 0.9), 0, -3), (botta(rng, 1500, 8000, 0.012, 0.08), 0, -9))


def rotta_legni(rng):
    a, b = S.tubo(hz('mi4') * 0.95, 1.0, rng), S.tubo(hz('fa4') * 0.99, 1.0, rng)
    crepa = somma(0.16, *[(S.legno(rng.uniform(700, 2300), rng, t60=0.03, duro=0.8), rng.uniform(0, 0.09), rng.uniform(-9, 0)) for _ in range(9)])
    return somma(0.55, (taglia(a, 0, 0.30, 0.001, 0.2), 0, 0), (taglia(b, 0, 0.26, 0.001, 0.18), 0.008, -2), (crepa, 0.0, -3), (tonfo(150, 66, 0.06, durata=0.35), 0, -5))


def rotta_campane(rng):
    a = S.rintocco(hz('mi5') * 1.03, 0.6, rng, SR, S.VETRO, 0.35, 0.7, 0.012, 0.3)
    b = S.rintocco(hz('fa5') * 0.99, 0.5, rng, SR, S.VETRO, 0.30, 0.7, 0.014, 0.3)
    return somma(0.75, (a, 0, 0), (b, 0.006, -1), (vetri(rng, 0.6, 16, 2400, 8500, 2.2, 0.06), 0.01, -9), (tonfo(160, 70, 0.05, durata=0.3), 0, -5))


ROTTE = {'cetra': rotta_cetra, 'liuto': rotta_liuto, 'legni': rotta_legni, 'campane': rotta_campane}


# ------------------------------------------------------------------ la chiusa: il motivo arriva sul re
def chiusa(strumento, rng):
    f = STRUMENTI[strumento]
    corde = ['re3', 'la3', 're4', 'la4', 're5']
    strati = [(f(n, rng, 1.0 if strumento != 'campane' else 0.7), 0.020 * i, (-3, -4, 0, -2.5, -4)[i]) for i, n in enumerate(corde)]
    strati += [(S.tamburo(66, 1.9, rng, SR, 1.25, 0.45), 0, 0), (S.rintocco(hz('re3'), 3.0, rng, SR, S.GIADA, 3.2, 0.35, 0.0022, 0.0), 0.02, -9),
               (S.rintocco(hz('re6'), 1.6, rng, SR, S.VETRO, 1.6, 0.5, 0.002, 0.0), 0.09, -19), (S.rintocco(hz('la6'), 1.4, rng, SR, S.VETRO, 1.3, 0.5, 0.002, 0.0), 0.14, -22)]
    return allarga(somma(3.0, *strati), 'aperto', -15, 3.4)


# ------------------------------------------------------------------ quello che è di tutti
def pelle(rng):
    """Il tamburo sotto a chi è dentro: basso, morbido, non deve coprire il colpo."""
    return somma(0.7, (S.tamburo(82, 0.7, rng, SR, 0.55, 0.5), 0, 0), (botta(rng, 160, 900, 0.018, 0.1), 0, -10))


def sonagli(rng):
    """Un cenno di sonagli, in levare."""
    return somma(0.42, *[(S.rintocco(rng.uniform(3600, 6400), 0.32, rng, SR, S.GIADA, rng.uniform(0.10, 0.24), 0.7, 0.004, 0.05), q, g) for q, g in ((0, 0), (0.011, -2), (0.019, -3), (0.034, -5), (0.052, -8), (0.070, -9))],
                 (botta(rng, 5200, 11000, 0.022, 0.14), 0, -9))


def contrattempo(rng):
    """Due ferri che si toccano nell'istante giusto, e l'aria che torna indietro."""
    d = 2.4
    risucchio = rumore(0.10, rng, 1200, 9000, 0.8) * (tempo(0.10) / 0.10) ** 2.5
    return allarga(somma(d, (risucchio, 0, -9), (S.ferro(hz('re6'), 1.0, rng, SR, 1.3), 0.10, 0), (S.ferro(hz('la5'), 1.0, rng, SR, 1.1), 0.104, -4), (piastra(rng, 1250, 1.2, 0.9, 19, 0.6, 0.85), 0.10, -3), (S.rintocco(hz('re6'), 2.0, rng, SR, S.GIADA, 2.2, 0.8, 0.002, 0.2), 0.10, -8),
                         (urto(rng, 340, 110, 0.05, 0.04, 900, 6500), 0.10, -2), (aria(rng, 0.6, 0.12, 900, 0.9, 1.4), 0.12, -8), (S.tamburo(60, 1.4, rng, SR, 1.0, 0.4), 0.10, -9)), 'aperto', -14, 3.0)


def varco(rng):
    """Preso nel varco: la lama che passa da parte a parte. Un filo di ferro che canta alto e breve, un colpo d'aria, un tonfo sotto."""
    return somma(0.85, (aria(rng, 0.16, 0.035, 2600, 1.1, 0.7), 0, -7), (S.ferro(hz('la6'), 0.8, rng, SR, 0.42), 0.022, -2), (S.ferro(hz('re6'), 0.7, rng, SR, 0.36), 0.026, -5),
                 (S.rintocco(hz('re6') * 2.0, 0.6, rng, SR, S.GIADA, 0.45, 0.7, 0.0016, 0.15), 0.024, -12), (tonfo(190, 70, 0.05, durata=0.28), 0.018, -6))


def botta_presa(rng):
    """La Cadenza spezzata da un colpo grosso: un tonfo sordo e una corda bassa che si allenta."""
    y = S.corda(hz('re3'), 1.1, 1.0, rng, t60=1.1, t60_alto=0.15, pizzico=0.3, unghia=0.2, tesa=40)
    return somma(1.0, (urto(rng, 260, 70, 0.10, 0.07, 400, 3000), 0, 0), (tonfo(120, 38, 0.16, 0.05, 2.2, 0.8), 0, 0), (_scivola(y, 9, 0.7), 0.01, -7))


def _metti(nome, fa, forza, q=5, sembra=None, esce=0.05, corto=True):
    def dentro():
        x = fa(S.caso('cadenza ' + nome))
        if corto:
            x = riverbera(mono(x), 'corto', -17)
        return finisci(x, forza, -1.5, 45.0, esce), SR
    RICETTE['cad_' + nome] = {'fa': dentro, 'q': q, 'cartella': 'lotta', 'sembra': sembra}


for _s, _f in STRUMENTI.items():
    for _n in NOTE:
        _metti(f'{_s}_{_n}', lambda rng, f=_f, n=_n: f(n, rng), FORZA[_s], 4, SEMBRA[_s], 0.25)
    _metti(f'{_s}_rotta', ROTTE[_s], -17.0, 4, None, 0.10)
    _metti(f'{_s}_chiusa', lambda rng, s=_s: chiusa(s, rng), -13.5, 5, SEMBRA[_s] + ('Gong', 'Drum', 'Timpani', 'Thunk'), 0.8, False)
_metti('pelle', pelle, -19.0, 4, ('Drum', 'Bass drum', 'Thump', 'Timpani', 'Tabla'), 0.1)
_metti('sonagli', sonagli, -26.0, 4, ('Jingle', 'Tambourine', 'Bell', 'Chime', 'Clang', 'Coin'), 0.08)
_metti('contrattempo', contrattempo, -13.0, 5, ('Clang', 'Bell', 'Gong', 'Chime', 'Hammer', 'Ding', 'Church bell', 'Tubular'), 0.8, False)
_metti('varco', varco, -18.0, 4, ('Clang', 'Ding', 'Bell', 'Knife', 'Cutlery', 'Chime', 'Coin', 'Swish', 'Tubular', 'Whip', 'Sword'), 0.15)
_metti('botta', botta_presa, -14.5, 4, ('Thump', 'Thunk', 'Boom', 'Bass', 'Drum', 'Bang'), 0.2)


# ------------------------------------------------------------------ una lotta finta
SALITE = [['la3', 're4', 'fa4', 'sol4'], ['la3', 'do4', 're4', 'fa4'], ['re4', 'fa4', 'sol4', 'la4'], ['la3', 're4', 'sol4', 'fa4']]


def lotta_finta(strumento, frasi=((3, 1), (3, 1), (4, 1), (2, 0), (3, 1)), passo0=0.86, sola=False):
    """Frasi di `n` colpi base e il finale; con 0 la frase si rompe. Il passo si stringe a mano a mano, come nel gioco."""
    y = np.zeros((2, int(26 * SR)))
    t, forza = 0.4, 0

    def metti(nome, quando, g):
        x = np.atleast_2d(RICETTE['cad_' + nome]['fa']()[0])
        x = np.repeat(x, 2, axis=0) if x.shape[0] == 1 else x
        S.posa(y, x, quando, SR, 0.0, S.db(g))
    for k, (n, bene) in enumerate(frasi):
        for i in range(n):
            passo = passo0 * (1 - 0.02 * forza)
            metti(f'{strumento}_{SALITE[k % 4][min(i, 3)]}', t, -2)
            if forza >= 3 and not sola:
                metti('pelle', t, -9)
            if forza >= 5 and not sola:
                metti('sonagli', t + passo / 2, -15)
            forza = min(5, forza + 1)
            t += passo
        if bene:
            metti(f'{strumento}_mi4', t, -2)
            metti(f'{strumento}_chiusa', t + 0.42 + passo0 * 0.3, -2)
            t += passo0 * (1 - 0.02 * forza) + 0.42
        else:
            metti(f'{strumento}_rotta', t - 0.25, -2)
            forza = 0
            t += 1.35
    return y[:, :int((t + 2.5) * SR)]


if __name__ == '__main__':
    import sys
    import wave
    fuori = sys.argv[1] if len(sys.argv) > 1 else 'cadenza.wav'
    pezzi = [lotta_finta(s) for s in (sys.argv[2:] or list(STRUMENTI))]
    y = np.concatenate(pezzi, axis=1)
    y = y / max(1.0, np.abs(y).max())
    with wave.open(fuori, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((y.T * 32000).astype('<i2').tobytes())
    print(fuori, f'{y.shape[1] / SR:.1f} s')
