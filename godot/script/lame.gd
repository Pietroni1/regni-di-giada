class_name Lame
extends Node3D
## Le Nove Lame dell'Altopiano delle Spade Spezzate: attorno alla piazza del Generale Senza Volto, una spada di pietra per ogni capitano, piantata di punta, con la sua faccia di coccio ad
## altezza d'occhi rivolta a chi comanda. Cinque se le è prese lui e le porta sulla schiena (le bandiere hanno gli stessi colori: capi.gd): nella pietra è rimasta l'impronta, una faccia al
## rovescio che pare seguire con lo sguardo chi le gira attorno, e di notte ha dentro un chiarore freddo. Le altre quattro non provano niente, e a lui non servono: davanti a quelle qualcuno
## accende ancora i ceri. Ai piedi di ognuna, le spade della compagnia: schierate dove la faccia c'è, spezzate dove non c'è più.
## Dove stanno lo dice il server (shared/world.js, LAME: sono anche ostacoli); le forme sono di tools/effetti/oggetti.py.

const VOLTI := ["urlo", "pianto", "riso", "ira", "sonno"]         # le facce che mancano, nell'ordine in cui vengono le lame vuote
const COLORI := {"urlo": Color(0.80, 0.13, 0.07), "riso": Color(0.86, 0.53, 0.11), "ira": Color(0.11, 0.21, 0.56), "pianto": Color(0.07, 0.48, 0.36), "sonno": Color(0.46, 0.17, 0.58)}
const RIMASTI := [Color(0.09, 0.40, 0.48), Color(0.72, 0.55, 0.17), Color(0.60, 0.15, 0.31), Color(0.30, 0.33, 0.40)]          # i colori dei quattro che sono ancora al loro posto
const LINO := Color(0.79, 0.75, 0.66)
const FREDDO := Color(0.23, 0.46, 0.66)
const CERO := Color(1.0, 0.74, 0.44)
const CORNO := Vector3(1.29, 6.73, 0.0)                             # sotto i riccioli della guardia, dove si legano i nastri

static var _nastri: Dictionary = {}


static func crea(genitore: Node3D) -> Lame:
	var g := Lame.new()
	g.name = "NoveLame"
	genitore.add_child(g)
	return g


func _ready() -> void:
	var caso := RandomNumberGenerator.new()
	caso.seed = 909
	var vuote := 0
	var piene := 0
	var spade: Array[Transform3D] = []
	var rotte: Array[Transform3D] = []
	for l: Dictionary in Dati.gioco.get("LAME", []):
		var x := float(l.x)
		var z := float(l.z)
		var n := Node3D.new()
		n.position = Vector3(x, Dati.altezza(x, z), z)
		n.rotation.y = float(l.giro)
		add_child(n)
		if l.t == "caduta":
			Scolpiti.crea("lama_caduta", n, Vector3(0, -0.06, 0), 0.0, 1.0, {}, 200.0)
			continue
		var volto: bool = l.t == "volto"
		var pietra := Scolpiti.crea("lama_" + String(l.t), n, Vector3.ZERO, 0.0, 1.0, {"fiamma": Vector4(0.0, 0.50, 1.25, 5.2), "fiamma_colore": CERO} if volto else {"fiamma": Vector4(0.0, 2.55, 0.42, 1.05), "fiamma_colore": FREDDO, "fiamma_giorno": 0.0}, 320.0)
		pietra.rotation = Vector3(caso.randf_range(-0.045, 0.030), 0.0, caso.randf_range(-0.055, 0.055))
		if volto:
			Scolpiti.crea("viso_capitano", pietra, Vector3.ZERO, 0.0, 1.0, {"fiamma": Vector4(0.0, 0.50, 1.25, 5.2), "fiamma_colore": CERO}, 130.0)
			var suo := 1.0 if piene % 2 == 0 else -1.0               # da una parte la sua bandiera, dall'altra i nomi della compagnia su una striscia di lino
			_nastro(pietra, suo, RIMASTI[piene], caso.randf_range(2.9, 3.4), 0.0)
			_nastro(pietra, -suo, LINO, caso.randf_range(2.6, 3.0), 1.0)
			_ceri(n, caso)
			piene += 1
		else:
			var chi: String = VOLTI[vuote % VOLTI.size()]
			Scolpiti.crea("impronta_" + chi, pietra, Vector3.ZERO, 0.0, 1.0, {"fiamma": Vector4(0.0, 2.52, 0.30, 1.25), "fiamma_colore": FREDDO * 1.25, "fiamma_giorno": 0.10}, 130.0)
			if l.t == "vuota":                                        # della sua bandiera resta uno straccio, scolorito
				_nastro(pietra, 1.0 if vuote % 2 == 0 else -1.0, (COLORI[chi] as Color).lerp(Color(0.42, 0.40, 0.38), 0.35), caso.randf_range(1.1, 1.7), 0.0)
			vuote += 1
		_compagnia(n, volto, caso, spade, rotte)
	Scolpiti.tante("spada_soldato", self, spade, {}, 95.0)
	Scolpiti.tante("spada_soldato_rotta", self, rotte, {}, 80.0)
	# i corvi: sul ricciolo di una guardia, in cima a una lama spezzata
	for q in [[1, Vector3(1.36, 7.62, 0.0)], [2, Vector3(0.50, 5.20, 0.0)], [6, Vector3(-1.36, 7.62, 0.0)]]:
		Luoghi._posatoio(get_child(q[0]) as Node3D, q[1])


