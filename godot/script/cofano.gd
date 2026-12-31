class_name Cofano
extends Node3D
## Uno dei tre cofani del Custode Yun (shared/cofani.js): la cassa, il coperchio sul suo cardine, i sigilli di carta. Lo usano il mondo (cofani.gd) e la finestra di Yun (custode.gd).
##   Cofano.new("lacca")       scolpito da tools/effetti/cofani.py a un terzo del vero (le trame di bottino.gdshader sono fatte per quella misura): qui sta a scala 3
##   sigilli(n, subito)        quanti fogli ci sono incollati; quelli nuovi si stendono uno dopo l'altro
##   pronto(si)                si può aprire: i segni ardono, il coperchio sta appena sollevato e dalla fessura esce la luce
##   apri() · richiudi()       i fogli bruciano e il coperchio si spalanca · bruciano, il coperchio ricade e basta
## Fermo non costa niente: `_process` gira solo da pronto (il coperchio ogni tanto sussulta) e mentre qualcosa si muove ci pensano i Tween.

const SH := preload("res://shader/bottino.gdshader")
const SH_CARTA := preload("res://shader/sigillo_carta.gdshader")
const MISURA := 3.0
## [colore, metallo, ruvido, luce propria, trama] per le tre materie, come in OggettoTerra.RICETTE. Sono cose vecchie, che stanno davanti a una torre: ferro nero, lacca scrostata, giada scura
const RICETTE := {
	"ferro": [["37363a", 0.60, 0.60, 0.0, 2], ["56534f", 0.70, 0.50, 0.0, 0], ["8f6530", 0.70, 0.45, 0.0, 0]],
	"lacca": [["84150e", 0.0, 0.30, 0.0, 0], ["a57a34", 0.75, 0.40, 0.0, 0], ["17110f", 0.0, 0.25, 0.0, 0]],
	"giada": [["1a4030", 0.0, 0.35, 0.0, 0], ["9c7431", 0.75, 0.38, 0.0, 0], ["8d836e", 0.0, 0.30, 0.0, 0]],
	"gradini": [["4a2d1b", 0.0, 0.72, 0.0, 3], ["94201a", 0.0, 0.92, 0.0, 1], ["957033", 0.10, 0.70, 0.0, 1]],
}
## Quello che si vede dove è venuta via: ruggine, legno sotto la lacca, la vena chiara della giada, il legno nudo
const SOTTO := {"ferro": "5a2c14", "lacca": "2a1710", "giada": "3a6148", "gradini": "45150e"}
const LUCE := {"ferro": Color(1.0, 0.72, 0.38), "lacca": Color(1.0, 0.62, 0.30), "giada": Color(0.45, 1.0, 0.70)}          # quella che esce da dentro
const SEGNI := {"ferro": Color(1.0, 0.40, 0.08), "lacca": Color(1.0, 0.34, 0.06), "giada": Color(0.16, 1.0, 0.42)}         # i segni che ardono sui fogli
const FESSURA := 0.17                       # radianti: quanto sta sollevato da pronto
const SPALANCATO := 1.92
const FORZA := 0.55                         # la luce che esce, da pronto
## Quanto è largo e profondo il vano, in misure del modello: la luce che ne esce
const VANO := {"ferro": Vector2(0.278, 0.168), "lacca": Vector2(0.266, 0.176), "giada": Vector2(0.228, 0.160)}

var id := "ferro"
var quanti := 0
var e_pronto := false
var aperto := false
var _su: Node3D                             # il cardine: gira attorno a x
var _fogli: Array[MeshInstance3D] = []
var _pezzi: Array[MeshInstance3D] = []
var _brace: MeshInstance3D                  # la luce dentro
var _lume: OmniLight3D
var forza := FORZA                          # quanta luce esce: nel villaggio di più, che si veda da lontano (cofani.gd)
var _faville: GPUParticles3D
var _t := 0.0
var _tw: Tween

static var _forme := {}
static var _dati := {}
static var _mat := {}


static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/cofani.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
		_dati = JSON.parse_string(FileAccess.get_file_as_string("res://dati/cofani.json"))
	return _forme.get(nome)


static func materia(quale: String) -> ShaderMaterial:
	if _mat.has(quale):
		return _mat[quale]
	var m := ShaderMaterial.new()
	m.shader = SH
	for i in 3:
		var r: Array = RICETTE[quale][i]
		m.set_shader_parameter(["prima", "seconda", "terza"][i], Color(String(r[0])))
		m.set_shader_parameter(["prima_com", "seconda_com", "terza_com"][i], Vector4(r[1], r[2], r[3], r[4]))
	m.set_shader_parameter("vecchio", 1.0)
	m.set_shader_parameter("sotto", Color(String(SOTTO[quale])))
	_mat[quale] = m
	return m


