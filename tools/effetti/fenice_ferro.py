#!/usr/bin/env python3
"""La fenice di ferro sopra la porta del Borgo delle Braci (godot/script/villaggio_fenice.gd): la testa in due pezzi, perché siano di due metalli, la zampa che stringe la trave, una testina leggera da tetto; e l'uovo della piazza.

    python3 tools/effetti/fenice_ferro.py                          scrive godot/modelli/fenice_ferro.glb (poi tools/banco/importa.sh)
    … --solo testa,becco --foto CARTELLA [--viste=0:4,35:6]        l'anteprima, senza scrivere niente

Testa e becco stanno nello stesso spazio: lunghi un metro, y in alto, il becco verso +z, l'origine nel mezzo del cranio. L'artiglio ha l'origine alla caviglia, le dita verso +z che si piegano in giù. Vanno a Cantiere.scolpito, che dà
la materia; dei colori conta R, quanta luce arriva. Le lame della cresta non sono qui: sono lamiere, le batte il codice. L'uovo è alto uno, l'origine nel punto più largo: le crepe lo tagliano in profondità, e la brace che ci si vede dentro
è un secondo uovo, più piccolo, che disegna il codice.
"""
import argparse, os, pickle, subprocess, sys, time
import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from scolpisci import V, capsula, catena, curva, ellissoide, giro, scatola, scrivi_glb  # noqa: E402
from statue import Pezzi, foto, specchia  # noqa: E402
from rada import scolpisci_fine  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "fenice_ferro.glb")

# il profilo del becco, visto di lato: la schiena che sale appena e poi cade a uncino, e il becco di sotto, spalancato. Stretto: di fronte un rapace ha il becco largo un terzo del muso, di più sembra un cranio di capra
SOPRA = curva([(0, 0.010, 0.140), (0, 0.030, 0.270), (0, 0.010, 0.395), (0, -0.065, 0.490), (0, -0.185, 0.525), (0, -0.310, 0.485)], [0.112, 0.112, 0.098, 0.074, 0.044, 0.006], 6)
SOTTO = curva([(0, -0.190, 0.060), (0, -0.270, 0.190), (0, -0.360, 0.290), (0, -0.410, 0.355)], [0.100, 0.084, 0.054, 0.010], 5)
OCCHIO = ((0.158, 0.046, 0.215), giro(1, 14) @ giro(2, 26))


def _bocca(p, piu=0.0):
    """Il vuoto fra i due becchi: un cuneo che si apre in avanti, dove il codice mette il fuoco."""
    return catena(p, [(0, -0.110, 0.000), (0, -0.150, 0.180), (0, -0.200, 0.320), (0, -0.240, 0.420)], [0.060 + piu, 0.088 + piu, 0.096 + piu, 0.070 + piu], schiaccia=(1.30, 1.0, 1.0))


def _orbita(q, piu=0.0): return ellissoide(q, OCCHIO[0], (0.080 + piu, 0.064 + piu, 0.130 + piu), OCCHIO[1])


def _testa(p):
    q = specchia(p); s = Pezzi()
    s.piu(ellissoide(p, (0, 0.085, -0.090), (0.220, 0.190, 0.270)))                                                            # la calotta
    s.piu(ellissoide(p, (0, 0.025, 0.085), (0.250, 0.150, 0.175)), 0.050)                                                      # la faccia, larga quanto basta a tenere due occhi che guardano avanti
    s.piu(ellissoide(q, (0.120, -0.130, 0.020), (0.095, 0.120, 0.145)), 0.050)                                                 # le ganasce, dove si apre il becco
    s.piu(ellissoide(p, (0, -0.110, -0.180), (0.200, 0.230, 0.180)), 0.080)                                                    # la nuca, che scende nel collo
    s.meno(_orbita(q), 0.012); s.meno(_bocca(p), 0.014); return s


