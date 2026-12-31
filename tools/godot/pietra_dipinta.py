# La pietra lavorata, dipinta: colpi di scalpello, scaglie saltate, buchi del gelo, venature, licheni. È la «pelle» delle cose scolpite
# (scolpita.gdshader, `pelle`): il colore è relativo (il grigio medio lascia la pietra com'è), l'alfa è l'altezza per il rilievo.
#   python3 tools/godot/pietra_dipinta.py [--anteprima file.png]   → godot/texture/pietra.png (un minuto; poi tools/banco/importa.sh)
# Gli attrezzi (rumore senza giunte, reticoli, lume e ombra) sono quelli di terreno_mappe.py. Un riquadro copre LATO metri.
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from terreno_mappe import TELA, nube, reticolo, schegge, sfoca, scala, rampa, vela, lume, ombra, incavo, finisci, _onde

LATO = 2.4
M = TELA / LATO                  # punti della tela per metro
# dall'ombra alla luce: fredda nel fondo, calda dove prende il sole
PIETRA = ((0.14, 0.13, 0.17), (0.30, 0.29, 0.31), (0.47, 0.46, 0.45), (0.62, 0.60, 0.56), (0.82, 0.79, 0.72))


def solchi(gradi, passo, seme, largo=0.55, storto=0.20):
    """I colpi di uno scalpello a denti: solchi corti e quasi paralleli, inclinati di `gradi`, uno ogni `passo` punti. Media 0, scarto 1."""
    fy, fx = _onde(); f = np.hypot(fy, fx); f[0, 0] = 1.0
    a = np.radians(gradi); dx, dy = np.cos(a), np.sin(a)
    lungo = np.abs(fx * dx + fy * dy) / f                                   # 1 = l'onda corre proprio in quella direzione
    f0 = TELA / passo
    amp = np.exp(-((f - f0) / (f0 * largo)) ** 2) * np.exp(-((1 - lungo) / (storto * storto)) ** 2)
    v = np.fft.irfft2(np.fft.rfft2(np.random.default_rng(seme).normal(size=(TELA, TELA))) * amp, s=(TELA, TELA))
    return (v / v.std()).astype(np.float32)


