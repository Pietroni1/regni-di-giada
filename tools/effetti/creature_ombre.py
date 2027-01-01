#!/usr/bin/env python3
"""I morti velati nello stile antico: le tre ombre, la Dama della Luna e le armi che nessuno impugna più. Le muove il client (godot/script/ombre.gd, famiglie.gd).

    python3 tools/effetti/creature_ombre.py                                        scrive godot/modelli/creature_ombre.glb (poi tools/banco/importa.sh)
    python3 tools/effetti/creature_ombre.py --solo cripta_corpo --foto cartella     l'anteprima di quelle dette
    python3 tools/effetti/creature_ombre.py --solo cripta_corpo --dentro            la rifà dentro il file, senza toccare le altre

  cripta     la Velata: il sudario chiuso alla rovescia, come si veste soltanto chi è morto; una maschera senza bocca; sei monete per il traghetto, e ne mancano due
  spore      la sposa dimenticata: il velo è micelio, e sulle spalle le sono cresciute le mensole
  miraggio   chi è morto di sete: fasce avvolte sul niente, e dalla cappa vuota esce sabbia che scotta ancora
  dama       Lian: le vesti di corte, i capelli, il pezzo di luna che manca alla Porta; sotto l'orlo, cuciti in fila, i nomi che ha nascosto
  stendardo  l'asta storta, l'elmo del suo ultimo portatore col portatore dentro, il telo bruciato, le piastrine di chi non è tornato
  caduto     le armi che nessuno impugna più: una spada, una lama curva, una lancia, e la mano che non ha mollato; nelle crepe del ferro c'è ancora brace

Misure in metri, a figura di taglia 1 (godot/script/ombre.gd la ingrandisce): i piedi sotto lo zero (la figura sta sospesa), davanti verso +z. Braccia: l'origine nella spalla, il braccio scende lungo -y
e la manica gli pende verso -z (è così che si vede a braccio teso in avanti). Teste: l'origine dove il capo si china.
Le stoffe sono reti a una faccia sola, e portano nelle UV quello che serve a creatura_antica_ombre.gdshader: u = quanto pende (0 legata … 1 in fondo: resta indietro), v = quanto è vicina a uno strappo
(0 intera … 1 dove la stoffa finisce); u da 2 a 3 = quello che cola (sabbia, spore, acqua). Le parti piene hanno (0, 0).
"""
import os
import sys

import numpy as np

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
from bottino import _coppa, _cordone, _fai, _griglia, _nappa, _nuca, _posa  # noqa: E402
from oggetti import _verso, principale  # noqa: E402
from ossa import _teschio  # noqa: E402
from rada import insieme5  # noqa: E402
from scolpisci import V, anello, capsula, catena, curva, ellissoide, fondi, giro, scatola  # noqa: E402
from statue import Pezzi, consuma, liscio, rumore, specchia  # noqa: E402

USCITA = os.path.join(QUI, "..", "..", "godot", "modelli", "creature_ombre.glb")
DATI = os.path.join(QUI, "..", "..", "godot", "dati", "creature_ombre.json")
T = 2 * np.pi


# ------------------------------------------------------------------ attrezzi: stoffe
def _uv(nu, nv):
    return np.meshgrid(np.linspace(0, 1, nu + 1), np.linspace(0, 1, nv + 1))


def _caso(x, y, seme=0, z=None):
    """Rumore liscio su due numeri qualunque (le coordinate di una stoffa)."""
    q = np.stack([np.ravel(x), np.ravel(y), np.zeros(np.size(x)) if z is None else np.ravel(z)], 1); return rumore(q, 1.0, seme).reshape(np.shape(x))


def _perno(y, *punti):
    """Una misura che cambia con l'altezza: punti (altezza, valore), dall'alto in basso, raccordati."""
    q = np.array(sorted(punti), float); i = np.clip(np.searchsorted(q[:, 0], y) - 1, 0, len(q) - 2); t = np.clip((y - q[i, 0]) / (q[i + 1, 0] - q[i, 0]), 0, 1); m = np.gradient(q[:, 1], q[:, 0]); h = q[i + 1, 0] - q[i, 0]
    return (2 * t ** 3 - 3 * t ** 2 + 1) * q[i, 1] + (t ** 3 - 2 * t ** 2 + t) * h * m[i] + (-2 * t ** 3 + 3 * t ** 2) * q[i + 1, 1] + (t ** 3 - t ** 2) * h * m[i + 1]


def _normali(P, tonda):
    """Le normali di una rete; `tonda`: il primo e l'ultimo lato sono lo stesso."""
    Q = np.concatenate([P[:, -2:-1], P, P[:, 1:2]], 1) if tonda else P; du, dv = np.gradient(Q, axis=1), np.gradient(Q, axis=0); n = np.cross(du, dv); n = n[:, 1:-1] if tonda else n
    l = np.linalg.norm(n, axis=2, keepdims=True); n = n / np.maximum(l, 1e-9)
    for r, q in ((0, 1), (-1, -2)):                                                              # dove la rete si stringe in un punto vale la normale della fila accanto
        if np.linalg.norm(P[r] - P[r][:1], axis=1).max() < 1e-5:
            n[r] = _verso(n[q].mean(0))
    return n


def _pieghe(P, N, tonda, quanto=1.0):
    """Quanta luce arriva in ogni punto: nel fondo di una piega i vicini stanno più in alto."""
    b = np.zeros(P.shape[:2]); nv, nu = P.shape[0] - 1, P.shape[1] - 1
    for k, w in ((1, 0.35), (2, 0.35), (4, 0.30)):
        s = np.zeros(P.shape[:2])
        for dv, du in ((0, k), (0, -k), (k, 0), (-k, 0)):
            i = np.clip(np.arange(nv + 1) + dv, 0, nv); j = (np.arange(nu + 1) + du) % nu if tonda else np.clip(np.arange(nu + 1) + du, 0, nu); d = P[i][:, j] - P; l = np.linalg.norm(d, axis=2)
            s += np.where(l > 1e-6, (d * N).sum(2) / np.maximum(l, 1e-6), 0.0) * (1.25 if du else 0.75)
        b += w * s * 0.25
    return np.clip(0.88 - 3.2 * quanto * b, 0.05, 1.0), np.clip(-b * 3.4, 0, 1)


def _stoffa(P, orlo=0.0, peso=0.0, materia=0, tonda=False, luce=1.0, spigolo=0.0, dentro=None, fondo=1.0):
    """Una stoffa da una rete di punti (righe, colonne, 3). `orlo` e `peso`: le UV (vedi in cima); `dentro`: da che parte sta il rovescio (un punto, o un asse in piedi se sono due numeri)."""
    P = np.asarray(P, float); N = _normali(P, tonda); c = P.mean(1, keepdims=True) if dentro is None else np.array([dentro[0], 0.0, dentro[1]] if len(dentro) == 2 else dentro)[None, None]; via = P - c
    if dentro is None or len(dentro) == 2:
        via = via * V(1, 0, 1)
    if (N * via).sum(2).mean() < 0:
        N = -N
    R, B = _pieghe(P, N, tonda, fondo); C = np.ones(P.shape[:2] + (4,)); C[..., 0] = np.clip(R * luce, 0.02, 1); C[..., 1] = np.where(np.asarray(materia) == 1, 0.0, 1.0); C[..., 2] = np.clip(B * 0.5 + spigolo, 0, 1); C[..., 3] = np.where(np.asarray(materia) == 2, 0.0, 1.0)
    f = _griglia(P, N, C); o = np.broadcast_to(orlo, P.shape[:2]).reshape(-1); p = np.broadcast_to(peso, P.shape[:2]).reshape(-1); return _pota((*f[:4], np.stack([p, o], 1)))


def _pota(f):
    """Via i triangoli che lo shader non disegnerebbe mai (tutti oltre lo strappo), e i punti rimasti soli."""
    F = f[3][f[4][f[3], 1].min(1) < 1.0]; usa = np.unique(F); m = np.zeros(len(f[0]), np.int64); m[usa] = np.arange(len(usa)); return f[0][usa], f[1][usa], f[2][usa], m[F], f[4][usa]


def _con(forma, peso=0.0, orlo=0.0):
    """Le UV a una forma piena: quanto pende (numero, o funzione dei punti)."""
    w = peso(forma[0]) if callable(peso) else np.full(len(forma[0]), float(peso)); return (*forma[:4], np.stack([w, np.full(len(forma[0]), float(orlo))], 1))


def _specchio(forma):
    """L'altra mano."""
    k = V(-1, 1, 1); return (forma[0] * k, forma[1] * k, forma[2], forma[3][:, ::-1].copy(), *forma[4:])


def _nastro(punti, largo, fuori, nv=16, nu=2, orlo=None, peso=0.0, materia=0, bombo=0.0, luce=1.0, spigolo=0.25, girato=None):
    """Una striscia lungo una curva: `largo` e `peso` (numeri o funzioni di t), `fuori` = la direzione verso cui guarda in ogni punto (funzione del punto, o un vettore); `girato`: di quanto si avvita (radianti, di t)."""
    pt = np.array(curva([tuple(q) for q in punti], [1.0] * len(punti), 8)[0]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pt, axis=0), axis=1))]); t = np.linspace(0, 1, nv + 1); c = np.stack([np.interp(t * s[-1], s, pt[:, k]) for k in range(3)], 1)
    return _striscia(c, np.array([fuori(q) for q in c]) if callable(fuori) else np.tile(V(*fuori), (len(c), 1)), largo, nu, orlo, peso, materia, bombo, luce, spigolo, girato)


def _striscia(c, f, largo, nu=2, orlo=None, peso=0.0, materia=0, bombo=0.0, luce=1.0, spigolo=0.25, girato=None):
    """… e qui i punti sono già quelli: `c` la mezzeria, `f` da che parte guarda in ognuno."""
    t = np.linspace(0, 1, len(c)); g = np.gradient(c, axis=0); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9); f = f - g * (f * g).sum(1, keepdims=True); f /= np.maximum(np.linalg.norm(f, axis=1, keepdims=True), 1e-9); l = np.cross(g, f)
    if girato is not None:
        a = girato(t)[:, None]; l, f = l * np.cos(a) + f * np.sin(a), f * np.cos(a) - l * np.sin(a)
    w = (largo(t) if callable(largo) else np.full(len(t), float(largo)))[:, None]; u = np.linspace(-1, 1, nu + 1); P = c[:, None] + l[:, None] * (u[None, :, None] * w[:, None]) + f[:, None] * (bombo * (1 - u[None, :] ** 2))[..., None]
    N = np.repeat(f[:, None], nu + 1, 1) + l[:, None] * (u[None, :, None] * bombo * 2 / np.maximum(w[:, None], 1e-4)); N /= np.linalg.norm(N, axis=2, keepdims=True); R, B = _pieghe(P, N, False); C = np.ones(P.shape[:2] + (4,)); C[..., 0] = np.clip(R * (luce(t)[:, None] if callable(luce) else luce), 0, 1)
    C[..., 1] = 0.0 if materia == 1 else 1.0; C[..., 3] = 0.0 if materia == 2 else 1.0; C[..., 2] = spigolo * np.abs(u)[None]; o = np.zeros(len(t)) if orlo is None else orlo(t); p = peso(t) if callable(peso) else np.full(len(t), float(peso))
    g = _griglia(P, N, C); return _pota((*g[:4], np.stack([np.repeat(p, nu + 1), np.repeat(o, nu + 1)], 1)))


def _elica(forma, da, a, giri, largo, passi=16, fuori=0.0, seme=0, storta=0.02, inizio=0.0, **altro):
    """Una fascia avvolta attorno a una figura, dall'altezza `da` ad `a`. I giri non sono mai pari: chi l'ha stretta aveva fretta."""
    n = int(abs(giri) * passi); t = np.linspace(0, 1, n + 1); g = inizio + t * giri * T; y = da + (a - da) * t + storta * (np.sin(g + seme) * 0.7 + np.sin(g * 0.37 + 2 * seme) * 0.9); c = np.zeros((n + 1, 3)); f = np.zeros((n + 1, 3))
    rx, rz, cz = forma(y); o = fuori + 0.006 * np.sin(t * giri * 5.1 + seme); sg, cg = np.sin(g), np.cos(g); c[:] = np.stack([sg * (rx + o), y, cg * (rz + o) + cz], 1); f[:] = np.stack([sg / rx, 0 * sg, cg / rz], 1)
    return _striscia(c, f, largo, **altro)


def _tubo(punti, raggi, lati=5, peso=0.0, materia=0, luce=0.9, orlo=0.0, n=4):
    """Un filo, una radice, un cordino: troppo sottile per scolpirlo."""
    pt, rg = curva([tuple(q) for q in punti], list(raggi), n); pt = np.array(pt); rg = np.array(rg); g = np.gradient(pt, axis=0); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9); x = np.cross(g, V(0.31, 0.22, 0.92)); x /= np.maximum(np.linalg.norm(x, axis=1, keepdims=True), 1e-9); y = np.cross(g, x)
    a = np.linspace(0, T, lati + 1); N = x[:, None] * np.cos(a)[None, :, None] + y[:, None] * np.sin(a)[None, :, None]; P = pt[:, None] + N * rg[:, None, None]; C = np.ones(P.shape[:2] + (4,)); C[..., 0] = luce; C[..., 1] = 0.0 if materia == 1 else 1.0; C[..., 2] = 0.2; C[..., 3] = 0.0 if materia == 2 else 1.0
    f = _griglia(P, N, C); t = np.linspace(0, 1, len(pt)); p = peso(t) if callable(peso) else np.full(len(t), float(peso)); return (*f[:4], np.stack([np.repeat(p, lati + 1), np.full(len(f[0]), float(orlo))], 1))


def _catenella(punti, passo=0.034, l=0.0225, w=0.0115, sp=0.0036, materia=0, seme=0):
    """Una catena vera, maglia per maglia, lungo una curva: una di piatto e una di taglio."""
    pt = np.array(curva([tuple(q) for q in punti], [1.0] * len(punti), 10)[0]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pt, axis=0), axis=1))]); n = max(2, int(s[-1] / passo)); c = np.stack([np.interp(np.linspace(0, s[-1], n), s, pt[:, k]) for k in range(3)], 1); g = np.gradient(c, axis=0); g /= np.linalg.norm(g, axis=1, keepdims=True); pezzi = []
    for i in range(n):
        x = _verso(np.cross(g[i], V(0.31, 0.22, 0.92))); y = np.cross(g[i], x); a = (i % 2) * np.pi / 2 + 0.35 * np.sin(i * 2.1 + seme); x = x * np.cos(a) + y * np.sin(a); k = np.linspace(0, T, 7); giro_ = c[i] + g[i] * (np.cos(k) * l)[:, None] + x * (np.sin(k) * w * (1 + 0.35 * np.cos(k) ** 2))[:, None]; pezzi.append(_anellino(giro_, np.cross(g[i], x), sp, materia))
    return insieme5(*pezzi)


def _anellino(giro_, asse, sp, materia=0, lati=3):
    """Un filo chiuso su sé stesso: una maglia, un occhiello. `giro_`: i punti, il primo uguale all'ultimo."""
    q = giro_[:-1]; n = len(q); g = np.roll(q, -1, 0) - np.roll(q, 1, 0); g /= np.linalg.norm(g, axis=1, keepdims=True); x = np.cross(g, asse); a = np.linspace(0, T, lati + 1); N = x[:, None] * np.cos(a)[None, :, None] + np.tile(asse, (n, 1))[:, None] * np.sin(a)[None, :, None]; N = np.concatenate([N, N[:1]]); P = np.concatenate([q, q[:1]])[:, None] + N * sp
    C = np.ones(P.shape[:2] + (4,)); C[..., 0] = 0.85; C[..., 1] = 0.0 if materia == 1 else 1.0; C[..., 2] = 0.25; C[..., 3] = 0.0 if materia == 2 else 1.0; return _griglia(P, N, C)


def _squarcio(P, a, b, r, lembo=0.055, seme=0, grana=22.0):
    """Quanto un punto è dentro uno squarcio (da a a b, largo r): sopra 1 la stoffa non c'è più, attorno se ne va a brandelli."""
    p = P.reshape(-1, 3); d = capsula(p, V(*a), V(*b), r, r * 0.55) + 0.030 * (rumore(p, grana, seme) - 0.5); return (1.12 * liscio(lembo, -0.004, d)).reshape(P.shape[:2])


# ------------------------------------------------------------------ attrezzi: ossa e legacci
def _cerchio(p, c, asse, r, sp):
    """Un giro di corda attorno a un asse qualunque."""
    q = p - V(*c); n = _verso(V(*asse)); h = q @ n; return np.hypot(np.linalg.norm(q - h[:, None] * n, axis=1) - r, h) - sp


def _dita_osso(p, polso, su, dita, grosso=0.0088, k=0.003):
    """Una mano di sole ossa: `dita` = [(base, [punti…])…]; le nocche sono più grosse delle falangi."""
    s = Pezzi(); s.piu(ellissoide(p, tuple(polso), (0.026, 0.020, 0.016)), 0.0, 1)
    for via in dita:
        for j in range(len(via) - 1):
            r0 = grosso * (1.0 - 0.09 * j); s.piu(capsula(p, V(*via[j]), V(*via[j + 1]), r0 * 0.80, r0 * 0.72 if j < len(via) - 2 else 0.0022), k, 1)
            if j:
                s.piu(np.linalg.norm(p - V(*via[j]), axis=1) - r0 * 1.22, k, 1)
    return s


def _moneta(p, c, gira, r=0.030, h=0.0042):
    """Una moneta bucata, col bordo alto."""
    q = (p - V(*c)) @ gira; x, y, z = q.T; o = np.hypot(x, y); d = np.maximum(o - r, np.abs(z) - h * (0.72 + 0.5 * (o > r * 0.80))); return np.maximum(d, 0.0085 - np.maximum(np.abs(x), np.abs(y)))


# ------------------------------------------------------------------ l'Ombra Velata della Cripta
def _velata(y):
    """Mezza larghezza, mezzo spessore e quanto sta avanti, a ogni altezza: spalle a punta, pancia incavata, curva sul petto."""
    return (_perno(y, (1.58, 0.066), (1.53, 0.098), (1.47, 0.205), (1.41, 0.262), (1.33, 0.240), (1.20, 0.206), (1.03, 0.166), (0.90, 0.148), (0.78, 0.176), (0.48, 0.262), (0.12, 0.340), (-0.22, 0.410)),
            _perno(y, (1.58, 0.066), (1.53, 0.090), (1.47, 0.120), (1.41, 0.140), (1.33, 0.152), (1.20, 0.152), (1.03, 0.122), (0.90, 0.112), (0.78, 0.136), (0.48, 0.220), (0.12, 0.300), (-0.22, 0.370)),
            _perno(y, (1.58, 0.030), (1.47, 0.005), (1.33, -0.012), (1.03, -0.006), (0.78, -0.014), (0.48, -0.045), (0.12, -0.085), (-0.22, -0.130)))


def _su(forma, a, y, fuori=0.0):
    """Un punto sulla pelle di una figura: a = l'angolo attorno (0 davanti, positivo verso la sua sinistra), y = l'altezza."""
    rx, rz, cz = forma(np.float64(y)); s, c = np.sin(a), np.cos(a); return V(s * (rx + fuori), y, c * (rz + fuori) + cz)


def _fuori(forma):
    def f(q):
        rx, rz, cz = forma(q[1]); return _verso(V(q[0] / rx ** 2, 0.0, (q[2] - cz) / rz ** 2))
    return f


G1 = ((0.105, 1.345, 0.13), (0.045, 1.075, 0.12), 0.085)                     # lo squarcio sul petto, e quello sulla schiena
G2 = ((-0.030, 1.30, -0.17), (0.035, 1.12, -0.14), 0.045)


