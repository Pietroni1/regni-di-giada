class_name Elmi
extends Node3D
## Quello che arde attorno al copricapo potenziato. Richiesta dell'autore (26 dicembre): elmi della classe, «anche semplici ma con effetti belli epici, sempre in base al livello
## dell'up». Ogni classe ha il suo oggetto, e ne arrivano altri ai soliti gradini, +7, +9, +12 e +15 (o con la rarità: Epica vale +9, Leggendaria +15):
##   Lama        la tempesta   saette fra le corna → tre tamburi del tuono dietro la testa → cinque → sette, e il fulmine che ci cade sopra
##   Ombra       l'eclissi     il fumo che scappa dal cappuccio → tre lame da lancio in giro → la corona del sole nero dietro la testa → più larga, con sei lame a raggiera
##   Mietitore   la mietitura  braci → due corvi → la corona di falci che gira → la luna rossa, falce anche lei
##   Negromante  le anime      fiamme verdi sul capo → tre lumi → la corona di fuoco → i teschi di chi non se n'è andato
## Sta tutto attorno alla testa o dietro, mai davanti: chi gioca si vede di spalle. I pezzi li muove lo shader (fx_elmo.gdshader): tre o quattro disegni a figura, e un solo
## conto a fotogramma.

const VISTA := 42.0
const TIPO := {"lama": "sword", "ombra": "daggers", "mietitore": "scythe", "negromante": "staff"}
const TAMBURI := 0
const LAME := 1
const FALCI := 2
const TESCHI := 3

static var _forme := {}
static var _insiemi := {}
static var _materie := {}
static var _anelli := {}

var chi: Personaggio
var passo := 0
var _pezzi: Array[GeometryInstance3D] = []        # quelli che ascoltano `stato`
var _t := 0.0
var _slancio := 0.0
var _saetta := 0.0
var _c1 := Color.WHITE
var _c2 := Color.WHITE


## Il passo degli effetti: -1 niente, poi 0…3.
static func gradino(up: int, rar: int) -> int:
	var vale := maxi(up, 15 if rar >= 4 else (9 if rar >= 3 else 0))
	return 3 if vale >= 15 else (2 if vale >= 12 else (1 if vale >= 9 else (0 if vale >= 7 else -1)))


## Accende il copricapo di `p`. `classe` è quella di chi lo porta: il pezzo unico di un Esattore arde come gli altri. `corona`: quella di un'altra classe scelta nel
## Guardaroba, o «-» per non averne (le feritoie ardono lo stesso).
static func vesti(p: Personaggio, classe: String, up: int, rar: int, corona := "") -> Elmi:
	var k := gradino(up, rar)
	if k < 0 or not TIPO.has(classe):
		return null
	if corona == "-":
		_accendi(p, k, Equip.tema(TIPO[classe], [7, 9, 12, 15][k]).c1)
		return null
	if TIPO.has(corona):
		classe = corona
	var su := Capi._su(p, "head")
	if su.is_empty():
		return null
	var l := Equip.tema(TIPO[classe], [7, 9, 12, 15][k])
	var e := Elmi.new()
	e.name = "Elmo"
	e.chi = p
	e.passo = k
	e._c1 = l.c1
	e._c2 = l.c2
	(su[0] as Node3D).add_child(e)
	var riposo: Transform3D = su[1]
	e.transform = riposo.affine_inverse() * Transform3D(Basis.IDENTITY, riposo.origin + Vector3(0, 0.105, 0.025))
	e._t = randf() * 40.0
	_accendi(p, k, l.c1)
	match classe:
		"lama": e._tempesta()
		"ombra": e._eclissi()
		"mietitore": e._mietitura()
		"negromante": e._anime()
	e.set_process(not e._pezzi.is_empty() or e._saetta > 0.0)
	return e


