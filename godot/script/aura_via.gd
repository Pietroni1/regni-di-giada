class_name AuraVia
extends Node3D
## L'aura di classe accesa (Tecniche.aura, Personaggio.metti_aura): cose vere che girano attorno a chi la porta, ognuna col suo fuoco dietro. Una mesh sola, i movimenti li fa fx_aura.gdshader.
##   guerra  (Lama)       tre spade di chi è caduto, una diritta, una ricurva e una spezzata: bruciano, la punta in giù
##   ombra   (Ombra)      cinque lame da lancio che corrono basse, e attorno ai piedi lingue di fuoco nero
##   corvi   (Mietitore)  cinque corvi con la brace nelle penne, e le piume che perdono
##   anime   (Negromante) quattro teschi che guardano dove vanno, con l'anima che resta indietro
## Quelle che chiunque può scegliersi (fx_aura_scelte.gdshader, modelli/aure.glb), ognuna col suo modo di muoversi:
##   maschere  le cinque facce di Omote: stanno ferme a guardare chi le guarda, e ogni tanto si cambia scena
##   fogli     il registro di Nanashi: due rotoli scritti che scorrono ad arco sopra la testa e bruciano in fondo, e le pagine che salgono da terra
##   campane   cinque campane di Kotoba appese a una trave che non c'è; dondolano, e una è spaccata
##   catene    una catena di ferro strappata, storta, che gira a strappi; gli ultimi anelli sono roventi e in fondo c'è il ceppo
##   lanterne  sei lanterne di carta nera alla deriva; la brace passa dall'una all'altra, due sono rotte
##   loto      un loto nero che si apre ai piedi, e i petali che se ne staccano e salgono
## Quando si accende divampa da terra un giro di lingue vere, e le cose escono dal petto; ci tornano quando si spegne; restano indietro se si corre, e quando si combatte si allargano, girano più svelte e scottano di più.

