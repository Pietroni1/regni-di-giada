class_name Corvi
extends Node3D
## Vita d'ambiente del mondo aperto: stormi di corvi che girano sopra i posti più cupi (carcasse, archi, statue), corvi
## appollaiati su rami, lapidi e colonne che volano via gracchiando quando ci si avvicina, pipistrelli che escono col buio.
## Gli stormi e i pipistrelli sono due MultiMesh animati dallo shader (shader/corvo.gdshader): nessun conto per fotogramma.
## I posatoi e i posti cupi li annota scenografia.gd.

const FUGA_M := 10.0            # a questa distanza dalla visuale il corvo appollaiato vola via
const RITORNO_S := 45.0

var _posati: MultiMesh
var _dove: Array[Vector3] = []
var _via: Array[float] = []         # secondi che mancano al ritorno (0 = è sul posatoio)
var _conta := 0.0
var _propri := false               # true: usa `_cupi` e `_posatoi` al posto di quelli della scenografia
var _cupi: Array = []
var _posatoi: Array = []
var _mat_libero: ShaderMaterial
static var _mesh_volo: ArrayMesh
static var _mesh_posato: ArrayMesh


static func crea(mondo: Node3D) -> void:
	var c := Corvi.new()
	c.name = "Corvi"
	mondo.add_child(c)


## Corvi e pipistrelli per un posto che non è il mondo dei regni (le mappe lontane): posti cupi e posatoi dati qui.
static func crea_in(genitore: Node3D, cupi: Array, posatoi: Array) -> void:
	var c := Corvi.new()
	c.name = "Corvi"
	c._propri = true
	c._cupi = cupi
	c._posatoi = posatoi
	genitore.add_child(c)


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	# stormi sopra un posto cupo su due
	var voci: Array = []
	var pipistrelli: Array = []
	var cupi: Array = _cupi if _propri else Scenografia.cupi
	var posatoi: Array = _posatoi if _propri else Scenografia.posatoi
	for i in range(cupi.size()):
		var c: Vector3 = cupi[i]
		if i % 2 == 0:
			var quanti := rng.randi_range(4, 8)
			var verso := -1.0 if rng.randf() < 0.5 else 1.0
			for k in range(quanti):
				voci.append([c + Vector3(rng.randf_range(-3, 3), rng.randf_range(9.0, 17.0), rng.randf_range(-3, 3)),
						Color(rng.randf(), rng.randf_range(5.0, 13.0), verso * rng.randf_range(0.35, 0.6), rng.randf_range(0.6, 2.0)), rng.randf_range(0.8, 1.2)])
		else:
			for k in range(rng.randi_range(5, 9)):
				pipistrelli.append([c + Vector3(rng.randf_range(-2, 2), rng.randf_range(3.5, 7.5), rng.randf_range(-2, 2)),
						Color(rng.randf(), rng.randf_range(2.0, 6.5), (-1.0 if k % 2 == 0 else 1.0) * rng.randf_range(1.1, 2.0), rng.randf_range(0.8, 1.8)), rng.randf_range(0.45, 0.65)])
	_stormo(voci, _materiale(Color(0.03, 0.03, 0.04), 8.5, 0.3, false))
	_stormo(pipistrelli, _materiale(Color(0.05, 0.03, 0.06), 17.0, 0.22, true))
	# corvi appollaiati: uno ogni due posatoi
	for i in range(posatoi.size()):
		if i % 2 == 0:
			_dove.append(posatoi[i])
			_via.append(0.0)
	if _dove.is_empty():
		return
	_posati = MultiMesh.new()
	_posati.transform_format = MultiMesh.TRANSFORM_3D
	_posati.mesh = _posato()
	_posati.instance_count = _dove.size()
	for i in range(_dove.size()):
		_posati.set_instance_transform(i, _su_posatoio(i))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _posati
	mi.material_override = Edifici.mat(Color(0.035, 0.035, 0.045), 0.75)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_mat_libero = _materiale(Color(0.03, 0.03, 0.04), 13.0, 0.34, false)
	_mat_libero.set_shader_parameter("orbita", false)


func _su_posatoio(i: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, float(i) * 2.4), _dove[i])


