"""Attrezzi di sintesi per i suoni di Regni di Giada: corde pizzicate, flauto di bambù, viella, giada e vetro, tamburo, acqua,
rumori, riverbero, misure e scrittura dei file. Solo numpy (più ffmpeg per scrivere gli .ogg).

Due idee valgono per tutto:
  · **giro chiuso**: gli anelli si costruiscono su una tela circolare (ciò che esce dalla fine rientra dall'inizio, filtri e
    riverbero compresi, applicati nel dominio della frequenza): la giunta non c'è, non va nascosta con una dissolvenza;
  · **seme fisso**: ogni suono ha il suo generatore casuale, ricavato dal nome (`caso`): rilanciando esce lo stesso file.
Le note si chiamano all'italiana: 'la4' = 440 Hz, 're5', 'fa#3'."""
import os
import re
import subprocess
import zlib

import numpy as np

SR = 44100
SEMITONI = {'do': 0, 're': 2, 'mi': 4, 'fa': 5, 'sol': 7, 'la': 9, 'si': 11}


def db(x):
    return 10.0 ** (np.asarray(x, dtype=float) / 20.0)


def in_db(x):
    return 20.0 * np.log10(np.maximum(np.abs(x), 1e-12))


def hz(nota):
    m = re.fullmatch(r'(do|re|mi|fa|sol|la|si)([#b]?)(\d)', nota)
    s = SEMITONI[m[1]] + {'#': 1, 'b': -1, '': 0}[m[2]] + 12 * (int(m[3]) + 1)
    return 440.0 * 2.0 ** ((s - 69) / 12.0)


def caso(nome):
    """Generatore casuale con il seme preso dal nome: ogni suono ha il suo e resta sempre uguale."""
    return np.random.default_rng(zlib.crc32(nome.encode()))


def dolce(x):
    """Passaggio morbido da 0 a 1 (smoothstep)."""
    x = np.clip(x, 0.0, 1.0)
    return x * x * (3.0 - 2.0 * x)


# ------------------------------------------------------------------ tela circolare
def posa(tela, suono, quando, sr, lato=0.0, forza=1.0):
    """Mette `suono` (mono o 2×n) sulla tela (2×N) all'istante `quando`, girando attorno alla fine. `lato` −1 sinistra … 1 destra."""
    n = tela.shape[1]
    if suono.ndim == 1:
        a = (np.clip(lato, -1, 1) + 1.0) * np.pi / 4.0
        suono = np.stack([suono * np.cos(a), suono * np.sin(a)]) * np.sqrt(2.0)
    i = int(round(quando * sr)) % n
    da = 0
    while da < suono.shape[1]:
        k = min(suono.shape[1] - da, n - i)
        tela[:, i:i + k] += suono[:, da:da + k] * forza
        da += k
        i = 0


def onda_lenta(n, sr, rng, armoniche, minimo=0.0, massimo=1.0):
    """Curva lenta a giro chiuso fra `minimo` e `massimo`: somma di poche armoniche del giro (elenco di numeri interi)."""
    t = np.arange(n) / n
    y = np.zeros(n)
    for k in armoniche:
        y += rng.uniform(0.5, 1.0) / np.sqrt(k) * np.cos(2 * np.pi * (k * t + rng.random()))
    y = (y - y.min()) / (y.max() - y.min())
    return minimo + (massimo - minimo) * y


# ------------------------------------------------------------------ rumore e filtri (nel dominio della frequenza: esatti sul giro)
def rumore(n, sr, rng, profilo=None):
    """Rumore a giro chiuso di deviazione 1; `profilo(f)` = modulo dello spettro."""
    k = n // 2 + 1
    x = rng.standard_normal(k) + 1j * rng.standard_normal(k)
    x[0] = 0.0
    if profilo is not None:
        x *= profilo(np.fft.rfftfreq(n, 1.0 / sr))
    y = np.fft.irfft(x, n)
    return y / y.std()


def banda(da, a, dolcezza=0.35):
    """Profilo: passa fra `da` e `a` Hz, con i bordi morbidi larghi `dolcezza` ottave."""
    def f(x):
        o = np.log2(np.maximum(x, 1e-3))
        return dolce((o - np.log2(da)) / dolcezza + 0.5) * dolce((np.log2(a) - o) / dolcezza + 0.5)
    return f


def pendenza(db_ottava, perno=1000.0, minimo=20.0):
    """Profilo: tante dB per ottava (−3 = rosa, −6 = bruno)."""
    return lambda f: (np.maximum(f, minimo) / perno) ** (db_ottava / 6.0206)


def _bi(b, a, w):
    z = np.exp(-1j * w)
    return (b[0] + b[1] * z + b[2] * z * z) / (a[0] + a[1] * z + a[2] * z * z)


def biquadro(tipo, f0, q, sr, g=0.0):
    """Coefficienti dei filtri di secondo ordine: 'basso', 'alto', 'banda', 'campana', 'ripiano_alto', 'ripiano_basso' (g in dB)."""
    w = 2 * np.pi * f0 / sr
    c, s = np.cos(w), np.sin(w)
    al = s / (2 * q)
    ga = 10 ** (g / 40.0)
    if tipo == 'basso':
        return [(1 - c) / 2, 1 - c, (1 - c) / 2], [1 + al, -2 * c, 1 - al]
    if tipo == 'alto':
        return [(1 + c) / 2, -(1 + c), (1 + c) / 2], [1 + al, -2 * c, 1 - al]
    if tipo == 'banda':
        return [al, 0, -al], [1 + al, -2 * c, 1 - al]
    if tipo == 'campana':
        return [1 + al * ga, -2 * c, 1 - al * ga], [1 + al / ga, -2 * c, 1 - al / ga]
    r = 2 * np.sqrt(ga) * al
    if tipo == 'ripiano_alto':
        return ([ga * ((ga + 1) + (ga - 1) * c + r), -2 * ga * ((ga - 1) + (ga + 1) * c), ga * ((ga + 1) + (ga - 1) * c - r)],
                [(ga + 1) - (ga - 1) * c + r, 2 * ((ga - 1) - (ga + 1) * c), (ga + 1) - (ga - 1) * c - r])
    return ([ga * ((ga + 1) - (ga - 1) * c + r), 2 * ga * ((ga - 1) - (ga + 1) * c), ga * ((ga + 1) - (ga - 1) * c - r)],
            [(ga + 1) + (ga - 1) * c + r, -2 * ((ga - 1) + (ga + 1) * c), (ga + 1) + (ga - 1) * c - r])


