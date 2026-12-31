extends RefCounted
## Il Santuario delle Cento Campanelle, scolpito (Blocco 36; tools/effetti/luogo_santuario.py e luogo_suonatori.py). Si sale passando sotto sette campane, ognuna appesa a due corna laccate: in basso la più piccola
## e acuta, in cima la più grande e grave. Lassù quattro suonatori di pietra hanno posato gli strumenti per reggere sulle spalle una campana grande quanto una casa, che si è spaccata; sotto di lei c'è la cassa
## delle offerte. L'Albero Bianco è un albero da ogni parte: solo da lì sotto, guardando fuori, è una donna di spalle con le braccia alzate.
## Quello che risponde: ogni campana suona quando ci si passa sotto (`Campana`), e a ogni nota i fiori dell'Albero fanno un poco più luce; chi le fa suonare tutte e sette senza fermarsi sente rispondere quella
## grande, che non dovrebbe più poterlo fare (`Coro`).

const ROSA := Color(0.86, 0.80, 0.70)                # i petali che cadono: avorio (rosa confetto era di un altro gioco)
const CARICO := 2.62                            # a quest'altezza sta la bocca della campana grande (tools/effetti/luogo_suonatori.py)
const MEZZO := Vector3(0, 0, -4.9)              # il mezzo della campana, dei cerchi del lastricato, delle offerte
const NODO := [4.05, 0.33]                      # a che altezza si incrociano le corna del primo portale, e quanto cresce a ogni portale
const CAMPATA := 5.6                            # quanto è lungo nel file il filo delle campanelle
const FILO := 3.10                              # a che altezza è legato ai pali
const SUONATORI: Array[String] = ["ride", "dorme", "piange", "conta"]          # davanti a destra, dietro a destra, dietro a sinistra, davanti a sinistra

