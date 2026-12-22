# Importa le creature di terzi (pubblico dominio, vedi modelli/creature/LEGGIMI.md) e le prepara per il gioco:
#   · alleggerisce la mesh (da ~300 mila triangoli a `triangoli`) e rimpicciolisce le texture (`texture` px, JPEG);
#   · tiene le animazioni che il modello ha già (camminata e corsa) col nome del gioco: `passo`, `corsa`;
#   · costruisce da codice quelle che mancano — `fermo`, `attacco`, `lancio` (ruggito), `colpito`, `morte` — con pose date nello spazio
#     dell'armatura: le braccia come direzioni d'arrivo (`'verso'`: non dipendono dalla posa a riposo, che in questi
#     modelli è con le braccia già abbassate), schiena e gambe come rotazioni attorno agli assi dell'armatura;
#   · scrive un `.glb` per creatura (scheletro, pelle, materiali con le texture, una traccia NLA per azione).
#
#   python3 tools/blender/importa_creature.py -- <cartella dei sorgenti> client/assets/modelli [--solo golem,mannaro]
#   (poi `npm run godot:dati` e `godot --headless --path godot --import`)
#
# Scheletro atteso (quello dei modelli riggati di Grab3D, 24 ossa): Hips, Spine02 → Spine01 → Spine, neck, Head,
# Left/RightShoulder → Arm → ForeArm → Hand, Left/RightUpLeg → Leg → Foot → ToeBase. Dopo l'importazione il
# personaggio guarda verso −Y, Z in alto, la sua sinistra è +X.
import bpy, sys, os, math
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
SORG, OUT = argv[0], argv[1]
SOLO = argv[argv.index('--solo') + 1].split(',') if '--solo' in argv else None

# file = percorso sotto la cartella dei sorgenti; `forza` = quanto è pesante la creatura nei gesti (1 = normale)
CREATURE = {
    'golem': {'file': 'files/grab3d/stone-golem/rigged/stone-golem-rigged.glb', 'triangoli': 16000, 'texture': 1024, 'attacco': 'due_mani', 'forza': 1.0},
    'mannaro': {'file': 'files/grab3d/werewolf/rigged/werewolf-rigged.glb', 'triangoli': 15000, 'texture': 1024, 'attacco': 'artiglio', 'forza': 0.8},
    'yeti': {'file': 'files/grab3d/yeti/rigged/yeti-rigged.glb', 'triangoli': 14000, 'texture': 1024, 'attacco': 'due_mani', 'forza': 0.9},
    # il morto che cammina: va in branchi di cinque o sei, quindi più leggero degli altri
    'servo': {'file': 'files/grab3d/stylized-zombie/rigged/stylized-zombie-rigged.glb', 'triangoli': 6500, 'texture': 512, 'attacco': 'artiglio', 'forza': 0.7},
}
NOMI_AZIONI = {'walk': 'passo', 'run': 'corsa'}
FPS = 30


def azione_di(arm):
    return arm.animation_data.action if arm.animation_data else None


def assegna(arm, az):
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = az
    if az is not None and hasattr(ad, 'action_slot') and len(getattr(az, 'slots', [])):
        ad.action_slot = az.slots[0]


def alleggerisci(mesh, quanti):
    bpy.context.view_layer.objects.active = mesh
    n = sum(len(p.vertices) - 2 for p in mesh.data.polygons)
    if n <= quanti:
        return n
    mod = mesh.modifiers.new('riduci', 'DECIMATE')
    mod.ratio = quanti / n
    mod.use_collapse_triangulate = True
    # il Decimate deve stare prima dell'Armature: lo si porta in cima e lo si applica
    while mesh.modifiers[0] != mod:
        bpy.ops.object.modifier_move_up(modifier=mod.name)
    bpy.ops.object.modifier_apply(modifier=mod.name)
    for p in mesh.data.polygons:
        p.use_smooth = True
    return sum(len(p.vertices) - 2 for p in mesh.data.polygons)


def rimpicciolisci_texture(lato):
    for im in bpy.data.images:
        if im.size[0] > lato or im.size[1] > lato:
            im.scale(lato, lato)
            im.pack()


# ------------------------------------------------------------------ pose da codice
ASSI = {'x': Vector((1, 0, 0)), 'y': Vector((0, 1, 0)), 'z': Vector((0, 0, 1))}


