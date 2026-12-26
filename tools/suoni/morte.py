"""I suoni del Mietitore e del Negromante: la falce, la catena, le ossa, i teschi che urlano, le campane. Tutti calcolati (nessuna registrazione), con gli
attrezzi di materia.py e sintesi.py. Funzionano anche su Windows, dove non c'è ffmpeg: li scrive Blender, che ha un codificatore Ogg suo.

    "…/Blender 5.3/blender.exe" -b --factory-startup --python tools/suoni/morte.py            tutti, in godot/suoni/lotta/
    … --python tools/suoni/morte.py -- falce ossa                                              solo quelli che cominciano così

Chi li suona, e quando: godot/script/suoni_lotta.gd. Nessuno li ha ancora ascoltati: i volumi vengono dai numeri (LUFS), come per lotta.py."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import sintesi as S
from materia import (allarga, aria, botta, curva, ferro, finisci, ghiaia, gola, gong, macerie, piastra, rintocchi, riverbera, rumore, satura, somma, spegne, taglia, tempo, tonfo, urto)
from materia import fiamma as vampa
from sintesi import SR

DOVE = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'suoni', 'lotta')
RICETTE = {}


def ricetta(versioni=1, forza=-17.0, picco=-1.5, esce=0.03, alto=38.0):
    def dentro(f):
        for v in range(versioni):
            nome = f.__name__ + (f'_{v + 1}' if versioni > 1 else '')
            RICETTE[nome] = lambda v=v, nome=nome: finisci(f(v, S.caso('morte ' + nome)), forza, picco, alto, esce)
        return f
    return dentro


def _ossicini(rng, durata, quanti, da=700.0, a=2300.0, stringe=1.6, sordi=0.4):
    """Ossa che battono fra loro: legni secchi e vuoti, prima fitti e poi radi."""
    y = np.zeros(int(durata * SR))
    for _ in range(quanti):
        q = durata * rng.uniform(0, 1) ** stringe * 0.92
        x = S.legno(rng.uniform(da, a) * (0.5 if rng.uniform() < sordi else 1.0), rng, SR, rng.uniform(0.025, 0.07), 0.6, 0.35)
        i = int(q * SR)
        k = min(len(x), len(y) - i)
        y[i:i + k] += x[:k] * rng.uniform(0.3, 1.0) * (1.0 - 0.6 * q / durata)
    return y


def _voci(rng, durata, note, forza, bocca=((520, 90, 1.0), (900, 110, 0.5), (2500, 240, 0.12))):
    """Un coro lontano a bocca quasi chiusa."""
    t = tempo(durata)
    y = np.zeros(len(t))
    for f0 in note:
        for _ in range(3):
            f = f0 * 2 ** ((rng.uniform(-14, 14) + 14 * np.sin(2 * np.pi * rng.uniform(3.6, 5.2) * t + rng.uniform(0, 6))) / 1200)
            fase = 2 * np.pi * np.cumsum(f) / SR
            for k in range(1, 14):
                y += np.sin(k * fase + rng.uniform(0, 6)) * sum(g / (1 + ((k * f0 - c) / b) ** 2) for c, b, g in bocca) / k ** 0.7
    return y * curva(durata, *forza)


def _scoppio(rng, durata=2.6, k=1.0):
    """Un grande botto: aria spinta, terra che ricade."""
    return somma(durata, (satura(tonfo(112 * k, 30 * k, 0.42, 0.07, 2.8, durata), 1.8), 0, 0), (botta(rng, 60, 900, 0.20, durata * 0.7), 0, -3), (botta(rng, 500, 5200, 0.05, 0.4), 0, -8),
                 (ghiaia(rng, durata * 0.8, 200, 1800, 20.0, 0.5), 0.05, -12))


# ------------------------------------------------------------------ Mietitore
@ricetta(4, -18.0)
def falce(v, rng):
    """Due metri di ferro che fendono l'aria: più grave e più lunga della spada, col ferro che canta appena."""
    p = 0.14
    return somma(0.52, (aria(rng, 0.52, p, (560, 640, 500, 600)[v], 0.75, 1.0, 0.35), 0, 0), (aria(rng, 0.46, p, (1500, 1700, 1400, 1850)[v], 0.45, 0.8), 0.01, -9), (ferro(rng, (610, 680, 560, 740)[v], 0.45, 0.28), p - 0.01, -24))


@ricetta(4, -15.5)
def falce_colpo(v, rng):
    """La punta entra e passa dall'altra parte: il tonfo, lo strappo bagnato, il ferro."""
    strappo = S.bande_mobili(len(tempo(0.20)), SR, rng, curva(0.20, (0, (2100, 1800, 2400, 2000)[v]), (0.20, 480)), 0.7, curva(0.20, (0, 1), (0.05, 0.75), (0.20, 0)))
    return somma(0.50, (urto(rng, (250, 230, 270, 240)[v], 92, 0.06, 0.05), 0, 0), (strappo, 0.012, -5), (ferro(rng, (820, 760, 900, 700)[v], 0.4, 0.16), 0.0, -17), (botta(rng, 180, 700, 0.07, 0.25), 0.03, -9))


