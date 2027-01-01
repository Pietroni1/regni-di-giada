extends RefCounted
## Il Bivacco dei Senza Strada, scolpito (Blocco 36; tools/effetti/luogo_bivacco.py). Si erano fermati per una notte, tanto tempo fa. Le ruote del carro hanno messo radici, una ha fatto i fiori; le tende sono bandiere dei tre
## regni cucite insieme; i cartelli li hanno piallati, tutti; le scarpe che non servono più pendono all'ingresso, e lo stendardo è bianco.
## Quello che risponde: la loro strada la tengono arrotolata accanto al fuoco, come un tappeto. Quando arriva qualcuno gliela srotolano incontro fino all'ingresso, quando se ne va la riavvolgono (`Strada`).

const BORGO := preload("res://shader/borgo.gdshader")
const FUOCO := preload("res://script/luogo_fuoco.gd")
const TEMPIO := preload("res://script/luogo_tempio.gd")          # la polvere
const LUME := Color(1.0, 0.72, 0.42)
# le bandiere dei tre regni dopo anni di pioggia: ruggine, senape, canapa, verderame e ferro (nuove e sgargianti parevano un circo)
const STOFFE := {"stoffa_0": Color(0.340, 0.100, 0.075), "stoffa_1": Color(0.400, 0.275, 0.130), "stoffa_2": Color(0.430, 0.375, 0.290), "stoffa_3": Color(0.150, 0.200, 0.180), "stoffa_4": Color(0.150, 0.150, 0.170)}
const LEGNI := {"legno": Color(0.300, 0.220, 0.155), "legno_grigio": Color(0.360, 0.300, 0.235), "testa_segata": Color(0.500, 0.370, 0.250), "testa_vecchia": Color(0.330, 0.255, 0.195), "tavola": Color(0.460, 0.350, 0.235),
	"tavola_vecchia": Color(0.250, 0.195, 0.150), "paglia": Color(0.720, 0.590, 0.370), "paglia_scura": Color(0.400, 0.300, 0.190), "ferro": Color(0.300, 0.285, 0.280), "brace_selciato": 0.0, "muschio": 0.8}
const MATERIE := {
	"bivacco": {"shader": BORGO, "foglia": Color(0.215, 0.390, 0.130), "foglia_chiara": Color(0.450, 0.610, 0.220)},
	# il telone è di canapa sporca, i fiori della ruota rossi come gli alberi di qui, le uova verderame
	"bivacco_carro": {"shader": BORGO, "stoffa_2": Color(0.450, 0.395, 0.305), "stoffa_3": Color(0.300, 0.400, 0.390), "stoffa_4": Color(0.560, 0.095, 0.075), "foglia": Color(0.175, 0.230, 0.095), "foglia_chiara": Color(0.330, 0.350, 0.150)},
	"bivacco_strada": {"shader": BORGO, "giunto": Color(0.245, 0.200, 0.150), "selce_0": Color(0.680, 0.655, 0.590), "selce_1": Color(0.500, 0.535, 0.570), "selce_2": Color(0.610, 0.470, 0.380), "selce_3": Color(0.300, 0.285, 0.290), "selce_4": Color(0.500, 0.200, 0.160)},
}
const DI_CHE := {
	"bivacco_strada": "bivacco_strada", "bivacco_carro": "bivacco_carro", "bivacco_tenda_a": "bivacco", "bivacco_tenda_b": "bivacco", "bivacco_tenda_c": "bivacco", "bivacco_filo": "bivacco",
	"bivacco_scarpe_a": "bivacco", "bivacco_scarpe_b": "bivacco", "bivacco_scarpe_c": "bivacco", "bivacco_palo": "bivacco", "bivacco_elmo": "bivacco", "bivacco_cartelli_a": "bivacco", "bivacco_cartelli_b": "bivacco",
	"bivacco_cartelli_c": "bivacco", "bivacco_cartelli_palo": "bivacco", "bivacco_pentola": "bivacco", "bivacco_panni": "bivacco", "bivacco_frisia": "bivacco", "bivacco_stendardo": "bivacco",
}
const INGRESSO := 10.4                              # z dei due pali (shared/luoghi.js), e a che altezza si lega la corda
const ALTA := 3.26
const PENTOLA := Vector3(3.2, 0, -3.0)
const CARTELLI := Vector3(-2.3, 0, 8.3)


static func forme() -> void:
	var tutte := {}
	for m in MATERIE:                                        # stoffe e legni sono gli stessi dappertutto, meno quello che una materia dice di suo
		var una: Dictionary = STOFFE.duplicate()
		una.merge(LEGNI)
		una.merge(MATERIE[m], true)
		tutte[m] = una
	Scolpiti.unisci("luogo_bivacco", DI_CHE, tutte)
	Fuoco.forme()