## Feritoie, occhi e pietre del copricapo: più è potenziato e più bruciano.
static func _accendi(p: Personaggio, k: int, c: Color) -> void:
	for mi: MeshInstance3D in p.scheletro.find_children("capo_*__gemma", "MeshInstance3D", true, false):
		if mi.visible and "_ae" in String(mi.name) and mi.material_override is ShaderMaterial:
			var m: ShaderMaterial = mi.material_override.duplicate()
			m.set_shader_parameter("forza", 1.9 + 0.45 * k)
			if k >= 2:
				m.set_shader_parameter("colore", (m.get_shader_parameter("colore") as Color).lerp(c, 0.45))
			mi.material_override = m


# ------------------------------------------------------------------ Lama: la tempesta
func _tempesta() -> void:
	var sa := Equip.Saette.new(_c2, _c1)
	sa.a = Vector3(-0.17, 0.20, 0.03)
	sa.b = Vector3(0.17, 0.20, 0.03)
	var g := _grado("lama")
	if g >= 3:                                    # da una punta all'altra delle corna
		sa.a = Vector3(-0.137, 0.56, 0.087) if g == 3 else Vector3(-0.355, 0.68, 0.036)
		sa.b = sa.a * Vector3(-1, 1, 1)
	sa.quante = 1 + int(passo >= 1) + int(passo >= 3)
	sa.ampiezza = 0.05 + 0.012 * passo + (0.05 if g == 4 else 0.0)
	sa.spessore = 0.0050 + 0.0008 * passo
	add_child(sa)
	var p := Equip.particelle(self, 5 + 3 * passo, 0.06, 0.4, _c1, _c2, 0.9)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.position = Vector3(0, 0.20, -0.02)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.6
	p.spread = 180.0
	p.gravity = Vector3(0, -3.0, 0)
	Equip.a_strisce(p, 0.030, 0.16)
	if passo < 1:
		return
	# i tamburi del tuono, ad arco dietro la testa, tenuti insieme da un cerchio di ferro
	var n: int = [0, 3, 5, 7][passo]
	var giro := []
	var apre := deg_to_rad(31.0)
	for i in range(n):
		giro.append([(i - (n - 1) * 0.5) * apre, 0.47, -0.21, 0.078 + 0.011 * passo, float(i) / 7.0, 0.0])
	_metti(TAMBURI, "t%d" % n, giro)
	add_child(_arco(0.47, (n - 1) * apre * 0.5 + 0.20, -0.21))
	var fra := Equip.Saette.new(_c2, _c1)         # e il tuono che salta dall'uno all'altro
	fra.raggio = 0.0
	var a := (n - 1) * 0.5 * apre
	fra.a = Vector3(-sin(a) * 0.47, 0.10 + cos(a) * 0.47, -0.21)
	fra.b = Vector3(0, 0.57, -0.21)
	fra.ampiezza = 0.055
	fra.quante = passo
	fra.spessore = 0.0055
	add_child(fra)
	var fra2 := Equip.Saette.new(_c2, _c1)
	fra2.a = fra.a * Vector3(-1, 1, 1)
	fra2.b = fra.b
	fra2.ampiezza = 0.055
	fra2.quante = passo
	fra2.spessore = 0.0055
	add_child(fra2)
	if passo >= 3:
		_saetta = randf_range(1.5, 4.0)


## Al +15 ogni tanto il fulmine cade davvero: sul tamburo di mezzo, dall'alto, in due lampi.
func _cade_il_fulmine() -> void:
	var f := Equip.Saette.new(_c2, _c1)
	f.a = Vector3(randf_range(-0.5, 0.5), 3.4, randf_range(-0.7, -0.1))
	f.b = Vector3(0, 0.62, -0.21)
	f.quante = 2
	f.ampiezza = 0.26
	f.spessore = 0.014
	add_child(f)
	_slancio = 1.0
	var t := create_tween()
	t.tween_interval(0.24)
	t.tween_callback(f.queue_free)