const BORGO := preload("res://shader/borgo.gdshader")
const TEMPIO := preload("res://script/luogo_tempio.gd")          # la polvere che cade
const MATERIE := {
	"santuario": {"shader": BORGO, "selce_0": Color(0.640, 0.625, 0.570), "selce_1": Color(0.545, 0.560, 0.565), "selce_2": Color(0.545, 0.490, 0.440), "selce_3": Color(0.330, 0.315, 0.320), "selce_4": Color(0.290, 0.470, 0.420),
		"giunto": Color(0.225, 0.250, 0.130), "brace_selciato": 0.0, "stoffa_2": Color(0.52, 0.47, 0.38), "muschio": 0.8},
	"santuario_corna": {"shader": BORGO, "tavola_vecchia": Color(0.40, 0.345, 0.265), "lacca": Color(0.46, 0.070, 0.066), "stoffa_2": Color(0.52, 0.47, 0.38)},
	"santuario_fiore": {"shader": BORGO, "stoffa_0": Color(0.50, 0.10, 0.08), "stoffa_2": Color(0.62, 0.57, 0.48), "stoffa_3": Color(0.36, 0.33, 0.38), "stoffa_4": Color(0.25, 0.17, 0.25)},
	# la pietra dei suonatori; la stoffa legata (cercine, fascia, paraorecchi) è vera, rifatta ogni anno
	"suonatori": {"colore": Color(0.515, 0.490, 0.465), "rupe": Color(0.350, 0.335, 0.325), "altro": Color(0.50, 0.105, 0.085), "altro_metallo": 0.0, "altro_ruvido": 0.92, "muschio": 0.62, "colature": 0.85, "crepe": 0.30, "grana": 1.0, "licheni": 0.85},
	"suonatori_pietra": {"colore": Color(0.500, 0.480, 0.455), "rupe": Color(0.350, 0.335, 0.325), "muschio": 0.55, "colature": 0.35, "crepe": 0.25, "grana": 1.0, "licheni": 0.85},
	"suonatori_bronzo": {"colore": Color(0.52, 0.355, 0.175), "rupe": Color(0.35, 0.335, 0.325), "altro": Color(0.86, 0.60, 0.30), "altro_metallo": 0.9, "altro_ruvido": 0.30, "metallo": 1.0, "verderame": 0.80, "muschio": 0.0, "colature": 0.55, "crepe": 0.0, "grana": 0.3},
	"suonatori_albero": {"colore": Color(0.56, 0.525, 0.470), "rupe": Color(0.215, 0.185, 0.175), "muschio": 0.22, "colature": 0.10, "crepe": 0.0, "grana": 0.45, "licheni": 0.30, "luna": 0.12},
	"suonatori_fiori": {"colore": Color(0.68, 0.625, 0.535), "altro": Color(0.58, 0.115, 0.075), "altro_metallo": 0.0, "altro_ruvido": 0.8, "altro_luce": Color(1.0, 0.42, 0.16), "forza_luce": 1.0, "luce_giorno": 0.04, "muschio": 0.0, "colature": 0.0, "crepe": 0.0, "luna": 0.16},
	"suonatori_lume": {"colore": Color(0.500, 0.480, 0.455), "altro": Color(1.0, 0.80, 0.52), "altro_metallo": 0.0, "altro_ruvido": 0.8, "altro_luce": Color(1.0, 0.66, 0.32), "forza_luce": 3.2, "luce_giorno": 0.10, "muschio": 0.7, "colature": 0.8, "crepe": 0.2, "grana": 1.0, "licheni": 0.85},
}
const DI_LEGNO := {
	"santuario_battaglio": "santuario", "santuario_campanella": "santuario", "santuario_palo": "santuario", "santuario_rondine": "santuario", "santuario_filo": "santuario", "santuario_piazza": "santuario",
	"santuario_incensiere": "santuario", "santuario_cassa": "santuario", "santuario_campanula": "santuario_fiore",
}
const DI_PIETRA := {
	"suonatore_ride": "suonatori", "suonatore_conta": "suonatori", "suonatore_dorme": "suonatori", "suonatore_piange": "suonatori", "suonatori_campana": "suonatori_bronzo", "suonatori_scheggia": "suonatori_bronzo",
	"suonatori_albero": "suonatori_albero", "suonatori_grappolo_a": "suonatori_fiori", "suonatori_grappolo_b": "suonatori_fiori", "suonatori_grappolo_c": "suonatori_fiori", "suonatori_lanterna": "suonatori_lume",
	"suonatori_gradino_a": "suonatori_pietra", "suonatori_gradino_b": "suonatori_pietra", "suonatori_gradino_c": "suonatori_pietra", "suonatori_gradino_d": "suonatori_pietra",
	"suonatori_cordolo_a": "suonatori_pietra", "suonatori_cordolo_b": "suonatori_pietra", "suonatori_cordolo_c": "suonatori_pietra",
}


static func forme() -> void:
	var di_che := DI_LEGNO.duplicate()
	for i in range(7):
		di_che["santuario_portale_%d" % i] = "santuario_corna"
		di_che["santuario_campana_%d" % i] = "santuario"
	Scolpiti.unisci("luogo_santuario", di_che, MATERIE)
	Scolpiti.unisci("luogo_suonatori", DI_PIETRA, MATERIE)


static func costruisci(n: Node3D, _s: Node3D, l: Dictionary) -> void:
	forme()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3107
	var coro := Coro.new()
	coro.name = "Coro"
	coro.position = MEZZO
	n.add_child(coro)
	_scala(n, l, rng)
	_portali(n, l, coro)
	_terrazza(n, l, rng)
	_campana_grande(n, coro)
	_albero(n, Vector3(float(l.albero.x), 0, float(l.albero.z)), rng, coro)
	_fili(n, l)
	_incenso(n, Vector3(5.2, 0, 1.2))
	Luoghi._nebbia(n, Vector3(0, 0.9, 4), Vector3(34, 4.0, 44), 0.022, Color(0.80, 0.78, 0.92))


