class_name Arrivi
extends RefCounted
## Gli arrivi scolpiti delle mappe lontane (le Vestigia hanno il loro in vestigia.gd): la prima cosa che si vede dice dove si è.
## - Selva dei Mille Steli: il Cantore, un volto di pietra grande come una casa che canta a occhi chiusi, con una corona di canne per organo. La strada
##   gli passa per la bocca. Si dorme in una canna cava; attorno, i volti piccoli del coro.
## - Distesa dei Venti Rossi: si arriva fra le costole di un cobra immenso, dove le carovane tirano i teli e accendono il fuoco. Il cranio, giù per la
##   duna, si è voltato a guardare chi arriva.
## - Lago del Cielo Capovolto: due loti di marmo alti come alberi si inchinano sulla strada; in mezzo all'acqua l'anello di luna, mezzo di pietra e mezzo riflesso.
## Le forme sono scolpite (modelli/arrivi.glb, tools/effetti/arrivi.py) e ogni pezzo è una Statue: `Edifici.fondi` la salta e lei tiene i suoi livelli di
## dettaglio. Qui i metri si contano dal centro dello spiazzo (`radice`), +z verso il cuore della mappa. Gli ostacoli stanno in shared/mappe.js (`urti`).

const FINEZZA := 0.45          # (come Vestigia: a metà distanza del solito passano alle versioni leggere, e non si vede)
const CALDO := Color(1.0, 0.66, 0.30)

static var _forme: Dictionary = {}
static var _pietre: Dictionary = {}
static var _cuscino: ArrayMesh
static var _fodere: Dictionary = {}


static func fatti(id: String) -> bool:
	return id in ["selva", "distesa", "lago"]


static func crea(t: TerraLontana, radice: Node3D) -> void:
	match t.id:
		"selva":
			_selva(t, radice)
		"distesa":
			_distesa(t, radice)
		"lago":
			_lago(t, radice)


## Una forma di modelli/arrivi.glb (i nomi: FORME in arrivi.py).
static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/arrivi.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme[nome]


