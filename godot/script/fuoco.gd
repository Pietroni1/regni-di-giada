class_name Fuoco
extends Node3D
## Un fuoco vivo: lingue di fiamma (quadrati rivolti alla visuale, shader `fuoco`), faville che salgono, fumo, braci
## e una luce che tremola. Lo usano i falò dei bivacchi, i bracieri del Tempio e l'incenso del Santuario.
##   Fuoco.crea(taglia, tinta)                  fuoco da solo (fiamme + faville + luce [+ fumo])
##   Fuoco.punto(info)                          la figura di un punto di un luogo (entità di ruolo falo/altare/braciere)
## Tinte: "fuoco" (arancio), "spettro" (la fiamma fredda del rito: verde acqua).
## Una sola luce vera per fuoco, che si spegne da lontano; di giorno fa meno luce (Tenebra.buio).

const RUOLI := ["falo", "altare", "braciere"]
const TINTE := {
	"fuoco": {"colore": Color(1.0, 0.42, 0.08), "cuore": Color(1.0, 0.9, 0.5), "punta": Color(0.75, 0.1, 0.02), "luce": Color(1.0, 0.70, 0.44), "faville": Color(1.0, 0.6, 0.2)},
	"spettro": {"colore": Color(0.1, 0.85, 0.7), "cuore": Color(0.85, 1.0, 0.95), "punta": Color(0.05, 0.25, 0.55), "luce": Color(0.3, 0.95, 0.8), "faville": Color(0.5, 1.0, 0.9)},
}

var luce: OmniLight3D
var chiazza: MeshInstance3D          # la luce del fuoco sul terreno (un disco additivo: di notte il terreno è blu e non riflette l'arancio)
var _alfa := 0.3
var energia := 2.4
var _t := 0.0
var _seme := 0.0

static var _mat: Dictionary = {}
static var _quadro: QuadMesh
static var _tex_fumo: GradientTexture2D
static var _tex_pozza: GradientTexture2D


static func _materiale(tinta: String) -> ShaderMaterial:
	if not _mat.has(tinta):
		var t: Dictionary = TINTE[tinta]
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/fuoco.gdshader")
		m.set_shader_parameter("colore", t.colore)
		m.set_shader_parameter("cuore", t.cuore)
		m.set_shader_parameter("punta", t.punta)
		m.set_shader_parameter("velocita", 0.7 if tinta == "spettro" else 1.0)
		m.set_shader_parameter("forza", 1.35 if tinta == "spettro" else 1.6)
		_mat[tinta] = m
	return _mat[tinta]


## Fiamme, faville, luce (e fumo) di un fuoco largo circa `taglia` metri, con la base all'origine.
static func crea(taglia := 1.0, tinta := "fuoco", fumo := true, raggio := 14.0, forza_luce := 2.4) -> Fuoco:
	var f := Fuoco.new()
	f._seme = randf() * 20.0
	f.energia = forza_luce
	if _quadro == null:
		_quadro = QuadMesh.new()
		_quadro.size = Vector2(1, 1)
	var mat := _materiale(tinta)
	# le lingue: una grande al centro, quattro più piccole attorno
	var lingue := [[Vector3.ZERO, 1.25, 2.5], [Vector3(0.28, 0, 0.1), 0.8, 1.7], [Vector3(-0.25, 0, 0.18), 0.75, 1.5], [Vector3(0.05, 0, -0.3), 0.85, 1.9], [Vector3(-0.1, 0, 0.32), 0.6, 1.2]]
	for i in range(lingue.size()):
		var q: Array = lingue[i]
		var mi := MeshInstance3D.new()
		mi.mesh = _quadro
		mi.material_override = mat
		var larga := float(q[1]) * taglia
		var alta := float(q[2]) * taglia * (1.25 if tinta == "spettro" else 1.0)
		mi.scale = Vector3(larga, alta, 1.0)
		mi.position = (q[0] as Vector3) * taglia + Vector3(0, alta * 0.5 - 0.06 * taglia, 0)
		mi.set_instance_shader_parameter("fase", float(i) * 0.37 + f._seme)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 230.0
		f.add_child(mi)
	f.add_child(_faville(taglia, TINTE[tinta].faville))
	if fumo:
		f.add_child(_fumo(taglia))
	f.luce = OmniLight3D.new()
	f.luce.light_color = TINTE[tinta].luce
	f.luce.light_energy = forza_luce
	f.luce.omni_range = raggio
	f.luce.omni_attenuation = 1.0
	f.luce.shadow_enabled = false
	f.luce.distance_fade_enabled = true
	f.luce.distance_fade_begin = 70.0
	f.luce.distance_fade_length = 25.0
	f.luce.light_volumetric_fog_energy = 0.7 if tinta == "fuoco" else 1.6          # nella nebbia il fuoco fa l'alone (poco quello caldo: nella nebbia azzurra virava al rosa)
	f.luce.position = Vector3(0, 1.1 * taglia + 0.4, 0)
	f.add_child(f.luce)
	# la pozza di luce a terra
	f.chiazza = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	f.chiazza.mesh = q
	var mc := StandardMaterial3D.new()
	mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mc.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mc.albedo_texture = _pozza() if tinta == "fuoco" else _disco()
	var cl: Color = TINTE[tinta].luce
	if tinta == "fuoco":
		# il fuoco caldo copre (non somma): sommato al terreno blu della notte l'arancio diventava viola
		cl = Color(0.98, 0.5, 0.14)
		f._alfa = 0.46
	else:
		mc.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		f._alfa = 0.26
	mc.albedo_color = Color(cl.r, cl.g, cl.b, f._alfa)
	f.chiazza.material_override = mc
	f.chiazza.rotation.x = -PI / 2.0
	f.chiazza.scale = Vector3.ONE * raggio * (0.72 if tinta == "fuoco" else 0.95)
	f.chiazza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.chiazza.top_level = true          # resta a terra anche se il fuoco sta in alto (bracieri)
	f.add_child(f.chiazza)
	return f