def _becco(p):
    q = specchia(p); s = Pezzi()
    s.piu(catena(p, *SOPRA, schiaccia=(1.22, 1.0, 1.0)))
    s.piu(catena(p, *curva([(0, 0.104, 0.140), (0, 0.140, 0.280), (0, 0.108, 0.412), (0, 0.008, 0.530), (0, -0.150, 0.568)], [0.018, 0.028, 0.024, 0.018, 0.008], 6), schiaccia=(0.9, 1.0, 1.0)), 0.030)      # la costa in cima
    s.piu(catena(q, *curva([(0.088, -0.055, 0.170), (0.082, -0.080, 0.290), (0.064, -0.112, 0.400), (0.026, -0.190, 0.485)], [0.024, 0.024, 0.020, 0.010], 5)), 0.016)      # l'orlo che taglia
    s.meno(ellissoide(q, (0.070, 0.036, 0.318), (0.024, 0.017, 0.044), giro(1, 14) @ giro(0, -20)), 0.006)                     # le narici
    s.piu(catena(p, *SOTTO, schiaccia=(1.30, 0.80, 1.0)), 0.004)
    s.meno(ellissoide(p, (0, -0.215, 0.235), (0.076, 0.060, 0.140), giro(0, 32)), 0.010); s.meno(ellissoide(p, (0, -0.070, 0.240), (0.070, 0.050, 0.160), giro(0, 12)), 0.010)      # la conca del becco di sotto, e il palato
    s.piu(catena(p, *curva([(0, -0.215, 0.110), (0, -0.215, 0.225), (0, -0.265, 0.320)], [0.026, 0.026, 0.006], 5), schiaccia=(1.5, 0.6, 1.0)), 0.006)      # la lingua, una lama anche lei
    # il ciglio: una lama pesante che parte dal becco e copre l'occhio da sopra; corta, sennò da lontano fa le corna
    s.piu(catena(q, *curva([(0.030, 0.076, 0.345), (0.105, 0.112, 0.345), (0.195, 0.160, 0.275), (0.275, 0.222, 0.130), (0.310, 0.262, 0.000)], [0.034, 0.056, 0.064, 0.050, 0.006], 6), schiaccia=(1.0, 1.35, 1.0)), 0.010)
    s.piu(catena(q, *curva([(0.096, -0.034, 0.290), (0.160, -0.040, 0.290), (0.232, 0.002, 0.215), (0.262, 0.060, 0.120)], [0.016, 0.022, 0.020, 0.006], 5)), 0.008)      # l'orlo di sotto dell'occhio
    return s


def _artiglio(p):
    """Una zampa: lo stinco a squame, tre dita davanti e una dietro, ognuna a tre nocche con l'unghia adunca."""
    s = Pezzi(); s.piu(catena(p, *curva([(0, 0.420, -0.060), (0, 0.200, -0.020), (0, 0.030, 0.000)], [0.105, 0.082, 0.098], 5)))
    for y in (0.340, 0.245, 0.150): s.piu(catena(p, [(0, y, -0.040 + (0.34 - y) * 0.13), (0, y - 0.050, -0.036 + (0.34 - y) * 0.13)], [0.112, 0.092]), 0.004)
    for gradi, lungo in ((-34, 0.92), (0, 1.0), (34, 0.92), (180, 0.72)):
        a = np.radians(gradi); f = lambda y, z: (np.sin(a) * z * lungo, y, np.cos(a) * z * lungo)
        s.piu(catena(p, *curva([f(0.030, 0.040), f(0.072, 0.170), f(0.050, 0.300), f(-0.060, 0.390)], [0.070, 0.062, 0.058, 0.050], 5)), 0.024)
        for y, z in ((0.074, 0.165), (0.052, 0.298)): s.piu(ellissoide(p, f(y, z), (0.070, 0.066, 0.070)), 0.012)
        s.piu(catena(p, *curva([f(-0.040, 0.385), f(-0.150, 0.430), f(-0.290, 0.400), f(-0.390, 0.320)], [0.054, 0.046, 0.028, 0.004], 6)), 0.006)
    return s


def testa():
    p, n, c, fac = scolpisci_fine(lambda p: _testa(p).fine(), (-0.34, -0.42, -0.46), (0.34, 0.36, 0.36), 0.0125, triangoli=1700, luce=(0.03, 0.08, 0.17))
    c[:, 0] *= 1.0 - 0.95 * np.clip(np.maximum(-_orbita(specchia(p), 0.016) / 0.018, -_bocca(p, 0.018) / 0.018), 0, 1); return p, n, c, fac


