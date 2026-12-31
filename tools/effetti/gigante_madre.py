"""La Madre delle Canne Cantanti (liv. 40, Selva; note/mostri.md, Blocco 39): la tigre più antica della Selva è cava. È intrecciata di bambù vivo e di canne vecchissime, e le sue strisce sono fessure: fra
una e l'altra si vede dentro, buio e una luce verde che respira. Le ossa, i gesti e la forma sotto l'intreccio sono quelli della tigre (belve_grandi.tigre, da nuda): le canne ci si posano sopra.

    python3 tools/effetti/giganti.py madre [--foto cartella] [--viste=…] [--posa=attacco:0.5]        scrive godot/modelli/creatura_madre.glb (poi tools/banco/importa.sh)

Le canne, le foglie e le corde non passano dalla griglia (giganti_canne.py); muso, mandibola, zampe, nido, cuccioli e il vuoto dentro sì. Tutto prende i pesi delle ossa dalla pelle vera della tigre.
Materiali: 0 canna viva, 1 canna vecchia, 2 radice lucidata, 3 corda, 4 bronzo, 5 foglia viva, 6 foglia secca, 7 gli occhi, 8 il vuoto, 9 germoglio, 10 muschio, 11 il taglio di una canna, 12 legno
votivo, 13 nastro rosso. Il disegno è di godot/shader/capo_madre.gdshader."""
import functools, os, sys
import numpy as np

import belve, belve_grandi
from belve_rete import unito, Volumi, liscio, presta, vicino
from bestie_glb import Glb
from giganti_canne import V, Fascio, canna, foglia, fascia, cartoccio, fitta, lungo, telaio
from giganti_forme import Massa, fondi, togli, catena, ellissoide, rumore, giro

DA = ('mostri', 'tigre'); FILE = 'creatura_madre'; MODELLI = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'modelli')
VIVA, VECCHIA, RADICE, CORDA, BRONZO, FOGLIA, SECCA, ARDE, VUOTO, GERMOGLIO, MUSCHIO, TAGLIO, LEGNO, ROSSO = range(14)
TINTE = [(0.20, 0.42, 0.16), (0.60, 0.50, 0.28), (0.36, 0.19, 0.11), (0.62, 0.42, 0.22), (0.62, 0.44, 0.18), (0.24, 0.50, 0.16), (0.66, 0.42, 0.16), (1.0, 0.9, 0.4), (0.02, 0.10, 0.05), (0.66, 0.74, 0.44), (0.20, 0.34, 0.10), (0.86, 0.78, 0.56), (0.56, 0.36, 0.20),
         (0.72, 0.10, 0.08), (0.10, 0.55, 0.22)]
ARDE_ = 7


# ------------------------------------------------------------------ la tigre che c'è sotto
@functools.lru_cache(None)
def tigre():
    b = belve.Bestia('tigre', Glb(os.path.join(MODELLI, 'mostri.glb'))); belve_grandi.tigre(b); return b


DI_CHI = {'tronco': ('busto', 'collo', ''), 'busto': ('busto', ''), 'spallaS': ('spallaS', 'gambaS'), 'spallaD': ('spallaD', 'gambaD'), 'cosciaS': ('cosciaS', 'stincoS'), 'cosciaD': ('cosciaD', 'stincoD'), 'testa': ('testa',), 'cavo': ('busto', 'collo', '', 'spallaS', 'gambaS', 'spallaD', 'gambaD', 'cosciaS', 'stincoS', 'cosciaD', 'stincoD', 'piedeS', 'piedeD')}


def sotto(p, chi=None, margine=0.35):
    """Quanto un punto è fuori dalla tigre nuda, o da una sua parte sola."""
    solo = None if chi is None else (lambda v: v.gruppo in DI_CHI[chi]); return tigre().corpo.in_punti(p, margine=margine, solo=solo).astype(float)


def fuori(da, verso, chi, giri=26):
    """Da punti dentro al corpo, lungo una direzione, fino alla pelle: i punti e la normale."""
    da = np.asarray(da, float); verso = unito(np.asarray(verso, float)); t = np.zeros(len(da))
    for _ in range(giri):
        t += np.clip(-sotto(da + verso * t[:, None], chi), -0.02, 0.10) * 0.92
    p = da + verso * t[:, None]; e = 0.012; g = np.stack([sotto(p + V(*(np.eye(3)[i] * e)), chi) - sotto(p - V(*(np.eye(3)[i] * e)), chi) for i in range(3)], 1); return p, unito(g), t


BUSTO = np.array([(-.780, .876, .765), (-.738, .914, .694), (-.660, .952, .622), (-.555, .972, .572), (-.430, .964, .544), (-.290, .938, .524), (-.140, .920, .490), (.040, .920, .442), (.200, .938, .402), (.350, .966, .384), (.490, .990, .392), (.600, .984, .430),
                  (.690, .958, .492), (.760, .914, .572), (.808, .866, .655)])


def mezzo(z):
    return np.interp(z, BUSTO[:, 0], (BUSTO[:, 1] + BUSTO[:, 2]) / 2)


# ------------------------------------------------------------------ il tronco: i cerchi di canne, e le fessure
def _tronco(f):
    """I cerchi del cesto: mazzi di canne che dalla schiena scendono al ventre. In mezzo al fianco le canne di un mazzo si stringono fra loro e lasciano la fessura; in alto e in basso si riaprono e la chiudono:
    così le strisce finiscono a punta, come quelle di una tigre."""
    caso = np.random.default_rng(40); a = np.linspace(6, 172, 20); seno = np.sin(np.radians(a))
    for s in (1, -1):
        z, tagli, alta = 0.58, [], s > 0
        while z > -0.78:                                                                # le strisce: dove, quanto larghe, da che angolo a che angolo, quanto pendono
            alta = not alta if caso.random() < 0.8 else alta; tagli.append((z, caso.uniform(0.076, 0.104) * (0.7 if z > 0.46 or z < -0.66 else 1), caso.uniform(12, 22) if alta else caso.uniform(38, 56), caso.uniform(106, 128) if alta else caso.uniform(146, 164), caso.uniform(-0.035, 0.035))); z -= caso.uniform(0.128, 0.165)
        for (z0, g0, a0, b0, k0), (z1, g1, a1, b1, k1) in zip(tagli[:-1], tagli[1:]):
            largo = z0 - z1; n = int(caso.integers(3, 5)); raggi = np.sort(caso.uniform(0.0120, 0.0225, n))[caso.permutation(n)]; raggi *= largo / (2 * raggi.sum()) * 1.02; dove = (np.cumsum(raggi * 2) - raggi) / (raggi.sum() * 2); vecchia = caso.random(n) < 0.26; su = caso.permutation(n)
            for i in range(n):
                apre = lambda g, da, fino: g * np.sin(np.pi * np.clip((a - da) / (fino - da), 0, 1)) ** 0.75
                alto, basso = z0 - apre(g0, a0, b0) / 2 + k0 * seno, z1 + apre(g1, a1, b1) / 2 + k1 * seno; stretto = np.clip(1.0 - (alto - basso) / largo, 0, 0.8); zz = alto + (basso - alto) * dove[i] - 0.060 * seno ** 1.5 + 0.035 * np.clip((a - 105) / 65, 0, 1)
                da = np.stack([np.zeros(20), mezzo(zz), zz], 1); r = np.radians(a); p, q, _ = fuori(da, np.stack([s * np.sin(r), np.cos(r), 0 * r], 1), 'tronco'); rg = raggi[i]
                p = p + q * (rg * 0.30 + 0.034 * stretto * (su[i] / (n - 1) - 0.35) * 1.5)[:, None]                              # dove si stringono montano una sull'altra
                nascosta = np.minimum(sotto(p + q * rg, 'spallaS' if s > 0 else 'spallaD'), sotto(p + q * rg, 'cosciaS' if s > 0 else 'cosciaD')) < -0.020
                for u, w in _tratti(~nascosta):
                    if w - u >= 3:
                        c, no, ra = fitta(p[u:w], max(4, int((w - u) * 0.60)), q[u:w], np.full(w - u, rg)); canna(f, c, ra, unito(no), VECCHIA if vecchia[i] else VIVA, int(caso.integers(0, 6)), lati=4, arco=220, passo=caso.uniform(0.10, 0.15), sfasa=caso.random() * 3, gruppo='tronco', corpo=unito(no))


