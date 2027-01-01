"""I suoni dei tre incontri prima del 30 (note/incontri.md): le corde che si tendono in fondo al campo, il coccio che batte, i soldati d'argilla che parlano, il laccio coi campanelli.

    python3 tools/suoni/confine.py [nome …]          scrive godot/suoni/confine/*.ogg (serve ffmpeg; poi tools/banco/importa.sh)

La gola è quella della Selva (selva.py), dentro un vaso: la pancia di terracotta tiene una nota bassa e mangia le punte. Nessuno li ha ancora ascoltati: controllati coi numeri e con orecchio.py."""
import os
import subprocess
import sys
import numpy as np

import esattori as E
import selva as S
from esattori import SR, banda, tempo

S.FUORI = os.path.join(E.FUORI, "confine")
dado = np.random.default_rng(1219)


def registrato(nome):
    r = subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-i", os.path.join(E.FUORI, "creature", nome + ".ogg"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(r, "<f4").astype(float)


def tende(d=1.38):
    """Gli archi che si tendono. Calcolati parevano maiali: è un obelisco colpito (obelisco_colpito_1) letto un terzo più veloce, che cresce fino in fondo. Cercato con orecchio.py: «Squeak», «Creak»."""
    s = registrato("obelisco_colpito_1"); n = int(d * SR); x = np.interp(5009 + np.arange(n) * 1.355, np.arange(len(s)), s, right=0)
    return banda(x, 185, 3968) * np.interp(np.linspace(0, 1, n), [0, 0.1, 0.9, 1], [0.2, 0.5, 1, 0])


def vaso(x, alta=172.0, quanto=0.3, punte=4200.0):
    """Dentro una figura di terracotta vuota: la pancia risuona bassa, e la parete rimanda la voce un centesimo di secondo dopo. Di più, e smettono di parlare: cantano."""
    n = len(x) + int(0.35 * SR); y = np.zeros(n); y[: len(x)] = x
    r = np.exp(-np.pi * 60 / SR); a1, a2 = 2 * r * np.cos(2 * np.pi * alta / SR), -r * r; b = (1 - r) * 1.6; z = [0.0] * n; z1 = z2 = 0.0; xl = y.tolist()
    for i in range(n):
        v = b * xl[i] + a1 * z1 + a2 * z2; z2 = z1; z1 = v; z[i] = v
    z = np.array(z); y = y + quanto * z / (np.abs(z).max() + 1e-9) * np.abs(y).max(); e = int(0.011 * SR); w = y.copy(); w[e:] += 0.35 * y[:-e]
    return banda(w, 90, punte)


def cuore():
    """Il coccio che batte: è un coccio che cade (coccio_cade_2) letto a un terzo della velocità, due volte, la seconda più piano. Fatto coi tonfi calcolati sembrava una tastiera; così «Heart sounds» al 98%."""
    s = registrato("coccio_cade_2"); n = int(0.2169 * SR); u = banda(np.interp(np.arange(n) * 0.3525, np.arange(len(s)), s, right=0), 53.5, 371.4) * np.exp(-np.arange(n) / SR * 9) * np.minimum(1, np.arange(n) / (0.004 * SR))
    x = np.zeros(int(0.5 * SR)); x[:n] += u; i = int(0.146 * SR); x[i:i + n] += 0.87 * u
    return x


def campanello(f, colpi, d=1.5):
    """Un campanellino di bronzo appeso a una corda: `colpi` = [(quando, forza)]."""
    n = int(d * SR); x = np.zeros(n)
    for q, g in colpi:
        l = tempo(min(0.9, d - q)); i = int(q * SR); s = sum(a * np.sin(2 * np.pi * f * k * l * (1 + 0.0006 * np.sin(2 * np.pi * 6 * l))) * np.exp(-l * w) for k, w, a in ((1.0, 5.5, 1.0), (2.01, 9.0, 0.42), (2.76, 13.0, 0.36), (4.18, 21.0, 0.20), (5.43, 34.0, 0.12)))
        s[: int(0.004 * SR)] += 0.5 * banda(dado.normal(size=int(0.004 * SR)), 3000, 9000); j = min(len(s), n - i); x[i:i + j] += g * s[:j]
    return x


