"""I fondi ad anello e i versi del mondo di gioco (li suona godot/script/ambiente_sonoro.gd): vento, pioggia, grilli, fuoco,
campanelle, sotterraneo, fornace; canto, ossa e loti agli arrivi di Selva, Distesa e Lago; goccia, incudine, lamento, gufo, lupo, campana.
Prima li calcolava il gioco a ogni ingresso: stesse idee e stessa intensità percepita (i volumi nel gioco non cambiano), ma
in stereo, più lunghi (l'orecchio riconosce presto un giro corto) e con lo spazio attorno."""
import numpy as np

import materia as M
import sintesi as S
from sintesi import caso, db, dolce, hz, posa

SR = 32000


def _tela(secondi):
    n = int(SR * secondi)
    return n, np.zeros((2, n)), np.zeros((2, n))


def _gocce(n, rng, al_secondo, tipi, forza=lambda k, rng: np.minimum(rng.pareto(2.4, k), 6.0)):
    """Una pioggia fitta di suoni brevissimi (`tipi`), sparsi a caso sul giro e da sinistra a destra: si contano a migliaia,
    perciò invece di posarli uno a uno si convolve ogni tipo con i suoi istanti."""
    y = np.zeros((2, n))
    for suono in tipi:
        k = rng.poisson(al_secondo * n / SR / len(tipi))
        i, lato, f = rng.integers(0, n, k), rng.uniform(0, np.pi / 2, k), forza(k, rng) * rng.choice([-1.0, 1.0], k)
        segni = np.zeros((2, n))
        np.add.at(segni[0], i, f * np.cos(lato))
        np.add.at(segni[1], i, f * np.sin(lato))
        y += S.convolvi(segni, suono, giro=True)
    return y


# ------------------------------------------------------------------ fondi
def _tappeto(rng, n, nome, k):
    """Un tappeto senza fine: pezzi a caso di una registrazione vera, riletti alla velocità `k`, uno sull'altro. Girando si richiude da sé."""
    y, t = np.zeros((2, n)), 0.0
    while t < n / SR:
        d = rng.uniform(0.9, 2.2)
        m = int(d * SR)
        x = M.rilegge(nome, rng.uniform(0, 0.9), np.full(m, k * M.SR / SR * rng.uniform(0.93, 1.07)))
        posa(y, x / max(x.std(), 1e-9) * np.sin(np.pi * np.arange(m) / m), t, SR, rng.uniform(-0.8, 0.8))
        t += d * rng.uniform(0.4, 0.6)
    return y / y.std()


def vento():
    """Folate che si alzano e si posano. La voce è il fruscio di un disco (registrazione vera) riletto pianissimo: cinque tappeti, dal più
    lento al più svelto, e quando la folata cresce si passa dall'uno all'altro; sopra, le foglie. Il rumore calcolato e filtrato di prima
    sembrava un'esplosione, comunque lo si filtrasse."""
    n, y, _ = _tela(16)
    rng = caso('vento 1')
    tappeti = [_tappeto(rng, n, 'vinyl_hiss', k) for k in (0.14, 0.20, 0.28, 0.40, 0.56)]
    folata = S.onda_lenta(n, SR, rng, [1, 2, 3, 5, 7, 11], 0.10, 1.0)
    raffica = S.onda_lenta(n, SR, rng, [3, 5, 9, 13, 21], 0.47, 1.1)
    for c in range(2):
        g = np.clip(np.roll(folata, int(c * 0.3 * SR)) * raffica, 0, 1.1)
        g = np.clip(g * (1 + 0.6 * S.rumore(n, SR, rng, S.banda(0.8, 4.4, 1.0))), 0, 1.3)
        for i, x in enumerate(tappeti):
            y[c] += x[c] * np.sqrt(np.clip(1 - np.abs(0.92 + 1.65 * g - i), 0, 1)) * (0.34 + 0.92 * g ** 1.5)
        y[c] += 0.30 * S.rumore(n, SR, rng, S.banda(1200, 6500, 1.0)) * g * (1 + 0.5 * np.clip(S.rumore(n, SR, rng, S.banda(4, 16, 1.0)), -1, 2))
    y = S.filtra(S.filtra(y, SR, ('alto', 200, 0.7), giro=True), SR, ('basso', 600, 0.5), giro=True)
    return S.a_livello(y, SR, -16.3, -3.4, giro=True), SR


def pioggia():
    """Una pioggia vera (la registrazione di Fluid, a pezzi uno sull'altro: tre secondi che non si riconoscono mai), e davanti le gocce
    calcolate: il velo fitto, il ticchettio sulle foglie, qualche bolla nelle pozze. Tutta calcolata sembrava un ruscello."""
    n, y, _ = _tela(16)
    rng = caso('pioggia vera')
    y += (_tappeto(rng, n, 'gs_seattlerain_r', 1.0) + 0.8 * _tappeto(rng, n, 'gs_seattlerain_l', 0.92)) * 0.08
    for c in range(2):
        y[c] += S.rumore(n, SR, rng, lambda f: S.banda(350, 13500, 1.6)(f) * S.pendenza(-2.2)(f)) * 0.05
    foglie = []
    for _ in range(14):
        k = int(rng.uniform(0.0016, 0.0050) * SR)
        f = 1500.0 * 2.0 ** rng.uniform(0, 2.5)
        foglie.append(S.rumore(k * 4, SR, rng, S.banda(f * 0.7, min(f * 1.5, 14500), 0.6)) * np.exp(-np.arange(k * 4) / k) * dolce(np.arange(k * 4) / 6.0))
    y += _gocce(n, rng, 500, foglie) * 0.022
    pozze = [S.bolla(900.0 * 2.0 ** rng.uniform(0, 2.0), rng, SR, sale=rng.uniform(0.05, 0.2)) for _ in range(16)]
    y += _gocce(n, rng, 40, pozze) * 0.030
    y *= np.stack([S.onda_lenta(n, SR, rng, [1, 2, 3, 5], 0.80, 1.0) for _ in range(2)])
    y = S.filtra(y, SR, ('alto', 140, 0.6), giro=True)
    return S.a_livello(y, SR, -12.0, -3.4, giro=True), SR


