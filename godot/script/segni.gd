class_name Segni
extends RefCounted
## I segni che i colpi base lasciano sui nemici, e come esplodono (progetto: note/segni.md; regole: shared/segni.js). Ogni Via ha il suo, fatto di oggetti veri nello spazio:
##   taglio   Lama prima della Via: schegge d'acciaio dorato    statica  Fulmine: saettelle che crepitano attorno al petto
##   crepa    Montagna: cunei di roccia piantati nel corpo      marchio  Ombra: artigli cremisi
##   brace    Monaco: lingue di fuoco                           seme     Loto Interiore: boccioli rosa
##   stella   Mistico: una corona di stelle sopra la testa      petalo   Benedizione: petali di giada
## Si contano: cinque posti fissi, e quando sono tutti pieni battono e girano svelti (è ora del colpo finale). Una mesh sola per nemico, le figure le sposta lo shader (segni.gdshader).
## Lo scoppio è un altro per ogni segno, e corre da un nemico all'altro in un modo suo: un arco di fulmine, la terra che si apre, una vampa, un raggio di stelle.

const SH := preload("res://shader/segni.gdshader")
const MAX := 5
# modo: come stanno (segni.gdshader) · misura in metri · c, cuore, scuro: i colori · vivo: la tinta degli effetti (più satura: sommata allo sfondo schiarisce)
const TIPI := {
	"taglio": {"c": Color(1.0, 0.66, 0.24), "cuore": Color(1.0, 0.94, 0.74), "scuro": Color(0.42, 0.17, 0.03), "vivo": Color(1.0, 0.62, 0.18), "misura": 0.50, "giro": 1.9},
	"statica": {"c": Color(0.16, 0.50, 1.0), "cuore": Color(0.80, 0.94, 1.0), "scuro": Color(0.03, 0.12, 0.72), "vivo": Color(0.28, 0.60, 1.0), "misura": 0.66, "giro": 1.5, "trema": 0.13, "pende": 0.1, "forza": 1.25},
	"crepa": {"c": Color(0.52, 0.42, 0.33), "cuore": Color(1.0, 0.52, 0.08), "scuro": Color(0.10, 0.075, 0.06), "vivo": Color(1.0, 0.60, 0.20), "modo": 2, "misura": 0.70, "vene": 1.0, "forza": 1.15},
	"marchio": {"c": Color(0.95, 0.06, 0.20), "cuore": Color(1.0, 0.55, 0.60), "scuro": Color(0.20, 0.0, 0.07), "vivo": Color(1.0, 0.12, 0.30), "misura": 0.52, "giro": 2.4, "gira_in_giu": true},
	"brace": {"c": Color(1.0, 0.30, 0.03), "cuore": Color(1.0, 0.80, 0.22), "scuro": Color(0.62, 0.04, 0.0), "vivo": Color(1.0, 0.42, 0.10), "misura": 0.50, "giro": 1.3, "pende": 0.0, "fiamma": 0.16, "forza": 1.2},
	"seme": {"c": Color(0.98, 0.42, 0.66), "cuore": Color(1.0, 0.90, 0.92), "scuro": Color(0.13, 0.46, 0.26), "vivo": Color(1.0, 0.46, 0.72), "misura": 0.44, "giro": 1.1, "pende": -0.25},
	"stella": {"c": Color(1.0, 0.80, 0.34), "cuore": Color(1.0, 0.98, 0.84), "scuro": Color(0.62, 0.36, 0.08), "vivo": Color(0.62, 0.80, 1.0), "modo": 1, "misura": 0.50, "giro": 1.6, "forza": 1.2},
	"petalo": {"c": Color(0.20, 0.80, 0.52), "cuore": Color(0.86, 1.0, 0.86), "scuro": Color(0.02, 0.30, 0.20), "vivo": Color(0.32, 0.92, 0.62), "misura": 0.46, "giro": 1.2, "pende": 0.5},
}

static var _mesh := {}
static var _mat := {}


## Il segno di una classe con la sua Via (shared/segni.js, SEGNO): { id, nome, uno }.
static func voce(cls: String, via) -> Dictionary:
	var t: Dictionary = Dati.gioco.get("SEGNO", {})
	return t.get(String(via) if via != null else "", t.get(cls, {"id": "taglio", "nome": "Segni", "uno": "Segno"}))


static func colore(tipo: String) -> Color:
	return (TIPI.get(tipo, TIPI.taglio) as Dictionary).c


static func vivo(tipo: String) -> Color:
	return (TIPI.get(tipo, TIPI.taglio) as Dictionary).vivo


