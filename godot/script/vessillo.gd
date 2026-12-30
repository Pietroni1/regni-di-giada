class_name Vessillo
extends Node3D
## Lo stendardo di una casata: asta, punta, traversa (tools/effetti/vessillo.py) e il telo con lo stemma (vessillo.gdshader). `c` = { n nome, s stemma, g grado } come lo manda il server.
##   Vessillo.crea(c, "piantato")     quello che chiama gli altri: si pianta con un colpo e il telo si srotola (`pianta`)
##   Vessillo.crea(c, "sala")         davanti alla sala grande del villaggio, sul suo zoccolo
##   Vessillo.crea(c, "sella")        dietro la sella; `corri(quanto)` lo distende all'indietro
##   Vessillo.crea(c, "insegna")      appeso a un banco del mercato: solo la traversa e il telo, dall'origine in giù

const SH := preload("res://shader/vessillo.gdshader")
const MISURA := 3.0
## alto dell'asta, telo largo e alto (metri)
const TIPI := {"piantato": [3.9, 1.15, 2.15], "sala": [5.4, 1.50, 3.05], "sella": [2.05, 0.66, 1.12], "insegna": [0.0, 0.46, 0.80]}
const RICETTE := {
	"puntale": [["9aa3ae", 0.75, 0.36, 0.0, 0], ["b98c4a", 0.80, 0.36, 0.0, 0], ["8e1a16", 0.0, 0.9, 0.0, 6]],
	"traversa": [["3a2216", 0.0, 0.6, 0.0, 3], ["b98c4a", 0.80, 0.36, 0.0, 0], ["8e1a16", 0.0, 0.85, 0.0, 1]],
	"asta": [["1c1512", 0.0, 0.35, 0.0, 3], ["b98c4a", 0.80, 0.36, 0.0, 0], ["b98c4a", 0.80, 0.36, 0.0, 0]],
	"zoccolo": [["6d675f", 0.0, 0.9, 0.0, 2], ["8a6a3a", 0.70, 0.45, 0.0, 0], ["47523a", 0.0, 0.95, 0.0, 2]],
	"staffa": [["4a2f1e", 0.0, 0.75, 0.0, 3], ["b98c4a", 0.80, 0.36, 0.0, 0], ["b98c4a", 0.80, 0.36, 0.0, 0]],
}

var telo: MeshInstance3D
var _corsa := 0.0

static var _forme := {}
static var _mat := {}
static var _quadro: QuadMesh


static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/vessillo.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme.get(nome)


static func materia(nome: String) -> ShaderMaterial:
	if not _mat.has(nome):
		var m := ShaderMaterial.new()
		m.shader = OggettoTerra.SH
		for i in 3:
			var r: Array = RICETTE[nome][i]
			m.set_shader_parameter(["prima", "seconda", "terza"][i], Color(String(r[0])))
			m.set_shader_parameter(["prima_com", "seconda_com", "terza_com"][i], Vector4(r[1], r[2], r[3], r[4]))
		_mat[nome] = m
	return _mat[nome]


static func crea(c: Dictionary, tipo := "piantato") -> Vessillo:
	var v := Vessillo.new()
	v._costruisci(c, tipo)
	return v