func _ready() -> void:
	if chiazza != null:
		var p := global_position
		chiazza.global_position = Vector3(p.x, Dati.altezza(p.x, p.z) + 0.07, p.z)
		chiazza.global_rotation = Vector3(-PI / 2.0, 0, 0)


## La pozza di luce calda: piena al centro, col bordo netto (una sfumatura lunga sul terreno blu diventava viola).
static func _pozza() -> GradientTexture2D:
	if _tex_pozza == null:
		var g2 := Gradient.new()
		g2.set_color(0, Color(1, 1, 1, 1))          # cala come la luce vera: con un orlo più netto sembrava un tondo dipinto per terra
		g2.add_point(0.15, Color(1, 1, 1, 0.84))
		g2.add_point(0.35, Color(1, 1, 1, 0.46))
		g2.add_point(0.55, Color(1, 1, 1, 0.20))
		g2.add_point(0.78, Color(1, 1, 1, 0.055))
		g2.set_color(g2.get_point_count() - 1, Color(1, 1, 1, 0))
		_tex_pozza = GradientTexture2D.new()
		_tex_pozza.gradient = g2
		_tex_pozza.fill = GradientTexture2D.FILL_RADIAL
		_tex_pozza.fill_from = Vector2(0.5, 0.5)
		_tex_pozza.fill_to = Vector2(1.0, 0.5)
		_tex_pozza.width = 64
		_tex_pozza.height = 64
	return _tex_pozza


static func _disco() -> GradientTexture2D:
	if _tex_fumo == null:
		var g2 := Gradient.new()
		g2.set_color(0, Color(1, 1, 1, 1))
		g2.add_point(0.45, Color(1, 1, 1, 0.42))
		g2.set_color(g2.get_point_count() - 1, Color(1, 1, 1, 0))
		_tex_fumo = GradientTexture2D.new()
		_tex_fumo.gradient = g2
		_tex_fumo.fill = GradientTexture2D.FILL_RADIAL
		_tex_fumo.fill_from = Vector2(0.5, 0.5)
		_tex_fumo.fill_to = Vector2(1.0, 0.5)
		_tex_fumo.width = 64
		_tex_fumo.height = 64
	return _tex_fumo


func _process(dt: float) -> void:
	if luce == null:
		return
	_t += dt
	# tremolio: due onde sfasate e un guizzo ogni tanto; di giorno il fuoco illumina meno
	var guizzo := 0.82 + 0.12 * sin(_t * 9.7 + _seme) + 0.08 * sin(_t * 23.0 + _seme * 2.0) + 0.06 * sin(_t * 3.1)
	luce.light_energy = energia * guizzo * lerpf(0.45, 1.0, Tenebra.buio)
	if chiazza != null:
		var m := chiazza.material_override as StandardMaterial3D
		m.albedo_color.a = _alfa * guizzo * lerpf(0.1, 1.0, Tenebra.buio)


