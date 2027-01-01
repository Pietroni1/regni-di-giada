#!/usr/bin/env python3
"""Le nubi del cielo antico, dipinte: due fogli che lo shader (godot/shader/cielo.gdshaderinc) fa scorrere e illumina dalla parte del sole o della luna.

  nubi_falda.png   1024 x 1024, si ripete dai quattro lati: le nubi alte, viste da sotto.
  nubi_banco.png   2048 x 256, si ripete in giro: le nubi in piedi in fondo all'orizzonte (da -3 a 42 gradi), viste di fianco.

Nella falda: R = quanto è fitta la nube in quel punto, distribuito pari (con la soglia a 0,6 è coperto il 40% del cielo: il maltempo abbassa la soglia), G e B = da che parte
pende (0,5 = piatto), A = la mano del pennello, tratti lunghi che girano attorno alle nubi. Nel banco: R = chi c'è anche col sereno (1) e chi arriva solo col maltempo (0 = niente),
G e B = da che parte guarda, A = quanto è vicino a un orlo acceso (1) o giù nell'ombra (0), già coi tratti sopra.

    python3 tools/effetti/nubi.py                       scrive i due fogli (poi tools/banco/importa.sh)
    python3 tools/effetti/nubi.py --foto cartella       anche le anteprime
"""
import argparse, os
import numpy as np
from PIL import Image

QUI = os.path.dirname(os.path.abspath(__file__))
DOVE = os.path.join(QUI, "..", "..", "godot", "texture")


def rumore(x, y, px, py, sorte):
    """rumore a valori che si richiude ogni px, py caselle"""
    g = sorte.random((py, px))
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    f, h = x - i, y - j
    f, h = f * f * f * (f * (f * 6 - 15) + 10), h * h * h * (h * (h * 6 - 15) + 10)
    a, b = g[j % py, i % px], g[j % py, (i + 1) % px]
    c, d = g[(j + 1) % py, i % px], g[(j + 1) % py, (i + 1) % px]
    return (a * (1 - f) + b * f) * (1 - h) + (c * (1 - f) + d * f) * h


def sfoca(a, giri):
    for _ in range(giri):
        a = (a * 2 + np.roll(a, 1, 0) + np.roll(a, -1, 0)) / 4
        a = (a * 2 + np.roll(a, 1, 1) + np.roll(a, -1, 1)) / 4
    return a


def pari(a):
    """i valori rimessi in fila: ogni soglia t lascia fuori proprio la parte t dell'immagine"""
    r = np.empty(a.size)
    r[np.argsort(a, axis=None)] = np.linspace(0, 1, a.size)
    return r.reshape(a.shape)


def pennello(gx, gy, sorte, lungo=14, largo=1.0):
    """tratti lunghi di traverso alla pendenza: un rumore fine trascinato lungo il verso della nube (come il pelo di un pennello)"""
    H, W = gx.shape
    grana = sfoca(sorte.random((H, W)), 1)
    n = np.hypot(gx, gy) + 1e-6
    tx, ty = -gy / n, gx / n
    y, x = np.mgrid[0:H, 0:W].astype(float)
    tot = grana.copy()
    for verso in (1, -1):
        qx, qy = x.copy(), y.copy()
        for _ in range(lungo):
            i, j = np.round(qx).astype(int) % W, np.round(qy).astype(int) % H
            vx, vy = tx[j, i], ty[j, i]
            qx += vx * verso * largo
            qy += vy * verso * largo
            tot += grana[np.round(qy).astype(int) % H, np.round(qx).astype(int) % W]
    return pari(tot)


def falda(N, seme):
    sorte = np.random.default_rng(seme)
    y, x = np.mgrid[0:N, 0:N] / N
    # il vento le storce: un giro largo e uno stretto
    sx = (rumore(x * 3, y * 3, 3, 3, sorte) - 0.5) * 0.20 + (rumore(x * 9, y * 9, 9, 9, sorte) - 0.5) * 0.050
    sy = (rumore(x * 3, y * 3, 3, 3, sorte) - 0.5) * 0.20 + (rumore(x * 9, y * 9, 9, 9, sorte) - 0.5) * 0.050
    u, v = x + sx, y + sy
    largo = rumore(u * 3, v * 5, 3, 5, sorte) * 0.6 + rumore(u * 6, v * 9, 6, 9, sorte) * 0.4
    colmi, a, tot = np.zeros((N, N)), 1.0, 0.0
    for px, py in ((6, 9), (13, 19), (27, 40), (58, 83), (121, 170)):
        r = rumore(u * px, v * py, px, py, sorte)
        colmi += a * np.abs(2 * r - 1) ** 0.85          # le pieghe strette stanno dove il rumore passa per il mezzo: fra un colmo e l'altro
        tot += a
        a *= 0.56
    return largo * 0.62 + colmi / tot * 0.48, sorte