def _tratti(vero):
    """Le parti continue di una fila di sì e no: (da, fino a), allargate di uno."""
    k = np.flatnonzero(np.diff(np.concatenate([[False], vero, [False]]).astype(int))); return [(max(0, a - 1), min(len(vero), b + 1)) for a, b in zip(k[::2], k[1::2])]


def _collo(f):
    """Il collo e la groppa, dove né i cerchi né i ventagli arrivano: anelli sotto la gorgiera, e canne ritte che chiudono il cesto dietro, ai lati della coda."""
    caso = np.random.default_rng(71); g = np.linspace(0, 2 * np.pi, 15)
    for i, k in enumerate(np.linspace(0, 1, 7)):
        c = V(0, 0.835 + 0.115 * k, 0.560 + 0.235 * k); asse = unito(V(0, 0.42 + 0.10 * np.sin(i * 2.0), 0.91)[None])[0]; su = unito((V(0, 1, 0) - asse * asse[1])[None])[0]; x = np.cross(su, asse); q = np.sin(g)[:, None] * x + np.cos(g)[:, None] * su
        p, n, _ = fuori(np.tile(c, (15, 1)), q, 'tronco'); r = caso.uniform(0.0150, 0.0200); p = p + n * r * (0.2 + 0.5 * (i % 2)); p[-1] = p[0]; n[-1] = n[0]
        canna(f, p, r, unito(n), VECCHIA if i in (1, 4) else VIVA, i % 6, lati=4, arco=225, passo=0.12, sfasa=caso.random() * 3, gruppo='tronco', corpo=unito(n))
    for s in (1, -1):
        for i, (x, alto, basso) in enumerate(((0.045, 0.790, 0.650), (0.075, 0.868, 0.620), (0.108, 0.868, 0.610), (0.141, 0.862, 0.610), (0.172, 0.850, 0.625))):
            y = np.linspace(alto, basso, 9); x_ = s * (x + 0.012 * np.sin(np.linspace(0, np.pi, 9))); p, n, _ = fuori(np.stack([x_, y, np.full(9, -0.55)], 1), np.tile(V(s * x * 1.4, 0, -1.0), (9, 1)), None); r = caso.uniform(0.0165, 0.0205)
            canna(f, p + n * r * (0.25 + 0.6 * (i % 2)), r, unito(n), VECCHIA if (i + (s > 0)) % 4 == 0 else VIVA, i, lati=4, arco=225, passo=0.12, sfasa=caso.random() * 3, gruppo='tronco', corpo=unito(n))


def _schiena(f):
    """La spina: canne grosse e vecchie, legate, su cui si annodano i cerchi; e quelle che corrono lungo i fianchi, tessute sopra e sotto."""
    caso = np.random.default_rng(7)
    for i, (x, r, da, fino) in enumerate(((0.000, 0.0300, 0.66, -0.745), (0.052, 0.0235, 0.60, -0.70), (-0.050, 0.0250, 0.63, -0.72), (0.095, 0.0160, 0.50, -0.60), (-0.096, 0.0175, 0.47, -0.64))):
        z = np.linspace(da, fino, 13); b = np.stack([np.full(13, x) + 0.007 * np.sin(z * 7 + i * 2), mezzo(z), z], 1); p, q, _ = fuori(b, np.tile(V(0, 1, 0), (13, 1)), 'tronco'); p = p + q * (r * (1.1 if i == 0 else 0.85)); p[-1, 1] -= 0.012
        canna(f, p, r, unito(q), VECCHIA, i, lati=5 if i < 3 else 4, arco=240, passo=0.17 + 0.02 * i, sfasa=caso.random(), gruppo='tronco', corpo=unito(q), capi=(0.5, 0.7))
    for s in (1, -1):
        for k, (a, da, fino, r) in enumerate(((62, 0.42, -0.50, 0.0115), (104, 0.38, -0.44, 0.0130), (142, 0.36, -0.40, 0.0105))):
            z = np.linspace(da, fino, 17); g = np.radians(a + 7 * np.sin(z * 5 + s + k)); p, q, _ = fuori(np.stack([0 * z, mezzo(z), z], 1), np.stack([s * np.sin(g), np.cos(g), 0 * z], 1), 'tronco'); p = p + q * (0.016 + 0.021 * np.sin(z * 2 * np.pi / 0.147 + k * 2.1 + s))[:, None]
            canna(f, p, r, unito(q), VIVA if k != 1 else VECCHIA, 2 + k, lati=4, arco=235, passo=0.14, gruppo='tronco', corpo=unito(q), capi=('punta', 'punta'))
    z = np.linspace(0.36, -0.42, 11)                                                    # e quella sotto il ventre, dove i cerchi finiscono
    for x in (0.0, 0.034, -0.033):
        p, q, _ = fuori(np.stack([np.full(11, x), mezzo(z), z], 1), np.tile(V(0, -1, 0), (11, 1)), 'tronco'); canna(f, p + q * 0.012, 0.0175, unito(q), VECCHIA, 3, lati=4, arco=230, passo=0.16, gruppo='tronco', corpo=unito(q), capi=('punta', 'punta'))


# ------------------------------------------------------------------ le zampe
def _ventaglio(f, chi, s, perno, mezzi, angoli, quanti, gruppo, seme, tagli=(), raggi=(0.0135, 0.0215)):
    """Il muscolo di una spalla o di una coscia: canne che partono tutte dallo stesso punto (l'ascella, l'inguine) e si aprono a ventaglio, girando attorno alla massa fino a dietro di lei: quelle in alto ritte come
    i cerchi del tronco, quelle in basso sdraiate come gli anelli della gamba. `mezzi`: per ogni angolo (gradi dalla verticale, verso l'avanti se positivi) quanto è lontano dal perno il mezzo della massa.
    `tagli`: le fessure, come sulle cosce di una tigre: larghe sull'orlo di fuori, a punta verso il perno (a che angolo, quanto larghe in gradi, da dove a dove)."""
    caso = np.random.default_rng(seme); ga = np.linspace(angoli[0], angoli[1], quanti); q0 = np.linspace(-62, 146, 19)
    for i, g in enumerate(ga):
        g = g + caso.uniform(-0.8, 0.8); psi = q0 if i % 2 == 0 else np.linspace(-34, 146, 17); n = len(psi); a = np.full(n, g); r = np.radians(psi)
        for dove, largo, da, fino in tagli:
            m = largo * 0.5 * np.sin(np.pi * np.clip((psi - da) / (fino - da), 0, 1)) ** 0.8; d = g - dove; a = a + np.sign(d) * m * np.exp(-(d / 15.0) ** 2) * 1.15
        a = a + 9 * np.sin(np.radians(psi + 40)); t = np.radians(a); e = np.stack([0 * t, np.cos(t), np.sin(t)], 1); c = V(*perno) * V(s, 1, 1) + e * np.interp(a, [x for x, _ in mezzi], [x for _, x in mezzi])[:, None]
        p, q, l = fuori(c, s * np.cos(r)[:, None] * V(1, 0, 0) + np.sin(r)[:, None] * e, chi); rg = caso.uniform(*raggi); p = p + q * (rg * (0.25 + 0.60 * (i % 2)) + 0.010 * np.exp(-((psi - 40) / 60) ** 2))[:, None]
        for x, y in _tratti(l > 0.014):
            if y - x >= 5:
                k = np.arange(x, y); c2, no, ra = fitta(p[x:y], max(5, int((y - x) * 0.60)), q[x:y], rg * np.interp(psi[k], [-62, -20, 30, 146], [0.50, 0.78, 1.0, 0.92]))
                canna(f, c2, ra, unito(no), VECCHIA if caso.random() < 0.28 else VIVA, int(caso.integers(0, 6)), lati=4, arco=220, passo=caso.uniform(0.10, 0.14), sfasa=caso.random() * 3, gruppo=gruppo, corpo=unito(no))


