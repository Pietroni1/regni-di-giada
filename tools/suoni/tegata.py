"""I suoni dell'ultimo scontro (note/finale.md): la carta che si strappa, i sigilli di pietra, la pagina che si volta, la lama lunga venti metri, i colpi del coro, il foglio che prende fuoco, la domanda.

    python3 tools/suoni/tegata.py [nome …]          scrive godot/suoni/tegata_*.ogg (serve ffmpeg; poi tools/banco/importa.sh)

Gli attrezzi sono quelli di esattori.py. Nessuno li ha ancora ascoltati: sono controllati coi numeri (picco, durata, dove cade il colpo)."""
import os
import subprocess
import sys
import tempfile
import wave
import numpy as np

import esattori as E
from esattori import SR, banda, campana, eco, metti, tamburo, tempo, GRANDE

FUORI = E.FUORI
dado = np.random.default_rng(314)


def fibre(d, quante, da, a, sveltezza=1.0):
    """La carta che cede: migliaia di fibre che si spezzano, sempre più fitte dove `densita` sale. Uno schiocco per fibra, acuto e brevissimo."""
    n = int(d * SR); x = np.zeros(n); quando = np.sort(dado.beta(1.6, 1.3, quante)) * d
    for q in quando:
        l = int(dado.uniform(0.0006, 0.0040) * SR); i = int(q * SR)
        if i + l >= n:
            continue
        x[i:i + l] += dado.normal(size=l) * np.exp(-np.linspace(0, 5, l)) * dado.uniform(0.2, 1.0) ** 2
    return banda(x, da, a, 0.6)


def strappo():
    """Uno strappo lungo, da un capo all'altro del foglio: parte piano, corre, e alla fine si stacca di colpo."""
    d = 1.7; t = tempo(d); x = fibre(d, 2600, 900, 9500) * np.interp(t, [0, 0.25, 1.25, 1.42, 1.7], [0.25, 0.7, 1.5, 0.9, 0]); x += banda(dado.normal(size=len(t)), 500, 3800) * np.interp(t, [0, 0.3, 1.3, 1.42, 1.6], [0, 0.05, 0.22, 0.30, 0]); metti(x, tamburo(74, 0.5, 0.6), 1.30, 1.3); return eco(x, 1.4, 0.22, 5200)


def timbro():
    """Il sigillo: un blocco di pietra di duecento tonnellate che cade piatto sulla carta. Il colpo, il fondo che trema, la ghiaia."""
    d = 1.9; t = tempo(d); x = 1.5 * np.sin(2 * np.pi * (30 * t + 4.2 * (1 - np.exp(-t * 22)))) * np.exp(-t * 4.4); x += 1.1 * banda(dado.normal(size=len(t)), 60, 900) * np.exp(-t * 26); x += 0.7 * banda(dado.normal(size=len(t)), 900, 5200) * np.exp(-t * 70)
    for _ in range(26):
        a = dado.uniform(0.05, 0.9); l = tempo(dado.uniform(0.02, 0.07)); metti(x, banda(dado.normal(size=len(l)), 300, 2600) * np.exp(-l * 90), a, 0.40 * (1 - a) ** 2)
    return eco(x, 1.8, 0.34, 2200)


def pagina():
    """Un foglio largo come una casa che si alza e si volta: aria che cresce, la carta che sbatte."""
    d = 1.5; t = tempo(d); n = dado.normal(size=len(t)); x = np.zeros_like(t); passi = 22
    for i in range(passi):
        c = (i + 0.5) * d / passi; w = np.exp(-0.5 * ((t - c) / (d / passi)) ** 2); f = 240 + 1500 * np.sin(np.pi * min(1.0, c / 1.05)) ** 2; x += banda(n, f * 0.5, f * 1.9) * w
    x *= np.interp(t, [0, 0.5, 0.95, 1.10, 1.5], [0, 0.55, 1.0, 0.35, 0]) * (1 + 0.45 * np.sin(2 * np.pi * (9 * t + 6 * t * t))); x += 0.35 * fibre(d, 500, 1400, 8000) * np.interp(t, [0, 0.9, 1.1, 1.5], [0.2, 1.0, 0.6, 0]); metti(x, tamburo(96, 0.35, 0.9), 1.02, 0.8); return eco(x, 1.1, 0.20, 4000)


