# -*- coding: utf-8 -*-
"""anteprima.py — fogli di fotogrammi di un gesto, disegnati in un secondo senza Godot. Serve a lavorarci; il giudizio vero è nel banco del
gioco (tools/banco/scena.sh prova_gesti …).

  python3 tools/gesti/anteprima.py squarcio fendente            un foglio per gesto (di spalle e di lato), in cartella
  python3 tools/gesti/anteprima.py --clip ual2:Sword_Heavy_Combo --arma sword --istanti 18
  python3 tools/gesti/anteprima.py --elenco                      i movimenti pronti da cui si può partire
  python3 tools/gesti/anteprima.py squarcio --dove 0.32          la posa in numeri a quell'istante
altre opzioni: --out cartella (predefinita: anteprime/ nello scratchpad o /tmp), --istanti 12, --da 0.2 --a 0.6, --viste dietro,lato,fronte, --colonne 6
--schiena disegna l'ingombro rigido che certi boss hanno sulle spalle (trono, stendardi, lanterne): l'arma lunga non ci deve passare dentro
Destra = arancio, sinistra = azzurro; la faccia è chiara e la nuca scura; il segno a terra è dove stavano i piedi all'inizio; la riga gialla è la
strada della punta dell'arma negli ultimi 0,25 s; la colonna tratteggiata è dove sta il nemico (1,9 m)."""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import moto as M
from moto import O, PRESE, MANI, MISURE, LUNGHE, qv

VISTE = {'dietro': (-22.0, 16.0), 'lato': (-90.0, 4.0), 'fronte': (155.0, 8.0), 'sinistra': (90.0, 4.0), 'alto': (-10.0, 80.0)}      # (voltata della camera, da quanto in alto)
DX, SX, CENTRO_C = np.array([0.93, 0.52, 0.24]), np.array([0.30, 0.60, 0.90]), np.array([0.62, 0.62, 0.66])
SFONDO = np.array([0.115, 0.125, 0.16])
S = 2                                         # si disegna al doppio e si riduce
LARGA = dict(cella=(316, 292), pxm=60, alto=1.52)          # un'arma di tre metri vuole più spazio attorno
# lo schienale di pietra di Colui che Sedeva, il pezzo più ingombrante di tutti: (da, a, mezzo spessore) nel mondo, a riposo; segue il petto
SCHIENA = [((x, 1.36, -0.30), (x * 1.75, y, -0.33), 0.055) for x, y in ((0, 3.35), (0.10, 2.95), (-0.10, 2.95), (0.24, 2.60), (-0.24, 2.60), (0.38, 2.25), (-0.38, 2.25))]
_font = {}


def font(n):
    if n not in _font:
        for f in ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf'):
            if os.path.exists(f):
                _font[n] = ImageFont.truetype(f, n)
                break
        else:
            _font[n] = ImageFont.load_default()
    return _font[n]


class Camera:
    def __init__(self, vista, pxm, larga, alta, centro):
        g, su = np.radians(VISTE[vista][0]), np.radians(VISTE[vista][1])
        self.av = np.array([-np.sin(g) * np.cos(su), -np.sin(su), np.cos(g) * np.cos(su)])         # dove guarda
        self.dx = np.cross(self.av, [0, 1.0, 0])
        self.dx /= np.linalg.norm(self.dx)
        self.su = np.cross(self.dx, self.av)
        self.pxm, self.w, self.h, self.c = pxm, larga, alta, np.asarray(centro, float)

    def __call__(self, p):
        d = np.asarray(p, float) - self.c
        return np.stack([self.w / 2 + d @ self.dx * self.pxm, self.h / 2 - d @ self.su * self.pxm, -(d @ self.av) * self.pxm], -1)


