class_name Vestigia
extends RefCounted
## La città in rovina delle Vestigia del Trono Vuoto (shared/mappe.js, voce `citta`): la Porta dei Giuramenti, la Via
## Regia fra i re di pietra, la terrazza del tempio con l'anello di colonne e il trono vuoto sotto l'anello spezzato,
## le case sventrate, la torre mozza, l'acquedotto all'orizzonte. Tutto da codice con gli attrezzi di Edifici; quello
## che non si muove finisce nel nodo «Citta» (fuso per materiale da TerraLontana), fuochi, luci, nebbia e corvi in
## «CittaViva». Gli ostacoli li dà shared/mappe.js (urtiMappe) dalle stesse misure: qui si disegna dove lì si urta.

const VIOLA := Color(0.72, 0.52, 1.0)
const PALLIDO := Color(0.86, 0.8, 1.0)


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
		"pietra": Edifici.pietra(Color(0.34, 0.33, 0.37)),
		"scura": Edifici.pietra(Color(0.2, 0.2, 0.24)),
		"chiara": Edifici.pietra(Color(0.47, 0.45, 0.48)),
		"nera": Edifici.mat(Color(0.07, 0.07, 0.09), 0.7, 0.2),
		"ferro": Edifici.mat(Color(0.16, 0.15, 0.17), 0.6, 0.4),
		"oro": Edifici.mat(Color(0.5, 0.42, 0.24), 0.45, 0.6),
		"legno": Edifici.legno(Color(0.15, 0.12, 0.11)),
		"straccio": Edifici.mat(Color(0.4, 0.09, 0.1), 0.95),
		"lume": Edifici.lume(VIOLA, 3.2, 0.3),
		"candela": Edifici.lume(Color(1.0, 0.8, 0.5), 3.0, 0.2),
		"cera": Edifici.mat(Color(0.62, 0.58, 0.5), 0.8),
	}
	var cupi: Array = []
	var posatoi: Array = []
	_porta(t, s, C, M, posatoi)
	_via(t, s, v, C, M, rng, posatoi)
	_tempio(t, s, v, C, M, rng, posatoi)
	_case(t, s, v, C, M, rng, posatoi, cupi)
	_torre(t, s, v, C, M, posatoi)
	_sparsi(t, s, C, rng, posatoi, cupi)
	_acquedotto(t, s, M, rng)
	_gigli(t, C)
	cupi.append(t._suolo(float(C.tempio.x), float(C.tempio.z) + 14.0))
	cupi.append(t._suolo(float(C.porta.x), float(C.porta.z)))
	cupi.append(t._suolo(float(C.torre.x), float(C.torre.z)))
	var mondo_posatoi: Array = []
	for p in posatoi:
		mondo_posatoi.append(t.origine + (p as Vector3))
	Corvi.crea_in(t, cupi, mondo_posatoi)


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


## Pezzi di muro o di colonna caduti: blocchi storti a terra.
static func _macerie(g: Node3D, pos: Vector3, quante: int, raggio: float, m: Material, rng: RandomNumberGenerator, grossi := 1.0) -> void:
	for k in range(quante):
		var d := Vector3(rng.randf_range(0.4, 1.1), rng.randf_range(0.25, 0.6), rng.randf_range(0.35, 0.9)) * grossi
		var b := Edifici.scatola(d, pos + Vector3(rng.randf_range(-raggio, raggio), d.y * 0.3, rng.randf_range(-raggio, raggio)), m, g)
		b.rotation = Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))


## Uno stendardo lacero appeso a un'asta orizzontale, col segno dell'anello spezzato.
static func _drappo(g: Node3D, pos: Vector3, largo: float, lungo: float, _M: Dictionary, rng: RandomNumberGenerator, lungo_x := true) -> void:
	for k in range(5):
		rng.randf()          # (le cinque strisce di prima: quello che viene dopo resta dov'era)
	Drappo.crea(g, pos, largo, lungo, Color(0.52, 0.09, 0.11), 0.6, 2.0, 0.0 if lungo_x else PI / 2.0, 200.0)