## I tre gradini, dal più basso: [x, quanto è alto], in metri veri.
static func gradini() -> Array:
	forma("gradini")
	return (_dati.gradini as Array).map(func(g: Array) -> Vector2: return Vector2(float(g[0]), float(g[1])) * MISURA)


func _init(quale := "ferro") -> void:
	id = quale
	scale = Vector3.ONE * MISURA
	_pezzo(forma(id), self)
	var c: Array = _dati.cardini[id]
	_su = Node3D.new()
	_su.position = Vector3(c[0], c[1], c[2])
	add_child(_su)
	_pezzo(forma(id + "_su"), _su)
	# la luce dentro: una lastra che arde appena sotto l'orlo, spenta finché non serve
	_brace = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.orientation = PlaneMesh.FACE_Y
	q.size = VANO[id]
	_brace.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(LUCE[id]).lightened(0.12)
	_brace.material_override = m
	_brace.position = Vector3(0, float(c[1]) - 0.022, 0)
	_brace.visible = false
	_brace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_brace)
	for i in int(_dati.sigilli[id]):
		var f := MeshInstance3D.new()
		f.mesh = forma("%s_s%d" % [id, i])
		f.material_override = _carta(id)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.visibility_range_end = 40.0
		f.set_instance_shader_parameter("seme", fposmod(0.137 + 0.383 * float(i) + 0.21 * float(id.length()) + 0.07 * float(id.unicode_at(0)), 1.0))
		f.set_instance_shader_parameter("colore", SEGNI[id])
		f.visible = false
		f.position = -_su.position                # incollati al coperchio: quando si solleva se li porta dietro
		_su.add_child(f)
		_fogli.append(f)
	set_process(false)


static func _carta(quale: String) -> ShaderMaterial:
	var k := "carta_" + quale
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = SH_CARTA
		m.set_shader_parameter("lungo", {"ferro": 3.9, "lacca": 5.0, "giada": 5.4}[quale])
		_mat[k] = m
	return _mat[k]


func _pezzo(m: Mesh, dove: Node3D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = materia(id)
	mi.visibility_range_end = 60.0
	mi.set_instance_shader_parameter("raro", LUCE[id])
	mi.set_instance_shader_parameter("fase", fposmod(0.31 * float(id.length()), 1.0))
	mi.set_instance_shader_parameter("spinta", 0.0)
	dove.add_child(mi)
	_pezzi.append(mi)


## Quanti fogli porta. `da_qui`: i primi già c'erano; quelli in più si stendono adesso.
func sigilli(n: int, subito := true) -> void:
	n = mini(n, _fogli.size())
	for i in _fogli.size():
		var f := _fogli[i]
		var c_era := f.visible
		f.visible = i < n
		f.set_instance_shader_parameter("brucia", 0.0)
		f.set_instance_shader_parameter("posa", 1.0)
		if f.visible and not c_era and not subito and is_inside_tree():
			f.set_instance_shader_parameter("posa", 0.0)
			var t := create_tween()
			t.tween_interval(0.25 * float(i - quanti))
			t.tween_callback(func() -> void: Suoni.qui("raccoglie", global_position, -6.0, 1.5))
			t.tween_method(func(k: float) -> void: f.set_instance_shader_parameter("posa", k), 0.0, 1.0, 0.45)
	quanti = n


## Si può aprire: i segni ardono, il coperchio è appena sollevato, dalla fessura esce la luce.
func pronto(si: bool) -> void:
	e_pronto = si
	if aperto and not si:
		return
	aperto = false
	_ferma()
	_su.rotation.x = -FESSURA if si else 0.0
	_brace.visible = si
	for f in _fogli:
		f.set_instance_shader_parameter("acceso", 1.0 if si else 0.0)
	for p in _pezzi:
		p.set_instance_shader_parameter("spinta", 1.0 if si else 0.0)
	_accendi(forza if si else 0.0)
	_favilla(si)
	set_process(si)


func _accendi(quanto: float) -> void:
	if quanto <= 0.0:
		if _lume != null:
			_lume.visible = false
		return
	if _lume == null:
		_lume = OmniLight3D.new()
		_lume.light_color = Color(LUCE[id]).lerp(Color.WHITE, 0.35)
		_lume.omni_range = 3.2
		_lume.position = Vector3(0, float(_dati.cardini[id][1]) + 0.16, 0.26)          # davanti e in alto: a ridosso della cassa la sbiancava
		_lume.distance_fade_enabled = true
		_lume.distance_fade_begin = 22.0
		_lume.distance_fade_length = 8.0
		add_child(_lume)
	_lume.visible = true
	_lume.light_energy = quanto


## Le faville che salgono dalla fessura, del colore di quello che c'è dentro.
func _favilla(si: bool, svelte := 1.0) -> void:
	if _faville == null:
		if not si:
			return
		_faville = GPUParticles3D.new()
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(VANO[id].x * 0.5, 0.004, VANO[id].y * 0.5) * MISURA
		pm.direction = Vector3.UP
		pm.spread = 16.0
		pm.initial_velocity_min = 0.22
		pm.initial_velocity_max = 0.62
		pm.gravity = Vector3(0, 0.10, 0)
		pm.turbulence_enabled = true
		pm.turbulence_noise_strength = 0.35
		pm.turbulence_noise_scale = 2.2
		pm.scale_min = 0.5
		pm.scale_max = 1.25
		var vita := Curve.new()
		vita.add_point(Vector2(0.0, 0.0))
		vita.add_point(Vector2(0.12, 1.0))
		vita.add_point(Vector2(1.0, 0.0))
		var ct := CurveTexture.new()
		ct.curve = vita
		pm.scale_curve = ct
		_faville.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(0.050, 0.050)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.albedo_texture = _tondo()
		m.albedo_color = Color(SEGNI[id]).lerp(Color(LUCE[id]), 0.55) * 1.5
		q.material = m
		_faville.draw_pass_1 = q
		_faville.amount = 14
		_faville.lifetime = 2.6
		_faville.local_coords = true
		_faville.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_faville.visibility_range_end = 45.0
		_faville.scale = Vector3.ONE / MISURA                # in metri veri
		_faville.position = _brace.position + Vector3(0, 0.03, 0)
		_faville.visibility_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 4, 3))
		add_child(_faville)
	_faville.speed_scale = svelte
	_faville.emitting = si