def grilli():
    """Un prato di notte: un coro di ventitré grilli lontani, e davanti quattro che fanno cri-cri-cri e tacciono un poco. La voce di ognuno è un
    filo di rumore largo cento hertz che trema con le ali (ventisei battiti al secondo): con una nota pura parevano campanelli, o uccelli."""
    n, y, _ = _tela(18)
    rng = caso('grilli veri')
    durata = n / SR
    t = np.arange(n) / SR

    def voce(f, larga):
        return S.rumore(n, SR, rng, lambda x: np.exp(-0.5 * ((x - f) / larga) ** 2))
    for _ in range(23):
        ala = round(rng.uniform(24.2, 28.5) * durata) / durata                                     # battiti interi: il giro si richiude
        b = np.clip(np.sin(2 * np.pi * (ala * t + rng.uniform(0, 1))) * 0.5, 0, None) ** 0.6
        x = voce(rng.uniform(5100, 7400), 105) * b * S.onda_lenta(n, SR, rng, [1, 2, 3, 5], 0.3, 1.0) * rng.uniform(0.15, 1.0) ** 2.3
        lato = rng.uniform(0, np.pi / 2)
        y += np.stack([x * np.cos(lato), x * np.sin(lato)])
    y /= y.std()
    vicini = np.zeros((2, n))
    for f, forza, battiti, lato in ((4350, 1.0, 3, -0.6), (4750, .62, 4, 0.7), (4560, .42, 3, 0.15), (4980, .30, 4, -0.2)):
        x, g = voce(f, 60), np.zeros(n)
        ala, passo = rng.uniform(0.024, 0.030), rng.uniform(0.42, 0.80)
        q, canta = rng.uniform(0, passo), rng.uniform(3.0, 7.0)
        while q < durata - 0.25:
            for k in range(battiti):
                m, i = int(ala * 0.7 * SR), int((q + k * ala) * SR)
                g[i:i + m] += np.sin(np.pi * (np.arange(m) / m) ** 0.7) ** 1.2 * (0.6 + 0.4 * (k + 1) / battiti)
            q += passo * rng.uniform(0.95, 1.06)
            canta -= passo
            if canta < 0:                                                                        # tace un poco e riprende
                q += rng.uniform(1.0, 3.5)
                canta = rng.uniform(3.0, 7.0)
        a = (lato + 1) * np.pi / 4
        vicini += np.stack([x * g * np.cos(a), x * g * np.sin(a)]) * forza
    y += vicini * 0.4 / vicini.std()
    for c in range(2):
        y[c] += 0.2 * S.rumore(n, SR, rng, lambda f: S.banda(300, 9000, 1.5)(f) * S.pendenza(-3.0)(f))
    ir = S.riverbero(SR, caso('prato'), t60=((500, .7), (2000, .8), (8000, .45)), durata=1.2, anticipo=0.03, cresce=0.05, taglio=900)
    y = S.filtra(y + S.convolvi(y, ir, giro=True) * 0.15, SR, ('alto', 700, 0.7), giro=True)
    return S.a_livello(y, SR, -16.2, -3.4, giro=True), SR


def fuoco():
    """Il falò: la fiamma che lambisce (un rumore lentissimo, spremuto finché si spezza), il sibilo a sbuffi, trenta schiocchi al secondo che
    vengono a grappoli, e ogni tanto un ceppo che scoppia. Prima sembrava un temporale: qui i numeri li ha scelti l'orecchio artificiale."""
    n, y, _ = _tela(15)
    rng = caso('fuoco 5')                                                     # (la migliore di dodici prese)
    for c in range(2):
        y[c] += 0.49 * S.filtra(np.tanh(2.3 * S.rumore(n, SR, rng, S.banda(14.7, 37.5, 0.5))), SR, ('alto', 25, 0.7), giro=True)
        sbuffi = np.clip(S.rumore(n, SR, rng, S.banda(0.3, 13, 1.0)) * 0.5 + 0.5, 0, 2.2) ** 1.27
        y[c] += 0.0082 * S.rumore(n, SR, rng, S.banda(890, 11000, 1.2)) * sbuffi / sbuffi.mean()
        y[c] += 0.068 * S.rumore(n, SR, rng, S.banda(100, 287, 0.8)) * np.clip(1.0 + 0.9 * S.rumore(n, SR, rng, S.banda(3, 23.5, 1.0)), 0.1, 3.0)
    schiocchi = []
    for _ in range(26):
        spento, f = 0.0013 * 2.0 ** rng.uniform(0, 0.71), 1775.0 * 2.0 ** rng.uniform(0, 1.0)
        a = np.arange(int(spento * 5 * SR)) / SR
        x = S.rumore(len(a), SR, rng, S.banda(f * 0.42, min(f * 2.38, 15000), 0.6)) * np.exp(-a / spento) * dolce(a / 0.0003)
        schiocchi.append(x / np.abs(x).max())
    t = 0.0
    while t < n / SR:
        lato = rng.uniform(-0.7, 0.7)
        for _ in range(1 + rng.poisson(rng.choice([0.4, 6.2], p=[0.75, 0.25]))):
            posa(y, schiocchi[rng.integers(26)] * min(0.10 + rng.pareto(2.28) * 0.12, 1.2) * 1.1, t + rng.exponential(0.05), SR, np.clip(lato + rng.normal(0, .2), -1, 1))
        t += rng.exponential(1 / 29.0)
    t = rng.uniform(0.4, 1.6)
    while t < n / SR - 0.4:                                                                       # i ceppi
        a = np.arange(int(0.12 * SR)) / SR
        colpo = S.rumore(len(a), SR, rng, S.banda(500, 7000, 1.0)) * np.exp(-a / 0.008) + 0.8 * np.sin(2 * np.pi * rng.uniform(350, 900) * a * (1 - a)) * np.exp(-a / 0.015)
        posa(y, colpo * rng.uniform(0.5, 1.2) * dolce(a / 0.0003), t, SR, rng.uniform(-0.5, 0.5))
        t += rng.uniform(0.8, 3.2)
    y = S.filtra(S.filtra(y, SR, ('alto', 46.6, 0.7), giro=True), SR, ('basso', 12300, 0.6), giro=True)
    return S.a_livello(y, SR, -17.9, -3.4, giro=True), SR


