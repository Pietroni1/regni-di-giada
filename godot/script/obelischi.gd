class_name Obelisco
extends Personaggio
## Gli obelischi (note/mostri.md, «Gli obelischi»): ogni pietra tiene prigioniera una voce. Una gola di pietra aperta da cima a fondo, in fondo un nucleo di cristallo che trema, addosso il
## bavaglio di chi ha provato a zittirla. Le forme le scolpisce tools/effetti/obelischi.py, già tagliate nei pezzi in cui si romperanno; come volano lo dice obelisco_volo.gdshaderinc: qui si
## tiene solo il conto del tempo. A 80, 60, 40 e 20 su cento di vita la pietra chiama i suoi e perde un pezzo; se la si lascia stare si ricompone.
## Aggancio con `Entita`: `stato(frazione di vita)`, `ondata()` quando chiama, `colpito()`, `muori()` / `rialza()`. Il meta «bocca» (Vector3, metri della figura) è il punto della gola da cui
## esce la voce, e chi risponde alla chiamata.

const PEZZI := 24                             # come in obelisco_volo.gdshaderinc

## Come si dipinge ognuno: i parametri di obelisco_guscio.gdshader in «guscio», di obelisco_carte in «carte», di obelisco_cuore in «cuore». In più di che cosa suona quando si rompe (e quanto
## acuto), e di che colore è la polvere.
const PELLI := {
	"obelisco_minore": {"suono": "pietra", "polvere": Color(0.46, 0.43, 0.38), "guscio": {"rotta": Color(0.43, 0.40, 0.355)}},
	"obelisco_abisso": {"suono": "pietra", "polvere": Color(0.31, 0.28, 0.28), "cuore": {"battito": 0.16}, "guscio": {"trama": 2, "pietra": Color(0.150, 0.150, 0.165), "rotta": Color(0.25, 0.24, 0.255), "rupe": Color(0.175, 0.145, 0.13),
		"coccio": Color(0.44, 0.245, 0.155), "altro": Color(0.31, 0.28, 0.26), "altro_metallo": 0.7, "altro_ruvido": 0.5, "ruggine": 0.75, "fune": false, "muschio": 0.2, "licheni": 0.12}},
	"obelisco_canne": {"suono": "pietra", "polvere": Color(0.42, 0.43, 0.34), "carte": {"carta": Color(0.36, 0.32, 0.22), "scritte": 0.0}, "guscio": {"trama": 5, "pietra": Color(0.435, 0.440, 0.335), "rotta": Color(0.46, 0.43, 0.32),
		"rupe": Color(0.25, 0.215, 0.16), "fibre": 1.0, "muschio": 1.25, "licheni": 0.6, "altro": Color(0.46, 0.41, 0.30)}},
	"obelisco_giada_marcia": {"suono": "pietra", "tono": 1.12, "polvere": Color(0.30, 0.34, 0.26), "guscio": {"trama": 1, "pietra": Color(0.10, 0.25, 0.16), "pietra2": Color(0.28, 0.38, 0.20), "venata": 1.0, "rotta": Color(0.30, 0.38, 0.24), "rupe": Color(0.22, 0.20, 0.14),
		"lucida": 1.0, "traluce": 0.45, "coccio": Color(0.52, 0.43, 0.28), "altro": Color(0.80, 0.55, 0.18), "altro_metallo": 0.9, "altro_ruvido": 0.30, "fune": false, "muschio": 0.8, "licheni": 0.1, "forza_pelle": 0.16}},
	"obelisco_sabbia": {"suono": "arenaria", "polvere": Color(0.66, 0.50, 0.32), "guscio": {"pietra": Color(0.58, 0.40, 0.25), "rotta": Color(0.66, 0.48, 0.31), "rupe": Color(0.60, 0.45, 0.285), "strati": 1.0, "muschio": 0.0,
		"licheni": 0.15, "colature": 0.35, "altro": Color(0.42, 0.35, 0.24), "stoffa": Color(0.47, 0.38, 0.27), "stoffa2": Color(0.40, 0.15, 0.10), "righe": 4.0, "lucido": Color(0.66, 0.44, 0.19), "lucido_ruvido": 0.36}},
	"obelisco_miraggio": {"suono": "coccio", "tono": 1.35, "polvere": Color(0.66, 0.54, 0.34), "guscio": {"trama": 1, "pietra": Color(0.62, 0.34, 0.05), "vetro2": Color(0.05, 0.22, 0.11), "rotta": Color(0.70, 0.48, 0.15), "rupe": Color(0.60, 0.45, 0.285),
		"vetro": 1.0, "traluce": 0.5, "muschio": 0.0, "licheni": 0.0, "colature": 0.0, "forza_pelle": 0.12, "altro": Color(0.80, 0.55, 0.18), "altro_metallo": 0.9, "altro_ruvido": 0.30, "fune": false, "lucido_ruvido": 0.06}},
	"obelisco_cenere": {"suono": "pietra", "polvere": Color(0.40, 0.39, 0.41), "carte": {"modo": 1}, "guscio": {"trama": 1, "pietra": Color(0.375, 0.37, 0.385), "rotta": Color(0.48, 0.465, 0.465), "rupe": Color(0.225, 0.22, 0.235),
		"coccio": Color(0.030, 0.024, 0.030), "coccio_ruvido": 0.34, "altro": Color(0.27, 0.25, 0.24), "altro_metallo": 0.7, "altro_ruvido": 0.52, "ruggine": 0.45, "fune": false, "muschio": 0.0, "licheni": 0.25}},
	"obelisco_trono": {"suono": "pietra", "polvere": Color(0.52, 0.50, 0.51), "guscio": {"pietra": Color(0.52, 0.49, 0.50), "rotta": Color(0.60, 0.57, 0.565), "rupe": Color(0.23, 0.21, 0.24), "muschio": 0.25, "licheni": 0.4,
		"stoffa": Color(0.215, 0.040, 0.075), "stoffa2": Color(0.60, 0.40, 0.13), "righe": -1.0}},
	"obelisco_ninfee": {"suono": "pietra", "tono": 1.25, "polvere": Color(0.42, 0.34, 0.33), "guscio": {"trama": 2, "pietra": Color(0.46, 0.39, 0.35), "cima": Color(0.80, 0.24, 0.26, 5.6), "rotta": Color(0.48, 0.34, 0.31), "rupe": Color(0.20, 0.205, 0.215),
		"petali": true, "traluce": 0.8, "lucida": 0.3, "bagnata": 1.0, "muschio": 0.7, "licheni": 0.0, "colature": 0.15, "forza_pelle": 0.15, "altro": Color(0.50, 0.095, 0.105), "altro_ruvido": 0.55, "lucido": Color(0.80, 0.55, 0.20),
		"lucido_ruvido": 0.30}},
	"obelisco_specchio": {"suono": "pietra", "tono": 1.2, "polvere": Color(0.25, 0.27, 0.30), "carte": {"modo": 2}, "guscio": {"trama": 1, "pietra": Color(0.19, 0.21, 0.24), "rotta": Color(0.24, 0.28, 0.32), "rupe": Color(0.265, 0.265, 0.265),
		"specchio": 1.0, "bagnata": 1.0, "muschio": 0.9, "licheni": 0.2, "colature": 0.0, "forza_pelle": 0.2, "altro": Color(0.58, 0.57, 0.56), "altro_metallo": 0.95, "altro_ruvido": 0.28, "scritte": 1.0, "fune": false}},
}
const CULLE := {"obelisco_specchio": Vector4(0.030, -0.014, 0.016, 0.55)}          # chi sta in bilico: quanto pende e quanto oscilla (obelisco_volo.gdshaderinc)

