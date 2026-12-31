# La gente dei villaggi nello stile antico (note/stile-antico.md, «La gente»): un vestito per mestiere, con addosso le cose che lo raccontano. Si cuce sui due corpi
# con gli attrezzi di completi.py e di antiche.py e va in un file suo, piccolo, che il gioco apre solo quando serve (Antiche, godot/script/antiche.gd).
#
#   python3 tools/blender/gente.py -- [uomo|donna …] [--solo erbe,fabbro]          (col modulo bpy: tools/banco/prepara.sh blender)
#
# → godot/modelli/gente_donna.glb e gente_uomo.glb (poi tools/banco/importa.sh), e quanto sporgono dietro in client/assets/modelli/schiena.json (poi npm run godot:dati).
# Capi: `capo_gente_<mestiere>__<parte>`. In un capo ogni parte ha un colore solo: `stoffa`, `stoffa2`, `fascia` e `regno` li tinge il gioco (entita.gd, SU_MISURA), gli altri sono qui.
# Con --solo il file contiene solo quei vestiti: serve per guardarli, non per il gioco (e le misure delle schiene non si toccano).
import json, math, os, sys, time

QUI = os.path.dirname(os.path.abspath(__file__))
ARGOMENTI = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []


def _opzione(nome, predefinito):
    return ARGOMENTI[ARGOMENTI.index(nome) + 1] if nome in ARGOMENTI else predefinito


CHI = [a for a in ARGOMENTI if a in ('uomo', 'donna')] or ['uomo', 'donna']
SOLO = [s for s in _opzione('--solo', '').split(',') if s]
USCITA = _opzione('--uscita', os.path.join(os.path.dirname(os.path.dirname(QUI)), 'godot', 'modelli'))
sys.argv = [sys.argv[0], '--']
sys.path.insert(0, QUI)
import bpy, bmesh                                                                                 # noqa: E402,E401  (bmesh c'è solo dopo bpy)
import antiche as A                                                                               # noqa: E402
import completi as K                                                                              # noqa: E402
import importa_eroi as E                                                                          # noqa: E402
from mathutils import Matrix, Vector                                                              # noqa: E402

SU, AVANTI = K.SU, K.AVANTI
# lino di molti bucati, vimini, legno unto dalle mani, erba secca e fresca, terra di forno
LINO = (0.330, 0.275, 0.185)
TELA = (0.215, 0.170, 0.105)
VIMINI = (0.225, 0.140, 0.060)
LEGNO = (0.115, 0.058, 0.026)
ERBA = (0.062, 0.115, 0.036)
SECCA = (0.250, 0.170, 0.055)
BRUCIATO = (0.022, 0.016, 0.013)
OTTONE = (0.270, 0.165, 0.052)
CARTA = (0.350, 0.275, 0.155)
FERRO, CUOIO, NERO = A.FERRO, A.CUOIO_V, A.CUOIO_NERO
ANCA = {'hips': 1.0}


# ------------------------------------------------------------------ attrezzi
def fianco(S, a):
    """Pesi di una cosa appesa in vita all'angolo a: sta col bacino, e un poco va dietro alla gamba di quel lato."""
    k = math.cos(math.radians(a))
    return {'hips': 1.0 - 0.32 * abs(k), 'thigh_' + ('L' if k > 0 else 'R'): 0.32 * abs(k)}


def busto(S, C, parte, colore, z0, z1, stacco=0.020, apre=0.0, spalle=False, spessore=0.0, orlo=None):
    """Un corpetto aderente da z0 a z1; `apre`: quanto resta aperto davanti (in u); `spalle`: sale fino al collo con due bretelle larghe, sennò le spalle restano nude."""
    u = S.u
    xs = S.B['upper_arm_L'].head_local.x
    cy = S.B['spine'].head_local.y

    def campo(co):
        f = min(co.z - z0, z1 - co.z)
        f = min(f, max(0.80 * xs - abs(co.x), S.z_ascella - 0.03 * u - co.z) if spalle else 1.02 * xs - abs(co.x))
        if apre and co.y < cy:
            f = min(f, abs(co.x) - apre * u)
        return f
    # il seme sta di dietro: davanti può essere aperto
    return S.guscio(C, parte, campo, stacco * u, colore, spessore=spessore * u, liscia=8, seme=(0, 0.5, (z0 + z1) / 2), bordo=orlo)


def lacci(S, C, z0, z1, n, mezzo=9, stacco=0.030, parte='corda', colore=A.CORDA, r=0.0055, a=-90):
    """Lo spago che chiude un corpetto: incrociato, col fiocco in cima."""
    u = S.u
    def occhio(k, s):
        return K._sul_busto(S, z0 + (z1 - z0) * k / n, a + s * mezzo, stacco * u)[0]
    for k in range(n):
        for s in (1, -1):
            p, q = occhio(k, s), occhio(k + 1, -s)
            S.tubo(C, parte, [p, (p + q) / 2 + S.dir(a) * 0.006 * u * (1 + s), q], r * u, colore, lati=4)
    p = (occhio(n, 1) + occhio(n, -1)) / 2 + S.dir(a) * 0.008 * u
    for s in (1, -1):
        S.tubo(C, parte, [p, p + Vector((s * 0.040, -0.012, 0.022)) * u, p + Vector((s * 0.052, -0.014, -0.006)) * u, p], r * 0.8 * u, colore, lati=4)
        S.tubo(C, parte, [p, p + Vector((s * 0.018, -0.010, -0.050)) * u, p + Vector((s * 0.026, -0.006, -0.105)) * u], r * 0.8 * u, colore, lati=4)


def manica(S, C, parte, colore, t0, t1, gonfia=0.040, stringe=True, lati='LR', legaccio=('corda', A.CORDA), cade=0.0):
    """Una manica larga lungo tutto il braccio (0 la spalla, 1 il polso); `stringe`: raccolta e legata in fondo. `cade`: quanto in più pende di sotto."""
    u = S.u
    for s in lati:
        a, b = S.ossa('upper_arm_' + s)
        c = S.ossa('forearm_' + s)[1]

        def st(t, ang, s=s):
            x = K._lim((t - t0) / (t1 - t0), 0, 1)
            g = math.sin(math.pi * (0.10 + 0.82 * x)) ** 0.8 if stringe else 0.35 + 0.65 * x ** 1.3
            f = math.radians(ang)
            pieghe = 0.34 * math.sin(4 * f + 6 * x) + 0.22 * math.sin(7 * f - 9 * x + 1.0)
            return (0.013 + gonfia * g * (1 + pieghe) + cade * g * max(0.0, -math.cos(f))) * u
        with S.sciolto(lambda co: 0.10 * u):
            S.arto(C, parte, [a, b, c], t0, t1, nv=11, na=22, colore=colore, stacco=st, rmax=0.13, drappo=2.0, rif=SU)
        if legaccio:
            for t in ((t0 + 0.02, t1 - 0.025) if stringe else (t0 + 0.02,)):
                S.arto(C, legaccio[0], [a, b, c], t - 0.012, t + 0.012, nv=2, na=14, colore=legaccio[1], stacco=0.024 * u, spessore=0.004 * u, rmax=0.13)


def gonna(S, C, parte, z, fondo, centri, largo=46, apri=0.07, gioco=0.030, orlo=None, vivo=0.45, colore=(1, 1, 1), sopra=None, stinco=0.92):
    u = S.u
    S.falde(C, parte, centri, largo, z, z - fondo, apri=apri * u, cols=5, gioco=gioco * u, colore=colore, spessore=0.004 * u, coscia=0.96, stinco=stinco, vivo=vivo, orlo=orlo, sopra=sopra)


OTTO = [-112.5, -67.5, -22.5, 22.5, 67.5, 112.5, 157.5, -157.5]
SPACCO = [a for a in OTTO if a != -22.5]                                   # aperta davanti, sulla gamba sinistra


def calzoni(S, C, parte='stoffa2', colore=(1, 1, 1), largo=0.0, pieghe=0.0, infilati=0.24):
    """`infilati`: fin dove restano stretti (stivali e fasce alte ci vanno sopra: con una quota più bassa la stoffa gonfia li buca)."""
    K.pantaloni(S, C, parte, colore, S.z_caviglia + 0.05 * S.u, largo=largo, pieghe=pieghe, infilati=infilati)


def guanto(S, C, parte, colore, campo, stacco):
    """Una seconda pelle sulle mani: le facce del corpo spostate in fuori e basta. `S.guscio` lì non va: cerca la stoffa sotto ogni punto della pelle, nelle dita trova quella dell'altro lato e la tira in fuori."""
    bm = S.bm.copy()
    for l in list(bm.verts.layers.deform):
        bm.verts.layers.deform.remove(l)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=1e-5)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if any(campo(v.co) < 0 for v in f.verts)], context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.normal_update()
    for v, n in [(v, v.normal.copy()) for v in bm.verts]:
        v.co += n * stacco
    bm.normal_update()
    S._uv_orlo(bm, S._orli(bm))
    me = bpy.data.meshes.new('tmp')
    bm.to_mesh(me)
    bm.free()
    for k, l in enumerate(me.uv_layers):
        if l.name != 'Orlo':
            l.name = 'UVMap' if k == 0 else f'scarta{k}'
    dest = S._bm(C, parte, colore)
    spec, lib, prima = dest.verts.layers.int['spec'], dest.verts.layers.float['lib'], set(dest.verts)
    dest.from_mesh(me)
    bpy.data.meshes.remove(me)
    k = S._spec('corpo')
    for v in dest.verts:
        if v not in prima:
            v[spec] = k
            v[lib] = 0.0


def stivali(S, C, alto=0.24, colore=CUOIO, risvolto=NERO, stacco=0.022):
    K.stivali_nuovi(S, C, 'cuoio', colore, alto, risvolto=('cuoio2', risvolto), stacco=stacco, cinturino=('cuoio2', risvolto, 'bordo', OTTONE))


def mazzo(S, C, q, lungo, quanti, pesi, parte='erba', colore=ERBA, largo=0.040, apre=0.38, giu=(0, 0, -1), corda=True):
    """Erbe legate a mazzo: foglie lunghe attorno a un gambo, da `q` verso `giu`."""
    u = S.u
    g = Vector(giu).normalized()
    x = g.cross(Vector((0.3, 1, 0.1))).normalized()
    y = g.cross(x)
    for k in range(quanti):
        a = 2 * math.pi * k / quanti + 0.4
        l = lungo * (0.72 + 0.28 * ((k * 0.61803) % 1.0)) * u
        d = (g + (x * math.cos(a) + y * math.sin(a)) * apre * (0.55 + 0.45 * ((k * 0.37) % 1.0))).normalized()
        S.lama(C, parte, q + d * 0.012 * u, q + d * l, largo * u, x * math.cos(a) + y * math.sin(a), spessore=0.004 * u, colore=colore, pesi=pesi, n=5,
               forma=lambda t: 0.16 + 0.84 * math.sin(math.pi * min(1.0, 0.06 + 0.92 * t)) ** 1.3)
    if corda:
        S.tubo(C, 'corda', [q - g * 0.050 * u, q - g * 0.014 * u, q + g * 0.018 * u, q + g * 0.034 * u], [0.006 * u, 0.013 * u, 0.017 * u, 0.012 * u], A.CORDA, lati=6, pesi=pesi)


def fiala(S, C, q, r, pesi, colore, parte='gemma', giu=(0, 0, -1)):
    """Una boccetta tonda col tappo, appesa a testa in su."""
    u = S.u
    g = Vector(giu).normalized()
    c = q + g * (0.030 + r) * u
    S.sfera(C, parte, c, r * u, colore, pesi=pesi, seg=(8, 6), scala=(1, 1, 1.15))
    S.tubo(C, 'cuoio2', [q, c - g * r * 0.8 * u], [r * 0.42 * u, r * 0.34 * u], NERO, lati=6, pesi=pesi)


