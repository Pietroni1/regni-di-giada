class_name SegnoPassi
extends MultiMeshInstance3D
## Che cosa gira attorno alle caviglie di chi porta un'armatura dal +12 in su (o Leggendaria): oggetti veri, uno per classe, al posto del vecchio cerchio disegnato per terra.
##   fulmine (Lama)     punte di spada spezzate, dritte con la punta in giù, che fanno la guardia
##   ombra              gocce d'ombra che si gonfiano da terra e cadono all'insù (niente segni a terra: solo fumo e gocce, richiesta dell'autore)
##   sangue (Mietitore) i teschi di chi ha già mietuto, infilati uno dopo l'altro, con la brace negli occhi
##   ossa (Negromante)  le mani dei sepolti, che spuntano da terra attorno a lui, si chiudono e tornano giù
##   fiamma             una collana di grani che ondeggia, con la brace nella scanalatura
##   astrale            le otto lune: mentre girano crescono e calano
## Restano un po' indietro quando si corre e si allargano quando si colpisce. Un disegno per figura: i movimenti li fa lo shader (segno_passi.gdshader).

const STILI := ["fulmine", "ombra", "fiamma", "astrale", "sangue", "ossa"]
const VISTA := 48.0

static var _insiemi := {}
static var _materie := {}

var chi: Personaggio
var _t := 0.0
var _slancio := 0.0
var _dietro := Vector2.ZERO
var _dove := Vector3.INF


static func crea(stile: String, c1: Color, c2: Color, passo: int) -> SegnoPassi:
	var quale := STILI.find(stile)
	if quale < 0:
		return null
	var s := SegnoPassi.new()
	s.name = "SegnoPassi"
	s.multimesh = _insieme(quale, passo >= 3)
	if not _materie.has(quale):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/segno_passi.gdshader")
		m.set_shader_parameter("quale", quale)
		_materie[quale] = m
	s.material_override = _materie[quale]
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# i pezzi stanno dove li mette lo shader: la scatola va detta
	s.custom_aabb = AABB(Vector3(-1.7, -0.1, -1.7), Vector3(3.4, 1.4, 3.4))
	s.visibility_range_end = VISTA
	s._t = randf() * 60.0
	s.set_instance_shader_parameter(&"colore", c1)
	s.set_instance_shader_parameter(&"colore2", c2)
	s.set_instance_shader_parameter(&"stato", Vector4(s._t, 0.0, 0.0, 0.0))
	return s


func _process(dt: float) -> void:
	var p := global_position
	if _dove == Vector3.INF or p.distance_squared_to(_dove) > 9.0:      # appena nato, o arrivato da un'altra parte
		_dove = p
	var v := global_basis.inverse() * (p - _dove) / maxf(dt, 0.001)
	_dove = p
	_dietro = _dietro.lerp((Vector2(v.x, v.z) * -0.085).limit_length(0.62), 1.0 - exp(-dt * 6.0))
	var preso := chi != null and is_instance_valid(chi) and chi.impegnato()
	_slancio = lerpf(_slancio, 1.0 if preso else 0.0, 1.0 - exp(-dt * (9.0 if preso else 2.5)))
	_t += dt * (1.0 + 2.6 * _slancio + 0.5 * _dietro.length())
	set_instance_shader_parameter(&"stato", Vector4(_t, _slancio, _dietro.x, _dietro.y))


