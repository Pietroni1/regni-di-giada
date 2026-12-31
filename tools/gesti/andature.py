"""Il passo e la corsa delle bestie di mostri.glb: li disegna questo file, li scrive bestie.py insieme ai gesti.

    python3 tools/gesti/bestie.py --foglio=cartella lupo:passo lupo:corsa     # il foglio di prova: il terreno scorre sotto, una zampa piantata sta sempre sulla stessa riga

Un'andatura è una ruota: ogni zampa tocca, resta piantata mentre il terreno le scorre sotto, si stacca, si piega al polso e torna avanti; il corpo sale e scende
di conseguenza. Perciò qui non si scrivono pose ma quando e dove poggia ogni zampa e come ondeggia il resto; il resto (zampe che si piegano, tallone che si
alza, altezza giusta delle dita sul terreno) lo fanno la stessa cinematica dei gesti e la pelle della bestia, misurata.

`va`: i metri al secondo che la zampa piantata fa sul terreno, a grandezza 1 e alla velocità in cui è disegnata. Finisce in dati/gesti_bestie.json e il client ci
regola il ritmo (Bestia.andatura): chi va più svelto muove le zampe più in fretta, chi è più grande più adagio, e nessuno pattina.

Le lunghezze sono in altezze di spalla, gli angoli in gradi, i tempi delle zampe in quadri (trentesimi di secondo), le fasi del corpo in giri (0 … 1).
Un'onda si scrive (base, (quanto, fase del punto più alto[, quante per ciclo]), …).
"""
import numpy as np

from bestie_glb import giro, unito  # noqa: F401

FPS = 30


# ------------------------------------------------------------------ le onde
def anello(chiavi, fasi):
    """Una curva che si richiude: chiavi (fase, valore[, pendenza | (prima, dopo)]). Dove la pendenza non è detta, Hermite monotona: in cima e in fondo si ferma."""
    k = sorted((c[0] % 1.0, c[1], c[2] if len(c) > 2 else None) for c in chiavi)
    x = np.array([c[0] for c in k]); v = np.array([c[1] for c in k], float); n = len(k)
    h = np.diff(np.append(x, x[0] + 1)); d = np.diff(np.append(v, v[0])) / h
    prima, dopo = np.zeros(n), np.zeros(n)
    for i in range(n):
        a, b, m = d[i - 1], d[i], k[i][2]
        if m is None:
            w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
            m = (w1 + w2) / (w1 / a + w2 / b) if a * b > 0 else 0.0
        prima[i], dopo[i] = m if isinstance(m, tuple) else (m, m)
    f = np.mod(np.asarray(fasi) - x[0], 1.0) + x[0]
    i = np.clip(np.searchsorted(x, f, side='right') - 1, 0, n - 1); j = (i + 1) % n; u = (f - x[i]) / h[i]
    return (1 + 2 * u) * (1 - u) ** 2 * v[i] + u * (1 - u) ** 2 * h[i] * dopo[i] + u * u * (3 - 2 * u) * v[j] + u * u * (u - 1) * h[i] * prima[j]


def onda(o, fasi):
    """(base, (quanto, fase del punto più alto[, quante per ciclo]), …) → serie. Un numero solo è una costante."""
    if not isinstance(o, (tuple, list)):
        return np.full(len(fasi), float(o))
    return o[0] + sum(x[0] * np.cos(2 * np.pi * (x[2] if len(x) > 2 else 1) * (fasi - x[1])) for x in o[1:])


def pendolo(y, dura, lungo, freq, frena):
    """Come risponde una coda (o un orecchio) lunga `lungo` metri, tenuta su da una molla che da sola farebbe `freq` oscillazioni al secondo, quando il punto a cui
    è attaccata si sposta di `y` metri lungo il ciclo: gradi. È la risposta a regime, perciò si richiude; il ritardo viene da sé."""
    n = len(y) - 1; Y = np.fft.rfft(y[:-1]); w = 2 * np.pi * np.fft.rfftfreq(n, dura / n); w0 = 2 * np.pi * freq
    r = np.fft.irfft(w * w * Y / lungo / (w0 * w0 - w * w + 2j * frena * w0 * w), n)
    return np.degrees(np.append(r, r[0]))


def tetto(x, m):
    return m * np.tanh(x / m)


