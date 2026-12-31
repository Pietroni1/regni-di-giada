#!/usr/bin/env python3
"""Le foglie delle chiome, cotte una volta per tutte: godot/texture/antico/foglie.png.

  python3 tools/antico/foglie.py [--anteprima cartella]

Il disegno di una fronda (chioma.gdshader) è sempre lo stesso per ogni specie: ciliegio, pino, acero, foglie. Lo shader lo rifaceva da capo in ogni punto, provando nove
foglie per volta con la loro forma, e nella Selva una vista è quasi tutta fronde. Qui le stesse formule, con gli stessi numeri a caso, si calcolano una volta sola.

Tre riquadri uno sotto l'altro, ognuno con le quattro specie disposte come nelle UV dei modelli (sopra ciliegio e pino, sotto acero e foglie); i numeri stanno in rosso, verde e blu:
  0 da lontano   quanto è pieno · numero della macchia · ombra
  1 da vicino    radice di quanto si è dentro la foglia · numero della foglia · venatura
  2 da vicino    piega x · piega y (0,5 = niente) · ombra
Senza alfa apposta: Godot, importando, ritocca i colori dove l'alfa è zero. Nel .import: compress/mode=0, mipmaps no, detect_3d/compress_to=0.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

RADICE = Path(__file__).resolve().parents[2]
LATO = 256                          # punti per specie: un quadretto dello stile antico è sempre più grande di così
F = np.float32
PIEGA = 1.1                         # la piega sta fra -PIEGA e +PIEGA
OMBRA = 1.1


def fract(x):
    return x - np.floor(x)


def h21(x, y):
    x = fract(x * F(123.34)); y = fract(y * F(456.21))
    d = x * (x + F(45.32)) + y * (y + F(45.32))
    x = x + d; y = y + d
    return fract(x * y)


def liscio(a, b, x):
    t = np.clip((x - F(a)) / F(b - a), 0, 1)
    return t * t * (F(3) - F(2) * t)


def forma(specie, px, py):
    """La forma di una foglia nel suo spazio (1 = dal centro alla punta): > 0 dentro, e le venature."""
    if specie in (0, 2):
        r = np.hypot(px, py); a = np.arctan2(py, px)
        if specie == 0:
            k = np.abs(np.cos(a * F(2.5)))
            v = liscio(0.36, 0.05, r) + F(0.35) * liscio(0.90, 1.0, k) * liscio(0.75, 0.2, r)
            return F(0.52) + F(0.46) * np.sqrt(k) - F(0.15) * liscio(0.92, 1.0, k) - r, v
        t = np.abs(fract(a * F(0.79577) + F(0.5)) - F(0.5)) * F(2)
        v = liscio(0.10, 0.0, t * r) * liscio(1.0, 0.5, r)
        orlo = (F(1) - F(0.70) * np.power(t, F(0.62))) * (F(0.80) + F(0.22) * np.cos(a))
        gambo = np.where(px < 0, F(0.035) - np.maximum(np.abs(py), -px - F(0.95)), F(-1))
        return np.maximum(orlo - r, gambo), v
    w = F(0.25 if specie == 1 else 0.46) * (F(1) - px * px) * (F(1) - F(0.30) * px)
    v = liscio(0.06, 0.015, np.abs(py))
    if specie == 3:
        v = np.maximum(v, F(0.6) * liscio(0.86, 1.0, np.abs(fract((px - np.abs(py) * F(1.2)) * F(3.5)) * F(2) - F(1))))
    return w - np.abs(py), v


def fronda(specie):
    """Le tre immagini (lontano, vicino, piega) di una specie."""
    q = (np.arange(LATO, dtype=F) + F(0.5)) / F(LATO)
    lx, ly = np.meshgrid(q, q)
    fitte = F(13.0 if specie == 1 else 9.0)
    gx, gy = lx * fitte, ly * fitte
    ix, iy = np.floor(gx), np.floor(gy)
    fx, fy = gx - ix, gy - iy
    # da lontano: macchie sparse dentro un disco
    d = np.full_like(lx, F(9)); num = np.zeros_like(lx)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx, cy = ix + F(ox), iy + F(oy)
            rx = F(ox) + h21(cx, cy) - fx; ry = F(oy) + h21(cx + F(9), cy + F(9)) - fy
            if specie == 1:
                rx = rx * F(2.4)
            dd = np.hypot(rx, ry); meno = dd < d
            d = np.where(meno, dd, d); num = np.where(meno, h21(cx + F(5), cy + F(5)), num)
    disco = F(1) - liscio(0.36, 0.47, np.hypot(lx - F(0.5), (ly - F(0.5)) * F(1.08)))
    lontano = np.stack([(F(1) - liscio(0.30, 0.52, d)) * disco, num, F(1) - liscio(0.1, 0.5, d) * F(0.35)], -1)
    # da vicino: foglie intere, una sull'altra; vince quella col numero più alto
    lunga = F({0: 0.62, 1: 1.30, 2: 0.98, 3: 0.88}[specie])
    cima = np.full_like(lx, F(-1)); dentro = np.zeros_like(lx); vena = np.zeros_like(lx)
    pfx = np.zeros_like(lx); pfy = np.zeros_like(lx); gcx = np.zeros_like(lx); gsy = np.zeros_like(lx)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            cx, cy = ix + F(ox), iy + F(oy)
            mx = F(ox) + h21(cx, cy); my = F(oy) + h21(cx + F(9), cy + F(9))
            fuori = np.hypot((ix + mx) / fitte - F(0.5), ((iy + my) / fitte - F(0.5)) * F(1.08)) > F(0.41)
            n = h21(cx + F(5), cy + F(5)); a = h21(cx + F(3), cy + F(3))
            a = F(1.5708) + (a - F(0.5)) * F(1.3) if specie == 1 else a * F(6.2832)
            c, s = np.cos(a), np.sin(a)
            rx, ry = fx - mx, fy - my
            m = lunga * (F(0.82) + F(0.36) * h21(cx + F(7), cy + F(7)))
            px, py = (rx * c + ry * s) / m, (ry * c - rx * s) / m
            e, v = forma(specie, px, py)
            vince = ~fuori & (n >= cima) & (e > 0)
            cima = np.where(vince, n, cima); dentro = np.where(vince, e, dentro); vena = np.where(vince, v, vena)
            pfx = np.where(vince, px, pfx); pfy = np.where(vince, py, pfy); gcx = np.where(vince, c, gcx); gsy = np.where(vince, s, gsy)
    num = np.maximum(cima, F(0))
    ombra = (F(0.62) + F(0.38) * num) * (F(0.86) + F(0.20) * np.clip(pfx * F(0.5) + F(0.5), 0, 1))
    curva = np.clip(pfy * F(2), -1, 1) * F(0.6)
    kx = h21(num, np.full_like(num, F(1.7))) - F(0.5) - gsy * curva
    ky = h21(num, np.full_like(num, F(4.1))) - F(0.5) + gcx * curva
    vicino = np.stack([np.sqrt(np.clip(dentro, 0, 1)), num, np.clip(vena, 0, 1)], -1)
    piega = np.stack([np.clip(kx / F(PIEGA), -1, 1) * F(0.5) + F(0.5), np.clip(ky / F(PIEGA), -1, 1) * F(0.5) + F(0.5), ombra / F(OMBRA)], -1)
    piega[dentro <= 0] = (0.5, 0.5, 0.62 * 0.96 / OMBRA)
    return lontano, vicino, piega


def tavola():
    specie = [fronda(k) for k in range(4)]
    fogli = []
    for k in range(3):
        fogli.append(np.concatenate([np.concatenate([specie[0][k], specie[1][k]], 1), np.concatenate([specie[2][k], specie[3][k]], 1)], 0))
    return np.concatenate(fogli, 0)


if __name__ == '__main__':
    t = tavola()
    im = Image.fromarray((np.clip(t, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGB')
    if '--anteprima' in sys.argv:
        c = Path(sys.argv[sys.argv.index('--anteprima') + 1]); c.mkdir(parents=True, exist_ok=True)
        im.save(c / 'foglie.png')
    else:
        im.save(RADICE / 'godot' / 'texture' / 'antico' / 'foglie.png', optimize=True)
    print('foglie: %d x %d' % im.size)