def cerchio(c, r, n, su=SU, quanti=16):
    lato, alto, _ = K._assi(n, su)
    return [Vector(c) + (lato * math.cos(2 * math.pi * k / quanti) + alto * math.sin(2 * math.pi * k / quanti)) * r for k in range(quanti)]


def cassetta(S, C, parte, colore, c, mezzi, R, pesi):
    """Un parallelepipedo: libri, serrature, teste di martello. `mezzi`: mezze misure in u lungo i tre assi di R."""
    M = Matrix.Translation(Vector(c)) @ R @ Matrix.Diagonal((mezzi[0] * 2 * S.u, mezzi[1] * 2 * S.u, mezzi[2] * 2 * S.u, 1))
    S.mesh_primitiva(C, parte, lambda bm: bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True), colore, pesi, M)


def libro(S, C, a, z, grande=1.0):
    """Il registro incatenato al fianco, coi fermagli d'ottone."""
    u = S.u
    p = A._attorno(S, z, a, 0.100)
    R = A._verso(SU, S.dir(a))
    P = fianco(S, a)
    cassetta(S, C, 'cuoio2', NERO, p, (0.070 * grande, 0.030 * grande, 0.092 * grande), R, P)
    cassetta(S, C, 'carta', CARTA, p + S.dir(a + 90) * 0.010 * u, (0.066 * grande, 0.022 * grande, 0.084 * grande), R, P)
    for s in (1, -1):
        cassetta(S, C, 'bordo', OTTONE, p + SU * s * 0.052 * grande * u, (0.073 * grande, 0.034 * grande, 0.010), R, P)
    A.catena(S, C, [A._attorno(S, z + 0.16 * u, a - 22, 0.052), p + SU * 0.105 * grande * u, A._attorno(S, z + 0.16 * u, a + 22, 0.052)], 0.012, FERRO, ANCA)


def chiavi(S, C, a, z, r=0.062, quante=5):
    """Un cerchio di ferro con le chiavi grosse: da lontano si vede che è lei a tenere la cassa."""
    u = S.u
    n = S.dir(a)
    P = fianco(S, a)
    c = A._attorno(S, z, a, 0.086)
    S.tubo(C, 'piastre', cerchio(c, r * u, n), 0.0085 * u, FERRO, lati=5, pesi=P, chiuso=True)
    lato, su, _ = K._assi(n)
    for k in range(quante):
        f = math.radians(-90 + (k - (quante - 1) / 2) * 30)
        q = c + (lato * math.cos(f) + su * math.sin(f)) * r * u
        d = (Vector((0, 0, -1)) + lato * math.cos(f) * 0.42 + n * 0.10 * (k % 2)).normalized()
        l = (0.115 + 0.030 * ((k * 2) % 3) / 2) * u
        parte, col = ('bordo', OTTONE) if k % 2 else ('piastre', FERRO)
        S.tubo(C, parte, cerchio(q + d * 0.018 * u, 0.018 * u, n + lato * 0.5, su, 8), 0.0055 * u, col, lati=4, pesi=P, chiuso=True)
        S.tubo(C, parte, [q + d * 0.036 * u, q + d * l], 0.0078 * u, col, lati=5, pesi=P)
        t = d.cross(n).normalized()
        for j, w in enumerate((0.030, 0.022)):
            e = q + d * (l - (0.010 + 0.024 * j) * u)
            S.tubo(C, parte, [e, e + t * w * u], 0.0072 * u, col, lati=4, pesi=P)


def rotolo(S, C, a, b, r, pesi, tappi=('cuoio2', NERO)):
    """Un rotolo di carta fra due punti, coi cappucci di cuoio e un laccio."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    S.tubo(C, 'carta', [a, b], r, CARTA, lati=10, pesi=pesi)
    for q, v in ((a, d), (b, -d)):
        S.tubo(C, tappi[0], [q - v * r * 0.35, q + v * r * 1.1], r * 1.22, tappi[1], lati=10, pesi=pesi)
    m = a.lerp(b, 0.5)
    S.tubo(C, 'regno', [m - d * r * 0.45, m + d * r * 0.45], r * 1.12, (1, 1, 1), lati=10, pesi=pesi)


def spago(S, C, da, a, r=0.006, pesi='corpo', cala=0.0, parte='corda', colore=A.CORDA):
    da, a = Vector(da), Vector(a)
    S.tubo(C, parte, [da.lerp(a, k / 4) - SU * cala * S.u * math.sin(math.pi * k / 4) for k in range(5)], r * S.u, colore, lati=4, pesi=pesi)


SCHIENA = {'chest': 0.78, 'spine': 0.22}


def dietro(S, z, x, stacco):
    """Un punto dietro la schiena alla quota z, spostato di x (in u) verso sinistra."""
    hit = S.bvh.ray_cast(Vector((x * S.u, 2.0, z)), Vector((0, -1, 0)))[0]
    return Vector((x * S.u, (hit.y if hit else S.centro(z).y + 0.10 * S.u) + stacco * S.u, z))


# ------------------------------------------------------------------ le donne
def erbe(S, T, C):
    """Chi raccoglie erbe: camicia di lino con le spalle fuori, bustino allacciato, la gonna aperta sulla gamba per camminare nei rovi, il grembiule macchiato. Mazzi appesi, boccette,
    il falcetto, e in spalla la gerla coi rami."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C)
    stivali(S, C, 0.27)
    busto(S, C, 'lino', LINO, zv + 0.01 * u, S.z_ascella + 0.066 * u, 0.019, orlo=(0.009 * u, 'lino', LINO))
    manica(S, C, 'lino', LINO, 0.24, 0.80, 0.030)
    gonna(S, C, 'stoffa', zf, S.z_caviglia + 0.17 * u, SPACCO, orlo=(0.050 * u, 'stoffa2', (1, 1, 1)))
    busto(S, C, 'cuoio', CUOIO, zf - 0.010 * u, S.z_ascella - 0.030 * u, 0.030, apre=0.022, spessore=0.005, orlo=(0.0065 * u, 'cuoio2', NERO))
    lacci(S, C, zf + 0.050 * u, S.z_ascella - 0.045 * u, 5, mezzo=12, stacco=0.040)
    gonna(S, C, 'tela', zf + 0.012 * u, S.z_ginocchio - 0.10 * u, [-101], 48, gioco=0.050, colore=TELA, sopra=(C, 'stoffa'), vivo=0.5)
    K.cintura(S, C, 'cuoio2', NERO, zf + 0.012 * u, alto=0.050, stacco=0.056, fibbia=('bordo', OTTONE, 0.036))
    A.drappo(S, C, 'regno', [38], 46, zf, 0.40, gioco=0.075, strappi=2)
    # i mazzi: due freschi davanti alla gamba, uno secco e uno fresco di qua
    for a, giu, col, parte, l in ((-46, 0.052, ERBA, 'erba', 0.25), (-20, 0.060, SECCA, 'secca', 0.21), (-146, 0.052, SECCA, 'secca', 0.24), (-168, 0.060, ERBA, 'erba', 0.20)):
        mazzo(S, C, A._attorno(S, zf - giu * u, a, 0.088), l, 7, fianco(S, a), parte, col)
    # il falcetto, infilato in cintura sul fianco destro
    q = A._attorno(S, zf + 0.02 * u, 172, 0.092)
    P = fianco(S, 172)
    S.tubo(C, 'legno', [q + Vector((0, -0.035, 0.085)) * u, q + Vector((0, 0.010, -0.050)) * u], [0.013 * u, 0.011 * u], LEGNO, lati=6, pesi=P)
    A.lama_piega(S, C, A._curva([q + Vector((0, 0.010, -0.050)) * u, q + Vector((0, 0.100, -0.110)) * u, q + Vector((0, 0.120, -0.225)) * u, q + Vector((0, 0.030, -0.300)) * u], 9),
                 [0.022, 0.030, 0.034, 0.036, 0.034, 0.030, 0.024, 0.016, 0.004], (1, 0, 0), parte='acciaio', colore=A.ACCIAIO, pesi=P)
    for a, giu in ((-69, 0.030), (-59, 0.062)):                            # due boccette accanto alla fibbia
        q = A._attorno(S, zf - giu * u, a, 0.082)
        spago(S, C, A._attorno(S, zf + 0.01 * u, a, 0.072), q, 0.0045, fianco(S, a))
        fiala(S, C, q, 0.0215, fianco(S, a), (0.10, 0.34, 0.07))
    gerla(S, C)


def gerla(S, C):
    """La gerla di vimini in spalla, piena di rami e di foglie che le spuntano ai lati della testa."""
    u = S.u
    z0, z1 = S.z_vita - 0.005 * u, S.z_spalla + 0.045 * u
    sotto, sopra = dietro(S, z0, 0, 0.115), dietro(S, z1, 0, 0.150)
    righe = []
    for k in range(8):
        t = k / 7
        c = sotto.lerp(sopra, t)
        r = (0.088 + 0.060 * t ** 0.8 + 0.005 * (k % 2)) * u
        righe.append([c + Vector((math.cos(2 * math.pi * i / 16) * r * 1.12, math.sin(2 * math.pi * i / 16) * r * 0.86, 0)) for i in range(16)])
    S.griglia(C, 'corda', righe, VIMINI, chiusa=True, spessore=0.007 * u, pesi=SCHIENA, fuori=lambda p: Vector((p.x, p.y - sotto.lerp(sopra, 0.5).y, 0)))
    S.griglia(C, 'corda', [[sotto + (p - sotto) * 0.02 for p in righe[0]], righe[0]], VIMINI, chiusa=True, pesi=SCHIENA, fuori=lambda p: -SU)
    for k in (0, 3, 7):
        S.tubo(C, 'cuoio2', [p + (p - sotto.lerp(sopra, k / 7)).normalized() * 0.004 * u for p in righe[k]], 0.0095 * u, NERO, lati=5, pesi=SCHIENA, chiuso=True)
    for s in (1, -1):                                                      # le cinghie: dall'orlo della gerla sopra la spalla e sotto l'ascella
        guida = [sopra + Vector((s * 0.085, -0.12, -0.02)) * u, Vector((s * 0.105 * u, 0.02 * u, S.z_collo + 0.02 * u)), Vector((s * 0.120 * u, -0.30, S.z_spalla - 0.05 * u)),
                 Vector((s * 0.150 * u, -0.30, S.z_ascella - 0.03 * u)), Vector((s * 0.30, -0.02, S.z_ascella - 0.10 * u)), sotto + Vector((s * 0.080, -0.09, 0.07)) * u]
        S.striscia(C, 'cuoio2', guida, 0.034 * u, stacco=0.026 * u, spessore=0.005 * u, colore=NERO, n=20)
    bocca = sopra + SU * 0.004 * u
    for k in range(9):                                                     # i rami: si aprono dietro la testa
        a = 2 * math.pi * k / 9 + 0.35
        d = Vector((math.cos(a) * 0.55, 0.16 + math.sin(a) * 0.22, 1.0)).normalized()
        q = bocca + Vector((math.cos(a) * 0.070, math.sin(a) * 0.050, -0.02)) * u
        l = (0.20 + 0.11 * ((k * 0.618) % 1.0)) * u
        S.tubo(C, 'legno', [q, q + d * l * 0.6, q + d * l + SU * 0.01 * u], [0.0085 * u, 0.0065 * u, 0.003 * u], LEGNO, lati=5, pesi=SCHIENA)
        for j in range(4):
            t = 0.42 + 0.19 * j
            v = (d * 0.7 + Vector((math.cos(a + 2.2 * j), math.sin(a + 2.2 * j), 0.15)) * 0.9).normalized()
            S.lama(C, 'erba' if (k + j) % 3 else 'secca', q + d * l * t, q + d * l * t + v * 0.085 * u, 0.044 * u, d.cross(v), spessore=0.004 * u, colore=ERBA if (k + j) % 3 else SECCA, pesi=SCHIENA, n=4,
                   forma=lambda x: 0.10 + 0.90 * math.sin(math.pi * min(1.0, 0.05 + 0.95 * x)))