def campanelle():
    """Le cento campanelle del santuario: suonano a folate, ognuna sempre dallo stesso punto e con la stessa nota."""
    n, secco, spazio = _tela(26)
    rng = caso('campanelle')
    note = ['re6', 'fa6', 'sol6', 'la6', 'do7', 're7', 'mi7', 'fa7', 'sol7', 'la7']
    posti = np.linspace(-0.85, 0.85, len(note))[rng.permutation(len(note))]
    voci = [[S.rintocco(hz(v) * 2 ** (rng.uniform(-4, 4) / 1200), 3.2, rng, SR, S.VETRO, t60=2.3 * (1175 / hz(v)) ** 0.35, duro=d, colpo=0.05, doppi=0.0016) for d in (0.25, 0.6)] for v in note]
    durata = n / SR
    for centro, larga, quante in ((1.2, 0.8, 5), (5.4, 1.3, 9), (9.9, 0.7, 4), (13.6, 1.5, 11), (18.6, 0.9, 5), (22.6, 1.2, 8)):
        for _ in range(quante):
            i = rng.integers(len(note))
            forza = rng.uniform(0.25, 1.0) ** 1.5
            y = voci[i][int(forza > 0.45)] * forza * (0.85 if i < 5 else 0.55)
            q = centro + rng.normal(0, larga * 0.6)
            for r in range(rng.integers(1, 3)):                                                    # il battacchio rimbalza
                posa(secco, y * 0.55 ** r, (q + r * rng.uniform(0.11, 0.22)) % durata, SR, posti[i])
                posa(spazio, y * 0.55 ** r * 0.45, (q + r * 0.15) % durata, SR, posti[i] * 0.4)
    ir = S.riverbero(SR, caso('santuario'), t60=((500, 1.8), (2000, 1.9), (8000, 0.9)), durata=2.8, anticipo=0.03, cresce=0.05, taglio=400)
    y = secco + S.convolvi(S.ondeggia(spazio, SR, rng), ir, giro=True)
    return S.a_livello(S.filtra(y, SR, ('alto', 500, 0.7), giro=True), SR, -21.1, -3.4, giro=True), SR


def canto():
    """La Selva: il Cantore. Il vento gli passa per la bocca e fa suonare le canne che ha in testa: frasi lunghe e piene d'aria, una quinta sull'altra (re, la,
    mi: stanno bene con la musica di giorno e con quella di notte), due canne gravi che le tengono, e ogni tanto due steli che si toccano."""
    n, secco, spazio = _tela(32)
    rng = caso('canto'); durata = n / SR
    frasi = ((0.4, 0.95, -0.25, [(0.0, 3.4, 're4', 0.62, {'dritta': True}), (3.4, 6.2, 'la4', 0.50, {'porta': 0.5})]),
             (7.4, 0.70, 0.45, [(0.0, 4.6, 'la3', 0.60, {'dritta': True})]),
             (11.4, 0.85, 0.05, [(0.0, 2.2, 'mi4', 0.50, {}), (2.2, 6.0, 're4', 0.66, {'porta': 0.6})]),
             (17.0, 0.55, -0.55, [(0.0, 3.8, 'la4', 0.44, {'dritta': True})]),
             (20.4, 0.95, 0.20, [(0.0, 4.2, 're4', 0.64, {}), (4.2, 6.6, 'mi4', 0.46, {'porta': 0.4})]),
             (26.6, 0.65, -0.35, [(0.0, 4.4, 'la3', 0.58, {'dritta': True})]))
    for quando, forza, lato, note in frasi:
        y, prima = S.flauto([(a, b, hz(x), f, o) for a, b, x, f, o in note], rng, SR, vibrato=9.0, soffio=2.6, prima=0.8, dopo=0.9, respiro=0.05)
        posa(secco, y * forza, (quando - prima) % durata, SR, lato); posa(spazio, y * forza * 0.8, (quando - prima) % durata, SR, -lato * 0.6)
    for f, a, giro in ((hz('re3'), 0.085, [1, 2, 3]), (hz('la2'), 0.10, [1, 3, 4])):                      # le canne gravi: aria che risuona appena
        for c in range(2):
            g = S.onda_lenta(n, SR, rng, giro, 0.0, 1.0)
            secco[c] += a * g * sum(S.rumore(n, SR, rng, lambda x, q=q: np.exp(-0.5 * ((x - f * q) / (1.2 + 0.8 * q)) ** 2)) * w for q, w in ((1, 1.0), (3, 0.35), (5, 0.14)))
    aria = _tappeto(rng, n, 'vinyl_hiss', 0.40)
    secco += 0.020 * aria * S.onda_lenta(n, SR, rng, [1, 2, 3, 5], 0.2, 1.0)
    for quando, f, lato in ((2.1, 410, -0.7), (2.34, 452, -0.6), (12.9, 366, 0.65), (17.5, 505, -0.5), (17.62, 431, -0.45), (28.1, 388, 0.6)):
        y = S.tubo(f, 0.25, rng, SR) * 0.07
        posa(secco, y, quando, SR, lato); posa(spazio, y, quando, SR, lato)
    ir = S.riverbero(SR, caso('radura'), t60=((125, 2.2), (500, 2.3), (2000, 1.7), (8000, 0.6)), durata=3.2, anticipo=0.05, cresce=0.05, taglio=160)
    y = secco * 0.9 + 0.55 * S.convolvi(spazio, ir, giro=True)
    return S.a_livello(S.filtra(y, SR, ('alto', 70, 0.7), giro=True), SR, -20.0, -3.4, giro=True), SR