## Il materiale, uno per tipo (e per modo): le figure di tutti i nemici si disegnano insieme.
static func materiale(tipo: String, modo := -1) -> ShaderMaterial:
	var k := "%s/%d" % [tipo, modo]
	if not _mat.has(k):
		var t: Dictionary = TIPI.get(tipo, TIPI.taglio)
		var m := ShaderMaterial.new()
		m.shader = SH
		m.set_shader_parameter("colore", t.c)
		m.set_shader_parameter("cuore", t.cuore)
		m.set_shader_parameter("scuro", t.scuro)
		m.set_shader_parameter("modo", modo if modo >= 0 else int(t.get("modo", 0)))
		m.set_shader_parameter("misura", float(t.misura))
		m.set_shader_parameter("giro", float(t.get("giro", 1.5)))
		m.set_shader_parameter("pende", float(t.get("pende", 0.35)))
		m.set_shader_parameter("trema", float(t.get("trema", 0.0)))
		m.set_shader_parameter("fiamma", float(t.get("fiamma", 0.0)))
		m.set_shader_parameter("vene", float(t.get("vene", 0.0)))
		m.set_shader_parameter("forza", float(t.get("forza", 1.15)))
		_mat[k] = m
	return _mat[k]


# ====================================================================== le figure
## Cinque copie della figura, lunghe 1 lungo Y. Colore dei vertici: r = quale delle cinque, g = quanto è accesa, b = quanto è scura.
static func mesh(tipo: String) -> ArrayMesh:
	if _mesh.has(tipo):
		return _mesh[tipo]
	var tri: Array = []          # [vertice, acceso, scuro] a tre a tre
	match tipo:
		"statica": tri = _spina([Vector3(0.05, 0.5, 0), Vector3(-0.13, 0.16, 0.03), Vector3(0.06, 0.12, -0.02), Vector3(-0.10, -0.16, 0.02), Vector3(0.09, -0.19, 0.0), Vector3(-0.04, -0.5, 0)], [0.0, 0.080, 0.075, 0.072, 0.054, 0.0], 0.8, 0.62)
		"crepa": tri = _cuneo()
		"brace": tri = _tornio([[-0.42, 0.0], [-0.26, 0.17], [-0.04, 0.20], [0.18, 0.12], [0.38, 0.05], [0.58, 0.0]], 7, 0.0, func(y: float) -> Vector2: return Vector2(clampf(0.62 - y * 2.0, 0.0, 0.92), clampf(y * 1.1, 0.0, 0.6)))
		"seme": tri = _tornio([[-0.50, 0.03], [-0.40, 0.10], [-0.24, 0.21], [0.0, 0.25], [0.22, 0.17], [0.38, 0.07], [0.50, 0.0]], 10, 0.16, func(y: float) -> Vector2: return Vector2(clampf((y - 0.12) * 1.7, 0.0, 0.8), clampf(-0.16 - y, 0.0, 0.5) * 2.6))
		"stella": tri = _astro()
		"petalo": tri = _foglia()
		_: tri = _spina([Vector3(-0.11, 0.5, 0), Vector3(0.02, 0.26, 0), Vector3(0.08, 0.0, 0), Vector3(0.05, -0.24, 0), Vector3(-0.09, -0.5, 0)], [0.0, 0.075, 0.10, 0.072, 0.0], 0.30, 0.15)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(MAX):
		for k in range(0, tri.size(), 3):
			var n := ((tri[k + 1][0] - tri[k][0]) as Vector3).cross(tri[k + 2][0] - tri[k][0]).normalized()
			for v: Array in [tri[k], tri[k + 1], tri[k + 2]]:
				st.set_color(Color(float(i) / 8.0, v[1], v[2]))
				st.set_normal(-n)
				st.add_vertex(v[0])
	var m := st.commit()
	m.custom_aabb = AABB(Vector3(-2.5, -0.5, -2.5), Vector3(5, 7, 5))
	_mesh[tipo] = m
	return m


## Una lama che segue dei punti: sezione a rombo, larga quanto dicono i raggi, sottile `piatta` volte. `acceso` = quanto arde il filo.
static func _spina(punti: Array, raggi: Array, piatta: float, acceso: float) -> Array:
	var tri: Array = []
	for k in range(punti.size() - 1):
		var a: Array = []
		var b: Array = []
		for j in range(4):
			var g := TAU * j / 4.0
			var d := Vector3(cos(g), 0, sin(g) * piatta)
			var filo := acceso if j % 2 == 0 else 0.0
			a.append([(punti[k] as Vector3) + d * float(raggi[k]), filo if float(raggi[k]) > 0.0 else 1.0, 0.0])
			b.append([(punti[k + 1] as Vector3) + d * float(raggi[k + 1]), filo if float(raggi[k + 1]) > 0.0 else 1.0, 0.0])
		for j in range(4):
			var j2 := (j + 1) % 4
			if float(raggi[k]) > 0.0:
				tri.append_array([a[j], a[j2], b[j]])
			if float(raggi[k + 1]) > 0.0:
				tri.append_array([a[j2], b[j2], b[j]])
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