# ------------------------------------------------------------------ una zampa
def zampa(d, tocca, resta, quadri, dura, va, H, fasi):
    """La strada della punta di una zampa: lato, su, avanti (metri, da dove poggia da ferma), gradi di tallone, quanto va col corpo, e fase dal tocco.
        centro: dove sta la metà dell'appoggio · alza: quanto la si solleva · oltre: (dietro, avanti) quanto prosegue dopo lo stacco e quanto si allunga prima di
        toccare · tallone: (al tocco, allo stacco, a mezz'aria) · largo: in fuori (+) o verso il mezzo (-) · giro: quanto passa in fuori mentre va avanti"""
    s = np.mod(fasi - tocca / quadri, 1.0); r = resta / quadri; q = 1 - r
    passo = va * dura; L = passo * r
    die, ava = (x * H for x in d['oltre'])
    w1, w2 = (min(max(3 * x / passo, .02), .3 * q) for x in (die, ava))
    z = anello([(0, L / 2, -passo), (r, -L / 2, -passo), (r + w1, -L / 2 - die, 0), (1 - w2, L / 2 + ava, 0)], s) + d['centro'] * H
    alza = d['alza'] * H; cima, tieni = d.get('cima', (.42, .45))
    y = anello([(0, 0, (-alza * 2.6 / q, 0)), (r, 0, (0, alza * 2.0 / q)), (r + q * cima, alza, 0), (r + q * .80, alza * tieni)], s)
    al_tocco, stacco, volo = d['tallone']
    t = anello([(0, al_tocco), (r * .4, 0, 0), (r, stacco), (r + q * .36, volo), (1 - q * .14, al_tocco, 0)], s)
    lato = d.get('largo', 0) * H + d.get('giro', 0) * H * np.where(s > r, np.sin(np.pi * np.clip((s - r) / q, 0, 1)) ** 2, 0)
    u = np.clip((s - r) / q, 0, 1); col_corpo = np.clip(np.minimum(u / .18, (1 - u) / .22), 0, 1); col_corpo = np.where(s <= r, 0, col_corpo ** 2 * (3 - 2 * col_corpo))
    return lato, y, z, t, col_corpo, s


# ------------------------------------------------------------------ tutto il corpo
def altezze(corpo, groppa, spalle, arco):
    """Dalle altezze volute di groppa e spalle (metri sopra la posa di partenza) e dall'arco della schiena (gradi: + raccolta, - distesa) agli angoli di bacino,
    dorso e petto; e di quanto spostare il bacino in avanti perché il mezzo del corpo resti dov'è."""
    P, i = corpo.P, corpo.i
    v = [P[i['spine']] - P[i['hips']], P[i['chest']] - P[i['spine']], (P[i['leg_fL_up']] + P[i['leg_fR_up']]) / 2 - P[i['chest']]]
    quota = (.5, -.1, -.5)

    def dove(g):
        a = [np.radians(g + q * arco) for q in quota]
        return sum(x[1] * np.cos(b) + x[2] * np.sin(b) for x, b in zip(v, a)), sum(x[2] * np.cos(b) - x[1] * np.sin(b) for x, b in zip(v, a))
    alto = sum(x[1] for x in v) + spalle - groppa; g = np.zeros(len(arco))
    for _ in range(12):
        y, z = dove(g); g = g + np.degrees((alto - y) / np.maximum(z, .05))
    return g + .5 * arco, -.6 * arco, -.4 * arco, (sum(x[2] for x in v) - dove(g)[1]) / 2


def comandi_di(corpo, a, fasi):
    """I comandi (serie) di un'andatura, senza le zampe."""
    H, P, i = corpo.H, corpo.P, corpo.i; f = len(fasi); dura = a['quadri'] / FPS; o = lambda n, base=0.0: onda(a.get(n, base), fasi)
    g, d, p, avanti = altezze(corpo, o('groppa') * H, o('spalle') * H, o('arco'))
    ib, ip, rb, rp = o('imbarda'), o('imbarda_petto'), o('rolla'), o('rolla_petto')
    c = {'bacino': np.stack([o('ondeggia') * H, o('groppa') * H, avanti + o('spinta') * H], 1) / H, 'bacino_r': np.stack([g, ib, rb], 1),
         'dorso': np.stack([d, (ip - ib) * .5, (rp - rb) * .5], 1), 'petto': np.stack([p, (ip - ib) * .5, (rp - rb) * .5], 1),
         'collo': np.zeros((f, 3)), 'testa': np.zeros((f, 3)), 'coda': np.zeros((f, 2)), 'coda2': np.zeros((f, 2)), 'fauci': np.zeros(f), 'andatura': True}
    # la testa: all'altezza e con lo sguardo voluti, qualunque cosa faccia il petto (il collo ci arriva finché può)
    D, Q = corpo.tronco(c); su = g + d + p; v = P[i['head']] - P[i['neck']]; lungo = np.hypot(v[1], v[2]); a0 = np.degrees(np.arctan2(v[1], v[2]))
    segue = a.get('testa_segue', .2); media = Q['neck'][:, 1].mean()
    alta = P[i['head']][1] + (a.get('testa_alta', 0.0) + o('testa_nodo')) * H + segue * (Q['neck'][:, 1] - media)
    psi = np.degrees(np.arcsin(np.clip((alta - Q['neck'][:, 1]) / lungo, -.95, .95))) - a0
    collo = np.clip(psi - su, -60, 45); psi = su + collo
    c['collo'] = np.stack([collo, -.5 * ip + .4 * o('ciondola'), -.5 * rp], 1)
    c['testa'] = np.stack([o('guarda') - psi, -.5 * ip + .6 * o('ciondola'), -.4 * rp + o('testa_pende')], 1)
    # la coda: un pendolo di due pezzi attaccato alla groppa
    D, Q = corpo.tronco(c); k = a.get('coda', {}); y, x = (Q['tail1'][:, j] for j in (1, 0)); l1 = np.linalg.norm(P[i['tail2']] - P[i['tail1']])
    forza, freq, frena = k.get('forza', 1.0), k.get('freq', 2.2), k.get('frena', .45)
    u1 = tetto(forza * pendolo(y, dura, l1 * 1.3, freq, frena), 28); y2 = y - np.sin(np.radians(u1)) * -l1
    u2 = tetto(forza * pendolo(y2, dura, l1 * 1.1, freq * .8, frena), 38)
    w1 = tetto(forza * pendolo(x - l1 * np.sin(np.radians(ib)), dura, l1 * 1.3, freq, frena), 25) + onda(k.get('lato', 0.0), fasi)
    w2 = np.interp(np.mod(fasi - k.get('dopo', .16), 1.0), fasi, w1) * 1.5
    c['coda'] = np.stack([k.get('su', (0, 0))[0] + u1 + g, w1 - ib], 1); c['coda2'] = np.stack([k.get('su', (0, 0))[1] + u2 - u1, w2 - w1], 1)
    return c