const SH := preload("res://shader/fx_aura.gdshader")
const SCELTE := preload("res://shader/fx_aura_scelte.gdshader")
const PIETRA := 0
const OSSO := 2
const BRONZO := 3
const FERRO := 4
const LEGNO := 5
const TELA := 7
const CARTA := 10                      # le pelli che si dipinge lo shader (fx_aura_scelte)
const TRUCCO := 11
const CARTA_NERA := 12
const PETALO := 13
const BOCCHE := 14
enum { CORPO, FIAMMA, LINGUA, PIUMA, VAMPATA, SUL_FERRO, ATTACCATA, ROTOLO }
## giro: raggio, quota, velocità (col verso), fase (0-1). posa, per quelle che si scelgono (`moto`): a che punto del giro contando da chi guarda (0 davanti a lui, 0,5 di là da chi la porta), raggio, quota, misura.
const FORME := {
	"guerra": {"c": Color(1.0, 0.44, 0.10), "corpo": Color(0.42, 0.41, 0.42), "misura": 1.30, "appese": 1.0,
			"giro": [Vector4(1.02, 1.42, 0.95, 0.0), Vector4(1.02, 1.36, 0.95, 0.333), Vector4(1.02, 1.48, 0.95, 0.667)]},
	"ombra": {"c": Color(0.52, 0.22, 0.66), "corpo": Color(0.40, 0.40, 0.45), "misura": 0.66, "appese": 0.0, "fiamma": Vector2(0.17, 0.95), "nera": 1.0, "rotola": 2.6, "lingue": 1.05,
			"giro": [Vector4(0.98, 0.82, -2.1, 0.0), Vector4(1.06, 1.30, -2.1, 0.21), Vector4(0.96, 0.66, -2.1, 0.40), Vector4(1.08, 1.50, -2.1, 0.61), Vector4(1.0, 1.02, -2.1, 0.80),
			Vector4(0.60, 0, 0.35, 0.0), Vector4(0.84, 0, 0.35, 0.10), Vector4(0.66, 0, 0.35, 0.23), Vector4(0.80, 0, 0.35, 0.34), Vector4(0.58, 0, 0.35, 0.46), Vector4(0.86, 0, 0.35, 0.57),
			Vector4(0.64, 0, 0.35, 0.68), Vector4(0.78, 0, 0.35, 0.79), Vector4(0.70, 0, 0.35, 0.90)]},
	"corvi": {"c": Color(1.0, 0.16, 0.06), "giro": [Vector4(1, 1, 1, 0)]},
	"anime": {"c": Color(0.30, 0.66, 0.22), "corpo": Color(0.92, 0.83, 0.64), "misura": 0.36, "appese": 0.0, "fiamma": Vector2(0.24, 1.15),
			"giro": [Vector4(1.16, 1.02, 1.25, 0.0), Vector4(1.02, 1.92, -0.95, 0.20), Vector4(1.16, 0.80, 1.25, 0.5), Vector4(1.02, 2.12, -0.95, 0.70)]},
	"maschere": {"c": Color(1.0, 0.44, 0.10), "moto": 1, "quante": 5, "posa": [Vector4(0, 1.12, 1.62, 0.50), Vector4(0, 1.18, 1.58, 0.47), Vector4(0, 1.10, 1.62, 0.46), Vector4(0, 1.20, 1.55, 0.47), Vector4(0, 1.14, 1.60, 0.47)]},
	"fogli": {"c": Color(1.0, 0.44, 0.10), "moto": 2, "quante": 12, "posa": []},
	"campane": {"c": Color(1.0, 0.72, 0.22), "moto": 3, "quante": 5, "posa": [Vector4(0.20, 1.20, 1.62, 0.74), Vector4(0.79, 1.18, 2.02, 0.66), Vector4(0.37, 1.16, 2.72, 0.50), Vector4(0.64, 1.22, 3.00, 0.42), Vector4(0.87, 1.15, 1.02, 0.40)]},
	"catene": {"c": Color(1.0, 0.10, 0.05), "moto": 4, "quante": 36, "posa": [Vector4(0, 0, 0, 0.40)]},
	"lanterne": {"c": Color(1.0, 0.44, 0.10), "moto": 5, "quante": 6, "posa": [Vector4(0.25, 1.26, 1.62, 1.02), Vector4(0.58, 1.20, 1.66, 1.12), Vector4(0.92, 1.30, 1.58, 0.94), Vector4(0.24, 1.20, 2.95, 0.96), Vector4(0.51, 1.05, 3.62, 1.08), Vector4(0.77, 1.24, 3.08, 0.92)]},
	"loto": {"c": Color(0.52, 0.22, 0.66), "moto": 6, "quante": 16, "posa": [Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 1.06), Vector4(0, 0, 0, 0.72)]},
}

static var _mesh := {}
static var _mat := {}
static var _forme := {}

var chi: Personaggio
var tinta := Color(0, 0, 0, 0)          # il colore scelto da chi la porta; alfa zero: quello della forma
var _stile := ""
var _di: MeshInstance3D
var _corvi: MultiMeshInstance3D
var _t := randf() * 60.0
var _slancio := 0.0
var _dietro := Vector2.ZERO
var _dove := Vector3.INF
var _nata := 0.0
var _spenta := false
var _vampa := 0.0
var _aspetta := 0.0
var _pende := Vector2.ZERO
var _guarda := 0.0


## `adesso`: l'hanno accesa in questo momento, e aspetta che il gesto arrivi in fondo (`divampa`, da Tecniche.aura_accendi). Chi entra in vista con l'aura già accesa ce l'ha e basta.
func accendi(adesso: bool) -> void:
	_aspetta = 0.7 if adesso else 0.0
	_nata = 0.0 if adesso else 1.0
	_segna()


func divampa() -> void:
	if _nata <= 0.0 and not _spenta:
		_aspetta = 0.0
		_vampa = 1.0


## `tinta`: il colore che chi la porta ha scelto al posto di quello della forma (con l'alfa a zero resta il suo). Come `c` è un colore da schermo: lineare lo fa lo shader, che lo riceve come `source_color`.
static func crea(stile: String, tinta := Color(0, 0, 0, 0)) -> AuraVia:
	if not FORME.has(stile):
		return null
	var a := AuraVia.new()
	a._stile = stile
	a.tinta = tinta
	a._di = MeshInstance3D.new()
	a._di.mesh = figura(stile)
	a._di.material_override = materiale(stile, tinta)
	a._di.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a._di.custom_aabb = AABB(Vector3(-3, -0.4, -3), Vector3(6, 4.6, 6))
	a.add_child(a._di)
	if stile == "corvi":
		a._corvi = _stormo(tinta)
		a.add_child(a._corvi)
	return a


