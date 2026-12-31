#!/usr/bin/env python3
"""Il Foglio (note/finale.md): il contratto su cui si combatte l'ultimo scontro, scritto davvero. Si legge entrando da sud, camminandoci sopra.

    python3 tools/antico/foglio.py [--font titoli.ttf]        scrive godot/texture/antico/foglio.png (poi tools/banco/importa.sh)

Un'immagine di 1408 quadretti per lato, 45 metri: R quanto inchiostro, G quanto rosso (il sigillo del re, i rigoli), B com'è la carta (macchie, pieghe, orli bruciati).
La colonna 0 è a x = +22,5 (la sinistra di chi entra), la riga 0 a z = +22,5 (in fondo, dove sta il gigante). La firma del re sta dove dice FIRMA_RE in shared/incursioni.js: le regole
fanno salvo quel cerchio, e qui si deve vedere perché. L'ultima riga è di un'altra mano: pende, le lettere sono una grande e una piccola, il pennello pesa.
Serve Pillow; il carattere dei titoli è un .woff2, e per aprirlo servono fonttools e brotli (o un .ttf dato con --font)."""
import argparse, io, os, re, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

QUI = os.path.dirname(os.path.abspath(__file__)); RADICE = os.path.join(QUI, "..", ".."); USCITA = os.path.join(RADICE, "godot", "texture", "antico", "foglio.png")
N, LATO = 1408, 45.0; K = N / LATO; dado = np.random.default_rng(1127)
px = lambda x: (LATO / 2 - x) * K
py = lambda z: (LATO / 2 - z) * K
testo_js = open(os.path.join(RADICE, "shared", "incursioni.js"), encoding="utf8").read()
RE = [float(v) for v in re.search(r"FIRMA_RE = \{ x: ([-\d.]+), z: ([-\d.]+), r: ([\d.]+) \}", testo_js).groups()]
CORPO = [(16.2, "I tre regni ricevono"), (12.6, "vittorie, abbondanza, tempo."), (8.8, "Danno in pegno il volto,"), (5.2, "il nome e la parola."), (1.4, "Garante per tutti, il re.")]
ULTIMA = [(-12.0, "e per me risponda chi arriverà"), (-15.2, "quando suonano le campane")]


def rumore(passo, seme, ottave=3):
    r = np.random.default_rng(seme); tot = np.zeros((N, N), np.float32); a = 1.0; s = 0.0
    for o in range(ottave):
        n = max(2, int(LATO / passo * 2 ** o) + 2); im = Image.fromarray((r.random((n, n)) * 255).astype(np.uint8)).resize((N, N), Image.BICUBIC); tot += a * np.asarray(im, np.float32) / 255; s += a; a *= 0.5
    return tot / s


def carattere(dove, misura):
    if dove.endswith(".woff2"):
        from fontTools.ttLib import TTFont
        f = TTFont(dove); f.flavor = None; b = io.BytesIO(); f.save(b); b.seek(0); return ImageFont.truetype(b, misura)
    return ImageFont.truetype(dove, misura)


def riga(im, font, t, x, z, largo=None):
    """Una riga centrata in x; `largo`: quanti metri deve occupare."""
    d = ImageDraw.Draw(im); l = d.textlength(t, font=font); d.text((px(x) - l / 2, py(z)), t, font=font, fill=255, anchor="ls")


