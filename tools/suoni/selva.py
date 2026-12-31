"""Le voci della Selva (note/incontri.md): chi conta da dietro le canne, la canna che parla e quelle che ripetono, chi si è perso e chi finge.

    python3 tools/suoni/selva.py [nome …]          scrive godot/suoni/selva/*.ogg (serve ffmpeg; poi tools/banco/importa.sh)

Una gola calcolata: gli impulsi della glottide, passati per cinque risonanze che si muovono sillaba per sillaba. Le sillabe sono quelle vere delle frasi scritte in shared/incontri.js: non si
capiscono sempre, ma il ritmo è il loro. La canna cava è un tubo chiuso da una parte: restano forti le armoniche dispari. Nessuno le ha ancora ascoltate: controllate coi numeri e con orecchio.py."""
import os
import subprocess
import sys
import tempfile
import wave
import numpy as np

import esattori as E
from esattori import SR, banda, tempo

FUORI = os.path.join(E.FUORI, "selva")
dado = np.random.default_rng(3431)
VOCALI = {"a": (800, 1250, 2550), "e": (480, 1850, 2550), "i": (300, 2200, 2950), "o": (510, 900, 2450), "u": (330, 760, 2300)}
NASALI = (280, 1050, 2200)


def gola(sillabe, f0, donna=1.0, giro=(), ruvido=0.0, fiato=0.05, trema=0.0):
    """sillabe: [consonante, vocale, secondi, altezza (1 = f0), forza]. `donna`: di quanto salgono le risonanze (una bocca più piccola). `ruvido`: metà degli impulsi mancano."""
    pezzi = []; quando = 0.02
    for c, v, d, alt, forza in sillabe:
        prima = {"": 0.0, "d": 0.045, "t": 0.055, "k": 0.055, "p": 0.055, "b": 0.045, "g": 0.045, "s": 0.095, "z": 0.075, "f": 0.075, "c": 0.080, "v": 0.050, "n": 0.060, "m": 0.065, "l": 0.045, "r": 0.050, "gr": 0.075, "tr": 0.085, "sp": 0.14, "st": 0.13, "|": 0.22}[c]
        pezzi.append((quando, prima, c, v, d, alt, forza)); quando += prima + d
    n = int((quando + 0.16) * SR); t = np.arange(n) / SR
    chiave, alta, forza, rumore = [[0.0, *VOCALI[sillabe[0][1]]]], [[0.0, sillabe[0][3]]], [[0.0, 0.0]], np.zeros(n)
    for q, prima, c, v, d, alt, g in pezzi:
        F = VOCALI[v]; i0, i1 = int(q * SR), int((q + prima) * SR); m = i1 - i0
        if c in ("n", "m"):
            chiave += [[q + 0.012, *NASALI], [q + prima - 0.01, *NASALI]]; forza += [[q, 0.30 * g], [q + prima, 0.42 * g]]
        elif c in ("l", "r", "v"):
            chiave += [[q + prima * 0.5, 360, 1100 if c != "r" else 1350, 2300 if c != "r" else 1750]]; forza += [[q + prima * 0.5, 0.34 * g]]
        elif c == "|":
            forza += [[q + 0.03, 0.0], [q + prima - 0.01, 0.0]]
        elif c:
            forza += [[q + 0.008, 0.06 * g if c in ("d", "b", "g", "z", "gr") else 0.0], [q + prima - 0.004, 0.10 * g]]
            su = {"s": (4200, 8500, 0.16), "z": (3800, 7800, 0.10), "f": (1400, 7000, 0.07), "c": (2600, 6500, 0.15), "t": (2800, 6500, 0.26), "k": (1300, 2700, 0.26), "p": (400, 1600, 0.20), "d": (2300, 5200, 0.10), "b": (300, 1200, 0.10), "g": (1200, 2400, 0.10), "gr": (1200, 2400, 0.10), "tr": (2600, 6000, 0.22), "sp": (4200, 8500, 0.14), "st": (4200, 8500, 0.14)}[c]
            corto = c in ("t", "k", "p", "d", "b", "g", "gr", "tr"); b = banda(dado.normal(size=m), su[0], su[1]); w = np.exp(-np.linspace(9, 0, m)) if corto else np.sin(np.linspace(0, np.pi, m)); rumore[i0:i1] += b / (np.abs(b).max() + 1e-9) * w * su[2] * g
        fine = q + prima + d
        chiave += [[q + prima + 0.045, *F], [fine - 0.02, *F]]; alta += [[q + prima + 0.02, alt], [fine - 0.03, alt * 0.97]]; forza += [[q + prima + 0.03, g], [fine - 0.05, g * 0.82]]
    forza += [[quando + 0.02, 0.0], [quando + 0.16, 0.0]]
    K = np.array(chiave, float); A = np.array(alta, float); G = np.array(forza, float); K = K[np.argsort(K[:, 0], kind="stable")]; A = A[np.argsort(A[:, 0], kind="stable")]; G = G[np.argsort(G[:, 0], kind="stable")]
    lento = np.cumsum(dado.normal(size=n)); lento = banda(lento - lento.mean(), 1.0, 14.0); lento /= np.abs(lento).max() + 1e-9
    f = f0 * np.interp(t, A[:, 0], A[:, 1]) * (1 + 0.018 * lento + 0.008 * np.sin(2 * np.pi * 5.4 * t) + trema * np.sin(2 * np.pi * 7.3 * t + 1.7 * np.sin(2 * np.pi * 1.1 * t)))
    if len(giro):
        J = np.array(giro, float); f = f * np.interp(t, J[:, 0] * quando, J[:, 1])
    fase = np.cumsum(f) / SR; p = fase % 1.0; apre = np.where(p < 0.40, 0.5 * (1 - np.cos(np.pi * p / 0.40)), np.where(p < 0.58, np.cos(np.pi * 0.5 * (p - 0.40) / 0.18), 0.0))
    if ruvido:
        apre = apre * (1 - ruvido * (np.floor(fase) % 2)) * (1 + 0.25 * ruvido * dado.normal(size=int(fase[-1]) + 2)[np.floor(fase).astype(int)])
    fonte = np.diff(apre, prepend=0.0) * SR / 900.0 + fiato * dado.normal(size=n) * (0.35 + apre)
    env = np.interp(t, G[:, 0], G[:, 1]); env = np.maximum(banda(np.concatenate([env, np.zeros(n)]), 0.001, 22.0)[:n], 0.0); x = fonte * env
    fermo = [(3400.0 * donna, 240.0), (4300.0 * donna, 320.0)]
    forme = [np.interp(t, K[:, 0], K[:, j + 1]) * donna for j in range(3)] + [np.full(n, q) for q, _ in fermo]; larghi = [70.0, 95.0, 150.0] + [w for _, w in fermo]
    for h, w in zip(forme, larghi):                                # una risonanza dopo l'altra; i coefficienti cambiano piano
        r = np.exp(-np.pi * w / SR); a1 = 2 * r * np.cos(2 * np.pi * h / SR); a2 = -r * r; b0 = 1 - a1 - a2; y = [0.0] * n; y1 = y2 = 0.0; xl, al, bl = x.tolist(), a1.tolist(), b0.tolist()
        for i in range(n):
            v = bl[i] * xl[i] + al[i] * y1 + a2 * y2; y2 = y1; y1 = v; y[i] = v
        x = np.array(y)
    x = x / (np.abs(x).max() + 1e-9) + rumore; return banda(x, 90, 9000)


