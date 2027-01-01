class_name AliLampo
extends Node3D
## Il lampo della Via è acceso (mano.gd): due ali fatte con la cosa di chi gioca si aprono ai lati delle spalle, e restano finché non si preme il tasto. Lo incorniciano, non gli coprono la
## schiena: stanno sempre di qua e di là per chi guarda, da qualunque parte lo si guardi. Quando il tasto si preme, le dieci figure partono e si piantano dove arriva il colpo.
##   fulmine folgori coi rami · montagna cunei di roccia · pugnali lame da lancio · arco frecce · messe lame di falce · salasso gocce tirate in un filo · ossario costole · trapasso teschi con la loro anima dietro
## Nascono dalle scapole come le penne di un'ala, corte in basso e lunghe in alto, e un lato non è la copia dell'altro. Ferro, osso, roccia e legno hanno la loro pelle dipinta: la brace sta solo sul filo.

const SH := preload("res://shader/fx_ali.gdshader")
enum { CORPO, FOLGORE, ANIMA, SANGUE }
const PIETRA := 0
const OSSO := 2
const FERRO := 4
const LEGNO := 5
const TELA := 7
const FORME := {
	"fulmine": {"che": FOLGORE, "c": Color(0.24, 0.43, 0.66), "misura": 1.0, "larga": 0.072},
	"montagna": {"c": Color(1.0, 0.44, 0.10), "corpo": Color(0.46, 0.40, 0.33), "misura": 0.90, "vene": 1.0},
	"pugnali": {"c": Color(0.49, 0.21, 0.66), "corpo": Color(0.40, 0.40, 0.44), "misura": 0.84},
	"arco": {"c": Color(1.0, 0.62, 0.18), "corpo": Color(0.52, 0.50, 0.46), "misura": 1.02},
	"messe": {"c": Color(1.0, 0.16, 0.08), "corpo": Color(0.40, 0.39, 0.40), "misura": 0.96},
	"salasso": {"che": SANGUE, "c": Color(0.95, 0.04, 0.05), "corpo": Color(0.45, 0.03, 0.03), "misura": 0.92, "larga": 0.125},
	"ossario": {"c": Color(0.32, 0.66, 0.21), "corpo": Color(0.95, 0.87, 0.68), "misura": 0.96},
	"trapasso": {"che": ANIMA, "c": Color(0.30, 0.66, 0.22), "corpo": Color(0.92, 0.83, 0.64), "misura": 0.92, "larga": 0.200},
}
## Dove nasce ogni figura (metri di lato e in su dalle spalle), da che parte guarda (gradi da orizzontale in su), quanto è lunga: cinque a destra e cinque a sinistra, dal basso in alto.
const POSA := [
	Vector4(0.27, -0.20, -47.0, 0.62), Vector4(0.33, -0.06, -19.0, 0.80), Vector4(0.39, 0.08, 8.0, 0.96), Vector4(0.42, 0.22, 34.0, 1.14), Vector4(0.40, 0.35, 63.0, 1.02),
	Vector4(0.28, -0.17, -40.0, 0.68), Vector4(0.34, -0.05, -14.0, 0.74), Vector4(0.38, 0.10, 15.0, 1.02), Vector4(0.43, 0.21, 38.0, 1.06), Vector4(0.38, 0.36, 69.0, 1.10),
]

var gioco
var _lati: Array[MeshInstance3D] = []
var _via := ""
var _q := 0.0                             # quanto sono aperte
var _su := false
var _t := 0.0

static var _mesh := {}
static var _mat := {}


func _init() -> void:
	top_level = true
	visible = false
	for i in range(2):
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale.x = -1.0 if i == 0 else 1.0
		mi.set_instance_shader_parameter(&"di_la", 1.0 if i == 0 else 0.0)
		mi.extra_cull_margin = 2.0
		add_child(mi)
		_lati.append(mi)


func accendi(su: bool, via: String) -> void:
	_su = su and FORME.has(via)
	if not _su:
		return
	_t = 0.0
	visible = true
	if via != _via:
		_via = via
		for mi in _lati:
			mi.mesh = figure(via, 5)
			mi.material_override = materiale(via)
	if gioco != null and gioco.me != null:
		for l: float in [-1.0, 1.0]:
			gioco.fx.bagliore(gioco.me.petto() + _di_lato() * l * 0.9 + Vector3(0, 0.3, 0), Mano.tinta(via), 1.5, 0.3)