# ------------------------------------------------------------------ la Porta dei Giuramenti
static func _porta(t: TerraLontana, s: Node3D, C: Dictionary, M: Dictionary, posatoi: Array) -> void:
	var px := float(C.porta.x)
	var pz := float(C.porta.z)
	var g := _gruppo(s, _q(t, px, pz))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for sx in [-1.0, 1.0]:
		var alto := 12.5 if sx < 0.0 else 7.0
		var c := Vector3(sx * 7.5, 0, 0)
		Edifici.scatola(Vector3(5.6, 0.9, 5.6), c + Vector3(0, 0.3, 0), M.scura, g)
		Edifici.scatola(Vector3(5.0, 0.6, 5.0), c + Vector3(0, 1.0, 0), M.chiara, g)
		Edifici.scatola(Vector3(4.4, alto, 4.4), c + Vector3(0, 1.3 + alto * 0.5, 0), M.pietra, g)
		# fasce e lesene
		for k in range(int(alto / 3.0)):
			Edifici.scatola(Vector3(4.7, 0.28, 4.7), c + Vector3(0, 3.2 + k * 3.0, 0), M.scura, g)
		for ax in [-1.0, 1.0]:
			Edifici.scatola(Vector3(0.5, alto, 0.3), c + Vector3(ax * 1.5, 1.3 + alto * 0.5, -2.3), M.chiara, g)
		# la nicchia col lume, verso chi arriva
		Edifici.scatola(Vector3(1.3, 2.2, 0.25), c + Vector3(0, 3.6, -2.22), M.nera, g)
		Edifici.cilindro(0.34, 0.14, 0.26, c + Vector3(0, 2.83, -2.46), M.ferro, g, 12)
		Statue.fiammella(VIOLA, g, c + Vector3(0, 2.95, -2.46), 1.35, 170.0)
		if sx < 0.0:
			# il pilone intero: cornice, merli rotti e il moncone dell'architrave che sporge sul vuoto
			Edifici.scatola(Vector3(5.2, 0.5, 5.2), c + Vector3(0, 1.3 + alto + 0.25, 0), M.chiara, g)
			for k in range(3):
				Edifici.scatola(Vector3(1.0, 0.9 + 0.3 * (k % 2), 1.0), c + Vector3(-1.8 + k * 1.8, 1.3 + alto + 0.95, -1.8), M.pietra, g)
			var arch := Edifici.scatola(Vector3(7.0, 1.5, 3.4), c + Vector3(5.0, 1.3 + alto - 1.6, 0), M.pietra, g)
			arch.rotation.z = -0.05
			Edifici.scatola(Vector3(1.4, 1.1, 3.0), c + Vector3(8.6, 1.3 + alto - 1.9, 0.1), M.scura, g).rotation = Vector3(0.1, 0.2, -0.3)
			_drappo(g, c + Vector3(5.0, 1.3 + alto - 2.4, -1.75), 4.6, 6.0, M, rng)
			posatoi.append(g.position + c + Vector3(-1.8, 1.3 + alto + 1.6, -1.8))
			posatoi.append(g.position + c + Vector3(7.5, 1.3 + alto - 0.75, 0))
		else:
			# il pilone mozzo: la cima a scaglioni
			Edifici.scatola(Vector3(3.2, 1.2, 4.2), c + Vector3(-0.5, 1.3 + alto + 0.6, 0), M.pietra, g).rotation.z = 0.06
			Edifici.scatola(Vector3(1.6, 1.0, 2.6), c + Vector3(-1.2, 1.3 + alto + 1.6, 0.5), M.scura, g).rotation = Vector3(0.05, 0.3, 0.1)
			posatoi.append(g.position + c + Vector3(-1.2, 1.3 + alto + 2.2, 0.5))
	# l'architrave caduto: due tronconi ai lati della via e macerie
	Edifici.scatola(Vector3(5.5, 1.5, 3.2), Vector3(4.3, 0.55, 4.4), M.pietra, g).rotation = Vector3(0.08, 0.5, -0.16)
	Edifici.scatola(Vector3(3.0, 1.4, 3.0), Vector3(4.6, 0.5, -4.2), M.scura, g).rotation = Vector3(-0.1, 1.1, 0.2)
	_macerie(g, Vector3(4.6, 0, 1.0), 6, 1.6, M.scura, rng, 1.2)
	_macerie(g, Vector3(-4.6, 0, 3.4), 4, 1.2, M.pietra, rng)