func _ready() -> void:
	_segna()


## Si spegne: le cose tornano nel petto, poi il nodo se ne va da sé.
func spegni() -> void:
	_spenta = true


func _process(dt: float) -> void:
	if _aspetta > 0.0 and not _spenta:
		_aspetta -= dt
		if _aspetta <= 0.0:
			divampa()
		return
	_nata = clampf(_nata + (-dt / 0.35 if _spenta else dt / 0.75), 0.0, 1.0)
	if _spenta and _nata <= 0.0:
		queue_free()
		return
	_vampa = maxf(0.0, _vampa - dt / 0.65)
	var p := global_position
	if _dove == Vector3.INF or p.distance_squared_to(_dove) > 9.0:
		_dove = p
	var v := global_basis.inverse() * (p - _dove) / maxf(dt, 0.001)
	_dove = p
	_dietro = _dietro.lerp((Vector2(v.x, v.z) * -0.075).limit_length(0.55), 1.0 - exp(-dt * 6.0))
	var preso := chi != null and is_instance_valid(chi) and chi.impegnato()
	_slancio = lerpf(_slancio, 1.0 if preso else 0.0, 1.0 - exp(-dt * (9.0 if preso else 2.0)))
	_t += dt * (1.0 + 0.9 * _slancio)
	_guarda -= dt
	if _guarda <= 0.0 and (_nata < 1.0 or _vampa > 0.0 or FORME[_stile].has("lingue")):          # il pendio serve solo a quello che esce da terra
		_guarda = 0.12
		_pende = _pendio(p)
	_segna()


## Di quanto sale il suolo qui attorno, per metro, a destra e avanti (di chi porta l'aura). Su un ponte o in una sala il terreno è un'altra cosa: piatto.
func _pendio(p: Vector3) -> Vector2:
	if absf(Dati.altezza(p.x, p.z) - p.y) > 0.5:
		return Vector2.ZERO
	var g := Vector3(Dati.altezza(p.x + 0.8, p.z) - Dati.altezza(p.x - 0.8, p.z), 0.0, Dati.altezza(p.x, p.z + 0.8) - Dati.altezza(p.x, p.z - 0.8)) / 1.6
	var qui := global_basis.orthonormalized()
	return Vector2(g.dot(qui.x), g.dot(qui.z)).limit_length(0.8)


func _segna() -> void:
	_di.set_instance_shader_parameter(&"pende", _pende)
	_di.set_instance_shader_parameter(&"stato", Vector4(_t, _slancio, _dietro.x, _dietro.y))
	_di.set_instance_shader_parameter(&"nata", _nata)
	_di.set_instance_shader_parameter(&"vampa", _vampa)
	if _corvi != null:
		_corvi.scale = Vector3.ONE * maxf(0.01, smoothstep(0.0, 1.0, _nata))