## Di che cosa sono fatti (parametri di scolpita.gdshader). Verde dei vertici a zero = `altro` (canne, carta accesa, oro), alfa a zero = `rupe` (radici, corde, paglia, gambi).
static func materia(nome: String) -> ShaderMaterial:
	if _pietre.is_empty():
		_pietre = {
			# il Cantore: pietra scura col muschio sulle palpebre e nella barba; la lanterna che ha in bocca lo rischiara da sotto
			"cantore": {"colore": Color(0.60, 0.60, 0.545), "muschio": 0.85, "verde": Color(0.18, 0.31, 0.10), "colature": 0.62, "crepe": 0.35, "pelle": Statue.pelle(), "forza_pelle": 0.85,
				"lato_pelle": 3.2, "altro": Color(0.80, 0.62, 0.30), "altro_metallo": 0.15, "altro_luce": Color(1.0, 0.78, 0.42), "forza_luce": 0.09, "rupe": Color(0.17, 0.125, 0.09),
				"fiamma": Vector4(0, 3.6, -6.2, 11.0), "fiamma_colore": Color(0.84, 0.59, 0.30)},
			"coro": {"colore": Color(0.55, 0.555, 0.51), "muschio": 1.0, "verde": Color(0.17, 0.30, 0.10), "colature": 0.7, "crepe": 0.0, "altro": Color(0.72, 0.56, 0.28), "altro_metallo": 0.1,
				"rupe": Color(0.17, 0.125, 0.09), "fiamma": Vector4(0, 3.0, -4.0, 14.0), "fiamma_colore": Color(0.72, 1.0, 0.42)},
			"canna": {"colore": Color(0.45, 0.52, 0.20), "muschio": 0.30, "colature": 0.34, "crepe": 0.0, "altro": Color(0.95, 0.62, 0.30), "altro_metallo": 0.0, "altro_luce": Color(1.0, 0.54, 0.20),
				"forza_luce": 1.35, "rupe": Color(0.42, 0.33, 0.17)},
			"osso": {"colore": Color(0.79, 0.72, 0.60), "muschio": 0.0, "colature": 0.32, "crepe": 0.6, "altro": Color(0.05, 0.03, 0.03), "altro_metallo": 0.0, "altro_luce": Color(1.0, 0.28, 0.08), "forza_luce": 2.4},
			# l'anello di luna: pietra che sta nell'acqua da sempre, colata e crepata, con l'intarsio di bronzo (bianca e oro era una tazza di porcellana)
			"marmo": {"colore": Color(0.430, 0.400, 0.335), "muschio": 0.55, "verde": Color(0.130, 0.150, 0.065), "colature": 0.85, "crepe": 0.65, "pelle": Statue.pelle(), "forza_pelle": 0.75, "lato_pelle": 3.2,
				"altro": Color(0.300, 0.195, 0.075), "altro_metallo": 0.45, "altro_luce": Color(1.0, 0.76, 0.42), "forza_luce": 0.07, "rupe": Color(0.20, 0.24, 0.19)},
			# i loti: petali d'alabastro vecchio, color osso, con l'orlo di bronzo e il lume dentro (rosa e oro erano di porcellana)
			"loto": {"colore": Color(0.560, 0.520, 0.455), "muschio": 0.12, "colature": 0.45, "crepe": 0.35, "altro": Color(0.40, 0.265, 0.105), "altro_metallo": 0.35, "altro_luce": Color(1.0, 0.76, 0.42), "forza_luce": 0.12,
				"rupe": Color(0.30, 0.40, 0.36), "fiamma": Vector4(4.35, 6.30, 0.0, 4.6), "fiamma_colore": Color(0.62, 0.36, 0.17), "velo": 1.0},
			"loto_lume": {"colore": Color(0.330, 0.300, 0.245), "muschio": 0.30, "colature": 0.60, "crepe": 0.35, "altro": Color(0.210, 0.135, 0.055), "altro_metallo": 0.35, "altro_luce": Color(1.0, 0.76, 0.42), "forza_luce": 0.12,
				"rupe": Color(0.30, 0.40, 0.36), "fiamma": Vector4(0.0, 1.78, 0.0, 1.9), "fiamma_colore": Color(0.46, 0.24, 0.095), "velo": 1.0},
			"giada": {"colore": Color(0.150, 0.270, 0.205), "muschio": 0.0, "colature": 0.15, "crepe": 0.0, "lucida": 0.85, "altro": Color(0.400, 0.265, 0.105), "altro_metallo": 0.35, "altro_luce": Color(1.0, 0.76, 0.42), "forza_luce": 0.10},
			"lacca": {"colore": Color(0.56, 0.085, 0.055), "muschio": 0.10, "colature": 0.55, "crepe": 0.0, "altro": Color(0.400, 0.265, 0.105), "altro_metallo": 0.35, "altro_luce": Color(1.0, 0.76, 0.42), "forza_luce": 0.08,
				"rupe": Color(0.075, 0.072, 0.066)},
			# il campo delle carovane
			"coccio": {"colore": Color(0.52, 0.27, 0.15), "muschio": 0.0, "colature": 0.35, "crepe": 0.12, "altro": Color(0.58, 0.40, 0.17), "altro_metallo": 0.0, "rupe": Color(0.34, 0.25, 0.15)},
			"iuta": {"colore": Color(0.55, 0.43, 0.27), "muschio": 0.0, "colature": 0.30, "crepe": 0.0, "altro": Color(0.43, 0.085, 0.065), "altro_metallo": 0.0, "rupe": Color(0.30, 0.21, 0.12)},
			"desco": {"colore": Color(0.30, 0.165, 0.085), "muschio": 0.0, "colature": 0.10, "crepe": 0.0, "lucida": 0.25, "altro": Color(0.80, 0.44, 0.22), "altro_metallo": 0.55, "rupe": Color(0.13, 0.055, 0.03)},
		}
	return Statue.materia(_pietre[nome])


static func pezzo(nome: String, che: String, genitore: Node3D, dove := Vector3.ZERO, giro := 0.0, misura := 1.0, vista := 0.0) -> Statue:
	var q := Statue.new()
	q.name = nome
	q.mesh = forma(nome)
	q.material_override = materia(che)
	q.position = dove
	q.rotation.y = giro
	q.scale = Vector3.ONE * misura
	q.visibility_range_end = vista
	q.lod_bias = FINEZZA
	genitore.add_child(q)
	return q


