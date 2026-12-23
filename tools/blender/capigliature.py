# Capigliature costruite da codice sopra il cranio dei corpi base: coda alta, nodo del viandante, treccia.
# (La chioma lunga con la frangia è `chioma` in completi.py; ciuffo corto, caschetto, crocchie e rasati sono quelle del
# pacchetto di modelli/eroi, allineate al cranio dell'uno e dell'altra da importa_eroi.py.)
#
# Come sono fatte: l'attaccatura è quella dei capelli rasati del pacchetto (disegnata bene: tempie, basette, nuca); la si
# gonfia appena e le si danno UV che corrono dalla fronte al laccio, così lo shader delle ciocche disegna i fili pettinati
# all'indietro; sopra si posano ciocche larghe a rilievo che convergono nel laccio. Coda e treccia sono ciocche vere.
# Parti: `ciocche` (capelli, shader ciocche), `laccio` (seta: colore del regno), `fermaglio` (metallo dorato).
import bmesh, bpy, math
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import completi as K

COL = (0.85, 0.85, 0.85)
SETA = (0.45, 0.06, 0.05)
FUORI_NUCA = -90.0


class Pettine:
    """La testa di un corpo pronta per essere pettinata verso un laccio (alza: gradi sopra l'orizzonte, dietro la testa)."""

    def __init__(self, S, T, capo, alza, gonfio=0.007):
        self.S, self.T, self.C = S, T, capo
        u = self.u = S.u
        alt = T.z_cima_pelle - T.z_collo
        self.c = Vector((0, T.cy, T.z_collo + alt * 0.56))          # centro del cranio
        a = math.radians(alza)
        self.verso = Vector((0, math.cos(a), math.sin(a)))            # dal centro al laccio
        self._calotta(gonfio * u)
        self.nodo = self.punto(self.verso, 0.002 * u)

    # ------------------------------------------------------------------ calotta
    def _calotta(self, gonfio):
        S, u, c = self.S, self.u, self.c
        src = next(o for o in bpy.data.objects if o.type == 'MESH' and o.parent is S.arm and o.name.startswith('capo_capelli_rasati'))
        g = bmesh.new()
        g.from_mesh(src.data)
        bmesh.ops.remove_doubles(g, verts=g.verts[:], dist=1e-4)
        # la calotta aggiunta sotto le ciocche (cuoio_capelluto) non serve qui: resta il pezzo che arriva alla fronte
        g.normal_update()
        orlo = [v.co.copy() for v in g.verts if any(len(e.link_faces) == 1 for e in v.link_edges)]
        self.orlo = orlo
        t = self.verso
        x = Vector((1, 0, 0))
        y = t.cross(x).normalized()
        bm = S._bm(self.C, 'ciocche', COL)
        spec, lib = bm.verts.layers.int['spec'], bm.verts.layers.float['lib']
        uvl, orl = bm.loops.layers.uv['UVMap'], bm.loops.layers.uv['Orlo']
        s = S._spec(K.PT)
        nuovi, polo = {}, {}
        for v in g.verts:
            d = min((v.co - q).length for q in orlo)
            k = min(1.0, d / (0.035 * u))
            n = (v.co - c).normalized()
            rho = math.acos(K._lim(n.dot(t), -1, 1))
            alto = gonfio * (k * k * (3 - 2 * k)) * (0.55 + 0.45 * math.sin(min(rho, 2.2) / 2.2 * math.pi)) + 0.0012 * u
            w = bm.verts.new(v.co + v.normal * alto)
            w[spec], w[lib] = s, 0.0
            nuovi[v] = w
            polo[v] = (math.atan2(n.dot(y), n.dot(x)), rho)
        R = 0.105 * u
        for f in g.faces:
            try:
                q = bm.faces.new([nuovi[v] for v in f.verts])
            except ValueError:
                continue
            q.smooth = True
            th = [polo[v][0] for v in f.verts]
            giro = max(th) - min(th) > math.pi                         # faccia a cavallo della riga di giunzione
            for l, v in zip(q.loops, f.verts):
                a, rho = polo[v]
                if giro and a < 0:
                    a += 2 * math.pi
                l[uvl].uv = (a * R, rho * R)
                l[orl].uv = (0.0, 1.0)
        g.free()
        bm.faces.ensure_lookup_table()
        bm.normal_update()
        self.bvh = BVHTree.FromBMesh(bm)

    def punto(self, d, stacco=0.0):
        """Il punto della calotta lungo la direzione d (dal centro del cranio), più uno stacco."""
        d = Vector(d).normalized()
        q = self.bvh.ray_cast(self.c + d * 0.5 * self.u, -d)[0]
        for _ in range(8):                       # appena fuori dall'attaccatura: ci si sposta verso il laccio finché c'è calotta
            if q is not None:
                break
            d = (d + self.verso * 0.05).normalized()
            q = self.bvh.ray_cast(self.c + d * 0.5 * self.u, -d)[0]
        if q is None:
            q = self.S.bvh.ray_cast(self.c + d * 0.5 * self.u, -d)[0] or self.c + d * 0.1 * self.u
        return q + d * stacco

    def attacco(self, fa):
        """Direzione del punto dell'attaccatura all'angolo fa (0 fronte, ±90 tempie, 180 nuca)."""
        a = math.radians(fa - 90)
        m = Vector((math.cos(a), math.sin(a), 0))
        def scarto(q):
            v = Vector((q.x, q.y - self.c.y, 0))
            return v.normalized().dot(m)
        q = max(self.orlo, key=scarto)
        return (q - self.c).normalized()

    # ------------------------------------------------------------------ ciocche
    def ciocca(self, punti, larghezze, normale, m=12, spess=0.004, arco=0.007, sciolta=None, parte='ciocche', colore=COL, pesi=None):
        """Nastro bombato lungo una curva. normale: funzione del punto o direzione fissa. sciolta: funzione co → metri."""
        S, u = self.S, self.u
        P = K._curva(punti, m)
        nl = len(larghezze) - 1
        L = []
        for i in range(m):
            s = i / (m - 1) * nl
            k = min(int(s), nl - 1)
            L.append((larghezze[k] + (larghezze[k + 1] - larghezze[k]) * (s - k)) * u)
        N = [normale(p) if callable(normale) else Vector(normale) for p in P]
        with S.sciolto(sciolta):
            S.striscia(self.C, parte, P, L, spessore=spess * u, colore=colore, pesi=K.PT if pesi is None else pesi, proietta=False, normali=N, arco=arco * u)

    def n_testa(self, p):
        d = p - self.c
        return d.normalized() if d.length > 1e-5 else Vector((0, 1, 0))

    def tirate(self, angoli, largo=0.036, stacco=0.0045, fino=0.95, punta=0.010):
        """Ciocche a rilievo dall'attaccatura al laccio, una per angolo; quelle dispari appena più alte."""
        u = self.u
        for k, fa in enumerate(angoli):
            d0 = self.attacco(fa)
            ang = d0.angle(self.verso)
            if ang < 0.15:
                continue
            asse = d0.cross(self.verso)
            if asse.length < 1e-4:                                      # dalla parte opposta: passa di lato
                asse = Vector((1, 0, 0))
            asse.normalize()
            pts = []
            for t in (0.05, 0.22, 0.42, 0.62, 0.8, fino):
                d = d0.copy()
                d.rotate(__import__('mathutils').Quaternion(asse, ang * t))
                pts.append(self.punto(d, (stacco * (0.25 + 0.75 * min(1.0, t * 3)) + (0.0028 if k % 2 else 0.0) + 0.004 * max(0.0, t - 0.6)) * u))
            lg = largo * (0.86 + 0.28 * ((k * 5) % 3) / 2)
            self.ciocca(pts, [punta, lg * 0.86, lg, lg * 0.86, lg * 0.6, 0.012], self.n_testa, m=11, arco=0.0045, spess=0.003)

    def viso(self, voci, largo=0.016, fuori=0.010):
        """Ciocche che scappano dall'acconciatura e incorniciano il viso. voci: (fa, metri sotto l'attaccatura, piega) con
        fa = angolo (0 fronte, ±90 tempie) e piega = gradi di cui la ciocca devia scendendo (verso l'esterno se > 0)."""
        T, u = self.T, self.u
        tutte = [(fa, giu, pi, 1.0) for fa, giu, pi in voci]
        tutte += [(fa * 1.2, giu * 0.68, pi * 0.6, 0.8) for fa, giu, pi in voci if giu > 0.10]    # la compagna, più corta, verso l'orecchio
        for fa, giu, piega, kl in tutte:
            lg = largo * kl * (0.75 if giu < 0.07 else 1.0)
            d0 = self.attacco(fa)
            a = self.punto(d0, 0.004 * u)
            r0 = Vector((a.x, a.y - T.cy, 0))
            pts = [self.punto(d0 * 0.8 + self.verso * 0.35, 0.007 * u), a + r0.normalized() * 0.005 * u]
            sg = 1 if fa >= 0 else -1
            largo_max = r0.length                       # cade a piombo dal punto più sporgente che ha incontrato
            for t in (0.3, 0.6, 0.85, 1.0):
                z = a.z - giu * t * u
                f = fa + sg * piega * t * t
                pelle = T.r(f, max(z, T.z_collo + 0.005 * u))
                largo_max = max(largo_max * (1 - 0.05 * t), pelle)
                an = math.radians(f - 90)
                r = Vector((math.cos(an), math.sin(an), 0))
                pts.append(Vector((0, T.cy, z)) + r * (max(0.55 * largo_max + 0.45 * pelle, pelle) + (fuori + 0.004 * math.sin(t * 5 + fa)) * u))
            z0 = a.z
            asse = Vector((0, T.cy, 0))
            self.ciocca(pts, [lg * 0.8, lg * 1.25, lg * 1.5, lg * 1.35, lg * 0.8, 0.002], lambda p: Vector((p.x - asse.x, p.y - asse.y, 0)).normalized(),
                        m=13, arco=0.0045, spess=0.0, sciolta=lambda co, z0=z0: (z0 - 0.02 * u - co.z) * 0.8)

    def laccio(self, c, asse, r, giri=2, passo=0.011, grosso=0.0062):
        """Laccio di seta avvolto attorno alla coda."""
        u = self.u
        a = Vector(asse).normalized()
        x = a.orthogonal().normalized()
        y = a.cross(x)
        for g in range(giri):
            o = c + a * (g * passo * u)
            self.S.tubo(self.C, 'laccio', [o + (x * math.cos(2 * math.pi * k / 14) + y * math.sin(2 * math.pi * k / 14)) * r * u for k in range(14)],
                        grosso * u, SETA, lati=5, pesi=K.PT, chiuso=True)

    def fascio(self, punti, raggi, largo, n=10, metri=None, pesi=None, corte=0.16, torce=0.5):
        """Fascio di ciocche attorno a una curva: la massa di una coda. raggi e largo: metri lungo la curva."""
        u = self.u
        m = 14
        A = K._curva(punti, m)
        def val(lista, s):
            q = s * (len(lista) - 1)
            k = min(int(q), len(lista) - 2)
            return lista[k] + (lista[k + 1] - lista[k]) * (q - k)
        X, Y = [], []
        x = Vector((1, 0, 0))
        for i in range(m):
            t = (A[min(i + 1, m - 1)] - A[max(i - 1, 0)]).normalized()
            x = (x - t * x.dot(t)).normalized()
            X.append(x.copy())
            Y.append(t.cross(x).normalized())
        for j in range(n):
            fine = 1.0 - corte * ((j * 7) % 5) / 4
            f0 = 2 * math.pi * j / n
            strato = 1.0 if j % 2 else 0.80
            scappa = 0.012 * (((j * 3) % 4) - 1.2)
            P, N, W = [], [], []
            for i in range(m):
                s = i / (m - 1) * fine
                q = s * (m - 1)
                k = min(int(q), m - 2)
                o = A[k].lerp(A[k + 1], q - k)
                f = f0 + torce * s
                d = X[k] * math.cos(f) + Y[k] * math.sin(f)
                onda = scappa * max(0.0, s - 0.35) + 0.0035 * math.sin(s * 8.0 + j * 1.9) * min(1.0, s * 3)
                P.append(o + d * (val(raggi, s) * strato + onda) * u + X[k] * 0.010 * u * math.sin(s * 4.2 + 0.6) * s)
                N.append(d)
                W.append(val(largo, i / (m - 1)) * u)
            with self.S.sciolto(metri):
                self.S.striscia(self.C, 'ciocche', P, W, spessore=0.0, colore=COL, pesi=K.PT if pesi is None else pesi, proietta=False, normali=N, arco=0.008 * u)

    def dietro(self, x, z):
        hit = self.S.bvh.ray_cast(Vector((x, 2.0, z)), Vector((0, -1, 0)))[0]
        return hit.y if hit else self.T.cy + 0.08 * self.u