# ------------------------------------------------------------------ la scala e i portali
## Gradini di pietra consumati in mezzo; ogni tanto uno ha le note di una canzone incise nell'alzata.
static func _scala(n: Node3D, l: Dictionary, rng: RandomNumberGenerator) -> void:
	var quali: Array[Array] = [[], [], [], []]
	var z := 10.2
	var k := 0
	while z < 41.0:
		var quale := 2 if k % 9 == 4 else (1 if k % 13 == 7 else (0 if k % 2 == 0 else 3))
		var sinistra := Luoghi._quota(l, -1.6, z)                       # il fianco scende anche di traverso (mezzo metro da un capo all'altro): ogni gradino si è adagiato col terreno
		var destra := Luoghi._quota(l, 1.6, z)
		var b := Basis(Vector3.BACK, atan2(destra - sinistra, 3.2) + rng.randf_range(-0.012, 0.012)) * Basis(Vector3.UP, rng.randf_range(-0.022, 0.022) + (PI if quale != 2 and rng.randf() < 0.3 else 0.0))
		quali[quale].append(Transform3D(b, Vector3(rng.randf_range(-0.05, 0.05), (sinistra + destra) * 0.5 + 0.09 + rng.randf_range(-0.012, 0.012), z)))
		z += 0.62
		k += 1
	for i in range(4):
		_tante("suonatori_gradino_" + "abcd"[i], n, quali[i], 130.0)


static func _tante(nome: String, n: Node3D, dove: Array, vista: float) -> MultiMeshInstance3D:
	var t: Array[Transform3D] = []
	t.assign(dove)
	return null if t.is_empty() else Scolpiti.tante(nome, n, t, {}, vista)


static func bocca(i: int) -> float:
	return 0.155 * pow(0.62 / 0.155, i / 6.0)


static func _portali(n: Node3D, l: Dictionary, coro: Coro) -> void:
	var quanti := (l.portali as Array).size()
	for k in range(quanti):
		var i := quanti - 1 - k                                  # nei dati il primo è quello in cima
		var z := float(l.portali[k])
		var y := minf(Luoghi._quota(l, -1.95, z), Luoghi._quota(l, 1.95, z))
		var p := Scolpiti.crea("santuario_portale_%d" % i, n, Vector3(0, y, z), 0.05 * sin(k * 2.3), 1.0, {}, 230.0)
		p.rotation.z = 0.018 * sin(k * 1.7 + 0.6)
		var gancio := Scolpiti.punti("santuario_portale_%d" % i, "campana")[0]
		var c := Campana.new()
		c.quale = i
		c.raggio = bocca(i)
		c.coro = coro
		c.position = gancio
		p.add_child(c)
		if k % 3 == 1:
			Luoghi._posatoio(n, Vector3(0.95, y + NODO[0] + NODO[1] * i + 0.86, z))


# ------------------------------------------------------------------ la terrazza
static func _terrazza(n: Node3D, l: Dictionary, rng: RandomNumberGenerator) -> void:
	Scolpiti.crea("santuario_piazza", n, Vector3(0, 0.012, 0), 0.0, 1.0, {}, 170.0)
	var sassi: Array[Array] = [[], [], []]
	for k in range(44):
		var a := TAU * k / 44.0 + rng.randf_range(-0.02, 0.02)
		if absf(sin(a)) < 0.24 and cos(a) > 0.0:
			continue                                             # il varco della scala
		var r := 10.25 + rng.randf_range(-0.08, 0.12)
		sassi[k % 3].append(Transform3D(Basis(Vector3.UP, a + rng.randf_range(-0.08, 0.08) + (PI if k % 2 == 0 else 0.0)).scaled(Vector3.ONE * rng.randf_range(0.95, 1.25)), Vector3(sin(a) * r, Luoghi._quota(l, sin(a) * r, cos(a) * r) + 0.02, cos(a) * r)))
	for i in range(3):
		_tante("suonatori_cordolo_" + "abc"[i], n, sassi[i], 130.0)
	for lato in [-1.0, 1.0]:
		var dove := Vector3(lato * 3.4, 0, 9.6)
		Scolpiti.crea("suonatori_lanterna", n, dove, 0.0 if lato > 0.0 else 1.1, 1.0, {}, 150.0)
		if lato > 0.0:
			Luoghi._luce_notte(n, dove + Vector3(-0.5, 1.9, 0.2), Color(1.0, 0.76, 0.48), 1.5, 7.5)
			n.add_child(Edifici.falene(dove + Vector3(0, 1.9, 0)))
	# i fiori a campana, che attorno sono cresciuti da soli
	var fiori: Array[Transform3D] = []
	for k in range(40):
		var a := TAU * k / 40.0 + rng.randf_range(-0.10, 0.10)
		if (absf(sin(a)) < 0.30 and cos(a) > 0.0) or k % 5 == 2:
			continue
		var r := rng.randf_range(10.7, 12.6)
		var q := Vector3(sin(a) * r, 0, cos(a) * r)
		fiori.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.35)), Vector3(q.x, Luoghi._quota(l, q.x, q.z) - 0.02, q.z)))
	for v: Vector2 in [Vector2(-7.4, 1.0), Vector2(-7.2, 4.4), Vector2(-4.3, 4.6), Vector2(2.5, 11.4), Vector2(-2.6, 12.0), Vector2(4.1, 2.3)]:
		fiori.append(Transform3D(Basis(Vector3.UP, v.x * 3.0).scaled(Vector3.ONE * 1.05), Vector3(v.x, Luoghi._quota(l, v.x, v.y), v.y)))
	Scolpiti.tante("santuario_campanula", n, fiori, {}, 70.0)