class Tela:
    def __init__(self, cam):
        self.cam = cam
        self.z = np.full((cam.h, cam.w), -1e9)
        self.c = np.ones((cam.h, cam.w, 3)) * SFONDO
        self.luce = M.qn(np.array([0.35, 0.75, 0.0, 0]))[:3]

    def capsula(self, a, b, ra, rb, colore, davanti=None, retro=None):
        """Un pezzo di corpo. `davanti`: direzione (mondo) della sua faccia; dalla parte opposta prende il colore `retro`."""
        cam = self.cam
        pa, pb = cam(a), cam(b)
        ra, rb = ra * cam.pxm, rb * cam.pxm
        r = max(ra, rb)
        x0, x1 = int(max(0, min(pa[0], pb[0]) - r)), int(min(cam.w, max(pa[0], pb[0]) + r + 2))
        y0, y1 = int(max(0, min(pa[1], pb[1]) - r)), int(min(cam.h, max(pa[1], pb[1]) + r + 2))
        if x0 >= x1 or y0 >= y1:
            return
        X, Y = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        d = pb - pa
        l2 = d[0] ** 2 + d[1] ** 2
        t = np.clip(((X - pa[0]) * d[0] + (Y - pa[1]) * d[1]) / l2, 0, 1) if l2 > 1.0 else np.full(X.shape, 0.0 if pa[2] > pb[2] else 1.0)
        rt = ra + (rb - ra) * t
        ex, ey = X - (pa[0] + d[0] * t), Y - (pa[1] + d[1] * t)
        q = rt * rt - ex * ex - ey * ey
        dentro = q > 0
        if not dentro.any():
            return
        ez = np.sqrt(np.maximum(q, 0))
        z = pa[2] + d[2] * t + ez
        vede = dentro & (z > self.z[y0:y1, x0:x1])
        if not vede.any():
            return
        n = (ex[vede][:, None] * cam.dx - ey[vede][:, None] * cam.su - ez[vede][:, None] * cam.av) / np.maximum(rt[vede], 1e-6)[:, None]
        base = np.broadcast_to(colore, n.shape).copy()
        if davanti is not None:
            k = M.liscio((n @ davanti + 0.12) / 0.24)[:, None]
            base = base * k + np.asarray(retro) * (1 - k)
        luce = 0.36 + 0.62 * np.maximum(0, n @ np.array([0.30, 0.86, -0.41]) * 0.75 + 0.25) + 0.10 * np.maximum(0, -(n @ cam.av))
        bordo = np.clip(ez[vede] / np.maximum(rt[vede], 1e-6) * 3.2, 0.42, 1)
        self.c[y0:y1, x0:x1][vede] = np.clip(base * (luce * bordo)[:, None], 0, 1)
        self.z[y0:y1, x0:x1][vede] = z[vede]


def ferro(c, o, l, fi, ta, arma):
    """Le armi lunghe dei mostri: `o` il pugno, `l` verso la cima, `fi` e `ta` gli altri due assi dell'arma (z e x); in chiaro il filo, cioè la parte che deve arrivare per prima."""
    su, giu = MISURE[arma]
    legno, acciaio, chiaro = np.array([0.42, 0.26, 0.17]), np.array([0.60, 0.65, 0.74]), np.array([1.0, 1.0, 0.88])
    if arma == 'maglio':
        c(o - l * giu, o + l * (su - 0.10), 0.026, 0.026, legno)
        for k, r in ((-0.26, 0.165), (0.0, 0.14)):
            c(o + l * 1.27 + fi * k, o + l * 1.27 + fi * (k + 0.24), r, r, acciaio * 0.8)
        c(o + l * 1.27 + fi * 0.24, o + l * 1.27 + fi * 0.27, 0.165, 0.165, chiaro)
        return
    c(o - l * giu, o + l * (1.36 if arma == 'falce' else 1.50), 0.023, 0.022, legno)
    if arma == 'asta':
        c(o + l * 1.30, o + l * 1.42, 0.05, 0.03, np.array([0.80, 0.20, 0.16]))
        for v in (1, -1):
            c(o + l * 1.50, o + l * 1.66 + ta * 0.045 * v, 0.022, 0.034, acciaio)
            c(o + l * 1.66 + ta * 0.045 * v, o + l * su, 0.034, 0.008, chiaro if v > 0 else acciaio)
        return
    pt = [(0.010, 1.34, 0.045), (0.045, 1.46, 0.070), (0.055, 1.62, 0.075), (0.015, 1.80, 0.055), (-0.045, 1.93, 0.030), (-0.095, su, 0.008)]
    for (x0, y0, r0), (x1, y1, r1) in zip(pt[:-1], pt[1:]):
        c(o + l * y0 + ta * x0, o + l * y1 + ta * x1, r0, r1, acciaio)
        c(o + l * y0 + ta * (x0 + r0 * 0.95), o + l * y1 + ta * (x1 + r1 * 0.95), 0.018, 0.014, chiaro)
    c(o + l * 1.52, o + l * 1.62 - ta * 0.12, 0.03, 0.01, acciaio * 0.8)