class Zampette:
    """I vertici delle zampe che possono toccare terra, per sapere a ogni posa quanto è basso il punto più basso di ognuna."""

    def __init__(self, corpo, zampe):
        self.corpo = corpo; sk = corpo.sk; P, J, W, capi = sk.pelle_grezza(); self.v = {}
        for z, (_, _, c, _) in zampe.items():
            quali = np.where(capi == corpo.i[c])[0]; k = corpo.i[c]
            g = sk.globali(sk.base_t[None], sk.base_r[None], sk.base_s[None])[0]
            p = (np.concatenate([P[quali], np.ones((len(quali), 1))], 1) @ (g[k] @ sk.ibm[k]).T)[:, :3] - corpo.P[k]
            bassi = set()                                                  # il più basso, comunque la si giri: basta una manciata di punti
            for su in range(-60, 121, 6):
                for lato in (-30, -15, 0, 15, 30):
                    y = p @ (giro(2, lato) @ giro(0, su))[1]; bassi.update(np.argsort(y)[:3].tolist())
            q = quali[sorted(bassi)]; self.v[z] = (P[q], J[q], W[q])

    def punti(self, G):
        """{zampa: (F, V, 3)} dalle trasformazioni globali delle ossa."""
        return {z: self.corpo.sk.pelle_di(G, *v) for z, v in self.v.items()}


def ciclo(corpo, a, zampe):
    """Un ciclo: tempi e (t, r, s) delle ossa, il primo e l'ultimo quadro uguali. Dove poggiano le dita lo dice la pelle vera; e se a metà appoggio una zampa non
    ci arriva senza mettersi in punta di piedi, è il corpo che sta troppo alto: si abbassa tutto il ciclo, un poco per volta."""
    piante = Zampette(corpo, zampe); cala = {'groppa': 0.0, 'spalle': 0.0}
    for _ in range(24):
        tempi, pose, c, vie = _ciclo(corpo, a, zampe, piante, cala); basta = True
        for z, (_, _, _, giu, s, _) in vie.items():
            if corpo.tallone[z][giu & (s < .7 * a[z][1] / a['quadri'])].max() > 3:
                cala['spalle' if z[0] == 'a' else 'groppa'] -= .003; basta = False
        if basta:
            break
    corpo.cala = cala
    for x in pose:
        x[-1] = x[0]
    return tempi, pose, c