# ------------------------------------------------------------------ la Via Regia
## Un re di pietra (scolpito: statue.glb) sul suo plinto, le mani sulla spada piantata. `stato`: 0 intero, 1 senza testa,
## 2 spezzato alla vita (il busto giace accanto), 3 intero col volto spaccato e i ceri ai piedi.
static func _re(g: Node3D, stato: int, M: Dictionary, rng: RandomNumberGenerator, posatoi: Array) -> void:
	Edifici.scatola(Vector3(3.3, 0.7, 3.3), Vector3(0, 0.25, 0), M.scura, g)
	Edifici.scatola(Vector3(2.8, 1.0, 2.8), Vector3(0, 1.0, 0), M.chiara, g)
	Edifici.scatola(Vector3(3.0, 0.22, 3.0), Vector3(0, 1.6, 0), M.scura, g)
	var y0 := 1.7
	var pietra := {"colore": Color(0.34, 0.33, 0.37), "muschio": 0.45, "colature": 0.75, "crepe": 0.7}
	var ferro := {"colore": Color(0.20, 0.20, 0.23), "metallo": 0.55, "muschio": 0.2, "altro": Color(0.62, 0.46, 0.20)}
	# la spada piantata davanti ai piedi resta anche quando il re è spezzato
	Statue.crea("re_spada", ferro, g, Vector3(0, y0, 1.22))
	if stato == 2:
		# spezzato alla vita: il moncone, e il busto riverso accanto al plinto
		Statue.crea("re_moncone", pietra, g, Vector3(0, y0, 0))
		var b := Statue.crea("re_busto", pietra, g, Vector3(2.9, 0.75, 1.0))
		b.rotation = Vector3(1.35, 0.7, 0.2)
		var rm := RandomNumberGenerator.new()          # uno suo: quello di tutti mette in fila anche i cordoli e i lampioni
		rm.seed = 31 + int(absf(g.position.z))
		_macerie(g, Vector3(2.0, 0, -0.8), 5, 0.9, M.pietra, rm, 0.8)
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
	while z < float(via.z1):
		for sx in [-1.0, 1.0]:
			if rng.randf() < 0.75:
				var c := Edifici.scatola(Vector3(0.5, 0.35, rng.randf_range(1.6, 3.0)), _q(t, sx * (float(via.larga) * 0.5 + 0.6), z, 0.1), M.scura, s)
				c.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.08, 0.08), rng.randf_range(-0.1, 0.1))
		if i % 6 == 3:
			var sx := -1.0 if (i / 6) % 2 == 0 else 1.0
			var acceso := (i / 6) % 3 != 2
			var g := _gruppo(s, _q(t, sx * (float(via.larga) * 0.5 + 1.1), z + 2.0), 0.0)
			g.rotation.z = 0.0 if acceso else sx * 0.16
			Edifici.cilindro(0.09, 0.13, 4.6, Vector3(0, 2.3, 0), M.ferro, g, 6)
			Edifici.scatola(Vector3(1.3, 0.09, 0.09), Vector3(-sx * 0.6, 4.5, 0), M.ferro, g)
			Edifici.scatola(Vector3(0.05, 0.5, 0.05), Vector3(-sx * 1.15, 4.2, 0), M.ferro, g)
			# la gabbia del lume
			for a in range(4):
				Edifici.scatola(Vector3(0.03, 0.55, 0.03), Vector3(-sx * 1.15 + (0.17 if a < 2 else -0.17), 3.7, 0.17 if a % 2 == 0 else -0.17), M.ferro, g)
			Edifici.scatola(Vector3(0.44, 0.05, 0.44), Vector3(-sx * 1.15, 3.98, 0), M.ferro, g)
			Edifici.scatola(Vector3(0.44, 0.05, 0.44), Vector3(-sx * 1.15, 3.42, 0), M.ferro, g)
			if acceso:
				Statue.fiammella(VIOLA, g, Vector3(-sx * 1.15, 3.47, 0), 0.52, 130.0)
				Luoghi._luce_notte(v, g.position + Vector3(-sx * 1.15, 3.4, 0), VIOLA, 3.6, 17.0)
		z += 3.6
		i += 1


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
static func _colonna(g: Node3D, alta: float, intera: bool, M: Dictionary, rng: RandomNumberGenerator) -> void:
	Edifici.scatola(Vector3(2.9, 0.6, 2.9), Vector3(0, 0.2, 0), M.scura, g)
	Edifici.cilindro(1.15, 1.25, 0.45, Vector3(0, 0.72, 0), M.chiara, g, 12)
	Edifici.cilindro(0.86, 0.98, alta, Vector3(0, 0.95 + alta * 0.5, 0), M.pietra, g, 12)
	var y := 3.2
	while y < alta:
		Edifici.cilindro(1.0, 1.0, 0.2, Vector3(0, 0.95 + y, 0), M.scura, g, 12)
		y += 3.4
	if intera:
		Edifici.cilindro(1.3, 0.9, 0.6, Vector3(0, 0.95 + alta + 0.3, 0), M.chiara, g, 12)
		Edifici.scatola(Vector3(2.9, 0.5, 2.9), Vector3(0, 0.95 + alta + 0.85, 0), M.scura, g)
	else:
		Edifici.cilindro(0.5, 0.86, 0.8, Vector3(0.15, 0.95 + alta + 0.3, -0.1), M.scura, g, 7).rotation = Vector3(0.25, rng.randf() * TAU, 0.3)