def pendenza(a):
    return (np.roll(a, -1, 1) - np.roll(a, 1, 1)) / 2, (np.roll(a, -1, 0) - np.roll(a, 1, 0)) / 2


def foglio_falda(N=1024):
    a, sorte = falda(N, 7)
    # il rilievo: soprattutto le forme grosse, e i riccioli appena (tutti uguali, era corteccia)
    gx, gy = np.zeros((N, N)), np.zeros((N, N))
    for giri, peso in ((3, 0.30), (30, 0.45), (150, 0.55)):
        x, y = pendenza(sfoca(a, giri))
        k = peso / np.percentile(np.hypot(x, y), 90)
        gx += x * k
        gy += y * k
    gx, gy = gx / np.sqrt(1 + gx * gx + gy * gy), gy / np.sqrt(1 + gx * gx + gy * gy)
    lx, ly = pendenza(sfoca(a, 24))          # il pennello segue le forme grosse, non ogni ricciolo
    tratti = pennello(lx, ly, sorte)
    return np.stack([pari(a + (tratti - 0.5) * 0.030), 0.5 + 0.5 * gx, 0.5 + 0.5 * gy, tratti], -1)


def smerli(x, passo, sorte):
    """un orlo ad archetti di larghezze diverse, con le punte in giù: 0 nelle pieghe, 1 in cima agli archi"""
    n = int(np.ceil((x[-1] - x[0]) / passo)) + 3
    tagli = np.cumsum(passo * (0.55 + 0.9 * sorte.random(n * 2))) + x[0] - 2 * passo
    i = np.clip(np.searchsorted(tagli, x) - 1, 0, len(tagli) - 2)
    f = (x - tagli[i]) / (tagli[i + 1] - tagli[i])
    alti = (tagli[i + 1] - tagli[i]) / passo
    return np.sqrt(np.maximum(0, 1 - (2 * f - 1) ** 2)) * alti