def canne():
    """La Radura delle Canne Cantanti, dove dorme la Madre: il vento passa sulla bocca di canne grosse un braccio e alte dieci metri. Ogni canna è una colonna d'aria chiusa in
    fondo: suonano solo le armoniche dispari, col soffio che si sente quanto la nota, e quando la folata cresce la canna «salta» alla dodicesima, come un flauto soffiato troppo.
    Sono accordate su re, la, mi come il Cantore all'arrivo, ma due ottave sotto, e una stona di mezzo tono (mi bemolle): è quella che non fa stare tranquilli. Sopra, ogni tanto,
    una frase di flauto; sotto, i flauti appesi alle corde che si toccano, a grappoli, quando passa il vento."""
    n, secco, spazio = _tela(36)
    rng = caso('canne'); durata = n / SR
    folata = S.onda_lenta(n, SR, rng, [1, 2, 3, 5], 0.10, 1.0)
    ritardo = lambda x, k: np.roll(x, int(k * SR))                                      # il vento gira: ogni canna lo sente un po' dopo
    for nota, forza, lato, dopo, giri in (('re2', 1.00, 0.0, 0.0, [1, 2, 5]), ('la2', 0.80, -0.55, 1.4, [1, 3, 4]), ('re3', 0.62, 0.50, 2.6, [2, 3, 5]), ('mi3', 0.46, -0.30, 4.1, [1, 2, 7]),
                                          ('mib3', 0.30, 0.65, 6.3, [1, 4]), ('la3', 0.30, 0.15, 8.0, [2, 3, 7])):
        f = hz(nota)
        g = np.clip(ritardo(folata, dopo), 0, 1) ** 1.2 * S.onda_lenta(n, SR, rng, giri, 0.0, 1.0) ** 1.6
        salta = dolce((g - 0.34) / 0.26)                                                 # da qui la fondamentale cede il posto alla dodicesima
        y = np.zeros(n)
        for q, a, cede in ((1, 1.0, 0.55), (3, 0.34, -1.9), (5, 0.13, -1.2), (7, 0.055, -0.6)):
            larga = 0.55 + 0.012 * f * q
            y += S.rumore(n, SR, rng, lambda x, c=f * q, l=larga: np.exp(-0.5 * ((x - c) / l) ** 2)) * a * np.clip(1.0 - cede * salta, 0.0, None)
        aria = S.rumore(n, SR, rng, S.banda(f * 5, min(f * 22, 5200.0), 0.9)) * 0.42 * g ** 1.3          # il soffio sull'orlo tagliato
        y = (y * (0.02 + 1.6 * g) + aria) * forza
        c = (lato + 1) * np.pi / 4
        secco[0] += y * np.cos(c); secco[1] += y * np.sin(c)
        spazio[0] += 0.5 * y * np.sin(c); spazio[1] += 0.5 * y * np.cos(c)
    secco /= secco.std(); spazio /= spazio.std()
    secco *= 0.115; spazio *= 0.085
    secco += 0.030 * _tappeto(rng, n, 'vinyl_hiss', 0.34) * (0.25 + folata)                                       # e il vento fra le foglie attorno
    for quando, forza, lato, note in ((4.2, 0.62, -0.35, [(0.0, 3.0, 'la3', 0.52, {'dritta': True}), (3.0, 6.4, 're4', 0.56, {'porta': 0.7})]),
                                      (15.0, 0.50, 0.40, [(0.0, 2.4, 'mi4', 0.42, {}), (2.4, 3.6, 'fa4', 0.34, {'porta': 0.3}), (3.6, 7.4, 'mi4', 0.46, {'porta': 0.5})]),
                                      (27.0, 0.58, 0.05, [(0.0, 5.6, 're4', 0.54, {'dritta': True})])):
        y, prima = S.flauto([(a, b, hz(x), f, o) for a, b, x, f, o in note], rng, SR, vibrato=7.0, soffio=3.4, prima=0.9, dopo=1.0, respiro=0.05)
        posa(secco, y * forza * 0.55, (quando - prima) % durata, SR, lato); posa(spazio, y * forza * 0.75, (quando - prima) % durata, SR, -lato * 0.6)
    # i flauti appesi: grappoli dove la folata è forte
    passo = int(0.5 * SR)
    cime = [k for k in range(passo, n - passo, passo) if folata[k] > 0.62 and folata[k] >= folata[k - passo] and folata[k] >= folata[k + passo]] or [int(np.argmax(folata))]
    for k in cime:
        t = k / SR - 0.6
        for _ in range(int(rng.integers(4, 9))):
            y = S.tubo(rng.choice([392, 440, 523, 587, 659, 784]) * rng.uniform(0.985, 1.015), rng.uniform(0.12, 0.34), rng, SR) * rng.uniform(0.03, 0.085)
            lato = rng.uniform(-0.8, 0.8)
            posa(secco, y, t % durata, SR, lato); posa(spazio, y, t % durata, SR, lato)
            t += rng.uniform(0.06, 0.42)
    ir = S.riverbero(SR, caso('radura'), t60=((125, 2.6), (500, 2.5), (2000, 1.7), (8000, 0.6)), durata=3.4, anticipo=0.05, cresce=0.06, taglio=110)
    y = secco * 0.9 + 0.55 * S.convolvi(spazio, ir, giro=True)
    return S.a_livello(S.filtra(y, SR, ('alto', 48, 0.7), giro=True), SR, -20.0, -3.4, giro=True), SR