static func _tempio(t: TerraLontana, s: Node3D, v: Node3D, C: Dictionary, M: Dictionary, rng: RandomNumberGenerator, posatoi: Array) -> void:
	var T: Dictionary = C.tempio
	var tx := float(T.x)
	var tz := float(T.z)
	var R := float(T.r)
	var n := int(T.colonne)
	var ra := float(T.anello)
	# la gradinata a sud: larghi gradoni che affiorano dal pendio
	for k in range(9):
		var z := tz - R - 1.0 - k * 2.0
		var larga := 17.0 + k * 0.6
		Edifici.scatola(Vector3(larga, 0.7, 2.1), _q(t, tx, z, -0.12), M.chiara if k % 2 == 0 else M.pietra, s)
		for sx in [-1.0, 1.0]:
			Edifici.scatola(Vector3(1.2, 1.5, 2.2), _q(t, tx + sx * (larga * 0.5 + 0.5), z, 0.3), M.scura, s)
	# l'anello di colonne: più di metà intere, e fra due intere vicine resta l'architrave
	var intere: Array = []
	var basi: Array = []
	for k in range(n):
		var a := TAU * (k + 0.5) / n
		var lx := tx + sin(a) * ra
		var lz := tz + cos(a) * ra
		var intera := not (k in [1, 4, 5, 9, 12, 14])
		var alta := 11.0 if intera else rng.randf_range(2.5, 7.5)
		var g := _gruppo(s, _q(t, lx, lz), a)
		_colonna(g, alta, intera, M, rng)
		intere.append(intera)
		basi.append(g.position)
		if intera:
			posatoi.append(g.position + Vector3(0, 13.1, 0))
		else:
			# i rocchi caduti verso l'esterno
			for j in range(2):
				var r := Edifici.cilindro(0.9, 0.9, rng.randf_range(1.6, 2.8), _q(t, lx + sin(a) * (3.0 + j * 2.6) + rng.randf_range(-1, 1), lz + cos(a) * (3.0 + j * 2.6), 0.75), M.pietra, s, 10)
				r.rotation = Vector3(PI * 0.5, rng.randf() * TAU, rng.randf_range(-0.1, 0.1))
	for k in range(n):
		var k2 := (k + 1) % n
		if intere[k] and intere[k2] and not (k == n / 2 - 1):          # il varco a sud resta aperto in alto
			var a: Vector3 = basi[k]
			var b: Vector3 = basi[k2]
			var arch := Edifici.scatola(Vector3(a.distance_to(b) + 1.4, 1.1, 1.9), (a + b) * 0.5 + Vector3(0, 12.85, 0), M.pietra, s)
			arch.rotation.y = atan2(-(b.z - a.z), b.x - a.x)
			var fregio := Edifici.scatola(Vector3(a.distance_to(b) + 1.6, 0.3, 2.1), (a + b) * 0.5 + Vector3(0, 13.55, 0), M.scura, s)
			fregio.rotation.y = arch.rotation.y
	# il cerchio intarsiato al centro della terrazza
	var centro := _q(t, tx, tz, 0.02)
	for k in range(28):
		var a := TAU * k / 28.0
		var b := Edifici.scatola(Vector3(2.5, 0.08, 0.5), centro + Vector3(sin(a) * 11.0, 0, cos(a) * 11.0), M.nera, s)
		b.rotation.y = a
	# --- il trono: pedana a tre gradini, seggio, schienale alto come una torre, e nessuno seduto
	var tr := _gruppo(s, _q(t, float(C.trono.x), float(C.trono.z)), PI)       # guarda verso sud, verso chi sale
	Edifici.scatola(Vector3(11.0, 0.5, 6.4), Vector3(0, 0.25, 0), M.scura, tr)
	Edifici.scatola(Vector3(9.4, 0.5, 5.2), Vector3(0, 0.75, -0.3), M.chiara, tr)
	Edifici.scatola(Vector3(7.8, 0.5, 4.0), Vector3(0, 1.25, -0.6), M.scura, tr)
	Edifici.scatola(Vector3(3.6, 1.5, 2.8), Vector3(0, 2.25, -0.8), M.pietra, tr)              # il seggio
	Edifici.scatola(Vector3(3.9, 0.25, 3.0), Vector3(0, 3.1, -0.8), M.nera, tr)
	for sx in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.8, 1.5, 2.9), Vector3(sx * 2.1, 3.6, -0.8), M.pietra, tr)       # i braccioli
		Scenografia._sfera(0.5, Vector3(sx * 2.1, 4.5, 0.55), M.scura, tr)
		Edifici.scatola(Vector3(1.2, 9.5, 1.0), Vector3(sx * 2.6, 6.2, -2.4), M.scura, tr)        # le due guglie ai lati dello schienale
		Edifici.cilindro(0.0, 0.7, 2.6, Vector3(sx * 2.6, 12.2, -2.4), M.scura, tr, 4)
	Edifici.scatola(Vector3(4.2, 11.5, 0.9), Vector3(0, 8.0, -2.4), M.pietra, tr)               # lo schienale
	Edifici.cilindro(0.0, 2.4, 3.6, Vector3(0, 15.5, -2.4), M.pietra, tr, 4).rotation.y = PI * 0.25
	Edifici.scatola(Vector3(1.0, 9.0, 0.2), Vector3(0, 8.0, -1.9), M.nera, tr)                  # la fascia nera al centro
	Scenografia._senza_ombra(Edifici.scatola(Vector3(0.5, 0.5, 0.1), Vector3(0, 12.2, -1.88), M.lume, tr)).rotation.z = PI * 0.25
	# sul seggio: la corona, posata dove nessuno l'ha più raccolta
	Edifici.cilindro(0.42, 0.42, 0.22, Vector3(0, 3.35, -0.5), M.oro, tr, 10)
	for k in range(6):
		var a := TAU * k / 6.0
		Edifici.cilindro(0.0, 0.07, 0.34, Vector3(sin(a) * 0.38, 3.6, -0.5 + cos(a) * 0.38), M.oro, tr, 4)
	# ceri consumati sui gradini e stendardi laceri dalle guglie
	for sx in [-1.0, 1.0]:
		_candele(tr, Vector3(sx * 3.4, 1.5, 0.9), 9, M, rng, 0.8)
		_candele(tr, Vector3(sx * 4.6, 0.5, 2.4), 6, M, rng, 0.6)
		Edifici.scatola(Vector3(0.08, 0.08, 2.2), Vector3(sx * 2.6, 10.6, -1.2), M.ferro, tr)
		_drappo(tr, Vector3(sx * 2.6, 10.55, -0.9), 1.6, 5.5, M, rng, false)
	posatoi.append(tr.position + Vector3(0, 17.4, 2.4))
	# --- l'anello spezzato dietro il trono: tre quarti in piedi, il resto a terra
	var an := _gruppo(s, tr.position + Vector3(0, 12.5, 4.6))
	for k in range(40):
		var a := TAU * k / 40.0
		if a > 0.55 and a < 1.75:
			continue          # il tratto mancante, in alto a destra
		var b := Edifici.scatola(Vector3(1.75, 1.3, 1.1), Vector3(sin(a) * 10.5, cos(a) * 10.5, 0), M.pietra if k % 2 == 0 else M.scura, an)
		b.rotation.z = -a
		if k % 4 == 0:
			Scenografia._senza_ombra(Edifici.scatola(Vector3(0.3, 0.3, 0.1), Vector3(sin(a) * 10.5, cos(a) * 10.5, -0.58), M.lume, an)).rotation.z = -a + PI * 0.25
	for k in range(4):
		var p := _q(t, float(C.trono.x) - 8.0 - k * 2.7, float(C.trono.z) + 7.0 + rng.randf_range(-1.5, 1.5), 0.5)
		Edifici.scatola(Vector3(1.75, 1.3, 1.1), p, M.scura if k % 2 == 0 else M.pietra, s).rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.5, 0.5))
	# due sostegni che reggono l'anello
	for sx in [-1.0, 1.0]:
		Edifici.scatola(Vector3(1.6, 6.0, 1.6), tr.position + Vector3(sx * 6.4, 3.0, 4.6), M.scura, s)
	# --- vivo: i due bracieri dalla fiamma fredda, il fascio di luce sul seggio vuoto, la nebbia sulla terrazza
	for br in C.bracieri:
		var p := _q(t, float(br[0]), float(br[1]))
		Edifici.cilindro(0.5, 0.7, 1.0, p + Vector3(0, 0.5, 0), M.scura, s, 8)
		Edifici.cilindro(0.95, 0.5, 0.45, p + Vector3(0, 1.2, 0), M.ferro, s, 10)
		var f := Fuoco.crea(1.1, "spettro", false, 24.0, 3.2)
		f.position = p + Vector3(0, 1.45, 0)
		v.add_child(f)
	var fascio := MeshInstance3D.new()
	var cono := CylinderMesh.new()
	cono.top_radius = 0.3
	cono.bottom_radius = 2.0
	cono.height = 26.0
	cono.radial_segments = 14
	cono.cap_top = false
	cono.cap_bottom = false
	fascio.mesh = cono
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mf.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mf.cull_mode = BaseMaterial3D.CULL_DISABLED
	mf.disable_fog = true
	mf.albedo_color = Color(PALLIDO.r, PALLIDO.g, PALLIDO.b, 0.02)
	fascio.material_override = mf
	fascio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fascio.position = tr.position + Vector3(0.6, 15.5, -0.7)
	fascio.rotation = Vector3(0.05, 0, 0.07)
	v.add_child(fascio)
	Luoghi._pulviscolo(v, tr.position + Vector3(0, 5.0, -0.5), Vector3(2.2, 3.5, 2.2), 36, PALLIDO)
	var seggio := OmniLight3D.new()
	seggio.light_color = PALLIDO
	seggio.light_energy = 2.6
	seggio.omni_range = 14.0
	seggio.position = tr.position + Vector3(0, 5.2, -1.6)
	v.add_child(seggio)
	Luoghi._nebbia(v, centro + Vector3(0, 1.6, 0), Vector3(R * 2.0, 6.0, R * 2.0), 0.035, Color(0.5, 0.45, 0.62))


