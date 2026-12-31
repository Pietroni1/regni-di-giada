"""I suoni della soglia dei Regni oltre al tema: il lago di notte (anello), il varco e i tocchi dell'interfaccia.
Campanelle, giada e corde stanno sulla scala del tema (re fa sol la do, più il mi): qualunque nota capiti sopra la musica
ci sta bene."""
import numpy as np

import sintesi as S
from sintesi import caso, db, dolce, hz, posa

SR_LAGO = 32000
SR_VARCO = 44100
SR_UI = 32000


# ------------------------------------------------------------------ il lago di notte
def lago():
    """Trentasei secondi ad anello: acqua calma contro la pietra, un filo di vento, due grilli lontani, tre campanelle."""
    sr, durata = SR_LAGO, 36.0
    n = int(sr * durata)
    rng = caso('ambiente soglia')
    secco, spazio = np.zeros((2, n)), np.zeros((2, n))

    # le onde: arrivano a intervalli disuguali, quasi tutte piccole; ognuna si alza piano, tocca la pietra e si ritira. Quasi
    # niente rumore e poca voce fra 300 e 1000 Hz, dove canta il tema: il fruscio lo fa il gocciolio minuto, più in alto
    quando, t = [], 0.6
    while t < durata - 1.6:
        quando.append(t)
        t += 1.3 + 4.6 * rng.beta(1.2, 1.9)
    onde = np.zeros((2, n))
    for t in quando:
        forza, lato = 0.34 + 0.56 * rng.beta(1.3, 2.4), rng.uniform(-0.8, 0.8)
        lunga = rng.uniform(1.7, 3.4)
        m = int(lunga * sr)
        u = np.arange(m) / m
        picco = rng.uniform(0.26, 0.46)
        env = np.where(u < picco, dolce(u / picco) ** 1.4, np.exp(-(u - picco) * 4.2) * dolce((1 - u) / 0.3))
        centro = 900.0 * 2.0 ** (0.9 * env - 0.2)
        posa(onde, S.bande_mobili(m, sr, rng, centro, 0.8, env * forza * 0.0052, 110, 4200), t, sr, lato)
        # il tocco contro la pietra: una o due cavità che si riempiono (il «glop»), poi il gorgoglio, grosso e poi minuto
        for _ in range(rng.integers(1, 3)):
            f = rng.uniform(150, 260)
            posa(onde, S.bolla(f, rng, sr, smorza=rng.uniform(26, 40), sale=0.22) * rng.uniform(0.07, 0.13) * forza, t + lunga * picco + rng.uniform(-0.25, 0.12), sr, lato)
        for _ in range(int(rng.uniform(80, 150) * forza)):
            v = abs(rng.normal(0, 0.5))
            f = 520.0 * 2.0 ** (min(rng.beta(1.6, 1.9) * 2.3 + 0.5 * v, 2.7))
            posa(onde, S.bolla(f, rng, sr, sale=rng.uniform(0.08, 0.2)) * min(0.25 + rng.pareto(2.6), 3.0) * 0.040 * forza * (900.0 / f) ** 0.4,
                 t + lunga * picco - 0.2 + v, sr, np.clip(lato + rng.normal(0, 0.25), -1, 1))
    # fra un'onda e l'altra, lo sciacquio minuto della riva: a mucchi, l'acqua che ricola fra le pietre
    for _ in range(int(durata * 1.1)):
        q, lato, tono = rng.uniform(0, durata), rng.uniform(-0.9, 0.9), rng.uniform(750, 1500)
        for k in range(rng.integers(3, 16)):
            f = tono * 2.0 ** rng.uniform(-0.35, 0.9)
            posa(onde, S.bolla(f, rng, sr) * min(0.3 + rng.pareto(2.6), 2.6) * 0.013, q + rng.exponential(0.35), sr, np.clip(lato + rng.normal(0, 0.15), -1, 1))
    letto = np.stack([S.rumore(n, sr, rng, lambda f: S.banda(150, 1100, 1.4)(f) * S.pendenza(-3)(f)) for _ in range(2)])
    onde += letto * 0.0040 * S.onda_lenta(n, sr, rng, [2, 3, 5, 7], 0.6, 1.0)
    secco += onde
    spazio += onde * 0.30

    # il vento leggero fra le canne: quattro bande, le acute si sentono solo quando soffia di più
    for c in range(2):
        soffia = S.onda_lenta(n, sr, rng, [1, 2, 3, 5, 8], 0.12, 1.0)
        for k, (da, a) in enumerate(((130, 260), (260, 520), (520, 1050), (1050, 2400))):
            secco[c] += S.rumore(n, sr, rng, S.banda(da, a, 0.8)) * 0.0048 * 0.62 ** k * soffia ** (1.0 + 0.9 * k)

    # due grilli lontani, ognuno col suo passo: gruppi di tre o quattro battiti d'ala
    for f, passo, lato, forza, tratti in ((4310.0, 0.92, -0.7, 0.0034, ((1.5, 9.0), (17.0, 27.5))), (4830.0, 1.27, 0.6, 0.0022, ((10.5, 19.5), (30.0, 35.0)))):
        t = rng.uniform(0, 1)
        while t < durata - 0.4:
            if any(a < t < b for a, b in tratti) and rng.random() < 0.85:
                for k in range(rng.integers(3, 5)):
                    m = int(0.019 * sr)
                    u = np.arange(m) / m
                    y = np.sin(2 * np.pi * f * (1 - 0.012 * u) * np.arange(m) / sr) * np.sin(np.pi * u) ** 1.5
                    posa(secco, y * forza, t + k * 0.034, sr, lato)
                    posa(spazio, y * forza * 1.1, t + k * 0.034, sr, lato * 0.5)
            t += passo * rng.uniform(0.9, 1.12)

    # le campanelle del portale: tre in tutto, mai a distanza regolare
    for t, nota, forza, lato in ((6.4, 'la5', 0.0110, -0.35), (7.1, 'mi6', 0.0060, -0.25), (23.7, 're6', 0.0085, 0.45)):
        y = S.rintocco(hz(nota), 4.0, rng, sr, S.GIADA, t60=2.6, duro=0.35, colpo=0.04) * forza
        posa(secco, y, t, sr, lato)
        posa(spazio, y * 1.3, t, sr, lato * 0.4)

    ir = S.riverbero(sr, caso('riva'), t60=((125, 1.4), (500, 1.9), (2000, 1.6), (8000, 0.7)), durata=3.2, anticipo=0.045, cresce=0.05, taglio=220)
    y = secco + S.convolvi(S.ondeggia(spazio, sr, rng), ir, giro=True)
    y = S.filtra(y, sr, ('alto', 70, 0.7), giro=True)
    # coi cursori predefiniti (musica 0,6 e ambiente 0,8) così sta 8 dB sotto al tema
    return S.a_livello(y, sr, -30.0, -6.0, giro=True), sr