def fendente():
    """Una lama di venti metri nell'aria, e la carta che si apre: il colpo cade a 0,10 secondi."""
    d = 1.25; t = tempo(d); n = dado.normal(size=len(t)); x = 1.2 * banda(n, 110, 1100) * np.exp(-((t - 0.09) / 0.07) ** 2); x += 0.8 * banda(n[::-1], 1200, 7000) * np.exp(-((t - 0.10) / 0.035) ** 2); x += 0.9 * np.sin(2 * np.pi * (46 * t + 5 * (1 - np.exp(-t * 14)))) * np.exp(-np.maximum(t - 0.09, 0) * 7) * np.clip((t - 0.07) * 60, 0, 1); y = fibre(0.8, 1300, 900, 9000); metti(x, y * np.exp(-np.linspace(0, 4, len(y))), 0.12, 1.0); return eco(x, 1.3, 0.26, 4200)


def colpo():
    """Un «No»: il tamburo grande, e sopra uno schiocco di carta. Vanno bene uno dietro l'altro, anche fitti."""
    x = np.zeros(int(1.3 * SR)); metti(x, tamburo(58, 1.1, 1.3), 0.0, 1.4); metti(x, tamburo(116, 0.5, 0.8), 0.0, 0.5); y = fibre(0.25, 260, 1200, 9000); metti(x, y, 0.004, 0.55); return eco(x, 1.6, 0.30, 2600)


def fuoco():
    """Il foglio prende fuoco: un soffio, e poi la fiamma che corre."""
    d = 3.2; t = tempo(d); f = banda(dado.normal(size=len(t)), 18, 40); f = np.tanh(f / (np.abs(f).std() * 1.2)); x = 0.9 * banda(dado.normal(size=len(t)), 260, 1500) * (0.55 + 0.45 * f) * np.interp(t, [0, 0.10, 0.45, 1.6, 3.2], [0, 1.0, 0.6, 0.45, 0]); x += 0.5 * banda(dado.normal(size=len(t)), 70, 240) * np.exp(-((t - 0.16) / 0.16) ** 2) * 2.0; x += 0.8 * fibre(d, 900, 1500, 9000) * np.interp(t, [0, 0.3, 2.2, 3.2], [0.1, 1.0, 0.7, 0]); return eco(x, 1.2, 0.16, 4200)


def domanda():
    """Una voce sola, bassa, che è fatta di fiato: due sillabe larghe che salgono, come chi chiede. Sotto, una campana lontana."""
    d = 3.0; t = tempo(d); g = np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, 0.9, 1.7, 2.3, 3.0], [88, 84, 96, 118, 112])) / SR); buzz = np.tanh(3.5 * g) + 0.5 * dado.normal(size=len(t)); x = np.zeros_like(t)
    for a, b, f1, f2, f3 in ((0.10, 1.05, 420, 1900, 2500), (1.15, 2.60, 560, 1050, 2500)):
        w = np.clip((t - a) / 0.12, 0, 1) * np.clip((b - t) / 0.35, 0, 1)
        for f, q in ((f1, 1.0), (f2, 0.42), (f3, 0.20)):
            x += banda(buzz, f * 0.86, f * 1.16, 0.25) * w * q
    c = campana(92.0, 2.9, GRANDE, 0.2); metti(x, c / np.abs(c).max() * np.abs(x).max(), 0.0, 0.45); return eco(x, 2.6, 0.45, 2400)


def arrivo():
    """Compare: un fascio di fogli che si alza, voci basse che contano senza parole, e la carta che si tende di colpo su qualcosa di molto grande."""
    d = 5.0; t = tempo(d); x = 0.55 * fibre(d, 2400, 1100, 8000) * np.interp(t, [0, 1.2, 2.6, 2.9, 5.0], [0.1, 0.6, 1.3, 0.35, 0]); v = np.interp(t, [0, 1.6, 2.7, 3.4, 5.0], [0, 0.8, 1.0, 0.9, 0]); n = dado.normal(size=len(t))
    for f, a in ((73.4, 0.55), (110.0, 0.42), (146.8, 0.34), (155.6, 0.24), (220.0, 0.16)):          # re, la, re, e un mi bemolle di troppo
        s = sum(np.sin(2 * np.pi * f * k * (1 + 0.003 * np.sin(2 * np.pi * 4.3 * t + k * f)) * t + k) / k ** 1.3 * (1.7 if 380 < f * k < 800 else (0.8 if f * k < 2300 else 0.2)) for k in range(1, 18)); metti(x, s * v, 0.0, a * 0.55)
    metti(x, banda(n, 1200, 5200) * v, 0.0, 0.05); metti(x, tamburo(52, 1.5, 1.4), 2.70, 2.2); metti(x, tamburo(104, 0.6, 0.9), 2.70, 0.8); return eco(x, 2.8, 0.40, 3600)