def filtra(x, sr, *stadi, giro=False):
    """Passa `x` nei filtri `stadi` = (tipo, f0, q[, g]). Con `giro` il suono è un anello; altrimenti si aggiunge mezzo secondo
    di vuoto in coda, così ciò che risuona dopo la fine non rientra dall'inizio."""
    n = x.shape[-1]
    m = n if giro else fft_comoda(n + sr // 2)
    w = 2 * np.pi * np.fft.rfftfreq(m, 1.0)
    h = np.ones(len(w), dtype=complex)
    for s in stadi:
        h = h * _bi(*biquadro(s[0], s[1], s[2], sr, *(s[3:])), w)
    return np.fft.irfft(np.fft.rfft(x, m) * h, m)[..., :n]


def fft_comoda(n, primi=(2, 3, 5)):
    """La prima lunghezza ≥ n coi soli fattori `primi` (trasformate veloci)."""
    while True:
        m = n
        for p in primi:
            while m % p == 0:
                m //= p
        if m == 1:
            return n
        n += 1


def convolvi(x, ir, giro=False):
    """Convoluzione di x (mono o 2×n) con la risposta ir (mono o 2×m). Con `giro` la coda rientra dall'inizio (esce lunga n)."""
    n, m = x.shape[-1], ir.shape[-1]
    if giro:
        if m > n:
            raise ValueError('la risposta è più lunga del giro')
        return np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    k = fft_comoda(n + m - 1)
    return np.fft.irfft(np.fft.rfft(x, k) * np.fft.rfft(ir, k), k)[..., :n + m - 1]


# ------------------------------------------------------------------ corda pizzicata (Karplus-Strong con ritardo frazionario)
def _anello(e, periodo, g, a, n):
    """y[i] = e[i] + g·(perdita ∗ ritardo frazionario)(y[i − periodo]). Il filtro di perdita [a, 1−2a, a] ha un ritardo
    esatto di un campione; il ritardo frazionario è di Lagrange a sei punti: l'intonazione resta esatta. Si calcola a
    blocchi lunghi quanto il ritardo (i campioni di un blocco dipendono solo da quelli prima)."""
    d_int = int(np.floor(periodo - 3.0))
    d = periodo - 1.0 - d_int                       # fra 2 e 3: il centro dei sei punti
    h = np.array([np.prod([(d - m) / (k - m) for m in range(6) if m != k]) for k in range(6)])
    c = np.convolve(h, [a, 1 - 2 * a, a]) * g       # 8 coefficienti
    davanti = d_int + 8
    y = np.zeros(davanti + n)
    y[davanti:davanti + min(n, len(e))] = e[:n]
    for s in range(davanti, davanti + n, d_int):
        m = min(d_int, davanti + n - s)
        y[s:s + m] += np.convolve(y[s - d_int - 7:s - d_int + m], c, 'valid')
    return y[davanti:]


def _perdita(f0, sr, t60, t60_alto, f_alto=4000.0):
    """Guadagno a giro e filtro di perdita per avere `t60` secondi alla fondamentale e `t60_alto` a 4 kHz."""
    g = 10 ** (-3.0 / (t60 * f0))
    r = 10 ** (-3.0 / (t60_alto * f0)) / g
    a = (1.0 - min(r, 1.0)) / (2.0 * (1.0 - np.cos(2 * np.pi * f_alto / sr)))
    return g, float(np.clip(a, 0.0, 0.25))


def corda(f0, durata, forza, rng, sr=SR, t60=5.0, t60_alto=1.0, pizzico=0.12, unghia=0.10, curva=None, tesa=7.0):
    """Una corda pizzicata. L'eccitazione è la forza al ponticello di una corda tirata in un punto (`pizzico` = frazione della
    lunghezza) e lasciata andare: un'onda quadra stretta coi bordi tanto più netti quanto più forte è il tocco. Due
    polarizzazioni quasi all'unisono, una si spegne prima: il decadimento a due tempi delle corde vere. `unghia` = rumore
    del plettro. `curva(t)` = centesimi in più o in meno nel tempo: la corda premuta con l'altra mano (glissati, vibrato).
    `tesa` = centesimi in più nel primo decimo di secondo di un tocco forte (la corda tirata è più tesa)."""
    n = int(durata * sr)
    periodo = sr / f0
    beta = pizzico * rng.uniform(0.88, 1.12)
    bordo = max(3, int((0.42 - 0.34 * min(forza, 1.0)) * 1e-3 * sr * rng.uniform(0.9, 1.1)))
    m = int(np.ceil(periodo)) + bordo + 2
    t = np.arange(m, dtype=float)
    # quadra stretta a media nulla, lunga un periodo, coi bordi arrotondati
    salita = dolce(t / bordo)
    e = salita - dolce((t - beta * periodo) / bordo) - beta * (salita - dolce((t - periodo) / bordo))
    e *= 1.0 / np.sqrt(beta)
    y = np.zeros(n)
    for quota, t6, stona in ((0.74, 1.0, -0.25), (0.42, 0.34, 0.75)):
        p = sr / (f0 * 2 ** (stona / 1200.0))
        g, a = _perdita(f0, sr, t60 * t6, t60_alto * (0.6 + 0.4 * t6))
        y += quota * _anello(e, p, g, a, n)
    t = np.arange(n) / sr
    y = piega(y, tesa * forza * forza * np.exp(-t / 0.085) + (curva(t) if curva is not None else 0.0), sr)
    if unghia > 0:
        k = int(0.012 * sr)
        r = rumore(k, sr, rng, banda(1500, 7500, 0.8)) * np.exp(-np.arange(k) / (0.0016 * sr)) * dolce(np.arange(k) / (0.0004 * sr))
        y[:k] += r * unghia * (0.4 + 0.6 * forza)
    return y * forza ** 1.4


def piega(x, cent, sr):
    """Cambia l'intonazione nel tempo leggendo `x` più in fretta o più piano (cent = curva in centesimi, un valore a campione):
    è quello che fa la tensione di una corda premuta. Lettura cubica su una copia sovracampionata quattro volte."""
    n = len(x)
    passo = 2.0 ** (np.asarray(cent) / 1200.0)
    pos = np.concatenate([[0.0], np.cumsum(passo)[:-1]])
    m = fft_comoda(n + 64)
    s = np.fft.rfft(x, m)
    q = np.zeros(m * 2 + 1, dtype=complex)
    q[:len(s)] = s
    x4 = np.fft.irfft(q, m * 4) * 4.0
    p = np.minimum(pos * 4.0, (n - 1) * 4.0)
    i = p.astype(int)
    f = p - i
    a, b, c, d = x4[i - 1], x4[i], x4[i + 1], x4[i + 2]
    y = b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))
    y[pos > n - 2] = 0.0
    return y