def _gamba(f, s, da, a, quante, r_su, r_giu, raggio, gruppo, seme, legami=(0.16, 0.84), sporge=(0.03, 0.10)):
    """L'osso di canne: un mazzo dritto, legato sopra e sotto; ogni canna è alta a modo suo e finisce con un taglio."""
    caso = np.random.default_rng(seme); da, a = V(*da) * V(s, 1, 1), V(*a) * V(s, 1, 1); d = unito((a - da)[None])[0]; x = unito(np.cross(d, V(0, 0, 1) if abs(d[2]) < 0.8 else V(1, 0, 0))[None])[0]; y = np.cross(d, x); l = np.linalg.norm(a - da)
    for i in range(quante):
        g = 2 * np.pi * (i + caso.uniform(-0.16, 0.16)) / quante; fu = np.cos(g) * x + np.sin(g) * y; rg = raggio * caso.uniform(0.84, 1.18); su = caso.uniform(*sporge); t = np.linspace(-su / l, 1.0, 5); k = np.clip(t, 0, 1)
        p = da + d * (t * l)[:, None] + fu * ((r_su + (r_giu - r_su) * k - rg) * (1 + 0.10 * np.sin(np.pi * k)))[:, None]; p = p + fu * (0.10 * su * (t < 0))[:, None]
        canna(f, p, rg * np.linspace(1.0, 0.92, 5), fu, VECCHIA if i % 3 == 0 else VIVA, int(caso.integers(0, 6)), lati=5, arco=250, passo=caso.uniform(0.085, 0.13), sfasa=caso.random() * 2, gruppo=gruppo, corpo=fu, capi=(0.9, None))
    for k in legami:
        for w in (-0.014, 0.014):
            g = np.linspace(0, 2 * np.pi, 11, endpoint=False); n = np.cos(g)[:, None] * x + np.sin(g)[:, None] * y; c = da + d * (k * l + w) + n * (r_su + (r_giu - r_su) * k + 0.004); fascia(f, c, n, 0.026, 0.008, CORDA, int(caso.integers(0, 3)), gruppo)


def _zampe(f):
    for s in (1, -1):
        L = 'S' if s > 0 else 'D'; m = V(s, 1, 1)
        _ventaglio(f, 'spalla' + L, s, (0.118, 0.505, 0.425), ((-15, 0.20), (0, 0.20), (45, 0.19), (90, 0.130), (130, 0.115)), (-12, 128), 20, 'spalla' + L, 11 + s, tagli=((14, 11, -10, 150), (52, 13, 10, 160), (92, 11, -20, 150)))
        _ventaglio(f, 'coscia' + L, s, (0.112, 0.560, -0.365), ((-128, 0.120), (-90, 0.165), (-45, 0.240), (0, 0.20), (15, 0.19)), (12, -128), 24, 'coscia' + L, 31 + s, tagli=((-10, 9, -10, 150), (-40, 11, 5, 165), (-72, 12, -5, 165), (-104, 10, -20, 160)))
        _gamba(f, s, (0.138, 0.455, 0.566), (0.131, 0.120, 0.603), 6, 0.082, 0.062, 0.0265, 'gamba' + L, 51 + s)
        _gamba(f, s, (0.142, 0.490, -0.480), (0.132, 0.235, -0.700), 6, 0.078, 0.052, 0.0240, 'stinco' + L, 61 + s)
        _gamba(f, s, (0.131, 0.250, -0.712), (0.139, 0.060, -0.668), 5, 0.052, 0.056, 0.0230, 'piedi' + L, 71 + s, legami=(0.30,), sporge=(0.01, 0.04))


# ------------------------------------------------------------------ quello che si scolpisce: il vuoto, le zampe di radice, il muso, il nido
NIDO = V(0, 0.690, 0.715)                                                               # il nido nel petto: il centro della sua bocca sta un poco più avanti


def _vuoto(p):
    """La superficie buia che si vede fra una canna e l'altra: la tigre, più magra di tre dita. La luce in fondo la disegna la pelle."""
    s = Massa(p); d = np.minimum(sotto(p, 'cavo', 0.2) + 0.036, 9); s.piu(d, 0, VUOTO); s.meno(np.linalg.norm((p - NIDO - V(0, 0, 0.03)) / V(0.125, 0.140, 0.120), axis=1) * 0.12 - 0.12, 0.01); s.meno(p[:, 1] - 0.075, 0); return s.chiudi()


def _rizoma(p, punti, raggi, giri=0.021, fondo=0.0032):
    """Una radice di bambù: nocche una dietro l'altra, con gli anelli delle vecchie guaine."""
    P, r = fitta(np.array(punti, float), 9, np.array(raggi, float)); d = catena(p, P, r, 0.004); l = lungo(P); v = P[1:] - P[:-1]; vv = (v * v).sum(1); m = np.full(len(p), 9.0); s = np.zeros(len(p))
    for i in range(len(v)):                                                             # quanto si è lungo la radice, per gli anelli
        t = np.clip((p - P[i]) @ v[i] / vv[i], 0, 1); q = np.linalg.norm(p - P[i] - t[:, None] * v[i], axis=1); su = q < m; m = np.where(su, q, m); s = np.where(su, l[i] + t * np.sqrt(vv[i]), s)
    x = (s / giri) % 1.0; return d + fondo * (np.where(x < 0.22, 1 - x / 0.22, (x - 0.22) / 0.78) - 0.45)