class Animatore:
    """Scrive pose date nello spazio dell'armatura: { osso: [(asse, gradi) | ('verso', (x, y, z)), …] }.
    x+ = piegarsi in avanti (verso −Y), z = girarsi attorno alla verticale. Per le braccia si dà la direzione finale
    con ('verso', vettore): i modelli a riposo le tengono chi tese ai lati, chi già abbassate, e una rotazione
    relativa darebbe pose diverse. −Y è davanti, +Z in alto, +X la sinistra della creatura."""

    def __init__(self, arm):
        self.arm = arm
        self.ossa = list(arm.pose.bones)            # genitori prima dei figli
        for pb in self.ossa:
            pb.rotation_mode = 'QUATERNION'
        self.fianchi = arm.pose.bones.get('Hips')
        self.unita = 1.0 / arm.scale.z             # metri → unità dell'armatura (i modelli sono in centimetri)

    def metti(self, posa, giu=0.0, indietro=0.0):
        """Mette la posa (parte dalla posa a riposo). giu / indietro: spostamento dei fianchi in metri."""
        for pb in self.ossa:
            pb.matrix_basis = Matrix.Identity(4)
        bpy.context.view_layer.update()
        for pb in self.ossa:
            giri = posa.get(pb.name)
            sposta = pb == self.fianchi and (giu or indietro)
            if not giri and not sposta:
                continue
            m = pb.matrix.copy()
            perno = m.to_translation()
            r = Matrix.Identity(4)
            for asse, gradi in giri or []:
                if asse == 'verso':
                    # porta l'osso a puntare in una direzione (spazio dell'armatura), dovunque punti a riposo
                    figlio = pb.children[0] if pb.children else None
                    ora = ((r @ (figlio.matrix.to_translation() - perno).to_4d()).to_3d() if figlio else (r @ Vector((0, 1, 0, 0))).to_3d())
                    if ora.length > 1e-6:
                        r = ora.rotation_difference(Vector(gradi).normalized()).to_matrix().to_4x4() @ r
                else:
                    r = Matrix.Rotation(math.radians(gradi), 4, ASSI[asse]) @ r
            m = Matrix.Translation(perno) @ r @ Matrix.Translation(-perno) @ m
            if sposta:
                m = Matrix.Translation(Vector((0, indietro * self.unita, -giu * self.unita))) @ m
            pb.matrix = m
            bpy.context.view_layer.update()

    def chiave(self, f):
        for pb in self.ossa:
            pb.keyframe_insert('rotation_quaternion', frame=f)
        if self.fianchi:
            self.fianchi.keyframe_insert('location', frame=f)

    def azione(self, nome, chiavi):
        """chiavi: [(fotogramma, posa, giu, indietro), …] → un'azione nuova col suo nome."""
        az = bpy.data.actions.new(nome)
        assegna(self.arm, az)
        for f, posa, giu, indietro in chiavi:
            self.metti(posa, giu, indietro)
            self.chiave(f)
        az = azione_di(self.arm)
        az.name = nome
        az.use_fake_user = True
        return az


def unisci(*pose):
    out = {}
    for p in pose:
        for k, v in p.items():
            out[k] = out.get(k, []) + list(v)
    return out


def braccia(sx=None, dx=None, av_sx=None, av_dx=None):
    """Direzioni di braccia e avambracci: quelle di destra si scrivono come per la sinistra e vengono specchiate."""
    out = {}
    for nome, v, lato in (('LeftArm', sx, 1), ('RightArm', dx, -1), ('LeftForeArm', av_sx, 1), ('RightForeArm', av_dx, -1)):
        if v is not None:
            out[nome] = [('verso', (v[0] * lato, v[1], v[2]))]
    return out


