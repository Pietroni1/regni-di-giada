# Le armature dello stile antico (note/stile-antico.md, «Le armature»): piastre, teschi, spuntoni, catene, mantelli a
# brandelli, un completo per classe e per grado. Si costruiscono addosso ai due corpi con gli attrezzi di completi.py e
# vanno in un file a parte, senza il corpo: il gioco le appende allo scheletro (Antiche, godot/script/antiche.gd).
#
#   "…/Blender 5.3/blender.exe" -b --factory-startup --python tools/blender/antiche.py -- [uomo|donna …] [--solo mietitore,negromante] [--gradi 3,4]
#
# → godot/modelli/antiche_uomo.glb e antiche_donna.glb (poi tools/banco/importa.sh). Capi: `capo_<classe>_a<g>__<parte>` con
# g = 0 (senza corazza) … 4 e `capo_<classe>_ae<g>__<parte>` per il copricapo (g = 1 … 4).
import bpy, sys, os, math, time

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.dirname(os.path.dirname(QUI))
argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []


def _opzione(nome, predefinito):
    return argv[argv.index(nome) + 1] if nome in argv else predefinito


CHI = [a for a in argv if a in ('uomo', 'donna')] or ['uomo', 'donna']
SOLO = _opzione('--solo', 'lama,ombra,mietitore,negromante').split(',')
GRADI = [int(g) for g in _opzione('--gradi', '0,1,2,3,4').split(',')]
USCITA = _opzione('--uscita', os.path.join(RADICE, 'godot', 'modelli'))

sys.argv = [sys.argv[0], '--', os.path.join(RADICE, 'modelli', 'eroi'), os.path.join(RADICE, 'client', 'assets', 'modelli')]
sys.path.insert(0, QUI)
import importa_eroi as E
import completi as K

from mathutils import Matrix, Vector
from completi import (SU, AVANTI, PT, _sul_busto, _sul_corpo, _lim, _calotta, _elmo_chiuso, _cappuccio, _occhi_accesi, _maschera, _raggio_elmo, _fascia_testa, _cerchio_testa,
                      anello_collo, bandoliera, borsa, bracciale, cintura, collana, corazza, denti, fibbia, fila_borchie, fodero, gorgiera, mantello_lacero, pantaloni, piume, schiniere,
                      sciarpa, spallacci, spirale, stivali_nuovi, veste_busto)

# colori lineari: ferro bruciato, bronzo sporco, cuoio di vecchia sella, avorio di sepoltura
FERRO = (0.085, 0.080, 0.078)
FERRO_NERO = (0.040, 0.036, 0.038)
RUGGINE = (0.150, 0.062, 0.030)
BRONZO_V = (0.230, 0.125, 0.045)
CUOIO_V = (0.090, 0.046, 0.024)
CUOIO_NERO = (0.030, 0.022, 0.020)
OSSO = (0.560, 0.470, 0.300)
CARTA_V = (0.480, 0.390, 0.220)
BRACE_R = (1.0, 0.16, 0.05)
FUOCO_V = (0.30, 1.0, 0.16)
CORPO = {'chest': 1.0}
_FORME = {}
RADE = {'teschio': 0.30, 'teschio_corvo': 0.42, 'teschio_rado': 0.55, 'mano': 0.24, 'vertebra': 0.30, 'costola': 0.34, 'osso': 0.30}


# ------------------------------------------------------------------ attrezzi
def _forma(nome):
    """Un pezzo di godot/modelli/ossa.glb (tools/effetti/ossa.py): vertici e facce. In Blender il davanti è -Y, come il personaggio."""
    if not _FORME:
        prima = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=os.path.join(RADICE, 'godot', 'modelli', 'ossa.glb'))
        for o in [o for o in bpy.data.objects if o not in prima]:
            if o.type == 'MESH':
                quanto = RADE.get(o.name.split('.')[0], 1.0)
                if quanto < 1.0:                                       # addosso le ossa sono piccole: ne basta una parte dei triangoli
                    mod = o.modifiers.new('rade', 'DECIMATE')
                    mod.ratio = quanto
                    dg = bpy.context.evaluated_depsgraph_get()
                    o.data = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
                    o.modifiers.clear()
                M = o.matrix_world
                _FORME[o.name.split('.')[0]] = ([M @ v.co for v in o.data.vertices], [tuple(f.vertices) for f in o.data.polygons])
            bpy.data.objects.remove(o, do_unlink=True)
    return _FORME[nome]


def _gira(x=0.0, y=0.0, z=0.0):
    r = math.radians
    return Matrix.Rotation(r(z), 4, 'Z') @ Matrix.Rotation(r(y), 4, 'Y') @ Matrix.Rotation(r(x), 4, 'X')


def _verso(su, avanti):
    """La rotazione che porta z su `su` e il davanti (-y) su `avanti`."""
    z = Vector(su).normalized()
    y = -(Vector(avanti) - z * Vector(avanti).dot(z)).normalized()
    return Matrix((y.cross(z), y, z)).transposed().to_4x4()


def osso(S, C, nome, pos, scala=1.0, rot=None, pesi=None, colore=OSSO, parte='osso', occhi=None):
    """Mette addosso un pezzo d'osso. `occhi`: il colore di ciò che arde nelle orbite di un teschio."""
    V, F = _forma(nome)
    sc = Vector((scala,) * 3) if isinstance(scala, (int, float)) else Vector(scala)
    M = Matrix.Translation(Vector(pos)) @ (rot or Matrix.Identity(4)) @ Matrix.Diagonal((sc.x * S.u, sc.y * S.u, sc.z * S.u, 1))
    P = S._rigido(pos) if pesi is None else pesi

    def crea(bm):
        vs = [bm.verts.new(v) for v in V]
        for f in F:
            try:
                bm.faces.new([vs[i] for i in f])
            except ValueError:
                pass
    S.mesh_primitiva(C, parte, crea, colore, P, M)
    if occhi:
        corvo = nome == 'teschio_corvo'
        for s in (1, -1):
            c = M @ Vector((s * (0.034 if corvo else 0.032), -0.040 if corvo else -0.066, 0.020 if corvo else -0.005))
            n = (M.to_3x3() @ Vector((s * (0.9 if corvo else 0.15), -0.4 if corvo else -1, 0))).normalized()
            S.gemma(C, 'gemma', c, 0.017 * S.u * max(sc), n, occhi, pesi=P, accesa=True)


def spunzone(S, C, base, punta, r, colore=FERRO, pesi=None, piega=(0, 0, 0), parte='piastre'):
    a, b, p = Vector(base), Vector(punta), Vector(piega) * S.u
    S.tubo(C, parte, [a, a.lerp(b, 0.42) + p * 0.8, a.lerp(b, 0.78) + p * 0.7, b], [r * S.u, r * 0.76 * S.u, r * 0.38 * S.u, 0.001 * S.u], colore, lati=6, pesi=S._rigido(a) if pesi is None else pesi)


def catena(S, C, punti, r=0.013, colore=FERRO, pesi='corpo', passo=0.030, chiusa=False):
    """Una catena: a tre centimetri per pixel gli anelli si leggono come nodi, grossi e fini."""
    lunga = sum((Vector(b) - Vector(a)).length for a, b in zip(punti, punti[1:]))
    n = max(6, int(lunga / (passo * S.u / 2)))
    P = S._ricampiona(punti, n, chiusa)
    S.tubo(C, 'piastre', P, [(r if i % 2 else r * 0.42) * S.u for i in range(len(P))], colore, lati=5, pesi=pesi, chiuso=chiusa)


def _attorno(S, z, a, stacco):
    c = S.centro(z)
    return c + S.dir(a) * (S.raggio(c, S.dir(a), 0.05 * S.u, 0.4 * S.u) + stacco * S.u)


def costole(S, C, quante, z_alto, passo, stacco, r=0.017, colore=OSSO, apre=12, chiude=20, parte='osso', cala=0.045):
    """Costole vere, piegate sul corpo dallo sterno alla schiena; ognuna sale andando indietro."""
    for i in range(quante):
        z = z_alto - i * passo * S.u
        for s in (1, -1):
            pts = []
            for k in range(11):
                t = k / 10
                a = -90 + s * (apre + (180 - apre - chiude) * t)
                pts.append(_attorno(S, z + cala * S.u * (t - 0.4), a, stacco + 0.010 * math.sin(math.pi * t)))
            S.tubo(C, parte, pts, [r * S.u * (0.62 + 0.38 * math.sin(math.pi * (0.12 + 0.88 * k / 10))) for k in range(11)], colore, lati=6, pesi='corpo')


def spina_dorsale(S, C, z_alto, quante, stacco, scala=1.15, passo=0.062):
    for i in range(quante):
        z = z_alto - i * passo * S.u
        osso(S, C, 'vertebra', _attorno(S, z, 90, stacco), scala * (1 - 0.03 * i), pesi=S._rigido(_attorno(S, z, 90, 0.0)))


def cintura_teschi(S, C, z, stacco, angoli, scala=0.42, occhi=None):
    for a in angoli:
        p = _attorno(S, z, a, stacco)
        osso(S, C, 'teschio_rado', p, scala, _verso(SU, S.dir(a)), {'hips': 1.0}, occhi=occhi)


def _spalla(info, s, k=0.0, alto=0.0, u=1.0):
    p0, d, su, av, rad, pesi, righe = info[s]
    return p0 + d * k * u + su * (rad + alto * u), d, su, av


def _pesi_spalla(s):
    return {'shoulder_' + s: 0.55, 'upper_arm_' + s: 0.45}


def spuntoni_spalla(S, C, info, s, quanti, alti, r=0.026, colore=FERRO, parte='piastre', da=0.0, passo=0.075, piega=0.0):
    """Una fila di punte che escono dallo spallaccio, dalla più alta vicino al collo alla più corta."""
    u = S.u
    for k in range(quanti):
        b, d, su, av = _spalla(info, s, da + passo * k, 0.02, u)
        v = (su * (1.0 - 0.18 * k) + d * (0.25 + 0.30 * k)).normalized()
        spunzone(S, C, b, b + v * alti * (1 - 0.17 * k) * u, r, colore, _pesi_spalla(s), piega=(0, piega, 0), parte=parte)


def teschio_spalla(S, C, info, s, scala, occhi, k=0.055, alto=0.045, nome='teschio'):
    """Un teschio grande sopra la spalla, che guarda in fuori e avanti."""
    b, d, su, av = _spalla(info, s, k, alto, S.u)
    osso(S, C, nome, b, scala, _verso(su * 0.92 + d * 0.30, d * 0.62 + AVANTI * 0.85), _pesi_spalla(s), occhi=occhi)


def drappo(S, C, parte, angoli, largo, z, lungo, gioco=0.08, orlo=None, strappi=3):
    """Teli stretti appesi in vita, ognuno lungo a modo suo: insieme fanno una veste a brandelli."""
    u = S.u
    for i, a in enumerate(angoli):
        fette = strappi
        for k in range(fette):
            da = (k - (fette - 1) / 2) * largo / fette
            l = lungo * (1.0 - 0.30 * (((i * 3 + k * 2) * 0.37) % 1.0))
            S.falde(C, parte, [a + da], largo / fette * 1.12, z, l * u, apri=0.05 * u, cols=3, gioco=(gioco + 0.004 * (k % 2)) * u, colore=(1, 1, 1), spessore=0.0, orlo=orlo, coscia=0.92, stinco=0.6)


def corna(S, C, cen, lato, r, colore, punti, pesi=PT, parte='piastre'):
    """Un corno: punti (x verso l'esterno, y indietro, z su) in unità u dal centro."""
    P = [Vector(cen) + Vector((lato * x, y, z)) * S.u for x, y, z in punti]
    n = len(P)
    P2 = S._ricampiona(P, 9, False)
    S.tubo(C, parte, P2, [max(0.0015, r * (1 - (k / 8) ** 1.5)) * S.u * (1.0 + 0.10 * (k % 2)) for k in range(9)], colore, lati=7, pesi=pesi)


