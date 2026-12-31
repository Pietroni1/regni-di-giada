"""Il Colosso Ardente (giganti.py): la fornata andata male. Un carico intero dell'esercito di terracotta si è fuso in un corpo solo.

Si riconoscono braccia, elmi, facce, scudi, ginocchia che affiorano dall'argilla vetrificata, sempre più leggibili verso l'alto e sempre più colati verso il basso; la
bocca del forno è il suo petto, e dentro c'è l'ultimo soldato, che si sta ancora cuocendo. Misure del golem: 2,8 da terra alla cima del capo (nel gioco ×2,2)."""
from giganti_forme import *
from giganti_forme import _su_verso

DA, FILE = 'creatura_golem', 'creatura_colosso'
ARDE = 7
# argilla, stoffa, lamelle, capelli, bronzo, smalto, mattone, l'ultimo soldato, il vuoto
TINTE = ((0.42, 0.20, 0.115), (0.40, 0.085, 0.055), (0.20, 0.115, 0.085), (0.085, 0.060, 0.052), (0.46, 0.33, 0.15), (0.05, 0.22, 0.20), (0.52, 0.36, 0.24), (0.9, 0.5, 0.15), (3.0, 0.75, 0.08))
VESTI = ((0.40, 0.085, 0.055), (0.07, 0.20, 0.16), (0.40, 0.19, 0.045), (0.065, 0.10, 0.22))
SMALTI = ((0.42, 0.17, 0.02), (0.04, 0.20, 0.13), (0.50, 0.40, 0.25), (0.03, 0.10, 0.24))


def tinta(P, N, U, base):
    par = np.round(U[:, 1]).astype(int); m = np.round(U[:, 0]).astype(int); v = np.array([r[3][1] for r in TABELLA] + [0]); st = m == 1; base = base.copy(); base[st] = np.array(VESTI)[v[np.minimum(par[st], len(v) - 1)].astype(int)]
    a = rumore(P * V(1, 0.25, 1), 5.0, 9)[:, None]; b = rumore(P * V(1, 0.30, 1), 7.0, 19)[:, None]; q = np.where(a > 0.60, V(*SMALTI[0]), np.where(b > 0.62, V(*SMALTI[2]), V(*SMALTI[1]))); return np.where((m == 5)[:, None], q, base)


SPALLA_G, GOMITO_G, POLSO_G = V(0.4478, 2.3008, -0.008), V(0.7386, 1.7982, -0.0213), V(0.9709, 1.275, 0.1784)
ANCA_G, GINOCCHIO_G, CAVIGLIA_G = V(0.2375, 1.4409, -0.0091), V(0.3329, 0.8538, 0.0301), V(0.3929, 0.1622, 0.0088)
BOCCA = V(0.0, 2.035, 0.29)                                        # il mezzo della bocca del forno, sul filo del petto
LUNGO_BRACCIO = (POLSO_G - GOMITO_G) / np.linalg.norm(POLSO_G - GOMITO_G)


# ------------------------------------------------------------------ i soldati fusi: chi sono e come stanno (i numeri sono quelli del gigante; quelli del lato destro si scrivono come se fosse il sinistro)
SOLDATI = {
    # sul petto: uno esce accanto al collo e si tiene all'orlo della bocca, uno è caduto a testa in giù
    'petto_s': (Soldato((0.268, 2.222, 0.160), (0.36, 0.06, 0.93), (0.24, 0.96, 0.06), 0.57, (-10, 12, -10), sin=((0.86, -0.42, 0.30), (0.10, -0.86, 0.50), 'artiglio'), des=((-0.66, -0.12, 0.62), (-0.62, -0.76, 0.18), 'stretta'), bacino=False, veste=0), 1),
    'petto_d': (Soldato((0.305, 2.125, 0.175), (0.34, 0.00, 0.94), (0.20, -0.97, 0.14), 0.56, (8, 2, 16), sin=((0.80, 0.24, 0.55), (0.05, 0.94, 0.34), 'aperta'), des=((-0.40, -0.55, 0.73), (0.25, -0.92, 0.28), 'aperta'), testa='rotta', seme=3, bacino=False, veste=1), -1),
    # sulla schiena: due che escono, le braccia al cielo
    'dorso_s': (Soldato((0.200, 2.300, -0.250), (0.22, 0.22, -0.95), (0.16, 0.95, 0.26), 0.56, (10, -10, 8), sin=((-0.42, 0.86, -0.28), (0.06, 0.99, -0.12), 'artiglio'), des=((0.66, 0.66, -0.34), (0.10, 0.98, -0.15), 'aperta'), testa='elmo', seme=5, bacino=False, veste=2), 1),
    'dorso_d': (Soldato((0.235, 2.165, -0.245), (0.30, 0.10, -0.95), (0.34, 0.93, 0.10), 0.56, (-14, 4, 12), sin=((-0.62, 0.30, -0.72), (-0.30, -0.86, -0.42), 'aperta'), des=((0.48, 0.84, -0.26), (-0.10, 0.99, 0.10), 'tesa'), seme=7, bacino=False, veste=3), -1),
    # sulle spalle: uno rannicchiato che guarda giù, uno che striscia fuori
    'spalla_s': (Soldato((0.570, 2.360, 0.000), (0.55, -0.16, 0.82), (0.02, 0.94, 0.34), 0.58, (-14, 26, 6), sin=((0.70, -0.62, 0.36), (-0.35, -0.60, 0.72), 'stretta'), des=((-0.55, -0.66, 0.52), (0.55, -0.55, 0.62), 'aperta'), gambe=(((0.72, 0.16, 0.68), (0.02, -0.96, -0.28)), ((0.05, 0.10, 0.99), (0.12, -0.97, -0.20))), seme=2, veste=1), 1),
    'spalla_d': (Soldato((0.580, 2.380, 0.060), (0.30, -0.80, 0.52), (0.26, 0.52, 0.81), 0.58, (-10, -30, 6), sin=((0.55, -0.42, 0.72), (0.28, -0.72, 0.63), 'artiglio'), des=((-0.70, 0.10, 0.70), (0.10, -0.62, 0.78), 'aperta'), testa='elmo', seme=9, bacino=True, veste=0), -1),
    # sugli avambracci: distesi, la testa verso la mano
    'avam_s': (Soldato(tuple(V(0.855, 1.575, 0.085) + 0.085 * V(0.62, 0.30, 0.72)), (0.62, 0.30, 0.72), tuple(LUNGO_BRACCIO), 0.56, (0, -24, 8), sin=((0.10, -0.62, 0.78), (0.42, -0.90, 0.10), 'stretta'), des=((0.86, -0.50, 0.05), (0.15, -0.92, 0.36), 'artiglio'), testa='elmo', seme=4, veste=3, bacino=False), 1),
    'avam_d': (Soldato(tuple(V(0.855, 1.560, 0.085) + 0.080 * V(0.30, 0.42, 0.85)), (0.30, 0.42, 0.85), tuple(LUNGO_BRACCIO), 0.56, (14, -20, -8), sin=((-0.20, -0.72, 0.66), (0.34, -0.90, 0.30), 'artiglio'), des=((0.70, -0.60, 0.38), (0.30, -0.92, 0.26), 'stretta'), seme=6, veste=2, bacino=False), -1),
    # sulle cosce: in piedi, le braccia incrociate; più giù cominciano a sciogliersi
    'coscia_s': (Soldato((0.335, 1.150, 0.110), (0.46, 0.05, 0.89), (-0.16, 0.985, 0.03), 0.60, (-12, 14, -12), sin=((0.45, -0.82, 0.36), (-0.55, 0.10, 0.83), 'aperta'), des=((-0.42, -0.86, 0.30), (0.62, 0.30, 0.72), 'stretta'), seme=8, veste=0, fuso=0.004, cola=0.10), 1),
    'coscia_d': (Soldato((0.330, 1.125, 0.095), (0.62, 0.02, 0.78), (0.02, 0.99, 0.10), 0.60, (16, 4, 14), sin=((0.62, -0.70, -0.34), (0.10, -0.98, 0.10), 'aperta'), des=((-0.36, -0.70, 0.62), (0.66, 0.30, 0.69), 'artiglio'), testa='elmo', seme=10, veste=3, fuso=0.004, cola=0.10), -1),
    # sugli stinchi: quasi cera
    'stinco_s': (Soldato((0.352, 0.560, 0.105), (0.20, 0.06, 0.98), (0.04, 0.99, -0.06), 0.62, (6, 6, 10), sin=((0.60, -0.78, 0.18), (0.05, -0.99, 0.15), 'aperta'), des=((-0.50, -0.84, 0.20), (0.30, -0.90, 0.32), 'aperta'), seme=12, veste=1, fuso=0.011, cola=0.35), 1),
    'stinco_d': (Soldato((0.362, 0.590, 0.085), (0.52, 0.02, 0.85), (0.10, 0.99, 0.00), 0.62, (-22, 10, -16), sin=((0.75, -0.64, -0.10), (0.20, -0.96, 0.20), 'aperta'), des=((-0.30, -0.80, 0.52), (0.05, -0.99, 0.05), 'aperta'), testa='rotta', seme=14, veste=2, fuso=0.011, cola=0.35), -1),
}
# quelli che si staccano interi quando va in pezzi; gli altri sono troppo sciolti, o cadono con l'arto
STACCA = ('petto_s', 'petto_d', 'dorso_s', 'dorso_d', 'spalla_s', 'spalla_d', 'avam_s', 'avam_d', 'coscia_s', 'coscia_d')

