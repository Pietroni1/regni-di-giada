class_name ArenaLoto
extends MeshInstance3D
## L'Arena del Loto Cremisi: il campo sta nel cuore di un loto di pietra grande come una collina. Attorno alle gradinate si aprono ventiquattro petali
## (dove stanno lo dice l'esportazione: `def.petali`, PETALI in tools/godot/esporta.mjs), tre sono spezzati e la punta giace fuori.
## Le forme sono scolpite (modelli/arena.glb, tools/effetti/arena.py), a grandezza vera; la pietra la dipingono arena_pietra, petalo e tamburo.gdshader,
## il pavimento arena.gdshader. `costruisci` la monta attorno a un nodo che sta al centro del campo, a terra (la chiama terra_lontana.gd).
## Ogni pezzo grande è una mesh con questo script: `Edifici.fondi` salta le mesh che ne hanno uno, e così tengono i loro livelli di dettaglio (come Rupi).
##
## Misure (quelle di gioco le decide shared/mappe.js: qui non si toccano): si cammina fino a 58 m; parapetto a 59; gradinate da 60 a 70,65; petali da 72.
## Le quattro porte a 0, 90, 180 e 270 gradi, coi passaggi larghi 6 m e le nicchie tonde a 67. Angoli come le porte: (sin a, 0, cos a).

const ALTO := 0.02                  # il pavimento sta due centimetri sopra il terreno
const BRACIERI := 5.75              # quanto stanno di lato alle porte
const PILASTRI := 3.95              # l'asse dei pilastri: la base sporge 0,95 e il passaggio (3 m per parte) resta libero
const TETTO := 8.94                 # la cima del colmo sulle porte
const SPALTI := 7.08                # gradi di un tratto di gradinata (ARCO in arena.py): dieci fra una porta e l'altra
const PARAPETTO := 4.75             # gradi di un modulo del parapetto (MODULO = 4,89 m)
const TESTATA := 9.18               # gradi dalla porta: il muro che chiude le gradinate
const LANTERNE := [Color(0.92, 0.30, 0.095), Color(0.92, 0.52, 0.19), Color(0.84, 0.195, 0.070)]      # le tre carte: arancio, ocra, rossa (già lineari: antico_carta.gdshader)

static var _forme: Dictionary = {}
static var _materie: Dictionary = {}
static var _lanterne_fatte: Dictionary = {}
static var _qui: Node3D             # l'arena che c'è adesso (per l'onda di luce)
static var _corsa: Tween


static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/arena.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme.get(nome)


## Un materiale per ogni ricetta (i nomi sono quelli dello shader). `centro`: il mezzo del campo, a terra: gli shader contano i metri da lì.
static func materia(quale: String, centro := Vector3.ZERO, ricetta := {}) -> ShaderMaterial:
	var k := "%s %s %s" % [quale, centro, ricetta]
	if not _materie.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/%s.gdshader" % quale)
		if quale != "scolpita":
			m.set_shader_parameter("trama", preload("res://texture/pietra_loto.png"))
			m.set_shader_parameter("centro", centro)
		for c in ricetta:
			m.set_shader_parameter(c, ricetta[c])
		_materie[k] = m
	return _materie[k]


static func pezzo(nome: String, m: Material, genitore: Node3D, dove: Vector3, giro := 0.0, misura := Vector3.ONE, dettaglio := 0.42) -> ArenaLoto:
	var p := ArenaLoto.new()
	p.name = "%s_%d" % [nome, genitore.get_child_count()]
	p.mesh = forma(nome)
	p.material_override = m
	p.position = dove
	p.rotation.y = giro
	p.scale = misura
	p.lod_bias = dettaglio
	genitore.add_child(p)
	return p


## Qualcuno è caduto: un'onda di luce corre nei filetti d'oro dal cuore del campo al parapetto, poi sale nelle vene dei petali. La chiama viaggi.gd.
static func onda() -> void:
	if not is_instance_valid(_qui) or not _qui.is_inside_tree():
		return
	if _corsa != null and _corsa.is_valid():
		_corsa.kill()
	_corsa = _qui.create_tween()
	_corsa.tween_method(colpo, 0.0, 5.0, 5.0)
	_corsa.tween_callback(colpo.bind(-1.0))