@ricetta(2, -17.0)
def catena(v, rng):
    """La catena che corre: anelli che si tendono uno dopo l'altro, e il ferro che morde."""
    y = np.zeros(int(0.75 * SR))
    q = 0.0
    while q < 0.62:
        x = ferro(rng, rng.uniform(1500, 3100), 0.16, rng.uniform(0.03, 0.08))
        i = int(q * SR)
        k = min(len(x), len(y) - i)
        y[i:i + k] += x[:k] / max(np.abs(x).max(), 1e-9) * rng.uniform(0.35, 1.0) * (0.6 if 0.14 < q < 0.38 else 1.0)
        q += rng.uniform(0.010, 0.024)
    return somma(0.80, (y, 0, 0), (aria(rng, 0.25, 0.09, 900, 0.6), 0, -6), (urto(rng, 260, 95, 0.05, 0.04), 0.11, -2), (ferro(rng, (640, 580)[v], 0.6, 0.25), 0.11, -9))


@ricetta(1, -16.0, esce=0.3)
def aura_mietitore(v, rng):
    """Uno stormo che si alza tutto insieme, e sotto una campana lontana."""
    ali = np.zeros(int(1.5 * SR))
    for _ in range(46):
        i = int(rng.uniform(0, 1) ** 1.3 * 1.2 * SR)
        x = botta(rng, 220, 1500, 0.035, 0.12, 0.012)
        k = min(len(x), len(ali) - i)
        ali[i:i + k] += x[:k] * rng.uniform(0.3, 1.0)
    return riverbera(somma(1.9, (ali, 0, 0), (S.rintocco(98.0, 1.9, rng, t60=1.8, duro=0.3), 0.05, -5), (tonfo(92, 46, 0.14, 0.04, 2.0), 0.04, -4)), 'aperto', -14, 2.6)


@ricetta(1, -13.0, esce=0.5)
def risveglio_mietitore(v, rng):
    """Due rintocchi, e al terzo la luna si apre."""
    p = 0.78
    def tocco(f): return S.rintocco(f, 2.4, rng, t60=2.2, duro=0.45)
    y = somma(3.4, (tocco(73.4), 0, -6), (tocco(73.4), 0.39, -4), (tocco(55.0), p, 0), (_scoppio(rng, 2.4), p, -2), (gola(rng, 1.9, ((0, 62), (0.4, 96), (1.9, 48)), ((0, 0), (0.12, 1), (1.2, 0.6), (1.9, 0)), 'drago', (0.8, 1.1, 0.7), 0.7), p + 0.02, -5))
    return allarga(y, 'aperto', -13, 4.4)


@ricetta(1, -11.5, esce=0.8)
def suprema_mietitore(v, rng):
    """L'ultima falciata della figura alta come una torre: il ferro si pianta e la terra risponde."""
    y = somma(3.6, (_scoppio(rng, 3.0, 0.94), 0, 0), (piastra(rng, 92, 3.0, 1.9), 0, -7), (S.rintocco(49.0, 3.4, rng, t60=3.0, duro=0.4), 0, -4), (macerie(rng, 1.8, 60, 300, 2600), 0.12, -13), (aria(rng, 0.5, 0.10, 380, 0.8, 1.0, 0.5), 0, -6))
    return allarga(y, 'aperto', -12, 5.0)


# ------------------------------------------------------------------ Negromante
@ricetta(3, -19.0)
def osso_vola(v, rng):
    """Una scheggia d'osso che parte girando: aria e un ronzio secco."""
    gira = np.abs(np.sin(2 * np.pi * (17, 20, 15)[v] * tempo(0.30))) ** 3
    return somma(0.32, (aria(rng, 0.30, 0.045, (1250, 1450, 1100)[v], 0.6) * gira, 0, 0), (aria(rng, 0.26, 0.045, 2900, 0.5, 0.8), 0, -10), (S.legno((900, 1040, 820)[v], rng, SR, 0.05), 0.0, -7))


@ricetta(4, -16.5)
def ossa(v, rng):
    """Ossa che si spezzano: lo schiocco, le schegge."""
    schiocco = somma(0.10, (S.legno((620, 540, 700, 580)[v], rng, SR, 0.06, 0.9, 0.6), 0, 0), (S.legno((1450, 1300, 1600, 1250)[v], rng, SR, 0.03, 0.9, 0.6), 0.006, -4))
    return somma(0.62, (schiocco, 0, 0), (urto(rng, 280, 100, 0.04, 0.03), 0, -5), (_ossicini(rng, 0.52, 13), 0.03, -6))


@ricetta(2, -15.0)
def terra_ossa(v, rng):
    """Qualcosa di grande che esce da sotto: la terra che si alza, le radici, le ossa."""
    return somma(1.25, (satura(tonfo((96, 88)[v], 38, 0.20, 0.05, 2.2), 1.6), 0, 0), (ghiaia(rng, 1.0, 180, 1700, 24.0, 0.32), 0, -4), (macerie(rng, 0.9, 34, 400, 2600), 0.05, -9), (_ossicini(rng, 0.7, 16, 380, 1100), 0.04, -7))