# le braccia e le facce che escono da sole: (blocco, il soldato, lato, quanto si fonde)
SCIOLTE = (
    ('ventre', braccia((0.262, 1.905, -0.020), (0.10, -0.60, 0.80), (-0.90, -0.05, 0.42), 'aperta', 0.62, 1, veste=0), 1, 0.012), ('ventre', braccia((-0.255, 1.850, -0.040), (-0.12, -0.72, 0.70), (0.92, 0.02, 0.40), 'stretta', 0.62, -1, veste=2), 1, 0.012),
    ('ventre', braccia((0.235, 1.775, -0.060), (0.30, -0.66, 0.68), (-0.93, 0.12, 0.32), 'stretta', 0.60, 1, veste=3), 1, 0.012), ('ventre', braccia((-0.185, 1.780, 0.165), (-0.88, -0.36, -0.30), (0.10, -0.40, -0.92), 'aperta', 0.60, -1, veste=1), 1, 0.012),
    ('ventre', braccia((0.100, 1.890, -0.205), (-0.62, -0.60, -0.50), (-0.75, -0.30, 0.58), 'aperta', 0.60, -1, veste=1), 1, 0.012), ('ventre', braccia((-0.120, 1.820, -0.195), (0.70, -0.56, -0.44), (0.80, -0.10, 0.60), 'aperta', 0.60, 1, veste=0), 1, 0.012),
    ('busto', braccia((0.300, 2.050, -0.120), (0.88, -0.35, -0.32), (0.60, -0.78, 0.10), 'artiglio', 0.56, 1, veste=1), -1, 0.02), ('busto', braccia((0.300, 1.960, -0.150), (0.80, -0.10, -0.60), (0.30, 0.55, -0.78), 'aperta', 0.56, 1, veste=3), 1, 0.02),
    ('busto', volto((-0.180, 2.345, 0.105), (-0.42, 0.42, 0.80), (0.10, 0.88, -0.46), 0.54, 'elmo', seme=21), 1, 0.026), ('busto', volto((0.385, 1.925, 0.070), (0.86, -0.10, 0.50), (0.12, 0.98, 0.10), 0.56, seme=22), 1, 0.026),
    ('busto', volto((0.040, 1.985, -0.315), (0.18, 0.05, -0.98), (0.22, 0.97, 0.05), 0.60, seme=23), 1, 0.028), ('busto', volto((0.345, 1.895, -0.190), (0.66, 0.10, -0.74), (0.30, -0.94, 0.12), 0.56, 'rotta', seme=24), -1, 0.028),
    ('bacino', volto((0.0, 1.475, 0.185), (0.03, -0.06, 1.0), (0.05, 0.99, 0.06), 0.74, seme=25), 1, 0.030), ('bacino', volto((-0.150, 1.500, -0.235), (-0.25, 0.12, -0.96), (-0.24, 0.96, 0.18), 0.62, 'elmo', seme=26), 1, 0.030),
    ('bacino', braccia((0.190, 1.640, -0.190), (0.30, -0.80, -0.52), (-0.40, -0.90, -0.10), 'aperta', 0.60, 1, veste=2), 1, 0.02),
    ('braccio_s', volto((0.660, 2.075, -0.150), (0.42, 0.02, -0.90), (0.42, 0.88, 0.16), 0.58, 'elmo', seme=27), 1, 0.030), ('braccio_d', volto((0.620, 2.150, -0.155), (0.30, 0.18, -0.93), (0.66, 0.70, 0.24), 0.58, 'rotta', seme=28), 1, 0.030),
    ('avambraccio_s', volto((0.850, 1.560, -0.075), (0.10, -0.25, -0.95), tuple(-LUNGO_BRACCIO), 0.56, seme=29), 1, 0.030), ('avambraccio_d', volto((0.930, 1.620, 0.010), (0.90, 0.35, -0.20), tuple(LUNGO_BRACCIO), 0.56, 'elmo', seme=30), 1, 0.030),
    ('coscia_s', volto((0.330, 1.240, -0.160), (0.30, -0.05, -0.95), (0.16, 0.98, 0.0), 0.60, seme=31, fuso=0.004), 1, 0.034), ('coscia_d', volto((0.375, 1.130, -0.135), (0.62, 0.02, -0.78), (-0.20, 0.96, 0.0), 0.60, seme=32, fuso=0.004), 1, 0.034),
    ('stinco_s', volto((0.400, 0.560, -0.165), (0.42, 0.02, -0.90), (0.10, 0.99, 0.0), 0.62, 'elmo', seme=33, fuso=0.010, cola=0.2), 1, 0.045), ('stinco_d', volto((0.370, 0.470, -0.170), (0.05, 0.10, -0.99), (-0.12, 0.98, 0.10), 0.62, seme=34, fuso=0.010, cola=0.2), 1, 0.045),
    ('piede_s', volto((0.330, 0.090, 0.330), (-0.10, 0.42, 0.90), (0.0, 0.90, -0.42), 0.50, seme=35, fuso=0.004), 1, 0.03), ('piede_s', volto((0.470, 0.085, 0.340), (0.26, 0.36, 0.90), (0.25, 0.90, -0.36), 0.52, 'elmo', seme=36, fuso=0.004), 1, 0.03), ('piede_s', volto((0.585, 0.080, 0.230), (0.72, 0.36, 0.58), (0.30, 0.86, -0.36), 0.48, seme=37, fuso=0.004), 1, 0.03),
    ('piede_d', volto((0.345, 0.150, 0.310), (-0.16, 0.36, 0.92), (0.10, 0.92, -0.36), 0.52, seme=38, fuso=0.004), 1, 0.03), ('piede_d', volto((0.490, 0.150, 0.310), (0.36, 0.42, 0.84), (-0.20, 0.90, -0.40), 0.50, 'elmo', seme=39, fuso=0.004), 1, 0.03),
)
TABELLA = []                                                      # una voce per ogni parte di ogni soldato (vedi `Soldato.tabella`): il numero della voce sta nella seconda UV, e la pelle ci ritrova le piastrine