def figura(tela, gq, gp, arma, corda=False, schiena=False):
    P = lambda n: gp[O[n]]
    A = lambda n, v: qv(gq[O[n]], v)
    N = M.NEUTRO
    av = lambda n: qv(M.qm(gq[O[n]], M.qi(N.gq[O[n]])), np.array([0, 0, 1.0]))
    c = tela.capsula
    scuro = np.array([0.33, 0.34, 0.42])
    c(P('thigh_L') * 0.5 + P('hips') * 0.5, P('thigh_R') * 0.5 + P('hips') * 0.5, 0.155, 0.155, CENTRO_C, av('hips'), scuro)
    c(P('hips'), P('spine_1'), 0.15, 0.135, CENTRO_C, av('spine'), scuro)
    c(P('spine_1'), P('chest') * 0.45 + P('neck') * 0.55, 0.14, 0.165, CENTRO_C * 1.08, av('chest'), scuro)
    c(P('upper_arm_L') * 0.75 + P('chest') * 0.25, P('upper_arm_R') * 0.75 + P('chest') * 0.25, 0.098, 0.098, CENTRO_C * 1.08, av('chest'), scuro)
    c(P('neck'), P('head'), 0.062, 0.06, np.array([0.85, 0.66, 0.52]))
    su = qv(M.qm(gq[O['head']], M.qi(N.gq[O['head']])), np.array([0, 1.0, 0]))
    f = av('head')
    testa = P('head') + su * 0.10 + f * 0.035
    c(testa - su * 0.03, testa + su * 0.03, 0.115, 0.122, np.array([0.96, 0.78, 0.63]), f, np.array([0.16, 0.10, 0.08]))
    c(testa + f * 0.10, testa + f * 0.15 - su * 0.02, 0.022, 0.02, np.array([1.0, 0.85, 0.7]))
    for s, col in (('R', DX), ('L', SX)):
        c(P('upper_arm_' + s), P('forearm_' + s), 0.066, 0.052, col)
        c(P('forearm_' + s), P('hand_' + s), 0.052, 0.038, col * 0.88)
        pr = PRESE[(s, 'fists')]
        polso = P('hand_' + s)
        palmo = polso + A('hand_' + s, pr['dita'] * 0.10)
        c(polso, palmo, 0.034, 0.043, np.array([0.95, 0.76, 0.60]) if s == 'R' else np.array([0.78, 0.70, 0.66]))
        for d in ('index', 'middle', 'ring', 'pinky', 'thumb'):
            q1, q2, q3 = (P('hand_%s_%s%d' % (s, d, k)) for k in (1, 2, 3))
            c(q1, q2, 0.013, 0.012, np.array([0.95, 0.78, 0.62]))
            c(q2, q3, 0.012, 0.011, np.array([0.95, 0.78, 0.62]))
        c(P('thigh_' + s), P('shin_' + s), 0.098, 0.068, col * 0.72 + 0.10)
        c(P('shin_' + s), P('foot_' + s), 0.066, 0.045, col * 0.62 + 0.10)
        f_ = O['foot_' + s]
        tac, pia, pun = (gp[f_] + qv(gq[f_], v) for v in M.SUOLA[s])
        alza = np.array([0, 0.035, 0])
        c(P('foot_' + s), tac + alza, 0.045, 0.042, col * 0.5)
        c(tac + alza, pia + alza, 0.042, 0.046, col * 0.5)
        c(pia + alza, pun + alza * 0.8, 0.046, 0.03, col * 0.5)
    if schiena:
        k = O['chest']
        r = M.qm(gq[k], M.qi(M.CORPO.GQ[k]))
        for a, b, q in SCHIENA:
            c(gp[k] + qv(r, np.array(a) - M.CORPO.GP[k]), gp[k] + qv(r, np.array(b) - M.CORPO.GP[k]), q, q * 0.5, np.array([0.46, 0.38, 0.62]))
    for s in MANI.get(arma, ''):
        pr = PRESE[(s, arma)]
        h = O['hand_' + s]
        o = gp[h] + qv(gq[h], pr['centro'])
        l, fi = qv(gq[h], pr['lama']), qv(gq[h], pr['filo'])
        if arma in LUNGHE:
            ferro(c, o, l, fi, np.cross(l, fi), arma)
            continue
        su_, giu = MISURE[arma]
        if arma in ('sword', 'daggers'):
            largo = 0.022 if arma == 'sword' else 0.016
            c(o - l * giu, o + l * 0.10, 0.017, 0.017, np.array([0.45, 0.28, 0.16]))
            c(o + l * 0.10 - fi * 0.075, o + l * 0.10 + fi * 0.075, 0.016, 0.016, np.array([0.85, 0.68, 0.25]))
            c(o + l * 0.12, o + l * su_, largo, 0.012, np.array([0.62, 0.68, 0.78]))
            c(o + l * 0.12 + fi * largo * 1.3, o + l * (su_ - 0.03), largo * 0.55, 0.006, np.array([1.0, 1.0, 0.9]))
        elif arma == M.CANNA:
            c(o - l * giu, o + l * su_, 0.02, 0.018, np.array([0.72, 0.64, 0.36]))
        elif arma == 'staff':
            c(o - l * giu, o + l * su_, 0.02, 0.02, np.array([0.55, 0.35, 0.2]))
            c(o + l * su_, o + l * (su_ + 0.04), 0.075, 0.075, np.array([0.35, 0.9, 0.75]))
        elif arma == 'bow':
            pt = [o + l * k * 0.8 + fi * v for k, v in ((-1, -0.24), (-0.75, -0.07), (-0.35, 0.0), (0, 0.0), (0.35, 0.0), (0.75, -0.07), (1, -0.24))]
            for a, b in zip(pt[:-1], pt[1:]):
                c(a, b, 0.018, 0.018, np.array([0.62, 0.40, 0.2]))
            mano = gp[O['hand_R']] + qv(gq[O['hand_R']], PRESE[('R', 'fists')]['centro'])
            nodo = mano if corda else (pt[0] + pt[-1]) / 2
            c(pt[0], nodo, 0.006, 0.006, np.array([0.95, 0.95, 0.85]))
            c(nodo, pt[-1], 0.006, 0.006, np.array([0.95, 0.95, 0.85]))
            if corda:
                c(nodo, nodo + fi * 0.92, 0.009, 0.009, np.array([1.0, 0.85, 0.3]))
        elif arma == 'fists':
            c(o + qv(gq[h], pr['dita']) * 0.0, o + qv(gq[h], pr['dita']) * 0.02, 0.055, 0.055, np.array([0.8, 0.7, 0.35]))


