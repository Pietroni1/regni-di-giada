"""I fondi ad anello e i versi del mondo di gioco (li suona godot/script/ambiente_sonoro.gd): vento, pioggia, grilli, fuoco,
campanelle, sotterraneo, fornace; goccia, martello, lamento, gufo, lupo, campana.
Prima li calcolava il gioco a ogni ingresso: stesse idee e stessa intensità percepita (i volumi nel gioco non cambiano), ma
in stereo, più lunghi (l'orecchio riconosce presto un giro corto) e con lo spazio attorno."""
import numpy as np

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
def vento():
    """Folate che si alzano e si posano: quando il vento cresce sale anche di tono, e fischia un poco fra le cose."""
    n, y, _ = _tela(16)
    rng = caso('vento')
    folata = S.onda_lenta(n, SR, rng, [1, 2, 3, 5, 7, 11], 0.10, 1.0)
    for c in range(2):
        g = np.clip(np.roll(folata, int(c * 0.35 * SR)) * S.onda_lenta(n, SR, rng, [3, 5, 9, 13], 0.75, 1.1), 0, 1.1)
        y[c] += S.bande_mobili(n, SR, rng, 170.0 * 2.0 ** (1.5 * g), 0.95, 0.25 + 0.95 * g ** 1.4, 60, 6000)
        for f0, k in ((520.0, 0.62), (790.0, 0.40)):
            y[c] += S.bande_mobili(n, SR, rng, f0 * 2.0 ** (0.55 * (g - 0.5) + 0.12 * S.onda_lenta(n, SR, rng, [4, 7, 11], -1, 1)), 0.11, k * g ** 2.6, 250, 2500, 9)
    y = S.filtra(y, SR, ('alto', 42, 0.7), giro=True)
    return S.a_livello(y, SR, -16.3, -3.4, giro=True), SR


def pioggia():
    """Migliaia di gocce: il fruscio lontano, il ticchettio vicino sulle foglie e le bolle nelle pozze."""
    n, y, _ = _tela(12)
    rng = caso('pioggia')
    for c in range(2):
        y[c] += S.rumore(n, SR, rng, lambda f: S.banda(350, 13500, 1.6)(f) * S.pendenza(-2.2)(f)) * 0.050 * S.onda_lenta(n, SR, rng, [2, 3, 5, 8], 0.86, 1.0)
    foglie = []
    for _ in range(14):
        k = int(rng.uniform(0.0016, 0.0050) * SR)
        f = 1500.0 * 2.0 ** rng.uniform(0, 2.5)
        foglie.append(S.rumore(k * 4, SR, rng, S.banda(f * 0.7, min(f * 1.5, 14500), 0.6)) * np.exp(-np.arange(k * 4) / k) * dolce(np.arange(k * 4) / 6.0))
    y += _gocce(n, rng, 1500, foglie) * 0.045
    pozze = [S.bolla(900.0 * 2.0 ** rng.uniform(0, 2.0), rng, SR, sale=rng.uniform(0.05, 0.2)) for _ in range(16)]
    y += _gocce(n, rng, 130, pozze) * 0.060
    y = S.filtra(y, SR, ('alto', 140, 0.6), giro=True)
    return S.a_livello(y, SR, -12.0, -3.4, giro=True), SR


def grilli():
    """Un prato di notte: tre grilli vicini e quattro lontani, ognuno con la sua nota, il suo passo e le sue pause."""
    n, secco, spazio = _tela(18)
    rng = caso('grilli')
    durata = n / SR
    for i, (f, forza, battiti) in enumerate(((4080, 1.0, 3), (4620, .72, 4), (4310, .50, 3), (4880, .30, 4), (3850, .24, 3), (4470, .20, 5), (5150, .13, 4))):
        lato, passo, ala = rng.uniform(-0.9, 0.9), rng.uniform(0.52, 1.05), rng.uniform(0.030, 0.038)
        t, canta = rng.uniform(0, passo), rng.uniform(2.5, 6.0)
        while t < durata - 0.25:
            for k in range(battiti):
                m = int(ala * 0.62 * SR)
                u = np.arange(m) / m
                y = np.sin(2 * np.pi * f * (1.0 - 0.014 * u) * np.arange(m) / SR) * np.sin(np.pi * u ** 0.8) ** 1.4
                y *= 1.0 + 0.22 * np.sin(2 * np.pi * 390.0 * np.arange(m) / SR)                    # i denti della lima
                forte = forza * (0.6 + 0.4 * (k + 1) / battiti) * rng.uniform(0.9, 1.05)
                posa(secco, y * forte, t + k * ala, SR, lato)
                posa(spazio, y * forte ** 0.6 * 0.30, t + k * ala, SR, lato * 0.4)
            t += passo * rng.uniform(0.95, 1.06)
            canta -= passo
            if canta < 0:                                                                        # tace un poco e riprende
                t += rng.uniform(0.6, 2.4)
                canta = rng.uniform(2.5, 6.5)
    ir = S.riverbero(SR, caso('prato'), t60=((500, .7), (2000, .8), (8000, .45)), durata=1.2, anticipo=0.03, cresce=0.05, taglio=900)
    y = S.filtra(secco + S.convolvi(spazio, ir, giro=True), SR, ('alto', 900, 0.7), giro=True)
    return S.a_livello(y, SR, -16.2, -3.4, giro=True), SR