def main():
    a = argparse.ArgumentParser(); a.add_argument("--font", default=os.path.join(RADICE, "godot", "font", "titoli.woff2")); a.add_argument("--uscita", default=USCITA); o = a.parse_args()
    inch = Image.new("L", (N, N), 0); rosso = Image.new("L", (N, N), 0); grande = carattere(o.font, int(3.1 * K))
    for z, t in CORPO:
        riga(inch, grande, t, 0.0, z - 1.1)
    # l'ultima riga: una bambina di sei anni con un pennello più grosso del braccio
    for z, t in ULTIMA:
        lettere = []; tot = 0.0
        for c in t:
            m = int(K * dado.uniform(2.15, 3.05) * (1.18 if c in "lhdqpt" else 1.0)); f = carattere(o.font, m); w = f.getlength(c) * dado.uniform(0.98, 1.10); lettere.append((c, f, w)); tot += w
        x = (N - tot) / 2 - 0.6 * K; giu = 0.0
        for c, f, w in lettere:
            giu += dado.uniform(-0.10, 0.13) * K; giu *= 0.86
            if c != " ":
                q = Image.new("L", (int(w * 2.4) + 40, int(5.0 * K)), 0); ImageDraw.Draw(q).text((q.width / 2, 3.3 * K), c, font=f, fill=255, anchor="ms"); q = q.rotate(dado.uniform(-9, 9), resample=Image.BICUBIC, center=(q.width / 2, 3.0 * K))
                if dado.random() < 0.45:
                    q = q.filter(ImageFilter.MaxFilter(3 if dado.random() < 0.6 else 5))          # qui ha premuto
                inch.paste(255, (int(x + w / 2 - q.width / 2), int(py(z) - 3.3 * K + giu)), q)
            x += w
    d = ImageDraw.Draw(inch)
    # i righi leggeri su cui sta scritto, e in fondo lo spazio per l'ultima firma
    dr = ImageDraw.Draw(rosso)
    for z, _ in CORPO:
        dr.line([(px(20.2), py(z - 1.75)), (px(-20.2), py(z - 1.75))], fill=70, width=2)
    for x in (20.6, -20.6):
        dr.line([(px(x), py(20.0)), (px(x), py(-20.4))], fill=120, width=3); dr.line([(px(x * 0.985), py(20.0)), (px(x * 0.985), py(-20.4))], fill=80, width=1)
    for k in range(34):
        d.line([(px(12.0 - k * 0.72), py(-19.4)), (px(12.0 - k * 0.72 - 0.42), py(-19.4))], fill=150, width=3)
    # la firma del re: uno svolazzo dritto, da re, e il suo sigillo quadrato, rosso, col segno in negativo
    x0, z0, r0 = RE; t = np.linspace(0, 1, 260)
    for (fx, fz, g0) in ((lambda t: 3.9 - 7.6 * t, lambda t: 1.7 + 1.5 * np.sin(t * 9.4) * (1 - 0.55 * t), 9.0), (lambda t: 2.6 - 5.6 * t, lambda t: -0.3 + 0.55 * np.sin(t * 5.2 + 1.0), 6.0), (lambda t: 4.4 - 9.2 * t, lambda t: -3.4 + 0.5 * t, 5.0)):
        for q in t:
            r = g0 * (0.45 + 0.75 * np.sin(np.pi * min(1.0, q * 1.15)) ** 0.7); X, Y = px(x0 + fx(q)), py(z0 + fz(q)); d.ellipse([X - r, Y - r * 0.8, X + r, Y + r * 0.8], fill=235)
    s = 2.15 * K; X, Y = px(x0 - 1.6), py(z0 - 0.9); dr.rectangle([X - s, Y - s, X + s, Y + s], fill=255); dr.rectangle([X - s * 0.86, Y - s * 0.86, X + s * 0.86, Y + s * 0.86], outline=0, width=5)
    for p in ([(-0.60, -0.52), (0.60, -0.52)], [(0, -0.72), (0, 0.66)], [(-0.44, -0.06), (0.44, -0.06)], [(-0.66, 0.62), (0.66, 0.62)], [(0.30, 0.22), (0.48, 0.42)]):          # il segno: tre righe e un'asta, più un punto
        dr.line([(X + s * u, Y + s * v) for u, v in p], fill=0, width=int(0.17 * s))
    R = r0 * K; dr.ellipse([px(x0) - R, py(z0) - R, px(x0) + R, py(z0) + R], outline=90, width=4)          # il cerchio dove si è appoggiato il palmo del re: si vede appena
    # l'inchiostro vero: beve la carta, si sbava, dove il pennello era asciutto lascia le setole
    A = np.asarray(inch.filter(ImageFilter.GaussianBlur(1.1)), np.float32) / 255; n1, n2, n3 = rumore(0.35, 1), rumore(2.6, 2), rumore(0.12, 3, 1); sec = np.clip((n2 - 0.52) * 4, 0, 1)
    A = np.clip((A + (n1 - 0.5) * 0.55 - 0.36) * 4.0, 0, 1) * (1 - 0.62 * sec * (n3 > 0.55)) * (0.80 + 0.35 * n1); alone = np.asarray(inch.filter(ImageFilter.GaussianBlur(7)), np.float32) / 255 * 0.16 * n1 * 2; A = np.maximum(A, alone)
    B = np.asarray(rosso.filter(ImageFilter.GaussianBlur(0.8)), np.float32) / 255; B = np.clip(B * (0.45 + 1.0 * n1) - 0.10 * (n3 > 0.72), 0, 1)
    # la carta: macchie, le pieghe di quando stava in tasca a una bambina, gli orli bruciati
    yy, xx = np.mgrid[0:N, 0:N] / N; C = 0.62 + 0.34 * (rumore(6.0, 5) - 0.5) + 0.20 * (n1 - 0.5) + 0.10 * (n3 - 0.5)
    for c, assi in ((0.25, yy), (0.5, yy), (0.75, yy), (0.3333, xx), (0.6666, xx)):
        dist = (assi - c - 0.003 * (rumore(8.0, int(c * 100)) - 0.5)) * LATO; C += 0.10 * np.exp(-((dist - 0.10) / 0.09) ** 2) - 0.20 * np.exp(-((dist + 0.05) / 0.07) ** 2)
    orlo = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy)) * LATO + (rumore(1.6, 9) - 0.5) * 2.2; C *= 0.22 + 0.78 * np.clip((orlo - 0.6) / 1.5, 0, 1); m = rumore(4.2, 12); C -= 0.16 * np.clip((np.abs(m - 0.56) < 0.012) * 1.0, 0, 1) + 0.06 * (m > 0.56)          # il fondo di una tazza, un po' di vino
    im = np.stack([A, B, np.clip(C, 0, 1)], 2); im = (np.round(im * 31) / 31 * 255).astype(np.uint8)          # pochi toni, come le altre materie antiche
    Image.fromarray(im).save(o.uscita, optimize=True); print(os.path.normpath(o.uscita), os.path.getsize(o.uscita) // 1024, "KB")


if __name__ == "__main__":
    main()