def _ciclo(corpo, a, zampe, piante, cala):
    giri = a.get('giri', 4)                                                # (con gli artigli lunghi le dita ruotano molto: l'altezza giusta si trova più piano)
    N, H = a['quadri'], corpo.H; dura = N / FPS; n = N * a.get('fitto', 1); fasi = np.linspace(0, 1, n + 1); tempi = fasi * dura      # (`fitto`: quante pose per quadro)
    a = {**a, **{k: (onda_piu(a.get(k, 0.0), v)) for k, v in cala.items()}}; c = comandi_di(corpo, a, fasi); vie = {}
    for z in zampe:
        d = {**a['davanti' if z[0] == 'a' else 'dietro'], **a.get('di_' + z, {})}; tocca, resta = a[z]
        lato, y, zz, tal, col, s = zampa(d, tocca, resta, N, dura, a['va'], H, fasi); segno = 1 if z[1] == 's' else -1
        qui = min((corpo.dita[k] * (segno * (1 if k[1] == 's' else -1), 1, 1) for k in (z[0] + 's', z[0] + 'd')), key=lambda p: p[1])      # (da ferma la scimmia tiene una mano per aria)
        vie[z] = [qui + np.stack([segno * lato, y, zz], 1), tal, col, s <= resta / N + 1e-6, s, y]
        if z[0] == 'a':                                                    # la scapola va con la zampa: avanti quando si allunga, e sale quando porta il peso
            sale, scorre = a.get('scapola', (0, 0)); r = resta / N; mezza = a['va'] * dura * r / 2
            su = anello([(0, -.35), (r * .65, 1), (r + (1 - r) * .45, -1)], s)
            c[z + '_o'] = np.stack([su * sale, np.clip((zz - d['centro'] * H) / max(mezza, .05), -1.15, 1.15) * scorre], 1)
    D, Q = corpo.tronco(c); correggi = {z: np.zeros(n + 1) for z in zampe}
    for g in range(giri):
        for z, (T, tal, col, giu, s, y) in vie.items():
            padre = zampe[z][3]; T = T + np.stack([np.zeros(n + 1), correggi[z], np.zeros(n + 1)], 1)
            M = np.eye(3) * (1 - col)[:, None, None] + D[padre] * col[:, None, None]
            mano = np.linalg.solve(M, (T - (Q[padre] - np.einsum('fab,b->fa', D[padre], corpo.P[corpo.i[padre]])) * col[:, None])[..., None])[..., 0]
            c[z] = (mano - corpo.dita[z]) / H; c[z + '_f'] = tal[:, None]; c[z + '_s'] = col[:, None]
        pose = corpo.muovi(c)
        if g < giri - 1:
            for z, v in piante.punti(corpo.sk.globali(*pose)).items():
                basso = v[..., 1].min(1) - corpo.suolo; giu, s, y = vie[z][3:]
                vuole = np.where(giu, a.get('affonda', .003 if a['va'] > 3.5 else -.003), np.minimum(y, .02))      # a terra le dita premono appena l'erba; per aria mai sotto
                correggi[z] = np.where(giu | (basso < vuole), np.maximum(correggi[z] + vuole - basso, -.03 * H), correggi[z])
    return tempi, pose, c, vie


def onda_piu(o, di):
    return (o[0] + di,) + tuple(o[1:]) if isinstance(o, (tuple, list)) else o + di


def esamina(corpo, tempi, pose, va, zampe, quanti=240):
    """Quello che si vedrà davvero: le pose fra un quadro e l'altro come le fa il motore. Quanto affonda la zampa più bassa e quanto scivola chi poggia, in metri."""
    dura = tempi[-1]; tt = np.linspace(0, dura, quanti + 1); k = np.clip((tt / tempi[1]).astype(int), 0, len(tempi) - 2); u = (tt / tempi[1] - k)[:, None, None]
    t, r, s = pose; b = np.where(np.sum(r[k] * r[k + 1], -1, keepdims=True) < 0, -r[k + 1], r[k + 1]); q = r[k] * (1 - u) + b * u
    G = corpo.sk.globali(t[k] * (1 - u) + t[k + 1] * u, q / np.linalg.norm(q, axis=-1, keepdims=True), s[k]); esito = {}
    for z, v in Zampette(corpo, zampe).punti(G).items():
        y = v[..., 1] - corpo.suolo; basso = y.min(1); giu = basso < .006; i = y.argmin(1); f = np.arange(quanti)
        giu = giu[:-1] & giu[1:]; corre = v[f + 1, i[:-1], 2] - v[f, i[:-1], 2] + va * dura / quanti; dilato = np.where(giu, corre, 0)
        somma = np.cumsum(np.concatenate([dilato, dilato])); lungo = 0.0; da = 0                                # il tratto più lungo fatto strisciando in un appoggio solo
        for j, si in enumerate(np.concatenate([giu, giu])):
            if not si:
                da = j + 1
            elif j - da < quanti:
                x = np.concatenate([[somma[da - 1] if da else 0], somma[da:j + 1]]); lungo = max(lungo, x.max() - x.min())
        esito[z] = (max(0.0, -basso.min()), lungo, giu.mean())
    return esito


# ------------------------------------------------------------------ le andature
ANDATURE = {}

# Il lupo fila basso: al passo trotta con la testa sotto la schiena; di corsa il galoppo vero a due voli, uno raccolto e uno disteso.
ANDATURE['lupo:passo'] = {
    'quadri': 22, 'va': 2.2, 'ps': (0, 10), 'as': (9.5, 10), 'pd': (11, 10), 'ad': (20.5, 10),
    'davanti': {'centro': -.13, 'alza': .17, 'oltre': (.04, .06), 'tallone': (-4, 34, 62), 'largo': -.05},
    'dietro': {'centro': .05, 'alza': .13, 'oltre': (.04, .05), 'tallone': (-2, 13, 38), 'largo': -.05},
    'groppa': (-.045, (.014, .13, 2)), 'spalle': (-.075, (.016, .10, 2)), 'arco': (2, (2.5, .0, 2)), 'scapola': (.028, .050),
    'imbarda': (0, (-4.5, .0)), 'imbarda_petto': (0, (-3.5, .43)), 'rolla': (0, (2.6, .23)), 'rolla_petto': (0, (3.0, .66)), 'ondeggia': (0, (.012, .25)),
    'testa_alta': -.13, 'testa_nodo': (0, (.018, .30, 2)), 'guarda': (-4, (2, .36, 2)), 'ciondola': (0, (5, .80)), 'testa_pende': (0, (2.5, .72)),
    'coda': {'su': (6, 4), 'forza': 1.0, 'lato': (0, (6, .30))}}
