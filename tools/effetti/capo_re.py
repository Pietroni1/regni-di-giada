"""Il Re del Miraggio Rosso (terrecotte.py --capo re): il sovrano di una città che il deserto ha inghiottito, e che lui continua a vedere.

La corona è la sua città: mura, sette torri, il palazzo con la cupola d'oro, le finestre ancora accese. Da un lato è intera; dall'altro le mura sono crollate, e la
sabbia che ha coperto quel quartiere gli scende dalla nuca sulle spalle e diventa il manto: una duna sull'altra, con le cupole e le torri che ne spuntano ancora.
Una notte lo ha preso il fulmine: la sabbia è diventata vetro sulla spalla e sul braccio sinistri, giù per il petto fino allo specchio tondo in cui la città è
capovolta e intera (la disegna `capo_re.gdshader`). Lo scettro è quel fulmine: un tubo di sabbia fusa con in cima un sole di vetro. Alla cintura porta ancora le chiavi
delle porte, sul pannello le sette porte ricamate, ai piedi i sandali che non lasciano impronte; dagli orli della veste la sabbia non smette di cadere.

Il corpo è roccia tagliata a lastre (`_roccia`): poche e grosse, inclinate e diverse fra loro, una sottile ogni due o tre; le righe fini le dipinge lo shader seguendo
la stessa onda (`_onda` qui, `onda_strati` là: se cambia una cambia anche l'altra).

Materiali: 0 roccia rossa, 1 manto di dune, 2 intonaco della città, 3 stoffa viola (fodera, pannello, impugnatura), 4 oro, 5 vetro del fulmine, 6 specchio, 7 sabbia
sciolta che scorre, 8 (lo mette il vuoto: le finestre e gli occhi accesi), 9 il cuore chiaro della roccia, 10 ocra, 11 crema, 12 la riga viola, 13 mattone scuro.
Le parti (il secondo numero): 0 busto, 1 braccia, 2 veste sulle cosce, 3 fianchi, cintura e chiavi, 4 avambracci, 5 testa, 6 collo, vita e mani, 7 stinchi e piedi, 9 lo
scettro, l'anello e la città del miraggio, 10 la corona, 11 il manto, 12 le spalle.

`arma_re` lo scettro; `anello_re` il cerchio di vetro spezzato e `miraggio_re` la città intera, che `capi.gd` appende e fa girare o tremare.
"""
from cavi_forme import *
from cavi_argilla import _lungo_stinco

ZC = -0.024
ZT = -0.030                                                    # l'asse della corona e della rupe che la regge

# ------------------------------------------------------------------ gli strati: lastre di roccia tagliate dal vento
def _pila(strati, da=0.0):
    """La pila degli strati, dal basso: da (spessore, quanto sporge, materiale, quanto pende in x e in z) a (dove comincia, sporge, materiale, pende, pende)."""
    y, esce = da, []
    for sp, sporge, m, a, b in strati:
        esce.append((y, sporge, m, a, b)); y += sp
    return np.array(esce + [(y, 0.5, strati[-1][2], 0.0, 0.0)])


# i materiali della roccia: 0 rosso, 9 il cuore chiaro (dove uno strato manca), 10 ocra, 11 crema, 12 viola, 13 mattone scuro. Spessori diversi, uno sottile ogni due o
# tre grossi; ognuno pende di qualche grado per conto suo, perciò dove due si avvicinano quello in mezzo si assottiglia e sparisce
# la veste: strati che scendono in fuori tutti insieme, a onde lunghe (come le pareti pettinate dal vento), quasi a filo; ogni tanto uno fa davvero cornice
VESTE_S = _pila(((0.135, 0.80, 0, 0.02, -0.02), (0.030, 0.00, 11, -0.02, 0.02), (0.160, 0.95, 0, 0.03, 0.02), (0.070, 0.35, 13, -0.03, -0.03), (0.130, 0.92, 10, 0.02, 0.03), (0.029, 0.00, 11, 0.03, -0.02), (0.170, 0.95, 0, -0.03, 0.02), (0.032, 0.05, 12, 0.02, 0.03),
                 (0.105, 0.70, 13, -0.02, -0.03), (0.150, 0.95, 10, 0.03, 0.02), (0.029, 0.00, 11, -0.02, 0.02), (0.125, 0.85, 0, 0.02, -0.03), (0.060, 0.35, 13, 0.03, 0.02), (0.110, 0.90, 10, -0.03, -0.02), (0.029, 0.00, 11, 0.02, 0.03), (0.120, 0.85, 0, 0.03, -0.02),
                 (0.100, 0.60, 13, -0.02, 0.02), (0.160, 0.80, 0, 0.0, 0.0)))
# il torace: gli strati cadono dove cadono i muscoli (una riga rientrata fra un addominale e l'altro, una sotto ai pettorali, una a mezzo petto)
TORSO_S = _pila(((0.075, 0.70, 13, 0.03, 0.03), (0.088, 0.85, 0, -0.03, 0.04), (0.026, 0.00, 11, 0.04, -0.03), (0.078, 0.80, 10, -0.05, 0.03), (0.084, 0.92, 0, 0.05, 0.02), (0.028, 0.00, 12, -0.05, 0.05), (0.054, 0.50, 13, 0.04, -0.03),
                 (0.110, 1.00, 0, -0.03, 0.03), (0.026, 0.08, 11, 0.06, -0.03), (0.076, 0.90, 10, -0.06, -0.03), (0.060, 0.60, 13, 0.05, 0.04), (0.100, 0.80, 0, 0.0, 0.0)), 1.280)
# la rupe dietro alla testa, che regge le mura
RUPE_S = _pila(((0.070, 0.75, 13, 0.04, 0.05), (0.022, 0.05, 11, -0.04, 0.05), (0.086, 0.90, 0, 0.05, -0.04), (0.050, 0.50, 10, -0.06, 0.04), (0.092, 0.85, 13, 0.05, 0.03), (0.100, 0.70, 0, 0.0, 0.0)), 2.000)
# le braccia: dal polso alla spalla
BRACCIA_S = _pila(((0.120, 0.7, 13, 0.10, 0.05), (0.075, 0.9, 0, -0.12, 0.06), (0.020, 0.1, 11, 0.08, -0.08), (0.066, 0.6, 10, -0.06, 0.12), (0.090, 0.9, 0, 0.12, -0.05), (0.020, 1.1, 11, -0.08, 0.10), (0.060, 0.6, 13, 0.10, 0.08), (0.084, 0.9, 10, -0.12, -0.06),
                   (0.022, 0.1, 12, 0.06, 0.10), (0.078, 0.8, 0, 0.12, 0.05), (0.056, 0.5, 13, -0.08, -0.12), (0.020, 1.1, 11, 0.10, 0.06), (0.090, 0.8, 0, -0.10, 0.08), (0.080, 0.6, 10, 0.08, -0.06), (0.100, 0.8, 0, 0.0, 0.0)))


def _onda(lati, scende=0.22, larga=0.020):
    """Di quanto si alza o si abbassa ogni strato, punto per punto (la stessa per tutti: gli strati non si incrociano mai). Le righe sottili dello shader la seguono."""
    a, b = lati; return 0.0055 * np.sin(9.0 * a + 5.0 * b + 2.0) + 0.0040 * np.sin(17.0 * b - 7.0 * a) - scende * a + larga * (0.65 * np.sin(6.0 * a + 3.5 * b + 0.4) + 0.35 * np.sin(11.0 * b - 5.0 * a))


def _roccia(s, p, corpo, quota, lati, pila, sporge=0.020, piatta=0.70, manca=(), an=None, fondo=0.026, sotto=0.011, scende=0.0, larga=0.0, nascosto=None, frastaglio=0.42):
    """Aggiunge a `s` un corpo tagliato a lastre. `corpo(k)`: la distanza dal corpo liscio coi punti portati alla quota `k`: ogni lastra ha quasi la forma che il corpo
    ha a metà della sua altezza, perciò la faccia è piatta, l'orlo di sopra è netto, e i muscoli si leggono negli scalini. `lati`: le due coordinate di traverso (gli
    strati pendono; `scende`: quanto scendono tutti insieme andando in fuori; `larga`: quanto ondeggiano). `manca`: (strato, da che parte, mezza larghezza in radianti): lì la lastra è caduta e si vede il cuore chiaro."""
    n = len(pila) - 1; onda = _onda(lati, scende, larga)
    B = (pila[None, :, 0] + pila[None, :, 3] * lati[0][:, None] + pila[None, :, 4] * lati[1][:, None] + onda[:, None]).astype(np.float32); B = np.maximum.accumulate(B, axis=1); q = quota.astype(np.float32); dove = np.clip((B < q[:, None]).sum(1) - 1, 0, n - 1)
    cuore = corpo(quota) + fondo; dd, mm = cuore, np.full(len(p), 9.0); righe = np.arange(len(p)); grezzo = rumore(p, 26.0, 7) - 0.5
    for salto in (0, 1, -1):
        i = np.clip(dove + salto, 0, n - 1); lo, hi = B[righe, i].astype(float), B[righe, i + 1].astype(float); k = quota + piatta * ((lo + hi) / 2 - quota)
        d = corpo(np.where(salto == 0, k, np.clip(k, lo, hi))) - sporge * (pila[i, 1] - 0.5) + sotto * np.clip(1 - (quota - lo) / 0.024, 0, 1) ** 1.3; tolto = np.full(len(p), -9.0)
        for quale, verso, mezzo in manca:
            da = np.abs(np.arctan2(np.sin(an - verso - 5.0 * (quota - (lo + hi) / 2)), np.cos(an - verso - 5.0 * (quota - (lo + hi) / 2)))) - mezzo + 3.0 * (quota - (lo + hi) / 2) - frastaglio * grezzo; tolto = np.where(i == quale, np.maximum(tolto, -da * 0.22), tolto)
        lastra = np.maximum(np.maximum(d, tolto), np.maximum(lo - quota, quota - hi) - 0.0018); m = pila[i, 2]; mm = np.where(lastra < dd, m, mm); dd = np.minimum(dd, lastra)
    if nascosto is not None:                                   # la parte coperta dal manto: liscia, che i triangoli vadano dove si guarda
        dd = np.where(nascosto, cuore - fondo + 0.004, dd); mm = np.where(nascosto, 13, mm)
    if s.d is None:
        s.d, s.m = dd, mm
    else:
        s.m = np.where(dd < s.d, mm, s.m); s.d = np.minimum(s.d, dd)
    return s


def _solo(p, c, raggio, f, quanti=1):
    """Un particolare piccolo si calcola solo attorno a dov'è (a meno di `raggio` da c); altrove basta sapere che è lontano. `f` rende una distanza, o `quanti`."""
    d = np.linalg.norm(p - V(*c), axis=1) - raggio; v = d < 0; esce = [d + 0.03 for _ in range(quanti)]
    if v.any():
        r = f(p[v]); r = r if quanti > 1 else (r,)
        for i in range(quanti):
            esce[i][v] = r[i]
    return esce if quanti > 1 else esce[0]


def _arco(u, v, w, h):
    """Una porta ad arco a punta, larga 2w e alta da -h a h: distanza alla buona."""
    alto = np.clip((v - (h - 1.7 * w)) / (1.7 * w), 0, 1); return np.maximum(np.abs(u) - w * np.sqrt(np.clip(1.0 - alto ** 1.7, 0, 1)), np.maximum(-h - v, v - h))


def _ripeti(x, passo):
    """Lo stesso disegno ogni `passo`: dove si è dentro alla copia più vicina."""
    return (x / passo - np.floor(x / passo + 0.5)) * passo


# ------------------------------------------------------------------ la città
CUPOLA_H = np.array([-0.04, 0.0, 0.10, 0.28, 0.48, 0.66, 0.82, 0.93, 1.0]); CUPOLA_R = np.array([0.93, 0.95, 1.05, 1.08, 0.94, 0.66, 0.33, 0.13, 0.0])


def _cupola(ro, h, r, alta, an=None, spicchi=10):
    """Una cupola a goccia di raggio r e alta `alta`, col piede a h = 0; con `an` è fatta a spicchi."""
    rr = r * np.interp(h / alta, CUPOLA_H, CUPOLA_R) * (1.0 if an is None else 0.955 + 0.075 * np.abs(np.cos(an * spicchi / 2)) ** 0.7); return np.maximum((ro - rr) * 0.80, np.maximum(-0.004 - h, h - alta))