def dipingi():
    r = np.random.default_rng(3100)
    qx, qy = np.arange(TELA, dtype=np.float32)[None, :], np.arange(TELA, dtype=np.float32)[:, None]
    s1, s2 = 14 * nube(4, 26, 3101, 0.8), 14 * nube(4, 26, 3102, 0.8)
    # la faccia: ondeggia appena; dove lo scalpello non è passato bene è rimasta spaccata a piani
    onda = nube(1, 7, 3103, 1.0)
    grossi, b1, _ = schegge(9, 9, 3104, qx + s1, qy + s2, 5.0, 0.060)
    fini, b2, _ = schegge(27, 27, 3106, qx + s2, qy + s1, 1.7, 0.075)
    spaccata = scala(nube(2, 9, 3108, 0.6), -0.1, 0.9)
    # i colpi: tre mani diverse, ognuna col suo verso, a chiazze che si incrociano
    dove = nube(2, 8, 3109, 0.7), nube(2, 8, 3110, 0.7)
    mani = solchi(62, 26, 3111) * scala(dove[0], 0.25, -0.25) + solchi(108, 30, 3112) * scala(dove[0], -0.25, 0.25) * scala(dove[1], 0.35, -0.25) \
        + solchi(84, 20, 3113) * scala(dove[0], -0.25, 0.25) * scala(dove[1], -0.25, 0.35)
    mani = np.maximum(mani, -1.7) * (1 - 0.85 * spaccata) * (0.45 + 0.55 * scala(nube(5, 30, 3114, 0.4), -0.9, 0.7))      # qua e là il tempo li ha lisciati
    grana = nube(90, 520, 3115, 0.0)
    z = 11 * onda + spaccata * (grossi + 1.1 * fini) + 0.35 * (1 - spaccata) * fini + 1.35 * mani + 0.45 * grana
    # i buchi del gelo e le bolle della pietra: a branchi, di ogni misura
    d, _, num, _, _ = reticolo(74, 74, 3116, qx + 4 * nube(20, 80, 3117), qy + 4 * nube(20, 80, 3118), 1.0)
    rag = np.random.default_rng(3119).uniform(-0.55, 0.40, 74 * 74).astype(np.float32)[num] * scala(nube(3, 12, 3120, 0.5), -0.3, 1.1)
    buco = np.sqrt(np.clip(1 - (d / np.maximum(rag, 0.02)) ** 2, 0, 1)) * (rag > 0.07)
    z = z - 7.5 * buco
    # venature: crepe sottili che corrono a scatti, solo per dei tratti
    _, vb, _, _, _ = reticolo(4, 5, 3121, qx + 2.2 * s1 + 7 * nube(30, 160, 3122, 0.3), qy + 2.2 * s2 + 7 * nube(30, 160, 3123, 0.3), 0.95)
    vena = np.exp(-(vb * TELA / 4.5 / 2.6) ** 2) * scala(nube(2, 9, 3124, 0.5), 0.0, 0.8)
    z = z - 11 * vena
    # i licheni: croste tonde a lobi, un poco rialzate, col bordo chiaro e il cuore che si sbriciola; crescono vicini
    licheni = []
    for k, (n, da, a, soglia, forte) in enumerate(((13, 0.10, 0.52, 0.05, 1.0), (24, 0.05, 0.46, 0.35, 0.9), (46, 0.04, 0.36, 0.55, 0.9))):
        lobi = 10 * nube(14, 60, 3130 + k * 7, 0.6), 10 * nube(14, 60, 3131 + k * 7, 0.6)
        d, _, num, _, _ = reticolo(n, n, 3132 + k * 7, qx + lobi[0] * 13 / n * 1.6, qy + lobi[1] * 13 / n * 1.6, 0.95)
        rg = np.random.default_rng(3133 + k * 7); m = n * n
        rag = np.where(rg.random(m) < 0.42, rg.uniform(da, a, m), 0).astype(np.float32)[num] * scala(nube(2, 8, 3134 + k * 7, 0.6), soglia - 0.5, soglia + 0.7)
        t = d / np.maximum(rag, 1e-3)
        c = scala(t, 1.0, 0.86) * (rag > 0.035) * forte
        cuore = scala(t, 0.62, 0.15) * scala(nube(30, 200, 3135 + k * 7, 0.3), -0.5, 0.8)
        licheni.append((c, t, cuore, rg.random(m).astype(np.float32)[num]))
        z = z + 2.0 * c * (1 - 0.7 * cuore) * scala(t, 1.0, 0.75)
    z = sfoca(z.astype(np.float32), 0.8)
    gx, gy = (np.roll(z, -1, 1) - np.roll(z, 1, 1)) * 0.5, (np.roll(z, -1, 0) - np.roll(z, 1, 0)) * 0.5
    lu = lume(gx * 0.75, gy * 0.75); om = ombra(z, 34, 3.0); inc = incavo(z, (3, 9, 26))
    macchie = nube(2, 12, 3150, 0.8); sale = nube(5, 40, 3151, 0.6)
    t = 0.51 + 0.36 * (lu - 1) - 0.26 * om - 0.30 * inc + 0.050 * macchie + 0.025 * sale + 0.020 * grana + 0.05 * scala(b1 * 2.2, 0.10, 0.0) * spaccata
    c = rampa(t, PIETRA)
    # veli larghi: ruggine d'acqua, verde d'umido, calce
    c = vela(c, np.asarray((0.44, 0.36, 0.27)) * (0.55 + 0.5 * t[..., None]), 0.38 * scala(nube(2, 10, 3152, 0.8), 0.5, 1.9))
    c = vela(c, np.asarray((0.36, 0.42, 0.33)) * (0.55 + 0.5 * t[..., None]), 0.40 * scala(nube(2, 10, 3153, 0.8), 0.4, 1.8))
    c = vela(c, np.asarray((0.80, 0.80, 0.76)), 0.22 * scala(nube(3, 18, 3154, 0.6), 0.9, 2.1) * np.clip(lu, 0, 1))
    tinte = ((0.62, 0.65, 0.54), (0.66, 0.57, 0.38)), ((0.74, 0.75, 0.68), (0.54, 0.59, 0.47)), ((0.68, 0.53, 0.30), (0.72, 0.72, 0.65))
    for (dove, tt, cuore, quale), (ta, tb) in zip(licheni, tinte):
        col = np.where((quale < 0.72)[..., None], np.asarray(ta, np.float32), np.asarray(tb, np.float32))
        col = col * (0.74 + 0.30 * scala(tt, 0.4, 0.95))[..., None] * (0.62 + 0.38 * np.clip(lu, 0, 1.3))[..., None]
        c = vela(c, col, 0.55 * dove * (1 - 0.75 * cuore))
    return finisci(c, z, (0.5, 0.5, 0.5), (0.5, 0.17), (), 0.85, 5.0, 0.5)


if __name__ == '__main__':
    col, alt = dipingi()
    dest = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'texture', 'pietra.png')
    rgba = (np.concatenate([np.clip(col, 0, 1), np.clip(alt, 0, 1)[..., None]], axis=2) * 255 + 0.5).astype(np.uint8)
    Image.fromarray(rgba, 'RGBA').save(dest, optimize=True)
    print('scritta', os.path.normpath(dest), os.path.getsize(dest) // 1024, 'KB; media', np.round(col.mean(axis=(0, 1)), 3))
    if '--anteprima' in sys.argv:
        Image.fromarray(rgba[..., :3], 'RGB').save(sys.argv[sys.argv.index('--anteprima') + 1])
