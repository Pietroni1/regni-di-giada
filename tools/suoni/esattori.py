"""I suoni dei tre Esattori (godot/script/apparizioni.gd), calcolati: il buio, l'arrivo di ognuno, il cambio di faccia, la voce, il rintocco di Kotoba.

    blender -b --factory-startup --python tools/suoni/esattori.py          scrive godot/suoni/esattore_*.ogg (poi tools/banco/importa.sh)

Si lancia con Blender perché sa scrivere gli .ogg da sé (`aud`), senza ffmpeg: per la sintesi basta numpy. Nessuno li ha ancora ascoltati: sono controllati coi numeri (picco, durata,
niente scalini in testa e in coda)."""
import os
import numpy as np

SR = 44100
QUI = os.path.dirname(os.path.abspath(__file__))
FUORI = os.path.join(QUI, "..", "..", "godot", "suoni")
dado = np.random.default_rng(1127)


def tempo(s):
    return np.arange(int(s * SR)) / SR


def banda(x, basso, alto, morbido=0.35):
    """Filtro nel dominio delle frequenze, coi fianchi dolci (in ottave)."""
    f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1e-3); o = np.log2(f)
    g = 1 / (1 + np.exp(-(o - np.log2(basso)) / (morbido * 0.25))) / (1 + np.exp((o - np.log2(alto)) / (morbido * 0.25)))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def eco(x, secondi, quanto, scuro=3500.0):
    """Riverbero: una coda di rumore che si spegne e si scurisce, diversa a destra e a sinistra."""
    n = int(secondi * SR); t = np.arange(n) / SR; esce = []
    for _ in range(2):
        c = banda(dado.normal(size=n) * np.exp(-t * 6.9 / secondi), 120, scuro); c[: int(0.012 * SR)] *= 0.2; c /= np.sqrt((c * c).sum())
        m = len(x) + n; esce.append(np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(c, m), m)); esce[-1][: len(x)] = esce[-1][: len(x)] * quanto + x
        esce[-1][len(x):] *= quanto
    return np.stack(esce, 1)


def campana(f0, secondi, parziali, colpo=0.5):
    """Una campana: parziali non armonici, i gravi durano di più, due a due appena stonati (batte)."""
    t = tempo(secondi); x = np.zeros_like(t)
    for r, a, d in parziali:
        for s in (-1, 1):
            x += 0.5 * a * np.sin(2 * np.pi * f0 * r * (1 + s * 0.0011) * t + dado.uniform(0, 6)) * np.exp(-t / (d * secondi)) * (1 - np.exp(-t * 900 / r))
    n = banda(dado.normal(size=len(t)), 200, 2600) * np.exp(-t * 34) * colpo
    return x + n


GRANDE = [(0.5, 1.0, 0.42), (1.0, 0.85, 0.30), (1.19, 0.62, 0.24), (1.56, 0.34, 0.18), (2.0, 0.46, 0.15), (2.66, 0.26, 0.10), (3.01, 0.18, 0.08), (4.17, 0.13, 0.05), (5.43, 0.08, 0.035)]


def rintocco():
    x = campana(62.0, 6.5, GRANDE, 0.8); t = tempo(6.5); x += 0.9 * np.sin(2 * np.pi * (31 + 26 * np.exp(-t * 9)) * t) * np.exp(-t * 1.6); return eco(x, 3.2, 0.55, 1900)


def buio():
    """Tutto si spegne: un soffio che scende e un colpo sordo."""
    t = tempo(1.3); n = dado.normal(size=len(t)); x = np.zeros_like(t); passi = 26
    for i in range(passi):                                                             # il rumore si scurisce a fettine
        w = np.exp(-0.5 * ((t - (i + 0.5) * 0.7 / passi) / (0.7 / passi)) ** 2); x += banda(n, 60, 5200 * (0.93 ** (i * 3)) + 90) * w
    x *= np.interp(t, [0, 0.12, 0.45, 0.75, 1.3], [0, 0.5, 0.8, 0.1, 0]); x += 1.5 * np.sin(2 * np.pi * (38 * t + 9 * (1 - np.exp(-t * 7)))) * np.exp(-np.maximum(t - 0.30, 0) * 5) * np.clip((t - 0.28) * 60, 0, 1); return eco(x, 1.4, 0.3, 1500)


