# Porta nel gioco i personaggi base «da eroe» di modelli/eroi/ (Quaternius, CC0: vedi modelli/eroi/LEGGIMI.md).
#
#   blender -b --factory-startup --python tools/blender/importa_eroi.py -- modelli/eroi client/assets/modelli
#   (oppure: python3 tools/blender/importa_eroi.py -- modelli/eroi client/assets/modelli   con il modulo bpy)
#
# Cosa fa:
#   - rinomina le ossa (scheletro in stile Unreal: pelvis, spine_01, upperarm_l...) con i nomi del gioco (hips, spine,
#     upper_arm_L...), così armi, capi, capelli e parte alta/bassa del corpo funzionano come con gli altri modelli;
#   - sceglie dalla Universal Animation Library le animazioni che servono (tabella ANIMAZIONI) → eroe_anim.glb;
#   - per ogni corpo: altezza del gioco, capigliature legate alla testa (capo_capelli_*), vesti/armature/elmi/calzari
#     ricostruiti attorno al corpo (le stesse funzioni di importa_mixamo.py) → base_uomo.glb, base_donna.glb;
#   - aggiorna indice.json (anim, capi, "dipinto": il corpo tiene le sue texture invece della pelle da shader).
import bpy, sys, os, re, json, math, tempfile
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if len(argv) < 2:
    raise SystemExit('uso: importa_eroi.py -- modelli/eroi client/assets/modelli')