def scriba(S, T, C):
    """Chi scrive gli incarichi: la veste incrociata con le maniche larghe legate dietro, la fascia alta in vita, i rotoli a ventaglio sulla schiena, i pennelli in cintura e le
    carte da consegnare che pendono dal fianco."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C)
    stivali(S, C, 0.24)
    K.veste_busto(S, C, 'stoffa', (1, 1, 1), zf - 0.02 * u, scollo=0.15, maniche=0.10, collo=(0.045, 'lino', LINO), stacco=0.016)
    for s in 'LR':                                                         # le maniche a campana, corte: con quelle lunghe si sporca d'inchiostro
        a, b = S.ossa('forearm_' + s)
        S.arto(C, 'stoffa', [a, b], 0.0, 0.62, nv=7, na=20, colore=(1, 1, 1), spessore=0.004 * u,
               stacco=lambda t, ang: (0.020 + 0.085 * K._lim(t / 0.62, 0, 1) ** 1.4 * (1 + 0.12 * math.sin(math.radians(ang) * 5))) * u, rmax=0.12, drappo=0.0)
        S.arto(C, 'lino', [a, b], 0.585, 0.63, nv=2, na=20, colore=LINO, spessore=0.004 * u, stacco=0.106 * u, rmax=0.12, drappo=0.0)
        K.spirale(S, C, 'lino', LINO, 'forearm_' + s, 0.50, 0.95, giri=4, stacco=0.010)
    gonna(S, C, 'stoffa2', zf, S.z_caviglia + 0.12 * u, OTTO, gioco=0.026)
    gonna(S, C, 'stoffa', zf + 0.02 * u, S.z_ginocchio - 0.06 * u, [-90, 90], 74, gioco=0.046, orlo=(0.035 * u, 'lino', LINO), sopra=(C, 'stoffa2'))
    K.cintura(S, C, 'fascia', (1, 1, 1), zv - 0.005 * u, alto=0.150, stacco=0.030)
    for dz in (0.030, -0.030):
        S.tubo(C, 'corda', [A._attorno(S, zv + (dz - 0.005) * u, a, 0.040) for a in range(0, 360, 15)], 0.0075 * u, A.CORDA, lati=5, chiuso=True)
    # i rotoli sulla schiena, a ventaglio
    for k, (x0, x1, su, r) in enumerate(((0.105, -0.180, 0.150, 0.033), (0.060, -0.075, 0.215, 0.030), (-0.020, 0.050, 0.175, 0.034), (-0.085, 0.160, 0.110, 0.029))):
        z0, z1 = zv + 0.045 * u, S.z_spalla + su * u
        fuori = 0.060 + 0.050 * (k % 2)
        rotolo(S, C, dietro(S, z0, x0, fuori), Vector((x1 * u, dietro(S, S.z_spalla - 0.05 * u, x1 * 0.6, fuori + 0.018).y, z1)), r * u, SCHIENA)
    tasca = []                                                             # la tasca di cuoio dove stanno infilati, e la cinghia che la regge
    for k in range(5):
        z = zv + (0.020 + 0.032 * k) * u
        tasca.append([Vector((math.cos(math.radians(f)) * (0.150 + 0.004 * k) * u, dietro(S, z, 0, 0.012).y + math.sin(math.radians(f)) * (0.118 + 0.006 * k) * u, z)) for f in range(0, 181, 15)])
    S.griglia(C, 'cuoio', tasca, CUOIO, spessore=0.006 * u, pesi={'spine': 0.7, 'chest': 0.3}, fuori=lambda p: Vector((p.x, p.y - S.centro(zv).y, 0)))
    S.tubo(C, 'cuoio2', [q + S.fuori(q) * 0.004 * u for q in tasca[-1]], 0.009 * u, NERO, lati=5, pesi={'spine': 0.7, 'chest': 0.3})
    K.bandoliera(S, C, 'cuoio', CUOIO, da_destra=True, largo=0.040, stacco=0.030)
    # i pennelli in cintura, le carte da consegnare, il calamaio
    for k, a in enumerate((-48, -41, -34)):
        q = A._attorno(S, zv - 0.02 * u, a, 0.046)
        d = Vector((0.10 - 0.09 * k, -0.05, 1)).normalized()
        P = {'spine': 0.6, 'hips': 0.4}
        S.tubo(C, 'legno', [q - d * 0.07 * u, q + d * 0.115 * u], 0.0070 * u, LEGNO, lati=5, pesi=P)
        S.tubo(C, 'cuoio2', [q + d * 0.115 * u, q + d * 0.135 * u, q + d * 0.170 * u], [0.0085 * u, 0.0105 * u, 0.0015 * u], NERO, lati=5, pesi=P)
    for a, l in ((-140, 0.24), (-128, 0.31), (-32, 0.20), (-20, 0.29), (-8, 0.22)):
        S.falde(C, 'carta', [a], 9, zf + 0.012 * u, l * u, apri=0.03 * u, cols=2, gioco=0.066 * u, colore=CARTA, spessore=0.0, coscia=0.85, stinco=0.4, vivo=0.8)
    q = A._attorno(S, zf - 0.035 * u, 176, 0.080)
    fiala(S, C, q, 0.030, fianco(S, 176), NERO, 'cuoio2')


def cassa(S, T, C):
    """Chi tiene il deposito: camicia con le maniche rimboccate, panciotto di cuoio, il grembiule corto, il cerchio delle chiavi, il registro incatenato e un lucchetto al collo."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C)
    stivali(S, C, 0.24)
    K.veste_busto(S, C, 'lino', LINO, zf - 0.02 * u, scollo=0.18, scollo_l=46, maniche=-0.12, stacco=0.015, collo=(0.036, 'fascia', (1, 1, 1)))
    for s in 'LR':                                                         # il rimbocco al gomito
        a, b = S.ossa('upper_arm_' + s)
        S.arto(C, 'lino', [a, b], 0.80, 0.99, nv=5, na=18, colore=LINO, stacco=lambda t, ang: (0.026 + 0.010 * math.sin((t - 0.80) / 0.19 * math.pi * 2.6)) * u, spessore=0.005 * u, rmax=0.13)
    gonna(S, C, 'stoffa', zf, S.z_caviglia + 0.12 * u, OTTO, orlo=(0.040 * u, 'stoffa2', (1, 1, 1)))
    busto(S, C, 'cuoio', CUOIO, zf - 0.015 * u, S.z_ascella + 0.050 * u, 0.028, apre=0.050, spessore=0.005, orlo=(0.007 * u, 'cuoio2', NERO))
    for k in range(4):                                                     # i lacci corti del panciotto, coi bottoni d'ottone
        z = zf + (0.075 + 0.055 * k) * u
        p, q = (K._sul_busto(S, z, -90 + s * 17, 0.036 * u)[0] for s in (-1, 1))
        spago(S, C, p, q, 0.005, cala=0.008)
        for w in (p, q):
            S.borchia(C, 'bordo', w, 0.012 * u, S.fuori(w), colore=OTTONE)
    gonna(S, C, 'cuoio', zf + 0.01 * u, S.z_ginocchio + 0.09 * u, [-90], 88, gioco=0.050, colore=CUOIO, sopra=(C, 'stoffa'), vivo=0.0, orlo=(0.018 * u, 'cuoio2', NERO))
    K.cintura(S, C, 'cuoio2', NERO, zf + 0.012 * u, alto=0.056, stacco=0.058, fibbia=('bordo', OTTONE, 0.042))
    chiavi(S, C, -28, zf - 0.075 * u)
    libro(S, C, 178, zf - 0.13 * u)
    # la borsa dei denari, con la bocca legata
    q = A._attorno(S, zf - 0.085 * u, -138, 0.092)
    P = fianco(S, -138)
    S.sfera(C, 'tela', q, 0.052 * u, TELA, pesi=P, seg=(10, 7), scala=(1, 0.85, 1.05))
    S.tubo(C, 'tela', [q + SU * 0.040 * u, q + SU * 0.062 * u, q + SU * 0.090 * u], [0.026 * u, 0.014 * u, 0.028 * u], TELA, lati=9, pesi=P)
    S.tubo(C, 'corda', cerchio(q + SU * 0.062 * u, 0.018 * u, SU, Vector((1, 0, 0)), 8), 0.006 * u, A.CORDA, lati=4, pesi=P, chiuso=True)
    # il lucchetto, appeso a una catena
    giro = K.anello_collo(S, 0.155 * u, 0.026 * u, n=36)
    A.catena(S, C, giro, 0.0105, FERRO, chiusa=True)
    p = giro[0] + S.fuori(giro[0]) * 0.014 * u - SU * 0.050 * u
    cassetta(S, C, 'piastre', FERRO, p, (0.028, 0.012, 0.026), Matrix.Identity(4), A.CORPO)
    S.tubo(C, 'piastre', [p + Vector((math.cos(math.radians(f)) * 0.018, 0, 0.024 + math.sin(math.radians(f)) * 0.024)) * u for f in range(0, 181, 30)], 0.0055 * u, FERRO, lati=5, pesi=A.CORPO)
    S.borchia(C, 'bordo', p - Vector((0, 0.013, 0.004)) * u, 0.009 * u, AVANTI, colore=OTTONE, pesi=A.CORPO)


def lanternina(S, C, q, r, alto, pesi, luce=(1.0, 0.50, 0.15)):
    """Una lanterna da viaggio appesa a q: due piatti di ferro, quattro ritti, il lume dentro."""
    u = S.u
    cima, fondo = q - SU * 0.030 * u, q - SU * (0.030 + alto) * u
    S.tubo(C, 'piastre', cerchio(q - SU * 0.012 * u, 0.016 * u, AVANTI, SU, 8), 0.0045 * u, FERRO, lati=4, pesi=pesi, chiuso=True)
    S.tubo(C, 'piastre', [cima + SU * 0.018 * u, cima, cima - SU * 0.010 * u], [r * 0.25 * u, r * 1.25 * u, r * 1.12 * u], FERRO, lati=6, pesi=pesi)
    S.tubo(C, 'piastre', [fondo + SU * 0.012 * u, fondo], [r * 1.05 * u, r * 1.18 * u], FERRO, lati=6, pesi=pesi)
    for k in range(6):
        d = S.dir(60 * k)
        S.tubo(C, 'piastre', [cima + d * r * u, fondo + d * r * u], 0.0042 * u, FERRO, lati=4, pesi=pesi)
    S.sfera(C, 'gemma', (cima + fondo) / 2, r * 0.72 * u, luce, pesi=pesi, seg=(8, 6), scala=(1, 1, alto / r * 0.60))