static func costruisci(n: Node3D, _s: Node3D, l: Dictionary) -> void:
	forme()
	var k := 0
	for t in l.tende:
		var dove := Vector3(float(t.x), 0, float(t.z))
		var giro := float(t.rot)
		Scolpiti.crea("bivacco_tenda_" + "abc"[k % 3], n, dove, giro, 1.0, {}, 210.0)
		Scolpiti.crea("fuoco_fagotto", n, dove + Vector3(0.85, 0, -0.4).rotated(Vector3.UP, giro), giro + 2.0, 0.95, {}, 60.0)
		k += 1
	# il carro volta la coda al fuoco: si vedono le strade di scorta, e la ruota fiorita
	var carro := Scolpiti.crea("bivacco_carro", n, Vector3(float(l.carro.x), 0, float(l.carro.z)), float(l.carro.rot) + PI, 1.0, {}, 220.0)
	Luoghi._posatoio(n, carro.transform * (Scolpiti.punti("bivacco_carro", "nido")[0] + Vector3(-0.5, 0.0, 0.0)))
	Luoghi._petali(n, carro.transform * Vector3(-1.1, 2.0, -1.2), Color(0.58, 0.14, 0.10))
	var strada := Strada.new()
	strada.name = "Strada"
	strada.position = Vector3(0, 0.004, 4.6)
	n.add_child(strada)
	_ingresso(n)
	Scolpiti.crea("bivacco_cartelli_palo", n, CARTELLI, 0.4, 1.0, {}, 120.0)
	for i in range(3):
		Scolpiti.crea("bivacco_cartelli_" + "abc"[i], n, CARTELLI, 0.4 + i * 0.3, 1.0, {}, 150.0).set_instance_shader_parameter(&"gira", [0.34, -0.26, 0.19][i])          # il vento li volta, ognuno a modo suo
	# attorno al fuoco: la pentola che è uno scudo, i sedili, i panni sulla rastrelliera
	Scolpiti.crea("bivacco_pentola", n, PENTOLA, 0.5, 1.0, {}, 130.0)
	FUOCO.vapore(n, PENTOLA + Scolpiti.punti("bivacco_pentola", "fumo")[0], 1.7)
	Luoghi._luce_notte(n, PENTOLA + Vector3(0, 0.40, 0), Color(1.0, 0.66, 0.40), 1.3, 3.6)
	Scolpiti.crea("bivacco_panni", n, Vector3(6.4, 0, 3.6), atan2(6.4, 3.6), 1.0, {}, 130.0)
	for q: Vector3 in [Vector3(-3.4, 0, -2.2), Vector3(0.2, 0, 3.9)]:
		FUOCO._panca(n, q)
	Scolpiti.crea("fuoco_tazza", n, Vector3(-2.9, 0, -2.75), 0.8, 1.0, {}, 40.0)
	Scolpiti.crea("fuoco_cuccuma", n, Vector3(0.9, 0, -1.55), 0.4, 1.0, {}, 70.0)
	# i cavalli di frisia, dal lato da cui arrivano le bestie
	var barriere: Array[Transform3D] = []
	for b in l.barriere:
		barriere.append(Transform3D(Basis(Vector3.UP, float(b.rot)), Vector3(float(b.x), Luoghi._quota(l, float(b.x), float(b.z)), float(b.z))))
	Scolpiti.tante("bivacco_frisia", n, barriere, {}, 150.0)
	# la roba di chi doveva ripartire l'indomani
	Scolpiti.crea("cassa", n, Vector3(5.2, 0, -7.6), 0.4, 1.0, {}, 100.0)
	Scolpiti.crea("cassa", n, Vector3(5.32, 0.62, -7.5), 1.1, 0.72, {}, 100.0)
	Scolpiti.crea("botte", n, Vector3(-4.6, 0, -8.6), 0.7, 1.0, {}, 100.0)
	Scolpiti.crea("ceppo", n, Vector3(5.0, 0, 0.5), 1.2, 0.85, {}, 90.0)
	var asta := Vector3(-3.2, Luoghi._quota(l, -3.2, -11.2), -11.2)
	Scolpiti.crea("bivacco_stendardo", n, asta, 0.35, 1.0, {}, 260.0)
	Luoghi._posatoio(n, asta + Scolpiti.punti("bivacco_stendardo", "cima")[0])


