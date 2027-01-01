# Il terreno nello stile antico: i sedici riquadri dipinti del mondo e delle mappe lontane (texture/terreno.png, terreno_mappe.png, i nostri) ridotti a 256 x 256 pixel, cinque metri (erano 128: sui pendii e
# con la visuale bassa si contavano i quadretti), 
# e ogni pixel fermato su uno dei sedici toni delle sue due o tre terre. Come si faceva allora: si dipinge grande, si riduce, si passa alla tavolozza.
# Tre si dipingono da capo, qui sotto (`A_MANO`): la sabbia delle rive, la neve e le dune. Ridotte a sedici toni le loro onde diventavano strisce da zebra, larghe quanto tutta la riva.
# Le tre rocce (t5, m3, m5) le scolpisce roccia.py, con la stessa pietra che si vede da lontano sui monti.
#   OMP_NUM_THREADS=1 python3 tools/antico/terreno.py [copia_grande.png]        (serve numpy; i PNG li legge PIL, o Blender se si lancia con lui)
# Scrive godot/texture/antico/terreno.png: otto colonne, due righe (t0…t7, m0…m7); l'alfa è l'altezza, come negli atlanti.
import os, sys
import numpy as np
try:
    import bpy
except ImportError:
    bpy = None
    from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
sys.argv, resto = [sys.argv[0]], (sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []) if bpy else sys.argv[1:]
import dipingi as D

R = os.path.join(QUI, '..', '..', 'godot', 'texture')
N = 256
F = N // 128          # le misure in pixel, qui sotto, sono quelle del foglio di prima: F pixel l'una
EXTRA = {
    'ruggine': [(13, 5, 4), (58, 25, 15), (112, 53, 30), (168, 94, 56), (222, 158, 108)],
    'erba': [(7, 8, 3), (33, 36, 14), (66, 68, 28), (106, 104, 48), (160, 152, 88)],
    'bosco': [(5, 7, 4), (23, 30, 15), (46, 56, 28), (78, 88, 46), (124, 130, 76)],
    'neve': [(26, 27, 31), (70, 76, 86), (118, 127, 138), (170, 176, 180), (224, 220, 210)],
    'cenere': [(9, 9, 11), (48, 47, 49), (98, 96, 95), (152, 149, 144), (214, 210, 202)],
}


def scala(nome):
    c = np.array(D.SCALE.get(nome) or EXTRA[nome], float)
    out = np.zeros((16, 3))
    for i in range(16):
        t = i / 15 * 4
        a = min(int(t), 3)
        out[i] = c[a] + (c[a + 1] - c[a]) * (t - a)
    return out


# riquadro: (terre, luce media in toni 0-15, contrasto, quanto si toglie il colore prima di scegliere la terra)
RICETTE = {
    't0': (['erba', 'terra'], 5.6, 1.25), 't1': (['terra', 'osso', 'erba'], 6.0, 1.1), 't2': (['bosco', 'terra'], 4.6, 1.25), 't3': (['osso', 'terra'], 7.0, 1.3),
    't4': (['terra', 'pietra'], 5.2, 1.35), 't5': (['pietra', 'grigio', 'erba'], 5.4, 1.2), 't6': (['cenere', 'ardesia'], 9.6, 1.0), 't7': (['pietra', 'grigio', 'terra'], 5.8, 1.35),
    'm0': (['bosco', 'erba'], 4.8, 1.3), 'm1': (['terra', 'erba', 'osso'], 5.2, 1.15), 'm2': (['terra', 'nero', 'bosco'], 4.0, 1.4), 'm3': (['grigio', 'bosco'], 5.4, 1.3),
    'm4': (['ruggine'], 6.6, 1.3), 'm5': (['ruggine', 'terra'], 6.0, 1.35), 'm6': (['ruggine', 'terra', 'pietra'], 6.0, 1.35), 'm7': (['ruggine', 'nero'], 5.4, 1.5),
}


def leggi(f):
    if not bpy:
        return np.asarray(Image.open(f).convert('RGBA'), np.float32) / 255
    im = bpy.data.images.load(f)
    im.colorspace_settings.name = 'Non-Color'
    im.alpha_mode = 'CHANNEL_PACKED'
    w, h = im.size
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    return a.reshape(h, w, 4)[::-1]


def riduci(a):
    k = a.shape[0] // N
    return a.reshape(N, k, N, k, -1).mean((1, 3))


