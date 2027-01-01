class_name Rupi
extends MeshInstance3D
## Le rocce scolpite del mondo (modelli/rupi.glb, tools/effetti/rocce.py): pilastri di calcare coi pini in cima, camini, archi, mura e torri cadute, le pareti
## delle cascate, le isole sospese del Lago, i massi sparsi per terra. Le grandi chiudono le mappe lontane, oltre il cerchio dove si cammina (dove stanno lo dice
## l'esportazione: `def.rupi`, rupiMappa in tools/godot/esporta.mjs); qualcuna sta dentro, e lì ci si sbatte (`pietre` e PIEDI in shared/mappe.js).
## Hanno uno script apposta: `Edifici.fondi` salta le mesh che ne hanno uno, e così tengono i loro livelli di dettaglio (come Statue).

const SHADER := preload("res://shader/rupe.gdshader")
const MURATURA := ["mura_rotte", "torre_rotta"]

# che cosa cambia da una mappa all'altra (i nomi sono quelli dello shader; `strato_verde`: quale strato del terreno copre i ripiani)
const RICETTE := {
	"": {"verde": 0.9, "strato_verde": 0.0, "tinta": Color(1.12, 1.10, 1.06), "spenta": 0.4},
	"selva": {"verde": 1.0, "strato_verde": 0.0, "tinta": Color(1.10, 1.14, 1.05), "spenta": 0.75, "tinta_notte": Vector3(0.80, 1.30, 0.66)},
	"lago": {"verde": 1.0, "strato_verde": 1.0, "tinta": Color(1.05, 1.08, 1.12), "spenta": 0.65},
	"arena": {"verde": 1.0, "strato_verde": 0.0, "tinta": Color(1.08, 1.06, 1.04), "spenta": 0.6},
	"distesa": {"righe": 0.75, "altro": Color(0.62, 0.52, 0.50), "passo": 7.0, "tinta": Color(1.12, 1.0, 0.92), "spenta": 0.45, "tinta_notte": Vector3(0.72, 0.52, 0.80)},
	"vestigia": {"verde": 0.35, "strato_verde": 2.0, "spenta": 0.25},
}
const RICETTA_MURA := {"piatto": 0.72, "passo": 5.0, "alta": 1.0, "altro": Color(0.42, 0.40, 0.55), "verde": 0.45}

## Quanto presto passano alle versioni leggere (`lod_bias`). Un pilone della Selva sono sessantamila triangoli, e il suo primo livello più leggero dichiara venti o trenta centimetri d'errore: a dettaglio pieno restava fino
## a trecento metri, cioè sempre. Così la metà dei triangoli va via a una settantina di metri, e la sagoma cambia di tre punti dello schermo.
const FINEZZA := 0.28

static var _forme: Dictionary = {}


static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/rupi.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme.get(nome)


## Mette tutte le rupi di una mappa dentro `mappa`. `terreno`: il materiale del terreno, da cui si prendono le texture dipinte e la tinta del posto.
static func semina(mappa: Node3D, id: String, def: Dictionary, terreno: ShaderMaterial) -> void:
	var tutte: Dictionary = def.get("rupi", {}) if def.get("rupi") != null else {}
	if (tutte.get("pezzi", []) as Array).is_empty():
		return
	var materie := {}
	for e in tutte.pezzi:
		var muro: bool = String(e[0]) in MURATURA
		if not materie.has(muro):
			materie[muro] = materia(id, terreno, RICETTA_MURA if muro else {})
		var r := Rupi.new()
		r.name = "Rupe_%s_%d" % [e[0], mappa.get_child_count()]
		r.mesh = forma(String(e[0]))
		r.material_override = materie[muro]
		r.position = Vector3(float(e[1]), float(e[2]), float(e[3]))
		r.rotation.y = float(e[4])
		r.scale = Vector3.ONE * float(e[5])
		r.lod_bias = FINEZZA
		mappa.add_child(r)


## La roccia di una mappa ("" = il mondo dei regni): `in_piu` sono altri valori dello shader. Per i massi sparsi per terra: MASSI.
const MASSI := {"passo": 3.4, "alta": 1.0}

static func materia(id: String, terreno: ShaderMaterial, in_piu := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	for c in ["strati", "strati_notte", "strati_antichi", "rupe", "rupe_strato", "variazione", "centro", "grigio", "tinta"]:
		var v = terreno.get_shader_parameter(c)
		if v != null:
			m.set_shader_parameter(c, v)
	var ricetta: Dictionary = (RICETTE.get(id, {}) as Dictionary).duplicate()
	ricetta.merge(in_piu, true)
	for c in ricetta:
		m.set_shader_parameter(c, ricetta[c])
	# la roccia col muschio dei versanti, rimpicciolita su un masso, era una tuta mimetica: lì è pietra spaccata, più cupa, e il muschio sta solo sopra (`verde`)
	if float(ricetta.get("passo", 11.0)) < 5.0 and float(m.get_shader_parameter("rupe_strato") if m.get_shader_parameter("rupe_strato") != null else 0.0) == 1.0:
		m.set_shader_parameter("rupe_strato", 0.0)
		m.set_shader_parameter("tinta", Vector3(0.44, 0.48, 0.38))
	return m


## Una rupe sola, dove si vuole.
static func una(nome: String, m: Material, genitore: Node3D, dove := Vector3.ZERO, giro := 0.0, misura := 1.0) -> Rupi:
	var r := Rupi.new()
	r.name = nome
	r.mesh = forma(nome)
	r.material_override = m
	r.position = dove
	r.rotation.y = giro
	r.scale = Vector3.ONE * misura
	genitore.add_child(r)
	return r