# ------------------------------------------------------------------ Ombra: l'eclissi
func _eclissi() -> void:
	var fumo := Equip.particelle(self, 9 + 4 * passo, 0.17 + 0.03 * passo, 1.0, _c1.lerp(_c2, 0.55), _c2, 0.42, true)
	fumo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fumo.emission_sphere_radius = 0.09
	fumo.position = Vector3(0, 0.20, -0.14)
	fumo.direction = Vector3(0, 0.5, -1.0)
	fumo.spread = 24.0
	fumo.initial_velocity_min = 0.15
	fumo.initial_velocity_max = 0.45
	fumo.gravity = Vector3(0, 0.55, 0)
	if passo >= 1:                                # le lame da lancio che gli girano attorno, ognuna con la sua scia
		var lame := []
		var scie: Array = []
		var n := 3
		for i in range(n):
			lame.append([TAU * i / n, 0.40, 0.10, 1.0 + 0.10 * passo, float(i) / n, 0.42])
			scie.append(Comete.cometa(0.40, 0.10, 0.42, float(i) / n, 0.20, 0.022, 0.02, Vector2(0.16, 0.10), float(i % 2)))
		_metti(LAME, "l%d" % passo, lame)
		add_child(Comete.crea("elmo_lame", scie, _c1, _c2, VISTA))
	if passo >= 2:
		var c := MeshInstance3D.new()
		var q := QuadMesh.new()
		var lato := 1.20 if passo == 2 else 1.44
		q.size = Vector2(lato, lato)
		c.mesh = q
		if not _materie.has("corona"):
			_materie["corona"] = _materia("res://shader/fx_elmo_corona.gdshader")
		c.material_override = _materie["corona"]
		c.position = Vector3(0, 0.155, -0.215)
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.visibility_range_end = VISTA
		c.set_instance_shader_parameter(&"colore", _c1)
		c.set_instance_shader_parameter(&"buco", 0.265 / (lato * 0.5))
		c.set_instance_shader_parameter(&"piena", 1.0 if passo >= 3 else 0.0)
		add_child(c)
		_segui(c)
	if passo >= 3:
		var raggi := []
		for i in range(6):
			raggi.append([TAU * i / 6.0, 0.50, -0.215, 1.35, float(i) / 6.0, -0.07])
		_metti(LAME, "raggi", raggi, 1.0)


# ------------------------------------------------------------------ Mietitore: la mietitura
func _mietitura() -> void:
	var b := Equip.particelle(self, 12 + 6 * passo, 0.042 + 0.004 * passo, 1.1, _c1, _c2, 0.95)
	b.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	b.emission_ring_axis = Vector3.UP
	b.emission_ring_radius = 0.30
	b.emission_ring_inner_radius = 0.12
	b.emission_ring_height = 0.05
	b.position = Vector3(0, 0.17, -0.03)
	b.direction = Vector3.UP
	b.spread = 16.0
	b.initial_velocity_min = 0.15
	b.initial_velocity_max = 0.5
	b.gravity = Vector3(0, 0.6, 0)
	if passo >= 1:
		add_child(_corvi(2 if passo < 3 else 4))
	if passo >= 2:
		var falci := []
		var n := 5 if passo == 2 else 7
		for i in range(n):
			falci.append([TAU * i / n, 0.52, 0.56, 1.12 if passo == 2 else 1.25, float(i) / n, 0.20])
		_metti(FALCI, "f%d" % n, falci)
	if passo >= 3:                                # la luna rossa: una falce sola, enorme, che gli sta dietro la testa e dondola
		var l := MeshInstance3D.new()
		if not _forme.has("luna"):
			_forme["luna"] = _mezzaluna(0.66, 0.235, 0.055, 214.0, 30)
		l.mesh = _forme["luna"]
		if not _materie.has("luna"):
			_materie["luna"] = _materia("res://shader/fx_elmo_luna.gdshader")
		l.material_override = _materie["luna"]
		l.position = Vector3(0, 0.26, -0.32)
		l.rotation.z = deg_to_rad(202.0)          # il dorso in su: sorge dietro la testa
		l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.visibility_range_end = VISTA
		l.set_instance_shader_parameter(&"colore", _c1)
		add_child(l)
		_segui(l)


