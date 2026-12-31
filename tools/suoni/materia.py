"""La materia prima dei suoni di combattimento e delle creature: colpi, soffi, versi e schianti **registrati dal vero**, che lotta.py e
creature.py tagliano, intonano e mescolano con quelli calcolati da sintesi.py. Vengono da tre raccolte libere, che non stanno nel progetto:

    apt-get install sonic-pi-samples musescore-general-soundfont-lossless fluidsynth fluid-soundfont-gs

  · `registrato('perc_swash')` — sonic-pi-samples: registrazioni di freesound.org di **pubblico dominio** (CC0), una per una col
    nome di chi le ha fatte nel README della raccolta (`PI=/percorso` se sta altrove);
  · `percosso('taiko', 48)` — MuseScore General (MIT): tamburi, piatti e legni, suonati da fluidsynth;
  · `effetto('dog_bark')` — Fluid R3 GS (MIT, Frank Wen): i rumori della raccolta: un cane, una risata, una frenata, passi, una porta…
`rilegge` e `verso` le rileggono a velocità che cambia: così da una risata nasce un ruggito (vedi note/suoni.md, «Le voci»).
Tutto a 44,1 kHz. Le percussioni e gli effetti si tengono da parte in ~/.cache/regni/colpi: la prima volta ci vuole un minuto, poi niente."""
import os
import re
import struct
import zlib

import numpy as np

import orchestra as O
import sintesi as S
from sintesi import SR, dolce

PI = os.environ.get('PI', '/usr/share/sonic-pi/samples')
FLUID = os.environ.get('FLUID', '/usr/share/sounds/sf2/FluidR3_GS.sf2')
SCORTA = os.path.expanduser('~/.cache/regni/colpi')

# nome: (banco, programma) della raccolta di strumenti; con 128 la «nota» è il pezzo della batteria
PERCUSSIONI = {'taiko': (0, 116), 'grancassa': (8, 116), 'timpani': (0, 47), 'tom': (0, 117), 'legnetti': (0, 115), 'blocchi': (1, 115), 'nacchere': (8, 115),
               'campane': (0, 14), 'campana': (8, 14), 'batteria': (128, 0), 'spazzole': (128, 40), 'forte': (128, 16), 'orchestra': (128, 48), 'piatti': (128, 58),
               'banda': (128, 59), 'soffio': (0, 121), 'risacca': (0, 122), 'corde': (0, 120), 'sparo': (0, 127), 'rovescio': (0, 119), 'coro': (0, 52), 'voci': (0, 53), 'arpa': (0, 46)}


def registrato(nome):
    """Una registrazione della raccolta di pubblico dominio: 2×n, senza il silenzio davanti."""
    p = os.path.join(PI, nome + '.flac')
    if not os.path.exists(p):
        raise SystemExit(f'manca {p}: apt-get install sonic-pi-samples')
    x, sr = S.leggi(p)
    if sr != SR:
        raise ValueError(f'{nome}: {sr} Hz')
    x = np.repeat(x, 2, axis=0) if x.shape[0] == 1 else x
    k = np.flatnonzero(np.abs(x).max(axis=0) > np.abs(x).max() * 0.004)
    return x[:, k[0]:k[-1] + 1]


def percosso(strumento, nota, forza=110, durata=2.5, tiene=None):
    """Un colpo solo di uno strumento della raccolta: 2×n, dal primo istante in cui si sente. `tiene` = secondi prima di lasciare la nota."""
    banco, prog = PERCUSSIONI[strumento]
    chiave = f'{strumento}_{nota}_{forza}_{durata:g}_{tiene or 0:g}'
    p = os.path.join(SCORTA, f'{chiave}_{zlib.crc32(repr((banco, prog)).encode()):08x}.npy')
    if os.path.exists(p):
        return np.load(p)
    return suona_tutti([(strumento, nota, forza, durata, tiene)])[0]