def _registra(*soldati):
    for q in soldati:
        q.n = len(TABELLA); TABELLA.extend(q.tabella())


_registra(*[q[0] for q in SOLDATI.values()], *[q[1] for q in SCIOLTE])

A_PARTE = ('SOLDATI', 'SCIOLTE', 'TABELLA', 'STACCA')
DOVE = {'busto': ('petto_s', 'petto_d', 'dorso_s', 'dorso_d'), 'braccio_s': ('spalla_s',), 'braccio_d': ('spalla_d',), 'avambraccio_s': ('avam_s',), 'avambraccio_d': ('avam_d',), 'coscia_s': ('coscia_s',), 'coscia_d': ('coscia_d',),
        'stinco_s': ('stinco_s',), 'stinco_d': ('stinco_d',)}      # in quale blocco sta ogni soldato


def firma_di(chi):
    """Che cosa, delle tabelle in comune, riguarda il pezzo `chi` (giganti._firma): chi si aggiunge in coda non fa rifare gli altri."""
    return [(n, SOLDATI[n], n in STACCA) for n in DOVE.get(chi, ())] + [q for q in SCIOLTE if q[0] == chi]


# le nicchie: di lì sono usciti quelli che si incontrano nella valle. Resta il vuoto a forma di uomo
NICCHIE = {'braccio_d': Soldato((0.700, 2.020, 0.130), (0.62, 0.20, 0.76), (-0.30, 0.95, 0.0), 0.46, sin=((0.62, -0.70, 0.10), (0.20, -0.97, 0.0), 'tesa'), des=((-0.50, -0.80, 0.20), (-0.10, -0.99, 0.0), 'tesa'), bacino=True),
           'coscia_s': Soldato((0.400, 1.120, -0.020), (0.98, 0.05, -0.10), (-0.10, 0.99, 0.0), 0.44, sin=((0.10, -0.80, -0.60), (0.0, -0.99, -0.10), 'tesa'), des=((0.10, -0.80, 0.60), (0.0, -0.99, 0.10), 'tesa'), bacino=True)}


# ------------------------------------------------------------------ le masse
def fondi_max(a, b, k):
    return -fondi(-a, -b, k)


def _arto(p, a, b, us, rs, k=0.05):
    """Un arto: attorno all'asse da `a` a `b`, col raggio che cambia; `us` in frazioni della lunghezza. Rende (distanza, u, distanza dall'asse)."""
    ax = b - a; l = np.linalg.norm(ax); u = (p - a) @ ax / (l * l); w = p - a - u[:, None] * ax; o = np.linalg.norm(w, axis=1); d = o - np.interp(u, us, rs)
    return fondi_max(fondi_max(d, (u - us[-1]) * l, k), (us[0] - u) * l, k), u, o


# i noccioli dei pezzi, senza le falde: un pezzo è brace dove sta ben dentro al nocciolo di quello vicino (a riposo non si vede; quando si muove le giunture si aprono sul fuoco)
def n_busto(p):
    d = fondi(ellissoide(p, (0, 2.04, -0.03), (0.41, 0.39, 0.29)), ellissoide(p, (0, 2.27, -0.15), (0.41, 0.26, 0.21)), 0.12); return fondi(d, ellissoide(specchia(p), (0.21, 2.16, 0.10), (0.19, 0.20, 0.17)), 0.10)


def n_ventre(p): return ellissoide(p, (0, 1.78, -0.02), (0.270, 0.27, 0.200))
def n_bacino(p): return fondi(ellissoide(p, (0, 1.56, -0.02), (0.36, 0.19, 0.25)), ellissoide(p, (0, 1.40, -0.01), (0.26, 0.20, 0.22)), 0.10)
def n_collo(p): return fondi(ellissoide(p, (0, 2.485, 0.030), (0.130, 0.150, 0.120)), capsula(p, V(0, 2.26, -0.03), V(0, 2.44, 0.02), 0.145, 0.120), 0.06)
def n_spalla(p): return fondi(ellissoide(p, (0.33, 2.33, -0.05), (0.21, 0.155, 0.19)), capsula(p, V(0.18, 2.39, -0.10), V(0.46, 2.34, -0.03), 0.12, 0.14), 0.08)
def n_braccio(p): return _arto(p, SPALLA_G + V(0.03, 0.02, 0), GOMITO_G, (-0.30, 0.0, 0.35, 0.75, 1.08), (0.17, 0.205, 0.190, 0.165, 0.165))[0]
def n_avambraccio(p): return _arto(p, GOMITO_G, POLSO_G, (-0.14, 0.0, 0.14, 0.45, 0.85, 1.05), (0.110, 0.125, 0.156, 0.165, 0.142, 0.144))[0]
def n_mano(p): return fondi(ellissoide(p, (0.990, 1.180, 0.210), (0.095, 0.135, 0.150)), capsula(p, POLSO_G, V(0.985, 1.20, 0.205), 0.108, 0.11), 0.06)
def n_coscia(p): return _arto(p, ANCA_G, GINOCCHIO_G, (-0.16, 0.0, 0.16, 0.40, 0.80, 1.10), (0.12, 0.145, 0.176, 0.180, 0.168, 0.168))[0]
def n_stinco(p): return _arto(p, GINOCCHIO_G, CAVIGLIA_G, (-0.16, 0.0, 0.14, 0.40, 0.70, 1.02), (0.115, 0.130, 0.162, 0.170, 0.190, 0.235))[0]
def n_piede(p): return ellissoide(p, (0.415, 0.02, 0.060), (0.225, 0.215, 0.290))


def _dentro(s, p, *vicini):
    for f in vicini:
        s.giuntura(f(p) < -0.026)
    return s


def _creta(d, p, seme, quanto=1.0):
    """L'argilla afflosciata: falde che scendono e si coprono, gobbe."""
    falda = (p[:, 1] + 0.16 * rumore(p, 3.6, seme + 5) + 0.05 * rumore(p, 11.0, seme + 6)) / 0.155; f = falda - np.floor(falda); gradino = liscio(0.0, 0.16, f) * (1 - f) ** 0.8
    pieghe = rumore(p * V(1, 0.30, 1), 8.5, seme) * 0.65 + rumore(p * V(1, 0.42, 1), 19.0, seme + 3) * 0.35
    return d + quanto * (0.022 * (np.abs(pieghe - 0.5) * 2 - 0.45) + 0.018 * (rumore(p, 6.0, seme + 7) - 0.5) - 0.024 * gradino)