# ------------------------------------------------------------------ coda alta
def coda(S, T):
    p = Pettine(S, T, 'capelli_coda', 46)
    u = p.u
    p.tirate([-164, -140, -118, -98, -80, -64, -48, -32, -16, 0, 15, 31, 47, 63, 79, 97, 117, 139, 162])
    d = Vector((0, 0.80, 0.60)).normalized()
    b = p.nodo
    p.laccio(b + d * 0.004 * u, d, 0.021)
    # l'asse della coda: esce in su, si piega e ricade lontano dalle spalle
    zs = S.z_spalla
    asse = [b - d * 0.004 * u, b + d * 0.036 * u, b + Vector((0, 0.080, 0.026)) * u, b + Vector((0, 0.108, -0.055)) * u]
    for z, st in ((zs - 0.02 * u, 0.075), (zs - 0.17 * u, 0.060), (zs - 0.31 * u, 0.045)):
        asse.append(Vector((0, max(p.dietro(0, z) + st * u, b.y + 0.02 * u), z)))
    p.fascio(asse, [0.015, 0.025, 0.038, 0.044, 0.043, 0.034, 0.012], [0.018, 0.034, 0.042, 0.042, 0.036, 0.024, 0.004], n=13, corte=0.30,
             metri=lambda co: ((co - b).length - 0.03 * u) * 0.95)
    if S.donna:
        p.viso([(-58, 0.155, -6), (60, 0.170, -6), (-18, 0.075, 26)])
    else:
        p.viso([(-24, 0.090, 22), (20, 0.060, 26)])


