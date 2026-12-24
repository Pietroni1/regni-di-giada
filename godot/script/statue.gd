class_name Statue
extends MeshInstance3D
## Le statue scolpite di modelli/statue.glb (tools/effetti/statue.py), coi piedi a y = 0 e la faccia verso +Z, a grandezza vera.
##     var re := Statue.crea("re_corpo", {"colore": Color(0.34, 0.33, 0.37)})
## È una mesh con uno script apposta: `Edifici.fondi` salta le mesh che ne hanno uno, e la statua tiene i suoi livelli di dettaglio (fusa col resto
## li perderebbe, e da lontano peserebbe come da vicino).

const SHADER := preload("res://shader/scolpita.gdshader")

static var _forme: Dictionary = {}
static var _materie: Dictionary = {}
static var _pelle: Texture2D
static var _fiamme: Dictionary = {}
static var _quadro: QuadMesh


static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/statue.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme[nome]


## La pietra dipinta (parametro `pelle` di scolpita.gdshader, con `forza_pelle`): colpi di scalpello, scaglie, buchi del gelo, licheni.
static func pelle() -> Texture2D:
	if _pelle == null:
		_pelle = Mondo._immagine("res://texture/pietra.png")
	return _pelle


## Un materiale per ogni ricetta (i nomi sono quelli dello shader), riusato da tutte le statue uguali.
static func materia(ricetta: Dictionary) -> ShaderMaterial:
	var k := str(ricetta)
	if not _materie.has(k):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		for c in ricetta:
			m.set_shader_parameter(c, ricetta[c])
		_materie[k] = m
	return _materie[k]


## `vista`: oltre questi metri non si disegna (0 = sempre). Le pietre comuni stanno in RICETTE; una ricetta si può anche scrivere sul posto.
static func crea(nome: String, ricetta: Dictionary, genitore: Node3D = null, dove := Vector3.ZERO, giro := 0.0, misura := 1.0, vista := 0.0) -> Statue:
	var s := Statue.new()
	s.name = nome
	s.mesh = forma(nome)
	s.material_override = materia(ricetta)
	s.position = dove
	s.rotation.y = giro
	s.scale = Vector3.ONE * misura
	s.visibility_range_end = vista
	if genitore != null:
		genitore.add_child(s)
	return s


## La fiamma fredda di una ciotola: due lingue vive (fuoco.gdshader), alte `alta` metri, senza luce vera: ce ne sono tante sparse per il mondo.
static func fiammella(colore: Color, genitore: Node3D, dove: Vector3, alta := 0.5, vista := 120.0) -> void:
	if _quadro == null:
		_quadro = QuadMesh.new()
		_quadro.size = Vector2.ONE
	var k := colore.to_html()
	if not _fiamme.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/fuoco.gdshader")
		m.set_shader_parameter("colore", colore)
		m.set_shader_parameter("cuore", colore.lerp(Color.WHITE, 0.75))
		m.set_shader_parameter("punta", colore.darkened(0.55))
		m.set_shader_parameter("velocita", 0.6)
		m.set_shader_parameter("forza", 1.5)
		_fiamme[k] = m
	for i in range(2):
		var s := Statue.new()
		s.mesh = _quadro
		s.material_override = _fiamme[k]
		var a := alta * (1.0 if i == 0 else 0.68)
		s.scale = Vector3(a * 0.62, a, 1.0)
		s.position = dove + Vector3(0.05 * i, a * 0.5 - 0.03, -0.04 * i)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s.visibility_range_end = vista
		s.set_instance_shader_parameter("fase", colore.r * 3.0 + 0.37 * i)
		genitore.add_child(s)
