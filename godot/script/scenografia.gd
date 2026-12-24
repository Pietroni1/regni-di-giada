class_name Scenografia
extends RefCounted
## Scenografia del mondo aperto (shared/scenografia.js → gioco.json `SCENOGRAFIA`: [tipo, x, z, rot, scala]): gli oggetti
## sparsi che danno l'atmosfera. Alberi morti, ceppi, lapidi storte, ossa e carcasse, colonne e archi in rovina, statue
## consumate con la ciotola del fuoco, pietre con le rune che di notte si accendono, spaventapasseri, edicole con le
## candele, lanterne appese ai pali lungo le strade, gabbie di ferro, carri abbandonati, stendardi laceri; sull'Altopiano
## le spade giganti e le lance infisse del vecchio campo di battaglia.
## Tutto da codice con gli attrezzi di Edifici; ogni zolla di 64 m si fonde per materiale (pochi disegni) e sparisce
## oltre `VISTA`. Gli ostacoli li mette il server dalle stesse voci (SCENA_TIPI). `posatoi`: dove si posano i corvi.

const VISTA := 190.0
const ZOLLA := 64.0

static var posatoi: Array[Vector3] = []          # punti alti dove i corvi stanno appollaiati (corvi.gd)
static var cupi: Array[Vector3] = []             # i posti più cupi (carcasse, archi, statue): sopra ci girano gli stormi


## `respira` (facoltativa, Mondo.respira): chiamata ogni tanto con la parte già fatta; se torna falso si smette.
static func crea(mondo: Node3D, respira := Callable()) -> void:
	posatoi.clear()
	cupi.clear()
	var zolle := {}
	var n := 0
	var tutti: Array = Dati.gioco.get("SCENOGRAFIA", [])
	for v in tutti:
		n += 1
		if respira.is_valid() and not await respira.call(0.5 * n / tutti.size()):
			for chiave in zolle:
				zolle[chiave].free()
			return
		var x := float(v[1])
		var z := float(v[2])
		var chiave := Vector2i(floori(x / ZOLLA), floori(z / ZOLLA))
		if not zolle.has(chiave):
			var radice := Node3D.new()
			radice.name = "Scena_%d_%d" % [chiave.x, chiave.y]
			zolle[chiave] = radice
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%s%d" % [v[0], n])
		var ogg := _fai(String(v[0]), rng)
		if ogg == null:
			continue
		var y := Dati.altezza_terreno(x, z)
		ogg.position = Vector3(x, y - 0.06, z)
		ogg.rotation.y = float(v[3])
		ogg.scale = Vector3.ONE * float(v[4])
		(zolle[chiave] as Node3D).add_child(ogg)
		# le luci vere e le falene restano fuori dalla fusione (non sono mesh): qui si annotano i posatoi dei corvi
		for p in ogg.get_meta("posatoi", []):
			posatoi.append(ogg.transform * (p as Vector3))
		if ogg.has_meta("cupo"):
			cupi.append(Vector3(x, y, z))
	var fatte := 0
	for chiave in zolle:
		var radice: Node3D = zolle[chiave]
		Edifici.fondi(radice, VISTA)
		mondo.add_child(radice)
		fatte += 1
		if respira.is_valid() and not await respira.call(0.5 + 0.5 * fatte / zolle.size()):
			for altra in zolle.values().slice(fatte):
				altra.free()
			return


static func _fai(tipo: String, rng: RandomNumberGenerator) -> Node3D:
	match tipo:
		"albero_morto": return _albero_morto(rng)
		"ceppo": return _ceppo(rng)
		"tombe": return _tombe(rng)
		"ossa": return _ossa(rng)
		"carcassa": return _carcassa(rng)
		"colonne": return _colonne(rng)
		"arco": return _arco(rng)
		"statua": return _statua(rng)
		"pietra_runica": return _pietra_runica(rng)
		"spaventapasseri": return _spaventapasseri(rng)
		"edicola": return _edicola(rng)
		"lanterna_palo": return _lanterna_palo(rng)
		"gabbia": return _gabbia(rng)
		"carro": return _carro(rng)
		"stendardo": return _stendardo(rng)
		"spada_gigante": return _spada_gigante(rng)
		"lance": return _lance(rng)
	return null


# ------------------------------------------------------------------ materiali
static func _scorza() -> Material: return Edifici.legno(Color(0.17, 0.15, 0.14))
static func _legno_vecchio() -> Material: return Edifici.legno(Color(0.26, 0.2, 0.15))
static func _sasso() -> Material: return Edifici.pietra(Color(0.36, 0.36, 0.38))
static func _sasso_scuro() -> Material: return Edifici.pietra(Color(0.25, 0.25, 0.28))
static func _osso() -> Material: return Edifici.mat(Color(0.56, 0.53, 0.44), 0.85)
static func _ferro() -> Material: return Edifici.mat(Color(0.22, 0.21, 0.22), 0.6, 0.3)
static func _ruggine() -> Material: return Edifici.mat(Color(0.34, 0.24, 0.19), 0.75, 0.2)
static func _straccio(c: Color) -> Material: return Edifici.mat(c, 0.95)
static func _muschio() -> Material: return Edifici.mat(Color(0.14, 0.24, 0.12), 0.95)