# ------------------------------------------------------------------ il varco
CULMINE = 2.2


def varco():
    """Chi gioca vola dentro l'anello di luna: tutto sale e accelera fino a 2,2 secondi, lì si apre l'accordo dei tre regni
    (re, la, mi: quinte una sull'altra), poi resta solo la coda."""
    sr, durata = SR_VARCO, 4.7
    n = int(sr * durata)
    rng = caso('varco')
    t = np.arange(n) / sr
    u = np.clip(t / CULMINE, 0, 1)                                      # quanto manca al culmine
    dopo = np.maximum(t - CULMINE, 0)
    secco, spazio = np.zeros((2, n)), np.zeros((2, n))

    # l'aria: un soffio che sale di quasi cinque ottave, e passa oltre
    centro = 210.0 * 2.0 ** (4.6 * u ** 1.7)
    centro = np.where(t < CULMINE, centro, centro.max() * 2.0 ** (-3.2 * dolce(dopo / 1.0)))
    forza = np.where(t < CULMINE, 0.02 + 0.98 * u ** 3.2, np.exp(-dopo / 0.17))
    for c in range(2):
        gira = 1.0 + 0.35 * u * np.sin(2 * np.pi * (1.6 * t + 1.5 * u ** 3) + (np.pi * c))        # gira attorno, sempre più svelto
        y = S.bande_mobili(n, sr, rng, centro, 0.62, forza * gira * 0.085)
        secco[c] += y
        spazio[c] += y * 0.22

    # l'anello che canta: parziali di vetro sulle tre note, dalle gravi alle acute, ognuna in ritardo sull'altra
    note = ['re4', 'la4', 'mi5', 're5', 'la5', 'mi6', 're6', 'la6', 'mi7', 're7']
    for i, nota in enumerate(note):
        entra = i / len(note) * 0.62
        env = np.clip((u - entra) / (1 - entra), 0, 1) ** 2.6 * np.where(t < CULMINE, 1.0, np.exp(-dopo / (0.75 - 0.045 * i)))
        for c in range(2):
            f = hz(nota) * 2 ** (rng.uniform(-3, 3) / 1200)
            trema = 1.0 + 0.28 * np.sin(2 * np.pi * rng.uniform(3.5, 6.5) * t * (0.6 + 0.5 * u) + rng.uniform(0, 6.28))
            y = np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * env * trema * 0.030 * 0.90 ** i
            secco[c] += y
            spazio[c] += y * 0.8

    # la scala di giada che corre verso il culmine: gli intervalli si stringono
    scala = ['re4', 'fa4', 'sol4', 'la4', 'do5', 're5', 'fa5', 'sol5', 'la5', 'do6', 're6', 'fa6', 'sol6', 'la6', 'do7', 're7']
    for i, nota in enumerate(scala):
        v = i / len(scala)
        q = 0.38 + (CULMINE - 0.38) * (1.0 - (1.0 - v) ** 1.75)
        y = S.rintocco(hz(nota), 1.4, rng, sr, S.GIADA, t60=1.1, duro=0.5, colpo=0.08) * (0.020 + 0.055 * v ** 1.6)
        y += np.pad(S.corda(hz(nota), 0.9, 0.35 + 0.5 * v, rng, sr, t60=2.0, t60_alto=0.8), (0, len(y) - int(0.9 * sr))) * 0.10 * (0.4 + 0.6 * v)
        posa(secco[:, :], y[:max(1, min(len(y), int((durata - q) * sr)))], q, sr, 0.75 * np.sin(i * 1.9))
        posa(spazio[:, :], y[:max(1, min(len(y), int((durata - q) * sr)))] * 0.8, q, sr, 0.5 * np.sin(i * 1.9))

    # sotto, la spinta: un re gravissimo che cresce, e al culmine un tamburo morbido
    fase = 2 * np.pi * np.cumsum(hz('re2') * 2.0 ** (-0.5 * (1 - u) ** 1.5)) / sr
    y = (np.sin(fase) + 0.35 * np.sin(2 * fase + 0.4)) * np.where(t < CULMINE, u ** 2.6, np.exp(-dopo / 0.5)) * 0.115
    secco += y
    posa(secco, S.tamburo(hz('re2') * 0.75, 2.2, rng, sr, t60=1.0, pelle=0.35) * 0.23, CULMINE, sr)
    # l'accordo che si apre: tutte le corde insieme, e il vetro sopra
    for i, (nota, f) in enumerate((('re2', .9), ('la2', .8), ('re3', .8), ('la3', .75), ('mi4', .75), ('la4', .7), ('re5', .7), ('mi5', .65), ('la5', .6))):
        y = S.corda(hz(nota), 2.3, f, rng, sr, t60=3.4 * (147.0 / hz(nota)) ** 0.3, t60_alto=0.8) * 0.185
        posa(secco, y * np.minimum(1, (2.3 - np.arange(len(y)) / sr) / 0.5), CULMINE - 0.028 + 0.007 * i, sr, -0.5 + 0.12 * i)
        posa(spazio, y * np.minimum(1, (2.3 - np.arange(len(y)) / sr) / 0.5) * 0.42, CULMINE - 0.028 + 0.007 * i, sr, 0.4 - 0.1 * i)
    for nota, f, lato in (('re6', .105, -.5), ('la6', .070, .5), ('mi7', .046, 0.0)):
        y = S.rintocco(hz(nota), 2.4, rng, sr, S.VETRO, t60=2.6, duro=0.5) * f
        posa(secco, y, CULMINE, sr, lato)
        posa(spazio, y * 1.1, CULMINE, sr, -lato)

    ir = S.riverbero(sr, caso('luna'), t60=((125, 1.8), (500, 2.3), (2000, 2.0), (8000, 1.0)), durata=3.0, anticipo=0.012, cresce=0.012, taglio=190)
    # ciò che sta sul muro d'aria prima del culmine si risucchia: un riverbero alla rovescia dell'accordo finale
    fine = np.zeros((2, n))
    for nota, lato in (('re5', -.6), ('la5', .6), ('mi6', 0.0), ('la4', 0.2)):
        posa(fine, S.rintocco(hz(nota), 1.0, rng, sr, S.VETRO, t60=1.2, duro=0.6) * 0.055, 0.0, sr, lato)
    k = int(1.7 * sr)
    risucchio = S.convolvi(fine[:, :int(1.0 * sr)], ir)[:, :k][:, ::-1]
    i0 = int(CULMINE * sr) - k
    secco[:, i0:i0 + k] += risucchio * dolce(np.arange(k) / (0.35 * sr)) * 0.9
    y = secco + S.convolvi(spazio, ir)[:, :n]
    y = S.filtra(y, sr, ('alto', 32, 0.7))
    y *= dolce((durata - t) / 1.1) * dolce(t / 0.02)
    y = S.limita(y * db(-13.5 - S.lufs(y, sr, True)[1]), -3.2, sr)
    return y, sr