ANDATURE['lupo:corsa'] = {
    'quadri': 16, 'va': 6.0, 'ps': (0, 3), 'pd': (2, 3), 'ad': (7, 3), 'as': (9, 3),
    'davanti': {'centro': -.12, 'alza': .34, 'oltre': (.09, .16), 'tallone': (-6, 40, 70), 'largo': -.07},
    'dietro': {'centro': .15, 'alza': .24, 'oltre': (.16, .14), 'tallone': (-4, 22, 48), 'largo': -.05},
    'groppa': (-.075, (.050, .62), (.018, .88, 2)), 'spalle': (-.10, (.060, .17), (.018, .88, 2)), 'arco': (5, (30, .93)), 'scapola': (.03, .055),
    'rolla': (0, (2.5, .2)), 'rolla_petto': (0, (3, .75)), 'spinta': (0, (.03, .40)),
    'testa_alta': -.15, 'testa_segue': .22, 'guarda': (-3, (3, .25)),
    'coda': {'su': (22, 8), 'forza': 1.0}}
# Il capobranco: lo stesso passo più pesante, quasi in quattro tempi, le spalle che salgono una dopo l'altra sotto la criniera; di corsa batte più forte davanti.
ANDATURE['lupo_capo:passo'] = {
    'quadri': 25, 'va': 2.0, 'ps': (0, 12), 'as': (9.5, 12), 'pd': (12.5, 12), 'ad': (22, 12),
    'davanti': {'centro': -.12, 'alza': .15, 'oltre': (.03, .05), 'tallone': (-4, 34, 60), 'largo': -.03},
    'dietro': {'centro': .05, 'alza': .11, 'oltre': (.03, .04), 'tallone': (-2, 13, 36), 'largo': -.03},
    'groppa': (-.045, (.013, .13, 2)), 'spalle': (-.080, (.018, .08, 2)), 'arco': (2, (2.5, .0, 2)), 'scapola': (.036, .055),
    'imbarda': (0, (-4.5, .0)), 'imbarda_petto': (0, (-4, .39)), 'rolla': (0, (3.2, .24)), 'rolla_petto': (0, (4.2, .62)), 'ondeggia': (0, (.016, .25)),
    'testa_alta': -.17, 'testa_nodo': (0, (.022, .28, 2)), 'guarda': (-6, (2.5, .34, 2)), 'ciondola': (0, (6, .76)), 'testa_pende': (0, (3, .68)),
    'coda': {'su': (4, 2), 'forza': 1.0, 'lato': (0, (7, .30))}}
ANDATURE['lupo_capo:corsa'] = {
    'quadri': 17, 'va': 5.3, 'ps': (0, 3.5), 'pd': (2.2, 3.5), 'ad': (7.5, 3.5), 'as': (9.7, 3.5),
    'davanti': {'centro': -.12, 'alza': .31, 'oltre': (.09, .14), 'tallone': (-6, 40, 68), 'largo': -.05},
    'dietro': {'centro': .13, 'alza': .22, 'oltre': (.14, .12), 'tallone': (-4, 22, 46), 'largo': -.03},
    'groppa': (-.075, (.052, .62), (.016, .88, 2)), 'spalle': (-.105, (.066, .17), (.016, .88, 2)), 'arco': (4, (26, .93)), 'scapola': (.036, .055),
    'rolla': (0, (3, .2)), 'rolla_petto': (0, (3.5, .75)), 'spinta': (0, (.03, .40)),
    'testa_alta': -.17, 'testa_segue': .26, 'guarda': (-5, (3, .25)),
    'coda': {'su': (20, 6), 'forza': 1.0}}