# ------------------------------------------------------------------ nodo del viandante: mezzi raccolti, mezzi sciolti
def nodo(S, T):
    p = Pettine(S, T, 'capelli_nodo', 58)
    u = p.u
    p.tirate([-112, -94, -77, -61, -46, -30, -15, 0, 14, 29, 45, 60, 76, 93, 111])
    d = p.verso
    b = p.nodo
    p.laccio(b + d * 0.002 * u, d, 0.019)
    # il nodo: una crocchia piccola avvolta di ciocche, con lo spillone che la attraversa
    c = b + d * 0.034 * u
    R = 0.031 * u
    S.sfera(p.C, 'ciocche', c, R, COL, pesi=K.PT, seg=(12, 7), scala=(1.05, 1.0, 0.92))
    x = Vector((1, 0, 0))
    y = d.cross(x).normalized()
    for k in range(6):
        f0 = 2 * math.pi * k / 6
        pts = []
        for i in range(8):
            t = i / 7
            lat = -0.75 + 1.75 * t                        # dalla base alla cima, girando
            f = f0 + 2.3 * t
            q = (x * math.cos(f) + y * math.sin(f)) * math.cos(lat) + d * math.sin(lat)
            pts.append(c + q * R * 1.10)
        p.ciocca(pts, [0.008, 0.020, 0.024, 0.020, 0.008], lambda q: (q - c).normalized(), m=11, arco=0.004, spess=0.0)
    a = (x * 0.94 + d * 0.16 - y * 0.30).normalized()
    S.tubo(p.C, 'fermaglio', [c - a * 0.078 * u, c + a * 0.080 * u], 0.0030 * u, K.ORO, lati=6, pesi=K.PT)
    S.sfera(p.C, 'fermaglio', c + a * 0.084 * u, 0.0085 * u, K.ORO, pesi=K.PT, seg=(8, 5))
    S.sfera(p.C, 'fermaglio', c - a * 0.079 * u, 0.0042 * u, K.ORO, pesi=K.PT, seg=(6, 4))
    # i capelli di sotto ricadono sulla schiena
    _sulla_schiena(p, lungo=0.150 if S.donna else 0.085)
    if S.donna:
        p.viso([(-60, 0.180, -5), (62, 0.165, -5), (16, 0.080, 24)])
    else:
        p.viso([(-54, 0.130, -4), (52, 0.145, -4)], largo=0.018)
        p.viso([(-14, 0.075, 24)])