# ------------------------------------------------------------------ interfaccia: giada e legno
def _chiudi(y, sr, picco_db, fine=0.012):
    y = np.atleast_2d(y)
    m = y.shape[1]
    y = y * np.minimum(1.0, (m - np.arange(m)) / (fine * sr))
    return y * db(picco_db) / np.abs(y).max(), sr


def ui_tocco():
    """Il puntatore passa sopra una voce: un'unghia sulla giada, 55 millesimi."""
    sr, rng = SR_UI, caso('ui_tocco')
    y = S.rintocco(hz('re7'), 0.055, rng, sr, S.LEGNO, t60=0.035, duro=0.35, colpo=0.10)
    return _chiudi(y, sr, -25.0, 0.02)


def ui_scelta():
    """Si sceglie: una tessera di giada posata sul legno (la5)."""
    sr, rng = SR_UI, caso('ui_scelta')
    y = np.zeros((1, int(0.34 * sr)))[0]
    a = S.rintocco(hz('la5'), 0.34, rng, sr, S.GIADA, t60=0.42, duro=0.45, colpo=0.06)
    b = S.legno(hz('la4'), rng, sr, t60=0.07, colpo=0.25) * 0.55
    y[:len(a)] += a
    y[:len(b)] += b
    return _chiudi(y, sr, -15.0, 0.08)


