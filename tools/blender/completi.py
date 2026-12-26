# Regni di Giada — completi per classe e per grado, costruiti attorno al corpo base e legati al suo scheletro.
#
# Usato da importa_eroi.py. Per ogni classe (lama, ombra, monaco, mistico) si costruiscono:
#   capo_<classe>_base__<parte>   vesti di sotto, sempre indossate (pantaloni, veste, fasce...)
#   capo_<classe>_<g>__<parte>    sopravveste/armatura del grado g (0 = senza armatura, 1-4 = gradi degli oggetti)
# Parti (il client sceglie lo shader dalla parte, il colore dal modello o dal gioco):
#   stoffa (colore «robe» della classe), stoffa2 («pants»), fascia («trim»), regno (colore del regno),
#   cuoio, piastre (metallo liscio), lamelle (metallo: le file sovrapposte sono geometria, le giunture fra le piastre le
#   disegna lo shader metallo.gdshader), bordo (finiture d'oro o di bronzo), grani (legno, giada), gemma (luminosa),
#   carta (talismani). L'esportatore glTF non scrive le UV (nessuna texture): gli shader usano le coordinate del modello.
# Corpo femminile (donna=True): stessi completi; il Monaco aggiunge la fascia al petto (il busto resta scoperto ai lati).
# Geometria vera: superfici campionate attorno al corpo con raggi dall'interno (busto, arti), poi spessore e orli;
# piastre, spallacci, borchie, grani, lame e ornamenti sono solidi a parte. Pesi: quelli del punto del corpo più vicino
# (le vesti seguono la pelle), pesi rigidi per i pezzi duri (spallacci, ornamenti), pesi bacino → coscia per le falde.
# Convenzioni: Z in alto, personaggio rivolto verso -Y, sinistra del personaggio = +X, trasformazioni già applicate.
# Angoli attorno al busto in gradi: 0 = sinistra (+X), -90 = davanti, 90 = dietro, 180 = destra.
import bpy, bmesh, contextlib, math, os
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
from mathutils.interpolate import poly_3d_calc

SU, AVANTI = Vector((0, 0, 1)), Vector((0, -1, 0))
CLASSI = ('lama', 'ombra', 'monaco', 'mistico')

# colori di partenza (lineari) delle parti che il gioco non tinge
CUOIO = (0.10, 0.055, 0.03)
CUOIO_CHIARO = (0.22, 0.12, 0.06)
ORO = (0.80, 0.52, 0.16)
BRONZO = (0.42, 0.25, 0.09)
ACCIAIO = (0.30, 0.32, 0.35)
ARGENTO = (0.62, 0.64, 0.68)


def _lim(x, a, b):
    return a if x < a else (b if x > b else x)


def _liscio(t):
    """Salita morbida da 0 a 1."""
    t = _lim(t, 0.0, 1.0)
    return t * t * (3 - 2 * t)


def _liscia(v, giri=1, chiusa=False):
    """Media mobile su una lista di numeri."""
    v = list(v)
    n = len(v)
    for _ in range(giri):
        w = v[:]
        for i in range(n):
            if chiusa:
                w[i] = (v[i - 1] + 2 * v[i] + v[(i + 1) % n]) / 4
            elif 0 < i < n - 1:
                w[i] = (v[i - 1] + 2 * v[i] + v[i + 1]) / 4
        v = w
    return v


def _raddoppia(punti, chiusa):
    """Gli stessi punti con uno in più fra due vicini, sulla curva morbida che passa per tutti (Catmull-Rom)."""
    n = len(punti)
    if n < 3:
        return punti
    out = []
    for i in range(n if chiusa else n - 1):
        b, c = punti[i], punti[(i + 1) % n]
        a = punti[i - 1] if chiusa or i else b * 2 - c
        d = punti[(i + 2) % n] if chiusa or i < n - 2 else c * 2 - b
        out += [b, (b + c) * 0.5625 - (a + d) * 0.0625]
    return out if chiusa else out + [punti[-1]]


SCHIENE = {}          # quanto sporgono dietro i capi dell'ultimo corpo costruito: `Sarto.misura_schiene` → indice.json («schiena»)