## I due pali, la corda con le scarpe di chi si è fermato, gli elmi capovolti con la candela dentro.
static func _ingresso(n: Node3D) -> void:
	for lato in [-1.0, 1.0]:
		var p := Scolpiti.crea("bivacco_palo", n, Vector3(lato * 3.6, 0, INGRESSO), 0.0 if lato > 0.0 else PI, 1.0, {}, 170.0)
		var e := Scolpiti.crea("bivacco_elmo", p, Scolpiti.punti("bivacco_palo", "gancio")[0], lato, 1.0, {}, 150.0)
		e.dondola = 0.05
		e.set_process(true)
		Edifici.luce_notte(Vector3(0, -0.30, 0), LUME, 1.9, 8.0, e)
		n.add_child(Edifici.falene(p.transform * (Scolpiti.punti("bivacco_palo", "gancio")[0] + Vector3(0, -0.4, 0))))
	var filo := Scolpiti.crea("bivacco_filo", n, Vector3(0, ALTA, INGRESSO), 0.0, 1.0, {}, 120.0)
	filo.set_instance_shader_parameter(&"dondola", 1.0)
	filo.extra_cull_margin = 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 158
	var dove: Array[Array] = [[], [], []]
	var perni: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var k := 0
	for q in Scolpiti.punti("bivacco_filo", "appese"):
		var quale := 2 if k % 7 == 3 else (k * 5) % 3 % 2        # quelle di un bambino sono poche
		dove[quale].append(Transform3D(Basis(Vector3.UP, PI * 0.5 + rng.randf_range(-0.7, 0.7)).scaled(Vector3.ONE * rng.randf_range(0.92, 1.12)), Vector3(0, ALTA, INGRESSO) + q))
		perni[quale].append(-q.y)
		k += 1
	for i in range(3):
		var t: Array[Transform3D] = []
		t.assign(dove[i])
		Scolpiti.appese("bivacco_scarpe_" + "abc"[i], n, t, perni[i], 90.0)


## La strada arrotolata accanto al fuoco. Quando arriva qualcuno si srotola fino all'ingresso, prima piano poi di corsa, coi sassi che battono; quando il Bivacco resta solo si riavvolge.
class Strada extends Node3D:
	const LUNGA := 7.4                                      # LUNGA in luogo_bivacco.py e `strada_lunga` in borgo.gdshader
	var _m: Scolpiti
	var _polvere: GPUParticles3D
	var _resta := LUNGA                                     # quanti metri sono ancora arrotolati
	var _corre := 0.0
	var _aperta := false

	func _ready() -> void:
		if Tenebra.chi == Vector3.INF:
			_resta = LUNGA * 0.45                           # nel banco non arriva nessuno: resta a metà, così si vede com'è fatta
		_m = Scolpiti.crea("bivacco_strada", self, Vector3.ZERO, 0.0, 1.0, {}, 150.0)
		_m.extra_cull_margin = 1.2
		_m.set_instance_shader_parameter(&"rotolo", _resta)
		_polvere = TEMPIO.polvere(self, Vector3(0, 0.12, 0), Vector3(1.0, 0.05, 0.12), 16, 1.6, 0.50, -0.15)

	func _process(dt: float) -> void:
		if Tenebra.chi == Vector3.INF:
			return
		var qui := to_local(Tenebra.chi) - Vector3(0, 0, 3.0)
		var lontano := Vector2(qui.x, qui.z).length()
		if lontano > 90.0:
			return
		if _aperta != (lontano < (26.0 if _aperta else 16.5)):
			_aperta = not _aperta
			_corre = 0.0
			Suoni.qui("terra", to_global(Vector3(0, 0.4, LUNGA - _resta)), -8.0, 0.75)
		var fine := 0.0 if _aperta else LUNGA
		if _resta == fine:
			return
		_corre = move_toward(_corre, 4.6 if _aperta else 2.2, dt * 3.2)
		var prima := _resta
		_resta = move_toward(_resta, fine, _corre * dt)
		_m.set_instance_shader_parameter(&"rotolo", _resta)
		_polvere.position.z = LUNGA - _resta
		if int(prima * 1.8) != int(_resta * 1.8):          # ogni due file di pietre
			Suoni.qui("su_pietra", to_global(Vector3(0, 0.2, LUNGA - _resta)), -10.0, randf_range(0.62, 0.80))
		if int(prima * 0.7) != int(_resta * 0.7):
			_polvere.restart()
		if _resta == fine:
			_polvere.restart()
			Suoni.qui("roccia", to_global(Vector3(0, 0.2, LUNGA - _resta)), -9.0, 0.9)