## Il tasto è stato premuto: le figure lasciano le spalle di `s` e in `fra` secondi sono dove arriva il colpo (`d`, o il punto davanti a sé).
static func parte(fx: Effetti, s: Entita, d: Entita, via: String, fra: float) -> void:
	if not FORME.has(via) or s == null:
		return
	var cam := fx.get_viewport().get_camera_3d()
	var x := cam.global_basis.x if cam != null else Vector3.RIGHT
	x = Vector3(x.x, 0, x.z).normalized()
	var casa := s.global_position + Vector3(0, s.alta() * 0.62, 0)
	var meta := d.petto() if d != null and d != s else s.petto() + Vector3(sin(s.r), 0, cos(s.r)) * 2.0
	for i in range(10):
		var lato := 1.0 if i < 5 else -1.0
		var q: Vector4 = POSA[i]
		var th := deg_to_rad(q.z)
		var fuori := x * lato * cos(th) + Vector3(0, sin(th), 0)
		var da := casa + x * lato * q.x + Vector3(0, q.y, 0) + fuori * float(FORME[via].misura) * q.w * 0.5
		var mi := MeshInstance3D.new()
		mi.mesh = figure(via, 1)
		mi.material_override = materiale(via, true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(mi)
		mi.set_instance_shader_parameter(&"di_la", 1.0 if i >= 5 else 0.0)
		mi.global_transform = Transform3D(Tecniche.base(fuori), da)
		var storta := randf() * 0.35
		var suo: WeakRef = weakref(d)          # (può sparire durante il volo: una funzione che tiene il nodo si lamenterebbe a ogni fotogramma)
		var tw := mi.create_tween()
		tw.tween_interval(0.012 * (i % 5) + 0.001)
		tw.tween_method(func(u: float) -> void:
			var lui := suo.get_ref() as Entita
			var fin := lui.petto() if is_instance_valid(lui) and lui != s and lui.is_inside_tree() else meta
			var largo := da + fuori * 1.1
			var p := da.lerp(largo, u).lerp(largo.lerp(fin, u), u)
			var v := lerp(largo - da, fin - largo, u) as Vector3
			mi.global_transform = Transform3D(Tecniche.base(v if v.length() > 0.01 else fuori).rotated(v.normalized() if v.length() > 0.01 else Vector3.UP, storta * u), p), 0.0, 1.0, maxf(0.12, fra)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(func() -> void:
			if i % 3 == 0:
				fx.bagliore(mi.global_position, Mano.tinta(via, i % 2 == 0), 1.5, 0.15)
				fx.scintille(mi.global_position, Mano.tinta(via, true), 6, 6.0, 0.34, -9.0, 0.14)
			mi.queue_free())


func _di_lato() -> Vector3:
	var x: Vector3 = gioco.cam.global_basis.x if gioco != null and gioco.cam != null else Vector3.RIGHT
	return Vector3(x.x, 0, x.z).normalized()


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_q = move_toward(_q, 1.0 if _su else 0.0, dt * (5.5 if _su else 14.0))
	if (_q <= 0.0 and not _su) or gioco == null or gioco.me == null:
		visible = false
		return
	var x := _di_lato()
	var me: Entita = gioco.me
	global_transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), me.global_position + Vector3(0, me.alta() * 0.62, 0))
	# le figure escono una dopo l'altra, dal basso in su, e passano un poco la misura; poi battono piano
	var n := PackedFloat32Array([0, 0, 0, 0, 0])
	for i in range(5):
		var t := _t * 4.2 - i * 0.22
		var e := 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)
		n[i] = (e + 0.45 * maxf(0.0, sin(clampf(t, 0.0, 1.6) / 1.6 * PI)) * (1.0 - clampf(t - 0.9, 0.0, 1.0))) * _q
	for mi in _lati:
		mi.set_instance_shader_parameter(&"nati", Vector4(n[0], n[1], n[2], n[3]))
		mi.set_instance_shader_parameter(&"quinta", n[4])
		mi.set_instance_shader_parameter(&"batte", 0.5 + 0.5 * sin(_t * 6.0))