def voce(d, note, forme, ruvido=3.5, fiato=0.4):
    """Una gola: impulsi a un'altezza che cambia (`note`: [secondi, Hz]…), passati per le forme di una bocca che si muove (`forme`: [secondi, f1, f2, f3]…)."""
    t = tempo(d); q = np.array(note, float); f0 = np.interp(t, q[:, 0], q[:, 1]) * (1 + 0.012 * np.cumsum(dado.normal(size=len(t))) / np.sqrt(np.arange(1, len(t) + 1)) + 0.006 * np.sin(2 * np.pi * 5.7 * t)); fase = np.cumsum(f0) / SR
    fonte = np.tanh(ruvido * (2 * (fase % 1.0) - 1)) + 0.5 * np.tanh(ruvido * (2 * ((fase * 0.5) % 1.0) - 1)) + fiato * dado.normal(size=len(t)); F = np.array(forme, float); x = np.zeros_like(t); n = 24
    for k in range(n):                                                     # la bocca si muove a passi, sfumati uno nell'altro
        c = (k + 0.5) * d / n; w = np.clip(1 - np.abs(t - c) / (d / n), 0, 1)
        for j, g in ((1, 1.0), (2, 0.55), (3, 0.28)):
            h = np.interp(c, F[:, 0], F[:, j]); x += banda(fonte, h * 0.84, h * 1.18, 0.25) * w * g
    return x


def urlo():
    """Un urlo con troppe gole: parte da una voce sola, si spacca in quattro, e in fondo la carta si strappa con lei."""
    d = 2.7; t = tempo(d); v = np.interp(t, [0, 0.10, 0.5, 1.9, 2.7], [0, 0.6, 1.0, 0.9, 0]); x = np.zeros_like(t)
    for k, (m, g) in enumerate(((1.0, 1.0), (1.26, 0.7), (0.5, 0.9), (1.89, 0.45), (0.749, 0.6))):
        x += voce(d, [[0, 190 * m], [0.35, 430 * m], [1.4, 470 * m], [2.2, 300 * m], [2.7, 170 * m]], [[0, 500, 1100, 2500], [0.4, 900, 1500, 2900], [1.8, 1000, 1600, 3000], [2.7, 450, 900, 2400]], 5.0, 0.55) * g * np.clip((t - 0.09 * k) * 8, 0, 1)
    x = np.tanh(2.4 * x / np.abs(x).max()) * v; x += 0.35 * fibre(d, 3200, 1200, 9000) * np.interp(t, [0, 0.8, 1.6, 2.2, 2.7], [0, 0.4, 1.2, 1.0, 0]); metti(x, tamburo(46, 1.6, 1.5), 0.30, 1.1); return eco(x, 2.6, 0.34, 4200)


def risucchio():
    """Un respiro lungo un secondo e due, tirato da un petto grande come una casa: sale, sale, e si ferma di colpo."""
    d = 1.75; t = tempo(d); n = dado.normal(size=len(t)); x = np.zeros_like(t); passi = 26
    for i in range(passi):
        c = (i + 0.5) * d / passi; w = np.exp(-0.5 * ((t - c) / (d / passi)) ** 2); f = 180 * (12.0 ** min(1.0, c / 1.2)); x += banda(n, f * 0.6, f * 1.6) * w
    x *= np.interp(t, [0, 0.4, 1.15, 1.22, 1.75], [0, 0.25, 1.3, 0.12, 0]); x += voce(d, [[0, 62], [1.2, 118], [1.75, 60]], [[0, 300, 800, 2300], [1.2, 700, 1100, 2500], [1.75, 400, 800, 2300]], 6.0, 1.2) * np.interp(t, [0, 0.5, 1.15, 1.3, 1.75], [0, 0.4, 1.0, 0.15, 0]) * 0.8
    x += 0.5 * fibre(d, 700, 1400, 8000) * np.interp(t, [0, 1.0, 1.2, 1.75], [0, 1.0, 0.2, 0]); return eco(x, 1.2, 0.20, 3600)


def morso():
    """Le mascelle: due file di legni che si chiudono, il tonfo, e la carta schiacciata in mezzo."""
    x = np.zeros(int(1.3 * SR))
    for k in range(9):
        q = 0.004 + 0.006 * k * dado.random(); l = tempo(0.09); f = dado.uniform(420, 1500); metti(x, (np.sin(2 * np.pi * f * l) + 0.6 * np.sin(2 * np.pi * f * 2.71 * l)) * np.exp(-l * 60), q, 0.55)
    metti(x, tamburo(50, 0.9, 1.5), 0.0, 1.5); metti(x, banda(dado.normal(size=int(0.12 * SR)), 300, 5200) * np.exp(-np.linspace(0, 6, int(0.12 * SR))), 0.0, 1.0); y = fibre(0.6, 900, 900, 7000); metti(x, y * np.exp(-np.linspace(0, 4, len(y))), 0.02, 0.8); return eco(x, 1.4, 0.26, 3200)