class Sarto:
    """Strumenti per cucire capi attorno a un corpo (oggetto mesh con gruppi di vertici) e al suo scheletro."""

    def __init__(self, corpo, arm, H, donna=False):
        self.corpo, self.arm, self.donna = corpo, arm, donna
        self.u = H / 1.8
        self.B = arm.data.bones
        me = corpo.data
        gr = {g.index: g.name for g in corpo.vertex_groups}
        self.vpesi = [{gr[g.group]: g.weight for g in v.groups if g.group in gr and g.weight > 0.01} for v in me.vertices]
        self.bm = bmesh.new()
        self.bm.from_mesh(me)
        self.bm.faces.ensure_lookup_table()
        self.bvh = BVHTree.FromBMesh(self.bm)
        self.parti = {}            # (capo, parte) -> bmesh
        self.colori = {}           # (capo, parte) -> colore
        self.specifiche = []       # pesi: 0 = dal corpo, altrimenti indice + 1 in questa lista (dict o funzione)
        self._libero = None        # stoffa sciolta: vedi `sciolto`
        self._centri = {}
        u = self.u
        B = self.B
        self.z_vita = B['spine'].head_local.z
        self.z_collo = B['neck'].head_local.z
        self.z_spalla = B['upper_arm_L'].head_local.z
        self.z_ascella = self.z_spalla - 0.10 * u
        self.z_anca = B['thigh_L'].head_local.z
        self.z_ginocchio = B['shin_L'].head_local.z
        self.z_caviglia = B['foot_L'].head_local.z
        hit = self.bvh.ray_cast(Vector((0, B['hips'].head_local.y, 0.3)), SU, 3.0)[0]
        self.z_cavallo = hit.z if hit else self.z_anca - 0.1 * u

    # ------------------------------------------------------------------ misure
    def ossa(self, n):
        b = self.B[n]
        return b.head_local.copy(), b.tail_local.copy()

    def vicino(self, p):
        loc, nor, idx, d = self.bvh.find_nearest(p)
        return loc, idx

    def pesi_in(self, p):
        """Pesi delle ossa nel punto del corpo più vicino a p (al massimo 4, normalizzati)."""
        loc, idx = self.vicino(p)
        f = self.bm.faces[idx]
        w = poly_3d_calc([v.co for v in f.verts], loc)
        out = {}
        for v, k in zip(f.verts, w):
            for b, x in self.vpesi[v.index].items():
                out[b] = out.get(b, 0.0) + x * k
        out.pop('root', None)
        top = sorted(out.items(), key=lambda t: -t[1])[:4]
        s = sum(x for _, x in top) or 1.0
        return {b: x / s for b, x in top}

    def fuori(self, p):
        loc, idx = self.vicino(p)
        d = p - loc
        if d.length < 1e-6:
            return self.bm.faces[idx].normal.copy()
        return d.normalized()

    def raggio(self, o, d, rmin, rmax):
        """Distanza dal punto interno o alla pelle, lungo d (il primo punto in uscita)."""
        hit = self.bvh.ray_cast(o, d, rmax)[0]
        return _lim((hit - o).length if hit else rmax, rmin, rmax)

    def uscita(self, o, d, rmax):
        """Distanza dell'ultima superficie attraversata lungo d entro rmax (0 se nessuna)."""
        r, p = 0.0, o.copy()
        for _ in range(8):
            hit = self.bvh.ray_cast(p, d, rmax - (p - o).length)[0]
            if not hit:
                break
            r = (hit - o).length
            p = hit + d * 0.002
            if r >= rmax:
                break
        return r

    def centro(self, z):
        """Centro del busto alla quota z (a metà fra petto e schiena)."""
        k = round(z, 3)
        if k not in self._centri:
            y0 = self.B['hips'].head_local.y * 0.5
            o = Vector((0, y0, z))
            f = self.raggio(o, Vector((0, -1, 0)), 0.02, 0.6)
            b = self.raggio(o, Vector((0, 1, 0)), 0.02, 0.6)
            if (f > 0.55 or b > 0.55) and z < self.B['hips'].head_local.z:
                # fra le gambe: l'asse resta quello del bacino
                c = self.centro(z + 0.03)
                self._centri[k] = Vector((0, c.y, z))
            else:
                self._centri[k] = Vector((0, y0 + (b - f) / 2, z))
        return self._centri[k]

    @staticmethod
    def dir(a):
        a = math.radians(a)
        return Vector((math.cos(a), math.sin(a), 0))

    # ------------------------------------------------------------------ costruzione
    def _bm(self, capo, parte, colore):
        k = (capo, parte)
        if k not in self.parti:
            bm = bmesh.new()
            bm.verts.layers.int.new('spec')
            bm.verts.layers.float.new('lib')        # metri di stoffa sciolta sopra il vertice (0 = cucita): vedi `sciolto`
            bm.loops.layers.uv.new('UVMap')
            bm.loops.layers.uv.new('Orlo')          # seconda UV: (lungo l'orlo, distanza dall'orlo) in metri → shader
            self.parti[k] = bm
            self.colori[k] = colore
        return self.parti[k]

    @contextlib.contextmanager
    def sciolto(self, metri):
        """Tutto quello che si costruisce qui dentro è stoffa SCIOLTA: metri(co) = metri di stoffa fra il punto e dove è
        cucita (≤ 0 = cucita). Arriva al gioco nel verde del colore dei vertici e lo legge `panno.gdshaderinc`: la stoffa
        si alza col vento della corsa e ondeggia tanto più quanto è lontana dalla cucitura. Orli, nappe e placche appesi
        allo stesso pezzo vanno costruiti nello stesso blocco, così si muovono insieme a lui."""
        prima, self._libero = self._libero, metri
        try:
            yield
        finally:
            self._libero = prima

    def _lib(self, co):
        return max(0.0, self._libero(co)) if self._libero is not None else 0.0

    def davanti_a(self, capo, parte, x, z, verso=-1):
        """Il punto più in fuori (davanti: verso = -1, dietro: 1) di un pezzo già costruito, a quella x e quella quota:
        serve ad appoggiare un pezzo sopra un altro. None se lì il pezzo non c'è."""
        bm = self.parti.get((capo, parte))
        if bm is None:
            return None
        k = (capo, parte, len(bm.verts))
        if getattr(self, '_sopra', (None,))[0] != k:
            bm.faces.ensure_lookup_table()
            self._sopra = (k, BVHTree.FromBMesh(bm))
        return self._sopra[1].ray_cast(Vector((x, 3.0 * verso, z)), Vector((0, -verso, 0)))[0]

    def ingombro(self, capi, o, d, parti=None):
        """Quanto sporge, dal punto o nella direzione d, la cosa più in fuori già costruita nei capi dati (0 = niente)."""
        fuori = 0.0
        lontano = 1.2 * self.u
        for (capo, parte), bm in self.parti.items():
            if capo not in capi or not bm.faces or (parti and parte not in parti):
                continue
            k = (capo, parte)
            alberi = self.__dict__.setdefault('_alberi', {})
            if alberi.get(k, (0,))[0] != len(bm.verts):
                bm.faces.ensure_lookup_table()
                alberi[k] = (len(bm.verts), BVHTree.FromBMesh(bm))
            q = alberi[k][1].ray_cast(o + d * lontano, -d, lontano)[0]
            if q is not None:
                fuori = max(fuori, (q - o).dot(d))
        return fuori

    def distanza(self, capo, parte, o, d, lontano):
        """A che distanza da o, nella direzione d, c'è un pezzo già costruito (None = non c'è entro «lontano»)."""
        bm = self.parti.get((capo, parte))
        if bm is None or not bm.faces:
            return None
        k = (capo, parte)
        alberi = self.__dict__.setdefault('_alberi', {})
        if alberi.get(k, (0,))[0] != len(bm.verts):
            bm.faces.ensure_lookup_table()
            alberi[k] = (len(bm.verts), BVHTree.FromBMesh(bm))
        q = alberi[k][1].ray_cast(o, d, lontano)[0]
        return None if q is None else (q - o).length

    def pesi_gambe(self, z0, coscia=0.96, stinco=0.92):
        """Pesi della stoffa lunga che pende attorno alle gambe: bacino in vita, poi la coscia del suo lato e, sotto il
        ginocchio, lo stinco. In mezzo il peso si divide fra le due gambe (la stoffa resta tesa). Così in corsa il
        ginocchio alza la veste invece di bucarla."""
        u = self.u
        z1 = min(self.z_cavallo, self.z_anca - 0.08 * u)
        zg = self.z_ginocchio

        def pesi(co):
            t = _lim((z0 - co.z) / max(1e-3, z0 - z1), 0, 1)
            w = coscia * t * t * (3 - 2 * t)
            k = _lim(0.5 + co.x / (0.16 * u), 0, 1)
            q = _lim((zg + 0.08 * u - co.z) / (0.16 * u), 0, 1)        # si piega al ginocchio, come la gamba
            q = stinco * q * q * (3 - 2 * q)
            return {'hips': 1 - w, 'thigh_L': w * (1 - q) * k, 'thigh_R': w * (1 - q) * (1 - k),
                    'shin_L': w * q * k, 'shin_R': w * q * (1 - k)}
        return pesi

    def _spec(self, pesi):
        if pesi is None or pesi == 'corpo':
            return 0
        self.specifiche.append(pesi)
        return len(self.specifiche)

    def griglia(self, capo, parte, righe, colore=(1, 1, 1), chiusa=False, spessore=0.0, pesi='corpo', fuori=None,
                uv=None, chiudi_fondo=False, orli='bordi', per_fila=2):
        """Superficie da righe di punti (tutte lunghe uguali). spessore > 0: guscio solido verso l'interno.
        fuori(p) → verso esterno (di base: lontano dal corpo). uv: righe di (u, v); di base in metri lungo righe e colonne.
        orli: come si calcola la seconda UV «Orlo» (x lungo l'orlo, y distanza dall'orlo), letta dagli shader per
        filetti, ribattini, ricami e usura: 'bordi' = prima e ultima riga (e prima e ultima colonna se aperta);
        'nastro' = i lati di un nastro (righe = sezioni); 'file0' / 'file1' = una fila di piastre ogni `per_fila` righe
        (due = piastra dritta, di più = piastra che segue la curva del corpo), l'orlo esposto è la prima / l'ultima della
        fila; None = nessun orlo (y grande)."""
        bm = self._bm(capo, parte, colore)
        spec = bm.verts.layers.int['spec']
        lib = bm.verts.layers.float['lib']
        uvl = bm.loops.layers.uv['UVMap']
        orl = bm.loops.layers.uv['Orlo']
        s = self._spec(pesi)
        n = len(righe[0])
        m = len(righe)
        # misure lungo righe (uu) e colonne (vv), in metri
        UU, VV = [], []
        vv = [0.0] * n
        for j, r in enumerate(righe):
            if j:
                vv = [vv[i] + (r[i] - righe[j - 1][i]).length for i in range(n)]
            uu = [0.0]
            for i in range(1, n):
                uu.append(uu[-1] + (r[i] - r[i - 1]).length)
            UU.append(uu)
            VV.append(vv)
        if uv is None:
            uv = [list(zip(UU[j], VV[j])) for j in range(m)]
        # distanza dall'orlo per vertice
        D = [[1.0] * n for _ in range(m)]
        X = [list(r) for r in UU]          # coordinata lungo l'orlo
        if orli == 'bordi':
            for j in range(m):
                for i in range(n):
                    d = min(VV[j][i] - VV[0][i], VV[-1][i] - VV[j][i])
                    if not chiusa:
                        d = min(d, UU[j][i], UU[j][-1] - UU[j][i])
                    D[j][i] = d
        elif orli == 'nastro':
            # nastri (cinghie, stole): le righe sono sezioni, l'orlo corre lungo i lati
            for j in range(m):
                for i in range(n):
                    D[j][i] = min(UU[j][i], UU[j][-1] - UU[j][i])
                    X[j][i] = VV[j][i]
        elif orli in ('file0', 'file1'):
            for j0 in range(0, m - per_fila + 1, per_fila):
                jl = j0 if orli == 'file0' else j0 + per_fila - 1
                for jo in range(j0, j0 + per_fila):
                    for i in range(n):
                        D[jo][i] = abs(VV[jo][i] - VV[jl][i])
                    if jo != jl:
                        X[jo] = list(UU[jl])       # la fila intera usa le misure del suo orlo: giunture dritte
            if m % per_fila:
                D[-1] = [0.0] * n
            if not chiusa:
                for j in range(m):
                    for i in range(n):
                        D[j][i] = min(D[j][i], UU[j][i], UU[j][-1] - UU[j][i])
        vs = []
        for r in righe:
            riga = []
            for p in r:
                v = bm.verts.new(p)
                v[spec] = s
                v[lib] = self._lib(v.co)
                riga.append(v)
            vs.append(riga)
        facce = []
        for j in range(len(righe) - 1):
            for i in range(n if chiusa else n - 1):
                i2 = (i + 1) % n
                q = (vs[j][i], vs[j][i2], vs[j + 1][i2], vs[j + 1][i])
                if len(set(q)) < 4:
                    continue
                cu = [uv[j][i], uv[j][i2] if i2 else (uv[j][i][0] + (righe[j][i2] - righe[j][i]).length, uv[j][i][1]),
                      uv[j + 1][i2] if i2 else (uv[j + 1][i][0] + (righe[j + 1][i2] - righe[j + 1][i]).length, uv[j + 1][i][1]), uv[j + 1][i]]
                co = [(X[j][i], D[j][i]), (X[j][i2] if i2 else X[j][i] + (righe[j][i2] - righe[j][i]).length, D[j][i2]),
                      (X[j + 1][i2] if i2 else X[j + 1][i] + (righe[j + 1][i2] - righe[j + 1][i]).length, D[j + 1][i2]),
                      (X[j + 1][i], D[j + 1][i])]
                pezzi = [((0, 1, 2, 3), co)]
                if orli == 'bordi' and not chiusa:
                    # lungo i fianchi l'orlo corre in verticale, e la coordinata lungo l'orlo è quella delle colonne (con quella
                    # delle righe il ricamo si stirava in fili storti)
                    angoli = ((j, i), (j, i2), (j + 1, i2), (j + 1, i))
                    cv = [(VV[a][b], D[a][b]) for a, b in angoli]
                    d_lato = sum(min(UU[a][b], UU[a][-1] - UU[a][b]) for a, b in angoli)
                    d_capo = sum(min(VV[a][b] - VV[0][b], VV[-1][b] - VV[a][b]) for a, b in angoli)
                    pezzi = [((0, 1, 2, 3), cv if d_lato < d_capo else co)]
                    if m > 2 and n > 2 and i in (0, n - 2) and j in (0, m - 2):
                        # nell'angolo del pannello il ricamo gira: la faccia si divide sulla diagonale che parte dall'angolo
                        giu, sin = j == 0, i == 0
                        pezzi = ([((0, 1, 2), co if giu else cv), ((0, 2, 3), cv if giu else co)] if giu == sin else
                                 [((0, 1, 3), co if giu else cv), ((1, 2, 3), cv if giu else co)])
                for quali, orlo_uv in pezzi:
                    try:
                        f = bm.faces.new([q[k] for k in quali])
                    except ValueError:
                        continue
                    for l, k in zip(f.loops, quali):
                        l[uvl].uv = cu[k]
                        l[orl].uv = orlo_uv[k]                      # (Godot la legge così com'è)
                    facce.append(f)
        if chiudi_fondo and chiusa:
            for riga in (vs[0], vs[-1]):
                try:
                    f = bm.faces.new(riga)
                    facce.append(f)
                except ValueError:
                    pass
        self._orienta(bm, facce, fuori)
        if spessore > 0 and facce:
            self._solido(bm, facce, spessore)
        return vs

    def _orienta(self, bm, facce, fuori):
        if not facce:
            return
        bm.normal_update()
        tot = 0.0
        for f in facce:
            c = f.calc_center_median()
            tot += f.normal.dot(fuori(c) if fuori else self.fuori(c))
        if tot < 0:
            bmesh.ops.reverse_faces(bm, faces=facce)

    def _solido(self, bm, facce, spessore):
        """Spessore leggero: solo il bordino lungo gli orli (verso l'interno), senza la seconda pelle di dentro.
        Gli shader disegnano entrambe le facce: da fuori il pezzo sembra pieno e costa la metà dei triangoli."""
        bm.normal_update()
        fs = set(facce)
        lati = [e for f in facce for e in f.edges if sum(1 for g in e.link_faces if g in fs) == 1]
        lati = list(set(lati))
        if not lati:
            return
        nor = {v: v.normal.copy() for e in lati for v in e.verts}
        prima = set(bm.verts)
        ret = bmesh.ops.extrude_edge_only(bm, edges=lati)
        spec = bm.verts.layers.int.get('spec')
        lib = bm.verts.layers.float.get('lib')
        orl = bm.loops.layers.uv.get('Orlo')
        for v in ret['geom']:
            if isinstance(v, bmesh.types.BMVert) and v not in prima:
                orig = next((e.other_vert(v) for e in v.link_edges if e.other_vert(v) in nor), None)
                if orig is not None:
                    v.co = orig.co - nor[orig] * spessore
                    if spec is not None:
                        v[spec] = orig[spec]
                    if lib is not None:
                        v[lib] = orig[lib]
        for f in ret['geom']:
            if orl is not None and isinstance(f, bmesh.types.BMFace):
                for l in f.loops:
                    l[orl].uv = (l[orl].uv.x, 0.0)          # il bordino è orlo

    def mesh_primitiva(self, capo, parte, crea, colore, pesi, matrice=Matrix.Identity(4)):
        """Aggiunge una primitiva di bmesh.ops (crea(bm_tmp)) trasformata da matrice."""
        tmp = bmesh.new()
        tmp.loops.layers.uv.new('UVMap')
        crea(tmp)
        bmesh.ops.transform(tmp, matrix=matrice, verts=tmp.verts)
        me = bpy.data.meshes.new('tmp')
        tmp.to_mesh(me)
        tmp.free()
        bm = self._bm(capo, parte, colore)
        spec = bm.verts.layers.int['spec']
        prima = set(bm.verts)
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        s = self._spec(pesi)
        lib = bm.verts.layers.float['lib']
        orl = bm.loops.layers.uv['Orlo']
        for v in bm.verts:
            if v not in prima:
                v[spec] = s
                v[lib] = self._lib(v.co)
                for l in v.link_loops:
                    l[orl].uv = (0.0, 1.0)          # lontano dagli orli

    # ------------------------------------------------------------------ vesti aderenti: la pelle ritagliata
    def guscio(self, capo, parte, campo, stacco=0.012, colore=(1, 1, 1), spessore=0.0, liscia=6, seme=None, pesi='corpo', riduci=0.32,
               bordo=None):
        """Veste ricavata dalla pelle: si tiene la zona dove campo(co) > 0, tagliata esattamente sulla linea campo = 0
        (orli puliti), gonfiata di «stacco» (m o funzione co → m), lisciata (la stoffa non entra nei solchi dei muscoli).
        seme: punto; si tiene solo il pezzo connesso più vicino. bordo: (raggio, parte, colore) di un cordoncino sugli orli.
        Ritorna gli orli come liste di punti."""
        bm = self.bm.copy()
        for l in list(bm.verts.layers.deform):
            bm.verts.layers.deform.remove(l)
        bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)        # cuciture delle UV: la pelle diventa un pezzo solo
        f = {v: campo(v.co) for v in bm.verts}
        bmesh.ops.delete(bm, geom=[fa for fa in bm.faces if all(f[v] < 0 for v in fa.verts)
                                   and all(f[w] < 0 for v in fa.verts for e in v.link_edges for w in e.verts)], context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        tagli = set()
        for e in list(bm.edges):
            a, b = e.verts
            fa, fb = f[a], f[b]
            if (fa > 0) != (fb > 0) and abs(fa - fb) > 1e-12:
                t = fa / (fa - fb)
                if t < 1e-4:
                    tagli.add(a)
                    f[a] = 0.0
                    continue
                if t > 1 - 1e-4:
                    tagli.add(b)
                    f[b] = 0.0
                    continue
                ne, nv = bmesh.utils.edge_split(e, a, t)
                nv.co = a.co.lerp(b.co, t)
                f[nv] = 0.0
                tagli.add(nv)
        for fa in list(bm.faces):
            cs = [v for v in fa.verts if v in tagli]
            if len(cs) == 2:
                a, b = cs
                if not any(a in e.verts and b in e.verts for e in fa.edges):
                    try:
                        bmesh.utils.face_split(fa, a, b)
                    except Exception:
                        pass
        bmesh.ops.delete(bm, geom=[fa for fa in bm.faces if any(f.get(v, -1) < -1e-9 for v in fa.verts)], context='FACES')
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        if seme is not None and bm.faces:
            # pezzo connesso al seme
            bm.faces.ensure_lookup_table()
            iniz = min(bm.faces, key=lambda fa: (fa.calc_center_median() - Vector(seme)).length_squared)
            visti, coda = {iniz}, [iniz]
            while coda:
                fa = coda.pop()
                for e in fa.edges:
                    for g in e.link_faces:
                        if g not in visti:
                            visti.add(g)
                            coda.append(g)
            bmesh.ops.delete(bm, geom=[fa for fa in bm.faces if fa not in visti], context='FACES')
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
        if not bm.faces:
            bm.free()
            return []
        # gonfia, liscia, e riporta fuori quello che è rientrato
        st = stacco if callable(stacco) else (lambda co, s=stacco: s)
        bm.normal_update()
        for v in bm.verts:
            v.co += v.normal * st(v.co)
        bordo_v = [v for v in bm.verts if v.is_boundary]
        interni = [v for v in bm.verts if not v.is_boundary]
        for _ in range(liscia):
            bmesh.ops.smooth_vert(bm, verts=interni, factor=0.6, use_axis_x=True, use_axis_y=True, use_axis_z=True)
            nuove = {}
            for v in bordo_v:                      # gli orli si lisciano lungo se stessi
                vic = [e.other_vert(v) for e in v.link_edges if e.is_boundary]
                if len(vic) == 2:
                    nuove[v] = v.co * 0.5 + (vic[0].co + vic[1].co) * 0.25
            for v, co in nuove.items():
                v.co = co
            for v in bm.verts:
                loc, idx = self.vicino(v.co)
                d = v.co - loc
                minimo = st(v.co) * 0.8
                if d.length < minimo or d.dot(self.bm.faces[idx].normal) < 0:
                    n = self.bm.faces[idx].normal
                    v.co = loc + n * minimo
        bm.normal_update()
        if riduci < 1:
            # la pelle è fitta: la veste lisciata ne regge meno della metà (orli compresi)
            me = bpy.data.meshes.new('tmp')
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new('tmp', me)
            bpy.context.scene.collection.objects.link(ob)
            mod = ob.modifiers.new('riduci', 'DECIMATE')
            mod.ratio = riduci
            dg = bpy.context.evaluated_depsgraph_get()
            bm = bmesh.new()
            bm.from_object(ob, dg)
            bpy.data.objects.remove(ob, do_unlink=True)
            bpy.data.meshes.remove(me)
            bm.normal_update()
        # dopo la riduzione le facce larghe tagliano le curve convesse (il seno): dove il centro di una faccia è finito
        # sotto la pelle, i suoi vertici si riportano fuori
        for _ in range(4):
            spinte = {}
            for fa in bm.faces:
                c = fa.calc_center_median()
                loc, idx = self.vicino(c)
                prof = (c - loc).dot(self.bm.faces[idx].normal)
                minimo = st(c) * 0.4
                if prof < minimo:
                    for v in fa.verts:
                        spinte[v] = max(spinte.get(v, 0.0), minimo - prof)
            if not spinte:
                break
            for v, d in spinte.items():
                loc, idx = self.vicino(v.co)
                v.co += self.bm.faces[idx].normal * d * 1.15
        # e dal lato della pelle: un vertice del corpo (maglia rada: l'apice del seno è un cono) può bucare una faccia
        # larga della veste; si cerca la veste SOTTO ogni vertice coperto e la si riporta sopra
        self.bm.normal_update()
        for _ in range(3):
            bm.faces.ensure_lookup_table()
            gb = BVHTree.FromBMesh(bm)
            spinte = {}
            for pv in self.bm.verts:
                if campo(pv.co) <= 0:
                    continue
                loc, nor, idx, dist = gb.ray_cast(pv.co + pv.normal * 1e-4, -pv.normal, 0.04 * self.u)
                if loc is None:
                    continue
                serve = dist + st(pv.co) * 0.6
                for gv in bm.faces[idx].verts:
                    spinte[gv] = max(spinte.get(gv, 0.0), serve)
            if not spinte:
                break
            for gv, d in spinte.items():
                loc, idx = self.vicino(gv.co)
                gv.co += self.bm.faces[idx].normal * d
        bm.normal_update()
        orli = self._orli(bm)
        self._uv_orlo(bm, orli)
        if spessore > 0:
            self._solido(bm, bm.faces[:], spessore)
        me = bpy.data.meshes.new('tmp')
        bm.to_mesh(me)
        bm.free()
        for k, l in enumerate(me.uv_layers):
            if l.name != 'Orlo':
                l.name = 'UVMap' if k == 0 else f'scarta{k}'
        dest = self._bm(capo, parte, colore)
        spec = dest.verts.layers.int['spec']
        prima = set(dest.verts)
        dest.from_mesh(me)
        bpy.data.meshes.remove(me)
        s = self._spec(pesi)
        lib = dest.verts.layers.float['lib']
        for v in dest.verts:
            if v not in prima:
                v[spec] = s
                v[lib] = self._lib(v.co)
        if bordo:
            r, p2, c2 = bordo
            for o in orli:
                if len(o) > 3:
                    L = sum((b - a).length for a, b in zip(o, o[1:]))
                    chiuso = len(o) > 8 and (o[0] - o[-1]).length < 0.05 * self.u
                    m = max(12, int(L / (0.011 * self.u)))
                    filo = self._ricampiona(o, m, chiuso)
                    for _ in range(5):                   # la maglia della pelle è rada: il cordoncino no
                        filo = [(filo[i - 1] + filo[i] * 2 + filo[(i + 1) % m]) / 4 if chiuso or 0 < i < m - 1 else filo[i] for i in range(m)]
                    self.tubo(capo, p2, filo, r, c2, lati=6, chiuso=chiuso, n=max(8, m // 2))
        return orli

    @staticmethod
    def _uv_orlo(bm, orli, passo=0.004):
        """Seconda UV di una superficie ritagliata: (lunghezza lungo l'orlo più vicino, distanza da quell'orlo) in metri."""
        from mathutils.kdtree import KDTree
        orl = bm.loops.layers.uv.get('Orlo') or bm.loops.layers.uv.new('Orlo')
        pts = []
        for o in orli:
            s = 0.0
            for a, b in zip(o, o[1:] + o[:1]):
                L = (b - a).length
                k = max(1, int(L / passo))
                for i in range(k):
                    pts.append((a.lerp(b, i / k), s + L * i / k))
                s += L
        if not pts:
            for f in bm.faces:
                for l in f.loops:
                    l[orl].uv = (0.0, 1.0)
            return
        kd = KDTree(len(pts))
        for i, (p, _) in enumerate(pts):
            kd.insert(p, i)
        kd.balance()
        val = {}
        for v in bm.verts:
            co, i, d = kd.find(v.co)
            val[v] = (pts[i][1], d)
        for f in bm.faces:
            for l in f.loops:
                l[orl].uv = val[l.vert]

    @staticmethod
    def _orli(bm):
        """Orli di una superficie come liste ordinate di punti (anelli chiusi o tratti aperti)."""
        lati = [e for e in bm.edges if e.is_boundary]
        vic = {}
        for e in lati:
            a, b = e.verts
            vic.setdefault(a, []).append(b)
            vic.setdefault(b, []).append(a)
        visti, out = set(), []
        for v0 in vic:
            if v0 in visti:
                continue
            giro = [v0]
            visti.add(v0)
            cur, prec = v0, None
            while True:
                nx = [w for w in vic[cur] if w is not prec and w not in visti]
                if not nx:
                    break
                prec, cur = cur, nx[0]
                visti.add(cur)
                giro.append(cur)
            out.append([v.co.copy() for v in giro])
        return out

    # ------------------------------------------------------------------ rivestimenti
    def busto(self, capo, parte, zb, zt, a0, a1, na=24, livelli=None, nv=8, stacco=0.02, colore=(1, 1, 1), spessore=0.0,
              drappo=0.55, convesso=True, rmax=0.40, pesi='corpo', chiusa=None, ritorna_raggi=False, orli='bordi', per_fila=2):
        """Rivestimento del busto: per ogni angolo da a0 ad a1 (gradi) quote da zb(a) a zt(a) (numeri o funzioni).
        livelli: [(frazione 0=basso..1=alto, scostamento extra in m)] al posto di nv quote uniformi.
        stacco: m (o funzione (z, a) → m) dalla pelle. drappo: quanto la stoffa può rientrare scendendo (pendenza)."""
        u = self.u
        zb_f = zb if callable(zb) else (lambda a, z=zb: z)
        zt_f = zt if callable(zt) else (lambda a, z=zt: z)
        st_f = stacco if callable(stacco) else (lambda z, a, s=stacco: s)
        if chiusa is None:
            chiusa = abs(a1 - a0) >= 359.9
        nang = na if chiusa else na + 1
        angoli = [a0 + (a1 - a0) * i / na for i in range(nang)]
        if livelli is None:
            livelli = [(k / nv, 0.0) for k in range(nv + 1)]
        livelli = sorted(livelli, key=lambda t: -t[0])          # dall'alto in basso
        # raggio della pelle per ogni (livello, angolo), poi rientri riempiti come farebbe la stoffa
        R = []
        for f, _ in livelli:
            riga = []
            for a in angoli:
                z = zb_f(a) + (zt_f(a) - zb_f(a)) * f
                riga.append(self.raggio(self.centro(z), self.dir(a), 0.03 * u, rmax * u))
            med = sorted(riga)[len(riga) // 2]
            R.append([min(r, med * 1.45) for r in riga])      # raggi finiti dentro un braccio
        if convesso:
            for riga in R:
                for _ in range(3):
                    for i in range(len(riga)):
                        if chiusa or 0 < i < len(riga) - 1:
                            m = (riga[i - 1] + riga[(i + 1) % len(riga)]) / 2
                            riga[i] = max(riga[i], m - 0.004 * u)
        for j in range(1, len(R)):                 # scendendo la stoffa non rientra più di «drappo» per metro
            for i in range(len(angoli)):
                a = angoli[i]
                dz = abs((zt_f(a) - zb_f(a)) * (livelli[j - 1][0] - livelli[j][0]))
                R[j][i] = max(R[j][i], R[j - 1][i] - drappo * dz)
        righe = []
        for j, (f, extra) in enumerate(livelli):
            riga = []
            for i, a in enumerate(angoli):
                z = zb_f(a) + (zt_f(a) - zb_f(a)) * f
                riga.append(self.centro(z) + self.dir(a) * (R[j][i] + st_f(z, a) + extra))
            righe.append(riga)
        righe.reverse()                                       # dal basso in alto
        vs = self.griglia(capo, parte, righe, colore, chiusa=chiusa, spessore=spessore, pesi=pesi, orli=orli, per_fila=per_fila,
                          fuori=lambda p: Vector((p.x, p.y - self.centro(p.z).y, 0)))
        return righe

    def arto(self, capo, parte, percorso, t0, t1, nv=10, na=20, stacco=0.015, colore=(1, 1, 1), spessore=0.0, rmax=0.16,
             livelli=None, pesi='corpo', drappo=0.6, rif=None, orli='bordi', morbido=False):
        """Tubo attorno a un arto: percorso = lista di punti (assi delle ossa), t0..t1 frazione della lunghezza.
        stacco: m o funzione (t, ang) → m. morbido: il doppio dei punti, in giro e in altezza (colletti e gorgiere: si guardano
        da vicino nella creazione del personaggio, e con 24 punti in giro si vedevano gli spigoli)."""
        u = self.u
        lung = [0.0]
        for a, b in zip(percorso, percorso[1:]):
            lung.append(lung[-1] + (b - a).length)
        L = lung[-1]

        def punto(t):
            s = t * L
            for k in range(len(percorso) - 1):
                if s <= lung[k + 1] or k == len(percorso) - 2:
                    seg = (s - lung[k]) / max(1e-6, lung[k + 1] - lung[k])
                    return percorso[k].lerp(percorso[k + 1], seg), (percorso[k + 1] - percorso[k]).normalized()
        st_f = stacco if callable(stacco) else (lambda t, a, s=stacco: s)
        if livelli is None:
            livelli = [(t0 + (t1 - t0) * k / nv, 0.0) for k in range(nv + 1)]
        R, assi = [], []
        for t, _ in livelli:
            c, d = punto(t)
            r0 = rif or (AVANTI if abs(d.dot(AVANTI)) < 0.8 else SU)
            x = r0 - d * r0.dot(d)
            x.normalize()
            y = d.cross(x)
            assi.append((c, x, y))
            riga = []
            for i in range(na):
                ang = 2 * math.pi * i / na
                dd = x * math.cos(ang) + y * math.sin(ang)
                riga.append(self.raggio(c, dd, 0.02 * u, rmax * u))
            for _ in range(3):
                for i in range(na):
                    riga[i] = max(riga[i], (riga[i - 1] + riga[(i + 1) % na]) / 2 - 0.003 * u)
            R.append(riga)
        for j in range(1, len(R)):
            dt = abs(livelli[j][0] - livelli[j - 1][0]) * L
            for i in range(na):
                R[j][i] = max(R[j][i], R[j - 1][i] - drappo * dt)
        righe = []
        for j, (t, extra) in enumerate(livelli):
            c, x, y = assi[j]
            riga = []
            for i in range(na):
                ang = 2 * math.pi * i / na
                dd = x * math.cos(ang) + y * math.sin(ang)
                riga.append(c + dd * (R[j][i] + st_f(t, math.degrees(ang)) + extra))
            righe.append(riga)
        if morbido:
            righe = [_raddoppia(r, True) for r in righe]
            righe = [list(r) for r in zip(*(_raddoppia(list(col), False) for col in zip(*righe)))]
        self.griglia(capo, parte, righe, colore, chiusa=True, spessore=spessore, pesi=pesi, orli=orli)
        return righe

    def striscia(self, capo, parte, punti, largo, stacco=0.01, spessore=0.006, colore=(1, 1, 1), pesi='corpo',
                 proietta=True, n=None, arco=0.0, chiusa=False, normali=None):
        """Nastro lungo una linea: se proietta, i punti sono portati a «stacco» dalla pelle (cinghie, stole, fasce).
        largo: m o lista per punto. normali: verso esterno per punto (di base: dal corpo)."""
        P = self._ricampiona(punti, n, chiusa) if n else [Vector(p) for p in punti]
        N = []
        for i, p in enumerate(P):
            if normali is not None:
                N.append(Vector(normali[i]).normalized())
            else:
                N.append(self.fuori(p))
        for _ in range(3):
            N = [(N[i - 1] + N[i] * 2 + N[(i + 1) % len(N)]).normalized() if (chiusa or 0 < i < len(N) - 1) else N[i] for i in range(len(N))]
        if proietta:
            st = stacco if callable(stacco) else (lambda p, v=stacco: v)
            Q = []
            for p, nn in zip(P, N):
                loc, _ = self.vicino(p)
                Q.append(loc + nn * st(p))
            for _ in range(2):
                Q = [(Q[i - 1] + Q[i] * 2 + Q[(i + 1) % len(Q)]) / 4 if (chiusa or 0 < i < len(Q) - 1) else Q[i] for i in range(len(Q))]
            for i, q in enumerate(Q):           # mai dentro la pelle
                loc, _ = self.vicino(q)
                if (q - loc).dot(N[i]) < st(q) * 0.8:
                    Q[i] = loc + N[i] * st(q)
            P = Q
        m = len(P)
        L = largo if isinstance(largo, (list, tuple)) else [largo] * m
        sx, dx, mid = [], [], []
        for i in range(m):
            t = (P[(i + 1) % m] - P[i - 1]) if (chiusa or 0 < i < m - 1) else (P[min(i + 1, m - 1)] - P[max(i - 1, 0)])
            lato = t.cross(N[i])
            if lato.length < 1e-8:
                lato = Vector((1, 0, 0))
            lato.normalize()
            sx.append(P[i] - lato * L[i] / 2)
            dx.append(P[i] + lato * L[i] / 2)
            mid.append(P[i] + N[i] * arco)
        righe = [[a, b, c] for a, b, c in zip(sx, mid, dx)]
        nn = {id(r): N[i] for i, r in enumerate(righe)}
        self.griglia(capo, parte, righe, colore, chiusa=False, spessore=spessore, pesi=pesi, orli='nastro')
        if chiusa:
            self.griglia(capo, parte, [righe[-1], righe[0]], colore, spessore=spessore, pesi=pesi, orli='nastro')
        return P, N

    @staticmethod
    def _ricampiona(punti, n, chiusa=False):
        pts = [Vector(p) for p in punti] + ([Vector(punti[0])] if chiusa else [])
        lung = [0.0]
        for a, b in zip(pts, pts[1:]):
            lung.append(lung[-1] + (b - a).length)
        L = lung[-1]
        out = []
        k = 0
        cnt = n if chiusa else n - 1
        for i in range(n):
            s = L * i / max(1, cnt)
            while k < len(pts) - 2 and lung[k + 1] < s:
                k += 1
            seg = (s - lung[k]) / max(1e-6, lung[k + 1] - lung[k])
            out.append(pts[k].lerp(pts[k + 1], _lim(seg, 0, 1)))
        return out

    def tubo(self, capo, parte, punti, raggio, colore=(1, 1, 1), lati=6, pesi='corpo', chiuso=False, n=None, tappi=True):
        """Tubo tondo lungo una linea (corde, bordi arrotondati, anelli). raggio: m o lista."""
        P = self._ricampiona(punti, n, chiuso) if n else [Vector(p) for p in punti]
        m = len(P)
        Rr = raggio if isinstance(raggio, (list, tuple)) else [raggio] * m
        righe = []
        prec = None
        for i in range(m):
            t = (P[(i + 1) % m] - P[i - 1]) if (chiuso or 0 < i < m - 1) else (P[min(i + 1, m - 1)] - P[max(i - 1, 0)])
            t.normalize()
            ref = prec if prec is not None else (SU if abs(t.dot(SU)) < 0.9 else Vector((1, 0, 0)))
            x = (ref - t * ref.dot(t)).normalized()
            prec = x
            y = t.cross(x)
            righe.append([P[i] + (x * math.cos(2 * math.pi * k / lati) + y * math.sin(2 * math.pi * k / lati)) * Rr[i] for k in range(lati)])
        if chiuso:
            righe.append(righe[0])
        assi = P + ([P[0]] if chiuso else [])

        def fuori(p):
            best = min(assi, key=lambda c: (c - p).length_squared)
            return p - best
        bm = self._bm(capo, parte, colore)
        vs = self.griglia(capo, parte, [list(reversed(r)) for r in righe], colore, chiusa=True, pesi=pesi, fuori=fuori, orli=None)
        if tappi and not chiuso:
            for riga in (vs[0], vs[-1]):
                try:
                    bm.faces.new(riga)
                except ValueError:
                    pass

    def sfera(self, capo, parte, c, r, colore=(1, 1, 1), pesi='corpo', seg=(8, 5), scala=(1, 1, 1), rot=None):
        M = Matrix.Translation(c) @ (rot.to_4x4() if rot else Matrix.Identity(4)) @ Matrix.Diagonal((scala[0] * r, scala[1] * r, scala[2] * r, 1))
        self.mesh_primitiva(capo, parte, lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=seg[0], v_segments=seg[1], radius=1.0, calc_uvs=True),
                            colore, self._rigido(c) if pesi == 'corpo' else pesi, M)

    def gemma(self, capo, parte, c, r, normale, colore=(1, 1, 1), pesi='corpo', lati=8, alto=0.6, castone=None, accesa=False):
        """Pietra tagliata a brillante: cintura, due giri di faccette, la tavola in cima. Nella UV «Orlo» c'è il posto sulla
        pietra (10 + x, y; da -1 a 1, y verso l'alto): gemma.gdshader ne fa le faccette vive e la luce sul fondo.
        castone: (parte, colore) del cerchietto di metallo che la tiene. accesa: niente taglio, luce piena (occhi)."""
        n = Vector(normale).normalized()
        su = (SU - n * SU.dot(n)) if abs(n.dot(SU)) < 0.9 else Vector((1, 0, 0))
        su.normalize()
        lato = su.cross(n)
        bm = self._bm(capo, parte, colore)
        spec = bm.verts.layers.int['spec']
        P = self._rigido(c) if pesi == 'corpo' else pesi
        s = self._spec(P)
        def giro(raggio, h, mezzo):
            out = []
            for k in range(lati):
                a = 2 * math.pi * (k + mezzo) / lati
                out.append(vertice(raggio * math.cos(a), raggio * math.sin(a), h))
            return out
        posto = {}
        def vertice(x, y, h):
            v = bm.verts.new(c + (lato * x + su * y + n * h) * r)
            v[spec] = s
            posto[v] = (x, y)
            return v
        a, b, t = giro(1.0, 0.0, 0.0), giro(0.80, alto * 0.62, 0.5), giro(0.50, alto * 0.95, 1.0)
        cima, fondo = vertice(0, 0, alto), vertice(0, 0, -0.25)
        orl = bm.loops.layers.uv['Orlo']
        for k in range(lati):
            q = (k + 1) % lati
            for terna in ((a[k], a[q], b[k]), (b[k], a[q], b[q]), (b[k], b[q], t[k]), (t[k], b[q], t[q]), (t[k], t[q], cima),
                          (a[q], a[k], fondo)):
                for l in bm.faces.new(terna).loops:
                    x, y = posto[l.vert]
                    l[orl].uv = (0.0, 1.0) if accesa else (10.0 + x, y)
        if castone:
            cerchio = [c + (lato * math.cos(2 * math.pi * k / 12) + su * math.sin(2 * math.pi * k / 12)) * r * 1.05 + n * r * 0.06 for k in range(12)]
            self.tubo(capo, castone[0], cerchio, r * 0.16, castone[1], lati=4, pesi=P, chiuso=True)

    def borchia(self, capo, parte, c, r, normale, alto=0.4, colore=(1, 1, 1), pesi='corpo', lati=6):
        """Borchia: cupoletta bassa appoggiata su un piano di normale data."""
        n = Vector(normale).normalized()
        x = (SU - n * SU.dot(n)) if abs(n.dot(SU)) < 0.9 else Vector((1, 0, 0))
        x.normalize()
        y = n.cross(x)
        righe = []
        anelli = ((1.0, 0.0), (0.92, 0.45), (0.6, 0.85), (0.05, 1.0)) if lati > 6 else ((1.0, 0.0), (0.75, 0.65), (0.08, 1.0))
        for k, (rr, h) in enumerate(anelli):
            righe.append([c + (x * math.cos(2 * math.pi * i / lati) + y * math.sin(2 * math.pi * i / lati)) * r * rr + n * r * alto * h for i in range(lati)])
        self.griglia(capo, parte, righe, colore, chiusa=True, pesi=self._rigido(c) if pesi == 'corpo' else pesi, fuori=lambda p: p - c + n * 0.001,
                     orli=None)

    def lama(self, capo, parte, base, punta, largo, normale, spessore=0.006, colore=(1, 1, 1), pesi='corpo', n=5, forma=None):
        """Lamina affusolata con costola (lame da lancio, corna, alette, penne). forma(t) → larghezza relativa."""
        base, punta = Vector(base), Vector(punta)
        d = punta - base
        nn = Vector(normale).normalized()
        lato = d.cross(nn).normalized()
        forma = forma or (lambda t: (1 - t) ** 0.8)
        righe = []
        for k in range(n):
            t = k / (n - 1)
            c = base + d * t
            w = largo * forma(t) / 2 + 0.0015
            righe.append([c - lato * w, c + nn * spessore, c + lato * w])
        P = self._rigido(base) if pesi == 'corpo' else pesi
        self.griglia(capo, parte, righe, colore, pesi=P, fuori=lambda p: nn)
        righe2 = [[r[0], r[1] - nn * spessore * 2, r[2]] for r in righe]
        self.griglia(capo, parte, righe2, colore, pesi=P, fuori=lambda p: -nn)

    def _rigido(self, c):
        return self.pesi_in(Vector(c))

    # ------------------------------------------------------------------ pannelli
    def falde(self, capo, parte, centri, largo, z_top, lungo, apri=0.06, cols=7, file=1, dente=0.0, gioco=0.025,
              colore=(1, 1, 1), spessore=0.004, coscia=0.8, stinco=0.0, curva=0.0, orlo=None, fondo=None, vivo=None, segue=False, sopra=None):
        """Pannelli appesi in vita (scarselle, falde della veste). centri: angoli; largo: ampiezza in gradi.
        Raggio: inviluppo del bacino e delle gambe + gioco, che si apre di «apri» m in fondo.
        coscia/stinco: peso massimo sull'osso della gamba del lato del pannello; con stinco > 0 (vesti lunghe) la stoffa
        segue la gamba fino in fondo (`pesi_gambe`). orlo: (alto, parte, colore) di un bordo.
        vivo: quanto la stoffa è sciolta (0-1, vedi `sciolto`); di base 0,8 per le stoffe e 0 per cuoio e piastre.
        segue: scendendo si allarga coi fianchi (sennò parte già larga come il bacino: sulla donna è una botte attorno alla vita).
        sopra: (capo, parte) già costruiti su cui il pannello deve passare: sotto la vita ne misura l'ingombro."""
        if vivo is None:
            vivo = 0.8 if parte in ('regno', 'stoffa', 'stoffa2', 'fascia') else 0.0
        with self.sciolto(lambda co: (z_top - 0.05 * self.u - co.z) * vivo):
            return self._falde(capo, parte, centri, largo, z_top, lungo, apri, cols, file, dente, gioco, colore, spessore, coscia,
                               stinco, orlo, segue, sopra)

    def _falde(self, capo, parte, centri, largo, z_top, lungo, apri, cols, file, dente, gioco, colore, spessore, coscia, stinco, orlo, segue, sopra):
        u = self.u
        z_fondo = z_top - lungo
        out = []
        for cen in centri:
            angoli = [cen - largo / 2 + largo * i / (cols - 1) for i in range(cols)]
            nr = max(2, int(round(lungo / (0.06 * u))))
            if file > 1:
                livelli = []
                pezzi = 3 if segue else 1                # le file curve sui fianchi vogliono più anelli
                for j in range(file):
                    livelli += [((j + k / pezzi) / file - (1e-4 if k == pezzi else 0.0), dente * (k / pezzi) ** 1.5 + 0.004 * u * j) for k in range(pezzi + 1)]
            else:
                livelli = [(k / nr, 0.0) for k in range(nr + 1)]
            base = []
            for a in angoli:
                r = 0.0
                z_giu = self.z_cavallo + 0.08 * u        # più in basso l'asse è fra le gambe, fuori dal corpo
                for k in range(6):                      # inviluppo del bacino dalla vita all'anca
                    z = z_top - (z_top - z_giu) * k / 5
                    r = max(r, self.raggio(self.centro(z), self.dir(a), 0.05 * u, 0.36 * u))
                base.append(r)
            base = _liscia(base, 2)
            righe = []
            fin_qui = [0.0] * cols
            for t, extra in livelli:
                z = z_top - lungo * t
                riga = []
                if segue:
                    qui = [self.raggio(self.centro(max(z, self.z_cavallo + 0.08 * u)), self.dir(a), 0.05 * u, 0.36 * u) for a in angoli]
                    fin_qui = [max(p, q) for p, q in zip(fin_qui, _liscia(qui, 2))]
                for i, a in enumerate(angoli):
                    r = (fin_qui[i] if segue else base[i]) + gioco + apri * t ** 1.3 + extra
                    if z < self.z_cavallo + 0.05 * u:
                        o = self.centro(min(z, self.z_cavallo))
                        gamba = self.uscita(o, self.dir(a), 0.45 * u)
                        largo_v = 0.0
                        if stinco > 0:           # le vesti lunghe stanno più larghe, soprattutto sul ginocchio che si piega
                            largo_v = (0.022 + 0.024 * math.exp(-((z - self.z_ginocchio) / (0.11 * u)) ** 2)) * u
                        r = max(r, gamba + gioco * 1.2 + largo_v + extra)
                    c = self.centro(_lim(z, self.z_cavallo, 3.0))
                    if sopra and z < z_top - 0.06 * u:
                        o = Vector((c.x, c.y, z))
                        r = max(r, max(self.ingombro((sopra[0],), o, self.dir(a + da), parti=(sopra[1],)) for da in (-6, 0, 6)) + (0.017 + 0.028 * min(1.0, (z_top - z) / (0.4 * u))) * u)          # più in basso più largo: la gamba avanti apre di più ciò che c'è sotto
                    riga.append(Vector((c.x, c.y, z)) + self.dir(a) * r)
                righe.append(riga)
            # niente rientri scendendo
            for j in range(1, len(righe)):
                for i in range(cols):
                    p, q = righe[j - 1][i], righe[j][i]
                    c = Vector((0, self.centro(_lim(q.z, self.z_cavallo, 3.0)).y, 0))
                    rp = Vector((p.x, p.y - c.y, 0)).length
                    rq = Vector((q.x, q.y - c.y, 0)).length
                    if rq < rp - 0.02 * u * (abs(p.z - q.z) / (0.045 * u)) * 0.3:
                        dd = Vector((q.x, q.y - c.y, 0)).normalized()
                        righe[j][i] = Vector((c.x, c.y, q.z)) + dd * (rp - 0.002 * u)
            z0 = z_top

            def pesi(co, z0=z0):
                # scendendo il pannello passa dal bacino alla coscia (curva morbida); i pannelli davanti e dietro si
                # dividono fra le due cosce secondo il lato, così in corsa si aprono invece di seguire rigidi una gamba
                t = _lim((z0 - co.z) / max(1e-3, z0 - self.z_cavallo + 0.25 * u), 0, 1)
                w = coscia * t * t * (3 - 2 * t)
                k = _lim(0.5 + co.x / (0.22 * u), 0, 1)
                return {'hips': 1 - w, 'thigh_L': w * k, 'thigh_R': w * (1 - k)}
            if stinco > 0:
                pesi = self.pesi_gambe(z0, coscia, stinco)          # vesti lunghe: ogni pannello segue la sua gamba
            righe.reverse()
            self.griglia(capo, parte, righe, colore, spessore=spessore, pesi=pesi, orli='file0' if file > 1 else 'bordi',
                         fuori=lambda p: Vector((p.x, p.y - self.centro(_lim(p.z, self.z_cavallo, 3.0)).y, 0)),
                         **({'per_fila': 4} if segue and file > 1 else {}))
            if orlo:
                alto, p2, col2 = orlo
                fondo_r = righe[0]
                su = [q + Vector((0, 0, alto)) for q in fondo_r]
                fuori = [Vector((q.x, q.y - self.centro(_lim(q.z, self.z_cavallo, 3.0)).y, 0)).normalized() * 0.004 * u for q in fondo_r]
                self.griglia(capo, p2, [[q + f for q, f in zip(fondo_r, fuori)], [q + f for q, f in zip(su, fuori)]], col2,
                             spessore=spessore * 1.5, pesi=pesi,
                             fuori=lambda p: Vector((p.x, p.y - self.centro(_lim(p.z, self.z_cavallo, 3.0)).y, 0)))
            out.append(righe)
        return out

    def spallaccio(self, capo, parte, lato, file=3, lungo=0.5, stacco=0.03, dente=0.014, apertura=170, colore=(1, 1, 1),
                   orlo=None, inizio=-0.18, gonfia=0.0, spessore=0.006, cols=13):
        """Spallaccio a file di piastre sopra il braccio (in posa a T il braccio è orizzontale).
        Ritorna (p0, d, su, lato, raggio, pesi) per aggiungere calotte, ali, borchie."""
        u = self.u
        s = lato
        ua = self.B['upper_arm_' + s]
        p0 = ua.head_local.copy()
        d = (ua.tail_local - ua.head_local).normalized()
        av = d.cross(SU).normalized()
        su = av.cross(d).normalized()
        if su.z < 0:
            su = -su
        hit = self.bvh.ray_cast(p0 + d * ua.length * 0.3 + su * 2, -su)[0]
        rad = _lim((hit - (p0 + d * ua.length * 0.3)).dot(su) if hit else 0.07 * u, 0.045 * u, 0.12 * u)
        a0 = inizio * ua.length
        passo = (lungo * ua.length - a0) / file

        def pesi(co, s=s, p0=p0, d=d, ua=ua):
            t = _lim((co - p0).dot(d) / (ua.length * 0.55), 0, 1)
            return {'upper_arm_' + s: 0.5 + 0.4 * t, 'shoulder_' + s: 0.5 - 0.4 * t}
        righe = []
        for j in range(file):
            for a, extra in ((a0 + j * passo, 0.0), (a0 + (j + 1) * passo, dente)):
                r = rad + stacco + 0.007 * u * j + extra + gonfia * (j / max(1, file - 1))
                riga = []
                for i in range(cols):
                    phi = math.radians(-apertura / 2 + apertura * i / (cols - 1))
                    riga.append(p0 + d * a + (su * math.cos(phi) + av * math.sin(phi)) * r)
                righe.append(riga)
        fuori = lambda p, p0=p0, d=d: p - (p0 + d * (p - p0).dot(d))
        self.griglia(capo, parte, righe, colore, spessore=spessore, pesi=pesi, fuori=fuori, orli='file1')
        if orlo:
            alto, p2, col2 = orlo
            ult = righe[-1]
            self.griglia(capo, p2, [[q + fuori(q).normalized() * 0.003 * u for q in ult],
                                    [q + d * alto + fuori(q).normalized() * 0.008 * u for q in ult]], col2, spessore=spessore,
                         pesi=pesi, fuori=fuori)
        return p0, d, su, av, rad, pesi, righe

    # ------------------------------------------------------------------ occlusione dipinta
    # direzioni (x, y, z con z = normale) a coseno: tre anelli di tre raggi
    _RAGGI_AO = [(math.cos(math.radians(az + 40 * k)) * math.cos(math.radians(el)),
                  math.sin(math.radians(az + 40 * k)) * math.cos(math.radians(el)), math.sin(math.radians(el)))
                 for k, el in enumerate((72, 42, 16)) for az in (0, 120, 240)]

    def _occlusione(self):
        """Occlusione ambientale vicina (8 cm) per vertice: incavi, zone sotto le piastre sovrapposte e sotto gli orli.
        Ogni capo di grado si ombreggia con il corpo, le vesti di sotto della classe e se stesso; le vesti di sotto con il
        corpo e se stesse. Ritorna {(capo, parte): [fattore 0..1 per vertice]} (1 = all'aperto)."""
        self.bm.verts.index_update()
        corpoV = [v.co.copy() for v in self.bm.verts]
        corpoP = [[v.index for v in f.verts] for f in self.bm.faces]
        alberi = {}

        def albero(capo):
            cls, g = capo.rsplit('_', 1)
            chiavi = (capo,) if g == 'base' else (capo, cls + '_base')
            if chiavi not in alberi:
                V, P = list(corpoV), list(corpoP)
                for (c2, p2), b2 in self.parti.items():
                    if c2 in chiavi and p2 != 'gemma':
                        off = len(V)
                        V += [v.co.copy() for v in b2.verts]
                        P += [[off + v.index for v in f.verts] for f in b2.faces]
                alberi[chiavi] = BVHTree.FromPolygons(V, P)
            return alberi[chiavi]
        dist = 0.08 * self.u
        out = {}
        for (capo, parte), bm in self.parti.items():
            t = albero(capo)
            vals = []
            for v in bm.verts:
                n = v.normal
                if n.length < 0.5:
                    vals.append(1.0)
                    continue
                x = n.orthogonal().normalized()
                y = n.cross(x)
                o = v.co + n * 0.003
                colpi = 0
                for a, b, c in self._RAGGI_AO:
                    if t.ray_cast(o, x * a + y * b + n * c, dist)[0] is not None:
                        colpi += 1
                vals.append(colpi / len(self._RAGGI_AO))
            # una passata di media coi vicini: niente puntini
            liscio = []
            for v in bm.verts:
                vic = [vals[e.other_vert(v).index] for e in v.link_edges]
                m = (vals[v.index] * 2 + sum(vic)) / (2 + len(vic))
                liscio.append(1.0 - 0.8 * m ** 1.2)
            out[(capo, parte)] = liscio
        return out

    # ------------------------------------------------------------------ capelli sopra i mantelli
    SCHIENA_N, SCHIENA_PASSO = 16, 0.045          # quote misurate e distanza fra l'una e l'altra (in u), da un palmo sopra il collo in giù

    def misura_schiene(self):
        """Quanto sporge dietro ogni capo a quote fisse, in cinque punti attorno alla spina, e dove comincia la ciocca più
        interna di ogni capigliatura: {capo: [[y, …] per quota]} in metri (-1 = niente). Il client ne ricava di quanto spostare
        indietro i capelli lunghi, quota per quota, perché passino sopra a quello che si porta addosso (Aspetto.scarti)."""
        u = self.u
        cima = self.zcollo + 0.10 * u
        quote = [cima - k * self.SCHIENA_PASSO * u for k in range(self.SCHIENA_N)]
        xs = [x * u for x in (-0.09, -0.045, 0.0, 0.045, 0.09)]
        TELI = ('stoffa', 'stoffa2', 'regno', 'fascia', 'cuoio', 'piastre', 'lamelle')
        dietro = Vector((0, 1, 0))
        pelle = []
        for z in quote:
            r = []
            for x in xs:
                h = self.bvh.ray_cast(Vector((x, 3, z)), -dietro)[0]
                r.append(h.y if h is not None and h.y > self.ycollo else self.ycollo)
            pelle.append(r)
        out = {}
        for capo in sorted({c for c, _ in self.parti}):
            righe = []
            for k, z in enumerate(quote):
                r = []
                for i, x in enumerate(xs):
                    o = Vector((x, pelle[k][i] - 0.004, z))
                    if capo.startswith('capelli_'):
                        d = self.distanza(capo, 'ciocche', o, dietro, 0.4 * u)
                        r.append(-1 if d is None else round(o.y + d, 3))
                        continue
                    y = max((self.ingombro((capo,), o, dietro, parti=(t,)) for t in TELI), default=0.0)
                    # orli, grani, pietre: solo quelli posati sulla stoffa (l'aureola dietro le spalle non è un ostacolo)
                    for t in ('bordo', 'grani', 'gemma', 'cordone'):
                        while True:
                            d = self.distanza(capo, t, Vector((x, o.y + y + 0.002, z)), dietro, 0.06 * u)
                            if d is None:
                                break
                            y += d + 0.004
                    r.append(round(o.y + y, 3) if y > 0.0 else -1)
                righe.append(r)
            if any(v > 0 for r in righe for v in r):
                out[capo] = righe
        return {'cima': round(cima, 4), 'passo': round(self.SCHIENA_PASSO * u, 4), 'capi': out}

    # ------------------------------------------------------------------ uscita
    def oggetti(self):
        """Un oggetto per (capo, parte): capo_<capo>__<parte>, legato allo scheletro, con i pesi e il materiale."""
        fatti = []
        if hasattr(self, 'zcollo'):
            SCHIENE.clear()
            SCHIENE.update(self.misura_schiene())
        for (capo, parte), bm in self.parti.items():
            bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.0004)
            # lo spessore (solidify) su facce quasi piegate a metà può lanciare un vertice lontanissimo: lo si riporta fra i vicini
            lontani = {v for v in bm.verts if (v.co - self.vicino(v.co)[0]).length > 0.7 * self.u}
            for v in lontani:
                vic = [e.other_vert(v).co for e in v.link_edges if e.other_vert(v) not in lontani]
                if vic:
                    v.co = sum(vic, Vector()) / len(vic)
            bm.verts.ensure_lookup_table()
            bm.verts.index_update()
            bm.normal_update()
        occl = self._occlusione()
        for (capo, parte), bm in self.parti.items():
            nome = f'capo_{capo}__{parte}'
            spec = bm.verts.layers.int['spec']
            specs = [v[spec] for v in bm.verts]
            lay = bm.verts.layers.float['lib']
            liberi = [_lim(v[lay] / 1.5, 0.0, 1.0) for v in bm.verts]
            # capelli: quanto il punto si scosta all'indietro per passare sopra mantello e colletto (0 sulla testa, 1 sotto il
            # collo; niente per le ciocche davanti). Il client moltiplica per quanto sporge quello che si porta addosso
            passa = [0.0] * len(liberi)
            if capo.startswith('capelli_') and hasattr(self, 'zcollo'):
                zc, cy = self.zcollo, self.ycollo
                if parte == 'ciocche' or capo == 'capelli_treccia':
                    # la quota di riposo sta nella seconda UV: metri sotto la cima della tabella di `misura_schiene`
                    orl = bm.loops.layers.uv['Orlo']
                    for f in bm.faces:
                        for l in f.loops:
                            l[orl].uv = (max(0.0, SCHIENE['cima'] - l.vert.co.z), 1.0)
                for i, v in enumerate(bm.verts):
                    t = _lim((zc + 0.055 * self.u - v.co.z) / (0.085 * self.u), 0.0, 1.0)
                    d = _lim((v.co.y - cy) / (0.05 * self.u), 0.0, 1.0)
                    passa[i] = t * t * (3 - 2 * t) * d
            me = bpy.data.meshes.new(nome)
            bm.to_mesh(me)
            ao = occl[(capo, parte)]
            ca = me.color_attributes.new('Occl', 'FLOAT_COLOR', 'POINT')
            for i, a in enumerate(ao):
                ca.data[i].color = (a, liberi[i], passa[i], 1.0)      # rosso: occlusione · verde: stoffa sciolta (1 = 1,5 m) · blu: capelli sopra il mantello
            ob = bpy.data.objects.new(nome, me)
            bpy.context.scene.collection.objects.link(ob)
            gruppi = {}
            for i, v in enumerate(me.vertices):
                s = specs[i]
                if s == 0:
                    w = self.pesi_in(v.co)
                else:
                    S = self.specifiche[s - 1]
                    w = S(v.co) if callable(S) else S
                for b, x in w.items():
                    if x <= 0.001:
                        continue
                    g = gruppi.get(b)
                    if g is None:
                        g = gruppi[b] = ob.vertex_groups.new(name=b)
                    g.add([i], x, 'REPLACE')
            ob.parent = self.arm
            ob.modifiers.new('Armature', 'ARMATURE').object = self.arm
            mat = bpy.data.materials.new(nome)
            mat.use_nodes = True
            bsdf = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
            col = self.colori[(capo, parte)]
            bsdf.inputs['Base Color'].default_value = (*col, 1)
            # l'occlusione dipinta passa come colore dei vertici (COLOR_0): il materiale deve usarla perché l'esportatore la scriva
            nodo = mat.node_tree.nodes.new('ShaderNodeVertexColor')
            nodo.layer_name = 'Occl'
            mix = mat.node_tree.nodes.new('ShaderNodeMix')
            mix.data_type = 'RGBA'
            mix.blend_type = 'MULTIPLY'
            mix.inputs['Factor'].default_value = 1.0
            ingresso = {i.identifier: i for i in mix.inputs}
            ingresso['A_Color'].default_value = (*col, 1)
            mat.node_tree.links.new(nodo.outputs['Color'], ingresso['B_Color'])
            mat.node_tree.links.new(next(o for o in mix.outputs if o.identifier == 'Result_Color'), bsdf.inputs['Base Color'])
            # lamelle: lacca su ferro (poco metallica, altrimenti il cielo le tinge di azzurro)
            bsdf.inputs['Metallic'].default_value = {'bordo': 0.75, 'acciaio': 0.8, 'piastre': 0.5, 'lamelle': 0.22}.get(parte, 0.0)
            bsdf.inputs['Roughness'].default_value = {'bordo': 0.3, 'acciaio': 0.24, 'piastre': 0.4, 'lamelle': 0.42, 'grani': 0.45, 'gemma': 0.15, 'cuoio': 0.7}.get(parte, 0.9)
            if parte == 'gemma':
                bsdf.inputs['Emission Color'].default_value = (*col, 1)
                bsdf.inputs['Emission Strength'].default_value = 2.0
            me.materials.append(mat)
            for p in me.polygons:
                p.use_smooth = True
            if parte in ('piastre', 'lamelle', 'bordo', 'acciaio', 'gemma'):
                try:
                    me.set_sharp_from_angle(angle=math.radians(50))      # spigoli vivi solo sui pezzi duri
                except Exception:
                    pass
            bm.free()
            fatti.append(capo)
        self.bm.free()
        return sorted(set(fatti))


# ====================================================================== disegno delle classi
def _croce_v(a, fondo, centro=-90, largo=70):
    """Profilo dello scollo a V: 1 al centro davanti, 0 oltre «largo» gradi."""
    d = abs(((a - centro) + 180) % 360 - 180)
    t = max(0.0, 1 - d / largo)
    return fondo * t * t * (3 - 2 * t) ** 0.6


def _giromanica(a, fondo, esp=6):
    """Abbassamento dell'orlo superiore ai lati (giromanica), morbido."""
    return fondo * abs(math.cos(math.radians(a))) ** esp


# ---------------------------------------------------------------------- pezzi comuni
def _ang(S, co):
    c = S.centro(_lim(co.z, S.z_cavallo, S.z_collo))
    return math.degrees(math.atan2(co.y - c.y, co.x - c.x))


def veste_busto(S, C, parte, colore, z_orlo, scollo=0.18, scollo_c=-100, scollo_l=60, alto=0.0, spalla=0.80, stacco=0.018,
                maniche=None, bordo=None, collo=None, spessore=0.0, liscia=6):
    """Veste dal collo a z_orlo, senza maniche (giromanica a |x| < spalla × spalla del corpo) o con maniche fino a
    «maniche» (frazione dell'avambraccio, 0 = gomito). scollo: profondità della V (in u), collo: (largo, parte, colore) della fascia
    sullo scollo (colletto incrociato). Ritorna gli orli."""
    u = S.u
    xs = S.B['upper_arm_L'].head_local.x
    zc, za = S.z_collo, S.z_ascella

    def campo(co):
        a = _ang(S, co)
        f = min(co.z - z_orlo, (zc + alto * u - _croce_v(a, scollo * u, scollo_c, scollo_l)) - co.z)
        if maniche is None:
            f = min(f, max(spalla * xs - abs(co.x), (za - 0.03 * u) - co.z))
        else:
            fa = S.B['forearm_L']
            lim = fa.head_local.x + (fa.tail_local.x - fa.head_local.x) * maniche
            f = min(f, lim - abs(co.x))
        return f
    orli = S.guscio(C, parte, campo, stacco if callable(stacco) else stacco * u, colore, spessore=spessore, seme=(0, -0.3, (z_orlo + zc) / 2),
                    bordo=bordo, liscia=liscia)
    if collo and orli:
        largo, p2, c2 = collo
        sc = max(orli, key=lambda o: sum(p.z for p in o) / len(o))
        # solo lo scollo (davanti e dietro il collo), non i giromanica: tratti con |x| piccolo
        dentro = [abs(p.x) < 0.6 * xs and p.z > za for p in sc]
        k0 = dentro.index(False) if False in dentro else 0
        giro = sc[k0:] + sc[:k0]
        dd = dentro[k0:] + dentro[:k0]
        tratti, cur = [], []
        for p, d in zip(giro, dd):
            if d:
                cur.append(p)
            elif cur:
                tratti.append(cur)
                cur = []
        if cur:
            tratti.append(cur)
        for t in tratti:
            if len(t) >= 4:
                fascia_scollo(S, C, parte, t, largo * u, p2, c2, chiuso=all(dentro))
    return orli


def fascia_scollo(S, C, parte, orlo, largo, p2, c2, chiuso):
    """Colletto: una fascia posata sulla stoffa VERA lungo l'orlo dello scollo, da tre millimetri oltre l'orlo fino a «largo»
    dentro. (Una striscia tesa fra i punti dell'orlo restava sospesa sul busto della donna, bucava la corazza che ci sta sopra e,
    se lo scollo era tutto un giro, non si chiudeva.)"""
    u = S.u
    bm = S.parti[(C, parte)]
    bm.faces.ensure_lookup_table()
    stoffa = BVHTree.FromBMesh(bm)
    L = sum((b - a).length for a, b in zip(orlo, orlo[1:]))
    n = max(12, int(L / (0.013 * u)))
    P = S._ricampiona(orlo, n, chiuso)
    lati = range(n) if chiuso else range(1, n - 1)
    for _ in range(4):
        P = [(P[i - 1] + P[i] * 2 + P[(i + 1) % n]) / 4 if i in lati else P[i] for i in range(n)]
    D = []
    for i in range(n):
        t = P[(i + 1) % n] - P[i - 1] if i in lati else P[min(i + 1, n - 1)] - P[max(i - 1, 0)]
        D.append(t.cross(S.fuori(P[i])).normalized())
    for _ in range(3):
        D = [(D[i - 1] + D[i] * 2 + D[(i + 1) % n]).normalized() if i in lati else D[i] for i in range(n)]
    # da che parte sta la stoffa
    def lontano(v):
        return sum(stoffa.find_nearest(P[i] + D[i] * v)[3] for i in range(n))
    if lontano(-0.6 * largo) < lontano(0.6 * largo):
        D = [-d for d in D]

    def posa(q, oltre=False):
        loc, nor, _, _ = stoffa.find_nearest(q)
        if nor.dot(S.fuori(loc)) < 0:
            nor = -nor
        return (q if oltre else loc) + nor * 0.0065 * u
    righe = []
    for i in range(n):
        riga = [P[i] - D[i] * 0.004 * u, P[i] + D[i] * 0.3 * largo, P[i] + D[i] * 0.65 * largo, P[i] + D[i] * largo]
        righe.append([posa(q, k == 0) for k, q in enumerate(riga)])
    for _ in range(2):                                   # tesa, ma mai sotto la stoffa
        righe = [[(righe[i - 1][k] + righe[i][k] * 2 + righe[(i + 1) % n][k]) / 4 for k in range(4)] if i in lati else righe[i] for i in range(n)]
    for riga in righe:
        for k, q in enumerate(riga):
            loc, nor, _, _ = stoffa.find_nearest(q)
            if nor.dot(S.fuori(loc)) < 0:
                nor = -nor
            d = (q - loc).dot(nor)
            if d < 0.0055 * u:
                riga[k] = q + nor * (0.0055 * u - d)
    S.griglia(C, p2, righe + ([righe[0]] if chiuso else []), c2, spessore=0.004 * u, orli='nastro')


def pantaloni(S, C, parte, colore, z_fondo, largo=0.02, stacco=0.013, liscia=5, z_su=None, infilati=None, pieghe=0.0):
    """Pantaloni dalla vita a z_fondo; largo: quanto si gonfiano attorno a coscia e ginocchio (in u). infilati: quota (u sopra la
    caviglia) sotto la quale restano aderenti, perché ci vanno sopra gli stivali. pieghe: quanto è mossa la stoffa larga (in u):
    poche onde storte che cambiano scendendo (a passo uguale sembrano canne d'organo)."""
    u = S.u
    zt = z_su if z_su is not None else S.z_vita + 0.02 * u
    zk, zh = S.z_ginocchio, S.z_cavallo
    xg = S.B['thigh_L'].head_local.x

    def st(co):
        t = _lim((co.z - z_fondo) / max(1e-3, zh - z_fondo), 0, 1)
        dentro = _lim(abs(co.x) / xg, 0.15, 1.0) ** 1.5           # fra le gambe la stoffa non si gonfia
        if infilati:
            k = _lim((co.z - S.z_caviglia - (infilati - 0.03) * u) / (0.14 * u), 0, 1)
            dentro *= k * k * (3 - 2 * k)
        if co.z >= zh + 0.05 * u:
            return stacco * u
        gonfio = dentro * math.sin(math.pi * t) ** 0.7
        mossa = 0.0
        if pieghe:
            s = 'L' if co.x > 0 else 'R'
            a, b = S.ossa(('thigh_' if co.z > zk else 'shin_') + s)
            c = a.lerp(b, _lim((a.z - co.z) / max(1e-4, a.z - b.z), 0, 1))
            g = math.atan2(co.y - c.y, (co.x - c.x) * (1 if co.x > 0 else -1)) + (0.6 if co.x > 0 else 0.0)
            mossa = pieghe * gonfio * (0.50 * math.sin(3 * g + 2.6 * math.sin(4.1 * t + 0.5) + 1.3) + 0.32 * math.sin(5 * g - 6.5 * t + 0.7)
                                       + 0.18 * math.sin(8 * g + 9.0 * t))
        return (stacco + largo * gonfio + mossa) * u
    return S.guscio(C, parte, lambda co: min(zt - co.z, co.z - z_fondo), st, colore, seme=(0, 0, S.z_cavallo + 0.05 * u), liscia=liscia)


def fasce_gamba(S, C, parte, colore, t0, t1, giri=7, stacco=0.016):
    """Fasce avvolte attorno allo stinco (t: frazione dello stinco)."""
    u = S.u
    for s in 'LR':
        a, b = S.ossa('shin_' + s)
        S.arto(C, parte, [a, b], t0, t1, na=18, colore=colore, stacco=stacco * u,
               livelli=[(t0 + (t1 - t0) * k / (2 * giri), 0.005 * u * (k % 2)) for k in range(2 * giri + 1)])


def fasce_braccio(S, C, parte, colore, t0, t1, giri=5, stacco=0.012, dente=0.005):
    u = S.u
    for s in 'LR':
        a, b = S.ossa('forearm_' + s)
        S.arto(C, parte, [a, b], t0, t1, na=16, colore=colore, stacco=stacco * u,
               livelli=[(t0 + (t1 - t0) * k / (2 * giri), dente * u * (k % 2)) for k in range(2 * giri + 1)])


def bracciale(S, C, parte, colore, t0, t1, stacco=0.02, spessore=0.006, file=1, dente=0.006, bordo=None):
    """Bracciale rigido sull'avambraccio (file > 1: a piastre sovrapposte). bordo: (parte, colore) degli anelli alle estremità."""
    u = S.u
    for s in 'LR':
        a, b = S.ossa('forearm_' + s)
        if file > 1:
            liv = []
            for j in range(file):
                liv += [(t0 + (t1 - t0) * j / file, 0.0), (t0 + (t1 - t0) * (j + 1) / file - 1e-3, dente * u)]
        else:
            liv = [(t0 + (t1 - t0) * k / 6, 0.0) for k in range(7)]
        S.arto(C, parte, [a, b], t0, t1, na=16, colore=colore, stacco=stacco * u, spessore=spessore * u, livelli=liv,
               pesi={'forearm_' + s: 1.0}, orli='file1' if file > 1 else 'bordi')
        if bordo:
            for t in (t0, t1):
                S.arto(C, bordo[0], [a, b], t - 0.025, t + 0.025, nv=2, na=18, colore=bordo[1], stacco=(stacco + 0.006) * u,
                       spessore=spessore * u, pesi={'forearm_' + s: 1.0})


def schiniere(S, C, parte, colore, t0, t1, stacco=0.022, spessore=0.006, file=1, dente=0.007, ginocchiera=None, bordo=None, stringe=0.0):
    """Schiniere sullo stinco; ginocchiera: raggio della cupola sul ginocchio (in u); stringe: quanto si accosta scendendo (in u)."""
    u = S.u
    for s in 'LR':
        a, b = S.ossa('shin_' + s)
        if file > 1:
            liv = []
            for j in range(file):
                liv += [(t0 + (t1 - t0) * j / file, 0.0), (t0 + (t1 - t0) * (j + 1) / file - 1e-3, dente * u)]
        else:
            n = 6 if t1 < 0.8 else 9
            liv = [(t0 + (t1 - t0) * k / n, 0.0) for k in range(n + 1)]
        liv = [(t, x - stringe * u * (t - t0) / (t1 - t0)) for t, x in liv]
        S.arto(C, parte, [a, b], t0, t1, na=16, colore=colore, stacco=stacco * u, spessore=spessore * u, livelli=liv,
               pesi={'shin_' + s: 1.0}, orli='file1' if file > 1 else 'bordi')
        if bordo:
            S.arto(C, bordo[0], [a, b], t0 - 0.02, t0 + 0.02, nv=2, na=18, colore=bordo[1], stacco=(stacco + 0.006) * u,
                   spessore=spessore * u, pesi={'shin_' + s: 1.0})
        if ginocchiera:
            scudetto_ginocchio(S, C, s, parte, colore, alto=ginocchiera * 3.0, stacco=stacco + 0.012, bordo=bordo)



def scudetto_ginocchio(S, C, s, parte, colore, alto=0.2, largo=64, stacco=0.034, bordo=None):
    """Ginocchiera: uno scudo a punta che abbraccia il ginocchio, con una costa rialzata in mezzo e l'orlo di metallo.
    Un pezzo rigido, a metà fra coscia e stinco. alto in u, largo = mezza apertura in gradi."""
    u = S.u
    an, gi = S.ossa('thigh_' + s)
    ca = S.ossa('shin_' + s)[1]
    pesi = {'shin_' + s: 0.5, 'thigh_' + s: 0.5}

    def asse(z):
        if z >= gi.z:
            return gi.lerp(an, _lim((z - gi.z) / max(1e-4, an.z - gi.z), 0, 1))
        return gi.lerp(ca, _lim((gi.z - z) / max(1e-4, gi.z - ca.z), 0, 1))
    #        quota (0 in cima, 1 in punta) · apertura · costa
    sagoma = ((0.0, 0.42, 0.2), (0.1, 0.78, 0.5), (0.26, 1.0, 0.9), (0.44, 1.0, 1.0), (0.62, 0.8, 0.8), (0.8, 0.48, 0.55), (0.92, 0.22, 0.35), (1.0, 0.05, 0.2))
    nc = 9
    R = []
    for t, ap, _ in sagoma:
        z = gi.z + alto * u * (0.40 - t)
        c = asse(z)
        R.append([S.raggio(c, S.dir(-90 + largo * ap * (-1 + 2 * i / (nc - 1))), 0.02 * u, 0.13 * u) for i in range(nc)])
    r_max = max(max(r) for r in R)
    righe = []
    for (t, ap, co), riga_r in zip(sagoma, R):
        z = gi.z + alto * u * (0.40 - t)
        c = asse(z)
        riga = []
        for i in range(nc):
            k = -1 + 2 * i / (nc - 1)
            r = 0.45 * riga_r[i] + 0.55 * r_max                  # non segue le fossette del ginocchio
            riga.append(c + S.dir(-90 + largo * ap * k) * (r + (stacco + 0.02 * co * max(0.0, 1 - abs(k) * 1.6)) * u))
        righe.append(riga)
    righe.reverse()
    S.griglia(C, parte, righe, colore, spessore=0.006 * u, pesi=pesi)
    if bordo:
        giro = [r[0] for r in righe] + righe[-1][1:-1] + [r[-1] for r in reversed(righe)]
        S.tubo(C, bordo[0], [q + S.fuori(q) * 0.002 * u for q in giro], 0.0055 * u, bordo[1], lati=5, pesi=pesi, chiuso=True)


def cintura(S, C, parte, colore, z, alto=0.06, stacco=0.03, spessore=0.006, fibbia=None, gemma=None):
    """Cinturone in vita; fibbia: (parte, colore, raggio u) davanti; gemma: colore della pietra sulla fibbia."""
    u = S.u
    S.busto(C, parte, z - alto * u / 2, z + alto * u / 2, 0, 360, na=40, nv=2, stacco=stacco * u, colore=colore,
            spessore=spessore * u, drappo=0.0)
    if fibbia:
        p2, c2, r = fibbia
        c = S.centro(z)
        dist = S.raggio(c, Vector((0, -1, 0)), 0.03 * u, 0.4 * u) + (stacco + 0.012) * u
        cen = c + Vector((0, -dist, 0))
        _disco(S, C, p2, cen, r * u, (0, -1, 0), c2, spessore=0.012 * u, pesi={'hips': 0.6, 'spine': 0.4})
        if gemma:
            S.gemma(C, 'gemma', cen + Vector((0, -0.012 * u, 0)), r * 0.45 * u, (0, -1, 0), gemma, pesi={'hips': 0.6, 'spine': 0.4})


def _disco(S, C, parte, c, r, n, colore, spessore=0.01, pesi='corpo', lati=16, cupola=0.25, anelli=(1.0, 0.82, 0.55, 0.0)):
    """Disco bombato con bordo rialzato (fibbie, specchi da petto, medaglioni)."""
    c = Vector(c)
    n = Vector(n).normalized()
    x = (SU - n * SU.dot(n)) if abs(n.dot(SU)) < 0.9 else Vector((1, 0, 0))
    x.normalize()
    y = n.cross(x)
    prof = [(1.0, 0.0), (1.0, spessore), (0.86, spessore * 1.2), (0.78, spessore * 0.8), (0.5, spessore * (1 + cupola * 2)), (0.02, spessore * (1 + cupola * 3))]
    righe = [[c + (x * math.cos(2 * math.pi * i / lati) + y * math.sin(2 * math.pi * i / lati)) * r * rr + n * h for i in range(lati)] for rr, h in prof]
    P = S._rigido(c) if pesi == 'corpo' else pesi
    S.griglia(C, parte, righe, colore, chiusa=True, pesi=P, fuori=lambda p: n)


def spallacci(S, C, parte, colore, file, lungo, stacco=0.03, dente=0.014, apertura=170, orlo=None, calotta=None,
              ala=None, borchie=None, gemma=None, spessore=0.006, gonfia=0.0, lati='LR', inizio=-0.18):
    """Coppia di spallacci; calotta: (scala, parte, colore) cupola sopra la spalla; ala: (scala, parte, colore) piastra
    che sale verso l'esterno; borchie: (parte, colore) una per fila; gemma: colore della pietra sulla calotta."""
    u = S.u
    info = {}
    for s in lati:
        p0, d, su, av, rad, pesi, righe = S.spallaccio(C, parte, s, file=file, lungo=lungo, stacco=stacco * u, dente=dente * u,
                                                       apertura=apertura, colore=colore, orlo=orlo, gonfia=gonfia * u,
                                                       spessore=spessore * u, inizio=inizio)
        if calotta:
            k, p2, c2 = calotta
            cen = p0 + d * 0.03 * u + su * (rad + stacco * u * 0.6)
            M = Matrix((d, av, su)).transposed().to_4x4()
            S.mesh_primitiva(C, p2, lambda bm: bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=7, radius=1.0, calc_uvs=True), c2,
                             {'shoulder_' + s: 0.55, 'upper_arm_' + s: 0.45},
                             Matrix.Translation(cen) @ M @ Matrix.Diagonal((0.13 * u * k, 0.12 * u * k, 0.075 * u * k, 1)))
            if gemma:
                S.gemma(C, 'gemma', cen + su * 0.075 * u * k, 0.03 * u * k, su, gemma, pesi={'shoulder_' + s: 0.55, 'upper_arm_' + s: 0.45})
        if ala:
            k, p2, c2 = ala
            base = p0 + su * (rad + 0.05 * u) + d * 0.02 * u
            for j, (al, an) in enumerate(((1.0, 0.0), (0.75, 0.6))):
                S.lama(C, p2, base - av * (0.03 - 0.06 * j) * u, base + (d * 0.22 * k + su * 0.26 * k * al - av * (0.06 - 0.12 * j) * k) * u,
                       0.12 * k * u * al, av if j == 0 else (av + d * 0.4), spessore=0.008 * u, colore=c2,
                       pesi={'shoulder_' + s: 0.6, 'upper_arm_' + s: 0.4}, forma=lambda t: (1 - t) ** 0.7 * (0.6 + 0.4 * math.sin(math.pi * min(1, t * 1.5))))
        if borchie:
            p2, c2 = borchie
            for j in range(file):
                riga = righe[2 * j]
                for i in (len(riga) // 2 - 3, len(riga) // 2, len(riga) // 2 + 3):
                    q = riga[i]
                    nn = (q - (p0 + d * (q - p0).dot(d))).normalized()
                    S.borchia(C, p2, q + nn * 0.004 * u + d * 0.03 * u, 0.012 * u, nn, colore=c2, pesi=pesi(q))
        info[s] = (p0, d, su, av, rad, pesi, righe)
    return info


def corazza(S, C, parte, colore, z_fondo, z_cima=None, file=6, dente=0.016, stacco=0.035, scollo=0.10, giro=0.16, spessore=0.006,
            pesi='corpo', rmax=0.36, drappo=0.55, dente_fondo=None):
    """Corazza del busto a file di lamelle (dente > 0) o liscia (file = 1), aperta sotto le ascelle.
    drappo: quanto può rientrare scendendo (alto = segue la vita, basso = cade dritta dal petto). stacco: in u, o funzione della
    quota. dente_fondo: il gradino dell'ultima fila, se diverso (accostata alla vita, sotto la cintura)."""
    u = S.u
    zt = z_cima if z_cima is not None else S.z_collo - 0.05 * u
    zb = z_fondo
    za = S.z_ascella

    def cima(a):
        return min(zt - _croce_v(a, scollo * u, -90, 70), zt - _giromanica(a, zt - za + giro * u * 0.5, 4))
    seg = 1
    if file > 1:
        # poche file = piastre alte: si piegano sul corpo (più anelli per fila), sennò tagliano la curva della schiena
        # e la veste di sotto spunta fuori
        seg = (5 if S.donna else 4) if file <= 2 else (4 if S.donna else 3) if file == 3 else 1
        liv = []
        for j in range(file):
            for k in range(seg + 1):
                dj = dente if dente_fondo is None or j < file - 1 else dente_fondo
                liv.append((1 - (j + k / seg) / file + (1e-3 if k == seg else 0.0), dj * u * (k / seg) ** 1.5))
    else:
        liv = None
    return S.busto(C, parte, zb, cima, 0, 360, na=40, livelli=liv, nv=9, stacco=(lambda z, a: stacco(z) * u) if callable(stacco) else stacco * u,
                   colore=colore, spessore=spessore * u, pesi=pesi, rmax=rmax, drappo=drappo, orli='file0' if file > 1 else 'bordi', per_fila=seg + 1), cima


# ---------------------------------------------------------------------- dettagli piccoli (pochi triangoli l'uno)
def _assi(n, su=None):
    """Terna (x, y, n) con n normale; x verso «su» se dato (proiettato sul piano)."""
    n = Vector(n).normalized()
    r = Vector(su) if su is not None else SU
    x = r - n * r.dot(n)
    if x.length < 1e-4:
        x = Vector((1, 0, 0)) - n * n.x
    x.normalize()
    return n.cross(x).normalized(), x, n          # (lato, su, fuori)


def fila_borchie(S, C, parte, colore, punti, r, pesi='corpo', fuori=None, alto=0.5):
    """Teste di chiodo in fila: una borchia per punto, appoggiata sulla pelle o sul pezzo (fuori: normale per punto)."""
    for i, p in enumerate(punti):
        n = fuori[i] if fuori is not None else S.fuori(p)
        S.borchia(C, parte, Vector(p) + Vector(n) * 0.001 * S.u, r, n, alto=alto, colore=colore,
                  pesi=S._rigido(p) if pesi == 'corpo' else pesi)


def cordone(S, C, punti, r, pesi='corpo', n=None, chiuso=False):
    """Cordone di seta ritorto (lo shader disegna la torsione): parte «cordone», tinto col colore del regno."""
    S.tubo(C, 'cordone', punti, r, (0.55, 0.08, 0.06), lati=5, pesi=pesi, n=n, chiuso=chiuso)


def nodo(S, C, c, r, normale, pesi, su=None, nappa_lunga=0.0):
    """Nodo ornamentale di cordone: quattro asole a croce e un bottone al centro; nappa_lunga > 0 ne appende una."""
    lato, alto, n = _assi(normale, su)
    c = Vector(c)
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        d = lato * math.cos(a) + alto * math.sin(a)
        cc = c + d * r * 0.55
        e = n.cross(d).normalized()
        giro = [cc + d * math.cos(2 * math.pi * i / 6) * r * 0.45 + e * math.sin(2 * math.pi * i / 6) * r * 0.24 for i in range(6)]
        S.tubo(C, 'cordone', giro, r * 0.13, (0.55, 0.08, 0.06), lati=4, pesi=pesi, chiuso=True)
    S.sfera(C, 'cordone', c + n * r * 0.1, r * 0.28, (0.55, 0.08, 0.06), pesi=pesi, seg=(6, 4))
    if nappa_lunga > 0:
        nappa(S, C, 'cordone', (0.55, 0.08, 0.06), c - alto * r * 0.9, nappa_lunga, r=r * 0.38, pesi=pesi)


def fibbia(S, C, parte, colore, c, largo, alto, normale, su, pesi):
    """Fibbia rettangolare (cornice tonda + ardiglione) sopra una cinghia."""
    lato, sv, n = _assi(normale, su)
    c = Vector(c) + n * 0.004 * S.u
    w, h = largo / 2, alto / 2
    angoli = [c + lato * x + sv * y for x, y in ((-w, -h), (w, -h), (w, h), (-w, h))]
    S.tubo(C, parte, angoli, 0.0045 * S.u, colore, lati=4, pesi=pesi, chiuso=True, n=16)
    S.tubo(C, parte, [c - lato * w * 0.9, c + lato * w * 0.3 + n * 0.003 * S.u], 0.0025 * S.u, colore, lati=4, pesi=pesi)


def placca(S, C, parte, colore, c, largo, alto, normale, su, pesi, spessore=0.008, smusso=0.25):
    """Placca rettangolare smussata (giada intagliata, targhe, emblemi): bordo, gradino e piano rialzato."""
    lato, sv, n = _assi(normale, su)
    c = Vector(c)
    w, h = largo / 2, alto / 2
    sp = spessore * S.u

    def anello(k, z):
        # rettangolo a 8 punti (angoli tagliati) scalato di k, alzato di z
        pts = []
        for x, y in ((-1, -0.6), (-0.6, -1), (0.6, -1), (1, -0.6), (1, 0.6), (0.6, 1), (-0.6, 1), (-1, 0.6)):
            pts.append(c + lato * (x * w * k) + sv * (y * h * k) + n * z)
        return pts
    righe = [anello(1.0, 0.0), anello(1.0, sp * 0.7), anello(1 - smusso * 0.5, sp), anello(1 - smusso, sp * 1.25),
             anello(0.02, sp * 1.3)]
    S.griglia(C, parte, righe, colore, chiusa=True, pesi=pesi, fuori=lambda p: n, orli=None)


def fodero(S, C, base, punta, largo, normale, pesi, cuoio=CUOIO, metallo=ORO, manico=CUOIO_CHIARO):
    """Lama nel fodero: guaina di cuoio piatta, puntale e ghiera di metallo, manico fasciato e pomo."""
    u = S.u
    base, punta = Vector(base), Vector(punta)
    d = (punta - base).normalized()
    S.lama(C, 'cuoio', base, punta, largo, normale, spessore=0.007 * u, colore=cuoio, pesi=pesi,
           forma=lambda t: 1.0 if t < 0.8 else 1.0 - (t - 0.8) * 3.5, n=5)
    S.lama(C, 'bordo', punta - d * 0.05 * u, punta + d * 0.004 * u, largo * 0.95, normale, spessore=0.009 * u, colore=metallo,
           pesi=pesi, forma=lambda t: 1.0 - t * 0.7, n=3)
    S.tubo(C, 'bordo', [base - d * 0.002 * u, base + d * 0.018 * u], largo * 0.62, metallo, lati=6, pesi=pesi)
    S.tubo(C, 'cuoio', [base - d * 0.002 * u, base - d * 0.10 * u], 0.011 * u, manico, lati=6, pesi=pesi)
    S.sfera(C, 'bordo', base - d * 0.11 * u, 0.015 * u, metallo, pesi=pesi, seg=(6, 4))


def borsa(S, C, parte, colore, c, normale, pesi, largo=0.08, alto=0.07, fondo=0.035, bottone=None):
    """Tasca di cuoio squadrata con la patta e un bottone."""
    u = S.u
    lato, sv, n = _assi(normale)
    c = Vector(c)
    M = Matrix((lato * largo * u * 0.5, sv * alto * u * 0.5, n * fondo * u * 0.5)).transposed().to_4x4()
    M.translation = c
    S.mesh_primitiva(C, parte, lambda bm: bmesh.ops.create_cube(bm, size=2.0), colore, pesi, M)
    top = c + sv * alto * u * 0.5 + n * fondo * u * 0.5
    righe = [[top + lato * x * largo * u * 0.52 + n * 0.002 * u for x in (-1, 0, 1)],
             [top - sv * alto * u * 0.55 + lato * x * largo * u * 0.52 + n * 0.006 * u for x in (-1, 0, 1)]]
    S.griglia(C, parte, righe, colore, pesi=pesi, fuori=lambda p: n)
    if bottone:
        S.borchia(C, bottone[0], top - sv * alto * u * 0.45 + n * 0.007 * u, 0.008 * u, n, colore=bottone[1], pesi=pesi)


def spirale(S, C, parte, colore, osso, t0, t1, giri=4.0, stacco=0.012, sovrapponi=1.25, punti_giro=9):
    """Fascia avvolta a spirale attorno a un arto (avambraccio, stinco): nastro continuo con un filo di sovrapposizione."""
    u = S.u
    a, b = S.ossa(osso)
    d = (b - a).normalized()
    r0 = AVANTI if abs(d.dot(AVANTI)) < 0.8 else SU
    x = (r0 - d * r0.dot(d)).normalized()
    y = d.cross(x)
    L = (b - a).length * (t1 - t0)
    N = max(8, int(giri * punti_giro))
    pts, nor = [], []
    for k in range(N + 1):
        t = t0 + (t1 - t0) * k / N
        ang = 2 * math.pi * giri * k / N
        dd = x * math.cos(ang) + y * math.sin(ang)
        c = a.lerp(b, t)
        r = S.raggio(c, dd, 0.02 * u, 0.16 * u)
        pts.append(c + dd * (r + stacco * u))
        nor.append(dd)
    S.striscia(C, parte, pts, L / giri * sovrapponi, proietta=False, spessore=0.0, colore=colore, normali=nor,
               pesi={osso: 1.0})


def sonaglio(S, C, attacco, r, pesi, colore=ORO):
    """Sonaglio appeso: anellino, campanella tonda con la fessura (la fessura è il solco dello shader dei grani)."""
    a = Vector(attacco)
    S.tubo(C, 'bordo', [a, a - Vector((0, 0, r * 0.9))], r * 0.15, colore, lati=4, pesi=pesi)
    S.sfera(C, 'grani', a - Vector((0, 0, r * 1.8)), r, colore, pesi=pesi, seg=(6, 4))


def emblema_nuvola(S, C, cen, r, normale, pesi, metallo=ORO, fondo=None):
    """Emblema della Lama: disco con una nuvola di tre riccioli (uno grande in alto) sopra due onde, in rilievo."""
    lato, sv, n = _assi(normale)
    cen = Vector(cen)
    if fondo:
        _disco(S, C, fondo[0], cen, r, n, fondo[1], spessore=0.008 * S.u, pesi=pesi, lati=16)
    z = n * 0.012 * S.u
    for cx, cy, k, verso in ((-0.36, 0.0, 0.22, 1), (0.36, 0.0, 0.22, -1), (0.0, 0.2, 0.32, 1)):
        c0 = cen + lato * cx * r + sv * cy * r + z
        giro = []
        for i in range(14):
            t = i / 13
            a = -math.pi / 2 + verso * 2 * math.pi * 1.1 * t
            rr = r * k * (1 - 0.7 * t)
            giro.append(c0 + (lato * math.cos(a) + sv * math.sin(a)) * rr)
        S.tubo(C, 'bordo', giro, 0.0055 * S.u, metallo, lati=4, pesi=pesi)
    for j, y in enumerate((-0.32, -0.5)):
        onda = [cen + lato * (-0.62 + 1.24 * i / 11) * r * (1 - 0.15 * j) + sv * (y * r + 0.06 * r * math.sin(i * 1.6 + j)) + z
                for i in range(12)]
        S.tubo(C, 'bordo', onda, 0.005 * S.u, metallo, lati=4, pesi=pesi)


# ---------------------------------------------------------------------- classi
def _sul_busto(S, z, a, extra):
    """Punto attorno al busto alla quota z e all'angolo a (gradi), «extra» m fuori dalla pelle; con la normale."""
    c = S.centro(z)
    d = S.dir(a)
    return c + d * (S.raggio(c, d, 0.03 * S.u, 0.4 * S.u) + extra), d


def sottoveste(S, C, parte, centri, largo, z_top, lungo, cols=5, gioco=0.035, coscia=0.8):
    """Falde di stoffa sotto le scarselle: spuntano dagli orli e dagli spacchi delle piastre."""
    S.falde(C, parte, centri, largo, z_top, lungo, apri=0.02 * S.u, cols=cols, gioco=gioco * S.u, colore=(1, 1, 1),
            spessore=0.0, coscia=coscia)


def cordoni_spalle(S, C, xs, z_fine, stacco, nappe=0.0, pesi_fine=None, da=None, sopra=()):
    """Cordoni ritorti dalle spalle al centro del petto (a V) con un nodo ornamentale dove si incontrano.
    da: i due punti da cui partono (l'orlo della gorgiera); allora pendono tesi, appoggiati ai capi in «sopra»."""
    u = S.u
    zc = S.z_collo
    fine = None
    if da:
        for p0, sx in zip(da, (-1, 1)):
            p1 = Vector((sx * 0.016 * u, 0, z_fine + 0.024 * u))
            pts = []
            for k in range(15):
                t = k / 14
                q = p0.lerp(p1, t)
                q.x += sx * 0.018 * u * math.sin(math.pi * t)          # un filo di pancia
                c = S.centro(q.z)
                o = Vector((q.x, c.y, q.z))
                q.y = c.y - max(S.ingombro(sopra, o, Vector((0, -1, 0))), S.raggio(o, Vector((0, -1, 0)), 0.02 * u, 0.4 * u)) - 0.009 * u
                pts.append(q)
            pts[0].y = min(pts[0].y, p0.y)
            for _ in range(8):                           # teso: scavalca gli incavi
                for k in range(1, 14):
                    pts[k].y = min(pts[k].y, (pts[k - 1].y + pts[k + 1].y) / 2)
            cordone(S, C, pts, 0.0065 * u, n=22)
            S.sfera(C, 'bordo', pts[0], 0.012 * u, BRONZO, pesi=S._rigido(pts[0]), seg=(10, 6))
            fine = pts[-1]
        c = Vector((0, fine.y - 0.006 * u, z_fine))
        nodo(S, C, c, 0.04 * u, (0, -1, 0.1), pesi_fine or {'chest': 1.0}, nappa_lunga=nappe)
        return c
    for sx in (-1, 1):
        guida = [Vector((sx * 0.62 * xs, 0.02, zc)), Vector((sx * 0.55 * xs, -0.3, zc - 0.07 * u)),
                 Vector((sx * 0.3 * xs, -0.3, (zc + z_fine) / 2)), Vector((sx * 0.06 * xs, -0.3, z_fine + 0.01 * u))]
        pts = [_sul_corpo(S, q, stacco) for q in guida]
        cordone(S, C, pts, 0.0065 * u, n=18)
        fine = pts[-1]
    c = Vector((0, fine.y - 0.006 * u, z_fine))
    nodo(S, C, c, 0.04 * u, (0, -1, 0.1), pesi_fine or {'chest': 1.0}, nappa_lunga=nappe)
    return c


def lama(S, g):
    """Guerriero della spada: dalla tunica senza maniche alla corazza a piastre con spallacci enormi e mantello.
    Linguaggio decorativo: onde e nuvole (motivo degli orli), teste di chiodo in file, cordoni ritorti sulle spalle,
    emblema della nuvola sul petto, stoffa che spunta sotto le piastre."""
    u = S.u
    C = f'lama_{g}'
    zv, zc, za = S.z_vita, S.z_collo, S.z_ascella
    xs = S.B['upper_arm_L'].head_local.x
    if g == 'base':
        # veste corta senza maniche con colletto incrociato; pantaloni dritti con fasce di cuoio al polpaccio
        veste_busto(S, C, 'stoffa', (1, 1, 1), zv - 0.13 * u, scollo=0.17, collo=(0.045, 'fascia', (1, 1, 1)),
                    bordo=(0.006 * u, 'fascia', (1, 1, 1)))
        pantaloni(S, C, 'stoffa2', (1, 1, 1), S.z_caviglia + 0.10 * u, largo=0.018, infilati=0.26)
        spirale(S, C, 'cuoio', CUOIO, 'shin_L', 0.55, 0.86, giri=4, stacco=0.016)
        spirale(S, C, 'cuoio', CUOIO, 'shin_R', 0.55, 0.86, giri=4, stacco=0.016)
        return
    if g == 0:
        cintura(S, C, 'cuoio', CUOIO, zv - 0.07 * u, alto=0.07, stacco=0.03, fibbia=('bordo', BRONZO, 0.035))
        spirale(S, C, 'fascia', (1, 1, 1), 'forearm_L', 0.45, 0.92, giri=4)
        spirale(S, C, 'fascia', (1, 1, 1), 'forearm_R', 0.45, 0.92, giri=4)
        # teste di chiodo sulla cintura e un cordone annodato sul fianco
        pp = [_sul_busto(S, zv - 0.07 * u, a, 0.036 * u) for a in (-140, -120, -60, -40)]
        fila_borchie(S, C, 'bordo', BRONZO, [p for p, _ in pp], 0.009 * u, fuori=[n for _, n in pp], pesi={'hips': 1.0})
        p, n = _sul_busto(S, zv - 0.07 * u, -20, 0.045 * u)
        nodo(S, C, p, 0.035 * u, n, {'hips': 1.0}, nappa_lunga=0.14 * u)
        return
    pal = {1: dict(cor=CUOIO_CHIARO, met=CUOIO_CHIARO, bor=BRONZO),
           2: dict(cor=(0.13, 0.025, 0.018), met=(0.16, 0.16, 0.17), bor=BRONZO),
           3: dict(cor=(0.11, 0.12, 0.14), met=(0.22, 0.23, 0.25), bor=ORO),
           4: dict(cor=(0.035, 0.035, 0.045), met=(0.07, 0.07, 0.085), bor=(0.95, 0.62, 0.18), gem=(1.0, 0.45, 0.08))}[g]
    pc = 'cuoio' if g == 1 else 'lamelle'
    pm = 'cuoio' if g == 1 else 'piastre'
    st_cor = 0.030 + 0.004 * g
    # corazza
    corazza(S, C, pc, pal['cor'], zv - 0.10 * u, file=1 if g == 1 else 3 + g, dente=0.010 + 0.002 * g, stacco=st_cor,
            scollo=0.12 if g < 3 else 0.06)
    # spallacci: crescono col grado
    sp = spallacci(S, C, pc, pal['cor'], file=[0, 2, 3, 4, 5][g], lungo=[0, 0.38, 0.5, 0.62, 0.72][g], stacco=0.03 + 0.006 * g,
                   dente=0.012 + 0.002 * g, apertura=150 + 8 * g, gonfia=0.01 * g,
                   orlo=(0.024 * u, 'bordo', pal['bor']) if g >= 2 else None,
                   calotta=(0.62 + 0.12 * (g - 3), 'piastre' if g < 4 else 'bordo', pal['met'] if g < 4 else pal['bor']) if g >= 3 else None,
                   ala=(1.25, 'bordo', pal['bor']) if g >= 4 else None,
                   borchie=('bordo', pal['bor']) if g in (1, 2) else None, gemma=pal.get('gem'))
    # cinturone e scarselle; sotto, la stoffa che spunta dagli orli
    z_cint = zv - 0.08 * u
    st_cint = 0.05 + 0.006 * g
    cintura(S, C, 'cuoio', CUOIO, z_cint, alto=0.07 + 0.01 * g, stacco=st_cint,
            fibbia=('bordo', pal['bor'], 0.04 + 0.01 * g), gemma=pal.get('gem'))
    centri = [-90 + 360 / 6 * (k + 0.5) for k in range(6)] if g >= 2 else [-60, -120, 30, 150]
    lungo_f = [0, 0.26, 0.32, 0.38, 0.44][g] * u
    S.falde(C, pc, centri, 52 if g >= 2 else 50,
            zv - 0.09 * u, lungo_f, apri=0.03 * g * u, file=1 if g == 1 else 1 + g, dente=0.012 * u, cols=5,
            gioco=0.05 * u, colore=pal['cor'], spessore=0.005 * u,
            orlo=(0.022 * u, 'bordo', pal['bor']) if g >= 3 else None)
    if g >= 2:
        sottoveste(S, C, 'stoffa2', [c + 30 for c in centri], 40, zv - 0.09 * u, lungo_f + 0.07 * u, gioco=0.035)
    # teste di chiodo sul cinturone, ai lati della fibbia e dietro
    pp = [_sul_busto(S, z_cint, a, (st_cint + 0.008) * u) for a in (-150, -132, -48, -30, 60, 90, 120)]
    fila_borchie(S, C, 'bordo', pal['bor'], [p for p, _ in pp], (0.010 + 0.001 * g) * u, fuori=[n for _, n in pp],
                 pesi={'hips': 0.6, 'spine': 0.4})
    # braccia e gambe
    bracciale(S, C, pm, pal['met'], 0.35, 0.9, stacco=0.018, file=1 if g < 3 else 3, bordo=('bordo', pal['bor']) if g >= 2 else None)
    if g >= 2:
        schiniere(S, C, pm, pal['met'], 0.1, 0.62, stacco=0.034, file=1 if g < 3 else 3, ginocchiera=0.07 if g >= 3 else None,
                  bordo=('bordo', pal['bor']) if g >= 3 else None)
    if g == 1:
        # corazza di cuoio: due file di teste di chiodo sul petto e cinghie sulle spalle con le fibbie
        for a in (-112, -68):
            pp = [_sul_busto(S, z, a, (st_cor + 0.008) * u) for z in [zv + 0.03 * u + k * 0.06 * u for k in range(5)]]
            fila_borchie(S, C, 'bordo', BRONZO, [p for p, _ in pp], 0.009 * u, fuori=[n for _, n in pp], pesi='corpo')
        for sx in (-1, 1):
            guida = [Vector((sx * 0.42 * xs, -0.3, zc - 0.22 * u)), Vector((sx * 0.45 * xs, -0.3, zc - 0.04 * u)),
                     Vector((sx * 0.5 * xs, 0.0, zc + 0.02 * u)), Vector((sx * 0.45 * xs, 0.3, zc - 0.04 * u)),
                     Vector((sx * 0.42 * xs, 0.3, zc - 0.22 * u))]
            pts = [_sul_corpo(S, q, (st_cor + 0.012) * u) for q in guida]
            P, N = S.striscia(C, 'cuoio', pts, 0.035 * u, stacco=(st_cor + 0.012) * u, spessore=0.004 * u, colore=CUOIO, n=20)
            fibbia(S, C, 'bordo', BRONZO, P[3], 0.04 * u, 0.03 * u, N[3], SU, S._rigido(P[3]))
    zp = S.B['chest'].head_local.z + S.B['chest'].length * 0.42
    if g == 2:
        # emblema della nuvola sul petto, cordoni ritorti dalle spalle
        p, n = _sul_busto(S, zp, -90, (st_cor + 0.035) * u)
        emblema_nuvola(S, C, p, 0.06 * u, (0, -1, 0.12), {'chest': 1.0}, metallo=pal['bor'], fondo=('piastre', pal['met']))
        cordoni_spalle(S, C, xs, zp - 0.08 * u, (st_cor + 0.03) * u, nappe=0.12 * u)
    # petto: specchio protettivo, gorgiera
    if g >= 3:
        c = S.centro(zp)
        r = S.raggio(c, Vector((0, -1, 0)), 0.05 * u, 0.4 * u)
        cen = c + Vector((0, -(r + 0.065 * u), 0))
        R0 = (0.055 + 0.008 * g) * u
        _disco(S, C, 'piastre', cen, R0, (0, -1, 0.15), pal['met'], spessore=0.012 * u, pesi={'chest': 1.0})
        S.tubo(C, 'bordo', [cen + Vector((math.cos(2 * math.pi * i / 24), 0, math.sin(2 * math.pi * i / 24))) * R0 for i in range(24)],
               0.011 * u, pal['bor'], chiuso=True, pesi={'chest': 1.0})
        # corona di teste di chiodo attorno allo specchio, nuvole d'oro in rilievo al centro
        giro = [cen + Vector((math.cos(2 * math.pi * (i + 0.5) / 10) * (R0 + 0.022 * u), -0.004 * u,
                              math.sin(2 * math.pi * (i + 0.5) / 10) * (R0 + 0.022 * u))) for i in range(10)]
        fila_borchie(S, C, 'bordo', pal['bor'], giro, 0.009 * u, fuori=[Vector((0, -1, 0.15))] * 10, pesi={'chest': 1.0})
        if g >= 4:
            S.gemma(C, 'gemma', cen + Vector((0, -0.03 * u, 0.0)), 0.04 * u, (0, -1, 0.15), pal['gem'], pesi={'chest': 1.0})
        else:
            emblema_nuvola(S, C, cen + Vector((0, -0.012 * u, 0)), R0 * 0.8, (0, -1, 0.15), {'chest': 1.0}, metallo=pal['bor'])
        # gorgiera
        a, b = S.ossa('neck')
        S.arto(C, 'bordo' if g >= 4 else 'piastre', [a - (b - a) * 0.6, b], 0.0, 0.45, na=24, morbido=True, colore=pal['bor'] if g >= 4 else pal['met'],
               livelli=[(0.0, 0.0), (0.2, 0.004 * u), (0.45, 0.02 * u)], stacco=0.03 * u, spessore=0.006 * u, rmax=0.2,
               pesi={'chest': 0.6, 'neck': 0.4})
        # cordoni dalle spalle fin sopra lo specchio, annodati
        cordoni_spalle(S, C, xs, zp + R0 + 0.025 * u, (st_cor + 0.045) * u, nappe=0.0)
    if g >= 4:
        # catenella d'oro fra le spalle sotto la gorgiera e mantello del regno
        pts = [_sul_corpo(S, Vector((x * 0.5 * xs, -0.3, zc - 0.1 * u - 0.07 * u * (1 - x * x))), 0.075 * u) for x in [i / 8 - 1 for i in range(17)]]
        S.tubo(C, 'bordo', pts, 0.005 * u, pal['bor'], lati=4, n=24)
        mantello(S, C, 'regno', (1, 1, 1), S.z_cavallo + 0.02 * u, largo=110, stacco=0.075 * u, orlo=('bordo', pal['bor']))
        # nappe ai lati del cinturone
        for a in (-160, -20):
            p, n = _sul_busto(S, z_cint, a, (st_cint + 0.012) * u)
            nappa(S, C, 'cordone', (0.55, 0.08, 0.06), p, 0.2 * u, r=0.022 * u, cappuccio=('bordo', pal['bor']), pesi={'hips': 1.0})


def _sopra_a_tutto(S, C, angoli, Z, R, margine=0.04):
    """Il mantello cade sopra quello che c'è già sotto la vita (scarselle, falde, veste): dove sporgono di più la stoffa
    si allarga, tesa dalle spalle fino a lì e senza rientrare più in basso. Z[k][i] quote e R[k][i] raggi, dall'alto."""
    capi = {C, C.replace('_x', '_').replace('_n', '_'), C.split('_')[0] + '_base'}
    n = len(R)
    for i, a in enumerate(angoli):
        d = S.dir(a)
        cima = R[0][i]
        for j in range(1, n):
            z = Z[j][i]
            if z > S.z_vita:
                continue
            c = S.centro(_lim(z, S.z_cavallo, S.z_collo))
            q = S.ingombro(capi, Vector((c.x, c.y, z)), d)
            q += margine * S.u if q > 0 else 0
            if q > R[j][i]:
                for k in range(1, n):
                    R[k][i] = max(R[k][i], cima + (q - cima) * min(1.0, k / j) ** 1.2)
    for k in range(1, n):
        L = _liscia(R[k], 3)
        R[k] = [max(p, q) for p, q in zip(R[k], L)]


def _tela(S, C, angoli, Z, stacco):
    """Le righe di un mantello (dal basso in alto): pieghe verticali, mai più stretto del corpo e dei capi che copre."""
    u = S.u
    n, cols = len(Z) - 1, len(angoli)
    inv = [0.0] * cols
    R = []
    for k in range(n + 1):
        t = k / n
        riga = []
        for i, a in enumerate(angoli):
            inv[i] = max(inv[i], S.raggio(S.centro(_lim(Z[k][i], S.z_cavallo, S.z_collo)), S.dir(a), 0.04 * u, 0.32 * u))
            riga.append(inv[i] + stacco + 0.05 * u * t ** 1.5)
        R.append(riga)
    _sopra_a_tutto(S, C, angoli, Z, R)
    righe = []
    for k in range(n + 1):
        riga = []
        for i, a in enumerate(angoli):
            c = S.centro(_lim(Z[k][i], S.z_cavallo, S.z_collo))
            piega = 0.022 * u * k / n * (0.5 + 0.5 * math.cos(2 * math.pi * 4 * i / (cols - 1)))
            riga.append(Vector((c.x, c.y, Z[k][i])) + S.dir(a) * (R[k][i] + piega))
        righe.append(riga)
    righe.reverse()
    return righe


def _pesi_mantello(S, zt, z_fondo):
    """Busto in alto, schiena in basso; sotto la vita un poco segue la coscia del suo lato (la gamba che va indietro lo
    spinge fuori, invece di bucarlo)."""
    u = S.u

    def pesi(co):
        t = _lim((zt - co.z) / (zt - z_fondo), 0, 1)
        q = _lim((S.z_vita - 0.05 * u - co.z) / (0.3 * u), 0, 1)
        q = 0.22 * q * q * (3 - 2 * q)
        k = _lim(0.5 + co.x / (0.3 * u), 0, 1)
        return {'chest': (1 - t) * (1 - q), 'spine_1': t * 0.6 * (1 - q), 'spine': t * 0.4 * (1 - q), 'thigh_L': q * k, 'thigh_R': q * (1 - k)}
    return pesi


def mantello(S, C, parte, colore, z_fondo, largo=100, stacco=0.06, orlo=None, cols=19):
    """Mantello appeso dietro le spalle fino a z_fondo; non rientra mai sotto il corpo che copre."""
    u = S.u
    zt = S.z_collo - 0.03 * u
    angoli = [90 - largo / 2 + largo * i / (cols - 1) for i in range(cols)]
    n = max(4, int((zt - z_fondo) / (0.05 * u)))
    Z = [[zt - (zt - z_fondo) * k / n] * cols for k in range(n + 1)]
    righe = _tela(S, C, angoli, Z, stacco)
    pesi = _pesi_mantello(S, zt, z_fondo)
    with S.sciolto(lambda co: zt - 0.10 * u - co.z):
        S.griglia(C, parte, righe, colore, spessore=0.006 * u, pesi=pesi)
        if orlo:
            f = righe[0]
            S.tubo(C, orlo[0], [q + Vector((0, 0.004 * u, 0)) for q in f], 0.009 * u, orlo[1], pesi=pesi)


def _sul_corpo(S, p, stacco):
    """Punto della pelle più vicino a p, spinto fuori di stacco."""
    loc, idx = S.vicino(Vector(p))
    return loc + S.bm.faces[idx].normal * stacco


def anello_collo(S, caduta, stacco, n=40, z0=None, dietro=0.0):
    """Linea attorno alla base del collo che scende davanti di «caduta» m (collane, sciarpe), già sulla pelle."""
    u = S.u
    zc = z0 if z0 is not None else S.z_collo - 0.01 * u
    a, b = S.ossa('neck')
    out = []
    for i in range(n):
        ang = -90 + 360 * i / n
        dav = max(0.0, -math.sin(math.radians(ang)))          # 1 davanti
        z = zc - caduta * dav ** 1.6 + dietro * max(0.0, math.sin(math.radians(ang)))
        guida = Vector((a.x, a.y, z)) + S.dir(ang) * (0.13 * u + 0.08 * u * dav)
        out.append(_sul_corpo(S, guida, stacco))
    return out


def gorgiera(S, C, parte, colore, alto, bordo, sopra, davanti=0.085, fianchi=0.06, dietro=0.075, svaso=0.012, aria=0.012, na=48, nv=7):
    """Gorgiera di piastra: un anello attorno al collo (alto «alto», in u) che in basso si allarga e si posa su petto, spalle e
    schiena, seguendo quello che c'è già (la pelle e i capi in «sopra»: veste, gambesone, corazza). davanti, fianchi e dietro:
    quanto scende, in u, misurato lungo la piastra. Va costruita prima degli spallacci. bordo: (parte, colore) dei due orli."""
    u = S.u
    a0, b0 = S.ossa('neck')

    def asse(z):
        t = _lim((z - a0.z) / (b0.z - a0.z), 0, 1)
        return Vector((0, a0.y + (b0.y - a0.y) * t, z))
    # la piastra comincia dove ciò che c'è sotto arriva a tre dita dal collo: ai lati sale sui trapezi, davanti scende
    zm = a0.z + 0.55 * (b0.z - a0.z)
    r_in = sum(S.raggio(asse(zm), S.dir(a), 0.02 * u, 0.12 * u) for a in range(0, 360, 15)) / 24 + 0.032 * u

    def fuori(z, d):
        o = asse(z)
        return min(0.30 * u, max(S.raggio(o, d, 0.02 * u, 0.30 * u), S.ingombro(sopra, o, d)))
    colonne = []
    for i in range(na):
        d = S.dir(360 * i / na - 90)                     # comincia davanti
        av = -d.y
        lungo = (fianchi + (davanti - fianchi) * max(0.0, av) ** 3 + (dietro - fianchi) * max(0.0, -av) ** 2) * u
        # profilo di ciò che c'è sotto, scendendo dal collo: (distanza dall'asse, quota), poi scostato di «aria»
        quote = [a0.z + (0.075 - 0.004 * k) * u for k in range(70)]
        raggi = [fuori(z, d) for z in quote]
        da = 0
        for k in range(45):                              # (più su, davanti, il raggio incontra il mento: non conta)
            if raggi[k] < r_in:
                da = k + 1
        prof = [[r_in, quote[da]]]
        for r, z in zip(raggi[da + 1:], quote[da + 1:]):
            prof.append([max(r, prof[-1][0]), z])
        q = []
        for k, (r, z) in enumerate(prof):
            r1, z1 = prof[max(0, k - 2)]
            r2, z2 = prof[min(len(prof) - 1, k + 2)]
            L = math.hypot(r2 - r1, z2 - z1) or 1.0
            q.append(Vector((r - (z2 - z1) / L * aria * u, z + (r2 - r1) / L * aria * u)))
        # si prendono nv + 1 punti a passo uguale lungo il profilo
        col, s, j = [q[0]], 0.0, 0
        for v in range(1, nv + 1):
            voluto = lungo * v / nv
            while j < len(q) - 2 and s + (q[j + 1] - q[j]).length < voluto:
                s += (q[j + 1] - q[j]).length
                j += 1
            L = (q[j + 1] - q[j]).length or 1.0
            col.append(q[j].lerp(q[j + 1], _lim((voluto - s) / L, 0, 1)))
        colonne.append((d, col))
    # lisciata in giro e in altezza: è una lastra, non segue ogni muscolo
    R = [[c[1][v].copy() for c in colonne] for v in range(nv + 1)]
    for _ in range(14):
        R = [[(R[v][i - 1] + R[v][i] * 2 + R[v][(i + 1) % na]) / 4 if v in (0, nv)
              else (R[v][i - 1] + R[v][(i + 1) % na] + R[v - 1][i] + R[v + 1][i] + R[v][i] * 2) / 6 for i in range(na)] for v in range(nv + 1)]
    for v in range(nv + 1):                              # la lisciatura non la fa rientrare in quello che copre
        for i in range(na):
            serve = fuori(R[v][i].y, colonne[i][0]) + 0.004 * u
            if R[v][i].x < serve < R[v][i].x + 0.03 * u:
                R[v][i].x = serve
    righe = [[asse(R[v][i].y) + colonne[i][0] * R[v][i].x for i in range(na)] for v in range(nv, -1, -1)]
    # l'anello che sale, un filo svasato in cima
    giro0 = [R[0][i].x for i in range(na)]
    medio = sum(giro0) / na
    zmed = sum(R[0][i].y for i in range(na)) / na
    for k in range(1, 6):
        t = k / 5
        riga = []
        for i in range(na):
            d = colonne[i][0]
            r = giro0[i] + (medio - giro0[i]) * 0.5 * t - 0.008 * u * math.sin(math.pi * t) + svaso * u * t * t
            zc = R[0][i].y
            cima = zc + (zmed - zc) * 0.45 + alto * u * (1.0 + 0.30 * d.y)         # dietro la nuca un po' più alta
            zz = zc + (max(cima, zc + 0.012 * u) - zc) * t
            riga.append(asse(zz) + d * max(r, S.raggio(asse(zz), d, 0.02 * u, 0.12 * u) + 0.010 * u))
        righe.append(riga)
    pesi = {'chest': 0.8, 'neck': 0.2}
    S.griglia(C, parte, righe, colore, chiusa=True, spessore=0.006 * u, pesi=pesi)
    for riga in (righe[0], righe[-1]):
        S.tubo(C, bordo[0], riga, 0.0055 * u, bordo[1], lati=6, chiuso=True, pesi=pesi)
    return righe


def sciarpa(S, C, parte, colore, caduta, stacco, grande=1.0, n=72):
    """Sciarpa morbida attorno al collo (il cappuccio abbassato): due giri di stoffa a pieghe, uno dentro l'altro, che davanti
    scendono di «caduta» metri."""
    u = S.u
    a, _ = S.ossa('neck')
    giro = anello_collo(S, caduta, stacco, n=n)
    for _ in range(12):                                      # la pelle ha le facce: la stoffa no
        giro = [(giro[i - 1] + giro[i] * 2 + giro[(i + 1) % n]) / 4 for i in range(n)]
    # il profilo della stoffa, da dentro in alto a dentro in basso: (fuori, su) in metri
    strati = [([(-0.004, 0.020), (0.004, 0.040), (0.020, 0.050), (0.036, 0.040), (0.040, 0.020), (0.030, 0.000)], 7, 0.5),
              ([(0.012, 0.014), (0.028, 0.022), (0.048, 0.010), (0.056, -0.014), (0.048, -0.040), (0.026, -0.056), (0.004, -0.050)], 5, 2.1)]
    for prof, pieghe, fase in strati:
        righe = [[] for _ in prof]
        for i in range(n):
            q = giro[i]
            t = (giro[(i + 1) % n] - giro[i - 1]).normalized()
            su = (SU - t * t.dot(SU)).normalized()
            d = t.cross(su)
            if d.dot(Vector((q.x - a.x, q.y - a.y, 0))) < 0:
                d = -d
            f = 2 * math.pi * i / n
            onda = math.sin(pieghe * f + fase) * 0.5 + math.sin((pieghe * 2 + 1) * f + fase * 2.3) * 0.3
            for k, (x, z) in enumerate(prof):
                meta = math.sin(math.pi * k / (len(prof) - 1))              # i bordi stanno fermi, le pieghe sono nel mezzo
                torce = onda * 0.007 * meta + math.sin(pieghe * f + fase + k * 1.1) * 0.004 * meta
                righe[k].append(q + d * (x * grande + torce) * u + su * (z * grande + onda * 0.005) * u)
        S.griglia(C, parte, righe, colore, chiusa=True, spessore=0.004 * u, fuori=lambda p: Vector((p.x - a.x, p.y - a.y, 0)))


def colletto_aperto(S, C, parte, colore, alto, apri=34, svaso=0.4, stacco=0.02, orlo=None, n=45):
    """Colletto in piedi aperto davanti: nasce alla base del collo, davanti è basso e dietro la nuca arriva a «alto» metri,
    allargandosi. apri: gradi d'apertura per parte. orlo: (raggio, parte, colore) del cordoncino sull'orlo libero."""
    u = S.u
    a, b = S.ossa('neck')
    asse = ((b - a).normalized() + SU).normalized()
    giro = anello_collo(S, 0.035 * u, stacco * u, n=180)
    for _ in range(80):                                      # la pelle ha le facce e i muscoli: il colletto no
        giro = [(giro[i - 1] + giro[i] * 2 + giro[(i + 1) % 180]) / 4 for i in range(180)]
    righe = [[], [], [], [], []]
    for i in range(n):
        ang = -90 + apri + (360 - 2 * apri) * i / (n - 1)
        p = giro[int(round((ang + 90) / 2)) % 180]
        d = Vector((p.x - a.x, p.y - a.y, 0)).normalized()
        dietro = (1 + math.sin(math.radians(ang))) / 2
        h = alto * (0.42 + 0.58 * dietro ** 1.1)
        for k, r in enumerate(righe):
            t = k / (len(righe) - 1)
            r.append(p + asse * h * t + d * h * svaso * (0.3 + 0.7 * dietro) * (0.35 * t + 0.65 * t * t) - SU * 0.012 * u * (1 - t))
    P = {'chest': 0.55, 'neck': 0.45}
    S.griglia(C, parte, righe, colore, spessore=0.004 * u, pesi=P, fuori=lambda p: Vector((p.x - a.x, p.y - a.y, 0)))
    if orlo:
        r0, p2, c2 = orlo
        filo = [r[0] for r in righe] + righe[-1][1:-1] + [r[-1] for r in reversed(righe)]
        S.tubo(C, p2, filo, r0, c2, pesi=P)


def collana(S, C, parte, colore, r, caduta, stacco=None, centro=None, alterna=None):
    """Grani lungo l'anello del collo. centro: (raggio, parte, colore) del grano grande davanti. alterna: (parte, colore) ogni 3."""
    u = S.u
    giro = anello_collo(S, caduta, stacco if stacco is not None else r * 1.1, n=80)
    L = sum((b - a).length for a, b in zip(giro, giro[1:] + giro[:1]))
    n = max(8, int(L / (2.15 * r)))
    pts = S._ricampiona(giro, n, chiusa=True)
    for i, p in enumerate(pts):
        if centro and i == 0:
            continue
        pp, cc = (alterna if alterna and i % 3 == 0 else (parte, colore))
        S.sfera(C, pp, p, r, cc, seg=(12, 8) if r > 0.012 * u else (8, 5))          # da lontano li semplifica Godot
    if centro:
        R, p2, c2 = centro
        p = pts[0] + S.fuori(pts[0]) * (R - r) + Vector((0, 0, -R * 0.9))
        S.sfera(C, p2, p, R, c2, seg=(14, 9), scala=(1, 0.7, 1))
    return pts


def tracolla_tesa(S, capi, guida, largo, z_petto, n=72, aria=0.010):
    """Il giro di una fascia a tracolla che sta tesa attorno al busto (punti e versi in fuori, per `striscia` con proietta=False).
    Seguendo la pelle punto per punto, fra i seni si storceva e si strozzava: qui ogni punto si misura da dentro il busto, sopra la
    pelle e i «capi» già costruiti per tutta la larghezza della fascia, e poi la fascia si tende come uno spago.
    z_petto: da lì in su si guarda a raggiera attorno alla spalla (davanti, sopra, dietro)."""
    u = S.u
    P0 = S._ricampiona(guida, n, True)
    for _ in range(6):
        P0 = [(P0[i - 1] + P0[i] * 2 + P0[(i + 1) % n]) / 4 for i in range(n)]
    asse, verso, pelle = [], [], []
    for i, p in enumerate(P0):
        yc = S.centro(p.z).y
        fianco = Vector((p.x, p.y - yc, 0)).normalized()                                 # in basso: in fuori dall'asse del busto
        z0 = min(p.z, z_petto)
        sopra = Vector((0, p.y - yc, p.z - z0))
        sopra = sopra.normalized() if sopra.length > 0.01 * u else Vector((0, -1, 0))    # sul petto, sulla spalla e sulla schiena
        k = _lim((p.z - S.z_vita - 0.08 * u) / (0.16 * u), 0, 1)
        d = fianco.lerp(sopra, k * k * (3 - 2 * k)).normalized()
        o = Vector((p.x, yc, z0))
        o = o - d * (o - Vector((0, yc, z0))).dot(d)
        lato = (P0[(i + 1) % n] - P0[i - 1]).cross(d).normalized()
        mis = [max(S.raggio(o + lato * largo * t, d, 0.02 * u, 0.3 * u), S.ingombro(capi, o + lato * largo * t, d)) for t in (0.0, -0.5, -0.25, 0.25, 0.5)]
        asse.append(o)
        verso.append(d)
        pelle.append(min(max(mis), mis[0] + 0.035 * u) + aria * u)                       # (l'orlo verso il collo troverebbe la mascella)
    P = [asse[i] + verso[i] * pelle[i] for i in range(n)]
    for _ in range(300):
        P = [asse[i] + verso[i] * max(pelle[i], ((P[i - 1] + P[(i + 1) % n]) / 2 - asse[i]).dot(verso[i])) for i in range(n)]
    for _ in range(3):
        P = [(P[i - 1] + P[i] * 2 + P[(i + 1) % n]) / 4 for i in range(n)]
    N = []
    for i in range(n):
        t = (P[(i + 1) % n] - P[i - 1]).normalized()
        N.append((verso[i] - t * verso[i].dot(t)).normalized())
    for _ in range(4):
        N = [(N[i - 1] + N[i] * 2 + N[(i + 1) % n]).normalized() for i in range(n)]
    return P, N


def bandoliera(S, C, parte, colore, da_destra=True, largo=0.05, stacco=0.05, coltelli=None, n_col=3, spalla=None):
    """Cinghia a tracolla dalla spalla al fianco opposto, chiusa attorno al busto. coltelli: (parte, colore, gemma o None).
    spalla: distanza dalla pelle in cima alla spalla (di base come sul petto): sopra una corazza, che lì non arriva, la
    cinghia deve scendere sulla veste, sennò sta sollevata accanto al collo."""
    u = S.u
    sg = -1 if da_destra else 1
    xs = S.B['upper_arm_L'].head_local.x
    zc, zv = S.z_collo, S.z_vita
    guida = [Vector((sg * 0.55 * xs, -0.3, zc - 0.03 * u)), Vector((sg * 0.1 * xs, -0.3, zc - 0.25 * u)),
             Vector((-sg * 0.45 * xs, -0.3, zv + 0.02 * u)), Vector((-sg * 0.8 * xs, 0.0, zv - 0.04 * u)),
             Vector((-sg * 0.45 * xs, 0.3, zv + 0.02 * u)), Vector((sg * 0.1 * xs, 0.3, zc - 0.25 * u)),
             Vector((sg * 0.55 * xs, 0.3, zc - 0.03 * u)), Vector((sg * 0.62 * xs, 0.0, zc + 0.02 * u))]
    def dist(p):
        if spalla is None:
            return stacco * u
        t = _lim((p.z - (zc - 0.17 * u)) / (0.13 * u), 0, 1)
        return (stacco + (spalla - stacco) * t * t * (3 - 2 * t)) * u
    pts = [_sul_corpo(S, g, dist(g)) for g in guida]
    P, N = S.striscia(C, parte, pts, largo * u, stacco=dist, spessore=0.006 * u, colore=colore, n=48, chiusa=True)
    if coltelli:
        p2, c2, gem = coltelli
        for k in range(n_col):
            i = 4 + k * 3                                     # sul petto, scendendo verso il fianco
            p, nn = P[i], N[i]
            t = (P[i + 1] - P[i - 1]).normalized()
            lato = t.cross(nn).normalized()
            base = p + nn * 0.012 * u
            # lama di traverso sulla cinghia: impugnatura da un lato, punta dall'altro
            S.lama(C, p2, base, base + lato * 0.12 * u, 0.022 * u, nn, spessore=0.004 * u, colore=c2,
                   forma=lambda tt: (1 - tt) ** 0.6 if tt > 0.3 else 0.75)
            S.tubo(C, 'cuoio', [base - lato * 0.06 * u, base - lato * 0.005 * u], 0.009 * u, CUOIO, lati=6)
            if gem:
                S.gemma(C, 'gemma', base - lato * 0.065 * u + nn * 0.004 * u, 0.012 * u, nn, gem)
    return P, N


def nappa(S, C, parte, colore, attacco, lungo, r=0.02, cappuccio=None, pesi='corpo'):
    """Nappa appesa: cordino + fiocco a campana. cappuccio: (parte, colore) della ghiera."""
    u = S.u
    a = Vector(attacco)
    P = S._rigido(a) if pesi == 'corpo' else pesi
    prima = S._lib(a)
    with S.sciolto(lambda co: prima + a.z - co.z):          # se è appesa a una stoffa sciolta, parte dalla sua libertà
        S.tubo(C, parte, [a, a + Vector((0, 0, -lungo * 0.35))], r * 0.18, colore, lati=6, pesi=P)
        c = a + Vector((0, 0, -lungo * 0.35))
        righe = []
        for k, (rr, dz) in enumerate(((0.25, 0), (0.55, 0.12), (0.8, 0.45), (1.0, 1.0), (0.9, 1.04))):
            righe.append([c + Vector((math.cos(2 * math.pi * i / 10) * r * rr, math.sin(2 * math.pi * i / 10) * r * rr, -dz * lungo * 0.65)) for i in range(10)])
        S.griglia(C, 'nappa' if parte == 'cordone' else parte, righe, colore, chiusa=True, pesi=P,
                  fuori=lambda p: Vector((p.x - c.x, p.y - c.y, 0.01)), orli=None)
        if cappuccio:
            S.sfera(C, cappuccio[0], c + Vector((0, 0, -0.01 * u)), r * 0.45, cappuccio[1], pesi=P, seg=(8, 5), scala=(1, 1, 0.8))


def aureola(S, C, parte, colore, R, dietro=0.14, z=None, spessore=0.012, raggi=0, gemme=None, grani=None, osso='chest'):
    """Anello sospeso dietro la schiena o la testa (pesato su un osso solo); raggi: lamine verso l'esterno; gemme: colore."""
    u = S.u
    zc = z if z is not None else S.z_collo + 0.03 * u
    hit = S.bvh.ray_cast(Vector((0, 3, zc - 0.15 * u)), Vector((0, -1, 0)))[0]
    yc = (hit.y if hit else 0.1 * u) + dietro * u
    P = {osso: 1.0}
    cen = Vector((0, yc, zc))
    giro = [cen + Vector((math.cos(2 * math.pi * i / 72), 0, math.sin(2 * math.pi * i / 72))) * R for i in range(72)]
    S.tubo(C, parte, giro, spessore * u, colore, chiuso=True, pesi=P, lati=8)
    S.tubo(C, parte, [cen + (q - cen) * 0.82 for q in giro], spessore * 0.5 * u, colore, chiuso=True, pesi=P, lati=5)
    for k in range(raggi):
        a = 2 * math.pi * (k + 0.5) / raggi
        d = Vector((math.cos(a), 0, math.sin(a)))
        S.lama(C, parte, cen + d * R * 0.98, cen + d * R * (1.32 if k % 2 == 0 else 1.18), 0.05 * u, (0, 1, 0), spessore=0.006 * u,
               colore=colore, pesi=P)
    if gemme:
        n = raggi or 8
        for k in range(n):
            a = 2 * math.pi * k / n
            S.gemma(C, 'gemma', cen + Vector((math.cos(a), 0, math.sin(a))) * R + Vector((0, -0.01 * u, 0)), 0.022 * u, (0, -1, 0), gemme, pesi=P, castone=(parte, colore))
    if grani:
        p2, c2, rg, n = grani
        for k in range(n):
            a = 2 * math.pi * (k + 0.25) / n
            S.sfera(C, p2, cen + Vector((math.cos(a), 0, math.sin(a))) * R * 0.91, rg * u, c2, pesi=P, seg=(12, 8))
    return cen


def denti(S, C, parte, colore, punti, verso, lungo, largo, pesi, normale=None):
    """Bordo a denti di sega: lamine triangolari lungo una fila di punti, puntate verso «verso»."""
    for p in punti:
        n = normale or S.fuori(p)
        S.lama(C, parte, p, p + Vector(verso).normalized() * lungo, largo, n, spessore=0.003 * S.u, colore=colore, pesi=pesi, n=3,
               forma=lambda t: 1 - t)


def piume(S, C, base, verso, n, lungo, pesi, colore=(0.03, 0.03, 0.035), apri=22, fuori=(0, 1, 0)):
    """Ciuffo di penne scure a ventaglio (parte «piume»: lo shader disegna le barbe)."""
    v = Vector(verso).normalized()
    f = Vector(fuori).normalized()
    lato = v.cross(f).normalized()
    for k in range(n):
        a = math.radians((k - (n - 1) / 2) * apri)
        d = (v * math.cos(a) + lato * math.sin(a)).normalized()
        L = lungo * (1.0 - 0.18 * abs(k - (n - 1) / 2))
        S.lama(C, 'piume', base, base + d * L + f * 0.02 * S.u, 0.045 * S.u, f, spessore=0.002 * S.u, colore=colore, pesi=pesi, n=6,
               forma=lambda t: math.sin(math.pi * min(1.0, 0.15 + t * 0.95)) ** 0.7)


def ombra(S, g):
    """Assassino: stoffe scure aderenti, cuoio, una spalla sola corazzata, cinghie a croce con lame da lancio.
    Linguaggio decorativo: denti di sega (motivo degli orli e bordi dentati), cinghie con fibbie, tasche, lame nei foderi,
    penne scure."""
    u = S.u
    C = f'ombra_{g}'
    zv, zc = S.z_vita, S.z_collo
    xs = S.B['upper_arm_L'].head_local.x
    if g == 'base':
        veste_busto(S, C, 'stoffa', (1, 1, 1), zv - 0.17 * u, scollo=0.03, alto=0.03, spalla=0.74, collo=None,
                    bordo=(0.005 * u, 'fascia', (1, 1, 1)))
        pantaloni(S, C, 'stoffa2', (1, 1, 1), S.z_caviglia + 0.06 * u, largo=0.012)
        for s in 'LR':
            spirale(S, C, 'stoffa', (1, 1, 1), 'shin_' + s, 0.5, 0.9, giri=5, stacco=0.012)
            spirale(S, C, 'stoffa2', (1, 1, 1), 'forearm_' + s, 0.3, 0.95, giri=6, stacco=0.012)
        return
    pal = {0: dict(cu=(0.05, 0.04, 0.045), me=ACCIAIO, bo=ARGENTO),
           1: dict(cu=(0.06, 0.045, 0.045), me=ACCIAIO, bo=ARGENTO),
           2: dict(cu=(0.055, 0.035, 0.04), me=(0.18, 0.19, 0.22), bo=ARGENTO),
           3: dict(cu=(0.045, 0.03, 0.035), me=(0.10, 0.10, 0.12), bo=(0.55, 0.55, 0.6)),
           4: dict(cu=(0.03, 0.022, 0.026), me=(0.05, 0.05, 0.06), bo=(0.75, 0.12, 0.12), gem=(1.0, 0.06, 0.12))}[g]
    gem = pal.get('gem')
    # sciarpa attorno al collo (il cappuccio abbassato)
    sciarpa(S, C, 'fascia', (1, 1, 1), 0.07 * u, 0.02 * u + 0.004 * u * g, 0.84 + 0.05 * g)
    z_cint = zv - 0.10 * u
    cintura(S, C, 'cuoio', pal['cu'], z_cint, alto=0.05, stacco=0.022)
    p, n = _sul_busto(S, z_cint, -90, 0.03 * u)
    fibbia(S, C, 'bordo', pal['bo'], p, 0.05 * u, 0.04 * u, n, SU, {'hips': 1.0})
    # cinghia sulla coscia destra con un pugnale nel fodero
    lati_cosce = ('R',) if g < 2 else ('R', 'L')
    for s in lati_cosce:
        a, b = S.ossa('thigh_' + s)
        S.arto(C, 'cuoio', [a, b], 0.36, 0.42, nv=2, na=12, colore=pal['cu'], stacco=0.03 * u, spessore=0.003 * u,
               pesi={'thigh_' + s: 1.0})
        S.arto(C, 'cuoio', [a, b], 0.62, 0.67, nv=1, na=12, colore=pal['cu'], stacco=0.03 * u, spessore=0.003 * u,
               pesi={'thigh_' + s: 1.0})
        sx = 1 if s == 'L' else -1
        d = (b - a).normalized()
        q = a.lerp(b, 0.3)
        hit = S.bvh.ray_cast(q + Vector((sx * 0.4, 0, 0)), Vector((-sx, 0, 0)), 1.0)[0]
        if hit:
            base = hit + Vector((sx * 0.022 * u, 0, 0))
            fodero(S, C, base, base + d * 0.26 * u, 0.04 * u, (sx, 0, 0), {'thigh_' + s: 1.0}, cuoio=pal['cu'], metallo=pal['bo'],
                   manico=(0.02, 0.02, 0.025))
    if g == 0:
        return
    # gilet di cuoio, a V profonda
    corazza(S, C, 'cuoio', pal['cu'], zv - 0.13 * u, file=1, stacco=0.026, scollo=0.20, giro=0.10, spessore=0.005)
    # uno spallaccio solo (sinistro), sempre più corazzato
    sp = spallacci(S, C, 'cuoio' if g < 3 else 'piastre', pal['cu'] if g < 3 else pal['me'], file=1 + g, lungo=0.32 + 0.1 * g,
                   stacco=0.03 + 0.004 * g, dente=0.014, apertura=150 + 6 * g, lati='L', gonfia=0.008 * g,
                   orlo=(0.018 * u, 'bordo', pal['bo']) if g >= 3 else None,
                   borchie=('bordo', pal['bo']) if g >= 2 else None,
                   ala=(0.9, 'bordo', pal['bo']) if g >= 3 else None, gemma=gem,
                   calotta=(0.7, 'piastre', pal['me']) if g >= 4 else None)
    p0, d, su, av, rad, pesi_s, righe = sp['L']
    if g >= 2:
        # denti di sega lungo l'orlo dello spallaccio
        ult = righe[-1]
        pts = [ult[i] + d * 0.012 * u for i in range(1, len(ult) - 1, 2)]
        denti(S, C, 'bordo', pal['bo'], pts, d, (0.03 + 0.006 * g) * u, 0.03 * u, pesi_s)
    bracciale(S, C, 'cuoio' if g < 3 else 'piastre', pal['cu'] if g < 3 else pal['me'], 0.35, 0.92, stacco=0.016,
              file=1 if g < 2 else 2, bordo=('bordo', pal['bo']) if g >= 2 else None)
    # cinghie con le lame da lancio; fibbie sul petto
    P, N = bandoliera(S, C, 'cuoio', CUOIO_CHIARO if g < 3 else pal['cu'], da_destra=True, stacco=0.045,
                      coltelli=('piastre', ARGENTO if g < 4 else pal['me'], gem), n_col=2 + min(g, 2))
    t = (P[3] - P[1]).normalized()
    fibbia(S, C, 'bordo', pal['bo'], P[2], 0.06 * u, 0.045 * u, N[2], t, S._rigido(P[2]))
    # tasca sul fianco sinistro, dietro
    p, n = _sul_busto(S, z_cint - 0.04 * u, 150, 0.06 * u)
    borsa(S, C, 'cuoio', CUOIO_CHIARO if g < 3 else pal['cu'], p, n, {'hips': 1.0}, bottone=('bordo', pal['bo']))
    if g >= 2:
        P2, N2 = bandoliera(S, C, 'cuoio', CUOIO_CHIARO if g < 3 else pal['cu'], da_destra=False, stacco=0.055,
                            coltelli=('piastre', ARGENTO if g < 4 else pal['me'], gem), n_col=2 + min(g - 1, 2))
        t = (P2[3] - P2[1]).normalized()
        fibbia(S, C, 'bordo', pal['bo'], P2[2], 0.06 * u, 0.045 * u, N2[2], t, S._rigido(P2[2]))
        # falda di cuoio sul fianco sinistro e ginocchiere
        S.falde(C, 'cuoio', [10], 50, zv - 0.10 * u, 0.30 * u, apri=0.03 * u, file=2, dente=0.01 * u, gioco=0.04 * u,
                colore=pal['cu'], orlo=(0.016 * u, 'bordo', pal['bo']) if g >= 3 else None)
        for s in 'LR':
            # ginocchiere a scudetto, tenute da una cinghia di cuoio che passa dietro il ginocchio
            scudetto_ginocchio(S, C, s, 'piastre', pal['me'], alto=0.145, stacco=0.03, bordo=('bordo', pal['bo']))
            a, b = S.ossa('shin_' + s)
            S.arto(C, 'cuoio', [a, b], 0.03, 0.1, nv=2, na=16, colore=pal['cu'], stacco=0.028 * u, spessore=0.005 * u,
                   pesi={'shin_' + s: 0.6, 'thigh_' + s: 0.4})
        for ang in (120, -150):
            p, n = _sul_busto(S, z_cint - 0.04 * u, ang, 0.06 * u)
            borsa(S, C, 'cuoio', CUOIO_CHIARO if g < 3 else pal['cu'], p, n, {'hips': 1.0}, largo=0.07, alto=0.06,
                  bottone=('bordo', pal['bo']))
    if g >= 3:
        # coda della sciarpa che scende dietro
        a, b = S.ossa('neck')
        for k, sx in enumerate((-1, 1)):
            top = _sul_corpo(S, Vector((sx * 0.04 * u, a.y + 0.2, S.z_collo - 0.04 * u)), 0.055 * u)
            pts = [top + Vector((sx * 0.015 * u * t, 0.012 * u * t, -(0.45 + 0.12 * k + 0.12 * (g - 3)) * u * t)) for t in (i / 8 for i in range(9))]
            with S.sciolto(lambda co: (S.z_collo - 0.13 * u - co.z) * 0.92):          # come il mantello che le copre
                S.striscia(C, 'fascia', pts, 0.07 * u, proietta=False, spessore=0.004 * u, colore=(1, 1, 1),
                           normali=[Vector((0, 1, 0))] * 9,
                           pesi=lambda co, zt=top.z: (lambda t: {'chest': 1 - t, 'spine_1': t})(_lim((zt - co.z) / (0.4 * u), 0, 1)))
        # manica sinistra aderente sotto lo spallaccio, lame sugli avambracci
        a, b = S.ossa('upper_arm_L')
        S.arto(C, 'stoffa', [a, b], 0.12, 0.95, nv=8, na=14, stacco=0.012 * u, colore=(1, 1, 1))
        for s, sg in (('L', 1), ('R', -1)):
            a, b = S.ossa('forearm_' + s)
            d2 = (b - a).normalized()
            for k in range(2 if g == 3 else 3):
                base = a + d2 * (0.35 + 0.18 * k) * (b - a).length + Vector((0, 0.07 * u, 0.0))
                S.lama(C, 'piastre', base, base + d2 * 0.12 * u + Vector((0, 0.06 * u, 0)), 0.04 * u, Vector((0, 0, 1)), spessore=0.004 * u,
                       colore=ARGENTO if g < 4 else pal['bo'], pesi={'forearm_' + s: 1.0})
        # penne scure sopra lo spallaccio, verso dietro
        base = p0 + su * (rad + 0.05 * u) + d * 0.02 * u + Vector((0, 0.03 * u, 0))
        piume(S, C, base, (su * 0.6 + Vector((0, 0.8, 0.3))).normalized(), 3 + 2 * (g - 3), (0.20 + 0.06 * (g - 3)) * u,
              {'shoulder_L': 0.6, 'upper_arm_L': 0.4}, fuori=(0.3, 0.0, 1.0))
    if g >= 4:
        # mezza maschera sul viso e ventaglio di lame dietro le spalle
        _maschera(S, C, 'stoffa2')
        hit = S.bvh.ray_cast(Vector((0, 3, S.z_ascella)), Vector((0, -1, 0)))[0]
        cen = Vector((0, (hit.y if hit else 0.15) + 0.07 * u, S.z_ascella + 0.02 * u))
        for k in range(5):
            a = math.radians(90 + (k - 2) * 24)
            dd = Vector((math.cos(a), 0.15, math.sin(a))).normalized()
            S.lama(C, 'piastre', cen + dd * 0.06 * u, cen + dd * 0.30 * u, 0.075 * u, (0, 1, 0), spessore=0.006 * u, colore=pal['me'],
                   pesi={'chest': 1.0})
            S.lama(C, 'bordo', cen + dd * 0.05 * u + Vector((0, 0.006 * u, 0)), cen + dd * 0.2 * u + Vector((0, 0.006 * u, 0)), 0.03 * u, (0, 1, 0),
                   spessore=0.004 * u, colore=pal['bo'], pesi={'chest': 1.0})
        S.gemma(C, 'gemma', cen + Vector((0, 0.02 * u, 0)), 0.035 * u, (0, 1, 0), gem, pesi={'chest': 1.0})


def anellino(S, C, c, r, normale, pesi, colore=ORO):
    """Anello di metallo appeso (anelli tintinnanti del bastone dei monaci, qui sulle vesti)."""
    lato, su, n = _assi(normale)
    c = Vector(c)
    giro = [c + (lato * math.cos(2 * math.pi * i / 8) + su * math.sin(2 * math.pi * i / 8)) * r for i in range(8)]
    S.tubo(C, 'bordo', giro, max(0.0035 * S.u, r * 0.13), colore, lati=4, pesi=pesi, chiuso=True)


def monaco(S, g):
    """Monaco guerriero: busto nudo, pantaloni larghi raccolti sotto il ginocchio, grani, fasce, oro e giada.
    Linguaggio decorativo: grani incisi (shader), fasce avvolte a spirale, anelli e sonagli, simboli incisi sull'oro
    (motivo dei grani negli orli)."""
    u = S.u
    C = f'monaco_{g}'
    zv, zc = S.z_vita, S.z_collo
    GIADA = (0.06, 0.40, 0.24)
    LEGNO = (0.16, 0.08, 0.035)
    xs = S.B['upper_arm_L'].head_local.x
    if g == 'base':
        pantaloni(S, C, 'stoffa', (1, 1, 1), S.z_ginocchio - 0.13 * u, largo=0.034, stacco=0.012, pieghe=0.008, z_su=zv - 0.03 * u)
        for s in 'LR':
            spirale(S, C, 'fascia', (1, 1, 1), 'shin_' + s, 0.26, 0.88, giri=5, stacco=0.016)
        if S.donna:
            # fascia di stoffa avvolta al petto (sarashi): copre il seno e i fianchi del petto, lascia scoperti braccia,
            # spalle e ventre. Larga fin sotto le ascelle: ai lati non deve affiorare il top dipinto del corpo.
            zp = S.z_vita + 0.08 * u
            S.guscio(C, 'stoffa2', lambda co: min(co.z - zp, (S.z_ascella + 0.06 * u) - co.z, 1.02 * xs - abs(co.x)), 0.02 * u,
                     (1, 1, 1), seme=(0, -0.5, zp + 0.08 * u), liscia=12, bordo=(0.006 * u, 'fascia', (1, 1, 1)))
        # fascia alta in vita con il nodo e i due lembi davanti
        S.busto(C, 'stoffa2', zv - 0.12 * u, zv + 0.02 * u, 0, 360, na=36, nv=4, stacco=0.035 * u, colore=(1, 1, 1),
                spessore=0.006 * u, drappo=0.0)
        c = S.centro(zv - 0.06 * u)
        ang = -60
        r = S.raggio(c, S.dir(ang), 0.05 * u, 0.4 * u) + 0.05 * u
        cappio = c + S.dir(ang) * r
        S.sfera(C, 'stoffa2', cappio, 0.035 * u, (1, 1, 1), scala=(1.2, 0.8, 1.0))
        for k, dx in enumerate((-0.03, 0.035)):
            pts = [cappio + Vector((dx * u * t * 2, -0.02 * u * t, -(0.02 + (0.30 + 0.06 * k) * t) * u)) for t in (i / 7 for i in range(8))]
            S.striscia(C, 'stoffa2', pts, 0.06 * u, proietta=False, spessore=0.004 * u, normali=[S.dir(ang)] * 8,
                       pesi=lambda co, ang=ang: (lambda t: {'hips': 1 - t * 0.6, 'thigh_L': t * 0.6})(_lim((S.z_vita - co.z) / (0.4 * u), 0, 1)))
        return
    bor = BRONZO if g < 3 else ORO
    gem = (0.25, 1.0, 0.55) if g >= 3 else None
    for s in 'LR':
        spirale(S, C, 'fascia', (1, 1, 1), 'forearm_' + s, 0.5 if g >= 2 else 0.35, 0.95, giri=4 if g >= 2 else 5, stacco=0.012)
    if g == 0:
        collana(S, C, 'grani', LEGNO, 0.014 * u, 0.12 * u)
        return
    # collana di grani grossi
    collana(S, C, 'grani', LEGNO, (0.018 + 0.003 * g) * u, (0.16 + 0.02 * g) * u,
            centro=((0.03 + 0.005 * g) * u, 'piastre', GIADA) if g >= 2 else None,
            alterna=('bordo', ORO) if g >= 3 else None)
    if gem and g >= 4:
        giro = anello_collo(S, (0.16 + 0.02 * g) * u, 0.03 * u, n=80)
        S.gemma(C, 'gemma', giro[0] + S.fuori(giro[0]) * 0.03 * u + Vector((0, 0, -0.045 * u)), 0.022 * u, S.fuori(giro[0]), gem)
    # fascia a tracolla dalla spalla sinistra al fianco destro
    guida = [Vector((0.6 * xs, -0.3, zc - 0.02 * u)), Vector((0.1 * xs, -0.3, zc - 0.3 * u)), Vector((-0.6 * xs, -0.3, zv - 0.02 * u)),
             Vector((-0.85 * xs, 0.0, zv - 0.05 * u)), Vector((-0.6 * xs, 0.3, zv - 0.02 * u)), Vector((0.1 * xs, 0.3, zc - 0.3 * u)),
             Vector((0.6 * xs, 0.3, zc - 0.02 * u)), Vector((0.7 * xs, 0.0, zc + 0.03 * u))]
    pts = [_sul_corpo(S, q, 0.02 * u) for q in guida]
    if S.donna:                                          # tesa sopra il seno e la fascia che lo copre
        P, N = tracolla_tesa(S, ('monaco_base',), pts, (0.08 + 0.01 * g) * u, zc - 0.12 * u)
        S.striscia(C, 'stoffa', P, (0.08 + 0.01 * g) * u, proietta=False, normali=N, spessore=0.005 * u, chiusa=True, arco=0.006 * u)
    else:
        P, N = S.striscia(C, 'stoffa', pts, (0.08 + 0.01 * g) * u, stacco=0.02 * u, spessore=0.005 * u, n=48, chiusa=True, arco=0.01 * u)
    if g >= 3:
        for sgn in (-1, 1):
            orlo = []
            for i in range(len(P)):
                t = (P[(i + 1) % len(P)] - P[i - 1]).normalized()
                orlo.append(P[i] + t.cross(N[i]).normalized() * sgn * (0.04 + 0.005 * g) * u + N[i] * 0.004 * u)
            S.tubo(C, 'bordo', orlo, 0.006 * u, ORO, chiuso=True, lati=4, n=30)
    # cordone sopra la fascia, con le nappe, gli anelli e i sonagli
    c0 = S.centro(zv - 0.05 * u)
    giro = []
    for i in range(40):
        a = 360 * i / 40
        giro.append(c0 + S.dir(a) * (S.raggio(c0, S.dir(a), 0.05 * u, 0.4 * u) + 0.06 * u))
    cordone(S, C, giro, 0.012 * u, chiuso=True, pesi={'hips': 0.7, 'spine': 0.3})
    for a in (-75, -105):
        c = S.centro(zv - 0.05 * u)
        p = c + S.dir(a) * (S.raggio(c, S.dir(a), 0.05 * u, 0.4 * u) + 0.075 * u)
        nappa(S, C, 'cordone', (1, 1, 1), p, (0.22 + 0.03 * g) * u, r=(0.025 + 0.004 * g) * u, cappuccio=('bordo', bor) if g >= 2 else None,
              pesi={'hips': 1.0})
    # anelli d'oro infilati nel cordone sul fianco sinistro, sonagli sul destro
    for k, a in enumerate((-40, -25, -10)[:1 + min(g, 2)]):
        p, n = _sul_busto(S, zv - 0.05 * u, a, 0.075 * u)
        anellino(S, C, p + Vector((0, 0, -0.03 * u)), 0.026 * u, n, {'hips': 1.0}, colore=bor)
    for a in (-145, -160)[:1 + (g >= 2)]:
        p, n = _sul_busto(S, zv - 0.05 * u, a, 0.075 * u)
        sonaglio(S, C, p, 0.016 * u, {'hips': 1.0}, colore=bor)
    if g >= 2:
        bracciale(S, C, 'bordo', bor, 0.42, 0.88, stacco=0.03, spessore=0.007, file=1 if g < 4 else 2,
                  bordo=('piastre', GIADA) if g >= 3 else None)
        schiniere(S, C, 'bordo', bor, 0.72, 0.9, stacco=0.035, ginocchiera=None)
        # cavigliere con i sonagli e un giro di grani piccoli al polso sinistro
        for s in 'LR':
            a, b = S.ossa('shin_' + s)
            q = a.lerp(b, 0.9)
            for k in range(4):
                ang = math.radians(-150 + 40 * k)
                dd = Vector((math.cos(ang), math.sin(ang), 0))
                rr = S.raggio(q, dd, 0.02 * u, 0.15 * u) + 0.045 * u
                sonaglio(S, C, q + dd * rr, 0.013 * u, {'shin_' + s: 1.0}, colore=bor)
        a, b = S.ossa('forearm_L')
        dfa = (b - a).normalized()
        x = (AVANTI - dfa * AVANTI.dot(dfa)).normalized()
        y = dfa.cross(x)
        q = a.lerp(b, 0.36)
        for k in range(12):
            an = 2 * math.pi * k / 12
            dd = x * math.cos(an) + y * math.sin(an)
            S.sfera(C, 'grani', q + dd * (S.raggio(q, dd, 0.02 * u, 0.15 * u) + 0.012 * u), 0.011 * u, LEGNO,
                    pesi={'forearm_L': 1.0}, seg=(6, 4))
        if gem:
            for s in 'LR':
                a, b = S.ossa('forearm_' + s)
                p = a.lerp(b, 0.65)
                hit = S.bvh.ray_cast(p + Vector((0, -0.4, 0)), Vector((0, 1, 0)), 1.0)[0]
                if hit:
                    S.gemma(C, 'gemma', hit + Vector((0, -0.04 * u, 0)), 0.02 * u, (0, -1, 0), gem, pesi={'forearm_' + s: 1.0})
    if g >= 3:
        # spallaccio d'oro sulla spalla sinistra, sopra la tracolla, con tre anelli appesi all'orlo
        sp = spallacci(S, C, 'bordo', ORO, file=2 if g == 3 else 3, lungo=0.40 + 0.08 * (g - 3), stacco=0.05, dente=0.012, apertura=140,
                       lati='L', orlo=(0.016 * u, 'piastre', GIADA), gemma=gem, calotta=(0.65, 'piastre', GIADA))
        p0, d, su, av, rad, pesi_s, righe = sp['L']
        ult = righe[-1]
        for i in (len(ult) // 2 - 3, len(ult) // 2, len(ult) // 2 + 3):
            q = ult[i] + d * 0.03 * u
            nn = (q - (p0 + d * (q - p0).dot(d))).normalized()
            anellino(S, C, q + nn * 0.01 * u + d * 0.02 * u, 0.018 * u, nn.cross(d), pesi_s(q), colore=ORO)
    if g >= 4:
        for s in 'LR':
            a, b = S.ossa('upper_arm_' + s)
            S.arto(C, 'bordo', [a, b], 0.58, 0.66, nv=2, na=16, colore=ORO, stacco=0.012 * u, spessore=0.005 * u, pesi={'upper_arm_' + s: 1.0})
        cen = aureola(S, C, 'bordo', ORO, 0.32 * u, dietro=0.16, z=S.z_ascella + 0.05 * u, spessore=0.014, gemme=gem,
                      grani=('piastre', GIADA, 0.026, 8))
        # anelli tintinnanti appesi sotto l'aureola
        for k in range(5):
            a = math.radians(-90 + (k - 2) * 22)
            q = cen + Vector((math.cos(a), 0, math.sin(a))) * 0.32 * u
            anellino(S, C, q + Vector((0, 0, -0.03 * u)), 0.022 * u, (0, -1, 0), {'chest': 1.0}, colore=ORO)


def mistico(S, g):
    """Mago e guaritore: veste lunga a falde, maniche a campana, colletto alto, stola con talismani, ornamenti sospesi."""
    u = S.u
    C = f'mistico_{g}'
    zv, zc = S.z_vita, S.z_collo
    CARTA = (0.80, 0.70, 0.45)
    GIADA = (0.10, 0.45, 0.32)
    z_polp = S.z_caviglia + (S.z_ginocchio - S.z_caviglia) * 0.40
    if g == 'base':
        veste_busto(S, C, 'stoffa', (1, 1, 1), zv - 0.10 * u, scollo=0.15, maniche=0.15, collo=(0.05, 'fascia', (1, 1, 1)), stacco=0.016)
        for s in 'LR':
            a, b = S.ossa('forearm_' + s)
            S.arto(C, 'stoffa', [a, b], 0.05, 0.85, nv=9, na=20, colore=(1, 1, 1), spessore=0.004 * u,
                   stacco=lambda t, ang: (0.02 + 0.09 * _lim((t - 0.1) / 0.75, 0, 1) ** 1.5) * u, rmax=0.12, drappo=0.0)
            S.arto(C, 'fascia', [a, b], 0.80, 0.86, nv=2, na=20, colore=(1, 1, 1), spessore=0.004 * u, stacco=0.107 * u, rmax=0.12, drappo=0.0)
        pantaloni(S, C, 'stoffa2', (1, 1, 1), S.z_caviglia + 0.05 * u, largo=0.0)          # stretti: sopra c'è la veste
        centri = [-112.5, -67.5, -22.5, 22.5, 67.5, 112.5, 157.5, -157.5]
        S.falde(C, 'stoffa', centri, 44, zv - 0.06 * u, zv - 0.06 * u - z_polp, apri=0.07 * u, cols=5, gioco=0.03 * u, colore=(1, 1, 1),
                spessore=0.004 * u, coscia=0.96, stinco=0.92, vivo=0.45, orlo=(0.03 * u, 'fascia', (1, 1, 1)))
        return
    bor = BRONZO if g < 3 else ORO
    gem = (0.35, 0.75, 1.0) if g >= 3 else None
    # fascia in vita
    cintura(S, C, 'fascia', (1, 1, 1), zv - 0.06 * u, alto=0.09, stacco=0.05, spessore=0.005)
    # cordone sulla fascia annodato davanti, con una perla di giada e la nappa
    c0 = S.centro(zv - 0.06 * u)
    giro = [c0 + S.dir(a) * (S.raggio(c0, S.dir(a), 0.05 * u, 0.4 * u) + 0.062 * u) for a in range(0, 360, 10)]
    cordone(S, C, giro, 0.008 * u, chiuso=True, pesi={'hips': 0.7, 'spine': 0.3})
    p, n = _sul_busto(S, zv - 0.06 * u, -90, 0.07 * u)
    nodo(S, C, p, (0.04 + 0.004 * g) * u, n, {'hips': 1.0}, nappa_lunga=(0.18 + 0.02 * g) * u)
    if g >= 3:
        # placche di giada intagliate sulla fascia e nappe ai fianchi
        for a in (-125, -55):
            p, n = _sul_busto(S, zv - 0.06 * u, a, 0.058 * u)
            placca(S, C, 'piastre', GIADA, p, 0.045 * u, 0.06 * u, n, SU, {'hips': 1.0})
        for a in (-20, -160):
            p, n = _sul_busto(S, zv - 0.06 * u, a, 0.07 * u)
            nappa(S, C, 'cordone', (1, 1, 1), p, 0.2 * u, r=0.022 * u, cappuccio=('bordo', ORO), pesi={'hips': 1.0})
    if g == 0:
        return
    # colletto in piedi, aperto davanti: sale dietro la nuca, ogni grado un po' di più
    colletto_aperto(S, C, 'fascia', (1, 1, 1), [0, 0.055, 0.075, 0.115, 0.135][g] * u, svaso=0.30 + 0.04 * g, apri=34 + 4 * g, orlo=((0.003 + 0.0008 * g) * u, 'bordo', bor))
    xs = S.B['upper_arm_L'].head_local.x
    if g >= 2:
        # mantellina sulle spalle con l'orlo d'oro
        za = S.z_ascella
        def orlo_m(co):
            dav = max(0.0, -math.sin(math.radians(_ang(S, co))))       # davanti resta sopra il petto
            return za + 0.01 * u + 0.045 * u * dav - 0.025 * u * g * (1 - dav)
        # attorno al collo si appoggia (appena sopra il colletto della veste) e verso le spalle si allarga: gonfiata tutta
        # uguale, nella piega fra collo e spalla si accavallava e l'orlo veniva a zigzag
        yc = S.ossa('neck')[0].y
        def st_m(co):
            largo = _lim((math.hypot(co.x, co.y - yc) - 0.095 * u) / (0.09 * u), 0, 1)
            return (0.036 + (0.014 + 0.008 * g) * largo * largo * (3 - 2 * largo)) * u
        # l'apertura del collo è un tondo attorno al suo asse: tagliata a quota fissa, sui trapezi quasi piatti l'orlo ondeggiava
        def gola_m(co):
            dietro = max(0.0, (co.y - yc)) / max(1e-6, math.hypot(co.x, co.y - yc))
            return min(math.hypot(co.x, co.y - yc) - (0.082 - 0.016 * dietro) * u, (zc + 0.05 * u) - co.z)
        S.guscio(C, 'regno', lambda co: min(co.z - orlo_m(co), (xs * (1.15 + 0.08 * g)) - abs(co.x), gola_m(co)),
                 st_m, (1, 1, 1), seme=(0, 0.5, za + 0.12 * u), liscia=16, bordo=(0.008 * u, 'bordo', bor))
    # stola: dalla nuca sulle spalle, giù davanti fino alle ginocchia, con i talismani in fondo. Dal grado 2 la parte alta sta
    # sotto la mantellina: comincia appena sopra il suo orlo
    lungo_stola = S.z_ginocchio + 0.05 * u - 0.06 * u * g
    largo_stola = (0.07 + 0.008 * g) * u
    orlo_davanti = S.z_ascella + 0.055 * u
    x_stola = max(0.42 * xs, 0.5 * largo_stola + 0.034 * u)         # in mezzo resta posto per il medaglione
    for sx in (-1, 1):
        sup = [_sul_corpo(S, q, 0.05 * u) for q in (Vector((0, 0.3, zc - 0.03 * u)), Vector((sx * 0.25 * xs, 0.2, zc + 0.01 * u)),
                                                     Vector((sx * 0.38 * xs, 0.0, zc + 0.0 * u)), Vector((sx * x_stola, -0.3, zc - 0.12 * u)),
                                                     Vector((sx * x_stola, -0.3, zc - 0.32 * u)), Vector((sx * x_stola, -0.3, zv + 0.04 * u)))]
        if g >= 2:
            z0 = orlo_davanti + 0.09 * u                 # tre centimetri sopra l'orlo vero, che è ad arco
            while z0 > S.z_ascella - 0.1 * u and (S.davanti_a(C, 'regno', sx * x_stola, z0) or Vector((0, 9, 0))).y < S.centro(z0).y:
                z0 -= 0.005 * u
            z0 += 0.035 * u
            sup = [Vector((0, S.centro(z0).y - S.raggio(S.centro(z0), Vector((0, -1, 0)), 0.05 * u, 0.4 * u) - 0.045 * u, z0))] + [q for q in sup[3:] if q.z < z0 - 0.05 * u]
            for q in sup:
                q.x = sx * x_stola                       # cade diritta
        ult = sup[-1]
        z_petto = sup[-2].z
        cv = S.centro(zv - 0.1 * u)
        avanti = S.raggio(cv, S.dir(-90 + sx * 25), 0.05 * u, 0.4 * u) + 0.10 * u

        def sulla_veste(z):
            # due centimetri davanti alla veste vera, che scendendo si allarga
            q = S.davanti_a('mistico_base', 'stoffa', ult.x, z)
            return Vector((ult.x, min(ult.y, cv.y - avanti, q.y - 0.022 * u if q else 9.0), z))
        giu = [sulla_veste(z) for z in (zv - 0.12 * u, zv - 0.24 * u, zv - 0.36 * u, lungo_stola + 0.1 * u, lungo_stola)]
        for i in range(1, len(giu)):                 # scendendo non rientra
            giu[i].y = min(giu[i].y, giu[i - 1].y)
        pts = _raddoppia(_raddoppia(sup + giu, False), False)
        # davanti sta tesa sopra la veste vera (sul busto della donna i pochi punti di prima la lasciavano bucare)
        inizio = next(i for i, q in enumerate(pts) if q.y < S.centro(q.z).y - 0.06 * u)
        for q in pts[inizio:]:
            for lato in (-0.5, -0.25, 0.0, 0.25, 0.5):
                w = S.davanti_a('mistico_base', 'stoffa', q.x + lato * largo_stola, q.z)
                if w:
                    q.y = min(q.y, w.y - 0.012 * u)
        for _ in range(60):
            for i in range(inizio + 1, len(pts) - 1):
                pts[i].y = min(pts[i].y, (pts[i - 1].y + pts[i + 1].y) / 2)
        if g >= 2:
            for q in pts:                                # dov'è coperta dalla mantellina le resta sotto
                for lato in (-0.5, 0.0, 0.5):
                    w = S.davanti_a(C, 'regno', q.x + lato * largo_stola, q.z) if q.z > orlo_davanti - 0.05 * u else None
                    if w and w.y < S.centro(q.z).y:      # (sotto l'orlo il raggio arriva fino alla schiena)
                        q.y = max(q.y, w.y + 0.012 * u)
        N = [S.fuori(q) for q in pts[:inizio]] + [Vector((0, -1, 0))] * (len(pts) - inizio)
        # sotto la vita la stola segue le gambe come la veste; ciò che le è appeso in fondo si muove con lei
        gambe = S.pesi_gambe(zv - 0.06 * u)
        pes = lambda co: S.pesi_in(co) if co.z > zv - 0.06 * u else gambe(co)
        with S.sciolto(lambda co: (zv - 0.11 * u - co.z) * 0.45):          # libera quanto la veste che ha sotto
            S.striscia(C, 'fascia', pts, largo_stola, proietta=False, spessore=0.005 * u, colore=(1, 1, 1), normali=N, pesi=pes)
            fondo = giu[-1] + Vector((0, -0.008 * u, 0))
            pf = gambe(fondo)
            # nodo ornamentale sulla stola all'altezza del petto; più in basso una placca di giada sopra il talismano
            qn = min(pts[inizio:], key=lambda q: abs(q.z - z_petto))
            nodo(S, C, qn + Vector((0, -0.008 * u, 0)), 0.032 * u, Vector((0, -1, 0)), S._rigido(qn), su=SU)
            if g >= 2:
                placca(S, C, 'piastre', GIADA, fondo + Vector((0, -0.004 * u, 0.07 * u)), 0.05 * u, 0.07 * u, (0, -1, 0), SU, pf)
            # talismano di carta appeso
            t0 = fondo + Vector((0, 0, -0.01 * u))
            S.griglia(C, 'carta', [[t0 + Vector((-0.03 * u, 0, -z)), t0 + Vector((0.03 * u, 0, -z))] for z in (0, 0.07 * u, 0.14 * u)], CARTA,
                      pesi=pf, fuori=lambda p: Vector((0, -1, 0)))
            if g >= 3:
                S.gemma(C, 'gemma', fondo + Vector((0, -0.01 * u, 0.02 * u)), 0.02 * u, (0, -1, 0), gem, pesi=pf)
    if g >= 2:
        # talismani alla cintura
        for a in (-20, 20, 160, 200) if g == 2 else (-20, 20, 45, 135, 160, 200):
            c = S.centro(zv - 0.06 * u)
            p = c + S.dir(a) * (S.raggio(c, S.dir(a), 0.05 * u, 0.4 * u) + 0.06 * u)
            d = S.dir(a)
            lat = Vector((-d.y, d.x, 0))
            with S.sciolto(lambda co, z0=p.z: z0 - 0.02 * u - co.z):
                S.griglia(C, 'carta', [[p + lat * -0.025 * u + Vector((0, 0, -z)), p + lat * 0.025 * u + Vector((0, 0, -z))] for z in (0.02 * u, 0.1 * u, 0.17 * u)],
                          CARTA, pesi={'hips': 0.7, 'thigh_L' if d.x > 0 else 'thigh_R': 0.3}, fuori=lambda q, d=d: d)
    if g == 2:
        # pendente di giada sul petto appeso a un cordone, con il nodo sopra
        zp = S.B['chest'].head_local.z + S.B['chest'].length * 0.3
        p, n = _sul_busto(S, zp, -90, 0.075 * u)
        placca(S, C, 'piastre', GIADA, p, 0.07 * u, 0.09 * u, (0, -1, 0.1), SU, {'chest': 1.0}, spessore=0.01)
        avanti = Vector((0, -1, 0))                      # i cordoni partono dall'orlo al collo della mantellina e le stanno sopra
        inizi = []
        for sx in (-1, 1):
            o = Vector((sx * 0.062 * u, S.centro(zc - 0.02 * u).y, zc - 0.02 * u))
            inizi.append(o + avanti * (max(S.ingombro((C,), o, avanti), S.raggio(o, avanti, 0.02 * u, 0.4 * u)) + 0.004 * u))
        cordoni_spalle(S, C, xs, zp + 0.06 * u, 0.06 * u, da=inizi, sopra=(C,))
    if g >= 3:
        spallacci(S, C, 'piastre', GIADA, file=2, lungo=0.30 + 0.06 * (g - 3), stacco=0.085 + 0.01 * g, dente=0.01, apertura=130,
                  orlo=(0.014 * u, 'bordo', ORO), calotta=(0.55, 'bordo', ORO), gemma=gem)
        zp = S.B['chest'].head_local.z + S.B['chest'].length * 0.3
        c = S.centro(zp)
        cen = c + Vector((0, -(S.raggio(c, Vector((0, -1, 0)), 0.05 * u, 0.4 * u) + 0.03 * u), 0))
        _disco(S, C, 'bordo', cen, 0.045 * u, (0, -1, 0.1), ORO, spessore=0.01 * u, pesi={'chest': 1.0})
        S.gemma(C, 'gemma', cen + Vector((0, -0.022 * u, 0)), 0.026 * u, (0, -1, 0.1), gem, pesi={'chest': 1.0})
        for s in 'LR':
            a, b = S.ossa('forearm_' + s)
            S.arto(C, 'bordo', [a, b], 0.86, 0.9, nv=1, na=20, colore=ORO, spessore=0.004 * u, stacco=0.11 * u, rmax=0.12, drappo=0.0,
                   pesi={'forearm_' + s: 1.0})
    if g >= 4:
        # corona d'aureola dietro la testa e talismani sospesi attorno ai fianchi
        h0, h1 = S.ossa('head')
        aureola(S, C, 'bordo', ORO, 0.24 * u, dietro=0.10, z=h0.z + 0.13 * u, spessore=0.012, raggi=12, gemme=gem, osso='head')
        c = S.centro(zv - 0.15 * u)
        for k in range(8):
            a = 360 * (k + 0.5) / 8
            d = S.dir(a)
            p = c + d * (S.raggio(c, d, 0.05 * u, 0.4 * u) + 0.17 * u) + Vector((0, 0, 0.04 * u * math.sin(k * 1.7)))
            lat = Vector((-d.y, d.x, 0))
            S.griglia(C, 'carta', [[p + lat * -0.028 * u + Vector((0, 0, -z)), p + lat * 0.028 * u + Vector((0, 0, -z))] for z in (0, 0.08 * u, 0.16 * u)],
                      CARTA, pesi={'hips': 1.0}, fuori=lambda q, d=d: d)
            S.gemma(C, 'gemma', p + d * 0.004 * u + Vector((0, 0, 0.012 * u)), 0.016 * u, d, gem, pesi={'hips': 1.0})
        # seconda falda corta sopra la veste
        S.falde(C, 'regno', [-90, -30, 30, 90, 150, 210], 52, zv - 0.07 * u, 0.22 * u, apri=0.05 * u, cols=7, gioco=0.075 * u,
                colore=(1, 1, 1), spessore=0.004 * u, coscia=0.7, orlo=(0.022 * u, 'bordo', ORO))


# ====================================================================== copricapi per classe
# Richiesta dell'autore: elmi più piccoli e a tema con la classe. Quattro gradi per classe (`capo_<classe>_e<g>`, g = 1-4
# = `tier` del copricapo): fasce, frontali, diademi e cerchi che lasciano vedere viso e capelli, niente calotte intere.
# Si adattano al cranio CON la capigliatura corta (quella che il client mette sotto ogni copricapo).
GIADA = (0.20, 0.85, 0.55)
RUBINO = (0.95, 0.18, 0.12)
ZAFFIRO = (0.35, 0.60, 1.0)
PT = {'head': 1.0}


class Testa:
    """Misure della testa: raggio attorno all'asse a ogni quota, contro pelle e capelli corti. Angolo «fa» in gradi:
    0 = fronte, ±90 = tempie, 180 = nuca."""

    def __init__(self, S):
        self.S = S
        u = S.u
        bm = S.bm.copy()
        for o in bpy.data.objects:
            if o.type == 'MESH' and o.parent is S.arm and o.name.startswith('capo_capelli_corti'):
                bm.from_mesh(o.data)
        bm.faces.ensure_lookup_table()
        self.bvh = BVHTree.FromBMesh(bm)
        self.pelle = S.bvh
        h = S.B['head'].head_local
        self.z_collo = h.z
        self.z_cima_pelle = max(v.co.z for v in S.corpo.data.vertices)
        alt = self.z_cima_pelle - self.z_collo
        self.zf = self.z_collo + alt * 0.71          # metà fronte
        self.cy = h.y
        d, f = self._r(self.zf, 90, self.pelle), self._r(self.zf, -90, self.pelle)
        self.cy = h.y + (d - f) / 2                   # asse al centro del cranio
        hit = self.bvh.ray_cast(Vector((0, self.cy, self.z_cima_pelle + 1.0)), Vector((0, 0, -1)))[0]
        self.cima = hit if hit else Vector((0, self.cy, self.z_cima_pelle))
        self._cache = {}

    def _r(self, z, ang, bvh):
        a = math.radians(ang)
        dd = Vector((math.cos(a), math.sin(a), 0))
        hit = bvh.ray_cast(Vector((0, self.cy, z)) + dd, -dd)[0]
        u = self.S.u
        r = Vector((hit.x, hit.y - self.cy, 0)).length if hit else 0.09 * u
        return max(0.06 * u, min(0.14 * u, r))

    def r(self, fa, z):
        """Raggio lisciato (orecchie e ciocche non fanno gobbe)."""
        k = (round(fa / 6), round(z * 400))
        if k not in self._cache:
            vals = [self._r(z, k[0] * 6 - 90 + da, self.bvh) for da in (-12, -6, 0, 6, 12)]
            self._cache[k] = max(sum(vals) / len(vals), vals[2])
        a, b = math.floor(fa / 6), math.floor(fa / 6) + 1
        ka, kb = (a, k[1]), (b, k[1])
        for kk in (ka, kb):
            if kk not in self._cache:
                vals = [self._r(z, kk[0] * 6 - 90 + da, self.bvh) for da in (-12, -6, 0, 6, 12)]
                self._cache[kk] = max(sum(vals) / len(vals), vals[2])
        t = fa / 6 - a
        return self._cache[ka] * (1 - t) + self._cache[kb] * t

    def n(self, fa):
        a = math.radians(fa - 90)
        return Vector((math.cos(a), math.sin(a), 0))

    def p(self, fa, z, stacco=0.0):
        return Vector((0, self.cy, z)) + self.n(fa) * (self.r(fa, z) + stacco)

    def z_anello(self, fa, zf, cala):
        """Quota di un cerchio inclinato: zf sulla fronte, zf - cala sulla nuca."""
        return zf - cala * (1 - math.cos(math.radians(fa))) / 2

    def anello(self, zf, cala, stacco, fa0=-180, fa1=180, n=40):
        fas = [fa0 + (fa1 - fa0) * i / (n - (0 if fa1 - fa0 >= 360 else 1)) for i in range(n)]
        return fas, [self.p(fa, self.z_anello(fa, zf, cala), stacco) for fa in fas], [self.n(fa) for fa in fas]


def _fascia_testa(S, T, C, parte, colore, zf, largo, cala=0.03, stacco=0.006, spessore=0.004, fa0=-180, fa1=180, n=40, arco=0.004):
    u = S.u
    fas, P, N = T.anello(zf, cala * u, stacco * u, fa0, fa1, n)
    if fa1 - fa0 >= 360:
        P.append(P[0]); N.append(N[0])
    S.striscia(C, parte, P, largo * u, spessore=spessore * u, colore=colore, pesi=PT, proietta=False, normali=N, arco=arco * u)


def _cerchio_testa(S, T, C, parte, colore, zf, r, cala=0.03, stacco=0.008, lati=6, n=36):
    u = S.u
    fas, P, N = T.anello(zf, cala * u, (stacco + r) * u, -180, 180, n)
    S.tubo(C, parte, P, r * u, colore, lati=lati, pesi=PT, chiuso=True)


def _code(S, T, C, parte, colore, zf, cala, largo=0.03, lungo=0.16, fa=180, apri=0.035, nodo_r=0.016):
    """Nodo dietro (o di lato) con due code che pendono."""
    u = S.u
    b = T.p(fa, T.z_anello(fa, zf, cala * u), 0.012 * u)
    nn = T.n(fa)
    lato = Vector((-nn.y, nn.x, 0))
    S.sfera(C, parte, b, nodo_r * u, colore, pesi=PT, seg=(8, 5), scala=(1.2, 0.8, 1.0))
    for s in (1, -1):
        pts = [b, b + nn * 0.02 * u + lato * s * apri * 0.3 * u + Vector((0, 0, -lungo * 0.4 * u)),
               b + nn * 0.035 * u + lato * s * apri * u + Vector((0, 0, -lungo * u * (1.0 if s > 0 else 0.8)))]
        pts = [pts[0], (pts[0] + pts[1]) / 2, pts[1], (pts[1] + pts[2]) / 2, pts[2]]
        S.striscia(C, parte, pts, [largo * k * u for k in (0.6, 0.85, 1.0, 0.95, 0.85)], spessore=0.003 * u, colore=colore, pesi=PT,
                   proietta=False, normali=[nn] * 5)


def _frontale(S, T, C, parte, colore, zb, alto, mezzo=60, stacco=0.012, spessore=0.004, n=15, cala=0.0, gonfia=0.006):
    """Piastra sulla fronte: arco da -mezzo a +mezzo gradi; alto(fa) = altezza in metri (già × u)."""
    u = S.u
    fas = [-mezzo + 2 * mezzo * i / (n - 1) for i in range(n)]
    righe = []
    for k, (t, g) in enumerate(((0.0, 0.0), (0.5, gonfia), (1.0, 0.0))):
        riga = []
        for fa in fas:
            z0 = T.z_anello(fa, zb, cala * u)
            z = z0 + alto(fa) * t
            riga.append(T.p(fa, z0 + alto(fa) * min(t, 0.6), (stacco + g) * u) + Vector((0, 0, alto(fa) * max(0.0, t - 0.6))) - T.n(fa) * (0.012 * u if t == 1.0 else 0.0))
        righe.append(riga)
    S.griglia(C, parte, righe, colore, spessore=spessore * u, pesi=PT, fuori=lambda p: Vector((p.x, p.y - T.cy, 0.02)))
    return fas


def _involucro(punti):
    """Involucro convesso di punti (x, y), in ordine antiorario."""
    punti = sorted(set(punti))

    def meta(pp):
        o = []
        for q in pp:
            while len(o) > 1 and (o[-1][0] - o[-2][0]) * (q[1] - o[-2][1]) - (o[-1][1] - o[-2][1]) * (q[0] - o[-2][0]) <= 0:
                o.pop()
            o.append(q)
        return o
    return meta(punti)[:-1] + meta(punti[::-1])[:-1]


def _telo_viso(S, z_sotto, z_sopra, nz=24, passo=6):
    """Il raggio di un telo teso sul volto: per ogni quota la figura convessa della pelle (niente labbra, narici, orecchie),
    dal naso al mento la tangente, sotto il mento la stoffa che ricade verso il collo. Ritorna (centro y, r(fa, z))."""
    u = S.u
    cy = S.B['head'].head_local.y
    n = 360 // passo
    zz = [z_sotto + (z_sopra - z_sotto) * k / (nz - 1) for k in range(nz)]
    z_mento = S.B['head'].head_local.z
    # il mento: la quota più bassa dove la pelle davanti sporge ancora parecchio dal collo
    for k in range(60):
        z = z_sopra - 0.14 * u + 0.002 * u * k
        hit = S.bvh.ray_cast(Vector((0, cy - 0.5, z)), Vector((0, 1, 0)))[0]
        if hit and cy - hit.y > 0.062 * u:
            z_mento = z
            break
    R = []
    for z in zz:
        r = []
        for i in range(n):
            a = math.radians(i * passo - 90)
            d = Vector((math.cos(a), math.sin(a), 0))
            if z > z_mento + 0.005 * u:
                hit = S.bvh.ray_cast(Vector((0, cy, z)) + d * 0.18 * u, -d)[0]          # il viso da fuori
            else:
                hit = S.bvh.ray_cast(Vector((0, cy, z)), d)[0]                          # il collo da dentro (fuori ci sono le spalle)
            r.append(min(0.135 * u, (Vector((hit.x, hit.y - cy, 0))).length) if hit else 0.05 * u)
        # le orecchie non contano: fra l'attacco davanti e la nuca si passa dritti
        for lato in (1, -1):
            i0, i1 = round(78 / passo), round(132 / passo)
            for i in range(i0 + 1, i1):
                t = (i - i0) / (i1 - i0)
                r[lato * i] = r[lato * i0] * (1 - t) + r[lato * i1] * t
        if z > z_mento:
            giro = _involucro([(math.cos(math.radians(i * passo - 90)) * r[i], math.sin(math.radians(i * passo - 90)) * r[i]) for i in range(n)])
            for i in range(n):
                a = math.radians(i * passo - 90)
                c, s_ = math.cos(a), math.sin(a)
                for k in range(len(giro)):
                    (x0, y0), (x1, y1) = giro[k], giro[(k + 1) % len(giro)]
                    den = c * (y1 - y0) - s_ * (x1 - x0)
                    if abs(den) < 1e-12:
                        continue
                    t = (x0 * (y1 - y0) - y0 * (x1 - x0)) / den
                    w = (x0 * s_ - y0 * c) / den
                    if t > 0 and -1e-6 <= w <= 1 + 1e-6:
                        r[i] = max(r[i], t)
        R.append(r)
    km = next(k for k in range(nz) if zz[k] > z_mento + 0.012 * u)
    for i in range(n):
        # davanti: tesa dalla punta del naso al mento
        fa = min(i, n - i) * passo
        if fa < 70:
            alto = max(range(km, nz), key=lambda k: R[k][i])
            for k in range(km, alto):
                t = (zz[k] - zz[km]) / max(1e-6, zz[alto] - zz[km])
                R[k][i] = max(R[k][i], R[km][i] * (1 - t) + R[alto][i] * t)
        # sotto il mento la stoffa ricade
        for k in range(km - 1, -1, -1):
            R[k][i] = max(R[k][i], R[k + 1][i] - 0.62 * (zz[k + 1] - zz[k]))
    for _ in range(2):
        Q = [[(R[k][i - 1] + 2 * R[k][i] + R[k][(i + 1) % n]) / 4 for i in range(n)] for k in range(nz)]
        R = [[max((Q[max(0, k - 1)][i] + 2 * Q[k][i] + Q[min(nz - 1, k + 1)][i]) / 4, R[k][i] - 0.004 * u) for i in range(n)] for k in range(nz)]
    # quello che il campionamento ha mancato (la punta del naso): nessun punto della pelle davanti resta fuori dal telo
    for v in S.corpo.data.vertices:
        c = v.co
        if not (z_mento < c.z < z_sopra) or c.y > cy - 0.03 * u or abs(c.x) > 0.09 * u:
            continue
        x = (math.degrees(math.atan2(c.y - cy, c.x)) + 90) % 360 / passo
        y = (c.z - z_sotto) / (z_sopra - z_sotto) * (nz - 1)
        rr = math.hypot(c.x, c.y - cy)
        for k in (int(y), min(nz - 1, int(y) + 1)):
            for i in (int(x) % n, (int(x) + 1) % n):
                R[k][i] = max(R[k][i], rr)

    def raggio(fa, z):
        x = (fa % 360) / passo
        y = _lim((z - z_sotto) / (z_sopra - z_sotto), 0.0, 1.0) * (nz - 1)
        i, k = int(x) % n, min(nz - 2, int(y))
        fx, fy = x - int(x), y - k
        g = lambda kk: R[kk][i] * (1 - fx) + R[kk][(i + 1) % n] * fx
        return g(k) * (1 - fy) + g(k + 1) * fy
    return cy, z_mento, raggio


def _maschera(S, C, parte, stacco=0.006, bordo='fascia'):
    """Mezza maschera di stoffa: un telo teso dal naso agli zigomi, che sotto il mento ricade nel colletto, con le pieghe che
    partono dal naso, un cordoncino lungo l'orlo e i lacci che passano sopra le orecchie."""
    u = S.u
    occhi = next((o for o in bpy.data.objects if o.type == 'MESH' and o.name.startswith('occhi')), None)
    if occhi is not None:
        zo = sum(v.co.z for v in occhi.data.vertices) / len(occhi.data.vertices)
    else:
        zo = S.B['head'].head_local.z + 0.12 * u
    z_sotto = S.z_collo
    cy, z_mento, raggio = _telo_viso(S, z_sotto, zo)

    def z_orlo(fa):
        # sul dorso del naso, giù sotto gli occhi, su verso le tempie
        f = abs(fa)
        punti = [(0, -0.017), (14, -0.021), (28, -0.0285), (48, -0.026), (82, -0.012), (180, -0.012)]
        for (f0, a), (f1, b) in zip(punti, punti[1:]):
            if f <= f1:
                t = (f - f0) / (f1 - f0)
                return zo + (a + (b - a) * t * t * (3 - 2 * t)) * u
    P = lambda fa, z, su=0.0: Vector((0, cy, z)) + Vector((math.cos(math.radians(fa - 90)), math.sin(math.radians(fa - 90)), 0)) * (raggio(fa, z) + su)
    nc, nr = 33, 17
    zn = zo - 0.042 * u               # la punta del naso
    righe = []
    for j in range(nr):
        t = j / (nr - 1)
        # sopra finisce davanti alle orecchie, sotto gira fin dietro il collo
        apre = 150 - 68 * _lim((t - 0.34) / 0.26, 0.0, 1.0) ** 0.8
        riga = []
        for i in range(nc):
            fa = (i / (nc - 1) * 2 - 1) * apre
            basso = z_sotto + 0.016 * u * max(0.0, math.cos(math.radians(fa))) ** 2          # davanti finisce nel colletto
            z = basso + (z_orlo(fa) - basso) * t
            lato = abs(math.radians(fa)) * 0.085 * u
            giu = zn - z
            dist = math.hypot(lato, giu)
            molle = _lim((dist - 0.018 * u) / (0.05 * u), 0.0, 1.0) * _lim((1.0 - t) / 0.22, 0.0, 1.0)
            pieghe = math.sin(math.atan2(giu, lato + 1e-6) * 11.0 + (0.9 if fa > 0 else 0.0)) * 0.0022 * u
            sotto = _lim((z_mento - z) / (0.03 * u), 0.0, 1.0)
            pieghe += math.sin((z_mento - z) / (0.0075 * u) + abs(fa) * 0.03) * 0.0026 * u * sotto * max(0.0, math.cos(math.radians(fa) * 0.8))
            riga.append(P(fa, z, stacco * u + pieghe * molle))
        righe.append(riga)
    cen = Vector((0, cy, zo - 0.05 * u))
    S.griglia(C, parte, righe, (1, 1, 1), spessore=0.003 * u, fuori=lambda p: Vector((p[0] - cen.x, p[1] - cen.y, 0.0)))
    orlo = [P(-82 + 164 * i / 28, z_orlo(-82 + 164 * i / 28), (stacco + 0.0015) * u) for i in range(29)]
    S.tubo(C, bordo, orlo, 0.0026 * u, (1, 1, 1), lati=5, pesi=PT)
    # i lacci: dagli angoli della maschera, sopra le orecchie, fino alla nuca (sotto i capelli)
    for lato in (1, -1):
        pt, nn = [], []
        for k in range(12):
            t = k / 11
            fa = lato * (81 + 99 * t)
            su = math.sin(min(1.0, t / 0.55) * math.pi * 0.5) * 0.040 - max(0.0, t - 0.5) * 0.050
            z = z_orlo(82) - 0.006 * u + su * u
            pt.append(P(fa, min(z, zo - 1e-4), 0.004 * u) + Vector((0, 0, max(0.0, z - zo))))
            nn.append(Vector((pt[-1].x, pt[-1].y - cy, 0)))
        S.striscia(C, parte, pt, 0.011 * u, spessore=0.0025 * u, pesi=PT, proietta=False, normali=nn)


def _pendente(S, T, C, fa, z, lungo, gemma_col, metallo=ORO, nappa_col=None):
    u = S.u
    a = T.p(fa, z, 0.014 * u)
    S.tubo(C, 'bordo', [a, a + Vector((0, 0, -lungo * u))], 0.0025 * u, metallo, lati=4, pesi=PT)
    S.gemma(C, 'gemma', a + Vector((0, 0, -lungo * u)), 0.011 * u, T.n(fa), gemma_col, pesi=PT)
    if nappa_col is not None:
        nappa(S, C, 'cordone', nappa_col, a + Vector((0, 0, -(lungo + 0.012) * u)), 0.07 * u, r=0.011 * u, pesi=PT)


def _guan(S, T, C, metallo, gemma_col=None, alto=0.04, r=0.034, spillone=0.10):
    """Fermacapelli in cima alla testa: piccolo cilindro svasato con uno spillone di traverso."""
    u = S.u
    c = T.cima + Vector((0, 0.03 * u, -0.04 * u))
    righe = []
    for rr, dz in ((1.0, 0.0), (0.82, 0.35), (0.9, 0.8), (1.12, 1.0), (0.9, 1.02)):
        righe.append([c + Vector((math.cos(2 * math.pi * i / 12) * r * rr * u, math.sin(2 * math.pi * i / 12) * r * rr * u * 0.8, dz * alto * u)) for i in range(12)])
    S.griglia(C, 'bordo', righe, metallo, chiusa=True, pesi=PT, fuori=lambda p: Vector((p.x - c.x, p.y - c.y, 0.01)), orli=None)
    m = c + Vector((0, 0, alto * 0.5 * u))
    S.tubo(C, 'bordo', [m - Vector((spillone * u, 0, 0)), m + Vector((spillone * u, 0, 0))], 0.004 * u, metallo, lati=5, pesi=PT)
    for s in (1, -1):
        S.sfera(C, 'bordo', m + Vector((s * spillone * u, 0, 0)), 0.008 * u, metallo, pesi=PT, seg=(6, 4))
    if gemma_col is not None:
        S.gemma(C, 'gemma', c + Vector((0, -r * 0.8 * u, alto * 0.5 * u)), 0.012 * u, (0, -1, 0), gemma_col, pesi=PT)


def copricapo(S, T, classe, g):
    u = S.u
    C = f'{classe}_e{g}'
    zf = T.zf
    AV = Vector((0, -1, 0))
    if classe == 'lama':
        # fascia del guerriero → frontale di ferro → frontale con mezzaluna e guanciali → corona da guerra nera e oro
        if g == 1:
            _fascia_testa(S, T, C, 'regno', (1, 1, 1), zf, 0.034)
            _code(S, T, C, 'regno', (1, 1, 1), zf, 0.03, lungo=0.17)
            placca(S, C, 'piastre', ACCIAIO, T.p(0, zf, 0.011 * u), 0.05 * u, 0.028 * u, AV, SU, PT, spessore=0.005)
            return
        met = {2: ACCIAIO, 3: (0.34, 0.36, 0.40), 4: (0.045, 0.045, 0.055)}[g]
        bo = {2: BRONZO, 3: ORO, 4: ORO}[g]
        mezzo = {2: 62, 3: 84, 4: 92}[g]
        picco = {2: 0.030, 3: 0.040, 4: 0.046}[g]
        alto = lambda fa: (0.034 + picco * max(0.0, 1 - abs(fa) / 34) ** 1.5) * u
        _fascia_testa(S, T, C, 'cuoio', CUOIO, zf, 0.026, fa0=mezzo - 8, fa1=360 - mezzo + 8, n=28)
        fas = _frontale(S, T, C, 'piastre', met, zf - 0.017 * u, alto, mezzo=mezzo, cala=0.03)
        S.tubo(C, 'bordo', [T.p(fa, T.z_anello(fa, zf - 0.019 * u, 0.03 * u), 0.017 * u) for fa in fas], 0.004 * u, bo, lati=5, pesi=PT)
        for fa in (-mezzo + 6, mezzo - 6):
            S.borchia(C, 'bordo', T.p(fa, T.z_anello(fa, zf, 0.03 * u), 0.018 * u), 0.008 * u, T.n(fa), colore=bo, pesi=PT)
        cen = T.p(0, zf + 0.02 * u, 0.02 * u)
        if g == 2:
            S.lama(C, 'bordo', cen, cen + Vector((0, 0.012, 0.085)) * u, 0.022 * u, AV, spessore=0.005 * u, colore=bo, pesi=PT)
        if g >= 3:
            # mezzaluna: due corni corti che si aprono dalla fronte
            for s in (1, -1):
                S.lama(C, 'bordo', cen + Vector((s * 0.008, 0, 0.012)) * u, cen + Vector((s * (0.085 if g == 3 else 0.095), 0.02, 0.062 if g == 3 else 0.075)) * u,
                       0.036 * u, AV, spessore=0.005 * u, colore=bo, pesi=PT, n=6, forma=lambda t: math.sin(math.pi * (0.25 + 0.75 * t)) ** 0.8)
            for s in (1, -1):       # guanciali corti davanti alle orecchie
                fa = s * (mezzo - 10)
                a = T.p(fa, zf - 0.02 * u, 0.014 * u)
                S.lama(C, 'piastre', a, T.p(fa * 0.82, zf - 0.105 * u, 0.012 * u), 0.05 * u, T.n(fa), spessore=0.004 * u, colore=met, pesi=PT, n=5,
                       forma=lambda t: (1 - t * 0.75))
        if g == 3:
            S.gemma(C, 'gemma', cen + Vector((0, -0.004, 0.004)) * u, 0.013 * u, AV, RUBINO, pesi=PT)
        if g == 4:
            S.gemma(C, 'gemma', cen + Vector((0, -0.004, 0.006)) * u, 0.017 * u, AV, RUBINO, pesi=PT, lati=8)
            S.lama(C, 'bordo', cen + Vector((0, 0, 0.02)) * u, cen + Vector((0, 0.03, 0.115)) * u, 0.034 * u, AV, spessore=0.005 * u, colore=bo, pesi=PT, n=6,
                   forma=lambda t: math.sin(math.pi * (0.2 + 0.8 * t)) ** 0.7)
            for s in (1, -1):       # alette di gru alle tempie, rivolte all'indietro
                base = T.p(s * 70, zf + 0.005 * u, 0.016 * u)
                nn = T.n(s * 70)
                for k in range(3):
                    d = Vector((s * 0.02, 0.085 + 0.02 * k, 0.075 - 0.038 * k)) * u
                    S.lama(C, 'bordo', base + Vector((0, 0, -0.012 * k * u)), base + d * (1.15 - 0.12 * k), 0.026 * u, nn, spessore=0.003 * u, colore=bo,
                           pesi=PT, n=5, forma=lambda t: math.sin(math.pi * (0.2 + 0.8 * t)) ** 0.7)
    elif classe == 'ombra':
        # bandana → maschera di stoffa → maschera e placca dentata → maschera, diadema scuro con lama e penne
        if g == 1:
            _fascia_testa(S, T, C, 'stoffa2', (1, 1, 1), zf + 0.004 * u, 0.05, cala=0.035)
            _code(S, T, C, 'stoffa2', (1, 1, 1), zf + 0.004 * u, 0.035, lungo=0.13, fa=150, largo=0.034)
            return
        _maschera(S, C, 'stoffa2', stacco=0.0085 if g == 4 else 0.0072)          # appena sopra quella del completo di grado 4
        if g == 2:
            _fascia_testa(S, T, C, 'regno', (1, 1, 1), zf, 0.022, cala=0.03)
            _code(S, T, C, 'regno', (1, 1, 1), zf, 0.03, lungo=0.20, fa=165, largo=0.022, apri=0.02, nodo_r=0.011)
            return
        met = {3: (0.16, 0.17, 0.20), 4: (0.07, 0.07, 0.085)}[g]
        bo = {3: ARGENTO, 4: (0.62, 0.62, 0.68)}[g]
        _fascia_testa(S, T, C, 'cuoio', (0.05, 0.04, 0.045), zf, 0.026, cala=0.03)
        mezzo = 40 if g == 3 else 58
        alto = lambda fa: (0.03 + 0.014 * max(0.0, 1 - abs(fa) / 22)) * u
        fas = _frontale(S, T, C, 'piastre', met, zf - 0.015 * u, alto, mezzo=mezzo, cala=0.03, n=11)
        cima = [T.p(fa, T.z_anello(fa, zf - 0.015 * u, 0.03 * u) + alto(fa) * 0.6, 0.014 * u) + Vector((0, 0, alto(fa) * 0.4)) for fa in fas[1:-1:2]]
        denti(S, C, 'bordo', bo, cima, (0, 0, 1), 0.022 * u, 0.016 * u, PT, normale=AV)
        if g == 4:
            S.gemma(C, 'gemma', T.p(0, zf + 0.002 * u, 0.02 * u), 0.011 * u, AV, (0.7, 0.25, 1.0), pesi=PT)
            base = T.p(-48, zf + 0.012 * u, 0.016 * u)      # una sola lama, di lato: l'asimmetria dell'Ombra
            S.lama(C, 'bordo', base, base + Vector((-0.03, 0.06, 0.15)) * u, 0.032 * u, T.n(-48), spessore=0.004 * u, colore=bo, pesi=PT, n=6,
                   forma=lambda t: math.sin(math.pi * (0.2 + 0.8 * t)) ** 0.6)
            pb = T.p(105, zf - 0.02 * u, 0.012 * u)
            piume(S, C, pb, Vector((0.25, 0.75, 0.3)), 3, 0.15 * u, PT, fuori=T.n(105))
    elif classe == 'monaco':
        # corda annodata → giro di grani → cerchio d'oro con disco di giada → cerchio doppio con fiamma e sonagli
        if g == 1:
            fas, P, N = T.anello(zf, 0.03 * u, 0.016 * u, -180, 180, 36)
            cordone(S, C, P, 0.009 * u, pesi=PT, chiuso=True)
            b = T.p(180, zf - 0.03 * u, 0.02 * u)
            nodo(S, C, b, 0.028 * u, (0, 1, 0), PT, nappa_lunga=0.09 * u)
            return
        if g == 2:
            fas, P, N = T.anello(zf, 0.03 * u, 0.02 * u, -180, 180, 24)
            for k, p in enumerate(P):
                if k % 6:
                    S.sfera(C, 'grani', p, 0.0145 * u, (0.30, 0.13, 0.05), pesi=PT, seg=(12, 8))
                else:
                    S.sfera(C, 'gemma', p, 0.019 * u, GIADA, pesi=PT, seg=(14, 9))
            return
        _cerchio_testa(S, T, C, 'bordo', ORO, zf, 0.0075, cala=0.03)
        cen = T.p(0, zf, 0.02 * u)
        if g == 3:
            _disco(S, C, 'bordo', cen, 0.026 * u, AV, ORO, spessore=0.006 * u, pesi=PT)
            S.gemma(C, 'gemma', cen + AV * 0.006 * u, 0.015 * u, AV, GIADA, pesi=PT, lati=8, alto=0.4)
        else:
            _cerchio_testa(S, T, C, 'bordo', ORO, zf + 0.02 * u, 0.005, cala=0.03, stacco=0.006)
            for dx, h, w in ((0, 0.105, 0.034), (0.03, 0.065, 0.024), (-0.03, 0.065, 0.024)):     # fiamma a tre lingue
                S.lama(C, 'bordo', cen + Vector((dx, 0, 0.006)) * u, cen + Vector((dx * 1.5, 0.02, h)) * u, w * u, AV, spessore=0.005 * u, colore=ORO,
                       pesi=PT, n=6, forma=lambda t: math.sin(math.pi * (0.22 + 0.78 * t)) ** 0.7)
            S.gemma(C, 'gemma', cen + Vector((0, -0.007, 0.012)) * u, 0.016 * u, AV, (1.0, 0.55, 0.12), pesi=PT, lati=8)
            for s in (1, -1):
                sonaglio(S, C, T.p(s * 80, zf - 0.012 * u, 0.02 * u), 0.011 * u, PT)
    elif classe == 'mistico':
        # nastro con talismano → fermacapelli con spillone → diadema di giada con pendenti → coroncina con stella
        if g == 1:
            _fascia_testa(S, T, C, 'fascia', (1, 1, 1), zf, 0.02, cala=0.03)
            _code(S, T, C, 'fascia', (1, 1, 1), zf, 0.03, lungo=0.20, largo=0.02, apri=0.02, nodo_r=0.01)
            a = T.p(62, zf - 0.012 * u, 0.012 * u)
            nn = T.n(62)
            S.striscia(C, 'carta', [a, a + Vector((0, 0, -0.085 * u)) + nn * 0.006 * u], 0.032 * u, spessore=0.0, colore=(0.93, 0.86, 0.62), pesi=PT,
                       proietta=False, normali=[nn, nn])
            return
        _guan(S, T, C, ARGENTO if g == 2 else ORO, None if g == 2 else (GIADA if g == 3 else ZAFFIRO),
              alto={2: 0.035, 3: 0.04, 4: 0.05}[g], spillone={2: 0.09, 3: 0.10, 4: 0.115}[g])
        if g == 2:
            _fascia_testa(S, T, C, 'regno', (1, 1, 1), zf, 0.016, cala=0.03)
            return
        mezzo = 70 if g == 3 else 86
        fas, P, N = T.anello(zf, 0.03 * u, 0.013 * u, -mezzo, mezzo, 19)
        S.striscia(C, 'bordo', P, [(0.014 + 0.012 * max(0.0, 1 - abs(fa) / 40)) * u for fa in fas], spessore=0.004 * u, colore=ORO, pesi=PT,
                   proietta=False, normali=N, arco=0.003 * u)
        _fascia_testa(S, T, C, 'regno', (1, 1, 1), zf, 0.012, fa0=mezzo - 6, fa1=360 - mezzo + 6, n=26)
        for fa, w in ((0, 0.03), (-32, 0.02), (32, 0.02)):
            placca(S, C, 'gemma', GIADA if g == 3 else ZAFFIRO, T.p(fa, T.z_anello(fa, zf, 0.03 * u), 0.017 * u), w * u, w * 0.8 * u, T.n(fa), SU, PT,
                   spessore=0.005)
        for s in (1, -1):
            _pendente(S, T, C, s * (mezzo - 8), zf - 0.012 * u, 0.055 if g == 3 else 0.07, GIADA if g == 3 else ZAFFIRO,
                      nappa_col=None if g == 3 else (0.55, 0.08, 0.06))
        if g == 4:
            cen = T.p(0, zf + 0.03 * u, 0.02 * u)
            S.gemma(C, 'gemma', cen + Vector((0, 0, 0.03 * u)), 0.017 * u, AV, (0.75, 0.9, 1.0), pesi=PT, lati=8)
            for k in range(8):      # stella a otto raggi attorno alla gemma
                a = math.pi / 4 * k
                d = Vector((math.cos(a), 0.06, math.sin(a)))
                L = (0.058 if k % 2 == 0 else 0.034) * (1.35 if k == 2 else 1.0)
                S.lama(C, 'bordo', cen + Vector((0, 0, 0.03 * u)) + d * 0.012 * u, cen + Vector((0, 0, 0.03 * u)) + d * L * u, 0.016 * u, AV,
                       spessore=0.003 * u, colore=ORO, pesi=PT, n=4, forma=lambda t: 1 - t)
            S.tubo(C, 'bordo', [T.p(0, zf + 0.008 * u, 0.018 * u), cen + Vector((0, 0, 0.02 * u))], 0.004 * u, ORO, lati=5, pesi=PT)


# ====================================================================== abiti delle PNG donne
# Richiesta dell'autore: PNG donne più provocanti. Tre abiti solo per il corpo femminile (`capo_dama_<n>__<parte>`),
# aderenti e scoperti dove il corpo lo permette (il corpo ha dipinti una fascia al petto e uno slip: vanno coperti):
#   0 «abito a spacco»: tubino senza spalline con la schiena nuda e un'apertura a goccia sul ventre, due teli lunghi
#     davanti e dietro (gambe scoperte ai lati fino al fianco), fusciacca del regno, collarino e gioielli;
#   1 «danzatrice»: fascia al petto, ventre nudo, cinta d'oro bassa sui fianchi con due veli stretti, cavigliere e sonagli;
#   2 «guerriera»: corpetto di lamelle laccate, ventre nudo, uno spallaccio, gonnellino corto di lamelle, schinieri e bracciali.
def dama(S, g):
    if not S.donna:
        return
    u = S.u
    C = f'dama_{g}'
    zv, za, zh, zc = S.z_vita, S.z_ascella, S.z_cavallo, S.z_collo
    xs = S.B['upper_arm_L'].head_local.x
    cy = S.B['spine'].head_local.y
    z_seno = za + 0.06 * u                       # sopra la fascia dipinta
    z_slip = S.z_anca + 0.115 * u                # sopra lo slip dipinto
    if g == 0:
        zb = zh - 0.035 * u

        def campo(co):
            f = min(z_seno - co.z, co.z - zb, 1.02 * xs - abs(co.x))
            if co.y < cy:
                # apertura a goccia sul ventre (ombelico in vista)
                tz = (co.z - (zv + 0.035 * u)) / (0.085 * u)
                f = min(f, math.hypot(co.x / (0.05 * u), tz) - 1.0)
            else:
                # schiena nuda fra la fascia in alto e le reni
                if z_slip + 0.05 * u < co.z < zv + 0.12 * u:
                    f = min(f, abs(co.x) - 0.62 * xs)
            return f
        S.guscio(C, 'stoffa', campo, 0.011 * u, (1, 1, 1), seme=(0, -0.5, zv + 0.2 * u), liscia=8, bordo=(0.005 * u, 'bordo', ORO))
        lungo = (S.z_anca + 0.03 * u) - (S.z_caviglia + 0.09 * u)
        S.falde(C, 'stoffa', [-90, 90], 78, S.z_anca + 0.03 * u, lungo, apri=0.05 * u, cols=7, gioco=0.022 * u, colore=(1, 1, 1),
                spessore=0.003 * u, coscia=0.55, orlo=(0.03 * u, 'fascia', (1, 1, 1)))
        cintura(S, C, 'regno', (1, 1, 1), S.z_anca + 0.05 * u, alto=0.05, stacco=0.022, fibbia=('bordo', ORO, 0.026), gemma=(0.9, 0.15, 0.2))
        c = S.centro(S.z_anca + 0.04 * u)
        r = S.raggio(c, S.dir(-20), 0.05 * u, 0.4 * u) + 0.03 * u
        nodo(S, C, c + S.dir(-20) * r, 0.03 * u, S.dir(-20), {'hips': 1.0}, nappa_lunga=0.16 * u)
        collana(S, C, 'grani', ORO, 0.007 * u, 0.05 * u, centro=(0.014 * u, 'gemma', (0.2, 0.9, 0.6)))
        bracciale(S, C, 'bordo', ORO, 0.78, 0.9, stacco=0.012, spessore=0.004)
    elif g == 1:
        zp = zv + 0.15 * u
        S.guscio(C, 'stoffa', lambda co: min(co.z - zp, z_seno - co.z, 1.02 * xs - abs(co.x)), 0.014 * u, (1, 1, 1),
                 seme=(0, -0.5, zp + 0.06 * u), liscia=10, bordo=(0.006 * u, 'bordo', ORO))
        S.guscio(C, 'stoffa2', lambda co: min(z_slip - co.z, co.z - (zh - 0.03 * u), 1.05 * xs - abs(co.x)), 0.01 * u, (1, 1, 1),
                 seme=(0, -0.5, S.z_anca), liscia=6)
        cintura(S, C, 'bordo', ORO, z_slip - 0.015 * u, alto=0.035, stacco=0.016, fibbia=('bordo', ORO, 0.03), gemma=(0.9, 0.15, 0.2))
        lungo = z_slip - (S.z_caviglia + 0.06 * u)
        S.falde(C, 'stoffa', [-90, 90], 40, z_slip - 0.02 * u, lungo, apri=0.04 * u, cols=5, gioco=0.02 * u, colore=(1, 1, 1),
                spessore=0.002 * u, coscia=0.5, orlo=(0.025 * u, 'bordo', ORO))
        c = S.centro(z_slip - 0.04 * u)
        for a in (-150, -30, 30, 150):
            r = S.raggio(c, S.dir(a), 0.05 * u, 0.4 * u) + 0.02 * u
            sonaglio(S, C, c + S.dir(a) * r, 0.012 * u, {'hips': 1.0})
        collana(S, C, 'grani', ORO, 0.009 * u, 0.09 * u, centro=(0.016 * u, 'gemma', (0.9, 0.15, 0.2)))
        bracciale(S, C, 'bordo', ORO, 0.72, 0.9, stacco=0.012, spessore=0.004)
        schiniere(S, C, 'bordo', ORO, 0.86, 0.95, stacco=0.012, spessore=0.004)
    else:
        zp = zv + 0.13 * u
        S.guscio(C, 'lamelle', lambda co: min(co.z - zp, z_seno + 0.01 * u - co.z, 1.02 * xs - abs(co.x)), 0.022 * u, (0.5, 0.06, 0.05),
                 seme=(0, -0.5, zp + 0.06 * u), liscia=12, bordo=(0.007 * u, 'bordo', ORO))
        S.guscio(C, 'cuoio', lambda co: min(z_slip - co.z, co.z - (zh - 0.03 * u), 1.05 * xs - abs(co.x)), 0.01 * u, CUOIO,
                 seme=(0, -0.5, S.z_anca), liscia=6)
        cintura(S, C, 'cuoio', CUOIO, z_slip - 0.01 * u, alto=0.05, stacco=0.02, fibbia=('bordo', ORO, 0.03))
        S.falde(C, 'lamelle', [-90, 90, 0, 180], 46, z_slip - 0.03 * u, 0.2 * u, apri=0.03 * u, cols=5, file=2, dente=0.008 * u,
                gioco=0.025 * u, colore=(0.5, 0.06, 0.05), spessore=0.004 * u, coscia=0.6, orlo=(0.016 * u, 'bordo', ORO))
        spallacci(S, C, 'lamelle', (0.5, 0.06, 0.05), file=2, lungo=0.3, stacco=0.028, lati='L', orlo=(0.012 * u, 'bordo', ORO))
        bracciale(S, C, 'piastre', ACCIAIO, 0.3, 0.9, stacco=0.016, bordo=('bordo', ORO))
        schiniere(S, C, 'piastre', ACCIAIO, 0.12, 0.95, stacco=0.02, ginocchiera=0.05, bordo=('bordo', ORO))



# ====================================================================== chioma lunga (corpo femminile)
# Il «lungo» del pacchetto è un caschetto con la fronte scoperta (bocciato dall'autore: «fronte troppo alta, taglio brutto,
# falla con i capelli lunghi»). Chioma fatta qui: calotta con l'attaccatura bassa, frangia, ciocche lunghe sulla schiena
# fino a metà dorso e due ciocche davanti alle spalle. Pesi dal corpo: segue testa, collo e busto (niente fisica).
def _curva(punti, m):
    """Curva liscia (Catmull-Rom) per i punti dati, campionata in m punti."""
    P = [Vector(p) for p in punti]
    P = [P[0] + (P[0] - P[1])] + P + [P[-1] + (P[-1] - P[-2])]
    out = []
    seg = len(P) - 3
    for i in range(m):
        s = i / (m - 1) * seg
        k = min(int(s), seg - 1)
        t = s - k
        p0, p1, p2, p3 = P[k], P[k + 1], P[k + 2], P[k + 3]
        out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    return out


def chioma(S, T):
    u = S.u
    C = 'capelli_chioma'
    col = (0.85, 0.85, 0.85)
    alt = T.z_cima_pelle - T.z_collo
    zt = T.z_cima_pelle + 0.014 * u
    z_fronte = T.z_collo + alt * 0.675          # attaccatura bassa: poco sopra le sopracciglia
    z_nuca = T.z_collo + alt * 0.27
    zc = T.z_collo + alt * 0.62                 # quota del raggio massimo del cranio
    asse = lambda z: Vector((0, T.cy, z))

    def rp(fa, z):
        vals = [T._r(min(z, T.z_cima_pelle - 0.004 * u), fa - 90 + da, T.pelle) for da in (-10, 0, 10)]
        return max(sum(vals) / 3, vals[1])

    def z_orlo(fa):
        a = abs((fa + 180) % 360 - 180)
        t = _lim((a - 50) / 55, 0, 1)
        t = t * t * (3 - 2 * t)
        return z_fronte + (z_nuca - z_fronte) * t

    def cal(fa, t, extra=0.0):
        """Punto della calotta: t = 0 in cima, 1 sull'orlo. Verso l'attaccatura della fronte si posa sulla pelle (con lo
        stesso spessore dappertutto la frangia sporgeva come una visiera)."""
        a = abs((fa + 180) % 360 - 180)
        z = zt - (zt - z_orlo(fa)) * t
        r = rp(fa, z) + (0.016 - 0.010 * _lim((100 - a) / 40, 0, 1) * _lim((t - 0.40) / 0.45, 0, 1)) * u
        if z > zc:
            r = min(r, (rp(fa, zc) + 0.016 * u) * math.sqrt(max(1e-6, 1 - ((z - zc) / (zt - zc)) ** 2)))
        return asse(z) + T.n(fa) * (r + extra)

    ns = 30
    righe = [[cal(360 * i / ns - 180, t) for i in range(ns)] for t in (0.0, 0.012, 0.05, 0.14, 0.3, 0.46, 0.62, 0.78, 0.9, 1.0)]
    S.griglia(C, 'ciocche', righe, col, chiusa=True, pesi=PT, fuori=lambda p: p - asse(zc), orli=None)

    def ciocca(punti, larghezze, normale, m=12, spess=0.005, arco=0.007):
        P = _curva(punti, m)
        L = []
        nl = len(larghezze) - 1
        for i in range(m):
            s = i / (m - 1) * nl
            k = min(int(s), nl - 1)
            L.append((larghezze[k] + (larghezze[k + 1] - larghezze[k]) * (s - k)) * u)
        N = [normale(p) for p in P]
        with S.sciolto(lambda co: (T.z_collo - 0.02 * u - co.z) * 0.9):          # sotto la nuca i capelli sono sciolti
            S.striscia(C, 'ciocche', P, L, spessore=spess * u, colore=col, pesi='corpo', proietta=False, normali=N, arco=arco * u)

    def n_testa(p):
        d = Vector((p.x, p.y - T.cy, 0))
        return d.normalized() if d.length > 1e-4 else Vector((0, 1, 0))

    def dietro(x, z):
        hit = S.bvh.ray_cast(Vector((x, 2.0, z)), Vector((0, -1, 0)))[0]
        return hit.y if hit else T.cy + 0.08 * u

    def davanti(x, z):
        hit = S.bvh.ray_cast(Vector((x, -2.0, z)), Vector((0, 1, 0)))[0]
        return hit.y if hit else T.cy - 0.08 * u

    za = S.z_ascella

    def verso(davanti_):
        """Normale di una ciocca lunga: quella della testa in alto, quella della schiena (o del petto) sotto il collo, senza scatti."""
        def f(p):
            k = _lim((p.z - (T.z_collo - 0.05 * u)) / (0.12 * u), 0, 1)
            k = k * k * (3 - 2 * k)
            giu = Vector((p.x * 1.2, -1, 0)) if davanti_ else Vector((p.x * 1.6, 1, 0))
            return (n_testa(p) * k + giu.normalized() * (1 - k)).normalized()
        return f

    # ciocche lunghe sulla schiena: due strati sfalsati, più lunghe al centro. Nascono strette DENTRO la calotta (con un
    # attacco largo si vedeva uno scalino tutto attorno alla testa); dal punto più largo della testa cadono a piombo, senza
    # seguire la rientranza del collo (come `_sulla_schiena` in capigliature.py)
    for strato, (n, lato, lungo, fuori) in enumerate(((9, 0.118, 0.20, 0.010), (8, 0.100, 0.13, 0.022))):
        for k in range(n):
            f = (k + 0.5) / n * 2 - 1                    # -1 … 1 da un lato all'altro
            fa = 180 - f * (92 - 8 * strato)
            x = f * lato * u
            z_fine = za - (lungo + 0.06 * (1 - f * f) + 0.02 * ((k * 7) % 3)) * u
            q0, q1 = cal(fa * 0.98 + 3.6, 0.12, -0.004 * u), cal(fa, 0.36, (0.001 + fuori * 0.12) * u)
            q2, q3 = cal(fa, 0.68, (0.003 + fuori * 0.42) * u), cal(fa, 0.96, (0.005 + fuori * 0.7) * u)
            zn = T.z_collo - 0.012 * u
            yn = 0.74 * q3.y + 0.26 * (dietro(0, zn) + (0.030 + fuori) * u) - 0.020 * u * f * f
            q4 = Vector((q3.x * 0.97, max(yn, dietro(q3.x * 0.5, zn) + 0.012 * u), zn))
            pts = [q0, q1, q2, q3, q4]
            for zz, st in ((S.z_spalla - 0.01 * u, 1.0), ((S.z_spalla + z_fine) / 2, 0.9), (z_fine, 0.55)):
                pts.append(Vector((x * (1.0 if st > 0.6 else 0.86), dietro(x, zz) + (0.018 + fuori) * st * u, zz)))
            ciocca(pts, [0.006, 0.036, 0.056, 0.060, 0.058, 0.052, 0.036, 0.003], verso(False), m=17, spess=0.0)
    # ciocche sottili sopra gli altri due strati: rompono i bordi dritti di quelle larghe
    for k in range(9):
        f = (k + 0.5) / 9 * 2 - 1
        fa = 180 - f * 86 + (k * 5) % 7 - 3
        x = (f * 0.108 + 0.006 * ((k * 3) % 5 - 2)) * u
        z_fine = za - (0.09 + 0.07 * ((k * 4) % 5) / 4) * u
        q1, q2, q3 = cal(fa, 0.16, -0.003 * u), cal(fa, 0.60, 0.015 * u), cal(fa, 0.96, 0.024 * u)
        zn = T.z_collo - 0.012 * u
        yn = 0.74 * q3.y + 0.26 * (dietro(0, zn) + 0.055 * u) - 0.020 * u * f * f
        pts = [q1, q2, q3, Vector((q3.x * 0.97, max(yn, dietro(q3.x * 0.5, zn) + 0.018 * u), zn))]
        for zz, st in ((S.z_spalla - 0.01 * u, 1.0), ((S.z_spalla + z_fine) / 2, 0.92), (z_fine, 0.72)):
            pts.append(Vector((x * (1.0 if st > 0.8 else 0.9), dietro(x, zz) + 0.047 * st * u, zz)))
        ciocca(pts, [0.004, 0.024, 0.026, 0.024, 0.022, 0.016, 0.002], verso(False), m=16, spess=0.0, arco=0.005)
    # davanti alle spalle, lungo il viso fin sopra il petto: quattro ciocche per lato, accostate alla tempia e all'orecchio
    for s in (1, -1):
        for fa, xx, su, giu, larga in ((62, 0.080, 0.005, 0.158, 0.020), (72, 0.090, 0.011, 0.118, 0.030), (84, 0.101, 0.007, 0.142, 0.034),
                                       (97, 0.114, 0.012, 0.126, 0.036)):
            fa, xx = s * fa, s * xx * u
            z1 = S.z_spalla + 0.03 * u
            z2 = min(za + giu * u, z1 - 0.03 * u)          # si fermano alla clavicola, sopra l'orlo delle vesti
            yv = cal(fa, 1.0, su * u)
            pts = [cal(fa * 0.94, 0.22, -0.004 * u), cal(fa * 0.98, 0.62, (su * 0.6 + 0.002) * u), yv,
                   Vector((xx * 0.96, 0.62 * yv.y + 0.38 * (davanti(xx * 0.8, z1) - 0.018 * u), T.z_collo + 0.01 * u)),
                   Vector((xx, davanti(xx, z1) - (0.022 + su) * u, z1)), Vector((xx * 0.95, davanti(xx * 0.95, z2) - (0.022 + su) * u, z2))]
            ciocca(pts, [0.005, larga, larga * 1.12, larga, larga * 0.8, 0.002], verso(True), m=16, spess=0.0, arco=0.006)
    # una ciocca che cade dritta dietro l'orecchio: riempie lo spicchio fra quelle che vanno avanti e quelle che vanno dietro (di tre
    # quarti ci si vedeva dentro, una fessura scura nei capelli chiari)
    for s in (1, -1):
        for fa, larga in ((94, 0.034), (104, 0.044)):
            yv = cal(s * fa, 1.0, 0.003 * u)
            giu = Vector((yv.x * 0.96, yv.y + 0.006 * u, T.z_collo + 0.005 * u))
            fine = Vector((yv.x * 1.02, yv.y + 0.012 * u, S.z_spalla + 0.022 * u))
            ciocca([cal(s * fa * 0.97, 0.26, -0.004 * u), cal(s * fa, 0.64, 0.002 * u), yv, giu, fine],
                   [0.006, larga, larga * 1.15, larga * 0.95, 0.004], n_testa, m=12, spess=0.0, arco=0.005)
    # e qualche filo sciolto sopra, più sottile: senza, di profilo i lati erano un foglio liscio
    for s in (1, -1):
        for fa, xx, su, giu, larga in ((58, 0.074, 0.013, 0.150, 0.009), (78, 0.094, 0.018, 0.172, 0.012), (91, 0.108, 0.019, 0.118, 0.012)):
            fa, xx = s * fa, s * xx * u
            z1 = S.z_spalla + 0.03 * u
            z2 = min(za + giu * u, z1 - 0.035 * u)
            yv = cal(fa, 1.0, su * u)
            pts = [cal(fa * 0.9, 0.16, -0.003 * u), cal(fa * 0.96, 0.60, su * 0.8 * u), yv,
                   Vector((xx * 0.98, 0.62 * yv.y + 0.38 * (davanti(xx * 0.8, z1) - 0.018 * u), T.z_collo + 0.01 * u)),
                   Vector((xx, davanti(xx, z1) - (0.022 + su) * u, z1)), Vector((xx * 0.92, davanti(xx * 0.92, z2) - (0.022 + su) * u, z2))]
            ciocca(pts, [0.003, larga, larga, larga, larga * 0.7, 0.001], verso(True), m=16, spess=0.0, arco=0.003)
    # frangia: tre strati di ciocche sottili pettinate di lato, posate sulla fronte. Nascono a quote diverse vicino alla cima
    # (partendo tutte alla stessa si vedeva un coperchio) e si assottigliano presto: le punte sono fili lunghi, non smerli
    for strato, (n, largo, corta) in enumerate(((12, 0.024, 0.000), (11, 0.021, 0.005), (8, 0.013, -0.003))):
        for k in range(n):
            f = (k + 0.5) / n * 2 - 1
            fa = f * (64 - 3 * strato) + (k * 7 + strato * 3) % 5 - 2
            su = (0.002 + 0.0035 * strato) * u
            giu = (0.008 + 0.022 * ((k * 5 + strato * 2) % 7) / 6 + 0.012 * f * f - corta) * u
            larga = largo * (0.82 + 0.36 * ((k * 3 + strato) % 4) / 3)
            t0 = 0.05 + 0.13 * ((k * 4 + strato * 3) % 5) / 4
            z = z_orlo(fa) - giu
            zm = z_orlo(fa) - giu * 0.45 + 0.010 * u
            pts = [cal(fa - 20, t0, -0.004 * u), cal(fa - 15, 0.34, su * 0.7), cal(fa - 10, 0.58, su + 0.002 * u), cal(fa - 5, 0.82, su + 0.004 * u),
                   asse(zm) + T.n(fa) * (rp(fa, zm) + 0.010 * u + su), asse(z) + T.n(fa + 5) * (rp(fa + 5, z) + 0.005 * u + su)]
            ciocca(pts, [0.003, larga * 0.8, larga, larga * 0.92, larga * 0.55, 0.0012], n_testa, m=14, spess=0.0, arco=0.004)


# ======================= stile «tenebra»: completi dark fantasy (ramo prova-dark-fantasy) =======================
# Un completo e un copricapo per classe, capi `<classe>_t` e `<classe>_te`, costruiti con gli stessi strumenti degli
# altri. Figure di genere (cavaliere nero, sicario incappucciato, pellegrino, veggente bendata), niente di copiato.
# I colori qui sono quelli di ripiego: il gioco li dà per parte (Tenebra.colori in godot/script/tenebra.gd).
FERRO_N = (0.075, 0.08, 0.10)
BRUNITO = (0.17, 0.18, 0.21)
CUOIO_N = (0.05, 0.04, 0.035)
OSSO_T = (0.52, 0.48, 0.40)
ARGENTO_T = (0.45, 0.5, 0.6)
BRACE = (1.0, 0.25, 0.1)


def mantello_lacero(S, C, parte, colore, z_fondo, largo=110, stacco=0.07, cols=21, strappo=0.22, seme=3):
    """Mantello dietro le spalle con l'orlo a brandelli: ogni colonna finisce a una quota sua, a denti irregolari."""
    u = S.u
    zt = S.z_collo - 0.03 * u
    angoli = [90 - largo / 2 + largo * i / (cols - 1) for i in range(cols)]
    fondi = []
    for i in range(cols):
        dente = abs(((i * 0.37 + seme * 0.13) % 1.0) - 0.5) * 2
        rotto = 0.55 + 0.45 * abs(math.sin(i * 12.9898 + seme * 78.233))
        fondi.append(z_fondo + strappo * u * (0.12 + 0.88 * dente * rotto))
    n = max(5, int((zt - z_fondo) / (0.05 * u)))
    Z = [[zt - (zt - f) * k / n for f in fondi] for k in range(n + 1)]
    righe = _tela(S, C, angoli, Z, stacco)
    pesi = _pesi_mantello(S, zt, min(fondi))
    with S.sciolto(lambda co: zt - 0.10 * u - co.z):
        S.griglia(C, parte, righe, colore, spessore=0.006 * u, pesi=pesi)


def _raggio_elmo(T, stacco, becco=0.0):
    """Raggio di un guscio attorno alla testa: mai più stretto del cranio (il volto e il collo restano dentro)."""
    u = T.S.u
    z0 = T.zf + 0.02 * u
    z_naso = T.zf - 0.09 * u

    def raggio(fa, z):
        base = max(T.r(fa, min(z, z0)), T.r(fa, T.zf) * 0.95) + stacco
        if becco:
            base += becco * max(0.0, math.cos(math.radians(fa))) ** 3 * math.exp(-((z - z_naso) / (0.06 * u)) ** 2)
        return base
    return raggio


def _calotta(S, T, C, parte, colore, raggio, z0, zt, indietro=0.0, aguzza=False, na=28, avanti=0.0):
    """Cupola chiusa da z0 alla cima zt. aguzza: profilo a punta invece che tondo; indietro: la cima piega verso la
    nuca; avanti: l'orlo sporge sulla fronte (cappucci)."""
    u = S.u
    fas = [-180 + 360 * i / na for i in range(na)]
    righe = []
    nd = 8
    for k in range(nd + 1):
        t = k / nd * 0.985
        z = z0 + (zt - z0) * t
        sc = (1 - t ** 1.25) ** 0.8 if aguzza else (1 - t * t) ** 0.5
        riga = []
        for fa in fas:
            r = raggio(fa, z0) + avanti * max(0.0, math.cos(math.radians(fa))) ** 2 * (1 - t)
            riga.append(Vector((0, T.cy + indietro * t * t, z)) + T.n(fa) * r * sc)
        righe.append(riga)
    cen = Vector((0, T.cy, T.zf))
    S.griglia(C, parte, righe, colore, chiusa=True, spessore=0.006 * u, pesi=PT, fuori=lambda p: (Vector(p) - cen).normalized())
    return Vector((0, T.cy + indietro * 0.97, zt))


def _elmo_chiuso(S, T, C, parte, colore, stacco, punta=0.0, becco=0.0, na=28):
    """Elmo che chiude tutta la testa, dal collo alla cima; ritorna (raggio(fa, z), cima)."""
    u = S.u
    raggio = _raggio_elmo(T, stacco, becco)
    z0 = T.zf + 0.02 * u
    zb = T.z_collo + 0.012 * u
    fas = [-180 + 360 * i / na for i in range(na)]
    righe = []
    for k in range(8):
        z = zb + (z0 - zb) * k / 7
        righe.append([Vector((0, T.cy, z)) + T.n(fa) * raggio(fa, z) for fa in fas])
    cen = Vector((0, T.cy, T.zf))
    S.griglia(C, parte, righe, colore, chiusa=True, spessore=0.006 * u, pesi=PT, fuori=lambda p: (Vector(p) - cen).normalized())
    cima = _calotta(S, T, C, parte, colore, raggio, z0, T.cima.z + stacco + punta, aguzza=punta > 0.05 * u, na=na)
    return raggio, cima


def _cappuccio(S, T, C, parte, colore, stacco, punta=0.05, indietro=0.05, mezzo=50, cade=0.07):
    """Cappuccio aperto sul volto: calotta che sporge sulla fronte, fianchi e nuca che scendono e si allargano sulle spalle."""
    u = S.u
    base = _raggio_elmo(T, stacco)
    z0 = T.zf + 0.035 * u
    zb = T.z_collo - 0.03 * u

    def raggio(fa, z):
        giu = max(0.0, (T.zf - 0.10 * u - z) / (0.13 * u))
        return base(fa, z) + cade * giu ** 1.3
    na = 22
    fas = [mezzo + (360 - 2 * mezzo) * i / (na - 1) for i in range(na)]
    righe = []
    for k in range(8):
        z = zb + (z0 - zb) * k / 7
        righe.append([Vector((0, T.cy, z)) + T.n(fa) * raggio(fa, z) for fa in fas])
    cen = Vector((0, T.cy, T.zf))
    S.griglia(C, parte, righe, colore, spessore=0.005 * u, pesi=PT, fuori=lambda p: (Vector(p) - cen).normalized())
    return _calotta(S, T, C, parte, colore, raggio, z0, T.cima.z + stacco + punta, indietro=indietro, aguzza=punta > 0.08 * u,
                    avanti=0.03 * u)


def _occhi_accesi(S, T, C, z, colore, apri=17, r=0.009):
    for s in (1, -1):
        S.gemma(C, 'gemma', T.p(s * apri, z, 0.003 * S.u), r * S.u, T.n(s * apri), colore, pesi=PT, accesa=True)


def tenebra(S, T, classe):
    """Il completo dark fantasy della classe (capo `<classe>_t`) e il suo copricapo (`<classe>_te`)."""
    u = S.u
    C = f'{classe}_t'
    E = f'{classe}_te'
    zv = S.z_vita
    AV = Vector((0, -1, 0))
    z_occhi = T.zf - 0.052 * u
    zp = S.B['chest'].head_local.z + S.B['chest'].length * 0.42
    if classe == 'lama':
        # cavaliere dell'eclissi: piastre nere, spallaccio sinistro enorme con tre lame, gorgiera alta, mantello a brandelli
        corazza(S, C, 'piastre', FERRO_N, zv - 0.10 * u, file=5, dente=0.016, stacco=0.042, scollo=0.05)
        spallacci(S, C, 'piastre', FERRO_N, file=5, lungo=0.74, stacco=0.055, dente=0.02, apertura=175, gonfia=0.035,
                  orlo=(0.024 * u, 'bordo', BRUNITO), calotta=(0.78, 'piastre', FERRO_N), lati='L')
        spallacci(S, C, 'piastre', FERRO_N, file=3, lungo=0.5, stacco=0.04, dente=0.016, apertura=160, gonfia=0.015,
                  orlo=(0.024 * u, 'bordo', BRUNITO), lati='R')
        a, b = S.ossa('upper_arm_L')
        sx = 1 if a.x > 0 else -1
        for k in range(3):
            base = a + Vector((sx * (0.02 + 0.055 * k), 0.0, 0.10 - 0.012 * k)) * u
            S.lama(C, 'bordo', base, base + Vector((sx * (0.09 + 0.03 * k), 0.03 * (k - 1), 0.19 - 0.035 * k)) * u, 0.05 * u, AV,
                   spessore=0.008 * u, colore=BRUNITO, n=5)
        z_cint = zv - 0.08 * u
        cintura(S, C, 'cuoio', CUOIO_N, z_cint, alto=0.09, stacco=0.07, fibbia=('bordo', BRUNITO, 0.06))
        centri = [-90 + 360 / 6 * (k + 0.5) for k in range(6)]
        S.falde(C, 'piastre', centri, 52, zv - 0.09 * u, 0.5 * u, apri=0.12 * u, file=5, dente=0.012 * u, cols=5,
                gioco=0.05 * u, colore=FERRO_N, spessore=0.005 * u, orlo=(0.022 * u, 'bordo', BRUNITO))
        sottoveste(S, C, 'stoffa2', [c + 30 for c in centri], 40, zv - 0.09 * u, 0.6 * u, gioco=0.035)
        bracciale(S, C, 'piastre', FERRO_N, 0.3, 0.94, stacco=0.022, file=3, bordo=('bordo', BRUNITO))
        schiniere(S, C, 'piastre', FERRO_N, 0.06, 0.66, stacco=0.036, file=3, ginocchiera=0.08, bordo=('bordo', BRUNITO))
        na, nb = S.ossa('neck')
        S.arto(C, 'piastre', [na - (nb - na) * 0.6, nb], 0.0, 0.6, na=24, morbido=True, colore=FERRO_N,
               livelli=[(0.0, 0.0), (0.25, 0.006 * u), (0.6, 0.03 * u)], stacco=0.034 * u, spessore=0.006 * u, rmax=0.2,
               pesi={'chest': 0.6, 'neck': 0.4})
        p, n = _sul_busto(S, zp, -90, 0.062 * u)
        S.gemma(C, 'gemma', p, 0.03 * u, (0, -1, 0.1), BRACE, pesi={'chest': 1.0})
        mantello_lacero(S, C, 'stoffa', (1, 1, 1), S.z_ginocchio - 0.14 * u, largo=120, stacco=0.085 * u, strappo=0.32, seme=3)
        # elmo chiuso a becco: feritoia accesa, pinna sulla cima, due corna piegate all'indietro
        rag, cima = _elmo_chiuso(S, T, E, 'piastre', FERRO_N, 0.02 * u, punta=0.03 * u, becco=0.032 * u)
        for s in (1, -1):
            for k in range(3):
                fa0, fa1 = s * 14 * k, s * 14 * (k + 1)
                pa = Vector((0, T.cy, z_occhi)) + T.n(fa0) * (rag(fa0, z_occhi) + 0.004 * u)
                pb = Vector((0, T.cy, z_occhi + 0.004 * u * (k + 1))) + T.n(fa1) * (rag(fa1, z_occhi) + 0.004 * u)
                S.lama(E, 'gemma', pa, pb, 0.017 * u, T.n((fa0 + fa1) / 2), spessore=0.003 * u, colore=BRACE, pesi=PT, n=3,
                       forma=lambda t: 1.0)
        S.lama(E, 'bordo', Vector((0, T.cy - 0.08 * u, T.cima.z + 0.005 * u)), Vector((0, T.cy + 0.14 * u, T.cima.z + 0.16 * u)),
               0.13 * u, (1, 0, 0), spessore=0.006 * u, colore=BRUNITO, pesi=PT, n=7,
               forma=lambda t: math.sin(math.pi * (0.12 + 0.82 * t)) ** 0.8)
        for s in (1, -1):
            zc = T.zf + 0.035 * u
            base = Vector((0, T.cy, zc)) + T.n(s * 82) * (rag(s * 82, zc) - 0.004 * u)
            S.lama(E, 'bordo', base, base + Vector((s * 0.12, 0.11, 0.13)) * u, 0.06 * u, AV, spessore=0.009 * u, colore=BRUNITO,
                   pesi=PT, n=6, forma=lambda t: (1 - t) ** 0.6)
        return
    if classe == 'ombra':
        # sicario: gilet di cuoio nero, due cinghie a croce, uno spallaccio dentato, lame sugli avambracci, mantellina lacera
        corazza(S, C, 'cuoio', CUOIO_N, zv - 0.06 * u, file=1, stacco=0.03, scollo=0.14)
        spallacci(S, C, 'piastre', FERRO_N, file=3, lungo=0.46, stacco=0.04, dente=0.016, apertura=160, lati='L',
                  orlo=(0.02 * u, 'bordo', BRUNITO))
        bandoliera(S, C, 'cuoio', CUOIO_N, da_destra=True, stacco=0.05)
        bandoliera(S, C, 'cuoio', CUOIO_N, da_destra=False, stacco=0.058)
        cintura(S, C, 'cuoio', CUOIO_N, zv - 0.07 * u, alto=0.07, stacco=0.048, fibbia=('bordo', BRUNITO, 0.04))
        bracciale(S, C, 'piastre', FERRO_N, 0.35, 0.92, stacco=0.018, file=3)
        for s in 'LR':
            a, b = S.ossa('forearm_' + s)
            d = b - a
            su = Vector((0, 0, 0.05 * u))
            S.lama(C, 'bordo', a + d * 0.3 + su, a + d * 1.22 + su * 1.2, 0.055 * u, (0, 0, 1), spessore=0.006 * u, colore=BRUNITO, n=5,
                   forma=lambda t: (1 - t) ** 0.5)
        schiniere(S, C, 'cuoio', CUOIO_N, 0.05, 0.6, stacco=0.024, file=1)
        mantello_lacero(S, C, 'stoffa', (1, 1, 1), zv - 0.02 * u, largo=104, stacco=0.055 * u, strappo=0.26, seme=5)
        _cappuccio(S, T, E, 'stoffa', (1, 1, 1), 0.02 * u, punta=0.03 * u, indietro=0.07 * u)
        _maschera(S, E, 'fascia')
        _occhi_accesi(S, T, E, z_occhi, BRACE)
        return
    if classe == 'monaco':
        # pellegrino: grani d'osso, due teli laceri in vita, bende, una spalla di cuoio, lo stendardo delle preghiere sulla schiena
        collana(S, C, 'grani', OSSO_T, 0.03 * u, 0.22 * u)
        cintura(S, C, 'cuoio', CUOIO_N, zv - 0.07 * u, alto=0.06, stacco=0.04)
        S.falde(C, 'stoffa', [-90, 90], 70, zv - 0.08 * u, 0.6 * u, apri=0.03 * u, file=1, cols=7, gioco=0.04 * u,
                colore=(1, 1, 1), spessore=0.004 * u)
        for osso in ('forearm_L', 'forearm_R'):
            spirale(S, C, 'stoffa2', (1, 1, 1), osso, 0.2, 0.95, giri=6)
        for osso in ('shin_L', 'shin_R'):
            spirale(S, C, 'stoffa2', (1, 1, 1), osso, 0.35, 0.9, giri=5, stacco=0.016)
        spallacci(S, C, 'cuoio', CUOIO_N, file=2, lungo=0.38, stacco=0.03, dente=0.012, apertura=150, lati='R')
        p, n = _sul_busto(S, zp, 90, 0.05 * u)
        cima_asta = p + Vector((0.2, 0.09, 0.72)) * u            # l'asta pende di lato: lo stendardo si vede accanto al cappello
        S.tubo(C, 'cuoio', [p + Vector((0, 0, -0.25 * u)), cima_asta], 0.012 * u, CUOIO_N, lati=6, pesi={'chest': 1.0})
        S.tubo(C, 'cuoio', [cima_asta + Vector((-0.17 * u, 0, -0.04 * u)), cima_asta + Vector((0.17 * u, 0, -0.04 * u))], 0.009 * u,
               CUOIO_N, lati=6, pesi={'chest': 1.0})
        for k in range(3):
            x = (k - 1) * 0.12 * u
            top = cima_asta + Vector((x, 0.004 * u, -0.05 * u))
            S.lama(C, 'carta', top, top + Vector((0, 0.01 * u, -(0.3 + 0.07 * (k % 2)) * u)), 0.075 * u, (0, 1, 0), spessore=0.002 * u,
                   colore=(0.55, 0.5, 0.4), pesi={'chest': 1.0}, n=5, forma=lambda t: 1.0 - 0.15 * t)
        S.gemma(C, 'gemma', cima_asta + Vector((0, 0, 0.03 * u)), 0.03 * u, (0, 0, 1), BRACE, pesi={'chest': 1.0})
        # largo cappello a cono con le strisce di carta appese alla tesa
        zb = T.zf + 0.008 * u
        na = 28
        fas = [-180 + 360 * i / na for i in range(na)]
        righe = [[Vector((0, T.cy, zb + 0.18 * u * h)) + T.n(fa) * 0.31 * u * k for fa in fas]
                 for k, h in ((1.0, 0.0), (0.74, 0.27), (0.48, 0.54), (0.24, 0.8), (0.03, 1.0))]
        S.griglia(E, 'cuoio', righe, (0.1, 0.075, 0.05), chiusa=True, spessore=0.006 * u, pesi=PT, fuori=lambda q: Vector((0, 0, 1)))
        for fa in (-150, -105, -60, 60, 105, 150):
            base = Vector((0, T.cy, zb - 0.002 * u)) + T.n(fa) * 0.285 * u
            S.lama(E, 'carta', base, base + Vector((0, 0, -(0.14 + 0.04 * (abs(fa) % 2)) * u)), 0.04 * u, T.n(fa), spessore=0.002 * u,
                   colore=(0.55, 0.5, 0.4), pesi=PT, n=4, forma=lambda t: 1.0 - 0.2 * t)
        _occhi_accesi(S, T, E, z_occhi, BRACE)
        return
    if classe == 'mistico':
        # veggente: spallacci d'argento brunito, colletto alto, catena con la placca, anello di lame dietro la testa, mantello fino ai piedi
        mantello_lacero(S, C, 'stoffa', (1, 1, 1), S.z_caviglia + 0.10 * u, largo=130, stacco=0.08 * u, strappo=0.36, seme=9)
        spallacci(S, C, 'piastre', BRUNITO, file=3, lungo=0.5, stacco=0.04, dente=0.016, apertura=165, gonfia=0.02,
                  orlo=(0.022 * u, 'bordo', ARGENTO_T), ala=(1.2, 'bordo', ARGENTO_T))
        na, nb = S.ossa('neck')
        S.arto(C, 'stoffa', [na - (nb - na) * 0.5, nb], 0.0, 0.75, na=24, morbido=True, colore=(1, 1, 1),
               livelli=[(0.0, 0.008 * u), (0.35, 0.03 * u), (0.75, 0.075 * u)], stacco=0.03 * u, spessore=0.005 * u, rmax=0.24,
               pesi={'chest': 0.6, 'neck': 0.4})
        collana(S, C, 'bordo', ARGENTO_T, 0.012 * u, 0.2 * u)
        p, n = _sul_busto(S, zp - 0.04 * u, -90, 0.05 * u)
        placca(S, C, 'piastre', BRUNITO, p, 0.07 * u, 0.09 * u, (0, -1, 0.1), SU, {'chest': 1.0})
        S.gemma(C, 'gemma', p + Vector((0, -0.012 * u, 0)), 0.022 * u, (0, -1, 0.1), (0.5, 0.75, 1.0), pesi={'chest': 1.0})
        h0, h1 = S.ossa('head')
        aureola(S, C, 'bordo', ARGENTO_T, 0.24 * u, dietro=0.11, z=h0.z + 0.13 * u, spessore=0.012, raggi=12, osso='head')
        # cappuccio a punta, benda sugli occhi, un occhio solo acceso in fronte
        _cappuccio(S, T, E, 'stoffa', (1, 1, 1), 0.022 * u, punta=0.15 * u, indietro=0.06 * u, mezzo=46)
        _fascia_testa(S, T, E, 'fascia', (1, 1, 1), z_occhi, 0.045, cala=0.0)
        S.gemma(E, 'gemma', T.p(0, T.zf + 0.012 * u, 0.006 * u), 0.014 * u, AV, (0.5, 0.75, 1.0), pesi=PT)
        return


DISEGNI = {'lama': lama, 'ombra': ombra, 'monaco': monaco, 'mistico': mistico}


# ------------------------------------------------------------------ stile nuovo: cinque gradi per classe (bozza: la Lama)
# L'autore ha deciso «cinque gradi di armatura per classe, come i completi di oggi, nello stile nuovo»: fantasy con
# un'impronta orientale mista, a colori accesi, cupo solo in cima. Capi `<classe>_n<g>` (g = 0-4), sopra `<classe>_base`.
ACCIAIO_CHIARO = (0.40, 0.42, 0.47)
ACCIAIO_BLU = (0.13, 0.22, 0.44)
ORO_VIVO = (0.95, 0.66, 0.20)


def _lame_spalla(S, C, lato, quante, colore, scala=1.0):
    """Lame che salgono dallo spallaccio (come sul completo scuro), sul braccio `lato` ('L' o 'R')."""
    u = S.u
    a, _ = S.ossa('upper_arm_' + lato)
    sx = 1 if a.x > 0 else -1
    for k in range(quante):
        base = a + Vector((sx * (0.02 + 0.055 * k), 0.0, 0.10 - 0.012 * k)) * u
        S.lama(C, 'bordo', base, base + Vector((sx * (0.09 + 0.03 * k), 0.03 * (k - 1), 0.19 - 0.035 * k)) * u * scala, 0.05 * u,
               Vector((0, -1, 0)), spessore=0.008 * u, colore=colore, n=5)


SUOLA = (0.028, 0.019, 0.014)


def _forma_piede(S, lato, n=15):
    """Misure del piede lungo il suo asse: torna (O, d, l, quote) con quote = lista di (s, centro, mezza larghezza, altezza)
    dal tallone alla punta, lisciate (le dita spariscono). O = caviglia a terra, d = verso la punta, l = verso l'esterno."""
    u = S.u
    cav = S.ossa('foot_' + lato)[0]
    pt = S.ossa('toe_' + lato)[1]
    O = Vector((cav.x, cav.y, 0))
    d = Vector((pt.x - cav.x, pt.y - cav.y, 0)).normalized()
    l = SU.cross(d)
    nomi = ('foot_' + lato, 'toe_' + lato, 'toe_end_' + lato)
    P = [v.co for v, w in zip(S.bm.verts, S.vpesi) if sum(w.get(k, 0) for k in nomi) > 0.5]
    Q = [((p - O).dot(d), (p - O).dot(l), p.z) for p in P]
    s0, s1 = min(q[0] for q in Q), max(q[0] for q in Q)
    quote = []
    passo = (s1 - s0) / (n - 1)
    for i in range(n):
        x = s0 + passo * i
        vic = [q for q in Q if abs(q[0] - x) < passo * 0.9] or Q
        a, b = min(q[1] for q in vic), max(q[1] for q in vic)
        quote.append([x, (a + b) / 2, (b - a) / 2, max(q[2] for q in vic)])
    for k in (1, 2, 3):
        col = _liscia([q[k] for q in quote], 3)
        for q, v in zip(quote, col):
            q[k] = max(v, q[k]) if k == 2 else v
    return O, d, l, quote


def stivali_nuovi(S, C, parte, colore, alto, risvolto=None, stacco=0.018, punta=0.012, piastre=0, cinturino=None):
    """Stivali veri: una tomaia tirata sulla forma del piede (niente dita), la suola col suo bordo, il gambale fino a
    `alto` u sopra la caviglia. risvolto: (parte, colore) in cima al gambale. piastre > 0: scarpe di ferro a lame
    sovrapposte. cinturino: (parte, colore, parte_fibbia, colore_fibbia) sul collo del piede. Lo stacco è più largo di
    quello dei pantaloni: il gambale li tiene dentro."""
    u = S.u
    z_su = S.z_caviglia + alto * u
    st = stacco * u
    for lato in 'LR':
        O, d, l, quote = _forma_piede(S, lato)
        s0, s1 = quote[0][0] - st, quote[-1][0] + st * 0.8 + punta * u
        tacco_z = S.z_caviglia * 1.02

        def mis(x):
            """(centro, mezza larghezza, altezza) della tomaia nel punto x, coi due capi arrotondati."""
            xs = _lim(x, quote[0][0], quote[-1][0])
            k = 0
            while k < len(quote) - 2 and quote[k + 1][0] < xs:
                k += 1
            a, b = quote[k], quote[k + 1]
            t = _lim((xs - a[0]) / max(1e-6, b[0] - a[0]), 0, 1)
            c, w, h = (a[j] + (b[j] - a[j]) * t for j in (1, 2, 3))
            w, h = w + st, max(min(h, tacco_z) + st * 0.7, 0.062 * u)
            # punta tonda e tallone tondo
            giro_p, giro_t = 0.085 * u, 0.045 * u
            if x > s1 - giro_p:
                q = _lim((x - (s1 - giro_p)) / giro_p, 0, 1)
                w *= math.sqrt(max(0.0, 1 - q ** 2.4))
                h *= 0.45 + 0.55 * math.sqrt(max(0.0, 1 - q ** 2.6))
            if x < s0 + giro_t:
                q = _lim(((s0 + giro_t) - x) / giro_t, 0, 1)
                w *= math.sqrt(max(0.0, 1 - q ** 2.6))              # si chiude: dietro non deve restare un buco
            return c, max(w, 0.0004 * u), h

        def sezione(x, extra=0.0):
            c, w, h = mis(x)
            w += extra
            h += extra
            zb = 0.012 * u
            pts = [(-0.95, 0.0), (-1.0, 0.24)]                 # fianco basso, poi l'arco sopra
            for k in range(1, 8):
                f = math.pi * (1 - k / 8)
                pts.append((math.copysign(abs(math.cos(f)) ** 0.82, math.cos(f)), 0.30 + 0.70 * math.sin(f) ** 0.86))
            pts += [(1.0, 0.24), (0.95, 0.0)]
            return [O + d * x + l * (c + w * a) + SU * (zb + (h - zb) * b) for a, b in pts]
        fuori = lambda p, O=O, d=d: (p - (O + d * (p - O).dot(d) + SU * 0.03 * u))
        if piastre:
            # lame sovrapposte dal collo del piede alla punta; il tallone resta un pezzo solo
            xc = 0.03 * u
            righe = [sezione(x) for x in (s0, s0 + 0.002 * u, s0 + 0.007 * u, s0 + 0.016 * u, s0 + 0.03 * u, xc)]
            S.griglia(C, parte, righe, colore, spessore=0.004 * u, fuori=fuori)
            righe = []
            for k in range(piastre):
                x0, x1 = xc + (s1 - xc) * k / piastre - 0.012 * u, xc + (s1 - xc) * (k + 1) / piastre
                righe += [sezione(max(x0, s0), 0.002 * u), sezione(x1, 0.007 * u if k < piastre - 1 else 0.0)]
            S.griglia(C, parte, righe, colore, spessore=0.004 * u, fuori=fuori, orli='file1')
        else:
            n = 16
            xx = [s0 + (s1 - s0) * k / n for k in range(n + 1)]
            xx = sorted(set(xx + [s0 + 0.002 * u, s0 + 0.007 * u, s1 - 0.003 * u, s1 - 0.01 * u, s1 - 0.024 * u]))
            S.griglia(C, parte, [sezione(x) for x in xx], colore, fuori=fuori, orli=None)
        # suola: una lastra sottile che sporge appena, col bordo dritto, chiusa anche sotto (correndo la si vede da dietro)
        righe = []
        n = 14
        for k in range(n + 1):
            x = (s0 - 0.005 * u) + (s1 + 0.007 * u - s0 + 0.005 * u) * k / n
            c, w, _ = mis(_lim(x, s0 + 0.002 * u, s1 - 0.002 * u))
            w += 0.007 * u
            q = O + d * x + l * c
            giu = q - SU * 0.007 * u
            righe.append([giu, giu - l * w * 0.5, giu - l * w * 0.94, q - l * w + SU * 0.002 * u, q - l * w + SU * 0.02 * u, q - l * w * 0.8 + SU * 0.021 * u,
                          q + l * w * 0.8 + SU * 0.021 * u, q + l * w + SU * 0.02 * u, q + l * w + SU * 0.002 * u, giu + l * w * 0.94, giu + l * w * 0.5, giu])
        S.griglia(C, 'suola', righe, SUOLA, fuori=fuori, orli=None)
        # gambale, dalla caviglia in su
        a, b = S.ossa('shin_' + lato)
        t1 = _lim((a.z - z_su) / max(1e-4, a.z - b.z), 0.05, 0.97)
        giu = b - SU * 0.035 * u
        L = (b - a).length + (giu - b).length
        f = (b - a).length / L
        # (abbastanza anelli da seguire il polpaccio e raggi lunghi: con 0,085 u quello della donna restava fuori dal gambale)
        S.arto(C, parte, [a, b, giu], t1 * f, 0.995, nv=max(4, int((1 - t1) * 13) + 2), na=18, stacco=st, colore=colore, rmax=0.115, drappo=0.9)
        if risvolto:
            S.arto(C, risvolto[0], [a, b], t1 - 0.06, t1 + 0.03, nv=3, na=16, stacco=st + 0.008 * u, colore=risvolto[1], spessore=0.004 * u,
                   rmax=0.12)
        if cinturino:
            # cinturino sul collo del piede, con la fibbia verso l'esterno
            p2, c2, p3, c3 = cinturino
            xs0 = 0.055 * u
            righe = [[q + (q - (O + d * xs0 + SU * 0.03 * u)).normalized() * 0.005 * u + d * dx for q in sezione(xs0)[1:-1]] for dx in (-0.013 * u, 0.013 * u)]
            S.griglia(C, p2, righe, c2, spessore=0.003 * u, fuori=fuori)
            segno = 1 if l.x * (1 if lato == 'L' else -1) > 0 else -1
            c, w, h = mis(xs0)
            q = O + d * xs0 + l * (c + segno * (w + 0.007 * u)) + SU * h * 0.45
            fibbia(S, C, p3, c3, q, 0.034 * u, 0.03 * u, l * segno, SU, S._rigido(q))



def aggiunte_nuove(S, T, classe, g):
    """Ombra, Monaco e Mistico tengono i completi di oggi (le sagome erano già le loro): lo stile nuovo ci mette sopra
    un capo in più per grado, `<classe>_x<g>`, da indossare INSIEME a `<classe>_<g>`: stivali veri, la stoffa del regno
    che cresce col grado (drappo sul fianco, sopravveste, mantello) e in cima il mantello a brandelli."""
    u = S.u
    C = f'{classe}_x{g}'
    zv = S.z_vita
    z_polp = S.z_caviglia + (S.z_ginocchio - S.z_caviglia) * 0.40
    if classe == 'ombra':
        cu = (0.05, 0.04, 0.045)
        bo = ARGENTO if g < 4 else (0.75, 0.12, 0.12)
        stivali_nuovi(S, C, 'cuoio', cu, 0.2 + 0.03 * g, risvolto=('cuoio', (0.09, 0.07, 0.07)), cinturino=('cuoio', cu, 'bordo', bo))
        # il drappo del regno sul fianco destro e dietro, più lungo a ogni grado
        S.falde(C, 'regno', [150, 200] if g < 2 else [110, 155, 200], 40, zv - 0.11 * u, (0.20 + 0.08 * g) * u, apri=0.05 * u, cols=5,
                gioco=0.078 * u, colore=(1, 1, 1), spessore=0.0, orlo=(0.016 * u, 'bordo', bo) if g >= 3 else None)
        # sulle spalle: cappa corta e lacera del predone, poi il mantello del regno a brandelli fino al ginocchio
        if g in (1, 2):
            mantello_lacero(S, C, 'stoffa2', (1, 1, 1), S.z_ascella - (0.06 + 0.08 * g) * u, largo=104, stacco=0.075 * u, cols=17,
                            strappo=0.14, seme=9)
        elif g >= 3:
            mantello_lacero(S, C, 'regno', (1, 1, 1), zv - 0.30 * u if g == 3 else S.z_ginocchio + 0.02 * u, largo=88 + 14 * (g - 3),
                            stacco=0.115 * u, cols=19, strappo=0.3, seme=13)
    elif classe == 'monaco':
        bor = BRONZO if g < 3 else ORO
        stivali_nuovi(S, C, 'fascia', (1, 1, 1), 0.12)            # scarpe di stoffa fasciate
        # la sopravveste del regno, davanti e dietro, appesa alla fascia in vita
        S.falde(C, 'regno', [-90, 90], 26 + 2 * g, zv - 0.12 * u, (0.24 + 0.07 * g) * u, apri=0.02 * u, cols=5, gioco=0.08 * u,
                colore=(1, 1, 1), spessore=0.0, orlo=(0.018 * u, 'bordo', bor) if g >= 2 else None, coscia=0.9, stinco=0.4)
        if g >= 4:
            # il mantello del maestro, stretto, sotto gli anelli: lungo e a brandelli
            mantello_lacero(S, C, 'regno', (1, 1, 1), S.z_ginocchio, largo=70, stacco=0.07 * u, cols=13, strappo=0.28, seme=11)
    elif classe == 'mistico':
        bor = BRONZO if g < 3 else ORO
        stivali_nuovi(S, C, 'cuoio', CUOIO, 0.24, risvolto=('fascia', (1, 1, 1)), stacco=0.026, cinturino=('cuoio', CUOIO, 'bordo', bor))      # gambale alto: tiene dentro i pantaloni
        if g < 4:
            # sopravveste del regno davanti, sopra le falde della veste (al grado 4 c'è già la seconda falda)
            S.falde(C, 'regno', [-90], 30 + 2 * g, zv - 0.06 * u, (0.30 + 0.07 * g) * u, apri=0.06 * u, cols=5, gioco=0.055 * u,
                    colore=(1, 1, 1), spessore=0.0, orlo=(0.02 * u, 'bordo', bor) if g >= 2 else None, coscia=0.96, stinco=0.92, vivo=0.45)
        if g == 3:
            mantello(S, C, 'regno', (1, 1, 1), z_polp + 0.05 * u, largo=98, stacco=0.125 * u, orlo=('bordo', ORO))
        elif g == 4:
            mantello_lacero(S, C, 'regno', (1, 1, 1), S.z_caviglia + 0.14 * u, largo=118, stacco=0.135 * u, cols=21, strappo=0.26, seme=17)


def nuovo(S, T, classe, g):
    """Il completo del grado g nello stile nuovo. Per ora solo la Lama (bozza da far vedere all'autore):
    0 viandante (mantellina lacera, tracolla) → 1 scudiero (gambesone, pettorale di cuoio, uno spallaccio d'acciaio,
    sopravveste del regno) → 2 cavaliere (piastre d'acciaio, scarselle, sopravveste) → 3 campione (acciaio azzurrato e
    oro, spallaccio grande, mantello del regno) → 4 signore della guerra (piastre nere e oro, lame sugli spallacci,
    aureola di lame, mantello a brandelli, pietre accese)."""
    if classe != 'lama':
        return aggiunte_nuove(S, T, classe, g)
    u = S.u
    C = f'lama_n{g}'
    zv, zc = S.z_vita, S.z_collo
    xs = S.B['upper_arm_L'].head_local.x
    zp = S.B['chest'].head_local.z + S.B['chest'].length * 0.42
    z_cint = zv + (0.025 if S.donna else -0.05) * u      # la donna ha i fianchi larghi: la cintura sta sul punto vita, non sull'anca
    if g == 0:
        # viandante: mantellina corta e lacera sulle spalle, tracolla di cuoio, cintura larga, fasce agli avambracci
        mantello_lacero(S, C, 'stoffa2', (1, 1, 1), zv + 0.06 * u, largo=96, stacco=0.05 * u, cols=17, strappo=0.16, seme=5)
        sciarpa(S, C, 'stoffa2', (1, 1, 1), 0.045 * u, 0.034 * u, 0.70)           # (sopra il colletto della veste)
        stivali_nuovi(S, C, 'cuoio', CUOIO, 0.2, risvolto=('cuoio', CUOIO_CHIARO), cinturino=('cuoio', CUOIO, 'bordo', BRONZO))
        bandoliera(S, C, 'cuoio', CUOIO, da_destra=True, largo=0.05, stacco=0.03)
        cintura(S, C, 'cuoio', CUOIO, z_cint, alto=0.08, stacco=0.03, fibbia=('bordo', BRONZO, 0.04))
        spirale(S, C, 'cuoio', CUOIO_CHIARO, 'forearm_L', 0.4, 0.94, giri=5)
        spirale(S, C, 'cuoio', CUOIO_CHIARO, 'forearm_R', 0.4, 0.94, giri=5)
        p, n = _sul_busto(S, z_cint, -30, 0.05 * u)
        borsa(S, C, 'cuoio', CUOIO_CHIARO, p, n, {'hips': 1.0}, bottone=('bordo', BRONZO))
        return
    pal = {1: dict(cor=CUOIO_CHIARO, met=ACCIAIO_CHIARO, bor=BRONZO),
           2: dict(cor=ACCIAIO_CHIARO, met=ACCIAIO_CHIARO, bor=BRONZO),
           3: dict(cor=ACCIAIO_BLU, met=ACCIAIO_BLU, bor=ORO_VIVO, gem=(0.35, 0.75, 1.0)),
           4: dict(cor=FERRO_N, met=FERRO_N, bor=ORO_VIVO, gem=(1.0, 0.42, 0.08))}[g]
    pc = 'cuoio' if g == 1 else 'piastre'
    st = (0.046 if g == 1 else 0.034 + 0.004 * g)
    if S.donna:
        st += 0.004          # il pettorale segue la figura (piastre curve): basta un filo d'aria in più
    # la donna in piastre ha la vita segnata: la corazza si accosta scendendo e finisce sotto la cintura, che così sta più stretta
    # (prima, fra gambesone, piastre e cintura, c'erano sette centimetri di roba e i fianchi sparivano)
    stretta = S.donna and g >= 2
    st_cor = (lambda z: 0.024 + (st - 0.024) * _liscio((z - z_cint) / (0.17 * u))) if stretta else st
    # pettorale: liscio di cuoio, poi a poche piastre larghe (più «piastra» che lamellare); dal campione sale fin sotto la gorgiera
    corazza(S, C, pc, pal['cor'], z_cint - 0.045 * u if stretta else zv - 0.10 * u, zc - 0.022 * u if g >= 3 else None,
            file=1 if g == 1 else 2 + (g >= 4), dente=0.012 + 0.003 * g, stacco=st_cor, dente_fondo=0.008 if stretta else None,
            scollo=0.10 if g == 1 else 0.045, drappo=2.6 if S.donna else 0.55)

    # sotto: gambesone con le maniche (al gomito per lo scudiero, a metà avambraccio dal cavaliere in su)
    # (sta sopra il colletto e i cordoncini della veste di sotto, che prima lo bucavano, ma sotto il pettorale: ne misura la
    # distanza dalla pelle, e comincia ad abbassarsi due dita sopra il suo orlo)
    def st_gamb(co):
        dentro = _lim((1.12 * xs - abs(co.x)) / (0.07 * u), 0, 1)                  # (le maniche restano aderenti)
        alto = _lim((co.z - S.z_ascella + 0.10 * u) / (0.05 * u), 0, 1) * dentro
        spalle = _lim((co.z - S.z_ascella + 0.015 * u) / (0.035 * u), 0, 1) * _lim((1.02 * xs - abs(co.x)) / (0.05 * u), 0, 1)
        q = (0.024 + 0.010 * alto + 0.007 * spalle) * u
        loc, idx = S.vicino(co)
        nn = S.bm.faces[idx].normal
        for giu in (0.0, 0.012, 0.025):
            d = S.distanza(C, pc, loc - Vector((0, 0, giu * u)), nn, 0.12 * u)
            if d is not None:
                return min(q, max(0.02 * u, d - 0.010 * u))
        return q
    veste_busto(S, C, 'stoffa2', (1, 1, 1), S.z_ascella - 0.17 * u if stretta else zv - 0.16 * u, scollo=0.07 if g == 1 else 0.02, stacco=st_gamb, maniche=0.0 if g == 1 else 0.45,
                alto=0.0 if g == 1 else -0.03, collo=(0.036, 'fascia', (1, 1, 1)) if g == 1 else None)          # (dal cavaliere in su c'è la gorgiera, e l'orlo sta più basso: non deve spuntarci dentro)
    # gorgiera: bassa per il cavaliere, alta dal campione; si posa sul gambesone e sulla corazza
    if g >= 2:
        gola = gorgiera(S, C, 'bordo' if g >= 4 else 'piastre', pal['bor'] if g >= 4 else pal['met'], [0, 0, 0.026, 0.034, 0.042][g], ('bordo', pal['bor']),
                 (C, 'lama_base'))
    # spallacci: uno solo per lo scudiero, poi due; dal campione il sinistro è più grande
    if g == 1:
        spallacci(S, C, 'piastre', pal['met'], file=2, lungo=0.4, stacco=0.034, dente=0.014, apertura=150,
                  borchie=('bordo', pal['bor']), lati='L')
    elif g == 2:
        spallacci(S, C, 'piastre', pal['met'], file=3, lungo=0.5, stacco=0.04, dente=0.016, apertura=160, gonfia=0.015,
                  orlo=(0.022 * u, 'bordo', pal['bor']), calotta=(0.6, 'piastre', pal['met']))
    else:
        spallacci(S, C, 'piastre', pal['met'], file=4 + (g - 3), lungo=0.64 + 0.1 * (g - 3), stacco=0.05, dente=0.018, apertura=172,
                  gonfia=0.03, orlo=(0.024 * u, 'bordo', pal['bor']), calotta=(0.74, 'bordo' if g >= 4 else 'piastre',
                  pal['bor'] if g >= 4 else pal['met']), gemma=pal['gem'], lati='L')
        spallacci(S, C, 'piastre', pal['met'], file=3 + (g - 3), lungo=0.5 + 0.12 * (g - 3), stacco=0.042, dente=0.016, apertura=162,
                  gonfia=0.018, orlo=(0.024 * u, 'bordo', pal['bor']), calotta=(0.62, 'piastre', pal['met']) if g >= 4 else None,
                  gemma=pal['gem'] if g >= 4 else None, lati='R')
    # cinturone, scarselle e sopravveste nel colore del regno (davanti e dietro, sopra le scarselle)
    st_cint = 0.040 + 0.002 * g if stretta else 0.052 + 0.006 * g
    cintura(S, C, 'cuoio', CUOIO, z_cint, alto=0.075 + 0.008 * g, stacco=st_cint, fibbia=('bordo', pal['bor'], 0.04 + 0.008 * g),
            gemma=pal.get('gem'))
    centri = [-60, -120, 30, 150] if g == 1 else [-90 + 360 / 6 * (k + 0.5) for k in range(6)]
    lungo_f = [0, 0.24, 0.30, 0.36, 0.44][g] * u
    for dietro in (False, True):          # sotto il mantello quelle dietro seguono meno la gamba (sennò lo bucano)
        quali = [c for c in centri if (g >= 3 and 0 < c % 360 < 180) == dietro]
        S.falde(C, pc, quali, 50 if g == 1 else 52, z_cint - 0.01 * u, lungo_f + (z_cint - zv + 0.08 * u), segue=True,
                apri=((0.05 if g == 1 else 0.016 * g) if S.donna else (0.065 if g == 1 else 0.024 * g)) * u, file=1 if g == 1 else g,
                dente=0.012 * u, cols=5, gioco=(0.062 if g == 1 else 0.037 if stretta else 0.058) * u, colore=pal['cor'], spessore=0.005 * u,
                orlo=(0.022 * u, 'bordo', pal['bor']) if g >= 3 else None, **({'coscia': 0.5} if dietro else {}))
    # (posata su di loro: prima, a metà, ci passava sotto)
    S.falde(C, 'regno', [-90, 90], 30 + 2 * g, z_cint - 0.01 * u, lungo_f + (0.12 + 0.05 * g) * u + (z_cint - zv + 0.08 * u),
            apri=0.02 * u, cols=5, sopra=(C, pc), gioco=(0.062 if stretta else 0.085) * u, colore=(1, 1, 1), spessore=0.0,
            orlo=(0.02 * u, 'bordo', pal['bor']) if g >= 2 else None, coscia=0.9, stinco=0.4, segue=True)
    # braccia e gambe
    bracciale(S, C, 'piastre', pal['met'], 0.35, 0.92, stacco=0.02, file=1 if g < 3 else 3, bordo=('bordo', pal['bor']) if g >= 2 else None)
    if g >= 2:
        # fino alla caviglia: prima si fermava a mezzo polpaccio, come un tubo, e sotto spuntavano pantaloni e fasce
        schiniere(S, C, 'piastre', pal['met'], 0.08, 0.93, stacco=0.033, stringe=0.008, file=1 if g < 3 else 4, ginocchiera=0.07 if g >= 3 else None,
                  bordo=('bordo', pal['bor']))
        stivali_nuovi(S, C, 'piastre', pal['met'], 0.1, punta=0.03, piastre=5)
    else:
        stivali_nuovi(S, C, 'cuoio', CUOIO, 0.26, risvolto=('cuoio', CUOIO_CHIARO), cinturino=('cuoio', CUOIO, 'bordo', pal['bor']))
    if g == 1:
        # la cinghia dello spallaccio di traverso sul petto, con la fibbia
        bandoliera(S, C, 'cuoio', CUOIO, da_destra=False, largo=0.045, stacco=st + 0.012, spalla=0.036)
    if g == 2:
        # borchie sul pettorale a V e cordoni dalle spalle
        n = len(gola[0])
        cordoni_spalle(S, C, xs, zp - 0.05 * u, 0.0, nappe=0.1 * u, da=[gola[0][-(n * 5 // 36)], gola[0][n * 5 // 36]], sopra=(C,))
    if g >= 3:
        # la pietra accesa al centro del petto, in una cornice a raggi: posata sulla piastra vera e inclinata come lei
        def sulla_piastra(x, z):
            o = Vector((x, S.centro(z).y, z))
            return Vector((x, o.y - max(S.ingombro((C,), o, Vector((0, -1, 0))), S.raggio(o, Vector((0, -1, 0)), 0.02 * u, 0.4 * u)), z))
        su, giu = sulla_piastra(0, zp + 0.045 * u), sulla_piastra(0, zp - 0.045 * u)
        n = Vector((0, -(su.z - giu.z), _lim(su.y - giu.y, -0.05 * u, 0.07 * u))).normalized()
        p = sulla_piastra(0, zp)
        r_gem = (0.03 + 0.006 * (g - 3)) * u
        p.y = min(p.y, (su.y + giu.y) / 2) - 0.012 * u
        for i in range(12):          # il petto della donna sporge ai lati: la cornice ci affondava e se ne vedevano due spicchi
            a = 2 * math.pi * i / 12
            q = sulla_piastra(math.cos(a) * r_gem * 1.35, zp + math.sin(a) * r_gem * 1.35)
            p.y = min(p.y, q.y + (q.z - zp) * (n.z / n.y) - 0.004 * u)
        S.gemma(C, 'gemma', p, r_gem, n, pal['gem'], pesi={'chest': 1.0}, castone=('bordo', pal['bor']))
        giro = []
        for i in range(8):
            a = 2 * math.pi * (i + 0.5) / 8
            q = p + Vector((math.cos(a) * 0.052 * u, 0, math.sin(a) * 0.052 * u))
            q.y = min(sulla_piastra(q.x, q.z).y, p.y + 0.012 * u + (q.z - p.z) * (-n.z / n.y)) - 0.001 * u
            giro.append(q)
        fila_borchie(S, C, 'bordo', pal['bor'], giro, 0.009 * u, fuori=[n] * 8, pesi={'chest': 1.0})
    if g == 3:
        mantello(S, C, 'regno', (1, 1, 1), S.z_ginocchio + 0.04 * u, largo=104, stacco=0.075 * u, orlo=('bordo', pal['bor']))
    if g == 4:
        # il signore della guerra: lame sugli spallacci, aureola di lame dietro le spalle, mantello lungo a brandelli
        _lame_spalla(S, C, 'L', 3, pal['bor'])
        _lame_spalla(S, C, 'R', 2, pal['bor'], scala=0.85)
        aureola(S, C, 'bordo', pal['bor'], 0.30 * u, dietro=0.2, spessore=0.010, raggi=9, gemme=pal['gem'])
        mantello_lacero(S, C, 'regno', (1, 1, 1), S.z_ginocchio - 0.16 * u, largo=124, stacco=0.09 * u, strappo=0.3, seme=7)
        for a in (-160, -20):
            p, n = _sul_busto(S, z_cint, a, (st_cint + 0.012) * u)
            nappa(S, C, 'cordone', (0.55, 0.08, 0.06), p, 0.2 * u, r=0.022 * u, cappuccio=('bordo', pal['bor']), pesi={'hips': 1.0})


def crea_completi(corpo, arm, H, classi=CLASSI, gradi=('base', 0, 1, 2, 3, 4), donna=False, elmi=True):
    """Costruisce tutti i completi sul corpo; ritorna i nomi dei capi (lama_base, lama_0 ... mistico_4)."""
    S = Sarto(corpo, arm, H, donna)
    if os.environ.get('SOLO_NUOVO'):
        # prova rapida dello stile nuovo: solo le vesti di sotto e i cinque gradi nuovi della classe indicata
        cl = os.environ['SOLO_NUOVO']
        for g in ('base',) if cl == 'lama' else gradi:      # le aggiunte delle altre classi vanno sopra i completi di oggi
            DISEGNI[cl](S, g)
        T = Testa(S)
        for g in range(5):
            nuovo(S, T, cl, g)
        if donna:
            chioma(S, T)
        return S.oggetti()
    for c in classi:
        if c not in DISEGNI:
            continue
        for g in gradi:
            DISEGNI[c](S, g)
    if donna:
        for g in (0, 1, 2):
            dama(S, g)
    T = Testa(S)
    S.zcollo, S.ycollo = T.z_collo, T.cy
    if donna:
        chioma(S, T)
    import capigliature            # coda alta, nodo, treccia (tools/blender/capigliature.py)
    capigliature.crea(S, T)
    for c in classi:
        if c in DISEGNI and elmi:
            for g in (1, 2, 3, 4):
                copricapo(S, T, c, g)
    # stile «tenebra» (ramo di prova): un completo e un copricapo dark fantasy per classe
    for c in classi:
        if c in DISEGNI and elmi:
            tenebra(S, T, c)
    # stile nuovo: cinque gradi per classe (la Lama rifatta, le altre con un capo in più sopra quello di oggi)
    for c in classi:
        for g in range(5):
            nuovo(S, T, c, g)
    return S.oggetti()