# ====================================================================== le figure
static func materiale(via: String, vola := false) -> ShaderMaterial:
	var k := via + ("/vola" if vola else "")
	if not _mat.has(k):
		var f: Dictionary = FORME[via]
		var m := ShaderMaterial.new()
		m.shader = SH
		m.set_shader_parameter("colore", f.c)
		m.set_shader_parameter("vola", 1.0 if vola else 0.0)
		m.set_shader_parameter("posa", POSA.map(func(q: Vector4) -> Vector4: return Vector4(q.x, q.y, deg_to_rad(q.z), q.w)))
		for q: String in ["che", "corpo", "misura", "larga", "vene"]:
			if f.has(q):
				m.set_shader_parameter(q, f[q])
		_mat[k] = m
	return _mat[k]


## `copie` copie della figura, lunghe 1 lungo +Y (la punta fuori). Colore dei vertici: r = quale delle cinque, g = quanto scotta, b = quanto è sporca, a = la sua pelle; UV e UV2: vedi lo shader.
static func figure(via: String, copie: int) -> ArrayMesh:
	var chi := "%s/%d" % [via, copie]
	if _mesh.has(chi):
		return _mesh[chi]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var che := int((FORME[via] as Dictionary).get("che", CORPO))
	var tri: Array = []          # [vertice, scotta, sporca, pelle, uv] a tre a tre
	if che == CORPO:
		match via:
			"montagna": tri = _cuneo()
			"arco": tri = _freccia()
			"pugnali": tri = _lancio()
			"ossario": tri = _spina([Vector3(-0.22, -0.5, 0), Vector3(-0.13, -0.43, 0.005), Vector3(0.0, -0.30, 0.01), Vector3(0.09, -0.08, 0.02), Vector3(0.11, 0.14, 0.01), Vector3(0.03, 0.35, 0), Vector3(-0.11, 0.5, 0)], [0.062, 0.086, 0.066, 0.062, 0.056, 0.038, 0.0], 0.72, 0.22, 0.60, 7, OSSO)
			_: tri = _falce()
	for i in range(copie):
		if che == CORPO:
			for k in range(0, tri.size(), 3):
				var n := ((tri[k + 1][0] - tri[k][0]) as Vector3).cross(tri[k + 2][0] - tri[k][0]).normalized()
				for v: Array in [tri[k], tri[k + 1], tri[k + 2]]:
					st.set_color(Color(float(i) / 8.0, v[1], v[2], float(v[3]) / 8.0))
					st.set_uv(v[4])
					st.set_normal(-n)
					st.add_vertex(v[0])
		else:
			_nastro(st, i, 0, 22 if che == FOLGORE else 1)
			if che == FOLGORE:
				_nastro(st, i, 1, 9)
				_nastro(st, i, 2, 9)
			elif che == ANIMA:
				_teschio(st, i)
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-2.5, -2.5, -2.5), Vector3(5, 5, 5))
	_mesh[chi] = m
	return m


## Un nastro che lo shader piega e volta verso chi guarda: UV.x da un orlo all'altro, UV.y dalla radice alla punta.
static func _nastro(st: SurfaceTool, quale: int, ramo: int, passi: int) -> void:
	st.set_color(Color(float(quale) / 8.0, 0, 0, 0))
	st.set_uv2(Vector2(ramo, 0))
	st.set_normal(Vector3.BACK)
	for k in range(passi):
		for v: Vector2 in [Vector2(-1, k), Vector2(1, k), Vector2(-1, k + 1), Vector2(1, k), Vector2(1, k + 1), Vector2(-1, k + 1)]:
			st.set_uv(Vector2(v.x, v.y / passi))
			st.add_vertex(Vector3(v.x * 0.1, v.y / passi - 0.5, 0))