## Una stella a sei punte nello spazio, quella in piedi più lunga.
static func _astro() -> Array:
	var tri: Array = []
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var x := [Vector3(sx * 0.30, 0, 0), 0.75, 0.0]
				var y := [Vector3(0, sy * 0.50, 0), 0.95, 0.0]
				var z := [Vector3(0, 0, sz * 0.30), 0.75, 0.0]
				var c := [Vector3(sx, sy * 1.25, sz) * 0.062, 0.0, 0.0]
				for t: Array in [[x, y, c], [y, z, c], [z, x, c]]:
					tri.append_array(t if sx * sy * sz > 0.0 else [t[1], t[0], t[2]])
	return tri


## Un petalo incavato, con la nervatura chiara.
static func _foglia() -> Array:
	var righe: Array = []
	for k in range(6):
		var u := k / 5.0
		var l := 0.27 * pow(sin(PI * pow(u, 0.8)), 0.85) if k > 0 and k < 5 else 0.0
		var y := u - 0.5
		var z := 0.20 * (u - 0.5) * (u - 0.5) * 4.0
		righe.append([[Vector3(-l, y, z + 0.10 * l / 0.27), 0.18, 0.35 * (1.0 - u)], [Vector3(0, y, z), 0.55 + 0.4 * u, 0.0], [Vector3(l, y, z + 0.10 * l / 0.27), 0.18, 0.35 * (1.0 - u)]])
	var tri: Array = []
	for k in range(5):
		for j in range(2):
			tri.append_array([righe[k][j], righe[k][j + 1], righe[k + 1][j]])
			tri.append_array([righe[k][j + 1], righe[k + 1][j + 1], righe[k + 1][j]])
	return tri


# ====================================================================== addosso a un nemico
## I segni di uno che combatte, addosso a un nemico: figlio dell'entità.
class Addosso:
	extends MeshInstance3D
	const ARRIVO := 0.34
	var tipo := "taglio"
	var n := 0
	var fine := 0                              # quando scadono (millisecondi, Gesti.ora)
	var alto := 2.0
	var largo := 0.6
	var _da := PackedFloat32Array([9.0, 9.0, 9.0, 9.0, 9.0])          # secondi da quando ognuno è arrivato
	var _pieno := 0.0
	var _serra := -1.0                         # si stanno chiudendo sul petto: secondi passati

	func _init(t: String, altezza: float, piccoli := false) -> void:
		tipo = t
		mesh = Segni.mesh(t)
		material_override = Segni.materiale(t)
		set_instance_shader_parameter(&"taglia", clampf(altezza * 0.5, 0.85, 1.9) * (0.68 if piccoli else 1.0))
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		alto = altezza
		largo = clampf(altezza * 0.34, 0.52, 1.7) * (1.3 if piccoli else 1.0)
		extra_cull_margin = 2.0
		_scrivi()

	func metti(quanti: int, ms: float) -> void:
		for i in range(n, mini(quanti, Segni.MAX)):
			_da[i] = -0.04 * (i - n)
		n = mini(quanti, Segni.MAX)
		fine = Gesti.ora() + int(ms)
		visible = n > 0
		set_process(true)

	## Si chiudono sul petto, e poi non ci sono più: lo scoppio lo fa chi chiama.
	func serra() -> void:
		_serra = 0.0
		set_process(true)

	func _process(dt: float) -> void:
		var fermo := true
		for i in range(n):
			_da[i] += dt
			fermo = fermo and _da[i] > ARRIVO
		_pieno = move_toward(_pieno, 1.0 if n >= Segni.MAX else 0.0, dt * 5.0)
		if _serra >= 0.0:
			_serra += dt
			if _serra > 0.09:
				queue_free()
				return
		elif Gesti.ora() > fine:
			queue_free()
			return
		_scrivi()
		if fermo and _serra < 0.0 and (_pieno >= 1.0 or n < Segni.MAX):
			set_process(false)                   # fermi non costano niente: li fa girare lo shader. Quando scadono li toglie chi li tiene (Entita)

	func _scrivi() -> void:
		var q := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
		for i in range(n):
			var t := _da[i]
			# nasce, passa la misura e ci torna: si vede arrivare
			q[i] = 0.0 if t <= 0.0 else (1.75 * smoothstep(0.0, 0.10, t) if t < 0.10 else 1.0 + 0.75 * pow(1.0 - clampf((t - 0.10) / (ARRIVO - 0.10), 0.0, 1.0), 2.0))
		var k := 1.0 - 0.85 * clampf(_serra / 0.09, 0.0, 1.0) if _serra >= 0.0 else 1.0
		set_instance_shader_parameter(&"nati", Vector4(q[0], q[1], q[2], q[3]))
		set_instance_shader_parameter(&"corpo", Vector4(q[4], _pieno, alto if k >= 1.0 else lerpf(alto * 0.8, alto, k), largo * k))
