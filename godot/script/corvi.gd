class_name Corvi
extends Node3D
## Vita d'ambiente del mondo aperto: stormi di corvi che girano sopra i posti più cupi (carcasse, archi, statue), corvi
## appollaiati su rami, lapidi e colonne che volano via gracchiando quando ci si avvicina, pipistrelli che escono col buio.
## Gli stormi e i pipistrelli sono due MultiMesh animati dallo shader (shader/corvo.gdshader): nessun conto per fotogramma. Le tre forme (posato, volo,
## pipistrello) stanno in modelli/corvi.glb e le scolpisce tools/effetti/corvi.py.
## I posatoi e i posti cupi li annota scenografia.gd.

const FUGA_M := 10.0            # a questa distanza dalla visuale il corvo appollaiato vola via
const RITORNO_S := 45.0
const VISTA := 80.0             # un corvo fermo più lontano di così è un puntino: non si disegna (erano duecento, 352 mila triangoli in ogni fotogramma dei tre regni)
const PENNE := Color(0.13, 0.13, 0.16)
const MEMBRANA := Color(0.17, 0.11, 0.15)

var _posati: MultiMesh
var _dove: Array[Vector3] = []
var _via: Array[float] = []         # secondi che mancano al ritorno (0 = è sul posatoio)
var _vivi := PackedInt32Array()     # quelli che si disegnano adesso: sul posatoio e a portata d'occhio
var _conta := 0.0
var _propri := false               # true: usa `_cupi` e `_posatoi` al posto di quelli della scenografia
var _cupi: Array = []
var _posatoi: Array = []
var _mat_libero: ShaderMaterial
static var _forme: Dictionary = {}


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
	# stormi sopra un posto cupo su due, pipistrelli sopra l'altro; ognuno per conto suo, così si disegnano solo quelli che si vedono
	var penne := _materiale(PENNE, 8.5, 0.55, false)
	var membrana := _materiale(MEMBRANA, 17.0, 0.70, true)
	var cupi: Array = _cupi if _propri else Scenografia.cupi
	var posatoi: Array = _posatoi if _propri else Scenografia.posatoi
	for i in range(cupi.size()):
		var c: Vector3 = cupi[i]
		var voci: Array = []
		if i % 2 == 0:
			var quanti := rng.randi_range(4, 8)
			var verso := -1.0 if rng.randf() < 0.5 else 1.0
			for k in range(quanti):
				voci.append([c + Vector3(rng.randf_range(-3, 3), rng.randf_range(9.0, 17.0), rng.randf_range(-3, 3)),
						Color(rng.randf(), rng.randf_range(5.0, 13.0), verso * rng.randf_range(0.35, 0.6), rng.randf_range(0.6, 2.0)), rng.randf_range(0.8, 1.2)])
		else:
			for k in range(rng.randi_range(5, 9)):
				voci.append([c + Vector3(rng.randf_range(-2, 2), rng.randf_range(3.5, 7.5), rng.randf_range(-2, 2)),
						Color(rng.randf(), rng.randf_range(2.0, 6.5), (-1.0 if k % 2 == 0 else 1.0) * rng.randf_range(1.1, 2.0), rng.randf_range(0.8, 1.8)), rng.randf_range(0.45, 0.65)])
		if i % 2 == 0:
			_stormo(voci, forma("volo"), penne, 230.0)
		else:
			_stormo(voci, forma("pipistrello"), membrana, 130.0)
	# corvi appollaiati: uno ogni due posatoi
	for i in range(posatoi.size()):
		if i % 2 == 0:
			_dove.append(posatoi[i])
			_via.append(0.0)
	if _dove.is_empty():
		return
	_posati = MultiMesh.new()
	_posati.transform_format = MultiMesh.TRANSFORM_3D
	_posati.mesh = forma("posato")
	_posati.instance_count = _dove.size()
	_posati.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _posati
	var fermi := _materiale(PENNE, 0.0, 0.0, false)
	fermi.set_shader_parameter("orbita", false)
	fermi.set_shader_parameter("posato", true)          # girano la testa a scatti
	mi.material_override = fermi
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_mat_libero = _materiale(PENNE, 13.0, 0.80, false)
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
	if colore == MEMBRANA:
		m.set_shader_parameter("riflesso", Color(0.34, 0.22, 0.34))
		m.set_shader_parameter("traspare", 1.6)
	return m


func _stormo(voci: Array, mesh: Mesh, mat: Material, vista: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = voci.size()
	for i in range(voci.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(voci[i][2])), voci[i][0]))
		mm.set_instance_custom_data(i, voci[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 24.0
	mi.visibility_range_end = vista
	mi.visibility_range_end_margin = 10.0
	add_child(mi)


## Una delle tre forme: "posato", "volo" (ali aperte), "pipistrello". Il becco guarda +z.
static func forma(nome: String) -> Mesh:
	if _forme.is_empty():
		var tutte := (load("res://modelli/corvi.glb") as PackedScene).instantiate()
		for q in tutte.find_children("*", "MeshInstance3D", true, false):
			_forme[String(q.name)] = (q as MeshInstance3D).mesh
		tutte.free()
	return _forme[nome]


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
	var vivi := PackedInt32Array()
	for i in range(_dove.size()):
		var lontano := qui.distance_to(_dove[i])
		if _via[i] > 0.0:
			_via[i] = maxf(0.0, _via[i] - passo)
			if _via[i] == 0.0 and lontano < 28.0:
				_via[i] = 8.0                      # torna solo quando non c'è nessuno vicino
		elif lontano < FUGA_M:
			_via[i] = RITORNO_S
			_vola_via(_dove[i], qui)
		if _via[i] == 0.0 and lontano < VISTA:
			vivi.append(i)
	if vivi != _vivi:
		_vivi = vivi
		for k in range(vivi.size()):
			_posati.set_instance_transform(k, _su_posatoio(vivi[k]))
		_posati.visible_instance_count = vivi.size()


## Il corvo spaventato: si alza battendo le ali e si allontana da chi arriva, poi sparisce.
func _vola_via(da: Vector3, spavento: Vector3) -> void:
	var u := MeshInstance3D.new()
	u.mesh = forma("volo")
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