def _torre(q, r, alta, cima, file=2, facce=5, seme=0, sfasa=0.0):
    """Una torre, nelle sue misure (q: il punto visto da lei, il piede nell'origine): (intonaco, oro, vetro, finestre). `cima`: cupola, faro, vento (la torre
    quadrata che prende l'aria), gradoni, merli o rotta. Sotto al piede si stringe a mensola: le torri sporgono dalle mura."""
    x, h, z = q.T; ro = np.hypot(x, z); an = np.arctan2(x, z); far = np.full(len(q), 9.0); oro, vetro, fin = far, far, far; quadra = cima in ('vento', 'gradoni')
    if quadra:
        c, t = np.cos(sfasa), np.sin(sfasa); x, z = x * c - z * t, x * t + z * c; ro = np.maximum(np.abs(x), np.abs(z)); u = np.where(np.abs(x) > np.abs(z), z, x)
    rr = r * np.interp(h, [-0.120, -0.060, -0.010, 0.0, alta], [0.30, 0.78, 1.10, 1.10, 1.02 if cima != 'faro' else 0.76]); tondo = lambda k: np.maximum(ro - r * k, 0)
    if not quadra:
        u = _ripeti(an + sfasa, 2 * np.pi / facce) * r
    if cima == 'gradoni':                                      # tre cubi uno sull'altro
        m = np.maximum(ro - rr, np.maximum(-0.120 - h, h - alta * 0.62)); m = np.minimum(m, np.maximum(ro - r * 0.76, np.maximum(-h, h - alta * 0.84))); m = np.minimum(m, np.maximum(ro - r * 0.54, np.maximum(-h, h - alta)))
        for hh, k in ((0.62, 1.10), (0.84, 0.86), (1.0, 0.64)):
            m = np.minimum(m, np.maximum(ro - r * k, np.abs(h - alta * hh + 0.004) - 0.0090))
        vetro = _cupola(np.hypot(x, z), h - alta - 0.002, r * 0.52, r * 1.25); oro = capsula(q, V(0, alta + r * 1.0, 0), V(0, alta + r * 1.75, 0), 0.0090, 0.0065)
        fin = np.maximum(np.minimum(np.minimum(_arco(np.abs(u) - r * 0.45, h - alta * 0.44, 0.0100, 0.0250), _arco(u, h - alta * 0.73, 0.0105, 0.0200)), _arco(np.abs(u) - r * 0.45, h - alta * 0.10, 0.0095, 0.0180)), np.maximum(r * np.interp(h / alta, [0.60, 0.64], [1.0, 0.76]) - 0.017 - ro, ro - r * 1.35)); return m, oro, vetro, fin
    m = np.maximum(ro - rr, np.maximum(-0.120 - h, h - alta))
    if cima == 'faro':                                         # il faro delle carovane: la scala gli gira attorno, la lanterna è ancora accesa
        giri = h / 0.105 - an / (2 * np.pi); m = np.minimum(m, np.maximum(ro - rr - 0.0085, np.maximum(np.abs(giri - np.floor(giri) - 0.5) * 0.105 - 0.0100, np.maximum(-h, h - alta + 0.02))))
        s2 = r * 0.66; m = np.minimum(m, np.maximum(ro - r * 1.12, np.abs(h - alta) - 0.0100)); pil = np.maximum(np.abs(_ripeti(an, np.pi / 2) * s2) - 0.0090, np.abs(ro - s2) - 0.0090); m = np.minimum(m, np.maximum(pil, np.maximum(alta - h, h - alta - 0.074)))
        fin = np.maximum(ro - s2 * 0.90, np.maximum(alta + 0.010 - h, h - alta - 0.068)); m = np.minimum(m, np.maximum(ro - s2 * 0.78, np.maximum(alta - h, h - alta - 0.074))); m = np.minimum(m, np.maximum(ro - r * 0.98, np.abs(h - alta - 0.076) - 0.0090))
        oro = np.maximum((ro - r * 0.96 * np.clip(1 - (h - alta - 0.080) / 0.105, 0, 1) ** 0.75) * 0.80, alta + 0.080 - h); oro = np.minimum(oro, capsula(q, V(0, alta + 0.165, 0), V(0, alta + 0.232, 0), 0.0092, 0.0065)); fin = np.maximum(fin, -9.0)
        for i in range(file):                                  # le finestrelle salgono con la scala
            g = an - 2 * np.pi * (i * 0.62 + 0.1) - sfasa; g = np.arctan2(np.sin(g), np.cos(g)); fin = np.minimum(fin, np.maximum(_arco(g * r, h - 0.055 - 0.088 * i, 0.0092, 0.0190), np.maximum(rr - 0.017 - ro, ro - r * 1.4)))
        return m, oro, vetro, fin
    m = np.minimum(m, np.maximum(ro - r * 1.24, np.abs(h - alta + 0.018) - 0.0100)); m = np.minimum(m, np.maximum(ro - r * 1.12, np.abs(h - alta + 0.036) - 0.0095))          # il ballatoio, che sporge
    if cima in ('merli', 'rotta', 'vento'):
        merlo = np.cos(an * 7) > -0.15 if not quadra else np.abs(np.abs(u) - r * 0.62) < r * 0.30
        m = np.minimum(m, np.maximum(np.abs(ro - r * 1.10) - 0.0090, np.maximum(alta - 0.02 - h, h - alta - np.where(merlo, 0.021, 0.002))))
    if cima == 'cupola':
        oro = np.minimum(_cupola(ro, h - alta - 0.004, r * 1.06, r * 2.45, an, 8), capsula(q, V(0, alta + r * 2.1, 0), V(0, alta + r * 3.15, 0), 0.0088, 0.0065)); oro = np.minimum(oro, np.linalg.norm(q - V(0, alta + r * 2.68, 0), axis=1) - 0.0130)
    if cima == 'vento':                                        # le bocche alte che prendono l'aria, e i pali che sporgono
        oro = np.maximum(np.abs(ro - r * 1.14) - 0.0090, np.abs(h - alta + 0.018) - 0.0075); fin = np.maximum(np.maximum(np.abs(np.abs(u) - r * 0.34) - 0.0090, np.abs(h - alta + 0.082) - 0.0330), rr - 0.018 - ro)
        for hh in (0.150, 0.205):
            m = np.minimum(m, np.maximum(np.hypot(np.abs(u) - r * 0.50, h - alta + hh) - 0.0072, ro - r * 1.50))
        fin = np.minimum(fin, np.maximum(_arco(u, h - alta + 0.180, 0.0098, 0.0200), rr - 0.017 - ro)); file = 0
    for i in range(file):                                      # le finestre, una fila ogni sette centimetri a scendere dal ballatoio, sfalsate
        uu = _ripeti(an + sfasa + (i % 2) * np.pi / facce, 2 * np.pi / facce) * r; fin = np.minimum(fin, _arco(uu, h - alta + 0.080 + 0.074 * i, 0.0100, 0.0225))
    fin = np.maximum(fin, np.maximum(rr - 0.017 - ro, ro - r * 1.35))
    if cima == 'rotta':
        orlo = h - alta + 0.060 + 0.9 * (x * 0.5 - z * 0.3) + 0.055 * (rumore(q, 34.0, 60 + seme) - 0.5) + 0.020 * (rumore(q, 80.0, 61 + seme) - 0.5); m = np.maximum(m, orlo); fin = np.minimum(fin, np.maximum(ro - r * 0.92 + 0.0170, alta - 0.17 - h))
    return m, oro, vetro, fin


def _casa(p, c, mezzo, verso, tetto=False):
    """Una casa: un cubo col parapetto, una porta e due finestre accese sul davanti. (intonaco, finestre, cupolina)"""
    q = (p - V(*c)) @ giro(1, verso); x, h, z = q.T; a, b, l = mezzo
    m = np.maximum(np.maximum(np.abs(x) - a, np.abs(z) - l), np.maximum(-0.08 - h, h - b)); m = np.minimum(m, np.maximum(np.maximum(np.abs(np.maximum(np.abs(x) - a, np.abs(z) - l) + 0.003) - 0.0080, -h + b - 0.01), h - b - 0.011))
    f = np.maximum(np.minimum(_arco(np.abs(x) - a * 0.48, h - b + 0.031, 0.0090, 0.0165), _arco(x, h - b + 0.082, 0.0105, 0.0190)), np.maximum(l - 0.016 - z, z - l - 0.02))
    return m, f, _cupola(np.hypot(x, z), h - b, min(a, l) * 0.74, min(a, l) * 1.30) if tetto else np.full(len(p), 9.0)


CROLLO = np.radians(-128.0)                                    # da che parte la città è caduta: dietro, alla sua destra
#          angolo, distanza dall'asse, raggio, piede, alta, cima, storta (avanti, di lato), file di finestre, di quanto è girata
TORRI = ((45.0, 0.206, 0.0450, 2.395, 0.325, 'cupola', (0, 0), 3, 0.10), (-50.0, 0.206, 0.0390, 2.395, 0.290, 'vento', (0, 0), 0, 0.88), (88.0, 0.208, 0.0470, 2.395, 0.420, 'faro', (0, 0), 4, 0.60),
         (-94.0, 0.206, 0.0430, 2.395, 0.250, 'rotta', (0, 6), 2, 0.40), (-150.0, 0.205, 0.0390, 2.375, 0.150, 'merli', (-14, 15), 1, 0.70), (138.0, 0.200, 0.0430, 2.395, 0.245, 'gradoni', (0, 0), 0, -0.72))
#          angolo, distanza, piede, (mezza larghezza, altezza, mezza profondità), verso, cupolina
CASE = ((22, 0.140, 2.462, (0.030, 0.100, 0.028), 24, False), (-24, 0.140, 2.462, (0.034, 0.078, 0.028), -22, True), (62, 0.136, 2.452, (0.034, 0.094, 0.030), 60, False), (-74, 0.132, 2.452, (0.034, 0.112, 0.030), -72, True),
        (110, 0.140, 2.452, (0.038, 0.084, 0.030), 106, True), (166, 0.134, 2.452, (0.040, 0.094, 0.030), 168, False), (-172, 0.138, 2.440, (0.030, 0.064, 0.026), -168, False), (-112, 0.120, 2.430, (0.030, 0.060, 0.028), -100, False))


# le stesse torri, quando c'erano tutte: è la città che lui vede ancora
TORRI_INTERE = TORRI[:3] + ((-94.0, 0.206, 0.0430, 2.395, 0.350, 'cupola', (0, 0), 3, 0.40), (-150.0, 0.205, 0.0390, 2.395, 0.300, 'vento', (0, 0), 0, 0.70)) + TORRI[5:]