def ossa():
    """La Distesa: il vento fra le costole del cobra. Le folate di `vento()`, più secche; quando crescono le ossa fischiano appena, cave, e i teli delle
    carovane si gonfiano e sbattono."""
    n, y, _ = _tela(28)
    rng = caso('ossa'); durata = n / SR
    tappeti = [_tappeto(rng, n, 'vinyl_hiss', k) for k in (0.16, 0.24, 0.34, 0.48, 0.66)]
    folata = S.onda_lenta(n, SR, rng, [1, 2, 3, 5, 7], 0.08, 1.0)
    for c in range(2):
        g = np.clip(np.roll(folata, int(c * 0.3 * SR)) * (1 + 0.5 * S.rumore(n, SR, rng, S.banda(0.8, 4.4, 1.0))), 0, 1.3)
        for i, x in enumerate(tappeti):
            y[c] += x[c] * np.sqrt(np.clip(1 - np.abs(0.8 + 1.9 * g - i), 0, 1)) * (0.20 + 0.95 * g ** 1.5)
    for base, giro, lato, forza in ((233.0, [1, 2, 3], -0.45, 0.42), (349.0, [1, 3, 4], 0.5, 0.30)):
        sale = S.onda_lenta(n, SR, rng, giro, 0.0, 1.0)
        fischio = S.bande_mobili(n, SR, rng, base * 2 ** (0.5 * sale * folata), 0.13, folata ** 2.2 * S.onda_lenta(n, SR, rng, giro, 0.0, 1.0), da=120.0, a=1500.0, per_ottava=9)
        fischio *= forza / max(fischio.std() * 3.0, 1e-9)
        y[0] += fischio * np.cos((lato + 1) * np.pi / 4); y[1] += fischio * np.sin((lato + 1) * np.pi / 4)
    y /= y.std()
    for quando, colpi, svelto, forza, lato in ((1.4, 7, 7.5, 0.8, -0.6), (6.2, 11, 9.0, 1.0, 0.3), (11.8, 5, 6.5, 0.6, 0.7), (15.0, 13, 10.0, 1.0, -0.4), (20.4, 8, 8.0, 0.8, 0.5), (24.6, 6, 7.0, 0.6, -0.2)):
        t = quando
        for k in range(colpi):
            f = forza * np.sin(np.pi * (k + 0.6) / colpi) ** 0.8 * rng.uniform(0.45, 1.0)
            m = int(0.16 * SR); q = np.arange(m) / SR
            colpo = S.rumore(m, SR, rng, S.banda(130, 1500, 1.0)) * np.exp(-q / rng.uniform(0.018, 0.040)) + 0.7 * np.sin(2 * np.pi * rng.uniform(74, 104) * q) * np.exp(-q / 0.030)
            posa(y, colpo * f * 1.1, t % durata, SR, lato)
            t += rng.uniform(0.75, 1.3) / svelto
    y = S.filtra(S.filtra(y, SR, ('alto', 90, 0.7), giro=True), SR, ('basso', 2600, 0.5), giro=True)
    return S.a_livello(y, SR, -20.0, -3.4, giro=True), SR


def loti():
    """Il Lago: sotto i due loti di marmo. Ciotole sfiorate che cominciano dal niente e restano a lungo nell'aria, e gocce che cadono dai petali."""
    n, secco, spazio = _tela(30)
    rng = caso('loti'); durata = n / SR
    for quando, nota, forza, lato in ((0.0, 'sol4', 0.9, -0.3), (4.2, 're5', 0.6, 0.4), (8.6, 'do5', 0.7, -0.5), (11.0, 'sol5', 0.32, 0.6), (14.8, 'fa4', 0.9, 0.1), (19.2, 'la4', 0.7, -0.4), (22.0, 'do5', 0.5, 0.5), (25.4, 're5', 0.45, -0.1)):
        y = S.rintocco(hz(nota), 11.0, rng, SR, S.VETRO, t60=8.5, duro=0.10, doppi=0.0022, colpo=0.0)
        t = np.arange(len(y)) / SR; y = y * dolce(np.clip(t / 1.3, 0, 1)) * dolce(np.clip((11.0 - t) / 3.0, 0, 1)) * forza
        posa(secco, y, quando, SR, lato); posa(spazio, y * 0.6, quando, SR, -lato)
    for _ in range(26):
        y = S.bolla(rng.uniform(620, 1900), rng, SR) * rng.uniform(0.05, 0.22) ** 1.2; q = rng.uniform(0, durata); lato = rng.uniform(-0.8, 0.8)
        posa(secco, y, q, SR, lato); posa(spazio, y * 1.4, q, SR, lato)
    ir = S.riverbero(SR, caso('acqua ferma'), t60=((125, 2.2), (500, 2.8), (2000, 2.4), (8000, 1.0)), durata=3.6, anticipo=0.03, cresce=0.05, taglio=200)
    y = secco * 0.75 + 0.75 * S.convolvi(S.ondeggia(spazio, SR, rng), ir, giro=True)
    return S.a_livello(S.filtra(y, SR, ('alto', 160, 0.7), giro=True), SR, -21.0, -3.4, giro=True), SR


