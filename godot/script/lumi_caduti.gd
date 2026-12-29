class_name LumiCaduti
extends Node3D
## I lumi: da chi cade escono braci di vita (rosse) o di risorsa (del colore della classe). Stanno sospese dove il corpo è caduto; a chi gioca basta passarci vicino, e gli volano nel petto.
## Li decide il server (server/mano.js, `lasciaLumi`): ognuno vede e raccoglie solo le sue.

var gioco
var _qui := {}                            # id → { nodo, vita, fine }

static var _mesh: SphereMesh


func _init() -> void:
	top_level = true


static func tinta(vita: bool, classe: String) -> Color:
	return Color(1.0, 0.16, 0.22) if vita else {"lama": Color(1.0, 0.45, 0.12), "ombra": Color(1.0, 0.80, 0.20), "mietitore": Color(0.86, 0.30, 1.0), "negromante": Color(0.40, 1.0, 0.35)}.get(classe, Color(1.0, 0.8, 0.3))


func nasce(m: Dictionary) -> void:
	var vita := int(m.get("v", 0)) == 1
	var col := tinta(vita, String(gioco.classe))
	var n := Node3D.new()
	var giu := Dati.suolo(float(m.x), float(m.z))
	n.position = giu + Vector3(0, 0.75, 0)
	add_child(n)
	if _mesh == null:
		_mesh = SphereMesh.new()
		_mesh.radius = 0.13
		_mesh.height = 0.34
		_mesh.radial_segments = 14
		_mesh.rings = 7
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	var mat := Tecniche.mat(col, col.lightened(0.45), 0.85, 1.6, 7.0)
	mat.set_shader_parameter("fase", 0.3)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	TecnicheDestriero._lume(n, 1.0, Color(col, 0.42))
	# esce dal corpo con un salto e resta a mezz'aria, dondolando
	n.scale = Vector3.ONE * 0.05
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(n, "position:y", giu.y + 1.35, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "position:y", giu.y + 0.8, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_qui[int(m.id)] = {"nodo": n, "vita": vita, "fine": gioco.ora() + float(m.get("ms", 14000)), "col": col, "y": giu.y + 0.8}


func preso(id: int) -> void:
	if not _qui.has(id):
		return
	var q: Dictionary = _qui[id]
	_qui.erase(id)
	var n: Node3D = q.nodo
	Scoppi.torna(gioco.fx, n.global_position, randf() * TAU, gioco.me, q.col, 0.42, 0.10, func() -> void: gioco.lotta.lume(bool(q.vita)))
	n.queue_free()


func via() -> void:
	for id in _qui:
		(_qui[id].nodo as Node).queue_free()
	_qui.clear()


func _process(_dt: float) -> void:
	if _qui.is_empty():
		return
	var ora: float = gioco.ora()
	for id in _qui.keys():
		var q: Dictionary = _qui[id]
		var n: Node3D = q.nodo
		var resta: float = float(q.fine) - ora
		if resta <= 0.0:
			n.queue_free()
			_qui.erase(id)
		elif resta < 13300.0:                  # prima è ancora in salto
			n.position.y = float(q.y) + 0.10 * sin(ora * 0.003 + id)
			if resta < 1200.0:
				n.scale = Vector3.ONE * (resta / 1200.0)
