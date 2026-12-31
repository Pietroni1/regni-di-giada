"""Le pelli del Giardino della Luna Sommersa, dipinte una volta sola (le leggono `giardino.gdshaderinc` e i suoi shader). Si ripetono senza cuciture.

  giardino_foglie.png    1,6 m di siepe potata: foglie piccole e lucide una sopra l'altra, coi vuoti bui fra una e l'altra
  giardino_luna.png      2,4 m di pietra di luna: conche col bordo rialzato, grandi e piccole, e i mari
  giardino_lastre.png    4,8 m di selciato: lastre spezzate a mano, consumate, col muschio nelle fughe
  giardino_ciottoli.png  1,6 m di acciottolato: sassi di fiume posati di taglio, a onde, con le mezzelune di sassi chiari
  giardino_cobalto.png   la pittura blu dei vasi della Serra (fa eccezione: rosso = cobalto, verde = crepe d'oro)

In tutte le altre: R e G la pendenza (0,5 = piano, verso destra e verso l'alto dell'immagine), B il tono (quanto è chiaro, col buio delle fessure), A quello che distingue:
foglie = un numero a caso per foglia; luna = quanto è in fondo a una conca; lastre = muschio; ciottoli = sasso chiaro (1), scuro (0), terra (0,5).

  python3 tools/effetti/sale_giardino_pelli.py [foglie] [luna] [lastre] [ciottoli] [cobalto]"""
import os
import sys

import numpy as np
from PIL import Image

USCITA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "texture")
N = 1024


def liscio(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def sfoca(a, s):
    """Sfocatura gaussiana che gira attorno ai bordi (la pelle si ripete)."""
    f = np.fft.rfft2(a); y = np.fft.fftfreq(a.shape[0])[:, None]; x = np.fft.rfftfreq(a.shape[1])[None]
    return np.fft.irfft2(f * np.exp(-2 * (np.pi * s) ** 2 * (x * x + y * y)), a.shape)


def nube(seme, largo, n=N, ottave=4):
    """Rumore morbido che si ripete: `largo` in frazioni della pelle. Esce fra 0 e 1, col mezzo a 0,5."""
    caso = np.random.default_rng(seme); som = np.zeros((n, n)); peso = 0
    for k in range(ottave):
        g = sfoca(caso.standard_normal((n, n)), max(largo * n / 2 ** k * 0.5, 0.7)); som += g / g.std() * 0.5 ** k; peso += 0.25 ** k
    return np.clip(0.5 + som / np.sqrt(peso) * 0.18, 0, 1)


def scrivi(nome, h, tono, altro, metri, forza=1.0):
    passo = metri / N
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * passo); gy = -(np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * passo)
    _salva(nome, gx * forza, gy * forza, tono, altro)