def tamburo(f0, d, secco=1.0):
    t = tempo(d); return np.sin(2 * np.pi * (f0 * t + f0 * 0.09 * (1 - np.exp(-t * 28)))) * np.exp(-t * 7 / d * 0.6) + secco * 0.4 * banda(dado.normal(size=len(t)), 300, 4200) * np.exp(-t * 60)


def metti(x, y, a, g=1.0):
    i = int(a * SR); n = min(len(y), len(x) - i); x[i:i + n] += y[:n] * g


def gong(f0, d, sale):
    """Il gong piccolo dell'opera: dopo il colpo la nota scivola (sale > 0 in su, < 0 in giù)."""
    t = tempo(d); x = np.zeros_like(t); f = f0 * (1 + sale * (1 - np.exp(-t * 6)))
    for r, a in ((1, 1), (1.48, 0.55), (2.09, 0.5), (2.76, 0.35), (3.6, 0.25), (4.9, 0.18)):
        x += a * np.sin(2 * np.pi * np.cumsum(f * r) / SR) * np.exp(-t * (2.2 + 1.5 * r) / d)
    return x + 0.5 * banda(dado.normal(size=len(t)), 1800, 9000) * np.exp(-t * 26)


def omote():
    """Si alza il sipario: rullo che accelera, gong che scivola in giù, gong che scivola in su, e un accordo di corde tese."""
    x = np.zeros(int(4.6 * SR)); q = 0.0; passo = 0.20
    while q < 1.75:
        metti(x, tamburo(118 + 14 * dado.random(), 0.30), q, 0.30 + 0.45 * q / 1.75); q += passo; passo = max(0.045, passo * 0.86)
    metti(x, tamburo(58, 1.4), 1.86, 1.3); metti(x, gong(410, 2.2, -0.16), 1.86, 0.55); metti(x, gong(640, 1.6, 0.13), 2.42, 0.38); metti(x, gong(640, 1.4, 0.13), 2.72, 0.30)
    t = tempo(2.7); c = sum(np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * 5.3 * t)) * a + 0.4 * np.sin(4 * np.pi * f * t) * a for f, a in ((146.8, 0.5), (220.0, 0.4), (311.1, 0.35), (440.0, 0.2))); metti(x, c * np.interp(t, [0, 0.5, 1.6, 2.7], [0, 1, 0.7, 0]), 1.86, 0.13); return eco(x, 1.8, 0.34, 4200)


def nanashi():
    """Mille tavolette che si urtano, un'onda dopo l'altra, sopra un coro basso senza parole."""
    x = np.zeros(int(5.2 * SR))
    for _ in range(620):
        q = dado.beta(2, 2.6) * 4.4; f = dado.uniform(900, 3400); d = dado.uniform(0.018, 0.055); t = tempo(d * 3); on = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(q * 5.5)) ** 2
        metti(x, (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 2.43 * t)) * np.exp(-t / d * 3), q, dado.uniform(0.04, 0.20) * on)
    t = tempo(5.0); v = np.interp(t, [0, 1.6, 3.4, 5.0], [0, 1, 0.8, 0]); n = dado.normal(size=len(t))
    for f, a in ((98.0, 0.5), (146.8, 0.42), (174.6, 0.30), (233.1, 0.22)):
        s = sum(np.sin(2 * np.pi * f * k * (1 + 0.003 * np.sin(2 * np.pi * 4.6 * t + k)) * t + k) / k ** 1.25 * (1.6 if 450 < f * k < 900 else (0.8 if f * k < 2600 else 0.2)) for k in range(1, 18)); metti(x, s * v, 0.1, a * 0.16)
    metti(x, banda(n, 1500, 6000) * v, 0.0, 0.035); metti(x, campana(392.0, 3.2, GRANDE[1:], 0.1), 1.5, 0.16); return eco(x, 2.6, 0.42, 5200)


