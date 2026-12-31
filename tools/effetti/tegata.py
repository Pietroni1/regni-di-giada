#!/usr/bin/env python3
"""Le cose di Tegata (note/finale.md), scolpite: le mani d'inchiostro, il pugno, il timbro. Il gigante non sta qui: è la figura di chi gioca (godot/script/tegata.gd).

    python3 tools/effetti/tegata.py                         scrive godot/modelli/tegata.glb (poi tools/banco/importa.sh)
    … --solo pugno --foto CARTELLA                          l'anteprima di quelle dette, senza scrivere niente
    … --tieni CARTELLA [--rifai nome,nome]                  tiene da parte le forme già fatte

`mano_cala`     la mano aperta che si abbatte sul foglio, col palmo in giù (alta uno e nove, la ingrandisce Godot)
`mano_affiora`  la stessa, leggera: ce ne vanno centinaia attorno al foglio, di tutti quelli che hanno firmato
`mano_ragno`    una firma che cammina: la mano ritta sulle dita. Nei colori dei vertici c'è che dito è (G) e quanto si è lontani dalla nocca (B): le zampe le muove lo shader
`pugno`         la mano chiusa che tiene chi è caduto, col polso che esce dal foglio
`timbro`        il sigillo grande come una casa: un blocco di pietra inciso sotto, con un leone accucciato per presa. L'origine è in mezzo alla faccia che stampa

Colori dei vertici come le altre forme degli Esattori: R quanta luce arriva nelle pieghe, G = 0 il secondo materiale, B gli spigoli, A = 0 il terzo."""
import argparse, os, pickle, subprocess, sys, time
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
import esattori as E  # noqa: E402
from scolpisci import V, capsula, catena, curva, ellissoide, giro, scatola, scrivi_glb  # noqa: E402
from statue import Pezzi, consuma, foto, rumore, specchia  # noqa: E402
from rada import scolpisci_fine  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "tegata.glb")
E.POSE["ragno"] = (((-52, 58, 44), (-58, 62, 48), (-56, 62, 46), (-48, 58, 42)), (-26.0, -8.0, 10.0, 28.0), [(-0.27, 0.02, -0.30), (-0.66, -0.12, -0.10), (-0.92, 0.10, 0.12), (-1.02, 0.44, 0.28)])
E.POSE["pugno"] = (((62, 92, 70), (66, 94, 72), (68, 94, 72), (70, 92, 70)), (-5.0, -1.0, 3.0, 7.0), [(-0.27, 0.05, -0.30), (-0.50, 0.34, 0.02), (-0.30, 0.58, 0.26), (0.02, 0.62, 0.34)])


def mano_cala():
    return E.mano("aperta", 0.024)


def mano_affiora():
    f = lambda p: E._mano(p, "aperta").fine()
    return scolpisci_fine(f, (-1.35, -0.75, -1.60), (1.05, 1.60, 2.25), 0.034, triangoli=1500, luce=(0.03, 0.09, 0.22))


def mano_ragno():
    """Il palmo guarda in giù, le nocche stanno in alto e le dita fanno da zampe."""
    f = lambda p: E._mano(p, "ragno", 1.42, 0.92).fine()
    p, n, c, t = scolpisci_fine(f, (-1.55, -1.10, -1.50), (1.35, 1.60, 2.05), 0.026, triangoli=6500, luce=(0.03, 0.09, 0.22))
    # che dito è: il più vicino delle cinque radici, e quanto si è lontani dalla nocca
    radici = np.array([(-0.345, 0.0, 0.40), (-0.118, -0.01, 0.45), (0.112, -0.01, 0.43), (0.335, 0.01, 0.34), (-0.42, 0.02, -0.18)]); versi = np.array([(-0.40, 0.5, 1.0), (-0.13, 0.5, 1.0), (0.16, 0.5, 1.0), (0.45, 0.5, 0.9), (-1.0, 0.4, 0.5)])
    versi /= np.linalg.norm(versi, axis=1)[:, None]; w = p[:, None] - radici[None]; lungo = np.einsum("ijk,jk->ij", w, versi); fuori = np.linalg.norm(w - lungo[..., None] * versi[None], axis=2) + 0.8 * np.clip(-lungo, 0, 9); quale = fuori.argmin(1)
    k = np.clip(lungo[np.arange(len(p)), quale] / 0.95, 0, 1) * (p[:, 2] > -0.45)
    return p, n, np.stack([c[:, 0], (quale + 0.5) / 5.0, k, np.ones(len(p))], 1), t


def pugno():
    f = lambda p: E._mano(p, "pugno", 1.22, 1.06).fine()
    return scolpisci_fine(f, (-1.05, -0.85, -1.95), (1.05, 1.35, 1.45), 0.024, triangoli=9000, luce=(0.03, 0.09, 0.22))