def sotterraneo():
    """L'aria ferma della Cripta: un vento lontanissimo che va e viene nelle gallerie, un filo d'aria umida, e tre note bassissime della pietra."""
    n, y, _ = _tela(22)
    rng = caso('sotterraneo')
    soffio, aria = _tappeto(rng, n, 'vinyl_hiss', 0.13), _tappeto(rng, n, 'ambi_sauna', 0.58)
    vento_ = [_tappeto(rng, n, 'vinyl_hiss', k) for k in (0.10, 0.16, 0.24)]
    for c in range(2):
        g = S.onda_lenta(n, SR, rng, [1, 2, 3, 5], 0.12, 1.0)
        y[c] += 0.142 * soffio[c] * (0.25 + 0.75 * g) + 0.045 * aria[c] * (0.4 + 0.6 * g)
        for i, x in enumerate(vento_):
            y[c] += 0.268 * x[c] * np.sqrt(np.clip(1 - np.abs(2.2 * g - i), 0, 1))
        for f, a in ((73.42, 0.75), (110.0, 0.55), (146.83, 0.22)):                              # la galleria che risuona
            y[c] += 0.113 * S.rumore(n, SR, rng, lambda x, f=f: np.exp(-0.5 * ((x - f) / 0.9) ** 2)) * a * S.onda_lenta(n, SR, rng, [1, 2, 4], 0.3, 1.0)
    y = S.filtra(S.filtra(y, SR, ('alto', 38, 0.7), giro=True), SR, ('basso', 965, 0.6), giro=True)
    return S.a_livello(y, SR, -17.7, -3.4, giro=True), SR


def fornace():
    """La Forgia: un fuoco grande che respira coi mantici e scoppietta fitto, il ronzio del metallo, qualche bolla di lava sotto. Il rombo solo,
    com'era prima, sembrava un temporale: sono gli schiocchi (cinquantotto al secondo) a dire che brucia."""
    n, y, _ = _tela(16)
    rng = caso('fornace')
    t = np.arange(n) / n
    respiro = 0.5 + 0.5 * np.sin(2 * np.pi * (3 * t + 0.10 * np.sin(2 * np.pi * t)))              # tre mantici a giro
    soffio = _tappeto(rng, n, 'vinyl_hiss', 0.64)
    for c in range(2):
        y[c] += 0.162 * S.filtra(np.tanh(2.3 * S.rumore(n, SR, rng, S.banda(40, 100, 0.5))), SR, ('alto', 25, 0.7), giro=True) * (0.6 + 0.8 * respiro)
        sbuffi = np.clip(S.rumore(n, SR, rng, S.banda(0.3, 13, 1.0)) * 0.5 + 0.5, 0, 2.2) ** 1.27
        y[c] += 0.0031 * S.rumore(n, SR, rng, S.banda(890, 11000, 1.2)) * sbuffi / sbuffi.mean()
        y[c] += 0.056 * S.rumore(n, SR, rng, S.banda(100, 287, 0.8)) * np.clip(1.0 + 0.9 * S.rumore(n, SR, rng, S.banda(3, 23.5, 1.0)), 0.1, 3.0) * (0.6 + 0.8 * respiro)
        y[c] += 0.045 * soffio[c] * (0.25 + 0.95 * respiro ** 1.5)
    schiocchi = []
    for _ in range(26):
        spento, f = 0.0013 * 2.0 ** rng.uniform(0, 1.2), 2508.0 * 2.0 ** rng.uniform(0, 1.0)
        a = np.arange(int(spento * 5 * SR)) / SR
        x = S.rumore(len(a), SR, rng, S.banda(f * 0.42, min(f * 2.38, 15000), 0.6)) * np.exp(-a / spento) * dolce(a / 0.0003)
        schiocchi.append(x / np.abs(x).max())
    y += _gocce(n, rng, 58, schiocchi) * 0.18
    for k, a in ((1, .30), (2, .34), (3, .16), (4, .07)):                                          # il ronzio: giri interi
        y += 0.049 * a * np.sin(2 * np.pi * round(46.25 * k * n / SR) * t + rng.uniform(0, 6.28)) * (0.8 + 0.2 * respiro)
    for _ in range(int(n / SR * 1.2)):
        posa(y, S.bolla(rng.uniform(75, 210), rng, SR, smorza=rng.uniform(11, 26), sale=rng.uniform(0.15, 0.4)) * rng.uniform(0.03, 0.10), rng.uniform(0, n / SR), SR, rng.uniform(-0.7, 0.7))
    y = S.filtra(y, SR, ('alto', 38, 0.7), giro=True)
    return S.a_livello(y, SR, -15.8, -3.4, giro=True), SR


# ------------------------------------------------------------------ versi (una volta, con lo spazio attorno)
def _verso(secco, livello, ir, manda, distanza=None, coda=0.6, sr=SR):
    """Mette il verso nel suo spazio, lo porta al livello voluto (il massimo percepito su 0,4 s) e lo lascia spegnere."""
    y = np.atleast_2d(secco)
    if y.shape[0] == 1:
        y = np.repeat(y, 2, axis=0)
    if distanza:
        y = S.filtra(y, sr, ('basso', distanza, 0.6))
    y = y + S.convolvi(S.ondeggia(y, sr, caso('verso'), 0.0007, 0.8), ir)[:, :y.shape[1]] * db(manda)
    y = S.filtra(y, sr, ('alto', 45, 0.7))
    m = y.shape[1]
    y = y * dolce((m - np.arange(m)) / (coda * sr))
    return S.limita(y * db(livello - S.lufs(y, sr, True)[1]), -3.4, sr), sr