def via(S, T, C):
    """Chi porta gli altri lontano: tunica corta sui calzoni larghi, fasce agli stinchi, la mantellina, il cappello di paglia appeso sulla schiena sopra la coperta arrotolata, una lanterna
    e le carte in cintura."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C, largo=0.022, pieghe=0.014, infilati=0.52)
    stivali(S, C, 0.24)
    for s in 'LR':
        K.spirale(S, C, 'lino', LINO, 'shin_' + s, 0.07, 0.43, giri=5, stacco=0.029)
    K.veste_busto(S, C, 'stoffa', (1, 1, 1), zf - 0.02 * u, scollo=0.15, maniche=-0.55, collo=(0.044, 'fascia', (1, 1, 1)), stacco=0.017)
    gonna(S, C, 'stoffa', zf, S.z_ginocchio + 0.05 * u, [-137, -43, 43, 137], 76, gioco=0.030, orlo=(0.030 * u, 'fascia', (1, 1, 1)), vivo=0.8, stinco=0.0)
    K.cintura(S, C, 'cuoio', CUOIO, zf + 0.035 * u, alto=0.085, stacco=0.036, fibbia=('bordo', OTTONE, 0.040))
    K.sciarpa(S, C, 'lino', LINO, 0.045 * u, 0.032 * u, 0.80)
    K.mantello_lacero(S, C, 'regno', (1, 1, 1), zv - 0.03 * u, largo=128, stacco=0.045 * u, cols=17, strappo=0.12, seme=7)
    K.bracciale(S, C, 'cuoio', CUOIO, 0.34, 0.95, stacco=0.014, file=2)
    # la coperta arrotolata, di traverso sulle reni
    z = zf + 0.075 * u
    y = dietro(S, z, 0, 0.075).y + 0.045 * u
    P = {'hips': 0.45, 'spine': 0.55}
    S.tubo(C, 'tela', [Vector((x * u, y - 0.55 * x * x * u, z)) for x in (-0.215, -0.21, -0.12, 0.0, 0.12, 0.21, 0.215)], [0.030 * u, 0.056 * u, 0.060 * u, 0.058 * u, 0.060 * u, 0.056 * u, 0.030 * u], TELA, lati=10, pesi=P)
    for x in (-0.115, 0.115):
        S.tubo(C, 'cuoio2', cerchio((x * u, y - 0.55 * x * x * u, z), 0.0645 * u, (1, 0, 0), SU, 12), 0.0085 * u, NERO, lati=5, pesi=P, chiuso=True)
        S.striscia(C, 'cuoio2', [Vector((x * u, y - 0.06 * u, z + 0.03 * u)), dietro(S, zv + 0.10 * u, x * 0.9, 0.055), dietro(S, S.z_ascella, x * 0.95, 0.055)], 0.026 * u, proietta=False, spessore=0.004 * u, colore=NERO,
                   normali=[Vector((0, 1, 0))] * 3)
    # il cappello, col laccio al collo
    c = dietro(S, S.z_ascella + 0.015 * u, 0, 0.085)
    n = Vector((0, 1, 0.30)).normalized()
    lato, su, _ = K._assi(n, SU)
    righe = []
    for r, h in ((0.262, -0.012), (0.258, 0.0), (0.190, 0.040), (0.115, 0.082), (0.050, 0.118), (0.004, 0.132)):
        righe.append([c + (lato * math.cos(2 * math.pi * k / 20) + su * math.sin(2 * math.pi * k / 20)) * r * (1 + 0.012 * (-1) ** k) * u + n * h * u for k in range(20)])
    S.griglia(C, 'corda', righe, (0.225, 0.165, 0.075), chiusa=True, spessore=0.007 * u, pesi=SCHIENA, fuori=lambda p: n)
    S.tubo(C, 'cuoio2', [p + n * 0.004 * u for p in righe[3]], 0.0075 * u, NERO, lati=5, pesi=SCHIENA, chiuso=True)
    for s in (1, -1):
        spago(S, C, c + (su * 0.10 + lato * s * 0.09) * u, S.ossa('neck')[0] + Vector((s * 0.085, 0.03, 0.055)) * u, 0.0055, A.CORPO)
    # in cintura: la lanterna, le carte dei sentieri, tre sonagli
    lanternina(S, C, A._attorno(S, zf - 0.005 * u, -38, 0.108), 0.034, 0.082, fianco(S, -38))
    p, q = A._attorno(S, zf + 0.045 * u, -150, 0.092), A._attorno(S, zf - 0.190 * u, -172, 0.150)
    rotolo(S, C, q, p, 0.026 * u, fianco(S, -165))
    rotolo(S, C, q + Vector((0.004, 0.055, 0.012)) * u, p + Vector((-0.010, 0.050, 0.020)) * u, 0.022 * u, fianco(S, -165))
    for k, a in enumerate((-66, -59, -52)):
        K.sonaglio(S, C, A._attorno(S, zf - (0.004 + 0.016 * k) * u, a, 0.056), 0.014 * u, ANCA, OTTONE)


def giacca(S, C, parte, colore, z0, maniche=0.2, apre=0.05, svaso=0.045, su=0.0, stacco=0.028, orlo=None, spessore=0.005):
    """Una giacca aperta davanti, coi risvolti che si allargano salendo."""
    u = S.u
    cy = S.B['spine'].head_local.y
    fa = S.B['forearm_L']
    lim = fa.head_local.x + (fa.tail_local.x - fa.head_local.x) * maniche

    def campo(co):
        f = min(co.z - z0, S.z_collo + su * u - co.z, lim - abs(co.x))
        if co.y < cy + 0.02 * u and abs(co.x) < 0.2 * u:
            k = K._lim((co.z - S.z_vita) / (S.z_collo - S.z_vita), 0, 1)
            f = min(f, abs(co.x) - (apre + svaso * k) * u)
        return f
    return S.guscio(C, parte, campo, stacco * u, colore, spessore=spessore * u, liscia=8, seme=(0, 0.5, S.z_vita + 0.1 * u), bordo=orlo)


def tamburo(S, C, c, asse, r, alto, pesi):
    u = S.u
    n = Vector(asse).normalized()
    lato, su, _ = K._assi(n)
    giro = lambda k, h: [Vector(c) + (lato * math.cos(2 * math.pi * i / 18) + su * math.sin(2 * math.pi * i / 18)) * k * r * u + n * h * alto * u for i in range(18)]
    S.griglia(C, 'legno', [giro(k, h) for k, h in ((1.0, -0.5), (1.09, -0.25), (1.12, 0.0), (1.09, 0.25), (1.0, 0.5))], (0.170, 0.040, 0.022), chiusa=True, pesi=pesi, fuori=lambda p: (p - Vector(c)) - n * (p - Vector(c)).dot(n))
    for s in (1, -1):
        S.griglia(C, 'carta', [giro(1.02, s * 0.5), giro(0.985, s * 0.53), giro(0.5, s * 0.545), giro(0.02, s * 0.55)], (0.400, 0.330, 0.205), chiusa=True, pesi=pesi, fuori=lambda p, s=s: n * s)
        S.tubo(C, 'cuoio2', giro(1.045, s * 0.46), 0.011 * u, NERO, lati=5, pesi=pesi, chiuso=True)
        for i in range(0, 18, 2):
            p = giro(1.055, s * 0.36)[i]
            S.borchia(C, 'bordo', p, 0.0085 * u, (p - Vector(c)) - n * (p - Vector(c)).dot(n), colore=OTTONE, pesi=pesi, lati=5)


def banditrice(S, T, C):
    """Chi grida il mercato: la giacca lunga del regno aperta sul bustino, la fascia annodata, gli stivali alti, il tamburo al fianco coi suoi legni, una campana e i nastri sulle spalle."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C)
    K.stivali_nuovi(S, C, 'cuoio2', NERO, 0.46, risvolto=('cuoio', CUOIO), stacco=0.024, cinturino=('cuoio', CUOIO, 'bordo', OTTONE))
    busto(S, C, 'lino', LINO, zf - 0.01 * u, S.z_ascella + 0.066 * u, 0.015, orlo=(0.008 * u, 'lino', LINO))
    busto(S, C, 'cuoio', CUOIO, zf - 0.02 * u, S.z_ascella + 0.010 * u, 0.022, apre=0.020, spessore=0.004, orlo=(0.006 * u, 'cuoio2', NERO))
    lacci(S, C, zf + 0.050 * u, S.z_ascella - 0.020 * u, 6, mezzo=11, stacco=0.031)
    giacca(S, C, 'regno', (1, 1, 1), zf - 0.02 * u, maniche=0.42, apre=0.085, svaso=0.030, su=-0.004, stacco=0.034, orlo=(0.011 * u, 'fascia', (1, 1, 1)))
    gonna(S, C, 'regno', zf + 0.005 * u, S.z_ginocchio - 0.10 * u, [58, 90, 122], 36, apri=0.150, gioco=0.040, orlo=(0.045 * u, 'fascia', (1, 1, 1)), vivo=0.7, stinco=0.0)
    gonna(S, C, 'regno', zf + 0.005 * u, S.z_ginocchio + 0.06 * u, [16, 164], 44, apri=0.120, gioco=0.036, orlo=(0.045 * u, 'fascia', (1, 1, 1)), vivo=0.7, stinco=0.0)
    for s in 'LR':                                                         # i polsini alti, risvoltati
        a, b = S.ossa('forearm_' + s)
        S.arto(C, 'fascia', [a, b], 0.26, 0.50, nv=4, na=18, colore=(1, 1, 1), stacco=lambda t, ang: (0.040 + 0.020 * (0.50 - t) / 0.24) * u, spessore=0.005 * u, rmax=0.13)
    K.cintura(S, C, 'stoffa', (1, 1, 1), zf + 0.045 * u, alto=0.105, stacco=0.046)
    A.drappo(S, C, 'stoffa', [-140], 30, zf + 0.02 * u, 0.46, gioco=0.072, strappi=2)
    S.sfera(C, 'stoffa', A._attorno(S, zf + 0.030 * u, -140, 0.066), 0.032 * u, (1, 1, 1), pesi=ANCA, seg=(8, 6), scala=(1, 1, 0.8))
    K.cintura(S, C, 'cuoio2', NERO, zf + 0.045 * u, alto=0.032, stacco=0.056, fibbia=('bordo', OTTONE, 0.034))
    c = A._attorno(S, zf - 0.105 * u, -6, 0.215)
    P = fianco(S, -6)
    tamburo(S, C, c, (0.16, -0.12, 1), 0.128, 0.165, P)
    P0, _ = K.bandoliera(S, C, 'cuoio2', NERO, da_destra=True, largo=0.044, stacco=0.050, spalla=0.040)
    for a in (-30, 24):
        spago(S, C, A._attorno(S, zf + 0.055 * u, a, 0.062), c + Vector((0.010, (-0.10 if a < 0 else 0.10), 0.085)) * u, 0.008, P, parte='cuoio2', colore=NERO)
    for k, a in enumerate((-116, -108)):                                   # i legni del tamburo, infilati nella fascia
        q = A._attorno(S, zf + 0.05 * u, a, 0.066)
        d = Vector((-0.20 - 0.12 * k, -0.10, 1)).normalized()
        S.tubo(C, 'corda', [q - d * 0.150 * u, q + d * 0.165 * u], 0.0095 * u, (0.300, 0.190, 0.085), lati=6, pesi=ANCA)
        S.sfera(C, 'corda', q + d * 0.172 * u, 0.0185 * u, (0.300, 0.190, 0.085), pesi=ANCA, seg=(7, 5))
    q = A._attorno(S, zf - 0.015 * u, 176, 0.092)                          # la campana
    P = fianco(S, 176)
    S.tubo(C, 'legno', [q + SU * 0.050 * u, q - SU * 0.020 * u], 0.013 * u, (0.170, 0.040, 0.022), lati=6, pesi=P)
    prof = ((0.014, -0.020), (0.030, -0.030), (0.036, -0.062), (0.044, -0.092), (0.062, -0.112), (0.056, -0.112), (0.034, -0.080))
    S.griglia(C, 'bordo', [[q + Vector((math.cos(2 * math.pi * k / 12) * r, math.sin(2 * math.pi * k / 12) * r, h)) * u for k in range(12)] for r, h in prof], OTTONE, chiusa=True, pesi=P, fuori=lambda p: Vector((p.x - q.x, p.y - q.y, 0.01)))
    for s in 'LR':                                                         # i nastri delle feste passate, cuciti sulle spalle
        a, b = S.ossa('upper_arm_' + s)
        for k in range(5):
            base = a.lerp(b, 0.10 + 0.085 * k)
            hit = S.bvh.ray_cast(base + SU * 0.4 * u, -SU)[0] or base
            parte = ('fascia', 'stoffa', 'lino')[k % 3]
            y = 0.030 * (1 if k % 2 else -1)
            l = (0.20 + 0.05 * ((k * 2) % 3)) * u
            pts = [hit + Vector((0, 0, 0.040)) * u, hit + Vector((0, y * 1.6, 0.036)) * u, hit + Vector((0, y * 2.9, 0.036)) * u - SU * l * 0.42, hit + Vector((0, y * 2.7, 0.036)) * u - SU * l]
            S.striscia(C, parte, A._curva(pts, 8), [w * u for w in (0.030, 0.034, 0.036, 0.036, 0.034, 0.032, 0.028, 0.008)], proietta=False, spessore=0.003 * u, colore=LINO if parte == 'lino' else (1, 1, 1), pesi=A._pesi_spalla(s),
                       normali=[Vector((0, y, 0.02 if j > 2 else 0.05)) for j in range(8)])