def cassa(sr, rng, f_min=92.0, f_max=5200.0, quante=110, durata=0.3):
    """Risposta di una cassa di legno lunga e sottile (tavola di paulonia): il suono diretto più un centinaio di modi smorzati.
    Due canali: metà dei modi ha il segno diverso a destra (la tavola irradia in modo diverso dai due lati)."""
    n = int(durata * sr)
    t = np.arange(n) / sr
    x = np.linspace(0, 1, quante)
    f = f_min * (f_max / f_min) ** (x ** 0.85) * rng.uniform(0.96, 1.04, quante)
    q = rng.uniform(14, 34, quante)
    amp = (f / 300.0) ** -0.55 * rng.uniform(0.4, 1.0, quante) * np.sqrt(f)
    ir = np.zeros((2, n))
    for k in range(quante):
        y = np.sin(2 * np.pi * f[k] * t + rng.uniform(0, 2 * np.pi)) * np.exp(-np.pi * f[k] / q[k] * t) * amp[k]
        ir[0] += y
        ir[1] += y if rng.random() < 0.5 else -y
    ir *= dolce(t / 0.0004)
    # normalizza: guadagno medio 1 fra 100 e 4000 Hz, poi si mescola col suono diretto
    h = np.abs(np.fft.rfft(ir, 1 << 15))
    fr = np.fft.rfftfreq(1 << 15, 1 / sr)
    ir /= np.sqrt((h[:, (fr > 100) & (fr < 4000)] ** 2).mean())
    ir *= 0.62
    ir[:, 0] += 0.66
    return ir


def simpatia(x, sr, note, t60=5.0, t60_alto=0.8):
    """Le corde libere che rispondono da sole a ciò che si suona: un pettine per nota, applicato esatto sul giro."""
    n = x.shape[-1]
    w = 2 * np.pi * np.fft.rfftfreq(n, 1.0)
    h = np.zeros(len(w), dtype=complex)
    for nome in note:
        f0 = hz(nome)
        g, a = _perdita(f0, sr, t60, t60_alto)
        giro_h = g * (1 - 2 * a * (1 - np.cos(w))) * np.exp(-1j * w * sr / f0)
        h += giro_h / (1.0 - giro_h) * (1 - g)
    return np.fft.irfft(np.fft.rfft(x) * h, n)


# ------------------------------------------------------------------ flauto di bambù
def _pettine(x, periodo, r, sr):
    """Rumore che risuona nella canna: y[i] = x[i] + r·y[i − periodo(i)], col periodo che cambia nel tempo (a blocchi)."""
    n = len(x)
    davanti = int(periodo.max()) + 8
    y = np.zeros(davanti + n)
    blocco = int(periodo.min()) - 3
    # ritardo frazionario a tre punti già un po' cupo: le armoniche alte del soffio si perdono prima
    for s in range(0, n, blocco):
        m = min(blocco, n - s)
        p = periodo[s:s + m]
        i = np.floor(p).astype(int)
        f = p - i
        j = davanti + s + np.arange(m) - i
        v = 0.25 * ((1 - f) * y[j + 1] + f * y[j]) + 0.5 * ((1 - f) * y[j] + f * y[j - 1]) + 0.25 * ((1 - f) * y[j - 1] + f * y[j - 2])
        y[davanti + s:davanti + s + m] = x[s:s + m] + r * v
    return y[davanti:]


