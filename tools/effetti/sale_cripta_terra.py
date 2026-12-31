"""Quello che sta inciso o colato nel pavimento della Cripta, cotto in due immagini (le legge `prova_pavimento.gdshader`):

  sale_cripta_tombe.png  quattro lastre di tomba, due per due: chi ci dorme sotto, a bassorilievo, consumato da mille anni di passi. Le figure sono quelle delle nicchie (`dormienti.py`), viste da
                         davanti (o dall'alto, se sono sdraiate) e schiacciate a quattro centimetri.
  sale_cripta_cera.png   il lago di cera dell'ultima sala: tre colate con l'orlo gonfio, i mozziconi e gli stoppini che ci sono rimasti dentro.

In tutte e due: R e G la pendenza (0,5 = piano), B il tono (sotto 0,5 incavo, sopra scoperto), A quello che non è pietra (l'ottone delle lanterne) o non è cera (lo stoppino; 0,5 niente).

  python3 tools/effetti/sale_cripta_terra.py [tombe] [cera] [--foto CARTELLA]"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import dormienti as D
from sale_attrezzi import CERA, LUCE, METALLO, PIETRA, VESTE, V, Forma, giro, liscio, rumore

USCITA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "godot", "texture")
LASTRA, LATO = 2.4, 512                    # metri e punti di una lastra


def sfoca(a, s):
    """Sfocatura gaussiana, a orli ripetuti."""
    if s <= 0:
        return a
    r = int(np.ceil(s * 3)); k = np.exp(-0.5 * (np.arange(-r, r + 1) / s) ** 2); k /= k.sum()
    for asse in (0, 1):
        b = np.pad(a, [(r, r) if i == asse else (0, 0) for i in range(2)], mode="edge"); a = np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), asse, b)
    return a


def altezze(fa, base, centro, alto, basso, n=LATO, lato=LASTRA, passi=80):
    """Che cosa si vede guardando la forma lungo `base` (colonne: destra, su, verso chi guarda): l'altezza sul piano e la materia."""
    g = ((np.arange(n) + 0.5) / n - 0.5) * lato; U, W = np.meshgrid(g, -g); P = V(*centro) + U.reshape(-1, 1) * base[:, 0] + W.reshape(-1, 1) * base[:, 1]
    h = np.full(n * n, float(alto)); m = np.zeros(n * n, np.int8); vivi = np.arange(n * n)
    for _ in range(passi):
        f = Forma(P[vivi] + h[vivi][:, None] * base[:, 2]); fa(f); toccati = f.d < 0.0016; m[vivi[toccati]] = f.m[toccati]; h[vivi] -= np.where(toccati, 0.0, np.maximum(f.d * 0.82, 0.0016)); vivi = vivi[~toccati & (h[vivi] > basso)]
        if not len(vivi):
            break
    fuori = h <= basso; m[fuori] = PIETRA; return np.maximum(h, basso).reshape(n, n) - basso, m.reshape(n, n), fuori.reshape(n, n)


def impacca(h, tono, altro, passo):
    """Da un'altezza (metri) alla pendenza, al tono e al resto, in otto bit. La pendenza è verso la destra e verso l'alto dell'immagine."""
    gx = np.gradient(h, passo, axis=1); gy = -np.gradient(h, passo, axis=0); k = 1.0 / np.maximum(1.0, np.hypot(gx, gy) / 1.4)
    return np.stack([np.clip(0.5 + gx * k / 2.8, 0, 1), np.clip(0.5 + gy * k / 2.8, 0, 1), np.clip(tono, 0, 1), np.clip(altro, 0, 1)], 2)