def vedova(S, T, C):
    """Chi vende le gemme del marito: tutta in nero, accollata, col velo in testa e il mantello fino al ginocchio. Le pietre non le porta: pendono dalla cintura, una per catena, in vendita."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C)
    stivali(S, C, 0.24, colore=NERO)
    K.veste_busto(S, C, 'stoffa', (1, 1, 1), zf - 0.02 * u, scollo=0.0, alto=0.030, maniche=0.90, stacco=0.015)
    a, b = S.ossa('neck')
    S.arto(C, 'stoffa', [a, b], -0.12, 0.62, nv=4, na=24, colore=(1, 1, 1), stacco=lambda t, ang: (0.014 + 0.010 * max(0.0, t)) * u, spessore=0.004 * u, rmax=0.12)
    S.arto(C, 'fascia', [a, b], 0.56, 0.65, nv=2, na=24, colore=(1, 1, 1), stacco=0.023 * u, spessore=0.004 * u, rmax=0.12)
    for s in 'LR':
        a, b = S.ossa('forearm_' + s)
        S.arto(C, 'fascia', [a, b], 0.80, 0.97, nv=4, na=18, colore=(1, 1, 1), stacco=lambda t, ang: (0.016 + 0.035 * (t - 0.80) / 0.17 * (1 + 0.25 * math.sin(math.radians(ang) * 6))) * u, spessore=0.004 * u, rmax=0.12)
    gonna(S, C, 'stoffa', zf, S.z_caviglia + 0.05 * u, SPACCO, gioco=0.026, orlo=(0.040 * u, 'fascia', (1, 1, 1)))
    K.cintura(S, C, 'stoffa2', (1, 1, 1), zf + 0.075 * u, alto=0.125, stacco=0.027)
    for dz in (0.012, 0.138):
        K.cintura(S, C, 'fascia', (1, 1, 1), zf + dz * u, alto=0.012, stacco=0.033)
    for k in range(8):                                                     # i bottoncini, dal collo alla vita
        p = K._sul_busto(S, zf + (0.17 + 0.046 * k) * u, -90, 0.022 * u)[0]
        S.borchia(C, 'piastre', p, 0.0095 * u, S.fuori(p), colore=FERRO)
    A.cappuccio(S, T, C, parte='stoffa2', stacco=0.022, mezzo=56, sporge=0.034, cade=0.105, coda=0.35, orlo='fascia')
    K.mantello_lacero(S, C, 'stoffa2', (1, 1, 1), S.z_ginocchio - 0.05 * u, largo=136, stacco=0.072 * u, cols=21, strappo=0.24, seme=9)
    # la cintura è una catena, e dalla catena pendono le pietre
    giro = [A._attorno(S, zf + (0.020 + 0.012 * math.sin(math.radians(a * 3))) * u, a, 0.040) for a in range(0, 360, 12)]
    A.catena(S, C, giro, 0.015, FERRO, ANCA, chiusa=True)
    for k, (a, l, parte, col) in enumerate(((-128, 0.150, 'gemma', (0.55, 0.020, 0.030)), (-112, 0.235, 'gemma2', (0.050, 0.120, 0.60)), (-90, 0.300, 'gemma3', (0.030, 0.42, 0.20)),
                                            (-68, 0.215, 'gemma', (0.55, 0.020, 0.030)), (-50, 0.140, 'gemma2', (0.050, 0.120, 0.60)))):
        P = fianco(S, a)
        q0 = A._attorno(S, zf + 0.018 * u, a, 0.050)
        q1 = A._attorno(S, zf - 0.06 * u, a, 0.075) - SU * (l - 0.06) * u + S.dir(a) * 0.10 * l * u          # a piombo: l'anca più giù si allarga, e le catene andavano in fuori come raggi
        A.catena(S, C, [q0.lerp(q1, j / 5) for j in range(6)], 0.0095, FERRO, P)
        S.gemma(C, parte, q1 - SU * 0.024 * u, (0.027 + 0.005 * (k == 2)) * u, S.dir(a), col, pesi=P, alto=0.7, castone=('bordo', OTTONE))
    # e al collo un filo, con un anello d'uomo
    a, _ = S.ossa('neck')
    giro = []
    for i in range(30):
        f = math.radians(-90 + 12 * i)
        dav = max(0.0, -math.sin(f))
        giro.append(K._sul_corpo(S, Vector((a.x, a.y, zc + (0.035 - 0.215 * dav ** 7) * u)) + S.dir(math.degrees(f)) * (0.10 + 0.05 * dav) * u, 0.021 * u))
    S.tubo(C, 'corda', giro, 0.0042 * u, A.CORDA, lati=4, chiuso=True)
    S.tubo(C, 'bordo', cerchio(giro[0] + S.fuori(giro[0]) * 0.006 * u - SU * 0.022 * u, 0.018 * u, AVANTI, SU, 12), 0.0055 * u, OTTONE, lati=5, pesi=A.CORPO, chiuso=True)


def sarta(S, T, C):
    """Chi vende bottoni e giacche altrui: un vestito fatto di avanzi, un telo per colore, una manica lunga e una corta, il metro al collo, le forbici al fianco, la tracolla di bottoni spaiati, i
    rocchetti, e sulla schiena un ago lungo come una spada col suo filo."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C)
    stivali(S, C, 0.24)
    K.veste_busto(S, C, 'stoffa', (1, 1, 1), zf - 0.02 * u, scollo=0.13, spalla=0.90, stacco=0.016, collo=(0.034, 'fascia', (1, 1, 1)))
    manica(S, C, 'stoffa2', (1, 1, 1), 0.10, 0.84, 0.024, lati='L')
    manica(S, C, 'fascia', (1, 1, 1), 0.10, 0.52, 0.026, lati='R')
    avanzi = ('stoffa', 'stoffa2', 'fascia', 'tela', 'regno')
    for k, a in enumerate(OTTO):
        parte = avanzi[(k * 2 + 1) % 5]
        fondo = S.z_caviglia + (0.13 + 0.10 * ((k * 3) % 4) / 3) * u
        gonna(S, C, parte, zf + 0.002 * k * u, fondo, [a], 49, gioco=0.030 + 0.004 * (k % 2), colore=TELA if parte == 'tela' else (1, 1, 1))
    busto(S, C, 'cuoio', CUOIO, zf - 0.015 * u, S.z_ascella - 0.020 * u, 0.027, apre=0.020, spessore=0.005, orlo=(0.0065 * u, 'cuoio2', NERO))
    lacci(S, C, zf + 0.050 * u, S.z_ascella - 0.040 * u, 5, mezzo=11, stacco=0.037, parte='regno', colore=(1, 1, 1))
    for parte, a, z, w, h in (('regno', 52, 0.13, 30, 0.10), ('fascia', 118, 0.20, 26, 0.085), ('stoffa2', 150, 0.12, 24, 0.075)):      # le toppe sul bustino
        S.busto(C, parte, zv + (z - h / 2) * u, zv + (z + h / 2) * u, a - w / 2, a + w / 2, na=5, nv=3, stacco=0.0345 * u, spessore=0.003 * u, colore=(1, 1, 1), drappo=2.0)
    K.cintura(S, C, 'cuoio2', NERO, zf + 0.012 * u, alto=0.050, stacco=0.052, fibbia=('bordo', OTTONE, 0.034))
    # il metro, al collo
    pts = [K._sul_busto(S, zv + 0.10 * u, -112, 0.045 * u)[0], K._sul_busto(S, S.z_ascella + 0.02 * u, -108, 0.034 * u)[0], Vector((-0.075 * u, -0.06 * u, zc + 0.012 * u)), Vector((-0.060 * u, 0.045 * u, zc + 0.045 * u)),
           Vector((0.0, 0.085 * u, zc + 0.045 * u)), Vector((0.060 * u, 0.045 * u, zc + 0.045 * u)), Vector((0.075 * u, -0.06 * u, zc + 0.012 * u)), K._sul_busto(S, S.z_ascella + 0.02 * u, -72, 0.034 * u)[0],
           K._sul_busto(S, zv + 0.18 * u, -70, 0.045 * u)[0]]
    S.striscia(C, 'metro', A._curva(pts, 30), 0.024 * u, stacco=0.028 * u, spessore=0.003 * u, colore=(0.42, 0.30, 0.08))
    # la tracolla dei bottoni
    P0, N0 = K.bandoliera(S, C, 'cuoio2', NERO, da_destra=False, largo=0.044, stacco=0.044, spalla=0.026)
    for k, i in enumerate(range(1, 47, 2)):
        parte, col = (('bordo', OTTONE), ('osso', A.OSSO), ('lacca', (0.22, 0.030, 0.020)))[(k * 2) % 3]
        S.borchia(C, parte, P0[i] + N0[i] * 0.004 * u, (0.0165 + 0.004 * ((k * 3) % 4) / 3) * u, N0[i], alto=0.38, colore=col, pesi=S.pesi_in(P0[i]), lati=7)
    # le forbici, grandi, aperte appena, al fianco destro
    q = A._attorno(S, zf - 0.045 * u, -158, 0.094)
    n, P = S.dir(-158), fianco(S, -158)
    lato = SU.cross(n)
    for s in (1, -1):
        S.tubo(C, 'piastre', cerchio(q + (lato * s * 0.028 + SU * 0.030) * u, 0.026 * u, n, SU, 10), 0.0075 * u, FERRO, lati=5, pesi=P, chiuso=True)
        A.lama_piega(S, C, [q + lato * s * 0.012 * u, q + (lato * -s * 0.002 - SU * 0.060) * u, q + (lato * -s * 0.016 - SU * 0.150) * u, q + (lato * -s * 0.024 - SU * 0.245) * u], [0.022, 0.034, 0.028, 0.004], n, parte='acciaio', colore=A.ACCIAIO, pesi=P)
    S.borchia(C, 'bordo', q - SU * 0.050 * u + n * 0.008 * u, 0.011 * u, n, colore=OTTONE, pesi=P)
    for k, (a, parte) in enumerate(((-58, 'regno'), (-46, 'fascia'), (-34, 'stoffa2'))):       # i rocchetti
        q = A._attorno(S, zf - (0.075 + 0.018 * (k % 2)) * u, a, 0.086)
        P = fianco(S, a)
        spago(S, C, A._attorno(S, zf, a, 0.070), q + SU * 0.030 * u, 0.0045, P)
        S.tubo(C, parte, [q + SU * 0.021 * u, q - SU * 0.021 * u], 0.0235 * u, (1, 1, 1), lati=9, pesi=P)
        for s in (1, -1):
            S.tubo(C, 'legno', [q + SU * s * 0.021 * u, q + SU * s * 0.031 * u], 0.0300 * u, (0.230, 0.140, 0.065), lati=9, pesi=P)
    # il puntaspilli al polso, e l'ago
    a, b = S.ossa('forearm_L')
    p = a.lerp(b, 0.90)
    hit = S.bvh.ray_cast(p + SU * 0.3 * u, -SU)[0] or p
    P = {'forearm_L': 1.0}
    S.sfera(C, 'lacca', hit + SU * 0.012 * u, 0.034 * u, (0.22, 0.030, 0.020), pesi=P, seg=(9, 6), scala=(1, 1, 0.7))
    for k in range(5):
        d = Vector((math.cos(k * 1.26) * 0.55, math.sin(k * 1.26) * 0.55, 1)).normalized()
        S.tubo(C, 'acciaio', [hit + SU * 0.022 * u, hit + SU * 0.014 * u + d * 0.058 * u], 0.0032 * u, A.ACCIAIO, lati=4, pesi=P)
    q0, q1 = dietro(S, zf + 0.02 * u, 0.150, 0.110), dietro(S, S.z_spalla, -0.105, 0.115)
    d = (q1 - q0).normalized()
    cima = q1 + d * 0.300 * u
    S.tubo(C, 'acciaio', [q0 - d * 0.10 * u, q0 + d * 0.10 * u, q1, cima - d * 0.035 * u], [0.002 * u, 0.0125 * u, 0.0155 * u, 0.0160 * u], A.ACCIAIO, lati=7, pesi=SCHIENA)
    x = d.cross(Vector((0, 1, 0))).normalized()
    cruna = [cima + d * (0.020 + 0.055 * math.sin(2 * math.pi * k / 14)) * u + x * 0.0215 * math.cos(2 * math.pi * k / 14) * u for k in range(14)]
    S.tubo(C, 'acciaio', cruna, 0.0085 * u, A.ACCIAIO, lati=5, pesi=SCHIENA, chiuso=True)
    filo = [cima + d * 0.02 * u, cima + Vector((0.05, 0.03, 0.02)) * u, q1 + Vector((0.10, 0.045, 0.10)) * u, q1 + Vector((0.13, 0.05, -0.10)) * u, q0 + Vector((-0.02, 0.06, 0.12)) * u, q0 + Vector((-0.12, 0.05, -0.02)) * u, q0 + Vector((-0.10, 0.05, -0.20)) * u]
    S.tubo(C, 'regno', A._curva(filo, 24), 0.0055 * u, (1, 1, 1), lati=4, pesi=SCHIENA)