def _suolo(img, cam, m):
    """Griglia a terra ogni mezzo metro e impronte dei piedi alla partenza."""
    d = ImageDraw.Draw(img, 'RGBA')
    for k in np.arange(-2.0, 2.01, 0.5):
        for a, b in (((k, 0, -2), (k, 0, 2.5)), ((-2, 0, k), (2, 0, k))):
            p, q = cam(a), cam(b)
            d.line([p[0], p[1], q[0], q[1]], fill=(255, 255, 255, 34 if abs(k) > 0.01 else 60), width=S)
    gq, gp = m.mondo()
    for s, col in (('R', (240, 130, 60, 110)), ('L', (80, 150, 230, 110))):
        f = O['foot_' + s]
        pts = [gp[0, f] + qv(gq[0, f], v) for v in M.SUOLA[s]]
        pts = [np.array([p[0], 0, p[2]]) for p in pts]
        q = [cam(p) for p in pts]
        d.line([q[0][0], q[0][1], q[2][0], q[2][1]], fill=col, width=int(0.10 * cam.pxm))
    for h in np.arange(0, 2.0, 0.12):
        p, q = cam((0, h, 1.9)), cam((0, h + 0.06, 1.9))
        d.line([p[0], p[1], q[0], q[1]], fill=(255, 90, 90, 120), width=S)