SRC, OUT = os.path.abspath(argv[0]), os.path.abspath(argv[1])
# le funzioni comuni stanno in importa_mixamo.py, che è uno script: lo si carica su una cartella vuota
sys.argv = sys.argv[:sys.argv.index('--') + 1] + [tempfile.mkdtemp(), OUT] + argv[2:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importa_mixamo as M
from completi import SCHIENE, crea_completi
from volti import crea_volti, rilassa

ANIM_FILE = 'eroe_anim.glb'
# nome nel gioco → azione della libreria (la prima che esiste)
ANIMAZIONI = {
    'fermo': ['Idle_Loop'], 'guardia': ['Sword_Idle'], 'camminata': ['Walk_Loop'], 'corsa': ['Jog_Fwd_Loop', 'Sprint_Loop'],
    'spada_1': ['Sword_Regular_A', 'Sword_Attack'], 'spada_2': ['Sword_Regular_B'], 'spada_3': ['Sword_Regular_C'],
    'pugnali': ['Sword_Regular_B'], 'pugni': ['Punch_Jab'], 'pugni_2': ['Punch_Cross'], 'calcio': ['Melee_Hook'],
    'arco': ['Pistol_Shoot', 'OverhandThrow'], 'magia': ['Spell_Simple_Shoot'], 'bastone': ['Sword_Attack'],
    'colpito': ['Hit_Chest'], 'morte': ['Death01'], 'sella': ['Sitting_Idle_Loop', 'Driving_Loop'],
}
CENTRO = {'pelvis': 'hips', 'spine_01': 'spine', 'spine_02': 'spine_1', 'spine_03': 'chest', 'neck_01': 'neck', 'Head': 'head'}
LATO = {'clavicle': 'shoulder', 'upperarm': 'upper_arm', 'lowerarm': 'forearm', 'hand': 'hand', 'thigh': 'thigh',
        'calf': 'shin', 'foot': 'foot', 'ball': 'toe', 'ball_leaf': 'toe_end'}
CORPI = {'base_uomo': ('Superhero_Male_FullBody.gltf', ['Hair_SimpleParted', 'Hair_Buns', 'Hair_Long', 'Hair_Buzzed', 'Hair_Beard']),
         'base_donna': ('Superhero_Female_FullBody.gltf', ['Hair_SimpleParted', 'Hair_Buns', 'Hair_Long', 'Hair_BuzzedFemale'])}
CAPELLI = {'Hair_SimpleParted': 'capelli_corti', 'Hair_Buns': 'capelli_crocchia', 'Hair_Long': 'capelli_lunghi',
           'Hair_Buzzed': 'capelli_rasati', 'Hair_BuzzedFemale': 'capelli_rasati', 'Hair_Beard': 'barba'}
# Ogni capigliatura del pacchetto è modellata su UNA delle due teste: ciuffo corto, rasati e barba su quella dell'uomo,
# crocchie e lunghi su quella della donna. Sull'altra finivano 5 cm troppo in basso (la «calvizie» dell'uomo coi capelli
# lunghi) o troppo in alto (la fronte altissima della donna col ciuffo). Per asse (x, y, z): scala e spostamento che
# portano la capigliatura sul cranio giusto, nello spazio del corpo alto 2,35 m (crani sovrapposti ai minimi quadrati).
ALLINEA = {('Male', 'capelli_crocchia'): ((1.00326, 0.0), (0.95907, -0.0038), (0.96061, 0.14683)),
           ('Male', 'capelli_lunghi'): ((1.00326, 0.0), (0.95907, -0.0038), (0.96061, 0.14683)),
           ('Female', 'capelli_corti'): ((0.99675, 0.0), (1.04267, 0.00406), (1.04101, -0.15663))}


def nome_gioco(n):
    if n in CENTRO:
        return CENTRO[n]
    m = re.match(r'^(.+)_([lr])$', n)
    if not m:
        return n
    base, s = m.group(1), m.group(2).upper()
    if base in LATO:
        return f'{LATO[base]}_{s}'
    d = re.match(r'^(thumb|index|middle|ring|pinky)_0(\d)(_leaf)?$', base)
    if d:
        return f'hand_{s}_{d.group(1)}{d.group(2)}'
    return n


def rinomina(arm):
    for b in arm.data.bones:
        b.name = nome_gioco(b.name)


def importa(path):
    prima = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    nuovi = [o for o in bpy.data.objects if o not in prima]
    return next((o for o in nuovi if o.type == 'ARMATURE'), None), [o for o in nuovi if o.type == 'MESH'], nuovi


# ------------------------------------------------------------------ animazioni
def animazioni():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 30
    princ = None
    for f in sorted(os.listdir(os.path.join(SRC, 'animazioni'))):
        if not f.lower().endswith('.glb'):
            continue
        arm, meshes, nuovi = importa(os.path.join(SRC, 'animazioni', f))
        for o in nuovi:
            if o is not arm and (princ is not None or o.type != 'ARMATURE'):
                bpy.data.objects.remove(o, do_unlink=True)
        if princ is None:
            princ = arm
        else:
            bpy.data.objects.remove(arm, do_unlink=True)
    presenti = {a.name: a for a in bpy.data.actions}
    scelte = []
    for nome, candidati in ANIMAZIONI.items():
        az = next((presenti[c] for c in candidati if c in presenti), None)
        if az is None:
            print('MANCA', nome, candidati)
            continue
        scelte.append((nome, az))
    # con l'azione assegnata Blender aggiorna i percorsi delle curve quando si rinominano le ossa: le si passa tutte
    ad = princ.animation_data or princ.animation_data_create()
    usate = {az for _, az in scelte}
    for az in usate:
        ad.action = az
        if hasattr(ad, 'action_slot') and len(az.slots):
            ad.action_slot = az.slots[0]
    vecchi = {b.name: nome_gioco(b.name) for b in princ.data.bones}
    rinomina(princ)
    for az in usate:           # sicurezza: i percorsi rimasti con i nomi vecchi
        curve = []
        if hasattr(az, 'layers'):
            for ly in az.layers:
                for st in ly.strips:
                    for cb in getattr(st, 'channelbags', []):
                        curve += list(cb.fcurves)
        else:
            curve = list(az.fcurves)
        for fc in curve:
            m = re.match(r'pose\.bones\["([^"]+)"\](.*)', fc.data_path)
            if m and m.group(1) in vecchi and vecchi[m.group(1)] != m.group(1):
                fc.data_path = f'pose.bones["{vecchi[m.group(1)]}"]{m.group(2)}'
    princ.name = 'scheletro'
    ad.action = None
    for tr in list(ad.nla_tracks):
        ad.nla_tracks.remove(tr)
    fine = 1
    fatte = []
    for nome, az in scelte:
        if az.name != nome and az in [a for n, a in scelte if n != nome and scelte.index((n, a)) < scelte.index((nome, az))]:
            az = az.copy()          # la stessa azione usata per due nomi
        tr = ad.nla_tracks.new()
        tr.name = nome
        st = tr.strips.new(nome, int(az.frame_range[0]), az)
        if hasattr(st, 'action_slot') and st.action_slot is None and len(az.slots):
            st.action_slot = az.slots[0]
        fine = max(fine, int(az.frame_range[1]))
        fatte.append(nome)
        print(f'animazione {nome:10s} ← {az.name:22s} fotogrammi {az.frame_range[0]:.0f}-{az.frame_range[1]:.0f}')
    scene.frame_end = fine
    M.esporta(os.path.join(OUT, ANIM_FILE), export_animations=True, export_animation_mode='NLA_TRACKS', export_force_sampling=True,
              export_optimize_animation_size=True, export_anim_slide_to_zero=True, export_materials='NONE')
    return fatte


# ------------------------------------------------------------------ corpi
def _alto(o):
    """Ingombro massimo dell'oggetto nel mondo."""
    bb = [o.matrix_world @ Vector(c) for c in o.bound_box]
    return max(max(p[i] for p in bb) - min(p[i] for p in bb) for i in range(3))


def prepara(file, capigliature):
    """Corpo importato, ossa rinominate, alto H con i piedi a terra; capigliature legate alla testa."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arm, meshes, nuovi = importa(os.path.join(SRC, 'corpi', file))
    if arm.animation_data:
        arm.animation_data_clear()
    pelle = max(meshes, key=lambda o: len(o.data.vertices))
    extra = []
    for o in meshes:
        if o is pelle:
            continue
        n = o.name.lower()
        if n.startswith('eye') and 'brow' not in n:
            o.name = o.data.name = 'occhi'
        elif 'brow' in n:
            o.name = o.data.name = 'sopracciglia'
        else:
            bpy.data.objects.remove(o, do_unlink=True)      # sfere d'aiuto e simili
    # capigliature: stesso spazio del corpo appena importato; si legano allo scheletro del corpo (osso della testa)
    for cap in capigliature:
        a2, m2, n2 = importa(os.path.join(SRC, 'capelli', cap + '.gltf'))
        for o in list(m2):
            # Hair_SimpleParted contiene anche una sfera d'aiuto grande 2 m: si scarta tutto ciò che non sta su una testa
            if _alto(o) > 0.4 * _alto(pelle):
                m2.remove(o)                # lo toglie il giro più sotto, con gli altri oggetti del file
        for parte, o in enumerate(sorted(m2, key=lambda o: -len(o.data.vertices)), 1):
            mw = o.matrix_world.copy()
            for mod in list(o.modifiers):
                o.modifiers.remove(mod)
            o.parent = None
            o.matrix_world = mw
            o.vertex_groups.clear()
            g = o.vertex_groups.new(name='Head')
            g.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
            o.parent = arm
            o.matrix_parent_inverse = arm.matrix_world.inverted()
            mod = o.modifiers.new('scheletro', 'ARMATURE')
            mod.object = arm
            o.name = o.data.name = f'capo_{CAPELLI[cap]}__{parte}'
            extra.append(o)
        for o in n2:
            if o not in m2:
                bpy.data.objects.remove(o, do_unlink=True)
    rinomina(arm)
    arm.name = 'scheletro'
    arm.data.pose_position = 'REST'
    tutti = [o for o in bpy.data.objects if o.type == 'MESH']
    M.seleziona([arm] + tutti, arm)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    ob = pelle
    ob.name = 'personaggio'
    bpy.context.view_layer.update()
    zs = [(ob.matrix_world @ v.co).z for v in ob.data.vertices]
    lo, hi = min(zs), max(zs)
    k = M.H / (hi - lo)
    arm.matrix_world = Matrix.Translation((0, 0, -lo * k)) @ Matrix.Scale(k, 4) @ arm.matrix_world
    bpy.context.view_layer.update()
    M.seleziona([arm] + tutti, arm)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for img in bpy.data.images:
        if img.size[0] > M.TEX or img.size[1] > M.TEX:
            img.scale(min(M.TEX, img.size[0]), min(M.TEX, img.size[1]))
    allinea_capelli(ob, extra, 'Female' if 'Female' in file else 'Male')
    stacca_ciglia(ob)
    from capigliature import barbe
    barbe(ob)
    return ob, arm, extra


def allinea_capelli(ob, extra, corpo):
    """Porta le capigliature fatte per l'altra testa sul cranio di questo corpo (tabella ALLINEA); chi finisce sotto la
    pelle viene riportato a due millimetri sopra."""
    from mathutils.bvhtree import BVHTree
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bvh = BVHTree.FromBMesh(bm)
    for o in extra:
        t = ALLINEA.get((corpo, o.name[5:].split('__')[0]))
        if t is None:
            continue
        for v in o.data.vertices:
            v.co = Vector([v.co[i] * t[i][0] + t[i][1] for i in range(3)])
            loc, nor, _, _ = bvh.find_nearest(v.co)
            if loc is not None and (v.co - loc).dot(nor) < 0.002:
                v.co = loc + nor * 0.002
        o.data.update()
    bm.free()


def stacca_ciglia(ob):
    """Nel pacchetto le ciglia stanno nella stessa mesh delle sopracciglia: si dividono, così restano scure anche quando le
    sopracciglia prendono il colore dei capelli (coi capelli bianchi le ciglia chiare facevano lo sguardo spento)."""
    import bmesh
    sop = bpy.data.objects.get('sopracciglia')
    occhi = bpy.data.objects.get('occhi')
    if sop is None or occhi is None:
        return
    zo = [v.co.z for v in occhi.data.vertices]
    ze = (min(zo) + max(zo)) / 2 + 0.0115 * M.H / 2.35
    cig = sop.copy()
    cig.data = sop.data.copy()
    cig.name = cig.data.name = 'ciglia'
    bpy.context.scene.collection.objects.link(cig)
    for o, tieni_ciglia in ((sop, False), (cig, True)):
        bm = bmesh.new()
        bm.from_mesh(o.data)
        visti, via = set(), []
        for v in bm.verts:
            if v in visti:
                continue
            isola, coda = [], [v]
            visti.add(v)
            while coda:
                w = coda.pop()
                isola.append(w)
                for e in w.link_edges:
                    q = e.other_vert(w)
                    if q not in visti:
                        visti.add(q)
                        coda.append(q)
            e_ciglia = sum(w.co.z for w in isola) / len(isola) < ze
            if e_ciglia != tieni_ciglia:
                via += isola
        bmesh.ops.delete(bm, geom=via, context='VERTS')
        bm.to_mesh(o.data)
        bm.free()


def gonfia_seno(ob, arm, quanto=0.034, raggio=0.115):
    """Seno più pronunciato sul corpo femminile (richiesta dell'autore): attorno all'apice di ciascun seno la pelle
    viene spinta in fuori con una campana liscia. quanto e raggio in metri per un corpo alto 1,8 m. Va chiamata prima
    di costruire vesti e armature, che così seguono la forma nuova."""
    u = M.H / 1.8
    B = arm.data.bones
    xs = B['upper_arm_L'].head_local.x
    za = B['upper_arm_L'].head_local.z - 0.10 * u
    me = ob.data
    apici = []
    for s in (1, -1):
        cand = [v for v in me.vertices if 0.03 * u < s * v.co.x < 0.8 * xs and za - 0.15 * u < v.co.z < za + 0.02 * u]
        apici.append(min(cand, key=lambda v: v.co.y).co.copy())
    k, R = quanto * u, raggio * u
    for v in me.vertices:
        for c in apici:
            d = (v.co - c).length
            if d >= R:
                continue
            w = (1 - (d / R) ** 2) ** 2
            dentro = c + Vector((0, 0.10 * u, 0.03 * u))
            fuori = ((v.co - dentro).normalized() * 0.55 + Vector((0, -1, -0.12)).normalized() * 0.45).normalized()
            v.co += fuori * k * w
    # le normali importate valgono per la forma di prima: si ricalcolano
    if 'custom_normal' in me.attributes:
        me.attributes.remove(me.attributes['custom_normal'])
    me.update()


def cuoio_capelluto(ob, capelli, stacco=0.005):
    """Una calotta nel colore dei capelli sotto le ciocche: le capigliature del pacchetto sulla nuca lasciavano vedere
    chiazze di pelle (e si gioca guardando il personaggio da dietro). Si prende la pelle della testa coperta dalle
    ciocche (due terzi dei raggi a ventaglio le incontrano: così non sconfina sulla fronte), la si alza di mezzo
    centimetro e la si aggiunge ai capelli, con le UV della ciocca più vicina."""
    import bmesh
    from mathutils.bvhtree import BVHTree
    from mathutils.interpolate import poly_3d_calc
    u = M.H / 1.8
    me = ob.data
    testa = ob.vertex_groups['head'].index
    bm = bmesh.new()
    bm.from_mesh(capelli.data)
    bm.faces.ensure_lookup_table()
    bvh = BVHTree.FromBMesh(bm)
    uvl = bm.loops.layers.uv.active
    dl = bm.verts.layers.deform.verify()
    bm.faces.ensure_lookup_table()
    ciocche = list(bm.faces)             # le facce di partenza: l'albero dei raggi conta con questi numeri
    gh = capelli.vertex_groups['head'].index
    coperti = set()
    for v in me.vertices:
        if not any(g.group == testa and g.weight > 0.5 for g in v.groups):
            continue
        n = v.normal
        x = n.orthogonal().normalized()
        y = n.cross(x)
        colpi = 0
        for k in range(12):
            a = 2 * math.pi * k / 12
            d = (n + (x * math.cos(a) + y * math.sin(a)) * 1.1).normalized()
            colpi += bvh.ray_cast(v.co - n * 0.006 * u, d, 0.07 * u)[0] is not None
        if colpi >= 8:
            coperti.add(v.index)
    nuovi, fatte = {}, 0
    for p in me.polygons:
        if not all(i in coperti for i in p.vertices):
            continue
        for i in p.vertices:
            if i not in nuovi:
                w = bm.verts.new(me.vertices[i].co + me.vertices[i].normal * stacco * u)
                w[dl][gh] = 1.0
                nuovi[i] = w
        f = bm.faces.new([nuovi[i] for i in p.vertices])
        f.smooth = True
        f.material_index = 0
        fatte += 1
        if uvl is not None:
            for l in f.loops:
                loc, _, idx, _ = bvh.find_nearest(l.vert.co)
                src = ciocche[idx]
                pesi = poly_3d_calc([q.co for q in src.verts], loc)
                l[uvl].uv = sum((q[uvl].uv * t for q, t in zip(src.loops, pesi)), Vector((0, 0)))
    bm.to_mesh(capelli.data)
    bm.free()
    capelli.data.update()
    return fatte


def sotto_i_panni(ob, arm, quanto=0.012):
    """Chiavi di forma del corpo sotto i vestiti. «sotto_gambe»: dalla vita a sotto il ginocchio la pelle rientra di un centimetro. Il client la
    porta a 1 quando il personaggio indossa i pantaloni di un completo (`<classe>_base`): piegando la gamba la pelle non
    buca più la stoffa. Va chiamata DOPO aver costruito i capi (che si misurano sulla forma di base)."""
    u = M.H / 1.8
    B = arm.data.bones
    z_su, z_giu = B['spine'].head_local.z - 0.02 * u, B['shin_L'].head_local.z - 0.16 * u
    sfuma = 0.05 * u
    gambe = {ob.vertex_groups[n].index for n in ('hips', 'spine', 'thigh_L', 'thigh_R', 'shin_L', 'shin_R') if n in ob.vertex_groups}
    if not ob.data.shape_keys:
        ob.shape_key_add(name='Basis')
    chiave = ob.shape_key_add(name='sotto_gambe')
    mossi = 0
    for v in ob.data.vertices:
        if not z_giu < v.co.z < z_su:
            continue
        peso = sum(g.weight for g in v.groups if g.group in gambe)          # le mani pendono a quell'altezza: fuori
        w = min(1.0, (v.co.z - z_giu) / sfuma, (z_su - v.co.z) / sfuma) * min(1.0, peso * 2 - 1.0 if peso > 0.5 else 0.0)
        if w > 0:
            chiave.data[v.index].co = v.co - v.normal * quanto * u * w
            mossi += 1
    chiave.value = 0.0
    # «sotto_braccia»: la stessa cosa attorno al gomito, per chi indossa le maniche lunghe (piegandolo la pelle le bucava)
    chiave = ob.shape_key_add(name='sotto_braccia')
    for lato in 'LR':
        ga = {ob.vertex_groups[n + lato].index for n in ('upper_arm_', 'forearm_')}
        gomito = B['forearm_' + lato].head_local
        for v in ob.data.vertices:
            if sum(g.weight for g in v.groups if g.group in ga) < 0.6:
                continue
            d = (v.co - gomito).length          # piena entro 9 cm dal gomito, sfuma a 17
            w = max(0.0, min(1.0, (0.17 * u - d) / (0.08 * u)))
            if w > 0:
                chiave.data[v.index].co = v.co - v.normal * 0.021 * u * w
                mossi += 1
    chiave.value = 0.0
    # «sotto_piedi»: per chi porta gli stivali veri (completi `_n<g>` e `_x<g>`): la pianta del piede bucava la suola
    chiave = ob.shape_key_add(name='sotto_piedi')
    pi = {g.index for g in ob.vertex_groups if g.name.startswith(('foot_', 'toe_'))}
    for v in ob.data.vertices:
        w = sum(g.weight for g in v.groups if g.group in pi)
        if w > 0.3:
            chiave.data[v.index].co = v.co - v.normal * 0.012 * u * min(1.0, w * 1.4)
            mossi += 1
    chiave.value = 0.0
    return mossi


def _del_viso():
    """Ciò che si muove col viso: occhi, sopracciglia, ciglia, barbe e capigliature."""
    return [o for o in bpy.data.objects if o.type == 'MESH' and (o.name in ('occhi', 'sopracciglia', 'ciglia')
            or o.name.startswith(('capo_barba', 'capo_baffi', 'capo_pizzetto', 'capo_eremita', 'capo_capelli_')))]


def corpo(nome, file, capigliature):
    ob, arm, extra = prepara(file, capigliature)
    if nome.endswith('donna'):
        gonfia_seno(ob, arm)
    rilassa(ob, _del_viso(), *((1.3, 1.2) if nome.endswith('donna') else (0.8, 0.5)))
    for o in extra:
        if any(k in o.name for k in ('capelli_corti__1', 'capelli_crocchia__1', 'capelli_lunghi__1', 'capelli_rasati__1')):
            print(f'cuoio capelluto {o.name}: {cuoio_capelluto(ob, o, 0.0035 if "rasati" in o.name else 0.005)} facce')
    # capi e armature di prima (li usa ancora il client nel browser) + completi per classe e grado (client Godot)
    capi = (M.crea_capi(ob, arm) + M.crea_armature(ob, arm, M.H) + crea_completi(ob, arm, M.H, donna=nome.endswith('donna'))
            + sorted({o.name[5:].split('__')[0] for o in extra}))
    sotto_i_panni(ob, arm)
    # lineamenti regolabili (volti.py): stesse chiavi di forma su pelle, sopracciglia, ciglia, barba e capelli
    print(f'lineamenti: {crea_volti(ob, _del_viso())} chiavi di forma')
    arm.data.pose_position = 'POSE'
    out = os.path.join(OUT, nome + '.glb')
    kw = dict(export_animations=False, export_materials='EXPORT', export_morph=True, export_morph_normal=True)
    try:
        M.esporta(out, export_image_format='WEBP', **kw)
    except TypeError:
        M.esporta(out, **kw)
    if SCHIENE:
        # per i capelli lunghi sopra i mantelli (completi.py, `misura_schiene`)
        fs = os.path.join(OUT, 'schiena.json')
        tutte = {}
        if os.path.exists(fs):
            with open(fs, encoding='utf-8') as fh:
                tutte = json.load(fh)
        tutte[nome] = SCHIENE
        with open(fs, 'w', encoding='utf-8') as fh:
            json.dump(tutte, fh, separators=(',', ':'))
    print(f'corpo {nome}: {len(ob.data.vertices)} vertici, ossa {len(arm.data.bones)}, capi {capi}, {os.path.getsize(out) / 1e6:.1f} MB')
    return capi


if __name__ == '__main__':
    if os.environ.get('SOLO_CORPO'):
        # prova rapida: un corpo solo, senza animazioni e senza toccare indice.json (vedi SOLO_NUOVO in completi.py)
        nome = os.environ['SOLO_CORPO']
        print('capi:', corpo(nome, *CORPI[nome]))
        raise SystemExit(0)
    fatte = animazioni()
    idx_path = os.path.join(OUT, 'indice.json')
    with open(idx_path, encoding='utf-8') as fh:
        idx = json.load(fh)
    for nome, (file, capigliature) in CORPI.items():
        capi = corpo(nome, file, capigliature)
        d = idx['modelli'].setdefault(nome, {})
        d.update({'file': nome + '.glb', 'anim': ANIM_FILE, 'capi': capi, 'dipinto': True})
        d.pop('testa', None)
        d.pop('spalle', None)
    with open(idx_path, 'w', encoding='utf-8') as fh:
        json.dump(idx, fh, indent=2, ensure_ascii=False)
        fh.write('\n')
    print('FATTO — animazioni:', fatte, 'corpi:', list(CORPI))