func _corvi(n: int) -> MultiMeshInstance3D:
	var chiave := "corvi%d" % n
	if not _insiemi.has(chiave):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Corvi.forma("volo")
		mm.instance_count = n
		for i in range(n):
			var grande: float = [0.40, 0.34, 0.37, 0.31][i]
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * grande), Vector3(0, [0.42, 0.66, 0.24, 0.84][i], 0)))
			mm.set_instance_custom_data(i, Color(i / float(n), [0.80, 0.66, 0.92, 0.58][i] / grande, [1.7, -1.9, 1.5, -2.2][i], 0.12))
		_insiemi[chiave] = mm
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _insiemi[chiave]
	if not _materie.has("corvo"):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/corvo.gdshader")
		m.set_shader_parameter("colore", Color(0.10, 0.03, 0.03))
		m.set_shader_parameter("riflesso", Color(1.0, 0.18, 0.08))
		m.set_shader_parameter("battito", 11.0)
		_materie["corvo"] = m
	mi.material_override = _materie["corvo"]
	mi.custom_aabb = AABB(Vector3(-1.2, -0.3, -1.2), Vector3(2.4, 1.6, 2.4))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = VISTA
	return mi


# ------------------------------------------------------------------ Negromante: le anime
func _anime() -> void:
	var g := _grado("negromante")
	var alto := [0.17, 0.13, 0.15, 0.27, 0.14][g] as float
	var largo := [0.16, 0.16, 0.16, 0.14, 0.235][g] as float
	var n: int = [5, 5, 11, 13][passo]
	var chiave := "fuochi%d_%d" % [g, passo]
	if not _insiemi.has(chiave):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		q.center_offset.y = 0.5
		mm.mesh = q
		mm.instance_count = n
		for i in range(n):                        # la corona: più alta dietro, bassa sulla fronte (davanti agli occhi non ci va niente)
			var a := TAU * i / n + PI
			var dietro := 0.5 - 0.5 * cos(a)
			var h: float = (0.20 + 0.055 * passo) * (0.72 + 0.45 * dietro) * (1.0 if i % 2 == 0 else 0.74)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(h * 0.58, h, h * 0.58)), Vector3(sin(a) * largo, alto + 0.02 * dietro, cos(a) * largo * 1.1 - 0.02)))
			mm.set_instance_color(i, _c1.lerp(_c2, 0.35 * float(i % 3) * 0.5))
		_insiemi[chiave] = mm
	var f := MultiMeshInstance3D.new()
	f.multimesh = _insiemi[chiave]
	if not _materie.has("fuoco"):
		_materie["fuoco"] = _materia("res://shader/fx_elmo_fuoco.gdshader")
	f.material_override = _materie["fuoco"]
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visibility_range_end = VISTA
	add_child(f)
	_segui(f)
	if passo >= 1:
		var lumi: Array = []
		for i in range(3):
			lumi.append(Comete.cometa(0.44 + 0.05 * i, 0.12 + 0.10 * i, (0.30 + 0.06 * i) * (1.0 if i % 2 == 0 else -1.0), i / 3.0, 0.24, 0.030, 0.085, Vector2(0.22 * sin(i * 2.1), 0.22 * cos(i * 2.1)), float(i % 2)))
		add_child(Comete.crea("elmo_lumi", lumi, _c1, _c2, VISTA))
	if passo >= 2:
		var n2 := 2 if passo == 2 else 4
		var teschi := []
		var scie: Array = []
		for i in range(n2):
			var r := 0.60 + 0.06 * (i % 2)
			var y := 0.30 + 0.12 * (i % 2)
			teschi.append([TAU * i / n2, r, y, 0.92 + 0.12 * (i % 2), float(i) / n2, 0.24])
			scie.append(Comete.cometa(r, y, 0.24, float(i) / n2 - 0.012, 0.16, 0.075, 0.01, Vector2.ZERO, 0.0))
		_metti(TESCHI, "s%d" % n2, teschi)
		add_child(Comete.crea("elmo_teschi%d" % n2, scie, _c1, _c2, VISTA))


# ------------------------------------------------------------------ attrezzi
func _process(dt: float) -> void:
	var preso := chi != null and is_instance_valid(chi) and chi.impegnato()
	_slancio = lerpf(_slancio, 1.0 if preso else 0.0, 1.0 - exp(-dt * (9.0 if preso else 2.0)))
	_t += dt
	for q in _pezzi:
		q.set_instance_shader_parameter(&"stato", Vector4(_t, _slancio, 0.0, 0.0))
	if _saetta > 0.0:
		_saetta -= dt
		if _saetta <= 0.0:
			_saetta = randf_range(4.5, 8.0)
			_cade_il_fulmine()


