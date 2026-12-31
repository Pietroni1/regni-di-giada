class_name Esattori
extends Node3D
## I tre Esattori (note/storia.md): Omote dei volti, Nanashi dei nomi, Kotoba della parola. Sono i boss più grandi del gioco: ventitré, trenta e sessantotto metri (il portale di Kotoba,
## ottantasei). Per ora non si combattono: compaiono (apparizioni.gd), e quindi non hanno vita, bersaglio né ostacoli. Le forme le scolpisce tools/effetti/esattori.py, i materiali sono
## shader/esa_*.gdshader, nello stile antico (note/stile-antico.md): quadretti, pochi toni, luce a gradini, fuoco vero.
##
##     var e := Esattori.crea("omote", {"volto": {"modello": "base_donna", "asp": {…}}, "copia": figura})
##     add_child(e); e.entra(2.5); … ; e.parla(4.0); … ; e.esci(2.0)      (alla fine si toglie da solo)
##
## Il davanti è +z. Una figura intera sono quaranta-sessanta disegni e 0,6-0,9 milioni di triangoli: una alla volta, e nessuna fa ombra (sono così grandi che la loro ombra coprirebbe tutto).

const ALTE := {"omote": 27.0, "nanashi": 34.0, "kotoba": 86.0, "tegata": 44.0}          # (l'ultimo è una sottoclasse: tegata.gd)
const QUADRI := {"omote": 0.10, "nanashi": 0.13, "kotoba": 0.30, "tegata": 0.12}      # il lato di un quadretto della loro pelle, in metri
const OTTONE := Color(0.50, 0.31, 0.105)
const MASCHERE := ["okina", "hannya", "fanciulla", "tengu", "spettro"]        # nell'ordine in cui le conosce esa_materia (tipo 1)

static var _forme: Dictionary = {}
static var _shader: Dictionary = {}
static var _teste: Dictionary = {}

signal rintocco                         # Kotoba: la campana ha appena suonato (chi vuole scuote la visuale)

var chi := "omote"
var opz := {}
var comparsa := 0.0
var presenza := 1.0                     # quanto si agita: sale quando parla
var lumi := 1.0                         # quanto sono forti e quanto arrivano le sue luci (negli scontri è più grande che nella storia)
var guarda := Vector3.INF               # dove guarda (nel mondo): di solito chi gioca
var _mat: Array[ShaderMaterial] = []
var _fuochi: Array[ShaderMaterial] = []
var _luci: Array = []                   # [OmniLight3D, energia]
var _t := 0.0
var _parla := 0.0
var _batte := 0.0                       # Kotoba: secondi dall'ultimo rintocco
var _corpo: Node3D
var _testa: Node3D
var _gira: Array = []                   # [nodo, asse, radianti al secondo]
var _mani: Array = []                   # [nodo, posizione, ampiezza, fase]
var _fili: Array = []                   # [cilindro, nodo della mano, punta, nodo della copia, punto]
var _volti: Array = []                  # Omote: le maschere che si prova, una alla volta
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
		"omote": _omote()
		"nanashi": _nanashi()
		"kotoba": _kotoba()
	for l in _luci:
		(l[0] as OmniLight3D).omni_range *= lumi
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
	m.set_shader_parameter("quadro", QUADRI[chi])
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


## Fuochi veri, quelli della Cripta antica: [posto, altezza]. `tinta`: alfa a zero = il colore del fuoco.
func _fuoco(dove: Node3D, posti: Array, tinta := Color(1, 1, 1, 0), quanto := 1.5) -> void:
	var m := ShaderMaterial.new()
	m.set_meta("quanto", quanto)
	m.shader = load("res://shader/antico_fiamma.gdshader")
	m.set_shader_parameter("pose", load("res://texture/antico/fuoco.png"))
	_fuochi.append(m)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = posti.size()
	for i in range(posti.size()):
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * float(posti[i][1])), posti[i][0]))
		mm.set_instance_color(i, tinta)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 8.0
	dove.add_child(mi)