def becco():
    p, n, c, fac = scolpisci_fine(lambda p: _becco(p).fine(), (-0.36, -0.46, -0.06), (0.36, 0.32, 0.66), 0.0105, triangoli=2700, luce=(0.03, 0.08, 0.17)); q = specchia(p)
    gola = np.maximum(ellissoide(p, (0, -0.140, 0.180), (0.074, 0.100, 0.190), giro(0, 22)), p[:, 2] - 0.36); c[:, 0] *= 1.0 - 0.92 * np.clip(np.maximum(-gola / 0.020, -ellissoide(q, (0.070, 0.036, 0.318), (0.030, 0.022, 0.050), giro(1, 14) @ giro(0, -20)) / 0.010), 0, 1); return p, n, c, fac


def testina():
    """La stessa testa, d'un pezzo solo e leggera: sta sui tetti, sulle torri, sulla campana."""
    p, n, c, fac = scolpisci_fine(lambda p: Pezzi().piu(_testa(p).d).piu(_becco(p).d).fine(), (-0.36, -0.46, -0.46), (0.36, 0.36, 0.66), 0.0200, triangoli=480, luce=(0.03, 0.08, 0.17))
    c[:, 0] *= 1.0 - 0.95 * np.clip(np.maximum(-_orbita(specchia(p), 0.020) / 0.024, -_bocca(p) / 0.024), 0, 1); return p, n, c, fac


def artiglio(): return scolpisci_fine(lambda p: _artiglio(p).fine(), (-0.42, -0.46, -0.42), (0.42, 0.56, 0.56), 0.0160, triangoli=950, luce=(0.03, 0.07, 0.14))


# --- l'uovo: largo 0,80, sotto più tondo che sopra. Le crepe partono tutte dal pezzo che è già caduto; sono spezzate, in gradi attorno (0 davanti, 90 a destra) e altezza
CREPE = [([(14, 0.20), (-14, 0.10), (-36, 0.02), (-58, -0.09), (-84, -0.17), (-104, -0.30)], 0.022, 0.005), ([(18, 0.17), (12, 0.06), (30, -0.05), (8, -0.17), (22, -0.27), (12, -0.37)], 0.024, 0.005),
         ([(36, 0.27), (62, 0.20), (92, 0.30), (124, 0.17), (156, 0.26), (188, 0.10), (212, 0.16)], 0.022, 0.006), ([(16, 0.42), (-20, 0.47), (-80, 0.43), (-128, 0.36), (-150, 0.17), (-138, -0.02), (-166, -0.16), (-158, -0.32)], 0.020, 0.005),
         ([(-36, 0.02), (-46, 0.15), (-74, 0.20), (-92, 0.30)], 0.015, 0.004), ([(92, 0.30), (102, 0.10), (86, -0.06), (108, -0.20), (98, -0.33)], 0.018, 0.004), ([(30, -0.05), (52, -0.11), (68, 0.00)], 0.014, 0.004), ([(188, 0.10), (176, -0.05), (194, -0.18), (182, -0.31)], 0.017, 0.004)]


def _guscio(p): return np.where(p[:, 1] < 0.0, ellissoide(p, (0, 0, 0), (0.400, 0.430, 0.400)), ellissoide(p, (0, 0, 0), (0.400, 0.570, 0.400)))


def _sul_guscio(gradi, y):
    a = np.radians(gradi); r = 0.400 * np.sqrt(max(1.0 - (y / (0.570 if y > 0 else 0.430)) ** 2, 0.0)); return np.array([np.sin(a) * r, y, np.cos(a) * r])


def _tratti():
    """Le crepe come segmenti sul guscio, con uno zigzag in più fra una svolta e l'altra."""
    caso = np.random.default_rng(11); fuori = []
    for punti, da, a in CREPE:
        fitti = [punti[0]]
        for (g0, y0), (g1, y1) in zip(punti, punti[1:]):
            m = 0.5 + caso.uniform(-0.12, 0.12); fitti += [(g0 + (g1 - g0) * m + caso.uniform(-5, 5), y0 + (y1 - y0) * m + caso.uniform(-0.028, 0.028)), (g1, y1)]
        for k in range(len(fitti) - 1): fuori.append((_sul_guscio(*fitti[k]), _sul_guscio(*fitti[k + 1]), da + (a - da) * k / (len(fitti) - 1), da + (a - da) * (k + 1) / (len(fitti) - 1)))
    return fuori


TRATTI = _tratti()


