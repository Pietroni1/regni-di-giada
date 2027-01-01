class_name Vestigia
extends RefCounted
## La città in rovina delle Vestigia del Trono Vuoto (shared/mappe.js, voce `citta`): la Porta dei Giuramenti, da cui due braccia di pietra si
## stringevano la mano sopra la via (una è ancora tesa sul vuoto, l'altra è a terra); la Via Regia fra i re; la terrazza del tempio, con le costole
## della volta rimaste in piedi come una corona, e il trono vuoto sotto l'anello spezzato; le case sventrate, la torre mozza, l'acquedotto all'orizzonte.
## Le forme sono scolpite (modelli/rovine.glb, tools/effetti/rovine.py): ogni pezzo è una Statue, che `Edifici.fondi` salta e che tiene i suoi livelli
## di dettaglio; i pezzi piccoli e ripetuti vanno a mucchi (`_molti`). Il resto delle cose ferme sta nel nodo «Citta» (fuso per materiale da
## TerraLontana), fuochi, luci, nebbia e corvi in «CittaViva». Gli ostacoli li dà shared/mappe.js (urtiMappe) dalle stesse misure.

const VIOLA := Color(0.72, 0.52, 1.0)
const PALLIDO := Color(0.86, 0.8, 1.0)
## I corsi di pietra di rovine.py (CORSO): alti e lunghi così.
const CORSO := Vector2(0.62, 1.30)
const CAMPATA := 23.5          # una campata dell'acquedotto, com'è scolpita

static var _forme: Dictionary = {}
static var _pietre: Dictionary = {}


static func crea(t: TerraLontana) -> void:
	var C: Dictionary = t.def.citta
	var s := Node3D.new()
	s.name = "Citta"
	s.position = t.origine
	t.add_child(s)
	var v := Node3D.new()
	v.name = "CittaViva"
	v.position = t.origine
	t.add_child(v)
	var rng := RandomNumberGenerator.new()
	rng.seed = 73301
	var M := {
		"scura": Edifici.pietra(Color(0.2, 0.2, 0.24)),
		"candela": Edifici.lume(Color(1.0, 0.8, 0.5), 3.0, 0.2),
		"cera": Edifici.mat(Color(0.62, 0.58, 0.5), 0.8),
	}
	var cupi: Array = []
	var posatoi: Array = []
	_porta(t, s, C, posatoi)
	_via(t, s, v, C, M, rng, posatoi)
	_tempio(t, s, v, C, M, rng, posatoi)
	_case(t, s, v, C, M, rng, posatoi, cupi)
	_torre(t, s, v, C, posatoi)
	_sparsi(t, s, C, rng, posatoi, cupi)
	_acquedotto(t, s)
	_gigli(t, C)
	cupi.append(t._suolo(float(C.tempio.x), float(C.tempio.z) + 14.0))
	cupi.append(t._suolo(float(C.porta.x), float(C.porta.z)))
	cupi.append(t._suolo(float(C.torre.x), float(C.torre.z)))
	var mondo_posatoi: Array = []
	for p in posatoi:
		mondo_posatoi.append(t.origine + (p as Vector3))
	Corvi.crea_in(t, cupi, mondo_posatoi)


## Una forma di modelli/rovine.glb (i nomi: FORME in rovine.py).
static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/rovine.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme[nome]


## Le pietre della città (parametri di scolpita.gdshader). Nei modelli il verde dei vertici a zero è il secondo materiale (`altro`: travi, oro, rune, finestre accese),
## l'alfa a zero il terzo (`rupe`: le tegole, il pelo del mantello).
static func pietra(nome: String) -> ShaderMaterial:
	if _pietre.is_empty():
		var sasso := {"colore": Color(0.37, 0.36, 0.395), "muschio": 0.40, "colature": 0.70, "crepe": 0.30, "pelle": Statue.pelle(), "forza_pelle": 0.9}
		var muro := sasso.merged({"corsi": CORSO, "rupe": Color(0.13, 0.15, 0.20), "altro": Color(0.15, 0.115, 0.10), "altro_metallo": 0.0, "muschio": 0.5}, true)
		_pietre = {
			"sasso": sasso,
			"muro": muro,
			"torretta": muro.merged({"tondo": Vector4(-4.5, 3.5, 1.95, 1.55)}, true),
			"torre": muro.merged({"tondo": Vector4(0, 0, 9.0, 4.1), "altro": Color(0.03, 0.03, 0.05), "altro_luce": VIOLA, "forza_luce": 2.6}, true),
			"ponte": sasso.merged({"corsi": Vector2(1.05, 1.90), "lato_pelle": 5.0, "crepe": 0.0}, true),
			"trono": sasso.merged({"colore": Color(0.36, 0.35, 0.40), "muschio": 0.15, "altro": Color(0.30, 0.16, 0.46), "altro_metallo": 0.1, "altro_luce": VIOLA, "forza_luce": 3.0}, true),
			"rune": sasso.merged({"altro": Color(0.22, 0.17, 0.32), "altro_metallo": 0.0, "altro_luce": Color(0.44, 0.24, 1.0), "forza_luce": 1.15}, true),
			"mantello": {"colore": Color(0.34, 0.075, 0.060), "panno": 1.0, "altro": Color(0.80, 0.56, 0.20), "altro_metallo": 0.35, "rupe": Color(0.62, 0.58, 0.54), "muschio": 0.0, "colature": 0.25, "crepe": 0.0},
			"corona": {"colore": Color(0.86, 0.60, 0.20), "metallo": 0.5, "verderame": 0.0, "muschio": 0.0, "colature": 0.15, "crepe": 0.0, "altro": Color(0.55, 0.05, 0.10),
					"altro_metallo": 0.1, "altro_luce": Color(1.0, 0.25, 0.35), "forza_luce": 0.5},
			"ferro": {"colore": Color(0.13, 0.125, 0.14), "metallo": 0.5, "verderame": 0.10, "muschio": 0.0, "colature": 0.4, "crepe": 0.0},
			"braciere": sasso.merged({"altro": Color(0.17, 0.155, 0.16), "altro_metallo": 0.75}, true),
		}
	return Statue.materia(_pietre[nome])