def _sulla_schiena(p, lungo, larga=1.0):
    """Due strati di ciocche dalla metà bassa della calotta fino a sotto le spalle (pesi del corpo: seguono la schiena)."""
    S, T, u = p.S, p.T, p.u
    za = S.z_ascella
    alt = T.z_cima_pelle - T.z_collo
    for strato, (n, lato, extra, fuori) in enumerate(((9, 0.112, 0.05, 0.010), (8, 0.098, 0.0, 0.024))):
        for k in range(n):
            f = (k + 0.5) / n * 2 - 1
            a = math.radians(90 - f * (84 - 8 * strato))                 # 90 = nuca, 0 e 180 = orecchie
            d = Vector((math.cos(a), math.sin(a), 0))
            z_fine = za - (lungo + extra + 0.05 * (1 - f * f) - 0.03 * ((k * 5) % 3)) * u
            q1 = p.punto(d + Vector((0, 0, 0.62)), (0.003 + fuori * 0.3) * u)
            q2 = p.punto(d + Vector((0, 0, 0.04)), (0.006 + fuori * 0.6) * u)
            zn = T.z_collo - 0.012 * u
            # dal punto più largo della testa cadono a piombo: non seguono la rientranza del collo
            q3 = Vector((q2.x * 0.985, q2.y - 0.004 * u, T.z_collo + alt * 0.20))
            yn = 0.60 * q2.y + 0.40 * (p.dietro(0, zn) + (0.030 + fuori) * u) - 0.020 * u * f * f
            q4 = Vector((q2.x * 0.96, max(yn, p.dietro(q2.x * 0.5, zn) + 0.012 * u), zn))
            pts = [q1, q2, q3, q4]
            x = f * lato * larga * u
            for zz, st in ((S.z_spalla - 0.01 * u, 1.0), ((S.z_spalla + z_fine) / 2, 0.9), (z_fine, 0.55)):
                pts.append(Vector((x * (1.0 if st > 0.6 else 0.86), p.dietro(x, zz) + (0.018 + fuori) * st * u, zz)))
            p.ciocca(pts, [0.026, 0.048, 0.054, 0.054, 0.050, 0.040, 0.010],
                     lambda q: p.n_testa(q) if q.z > T.z_collo + alt * 0.3 else Vector((q.x * 1.6, 1, 0)).normalized(), m=14, spess=0.0,
                     sciolta=lambda co: (T.z_collo - 0.02 * u - co.z) * 0.9, pesi='corpo')