def flauto(frase, rng, sr=SR, vibrato=13.0, soffio=1.0, prima=0.60, dopo=0.55, respiro=0.013):
    """Una frase di flauto in un fiato solo. frase = [(inizio, fine, Hz, forza, opzioni)] in secondi dall'inizio della frase;
    opzioni: 'porta' (secondi di passaggio dalla nota prima), 'lingua' (stacco più netto), 'dritta' (niente vibrato).
    Torna (suono mono, anticipo): il suono comincia `anticipo` secondi prima della prima nota.
    Il timbro cresce col fiato: piano è quasi una sinusoide, forte escono seconda, terza e quinta armonica. Il soffio è
    rumore che risuona nella canna (attorno alle armoniche) più un po' d'aria; a ogni attacco ce n'è di più. `respiro` = il
    fiato preso prima di cominciare."""
    fine = frase[-1][1]
    n = int((prima + fine + dopo) * sr)
    t = np.arange(n) / sr - prima
    cento = [1200.0 * np.log2(f[2] / 440.0) for f in frase]
    # intonazione
    c = np.full(n, cento[0])
    for k in range(1, len(frase)):
        op = frase[k][4] if len(frase[k]) > 4 else {}
        porta = op.get('porta', 0.05)
        c += (cento[k] - cento[k - 1]) * dolce((t - frase[k][0] + porta * 0.35) / porta)
    c += -70.0 * np.exp(-np.maximum(t, 0) / 0.055) * (t > -1)                       # la nota si trova dal basso
    lento = rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 1.2) ** 3))
    c += 1.3 * lento
    # fiato
    p = dolce((t + 0.02) / 0.10) * (1.0 - dolce((t - fine + 0.10) / 0.34))
    forza = np.zeros(n)
    vib = np.zeros(n)
    colpi = np.zeros(n)                                                            # dove il rumore d'attacco è più forte
    for k, nota in enumerate(frase):
        t0, t1, _, fo = nota[:4]
        op = nota[4] if len(nota) > 4 else {}
        dentro = dolce((t - t0 + 0.03) / 0.09) * (1.0 - (dolce((t - t1 + 0.03) / 0.09) if k < len(frase) - 1 else 0.0))
        lungo = t1 - t0
        u = np.clip((t - t0) / max(lungo, 0.05), 0, 1)
        gonfia = 0.86 + 0.14 * np.sin(np.pi * u ** 0.8) - 0.12 * dolce((u - 0.72) / 0.28) if lungo > 0.7 else 1.0
        forza += fo * gonfia * dentro
        if lungo > 0.85 and not op.get('dritta'):
            vib += dolce((t - t0 - 0.30) / 0.75) * dentro * (0.75 + 0.35 * u)
        if k > 0:
            p *= 1.0 - (0.55 if op.get('lingua') else 0.22) * np.exp(-((t - t0 + 0.012) / 0.020) ** 2)
        colpi += (1.0 if k == 0 or op.get('lingua') else 0.35) * np.exp(-np.maximum(t - t0 + 0.02, 0) / 0.045) * (t > t0 - 0.02)
    giri = np.cumsum(4.9 + 0.35 * rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 0.8) ** 3))) / sr
    onda = np.sin(2 * np.pi * giri + rng.uniform(0, 2 * np.pi))
    c += vibrato * vib * onda
    fiato = p * forza * (1.0 + 0.10 * vib * np.sin(2 * np.pi * giri + 0.6)) * (1.0 + 0.035 * rumore(n, sr, rng, banda(2, 14)))
    fiato = np.maximum(fiato, 0.0)
    f0 = 440.0 * 2.0 ** (c / 1200.0)
    fase = 2 * np.pi * np.cumsum(f0) / sr
    y = np.zeros(n)
    base = [1.0, 0.34, 0.20, 0.070, 0.050, 0.020, 0.012, 0.007]
    for k, b in enumerate(base, 1):
        ondeggia = 1.0 + 0.10 * rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 2.5) ** 3))
        registro = np.minimum((620.0 / f0) ** (0.45 * (k - 1)), 1.35)
        taglio = 1.0 / (1.0 + (k * f0 / 9000.0) ** 6)
        y += b * registro * taglio * ondeggia * fiato ** (1.0 + 0.55 * (k - 1)) * np.sin(k * fase + rng.uniform(0, 2 * np.pi))
        if k == 2:                                                                 # l'attacco «scappa» un attimo all'ottava
            y += 0.16 * colpi * p * forza * np.sin(k * fase)
    canna = _pettine(rumore(n, sr, rng, pendenza(-2.0)), sr / f0, 0.955, sr)
    canna /= canna.std()
    aria = rumore(n, sr, rng, banda(2200, 8500, 1.6))
    y += soffio * canna * (0.030 * fiato ** 1.1 + 0.075 * colpi * p * forza)
    y += soffio * aria * (0.013 * fiato ** 1.3 + 0.026 * colpi * p * forza)
    basso = min(f[2] for f in frase) * 0.72                                        # sotto la nota più bassa non c'è nulla
    y = filtra(y, sr, ('alto', basso, 0.7), ('alto', basso * 0.6, 0.7))
    y += respiro * rumore(n, sr, rng, banda(900, 4200, 1.6)) * dolce((t + 0.52) / 0.30) * (1.0 - dolce((t + 0.17) / 0.08))
    return y, prima


# ------------------------------------------------------------------ viella a due corde
def _corpo_viella(rng, f_min=60.0, f_max=17000.0, punti=6000):
    """Quanto risponde a ogni frequenza la cassetta di legno con la pelle tesa: poche risonanze grosse (la voce di naso) e una
    quarantina di piccole. Torna (log2 delle frequenze, guadagni)."""
    f = np.geomspace(f_min, f_max, punti)
    modi = [(300, 5, .50), (455, 7, .92), (690, 8, 1.20), (1080, 8, 1.70), (1520, 9, 1.50), (2150, 8, 1.25), (2950, 8, 1.10), (4100, 7, .55), (6200, 6, .20)]
    h = np.zeros(punti, dtype=complex)
    for f0, q, g in modi:
        h += g / (1 - (f / f0) ** 2 + 1j * f / (f0 * q)) / q * np.exp(1j * rng.uniform(0, 2 * np.pi))
    for f0 in np.geomspace(240, 7500, 42) * rng.uniform(0.95, 1.05, 42):
        q = rng.uniform(18, 34)
        h += 0.30 * (1.0 / (1.0 + (f0 / 3200.0) ** 2)) / (1 - (f / f0) ** 2 + 1j * f / (f0 * q)) / q * np.exp(1j * rng.uniform(0, 2 * np.pi))
    m = np.abs(h) + 0.045 * (1.0 / (1.0 + (f / 5000.0) ** 4)) * dolce((np.log2(f) - np.log2(150)) / 1.0)
    return np.log2(f), m / np.sqrt((m[(f > 300) & (f < 3000)] ** 2).mean())