static var _dati := {}                        # dati/obelischi.json
static var _forme := {}                       # le mesh di modelli/obelischi.glb
static var _fatti := {}                       # per ogni tipo, mesh e materiali già pronti
static var _scaglia: ArrayMesh = null
static var _striscia: PlaneMesh = null

var _pietra: Pietra = null
var _sassi: SegnoTerra = null
var _tipo := ""
var _colore := Color.WHITE
var _scala := 1.0


static func crea(colore: Color, scala := 1.0) -> Personaggio:
	var o := Obelisco.new()
	_leggi()
	o._colore = colore
	o._scala = scala
	o.scale = Vector3.ONE * scala
	return o


## Quale dei dieci è lo dice l'entità che lo porta (`ty`, la chiave di MOBS): si scolpisce appena ha un padre.
func _notification(che: int) -> void:
	if che == NOTIFICATION_PARENTED and _tipo == "":
		var chi: Variant = get_parent().get("info")
		_tipo = String((chi as Dictionary).get("ty", "")) if chi is Dictionary else ""
		if not _dati.has(_tipo):
			_tipo = "obelisco_minore"
		var d: Dictionary = _dati[_tipo]
		altezza = float(d.altezza)
		set_meta("bocca", Vector3(d.luce[0], d.luce[1], d.luce[2]))
		_pianta()