# ------------------------------------------------------------------ treccia
def treccia(S, T):
    p = Pettine(S, T, 'capelli_treccia', -14, gonfio=0.008)
    u = p.u
    p.tirate([-150, -128, -108, -90, -73, -57, -42, -27, -12, 6, 20, 35, 50, 66, 83, 101, 121, 144], largo=0.040, fino=0.93)
    b = p.nodo
    zs, za = S.z_spalla, S.z_ascella
    fine = za - (0.30 if S.donna else 0.20) * u
    asse = [b + Vector((0, 0.004, 0.004)) * u, b + Vector((0, 0.026, -0.030)) * u]
    for z, st in ((T.z_collo - 0.02 * u, 0.034), (zs - 0.02 * u, 0.040), (za, 0.040), ((za + fine) / 2, 0.036), (fine, 0.034)):
        asse.append(Vector((0, p.dietro(0, z) + st * u, z)))
    nodi = 15 if S.donna else 12
    A = K._curva(asse, nodi * 2 + 1)
    libera = lambda co: (T.z_collo - 0.03 * u - co.z) * 0.85
    pesi = lambda co: K.PT if co.z > T.z_collo + 0.005 * u else S.pesi_in(co)
    grossa = lambda s: (0.62 + 0.55 * min(1.0, s * 5)) * (1.0 - 0.45 * s)
    for k in range(nodi * 2 - 1):
        s = k / (nodi * 2 - 2)
        o = A[k]
        t = (A[min(k + 1, len(A) - 1)] - A[max(k - 1, 0)]).normalized()
        lato = Vector((1, 0, 0))
        n = lato.cross(t).normalized()
        if n.y < 0:
            n = -n
        sg = 1 if k % 2 else -1
        g = grossa(s) * u
        # ogni maglia: una foglia bombata che parte da fuori in alto e passa sotto quella dell'altro lato
        pts = [o + lato * sg * 0.026 * g - t * 0.026 * g + n * 0.000 * g, o + lato * sg * 0.027 * g - t * 0.004 * g + n * 0.012 * g,
               o + lato * sg * 0.010 * g + t * 0.022 * g + n * 0.017 * g, o - lato * sg * 0.012 * g + t * 0.042 * g + n * 0.008 * g]
        with S.sciolto(libera):
            P = K._curva(pts, 6)
            S.striscia(p.C, 'ciocche', P, [w * g for w in (0.012, 0.030, 0.036, 0.034, 0.026, 0.008)], spessore=0.0, colore=COL, pesi=pesi, proietta=False,
                       normali=[(n * 1.0 + lato * sg * w).normalized() for w in (0.9, 0.7, 0.45, 0.25, 0.0, -0.2)], arco=0.010 * g)
    # l'anima della treccia: riempie dietro le maglie
    with S.sciolto(libera):
        S.tubo(p.C, 'ciocche', A[1:-1], [0.013 * grossa(i / len(A)) * u for i in range(1, len(A) - 1)], COL, lati=6, pesi=pesi)
        # laccio e ciuffo in fondo
        c, t = A[-1], (A[-1] - A[-3]).normalized()
        x = Vector((1, 0, 0))
        y = t.cross(x).normalized()
        for g in range(2):
            S.tubo(p.C, 'laccio', [c + t * (g * 0.010 - 0.004) * u + (x * math.cos(2 * math.pi * i / 12) + y * math.sin(2 * math.pi * i / 12)) * 0.0155 * u for i in range(12)],
                   0.0052 * u, SETA, lati=5, pesi=pesi, chiuso=True)
        for i in range(6):
            f = 2 * math.pi * i / 6
            dd = x * math.cos(f) + y * math.sin(f)
            pts = [c + dd * 0.008 * u, c + t * 0.03 * u + dd * 0.017 * u, c + t * 0.065 * u + dd * 0.014 * u, c + t * (0.10 + 0.012 * (i % 3)) * u + dd * 0.003 * u]
            S.striscia(p.C, 'ciocche', K._curva(pts, 7), [w * u for w in (0.012, 0.020, 0.024, 0.023, 0.019, 0.012, 0.003)], spessore=0.0, colore=COL,
                       pesi=pesi, proietta=False, normali=[dd] * 7, arco=0.005 * u)
    if S.donna:
        p.viso([(-60, 0.170, -5), (58, 0.185, -5), (-20, 0.085, 24)])
    else:
        p.viso([(-54, 0.105, -4), (50, 0.120, -4), (18, 0.070, 26)])