def foglio_banco(W=2048, H=256, seme=5):
    """I cumuli in piedi, come si dipingono: tante quinte una davanti all'altra, ognuna con l'orlo di sopra ad archetti che prende la luce e il corpo che scende nell'ombra, dove
    comincia l'orlo acceso di quella davanti. (Fatti di palle erano mucchi di sassi.)"""
    sorte = np.random.default_rng(seme)
    gradi = 45.0 / H          # da -3 (in fondo al foglio) a 42 gradi
    suolo = H - 3.0 / gradi
    R, GX, GY, CORPO = np.zeros((H, W)), np.zeros((H, W)), np.zeros((H, W)), np.zeros((H, W))

    def quinta(cx, base, largo, su, passo, chi, pende, fianco=0.0, buio=1.0):          # fianco: da che parte della torre sta (-1 … 1); buio: quanto è giù nell'ombra
        x = np.arange(int(cx - largo), int(cx + largo) + 1).astype(float)
        q = (x - cx) / largo
        gobba = np.maximum(0, 1 - np.abs(q) ** 2.2) ** 0.62
        cima = su * gobba * (1 + pende * q) + (smerli(x, passo, sorte) * 0.44 + smerli(x, passo * 0.37, sorte) * 0.12) * passo * np.minimum(1, gobba * 1.6)
        alto = base - cima
        dx = np.gradient(sfoca(alto[None], 1)[0])
        y = np.arange(H)[:, None]
        sotto = y - alto[None]
        dentro = (sotto > 0) & (y < base) & (R[:, x.astype(int) % W] <= chi)          # chi può mancare non copre chi c'è sempre: nel cielo restava il suo buco
        cala = np.exp(-np.maximum(sotto, 0) / (passo * 0.70 + su * 0.20))
        nx = np.clip(dx, -1.3, 1.3)[None] * cala * 0.75 + 0.95 * fianco + 0.35 * q[None]
        ny = -(0.25 + 0.75 * cala) * np.ones_like(nx)
        n = np.sqrt(1 + 0.6 * nx * nx)
        col = x.astype(int) % W
        for m, val in ((R, np.full_like(nx, chi)), (GX, nx / n), (GY, ny / n * cala), (CORPO, cala * buio)):
            pezzo = m[:, col]
            pezzo[dentro] = val[dentro]
            m[:, col] = pezzo

    nuvole, c = [], 0.0
    while c < W - 40:
        g = sorte.random() ** 1.3
        nuvole.append((c, g, sorte.random()))
        c += 42 + 60 * sorte.random() + 70 * g
    for cx, g, chi in sorted(nuvole, key=lambda n: -n[1]):          # le torri dietro, le basse davanti
        largo, su = 34 + 74 * g + 26 * sorte.random(), 16 + 104 * g ** 1.15
        chi = 0.20 + 0.80 * chi
        piega = (sorte.random() - 0.5) * 0.9          # il vento la butta da una parte
        n = int(8 + 17 * g)
        for i in range(n):          # dalla cima, in fondo, fino alla base, davanti
            t = (1 - i / (n - 1)) ** 0.85
            giro = (sorte.random() - 0.5) * 2
            lw = largo * (0.18 + 0.46 * (1 - t) ** 0.8) * (0.70 + 0.6 * sorte.random())
            px = cx + giro * (largo - lw) * (1 - 0.55 * t) + piega * su * t
            passo = (5 + 15 * g) * (0.45 + 1.0 * sorte.random() ** 1.4)          # riccioli grossi e piccoli insieme: tutti uguali, era un cavolfiore
            quinta(px, suolo + 8, lw, su * (0.16 + 0.16 * sorte.random()) + 4 + (4 + su * 0.80 * t), passo, chi, (sorte.random() - 0.5) * 0.6,
                np.clip((px - cx - piega * su * t) / largo * 1.2, -1, 1), 0.50 + 0.50 * t)
    # i banchi di foschia, lunghi e bassi coi capi tondi, che tagliano i piedi a tutto
    for i in range(26):
        cx, lw = sorte.random() * W, 60 + 120 * sorte.random()
        quinta(cx, suolo - 2 - 26 * sorte.random() ** 1.6, lw, 3 + 4 * sorte.random(), 26, 0.30 + 0.70 * sorte.random(), 0.0)
    # l'orlo strappato: tutto il foglio spostato di poco da un rumore
    y, x = np.mgrid[0:H, 0:W].astype(float)
    dx = (rumore(x / W * 128, y / H * 16, 128, 16, sorte) - 0.5) * 7 + (rumore(x / W * 512, y / H * 64, 512, 64, sorte) - 0.5) * 3
    dy = (rumore(x / W * 128, y / H * 16, 128, 16, sorte) - 0.5) * 6 + (rumore(x / W * 512, y / H * 64, 512, 64, sorte) - 0.5) * 3
    i, j = np.round(x + dx).astype(int) % W, np.clip(np.round(y + dy).astype(int), 0, H - 1)
    R, GX, GY, CORPO = R[j, i], GX[j, i], GY[j, i], CORPO[j, i]
    tratti = pennello(sfoca(CORPO, 2) * 0 + pendenza(sfoca(CORPO, 3))[0], pendenza(sfoca(CORPO, 3))[1], sorte, 8)
    return np.stack([R, 0.5 + 0.5 * np.clip(GX, -1, 1), 0.5 + 0.5 * np.clip(GY, -1, 1), np.clip(CORPO * 0.72 + tratti * 0.28, 0, 1)], -1)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--foto", default="")
    a = p.parse_args()
    f, b = foglio_falda(), foglio_banco()
    for nome, im in (("nubi_falda", f), ("nubi_banco", b)):
        Image.fromarray(np.round(im * 255).astype(np.uint8), "RGBA").save(os.path.join(DOVE, nome + ".png"))
        print("scritto", nome, im.shape)
        if a.foto:
            g = [Image.fromarray(np.round(im[..., k] * 255).astype(np.uint8)) for k in range(4)]
            W, H = g[0].size
            in_fila = W > H * 2
            o = Image.new("L", (W, H * 4) if in_fila else (W * 2, H * 2))
            for k, q in enumerate(g):
                o.paste(q, (0, H * k) if in_fila else (W * (k % 2), H * (k // 2)))
            o.save(os.path.join(a.foto, nome + ".png"))


if __name__ == "__main__":
    main()