def _zampa(p, c, k, polso, dita, quante=4):
    """Il piede: un nodo di radici che si apre in quattro dita, ognuna un rizoma con le sue nocche; sotto, il cuscinetto; attorno, le radichette che cercano la terra."""
    s = Massa(p); c = V(*c); polso = V(*polso)
    s.piu(ellissoide(p, tuple(polso + V(0, -0.012, 0.004)), tuple(V(0.066, 0.058, 0.066) * k)) + 0.004 * np.cos(p[:, 1] * 300), 0, RADICE); s.piu(ellissoide(p, tuple(c + V(0, 0.030, -0.012) * k), tuple(V(0.086, 0.031, 0.060) * k)), 0.018, RADICE)
    for i, (x, z, alta) in enumerate(dita):
        t = c + V(x * k, 0, z * k); m = polso * 0.45 + t * 0.55; s.piu(_rizoma(p, [polso + V(x * 0.35 * k, -0.004, 0.022 * k), V(m[0], 0.082 * k + alta, m[2] + 0.012 * k), V(t[0], 0.054 * k + alta * 0.5, t[2] - 0.016 * k), V(t[0] + x * 0.10 * k, 0.026 * k, t[2] + 0.020 * k)], V(0.030, 0.036, 0.0345, 0.0235) * k), 0.006, RADICE)
    for a, l in ((58, 0.075), (100, 0.090), (148, 0.080), (-62, 0.080), (-104, 0.085), (-150, 0.075)):       # le radichette
        r = np.radians(a); u = V(np.sin(r), 0, np.cos(r)); b = polso + u * 0.040 * k; s.piu(catena(p, *fitta(np.array([b + V(0, 0.020, 0), b + u * l * 0.45 * k + V(0, -0.028, 0), c * V(1, 0, 1) + u * (0.062 + l * 0.5) * k + V(0, 0.010, 0)]), 6, np.array([0.015, 0.0125, 0.0055]) * k), 0.002), 0.010, RADICE)
    v = np.clip(np.linalg.norm(p - c - V(0, 0.04, 0), axis=1) / (0.12 * k), 0, 1); s.smalto(0.009 * np.clip((rumore(p, 26, 3) - 0.50) * 5, 0, 1) * np.clip((p[:, 1] - 0.058 * k) / 0.02, 0, 1) * (1 - 0.4 * v), MUSCHIO); s.d = np.maximum(s.d, 0.002 - p[:, 1]); return s.chiudi()


DITA = ((-0.080, 0.060, 0.000), (-0.029, 0.096, 0.004), (0.027, 0.094, 0.005), (0.078, 0.056, 0.000))
DAVANTI = dict(c=(0.142, 0.0, 0.662), k=1.0, polso=(0.131, 0.128, 0.606), dita=DITA); DIETRO = dict(c=(0.142, 0.0, -0.634), k=0.90, polso=(0.137, 0.082, -0.668), dita=DITA)


def _specchio(p):
    return p * V(-1, 1, 1)


def _in_testa(p):
    """Dal mondo allo spazio della testa (muso verso +z, origine sull'osso)."""
    L = tigre().testa; return L.raddrizza((p - L.o) @ L.R / L.k)


#                 punti, a occhio, nello spazio della testa (poi si posano sul muso della tigre); quanto è grossa; quanto sporge
RADICI = [        # davanti, dal naso alla nuca
    ([(.011, .050, .316), (.013, .066, .275), (.014, .090, .215), (.017, .112, .150), (.024, .132, .085), (.040, .142, .020), (.052, .150, -.050)], [.0110, .0125, .0135, .0145, .0135, .0110, .0050], .6),
    ([(.024, .046, .300), (.030, .070, .250), (.040, .088, .216), (.064, .099, .180), (.094, .095, .135), (.124, .092, .070), (.156, .104, .000), (.190, .134, -.055)], [.0075, .0100, .0150, .0180, .0160, .0130, .0100, .0035], .9),
    ([(.044, .112, .150), (.050, .128, .095), (.066, .138, .040), (.074, .158, -.020), (.078, .190, -.070)], [.0070, .0110, .0120, .0095, .0030], .7),
    ([(.027, .030, .292), (.040, .028, .252), (.062, .029, .210), (.090, .038, .165), (.118, .042, .105), (.150, .040, .030), (.186, .046, -.030)], [.0085, .0115, .0130, .0135, .0125, .0100, .0035], .8),
    ([(.066, .062, .160), (.090, .066, .132), (.114, .068, .085), (.138, .070, .025), (.166, .074, -.030)], [.0060, .0095, .0105, .0085, .0030], .5),
    ([(.054, -.002, .262), (.078, .006, .205), (.106, .008, .145), (.128, .006, .080), (.154, -.008, .010), (.184, -.026, -.050)], [.0090, .0125, .0135, .0130, .0105, .0035], .8),
    ([(.060, -.030, .240), (.080, -.026, .190), (.104, -.026, .130), (.120, -.034, .070), (.140, -.058, .008), (.160, -.090, -.040)], [.0085, .0110, .0125, .0120, .0095, .0030], .7),
    ([(.000, -.013, .325), (.013, -.030, .318), (.031, -.045, .303), (.049, -.055, .274), (.058, -.062, .234), (.068, -.066, .190), (.082, -.062, .140), (.098, -.064, .085), (.112, -.090, .030)], [.0085, .0100, .0115, .0120, .0118, .0115, .0110, .0095, .0040], .6),
    ([(.000, .053, .3165), (.000, .082, .262), (.000, .104, .208), (.000, .124, .152), (.000, .137, .100), (.006, .144, .060), (.017, .146, .040), (.024, .145, .055), (.020, .143, .068)], [.0120, .0125, .0120, .0125, .0120, .0100, .0085, .0070, .0045], .55),
    ([(.030, .110, .170), (.034, .124, .120), (.046, .136, .068), (.058, .144, .010), (.064, .158, -.050)], [.0050, .0085, .0095, .0085, .0030], .5),
    ([(.044, .038, .258), (.060, .044, .222), (.080, .054, .180), (.104, .056, .128), (.128, .055, .062), (.150, .058, .000)], [.0040, .0065, .0080, .0085, .0075, .0025], .4),
    ([(.052, .013, .262), (.072, .020, .215), (.098, .024, .158), (.122, .024, .096), (.146, .016, .030), (.168, .008, -.030)], [.0040, .0070, .0085, .0088, .0072, .0025], .4),
    ([(.062, -.016, .242), (.084, -.010, .188), (.108, -.010, .128), (.126, -.016, .066), (.146, -.034, .006)], [.0045, .0075, .0088, .0082, .0028], .4),
    ([(.066, -.046, .222), (.082, -.044, .172), (.098, -.046, .118), (.112, -.054, .062), (.126, -.076, .012)], [.0050, .0080, .0085, .0078, .0028], .4),
    ([(.070, .114, .120), (.088, .116, .074), (.104, .110, .030), (.120, .118, -.030)], [.0045, .0085, .0080, .0028], .4),
    ([(.028, .014, .305), (.044, .012, .292), (.058, .000, .282), (.062, -.018, .278), (.052, -.034, .284), (.036, -.036, .300), (.026, -.022, .310), (.030, -.008, .312), (.042, -.006, .305), (.046, -.016, .300)], [.0060, .0085, .0095, .0098, .0095, .0088, .0080, .0072, .0064, .0050], .7),
]


@functools.lru_cache(None)
def _muso():
    """Le radici già posate: (punti, raggi) nello spazio della testa; e l'occhio (dove, i tre assi)."""
    b = tigre(); L = b.testa; esce = []
    for punti, raggi, alza in RADICI:
        p, r = fitta(np.array(punti), 3 * len(punti), np.array(raggi)); q, _ = L.su(b.corpo, p, r * alza); fuori_ = np.clip(-(p[:, 2] - 0.02) / 0.05, 0, 1)[:, None]; q = q * (1 - fuori_) + p * fuori_; q[:, 0] = np.maximum(q[:, 0], 0.0); esce.append((q, r))      # (le punte dietro escono libere nell'aria)
    e, _ = L.su(b.corpo, [(.056, .066, .188)]); e = e[0]; n = unito(V(.46, .20, .87)[None])[0]; lu = unito(np.cross(n, np.cross(V(.80, .36, -.50), n))[None])[0]; al = np.cross(n, lu); al = al * np.sign(al[1]); return esce, (e, n, lu, al)