def viella(frase, rng, sr=SR, vibrato=21.0, prima=0.25, dopo=0.55, archetto=1.0):
    """Una frase di viella a due corde. frase = [(inizio, fine, Hz, forza, opzioni)] come per `flauto`; opzioni: 'porta' (secondi
    di scivolo dalla nota prima), 'arco' (cambio d'arco: la nota si riattacca), 'dritta' (niente vibrato). Torna (mono, anticipo).
    È la corda strofinata (tante armoniche, ognuna 1/k) vista attraverso la cassa: col vibrato ogni armonica sale e scende sulle
    risonanze e cambia forza per conto suo, ed è questo che la fa sembrare una voce e non un organo."""
    fine = frase[-1][1]
    n = int((prima + fine + dopo) * sr)
    t = np.arange(n) / sr - prima
    cento = [1200.0 * np.log2(f[2] / 440.0) for f in frase]
    c = np.full(n, cento[0])
    fiato = np.zeros(n)
    vib = np.zeros(n)
    morso = np.zeros(n)                                                            # dove l'archetto gratta di più
    stacco = np.ones(n)
    for k, nota in enumerate(frase):
        t0, t1, _, fo = nota[:4]
        op = nota[4] if len(nota) > 4 else {}
        nuovo = k == 0 or bool(op.get('arco'))
        if k > 0:
            porta = op.get('porta', 0.055 if nuovo else 0.10)
            c += (cento[k] - cento[k - 1]) * dolce((t - t0 + porta * 0.6) / porta)
        if nuovo:                                                                  # il dito cerca la nota dal basso
            c += -38.0 * np.exp(-np.maximum(t - t0, 0) / 0.045) * dolce((t - t0 + 0.05) / 0.05) * (t < t0 + 0.5)
        ultima = k == len(frase) - 1
        dentro = dolce((t - t0 + 0.035) / 0.085) * (1.0 - (dolce((t - t1 + 0.035) / 0.085) if not ultima else 0.0))
        lungo = max(t1 - t0, 0.05)
        u = np.clip((t - t0) / lungo, 0, 1)
        gonfia = 0.80 + 0.24 * np.sin(np.pi * u ** 0.75) if lungo > 0.55 else 0.96
        fiato += fo * gonfia * dentro
        if lungo > 0.38 and not op.get('dritta'):
            vib += dolce((t - t0 - 0.16) / 0.42) * dentro * (0.72 + 0.45 * u)
        if k > 0:
            stacco *= 1.0 - (0.72 if nuovo else 0.14) * np.exp(-((t - t0 + 0.008) / 0.024) ** 2)
        morso += (1.0 if nuovo else 0.25) * np.exp(-np.maximum(t - t0 + 0.02, 0) / 0.05) * (t > t0 - 0.02)
    arco = dolce((t + 0.03) / 0.11) * (1.0 - dolce((t - fine + 0.05) / 0.26)) * stacco
    lento = rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 1.6) ** 3))
    giri = np.cumsum(5.7 + 0.30 * rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 0.8) ** 3))) / sr
    onda = np.sin(2 * np.pi * giri + rng.uniform(0, 2 * np.pi))
    c += 2.4 * lento + vibrato * vib * onda + 0.8 * rumore(n, sr, rng, banda(9, 40))
    forza = np.maximum(arco * fiato * (1.0 + 0.05 * rumore(n, sr, rng, banda(3, 16))) * (1.0 + 0.05 * vib * onda), 0.0)
    f0 = 440.0 * 2.0 ** (c / 1200.0)
    lf0 = np.log2(f0)
    fase = 2 * np.pi * np.cumsum(f0) / sr
    lf, corpo = _corpo_viella(rng)
    chiaro = 2300.0 + 5200.0 * np.minimum(forza, 1.1)                              # più arco, più armoniche alte
    y = np.zeros(n)
    for k in range(1, int(min(56, sr * 0.42 / f0.max())) + 1):
        a = np.interp(lf0 + np.log2(k), lf, corpo) / k * np.exp(-(k * f0 / chiaro) ** 1.25)
        if k < 14:
            a = a * (1.0 + 0.10 * rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 5.0) ** 3)))
        y += a * np.sin(k * fase + rng.uniform(0, 2 * np.pi))
    y *= forza
    fr = np.fft.rfftfreq(n, 1.0 / sr)
    colore = np.interp(np.log2(np.maximum(fr, 61.0)), lf, corpo) * np.where(fr > 400, 1.0, 0.2)
    pece = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * colore, n)
    pece /= pece.std()
    y += archetto * pece * (0.012 * forza + 0.050 * morso * arco * fiato) * (0.7 + 0.3 * np.cos(fase))
    basso = min(f[2] for f in frase) * 0.8
    return filtra(y, sr, ('alto', basso, 0.7)), prima


# ------------------------------------------------------------------ canna ad ancia
def _corpo_ancia(f):
    """Quanto passa a ogni frequenza dal tubo di legno tenero: una gobba larga in basso (il calore) e tre più strette (la voce)."""
    y = 0.05 + 0.0 * f
    for f0, larga, g in ((430, .62, .86), (1010, .30, 1.0), (1620, .20, .78), (2650, .22, .62), (3900, .24, .26)):
        y = y + g * np.exp(-0.5 * (np.log2(f / f0) / larga) ** 2)
    return y


def ancia(frase, rng, sr=SR, vibrato=19.0, prima=0.30, dopo=0.55, raspa=1.0):
    """Una frase di canna ad ancia doppia (un tubo diritto con un'ancia larga: scura, vicina alla voce). frase = [(inizio, fine, Hz,
    forza, opzioni)] come per `flauto`; opzioni: 'porta' (secondi di scivolo), 'lingua' (la nota si ristacca), 'dritta' (niente
    vibrato). Torna (mono, anticipo).
    Il tubo diritto chiuso dall'ancia fa forti le armoniche dispari e deboli le prime pari; col fiato crescono le alte. L'ancia larga
    si piega con le labbra: la nota si prende quasi un quarto di tono sotto e il vibrato è lento, più di forza che d'altezza."""
    fine = frase[-1][1]
    n = int((prima + fine + dopo) * sr)
    t = np.arange(n) / sr - prima
    cento = [1200.0 * np.log2(f[2] / 440.0) for f in frase]
    c = np.full(n, cento[0])
    fiato, vib, colpi, stacco = np.zeros(n), np.zeros(n), np.zeros(n), np.ones(n)
    for k, nota in enumerate(frase):
        t0, t1, _, fo = nota[:4]
        op = nota[4] if len(nota) > 4 else {}
        nuova = k == 0 or bool(op.get('lingua'))
        if k > 0:
            porta = op.get('porta', 0.085)
            c += (cento[k] - cento[k - 1]) * dolce((t - t0 + porta * 0.55) / porta)
        if nuova:
            c += -46.0 * np.exp(-np.maximum(t - t0, 0) / 0.065) * dolce((t - t0 + 0.05) / 0.05) * (t < t0 + 0.6)
        ultima = k == len(frase) - 1
        dentro = dolce((t - t0 + 0.035) / 0.09) * (1.0 - (dolce((t - t1 + 0.035) / 0.09) if not ultima else 0.0))
        lungo = max(t1 - t0, 0.05)
        u = np.clip((t - t0) / lungo, 0, 1)
        fiato += fo * (0.78 + 0.26 * np.sin(np.pi * u ** 0.8) if lungo > 0.6 else 0.96) * dentro
        if lungo > 0.5 and not op.get('dritta'):
            vib += dolce((t - t0 - 0.24) / 0.55) * dentro * (0.60 + 0.55 * u)
        if k > 0:
            stacco *= 1.0 - (0.80 if nuova else 0.10) * np.exp(-((t - t0 + 0.010) / 0.026) ** 2)
        colpi += (1.0 if nuova else 0.2) * np.exp(-np.maximum(t - t0 + 0.02, 0) / 0.040) * (t > t0 - 0.02)
    p = dolce((t + 0.03) / 0.085) * (1.0 - dolce((t - fine + 0.06) / 0.24)) * stacco
    giri = np.cumsum(5.05 + 0.35 * rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 0.8) ** 3))) / sr
    onda = np.sin(2 * np.pi * giri + rng.uniform(0, 2 * np.pi))
    c += 2.0 * rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 1.4) ** 3)) + vibrato * vib * onda + 0.7 * rumore(n, sr, rng, banda(8, 35))
    forza = np.maximum(p * fiato * (1.0 + 0.13 * vib * onda) * (1.0 + 0.035 * rumore(n, sr, rng, banda(3, 16))), 0.0)
    f0 = 440.0 * 2.0 ** (c / 1200.0)
    fase = 2 * np.pi * np.cumsum(f0) / sr
    chiaro = 1700.0 + 4200.0 * np.minimum(forza, 1.1)
    y = np.zeros(n)
    for k in range(1, int(min(34, sr * 0.40 / f0.max())) + 1):
        f = k * f0
        pari = 1.0 if k % 2 else 0.26 + 0.60 * (1.0 - np.exp(-k / 7.0))            # le pari tornano salendo
        a = pari * _corpo_ancia(f) / k ** 0.42 * np.exp(-(f / chiaro) ** 1.15)
        if k < 12:
            a = a * (1.0 + 0.09 * rumore(n, sr, rng, lambda f: 1.0 / (1.0 + (f / 4.0) ** 3)))
        y += a * np.sin(k * fase + 0.5 * (k - 1))
    y *= forza
    sfiato = rumore(n, sr, rng, banda(900, 5200, 1.4))                             # l'ancia che frigge, a ogni battito dell'onda
    y += raspa * sfiato * (0.034 * forza * (0.4 + 0.6 * np.cos(fase)) + 0.085 * colpi * p * fiato)
    basso = min(f[2] for f in frase) * 0.75
    return filtra(y, sr, ('alto', basso, 0.7), ('basso', 7500, 0.7)), prima


