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


SUONI = {"strappo": (strappo, 0.86), "timbro": (timbro, 0.95), "pagina": (pagina, 0.72), "fendente": (fendente, 0.92), "colpo": (colpo, 0.95), "fuoco": (fuoco, 0.72), "domanda": (domanda, 0.80), "arrivo": (arrivo, 0.80)}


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