static func _materiale(colore: Color, battito: float, ampiezza: float, solo_notte: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/corvo.gdshader")
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("battito", battito)
	m.set_shader_parameter("ampiezza", ampiezza)
	m.set_shader_parameter("solo_notte", solo_notte)
	return m


func _stormo(voci: Array, mat: Material) -> void:
	if voci.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _volo()
	mm.instance_count = voci.size()
	for i in range(voci.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(voci[i][2])), voci[i][0]))
		mm.set_instance_custom_data(i, voci[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 24.0
	add_child(mi)


## L'uccello in volo: corpo a fuso, coda, due ali a due tratti (UV.x = 0 al corpo, 1 in punta). Muso verso +z.
static func _volo() -> ArrayMesh:
	if _mesh_volo != null:
		return _mesh_volo
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(a: Vector3, ua: float, b: Vector3, ub: float, c: Vector3, uc: float) -> void:
		for coppia in [[a, ua], [b, ub], [c, uc]]:
			st.set_uv(Vector2(coppia[1], 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(coppia[0])
	# corpo e coda
	tri.call(Vector3(0, 0, 0.32), 0.0, Vector3(0.07, 0, 0), 0.0, Vector3(-0.07, 0, 0), 0.0)
	tri.call(Vector3(0.07, 0, 0), 0.0, Vector3(0, 0, -0.34), 0.0, Vector3(-0.07, 0, 0), 0.0)
	tri.call(Vector3(0, 0, -0.2), 0.0, Vector3(0.09, 0, -0.42), 0.0, Vector3(-0.09, 0, -0.42), 0.0)
	# ali
	for sx in [-1.0, 1.0]:
		tri.call(Vector3(sx * 0.05, 0, 0.12), 0.0, Vector3(sx * 0.42, 0, 0.1), 0.5, Vector3(sx * 0.05, 0, -0.14), 0.0)
		tri.call(Vector3(sx * 0.42, 0, 0.1), 0.5, Vector3(sx * 0.4, 0, -0.16), 0.5, Vector3(sx * 0.05, 0, -0.14), 0.0)
		tri.call(Vector3(sx * 0.42, 0, 0.1), 0.5, Vector3(sx * 0.82, 0, -0.06), 1.0, Vector3(sx * 0.4, 0, -0.16), 0.5)
	_mesh_volo = st.commit()
	return _mesh_volo


## Il corvo appollaiato: corpo, testa col becco, coda. Becco verso +z.
static func _posato() -> ArrayMesh:
	if _mesh_posato != null:
		return _mesh_posato
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corpo := SphereMesh.new()
	corpo.radius = 0.1
	corpo.height = 0.2
	corpo.radial_segments = 6
	corpo.rings = 3
	st.append_from(corpo, 0, Transform3D(Basis(Vector3.RIGHT, -0.5).scaled(Vector3(1.0, 1.0, 1.7)), Vector3(0, 0.14, 0)))
	st.append_from(corpo, 0, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.62), Vector3(0, 0.3, 0.1)))
	var becco := CylinderMesh.new()
	becco.top_radius = 0.0
	becco.bottom_radius = 0.025
	becco.height = 0.1
	becco.radial_segments = 4
	becco.rings = 1
	st.append_from(becco, 0, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.29, 0.2)))
	var coda := BoxMesh.new()
	coda.size = Vector3(0.09, 0.015, 0.2)
	st.append_from(coda, 0, Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(0, 0.07, -0.19)))
	_mesh_posato = st.commit()
	return _mesh_posato


func _process(dt: float) -> void:
	if _posati == null:
		return
	_conta -= dt
	if _conta > 0.0:
		return
	var passo := 0.3 - _conta
	_conta = 0.3
	var cam := get_viewport().get_camera_3d()
	if cam == null or not is_visible_in_tree():
		return
	var qui := cam.global_position
	for i in range(_dove.size()):
		if _via[i] > 0.0:
			_via[i] -= passo
			if _via[i] <= 0.0:
				if qui.distance_to(_dove[i]) < 28.0:
					_via[i] = 8.0                      # torna solo quando non c'è nessuno vicino
				else:
					_via[i] = 0.0
					_posati.set_instance_transform(i, _su_posatoio(i))
		elif qui.distance_to(_dove[i]) < FUGA_M:
			_via[i] = RITORNO_S
			_posati.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), _dove[i] + Vector3(0, -50, 0)))
			_vola_via(_dove[i], qui)


## Il corvo spaventato: si alza battendo le ali e si allontana da chi arriva, poi sparisce.
func _vola_via(da: Vector3, spavento: Vector3) -> void:
	var u := MeshInstance3D.new()
	u.mesh = _volo()
	var m := _mat_libero.duplicate() as ShaderMaterial
	m.set_shader_parameter("fase_libera", randf())
	u.material_override = m
	u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(u)
	var via := Vector3(da.x - spavento.x, 0, da.z - spavento.z)
	if via.length() < 0.1:
		via = Vector3(1, 0, 0)
	via = via.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6))
	u.global_position = da
	u.look_at_from_position(da, da - via, Vector3.UP)      # il muso (+z) nel verso della fuga
	var arrivo := da + via * randf_range(26.0, 38.0) + Vector3(0, randf_range(11.0, 17.0), 0)
	var t := create_tween()
	t.tween_property(u, "global_position", arrivo, randf_range(4.2, 5.5)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_callback(u.queue_free)
	Suoni.suona("corvo", -8.0, randf_range(0.85, 1.15))