## A che punto è l'onda, in secondi (sotto zero: non c'è). La usa anche il banco (prova_mappa --onda).
static func colpo(secondi: float) -> void:
	for k in _materie:
		if String(k).begins_with("arena ") or String(k).begins_with("petalo "):
			(_materie[k] as ShaderMaterial).set_shader_parameter("colpo", secondi)


static func _verso(gradi: float) -> Vector3:
	var a := deg_to_rad(gradi)
	return Vector3(sin(a), 0, cos(a))


## `radice` sta già al centro del campo; `def` è la mappa (shared/mappe.js); `suolo.call(x, z)` dà l'altezza del terreno rispetto alla radice.
static func costruisci(radice: Node3D, def: Dictionary, centro: Vector3, tetto: Color, suolo: Callable) -> void:
	tetto = tetto.lerp(Color(0.52, 0.20, 0.17), 0.45)      # coppi rossi scuri: col colore della mappa i tetti di notte erano sagome nere
	_qui = radice
	colpo(-1.0)                      # chi è uscito a metà di un'onda non la ritrova ferma tornando
	var caso := RandomNumberGenerator.new()
	caso.seed = 4180
	_pavimento(radice, centro)
	_petali(radice, def, centro)
	for q in range(4):
		_porta(radice, centro, q * 90.0, tetto)
		_gradinata(radice, centro, q * 90.0, caso)
		_parapetto(radice, centro, q * 90.0)
	_merli(radice, centro, caso)
	_lanterne(radice, def, centro)
	_foglie(radice, def, centro, caso, suolo)