def conta(quale):
    """«Uno», «due», «tre»: sottovoce, vicinissimo all'orecchio, con dietro la stessa parola un'ottava sotto."""
    forme = {1: [[0, 320, 780, 2300], [0.30, 330, 760, 2300], [0.42, 300, 1500, 2500], [0.55, 480, 900, 2400], [0.95, 470, 860, 2400]], 2: [[0, 300, 1700, 2600], [0.12, 320, 800, 2300], [0.42, 330, 820, 2300], [0.58, 440, 1900, 2600], [0.95, 430, 1850, 2600]],
             3: [[0, 350, 1500, 2300], [0.14, 420, 1300, 1700], [0.24, 480, 1850, 2600], [0.95, 470, 1900, 2650]]}[quale]; note = {1: [[0, 104], [0.5, 96], [0.95, 88]], 2: [[0, 100], [0.5, 104], [0.95, 92]], 3: [[0, 98], [0.4, 118], [0.95, 126]]}[quale]
    d = 0.95; t = tempo(d); v = np.interp(t, [0, 0.06, 0.6, 0.95], [0, 1, 0.8, 0]); x = voce(d, note, forme, 3.0, 1.6) * v + 0.7 * voce(d, [[a, b * 0.5] for a, b in note], forme, 6.0, 0.6) * v; return eco(x, 2.0, 0.42, 2600)


def occhi():
    """Si volta: una lama di vetro, e il pavimento che sprofonda."""
    d = 1.9; t = tempo(d); x = sum(np.sin(2 * np.pi * f * (1 + 0.004 * np.sin(2 * np.pi * 7.1 * t + f)) * t) * a for f, a in ((1244.5, 1.0), (1318.5, 0.9), (1864.7, 0.8), (1975.5, 0.7), (2793.8, 0.45), (2960.0, 0.4))) * np.interp(t, [0, 0.012, 0.25, 1.5, 1.9], [0, 1.0, 0.55, 0.22, 0]) * 0.32
    x += 1.4 * np.sin(2 * np.pi * (34 * t + 9 * (1 - np.exp(-t * 5)))) * np.exp(-t * 2.2); x += 0.5 * banda(dado.normal(size=len(t)), 1800, 7000) * np.exp(-t * 24); return eco(x, 2.0, 0.30, 5200)


def battito():
    """Il cuore, il suo o il tuo."""
    x = np.zeros(int(0.95 * SR)); metti(x, tamburo(44, 0.28, 0.9), 0.0, 1.0); metti(x, tamburo(38, 0.34, 0.8), 0.23, 0.75); return banda(x, 20, 260, 0.5) * 1.2


SUONI = {"strappo": (strappo, 0.86), "timbro": (timbro, 0.95), "pagina": (pagina, 0.72), "fendente": (fendente, 0.92), "colpo": (colpo, 0.95), "fuoco": (fuoco, 0.72), "domanda": (domanda, 0.80), "arrivo": (arrivo, 0.80), "urlo": (urlo, 0.95), "risucchio": (risucchio, 0.88), "morso": (morso, 0.95), "conta_1": (lambda: conta(1), 0.80), "conta_2": (lambda: conta(2), 0.82), "conta_3": (lambda: conta(3), 0.88),
         "occhi": (occhi, 0.92), "battito": (battito, 0.80)}


def scrivi(nome, x, picco):
    x = np.asarray(x, float); x = x if x.ndim == 2 else np.stack([x, x], 1); x -= x.mean(0); n = int(0.002 * SR); x[:n] *= np.linspace(0, 1, n)[:, None]; m = int(0.12 * SR); x[-m:] *= np.linspace(1, 0, m)[:, None] ** 2; x = np.tanh(x / np.abs(x).max() * 1.25); x *= picco / np.abs(x).max()
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        via = f.name
    with wave.open(via, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    dove = os.path.join(FUORI, "esattore_tegata.ogg" if nome == "arrivo" else "tegata_%s.ogg" % nome); subprocess.run(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-i", via, "-c:a", "libvorbis", "-q:a", "5", dove], check=True); os.unlink(via)
    a = np.abs(x).max(1); print("%-9s %.2f s  picco a %.3f s  forza %5.1f dB  %d KB" % (nome, len(x) / SR, a.argmax() / SR, 20 * np.log10(np.sqrt((x ** 2).mean())), os.path.getsize(dove) // 1024))


if __name__ == "__main__":
    for k in (sys.argv[1:] or SUONI):
        f, picco = SUONI[k]; scrivi(k, f(), picco)