def corona(p, st):
    """La città: l'anello delle mura col portone sulla fronte, le torri, le case che salgono, il palazzo in cima. Dietro a destra non c'è più; con `intera` c'è ancora
    tutto: è il miraggio (sta capovolto sopra la corona: capi.gd)."""
    intera = st.get('intera', False)
    s = Coccio(p); x, y, z = p.T; zz = z - ZT; ro = np.hypot(x, zz); an = np.arctan2(x, zz)
    da = np.arctan2(np.sin(an - CROLLO), np.cos(an - CROLLO)); rovina = np.exp(-(da / 0.50) ** 2) * (not intera); sgr = rumore(p, 30.0, 5) - 0.5
    # il colle su cui sale la città, e sotto le mensole che la reggono
    colle = np.interp(ro, [0.0, 0.06, 0.12, 0.17, 0.22], [2.560, 2.548, 2.490, 2.452, 2.440]) - 0.030 * rovina
    s.piu(np.maximum(ro - np.interp(y, [2.300, 2.345, 2.46], [0.166, 0.176, 0.204]), np.maximum(y - colle, 2.318 - y)), 0, 0)
    # le mura: si aprono verso l'alto come una corona, coi merli
    R = np.interp(y, [2.350, 2.480], [0.183, 0.213]); cima = 2.474 + np.where(np.cos(an * 26) > -0.10, 0.0240, 0.0) - 0.150 * rovina - 0.060 * sgr * (rovina > 0.25)
    s.piu(np.maximum(np.abs(ro - R) - 0.0130, np.maximum(2.345 - y, y - cima)), 0.0, 2)
    s.piu(np.maximum(np.abs(ro - R - 0.004) - 0.0170, np.maximum(np.abs(y - 2.450) - 0.0080, y - cima + 0.004)), 0.002, 2)
    s.piu(np.maximum(np.abs(ro - 0.187) - 0.0175, np.abs(y - 2.349) - 0.0150), 0.002, 4)                                            # la fascia d'oro della corona
    s.piu(np.hypot(ro - 0.2060, y - 2.3645) - 0.0090, 0.002, 4); s.piu(np.hypot(ro - 0.2040, y - 2.3330) - 0.0085 - 0.0045 * np.cos(an * 40), 0.002, 4)
    archi = np.maximum(_arco(_ripeti(an, 2 * np.pi / 20) * 0.205, y - 2.410, 0.0105, 0.0225), np.maximum(np.maximum(R - 0.018 - ro, ro - R - 0.03), 0.40 - np.abs(an))); s.scava(np.maximum(archi, y - cima + 0.012))
    # il portone sulla fronte: alto come una torre, con le due torrette
    u, v, k = x, y - 2.350, zz - 0.200
    s.piu(np.maximum(np.maximum(np.abs(u) - 0.060, np.abs(k) - 0.028), np.maximum(-0.012 - v, v - 0.250 - np.where(np.cos(u * 175) > -0.1, 0.020, 0.0))), 0.0, 2); s.piu(np.maximum(np.maximum(np.abs(u) - 0.066, np.abs(k) - 0.034), np.abs(v - 0.236) - 0.0085), 0.002, 4)
    s.meno(np.maximum(_arco(u, v - 0.104, 0.0440, 0.1020), 0.018 - k), 0.001); s.piu(np.maximum(np.maximum(np.abs(_arco(u, v - 0.098, 0.0400, 0.0950)) - 0.0075, np.abs(k - 0.018) - 0.0140), -v), 0.001, 4); s.scava(np.maximum(_arco(u, v - 0.097, 0.0362, 0.0915), np.maximum(0.000 - k, k - 0.05)))
    e = np.stack([np.abs(u) - 0.068, v, k - 0.004], 1); r2 = np.hypot(e[:, 0], e[:, 2]); s.piu(np.maximum(r2 - 0.0215 * np.interp(v, [-0.05, 0.0], [0.45, 1.0]), np.maximum(-0.05 - v, v - 0.290)), 0.002, 2)
    for h in (0.105, 0.282):
        s.piu(np.maximum(r2 - 0.0265, np.abs(v - h) - 0.0085), 0.002, 4)
    s.piu(_cupola(r2, v - 0.290, 0.0245, 0.056), 0.002, 5); s.piu(capsula(e, V(0, 0.335, 0), V(0, 0.378, 0), 0.0085, 0.0062), 0.002, 4)
    # le case
    for i, (g, dist, giu, mezzo, verso, tetto) in enumerate(CASE):
        b = np.radians(g); c = (np.sin(b) * dist, giu, ZT + np.cos(b) * dist); m, f, cu = _solo(p, (c[0], giu + 0.03, c[2]), 0.175, lambda w: _casa(w, c, mezzo, verso, tetto), 3)
        s.piu(m, 0.002, 2); s.piu(cu, 0.002, 4 if i in (1, 4) else 5); s.scava(f)
    # il palazzo: un tamburo di archi accesi, la cupola d'oro a spicchi, in cima il sole del suo casato
    q = p - V(0, 2.548, ZT); h = q[:, 1]; ott = np.max([np.abs(q[:, 0] * np.cos(b) + q[:, 2] * np.sin(b)) for b in np.arange(4) * np.pi / 4], 0)
    s.piu(np.maximum(ott - 0.0850, np.maximum(-0.05 - h, h - 0.030)), 0.002, 2); s.piu(np.maximum(ott - 0.0720, np.maximum(-0.05 - h, h - 0.130)), 0.002, 2); s.piu(np.maximum(ott - 0.0830, np.abs(h - 0.128) - 0.0095), 0.002, 4)
    s.scava(np.maximum(_arco(_ripeti(an, np.pi / 4) * 0.074, h - 0.076, 0.0150, 0.0360), np.maximum(0.052 - ro, ro - 0.092)))
    s.piu(_cupola(ro, h - 0.136, 0.0800, 0.150, an, 12), 0.002, 4); s.piu(capsula(q, V(0, 0.262, 0), V(0, 0.310, 0), 0.0110, 0.0085), 0.003, 4)
    t = np.arctan2(q[:, 0], h - 0.350); s.piu(np.maximum(np.hypot(q[:, 0], h - 0.350) - 0.0290 - 0.0230 * np.clip(np.cos(t * 9), 0, 1), np.abs(q[:, 2]) - 0.0090), 0.001, 4); s.piu(ellissoide(q, (0, 0.350, 0), (0.0240, 0.0240, 0.0170)), 0.001, 5)
    # le torri
    for i, (g, dist, r, giu, alta, cima_, storta, file, sfasa) in enumerate(TORRI_INTERE if intera else TORRI):
        b = np.radians(g); c = V(np.sin(b) * dist, giu, ZT + np.cos(b) * dist); M = giro(0, storta[0]) @ giro(2, storta[1])
        m, o, vt, f = _solo(p, c + V(0, alta * 0.55, 0), alta * 0.62 + 0.150, lambda w: _torre((w - c) @ M, r, alta, cima_, file, 5, i, sfasa + b), 4); s.piu(m, 0.002, 2); s.piu(o, 0.002, 4); s.piu(vt, 0.002, 5); s.scava(f)
    if intera:
        return s.fine(0.0, 601, 22.0, 0.0)
    # il quartiere caduto: macerie, e la sabbia che lo ha coperto e scende per la rupe
    cb = lambda g, d, yy: (np.sin(CROLLO + np.radians(g)) * d, yy, ZT + np.cos(CROLLO + np.radians(g)) * d)
    sabbia = catena(p, *curva([cb(4, 0.080, 2.500), cb(0, 0.150, 2.468), cb(-2, 0.198, 2.412), cb(-4, 0.206, 2.335), cb(-6, 0.190, 2.300)], [0.052, 0.062, 0.062, 0.056, 0.050]), 0.010)
    s.piu(sabbia + 0.006 * (rumore(p, 14.0, 8) - 0.5), 0.020, 7)
    for g, d, yy, a, gr in ((18, 0.165, 2.487, 0.026, 20), (-20, 0.176, 2.462, 0.022, 50), (6, 0.196, 2.438, 0.019, 75), (-34, 0.150, 2.482, 0.024, 10), (32, 0.196, 2.430, 0.018, 35)):
        s.piu(scatola(p, cb(g, d, yy), (a, a * 0.62, a * 0.80), 0.003, giro(0, gr) @ giro(2, gr * 1.7)), 0.003, 2)
    return s.fine(0.0010, 601, 22.0, 0.0)


# ------------------------------------------------------------------ la maschera
MASCHERA, SCALA_M = V(0.0, 2.192, 0.006), 1.47


def _capo_re(p):
    return (p - MASCHERA) / SCALA_M


def testa(p, st):
    """La maschera d'oro: serena, senza bocca, gli occhi vuoti. Dalla parte del vento (la sua destra) i lineamenti se ne sono andati, e verso il bordo l'oro è
    consumato fino alla pietra. Dietro, la rupe su cui sta la città, che si allarga verso l'alto, e la sabbia che ne scende."""
    w = _capo_re(p); q = specchia(w); s = Coccio(p); x, y, z = w.T; sc = lambda d: d * SCALA_M
    viva = liscio(-0.030, -0.008, x + 0.012 * (rumore(w * V(1, 1, 0.4), 22.0, 12) - 0.5))                             # 1 dov'è intatta, 0 dove il vento l'ha lisciata
    # la rupe: dal collo si apre fino a reggere le mura
    ro = np.hypot(p[:, 0], p[:, 2] - ZT); an = np.arctan2(p[:, 0], p[:, 2] - ZT); solchi = 0.0070 * np.cos(an * 6 + 2.0 * np.sin(p[:, 1] * 7))
    _roccia(s, p, lambda k: ro - np.interp(k, [2.02, 2.08, 2.15, 2.24, 2.30, 2.340], [0.098, 0.116, 0.132, 0.148, 0.164, 0.180]) - solchi, p[:, 1], (p[:, 0], p[:, 2]), RUPE_S, 0.018, 0.70, ((2, 2.6, 0.40),), an, 0.018, 0.010, frastaglio=0.20); s.d = np.maximum(s.d, np.maximum(fra(p, 2.030, 2.336), p[:, 2] - 0.050))
    # il volto: la fronte alta, le guance piene, il mento stretto; `vivo` ha tutti i segni, `liscia` è lo stesso viso dopo il vento
    f = fondi(ellissoide(w, (0, 0.012, 0.004), (0.0880, 0.1180, 0.1020)), ellissoide(w, (0, -0.058, 0.030), (0.0620, 0.0740, 0.0660)), 0.045); f = fondi(f, ellissoide(q, (0.0440, -0.0240, 0.0660), (0.0330, 0.0300, 0.0270)), 0.040); base = f.copy()
    f = fondi(f, ellissoide(w, (0, -0.112, 0.070), (0.0230, 0.0190, 0.0180)), 0.030)                                                                       # il mento
    naso = catena(w, *curva([(0, 0.056, 0.0960), (0, 0.022, 0.1050), (0, -0.012, 0.1170), (0, -0.032, 0.1200)], [0.0100, 0.0085, 0.0100, 0.0118]), 0.003); ali = ellissoide(q, (0.0110, -0.033, 0.1080), (0.0080, 0.0075, 0.0110))
    arco = catena(q, *curva([(0.0070, 0.0350, 0.1055), (0.0240, 0.0455, 0.1035), (0.0510, 0.0470, 0.0900), (0.0790, 0.0320, 0.0620)], [0.0070, 0.0084, 0.0080, 0.0034]), 0.003); orbita = ellissoide(q, (0.0400, 0.014, 0.1080), (0.0310, 0.0190, 0.0200))
    vivo = Coccio(w); vivo.piu(fondi(fondi(f, naso, 0.008), ali, 0.007)); vivo.meno(orbita, 0.014); vivo.piu(arco, 0.004)
    for l1 in (((0.0120, 0.0070, 0.0955), (0.0260, 0.0190, 0.0985), (0.0460, 0.0200, 0.0900), (0.0690, 0.0090, 0.0720)), ((0.0120, 0.0070, 0.0955), (0.0290, -0.0010, 0.0980), (0.0480, -0.0005, 0.0905), (0.0690, 0.0090, 0.0720))):
        vivo.piu(catena(q, *curva(l1, [0.0040, 0.0058, 0.0058, 0.0040]), 0.002), 0.002)                                                                     # le palpebre
    liscia = togli(fondi(fondi(f, naso + 0.0025, 0.016), arco + 0.0040, 0.022), orbita + 0.0030, 0.020); volto = vivo.d * viva + liscia * (1 - viva)
    # l'oro consumato a strisciate orizzontali, com'è passato il vento: dove manca c'è uno scalino, e sotto la pietra
    str_ = w * V(0.55, 1.0, 0.55) * 3.0; manca = liscio(0.0, 0.05, rumore(str_ * V(1, 3.2, 1), 6.0, 31) * 0.070 + rumore(str_ * V(1, 3.0, 1), 15.0, 32) * 0.030 - 0.050 + (-0.052 - x) * 1.5 - 0.05 * liscio(0.05, 0.0, np.abs(y - 0.0))); volto = volto + 0.0026 * manca
    volto = np.maximum(volto, np.maximum(-0.028 - z, y - 0.112)); s.piu(sc(volto), 0.004, 4); s.m = np.where((manca > 0.5) & (np.abs(sc(volto) - s.d) < 1e-6), 0, s.m)
    s.piu(sc(np.maximum(np.maximum(np.abs(volto - 0.001) - 0.0064, np.abs(z + 0.022) - 0.0075), y - 0.108)), 0.003, 4)                                              # il bordo della maschera
    # il frontale: la strada che sale al portone, a gradini
    s.piu(sc(np.maximum(np.maximum(np.abs(x) - 0.0100 - 0.16 * np.clip(y - 0.050, 0, 1), np.abs(base + 0.0010) - 0.0060 - 0.0022 * np.cos(y * 520)), np.maximum(0.050 - y, y - 0.115))), 0.002, 2)
    # gli occhi: a mandorla dalla parte viva, le palpebre basse; un foro consumato dall'altra
    c = np.clip(1 - ((x - 0.0400) / 0.0290) ** 2, 0, 1); m = 0.0092 + 0.05 * (x - 0.040); s.scava(sc(np.maximum(np.maximum(np.maximum(y - m - 0.0066 * c, m - 0.0058 * c - y), np.abs(x - 0.0400) - 0.0260), 0.04 - z)))
    s.scava(sc(np.maximum(np.maximum(np.hypot((x + 0.0390) * 0.46, y - 0.0080) - 0.0088 - 0.003 * (rumore(w, 60.0, 41) - 0.5), 0.04 - z), x)))
    s.scava(sc(np.maximum(ellissoide(w, (0, 0.005, 0.030), (0.0700, 0.0400, 0.0560)), -0.02 - z)))
    # una lacrima di vetro, dall'occhio che vede ancora: cola lungo la guancia e si ferma in una goccia
    s.piu(sc(np.maximum(np.maximum(np.abs(volto - 0.0022) - 0.0044, np.abs(x - 0.0410 - 0.0030 * np.sin(y * 60)) - np.interp(y, [-0.098, -0.090, -0.082, -0.070, -0.030, 0.0], [0.0, 0.0072, 0.0084, 0.0052, 0.0040, 0.0034])), np.maximum(y - 0.003, -z))), 0.001, 5)
    # i pendenti alle tempie, come quelli dei re di prima: quello dalla parte del vento è spezzato
    for l in (1, -1):
        e = w * V(l, 1, 1)
        for yy, rr in ((0.012, 0.0150), (-0.022, 0.0100), (-0.044, 0.0100), (-0.066, 0.0100), (-0.098, 0.0200)):
            if l > 0 or yy > -0.05:
                s.piu(sc(np.linalg.norm((e - V(0.1030, yy, 0.010)) * V(1.9, 1, 1), axis=1) - rr), 0.002, 4)
    # la sabbia che scende per la rupe
    cb = lambda g, d, yy: (np.sin(CROLLO + np.radians(g)) * d, yy, ZT + np.cos(CROLLO + np.radians(g)) * d)
    col = catena(p, *curva([cb(-4, 0.196, 2.350), cb(-8, 0.172, 2.270), cb(-12, 0.152, 2.180), cb(-10, 0.146, 2.100), cb(-8, 0.156, 2.045)], [0.048, 0.044, 0.048, 0.054, 0.052]), 0.010)
    s.piu(np.maximum(col + 0.005 * (rumore(p, 15.0, 8) - 0.5), fra(p, 2.02, 2.336)), 0.016, 7)
    s.scava(np.maximum(np.hypot(p[:, 0], p[:, 2] + 0.030) - 0.066, p[:, 1] - 2.10))
    return s.fine(0.0010, 611, 18.0, 0.0)