def pose_di(c):
    """Le pose chiave della creatura (direzioni delle braccia scritte per la sinistra: x+ = in fuori)."""
    giu = (0.30, -0.10, -0.95)
    av_giu = (0.16, -0.42, -0.89)
    guardia = unisci(braccia(giu, giu, av_giu, av_giu), {'Spine01': [('x', 6)], 'Head': [('x', 4)]})
    largo = (0.36, -0.06, -0.93)
    respiro = unisci(braccia(largo, largo, av_giu, av_giu), {'Spine02': [('x', 2.5)], 'Spine01': [('x', 6)], 'Spine': [('x', 2)], 'Head': [('x', 1)]})
    if c['attacco'] == 'due_mani':
        # le due braccia salgono sopra la testa e calano insieme davanti
        su = (0.34, -0.12, 0.93)
        av_su = (0.02, 0.30, 0.95)
        carica = unisci(braccia(su, su, av_su, av_su), {'Spine02': [('x', -10)], 'Spine01': [('x', -10)], 'Spine': [('x', -8)], 'Head': [('x', -10)]})
        davanti = (0.20, -0.82, -0.54)
        av_davanti = (-0.04, -0.80, -0.60)
        colpo = unisci(braccia(davanti, davanti, av_davanti, av_davanti), {
            'Spine02': [('x', 20)], 'Spine01': [('x', 18)], 'Spine': [('x', 12)], 'Head': [('x', -14)],
            'LeftUpLeg': [('x', -18)], 'RightUpLeg': [('x', -18)], 'LeftLeg': [('x', 30)], 'RightLeg': [('x', 30)]})
    else:
        # artigliata di destro: il braccio va in alto e indietro, poi taglia di traverso davanti al petto
        carica = unisci(braccia(giu, (0.62, 0.42, 0.66), av_giu, (0.30, 0.10, 0.95)),
                        {'Spine02': [('z', -24)], 'Spine01': [('z', -12), ('x', -6)], 'Head': [('z', 18)]})
        colpo = unisci(braccia((0.50, 0.30, -0.80), (-0.30, -0.86, -0.40), av_giu, (-0.62, -0.70, -0.36)), {
            'Spine02': [('z', 28), ('x', 14)], 'Spine01': [('z', 14), ('x', 12)], 'Spine': [('x', 8)], 'Head': [('z', -22), ('x', -6)],
            'RightUpLeg': [('x', -16)], 'RightLeg': [('x', 22)]})
    aperte = (0.62, 0.10, -0.78)
    sussulto = unisci(braccia(aperte, aperte, av_giu, av_giu), {'Spine02': [('x', -12)], 'Spine01': [('x', -12), ('z', 10)], 'Head': [('x', -12)]})
    larghe = (0.78, 0.20, -0.60)
    barcolla = unisci(braccia(larghe, larghe, None, None), {'Hips': [('x', -10)], 'Spine01': [('x', -14)], 'Head': [('x', -16)],
                                                           'LeftLeg': [('x', 24)], 'RightLeg': [('x', 16)]})
    # a terra sulla schiena: il corpo ruota attorno ai fianchi, le braccia restano aperte sul suolo
    a_terra = unisci({'Hips': [('x', -86)], 'Head': [('z', 22)], 'LeftUpLeg': [('z', 8)], 'RightUpLeg': [('z', -10)], 'LeftLeg': [('x', 12)]},
                     braccia((0.86, 0.50, 0.04), (0.74, 0.66, 0.06), None, None))
    # il lancio (ruggito): si raccoglie su di sé, poi si apre con le braccia larghe e la testa rovesciata
    raccolta = unisci(braccia((0.22, -0.55, -0.80), (0.22, -0.55, -0.80), (-0.45, -0.60, 0.20), (-0.45, -0.60, 0.20)), {
        'Spine02': [('x', 14)], 'Spine01': [('x', 14)], 'Spine': [('x', 8)], 'Head': [('x', 14)],
        'LeftUpLeg': [('x', -16)], 'RightUpLeg': [('x', -16)], 'LeftLeg': [('x', 28)], 'RightLeg': [('x', 28)]})
    ruggito = unisci(braccia((0.84, 0.10, 0.52), (0.84, 0.10, 0.52), (0.70, -0.25, 0.66), (0.70, -0.25, 0.66)), {
        'Spine02': [('x', -9)], 'Spine01': [('x', -11)], 'Spine': [('x', -7)], 'Head': [('x', -22)]})
    ruggito2 = unisci(braccia((0.88, 0.02, 0.46), (0.80, 0.16, 0.58), (0.76, -0.20, 0.60), (0.64, -0.30, 0.70)), {
        'Spine02': [('x', -11), ('z', 5)], 'Spine01': [('x', -12)], 'Spine': [('x', -7)], 'Head': [('x', -26), ('z', -6)]})
    return guardia, respiro, carica, colpo, sussulto, barcolla, a_terra, (raccolta, ruggito, ruggito2), c['forza']