# ------------------------------------------------------------------ il pavimento
## Un disco solo fino sotto le gradinate, più la piazzola di ogni porta: il disegno lo fa lo shader, coi metri dal centro.
static func _pavimento(radice: Node3D, centro: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var giri := [0.0, 2.0, 6.0, 14.0, 26.0, 38.0, 49.0, 60.6]
	var n := 96
	for g in range(giri.size() - 1):
		for k in range(n):
			var a := Vector3(sin(TAU * k / n), 0, cos(TAU * k / n))
			var b := Vector3(sin(TAU * (k + 1) / n), 0, cos(TAU * (k + 1) / n))
			_faccia(st, a * giri[g], a * giri[g + 1], b * giri[g + 1], b * giri[g])
	# le piazzole: dal bordo del disco fin dietro la nicchia
	for q in range(4):
		var dir := _verso(q * 90.0)
		var lat := Vector3(dir.z, 0, -dir.x)
		var giro: Array = [dir * 59.0 - lat * 10.6, dir * 59.0 + lat * 10.6, dir * 66.0 + lat * 10.6]
		for k in range(25):
			var a := lerpf(PI * 0.5, -PI * 0.5, k / 24.0)
			giro.append(dir * (67.0 + cos(a) * 7.9) + lat * sin(a) * 7.9)
		giro.append(dir * 66.0 - lat * 10.6)
		var mezzo := dir * 64.0
		for k in range(giro.size()):
			var a: Vector3 = giro[k]
			var b: Vector3 = giro[(k + 1) % giro.size()]
			for v in [mezzo, a, b]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
			for v in [a, b - Vector3(0, 0.4, 0), b, a, a - Vector3(0, 0.4, 0), b - Vector3(0, 0.4, 0)]:        # il bordo, fin sotto terra
				st.set_normal((a + b) * 0.5 - mezzo)
				st.add_vertex(v)
	var p := ArenaLoto.new()
	p.name = "Pavimento"
	p.mesh = st.commit()
	p.material_override = materia("arena", centro)
	p.position.y = ALTO
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(p)


static func _faccia(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in ([a, c, b, a, d, c] if a.distance_squared_to(d) > 0.0001 else [a, c, b]):
		st.set_normal(Vector3.UP)
		st.add_vertex(v)


# ------------------------------------------------------------------ i petali
static func _petali(radice: Node3D, def: Dictionary, centro: Vector3) -> void:
	var stretto := materia("petalo", centro)
	var largo := materia("petalo", centro, {"lungo": 20.5, "mezzo": 7.6})
	var rotto := materia("petalo", centro, {"rotto": 1.0})
	for e in def.get("petali", []):
		var nome := String(e[0])
		var dove := Vector3(float(e[1]), float(e[2]), float(e[3])) - centro
		var m := float(e[5])
		# (metà sono allo specchio: con le stesse scheggiature da tutte le parti si vedeva che era lo stesso petalo)
		var p := pezzo(nome, largo if nome == "petalo_largo" else (stretto if nome == "petalo" else rotto), radice, dove, float(e[4]) + PI, Vector3(m * (-1.0 if radice.get_child_count() % 2 == 0 else 1.0), m, m), 0.65)
		if nome == "petalo_punta":
			# caduta di taglio e affondata: un lato fuori dalla terra, la punta appoggiata
			p.basis = Basis(Vector3.UP, float(e[4]) + 0.6) * Basis(Vector3.RIGHT, deg_to_rad(-52.0)) * Basis(Vector3.BACK, deg_to_rad(64.0))
			p.position.y += 1.7
		else:
			p.rotate_object_local(Vector3.RIGHT, -float(e[6]))


# ------------------------------------------------------------------ porte, tamburi, bracieri
static func _porta(radice: Node3D, centro: Vector3, gradi: float, tetto: Color) -> void:
	var dir := _verso(gradi)
	var lat := Vector3(dir.z, 0, -dir.x)
	var giro := deg_to_rad(gradi) + PI           # la faccia verso il centro
	var pietra := materia("arena_pietra", centro, {"colore": Color(0.52, 0.42, 0.41), "colore2": Color(0.40, 0.31, 0.335), "muschio": 0.5, "polvere": 0.35})
	var su := Vector3(0, ALTO, 0)
	for s in [-1.0, 1.0]:
		pezzo("pilastro", pietra, radice, dir * 59.0 + lat * s * PILASTRI + su, giro)
	# (architrave e tetto stanno all'altezza della visuale di chi è nella nicchia: `grande` li fa svanire quando gli finiscono davanti agli occhi)
	var trave := materia("arena_pietra", centro, {"colore": Color(0.52, 0.42, 0.41), "colore2": Color(0.40, 0.31, 0.335), "muschio": 0.5, "polvere": 0.35, "grande": 8.0})
	pezzo("architrave", trave, radice, dir * 59.0 + su, giro, Vector3(PILASTRI / 3.85, 1, 1))
	# il tetto: due metà uguali, una girata; coppi di terra smaltata sopra, legno laccato sotto (il tono di ogni coppo sta nei colori dei vertici)
	var coppi := materia("arena_pietra", centro, {"colore": tetto, "colore2": tetto.lerp(Color(0.40, 0.20, 0.13), 0.6).darkened(0.12), "muschio": 0.9, "polvere": 0.0, "metri": 2.6, "grande": 8.0, "smalto": 1.0})
	for s in [0.0, PI]:
		pezzo("tetto", coppi, radice, dir * 59.0 + su, giro + s)
	# in mezzo al colmo un bocciolo d'oro fra due petali
	var oro := materia("arena_pietra", centro, {"colore": Color(0.80, 0.57, 0.24), "colore2": Color(0.62, 0.40, 0.17), "muschio": 0.0, "polvere": 0.0, "grande": 8.0, "ottone": 1.0})
	for k in [-1.0, 0.0, 1.0]:
		var alto := 1.35 if k == 0.0 else 0.85
		pezzo("merlo", oro, radice, dir * 59.0 + lat * k * 0.62 + Vector3(0, TETTO, 0), giro, Vector3(alto * 0.8, alto, alto))
	# i bracieri ai due lati
	for s in [-1.0, 1.0]:
		_braciere(radice, centro, dir * 59.0 + lat * s * BRACIERI + su, giro)
	# il tamburo grande a sinistra di chi entra, il gong a destra, ognuno sul suo podio
	var podio := materia("arena_pietra", centro, {"colore": Color(0.50, 0.38, 0.37), "colore2": Color(0.37, 0.27, 0.30), "muschio": 0.5, "polvere": 0.4})
	for s in [-1.0, 1.0]:
		var dove: Vector3 = dir * 63.3 + lat * s * 7.75 + su
		pezzo("podio", podio, radice, dove, giro)
		var lume := Vector4(s * 2.05, 0.56, -5.7, 11.0)      # la lanterna di quel lato, coi metri del pezzo (che guarda il centro)
		if s < 0.0:
			pezzo("tamburo", materia("tamburo", centro, {"lume": lume}), radice, dove + Vector3(0, 1.34, 0), giro)
		else:
			pezzo("gong", materia("tamburo", centro, {"gong": 1.0, "alto": 1.95, "lume": lume}), radice, dove + Vector3(0, 1.34, 0), giro)
	# la nicchia: un'abside di parapetto e due lanterne di pietra a loto
	var balaustra := _pietra_chiara(centro)
	for k in range(5):
		var a := deg_to_rad((k - 2) * 37.0)
		var fuori := dir * cos(a) + lat * sin(a)
		pezzo("parapetto", balaustra, radice, dir * 67.0 + fuori * 7.35 + su, atan2(fuori.x, fuori.z) + PI)
	# (niente luce vera: le dodici che ci sono le tengono i bracieri. La pietra attorno al lume la scalda il suo shader)
	var chiara := materia("scolpita", centro, {"colore": Color(0.56, 0.50, 0.475), "altro": Color(0.86, 0.60, 0.24), "altro_metallo": 0.5, "muschio": 0.55, "crepe": 0.35,
		"fiamma": Vector4(0, 1.90, 0, 1.15), "fiamma_colore": Color(1.0, 0.56, 0.22)})
	for s in [-1.0, 1.0]:
		var dove: Vector3 = dir * 69.0 + lat * s * 5.7 + su
		pezzo("lanterna", chiara, radice, dove, giro + s * 0.4)
		Edifici.cilindro(0.165, 0.165, 0.42, dove + Vector3(0, 1.90, 0), Edifici.lume(Color(1.0, 0.70, 0.32), 4.0, 0.9), radice, 12)


static func _pietra_chiara(centro: Vector3) -> ShaderMaterial:
	return materia("arena_pietra", centro, {"colore": Color(0.60, 0.545, 0.52), "colore2": Color(0.49, 0.43, 0.44), "muschio": 0.8, "polvere": 0.7})


## Una conca di bronzo a fior di loto su una colonna, col fuoco vero (senza la chiazza piatta a terra: qui la luce la prende la pietra).
static func _braciere(radice: Node3D, centro: Vector3, dove: Vector3, giro: float) -> void:
	pezzo("piedistallo", materia("arena_pietra", centro, {"colore": Color(0.50, 0.42, 0.405), "colore2": Color(0.40, 0.33, 0.34), "muschio": 0.6, "polvere": 0.5}), radice, dove, giro)      # più scura: il fuoco le sta addosso
	var bronzo := materia("scolpita", centro, {"colore": Color(0.50, 0.33, 0.155), "metallo": 0.55, "altro_metallo": 0.5, "verderame": 0.32, "muschio": 0.0, "colature": 0.25, "crepe": 0.0,
		"altro": Color(0.86, 0.60, 0.24), "rupe": Color(0.10, 0.055, 0.04), "fiamma": Vector4(0, 1.45, 0, 1.75), "fiamma_colore": Color(1.0, 0.46, 0.15)})
	pezzo("braciere", bronzo, radice, dove + Vector3(0, 1.49, 0), giro)
	var f := Fuoco.crea(0.62, "fuoco", false, 17.0, 5.4)
	f.chiazza.free()
	f.chiazza = null
	f.position = dove + Vector3(0, 2.44, 0)
	radice.add_child(f)


# ------------------------------------------------------------------ gradinate e parapetto
static func _gradinata(radice: Node3D, centro: Vector3, gradi: float, caso: RandomNumberGenerator) -> void:
	var pietra := materia("arena_pietra", centro, {"colore": Color(0.58, 0.52, 0.505), "colore2": Color(0.47, 0.40, 0.42), "muschio": 1.0, "polvere": 0.6})
	for k in range(10):
		var g := gradi + 9.6 + SPALTI * (k + 0.5)
		var nome := "spalto_a" if k % 2 == 0 else "spalto_b"
		if caso.randf() < 0.17:
			nome = "spalto_rotto"
		# (senza ombra: le pieghe sono già nei colori dei vertici, e quaranta blocchi grossi rifatti per ogni fascia d'ombra pesano)
		pezzo(nome, pietra, radice, _verso(g) * 60.0, deg_to_rad(g) + PI).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var muro := materia("arena_pietra", centro, {"colore": Color(0.55, 0.47, 0.46), "colore2": Color(0.44, 0.36, 0.385), "muschio": 0.7, "polvere": 0.4})
	for g in [gradi + TESTATA, gradi + 90.0 - TESTATA]:
		pezzo("testata", muro, radice, _verso(g) * 60.0, deg_to_rad(g) + PI)


static func _parapetto(radice: Node3D, centro: Vector3, gradi: float) -> void:
	var pietra := _pietra_chiara(centro)
	var rotti := {0: [5], 90: [10, 2], 180: [], 270: [7]}
	for k in range(16):
		# otto moduli fra la porta e il braciere di mezzo, altri otto fino alla porta dopo; il pilastrino sta dalla parte degli angoli che crescono
		var g := 6.18 + PARAPETTO * (k + 0.5) if k < 8 else 45.825 + PARAPETTO * (k - 7.5)
		var nome := "parapetto_rotto" if k in rotti[int(gradi)] else "parapetto"
		pezzo(nome, pietra, radice, _verso(gradi + g) * 59.0 + Vector3(0, ALTO, 0), deg_to_rad(gradi + g) + PI)
	_braciere(radice, centro, _verso(gradi + 45.0) * 59.0 + Vector3(0, ALTO, 0), deg_to_rad(gradi + 45.0) + PI)


## I petali di pietra in fila sull'orlo delle gradinate: sedici tratti, sennò tutti e trecento prenderebbero il dettaglio del più vicino.
static func _merli(radice: Node3D, centro: Vector3, caso: RandomNumberGenerator) -> void:
	var pietra := materia("arena_pietra", centro, {"colore": Color(0.56, 0.42, 0.40), "colore2": Color(0.43, 0.30, 0.32), "muschio": 0.5, "polvere": 0.0})
	for tratto in range(16):
		var da := (tratto / 4) * 90.0 + 9.6 + SPALTI * 2.5 * (tratto % 4)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = forma("merlo")
		var tutti: Array = []
		for k in range(20):
			var g := da + SPALTI * 2.5 * (k + 0.5) / 20.0
			if caso.randf() < 0.05:                  # qualcuno manca
				continue
			var s := 1.0 + caso.randf_range(-0.05, 0.05)
			tutti.append(Transform3D(Basis(Vector3.UP, deg_to_rad(g) + PI + caso.randf_range(-0.05, 0.05)) * Basis(Vector3.RIGHT, caso.randf_range(-0.05, 0.03)) * Basis.from_scale(Vector3(1.06, s, 1.0)),
				_verso(g) * 70.28 + Vector3(0, 4.0, 0)))
		mm.instance_count = tutti.size()
		for i in range(tutti.size()):
			mm.set_instance_transform(i, tutti[i])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Merli_%d" % tratto
		mi.multimesh = mm
		mi.material_override = pietra
		mi.lod_bias = 0.4
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		radice.add_child(mi)


# ------------------------------------------------------------------ teli, lanterne, foglie cadute
## Fili di lanterne di carta da una punta all'altra dei petali, sopra le porte e davanti alle torri (dove uno dei due è spezzato il filo non c'è).
static func _lanterne(radice: Node3D, def: Dictionary, centro: Vector3) -> void:
	var punte: Array = []
	for e in def.get("petali", []):
		if String(e[0]) == "petalo" or String(e[0]) == "petalo_rotto":
			var m := float(e[5])
			var dove := Vector3(float(e[1]), float(e[2]), float(e[3])) - centro
			punte.append(dove + Vector3(0, 16.7 * m, 0) - Vector3(sin(float(e[4])), 0, cos(float(e[4]))) * -5.0 * m if String(e[0]) == "petalo" else Vector3.ZERO)
	var corda := Edifici.mat(Color(0.10, 0.06, 0.05), 0.9)
	var tutte: Array = []
	# i petali vanno a due a due: il secondo e il terzo stanno ai lati di una torre, il quarto e il primo dopo ai lati di una porta
	for i in range(1, punte.size()):
		var a: Vector3 = punte[i]
		var b: Vector3 = punte[(i + 1) % punte.size()]
		if i % 2 == 0 or a == Vector3.ZERO or b == Vector3.ZERO:
			continue
		var punto := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, 3.6 * 4.0 * t * (1.0 - t), 0)
		for k in range(14):
			var p0: Vector3 = punto.call(k / 14.0)
			var p1: Vector3 = punto.call((k + 1) / 14.0)
			var tratto := Edifici.cilindro(0.035, 0.035, p0.distance_to(p1) + 0.03, Vector3.ZERO, corda, radice, 6)
			tratto.transform = Transform3D(Basis.looking_at(p1 - p0, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), (p0 + p1) * 0.5)
			tratto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in range(9):
			var misura := 1.0 if k % 2 == 0 else 0.78
			var c: Color = LANTERNE[(k + i) % LANTERNE.size()]
			c.a = fposmod(k * 0.381 + i * 0.617, 1.0)
			tutte.append([Transform3D(Basis(Vector3.UP, k * 1.7 + i).scaled(Vector3.ONE * misura), punto.call((k + 1.0) / 10.0)), c])
	if tutte.is_empty():
		return
	var carta := ShaderMaterial.new()
	carta.shader = preload("res://shader/antico_carta.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = lanterna_grande()
	mm.instance_count = tutte.size()
	for i in range(tutte.size()):
		mm.set_instance_transform(i, tutte[i][0])
		mm.set_instance_custom_data(i, tutte[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Lanterne"
	mi.multimesh = mm
	mi.material_override = carta
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	radice.add_child(mi)


## Una lanterna di carta da festa, alta più di un metro (quelle dei villaggi, viste da settanta metri, sarebbero puntini), appesa all'origine: il gancio, due cerchi di legno, la carta fra l'uno e l'altro, la nappa.
## Chi è chi lo dice il rosso dei vertici (antico_carta.gdshader).
static func lanterna_grande(lati := 16, giri := 8) -> Mesh:
	var chiave := "lanterna %d %d" % [lati, giri]
	if _lanterne_fatte.has(chiave):
		return _lanterne_fatte[chiave]
	var tondo := maxi(8, lati - 2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var giro := func(profilo: Array, parte: float, lati: int) -> void:          # [raggio, altezza, quanto si è in basso]
		for j in range(profilo.size() - 1):
			for k in range(lati):
				for q in [[j, k], [j, k + 1], [j + 1, k], [j, k + 1], [j + 1, k + 1], [j + 1, k]]:
					var p: Array = profilo[q[0]]
					var g: float = TAU * q[1] / lati
					var d: Array = profilo[maxi(q[0] - 1, 0)] if q[0] > 0 else profilo[0]
					var s: Array = profilo[mini(q[0] + 1, profilo.size() - 1)]
					var n := Vector2(float(d[1]) - float(s[1]), float(s[0]) - float(d[0])).normalized()
					st.set_color(Color(parte, 0, 0))
					st.set_uv(Vector2(float(q[1]) / lati, float(p[2])))
					st.set_normal(Vector3(sin(g) * n.x, n.y, cos(g) * n.x))
					st.add_vertex(Vector3(sin(g) * float(p[0]), float(p[1]), cos(g) * float(p[0])))
	giro.call([[0.018, 0.0, 0.0], [0.018, -0.24, 1.0]], 0.5, 4)
	giro.call([[0.0, -0.22, 0.0], [0.20, -0.23, 0.3], [0.25, -0.26, 0.5], [0.25, -0.33, 1.0]], 0.5, tondo)
	var carta: Array = []
	for j in range(giri + 1):
		var t := float(j) / giri
		carta.append([0.245 + 0.285 * pow(sin(PI * clampf(t * 0.96 + 0.02, 0.0, 1.0)), 0.62), -0.32 - 0.86 * t, t])
	giro.call(carta, 0.0, lati)
	giro.call([[0.25, -1.17, 0.0], [0.25, -1.24, 0.5], [0.19, -1.27, 0.7], [0.0, -1.28, 1.0]], 0.5, tondo)
	giro.call([[0.045, -1.27, 0.0], [0.060, -1.36, 0.2], [0.095, -1.86, 1.0]], 1.0, tondo - 4 if tondo > 12 else 6)
	_lanterne_fatte[chiave] = st.commit()
	return _lanterne_fatte[chiave]


## I petali caduti: piccoli, curvi, raccolti dal vento sotto il parapetto e attorno ai bracieri; qualcuno sui gradoni e qualcuno nel campo.
static func _foglie(radice: Node3D, def: Dictionary, centro: Vector3, caso: RandomNumberGenerator, suolo: Callable) -> void:
	# una carta di tre punti per tre, appena a cucchiaio: la sagoma del petalo la ritaglia lo shader
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(3):
		for i in range(3):
			var x := (i - 1.0) * 0.052
			st.set_uv(Vector2(i * 0.5, j * 0.5))
			st.add_vertex(Vector3(x, 0.012 + 0.030 * pow(j * 0.5, 2.0) + 7.0 * x * x, (j * 0.5 - 0.5) * 0.135))
	for j in range(2):
		for i in range(2):
			var k := j * 3 + i
			for v in [k, k + 1, k + 3, k + 1, k + 4, k + 3]:
				st.add_index(v)
	st.generate_normals()
	var foglia := st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/antico_petalo.gdshader")
	m.set_shader_parameter("fermo", 1.0)
	# secchi: sangue, ruggine, terra, e qualcuno che ha perso il colore
	var tinte := [Color(0.155, 0.022, 0.016), Color(0.085, 0.014, 0.012), Color(0.210, 0.060, 0.032), Color(0.060, 0.022, 0.015), Color(0.250, 0.130, 0.080)]
	for tratto in range(12):
		var tutti: Array = []
		while tutti.size() < 130:
			var g := 30.0 * (tratto + caso.randf())
			var d := caso.randf()
			var su := ALTO
			var r := 58.55 - 3.2 * pow(caso.randf(), 2.2)                      # sotto il parapetto
			if d > 0.90:
				r = 58.0 * sqrt(caso.randf())                                  # portati in giro
			elif d > 0.72:
				var gradone := caso.randi() % 4                                # sulle gradinate
				if absf(wrapf(g, -45.0, 45.0)) < 11.0:
					continue
				r = 60.4 + 2.6 * gradone + caso.randf() * 2.0
				su = 1.0 + 0.95 * gradone
			var s := caso.randf_range(0.8, 1.5)
			var storta := Basis(Vector3.UP, caso.randf() * TAU) * Basis(Vector3.RIGHT, caso.randf_range(-0.25, 0.25)) * Basis(Vector3.BACK, caso.randf_range(-0.35, 0.35))
			tutti.append([Transform3D(storta.scaled(Vector3.ONE * s), _verso(g) * r + Vector3(0, su, 0)), tinte[caso.randi() % tinte.size()]])
		_semina_foglie(radice, "Foglie_%d" % tratto, foglia, m, tutti, 60.0)
	# sotto i ciliegi un tappeto, già mezzo marcito: a quattro zolle, che si vedono da più lontano
	var rosa := [Color(0.230, 0.090, 0.066), Color(0.170, 0.045, 0.034), Color(0.300, 0.165, 0.115), Color(0.090, 0.030, 0.022)]
	var zolle: Array = [[], [], [], []]
	for e in def.vegetazione.get("ciliegio", []):
		var x := float(e[0]) - centro.x
		var z := float(e[2]) - centro.z
		for k in range(26):
			var a := caso.randf() * TAU
			var d := 3.6 * float(e[3]) * sqrt(caso.randf())
			var px := x + cos(a) * d + 0.8
			var pz := z + sin(a) * d
			var storta := Basis(Vector3.UP, caso.randf() * TAU) * Basis(Vector3.RIGHT, caso.randf_range(-0.3, 0.3)) * Basis(Vector3.BACK, caso.randf_range(-0.3, 0.3))
			zolle[(0 if px > 0.0 else 1) + (0 if pz > 0.0 else 2)].append([Transform3D(storta.scaled(Vector3.ONE * caso.randf_range(1.6, 2.8)), Vector3(px, float(suolo.call(px, pz)) + 0.05, pz)), rosa[caso.randi() % rosa.size()]])
	for i in range(4):
		_semina_foglie(radice, "Tappeto_%d" % i, foglia, m, zolle[i], 110.0)


static func _semina_foglie(radice: Node3D, nome: String, foglia: Mesh, m: Material, tutti: Array, vista: float) -> void:
	if tutti.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = foglia
	mm.instance_count = tutti.size()
	for i in range(tutti.size()):
		mm.set_instance_transform(i, tutti[i][0])
		mm.set_instance_color(i, tutti[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.name = nome
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = vista
	mi.visibility_range_end_margin = 8.0
	radice.add_child(mi)