# Sciacalli e volpi: leggeri, in punta di piedi, il trotto che rimbalza; di corsa si allungano più di tutti.
ANDATURE['sciacallo:passo'] = {
    'quadri': 19, 'va': 2.5, 'ps': (0, 8.5), 'as': (9, 8.5), 'pd': (9.5, 8.5), 'ad': (18.5, 8.5),
    'davanti': {'centro': -.12, 'alza': .20, 'oltre': (.04, .06), 'tallone': (-2, 36, 66), 'largo': -.05},
    'dietro': {'centro': .05, 'alza': .16, 'oltre': (.04, .05), 'tallone': (0, 16, 42), 'largo': -.05},
    'groppa': (-.030, (.022, .06, 2)), 'spalle': (-.055, (.024, .04, 2)), 'arco': (0, (3, .0, 2)), 'scapola': (.022, .045),
    'imbarda': (0, (-4, .0)), 'imbarda_petto': (0, (-3, .47)), 'rolla': (0, (2.2, .22)), 'rolla_petto': (0, (2.4, .70)), 'ondeggia': (0, (.010, .23)),
    'testa_alta': -.06, 'testa_nodo': (0, (.012, .20, 2)), 'guarda': (-3, (2, .30, 2)), 'ciondola': (0, (4, .80)),
    'coda': {'su': (10, 6), 'forza': 1.0, 'lato': (0, (6, .30))}}
ANDATURE['sciacallo:corsa'] = {
    'quadri': 15, 'va': 6.6, 'ps': (0, 2.6), 'pd': (1.6, 2.6), 'ad': (6.6, 2.6), 'as': (8.2, 2.6),
    'davanti': {'centro': -.12, 'alza': .34, 'oltre': (.10, .18), 'tallone': (-6, 42, 72), 'largo': -.06},
    'dietro': {'centro': .17, 'alza': .25, 'oltre': (.18, .15), 'tallone': (-4, 22, 50), 'largo': -.05},
    'groppa': (-.07, (.055, .62), (.022, .88, 2)), 'spalle': (-.09, (.060, .16), (.022, .88, 2)), 'arco': (5, (34, .93)), 'scapola': (.03, .055),
    'rolla': (0, (2, .2)), 'rolla_petto': (0, (2.5, .75)), 'spinta': (0, (.03, .40)),
    'testa_alta': -.12, 'testa_segue': .18, 'guarda': (-2, (2, .25)),
    'coda': {'su': (24, 6), 'forza': 1.1}}

# Il cinghiale: passetti svelti a schiena dura; quando carica è un tronco che dondola fra groppa e spalle, la testa bassa e le zanne avanti.
ANDATURE['cinghiale:passo'] = {
    'quadri': 20, 'va': 1.9, 'ps': (0, 10), 'as': (8, 10), 'pd': (10, 10), 'ad': (18, 10),
    'davanti': {'centro': -.11, 'alza': .13, 'oltre': (.02, .04), 'tallone': (-2, 34, 52), 'largo': -.05},
    'dietro': {'centro': .02, 'alza': .10, 'oltre': (.02, .03), 'tallone': (0, 16, 34), 'largo': -.05},
    'groppa': (-.030, (.012, .10, 2)), 'spalle': (-.056, (.014, .05, 2)), 'arco': (0, (1, .0, 2)), 'scapola': (.022, .035),
    'imbarda': (0, (-3, .0)), 'imbarda_petto': (0, (-2.5, .40)), 'rolla': (0, (3.5, .25)), 'rolla_petto': (0, (3.5, .65)), 'ondeggia': (0, (.014, .25)),
    'testa_alta': -.10, 'testa_nodo': (0, (.020, .25, 2)), 'guarda': (-8, (4, .30, 2)), 'ciondola': (0, (4, .76)), 'testa_segue': .5,
    'coda': {'su': (14, 10), 'forza': .8, 'freq': 3.5, 'lato': (0, (10, .30, 2)), 'dopo': .08}}
ANDATURE['cinghiale:corsa'] = {
    'quadri': 14, 'va': 5.0, 'ps': (0, 3.4), 'pd': (1.2, 3.4), 'ad': (6.2, 3.4), 'as': (7.8, 3.4),
    'davanti': {'centro': -.13, 'alza': .27, 'oltre': (.06, .08), 'tallone': (-4, 40, 60), 'largo': -.05},
    'dietro': {'centro': .10, 'alza': .19, 'oltre': (.09, .07), 'tallone': (-2, 22, 42), 'largo': -.04},
    'groppa': (-.050, (.060, .62), (.014, .87, 2)), 'spalle': (-.090, (.062, .16), (.014, .87, 2)), 'arco': (0, (8, .93)), 'scapola': (.024, .040),
    'rolla': (0, (2, .2)), 'rolla_petto': (0, (2.5, .75)), 'spinta': (0, (.025, .35)),
    'testa_alta': -.20, 'testa_segue': .55, 'guarda': (-14, (5, .22)),
    'coda': {'su': (40, 20), 'forza': .8, 'freq': 3.5}}
ANDATURE['cinghiale_ferro:passo'] = {**ANDATURE['cinghiale:passo'],
    'quadri': 23, 'va': 1.7, 'ps': (0, 12), 'as': (8.5, 12), 'pd': (11.5, 12), 'ad': (20, 12),
    'rolla': (0, (4, .26)), 'rolla_petto': (0, (4.5, .62)), 'ondeggia': (0, (.020, .26)), 'testa_alta': -.14, 'testa_nodo': (0, (.026, .24, 2)), 'ciondola': (0, (5, .74))}