def kotoba():
    """Prima si sente il pavimento. Poi un respiro grande come una valle, e da lontano la campana."""
    t = tempo(5.6); v = np.interp(t, [0, 1.8, 3.6, 5.6], [0, 1, 0.8, 0]); x = (np.sin(2 * np.pi * 34 * t) + 0.7 * np.sin(2 * np.pi * 51.4 * t + np.sin(2 * np.pi * 0.7 * t)) + 0.4 * np.sin(2 * np.pi * 68.6 * t)) * v * 0.55
    n = dado.normal(size=len(t)); x += banda(n, 50, 260) * np.interp(t, [0, 1.4, 2.6, 4.2, 5.6], [0, 1.6, 0.4, 1.3, 0]) * 1.1; metti(x, campana(62.0, 3.6, GRANDE, 0.4), 2.0, 0.42); return eco(x, 3.4, 0.5, 1300)


def faccia():
    """Un colpo di manica: la stoffa che frusta, e lo schiocco di porcellana."""
    t = tempo(0.42); n = dado.normal(size=len(t)); x = banda(n, 700, 5200) * np.exp(-0.5 * ((t - 0.10) / 0.035) ** 2) * 1.1
    k = tempo(0.24); metti(x, sum(np.sin(2 * np.pi * f * k) * a for f, a in ((2210, 1), (3480, 0.7), (5120, 0.5))) * np.exp(-k * 34), 0.135, 0.42); return eco(x, 0.7, 0.22, 6000)


def voce():
    """Il fiato prima di una battuta: due note basse che non si decidono."""
    t = tempo(1.5); v = np.interp(t, [0, 0.35, 0.9, 1.5], [0, 1, 0.6, 0]); x = sum(np.sin(2 * np.pi * f * (1 + 0.004 * np.sin(2 * np.pi * 5 * t)) * t) * a for f, a in ((110, 0.6), (116.5, 0.4), (220, 0.35), (329.6, 0.16), (440, 0.1))) * v
    return eco(x + banda(dado.normal(size=len(t)), 900, 3800) * v * 0.12, 1.6, 0.4, 3000)


def scrivi(nome, x, picco):
    import aud
    x = x - x.mean(0); m = int(0.004 * SR); x[:m] *= np.linspace(0, 1, m)[:, None]; k = int(0.35 * SR); x[-k:] *= np.linspace(1, 0, k)[:, None] ** 2; x = np.tanh(x / np.abs(x).max() * 1.25); x *= 10 ** (picco / 20) / np.abs(x).max()
    dove = os.path.normpath(os.path.join(FUORI, nome + ".ogg")); s = aud.Sound.buffer(np.ascontiguousarray(x.astype(np.float32)), SR); s.write(dove, SR, 2, aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 160000)
    y = aud.Sound.file(dove).data(); print("%-20s %5.2f s  picco %5.1f dB  medio %5.1f dB  testa %.4f coda %.4f  %4d KB" % (nome, len(y) / SR, 20 * np.log10(np.abs(y).max()), 10 * np.log10((y * y).mean()), np.abs(y[:20]).max(), np.abs(y[-20:]).max(), os.path.getsize(dove) // 1024), flush=True)


if __name__ == "__main__":
    for nome, f, picco in (("buio", buio, -4), ("omote", omote, -2.5), ("nanashi", nanashi, -3), ("kotoba", kotoba, -2), ("rintocco", rintocco, -1.5), ("faccia", faccia, -5), ("voce", voce, -6)):
        scrivi("esattore_" + nome, f(), picco)