static func _leggi() -> void:
	if not _dati.is_empty():
		return
	_dati = JSON.parse_string(FileAccess.get_file_as_string("res://dati/obelischi.json"))
	var tutte := (load("res://modelli/obelischi.glb") as PackedScene).instantiate()
	for q in tutte.find_children("*", "MeshInstance3D", true, false):
		_forme[String(q.name)] = (q as MeshInstance3D).mesh
	tutte.free()


## Mesh e materiali di un tipo: si fanno una volta sola, il resto (quando si è rotto, quanto canta) sono parametri d'istanza.
static func _figura(tipo: String, colore: Color) -> Dictionary:
	if _fatti.has(tipo):
		return _fatti[tipo]
	var d: Dictionary = _dati[tipo]
	var pelle: Dictionary = PELLI.get(tipo, {})
	var perni := PackedVector4Array()
	var arrivi := PackedVector4Array()
	var giri := PackedVector4Array()
	var sospesi := PackedFloat32Array()
	var liberi := PackedFloat32Array()
	for v in [perni, arrivi, giri, sospesi, liberi]:
		v.resize(PEZZI)
	for i in range(mini(d.pezzi.size(), PEZZI - 1)):
		var p: Dictionary = d.pezzi[i]
		perni[i + 1] = Vector4(p.perno[0], p.perno[1], p.perno[2], p.tempo)
		arrivi[i + 1] = Vector4(p.arrivo[0], p.arrivo[1], p.arrivo[2], p.durata)
		giri[i + 1] = Vector4(p.asse[0], p.asse[1], p.asse[2], p.angolo)
		sospesi[i + 1] = float(p.get("sospeso", 0.0))
		liberi[i + 1] = float(p.get("libero", 0.0))
	var schegge := PackedVector4Array()
	schegge.resize(PEZZI)
	for i in range(mini(d.cuore.schegge.size(), PEZZI)):
		var c: Array = d.cuore.schegge[i]
		schegge[i] = Vector4(c[0], c[1], c[2], 0.0)
	var materie: Array[ShaderMaterial] = []
	for nome in ["obelisco_guscio", "obelisco_cuore", "obelisco_carte"]:
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/%s.gdshader" % nome)
		m.set_shader_parameter(&"perni", perni)
		m.set_shader_parameter(&"arrivi", arrivi)
		m.set_shader_parameter(&"giri", giri)
		m.set_shader_parameter(&"sospesi", sospesi)
		m.set_shader_parameter(&"liberi", liberi)
		if CULLE.has(tipo):
			m.set_shader_parameter(&"culla", CULLE[tipo])
		m.set_shader_parameter(&"voce", colore)
		materie.append(m)
	materie[0].set_shader_parameter(&"pelle", load("res://texture/pietra.png"))
	materie[0].set_shader_parameter(&"nucleo", Vector3(d.cuore.centro[0], d.cuore.centro[1], d.cuore.centro[2]))
	for i in range(3):
		var quale: Dictionary = pelle.get(["guscio", "cuore", "carte"][i], {})
		for k in quale:
			materie[i].set_shader_parameter(StringName(k), quale[k])
	for q in [["morsi", "quanti_morsi", 8], ["tavole", "quante_tavole", 16]]:                       # il marcio della giada, le tavole scritte: più file di quattro numeri per uno
		if not d.has(q[0]):
			continue
		var voci: Array = d[q[0]]
		materie[0].set_shader_parameter(StringName(q[1]), voci.size())
		for j in range(voci[0].size()):
			var fila := PackedVector4Array()
			fila.resize(q[2])
			for i in range(voci.size()):
				fila[i] = Vector4(voci[i][j][0], voci[i][j][1], voci[i][j][2], voci[i][j][3])
			materie[0].set_shader_parameter(StringName(["morsi", "morsi_m"][j] if q[0] == "morsi" else ["tavola_c", "tavola_x", "tavola_y"][j]), fila)
	if d.has("note"):                                 # il flauto: dove passa ogni canna, per farle suonare una alla volta
		var canne := PackedVector4Array()
		var raggi := PackedFloat32Array()
		for q: Array in d.note:
			canne.append(Vector4(q[0], q[1], q[2], q[3]))
			raggi.append(float(q[4]))
		materie[0].set_shader_parameter(&"quante_canne", canne.size())
		canne.resize(10)
		raggi.resize(10)
		materie[0].set_shader_parameter(&"canne", canne)
		materie[0].set_shader_parameter(&"canne_r", raggi)
	materie[1].set_shader_parameter(&"schegge", schegge)
	materie[1].set_shader_parameter(&"centro", Vector3(d.cuore.centro[0], d.cuore.centro[1], d.cuore.centro[2]))
	_fatti[tipo] = {"guscio": _forme[tipo], "cuore": _forme.get(tipo + "_cuore"), "carte": _strisce(d.carte), "materie": materie, "dati": d, "pelle": pelle, "scaglia": _forma_scaglia()}
	return _fatti[tipo]