# ------------------------------------------------------------------ percussioni a modi
VETRO = [(1.0, 1.0), (2.32, 0.30), (4.25, 0.13), (6.63, 0.05), (9.38, 0.02)]            # coppa di vetro
GIADA = [(1.0, 1.0), (2.756, 0.20), (5.404, 0.07), (8.933, 0.022)]                      # lastra di pietra appesa
BAMBU = [(1.0, 1.0), (2.03, 0.12), (3.02, 0.34), (4.71, 0.20), (7.1, 0.09)]             # tubo di bambù chiuso da un nodo
INCUDINE = [(0.530, 0.40), (1.0, 1.0), (1.586, 0.85), (2.216, 0.74), (2.985, 0.55), (3.97, 0.34), (5.21, 0.18)]      # ferro battuto: la nota è il secondo modo


def rintocco(f0, durata, rng, sr=SR, modi=GIADA, t60=3.0, duro=0.5, doppi=0.0010, colpo=0.10):
    """Vetro, giada, bronzo: modi che si spengono (gli alti prima), ognuno sdoppiato di poco: il battimento che li fa vivi."""
    n = int(durata * sr)
    t = np.arange(n) / sr
    y = np.zeros(n)
    for r, a in modi:
        f = f0 * r
        if f > sr * 0.46:
            continue
        attenua = a * (0.35 + 0.65 * duro) ** (r - 1.0) if r > 1 else a
        dec = 6.908 / (t60 / r ** 0.9)
        d = doppi * rng.uniform(0.6, 1.3)
        fa = rng.uniform(0, 2 * np.pi)
        # la coppia sta a cavallo della nota: l'intonazione media resta esatta
        y += attenua * np.exp(-dec * t) * (0.58 * np.sin(2 * np.pi * f * (1 - d * 0.42) * t + fa) + 0.42 * np.sin(2 * np.pi * f * (1 + d * 0.58) * t + fa))
    y *= dolce(t / 0.0024)
    if colpo > 0:
        k = min(n, int(0.008 * sr))
        y[:k] += colpo * rumore(k, sr, rng, banda(2500, 9000, 1.0)) * np.exp(-np.arange(k) / (0.0009 * sr)) * dolce(np.arange(k) / (0.0003 * sr))
    return y * np.minimum(1.0, (durata - t) / 0.05)


def tamburo(f0, durata, rng, sr=SR, t60=1.7, pelle=0.35):
    """Tamburo grande: i modi di una membrana tonda, che nei primi istanti è più tesa (la nota scende), e il colpo della mazza."""
    n = int(durata * sr)
    t = np.arange(n) / sr
    scende = 1.0 + 0.09 * np.exp(-t / 0.055)
    fase = 2 * np.pi * np.cumsum(f0 * scende) / sr
    y = np.zeros(n)
    for r, a, d in ((1.0, 1.0, 1.0), (1.594, 0.62, 0.62), (2.136, 0.42, 0.45), (2.296, 0.36, 0.42), (2.653, 0.26, 0.34), (2.918, 0.20, 0.30),
                    (3.156, 0.16, 0.26), (3.501, 0.13, 0.22), (4.06, 0.09, 0.18)):
        y += a * np.sin(r * fase + rng.uniform(0, 1.2)) * np.exp(-6.908 * t / (t60 * d))
    k = min(n, int(0.12 * sr))
    y[:k] += pelle * rumore(k, sr, rng, banda(90, 900, 1.2)) * np.exp(-np.arange(k) / (0.016 * sr))
    return y * dolce(t / 0.002) * np.minimum(1.0, (durata - t) / 0.05)


LEGNO = [(1.0, 1.0), (2.572, 0.42), (4.644, 0.20), (6.984, 0.08)]                       # tavoletta di legno


def legno(f0, rng, sr=SR, t60=0.09, duro=0.5, colpo=0.30):
    """Un tocco di legno: modi molto smorzati e il rumore secco del colpo."""
    return rintocco(f0, max(0.05, t60 * 1.6), rng, sr, LEGNO, t60, duro, 0.002, colpo)


def tubo(f0, forza, rng, sr=SR):
    """Un tubo di bambù accordato, battuto con una mazzetta: l'aria dentro dà la nota (breve), il legno il colpo cavo."""
    t60 = 0.62 * (330.0 / f0) ** 0.4
    y = rintocco(f0, t60 * 1.7, rng, sr, BAMBU, t60, 0.30 + 0.6 * forza, 0.0016, 0.16 + 0.2 * forza)
    k = min(len(y), int(0.05 * sr))
    cavo = rumore(k, sr, rng, banda(f0 * 0.9, min(f0 * 5.0, 5000.0), 0.8)) * np.exp(-np.arange(k) / (0.007 * sr)) * dolce(np.arange(k) / (0.0006 * sr))
    y[:k] += (0.22 + 0.22 * forza) * cavo
    return y