def _fusi(s, p, nomi, k=0.026, girato=False):
    """I soldati di un blocco. `girato`: i punti sono già ribaltati (gli arti di destra)."""
    for nome in nomi:
        sol, lato = SOLDATI[nome]; s.p = p * V(-1, 1, 1) if lato < 0 and not girato else p; s.soldato(sol, k, nome if nome in STACCA else None)
    s.p = p; return s


def _sciolte(s, p, blocco):
    for b, sol, lato, k in SCIOLTE:
        if b == blocco:
            s.p = p * V(lato, 1, 1); s.soldato(sol, k)
    s.p = p; return s


def _colato(s, a, b, raggio, alto, corte, lunghe, grosso, largo, seme, **altro):
    """Lo smalto che cola giù per un arto."""
    p = s.p; t = np.clip((p[:, 1] - b[1]) / (a[1] - b[1]), -0.5, 1.5); cx, cz = b[0] + (a[0] - b[0]) * t, b[2] + (a[2] - b[2]) * t; u = (np.arctan2(p[:, 0] - cx, p[:, 2] - cz) / (2 * np.pi) + 0.5) * 2 * np.pi * raggio
    s.smalto(colate(u, p[:, 1], 2 * np.pi * raggio, alto, corte, lunghe, grosso, largo, seme, **altro)); return s


def _nicchia(s, p, chi):
    """Il vuoto lasciato da un soldato, con l'orlo di argilla rialzato attorno."""
    d = NICCHIE[chi](p, 0.10)[0]; s.piu(np.maximum(d - 0.030, s.d - 0.016), 0.012, 0); s.meno(d - 0.004, 0.008, 0, 0.85); return s


def _mattone(s, c, assi, mezzo=(0.075, 0.034, 0.048), k=0.006):
    """Un mattone del forno rimasto attaccato."""
    R = _base(*assi); s.qui(c, 0.14, lambda q: scatola((q - V(*c)) @ R, (0, 0, 0), mezzo, 0.008) - 0.004 * (rumore(q, 26.0, 3) - 0.5), k, 6); return s


def _base(z, y):
    z = V(*z) / np.linalg.norm(z); y = V(*y) - z * (V(*y) @ z); y /= np.linalg.norm(y); return np.stack([np.cross(y, z), y, z], 1)


# ------------------------------------------------------------------ il busto
def _busto(p):
    s = Massa(p); x, y, z = p.T; s.piu(_creta(n_busto(p), p, 11), 0, 0); _sciolte(s, p, 'busto'); _fusi(s, p, DOVE['busto'])
    # le fasce del forno: una intera in vita, una strappata attorno al petto
    s.piu(cerchio_di_bronzo(p, (0, 1.795, -0.02), (0.05, 1, 0.07), 0.415, 0.315, 0.030, 0.012), 0.002, 4); s.piu(cerchio_di_bronzo(p, (0, 2.225, -0.06), (-0.07, 1, 0.16), 0.445, 0.375, 0.030, 0.012, (0.84, 1.13)), 0.002, 4)
    for c, assi in (((0.300, 2.455, -0.170), ((0.4, 0.5, -0.7), (0.3, 0.8, 0.5))), ((-0.190, 2.470, -0.215), ((-0.2, 0.3, -0.9), (0.5, 0.8, 0.2))), ((-0.085, 2.505, -0.150), ((0.9, 0.2, -0.3), (0.1, 0.95, 0.3))), ((-0.360, 1.985, -0.140), ((-0.8, 0.2, -0.5), (0.3, 0.9, 0.1)))):
        _mattone(s, c, assi)
    a = (np.arctan2(x, z) / (2 * np.pi) + 0.5) * 2 * np.pi * 0.38; davanti = 9.0 * (np.abs(x) < 0.215) * (z > 0.08)
    s.smalto(colate(a, y + davanti, 2 * np.pi * 0.38, 2.50, 0.10, 0.62, 0.015, 0.072, 21, 0.42, 0.66))
    for da, l, r in (((0.24, 1.70, 0.22), 0.05, 0.016), ((-0.20, 1.70, 0.23), 0.08, 0.017), ((-0.30, 1.70, 0.05), 0.06, 0.016), ((0.10, 1.70, -0.27), 0.07, 0.017), ((-0.13, 1.70, -0.27), 0.05, 0.015)):
        s.qui(da, l + 0.08, lambda q: goccia(q, da, l, r), 0.014, 5)
    _lance(s); _bocca(s, p); _dentro(s, p, n_ventre, n_collo, lambda q: n_spalla(specchia(q)), lambda q: n_braccio(specchia(q))); return s.chiudi()


# le armi di bronzo che il fuoco ha piegato, a ventaglio sopra la schiena: (da, il gomito, la punta dell'asta, che cosa porta in cima)
ARMI = (((0.090, 2.30, -0.285), (0.245, 2.76, -0.400), (0.420, 2.985, -0.420), 'alabarda'), ((-0.120, 2.30, -0.280), (-0.285, 2.70, -0.370), (-0.395, 2.905, -0.385), 'lancia'), ((-0.015, 2.36, -0.250), (-0.020, 2.90, -0.400), (0.010, 3.030, -0.420), 'alabarda'))


def _lance(s):
    for da, piega, a, che in ARMI:
        da, piega, a = V(*da), V(*piega), V(*a); v = (a - piega) / np.linalg.norm(a - piega); R = _base(np.cross(v, V(1.0, 0.0, 0.18) if a[0] < 0.2 else V(-1.0, 0.0, 0.10)), v); r = 0.0165; t = 0.86
        def asta(q):
            return np.minimum(catena(q, [da, piega, a], [r * 1.1, r, r], 0.001), anello((q - a - v * 0.006) @ R, (0, 0, 0), 1, r * 1.1, 0.0095))
        s.qui((da + piega) / 2, 0.36, asta, 0.006, 4); s.qui((piega + a) / 2, 0.24, asta, 0.0, 4); s.qui(a + v * 0.11, 0.26, lambda q: lama((q - a) @ R / t, che, 0.0105) * t, 0.003, 4)


# l'ultimo soldato, ancora nel fuoco: sepolto fino al petto nei carboni, si stringe nelle braccia e guarda fuori
CUORE = Soldato((0.0, 1.850, 0.030), (0.0, -0.04, 1.0), (0.0, 0.995, 0.05), 0.46, (7, 6, -9), sin=((0.46, -0.82, 0.34), (-0.80, 0.50, 0.33), 'aperta'), des=((-0.50, -0.80, 0.32), (0.76, 0.56, 0.32), 'aperta'), bacino=False, seme=50)