static func _sfera(r: float, pos: Vector3, m: Material, g: Node3D, schiaccia := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = r
	sf.height = r * 2.0 * schiaccia
	sf.radial_segments = 8
	sf.rings = 4
	mi.mesh = sf
	mi.material_override = m
	mi.position = pos
	g.add_child(mi)
	return mi


static func _ruota(mi: MeshInstance3D, rot: Vector3) -> MeshInstance3D:
	mi.rotation = rot
	return mi


static func _senza_ombra(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ gli oggetti
## Albero morto: tronco contorto, rami spogli che si biforcano, a volte una corda che pende.
static func _albero_morto(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var m := _scorza()
	var alto := rng.randf_range(4.2, 6.5)
	var punti: Array[Vector3] = [Vector3.ZERO]
	for k in range(3):
		punti.append(punti[k] + Vector3(rng.randf_range(-0.35, 0.35), alto / 3.0, rng.randf_range(-0.35, 0.35)))
	var raggi := [0.42, 0.3, 0.2, 0.1]
	for k in range(3):
		Edifici._ramo(punti[k], punti[k + 1], raggi[k], raggi[k + 1], m, g)
	# radici che affiorano
	for k in range(4):
		var a := TAU * k / 4.0 + rng.randf()
		Edifici._ramo(Vector3(0, 0.35, 0), Vector3(cos(a) * 0.9, -0.05, sin(a) * 0.9), 0.16, 0.05, m, g)
	var pos: Array = []
	var quanti := rng.randi_range(5, 7)
	for i in range(quanti):
		var a := TAU * i / quanti + rng.randf_range(-0.4, 0.4)
		var da: Vector3 = punti[1 + (i % 3)] + Vector3(0, rng.randf_range(-0.3, 0.3), 0)
		var lung := rng.randf_range(1.4, 2.6)
		var meta := da + Vector3(cos(a) * lung * 0.6, lung * rng.randf_range(0.2, 0.6), sin(a) * lung * 0.6)
		var punta := meta + Vector3(cos(a + 0.5) * lung * 0.5, lung * rng.randf_range(-0.1, 0.4), sin(a + 0.5) * lung * 0.5)
		Edifici._ramo(da, meta, 0.1, 0.06, m, g)
		Edifici._ramo(meta, punta, 0.06, 0.02, m, g)
		if i % 2 == 0:
			var ramo2 := meta + Vector3(cos(a - 0.9) * lung * 0.4, lung * 0.3, sin(a - 0.9) * lung * 0.4)
			Edifici._ramo(meta, ramo2, 0.045, 0.015, m, g)
		if i < 3:
			pos.append(meta + Vector3(0, 0.1, 0))
	if rng.randf() < 0.3:
		# una corda con un cappio sfilacciato
		var da2: Vector3 = punti[2] + Vector3(0.9, 0.3, 0.2)
		Edifici._ramo(punti[2], da2, 0.07, 0.05, m, g)
		_senza_ombra(Edifici.cilindro(0.02, 0.02, 1.4, da2 + Vector3(0, -0.7, 0), _straccio(Color(0.5, 0.42, 0.3)), g, 4))
	g.set_meta("posatoi", pos)
	return g


static func _ceppo(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var m := _scorza()
	var r := rng.randf_range(0.35, 0.55)
	Edifici.cilindro(r * 0.85, r, 0.55, Vector3(0, 0.27, 0), m, g, 9)
	Edifici.cilindro(r * 0.8, r * 0.8, 0.03, Vector3(0, 0.56, 0), Edifici.legno(Color(0.42, 0.33, 0.22)), g, 9)
	for k in range(4):
		var a := TAU * k / 4.0 + rng.randf()
		Edifici._ramo(Vector3(0, 0.25, 0), Vector3(cos(a) * (r + 0.55), -0.05, sin(a) * (r + 0.55)), 0.13, 0.04, m, g)
	# un'ascia arrugginita piantata, a volte
	if rng.randf() < 0.4:
		var manico := Edifici.cilindro(0.025, 0.03, 0.8, Vector3(0.1, 0.9, 0), _legno_vecchio(), g, 5)
		manico.rotation.z = -0.5
		_ruota(Edifici.scatola(Vector3(0.22, 0.16, 0.03), Vector3(-0.02, 0.62, 0), _ruggine(), g), Vector3(0, 0, -0.5))
	return g


## Gruppetto di lapidi storte, qualcuna spezzata, una con la candela.
static func _tombe(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var quante := rng.randi_range(3, 5)
	var pos: Array = []
	for i in range(quante):
		var a := TAU * i / quante + rng.randf_range(-0.5, 0.5)
		var d := rng.randf_range(0.5, 1.7)
		var p := Vector3(cos(a) * d, 0, sin(a) * d)
		var alta := rng.randf_range(0.55, 1.15)
		var larga := rng.randf_range(0.42, 0.6)
		var m := _sasso() if i % 2 == 0 else _sasso_scuro()
		var perno := Node3D.new()
		perno.position = p
		perno.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.22, 0.22))
		g.add_child(perno)
		match i % 3:
			0:   # lastra con la cima tonda
				Edifici.scatola(Vector3(larga, alta, 0.13), Vector3(0, alta * 0.5, 0), m, perno)
				_ruota(Edifici.cilindro(larga * 0.5, larga * 0.5, 0.13, Vector3(0, alta, 0), m, perno, 10), Vector3(PI / 2.0, 0, 0))
			1:   # stele alta con il cappello
				Edifici.scatola(Vector3(larga * 0.7, alta * 1.2, 0.2), Vector3(0, alta * 0.6, 0), m, perno)
				Edifici.scatola(Vector3(larga, 0.1, 0.34), Vector3(0, alta * 1.2 + 0.05, 0), m, perno)
			_:   # lapide spezzata: il moncone e il pezzo a terra
				Edifici.scatola(Vector3(larga, alta * 0.45, 0.13), Vector3(0, alta * 0.22, 0), m, perno)
				_ruota(Edifici.scatola(Vector3(larga, alta * 0.5, 0.13), Vector3(0.1, 0.08, 0.45), m, perno), Vector3(1.45, 0.3, 0))
		Edifici.scatola(Vector3(larga + 0.2, 0.1, 0.5), Vector3(0, 0.03, 0.1), _sasso_scuro(), perno)
		if i == 0:
			pos.append(p + Vector3(0, alta + 0.2, 0))
	# una candela ancora accesa e un mazzo secco
	Edifici.candela(Vector3(rng.randf_range(-0.4, 0.4), 0.02, rng.randf_range(-0.4, 0.4)), 0.16, g)
	g.set_meta("posatoi", pos)
	return g


static func _ossa(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var m := _osso()
	# un teschio, costole a terra, ossa lunghe sparse, a volte un elmo arrugginito o una lama
	var t := Vector3(rng.randf_range(-0.3, 0.3), 0.13, rng.randf_range(-0.3, 0.3))
	_sfera(0.14, t, m, g, 0.9)
	Edifici.scatola(Vector3(0.14, 0.08, 0.12), t + Vector3(0, -0.08, 0.1), m, g)
	for k in range(5):
		var a := rng.randf() * TAU
		var p := Vector3(rng.randf_range(-0.9, 0.9), 0.05, rng.randf_range(-0.9, 0.9))
		var o := Edifici.cilindro(0.025, 0.03, rng.randf_range(0.3, 0.6), p, m, g, 5)
		o.rotation = Vector3(PI / 2.0, a, 0)
		_senza_ombra(o)
	for k in range(4):
		var c0 := Vector3(-0.3 + k * 0.16, 0.02, 0.5)
		Edifici._ramo(c0, c0 + Vector3(0.02, 0.22, -0.2), 0.02, 0.015, m, g)
	if rng.randf() < 0.5:
		_sfera(0.17, Vector3(0.6, 0.1, -0.3), _ruggine(), g, 0.8)
	else:
		_ruota(Edifici.scatola(Vector3(0.07, 0.9, 0.02), Vector3(-0.5, 0.4, -0.2), _ruggine(), g), Vector3(0.2, 0.4, 0.35))
	return g


## Le costole di una bestia enorme, mezze sepolte: una fila di archi d'osso e il cranio.
static func _carcassa(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var m := _osso()
	var lunga := rng.randf_range(3.2, 4.6)
	var n := 6
	Edifici._ramo(Vector3(0, 0.5, -lunga * 0.5), Vector3(0, 0.75, lunga * 0.5), 0.13, 0.16, m, g)
	var pos: Array = []
	for i in range(n):
		var z := -lunga * 0.42 + lunga * 0.84 * i / float(n - 1)
		var alta := 1.2 + 0.7 * sin(PI * (i + 0.5) / n) + rng.randf_range(-0.1, 0.1)
		for sx in [-1.0, 1.0]:
			if rng.randf() < 0.15:
				continue          # una costola manca
			var a := Vector3(0, 0.6, z)
			var b := Vector3(sx * 0.85, alta * 0.75, z + 0.05)
			var c := Vector3(sx * 0.95, 0.0, z + 0.1)
			var su := Vector3(sx * 0.45, alta, z)
			Edifici._ramo(a, su, 0.055, 0.045, m, g)
			Edifici._ramo(su, b, 0.045, 0.035, m, g)
			Edifici._ramo(b, c, 0.035, 0.015, m, g)
		if i == 2:
			pos.append(Vector3(0.45, alta + 0.1, z))
	# il cranio: muso lungo, orbite, due corna
	var testa := Vector3(0, 0.55, lunga * 0.5 + 0.55)
	_sfera(0.42, testa, m, g, 0.8)
	Edifici.scatola(Vector3(0.36, 0.26, 0.7), testa + Vector3(0, -0.08, 0.5), m, g)
	for sx in [-1.0, 1.0]:
		_sfera(0.1, testa + Vector3(sx * 0.2, 0.08, 0.3), Edifici.mat(Color(0.05, 0.04, 0.04), 0.9), g)
		Edifici._ramo(testa + Vector3(sx * 0.3, 0.2, -0.1), testa + Vector3(sx * 0.8, 0.75, -0.45), 0.09, 0.02, m, g)
	g.set_meta("posatoi", pos)
	g.set_meta("cupo", true)
	return g


## Colonne spezzate di un tempio caduto: tre fusti di altezze diverse, uno a terra, blocchi e muschio.
static func _colonne(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var m := _sasso()
	var pos: Array = []
	for i in range(3):
		var p := Vector3(-1.5 + i * 1.5, 0, rng.randf_range(-0.3, 0.3))
		var alta := rng.randf_range(1.0, 3.4)
		Edifici.scatola(Vector3(0.9, 0.24, 0.9), p + Vector3(0, 0.12, 0), m, g)
		var fusto := Edifici.cilindro(0.3, 0.34, alta, p + Vector3(0, 0.24 + alta * 0.5, 0), m, g, 10)
		fusto.rotation = Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
		if alta > 2.6:
			Edifici.scatola(Vector3(0.8, 0.2, 0.8), p + Vector3(0, 0.34 + alta, 0), m, g)
			pos.append(p + Vector3(0, 0.6 + alta, 0))
		else:
			# la frattura: un anello storto di muschio
			Edifici.cilindro(0.2, 0.3, 0.12, p + Vector3(0, 0.3 + alta, 0), _muschio(), g, 7)
	# il fusto caduto e due blocchi
	var caduto := Edifici.cilindro(0.3, 0.32, 2.2, Vector3(0.4, 0.3, 1.5), _sasso_scuro(), g, 10)
	caduto.rotation = Vector3(PI / 2.0, rng.randf_range(0.6, 1.2), 0)
	for k in range(3):
		_ruota(Edifici.scatola(Vector3(0.6, 0.4, 0.5), Vector3(rng.randf_range(-1.8, 1.8), 0.15, rng.randf_range(-1.6, -0.8)), _sasso_scuro(), g),
				Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))
	g.set_meta("posatoi", pos)
	return g


## Arco in rovina: due pilastri, mezzo architrave ancora su, l'altro a terra; in chiave una pietra con la runa.
static func _arco(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var m := _sasso()
	var alto := rng.randf_range(3.6, 4.6)
	for sx in [-1.0, 1.0]:
		var h := alto if sx < 0.0 else alto * rng.randf_range(0.55, 0.8)
		Edifici.scatola(Vector3(0.95, 0.3, 0.95), Vector3(sx * 1.6, 0.15, 0), _sasso_scuro(), g)
		Edifici.scatola(Vector3(0.7, h, 0.7), Vector3(sx * 1.6, 0.3 + h * 0.5, 0), m, g)
		for k in range(3):
			Edifici.scatola(Vector3(0.78, 0.08, 0.78), Vector3(sx * 1.6, 0.3 + h * (k + 1) / 4.0, 0), _sasso_scuro(), g)
	# l'architrave: resta il tratto sopra il pilastro intero, che sporge nel vuoto
	_ruota(Edifici.scatola(Vector3(2.3, 0.55, 0.8), Vector3(-0.75, 0.3 + alto + 0.2, 0), m, g), Vector3(0, 0, -0.06))
	# la chiave: un concio più scuro con un segno inciso sulle due facce (un blocco tutto acceso di giorno era un pezzo di cielo)
	var chiave := Vector3(0.05, 0.3 + alto + 0.14, 0)
	Edifici.scatola(Vector3(0.52, 0.66, 0.88), chiave, _sasso_scuro(), g)
	var inciso := Edifici.lume(Color(0.35, 0.75, 1.0), 2.6, 0.12)
	for lato in [1.0, -1.0]:
		var z: float = lato * 0.445
		_senza_ombra(Edifici.scatola(Vector3(0.045, 0.44, 0.02), chiave + Vector3(0, 0, z), inciso, g))
		for sx in [-1.0, 1.0]:
			_senza_ombra(_ruota(Edifici.scatola(Vector3(0.04, 0.24, 0.02), chiave + Vector3(sx * 0.085, 0.09, z), inciso, g), Vector3(0, 0, sx * 0.75)))
		_senza_ombra(Edifici.scatola(Vector3(0.24, 0.04, 0.02), chiave + Vector3(0, -0.15, z), inciso, g))
	_ruota(Edifici.scatola(Vector3(1.6, 0.55, 0.8), Vector3(1.3, 0.25, 1.3), _sasso_scuro(), g), Vector3(0.1, 0.7, 0.12))
	_ruota(Edifici.scatola(Vector3(0.7, 0.5, 0.6), Vector3(0.2, 0.2, -1.2), _sasso_scuro(), g), Vector3(0.2, 1.9, 0.1))
	# edera secca che pende dal pilastro intero
	for k in range(4):
		_senza_ombra(Edifici.scatola(Vector3(0.06, rng.randf_range(0.8, 2.0), 0.02), Vector3(-1.6 + rng.randf_range(-0.3, 0.3), alto - 0.6, 0.37), _muschio(), g))
	g.set_meta("posatoi", [Vector3(-1.6, 0.3 + alto + 0.6, 0)])
	g.set_meta("cupo", true)
	return g


## La dolente: una figura velata senza volto (scolpita: statue.glb), con una ciotola in cui arde una fiamma fredda. Una su tre ha perso la testa.
static func _statua(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	Edifici.scatola(Vector3(1.3, 0.5, 1.3), Vector3(0, 0.25, 0), _sasso_scuro(), g)
	Edifici.scatola(Vector3(1.0, 0.25, 1.0), Vector3(0, 0.62, 0), _sasso(), g)
	var senza_testa := rng.randf() < 0.35
	var freddo: Color = [Color(0.4, 0.85, 1.0), Color(0.55, 1.0, 0.7), Color(0.75, 0.55, 1.0)][rng.randi() % 3]
	# il buio dentro il cappuccio e la ciotola prendono appena il colore della fiamma
	var pietra := {"colore": Color(0.37, 0.37, 0.40), "altro": Color(0.03, 0.03, 0.045), "altro_metallo": 0.0, "altro_luce": freddo, "forza_luce": 0.05, "muschio": 0.75,
		"fiamma": Vector4(0, 1.86, 0.62, 1.35), "fiamma_colore": freddo}
	if senza_testa:
		Statue.crea("dolente_rotta", pietra, g, Vector3(0, 0.75, 0), 0.0, 1.0, VISTA)
		Statue.crea("dolente_testa", pietra, g, Vector3(0.74, 0.22, 0.78), 0.0, 1.0, VISTA).rotation = Vector3(-1.15, 0.7, 0.35)
	else:
		Statue.crea("dolente", pietra, g, Vector3(0, 0.75, 0), 0.0, 1.0, VISTA)
	Statue.fiammella(freddo, g, Vector3(0, 0.75 + 1.74, 0.55), 0.62, 130.0)
	Edifici.scatola(Vector3(1.34, 0.08, 0.5), Vector3(0, 0.5, -0.42), _muschio(), g)
	g.set_meta("posatoi", [Vector3(0, 3.5 if not senza_testa else 2.95, 0)])
	g.set_meta("cupo", true)
	return g


## Pietra eretta, storta, con le rune incise: di giorno appena un'ombra chiara, di notte luce.
static func _pietra_runica(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var alta := rng.randf_range(2.2, 3.6)
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.14, 0.14), 0, rng.randf_range(-0.14, 0.14))
	g.add_child(perno)
	var pietra := Edifici.cilindro(0.32, 0.62, alta, Vector3(0, alta * 0.5 - 0.1, 0), _sasso_scuro(), perno, 5)
	pietra.scale = Vector3(1.0, 1.0, 0.6)
	Edifici.cilindro(0.0, 0.32, 0.5, Vector3(0, alta + 0.14, 0), _sasso_scuro(), perno, 5).scale = Vector3(1.0, 1.0, 0.6)
	var tinta: Color = [Color(0.4, 0.85, 1.0), Color(0.7, 0.5, 1.0), Color(0.45, 1.0, 0.75)][rng.randi() % 3]
	var runa := Edifici.lume(tinta, 3.2, 0.06)
	for lato in [1.0, -1.0]:
		var y := alta * 0.28
		while y < alta * 0.9:
			var forma := rng.randi() % 4
			var larga := 0.3 * (1.0 - y / alta * 0.45)
			var zf: float = lato * (0.36 - y / alta * 0.16)
			match forma:
				0: _senza_ombra(Edifici.scatola(Vector3(0.05, 0.3, 0.03), Vector3(0, y, zf), runa, perno))
				1:
					_senza_ombra(Edifici.scatola(Vector3(larga, 0.05, 0.03), Vector3(0, y, zf), runa, perno))
					_senza_ombra(Edifici.scatola(Vector3(0.05, 0.24, 0.03), Vector3(-larga * 0.3, y, zf), runa, perno))
				2: _senza_ombra(_ruota(Edifici.scatola(Vector3(0.05, 0.32, 0.03), Vector3(0, y, zf), runa, perno), Vector3(0, 0, 0.7)))
				_:
					_senza_ombra(_ruota(Edifici.scatola(Vector3(0.05, 0.26, 0.03), Vector3(-0.07, y, zf), runa, perno), Vector3(0, 0, 0.5)))
					_senza_ombra(_ruota(Edifici.scatola(Vector3(0.05, 0.26, 0.03), Vector3(0.07, y, zf), runa, perno), Vector3(0, 0, -0.5)))
			y += 0.42
	# pietre minori attorno
	for k in range(3):
		var a := TAU * k / 3.0 + rng.randf()
		_sfera(rng.randf_range(0.2, 0.34), Vector3(cos(a) * 1.0, 0.08, sin(a) * 1.0), _sasso(), g, 0.7)
	return g


## Spaventapasseri: croce di pali, stracci, cappello di paglia sfondato, testa di sacco con due occhi che di notte ardono.
static func _spaventapasseri(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var legno := _legno_vecchio()
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.16, 0.16))
	g.add_child(perno)
	Edifici.cilindro(0.05, 0.07, 2.5, Vector3(0, 1.25, 0), legno, perno, 6)
	_ruota(Edifici.cilindro(0.04, 0.045, 1.9, Vector3(0, 1.9, 0), legno, perno, 6), Vector3(0, 0, PI / 2.0 + rng.randf_range(-0.15, 0.15)))
	var stoffa := _straccio([Color(0.26, 0.2, 0.16), Color(0.2, 0.2, 0.26), Color(0.3, 0.12, 0.1)][rng.randi() % 3])
	Edifici.scatola(Vector3(0.62, 0.9, 0.26), Vector3(0, 1.55, 0), stoffa, perno)
	for sx in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.75, 0.24, 0.2), Vector3(sx * 0.55, 1.88, 0), stoffa, perno)
		for k in range(3):       # brandelli che pendono dalle maniche
			_senza_ombra(Edifici.scatola(Vector3(0.09, rng.randf_range(0.25, 0.6), 0.02), Vector3(sx * (0.5 + k * 0.17), 1.58, 0.05), stoffa, perno))
	for k in range(5):           # l'orlo sfilacciato
		_senza_ombra(Edifici.scatola(Vector3(0.1, rng.randf_range(0.2, 0.5), 0.02), Vector3(-0.26 + k * 0.13, 0.95, 0.12), stoffa, perno))
	_sfera(0.21, Vector3(0, 2.28, 0), _straccio(Color(0.55, 0.47, 0.33)), perno, 1.1)
	Edifici.cilindro(0.0, 0.5, 0.3, Vector3(0, 2.52, 0), _straccio(Color(0.5, 0.42, 0.22)), perno, 9)
	Edifici.cilindro(0.5, 0.52, 0.03, Vector3(0, 2.38, 0), _straccio(Color(0.46, 0.38, 0.2)), perno, 9)
	var occhio := Edifici.lume(Color(1.0, 0.45, 0.12), 6.0, 0.0)
	for sx in [-1.0, 1.0]:
		_senza_ombra(_sfera(0.035, Vector3(sx * 0.075, 2.3, 0.19), occhio, perno))
	_senza_ombra(Edifici.scatola(Vector3(0.14, 0.02, 0.02), Vector3(0, 2.2, 0.2), Edifici.mat(Color(0.08, 0.06, 0.05), 0.9), perno))
	g.set_meta("posatoi", [Vector3(0.85, 2.0, 0)])
	return g


## Edicola di strada: una nicchia di pietra col suo tettuccio, una figurina, candele e offerte.
static func _edicola(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var m := _sasso()
	Edifici.scatola(Vector3(1.1, 0.3, 1.0), Vector3(0, 0.15, 0), _sasso_scuro(), g)
	Edifici.scatola(Vector3(0.8, 0.9, 0.7), Vector3(0, 0.75, 0), m, g)
	Edifici.scatola(Vector3(0.8, 0.7, 0.1), Vector3(0, 1.55, -0.3), m, g)
	for sx in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.1, 0.7, 0.7), Vector3(sx * 0.35, 1.55, 0), m, g)
	_ruota(Edifici.scatola(Vector3(1.15, 0.1, 0.62), Vector3(0, 2.06, 0.24), _sasso_scuro(), g), Vector3(0.45, 0, 0))
	_ruota(Edifici.scatola(Vector3(1.15, 0.1, 0.62), Vector3(0, 2.06, -0.24), _sasso_scuro(), g), Vector3(-0.45, 0, 0))
	Edifici.cilindro(0.08, 0.16, 0.4, Vector3(0, 1.4, -0.1), _sasso_scuro(), g, 7)       # la figurina
	_sfera(0.09, Vector3(0, 1.66, -0.1), _sasso_scuro(), g)
	for k in range(4):
		Edifici.candela(Vector3(-0.24 + k * 0.16, 1.2, 0.18 + 0.05 * (k % 2)), 0.1 + 0.06 * (k % 3), g)
	Edifici.candela(Vector3(-0.42, 0.3, 0.42), 0.18, g)
	Edifici.candela(Vector3(0.44, 0.3, 0.4), 0.13, g)
	Edifici.cilindro(0.1, 0.07, 0.06, Vector3(0.15, 1.23, 0.02), Edifici.mat(Color(0.7, 0.68, 0.6), 0.4), g, 7)
	var l := _luce(Vector3(0, 1.5, 0.5), Color(1.0, 0.66, 0.32), 1.8, 6.0)
	g.add_child(l)
	return g


## Palo storto con il braccio e una lanterna appesa: le luci della strada.
static func _lanterna_palo(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var legno := _legno_vecchio()
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.1, 0.1))
	g.add_child(perno)
	Edifici.cilindro(0.06, 0.09, 3.4, Vector3(0, 1.7, 0), legno, perno, 6)
	Edifici.scatola(Vector3(0.1, 0.1, 1.1), Vector3(0, 3.2, 0.45), legno, perno)
	Edifici._ramo(Vector3(0, 2.7, 0), Vector3(0, 3.15, 0.6), 0.035, 0.03, legno, perno)
	_senza_ombra(Edifici.cilindro(0.012, 0.012, 0.3, Vector3(0, 3.0, 0.92), _ferro(), perno, 4))
	# la lanterna: gabbietta di ferro con la carta accesa dentro
	Edifici.cilindro(0.14, 0.16, 0.05, Vector3(0, 2.85, 0.92), _ferro(), perno, 6)
	_senza_ombra(Edifici.cilindro(0.11, 0.11, 0.32, Vector3(0, 2.67, 0.92), Edifici.lume(Color(1.0, 0.74, 0.4), 4.0, 0.25), perno, 6))
	Edifici.cilindro(0.16, 0.14, 0.05, Vector3(0, 2.49, 0.92), _ferro(), perno, 6)
	Edifici.cilindro(0.0, 0.17, 0.14, Vector3(0, 2.94, 0.92), _ferro(), perno, 6)
	# pietre al piede
	for k in range(3):
		_sfera(0.16, Vector3(cos(k * 2.1) * 0.3, 0.05, sin(k * 2.1) * 0.3), _sasso_scuro(), g, 0.7)
	g.add_child(_luce(Vector3(0, 2.6, 0.95), Color(1.0, 0.66, 0.32), 2.8, 9.5))
	g.add_child(Edifici.falene(Vector3(0, 2.65, 0.95)))
	return g


## Gabbia di ferro appesa a un palo: vuota, con qualche osso e un moccolo acceso.
static func _gabbia(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var legno := _legno_vecchio()
	var ferro := _ferro()
	Edifici.cilindro(0.08, 0.11, 4.0, Vector3(0, 2.0, 0), legno, g, 6)
	Edifici.scatola(Vector3(0.12, 0.12, 1.5), Vector3(0, 3.8, 0.6), legno, g)
	Edifici._ramo(Vector3(0, 3.1, 0), Vector3(0, 3.75, 0.8), 0.04, 0.035, legno, g)
	_senza_ombra(Edifici.cilindro(0.015, 0.015, 0.5, Vector3(0, 3.5, 1.2), ferro, g, 4))
	var c := Vector3(0, 2.6, 1.2)
	Edifici.cilindro(0.36, 0.36, 0.05, c + Vector3(0, 0.65, 0), ferro, g, 8)
	Edifici.cilindro(0.38, 0.38, 0.05, c + Vector3(0, -0.6, 0), ferro, g, 8)
	Edifici.cilindro(0.0, 0.36, 0.22, c + Vector3(0, 0.78, 0), ferro, g, 8)
	for k in range(8):
		var a := TAU * k / 8.0
		_senza_ombra(Edifici.cilindro(0.014, 0.014, 1.25, c + Vector3(cos(a) * 0.36, 0.02, sin(a) * 0.36), ferro, g, 4))
	_sfera(0.1, c + Vector3(0.1, -0.48, 0.05), _osso(), g, 0.9)
	_senza_ombra(_ruota(Edifici.cilindro(0.02, 0.02, 0.4, c + Vector3(-0.1, -0.54, -0.05), _osso(), g, 4), Vector3(PI / 2.0, 0.6, 0)))
	Edifici.candela(c + Vector3(-0.15, -0.57, 0.15), 0.1, g)
	g.set_meta("posatoi", [Vector3(0, 3.95, 0.3)])
	return g


## Carro abbandonato: il pianale sbilenco, una ruota staccata, casse rovesciate.
static func _carro(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var legno := _legno_vecchio()
	var perno := Node3D.new()
	perno.rotation = Vector3(0, 0, rng.randf_range(0.12, 0.22))
	perno.position = Vector3(0, 0.55, 0)
	g.add_child(perno)
	Edifici.scatola(Vector3(1.5, 0.1, 2.6), Vector3.ZERO, legno, perno)
	for sx in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.06, 0.45, 2.6), Vector3(sx * 0.75, 0.27, 0), legno, perno)
	Edifici.scatola(Vector3(1.5, 0.45, 0.06), Vector3(0, 0.27, -1.3), legno, perno)
	for sz in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.07, 0.07, 1.6), Vector3(sz * 0.45, -0.1, 2.0), legno, perno)
	# la ruota rimasta e quella staccata, appoggiata a terra
	var ruota := Edifici.cilindro(0.6, 0.6, 0.1, Vector3(0.85, -0.05, -0.3), legno, perno, 12)
	ruota.rotation.z = PI / 2.0
	var staccata := Edifici.cilindro(0.6, 0.6, 0.1, Vector3(-1.5, 0.12, 0.6), legno, g, 12)
	staccata.rotation = Vector3(0.25, 0.4, 0.1)
	Edifici.cilindro(0.1, 0.1, 0.14, Vector3(-1.5, 0.14, 0.6), _ferro(), g, 6).rotation = Vector3(0.25, 0.4, 0.1)
	Edifici.cassa(Vector3(0.1, 0.75, -0.5), 0.6, 0.4, g)
	Edifici.cassa(Vector3(1.6, 0.0, 1.2), 0.55, 1.1, g)
	Edifici.botte(Vector3(-0.9, 0.0, -1.7), g)
	# un telo strappato sopra il carico
	_ruota(Edifici.scatola(Vector3(1.3, 0.03, 1.2), Vector3(-0.1, 1.2, -0.4), _straccio(Color(0.42, 0.36, 0.28)), g), Vector3(0.1, 0.2, 0.22))
	g.set_meta("posatoi", [Vector3(0.1, 1.5, -0.5)])
	return g