def suona_tutti(colpi):
    """Come `percosso` per tanti colpi insieme: un solo giro di fluidsynth (è l'apertura della raccolta che costa)."""
    fuori = {}
    da_fare = []
    for c in colpi:
        s, nota, forza, durata, tiene = (list(c) + [110, 2.5, None])[:5] if len(c) < 5 else c
        banco, prog = PERCUSSIONI[s]
        chiave = f'{s}_{nota}_{forza}_{durata:g}_{tiene or 0:g}'
        p = os.path.join(SCORTA, f'{chiave}_{zlib.crc32(repr((banco, prog)).encode()):08x}.npy')
        if os.path.exists(p):
            fuori[chiave] = np.load(p)
        elif chiave not in [d[0] for d in da_fare]:
            da_fare.append((chiave, p, banco, prog, nota, forza, durata, tiene or durata))
    for (banco, prog) in sorted({(d[2], d[3]) for d in da_fare}):                 # uno strumento alla volta: un canale solo
        gruppo = [d for d in da_fare if (d[2], d[3]) == (banco, prog)]
        ch = 9 if banco == 128 else 0
        ev = [] if banco == 128 else [(0.0, 0, bytes([0xB0 | ch, 0, banco]))]
        ev.append((0.001, 1, bytes([0xC0 | ch, prog])))
        t, posti = 0.25, []
        for d in gruppo:
            ev += [(t, 5, bytes([0x90 | ch, d[4], d[5]])), (t + d[7], 4, bytes([0x80 | ch, d[4], 0]))]
            posti.append(t)
            t += d[6] + 0.6
        ev.append((t, 9, bytes([0xB0 | ch, 120, 0])))
        x = O._suona(ev)
        for d, q in zip(gruppo, posti):
            i = int((q - 0.02) * SR)
            y = x[:, i:i + int((d[6] + 0.3) * SR)]
            m = np.abs(y).max()
            k = np.flatnonzero(np.abs(y).max(axis=0) > m * 0.004) if m > 1e-5 else [0]
            y = y[:, k[0]:k[0] + int(d[6] * SR)]
            y = np.pad(y, ((0, 0), (0, int(d[6] * SR) - y.shape[1])))
            os.makedirs(SCORTA, exist_ok=True)
            np.save(d[1], y.astype(np.float32))
            fuori[d[0]] = y
    out = []
    for c in colpi:
        s, nota, forza, durata, tiene = (list(c) + [110, 2.5, None])[:5] if len(c) < 5 else c
        out.append(np.asarray(fuori[f'{s}_{nota}_{forza}_{durata:g}_{tiene or 0:g}'], dtype=float))
    return out


def effetto(nome):
    """Un rumore vero della raccolta Fluid R3 GS: un canale, a 44,1 kHz. Un nome che non c'è fa stampare quelli che ci sono."""
    p = os.path.join(SCORTA, f'fluid_{nome}.npy')
    if not os.path.exists(p):
        for n, x in _legge_fluid().items():
            np.save(os.path.join(SCORTA, f'fluid_{n}.npy'), x.astype(np.float32))
    if not os.path.exists(p):
        raise SystemExit(f'{nome} non è in {FLUID}: ci sono ' + ', '.join(sorted(_legge_fluid())))
    return np.load(p).astype(float)


def _legge_fluid():
    """Un soundfont è un file a scatole: in `smpl` i campioni uno dopo l'altro, in `shdr` nome, inizio, fine e frequenza di ognuno."""
    if not os.path.exists(FLUID):
        raise SystemExit(f'manca {FLUID}: apt-get install fluid-soundfont-gs')
    os.makedirs(SCORTA, exist_ok=True)
    with open(FLUID, 'rb') as f:
        d = f.read()

    def scatole(a, b):
        while a < b:
            n = struct.unpack('<I', d[a + 4:a + 8])[0]
            yield d[a:a + 4], a + 8, a + 8 + n
            a += 8 + n + (n & 1)
    dentro = {t: (a, b) for tipo, i, j in scatole(12, len(d)) if tipo == b'LIST' for t, a, b in scatole(i + 4, j)}
    fuori = {}
    base = dentro[b'smpl'][0]
    for i in range(*dentro[b'shdr'], 46):
        inizio, fine, _, _, sr = struct.unpack('<5I', d[i + 20:i + 40])
        if fine <= inizio or sr < 1000:
            continue
        nome = re.sub(r'[^A-Za-z0-9]+', '_', d[i:i + 20].split(b'\0')[0].decode('latin1')).strip('_').lower()
        fuori[nome] = ricampiona(np.frombuffer(d[base + 2 * inizio:base + 2 * fine], '<i2') / 32768.0, sr)
    return fuori