def cripta_corpo():
    u, v = _uv(50, 40); a = u * T; y = 1.555 - 1.755 * v; rx, rz, cz = _velata(y); giu = liscio(0.86, -0.10, y); st = np.abs(np.sin(a))
    on = (np.cos(a * 8 + 1.1 + 0.9 * np.sin(y * 3.1)) * 0.60 + np.cos(a * 15 + 2.4 - 1.3 * y) * 0.40) * (0.004 + 0.046 * giu ** 0.9)                                                     # le pieghe che cadono dalla corda
    on = on + 0.0075 * np.cos(a * 23 + 0.7) * np.exp(-((y - 0.875) / 0.075) ** 2) - 0.0060 * np.cos((y + 0.030 * np.cos(a)) * T / 0.075) * liscio(1.02, 1.10, y) * liscio(1.42, 1.35, y) * (0.25 + 0.75 * st)     # … e le costole sotto la tela tesa
    P = np.stack([np.sin(a) * (rx + on), y + 0.016 * np.cos(a * 3 + 1) * giu, np.cos(a) * (rz + on) + cz], 2)
    fine = -0.13 + 0.25 * (_caso(np.sin(a) * 2.4 + 5, np.cos(a) * 2.4 + 5, 3) - 0.35)                                                                                            # quanto scende ogni lembo
    orlo = np.clip(1.04 - (y - fine) / 0.42, 0.0, 1.12)
    for ak, yk in ((0.52, 0.42), (1.35, 0.20), (2.25, 0.50), (3.02, 0.16), (3.70, 0.38), (4.55, 0.55), (5.30, 0.22), (5.95, 0.34)):                                              # gli spacchi fra uno straccio e l'altro
        di = np.abs((a - ak + np.pi) % T - np.pi) * rx; w = 0.030 * liscio(yk, yk - 0.45, y) + 0.004; orlo = np.maximum(orlo, 1.10 * liscio(w + 0.045, w, di) * liscio(yk + 0.03, yk - 0.06, y))
    orlo = np.maximum(orlo, np.maximum(_squarcio(P, *G1, seme=11), _squarcio(P, *G2, seme=12)))
    g = np.degrees((a + np.pi) % T - np.pi); da = _perno(y, (1.56, -62), (1.50, -58), (1.40, -29), (1.25, -4), (1.14, 11)); al = _perno(y, (1.56, 60), (1.50, 60), (1.42, 42), (1.33, 36), (1.14, 31)); orlo = np.maximum(orlo, 1.10 * (y > 1.13) * liscio(-3, 5, np.minimum(g - da, al - g)))          # fra i due lembi del collo non c'è niente a coprirlo
    veste = _stoffa(P, orlo, np.clip((0.84 - y) / 0.96, 0, 1) ** 1.25, tonda=True, luce=0.72 + 0.28 * liscio(-0.2, 0.9, y))
    # i due lembi del collo, di tela più chiara: il destro sopra il sinistro, al contrario dei vivi. Il sinistro è strappato e pende
    s = lambda g, h, o=0.014: _su(_velata, np.radians(g), h, o)
    collo = [_nastro([s(-160, 1.525), s(-70, 1.500), s(-34, 1.40), s(-8, 1.25), s(14, 1.08), s(30, 0.90)], 0.032, _fuori(_velata), 18, 2, None, 0.0, 1, bombo=0.009),
             _nastro([s(160, 1.525), s(70, 1.500), s(44, 1.42), s(37, 1.335, 0.020), s(34, 1.24, 0.034), s(32, 1.12, 0.042)], lambda t: 0.032 - 0.008 * t, _fuori(_velata), 14, 2, lambda t: np.clip(t * 1.5 - 0.48, 0, 1.05), lambda t: np.clip(t - 0.55, 0, 1) * 0.5, 1, bombo=0.008)]
    # due capi della fascia che gli girava attorno
    collo += [_nastro([s(-150, 1.02, 0.008), s(-95, 1.10, 0.010), s(-50, 1.185, 0.012), s(-22, 1.235, 0.012)], 0.033, _fuori(_velata), 12, 2, lambda t: np.clip(t * 1.3 - 0.28, 0, 1.0), 0.0, bombo=0.005),
              _nastro([s(-170, 0.885, 0.012), s(-178, 0.80, 0.030), s(176, 0.62, 0.050), s(171, 0.40, 0.060), s(176, 0.20, 0.055)], lambda t: 0.034 - 0.006 * t, _fuori(_velata), 14, 2, lambda t: np.clip(t * 1.25 - 0.22, 0, 1.05), lambda t: t * 0.85, bombo=0.006, girato=lambda t: 0.5 * np.sin(t * 4))]

    def ossa(p):
        q = specchia(p); s = Pezzi(); z0 = _velata(1.2)[2]
        for i, h in enumerate((1.395, 1.325, 1.255, 1.185, 1.115, 1.050)):
            rx, rz, cz = _velata(h); rx, rz = rx - 0.026, rz - 0.030; fine = 14 if i < 4 else 42 + 14 * (i - 4); via = [(np.sin(np.radians(g)) * rx, h - 0.046 * np.cos(np.radians(g)) + 0.006 * i, np.cos(np.radians(g)) * rz + cz) for g in np.linspace(176, fine, 9)]
            s.piu(catena(q, *curva(via, [0.0125, 0.0120, 0.0115, 0.0110, 0.0108, 0.0106, 0.0104, 0.0100, 0.0092], 2), schiaccia=(1.0, 0.78, 1.0)), 0.003, 1)
        s.piu(catena(p, *curva([(0, 1.385, 0.112), (0, 1.29, 0.118), (0, 1.17, 0.116), (0, 1.10, 0.104)], [0.018, 0.016, 0.015, 0.007], 4), schiaccia=(0.66, 1.0, 1.5)), 0.006, 1)
        s.piu(catena(q, *curva([(0.016, 1.398, 0.108), (0.070, 1.425, 0.100), (0.135, 1.428, 0.060), (0.205, 1.440, 0.010)], [0.0135, 0.0110, 0.0115, 0.0140], 4)), 0.005, 1)                                      # le clavicole, e il collo
        for i in range(5):
            c = V(0, 1.425 + 0.040 * i, -0.030 + 0.010 * i); s.piu(ellissoide(p, tuple(c), (0.026, 0.0165, 0.024)), 0.004, 1); s.piu(capsula(p, c, c + V(0, -0.008, -0.034), 0.0080, 0.0050), 0.004, 1)
        s.meno(ellissoide(p, (0.118, 1.155, 0.085), (0.036, 0.034, 0.05)), 0.004)                                                                                      # una rotta
        s.piu(capsula(p, V(0.150, 1.135, 0.050), V(0.120, 1.085, 0.086), 0.0098, 0.0060), 0.002, 1)
        for i in range(6):                                                                                                                                       # la spina che si vede dallo strappo dietro
            c = V(0, 1.375 - 0.062 * i, z0 - 0.118 + 0.004 * i); s.piu(ellissoide(p, tuple(c), (0.022, 0.024, 0.020)), 0.004, 1); s.piu(capsula(p, c, c + V(0, -0.016, -0.026), 0.0085, 0.0045), 0.004, 1)
        s.d = consuma(s.d, p, 0.0025, 60.0, 4); return s.fine()

    def corda(p):
        d = _cordone(p, [s(g, 0.868 + 0.012 * np.cos(np.radians(g) + 0.6), 0.016) for g in np.linspace(-38, 322, 15)], 0.0230, 7.0); n = s(-38, 0.868, 0.034)                 # paglia ritorta, di quella con cui si legano i morti
        d = np.minimum(d, np.minimum(ellissoide(p, tuple(n), (0.036, 0.032, 0.030)), anello((p - n) @ giro(1, -36) @ giro(0, 28), (0, 0, 0), 2, 0.031, 0.0150)))
        for via in ([n, s(-46, 0.79, 0.052), s(-49, 0.70, 0.056), s(-47, 0.62, 0.050)], [n, s(-31, 0.81, 0.056), s(-27, 0.745, 0.062)]):
            d = np.minimum(d, _cordone(p, via, 0.0170, 7.0)); d = np.minimum(d, _nappa(p, tuple(via[-1]), (0.0, -1.0, 0.08), 0.115, 0.030))
        filo = [s(40, 0.87, 0.030), s(41, 0.78, 0.042), s(40, 0.68, 0.054), s(42, 0.585, 0.058)]; d = np.minimum(d, catena(p, *curva([tuple(c) for c in filo], [0.0045] * 4, 4))); d = np.minimum(d, np.linalg.norm(p - filo[-1], axis=1) - 0.0105)
        m = np.full(len(p), 9.0)                                                                                                                                 # le sei monete del traghetto: ne restano quattro
        for h, gy, gx in ((0.792, 30, 8), (0.752, 66, -12), (0.716, 18, 14), (0.612, 48, 6)):
            m = np.minimum(m, _moneta(p, s(40.5, h, 0.042 + 0.05 * (0.80 - h)), giro(1, gy) @ giro(0, gx)))
        return np.minimum(d, m), {"gemma": (d < m) * 1.0, "rupe": (m <= d) * 1.0, "resta": np.ones(len(p))}
    pende = lambda p: np.clip((0.84 - p[:, 1]) / 0.96, 0, 1) ** 1.25
    return insieme5(veste, *collo, _con(_fai(ossa, (-0.25, 1.00, -0.20), (0.25, 1.62, 0.18), 0.0080, 1900, luce=(0.010, 0.030, 0.07))), _con(_fai(corda, (-0.25, 0.46, -0.20), (0.27, 0.94, 0.30), 0.0072, 1500, luce=(0.008, 0.020, 0.05)), pende))