# ------------------------------------------------------------------ le tombe
def _scene():
    from sale_cripta import Scena
    davanti = np.eye(3)
    uno = Scena(None); uno.dorme((0, -1.03, 0), 1.13, "quieta", 11, china=6, piega=7, gira=0, largo=1.22, fondo=0.9)
    due = Scena(None); due.dorme((-0.345, -1.00, 0), 1.09, "forte", 23, china=8, piega=-15, pende=-2.5, largo=0.94, fondo=0.9); due.dorme((0.345, -1.02, 0.02), 1.02, "quieta", 37, china=10, piega=17, pende=2.5, largo=0.96, fondo=0.9, lume="tonda")
    madre = Scena(None); madre.dorme((-0.33, -1.03, 0), 1.11, "quieta", 5, china=9, piega=17, pende=-1.5, largo=1.00, fondo=0.9); madre.dorme((0.44, -1.02, 0.03), 0.70, "bimbo", 9, china=6, piega=-15, largo=1.08, fondo=0.9, lume="tonda")
    vecchio = Scena(None); vecchio.dorme((0.0, -1.02, 0), 1.10, "vecchio", 52, china=5, piega=-9, gira=0, largo=1.14, fondo=0.9, lume="tonda")
    def letto(s, teste, ceri=()):                                                         # il cuscino con le nappe sotto la testa (sennò paiono in piedi), e i ceri ai lati
        for x, y, l in teste:
            s.piu(lambda p: ((np.abs((p[:, 0] - x) / l) ** 3.4 + np.abs((p[:, 1] - y) / 0.215) ** 3.4) ** (1 / 3.4) - 1 + np.maximum(p[:, 2] + 0.03, 0) * 13.0) * 0.07, (x, y, 0), l * 1.45, 0, VESTE)
            for a in (-1, 1):
                for b in (-1, 1):
                    s.ell((x + a * (l + 0.028), y + b * 0.205, -0.02), (0.034, 0.034, 0.05), 0.01, METALLO)
        for x, y0, y1 in ceri:
            s.cat([(x, y0, -0.03), (x, y1, -0.03)], [0.062, 0.054], 0, CERA, onda=lambda p: 0.007 * np.cos(p[:, 1] * 31 + p[:, 0] * 60)); s.ell((x, y0, -0.03), (0.13, 0.045, 0.06), 0.03, CERA); s.cat([(x, y1 + 0.05, -0.03), (x + 0.006, y1 + 0.13, -0.03), (x, y1 + 0.21, -0.03)], [0.030, 0.034, 0.006], 0.01, LUCE)
    return ((lambda s: (uno.tutto(s), letto(s, [(0.0, 0.78, 0.36)], [(-0.80, -0.92, -0.20), (0.80, -0.92, 0.05)])), davanti, (0, 0, 0)), (lambda s: (due.tutto(s), letto(s, [(-0.30, 0.80, 0.32), (0.36, 0.72, 0.30)])), davanti, (0, 0, 0)),
            (lambda s: (madre.tutto(s), letto(s, [(-0.29, 0.77, 0.34), (0.45, 0.13, 0.25)], [(0.88, -0.92, -0.35), (0.70, 0.52, 0.66)])), davanti, (0, 0, 0)), (lambda s: (vecchio.tutto(s), letto(s, [(0.0, 0.76, 0.38)], [(-0.82, -0.92, 0.12), (0.76, -0.92, -0.42), (0.92, -0.92, -0.62)])), davanti, (0, 0, 0)))


def _cornice(n=LATO):
    """L'orlo della lastra: un listello, un solco, e nel listello una fila di palpebre chiuse. Rende l'altezza e quanto si è dentro il campo."""
    g = ((np.arange(n) + 0.5) / n - 0.5) * LASTRA; x, y = np.meshgrid(g, -g); d = LASTRA / 2 - np.maximum(np.abs(x), np.abs(y)); lungo = np.where(np.abs(x) > np.abs(y), y, x)
    r = (np.mod(lungo / 0.16, 1.0) - 0.5) * 0.16; arco = np.abs(d - 0.105 + 7.5 * r * r - 0.012); segno = liscio(0.012, 0.004, arco) * (np.abs(r) < 0.056); ciglia = np.zeros_like(d)
    for k in (-0.036, 0.0, 0.036):
        ciglia = np.maximum(ciglia, liscio(0.0085, 0.003, np.abs(r - k * (1 + (0.105 - d) * 3))) * (np.abs(d - 0.082 + 5 * k * k) < 0.014))
    campo = liscio(0.155, 0.185, d); return 0.030 * (1 - campo) - 0.012 * liscio(0.016, 0.006, np.abs(d - 0.170)) - 0.010 * np.maximum(segno, ciglia), campo


