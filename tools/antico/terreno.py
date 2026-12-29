# Il terreno nello stile antico: i sedici riquadri dipinti del mondo e delle mappe lontane (texture/terreno.png, terreno_mappe.png, i nostri) ridotti a 128 x 128 pixel, cinque metri,
# e ogni pixel fermato su uno dei sedici toni delle sue due o tre terre. Come si faceva allora: si dipinge grande, si riduce, si passa alla tavolozza.
#   blender -b --factory-startup --python tools/antico/terreno.py [-- copia_grande.png]        (Blender serve solo a leggere i PNG)
# Scrive godot/texture/antico/terreno.png: otto colonne, due righe (t0…t7, m0…m7); l'alfa è l'altezza, come negli atlanti.
import os, sys
import numpy as np
import bpy

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
sys.argv, resto = [sys.argv[0]], sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
import dipingi as D

R = os.path.join(QUI, '..', '..', 'godot', 'texture')
N = 128
EXTRA = {
    'ruggine': [(13, 5, 4), (58, 25, 15), (112, 53, 30), (168, 94, 56), (222, 158, 108)],
    'erba': [(7, 8, 3), (33, 36, 14), (66, 68, 28), (106, 104, 48), (160, 152, 88)],
    'bosco': [(5, 7, 4), (23, 30, 15), (46, 56, 28), (78, 88, 46), (124, 130, 76)],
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
    fine, largo = l - sfoca(l, 2), sfoca(l, 2) - sfoca(l, 14)
    t = media + forza * (fine / max(fine.std(), 1e-4) * 1.55 + largo / max(largo.std(), 1e-4) * 1.0) + (g.random((N, N)) - 0.5) * 0.9
    t = np.where(t > media + 2.5, media + 2.5 + (t - media - 2.5) * 0.5, t)          # gli orli chiari dei sassi, ingranditi sui monti, erano una rete bianca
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
        dist = np.array([sfoca(d, 1) for d in dist])
    chi = dist.argmin(0)
    col = np.zeros((N, N, 3))
    for i, n in enumerate(terre):
        s = scala(n)
        col[chi == i] = s[toni][chi == i]
    al = (alto - alto.min()) / max(alto.max() - alto.min(), 1e-4)
    return np.dstack([np.round(col), np.round(al * 255)]).astype(np.uint8)


if __name__ == '__main__':
    fuori = np.zeros((2 * N, 8 * N, 4), np.uint8)
    for r, (f, sigla) in enumerate((('terreno.png', 't'), ('terreno_mappe.png', 'm'))):
        a = leggi(os.path.join(R, f))
        lato = a.shape[1] // 4
        for k in range(8):
            y, x = (k // 4) * lato, (k % 4) * lato
            fuori[r * N:(r + 1) * N, k * N:(k + 1) * N] = antico(a[y:y + lato, x:x + lato], RICETTE[sigla + str(k)], 40 + r * 8 + k)
    D.png(os.path.join(R, 'antico', 'terreno.png'), fuori)
    if resto:
        D.png(resto[0], fuori[..., :3].repeat(2, 0).repeat(2, 1))
    print('terreno antico fatto', fuori.shape)