def canna(x, lungo=0.62, quanto=0.55, scuro=3200.0):
    """Dentro un bambù chiuso in fondo: il suono va giù, torna capovolto, e riparte."""
    d = int(SR * 2 * lungo / 343.0); m = len(x) + int(0.5 * SR); y = np.zeros(m); y[: len(x)] = x; k = np.exp(-np.linspace(0, 5, 24)); k /= k.sum()
    for i in range(d, m, d):                                       # a blocchi lunghi quanto un giro
        z = y[i - d:i]; g = np.convolve(z, k)[: len(z)]; j = min(d, m - i); y[i:i + j] -= quanto * g[:j]
    return banda(y, 90, scuro)


def bosco(x, secondi=1.1, quanto=0.22, scuro=2800.0):
    return E.eco(x, secondi, quanto, scuro).mean(1)


def sil(testo, passo=0.135, alt=1.0):
    """«di kua» → sillabe. `'` dopo la vocale: accentata (più lunga e un poco più alta); `|` una pausa; `^` sale, `_` scende."""
    esce = []
    for s in testo.split():
        if s == "|":
            pausa = True; continue
        c = ""
        while s and s[0] not in "aeiou":
            c += s[0]; s = s[1:]
        d, a, g = passo, alt, 0.85
        if "'" in s:
            d *= 1.55; a *= 1.10; g = 1.0
        if "^" in s:
            a *= 1.22
        if "_" in s:
            a *= 0.86
        vocali = [q for q in s if q in "aeiou"]; c = {"ch": "k", "gh": "g", "q": "k", "sc": "s", "br": "gr", "pr": "tr"}.get(c, c); c = c if c in ("", "d", "t", "k", "p", "b", "g", "s", "z", "f", "c", "v", "n", "m", "l", "r", "gr", "tr", "sp", "st") else c[-1]
        for i, v in enumerate(vocali):
            esce.append((c if i == 0 else "", v, d * (0.62 if len(vocali) > 1 and i < len(vocali) - 1 else 1.0), a, g))
        if locals().get("pausa"):
            esce[-len(vocali)] = ("|",) + esce[-len(vocali)][1:]; pausa = False
    return esce


