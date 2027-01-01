#!/usr/bin/env python3
"""Gli sbuffi di fumo e di polvere, dipinti: quattro nuvole a brandelli, 64 quadretti per lato, in un foglio 2 x 2 (godot/texture/fumo.png).

Ogni sbuffo è un mucchio di palle illuminate dall'alto: R = che tono ha il quadretto (a gradini: fianco in ombra, mezzo, colmo acceso), G = quanto resiste prima di
strapparsi (1 in mezzo, 0 sull'orlo: con l'età lo shader alza la soglia, e il fumo si mangia da fuori a brandelli invece di diventare trasparente).

    python3 tools/effetti/fumo.py                  scrive godot/texture/fumo.png (poi tools/banco/importa.sh)
    python3 tools/effetti/fumo.py --foto file.png  anche l'anteprima: i quattro sbuffi, ognuno a cinque età
"""
import argparse, os
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, "..", "..", "godot", "texture", "fumo.png")
N = 64


def rumore(n, celle, sorte):
    g = sorte.random((celle + 1, celle + 1))
    x = np.linspace(0, celle, n, endpoint=False)
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    a = g[i][:, i] * (1 - f)[None, :] + g[i][:, i + 1] * f[None, :]
    b = g[i + 1][:, i] * (1 - f)[None, :] + g[i + 1][:, i + 1] * f[None, :]
    return a * (1 - f)[:, None] + b * f[:, None]


def sbuffo(seme):
    sorte = np.random.default_rng(seme)
    y, x = np.mgrid[0:N, 0:N]
    u, v = (x + 0.5) / N * 2 - 1, 1 - (y + 0.5) / N * 2          # v in su
    tira = lambda: (rumore(N, 5, sorte) - 0.5) * 0.34 + (rumore(N, 13, sorte) - 0.5) * 0.20          # il vento lo storce: senza, erano sassi
    u, v = u + tira(), v + tira()
    alto = np.full((N, N), -1.0)
    nx, ny = np.zeros((N, N)), np.zeros((N, N))
    # le palle: una in mezzo, poi sempre più piccole verso l'orlo
    palle = [(0.0, -0.04, 0.40)]
    for i in range(26):
        a = sorte.random() * 2 * np.pi
        r = 0.16 + 0.48 * sorte.random() ** 0.8
        palle.append((np.cos(a) * r * 1.06, np.sin(a) * r * 0.90 + 0.02, 0.30 - 0.27 * (r - 0.16) - 0.07 * sorte.random()))
    for cx, cy, r in palle:
        d2 = ((u - cx) ** 2 + (v - cy) ** 2) / (r * r)
        h = np.where(d2 < 1, np.sqrt(np.maximum(0, 1 - d2)) * r + 0.30 * (0.7 - np.hypot(cx, cy)), -1)
        su = h > alto
        alto = np.where(su, h, alto)
        nx, ny = np.where(su, (u - cx) / r, nx), np.where(su, (v - cy) / r, ny)
    dentro = alto > -0.9
    grana = rumore(N, 16, sorte) * 0.5 + sorte.random((N, N)) * 0.5
    luce = 0.50 + 0.34 * (ny * 0.90 - nx * 0.34) + 0.26 * v + (grana - 0.5) * 0.22
    toni = np.floor(np.clip(luce, 0, 0.999) * 6) / 5
    orlo = np.clip(1.0 - np.hypot(u * 0.96, v * 1.02) * 1.05, 0, 1)
    brandelli = rumore(N, 8, sorte) * 0.6 + rumore(N, 15, sorte) * 0.4
    resiste = np.clip(orlo * 0.95 + np.clip(alto, 0, 1) * 0.35 + (brandelli - 0.5) * 0.95 + (grana - 0.5) * 0.16, 0.02, 1.0)
    return np.where(dentro, toni, 0), np.where(dentro, resiste, 0)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--foto", default="")
    a = p.parse_args()
    foglio = np.zeros((N * 2, N * 2, 3), np.uint8)
    pezzi = [sbuffo(s) for s in (11, 23, 37, 58)]
    for i, (t, r) in enumerate(pezzi):
        y, x = (i // 2) * N, (i % 2) * N
        foglio[y:y + N, x:x + N, 0] = np.round(t * 255)
        foglio[y:y + N, x:x + N, 1] = np.round(r * 255)
    Image.fromarray(foglio).save(USCITA)
    print("scritto", os.path.normpath(USCITA))
    if a.foto:
        k = 3
        o = Image.new("RGB", (N * k * 5, N * k * 4), (74, 66, 46))
        terra = np.array([0.40, 0.33, 0.25])
        for i, (t, r) in enumerate(pezzi):
            for j, eta in enumerate((0.12, 0.3, 0.45, 0.6, 0.8)):
                copre = r > eta * 0.9
                c = terra[None, None] * (0.45 + 0.70 * t[..., None])
                im = np.where(copre[..., None], c, np.array([74, 66, 46]) / 255.0)
                o.paste(Image.fromarray((im * 255).astype(np.uint8)).resize((N * k, N * k), Image.NEAREST), (j * N * k, i * N * k))
        o.save(a.foto)


if __name__ == "__main__":
    main()