static func _faville(taglia: float, c: Color) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = int(22 * clampf(taglia, 0.6, 1.6))
	p.lifetime = 2.4
	p.preprocess = 2.4
	p.position = Vector3(0, 0.5 * taglia, 0)
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 9, 6))
	p.visibility_range_end = 70.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.3 * taglia
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 22.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.8
	pm.gravity = Vector3(0.25, 0.5, 0.1)
	pm.tangential_accel_min = -0.8
	pm.tangential_accel_max = 0.8
	var cs := Curve.new()
	cs.add_point(Vector2(0, 1))
	cs.add_point(Vector2(0.7, 0.7))
	cs.add_point(Vector2(1, 0))
	var ct := CurveTexture.new()
	ct.curve = cs
	pm.scale_curve = ct
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.1)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Equip.favilla()        # tonde e nette: senza immagine erano quadratini, con la macchia morbida pallini sfocati
	m.albedo_color = Color(c.r, c.g, c.b, 0.95)
	q.material = m
	p.draw_pass_1 = q
	return p


## Colonna di fumo che sale e si allarga (si vede da lontano: dice «lì c'è un fuoco»).
static func _fumo(taglia: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 26
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector3(0, 1.6 * taglia, 0)
	p.visibility_aabb = AABB(Vector3(-10, -2, -10), Vector3(20, 26, 20))
	p.visibility_range_end = 260.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.25 * taglia
	pm.direction = Vector3(0.12, 1, 0.05)
	pm.spread = 7.0
	pm.initial_velocity_min = 1.1
	pm.initial_velocity_max = 1.6
	pm.gravity = Vector3(0.22, 0.12, 0.08)             # il vento la piega appena
	pm.angle_min = 0.0
	pm.angle_max = 360.0
	pm.angular_velocity_min = -14.0                    # gli sbuffi si girano piano salendo
	pm.angular_velocity_max = 14.0
	pm.scale_min = 0.9 * taglia
	pm.scale_max = 1.4 * taglia
	var cs := Curve.new()
	cs.add_point(Vector2(0, 0.35))
	cs.add_point(Vector2(1, 2.6))
	var ct := CurveTexture.new()
	ct.curve = cs
	pm.scale_curve = ct
	var gr := Gradient.new()
	gr.set_color(0, Color(0.16, 0.14, 0.14, 0.0))
	gr.add_point(0.12, Color(0.2, 0.18, 0.18, 0.42))
	gr.add_point(0.6, Color(0.3, 0.29, 0.31, 0.22))
	gr.set_color(gr.get_point_count() - 1, Color(0.4, 0.4, 0.44, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(1.9, 1.9)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = Equip.sbuffo()          # sfilacciati: coi dischi il fumo saliva a palle
	m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	q.material = m
	p.draw_pass_1 = q
	return p


# ------------------------------------------------------------------ i punti dei luoghi (entità)
## La figura di un punto di un luogo, dalle info dell'entità: `role` falo | altare | braciere, `st` 0 spento ·
## 1 acceso · 2 braci, `tg` taglia del falò.
static func punto(info: Dictionary) -> Node3D:
	match String(info.get("role", "")):
		"falo": return falo(float(info.get("tg", 1.0)))
		"braciere": return braciere(int(info.get("st", 0)))
		"altare": return cassa_offerte()
	return Node3D.new()


## Nome da mostrare sopra un punto (con lo stato, per i bracieri).
static func nome_punto(info: Dictionary) -> String:
	var n := str(info.get("n", ""))
	if String(info.get("role", "")) == "braciere":
		return n + [" (spento)", " (acceso)", " (braci)"][clampi(int(info.get("st", 0)), 0, 2)]
	return n


## Falò: cerchio di pietre, ceppi a capanna, braci, fiamme alte e fumo.
static func falo(taglia := 1.0) -> Node3D:
	var g := Node3D.new()
	var sasso := Edifici.pietra(Color(0.34, 0.33, 0.34))
	var carbone := Edifici.legno(Color(0.1, 0.08, 0.07))
	var r := 0.95 * taglia
	for k in range(11):
		var a := TAU * k / 11.0
		var s := Edifici.scatola(Vector3(0.42, 0.3 + 0.1 * (k % 3), 0.34) * taglia, Vector3(sin(a) * r, 0.14, cos(a) * r), sasso, g)
		s.rotation = Vector3(0.1 * sin(k * 2.1), a + 0.3 * sin(k * 1.3), 0.12 * cos(k * 1.7))
	var braci := Edifici.cilindro(r * 0.82, r * 0.82, 0.08, Vector3(0, 0.07, 0), Edifici.mat(Color(1.0, 0.36, 0.08), 0.7, 0.0, 3.2), g, 12)
	braci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in range(6):
		var a := TAU * k / 6.0 + 0.2
		var c := Edifici.cilindro(0.09 * taglia, 0.12 * taglia, 1.5 * taglia, Vector3(sin(a) * 0.3 * taglia, 0.55 * taglia, cos(a) * 0.3 * taglia), carbone, g, 6)
		c.rotation = Vector3(cos(a) * 0.55, 0, -sin(a) * 0.55)
	var f := crea(taglia, "fuoco", true, 12.0 + 5.0 * taglia, 5.0 + 2.2 * taglia)
	f.position.y = 0.12
	g.add_child(f)
	return g


## Braciere del rito: conca di bronzo scuro su un piede di pietra. 0 cenere fredda, 1 fiamma fredda, 2 braci.
static func braciere(stato: int) -> Node3D:
	var g := Node3D.new()
	var pietra := Edifici.pietra(Color(0.28, 0.29, 0.34))
	var bronzo := Edifici.mat(Color(0.2, 0.2, 0.19), 0.55, 0.25)
	Edifici.cilindro(0.5, 0.62, 0.26, Vector3(0, 0.13, 0), pietra, g, 8)
	Edifici.cilindro(0.2, 0.3, 0.8, Vector3(0, 0.62, 0), pietra, g, 8)
	Edifici.cilindro(0.62, 0.26, 0.42, Vector3(0, 1.2, 0), bronzo, g, 12)
	Edifici.cilindro(0.66, 0.66, 0.06, Vector3(0, 1.42, 0), bronzo, g, 12)
	for k in range(3):
		var a := TAU * k / 3.0
		var z := Edifici.cilindro(0.0, 0.07, 0.34, Vector3(sin(a) * 0.66, 1.52, cos(a) * 0.66), bronzo, g, 4)
		z.rotation = Vector3(-cos(a) * 0.5, 0, sin(a) * 0.5)
	var cenere := Color(0.16, 0.16, 0.17)
	var luce_c := 0.0
	if stato == 1:
		cenere = Color(0.3, 0.95, 0.8)
		luce_c = 3.4
	elif stato == 2:
		cenere = Color(0.2, 0.6, 0.55)
		luce_c = 1.3
	var letto := Edifici.cilindro(0.56, 0.56, 0.05, Vector3(0, 1.42, 0), Edifici.mat(cenere, 0.8, 0.0, luce_c), g, 12)
	letto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if stato == 1:
		var f := crea(0.62, "spettro", false, 11.0, 5.0)
		f.position.y = 1.44
		g.add_child(f)
	return g


## Cassa delle offerte del Santuario: legno scuro a doghe con gli angoli d'oro, tre candele e l'incenso sopra.
static func cassa_offerte() -> Node3D:
	var g := Node3D.new()
	var legno := Edifici.legno(Color(0.2, 0.11, 0.08))
	var scuro := Edifici.legno(Color(0.12, 0.07, 0.05))
	var oro := Edifici.mat(Color(0.75, 0.58, 0.25), 0.4, 0.3)
	Edifici.scatola(Vector3(1.3, 0.7, 0.75), Vector3(0, 0.45, 0), legno, g)
	Edifici.scatola(Vector3(1.42, 0.1, 0.86), Vector3(0, 0.08, 0), scuro, g)
	Edifici.scatola(Vector3(1.42, 0.08, 0.86), Vector3(0, 0.84, 0), scuro, g)
	for k in range(6):
		Edifici.scatola(Vector3(1.2, 0.05, 0.06), Vector3(0, 0.9, -0.28 + k * 0.112), legno, g)          # le doghe: fra l'una e l'altra cadono le monete
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Edifici.scatola(Vector3(0.1, 0.84, 0.1), Vector3(sx * 0.66, 0.46, sz * 0.39), oro, g)
	Edifici.scatola(Vector3(0.34, 0.34, 0.03), Vector3(0, 0.46, 0.385), oro, g)
	for k in range(3):
		Edifici.candela(Vector3(-0.42 + k * 0.42, 0.93, -0.3), 0.2 + 0.07 * (k % 2), g)
	return g