FRASI = {
    1: ("di' ku'a_", "ku'a_"),
    2: ("pi'a no | le ka'n ne ri pe' to no tu't to_", "ri pe' to no tu't to_"),
    3: ("a ve' vo u na ka' sa ku'i | la te'r za_", "la te'r za_"),
    4: ("e un no' me | ce lo a'n ko ra | lo po'r to al ko'l lo_", "e un no' me | ce lo a'n ko ra | lo po'r to al ko'l lo_"),
    5: ("no'n spa ven ta'r ti | ku'a n do mi ve' di_", "no'n spa ven ta'r ti | ku'a n do mi ve' di_"),
}


def lei(k):
    """La prima voce: una donna, vicina, senza fretta."""
    return bosco(canna(gola(sil(FRASI[k][0], 0.128), 212, 1.14, [(0, 1.03), (0.5, 1.0), (1, 0.93)], 0.0, 0.10), 0.55, 0.36, 4200), 1.0, 0.20)


def ripete(k):
    """Le altre canne: la stessa frase senza la persona. Più scura, più vuota, senza le punte."""
    return bosco(canna(gola(sil(FRASI[k][1], 0.140), 168, 1.02, [(0, 1.0), (1, 0.97)], 0.15, 0.22), 0.78, 0.74, 1500), 1.6, 0.42, 1500)


def conta(k):
    """«Uno.» «Due.» «Tre.»: tre che chiamano da dietro le canne, e una gola sola che li fa tutti."""
    if k == 1:                                     # con la «u» chiusa e la canna forte sembrava un trombone
        VOCALI["u"], era = (396, 937, 2300), VOCALI["u"]; x = bosco(canna(gola(sil("u'^ no", 0.165), 155, 1.11, [(0, 0.94), (0.35, 1.10), (1, 0.85)], 0.32, 0.24), 0.56, 0.16, 3800), 1.0, 0.16, 2600); VOCALI["u"] = era; return x
    s = {2: "du^ e'", 3: "tre'^"}[k]; f, dn = {2: (176, 1.06), 3: (112, 0.93)}[k]
    return bosco(canna(gola(sil(s, 0.21), f, dn, [(0, 0.96), (0.35, 1.08), (1, 0.92)], 0.12, 0.08), 0.48, 0.40, 3600), 1.3, 0.26, 2600)


def perso(k):
    """Chi si è perso: un carrettiere, un vecchio, una donna che canta da sola, un ragazzo che ha paura."""
    s, f, dn, tr, gi = {1: ("ce' ku'a l ku' no^ | o pe'r so la stra' da_", 128, 1.0, 0.0, [(0, 1.0), (0.4, 1.12), (1, 0.9)]), 2: ("il mi o mu' lo | ku'a l ku no a vi' sto il mi o mu' lo^", 108, 0.96, 0.022, [(0, 1.0), (1, 1.05)]),
                        3: ("ka'n ta vo pe'r fa'r mi kom pa ni' a | po'i mi a'n no ri spo' sto_", 204, 1.13, 0.0, [(0, 1.05), (1, 0.92)]), 4: ("se se'i u na si'm mi a a'n ke tu'^ | re' sta do ve se'i^", 252, 1.2, 0.010, [(0, 1.0), (1, 1.12)])}[k]
    return bosco(gola(sil(s, 0.118), f, dn, gi, 0.0, 0.08, tr), 1.7, 0.30, 2600)


def finto(k):
    """Chi finge: la stessa gola stretta, un poco troppo alta e un poco troppo svelta, che in fondo scappa."""
    s, f = {1: ("e'^ i^ | di ku'a^ di ku'a^", 238), 2: ("vi e' ni^ | vi e' ni^", 262)}[k]
    return bosco(gola(sil(s, 0.098), f, 1.2, [(0, 1.0), (0.7, 1.05), (0.92, 1.25), (1, 1.7)], 0.55, 0.16, 0.02), 1.7, 0.30, 2800)