static func materiale(stile: String, tinta := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var chiave := stile + (tinta.to_html() if tinta.a > 0.0 else "")
	if not _mat.has(chiave):
		var f: Dictionary = FORME[stile]
		var m := ShaderMaterial.new()
		m.shader = SCELTE if f.has("moto") else SH
		m.set_shader_parameter("colore", f.c)
		if tinta.a > 0.0 or f.has("moto"):
			var g := _gradi(tinta if tinta.a > 0.0 else f.c)
			m.set_shader_parameter("scelta", 1.0)
			m.set_shader_parameter("mezzo", g[0])
			m.set_shader_parameter("rovente", g[1])
		if f.has("moto"):
			m.set_shader_parameter("moto", f.moto)
			m.set_shader_parameter("quante", float(f.quante))
			var posa: Array = (f.posa as Array).duplicate()
			for i in range(posa.size(), 16):                      # chi non ha un posto suo prende la misura dell'ultimo
				posa.append(posa.back() if not posa.is_empty() else Vector4(0, 1, 1, 1))
			m.set_shader_parameter("posa", posa)
		else:
			m.set_shader_parameter("giro", (f.giro as Array).duplicate())          # (una costante non si dà al motore: quando la svuota si lamenta)
			for q: String in ["corpo", "misura", "appese", "nera", "rotola"]:
				if f.has(q):
					m.set_shader_parameter(q, f[q])
			m.set_shader_parameter("fiamma_m", f.get("fiamma", Vector2.ONE))
			m.set_shader_parameter("lingue_alte", f.get("lingue", 0.8))
		_mat[chiave] = m
	return _mat[chiave]


## Un colore scelto da chi gioca → i due gradi che servono al fuoco: il suo colore, spento quanto basta a stare in questo mondo, e il filo rovente. Lo stesso conto per tutti: un colore nuovo non vuole niente.
static func _gradi(c: Color) -> Array:
	var l := c.srgb_to_linear()
	var lu := 0.30 * l.r + 0.59 * l.g + 0.11 * l.b
	var cima := maxf(maxf(l.r, maxf(l.g, l.b)), 0.001)
	var piena := 1.0 - minf(l.r, minf(l.g, l.b)) / cima
	var freddo := clampf(maxf((maxf(l.g, l.b) - l.r) * 2.0, (l.b - l.g) * 3.0), 0.0, 1.0) * piena          # verdi, azzurri e viola accesi sono neon: si tengono più bassi
	var puro := 1.0 - smoothstep(0.0, 0.2, (l.r + l.g + l.b - cima - minf(l.r, minf(l.g, l.b))) / cima)     # … e così il rosso senza niente dentro
	var k := lerpf(0.36, 0.17, puro) * lerpf(1.0, 0.62, freddo) / (lu + 0.30 * cima)
	l = Color(l.r * k, l.g * k, l.b * k)
	lu *= k
	l = l.lerp(Color(lu, lu, lu), 0.03 + 0.13 * freddo)
	if c.h > 0.20 and c.h < 0.38 and piena > 0.3:                                # il verde delle ossa è malato, verso il giallo: sennò si confonde con la giada
		l = Color(l.r * 1.35, l.g, l.b * 0.50)
	var oro := smoothstep(0.075, 0.115, c.h) * (1.0 - smoothstep(0.15, 0.20, c.h)) * piena          # un giallo scuro è oliva, o cuoio: l'oro si tiene più alto, e quando si spegne va verso il rame
	l = Color(l.r * lerpf(1.0, 1.42, oro), l.g * lerpf(1.0, 0.92, oro), l.b * lerpf(1.0, 0.35, oro))
	var h := c.h
	if h < 0.13 or h > 0.95:
		h = fposmod(h + lerpf(0.018, 0.072, puro) + 0.022 * (1.0 - smoothstep(0.06, 0.10, h)), 1.0)          # il caldo arroventa verso il giallo
	elif h < 0.38:
		h -= 0.07
	return [l.linear_to_srgb(), Color.from_hsv(h, c.s * lerpf(lerpf(0.70, 0.86, puro), 0.68, freddo), lerpf(1.0, 0.82, freddo))]


static func figura(stile: String) -> ArrayMesh:
	if _mesh.has(stile):
		return _mesh[stile]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match stile:
		"guerra":
			for i in range(3):
				_corpo(st, i, _spada(i))
				for k in range(6):
					_foglio(st, i, SUL_FERRO, 3, lerpf(-0.13, 0.28 if i == 2 else 0.44, k / 5.0))
		"ombra":
			for i in range(5):
				_corpo(st, i, AliLampo._lancio())
				_foglio(st, i, FIAMMA, 8)
			for i in range(5, 14):
				_foglio(st, i, LINGUA, 4)
		"corvi":
			for i in range(8):
				_foglio(st, i, PIUMA, 1)
		"anime":
			for i in range(4):
				_teschio(st, i)
				_foglio(st, i, FIAMMA, 10)
		"maschere":
			for i in range(5):
				_pezzo(st, "maschera_" + ["hannya", "okina", "fanciulla", "tengu", "spettro"][i], i, TRUCCO, OSSO if i == 0 else BRONZO, TELA)
				for k in range(7):                       # dietro la testa: capelli di fuoco
					var g := lerpf(-1.25, 1.25, k / 6.0)
					_attaccata(st, i, Vector3(sin(g) * 0.36, 0.10 + cos(g) * 0.42, -0.16), lerpf(0.52, 0.30, absf(g) / 1.25), k / 7.0)
				for x: float in [-0.15, 0.15]:           # … e gli occhi
					_attaccata(st, i, Vector3(x, -0.16, -0.12), 0.34, 0.5 + x)
		"fogli":
			for i in range(12):
				_pagina(st, i)
				for x: float in [-0.28, 0.24]:
					_attaccata(st, i, Vector3(x, 0, 0), 0.24, 0.5 + x)
			for i in range(2):
				_rotolo(st, i)
		"campane":
			for i in range(5):
				_pezzo(st, "campana", i, BOCCHE, BRONZO, FERRO)
				_attaccata(st, i, Vector3(0, -0.78, 0), 0.50 if i < 2 else 0.36, 0.0)                # il battaglio
				for k in range(4):
					_attaccata(st, i, Vector3(0, -0.94, 0), (0.92 if i < 2 else 0.66) * [0.70, 1.0, 0.86, 0.62][k], 0.25 + 0.2 * k)
		"catene":
			for i in range(36):
				_pezzo(st, "anello_rotto" if i == 0 else "anello", i, FERRO, FERRO, FERRO)
				if i > 28 or i < 3:
					_attaccata(st, i, Vector3(0, 0, 0), 0.26 if i < 3 else lerpf(0.22, 0.42, (i - 29) / 6.0), i * 0.13)
			_pezzo(st, "ceppo", 36, FERRO, FERRO, FERRO)
			for k in range(3):
				_attaccata(st, 36, Vector3([-0.45, 0.05, 0.50][k], [-0.75, -1.24, -0.55][k], 0), 0.34, k * 0.3)
		"lanterne":
			for i in range(6):
				_pezzo(st, "lanterna", i, CARTA_NERA, LEGNO, TELA)
				_attaccata(st, i, Vector3(0, -0.74, 0), 0.50 if i == 1 or i == 4 else 0.34, 0.3)
		"loto":
			for i in range(16):
				_pezzo(st, "petalo", i, PETALO, PETALO, PETALO)
				_attaccata(st, i, Vector3(0, 0.16, 0.10) if i < 10 else Vector3(0, 0.96, 0), 0.62 if i < 10 else 0.26, i * 0.09)
	for i in range(14):
		for k in range(4):
			_foglio(st, i, VAMPATA, 3, k / 4.0)
	_mesh[stile] = st.commit()
	return _mesh[stile]


## Una forma di modelli/aure.glb al posto `quale`. `a`, `b`, `c`: le pelli delle sue tre materie (colori dei vertici: vedi tools/effetti/aure.py).
static func _pezzo(st: SurfaceTool, nome: String, quale: int, a: int, b: int, c: int) -> void:
	if _forme.is_empty():
		var s: Node = (load("res://modelli/aure.glb") as PackedScene).instantiate()
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			_forme[String(mi.name)] = mi.mesh
		s.free()
	var v := (_forme[nome] as Mesh).surface_get_arrays(0)
	var punti: PackedVector3Array = v[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = v[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = v[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = v[Mesh.ARRAY_TEX_UV]
	st.set_uv2(Vector2(CORPO, quale))
	for i: int in v[Mesh.ARRAY_INDEX]:
		var q := col[i]
		st.set_color(Color(q.r, 0.0, q.b, (b if q.g < 0.5 else (c if q.a < 0.5 else a)) / 16.0))
		st.set_uv(uv[i])
		st.set_normal(nor[i])
		st.add_vertex(punti[i])


## Una lingua di fuoco attaccata al punto `dove` della figura, alta `alta` metri. Il foglio lo apre lo shader.
static func _attaccata(st: SurfaceTool, quale: int, dove: Vector3, alta: float, caso: float) -> void:
	st.set_color(Color(alta, caso, 0, 0))
	st.set_uv2(Vector2(ATTACCATA, quale))
	st.set_normal(Vector3.UP)
	for k in range(3):
		for v: Vector2 in [Vector2(-1, k), Vector2(1, k), Vector2(-1, k + 1), Vector2(1, k), Vector2(1, k + 1), Vector2(-1, k + 1)]:
			st.set_uv(Vector2(v.x, v.y / 3.0))
			st.add_vertex(dove)


## Una pagina: larga 1, alta 1,4, a quadretti perché si pieghi.
static func _pagina(st: SurfaceTool, quale: int) -> void:
	st.set_color(Color(1, 0, 0, CARTA / 16.0))
	st.set_uv2(Vector2(CORPO, quale))
	st.set_normal(Vector3.BACK)
	for i in range(4):
		for j in range(5):
			for v: Vector2 in [Vector2(i, j), Vector2(i + 1, j), Vector2(i, j + 1), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]:
				var q := Vector2(v.x / 4.0, v.y / 5.0)
				st.set_uv(Vector2(q.x * 2.0 - 1.0, q.y))
				st.add_vertex(Vector3(q.x - 0.5, (q.y - 0.5) * 1.4, 0))


static func _rotolo(st: SurfaceTool, quale: int) -> void:
	st.set_color(Color(1, 0, 0, CARTA / 16.0))
	st.set_uv2(Vector2(ROTOLO, quale))
	st.set_normal(Vector3.BACK)
	for k in range(56):
		for x: float in [-1.0, 0.0]:
			for v: Vector2 in [Vector2(x, k), Vector2(x + 1, k), Vector2(x, k + 1), Vector2(x + 1, k), Vector2(x + 1, k + 1), Vector2(x, k + 1)]:
				st.set_uv(Vector2(v.x, v.y / 56.0))
				st.add_vertex(Vector3.ZERO)


## I triangoli di AliLampo: [vertice, quanto scotta, quanto è sporco, pelle, uv].
static func _corpo(st: SurfaceTool, quale: int, tri: Array) -> void:
	st.set_uv2(Vector2(CORPO, 0))
	for k in range(0, tri.size(), 3):
		var n := ((tri[k + 1][0] - tri[k][0]) as Vector3).cross(tri[k + 2][0] - tri[k][0]).normalized()
		for v: Array in [tri[k], tri[k + 1], tri[k + 2]]:
			st.set_color(Color(quale / 16.0, v[1], v[2], float(v[3]) / 8.0))
			st.set_uv(v[4])
			st.set_normal(-n)
			st.add_vertex(v[0])


static func _foglio(st: SurfaceTool, quale: int, cosa: int, passi: int, dove := 0.0) -> void:
	st.set_color(Color(quale / 16.0, 0, 0, 0))
	st.set_uv2(Vector2(cosa, dove))
	st.set_normal(Vector3.UP)
	for k in range(passi):
		for v: Vector2 in [Vector2(-1, k), Vector2(1, k), Vector2(-1, k + 1), Vector2(1, k), Vector2(1, k + 1), Vector2(-1, k + 1)]:
			st.set_uv(Vector2(v.x, v.y / passi))
			st.add_vertex(Vector3(v.x, v.y / passi, 0))


## Il teschio delle armi, voltato perché guardi lungo il suo +Y, alto 1.
static func _teschio(st: SurfaceTool, quale: int) -> void:
	var m: Mesh = (preload("res://script/forme_armi.gd") as GDScript).osso_mesh("teschio_rado")
	var v := m.surface_get_arrays(0)
	var punti: PackedVector3Array = v[Mesh.ARRAY_VERTEX]
	var nor: PackedVector3Array = v[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = v[Mesh.ARRAY_COLOR]
	var ordine: PackedInt32Array = v[Mesh.ARRAY_INDEX]
	var scatola := m.get_aabb()
	var c := scatola.get_center()
	var s := 1.0 / scatola.size.y
	st.set_uv2(Vector2(CORPO, 0))
	for i in ordine:
		var p := (punti[i] - c) * s
		var q := col[i] if i < col.size() else Color(0.7, 1, 0.5)
		st.set_color(Color(quale / 16.0, 1.0 - smoothstep(0.2, 0.6, q.g), clampf(0.95 - q.r, 0.0, 1.0), OSSO / 8.0))
		st.set_uv(Vector2(p.x + p.z * 0.7, p.y + p.z * 0.35))
		st.set_normal(Vector3(-nor[i].x, nor[i].z, nor[i].y))
		st.add_vertex(Vector3(-p.x, p.z, p.y))


## Le spade dei caduti, lunghe 1 con la punta in +Y: la diritta, la ricurva, la spezzata.
static func _spada(quale: int) -> Array:
	var sp := func(punti: Array, raggi: Array, piatta: float, scotta: float, radice: float, lati := 4, pelle := FERRO) -> Array:
		return AliLampo._spina(punti, raggi, piatta, scotta, radice, lati, pelle)
	var tri: Array = []
	match quale:
		0: tri = sp.call([Vector3(0, -0.19, 0), Vector3(0, 0.05, 0), Vector3(0, 0.34, 0), Vector3(0, 0.44, 0), Vector3(0, 0.5, 0)], [0.046, 0.042, 0.037, 0.030, 0.0], 0.24, 0.95, 0.35)
		1: tri = sp.call([Vector3(0.0, -0.19, 0), Vector3(0.010, -0.02, 0), Vector3(0.004, 0.16, 0), Vector3(-0.022, 0.33, 0), Vector3(-0.055, 0.43, 0), Vector3(-0.105, 0.5, 0)], [0.036, 0.042, 0.050, 0.058, 0.040, 0.0], 0.20, 0.95, 0.35)
		_: tri = sp.call([Vector3(0, -0.19, 0), Vector3(0, 0.08, 0), Vector3(0.004, 0.25, 0), Vector3(-0.022, 0.285, 0), Vector3(-0.030, 0.345, 0)], [0.058, 0.055, 0.052, 0.030, 0.0], 0.22, 0.95, 0.35)
	# la guardia, il manico fasciato, il pomo
	match quale:
		0: tri.append_array(sp.call([Vector3(-0.115, -0.170, 0), Vector3(-0.06, -0.200, 0), Vector3(0.06, -0.200, 0), Vector3(0.115, -0.170, 0)], [0.012, 0.020, 0.020, 0.012], 1.0, 0.0, 0.5, 6, BRONZO))
		1: tri.append_array(sp.call([Vector3(0, -0.212, 0), Vector3(0, -0.186, 0)], [0.078, 0.078], 0.72, 0.0, 0.5, 9, BRONZO))
		_: tri.append_array(sp.call([Vector3(-0.100, -0.205, 0), Vector3(0.0, -0.196, 0), Vector3(0.070, -0.208, 0)], [0.016, 0.024, 0.015], 1.0, 0.0, 0.7, 6, BRONZO))
	tri.append_array(sp.call([Vector3(0, -0.42, 0), Vector3(0, -0.31, 0), Vector3(0, -0.20, 0)], [0.019, 0.022, 0.020], 0.85, 0.0, 0.5, 6, TELA))
	tri.append_array(sp.call([Vector3(0, -0.475, 0), Vector3(0, -0.445, 0), Vector3(0, -0.415, 0)], [0.014, 0.034, 0.018], 0.9, 0.0, 0.4, 6, BRONZO))
	return tri


## I corvi dell'aura: il giro lo fa lo shader dello stormo (corvo.gdshader). La brace negli orli delle penne, sennò di notte non ci sono.
static func _stormo(tinta: Color) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Corvi.forma("volo")
	mm.instance_count = 5
	for i in range(5):
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * [0.95, 0.80, 0.88, 0.74, 0.92][i]), Vector3(0, [0.95, 1.95, 1.40, 2.45, 0.65][i], 0)))
		mm.set_instance_custom_data(i, Color(i / 5.0, [1.30, 1.45, 1.20, 1.0, 1.6][i], [1.7, -1.4, 1.9, -1.7, 1.5][i], 0.10))
	var chiave := "stormo" + (tinta.to_html() if tinta.a > 0.0 else "")
	if not _mat.has(chiave):
		var m := Corvi._materiale(Color(0.085, 0.082, 0.098), 11.0, 0.7, false)
		m.set_shader_parameter("acceso", Color(0.50, 0.09, 0.03))
		m.set_shader_parameter("riflesso", Color(0.22, 0.17, 0.21))
		if tinta.a > 0.0:
			var g: Color = _gradi(tinta)[0]
			m.set_shader_parameter("acceso", g * 0.78)
			m.set_shader_parameter("riflesso", Color(0.18, 0.17, 0.18).lerp(g, 0.14))
		_mat[chiave] = m
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat[chiave]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	return mi