## Un nastro lungo legato sotto il ricciolo della guardia. `nomi`: ci sono scritti quelli della compagnia.
static func _nastro(pietra: Node3D, lato: float, tinta: Color, lungo: float, nomi: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = Mostri._striscia(0.36, snappedf(lungo, 0.1))
	m.position = Vector3(CORNO.x * lato, CORNO.y, 0.0)
	m.rotation.y = lato * 0.30
	var k := "%s:%s:%.1f" % [tinta.to_html(), nomi, lungo]
	if not _nastri.has(k):
		var mt := ShaderMaterial.new()
		mt.shader = preload("res://shader/nastro.gdshader")
		for v in [["colore", tinta], ["orlo", tinta.lerp(Color(0.90, 0.80, 0.55), 0.55)], ["ampiezza", 0.42], ["velocita", 1.35], ["luce", 0.05], ["frange", 1.0], ["scritto", 0.36 / snappedf(lungo, 0.1) * nomi]]:
			mt.set_shader_parameter(v[0], v[1])
		_nastri[k] = mt
	m.material_override = _nastri[k]
	m.visibility_range_end = 150.0
	pietra.add_child(m)


## I ceri davanti alla faccia che è rimasta: la rischiarano dal basso.
static func _ceri(n: Node3D, caso: RandomNumberGenerator) -> void:
	for k in range(2):
		var c := Scolpiti.crea("ceri", n, Vector3(-0.42 + 0.85 * k + caso.randf_range(-0.08, 0.08), 0.0, 1.22 + 0.16 * k), caso.randf() * TAU, caso.randf_range(1.05, 1.35), {"fiamma": Vector4(0, 0.24, 0, 0.5), "fiamma_colore": CERO}, 70.0)
		Scenografia._fiammelle(c, "ceri", 0.085)
	n.add_child(Scenografia._luce(Vector3(0.05, 0.62, 1.45), Color(1.0, 0.8, 0.6), 1.5, 5.0))


## Le spade dei soldati: su due file dietro al capitano che ha ancora la sua faccia (e un elmo posato su un'elsa); a caso, e quasi tutte spezzate, attorno agli altri.
func _compagnia(n: Node3D, volto: bool, caso: RandomNumberGenerator, spade: Array[Transform3D], rotte: Array[Transform3D]) -> void:
	var elmo := caso.randi_range(1, 4)
	for k in range(9 if volto else 12):
		var dove: Vector3
		var storta := 0.07
		if volto:
			var fila := k / 5
			dove = Vector3((k % 5 - 2.0 + 0.5 * fila) * 1.02 + caso.randf_range(-0.10, 0.10), 0.0, -1.55 - 0.95 * fila + caso.randf_range(-0.12, 0.12))
		else:
			var a := caso.randf_range(0.65, TAU - 0.65)
			dove = Vector3(sin(a), 0.0, cos(a)) * caso.randf_range(1.45, 3.6)
			storta = 0.38
		var posto := n.transform * dove
		posto.y = Dati.altezza(posto.x, posto.z)
		var base := Basis(Vector3.UP, n.rotation.y + (caso.randf_range(-0.2, 0.2) if volto else caso.randf() * TAU)) * Basis.from_euler(Vector3(caso.randf_range(-storta, storta), 0.0, caso.randf_range(-storta, storta)))
		var t := Transform3D(base.scaled(Vector3.ONE * caso.randf_range(1.05, 1.25)), posto)
		if not volto and caso.randf() < 0.72:
			rotte.append(t)
			continue
		spade.append(t)
		if k == elmo:
			var e := Scolpiti.crea("elmo", self, Vector3.ZERO, 0.0, 1.0, {}, 60.0)
			e.transform = Transform3D(Basis(Vector3.UP, n.rotation.y + 0.3) * Basis.from_euler(Vector3(0.16, 0.0, 0.10)), t * Vector3(0, 0.93, 0)) if volto else Transform3D(Basis.from_euler(Vector3(1.9, caso.randf() * TAU, 0.0)), posto + Vector3(0.35, 0.10, 0.2))