def ricampiona(x, sr, a=SR):
    n, m = len(x), int(round(len(x) * a / sr))
    if n == m:
        return x
    s, q = np.fft.rfft(x), np.zeros(m // 2 + 1, dtype=complex)
    k = min(len(s), len(q))
    q[:k] = s[:k]
    return np.fft.irfft(q, m) * m / n


# ------------------------------------------------------------------ rileggere: da una registrazione, il verso di un altro animale
_vere = {}


def vera(nome):
    """Una registrazione per nome, da qualunque raccolta venga: `misc_crow` (sonic-pi), `gs_dog_bark` (Fluid), `b_58` (il pezzo 58 della
    batteria di MuseScore). Un canale, senza silenzio attorno; e la stessa fitta quattro volte, per leggerla fra un campione e l'altro."""
    if nome not in _vere:
        x = effetto(nome[3:]) if nome.startswith('gs_') else mono(percosso('batteria', int(nome[2:])) if nome.startswith('b_') else registrato(nome))
        k = np.flatnonzero(np.abs(x) > np.abs(x).max() * 0.01)
        x = x[k[0]:k[-1] + 1] / np.abs(x).max()
        m = S.fft_comoda(len(x) + 512)
        s, q = np.fft.rfft(x, m), np.zeros(m * 2 + 1, dtype=complex)
        q[:len(s)] = s
        _vere[nome] = x, np.fft.irfft(q, m * 4)[:len(x) * 4] * 4.0
    return _vere[nome]


def rilegge(nome, da, k):
    """Legge la registrazione da `da` (0-1) alla velocità `k` (un valore a campione); arrivata in fondo torna indietro, senza scatti."""
    x, y = vera(nome)
    fine = len(x) - 6
    pos = da * fine + np.concatenate([[0.0], np.cumsum(k)[:-1]])
    pos = np.abs((pos + fine) % (2 * fine) - fine) if pos[-1] > fine else pos
    p = np.clip(pos, 1, fine) * 4.0
    i = p.astype(int)
    f = p - i
    a, b, c, d = y[i - 1], y[i], y[i + 1], y[i + 2]
    return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))


def verso(rng, nome, durata, da, k0, k1, k2, q1=0.3, att=0.03, tiene=0.5, sat=1.0, ruv=0.0, g0=30.0, scuro=0, incerta=0.02, basso=0.0):
    """Il verso di una bestia fatto con una registrazione vera d'altro genere (una risata, una frenata, una porta), riletta alla velocità
    k0 → k1 (a `q1` della durata) → k2: è così che il cinema fa i mostri, ed è molto più credibile di una gola calcolata. Prima si
    pareggia la forza della registrazione, poi le si dà quella del verso (`att` = quanto ci mette ad aprirsi, `tiene` = per quanta parte
    resta pieno). `ruv` a `g0` Hz = quanto è rauco, `sat` = quanto è gridato, `scuro` = tetto in Hz, `basso` = un'ottava sotto, per il peso."""
    giri = durata * (k0 * q1 / 2 + k1 * 0.5 + k2 * (1 - q1) / 2) / (len(vera(nome)[0]) / SR)
    durata = durata if giri <= 1.6 else max(durata * 1.6 / giri, 0.12)      # più di un giro e mezzo, e si sente che gira
    t = tempo(durata)
    n = len(t)
    k = np.exp(np.interp(t, [0, durata * q1, durata], np.log([k0, k1, k2])))
    k = k * np.exp(incerta * S.rumore(n, SR, rng, S.banda(3, 25, 1.0)))
    x = rilegge(nome, da, k)
    if k.max() > 1.2:
        x = S.filtra(x, SR, ('basso', 15000, 0.7))
    e = np.sqrt(np.convolve(x * x, np.hanning(int(0.06 * SR)), 'same')) + 1e-4 * np.abs(x).max()
    x = x / (e + 0.15 * e.max())
    if ruv > 0:
        x = x * np.clip(1 + ruv * S.rumore(n, SR, rng, S.banda(g0, g0 * 2.5, 1.0)), 0.05, 3)
    env = np.interp(t, [0, att, att + (durata - att) * tiene, durata], [0, 1, 0.8, 0]) ** 1.2
    x = satura(x * env, sat) if sat > 0.2 else x * env
    if scuro:
        x = S.filtra(x, SR, ('basso', scuro, 0.7))
    if basso:
        z = rilegge(nome, da, k * 0.5)
        x = x + basso * z / (z.std() + 1e-9) * x.std() * env
    return x * dolce(t / 0.004) * dolce((durata - t) / 0.03)


# ------------------------------------------------------------------ mettere insieme
def tempo(secondi):
    return np.arange(int(round(secondi * SR))) / SR


def mono(x):
    x = np.asarray(x, dtype=float)
    return x.mean(axis=0) if x.ndim == 2 else x