def _maschera(p):
    """Il muso: un intreccio di radici lucidate dal tempo. Fra l'una e l'altra si vede dentro; gli occhi sono quello che c'è dentro."""
    q = _in_testa(p); k = tigre().testa.k; s = Massa(p); a = np.abs(q) * V(1, 0, 0) + q * V(0, 1, 1); fili, (e, n, lu, al) = _muso(); base = np.maximum(sotto(p, 'testa', 0.12), 0.05 * k - np.linalg.norm(a - V(.116, .156, .016), axis=1) * k); muso = (q[:, 2] > 0.236 + 0.35 * np.clip(q[:, 1] - 0.03, 0, 1)) & (q[:, 1] > -0.058); s.piu(base + np.where(muso, 0.0050, 0.0135), 0, np.where(muso, RADICE, VUOTO), 14)
    for i, (P, r) in enumerate(fili):
        s.piu(catena(a, P, r, 0.0015) * k, 0.0022, RADICE, i)
    s.piu(np.minimum(ellissoide(a, (0, .0375, .3140), (.0330, .0145, .0165)), ellissoide(a, (0, .0235, .3185), (.0175, .0180, .0125))) * k, 0.006, RADICE, 12)
    s.meno(ellissoide(a, (.0175, .0275, .3310), (.0074, .0068, .0130), giro(1, 20)) * k, 0.002, VUOTO)
    w, h = .0225, .0138; sul = lambda t: e + lu * (np.array(t)[:, :1] * w) + al * (np.array(t)[:, 1:] * h) - n * (.0010 + .0048 * (np.array(t)[:, :1] ** 2))
    s.meno((np.linalg.norm((a - e - n * .002) @ np.stack([lu, al, n], 1) / V(w * 1.18, h * 1.10, .016), axis=1) - 1) * .012 * k, 0.003, RADICE); s.piu(ellissoide(a, tuple(e - n * .0135), (.0205, .0205, .0205)) * k, 0, ARDE)
    for t, r in (([(-1.75, -.95), (-1.0, .10), (-.30, .72), (.45, .88), (1.35, .40), (2.2, .55)], [.0030, .0050, .0060, .0062, .0052, .0020]), ([(-1.75, -.95), (-.80, -.90), (.05, -1.02), (.68, -.72), (1.35, .40)], [.0030, .0044, .0046, .0044, .0040])):
        P, r2 = fitta(sul(t), 14, np.array(r)); s.piu(catena(a, P, r2, 0.001) * k, 0.0015, RADICE, 13)
    d = np.linalg.norm(q - V(0.040, 0.120, 0.12), axis=1); s.smalto((s.m != VUOTO) * 0.0065 * np.clip((rumore(p, 30, 8) - 0.52) * 5, 0, 1) * np.clip((q[:, 1] - 0.10) / 0.02, 0, 1) * np.clip((0.12 - q[:, 2]) / 0.06, 0, 1), MUSCHIO); return s.chiudi()


MASCELLA = [([(.000, -.106, .284), (.022, -.104, .272), (.040, -.100, .235), (.052, -.104, .180), (.062, -.104, .120), (.076, -.088, .060), (.098, -.070, .010)], [.0120, .0125, .0125, .0125, .0125, .0110, .0045]),
            ([(.000, -.082, .300), (.019, -.077, .293), (.036, -.077, .262), (.046, -.082, .215), (.056, -.086, .165), (.064, -.078, .105)], [.0095, .0100, .0100, .0098, .0095, .0060]),
            ([(.012, -.122, .262), (.024, -.124, .210), (.034, -.126, .150), (.046, -.120, .080)], [.0090, .0115, .0110, .0050])]


def _mandibola(p):
    q = _in_testa(p); k = tigre().testa.k; a = np.abs(q) * V(1, 0, 0) + q * V(0, 1, 1); s = Massa(p); s.piu(tigre().bocca.in_punti(p, margine=0.10).astype(float) + 0.010, 0, VUOTO)
    for i, (P, r) in enumerate(MASCELLA):
        s.piu(catena(a, *fitta(np.array(P), 16, np.array(r)), 0.0015) * k, 0.0022, RADICE, i + 1)
    s.piu(ellissoide(a, (0, -.094, .284), (.030, .022, .020)) * k, 0.006, RADICE, 9); return s.chiudi()


# ------------------------------------------------------------------ il nido
def _nido(p):
    """La bocca del nido: una ghirlanda di ramoscelli attorcigliati nel petto, e il letto di foglie dove dormono i germogli."""
    s = Massa(p); q = (p - NIDO) @ giro(0, 12); a = np.arctan2(q[:, 0] / 0.108, q[:, 1] / 0.122); ro = np.hypot(q[:, 0] / 0.108, q[:, 1] / 0.122); r = (ro - 1) * 0.114; z = q[:, 2] - 0.070 - 0.012 * np.cos(2 * a)
    for i, (n, g, b, w) in enumerate(((3, 0.0, 0.0145, 0.0135), (3, 2.1, 0.0145, 0.0125), (3, 4.2, 0.0150, 0.0115), (5, 1.0, 0.0230, 0.0070), (5, 3.6, 0.0230, 0.0065))):
        f = n * a + g; s.piu(np.hypot(r - b * np.cos(f), z - b * np.sin(f)) - w, 0.0015, RADICE if i % 2 else VECCHIA, i)
    letto = np.maximum(np.linalg.norm(q / V(0.118, 0.132, 0.120), axis=1) * 0.118 - 0.118, -(np.linalg.norm((q - V(0, 0.030, 0.030)) / V(0.108, 0.116, 0.120), axis=1) * 0.108 - 0.108)); letto = np.maximum(letto, q[:, 2] - 0.066); s.piu(letto + 0.0050 * np.cos(q[:, 0] * 150 + 40 * q[:, 1]) * np.cos(q[:, 2] * 170), 0, SECCA, 2); return s.chiudi()


CUCCIOLI = ((-0.040, -0.052, 0.020, 0.046, 20, 0), (0.042, -0.050, 0.030, 0.043, 165, 1), (0.004, -0.006, -0.002, 0.040, 100, 2))       # dove (nel nido), quanto grande, da che parte dorme, tinta


def _cuccioli(p):
    """Tre germogli arrotolati come cuccioli: la testa con due foglioline per orecchie appoggiata sulla coda."""
    s = Massa(p); q = (p - NIDO) @ giro(0, 12)
    for x, y, z, g, gira, t in CUCCIOLI:
        w = (q - V(x, y, z)) @ giro(1, gira) / g; a = np.linspace(-0.35, 5.0, 22); R = np.interp(a, [-0.35, 0.6, 5.0], [0.60, 0.66, 0.74]); P = np.stack([np.sin(a) * R, -0.30 + 0.0 * a + 0.16 * np.exp(-((a + 0.2) / 0.5) ** 2), np.cos(a) * R], 1); r = np.interp(a, [-0.35, 0.1, 0.55, 1.2, 2.4, 3.6, 5.0], [0.34, 0.37, 0.30, 0.44, 0.46, 0.30, 0.10])
        d = catena(w, P, r, 0.05); d = np.minimum(d, ellissoide(w, (P[0, 0] - 0.05, P[0, 1] - 0.10, P[0, 2] + 0.06), (0.17, 0.13, 0.17)))
        for o in (1, -1):
            d = fondi(d, ellissoide(w, (P[1, 0] + 0.08, P[1, 1] + 0.36, P[1, 2] + 0.20 * o), (0.055, 0.19, 0.095), giro(0, 16 * o) @ giro(2, -14)), 0.04)
        d = d + 0.012 * np.cos(np.arctan2(w[:, 0], w[:, 2]) * 13); s.piu(d * g * 0.9, 0, GERMOGLIO, 4 + t)
    return s.chiudi()