## Asta con uno stendardo lacero: strisce di stoffa di lunghezze diverse, il colore mangiato dal tempo.
static func _stendardo(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var legno := _legno_vecchio()
	var alta := rng.randf_range(4.2, 5.6)
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
	g.add_child(perno)
	Edifici.cilindro(0.045, 0.07, alta, Vector3(0, alta * 0.5, 0), legno, perno, 6)
	Edifici.scatola(Vector3(1.0, 0.06, 0.06), Vector3(0.42, alta - 0.25, 0), legno, perno)
	Edifici.cilindro(0.0, 0.07, 0.3, Vector3(0, alta + 0.15, 0), _ruggine(), perno, 5)
	var tinta: Color = [Color(0.36, 0.07, 0.07), Color(0.1, 0.1, 0.16), Color(0.28, 0.2, 0.08), Color(0.2, 0.08, 0.24)][rng.randi() % 4]
	for k in range(5):
		rng.randf_range(1.2, 2.9)          # (i numeri che prendevano le vecchie strisce: gli oggetti dopo restano dov'erano)
		rng.randf_range(-0.03, 0.03)
	Drappo.crea(perno, Vector3(0.44, alta - 0.28, 0.02), 0.96, 3.0, tinta.lightened(0.10), 0.62, 0.0, 0.0, VISTA)
	# il segno dello stendardo: un disco pallido mezzo cancellato
	_senza_ombra(_ruota(Edifici.cilindro(0.26, 0.26, 0.02, Vector3(0.42, alta - 0.85, 0.02), _straccio(tinta.lightened(0.45)), perno, 10), Vector3(PI / 2.0, 0, 0)))
	for k in range(3):
		_sfera(0.15, Vector3(cos(k * 2.1) * 0.25, 0.05, sin(k * 2.1) * 0.25), _sasso_scuro(), g, 0.7)
	g.set_meta("posatoi", [Vector3(0.9, alta - 0.15, 0)])
	return g


## Spada gigante del campo di battaglia: la lama piantata di sbieco, spezzata in cima, guardia e catene.
static func _spada_gigante(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	# (poco metallo: senza riflessi del cielo un metallo pieno veniva nero)
	var acciaio := Edifici.mat(Color(0.4, 0.42, 0.47), 0.5, 0.3)
	var filo := Edifici.mat(Color(0.66, 0.69, 0.75), 0.35, 0.35)
	var perno := Node3D.new()
	perno.rotation = Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.35, 0.35))
	g.add_child(perno)
	var lunga := rng.randf_range(4.0, 6.5)
	var larga := rng.randf_range(0.55, 0.8)
	var spezzata := rng.randf() < 0.45
	if spezzata:
		lunga *= 0.6
	# la lama (in su c'è l'elsa: la punta è sotto terra)
	Edifici.scatola(Vector3(larga, lunga, 0.1), Vector3(0, lunga * 0.5 - 0.4, 0), acciaio, perno)
	for sx in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.07, lunga, 0.05), Vector3(sx * (larga * 0.5 + 0.02), lunga * 0.5 - 0.4, 0), filo, perno)
	Edifici.scatola(Vector3(0.1, lunga * 0.8, 0.13), Vector3(0, lunga * 0.5 - 0.3, 0), _ruggine(), perno)       # lo sguscio arrugginito
	var cima := lunga - 0.4
	if spezzata:
		# la frattura a denti, e il resto della spada a terra poco lontano
		for k in range(3):
			_ruota(Edifici.scatola(Vector3(larga / 3.0, 0.5, 0.1), Vector3(-larga / 3.0 + k * larga / 3.0, cima + 0.1 + 0.12 * (k % 2), 0), acciaio, perno), Vector3(0, 0, 0.3 * (k - 1)))
		var pezzo := Node3D.new()
		pezzo.position = Vector3(rng.randf_range(1.6, 2.4), 0.12, rng.randf_range(-1.0, 1.0))
		pezzo.rotation = Vector3(PI / 2.0 - 0.08, rng.randf() * TAU, 0)
		g.add_child(pezzo)
		Edifici.scatola(Vector3(larga, 2.2, 0.1), Vector3.ZERO, acciaio, pezzo)
		Edifici.scatola(Vector3(larga * 1.9, 0.26, 0.22), Vector3(0, 1.2, 0), _ruggine(), pezzo)
		Edifici.cilindro(0.09, 0.09, 1.0, Vector3(0, 1.8, 0), _legno_vecchio(), pezzo, 7)
	else:
		Edifici.scatola(Vector3(larga * 2.1, 0.3, 0.26), Vector3(0, cima + 0.15, 0), _ruggine(), perno)
		for sx in [-1.0, 1.0]:
			Edifici.cilindro(0.0, 0.15, 0.4, Vector3(sx * larga * 1.05, cima + 0.4, 0), _ruggine(), perno, 5)
		Edifici.cilindro(0.1, 0.1, 1.3, Vector3(0, cima + 0.95, 0), _legno_vecchio(), perno, 7)
		_sfera(0.2, Vector3(0, cima + 1.7, 0), _ruggine(), perno)
		# stracci legati all'elsa
		for k in range(3):
			_senza_ombra(Edifici.scatola(Vector3(0.1, rng.randf_range(0.6, 1.3), 0.015), Vector3(-0.2 + k * 0.2, cima - 0.4, 0.16), _straccio(Color(0.36, 0.08, 0.07)), perno))
		g.set_meta("posatoi", [perno.transform * Vector3(0, cima + 1.95, 0)])
	# la terra smossa al piede
	for k in range(4):
		_sfera(rng.randf_range(0.2, 0.36), Vector3(cos(k * 1.6) * 0.55, 0.04, sin(k * 1.6) * 0.45), _sasso_scuro(), g, 0.6)
	return g