def _bocca(s, p):
    """La bocca del forno: l'arco di mattoni, il vuoto acceso, l'ultimo soldato."""
    x, y, z = p.T; o = np.stack([x - BOCCA[0], y - BOCCA[1]], 1); alto = np.maximum(o[:, 1] - 0.015, 0); r = np.where(o[:, 1] > 0.015, np.hypot(o[:, 0], alto), np.abs(o[:, 0])); giu = -0.165 - o[:, 1]
    porta = np.maximum(r - 0.156, giu)                                                                                                                  # il vano: dritto sotto, tondo sopra
    # i mattoni: un anello di conci attorno all'arco e gli stipiti sotto; la soglia
    an = np.arctan2(alto, o[:, 0]); c = np.where(o[:, 1] > 0.015, an / np.pi * 9, -(o[:, 1] - 0.015) / 0.066 + (o[:, 0] < 0) * 20); i = np.floor(c); f = np.abs(c - i - 0.5); lung = np.where(o[:, 1] > 0.015, np.pi * 0.19 / 9, 0.066)
    caso = np.sin(i * 12.9898 + 4.1) * 43758.5453 % 1.0; fuga = (0.5 - f) * lung - 0.0045
    conci = np.maximum(np.maximum(np.maximum(0.152 - r, r - 0.226 - 0.018 * caso), giu - 0.03), np.maximum(0.18 - z, z - 0.352 - 0.024 * caso)); conci = fondi_max(conci, -fuga, 0.010)
    soglia = scatola(p, (0.005, 1.848, 0.300), (0.235, 0.024, 0.075), 0.010) - 0.005 * (rumore(p, 22.0, 8) - 0.5); s.piu(conci, 0.004, 6); s.piu(soglia, 0.004, 6)
    for da, l in (((-0.10, 1.835, 0.362), 0.06), ((-0.055, 1.835, 0.366), 0.11), ((0.115, 1.835, 0.362), 0.075)):
        s.qui(da, l + 0.08, lambda q: goccia(q, da, l, 0.015), 0.012, 5)
    s.qui(CARDINE, 0.08, lambda q: np.minimum(capsula(q, V(0.214, 1.985, 0.352), V(0.214, 1.925, 0.352), 0.013, 0.013), capsula(q, V(0.205, 1.957, 0.330), V(0.214, 1.957, 0.374), 0.011, 0.010)), 0.004, 4)            # il cardine rimasto
    # il vuoto, e chi c'è dentro
    s.scava(np.maximum(ellissoide(p, (0, 2.03, 0.05), (0.235, 0.225, 0.225)), 1.872 - y)); s.scava(np.maximum(porta, 0.10 - z))
    q = np.linalg.norm(p - V(0, 2.0, 0.05), axis=1); v = q < 0.30; d = np.maximum(q - 0.30, 0) + 0.02
    if v.any():
        d[v] = CUORE(p[v])[0]
    s.dentro(np.maximum(d, 1.866 - y), 7, 2.4); return s


CARDINE = V(0.214, 1.955, 0.372)                                  # da dove pende lo sportello (Capi._colosso ha lo stesso numero)


def _sportello(m):
    """Lo sportello del forno, sciolto: il cardine nell'origine, la faccia verso +z. Pende storto dall'unico cardine rimasto, ed è mezzo fuso in basso."""
    c, s_ = np.cos(np.radians(-62)), np.sin(np.radians(-62)); x, y, z = c * m[:, 0] - s_ * m[:, 1] + 0.165, s_ * m[:, 0] + c * m[:, 1] - 0.005, m[:, 2]; s = Massa(m)
    alto = np.maximum(y - 0.015, 0); r = np.where(y > 0.015, np.hypot(x, alto), np.abs(x)); piega = z + 0.10 * x * x + 0.25 * np.maximum(-y - 0.05, 0) ** 2; giu = -0.165 - y + 0.016 * np.sin(x * 34 + 1) + 0.008 * np.sin(x * 81); d2 = np.maximum(r - 0.158, giu)
    s.piu(np.maximum(d2, np.abs(piega) - 0.009), 0, 4); s.piu(np.maximum(np.abs(d2 + 0.012) - 0.012, np.abs(piega - 0.004) - 0.014), 0.003, 4)                                          # la lastra, il suo orlo
    for yy in (0.055, -0.095):                                                                                                                                          # le due bande coi chiodi
        s.piu(np.maximum(np.maximum(np.abs(y - yy) - 0.017, np.abs(piega - 0.008) - 0.012), np.maximum(-0.150 - x, x - 0.182)), 0.002, 4)
        for xx in (-0.115, -0.045, 0.045, 0.115):
            s.piu(np.sqrt((x - xx) ** 2 + (y - yy) ** 2 + (piega - 0.018) ** 2) - 0.0105, 0.002, 4)
        s.piu(np.maximum(np.hypot(x - 0.172, piega - 0.006) - 0.014, np.abs(y - yy) - 0.024), 0.003, 4)
    s.piu(np.hypot(np.hypot(x, y + 0.020) - 0.034, piega - 0.010) - 0.0095, 0.003, 4); s.meno(np.maximum(np.hypot(x, y + 0.020) - 0.026, np.abs(piega) - 0.03), 0.002, 4)                 # lo spioncino
    s.piu(catena(np.stack([x, y, piega], 1), [(-0.112, 0.010, 0.012), (-0.118, -0.004, 0.034), (-0.118, -0.036, 0.034), (-0.112, -0.050, 0.012)], [0.008, 0.008, 0.008, 0.008], 0.002), 0.003, 4)      # la maniglia
    return s.chiudi()


def _ventre(p):
    """La pancia: braccia che si tengono strette, una sull'altra; in mezzo si vede il fuoco."""
    s = Massa(p); s.piu(_creta(n_ventre(p), p, 61, 0.7), 0, 0); _sciolte(s, p, 'ventre')
    for c, r, g in (((0.07, 1.735, 0.19), (0.060, 0.020, 0.10), 14), ((-0.12, 1.800, 0.19), (0.055, 0.018, 0.10), -20), ((-0.02, 1.660, 0.18), (0.070, 0.018, 0.10), -6), ((0.15, 1.75, -0.19), (0.060, 0.020, 0.10), 20), ((-0.09, 1.70, -0.20), (0.065, 0.020, 0.10), -12)):
        s.scava(ellissoide(p, c, r, giro(2, g)))
    s.scava(np.maximum(ellissoide(p, (0, 2.03, 0.05), (0.27, 0.26, 0.26)), 1.846 - p[:, 1]))                       # la pancia arrivava dentro alla fornace, e copriva l'ultimo soldato fino al collo
    _dentro(s, p, n_busto, n_bacino); return s.chiudi()


MENSOLA = V(0.02, 1.615, -0.03), _base((0.05, -0.13, 1.0), (0.09, 0.99, 0.13))            # un ripiano del forno, rimasto infilato nei fianchi
PIEDI_SOLI = tuple(Soldato(tuple(MENSOLA[0] + MENSOLA[1] @ V(x, 0.975, z)), tuple(MENSOLA[1] @ V(*g)), tuple(MENSOLA[1] @ V(0, 1, 0)), 0.56, testa=None, solo=('piede',), gambe=((tuple(MENSOLA[1] @ V(0, -1, 0)), tuple(MENSOLA[1] @ V(0, -1, 0))), (tuple(MENSOLA[1] @ V(0, -1, 0)), tuple(MENSOLA[1] @ V(0, -1, 0))))) for x, z, g in ((0.36, -0.13, (0.55, 0, 0.85)),))


_registra(*PIEDI_SOLI)