# ------------------------------------------------------------------ la campana grande e chi la regge
static func _campana_grande(n: Node3D, coro: Coro) -> void:
	var c := Scolpiti.crea("suonatori_campana", n, MEZZO + Vector3(0, CARICO, 0), -PI / 2.0 + 0.50, 1.0, {}, 300.0)          # lo squarcio guarda la scala, un poco a destra
	for q in Scolpiti.punti("suonatori_campana"):
		Luoghi._posatoio(n, c.transform * q)
	for i in range(4):
		var a := PI / 4.0 + i * PI / 2.0
		var dove := MEZZO + Vector3(sin(a), 0, cos(a)) * 3.0
		Scolpiti.crea("suonatore_" + SUONATORI[i], n, dove, a, 1.0, {}, 220.0)
		coro.polveri.append(TEMPIO.polvere(n, dove + Vector3(0, CARICO, 0), Vector3(0.6, 0.05, 0.6), 12, 2.4, 0.45, 1.4))
	Scolpiti.crea("suonatori_scheggia", n, Vector3(5.9, 0, -4.4), 0.5, 1.0, {}, 120.0)
	# sopra la cassa delle offerte, che è una figura con cui si parla (`Fuoco.cassa_offerte`): il suo lume, e il battaglio che da lassù non batte più
	var b := Scolpiti.crea("santuario_battaglio", n, MEZZO + Vector3(0, CARICO + 4.35, 0), 0.4, Vector3.ONE * 1.42, {}, 90.0)
	b.dondola = 0.035
	b.set_process(true)
	Luoghi._luce_notte(n, MEZZO + Vector3(0, 1.75, 0.2), Color(1.0, 0.74, 0.44), 2.4, 8.5)
	coro.lama = OmniLight3D.new()                                # la luce che esce dallo squarcio quando risponde
	coro.lama.light_color = Color(1.0, 0.86, 0.68)
	coro.lama.omni_range = 9.0
	coro.lama.visible = false
	coro.lama.position = Vector3(1.4, CARICO + 1.5, 2.6)
	coro.add_child(coro.lama)