## Quanto presto le rovine passano alle versioni leggere (`lod_bias`): a metà distanza del solito non si vede, e i triangoli a schermo sono due quinti in meno.
const FINEZZA := 0.45


static func _pezzo(nome: String, che: String, genitore: Node3D, dove := Vector3.ZERO, giro := 0.0, misura := Vector3.ONE, vista := 0.0) -> Statue:
	var q := Statue.new()
	q.name = nome
	q.mesh = forma(nome)
	q.material_override = pietra(che)
	q.position = dove
	q.rotation.y = giro
	q.scale = misura
	q.visibility_range_end = vista
	q.lod_bias = FINEZZA
	genitore.add_child(q)
	return q


## I pezzi piccoli e ripetuti (cordoli, gradini, macerie…): un mucchio ogni 24 metri, così ognuno ha il suo livello di dettaglio.
static func _molti(genitore: Node3D, nome: String, che: String, posti: Array, vista := 140.0) -> void:
	var zolle := {}
	for q: Transform3D in posti:
		var z := Vector2i(floori(q.origin.x / 24.0), floori(q.origin.z / 24.0))
		if not zolle.has(z):
			zolle[z] = []
		zolle[z].append(q)
	for z in zolle:
		var qui: Array = zolle[z]
		var centro := Vector3.ZERO
		for q: Transform3D in qui:
			centro += q.origin / qui.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = forma(nome)
		mm.instance_count = qui.size()
		for i in range(qui.size()):
			mm.set_instance_transform(i, Transform3D((qui[i] as Transform3D).basis, (qui[i] as Transform3D).origin - centro))
		var n := MultiMeshInstance3D.new()
		n.name = "Molti_" + nome
		n.multimesh = mm
		n.material_override = pietra(che)
		n.position = centro
		n.visibility_range_end = vista
		n.lod_bias = FINEZZA
		genitore.add_child(n)


## Punto del terreno in coordinate del nodo della città (locali della mappa, quota vera).
static func _q(t: TerraLontana, lx: float, lz: float, su := 0.0) -> Vector3:
	return t._suolo(lx, lz) - t.origine + Vector3(0, su, 0)