ANDATURE['cinghiale_ferro:corsa'] = {**ANDATURE['cinghiale:corsa'],
    'quadri': 15, 'va': 4.4, 'ps': (0, 3.9), 'pd': (1.4, 3.9), 'ad': (6.6, 3.9), 'as': (8.4, 3.9),
    'groppa': (-.055, (.062, .62), (.012, .87, 2)), 'spalle': (-.095, (.066, .16), (.012, .87, 2)), 'testa_alta': -.24, 'guarda': (-16, (6, .22))}

# L'orso: quattro tempi lenti, quasi d'ambio, tutto il peso che passa da una parte all'altra e la testa che spazzola bassa; di corsa un galoppo che rotola.
ANDATURE['orso:passo'] = {
    'quadri': 32, 'va': 1.25, 'ps': (0, 19), 'as': (6.5, 19), 'pd': (16, 19), 'ad': (22.5, 19),
    'davanti': {'centro': -.10, 'alza': .15, 'oltre': (.02, .04), 'tallone': (-6, 24, 38), 'largo': -.03, 'giro': .05}, 'giri': 12,
    'dietro': {'centro': .04, 'alza': .10, 'oltre': (.02, .03), 'tallone': (-3, 14, 34), 'largo': -.03, 'giro': .04},
    'groppa': (-.035, (.012, .14, 2)), 'spalle': (-.060, (.018, .02, 2)), 'arco': (3, (2.5, .0, 2)), 'scapola': (.040, .050),
    'imbarda': (0, (-5, .02)), 'imbarda_petto': (0, (-5, .24)), 'rolla': (0, (6, .30)), 'rolla_petto': (0, (6.5, .48)), 'ondeggia': (0, (.038, .32)),
    'testa_alta': -.16, 'testa_nodo': (0, (.024, .20, 2)), 'guarda': (-8, (3, .26, 2)), 'ciondola': (0, (10, .62)), 'testa_pende': (0, (4, .50)),
    'coda': {'su': (0, 0), 'forza': .5, 'freq': 3.5}}
ANDATURE['orso:corsa'] = {
    'quadri': 20, 'va': 3.2, 'ps': (0, 6), 'pd': (3, 6), 'ad': (8, 6), 'as': (11.2, 6),
    'davanti': {'centro': -.10, 'alza': .31, 'cima': (.34, .45), 'oltre': (.05, .10), 'tallone': (-8, 30, 44), 'largo': -.03, 'giro': .04}, 'giri': 12,
    'dietro': {'centro': .10, 'alza': .19, 'oltre': (.07, .08), 'tallone': (-4, 22, 44), 'largo': -.02, 'giro': .03},
    'groppa': (-.05, (.062, .60), (.012, .90, 2)), 'spalle': (-.06, (.050, .13), (.012, .90, 2)), 'arco': (4, (18, .92)), 'scapola': (.040, .050),
    'imbarda': (0, (-3, .05)), 'rolla': (0, (6, .24)), 'rolla_petto': (0, (6, .70)), 'ondeggia': (0, (.022, .30)), 'spinta': (0, (.03, .36)),
    'testa_alta': -.16, 'testa_segue': .45, 'guarda': (-6, (5, .20)), 'ciondola': (0, (4, .60)),
    'coda': {'su': (10, 5), 'forza': .5, 'freq': 3.5}}

# La tigre: passi lunghi e bassi, la testa ferma in fila con la schiena, le scapole che salgono e scendono; di corsa si allunga tutta.
ANDATURE['tigre:passo'] = {
    'quadri': 28, 'va': 1.75, 'ps': (0, 15), 'as': (7.5, 15), 'pd': (14, 15), 'ad': (21.5, 15),
    'davanti': {'centro': -.12, 'alza': .15, 'oltre': (.03, .05), 'tallone': (-5, 30, 44), 'largo': -.07}, 'giri': 12,
    'dietro': {'centro': .06, 'alza': .11, 'oltre': (.03, .04), 'tallone': (-2, 14, 38), 'largo': -.07},
    'groppa': (-.055, (.014, .14, 2)), 'spalle': (-.100, (.014, .02, 2)), 'arco': (0, (2, .0, 2)), 'scapola': (.062, .075),
    'imbarda': (0, (-6, .02)), 'imbarda_petto': (0, (-4.5, .28)), 'rolla': (0, (4.5, .27)), 'rolla_petto': (0, (4, .54)), 'ondeggia': (0, (.022, .28)),
    'testa_alta': -.30, 'testa_nodo': (0, (.012, .22, 2)), 'guarda': (-6, (1.5, .30, 2)), 'ciondola': (0, (4, .66)),
    'coda': {'su': (10, 24), 'forza': .8, 'freq': 1.4, 'lato': (0, (11, .34)), 'dopo': .20}}