# ------------------------------------------------------------------ l'Albero Bianco
static func _albero(n: Node3D, dove: Vector3, rng: RandomNumberGenerator, coro: Coro) -> void:
	var verso := MEZZO - dove
	var a := Scolpiti.crea("suonatori_albero", n, dove, atan2(verso.x, verso.z), 1.0, {}, 260.0)          # la schiena alla cassa delle offerte
	for q in Scolpiti.punti("suonatori_albero"):
		Luoghi._posatoio(n, a.transform * q)
	var quali: Array[Array] = [[], [], []]
	var k := 0
	for q in Scolpiti.punti("suonatori_albero", "fiamme"):
		quali[k % 3].append(a.transform * Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.85, 1.25)), q))
		k += 1
	for i in range(3):
		_tante("suonatori_grappolo_" + "abc"[i], n, quali[i], 240.0)
	coro.fiori = Scolpiti.materia("suonatori_grappolo_a")
	coro.petali = _petali(n, dove + Vector3(0, 5.4, 0))
	Luoghi._petali(n, dove + Vector3(0, 6.0, 0), ROSA)
	Luoghi._luce_notte(n, dove + Vector3(0.6, 4.4, -0.8), Color(1.0, 0.72, 0.46), 1.5, 12.0)


## La pioggia di petali di quando risponde la campana grande.
static func _petali(n: Node3D, dove: Vector3) -> GPUParticles3D:
	Luoghi._petali(n, dove, ROSA)
	var p := n.get_child(n.get_child_count() - 1) as GPUParticles3D
	p.amount = 150
	p.preprocess = 0.0
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.5
	return p


# ------------------------------------------------------------------ i pali, le rondini, il filo con le campanelle
static func _fili(n: Node3D, l: Dictionary) -> void:
	var pali: Array = l.pali
	var ritti: Array[Transform3D] = []
	var ali: Array[Transform3D] = []
	var campanelle: Array[Transform3D] = []
	var perni := PackedFloat32Array()
	var perno := Scolpiti.punti("santuario_palo", "rondine")[0]
	for i in range(pali.size()):
		var a := Vector3(float(pali[i].x), 0, float(pali[i].z))
		ritti.append(Transform3D(Basis(Vector3.UP, i * 1.9), a))
		ali.append(Transform3D(Basis(Vector3.UP, PI * 0.80), a + perno))          # tutte voltate dalla stessa parte: è il vento che le gira insieme
		if i == pali.size() - 1:
			break                                                 # fra l'ultimo e il primo c'è il varco della scala
		var b := Vector3(float(pali[i + 1].x), 0, float(pali[i + 1].z))
		var lungo := a.distance_to(b)
		var stira := Vector3(lungo / CAMPATA, 1.0, 1.0)
		var teso := Transform3D(Basis(Vector3.UP, atan2(-(b - a).z, (b - a).x)), (a + b) * 0.5 + Vector3(0, FILO, 0))
		var f := Scolpiti.crea("santuario_filo", n, teso.origin, teso.basis.get_euler().y, stira, {}, 100.0)
		f.set_instance_shader_parameter(&"dondola", 1.0)
		f.extra_cull_margin = 0.5
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for q in Scolpiti.punti("santuario_filo", "appese"):
			campanelle.append(teso * Transform3D(Basis(), q * stira))
			perni.append(-q.y)                                    # dondolano col filo perché sanno a che altezza sta
	Scolpiti.tante("santuario_palo", n, ritti, {}, 130.0)
	var r := Scolpiti.tante("santuario_rondine", n, ali, {}, 130.0)
	r.set_instance_shader_parameter(&"gira", 1.0)
	r.extra_cull_margin = 0.6
	Scolpiti.appese("santuario_campanella", n, campanelle, perni, 80.0)


static func _incenso(n: Node3D, dove: Vector3) -> void:
	Scolpiti.crea("santuario_incensiere", n, dove, 0.5, 1.0, {}, 100.0)
	for k in [0, 4]:
		var punte := Scolpiti.punti("santuario_incensiere", "punte")
		var f := Fuoco._fumo(0.26)
		f.amount = 7
		f.position = dove + punte[k].rotated(Vector3.UP, 0.5)
		n.add_child(f)