## I pezzi di un giro: in `custom` angolo, altezza, distanza e seme; nel colore misura, che pezzo è (0-1) e velocità del giro.
static func _insieme(quale: int, pieno: bool) -> MultiMesh:
	var chiave := quale * 2 + int(pieno)
	if _insiemi.has(chiave):
		return _insiemi[chiave]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var pezzi: Array = []        # [angolo, altezza, distanza, misura, che pezzo, velocità]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + chiave
	match quale:
		0:
			mm.mesh = _punta()
			var n := 10 if pieno else 8
			for i in range(n):
				var grande := i % 3 == 0
				pezzi.append([(i + rng.randf_range(-0.12, 0.12)) / n, rng.randf_range(0.04, 0.10), 0.90, rng.randf_range(0.42, 0.50) if grande else rng.randf_range(0.27, 0.34), rng.randf(), 0.32])
			if pieno:                          # in mezzo, al contrario, le schegge piccole
				for i in range(8):
					pezzi.append([i / 8.0, rng.randf_range(0.12, 0.42), 0.68, rng.randf_range(0.11, 0.17), rng.randf(), -0.55])
		1:
			mm.mesh = _palla(16, 11)
			for i in range(20 if pieno else 13):
				pezzi.append([rng.randf(), rng.randf_range(0.55, 1.15), rng.randf_range(0.42, 1.02), rng.randf_range(0.045, 0.085) * (1.25 if i % 5 == 0 else 1.0), rng.randf(), rng.randf_range(0.26, 0.42)])
		2:
			mm.mesh = _palla(18, 10)
			var n := 30
			for i in range(n):
				var grande := i % (5 if pieno else 10) == 0
				pezzi.append([float(i) / n, 0.0, 0.88, 0.086 if grande else 0.060, 1.0 if grande else 0.0, 0.30])
		3:
			mm.mesh = _palla(24, 14)
			var misure := [0.125, 0.085, 0.100, 0.078, 0.110, 0.082, 0.095, 0.075]
			for i in range(8):
				pezzi.append([i / 8.0, 0.0, 0.94, float(misure[i]) * (1.12 if pieno else 1.0), rng.randf(), 0.27])
			if pieno:                          # e un giro di lune piccole più in alto, al contrario
				for i in range(9):
					pezzi.append([i / 9.0, 0.34, 0.74, rng.randf_range(0.026, 0.046), rng.randf(), -0.42])
		4:
			mm.mesh = _senza_colori(preload("res://script/forme_armi.gd").osso_mesh("teschio_rado"))
			var n := 11 if pieno else 8
			for i in range(n):
				var grande := i % (4 if pieno else 8) == 0
				pezzi.append([float(i) / n, 0.0, 0.92, 1.25 if grande else 0.92, 1.0 if grande else 0.0, 0.26])
		5:
			mm.mesh = _senza_colori(preload("res://script/forme_armi.gd").osso_mesh("mano"))
			for i in range(13 if pieno else 9):
				pezzi.append([rng.randf(), rng.randf_range(0.8, 1.2), rng.randf_range(0.62, 1.12), rng.randf_range(1.5, 2.1), rng.randf(), rng.randf_range(0.10, 0.17)])
	mm.instance_count = pezzi.size()
	for i in range(pezzi.size()):
		var q: Array = pezzi[i]
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(float(q[0]), float(q[1]), float(q[2]), rng.randf()))
		mm.set_instance_color(i, Color(float(q[3]), float(q[4]), float(q[5])))
	_insiemi[chiave] = mm
	return mm


## In un MultiMesh il colore del vertice si moltiplica per quello del pezzo, dove qui stanno le misure: le forme scolpite vanno spogliate dei loro.
static func _senza_colori(di: Mesh) -> ArrayMesh:
	var v := di.surface_get_arrays(0)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_INDEX]:
		a[k] = v[k]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


static func _palla(attorno: int, giri: int) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = attorno
	m.rings = giri
	return m


## Una punta di spada spezzata, lunga 1: la punta in giù (y = 0), la rottura in cima. In UV.x da un filo all'altro (-1..1), in UV.y l'altezza (2 = la rottura).
static func _punta() -> ArrayMesh:
	var righe := [[0.0, 0.02], [0.10, 0.36], [0.24, 0.72], [0.42, 0.93], [0.70, 1.0], [1.0, 1.05]]
	# mezzo giro della lama: filo, spalla, sguscio, sguscio, spalla, filo
	var taglio := [Vector2(1, 0), Vector2(0.56, 1), Vector2(0.20, 0.45), Vector2(-0.20, 0.45), Vector2(-0.56, 1), Vector2(-1, 0), Vector2(-0.56, -1), Vector2(-0.20, -0.45), Vector2(0.20, -0.45), Vector2(0.56, -1)]
	var rotta := [-0.20, 0.02, -0.07, 0.10, 0.03, -0.02, 0.04, 0.09, -0.05, 0.0]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var punto := func(r: int, k: int) -> Vector3:
		var t: Vector2 = taglio[k % 10]
		var y: float = righe[r][0]
		var w: float = righe[r][1]
		if r == righe.size() - 1:
			y += float(rotta[k % 10])
		return Vector3(t.x * w * 0.165, y, t.y * 0.034 * minf(1.0, 0.25 + w))
	var metti := func(p: Vector3, r: int, k: int, cima: bool) -> void:
		st.set_uv(Vector2((taglio[k % 10] as Vector2).x, 2.0 if cima else float(righe[r][0])))
		st.add_vertex(p)
	for r in range(righe.size() - 1):
		for k in range(10):
			var a: Vector3 = punto.call(r, k)
			var b: Vector3 = punto.call(r, k + 1)
			var c: Vector3 = punto.call(r + 1, k + 1)
			var d: Vector3 = punto.call(r + 1, k)
			for v: Array in [[a, r, k], [b, r, k + 1], [c, r + 1, k + 1], [a, r, k], [c, r + 1, k + 1], [d, r + 1, k]]:
				metti.call(v[0], v[1], v[2], false)
	var su := righe.size() - 1
	for k in range(10):
		metti.call(Vector3(0.0, 0.97, 0.0), su, k, true)
		metti.call(punto.call(su, k + 1), su, k + 1, true)
		metti.call(punto.call(su, k), su, k, true)
	st.generate_normals()
	return st.commit()