## Capelli e criniere: tante strisce che partono dalla testa. `via`: f(i, t) → punto; `largo`: f(i, t) → vettore da un orlo all'altro.
func _capelli(quante: int, passi: int, via: Callable, largo: Callable, m: Material, dove: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(quante):
		for k in range(passi + 1):
			var t := float(k) / passi
			var p: Vector3 = via.call(i, t)
			var v: Vector3 = (via.call(i, minf(t + 0.02, 1.0)) as Vector3) - (via.call(i, maxf(t - 0.02, 0.0)) as Vector3)
			var l: Vector3 = largo.call(i, t)
			for s in range(2):
				st.set_normal(v.cross(l).normalized())
				st.set_uv(Vector2(float(s) + 2.0 * i, t))
				st.set_color(Color(0.55 + 0.45 * t, 1, 0, 1))
				st.add_vertex(p + l * (s - 0.5))
	for i in range(quante):
		for k in range(passi):
			var o := (i * (passi + 1) + k) * 2
			for j in [o, o + 2, o + 1, o + 1, o + 2, o + 3]:
				st.add_index(j)
	_pezzo(st.commit(), m, dove)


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
	var chiave := modello + str(asp.get("vis", []))          # (la chiave tiene conto dei lineamenti scelti)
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


# ------------------------------------------------------------------ Omote, l'Esattore dei Volti
## Un signore della guerra che è anche un burattinaio: l'elmo con le corna, la criniera del leone bianco, dietro la luna rossa e la ruota delle maschere che ha riscosso.
func _omote() -> void:
	var fuoco := Color(1.0, 0.36, 0.08)
	_corpo = _nodo(self)
	var veste := _materia("esa_materia", {"tipo": 2, "colore": Color(0.250, 0.016, 0.016), "colore_b": Color(0.060, 0.022, 0.020), "oro": OTTONE, "acceso": fuoco, "forza": 1.6, "vento": 0.55, "broccato": Vector2(76, 26), "telo": Vector2(34, 10), "bordo_col": Color(1.0, 0.35, 0.2), "bordo": 0.30})
	var manica := _materia("esa_materia", {"tipo": 2, "colore": Color(0.270, 0.235, 0.190), "colore_b": Color(0.200, 0.018, 0.016), "oro": OTTONE, "acceso": fuoco, "forza": 1.2, "vento": 0.35, "broccato": Vector2(20, 30), "telo": Vector2(8, 9), "bordo_col": Color(1.0, 0.5, 0.35), "bordo": 0.25})
	var ferro := _materia("esa_materia", {"tipo": 0, "colore": Color(0.052, 0.040, 0.038), "colore_b": Color(0.155, 0.062, 0.030), "terzo": Color(0.42, 0.37, 0.31), "oro": OTTONE, "bordo_col": Color(1.0, 0.40, 0.25), "bordo": 0.45})
	var elmo := _materia("esa_materia", {"tipo": 0, "colore": Color(0.052, 0.040, 0.038), "colore_b": Color(0.155, 0.062, 0.030), "terzo": Color(0.060, 0.016, 0.014), "oro": Color(0.60, 0.38, 0.13), "bordo_col": Color(1.0, 0.40, 0.25), "bordo": 0.45})
	var pelle := _materia("esa_materia", {"tipo": 1, "colore": Color(0.50, 0.45, 0.38), "oro": Color(0.17, 0.15, 0.145), "acceso": fuoco, "forza": 1.0, "bordo_col": Color(1.0, 0.5, 0.35), "bordo": 0.30, "misura": 1.9})
	_pezzo("omote_veste", veste, _corpo, Vector3(0, 9.75, 0))
	var busto := _nodo(_corpo, Vector3(0, 9.6, 0))
	_pezzo("omote_busto", ferro, busto)
	_mani.append([busto, busto.position, Vector3(0.10, 0.14, 0.0), 0.0])
	for s: float in [1.0, -1.0]:
		_pezzo("omote_manica", manica, busto, Vector3.ZERO, Vector3.ZERO, Vector3(s, 1, 1))
		_pezzo("omote_manica_su", manica, busto, Vector3.ZERO, Vector3.ZERO, Vector3(s, 1, 1))
		# le mani che reggono i fili: il palmo in giù
		var m := _mano("mano_regge", pelle, busto, Vector3(4.35 * s, 0.05, 7.0), Vector3(-0.22 * s, -0.10, 1.0), Vector3(-0.18 * s, -1.0, -0.1), 1.95, s > 0.0)
		_mani.append([m, m.position, Vector3(0.25, 0.55, 0.20), 1.3 if s > 0 else 0.0])
		# quelle di dietro, alzate
		var su := _mano("mano_aperta", pelle, busto, Vector3(8.35 * s, 8.35, 0.95), Vector3(0.25 * s, 1.0, 0.25), Vector3(-0.35 * s, 0.1, 1.0), 1.55, s > 0.0)
		_mani.append([su, su.position, Vector3(0.20, 0.30, 0.25), 2.2 + s])
	# la testa: il volto di chi gioca, imbiancato e dipinto, sotto l'elmo
	_testa = _nodo(busto, Vector3(0, 6.75, 0.15))
	var volto: Dictionary = opz.get("volto", {})
	_volti.append(_volto(_testa, String(volto.get("modello", "base_uomo")), volto.get("asp", {}), 13.6, {"acceso": Color(1.0, 0.34, 0.06), "trucco": 1, "crepe": 1.0}))
	_pezzo("omote_elmo", elmo, _testa, Vector3(0, 0.10, 0), Vector3(-4, 0, 0))
	# le altre facce che si prova: cinque maschere, invisibili finché non tocca a loro
	var trucco := _materia("esa_materia", {"tipo": 1, "a_tanti": true, "colore": Color(0.56, 0.51, 0.43), "colore_b": Color(0.27, 0.014, 0.012), "oro": Color(0.36, 0.23, 0.085), "terzo": Color(0.012, 0.010, 0.012), "acceso": fuoco, "forza": 0.7, "dentro": 2.4, "bordo_col": Color(1.0, 0.45, 0.25), "bordo": 0.30, "misura": 1.9})
	for i in range(5):
		var q: Array[Transform3D] = [Transform3D(Basis().scaled(Vector3.ONE * 3.75), Vector3(0, -0.12, 0.72))]
		var c: Array[Color] = [Color(0.11 + 0.1 * i, float(i), 0.75, 0.0)]
		var f := _tante("maschera_" + MASCHERE[i], trucco, _testa, q, c)
		f.visible = false
		_volti.append(f)
	# la criniera bianca: esce da sotto l'elmo, sale, ricade sulle spalle e arriva a terra
	var dado := RandomNumberGenerator.new()
	dado.seed = 88
	var ci := []
	for i in range(76):
		ci.append([dado.randf_range(-1.0, 1.0), dado.randf(), dado.randf(), dado.randf()])
	var crine := _materia("esa_materia", {"tipo": 5, "colore": Color(0.52, 0.48, 0.41), "colore_b": Color(0.25, 0.018, 0.014), "vento": 0.7, "ritmo": 0.7, "telo": Vector2(1, 15), "bordo_col": Color(1.0, 0.45, 0.3), "bordo": 0.35})
	_capelli(76, 18, func(i: int, t: float) -> Vector3:
		var q: Array = ci[i]
		var a: float = signf(q[0]) * lerpf(0.95, PI, pow(absf(q[0]), 0.8))
		var r := 1.75 + (2.0 + 2.6 * float(q[1])) * sin(minf(t * 1.9, 1.0) * PI * 0.5) + 2.2 * t * float(q[2])
		return Vector3(sin(a) * r, -0.55 + (1.6 + 1.5 * float(q[3])) * sin(minf(t * 2.4, 1.0) * PI) - 15.0 * pow(maxf(t - 0.22, 0.0) / 0.78, 1.25), cos(a) * r * 0.75 - 0.9 - 1.1 * t),
		func(i: int, t: float) -> Vector3:
			var a: float = signf(ci[i][0]) * lerpf(0.95, PI, pow(absf(ci[i][0]), 0.8))
			return Vector3(cos(a), 0.15 * sin(i), -sin(a)) * (0.75 + 0.55 * sin(t * PI)), crine, _testa)
	# la ruota delle maschere
	_ruota = _nodo(_corpo, Vector3(0, 16.2, -2.9))
	var stecche := _materia("esa_materia", {"tipo": 0, "colore": Color(0.075, 0.045, 0.030), "colore_b": Color(0.155, 0.062, 0.030), "oro": OTTONE, "bordo_col": Color(1.0, 0.45, 0.2), "bordo": 0.35})
	var per_tipo := {}
	var n_caso := 0
	for giro: Array in [[5.2, 9, 100.0, 1.80], [7.7, 13, 106.0, 2.10], [10.5, 17, 112.0, 2.45]]:
		var arco := []
		for i in range(61):
			var a := deg_to_rad(lerpf(-float(giro[2]) - 4.0, float(giro[2]) + 4.0, i / 60.0))
			arco.append(Vector3(sin(a), cos(a), 0) * (float(giro[0]) - 0.66 * float(giro[3])))
		_pezzo(_tubo(arco, 0.13), stecche, _ruota)
		for i in range(int(giro[1])):
			var a := deg_to_rad(lerpf(-float(giro[2]), float(giro[2]), i / (float(giro[1]) - 1.0)))
			var u := (i * 3 + n_caso) % 5
			var v := Vector3(sin(a), cos(a), 0)
			var b := (Basis(Vector3.BACK, -a) * Basis(Vector3.RIGHT, 0.10)).scaled(Vector3.ONE * float(giro[3]))
			if not per_tipo.has(u):
				per_tipo[u] = [[] as Array[Transform3D], [] as Array[Color]]
			per_tipo[u][0].append(Transform3D(b, v * float(giro[0]) + Vector3(0, 0, 0.35 * sin(i * 2.1))))
			per_tipo[u][1].append(Color(fposmod(n_caso * 0.6180, 1.0), float(u), fposmod(n_caso * 0.37, 1.0), 0.0))
			n_caso += 1
			if giro[1] == 17:
				_pezzo(_tubo([v * 3.0, v * 6.5, v * 11.8], 0.09, 6, 0.4), stecche, _ruota, Vector3(0, 0, -0.25))
	for u in per_tipo:
		_tante("maschera_" + MASCHERE[u], trucco, _ruota, per_tipo[u][0], per_tipo[u][1])
	_aureola(_corpo, Vector3(0, 17.0, -7.5), 74.0, {"tipo": 0, "colore": Color(0.34, 0.016, 0.006), "colore_b": Color(0.86, 0.20, 0.06), "forza": 0.95, "quadretti": 185.0})
	_copia_ai_fili()
	# l'incendio ai piedi, le ceneri, la carta bruciata
	var fuochi := []
	for i in range(26):
		var a := TAU * i / 26.0 + dado.randf_range(-0.1, 0.1)
		var r := dado.randf_range(7.6, 11.5)
		if cos(a) > 0.72:
			r += 3.0                                              # davanti si aprono: lì pende la figura
		fuochi.append([Vector3(sin(a) * r, -0.3, cos(a) * r * 0.8), dado.randf_range(1.8, 5.6) * (0.55 if cos(a) > 0.3 else 1.0)])
	_fuoco(self, fuochi)
	for k in range(2):
		_pezzo(_guscio(8.0 + 3.0 * k, 11.5 + 5.0 * k, 6.0 + 2.5 * k, 0.8), _materia("esa_fumo", {"colore": Color(0.016, 0.009, 0.008, 0.90), "orlo": Color(0.55, 0.10, 0.02), "forza": 0.9, "grana": 0.36, "sale": 0.9, "denso": 0.47}), self, Vector3(0, -0.4, 0))
	_sciame(240, {"tipo": 0, "colore": Color(0.85, 0.42, 0.12), "colore_b": Color(0.55, 0.04, 0.03), "forza": 0.55, "raggi": Vector2(17, 6), "alte": Vector2(25, -1), "giri": 0.45, "vita": 13.0, "grande": 0.19})
	_sciame(260, {"tipo": 2, "colore": Color(1.0, 0.36, 0.08), "colore_b": Color(1.0, 0.6, 0.2), "forza": 1.2, "raggi": Vector2(9, 13), "alte": Vector2(0, 27), "giri": 0.3, "vita": 7.0, "grande": 0.10})
	_lume(Vector3(-6.0, 20.5, 9.0), Color(1.0, 0.86, 0.70), 6.5, 27.0)
	_lume(Vector3(0, 16.0, -1.0), Color(1.0, 0.45, 0.20), 6.0, 20.0)
	_lume(Vector3(-9, 3.0, 7.5), Color(1.0, 0.50, 0.22), 6.5, 19.0)
	_lume(Vector3(9, 3.0, 7.5), Color(1.0, 0.50, 0.22), 6.5, 19.0)


## Appesa ai fili c'è una figura uguale a chi gioca (opz.copia): i piedi che non toccano.
func _copia_ai_fili() -> void:
	var copia: Node3D = opz.get("copia")
	if copia == null:
		return
	var perno := _nodo(self, Vector3(0, 2.7, 9.6))
	_lume(Vector3(0.6, 2.6, 2.4), Color(1.0, 0.90, 0.80), 3.2, 6.5, perno)
	perno.add_child(copia)
	copia.position = Vector3.ZERO
	_mani.append([perno, perno.position, Vector3(0.35, 0.30, 0.25), 0.7])
	var rosso := _materia("esa_filo", {"colore": Color(0.85, 0.03, 0.02), "forza": 1.0})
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


## Omote si mette la faccia di un altro (nello scontro: chi gli ha fatto più male).
func metti_volto(modello: String, asp: Dictionary) -> void:
	if _volti.is_empty():
		return
	var vecchio: Node3D = _volti[0]
	_volti[0] = _volto(_testa, modello, asp, 13.6, {"acceso": Color(1.0, 0.34, 0.06), "trucco": 1, "crepe": 1.0})
	(_volti[0] as Node3D).visible = vecchio.visible
	vecchio.queue_free()


# ------------------------------------------------------------------ Nanashi, l'Esattrice dei Nomi
## Una dama di corte alta come una torre: i capelli lisci che arrivano a terra e si spandono, dodici vesti, la gonna di tavolette da tomba, i registri che le girano attorno, le anime che la seguono.
func _nanashi() -> void:
	var lume := Color(0.40, 1.0, 0.50)
	_corpo = _nodo(self)
	var vita := 17.0
	var manica := _materia("esa_materia", {"tipo": 2, "colore": Color(0.036, 0.044, 0.036), "colore_b": Color(0.100, 0.115, 0.080), "oro": OTTONE, "acceso": lume, "forza": 0.8, "vento": 0.0, "broccato": Vector2(20, 24), "telo": Vector2(9, 9), "bordo_col": Color(0.45, 0.80, 0.55), "bordo": 0.35})
	var vesti := _materia("esa_materia", {"tipo": 9, "grana": 0.5, "colore": Color(0.040, 0.054, 0.040), "colore_b": Color(0.056, 0.074, 0.052), "terzo": Color(0.36, 0.33, 0.265), "oro": OTTONE, "bordo_col": Color(0.45, 0.80, 0.55), "bordo": 0.35})
	var neri := _materia("esa_materia", {"tipo": 0, "colore": Color(0.014, 0.013, 0.014), "colore_b": Color(0.022, 0.018, 0.016), "terzo": Color(0.30, 0.012, 0.010), "oro": Color(0.56, 0.37, 0.13), "bordo_col": Color(0.45, 0.80, 0.60), "bordo": 0.55})
	var pelle := _materia("esa_materia", {"tipo": 1, "colore": Color(0.50, 0.49, 0.43), "oro": OTTONE, "acceso": lume, "forza": 0.5, "bordo_col": Color(0.50, 0.90, 0.60), "bordo": 0.35, "misura": 1.8})
	# la gonna: tavolette a file, come le tegole di una pagoda. Sotto, un cono buio
	var profilo := func(y: float) -> float: return 1.75 + 8.2 * pow(clampf((vita - y) / vita, 0.0, 1.0), 1.55)
	var dado := RandomNumberGenerator.new()
	dado.seed = 1127
	var posti: Array[Transform3D] = []
	var num: Array[Color] = []
	var file := 17
	for i in range(file):
		var t := float(i) / (file - 1)
		var y := lerpf(vita + 0.35, 2.4, t)
		var r: float = profilo.call(y)
		var lunga := lerpf(1.55, 2.95, t)
		var quante := int(TAU * r / (0.245 * lunga))
		var pende := atan2(float(profilo.call(y - lunga)) - r, lunga)
		for k in range(quante):
			var a := TAU * (k + 0.5 * (i % 2)) / quante
			var b := Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -pende - 0.05 + dado.randf_range(-0.02, 0.05)) * Basis(Vector3.BACK, dado.randf_range(-0.05, 0.05))
			posti.append(Transform3D(b.scaled(Vector3.ONE * lunga * dado.randf_range(0.92, 1.10)), Vector3(sin(a) * r, y, cos(a) * r)))
			num.append(Color(dado.randf(), t, float(k) / quante, pende))
	_tante("tavoletta", _materia("esa_tavolette", {"acceso": lume, "forza": 1.0}), _corpo, posti, num)
	_pezzo(_tornio(func(t: float) -> Vector2: return Vector2(maxf(float(profilo.call(lerpf(vita + 0.4, -0.4, t))) - 0.45, 1.0), lerpf(vita + 0.4, -0.4, t))), _materia("esa_materia", {"tipo": 0, "colore": Color(0.006, 0.006, 0.005), "colore_b": Color(0.008, 0.007, 0.005), "bordo": 0.0}), _corpo)
	var busto := _nodo(_corpo, Vector3(0, vita, 0))
	_mani.append([busto, busto.position, Vector3(0.15, 0.16, 0.0), 0.0])
	_pezzo("nanashi_busto", vesti, busto)
	var carta := _materia("esa_materia", {"tipo": 6, "oro": Color(0.030, 0.022, 0.018), "terzo": Color(0.22, 0.012, 0.010), "acceso": Color(1.0, 0.52, 0.18), "forza": 1.0, "bordo": 0.0, "misura": 1.35})
	for s: float in [1.0, -1.0]:
		for q: Array in [["nanashi_manica_1", Vector3(8.0, 4.6, 6.4), Vector3(0.10, 0.10, 1.0), Vector3(-0.55, 0.75, 0.1), "mano_pennello", 1.7], ["nanashi_manica_2", Vector3(9.6, 10.3, 1.7), Vector3(0.25, 1.0, 0.25), Vector3(-0.35, 0.0, 1.0), "mano_pennello", 1.7], ["nanashi_manica_3", Vector3(2.9, -0.45, 7.2), Vector3(-0.15, -0.02, 1.0), Vector3(0.0, 1.0, 0.12), "mano_aperta", 1.7]]:
			_pezzo(q[0], manica, busto, Vector3.ZERO, Vector3.ZERO, Vector3(s, 1, 1))
			var p: Vector3 = q[1]
			var d: Vector3 = q[2]
			var g: Vector3 = q[3]
			var m := _mano(q[4], pelle, busto, Vector3(p.x * s, p.y, p.z), Vector3(d.x * s, d.y, d.z), Vector3(g.x * s, g.y, g.z), q[5], s > 0.0)
			_mani.append([m, m.position, Vector3(0.18, 0.30, 0.18), _mani.size() * 1.7])
			if q[0] == "nanashi_manica_1":
				_pezzo("pennello", _pennello(lume), busto, Vector3((p.x - 0.55) * s, p.y + 0.35, p.z + 1.05), Vector3(178.0, 0, 9.0 * s), Vector3.ONE * 1.25)
			elif q[0] == "nanashi_manica_2":
				# le mani alte portano due lanterne: è l'unica luce calda che ha
				var gancio := _nodo(busto, Vector3((p.x - 0.35) * s, p.y + 1.15, p.z + 1.1))
				_pezzo("lanterna", carta, gancio, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.35)
				_lume(Vector3(0, -2.0, 1.4), Color(1.0, 0.66, 0.34), 5.0, 15.0, gancio)
				_mani.append([gancio, gancio.position, Vector3(0.18, 0.30, 0.18), (_mani.size() - 1) * 1.7])
	_testa = _nodo(busto, Vector3(0, 8.05, 0.15))
	_volto(_testa, "base_donna", {}, 12.4, {"acceso": Color(0.45, 1.0, 0.55), "smalto": Color(0.62, 0.61, 0.54), "labbra": Color(0.012, 0.010, 0.010), "trucco": 2, "crepe": 0.4})
	_pezzo("nanashi_chioma", neri, _testa, Vector3(0, 0.10, -0.05))
	# i capelli: dritti fino a terra, e poi si spandono come inchiostro
	var lisci := _materia("esa_materia", {"tipo": 5, "colore": Color(0.018, 0.017, 0.018), "colore_b": Color(0.030, 0.032, 0.028), "vento": 0.6, "ritmo": 0.45, "telo": Vector2(1, 34), "bordo_col": Color(0.45, 0.85, 0.60), "bordo": 0.85})
	_capelli(62, 26, func(i: int, t: float) -> Vector3:
		var a := lerpf(1.30, TAU - 1.30, i / 61.0)
		var giu := minf(t * 1.38, 1.0)
		var r := 1.45 + 0.9 * giu + 8.2 * pow(giu, 3.2) + 9.0 * maxf(t - 0.72, 0.0) / 0.28 * (0.65 + 0.35 * sin(i * 2.7))
		return Vector3(sin(a) * r, 0.5 - 25.2 * giu, cos(a) * r - 0.25),
		func(i: int, t: float) -> Vector3:
			var a := lerpf(1.30, TAU - 1.30, i / 61.0)
			return Vector3(cos(a), 0, -sin(a)) * (0.42 + 1.05 * t), lisci, _testa)
	# l'aureola di pennelli, piantati come spilloni
	var raggi: Array[Transform3D] = []
	var rn: Array[Color] = []
	for i in range(19):
		var a := deg_to_rad(lerpf(-112.0, 112.0, i / 18.0))
		var v := Vector3(sin(a), cos(a), 0)
		var l := 1.30 + (0.28 if i % 2 == 0 else 0.0)
		raggi.append(Transform3D(Basis(Vector3.BACK, -a).scaled(Vector3.ONE * l), v * (4.0 + 3.0 * l) + Vector3(0, 0, -1.9)))
		rn.append(Color(0.3, 0, 0.5, 0))
	_ruota = _nodo(_testa, Vector3(0, 0.2, 0))
	_tante("pennello", _pennello(lume), _ruota, raggi, rn)
	_aureola(_ruota, Vector3(0, 0, -4.2), 42.0, {"tipo": 1, "colore": Color(0.52, 0.80, 0.55), "colore_b": Color(0.3, 0.6, 0.4), "forza": 0.8, "quadretti": 165.0})
	# i registri srotolati: tre strisce che girano, ognuna storta a modo suo
	for q: Array in [[11.8, 12.5, Vector3(14, 0, -9), 0.16, 2.3], [15.2, 20.5, Vector3(-10, 0, 13), -0.11, 1.8], [18.6, 6.0, Vector3(6, 0, 5), 0.08, 2.9]]:
		var punti := []
		var larghi := []
		for i in range(181):
			var a := TAU * i / 180.0 * 0.90
			punti.append(Vector3(sin(a), 0, cos(a)) * (float(q[0]) + 0.5 * sin(a * 3.0)))
			larghi.append((Vector3.UP + Vector3(sin(a), 0, cos(a)) * 0.35).normalized() * float(q[4]))
		var perno := _nodo(self, Vector3(0, q[1], 0))
		perno.rotation_degrees = q[2]
		var anello := _pezzo(_striscia(punti, larghi, true), _materia("esa_rotolo", {"acceso": lume, "forza": 1.0, "largo": q[4], "corre": 0.5 + 0.1 * float(q[4])}), perno)
		_gira.append([anello, Vector3.UP, q[3]])
	# le anime: fuochi verdi a mezz'aria, e ai suoi piedi
	var anime := []
	for i in range(34):
		var a := dado.randf() * TAU
		var r := dado.randf_range(10.0, 22.0)
		anime.append([Vector3(sin(a) * r, dado.randf_range(0.2, 1.0) if i % 3 else dado.randf_range(4.0, 22.0), cos(a) * r), dado.randf_range(1.0, 2.8)])
	var girotondo := _nodo(self)
	_fuoco(girotondo, anime, Color(0.22, 0.90, 0.34, 1.0), 0.85)
	_gira.append([girotondo, Vector3.UP, 0.05])
	for k in range(3):
		_pezzo(_guscio(9.5 + 3.2 * k, 12.5 + 5.0 * k, 6.0 + 2.5 * k), _materia("esa_fumo", {"colore": Color(0.006, 0.008, 0.007, 0.92), "orlo": Color(0.10, 0.30, 0.15), "forza": 0.8, "grana": 0.30, "sale": 0.55, "denso": 0.49}), self, Vector3(0, -0.5, 0))
	_sciame(320, {"tipo": 1, "colore": lume, "colore_b": Color(0.80, 1.0, 0.75), "forza": 0.6, "raggi": Vector2(27, 12), "alte": Vector2(-0.5, 29), "giri": 0.8, "vita": 16.0, "grande": 0.32})
	_lume(Vector3(-5, 27.0, 10.0), Color(0.92, 1.0, 0.86), 6.5, 27.0)
	_lume(Vector3(-9, 5.0, 12.0), Color(0.55, 1.0, 0.62), 5.0, 26.0)
	_lume(Vector3(9, 5.0, 12.0), Color(0.55, 1.0, 0.62), 5.0, 26.0)