def sfoca(h, r):
    k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / r) ** 2)
    k /= k.sum()
    for asse in (0, 1):
        h = sum(np.roll(h, i - 3 * r, asse) * v for i, v in enumerate(k))
    return h


def antico(a, ricetta, seme):
    terre, media, forza = ricetta
    g = np.random.default_rng(seme)
    p = riduci(a)
    c, alto = p[..., :3], p[..., 3]
    l = c @ np.array([0.30, 0.59, 0.11])
    # il disegno minuto torna fuori (la media lo aveva spento), quello largo si calma: sennò il riquadro si riconosce ogni cinque metri
    # (il `minuto` è quello che si vede solo da vicino: la media di F x F pixel è il riquadro di prima, così da lontano non cambia niente)
    grosso = l.reshape(N // F, F, N // F, F).mean((1, 3)).repeat(F, 0).repeat(F, 1)
    minuto, fine, largo = l - grosso, grosso - sfoca(l, 2 * F), sfoca(l, 2 * F) - sfoca(l, 14 * F)
    t = media + forza * (fine / max(fine.std(), 1e-4) * 1.50 + largo / max(largo.std(), 1e-4) * 1.0 + minuto / max(minuto.std(), 1e-4) * 0.85) + (g.random((N, N)) - 0.5) * 0.7
    t = np.where(t > media + 2.5, media + 2.5 + (t - media - 2.5) * 0.5, t)          # gli orli chiari dei sassi, ingranditi sui monti, erano una rete bianca
    t = np.where(t > media + 3.3, media + 3.3 + (t - media - 3.3) * 0.15, t)          # i sassolini e i fiorellini più chiari, sparsi uguali dappertutto, erano puntini bianchi
    toni = np.clip(np.round(t), 0, 15).astype(int)
    # quale terra: quella col colore più vicino, a parità di luce
    tinta = c / np.maximum(l[..., None], 0.02)
    tinta = tinta - tinta.mean((0, 1)) * 0.0
    dist = []
    for n in terre:
        s = scala(n)[8] / 255
        dist.append((((tinta - s / (s @ np.array([0.30, 0.59, 0.11]))) * np.array([0.6, 0.8, 0.45])) ** 2).sum(-1))
    dist = np.array(dist)
    if len(terre) > 1:                       # la prima terra è di casa: le altre devono meritarselo
        dist[0] -= 0.02
        dist = np.array([sfoca(d, F) for d in dist])
    chi = dist.argmin(0)
    col = np.zeros((N, N, 3))
    for i, n in enumerate(terre):
        s = scala(n)
        col[chi == i] = s[toni][chi == i]
    al = (alto - alto.min()) / max(alto.max() - alto.min(), 1e-4)
    return np.dstack([np.round(col), np.round(al * 255)]).astype(np.uint8)


# ------------------------------------------------------------------ quelli dipinti da capo
def tela(nome, toni, alto):
    """toni (con la virgola) su una scala sola → colori fermi, e l'altezza nell'alfa"""
    s, i = scala(nome), np.clip(np.round(toni), 0, 15).astype(int)
    a = (alto - alto.min()) / max(alto.max() - alto.min(), 1e-4)
    return np.dstack([np.round(s[i]), np.round(a * 255)]).astype(np.uint8)


def nube(g, passo, ottave=3, storta=0.0):
    """nuvole che si ripetono ai bordi; `storta` rompe i quadretti del rumore a griglia (dove le macchie sono nette si vedono; sotto una luce radente, invece, fa delle colate)"""
    passo *= F
    v = sum(D.rumore(passo >> o, N, int(g.integers(1 << 30))) * 0.55 ** o for o in range(ottave)) / sum(0.55 ** o for o in range(ottave))
    if not storta:
        return v
    y, x = np.mgrid[0:N, 0:N]
    a, b = (np.round((D.rumore(16 * F, N, int(g.integers(1 << 30))) - 0.5) * passo * storta).astype(int) for _ in range(2))
    return v[(y + a) % N, (x + b) % N]


def onde(g, passo, storte, dove):
    """increspature corte: si aprono, si perdono, ricominciano; `dove` (0-1) dice quanto si vedono"""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    y = y + ((nube(g, 64) - 0.5) * storte + np.sin(x / N * 2 * np.pi) * 2.2) * F
    fase = y / N * round(N / F / passo) * 2 * np.pi
    return (np.sin(fase) + 0.35 * np.sin(2 * fase + 0.8)) * dove


def sassi(g, toni, chi, alto, quanti, grandi, terre, folti):
    """sassi tondi, con la luce da sopra a sinistra e l'ombra sotto; `folti` è dove stanno più volentieri"""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    for _ in range(quanti):
        for _ in range(12):
            cx, cy = g.random() * N, g.random() * N
            if folti[int(cy) % N, int(cx) % N] > g.random():
                break
        r, sx, a = F * (grandi[0] + (grandi[1] - grandi[0]) * g.random() ** 2.2), 1.0 + 0.5 * g.random(), g.random() * np.pi
        dx, dy = (x - cx + N / 2) % N - N / 2, (y - cy + N / 2) % N - N / 2
        u, v = (dx * np.cos(a) + dy * np.sin(a)) / sx, -dx * np.sin(a) + dy * np.cos(a)
        d = np.hypot(u, v)
        ombra = np.hypot(((dx - r * 0.5) * np.cos(a) + (dy - r * 0.6) * np.sin(a)) / sx, -(dx - r * 0.5) * np.sin(a) + (dy - r * 0.6) * np.cos(a)) < r * 1.02
        toni[ombra & (d >= r)] -= 2.2
        dentro = d < r
        toni[dentro] = (6.0 + 2.2 * g.random() - (dx + dy) / r * 1.7)[dentro]
        chi[dentro] = g.integers(len(terre)) + 1
        alto[dentro] = np.maximum(alto, 0.55 + 0.45 * (1 - (d / r) ** 2))[dentro]


def riva(g):
    """la sabbia dei fiumi: umida, a chiazze, con la ghiaia che l'acqua ha lasciato; le increspature si vedono appena"""
    larga, media, fine = nube(g, 64, 3, 1.3), nube(g, 16, 3, 1.3), nube(g, 8, 3, 1.3)
    toni = 6.7 + (larga - 0.5) * 1.4 + (media - 0.5) * 3.2 + (fine - 0.5) * 3.0 + (g.random((N, N)) - 0.5) * 0.9
    toni += onde(g, 7, 26, np.clip((nube(g, 64) - 0.52) * 5, 0, 1)) * 0.75
    alto = 0.25 + 0.2 * media + 0.05 * fine
    chi = np.zeros((N, N), int)
    folti = np.clip((nube(g, 16, 3, 1.3) - 0.40) * 4, 0.12, 1)
    sassi(g, toni, chi, alto, 420, (0.35, 2.5), ['grigio', 'pietra', 'terra'], folti)
    fuori = tela('osso', toni, alto)
    # umida a chiazze piccole, coi bordi a pixel sparsi: grandi e nette si riconoscevano ogni cinque metri
    bagnata = (media + (g.random((N, N)) - 0.5) * 0.12 < 0.43) & (chi == 0)
    fuori[bagnata, :3] = tela('pietra', toni + 0.6, alto)[bagnata, :3]
    for k, n in enumerate(['grigio', 'pietra', 'terra']):
        fuori[chi == k + 1, :3] = tela(n, toni, alto)[chi == k + 1, :3]
    return fuori


def neve(g):
    """neve vecchia: la crosta di vento spezzata a lastre, con l'orlo chiaro e sotto l'ombra d'ardesia; qualche stelo secco e un sasso che spunta"""
    gira = lambda v, k, dy, dx: np.roll(v, (int(round(k * dy)), int(round(k * dx))), (0, 1))
    def vento(v, lungo, dy, dx):          # stirata nel verso del vento
        pesi = np.hanning(2 * lungo + 3)[1:-1]
        return sum(gira(v, k, dy, dx) * p for k, p in zip(range(-lungo, lungo + 1), pesi)) / pesi.sum()
    norma = lambda v: (v - v.mean()) / max(v.std(), 1e-6)
    larga = norma(vento(nube(g, 32, 3, 1.3), 8 * F, 0.34, 1.0))
    media = norma(vento(nube(g, 16, 3, 1.3), 5 * F, 0.34, 1.0))
    grana = norma(nube(g, 4, 2))
    # la crosta: strati di vento uno sull'altro, che finiscono di netto; dove il vento non ha battuto la neve è soffice e il gradino si perde
    h = larga * 0.50 + media * 0.58 + grana * 0.06
    q = h * 0.85 + 0.25          # (pochi strati: con tanti gradini uno dentro l'altro era una carta dei monti)
    gradino = np.floor(q) + np.clip((q - np.floor(q) - 0.10) / 0.16, 0, 1) * 0.9 + (q - np.floor(q)) * 0.1
    battuta = np.clip(0.30 + norma(nube(g, 16, 2, 1.3)) * 0.50, 0.0, 0.85)
    alto = (gradino * battuta + q * (1 - battuta)) / 0.85 * 0.62 + media * 0.16 + grana * 0.055
    # il sole è basso, da sopra a sinistra: l'orlo che lo guarda è d'osso, dietro si allunga l'ombra
    pende = gira(alto, 1, -1, -1) - gira(alto, 1, 1, 1)
    coperto = np.zeros((N, N))
    for k in range(1, 7 * F):
        coperto = np.maximum(coperto, gira(alto, k, 0.75, 1.0) - alto - k * 0.055 / F)
    ombra = np.clip(coperto / 0.16, 0, 1)
    toni = 9.3 - pende * 4.6 * F + (alto - sfoca(alto, 6 * F)) * 1.1 - ombra * 2.7 + grana * 0.42 + (g.random((N, N)) - 0.5) * 0.9
    conca = np.clip(-norma(sfoca(alto, 2 * F)) - 0.3, 0, 1)
    toni = np.clip(toni - conca * 0.9, 4.0, 13.6)          # (lo sporco a chiazze grandi lo mette lo shader: qui si ripeterebbe ogni cinque metri)
    chi = np.zeros((N, N), int)
    terra = np.clip(0.2 + 0.2 * alto, 0, 1)
    sassi(g, toni, chi, terra, 9, (0.5, 1.5), ['grigio'], conca + 0.02)
    fuori = tela('neve', toni, alto)
    fuori[chi == 1, :3] = tela('grigio', toni - 2.0, alto)[chi == 1, :3]
    # gli steli: due o tre punti d'erba secca che bucano la crosta, e accanto l'ombra
    secca = scala('terra')
    for _ in range(15):
        cx, cy = g.random() * N, g.random() * N
        for _ in range(int(g.integers(1, 4))):
            a, lungo = -np.pi / 2 + g.normal() * 0.55, F * g.uniform(1.5, 4.0)
            px, py = cx + g.normal() * F * 1.2, cy + g.normal() * F * 0.8
            for k in np.arange(0, lungo, 0.5):
                xx, yy = px + np.cos(a) * k, py + np.sin(a) * k
                fuori[int(yy) % N, int(xx) % N, :3] = np.round(secca[int(np.clip(3 + k / lungo * 5, 0, 15))])
                ox, oy = int(px + k * 0.8 + 1) % N, int(py + k * 0.45 + 1) % N
                fuori[oy, ox, :3] = (fuori[oy, ox, :3] * 0.72).astype(np.uint8)
    return fuori


def dune(g):
    """la sabbia rossa della Distesa: increspata dal vento, ma a onde basse e storte, che si perdono"""
    larga, fine = nube(g, 64), nube(g, 8, 2)
    toni = 6.6 + (larga - 0.5) * 1.2 + (nube(g, 16) - 0.5) * 2.4 + (fine - 0.5) * 2.2 + (g.random((N, N)) - 0.5) * 0.9
    o = onde(g, 6.4, 30, np.clip((nube(g, 32) - 0.28) * 2.2, 0.15, 1))
    return tela('ruggine', toni + o * 1.05, 0.5 + 0.35 * o + 0.3 * larga)


def roccia(quale):
    import roccia as R
    return lambda g: R.vicina(quale)


A_MANO = {'t3': riva, 't6': neve, 'm4': dune, 't5': roccia('spaccata'), 'm3': roccia('muschio'), 'm5': roccia('strati')}


if __name__ == '__main__':
    fuori = np.zeros((2 * N, 8 * N, 4), np.uint8)
    for r, (f, sigla) in enumerate((('terreno.png', 't'), ('terreno_mappe.png', 'm'))):
        a = leggi(os.path.join(R, f))
        lato = a.shape[1] // 4
        for k in range(8):
            y, x = (k // 4) * lato, (k % 4) * lato
            n = sigla + str(k)
            fuori[r * N:(r + 1) * N, k * N:(k + 1) * N] = A_MANO[n](np.random.default_rng(140 + r * 8 + k)) if n in A_MANO else antico(a[y:y + lato, x:x + lato], RICETTE[n], 40 + r * 8 + k)
    D.png(os.path.join(R, 'antico', 'terreno.png'), fuori)
    if resto:
        D.png(resto[0], fuori[..., :3].repeat(2, 0).repeat(2, 1))
    print('terreno antico fatto', fuori.shape)