# ------------------------------------------------------------------ il resto delle canne e delle foglie
def _muso_canne(f):
    """Zanne di canna tagliata di sbieco, baffi di stelo, orecchie di guaina arrotolata."""
    L = tigre().testa; caso = np.random.default_rng(3); k = L.k
    def due(punti, r, capo, osso, mat=TAGLIO, parte=0, lati=7, n=5):
        for s in (1, -1):
            p, ra = fitta(np.array(punti) * V(s, 1, 1), n, np.interp(np.linspace(0, 1, len(punti)), [0, 1], r)); canna(f, L(p), ra * k, L.verso(V(s * 0.5, 0, 1.0)), mat, parte, lati=lati, passo=0.05, gruppo=osso, capi=(None, capo), cavo=0.55)
    due([(.0310, -.006, .281), (.0345, -.046, .291), (.0350, -.078, .289), (.0335, -.106, .279)], (.0138, .0092), 2.4, 'head'); due([(.0225, -.088, .276), (.0245, -.056, .287), (.0250, -.030, .287), (.0240, -.004, .280)], (.0108, .0070), 2.4, 'jaw')
    for x, z, giu in ((.0070, .3010, -.052), (.0185, .2970, -.056)):
        due([(x, -.012, z - .004), (x, giu, z)], (.0056, .0048), 1.2, 'head', lati=5, n=2)
    for x, z in ((.0065, .2900), (.0160, .2870)):
        due([(x, -.082, z - .002), (x, -.052, z + .001)], (.0050, .0042), 1.2, 'jaw', lati=5, n=2)
    for x, z, giu, r in ((.0420, .240, -.066, .0095), (.0470, .200, -.078, .0120), (.0520, .160, -.072, .0105)):
        due([(x, -.016, z), (x, giu, z - .002)], (r, r * 0.85), 1.5, 'head', lati=6, n=2)
    for x, z, su, r in ((.0320, .226, -.046, .0090), (.0370, .186, -.040, .0110)):
        due([(x, -.090, z), (x, su, z - .002)], (r, r * 0.85), 1.5, 'jaw', lati=6, n=2)
    for (x, y, z), (a, su), l in (((.058, -.004, .296), (60, 10), .24), ((.063, -.012, .289), (71, 0), .29), ((.065, -.021, .282), (80, -11), .27), ((.060, -.030, .279), (87, -23), .20), ((.054, .104, .182), (42, 56), .13)):
        d = V(np.sin(np.radians(a)) * np.cos(np.radians(su)), np.sin(np.radians(su)), np.cos(np.radians(a)) * np.cos(np.radians(su)))
        for s in (1, -1):
            u = l * caso.uniform(0.85, 1.12); p = np.array([V(x, y, z) - d * .012 + (d * t + V(.16, -.30, -1.0) * .50 * t * t) * u for t in (0, .25, .5, .75, 1.0)]) * V(s, 1, 1); canna(f, L(p), np.array([.0030, .0026, .0021, .0015, .0004]) * k, (0, 1, 0), VECCHIA, 1, lati=4, passo=0.06, gruppo='head')
    for s in (1, -1):                                                                   # le orecchie: due guaine secche arrotolate a cartoccio, una dentro l'altra
        m = V(s, 1, 1); c = V(.100, .118, .010); su = unito(V(.50, .86, -.16)[None])[0]; n2 = unito(V(.36, .10, .93)[None])[0]
        for lu, ra, mat, parte, giro_ in ((.120, .046, GERMOGLIO, 1, 0.0), (.094, .034, GERMOGLIO, 2, 0.010)):
            cartoccio(f, L((c + n2 * giro_) * m), L.verso(su * m), L.verso(n2 * m), lu * k, ra * k, mat, parte, 'head', luce=0.9)


def _gorgiera(f):
    """La gorgiera di foglie secche: quattro giri, quelli vicino al muso corti e dritti, quelli di fuori lunghi, che ricadono sulle spalle e sul petto e incorniciano il nido."""
    caso = np.random.default_rng(17); asse = unito(V(0, 0.42, 0.91)[None])[0]; su = unito((V(0, 1, 0) - asse * asse[1])[None])[0]; x = np.cross(su, asse)
    for giro_, (c, rx, ry, n, lunga, larga, apre, w) in enumerate(((V(0, 0.985, 0.860), 0.158, 0.150, 19, 0.200, 0.046, 0.95, 0.75), (V(0, 0.965, 0.800), 0.180, 0.180, 23, 0.275, 0.054, 0.70, 0.45), (V(0, 0.935, 0.740), 0.196, 0.215, 25, 0.340, 0.058, 0.48, 0.15), (V(0, 0.905, 0.680), 0.200, 0.232, 22, 0.330, 0.054, 0.30, 0.0))):
        for i in range(n):
            a = 2 * np.pi * (i + caso.uniform(-0.28, 0.28)) / n + giro_ * 0.4; fu = np.sin(a) * x + np.cos(a) * su; b = c + np.sin(a) * x * rx + np.cos(a) * su * ry; giu = 0.5 - 0.5 * np.cos(a)                  # giu: 1 sotto la gola
            if giro_ >= 1 and giu > 0.93 - 0.02 * giro_ and giro_ < 3:                  # davanti al nido le foglie si aprono
                fu = fu + x * np.sign(np.sin(a) + 1e-3) * 0.8
            d = unito((fu * apre - asse * (1 - apre * 0.55) + V(0, -0.35 * giu, 0.55 * giu))[None])[0]; l = lunga * caso.uniform(0.78, 1.18) * (1 - 0.12 * giu)
            foglia(f, b, d, unito((fu + asse * 0.35)[None])[0], l, larga * caso.uniform(0.8, 1.2), cade=caso.uniform(0.15, 0.55) + 0.25 * giro_ / 3, torce=caso.uniform(-38, 38), mat=SECCA, parte=int(caso.integers(0, 6)), passi=5, piega=caso.uniform(0.22, 0.42), gruppo='head/neck/%.2f' % w, arriccia=caso.uniform(0.0, 0.8), luce=0.62 + 0.38 * (1 - giro_ / 5))


#          x      z     alta  raggio pende(x, z) che (0 viva, 1 vecchia, 2 spezzata, 3 germoglio)
CANNETO = ((0.030, 0.360, 0.62, 0.0190, 0.16, 0.10, 0), (-0.062, 0.300, 0.78, 0.0215, -0.22, 0.02, 0), (0.092, 0.250, 0.50, 0.0150, 0.34, 0.04, 1), (-0.015, 0.215, 1.02, 0.0240, -0.05, -0.06, 0), (0.066, 0.150, 0.86, 0.0210, 0.20, -0.08, 0), (-0.105, 0.150, 0.55, 0.0165, -0.40, -0.02, 0),
           (0.012, 0.085, 1.16, 0.0260, 0.06, -0.12, 0), (-0.070, 0.040, 0.44, 0.0235, -0.20, -0.10, 2), (0.112, 0.030, 0.66, 0.0180, 0.42, -0.12, 0), (-0.026, -0.030, 0.96, 0.0225, -0.12, -0.18, 1), (0.058, -0.085, 1.04, 0.0235, 0.14, -0.22, 0), (-0.108, -0.090, 0.72, 0.0190, -0.38, -0.20, 0),
           (0.000, -0.165, 0.80, 0.0205, 0.02, -0.28, 0), (0.100, -0.205, 0.40, 0.0220, 0.30, -0.24, 2), (-0.062, -0.235, 0.88, 0.0215, -0.20, -0.32, 0), (0.044, -0.320, 0.70, 0.0190, 0.14, -0.40, 0), (-0.018, -0.400, 0.52, 0.0175, -0.06, -0.48, 1), (-0.100, -0.330, 0.42, 0.0150, -0.36, -0.36, 0),
           (0.030, 0.290, 0.17, 0.0300, 0.10, 0.10, 3), (-0.040, 0.120, 0.21, 0.0320, -0.10, 0.02, 3), (0.080, -0.030, 0.15, 0.0280, 0.24, -0.04, 3), (-0.034, -0.150, 0.18, 0.0300, -0.12, -0.12, 3), (0.024, -0.250, 0.14, 0.0260, 0.10, -0.18, 3))