def _bacino(p):
    s = Massa(p); s.piu(_creta(n_bacino(p), p, 71), 0, 0)
    c, R = MENSOLA; q = (p - c) @ R; orlo = np.maximum.reduce([q @ (V(*n) / np.linalg.norm(n)) - l for n, l in (((1, 0, 0.12), 0.470), ((-1, 0, 0.30), 0.430), ((0.10, 0, 1), 0.235), ((0, 0, -1), 0.390), ((0.8, 0, -0.75), 0.500), ((-0.75, 0, -0.9), 0.440), ((-0.9, 0, 0.8), 0.440))])
    orlo = orlo + 0.030 * (rumore(p, 9.0, 72) - 0.5) + 0.014 * (rumore(p, 27.0, 73) - 0.5); s.piu(fondi_max(orlo, np.abs(q[:, 1]) - 0.026 + 0.006 * rumore(p, 16.0, 74), 0.010), 0.008, 6)
    for f in PIEDI_SOLI:
        s.soldato(f, 0.006)
    _sciolte(s, p, 'bacino')
    a = (np.arctan2(p[:, 0], p[:, 2]) / (2 * np.pi) + 0.5) * 2 * np.pi * 0.33; s.smalto(colate(a, p[:, 1], 2 * np.pi * 0.33, 1.585, 0.06, 0.30, 0.015, 0.070, 71, 0.06, 0.8))
    for x, z, l in ((0.40, 0.06, 0.12), (0.34, 0.145, 0.07), (0.455, -0.06, 0.07), (0.40, -0.22, 0.10), (0.27, -0.31, 0.15), (0.06, -0.385, 0.09), (-0.10, -0.375, 0.14), (-0.27, -0.27, 0.08), (-0.385, -0.12, 0.12), (-0.41, 0.0, 0.07), (-0.355, 0.105, 0.10), (0.19, 0.19, 0.08), (-0.20, 0.20, 0.11)):
        da = tuple(c + R @ V(x, -0.020, z)); s.qui(da, l + 0.08, lambda w: goccia(w, da, l, 0.017), 0.014, 5)
    _dentro(s, p, n_ventre, lambda q: n_coscia(specchia(q))); return s.chiudi()


# ------------------------------------------------------------------ la testa: quella di chi comandava la compagnia, mezza colata; ai lati altri due volti
def testa_colata(p, st):
    """Il volto severo di chi comandava, sotto l'elmo di bronzo con le tre fiamme; ma la metà destra si è sciolta e scende. La bocca è aperta sul fuoco."""
    k = A.SCALA_T; v = A._capo(p); m = liscio(0.012, -0.045, v[:, 0]); w = v.copy(); w[:, 1] += m * (0.010 + 0.40 * np.clip(0.075 - v[:, 1], 0, 0.16) * liscio(-0.08, 0.02, v[:, 2])); q = specchia(w); x, y, z = w.T
    s = Massa(p); s.piu(A._volto(w, A.Pezzi()).d, 0, 0); s.piu(catena(q, *curva([(0.0030, -0.0470, 0.1110), (0.0220, -0.0490, 0.1070), (0.0420, -0.0640, 0.0950), (0.0560, -0.0900, 0.0800)], [0.0060, 0.0085, 0.0070, 0.0022]), 0.002), 0.002, 3)
    u, t = w[:, 0], w[:, 1] + 0.079 + 1.5 * w[:, 0] ** 2; bocca = np.maximum((np.hypot(u / 0.037, t / 0.031) - 1) * 0.026, 0.045 - z); s.meno(bocca, 0.004, 0, 0.6)
    # l'elmo: la calotta a spicchi, il paranuca che si allarga, la fascia sulla fronte
    an = np.arctan2(x, z + 0.014); largo = 1.0 + 0.22 * liscio(0.02, -0.12, y); g = w / np.stack([largo, np.ones(len(p)), largo], 1); guscio = ellissoide(g, (0, 0.030, -0.014), (0.106, 0.119, 0.116)) * 0.88
    giu = 0.046 - 0.165 * liscio(0.062, 0.020, z) - 0.020 * liscio(0.0, -0.08, z) + 0.006 * np.sin(an * 11 + 1); s.piu(np.maximum(np.maximum(guscio + 0.0022 * np.cos(an * 8), giu - y), -guscio - 0.020), 0.001, 4)
    s.piu(np.maximum(np.maximum(guscio - 0.0075, np.abs(y - 0.052) - 0.0125), -0.01 - z), 0.002, 4); s.piu(np.maximum(np.maximum(guscio - 0.006, np.abs(y - giu - 0.006) - 0.007), z - 0.03), 0.002, 4)
    s.piu(ellissoide(w, (0, 0.056, 0.106), (0.022, 0.022, 0.014)), 0.003, 4); s.piu(capsula(w, V(0, 0.138, -0.016), V(0.006, 0.196, -0.026), 0.017, 0.004), 0.008, 4)
    # le tre fiamme: quella di destra è colata giù
    f = v * V(1, 1, 1.6)
    for punti, r in ((((0.0, 0.070, 0.112), (0.002, 0.120, 0.120), (-0.004, 0.170, 0.108), (0.010, 0.222, 0.086)), (0.018, 0.021, 0.015, 0.003)), (((0.022, 0.066, 0.106), (0.060, 0.098, 0.106), (0.076, 0.142, 0.092), (0.066, 0.186, 0.074)), (0.012, 0.016, 0.012, 0.003)),
                     (((-0.022, 0.064, 0.106), (-0.064, 0.086, 0.106), (-0.098, 0.060, 0.092), (-0.108, 0.000, 0.084), (-0.110, -0.060, 0.082)), (0.012, 0.016, 0.013, 0.009, 0.012))):
        s.piu(catena(f, *curva([(a, b, c * 1.6) for a, b, c in punti], r), 0.003), 0.003, 4)
    occhi = np.maximum(ellissoide(q, (0.0345, 0.0085, 0.086), (0.0195, 0.0070, 0.030), giro(2, 8)), 0.05 - z); buco = np.maximum((np.hypot(u / 0.034, t / 0.028) - 1) * 0.024, np.maximum(0.020 - z, z - 0.2))
    return s.d * k * 0.88, {'m': s.m, 'vuoto': np.minimum(np.minimum(occhi, buco), ellissoide(w, (0, -0.030, 0.0), (0.050, 0.075, 0.055))) * k}


CAPO = V(0.0, 2.560, 0.130)
TESTE = ((volto(tuple(CAPO), (0.0, -0.10, 1.0), (0.0, 0.99, 0.10), 1.20, testa_colata, seme=40), 0.0), (volto((0.155, 2.480, 0.025), (0.90, -0.12, 0.42), (0.16, 0.97, 0.12), 0.68, seme=41), 0.028), (volto((-0.150, 2.470, 0.035), (-0.86, -0.20, 0.46), (-0.34, 0.92, 0.12), 0.68, 'rotta', seme=42), 0.028))


_registra(*[q[0] for q in TESTE])


def _testa(p):
    s = Massa(p); s.piu(_creta(n_collo(p), p, 111, 0.4), 0, 0)
    for t, k in TESTE:
        s.soldato(t, max(k, 0.012))
    # la barba di smalto: un orlo lungo la mascella, e i rivoli che ne pendono
    orlo = ((0.075, 2.470, 0.175), (0.046, 2.425, 0.235), (0.0, 2.405, 0.262), (-0.046, 2.395, 0.250), (-0.090, 2.400, 0.205), (-0.118, 2.440, 0.140)); s.qui((-0.01, 2.43, 0.20), 0.22, lambda q: catena(q, *curva(orlo, (0.010, 0.018, 0.022, 0.024, 0.022, 0.012)), 0.01), 0.016, 5)
    for x, y, z, l, r in ((0.050, 2.425, 0.232, 0.055, 0.014), (0.022, 2.415, 0.254, 0.095, 0.017), (-0.012, 2.405, 0.262, 0.060, 0.016), (-0.044, 2.395, 0.252, 0.150, 0.021), (-0.078, 2.395, 0.222, 0.100, 0.018), (-0.108, 2.420, 0.165, 0.190, 0.020)):
        s.qui((x, y - l / 2, z), l / 2 + 0.06, lambda q: goccia(q, (x, y, z), l, r), 0.010, 5)
    _dentro(s, p, n_busto); return s.chiudi()


