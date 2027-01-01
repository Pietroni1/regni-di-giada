extends RefCounted
## La Torre del Guardiano Muto, scolpita (Blocco 36; tools/effetti/luogo_torre.py). Da lontano, fra i pini, è una torre mozza coi merli in cima. Da vicino la torre è lui: un guerriero di pietra sepolto fino alle
## spalle. La bocca era spalancata, e gliel'hanno murata coi mattoni. In cima ci è cresciuto un pino, e le radici gli scendono sulla fronte come capelli.
## Quello che risponde: dietro la celata qualcuno va avanti e indietro con un lume, e quando si avvicina chi gioca passa da una feritoia all'altra per seguirlo (`Lume`); la cesta che pende dalla feritoia, lui la
## tira su in fretta (`Cesta`); e ogni tanto il guardiano ci riprova, a parlare: un brontolio, e dai mattoni cade la polvere (`Fiato`).

const TEMPIO := preload("res://script/luogo_tempio.gd")          # la polvere che cade
const PIETRA := {"si_apre": 15.0, "colore": Color(0.485, 0.462, 0.435), "rupe": Color(0.205, 0.145, 0.105), "altro": Color(0.52, 0.255, 0.175), "altro_metallo": 0.0, "altro_ruvido": 0.92,
	"muschio": 0.62, "colature": 0.95, "crepe": 0.30, "grana": 1.0, "licheni": 0.9}
const MATERIE := {
	"torre": PIETRA,
	"torre_porta": {"si_apre": 15.0, "colore": Color(0.300, 0.285, 0.265), "rupe": Color(0.255, 0.175, 0.115), "altro": Color(0.200, 0.185, 0.175), "altro_metallo": 0.55, "altro_ruvido": 0.62, "muschio": 0.18, "colature": 0.5, "crepe": 0.0, "grana": 0.6},
	"torre_spalla": {"si_apre": 11.0, "colore": Color(0.470, 0.448, 0.422), "rupe": Color(0.175, 0.215, 0.085), "altro": Color(0.52, 0.255, 0.175), "muschio": 0.95, "colature": 0.8, "crepe": 0.2, "grana": 1.0, "licheni": 0.9},
	"torre_cesta": {"si_apre": 14.0, "colore": Color(0.52, 0.37, 0.18), "rupe": Color(0.58, 0.36, 0.16), "altro": Color(0.66, 0.10, 0.07), "altro_metallo": 0.0, "altro_ruvido": 0.35, "muschio": 0.0, "colature": 0.0, "crepe": 0.0, "grana": 0.3},
}
const DI_CHE := {"torre_testa": "torre", "torre_bocca": "torre", "torre_porta": "torre_porta", "torre_corno": "torre", "torre_merlo": "torre", "torre_spalla": "torre_spalla", "torre_cesta": "torre_cesta", "torre_corda": "torre_cesta"}
const FERITOIA := Vector3(1.10, 6.92, 2.98)     # il davanzale di quella da cui cala la cesta


static func forme() -> void:
	Scolpiti.unisci("luogo_torre", DI_CHE, MATERIE)


static func costruisci(n: Node3D, _s: Node3D, _l: Dictionary) -> void:
	forme()
	Fuoco.forme()
	Scolpiti.crea("torre_testa", n, Vector3.ZERO, 0.0, 1.0, {}, 340.0)
	Scolpiti.crea("torre_bocca", n, Vector3.ZERO, 0.0, 1.0, {}, 230.0)          # i mattoni e la porta: stesse coordinate della testa, a passo fine
	Scolpiti.crea("torre_porta", n, Vector3.ZERO, 0.0, 1.0, {}, 130.0)
	for p in Scolpiti.punti("torre_testa"):
		Luoghi._posatoio(n, p)
	_pino(n, Vector3(-0.35, 9.15, -0.55), 0.55, 0.9)
	# le spalle: una esce dalla collina con lo spallaccio, dell'altra si vede appena il dorso
	Scolpiti.crea("torre_spalla", n, Vector3(-5.2, 0, -1.0), 0.10, 1.0, {}, 200.0)
	Scolpiti.crea("torre_spalla", n, Vector3(5.5, -0.85, -1.9), -0.18, Vector3(-0.95, 0.95, 0.95), {}, 160.0)
	# il corno che manca, dove è rotolato, e un merlo venuto giù
	Scolpiti.crea("torre_corno", n, Vector3(3.25, 0, 3.75), -2.28, 1.18, {}, 150.0)
	Scolpiti.crea("torre_merlo", n, Vector3(-4.2, 0, 3.4), 0.7, 1.0, {}, 140.0)
	# chi abita lassù scende di rado: accanto alla porta la panca, la tazza, la lanterna spenta
	Scolpiti.crea("fuoco_panca", n, Vector3(-2.35, 0, 3.35), 0.72, 0.8, {}, 80.0)
	Scolpiti.crea("fuoco_tazza", n, Vector3(-2.05, 0.43, 3.45), 0.4, 1.0, {}, 40.0)
	var lume := Lume.new()
	n.add_child(lume)
	var cesta := Cesta.new()
	cesta.position = FERITOIA
	n.add_child(cesta)
	var fiato := Fiato.new()
	fiato.position = Vector3(0, 4.0, 2.75)
	n.add_child(fiato)
	Luoghi._nebbia(n, Vector3(0, 0.8, 2), Vector3(26, 3.2, 26), 0.030, Color(0.62, 0.61, 0.56))
	Luoghi._luce_notte(n, Vector3(-3.4, 1.4, 6.6), Color(0.84, 0.82, 0.74), 1.7, 11.0)          # un filo di luna sul volto, dal basso: di notte la faccia si deve leggere