static func _gruppo(s: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	s.add_child(g)
	return g


## La voce del luogo (ambiente_sonoro.gd): il fondo `nome` si sente entro `raggio` metri da qui.
static func _voce(genitore: Node3D, dove: Vector3, nome: String, raggio: float, forza: float) -> void:
	var v := Node3D.new()
	v.position = dove
	v.set_meta("voce", nome)
	v.set_meta("raggio", raggio)
	v.set_meta("forza", forza)
	v.add_to_group("voci_luogo")
	genitore.add_child(v)


## Il terreno a `x`, `z` metri dal centro dello spiazzo (in coordinate di `radice`).
static func _q(t: TerraLontana, radice: Node3D, x: float, z: float, su := 0.0) -> Vector3:
	return t._suolo(float(t.def.arrivo.x) + x, float(t.def.arrivo.z) + z) - radice.position + Vector3(0, su, 0)


## Un lampione di canna: il fusto si piega sotto la sua zucca di carta. `verso`: l'angolo (come ovunque, 0 = +z) da cui pende la lanterna.
static func _lampione(radice: Node3D, dove: Vector3, verso: float, con_luce: bool, misura := 1.0) -> void:
	var g := _gruppo(radice, dove, verso - PI * 0.5)
	pezzo("canna_lume", "canna", g, Vector3(0, -0.06, 0), 0.0, misura, 170.0)
	if con_luce:
		Edifici.luce_notte(Vector3(1.12, 2.45, 0) * misura, CALDO, 3.2, 11.0, g)
		g.add_child(Edifici.falene(Vector3(1.12, 2.5, 0) * misura))


## Quello che resta degli stessi mondi, sparso lontano dall'arrivo (`reliquie` in shared/mappe.js, che ne fa anche gli ostacoli): volti del coro nella Selva,
## altri serpenti nella Distesa, portali rossi piegati nel Lago. `s` sta nel centro della mappa.
static func reliquie(t: TerraLontana, s: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	for q in t.def.reliquie:
		var x := float(q[0])
		var z := float(q[1])
		var m := float(q[3])
		var g := _gruppo(s, t._suolo(x, z) - s.position, float(q[2]))
		match t.id:
			"selva":
				g.position.y -= 1.1 * m
				g.rotation.z = rng.randf_range(-0.12, 0.12)
				g.rotation.x = rng.randf_range(-0.08, 0.02)
				pezzo("cantore", "coro", g, Vector3.ZERO, 0.0, m, 260.0)
				_voce(g, Vector3(0, 2, 0), "canto", 26.0, 0.20)
				Statue.fiammella(Color(0.72, 1.0, 0.42), g, Vector3(0, 2.3, 2.0) * m, 0.8, 120.0)
				Luoghi._luce_notte(g, Vector3(0, 5.0, -12.0) * m, Color(0.90, 0.90, 0.66), 2.6, 9.0)
				Luoghi._pulviscolo(g, Vector3(0, 1.0, -2.6), Vector3(2.4, 0.6, 2.4), 12, Color(0.88, 0.84, 0.46))
			"distesa":
				var giro := float(q[2])
				var quota := func(lx: float, lz: float) -> float:          # il terreno sotto un punto del serpente
					return t._suolo(x + (lx * cos(giro) + lz * sin(giro)) * m, z + (lz * cos(giro) - lx * sin(giro)) * m).y - s.position.y - g.position.y
				var cranio := pezzo("cranio_cobra", "osso", g, Vector3(0, quota.call(0.0, 0.0) + 0.35 * m, 0), 0.0, 0.82 * m, 260.0)
				cranio.rotation = Vector3(-0.10, 0.14, 0.16)
				var forme := ["costole_c", "costole_a", "costole_b"]
				for k in range(3):
					var lz: float = [4.6, 6.3, 8.0][k]
					var c := pezzo(forme[k], "osso", g, Vector3(0, quota.call(0.0, lz) - 0.75 * m, lz * m), rng.randf_range(-0.10, 0.10), 0.55 * m, 260.0)
					c.rotation.z = rng.randf_range(-0.16, 0.16)
				for k in range(3):
					var lz := 9.8 + 1.0 * k
					var v := _osso("vertebra", g, Vector3(0.35 * k * k * m, quota.call(0.35 * k * k, lz) + 0.05, lz * m), 0.35 * k, 0.05, (0.42 - 0.06 * k) * m)
					v.visibility_range_end = 160.0
			"lago":
				g.position.y -= 0.35 * m
				g.rotation.x = rng.randf_range(-0.10, 0.10)
				g.rotation.z = rng.randf_range(-0.14, 0.14)
				pezzo("portale_rosso", "lacca", g, Vector3.ZERO, 0.0, m, 300.0)


# ------------------------------------------------------------------ la Selva: il Cantore
static func _selva(t: TerraLontana, radice: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3021
	# il volto, con la bocca sulla strada
	var g := _gruppo(radice, _q(t, radice, 0, 27.0, -0.12))
	pezzo("cantore", "cantore", g)
	_voce(g, Vector3(0, 3, 0), "canto", 48.0, 0.34)
	for q in [[0.0, 5.62, -3.4, 1.0], [-1.0, 5.25, -0.6, 0.8], [0.95, 5.15, 1.0, 0.72]]:
		pezzo("zucca", "canna", g, Vector3(q[0], q[1], q[2]), rng.randf() * TAU, q[3], 130.0)
	Edifici.luce_notte(Vector3(0, 3.7, -3.4), CALDO, 4.2, 15.0, g)
	Luoghi._luce_notte(g, Vector3(0, 5.5, -14.0), Color(0.88, 0.90, 0.68), 3.4, 26.0)          # la luna sta dietro: il volto lo schiarisce la radura
	Luoghi._nebbia(g, Vector3(0, 1.2, -6.5), Vector3(11, 4.2, 12), 0.05, Color(0.74, 0.74, 0.60))
	Luoghi._pulviscolo(g, Vector3(0, 1.0, -7.0), Vector3(5.0, 0.8, 5.0), 26, Color(0.88, 0.84, 0.46))
	# massi ai suoi piedi, come se fosse uscito dalla terra
	var sasso := Rupi.materia(t.id, TerraLontana._materiali[t.id], Rupi.MASSI)
	for q in [[-7.4, 24.6, 1, 1.5], [-6.2, 22.0, 2, 0.8], [7.3, 24.0, 3, 1.4], [6.0, 21.4, 1, 0.7], [-7.9, 29.6, 2, 1.7], [8.0, 29.0, 1, 1.6]]:
		Rupi.una("masso_%d" % int(q[2]), sasso, radice, _q(t, radice, q[0], q[1], -0.35), rng.randf() * TAU, q[3])
	# il coro: tre volti piccoli, affondati nel muschio, ognuno col suo lume in bocca
	for q in [[-6.9, 16.4, 0.115, -0.42], [7.4, 18.8, 0.135, 0.38], [9.6, 10.6, 0.095, 0.74]]:
		var c := _gruppo(radice, _q(t, radice, q[0], q[1], -0.12), q[3])
		c.rotation.z = rng.randf_range(-0.10, 0.10)
		pezzo("cantore", "coro", c, Vector3.ZERO, 0.0, q[2], 140.0)
		Statue.fiammella(Color(0.72, 1.0, 0.42), c, Vector3(0, 1.4, 2.0) * float(q[2]), 0.42, 90.0)
		Luoghi._luce_notte(c, Vector3(0, 6.5, -16.0) * float(q[2]), Color(0.90, 0.90, 0.66), 1.5, 4.5)
	# i lampioni: sei attorno allo spiazzo, due coppie sulla strada
	for k in range(6):
		var a := TAU * (k + 0.5) / 6.0
		_lampione(radice, Vector3(sin(a) * 12.5, 0, cos(a) * 12.5), a + PI, k in [1, 4])
	for sx in [-1.0, 1.0]:
		_lampione(radice, _q(t, radice, sx * 4.4, 18.6), -sx * PI * 0.5, sx > 0.0, 0.92)
	# la canna cava: la porta verso chi arriva, dentro una lanterna
	var casa := _gruppo(radice, Vector3(-7.5, -0.05, -7.0), -2.32)
	pezzo("canna_cava", "canna", casa)
	Edifici.luce_notte(Vector3(0, 2.6, 0), CALDO, 2.6, 7.5, casa)


# ------------------------------------------------------------------ la Distesa: le costole del cobra
## Un pezzo dello scheletro voltato e inclinato: `pende` abbassa il davanti (+z).
static func _osso(nome: String, genitore: Node3D, dove: Vector3, giro: float, pende: float, misura: float) -> Statue:
	var q := pezzo(nome, "osso", genitore, dove, 0.0, misura)
	q.basis = Basis(Vector3.UP, giro) * Basis(Vector3.RIGHT, pende) * Basis.from_scale(Vector3.ONE * misura)
	return q


static func _distesa(t: TerraLontana, radice: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	var S: Dictionary = t.def.scheletro
	# le costole, la spina, la coda che affonda nella duna, il collo che scende
	for c in S.costole:
		pezzo("costole_" + String(c[4]), "osso", radice, _q(t, radice, float(c[0]), float(c[1])), float(c[2]), float(c[3]))
	for v in S.vertebre:
		_osso("vertebra", radice, _q(t, radice, float(v[0]), float(v[2]), float(v[1])), float(v[3]), float(v[4]), float(v[5]))
	# il cappuccio e il cranio, posati lungo la china
	var posa := func(e: Array, mezza: float) -> Array:
		var giro := float(e[2])
		var avanti := Vector2(sin(giro), cos(giro)) * mezza * float(e[3])
		var su := _q(t, radice, float(e[0]) - avanti.x, float(e[1]) - avanti.y)
		var giu := _q(t, radice, float(e[0]) + avanti.x, float(e[1]) + avanti.y)
		return [(su + giu) * 0.5, atan2(su.y - giu.y, 2.0 * mezza * float(e[3]))]
	var p1: Array = posa.call(S.cappuccio, 5.5)
	_osso("cappuccio", radice, (p1[0] as Vector3) + Vector3(0, 0.55, 0), float(S.cappuccio[2]), p1[1], float(S.cappuccio[3]))
	var p2: Array = posa.call(S.cranio, 3.0)
	var mc := float(S.cranio[3])
	var cranio := _gruppo(radice, (p2[0] as Vector3) + Vector3(0, 1.12 * mc, 0))
	cranio.basis = Basis(Vector3.UP, float(S.cranio[2])) * Basis(Vector3.RIGHT, p2[1])
	pezzo("cranio_cobra", "osso", cranio, Vector3.ZERO, 0.0, mc)
	# nelle orbite cova ancora qualcosa
	for sx in [-1.0, 1.0]:
		Statue.fiammella(Color(1.0, 0.36, 0.08), cranio, Vector3(sx * 1.22, 1.00, -0.75) * mc, 1.15, 170.0)          # (il piede della fiamma sta dietro l'orlo dell'orbita)
	Luoghi._luce_notte(cranio, Vector3(0, 1.3, 0.2) * mc, Color(1.0, 0.50, 0.24), 3.2, 11.0)
	Luoghi._luce_notte(radice, _q(t, radice, 0.5, 24.0, 5.0), Color(1.0, 0.80, 0.66), 2.6, 22.0)          # la luna sta dietro: le ossa giù per la duna le schiarisce la sabbia
	_voce(radice, Vector3(0, 4, 0), "ossa", 44.0, 0.34)
	# --- il campo delle carovane: la veranda contro le costole, il fuoco, i teli tesi da una costola all'altra
	var corda := Edifici.mat(Color(0.30, 0.22, 0.14), 0.95)
	var palo := Edifici.legno(Color(0.24, 0.16, 0.10))
	var rosso := Color(0.52, 0.12, 0.08)
	var ocra := Color(0.74, 0.44, 0.17)
	var sabbia := Color(0.82, 0.68, 0.45)
	var lega := func(a: Vector3, b: Vector3) -> void:
		var c := Edifici.cilindro(0.018, 0.018, a.distance_to(b), Vector3.ZERO, corda, radice, 5)
		c.transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())), (a + b) * 0.5)
	# la veranda: fra tre costole di sinistra e due pali piantati fuori
	var pali := [Vector3(-9.6, 2.5, -9.6), Vector3(-9.9, 2.3, -3.8)]
	for q: Vector3 in pali:
		Edifici.cilindro(0.05, 0.075, q.y + 0.5, Vector3(q.x, q.y * 0.5 - 0.1, q.z), palo, radice, 7)
		lega.call(q, Vector3(q.x - 1.5, 0.0, q.z + (-0.7 if q.z < -6.0 else 0.7)))
	Tenda.crea(radice, Vector3(-5.15, 4.3, -9.7), pali[0], pali[1], Vector3(-5.25, 4.4, -3.9), rosso, sabbia, 0.55, 5, 0.35)
	# sotto: il tappeto, la tavola col tè ancora da bere, i cuscini, le giare, i sacchi e i tappeti di chi domani riparte
	Tenda.tappeto(radice, Vector3(-7.3, 0, -6.7), 0.06, Vector2(2.5, 3.7))
	pezzo("tavola", "desco", radice, Vector3(-7.3, 0.03, -6.8), 0.5, 1.0, 60.0)
	for q in [[-6.45, -6.2, 0.5, rosso], [-7.9, -5.7, 1.2, ocra], [-7.5, -7.9, 0.2, Color(0.12, 0.16, 0.30)]]:
		cuscino(radice, Vector3(q[0], 0.03, q[1]), q[2], q[3])
	pezzo("giare", "coccio", radice, Vector3(-9.0, 0, -8.9), 2.5, 1.0, 90.0)
	pezzo("bagagli", "iuta", radice, Vector3(-5.95, 0, -9.35), 0.25, 1.0, 90.0)
	pezzo("giare", "coccio", radice, Vector3(6.6, 0, 1.9), -1.3, 0.92, 90.0)
	pezzo("bagagli", "iuta", radice, Vector3(-3.6, 0, 5.6), 2.2, 0.94, 90.0)
	lega.call(Vector3(-7.5, 3.05, -6.7), Vector3(-7.5, 2.45, -6.7))
	Edifici.lanterna_carta(Vector3(-7.5, 2.42, -6.7), Color(1.0, 0.62, 0.28), radice, 0.62)
	Edifici.luce_notte(Vector3(-7.5, 1.9, -6.7), CALDO, 2.4, 7.0, radice)
	# le vele d'ombra, da una costola di qua a una di là: si incrociano sopra la testa di chi arriva
	Tenda.crea(radice, Vector3(-4.6, 6.5, -1.7), Vector3(4.6, 6.4, 1.0), Vector3(5.1, 5.6, 3.6), Vector3(-5.1, 5.7, 1.0), ocra, rosso, 0.8, 0, 0.45)
	Tenda.crea(radice, Vector3(-5.0, 5.8, 3.7), Vector3(4.7, 6.6, 6.4), Vector3(4.4, 6.7, 8.9), Vector3(-5.2, 5.3, 6.4), rosso, sabbia, 0.75, 0, 0.6)
	# lanterne appese alla spina, e stracci rossi legati alle costole da chi è passato
	for q in [[-7.4, 1.5, 0.95], [-2.0, 1.9, 1.1], [3.4, 1.6, 1.0], [8.9, 1.2, 0.9]]:
		var su := Vector3(rng.randf_range(-0.3, 0.3), 7.5, float(q[0]))
		lega.call(su, su - Vector3(0, float(q[1]), 0))
		Edifici.lanterna_carta(su - Vector3(0, float(q[1]) - 0.1, 0), Color(1.0, 0.52, 0.20), radice, float(q[2]))
	for z in [-7.4, 3.4]:
		Edifici.luce_notte(Vector3(0, 5.2, z), CALDO, 3.4, 12.0, radice)
	radice.add_child(Edifici.falene(Vector3(0, 5.4, 3.4)))
	for q in [[-5.0, 3.9, -12.4, 0.5, 1.5], [5.1, 3.4, -4.3, 0.42, 1.9], [4.9, 4.4, 6.5, 0.5, 1.3], [-4.8, 4.8, 9.0, 0.45, 2.1], [3.9, 7.2, 12.0, 0.6, 2.4], [-3.4, 7.7, 9.4, 0.5, 1.7]]:
		Drappo.crea(radice, Vector3(q[0], q[1], q[2]), q[3], q[4], rosso, 0.75, 0.0, PI * 0.5 + rng.randf_range(-0.4, 0.4), 120.0)
	# il fuoco, coi sacchi per sedersi
	var fuoco := _gruppo(radice, Vector3(-2.6, 0, 3.8))
	var sasso := Edifici.pietra(Color(0.42, 0.30, 0.24))
	for k in range(9):
		var a := TAU * k / 9.0
		Edifici.scatola(Vector3(0.30, 0.20, 0.24), Vector3(sin(a) * 0.62, 0.06, cos(a) * 0.62), sasso, fuoco).rotation = Vector3(0.1 * sin(k * 2.0), a, 0.12 * cos(k * 3.0))
	var f := Fuoco.crea(0.72, "fuoco", true, 13.0, 2.6)
	f._alfa *= 0.35
	fuoco.add_child(f)
	Luoghi._pulviscolo(radice, Vector3(0, 1.2, 4.0), Vector3(7.0, 1.0, 10.0), 20, Color(1.0, 0.62, 0.30))


# ------------------------------------------------------------------ il Lago: i loti che si inchinano
## Un loto di marmo alto otto metri. Nel cuore ha un lume, e di notte gli cadono petali di luce.
static func _loto(genitore: Node3D, dove: Vector3, giro: float, misura := 1.15) -> void:
	var g := _gruppo(genitore, dove, giro)
	pezzo("loto_chino", "loto", g, Vector3.ZERO, 0.0, misura)
	Statue.fiammella(Color(1.0, 0.70, 0.46), g, Vector3(4.42, 5.75, 0) * misura, 0.75, 140.0)
	Edifici.luce_notte(Vector3(4.9, 3.9, 0) * misura, Color(1.0, 0.76, 0.66), 2.6, 14.0, g)
	Luoghi._luce_notte(g, Vector3(1.6, 6.4, -5.5), Color(0.92, 0.88, 0.80), 2.2, 13.0)          # la luna sta dietro ai fiori: chi arriva li vedrebbe in ombra
	Luoghi._petali(g, Vector3(4.6, 5.0, 0) * misura, Color(0.76, 0.60, 0.44))


## Un portale di lacca scolpito, con due lanterne di carta sotto la trave. La luce sta dalla parte di chi arriva (-z): di là lo schiarisce la luna, di qua sarebbe nero.
static func portale(genitore: Node3D, dove: Vector3, giro: float, misura := 1.0) -> void:
	var g := _gruppo(genitore, dove, giro)
	pezzo("portale_rosso", "lacca", g, Vector3.ZERO, 0.0, misura)
	for sx in [-1.0, 1.0]:
		Edifici.lanterna_carta(Vector3(sx * 1.55, 3.42, 0) * misura, Color(1.0, 0.56, 0.24), g, 0.62)
	Edifici.luce_notte(Vector3(0, 2.7, -2.4) * misura, Color(1.0, 0.82, 0.68), 3.0, 9.0, g)


## Un bocciolo di marmo col lume acceso; `luce`: quanto rischiara attorno (0 = solo il suo lume).
static func bocciolo(genitore: Node3D, dove: Vector3, giro: float, luce := 0.0, misura := 1.0) -> void:
	var g := _gruppo(genitore, dove, giro)
	pezzo("loto_lume", "loto_lume", g, Vector3.ZERO, 0.0, misura, 150.0)
	Statue.fiammella(Color(1.0, 0.74, 0.48), g, Vector3(0, 1.72, 0) * misura, 0.5, 120.0)
	if luce > 0.0:
		Edifici.luce_notte(Vector3(0, 2.0, 0) * misura, CALDO, luce, 10.0, g)


static func _lago(t: TerraLontana, radice: Node3D) -> void:
	# i due loti che si inchinano sulla strada
	for sx in [-1.0, 1.0]:
		_loto(radice, _q(t, radice, sx * 11.6, 10.0, -0.1), 0.0 if sx < 0.0 else PI)          # (così in mezzo si vede l'anello)
	_voce(radice, Vector3(0, 4, 10.0), "loti", 42.0, 0.26)
	# i lumi: sei boccioli attorno allo spiazzo
	for k in range(6):
		var a := TAU * (k + 0.5) / 6.0
		bocciolo(radice, _q(t, radice, sin(a) * 13.2, cos(a) * 13.2, -0.05), a * 2.3, 2.8 if k % 3 == 1 else 0.0)
		if k % 3 == 1:
			radice.add_child(Edifici.falene(_q(t, radice, sin(a) * 13.2, cos(a) * 13.2, 2.1)))
	# il riposo di chi arriva: un baldacchino di foglie di giada, una tavola bassa con l'incenso
	var r := _gruppo(radice, Vector3(-7.4, 0, -6.6), 0.8)
	for q in [[0.0, -1.3, 1.22, 0.3], [-2.5, 0.5, 1.0, 2.2], [2.4, 0.2, 0.92, 4.1], [-1.2, 2.5, 0.74, 5.2], [1.6, 2.7, 0.62, 1.2]]:
		pezzo("foglia_loto", "giada", r, Vector3(q[0], -0.1, q[1]), q[3], q[2], 170.0)
	Tenda.tappeto(r, Vector3(0.1, 0, 0.6), 0.35, Vector2(2.4, 3.3), Color(0.10, 0.24, 0.26), Color(0.30, 0.09, 0.20), Color(0.86, 0.78, 0.60))
	pezzo("tavola", "desco", r, Vector3(0.1, 0.03, 0.6), 0.9, 1.0, 60.0)
	for q in [[0.75, 1.35, 0.7, Color(0.62, 0.20, 0.32)], [-0.7, 0.9, 1.3, Color(0.62, 0.52, 0.40)], [0.35, -0.55, 0.1, Color(0.14, 0.34, 0.36)]]:
		cuscino(r, Vector3(q[0], 0.03, q[1]), q[2], q[3])
	Edifici.lanterna_carta(Vector3(0.35, 2.75, 0.55), Color(1.0, 0.70, 0.46), r, 0.62)
	Edifici.luce_notte(Vector3(0.35, 1.8, 0.55), CALDO, 2.4, 7.0, r)
	# l'anello di luna, in mezzo all'acqua: l'altra metà la fa lo specchio (lago.gd glielo dice)
	pezzo("anello_luna", "marmo", radice, Vector3(ANELLO.x, float(t.def.terreno.acqua) - radice.position.y, ANELLO.y - float(t.def.arrivo.z)))


## Un cuscino da terra, per chi si siede attorno a una tavola bassa: gonfio in mezzo, tirato ai quattro angoli, con le nappe.
static func cuscino(genitore: Node3D, dove: Vector3, giro: float, colore: Color) -> void:
	if _cuscino == null:
		_cuscino = _forma_cuscino()
	if not _fodere.has(colore):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/cuscino.gdshader")
		m.set_shader_parameter("campo", colore)
		_fodere[colore] = m
	var c := MeshInstance3D.new()
	c.mesh = _cuscino
	c.material_override = _fodere[colore]
	c.position = dove
	c.rotation.y = giro
	c.visibility_range_end = 60.0
	genitore.add_child(c)


static func _forma_cuscino() -> ArrayMesh:
	const N := 14
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertice := func(p: Vector3, uv: Vector2) -> void:
		st.set_uv(uv)
		st.set_color(Color(1, 1, 1) * clampf(0.42 + p.y * 3.4, 0.35, 1.0))
		st.add_vertex(p)
	var base := 0
	for faccia: float in [1.0, -1.0]:
		for j in range(N + 1):
			for i in range(N + 1):
				var u := sin((float(i) / N - 0.5) * PI)
				var v := sin((float(j) / N - 0.5) * PI)          # più fitto verso gli orli
				var gonfio := pow(maxf((1.0 - u * u) * (1.0 - v * v), 0.0), 0.40)
				var seduto := 0.030 * exp(-(u * u + v * v) * 5.0) if faccia > 0.0 else 0.0
				var y: float = 0.10 + (0.125 if faccia > 0.0 else 0.098) * faccia * gonfio - seduto
				vertice.call(Vector3(0.33 * u * (1.0 - 0.11 * (1.0 - v * v)), y, 0.33 * v * (1.0 - 0.11 * (1.0 - u * u))), Vector2(u, v))
		for j in range(N):
			for i in range(N):
				var k := base + j * (N + 1) + i
				for q in ([k, k + 1, k + N + 2, k, k + N + 2, k + N + 1] if faccia > 0.0 else [k, k + N + 2, k + 1, k, k + N + 1, k + N + 2]):
					st.add_index(q)
		base += (N + 1) * (N + 1)
	# le nappe: un nodo e un ciuffo che si allarga, a ogni angolo
	for a in range(4):
		var via := Vector3.FORWARD.rotated(Vector3.UP, PI * 0.25 + a * PI * 0.5)
		var fianco := via.cross(Vector3.UP)
		var tagli: Array = [[0.455, 0.004, 0.100], [0.468, 0.017, 0.094], [0.485, 0.011, 0.082], [0.530, 0.024, 0.030], [0.548, 0.026, 0.008]]
		for t in tagli:
			for l in range(6):
				var g := TAU * l / 6.0
				vertice.call(via * t[0] + Vector3(0, t[2], 0) + (fianco * cos(g) + Vector3.UP * sin(g) * 0.7) * t[1], Vector2(0.88, 0.88))
		for r in range(tagli.size() - 1):
			for l in range(6):
				var k := base + r * 6 + l
				var k2 := base + r * 6 + (l + 1) % 6
				for q in [k, k + 6, k2, k2, k + 6, k2 + 6]:
					st.add_index(q)
		base += tagli.size() * 6
	st.generate_normals()
	return st.commit()


## L'anello di luna: dove sta (metri dal centro della mappa) e il suo raggio (RA in arrivi.py).
const ANELLO := Vector3(0, -63, 14.0)