def tombe():
    tessere = []; g = np.random.RandomState(4)
    for k, (fa, base, centro) in enumerate(_scene()):
        h, m, fuori = altezze(fa, base, centro, 0.85, -0.06); print("   tomba %d: alta %.2f, coperta %d%%" % (k, h.max(), 100 * (1 - fuori.mean())), flush=True)
        h = sfoca(h, 0.8); largo = sfoca(h, 11.0); fine = h - sfoca(h, 3.2); medio = sfoca(h, 3.2) - largo
        r = 0.030 * (1 - np.exp(-h / 0.12)) + 0.085 * medio + 0.36 * fine                                                                           # le masse schiacciate, i particolari quasi interi
        orlo, campo = _cornice(); r = r * campo + orlo
        p = np.stack(np.meshgrid(np.arange(LATO), np.arange(LATO)), 2).reshape(-1, 2) * LASTRA / LATO; q = np.concatenate([p, np.full((len(p), 1), 3.7 * k)], 1); chiazze = rumore(q * 1.9, 1.0, 60 + k).reshape(LATO, LATO); grana = rumore(q * 11.0, 1.0, 70 + k).reshape(LATO, LATO)
        tetto = 0.036 - 0.013 * liscio(0.35, 0.75, chiazze); r = -np.logaddexp(-r / 0.0035, -tetto / 0.0035) * 0.0035                               # i passi hanno limato quello che sporgeva
        r = sfoca(r, 0.7) + 0.0016 * (grana - 0.5) - 0.0035 * liscio(0.66, 0.80, rumore(q * 6.0, 1.0, 80 + k).reshape(LATO, LATO))
        cavo = r - sfoca(r, 5.0); fondo = r - sfoca(r, 16.0); chi = sfoca((~fuori).astype(float), 1.5) * campo; tono = 0.47 + 24.0 * cavo + 4.0 * fondo + 0.10 * (chiazze - 0.5) + 0.13 * chi - 0.09 * (campo - chi)      # il campo è scuro di polvere, le figure le ha lucidate chi passa
        ottone = sfoca(((m == METALLO) | (m == LUCE)).astype(float), 0.7) * campo * liscio(0.86, 0.60, chiazze); tessere.append(impacca(r, tono, ottone, LASTRA / LATO))
    a = np.concatenate([np.concatenate(tessere[:2], 1), np.concatenate(tessere[2:], 1)], 0); salva("sale_cripta_tombe.png", a); return a


# ------------------------------------------------------------------ il lago di cera
LAGO, PUNTI = 30.0, 1024                   # metri e punti


def distanza(m, fino=40):
    """Quanti punti da ogni punto di `m` al più vicino che non c'è (esatta fino a `fino`)."""
    n = m.shape[1]; c = np.arange(n)[None] * np.ones((m.shape[0], 1)); sin = c - np.maximum.accumulate(np.where(m, -1e6, c), 1); des = np.minimum.accumulate(np.where(m, 1e6, c)[:, ::-1], 1)[:, ::-1] - c; q = np.minimum(np.minimum(sin, des), 2.0 * fino) ** 2
    e = q.copy(); b = np.pad(q, ((fino, fino), (0, 0)), constant_values=4.0 * fino * fino)
    for k in range(-fino, fino + 1):
        e = np.minimum(e, b[fino + k:fino + k + m.shape[0]] + k * k)
    return np.minimum(np.sqrt(e), fino)


def _lontano(f, fino, per=3):
    """Da un campo che cambia segno sull'orlo alla distanza vera, in punti: contata su una griglia `per` volte più fitta (sennò le gocce escono quadrate). Positiva dentro."""
    n = f.shape[0]; g = np.asarray(Image.fromarray(f.astype(np.float32), "F").resize((n * per, n * per), Image.BICUBIC)); m = g < 0; k = int(fino * per); d = np.where(m, distanza(m, k) - 0.5, 0.5 - distanza(~m, k)); return d.reshape(n, per, n, per).mean((1, 3)) / per


