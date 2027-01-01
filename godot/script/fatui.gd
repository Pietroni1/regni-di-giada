class_name Fatui
extends Node3D
## I fuochi fatui di un luogo: fiamme fredde che di notte girano piano, ognuna attorno al suo posto. Con chi arriva sono timide e curiose: si scostano, restano a
## qualche passo e intanto gli si fanno attorno; quando se ne va tornano a casa. Le prime due portano la luce vera del luogo, così le ombre delle pietre si muovono
## con loro. Di giorno non ci sono. Le coordinate sono quelle del nodo che li tiene.
##   n.add_child(Fatui.crea([Vector3(-3, 1.2, -2), …]))

const COLORE := Color(0.26, 0.94, 0.76)
const LUME := Color(0.74, 0.78, 0.44)          # la luce che gettano: il giallo verde del legno marcio, come le loro fiamme (antico_fatuo.gdshader); con quella turchese il campo era una piscina
const VISTA := 90.0
const DISCOSTI := 3.2             # a quanti metri stanno da chi passa
const CURIOSI := 13.0             # da quanto lontano lo notano

static var _forma: QuadMesh
static var _materie: Dictionary = {}
var _case: Array[Vector3] = []
var _corpi: Array[Node3D] = []
var _luci: Array[OmniLight3D] = []
var _t := 0.0


static func crea(case_: Array, colore := COLORE) -> Fatui:
	var f := Fatui.new()
	f.name = "Fatui"
	for i in range(case_.size()):
		var c := Node3D.new()
		c.position = case_[i]
		f.add_child(c)
		var grande := 0.62 + 0.14 * float((i * 2) % 3)
		var q := MeshInstance3D.new()
		q.mesh = _quadro()
		q.material_override = _materia(colore)
		q.scale = Vector3.ONE * grande
		q.set_instance_shader_parameter("fase", float(i) * 1.7)
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visibility_range_end = VISTA
		c.add_child(q)
		Statue.alone(colore.darkened(0.25), c, Vector3(0, -0.16 * grande, 0), 1.7 * grande + 0.5, VISTA)
		if i < 2:
			var l := OmniLight3D.new()
			l.light_color = LUME
			l.omni_range = 9.0
			l.distance_fade_enabled = true
			l.distance_fade_begin = 55.0
			l.distance_fade_length = 20.0
			c.add_child(l)
			f._luci.append(l)
		f._case.append(case_[i])
		f._corpi.append(c)
	f.visible = false
	return f


static func _quadro() -> QuadMesh:
	if _forma == null:
		_forma = QuadMesh.new()
	return _forma


static func _materia(colore: Color) -> ShaderMaterial:
	if not _materie.has(colore):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/fatuo.gdshader")
		m.set_shader_parameter("colore", colore)
		_materie[colore] = m
	return _materie[colore]


func _process(dt: float) -> void:
	var quanto := smoothstep(0.30, 0.75, Tenebra.buio)
	visible = quanto > 0.01
	if not visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > VISTA + 15.0:
		return
	_t += dt
	var chi := to_local(Tenebra.chi) if Tenebra.chi.is_finite() else Vector3(0, 0, 9999)
	for i in range(_corpi.size()):
		var c := _corpi[i]
		var a := _t * (0.16 + 0.05 * float(i % 3)) * (1.0 if i % 2 == 0 else -1.0) + float(i) * 2.4
		var meta := _case[i] + Vector3(cos(a) * 1.5, 0.22 * sin(_t * 0.9 + float(i) * 1.9), sin(a) * 1.1)
		var via := Vector2(meta.x - chi.x, meta.z - chi.z)
		var d := maxf(via.length(), 0.01)
		if d < CURIOSI:
			var vicino := chi + Vector3(via.x, 0, via.y) / d * (DISCOSTI + 0.5 * float(i % 4))
			meta = meta.lerp(Vector3(vicino.x, meta.y, vicino.z), 1.0 if d < DISCOSTI else 0.55 * smoothstep(CURIOSI, DISCOSTI + 2.0, d))
		c.position = c.position.lerp(meta, 1.0 - exp(-dt * (2.6 if d < DISCOSTI else 0.55)))
		c.scale = Vector3.ONE * maxf(quanto, 0.05)
		if i < _luci.size():
			_luci[i].light_energy = 2.5 * quanto * (0.88 + 0.08 * sin(_t * 7.3 + float(i)) + 0.04 * sin(_t * 17.0))