## Le strisce di carta appese al bavaglio: tutte in un disegno.
static func _strisce(quali: Array) -> MultiMesh:
	if quali.is_empty():
		return null
	if _striscia == null:
		_striscia = PlaneMesh.new()
		_striscia.size = Vector2.ONE
		_striscia.subdivide_depth = 11
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _striscia
	mm.instance_count = quali.size()
	for i in range(quali.size()):
		var q: Dictionary = quali[i]
		var fuori := Vector3(q.fuori[0], q.fuori[1], q.fuori[2]).normalized()
		var lato := Vector3.UP.cross(fuori).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(lato, fuori.cross(lato), fuori), Vector3(q.da[0], q.da[1], q.da[2])))
		mm.set_instance_custom_data(i, Color(float(q.largo), float(q.lungo), fposmod(i * 0.618 + 0.13, 1.0)))
	return mm


## La scaglia che salta via a ogni colpo: pietra vera, quattro facce storte e una punta.
static func _forma_scaglia() -> ArrayMesh:
	if _scaglia == null:
		var v := [Vector3(-0.5, -0.12, -0.35), Vector3(0.55, -0.16, -0.22), Vector3(0.30, -0.10, 0.48), Vector3(-0.42, -0.14, 0.30), Vector3(0.05, 0.24, -0.06), Vector3(0.0, -0.26, 0.05)]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(4):
			var a: Vector3 = v[i]
			var b: Vector3 = v[(i + 1) % 4]
			for punta: Vector3 in [v[4], v[5]]:
				var n := (b - a).cross(punta - a).normalized()
				var giusto := n.dot(punta) > 0.0
				for p: Vector3 in ([a, punta, b] if giusto else [a, b, punta]):
					st.set_normal(n if giusto else -n)
					st.add_vertex(p)
		_scaglia = st.commit()
	return _scaglia


func _pianta() -> void:
	_pietra = Pietra.new(_figura(_tipo, _colore), _colore, _scala)
	add_child(_pietra)
	_sassi = SegnoTerra.metti(self, _colore.lerp(Color.WHITE, 0.1), 2.05 * _scala, true)