# ------------------------------------------------------------------ gli uomini
def manico(S, C, q0, q1, r, pesi, colore=LEGNO, fasciato=None):
    """Un manico di legno da q0 a q1, con la fasciatura di cuoio (`fasciato`: da dove a dove, in frazioni)."""
    u = S.u
    q0, q1 = Vector(q0), Vector(q1)
    S.tubo(C, 'legno', [q0, q0.lerp(q1, 0.5), q1], [r * 0.92 * u, r * 1.06 * u, r * u], colore, lati=7, pesi=pesi)
    if fasciato:
        S.tubo(C, 'cuoio2', [q0.lerp(q1, fasciato[0]), q0.lerp(q1, fasciato[1])], r * 1.28 * u, NERO, lati=7, pesi=pesi)


def testa_scure(S, C, q, su, taglio, alto, largo, pesi):
    """Il ferro di una scure infilato in q: `su` lungo il manico, `taglio` da che parte guarda il filo."""
    u = S.u
    su, taglio = Vector(su).normalized(), Vector(taglio).normalized()
    n = su.cross(taglio).normalized()
    P = [(-0.030, 0.30), (0.012, 0.34), (0.45 * largo, 0.52), (0.80 * largo, 0.86), (largo, 1.0)]
    for lato in (1, -1):
        righe = [[q + taglio * x * u + su * (h * alto * 0.5 * v - 0.10 * alto * x / largo * (1 - v)) * u + n * lato * (0.015 * (1 - max(0.0, x) / largo) + 0.001) * u for v in (-1, -0.4, 0.3, 1)] for x, h in P]
        S.griglia(C, 'piastre', righe[:4], FERRO, pesi=pesi, fuori=lambda p, lato=lato: n * lato)
        S.griglia(C, 'acciaio', righe[3:], A.ACCIAIO, pesi=pesi, fuori=lambda p, lato=lato: n * lato)
    S.tubo(C, 'piastre', [q - su * 0.034 * u, q + su * 0.034 * u], 0.021 * u, FERRO, lati=7, pesi=pesi)


def martello(S, C, q, su, bocca, mezzi, pesi, colore=FERRO):
    """La testa di un martello: due facce quadre e la gola in mezzo."""
    u = S.u
    su, bocca = Vector(su).normalized(), Vector(bocca).normalized()
    R = Matrix((bocca, su.cross(bocca), su)).transposed().to_4x4()
    l, h = mezzi
    cassetta(S, C, 'piastre', colore, q, (l * 0.55, h * 0.72, h * 0.72), R, pesi)
    for s in (1, -1):
        cassetta(S, C, 'piastre', colore, Vector(q) + bocca * s * l * 0.72 * u, (l * 0.30, h, h), R, pesi)


def ferro_di_cavallo(S, C, c, n, r, pesi, colore=FERRO):
    """Un ferro da cavallo visto di piatto lungo n, le punte in alto, coi buchi dei chiodi."""
    u = S.u
    lato, su, n = K._assi(Vector(n))
    giro = []
    for k in range(13):
        f = math.radians(-90 + (k - 6) * 25)
        stringe = 1.0 - 0.20 * max(0.0, (abs(k - 6) - 3) / 3) ** 2
        giro.append(Vector(c) + (lato * math.cos(f) * stringe + su * math.sin(f)) * r * u)
    S.striscia(C, 'piastre', giro, 0.42 * r * u, proietta=False, spessore=0.011 * u, colore=colore, pesi=pesi, normali=[n] * 13)
    for k in (2, 3, 4, 8, 9, 10):
        S.borchia(C, 'cuoio2', giro[k] + n * 0.007 * u, 0.0065 * u, n, colore=NERO, pesi=pesi, lati=4)


def corda_a_tracolla(S, C, giri=3, da_destra=False, spalla=0.045):
    """Una fune arrotolata portata a tracolla: più giri accostati, tenuti da due legature."""
    u = S.u
    P, N = K.bandoliera(S, C, 'corda', A.CORDA, da_destra=da_destra, largo=0.010, stacco=0.040, spalla=spalla)
    n = len(P)
    t = [(P[(i + 1) % n] - P[i - 1]).normalized() for i in range(n)]
    w = [N[i].cross(t[i]).normalized() for i in range(n)]
    for g in range(giri):
        for strato in range(2 if g < giri - 1 else 1):
            k = (g - (giri - 1) / 2 + 0.5 * strato) * 0.030
            S.tubo(C, 'corda', [P[i] + w[i] * k * u + N[i] * (0.012 + 0.022 * strato + 0.004 * math.sin(i * 0.9 + g * 2)) * u for i in range(n)], 0.0155 * u, A.CORDA, lati=6, chiuso=True)
    for i in (int(n * 0.12), int(n * 0.62)):
        S.tubo(C, 'cuoio2', [P[i] + (w[i] * math.cos(2 * math.pi * k / 10) * 0.058 + N[i] * (0.018 + math.sin(2 * math.pi * k / 10) * 0.032)) * u for k in range(10)], 0.0075 * u, NERO, lati=5, chiuso=True, pesi=S.pesi_in(P[i]))
    return P, N