static func _tondo() -> Texture2D:
	if not _mat.has("tondo"):
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 32
		t.height = 32
		_mat["tondo"] = t
	return _mat["tondo"]


## Ogni tanto il coperchio sussulta: qualcosa là dentro ha fretta.
func _process(dt: float) -> void:
	_t += dt
	var giro := fposmod(_t + 0.9 * float(id.length()), 4.2)
	var colpo := exp(-giro * 5.0) * absf(sin(giro * 21.0)) if giro < 1.2 else 0.0
	_su.rotation.x = -FESSURA - 0.10 * colpo - 0.008 * sin(_t * 1.7)
	if _lume != null:
		_lume.light_energy = forza * (1.0 + 0.14 * sin(_t * 2.4) + 0.9 * colpo)


func _ferma() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()
	_tw = null


func _brucia(quanto: float) -> void:
	for i in _fogli.size():
		var f := _fogli[i]
		if not f.visible:
			continue
		var t := create_tween()
		t.tween_interval(0.05 * i)
		t.tween_method(func(k: float) -> void: f.set_instance_shader_parameter("brucia", k), 0.02, 1.0, quanto)
		t.tween_callback(func() -> void: f.visible = false)


## I fogli bruciano, e il coperchio si spalanca. Torna quanto ci mette a mostrare che cosa c'è dentro.
func apri() -> float:
	set_process(false)
	e_pronto = false
	aperto = true
	quanti = 0
	_brucia(0.55)
	_brace.visible = true
	_ferma()
	_tw = create_tween()
	_tw.tween_interval(0.42)
	_tw.tween_callback(func() -> void: Suoni.qui("porta" if id != "ferro" else "martello", global_position, -3.0, 1.35))
	_tw.tween_property(_su, "rotation:x", -SPALANCATO, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_accendi(forza)
	_favilla(true, 3.0)
	_tw.parallel().tween_property(_lume, "light_energy", forza * 3.0, 0.35)
	_tw.tween_property(_lume, "light_energy", forza * 1.4, 1.2)
	return 0.75


## Non era quello scelto: i fogli bruciano, il coperchio ricade.
func richiudi(dopo := 0.0) -> void:
	set_process(false)
	e_pronto = false
	quanti = 0
	_ferma()
	if not is_inside_tree() or (not _brace.visible and not aperto):
		aperto = false
		_su.rotation.x = 0.0
		_accendi(0.0)
		_brace.visible = false
		for f in _fogli:
			f.visible = false
		return
	aperto = false
	_brucia(0.7)
	_favilla(false)
	_tw = create_tween()
	_tw.tween_interval(maxf(dopo, 0.01))
	_tw.tween_property(_su, "rotation:x", 0.0, 0.30).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(func() -> void:
		_brace.visible = false
		_accendi(0.0)
		for p in _pezzi:
			p.set_instance_shader_parameter("spinta", 0.0)
		Suoni.qui("terra", global_position, -9.0, 1.4))
