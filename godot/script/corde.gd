class_name Corde
extends MeshInstance3D
## I fili di luce della Cadenza (cadenza.gd): ogni tecnica a tempo ne tende uno attorno a chi si è scelto, da terra fin sopra la testa, e lo fa vibrare.
## Quando il finale a tempo arriva si serrano tutti insieme addosso al nemico e sbocciano in un loto d'oro, un petalo per filo; se si inciampa saltano in cima e ricadono come fruste.
## Si contano a colpo d'occhio: quanti fili, tanto più forte la chiusa. Un disegno solo: dove passano lo calcola lo shader (corde.gdshader), qui si tengono i tempi.
## Li muove SegnoBersaglio, che sta già sotto i piedi del nemico. Quando il finale parte, quelli che sta per chiudere si staccano da lui e restano col nemico
## colpito (`stacca`): la serie nuova comincia prima che il colpo arrivi, e il bersaglio intanto può cambiare.

const QUANTE := 5
const PASSI := 46
const DURANO := 4.2                   # secondi senza un filo nuovo dopo i quali si ritirano da sé (sul server la serie è scaduta: CADENZA.tiene)

static var _nastri: ArrayMesh

var _mat := ShaderMaterial.new()
var _tese := PackedFloat32Array([0, 0, 0, 0, 0])
var _pizzico := PackedFloat32Array([0, 0, 0, 0, 0])
var _oro := PackedFloat32Array([0, 0, 0, 0, 0])
var _accese := 0                       # quante ce ne devono essere
var _serra := -1.0                     # secondi da quando si serrano (−1 = no)
const SERRANO := 0.12                  # … quanto ci mettono, e per quanto il fiore resta aperto
const FIORE := 0.62
var _cade := -1.0                      # … da quando cadono
var _vive := 0.0                       # … quanto restano ancora tese
var _col: Node3D                       # staccate: con chi stanno
var _come := []                        # … e com'erano messe: giro, raggio, alto, petto, quote


func _init() -> void:
	if _nastri == null:
		_nastri = _fai()
	mesh = _nastri
	_mat.shader = load("res://shader/corde.gdshader")
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-10, -4, -10), Vector3(20, 16, 20))
	visible = false


func _ready() -> void:
	set_process(_col != null)          # (prima di qui Godot non ascolta: chi ha un `_process` parte acceso)


func tinta(c: Color) -> void:
	_mat.set_shader_parameter("colore", c)


## Il filo numero `quale` (da 1): si tende, gli altri fremono appena. `precisa` = d'oro.
func tendi(quale: int, precisa: bool) -> void:
	if _cade >= 0.0 or _serra >= 0.0:
		_spegni()
	_accese = clampi(quale, 0, QUANTE)
	_vive = DURANO
	for i in range(QUANTE):
		if i == _accese - 1:
			_pizzico[i] = 1.0
			_oro[i] = 1.0 if precisa else 0.0
		elif i < _accese:
			_pizzico[i] = maxf(_pizzico[i], 0.30)
	if quale > QUANTE:                 # oltre la quinta non se ne tendono altre: vibrano tutte
		for i in range(QUANTE):
			_pizzico[i] = maxf(_pizzico[i], 0.6)


func serra() -> void:
	if _accese > 0 and _cade < 0.0:
		_serra = 0.0


func cadi() -> void:
	if _accese > 0 and _serra < 0.0:
		_cade = 0.0


## La serie è finita: da qui vanno da sole, attorno a `chi`, finché il colpo non arriva (`serra`) o non passa troppo tempo.
func stacca(chi: Node3D) -> void:
	_col = chi
	_vive = 1.8
	if chi != null:
		global_position = chi.global_position
	set_process(true)


func _process(dt: float) -> void:
	if is_instance_valid(_col) and _serra < 0.0:
		global_position = _col.global_position
	if not _come.is_empty():
		avanza(dt, _come[0], _come[1], _come[2], _come[3], _come[4])
	if not visible:
		queue_free()


func quante() -> int:
	return _accese if _serra < 0.0 and _cade < 0.0 else 0


func _spegni() -> void:
	_accese = 0
	_serra = -1.0
	_cade = -1.0
	_tese.fill(0.0)
	_pizzico.fill(0.0)
	_oro.fill(0.0)


## A ogni fotogramma, da SegnoBersaglio. `quote` = il suolo sotto le corde; `forza` = quanto si è dentro (0…1).
func avanza(dt: float, giro: float, raggio: float, alto: float, petto: float, quote: PackedFloat32Array) -> void:
	_come = [giro, raggio, alto, petto, quote]
	if _accese == 0 and _tese[0] <= 0.0:
		visible = false
		return
	visible = true
	_vive -= dt
	if _vive <= 0.0 and _serra < 0.0 and _cade < 0.0:
		_accese = 0
	for i in range(QUANTE):
		_tese[i] = move_toward(_tese[i], 1.0 if i < _accese else 0.0, dt / (0.10 if i < _accese else 0.2))
		_pizzico[i] = maxf(0.0, _pizzico[i] * exp(-dt * 6.5) - dt * 0.05)
	if _serra >= 0.0:
		_serra += dt
		if _serra > SERRANO + FIORE:
			_spegni()
			visible = false
			return
	if _cade >= 0.0:
		_cade += dt
		if _cade > 0.78:
			_spegni()
			visible = false
			return
	_mat.set_shader_parameter("tese", _tese)
	_mat.set_shader_parameter("pizzico", _pizzico)
	_mat.set_shader_parameter("oro", _oro)
	_mat.set_shader_parameter("giro", giro)
	_mat.set_shader_parameter("raggio", raggio)
	_mat.set_shader_parameter("alto", alto)
	_mat.set_shader_parameter("petto", petto)
	_mat.set_shader_parameter("quote_a", Vector4(quote[0], quote[1], quote[2], quote[3]))
	_mat.set_shader_parameter("quota_b", quote[4])
	_mat.set_shader_parameter("serra", ease(clampf(_serra / (SERRANO * 0.8), 0.0, 1.0), 2.4) if _serra >= 0.0 else 0.0)
	_mat.set_shader_parameter("sboccia", clampf((_serra - SERRANO) / FIORE, 0.0, 1.0) if _serra > SERRANO else 0.0)
	_mat.set_shader_parameter("quanti", float(maxi(_accese, 1)))
	_mat.set_shader_parameter("cade", clampf(_cade / 0.76, 0.0, 1.0) if _cade >= 0.0 else 0.0)


static func _fai() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(QUANTE):
		st.set_color(Color(i / 8.0, 0, 0))
		for k in range(PASSI):
			var a := float(k) / PASSI
			var b := float(k + 1) / PASSI
			for v in [[-1.0, a], [1.0, a], [1.0, b], [-1.0, a], [1.0, b], [-1.0, b]]:
				st.set_uv(Vector2(v[0], v[1]))
				st.add_vertex(Vector3.ZERO)
	return st.commit()