def armi(S, T, C):
    """Chi vende le armi: ne porta addosso una bottega. La rastrelliera sulla schiena, due foderi al fianco, i coltelli in fila sulla tracolla, uno spallaccio solo, quello che non ha venduto."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C, largo=0.004, pieghe=0.010, infilati=0.32)
    stivali(S, C, 0.30)
    K.veste_busto(S, C, 'stoffa', (1, 1, 1), zf - 0.02 * u, scollo=0.17, maniche=-0.30, collo=(0.040, 'fascia', (1, 1, 1)), stacco=0.017)
    gonna(S, C, 'stoffa', zf, S.z_ginocchio + 0.10 * u, [-137, -43, 43, 137], 76, apri=0.095, gioco=0.050, orlo=(0.026 * u, 'fascia', (1, 1, 1)), stinco=0.0)
    busto(S, C, 'cuoio', CUOIO, zf - 0.02 * u, S.z_collo - 0.035 * u, 0.031, apre=0.055, spalle=True, spessore=0.006, orlo=(0.0075 * u, 'cuoio2', NERO))
    for k in range(3):                                                     # le fibbie del corpetto
        z = zf + (0.115 + 0.105 * k) * u
        p, q = (K._sul_busto(S, z, -90 + s * 24, 0.040 * u)[0] for s in (-1, 1))
        S.striscia(C, 'cuoio2', [p, (p + q) / 2 + AVANTI * 0.006 * u, q], 0.026 * u, proietta=False, spessore=0.005 * u, colore=NERO, normali=[S.fuori(p), AVANTI, S.fuori(q)])
        K.fibbia(S, C, 'bordo', OTTONE, (p + q) / 2 + AVANTI * 0.012 * u, 0.036 * u, 0.034 * u, AVANTI, SU, S.pesi_in((p + q) / 2))
    K.cintura(S, C, 'cuoio2', NERO, zf + 0.015 * u, alto=0.070, stacco=0.050, fibbia=('bordo', OTTONE, 0.046))
    K.bracciale(S, C, 'cuoio', CUOIO, 0.30, 0.95, stacco=0.016, file=3, dente=0.007)
    P0, N0 = K.bandoliera(S, C, 'cuoio2', NERO, da_destra=False, largo=0.056, stacco=0.046, spalla=0.030)
    for k in range(5):                                                     # i coltelli da lancio, infilati a punta in giù nella tracolla
        i = 3 + 3 * k
        p, n = P0[i] + N0[i] * 0.010 * u, N0[i]
        giu = (-SU - n * (-SU).dot(n)).normalized()
        S.lama(C, 'cuoio', p - giu * 0.012 * u, p + giu * 0.068 * u, 0.030 * u, n, spessore=0.007 * u, colore=CUOIO, forma=lambda t: 1.0 if t < 0.6 else 1.0 - (t - 0.6) * 1.9, n=4)
        S.tubo(C, 'piastre', [p - giu * 0.010 * u, p - giu * 0.020 * u], 0.0125 * u, FERRO, lati=6)
        S.tubo(C, 'cuoio2', [p - giu * 0.020 * u, p - giu * 0.062 * u], 0.0085 * u, NERO, lati=6)
        S.tubo(C, 'piastre', cerchio(p - giu * 0.074 * u, 0.0115 * u, n, SU, 8), 0.0035 * u, FERRO, lati=4, chiuso=True, pesi=S.pesi_in(p))
    # uno spallaccio di ferro, a sinistra: le lamine una sull'altra, coi chiodi
    S.spallaccio(C, 'piastre', 'L', file=3, lungo=0.46, stacco=0.030 * u, dente=0.013 * u, apertura=165, colore=FERRO, spessore=0.006 * u)
    # i foderi al fianco sinistro: una spada lunga e una corta
    for k, (a, giu, l, w) in enumerate(((14, -0.01, 0.78, 0.044), (-4, 0.03, 0.47, 0.038))):
        q = A._attorno(S, zf - giu * u, a, 0.088 + 0.030 * k)
        d = Vector((0.10, 0.34 - 0.10 * k, -1)).normalized()
        K.fodero(S, C, q + Vector((0, -0.045, 0.05)) * u, q + Vector((0, -0.045, 0.05)) * u + d * l * u, w * u, S.dir(a), {'hips': 0.80, 'thigh_L': 0.20}, cuoio=(CUOIO, NERO)[k], metallo=(FERRO, OTTONE)[k], manico=(NERO, CUOIO)[k])
        spago(S, C, A._attorno(S, zf + 0.02 * u, a + 16, 0.062), q + d * 0.10 * u, 0.0065, ANCA, parte='cuoio2', colore=NERO)
    # l'accetta al fianco destro, infilata nel suo anello
    a = 172
    q, Pd = A._attorno(S, zf + 0.055 * u, a, 0.100), fianco(S, a)
    d = Vector((-0.05, 0.16, -1)).normalized()
    manico(S, C, q, q + d * 0.44 * u, 0.0135, Pd, fasciato=(0.62, 0.96))
    testa_scure(S, C, q + d * 0.030 * u, -d, Vector((0, -1, -0.14)), 0.125, 0.100, Pd)
    S.tubo(C, 'cuoio2', cerchio(q + d * 0.085 * u, 0.024 * u, d, S.dir(a), 9), 0.0075 * u, NERO, lati=5, pesi=ANCA, chiuso=True)
    # la pietra da affilare e la borsa dei conti
    K.borsa(S, C, 'cuoio', CUOIO, A._attorno(S, zf - 0.075 * u, -132, 0.082), S.dir(-132), fianco(S, -132), largo=0.090, alto=0.085, fondo=0.040, bottone=('bordo', OTTONE))
    q = A._attorno(S, zf - 0.070 * u, -52, 0.082)
    cassetta(S, C, 'pietra', (0.135, 0.135, 0.140), q - SU * 0.035 * u, (0.017, 0.012, 0.060), A._verso(SU, S.dir(-52)), fianco(S, -52))
    spago(S, C, A._attorno(S, zf + 0.0 * u, -52, 0.060), q + SU * 0.030 * u, 0.0055, fianco(S, -52))
    rastrelliera(S, C)


def rastrelliera(S, C):
    """Due assi di legno dietro la schiena con le armi in fila: spuntano dietro le spalle, ognuna di un'altra specie."""
    u = S.u
    zb, zt = S.z_vita + 0.03 * u, S.z_spalla - 0.02 * u
    y = max(dietro(S, zb, 0, 0.0).y, dietro(S, S.z_ascella, 0, 0.0).y, dietro(S, zt, 0, 0.0).y) + 0.060 * u
    for z, w in ((zb, 0.215), (zt, 0.255)):
        cassetta(S, C, 'legno', LEGNO, (0, y, z), (w, 0.014, 0.030), Matrix.Identity(4), SCHIENA)
        for x in (-w * 0.93, w * 0.93):
            S.borchia(C, 'piastre', Vector((x * u, y + 0.014 * u, z)), 0.013 * u, (0, 1, 0), colore=FERRO, pesi=SCHIENA)
    for x in (-0.155, 0.155):
        cassetta(S, C, 'legno', LEGNO, (x * u, y - 0.010 * u, (zb + zt) / 2), (0.017, 0.012, (zt - zb) / u / 2 + 0.05), Matrix.Identity(4), SCHIENA)
    for s in (1, -1):                                                      # le cinghie, sopra le spalle e sotto le ascelle
        guida = [Vector((s * 0.145 * u, y - 0.02 * u, zt)), Vector((s * 0.130 * u, 0.02 * u, S.z_collo + 0.02 * u)), Vector((s * 0.150 * u, -0.30, S.z_spalla - 0.05 * u)),
                 Vector((s * 0.185 * u, -0.30, S.z_ascella - 0.03 * u)), Vector((s * 0.34, -0.02, S.z_ascella - 0.10 * u)), Vector((s * 0.150 * u, y - 0.02 * u, zb + 0.05 * u))]
        S.striscia(C, 'cuoio2', guida, 0.040 * u, stacco=0.040 * u, spessore=0.006 * u, colore=NERO, n=20)
    fuori = y + 0.040 * u
    def asta(x0, x1, z0, z1):
        p, q = Vector((x0 * u, fuori, z0)), Vector((x1 * u, fuori + 0.01 * u, z1))
        return p, q, (q - p).normalized()
    # la lancia: arriva sopra la testa
    p, q, d = asta(-0.045, -0.225, S.z_ginocchio + 0.10 * u, S.z_spalla + 0.46 * u)
    manico(S, C, p, q, 0.0135, SCHIENA)
    S.lama(C, 'acciaio', q - d * 0.01 * u, q + d * 0.215 * u, 0.056 * u, (0, 1, 0), spessore=0.012 * u, colore=A.ACCIAIO, pesi=SCHIENA, n=6, forma=lambda t: 0.45 + 1.35 * math.sin(math.pi * min(1.0, 0.18 + 0.82 * t)) ** 1.2 * (1 - 0.35 * t))
    S.tubo(C, 'piastre', [q - d * 0.050 * u, q + d * 0.012 * u], [0.020 * u, 0.016 * u], FERRO, lati=7, pesi=SCHIENA)
    S.tubo(C, 'regno', [q - d * 0.075 * u, q - d * 0.050 * u], 0.0205 * u, (1, 1, 1), lati=7, pesi=SCHIENA)
    # la scure grande, col filo in fuori
    p, q, d = asta(0.060, 0.235, S.z_ginocchio + 0.24 * u, S.z_spalla + 0.285 * u)
    manico(S, C, p, q, 0.0155, SCHIENA, fasciato=(0.04, 0.24))
    testa_scure(S, C, q - d * 0.060 * u, d, Vector((1, 0, -0.20)), 0.225, 0.150, SCHIENA)
    # due spade a elsa in su: una dritta con la guardia a croce, una a un filo con la guardia tonda
    for k, (x0, x1, z1) in enumerate(((-0.030, -0.095, 0.140), (0.028, 0.080, 0.100))):
        p, q, d = asta(x0, x1, S.z_anca + 0.02 * u, S.z_spalla + z1 * u)
        S.lama(C, 'cuoio' if k else 'cuoio2', q - d * 0.02 * u, p, 0.050 * u, (0, 1, 0), spessore=0.010 * u, colore=CUOIO if k else NERO, pesi=SCHIENA, n=5, forma=lambda t: 1.0 if t < 0.82 else 1.0 - (t - 0.82) * 3.6)
        S.tubo(C, 'cuoio2', [q + d * 0.012 * u, q + d * 0.145 * u], [0.0135 * u, 0.0120 * u], NERO, lati=7, pesi=SCHIENA)
        if k:
            S.tubo(C, 'bordo', [q - d * 0.004 * u, q + d * 0.010 * u], 0.044 * u, OTTONE, lati=12, pesi=SCHIENA)
            S.tubo(C, 'bordo', [q + d * 0.145 * u, q + d * 0.160 * u], 0.0155 * u, OTTONE, lati=7, pesi=SCHIENA)
        else:
            x = d.cross(Vector((0, 1, 0))).normalized()
            S.tubo(C, 'piastre', [q + x * 0.085 * u + d * 0.018 * u, q + d * 0.004 * u, q - x * 0.085 * u + d * 0.018 * u], [0.009 * u, 0.0135 * u, 0.009 * u], FERRO, lati=6, pesi=SCHIENA)
            S.sfera(C, 'piastre', q + d * 0.162 * u, 0.0215 * u, FERRO, pesi=SCHIENA, seg=(8, 6))