testa.importa = lambda P: 0.7 + 3.3 * liscio(0.045, 0.090, P[:, 2]) * liscio(2.03, 2.07, P[:, 1])


# ------------------------------------------------------------------ il manto: le dune che hanno coperto la città
# il profilo del manto, dall'alto in basso: altezza, quanto è largo, quanto sta indietro
MANTO_Y = np.array([2.08, 1.98, 1.90, 1.78, 1.62, 1.45, 1.28, 1.10, 0.90, 0.70, 0.50, 0.30, 0.08]); MANTO_X = np.array([0.150, 0.270, 0.385, 0.410, 0.395, 0.385, 0.384, 0.400, 0.430, 0.468, 0.514, 0.570, 0.645])
MANTO_Z = np.array([0.130, 0.180, 0.232, 0.272, 0.290, 0.298, 0.314, 0.352, 0.410, 0.478, 0.550, 0.630, 0.725]); ZM = -0.030
# la sabbia che scende dalla corona caduta: a che altezza, da che parte (radianti dal dietro, + = la sua sinistra), quanto è larga (metri)
FIUME = np.array([(2.10, -0.95, 0.034), (1.98, -0.78, 0.030), (1.84, -0.42, 0.026), (1.66, -0.02, 0.027), (1.48, 0.22, 0.031), (1.28, 0.27, 0.037), (1.08, 0.12, 0.046), (0.88, -0.14, 0.062), (0.66, -0.30, 0.088), (0.44, -0.24, 0.135), (0.22, -0.10, 0.215), (0.05, 0.0, 0.300)])[::-1]


def _dietro(p):
    return np.arctan2(p[:, 0], -(p[:, 2] - ZM))


def _manto_a(b, y, fuori=0.0):
    """Un punto sul manto: da che parte (dal dietro), a che altezza, quanto fuori."""
    rx, rz = np.interp(-y, -MANTO_Y, MANTO_X) + fuori, np.interp(-y, -MANTO_Y, MANTO_Z) + fuori; k = 1.0 / np.sqrt((np.sin(b) / rx) ** 2 + (np.cos(b) / rz) ** 2); return V(np.sin(b) * k, y, ZM - np.cos(b) * k)


# le creste delle dune, dall'alto in basso: altezza in mezzo alla schiena, quanto pende verso la sua sinistra, l'onda larga (quanto, dove), quella stretta (quanto, dove), quanto sporge, quanto è lungo il dorso
CRESTE = ((1.900, 0.030, 0.040, 0.4, 0.014, 1.0, 0.026, 0.20), (1.745, -0.075, 0.045, 1.9, 0.018, 0.2, 0.036, 0.26), (1.590, 0.070, 0.050, 3.4, 0.016, 2.6, 0.040, 0.26), (1.395, -0.050, 0.055, 0.9, 0.020, 1.4, 0.050, 0.30),
          (1.235, 0.085, 0.040, 2.4, 0.016, 0.7, 0.036, 0.24), (1.050, -0.080, 0.055, 4.4, 0.022, 2.2, 0.048, 0.32), (0.870, 0.050, 0.060, 0.6, 0.020, 0.1, 0.050, 0.32), (0.655, -0.100, 0.060, 2.9, 0.026, 1.2, 0.056, 0.36), (0.450, 0.080, 0.065, 5.0, 0.024, 2.8, 0.054, 0.36),
          (0.250, -0.060, 0.050, 1.2, 0.028, 0.5, 0.054, 0.36))


def _cresta(i, b):
    y, pende, a1, f1, a2, f2, _, _ = CRESTE[i]; return y + pende * b + a1 * np.sin(1.7 * b + f1) + a2 * np.abs(np.sin(2.6 * b + f2))


def _dune(b, y, quali):
    """Le dune del manto: ognuna sale piano (sopravvento) fino alla sua cresta e lì cade di colpo; dove due creste si incontrano, una inghiotte l'altra."""
    h = np.zeros(len(y))
    for i in quali:
        u = y - _cresta(i, b); alto, lungo = CRESTE[i][6:]; h = np.maximum(h, alto * np.clip(1 - u / lungo, 0, 1) ** 1.35 * liscio(-0.010, 0.006, u))
    return h


def _manto(p, st, quali, largo, giu=None, rientra=0.030):
    """Un guscio del manto con le sue dune (`quali`): finisce sulla cresta dell'ultima, e in cima sta sotto al guscio di sopra. Ci scorre sopra il fiume di sabbia."""
    s = Coccio(p); x, y, z = p.T; b = _dietro(p); rx, rz = np.interp(-y, -MANTO_Y, MANTO_X), np.interp(-y, -MANTO_Y, MANTO_Z); base = ovale(p, (0, ZM), rx, rz)
    su = 2.085 - y if quali[0] == 0 else _cresta(quali[0] - 1, b) + 0.130 - y; dentro = 0.0 if quali[0] == 0 else rientra * liscio(0.0, 0.05, 0.150 - su)
    orlo = _cresta(quali[-1], b) if giu is None else giu; h = _dune(b, y, quali) - (0.0 if quali[0] == 0 else rientra * liscio(0.15, 0.06, su)); fuori = s.fuori = base - h
    lato = (np.abs(b) - largo - 0.11 * (rumore(p, 6.0, 53) - 0.5) - 0.045 * np.sin(y * 19 + np.sign(b))) * 0.33; taglio = np.maximum(np.maximum(orlo - y, -su), lato)
    s.piu(np.maximum(np.maximum(fuori, -(fuori + 0.030)), taglio), 0, 1)
    cen = np.interp(y, FIUME[:, 0], FIUME[:, 1]); meta = np.interp(y, FIUME[:, 0], FIUME[:, 2]) * (1 + 0.22 * np.sin(y * 17 + 1)); w = (b - cen) * np.interp(-y, -MANTO_Y, MANTO_Z)
    fiume = np.maximum(base - 0.6 * h - 0.034 * np.sqrt(np.clip(1 - (w / meta) ** 2, 0, 1)) + 0.05 * np.clip(np.abs(w) / meta - 1, 0, 9), -(fuori + 0.030)); s.piu(np.maximum(fiume, np.maximum(np.maximum(np.maximum(orlo - y, lato), y - 2.285 if quali[0] == 0 else -su), np.abs(w) - meta * 1.3)), 0.012, 7)
    return s, b, base


def _solo_fuori(s):
    """Il quartiere è sepolto nel manto: dalla parte di dentro, che si vede fra le gambe, non deve spuntare."""
    s.d = np.maximum(s.d, -(s.fuori + 0.030)); s.m = np.where(s.fuori < -0.018, 1, s.m); return s


def _giro_manto(b, piega, gira):
    """Come sta chi spunta dal manto: in piedi, piegato in fuori di `piega` gradi."""
    return giro(1, 180 - np.degrees(b)) @ giro(0, piega) @ giro(2, gira)


def _cupola_sepolta(p, s, b, y, dentro, r, piega=30.0, gira=0.0, materiale=4):
    c = _manto_a(b, y, dentro); M = _giro_manto(b, piega, gira)
    def f(w):
        u = (w - c) @ M; ro = np.hypot(u[:, 0], u[:, 2]); an = np.arctan2(u[:, 0], u[:, 2]); tam = np.maximum(ro - r * 1.02, np.maximum(-r * 1.4 - u[:, 1], u[:, 1])); return np.minimum(_cupola(ro, u[:, 1], r, r * 1.95, an, 12), capsula(u, V(0, r * 1.7, 0), V(0, r * 2.5, 0), 0.0115, 0.0080)), tam
    o, m = _solo(p, c, r * 3.2, f, 2); s.piu(m, 0.002, 2); s.piu(o, 0.002, materiale)


def _torre_sepolta(p, s, b, y, dentro, r, alta, cima, piega=30.0, gira=0.0, seme=0, file=2):
    c = _manto_a(b, y, dentro); M = _giro_manto(b, piega, gira); m, o, v, f = _solo(p, c, alta + 0.20, lambda w: _torre((w - c) @ M, r, alta, cima, file, 5, seme, 0.3), 4); s.piu(m, 0.003, 2); s.piu(o, 0.002, 4); s.piu(v, 0.002, 5); s.scava(np.maximum(f, -(s.fuori + 0.008)))


def _muro_sepolto(p, s, b, y, dentro, mezzo, alto, piega=30.0, gira=0.0, archi=3):
    """Un pezzo delle mura, coi merli e gli archi ancora accesi, rotto da un lato."""
    c = _manto_a(b, y, dentro); M = _giro_manto(b, piega, gira)
    def f(w):
        u, v, k = ((w - c) @ M).T; rotto = v - alto - 0.030 + 1.3 * np.clip(u - mezzo * 0.35, 0, 1) + 0.05 * (rumore(w, 30.0, 58) - 0.5); m = np.maximum(np.maximum(np.maximum(np.abs(u) - mezzo, np.abs(k) - 0.017), np.maximum(-0.14 - v, v - alto - np.where(np.cos(u * 130) > 0, 0.024, 0.0))), rotto * 0.6)
        m = np.minimum(m, np.maximum(np.maximum(np.maximum(np.abs(u) - mezzo, np.abs(k) - 0.022), np.abs(v - alto + 0.012) - 0.009), rotto * 0.6)); pas = 2 * mezzo / archi; return m, np.maximum(np.maximum(_arco(_ripeti(u + pas / 2 * (archi % 2 == 0), pas), v - alto + 0.075, pas * 0.27, 0.036), np.abs(k) - 0.035), np.abs(u) - mezzo + 0.010)
    m, v = _solo(p, c, mezzo + alto + 0.12, f, 2); s.piu(m, 0.003, 2); s.scava(np.maximum(v, -(s.fuori + 0.008)))


def manto_spalle(p, st):
    s, b, base = _manto(p, st, (0, 1, 2, 3), np.interp(-p[:, 1], [-1.99, -1.90, -1.80, -1.4], [2.05, 1.80, 1.40, 1.24]))
    # il bavero: la cresta di una duna che gira dietro alla nuca, più alta da una parte
    s.piu(catena(p, *curva([(0.215, 1.945, 0.070), (0.262, 1.985, -0.040), (0.215, 2.060, -0.160), (0.090, 2.125, -0.225), (-0.070, 2.110, -0.225), (-0.205, 2.040, -0.165), (-0.262, 1.980, -0.045), (-0.215, 1.945, 0.070)], [0.034, 0.046, 0.050, 0.050, 0.050, 0.050, 0.046, 0.034]), 0.006), 0.030, 1)
    return s.fine(0.0020, 631, 9.0, 0.0)