def goccia():
    """Una goccia nella pozza, e un'altra più piccola dietro: la caverna risponde. Il corpo sono due registrazioni (il «plop» di sonic-pi e le bolle di
    Fluid) con appena un filo di nota: solo calcolata, con quell'eco, era un sonar."""
    rng = caso('goccia')
    y = np.zeros((2, int(2.9 * SR)))
    plop, bolle = (x / np.abs(x).max() for x in (M.ricampiona(M.mono(M.registrato('elec_plip')), M.SR, SR), M.ricampiona(M.effetto('bubbles'), M.SR, SR)))
    for q, r, forza, lato in ((0.02, 1.0, 1.0, -0.15), (0.094, 1.46, .20, -0.1), (0.81, 1.27, .50, 0.2), (0.884, 1.9, .10, 0.2)):
        f = 548 * r
        posa(y, S.bolla(f, rng, SR, smorza=(20 + f / 75) * 1.22, sale=0.45) * forza * 0.27, q, SR, lato)
        x = bolle[int(0.42 * len(bolle)):]
        i = np.arange(int(0.204 * SR)) * 2.32 * r ** 0.5
        i = i[i < len(x) - 1]
        u = np.arange(len(i)) / len(i)
        posa(y, np.interp(i, np.arange(len(x)), x) * np.sin(np.pi * u) ** 0.4 * np.exp(-3.0 * u) * forza * 0.69, q + 0.004, SR, lato)
        posa(y, plop * forza, q, SR, lato)
        k = int(0.03 * SR)
        posa(y, S.rumore(k, SR, rng, S.banda(3850, 13475, 1)) * np.exp(-np.arange(k) / (0.002 * SR)) * 0.31 * forza, q, SR, lato)
    ir = S.riverbero(SR, caso('caverna'), t60=((125, 1.6), (500, 2.0), (2000, 1.6), (8000, 0.7)), durata=2.6, anticipo=0.05, cresce=0.02, taglio=250)
    return _verso(y, -21.9, ir, -19.0, coda=1.2)


def incudine():
    """L'incudine in fondo alla Forgia: tre martellate, la seconda e la terza un poco più leggere. È lo stesso acciaio della finestra del fabbro
    (`_incudine` di creature.py: una campanella vera riletta più lenta), con davanti tutta la sala."""
    rng = caso('martello')
    y = np.zeros(int(3.4 * M.SR))
    for q, g in ((0.0, 0.0), (0.74, -1.0), (1.31, -2.5)):
        k = 0.677 * rng.uniform(0.985, 1.015)
        m = int(0.65 * M.SR)
        canta = M.rilegge('perc_bell', 0.0, np.full(m, k)) * dolce((m - np.arange(m)) / (0.05 * M.SR))
        a = M.somma(1.4, (canta, 0, 0), (M.piastra(rng, 1550, 0.6, 0.10, 15, 0.6, 0.85), 0, -9.5), (M.botta(rng, 900, 8000, 0.004, 0.05), 0, -10.8), (M.tonfo(210, 95, 0.03, 0.02, 1.5, 0.3), 0, -9.8))
        i = int(q * M.SR)
        m = min(len(a), len(y) - i)
        y[i:i + m] += a[:m] * db(g)
    ir = S.riverbero(SR, caso('forgia'), t60=((125, 2.6), (500, 2.4), (2000, 1.9), (8000, 0.8)), durata=3.0, anticipo=0.05, cresce=0.03, taglio=180)
    return _verso(M.ricampiona(y, M.SR, SR), -21.5, ir, -9.5, distanza=10000, coda=1.0)


def _voce(f0, forza, formanti, rng, soffio=0.05, pendio=1.35, armoniche=26):
    """Una gola: armoniche di `f0` (curva in Hz) pesate dalle cavità della bocca (`formanti` = [(Hz, larghezza, forza)], anche
    curve), più il fiato."""
    n = len(f0)
    fase = 2 * np.pi * np.cumsum(f0) / SR
    y = np.zeros(n)
    for k in range(1, armoniche + 1):
        f = k * f0
        if f.max() > SR * 0.45:
            break
        peso = sum(a / (1.0 + ((f - c) / b) ** 2) for c, b, a in formanti)
        y += np.sin(k * fase + rng.uniform(0, 6.28)) * peso / k ** pendio
    c0 = np.broadcast_to(formanti[0][0], n)
    fiato = S.bande_mobili(n, SR, rng, c0 * 1.3, 0.6, np.ones(n), 150, 6000)
    return (y / np.abs(y).max() + fiato * soffio) * forza


def lamento():
    """Un lamento in fondo alle catacombe: una voce che sale appena, trema e si perde."""
    rng = caso('lamento')
    n = int(5.6 * SR)
    t = np.arange(n) / SR
    f0 = 168.0 + 40.0 * np.sin(np.pi * np.clip(t / 3.4, 0, 1)) ** 1.4 - 16.0 * dolce((t - 2.4) / 1.4)
    f0 = f0 * 2.0 ** ((26.0 * np.sin(2 * np.pi * 4.6 * t) * dolce((t - 0.7) / 1.2) + 12.0 * S.rumore(n, SR, rng, lambda f: 1 / (1 + (f / 1.5) ** 3))) / 1200)
    forza = dolce(t / 0.9) * (1.0 - dolce((t - 2.3) / 1.6)) * (1.0 + 0.12 * S.rumore(n, SR, rng, S.banda(3, 9)))
    apre = np.sin(np.pi * np.clip(t / 3.6, 0, 1))
    voce = _voce(f0, forza, [(330.0 + 190.0 * apre, 90.0, 1.0), (760.0 + 240.0 * apre, 110.0, .45), (2350.0, 200.0, .10)], rng, soffio=0.055)
    ir = S.riverbero(SR, caso('catacombe'), t60=((125, 3.0), (500, 3.4), (2000, 2.2), (8000, 0.7)), durata=4.5, anticipo=0.05, cresce=0.10, taglio=160)
    return _verso(voce, -19.4, ir, -3.0, distanza=2600, coda=1.4)