def fabbro(S, T, C):
    """Chi batte il ferro: a petto nudo sotto un grembiule di cuoio grosso bruciato sull'orlo, un guanto solo, il martello e le tenaglie in cintura, la fronte fasciata coi colori del regno."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    cy = S.B['spine'].head_local.y
    calzoni(S, C, largo=0.020, pieghe=0.014, infilati=0.30)
    K.stivali_nuovi(S, C, 'cuoio2', NERO, 0.26, risvolto=('cuoio', CUOIO), stacco=0.022, cinturino=('cuoio', CUOIO, 'bordo', OTTONE))          # (in un capo ogni parte ha un colore solo: `cuoio` è il grembiule)
    # il petto del grembiule: davanti e basta, si stringe salendo
    alto = S.z_ascella + 0.085 * u

    def petto(co):
        if co.y > cy - 0.01 * u:
            return min(cy - 0.01 * u - co.y, 0.0)
        k = K._lim((co.z - zf) / (alto - zf), 0, 1)
        return min(co.z - (zf - 0.02 * u), alto - co.z, (0.215 - 0.090 * k ** 1.6) * u - abs(co.x))
    S.guscio(C, 'cuoio', petto, 0.026 * u, CUOIO, spessore=0.007 * u, liscia=8, seme=(0, -0.5, zv + 0.1 * u), bordo=(0.0085 * u, 'cuoio2', NERO))
    for s in (1, -1):                                                      # le bretelle s'incrociano sulla schiena
        p = K._sul_busto(S, alto - 0.018 * u, -90 + s * 33, 0.034 * u)[0]
        guida = [p, Vector((s * 0.125 * u, -0.30, S.z_spalla)), Vector((s * 0.115 * u, 0.0, S.z_collo + 0.03 * u)), Vector((s * 0.070 * u, 0.40, S.z_spalla - 0.04 * u)), Vector((-s * 0.040 * u, 0.40, S.z_ascella - 0.08 * u)),
                 Vector((-s * 0.120 * u, 0.40, zv + 0.02 * u))]
        S.striscia(C, 'cuoio2', guida, 0.046 * u, stacco=0.016 * u, spessore=0.006 * u, colore=NERO, n=24)
        S.borchia(C, 'bordo', p + S.fuori(p) * 0.006 * u, 0.018 * u, S.fuori(p), colore=OTTONE, pesi=S.pesi_in(p), lati=8)
    # il grembiule: un telo largo davanti fin sotto il ginocchio, e uno più corto, arso, sopra
    gonna(S, C, 'cuoio', zf + 0.01 * u, S.z_ginocchio - 0.16 * u, [-90], 132, gioco=0.034, colore=CUOIO, vivo=0.10, orlo=(0.020 * u, 'cuoio2', NERO))
    A.drappo(S, C, 'cuoio2', [-108], 62, zf + 0.012 * u, 0.40, gioco=0.062, strappi=3)
    A.drappo(S, C, 'regno', [90], 58, zf + 0.01 * u, 0.46, gioco=0.036, strappi=2)
    K.cintura(S, C, 'cuoio2', NERO, zf + 0.020 * u, alto=0.088, stacco=0.054, fibbia=('piastre', FERRO, 0.056))
    # un guanto solo, il sinistro: è la mano che tiene il pezzo. Fino a metà avambraccio, col paramano largo
    fa, dito = S.B['forearm_L'], S.B['hand_L']
    asse = (fa.tail_local - fa.head_local)
    L = asse.length
    asse.normalize()
    lungo = lambda co: (co - fa.head_local).dot(asse) / L
    guanto(S, C, 'cuoio2', NERO, lambda co: (lungo(co) - 0.56) * L if co.x > 0 else -1.0, 0.0065 * u)
    a, b = S.ossa('forearm_L')
    S.arto(C, 'cuoio2', [a, b], 0.34, 0.66, nv=5, na=18, colore=NERO, stacco=lambda t, ang: (0.018 + 0.034 * K._lim((0.62 - t) / 0.28, 0, 1)) * u, spessore=0.006 * u, rmax=0.14, pesi={'forearm_L': 1.0})
    S.arto(C, 'cuoio', [a, b], 0.335, 0.375, nv=2, na=18, colore=CUOIO, stacco=0.056 * u, spessore=0.005 * u, rmax=0.14, pesi={'forearm_L': 1.0})
    a, b = S.ossa('forearm_R')                                             # all'altro polso, una fascia di cuoio
    S.arto(C, 'cuoio2', [a, b], 0.70, 0.95, nv=4, na=16, colore=NERO, stacco=0.012 * u, spessore=0.005 * u, rmax=0.14, pesi={'forearm_R': 1.0})
    for t in (0.755, 0.895):
        S.arto(C, 'piastre', [a, b], t - 0.018, t + 0.018, nv=2, na=16, colore=FERRO, stacco=0.019 * u, spessore=0.004 * u, rmax=0.14, pesi={'forearm_R': 1.0})
    # il martello, a testa in su al fianco destro
    a = 170
    q, P = A._attorno(S, zf + 0.060 * u, a, 0.112), fianco(S, a)
    d = Vector((-0.04, 0.10, -1)).normalized()
    manico(S, C, q, q + d * 0.44 * u, 0.0155, P, fasciato=(0.66, 0.97))
    martello(S, C, q + d * 0.006 * u, -d, (0, -1, -0.10), (0.082, 0.038), P)
    S.tubo(C, 'piastre', cerchio(q + d * 0.080 * u, 0.027 * u, d, S.dir(a), 9), 0.0070 * u, FERRO, lati=5, pesi=ANCA, chiuso=True)
    # le tenaglie, incrociate, al fianco sinistro
    a = 8
    q, n, P = A._attorno(S, zf - 0.135 * u, a, 0.104), S.dir(a), fianco(S, a)
    lato = SU.cross(n)
    for s in (1, -1):
        S.tubo(C, 'piastre', A._curva([q + (lato * s * 0.036 + SU * 0.300) * u, q + (lato * s * 0.030 + SU * 0.150) * u, q + n * s * 0.004 * u, q + (lato * -s * 0.040 - SU * 0.060) * u, q + (lato * -s * 0.034 - SU * 0.115) * u,
                                       q + (lato * -s * 0.006 - SU * 0.150) * u], 13), [0.0085 * u] * 5 + [0.0125 * u] * 3 + [0.0115 * u] * 5, FERRO, lati=6, pesi=P)
    S.borchia(C, 'piastre', q + n * 0.012 * u, 0.016 * u, n, colore=FERRO, pesi=P)
    # tre scalpelli nella cintura, dietro
    for k, a in enumerate((118, 126, 134)):
        q = A._attorno(S, zf + 0.03 * u, a, 0.066)
        S.tubo(C, 'piastre', [q - SU * 0.115 * u, q + SU * 0.060 * u], 0.0095 * u, FERRO, lati=5, pesi=ANCA)
        S.lama(C, 'acciaio', q - SU * 0.110 * u, q - SU * (0.165 + 0.012 * k) * u, 0.028 * u, S.dir(a), spessore=0.010 * u, colore=A.ACCIAIO, pesi=ANCA, n=3, forma=lambda t: 0.6 + 0.5 * t)
    # la fascia in fronte, annodata dietro, coi capi che pendono
    K._fascia_testa(S, T, C, 'regno', (1, 1, 1), T.zf + 0.012 * u, 0.044 * u, cala=0.020, stacco=0.009 * u, spessore=0.005 * u)
    K._code(S, T, C, 'regno', (1, 1, 1), T.zf + 0.006 * u, 0.020, largo=0.034, lungo=0.19)


def stalliere(S, T, C):
    """Chi tiene i cavalli: camicia rimboccata, panciotto, una fune a tracolla, i ferri infilati in un anello, la cavezza e la striglia in cintura, gli stivali alti."""
    u, zv, zc, zp, zci = A._zone(S)
    zf = S.z_anca + 0.075 * u
    calzoni(S, C, largo=0.034, pieghe=0.020, infilati=0.50)
    K.stivali_nuovi(S, C, 'cuoio', CUOIO, 0.44, risvolto=('cuoio2', NERO), stacco=0.024, cinturino=('cuoio2', NERO, 'bordo', OTTONE))
    K.veste_busto(S, C, 'lino', LINO, zf - 0.03 * u, scollo=0.16, scollo_c=-90, scollo_l=42, maniche=-0.10, stacco=0.017, collo=(0.038, 'lino', LINO))
    for s in 'LR':                                                         # le maniche arrotolate sopra il gomito
        a, b = S.ossa('upper_arm_' + s)
        S.arto(C, 'lino', [a, b], 0.78, 0.98, nv=6, na=18, colore=LINO, stacco=lambda t, ang: (0.026 + 0.011 * math.sin((t - 0.78) / 0.20 * math.pi * 2.6)) * u, spessore=0.005 * u, rmax=0.14)
    giacca(S, C, 'stoffa', (1, 1, 1), zf - 0.02 * u, maniche=-0.86, apre=0.060, svaso=0.040, su=-0.010, stacco=0.036, orlo=(0.0085 * u, 'stoffa2', (1, 1, 1)))
    gonna(S, C, 'stoffa', zf - 0.005 * u, S.z_cavallo - 0.02 * u, [28, 90, 152], 64, gioco=0.036, orlo=(0.020 * u, 'stoffa2', (1, 1, 1)), stinco=0.0)
    for k in range(3):                                                     # gli alamari del panciotto
        z = zf + (0.075 + 0.075 * k) * u
        p, q = (K._sul_busto(S, z, -90 + s * 24, 0.040 * u)[0] for s in (-1, 1))
        spago(S, C, p, q, 0.0055, cala=0.010)
        for w in (p, q):
            S.borchia(C, 'bordo', w, 0.0125 * u, S.fuori(w), colore=OTTONE)
    K.cintura(S, C, 'cuoio2', NERO, zf + 0.012 * u, alto=0.066, stacco=0.050, fibbia=('bordo', OTTONE, 0.042))
    A.drappo(S, C, 'regno', [-142], 34, zf + 0.01 * u, 0.36, gioco=0.066, strappi=2)
    corda_a_tracolla(S, C)
    # i ferri da cavallo, infilati in un anello al fianco sinistro
    a = -42
    n, P = S.dir(a), fianco(S, a)
    c = A._attorno(S, zf - 0.060 * u, a, 0.082)
    S.tubo(C, 'piastre', cerchio(c, 0.040 * u, n), 0.0075 * u, FERRO, lati=5, pesi=P, chiuso=True)
    for k in range(3):
        g = math.radians((k - 1) * 26)
        ferro_di_cavallo(S, C, c + (SU.cross(n) * math.sin(g) * 0.075 - SU * (0.082 + 0.018 * (k == 1))) * u + n * (0.016 + 0.017 * k) * u, (n + SU.cross(n) * (k - 1) * 0.22), 0.062, P, FERRO)
    # la cavezza: tre giri di cuoio con gli anelli, al fianco destro
    a = 176
    n, P = S.dir(a), fianco(S, a)
    for k in range(3):
        c = A._attorno(S, zf - (0.125 + 0.018 * k) * u, a + 7 * (k - 1), 0.088 + 0.014 * k)
        S.tubo(C, 'cuoio2' if k % 2 else 'cuoio', [c + (SU.cross(n) * math.cos(2 * math.pi * i / 16) * (0.066 + 0.006 * k) + SU * math.sin(2 * math.pi * i / 16) * (0.128 + 0.012 * k)) * u for i in range(16)], 0.0095 * u, NERO if k % 2 else CUOIO, lati=5, pesi=P, chiuso=True)
        S.tubo(C, 'bordo', cerchio(c + (SU.cross(n) * (0.05 - 0.05 * k) - SU * (0.126 + 0.012 * k)) * u, 0.020 * u, n, SU, 10), 0.0060 * u, OTTONE, lati=5, pesi=P, chiuso=True)
    # la striglia: il dorso di legno, le setole, la cinghia per la mano
    a = -112
    q, n, P = A._attorno(S, zf - 0.105 * u, a, 0.082), S.dir(a), fianco(S, a)
    R = A._verso(SU, n)
    cassetta(S, C, 'legno', LEGNO, q, (0.034, 0.013, 0.060), R, P)
    cassetta(S, C, 'corda', (0.090, 0.065, 0.035), q - n * 0.018 * u, (0.030, 0.012, 0.055), R, P)
    S.striscia(C, 'cuoio', [q + (SU * h + SU.cross(n) * 0 + n * o) * 1.0 * u for h, o in ((0.046, 0.013), (0.020, 0.024), (-0.020, 0.024), (-0.046, 0.013))], 0.030 * u, proietta=False, spessore=0.004 * u, colore=CUOIO, pesi=P, normali=[n] * 4)
    spago(S, C, A._attorno(S, zf + 0.0 * u, a, 0.060), q + SU * 0.058 * u, 0.0055, P)
    K.spirale(S, C, 'cuoio2', NERO, 'forearm_R', 0.62, 0.95, giri=3, stacco=0.012)


DONNE = {'erbe': erbe, 'scriba': scriba, 'cassa': cassa, 'via': via, 'banditrice': banditrice, 'vedova': vedova, 'sarta': sarta}
UOMINI = {'armi': armi, 'fabbro': fabbro, 'stalliere': stalliere}


# ------------------------------------------------------------------ uscita
def fai(chi):
    t0 = time.time()
    nome = 'base_' + chi
    donna = chi == 'donna'
    vesti = {k: v for k, v in (DONNE if donna else UOMINI).items() if not SOLO or k in SOLO}
    if not vesti:
        return
    ob, arm, extra = E.prepara(*E.CORPI[nome])
    if donna:
        E.gonfia_seno(ob, arm)
    E.rilassa(ob, E._del_viso(), *((1.3, 1.2) if donna else (0.8, 0.5)))
    S = K.Sarto(ob, arm, E.M.H, donna)
    T = K.Testa(S)
    S.zcollo, S.ycollo = T.z_collo, T.cy
    for k, veste in vesti.items():
        veste(S, T, 'gente_' + k)
    S.oggetti()
    miei = {f'capo_{k[0]}__{k[1]}' for k in S.parti}
    for o in list(bpy.data.objects):
        if o is not arm and o.name not in miei:
            bpy.data.objects.remove(o, do_unlink=True)
    if not SOLO:                                                           # quanto sporgono dietro: ci passano sopra i capelli lunghi
        fs = os.path.join(A.RADICE, 'client', 'assets', 'modelli', 'schiena.json')
        with open(fs, encoding='utf-8') as fh:
            tutte = json.load(fh)
        for capo, v in K.SCHIENE.get('capi', {}).items():
            tutte[nome]['capi'][capo] = v
        with open(fs, 'w', encoding='utf-8') as fh:
            json.dump(tutte, fh, separators=(',', ':'))
    arm.data.pose_position = 'POSE'
    dove = os.path.join(USCITA, f'gente_{chi}.glb')
    E.M.esporta(dove, export_animations=False, export_materials='EXPORT', export_morph=False)
    tri, parti = {}, {}
    for o in bpy.data.objects:
        if o.type == 'MESH':
            c = o.name[5:].split('__')[0]
            tri[c] = tri.get(c, 0) + sum(len(f.vertices) - 2 for f in o.data.polygons)
            parti[c] = parti.get(c, 0) + 1
    print(f'GENTE {chi}: {os.path.getsize(dove) / 1e6:.1f} MB, {time.time() - t0:.0f} s — ' + ', '.join(f'{c} {n / 1000:.1f}k in {parti[c]} parti' for c, n in sorted(tri.items())))


if __name__ == '__main__':
    for chi in CHI:
        fai(chi)