## Fascio di lance e armi infisse, uno scudo appoggiato, un elmo: quel che resta di una schiera.
static func _lance(rng: RandomNumberGenerator) -> Node3D:
	var g := Node3D.new()
	var asta := _legno_vecchio()
	var punta := _ruggine()
	var quante := rng.randi_range(4, 7)
	for i in range(quante):
		var perno := Node3D.new()
		perno.position = Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0))
		perno.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))
		g.add_child(perno)
		var lunga := rng.randf_range(2.0, 3.0)
		_senza_ombra(Edifici.cilindro(0.025, 0.03, lunga, Vector3(0, lunga * 0.5 - 0.3, 0), asta, perno, 5))
		Edifici.cilindro(0.0, 0.05, 0.34, Vector3(0, lunga - 0.13, 0), punta, perno, 4)
		if i % 3 == 0:
			_senza_ombra(Edifici.scatola(Vector3(0.12, 0.55, 0.012), Vector3(0.07, lunga - 0.7, 0), _straccio(Color(0.34, 0.07, 0.06)), perno))
	# scudo tondo mezzo sepolto e un elmo
	var scudo := Edifici.cilindro(0.5, 0.5, 0.06, Vector3(0.5, 0.3, 0.9), _ruggine(), g, 12)
	scudo.rotation = Vector3(1.1, 0.5, 0)
	_ruota(Edifici.cilindro(0.12, 0.14, 0.08, Vector3(0.5, 0.33, 0.93), _ferro(), g, 8), Vector3(1.1, 0.5, 0))
	_sfera(0.17, Vector3(-0.7, 0.1, 0.6), _ferro(), g, 0.85)
	Edifici.cilindro(0.0, 0.03, 0.22, Vector3(-0.7, 0.32, 0.6), _ruggine(), g, 4)
	return g


## Luce vera di notte (gruppo luci_notte: tenebra.gd la tiene quasi spenta di giorno), che si spegne da lontano.
static func _luce(pos: Vector3, colore: Color, energia: float, raggio: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = colore
	l.light_energy = energia
	l.omni_range = raggio
	l.shadow_enabled = false
	l.distance_fade_enabled = true
	l.distance_fade_begin = 42.0
	l.distance_fade_length = 14.0
	l.position = pos
	l.set_meta("energia", energia)
	l.add_to_group("luci_notte")
	return l