@ricetta(2, -16.0)
def urlo_teschio(v, rng):
    """Un grido senza polmoni: parte alto, si strozza, e il fuoco gli sta dietro."""
    f = (640, 560)[v]
    grido = gola(rng, 0.72, ((0, f * 0.7), (0.10, f), (0.45, f * 0.82), (0.72, f * 0.4)), ((0, 0), (0.05, 1), (0.40, 0.85), (0.72, 0)), 'drago', (0.9, 1.35, 1.0), 0.75, 0.9, 0.2, 0.05)
    return riverbera(somma(1.0, (grido, 0, 0), (vampa(rng, 0.9, 0.10, 420, 1.2, 0.8, 0.5), 0, -7)), 'pietra', -13, 1.5)


@ricetta(1, -17.0, esce=0.3)
def sangue_cura(v, rng):
    """Un cuore che riparte, e sotto le voci di chi l'ha donato."""
    batte = somma(0.40, (tonfo(82, 44, 0.07, 0.03, 2.2), 0, 0), (tonfo(72, 40, 0.06, 0.03, 2.0), 0.17, -3))
    return riverbera(somma(1.7, (batte, 0.02, -3), (batte, 0.62, -7), (_voci(rng, 1.6, (196.0, 246.9, 293.7), ((0, 0), (0.3, 1), (0.9, 0.7), (1.6, 0))), 0, 0)), 'pietra', -11, 2.4)


@ricetta(1, -17.5, esce=0.2)
def gabbia(v, rng):
    """Otto costole che si chiudono una dopo l'altra."""
    y = np.zeros(int(0.9 * SR))
    for i in range(8):
        x = S.legno(330 + 38 * i, rng, SR, 0.13, 0.7, 0.5)
        k = int((0.04 + 0.030 * i) * SR)
        y[k:k + len(x)] += x[:len(y) - k]
    return riverbera(somma(1.0, (y, 0, 0), (tonfo(98, 46, 0.12, 0.04, 2.0), 0.24, -4), (_ossicini(rng, 0.5, 8, 500, 1500), 0.26, -12)), 'pietra', -14, 1.5)


@ricetta(1, -17.0, esce=0.4)
def aura_negromante(v, rng):
    """Le anime che si radunano: un coro a bocca chiusa e una campana piccola e stonata."""
    return riverbera(somma(2.2, (_voci(rng, 2.1, (110.0, 138.6, 164.8, 220.0), ((0, 0), (0.5, 1), (1.3, 0.7), (2.1, 0))), 0, 0), (rintocchi(rng, 1.9, (311.1, 293.7), t60=1.6, passo=0.32), 0.12, -7)), 'pietra', -9, 3.2)


@ricetta(1, -13.5, esce=0.6)
def risveglio_negromante(v, rng):
    """La campana dei morti: batte le ore in fretta, e all'ultima la terra si apre."""
    p = 0.85
    y = somma(3.6, *[(S.rintocco(130.8, 1.6, rng, t60=1.3, duro=0.5), 0.17 * k, -9 + 0.8 * k) for k in range(5)], (S.rintocco(65.4, 2.7, rng, t60=2.6, duro=0.4), p, 0), (_scoppio(rng, 2.2, 0.9), p, -4), (_ossicini(rng, 1.4, 44, 420, 1700), p + 0.03, -7),
              (_voci(rng, 2.6, (130.8, 155.6, 196.0), ((0, 0), (0.3, 1), (1.4, 0.7), (2.6, 0))), p, -5))
    return allarga(y, 'aperto', -11, 4.6)


@ricetta(1, -11.5, esce=0.9)
def suprema_negromante(v, rng):
    """I due pugni insieme: trenta metri d'ossa che battono a terra."""
    y = somma(3.8, (_scoppio(rng, 3.2, 0.86), 0, 0), (_scoppio(rng, 2.6, 1.05), 0.03, -5), (macerie(rng, 2.2, 90, 240, 2200), 0.08, -9), (_ossicini(rng, 1.8, 50, 260, 900), 0.05, -6),
              (gola(rng, 2.6, ((0, 46), (0.5, 72), (2.6, 36)), ((0, 0), (0.2, 1), (1.6, 0.7), (2.6, 0)), 'drago', (0.7, 1.0, 0.6), 0.8, 0.5), 0.12, -4))
    return allarga(y, 'aperto', -12, 5.2)


def main():
    import aud
    voglio = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
    for nome, fa in RICETTE.items():
        if voglio and not any(nome.startswith(q) for q in voglio):
            continue
        x = np.atleast_2d(fa())
        p = os.path.normpath(os.path.join(DOVE, nome + '.ogg'))
        aud.Sound.buffer(np.ascontiguousarray(x.T, dtype=np.float32), SR).write(p, SR, x.shape[0], aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 112000 if x.shape[0] == 1 else 176000)
        print('SUONO %-24s %4.2f s  %d canali  %3d KB  %.1f LUFS  picco %.2f' % (nome, x.shape[1] / SR, x.shape[0], os.path.getsize(p) // 1024, S.lufs(x, SR), np.abs(x).max()))


if __name__ == '__main__':
    main()