def ui_conferma():
    """Si conferma: una quinta che sale (re5, la5), corda e giada insieme."""
    sr, rng = SR_UI, caso('ui_conferma')
    y = np.zeros((2, int(1.05 * sr)))
    for q, nota, f, lato in ((0.0, 're5', .75, -.2), (0.105, 'la5', 1.0, .2)):
        c = S.corda(hz(nota), 0.9, 0.6 * f, rng, sr, t60=1.6, t60_alto=0.6) * 0.9
        g = S.rintocco(hz(nota), 0.9, rng, sr, S.GIADA, t60=0.95, duro=0.45, colpo=0.05) * 0.42 * f
        posa(y, (c * np.exp(-np.arange(len(c)) / (0.35 * sr)) + g) * np.minimum(1, (0.9 - np.arange(len(c)) / sr) / 0.2), q, sr, lato)
    return _chiudi(_aria(y, sr, 0.16), sr, -12.0, 0.2)


def ui_indietro():
    """Si torna indietro: la stessa quinta che scende (la4, re4), più scura e più corta."""
    sr, rng = SR_UI, caso('ui_indietro')
    y = np.zeros((2, int(0.62 * sr)))
    for q, nota, f, lato in ((0.0, 'la4', .9, .15), (0.085, 're4', .8, -.15)):
        c = S.corda(hz(nota), 0.5, 0.35 * f, rng, sr, t60=0.8, t60_alto=0.25, pizzico=0.2)
        l = S.legno(hz(nota), rng, sr, t60=0.10, colpo=0.15) * 0.22 * f
        c[:len(l)] += l
        posa(y, c * np.exp(-np.arange(len(c)) / (0.14 * sr)) * np.minimum(1, (0.5 - np.arange(len(c)) / sr) / 0.1), q, sr, lato)
    return _chiudi(_aria(y, sr, 0.10), sr, -15.0, 0.1)