# ------------------------------------------------------------------ le case sventrate
static func _case(t: TerraLontana, s: Node3D, v: Node3D, C: Dictionary, M: Dictionary, rng: RandomNumberGenerator, posatoi: Array, cupi: Array) -> void:
	var k := 0
	for cs in C["case"]:
		var w := float(cs[3])
		var d := float(cs[4])
		var g := _gruppo(s, _q(t, float(cs[0]), float(cs[1]), -0.15), float(cs[2]))
		var alto := rng.randf_range(4.2, 6.4)
		# il muro di fondo: due tratti con la finestra in mezzo, e la cima a scaglioni
		var lf := w * 0.36
		Edifici.scatola(Vector3(lf, alto, 1.1), Vector3(-w * 0.5 + lf * 0.5, alto * 0.5, d * 0.5), M.pietra, g)
		Edifici.scatola(Vector3(lf, alto * 0.72, 1.1), Vector3(w * 0.5 - lf * 0.5, alto * 0.36, d * 0.5), M.pietra, g)
		Edifici.scatola(Vector3(w - lf * 2.0, 1.3, 1.1), Vector3(0, 0.65, d * 0.5), M.pietra, g)
		Edifici.scatola(Vector3(w - lf * 2.0 + 0.6, 0.5, 1.2), Vector3(0, alto * 0.7, d * 0.5), M.scura, g)      # l'architrave della finestra
		Edifici.scatola(Vector3(lf * 0.6, 0.9, 1.1), Vector3(-w * 0.5 + lf * 0.3, alto + 0.45, d * 0.5), M.scura, g)
		Edifici.scatola(Vector3(w + 0.3, 0.3, 1.3), Vector3(0, 0.12, d * 0.5), M.scura, g)
		# il muro di lato, più basso verso il davanti
		for j in range(3):
			var hh := alto * (1.0 - j * 0.27)
			Edifici.scatola(Vector3(1.1, hh, d / 3.0), Vector3(-w * 0.5, hh * 0.5, d * 0.5 - d / 6.0 - j * d / 3.0), M.pietra if j != 1 else M.scura, g)
		# l'altro lato: solo un moncone e le macerie
		Edifici.scatola(Vector3(1.0, 1.4, d * 0.3), Vector3(w * 0.5, 0.7, d * 0.3), M.scura, g)
		_macerie(g, Vector3(w * 0.3, 0, -d * 0.1), 7, w * 0.3, M.pietra, rng, 1.1)
		_macerie(g, Vector3(-w * 0.1, 0, d * 0.15), 4, w * 0.2, M.scura, rng, 0.8)
		# una trave del tetto caduta di traverso
		var trave := Edifici.scatola(Vector3(0.3, 0.3, d * 1.05), Vector3(-w * 0.15, alto * 0.42, 0.1), M.legno, g)
		trave.rotation = Vector3(0.62, 0.25, 0.0)
		posatoi.append(g.position + g.transform.basis * Vector3(-w * 0.5 + lf * 0.3, alto + 1.1, d * 0.5))
		match k % 4:
			0:
				# qualcuno accende ancora i ceri: una mensola nel muro con le candele e una ciotola
				Edifici.scatola(Vector3(1.6, 0.12, 0.5), Vector3(-w * 0.5 + lf * 0.5, 1.2, d * 0.5 - 0.75), M.scura, g)
				_candele(g, Vector3(-w * 0.5 + lf * 0.5, 1.26, d * 0.5 - 0.75), 6, M, rng, 0.55)
				Luoghi._luce_notte(v, g.position + g.transform.basis * Vector3(-w * 0.5 + lf * 0.5, 1.8, d * 0.5 - 1.2), Color(1.0, 0.75, 0.45), 2.4, 11.0)
			1:
				# uno straccio alla finestra e un albero morto cresciuto dentro
				_drappo(g, Vector3(0, alto * 0.7 - 0.25, d * 0.5 - 0.6), w - lf * 2.0, 2.2, M, rng)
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
				# il lume viola nella finestra: qualcosa abita ancora qui
				Scenografia._senza_ombra(Edifici.scatola(Vector3(0.4, 0.6, 0.3), Vector3(0, 1.65, d * 0.5), M.lume, g))
				Luoghi._luce_notte(v, g.position + g.transform.basis * Vector3(0, 1.9, d * 0.5 - 1.0), VIOLA, 2.6, 12.0)
		k += 1