def _sul_dorso(x, z):
    p, q, _ = fuori([(x, mezzo(z), z)], [(0, 1, 0)], 'tronco'); return p[0], q[0]


def _canneto(f):
    """Il canneto che le cresce sulla schiena: canne vive che si piegano in cima sotto le foglie, vecchie, spezzate, e i germogli che spuntano."""
    caso = np.random.default_rng(23)
    for i, (x, z, alta, r, px, pz, che) in enumerate(CANNETO):
        b, _ = _sul_dorso(x, z); d = unito(V(px, 1.0, pz)[None])[0]; b = b - d * 0.02
        if che == 3:                                                                    # il germoglio: un cono di guaine una sull'altra
            t = np.linspace(0, 1, 9); canna(f, b + d * (t * alta)[:, None], r * np.array([0.80, 0.98, 0.90, 0.92, 0.76, 0.76, 0.54, 0.46, 0.06]), (0, 0, 1), GERMOGLIO, 1 + i % 2, lati=7, passo=alta / 4, gruppo='canneto', radice=b, capi=(None, None)); continue
        t = np.linspace(0, 1, 9); fuori_ = unito(V(px, 0, pz + 1e-3)[None])[0]; curva_ = (0.24 if che == 0 else 0.07) * alta; p = b + d * (t * alta)[:, None] + (fuori_ * curva_)[None] * (t[:, None] ** 2.4) - V(0, curva_ * 0.55, 0)[None] * (t[:, None] ** 3.4)
        ra = r * np.interp(t, [0, 0.1, 1], [1.06, 1.0, 0.80 if che == 2 else (0.62 if che == 1 else 0.30)]); mat = VIVA if che == 0 else VECCHIA; canna(f, p, ra, fuori_, mat, int(caso.integers(0, 6)), lati=6 if r > 0.018 else 5, passo=0.115 + r, sfasa=0.2, gruppo='canneto', radice=b, capi=(None, {0: 'punta', 1: 1.0, 2: 1.9}[che]), nodi=0.14 if r > 0.018 else 0.0)
        if che == 2:                                                                    # la spaccatura: due schegge lunghe
            for g in (0.6, 2.9):
                u = unito((fuori_ * np.cos(g) + np.cross(d, fuori_) * np.sin(g))[None])[0]; foglia(f, p[-1] + u * r * 0.7 - d * 0.02, d + u * 0.12, u, 0.09, 0.022, cade=-0.05, mat=VECCHIA, parte=1, passi=2, piega=0.2, gruppo='canneto', pesi=b)
        P2, = fitta(p, 40); l2 = lungo(P2) / lungo(P2)[-1]
        for quota in ((0.46, 0.60, 0.72, 0.84, 0.97) if che == 0 else ((0.70,) if che == 1 else (0.5,))):
            if alta < 0.6 and quota < 0.6:
                continue
            k = int(np.searchsorted(l2, quota)); k = min(k, 39); g0 = caso.uniform(0, 6.28); dd = unito((P2[min(k + 1, 39)] - P2[max(k - 1, 0)])[None])[0]; ramo = unito((np.cos(g0) * V(1, 0, 0) + np.sin(g0) * V(0, 0, 1) + fuori_ * 0.5 + dd * 0.5)[None])[0]; m = 0.085 * (1.2 - 0.6 * quota) * (0.7 + alta * 0.4)
            if quota < 0.95:
                canna(f, np.array([P2[k], P2[k] + ramo * m * 0.55 + dd * 0.012, P2[k] + ramo * m]), [r * 0.26, r * 0.20, r * 0.12], (0, 1, 0), mat, 2, lati=3, passo=0.04, gruppo='canneto', radice=b); q = P2[k] + ramo * m
            else:
                q = P2[-1]; ramo = unito((dd + fuori_ * 0.4)[None])[0]
            for j in range(4 if quota < 0.95 else 6):                                   # il ciuffo: le foglie pendono dalla punta del rametto
                h = g0 + (j - 1.5) * 1.05 + caso.uniform(-0.3, 0.3); u = unito((ramo * 0.9 + 0.75 * (np.cos(h) * V(1, 0, 0) + np.sin(h) * V(0, 0, 1)) + V(0, 0.12, 0))[None])[0]
                foglia(f, q, u, (0, 1, 0), 0.150 * caso.uniform(0.75, 1.25), 0.0270 * caso.uniform(0.85, 1.15), cade=caso.uniform(0.7, 1.25), torce=caso.uniform(-30, 30), mat=FOGLIA if che == 0 else SECCA, parte=int(caso.integers(0, 6)), passi=4, piega=0.28, gruppo='canneto', pesi=b, luce=caso.uniform(0.8, 1.0), leggera=True)


CODA = np.array([(0, .868, -.690), (0, .820, -.840), (0, .690, -1.080), (0, .565, -1.330), (0, .498, -1.520), (0, .515, -1.660), (0, .610, -1.755), (0, .700, -1.785)])


def _coda(f):
    """La coda: tre canne giovani attorcigliate e legate; in fondo un ciuffo di canne tagliate, coi fori: fischiano quando la muove."""
    caso = np.random.default_rng(5); c, = fitta(CODA, 22); l = lungo(c); tg, n, b = telaio(c, V(1, 0, 0)); u = l / l[-1]
    for i in range(3):
        a = 2 * np.pi * i / 3 + u * 2 * np.pi * 2.1; q = np.interp(u, [0, 0.08, 0.7, 1], [0.040, 0.030, 0.024, 0.018]); p = c + (np.cos(a)[:, None] * n + np.sin(a)[:, None] * b) * q[:, None]; fu = unito(p - c); canna(f, p, np.interp(u, [0, 0.1, 1], [0.034, 0.029, 0.020]), fu, VIVA if i else VECCHIA, i, lati=5, arco=270, passo=0.12, sfasa=i * 0.33, gruppo='coda', corpo=fu)
    for k in (0.06, 0.30, 0.54, 0.76, 0.90, 0.94):
        i = int(round(k * 21)); g = np.linspace(0, 2 * np.pi, 9, endpoint=False); no = np.cos(g)[:, None] * n[i] + np.sin(g)[:, None] * b[i]; fascia(f, c[i] + no * np.interp(k, [0, 0.1, 1], [0.074, 0.058, 0.041]), no, 0.026, 0.007, CORDA, 1, 'coda')
    fine, d = c[-3], unito((c[-1] - c[-4])[None])[0]; x = V(1, 0, 0); y = np.cross(d, x)
    for i in range(13):
        a = 2 * np.pi * i * 0.381966; q = np.sqrt((i + 0.3) / 13); u2 = np.cos(a) * x + np.sin(a) * y; b0 = fine + u2 * 0.030 * q; dd = unito((d + u2 * (0.10 + 0.52 * q))[None])[0]; lu = (0.36 - 0.16 * q) * caso.uniform(0.82, 1.12); r = caso.uniform(0.0105, 0.0165)
        canna(f, np.array([b0, b0 + dd * lu * 0.5, b0 + dd * lu + V(0, -0.010, 0)]), [r, r * 1.02, r], u2, (VIVA, VECCHIA, VECCHIA)[i % 3], 6 + i % 2, lati=5, passo=lu * 0.48, sfasa=0.1, gruppo='tail2', capi=(None, 1.6))          # parte 6 e 7: coi fori
    for i in range(7):
        a = i * 0.9 + 0.3; u2 = np.cos(a) * x + np.sin(a) * y; foglia(f, fine + u2 * 0.03, d * 0.7 + u2, u2, 0.17 * caso.uniform(0.8, 1.2), 0.028, cade=0.7, mat=SECCA if i % 2 else FOGLIA, parte=i % 6, passi=4, gruppo='tail2')


