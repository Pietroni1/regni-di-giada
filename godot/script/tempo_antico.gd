class_name TempoAntico
extends Node3D
## Il tempo che fa nello stile antico: pioggia, neve, cenere, sabbia e petali (antico_tempo.gdshader), la pioggia che schizza a terra (antico_schizzi) e la sabbia o la
## neve che corrono rasente col vento (antico_radente). Le accende Cielo, coi suoi numeri: qui si sommano i passi del vento e si passano tinta dell'aria e quote del terreno.
## Ogni cosa è un MultiMesh solo, senza simulazione: dove sta ogni goccia lo sa lo shader, qui si decide soltanto quante se ne disegnano.

const COSE := {
	"pioggia": {"genere": 0, "quante": 3600, "scatola": Vector3(30, 18, 30)},
	"neve": {"genere": 1, "quante": 3000, "scatola": Vector3(26, 14, 26)},
	"cenere": {"genere": 2, "quante": 1300, "scatola": Vector3(26, 14, 26)},
	"sabbia": {"genere": 3, "quante": 2800, "scatola": Vector3(28, 12, 28)},
	"petali": {"genere": 4, "quante": 760, "scatola": Vector3(24, 13, 24)},
}
const SCHIZZI := 340
const LINGUE := 72
const SOFFIA := Vector3(0.970, 0.0, 0.243)          # da dove viene il vento (lo stesso che muove i mantelli)

static var _quote := {}            # mappa → le quote del terreno in un'immagine
var _cose := {}                    # nome → {n: MultiMeshInstance3D, m: ShaderMaterial, quante, scorso}
var _mappa := "?"


## `m`: i valori del tempo che fa adesso (Cielo.m); `qui`: chi gioca; `fermo`: dentro una Prova non piove.
func aggiorna(dt: float, m: Dictionary, qui: Vector3, lampo: float, fermo: bool) -> void:
	var vento := float(m.vento)
	var ora := float(Time.get_ticks_msec()) / 1000.0
	var raffica := vento * (1.0 + 0.30 * sin(ora * 0.71) + 0.22 * sin(ora * 1.93 + 1.0))
	var quanto := {}
	for c in COSE:
		quanto[c] = 0.0 if fermo else float(m[c])
	var mappa: String = Mappe.mappa_a(qui.x, qui.z)
	if mappa != _mappa:
		_mappa = mappa
		for c in _cose:
			_terra(_cose[c].m)
	_cosa("pioggia", quanto.pioggia, SOFFIA * raffica * 9.0 + Vector3(0, -27.0, 0), 0.25 + 0.5 * vento, dt, qui, lampo)
	_cosa("neve", quanto.neve, SOFFIA * (raffica * 8.5 + 0.35) + Vector3(0, -1.35 - 1.5 * vento, 0), 0.7 * vento, dt, qui, lampo)
	_cosa("cenere", quanto.cenere, SOFFIA * (raffica * 3.0 + 0.45) + Vector3(0, -0.72, 0), 0.0, dt, qui, lampo)
	_cosa("sabbia", quanto.sabbia, SOFFIA * (6.0 + raffica * 13.0) + Vector3(0, -0.6, 0), 0.85, dt, qui, lampo)
	_cosa("petali", quanto.petali, SOFFIA * (raffica * 5.0 + 0.5) + Vector3(0, -0.95, 0), 0.0, dt, qui, lampo)
	_cosa("schizzi", quanto.pioggia, Vector3.ZERO, 0.0, dt, qui, lampo)
	# la polvere corre rasente da un vento medio in su: neve nella bufera, sabbia nella Distesa
	var rena: float = maxf(quanto.sabbia, smoothstep(0.35, 1.0, vento) * quanto.neve)
	_cosa("lingue", rena, SOFFIA * (4.0 + raffica * 9.0), 0.0, dt, qui, lampo)
	if _cose.has("lingue"):
		_cose.lingue.m.set_shader_parameter("tinta", Vector3(1.55, 1.58, 1.62) if quanto.neve > quanto.sabbia else Vector3(1.22, 1.18, 1.05))
		_cose.lingue.m.set_shader_parameter("forza", 0.35 + 0.65 * rena)


