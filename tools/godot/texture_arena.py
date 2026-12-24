#!/usr/bin/env python3
# La pietra dell'Arena del Loto Cremisi: una sola texture ripetibile (1024 px, circa quattro metri), usata dal pavimento, dai petali, dagli spalti e dal
# parapetto (godot/shader/pietra_loto.gdshaderinc). Non è un colore: è quello che la mano e il tempo hanno lasciato sulla pietra.
#   R = tono dipinto (0,5 = quello della pietra, sotto più scuro, sopra più chiaro)
#   G, B = quanto la superficie pende di lato e di lungo (0,5 = piana): il rilievo resta fermo e liscio anche da lontano, coi livelli sfumati
#   A = 1 dove è sana, 0 in fondo alle crepe
#   python3 tools/godot/texture_arena.py [--anteprima cartella]   → godot/texture/pietra_loto.png (mezzo minuto; poi tools/banco/importa.sh)
# Tutto è generato da codice (numpy): nessuna immagine presa altrove.
import math, os, sys
import numpy as np
from PIL import Image, ImageDraw
QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
sys.dont_write_bytecode = True
from texture_terreno import N, frattale, pennellate, scalino  # noqa: E402

GRANDE = 2                        # si disegna al doppio e si rimpicciolisce
M = N * GRANDE


def sfoca(a, r):
    """Sfocatura che avvolge ai bordi."""
    k = np.exp(-(np.fft.fftfreq(N)[:, None] ** 2 + np.fft.fftfreq(N)[None, :] ** 2) * 2 * (math.pi * r) ** 2)
    return np.real(np.fft.ifft2(np.fft.fft2(a) * k))


def storci(v, px, base, seme):
    """La stessa figura vista attraverso un vetro ondulato (px = di quanti punti si sposta al più): toglie i tondi perfetti e le linee dritte."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    x = x + (frattale(base, 2, seme) - 0.5) * 2 * px; y = y + (frattale(base, 2, seme + 1) - 0.5) * 2 * px
    i, j = np.floor(y).astype(int), np.floor(x).astype(int); u, w = y - i, x - j
    leggi = lambda a, b: v[(i + a) % N, (j + b) % N]
    return (leggi(0, 0) * (1 - w) + leggi(0, 1) * w) * (1 - u) + (leggi(1, 0) * (1 - w) + leggi(1, 1) * w) * u


class Foglio:
    """Un foglio grigio su cui si tirano tratti; quel che esce da un lato rientra dall'altro."""
    def __init__(self, fondo=0):
        self.im = Image.new("L", (M, M), fondo); self.d = ImageDraw.Draw(self.im)

    def riga(self, punti, largo, tono):
        xs, ys = [q[0] for q in punti], [q[1] for q in punti]
        for ox in (0,) + ((M,) if min(xs) < largo else ()) + ((-M,) if max(xs) > M - largo else ()):
            for oy in (0,) + ((M,) if min(ys) < largo else ()) + ((-M,) if max(ys) > M - largo else ()):
                self.d.line([(a + ox, b + oy) for a, b in punti], fill=int(tono), width=max(1, int(round(largo))), joint="curve")

    def tondo(self, x, y, rx, ry, tono):
        for ox in (0, M, -M):
            for oy in (0, M, -M):
                if -rx <= x + ox <= M + rx and -ry <= y + oy <= M + ry:
                    self.d.ellipse([x + ox - rx, y + oy - ry, x + ox + rx, y + oy + ry], fill=int(tono))

    def fuori(self):
        return np.asarray(self.im.resize((N, N), Image.BOX), float) / 255.0


def crepe(quante, seme):
    """Crepe che camminano storte, si assottigliano e ogni tanto si biforcano."""
    r = np.random.default_rng(seme); f = Foglio()
    def corre(x, y, a0, lungo, largo, giro):
        p = [(x, y)]; deriva = 0.0; fatto = 0.0                             # una crepa va dove deve andare, a scatti: non gira mai su se stessa
        while fatto < lungo:
            deriva = 0.86 * deriva + r.normal() * 0.17; a = a0 + deriva + r.normal() * 0.42; q = r.uniform(8, 30); fatto += q
            x += math.cos(a) * q; y += math.sin(a) * q; p.append((x, y))
            if giro < 2 and r.random() < 0.045:
                corre(x, y, a0 + r.choice([-1, 1]) * r.uniform(0.6, 1.2), lungo * r.uniform(0.2, 0.45), largo * 0.6, giro + 1)
        n = len(p)
        for i in range(n - 1):
            k = 1 - i / n; f.riga([p[i], p[i + 1]], max(1.0, largo * (0.25 + 0.75 * k) * r.uniform(0.7, 1.25)), 120 + 135 * k)
    for _ in range(quante):
        corre(r.random() * M, r.random() * M, r.random() * 6.28, r.uniform(260, 950), r.uniform(2.2, 5.0), 0)
    return f.fuori()