def laccio():
    """La corda scatta e si stringe, e i campanelli impazziscono. A colpi regolari era un telefono: qui ognuno dei sei suona quando gli capita."""
    D = np.random.default_rng(3); d = 1.9; n = int(d * SR); x = np.zeros(n); l = tempo(0.16); frusta = banda(D.normal(size=len(l)), 700, 5200) * np.exp(-((l - 0.045) / 0.030) ** 2); x[: len(l)] += 1.63 * frusta / np.abs(frusta).max()
    for _ in range(6):
        f, q = 1917 * D.uniform(0.75, 1.5), 0.08 + D.uniform(0, 0.05)
        while q < 1.35:
            l = tempo(min(0.5, d - q)); i = int(q * SR); s = sum(a * np.sin(2 * np.pi * f * m * l + D.uniform(0, 6)) * np.exp(-l * w * 1.076) for m, w, a in ((1.0, 9, 1.0), (1.454, 12, 0.7), (3.121, 18, 0.6), (5.44, 30, 0.4)))
            s[: int(0.006 * SR)] += 0.117 * D.normal(size=int(0.006 * SR)); j = min(len(s), n - i); x[i:i + j] += s[:j] * D.uniform(0.2, 1.0) * (1 - q / 1.7); q += D.exponential(0.185) * (1 + q) + 0.018
    return S.bosco(banda(x, 500, 11000), 0.9, 0.12, 7000)


def posa():
    """Il laccio posato nella cenere: uno dei campanelli si muove appena."""
    return S.bosco(0.8 * campanello(2290, [(0.03, 0.55), (0.14, 0.3)], 0.9) + 0.5 * campanello(1870, [(0.08, 0.3)], 0.9), 0.9, 0.16, 6000)


FRASI = {          # [la frase, altezza, bocca, giro, quanto vaso]: ricette scelte con orecchio.py («Speech» dall'85 in su)
    "soldato_1": ("mi kia ma' vo^ | no'_ | pe ro' la fa'^ cia e' ku e' sta_", 99, 1.064, [(0, 1.0), (0.45, 1.06), (1, 0.9)], 0.30), "soldato_2": ("ri de' vo | kua'n do me la'n no pre' sa | si ve' de^^", 116, 1.086, [(0, 1.0), (0.7, 0.95), (1, 1.12)], 0.30),
    "soldato_3": ("gra' zi e_ | fa ce' va fre'd do | li' da va'n ti_", 87, 1.064, [(0, 1.04), (1, 0.88)], 0.30), "cielo": ("a'^ | e'k ko ko me'^ ra | il cie' lo_", 113, 1.018, [(0, 1.06), (0.5, 1.0), (1, 0.9)], 0.10),
    "capofila": ("ki vi a de't to'^ | di vo'l ta'r vi_", 77, 0.961, [(0, 1.0), (0.4, 1.10), (1, 0.86)], 0.22),
}


def parla(k):
    """Chi parla da dentro l'argilla: i tre a cui si è ridato il viso, quello che guarda il cielo, e il Capofila («Chi vi ha detto di voltarvi?»)."""
    frase, f, bocca, giro, quanto = FRASI[k]; S.dado = np.random.default_rng(3431)
    return S.bosco(vaso(S.gola(S.sil(frase, 0.1185), f, bocca, giro, 0.0, 0.084), 172, quanto), 1.2, 0.07, 2600)


SUONI = {"tende": (tende, -5), "cuore": (cuore, -3), "laccio": (laccio, -4), "posa": (posa, -8)}
for _k in FRASI:
    SUONI[_k] = ((lambda k=_k: parla(k)), -3 if _k == "capofila" else -5)

if __name__ == "__main__":
    os.makedirs(S.FUORI, exist_ok=True)
    for k in (sys.argv[1:] or SUONI):
        f, picco = SUONI[k]; S.scrivi(k, f(), picco)