def ferro(f0, forza, rng, sr=SR, t60=1.15):
    """Un colpo d'incudine accordato su `f0`: il ferro che canta, lo schiocco del martello e il tonfo del ceppo."""
    y = rintocco(f0, t60 * 1.5, rng, sr, INCUDINE, t60, 0.50 + 0.45 * forza, 0.0022, 0.0)
    k = min(len(y), int(0.05 * sr))
    q = np.arange(k) / sr
    y[:k] += rumore(k, sr, rng, banda(700, 9000, 1.0)) * np.exp(-q / 0.0026) * (0.45 + 0.55 * forza)
    y[:k] += np.sin(2 * np.pi * 185.0 * q) * np.exp(-q / 0.010) * 0.45
    return y


def bande_mobili(n, sr, rng, centro, larga, forza, da=70.0, a=13000.0, per_ottava=3):
    """Rumore il cui colore si sposta nel tempo: `centro` in Hz, `larga` in ottave e `forza`, campione per campione. È una fila
    di bande di rumore, ognuna col suo volume che cambia; se le curve chiudono il giro, lo chiude anche lui."""
    y = np.zeros(n)
    lc = np.log2(centro)
    for k in range(int(np.log2(a / da) * per_ottava) + 1):
        fc = da * 2.0 ** (k / per_ottava)
        if fc > sr * 0.45:
            break
        r = rumore(n, sr, rng, banda(fc * 2 ** (-0.5 / per_ottava), fc * 2 ** (0.5 / per_ottava), 1.0 / per_ottava))
        y += r * np.exp(-0.5 * ((np.log2(fc) - lc) / larga) ** 2)
    return y * forza


# ------------------------------------------------------------------ acqua
def bolla(f0, rng, sr, smorza=None, sale=0.12):
    """Una bolla d'aria nell'acqua: una nota brevissima che sale mentre si spegne (il suono di ogni goccia e sciacquio)."""
    if smorza is None:
        smorza = 0.0433 * f0 + 0.00139 * f0 ** 1.5         # bolla di raggio 3/f0 metri: le piccole durano meno
    durata = min(0.35, 7.0 / smorza)
    n = int(durata * sr)
    t = np.arange(n) / sr
    fase = 2 * np.pi * f0 * (t + 0.5 * sale * smorza * t * t)
    return np.sin(fase) * np.exp(-smorza * t) * dolce(t / 0.0012)


# ------------------------------------------------------------------ riverbero
def riverbero(sr, rng, t60=((125, 3.6), (500, 3.4), (2000, 2.6), (8000, 1.1)), durata=5.0, anticipo=0.025, cresce=0.035, taglio=170.0,
              prime=9, stretto=0.0):
    """Risposta di uno spazio grande (2×n), somma di bande di rumore che si spengono ognuna coi suoi tempi (`t60` = coppie Hz,
    secondi): una coda liscia, senza metallo. `cresce` = quanto ci mette ad arrivare, `prime` = prime riflessioni,
    `taglio` = sotto non riverbera (tiene pulito). Energia 1 per canale."""
    n = int(durata * sr)
    t = np.arange(n) / sr
    centri = 62.5 * 2.0 ** np.arange(0, 9)
    lf, lt = np.log2([a for a, _ in t60]), np.log2([b for _, b in t60])
    ir = np.zeros((2, n))
    comune = [rng.integers(1 << 30) for _ in centri]
    for c in range(2):
        for i, fc in enumerate(centri):
            if fc > sr * 0.7:
                break
            tb = 2.0 ** np.interp(np.log2(fc), lf, lt)
            def finestra(f, fc=fc):
                o = np.log2(np.maximum(f, 1e-3) / fc)
                return np.where(np.abs(o) < 1, np.cos(np.pi * o / 2) ** 2, 0.0)
            r = rumore(n, sr, rng, finestra)
            if stretto > 0:                     # parte comune ai due canali
                r = r * np.sqrt(1 - stretto) + rumore(n, sr, np.random.default_rng(comune[i]), finestra) * np.sqrt(stretto)
            ir[c] += r * np.exp(-6.908 * t / tb) * np.sqrt(fc) * (fc / 700.0) ** -0.35
    ir *= 1.0 - np.exp(-t / cresce)
    k = int(anticipo * sr)
    coda = np.concatenate([np.zeros((2, k)), ir[:, :n - k]], axis=1)
    coda /= np.sqrt((coda ** 2).sum(axis=1, keepdims=True))
    for j in range(prime):
        q = int((anticipo * 0.35 + 0.085 * (j + rng.random()) / max(prime, 1)) * sr)
        v = 0.17 * 0.80 ** j * rng.choice([-1.0, 1.0])
        s = rng.uniform(0.25, 1.0)
        coda[j % 2, q] += v
        coda[1 - j % 2, q + int(0.0004 * sr * s)] += v * s * 0.6
    coda = filtra(coda, sr, ('alto', taglio, 0.6), ('basso', min(9500.0, sr * 0.42), 0.6))
    coda *= np.minimum(1.0, (durata - t) / (0.12 * durata))
    return coda / np.sqrt((coda ** 2).sum(axis=1, keepdims=True).mean())


def ondeggia(x, sr, rng, profondo=0.0010, al_secondo=0.42):
    """Un ritardo che va e viene di millesimi, diverso sui due lati, sull'anello: si mette PRIMA del riverbero. Una coda lunga
    risponde a una nota perfettamente ferma con un guadagno a caso (certe note si gonfiano): così la nota si allarga di
    qualche centesimo, i guadagni si mediano e la coda luccica."""
    n = x.shape[1]
    t = np.arange(n) / n
    giri = max(1, int(round(al_secondo * n / sr)))
    y = np.zeros_like(x)
    for c in range(x.shape[0]):
        d = np.zeros(n)
        for g, peso in ((giri, 0.6), (int(giri * 1.7) + 1, 0.3), (int(giri * 2.6) + 2, 0.16)):
            d += peso * np.sin(2 * np.pi * (g * t + rng.random()))
        pos = np.arange(n) - (profondo * (1.1 + d)) * sr
        i = np.floor(pos).astype(int)
        f = pos - i
        p0, p1, p2, p3 = (x[c].take(i + k, mode='wrap') for k in (-1, 0, 1, 2))
        y[c] = p1 + 0.5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0)))
    return y