def manto_mezzo(p, st):
    s, b, base = _manto(p, st, (4, 5), np.full(len(p), 1.24)); _torre_sepolta(p, s, -0.40, 1.170, -0.05, 0.056, 0.235, 'vento', 26, 13, 12); _muro_sepolto(p, s, -0.88, 1.130, -0.03, 0.090, 0.090, 30, -8)
    return _solo_fuori(s).fine(0.0018, 632, 9.0, 0.0)


def manto_basso(p, st):
    x, y, z = p.T; b = _dietro(p); giu = 0.060 + 0.050 * np.sin(3.1 * b + 0.5) + 0.075 * (rumore(p, 6.0, 57) - 0.3) + 0.020 * np.sin(11 * b)
    su = liscio(-0.50, -0.82, b); giu = giu + su * (0.390 + 0.045 * np.sin(17 * b))      # l'orlo mangiato dal vento: sta dove, in guardia, la gamba destra va indietro
    s, b, base = _manto(p, st, (6, 7, 8, 9), np.interp(-y, [-1.0, -0.2], [1.26, 1.38]), giu)
    _cupola_sepolta(p, s, 0.50, 0.640, -0.050, 0.118, 24, 8); _torre_sepolta(p, s, 0.92, 0.560, -0.05, 0.052, 0.300, 'faro', 24, -12, 13, 3); _torre_sepolta(p, s, 0.12, 0.600, -0.06, 0.044, 0.150, 'gradoni', 28, 10, 14); _muro_sepolto(p, s, -0.80, 0.640, -0.03, 0.100, 0.100, 34, 9)
    return _solo_fuori(s).fine(0.0020, 633, 9.0, 0.0)


# ------------------------------------------------------------------ il corpo: un uomo forte tagliato nella parete di un canyon
def _a_quota(p, k):
    w = p.copy(); w[:, 1] = k; return w


TORSO_Y = [1.30, 1.40, 1.50, 1.60, 1.70, 1.80, 1.87, 1.93, 1.98, 2.03]; TORSO_X = [0.178, 0.180, 0.202, 0.238, 0.272, 0.294, 0.288, 0.244, 0.172, 0.112]; TORSO_Z = [0.136, 0.135, 0.143, 0.158, 0.172, 0.178, 0.168, 0.144, 0.120, 0.102]


def _torso(p):
    """Il torace e la vita di un uomo forte: la forma a V, e davanti i muscoli in rilievo (pettorali larghi e piatti, addominali, costole). Si leggono negli
    scalini della roccia."""
    x, y, z = p.T; ax = np.abs(x); d = ovale(p, (0, ZC), np.interp(y, TORSO_Y, TORSO_X), np.interp(y, TORSO_Y, TORSO_Z)); d = fondi(d, capsula(specchia(p), V(0.020, 2.000, -0.050), V(0.255, 1.925, -0.070), 0.055, 0.066), 0.040); davanti = liscio(-0.02, 0.05, z)
    sotto = 1.712 + 0.55 * np.clip(ax - 0.10, 0, 1) ** 1.5 - 0.18 * np.clip(0.05 - ax, 0, 1); petto = 0.064 * liscio(0.004, 0.040, ax) * liscio(0.275, 0.205, ax) * np.interp(y, [1.70, 1.76, 1.84, 1.93], [1.0, 1.0, 0.72, 0.0]) * liscio(sotto - 0.024, sotto + 0.010, y)
    file = np.interp(y, [1.36, 1.445, 1.455, 1.535, 1.545, 1.625, 1.635, 1.70], [0.4, 1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 3.7]); cuscini = np.abs(np.sin(np.pi * file)) ** 0.55; pancia = 0.020 * liscio(0.002, 0.018, ax) * liscio(0.100, 0.066, ax) * cuscini * liscio(1.715, 1.690, y)
    costole = 0.014 * np.clip(np.sin((y - 0.55 * ax) * 88 + 1.0), 0, 1) ** 0.8 * liscio(0.120, 0.160, ax) * liscio(1.44, 1.50, y) * liscio(1.76, 1.70, y); return d - davanti * (petto + pancia + costole)


def _scheggia(p, a, b, r, lati=5, gira=0.0, pancia=0.30):
    """Un cristallo: un prisma che si allarga appena e finisce a punta."""
    a, b = V(*a), V(*b); w = (b - a) / np.linalg.norm(b - a); lungo = np.linalg.norm(b - a); e = np.cross(w, V(0, 0, 1) if abs(w[2]) < 0.8 else V(0, 1, 0)); e /= np.linalg.norm(e); g = np.cross(w, e); q = p - a; h = q @ w / lungo; u, v = q @ e, q @ g
    d = np.max([u * np.cos(k) + v * np.sin(k) for k in gira + np.arange(lati) * 2 * np.pi / lati], 0) - r * np.interp(h, [-0.10, 0.0, pancia, 1.0], [0.75, 0.90, 1.0, 0.0]); return np.maximum(d * 0.95, (-0.10 - h) * lungo)


FULMINE = [((0.262, 1.950, 0.070), 0.026), ((0.196, 1.892, 0.142), 0.021), ((0.222, 1.832, 0.158), 0.018), ((0.140, 1.782, 0.212), 0.018), ((0.150, 1.728, 0.200), 0.016), ((0.082, 1.672, 0.190), 0.014)]


def busto(p, st):
    s = Coccio(p); x, y, z = p.T; q = specchia(p); corpo = _torso(p); a = np.arctan2(x, z - ZC)
    _roccia(s, p, lambda k: _torso(_a_quota(p, k)), y, (x, z), TORSO_S, 0.022, 0.25, ((4, 0.95, 0.30), (9, -0.50, 0.24)), a, 0.020, 0.008, nascosto=z < -0.100, frastaglio=0.20); s.d = np.maximum(s.d, np.maximum(1.400 - y, y - 2.010))
    # il fulmine: è entrato dalla spalla ed è arrivato fino allo specchio, poi giù
    pt, rg = zip(*FULMINE); s.piu(catena(p, pt, rg, 0.003), 0.003, 5); s.piu(catena(p, [(0.196, 1.892, 0.142), (0.142, 1.908, 0.152), (0.112, 1.876, 0.180), (0.062, 1.884, 0.166)], [0.015, 0.013, 0.010, 0.004], 0.003), 0.003, 5)
    s.piu(catena(p, [(0.040, 1.500, 0.160), (0.070, 1.462, 0.142), (0.044, 1.436, 0.144), (0.052, 1.404, 0.138)], [0.017, 0.015, 0.013, 0.012], 0.003), 0.003, 5)
    # lo specchio, nella sua cornice di raggi, appeso alla catena
    c = V(0.0, 1.598, 0.186); w = (p - c) @ giro(0, -5); u, v, k = w.T; r = np.hypot(u, v); an = np.arctan2(u, v)
    s.piu(np.maximum(np.maximum(np.abs(k + 0.004) - 0.0100, r - 0.112 - 0.038 * np.abs(np.cos(an * 8)) ** 2.2), 0.085 - r), 0.002, 4); s.piu(np.maximum(r - 0.110, np.abs(k + 0.020) - 0.030), 0.004, 4); s.piu(np.hypot(r - 0.103, k - 0.010) - 0.0160 - 0.0022 * np.cos(an * 32), 0.002, 4)
    s.piu(np.maximum(ellissoide(w, (0, 0, 0.000), (0.108, 0.108, 0.030)), r - 0.093), 0.0, 6)
    for l in (1, -1):
        e = p * V(l, 1, 1); s.piu(catena(e, *curva([(0.062, 1.690, 0.206), (0.108, 1.760, 0.226), (0.160, 1.850, 0.186), (0.200, 1.925, 0.116), (0.228, 1.965, 0.050)], [0.0145] * 5), 0.0) - 0.0050 * np.cos((e[:, 0] + e[:, 1]) * 165), 0.003, 4)
    s.scava(np.maximum(corpo + 0.058, y - 1.86)); s.scava(np.maximum(np.linalg.norm(q - V(0.320, 1.886, -0.086), axis=1) - 0.080, 0.240 - np.abs(x))); s.scava(np.maximum(np.hypot(x, z + 0.030) - 0.058, 1.90 - y))
    return s.fine(0.0024, 641, 12.0, 0.0030)


def spalla_vetro(p, st):
    """Dove è entrato il fulmine: la sabbia fusa è schizzata in alto e si è fermata così."""
    s = Coccio(p); x, y, z = p.T; s.piu(ellissoide(p, (0.335, 1.965, -0.065), (0.130, 0.080, 0.140))); s.piu(ellissoide(p, (0.420, 1.930, -0.050), (0.085, 0.075, 0.105)), 0.04); s.d = s.d - 0.010 * (rumore(p, 11.0, 71) - 0.5); s.m[:] = 5
    for i, (a, b, r) in enumerate((((0.330, 1.980, -0.090), (0.520, 2.420, -0.170), 0.050), ((0.380, 1.980, -0.040), (0.660, 2.270, -0.060), 0.046), ((0.400, 1.950, -0.080), (0.745, 2.080, -0.150), 0.040), ((0.300, 1.990, -0.030), (0.395, 2.260, 0.060), 0.036),
                                   ((0.420, 1.945, -0.010), (0.655, 2.050, 0.110), 0.034), ((0.330, 1.970, -0.150), (0.470, 2.190, -0.330), 0.038), ((0.420, 1.930, -0.110), (0.620, 1.985, -0.300), 0.032), ((0.340, 1.980, 0.020), (0.470, 2.080, 0.190), 0.030))):
        s.piu(_scheggia(p, a, b, r, 5, i * 0.7), 0.004, 5)
    s.piu(np.maximum(np.abs(np.hypot((x - 0.345) / 1.05, z + 0.060) - 0.128) - 0.016, np.abs(y - 1.925 + 0.25 * (x - 0.34)) - 0.018), 0.004, 4)
    return s.fine(0.0010, 651, 16.0, 0.0)


def spalla_duna(p, st):
    """L'altra spalla: la sabbia caduta dalla corona ci si è ammucchiata, e il quartiere ci sta sepolto per metà."""
    s = Coccio(p); x, y, z = p.T; g = (p - V(-0.350, 1.935, -0.055)) @ giro(2, 16); corpo = ellissoide(g, (0, 0, 0), (0.205, 0.115, 0.180)); an = np.arctan2(g[:, 2], g[:, 0])
    orlo = -0.052 - 0.020 * np.sin(an * 3 + 0.6) + 0.030 * (rumore(p, 12.0, 73) - 0.5); s.piu(np.maximum(corpo - 0.030 * liscio(0.030, -0.045, g[:, 1]), orlo - g[:, 1]), 0, 1); s.meno(np.maximum(corpo + 0.026, g[:, 1] - 0.02), 0.004)
    s.piu(ellissoide(g, (0.030, 0.058, 0.010), (0.150, 0.072, 0.130)) - 0.006 * np.sin(g[:, 0] * 70 + 2.2 * np.sin(g[:, 2] * 16)), 0.020, 7)
    c = V(-0.325, 2.015, -0.040); q = (p - c) @ giro(2, -8) @ giro(0, 6); ro = np.hypot(q[:, 0], q[:, 2]); a2 = np.arctan2(q[:, 0], q[:, 2]); s.piu(np.minimum(_cupola(ro, q[:, 1], 0.092, 0.180, a2, 12), capsula(q, V(0, 0.150, 0), V(0, 0.236, 0), 0.0110, 0.0075)), 0.004, 4)
    c = V(-0.470, 1.945, 0.000); m, o, v, f = _torre((p - c) @ giro(2, -30) @ giro(0, -8), 0.044, 0.190, 'vento', 1, 5, 15, 0.3); s.piu(m, 0.003, 2); s.piu(o, 0.002, 4); s.scava(f)
    c = V(-0.420, 1.950, -0.170); m, o, v, f = _torre((p - c) @ giro(2, -14) @ giro(0, 24), 0.040, 0.150, 'merli', 1, 5, 16, 0.3); s.piu(m, 0.003, 2); s.scava(f)
    return s.fine(0.0012, 652, 12.0, 0.0)


