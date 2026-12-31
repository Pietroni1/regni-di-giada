class_name Scolpiti
extends MeshInstance3D
## Gli oggetti scolpiti sparsi nelle terre aperte (modelli/oggetti.glb, tools/effetti/oggetti.py): alberi morti, ossa e carcasse, lapidi, pietre runiche…
## A grandezza vera, coi piedi a y = 0 (sotto ci sono due o tre palmi di pietra o di radici, per i pendii) e il davanti verso +Z.
##     Scolpiti.crea("albero_storto", g)                               col materiale suo
##     Scolpiti.crea("runica_alta", g, dove, giro, misura, {"altro_luce": tinta})     cambiando qualcosa della ricetta
## È una mesh con uno script apposta: `Edifici.fondi` salta le mesh che ne hanno uno, e così ognuna tiene i suoi livelli di dettaglio (come Statue e Rupi).
## Le copie uguali non costano un disegno a testa: in Forward+ stessa forma e stesso materiale si disegnano insieme.

const LEGNO := preload("res://shader/tarlato.gdshader")
const PIETRA := preload("res://shader/scolpita.gdshader")

# le materie (i nomi sono quelli degli shader; `legno` dice quale dei due)
const MATERIE := {
	"albero": {"legno": true},
	"albero_arso": {"legno": true, "terzo": Color(0.12, 0.105, 0.10), "nudo": Color(0.66, 0.57, 0.44), "muschio": 0.4},
	"albero_corda": {"legno": true, "terzo": Color(0.52, 0.42, 0.27), "terzo_arso": 0.0, "muschio": 0.65},
	"ossa": {"colore": Color(0.52, 0.465, 0.365), "rupe": Color(0.22, 0.18, 0.155), "ferro": 2,
		"muschio": 0.5, "colature": 0.2, "crepe": 0.15, "sporco": 0.8, "luna": 0.30, "grana": 0.55},
	"carcassa": {"colore": Color(0.53, 0.48, 0.385), "rupe": Color(0.22, 0.18, 0.155), "altro": Color(0.30, 0.215, 0.16), "altro_metallo": 0.0, "muschio": 0.45, "colature": 0.35, "crepe": 0.15, "sporco": 0.75, "luna": 0.30, "grana": 0.55},
	"lapide": {"colore": Color(0.44, 0.425, 0.41), "altro": Color(0.72, 0.66, 0.53), "altro_metallo": 0.0, "muschio": 1.0, "colature": 0.9, "crepe": 0.0, "grana": 1.0, "licheni": 0.9},
	"muta": {"colore": Color(0.47, 0.46, 0.45), "rupe": Color(0.43, 0.245, 0.165), "altro": Color(0.74, 0.68, 0.55), "altro_metallo": 0.0, "altro_ruvido": 0.6, "muschio": 0.85, "colature": 0.85, "crepe": 0.0, "grana": 0.8, "licheni": 0.9},
	"sassi_fiume": {"colore": Color(0.44, 0.44, 0.45), "rupe": Color(0.30, 0.255, 0.235), "altro": Color(0.72, 0.68, 0.60), "altro_metallo": 0.0, "altro_ruvido": 0.75, "muschio": 0.35, "colature": 0.3, "crepe": 0.0, "grana": 0.9, "licheni": 0.6},
	"runa": {"colore": Color(0.405, 0.395, 0.395), "rupe": Color(0.405, 0.395, 0.395), "altro": Color(0.10, 0.11, 0.14), "altro_metallo": 0.0, "forza_luce": 1.5, "luce_giorno": 0.02, "alone": 1.1,
		"muschio": 0.85, "colature": 0.7, "crepe": 0.35, "grana": 1.0, "licheni": 0.7},
	"spada": {"colore": Color(0.40, 0.40, 0.42), "rupe": Color(0.36, 0.36, 0.38), "ferro": 1, "altro": Color(0.215, 0.145, 0.10), "altro_metallo": 0.0, "altro_ruvido": 0.8, "muschio": 0.8, "colature": 0.4, "crepe": 0.0, "grana": 0.7},
	"lama": {"colore": Color(0.515, 0.490, 0.460), "rupe": Color(0.84, 0.79, 0.71), "altro": Color(0.56, 0.40, 0.18), "altro_metallo": 0.70, "altro_ruvido": 0.42, "muschio": 0.55, "colature": 0.9, "crepe": 0.25, "grana": 1.0,
		"licheni": 0.85},
	"malta": {"colore": Color(0.66, 0.415, 0.285), "rupe": Color(0.66, 0.415, 0.285), "muschio": 0.0, "colature": 0.35, "crepe": 0.0, "grana": 0.7},
	"rovina": {"colore": Color(0.43, 0.42, 0.41), "muschio": 0.95, "colature": 1.0, "crepe": 0.35, "grana": 1.0, "licheni": 0.8},
	"arco": {"colore": Color(0.43, 0.42, 0.41), "rupe": Color(0.43, 0.42, 0.41), "altro": Color(0.10, 0.11, 0.14), "altro_metallo": 0.0, "altro_luce": Color(0.35, 0.75, 1.0), "forza_luce": 1.5,
		"luce_giorno": 0.02, "alone": 1.1, "muschio": 0.85, "colature": 1.0, "crepe": 0.35, "grana": 1.0, "licheni": 0.8},
	"edera": {"colore": Color(0.155, 0.27, 0.085), "rupe": Color(0.40, 0.12, 0.065), "altro": Color(0.23, 0.17, 0.12), "altro_metallo": 0.0, "altro_ruvido": 0.9, "muschio": 0.0, "colature": 0.0, "crepe": 0.0},
	"ceppo": {"legno": true, "terzo": Color(0.56, 0.38, 0.23), "terzo_arso": 0.0, "muschio": 0.9},
	"attrezzo": {"colore": Color(0.40, 0.33, 0.26), "ferro": 2, "muschio": 0.1, "colature": 0.3, "crepe": 0.0},
	"lancia": {"colore": Color(0.38, 0.32, 0.26), "ferro": 2, "cuoio": Color(0.36, 0.075, 0.06), "muschio": 0.1, "colature": 0.3, "crepe": 0.0},
	"scudo": {"colore": Color(0.33, 0.095, 0.075), "rupe": Color(0.35, 0.295, 0.23), "ferro": 2, "scrosta": 1.0, "grana": 0.5, "muschio": 0.25, "colature": 0.8, "crepe": 0.0},
	"palo": {"legno": true, "solchi": 0.25, "scorza": Color(0.365, 0.315, 0.265), "terzo": Color(0.50, 0.41, 0.27), "terzo_arso": 0.0, "muschio": 0.6},
	"lanterna": {"colore": Color(0.15, 0.095, 0.07), "rupe": Color(0.46, 0.065, 0.05), "altro": Color(0.80, 0.60, 0.38), "altro_metallo": 0.0, "altro_ruvido": 0.9, "altro_luce": Color(1.0, 0.56, 0.21),
		"forza_luce": 2.2, "luce_giorno": 0.22, "muschio": 0.0, "colature": 0.0, "crepe": 0.0},
	"panni": {"colore": Color(0.30, 0.225, 0.165), "rupe": Color(0.50, 0.41, 0.275), "altro": Color(0.045, 0.03, 0.025), "altro_metallo": 0.0, "altro_ruvido": 0.95, "altro_luce": Color(1.0, 0.42, 0.10),
		"forza_luce": 4.5, "luce_giorno": 0.05, "muschio": 0.12, "colature": 0.5, "crepe": 0.0},
	"paglia": {"legno": true, "solchi": 0.2, "scorza": Color(0.365, 0.315, 0.265), "nudo": Color(0.66, 0.53, 0.29), "terzo": Color(0.46, 0.37, 0.24), "terzo_arso": 0.0, "muschio": 0.35, "licheni": 0.3},
	"carro": {"legno": true, "solchi": 0.0, "scorza": Color(0.365, 0.295, 0.225), "terzo": Color(0.50, 0.43, 0.32), "terzo_arso": 0.0, "muschio": 0.4, "piede": -0.05, "licheni": 0.45},
	"ruota": {"legno": true, "solchi": 0.0, "scorza": Color(0.345, 0.275, 0.21), "terzo": Color(0.12, 0.105, 0.098), "terzo_arso": 0.0, "muschio": 0.4, "piede": -0.3, "licheni": 0.45},
	"cassa": {"legno": true, "solchi": 0.0, "scorza": Color(0.345, 0.275, 0.21), "terzo": Color(0.12, 0.105, 0.098), "terzo_arso": 0.0, "muschio": 0.4, "piede": 0.18, "licheni": 0.45},
	"botte": {"legno": true, "solchi": 0.0, "scorza": Color(0.36, 0.25, 0.165), "terzo": Color(0.12, 0.105, 0.098), "terzo_arso": 0.0, "muschio": 0.35, "piede": -0.12, "licheni": 0.35},
	"gabbia": {"colore": Color(0.40, 0.40, 0.42), "rupe": Color(0.52, 0.465, 0.365), "ferro": 1, "altro": Color(0.72, 0.66, 0.53), "altro_metallo": 0.0, "altro_ruvido": 0.6, "muschio": 0.1, "colature": 0.0, "crepe": 0.0},
	"edicola": {"colore": Color(0.435, 0.42, 0.41), "altro": Color(0.52, 0.19, 0.07), "altro_metallo": 0.0, "altro_ruvido": 0.7, "muschio": 0.9, "colature": 1.0, "crepe": 0.25, "grana": 0.8, "licheni": 0.5},
}
const DI_CHE := {
	"albero_storto": "albero", "albero_fulmine": "albero_arso", "albero_corda": "albero_corda",
	"ossa_bestia": "ossa", "ossa_guerriero": "ossa", "carcassa": "carcassa",
	"lapide_tonda": "lapide", "lapide_tetto": "lapide", "lapide_spezzata": "lapide", "lapide_rozza": "lapide", "tumulo": "lapide", "ceri": "lapide",
	"muta_tonda": "muta", "muta_rozza": "muta", "muta_bassa": "muta", "picchetto": "palo", "corda_tesa": "palo", "pila_sassi": "sassi_fiume", "pietra_passo": "muta",
	"runica_alta": "runa", "runica_forata": "runa", "runica_rotta": "runa", "runica_cima": "runa",
	"lama_vuota": "lama", "lama_volto": "lama", "lama_rotta": "lama", "lama_caduta": "lama", "spada_soldato": "spada", "spada_soldato_rotta": "spada",
	"impronta_urlo": "malta", "impronta_riso": "malta", "impronta_ira": "malta", "impronta_pianto": "malta", "impronta_sonno": "malta", "viso_capitano": "lama",
	"spada_intera": "spada", "spada_moncone": "spada", "spada_elsa": "spada", "sciabola": "spada",
	"colonna_alta": "rovina", "colonna_rotta": "rovina", "colonna_bassa": "rovina", "fusto_caduto": "rovina", "concio": "rovina", "sassi": "rovina", "arco": "arco", "arco_edera": "edera", "colonna_edera": "edera",
	"ceppo": "ceppo", "ascia": "attrezzo", "lancia": "lancia", "elmo": "attrezzo", "scudo": "scudo", "palo": "palo", "lanterna": "lanterna", "gabbia": "gabbia", "edicola": "edicola",
	"spaventa_panni": "panni", "spaventa_legno": "paglia", "carro": "carro", "ruota": "ruota", "cassa": "cassa", "botte": "botte",
}