func _costruisci(c: Dictionary, tipo: String) -> void:
	var mis: Array = TIPI[tipo]
	var alto: float = mis[0]
	var da := 0.0
	if tipo == "sala":
		da = 0.46                         # lo zoccolo c'è già: è un elemento del villaggio (`pietra`)
	elif tipo == "sella":
		_pezzo("staffa", Vector3.ZERO)
	var grosso := {"piantato": 1.0, "sala": 1.35, "sella": 0.62, "insegna": 0.5}[tipo] as float
	if tipo != "insegna":
		var asta := _pezzo("asta", Vector3(0, da, 0))
		asta.scale = Vector3(MISURA * grosso, alto - da, MISURA * grosso)
		_pezzo("puntale", Vector3(0, alto - 0.02, 0), {"piantato": 1.0, "sala": 1.3, "sella": 0.55}[tipo])
	var largo: float = mis[1]
	var su := alto - {"piantato": 0.36, "sala": 0.44, "sella": 0.20, "insegna": 0.0}[tipo] as float
	var tr := _pezzo("traversa", Vector3(0, su, 0))
	tr.scale = Vector3(largo / 0.385, MISURA * grosso, MISURA * grosso)          # la traversa è larga 0,385 fra gli anelli estremi: si allunga quanto il telo
	if _quadro == null:
		_quadro = QuadMesh.new()
		_quadro.size = Vector2.ONE
		_quadro.center_offset = Vector3(0, -0.5, 0)
		_quadro.subdivide_width = 11
		_quadro.subdivide_depth = 21
	telo = MeshInstance3D.new()
	telo.mesh = _quadro
	telo.material_override = _stoffa()
	telo.position = Vector3(0, su - 0.075 * grosso, 0.055 * grosso)
	telo.scale = Vector3(largo, float(mis[2]), 1.0)
	telo.extra_cull_margin = 1.6
	telo.visibility_range_end = 170.0
	add_child(telo)
	vesti(c)


## La pietra che tiene l'asta degli stendardi davanti alla sala.
static func pietra() -> Node3D:
	var g := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = forma("zoccolo")
	mi.material_override = materia("zoccolo")
	mi.scale = Vector3.ONE * MISURA
	mi.visibility_range_end = 90.0
	g.add_child(mi)
	return g


## Cambia stemma (e frangia) senza rifarlo.
func vesti(c: Dictionary) -> void:
	var s: Array = c.get("s", [0, 0, 2, 4])
	telo.set_instance_shader_parameter("campo", _lineare(Stemma.tinta(int(s[2]))))
	telo.set_instance_shader_parameter("segno", _lineare(Stemma.tinta(int(s[3]))))
	telo.set_instance_shader_parameter("stemma", Vector2(int(s[0]), int(s[1])))
	telo.set_instance_shader_parameter("frangia", 1.0 if int(c.get("g", 1)) >= int(Dati.gioco.CASATA.frangia) else 0.0)


static func _lineare(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


static func _stoffa() -> ShaderMaterial:
	if not _mat.has("stoffa"):
		var m := ShaderMaterial.new()
		m.shader = SH
		m.set_shader_parameter("tavola", Stemma.TAVOLA)
		_mat["stoffa"] = m
	return _mat["stoffa"]


func _pezzo(nome: String, dove: Vector3, k := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = forma(nome)
	mi.material_override = materia(nome)
	mi.position = dove
	mi.scale = Vector3.ONE * MISURA * k
	mi.visibility_range_end = 120.0
	mi.set_instance_shader_parameter("spinta", 0.0)
	add_child(mi)
	return mi


## In sella: quanto si corre, da 0 a 1. Ci arriva piano, sennò il telo scatta.
func corri(quanto: float, dt: float) -> void:
	var k := lerpf(_corsa, clampf(quanto, 0.0, 1.0), 1.0 - exp(-dt * 2.6))
	if absf(k - _corsa) < 0.0005:
		return
	_corsa = k
	telo.set_instance_shader_parameter("corsa", maxf(k, 0.02))


## Cade dall'alto, si pianta, e il telo si srotola.
func pianta() -> void:
	telo.set_instance_shader_parameter("nasce", 0.02)
	position.y = 3.2
	var t := create_tween()
	t.tween_property(self, "position:y", -0.12, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		Suoni.qui("martello", global_position, -2.0, 0.82)
		Suoni.qui("terra", global_position, -5.0, 0.9))
	t.tween_property(self, "rotation:z", 0.05, 0.06)
	t.tween_property(self, "rotation:z", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(func(k: float) -> void: telo.set_instance_shader_parameter("nasce", k), 0.02, 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