def cera():
    """Tre mani, una sull'altra, ognuna col suo orlo tondo e gonfio; in B quanto è sottile (dove è sottile la luce la passa), in A dov'è."""
    n, passo = PUNTI, LAGO / PUNTI; g = ((np.arange(n) + 0.5) / n - 0.5) * LAGO; x, y = np.meshgrid(g, -g); q = np.stack([x.ravel(), y.ravel(), 0 * x.ravel()], 1); onda = lambda f, s: rumore(q * f, 1.0, s).reshape(n, n) - 0.5
    h = np.zeros((n, n)); sottile = np.zeros((n, n)); ombra = np.zeros((n, n)); copre = np.zeros((n, n))
    for (cx, cy), raggio, storta, lobi, corse, seme, alta in (((0.0, 0.0), 10.4, 5.6, 26, 3, 21, 0.085), ((0.9, -0.7), 5.9, 3.8, 17, 2, 34, 0.075), ((-0.6, 0.5), 2.5, 1.5, 9, 0, 47, 0.060)):
        r = np.random.RandomState(seme); base = lambda x, y: np.hypot(x - cx, y - cy) + storta * (rumore(np.stack([np.ravel(x), np.ravel(y), 0 * np.ravel(x)], 1) * (1.9 / raggio + 0.05), 1.0, seme).reshape(np.shape(x)) - 0.5) - raggio; f = base(x, y) + 0.35; gira = r.uniform(0, 6.28)
        for i in range(lobi):                                                             # l'orlo viene avanti a lobi, grandi e piccoli
            a = gira + (i + r.uniform(-0.42, 0.42)) * 2 * np.pi / lobi; s = np.linspace(raggio * 0.4, raggio * 1.6, 60); k = s[np.argmin(np.abs(base(cx + s * np.cos(a), cy + s * np.sin(a))))]; w = raggio ** 0.72 * (0.10 + 0.30 * r.uniform(0, 1) ** 1.8); f = np.minimum(f, np.hypot(x - cx - (k - w * 0.55) * np.cos(a), y - cy - (k - w * 0.55) * np.sin(a)) - w)
        for i in range(corse):                                                            # le colate lunghe: strette, un po' storte, con la goccia in punta
            a = gira + 1.0 + (i + r.uniform(-0.48, 0.48)) * 2 * np.pi / corse; fino = raggio * r.uniform(1.08, 1.24); w = r.uniform(0.42, 0.66) * (raggio / 10.6) ** 0.4; piega = r.uniform(-0.34, 0.34)
            for u in np.linspace(0.55, 1.0, 40):
                v = (u - 0.55) / 0.45; b = a + piega * v + 0.05 * np.sin(u * 14 + i); f = np.minimum(f, np.hypot(x - cx - fino * u * np.cos(b), y - cy - fino * u * np.sin(b)) - w * (1.7 - 0.85 * v + 0.62 * liscio(0.86, 1.0, v)))
        for i in range(corse * 4):                                                        # qualche goccia caduta per conto suo, appena fuori
            a = r.uniform(0, 6.28); k = raggio * r.uniform(1.04, 1.20); f = np.minimum(f, np.hypot(x - cx - k * np.cos(a), (y - cy - k * np.sin(a)) * r.uniform(0.8, 1.25)) - r.uniform(0.27, 0.52))
        d = _lontano(sfoca(np.clip(f, -1.0, 1.0), 2.6), 17) * passo; dentro = np.clip(d, 0, None)
        orlo = np.sqrt(np.clip(1 - (1 - np.clip(dentro / 0.20, 0, 1)) ** 2, 0, 1)); gonfia = 1.0 + 0.34 * np.exp(-((dentro - 0.24) / 0.20) ** 2)            # tondo come una goccia, più alto appena dentro
        su = liscio(-0.6 * passo, 0.6 * passo, d); h = h * (1 - 0.35 * liscio(0.0, 0.5, dentro)) + alta * orlo * gonfia; copre = np.maximum(copre, su)
        sottile = np.maximum(sottile * (1 - su), su * np.exp(-dentro / 0.30)); ombra = np.maximum(ombra * (1 - su), (1 - su) * np.exp(-np.clip(-d, 0, None) / 0.13))
    h = sfoca(h, 0.6) + copre * (0.020 * onda(0.55, 6) + 0.006 * onda(1.9, 7)); tono = 0.50 + 0.36 * sottile - 0.34 * ombra + 0.05 * onda(0.9, 8) * copre
    a = impacca(h, tono, copre, passo); salva("sale_cripta_cera.png", a); return a


def salva(nome, a):
    f = os.path.join(USCITA, nome); Image.fromarray((a * 255 + 0.5).astype(np.uint8), "RGBA").save(f + ".nuovo", "PNG", optimize=True); os.replace(f + ".nuovo", f); print("scritto %s, %d KB" % (nome, os.path.getsize(f) // 1024))


def illumina(a, pietra=(0.36, 0.36, 0.40), altro=(0.80, 0.55, 0.20), da=(-0.75, 0.55), su=0.45):
    """Come si vedrebbe, con una luce radente."""
    gx, gy = (a[..., 0] - 0.5) * 2.8, (a[..., 1] - 0.5) * 2.8; l = V(da[0], da[1], su); l = l / np.linalg.norm(l); n = np.stack([-gx, -gy, np.ones_like(gx)], 2); n /= np.linalg.norm(n, axis=2)[..., None]
    c = np.array(pietra) * (0.35 + 1.3 * a[..., 2:3]); c = c + (np.array(altro) - c) * a[..., 3:4] * 0.8; return np.clip((c * (0.10 + 1.6 * np.maximum(n @ l, 0))[..., None]) ** (1 / 1.8), 0, 1)


if __name__ == "__main__":
    voci = [v for v in sys.argv[1:] if not v.startswith("--")]; foto = sys.argv[sys.argv.index("--foto") + 1] if "--foto" in sys.argv else None; voci = [v for v in voci if v != foto] or ["tombe", "cera"]
    for v in voci:
        a = globals()[v]()
        if foto:
            Image.fromarray((illumina(a, **(dict(altro=(0.80, 0.74, 0.62)) if v == "cera" else {})) * 255).astype(np.uint8)).save(os.path.join(foto, "_terra_" + v + ".png"))