def vita(p, st):
    s = Coccio(p); x, y, z = p.T; corpo = _torso(p); a = np.arctan2(x, z - ZC); _roccia(s, p, lambda k: _torso(_a_quota(p, k)) + 0.004, y, (x, z), TORSO_S, 0.022, 0.25, (), a, 0.020, 0.008, nascosto=z < -0.100); s.d = np.maximum(s.d, np.maximum(1.310 - y, y - 1.600)); s.piu(ellissoide(p, (0, 1.346, -0.032), (0.206, 0.040, 0.160)), 0.012, 13)
    s.piu(np.maximum(catena(p, [(0.058, 1.440, 0.142), (0.030, 1.405, 0.140), (0.058, 1.375, 0.136), (0.040, 1.320, 0.134)], [0.016, 0.015, 0.014, 0.012], 0.003), 1.312 - y), 0.003, 5)
    s.scava(np.maximum(corpo + 0.050, np.minimum(1.44 - y, y - 1.47))); return s.fine(0.0012, 661, 12.0)


def _canne(a, quante, storte=0.6, fase=0.0):
    """Le pieghe della veste: canne d'organo, tonde in fuori e strette in fondo, come le pareti di un canyon e come un panno pesante. 0…1."""
    return np.abs(np.cos(a * quante / 2 + storte * np.sin(a * 2 + 1.0) + fase)) ** 0.75


def _gonna(p):
    x, y, z = p.T; yy = [0.98, 1.10, 1.22, 1.34, 1.44]; a = np.arctan2(x, z + 0.032); return ovale(p, (0, -0.032), np.interp(y, yy, [0.300, 0.276, 0.244, 0.212, 0.196]), np.interp(y, yy, [0.245, 0.222, 0.192, 0.166, 0.152])) - 0.0300 * (_canne(a + 0.05 * np.sin(y * 13 + 2 * a), 14) - 0.6) * liscio(1.34, 1.12, y)


def bacino(p, st):
    """La balza corta di roccia che scende dalla cintura."""
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z + 0.032); corpo = _gonna(p); orlo = 1.046 + _onda((np.abs(x), z)) + 0.030 * (rumore(p, 9.0, 81) - 0.5)
    _roccia(s, p, lambda k: _gonna(_a_quota(p, k)), y, (np.abs(x), z), VESTE_S, 0.022, 0.35, (), a, 0.026, 0.009, 0.22, 0.020, z < -0.110); s.d = np.maximum(s.d, np.maximum(orlo - y, y - 1.425)); s.meno(np.maximum(corpo + 0.046, y - 1.27), 0.004); s.scava(np.maximum(corpo + 0.046, 1.31 - y))
    return s.fine(0.0012, 671, 12.0, 0.0)


def cintura(p, st):
    """La cintura d'oro coi cordoni e le gemme di vetro, la fibbia a forma di porta, e il pannello viola con le sette porte della città."""
    s = Coccio(p); x, y, z = p.T; a = np.arctan2(x, z + 0.032); corpo = _gonna(p); cinta = y - 1.338 + 0.022 * np.cos(a)
    s.piu(np.maximum(np.abs(corpo - 0.006) - 0.020, np.abs(cinta) - 0.036), 0.004, 4)
    for h in (-0.041, 0.041):
        s.piu(np.hypot(corpo - 0.016, cinta - h) - 0.0150, 0.003, 4)
    for g in (48, 86, 128, -86, -128):                         # le gemme, ognuna nel suo castone
        b = np.radians(g); c = V(np.sin(b) * 0.246, 1.338 - 0.022 * np.cos(b), -0.032 + np.cos(b) * 0.198); q = (p - c) @ giro(1, g)
        s.piu(np.maximum(np.hypot(q[:, 0], q[:, 1]) - 0.0300, np.abs(q[:, 2] + 0.006) - 0.0130), 0.003, 4); s.piu(ellissoide(q, (0, 0, 0.008), (0.0215, 0.0215, 0.0170)), 0.0, 5)
    # la fibbia: una porta
    u, v, k = x, y - 1.318, z - 0.150; s.piu(np.maximum(np.maximum(np.abs(u) - 0.064, np.abs(v) - 0.070), np.abs(k) - 0.030), 0.004, 4); s.piu(np.maximum(np.abs(_arco(u, v - 0.004, 0.040, 0.056)) - 0.0085, np.abs(k - 0.022) - 0.020), 0.002, 4); s.piu(np.maximum(_arco(u, v - 0.004, 0.033, 0.049), np.abs(k - 0.022) - 0.014), 0.0, 5)
    # il pannello davanti
    zz = 0.178 + 0.20 * (1.30 - y); largo = 0.070 + 0.055 * (1.30 - y); sotto = 0.330 + 0.55 * np.abs(x) + 0.020 * (rumore(p, 16.0, 82) - 0.5); lam = np.abs(z - zz - 0.006 * np.cos(x * 55)) - 0.0115; s.piu(np.maximum(np.maximum(lam, np.abs(x) - largo), np.maximum(sotto - y, y - 1.290)), 0.002, 3)
    s.piu(np.maximum(np.maximum(lam - 0.007, np.abs(np.abs(x) - largo + 0.006) - 0.0105), np.maximum(sotto - y, y - 1.290)), 0.0, 4)
    return s.fine(0.0004, 672, 12.0, 0.0)


def chiavi(p, st):
    """Le chiavi delle porte della città: le porta ancora alla cintura."""
    s = Coccio(p); c = V(-0.172, 1.272, 0.140); f = giro(1, -40); q = (p - c) @ f
    s.piu(anello(q, (0, 0, 0.012), 2, 0.040, 0.0082), 0, 4)
    for g, l in ((-20, 0.175), (4, 0.205), (27, 0.165)):
        w = (q - V(0, -0.034, 0.012)) @ giro(2, g); u, v, k = w.T; s.piu(anello(w, (0, -0.030, 0), 2, 0.0230, 0.0078), 0.001, 4); s.piu(capsula(w, V(0, -0.050, 0), V(0, -l, 0), 0.0092, 0.0085), 0.002, 4)
        s.piu(np.maximum(np.maximum(np.abs(u - 0.021) - 0.0190, np.abs(k) - 0.0070), np.abs(v + l - 0.024) - 0.0210) , 0.001, 4); s.meno(np.maximum(np.abs(u - 0.032) - 0.0100, np.abs(v + l - 0.024) - 0.0055), 0.001)
        s.piu(np.maximum(np.hypot(u, v + 0.062) - 0.0150, np.abs(k) - 0.0110), 0.001, 4)
    return s.fine(0.0, 0)


def _veste(p):
    x, y, z = p.T; a = np.arctan2(x, z + 0.036); k = np.clip((1.26 - y) / 0.70, 0, 1.1); return ovale(p, (0, -0.036), 0.222 + 0.132 * k, np.where(z > -0.036, 0.182 + 0.140 * k, 0.182 + 0.020 * k)) - 0.0700 * (_canne(a + 0.07 * np.sin(y * 9 + 2 * a), 14) - 0.6) * (0.35 + 0.65 * k)


def coscia(p, st):
    """La veste aperta davanti: ogni gamba porta la sua metà, a balze di roccia, con l'orlo d'oro lungo l'apertura."""
    s = Coccio(p); x, y, z = p.T; hx, hz = 0.150, -0.047; ro = np.hypot(x - hx, z - hz); r = np.interp(y, [0.66, 0.76, 0.90, 1.05, 1.18, 1.25], [0.074, 0.080, 0.094, 0.102, 0.090, 0.056]); fuori, vuoto = tappi(ro - r, y, 0.690, 1.236, 0.072, 0.0, 0.018); s.piu(fuori, 0, 13)
    a = np.arctan2(x, z + 0.036); k = np.clip((1.26 - y) / 0.70, 0, 1.1); orlo = 0.556 + _onda((np.abs(x), z)) + 0.030 * (rumore(p, 9.0, 91) - 0.5); corpo = _veste(p); apre = 0.030 + 0.060 * k - x
    s2 = Coccio(p); _roccia(s2, p, lambda q_: _veste(_a_quota(p, q_)), y, (np.abs(x), z), VESTE_S, 0.024, 0.35, ((9, 0.95, 0.24),), a, 0.030, 0.010, 0.22, 0.020, z < -0.190, 0.20); s2.d = np.maximum(s2.d, np.maximum(np.maximum(orlo - y, y - 1.262), apre)); s2.meno(np.maximum(np.maximum(corpo + 0.050, apre + 0.026), y - orlo - 0.46), 0.004); s2.m = np.where((corpo < -0.037) & (y < orlo + 0.47), 3, s2.m); s.m = np.where(s2.d < s.d, s2.m, s.m); s.d = np.minimum(s.d, s2.d)
    versa = np.clip(np.sin(a * 3.0 - 0.9) * 1.4, 0, 1) * (z > -0.200); cima = orlo + 0.012 + 0.085 * versa; giu = orlo - 0.034 * versa * (0.6 + 0.4 * np.cos(a * 11)); s.piu(np.where(versa > 0.02, np.maximum(np.maximum(corpo - 0.018 - 0.010 * np.sqrt(np.clip((cima - y) / 0.05, 0, 1)), -(corpo + 0.030 * np.sqrt(np.clip((y - giu) / 0.04, 0, 1)))), np.maximum(np.maximum(giu - y, y - cima), apre)), 0.05), 0.008, 7)          # la sabbia che trabocca
    s.piu(np.maximum(np.maximum(np.abs(corpo - 0.004) - 0.024, np.abs(apre + 0.010) - 0.012), np.maximum(np.maximum(orlo - y, y - 1.255), -z)), 0.002, 4)
    s.scava(vuoto); return s.fine(0.0014, 681, 12.0)


def _dietro_balza(y):
    """Dove sta il centro della balza di sotto: segue lo stinco, che scendendo va un po' indietro."""
    return -0.066 - 0.028 * liscio(0.66, 0.26, y)


def _balza(p, fonde=1.0):
    """La balza di sotto: più stretta di quella di sopra e più corta, che sotto si vedano la gamba e il piede. `fonde`: quanto sono profonde le pieghe."""
    x, y, z = p.T; hx, hz = 0.156, _dietro_balza(y); an = np.arctan2(x - hx, z - hz); r = np.interp(y, [0.16, 0.28, 0.40, 0.52, 0.66, 0.76, 0.82], [0.182, 0.166, 0.150, 0.132, 0.108, 0.084, 0.060]); r = r * (1 - 0.22 * liscio(0.25, -0.70, np.cos(an)))
    return np.hypot(x - hx, z - hz) - r - 0.0440 * fonde * (_canne(an + 0.10 * np.sin(y * 9 + an), 8, 0.5, 0.4) - 0.6) * liscio(0.78, 0.36, y)


def _lingue(a, quante, fase, lunghe):
    """La sabbia che trabocca da un orlo: lingue larghe e corte, una diversa dall'altra. Metri sotto l'orlo."""
    return lunghe * np.clip(np.cos(a * quante + fase + 0.7 * np.sin(a * 2 + fase)), 0, 1) ** 1.5 * (0.55 + 0.45 * np.sin(a * 1.5 + fase * 2.3))


def stinco(p, st):
    """La balza di sotto, da cui la sabbia trabocca e cade; sotto, la gamba con lo schiniere d'oro."""
    s = Coccio(p); x, y, z = p.T; hx, hz = 0.156, _dietro_balza(y); an = np.arctan2(x - hx, z - hz); u, w, l = _lungo_stinco(p); r0 = np.linalg.norm(w, axis=1); rg = np.interp(u, [-0.08, 0.07, 0.17, 0.30, 0.44, 0.60], [0.070, 0.084, 0.092, 0.080, 0.062, 0.066])
    gamba, vuoto = tappi(r0 - rg, u, -0.020, 0.560, 0.075, 0.045, 0.017); s.piu(gamba, 0, 3)
    dav = np.arctan2(w[:, 0], w[:, 2]); s.piu(np.maximum(r0 - rg - 0.0120 - 0.0110 * np.exp(-(dav / 0.30) ** 2), np.maximum(0.330 - u, u - 0.508)), 0.003, 4)          # lo schiniere, con la costola davanti
    for k, alto in ((0.414, 0.0100), (0.498, 0.0130)):
        s.piu(np.hypot(r0 - rg - 0.0130, u - k) - alto, 0.003, 4)
    orlo = 0.262 + 0.048 * np.cos(an) + 0.016 * np.cos(an * 5 + 2); corpo = _balza(p); s2 = Coccio(p); _roccia(s2, p, lambda k: _balza(_a_quota(p, k)), y, (x, z), VESTE_S, 0.024, 0.35, (), an, 0.026, 0.010, 0.22, 0.020)
    s2.d = np.maximum(s2.d, np.maximum(orlo - y, y - 0.810 + 0.105 * liscio(-0.30, 0.55, np.cos(an)))); s2.meno(np.maximum(corpo + 0.042, y - 0.60), 0.004); s2.m = np.where((corpo < -0.032) & (y < 0.60), 3, s2.m)
    colma = _balza(p, 0.40); cima = orlo + 0.050 + 0.030 * np.sin(an * 3 + 0.6) + 0.014 * np.sin(an * 7 + 2); fine = orlo - 0.010 - _lingue(an, 4.0, 1.3, 0.046)          # la sabbia colma le pieghe e trabocca
    s2.piu(np.maximum(np.maximum(colma - 0.0120 * np.sqrt(np.clip((cima - y) / 0.045, 0, 1)), -(colma + 0.0300 * np.sqrt(np.clip((y - fine) / 0.045, 0, 1)))), np.maximum(fine - y, y - cima)), 0.010, 7)
    s.m = np.where(s2.d < s.d, s2.m, s.m); s.d = np.minimum(s.d, s2.d); s.scava(vuoto); return s.fine(0.0010, 691, 12.0)