def striscia(m, tempi, vista, segni=(), corda=None, titolo='', cella=(236, 226), pxm=70, colonne=6, lato_arma='R', alto=1.12, schiena=False):
    righe = int(np.ceil(len(tempi) / colonne))
    foglio = Image.new('RGB', (cella[0] * colonne, cella[1] * righe), (0, 0, 0))
    gq, gp = m.mondo()
    centro = np.array([np.median(gp[:, O['hips']][:, 0]) * 0.5, alto, 0.22])
    arma = m.arma
    lati = MANI.get(arma, '') or 'RL'
    strade = {s: m.punta(s) for s in (lati if arma != 'bow' else 'R')}
    for n, t in enumerate(tempi):
        f = min(int(round(t * M.FPS)), len(m.q) - 1)
        cam = Camera(vista, pxm * S, cella[0] * S, cella[1] * S, centro)
        tela = Tela(cam)
        img = Image.fromarray((tela.c * 255).astype(np.uint8))
        _suolo(img, cam, m)
        tela.c = np.asarray(img).astype(float) / 255
        figura(tela, gq[f], gp[f], arma, corda is not None and corda[0] <= t < corda[1], schiena)
        img = Image.fromarray((np.clip(tela.c, 0, 1) * 255).astype(np.uint8))
        d = ImageDraw.Draw(img, 'RGBA')
        for s, st in strade.items():
            da = max(0, f - int(0.25 * M.FPS))
            pts = [cam(p) for p in st[da:f + 1]]
            for i in range(len(pts) - 1):
                k = (i + 1) / max(len(pts) - 1, 1)
                d.line([pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1]], fill=(255, 220, 80, int(40 + 190 * k)), width=2 * S)
        colpo = any(abs(t - x) < 0.5 / M.FPS + 1e-6 for x in segni)
        img = img.resize(cella, Image.LANCZOS)
        d = ImageDraw.Draw(img)
        d.text((5, 3), '%.2f' % t + ('  COLPO' if colpo else ''), fill=(255, 120, 90) if colpo else (225, 225, 235), font=font(14))
        if colpo:
            d.rectangle([0, 0, cella[0] - 1, cella[1] - 1], outline=(255, 90, 60), width=3)
        else:
            d.rectangle([0, 0, cella[0] - 1, cella[1] - 1], outline=(50, 54, 66))
        foglio.paste(img, ((n % colonne) * cella[0], (n // colonne) * cella[1]))
    return foglio


def istanti(m, quanti, segni=(), da=0.0, a=None):
    """Istanti più fitti dove ci si muove in fretta; dentro ci sono sempre quelli del colpo."""
    a = m.dura if a is None else a
    gq, gp = m.mondo()
    v = np.linalg.norm(np.diff(gp[:, [O['hand_R'], O['hand_L'], O['foot_R'], O['foot_L'], O['chest']]], axis=0), axis=-1).sum(-1)
    f0, f1 = int(round(da * M.FPS)), int(round(a * M.FPS))
    v = v[f0:f1] + max(v[f0:f1].mean(), 1e-6) * 0.6
    cum = np.concatenate([[0], np.cumsum(v)])
    t = np.interp(np.linspace(0, cum[-1], quanti), cum, np.arange(f0, f1 + 1) / M.FPS)
    t = np.round(t * M.FPS) / M.FPS
    for x in segni:
        if da <= x <= a:
            t[np.argmin(np.abs(t - x))] = round(x * M.FPS) / M.FPS
    return sorted(set(np.round(t, 4)))


def foglio(m, nome, out, quanti=12, segni=(), corda=None, viste=('dietro', 'lato'), da=0.0, a=None, colonne=6, scia=None, nota='', schiena=False):
    t = istanti(m, quanti, segni, da, a)
    parti = [striscia(m, t, v, segni, corda, colonne=colonne, schiena=schiena, **(LARGA if m.arma in LUNGHE else {})) for v in viste]
    testa = 24
    f = Image.new('RGB', (parti[0].width, sum(p.height for p in parti) + testa), (20, 22, 30))
    d = ImageDraw.Draw(f)
    s = '%s   %s   %.2f s   colpo %s' % (nome, m.arma or 'mani nude', m.dura, ', '.join('%.2f' % x for x in segni) or '—')
    d.text((6, 3), s + ('   scia %.2f–%.2f' % tuple(scia) if scia else '') + ('   ' + nota if nota else ''), fill=(255, 230, 170), font=font(15))
    y = testa
    for p in parti:
        f.paste(p, (0, y))
        y += p.height
    os.makedirs(os.path.dirname(os.path.abspath(out)), exist_ok=True)
    f.save(out)
    return out


def main():
    import argparse
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('nomi', nargs='*')
    ap.add_argument('--clip', action='append', default=[])
    ap.add_argument('--arma', default='')
    ap.add_argument('--istanti', type=int, default=12)
    ap.add_argument('--da', type=float, default=0.0)
    ap.add_argument('--a', type=float)
    ap.add_argument('--viste')
    ap.add_argument('--schiena', action='store_true')
    ap.add_argument('--colonne', type=int, default=6)
    ap.add_argument('--out', default=os.environ.get('ANTEPRIME', '/tmp/anteprime'))
    ap.add_argument('--dove', type=float)
    ap.add_argument('--elenco', action='store_true')
    x = ap.parse_args()
    if x.elenco:
        for da in ('ual1', 'ual2', 'mix', 'gioco'):
            print(da + ':', ', '.join(M.elenco(da)))
        return
    cose = [(c, M.clip(c, x.arma), {}) for c in x.clip]
    if x.nomi:
        import gesti
        for n in x.nomi:
            cose.append((n, gesti.costruisci(n), gesti.GESTI[n]))
    for nome, m, voce in cose:
        if x.dove is not None:
            print('%s a %.2f s\n%s' % (nome, x.dove, M.Posa(m, x.dove).dove()))
            continue
        viste = x.viste or ('fronte,lato' if m.arma in LUNGHE + (M.CANNA,) else 'dietro,lato')          # i mostri si guardano in faccia
        print(foglio(m, nome, os.path.join(x.out, nome.replace(':', '_') + '.png'), x.istanti, voce.get('segni') or (), voce.get('corda'),
                     viste.split(','), x.da, x.a, x.colonne, voce.get('scia'), schiena=x.schiena))


if __name__ == '__main__':
    main()