def fuoco():
    """Il falò: il soffio delle fiamme che trema, il crepitio fitto e ogni tanto un ceppo che scoppia."""
    n, y, _ = _tela(15)
    rng = caso('fuoco')
    for c in range(2):
        trema = np.clip(1.0 + 0.30 * S.rumore(n, SR, rng, lambda f: S.banda(1.5, 11, 1.0)(f)), 0.2, 2.2)
        y[c] += S.rumore(n, SR, rng, lambda f: S.banda(65, 1500, 2.2)(f) * S.pendenza(-4.5, 200)(f)) * 0.070 * trema * S.onda_lenta(n, SR, rng, [1, 2, 4, 7], 0.6, 1.0)
        y[c] += S.rumore(n, SR, rng, S.banda(1800, 9000, 1.5)) * 0.0050 * trema ** 2
    schiocchi = []
    for _ in range(18):
        k = max(8, int(rng.uniform(0.0004, 0.0024) * SR))
        f = 1100.0 * 2.0 ** rng.uniform(0, 2.7)
        schiocchi.append(S.rumore(k * 6, SR, rng, S.banda(f * 0.6, min(f * 1.8, 14500), 0.7)) * np.exp(-np.arange(k * 6) / k) * dolce(np.arange(k * 6) / 3.0))
    # il crepitio viene a grappoli
    t = 0.0
    while t < n / SR:
        k = 1 + rng.poisson(rng.choice([0.6, 5.0], p=[0.7, 0.3]))
        lato = rng.uniform(-0.6, 0.6)
        for _ in range(k):
            posa(y, schiocchi[rng.integers(18)] * min(0.10 + rng.pareto(1.9) * 0.10, 1.0) * 0.42, t + rng.exponential(0.045), SR, np.clip(lato + rng.normal(0, .2), -1, 1))
        t += rng.exponential(0.13)
    for t in (1.7, 4.9, 8.2, 10.1, 13.6):                                                         # i ceppi
        k = int(0.09 * SR)
        a = np.arange(k) / SR
        colpo = S.rumore(k, SR, rng, S.banda(700, 6000, 1.0)) * np.exp(-a / 0.006) + 1.4 * np.sin(2 * np.pi * rng.uniform(260, 420) * a) * np.exp(-a / 0.017)
        posa(y, colpo * rng.uniform(0.22, 0.40) * dolce(a / 0.0003), t + rng.uniform(-0.4, 0.4), SR, rng.uniform(-0.5, 0.5))
    y = S.filtra(y, SR, ('alto', 55, 0.7), giro=True)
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


def sotterraneo():
    """L'aria ferma della Cripta: un soffio cupo che va e viene nelle gallerie e due note bassissime della pietra."""
    n, y, _ = _tela(22)
    rng = caso('sotterraneo')
    for c in range(2):
        g = S.onda_lenta(n, SR, rng, [1, 2, 3, 5], 0.12, 1.0)
        y[c] += S.bande_mobili(n, SR, rng, 105.0 * 2.0 ** (0.9 * g), 0.75, 0.22 + 0.78 * g, 45, 1200)
        y[c] += S.bande_mobili(n, SR, rng, 430.0 * 2.0 ** (0.5 * S.onda_lenta(n, SR, rng, [2, 3, 7], -1, 1)), 0.22, 0.16 * g ** 2, 180, 1600, 6)
        for f, a in ((73.42, 0.75), (110.0, 0.55), (146.83, 0.22)):                              # la galleria che risuona
            y[c] += S.rumore(n, SR, rng, lambda x, f=f: np.exp(-0.5 * ((x - f) / 0.9) ** 2)) * a * S.onda_lenta(n, SR, rng, [1, 2, 4], 0.3, 1.0)
        y[c] += S.rumore(n, SR, rng, S.banda(900, 3200, 1.5)) * 0.012 * g
    y = S.filtra(y, SR, ('alto', 38, 0.7), giro=True)
    return S.a_livello(y, SR, -17.7, -3.4, giro=True), SR