def piede(p, st):
    """Il piede: di roccia, con le dita, in un sandalo d'oro (nella storia i suoi sandali non lasciano impronte)."""
    s = Coccio(p); x, y, z = p.T; c = CAVIGLIA; su = y - 0.40 * np.clip(z - 0.095, 0, 1); q = np.stack([x, su, z], 1)
    s.piu(ellissoide(p, (0.148, 0.070, -0.112), (0.050, 0.052, 0.056)), 0, 0); s.piu(capsula((q - V(0.154, 0, 0)) * V(0.74, 1, 1), V(-0.004, 0.116, -0.100), V(0.005, 0.060, 0.050), 0.046, 0.033), 0.020, 0)
    s.piu(ellissoide(q, (0.161, 0.050, 0.046), (0.077, 0.026, 0.048)), 0.016, 0); collo_ = s.d.copy()
    for dx, zz, lungo, r in ((-0.0520, 0.092, 0.052, 0.0245), (-0.0130, 0.096, 0.050, 0.0168), (0.0170, 0.090, 0.046, 0.0160), (0.0440, 0.080, 0.042, 0.0152), (0.0680, 0.066, 0.038, 0.0145)):          # le dita, dall'alluce
        a = V(0.161 + dx, 0.034 + r * 0.85, zz); s.piu(capsula(q, a, a + V(0.05 * dx, -0.004, lungo), r, r * 0.92), 0.005, 0)
    pianta = capsula(p * V(1, 0, 1), V(0.148, 0, -0.112), V(0.161, 0, 0.078), 0.064, 0.090); s.piu(np.maximum(pianta, np.abs(su - 0.0190) - 0.0150) - 0.0015, 0.002, 4)                       # la suola
    for piano, mezzo in ((z - 0.046 + 0.30 * (x - 0.160), 0.0150), ((z + 0.036) * 0.80 + (y - 0.100) * 0.60, 0.0140)):                                                                     # i lacci
        s.piu(np.maximum(np.maximum(np.abs(collo_ - 0.003) - 0.0095, np.abs(piano) - mezzo), 0.020 - su), 0.002, 4)
    s.piu(np.maximum(np.maximum(np.abs(collo_ - 0.003) - 0.0095, np.abs(x - 0.150 - 0.05 * z) - 0.0120), np.maximum(np.maximum(-0.055 - z, z - 0.046), 0.05 - y)), 0.002, 4)
    s.piu(ellissoide(p, (0.158, 0.090, 0.040), (0.0300, 0.0160, 0.0300)), 0.002, 4); s.piu(ellissoide(p, (0.158, 0.104, 0.043), (0.0215, 0.0190, 0.0215)), 0.0, 5)                          # la gemma
    h = np.hypot(x - c[0], (z - c[2]) * 0.95); s.piu(np.maximum(h - np.interp(y, [0.04, 0.11, 0.20], [0.058, 0.064, 0.076]), fra(p, 0.05, 0.196)), 0.012, 4)
    for k in (0.128, 0.184):
        s.piu(np.hypot(h - 0.0700, y - k) - 0.0120, 0.002, 4)
    s.d = np.maximum(s.d, 0.004 - y); s.scava(np.maximum(h - np.interp(y, [0.12, 0.196], [0.046, 0.062]), 0.126 - y)); return s.fine(0.0008, 701, 13.0, 0.0)


def _muscoli(p):
    """Il braccio sinistro, teso in fuori: spalla, bicipite, tricipite, avambraccio. (In alto la parte che col braccio giù guarda in fuori, davanti il palmo.)"""
    x = p[:, 0]; d = np.hypot(p[:, 1] - 1.892, p[:, 2] + 0.088) - np.interp(x, [0.24, 0.32, 0.45, 0.56, 0.62, 0.70, 0.80, 0.88, 0.93], [0.088, 0.088, 0.078, 0.066, 0.070, 0.074, 0.062, 0.053, 0.056])
    d = fondi(d, ellissoide(p, (0.310, 1.924, -0.086), (0.115, 0.084, 0.096)), 0.018); d = fondi(d, ellissoide(p, (0.452, 1.898, -0.030), (0.094, 0.058, 0.062)), 0.010); d = fondi(d, ellissoide(p, (0.425, 1.892, -0.150), (0.112, 0.062, 0.054)), 0.010)
    d = fondi(d, ellissoide(p, (0.672, 1.918, -0.070), (0.096, 0.048, 0.056)), 0.012); return fondi(d, ellissoide(p, (0.680, 1.868, -0.114), (0.105, 0.050, 0.050)), 0.012)


def _in_x(p, k):
    w = p.copy(); w[:, 0] = 1.0 - k; return w


def braccio(p, st):
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(y - 1.892, z + 0.088); an = np.arctan2(z + 0.088, y - 1.892); corpo = _muscoli(p); _roccia(s, p, lambda k: _muscoli(_in_x(p, k)), 1.0 - x, (y - 1.892, z + 0.088), BRACCIA_S, 0.012, 0.30, ((10, 0.6, 0.55),), an, 0.014, 0.007); s.d = np.maximum(s.d, np.maximum(0.262 - x, x - 0.590))
    if st.get('vetro', True):                                  # da metà braccio in giù la roccia è diventata vetro
        fuso = x - 0.455 - 0.035 * np.sin(an * 3 + 0.5) - 0.050 * (rumore(p, 13.0, 92) - 0.5); s.d = np.where(fuso > 0, np.minimum(s.d, corpo - 0.004 - 0.006 * liscio(0.0, 0.03, fuso)), s.d); s.m = np.where(fuso > 0, 5, s.m); s.d = np.maximum(s.d, x - 0.590)
    else:
        s.piu(np.maximum(np.abs(corpo - 0.006) - 0.013, np.abs(x - 0.515) - 0.017), 0.003, 4)
    s.scava(np.maximum(ro - 0.050, np.maximum(0.525 - x, 0.255 - x))); s.scava(np.maximum(ro - 0.062, np.maximum(0.255 - x, x - 0.300))); return s.fine(0.0012, 711, 12.0)


def avambraccio(p, st):
    s = Coccio(p); x = p[:, 0]; h, f = p[:, 1] - 1.892, p[:, 2] + 0.090; ro = np.hypot(h, f); an = np.arctan2(f, h); corpo = _muscoli(p); vuoto = np.minimum(np.maximum(ro - 0.050, x - 0.640), np.maximum(ro - 0.040, 0.875 - x))
    if st.get('vetro', True):                                  # il braccio che il fulmine ha fuso
        s.piu(np.maximum(corpo - 0.005, np.maximum(0.566 - x, x - 0.916)), 0, 5); s.d = s.d - 0.008 * (rumore(p, 17.0, 101) - 0.5)
        for i, (x0, g, lungo, r1) in enumerate(((0.640, 0.2, 0.190, 0.034), (0.690, -0.9, 0.160, 0.030), (0.660, 1.5, 0.170, 0.030), (0.760, 0.7, 0.140, 0.026), (0.740, 2.6, 0.130, 0.024), (0.800, -0.3, 0.120, 0.022), (0.620, -2.2, 0.120, 0.024))):
            a = V(x0, 1.892 + np.cos(g) * 0.050, -0.090 + np.sin(g) * 0.050); s.piu(_scheggia(p, a, a + V(-0.52 * lungo, np.cos(g) * lungo * 0.85, np.sin(g) * lungo * 0.85), r1, 5, i * 0.9), 0.003, 5)
        s.piu(np.maximum(np.abs(ro - 0.062) - 0.015, np.abs(x - 0.900) - 0.018), 0.003, 4)
    else:                                                      # il bracciale: le mura della città, attorno al polso
        _roccia(s, p, lambda k: _muscoli(_in_x(p, k)), 1.0 - x, (h, f), BRACCIA_S, 0.011, 0.30, (), an, 0.014, 0.007); s.d = np.maximum(s.d, np.maximum(0.566 - x, x - 0.916)); r = np.interp(x, [0.66, 0.72, 0.80, 0.90], [0.082, 0.082, 0.074, 0.066])
        s.piu(np.maximum(np.abs(ro - r - 0.006) - 0.014, np.maximum(0.700 - x, x - 0.900)), 0.003, 4); s.piu(np.maximum(np.abs(ro - r - 0.010) - 0.018, np.abs(x - 0.895) - 0.014), 0.003, 4); s.piu(np.maximum(np.abs(ro - r - 0.012) - 0.018, np.maximum(0.672 - x - 0.020 * (np.cos(an * 9) > 0), x - 0.716)), 0.003, 4)
    s.scava(vuoto); return s.fine(0.0012, 721, 13.0, 0.0)


def collo(p, st):
    s = Coccio(p); x, y, z = p.T; col = lambda k: np.hypot(x, z + 0.040 - 0.10 * (k - 2.0)) - 0.082; _roccia(s, p, col, y, (x, z), TORSO_S, 0.012, 0.5); s.d = np.maximum(s.d, np.maximum(1.940 - y, y - 2.110)); s.scava(np.maximum(col(y) + 0.020, np.minimum(1.99 - y, y - 2.06))); return s.fine(0.0012, 731, 14.0)


# ------------------------------------------------------------------ lo scettro, gli anelli e la città del miraggio
def citta_intera(p, st):
    return corona(p, {'seme': 3, 'intera': True})


def _raggio(w, g, lungo, largo, colato):
    """Un raggio d'oro: una lama a fiamma, piatta, che esce dalla cornice verso g. `colato` (0…1): quanto il calore l'ha piegato in giù; quelli colati finiscono in
    una goccia."""
    u = np.linspace(0, 1, 7); dentro = V(np.sin(g), np.cos(g), 0); fianco = V(np.cos(g), -np.sin(g), 0); storto = 0.0130 * np.sin(u * 6.3) * (lungo > 0.1) * (1 - colato)
    pt = dentro * (0.128 + lungo * u)[:, None] * 1.0 + fianco * storto[:, None] + V(0.012, -1.0, 0) * (colato * 0.95 * lungo * u ** 1.8)[:, None]; r = largo * (1 - u) ** 0.85 + 0.0050 + colato * 0.0110 * np.exp(-((u - 0.90) / 0.12) ** 2)
    piatto = V(1, 1, 1.75); return _solo(w, tuple(pt.mean(0)), lungo * 0.62 + 0.05, lambda q: catena(q * piatto, [tuple(a) for a in pt * piatto], list(r), 0.002) * 0.70)