def timbro():
    """Un sigillo quadrato, sei e mezzo di mezzo lato: la faccia sotto incisa, i fianchi scheggiati, sopra un leone accucciato che fa da presa."""
    def f(p):
        x, y, z = p.T; q = specchia(p); s = Pezzi(); k = rumore(p, 0.5, 3)
        s.piu(scatola(p, (0, 2.45, 0), (6.5, 2.45, 6.5), 0.25)); s.piu(scatola(p, (0, 5.35, 0), (5.6, 0.62, 5.6), 0.35), 0.10)
        for h in (0.9, 4.15):
            s.meno(np.maximum(np.abs(np.maximum(np.abs(x), np.abs(z)) - 6.55) - 0.16, np.abs(y - h) - 0.10), 0.05)
        # la faccia che stampa: il bordo e un segno grande, in rilievo
        m = np.maximum(np.abs(x), np.abs(z)); dentro = np.maximum(m - 5.55, y - 0.55); s.meno(dentro, 0.05, 2)
        s.piu(np.maximum(np.minimum(np.minimum(np.abs(np.hypot(x + 1.2, z - 1.4) - 2.6) - 0.55, np.maximum(np.abs(z + 2.9 - 0.12 * x) - 0.55, np.abs(x) - 4.4)), np.maximum(np.abs(x - 3.2 + 0.15 * z) - 0.52, np.abs(z - 0.8) - 3.8)), np.maximum(y - 0.62, -0.02 - y)), 0.06, 1)
        # il leone: accucciato, la testa voltata, la criniera a riccioli
        s.piu(ellissoide(p, (0, 7.35, -0.7), (2.5, 1.75, 3.3)), 0.35); s.piu(ellissoide(q, (1.75, 6.75, -2.1), (1.25, 1.45, 1.55)), 0.30); s.piu(ellissoide(p, (0.35, 8.85, 2.25), (1.95, 1.85, 1.85)), 0.40); s.piu(ellissoide(p, (0.75, 8.35, 3.75), (1.15, 0.95, 0.95)), 0.25)
        an = np.arctan2(x - 0.35, y - 8.85); ro = np.hypot(x - 0.35, y - 8.85)
        for i in range(11):
            a = -2.4 + i * 0.48; s.piu(np.linalg.norm(p - V(0.35 + 1.95 * np.sin(a), 8.85 + 1.85 * np.cos(a), 1.65), axis=1) - 0.62 - 0.07 * np.cos(ro * 9), 0.12)
        for lato in (1, -1):
            s.piu(capsula(p, V(lato * 1.55, 7.1, 1.6), V(lato * 1.75, 6.1, 3.7), 0.72, 0.62), 0.25); s.piu(ellissoide(p, (lato * 1.80, 6.15, 4.15), (0.75, 0.42, 0.72)), 0.15); s.meno(np.linalg.norm(p - V(0.75 + lato * 0.62, 9.05, 3.95), axis=1) - 0.25, 0.06, 2)
            s.piu(catena(p, *curva([(0.35 + lato * 1.0, 10.3, 1.7), (0.35 + lato * 1.6, 11.0, 1.3), (0.35 + lato * 1.55, 11.3, 0.9)], [0.42, 0.34, 0.08], 6)), 0.15)
        s.meno(np.maximum(np.abs(y - 7.95 + 0.10 * (x - 0.75) ** 2) - 0.10, np.maximum(3.9 - z, np.abs(x - 0.75) - 0.95)), 0.05, 2)
        s.piu(catena(p, *curva([(0, 7.2, -3.8), (0.9, 8.6, -4.5), (0.3, 9.9, -3.9), (-0.6, 9.4, -3.2)], [0.62, 0.70, 0.62, 0.22], 7)), 0.25)
        s.d = consuma(s.d, p, 0.10, 0.55, 71, 0.10); s.d = consuma(s.d, p, 0.03, 1.8, 73, 0.03); return s.fine()
    return scolpisci_fine(f, (-7.1, -0.4, -7.1), (7.1, 12.0, 7.1), 0.115, triangoli=26000, luce=(0.15, 0.5, 1.4), spigolo=1.4)


FORME = {"mano_cala": mano_cala, "mano_affiora": mano_affiora, "mano_ragno": mano_ragno, "pugno": pugno, "timbro": timbro}


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--viste", default="25:25,200:15"); a.add_argument("--lato", type=int, default=420); a.add_argument("--tieni", default=""); a.add_argument("--rifai", default=""); a.add_argument("--una", default="", help=argparse.SUPPRESS)
    o = a.parse_args(); tieni = o.tieni or os.path.join(os.path.expanduser("~"), ".cache", "regni", "tegata"); os.makedirs(tieni, exist_ok=True)
    if o.una:
        t0 = time.time(); forma = FORME[o.una](); pickle.dump(forma, open(os.path.join(tieni, o.una + ".pkl"), "wb")); p = forma[0]
        print("%-14s %6d vertici %6d triangoli  da %s a %s  %4.0f s" % (o.una, len(p), len(forma[3]), np.round(p.min(0), 2).tolist(), np.round(p.max(0), 2).tolist(), time.time() - t0), flush=True)
        if o.foto:
            os.makedirs(o.foto, exist_ok=True); foto(o.foto, o.una, forma, lato=o.lato, viste=tuple(tuple(float(k) for k in v.split(":")) for v in o.viste.split(",")))
        return
    nomi = [n for n in o.solo.split(",") if n] or list(FORME); rifai = o.rifai.split(",") if o.rifai else []; fare = [n for n in nomi if o.solo or n in rifai or "tutto" in rifai or not os.path.exists(os.path.join(tieni, n + ".pkl"))]
    vivi = [subprocess.Popen([sys.executable, os.path.abspath(__file__), "--una", n, "--tieni", tieni] + (["--foto", o.foto, "--viste=" + o.viste, "--lato", str(o.lato)] if o.foto else [])) for n in fare]
    if any(v.wait() for v in vivi):
        sys.exit("qualche forma non è riuscita")
    if o.solo:
        return
    forme = {n: pickle.load(open(os.path.join(tieni, n + ".pkl"), "rb")) for n in FORME}; scrivi_glb(USCITA, forme); print("scritto", os.path.normpath(USCITA), os.path.getsize(USCITA) // 1024, "KB,", sum(len(x[3]) for x in forme.values()), "triangoli")


if __name__ == "__main__":
    main()