func _cosa(nome: String, quanto: float, verso: Vector3, folata: float, dt: float, qui: Vector3, lampo: float) -> void:
	if quanto <= 0.02:
		if _cose.has(nome):
			_cose[nome].n.visible = false
		return
	if not _cose.has(nome):
		_cose[nome] = _fai(nome)
	var c: Dictionary = _cose[nome]
	var n: MultiMeshInstance3D = c.n
	n.visible = true
	n.global_position = qui
	n.multimesh.visible_instance_count = int(ceilf(float(c.quante) * clampf(quanto, 0.0, 1.0) * [0.45, 0.75, 1.0][clampi(Impostazioni.qualita, 0, 2)]))
	# i passi del vento si sommano qui, e si richiudono dopo sedici scatole: le velocità di ognuna sono a sedicesimi
	var giro: Vector3 = c.giro
	var s: Vector3 = c.scorso + verso * dt
	c.scorso = Vector3(fposmod(s.x, giro.x), fposmod(s.y, giro.y), fposmod(s.z, giro.z))
	var mat: ShaderMaterial = c.m
	mat.set_shader_parameter("aria", Tenebra.aria_ora)
	mat.set_shader_parameter("lampo", lampo)
	mat.set_shader_parameter("scorso", c.scorso)
	mat.set_shader_parameter("verso", verso)
	mat.set_shader_parameter("folata", folata)


func _fai(nome: String) -> Dictionary:
	var mat := ShaderMaterial.new()
	var mesh: PrimitiveMesh = QuadMesh.new()
	var quante := 0
	var giro := Vector3.ONE * 16.0 * 40.0
	match nome:
		"schizzi":
			mat.shader = preload("res://shader/antico_schizzi.gdshader")
			quante = SCHIZZI
		"lingue":
			mat.shader = preload("res://shader/antico_radente.gdshader")
			var p := PlaneMesh.new()          # a fette per il lungo: deve seguire le gobbe
			p.subdivide_depth = 11
			p.subdivide_width = 1
			mesh = p
			quante = LINGUE
		_:
			mat.shader = preload("res://shader/antico_tempo.gdshader")
			mat.set_shader_parameter("genere", int(COSE[nome].genere))
			mat.set_shader_parameter("scatola", COSE[nome].scatola)
			quante = int(COSE[nome].quante)
			giro = (COSE[nome].scatola as Vector3) * 16.0
	_terra(mat)
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = quante
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-45, -30, -45), Vector3(90, 70, 90))
	n.set_meta("antico", true)
	add_child(n)
	return {"n": n, "m": mat, "quante": quante, "scorso": Vector3.ZERO, "giro": giro}


## Le quote del terreno della mappa in cui si è, per gli schizzi e per quello che corre rasente.
func _terra(mat: ShaderMaterial) -> void:
	var defs := Mappe.definizioni()
	if _mappa != "" and defs.has(_mappa):
		var g: Dictionary = defs[_mappa].griglia
		if not _quote.has(_mappa):
			_quote[_mappa] = _immagine(Mappe.griglia(_mappa), int(g.lato))
		mat.set_shader_parameter("quote_mappa", _quote[_mappa])
		mat.set_shader_parameter("quote_da", Vector2(float(g.x0), float(g.z0)))
		mat.set_shader_parameter("quote_passo", float(g.passo))
		mat.set_shader_parameter("quote_lato", float(g.lato))
		var t: Dictionary = defs[_mappa].get("terreno", {})
		mat.set_shader_parameter("quote_acqua", float(t.acqua) if t.has("acqua") else -1000.0)
	elif Dati.lato_h > 0:
		if not _quote.has(""):
			_quote[""] = _immagine(Dati.altezze, Dati.lato_h)
		mat.set_shader_parameter("quote_mappa", _quote[""])
		mat.set_shader_parameter("quote_da", Vector2(-Dati.meta, -Dati.meta))
		mat.set_shader_parameter("quote_passo", Dati.passo_h)
		mat.set_shader_parameter("quote_lato", float(Dati.lato_h))
		mat.set_shader_parameter("quote_acqua", -0.05)


static func _immagine(alt: PackedFloat32Array, lato: int) -> ImageTexture:
	if alt.size() < lato * lato or lato <= 0:
		return null
	return ImageTexture.create_from_image(Image.create_from_data(lato, lato, false, Image.FORMAT_RF, alt.to_byte_array()))