var _mat_pennello: ShaderMaterial
func _pennello(lume: Color) -> ShaderMaterial:
	if _mat_pennello == null:
		_mat_pennello = _materia("esa_materia", {"tipo": 0, "a_tanti": false, "colore": Color(0.235, 0.155, 0.075), "colore_b": Color(0.110, 0.070, 0.038), "oro": OTTONE, "terzo": Color(0.012, 0.012, 0.012), "acceso": lume, "bordo_col": Color(0.45, 0.85, 0.60), "bordo": 0.45})
	return _mat_pennello


# ------------------------------------------------------------------ Kotoba, l'Esattore delle Parole
## Una montagna vestita da monaco, seduta davanti a un portale spezzato: al posto della testa la campana di un tempio, con le bocche sull'orlo e la corda sacra. Dentro al portale, l'eclissi.
func _kotoba() -> void:
	var brace := Color(1.0, 0.56, 0.20)
	_corpo = _nodo(self)
	var roccia := _materia("esa_materia", {"tipo": 4, "chiaro": 0.24, "colore": Color(0.105, 0.094, 0.088), "colore_b": Color(0.190, 0.164, 0.140), "oro": Color(0.40, 0.26, 0.10), "acceso": brace, "forza": 0.9, "bordo_col": Color(0.55, 0.52, 0.60), "bordo": 0.45, "grana": 0.30})
	var bronzo := _materia("esa_materia", {"tipo": 3, "chiaro": 0.30, "colore": Color(0.170, 0.112, 0.058), "colore_b": Color(0.080, 0.130, 0.098), "oro": Color(0.50, 0.32, 0.12), "acceso": brace, "forza": 1.0, "bordo_col": Color(0.70, 0.58, 0.50), "bordo": 0.45, "grana": 0.7})
	_pezzo("kotoba_spalle", roccia, _corpo)
	# il portale alle spalle, e nel suo vano il sole nero
	_pezzo("portale", _materia("esa_materia", {"tipo": 8, "chiaro": 0.26, "colore": Color(0.420, 0.062, 0.030), "colore_b": Color(0.150, 0.124, 0.104), "oro": Color(0.200, 0.150, 0.095), "terzo": Color(0.070, 0.062, 0.058), "bordo_col": Color(1.0, 0.45, 0.25), "bordo": 0.55, "grana": 0.25}), _corpo, Vector3(0, 0, -21.0))
	_aureola(_corpo, Vector3(0, 52.0, -27.0), 150.0, {"tipo": 2, "colore": Color(0.62, 0.050, 0.012), "colore_b": Color(1.0, 0.60, 0.26), "forza": 1.0, "quadretti": 250.0})
	# la testa: la campana, che pende da niente
	_testa = _nodo(_corpo, Vector3(0, 68.0, 1.0))                # il perno sta in alto, dov'è l'anello: dondola da lì
	_testa.scale = Vector3.ONE * 1.5
	_pezzo("kotoba_campana", bronzo, _testa, Vector3(0, -14.2, 0))
	_pezzo("corda_sacra", _materia("esa_materia", {"tipo": 7, "chiaro": 0.22, "colore": Color(0.330, 0.245, 0.125), "colore_b": Color(0.150, 0.105, 0.055), "oro": Color(0.27, 0.015, 0.012), "bordo_col": Color(1.0, 0.7, 0.4), "bordo": 0.3, "misura": 1.5, "grana": 0.6}), _testa, Vector3(0, -14.2, 0))
	# le strisce di carta piegate a zigzag, fra un mazzo di paglia e l'altro
	var carta := _materia("esa_materia", {"tipo": 2, "colore": Color(0.50, 0.47, 0.40), "colore_b": Color(0.44, 0.41, 0.34), "oro": Color(0.44, 0.41, 0.34), "acceso": brace, "forza": 0.0, "vento": 0.25, "telo": Vector2(1.2, 5.0), "broccato": Vector2(1, 1), "bordo": 0.1})
	for i in range(6):
		var a := i * TAU / 6.0
		var v := Vector3(sin(a), 0, cos(a))
		var l := Vector3(cos(a), 0, -sin(a))
		var punti := []
		var larghi := []
		for k in range(9):
			punti.append(v * (5.75 + 0.05 * k) + l * (0.30 * (1.0 if (k / 2) % 2 == 0 else -1.0)) + Vector3(0, -0.36 * k, 0))
			larghi.append(l * 0.62)
		_pezzo(_striscia(punti, larghi), carta, _testa, Vector3(0, -14.2 + 3.6, 0))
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
	occhio.set_shader_parameter("colore", brace)
	occhio.set_shader_parameter("forza", 1.3)
	_pezzo(sfera, occhio, _batacchio, Vector3(0, -11.6, 0))
	# il rosario che gli gira attorno: centotto grani, e ogni nove una campana
	var grani: Array[Transform3D] = []
	var gn: Array[Color] = []
	var campane: Array[Transform3D] = []
	var cn: Array[Color] = []
	for i in range(108):
		var a := TAU * i / 108.0
		var p := Vector3(sin(a) * 23.0, 0.9 * sin(a * 3.0), cos(a) * 23.0)
		if i % 9 == 0:
			campane.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * 2.3), p))
			cn.append(Color(fposmod(i * 0.618, 1.0), 0, 0.5, 0))
		else:
			grani.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * (0.98 if i % 9 != 4 else 1.35)), p))
			gn.append(Color(fposmod(i * 0.618, 1.0), 0, 0.5, 0))
	var perno := _nodo(_corpo, Vector3(0, 50.0, 0))
	perno.rotation_degrees = Vector3(12, 0, -8)
	_ruota = _nodo(perno)
	var palla := SphereMesh.new()
	palla.radius = 0.68
	palla.height = 1.36
	palla.radial_segments = 14
	palla.rings = 8
	_tante(palla, _materia("esa_materia", {"tipo": 0, "colore": Color(0.060, 0.034, 0.026), "colore_b": Color(0.105, 0.050, 0.030), "bordo_col": Color(1.0, 0.6, 0.35), "bordo": 0.6}), _ruota, grani, gn)
	_tante("campanella", bronzo, _ruota, campane, cn)
	_gira.append([_ruota, Vector3.UP, 0.06])
	# le mani: una chiede il conto, l'altra ha l'indice davanti a dove dovrebbe esserci la bocca
	var pietra := _materia("esa_materia", {"tipo": 4, "chiaro": 0.24, "colore": Color(0.165, 0.148, 0.138), "colore_b": Color(0.270, 0.240, 0.212), "oro": Color(0.42, 0.27, 0.10), "acceso": brace, "forza": 1.0, "bordo_col": Color(0.70, 0.62, 0.62), "bordo": 0.45, "misura": 8.5, "grana": 0.45})
	var tace := _mano("kotoba_mano_tace", pietra, _corpo, Vector3(-0.6, 42.0, 15.5), Vector3(0.08, 1.0, 0.02), Vector3(1.0, -0.05, 0.25), 8.0, false)
	_mani.append([tace, tace.position, Vector3(0.10, 0.35, 0.10), 0.0])
	var chiede := _mano("kotoba_mano_chiede", pietra, _corpo, Vector3(11.0, 13.5, 33.0), Vector3(-0.16, 0.06, 1.0), Vector3(0.0, 1.0, 0.10), 8.5, true)
	_mani.append([chiede, chiede.position, Vector3(0.3, 0.9, 0.3), 1.4])
	_pezzo("kotoba_manica_tace", roccia, _corpo)
	_pezzo("kotoba_manica_chiede", roccia, _corpo)
	# le candele: gli anni di preghiere gli hanno coperto le spalle di cera. E due fuochi ai piedi del portale
	var ceri := []
	var arr := forma("kotoba_spalle").surface_get_arrays(0)
	var pv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var nv: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var dado := RandomNumberGenerator.new()
	dado.seed = 5
	for giro in range(6000):
		if ceri.size() >= 90:
			break
		var i := dado.randi() % pv.size()
		if nv[i].y > 0.80 and pv[i].y > 27.0 and pv[i].z > -6.0 and not ceri.any(func(q: Array) -> bool: return (q[0] as Vector3).distance_to(pv[i]) < 1.7):
			ceri.append([pv[i] + Vector3(0, 0.1, 0), dado.randf_range(1.1, 2.3)])
	_fuoco(_corpo, ceri)
	_fuoco(self, [[Vector3(-33, 0, -13), 15.0], [Vector3(33, 0, -13), 13.0], [Vector3(-39, 0, -12), 8.0], [Vector3(40, 0, -13), 9.0], [Vector3(-27, 0, -11), 6.0]])
	for q: Array in [[33.0, 40.0, 10.0, 3.0, 0.95], [38.0, 47.0, 13.0, 10.0, 0.80], [33.0, 41.0, 9.0, 27.0, 0.45]]:
		_pezzo(_guscio(q[0], q[1], q[2], 0.8), _materia("esa_fumo", {"colore": Color(0.024, 0.020, 0.020, q[4]), "orlo": Color(0.34, 0.15, 0.08), "forza": 0.8, "grana": 0.085, "sale": 0.5, "denso": 0.47}), self, Vector3(0, float(q[3]) - 4.0, 0))
	_sciame(420, {"tipo": 2, "colore": Color(1.0, 0.62, 0.34), "colore_b": Color(0.85, 0.82, 0.80), "forza": 0.7, "raggi": Vector2(12, 46), "alte": Vector2(0, 66), "giri": 0.15, "vita": 40.0, "grande": 0.18, "fermo": 1.0})
	_sciame(150, {"tipo": 1, "colore": brace, "colore_b": Color(1.0, 0.82, 0.55), "forza": 0.9, "raggi": Vector2(6, 30), "alte": Vector2(47, 20), "giri": 0.5, "vita": 18.0, "grande": 0.85})
	_lume(Vector3(-16, 52.0, 26.0), Color(1.0, 0.90, 0.78), 26.0, 66.0)
	_lume(Vector3(16, 30.0, 34.0), Color(1.0, 0.80, 0.62), 17.0, 50.0)
	_lume(Vector3(-20, 12.0, 34.0), Color(1.0, 0.72, 0.50), 16.0, 50.0)
	_lume(Vector3(0, 48.5, 1.0), Color(1.0, 0.70, 0.36), 8.0, 16.0)
	_batte = 3.0


