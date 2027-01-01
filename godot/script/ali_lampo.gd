class_name AliLampo
extends Node3D
## Il lampo della Via è acceso (mano.gd): due ali fatte con la cosa di chi gioca si aprono ai lati delle spalle, e restano finché non si preme il tasto. Lo incorniciano, non gli coprono la
## schiena: stanno sempre di qua e di là per chi guarda, da qualunque parte lo si guardi. Quando il tasto si preme, le dieci figure partono e si piantano dove arriva il colpo.
##   fulmine saette · montagna cunei di roccia · pugnali zanne · arco frecce · messe lame di falce · salasso gocce · ossario costole · trapasso anime

const SH := preload("res://shader/ali_lampo.gdshader")
const FORME := {
	"fulmine": {"c": Color(0.17, 0.37, 0.66), "cuore": Color(0.62, 0.75, 0.80), "scuro": Color(0.15, 0.22, 0.66), "misura": 0.74, "trema": 0.13, "forza": 1.25},
	"montagna": {"c": Color(0.50, 0.40, 0.31), "cuore": Color(1.0, 0.50, 0.08), "scuro": Color(0.10, 0.075, 0.06), "misura": 0.76, "vene": 1.0},
	"pugnali": {"c": Color(0.41, 0.15, 0.66), "cuore": Color(0.62, 0.47, 0.66), "scuro": Color(0.10, 0.01, 0.20), "misura": 0.72},
	"arco": {"c": Color(0.86, 0.58, 0.20), "cuore": Color(1.0, 0.90, 0.56), "scuro": Color(0.30, 0.15, 0.05), "misura": 0.88},
	"messe": {"c": Color(0.62, 0.05, 0.04), "cuore": Color(1.0, 0.48, 0.24), "scuro": Color(0.09, 0.02, 0.03), "misura": 0.84},
	"salasso": {"c": Color(0.78, 0.01, 0.03), "cuore": Color(1.0, 0.50, 0.42), "scuro": Color(0.20, 0.0, 0.01), "misura": 0.62, "forza": 1.2},
	"ossario": {"c": Color(0.86, 0.78, 0.60), "cuore": Color(0.44, 0.66, 0.28), "scuro": Color(0.26, 0.20, 0.13), "misura": 0.82},
	"trapasso": {"c": Color(0.20, 0.66, 0.46), "cuore": Color(0.68, 0.80, 0.75), "scuro": Color(0.02, 0.28, 0.22), "misura": 0.66, "fiamma": 0.15, "forza": 1.2},
}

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
		var lato := -1.0 if i < 5 else 1.0
		var th := deg_to_rad(lerpf(-22.0, 76.0, (i % 5) * 0.25))
		var fuori := x * lato * cos(th) + Vector3(0, sin(th), 0)
		var da := casa + fuori * 0.98
		var mi := MeshInstance3D.new()
		mi.mesh = figure(via, 1)
		mi.material_override = materiale(via, true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(mi)
		mi.global_transform = Transform3D(Tecniche.base(fuori), da)
		var storta := randf() * 0.35
		var tw := mi.create_tween()
		tw.tween_interval(0.012 * (i % 5) + 0.001)
		tw.tween_method(func(u: float) -> void:
			var fin := d.petto() if is_instance_valid(d) and d != s and d.is_inside_tree() else meta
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
		m.set_shader_parameter("cuore", f.cuore)
		m.set_shader_parameter("scuro", f.scuro)
		m.set_shader_parameter("vola", 1.0 if vola else 0.0)
		for q: String in ["misura", "trema", "fiamma", "vene", "forza"]:
			if f.has(q):
				m.set_shader_parameter(q, f[q])
		_mat[k] = m
	return _mat[k]


## `copie` copie della figura, lunghe 1 lungo +Y (la punta fuori). Colore dei vertici: r = quale delle cinque, g = quanto è accesa, b = quanto è scura.
static func figure(via: String, copie: int) -> ArrayMesh:
	var chi := "%s/%d" % [via, copie]
	if _mesh.has(chi):
		return _mesh[chi]
	var tri: Array = []          # [vertice, acceso, scuro] a tre a tre
	match via:
		"montagna": tri = _cuneo()
		"arco": tri = _freccia()
		"pugnali": tri = _spina([Vector3(-0.17, -0.5, 0), Vector3(-0.02, -0.26, 0), Vector3(0.06, 0.0, 0), Vector3(0.04, 0.26, 0), Vector3(-0.08, 0.5, 0)], [0.03, 0.085, 0.092, 0.060, 0.0], 0.34, 0.75, 0.35)
		"messe": tri = _spina([Vector3(-0.30, -0.44, 0), Vector3(-0.02, -0.42, 0), Vector3(0.17, -0.22, 0), Vector3(0.22, 0.06, 0), Vector3(0.12, 0.32, 0), Vector3(-0.07, 0.5, 0)], [0.05, 0.095, 0.115, 0.098, 0.055, 0.0], 0.20, 0.85, 0.25)
		"ossario": tri = _spina([Vector3(-0.20, -0.5, 0), Vector3(-0.02, -0.34, 0.01), Vector3(0.09, -0.10, 0.02), Vector3(0.11, 0.14, 0.01), Vector3(0.02, 0.36, 0), Vector3(-0.12, 0.5, 0)], [0.080, 0.056, 0.052, 0.047, 0.034, 0.0], 0.95, 0.10, 0.45, 6)
		"salasso": tri = _tornio([[-0.36, 0.0], [-0.32, 0.12], [-0.22, 0.20], [-0.08, 0.22], [0.08, 0.16], [0.26, 0.07], [0.50, 0.0]], 9, 0.0, func(y: float) -> Vector2: return Vector2(clampf(0.75 - absf(y + 0.12) * 3.4, 0.0, 0.7), clampf(y * 0.9, 0.0, 0.5)))
		"trapasso": tri = _tornio([[-0.40, 0.0], [-0.34, 0.15], [-0.20, 0.22], [-0.04, 0.17], [0.14, 0.10], [0.32, 0.05], [0.54, 0.0]], 8, 0.10, func(y: float) -> Vector2: return Vector2(clampf(0.55 - y * 1.6, 0.0, 0.9), clampf(y * 0.8, 0.0, 0.5)))
		_: tri = _spina([Vector3(-0.04, -0.5, 0), Vector3(0.09, -0.19, 0.0), Vector3(-0.10, -0.16, 0.02), Vector3(0.06, 0.12, -0.02), Vector3(-0.13, 0.16, 0.03), Vector3(0.05, 0.5, 0)], [0.0, 0.054, 0.072, 0.075, 0.080, 0.0], 0.8, 0.62, 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(copie):
		for k in range(0, tri.size(), 3):
			var n := ((tri[k + 1][0] - tri[k][0]) as Vector3).cross(tri[k + 2][0] - tri[k][0]).normalized()
			for v: Array in [tri[k], tri[k + 1], tri[k + 2]]:
				st.set_color(Color(float(i) / 8.0, v[1], v[2]))
				st.set_normal(-n)
				st.add_vertex(v[0])
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-2.5, -2.5, -2.5), Vector3(5, 5, 5))
	_mesh[chi] = m
	return m


## Una lama che segue dei punti: sezione a rombo (o a `lati` lati), larga quanto dicono i raggi, sottile `piatta` volte. `acceso` = quanto arde il filo, `radice` = quanto è scuro in fondo.
static func _spina(punti: Array, raggi: Array, piatta: float, acceso: float, radice: float, lati := 4) -> Array:
	var tri: Array = []
	var giro := func(k: int, j: int) -> Array:
		var g := TAU * j / float(lati)
		var u := k / float(punti.size() - 1)
		var filo := acceso if j % (lati / 2) == 0 else 0.0
		return [(punti[k] as Vector3) + Vector3(cos(g), 0, sin(g) * piatta) * float(raggi[k]), maxf(filo, smoothstep(0.72, 1.0, u)), radice * (1.0 - u)]
	for k in range(punti.size() - 1):
		for j in range(lati):
			var j2 := (j + 1) % lati
			if float(raggi[k]) > 0.0:
				tri.append_array([giro.call(k, j), giro.call(k, j2), giro.call(k + 1, j)])
			if float(raggi[k + 1]) > 0.0:
				tri.append_array([giro.call(k, j2), giro.call(k + 1, j2), giro.call(k + 1, j)])
	return tri


## Una forma tonda da [altezza, raggio], con le pieghe (`pieghe`); `tinta(y)` dice quanto è accesa e quanto è scura.
static func _tornio(profilo: Array, lati: int, pieghe: float, tinta: Callable) -> Array:
	var tri: Array = []
	var v := func(k: int, j: int) -> Array:
		var g := TAU * j / float(lati)
		var r := float(profilo[k][1]) * (1.0 + (pieghe if j % 2 == 0 else -pieghe))
		var t: Vector2 = tinta.call(float(profilo[k][0]))
		return [Vector3(cos(g) * r, profilo[k][0], sin(g) * r), clampf(t.x + (0.25 * signf(pieghe) if j % 2 == 0 else 0.0), 0.0, 1.0), t.y]
	for k in range(profilo.size() - 1):
		for j in range(lati):
			var j2 := (j + 1) % lati
			if float(profilo[k][1]) > 0.0:
				tri.append_array([v.call(k, j), v.call(k, j2), v.call(k + 1, j)])
			if float(profilo[k + 1][1]) > 0.0:
				tri.append_array([v.call(k, j2), v.call(k + 1, j2), v.call(k + 1, j)])
	return tri


## Un cuneo di roccia, storto: due giri di spigoli, la punta fuori; le vene roventi le fa lo shader.
static func _cuneo() -> Array:
	var sotto: Array = []
	var sopra: Array = []
	for j in range(6):
		var g := TAU * j / 6.0 + 0.3
		var r := 0.20 * [1.0, 0.72, 1.15, 0.84, 0.95, 0.70][j] as float
		sotto.append([Vector3(cos(g) * r, -0.14 + 0.07 * [0.3, -1.0, 0.7, -0.4, 1.0, 0.0][j], sin(g) * r * 0.85), 0.0, 0.15])
		var r2 := 0.13 * [0.8, 1.1, 0.7, 1.05, 0.75, 1.0][j] as float
		sopra.append([Vector3(cos(g + 0.3) * r2 + 0.03, 0.18 + 0.06 * [1.0, -0.4, 0.5, -1.0, 0.2, 0.8][j], sin(g + 0.3) * r2), 0.0, 0.0])
	var tri: Array = []
	var cima := [Vector3(0.06, 0.5, -0.03), 0.25, 0.0]
	var fondo := [Vector3(-0.03, -0.46, 0.02), 0.9, 0.0]
	for j in range(6):
		var k := (j + 1) % 6
		tri.append_array([sopra[j], cima, sopra[k]])
		tri.append_array([sotto[j], sopra[j], sopra[k]])
		tri.append_array([sotto[j], sopra[k], sotto[k]])
		tri.append_array([sotto[k], fondo, sotto[j]])
	return tri


## Una freccia: asta, punta larga accesa, tre penne.
static func _freccia() -> Array:
	var tri: Array = _spina([Vector3(0, -0.46, 0), Vector3(0, 0.28, 0)], [0.018, 0.018], 1.0, 0.0, 0.35)
	tri.append_array(_spina([Vector3(0, 0.22, 0), Vector3(0, 0.30, 0), Vector3(0, 0.5, 0)], [0.0, 0.075, 0.0], 0.45, 0.9, 0.0))
	for k in range(3):
		var r := Basis(Vector3.UP, TAU * k / 3.0)
		var p := [Vector3(0.015, -0.22, 0), Vector3(0.12, -0.32, 0), Vector3(0.12, -0.5, 0), Vector3(0.015, -0.44, 0)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tri.append([r * (p[i] as Vector3), 0.75 if i in [1, 2] else 0.35, 0.0])
	return tri