## Che grado di copricapo porta (0: un pezzo unico).
func _grado(classe: String) -> int:
	for g in range(1, 5):
		for mi: MeshInstance3D in chi.scheletro.find_children("capo_%s_ae%d__*" % [classe, g], "MeshInstance3D", true, false):
			if mi.visible:
				return g
	return 0


static func _materia(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(file)
	return m


func _segui(q: GeometryInstance3D) -> void:
	q.set_instance_shader_parameter(&"stato", Vector4(_t, 0.0, 0.0, 0.0))
	_pezzi.append(q)


## Un insieme di pezzi uguali. Ognuno: angolo, distanza, altezza (o quanto sta dietro), misura, seme, giri al secondo. `in_piedi`: il giro è verticale, dietro la testa.
func _metti(quale: int, chiave: String, pezzi: Array, in_piedi := 0.0) -> void:
	chiave = "%d%s" % [quale, chiave]
	if not _insiemi.has(chiave):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _forma(quale)
		mm.instance_count = pezzi.size()
		for i in range(pezzi.size()):
			var q: Array = pezzi[i]
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(float(q[0]), float(q[1]), float(q[2]), float(q[4])))
			mm.set_instance_color(i, Color(float(q[3]) * 0.5, 0.5 + float(q[5]) * 0.5, in_piedi))
		_insiemi[chiave] = mm
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _insiemi[chiave]
	var km := "pezzi%d" % quale
	if not _materie.has(km):
		var m := _materia("res://shader/fx_elmo.gdshader")
		m.set_shader_parameter("quale", quale)
		m.set_shader_parameter("giri", {LAME: 0.42, TESCHI: 0.24}.get(quale, 0.0))
		_materie[km] = m
	mi.material_override = _materie[km]
	mi.custom_aabb = AABB(Vector3(-1.0, -0.6, -1.0), Vector3(2.0, 1.8, 2.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = VISTA
	mi.set_instance_shader_parameter(&"colore", _c1)
	mi.set_instance_shader_parameter(&"colore2", _c2)
	add_child(mi)
	_segui(mi)


static func _forma(quale: int) -> Mesh:
	if not _forme.has(quale):
		match quale:
			TAMBURI: _forme[quale] = _tamburo()
			LAME: _forme[quale] = _lama()
			FALCI: _forme[quale] = _mezzaluna(0.150, 0.046, 0.011, 176.0, 14)
			TESCHI: _forme[quale] = SegnoPassi._senza_colori(preload("res://script/forme_armi.gd").osso_mesh("teschio_urlo"))
	return _forme[quale]


## Un tamburo largo 1 di raggio: la botte laccata, le due pelli, i chiodi in rilievo sull'orlo. L'asse è z.
static func _tamburo() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var giri := 22
	var profilo := [Vector2(0.0, 0.50), Vector2(0.80, 0.50), Vector2(0.90, 0.46), Vector2(0.90, 0.38), Vector2(0.97, 0.22), Vector2(1.0, 0.0), Vector2(0.97, -0.22), Vector2(0.90, -0.38), Vector2(0.90, -0.46), Vector2(0.80, -0.50), Vector2(0.0, -0.50)]
	for r in range(profilo.size() - 1):
		st.set_smooth_group(0 if r in [3, 4, 5, 6] else r + 1)
		for k in range(giri):
			var p := []
			for v: Array in [[r, k], [r, k + 1], [r + 1, k + 1], [r + 1, k]]:
				var a := TAU * int(v[1]) / giri
				var q: Vector2 = profilo[v[0]]
				p.append(Vector3(sin(a) * q.x, cos(a) * q.x, q.y))
			for i in ([0, 2, 1, 0, 3, 2] if r > 0 else [0, 3, 2]) if r < profilo.size() - 2 else [0, 2, 1]:
				st.add_vertex(p[i])
	st.generate_normals()
	return st.commit()


## Una lama da lancio lunga 0,2, la punta verso +z: foglia a quattro facce, il codolo fasciato, l'anello.
static func _lama() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var righe := [[0.120, 0.0, 0.0], [0.030, 0.024, 0.0075], [-0.012, 0.0075, 0.0055], [-0.070, 0.0062, 0.0055]]      # z, mezza larghezza, mezzo spessore
	for r in range(righe.size() - 1):
		for k in range(4):
			var p := []
			for v: Array in [[r, k], [r, k + 1], [r + 1, k + 1], [r + 1, k]]:
				var a := TAU * int(v[1]) / 4.0
				p.append(Vector3(cos(a) * float(righe[v[0]][1]), sin(a) * float(righe[v[0]][2]), righe[v[0]][0]))
			for i in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(p[i])
	for k in range(10):                           # l'anello
		for j in range(4):
			var p := []
			for v: Array in [[k, j], [k + 1, j], [k + 1, j + 1], [k, j + 1]]:
				var a := TAU * int(v[0]) / 10.0
				var b := TAU * int(v[1]) / 4.0
				var r := 0.0165 + 0.0042 * cos(b)
				p.append(Vector3(cos(a) * r, sin(b) * 0.0042, -0.086 + sin(a) * r))
			for i in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(p[i])
	st.generate_normals()
	return st.commit()


## Una mezzaluna nel piano xy, il dorso in giù: raggio di mezzo, quanto è larga, mezzo spessore, quanti gradi abbraccia. Il filo sta sul lato di dentro.
static func _mezzaluna(raggio: float, larga: float, spessa: float, gradi: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var punto := func(i: int, k: int) -> Vector3:
		var t := i / float(n)
		var a := deg_to_rad(-90.0 + (t - 0.5) * gradi)
		var w := larga * pow(sin(PI * clampf(t, 0.002, 0.998)), 0.85)
		var s := spessa * pow(sin(PI * clampf(t, 0.002, 0.998)), 0.6)
		var giro: Array = [[-0.5, 0.0], [0.16, 1.0], [0.42, 0.75], [0.5, 0.0], [0.42, -0.75], [0.16, -1.0]][k % 6]
		var r := raggio + w * float(giro[0])
		return Vector3(cos(a) * r, sin(a) * r, s * float(giro[1]))
	for i in range(n):
		for k in range(6):
			var p := [punto.call(i, k), punto.call(i + 1, k), punto.call(i + 1, k + 1), punto.call(i, k + 1)]
			for v: Array in [[0, 0.0], [1, 0.0], [2, 1.0], [0, 0.0], [2, 1.0], [3, 1.0]]:
				st.set_uv(Vector2((i + (1.0 if int(v[0]) in [1, 2] else 0.0)) / n, absf([0.0, 0.66, 0.92, 1.0, 0.92, 0.66][(k + int(v[1])) % 6])))
				st.add_vertex(p[v[0]])
	st.generate_normals()
	return st.commit()


## Il cerchio di ferro che tiene insieme i tamburi.
func _arco(raggio: float, mezzo: float, dietro: float) -> MeshInstance3D:
	var chiave := "arco%.2f" % mezzo
	if not _anelli.has(chiave):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 26
		for i in range(n):
			for k in range(5):
				var p := []
				for v: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
					var t := float(v[0]) / n
					var a := lerpf(-mezzo, mezzo, t)
					var b := TAU * int(v[1]) / 5.0
					var g := 0.0085 * (0.25 + 0.75 * minf(1.0, minf(t, 1.0 - t) * 9.0))
					p.append(Vector3(sin(a) * (raggio + cos(b) * g), 0.10 + cos(a) * (raggio + cos(b) * g), dietro + sin(b) * g))
				for j in [0, 2, 1, 0, 3, 2]:
					st.add_vertex(p[j])
		st.generate_normals()
		_anelli[chiave] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _anelli[chiave]
	if not _materie.has("arco"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.10, 0.10, 0.12)
		m.metallic = 0.7
		m.roughness = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_materie["arco"] = m
	mi.material_override = _materie["arco"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = VISTA
	return mi