def ui_nega():
    """Non si può: due colpi sordi su un legno cavo, vicini, il secondo un semitono sotto (fa4, mi4). Non più in basso: deve
    sentirsi anche dalle casse di un portatile e sopra il tema."""
    sr, rng = SR_UI, caso('ui_nega')
    y = np.zeros((1, int(0.30 * sr)))[0]
    for q, nota, f in ((0.0, 'fa4', 1.0), (0.095, 'mi4', 0.85)):
        a = S.legno(hz(nota), rng, sr, t60=0.12, duro=0.5, colpo=0.35) * f
        b = S.legno(hz(nota) / 2, rng, sr, t60=0.09, duro=0.3, colpo=0.1) * 0.4 * f           # il corpo del legno
        a[:min(len(a), len(b))] += b[:len(a)]
        i = int(q * sr)
        y[i:i + len(a)] += a[:len(y) - i]
    return _chiudi(S.filtra(y, sr, ('basso', 3200, 0.6)), sr, -11.0, 0.05)


def ui_dado():
    """«A caso»: due dadi d'osso che rotolano sul legno e si fermano su una nota di giada (mi6)."""
    sr, rng = SR_UI, caso('ui_dado')
    y = np.zeros((2, int(0.95 * sr)))
    q, passo, forza = 0.0, 0.052, 1.0
    for i in range(8):
        a = S.legno(rng.uniform(1050, 1900), rng, sr, t60=0.030, duro=0.8, colpo=0.5) * forza * rng.uniform(0.6, 1.0)
        a = np.pad(a, (0, int(0.02 * sr)))
        b = S.legno(rng.uniform(330, 420), rng, sr, t60=0.05, duro=0.3, colpo=0.1) * forza * 0.45
        a[:min(len(a), len(b))] += b[:len(a)]
        posa(y, a, q, sr, rng.uniform(-0.5, 0.5))
        q += passo * rng.uniform(0.7, 1.35)
        passo *= 0.93 if i > 2 else 1.02
        forza *= 0.84
    g = S.rintocco(hz('mi6'), 0.52, rng, sr, S.GIADA, t60=0.55, duro=0.4, colpo=0.05) * 0.62
    posa(y, g * np.minimum(1, (0.52 - np.arange(len(g)) / sr) / 0.15), q + 0.03, sr, 0.0)
    return _chiudi(_aria(y, sr, 0.10), sr, -15.0, 0.1)


def _aria(y, sr, quanto):
    """Un filo di stanza attorno ai tocchi più lunghi."""
    ir = S.riverbero(sr, caso('stanza'), t60=((125, 0.4), (500, 0.6), (2000, 0.6), (8000, 0.35)), durata=0.7, anticipo=0.008, cresce=0.012, taglio=300, prime=5)
    return y + S.convolvi(y, ir)[:, :y.shape[1]] * quanto