def crea_azioni(arm, c):
    A = Animatore(arm)
    guardia, respiro, carica, colpo, sussulto, barcolla, a_terra, (raccolta, ruggito, ruggito2), f = pose_di(c)
    # quanto scendono i fianchi quando la creatura è a terra: dalla quota dei fianchi a poco più dello spessore del busto
    quota = (arm.matrix_world @ A.fianchi.bone.head_local).z if A.fianchi else 1.0
    fatte = [
        A.azione('fermo', [(1, guardia, 0, 0), (38, respiro, 0, 0), (75, guardia, 0, 0)]),
        A.azione('attacco', [(1, guardia, 0, 0), (9, carica, 0, 0), (14, colpo, 0.10 * quota, -0.06), (18, colpo, 0.12 * quota, -0.06), (28, guardia, 0, 0)]),
        A.azione('lancio', [(1, guardia, 0, 0), (10, raccolta, 0.08 * quota, 0), (17, ruggito, 0, 0.03), (27, ruggito2, 0, 0.03), (37, ruggito, 0, 0.03), (46, guardia, 0, 0)]),
        A.azione('colpito', [(1, guardia, 0, 0), (4, sussulto, 0, 0.04), (12, guardia, 0, 0)]),
        A.azione('morte', [(1, guardia, 0, 0), (10, barcolla, 0.04 * quota, 0.05), (26, a_terra, quota * 0.78, 0.3 * quota), (30, a_terra, quota * 0.80, 0.3 * quota)]),
    ]
    return fatte


# ------------------------------------------------------------------ una creatura
def importa(nome, c):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    bpy.ops.import_scene.gltf(filepath=os.path.join(SORG, c['file']))
    arm = next(o for o in scene.objects if o.type == 'ARMATURE')
    meshes = [o for o in scene.objects if o.type == 'MESH']
    arm.name = 'scheletro'
    for o in scene.objects:
        o.select_set(False)
    prima = sum(sum(len(p.vertices) - 2 for p in m.data.polygons) for m in meshes)
    dopo = 0
    for m in meshes:
        m.select_set(True)
        dopo += alleggerisci(m, int(c['triangoli'] * (sum(len(p.vertices) - 2 for p in m.data.polygons) / prima)))
        m.select_set(False)
    rimpicciolisci_texture(c['texture'])
    # le azioni del modello coi nomi del gioco
    esistenti = []
    for az in list(bpy.data.actions):
        base = az.name.split('|')[-1].split('.')[0].lower()
        if base in NOMI_AZIONI:
            az.name = NOMI_AZIONI[base]
            az.use_fake_user = True
            esistenti.append(az)
        else:
            print('  azione scartata:', az.name)
    nuove = crea_azioni(arm, c)
    # una traccia NLA per azione
    ad = arm.animation_data or arm.animation_data_create()
    ad.action = None
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    for tr in list(ad.nla_tracks):
        ad.nla_tracks.remove(tr)
    fine = 1
    for az in esistenti + nuove:
        tr = ad.nla_tracks.new()
        tr.name = az.name
        st = tr.strips.new(az.name, int(az.frame_range[0]), az)
        if hasattr(st, 'action_slot') and st.action_slot is None and len(getattr(az, 'slots', [])):
            st.action_slot = az.slots[0]
        fine = max(fine, int(az.frame_range[1]))
    scene.frame_end = fine
    dest = os.path.join(OUT, f'creatura_{nome}.glb')
    bpy.ops.export_scene.gltf(filepath=dest, export_format='GLB', export_skins=True, export_def_bones=False, export_morph=False,
                              export_yup=True, export_texcoords=True, export_normals=True, export_tangents=False, export_apply=False,
                              export_animations=True, export_animation_mode='NLA_TRACKS', export_force_sampling=True,
                              export_optimize_animation_size=True, export_image_format='JPEG', export_image_quality=82)
    print(f'{nome}: {prima} → {dopo} triangoli, azioni {[a.name for a in esistenti + nuove]}, {os.path.getsize(dest) / 1e6:.1f} MB → {dest}')


for nome, c in CREATURE.items():
    if SOLO and nome not in SOLO:
        continue
    importa(nome, c)