def scettro(p, st):
    """Il fulmine che lo ha fuso: un tubo di sabbia e vetro, storto come è entrato nella duna, coi rami; in cima un sole di vetro stretto fra raggi d'oro, e da una
    parte il calore li ha fatti colare. L'impugnatura nell'origine, le stesse misure dello scettro di prima."""
    s = Coccio(p); x, y, z = p.T; lib = liscio(0.13, 0.30, np.abs(y)); cx = 0.0120 * np.sin(y * 8.0 + 1.0) * lib; cz = 0.0120 * np.cos(y * 6.5 + 0.4) * lib; ro = np.hypot(x - cx, z - cz); an = np.arctan2(x - cx, z - cz)
    r = np.interp(y, [-0.980, -0.840, -0.300, 0.0, 0.900, 1.240, 1.330], [0.003, 0.0170, 0.0215, 0.0200, 0.0225, 0.0290, 0.0400]) + lib * (0.0120 * (rumore(p, 24.0, 3) - 0.5) + 0.0050 * np.abs(np.cos(an * 1.5 + y * 13)))
    s.piu(np.maximum(ro - r, np.maximum(-0.980 - y, y - 1.350)), 0, 5)
    for h, g, l in ((0.520, 2.2, 0.110), (0.830, -0.7, 0.130), (1.020, 1.2, 0.100), (-0.450, -1.9, 0.090), (-0.700, 0.9, 0.075)):          # i rami del fulmine
        d = V(np.sin(g), 0, np.cos(g)); a = V(0.0120 * np.sin(h * 8.0 + 1.0), h, 0.0120 * np.cos(h * 6.5 + 0.4)); su = 1.0 if h > 0 else -1.0
        s.piu(catena(p, [tuple(a), tuple(a + d * l * 0.36 + V(0, su * l * 0.30, 0)), tuple(a + d * l * 0.46 + V(0, su * l * 0.66, 0)), tuple(a + d * l * 0.80 + V(0, su * l, 0))], [0.0170, 0.0135, 0.0100, 0.0040], 0.002), 0.004, 5)
    s.m = np.where(rumore(p, 15.0, 6) > 0.60, 9, s.m)                                                                                                                       # la crosta di sabbia, a chiazze
    s.piu(np.maximum(np.hypot(x, z) - 0.0225 - 0.0018 * np.cos(y * 2 * np.pi / 0.030 + np.arctan2(x, z)), np.abs(y) - 0.135), 0.002, 3)                                     # il panno dell'impugnatura
    for h, g in ((-0.150, 0.0330), (0.150, 0.0330), (0.185, 0.0290), (-0.185, 0.0290), (1.110, 0.0360), (-0.640, 0.0300)):
        s.piu(np.maximum(ro - g, np.abs(y - h) - 0.0125), 0.003, 4)
    k = np.linspace(0.215, 1.090, 30); lk = liscio(0.13, 0.30, k); s.piu(catena(p, [(0.0120 * np.sin(a * 8.0 + 1.0) * b + np.sin(a * 17) * 0.0275, a, 0.0120 * np.cos(a * 6.5 + 0.4) * b + np.cos(a * 17) * 0.0275) for a, b in zip(k, lk)], [0.0092] * 30, 0.0), 0.002, 4)          # il filo d'oro
    # il sole: una lente di vetro, l'anello che la stringe, gli artigli, i raggi
    w = p - V(0, 1.500, 0); rr = np.hypot(w[:, 0], w[:, 1]); s.piu(np.maximum(ellissoide(w, (0, 0, 0), (0.126, 0.126, 0.062)) - 0.0024 * np.cos(np.arctan2(w[:, 0], w[:, 1]) * 5 + rr * 40) * liscio(0.03, 0.08, rr), rr - 0.106), 0.0, 5)
    s.piu(np.maximum(np.hypot(rr - 0.123, w[:, 2] * 0.62) - 0.0215, 0.106 - rr) - 0.0022 * np.cos(np.arctan2(w[:, 0], w[:, 1]) * 28), 0.0, 4)
    for g in np.radians((45, 135, 225, 315)):
        c, d = np.sin(g), np.cos(g)
        for l in (1, -1):
            s.piu(_solo(w, (c * 0.10, d * 0.10, l * 0.03), 0.080, lambda q: catena(q, [(c * a, d * a, l * b) for a, b in ((0.128, 0.008), (0.112, 0.038), (0.086, 0.055), (0.058, 0.066))], [0.0150, 0.0135, 0.0110, 0.0045], 0.004)), 0.003, 4)
    for i in range(18):
        g = i * 20.0
        if abs(g - 180) < 31:                                  # sotto c'è il manico
            continue
        s.piu(_raggio(w, np.radians(g), 0.176 if i % 2 == 0 else 0.096, 0.0270 if i % 2 == 0 else 0.0200, 0.0 if g > 180 or g < 50 else (0.55 if i % 2 == 0 else 0.35) * np.sin(np.radians((g - 40) * 1.4)) ** 0.5), 0.003, 4)
    for g in np.radians((45, 135, 225, 315)):                  # le quattro dita di vetro che escono dal tubo e lo reggono
        s.piu(catena(p, *curva([(0.0, 1.180, 0.0), (np.sin(g) * 0.052, 1.250, np.cos(g) * 0.040), (np.sin(g) * 0.075, 1.330, np.cos(g) * 0.040), (np.sin(g) * 0.080, 1.400, np.cos(g) * 0.020)], [0.0200, 0.0165, 0.0140, 0.0100]), 0.004), 0.008, 5)
    return s.fine(0.0, 0)


ARCHI_A = ((6, 76), (108, 58), (190, 68), (288, 50))            # da che grado, quanti gradi
SCHEGGE_A = ((90, 0.790, 0.016, 0.105, 0.017, 0.4), (99, 0.752, -0.022, 0.070, 0.013, -0.7), (173, 0.805, -0.012, 0.085, 0.015, 0.9), (181, 0.762, 0.026, 0.060, 0.011, -0.3), (265, 0.796, 0.020, 0.095, 0.016, -0.8),
             (274, 0.758, -0.016, 0.110, 0.018, 0.3), (282, 0.820, 0.004, 0.055, 0.010, 1.0), (346, 0.770, -0.018, 0.100, 0.017, 0.6), (355, 0.806, 0.016, 0.070, 0.012, -0.5))


def anello_miraggio(p, st):
    """Un cerchio di vetro che si è spezzato e non è mai caduto: quattro archi con le punte rotte di sbieco, legati d'oro, e le schegge ancora ferme dov'erano. Nel piano
    xz, raggio 0,78."""
    s = Coccio(p); x, y, z = p.T; ro = np.hypot(x, z); an = np.degrees(np.arctan2(x, z)); s.piu(np.full(len(p), 0.5), 0, 5)
    for i, (da, lunga) in enumerate(ARCHI_A):
        h = (an - da - lunga / 2 + 540) % 360 - 180; m = np.radians(h) * 0.78; mezzo = np.radians(lunga / 2) * 0.78; v = y - 0.010 * np.sin(i * 2.1) - 0.10 * m * np.cos(i * 2.9); u = ro - 0.780 - 0.012 * np.cos(i * 1.7)
        t = m / mezzo * (1 if i % 2 else -1); k = np.interp(t, [-1.0, -0.72, -0.10, 0.60, 1.0], [0.26, 0.54, 0.92, 1.0, 0.86])          # la larghezza lungo l'arco: da una parte finisce a punta
        sez = np.maximum(np.abs(v) - 0.030 * k, (np.abs(u) + 0.50 * np.abs(v)) * 0.90 - 0.0205 * k); d = np.maximum(sez, np.maximum(-t - 1, (t - 1) + (1.4 * v + 0.9 * u) / mezzo) * mezzo * 0.62)
        for c, lato in ((0.22, 1), (0.66, -1)):                # le sbeccature
            d = togli(d, np.sqrt(((m - c * mezzo * (1 if i % 2 else -1)) / 1.7) ** 2 + (v - lato * 0.040) ** 2 + (u - 0.010) ** 2) - 0.020, 0.0)
        s.piu(d, 0.0, 5); s.piu(np.maximum(sez - 0.0065, np.abs(t - 0.44) * mezzo - 0.0140), 0.001, 4)
    for g, r, alto, lungo, spesso, storto in SCHEGGE_A:
        g = np.radians(g); c = V(np.sin(g) * r, alto, np.cos(g) * r); d = V(np.cos(g), storto * 0.6, -np.sin(g)); d = d / np.linalg.norm(d) * lungo / 2
        s.piu(_solo(p, tuple(c), lungo * 0.75, lambda q: np.minimum(_scheggia(q, c - d * 0.25, c + d, spesso, 4, storto, 0.15), _scheggia(q, c + d * 0.25, c - d, spesso, 4, storto, 0.15))), 0.0, 5)
    return s.fine(0.0, 0)


# ------------------------------------------------------------------ le quattro tabelle di terrecotte.py
FIGURE = {'re_1': {'fam': 're', 'seme': 3, 'testa': testa, 'destra': {'braccio': {'vetro': False}, 'avambraccio': {'vetro': False}}}}
PARTI = {'re': {
    'corona': (10, 'head', corona, (-0.32, 2.22, -0.35), (0.32, 3.09, 0.29), 0.0044, 9250, False),
    'testa': (5, 'head', None, (-0.26, 1.98, -0.28), (0.26, 2.37, 0.24), 0.0040, 3400, False),
    'busto': (0, 'chest', busto, (-0.40, 1.36, -0.30), (0.40, 2.05, 0.30), 0.0070, 3300, False),
    'manto_spalle': (11, 'chest', manto_spalle, (-0.52, 1.24, -0.44), (0.52, 2.30, 0.27), 0.0082, 2200, False),
    'manto_mezzo': (11, 'spine', manto_mezzo, (-0.52, 0.86, -0.60), (0.52, 1.66, 0.12), 0.0080, 1900, False),
    'manto_basso': (11, 'hips', manto_basso, (-0.80, -0.04, -1.00), (0.80, 1.36, 0.16), 0.0090, 3450, False),
    'spalla_s': (12, 'shoulder_L', spalla_vetro, (0.16, 1.80, -0.38), (0.78, 2.46, 0.24), 0.0070, 1200, False),
    'spalla_d': (12, 'shoulder_R', spalla_duna, (-0.66, 1.76, -0.30), (-0.10, 2.32, 0.18), 0.0060, 1800, False),
    'vita': (6, 'spine', vita, (-0.25, 1.28, -0.21), (0.25, 1.65, 0.21), 0.0085, 500, False),
    'bacino': (3, 'hips', bacino, (-0.38, 0.92, -0.34), (0.38, 1.47, 0.28), 0.0080, 950, False),
    'cintura': (3, 'hips', cintura, (-0.31, 0.27, -0.28), (0.31, 1.43, 0.42), 0.0058, 1250, False),
    'chiavi': (3, 'hips', chiavi, (-0.34, 0.96, -0.02), (-0.02, 1.36, 0.32), 0.0052, 800, False),
    'coscia': (2, 'thigh_L', coscia, (-0.04, 0.40, -0.44), (0.50, 1.30, 0.42), 0.0086, 1800, True),
    'stinco': (7, 'shin_L', stinco, (-0.08, 0.10, -0.35), (0.40, 0.86, 0.20), 0.0086, 1800, True),
    'piede': (7, 'foot_L', piede, (0.04, -0.02, -0.21), (0.28, 0.22, 0.20), 0.0060, 900, True),
    'braccio': (1, 'upper_arm_L', braccio, (0.17, 1.70, -0.28), (0.65, 2.08, 0.11), 0.0066, 900, True),
    'avambraccio': (4, 'forearm_L', avambraccio, (0.50, 1.66, -0.32), (0.96, 2.12, 0.14), 0.0074, 1100, True),
    'collo': (6, 'neck', collo, (-0.14, 1.91, -0.16), (0.14, 2.14, 0.12), 0.0090, 200, False),
    'palmo': (6, 'hand_L', palmo, (0.83, 1.80, -0.20), (1.12, 1.95, 0.04), 0.0065, 180, True),
}}
# (nel gioco lo scettro sta in mano; l'anello lo appende capi.gd, che lo fa girare)
ARMI = {
    'arma_re': (scettro, (-0.36, -1.02, -0.10), (0.36, 1.86, 0.10), 0.0074, 3400),
    'miraggio_re': (citta_intera, (-0.32, 2.22, -0.35), (0.32, 3.09, 0.29), 0.0100, 2600),
    'anello_re': (anello_miraggio, (-0.90, -0.11, -0.90), (0.90, 0.11, 0.90), 0.0070, 1200),
}
TINTE = {'re': ((0.50, 0.17, 0.085), (0.40, 0.10, 0.11), (0.62, 0.46, 0.30), (0.17, 0.075, 0.16), (0.72, 0.47, 0.12), (0.20, 0.50, 0.22), (0.25, 0.62, 0.40), (0.72, 0.42, 0.20), (0, 0, 0), (0.72, 0.46, 0.27), (0.56, 0.24, 0.085), (0.70, 0.47, 0.28), (0.26, 0.09, 0.17), (0.38, 0.115, 0.065), (3.0, 1.75, 0.55))}
TINTE['arma_re'] = TINTE['anello_re'] = TINTE['miraggio_re'] = TINTE['re']