# ------------------------------------------------------------------ aggancio con Entita
## Frazione di vita rimasta (0-1).
func stato(frazione: float) -> void:
	if _pietra != null:
		_pietra.vita = clampf(frazione, 0.0, 1.0)


## La pietra chiama i suoi: la luce sale per la gola, le carte si tendono, le pietre attorno schizzano su e ricadono di schianto.
func ondata() -> void:
	if morto or _pietra == null:
		return
	_pietra.canta()
	if _sassi != null:
		_sassi.carica(430.0)


func colpito() -> void:
	if _pietra != null and not morto:
		_pietra.colpita(colpito_da)


func muovi(_velocita: float, _dt: float) -> void:
	if _sassi != null and _pietra != null:
		_sassi.quanto = 0.75 + 1.15 * _pietra.ferita           # più è ferita e più le pietre stanno alte


func attacca() -> float:
	return 0.0


func lancia() -> float:
	return 0.0


## La voce se ne va. I pezzi non se ne vanno con il mostro: passano al mondo, restano a terra mezzo minuto e poi affondano.
func muori() -> void:
	if morto:
		return
	morto = true
	if _sassi != null:
		_sassi.spegni()
	if _pietra == null:
		return
	_pietra.finisci()
	var mondo := get_parent().get_parent() if get_parent() != null else null
	if is_inside_tree() and mondo is Node3D:
		_pietra.reparent(mondo, true)


func rialza() -> void:
	morto = false
	if is_instance_valid(_pietra):
		_pietra.queue_free()
	if is_instance_valid(_sassi):
		_sassi.free()
	_pianta()