# ------------------------------------------------------------------ la torre mozza
static func _torre(t: TerraLontana, s: Node3D, v: Node3D, C: Dictionary, M: Dictionary, posatoi: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var r := float(C.torre.r) - 0.3
	var g := _gruppo(s, _q(t, float(C.torre.x), float(C.torre.z), -0.3))
	Edifici.cilindro(r + 0.5, r + 0.9, 1.6, Vector3(0, 0.8, 0), M.scura, g, 12)
	Edifici.cilindro(r * 0.86, r, 14.0, Vector3(0, 8.6, 0), M.pietra, g, 12)
	for k in range(3):
		Edifici.cilindro(r * (0.97 - k * 0.04), r * (0.97 - k * 0.04), 0.4, Vector3(0, 5.0 + k * 4.4, 0), M.scura, g, 12)
	# la cima spezzata di sbieco: mezzo giro di muro più alto
	for k in range(7):
		var a := 0.6 + k * 0.42
		var hh := 5.0 - absf(k - 3.0) * 1.3
		Edifici.scatola(Vector3(1.9, hh, 0.9), Vector3(sin(a) * r * 0.8, 15.6 + hh * 0.5, cos(a) * r * 0.8), M.pietra if k % 2 == 0 else M.scura, g).rotation.y = a
	# feritoie: due accese
	for k in range(5):
		var a := 0.4 + k * 1.3
		var y := 4.0 + k * 2.3
		var m: Material = M.lume if k in [1, 3] else M.nera
		Scenografia._senza_ombra(Edifici.scatola(Vector3(0.35, 1.3, 0.2), Vector3(sin(a) * r * 0.93, y, cos(a) * r * 0.93), m, g)).rotation.y = a
	Luoghi._luce_notte(v, g.position + Vector3(sin(1.7) * (r + 1.5), 6.5, cos(1.7) * (r + 1.5)), VIOLA, 1.8, 12.0)
	# la cima caduta: un troncone riverso e macerie
	var caduta := Edifici.cilindro(r * 0.8, r * 0.86, 6.0, Vector3(r + 5.5, 1.9, -2.0), M.pietra, g, 12)
	caduta.rotation = Vector3(PI * 0.5 - 0.12, 0.7, 0.0)
	_macerie(g, Vector3(r + 2.5, 0, 1.5), 9, 2.6, M.scura, rng, 1.5)
	posatoi.append(g.position + Vector3(sin(1.86) * r * 0.8, 20.8, cos(1.86) * r * 0.8))
	posatoi.append(g.position + Vector3(r + 5.5, 4.4, -2.0))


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


# ------------------------------------------------------------------ l'acquedotto oltre il confine: sagome nella foschia
static func _acquedotto(t: TerraLontana, s: Node3D, M: Dictionary, rng: RandomNumberGenerator) -> void:
	var R := float(t.def.raggio)
	var prima := Vector3.ZERO
	var prima_intero := false
	for k in range(19):
		var a := -0.55 + k * 0.118          # da nord-ovest a est, dietro il tempio
		var d := R + 34.0 + sin(k * 0.9) * 4.0
		var p := _q(t, sin(a) * d, cos(a) * d, -3.0)
		var alto := 30.0 - (p.y - 6.0)
		var rotto := k in [5, 6, 13]
		var hh := alto if not rotto else alto * rng.randf_range(0.35, 0.6)
		var pil := Edifici.scatola(Vector3(4.2, hh, 5.0), p + Vector3(0, hh * 0.5, 0), M.pietra, s)
		pil.rotation.y = a
		Edifici.scatola(Vector3(5.0, 0.8, 5.8), p + Vector3(0, hh * 0.62, 0), M.scura, s).rotation.y = a
		var cima := p + Vector3(0, alto, 0)
		if prima_intero and not rotto:
			var arco := Edifici.scatola(Vector3(prima.distance_to(cima) + 4.0, 3.4, 4.6), (prima + cima) * 0.5 + Vector3(0, 0.5, 0), M.pietra, s)
			arco.rotation.y = atan2(-(cima.z - prima.z), cima.x - prima.x)
			arco.rotation.z = atan2(cima.y - prima.y, Vector2(cima.x - prima.x, cima.z - prima.z).length())
		prima_intero = not rotto
		prima = cima