## Un rintocco: il batacchio va e torna, un'onda piega l'aria, e per un attimo tutte le parole sulla campana si accendono.
func batti() -> void:
	if chi != "kotoba":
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
		m.set_shader_parameter("alta", float(ALTE[chi]) * global_basis.get_scale().y if is_inside_tree() else float(ALTE[chi]))
	for m in _fuochi:
		m.set_shader_parameter("forza", float(m.get_meta("quanto")) * smoothstep(0.45, 0.95, comparsa))
	for l in _luci:
		(l[0] as OmniLight3D).light_energy = float(l[1]) * lumi * smoothstep(0.1, 0.9, comparsa) * (1.0 + 0.10 * sin(_t * 2.3 + l[1]))


func _process(dt: float) -> void:
	_t += dt
	_parla = maxf(0.0, _parla - dt)
	presenza = lerpf(presenza, 1.8 if _parla > 0.0 else 1.0, minf(1.0, dt * 3.0))
	_aggiorna()
	if _corpo != null and chi != "kotoba":
		_corpo.position.y = 0.28 * sin(_t * 0.8) + (0.35 if chi == "omote" else 0.6)
	for g in _gira:
		(g[0] as Node3D).rotate_object_local(g[1], float(g[2]) * dt * presenza)
	for m in _mani:
		var a: Vector3 = m[2]
		var f := _t * 0.9 + float(m[3])
		(m[0] as Node3D).position = (m[1] as Vector3) + Vector3(a.x * sin(f * 0.7), a.y * sin(f), a.z * cos(f * 0.8)) * presenza
	_muovi_testa(dt)
	match chi:
		"omote":
			_ruota.rotation.z = 0.10 * sin(_t * 0.35)
			_cambia = maxf(0.0, _cambia - dt * 2.4)
			_testa.scale = Vector3.ONE * (1.0 + 0.10 * sin(_cambia * PI))
			for f in _fili:
				_tendi(f)
		"kotoba":
			_batte += dt
			var forza := exp(-_batte * 0.55)
			_batacchio.rotation.x = 0.34 * sin(_batte * 2.4) * forza + 0.05 * sin(_t * 0.6)
			_testa.rotation.x = 0.055 * sin(_batte * 2.4 + 1.9) * forza
			_testa.rotation.z = 0.035 * sin(_t * 0.31)


## La testa cerca chi gioca, piano: un colosso non scatta mai.
func _muovi_testa(dt: float) -> void:
	if _testa == null or chi == "kotoba":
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