# ------------------------------------------------------------------ gli arti (scritti per il sinistro)
def _spalla(p, lato):
    """Il ponte fra il petto e il braccio: poca cosa, quasi sempre coperto."""
    s = Massa(p); s.piu(_creta(n_spalla(p), p, 21 if lato > 0 else 22), 0, 0); _dentro(s, p, n_braccio, n_busto); return s.chiudi()


def _braccio(p, lato):
    s = Massa(p); s.piu(_creta(n_braccio(p), p, 31 if lato > 0 else 32), 0, 0)
    _sciolte(s, p, 'braccio_s' if lato > 0 else 'braccio_d')
    if lato < 0:
        _nicchia(s, p, 'braccio_d')
    _fusi(s, p, ('spalla_s' if lato > 0 else 'spalla_d',), girato=True); _colato(s, SPALLA_G, GOMITO_G, 0.19, 2.36, 0.10, 0.50, 0.014, 0.070, 31 if lato > 0 else 33, sfalsa=0.30, fitte=0.62)
    for da, l in (((0.690, 1.725, -0.10), 0.09), ((0.745, 1.700, 0.03), 0.13), ((0.630, 1.755, 0.07), 0.06)):
        s.qui(da, l + 0.08, lambda q: goccia(q, da, l, 0.017), 0.016, 5)
    _dentro(s, p, n_avambraccio, n_busto, n_spalla); return s.chiudi()


def _avambraccio(p, lato):
    s = Massa(p); s.piu(_creta(n_avambraccio(p), p, 41 if lato > 0 else 42), 0, 0); _sciolte(s, p, 'avambraccio_s' if lato > 0 else 'avambraccio_d')
    if lato > 0:                                                # la fascia strappata
        c = GOMITO_G + (POLSO_G - GOMITO_G) * 0.34; s.piu(cerchio_di_bronzo(p, tuple(c), tuple(-LUNGO_BRACCIO + V(0.12, 0, 0.10)), 0.205, 0.215, 0.032, 0.012, (0.30, 0.52), 9, 0.09, (0.62, 0.30, 0.72)), 0.002, 4)
    else:                                                       # uno scudo, fuso di piatto sul fuori del braccio
        R = _base((0.95, 0.30, 0.05), tuple(-LUNGO_BRACCIO + V(0, 0, 0.12))); c = V(0.945, 1.560, 0.045); v = np.linalg.norm(p - c, axis=1); i = v < 0.36; dd = np.maximum(v - 0.36, 0) + 0.02; mm = np.zeros(len(p))
        if i.any():
            a, b = scudo(((p[i] - c) @ R) / 0.72); dd[i] = a * 0.72; mm[i] = b
        su = dd < s.d; s.m = np.where(su, mm, s.m); s.par = np.where(su, 0, s.par); s.d = fondi(s.d, dd, 0.010)
    _fusi(s, p, ('avam_s' if lato > 0 else 'avam_d',), girato=True); _colato(s, GOMITO_G, POLSO_G, 0.16, 1.72, 0.10, 0.36, 0.013, 0.070, 41 if lato > 0 else 43, sfalsa=0.24, fitte=0.45); _dentro(s, p, n_braccio, n_mano); return s.chiudi()


# le dita sono avambracci di soldati: dove nascono, verso dell'avambraccio, verso della mano
DITA = ((V(1.020, 1.120, 0.335), V(0.16, -0.94, 0.20), 0.58), (V(1.035, 1.105, 0.250), V(0.14, -0.98, 0.10), 0.62), (V(1.030, 1.105, 0.160), V(0.14, -0.98, 0.00), 0.60), (V(1.010, 1.125, 0.080), V(0.14, -0.96, -0.12), 0.54), (V(0.950, 1.190, 0.320), V(-0.42, -0.72, 0.55), 0.58))
SOLDATI_DITA, SOLDATI_DITA_D = [[Soldato(tuple(a - _su_verso((1, 0, 0), v) @ ((GOMITO + V(0.03, 0, 0) - PETTO) * t)), tuple(_su_verso((1, 0, 0), v) @ V(0, 0, 1)), tuple(_su_verso((1, 0, 0), v) @ V(0, 1, 0)), t, testa=None, solo=('avambraccio', 'mano'), sin=(tuple(v), tuple(v), 'artiglio'), veste=i % 4) for i, (a, v, t) in enumerate(DITA)] for _ in (1, -1)]
_registra(*SOLDATI_DITA, *SOLDATI_DITA_D)


def _mano(p, lato):
    s = Massa(p); s.piu(_creta(n_mano(p), p, 51 if lato > 0 else 52, 0.4), 0, 0)
    for q in (SOLDATI_DITA if lato > 0 else SOLDATI_DITA_D):
        s.soldato(q, 0.020)
    _colato(s, V(0.96, 1.33, 0.18), V(1.02, 1.05, 0.21), 0.13, 1.315, 0.05, 0.20, 0.012, 0.060, 51 if lato > 0 else 53, sfalsa=0.06, fitte=0.75); _dentro(s, p, n_avambraccio); return s.chiudi()


def _coscia(p, lato):
    s = Massa(p); s.piu(_creta(n_coscia(p), p, 81 if lato > 0 else 82), 0, 0); _sciolte(s, p, 'coscia_s' if lato > 0 else 'coscia_d')
    if lato > 0:
        _nicchia(s, p, 'coscia_s')
    _fusi(s, p, ('coscia_s' if lato > 0 else 'coscia_d',), 0.034, True); _colato(s, ANCA_G, GINOCCHIO_G, 0.19, 1.36, 0.14, 0.62, 0.016, 0.070, 81 if lato > 0 else 85, sfalsa=0.34, fitte=0.72); _dentro(s, p, n_bacino, n_stinco); return s.chiudi()


def _stinco(p, lato):
    s = Massa(p); s.piu(_creta(n_stinco(p), p, 91 if lato > 0 else 92), 0, 0); _sciolte(s, p, 'stinco_s' if lato > 0 else 'stinco_d')
    _fusi(s, p, ('stinco_s' if lato > 0 else 'stinco_d',), 0.045, True); a = np.arctan2(p[:, 0] - 0.37, p[:, 2]); _colato(s, GINOCCHIO_G, CAVIGLIA_G, 0.20, 0.80, 0.22, 0.70, 0.021, 0.078, 91 if lato > 0 else 95, sfalsa=0.36, fitte=0.85, manto=0.30 + 0.07 * np.sin(a * 3 + lato) + 0.05 * np.sin(a * 7 + 2 * lato))
    s.d = np.maximum(s.d, 0.04 - p[:, 1]); _dentro(s, p, n_coscia, n_piede); return s.chiudi()