def _zone(S):
    u = S.u
    return u, S.z_vita, S.z_collo, S.B['chest'].head_local.z + S.B['chest'].length * 0.42, S.z_vita + (0.025 if S.donna else -0.05) * u


# ------------------------------------------------------------------ LAMA: ferro, spuntoni, il sopravveste rosso di chi ha giurato
def lama(S, T, g):
    u, zv, zc, zp, zci = _zone(S)
    C = f'lama_a{g}'
    fe = [FERRO, FERRO, FERRO, (0.070, 0.066, 0.070), FERRO_NERO][g]
    bo = [RUGGINE, RUGGINE, BRONZO_V, BRONZO_V, (0.30, 0.15, 0.045)][g]
    if g == 0:
        mantello_lacero(S, C, 'stoffa2', (1, 1, 1), zv + 0.02 * u, largo=100, stacco=0.05 * u, cols=17, strappo=0.22, seme=5)
        sciarpa(S, C, 'stoffa2', (1, 1, 1), 0.045 * u, 0.034 * u, 0.75)
        bandoliera(S, C, 'cuoio', CUOIO_V, da_destra=True, largo=0.06, stacco=0.030)
        cintura(S, C, 'cuoio', CUOIO_V, zci, alto=0.09, stacco=0.03, fibbia=('bordo', bo, 0.05))
        catena(S, C, [_attorno(S, zci - (0.03 + 0.05 * math.sin(math.pi * k / 8)) * u, -150 + 14 * k, 0.055) for k in range(9)], pesi={'hips': 1.0})
        bracciale(S, C, 'cuoio', CUOIO_V, 0.35, 0.92, stacco=0.016, file=2)
        info = spallacci(S, C, 'piastre', fe, file=2, lungo=0.34, stacco=0.03, dente=0.014, apertura=150, lati='L')
        spuntoni_spalla(S, C, info, 'L', 2, 0.085, 0.018, fe)
        stivali_nuovi(S, C, 'cuoio', CUOIO_V, 0.22, risvolto=('cuoio', CUOIO_NERO), cinturino=('cuoio', CUOIO_NERO, 'bordo', bo))
        return
    st = 0.034 + 0.004 * g
    corazza(S, C, 'piastre', fe, zv - 0.10 * u, zc - 0.022 * u if g >= 3 else None, file=[0, 1, 3, 3, 4][g], dente=0.016, stacco=st, scollo=0.05 if g > 1 else 0.10, drappo=2.2 if S.donna else 0.55)
    if g >= 2:
        veste_busto(S, C, 'stoffa2', (1, 1, 1), zv - 0.16 * u, scollo=0.02, stacco=0.022 * u, maniche=0.45, alto=-0.03)
        gorgiera(S, C, 'piastre', fe, [0, 0, 0.030, 0.046, 0.064][g], ('bordo', bo), (C, 'lama_base'))
    # gli spallacci: sempre più larghi, la fila di punte sopra
    if g == 1:
        info = spallacci(S, C, 'piastre', fe, file=3, lungo=0.48, stacco=0.038, dente=0.018, apertura=160, lati='LR', gonfia=0.012)
        spuntoni_spalla(S, C, info, 'L', 3, 0.13, 0.024, fe)
    else:
        info = spallacci(S, C, 'piastre', fe, file=2 + g // 2, lungo=0.50 + 0.07 * g, stacco=0.046, dente=0.022, apertura=172, gonfia=0.030 + 0.006 * g, orlo=(0.026 * u, 'bordo', bo),
                         calotta=(0.80 + 0.08 * g, 'piastre', fe))
        for s in 'LR':
            spuntoni_spalla(S, C, info, s, 2 + (g >= 3), 0.13 + 0.035 * g, 0.026 + 0.003 * g, fe, da=0.02, piega=0.01)
    # cinturone, catene, piastre appese, il sopravveste del regno strappato in fondo
    cintura(S, C, 'cuoio', CUOIO_NERO, zci, alto=0.08 + 0.008 * g, stacco=0.052 + 0.006 * g, fibbia=('bordo', bo, 0.05 + 0.008 * g) if g < 2 else None)
    if g == 2:
        cintura_teschi(S, C, zci, 0.092, [-90], 0.74)
    lungo_f = [0, 0.24, 0.30, 0.36, 0.42][g] * u
    S.falde(C, 'cuoio' if g == 1 else 'piastre', [-45, -135, 0, 180, 45, 135], 50, zci - 0.01 * u, lungo_f, segue=True, apri=0.024 * g * u, file=1 + g // 2, dente=0.014 * u, cols=5,
            gioco=0.058 * u, colore=CUOIO_V if g == 1 else fe, spessore=0.005 * u, orlo=(0.024 * u, 'bordo', bo) if g >= 2 else None)
    drappo(S, C, 'regno', [-90, 90], 34 + 3 * g, zci - 0.01 * u, 0.42 + 0.07 * g, gioco=0.085)
    for s, a0 in ((1, -78), (-1, -102)):
        if g >= 2:
            catena(S, C, [_attorno(S, zci - (0.035 + 0.075 * math.sin(math.pi * k / 8)) * u, a0 + s * 8.5 * k, 0.088 + 0.006 * g) for k in range(9)], 0.015, pesi={'hips': 1.0})
    bracciale(S, C, 'piastre', fe, 0.30, 0.94, stacco=0.022, file=1 + g // 2, bordo=('bordo', bo) if g >= 2 else None)
    for s in 'LR':                                                     # le punte sugli avambracci
        a, b = S.ossa('forearm_' + s)
        d = (b - a).normalized()
        for k in range(g - 1 if g > 1 else 0):
            q = a + d * (0.34 + 0.17 * k) * (b - a).length + Vector((0, 0.055, 0.02)) * u
            spunzone(S, C, q, q + (Vector((0, 0.8, 0.3)) - d * 0.5).normalized() * (0.09 + 0.012 * g) * u, 0.020, fe, {'forearm_' + s: 1.0})
    if g >= 2:
        schiniere(S, C, 'piastre', fe, 0.06, 0.93, stacco=0.034, stringe=0.008, file=1 + (g >= 3) * 2, ginocchiera=0.08, bordo=('bordo', bo))
        for s in 'LR':
            a, b = S.ossa('shin_' + s)
            q = a + Vector((0, -0.085, 0.01)) * u
            spunzone(S, C, q, q + Vector((0, -0.8, 0.55)).normalized() * (0.075 + 0.018 * g) * u, 0.030, fe, {'shin_' + s: 0.6, 'thigh_' + s: 0.4})
        stivali_nuovi(S, C, 'piastre', fe, 0.1, punta=0.03, piastre=5)
    else:
        stivali_nuovi(S, C, 'cuoio', CUOIO_V, 0.28, risvolto=('cuoio', CUOIO_NERO), cinturino=('cuoio', CUOIO_NERO, 'bordo', bo))
        bandoliera(S, C, 'cuoio', CUOIO_V, da_destra=False, largo=0.055, stacco=st + 0.012, spalla=0.036)
    if g >= 3:
        p, n = _sul_busto(S, zp + 0.01 * u, -90, (st + 0.040) * u)
        osso(S, C, 'teschio', p, 0.95 + 0.20 * (g - 3), _verso(Vector((0, -0.10, 1)), AVANTI), CORPO, occhi=BRACE_R)
        for s in (1, -1):                                              # due corna d'osso ai lati, lungo il petto
            corna(S, C, p, s, 0.026, OSSO, [(0.05, 0.02, 0.05), (0.13, 0.00, 0.10), (0.19, 0.02, 0.19), (0.17, 0.04, 0.27)][:4 if g == 4 else 3], CORPO, 'osso')
    if g == 2:
        fila_borchie(S, C, 'bordo', bo, [_sul_busto(S, zp + 0.02 * u - abs(a) * 0.0016 * u, -90 + a, (st + 0.018) * u)[0] for a in (-44, -26, 26, 44)], 0.018 * u, pesi=CORPO)
    if g >= 3:
        mantello_lacero(S, C, 'regno', (1, 1, 1), S.z_ginocchio - (0.02 + 0.14 * (g - 3)) * u, largo=108 + 14 * (g - 3), stacco=0.085 * u, strappo=0.30, seme=3 + g)
    if g == 4:
        for s in 'LR':
            teschio_spalla(S, C, info, s, 1.05, BRACE_R, k=0.10, alto=0.075)
        for k in range(5):                                             # una corona di ferro dietro le spalle
            a = math.radians(90 + (k - 2) * 30)
            c = _attorno(S, S.z_ascella + 0.05 * u, 90, 0.10)
            v = Vector((math.cos(a), 0.20, math.sin(a))).normalized()
            spunzone(S, C, c + v * 0.05 * u, c + v * (0.46 - 0.05 * abs(k - 2)) * u, 0.034, fe, CORPO)


# ------------------------------------------------------------------ OMBRA: cuoio nero, lame ricurve, un'ala sola
def ombra(S, T, g):
    u, zv, zc, zp, zci = _zone(S)
    C = f'ombra_a{g}'
    cu = CUOIO_NERO
    fe = [FERRO, FERRO, (0.065, 0.060, 0.064), FERRO_NERO, (0.032, 0.026, 0.030)][g]
    bo = [RUGGINE, RUGGINE, (0.16, 0.15, 0.15), (0.20, 0.05, 0.045), (0.34, 0.035, 0.040)][g]
    sciarpa(S, C, 'fascia', (1, 1, 1), 0.07 * u, 0.020 * u + 0.004 * u * g, 0.88 + 0.04 * g)
    z_c = zv - 0.10 * u
    cintura(S, C, 'cuoio', cu, z_c, alto=0.06, stacco=0.026, fibbia=('bordo', bo, 0.045))
    for s in ('R', 'L')[:1 + (g >= 1)]:                                # un pugnale per coscia
        a, b = S.ossa('thigh_' + s)
        for t0 in (0.36, 0.62):
            S.arto(C, 'cuoio', [a, b], t0, t0 + 0.055, nv=2, na=12, colore=cu, stacco=0.03 * u, spessore=0.003 * u, pesi={'thigh_' + s: 1.0})
        sx = 1 if s == 'L' else -1
        hit = S.bvh.ray_cast(a.lerp(b, 0.3) + Vector((sx * 0.4, 0, 0)), Vector((-sx, 0, 0)), 1.0)[0]
        if hit:
            base = hit + Vector((sx * 0.024 * u, 0, 0))
            fodero(S, C, base, base + (b - a).normalized() * 0.27 * u, 0.045 * u, (sx, 0, 0), {'thigh_' + s: 1.0}, cuoio=cu, metallo=bo, manico=(0.02, 0.012, 0.012))
    stivali_nuovi(S, C, 'cuoio', cu, 0.22 + 0.03 * g, risvolto=('cuoio', (0.05, 0.03, 0.026)), cinturino=('cuoio', cu, 'bordo', bo))
    drappo(S, C, 'regno', [150, 200] if g < 2 else [105, 150, 195], 40, zv - 0.11 * u, 0.26 + 0.09 * g, gioco=0.078, strappi=2)
    if g == 0:
        mantello_lacero(S, C, 'stoffa2', (1, 1, 1), zv + 0.08 * u, largo=96, stacco=0.055 * u, cols=17, strappo=0.18, seme=9)
        return
    corazza(S, C, 'cuoio', cu, zv - 0.13 * u, file=1 if g < 3 else 3, dente=0.012, stacco=0.028 + 0.002 * g, scollo=0.18 - 0.03 * g, giro=0.10, spessore=0.005)
    info = spallacci(S, C, 'cuoio' if g == 1 else 'piastre', cu if g == 1 else fe, file=1 + g, lungo=0.34 + 0.09 * g, stacco=0.034 + 0.004 * g, dente=0.016, apertura=152 + 6 * g, lati='L',
                     gonfia=0.010 * g, orlo=(0.018 * u, 'bordo', bo) if g >= 3 else None)
    p0, d, su, av, rad, pesi_s, righe = info['L']
    ult = righe[-1]
    denti(S, C, 'bordo', bo, [ult[i] + d * 0.012 * u for i in range(1, len(ult) - 1, 2)], d, (0.034 + 0.008 * g) * u, 0.032 * u, pesi_s)
    # le lame dell'ala: dallo spallaccio sinistro in fuori e indietro, una sopra l'altra
    for k in range([0, 1, 3, 4, 6][g]):
        b = p0 + d * (0.02 + 0.050 * k) * u + su * (rad + 0.030 * u) + Vector((0, 0.03, 0)) * u
        v = (su * (1.0 - 0.10 * k) + d * (0.35 + 0.16 * k) + Vector((0, 0.45, 0))).normalized()
        S.lama(C, 'piastre', b, b + v * (0.20 + 0.055 * g - 0.022 * k) * u, 0.075 * u, av, spessore=0.007 * u, colore=fe, pesi=_pesi_spalla('L'), n=6, forma=lambda t: (1 - t) ** 0.6 * (0.55 + 0.45 * math.sin(math.pi * min(1, t * 1.6))))
        if g >= 3:
            S.lama(C, 'bordo', b + av * 0.008 * u, b + av * 0.008 * u + v * (0.16 + 0.05 * g - 0.022 * k) * u, 0.022 * u, av, spessore=0.004 * u, colore=bo, pesi=_pesi_spalla('L'), n=4)
    bandoliera(S, C, 'cuoio', CUOIO_V if g < 3 else cu, da_destra=True, stacco=0.045, coltelli=('piastre', fe, None), n_col=2 + min(g, 2))
    bracciale(S, C, 'cuoio' if g < 3 else 'piastre', cu if g < 3 else fe, 0.35, 0.92, stacco=0.017, file=1 + (g >= 2), bordo=('bordo', bo) if g >= 2 else None)
    if g >= 2:
        bandoliera(S, C, 'cuoio', cu, da_destra=False, stacco=0.055, coltelli=('piastre', fe, None), n_col=2)
        schiniere(S, C, 'piastre', fe, 0.04, 0.46, stacco=0.030, file=1 + (g >= 3), ginocchiera=0.07, bordo=('bordo', bo))
        for s in 'LR':                                                  # le lame lungo gli avambracci, piegate all'indietro
            a, b = S.ossa('forearm_' + s)
            dd = (b - a).normalized()
            for k in range(g - 1):
                q = a + dd * (0.30 + 0.17 * k) * (b - a).length + Vector((0, 0.060, 0.0)) * u
                S.lama(C, 'piastre', q, q + (Vector((0, 1.0, 0.25)) - dd * 0.9).normalized() * (0.12 + 0.015 * g) * u, 0.05 * u, Vector((0, 0, 1)), spessore=0.005 * u, colore=fe, pesi={'forearm_' + s: 1.0})
        catena(S, C, [_attorno(S, z_c - (0.02 + 0.07 * math.sin(math.pi * k / 8)) * u, -160 + 11 * k, 0.060) for k in range(9)], 0.012, fe, {'hips': 1.0})
    if g >= 3:
        cintura_teschi(S, C, z_c - 0.02 * u, 0.055, [-20, 200] if g == 3 else [-20, -45, 200, 225], 0.40, occhi=BRACE_R if g == 4 else None)
        c = _attorno(S, S.z_ascella + 0.02 * u, 90, 0.085)              # due spade corte incrociate sulla schiena
        for s in (1, -1):
            v = Vector((s * 0.62, 0.10, 0.78)).normalized()
            fodero(S, C, c + v * 0.20 * u, c - v * 0.24 * u, 0.055 * u, (0, 1, 0), CORPO, cuoio=cu, metallo=bo, manico=(0.03, 0.01, 0.01))
    mantello_lacero(S, C, 'stoffa2' if g < 3 else 'regno', (1, 1, 1), [0, S.z_ascella - 0.16 * u, zv - 0.06 * u, zv - 0.34 * u, S.z_ginocchio - 0.04 * u][g], largo=92 + 8 * g, stacco=(0.07 + 0.012 * g) * u, cols=19, strappo=0.16 + 0.05 * g, seme=13)
    if g == 4:
        _maschera(S, C, 'stoffa2')
        p, n = _sul_busto(S, zp, -90, 0.052 * u)
        osso(S, C, 'teschio_corvo', p + Vector((0, 0.01, 0.04)) * u, 0.62, _verso(Vector((0, -1, 0.15)), Vector((0, -0.25, -1))), CORPO, colore=(0.10, 0.085, 0.08), occhi=BRACE_R)


# ------------------------------------------------------------------ MIETITORE: braccia nude, costole addosso, corvi
def mietitore(S, T, g):
    u, zv, zc, zp, zci = _zone(S)
    xs = S.B['upper_arm_L'].head_local.x
    if g == 'base':
        C = 'mietitore_base'
        pantaloni(S, C, 'stoffa2', (1, 1, 1), S.z_ginocchio - 0.15 * u, largo=0.030, stacco=0.012, pieghe=0.008, z_su=zv - 0.03 * u)
        for s in 'LR':
            spirale(S, C, 'cuoio', CUOIO_V, 'shin_' + s, 0.26, 0.90, giri=5, stacco=0.016)
            spirale(S, C, 'stoffa', (1, 1, 1), 'forearm_' + s, 0.25, 0.96, giri=6, stacco=0.012)
        if S.donna:
            z0 = zv + 0.08 * u
            S.guscio(C, 'stoffa', lambda co: min(co.z - z0, (S.z_ascella + 0.06 * u) - co.z, 1.02 * xs - abs(co.x)), 0.02 * u, (1, 1, 1), seme=(0, -0.5, z0 + 0.08 * u), liscia=12, bordo=(0.006 * u, 'fascia', (1, 1, 1)))
        S.busto(C, 'stoffa', zv - 0.12 * u, zv + 0.03 * u, 0, 360, na=36, nv=4, stacco=0.032 * u, colore=(1, 1, 1), spessore=0.006 * u, drappo=0.0)
        return
    C = f'mietitore_a{g}'
    fe = [FERRO, FERRO, FERRO, FERRO_NERO, (0.030, 0.024, 0.026)][g]
    bo = [RUGGINE, RUGGINE, RUGGINE, (0.17, 0.05, 0.03), (0.28, 0.03, 0.022)][g]
    st = 0.034
    cintura(S, C, 'cuoio', CUOIO_V, zci, alto=0.075 + 0.006 * g, stacco=0.046, fibbia=('bordo', bo, 0.05) if g < 2 else None)
    # la gonna di stracci: davanti, dietro e sui fianchi, più lunga a ogni grado
    drappo(S, C, 'stoffa', [-90, 90] if g < 2 else [-90, -30, 30, 90, 150, 210], 56, zci - 0.02 * u, 0.34 + 0.08 * g, gioco=0.060)
    if g >= 1:
        drappo(S, C, 'regno', [-90, 90], 24, zci - 0.01 * u, 0.42 + 0.08 * g, gioco=0.090, strappi=2)
    stivali_nuovi(S, C, 'cuoio' if g < 3 else 'piastre', CUOIO_V if g < 3 else fe, 0.16 + 0.03 * g, risvolto=('cuoio', CUOIO_NERO), punta=0.02, piastre=0 if g < 3 else 4)
    sciarpa(S, C, 'stoffa', (1, 1, 1), 0.075 * u, 0.026 * u, 1.0 + 0.05 * g)                       # il cappuccio abbassato
    if g == 0:
        catena(S, C, [_attorno(S, zci - (0.03 + 0.06 * math.sin(math.pi * k / 8)) * u, -165 + 13 * k, 0.062) for k in range(9)], pesi={'hips': 1.0})
        osso(S, C, 'osso', _attorno(S, zci - 0.04 * u, -35, 0.075), (0.34, 0.34, 0.20), None, {'hips': 1.0})
        return
    # le cinghie a croce, e sopra le costole
    for v in (True, False)[:1 + (g >= 2)]:
        bandoliera(S, C, 'cuoio', CUOIO_V, da_destra=v, largo=0.055, stacco=0.022)
    if g >= 2:
        if g >= 3:
            corazza(S, C, 'cuoio', CUOIO_NERO, zv - 0.06 * u, file=1, stacco=0.024, scollo=0.15, giro=0.10, spessore=0.005)
        costole(S, C, 3 + g // 2, S.z_ascella + 0.045 * u, 0.056, 0.040 if g < 4 else 0.050, 0.018 + 0.0015 * g)
        S.tubo(C, 'osso', [_attorno(S, S.z_ascella + (0.075 - 0.07 * k) * u, -90, 0.050 if g < 4 else 0.060) for k in range(4)], [0.022 * u, 0.026 * u, 0.024 * u, 0.012 * u], OSSO, lati=6, pesi=CORPO)
        spina_dorsale(S, C, S.z_ascella + 0.10 * u, 6 + g // 2, 0.050)
    # spalla destra: il cranio del corvo; sinistra: osso e punte
    info = spallacci(S, C, 'cuoio' if g < 3 else 'piastre', CUOIO_NERO if g < 3 else fe, file=2 + g // 2, lungo=0.36 + 0.07 * g, stacco=0.034 + 0.003 * g, dente=0.016, apertura=158 + 4 * g, gonfia=0.010 * g,
                     lati='R' if g == 1 else 'LR', orlo=(0.022 * u, 'bordo', bo) if g >= 3 else None)
    b, d, su, av = _spalla(info, 'R', 0.035, 0.030, u)
    osso(S, C, 'teschio_corvo', b, [0, 0.95, 1.10, 1.35, 1.75][g], _verso(su * 0.95 - d * 0.10, d * 0.80 + AVANTI * 0.75), _pesi_spalla('R'), occhi=BRACE_R if g >= 2 else None)
    if g >= 2:
        for k in range(3 + (g - 2)):                                   # costole piantate nella spalla sinistra, a ventaglio
            q, d, su, av = _spalla(info, 'L', 0.01 + 0.055 * k, 0.015, u)
            v = (su * (1.0 - 0.14 * k) + d * (0.15 + 0.26 * k)).normalized()
            osso(S, C, 'costola', q, (0.40, 0.44, 0.24 + 0.055 * g - 0.022 * k), _verso(v, -d * 0.6 + Vector((0, 0.8, 0))), _pesi_spalla('L'))
    # le penne al collo, da un corvo per grado
    if g >= 2:
        for s in (1, -1):
            for k in range(3 + g):
                a = 90 - s * (10 + (100 / (2 + g)) * k)
                q = _attorno(S, zc - 0.045 * u, a, 0.045)
                S.lama(C, 'piume', q, q + (S.dir(a) * 0.9 + SU * (0.75 - 0.10 * k) + Vector((0, 0.15, 0))).normalized() * (0.15 + 0.030 * g) * u, 0.085 * u, (S.dir(a) - SU * 0.8) * 0.4 + Vector((0, 1.0 if a > 0 else -1.0, 0)), spessore=0.005 * u, colore=(0.020, 0.018, 0.022), pesi={'chest': 0.8, 'neck': 0.2}, n=5,
                       forma=lambda t: math.sin(math.pi * (0.18 + 0.80 * t)) ** 0.8)
    bracciale(S, C, 'cuoio' if g < 3 else 'piastre', CUOIO_NERO if g < 3 else fe, 0.35, 0.93, stacco=0.020, file=1 + (g >= 3), bordo=('bordo', bo) if g >= 2 else None)
    for s in 'LR':                                                     # ossa legate agli avambracci e agli stinchi, come stecche
        a, bb = S.ossa('forearm_' + s)
        dd = (bb - a).normalized()
        for k in (-1, 1)[:1 + (g >= 2)]:
            q = a + dd * 0.16 * (bb - a).length + Vector((0, 0.030 * k, 0.062)) * u
            osso(S, C, 'osso', q, (0.40, 0.40, 0.165), _verso(-dd, Vector((0, 0, 1))), {'forearm_' + s: 1.0})
        if g >= 2:
            a, bb = S.ossa('shin_' + s)
            osso(S, C, 'teschio_rado', a + Vector((0, -0.080, 0.0)) * u, 0.60 + 0.05 * g, _gira(8), {'shin_' + s: 0.6, 'thigh_' + s: 0.4}, occhi=BRACE_R if g == 4 else None)
            for k in (-1, 1):
                osso(S, C, 'osso', a + Vector((0.030 * k, -0.070, -0.075)) * u, (0.42, 0.42, 0.30), _verso(-(bb - a).normalized(), AVANTI), {'shin_' + s: 1.0})
    # la catena della falce attorno ai fianchi, coi teschi di chi ha già pagato
    for k0 in range(1 + (g >= 3)):
        catena(S, C, [_attorno(S, zci - (0.035 + 0.045 * k0 + 0.050 * abs(math.sin(math.pi * k / 7))) * u, 360 * k / 28, 0.075 + 0.012 * k0) for k in range(28)], 0.015, fe, {'hips': 1.0}, chiusa=True)
    cintura_teschi(S, C, zci - 0.05 * u, 0.090, [[], [-55], [-55, -125], [-55, -125, 0, 180], [-55, -125, 0, 180, 40, 140]][g], 0.46, occhi=BRACE_R if g == 4 else None)
    mantello_lacero(S, C, 'stoffa' if g < 3 else 'regno', (1, 1, 1), [0, zv - 0.04 * u, zv - 0.32 * u, S.z_ginocchio - 0.06 * u, S.z_caviglia + 0.16 * u][g], largo=84 + 10 * g, stacco=(0.065 + 0.010 * g) * u, cols=19, strappo=0.20 + 0.05 * g, seme=21)
    if g >= 3:
        # le costole che si aprono dietro la schiena, come ali spolpate
        c = _attorno(S, S.z_ascella + 0.04 * u, 90, 0.105)
        for s in (1, -1):
            for k in range(2 + (g == 4) * 2):
                a = math.radians(66 - 25 * k)
                v = Vector((s * math.cos(a), 0.42, math.sin(a))).normalized()
                osso(S, C, 'costola', c + Vector((s * 0.05, 0, 0.03 - 0.045 * k)) * u, (0.75, 0.80, (0.50 if g == 3 else 0.68) - 0.055 * k), _verso(v, Vector((-s * 0.35, 0.10, 1.0)) if k < 2 else Vector((s * 0.2, 0.0, 1.0))), CORPO)
        p, n = _sul_busto(S, zp + 0.03 * u, -90, 0.078 * u)
        if g == 4:
            osso(S, C, 'teschio', p, 0.98, _verso(Vector((0, -0.10, 1)), AVANTI), CORPO, occhi=BRACE_R)
            q, d, su, av = _spalla(info, 'L', 0.06, 0.060, u)
            osso(S, C, 'teschio', q, 1.05, _verso(su * 0.92 + d * 0.30, d * 0.62 + AVANTI * 0.85), _pesi_spalla('L'), occhi=BRACE_R)


# ------------------------------------------------------------------ NEGROMANTE: la veste lunga, il libro alla cintola, le mani di chi non dorme
def negromante(S, T, g):
    u, zv, zc, zp, zci = _zone(S)
    xs = S.B['upper_arm_L'].head_local.x
    z_c = zv - 0.06 * u
    if g == 'base':
        C = 'negromante_base'
        veste_busto(S, C, 'stoffa', (1, 1, 1), zv - 0.10 * u, scollo=0.12, maniche=0.15, collo=(0.05, 'fascia', (1, 1, 1)), stacco=0.016)
        for s in 'LR':                                                 # maniche a campana, strappate in fondo
            a, b = S.ossa('forearm_' + s)
            S.arto(C, 'stoffa', [a, b], 0.05, 0.86, nv=9, na=20, colore=(1, 1, 1), spessore=0.004 * u, stacco=lambda t, ang: (0.02 + 0.10 * _lim((t - 0.1) / 0.75, 0, 1) ** 1.5) * u, rmax=0.12, drappo=0.0)
            S.arto(C, 'fascia', [a, b], 0.80, 0.86, nv=2, na=20, colore=(1, 1, 1), spessore=0.004 * u, stacco=0.117 * u, rmax=0.12, drappo=0.0)
            spirale(S, C, 'stoffa2', (1, 1, 1), 'forearm_' + s, 0.45, 0.96, giri=5, stacco=0.010)
        pantaloni(S, C, 'stoffa2', (1, 1, 1), S.z_caviglia + 0.05 * u, largo=0.0)
        S.falde(C, 'stoffa', [-112.5, -67.5, -22.5, 22.5, 67.5, 112.5, 157.5, -157.5], 44, z_c, z_c - (S.z_caviglia + (S.z_ginocchio - S.z_caviglia) * 0.30), apri=0.07 * u, cols=5, gioco=0.03 * u, colore=(1, 1, 1),
                spessore=0.004 * u, coscia=0.96, stinco=0.92, vivo=0.45)
        return
    C = f'negromante_a{g}'
    fe = [FERRO, FERRO, FERRO, FERRO_NERO, (0.030, 0.032, 0.028)][g]
    bo = [RUGGINE, RUGGINE, BRONZO_V, BRONZO_V, (0.26, 0.20, 0.07)][g]
    cintura(S, C, 'cuoio', CUOIO_V, z_c, alto=0.075, stacco=0.050, fibbia=('bordo', bo, 0.045) if g < 2 else None)
    stivali_nuovi(S, C, 'cuoio', CUOIO_NERO, 0.24, risvolto=('fascia', (1, 1, 1)), stacco=0.026, cinturino=('cuoio', CUOIO_V, 'bordo', bo))
    drappo(S, C, 'regno', [-90], 26, z_c, 0.44 + 0.08 * g, gioco=0.075, strappi=2)
    # il libro incatenato al fianco, coi fermagli
    p = _attorno(S, z_c - 0.15 * u, 8, 0.115)
    R = _verso(SU, S.dir(8))
    gr = (0.80 + 0.07 * g)
    for par, col, dim, dy in (('cuoio', CUOIO_V if g < 3 else CUOIO_NERO, (0.062, 0.026, 0.080), 0.0), ('carta', CARTA_V, (0.057, 0.020, 0.074), 0.0)):
        import bmesh
        M = Matrix.Translation(p + (Vector((0, 0, 0)) if par == 'cuoio' else S.dir(100) * 0.010 * u)) @ R @ Matrix.Diagonal((dim[0] * 2 * u * gr, dim[1] * 2 * u * gr, dim[2] * 2 * u * gr, 1))
        S.mesh_primitiva(C, par, lambda bm: bmesh.ops.create_cube(bm, size=1.0, calc_uvs=True), col, {'hips': 0.7, 'thigh_L': 0.3}, M)
    osso(S, C, 'teschio_rado', p + S.dir(8) * 0.022 * u * gr, 0.36, R, {'hips': 0.7, 'thigh_L': 0.3}, occhi=FUOCO_V if g >= 3 else None)
    catena(S, C, [_attorno(S, z_c, -18, 0.062), p + Vector((0, 0, 0.085)) * u, _attorno(S, z_c, 34, 0.062)], 0.012, fe, {'hips': 1.0})
    # ossicini appesi
    for k, a in enumerate((-140, -122, -58, -40)[:2 + (g >= 1) * 2]):
        osso(S, C, 'osso', _attorno(S, z_c - 0.045 * u, a, 0.068), (0.30, 0.30, 0.13 + 0.03 * (k % 2)), None, {'hips': 1.0})
    if g == 0:
        sciarpa(S, C, 'stoffa2', (1, 1, 1), 0.075 * u, 0.030 * u, 1.05)
        return
    # la collana di vertebre
    giro = anello_collo(S, (0.15 + 0.012 * g) * u, 0.036 * u, n=26)
    for i in range(0, 26):
        if i % 2 == 0 and giro[i].y < S.ossa('neck')[0].y + 0.03 * u:
            osso(S, C, 'vertebra', giro[i], 0.46, _verso(S.fuori(giro[i]), SU), CORPO)
    # mantella corta strappata, poi il mantello fino a terra
    mantello_lacero(S, C, 'stoffa2', (1, 1, 1), S.z_ascella - (0.02 + 0.03 * g) * u, largo=150, stacco=0.050 * u, cols=23, strappo=0.12, seme=31)
    if g >= 2:
        mantello_lacero(S, C, 'regno', (1, 1, 1), [0, 0, zv - 0.30 * u, S.z_ginocchio - 0.18 * u, S.z_caviglia + 0.05 * u][g], largo=104 + 8 * g, stacco=(0.095 + 0.012 * g) * u, cols=21, strappo=0.24 + 0.03 * g, seme=17)
    info = spallacci(S, C, 'cuoio' if g < 3 else 'piastre', CUOIO_NERO if g < 3 else fe, file=2 + g // 2, lungo=0.34 + 0.06 * g, stacco=0.040 + 0.002 * g, dente=0.016, apertura=158 + 4 * g, gonfia=0.014 * g, orlo=(0.020 * u, 'bordo', bo) if g >= 2 else None)
    if g >= 2:
        for s in 'LR':                                                 # un teschio per spalla; dal terzo grado con la candela sopra
            teschio_spalla(S, C, info, s, 0.92 + 0.12 * (g - 2), FUOCO_V if g >= 3 else None, k=0.045, alto=0.052)
            if g >= 3:
                q, d, su, av = _spalla(info, s, 0.045, 0.052 + 0.115 * (0.92 + 0.12 * (g - 2)), u)
                for j, (dx, h) in enumerate(((0.0, 0.085), (0.035, 0.055), (-0.030, 0.045))[:1 + (g - 2)]):
                    k0 = q + d * dx * u - su * 0.012 * u
                    S.tubo(C, 'carta', [k0, k0 + su * h * 0.6 * u, k0 + su * h * u], [0.021 * u, 0.017 * u, 0.015 * u], (0.62, 0.54, 0.38), lati=7, pesi=_pesi_spalla(s))
                    S.gemma(C, 'gemma', k0 + su * (h + 0.012) * u, 0.017 * u, su, FUOCO_V, pesi=_pesi_spalla(s), alto=2.6, accesa=True)
    bracciale(S, C, 'cuoio' if g < 3 else 'piastre', CUOIO_NERO if g < 3 else fe, 0.60, 0.96, stacco=0.014, file=1)
    if g >= 2:
        # la mano che gli tiene chiuso il mantello sul petto
        p, n = _sul_busto(S, zp + 0.075 * u, -90, 0.060 * u)
        for s in ((1, -1) if g >= 3 else (1,)):
            osso(S, C, 'mano', p + Vector((s * (0.115 if g >= 3 else 0.085), 0.0, 0.065)) * u, (s * 0.88, 0.88, 0.88), _verso(Vector((-s * 1.0, -0.12, -0.55)), Vector((0, 1, 0))), CORPO)
        S.gemma(C, 'gemma', p + Vector((0, -0.020, -0.005)) * u, (0.026 + 0.004 * g) * u, AVANTI, FUOCO_V, pesi=CORPO, castone=('bordo', bo), accesa=g >= 3)
    if g >= 3:
        # il colletto di costole, dietro la nuca
        a, _ = S.ossa('neck')
        for k in range(-3, 4):
            an = math.radians(90 + 23 * k)
            v = Vector((math.cos(an), math.sin(an) * 0.75, 0))
            osso(S, C, 'costola', a + Vector((v.x * 0.105, v.y * 0.105 + 0.02, -0.02)) * u, (0.46, 0.50, (0.28 + 0.045 * (g - 3)) - 0.018 * abs(k)), _verso(Vector((v.x * 0.55, v.y * 0.55, 1.0)), -v), {'chest': 0.85, 'neck': 0.15})
    if g == 4:
        spina_dorsale(S, C, S.z_ascella + 0.09 * u, 7, 0.150, 1.25)
        # le mani dei sepolti che gli si alzano dietro le spalle, a raggiera
        c = _attorno(S, S.z_ascella + 0.05 * u, 90, 0.150)
        for k in range(-2, 3):
            an = math.radians(90 + 33 * k)
            v = Vector((math.cos(an), 0.30, math.sin(an))).normalized()
            l = 0.36 - 0.035 * abs(k)
            for dx in (0.012, -0.012):
                osso(S, C, 'osso', c + v * l * u + v.cross(Vector((0, 1, 0))).normalized() * dx * u, (0.34, 0.34, l * 0.92), _verso(v, AVANTI), CORPO)
            osso(S, C, 'mano', c + v * (l + 0.015) * u, (1.15, 1.15, 1.15), _verso(v, AVANTI), CORPO)
        cintura_teschi(S, C, z_c, 0.078, [-90], 0.66, occhi=FUOCO_V)


def negromante_elmo(S, T, g):
    u = S.u
    C = f'negromante_ae{g}'
    if g == 1:                                                         # una corona di ossicini infilati in una corda
        _cerchio_testa(S, T, C, 'cuoio', CUOIO_V, T.zf + 0.018 * u, 0.009 * u, cala=0.02)
        for fa in range(-150, 151, 25):
            b = T.p(fa, T.zf + 0.018 * u - 0.00006 * abs(fa) * u, 0.012 * u)
            osso(S, C, 'osso', b + SU * 0.062 * u, (0.22, 0.22, 0.075), _verso(SU + T.n(fa) * 0.25, T.n(fa)), PT)
        return
    cappuccio(S, T, C, stacco=[0, 0, 0.022, 0.022, 0.026][g], coda=[0, 0, 0.7, 0.9, 0.35][g], mezzo=48, alza=[0, 0, 0, 0.008, 0.018][g])
    rag = _raggio_elmo(T, 0.026 * u)
    if g == 2:
        _fascia_testa(S, T, C, 'fascia', (1, 1, 1), T.zf + 0.040 * u, 0.04, cala=0.0, stacco=0.034)
        osso(S, C, 'teschio_rado', Vector((0, T.cy, T.zf + 0.050 * u)) + T.n(0) * (rag(0, T.zf) + 0.022 * u), 0.52, _gira(-8), PT)
        return
    if g == 3:                                                         # il cranio di una bestia calato sulla fronte
        osso(S, C, 'teschio', Vector((0, T.cy - 0.066 * u, T.zf + 0.092 * u)), (1.24, 1.12, 1.04), _gira(-14), PT, occhi=FUOCO_V)
        for s in (1, -1):
            corna(S, C, Vector((0, T.cy, T.zf + 0.105 * u)) + T.n(s * 60) * (rag(s * 60, T.zf) * 0.86), s, 0.034, OSSO, [(0, 0, 0), (0.09, 0.06, 0.04), (0.16, 0.13, 0.0), (0.18, 0.12, -0.10), (0.14, 0.04, -0.15)], parte='osso')
        return
    # la corona dei sepolti: costole attorno alla fronte, candele fra l'una e l'altra, la faccia nel buio
    _cerchio_testa(S, T, C, 'bordo', BRONZO_V, T.zf + 0.045 * u, 0.016 * u, cala=0.0, stacco=0.034)
    for k in range(-4, 5):
        fa = k * 26
        b = Vector((0, T.cy, T.zf + 0.045 * u)) + T.n(fa) * (rag(fa, T.zf) + 0.012 * u)
        osso(S, C, 'costola', b, (0.30, 0.34, 0.27 - 0.020 * abs(k)), _verso(SU + T.n(fa) * 0.42, -T.n(fa)), PT)
        if k % 2:
            q = b + T.n(fa + 13) * 0.004 * u
            S.tubo(C, 'carta', [q, q + SU * 0.05 * u], [0.014 * u, 0.012 * u], (0.62, 0.54, 0.38), lati=6, pesi=PT)
            S.gemma(C, 'gemma', q + SU * 0.062 * u, 0.012 * u, SU, FUOCO_V, pesi=PT, alto=2.6, accesa=True)
    osso(S, C, 'teschio', Vector((0, T.cy, T.zf - 0.028 * u)) + T.n(0) * (_raggio_elmo(T, 0.010 * u)(0, T.zf - 0.04 * u) - 0.060 * u), (1.08, 1.04, 1.08), None, PT, occhi=FUOCO_V)


# ------------------------------------------------------------------ gli elmi: attrezzi
# Richiesta dell'autore (26 dicembre): «il teschio come elmo mi piace ma solo per Hoshimi [il Negromante], le altre personalizzale alla classe, elmi non solo scheletri». Le altre tre
# classi non hanno più ossa in testa: la Lama ferro e tempesta, l'Ombra maschere e lame, il Mietitore è il boia. Quello che arde secondo il potenziamento lo fa il client (godot/script/elmi.gd).
ACCIAIO = (0.300, 0.300, 0.330)                                        # parte «acciaio»: le lame lucide, che nessuna classe tinge
LACCA = (0.016, 0.014, 0.018)
CORDA = (0.260, 0.175, 0.085)


def lama_piega(S, C, punti, larghi, normale, spess=0.005, colore=FERRO_NERO, parte='piastre', pesi=PT):
    """Una lama piatta lungo una linea qualsiasi (falci, mezzelune, saette): `larghi` per punto, in u; il piatto guarda `normale`."""
    P = [Vector(p) for p in punti]
    nn = Vector(normale).normalized()
    m = len(P)
    righe = []
    for i, p in enumerate(P):
        t = (P[min(i + 1, m - 1)] - P[max(i - 1, 0)]).normalized()
        lato = t.cross(nn).normalized()
        w = larghi[i] * S.u / 2 + 0.0010
        s = spess * S.u * (0.35 + 0.65 * min(1.0, larghi[i] / max(larghi)))
        righe.append([p - lato * w, p + nn * s, p + lato * w, p - nn * s])

    def fuori(q):
        return Vector(q) - min(P, key=lambda c: (c - Vector(q)).length_squared)
    S.griglia(C, parte, [list(reversed(r)) for r in righe], colore, chiusa=True, pesi=pesi, fuori=fuori, orli=None)


def _curva(punti, n=9):
    """Una linea morbida per i punti dati (Catmull-Rom)."""
    P = [Vector(p) for p in punti]
    P = [P[0] * 2 - P[1]] + P + [P[-1] * 2 - P[-2]]
    out = []
    tratti = len(P) - 3
    for i in range(n):
        x = i / (n - 1) * tratti
        k = min(tratti - 1, int(x))
        t = x - k
        a, b, c, d = P[k], P[k + 1], P[k + 2], P[k + 3]
        out.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out


def cappuccio(S, T, C, parte='stoffa', stacco=0.020, mezzo=48, sporge=0.032, cade=0.085, coda=1.0, orlo='fascia', alza=0.0):
    """Un cappuccio cucito: sporge sulla fronte, si stringe alla nuca, si apre a pieghe sulle spalle; la punta si piega all'indietro e ricade (`coda`: quanto, 0 = tondo; `alza`: posto per quello che ci sta sotto).
    Giocando la testa si vede sempre da dietro: è lì che deve avere una forma."""
    u = S.u
    base = _raggio_elmo(T, stacco * u)
    z0, zb, zg = T.zf + 0.030 * u, T.z_collo - 0.055 * u, T.zf - 0.100 * u
    cen = Vector((0, T.cy, T.zf - 0.010 * u))
    lontano = lambda fa: abs((fa + 180) % 360 - 180)                   # quanto è lontano dalla fronte

    def falda(fa):
        return max(0.0, 1.0 - max(0.0, lontano(fa) - mezzo) / 44.0) ** 1.6

    def piega(fa, ampia):
        a = math.radians(fa)
        return ampia * u * (0.62 * math.sin(9 * a + 0.9 * math.sin(2 * a)) + 0.38 * math.sin(17 * a + 1.3))

    def giu(fa, z):
        r = base(fa, z)
        dietro = min(1.0, max(0.0, (lontano(fa) - mezzo) / 50.0))
        nodo = math.exp(-((z - (T.z_collo + 0.022 * u)) / (0.040 * u)) ** 2)
        r = max(T.r(fa, z) + 0.012 * u, r * (1 - 0.23 * nodo * dietro))
        apre = max(0.0, (T.z_collo + 0.012 * u - z) / (0.067 * u))
        r += cade * u * apre ** 1.25 + piega(fa, 0.0024 + 0.0052 * nodo + 0.0125 * apre)
        k = 0.30 + 0.70 * min(1.0, max(0.0, (z - zg) / (z0 - zg)))
        return Vector((0, T.cy, z)) + T.n(fa) * r + Vector((0, -sporge * u * falda(fa) * k, 0))
    nb = 31
    sotto = [mezzo + (360 - 2 * mezzo) * i / (nb - 1) for i in range(nb)]
    nr = 11
    righe = [[giu(fa, zb + (z0 - zb) * k / nr) for fa in sotto] for k in range(nr + 1)]
    S.griglia(C, parte, righe, (1, 1, 1), spessore=0.005 * u, pesi=PT, fuori=lambda p: Vector(p) - Vector((0, T.cy, p.z)))
    nf = 8
    davanti = [-mezzo + 2 * mezzo * (i + 1) / (nf + 1) for i in range(nf)]
    tutti = sotto + [360 + a for a in davanti]
    H = T.cima.z - z0 + (stacco + alza) * u
    dorso = _curva([(0, T.cy, z0), (0, T.cy + 0.006 * u, z0 + 0.50 * H), (0, T.cy + 0.034 * u, z0 + 0.98 * H), (0, T.cy + (0.075 + 0.020 * coda) * u, z0 + H + (0.004 + 0.022 * coda) * u),
                    (0, T.cy + (0.100 + 0.062 * coda) * u, z0 + H + (-0.026 + 0.022 * coda) * u), (0, T.cy + (0.112 + 0.092 * coda) * u, z0 + H - (0.060 + 0.014 * coda) * u)], 14)
    largo = [1.0, 1.0, 0.985 + alza * 1.5, 0.95 + alza * 3, 0.89 + alza * 3, 0.785 + alza * 2, 0.665, 0.545, 0.425, 0.315, 0.215, 0.130, 0.060, 0.010]
    su = [righe[-1] + [Vector((0, T.cy, z0)) + T.n(fa) * (base(fa, z0) + piega(fa, 0.0022)) + Vector((0, -sporge * u, 0)) for fa in davanti]]
    for k in range(1, 14):
        c = dorso[k]
        t = (dorso[min(13, k + 1)] - dorso[k - 1]).normalized()
        A = Vector((0, -t.z, t.y))
        riga = []
        for fa in tutti:
            a = math.radians(fa)
            r = base(fa, z0) * largo[k] + piega(fa, 0.0030 + 0.0045 * math.sin(math.pi * k / 13)) * largo[k] ** 0.5
            p = c + Vector((math.sin(a) * r, 0, 0)) + A * math.cos(a) * r + Vector((0, -sporge * u * falda(fa) * (1 - k / 13) ** 2.2, 0))
            d = (p - cen).normalized()
            hit = T.bvh.ray_cast(cen + d * 0.6 * u, -d)[0]             # mai dentro il cranio
            if hit is not None and (p - cen).length < (hit - cen).length + 0.010 * u:
                p = cen + d * ((hit - cen).length + 0.010 * u)
            riga.append(p)
        su.append(riga)
    S.griglia(C, parte, su, (1, 1, 1), chiusa=True, spessore=0.005 * u, pesi=PT, fuori=lambda p: Vector(p) - min(dorso, key=lambda c: (c - Vector(p)).length_squared), orli=None)
    if orlo:                                                           # il cordoncino lungo l'apertura
        giro = [r[-1] for r in righe] + su[0][nb:] + [r[0] for r in reversed(righe)]
        S.tubo(C, orlo, giro, 0.0052 * u, CUOIO_NERO if orlo == 'cuoio' else (1, 1, 1), lati=5, pesi=PT)

    def pelle(fa, z):
        """Un punto sulla stoffa, per posarci sopra qualcosa."""
        return giu(fa, min(z, z0))
    return pelle, dorso


def nastri(S, C, parte, basi, lungo, largo=0.026, fuori=Vector((0, 1, 0)), apri=0.03, colore=(1, 1, 1)):
    """Nastri che ricadono da ogni punto di `basi`, uno più lungo dell'altro."""
    u = S.u
    for i, b in enumerate(basi):
        l = lungo * (1.0 - 0.17 * (i % 3)) * u
        s = 1 if b.x >= 0 else -1
        pts = _curva([b, b + fuori * 0.022 * u - SU * l * 0.10, b + fuori * 0.040 * u - SU * l * 0.42 + Vector((s * apri * 0.4, 0, 0)) * u, b + fuori * 0.026 * u - SU * l * 0.75 + Vector((s * apri, 0, 0)) * u,
                      b + fuori * 0.040 * u - SU * l + Vector((s * apri * 1.3, 0, 0)) * u], 9)
        S.striscia(C, parte, pts, [largo * k * u for k in (0.8, 1.0, 1.05, 1.0, 1.0, 0.95, 0.9, 0.75, 0.15)], spessore=0.003 * u, colore=colore, pesi=PT, proietta=False, normali=[fuori] * 9)


def paranuca(S, T, C, colore, orlo, file, z0, alto, svaso, da=58, stacco=0.016, na=17):
    """Le file di lamelle che scendono dall'elmo sul collo, dietro e ai lati, sempre più larghe."""
    u = S.u
    rag = _raggio_elmo(T, stacco * u)
    fas = [da + (360 - 2 * da) * i / (na - 1) for i in range(na)]
    cen = Vector((0, T.cy, z0))
    for k in range(file):
        za, zb = z0 - alto * u * k / file, z0 - alto * u * (k + 1.18) / file
        apre = lambda t: (svaso * t ** 1.25 + 0.006) * u
        sopra = [Vector((0, T.cy, za)) + T.n(fa) * (rag(fa, z0) + apre(k / file) + 0.004 * u) for fa in fas]
        sotto = [Vector((0, T.cy, zb)) + T.n(fa) * (rag(fa, z0) + apre((k + 1.18) / file) + 0.004 * u) for fa in fas]
        S.griglia(C, 'piastre', [sotto, [(a + b) / 2 + T.n(fa) * 0.004 * u for a, b, fa in zip(sotto, sopra, fas)], sopra], colore, spessore=0.004 * u, pesi=PT,
                  fuori=lambda p: Vector(p) - Vector((0, T.cy, p.z)), orli='file0', per_fila=3)
        S.tubo(C, 'bordo', sotto, 0.0048 * u, orlo, lati=5, pesi=PT)


def _punto(T, rag, fa, z, su=0.0):
    return Vector((0, T.cy, z)) + T.n(fa) * (rag(fa, z) + su)


def feritoia(S, T, C, rag, z, mezzo, alto, colore, accesa, sale=0.0, passi=3):
    """La fessura degli occhi: due tratti che partono dal naso; `sale`: quanto si alzano verso le tempie (cattiveria)."""
    u = S.u
    for s in (1, -1):
        for k in range(passi):
            a0, a1 = s * mezzo * k / passi, s * mezzo * (k + 1) / passi
            if k == 0:
                a0 = s * 3
            q0, q1 = _punto(T, rag, a0, z + sale * u * k / passi, 0.004 * u), _punto(T, rag, a1, z + sale * u * (k + 1) / passi, 0.004 * u)
            S.lama(C, 'gemma' if accesa else 'cuoio', q0, q1, alto * u, T.n((a0 + a1) / 2), spessore=0.003 * u, colore=colore, pesi=PT, n=3, forma=lambda t, k=k: 1.0 if k < passi - 1 else 1.0 - 0.75 * t)


# ------------------------------------------------------------------ gli elmi della Lama: ferro nero, mezzelune di bronzo, la saetta
def lama_elmo(S, T, g):
    u = S.u
    C = f'lama_ae{g}'
    fe = [0, FERRO, FERRO, (0.070, 0.066, 0.070), FERRO_NERO][g]
    bo = RUGGINE if g == 1 else BRONZO_V
    z_o = T.zf - 0.052 * u
    AV = Vector((0, -1, 0))
    if g == 1:                                                         # una cuffia di ferro col nasale, le guance e il paranuca
        rag = _raggio_elmo(T, 0.014 * u)
        cima = _calotta(S, T, C, 'piastre', fe, rag, T.zf + 0.012 * u, T.cima.z + 0.03 * u, aguzza=True)
        _fascia_testa(S, T, C, 'bordo', bo, T.zf + 0.018 * u, 0.034, cala=0.0, stacco=0.018, spessore=0.006)
        S.lama(C, 'piastre', T.p(0, T.zf + 0.02 * u, 0.020 * u), T.p(0, T.zf - 0.085 * u, 0.026 * u), 0.034 * u, AV, spessore=0.006 * u, colore=fe, pesi=PT, n=4, forma=lambda t: 0.8 + 0.4 * t)
        paranuca(S, T, C, fe, bo, 2, T.zf + 0.006 * u, 0.120, 0.030, da=66)
        spunzone(S, C, cima - SU * 0.012 * u, cima + SU * 0.060 * u, 0.018, bo, PT, parte='bordo')
        return
    rag, cima = _elmo_chiuso(S, T, C, 'piastre', fe, 0.019 * u, punta=[0, 0, 0.0, 0.03, 0.02][g] * u, becco=[0, 0, 0.0, 0.034, 0.012][g] * u)
    if g == 2:                                                         # un secchio di ferro con la croce di bronzo e i buchi per respirare
        feritoia(S, T, C, rag, z_o, 46, 0.018, (0.004, 0.003, 0.003), False)
        S.lama(C, 'bordo', _punto(T, rag, 0, T.zf + 0.06 * u, 0.004 * u), _punto(T, rag, 0, T.z_collo + 0.03 * u, 0.006 * u), 0.026 * u, AV, spessore=0.006 * u, colore=bo, pesi=PT, n=4, forma=lambda t: 1.0)
        _fascia_testa(S, T, C, 'bordo', bo, T.zf - 0.020 * u, 0.022, cala=0.0, stacco=0.024, spessore=0.005)
        for s in (1, -1):
            for j in range(3):
                for k in range(3):
                    fa = s * (16 + 11 * k)
                    z = T.zf - (0.092 + 0.020 * j) * u
                    S.sfera(C, 'cuoio', _punto(T, rag, fa, z, 0.0018 * u), 0.0050 * u, (0.003, 0.002, 0.002), pesi=PT, seg=(6, 4))
        for k in range(5):
            spunzone(S, C, cima + Vector((0, (0.10 - 0.05 * k), -0.012 * abs(k - 2))) * u, cima + Vector((0, 0.13 - 0.055 * k, 0.075 - 0.012 * abs(k - 2))) * u, 0.018, bo, PT, parte='bordo')
        return
    paranuca(S, T, C, fe, bo, g, T.zf - 0.030 * u, 0.135 + 0.010 * (g - 3), 0.050 + 0.010 * (g - 3), da=62, stacco=0.024)
    fronte = _punto(T, rag, 0, T.zf + 0.045 * u, 0.006 * u)
    if g == 3:                                                         # il becco d'acciaio; sulla fronte due mezzelune di bronzo e il sole di chi ha giurato
        feritoia(S, T, C, rag, z_o, 42, 0.019, BRACE_R, True, sale=0.016)
        for z in (0.085, 0.105, 0.125):                                # le stecche sulla bocca
            P = [_punto(T, rag, fa, T.zf - z * u, 0.004 * u) for fa in range(-34, 35, 17)]
            S.tubo(C, 'acciaio', P, 0.0036 * u, ACCIAIO, lati=5, pesi=PT)
        for s in (1, -1):
            c = fronte + Vector((s * 0.012, 0.004, 0.004)) * u
            pts = _curva([c, c + Vector((s * 0.070, 0.010, 0.040)) * u, c + Vector((s * 0.128, 0.020, 0.130)) * u, c + Vector((s * 0.130, 0.030, 0.235)) * u, c + Vector((s * 0.092, 0.036, 0.320)) * u], 9)
            lama_piega(S, C, pts, [0.030, 0.046, 0.056, 0.058, 0.054, 0.046, 0.034, 0.018, 0.001], AV, 0.005, ACCIAIO, 'acciaio')
        S.sfera(C, 'bordo', fronte + Vector((0, -0.004, 0.006)) * u, 0.030 * u, BRONZO_V, pesi=PT, seg=(12, 6), scala=(1, 0.32, 1))
        S.gemma(C, 'gemma', fronte + Vector((0, -0.014, 0.006)) * u, 0.013 * u, AV, BRACE_R, pesi=PT, accesa=True)
        return
    # la tempesta: la visiera a sbarre con la brace dietro, due saette per corna, la cresta di lame dalla fronte alla nuca, la criniera del regno
    for s in (1, -1):
        for k in range(2):
            a0, a1 = s * (3 + 20 * k), s * (23 + 20 * k)
            S.lama(C, 'gemma', _punto(T, rag, a0, z_o, 0.003 * u), _punto(T, rag, a1, z_o + 0.012 * u * k, 0.003 * u), 0.030 * u, T.n((a0 + a1) / 2), spessore=0.002 * u, colore=BRACE_R, pesi=PT, n=3, forma=lambda t, k=k: 1.0 - 0.5 * t * k)
    for fa in range(-40, 41, 10):
        S.tubo(C, 'acciaio', [_punto(T, rag, fa, T.zf - z * u, 0.009 * u) for z in (0.022, 0.050, 0.085, 0.130)], [0.0050 * u, 0.0058 * u, 0.0055 * u, 0.0040 * u], ACCIAIO, lati=5, pesi=PT)
    for z in (0.020, 0.092):
        S.tubo(C, 'bordo', [_punto(T, rag, fa, T.zf - z * u, 0.010 * u) for fa in range(-54, 55, 12)], 0.0066 * u, bo, lati=6, pesi=PT)
    for s in (1, -1):
        c = Vector((0, T.cy, T.zf + 0.040 * u)) + T.n(s * 38) * (rag(s * 38, T.zf + 0.02 * u) - 0.004 * u)
        dv = [(0, 0, 0), (0.085, 0.010, 0.062), (0.050, 0.014, 0.112), (0.150, 0.026, 0.205), (0.108, 0.030, 0.252), (0.212, 0.046, 0.420)]
        pts, lar = [], []
        for (a, b), (wa, wb) in zip(zip(dv, dv[1:]), ((0.050, 0.060), (0.056, 0.052), (0.052, 0.050), (0.046, 0.040), (0.038, 0.001))):
            for t in (0.0, 0.55, 0.96):
                pts.append(c + (Vector((s * a[0], a[1], a[2])).lerp(Vector((s * b[0], b[1], b[2])), t)) * u)
                lar.append(wa + (wb - wa) * t)
        pts.append(c + Vector((s * dv[-1][0], dv[-1][1], dv[-1][2])) * u)
        lar.append(0.001)
        lama_piega(S, C, pts, lar, AV, 0.0065, ACCIAIO, 'acciaio')
    for k in range(7):                                                 # la cresta
        t = k / 6
        fa = 0 if t < 0.5 else 180
        a = math.radians(-62 + 150 * t)
        r = (T.cima.z + 0.022 * u) - (T.zf + 0.02 * u)
        d = Vector((0, math.sin(a), math.cos(a)))
        lungo_y = (rag(fa, T.zf + 0.02 * u)) if fa == 0 else rag(180, T.zf + 0.02 * u)
        b = Vector((0, T.cy, T.zf + 0.02 * u)) + Vector((0, d.y * lungo_y, d.z * r))
        alto = (0.085 + 0.075 * math.sin(math.pi * min(1.0, t * 1.15))) * u
        lama_piega(S, C, [b - d * 0.010 * u, b + d * alto * 0.5 + Vector((0, 0.010, 0)) * u, b + d * alto + Vector((0, 0.034, 0)) * u], [0.052, 0.036, 0.001], Vector((1, 0, 0)), 0.0060, bo, 'bordo')
    for i, x in enumerate((-0.030, -0.015, 0.0, 0.015, 0.030)):        # la criniera: cinque code di crine del colore del regno
        b = Vector((x * u, T.cy + 0.035 * u, T.cima.z + 0.022 * u))
        l = 1.0 - 0.16 * abs(i - 2) + 0.05 * (i % 2)
        pts = _curva([b, b + Vector((x * 0.6, 0.090, 0.012)) * u, b + Vector((x * 1.4, 0.150, -0.100 * l)) * u, b + Vector((x * 2.2, 0.160, -0.240 * l)) * u, b + Vector((x * 3.0, 0.135, -0.390 * l)) * u], 9)
        S.striscia(C, 'regno', pts, [w * u for w in (0.022, 0.032, 0.038, 0.040, 0.040, 0.036, 0.030, 0.020, 0.006)], spessore=0.004 * u, colore=(1, 1, 1), pesi=PT, proietta=False, normali=[Vector((0.0, 1.0, 0.35))] * 9)


# ------------------------------------------------------------------ gli elmi dell'Ombra: maschere di lacca, lame al posto di una corona
def ombra_elmo(S, T, g):
    u = S.u
    C = f'ombra_ae{g}'
    z_o = T.zf - 0.052 * u
    fe = FERRO_NERO
    AV = Vector((0, -1, 0))

    def falcetta(cen, r, larga, colore, parte, apre=150, n=11):
        """Una mezzaluna coricata, le punte in su."""
        pts, lar = [], []
        for i in range(n):
            t = i / (n - 1)
            a = math.radians(-90 + (t - 0.5) * 2 * apre / 2 * 1.0)
            pts.append(cen + Vector((math.cos(a) * r, 0.006 * u * abs(t - 0.5) * 2, math.sin(a) * r)))
            lar.append(max(0.001, larga * math.sin(math.pi * t) ** 0.8))
        lama_piega(S, C, pts, lar, AV, 0.0045, colore, parte)
    if g == 1:                                                         # la benda, il volto coperto, una falcetta di ferro sulla fronte
        _fascia_testa(S, T, C, 'fascia', (1, 1, 1), T.zf + 0.012 * u, 0.05, cala=0.03, stacco=0.010)
        _maschera(S, C, 'stoffa2')
        falcetta(T.p(0, T.zf + 0.040 * u, 0.017 * u), 0.034 * u, 0.017, ACCIAIO, 'acciaio')
        return
    pelle, _ = cappuccio(S, T, C, stacco=0.020, coda=0.55 + 0.22 * (g - 2), mezzo=50)
    nastri(S, C, 'fascia', [pelle(fa, T.zf - 0.012 * u) + T.n(fa) * 0.004 * u for fa in ((176, 188) if g == 2 else (170, 180, 192))], 0.20 + 0.07 * (g - 2), 0.024)
    if g == 2:                                                         # sul cappuccio un cerchio di ferro con tre lame da lancio
        _maschera(S, C, 'fascia')
        _occhi_accesi(S, T, C, z_o, BRACE_R)
        rag = _raggio_elmo(T, 0.040 * u)
        P = [_punto(T, rag, fa, T.zf + (0.046 - 0.00012 * abs(fa)) * u) for fa in range(-84, 85, 12)]
        S.tubo(C, 'bordo', P, 0.0068 * u, BRONZO_V, lati=6, pesi=PT)
        for fa, l in ((-30, 0.075), (0, 0.105), (30, 0.075)):
            b = _punto(T, rag, fa, T.zf + 0.040 * u, 0.004 * u)
            S.lama(C, 'acciaio', b, b + (SU + T.n(fa) * 0.16) * l * u, 0.030 * u, T.n(fa), spessore=0.005 * u, colore=ACCIAIO, pesi=PT, n=5, forma=lambda t: (1 - t) ** 0.7 * (0.55 + 0.45 * min(1.0, t * 5)))
        return
    # la maschera di lacca nera: liscia, senza bocca; gli occhi due tagli
    rag = _raggio_elmo(T, 0.013 * u, 0.016 * u)
    righe = []
    for k in range(9):
        z = T.zf + (0.018 - 0.0195 * k) * u
        largo = 66 - 1.1 * max(0, k - 4) ** 2
        righe.append([_punto(T, rag, -largo + 2 * largo * i / 12, z, -0.010 * u * max(0, k - 6)) for i in range(13)])
    S.griglia(C, 'piastre', righe, LACCA, spessore=0.005 * u, pesi=PT, fuori=lambda p: Vector(p) - Vector((0, T.cy, p.z)))
    for s in (1, -1):
        q0, q1 = _punto(T, rag, s * 9, z_o - 0.004 * u, 0.0045 * u), _punto(T, rag, s * 36, z_o + 0.014 * u, 0.0045 * u)
        lama_piega(S, C, _curva([q0, q0.lerp(q1, 0.45) - SU * 0.004 * u, q1], 5), [0.004, 0.012, 0.014, 0.010, 0.001], T.n(s * 22), 0.002, BRACE_R, 'gemma')
    if g == 3:                                                         # una crepa scende dall'occhio sinistro: dentro arde
        q = [_punto(T, rag, fa, T.zf + z * u, 0.0040 * u) for fa, z in ((25, -0.058), (21, -0.074), (28, -0.088), (23, -0.106), (29, -0.128))]
        lama_piega(S, C, q, [0.006, 0.005, 0.006, 0.004, 0.001], T.n(25), 0.0016, BRACE_R, 'gemma')
        q = [_punto(T, rag, fa, T.zf + z * u, 0.0040 * u) for fa, z in ((26, -0.082), (38, -0.092), (46, -0.090))]
        lama_piega(S, C, q, [0.004, 0.004, 0.001], T.n(36), 0.0016, BRACE_R, 'gemma')
        falcetta(_punto(T, _raggio_elmo(T, 0.044 * u), 0, T.zf + 0.105 * u), 0.058 * u, 0.026, BRONZO_V, 'bordo', 170)
        for s in (1, -1):                                              # le zanne, di ferro
            b = _punto(T, rag, s * 15, T.zf - 0.120 * u, 0.004 * u)
            spunzone(S, C, b, b + (T.n(s * 15) * 0.25 - SU) * 0.050 * u, 0.0090, ACCIAIO, PT, parte='acciaio')
        return
    # l'eclissi: dietro il cappuccio un cerchio di ferro con undici lame, la luna nera sulla fronte
    falcetta(_punto(T, _raggio_elmo(T, 0.046 * u), 0, T.zf + 0.150 * u), 0.092 * u, 0.040, ACCIAIO, 'acciaio', 190, 13)
    cen = Vector((0, T.cy + 0.145 * u, T.zf + 0.055 * u))
    R = 0.185 * u
    S.tubo(C, 'bordo', [cen + Vector((math.cos(2 * math.pi * k / 28) * R, 0, math.sin(2 * math.pi * k / 28) * R)) for k in range(28)], 0.0085 * u, BRONZO_V, lati=6, pesi=PT, chiuso=True)
    S.tubo(C, 'piastre', [cen + Vector((math.cos(2 * math.pi * k / 28) * R * 0.86, 0.004 * u, math.sin(2 * math.pi * k / 28) * R * 0.86)) for k in range(28)], 0.0045 * u, fe, lati=5, pesi=PT, chiuso=True)
    for k in range(11):
        a = math.radians(90 + (k - 5) * 24)
        d = Vector((math.cos(a), 0.05, math.sin(a))).normalized()
        l = (0.215 - 0.020 * abs(k - 5)) * u
        gira = Vector((-d.z, 0, d.x)) * (0.022 * u * (1 if k > 5 else -1 if k < 5 else 0))
        b = cen + d * R * 0.96
        lama_piega(S, C, _curva([b, b + d * l * 0.55 + gira * 0.3, b + d * l + gira * 1.6], 5), [0.016, 0.030, 0.034, 0.022, 0.001], AV, 0.005, ACCIAIO if k % 2 else fe, 'acciaio' if k % 2 else 'piastre')
    for s in (1, -1):                                                  # due bracci lo tengono al cappuccio
        S.tubo(C, 'piastre', [T.p(s * 128, T.zf + 0.02 * u, 0.026 * u), cen + Vector((s * R * 0.70, -0.004 * u, -R * 0.70))], 0.0062 * u, fe, lati=5, pesi=PT)


# ------------------------------------------------------------------ gli elmi del Mietitore: il boia, il medico della peste, la corona di falci
def mietitore_elmo(S, T, g):
    u = S.u
    C = f'mietitore_ae{g}'
    AV = Vector((0, -1, 0))
    pelle, _ = cappuccio(S, T, C, stacco=0.022, coda=[0, 0.75, 0.45, 0.9, 0.0][g], mezzo=47, orlo='cuoio')
    fe = [0, FERRO, FERRO, (0.070, 0.066, 0.070), FERRO_NERO][g]
    if g == 1:                                                         # il volto coperto, e al collo un cappio
        _maschera(S, C, 'stoffa2')
        z = T.z_collo + 0.004 * u
        rag = _raggio_elmo(T, 0.052 * u)
        giro = [_punto(T, rag, fa, z - 0.030 * u * math.cos(math.radians(fa))) for fa in range(-180, 180, 15)]
        S.tubo(C, 'corda', giro, [0.0112 * u * (1.0 + 0.16 * (i % 2)) for i in range(len(giro))], CORDA, lati=6, pesi=PT, chiuso=True)
        n = _punto(T, rag, 0, z - 0.034 * u, 0.012 * u)
        for k in range(4):                                             # il nodo, a spire
            S.sfera(C, 'corda', n - SU * 0.017 * k * u, 0.021 * u, CORDA, pesi=PT, seg=(8, 5), scala=(1, 0.9, 0.52))
        capo = _curva([n - SU * 0.066 * u, n + Vector((0.010, -0.012, -0.130)) * u, n + Vector((-0.004, 0.004, -0.220)) * u], 7)
        S.tubo(C, 'corda', capo, [0.0105 * u * (1.0 + 0.16 * (i % 2)) for i in range(7)], CORDA, lati=6, pesi=PT)
        return
    rag = _raggio_elmo(T, 0.012 * u)
    z_o = T.zf - 0.052 * u
    if g in (2, 4):                                                    # la maschera del boia: una lastra ribattuta, due buchi tondi
        larga = 60 if g == 2 else 64
        righe = []
        for k in range(8):
            z = T.zf + (0.022 - 0.0235 * k) * u
            righe.append([_punto(T, rag, -larga + 2 * larga * i / 12, z, (0.004 + 0.0012 * k) * u) for i in range(13)])
        S.griglia(C, 'piastre', righe, fe, spessore=0.006 * u, pesi=PT, fuori=lambda p: Vector(p) - Vector((0, T.cy, p.z)))
        S.lama(C, 'bordo', _punto(T, rag, 0, T.zf + 0.024 * u, 0.008 * u), _punto(T, rag, 0, T.zf - 0.142 * u, 0.016 * u), 0.020 * u, AV, spessore=0.007 * u, colore=RUGGINE if g == 2 else BRONZO_V, pesi=PT, n=5, forma=lambda t: 1.0)
        for s in (1, -1):
            c = _punto(T, rag, s * 20, z_o, 0.0085 * u)
            S.gemma(C, 'gemma', c, 0.0125 * u, T.n(s * 20), BRACE_R, pesi=PT, accesa=True)
            v = T.n(s * 20)
            lato = Vector((-v.y, v.x, 0))
            S.tubo(C, 'bordo', [c + (lato * math.cos(2 * math.pi * k / 12) + SU * math.sin(2 * math.pi * k / 12)) * 0.0175 * u for k in range(12)], 0.0036 * u, RUGGINE if g == 2 else BRONZO_V, lati=5, pesi=PT, chiuso=True)
        P = [_punto(T, rag, fa, T.zf + z * u, 0.010 * u) for fa, z in [(f, 0.012) for f in range(-50, 51, 20)] + [(f, -0.130) for f in range(-50, 51, 20)]]
        fila_borchie(S, C, 'bordo', RUGGINE if g == 2 else BRONZO_V, P, 0.0072 * u, pesi=PT, fuori=[(Vector(p) - Vector((0, T.cy, p.z))).normalized() for p in P])
        if g == 2:
            for j in range(3):                                         # i tagli per respirare
                for s in (1, -1):
                    q = _punto(T, rag, s * 14, T.zf - (0.092 + 0.015 * j) * u, 0.0098 * u)
                    S.lama(C, 'cuoio', q, _punto(T, rag, s * 32, T.zf - (0.092 + 0.015 * j) * u, 0.0098 * u), 0.0052 * u, T.n(s * 23), spessore=0.001 * u, colore=(0.003, 0.002, 0.002), pesi=PT, n=3, forma=lambda t: 1.0)
            return
        # il cappello del boia: un cono di ferro sbrecciato, le costole di bronzo, e attorno alla tesa le falci di chi l'ha portato prima
        api = Vector((0, T.cy + 0.012 * u, T.cima.z + 0.112 * u))
        zt = T.zf + 0.052 * u
        R = 0.238 * u
        rotto = lambda fa: 1.0 + 0.022 * math.sin(math.radians(fa) * 7 + 1.0) - 0.20 * math.exp(-(((fa - 128 + 180) % 360 - 180) / 11.0) ** 2) - 0.10 * math.exp(-(((fa + 62 + 180) % 360 - 180) / 8.0) ** 2)

        def tesa(fa, t):
            a = math.radians(fa)
            b = Vector((0, T.cy + 0.004 * u, zt - 0.016 * u * math.cos(a))) + T.n(fa) * R * rotto(fa)
            p = api.lerp(b, t)
            p.z -= 0.016 * u * math.sin(math.pi * t)                   # il cono è scavato
            return p
        nc = 40
        righe = [[tesa(360 * i / nc, t) for i in range(nc)] for t in (1.0, 0.86, 0.70, 0.54, 0.38, 0.22, 0.08, 0.005)]
        S.griglia(C, 'piastre', righe, fe, chiusa=True, spessore=0.005 * u, pesi=PT, fuori=lambda p: Vector(p) - Vector((0, T.cy, p.z - 0.10 * u)))
        S.tubo(C, 'bordo', [p + SU * 0.001 * u for p in righe[0]], 0.0066 * u, BRONZO_V, lati=6, pesi=PT, chiuso=True)
        for k in range(10):
            fa = 18 + 36 * k
            S.tubo(C, 'bordo', [tesa(fa, t) + SU * 0.004 * u for t in (1.0, 0.75, 0.5, 0.25, 0.06)], [0.0052 * u, 0.0048 * u, 0.0044 * u, 0.0040 * u, 0.0036 * u], BRONZO_V, lati=5, pesi=PT)
        S.sfera(C, 'bordo', api - SU * 0.010 * u, 0.030 * u, BRONZO_V, pesi=PT, seg=(12, 6), scala=(1, 1, 0.42))
        spunzone(S, C, api, api + Vector((0, 0.012, 0.085)) * u, 0.0135, ACCIAIO, PT, parte='acciaio')
        for i in range(11):                                            # le falci appese (non davanti agli occhi)
            fa = 45 + 27 * i
            o = T.n(fa)
            lato = Vector((-o.y, o.x, 0)) * (1 if i % 2 else -1)
            q = tesa(fa, 0.985)
            l = (0.108 + 0.020 * (i % 3)) * u
            S.tubo(C, 'acciaio', [q, q - SU * 0.014 * u, q - SU * 0.028 * u], [0.0050 * u, 0.0028 * u, 0.0052 * u], ACCIAIO, lati=5, pesi=PT)
            q = q - SU * 0.026 * u
            pts = _curva([q, q - SU * l * 0.36 + lato * l * 0.34, q - SU * l * 0.78 + lato * l * 0.30, q - SU * l - lato * l * 0.10], 8)
            lama_piega(S, C, pts, [0.010, 0.020, 0.027, 0.030, 0.028, 0.022, 0.012, 0.001], o, 0.0036, ACCIAIO, 'acciaio')
        nastri(S, C, 'regno', [tesa(fa, 0.99) for fa in (162, 176, 192)], 0.34, 0.030)
        return
    # il medico della peste: cuoio nero, cerchi di ferro, le lenti accese
    righe = []
    for k in range(7):
        z = T.zf + (0.020 - 0.0250 * k) * u
        righe.append([_punto(T, rag, -58 + 116 * i / 12, z, 0.003 * u) for i in range(13)])
    S.griglia(C, 'cuoio', righe, (0.022, 0.016, 0.015), spessore=0.005 * u, pesi=PT, fuori=lambda p: Vector(p) - Vector((0, T.cy, p.z)))
    b = _punto(T, rag, 0, T.zf - 0.080 * u, -0.012 * u)
    asse = _curva([b, b + Vector((0, -0.070, -0.004)) * u, b + Vector((0, -0.150, -0.030)) * u, b + Vector((0, -0.220, -0.086)) * u, b + Vector((0, -0.252, -0.150)) * u], 11)
    S.tubo(C, 'cuoio', asse, [r * u for r in (0.052, 0.050, 0.046, 0.041, 0.036, 0.031, 0.026, 0.020, 0.014, 0.008, 0.001)], (0.022, 0.016, 0.015), lati=9, pesi=PT)
    for i, r in ((1, 0.0525), (4, 0.0385), (7, 0.0225)):               # i cerchi di ferro
        t = (asse[i + 1] - asse[i - 1]).normalized()
        x = Vector((1, 0, 0))
        y = t.cross(x)
        S.tubo(C, 'bordo', [asse[i] + (x * math.cos(2 * math.pi * k / 14) + y * math.sin(2 * math.pi * k / 14)) * r * u for k in range(14)], 0.0048 * u, ACCIAIO, lati=5, pesi=PT, chiuso=True)
    S.lama(C, 'bordo', asse[1] + SU * 0.050 * u, asse[8] + SU * 0.016 * u, 0.010 * u, SU, spessore=0.004 * u, colore=ACCIAIO, pesi=PT, n=6, forma=lambda t: 1.0 - 0.6 * t)
    for s in (1, -1):
        c = _punto(T, rag, s * 25, z_o + 0.004 * u, 0.0080 * u)
        v = (T.n(s * 25) + SU * 0.05).normalized()
        lato = Vector((-v.y, v.x, 0)).normalized()
        S.gemma(C, 'gemma', c, 0.0195 * u, v, BRACE_R, pesi=PT, accesa=True, alto=0.35)
        S.tubo(C, 'bordo', [c + (lato * math.cos(2 * math.pi * k / 14) + SU * math.sin(2 * math.pi * k / 14)) * 0.0250 * u for k in range(14)], 0.0058 * u, BRONZO_V, lati=6, pesi=PT, chiuso=True)
    fila_borchie(S, C, 'bordo', ACCIAIO, [_punto(T, rag, fa, T.zf + 0.012 * u, 0.007 * u) for fa in range(-50, 51, 20)], 0.0066 * u, pesi=PT, fuori=[T.n(fa) for fa in range(-50, 51, 20)])
    for s in (1, -1):                                                  # ai lati del cappuccio due ali chiuse
        for k in range(5):
            b = pelle(s * (84 + 3 * k), T.zf + (0.022 - 0.017 * k) * u) + T.n(s * 84) * 0.006 * u
            d = Vector((s * (0.34 - 0.03 * k), 0.90, 0.62 - 0.27 * k)).normalized()
            S.lama(C, 'piume', b, b + d * (0.235 - 0.022 * k) * u, 0.050 * u, Vector((s, 0.25, 0.12)), spessore=0.003 * u, colore=(0.03, 0.03, 0.035), pesi=PT, n=7, forma=lambda t: math.sin(math.pi * min(1.0, 0.18 + t * 0.90)) ** 0.7)


VESTI = {'lama': (lama, lama_elmo), 'ombra': (ombra, ombra_elmo), 'mietitore': (mietitore, mietitore_elmo), 'negromante': (negromante, negromante_elmo)}


def fai(chi):
    t0 = time.time()
    nome = 'base_' + chi
    donna = chi == 'donna'
    ob, arm, extra = E.prepara(*E.CORPI[nome])
    if donna:
        E.gonfia_seno(ob, arm)
    E.rilassa(ob, E._del_viso(), *((1.3, 1.2) if donna else (0.8, 0.5)))
    S = K.Sarto(ob, arm, E.M.H, donna)
    T = K.Testa(S)
    S.zcollo, S.ycollo = T.z_collo, T.cy
    for cl in SOLO:
        veste, elmo = VESTI[cl]
        if cl in ('mietitore', 'negromante'):
            veste(S, T, 'base')
        if cl == 'lama':
            K.lama(S, 'base')                                          # la gorgiera ci si posa sopra: la si costruisce e poi la si butta
        for g in GRADI:
            veste(S, T, g)
            if g:
                elmo(S, T, g)
        S.parti = {k: v for k, v in S.parti.items() if k[0] != 'lama_base'}
    capi = S.oggetti()
    miei = {f'capo_{k[0]}__{k[1]}' for k in S.parti}
    for o in list(bpy.data.objects):
        if o is not arm and o.name not in miei:
            bpy.data.objects.remove(o, do_unlink=True)
    if len(GRADI) == 5 and len(SOLO) == 4:                             # quanto sporgono dietro: ci passano sopra i capelli lunghi (completi.py, misura_schiene)
        import json
        fs = os.path.join(RADICE, 'client', 'assets', 'modelli', 'schiena.json')
        with open(fs, encoding='utf-8') as fh:
            tutte = json.load(fh)
        for capo, v in K.SCHIENE.get('capi', {}).items():
            tutte[nome]['capi'][capo] = v
        with open(fs, 'w', encoding='utf-8') as fh:
            json.dump(tutte, fh, separators=(',', ':'))
    arm.data.pose_position = 'POSE'
    dove = os.path.join(USCITA, f'antiche_{chi}.glb')
    E.M.esporta(dove, export_animations=False, export_materials='EXPORT', export_morph=False)
    tri = {}
    for o in bpy.data.objects:
        if o.type == 'MESH':
            c = o.name[5:].split('__')[0]
            tri[c] = tri.get(c, 0) + sum(len(f.vertices) - 2 for f in o.data.polygons)
    print(f'ANTICHE {chi}: {len(capi)} capi, {os.path.getsize(dove) / 1e6:.1f} MB, {time.time() - t0:.0f} s — ' + ', '.join(f'{c} {n / 1000:.1f}k' for c, n in sorted(tri.items())))


if __name__ == '__main__':
    for chi in CHI:
        fai(chi)