def grazie():
    return bosco(gola(sil("gra'^ zi e_", 0.15), 142, 1.0, [(0, 1.0), (1, 0.88)], 0.0, 0.09), 1.2, 0.22, 2800)


def fronde():
    """Un cespo di bambù che si scuote: foglie secche. È il fuoco del gioco letto a più del doppio della velocità (gli schiocchi diventano foglie che si accartocciano)."""
    d = 1.38; n = int(d * SR); vel = 2.23; da = 229295; m = int(n * vel) + 2
    s = np.frombuffer(subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-i", os.path.join(E.FUORI, "fuoco.ogg"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").astype(float)
    x = np.interp(np.arange(n) * vel, np.arange(m), s[da:da + m]); x = banda(x, 959, 8046, 0.6); x /= np.abs(x).max(); g = np.abs(banda(dado.normal(size=n), 2.1, 10.6)); g /= g.max(); t = tempo(d)
    return x * np.interp(t, [0, 0.06, 0.35 * d, 0.7 * d, d], [0, 1, 0.75, 0.35, 0]) * (0.74 + 0.42 * g)


def spacca():
    """La canna che si fende: nove schiocchi di legno in mezzo secondo, e le fibre che si aprono per tutta la lunghezza."""
    D = np.random.default_rng(3); d = 1.1; t = tempo(d); x = np.zeros(len(t))
    for k, q in enumerate(np.sort(D.random(9)) * 0.42):
        l = tempo(0.10); f = 374 * D.uniform(0.7, 1.6); i = int((q + 0.01) * SR); a = D.uniform(0.35, 1.0) * (1.0 if k < 6 else 0.5)
        x[i:i + len(l)] += a * (0.57 * (np.sin(2 * np.pi * f * l) + 0.6 * np.sin(2 * np.pi * f * 2.43 * l) + 0.3 * np.sin(2 * np.pi * f * 4.1 * l)) * np.exp(-l * D.uniform(50, 120)) + 1.15 * banda(D.normal(size=len(l)), 1100, 6812) * np.exp(-l * 74))
    fib = np.zeros(len(t))
    for q in D.beta(1.3, 2.4, 260) * 0.8:
        i = int(q * SR); l = int(D.uniform(0.0006, 0.003) * SR); fib[i:i + l] += D.normal(size=l) * D.random() ** 2
    return bosco(x + 0.5 * banda(fib, 1200, 8000), 0.5, 0.08, 4200)


SUONI = {"conta_1": (lambda: conta(1), -4), "conta_2": (lambda: conta(2), -4), "conta_3": (lambda: conta(3), -4), "grazie": (grazie, -6), "fronde": (fronde, -5), "spacca": (spacca, -3)}
for _k in range(1, 6):
    SUONI["voce_%d" % _k] = ((lambda k=_k: lei(k)), -5); SUONI["eco_%d" % _k] = ((lambda k=_k: ripete(k)), -7)
for _k in range(1, 5):
    SUONI["perso_%d" % _k] = ((lambda k=_k: perso(k)), -5)
for _k in range(1, 3):
    SUONI["finto_%d" % _k] = ((lambda k=_k: finto(k)), -5)


def scrivi(nome, x, picco):
    x = np.asarray(x, float); x -= x.mean(); n = int(0.004 * SR); x[:n] *= np.linspace(0, 1, n); m = int(0.20 * SR); x[-m:] *= np.linspace(1, 0, m) ** 2; x = np.tanh(x / np.abs(x).max() * 1.4); x *= 10 ** (picco / 20) / np.abs(x).max()
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        via = f.name
    with wave.open(via, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
    dove = os.path.join(FUORI, nome + ".ogg"); subprocess.run(["ffmpeg", "-nostdin", "-y", "-loglevel", "error", "-i", via, "-c:a", "libvorbis", "-q:a", "5", dove], check=True); os.unlink(via)
    a = np.abs(x); print("%-9s %.2f s  picco a %.2f s  forza %5.1f dB  %d KB" % (nome, len(x) / SR, a.argmax() / SR, 20 * np.log10(np.sqrt((x ** 2).mean())), os.path.getsize(dove) // 1024), flush=True)


if __name__ == "__main__":
    os.makedirs(FUORI, exist_ok=True)
    for k in (sys.argv[1:] or SUONI):
        f, picco = SUONI[k]; scrivi(k, f(), picco)