## Una lama che segue dei punti: sezione a rombo (o a `lati` lati), larga quanto dicono i raggi, sottile `piatta` volte. `scotta` = quanto arde il filo, `radice` = quanto è sporca in fondo.
static func _spina(punti: Array, raggi: Array, piatta: float, scotta: float, radice: float, lati := 4, pelle := FERRO, un_filo := false) -> Array:
	var tri: Array = []
	var giro := func(k: int, j: int) -> Array:
		var g := TAU * j / float(lati)
		var u := k / float(punti.size() - 1)
		var filo := scotta if j % lati == 0 or (not un_filo and j % (lati / 2) == 0) else 0.0
		var q := (punti[k] as Vector3) + Vector3(cos(g), 0, sin(g) * piatta) * float(raggi[k])
		return [q, maxf(filo, scotta * smoothstep(0.78, 1.0, u)), radice * (1.0 - u), pelle, Vector2(q.x + q.z * 0.5, q.y)]
	for k in range(punti.size() - 1):
		for j in range(lati):
			var j2 := (j + 1) % lati
			if float(raggi[k]) > 0.0:
				tri.append_array([giro.call(k, j), giro.call(k, j2), giro.call(k + 1, j)])
			if float(raggi[k + 1]) > 0.0:
				tri.append_array([giro.call(k, j2), giro.call(k + 1, j2), giro.call(k + 1, j)])
	return tri


## Un cuneo di roccia, storto: due giri di spigoli, la punta fuori, e una scheggia che gli è rimasta attaccata di lato. Le vene roventi le fa lo shader.
static func _cuneo() -> Array:
	var tri := _scheggia(Vector3.ZERO, 1.0, 0.0)
	tri.append_array(_scheggia(Vector3(0.115, -0.17, 0.03), 0.52, -0.42))
	return tri


static func _scheggia(dove: Vector3, misura: float, china: float) -> Array:
	var sotto: Array = []
	var sopra: Array = []
	var b := Basis(Vector3.BACK, china)
	var punto := func(v: Vector3, scotta: float, sporca: float) -> Array:
		var q := dove + b * (v * misura)
		return [q, scotta, sporca, PIETRA, Vector2(q.x + q.z * 0.6, q.y)]
	for j in range(7):
		var g := TAU * j / 7.0 + 0.3
		var r := 0.185 * [1.0, 0.70, 1.18, 0.84, 1.02, 0.66, 0.92][j] as float
		sotto.append(punto.call(Vector3(cos(g) * r, -0.16 + 0.08 * [0.3, -1.0, 0.7, -0.4, 1.0, 0.0, -0.7][j], sin(g) * r * 0.80), 0.0, 0.45))
		var r2 := 0.115 * [0.8, 1.15, 0.62, 1.05, 0.72, 1.0, 0.85][j] as float
		sopra.append(punto.call(Vector3(cos(g + 0.35) * r2 + 0.03, 0.17 + 0.07 * [1.0, -0.4, 0.5, -1.0, 0.2, 0.8, -0.6][j], sin(g + 0.35) * r2), 0.0, 0.1))
	var tri: Array = []
	var cima: Array = punto.call(Vector3(0.07, 0.5, -0.03), 0.30, 0.0)
	var fondo: Array = punto.call(Vector3(-0.03, -0.48, 0.02), 0.55, 0.6)
	for j in range(7):
		var k := (j + 1) % 7
		tri.append_array([sopra[j], cima, sopra[k]])
		tri.append_array([sotto[j], sopra[j], sopra[k]])
		tri.append_array([sotto[j], sopra[k], sotto[k]])
		tri.append_array([sotto[k], fondo, sotto[j]])
	return tri