def _salva(nome, gx, gy, tono, altro):
    k = 1.0 / np.maximum(1.0, np.hypot(gx, gy) / 1.4)
    im = np.stack([0.5 + gx * k / 2.8, 0.5 + gy * k / 2.8, tono, altro], 2)
    Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(USCITA, "giardino_%s.png" % nome), optimize=True)
    print(nome, os.path.getsize(os.path.join(USCITA, "giardino_%s.png" % nome)) // 1024, "KB")


# ------------------------------------------------------------------ le foglie della siepe
def foglie():
    metri = 1.6; ppm = N / metri; caso = np.random.default_rng(7)
    mucchi = nube(3, 0.16, ottave=3)                                 # la siepe non è piatta: ciuffi grandi una spanna, e fra l'uno e l'altro il buio
    alto = np.full((N, N), -1.0); gx = np.zeros((N, N)); gy = np.zeros((N, N)); tono = np.full((N, N), 0.10); chi = np.zeros((N, N))
    quante = 5600
    dove = caso.random((quante, 2)) * N; strato = np.sort(caso.random(quante)); gira = caso.random(quante) * 2 * np.pi; lunga = caso.uniform(0.050, 0.092, quante) * ppm; larga = caso.uniform(0.40, 0.56, quante)
    pende = caso.normal(0, 0.42, (quante, 2)); numero = caso.random(quante)
    for i in range(quante):
        x0, y0 = dove[i]; l = lunga[i] * (0.80 + 0.35 * strato[i]); r = int(l * 0.62) + 2; ix = np.arange(int(x0) - r, int(x0) + r + 1); iy = np.arange(int(y0) - r, int(y0) + r + 1); X, Y = np.meshgrid(ix - x0, -(iy - y0))
        c, s = np.cos(gira[i]), np.sin(gira[i]); u = (X * c + Y * s) / l * 2; v = (-X * s + Y * c) / l * 2          # u: dal gambo (-1) alla punta (1)
        t = np.clip((u + 1) / 2, 0, 1); mezza = larga[i] * np.sin(np.pi * np.clip(t, 0, 1) ** 0.85) ** 0.80 * (1.0 - 0.18 * t)
        orlo = mezza - np.abs(v); dentro = (orlo > 0) & (np.abs(u) < 1)
        if not dentro.any():
            continue
        jx, jy = np.meshgrid(ix % N, iy % N); m = mucchi[int(y0) % N, int(x0) % N]
        q = strato[i] * 0.55 + (m - 0.5) * 0.95 + 0.10 * (pende[i, 0] * X + pende[i, 1] * Y) / l * 2
        so = dentro & (q > alto[jy, jx]); a, b = jy[so], jx[so]; alto[a, b] = q[so]
        # la foglia è piegata lungo la nervatura, a barchetta, e la punta scende
        segno = np.sign(v[so]); piega = 0.42 * segno * np.clip(np.abs(v[so]) / 0.05, 0, 1); punta = 0.55 * (t[so] - 0.35)
        gx[a, b] = pende[i, 0] + piega * -s - punta * c; gy[a, b] = pende[i, 1] + piega * c - punta * s
        nervo = np.exp(-(v[so] / 0.030) ** 2) * (t[so] < 0.93); lato = np.exp(-((np.mod(t[so] * 7 - np.abs(v[so]) * 2.6, 1) - 0.5) / 0.10) ** 2) * 0.35
        tono[a, b] = 0.66 + 0.16 * nervo + 0.06 * lato - 0.16 * np.exp(-orlo[so] / 0.05) + 0.10 * (numero[i] - 0.5); chi[a, b] = numero[i]
    pieno = alto > -0.99; h = np.where(pieno, alto, -0.75)
    buio = 1.0
    for s, k in ((4, 1.1), (12, 1.0), (40, 0.8)):
        buio = buio * np.clip(1.0 - k * np.maximum(sfoca(h, s) - h, 0) * 2.1, 0.12, 1.0)
    tono = tono * buio * (0.55 + 0.45 * liscio(-0.45, 0.55, h))
    _salva("foglie", gx, gy, np.where(pieno, tono, 0.03), chi)


# ------------------------------------------------------------------ la pietra di luna
def luna():
    metri = 2.4; caso = np.random.default_rng(21); h = (nube(5, 0.30) - 0.5) * 0.10 + (nube(6, 0.05, ottave=5) - 0.5) * 0.010; conca = np.zeros((N, N)); chiaro = np.zeros((N, N))
    raggi = np.sort(np.clip(0.010 * (1 - caso.random(620)) ** -0.80, 0.010, 0.30))[::-1]                         # poche grandi, tante piccole
    for i, r in enumerate(raggi):
        x0, y0 = caso.random(2) * metri; R = int(r * 2.3 / metri * N) + 2; ix = np.arange(int(x0 / metri * N) - R, int(x0 / metri * N) + R + 1); iy = np.arange(int(y0 / metri * N) - R, int(y0 / metri * N) + R + 1)
        X, Y = np.meshgrid(ix / N * metri - x0, iy / N * metri - y0); a = np.arctan2(Y, X); d = np.hypot(X, Y) / (r * (1 + 0.045 * np.sin(a * 2 + i) + 0.030 * np.sin(a * 3 + i * 2.0) + 0.012 * np.sin(a * 8 + i * 3.0) * (r > 0.06)))
        fondo = -0.24 * liscio(1.06, 0.42, d); orlo = 0.075 * np.exp(-((d - 1.03) / 0.14) ** 2) + 0.022 * np.exp(-np.maximum(d - 1, 0) * 3.2) * (d > 1)
        cima = 0.09 * np.exp(-(d / 0.16) ** 2) if r > 0.09 else 0.0                                           # nelle grandi c'è il picco in mezzo
        jx, jy = np.meshgrid(ix % N, iy % N); vecchia = caso.uniform(0.45, 1.0); dentro = np.clip(1 - d, 0, 1)
        prima = h[jy, jx]; spiana = 0.75 * liscio(1.02, 0.72, d); media = prima.mean(); h[jy, jx] = prima * (1 - spiana) + media * spiana + (fondo + orlo + cima) * r * vecchia
        conca[jy, jx] = np.maximum(conca[jy, jx] * np.where(d < 1, 0.5, 1.0), liscio(0.0, 0.55, dentro) * min(1.0, r / 0.03) * vecchia)
        if caso.random() < 0.10:                                                                              # qualcuna è giovane: la raggiera chiara della polvere
            chiaro[jy, jx] += np.exp(-d * 1.4) * (0.5 + 0.5 * np.sin(a * 9 + 3 * np.sin(a * 4 + i))) * 0.35
    mari = liscio(0.42, 0.66, nube(9, 0.34)); grana = nube(11, 0.006, ottave=3)
    fessure = np.clip(1 - np.maximum(sfoca(h, 5) - h, 0) * 46, 0.35, 1) * np.clip(1 - np.maximum(sfoca(h, 16) - h, 0) * 16, 0.4, 1)
    tono = (0.76 - 0.20 * mari + 0.10 * (grana - 0.5) + 0.12 * np.clip(chiaro, 0, 1)) * (0.45 + 0.55 * fessure) + 0.10 * np.clip((h - sfoca(h, 6)) * 60, 0, 1)
    scrivi("luna", h, tono, conca, metri, 1.5)


# ------------------------------------------------------------------ celle: le lastre e i ciottoli
def celle(punti, largo, storce=None, n=N):
    """Per ogni punto della pelle: la cella, quanto è lontano dal confine e il vettore dal centro. `punti` in metri, `largo` il lato in metri. Ogni centro si presenta solo ai punti che ha attorno."""
    k = largo / n; g = (np.arange(n) + 0.5) * k; X, Y = np.meshgrid(g, largo - g)
    if storce is not None:
        X, Y = X + storce[..., 0], Y + storce[..., 1]
    X, Y = X.ravel(), Y.ravel(); QUANTI = 5
    D = np.full((QUANTI, n * n), 1e9); C = np.zeros((QUANTI, n * n), np.int32); VX = np.zeros((QUANTI, n * n)); VY = np.zeros((QUANTI, n * n))
    R = min(int(2.4 * largo / np.sqrt(len(punti)) / k) + 14, n // 2)
    for i, (x0, y0) in enumerate(punti):
        cx, cy = int(x0 / k), int((largo - y0) / k); ix = np.arange(cx - R, cx + R) % n; iy = np.arange(cy - R, cy + R) % n; q = (iy[:, None] * n + ix[None]).ravel()
        vx = (X[q] - x0 + largo * 1.5) % largo - largo / 2; vy = (Y[q] - y0 + largo * 1.5) % largo - largo / 2; d = np.hypot(vx, vy); c = np.full(len(q), i, np.int32)
        for j in range(QUANTI):                                                                             # si mette in fila al suo posto, e chi c'era scala di uno
            m = d < D[j][q]
            if not m.any():
                continue
            qm = q[m]
            for A, a in ((D, d), (C, c), (VX, vx), (VY, vy)):
                t = A[j][qm]; A[j][qm] = a[m]; a[m] = t
    bordo = np.full(n * n, 9.0)
    for j in range(1, QUANTI):                                                                               # distanza vera dal confine, non d2 - d1
        bx, by = VX[0] - VX[j], VY[0] - VY[j]; l = np.maximum(np.hypot(bx, by), 1e-9); bordo = np.where(D[j] < 1e8, np.minimum(bordo, -((VX[0] + VX[j]) * bx + (VY[0] + VY[j]) * by) / (2 * l)), bordo)
    return C[0].reshape(n, n), bordo.reshape(n, n), np.stack([VX[0], VY[0]], 1).reshape(n, n, 2)


def sparsi(quanti, largo, seme, giri=6):
    """Punti distanti fra loro (ognuno scappa dai vicini)."""
    caso = np.random.default_rng(seme); p = caso.random((quanti, 2)) * largo; passo = largo / np.sqrt(quanti)
    for _ in range(giri):
        spinta = np.zeros_like(p)
        for i in range(0, quanti, 250):
            v = (p[i:i + 250, None] - p[None] + largo * 1.5) % largo - largo / 2; d = np.linalg.norm(v, axis=2); d[d < 1e-9] = 9.0; spinta[i:i + 250] = (v / d[..., None] * np.maximum(passo * 0.98 - d, 0)[..., None]).sum(1)
        p = (p + spinta * 0.42) % largo
    return p


def lastre():
    metri = 4.8; caso = np.random.default_rng(33); quante = 34
    p = sparsi(quante, metri, 12, 9); storce = np.stack([nube(41, 0.05, ottave=3) - 0.5, nube(42, 0.05, ottave=3) - 0.5], 2) * 0.34 + np.stack([nube(43, 0.012, ottave=2) - 0.5, nube(44, 0.012, ottave=2) - 0.5], 2) * 0.07
    chi, bordo, v = celle(p, metri, storce); numero = caso.random(quante); numero2 = caso.random(quante); pende = caso.normal(0, 0.016, (quante, 2)); giu = caso.uniform(-0.010, 0.008, quante)
    # qualcuna si è spezzata in due o tre
    crepa = np.full((N, N), 9.0)
    for i in np.flatnonzero(numero2 > 0.62):
        a = caso.random() * np.pi; q = v[..., 0] * np.cos(a) + v[..., 1] * np.sin(a) + 0.10 * (nube(100 + i, 0.05, ottave=3) - 0.5) * 2 + caso.normal(0, 0.06); crepa = np.where(chi == i, np.minimum(crepa, np.abs(q)), crepa)
    fuga = 0.020 + 0.022 * nube(51, 0.06, ottave=2); dentro = liscio(0, 0.050, bordo - fuga); apre = liscio(0.013, 0.003, crepa)
    onde = (nube(52, 0.07) - 0.5) * 0.030 + (nube(53, 0.018, ottave=3) - 0.5) * 0.010; colpi = nube(54, 0.010, ottave=2)
    h = np.where(dentro > 0, dentro * 0.030, 0) + dentro * (giu[chi] + (pende[chi] * v).sum(2) + onde) - apre * 0.010 * dentro
    scheggia = liscio(0.62, 0.74, nube(55, 0.022, ottave=3)) * liscio(0.13, 0.04, bordo - fuga); h -= scheggia * 0.010
    fuori = np.clip(1 - bordo / 0.10, 0, 1); muschio = np.maximum(1 - dentro, liscio(0.50, 0.70, nube(56, 0.045, ottave=4) * 0.75 + 0.55 * fuori ** 2)); muschio = np.maximum(muschio, apre * 0.7)
    h += muschio * (0.010 + 0.016 * nube(57, 0.010, ottave=2)) * liscio(-0.02, 0.06, bordo)
    buio = np.clip(1 - np.maximum(sfoca(h, 5) - h, 0) * 30, 0.35, 1) * np.clip(1 - np.maximum(sfoca(h, 14) - h, 0) * 16, 0.4, 1)
    tono = (0.62 + 0.24 * (numero[chi] - 0.5) + 0.16 * (nube(58, 0.10) - 0.5) + 0.10 * (colpi - 0.5) + 0.07 * (nube(59, 0.004, ottave=2) - 0.5)) * buio + 0.10 * liscio(0.03, 0.0, np.abs(bordo - fuga - 0.028)) * dentro * (1 - scheggia)
    scrivi("lastre", h, tono, muschio, metri, 1.25)


def ciottoli():
    metri = 1.6; caso = np.random.default_rng(61); quanti = 1500
    p = sparsi(quanti, metri, 13, 8); storce = np.stack([nube(71, 0.02, ottave=2) - 0.5, nube(72, 0.02, ottave=2) - 0.5], 2) * 0.030
    chi, bordo, v = celle(p, metri, storce); numero = caso.random(quanti)
    # il disegno: le fasi della luna, di sassi chiari, due per due (falce, mezza, gobba, piena); fra l'una e l'altra tre sassi soli
    def fase(c, r, quanta, gira):
        d = (p - np.array(c) + metri / 2) % metri - metri / 2; x = d @ np.array([np.cos(gira), np.sin(gira)]); y = d @ np.array([-np.sin(gira), np.cos(gira)])
        return (np.hypot(x, y) < r) & (x < np.sqrt(np.maximum(r * r - y * y, 0)) * quanta)
    chiaro = fase((0.40, 1.20), 0.235, -0.42, 0.5) | fase((1.20, 1.20), 0.235, 0.0, 0.5) | fase((0.40, 0.40), 0.235, 0.5, 0.5) | fase((1.20, 0.40), 0.235, 1.0, 0.5)
    for c in ((0.0, 0.0), (0.8, 0.8), (0.8, 0.0), (0.0, 0.8)):
        chiaro |= np.linalg.norm((p - np.array(c) + metri / 2) % metri - metri / 2, axis=1) < 0.036
    raggio = (0.0245 + 0.0035 * numero)[chi]; ang = caso.random(quanti)[chi] * np.pi; vx = v[..., 0] * np.cos(ang) + v[..., 1] * np.sin(ang); vy = -v[..., 0] * np.sin(ang) + v[..., 1] * np.cos(ang)
    tondo = 1 - (np.abs(vx) / (raggio * 1.12)) ** 2.4 - (np.abs(vy) / (raggio * 0.90)) ** 2.4; stretto = 1 - (np.maximum(0.012 - bordo, 0) / 0.0105) ** 2
    q = np.minimum(tondo, stretto); su = np.sqrt(np.clip(q, 0, 1)); fuori = q < 0.02
    h = su * 0.013 + (caso.uniform(-0.002, 0.002, quanti))[chi]; h = np.where(fuori, 0.001, h)
    buio = np.clip(1 - np.maximum(sfoca(h, 3) - h, 0) * 90, 0.25, 1)
    tono = np.where(chiaro[chi], 0.86, 0.34) * (0.86 + 0.28 * (numero[chi] - 0.5)) * (0.92 + 0.16 * (nube(73, 0.004, ottave=2) - 0.5) * 2) * buio
    scrivi("ciottoli", h, np.where(fuori, 0.16, tono), np.where(fuori, 0.5, np.where(chiaro[chi], 1.0, 0.0)), metri, 1.0)


# ------------------------------------------------------------------ il cobalto dei vasi della Serra
def cobalto():
    """La pittura blu della porcellana, come la fa il Custode della Serra: contorni scuri e dentro l'acquerello. Dal basso: petali in piedi, il tralcio con le peonie, le onde, le foglie del collo.
    Rosso = quanto cobalto; verde = le crepe saldate con l'oro. In orizzontale si ripete; in verticale va dal piede (sotto) all'orlo (sopra)."""
    from PIL import ImageDraw
    K = 2; W = N * K; caso = np.random.default_rng(23); im = Image.new("L", (W, W), 0); d = ImageDraw.Draw(im); oro = Image.new("L", (W, W), 0); do = ImageDraw.Draw(oro)
    def su(p):                                                                                                                     # (u, v) con v dal basso → punti dell'immagine
        p = np.atleast_2d(p); return np.stack([p[:, 0] * W, (1 - p[:, 1]) * W], 1)
    def tratto(p, r, tono=255, dove=None):                                                                                          # una pennellata: larghezza che cambia lungo il tratto
        q = su(p); t = np.linspace(0, 1, len(q)); n = max(2, int(np.abs(np.diff(q, axis=0)).sum() / 3)); tt = np.linspace(0, 1, n); x, y = np.interp(tt, t, q[:, 0]), np.interp(tt, t, q[:, 1]); rr = np.interp(tt, np.linspace(0, 1, len(np.atleast_1d(r))), np.atleast_1d(r)) * W
        for a, b, c in zip(x, y, rr):
            for g in (-W, 0, W):
                if -40 < a + g < W + 40:
                    (dove or d).ellipse((a + g - c, b - c, a + g + c, b + c), fill=int(tono))
    def campo(p, tono):
        q = su(p)
        for g in (-W, 0, W):
            d.polygon([(a + g, b) for a, b in q], fill=int(tono))
    def curva_(p, n=24):
        p = np.asarray(p, float); t = np.linspace(0, 1, len(p)); tt = np.linspace(0, 1, n); q = np.stack([np.interp(tt, t, p[:, i]) for i in (0, 1)], 1)
        for _ in range(3):
            q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
        return q
    def foglia(a, verso, l, w, tono=110):
        v = np.array([np.cos(verso), np.sin(verso)]); t = np.array([-v[1], v[0]]); s = np.linspace(0, 1, 14); larga = w * np.sin(np.pi * s ** 0.8) ** 0.9; asse = np.array(a) + v * (s * l)[:, None] + t * (0.18 * l * np.sin(s * 2.4))[:, None]
        A, B = asse + t * larga[:, None], asse - t * larga[:, None]; campo(np.concatenate([A, B[::-1]]), tono); tratto(A, (0.0010, 0.0024, 0.0008)); tratto(B, (0.0010, 0.0018, 0.0008)); tratto(asse[:-2], (0.0014, 0.0006), 200)
    def ricciolo(a, verso, r, giri=1.35, mano=1, tono=235):
        t = np.linspace(0, 1, 40); g = verso + mano * t * giri * 2 * np.pi; ragg = r * (1 - 0.82 * t); c = np.array(a) + r * np.array([np.cos(verso + np.pi), np.sin(verso + np.pi)]) * -1.0
        tratto(np.stack([c[0] - ragg * np.cos(g), c[1] - ragg * np.sin(g)], 1), (0.0022, 0.0016, 0.0030), tono)
    def peonia(c, r, gira):
        for giro_, (k, q, tono) in enumerate(((9, 1.0, 95), (7, 0.70, 135), (5, 0.42, 175))):
            for i in range(k):
                g = gira + giro_ * 0.5 + i * 2 * np.pi / k; e = np.array([np.cos(g), np.sin(g)]); t = np.array([-e[1], e[0]]); s = np.linspace(-1, 1, 15); orlo = q * r * (1 - 0.30 * s ** 2 + 0.06 * np.cos(s * 9)); p = np.array(c) + e * orlo[:, None] + t * (s * q * r * np.pi / k * 1.12)[:, None]
                campo(np.concatenate([p, [np.array(c) + e * 0.1 * r]]), tono); tratto(p, (0.0008, 0.0026, 0.0008)); tratto([np.array(c) + e * q * r * 0.45, np.array(c) + e * q * r * 0.82], (0.0014, 0.0005), 215)
        for i in range(9):
            g = i * 2.4; tratto([np.array(c) + 0.10 * r * np.sqrt(i / 9) * np.array([np.cos(g), np.sin(g)])] * 2, 0.0030, 255)
    for v, r in ((0.014, 0.0065), (0.034, 0.0022), (0.196, 0.0022), (0.212, 0.0040), (0.742, 0.0040), (0.758, 0.0022), (0.886, 0.0022), (0.900, 0.0040)):                              # i filetti
        x = np.linspace(0, 1, 60); tratto(np.stack([x, v + 0.0012 * np.sin(x * 2 * np.pi * 3)], 1), r)
    for i in range(10):                                                                                                            # i petali in piedi
        c = (i + 0.5) / 10; s = np.linspace(0, np.pi, 22); p = np.stack([c + 0.043 * np.cos(s) * (1 - 0.25 * np.sin(s) ** 4), 0.050 + 0.130 * np.sin(s) ** 0.75], 1); campo(p, 70); tratto(p, (0.0030, 0.0022, 0.0030)); q = p * (0.62, 0.62) + (c * 0.38, 0.050 * 0.38); campo(q, 165); tratto([(c, 0.075), (c, 0.105)], (0.0045, 0.0018), 20)
    x = np.linspace(0, 1, 80); stelo = lambda u: 0.475 + 0.135 * np.sin(u * 2 * np.pi * 2)                                              # il tralcio, con due peonie per parte
    tratto(np.stack([x, stelo(x)], 1), (0.0036, 0.0030, 0.0036), 240)
    for i, (u, r, sopra) in enumerate(((0.125, 0.092, -1), (0.375, 0.100, 1), (0.625, 0.088, -1), (0.875, 0.098, 1))):
        c = np.array((u, stelo(u) + sopra * 0.135 + (0.0 if sopra > 0 else 0.0))); tratto(curva_([(u - 0.05, stelo(u - 0.05)), (u + 0.02, stelo(u) + sopra * 0.05), c]), (0.0030, 0.0022), 240); peonia(c, r, i * 1.3)
        for k, (du, g, l) in enumerate(((-0.10, 1.9, 0.080), (0.085, 1.0, 0.090), (0.12, 2.3, 0.066), (-0.07, 0.5, 0.075))):
            foglia((u + du, stelo(u + du)), sopra * -g * (1 if k % 2 else 0.8) + (np.pi if k == 0 else 0), l, 0.017 + 0.004 * (k % 2), 100 + 18 * k)
        ricciolo((u + 0.095, stelo(u + 0.095) + sopra * 0.018), sopra * 1.4, 0.026, 1.3, sopra); ricciolo((u - 0.115, stelo(u - 0.115) - sopra * 0.015), -sopra * 1.7, 0.021, 1.2, -sopra)
    for i in range(12):                                                                                                            # le onde
        c = (i + 0.5) / 12; ricciolo((c - 0.004, 0.800 + 0.006 * (i % 2)), 2.6, 0.030, 1.25, -1); tratto(curva_([(c - 0.050, 0.782), (c - 0.012, 0.846), (c + 0.034, 0.858), (c + 0.048, 0.800)]), (0.0010, 0.0036, 0.0012)); tratto([(c - 0.02, 0.870), (c + 0.02, 0.872)], (0.0012, 0.0022, 0.0012), 170)
    for i in range(16):                                                                                                            # le foglie del collo
        c = (i + 0.5) / 16; foglia((c, 0.908), np.pi / 2 - 0.16, 0.075, 0.017, 150)
    for i in range(3):                                                                                                             # le crepe saldate con l'oro
        p = [np.array([caso.random(), caso.uniform(0.05, 0.5)])]; g = caso.uniform(0.6, 2.4)
        for _ in range(9):
            g += caso.normal(0, 0.45); p.append(p[-1] + 0.075 * np.array([np.cos(g), np.sin(g)]))
        tratto(p, (0.0024, 0.0044, 0.0030, 0.0040, 0.0012), 255, do)
        for j in (3, 6):
            q = [p[j]]; h = g + caso.choice([-1.2, 1.2])
            for _ in range(4):
                h += caso.normal(0, 0.4); q.append(q[-1] + 0.05 * np.array([np.cos(h), np.sin(h)]))
            tratto(q, (0.0032, 0.0010), 255, do)
    A = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255; G = np.asarray(oro.resize((N, N), Image.LANCZOS), float) / 255
    A = np.clip(A * (0.86 + 0.28 * (nube(81, 0.03, ottave=3) - 0.2)) + 0.05 * sfoca(A, 5), 0, 1)                                         # il cobalto non è mai steso uguale, e sbava un poco nello smalto
    Image.fromarray((np.clip(np.stack([A, G, 0.5 + 0.5 * (nube(82, 0.12) - 0.5)], 2), 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(USCITA, "giardino_cobalto.png"), optimize=True); print("cobalto", os.path.getsize(os.path.join(USCITA, "giardino_cobalto.png")) // 1024, "KB")


if __name__ == "__main__":
    for nome in sys.argv[1:] or ("foglie", "luna", "lastre", "ciottoli", "cobalto"):
        globals()[nome]()
