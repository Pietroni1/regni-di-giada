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


def larga(a, r, giri=2):
    """sfocatura a scatola di raggio r; gli orli si allungano"""
    r = int(max(1, round(r)))
    for _ in range(giri):
        for asse in (0, 1):
            p = [(0, 0), (0, 0)]
            p[asse] = (r + 1, r)
            c = np.cumsum(np.pad(a, p, mode="edge"), axis=asse)
            n = c.shape[asse]
            a = (np.take(c, np.arange(2 * r + 1, n), asse) - np.take(c, np.arange(0, n - 2 * r - 1), asse)) / (2 * r + 1)
    return a


def foglio_banco(W=2048, H=256, seme=5):
    """I cumuli in piedi, come si dipingono: tanti lobi uno davanti all'altro, ognuno girato verso fuori, con l'orlo ad archetti che prende la luce e il corpo che scende nell'ombra,
    dove comincia l'orlo acceso di quello davanti. In certi punti l'orlo si legge, in altri si scioglie nella massa. (Fatti di palle erano mucchi di sassi; con l'orlo solo in alto,
    colonne coi fianchi a piombo e strisce verticali.)"""
    sorte = np.random.default_rng(seme)
    gradi = 45.0 / H          # da -3 (in fondo al foglio) a 42 gradi
    suolo = H - 3.0 / gradi
    R, GX, GY, L = np.zeros((H, W)), np.zeros((H, W)), np.zeros((H, W)), np.zeros((H, W))

    def lobo(cx, cy, r, alto, ang, passo, chi, fianco, chiaro):          # ang: da che parte è girato (0 = in su); fianco: da che parte della nube sta (-1 … 1)
        m = int(max(r, alto) * 1.25 + passo + 4)
        x0, y0 = int(cx) - m, int(cy) - m
        y, x = np.mgrid[y0:y0 + 2 * m + 1, x0:x0 + 2 * m + 1].astype(float)
        dx, dy, ca, sa = x - cx, y - cy, np.cos(ang), np.sin(ang)
        u, v = dx * ca + dy * sa, dy * ca - dx * sa
        uu = np.linspace(-r, r, int(2 * r) + 2)
        gobba = np.maximum(0, 1 - np.abs(uu / r) ** 2.3) ** 0.55
        orlo = alto * gobba + (smerli(uu, passo, sorte) * 0.42 + smerli(uu, passo * 0.4, sorte) * 0.13) * passo * np.minimum(1, gobba * 1.5)
        sopra = (v > -np.interp(u, uu, orlo, left=-1e3, right=-1e3)).astype(float)
        fondo = v < r * 0.95 * np.sqrt(np.maximum(0, 1 - (u / r) ** 2)) + 2
        # la luce dalla distanza vera dall'orlo, non da quanto si è sotto: le pieghe fra un archetto e l'altro non tirano righe
        k = min(r, alto) * 0.34 + 2
        stretta, ampia = larga(sopra, passo * 0.30 + 1), larga(sopra, k)
        luce = np.clip(2 - 2 * stretta, 0, 1) ** 1.1 * 0.55 + np.clip(2 - 2 * ampia, 0, 1) * 0.45
        gy, gx = np.gradient(ampia)
        j, i = y.astype(int), x.astype(int) % W
        dentro = (sopra > 0) & fondo & (j >= 0) & (j < H)
        j = np.clip(j, 0, H - 1)
        dentro &= R[j, i] <= chi          # chi può mancare non copre chi c'è sempre: nel cielo restava il suo buco
        j, i = j[dentro], i[dentro]
        R[j, i], L[j, i] = chi, (luce * chiaro)[dentro]
        GX[j, i], GY[j, i] = np.clip(0.75 * fianco - gx[dentro] * k * 1.5, -1, 1), np.clip(-gy[dentro] * k * 1.5, -1, 1)

    nuvole, c = [], 0.0
    while c < W - 40:
        g = sorte.random() ** 1.3
        nuvole.append((c, g, sorte.random()))
        c += 46 + 60 * sorte.random() + 80 * g
    for cx, g, chi in sorted(nuvole, key=lambda n: -n[1]):          # le grandi dietro, le basse davanti
        largo, su = 38 + 78 * g + 26 * sorte.random(), 18 + 112 * g ** 1.1
        chi = 0.20 + 0.80 * chi
        piega = (sorte.random() - 0.5) * 0.8          # il vento la butta da una parte
        # non una cupola sola: due o tre torri che crescono una accanto all'altra, la più alta dietro
        torri = [(0.0, 1.0, 1.0)]
        for _ in range(int(round(2.4 * g))):
            torri.append(((sorte.random() - 0.5) * 1.5, 0.42 + 0.40 * sorte.random(), 0.45 + 0.30 * sorte.random()))
        for tx, ta, tl in sorted(torri, key=lambda q: -q[1]):
            px, alta, mezza = cx + tx * largo, su * ta, largo * tl * (0.80 if len(torri) > 1 else 1.0)
            strati = 2 + int(round(2 * g * ta))
            for k in range(strati):          # da fuori, dietro, a dentro, davanti
                f = 1 - k * (0.66 / strati) * 1.12
                n = int(3 + 6 * g * f * ta + 2 * sorte.random())
                for q in sorte.permutation(n):
                    th = -1.40 + 2.8 * (q + 0.5) / n + (sorte.random() - 0.5) * 0.45
                    colmo = max(0.0, np.cos(th))
                    r = min(mezza, alta) * (0.24 + 0.26 * sorte.random() ** 1.3) * (0.8 + 0.4 * f) + 5
                    alto = r * (0.66 + 0.40 * sorte.random())
                    lobo(px + np.sin(th) * mezza * f * 0.78 + piega * alta * colmo * f * 0.5, suolo - colmo ** 0.75 * (alta - alto * 0.7) * f * (0.88 + 0.24 * sorte.random()) + 2, r, alto,
                        th * 0.75 + (sorte.random() - 0.5) * 0.5, (4 + 11 * g) * (0.45 + 1.1 * sorte.random() ** 1.5), chi, np.clip(np.sin(th) * 0.8 + tx * 0.3, -1, 1), 0.40 + 0.60 * colmo * f * ta)
        for _ in range(2 + int(3 * g)):          # la pancia: larga, bassa, piatta
            r = largo * (0.35 + 0.3 * sorte.random())
            lobo(cx + (sorte.random() - 0.5) * 1.7 * largo, suolo + 4, r, 5 + su * 0.09 * sorte.random() + 5 * g, (sorte.random() - 0.5) * 0.2, 5 + 9 * g, chi, (sorte.random() - 0.5) * 0.6, 0.45)
    # i banchi di foschia, lunghi e bassi coi capi tondi, che tagliano i piedi a tutto
    for _ in range(26):
        r = 60 + 110 * sorte.random()
        lobo(sorte.random() * W, suolo - 2 - 20 * sorte.random() ** 1.6, r, 3 + 4 * sorte.random(), 0, 24, 0.30 + 0.70 * sorte.random(), 0, 0.8)
    # l'orlo strappato: tutto il foglio spostato da tre rumori, uno largo che gonfia i fianchi e due fini
    y, x = np.mgrid[0:H, 0:W].astype(float)
    storto = lambda largo_, medio, fine: sum((rumore(x / W * n, y / H * (n // 8), n, n // 8, sorte) - 0.5) * q for n, q in ((64, largo_), (168, medio), (512, fine)))
    dx, dy = storto(11, 6, 3), storto(9, 5, 3)
    i, j = np.round(x + dx).astype(int) % W, np.clip(np.round(y + dy).astype(int), 0, H - 1)
    R, GX, GY, L = R[j, i], GX[j, i], GY[j, i], L[j, i]
    # orli trovati e orli persi
    M = (R > 0).astype(float)
    pieno = larga(M, 9) + 1e-3
    perso = rumore(x / W * 40, y / H * 5, 40, 5, sorte) * 0.6 + rumore(x / W * 112, y / H * 14, 112, 14, sorte) * 0.4
    perso = np.clip((perso - 0.38) / 0.28, 0, 1) * 0.85
    L, GX, GY = (a * (1 - perso) + larga(a * M, 9) / pieno * perso for a in (L, GX, GY))
    tratti = pennello(*pendenza(sfoca(L, 4)), sorte, 7)
    return np.stack([R, 0.5 + 0.5 * np.clip(GX, -1, 1), 0.5 + 0.5 * np.clip(GY, -1, 1), np.clip(L * 0.84 + tratti * 0.16, 0, 1)], -1)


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
