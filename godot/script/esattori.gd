class_name Esattori
extends Node3D
## I tre Esattori (note/storia.md): Rong dei volti, Hao dei nomi, Nuo della parola. Sono i boss più grandi del gioco: diciannove, trenta e sessantacinque metri. Per ora non si
## combattono: compaiono (apparizioni.gd), e quindi non hanno vita, bersaglio né ostacoli. Le forme le scolpisce tools/effetti/esattori.py, i materiali sono shader/esa_*.gdshader.
##
##     var e := Esattori.crea("rong", {"volto": {"modello": "base_donna", "asp": {…}}, "copia": figura})
##     add_child(e); e.entra(2.5); … ; e.parla(4.0); … ; e.esci(2.0)      (alla fine si toglie da solo)
##
## Il davanti è +z. Una figura intera sono quaranta-sessanta disegni e 0,6-0,9 milioni di triangoli: una alla volta, e nessuna fa ombra (sono così grandi che la loro ombra coprirebbe tutto).

const ALTE := {"rong": 25.0, "hao": 34.0, "nuo": 66.0}
const ORO := Color(0.95, 0.60, 0.20)
const UMORI := ["riso", "ira", "pianto", "urlo", "sonno"]

static var _forme: Dictionary = {}
static var _shader: Dictionary = {}
static var _teste: Dictionary = {}

signal rintocco                         # Nuo: la campana ha appena suonato (chi vuole scuote la visuale)

var chi := "rong"
var opz := {}
var comparsa := 0.0
var presenza := 1.0                     # quanto si agita: sale quando parla
var guarda := Vector3.INF               # dove guarda (nel mondo): di solito chi gioca
var _mat: Array[ShaderMaterial] = []
var _luci: Array = []                   # [OmniLight3D, energia]
var _t := 0.0
var _parla := 0.0
var _batte := 0.0                       # Nuo: secondi dall'ultimo rintocco
var _corpo: Node3D
var _testa: Node3D
var _gira: Array = []                   # [nodo, asse, radianti al secondo]
var _mani: Array = []                   # [nodo, posizione, ampiezza, fase]
var _fili: Array = []                   # [cilindro, nodo della mano, punta, nodo della copia, punto]
var _volti: Array = []                  # Rong: le maschere che si prova, una alla volta
var _ruota: Node3D
var _batacchio: Node3D
var _tween: Tween
var _faccia_ora := -1
var _cambia := 0.0


static func crea(quale: String, opzioni := {}) -> Esattori:
	var e := Esattori.new()
	e.chi = quale
	e.opz = opzioni
	return e


func _ready() -> void:
	match chi:
		"rong": _rong()
		"hao": _hao()
		"nuo": _nuo()
	_aggiorna()


# ------------------------------------------------------------------ attrezzi
static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var scena: Node = (load("res://modelli/esattori.glb") as PackedScene).instantiate()
		for n in scena.find_children("*", "MeshInstance3D", true, false):
			_forme[String(n.name)] = (n as MeshInstance3D).mesh
		scena.free()
	return _forme.get(nome)


func _materia(shader: String, valori := {}) -> ShaderMaterial:
	if not _shader.has(shader):
		_shader[shader] = load("res://shader/%s.gdshader" % shader)
	var m := ShaderMaterial.new()
	m.shader = _shader[shader]
	for k in valori:
		m.set_shader_parameter(k, valori[k])
	m.set_shader_parameter("alta", ALTE[chi])
	_mat.append(m)
	return m


