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
static var _quadri: Dictionary = {}          # larghezza → quadrato: lo shader del fuoco gira il quadrato verso chi guarda e non legge la scala di lato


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
	for i in range(2):
		lingua(colore, genitore, dove + Vector3(0.05 * i, -0.03, -0.04 * i), alta * (1.0 if i == 0 else 0.68), vista, colore.r * 3.0 + 0.37 * i, 1.0)


## L'alone tondo di una fiammella (o di un mazzetto di candele), largo `largo` metri. `davanti`: se il lume sta in una nicchia, da che parte è aperta (negli assi del
## genitore): da dietro non si vede.
static func alone(colore: Color, genitore: Node3D, dove: Vector3, largo := 0.8, vista := 70.0, davanti := Vector3.ZERO) -> void:
	if not _quadri.has(-1.0):
		_quadri[-1.0] = QuadMesh.new()
	var nicchia := davanti != Vector3.ZERO
	var k := "alone%s%s" % [colore.to_html(), nicchia]
	if not _fiamme.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/alone_lume.gdshader")
		m.set_shader_parameter("colore", colore)
		m.set_shader_parameter("nicchia", 1.0 if nicchia else 0.0)
		_fiamme[k] = m
	var s := Statue.new()
	s.mesh = _quadri[-1.0]
	s.material_override = _fiamme[k]
	s.rotation.y = atan2(davanti.x, davanti.z)
	s.scale = Vector3.ONE * largo
	s.position = dove
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visibility_range_end = vista
	genitore.add_child(s)


## Una lingua sola, col piede in `dove`: basta per una candela. `larga` in metri (0 = in proporzione).
static func lingua(colore: Color, genitore: Node3D, dove: Vector3, alta := 0.1, vista := 70.0, fase := 0.0, larga := 0.0) -> void:
	var lato := snappedf(larga if larga > 0.0 else alta * 0.62, 0.001)
	if not _quadri.has(lato):
		var nuovo := QuadMesh.new()
		nuovo.size = Vector2(lato, 1.0)
		_quadri[lato] = nuovo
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
	var s := Statue.new()
	s.mesh = _quadri[lato]
	s.material_override = _fiamme[k]
	s.scale = Vector3(1.0, alta, 1.0)
	s.position = dove + Vector3(0, alta * 0.5, 0)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.visibility_range_end = vista
	s.set_instance_shader_parameter("fase", fase)
	genitore.add_child(s)