static var _forme: Dictionary = {}
static var _letti: Dictionary = {}                   # i file già aperti
static var _di_che: Dictionary = {}                  # le aggiunte dei luoghi (`unisci`)
static var _ricette: Dictionary = {}
static var _punti: Dictionary = {}
static var _materie: Dictionary = {}
static var _innevate: Dictionary = {}

## Quanto presto una forma passa ai livelli leggeri (1 = quando l'errore sta sotto un punto dello schermo, la metà = sotto due). Sui rami e sulle assi Godot stima errori grandi, e
## terrebbe quindicimila triangoli fino a sessanta metri; dove ci sono segni da leggere (lapidi, pietre runiche) o forme sottili (ossa, lame) resta 1.
const PRIMA := {"albero_storto": 0.5, "albero_fulmine": 0.5, "albero_corda": 0.5, "ceppo": 0.5, "palo": 0.5, "carro": 0.5, "ruota": 0.6, "cassa": 0.6, "botte": 0.6,
	"spaventa_legno": 0.6, "spaventa_panni": 0.6, "arco": 0.7, "colonna_alta": 0.7, "colonna_rotta": 0.7, "colonna_bassa": 0.7, "fusto_caduto": 0.7}

var quale := ""                      # il nome della forma
var dondola := 0.0                   # chi è appeso oscilla al vento attorno al suo gancio (radianti), con quel che porta: luce, fiamme
var _fase := 0.0