def _crepa(p):
    """Quanto manca alla crepa più vicina, misurato sul guscio: così i tagli vanno dritti verso il centro."""
    l = np.maximum(np.linalg.norm(p, axis=1), 1e-6); s = np.sqrt((p[:, 0] ** 2 + p[:, 2] ** 2) / 0.16 + (p[:, 1] / np.where(p[:, 1] < 0, 0.430, 0.570)) ** 2); q = p / np.maximum(s, 1e-6)[:, None]; d = np.full(len(p), 9.0)
    for a, b, ra, rb in TRATTI:
        ab = b - a; t = np.clip(((q - a) @ ab) / (ab @ ab), 0, 1); d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * ab, axis=1) - (ra + (rb - ra) * t))
    o = _sul_guscio(24, 0.29); n = o / np.linalg.norm(o); u = np.cross((0, 1, 0), n); u /= np.linalg.norm(u); v = np.cross(n, u); x = (q - o) @ u; y = (q - o) @ v; buco = np.full(len(p), -9.0)      # il pezzo caduto: cinque lati storti
    for g, k in ((8, 0.098), (74, 0.128), (148, 0.090), (214, 0.112), (292, 0.086)): buco = np.maximum(buco, x * np.cos(np.radians(g)) + y * np.sin(np.radians(g)) - k)
    return np.minimum(d, np.where((q - o) @ n > -0.12, buco, 9.0))


def uovo():
    def f(p): g = _guscio(p); return Pezzi().piu(g).meno(np.maximum(_crepa(p), -(g + 0.085)), 0.004).fine()
    p, n, c, fac = scolpisci_fine(f, (-0.44, -0.47, -0.44), (0.44, 0.61, 0.44), 0.0200, triangoli=2300, luce=(0.02, 0.05, 0.10)); d = _crepa(p)
    c[:, 0] *= 1.0 - 0.62 * np.exp(-np.maximum(d, 0) / 0.026); c[:, 0] *= 1.0 - 0.75 * np.clip(-(_guscio(p) + 0.006) / 0.020, 0, 1); return p, n, c, fac      # la fuliggine attorno alle crepe, e il nero del taglio


FORME = {"testa": testa, "becco": becco, "testina": testina, "artiglio": artiglio, "uovo": uovo}


def main():
    a = argparse.ArgumentParser(); a.add_argument("--solo", default=""); a.add_argument("--foto", default=""); a.add_argument("--viste", default="0:0,38:-6,90:4"); a.add_argument("--lato", type=int, default=360); a.add_argument("--una", default=""); a.add_argument("--tieni", default="")
    o = a.parse_args(); tieni = o.tieni or os.path.join(os.path.expanduser("~"), ".cache", "regni", "fenice_ferro"); os.makedirs(tieni, exist_ok=True)
    if o.una:
        t0 = time.time(); forma = FORME[o.una](); pickle.dump(forma, open(os.path.join(tieni, o.una + ".pkl"), "wb")); p = forma[0]
        print("%-10s %6d vertici %6d triangoli  da %s a %s  %4.0f s" % (o.una, len(p), len(forma[3]), np.round(p.min(0), 2).tolist(), np.round(p.max(0), 2).tolist(), time.time() - t0), flush=True); return
    nomi = [n for n in o.solo.split(",") if n] or list(FORME)
    vivi = [subprocess.Popen([sys.executable, os.path.abspath(__file__), "--una", n, "--tieni", tieni]) for n in nomi]
    if sum(v.wait() != 0 for v in vivi): sys.exit("qualche forma non è riuscita")
    forme = {n: pickle.load(open(os.path.join(tieni, n + ".pkl"), "rb")) for n in nomi}
    if o.foto:                                                                                                                 # testa e becco si guardano insieme: sono una cosa sola
        viste = tuple(tuple(float(k) for k in v.split(":")) for v in o.viste.split(","))
        if "testa" in forme and "becco" in forme:
            (p, n, c, f), (p2, n2, c2, f2) = forme["testa"], forme["becco"]; foto(o.foto, "testa", (np.concatenate([p, p2]), np.concatenate([n, n2]), np.concatenate([c, c2]), np.concatenate([f, f2 + len(p)])), lato=o.lato, viste=viste)
        for n in nomi:
            if n not in ("testa", "becco"): foto(o.foto, n, forme[n], lato=o.lato, viste=viste)
    if not o.solo: scrivi_glb(USCITA, forme); print("scritto", os.path.normpath(USCITA), os.path.getsize(USCITA) // 1024, "KB")


if __name__ == "__main__":
    main()