ANDATURE['tigre:corsa'] = {
    'quadri': 18, 'va': 4.7, 'ps': (0, 4), 'pd': (1.8, 4), 'ad': (8, 4), 'as': (9.8, 4),
    'davanti': {'centro': -.10, 'alza': .33, 'oltre': (.10, .20), 'tallone': (-8, 42, 70), 'largo': -.06}, 'giri': 12,
    'dietro': {'centro': .20, 'alza': .23, 'oltre': (.18, .18), 'tallone': (-4, 22, 48), 'largo': -.04},
    'groppa': (-.075, (.060, .62), (.022, .88, 2)), 'spalle': (-.115, (.072, .18), (.022, .88, 2)), 'arco': (4, (36, .93)), 'scapola': (.050, .080),
    'rolla': (0, (2.5, .2)), 'rolla_petto': (0, (3, .75)), 'spinta': (0, (.05, .40)),
    'testa_alta': -.26, 'testa_segue': .22, 'guarda': (-3, (3, .25)),
    'coda': {'su': (14, 22), 'forza': .8, 'freq': 1.5}}

# Le scimmie: camminano incrociate (la mano dopo il piede opposto) dondolando le spalle; di corsa rimbalzano: giù le due mani sulle nocche, i piedi passano in mezzo e
# le superano, e via di nuovo.
ANDATURE['scimmia:passo'] = {
    'quadri': 24, 'va': 1.75, 'ps': (0, 12), 'ad': (6.5, 12), 'pd': (12, 12), 'as': (18.5, 12),
    'davanti': {'centro': -.14, 'alza': .17, 'oltre': (.04, .06), 'tallone': (18, 44, 58), 'largo': .0, 'giro': .05},
    'dietro': {'centro': .02, 'alza': .13, 'oltre': (.03, .05), 'tallone': (-4, 26, 40), 'largo': .02, 'giro': .04},
    'groppa': (-.020, (.022, .12, 2)), 'spalle': (-.050, (.026, .10, 2)), 'arco': (2, (4, .0, 2)), 'scapola': (.040, .050),
    'imbarda': (0, (-8, .02)), 'imbarda_petto': (0, (7, .28)), 'rolla': (0, (6, .26)), 'rolla_petto': (0, (-6, .52)), 'ondeggia': (0, (.026, .26)),
    'testa_alta': -.05, 'testa_nodo': (0, (.016, .20, 2)), 'guarda': (0, (4, .28, 2)), 'ciondola': (0, (6, .70)), 'testa_pende': (0, (4, .60)),
    'coda': {'su': (8, 10), 'forza': .7, 'freq': 1.6, 'lato': (0, (9, .34))}}
ANDATURE['scimmia:corsa'] = {
    'quadri': 16, 'va': 4.4, 'ad': (0, 4), 'as': (1.2, 4), 'ps': (6.8, 3.6), 'pd': (7.8, 3.6),
    'davanti': {'centro': -.08, 'alza': .34, 'oltre': (.06, .12), 'tallone': (16, 50, 60), 'largo': .0, 'giro': .06},
    'dietro': {'centro': .07, 'alza': .24, 'oltre': (.10, .05), 'tallone': (-4, 34, 50), 'largo': .06, 'giro': .06},
    'groppa': (.02, (.095, .27), (.020, .84, 2)), 'spalle': (-.05, (.085, .74), (.020, .84, 2)), 'arco': (4, (26, .33)), 'scapola': (.040, .060),
    'rolla': (0, (3, .5)), 'rolla_petto': (0, (4, .1)), 'spinta': (0, (.04, .70)),
    'testa_alta': -.08, 'testa_segue': .30, 'guarda': (0, (6, .70)),
    'coda': {'su': (14, 6), 'forza': .8, 'freq': 1.8}}
ANDATURE['scimmia_urlatrice:passo'] = {**ANDATURE['scimmia:passo'], 'quadri': 26, 'va': 1.6, 'ps': (0, 13.5), 'ad': (7, 13.5), 'pd': (13, 13.5), 'as': (20, 13.5),
    'rolla': (0, (7, .26)), 'rolla_petto': (0, (-8, .52)), 'ondeggia': (0, (.032, .26)), 'testa_alta': -.07}
ANDATURE['scimmia_urlatrice:corsa'] = {**ANDATURE['scimmia:corsa'], 'quadri': 17, 'va': 4.0, 'ad': (0, 4.6), 'as': (1.4, 4.6), 'ps': (7.4, 4.2), 'pd': (8.6, 4.2)}

# Le specie nate sullo scheletro di un'altra (effetti/belve.py) si muovono come lei finché qui non hanno righe loro.
COME = {'leone': 'tigre', 'volpe': 'sciacallo'}


def di(specie):
    """Passo e corsa di una specie: {azione: andatura}. Vuoto per chi non è disegnato qui."""
    return {specie + x: a for x in (':passo', ':corsa') for a in [ANDATURE.get(specie + x) or ANDATURE.get(COME.get(specie, '') + x)] if a}