## Il teschio in punta a un'anima, la nuca in fuori: guarda indietro, verso chi gioca. (Una faccia dipinta nella fiamma, da dove si gioca, era un occhio di pavone.)
static func _teschio(st: SurfaceTool, quale: int) -> void:
	var m: Mesh = (preload("res://script/forme_armi.gd") as GDScript).osso_mesh("teschio_rado")
	var v := m.surface_get_arrays(0)
	var punti: PackedVector3Array = v[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = v[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = v[Mesh.ARRAY_COLOR]
	var scatola := m.get_aabb()
	var c := scatola.get_center()
	st.set_uv2(Vector2(3, 0))
	for i: int in v[Mesh.ARRAY_INDEX]:
		var p := (punti[i] - c) * (0.32 / scatola.size.y)
		var q := col[i] if i < col.size() else Color(0.7, 1, 0.5)
		st.set_color(Color(quale / 8.0, 1.0 - smoothstep(0.2, 0.6, q.g), clampf(0.95 - q.r, 0.0, 1.0), OSSO / 8.0))
		st.set_uv(Vector2(p.x + p.z * 0.7, p.y + p.z * 0.35))
		st.set_normal(nor[i])
		st.add_vertex(p + Vector3(0, 0.34, 0))


## Una freccia: l'asta di legno, la punta di ferro coi barbigli, la legatura, tre penne barrate strappate in fondo.
static func _freccia() -> Array:
	var tri := _spina([Vector3(0, -0.47, 0), Vector3(0.006, -0.1, 0), Vector3(0, 0.30, 0)], [0.022, 0.025, 0.021], 1.0, 0.0, 0.40, 5, LEGNO)
	tri.append_array(_spina([Vector3(0, 0.27, 0), Vector3(0, 0.33, 0)], [0.032, 0.029], 1.0, 0.0, 0.7, 5, OSSO))
	tri.append_array(_spina([Vector3(0, 0.24, 0), Vector3(0, 0.315, 0), Vector3(0, 0.345, 0), Vector3(0, 0.5, 0)], [0.094, 0.082, 0.056, 0.0], 0.30, 1.0, 0.10))
	for k in range(3):
		var r := Basis(Vector3.UP, TAU * k / 3.0 + 0.5)
		var p := [Vector3(0.015, -0.16, 0), Vector3(0.078, -0.215, 0), Vector3(0.122, -0.31, 0), Vector3(0.102, -0.355, 0), Vector3(0.132, -0.40, 0), Vector3(0.108, -0.50, 0), Vector3(0.015, -0.455, 0)]
		for i in range(1, p.size() - 1):
			for v: Vector3 in [p[0], p[i], p[i + 1]]:
				tri.append([r * v, 0.0, 0.25, TELA, Vector2(v.x, v.y)])
	return tri


## Una lama da lancio: l'anello in fondo, il manico fasciato, la foglia di ferro.
static func _lancio() -> Array:
	var tri := _spina([Vector3(0, -0.14, 0), Vector3(0, -0.08, 0), Vector3(0.0, 0.02, 0), Vector3(-0.006, 0.22, 0), Vector3(-0.03, 0.5, 0)], [0.030, 0.088, 0.100, 0.066, 0.0], 0.26, 0.90, 0.10)
	tri.append_array(_spina([Vector3(0, -0.37, 0), Vector3(0, -0.30, 0), Vector3(0, -0.20, 0), Vector3(0, -0.12, 0)], [0.026, 0.034, 0.032, 0.038], 0.9, 0.0, 0.85, 6, TELA))
	for k in range(8):                        # l'anello
		var a := TAU * k / 8.0
		var b := TAU * (k + 1) / 8.0
		var c := Vector3(0, -0.43, 0)
		var q := [c + Vector3(cos(a), sin(a), 0) * 0.072, c + Vector3(cos(b), sin(b), 0) * 0.072, c + Vector3(cos(b), sin(b), 0) * 0.042, c + Vector3(cos(a), sin(a), 0) * 0.042]
		for z: float in [0.014, -0.014]:
			for i: int in [0, 1, 2, 0, 2, 3]:
				var v: Vector3 = (q[i] as Vector3) + Vector3(0, 0, z)
				tri.append([v, 0.0, 0.4, FERRO, Vector2(v.x, v.y)])
	return tri


## La lama di una falce, col codolo e la ghiera: curva, il filo dalla parte di dentro.
static func _falce() -> Array:
	var tri := _spina([Vector3(-0.28, -0.40, 0), Vector3(-0.10, -0.42, 0), Vector3(0.08, -0.33, 0), Vector3(0.19, -0.15, 0), Vector3(0.22, 0.06, 0), Vector3(0.14, 0.30, 0), Vector3(-0.06, 0.5, 0)], [0.030, 0.078, 0.098, 0.100, 0.084, 0.052, 0.0], 0.17, 0.95, 0.20)
	tri.append_array(_spina([Vector3(-0.34, -0.46, 0), Vector3(-0.27, -0.33, 0)], [0.030, 0.034], 1.0, 0.0, 0.7, 6, LEGNO))
	return tri