def uno(x, finestra=0.05):
    """Lo porta a forza 1: il suo tratto più forte di 50 millesimi, pesato come fa l'orecchio. Così i dB delle ricette dicono quanto
    uno strato si sente più di un altro, e non quanto è alta la sua onda."""
    x = mono(x)
    k = int(finestra * SR)
    e = np.concatenate([[0.0], np.cumsum(S._pesa(np.pad(x, (0, SR // 4 + k)), SR) ** 2)])
    return x / np.sqrt(max((e[k:] - e[:-k]).max() / k, 1e-18))


def somma(durata, *strati):
    """Gli strati uno sull'altro: (suono, istante in secondi, dB). Ogni strato parte da forza 1 (`uno`)."""
    y = np.zeros(int(round(durata * SR)))
    for x, quando, g in strati:
        x = uno(x) * S.db(g)
        i = int(round(quando * SR))
        if i < 0:
            x, i = x[-i:], 0
        k = min(len(x), len(y) - i)
        if k > 0:
            y[i:i + k] += x[:k]
    return y


def taglia(x, da=0.0, a=None, entra=0.001, esce=0.02):
    """Un pezzo di suono, coi bordi morbidi."""
    x = mono(x)
    x = x[int(da * SR):int(a * SR) if a else None].copy()
    k, m = max(1, int(entra * SR)), max(1, min(int(esce * SR), len(x)))
    x[:k] *= dolce(np.arange(len(x[:k])) / k)
    x[-m:] *= dolce(np.arange(m)[::-1] / m)
    return x


def curva(durata, *punti):
    """Una curva spezzata nel tempo: (secondi, valore), (secondi, valore)…"""
    q, v = zip(*punti)
    return np.interp(tempo(durata), q, v)


def spegne(x, dopo, in_quanto):
    """Da `dopo` secondi si spegne con costante di tempo `in_quanto`."""
    t = np.arange(len(x)) / SR
    return x * np.exp(-np.maximum(t - dopo, 0) / in_quanto)


def legge(x, k):
    """Rilegge il suono a velocità `k`: 0,5 = un'ottava sotto e lungo il doppio. `k` può essere una curva (un valore a campione)."""
    x = mono(x)
    n = len(x)
    pos = np.arange(int(n / k)) * k if np.isscalar(k) else np.concatenate([[0.0], np.cumsum(k)[:-1]])
    pos = pos[pos < n - 3]
    m = S.fft_comoda(n + 512)
    s = np.fft.rfft(x, m)
    if np.max(k) > 1:                                  # più acuto: ciò che finirebbe oltre l'udibile si toglie prima
        s = s * (1.0 - dolce((np.fft.rfftfreq(m) - 0.44 / np.max(k)) / (0.05 / np.max(k))))
    q = np.zeros(m * 2 + 1, dtype=complex)
    q[:len(s)] = s
    y = np.fft.irfft(q, m * 4) * 4.0
    p = pos * 4.0
    i = p.astype(int)
    f = p - i
    a, b, c, d = y[i - 1], y[i], y[i + 1], y[i + 2]
    return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))


def satura(x, quanto):
    """Schiaccia le punte in modo morbido: dà corpo e aggiunge armoniche (un tonfo a 50 Hz si sente anche da un telefono)."""
    m = max(np.abs(x).max(), 1e-9)
    return np.tanh(x / m * quanto) / np.tanh(quanto) * m


_spazi = {}


def spazio(nome='aperto'):
    """Lo spazio attorno a un colpo grande, a un canale: 'aperto' (valle), 'pietra' (sala), 'corto'."""
    if nome not in _spazi:
        t60, dur, ant, cre, tag = {'aperto': (((125, 1.5), (500, 1.3), (2000, 0.9), (8000, 0.35)), 1.9, 0.030, 0.045, 130),
                                   'pietra': (((125, 2.2), (500, 2.2), (2000, 1.7), (8000, 0.8)), 2.6, 0.018, 0.020, 150),
                                   'corto': (((125, 0.5), (500, 0.45), (2000, 0.35), (8000, 0.2)), 0.6, 0.006, 0.006, 200)}[nome]
        _spazi[nome] = S.riverbero(SR, S.caso('spazio ' + nome), t60=t60, durata=dur, anticipo=ant, cresce=cre, taglio=tag)[0]
    return _spazi[nome]


def riverbera(x, dove='aperto', quanto=-14.0, durata=None):
    """Aggiunge la coda dello spazio, `quanto` dB rispetto al suono; `durata` = quanto lasciar suonare in tutto."""
    x = mono(x)
    ir = spazio(dove)
    y = S.convolvi(x, ir)
    y[:len(x)] = y[:len(x)] * S.db(quanto) + x
    y[len(x):] *= S.db(quanto)
    return y[:int(durata * SR)] if durata else y


# ------------------------------------------------------------------ colpi calcolati
def rumore(durata, rng, da, a, dolcezza=0.8, pende=0.0):
    n = int(round(durata * SR))
    return S.rumore(n, SR, rng, lambda f: S.banda(da, a, dolcezza)(f) * S.pendenza(pende)(f))


def botta(rng, da, a, cala, durata=None, sale=0.0006, pende=0.0):
    """Un colpo di rumore: parte di scatto e muore con costante `cala`."""
    durata = durata or cala * 7
    t = tempo(durata)
    return rumore(durata, rng, da, a, 0.8, pende) * np.exp(-t / cala) * dolce(t / sale)


def urto(rng, grave=290.0, fondo=110.0, corpo=0.047, medio=0.038, da=800.0, a=4900.0, g_medio=-2.5, g_secco=-7.0, g_nota=-12.0, scende=0.03, durata=None, ritardo=0.004):
    """Un colpo sordo su qualcosa di vivo. Le misure vengono da 4.700 prove fatte giudicare all'orecchio artificiale: quello che lo
    distingue da una grancassa elettronica è che il **corpo è rumore largo** (più di un'ottava, da `grave` a `fondo`) e non una nota
    che scivola, e che lo strato medio dura una quarantina di millesimi invece di essere un semplice «tic»."""
    durata = durata or max(corpo, medio) * 7
    t = tempo(durata)
    f = fondo + (grave - fondo) * np.exp(-t / scende)
    basso = S.bande_mobili(len(t), SR, rng, f, 1.15, np.exp(-t / corpo) * dolce(t / 0.001), 50, 2200, 6)
    return somma(durata, (basso, 0, 0), (tonfo(grave, fondo, corpo * 0.7, scende, 1.4, durata), 0, g_nota), (botta(rng, da, a, medio, durata), ritardo, g_medio),
                 (botta(rng, 1500, 9000, 0.0045, 0.06), 0, g_secco))


def tonfo(f0, f1, cala, scende=0.025, duro=1.6, durata=None):
    """Il peso di un colpo: una nota bassa che scivola da f0 a f1 mentre si spegne."""
    t = tempo(durata or cala * 6.5)
    f = f1 + (f0 - f1) * np.exp(-t / scende)
    return satura(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / cala) * dolce(t / 0.0012), duro)


def aria(rng, durata, picco, nota, larga=0.55, passa=1.0, sotto=0.18):
    """Qualcosa che fende l'aria. Un oggetto sottile canta una nota proporzionale alla velocità (0,2 · velocità / spessore: `nota` è quella
    nel punto più svelto, a `picco` secondi) e la sua forza va col cubo della velocità: per questo si sente solo un colpo di
    frusta in mezzo al gesto. `passa` = quanto è lungo il tratto svelto, `sotto` = velocità ai due capi."""
    n = int(round(durata * SR))
    t = tempo(durata)
    sale, scende = picco * 0.55 * passa, (durata - picco) * 0.42 * passa
    v = sotto + (1.0 - sotto) * np.exp(-0.5 * ((t - picco) / np.where(t < picco, sale, scende)) ** 2)
    y = S.bande_mobili(n, SR, rng, np.maximum(nota * v, 70.0), larga, v ** 3, 70, 15000, 4)
    return y * dolce(t / 0.008) * dolce((durata - t) / (0.25 * (durata - picco)))


LAMA = [(1.0, 1.0), (2.756, 0.9), (5.404, 0.75), (8.933, 0.5), (13.34, 0.3), (3.61, 0.45), (6.9, 0.4), (11.2, 0.25)]      # piegata e torta


def ferro(rng, f0, durata, t60, modi=LAMA, duro=0.8, doppi=0.004):
    """Una lama o una piastra di ferro percossa: modi stonati fra loro, ognuno sdoppiato, gli alti che muoiono prima."""
    t = tempo(durata)
    y = np.zeros(len(t))
    for r, a in modi:
        f = f0 * r * rng.uniform(0.985, 1.015)
        if f > 15500:
            continue
        g = a * duro ** (r - 1.0) * rng.uniform(0.6, 1.15)
        k = 6.908 / (t60 / r ** 0.55)
        for d in (-1, 1):
            y += g * np.sin(2 * np.pi * f * (1 + d * doppi * rng.uniform(0.3, 1.0)) * t + rng.uniform(0, 6.28)) * np.exp(-k * t * rng.uniform(0.85, 1.15))
    return y * dolce(t / 0.0004)


def piastra(rng, f0, durata, t60, modi=17, largo=0.65, duro=0.78, doppi=0.006):
    """Una lastra di ferro percossa. Con pochi modi larghi sembra un campanaccio: perché si senta **ferro** ne servono una ventina,
    fitti e a distanze irregolari, tutti sopra i 900 Hz circa (misurato: vedi note/suoni.md)."""
    return ferro(rng, f0, durata, t60, [(1.0, 1.0)] + [(float(r), float(rng.uniform(0.3, 1.0))) for r in np.sort(1.0 + 12.0 * largo * rng.random(modi))], duro, doppi)


def ghiaia(rng, durata, da=300.0, a=2600.0, grumi=26.0, cala=0.30):
    """Terra e sassi che scorrono via insieme: rumore cupo a grumi (i sassi contati uno a uno sembrano una macchina da scrivere)."""
    t = tempo(durata)
    g = np.clip(S.rumore(len(t), SR, rng, S.banda(grumi * 0.5, grumi * 2, 1.0)), 0, 4) ** 2
    return rumore(durata, rng, da, a, 1.0, -3) * g * np.exp(-t / cala) * dolce(t / 0.03)


def macerie(rng, durata, quante, da=600.0, a=4200.0, stringe=1.7, dure=0.5):
    """Sassi e schegge che ricadono: tanti colpetti secchi, prima fitti e poi radi, ognuno con la sua nota; pochi grossi, molti piccoli."""
    n = int(round(durata * SR))
    y = np.zeros(n)
    for _ in range(quante):
        q = durata * 0.92 * rng.random() ** stringe
        f = da * (a / da) ** rng.random()
        m = int(min(0.05, 26.0 / f) * SR)
        u = np.arange(m) / SR
        k = f / rng.uniform(5.0, 12.0)
        s = (np.sin(2 * np.pi * f * u + rng.uniform(0, 6.28)) * (1 - dure) + dure * rng.standard_normal(m) * 0.7) * np.exp(-k * u) * dolce(u / 0.0003)
        i = int(q * SR)
        j = min(m, n - i)
        y[i:i + j] += s[:j] * (0.15 + min(rng.pareto(1.8), 4.0)) * (1.0 - 0.6 * q / durata) * (da / f) ** 0.35
    return y


def vetri(rng, durata, quante=45, da=2600.0, a=10500.0, stringe=1.8, t60=0.10, secche=0.5):
    """Schegge di vetro: ognuna ha tre note stonate che si spengono subito (con una nota sola per scheggia sembrano gocce d'acqua)."""
    n = int(round(durata * SR))
    y = np.zeros(n)
    for _ in range(quante):
        i = int(durata * 0.85 * rng.random() ** stringe * SR)
        f = da * (a / da) ** rng.random()
        x = ferro(rng, f, 0.25, t60 * rng.uniform(0.4, 1.4), [(1, 1), (1.41 + 0.4 * rng.random(), 0.7), (2.1 + 0.6 * rng.random(), 0.4)], 0.9, 0.002)
        x = x * (0.1 + min(rng.pareto(1.7), 4.0))
        x[:40] += rng.standard_normal(40) * secche * x.std() * 4
        y[i:i + len(x)] += x[:n - i]
    return y


def gong(durata=2.4, k=0.295):
    """Un tam-tam: un piatto da orchestra riletto a tre decimi della sua velocità."""
    x = legge(percosso('batteria', 57, 110, 3.0), k)
    return taglia(x, 0, min(durata, len(x) / SR), 0.0005, 0.5)


def scarica(rng, durata, fitta=900.0, cala=0.12, da=1100.0, a=11000.0, ronza=0.35, rada=0.5):
    """Una scarica elettrica: scintille una sull'altra (ognuna un'onda a N di un decimo di millesimo), fitte all'inizio, che poi si
    diradano, e sotto il ronzio dell'arco acceso."""
    n = int(round(durata * SR))
    t = tempo(durata)
    segni = np.zeros(n)
    dens = fitta * np.exp(-t / cala) + fitta * 0.05 * rada
    vive = rng.random(n) < dens / SR
    segni[vive] = rng.choice([-1.0, 1.0], vive.sum()) * (0.2 + np.minimum(rng.pareto(1.6, vive.sum()), 6.0)) * np.exp(-t[vive] / (cala * 2.2))
    u = np.arange(int(0.0009 * SR)) / SR
    y = np.convolve(segni, (1 - 2 * u / u[-1]) * np.exp(-u / 0.00025), 'full')[:n]
    y = S.filtra(y, SR, ('alto', da, 0.7), ('basso', a, 0.7))
    arco = S.rumore(n, SR, rng, S.banda(700, 7000, 1.0)) * np.maximum(np.sin(2 * np.pi * 100.0 * t * (1 + 0.1 * np.sin(9 * t))), 0) ** 3 * np.exp(-t / cala)
    return y / max(y.std(), 1e-9) + ronza * arco / max(arco.std(), 1e-9)


def tuono(rng, durata=2.5, vicino=30.0, alto=2200.0, passo=5.0, onda=0.0032, largo=0.55):
    """Il tuono come nasce davvero: il fulmine è una linea spezzata lunga chilometri, ogni suo tratto manda un'onda a N e tutte
    partono insieme, ma arrivano quando possono: prima il tratto vicino (lo schianto), poi gli altri (il brontolio), sempre più
    cupi perché l'aria si mangia gli acuti."""
    m = int(alto / passo)
    d = np.zeros((m, 3))
    v = np.array([0.0, 0.0, 1.0])
    for i in range(m):
        v = v * 0.80 + rng.standard_normal(3) * largo * 0.55 + np.array([0, 0, 0.20])
        d[i] = v / np.linalg.norm(v)
    p = np.cumsum(d * passo, axis=0) + np.array([vicino, 0, 0])
    r = np.linalg.norm(p, axis=1)
    verso = np.abs((d * p).sum(axis=1)) / r                            # un tratto si sente forte di fianco, poco di punta
    forza = (vicino / r) / (1.0 + (3.2 * verso) ** 2) * rng.uniform(0.5, 1.4, m)
    n = int(round(durata * SR))
    q = (r - r.min()) / 340.0
    y = np.zeros(n)
    fasce = np.quantile(r, np.linspace(0, 1, 9))
    for a, b in zip(fasce[:-1], fasce[1:]):
        qui = (r >= a) & (r <= b)
        rr = max(r[qui].mean(), vicino)
        s = np.zeros(n)
        i = (q[qui] * SR).astype(int)
        buoni = i < n
        np.add.at(s, i[buoni], forza[qui][buoni])
        T = onda * (rr / vicino) ** 0.25
        u = np.arange(int(T * SR)) / SR
        s = np.convolve(s, 1 - 2 * u / T, 'full')[:n]
        y += S.filtra(s, SR, ('basso', float(np.clip(9000.0 * (vicino / rr) ** 0.75, 160, 9000)), 0.6))
    return y


def fiamma(rng, durata, picco, nota=260.0, larga=1.25, trema=0.5, schiocchi=0.25):
    """Una vampata: l'aria che si scalda tutta insieme e ribolle. Rumore cupo che sale e ricade, che trema a scatti irregolari."""
    n = int(round(durata * SR))
    t = tempo(durata)
    env = np.where(t < picco, dolce(t / picco) ** 1.3, np.exp(-np.maximum(t - picco, 0) / ((durata - picco) * 0.30)))
    tremo = np.clip(1.0 + trema * S.rumore(n, SR, rng, S.banda(5, 34, 1.0)), 0.12, 2.6)
    y = S.bande_mobili(n, SR, rng, nota * (0.55 + 1.15 * env), larga, env * tremo, 60, 9000)
    if schiocchi > 0:
        y = y / max(y.std(), 1e-9) + schiocchi * scarica(rng, durata, 260.0, durata * 0.5, 1500, 7000, 0.0, 1.0) * env
    return y * dolce((durata - t) / (durata * 0.2))


def rintocchi(rng, durata, note, modi=S.GIADA, t60=1.6, duro=0.4, colpo=0.05, passo=0.0, scarto=0.0):
    """Giada o vetro su più note, una dopo l'altra ogni `passo` secondi."""
    y = np.zeros(int(round(durata * SR)))
    for i, nota in enumerate(note):
        q = i * passo + rng.uniform(0, scarto)
        f = S.hz(nota) if isinstance(nota, str) else float(nota)
        x = S.rintocco(f, max(0.08, durata - q), rng, SR, modi, t60, duro, 0.0014, colpo)
        k = int(q * SR)
        y[k:k + len(x)] += x[:len(y) - k]
    return y


GOLE = {'drago': ((210, 90, 1.0), (520, 130, 0.8), (1150, 220, 0.42), (2300, 420, 0.22), (3900, 900, 0.09)),
        'lupo': ((420, 130, 1.0), (1050, 190, 0.75), (2300, 380, 0.40), (3700, 700, 0.16)),
        'tigre': ((330, 120, 1.0), (820, 170, 0.8), (1700, 300, 0.42), (3000, 650, 0.18)),
        'orso': ((260, 100, 1.0), (640, 150, 0.75), (1350, 260, 0.35), (2600, 600, 0.12)),
        'uomo': ((560, 110, 1.0), (1080, 130, 0.65), (2550, 260, 0.28), (3500, 420, 0.12)),
        'cinghiale': ((380, 150, 1.0), (1300, 260, 0.75), (2700, 480, 0.42), (4300, 900, 0.16)),
        'scimmia': ((820, 170, 1.0), (1700, 260, 0.8), (3300, 480, 0.38), (5200, 1000, 0.15)),
        'serpe': ((900, 400, 0.5), (3200, 900, 1.0), (6500, 1800, 0.8))}


def gola(rng, durata, nota, forza, tratto='drago', apre=(1.0, 1.0), ruvido=0.5, soffio=0.35, doppio=0.35, incerta=0.04, grana=(24, 85)):
    """Il verso di una bestia. Le corde della gola battono (`nota`, curva in Hz) ma mai uguali: `incerta` = quanto ballano, `doppio` = quanto
    un colpo su due è più debole (è ciò che rende rauco un ringhio), `ruvido` = quanto il verso si strappa, `soffio` = il fiato. Poi la bocca:
    le risonanze di GOLE, che salgono quando si apre (`apre` = prima e dopo; tre valori = chiusa, aperta, chiusa)."""
    n = int(round(durata * SR))
    t = tempo(durata)
    f = curva(durata, *nota) if isinstance(nota[0], tuple) else np.full(n, float(nota))
    f = f * np.exp(incerta * S.rumore(n, SR, rng, S.banda(3, 28, 1.0)))
    ciclo = np.cumsum(f) / SR
    k = ciclo.astype(int)
    q = ciclo - k
    a = 1.0 + 0.22 * rng.standard_normal(k[-1] + 2)
    a[1::2] *= 1.0 - doppio
    apri, chiudi = 0.42, 0.16                                          # la corda si apre piano e si chiude di scatto: è lo scatto che suona
    onda = np.where(q < apri, 0.5 * np.pi / apri * np.sin(np.pi * q / apri), 0.0)
    onda = np.where((q >= apri) & (q < apri + chiudi), -0.5 * np.pi / chiudi * np.sin(0.5 * np.pi * (q - apri) / chiudi), onda) * a[k]
    fiato = rng.standard_normal(n) * (0.35 + 0.65 * (q < apri + chiudi))
    x = onda / onda.std() + soffio * 2.2 * fiato
    x = x * np.clip(1.0 + ruvido * S.rumore(n, SR, rng, S.banda(*grana, 1.0)), 0.05, 3.0)
    punti = list(apre)
    y = np.zeros(n)
    dove = np.clip(t / durata * (len(punti) - 1), 0, len(punti) - 1.0001)
    for j, m in enumerate(punti):                                      # la bocca che si muove: si passa da una forma all'altra
        peso = np.clip(1.0 - np.abs(dove - j), 0, 1)
        forma = sum(g * S.filtra(x, SR, ('banda', hz * m, hz / larga)) for hz, larga, g in GOLE[tratto])
        y += forma * np.sqrt(peso)
    e = curva(durata, *forza) if isinstance(forza[0], tuple) else np.asarray(forza)
    return y / y.std() * e * dolce(t / 0.012) * dolce((durata - t) / 0.03)


_larghi = {}


def allarga(x, dove='aperto', quanto=-12.0, durata=None, apre=0.35):
    """Da un canale a due, per i momenti grandi: il suono resta in mezzo, la sua coda gli si apre attorno. `apre` = quanto anche gli
    acuti del suono diretto si sfasano fra destra e sinistra."""
    if dove not in _larghi:
        t60, dur, ant, cre = {'aperto': (((125, 2.2), (500, 1.9), (2000, 1.3), (8000, 0.5)), 2.8, 0.030, 0.05),
                              'sala': (((125, 3.2), (500, 3.2), (2000, 2.4), (8000, 1.1)), 3.6, 0.022, 0.03)}[dove]
        _larghi[dove] = S.riverbero(SR, S.caso('largo ' + dove), t60=t60, durata=dur, anticipo=ant, cresce=cre, taglio=120)
    x = mono(x)
    y = np.stack([S.convolvi(x, ir) for ir in _larghi[dove]]) * S.db(quanto)
    alti = S.filtra(x, SR, ('alto', 1800, 0.6))
    ritardo = int(0.0085 * SR)
    lato = np.concatenate([np.zeros(ritardo), alti])[:len(x)] * apre
    y[0, :len(x)] += x + lato
    y[1, :len(x)] += x - lato
    return y[:, :int(durata * SR)] if durata else y


def finisci(x, forza=-17.0, picco=-1.5, alto=38.0, esce=0.03, entra=0.0):
    """L'ultima mano: niente sotto l'udibile, bordi puliti, tutti alla stessa forza (LUFS sul 0,4 s più forte) senza che i colpi secchi
    vengano spianati: le punte si piegano al più di 4 dB; il di più (fino a 6 dB, per i suoni tutti schiocchi) lo tiene giù un
    limitatore svelto. Così le versioni dello stesso suono sono forti uguali."""
    x = np.atleast_2d(np.asarray(x, dtype=float))
    x = S.filtra(x, SR, ('alto', alto, 0.7))
    n = x.shape[1]
    t = np.arange(n) / SR
    x = x * dolce((n / SR - t) / esce) * (dolce(t / entra) if entra else 1.0)
    for _ in range(2):                                                 # (al secondo giro si riprende quel che il limitatore ha tolto)
        g = S.db(forza - S.lufs(x, SR, True)[1])
        x = x * min(g, S.db(picco + 10.0) / np.abs(x).max())
        if np.abs(x).max() > S.db(picco + 4.0):
            x = S.limita(x, picco + 4.0, SR, 0.003)
    s = S.db(picco)
    if np.abs(x).max() > s:                                            # le punte si piegano, non si tagliano
        a = np.abs(x)
        ginocchio = s * 0.55
        x = np.where(a > ginocchio, np.sign(x) * (ginocchio + (s - ginocchio) * np.tanh((a - ginocchio) / (s - ginocchio))), x)
    return x