def _telo_capo(nu, nv, sagoma, apre, orlo_a, pieghe=0.012, quante=11, seme=0, luce=1.0, peso=(0.00, 0.55), sfrangia=0.13, buio=True):
    """Un telo che copre il capo e cade sulle spalle, aperto davanti. `sagoma(y)` → mezza larghezza, mezzo spessore, quanto sta avanti (e `sagoma.cima`, dove comincia); `apre(y)` = mezza apertura (radianti);
    `orlo_a(a)` = a che altezza finisce. Rende la stoffa, e il buio che ha dentro."""
    def rete(nu, nv, dentro=0.0):
        u, v = _uv(nu, nv); s = 2 * u - 1; fondo = orlo_a(np.pi + s * np.pi); y = sagoma.cima + (fondo - sagoma.cima) * v ** 1.15
        g = apre(y); a = np.pi + s * (np.pi - g); rx, rz, cz = sagoma(y); k = liscio(0.0, 0.30, v)
        on = pieghe * (np.cos(a * quante + seme + 0.7 * np.sin(y * 9)) * 0.62 + np.cos(a * (quante + 7) + 1.7 * seme) * 0.38) * (0.35 * k + 0.65 * liscio(0.05, -0.25, y)) * liscio(1.0, 0.90, np.abs(s)) - dentro
        giu = np.exp(-((1 - np.abs(s)) / 0.045) ** 2) * (g > 0.03); e = on + 0.014 * giu
        return np.stack([np.sin(a) * (rx + e), y, np.cos(a) * (rz + e) + cz], 2), y, giu, y - fondo
    P, y, giu, alto = rete(nu, nv)
    o = np.maximum(np.clip(1.04 - alto / sfrangia, 0, 1.06), 0.70 * giu); f = _stoffa(P, o, np.clip((peso[0] - y) / peso[1], 0, 1) ** 1.2, luce=luce, spigolo=0.35 * giu, dentro=(0.0, 0.0))
    if not buio:
        return f
    B, _, _, _ = rete(nu // 2, 8, 0.012); b = _stoffa(B, 0.0, 0.0, luce=0.0, dentro=(0.0, 0.0)); b[2][:, 0] = 0.0; b[2][:, 2] = 0.0; return insieme5(f, b)


def _ciuffo(dove, verso, r0, r1, lunga, nu=18, nv=5, quante=5, seme=0, materia=0, luce=1.0):
    """Il capo di un telo sopra un nodo: si apre, si affloscia, finisce a stracci."""
    u, v = _uv(nu, nv); a = u * T; d = _verso(V(*verso)); x = _verso(np.cross(d, V(0.2, 0.1, 1.0))); z = np.cross(x, d); r = r0 + (r1 - r0) * v ** 1.3; on = r * (0.42 * np.cos(a * quante + seme) + 0.18 * np.cos(a * (quante + 4) + 2.1 * seme)) * liscio(0.0, 0.6, v)
    L = lunga * (1 + 0.28 * np.cos(a * 2 + seme) + 0.16 * np.cos(a * 5 + 3 * seme)); c = V(*dove) + d * (v * L)[..., None] * 1.0 + V(0, -1, 0) * (0.55 * L * v ** 2.4)[..., None]
    P = c + (x * np.cos(a)[..., None] + z * np.sin(a)[..., None]) * (r + on)[..., None]; return _stoffa(P, np.clip(v * 1.5 - 0.48, 0, 1.04), 0.10 * v, materia, tonda=True, luce=luce, dentro=tuple(V(*dove) + d * lunga * 0.5))


def _maschera_muta(p):
    """La maschera senza bocca: chi la scolpiva non ha fatto in tempo, e lì il legno è rimasto nudo, coi colpi di sgorbia. Un occhio solo è aperto. L'origine nel mezzo, alta 27 cm."""
    q = specchia(p); q[:, 0] = q[:, 0] / (1.0 - 0.30 * liscio(-0.01, -0.15, p[:, 1])); x, y, z = p.T; s = Pezzi()
    s.piu(ellissoide(q, (0, 0.000, -0.030), (0.094, 0.139, 0.084)), 0.0, 1)
    s.piu(ellissoide(q, (0.050, -0.026, 0.022), (0.030, 0.020, 0.026)), 0.026, 1)                                                     # gli zigomi
    s.piu(catena(q, *curva([(0.000, 0.052, 0.052), (0.030, 0.058, 0.048), (0.062, 0.040, 0.030), (0.080, 0.012, 0.008)], [0.010, 0.013, 0.012, 0.006], 4)), 0.012, 1)          # l'arcata, che scende di lato
    s.meno(ellissoide(q, (0.040, 0.018, 0.062), (0.031, 0.0190, 0.028), giro(2, -13)), 0.008)                                            # le orbite
    s.piu(catena(p, *curva([(0, 0.050, 0.046), (0, 0.012, 0.058), (0, -0.030, 0.076), (0, -0.041, 0.066)], [0.0072, 0.0072, 0.0118, 0.0080], 4)), 0.007, 1)             # il naso
    s.piu(ellissoide(p, (0.040, 0.014, 0.036), (0.027, 0.0140, 0.023), giro(2, -13)), 0.002, 1); s.meno(catena(p, *curva([(0.012, 0.012, 0.060), (0.028, 0.002, 0.064), (0.046, 0.000, 0.058), (0.066, 0.006, 0.042)], [0.0026, 0.0036, 0.0036, 0.0020], 4)), 0.001)   # l'occhio chiuso
    s.meno(ellissoide(p, (-0.040, 0.014, 0.050), (0.0250, 0.0105, 0.062), giro(2, 13)), 0.002)                                                # … e quello aperto
    for i, h in enumerate((0.082, 0.099)):                                                                                                                      # due rughe incise, a mano
        c = [(k, h - 0.9 * k * k * 2.2 + 0.0015 * i, 0.088 * np.sqrt(max(0.0, 1 - (k / 0.094) ** 2 - (h / 0.139) ** 2)) * 0.96 - 0.028) for k in np.linspace(-0.052 + 0.008 * i, 0.052 - 0.008 * i, 7)]; s.meno(catena(p * V(1, 1, 0.5), *curva([(a, b, e * 0.5) for a, b, e in c], [0.0014, 0.0026, 0.0030, 0.0032, 0.0030, 0.0026, 0.0014], 2)), 0.001)
    bocca = ((x - 0.004) / 0.064) ** 2 + ((y + 0.090) / 0.036) ** 2 + 1.1 * (rumore(p, 38, 5) - 0.5); nudo = bocca < 1.0
    for i, (cx, cy) in enumerate(((-0.030, -0.074), (0.006, -0.071), (0.038, -0.078), (-0.012, -0.094), (0.022, -0.098), (-0.034, -0.101), (0.004, -0.116))):           # dove andava la bocca
        c = V(cx, cy, 0.0); c[2] = 0.084 * np.sqrt(max(0.0, 1 - (cx / 0.080) ** 2 - (cy / 0.139) ** 2)) - 0.030 + 0.0320; s.meno(ellissoide(p, tuple(c), (0.0175, 0.0120, 0.0355), giro(2, 24 * np.cos(i * 2.3))), 0.0010)
    cr = catena(p * V(1, 1, 0.30), *curva([(0.016, 0.140, 0.012), (0.034, 0.098, 0.014), (0.026, 0.058, 0.016), (0.050, 0.020, 0.014), (0.042, -0.030, 0.014), (0.062, -0.078, 0.008), (0.050, -0.130, 0.000)], [0.0062, 0.0044, 0.0034, 0.0042, 0.0034, 0.0040, 0.0070], 4)); s.meno(cr, 0.001)
    s.meno(ellissoide(p, (0.070, -0.112, 0.005), (0.036, 0.034, 0.060)) + 0.014 * (rumore(p, 55, 21) - 0.5), 0.001)                            # un pezzo di mascella non c'è più
    s.d = np.maximum(s.d, -0.014 - z); s.d = consuma(s.d, p, 0.0020, 40.0, 22); s.m = np.where(nudo | (rumore(p, 30, 8) > 0.74) | (z < -0.004), 0.0, s.m)
    s.piu(ellissoide(p, (-0.040, 0.014, 0.008), (0.0150, 0.0105, 0.0100)), 0.0, 2); return s


def cripta_testa():
    """Il sudario si lega sopra il capo, ai fianchi e ai piedi, come un fagotto. Il nodo dei piedi si è sciolto; quello di sopra tiene ancora. Davanti qualcuno lo ha aperto, e dentro c'è solo la maschera."""
    def sagoma(y):
        return (_perno(y, (0.238, 0.030), (0.215, 0.052), (0.165, 0.098), (0.095, 0.138), (0.01, 0.160), (-0.08, 0.180), (-0.155, 0.222), (-0.23, 0.288), (-0.36, 0.326), (-0.62, 0.345)), _perno(y, (0.238, 0.030), (0.215, 0.056), (0.165, 0.112), (0.095, 0.156), (0.01, 0.172), (-0.08, 0.172), (-0.155, 0.174), (-0.23, 0.188), (-0.36, 0.212), (-0.62, 0.240)),
                _perno(y, (0.238, -0.040), (0.165, -0.022), (0.01, -0.006), (-0.155, -0.020), (-0.36, -0.040), (-0.62, -0.060)))
    sagoma.cima = 0.240
    angolo = lambda a, c, l: np.exp(-((np.abs(a - np.pi) - c) / l) ** 2)
    fondo = lambda a: -0.255 - 0.20 * angolo(a, 2.50, 0.26) - 0.24 * angolo(a, 1.05, 0.30) - 0.33 * angolo(a, 0.0, 0.42) - 0.06 * np.sin(a + 0.4) + 0.06 * (_caso(np.sin(a) * 3.1 + 4, np.cos(a) * 3.1 + 4, 9) - 0.5)
    apre = lambda y: np.where(y > 0.185, 0.0, _perno(np.clip(y, -0.62, 0.185), (0.185, 0.0), (0.150, 0.52), (0.08, 0.80), (-0.05, 0.84), (-0.20, 0.62), (-0.62, 0.46)))
    f = _telo_capo(36, 24, sagoma, apre, fondo, seme=2)
    G = giro(2, 7) @ giro(1, 5) @ giro(0, 7); m = _posa(_fai(lambda p: _maschera_muta(p).fine(), (-0.115, -0.155, -0.035), (0.115, 0.155, 0.105), 0.0046, 1700, luce=(0.006, 0.018, 0.045), colori=0.5), G, (0.004, -0.018, 0.074), 1.10)
    N = V(0, 0.243, -0.040); ciuffo = _ciuffo(N, (0.38, 1.0, -0.42), 0.022, 0.085, 0.165, seme=1)
    def corda(p):
        d = np.minimum(_cerchio(p, N + V(0, 0.008, 0), (0.10, 1, -0.10), 0.0325, 0.0105), _cerchio(p, N + V(0, -0.010, 0), (-0.12, 1, 0.05), 0.0365, 0.0105)); n = N + V(0.040, 0.0, 0.022); d = np.minimum(d, ellissoide(p, tuple(n), (0.017, 0.016, 0.017)))
        for via, r in (([n, n + V(0.035, -0.035, 0.018), n + V(0.085, -0.120, 0.030), n + V(0.112, -0.220, 0.030), n + V(0.128, -0.330, 0.040)], 0.0082), ([n, n + V(0.040, -0.030, -0.014), n + V(0.085, -0.100, -0.028), n + V(0.108, -0.175, -0.034)], 0.0078)):
            d = np.minimum(d, _cordone(p, via, r, 6.0)); d = np.minimum(d, _nappa(p, tuple(via[-1]), (0.1, -1.0, 0.0), 0.055, 0.015))
        return d, {"gemma": np.ones(len(p)), "resta": np.ones(len(p))}
    k = _fai(corda, (-0.07, -0.16, -0.12), (0.21, 0.28, 0.07), 0.0062, 800, luce=(0.006, 0.014, 0.03)); return insieme5(f, ciuffo, _con(m), _con(k, lambda p: np.clip((0.05 - p[:, 1]) / 0.55, 0, 1)))


def _manica(r0, r1, lunga, cade, nu=18, nv=14, pieghe=0.007, orlo=None, apre=1.0, seme=0, cala=1.0, cupola=0.20, spalla=1.0, luce=1.0):
    """Una manica: chiusa a cupola attorno alla spalla (l'origine), poi giù fino al polso (-`lunga`); sotto il braccio la stoffa pende di `cade` (funzione di quanto è vicina al polso). Il peso è quanto pende, contato su `cala` metri."""
    u, v = _uv(nu, nv); a = u * T; g = np.clip(v / cupola, 0, 1) * np.pi / 2; w = np.clip((v - cupola) / (1 - cupola), 0, 1); y = np.where(v < cupola, r0 * spalla * np.cos(g), -lunga * w); r = np.where(v < cupola, r0 * np.sin(g), r0 + (r1 - r0) * liscio(0.0, 1.0, w)); c = np.cos(a); k = cade(w)
    sotto = np.clip(-c, 0, 1) ** 1.35; on = pieghe * (np.cos(a * 6 + 5 * w + seme) * 0.6 + np.cos(a * 11 - 7 * w + seme * 2) * 0.4) * (0.3 + 0.7 * w) * np.sin(g)
    P = np.stack([np.sin(a) * (r + on) * (1 - (1 - apre * 0.42) * sotto * np.clip(k / 0.25, 0, 1)) + 0.30 * pieghe * np.sin(w * 17 + seme) * sotto * k / 0.25, y, c * (r + on) - k * sotto], 2)
    pende = np.clip(k * sotto / cala, 0, 1); q = (k * sotto) / cala
    o = np.maximum(np.clip((w - 0.84) / 0.16, 0, 1) * 0.86, np.clip((q - 0.55) / 0.45, 0, 1.06) + 0.10 * np.cos(w * 31 + seme) * (q > 0.55)) if orlo is None else orlo(u, w, sotto)
    return _stoffa(P, o, pende, tonda=True, luce=luce * (0.80 + 0.20 * (1 - sotto)))


def _sacco(quanto, da=0.26, a=0.44):
    """Il taglio delle maniche di qui: dal gomito in giù pendono tutte uguali, come un sacco."""
    return lambda w: quanto * liscio(da, a, w) * (1 + 0.10 * np.sin(w * 9))


def cripta_destra():
    """Il braccio: la manica vuota, due ossa e una mano troppo lunga. Il polso è molle, le dita pendono."""
    m = _manica(0.072, 0.080, 0.52, _sacco(0.34), 18, 15, seme=1, cala=0.34)
    def f(p):
        dita = []
        for x, l, g in ((-0.032, 0.86, -0.34), (-0.011, 1.02, -0.12), (0.011, 1.06, 0.06), (0.032, 0.94, 0.26)):
            v = V(np.sin(g), -np.cos(g), 0); b = V(x * 0.55, -0.585, 0.0); n = b + v * 0.085 + V(0, 0, 0.004); m1 = n + (v * 0.94 + V(0, 0, -0.26)) * 0.074 * l; m2 = m1 + (v * 0.72 + V(0, 0, -0.62)) * 0.055 * l; dita.append([b, n, m1, m2, m2 + (v * 0.52 + V(0, 0, -0.80)) * 0.050 * l])
        dita.append([V(0.020, -0.580, -0.002), V(0.056, -0.626, -0.016), V(0.072, -0.680, -0.040), V(0.064, -0.722, -0.066)])
        s = _dita_osso(p, (0, -0.572, 0), None, dita, 0.0092)
        s.piu(catena(p, *curva([(0.014, -0.28, 0.006), (0.017, -0.42, 0.002), (0.013, -0.562, 0.0)], [0.0125, 0.0095, 0.0130], 4)), 0.004, 1); s.piu(catena(p, *curva([(-0.014, -0.28, -0.004), (-0.018, -0.43, -0.002), (-0.012, -0.562, 0.0)], [0.0105, 0.0085, 0.0110], 4)), 0.004, 1)
        return s.fine()
    fascia = [_nastro([(0.020, -0.505, 0.012), (-0.004, -0.515, 0.026), (-0.028, -0.525, 0.004), (-0.006, -0.535, -0.022), (0.026, -0.545, 0.000), (0.004, -0.552, 0.024), (-0.026, -0.560, 0.002)], 0.0115, lambda q: _verso(V(q[0], 0.0, q[2]) + 1e-5), 18, 1, None, 0.0),
              _nastro([(-0.024, -0.552, 0.000), (-0.040, -0.585, -0.020), (-0.050, -0.640, -0.075), (-0.044, -0.680, -0.155), (-0.056, -0.715, -0.245)], 0.0125, (-1, 0, 0.2), 9, 1, lambda t: np.clip(t * 1.25 - 0.25, 0, 1), lambda t: t * 0.9, girato=lambda t: 1.1 * np.sin(t * 5))]
    return insieme5(m, *fascia, _con(_fai(f, (-0.105, -0.875, -0.135), (0.100, -0.265, 0.035), 0.0056, 760, luce=(0.006, 0.014, 0.03), largo=0.010, intera=20)))


def cripta_sinistra():
    return _specchio(cripta_destra())


# ------------------------------------------------------------------ il Velo di Spore del Giardino
def _sposa(y):
    return (_perno(y, (1.56, 0.050), (1.50, 0.120), (1.44, 0.185), (1.36, 0.200), (1.20, 0.172), (1.00, 0.140), (0.90, 0.136), (0.70, 0.165), (0.40, 0.205), (0.05, 0.235), (-0.25, 0.250)),
            _perno(y, (1.56, 0.050), (1.50, 0.085), (1.44, 0.110), (1.36, 0.124), (1.20, 0.128), (1.00, 0.112), (0.90, 0.110), (0.70, 0.136), (0.40, 0.175), (0.05, 0.205), (-0.25, 0.215)),
            _perno(y, (1.56, 0.015), (1.44, 0.000), (1.20, 0.004), (0.90, 0.000), (0.40, -0.020), (-0.25, -0.050)))


def _mensole(p, dove, grana=0.0045):
    """I funghi a mensola che crescono sui tronchi: mezzi dischi uno sopra l'altro, l'orlo sottile, gli anelli degli anni. `dove` = [(attacco, verso, raggio)…]."""
    d = np.full(len(p), 9.0)
    for i, (c, verso, r) in enumerate(dove):
        z = _verso(V(verso[0], 0.0, verso[2])); x = np.cross(V(0, 1, 0), z); q = p - V(*c); a, h, b = q @ x, q[:, 1], q @ z; o = np.hypot(a * 0.86, b - 0.25 * r); alto = 0.30 * r * np.sqrt(np.clip(1 - (o / r) ** 2, 0, 1)) * (1 + 0.16 * np.cos(o / r * 21)) + 0.10 * r
        sotto = -0.10 * r - 0.20 * r * np.clip(1 - o / r, 0, 1) ** 0.8; m = np.maximum(np.maximum(h - alto + 0.10 * (b - 0.2 * r), sotto - h + 0.10 * (b - 0.2 * r)), o - r * (1 + 0.06 * np.cos(np.arctan2(a, b) * 7 + i * 2.0))); d = np.minimum(d, m * 0.72)
    return consuma(d, p, grana, 30.0, 31)


def spore_corpo():
    """Una sposa che nessuno è venuto a prendere: l'abito stretto, scuro, e sopra il velo aperto davanti, che dietro fa lo strascico. Non è più stoffa: è micelio, e dove le è marcito il petto c'è ancora un lume."""
    u, v = _uv(26, 17); a = u * T; y = 1.555 - 1.68 * v; rx, rz, cz = _sposa(y); giu = liscio(0.90, 0.0, y)
    on = np.cos(a * 9 + 0.6 * np.sin(y * 4)) * (0.003 + 0.017 * giu) + 0.006 * np.cos((y - 0.02 * np.cos(a * 2)) * T / 0.062) * np.exp(-((y - 0.97) / 0.085) ** 2)
    P = np.stack([np.sin(a) * (rx + on), y, np.cos(a) * (rz + on) + cz], 2); q = ((0.075, 1.325, 0.12), (0.015, 1.19, 0.13), 0.036); o = np.maximum(np.clip(1.04 - (y + 0.02 - 0.16 * (_caso(np.sin(a) * 2.4 + 5, np.cos(a) * 2.4 + 5, 13) - 0.3)) / 0.30, 0, 1.1), _squarcio(P, *q, 0.055, 14, 34.0))
    abito = _stoffa(P, o, np.clip((0.80 - y) / 0.95, 0, 1) ** 1.3, tonda=True, luce=0.46)
    # il velo: dalle spalle in giù, aperto davanti, con lo strascico
    u, v = _uv(36, 20); s = 2 * u - 1; y = 1.515 - 1.63 * v ** 0.94; rx, rz, cz = _sposa(y); giu = liscio(1.38, 0.10, y); coda = np.clip((0.95 - y) / 1.05, 0, 1); g = _perno(y, (1.52, 0.40), (1.42, 0.62), (1.10, 0.95), (0.60, 0.98), (-0.12, 0.84)); a = np.pi + s * (np.pi - g); dietro = np.clip(-np.cos(a), 0, 1)
    on = 0.030 + 0.075 * giu + (np.cos(a * 11 + 0.8 * np.sin(y * 3)) * 0.6 + np.cos(a * 19 + 1.9) * 0.4) * (0.004 + 0.034 * giu); bordo = np.exp(-((1 - np.abs(s)) / 0.05) ** 2)
    P = np.stack([np.sin(a) * (rx + on + 0.10 * coda ** 2), y + 0.035 * coda ** 2 * dietro, np.cos(a) * (rz + on) + cz - dietro ** 1.5 * (0.10 * coda + 0.42 * coda ** 2.4)], 2); fine = -0.08 + 0.34 * (1 - dietro) * (0.4 + 0.6 * np.cos(a) ** 2) + 0.20 * (_caso(np.sin(a) * 3 + 5, np.cos(a) * 3 + 5, 17) - 0.5)
    o = np.maximum(np.clip(1.04 - (y - fine) / 0.34, 0, 1.1), 0.66 * bordo * (1 - liscio(1.30, 1.45, y)))
    for c0, c1, r, sm in (((0.20, 0.62, -0.24), (0.26, 0.40, -0.24), 0.045, 21), ((-0.10, 0.92, -0.22), (-0.14, 0.76, -0.25), 0.035, 22), ((-0.30, 0.36, -0.10), (-0.32, 0.20, -0.12), 0.040, 23), ((0.02, 0.30, -0.46), (0.05, 0.12, -0.52), 0.050, 24), ((0.28, 0.98, 0.02), (0.30, 0.86, 0.02), 0.028, 25)):          # i buchi della tarma
        o = np.maximum(o, _squarcio(P, c0, c1, r, 0.06, sm, 26.0))
    velo = _stoffa(P, o, np.clip((1.30 - y) / 1.40, 0, 1) ** 1.5, luce=0.95, spigolo=0.5 * bordo, dentro=(0.0, 0.0))
    sp = lambda g, h, o=0.0: tuple(_su(_sposa, np.radians(g), h, o))
    def funghi(p):
        m = _mensole(p, [(sp(96, 1.455, 0.000), (1.0, 0, 0.10), 0.105), (sp(70, 1.405, 0.020), (0.8, 0, 0.60), 0.086), (sp(118, 1.375, 0.020), (0.9, 0, -0.55), 0.092), (sp(84, 1.335, 0.035), (1.0, 0, 0.20), 0.066), (sp(-104, 1.440, 0.004), (-1.0, 0, -0.15), 0.080), (sp(-84, 1.385, 0.020), (-1.0, 0, 0.35), 0.060), (sp(150, 1.215, 0.045), (0.45, 0, -1.0), 0.074), (sp(160, 1.150, 0.055), (0.30, 0, -1.0), 0.052)])
        c = np.full(len(p), 9.0)
        for x, h, z, r in ((0.052, 1.290, 0.066, 0.0150), (0.028, 1.262, 0.072, 0.0175), (0.058, 1.256, 0.060, 0.0130), (0.040, 1.228, 0.070, 0.0140), (0.016, 1.226, 0.064, 0.0110), (0.070, 1.318, 0.056, 0.0110), (0.036, 1.306, 0.058, 0.0100), (0.022, 1.196, 0.074, 0.0095)):          # dov'era il cuore: spore accese, in fondo
            c = np.minimum(c, ellissoide(p, (x, h, z), (r, r * 1.1, r * 0.9)))
        return np.minimum(m, c), {"gemma": (m < c) * 1.0, "rupe": (c <= m) * 1.0, "resta": np.ones(len(p))}
    fili = [_tubo([sp(g, h, 0.06), sp(g + 2, h - 0.5 * l, 0.085), sp(g - 1, h - l, 0.075)], [0.0042, 0.0034, 0.0012], 3, lambda t, l=l: 0.10 + 0.5 * t * l, 0, 0.9, n=3) for g, h, l in ((60, 1.36, 0.34), (78, 1.38, 0.46), (100, 1.40, 0.30), (-70, 1.35, 0.38), (-96, 1.38, 0.28), (150, 1.19, 0.40), (165, 1.12, 0.30), (126, 1.34, 0.42))]
    croce = [_tubo([a, b, c], [0.0042, 0.0030, 0.0040], 3, n=3) for a, b, c in (((0.030, 1.335, 0.124), (0.050, 1.290, 0.112), (0.098, 1.262, 0.112)), ((0.100, 1.320, 0.108), (0.050, 1.272, 0.116), (-0.006, 1.246, 0.130)), ((0.004, 1.290, 0.130), (0.036, 1.246, 0.112), (0.072, 1.205, 0.118)), ((-0.012, 1.206, 0.130), (0.030, 1.214, 0.116), (0.060, 1.178, 0.120)))]
    return insieme5(abito, velo, _con(_fai(funghi, (-0.33, 1.07, -0.28), (0.36, 1.52, 0.22), 0.0072, 1450, luce=(0.008, 0.022, 0.05), largo=0.016)), *fili, *croce)


def _volto_velato(nu=16, nv=18):
    """Sotto la garza tesa si indovina una faccia: due conche, il naso, una bocca aperta che la stoffa tappa."""
    u, v = _uv(nu, nv); x = (2 * u - 1) * 0.104; y = 0.155 - 0.335 * v; k = np.clip(1 - (x / 0.118) ** 2 - ((y - 0.005) / 0.205) ** 2, 0, 1); z = 0.118 * np.sqrt(k); ax = np.abs(x)
    z = z + 0.013 * np.exp(-((y - 0.047) / 0.013) ** 2) * np.exp(-((ax - 0.030) / 0.030) ** 2) - 0.019 * np.exp(-((ax - 0.037) / 0.0215) ** 2 - ((y - 0.016) / 0.0190) ** 2) + 0.019 * np.exp(-(x / 0.0105) ** 2) * liscio(0.050, -0.022, y) * liscio(-0.040, -0.026, y)
    z = z + 0.009 * np.exp(-((ax - 0.050) / 0.020) ** 2 - ((y + 0.022) / 0.018) ** 2) - 0.028 * np.exp(-(x / 0.0205) ** 2 - ((y + 0.078) / 0.0250) ** 2) + 0.010 * np.exp(-(x / 0.030) ** 2 - ((y + 0.122) / 0.016) ** 2)
    a = np.arctan2(x, -(y + 0.078)); d = np.hypot(x, y + 0.078); z = z + 0.0042 * np.cos(a * 10) * liscio(0.028, 0.050, d) * liscio(0.17, 0.07, d)                                         # le pieghe che tirano verso la bocca
    return _stoffa(np.stack([x, y, z], 2), np.clip((v - 0.86) / 0.14, 0, 1) * 1.0, np.clip((v - 0.7) / 0.3, 0, 1) * 0.15, luce=1.0, dentro=(0.0, 0.0, -0.3), fondo=0.9)


def spore_testa():
    """Il cappuccio tondo delle spose, quello che nasconde il viso fino a cose fatte. È cresciuto: sotto l'orlo ha messo le lamelle."""
    def guscio(nu, nv, k=1.0, giu=0.0):
        u, v = _uv(nu, nv); th = u * T; fi = 0.04 + v * (2.02 - 0.04); d = np.stack([np.sin(fi) * np.sin(th), np.sin(fi) * np.cos(th), np.cos(fi)], 2)                                      # l'asse del cappuccio guarda indietro e in su; la bocca avanti e in giù
        asse = _verso(V(0, 0.52, -0.85)); z = _verso(np.cross(V(1, 0, 0), asse)) * -1.0; x = V(1, 0, 0); q = d[..., 0:1] * x + d[..., 1:2] * z + d[..., 2:3] * asse
        orlo = liscio(0.82, 1.0, v); r = V(0.205, 0.205, 0.235) * k; P = q * r + V(0, 0.055, -0.005); P = P + q * (0.016 * orlo + 0.0055 * np.cos(th * 13 + 2 * np.sin(v * 7)) * liscio(0.15, 0.6, v) * (1 - 0.5 * orlo) + 0.012 * (_caso(d[..., 0] * 5 + 9, d[..., 1] * 5 + 9, 33) - 0.5))[..., None]
        P[..., 1] = np.minimum(P[..., 1], 0.262 + 0.15 * (P[..., 1] - 0.262)); return P, v, th
    P, v, th = guscio(32, 12); f = _stoffa(P, 0.60 * liscio(0.90, 1.0, v) + 0.25 * (_caso(np.cos(th) * 4 + 7, np.sin(th) * 4 + 7, 34) - 0.3) * liscio(0.9, 1.0, v), 0.0, tonda=True, luce=1.0, spigolo=0.5 * liscio(0.88, 1.0, v), dentro=(0.0, 0.05, 0.0))
    # le lamelle: dall'orlo verso il buio, attorno al volto
    P0, _, _ = guscio(48, 1, 0.985); P1 = P0[1] * 1.0; u = np.linspace(0, 1, 49); v2 = np.linspace(0, 1, 4)[:, None]; c = V(0, 0.000, 0.045); d = P1 - c; L = c + d[None] * (1 - 0.50 * v2)[..., None] + V(0, 0.02, -0.055) * (v2 ** 1.5)[..., None]; L = L + (d / np.linalg.norm(d, axis=1, keepdims=True))[None] * 0.0
    lam = _stoffa(L, 0.0, 0.0, 1, tonda=True, luce=np.where(np.arange(49) % 2 == 0, 0.92, 0.18)[None] * (1 - 0.85 * v2), dentro=(0.0, 0.0, 9.0)); buio = _stoffa(guscio(16, 6, 0.90)[0], 0.0, 0.0, tonda=True, luce=0.0, dentro=(0.0, 0.05, 0.0)); buio[2][:, 0] = 0.0; buio[2][:, 2] = 0.0
    viso = _posa(_volto_velato(), giro(0, 9), (0, -0.030, 0.030), 1.02)
    # il lembo che scende sulle spalle
    u, w = _uv(30, 7); s = 2 * u - 1; a = np.pi + s * (np.pi - 0.72); y = -0.045 - 0.25 * w; r = 0.165 + 0.100 * liscio(0, 1, w); on = 0.011 * np.cos(a * 13) * w; G = np.stack([np.sin(a) * (r * 1.12 + on), y, np.cos(a) * (r * 0.86 + on) - 0.030], 2)
    lembo = _stoffa(G, np.clip(w * 1.55 - 0.45 + 0.35 * (_caso(np.sin(a) * 4 + 3, np.cos(a) * 4 + 3, 36) - 0.5), 0, 1.08), 0.28 * w, luce=0.85, dentro=(0.0, 0.0))
    fili = []
    for i, k in enumerate((3, 7, 11, 15, 18, 21, 25, 29)):                                                                                                                 # dall'orlo pende ancora qualche filo
        q = P[-1, k]; l = 0.10 + 0.13 * ((i * 0.618) % 1.0); l *= 1.0 if q[1] < 0.10 else 0.45; fili.append(_tubo([q, q + V(0.004, -0.5 * l, 0.008), q + V(-0.003, -l, 0.002)], [0.0036, 0.0028, 0.0010], 3, lambda t, l=l: t * l, 0, 0.9, n=3))
    m = _con(_fai(lambda p: (_mensole(p, [((-0.150, 0.165, -0.060), (-1.0, 0, 0.1), 0.072), ((-0.178, 0.105, -0.010), (-1.0, 0, 0.45), 0.056), ((-0.165, 0.100, -0.120), (-0.9, 0, -0.5), 0.060)]), {"gemma": np.ones(len(p)), "resta": np.ones(len(p))}), (-0.27, 0.05, -0.21), (-0.08, 0.23, 0.08), 0.0066, 640, luce=(0.008, 0.02, 0.04)))
    return insieme5(f, lam, buio, viso, lembo, m, *fili)


def _mano_di_ife(specchio=1):
    """Cinque dita lunghissime, fatte di fili che si cercano."""
    r = []
    for i, (x, l, g) in enumerate(((-0.030, 0.95, -0.36), (-0.012, 1.10, -0.13), (0.008, 1.14, 0.05), (0.027, 1.02, 0.24))):
        v = V(np.sin(g), -np.cos(g), 0); b = V(x, -0.575, 0.0); k = b + v * 0.10 * l; r.append(_tubo([V(x * 0.4, -0.50, 0.0), b, k + V(0, 0, 0.010), k + v * 0.090 * l + V(0.006 * (-1) ** i, 0, -0.030), k + v * 0.165 * l + V(-0.004, 0, -0.088 * l)], [0.0070, 0.0098, 0.0078, 0.0056, 0.0014], 5, 0.0, 1, 0.95, n=3))
        r.append(_tubo([b + V(0.004, 0.02, 0.006), k + V(-0.006, 0.01, -0.006), k + v * 0.075 * l + V(0.010, 0, -0.008)], [0.0036, 0.0032, 0.0010], 3, 0.0, 1, 0.8, n=3))
    r.append(_tubo([(0.010, -0.52, 0.0), (0.034, -0.585, -0.008), (0.058, -0.640, -0.030), (0.060, -0.700, -0.070)], [0.0080, 0.0086, 0.0064, 0.0014], 5, 0.0, 1, 0.95, n=3)); return r


def spore_destra():
    m = _manica(0.064, 0.090, 0.50, _sacco(0.44, 0.10, 0.60), 18, 14, seme=3, cala=0.44); fili = []
    for i, (w, l) in enumerate(((0.55, 0.20), (0.72, 0.26), (0.88, 0.18), (0.98, 0.24))):
        y = -0.50 * w; fili.append(_tubo([(0.004, y, -0.30), (0.0, y - 0.01, -0.36 - 0.4 * l), (0.004, y, -0.40 - l)], [0.0036, 0.0028, 0.0010], 3, lambda t, l=l: 0.70 + t * l / 0.44, 0, 0.9, n=3))
    return insieme5(m, *_mano_di_ife(), *fili)


def spore_sinistra():
    """Al mignolo ha ancora il filo rosso: dall'altra parte non c'era nessuno."""
    return insieme5(_specchio(spore_destra()), _tubo([(0.055, -0.688, 0.008), (0.045, -0.690, 0.016), (0.040, -0.689, 0.004), (0.050, -0.692, -0.006), (0.058, -0.690, 0.006), (0.070, -0.720, -0.060), (0.060, -0.735, -0.170), (0.072, -0.745, -0.300), (0.062, -0.750, -0.420)], [0.0042] * 8 + [0.0020], 4, lambda t: np.clip(t - 0.4, 0, 1) * 1.5, 2, 1.0, n=3))


# ------------------------------------------------------------------ l'Anima del Miraggio della Distesa
def _asseto(y):
    return (_perno(y, (1.56, 0.060), (1.50, 0.115), (1.43, 0.200), (1.34, 0.205), (1.18, 0.165), (0.98, 0.118), (0.84, 0.112), (0.66, 0.140), (0.40, 0.165), (0.10, 0.150), (-0.25, 0.120)),
            _perno(y, (1.56, 0.060), (1.50, 0.085), (1.43, 0.112), (1.34, 0.130), (1.18, 0.122), (0.98, 0.092), (0.84, 0.088), (0.66, 0.110), (0.40, 0.130), (0.10, 0.120), (-0.25, 0.100)),
            _perno(y, (1.56, 0.020), (1.43, 0.000), (1.18, -0.016), (0.84, 0.000), (0.40, -0.010), (-0.25, -0.030)))


def _vento(forma, da=1.05, quanto=(0.42, -0.24), lungo=1.15):
    """Il vento della Distesa soffia sempre dalla stessa parte: più giù si va, più la figura è portata via."""
    P = forma[0].copy(); t = np.clip((da - P[:, 1]) / lungo, 0, 1.4) ** 1.9; P[:, 0] += quanto[0] * t; P[:, 2] += quanto[1] * t; return (P, *forma[1:])


def _sabbia(P, rada, peso=0.0, luce=1.0, dentro=(0.0, 0.0)):
    """Quello che cola: `rada` = quanti granelli mancano (0 fitta … 1 niente)."""
    f = _stoffa(P, 0.0, 0.0, 2, luce=luce, dentro=dentro); w = np.broadcast_to(peso, P.shape[:2]).reshape(-1); r = np.clip(np.broadcast_to(rada, P.shape[:2]), 0, 1).reshape(-1); return (*f[:4], np.stack([2.0 + np.clip(w, 0, 1), r], 1))


def miraggio_corpo():
    """Chi è morto di sete: le fasce sono rimaste avvolte, e dentro non c'è più nulla da tenere insieme. In fondo se ne va in sabbia."""
    peso = lambda y: np.clip((0.86 - y) / 1.0, 0, 1) ** 1.3; w = lambda y0, y1: (lambda t: peso(y0 + (y1 - y0) * t))
    fasce = [_elica(_asseto, 1.515, 0.30, 11.5, lambda t: 0.050 + 0.011 * np.sin(t * 41) - 0.012 * liscio(0.75, 1.0, t), 15, 0.000, 1, 0.016, 0.4, nu=2, peso=w(1.515, 0.30), bombo=0.007, orlo=lambda t: 0.50 + 0.16 * np.sin(t * 57) + 0.4 * liscio(0.94, 1.0, t)),
             _elica(_asseto, 0.98, 1.47, 4.2, lambda t: 0.034 + 0.006 * np.sin(t * 23), 15, 0.013, 5, 0.030, 2.2, nu=2, bombo=0.006, orlo=lambda t: 0.45 + 0.5 * liscio(0.10, 0.0, t) + 0.5 * liscio(0.92, 1.0, t)),
             _elica(_asseto, 0.94, 0.80, 2.6, 0.030, 15, 0.020, 8, 0.012, 0.9, nu=2, bombo=0.007, orlo=lambda t: 0.3 + 0.6 * liscio(0.95, 1.0, t))]
    # le code: strappate dal vento, ognuna lunga a modo suo
    for i, (g, h, l, k) in enumerate(((-150, 0.62, 0.72, 0.055), (-100, 0.50, 0.55, 0.045), (-55, 0.58, 0.64, 0.050), (-15, 0.44, 0.50, 0.046), (30, 0.55, 0.66, 0.052), (70, 0.64, 0.80, 0.050), (110, 0.52, 0.74, 0.056), (150, 0.60, 0.86, 0.052), (185, 0.48, 0.62, 0.048))):
        a = np.radians(g); q = [_su(_asseto, a, h, 0.004)]; via = V(0.16 + 0.10 * np.sin(a), 0, -0.10 + 0.08 * np.cos(a))
        for j in range(1, 5):
            t = j / 4.0; q.append(_su(_asseto, a, h, 0.012 + 0.03 * t) + V(0, -l * t, 0) + via * t ** 1.6 * l + V(0.03 * np.sin(j * 2.1 + i), 0, 0.03 * np.cos(j * 1.7 + i)))
        fasce.append(_nastro(q, lambda t, k=k: k * (1 - 0.25 * t), (np.sin(a), 0.1, np.cos(a)), 13, 2, lambda t: np.clip(0.42 + t * 0.74 - 0.10, 0, 1.06), lambda t, h=h, l=l: peso(h - l * t), bombo=0.012, girato=lambda t, i=i: 0.9 * t * np.sin(t * 4.5 + i * 1.7)))
    # un capo della cappa, gettato sulla spalla
    fasce += [_nastro([_su(_asseto, np.radians(g), h, o) for g, h, o in ((-60, 1.45, 0.02), (-20, 1.44, 0.035), (25, 1.465, 0.035), (62, 1.475, 0.03), (105, 1.44, 0.03), (140, 1.36, 0.05))] + [V(0.20, 1.20, -0.30), V(0.30, 1.05, -0.48), V(0.44, 0.98, -0.66)], lambda t: 0.072 + 0.022 * np.sin(t * 6), lambda q: _verso(V(q[0], 0.35, q[2] + 0.02)), 24, 3, lambda t: np.clip(0.34 + 0.76 * t ** 2.2, 0, 1.05), lambda t: np.clip((t - 0.52) / 0.48, 0, 1) * 0.55, bombo=0.016)]
    fasce = [_vento(x) for x in fasce]
    # la maschera di rame, scivolata sul petto: la faccia che aveva, lisciata dalla sabbia
    def maschera(p):
        q = specchia(p); q[:, 0] = q[:, 0] / (1.0 - 0.26 * liscio(0.0, -0.13, p[:, 1])); x, y, z = p.T; s = Pezzi(); s.piu(ellissoide(q, (0, 0, -0.040), (0.082, 0.118, 0.080)), 0.0, 1); s.piu(catena(q, *curva([(0.0, 0.040, 0.036), (0.030, 0.046, 0.032), (0.062, 0.026, 0.010)], [0.008, 0.010, 0.006], 4)), 0.014, 1)
        s.meno(ellissoide(q, (0.034, 0.012, 0.050), (0.0230, 0.0062, 0.060), giro(2, -7)), 0.002); s.piu(catena(p, *curva([(0, 0.040, 0.034), (0, 0.000, 0.046), (0, -0.026, 0.056), (0, -0.034, 0.046)], [0.006, 0.0065, 0.0095, 0.006], 4)), 0.009, 1)
        s.meno(ellissoide(p, (0, -0.066, 0.040), (0.0215, 0.0135, 0.060)), 0.003); s.piu(anello(p * V(1, 1.45, 1), (0, -0.0957, 0.0285), 2, 0.0250, 0.0042), 0.004, 1)                                   # la bocca è aperta: chiedeva
        s.d = np.maximum(s.d, -0.022 - z); s.d = consuma(s.d, p, 0.0016, 40.0, 51); s.meno(ellissoide(p, (-0.070, 0.082, 0.0), (0.030, 0.030, 0.05)) + 0.010 * (rumore(p, 60, 52) - 0.5), 0.001); return s.fine()
    G = giro(2, -17) @ giro(1, 10) @ giro(0, -9); dove = V(0.072, 1.225, 0.150); m = _posa(_fai(maschera, (-0.10, -0.13, -0.03), (0.10, 0.125, 0.065), 0.0050, 1050, luce=(0.006, 0.016, 0.04), colori=0.5), G, dove, 1.34); m[2][:, 0] *= 0.86          # il rame ha preso il verde
    lacci = [_tubo([dove + G @ V(k * 0.104, 0.026, 0.0), _su(_asseto, k * 0.75, 1.41, 0.020), _su(_asseto, k * 1.1, 1.49, 0.012)], [0.0045] * 3, 4, n=3) for k in (1, -1)]
    def fiasca(p):
        q = (p - V(-0.185, 0.700, 0.055)) @ giro(2, 158) @ giro(0, 12); d = ellissoide(q, (0, 0, 0), (0.060, 0.066, 0.040)); d = fondi(d, capsula(q, V(0, 0.055, 0), V(0, 0.096, 0), 0.016, 0.013), 0.010); d = np.minimum(d, anello(q, (0, 0.100, 0), 1, 0.0140, 0.0050)); d = np.maximum(d, -capsula(q, V(0, 0.06, 0), V(0, 0.13, 0), 0.0095, 0.0095))
        d = np.minimum(d, np.maximum(np.abs(np.abs(q[:, 0]) - 0.0) - 0.0055, np.abs(ellissoide(q, (0, 0, 0), (0.060, 0.066, 0.040))) - 0.0045)); return d, {"gemma": np.ones(len(p)), "resta": np.ones(len(p))}                                     # la borraccia, a testa in giù: l'ha vuotata da un pezzo
    b = _fai(fiasca, (-0.29, 0.57, -0.02), (-0.09, 0.79, 0.13), 0.0060, 420, luce=(0.006, 0.016, 0.03)); filo = [_tubo([(-0.120, 0.865, 0.075), (-0.150, 0.800, 0.085), (-0.170, 0.745, 0.082)], [0.0042] * 3, 4, n=3)]
    # la sabbia: dalla bocca della cappa giù per il petto, e in fondo, dove la figura finisce
    u, v = _uv(6, 26); y = 1.62 - 1.72 * v ** 1.1; l = 0.040 + 0.016 * np.sin(v * 9) + 0.060 * v ** 1.5; x = (2 * u - 1) * l - 0.062 + 0.045 * v + 0.016 * np.sin(v * 7); rx, rz, cz = _asseto(y); z = np.sqrt(np.clip(1 - (x / (rx + 0.03)) ** 2, 0.05, 1)) * (rz + 0.026) + cz + 0.050 * liscio(1.44, 1.60, y) + 0.040 * np.sin(np.clip(v * 1.2, 0, 1) * np.pi)
    sabbia = [_sabbia(np.stack([x, y, z], 2), 0.10 + 0.75 * np.abs(2 * u - 1) ** 2.0 + 0.45 * v ** 1.2, peso(y) * 0.8, dentro=(0.0, -0.1))]
    for k, (r, rd) in enumerate(((0.085, 0.50), (0.150, 0.74))):
        u, v = _uv(14, 9); a = u * T + k; y = 0.52 - 0.66 * v; q = r * (0.55 + 1.15 * v); sabbia.append(_sabbia(np.stack([np.sin(a) * q, y, np.cos(a) * q * 0.85 - 0.01], 2), rd + 0.30 * np.abs(2 * v - 1.05) ** 1.6 + 0.16 * np.sin(a * 3), peso(y)))
    return insieme5(*fasce, _con(m), *lacci, _con(b), *filo, *[_vento(x) for x in sabbia])


def miraggio_testa():
    """La cappa è rimasta in piedi da sola. Dalla bocca trabocca sabbia, e in fondo scotta ancora."""
    def sagoma(y):
        return (_perno(y, (0.255, 0.000), (0.235, 0.050), (0.19, 0.110), (0.10, 0.158), (0.00, 0.176), (-0.10, 0.182), (-0.17, 0.205), (-0.24, 0.255), (-0.33, 0.290)), _perno(y, (0.255, 0.000), (0.235, 0.060), (0.19, 0.130), (0.10, 0.182), (0.00, 0.196), (-0.10, 0.180), (-0.17, 0.168), (-0.24, 0.176), (-0.33, 0.196)),
                _perno(y, (0.255, -0.085), (0.19, -0.050), (0.10, -0.012), (0.00, 0.006), (-0.10, 0.002), (-0.24, -0.020), (-0.33, -0.030)))
    sagoma.cima = 0.255; fondo = lambda a: -0.235 - 0.06 * np.cos(a * 2 + 0.5) + 0.07 * (_caso(np.sin(a) * 3 + 4, np.cos(a) * 3 + 4, 61) - 0.5)
    apre = lambda y: np.where(y > 0.195, 0.0, _perno(np.clip(y, -0.30, 0.195), (0.195, 0.0), (0.165, 0.60), (0.08, 0.98), (-0.03, 1.00), (-0.10, 0.72), (-0.15, 0.30), (-0.30, 0.10)))
    f = _telo_capo(32, 18, sagoma, apre, fondo, 0.011, 9, 4, peso=(-0.15, 0.6), sfrangia=0.09)
    # i giri che tengono chiusa la cappa, e il capo della sciarpa che il vento si porta
    def gola(y):
        return (_perno(y, (0.0, 0.196), (-0.10, 0.196), (-0.17, 0.214), (-0.25, 0.262)), _perno(y, (0.0, 0.214), (-0.10, 0.198), (-0.17, 0.186), (-0.25, 0.190)), 0 * y)
    giri = [_elica(gola, -0.120, -0.185, 2.3, 0.032, 15, 0.004, 3, 0.010, 1.0, nu=2, bombo=0.009, orlo=lambda t: 0.4 + 0.5 * liscio(0.94, 1.0, t))]
    for q, l in (([(0.120, -0.150, -0.150), (0.24, -0.160, -0.26), (0.40, -0.120, -0.36), (0.58, -0.190, -0.44), (0.76, -0.160, -0.56)], 0.050), ([(0.135, -0.165, -0.120), (0.25, -0.230, -0.20), (0.36, -0.250, -0.30), (0.50, -0.340, -0.34)], 0.036)):
        giri.append(_nastro(q, lambda t, l=l: l * (1 - 0.2 * t), (-0.3, 0.75, 0.3), 14, 2, lambda t: np.clip(0.30 + 0.78 * t, 0, 1.06), lambda t: t * 0.75, bombo=0.014, girato=lambda t: 0.8 * np.sin(t * 7)))
    # il mucchio, in fondo al buio; l'orlo è basso, e trabocca
    u, v = _uv(14, 7); x = (2 * u - 1) * 0.135; z = -0.10 + 0.265 * v; y = -0.060 + 0.026 * np.cos(x * 20) - 0.60 * np.abs(x) ** 1.5 - 0.050 * v ** 2 + 0.010 * (_caso(x * 30, z * 30, 63) - 0.5); k = np.clip(1 - (x / 0.155) ** 2, 0, 1); mucchio = _stoffa(np.stack([x, y, z * (0.5 + 0.5 * k) + 0.012], 2), 0.0, 0.0, 2, luce=0.55 + 0.45 * (1 - v), dentro=(0.0, -0.5, 0.0))
    u, v = _uv(6, 8); x = (2 * u - 1) * (0.062 - 0.020 * v) - 0.030 - 0.022 * v; y = -0.095 - 0.170 * v ** 1.25; z = 0.166 + 0.045 * np.sin(np.clip(v * 1.5, 0, 1) * np.pi * 0.5) - 0.5 * x * x; cola = _sabbia(np.stack([x, y, z], 2), 0.04 + 0.70 * np.abs(2 * u - 1) ** 2.5, 0.0, dentro=(0.0, 0.0))
    return insieme5(f, *giri, mucchio, cola)


def _braccio_fasciato(seme, chiede):
    """Fasce avvolte a un braccio che non c'è; in fondo una mano secca. `chiede`: col palmo in su, e la sabbia le scappa fra le dita."""
    def b(y):
        return (_perno(y, (0.07, 0.030), (0.03, 0.068), (-0.06, 0.066), (-0.25, 0.050), (-0.42, 0.042), (-0.56, 0.032)), _perno(y, (0.07, 0.030), (0.03, 0.068), (-0.06, 0.066), (-0.25, 0.050), (-0.42, 0.042), (-0.56, 0.032)), 0 * y)
    r = [_elica(b, 0.062, -0.555, 8.5, lambda t: 0.041 + 0.008 * np.sin(t * 37 + seme), 11, 0.0, seme, 0.008, seme, nu=2, bombo=0.006, orlo=lambda t: 0.46 + 0.16 * np.sin(t * 49 + seme)), _elica(b, -0.40, -0.53, 2.2, 0.024, 11, 0.011, seme + 3, 0.010, 1.0 + seme, nu=2, bombo=0.005, orlo=lambda t: 0.3 + 0.6 * liscio(0.92, 1.0, t))]
    for w, l, k, g in ((-0.30, 0.34, 0.034, 0.5), (-0.44, 0.46, 0.030, -0.3), (-0.17, 0.26, 0.030, 0.1)):
        r.append(_nastro([(0.020, w, -0.045), (0.05, w - 0.02, -0.045 - 0.35 * l), (0.09 + 0.1 * g, w, -0.045 - 0.72 * l), (0.16, w - 0.03, -0.045 - l)], lambda t, k=k: k * (1 - 0.3 * t), (1, 0.2, 0.3), 9, 2, lambda t: np.clip(0.32 + 0.74 * t, 0, 1.06), lambda t, l=l: t * l / 0.34, bombo=0.008, girato=lambda t, g=g: 1.0 * np.sin(t * 5 + g * 4)))
    def f(p):
        dita = []
        for x, l, g in ((-0.030, 0.88, -0.30), (-0.010, 1.02, -0.10), (0.011, 1.04, 0.08), (0.031, 0.92, 0.28)):
            v = V(np.sin(g), -np.cos(g), 0); piega = (0.50, 0.95, 1.10) if chiede else (-0.30, -0.66, -0.84); c0 = V(x * 0.55, -0.585, 0.0); n = c0 + v * 0.082 + V(0, 0, 0.006 if chiede else 0.004); m1 = n + (v * 0.92 + V(0, 0, piega[0])) * 0.062 * l; m2 = m1 + (v * 0.72 + V(0, 0, piega[1])) * 0.046 * l; dita.append([c0, n, m1, m2, m2 + (v * 0.5 + V(0, 0, piega[2])) * 0.036 * l])
        k = 1 if chiede else -1; dita.append([V(0.020, -0.575, 0), V(0.054, -0.612, 0.018 * k), V(0.070, -0.655, 0.044 * k), V(0.066, -0.690, 0.070 * k)]); s = _dita_osso(p, (0, -0.566, 0), None, dita, 0.0104, 0.004); s.piu(ellissoide(p, (0, -0.625, 0), (0.034, 0.048, 0.013)), 0.012, 1); s.piu(capsula(p, V(0, -0.40, 0), V(0, -0.57, 0), 0.018, 0.016), 0.006, 1); return s.fine()
    r.append(_con(_fai(f, (-0.10, -0.80, -0.13), (0.105, -0.38, 0.14), 0.0062, 620, luce=(0.006, 0.014, 0.03), largo=0.010, intera=20)))
    return r


def miraggio_destra():
    """La destra chiede da bere. Le è rimasta in mano solo sabbia."""
    r = _braccio_fasciato(1, True); u, v = _uv(4, 12); w = (2 * u - 1) * (0.026 + 0.012 * v); P = np.stack([w, -0.655 - 0.030 * v, -0.010 - 0.62 * v ** 1.1], 2)
    r.append(_sabbia(P, 0.16 + 0.55 * np.abs(2 * u - 1) ** 2 + 0.55 * v ** 1.3, 0.10 + 1.75 * v, dentro=(0.0, 9.0, 0.0))); return insieme5(*r)


def miraggio_sinistra():
    return _specchio(insieme5(*_braccio_fasciato(4, False)))


# ------------------------------------------------------------------ Lian, la Dama della Luna
# È alta cinque metri (il client la ingrandisce 2,6 volte): qui le misure restano quelle di una persona, i dettagli no.
def _lian(y):
    return (_perno(y, (1.56, 0.058), (1.51, 0.110), (1.45, 0.185), (1.38, 0.222), (1.26, 0.198), (1.10, 0.150), (0.98, 0.140), (0.88, 0.148), (0.70, 0.205), (0.40, 0.300), (0.10, 0.385), (-0.20, 0.455)),
            _perno(y, (1.56, 0.058), (1.51, 0.080), (1.45, 0.108), (1.38, 0.128), (1.26, 0.138), (1.10, 0.122), (0.98, 0.118), (0.88, 0.126), (0.70, 0.172), (0.40, 0.260), (0.10, 0.345), (-0.20, 0.415)),
            _perno(y, (1.56, 0.012), (1.45, 0.000), (1.26, 0.006), (0.98, 0.000), (0.70, -0.010), (0.40, -0.035), (-0.20, -0.095)))


def _rete(u, v):
    return np.meshgrid(np.asarray(u, float), np.asarray(v, float))


def dama_veste():
    """Dodici vesti una sull'altra, come a corte: in fondo se ne contano gli orli. Sotto l'ultimo sono cuciti in fila i nomi che non ha voluto dare."""
    # gli orli: a ogni scalino comincia la veste che sta sotto
    alti = [1.555, 1.50, 1.43, 1.34, 1.24, 1.15, 1.07, 0.98, 0.90, 0.80, 0.69, 0.58, 0.48, 0.405]; orli = [0.345, 0.262, 0.180, 0.098]; righe = [(h, 0.0, 0) for h in alti]
    for n, h in enumerate(orli):
        r = -0.022 * n; m = (0, 1, 0, 1)[n]; righe += [(h + 0.030, r, m), (h, r, m), (h, r - 0.022, (1, 0, 1, 0)[n]), (h - 0.035, r - 0.022, (1, 0, 1, 0)[n])]
    righe += [(0.055, -0.088, 0), (0.010, -0.088, 0)]; y0 = np.array([r[0] for r in righe]); dentro = np.array([r[1] for r in righe]); mat = np.array([r[2] for r in righe]); u, y = _rete(np.linspace(0, 1, 45), y0); a = u * T; rx, rz, cz = _lian(y); giu = liscio(0.90, 0.10, y)
    on = (np.cos(a * 9 + 0.5 * np.sin(y * 3)) * 0.6 + np.cos(a * 17 + 1.2) * 0.4) * (0.002 + 0.026 * giu) + 0.004 * np.cos(a * 6 + 9 * y) * np.exp(-((y - 1.25) / 0.10) ** 2); k = on + dentro[:, None] + 0.020 * np.cos(a * 3 + 0.8) * giu * 0.5
    P = np.stack([np.sin(a) * (rx + k), y + 0.016 * np.cos(a * 4 + 0.5) * giu, np.cos(a) * (rz + k) + cz], 2); consumo = np.clip(1.0 - (y - (0.000 + 0.03 * np.cos(a * 5))) / 0.05, 0, 1.05)
    for n, h in enumerate(orli):                                                                                                                                                   # ogni orlo è logoro, ma di poco: sono stoffe buone
        consumo = np.maximum(consumo, np.where(np.abs(dentro[:, None] + 0.022 * n) < 1e-6, 0.80 * liscio(h + 0.030, h, y), 0.0))
    veste = _stoffa(P, consumo, np.clip((0.88 - y) / 1.0, 0, 1) ** 1.4, mat[:, None] * np.ones_like(u), tonda=True, luce=0.90)
    s = lambda g, h, o=0.0: _su(_lian, np.radians(g), h, o); pezzi = [veste]
    # i colli, uno dentro l'altro: a sinistra sopra a destra, da viva
    for n, (m, largo) in enumerate(((1, 0.014), (0, 0.016), (1, 0.011), (0, 0.016), (1, 0.019))):
        o = 0.006 + 0.005 * n; q = 11.0 * n
        pezzi.append(_nastro([s(-172, 1.575 - 0.010 * n, o + 0.016), s(-100 - q * 0.3, 1.560 - 0.016 * n, o + 0.014), s(-58 - q * 0.8, 1.500 - 0.010 * n, o + 0.006), s(-34 - q * 0.9, 1.40, o), s(-16 - q * 0.75, 1.27, o), s(8 - q * 0.5, 1.10, o)], largo, _fuori(_lian), 20, 2, None, 0.0, m, bombo=0.007))
        pezzi.append(_nastro([s(172, 1.575 - 0.010 * n, o + 0.018), s(100 + q * 0.3, 1.560 - 0.016 * n, o + 0.016), s(58 + q * 0.8, 1.500 - 0.010 * n, o + 0.008), s(34 + q * 0.9, 1.40, o + 0.002), s(16 + q * 0.75, 1.27, o + 0.003), s(-8 + q * 0.5, 1.10, o + 0.003)], largo, _fuori(_lian), 20, 2, None, 0.0, m, bombo=0.007))
    # la fascia alta, e il cordone: l'unico rosso
    u, v = _rete(np.linspace(0, 1, 37), np.linspace(0, 1, 8)); a = u * T; y = 1.115 - 0.225 * v; rx, rz, cz = _lian(y); k = 0.016 + 0.006 * np.sin(v * np.pi) + 0.0045 * np.cos(v * T * 2.5 + 0.5 * np.cos(a * 2)); pezzi.append(_stoffa(np.stack([np.sin(a) * (rx + k), y + 0.006 * np.cos(a * 2), np.cos(a) * (rz + k) + cz], 2), 0.0, 0.0, 0, tonda=True, luce=0.95, spigolo=0.3 * (np.abs(v - 0.5) > 0.45)))
    def cordone(p):
        d = _cordone(p, [s(g, 1.005 + 0.006 * np.cos(np.radians(g * 2)), 0.032) for g in np.linspace(0, 360, 17)], 0.0125, 16.0); n = s(0, 1.005, 0.050); d = np.minimum(d, np.minimum(_cerchio(p, n + V(0.022, 0.006, 0), (0.2, 0.3, 1), 0.019, 0.0085), _cerchio(p, n + V(-0.022, 0.006, 0), (-0.2, 0.3, 1), 0.019, 0.0085))); d = np.minimum(d, ellissoide(p, tuple(n), (0.017, 0.019, 0.017)))
        for via in ([n, s(-3, 0.93, 0.060), s(-6, 0.78, 0.055), s(-5, 0.60, 0.060), s(-7, 0.47, 0.050)], [n, s(4, 0.94, 0.060), s(7, 0.82, 0.055), s(6, 0.68, 0.060), s(8, 0.58, 0.050)]):
            d = np.minimum(d, _cordone(p, via, 0.0095, 12.0)); d = np.minimum(d, _nappa(p, tuple(via[-1]), (0.0, -1.0, 0.12), 0.120, 0.022))
        return d, {"rupe": np.ones(len(p)), "gemma": np.zeros(len(p)), "resta": np.ones(len(p))}
    pezzi.append(_con(_fai(cordone, (-0.20, 0.32, -0.17), (0.20, 1.05, 0.33), 0.0068, 1900, luce=(0.006, 0.014, 0.03)), lambda p: np.clip((0.88 - p[:, 1]) / 1.0, 0, 1) ** 1.2))
    # i nomi: listelli cuciti sotto l'orlo, che si vedono quando si solleva
    for i in range(26):
        g = i / 26 * T + 0.05 * np.sin(i * 2.3); rx, rz, cz = _lian(-0.05); c = V(np.sin(g) * (rx - 0.105), -0.005 - 0.012 * np.sin(i * 1.7), np.cos(g) * (rz - 0.105) + cz); n = _verso(V(np.sin(g), 0.0, np.cos(g))); l = np.cross(V(0, 1, 0), n); w, h = 0.0165, 0.112 + 0.018 * np.sin(i * 3.1); u, v = _rete(np.linspace(-1, 1, 4), np.linspace(0, 1, 8)); segno = (np.abs(u) < 0.5) * ((np.arange(8) + i) % 3 > 0)[:, None] * (v > 0.15) * (v < 0.92)
        G = c + l * (u * w)[..., None] + V(0, -1, 0) * (v * h)[..., None] + n * (0.010 * np.sin(v * 3 + i) * v)[..., None]; pezzi.append(_stoffa(G, 0.0, 0.92 + 0.08 * v, 1, luce=1.0 - 0.85 * segno, dentro=(0.0, 0.0), fondo=0.0))
    # l'acqua dello stagno, che non finisce mai di scolare
    u, v = _rete(np.linspace(0, 1, 27), np.linspace(0, 1, 5)); a = u * T; y = 0.06 - 0.30 * v; rx, rz, cz = _lian(np.full_like(y, 0.02)); pezzi.append(_con_rada(np.stack([np.sin(a) * (rx - 0.060), y, np.cos(a) * (rz - 0.060) + cz], 2), 0.955 + 0.03 * v, 0.90, 1))
    return insieme5(*pezzi)


def _con_rada(P, rada, peso, materia):
    """Gocce (o grani) di una materia a scelta, in caduta su una superficie chiusa attorno all'asse."""
    f = _stoffa(P, 0.0, 0.0, materia, tonda=True, dentro=(0.0, 0.0)); n = P.shape[0] * P.shape[1]; return (*f[:4], np.stack([2.0 + np.broadcast_to(peso, P.shape[:2]).reshape(-1) * 1.0, np.clip(np.broadcast_to(rada, P.shape[:2]), 0, 1).reshape(-1)], 1))


def dama_manto():
    """La sopravveste, aperta davanti, con lo strascico. Si muove piano: è rimasta come quando era nell'acqua."""
    u = np.concatenate([[0, 0.006, 0.030, 0.0345, 0.0380], np.linspace(0.062, 0.938, 40), [0.9620, 0.9655, 0.970, 0.994, 1.0]]); v = np.concatenate([np.linspace(0, 0.915, 26), [0.944, 0.949, 0.954, 0.960, 0.982, 1.0]]); u, v = _rete(u, v); s = 2 * u - 1; y = 1.520 - 1.575 * v ** 0.93; rx, rz, cz = _lian(y); giu = liscio(1.20, 0.05, y); coda = np.clip((0.95 - y) / 1.07, 0, 1)
    g = _perno(y, (1.53, 0.66), (1.45, 0.78), (1.20, 0.98), (1.00, 1.02), (0.60, 0.92), (0.20, 0.80), (-0.13, 0.78)); a = np.pi + s * (np.pi - g); dietro = np.clip(-np.cos(a), 0, 1); largo = np.abs(np.sin(a))
    on = 0.026 + 0.085 * giu + (np.cos(a * 10 + 0.9 * np.sin(y * 2.6)) * 0.55 + np.cos(a * 17 + 1.9 - y) * 0.45) * (0.003 + 0.046 * giu ** 1.2) * liscio(1.0, 0.90, np.abs(s)); onda = 0.050 * np.sin(a * 5 + 1.0) * coda ** 2 + 0.022 * np.sin(a * 11) * coda ** 3; on = on + 0.064 * largo ** 2 * np.exp(-((y - 1.400) / 0.065) ** 2)
    P = np.stack([np.sin(a) * (rx + on + (0.10 + 0.12 * largo) * coda ** 1.8), y + onda + 0.05 * dietro * coda ** 2, np.cos(a) * (rz + on) + cz - dietro ** 1.4 * (0.12 * coda + 0.66 * coda ** 2.3)], 2); bordo = np.minimum(u, 1 - u)
    m = np.where((bordo < 0.0305) | (v > 0.958), 1, 0); m = np.where((((bordo > 0.0295) & (bordo < 0.0350)) & (v < 0.956)) | ((v > 0.947) & (v < 0.956) & (bordo > 0.0295)), 2, m); fine = 0.03 * (_caso(np.sin(a) * 3 + 5, np.cos(a) * 3 + 5, 71) - 0.5); o = np.maximum(0.90 * liscio(0.958 + fine, 1.0, v), 0.55 * liscio(0.006, 0.0, bordo))
    for c0, c1, r, sm in (((0.30, 0.16, -0.70), (0.24, -0.02, -0.82), 0.050, 72), ((-0.42, 0.28, -0.30), (-0.47, 0.06, -0.38), 0.040, 73), ((0.56, 0.20, -0.10), (0.60, -0.02, -0.12), 0.045, 74), ((-0.12, 0.10, -0.86), (-0.16, -0.05, -0.95), 0.040, 75)):
        o = np.maximum(o, _squarcio(P, c0, c1, r, 0.06, sm, 20.0))
    f = _stoffa(P, o, np.clip((1.30 - y) / 1.42, 0, 1) ** 1.5, m, luce=0.98, spigolo=0.25 * (bordo < 0.03), dentro=(0.0, 0.0)); pezzi = [f]
    q = P[-1]; d = np.linalg.norm(np.diff(q, axis=0), axis=1)                                                                                                                    # dall'orlo dello strascico, le gocce
    G = np.stack([q * V(0.98, 1, 0.98) + V(0, 0.02 - 0.20 * k, 0) for k in np.linspace(0, 1, 4)]); h = _stoffa(G[:, ::2], 0.0, 0.0, 1, dentro=(0.0, 0.0)); w = np.repeat(np.linspace(0.965, 0.99, 4), G[:, ::2].shape[1]); pezzi.append((*h[:4], np.stack([np.full(len(w), 2.97), w], 1))); return insieme5(*pezzi)


def _viso_lian(x, y):
    """Quanto sporge la maschera in ogni punto: un viso di donna a occhi bassi. Le misure sono vere (alta 25 cm)."""
    ax = np.abs(x); G = lambda cx, cy, rx, ry, px=ax: np.exp(-((px - cx) / rx) ** 2 - ((y - cy) / ry) ** 2)
    z = 0.088 * np.sqrt(np.clip(1 - (x / 0.104) ** 2 - ((y - 0.010) / 0.160) ** 2, 0.02, 1)); z = z + 0.0040 * G(0.030, 0.050, 0.034, 0.014) - 0.0105 * G(0.036, 0.024, 0.024, 0.0155) + 0.0085 * G(0.0365, 0.0165, 0.0170, 0.0098)                     # fronte, conche, palpebre chiuse
    z = z + 0.0060 * np.exp(-(x / 0.0078) ** 2) * liscio(0.056, 0.020, y) * liscio(-0.032, -0.022, y) + 0.0150 * np.exp(-(x / 0.0094) ** 2) * liscio(0.036, -0.020, y) * liscio(-0.033, -0.024, y) + 0.0050 * G(0.0105, -0.0225, 0.0060, 0.0070)                     # il naso, sottile
    z = z + 0.0075 * G(0.049, -0.014, 0.028, 0.026) - 0.0040 * G(0.0, -0.040, 0.0050, 0.0080, x) + 0.0100 * G(0.0, -0.108, 0.024, 0.016, x)                                              # guance, il solco sul labbro, il mento
    sopra = -0.0545 + 0.0036 * np.cos(x / 0.0068) * np.exp(-(x / 0.014) ** 2) - 0.10 * ax * ax / 0.024; taglio = -0.0625 - 0.0016 * np.cos(x * 260) * np.exp(-(x / 0.016) ** 2) + 0.9 * ax * ax / 0.024 * 0.10; m = np.clip(1 - (x / 0.0265) ** 2, 0, 1)
    z = z + 0.0058 * m ** 0.5 * (np.exp(-((y - (sopra + taglio) / 2) / 0.0052) ** 2) + 1.15 * np.exp(-((y - taglio + 0.0078) / 0.0066) ** 2)) - 0.0050 * m * np.exp(-((y - taglio) / 0.0016) ** 2); labbra = (ax < 0.0262) & (y < sopra + 0.0012) & (y > taglio - 0.0140 * m ** 0.6)
    ciglia = 0.0092 - 0.0085 * np.clip(1 - ((ax - 0.0365) / 0.0235) ** 2, 0, 1) + 0.10 * np.clip(ax - 0.050, 0, 1); riga = (np.abs(y - ciglia) < 0.0021 - 0.03 * np.abs(ax - 0.040) * 0.5) & (ax > 0.0155) & (ax < 0.0610); z = z - 0.0022 * np.exp(-((y - ciglia) / 0.0020) ** 2) * (ax > 0.014) * (ax < 0.062)
    return z, labbra, riga


BUCO = [(0.014, 0.060), (0.034, 0.088), (0.046, 0.140), (0.120, 0.130), (0.120, -0.020), (0.074, -0.040), (0.060, -0.018), (0.046, -0.022), (0.030, 0.000), (0.012, 0.006), (0.020, 0.030)]


def _poligono(x, y, punti):
    """Distanza (negativa dentro) da un contorno spezzato."""
    d = np.full(len(x), 9.0); dentro = np.zeros(len(x), bool); n = len(punti)
    for i in range(n):
        (ax, ay), (bx, by) = punti[i], punti[(i + 1) % n]; ex, ey = bx - ax, by - ay; wx, wy = x - ax, y - ay; t = np.clip((wx * ex + wy * ey) / (ex * ex + ey * ey), 0, 1); d = np.minimum(d, np.hypot(wx - t * ex, wy - t * ey)); c = (ay > y) != (by > y); dentro ^= c & (x < (bx - ax) * (y - ay) / (by - ay + 1e-12) + ax)
    return np.where(dentro, -d, d)


def dama_testa():
    """La maschera è di porcellana, e un pezzo non c'è più: dietro non c'è un viso, c'è il fondo dello stagno con la luna dentro."""
    def maschera(p):
        x, y, z = p.T; h, labbra, riga = _viso_lian(x, y); k = 1.0 - 0.26 * liscio(0.0, -0.13, y) - 0.05 * liscio(0.06, 0.13, y); contorno = ellissoide(np.stack([x / k, y, 0 * z], 1), (0, 0.006, 0), (0.0885, 0.1320, 1.0)); d = np.maximum(np.maximum((z - h) * 0.74, (h - 0.0115 - z) * 0.74), contorno)
        for via in ([(0.014, 0.058), (-0.004, 0.072), (-0.018, 0.098), (-0.040, 0.118)], [(0.013, 0.004), (0.000, -0.020), (-0.014, -0.034), (-0.022, -0.062), (-0.040, -0.084)], [(0.060, -0.020), (0.050, -0.046), (0.054, -0.070), (0.040, -0.104)], [(-0.018, 0.098), (-0.052, 0.090), (-0.070, 0.066)], [(0.020, 0.030), (0.000, 0.034), (-0.012, 0.030)]):
            q = np.stack([x, y, 0 * x], 1); d = np.maximum(d, -(catena(q, *curva([(a, b, 0.0) for a, b in via], [0.0021] * (len(via) - 1) + [0.0008], 3)) - 0.0004))                                                                            # le crepe passano da parte a parte
        buco = _poligono(x, y, BUCO) + 0.004 * (rumore(p, 90, 81) - 0.5); d = np.maximum(d, -buco); m = np.ones(len(p))
        q = np.stack([x - 0.043, y - 0.024, 0 * x], 1); luce = np.maximum(np.maximum(np.hypot(q[:, 0], q[:, 1]) - 0.0200, 0.0190 - np.hypot(q[:, 0] - 0.0035, q[:, 1] - 0.0105)), np.abs(z - 0.022) - 0.0045); m = np.where(luce < d, 2.0, m); d = np.minimum(d, luce)
        return d, {"gemma": (m == 1) * 1.0, "rupe": (m == 2) * 1.0, "resta": np.ones(len(p))}
    viso = _fai(maschera, (-0.098, -0.135, -0.020), (0.098, 0.145, 0.118), 0.0030, 4200, luce=(0.005, 0.012, 0.030), largo=0.008, colori=0.9, intera=20)
    posa = lambda f: (*_posa(f[:4], giro(0, 10), (0, -0.012, 0.052), 1.08), np.zeros((len(f[0]), 2))); pezzi = [posa(viso)]; su = lambda x, y, o: _viso_lian(x.ravel(), y.ravel())[0].reshape(x.shape) + o
    x, v = _rete(np.linspace(-0.0225, 0.0225, 15), [0, 0.45, 0.5, 0.55, 1.0]); k = np.clip(1 - (x / 0.0225) ** 2, 0, 1); arco = -0.0562 + 0.0030 * np.cos(x / 0.0052) * np.exp(-(x / 0.0125) ** 2); taglio = -0.0625 - 0.0012 * np.cos(x * 260) * np.exp(-(x / 0.016) ** 2) + 0.0032 * (x / 0.0225) ** 2; sotto = taglio - 0.0098 * k ** 0.62
    y = np.where(v < 0.5, taglio + (np.maximum(arco, taglio) - taglio) * (1 - v / 0.5), taglio + (sotto - taglio) * (v - 0.5) / 0.5); pezzi.append(posa(_stoffa(np.stack([x, y, su(x, y, 0.0022 + 0.0020 * k ** 0.5)], 2), luce=1.0 - 0.8 * (np.abs(v - 0.5) < 0.04), dentro=(0.0, 0.0, -0.3), fondo=0.0)))          # le labbra, strette e nere d'inchiostro
    x, v = _rete(np.linspace(-0.0665, -0.0140, 15), [-1, 0, 1]); k = (x + 0.0665) / 0.0525; y = 0.0092 - 0.0088 * np.clip(1 - ((-x - 0.0375) / 0.0240) ** 2, 0, 1) + 0.16 * np.clip(-x - 0.0520, 0, 1) + v * 0.0021 * np.clip(np.sin(np.pi * np.clip(k, 0.02, 0.98)), 0, 1) ** 0.5 * (1.15 - 0.55 * k); pezzi.append(posa(_stoffa(np.stack([x, y, su(x, y, 0.0015)], 2), luce=1.0, dentro=(0.0, 0.0, -0.3), fondo=0.0)))          # le ciglia dell'occhio chiuso
    # il buio dietro
    u, v = _uv(14, 10); th = u * T; fi = v * np.pi * 0.62; b = _stoffa(np.stack([np.sin(fi) * np.sin(th) * 0.088, np.sin(fi) * np.cos(th) * 0.130 - 0.004, 0.035 - 0.060 * np.cos(fi)], 2), 0.0, 0.0, tonda=True, luce=0.0, dentro=(0.0, 0.0, 9.0)); b[2][:, 0] = 0.0; b[2][:, 2] = 0.0; pezzi.append(b)
    # i capelli: la scriminatura in mezzo, poi giù dritti; davanti due bande lunghe ai lati del viso, sulle spalle si fermano, dietro comincia la chioma
    u = np.linspace(0, 1, 73); v = np.concatenate([np.linspace(0, 0.30, 10), np.linspace(0.30, 1.0, 20)[1:]]); u, v = _rete(u, v); s = 2 * u - 1; w = np.clip((v - 0.30) / 0.70, 0, 1); fi = np.clip(v / 0.30, 0, 1) * np.pi / 2; lungo = np.abs(s); g0 = 0.63 * liscio(0.16, 0.30, v); a = np.pi + s * (np.pi - 0.01 - g0); da = np.abs((a + np.pi) % T - np.pi)
    fine = -0.56 + 0.05 * np.cos(da * 9) + 0.33 * liscio(1.02, 1.20, da); y = np.where(v < 0.30, 0.030 + 0.172 * np.cos(fi), 0.030 + (fine - 0.030) * w); giu = np.clip((-0.04 - y) / 0.5, 0, 1); rx = 0.122 + 0.018 * liscio(0.02, -0.15, y) + 0.055 * giu; rz = 0.152 + 0.030 * liscio(0.02, -0.15, y) + 0.070 * giu
    cio = (0.0044 * np.cos(da * 23 + 2 * np.sin(y * 9)) + 0.0032 * np.cos(da * 47 + 3 * y)) * liscio(0.04, 0.25, v) - 0.010 * np.exp(-((1 - lungo) / 0.035) ** 2) * liscio(0.24, 0.10, v); P = np.stack([np.sin(a) * (rx + cio) * np.sin(fi), y, np.cos(a) * (rz + cio) * np.sin(fi) - 0.030 + 0.010 * giu], 2)
    orlo = np.clip((w - 0.94) / 0.06, 0, 1) * (0.74 + 0.24 * np.cos(da * 31)); pezzi.append(_stoffa(P, orlo, np.clip((-0.05 - y) / 0.75, 0, 1) ** 1.3, luce=0.95, dentro=(0.0, 0.0)))
    return insieme5(*pezzi)


def dama_chioma():
    """I capelli, lunghi più di lei, posati sullo strascico. In fondo li tiene un nodo di carta: su quella carta un nome c'era, e l'acqua se l'è preso."""
    u, v = _uv(40, 36); s = 2 * u - 1; y = 0.085 - 1.62 * v; largo = _perno(v, (0.0, 0.112), (0.10, 0.150), (0.22, 0.200), (0.45, 0.215), (0.70, 0.160), (0.86, 0.060), (0.89, 0.056), (1.0, 0.110)); curvo = _perno(v, (0.0, 0.110), (0.15, 0.115), (0.5, 0.075), (0.86, 0.030), (1.0, 0.035))
    def manto(h):
        ry = h + 1.66; rx, rz, cz = _lian(ry); coda = np.clip((0.95 - ry) / 1.07, 0, 1); return -(rz + 0.026 + 0.085 * liscio(1.20, 0.05, ry)) + cz - 0.12 * coda - 0.66 * coda ** 2.3 - 0.02
    z = np.minimum(_perno(v, (0.0, -0.130), (0.08, -0.172), (0.20, -0.200), (0.45, -0.230), (1.0, -0.300)), manto(y) - 0.052)
    cio = (0.0085 * np.cos(s * 17 + 1.4 * np.sin(v * 5)) + 0.0050 * np.cos(s * 39 - 2 * v)) * liscio(0.0, 0.2, v) * (1 - 0.5 * liscio(0.7, 0.88, v)); P = np.stack([s * largo + 0.014 * np.sin(v * 5 + 0.5), y + 0.0 * s, z + curvo * s ** 2 * 1.15 - cio], 2); o = np.clip((v - 0.945) / 0.055, 0, 1) * (0.70 + 0.34 * np.cos(s * 14 + 1))
    peso = np.clip((-0.02 - y) / 1.50, 0, 1) ** 1.25; f = _stoffa(P, o, peso, luce=0.92, dentro=(0.0, 0.0, 0.6)); yc = 0.085 - 1.62 * 0.875; c = V(0.014 * np.sin(0.875 * 5 + 0.5), yc, float(manto(np.float64(yc))) - 0.052); p0 = float(np.clip((-0.02 - yc) / 1.50, 0, 1) ** 1.25)
    def nodo(p):
        q = p - c; d = np.maximum(ellissoide(q * V(1, 0.0, 1), (0, 0, 0), (0.066, 1.0, 0.036)), np.abs(q[:, 1]) - 0.026) - 0.004; d = np.minimum(d, ellissoide(q, (0, 0, -0.040), (0.018, 0.024, 0.016)))
        for k in (1, -1):
            d = np.minimum(d, np.maximum(scatola((q - V(k * 0.050, 0.006, -0.046)) @ giro(2, k * 16) @ giro(1, k * 12), (0, 0, 0), (0.046, 0.020, 0.0030), 0.002), -9)); d = np.minimum(d, scatola((q - V(k * 0.026, -0.070, -0.046)) @ giro(2, k * 14), (0, 0, 0), (0.016, 0.060, 0.0028), 0.002))
        return d, {"gemma": np.ones(len(p)), "resta": np.ones(len(p))}
    return insieme5(f, _con(_fai(nodo, tuple(c - V(0.115, 0.145, 0.075)), tuple(c + V(0.115, 0.040, 0.050)), 0.0052, 700, luce=(0.006, 0.014, 0.03)), lambda p: np.full(len(p), p0)))


FALCE = V(0.0, 1.735, -0.300)


def _luna(p):
    """La falce: quello che resta di un disco. Davanti e dietro è pietra di luna, coi suoi mari; dove si era spezzata l'hanno saldata con l'oro. Da una parte il pezzo non è tornato al suo posto."""
    q = p - FALCE; x, y = q[:, 0], q[:, 1]; via = V(np.cos(np.radians(-38)), np.sin(np.radians(-38))); R = 0.640; o = np.hypot(x, y); g = np.degrees(np.arctan2(y, x)); dentro = np.hypot(x - 0.190 * via[0], y - 0.190 * via[1])
    sottile = 0.030 * np.clip(1 - (o / R) ** 6, 0, 1) ** 0.5 + 0.010; mari = 0.010 * (rumore(p * V(1, 1, 0.3), 6.0, 91) - 0.5) + 0.005 * (rumore(p, 19.0, 92) - 0.5); d = np.maximum(np.maximum(o - R, 0.560 - dentro), np.abs(q[:, 2]) - sottile - mari)
    for cx, cy, r in ((-0.46, 0.30, 0.055), (-0.56, 0.06, 0.038), (-0.28, 0.50, 0.046), (-0.40, 0.42, 0.024), (-0.50, -0.16, 0.030), (-0.10, 0.575, 0.030), (-0.47, 0.17, 0.018), (-0.60, 0.19, 0.020)):                                                          # i crateri, da tutte e due le parti
        e = np.hypot(x - cx, y - cy); d = np.maximum(d, -(np.hypot(e, (np.abs(q[:, 2]) - 0.052) * 1.5) - r * 0.92)) if False else d + 0.014 * np.exp(-(e / (r * 0.75)) ** 2) - 0.006 * np.exp(-((e - r) / (r * 0.30)) ** 2)
    return d * 0.86, x, y, q[:, 2], g


def _crepa(x, y, punti, largo, p, seme):
    q = np.stack([x, y, 0 * x], 1); return catena(q, *curva([(a, b, 0.0) for a, b in punti], [largo] * len(punti), 3)) + 0.006 * (rumore(p, 40, seme) - 0.5)


TAGLI = [[(-0.28, 0.62), (-0.265, 0.52), (-0.30, 0.45), (-0.27, 0.36)], [(-0.70, -0.02), (-0.58, 0.00), (-0.52, -0.035), (-0.44, -0.02)], [(-0.60, 0.34), (-0.50, 0.24), (-0.42, 0.24), (-0.34, 0.16)]]
PEZZO = [(0.085, 0.72), (0.100, 0.600), (0.075, 0.560), (0.105, 0.46), (0.330, 0.40), (0.335, 0.500), (0.300, 0.540), (0.345, 0.66)]


def _spessa(x, y):
    """Dove finisce la pietra, in ogni punto della falce: quanto è spessa davanti e dietro."""
    z = np.linspace(0.075, 0.0, 76); p = np.stack([np.repeat(x, 76), np.repeat(y, 76), np.tile(z, len(x))], 1) + FALCE; d = _luna(p)[0].reshape(len(x), 76); k = np.argmax(d < 0, 1); return np.where((d < 0).any(1), z[k], 0.0)


def dama_falce():
    """Il pezzo di luna che manca alla Porta: ce l'ha lei, e non lo rende. Lo tengono graffe d'oro e catenelle."""
    def f(p):
        d, x, y, z, g = _luna(p); rotto = _poligono(x, y, PEZZO) + 0.012 * (rumore(p, 30, 95) - 0.5); d = np.maximum(d, -rotto); m = (np.abs(rotto) < 0.011) & (np.abs(z) < 0.021) & (d > -0.02); return d, {"rupe": m * 1.0, "gemma": np.zeros(len(p)), "resta": np.ones(len(p))}
    luna = _con(_fai(f, (-0.68, 1.06, -0.37), (0.64, 2.42, -0.23), 0.0105, 4200, luce=(0.012, 0.030, 0.08), largo=0.03, colori=0.6)); pezzi = [luna]
    for i, t in enumerate(TAGLI):                                                                                                                                                # la saldatura d'oro dentro la crepa, e di traverso le graffe
        c = np.array(curva([(a, b, 0.0) for a, b in t], [1.0] * len(t), 7)[0]); c = c + np.stack([0.006 * np.sin(np.arange(len(c)) * 1.9 + i), 0.006 * np.cos(np.arange(len(c)) * 2.7 + i), 0 * c[:, 0]], 1); c = c[_luna(c + FALCE)[0] < 0.004]; z = _spessa(c[:, 0], c[:, 1])
        for lato in (1, -1):
            pezzi.append(_striscia(c + np.stack([0 * z, 0 * z, lato * (z + 0.0005)], 1) + FALCE, np.tile(V(0, 0, lato), (len(c), 1)), lambda k: 0.0085 * (1 + 0.45 * np.sin(k * 23 + i)) * np.clip(np.minimum(k, 1 - k) * 12 + 0.35, 0, 1), 2, None, 0.0, 1, 0.0050, 0.95, 0.5))
            for k in (0.30, 0.72):
                a = V(*t[1], 0) * (1 - k) + V(*t[2], 0) * k; v = _verso(V(t[2][0] - t[1][0], t[2][1] - t[1][1], 0)); w = V(-v[1], v[0], 0) + v * 0.25 * np.sin(i * 3 + k * 9); q = np.array([a + w * o for o in (-0.050, -0.043, 0.0, 0.043, 0.050)]); alto = np.maximum(_spessa(q[:, 0], q[:, 1]), 0.02) + V(-0.014, 0.0055, 0.0085, 0.0055, -0.014, )
                pezzi.append(_tubo([tuple(o + V(0, 0, lato * h) + FALCE) for o, h in zip(q, alto)], [0.0075, 0.0080, 0.0070, 0.0080, 0.0075], 5, 0.0, 1, 0.95, n=2))
    via = V(np.cos(np.radians(-38)), np.sin(np.radians(-38)), 0)
    for n, (g, b, giu) in enumerate(((197, (-0.130, 1.465, -0.060), 0.06), (167, (-0.050, 1.765, -0.030), 0.10), (106, (-0.020, 1.775, -0.030), 0.05), (43, (0.050, 1.770, -0.030), 0.12), (27, (0.130, 1.465, -0.060), 0.13))):
        r = V(np.cos(np.radians(g)), np.sin(np.radians(g)), 0); e = r * (0.190 * (r @ via) + np.sqrt(0.560 ** 2 - 0.190 ** 2 * (1 - (r @ via) ** 2))) + FALCE; k = np.linspace(0, T, 9)                                          # l'orlo di dentro, all'angolo g: lì un occhiello passa dalle due parti
        pezzi.append(_anellino(e + r * (np.cos(k) * 0.027)[:, None] + V(0, 0, 1) * (np.sign(np.sin(k)) * np.abs(np.sin(k)) ** 0.6 * 0.047)[:, None], np.cross(r, V(0, 0, 1)), 0.0052, 1, 4)); a, b = e - r * 0.030, V(*b)
        pezzi.append(_catenella([tuple(a * (1 - q) + b * q - V(0, giu * 4 * q * (1 - q), 0)) for q in np.linspace(0, 1, 7)], seme=n))
    return insieme5(*pezzi)


def dama_scheggia():
    """Il pezzo che non sta al suo posto: quando si prepara a colpire si allontana, e torna col colpo. L'origine nel suo mezzo."""
    def f(p):
        d, x, y, z, g = _luna(p); rotto = _poligono(x, y, PEZZO) + 0.012 * (rumore(p, 30, 95) - 0.5); d = np.maximum(d, rotto + 0.010); m = np.where((rotto > -0.022) & (np.abs(z) < 0.021), 2.0, 0.0); return d, {"gemma": np.zeros(len(p)), "rupe": (m == 2) * 1.0, "resta": np.ones(len(p))}
    g = _fai(f, (0.04, 2.08, -0.37), (0.40, 2.42, -0.23), 0.0085, 760, luce=(0.012, 0.030, 0.08), largo=0.02, colori=0.6); return _con((g[0] - SCHEGGIA, *g[1:4]))


SCHEGGIA = FALCE + V(0.205, 0.560, 0.0)


def dama_manica_destra():
    """Le maniche arrivano in terra, e sembrano vuote."""
    u = np.linspace(0, 1, 27); cup = np.linspace(0, 0.14, 4); w = np.concatenate([cup, 0.14 + 0.86 * np.array([0.06, 0.13, 0.20, 0.27, 0.34, 0.41, 0.48, 0.55, 0.62, 0.69, 0.76, 0.83, 0.895, 0.940, 0.950, 0.975, 1.0])]); u, v = _rete(u, w); a = u * T; g = np.clip(v / 0.14, 0, 1) * np.pi / 2; w = np.clip((v - 0.14) / 0.86, 0, 1); r0, r1, lunga = 0.068, 0.112, 0.640
    y = np.where(v < 0.14, 0.60 * r0 * np.cos(g), -lunga * w); r = np.where(v < 0.14, r0 * np.sin(g), r0 + (r1 - r0) * liscio(0.0, 1.0, w)); c = np.cos(a); sotto = np.clip(-c, 0, 1) ** 1.15; k = 0.94 * liscio(0.16, 0.50, w) * (1 - 0.06 * w); on = 0.008 * (np.cos(a * 6 + 4 * w) * 0.6 + np.cos(a * 11 - 6 * w) * 0.4) * (0.3 + 0.7 * w) * np.sin(g); pg = 0.022 * np.sin(w * 15 + 0.7) * sotto + 0.010 * np.sin(w * 31) * sotto
    P = np.stack([np.sin(a) * (r + on) * (1 - 0.62 * sotto * np.clip(k / 0.4, 0, 1)) + pg, y, c * (r + on) - k * sotto], 2); alto = liscio(-0.24, 0.02, y); P[..., 1] += 0.42 * P[..., 0] * alto; P[..., 0] += 0.060 * alto; q = k * sotto / 0.94; orlo = np.maximum(0.80 * liscio(0.955, 1.0, w), np.clip((q - 0.90) / 0.10, 0, 1) * (0.84 + 0.18 * np.cos(w * 23)))
    m = np.where(w > 0.9475, 1, 0); m = np.where((q > 0.905) & (w > 0.3), 1, m); return _stoffa(P, orlo, np.clip(q, 0, 1), m, tonda=True, luce=0.96, spigolo=0.2 * (w > 0.95))


def dama_manica_sinistra():
    return _specchio(dama_manica_destra())


def dama_mano_destra():
    """Una mano di bambola, di porcellana, e su ogni dito un ditale d'argento lungo un palmo."""
    def f(p):
        s = Pezzi(); s.piu(capsula(p, V(0, -0.47, 0), V(0, -0.585, 0), 0.0200, 0.0175), 0.0, 1); s.piu(ellissoide(p, (0.0, -0.625, 0.0), (0.0300, 0.0430, 0.0135)), 0.014, 1)
        for x, l, g in ((-0.0245, 0.92, -0.20), (-0.0080, 1.04, -0.07), (0.0090, 1.02, 0.05), (0.0250, 0.84, 0.19)):
            v = V(np.sin(g), -np.cos(g), 0.0); b = V(x, -0.655, 0.0); n = b + v * 0.036 * l + V(0, 0, 0.005); k = n + (v + V(0, 0, -0.16)) * 0.026 * l; s.piu(capsula(p, b, n, 0.0085, 0.0078), 0.005, 1); s.piu(capsula(p, n, k, 0.0078, 0.0070), 0.002, 1)
            t = k + (v + V(0, 0, -0.30)) * 0.050 * l; e = t + (v * 0.95 + V(0, 0, -0.75)) * 0.055 * l; s.piu(catena(p, *curva([tuple(k - v * 0.006), tuple(t), tuple(e)], [0.0098, 0.0066, 0.0012], 5)), 0.0, 0); s.piu(_cerchio(p, k - v * 0.004, v + V(0, 0, -0.2), 0.0088, 0.0026), 0.0, 0)
        b = V(0.022, -0.605, -0.004); n = V(0.048, -0.640, -0.018); s.piu(capsula(p, b, n, 0.0100, 0.0080), 0.006, 1); s.piu(catena(p, *curva([tuple(n), (0.061, -0.682, -0.036), (0.060, -0.728, -0.068)], [0.0096, 0.0064, 0.0012], 5)), 0.0, 0); return s.fine()
    return _con(_fai(f, (-0.085, -0.845, -0.110), (0.090, -0.455, 0.030), 0.0046, 1700, luce=(0.005, 0.012, 0.026), largo=0.009, colori=0.7, intera=20))


def dama_mano_sinistra():
    return _specchio(dama_mano_destra())


# ------------------------------------------------------------------ lo Stendardo dei Caduti
def _palo(y):
    """L'asta non è mai stata dritta: dove la piega è più secca qualcuno ci ha fermato un colpo."""
    return _perno(y, (3.60, 0.000), (3.20, 0.000), (2.70, 0.012), (2.10, 0.048), (1.64, 0.084), (1.34, 0.052), (0.70, 0.012), (0.00, 0.000), (-0.30, 0.000)), 0.016 * np.sin(y * 1.7)


ELMO = V(0.0, 3.400, 0.030); KE = 1.58; GE = giro(0, 7) @ giro(1, -7) @ giro(2, -9)


def _freccia(punta, verso, lunga=0.56, rotta=False, peso=0.0, giri=0.0):
    """Una freccia piantata: la punta non si vede più. `rotta`: è rimasta mezza asta."""
    v = _verso(V(*verso)); a = V(*punta); l = lunga * (0.45 if rotta else 1.0); x = _verso(np.cross(v, V(0.31, 0.92, 0.22))); y = np.cross(v, x); pezzi = [_tubo([tuple(a), tuple(a - v * l)], [0.0085, 0.0085 if not rotta else 0.0045], 4, peso, 2, 0.9, n=1)]
    if not rotta:
        for k in range(3):
            g = giri + k * T / 3; w = x * np.cos(g) + y * np.sin(g); q = a - v * l; P = np.stack([np.stack([q + v * (0.150 - 0.006 * m) + w * 0.0, q + v * 0.105 + w * 0.040, q + v * 0.018 + w * 0.044, q + w * 0.0]) for m in (0, 1)], 1); P[:, 1] = np.stack([q + v * 0.150, q + v * 0.100, q + v * 0.040, q]); pezzi.append(_con(_stoffa(P, 0.0, 0.0, 1, luce=0.9, dentro=tuple(q - np.cross(v, w)), fondo=0.0), peso))
    return insieme5(*pezzi)


def stendardo_asta():
    """In cima all'asta c'è l'elmo del suo ultimo portatore, e lui è ancora dentro: la punta lo passa da parte a parte. Chi passa per la radura vede una bandiera; poi la bandiera guarda."""
    def testa(p):
        q = (p - ELMO) @ GE / KE; x, y, z = q.T; n = q / np.maximum(np.linalg.norm(q, axis=1, keepdims=True), 1e-6); am = np.zeros(len(p))
        for c, r, h in (((0.105, 0.080, 0.045), 0.050, 0.026), ((-0.060, 0.115, 0.075), 0.040, 0.020), ((-0.120, 0.045, -0.030), 0.046, 0.022)):                                          # le botte
            am += h * np.exp(-(np.linalg.norm(q - V(*c), axis=1) / r) ** 2)
        w = q + n * am[:, None]; c, a, h, r = _coppa(w, 0.138, 8, 1.06); c = np.minimum(c, np.hypot(h - 0.140, y - 0.004) - 0.0100); te = np.maximum(np.maximum((np.abs(y - 0.002 + 0.55 * (h - 0.139)) - 0.0062) * 0.9, h - 0.176 + 0.05 * (1 - np.cos(a))), np.maximum(0.132 - h, 0.55 - np.cos(a))); c = np.minimum(c, te)
        nu, pu = _nuca(w, 4, 0.143, 0.036, 0.55, -0.02); morso = np.linalg.norm((q - V(-0.150, -0.118, -0.060)) * V(1, 0.9, 1), axis=1) - 0.066 + 0.030 * (rumore(p, 16, 102) - 0.5); nu = np.maximum(nu, -morso); pu = np.maximum(pu, -morso - 0.002)          # le lame della nuca, e il morso che manca
        ali = np.maximum(np.abs(np.hypot(x, z / 1.06) - 0.158 - 0.35 * np.clip(-y, 0, 1)) - 0.0066, np.hypot((a - 1.02) * 0.150, (y + 0.006) * 0.95) - 0.040); c = np.minimum(c, ali)                                                          # l'aletta di sinistra; quella di destra non c'è più
        po = np.minimum(capsula(q, V(0.0, 0.040, 0.146), V(0.0, 0.088, 0.152), 0.017, 0.013), np.minimum(capsula(q, V(0, 0.076, 0.152), V(0.034, 0.098, 0.150), 0.0120, 0.0100), capsula(q, V(0, 0.076, 0.152), V(-0.036, 0.096, 0.150), 0.0120, 0.0090)))          # il portacimiero
        co = catena(q * V(1, 1, 0.55), *curva([(0.030, 0.096, 0.0825), (0.105, 0.142, 0.0800), (0.168, 0.228, 0.0720), (0.172, 0.345, 0.0600)], [0.0125, 0.0215, 0.0180, 0.0020], 5)); mo = np.maximum(catena(q * V(1, 1, 0.55), *curva([(-0.030, 0.094, 0.0825), (-0.086, 0.126, 0.0800), (-0.140, 0.184, 0.0760)], [0.0120, 0.0200, 0.0185], 5)), -(q @ _verso(V(-0.75, 0.55, 0.1))) * -1.0 - 0.156 + 0.034 * (rumore(p, 26, 103) - 0.5)); c = np.minimum(np.minimum(c, po), np.minimum(co, mo))          # un corno intero, uno mozzo
        ferro = np.minimum(consuma(np.minimum(c, nu) * KE, p, 0.0045, 15, 104), 9.0); k = (q - V(0.002, -0.066, 0.020)) @ giro(0, 2) / 1.16; t = _teschio(k, 0.030); k2 = specchia(k); t.meno(ellissoide(k2, (0.031, -0.004, 0.047), (0.0175, 0.0155, 0.022)), 0.0, 0); t.piu(ellissoide((k2 - V(0.0305, -0.0075, 0.0325)) @ giro(2, 17), (0.0, 0.0, 0.0), (0.0122, 0.0060, 0.0075)) + 0.0036 * (rumore(p, 80, 118) - 0.5), 0.0, 1); osso = t.d * KE * 1.16          # due tizzoni in fondo alle orbite, sotto l'arcata
        y0 = p[:, 1]; w0 = 0.056 * np.clip((3.945 - y0) / 0.17, 0, 1) ** 0.8 * (1 - 0.55 * liscio(3.76, 3.66, y0)); la = np.maximum(np.maximum(np.abs(p[:, 2] + 0.004) * 0.95 + 0.26 * np.abs(p[:, 0]) - 0.0150, np.abs(p[:, 0]) - w0), np.maximum(3.52 - y0, y0 - 3.95)); la = np.maximum(la, -(np.hypot(p[:, 0] - 0.058, y0 - 3.800) - 0.020)); la = np.minimum(la, np.maximum(np.hypot(p[:, 0], p[:, 2]) - 0.030, np.maximum(3.45 - y0, y0 - 3.70)))          # la punta, con la sua tacca
        ferro = np.minimum(ferro, la); m = np.where(ferro < osso, 0.0, np.where(t.m == 1, 2.0, 1.0)); cuci = pu * KE; m = np.where(cuci < np.minimum(ferro, osso), 1.0, m); d = np.minimum(np.minimum(ferro, osso), cuci)
        return d, {"gemma": (m == 1) * 1.0, "rupe": (m == 2) * 1.0, "resta": np.ones(len(p))}
    pezzi = [_con(_fai(testa, (-0.38, 2.98, -0.38), (0.40, 4.02, 0.42), 0.0100, 5600, luce=(0.012, 0.034, 0.10), largo=0.03, colori=0.55))]
    y = np.array([-0.29, -0.02, 0.05, 0.30, 0.62, 0.95, 1.20, 1.40, 1.55, 1.64, 1.74, 1.95, 2.30, 2.70, 3.05, 3.50]); x, z = _palo(y); pezzi.append(_tubo([tuple(k) for k in np.stack([x, y, z], 1)], [0.004, 0.036, 0.046, 0.044, 0.043, 0.042, 0.041, 0.040, 0.0375, 0.0355, 0.0375, 0.039, 0.038, 0.037, 0.037, 0.036], 7, n=1))
    for h, r in ((0.10, 0.058), (0.52, 0.054), (1.82, 0.050), (2.86, 0.050)):                                                                                                   # le ghiere
        x, z = _palo(np.float64(h)); pezzi.append(_tubo([(x, h - 0.030, z), (x, h - 0.026, z), (x, h + 0.026, z), (x, h + 0.030, z)], [0.036, r, r, 0.036], 8, n=1))
    for sx, y0 in ((-1, 3.085), (1, 3.060)):                                                                                                                                   # i due ganci della traversa
        pezzi.append(_tubo([(sx * 0.040, y0 - 0.05, 0.03), (sx * 0.085, y0 - 0.055, 0.052), (sx * 0.100, y0 - 0.005, 0.056), (sx * 0.070, y0 + 0.045, 0.030)], [0.012, 0.013, 0.012, 0.006], 5, n=3))
    return insieme5(*pezzi)


TELO_ALTO, TELO_LUNGO = 3.010, 2.26


def _telo(u, v):
    """Dove sta la stoffa: appesa alla traversa per i lacci; gli ultimi due da una parte hanno ceduto, e quell'angolo cade."""
    s = 2 * u - 1; ceduto = liscio(0.56, 1.0, u) ** 1.5; x = -0.755 * (1 - u) + 0.735 * u - 0.10 * ceduto; top = TELO_ALTO - 0.018 * np.abs(np.sin(u * np.pi * 7)) - 0.40 * ceduto; l = TELO_LUNGO * (1 - 0.06 * np.cos(u * 9)) - 0.30 * ceduto
    x = x * (1 - 0.10 * np.sin(v * np.pi * 0.5)) + 0.035 * np.sin(v * 3.4 + 0.6) * v; y = top - l * v; onda = (np.cos(s * 9.5 + 1.7 * v + 0.6) * 0.6 + np.cos(s * 16 - 2.2 * v) * 0.4) * (0.016 + 0.052 * v) + ceduto * 0.05 * np.sin(v * 9 + 4 * u); return np.stack([x, y, -0.095 - 0.10 * np.sin(v * np.pi * 0.8) * (1 - 0.5 * s ** 2) + onda], -1)


def stendardo_telo():
    """Il telo, la traversa che gli fa da spalle, le frecce che ci sono rimaste. Alla traversa sono appese le piastrine: ognuna è uno che si è arreso al nome scritto sulla bandiera."""
    u, v = _uv(32, 26); P = _telo(u, v); lato = np.minimum(u, 1 - u); n = _caso(u * 7 + 3, v * 1.2, 111); o = 1.06 * liscio(0.70 + 0.34 * (n - 0.35), 1.0, v); o = np.maximum(o, liscio(0.030 + 0.16 * np.clip(_caso(v * 7, np.sign(u - 0.5) * 3, 112) - 0.34, 0, 1), 0.0, lato) * (0.62 + 0.5 * v))
    for c0, c1, r, sm in (((-0.42, 1.52, -0.18), (-0.36, 1.26, -0.20), 0.085, 113), ((0.33, 1.34, -0.18), (0.40, 0.82, -0.20), 0.042, 114), ((-0.10, 1.12, -0.20), (-0.02, 0.98, -0.20), 0.060, 115), ((0.50, 2.46, -0.15), (0.47, 2.14, -0.15), 0.026, 116), ((-0.60, 2.16, -0.15), (-0.58, 2.06, -0.15), 0.040, 117)):
        o = np.maximum(o, _squarcio(P, c0, c1, r, 0.140, sm, 14.0))
    pezzi = [_stoffa(P, o, v ** 1.15, 0, luce=1.0, dentro=(0.0, 0.0, -9.0), fondo=1.3)]; su = lambda a, b: _telo(np.array([a]), np.array([b]))[0]
    for k, a in enumerate((0.015, 0.155, 0.300, 0.440, 0.585)):                                                                                                                  # i lacci che tengono
        q = su(a, 0.0); pezzi.append(_nastro([tuple(q + V(0, -0.030, 0.006)), (q[0], 3.055, -0.052), (q[0] + 0.006, 3.112, -0.005), (q[0] + 0.004, 3.070, 0.046), (q[0], 3.010, 0.006)], 0.021, lambda c: _verso(V(0, c[1] - 3.060, c[2] - 0.002)), 8, 1, None, 0.0, 1, luce=0.95))
    for a, l in ((0.735, 0.20), (0.900, 0.15)):                                                                                                                                  # … e i due che hanno ceduto
        x = su(a, 0.0)[0] + 0.03; pezzi.append(_nastro([(x, 3.050, -0.046), (x + 0.004, 3.108, 0.000), (x, 3.060, 0.046), (x + 0.01, 3.060 - l * 0.6, 0.050), (x - 0.01, 3.060 - l, 0.044)], 0.019, lambda c: _verso(V(0, max(c[1], 3.02) - 3.055, c[2] + 0.01)), 9, 1, lambda t: 0.9 * liscio(0.86, 1.0, t), lambda t: 0.10 * liscio(0.5, 1.0, t), 1))
    # la traversa: un ramo appena squadrato; da una parte si è schiantata
    pezzi.append(_tubo([(-0.930, 3.070, 0.018), (-0.895, 3.050, 0.014), (-0.60, 3.062, 0.004), (-0.20, 3.066, 0.000), (0.20, 3.062, 0.000), (0.58, 3.046, -0.004), (0.800, 3.020, -0.010), (0.850, 3.040, -0.004)], [0.006, 0.036, 0.040, 0.043, 0.043, 0.040, 0.036, 0.012], 6, 0.0, 2, 0.92, n=2))
    for g, d in ((0.72, 0.0), (0.84, 0.010), (-0.74, 0.004), (-0.86, -0.008)):                                                                                                    # la legatura, in croce
        k = np.linspace(0, T, 11); w = V(np.sin(g), np.cos(g), 0); pezzi.append(_anellino(V(0.0 + d, 3.064, 0.006) + w * (np.cos(k) * 0.066)[:, None] + V(0, 0, 1) * (np.sin(k) * 0.060)[:, None], np.cross(w, V(0, 0, 1)), 0.0125, 1, 4))
    # le fasce attorno al ferro: dove la si impugnava
    def fascia(da, a, giri, seme, materia, luce, largo=0.046):
        f_ = _elica(lambda y: (0.043 + 0 * y, 0.043 + 0 * y, 0 * y), da, a, giri, largo, 9, 0.006, seme, 0.008, materia=materia, bombo=0.004, luce=luce); x, z = _palo(f_[0][:, 1]); f_[0][:, 0] += x; f_[0][:, 2] += z; return f_
    pezzi += [fascia(1.48, 0.98, 6.2, 3, 1, 0.95), fascia(2.56, 2.18, 4.6, 8, 0, 0.62)]; x, z = _palo(np.float64(1.0))
    pezzi.append(_nastro([(x + 0.045, 1.01, z + 0.02), (x + 0.085, 0.96, z + 0.05), (x + 0.085, 0.80, z + 0.07), (x + 0.110, 0.62, z + 0.05)], 0.027, (0.35, 0.0, 1.0), 9, 2, lambda t: 1.05 * liscio(0.70, 1.0, t), lambda t: 0.20 * t, 1, bombo=0.004))
    x, z = _palo(np.float64(2.2)); pezzi.append(_nastro([(x - 0.045, 2.20, z + 0.02), (x - 0.090, 2.14, z + 0.05), (x - 0.100, 1.96, z + 0.07), (x - 0.090, 1.80, z + 0.06)], 0.024, (-0.35, 0.0, 1.0), 8, 2, lambda t: 1.05 * liscio(0.72, 1.0, t), lambda t: 0.18 * t, 0, bombo=0.004, luce=0.7))
    # le piastrine, coi loro nomi
    for i, (x, l, g) in enumerate(((-0.845, 0.30, 0.3), (-0.770, 0.46, -0.2), (-0.665, 0.24, 0.1), (-0.520, 0.38, 0.35), (-0.395, 0.22, -0.3), (-0.215, 0.33, 0.15), (0.190, 0.25, -0.25), (0.325, 0.42, 0.2), (0.470, 0.28, -0.1), (0.610, 0.50, 0.25), (0.690, 0.31, -0.35), (0.775, 0.40, 0.1))):
        z = 0.050 + 0.008 * np.sin(i * 2.7); y0 = 3.050 - 0.030 * max(x, 0); w, h = 0.0290 + 0.0035 * np.sin(i * 1.9), 0.118 + 0.016 * np.sin(i * 3.1); pezzi.append(_tubo([(x, y0 + 0.03, 0.02), (x, y0, z), (x, y0 - l, z)], [0.0055, 0.0055, 0.0050], 3, lambda t, l=l: l / TELO_LUNGO * np.clip((t - 0.3) / 0.7, 0, 1), 1, 0.85, n=1))
        a, b = _rete(np.linspace(-1, 1, 5), np.linspace(0, 1, 9)); segno = (np.abs(a) < 0.6) * ((np.arange(9) * 7 + i * 5 + (np.arange(5)[None, :] * 3)[0][:, None] * 0).ravel()[:9] % 3 > 0)[:, None] * (b > 0.14) * (b < 0.90); C_ = V(x, y0 - l, z); d = V(np.cos(g), 0, -np.sin(g)); e = V(np.sin(g), 0, np.cos(g)); taglio = 0.16 * np.abs(a) * (b < 0.01)
        for faccia in (1, -1):
            pezzi.append(_stoffa(C_ + d * (a * w)[..., None] + V(0, -1, 0) * ((b + taglio) * h)[..., None] + e * (faccia * 0.0052), 0.0, (l + b * h) / TELO_LUNGO, 2, luce=1.0 - 0.86 * segno * (faccia > 0), spigolo=0.5 * (np.abs(a) > 0.9), dentro=tuple(C_ - e * faccia * 0.3), fondo=0.0))
    # le frecce: nessuno le ha tolte
    for (a, b), verso, lunga, rotta in (((0.24, 0.30), (0.20, -0.30, -1.0), 0.58, False), ((0.70, 0.20), (-0.30, -0.35, -1.0), 0.54, False), ((0.38, 0.55), (0.05, -0.20, -1.0), 0.56, True), ((0.60, 0.44), (-0.15, 0.25, 1.0), 0.56, False), ((0.16, 0.50), (0.25, 0.20, 1.0), 0.52, False)):
        pezzi.append(_freccia(tuple(su(a, b) + _verso(V(*verso)) * 0.11), verso, lunga, rotta, b ** 1.15, a * 9))
    for punta, verso, lunga, rotta in (((-0.46, 3.062, 0.0), (0.35, -0.55, -1.0), 0.54, False), ((-0.110, 3.560, 0.030), (0.80, -0.36, -0.45), 0.56, False), ((0.10, 3.500, -0.16), (-0.40, -0.25, 1.0), 0.54, True), ((0.10, 1.58, 0.0), (-0.70, -0.50, -0.45), 0.50, True)):
        pezzi.append(_freccia(punta, verso, lunga, rotta, 0.0, punta[0] * 9))
    return insieme5(*pezzi)


# ------------------------------------------------------------------ le armi che nessuno impugna più
def _manico(s, p, da, a, r, giri=34.0):
    """L'impugnatura fasciata di cuoio (seconda materia)."""
    y = p[:, 1]; an = np.arctan2(p[:, 2], p[:, 0]); s.piu(np.maximum(np.hypot(p[:, 0], p[:, 2] * 1.12) - r * (1 + 0.10 * np.cos(an + T * giri * y)), np.maximum(da - y, y - a)), 0.0, 1)


def _brace(d, x, y, z, vie, p, seme, fondo=0.006):
    """Una crepa nella lama, con la brace in fondo: la lama spaccata, e quello che c'è dentro."""
    q = np.stack([x, y, 0 * x], 1); c = np.full(len(x), 9.0)
    for via in vie:
        c = np.minimum(c, catena(q, *curva([(a, b, 0.0) for a, b, _ in via], [r for _, _, r in via], 4)))
    c = c + 0.004 * (rumore(p, 60, seme) - 0.5); return np.maximum(d, -c), np.maximum(np.maximum(d + fondo, c - 0.002), np.abs(z) - 0.0035)


def _acciaio(forma):
    """Il ferro di una lama è ancora quasi tutto nudo: la ruggine sta a chiazze, non dappertutto."""
    c = forma[2].copy(); f = (c[:, 1] > 0.5) & (c[:, 3] > 0.5); c[f, 2] = np.clip(c[f, 2] * 0.85 + 0.34, 0, 1); return (*forma[:2], c, *forma[3:])


def _coda(y0, lunga, seme=0, largo=0.019, x=0.0):
    """Lo straccio legato all'elsa. Pende verso la punta: queste armi stanno a testa in giù."""
    return _nastro([(x, y0, 0.022), (x + 0.030, y0 + 0.03, 0.040), (x + 0.040 + 0.01 * np.sin(seme), y0 + lunga * 0.5, 0.044), (x + 0.030, y0 + lunga, 0.036)], largo, (0.3, 0.0, 1.0), 9, 2, lambda t: 1.05 * liscio(0.62, 1.0, t), lambda t: t ** 1.2, 1, bombo=0.004)


def caduto_spada():
    """Due fili, tutti e due rovinati: a ogni tacca c'è stato un altro ferro. Non si è spenta con chi la portava."""
    def f(p):
        x, y, z = p.T; w = 0.050 + 0.006 * liscio(0.2, 0.75, y); w = np.where(y > 0.90, 0.056 * np.clip((1.115 - y) / 0.215, 0, 1) ** 0.72, w) - 0.006 * rumore(p * V(0, 1, 0) + V(1, 0, 0) * np.sign(x)[:, None], 22, 121); d = np.maximum(np.maximum((np.abs(z) + 0.20 * np.abs(x) - 0.0165) * 0.96, (np.abs(x) - w) * 0.9), np.maximum(0.07 - y, y - 1.12)); 
        for cx, cy, r in ((0.064, 0.345, 0.026), (-0.066, 0.610, 0.030), (0.068, 0.790, 0.022), (-0.062, 0.245, 0.018), (0.060, 0.560, 0.014)):
            d = np.maximum(d, -(np.hypot(x - cx, (y - cy) * (1.0 + 0.7 * (y > cy))) - r))
        d, luce = _brace(d, x, y, z, ([(-0.050, 0.600, 0.0075), (-0.022, 0.640, 0.0062), (-0.012, 0.700, 0.0055), (0.016, 0.742, 0.0050), (0.050, 0.782, 0.0065)], [(0.052, 0.348, 0.0070), (0.024, 0.372, 0.0055), (0.008, 0.440, 0.0020)], [(-0.012, 0.700, 0.0045), (-0.026, 0.770, 0.0012)]), p, 122)
        s = Pezzi(); s.piu(consuma(d, p, 0.0020, 30, 123)); m = specchia(p); gu = catena(p, *curva([(-0.172, 0.040, 0.0), (-0.110, 0.088, 0.0), (0.0, 0.085, 0.0), (0.105, 0.090, 0.0), (0.138, 0.078, 0.004)], [0.0210, 0.0165, 0.0235, 0.0170, 0.0150], 5)); gu = np.maximum(gu, x - 0.136 + 0.05 * (rumore(p, 50, 124) - 0.5)); s.piu(np.maximum(gu, np.abs(z) - 0.0190), 0.004); _manico(s, p, -0.155, 0.075, 0.0240); s.piu(ellissoide(p, (0, -0.178, 0), (0.037, 0.029, 0.029)), 0.004)
        m = np.where(luce < s.d, 2.0, s.m); return np.minimum(s.d, luce), {"gemma": (m == 1) * 1.0, "rupe": (m == 2) * 1.0, "resta": np.ones(len(p))}
    return insieme5(_con(_acciaio(_fai(f, (-0.20, -0.215, -0.042), (0.17, 1.13, 0.042), 0.0064, 1500, luce=(0.006, 0.016, 0.04), largo=0.014, colori=0.7))), _coda(-0.13, 0.34, 1))


def caduto_curva():
    """Una lama curva da cavaliere, con la guardia tonda; un palmo di filo non c'è più, e la brace arriva fin sulla punta."""
    def f(p):
        y = p[:, 1]; z = p[:, 2]; x = p[:, 0] - 0.115 * np.clip((y - 0.05) / 1.16, 0, 1) ** 1.9; w = 0.038 - 0.006 * liscio(0.2, 1.1, y); punta = 1.235 - 1.5 * np.clip(0.038 - x, 0, 0.09); d = np.maximum(np.maximum((np.abs(z) + 0.17 * np.clip(0.034 - x, -0.02, 0.09) * 0 + 0.16 * np.clip(x + 0.010, 0, 1) * 0 + 0.15 * np.abs(x - 0.010) - 0.0145) * 0.97, np.abs(x) - w + 0.004 * rumore(p * V(0, 1, 0), 24, 131)), np.maximum(0.07 - y, (y - punta) * 0.55))
        for cx, cy, r in ((-0.050, 0.470, 0.024), (-0.050, 0.520, 0.020), (-0.052, 0.800, 0.026), (-0.046, 0.965, 0.018), (-0.046, 0.300, 0.014)):
            d = np.maximum(d, -(np.hypot(x - cx, y - cy) - r))
        d, luce = _brace(d, x, y, z, ([(-0.034, 0.495, 0.0080), (-0.008, 0.540, 0.0060), (0.004, 0.620, 0.0050), (-0.006, 0.720, 0.0050), (-0.030, 0.800, 0.0075)], [(-0.006, 0.720, 0.0045), (0.012, 0.840, 0.0045), (0.004, 0.960, 0.0042), (0.012, 1.080, 0.0014)]), p, 132)
        s = Pezzi(); s.piu(consuma(d, p, 0.0018, 30, 133)); q = p - V(0, 0.072, 0); o = np.hypot(q[:, 0], q[:, 2]); an = np.arctan2(q[:, 2], q[:, 0]); s.piu(np.maximum(o - 0.070 - 0.005 * np.cos(an * 4), np.abs(q[:, 1]) - 0.0100 - 0.005 * (o > 0.056)), 0.002); _manico(s, p, -0.255, 0.065, 0.0215, 30.0); s.piu(ellissoide(p, (0, -0.262, 0), (0.0265, 0.020, 0.0235)), 0.003)
        m = np.where(luce < s.d, 2.0, s.m); return np.minimum(s.d, luce), {"gemma": (m == 1) * 1.0, "rupe": (m == 2) * 1.0, "resta": np.ones(len(p))}
    return insieme5(_con(_acciaio(_fai(f, (-0.085, -0.295, -0.085), (0.185, 1.25, 0.085), 0.0064, 1500, luce=(0.006, 0.016, 0.04), largo=0.014, colori=0.7))), _coda(-0.20, 0.40, 2))


def caduto_lancia():
    """La lancia di chi è caduto per primo: l'asta è un ramo di frassino, sotto il ferro c'è ancora la banderuola del suo reparto."""
    def f(p):
        x, y, z = p.T; w = np.where(y < 1.60, 0.022 + 0.036 * liscio(1.52, 1.60, y), 0.058 * np.clip((1.925 - y) / 0.325, 0, 1) ** 0.80) - 0.004 * rumore(p * V(0, 1, 0) + V(1, 0, 0) * np.sign(x)[:, None], 30, 141); d = np.maximum(np.maximum((np.abs(z) + 0.24 * np.abs(x) - 0.0180) * 0.95, (np.abs(x) - w) * 0.9), np.maximum(1.49 - y, y - 1.93))
        for cx, cy, r in ((0.062, 1.690, 0.022), (-0.058, 1.740, 0.016)):
            d = np.maximum(d, -(np.hypot(x - cx, y - cy) - r))
        d, luce = _brace(d, x, y, z, ([(0.044, 1.690, 0.0068), (0.012, 1.702, 0.0055), (-0.004, 1.760, 0.0050), (0.004, 1.850, 0.0015)], [(0.006, 1.706, 0.0050), (-0.004, 1.640, 0.0050), (0.006, 1.570, 0.0016)]), p, 142)
        s = Pezzi(); s.piu(consuma(d, p, 0.0018, 30, 143)); s.piu(np.maximum(np.hypot(x, z) - 0.0300, np.maximum(1.36 - y, y - 1.50)), 0.006); s.piu(np.hypot(np.hypot(x, z) - 0.0300, y - 1.375) - 0.0075); s.piu(np.hypot(np.hypot(x, z) - 0.0290, y - 1.485) - 0.0080)
        s.piu(catena(p, *curva([(0.020, 1.500, 0.0), (0.085, 1.512, 0.0), (0.118, 1.560, 0.0)], [0.0125, 0.0110, 0.0020], 4)), 0.004); s.piu(np.maximum(catena(p, *curva([(-0.020, 1.500, 0.0), (-0.085, 1.512, 0.0), (-0.118, 1.560, 0.0)], [0.0125, 0.0110, 0.0020], 4)), -x - 0.062), 0.004)          # le due alette: una è mozza
        m = np.where(luce < s.d, 2.0, s.m); return np.minimum(s.d, luce), {"gemma": (m == 1) * 1.0, "rupe": (m == 2) * 1.0, "resta": np.ones(len(p))}
    pezzi = [_con(_acciaio(_fai(f, (-0.14, 1.34, -0.045), (0.14, 1.94, 0.045), 0.0062, 1000, luce=(0.006, 0.016, 0.04), largo=0.014, colori=0.7)))]; y = np.array([-1.00, -0.97, -0.70, -0.30, 0.10, 0.50, 0.85, 1.15, 1.42]); x = 0.014 * np.sin(y * 2.3) * liscio(1.42, 0.9, y); asta = np.stack([x, y, 0.008 * np.sin(y * 3.1) * liscio(1.42, 0.9, y)], 1)
    pezzi.append(_tubo([tuple(k) for k in asta], [0.010, 0.022, 0.024, 0.0225, 0.024, 0.0225, 0.0235, 0.022, 0.022], 6, 0.0, 1, 0.9, n=2)); f_ = _elica(lambda h: (0.024 + 0 * h, 0.024 + 0 * h, 0 * h), 0.62, 0.12, 8.0, 0.032, 8, 0.004, 2, 0.006, materia=1, bombo=0.003, luce=0.8); f_[0][:, 0] += 0.014 * np.sin(f_[0][:, 1] * 2.3); pezzi.append(f_)
    u, v = _uv(8, 12); x = 0.022 + 0.235 * u * (1 - 0.15 * v); y = 1.345 - 0.50 * v - 0.16 * u * (1 - v) + 0.012 * np.sin(u * 7); z = 0.022 * np.sin(u * 5 + v * 4) * u + 0.014 * np.cos(v * 7) * u; o = np.maximum(1.05 * liscio(0.45 + 0.30 * np.abs(np.sin(u * 7.5 + 0.6)), 1.0, v), 0.95 * liscio(0.86, 1.0, u)); pezzi.append(_stoffa(np.stack([x, y, z], 2), o, np.clip(u * 0.35 + v * 0.8, 0, 1) * 0.95, 1, luce=0.95, dentro=(0.0, 0.0, -9.0)))          # la banderuola
    for h in (1.335, 1.180, 1.02):
        pezzi.append(_tubo([(-0.024, h, 0.0), (0.0, h + 0.004, 0.026), (0.024, h, 0.0), (0.0, h - 0.004, -0.026), (-0.024, h, 0.0)], [0.006] * 5, 3, 0.0, 1, 0.8, n=2))
    return insieme5(*pezzi)


def caduto_mano():
    """La mano dell'ultimo che l'ha impugnata, che non ha mollato. L'avambraccio è spezzato a un palmo dal polso; il resto del braccio, da svegli, è un fuoco fatuo che parte da lì."""
    def f(p):
        polso = (0.008, -0.026, 0.080); dita = []
        for i, y in enumerate((0.020, -0.003, -0.026, -0.048)):
            g = 1.0 - 0.05 * abs(i - 1); y1 = y * 1.03 + 0.001; dita.append([V(0.012, -0.022 + 0.30 * y, 0.066), V(0.043 * g, y, -0.010), V(0.018, y1, -0.0430 * g), V(-0.023, y1 + 0.001, -0.0355 * g), V(-0.038, y1 + 0.003, -0.006), V(-0.030, y1 + 0.004, 0.014)])
        dita.append([V(-0.002, -0.012, 0.070), V(-0.035, 0.020, 0.040), V(-0.0415, 0.043, 0.006), V(-0.020, 0.050, -0.032)]); s = _dita_osso(p, polso, None, dita, 0.0116, 0.003); s.m[:] = 0
        rotto = (p - V(0.004, -0.172, 0.192)) @ _verso(V(0, -0.72, 0.69)) + 0.040 * (rumore(p, 42, 151) - 0.5); ossa = np.minimum(catena(p, *curva([(0.016, -0.036, 0.088), (0.022, -0.108, 0.146), (0.014, -0.200, 0.214)], [0.0170, 0.0122, 0.0140], 5)), catena(p, *curva([(-0.008, -0.044, 0.090), (-0.016, -0.118, 0.146), (-0.006, -0.196, 0.208)], [0.0150, 0.0105, 0.0120], 5))); s.piu(np.maximum(ossa, rotto), 0.004)
        s.piu(ellissoide(p, (0.004, -0.150, 0.178), (0.0100, 0.0160, 0.0160)), 0.0, 2); return s.fine()
    fascia = [_nastro([(0.030, -0.052, 0.100), (0.008, -0.050, 0.122), (-0.020, -0.066, 0.104), (-0.002, -0.084, 0.092), (0.032, -0.084, 0.118), (0.006, -0.082, 0.148), (-0.026, -0.100, 0.130), (-0.002, -0.116, 0.118), (0.032, -0.112, 0.144)], 0.015, lambda q: _verso(q - V(0.003, -0.060 - 0.72 * (q[2] - 0.095), q[2])), 22, 1, None, 0.0, 1, bombo=0.003),
              _nastro([(0.032, -0.108, 0.142), (0.046, -0.094, 0.150), (0.050, -0.040, 0.160), (0.040, 0.030, 0.158), (0.046, 0.110, 0.164)], 0.0135, (1.0, 0.0, 0.3), 10, 2, lambda t: 1.06 * liscio(0.60, 1.0, t), lambda t: np.clip(t * 1.3 - 0.3, 0, 1), 1, bombo=0.003)]
    return insieme5(_con(_fai(f, (-0.065, -0.235, -0.070), (0.072, 0.080, 0.250), 0.0050, 1300, luce=(0.005, 0.012, 0.026), largo=0.010, intera=20)), *fascia)


FORME = {n: g for n, g in list(globals().items()) if callable(g) and getattr(g, "__module__", "") == __name__ and not n.startswith("_")}

if __name__ == "__main__":
    principale(FORME, USCITA, DATI, tuple(FORME))