func _ready() -> void:
	set_process(dondola > 0.0)
	_fase = global_position.x * 0.37 + global_position.z * 0.61


func _process(_dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.001 + _fase
	rotation.x = dondola * (0.75 * sin(t * 1.55) + 0.25 * sin(t * 2.9 + 1.0))
	rotation.z = dondola * 0.7 * sin(t * 1.27 + 2.0)


static func forma(nome: String) -> Mesh:
	if not _letti.has("res://modelli/oggetti.glb"):
		_leggi("res://modelli/oggetti.glb")
	return _forme.get(nome)


static func _leggi(modello: String) -> void:
	_letti[modello] = true
	if not ResourceLoader.exists(modello):
		push_warning("Scolpiti: manca %s (tools/banco/importa.sh)" % modello)
		return
	var tutte := (load(modello) as PackedScene).instantiate()
	for q in tutte.find_children("*", "MeshInstance3D", true, false):
		_forme[String(q.name)] = (q as MeshInstance3D).mesh
	tutte.free()


## Le forme di un luogo o di un villaggio, che stanno in un file loro (tools/effetti/luogo_*.py): dopo si usano come le altre, con `crea`, `tante`, `punti`. I nomi non si devono ripetere:
## cominciano tutti con quello del luogo (`borgo_pino`). `di_che` e `materie` sono fatte come quelle qui sopra; di qui si possono usare anche le materie di sempre.
static func unisci(chi: String, di_che: Dictionary, materie := {}) -> void:
	var modello := "res://modelli/%s.glb" % chi
	if _letti.has(modello):
		return
	_leggi(modello)
	_di_che.merge(di_che)
	_ricette.merge(materie)
	punti("")                                          # quelli degli oggetti di sempre, poi i suoi
	var suoi: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/%s.json" % chi))
	if suoi is Dictionary:
		for quali in suoi:
			(_punti.get_or_add(quali, {}) as Dictionary).merge(suoi[quali])


## I punti annotati di una forma (dati/oggetti.json), in metri: `posatoi` (dove si posa un corvo), `fiamme` (gli stoppini), `piede` (dove tocca terra), `appigli` (sotto i rami, dove si lega
## una striscia di stoffa).
static func punti(nome: String, quali := "posatoi") -> Array[Vector3]:
	if _punti.is_empty():
		_punti = JSON.parse_string(FileAccess.get_file_as_string("res://dati/oggetti.json"))
	var r: Array[Vector3] = []
	for v in (_punti.get(quali, {}) as Dictionary).get(nome, []):
		r.append(Vector3(float(v[0]), float(v[1]), float(v[2])))
	return r


## La materia di una forma, riusata da tutte le copie uguali; `in_piu`: valori dello shader che cambiano.
static func materia(nome: String, in_piu := {}) -> ShaderMaterial:
	var quale_materia: String = DI_CHE[nome] if DI_CHE.has(nome) else _di_che[nome]
	var ricetta: Dictionary = (MATERIE[quale_materia] if MATERIE.has(quale_materia) else _ricette[quale_materia]).merged(in_piu, true)
	var k := str(ricetta)
	if not _materie.has(k):
		var m := ShaderMaterial.new()
		m.shader = ricetta.get("shader", LEGNO if ricetta.get("legno", false) else PIETRA)          # (i villaggi hanno il loro: shader/borgo.gdshader)
		for c in ricetta:
			if c != "legno" and c != "shader":
				m.set_shader_parameter(c, ricetta[c])
		_materie[k] = m
	return _materie[k]


## `misura`: un numero, o un Vector3 per stirarlo. `vista`: oltre questi metri non si disegna (0 = sempre).
static func crea(nome: String, genitore: Node3D, dove := Vector3.ZERO, giro := 0.0, misura: Variant = 1.0, in_piu := {}, vista := 190.0) -> Scolpiti:
	var s := Scolpiti.new()
	s.name = nome
	s.quale = nome
	s.mesh = forma(nome)
	s.material_override = materia(nome, in_piu)
	s.position = dove
	s.rotation.y = giro
	s.scale = misura if misura is Vector3 else Vector3.ONE * float(misura)
	s.visibility_range_end = vista
	s.lod_bias = PRIMA.get(nome, 1.0)
	if genitore != null:
		genitore.add_child(s, true)
	return s


## La stessa forma tante volte, un disegno solo. Il livello di dettaglio è uno per tutte, quello della più vicina: solo per forme leggere o per posti piccoli.
static func tante(nome: String, genitore: Node3D, dove: Array[Transform3D], in_piu := {}, vista := 190.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = forma(nome)
	mm.instance_count = dove.size()
	for i in range(dove.size()):
		mm.set_instance_transform(i, dove[i])
	var m := MultiMeshInstance3D.new()
	m.name = nome
	m.multimesh = mm
	m.material_override = materia(nome, in_piu)
	m.visibility_range_end = vista
	m.lod_bias = PRIMA.get(nome, 1.0)
	genitore.add_child(m, true)
	return m


## Come `tante`, per le cose appese a un filo che il vento fa dondolare: `perni` dice, di ognuna, quanto sta più in alto la retta fra i due capi del filo. Così vanno insieme a lui (`dondola` in borgo.gdshader).
static func appese(nome: String, genitore: Node3D, dove: Array[Transform3D], perni: PackedFloat32Array, vista := 90.0) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = forma(nome)
	mm.instance_count = dove.size()
	for i in range(dove.size()):
		mm.set_instance_transform(i, dove[i])
		mm.set_instance_custom_data(i, Color(0, perni[i], 0, 0))
	var m := MultiMeshInstance3D.new()
	m.name = nome
	m.multimesh = mm
	m.material_override = materia(nome)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visibility_range_end = vista
	m.extra_cull_margin = 0.5
	genitore.add_child(m, true)
	m.set_instance_shader_parameter(&"dondola", 1.0)
	return m


## Dove il terreno è bianco (l'Altopiano, il borgo sulla neve) la neve si posa anche sugli oggetti: stessa materia, con la neve sopra.
static func innevata(m: Material) -> Material:
	var sm := m as ShaderMaterial
	if sm == null or not (sm.shader in [LEGNO, PIETRA]):
		return m
	if not _innevate.has(sm):
		var b := sm.duplicate() as ShaderMaterial
		b.set_shader_parameter("neve", 1.0)
		_innevate[sm] = b
	return _innevate[sm]


## Quanto è bianco il terreno dei regni in un punto (0-1).
static func neve(x: float, z: float) -> float:
	if Dati.pesi_b == null or absf(x) >= Dati.meta or absf(z) >= Dati.meta:
		return 0.0
	var i := clampi(int((x + Dati.meta) / Dati.passo_p), 0, Dati.lato_p - 1)
	var j := clampi(int((z + Dati.meta) / Dati.passo_p), 0, Dati.lato_p - 1)
	return Dati.pesi_b.get_pixel(i, j).g