# ------------------------------------------------------------------ la pietra
## Tutto quello che si vede. Sta in un nodo suo perché quando muore resta nel mondo anche dopo che il server ha tolto il mostro.
class Pietra extends Node3D:
	const SOGLIE := [0.8, 0.6, 0.4, 0.2]          # le stesse di `stoneWaves` nel server
	const RESTANO := 30.0                         # per quanti secondi i pezzi restano a terra dopo la fine
	const TORNA := 1.5                            # più del volo più lungo: da qui riparte all'indietro quando si ricompone
	const VISTA := [190.0, 110.0, 70.0]           # fin dove si disegnano pietra, nucleo, strisce
	const VOCE := 1 << 12                         # il livello della pietra: la luce della voce cade sulla terra, sui sassi e su chi sta attorno, non sulla pietra stessa, che ne prenderebbe
	                                              # il colore dappertutto (quella che esce dalle spaccature la dipinge il suo shader, con le sue ombre)

	var vita := 1.0                               # quanta gliene resta, come l'ha detto il server
	var ferita := 0.0                             # quanto è rotta adesso (ci arriva piano)
	var _rotte: Array[float] = [-1.0, -1.0, -1.0, -1.0]
	var _canto := 99.0
	var _colpo := 99.0
	var _morte := -1.0
	var _giro := 0.0                              # della cima sospesa
	var _eta := 0.0
	var _aspetta := 0.0                           # fra una rottura e la prossima: non tutte nello stesso istante
	var _pende := Vector2.ZERO
	var _dati := {}
	var _pelle := {}
	var _colore := Color.WHITE
	var _scala := 1.0
	var _figure: Array[GeometryInstance3D] = []
	var _luce: OmniLight3D
	var _schegge: CPUParticles3D
	var _polvere: CPUParticles3D
	var _finestra := 0.0                          # per quanto ancora escono schegge, e polvere
	var _sbuffa := 0.0
	var _cadute: Array = []                       # quelli in volo: [fra quanti secondi toccano, dove, quanto sono grossi]


	func _init(f: Dictionary, colore: Color, scala: float) -> void:
		_dati = f.dati
		_pelle = f.pelle
		_colore = colore
		_scala = scala
		name = "Pietra"
		var alta := float(_dati.altezza)
		var scatola := AABB(Vector3(-5.0, -1.2, -5.0), Vector3(10.0, alta + 2.4, 10.0))
		for i in range(3):
			var g: GeometryInstance3D
			if i < 2:
				var mi := MeshInstance3D.new()
				mi.mesh = f.guscio if i == 0 else f.cuore
				g = mi
			elif f.carte != null:
				var mm := MultiMeshInstance3D.new()
				mm.multimesh = f.carte
				g = mm
			else:
				continue
			g.name = ["Guscio", "Cuore", "Carte"][i]
			g.material_override = f.materie[i]
			g.custom_aabb = scatola                                             # i pezzi li muove lo shader: la scatola va detta
			g.visibility_range_end = VISTA[i]
			g.layers = VOCE
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.set_meta("ten", true)                                             # niente velo dei nemici: il contorno lo fa già la sua pelle, e il velo non saprebbe dove sono i pezzi
			add_child(g)
			_figure.append(g)
		_luce = OmniLight3D.new()
		_luce.light_color = colore.lerp(Color.WHITE, 0.30)
		_luce.omni_range = 8.5 * scala
		_luce.omni_attenuation = 1.3
		_luce.light_cull_mask = 0xFFFFF & ~(VOCE | Tenebra.FIGURE)
		_luce.distance_fade_enabled = true
		_luce.distance_fade_begin = 50.0
		_luce.distance_fade_length = 15.0
		_luce.position = Vector3(_dati.luce[0], _dati.luce[1], _dati.luce[2])
		add_child(_luce)
		# le schegge: pietra del suo colore, escono a mano a mano finché la finestra è aperta
		_schegge = CPUParticles3D.new()
		_schegge.mesh = f.scaglia
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(_pelle.guscio.get("rotta", Color(0.56, 0.54, 0.53))) * (0.45 if Antico.acceso() else 1.0)
		m.roughness = 0.95
		_schegge.material_override = m
		_schegge.amount = 44
		_schegge.lifetime = 0.95
		_schegge.local_coords = false
		_schegge.emitting = false
		_schegge.gravity = Vector3(0, -11.5, 0)
		_schegge.spread = 42.0
		_schegge.initial_velocity_min = 2.2
		_schegge.initial_velocity_max = 5.6
		_schegge.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ROTATE_Y, true)
		_schegge.angle_min = -180.0
		_schegge.angle_max = 180.0
		_schegge.angular_velocity_min = -900.0
		_schegge.angular_velocity_max = 900.0
		_schegge.scale_amount_min = 0.05 * scala
		_schegge.scale_amount_max = 0.17 * scala
		_schegge.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_schegge.emission_sphere_radius = 0.22
		_schegge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_schegge)
		var c: Color = _pelle.get("polvere", Color(0.5, 0.46, 0.42))
		_polvere = Equip.particelle(self, 26, 1.5 * scala, 1.7, c, c.darkened(0.25), 0.42, true)
		Equip.fumo_basso(_polvere, 0.9)
		_polvere.emitting = false
		_polvere.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_polvere.emission_sphere_radius = 0.7
		_polvere.direction = Vector3.UP
		_polvere.spread = 80.0
		_polvere.initial_velocity_min = 0.5
		_polvere.initial_velocity_max = 1.7
		_polvere.gravity = Vector3(0, 0.25, 0)


	func _ready() -> void:
		_terreno.call_deferred()
		_mostra(0.0)


	## Come pende il terreno sotto: i pezzi caduti ci si posano. Nei banchi di prova si sta su un piano, non sul terreno del mondo.
	func _terreno() -> void:
		if not is_inside_tree():
			return
		var q := global_position
		if absf(Dati.altezza(q.x, q.z) - q.y) > 0.4:
			return
		var l := 2.4 * _scala
		var a := global_basis.x.normalized() * l
		var b := global_basis.z.normalized() * l
		_pende = Vector2(Dati.altezza(q.x + a.x, q.z + a.z) - Dati.altezza(q.x - a.x, q.z - a.z), Dati.altezza(q.x + b.x, q.z + b.z) - Dati.altezza(q.x - b.x, q.z - b.z)) / (2.0 * l)


	func canta() -> void:
		_canto = 0.0
		_sbuffa = maxf(_sbuffa, 0.35)
		_polvere.position = Vector3(0, 0.3, 0)
		_polvere.emission_sphere_radius = 1.6


	func colpita(da: Vector3) -> void:
		_colpo = 0.0
		var verso := to_local(da) if is_inside_tree() and da != Vector3.ZERO else Vector3(0, 0, 3)
		verso.y = 0.0
		verso = verso.normalized() if verso.length() > 0.2 else Vector3.BACK
		if _finestra <= 0.0:
			_schegge.position = verso * 0.95 + Vector3(0, randf_range(0.9, 1.9), 0)
			_schegge.direction = (global_basis * (verso + Vector3(0, 0.55, 0))).normalized() if is_inside_tree() else verso
		_finestra = maxf(_finestra, 0.13)


	func finisci() -> void:
		if _morte >= 0.0:
			return
		vita = 0.0
		_morte = 0.0
		if _eta < 0.3:                                                           # era già finita quando la si è vista
			_morte = 6.0
			_rotte = [60.0, 60.0, 60.0, 60.0]
			_mostra(0.0)
			return
		for i in range(4):
			if _rotte[i] < 0.0:
				_rompi(i)
		_giro = wrapf(_giro, -PI, PI)
		for i in range(_dati.pezzi.size()):                                      # e quello che era rimasto su, che ora cade davvero: la cima, i petali, la guglia in bilico
			var p: Dictionary = _dati.pezzi[i]
			var su := float(p.get("sospeso", 0.0))
			if su > 0.0 or int(p.tempo) == 5:
				_cadute.append([float(p.durata), Vector3(p.arrivo[0], 0.2, p.arrivo[2]), 1.6])
			elif su < 0.0 and i % 3 == 0:
				_cadute.append([float(p.durata) + 0.05 * (i % 4), Vector3(p.arrivo[0], 0.2, p.arrivo[2]) * 1.6, 0.8])
		_finestra = 0.7
		_schegge.position = Vector3(0, 2.2, 0)
		_schegge.emission_sphere_radius = 0.8
		_schegge.direction = Vector3.UP
		_schegge.spread = 100.0
		_sbuffa = 0.9
		_polvere.position = Vector3(0, 0.4, 0)
		_polvere.emission_sphere_radius = 1.8


	## Salta la rottura i: i pezzi partono da soli (lo shader conta i secondi), qui il rumore, le schegge e la polvere quando toccano terra.
	func _rompi(i: int) -> void:
		_rotte[i] = 0.0
		_aspetta = 0.14
		if _eta < 0.3:
			_rotte[i] = 60.0
			return
		var suono := String(_pelle.get("suono", "pietra"))
		if is_inside_tree():
			Suoni.qui("pietra_muore" if suono == "pietra" else suono + "_rompe", global_position + Vector3(0, 2.0 * _scala, 0), -2.0 if i > 0 else -7.0, (0.92 + 0.05 * i) * float(_pelle.get("tono", 1.0)), 1)
		var dove := Vector3.ZERO
		var quanti := 0
		for p: Dictionary in _dati.pezzi:
			if int(p.tempo) == i + 1:
				dove += Vector3(p.perno[0], p.perno[1], p.perno[2])
				quanti += 1
				if float(p.get("sospeso", 0.0)) == 0.0 and i > 0:
					_cadute.append([float(p.durata), Vector3(p.arrivo[0], 0.2, p.arrivo[2]), 1.0])
		if quanti > 0 and i > 0:
			dove /= quanti
			_schegge.position = dove
			_schegge.emission_sphere_radius = 0.4
			_schegge.direction = (global_basis * (Vector3(dove.x, 0.0, dove.z).normalized() + Vector3(0, 0.6, 0))).normalized() if is_inside_tree() else Vector3.UP
			_finestra = 0.35


	func _process(dt: float) -> void:
		dt = minf(dt, 0.1)
		_eta += dt
		_canto += dt
		_colpo += dt
		if _morte >= 0.0:
			_morte += dt
			if _morte > RESTANO:                                          # la terra se li riprende
				position.y -= dt * 0.45 * _scala * minf(1.0, _morte - RESTANO)
				if _morte > RESTANO + 5.0:
					queue_free()
					return
		ferita = lerpf(ferita, 1.0 - vita, 1.0 - exp(-dt * 4.0)) if _eta > 0.3 else 1.0 - vita
		_aspetta -= dt
		for i in range(4):
			if _morte >= 0.0 or vita < SOGLIE[i]:
				if _rotte[i] >= 0.0:
					_rotte[i] += dt
				elif _aspetta <= 0.0 or _eta < 0.3:
					_rompi(i)
			elif _rotte[i] >= 0.0:                                                # lasciata stare: torna tutto indietro, per prima l'ultima cosa caduta
				_rotte[i] = minf(_rotte[i], TORNA)
				if i == 3 or _rotte[i + 1] < 0.8:
					_rotte[i] -= dt
					if _rotte[i] <= 0.0:
						_rotte[i] = -1.0
						_colpo = minf(_colpo, 0.1)
						if is_inside_tree():
							Suoni.qui("pietra_colpito", global_position + Vector3(0, 1.5, 0), -4.0, 0.8, 1)
		if _rotte[2] > 0.0 and _morte < 0.0:
			_giro = wrapf(_giro + dt * 0.24, -PI, PI) if _rotte[2] > 1.2 else _giro
		elif _morte < 0.0:
			_giro = 0.0
		for k in range(_cadute.size() - 1, -1, -1):
			var c: Array = _cadute[k]
			c[0] -= dt
			if c[0] <= 0.0:
				_cadute.remove_at(k)
				_polvere.position = c[1] + Vector3(0, _pende.dot(Vector2(c[1].x, c[1].z)), 0)
				_polvere.emission_sphere_radius = 0.7 * float(c[2])
				_sbuffa = maxf(_sbuffa, 0.28 * float(c[2]))
				if is_inside_tree():
					var chi := String(_pelle.get("suono", "pietra"))
					Suoni.qui("pietra_colpito" if chi == "pietra" else chi + "_cade", to_global(c[1]), 0.0 if c[2] < 1.5 else 3.0, (0.85 if c[2] < 1.5 else 0.62) * float(_pelle.get("tono", 1.0)), 1)
		_finestra -= dt
		_sbuffa -= dt
		_schegge.emitting = _finestra > 0.0
		_polvere.emitting = _sbuffa > 0.0
		_mostra(dt)


	static func _batte(x: float) -> float:
		return exp(-8.0 * fposmod(x, 1.0)) + 0.6 * exp(-8.0 * fposmod(x - 0.28, 1.0))


	func _mostra(_dt: float) -> void:
		var voce := 0.86 + 0.12 * sin(_eta * 1.25) + (0.30 if _rotte[0] >= 0.0 else 0.0)          # respira; senza bavaglio è più forte
		if _rotte[3] >= 0.0 and _morte < 0.0:                                      # il nucleo è nudo: batte in fretta e la luce salta
			voce *= 0.62 + 0.85 * _batte(_eta * 2.1)
			if sin(_eta * 11.0) * sin(_eta * 4.7) > 0.62:
				voce *= 0.30
		var r := Vector4(_rotte[0], _rotte[1], _rotte[2], _rotte[3])
		var v := Vector4(_morte, _canto, ferita, _giro)
		var p := Vector4(_pende.x, _pende.y, _colpo, voce)
		for g in _figure:
			g.set_instance_shader_parameter(&"rotture", r)
			g.set_instance_shader_parameter(&"vita", v)
			g.set_instance_shader_parameter(&"posto", p)
		var onda := exp(-pow((_canto - 0.35) / 0.28, 2.0)) if _canto < 2.0 else 0.0
		var forza := voce * (1.0 + 0.5 * ferita) + 2.4 * onda + 1.0 * exp(-_colpo * 9.0)
		if _morte >= 0.0:
			forza = 5.0 * exp(-_morte * 3.2) + 0.5 * exp(-_morte * 0.6)
		_luce.light_energy = 1.5 * forza
		_luce.visible = forza > 0.02