# ------------------------------------------------------------------ misure
def _pesa(x, sr):
    """Pesatura K dell'intensità percepita (ITU-R BS.1770), esatta sul giro."""
    n = x.shape[-1]
    w = 2 * np.pi * np.fft.rfftfreq(n, 1.0)
    k = np.tan(np.pi * 1681.974450955533 / sr)
    q, vh = 0.7071752369554196, 10 ** (3.999843853973347 / 20)
    vb = vh ** 0.4996667741545416
    a0 = 1 + k / q + k * k
    h = _bi([(vh + vb * k / q + k * k) / a0, 2 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], w)
    k, q = np.tan(np.pi * 38.13547087602444 / sr), 0.5003270373238773
    a0 = 1 + k / q + k * k
    h = h * _bi([1, -2, 1], [1, 2 * (k * k - 1) / a0, (1 - k / q + k * k) / a0], w)
    return np.fft.irfft(np.fft.rfft(x) * h, n)


def lufs(x, sr, tutto=False):
    """Intensità percepita integrata (LUFS) di un suono mono o stereo; con `tutto` anche la massima istantanea (0,4 s)."""
    x = np.atleast_2d(x)
    b, p = int(0.4 * sr), int(0.1 * sr)
    if x.shape[1] < b:
        x = np.concatenate([x, np.zeros((x.shape[0], b - x.shape[1]))], axis=1)
    e = (_pesa(x, sr) ** 2).sum(axis=0)
    s = np.concatenate([[0.0], np.cumsum(e)])
    i = np.arange(0, x.shape[1] - b + 1, p)
    m = np.maximum((s[i + b] - s[i]) / b, 1e-15)
    v = -0.691 + 10 * np.log10(m)
    vivi = m[v > -70]
    if len(vivi) == 0:
        return (-99.0, v.max()) if tutto else -99.0
    soglia = -0.691 + 10 * np.log10(vivi.mean()) - 10
    r = -0.691 + 10 * np.log10(m[(v > -70) & (v > soglia)].mean())
    return (r, v.max()) if tutto else r


def _punte(x):
    """La punta più alta attorno a ogni campione, contando anche ciò che sta fra un campione e l'altro (letto ×4)."""
    n = x.shape[1]
    m = fft_comoda(n + 256)
    p = np.zeros(n)
    for c in x:
        s = np.fft.rfft(c, m)
        q = np.zeros(m * 2 + 1, dtype=complex)
        q[:len(s)] = s
        p = np.maximum(p, np.abs(np.fft.irfft(q, m * 4)[:n * 4] * 4.0).reshape(n, 4).max(axis=1))
    return p


def picco_vero(x, sr):
    """Il picco vero, in dB."""
    return float(in_db(_punte(np.atleast_2d(x)).max()))


def limita(x, soglia_db, sr, finestra=0.006, giro=False):
    """Tiene i picchi sotto la soglia abbassando il volume qualche millesimo prima e dopo, senza tagliare le punte."""
    x = np.atleast_2d(x)
    soglia = db(soglia_db)
    p = _punte(x)
    if p.max() <= soglia:
        return x
    k = int(finestra * sr)
    g = np.minimum(1.0, soglia / np.maximum(p, 1e-9))
    g = np.pad(g, 2 * k, mode='wrap' if giro else 'edge')
    g = np.lib.stride_tricks.sliding_window_view(g, 2 * k + 1).min(axis=1)
    w = np.hanning(2 * k + 3)[1:-1]
    g = np.convolve(g, w / w.sum(), 'valid')
    return x * g


def accompagna(x, sr, quota=0.3, tetto=3.0, finestra=4.0):
    """Una mano sul volume, lenta: dove si suona forte lo abbassa di una `quota` dello scarto dalla media, dove si suona piano lo
    alza (mai più di `tetto` dB, così i silenzi restano silenzi). Per i brani ad anello."""
    n = x.shape[1]
    k = int(finestra * sr)
    e = (_pesa(x, sr) ** 2).sum(axis=0)
    w = np.zeros(n)
    w[:k] = np.hanning(k)
    forza = np.maximum(np.fft.irfft(np.fft.rfft(e) * np.fft.rfft(np.roll(w / w.sum(), -(k // 2))), n), 1e-10)
    scarto = 10 * np.log10(forza) - 10 * np.log10(e.mean())
    return x * db(np.clip(-quota * scarto, -tetto - 1.0, tetto))


def a_livello(x, sr, voluto, soglia_picco=-3.2, giro=False):
    """Porta il suono a `voluto` LUFS tenendo il picco sotto la soglia."""
    for _ in range(3):
        x = np.atleast_2d(x) * db(voluto - lufs(x, sr))
        x = limita(x, soglia_picco, sr, giro=giro)
    return x


# ------------------------------------------------------------------ file
def scrivi_ogg(percorso, x, sr, qualita=5, titolo=None):
    """Scrive un Ogg Vorbis. Sempre lo stesso file a parità di suono (niente data né numeri casuali dentro)."""
    x = np.atleast_2d(x)
    if not np.isfinite(x).all():
        raise ValueError(percorso + ': campioni non validi')
    cmd = ['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-f', 'f32le', '-ar', str(sr), '-ac', str(x.shape[0]), '-i', 'pipe:0',
           '-map_metadata', '-1', '-c:a', 'libvorbis', '-q:a', str(qualita), '-fflags', '+bitexact', '-flags:a', '+bitexact']
    if titolo:
        cmd += ['-metadata', 'title=' + titolo, '-metadata', 'artist=Regni di Giada']
    os.makedirs(os.path.dirname(os.path.abspath(percorso)), exist_ok=True)
    subprocess.run(cmd + [percorso], input=x.T.astype('<f4').tobytes(), check=True)


def leggi(percorso):
    """Legge un file audio qualsiasi (con ffmpeg): (2×n o 1×n, frequenza)."""
    o = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'a:0', '-show_entries', 'stream=sample_rate,channels', '-of', 'csv=p=0', percorso],
                       capture_output=True, text=True, check=True).stdout.strip().split(',')
    sr, ch = int(o[0]), int(o[1])
    d = subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-i', percorso, '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(d, dtype='<f4').reshape(-1, ch).T.astype(float), sr