def _artigli(f):
    """Corti e quasi in piano: il passo è quello di una tigre, e con le punte in giù a ogni falcata arava la terra."""
    for s, L in ((1, 'L'), (-1, 'R')):
        for q, osso in ((DAVANTI, 'paw_f'), (DIETRO, 'paw_b')):
            for x, z, _ in q['dita']:
                k = q['k']; t = V(q['c'][0] + x * k * 1.08, 0.030 * k, q['c'][2] + (z + 0.014) * k) * V(s, 1, 1); d = unito(V(x * s * 0.9, -0.08, 1.0)[None])[0]; p = np.array([t, t + d * 0.036 * k + V(0, 0.006, 0), t + d * 0.072 * k + V(0, -0.003, 0)]); canna(f, p, np.array([0.0165, 0.0155, 0.0120]) * k, (0, 1, 0), TAGLIO, 0, lati=5, passo=0.06, gruppo=osso + L, capi=(None, -1.9), cavo=0.60)


# ------------------------------------------------------------------ i pesi delle ossa: quelli della pelle vera della tigre, presi dal punto più vicino
@functools.lru_cache(None)
def _pelle():
    """I punti della pelle della tigre, i loro pesi, e di che osso è ogni colonna: la pelle elenca le ossa in un ordine suo, che non è quello dello scheletro (scambiati, il petto andava dietro alla zampa di dietro)."""
    g = tigre().glb; n = [n for n in g.j['nodes'] if n.get('name') == 'tigre' and 'mesh' in n][0]; a = g.j['meshes'][n['mesh']]['primitives'][0]['attributes']; P, J, W = (g.accessor(a[k]).astype(float) for k in ('POSITION', 'JOINTS_0', 'WEIGHTS_0'))
    X = np.zeros((len(P), 20)); np.put_along_axis(X, J.astype(int), 0, 1)
    for k in range(4):
        np.add.at(X, (np.arange(len(P)), J[:, k].astype(int)), W[:, k])
    return P, X / X.sum(1, keepdims=True), [g.j['nodes'][k]['name'] for k in g.j['skins'][n['skin']]['joints']]


OSSA_DI = {'tronco': ('hips', 'spine', 'chest', 'neck'), 'coda': ('hips', 'tail1', 'tail2')}
for _s, _l in (('S', 'L'), ('D', 'R')):
    OSSA_DI['spalla' + _s] = OSSA_DI['gamba' + _s] = ('chest', 'leg_f%s_up' % _l, 'leg_f%s_low' % _l, 'paw_f' + _l); OSSA_DI['coscia' + _s] = OSSA_DI['stinco' + _s] = OSSA_DI['piedi' + _s] = ('hips', 'leg_b%s_up' % _l, 'leg_b%s_low' % _l, 'paw_b' + _l)
OSSA_DI['cavo'] = tuple(sorted({o for v in OSSA_DI.values() for o in v}))


def pesi(gruppo, ossa, P, veri):
    """Le ossa di un gruppo di pezzi (giganti.pesi_di): una canna del tronco non segue mai la zampa che le passa accanto, e una della zampa non resta indietro col tronco. Il canneto ha il piede nella
    schiena e la cima su un osso suo, che il vento e i balzi fanno dondolare (capi.gd, Canneto): le canne si piegano, non si inclinano."""
    if gruppo == 'canneto':
        J, W = pesi('tronco', ossa, P, veri); cima = 0.92 * liscio(0.03, 0.80, np.linalg.norm(veri - P, axis=1)); J[:, 3] = ossa.nomi.index('fuso_canneto'); W[:, 3] = 0; W = W / W.sum(1, keepdims=True) * (1 - cima[:, None]); W[:, 3] = cima; return J, W
    Q, X, sua = _pelle(); i = [sua.index(o) for o in OSSA_DI[gruppo]]; vere = [ossa.nomi.index(o) for o in OSSA_DI[gruppo]]; sue = X[:, i]; somma = sue.sum(1); solo = somma > (0.6 if gruppo in ('tronco', 'coda', 'cavo') else 0.35)
    if gruppo.startswith(('spalla', 'coscia')):                                         # il ventaglio va con la zampa, non col torace su cui poggia
        solo &= X[:, i[1:]].sum(1) > 0.35
    x = presta(P, Q[solo], sue[solo] / somma[solo][:, None], 8); x = np.pad(x, ((0, 0), (0, max(0, 4 - x.shape[1])))); o = np.argsort(-x, 1)[:, :4]; w = np.take_along_axis(x, o, 1); w = w / w.sum(1, keepdims=True); return np.array(vere + [0] * 4)[o], w


PASSI = {'passo': ('tigre:passo', {'fitto': 2}), 'corsa': ('tigre:corsa', {'fitto': 3})}                  # rifatti sulle sue zampe, con più pose: le dita lunghe fra un quadro e l'altro toccavano
OSSA = {'fuso_canneto': ('spine', (0.0, 0.980, 0.0)), 'fuso_cuccioli': ('chest', tuple(NIDO))}
#        nome: (gruppo dei pesi, formula, ossa delle figure, scatola, passo, triangoli)
PEZZI = {
    'vuoto': ('cavo', _vuoto, None, (-0.30, 0.05, -0.86), (0.30, 1.10, 0.86), 0.0150, 2000),
    'zampa_fs': ('paw_fL', lambda p: _zampa(p, **DAVANTI), None, (0.00, -0.02, 0.50), (0.29, 0.20, 0.83), 0.0052, 1150),
    'zampa_fd': ('paw_fR', lambda p: _zampa(_specchio(p), **DAVANTI), None, (-0.29, -0.02, 0.50), (0.00, 0.20, 0.83), 0.0052, 1150),
    'zampa_bs': ('paw_bL', lambda p: _zampa(p, **DIETRO), None, (0.00, -0.02, -0.80), (0.28, 0.17, -0.49), 0.0052, 900),
    'zampa_bd': ('paw_bR', lambda p: _zampa(_specchio(p), **DIETRO), None, (-0.28, -0.02, -0.80), (0.00, 0.17, -0.49), 0.0052, 900),
    'maschera': ('head', _maschera, None, (-0.30, 0.74, 0.70), (0.30, 1.34, 1.38), 0.0046, 7400),
    'mandibola': ('jaw', _mandibola, None, (-0.17, 0.70, 0.84), (0.17, 0.99, 1.33), 0.0046, 1200),
    'nido': ('chest', _nido, None, (-0.17, 0.51, 0.55), (0.17, 0.87, 0.87), 0.0052, 1100),
    'cuccioli': ('fuso_cuccioli', _cuccioli, None, (-0.14, 0.55, 0.62), (0.14, 0.78, 0.84), 0.0034, 1100),
}


def cose():
    f = Fascio(); _tronco(f); _collo(f); _schiena(f); _zampe(f); _artigli(f); _muso_canne(f); _gorgiera(f); _canneto(f); _coda(f); return f


_cose = cose