# ------------------------------------------------------------------ chioma da uomo: tutta all'indietro, fino alle scapole
def criniera(S, T):
    p = Pettine(S, T, 'capelli_chioma', 12, gonfio=0.012)
    p.tirate([-128, -108, -90, -73, -57, -42, -28, -13, 4, 18, 33, 48, 64, 81, 99, 119], largo=0.044, stacco=0.007, fino=0.80, punta=0.014)
    _sulla_schiena(p, lungo=0.055)
    p.viso([(-64, 0.175, -3), (60, 0.190, -3)], largo=0.021)
    p.viso([(-10, 0.095, 30), (24, 0.070, 24)])


def crea(S, T):
    for f in (coda, nodo, treccia) + (() if S.donna else (criniera,)):
        f(S, T)


# ------------------------------------------------------------------ barbe
def barbe(corpo):
    """Dalla barba piena del pacchetto (`capo_barba__1`) altre tre fogge: baffi, pizzetto, barba da eremita. Non si taglia:
    quello che non serve rientra sotto la pelle, così gli orli sfumano da soli; le facce tutte nascoste si tolgono."""
    piena = bpy.data.objects.get('capo_barba__1')
    if piena is None:
        return
    import numpy as np
    co = np.array([v.co for v in piena.data.vertices])
    bocca = float(co[:, 2].min()) + 0.0955                  # quota della bocca: sopra ci sono i baffi
    bm0 = bmesh.new()
    bm0.from_mesh(corpo.data)
    bvh = BVHTree.FromBMesh(bm0)
    s = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(min(1.0, max(0.0, (x - a) / (b - a))))

    def nascosta(foggia, p):
        x, z = abs(p.x), p.z - bocca
        if foggia == 'baffi':
            return max(s(x, 0.050, 0.062), s(-z, -0.002, 0.012) if x < 0.030 else s(-z, 0.010, 0.026))
        if foggia == 'pizzetto':
            return s(x, 0.030, 0.050) if z < -0.012 else s(x, 0.047, 0.062)
        return 0.0

    for foggia in ('baffi', 'pizzetto', 'eremita'):
        ob = piena.copy()
        ob.data = piena.data.copy()
        ob.name = ob.data.name = f'capo_{foggia}__1'
        bpy.context.scene.collection.objects.link(ob)
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        quanto = {}
        for v in bm.verts:
            w = quanto[v] = nascosta(foggia, v.co)
            if w > 0:
                loc, nor, _, _ = bvh.find_nearest(v.co)
                v.co = v.co.lerp(loc - nor * 0.006, w)
            if foggia == 'eremita':
                giu = max(0.0, bocca - 0.022 - v.co.z) / 0.074                  # 0 sotto il labbro, 1 in punta
                if giu > 0 and abs(v.co.x) < 0.075:
                    k = giu ** 1.25
                    v.co.z -= 0.215 * k
                    v.co.x *= 1.0 - 0.38 * giu * giu
                    v.co.y += -0.004 * math.sin(giu * math.pi) - 0.030 * k * 0.4
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(quanto[v] > 0.97 for v in f.verts)], context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        bm.to_mesh(ob.data)
        bm.free()
    bm0.free()