## Il pino cresciuto fra i merli (gli stessi modelli delle mappe lontane).
static func _pino(n: Node3D, dove: Vector3, misura: float, giro: float) -> void:
	TerraLontana._carica_forme()
	var scorza := ShaderMaterial.new()
	scorza.shader = preload("res://shader/corteccia.gdshader")
	var aghi := ShaderMaterial.new()
	aghi.shader = preload("res://shader/chioma.gdshader")
	for parte in [["pino_tronco", scorza], ["pino_chioma", aghi]]:
		var mi := MeshInstance3D.new()
		mi.mesh = TerraLontana._forme.get(parte[0])
		mi.material_override = parte[1]
		mi.position = dove
		mi.rotation = Vector3(-0.10, giro, 0.12)
		mi.scale = Vector3.ONE * misura
		n.add_child(mi)


## Chi abita la testa cammina con un lume dietro la celata. Se c'è qualcuno sotto lo segue: la luce passa alla feritoia da cui lo si vede. Se non c'è nessuno fa la ronda: va, si ferma, torna.
class Lume extends Node3D:
	const RAGGIO := 2.45
	const ALTO := 7.35
	const FINESTRA := 0.42                      # a quest'angolo si sta proprio davanti a una feritoia
	var _a := 0.42
	var _verso := 1.0
	var _ferma := 0.0
	var _passi := 0.0

	func _ready() -> void:
		var palla := MeshInstance3D.new()
		var m := SphereMesh.new()
		m.radius = 0.11
		m.height = 0.24
		m.radial_segments = 12
		m.rings = 6
		palla.mesh = m
		palla.material_override = Edifici.lume(Color(1.0, 0.72, 0.36), 6.0, 1.4)
		palla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		palla.visibility_range_end = 200.0
		add_child(palla)
		Statue.alone(Color(1.0, 0.55, 0.22), self, Vector3.ZERO, 1.05, 200.0)
		var l := Edifici.luce_notte(Vector3(0, 0.05, 0), Color(1.0, 0.70, 0.40), 3.2, 4.6, self)
		l.distance_fade_begin = 90.0
		_posa()

	func _process(dt: float) -> void:
		var p := (get_parent() as Node3D).global_transform.affine_inverse() * Tenebra.chi if Tenebra.chi.is_finite() else Vector3.INF
		var d := Vector2(p.x, p.z).length()
		if d > 140.0 and is_finite(d):
			return
		var meta := _verso * FINESTRA
		var svelto := 0.22
		if d < 32.0:
			var a := atan2(p.x, p.z)
			if absf(a) > 0.10:
				_verso = signf(a)
			meta = _verso * FINESTRA if absf(a) < 0.6 else _verso * 0.62
			svelto = 0.75
		elif absf(_a - meta) < 0.01:
			_ferma += dt
			if _ferma > 7.0:
				_ferma = 0.0
				_verso = -_verso
		var prima := _a
		_a = move_toward(_a, meta, svelto * dt)
		_passi += absf(_a - prima) * RAGGIO * 5.2
		_posa()

	func _posa() -> void:
		position = Vector3(sin(_a) * RAGGIO, ALTO + 0.045 * absf(sin(_passi)), cos(_a) * RAGGIO)


## La cesta appesa alla feritoia. Quando si avvicina qualcuno, da sopra la tirano su: a bracciate, senza dire niente. La ricalano quando non c'è più.
class Cesta extends Node3D:
	const GIU := 5.55
	const SU := 1.05
	var _lunga := GIU
	var _corda: Scolpiti
	var _cesta: Scolpiti
	var _t := 0.0

	func _ready() -> void:
		_corda = Scolpiti.crea("torre_corda", self, Vector3.ZERO, 0.0, Vector3(1, _lunga, 1), {}, 70.0)
		_cesta = Scolpiti.crea("torre_cesta", self, Vector3(0, -_lunga, 0), 0.4, 1.15, {}, 90.0)

	func _process(dt: float) -> void:
		var d := Tenebra.chi.distance_to(global_position + Vector3(0, -5.5, 0)) if Tenebra.chi.is_finite() else 999.0
		if d > 80.0 and _lunga > GIU - 0.01:
			return
		_t += dt
		var meta := SU if d < 8.5 else (GIU if d > 13.0 else _lunga)
		if meta < _lunga - 0.01:
			_lunga = maxf(meta, _lunga - dt * 3.4 * maxf(0.0, sin(_t * 7.0)))          # una bracciata, un'altra
		else:
			_lunga = minf(meta, _lunga + dt * 0.55)
		var o := 0.035 * sin(_t * 1.9) + 0.02 * sin(_t * 3.1)
		rotation = Vector3(o * 0.5, 0, o * 0.8) * (2.0 / maxf(_lunga, 1.0)) ** 0.5
		_corda.scale.y = _lunga
		_cesta.position.y = -_lunga
		_cesta.rotation.y = 0.4 + 0.5 * sin(_t * 0.6)


## La bocca murata. Se chi gioca resta lì sotto, ogni tanto il guardiano ci riprova: un brontolio dal fondo, e fra i mattoni scende la polvere.
class Fiato extends Node3D:
	var _fra := 9.0
	var _polvere: GPUParticles3D

	func _ready() -> void:
		_polvere = TEMPIO.polvere(self, Vector3(0, -0.35, 0.05), Vector3(0.75, 0.35, 0.08), 26, 3.0, 0.55, 1.2)

	func _process(dt: float) -> void:
		var d := Tenebra.chi - global_position
		if not (d.length_squared() < 400.0):
			return
		_fra -= dt
		if _fra > 0.0:
			return
		_fra = randf_range(26.0, 44.0)
		_polvere.restart()
		Suoni.qui("scossa", global_position, -9.0, 0.55)
		Suoni.qui("roccia", global_position, -15.0, 0.5)