static func _gruppo(s: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	s.add_child(g)
	return g


static func _candele(g: Node3D, pos: Vector3, quante: int, M: Dictionary, rng: RandomNumberGenerator, sparse := 0.45) -> void:
	for k in range(quante):
		var p := pos + Vector3(rng.randf_range(-sparse, sparse), 0, rng.randf_range(-sparse, sparse))
		var h := rng.randf_range(0.12, 0.34)
		Edifici.cilindro(0.035, 0.045, h, p + Vector3(0, h * 0.5, 0), M.cera, g, 5)
		Scenografia._senza_ombra(Edifici.cilindro(0.0, 0.03, 0.1, p + Vector3(0, h + 0.05, 0), M.candela, g, 4))


## (numeri tirati e buttati: le cose che vengono dopo, prese dallo stesso dado, restano dov'erano prima che la città fosse scolpita)
static func _salta(rng: RandomNumberGenerator, quanti: int) -> void:
	for k in range(quanti):
		rng.randf()


## Uno stendardo lacero appeso a un'asta orizzontale, col segno dell'anello spezzato.
static func _drappo(g: Node3D, pos: Vector3, largo: float, lungo: float, giro := 0.0) -> void:
	Drappo.crea(g, pos, largo, lungo, Color(0.52, 0.09, 0.11), 0.6, 2.0, giro, 200.0)


# ------------------------------------------------------------------ la soglia dei pellegrini: dove si arriva
## Un portale: due colonne del tempio a mezza misura, l'architrave e i moncherini di un arco a punta. `sano` falso: una colonna è spezzata (quelli sparsi nella piana).
static func portale(g: Node3D, sano: bool) -> void:
	for sx in [-1.0, 1.0]:
		var intera: bool = sano or sx < 0.0
		_pezzo("colonna" if intera else "colonna_tronca", "sasso", g, Vector3(sx * 3.03, 0, 0), 0.0, Vector3.ONE * 0.5)
		if intera:
			_pezzo("costola_corta", "sasso", g, Vector3(sx * 3.03, 0, 0), sx * PI * 0.5, Vector3.ONE * 0.5)
	_pezzo("architrave" if sano else "architrave_rotta", "sasso", g, Vector3(0, 6.52, 0), 0.0, Vector3.ONE * 0.5)
	if not sano:
		_pezzo("macerie_a", "sasso", g, Vector3(3.4, -0.1, 1.2), 0.8, Vector3.ONE * 0.9, 170.0)


## Lo spiazzo d'arrivo: l'unica luce calda delle Vestigia. Qualcuno tiene accesi i lampioni, i ceri nella cappella sventrata e il braciere accanto alla guida.
static func arrivo(radice: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var caldo := Color(1.0, 0.66, 0.30)
	var M := {"candela": Edifici.lume(Color(1.0, 0.8, 0.5), 3.0, 0.2), "cera": Edifici.mat(Color(0.62, 0.58, 0.5), 0.8)}
	var porta := _gruppo(radice, Vector3(0, -0.1, 10.5))
	portale(porta, true)
	_drappo(porta, Vector3(0, 6.45, -0.42), 2.2, 2.5, PI)
	for sx in [-1.0, 1.0]:
		Edifici.gonfalone(Vector3(sx * 5.9, 0, 12.5), 6.2, Color(0.52, 0.09, 0.11), radice, 1.1, 3.8, 0.45, 2.0, sx)
	for k in range(6):
		var a := TAU * (k + 0.5) / 6.0
		var g := _gruppo(radice, Vector3(sin(a) * 12.5, -0.05, cos(a) * 12.5), a - PI * 0.5)          # il braccio verso il centro
		_pezzo("lampione", "ferro", g, Vector3.ZERO, 0.0, Vector3.ONE, 160.0)
		Statue.fiammella(caldo, g, Vector3(-1.15, 3.44, 0), 0.52, 130.0)
		if k % 3 == 0:
			Edifici.luce_notte(Vector3(-1.15, 3.4, 0), caldo, 3.4, 12.0, g)
			g.add_child(Edifici.falene(Vector3(-1.15, 3.5, 0)))
	# la cappella: una casa sventrata più piccola, aperta verso chi arriva, coi ceri sulla mensola
	var c := _gruppo(radice, Vector3(-7.5, -0.12, -7.0), CAPPELLA.y)
	_pezzo("casa_luna", "muro", c, Vector3.ZERO, 0.0, Vector3.ONE * CAPPELLA.x)
	var mensola := Vector3(-3.35, 1.2, 2.68) * CAPPELLA.x
	Edifici.scatola(Vector3(1.0, 0.09, 0.36), mensola, Edifici.pietra(Color(0.2, 0.2, 0.24)), c)
	_candele(c, mensola + Vector3(0, 0.05, 0), 7, M, rng, 0.38)
	_candele(c, Vector3(-0.2, 0.05, 1.5), 8, M, rng, 0.8)
	Edifici.luce_notte(mensola + Vector3(0.5, 0.7, -0.8), Color(1.0, 0.75, 0.45), 2.6, 9.0, c)
	_pezzo("macerie_c", "sasso", c, Vector3(2.7, 0.0, 1.7), 1.0)
	# il braciere della guida
	_pezzo("braciere", "braciere", radice, Vector3(7.0, -0.05, 3.2), 0.6, Vector3.ONE * 0.85)
	var f := Fuoco.crea(0.62, "fuoco", true, 12.0, 2.0)
	f.position = Vector3(7.0, 1.2, 3.2)
	f._alfa *= 0.28          # in alto, sul braciere: la pozza dipinta a terra quasi non serve, basta la luce vera
	radice.add_child(f)


## La cappella dell'arrivo: quanto è grande rispetto a una casa vera, e quanto è girata (i muri sono ostacoli in shared/mappe.js, voce `urti`).
const CAPPELLA := Vector2(0.62, -1.42)


# ------------------------------------------------------------------ la Porta dei Giuramenti
static func _porta(t: TerraLontana, s: Node3D, C: Dictionary, posatoi: Array) -> void:
	var g := _gruppo(s, _q(t, float(C.porta.x), float(C.porta.z)))
	for sx in [-1.0, 1.0]:
		var c := Vector3(sx * 7.5, 0, 0)
		_pezzo("pilone_intero" if sx < 0.0 else "pilone_rotto", "muro", g, c)
		Statue.fiammella(VIOLA, g, c + Vector3(0, 2.72, -2.42), 1.35, 170.0)          # nella nicchia, verso chi arriva
	# il braccio ancora teso, con lo straccio del giuramento legato al polso
	var c1 := Vector3(-7.5, 0, 0)
	_pezzo("braccio_teso", "sasso", g, c1 + Vector3(2.05, 10.6, 0))
	_drappo(g, c1 + Vector3(5.75, 9.95, -0.55), 1.9, 6.2)
	_drappo(g, c1 + Vector3(5.45, 9.95, 0.55), 1.5, 4.6, PI)
	posatoi.append(g.position + c1 + Vector3(7.4, 11.5, 0))
	posatoi.append(g.position + c1 + Vector3(-4.0, 14.3, -4.0))
	posatoi.append(g.position + c1 + Vector3(0, 21.4, 0))
	posatoi.append(g.position + Vector3(9.2, 8.6, 0))
	# l'altro è venuto giù: la mano aperta ai piedi del pilone, il palmo in su, verso chi arriva; la manica dall'altra parte
	var u := Vector3(-0.50, 0.10, -0.86).normalized()
	var giu := (Vector3.DOWN - u * Vector3.DOWN.dot(u)).normalized()
	var mano := _pezzo("mano_caduta", "sasso", g)
	mano.transform = Transform3D(Basis(u, giu.cross(u), giu), Vector3(10.2, -0.45, -3.0))
	var manica := _pezzo("manica_caduta", "sasso", g, Vector3(8.6, 0.55, 6.2))
	manica.rotation = Vector3(1.25, 0.5, 0.15)
	_pezzo("macerie_b", "sasso", g, Vector3(6.2, -0.1, 3.9), 0.7)
	_pezzo("macerie_a", "sasso", g, Vector3(10.9, -0.1, -2.2), 2.1)
	_pezzo("macerie_c", "sasso", g, Vector3(5.0, -0.05, -3.4), 4.0)
	_pezzo("macerie_c", "sasso", g, Vector3(-4.9, -0.05, 3.6), 1.3)


# ------------------------------------------------------------------ la Via Regia
## Un re di pietra (scolpito: statue.glb) sul suo plinto, le mani sulla spada piantata. `stato`: 0 intero, 1 senza testa,
## 2 spezzato alla vita (il busto giace accanto), 3 intero col volto spaccato e i ceri ai piedi.
static func _re(g: Node3D, stato: int, M: Dictionary, rng: RandomNumberGenerator, posatoi: Array) -> void:
	_pezzo("plinto", "sasso", g)
	var y0 := 1.7
	var pietra := {"colore": Color(0.36, 0.35, 0.385), "muschio": 0.45, "colature": 0.75, "crepe": 0.5, "pelle": Statue.pelle(), "forza_pelle": 0.75}
	var ferro := {"colore": Color(0.20, 0.20, 0.23), "metallo": 0.55, "muschio": 0.2, "altro": Color(0.62, 0.46, 0.20)}
	# la spada piantata davanti ai piedi resta anche quando il re è spezzato
	Statue.crea("re_spada", ferro, g, Vector3(0, y0, 1.22))
	if stato == 2:
		# spezzato alla vita: il moncone, e il busto riverso accanto al plinto
		Statue.crea("re_moncone", pietra, g, Vector3(0, y0, 0))
		var b := Statue.crea("re_busto", pietra, g, Vector3(2.9, 0.75, 1.0))
		b.rotation = Vector3(1.35, 0.7, 0.2)
		_pezzo("macerie_c", "sasso", g, Vector3(2.1, -0.05, -1.0), absf(g.position.z))
		posatoi.append(g.position + Vector3(0.1, y0 + 3.4, 0))
		return
	# quello coi ceri ai piedi ne prende la luce, dal basso
	var veste := pietra if stato != 3 else pietra.merged({"fiamma": Vector4(0, 0.25, 1.75, 3.0), "fiamma_colore": Color(1.0, 0.68, 0.36)})
	Statue.crea("re_corpo", veste, g, Vector3(0, y0, 0))
	if stato == 1:
		# senza testa: il collo mozzo, la testa coronata rotolata ai piedi del plinto
		var te := Statue.crea("re_testa", pietra, g, Vector3(-2.3, 0.62, 1.7))
		te.rotation = Vector3(1.25, 0.55, 0.5)
		posatoi.append(g.position + Vector3(0, y0 + 5.8, 0))
		return
	posatoi.append(g.position + Vector3(0, y0 + 7.2, 0))
	if stato == 3:
		# il volto spaccato: nella crepa un filo di luce; ceri e una ciotola di offerte ai piedi
		var viva := pietra.merged({"altro": Color(0.05, 0.04, 0.09), "altro_metallo": 0.0, "altro_luce": VIOLA, "forza_luce": 1.8})
		Statue.crea("re_testa_rotta", viva, g, Vector3(0, y0 + 5.3, 0))
		_candele(g, Vector3(0, 1.72, 1.2), 7, M, rng, 0.9)
		Edifici.cilindro(0.3, 0.16, 0.14, Vector3(0.9, 1.78, 1.1), M.scura, g, 8)
	else:
		Statue.crea("re_testa", pietra, g, Vector3(0, y0 + 5.3, 0))


static func _via(t: TerraLontana, s: Node3D, v: Node3D, C: Dictionary, M: Dictionary, rng: RandomNumberGenerator, posatoi: Array) -> void:
	var stati := [0, 2, 1, 3, 3, 0, 2, 1]
	var k := 0
	for st in C.statue:
		var x := float(st[0])
		var z := float(st[1])
		var g := _gruppo(s, _q(t, x, z), PI * 0.5 if x < 0.0 else -PI * 0.5)       # guardano la via
		_re(g, stati[k % stati.size()], M, rng, posatoi)
		k += 1
	# i cordoli della via e i lampioni di ferro, uno ogni due statue (alcuni spenti e storti)
	var via: Dictionary = C.via
	var z := float(via.z0)
	var i := 0
	var sani: Array = []
	var rotti: Array = []
	while z < float(via.z1):
		for sx in [-1.0, 1.0]:
			if rng.randf() < 0.75:
				var lungo := rng.randf_range(1.6, 3.0)
				var storto := Vector3(rng.randf_range(-0.05, 0.05), PI * 0.5 + rng.randf_range(-0.08, 0.08), rng.randf_range(-0.05, 0.05))
				var q := Transform3D(Basis.from_euler(storto) * Basis.from_scale(Vector3(maxf(lungo, 2.2) / 3.1, 1.0, 1.0)), _q(t, sx * (float(via.larga) * 0.5 + 0.6), z, -0.02))
				(rotti if lungo < 2.1 else sani).append(q)
		if i % 6 == 3:
			var sx := -1.0 if (i / 6) % 2 == 0 else 1.0
			var acceso := (i / 6) % 3 != 2
			var g := _gruppo(s, _q(t, sx * (float(via.larga) * 0.5 + 1.1), z + 2.0), 0.0)
			g.rotation.z = 0.0 if acceso else sx * 0.16
			_pezzo("lampione", "ferro", g, Vector3.ZERO, PI if sx < 0.0 else 0.0, Vector3.ONE, 160.0)          # il braccio verso la via
			if acceso:
				Statue.fiammella(VIOLA, g, Vector3(-sx * 1.15, 3.44, 0), 0.52, 130.0)
				Luoghi._luce_notte(v, g.position + Vector3(-sx * 1.15, 3.4, 0), VIOLA, 3.6, 17.0)
		z += 3.6
		i += 1
	_molti(s, "cordolo", "sasso", sani)
	_molti(s, "cordolo_rotto", "sasso", rotti)


# ------------------------------------------------------------------ i gigli ragno
## Rossi, a chiazze lungo la Via Regia fino ai piedi della terrazza, mai sulle lastre: segnano la strada di chi non è tornato. (I ciuffi attorno ai
## cespugli del resto della mappa li semina Tenebra.luci_mappa.)
static func _gigli(t: TerraLontana, C: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90417
	var chiazze := FastNoiseLite.new()
	chiazze.seed = 417
	chiazze.frequency = 0.075
	var urti: Array = []
	for o in Dati.gioco.ostacoli:
		if absf(float(o.x) - t.origine.x) < 60.0 and absf(float(o.z) - t.origine.z) < 130.0:
			urti.append([float(o.x), float(o.z), (float(o.r) if o.has("r") else maxf(float(o.hw), float(o.hd))) + 0.35])
	var mezza := float(C.via.larga) * 0.5
	var posti: Array = []
	for k in range(2600):
		if posti.size() >= 380:
			break
		var lato := 1.0 if rng.randf() < 0.5 else -1.0
		var d := 0.5 + 15.0 * pow(rng.randf(), 1.7)                  # fitti contro le lastre, radi verso le case
		var z := rng.randf_range(float(C.via.z0) - 14.0, float(C.via.z1) + 4.0)
		if chiazze.get_noise_2d(lato * d, z) < 0.02 + d * 0.012:
			continue
		var p := t._suolo(lato * (mezza + d), z)
		var libero := true
		for u in urti:
			if Vector2(p.x - u[0], p.z - u[1]).length() < u[2]:
				libero = false
				break
		if libero:
			posti.append([p.x, p.y - 0.03, p.z, rng.randf_range(0.8, 1.3), rng.randf() * TAU])
	var tinte := [Color(1.0, 0.10, 0.14, 0), Color(0.95, 0.08, 0.20, 0), Color(1.0, 0.16, 0.12, 0), Color(0.90, 0.06, 0.12, 0), Color(1.0, 0.13, 0.18, 0), Color(0.86, 0.80, 1.0, 0)]
	Mondo.semina(t, Tenebra.mesh_fiori(), Tenebra.materia_fiori(), posti, 1.0, 0.0, tinte, false, 90.0)


# ------------------------------------------------------------------ la terrazza del tempio e il trono vuoto
## Che cosa resta su ogni colonna intera: la costola della volta, lunga quanto non è caduta (c = corta, m = media, l = lunga). Le lunghe stanno ai lati, dove se ne vede la
## curva: di fronte, dietro il trono, erano due pali.
const COSTOLE := {0: "c", 2: "l", 3: "m", 6: "c", 7: "m", 8: "m", 10: "m", 11: "l", 13: "l", 15: "c"}


static func _tempio(t: TerraLontana, s: Node3D, v: Node3D, C: Dictionary, M: Dictionary, rng: RandomNumberGenerator, posatoi: Array) -> void:
	var T: Dictionary = C.tempio
	var tx := float(T.x)
	var tz := float(T.z)
	var R := float(T.r)
	var n := int(T.colonne)
	var ra := float(T.anello)
	# la gradinata a sud: larghi gradoni che affiorano dal pendio, fra due parapetti
	var spalle: Array = []
	for k in range(9):
		var z := tz - R - 1.0 - k * 2.0
		var larga := 17.0 + k * 0.6
		_pezzo("gradone" if k % 3 != 1 else "gradone_rotto", "sasso", s, _q(t, tx, z, -0.12), PI if k % 2 == 1 else 0.0, Vector3(larga / 17.0, 1.0, 1.0), 170.0)
		for sx in [-1.0, 1.0]:
			if k != 3 or sx < 0.0:
				spalle.append(Transform3D(Basis.IDENTITY, _q(t, tx + sx * (larga * 0.5 + 0.5), z, -0.05)))
	_molti(s, "spalletta", "sasso", spalle, 170.0)
	# l'anello di colonne: più di metà intere, con la costola della volta che si piega verso il centro; fra due intere vicine resta l'architrave, verso una caduta un moncone
	var intere: Array = []
	var basi: Array = []
	for k in range(n):
		var a := TAU * (k + 0.5) / n
		var lx := tx + sin(a) * ra
		var lz := tz + cos(a) * ra
		var intera := COSTOLE.has(k)
		var alta := 11.0 if intera else rng.randf_range(2.5, 7.5)
		var g := _gruppo(s, _q(t, lx, lz), a)
		intere.append(intera)
		basi.append(g.position)
		if intera:
			# le due dell'ingresso hanno il drago che sale: una è lo specchio dell'altra
			if k in [n / 2 - 1, n / 2]:
				_pezzo("colonna_drago", "sasso", g, Vector3.ZERO, 0.0, Vector3(1.0 if k == n / 2 else -1.0, 1, 1))
			else:
				_pezzo("colonna", "sasso", g, Vector3.ZERO, PI * 0.5 * (k % 4))
			var costola: String = {"l": "costola_lunga", "m": "costola_media", "c": "costola_corta"}[COSTOLE[k]]
			_pezzo(costola, "sasso", g)
			posatoi.append(g.position + g.transform.basis * (Vector3(0, 20.4, 1.12) if COSTOLE[k] == "c" else Vector3(0, 24.2, -2.6)))
		else:
			_salta(rng, 1)
			_pezzo("colonna_tronca" if alta > 5.0 else "colonna_mozza", "sasso", g, Vector3.ZERO, PI * 0.5 * (k % 4))
			# i rocchi caduti verso l'esterno
			for j in range(2):
				var lungo := rng.randf_range(1.6, 2.8)
				var r := _pezzo("rocchio", "sasso", s, _q(t, lx + sin(a) * (3.0 + j * 2.6) + rng.randf_range(-1, 1), lz + cos(a) * (3.0 + j * 2.6), -0.12), rng.randf() * TAU, Vector3(lungo / 2.6, 1, 1), 190.0)
				r.rotation.z = rng.randf_range(-0.1, 0.1)
			if k % 2 == 0:
				_pezzo("macerie_a", "sasso", g, Vector3(1.6, -0.1, 1.9), k * 1.1, Vector3.ONE, 170.0)
	for k in range(n):
		var k2 := (k + 1) % n
		if k == n / 2 - 1 or not (intere[k] or intere[k2]):          # il varco a sud resta aperto in alto
			continue
		var a: Vector3 = basi[k] if intere[k] else basi[k2]
		var b: Vector3 = basi[k2] if intere[k] else basi[k]
		var sana: bool = intere[k] and intere[k2]
		if not sana and k % 3 == 1:
			continue
		_pezzo("architrave" if sana else "architrave_rotta", "sasso", s, Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5 + 13.03 if sana else a.y + 13.03, (a.z + b.z) * 0.5),
				atan2(-(b.z - a.z), b.x - a.x), Vector3(a.distance_to(b) / 12.1, 1, 1))
	# il cerchio di lastre incise al centro della terrazza
	var centro := _q(t, tx, tz, 0.02)
	_pezzo("rosone", "sasso", s, centro, 0.0, Vector3.ONE, 180.0)
	# --- il trono: un fascio di lame di pietra, il segno del regno traforato da cui passa la luna. Sul seggio il mantello e la corona: di chi c'era resta quello
	var tr := _gruppo(s, _q(t, float(C.trono.x), float(C.trono.z)), PI)       # guarda verso sud, verso chi sale
	_pezzo("trono", "trono", tr)
	var mantello := _pezzo("mantello", "mantello", tr)
	var corona := _pezzo("corona", "corona", tr, Vector3(-0.42, 3.62, -0.35))
	corona.rotation = Vector3(0.16, 0.4, -0.12)
	# finché il re è in piedi se li è ripresi lui (Capi.Alzato): tornano sul seggio quando ricade
	for q: Statue in [mantello, corona]:
		q.add_to_group("seggio_del_re")
		q.visible = Capi.Alzato.in_piedi == 0
	# ceri consumati sui gradini
	for sx in [-1.0, 1.0]:
		_candele(tr, Vector3(sx * 3.2, 1.5, 0.9), 9, M, rng, 0.6)
		_candele(tr, Vector3(sx * 4.6, 0.5, 2.4), 6, M, rng, 0.6)
		_salta(rng, 5)
	posatoi.append(tr.position + Vector3(0, 19.4, 2.4))
	# gli stendardi del regno, dietro l'anello: pendono dall'architrave rimasta fra le due colonne a nord
	var nord := (basi[0] as Vector3 + basi[n - 1] as Vector3) * 0.5
	for k in range(3):
		_drappo(s, nord + Vector3((k - 1) * 3.6, 13.0, -0.95), 2.3, 7.4 - 1.1 * absf(k - 1.0), PI)
	# --- l'anello spezzato dietro il trono: tre quarti in piedi, il resto a terra
	_pezzo("anello_spezzato", "rune", s, tr.position + Vector3(0, 0, 4.6))
	for k in range(4):
		var p := _q(t, float(C.trono.x) - 8.0 - k * 2.7, float(C.trono.z) + 7.0 + rng.randf_range(-1.5, 1.5), 0.42)
		var storto := Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
		if k % 2 == 0:
			_pezzo("anello_pezzo", "rune", s, p).rotation = storto * Vector3(0.6, 1.0, 0.5)
		else:
			_pezzo("macerie_c", "sasso", s, p - Vector3(0, 0.45, 0), storto.y)
	# --- vivo: i due bracieri dalla fiamma fredda, il fascio di luce sul seggio vuoto, la nebbia sulla terrazza
	for br in C.bracieri:
		var p := _q(t, float(br[0]), float(br[1]))
		_pezzo("braciere", "braciere", s, p)
		var f := Fuoco.crea(1.1, "spettro", false, 24.0, 3.2)
		f.position = p + Vector3(0, 1.45, 0)
		v.add_child(f)
	# la lama di luna che scende sul seggio: due quadrati polverosi girati verso chi guarda, e un faro vero che schiarisce schienale, mantello e gradini
	var quadro := QuadMesh.new()
	quadro.size = Vector2.ONE
	var polvere := ShaderMaterial.new()
	polvere.shader = preload("res://shader/prova_luce.gdshader")
	polvere.set_shader_parameter("tipo", 2)
	polvere.set_shader_parameter("forza", 1.0)
	polvere.set_shader_parameter("di_giorno", 0.30)
	var lame := MultiMesh.new()
	lame.transform_format = MultiMesh.TRANSFORM_3D
	lame.use_colors = true
	lame.mesh = quadro
	lame.instance_count = 2
	var piega := Basis.from_euler(Vector3(0.05, 0, 0.07))
	# (sfuma sopra il seggio: più in basso il quadrato tagliava il mantello con una riga)
	lame.set_instance_transform(0, Transform3D(piega * Basis.from_scale(Vector3(7.5, 32.0, 7.5)), Vector3(0.3, 18.8, -0.5)))
	lame.set_instance_color(0, Color(0.90, 0.82, 0.66, 0.055))          # (bianco viola e pieno, anche di giorno, era un neon)
	lame.set_instance_transform(1, Transform3D(piega * Basis.from_scale(Vector3(3.0, 30.0, 3.0)), Vector3(0.3, 18.0, -0.5)))
	lame.set_instance_color(1, Color(0.90, 0.82, 0.66, 0.080))
	var fascio := MultiMeshInstance3D.new()
	fascio.multimesh = lame
	fascio.material_override = polvere
	fascio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fascio.position = tr.position
	v.add_child(fascio)
	var faro := SpotLight3D.new()
	faro.light_color = PALLIDO
	faro.light_energy = 1.5
	faro.spot_range = 40.0
	faro.spot_attenuation = 0.0          # la luna è lontana: in fondo vale come in cima
	faro.spot_angle = 13.0
	faro.spot_angle_attenuation = 0.8
	faro.position = tr.position + Vector3(2.4, 30.0, -7.0)
	faro.basis = Basis.looking_at(tr.position + Vector3(0, 4.0, -0.8) - faro.position)
	v.add_child(faro)
	Luoghi._pulviscolo(v, tr.position + Vector3(0, 5.0, -0.5), Vector3(2.2, 3.5, 2.2), 36, PALLIDO)
	var seggio := OmniLight3D.new()
	seggio.light_color = PALLIDO
	seggio.light_energy = 2.6
	seggio.omni_range = 14.0
	seggio.position = tr.position + Vector3(0, 5.2, -1.6)
	v.add_child(seggio)
	Luoghi._nebbia(v, centro + Vector3(0, 1.6, 0), Vector3(R * 2.0, 6.0, R * 2.0), 0.035, Color(0.56, 0.50, 0.49))


# ------------------------------------------------------------------ le case sventrate
## Tre case scolpite, stirate sulle misure della mappa: [forma, pietra, dove sta la mensola coi ceri, dove pende lo straccio (x, y, larghezza, lunghezza), dove
## arde il lume di chi ci abita ancora, da dove guarda il corvo]. Per la casa numero k vale la k % 3 (la torretta è un ostacolo anche in shared/mappe.js).
const CASE := [
	["casa_luna", "muro", -3.35, Vector4(0.1, 4.45, 2.5, 2.9), Vector3(0.1, 1.05, 0.0), Vector3(-3.9, 7.6, 3.5)],
	["casa_alta", "muro", -2.95, Vector4(1.25, 6.9, 1.0, 2.3), Vector3(1.3, 0.05, -0.62), Vector3(1.8, 9.2, 3.5)],
	["casa_torretta", "torretta", -1.65, Vector4(1.4, 3.05, 1.3, 2.0), Vector3(1.4, 1.15, 0.0), Vector3(-4.5, 9.4, 3.5)],
]


static func _case(t: TerraLontana, s: Node3D, v: Node3D, C: Dictionary, M: Dictionary, rng: RandomNumberGenerator, posatoi: Array, cupi: Array) -> void:
	var k := 0
	for cs in C["case"]:
		var w := float(cs[3])
		var d := float(cs[4])
		var g := _gruppo(s, _q(t, float(cs[0]), float(cs[1]), -0.15), float(cs[2]))
		var che: Array = CASE[k % 3]
		var stira := Vector3(w / 9.0, 1.0, d / 7.0)
		_salta(rng, 1 + 11 * 8)
		_pezzo(che[0], che[1], g, Vector3.ZERO, 0.0, stira)
		posatoi.append(g.position + g.transform.basis * ((che[5] as Vector3) * stira))
		var mensola := Vector3(float(che[2]) * stira.x, 1.2, d * 0.5 - 0.82)
		var tenda: Vector4 = che[3]
		match k % 4:
			0:
				# qualcuno accende ancora i ceri: una mensola nel muro con le candele e una ciotola
				Edifici.scatola(Vector3(1.6, 0.12, 0.5), mensola, M.scura, g)
				_candele(g, mensola + Vector3(0, 0.06, 0), 6, M, rng, 0.55)
				Luoghi._luce_notte(v, g.position + g.transform.basis * (mensola + Vector3(0, 0.6, -0.45)), Color(1.0, 0.75, 0.45), 2.4, 11.0)
			1:
				# uno straccio alla finestra e un albero morto cresciuto dentro
				_salta(rng, 5)
				_drappo(g, Vector3(tenda.x * stira.x, tenda.y, d * 0.5 - 0.66), tenda.z * stira.x, tenda.w)
				var al := Scenografia._albero_morto(rng)
				al.position = Vector3(w * 0.12, 0, -d * 0.05)
				al.scale = Vector3.ONE * 1.25
				g.add_child(al)
				cupi.append(t.origine + g.position)
			2:
				# le gabbie di ferro appese al muro
				for j in range(2):
					var gb := Scenografia._gabbia(rng)
					gb.position = Vector3(-w * 0.2 + j * 2.6, 0, -d * 0.2 - j * 1.2)
					gb.rotation.y = rng.randf() * TAU
					g.add_child(gb)
			3:
				# il lume viola dietro l'apertura: qualcosa abita ancora qui
				var lume := (che[4] as Vector3) * Vector3(stira.x, 1, 1) + Vector3(0, 0, d * 0.5)
				Statue.fiammella(VIOLA, g, lume, 0.85, 150.0)
				Luoghi._luce_notte(v, g.position + g.transform.basis * (lume + Vector3(0, 0.6, -0.9)), VIOLA, 2.6, 12.0)
		k += 1


# ------------------------------------------------------------------ la torre mozza
static func _torre(t: TerraLontana, s: Node3D, v: Node3D, C: Dictionary, posatoi: Array) -> void:
	var g := _gruppo(s, _q(t, float(C.torre.x), float(C.torre.z), -0.3))
	_pezzo("torre_mozza", "torre", g)          # la breccia, con la scala, verso la città (+x); due finestre fanno luce
	Luoghi._luce_notte(v, g.position + Vector3(0.1, 5.2, -6.2), VIOLA, 1.8, 12.0)
	Luoghi._luce_notte(v, g.position + Vector3(2.3, 5.0, 0.3), VIOLA, 4.2, 11.0)          # e due dentro, sulla scala
	Luoghi._luce_notte(v, g.position + Vector3(1.6, 12.5, -0.4), VIOLA, 3.4, 11.0)
	_pezzo("torre_cima", "sasso", g, Vector3(10.6, 0.0, -4.2), 0.7)
	_pezzo("macerie_b", "sasso", g, Vector3(7.4, 0.1, 3.4), 2.0)
	posatoi.append(g.position + Vector3(-2.2, 21.5, 3.0))
	posatoi.append(g.position + Vector3(10.6, 5.6, -4.2))


# ------------------------------------------------------------------ oggetti sparsi fra le rovine
static func _libero(C: Dictionary, lx: float, lz: float, R: float, t: TerraLontana) -> bool:
	var l := Vector2(lx, lz)
	if l.length() > R - 12.0 or l.distance_to(Vector2(float(t.def.arrivo.x), float(t.def.arrivo.z))) < 24.0:
		return false
	if l.distance_to(Vector2(float(C.tempio.x), float(C.tempio.z))) < float(C.tempio.r) + 22.0:
		return false
	if lz > float(C.via.z0) - 16.0 and lz < float(C.via.z1) + 8.0 and absf(lx) < float(C.via.larga) + 5.0:
		return false
	if l.distance_to(Vector2(float(C.torre.x), float(C.torre.z))) < 16.0:
		return false
	for cs in C["case"]:
		if l.distance_to(Vector2(float(cs[0]), float(cs[1]))) < float(cs[3]) + 3.0:
			return false
	for o in t.def.get("obelischi", []):
		if l.distance_to(Vector2(float(o[1]), float(o[2]))) < 13.0:
			return false
	return true


static func _sparsi(t: TerraLontana, s: Node3D, C: Dictionary, rng: RandomNumberGenerator, posatoi: Array, cupi: Array) -> void:
	var R := float(t.def.raggio)
	var tipi := ["tombe", "tombe", "ossa", "ossa", "colonne", "colonne", "arco", "lance", "lance", "stendardo", "gabbia", "albero_morto", "albero_morto", "carro", "statua"]
	var fatti := 0
	var prove := 0
	while fatti < 64 and prove < 900:
		prove += 1
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (R - 14.0)
		var lx := sin(a) * d
		var lz := cos(a) * d
		if not _libero(C, lx, lz, R, t):
			continue
		var tipo: String = tipi[rng.randi() % tipi.size()]
		var n := Scenografia._fai(tipo, rng)
		if n == null:
			continue
		n.position = _q(t, lx, lz, -0.08)
		n.rotation.y = rng.randf() * TAU
		n.scale = Vector3.ONE * (1.25 if tipo in ["colonne", "arco", "statua"] else 1.0)
		s.add_child(n)
		Scenografia.posa(n, func(x: float, z: float) -> float: return _q(t, x, z).y)
		for p in n.get_meta("posatoi", []):
			posatoi.append(n.transform * (p as Vector3))
		if n.get_meta("cupo", false) and fatti % 3 == 0:
			cupi.append(t.origine + n.position)
		# le luci vere che questi oggetti portano (lanterne) non servono qui: restano i materiali accesi
		for luce in n.find_children("*", "Light3D", true, false):
			luce.free()
		for part in n.find_children("*", "GPUParticles3D", true, false):
			part.free()
		fatti += 1


# ------------------------------------------------------------------ l'acquedotto
## Appena oltre il confine, davanti ai monti (`citta.acquedotto` in shared/mappe.js): il varco crollato sta proprio alle spalle del trono.
static func _acquedotto(t: TerraLontana, s: Node3D) -> void:
	var A: Dictionary = t.def.citta.acquedotto
	var d := float(t.def.raggio) + float(A.oltre)
	var cime: Array = []
	var rotti: Array = (A.rotti as Array).map(func(x: float) -> int: return int(x))
	for k in range(int(A.quante)):
		var a := float(A.da) + k * float(A.passo)
		var p := Vector3(sin(a) * d, float(A.quota), cos(a) * d)          # il filo dell'acqua, dritto da un capo all'altro
		cime.append(p)
		_pezzo("pila" if not k in rotti else "pila_rotta", "ponte", s, p, a + (PI if k % 2 == 1 else 0.0))
	for k in range(cime.size() - 1):
		var a: Vector3 = cime[k]
		var b: Vector3 = cime[k + 1]
		if k in rotti and k + 1 in rotti:
			continue
		var sano := not (k in rotti or k + 1 in rotti)
		if k in rotti:                      # il moncone parte dal pilone rimasto in piedi
			var c := a
			a = b
			b = c
		_pezzo("campata" if sano else "campata_rotta", "ponte", s, a, atan2(-(b.z - a.z), b.x - a.x), Vector3(a.distance_to(b) / CAMPATA, 1, 1))