def fornace():
    """La Forgia: il rombo del fuoco che respira coi mantici, il ronzio del metallo e la lava che gorgoglia sotto."""
    n, y, _ = _tela(16)
    rng = caso('fornace')
    t = np.arange(n) / n
    respiro = 0.5 + 0.5 * np.sin(2 * np.pi * (3 * t + 0.10 * np.sin(2 * np.pi * t)))              # tre mantici a giro
    for c in range(2):
        trema = np.clip(1.0 + 0.22 * S.rumore(n, SR, rng, S.banda(3, 15, 1.0)), 0.3, 2.0)
        y[c] += S.bande_mobili(n, SR, rng, 120.0 * 2.0 ** (0.8 * respiro), 0.95, (0.55 + 0.45 * respiro) * trema, 45, 3000)
        y[c] += S.rumore(n, SR, rng, S.banda(1300, 6000, 1.6)) * 0.030 * respiro ** 2 * trema
    for k, a in ((1, .30), (2, .34), (3, .16), (4, .07)):                                          # il ronzio: giri interi
        giri = round(46.25 * k * n / SR)
        y += a * np.sin(2 * np.pi * giri * t + rng.uniform(0, 6.28)) * (0.8 + 0.2 * respiro)
    for _ in range(int(n / SR * 3.2)):
        f = rng.uniform(75, 210)
        posa(y, S.bolla(f, rng, SR, smorza=rng.uniform(11, 26), sale=rng.uniform(0.15, 0.4)) * rng.uniform(0.25, 1.0), rng.uniform(0, n / SR), SR, rng.uniform(-0.7, 0.7))
    y = S.filtra(y, SR, ('alto', 38, 0.7), giro=True)
    return S.a_livello(y, SR, -15.8, -3.4, giro=True), SR


# ------------------------------------------------------------------ versi (una volta, con lo spazio attorno)
def _verso(secco, livello, ir, manda, distanza=None, coda=0.6):
    """Mette il verso nel suo spazio, lo porta al livello voluto (il massimo percepito su 0,4 s) e lo lascia spegnere."""
    y = np.atleast_2d(secco)
    if y.shape[0] == 1:
        y = np.repeat(y, 2, axis=0)
    if distanza:
        y = S.filtra(y, SR, ('basso', distanza, 0.6))
    y = y + S.convolvi(S.ondeggia(y, SR, caso('verso'), 0.0007, 0.8), ir)[:, :y.shape[1]] * db(manda)
    y = S.filtra(y, SR, ('alto', 45, 0.7))
    m = y.shape[1]
    y = y * dolce((m - np.arange(m)) / (coda * SR))
    return S.limita(y * db(livello - S.lufs(y, SR, True)[1]), -3.4, SR), SR


def goccia():
    """Una goccia nella pozza, e un'altra più piccola dietro: la caverna risponde."""
    rng = caso('goccia')
    y = np.zeros((2, int(2.9 * SR)))
    for q, f, forza, lato in ((0.02, 1010, 1.0, -0.15), (0.055, 1480, .35, -0.1), (0.66, 1290, .42, 0.2), (0.69, 1900, .14, 0.2)):
        posa(y, S.bolla(f, rng, SR, smorza=20 + f / 75, sale=0.10) * forza, q, SR, lato)
        k = int(0.004 * SR)
        posa(y, S.rumore(k, SR, rng, S.banda(2500, 9000, 1)) * np.exp(-np.arange(k) / (0.0008 * SR)) * 0.05 * forza, q - 0.004, SR, lato)
    ir = S.riverbero(SR, caso('caverna'), t60=((125, 2.0), (500, 2.6), (2000, 2.0), (8000, 0.8)), durata=2.8, anticipo=0.06, cresce=0.02, taglio=250)
    return _verso(y, -21.9, ir, -9.0, coda=1.2)