# ------------------------------------------------------------------ ciò che si muove
## Una delle sette. Sta appesa al nodo delle corna e il vento la muove appena; quando chi gioca ci passa sotto dà un colpo, dondola e suona: più è grande, più è lenta e grave.
class Campana extends Node3D:
	var quale := 0                    # da valle: 0 la più piccola
	var raggio := 0.3                 # della bocca
	var coro: Coro
	var _batte: Node3D
	var _t := 99.0
	var _sotto := false
	var _fase := 0.0
	var _lenta := 3.0

	func _ready() -> void:
		Scolpiti.crea("santuario_campana_%d" % quale, self, Vector3.ZERO, quale * 0.7, raggio, {}, 190.0)
		_batte = Node3D.new()
		add_child(_batte)
		var b := Scolpiti.crea("santuario_battaglio", _batte, Vector3.ZERO, 0.0, raggio, {}, 120.0)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_fase = quale * 1.37
		_lenta = sqrt(9.8 / (1.35 * raggio + 0.25))

	func _process(dt: float) -> void:
		var d := Tenebra.chi - global_position
		if d.x * d.x + d.z * d.z > 3600.0:
			return
		_t += dt
		var ora := Time.get_ticks_msec() * 0.001 + _fase
		var colpo := 0.30 * exp(-_t * 0.75) * sin(_t * _lenta)
		rotation.x = 0.020 * sin(ora * _lenta * 0.42) + colpo
		rotation.z = 0.016 * sin(ora * _lenta * 0.35 + 1.0) + 0.25 * colpo
		_batte.rotation.x = 0.05 * sin(ora * _lenta * 0.55 + 0.7) - 1.5 * 0.30 * exp(-_t * 0.55) * sin(_t * _lenta * 1.13 + 0.35)
		var sotto := absf(d.z) < 0.9 and absf(d.x) < 1.9 and d.y > -8.0 and d.y < 0.5
		if sotto and not _sotto and _t > 2.0:
			_t = 0.0
			Suoni.qui("campana", global_position, -11.0 + quale * 0.9, 1.75 * pow(0.62, quale / 2.4))
			coro.nota(quale)
		_sotto = sotto


## L'Albero ascolta: a ogni nota i suoi fiori fanno più luce, e piano se ne dimenticano. Alla settima di fila risponde la campana spaccata: un colpo solo, bassissimo, la polvere cade dalle spalle di chi la regge,
## dallo squarcio esce una luce e l'Albero lascia andare i petali.
class Coro extends Node3D:
	const TEMPO := 75.0               # entro quanto vanno suonate tutte
	var fiori: ShaderMaterial
	var petali: GPUParticles3D
	var polveri: Array[GPUParticles3D] = []
	var lama: OmniLight3D
	var _note := {}                   # quale campana, e quando
	var _acceso := 0.0
	var _verso := 0.0
	var _risposta := 99.0
	var _tace := 0.0

	func nota(quale: int) -> void:
		var ora := Time.get_ticks_msec() * 0.001
		_note[quale] = ora
		var vive := 0
		for k in _note:
			if ora - float(_note[k]) < TEMPO:
				vive += 1
		_verso = vive / 7.0
		if vive == 7 and ora > _tace:
			_tace = ora + 40.0
			_note.clear()
			_risposta = -0.9              # il tempo di arrivare in cima
			set_process(true)

	func _process(dt: float) -> void:
		var prima := _risposta
		_risposta += dt
		if prima < 0.0 and _risposta >= 0.0:
			Suoni.qui("campana", global_position + Vector3(0, 4, 0), 3.0, 0.34, 2)
			Suoni.qui("scossa", global_position, -12.0, 0.7)
			petali.restart()
			for p in polveri:
				p.restart()
		_verso = maxf(0.0, _verso - dt / TEMPO)
		_acceso = lerpf(_acceso, maxf(_verso, exp(-maxf(_risposta, 0.0) * 0.16) * 1.35 if _risposta >= 0.0 and _risposta < 30.0 else 0.0), 1.0 - exp(-dt * 2.5))
		if fiori != null:
			fiori.set_shader_parameter("forza_luce", 0.80 + 2.6 * _acceso)
		if lama != null:
			var f := (exp(-_risposta * 0.30) if _risposta >= 0.0 and _risposta < 16.0 else 0.0) * (0.35 + 0.65 * Tenebra.buio)
			lama.visible = f > 0.01
			lama.light_energy = 4.5 * f