def cesello(quanti, seme):
    """I segni della subbia: tratti corti, quasi paralleli, a campi con versi diversi, consumati a chiazze."""
    r = np.random.default_rng(seme); f = Foglio(); verso = frattale(3, 2, seme + 1)
    for _ in range(quanti):
        x, y = r.random() * M, r.random() * M; a = 0.6 + 2.4 * (verso[int(y / GRANDE) % N, int(x / GRANDE) % N] - 0.5) + r.normal() * 0.13; l = r.uniform(16, 54)
        f.riga([(x, y), (x + math.cos(a) * l, y + math.sin(a) * l)], r.uniform(2, 5), r.uniform(70, 255))
    return f.fuori()


def buchi(quanti, seme):
    r = np.random.default_rng(seme); f = Foglio()
    for _ in range(quanti):
        q = 1.5 + 6.0 * r.random() ** 5; f.tondo(r.random() * M, r.random() * M, q * r.uniform(0.8, 1.5), q, r.uniform(90, 255))
    return f.fuori()


def fai():
    seg = cesello(9000, 11); buc = storci(storci(buchi(2300, 12), 5, 110, 31), 12, 40, 32); cre = crepe(13, 13)
    consumo = scalino(frattale(4, 3, 15), 0.40, 0.62)                      # dove la pietra è liscia per i passi, i segni non si leggono più
    seg = sfoca(seg, 0.7) * (1 - 0.72 * consumo)
    onde = frattale(5, 4, 16); grana = frattale(90, 3, 17)
    lastre = storci(pennellate(7, 22, 18), 90, 6, 33)                                          # sfogliature lunghe
    sfo = scalino(lastre * 0.6 + onde * 0.4, 0.47, 0.53)
    alt = 0.90 * onde + 0.12 * sfo - 0.20 * seg - 0.42 * sfoca(buc, 0.8) - 0.75 * sfoca(cre, 1.0) + 0.16 * grana
    gx = (np.roll(alt, -1, 1) - np.roll(alt, 1, 1)); gy = (np.roll(alt, -1, 0) - np.roll(alt, 1, 0))
    forza = 1.0 / max(np.percentile(np.abs(np.concatenate([gx, gy])), 99.0), 1e-6) * 0.42
    gx, gy = np.clip(gx * forza, -0.5, 0.5), np.clip(gy * forza, -0.5, 0.5)
    # il tono: velature larghe, pennellate, i segni che schiariscono gli orli, i buchi e le crepe piene di sporco
    velo = frattale(3, 3, 20); penn = pennellate(26, 8, 21) * 0.5 + pennellate(9, 30, 22) * 0.5
    macchie = scalino(frattale(9, 3, 23), 0.55, 0.72)
    tono = 0.50 + 0.42 * (velo - velo.mean()) + 0.20 * (penn - penn.mean()) + 0.16 * (grana - grana.mean()) + 0.07 * (sfo - sfo.mean()) - 0.10 * (macchie - macchie.mean())
    chiaro = sfoca(np.maximum(-(gx + gy), 0), 0.6)
    tono += 0.22 * (chiaro - chiaro.mean()) - 0.16 * seg * 0.6 - 0.30 * sfoca(buc, 0.6) - 0.34 * sfoca(cre, 0.9)
    tono += 0.5 - tono.mean()
    sana = 1 - np.clip(sfoca(cre, 0.5) * 1.5, 0, 1)
    return np.stack([np.clip(tono, 0, 1), 0.5 + gx, 0.5 + gy, sana], -1), alt


def main():
    q, alt = fai()
    Image.fromarray((np.clip(q, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(QUI, "..", "..", "godot", "texture", "pietra_loto.png"), optimize=True)
    if "--anteprima" in sys.argv:
        dove = sys.argv[sys.argv.index("--anteprima") + 1]; os.makedirs(dove, exist_ok=True)
        n = np.stack([-(q[..., 1] - 0.5) * 1.6, -(q[..., 2] - 0.5) * 1.6, np.ones((N, N))], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        l = np.array([-0.55, -0.55, 0.62]); l /= np.linalg.norm(l); luce = np.clip((n * l).sum(-1), 0, 1) / 0.62
        c = np.array([0.52, 0.48, 0.45])[None, None] * (0.45 + 1.1 * q[..., 0:1]) * luce[..., None] * (0.35 + 0.65 * q[..., 3:4])
        c = np.concatenate([c, c], 1)
        Image.fromarray((np.clip(c, 0, 1) ** (1 / 1.4) * 255).astype(np.uint8)).save(os.path.join(dove, "pietra_loto.png"))
    print("pietra_loto.png scritta: tono medio %.3f" % q[..., 0].mean())


if __name__ == "__main__":
    main()