def martello():
    """L'incudine in fondo alla Forgia: un colpo pieno e il rimbalzo."""
    rng = caso('martello')
    y = np.zeros(int(3.2 * SR))
    modi = [(1.0, .8), (1.886, 1.0), (2.992, .62), (4.18, .34), (5.63, .18)]
    for q, forza in ((0.0, 1.0), (0.34, 0.45), (0.47, 0.13)):
        a = S.rintocco(1310.0, 1.6, rng, SR, modi, t60=1.5, duro=0.55 + 0.4 * forza, doppi=0.0022, colpo=0.0)
        k = int(0.03 * SR)
        a[:k] += S.rumore(k, SR, rng, S.banda(500, 9000, 1)) * np.exp(-np.arange(k) / (0.0022 * SR)) * 0.5
        a[:k] += np.sin(2 * np.pi * 190 * np.arange(k) / SR) * np.exp(-np.arange(k) / (0.010 * SR)) * 0.6
        i = int(q * SR)
        y[i:i + len(a)] += a * forza
    ir = S.riverbero(SR, caso('forgia'), t60=((125, 2.6), (500, 2.4), (2000, 1.9), (8000, 0.8)), durata=3.0, anticipo=0.05, cresce=0.03, taglio=180)
    return _verso(y, -21.5, ir, -3.0, distanza=5200, coda=1.2)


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
    """Il gufo: un richiamo breve e uno lungo, più basso, con l'eco del bosco."""
    rng = caso('gufo')
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for q, lungo, f, forza, trema in ((0.02, 0.34, 392.0, .85, 0.0), (0.56, 0.17, 370.0, .55, 0.0), (0.80, 0.78, 349.2, 1.0, 0.16)):
        u = np.clip((t - q) / lungo, 0, 1)
        env = np.sin(np.pi * u ** 0.75) ** 0.9 * (1.0 - trema * (0.5 + 0.5 * np.sin(2 * np.pi * 11.0 * (t - q))) * dolce((u - 0.45) / 0.3))
        f0 = f * (0.955 + 0.045 * np.sin(np.pi * np.clip(u, 0, 1) ** 0.6))
        fase = 2 * np.pi * np.cumsum(f0) / SR
        nota = np.sin(fase) + 0.11 * np.sin(2 * fase + 0.5) + 0.05 * np.sin(3 * fase)
        soffio = S.rumore(n, SR, rng, S.banda(f * 0.8, f * 1.9, 0.7)) * 0.035
        y += (nota + soffio) * env * forza
    ir = S.riverbero(SR, caso('bosco'), t60=((125, 1.0), (500, 1.5), (2000, 1.1), (8000, 0.4)), durata=2.2, anticipo=0.09, cresce=0.07, taglio=180)
    return _verso(y, -10.6, ir, -14.0, coda=0.9)


def lupo():
    """Il lupo sulla cresta: l'ululato sale, resta sospeso, ricade; un altro gli risponde da più lontano."""
    rng = caso('lupo')
    n = int(6.0 * SR)
    t = np.arange(n) / SR
    y = np.zeros((2, n))
    for q, scala, forza, lato, lungo, cupo in ((0.0, 1.0, 1.0, -0.2, 3.3, 3600), (2.3, 1.19, 0.26, 0.55, 2.7, 1500)):
        u = (t - q) / lungo
        f0 = scala * np.interp(u, [0, .07, .17, .30, .62, .82, 1.0], [285, 330, 455, 528, 520, 470, 372])
        k = int(0.09 * SR)
        f0 = np.convolve(np.pad(f0, k, mode='edge'), np.hanning(2 * k + 1) / np.hanning(2 * k + 1).sum(), 'valid')
        f0 = f0 * 2.0 ** ((10.0 * np.sin(2 * np.pi * 5.3 * t + q) * dolce((u - 0.35) / 0.3) + 13.0 * S.rumore(n, SR, rng, lambda f: 1 / (1 + (f / 2.0) ** 3))) / 1200)
        env = dolce(u / 0.12) * (1.0 - dolce((u - 0.66) / 0.34)) * (u > 0)
        bocca = np.interp(u, [0, .2, .5, 1.0], [520, 760, 700, 430])
        voce = _voce(f0, env, [(bocca, 190.0, 1.0), (1180.0, 220.0, .55), (2500.0, 330.0, .12)], rng, soffio=0.05, pendio=1.15, armoniche=14)
        posa(y, S.filtra(voce, SR, ('basso', cupo, 0.6)) * forza, 0.0, SR, lato)
    ir = S.riverbero(SR, caso('monti'), t60=((125, 1.8), (500, 2.4), (2000, 1.6), (8000, 0.5)), durata=3.0, anticipo=0.12, cresce=0.10, taglio=200)
    return _verso(y, -12.8, ir, -10.0, coda=1.3)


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