def _piede(p, lato):
    """Una pozza di smalto gelata, da cui sporgono teste invece di dita; quello destro si è portato via un pezzo di pavimento del forno."""
    s = Massa(p); su = 0.0 if lato > 0 else 0.055; a = np.arctan2(p[:, 0] - 0.42, p[:, 2] - 0.06); giro_ = 0.030 * np.sin(a * 3 + lato) + 0.022 * np.sin(a * 5 + 1.3) + 0.012 * np.sin(a * 9)
    d = ellissoide(p, (0.415, su, 0.060), (0.225, 0.215, 0.290)); pozza = ellissoide(p, (0.425, su + 0.005, 0.075), (0.285, 0.070, 0.345)) - giro_; s.piu(fondi(d, pozza, 0.05), 0, 5); _sciolte(s, p, 'piede_s' if lato > 0 else 'piede_d')
    if lato < 0:
        q = p - V(0.43, 0.030, 0.06); orlo = np.maximum.reduce([q @ (V(*n) / np.linalg.norm(n)) - l for n, l in (((1, 0, 0.1), 0.275), ((-1, 0, 0.2), 0.270), ((0.1, 0, 1), 0.335), ((0, 0, -1), 0.330), ((0.8, 0, 0.8), 0.385), ((-0.8, 0, -0.9), 0.370))]) + 0.030 * (rumore(p, 9.0, 104) - 0.5)
        s.piu(fondi_max(orlo, np.abs(q[:, 1]) - 0.030, 0.008), 0.008, 6); _mattone(s, (0.640, 0.095, -0.090), ((0.6, 0.1, 0.8), (0.1, 0.98, 0.0))); _mattone(s, (0.250, 0.095, -0.150), ((-0.3, 0.0, 0.9), (0.2, 0.98, 0.0)))
    s.d = np.maximum(s.d, -p[:, 1]); _dentro(s, p, n_stinco); return s.chiudi()


def blocco_spalla_s(p): return _spalla(p, 1)
def blocco_spalla_d(p): return _spalla(p * V(-1, 1, 1), -1)
def blocco_braccio_s(p): return _braccio(p, 1)
def blocco_braccio_d(p): return _braccio(p * V(-1, 1, 1), -1)
def blocco_avambraccio_s(p): return _avambraccio(p, 1)
def blocco_avambraccio_d(p): return _avambraccio(p * V(-1, 1, 1), -1)
def blocco_mano_s(p): return _mano(p, 1)
def blocco_mano_d(p): return _mano(p * V(-1, 1, 1), -1)
def blocco_coscia_s(p): return _coscia(p, 1)
def blocco_coscia_d(p): return _coscia(p * V(-1, 1, 1), -1)
def blocco_stinco_s(p): return _stinco(p, 1)
def blocco_stinco_d(p): return _stinco(p * V(-1, 1, 1), -1)
def blocco_piede_s(p): return _piede(p, 1)
def blocco_piede_d(p): return _piede(p * V(-1, 1, 1), -1)


# nome: (osso, formula, le ossa delle figure che si staccano, angoli della griglia, passo, triangoli)
def _ossa_di(chi):
    return tuple('fuso_' + n for n in DOVE.get(chi, ()) if n in STACCA)


PEZZI = {
    'busto': ('Spine', _busto, _ossa_di('busto'), (-0.88, 1.52, -0.86), (0.88, 3.40, 0.64), 0.0052, 16000),
    'ventre': ('Spine01', _ventre, None, (-0.46, 1.46, -0.42), (0.46, 2.10, 0.40), 0.0062, 3400),
    'bacino': ('Hips', _bacino, None, (-0.60, 1.10, -0.60), (0.64, 1.90, 0.44), 0.0066, 5000),
    'testa': ('Head', _testa, None, (-0.34, 2.06, -0.26), (0.34, 3.00, 0.42), 0.0050, 4600),
}
for _k, _o, _f, _mn, _mx, _ps, _t in (('spalla', 'Shoulder', 'blocco_spalla_', (0.0, 2.05, -0.36), (0.66, 2.62, 0.24), 0.0080, 800), ('braccio', 'Arm', 'blocco_braccio_', (0.10, 1.48, -0.46), (1.16, 3.02, 0.76), 0.0056, 4600),
                                       ('avambraccio', 'ForeArm', 'blocco_avambraccio_', (0.46, 1.00, -0.34), (1.36, 2.02, 0.60), 0.0058, 3400), ('mano', 'Hand', 'blocco_mano_', (0.62, 0.62, -0.12), (1.26, 1.44, 0.62), 0.0056, 2700),
                                       ('coscia', 'UpLeg', 'blocco_coscia_', (-0.08, 0.62, -0.40), (0.78, 1.72, 0.52), 0.0060, 3200), ('stinco', 'Leg', 'blocco_stinco_', (-0.02, -0.02, -0.38), (0.84, 1.12, 0.48), 0.0064, 2800),
                                       ('piede', 'Foot', 'blocco_piede_', (0.06, -0.03, -0.40), (0.82, 0.36, 0.56), 0.0064, 1900)):
    for _c, _l, _p in (('s', 1, 'Left'), ('d', -1, 'Right')):
        PEZZI[_k + '_' + _c] = (_p + _o, globals()[_f + _c], _ossa_di(_k + '_' + _c)) + ((_mn, _mx) if _l > 0 else ((-_mx[0], _mn[1], _mn[2]), (-_mn[0], _mx[1], _mx[2]))) + (_ps, _t)
PEZZI['sportello'] = (None, _sportello, None, (-0.34, -0.42, -0.04), (0.22, 0.12, 0.08), 0.0046, 900)
SFOLTISCI = {'': 0.76, 'busto': 0.72, 'testa': 0.90, 'braccio_s': 0.80, 'braccio_d': 0.62, 'mano_s': 0.85, 'mano_d': 0.85, 'spalla_s': 0.70, 'spalla_d': 0.70, 'piede_d': 0.62, 'sportello': 1.0}          # la seconda riduzione: sotto i sessantamila in tutto
MONTATI = {'sportello': [np.block([[np.eye(3), CARDINE[:, None]], [np.zeros((1, 3)), np.ones((1, 1))]])]}
OSSA = {_o: (PEZZI[_k][0], tuple(V(*SOLDATI[_o[5:]][0].chi[0]) * V(SOLDATI[_o[5:]][1], 1, 1))) for _k in DOVE for _o in _ossa_di(_k)}


def scrivi_dati():
    """La tabella per la pelle (capo_colosso.gdshader): quattro righe per ogni parte di ogni soldato, col lato destro già ribaltato."""
    import json, os
    righe = []
    lato = {}
    for sol, l in SOLDATI.values():
        lato[sol.n] = (l, len(sol.parti))
    for blocco, sol, l, _ in SCIOLTE:
        lato[sol.n] = (-l if blocco.endswith('_d') else l, len(sol.parti))
    for sol in SOLDATI_DITA_D:
        lato[sol.n] = (-1, len(sol.parti))
    di = {}
    for n, (l, quante) in lato.items():
        for i in range(quante):
            di[n + i] = l
    for i, t in enumerate(TABELLA):
        t = np.array(t, float)
        if di.get(i, 1) < 0:
            t[:3, 0] *= -1                                          # quel soldato è scritto come se stesse a sinistra
        righe += [[round(float(v), 5) for v in r] for r in t]
    with open(os.path.join(QUI, '..', '..', 'godot', 'dati', 'gigante_colosso.json'), 'w') as f:
        json.dump({'soldati': righe}, f, separators=(',', ':'))
    print('godot/dati/gigante_colosso.json: %d righe' % len(righe))