def gufo():
    """Il gufo: uno, due brevi, due lunghi. Calcolato era un theremin: adesso è una cuíca (il tamburo che si strofina, MuseScore General), riletta
    a metà velocità e senza niente sopra i settecento Hz."""
    rng = caso('gufo')
    y = np.zeros((2, int(4.1 * M.SR)))
    for q, lungo, forza in ((0.03, 0.39, 0.7), (0.69, 0.17, 0.6), (0.98, 0.17, 0.7), (1.29, 0.59, 1.0), (2.32, 0.52, 0.8)):
        posa(y, M.verso(rng, 'b_78', lungo, 0.384, 0.576, 0.392, 0.631, 0.56, att=0.032, tiene=0.447, sat=0.21, scuro=710, incerta=0.009) * forza, q, M.SR, 0.0)
    ir = S.riverbero(M.SR, caso('bosco'), t60=((125, 1.4), (500, 1.9), (2000, 1.3), (8000, 0.5)), durata=2.8, anticipo=0.12, cresce=0.09, taglio=140)
    return _verso(y, -10.6, ir, -18.8, coda=1.1, sr=M.SR)


def _ululato(rng, lungo, cima, base, salita, rompe, coda, trema, a2, a4, raspa, sale=0.11, cala=0.17):
    """La gola di un lupo: la nota parte a `base` volte la `cima`, sale in due gradini (si rompe a `rompe` della salita), resta quasi ferma e in
    fondo scivola a `coda` volte. Quasi tutto sta nelle prime due armoniche: con di più diventa una sirena, con di meno un fischio."""
    n = int(lungo * SR)
    u = np.arange(n) / n
    lento = lambda freq: S.rumore(n, SR, rng, lambda f: 1 / (1 + (f / freq) ** 3))
    s, b = salita / lungo, base * 1.12
    f0 = cima * np.exp(np.interp(u, [0, s * rompe, s * rompe + 0.02, s, 0.5 + s / 2, 0.80, 1], np.log([base, b, (b + 1) / 2, 1.0, 0.975, 0.992, coda])))
    k = int(0.045 * SR)
    w = np.hanning(2 * k + 1)
    f0 = np.convolve(np.pad(f0, k, mode='edge'), w / w.sum(), 'valid') * 2.0 ** ((trema * lento(2.0) + 8.5 * lento(14)) / 1200)
    fase, apre = 2 * np.pi * np.cumsum(f0) / SR, np.interp(u, [0, s, 0.6, 1], [0.5, 1.2, 1, 0.4])
    y = np.sin(fase) + a2 * apre * np.sin(2 * fase + rng.uniform(0, 6)) + a4 * apre ** 2 * (np.sin(4 * fase + rng.uniform(0, 6)) + 0.3 * np.sin(5 * fase))
    y = y + 0.012 * S.bande_mobili(n, SR, rng, f0 * 1.8, 0.8, np.ones(n), 150, 7000)
    y = y * np.clip(1 + raspa * S.rumore(n, SR, rng, S.banda(28, 80, 1.0)) * np.interp(u, [0, s, 0.5, 0.85, 1], [1, 0.7, 0.2, 0.4, 1]), 0.1, 3)
    return y * np.interp(u, [0, sale, sale + 0.05, 1 - cala, 1], [0, 0.9, 1, 0.75, 0]) ** 1.3 * (1 + 0.12 * lento(5))


def lupo():
    """Il lupo sulla cresta: l'ululato sale, si rompe, resta sospeso, ricade; un altro, più vecchio e più in basso, gli risponde da lontano.
    Prima era una sirena: i numeri di adesso li ha scelti l'orecchio artificiale fra un migliaio."""
    rng = caso('lupo 10')                                                      # (la migliore di dodici prese)
    y = np.zeros((2, int(6.4 * SR)))
    posa(y, _ululato(rng, 2.77, 621.0, 0.593, 0.544, 0.284, 0.631, 27.6, 0.43, 0.13, 0.2), 0.02, SR, -0.2)
    lontano = _ululato(rng, 2.67, 388.0, 0.65, 0.85, 0.48, 0.79, 28.5, 0.78, 0.19, 0.37, 0.08, 0.18)
    posa(y, S.filtra(lontano, SR, ('basso', 1000, 0.6)) * db(-13), 2.3, SR, 0.55)
    ir = S.riverbero(SR, caso('monti'), t60=((125, 1.8), (500, 2.4), (2000, 1.6), (8000, 0.5)), durata=3.0, anticipo=0.12, cresce=0.10, taglio=200)
    return _verso(y, -12.8, ir, -16.5, distanza=1700, coda=1.0)


def campana():
    """La campana del borgo: bronzo grande battuto da un tronco. La nota grave resta e pulsa piano, le altre se ne vanno."""
    rng = caso('campana')
    n = int(8.5 * SR)
    t = np.arange(n) / SR
    y = np.zeros((2, n))
    for r, a, t6, batte in ((1.0, 1.0, 9.0, 0.38), (2.005, .62, 6.5, 0.66), (2.70, .50, 4.6, 1.1), (4.02, .34, 3.2, 1.7), (5.43, .20, 2.2, 2.4), (6.98, .12, 1.5, 3.1), (9.1, .06, 0.9, 4.0)):
        f = 196.0 / 2.005 * r                                  # la seconda parziale è il sol di prima (196 Hz)
        for c in range(2):
            fa = rng.uniform(0, 6.28)
            y[c] += a * np.exp(-6.908 * t / t6) * (0.60 * np.sin(2 * np.pi * (f - batte * 0.4) * t + fa) + 0.40 * np.sin(2 * np.pi * (f + batte * 0.6) * t + fa + c * 0.9))
    k = int(0.16 * SR)
    y[:, :k] += S.rumore(k, SR, rng, S.banda(70, 700, 1.0)) * np.exp(-np.arange(k) / (0.020 * SR)) * 0.9
    y *= dolce(t / 0.004)
    ir = S.riverbero(SR, caso('valle'), t60=((125, 2.4), (500, 2.4), (2000, 1.6), (8000, 0.6)), durata=3.2, anticipo=0.07, cresce=0.06, taglio=300)
    return _verso(y, -12.3, ir, -9.0, distanza=5000, coda=2.6)