func _pezzo(che: Variant, m: Material, dove: Node3D, pos := Vector3.ZERO, gradi := Vector3.ZERO, misura := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = forma(che) if che is String else che
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = gradi
	mi.scale = misura
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 6.0
	mi.lod_bias = 2.5
	dove.add_child(mi)
	return mi


func _nodo(dove: Node3D, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	dove.add_child(n)
	return n


## Tante volte la stessa forma: [Transform3D], e per ognuna i quattro numeri che legge lo shader.
func _tante(che: Variant, m: Material, dove: Node3D, posti: Array[Transform3D], numeri: Array[Color]) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = forma(che) if che is String else che
	mm.instance_count = posti.size()
	for i in range(posti.size()):
		mm.set_instance_transform(i, posti[i])
		mm.set_instance_custom_data(i, numeri[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 6.0
	dove.add_child(mi)
	return mi


func _lume(pos: Vector3, colore: Color, energia: float, raggio: float, dove: Node3D = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = colore
	l.omni_range = raggio
	l.omni_attenuation = 1.1
	l.shadow_enabled = false
	l.light_specular = 0.6
	(dove if dove != null else self as Node3D).add_child(l)
	_luci.append([l, energia])
	return l


## Un tubo lungo una curva (raggi della ruota, archi d'oro).
static func _tubo(punti: Array, r: float, lati := 8, punta := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(punti.size()):
		var p: Vector3 = punti[i]
		var v: Vector3 = ((punti[mini(i + 1, punti.size() - 1)] as Vector3) - (punti[maxi(i - 1, 0)] as Vector3)).normalized()
		var a := v.cross(Vector3(0.13, 0.21, 0.97)).normalized()
		var b := v.cross(a)
		var t := float(i) / maxf(punti.size() - 1.0, 1.0)
		for k in range(lati + 1):
			var g := TAU * k / lati
			var n := a * cos(g) + b * sin(g)
			st.set_normal(n)
			st.set_uv(Vector2(float(k) / lati, t))
			st.set_color(Color(1, 0, 0.4, 1))
			st.add_vertex(p + n * r * lerpf(1.0, punta, t))
	for i in range(punti.size() - 1):
		for k in range(lati):
			var o := i * (lati + 1) + k
			for j in [o, o + lati + 1, o + 1, o + 1, o + lati + 1, o + lati + 2]:
				st.add_index(j)
	return st.commit()


## Un solido di rotazione: f(t) = (raggio, altezza).
static func _tornio(f: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(25):
		var q: Vector2 = f.call(j / 24.0)
		for i in range(41):
			var a := TAU * i / 40.0
			st.set_normal(Vector3(sin(a), 0.3, cos(a)).normalized())
			st.set_uv(Vector2(i / 40.0, j / 24.0))
			st.set_color(Color(0.4, 1, 0, 1))
			st.add_vertex(Vector3(sin(a) * q.x, q.y, cos(a) * q.x))
	for j in range(24):
		for i in range(40):
			var o := j * 41 + i
			for k in [o, o + 41, o + 1, o + 1, o + 41, o + 42]:
				st.add_index(k)
	return st.commit()


## Una striscia di stoffa lungo una curva: `largo` è un vettore per punto (da un orlo all'altro). UV.x di traverso, UV.y in lungo. `metri`: UV.x = metri lungo, UV.y di traverso (i rotoli).
static func _striscia(punti: Array, larghi: Array, metri := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var fatto := 0.0
	for i in range(punti.size()):
		if i > 0:
			fatto += (punti[i] as Vector3).distance_to(punti[i - 1])
		var v: Vector3 = ((punti[mini(i + 1, punti.size() - 1)] as Vector3) - (punti[maxi(i - 1, 0)] as Vector3)).normalized()
		var n := v.cross(larghi[i] as Vector3).normalized()
		for k in range(5):
			var u := k / 4.0
			st.set_normal(n)
			st.set_uv(Vector2(fatto, u) if metri else Vector2(u, float(i) / (punti.size() - 1.0)))
			st.set_color(Color(0.8 + 0.2 * sin(u * PI), 0.0 if (k == 0 or k == 4) and not metri else 1.0, 0.0, 1.0))
			st.add_vertex((punti[i] as Vector3) + (larghi[i] as Vector3) * (u - 0.5))
	for i in range(punti.size() - 1):
		for k in range(4):
			var o := i * 5 + k
			for j in [o, o + 5, o + 1, o + 1, o + 5, o + 6]:
				st.add_index(j)
	return st.commit()


## Un guscio a cono per il fumo: UV.y 0 in basso, 1 in alto.
static func _guscio(r0: float, r1: float, h: float, piatto := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 48
	var nv := 14
	for j in range(nv + 1):
		for i in range(nu + 1):
			var a := TAU * i / nu
			var v := float(j) / nv
			var r := lerpf(r0, r1, pow(v, 0.7))
			st.set_normal(Vector3(sin(a), (r0 - r1) / h, cos(a)).normalized())
			st.set_uv(Vector2(float(i) / nu, v))
			st.add_vertex(Vector3(sin(a) * r, v * h, cos(a) * r * piatto))
	for j in range(nv):
		for i in range(nu):
			var o := j * (nu + 1) + i
			for k in [o, o + nu + 1, o + 1, o + 1, o + nu + 1, o + nu + 2]:
				st.add_index(k)
	return st.commit()


func _sciame(quanti: int, valori: Dictionary) -> MultiMeshInstance3D:
	var dado := RandomNumberGenerator.new()
	dado.seed = 7 + quanti
	var posti: Array[Transform3D] = []
	var num: Array[Color] = []
	for i in range(quanti):
		posti.append(Transform3D.IDENTITY)
		num.append(Color(dado.randf(), dado.randf(), dado.randf(), dado.randf()))
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mi := _tante(q, _materia("esa_sciame", valori), self, posti, num)
	mi.custom_aabb = AABB(Vector3(-40, -5, -40), Vector3(80, 90, 80))
	return mi


func _aureola(dove: Node3D, pos: Vector3, lato: float, valori: Dictionary) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(lato, lato)
	var mi := _pezzo(q, _materia("esa_aureola", valori), dove, pos)
	mi.sorting_offset = -30.0
	return mi


## Una mano: `dita` dove vanno le dita (z della forma), `palmo` dove guarda il palmo (y della forma). `specchio`: la sinistra.
func _mano(nome: String, m: Material, dove: Node3D, pos: Vector3, dita: Vector3, palmo: Vector3, misura: float, specchio: bool) -> Node3D:
	var z := dita.normalized()
	var y := (palmo - z * palmo.dot(z)).normalized()
	var x := y.cross(z)
	var n := _nodo(dove, pos)
	n.basis = Basis(x, y, z)
	_pezzo(nome, m, n, Vector3.ZERO, Vector3.ZERO, Vector3(-misura if specchio else misura, misura, misura))
	return n


## La testa vera di un personaggio (il volto di chi gioca), ferma e alta uno: solo i triangoli che seguono l'osso della testa, coi lineamenti scelti. [[Mesh, nome], …]
static func _testa_di(modello: String, asp: Dictionary) -> Array:
	var chiave := modello + str(asp.get("vis", []))
	if _teste.has(chiave):
		return _teste[chiave]
	var scena: Node3D = Personaggio._scena(modello).instantiate()
	var sk: Skeleton3D = scena.find_children("*", "Skeleton3D", true, false)[0]
	var testa := sk.find_bone("head")
	var origine := sk.get_bone_global_rest(testa).origin
	var out := []
	var nomi: Array = Aspetto.tabelle().get("lineamenti", [])
	var vis: Array = asp.get("vis", [])
	for n in sk.get_children():
		var mi := n as MeshInstance3D
		if mi == null or not String(mi.name) in ["personaggio", "occhi", "ciglia", "sopracciglia"]:
			continue
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var pesi: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var ossa: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var per := pesi.size() / v.size()
		var am := mi.mesh as ArrayMesh
		if am != null:
			var chiavi := am.surface_get_blend_shape_arrays(0)
			for i in range(mini(nomi.size(), vis.size())):
				var f := mi.find_blend_shape_by_name("viso_" + String(nomi[i].id))
				var q := float(vis[i]) * 0.1
				if f < 0 or f >= chiavi.size() or is_zero_approx(q):
					continue
				var bv: PackedVector3Array = chiavi[f][Mesh.ARRAY_VERTEX]
				var relativa := am.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE
				for k in range(v.size()):
					v[k] += (bv[k] if relativa else bv[k] - v[k]) * q
		# quali ossa contano come testa (nella pelle gli indici sono quelli dei suoi legami)
		var buoni := {}
		for b in range(mi.skin.get_bind_count() if mi.skin != null else 0):
			var nome_osso := String(mi.skin.get_bind_name(b))
			var i_osso := sk.find_bone(nome_osso) if nome_osso != "" else mi.skin.get_bind_bone(b)
			if i_osso == testa:
				buoni[b] = true
		if buoni.is_empty():
			buoni[testa] = true
		var tutto := String(mi.name) != "personaggio"
		var tieni := PackedByteArray()
		tieni.resize(v.size())
		for k in range(v.size()):
			var q := 0.0
			for j in range(per):
				if buoni.has(ossa[k * per + j]):
					q += pesi[k * per + j]
			tieni[k] = 1 if tutto or q > 0.30 else 0
			v[k] = (v[k] - origine)
		var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var nuovi := PackedInt32Array()
		for k in range(0, ind.size(), 3):
			if tieni[ind[k]] and tieni[ind[k + 1]] and tieni[ind[k + 2]]:
				nuovi.append_array([ind[k], ind[k + 1], ind[k + 2]])
		var sole := []
		sole.resize(Mesh.ARRAY_MAX)
		for k in [Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]:
			sole[k] = arr[k]
		sole[Mesh.ARRAY_VERTEX] = v
		sole[Mesh.ARRAY_INDEX] = nuovi
		arr = sole
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.append([m, String(mi.name), mi.mesh.surface_get_material(0)])
	scena.free()
	_teste[chiave] = out
	return out


## Il volto grande: la testa di `modello` in porcellana. `misura`: quanti metri è alta la testa vera moltiplicata.
func _volto(dove: Node3D, modello: String, asp: Dictionary, misura: float, valori: Dictionary) -> Node3D:
	var n := _nodo(dove)
	for voce in _testa_di(modello, asp):
		var orig := voce[2] as BaseMaterial3D
		var m: ShaderMaterial
		match voce[1]:
			"personaggio":
				m = _materia("esa_volto", valori)
				if orig != null:
					m.set_shader_parameter("dipinto", orig.albedo_texture)
					m.set_shader_parameter("rilievo_t", orig.normal_texture)
				var viso: Array = Aspetto.VISO.get(modello, Aspetto.VISO.base_uomo)
				m.set_shader_parameter("asse", viso[0])
				m.set_shader_parameter("occhi_u", viso[1])
				m.set_shader_parameter("occhi_v", viso[2])
				m.set_shader_parameter("misura", misura)
			"occhi":
				m = _materia("esa_materia", {"tipo": 0, "colore": Color(0.02, 0.02, 0.02), "acceso": valori.get("acceso", Color.WHITE), "bordo": 0.0})
				m.shader = _occhio()
				m.set_shader_parameter("colore", valori.get("acceso", Color.WHITE))
			_:
				m = _materia("esa_materia", {"tipo": 0, "colore": valori.get("ciglia", Color(0.02, 0.02, 0.025)), "bordo": 0.0})
		_pezzo(voce[0], m, n, Vector3(0, -0.115, -0.02) * misura, Vector3.ZERO, Vector3.ONE * misura)
	return n


func _occhio() -> Shader:
	if not _shader.has("esa_occhio"):
		_shader["esa_occhio"] = load("res://shader/esa_occhio.gdshader")
	return _shader["esa_occhio"]


# ------------------------------------------------------------------ Rong, l'Esattore dei Volti
func _rong() -> void:
	var rosso := Color(0.42, 0.012, 0.018)
	var fuoco := Color(1.0, 0.36, 0.08)
	_corpo = _nodo(self)
	var seta := _materia("esa_materia", {"tipo": 2, "colore": rosso, "colore_b": Color(0.75, 0.06, 0.04), "oro": ORO, "acceso": fuoco, "forza": 0.9, "vento": 0.55, "broccato": Vector2(76, 26), "bordo_col": Color(1.0, 0.35, 0.2), "bordo": 0.5})
	var manica := _materia("esa_materia", {"tipo": 2, "colore": Color(0.62, 0.58, 0.60), "colore_b": Color(0.55, 0.04, 0.05), "oro": ORO, "acceso": fuoco, "forza": 0.5, "vento": 0.35, "broccato": Vector2(20, 30), "bordo_col": Color(1.0, 0.6, 0.45), "bordo": 0.55})
	var lacca := _materia("esa_materia", {"tipo": 0, "colore": Color(0.80, 0.76, 0.74), "terzo": Color(0.48, 0.012, 0.02), "oro": ORO, "bordo_col": Color(1.0, 0.45, 0.3), "bordo": 0.4})
	var porc := _materia("esa_materia", {"tipo": 1, "colore": Color(0.86, 0.83, 0.82), "oro": ORO, "terzo": Color(0.86, 0.83, 0.82), "acceso": fuoco, "forza": 1.0, "bordo_col": Color(1.0, 0.55, 0.4), "bordo": 0.5, "misura": 1.9})
	_pezzo("rong_veste", seta, _corpo, Vector3(0, 9.75, 0))
	var busto := _nodo(_corpo, Vector3(0, 9.6, 0))
	_pezzo("rong_busto", _materia("esa_materia", {"tipo": 0, "colore": Color(0.20, 0.006, 0.010), "terzo": Color(0.84, 0.80, 0.78), "oro": ORO, "bordo_col": Color(1.0, 0.30, 0.18), "bordo": 0.6}), busto)
	_mani.append([busto, busto.position, Vector3(0.10, 0.14, 0.0), 0.0])
	for s: float in [1.0, -1.0]:
		_pezzo("rong_manica", manica, busto, Vector3.ZERO, Vector3.ZERO, Vector3(s, 1, 1))
		_pezzo("rong_manica_su", manica, busto, Vector3.ZERO, Vector3.ZERO, Vector3(s, 1, 1))
		# le mani che reggono i fili: il palmo in giù
		var m := _mano("mano_regge", porc, busto, Vector3(4.35 * s, 0.05, 7.0), Vector3(-0.22 * s, -0.10, 1.0), Vector3(-0.18 * s, -1.0, -0.1), 1.95, s > 0.0)
		_mani.append([m, m.position, Vector3(0.25, 0.55, 0.20), 1.3 if s > 0 else 0.0])
		# quelle di dietro, alzate: una faccia per mano, pronta da mettere
		var su := _mano("mano_aperta", porc, busto, Vector3(8.35 * s, 8.35, 0.95), Vector3(0.25 * s, 1.0, 0.25), Vector3(-0.35 * s, 0.1, 1.0), 1.55, s > 0.0)
		_mani.append([su, su.position, Vector3(0.20, 0.30, 0.25), 2.2 + s])
	# la testa: il volto di chi gioca, in porcellana, sotto la corona
	_testa = _nodo(busto, Vector3(0, 6.75, 0.15))
	var volto: Dictionary = opz.get("volto", {})
	_volti.append(_volto(_testa, String(volto.get("modello", "base_uomo")), volto.get("asp", {}), 13.6, {"acceso": Color(1.0, 0.42, 0.10), "smalto": Color(0.90, 0.87, 0.86), "labbra": Color(0.55, 0.01, 0.02), "ombra": Color(0.50, 0.02, 0.03), "crepe": 1.0}))
	_pezzo("rong_corona", lacca, _testa, Vector3(0, 0.10, 0), Vector3(-4, 0, 0))
	# le altre facce che si prova: cinque maschere, invisibili finché non tocca a loro
	var trucco := _materia("esa_materia", {"tipo": 1, "a_tanti": true, "colore": Color(0.88, 0.85, 0.83), "colore_b": Color(0.62, 0.015, 0.02), "oro": ORO, "terzo": Color.BLACK, "acceso": fuoco, "forza": 0.8, "dentro": 3.2, "bordo_col": Color(1.0, 0.55, 0.35), "bordo": 0.4, "misura": 1.8})
	for i in range(5):
		var q: Array[Transform3D] = [Transform3D(Basis().scaled(Vector3.ONE * 3.75), Vector3(0, -0.12, 0.72))]
		var c: Array[Color] = [Color(0.11 + 0.1 * i, float(i), 0.55, 0.0)]
		var f := _tante("faccia_" + UMORI[i], trucco, _testa, q, c)
		f.visible = false
		_volti.append(f)
	# le penne di fagiano: due archi lunghissimi, che frustano quando gira la testa
	var piuma := _materia("esa_materia", {"tipo": 5, "colore": Color(0.42, 0.20, 0.06), "colore_b": Color(0.10, 0.035, 0.015), "oro": Color(0.85, 0.66, 0.36), "acceso": Color(0.15, 0.95, 0.75), "forza": 0.8, "vento": 1.1, "ritmo": 0.9, "bordo_col": Color(1.0, 0.6, 0.3), "bordo": 0.3})
	for s: float in [1.0, -1.0]:
		var punti := []
		var larghi := []
		for i in range(41):
			var t := i / 40.0
			punti.append(Vector3(s * (0.9 + 5.2 * pow(t, 0.8) + 5.0 * t * t), 2.6 + 9.6 * sin(t * 2.15) - 1.2 * t, 0.3 - 1.6 * t + 1.4 * t * t))
			larghi.append(Vector3(0.18 * s, 0.32, 0.9).normalized() * 1.05 * (0.55 + 0.45 * sin(PI * minf(1.0, t * 1.02 + 0.10))))
		_pezzo(_striscia(punti, larghi), piuma, _testa)
	# la ruota dei volti
	_ruota = _nodo(_corpo, Vector3(0, 16.2, -2.6))
	var oro := _materia("esa_materia", {"tipo": 0, "colore": ORO, "oro": ORO, "bordo_col": Color(1.0, 0.55, 0.2), "bordo": 0.5})
	var per_umore := {}
	var n_caso := 0
	for giro: Array in [[4.9, 9, 100.0, 1.75], [7.2, 13, 106.0, 2.0], [9.9, 17, 110.0, 2.35]]:
		var arco := []
		for i in range(61):
			var a := deg_to_rad(lerpf(-float(giro[2]) - 4.0, float(giro[2]) + 4.0, i / 60.0))
			arco.append(Vector3(sin(a), cos(a), 0) * (float(giro[0]) - 0.72 * float(giro[3])))
		_pezzo(_tubo(arco, 0.11), oro, _ruota)
		for i in range(int(giro[1])):
			var a := deg_to_rad(lerpf(-float(giro[2]), float(giro[2]), i / (float(giro[1]) - 1.0)))
			var u := (i * 3 + n_caso) % 5
			var v := Vector3(sin(a), cos(a), 0)
			var b := (Basis(Vector3.BACK, -a) * Basis(Vector3.RIGHT, 0.10)).scaled(Vector3.ONE * float(giro[3]))
			if not per_umore.has(u):
				per_umore[u] = [[] as Array[Transform3D], [] as Array[Color]]
			per_umore[u][0].append(Transform3D(b, v * float(giro[0]) + Vector3(0, 0, 0.35 * sin(i * 2.1))))
			per_umore[u][1].append(Color(fposmod(n_caso * 0.6180, 1.0), float(u), fposmod(n_caso * 0.37, 1.0), 0.0))
			n_caso += 1
			if giro[1] == 17:
				_pezzo(_tubo([v * 3.0, v * 6.5, v * 11.4], 0.075, 6, 0.4), oro, _ruota, Vector3(0, 0, -0.25))
	for u in per_umore:
		_tante("faccia_" + UMORI[u], trucco, _ruota, per_umore[u][0], per_umore[u][1])
	_aureola(_ruota, Vector3(0, 0.6, -1.6), 62.0, {"tipo": 0, "colore": Color(0.80, 0.045, 0.015), "colore_b": Color(1.0, 0.46, 0.12), "forza": 1.0})
	# le lunghe maniche d'acqua: quattro nastri di seta che gli girano attorno
	var acqua := _materia("esa_materia", {"tipo": 2, "colore": Color(0.60, 0.02, 0.03), "colore_b": Color(0.9, 0.2, 0.1), "oro": ORO, "acceso": fuoco, "forza": 0.6, "vento": 1.7, "ritmo": 0.8, "broccato": Vector2(4, 60), "bordo_col": Color(1.0, 0.4, 0.25), "bordo": 0.7})
	for i in range(4):
		var punti := []
		var larghi := []
		var s := 1.0 if i % 2 == 0 else -1.0
		var su := i < 2
		for k in range(81):
			var t := k / 80.0
			var a := s * lerpf(2.9, 1.05 if su else 1.35, t)
			var r := lerpf(2.6, 15.0 if su else 13.0, pow(t, 0.9))
			punti.append(Vector3(sin(a) * r, 12.5 + sin(t * 6.5 + i * 1.3) * (2.2 + t) + t * (7.0 if su else -8.5), cos(a) * r * 0.8 - 1.0))
			larghi.append((Vector3(0, 1, 0) + Vector3(sin(t * 9.0 + i), 0, cos(t * 7.0)) * 0.55).normalized() * lerpf(0.9, 2.1, t))
		_pezzo(_striscia(punti, larghi), acqua, _corpo)
	_copia_ai_fili()
	# il sipario che brucia ai piedi, le foglie d'oro e i petali, le faville
	for k in range(2):
		_pezzo(_guscio(8.0 + 3.0 * k, 11.0 + 4.5 * k, 5.0 + 2.0 * k, 0.8), _materia("esa_fumo", {"colore": Color(0.05, 0.004, 0.006, 0.80), "orlo": Color(1.0, 0.22, 0.05), "forza": 1.6, "grana": 0.42, "sale": 0.9, "denso": 0.48}), self, Vector3(0, -0.4, 0))
	_sciame(420, {"tipo": 0, "colore": Color(1.0, 0.62, 0.18), "colore_b": Color(0.95, 0.06, 0.05), "forza": 0.75, "raggi": Vector2(17, 6), "alte": Vector2(24, -1), "giri": 0.45, "vita": 13.0, "grande": 0.20})
	_sciame(260, {"tipo": 2, "colore": Color(1.0, 0.42, 0.10), "colore_b": Color(1.0, 0.7, 0.3), "forza": 1.3, "raggi": Vector2(9, 13), "alte": Vector2(0, 26), "giri": 0.3, "vita": 7.0, "grande": 0.10})
	_lume(Vector3(-5.5, 21.0, 8.5), Color(1.0, 0.88, 0.76), 5.5, 26.0)
	_lume(Vector3(0, 17.0, -1.2), Color(1.0, 0.55, 0.30), 6.0, 22.0)
	_lume(Vector3(-9, 5.0, 7.0), Color(1.0, 0.45, 0.30), 4.0, 20.0)
	_lume(Vector3(9, 6.0, 7.0), Color(1.0, 0.42, 0.28), 3.0, 20.0)


## Appesa ai fili c'è una figura uguale a chi gioca (opz.copia): la testa bassa, i piedi che non toccano.
func _copia_ai_fili() -> void:
	var copia: Node3D = opz.get("copia")
	if copia == null:
		return
	var perno := _nodo(self, Vector3(0, 2.7, 9.6))
	_lume(Vector3(0.6, 2.6, 2.4), Color(1.0, 0.90, 0.80), 3.2, 6.5, perno)
	perno.add_child(copia)
	copia.position = Vector3.ZERO
	_mani.append([perno, perno.position, Vector3(0.35, 0.30, 0.25), 0.7])
	var rosso := _materia("esa_filo", {"colore": Color(1.0, 0.05, 0.03), "forza": 1.5})
	var ci := CylinderMesh.new()
	ci.top_radius = 0.022
	ci.bottom_radius = 0.022
	ci.height = 1.0
	ci.radial_segments = 6
	ci.rings = 1
	# dalle punte dei ditali (nelle misure della mano) ai punti della figura
	var punte := [Vector3(-0.72, 1.18, 0.86), Vector3(-0.36, 0.78, 1.52), Vector3(-0.16, 1.28, 1.22), Vector3(0.24, 0.96, 1.38), Vector3(0.70, 0.52, 1.18)]
	var su_di_lei := [Vector3(0.05, 1.95, 0), Vector3(0.24, 1.62, 0), Vector3(0.45, 1.30, 0.1), Vector3(0.62, 1.05, 0.1), Vector3(0.18, 0.62, 0.1)]
	for lato in range(2):
		var mano: Node3D = _mani[1 + lato * 2][0]
		var s := 1.0 if lato == 0 else -1.0
		for k in range(5):
			var f := _pezzo(ci, rosso, self)
			f.top_level = true
			var p: Vector3 = punte[k]
			var q: Vector3 = su_di_lei[k]
			_fili.append([f, mano, Vector3(p.x * (-s), p.y, p.z) * 1.95, perno, Vector3(q.x * s, q.y, q.z)])


## Si cambia faccia: un colpo di manica, e sotto ce n'è un'altra. -1 = la prossima; 0 è quella di chi gioca.
func cambia_faccia(quale := -1) -> void:
	if _volti.is_empty():
		return
	_faccia_ora = (maxi(_faccia_ora, 0) + 1) % _volti.size() if quale < 0 else quale
	for i in range(_volti.size()):
		(_volti[i] as Node3D).visible = i == _faccia_ora
	_cambia = 1.0


# ------------------------------------------------------------------ Hao, l'Esattrice dei Nomi
func _hao() -> void:
	var lume := Color(0.16, 1.0, 0.74)
	var ambra := Color(0.80, 0.56, 0.24)
	_corpo = _nodo(self)
	var vita := 17.0
	var veste := _materia("esa_materia", {"tipo": 2, "colore": Color(0.010, 0.070, 0.066), "colore_b": Color(0.02, 0.26, 0.22), "oro": ambra, "acceso": lume, "forza": 0.5, "vento": 0.0, "broccato": Vector2(20, 24), "bordo_col": Color(0.2, 0.9, 0.75), "bordo": 0.55})
	var lacca := _materia("esa_materia", {"tipo": 0, "colore": Color(0.012, 0.085, 0.080), "terzo": Color(0.80, 0.84, 0.80), "oro": ambra, "bordo_col": Color(0.25, 0.95, 0.80), "bordo": 0.55})
	var capelli := _materia("esa_materia", {"tipo": 0, "colore": Color(0.010, 0.012, 0.016), "terzo": Color(0.03, 0.55, 0.42), "terzo_luce": 1.6, "oro": ambra, "bordo_col": Color(0.25, 0.95, 0.85), "bordo": 0.8})
	var giada := _materia("esa_materia", {"tipo": 1, "colore": Color(0.78, 0.86, 0.82), "oro": ambra, "terzo": Color(0.7, 0.8, 0.75), "acceso": lume, "forza": 0.7, "bordo_col": Color(0.35, 1.0, 0.85), "bordo": 0.6, "misura": 1.8})
	# la veste: tavolette a file, come le tegole di una pagoda. Sotto, un cono buio
	var profilo := func(y: float) -> float: return 1.65 + 8.2 * pow(clampf((vita - y) / vita, 0.0, 1.0), 1.55)
	var dado := RandomNumberGenerator.new()
	dado.seed = 1127
	var posti: Array[Transform3D] = []
	var num: Array[Color] = []
	var file := 17
	for i in range(file):
		var t := float(i) / (file - 1)
		var y := lerpf(vita + 0.55, 2.4, t)
		var r: float = profilo.call(y)
		var lunga := lerpf(1.55, 2.95, t)
		var quante := int(TAU * r / (0.245 * lunga))
		var pende := atan2(float(profilo.call(y - lunga)) - r, lunga)
		for k in range(quante):
			var a := TAU * (k + 0.5 * (i % 2)) / quante
			var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -pende - 0.05 + dado.randf_range(-0.02, 0.05)) * Basis(Vector3.BACK, dado.randf_range(-0.03, 0.03))
			posti.append(Transform3D(b.scaled(Vector3.ONE * lunga * dado.randf_range(0.94, 1.08)), Vector3(sin(a) * r, y, cos(a) * r)))
			num.append(Color(dado.randf(), t, float(k) / quante, pende))
	_tante("tavoletta", _materia("esa_tavolette", {"acceso": lume, "forza": 1.0}), _corpo, posti, num)
	var cono := _tornio(func(t: float) -> Vector2: return Vector2(maxf(float(profilo.call(lerpf(vita + 0.4, -0.4, t))) - 0.45, 1.0), lerpf(vita + 0.4, -0.4, t)))
	_pezzo(cono, _materia("esa_materia", {"tipo": 0, "colore": Color(0.004, 0.010, 0.010), "bordo": 0.0}), _corpo)
	var busto := _nodo(_corpo, Vector3(0, vita, 0))
	_mani.append([busto, busto.position, Vector3(0.15, 0.16, 0.0), 0.0])
	_pezzo("hao_busto", lacca, busto)
	for s: float in [1.0, -1.0]:
		for q: Array in [["hao_manica_1", Vector3(8.0, 4.6, 6.4), Vector3(0.10, 0.10, 1.0), Vector3(-0.55, 0.75, 0.1), "mano_pennello", 1.7], ["hao_manica_2", Vector3(9.6, 10.3, 1.7), Vector3(0.25, 1.0, 0.25), Vector3(-0.35, 0.0, 1.0), "mano_aperta", 1.7], ["hao_manica_3", Vector3(2.9, -0.45, 7.2), Vector3(-0.15, -0.02, 1.0), Vector3(0.0, 1.0, 0.12), "mano_aperta", 1.7]]:
			_pezzo(q[0], veste, busto, Vector3.ZERO, Vector3.ZERO, Vector3(s, 1, 1))
			var p: Vector3 = q[1]
			var d: Vector3 = q[2]
			var g: Vector3 = q[3]
			var m := _mano(q[4], giada, busto, Vector3(p.x * s, p.y, p.z), Vector3(d.x * s, d.y, d.z), Vector3(g.x * s, g.y, g.z), q[5], s > 0.0)
			_mani.append([m, m.position, Vector3(0.18, 0.30, 0.18), _mani.size() * 1.7])
			if q[4] == "mano_pennello":
				# il pennello grande, tenuto diritto come si tiene per scrivere
				_pezzo("pennello", _pennello(lume), busto, Vector3((p.x - 0.55) * s, p.y + 0.35, p.z + 1.05), Vector3(178.0, 0, 9.0 * s), Vector3.ONE * 1.25)
			elif q[0] == "hao_manica_2":
				_pezzo("sigillo", _materia("esa_materia", {"tipo": 0, "colore": Color(0.10, 0.62, 0.46), "oro": Color(0.16, 0.74, 0.55), "bordo_col": Color(0.4, 1.0, 0.8), "bordo": 1.1}), m, Vector3(0, 2.2, 0.2), Vector3(90, 0, 0), Vector3.ONE * 1.5)
	_testa = _nodo(busto, Vector3(0, 8.05, 0.15))
	_volto(_testa, "base_donna", {}, 12.4, {"acceso": Color(0.35, 1.0, 0.85), "smalto": Color(0.80, 0.88, 0.85), "labbra": Color(0.01, 0.10, 0.09), "ombra": Color(0.01, 0.16, 0.14), "crepe": 0.35, "lacrime": 1.0})
	_pezzo("hao_chioma", capelli, _testa, Vector3(0, 0.10, -0.05))
	# l'aureola di pennelli
	var raggi: Array[Transform3D] = []
	var rn: Array[Color] = []
	for i in range(19):
		var a := deg_to_rad(lerpf(-112.0, 112.0, i / 18.0))
		var v := Vector3(sin(a), cos(a), 0)
		var l := 1.30 + (0.28 if i % 2 == 0 else 0.0)
		raggi.append(Transform3D(Basis(Vector3.BACK, -a).scaled(Vector3.ONE * l), v * (4.0 + 3.0 * l) + Vector3(0, 0, -1.7)))
		rn.append(Color(0.3, 0, 0.5, 0))
	_ruota = _nodo(_testa, Vector3(0, 0.2, 0))
	_tante("pennello", _pennello(lume), _ruota, raggi, rn)
	var oro := _materia("esa_materia", {"tipo": 0, "colore": ambra, "oro": ambra, "bordo_col": Color(0.6, 1.0, 0.7), "bordo": 0.4})
	for r: float in [4.3, 6.0]:
		var arco := []
		for i in range(61):
			var a := deg_to_rad(lerpf(-116.0, 116.0, i / 60.0))
			arco.append(Vector3(sin(a) * r, cos(a) * r, -1.7))
		_pezzo(_tubo(arco, 0.10), oro, _ruota)
	_aureola(_ruota, Vector3(0, 0, -3.2), 40.0, {"tipo": 1, "colore": lume, "colore_b": Color(0.2, 0.8, 1.0), "forza": 0.95})
	# i registri srotolati: tre anelli che girano, ognuno storto a modo suo
	for q: Array in [[11.8, 12.5, Vector3(14, 0, -9), 0.16, 2.3], [15.2, 19.5, Vector3(-10, 0, 13), -0.11, 1.8], [18.6, 7.0, Vector3(6, 0, 5), 0.08, 2.9]]:
		var punti := []
		var larghi := []
		for i in range(181):
			var a := TAU * i / 180.0 * 0.965
			punti.append(Vector3(sin(a), 0, cos(a)) * (float(q[0]) + 0.5 * sin(a * 3.0)))
			larghi.append((Vector3.UP + Vector3(sin(a), 0, cos(a)) * 0.35).normalized() * float(q[4]))
		var perno := _nodo(self, Vector3(0, q[1], 0))
		perno.rotation_degrees = q[2]
		var anello := _pezzo(_striscia(punti, larghi, true), _materia("esa_rotolo", {"acceso": lume, "forza": 1.0, "largo": q[4], "corre": 0.5 + 0.1 * float(q[4])}), perno)
		_gira.append([anello, Vector3.UP, q[3]])
	# l'inchiostro che sale da terra, i nomi che lasciano la terra
	for k in range(3):
		_pezzo(_guscio(9.5 + 3.2 * k, 12.5 + 5.0 * k, 6.0 + 2.5 * k), _materia("esa_fumo", {"colore": Color(0.002, 0.012, 0.014, 0.88), "orlo": Color(0.08, 0.75, 0.58), "forza": 1.1, "grana": 0.30, "sale": 0.55, "denso": 0.50}), self, Vector3(0, -0.5, 0))
	_sciame(420, {"tipo": 1, "colore": lume, "colore_b": Color(0.55, 1.0, 0.80), "forza": 0.85, "raggi": Vector2(27, 12), "alte": Vector2(-0.5, 29), "giri": 0.8, "vita": 16.0, "grande": 0.30})
	_sciame(200, {"tipo": 2, "colore": Color(0.3, 1.0, 0.8), "colore_b": Color(0.9, 0.8, 0.4), "forza": 1.0, "raggi": Vector2(8, 16), "alte": Vector2(0, 30), "giri": -0.3, "vita": 10.0, "grande": 0.10})
	_lume(Vector3(0, 25.0, 9.0), Color(0.88, 1.0, 0.95), 7.0, 26.0)
	_lume(Vector3(-9, 10.0, 11.0), Color(0.55, 1.0, 0.85), 5.0, 26.0)
	_lume(Vector3(9, 6.0, 11.0), Color(0.70, 1.0, 0.85), 5.0, 26.0)
	_lume(Vector3(0, 27.0, -4.0), Color(0.45, 1.0, 0.85), 4.0, 22.0)


var _mat_pennello: ShaderMaterial
func _pennello(lume: Color) -> ShaderMaterial:
	if _mat_pennello == null:
		_mat_pennello = _materia("esa_materia", {"tipo": 0, "colore": Color(0.50, 0.38, 0.19), "oro": Color(0.70, 0.50, 0.24), "terzo": Color(0.006, 0.02, 0.02), "terzo_luce": 0.0, "acceso": lume, "bordo_col": Color(0.35, 1.0, 0.85), "bordo": 0.8})
	return _mat_pennello


# ------------------------------------------------------------------ Nuo, l'Esattore delle Parole
func _nuo() -> void:
	var luna := Color(1.0, 0.80, 0.46)
	_corpo = _nodo(self)
	var roccia := _materia("esa_materia", {"tipo": 4, "colore": Color(0.050, 0.055, 0.085), "colore_b": Color(0.095, 0.090, 0.130), "oro": Color(0.62, 0.44, 0.20), "acceso": luna, "forza": 0.9, "bordo_col": Color(0.50, 0.62, 1.0), "bordo": 0.7, "grana": 0.30})
	var bronzo := _materia("esa_materia", {"tipo": 3, "colore": Color(0.30, 0.19, 0.085), "colore_b": Color(0.045, 0.150, 0.125), "oro": Color(0.90, 0.60, 0.25), "acceso": luna, "forza": 1.0, "bordo_col": Color(0.60, 0.72, 1.0), "bordo": 0.75, "grana": 0.7})
	_pezzo("nuo_spalle", roccia, _corpo)
	# la testa: la campana, che pende da niente
	_testa = _nodo(_corpo, Vector3(0, 68.0, 1.0))                # il perno sta in alto, dov'è l'anello: dondola da lì
	_testa.scale = Vector3.ONE * 1.5
	_pezzo("nuo_campana", bronzo, _testa, Vector3(0, -14.2, 0))
	_batacchio = _nodo(_testa, Vector3(0, -4.0, 0))
	var asta := CylinderMesh.new()
	asta.top_radius = 0.16
	asta.bottom_radius = 0.22
	asta.height = 11.0
	_pezzo(asta, bronzo, _batacchio, Vector3(0, -5.5, 0))
	var sfera := SphereMesh.new()
	sfera.radius = 1.45
	sfera.height = 2.9
	var occhio := ShaderMaterial.new()
	occhio.shader = _occhio()
	_mat.append(occhio)
	occhio.set_shader_parameter("colore", luna)
	occhio.set_shader_parameter("forza", 1.5)
	_pezzo(sfera, occhio, _batacchio, Vector3(0, -11.6, 0))
	_aureola(_corpo, Vector3(0, 58.0, -20.0), 150.0, {"tipo": 2, "colore": Color(0.34, 0.30, 0.95), "colore_b": Color(1.0, 0.82, 0.52), "forza": 1.0})
	# la corona di campane che gli gira attorno
	var posti: Array[Transform3D] = []
	var num: Array[Color] = []
	for i in range(26):
		var a := TAU * i / 26.0
		posti.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * (1.9 + 0.5 * sin(i * 1.9))), Vector3(sin(a) * 21.0, 0.8 * sin(i * 2.3), cos(a) * 21.0)))
		num.append(Color(fposmod(i * 0.618, 1.0), 0, 0.5, 0))
	var perno := _nodo(_corpo, Vector3(0, 56.0, 0))
	perno.rotation_degrees = Vector3(11, 0, -8)
	_ruota = _nodo(perno)
	_tante("campanella", bronzo, _ruota, posti, num)
	var cerchio := []
	for i in range(97):
		var a := TAU * i / 96.0
		cerchio.append(Vector3(sin(a) * 21.0, 0.0, cos(a) * 21.0))
	_pezzo(_tubo(cerchio, 0.16), bronzo, _ruota)
	_gira.append([_ruota, Vector3.UP, 0.06])
	# le mani: una chiede il conto, l'altra ha l'indice davanti a dove dovrebbe esserci la bocca
	var pietra := _materia("esa_materia", {"tipo": 4, "colore": Color(0.085, 0.090, 0.130), "colore_b": Color(0.15, 0.145, 0.190), "oro": Color(0.72, 0.50, 0.22), "acceso": luna, "forza": 1.0, "bordo_col": Color(0.55, 0.66, 1.0), "bordo": 0.9, "misura": 8.5, "grana": 0.45})
	var manica := _materia("esa_materia", {"tipo": 4, "colore": Color(0.045, 0.050, 0.080), "colore_b": Color(0.085, 0.080, 0.120), "oro": Color(0.62, 0.44, 0.20), "acceso": luna, "forza": 0.5, "bordo_col": Color(0.50, 0.62, 1.0), "bordo": 0.75, "grana": 0.35})
	var tace := _mano("nuo_mano_tace", pietra, _corpo, Vector3(-0.6, 42.0, 15.5), Vector3(0.08, 1.0, 0.02), Vector3(1.0, -0.05, 0.25), 8.0, false)
	_mani.append([tace, tace.position, Vector3(0.10, 0.35, 0.10), 0.0])
	var chiede := _mano("nuo_mano_chiede", pietra, _corpo, Vector3(11.0, 13.5, 33.0), Vector3(-0.16, 0.06, 1.0), Vector3(0.0, 1.0, 0.10), 8.5, true)
	_mani.append([chiede, chiede.position, Vector3(0.3, 0.9, 0.3), 1.4])
	_pezzo("nuo_manica_tace", manica, _corpo)
	_pezzo("nuo_manica_chiede", manica, _corpo)
	# le nuvole che lo tagliano a mezza vita, la polvere che resta ferma a mezz'aria, le parole che escono dalla campana
	for q: Array in [[33.0, 40.0, 10.0, 3.0, 0.95], [38.0, 47.0, 13.0, 10.0, 0.85], [33.0, 41.0, 9.0, 27.0, 0.55]]:
		_pezzo(_guscio(q[0], q[1], q[2], 0.8), _materia("esa_fumo", {"colore": Color(0.030, 0.036, 0.075, q[4]), "orlo": Color(0.42, 0.50, 0.95), "forza": 1.0, "grana": 0.085, "sale": 0.5, "denso": 0.47}), self, Vector3(0, float(q[3]) - 4.0, 0))
	_sciame(420, {"tipo": 2, "colore": Color(0.75, 0.82, 1.0), "colore_b": luna, "forza": 0.9, "raggi": Vector2(12, 46), "alte": Vector2(0, 62), "giri": 0.15, "vita": 40.0, "grande": 0.17, "fermo": 1.0})
	_sciame(170, {"tipo": 1, "colore": luna, "colore_b": Color(1.0, 0.93, 0.75), "forza": 1.2, "raggi": Vector2(6, 30), "alte": Vector2(47, 20), "giri": 0.5, "vita": 18.0, "grande": 0.85})
	_lume(Vector3(0, 46.0, 21.0), Color(1.0, 0.92, 0.78), 14.0, 46.0)
	_lume(Vector3(-22, 30.0, 26.0), Color(0.62, 0.74, 1.0), 11.0, 55.0)
	_lume(Vector3(20, 20.0, 40.0), Color(0.72, 0.80, 1.0), 10.0, 45.0)
	_lume(Vector3(0, 48.5, 1.0), Color(1.0, 0.80, 0.50), 8.0, 16.0)
	_batte = 3.0


## Un rintocco: il batacchio va e torna, un'onda piega l'aria, e per un attimo tutte le parole sulla campana si accendono.
func batti() -> void:
	if chi != "nuo":
		return
	_batte = 0.0
	rintocco.emit()
	for k in range(3):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/esa_onda.gdshader")
		m.set_shader_parameter("forza", 0.0)
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 48
		s.rings = 24
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(0, 48.0, 1.0)
		mi.scale = Vector3.ONE * 6.0
		add_child(mi)
		var tw := create_tween()
		tw.tween_interval(0.16 * k + 0.01)
		tw.tween_callback(func() -> void: m.set_shader_parameter("forza", 1.0 - 0.28 * k))
		tw.tween_property(mi, "scale", Vector3.ONE * 78.0, 2.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_method(func(v: float) -> void: m.set_shader_parameter("forza", v), 1.0 - 0.28 * k, 0.0, 2.1)
		tw.tween_callback(mi.queue_free)


# ------------------------------------------------------------------ entrare, parlare, andarsene
func entra(secondi := 2.6) -> void:
	_vai(1.0, secondi)


func esci(secondi := 2.0) -> void:
	_vai(0.0, secondi)
	_tween.tween_callback(queue_free)


func parla(secondi: float) -> void:
	_parla = secondi


func _vai(a: float, secondi: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "comparsa", a, secondi).set_trans(Tween.TRANS_SINE)


func _aggiorna() -> void:
	var y := global_position.y if is_inside_tree() else 0.0
	for m in _mat:
		m.set_shader_parameter("comparsa", comparsa)
		m.set_shader_parameter("piede", y)
	for l in _luci:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * smoothstep(0.1, 0.9, comparsa) * (1.0 + 0.10 * sin(_t * 2.3 + l[1]))


func _process(dt: float) -> void:
	_t += dt
	_parla = maxf(0.0, _parla - dt)
	presenza = lerpf(presenza, 1.8 if _parla > 0.0 else 1.0, minf(1.0, dt * 3.0))
	_aggiorna()
	if _corpo != null and chi != "nuo":
		_corpo.position.y = 0.28 * sin(_t * 0.8) + (0.35 if chi == "rong" else 0.6)
	for g in _gira:
		(g[0] as Node3D).rotate_object_local(g[1], float(g[2]) * dt * presenza)
	for m in _mani:
		var a: Vector3 = m[2]
		var f := _t * 0.9 + float(m[3])
		(m[0] as Node3D).position = (m[1] as Vector3) + Vector3(a.x * sin(f * 0.7), a.y * sin(f), a.z * cos(f * 0.8)) * presenza
	_muovi_testa(dt)
	match chi:
		"rong":
			_ruota.rotation.z = 0.10 * sin(_t * 0.35)
			_cambia = maxf(0.0, _cambia - dt * 2.4)
			_testa.scale = Vector3.ONE * (1.0 + 0.10 * sin(_cambia * PI))
			for f in _fili:
				_tendi(f)
		"nuo":
			_batte += dt
			var forza := exp(-_batte * 0.55)
			_batacchio.rotation.x = 0.34 * sin(_batte * 2.4) * forza + 0.05 * sin(_t * 0.6)
			_testa.rotation.x = 0.055 * sin(_batte * 2.4 + 1.9) * forza
			_testa.rotation.z = 0.035 * sin(_t * 0.31)


## La testa cerca chi gioca, piano: un colosso non scatta mai.
func _muovi_testa(dt: float) -> void:
	if _testa == null or chi == "nuo":
		return
	var giu := 0.10 + 0.05 * sin(_t * 0.7)
	var lato := 0.10 * sin(_t * 0.43)
	if guarda != Vector3.INF and is_inside_tree():
		var v := global_transform.affine_inverse() * guarda - _testa.position - (_testa.get_parent() as Node3D).position
		lato = clampf(atan2(v.x, maxf(v.z, 0.5)), -0.55, 0.55)
		giu = clampf(atan2(-v.y, Vector2(v.x, v.z).length()), -0.1, 0.50)
	_testa.rotation = Vector3(lerp_angle(_testa.rotation.x, giu, dt * 1.3), lerp_angle(_testa.rotation.y, lato, dt * 1.3), 0.06 * sin(_t * 0.5) * presenza)


func _tendi(f: Array) -> void:
	var a := (f[1] as Node3D).global_transform * (f[2] as Vector3)
	var b := (f[3] as Node3D).global_transform * (f[4] as Vector3)
	var v := b - a
	var l := maxf(v.length(), 0.01)
	var y := v / l
	var x := y.cross(Vector3(0.21, 0.13, 0.97)).normalized()
	(f[0] as MeshInstance3D).global_transform = Transform3D(Basis(x, y * l, x.cross(y)), (a + b) * 0.5)
