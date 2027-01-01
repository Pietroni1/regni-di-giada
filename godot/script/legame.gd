class_name Legame
extends Node3D
## Chi tiene insieme un branco delle Prove (LEGAMI in shared/prove.js), e chi tiene: corde vere fra lui e i compagni, così si capisce a colpo d'occhio chi abbattere per primo.
##   velo       (Cripta)    una corda di paglia di riso con le strisce di carta scritta, che dondolano: il velo delle Lanterne Insonni
##   mantice    (Forgia)    un tubo di brace: i carboni accesi corrono dallo Spirito della Fornace verso gli altri
##   riaccende  (Giardino)  un filo pallido, con le fiammelle che tornano verso il Lume; quando riaccende i caduti il filo va fin dove stanno, e lì il fuoco cresce
## Le corde le muove lo shader (legame.gdshader): due disegni a branco, qualunque sia il numero dei compagni.

const MAX := 6                       # quanti compagni al più (l'array dello shader)
const TRATTI := 20
const COSE := 7                      # carte, carboni o fiammelle per corda
const TIPI := {"velo": 0, "mantice": 1, "riaccende": 2}
const COLORI := [Color(0.50, 0.22, 0.62), Color(1.0, 0.42, 0.10), Color(0.38, 0.66, 0.40)]

static var _corde: MultiMesh = null
static var _cose := {}

var gioco                            # Gioco
var chi: Entita
var mete: Array = []                 # Entita, o Vector3 (i posti dei caduti)
var fine := 0.0
var finche_lancia := false           # sparisce se il lancio viene spezzato
var _tipo := 0
var _m: Array[ShaderMaterial] = []
var _quanto := PackedFloat32Array()
var _t := randf() * 9.0
var _fuoco := 0.0


## Mette o rinnova il legame di `chi`. `nome` distingue il legame coi vivi da quello coi caduti.
static func metti(g, capo: Entita, tipo: String, a: Array, ms: float, nome := "legame") -> Legame:
	if capo == null or capo.morto or not TIPI.has(tipo):
		return null
	var l := capo.get_node_or_null(nome) as Legame
	if l == null:
		l = Legame.new()
		l.name = nome
		l.gioco = g
		l.chi = capo
		l._tipo = TIPI[tipo]
		capo.add_child(l)
	l._mete(a.slice(0, MAX))
	l.fine = float(g.ora()) + ms
	return l


func _ready() -> void:
	top_level = true
	_quanto.resize(MAX)
	if _corde == null:
		var cm := CylinderMesh.new()
		cm.top_radius = 1.0
		cm.bottom_radius = 1.0
		cm.height = 1.0
		cm.radial_segments = 6
		cm.rings = 0
		cm.cap_top = false
		cm.cap_bottom = false
		_corde = _insieme(cm, TRATTI)
	if not _cose.has(_tipo):
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		if _tipo == 0:
			q.center_offset.y = -0.5
			q.subdivide_depth = 4
		_cose[_tipo] = _insieme(q, COSE)
	for i in 2:
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _corde if i == 0 else _cose[_tipo]
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/legame.gdshader")
		m.set_shader_parameter("tipo", _tipo)
		m.set_shader_parameter("cosa", i == 1)
		m.set_shader_parameter("colore", COLORI[_tipo])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-30, -8, -30), Vector3(60, 16, 60))      # i pezzi stanno dove li mette lo shader
		add_child(mi)
		_m.append(m)


## Chi c'era resta al suo posto, sennò le corde si scambierebbero di mano a ogni avviso.
func _mete(nuove: Array) -> void:
	var libere := nuove.filter(func(q: Variant) -> bool: return not mete.has(q))
	for i in MAX:
		if i < mete.size() and mete[i] != null and not nuove.has(mete[i]):
			mete[i] = null
		if (i >= mete.size() or mete[i] == null) and not libere.is_empty():
			if i >= mete.size():
				mete.append(null)
			mete[i] = libere.pop_front()
			if i < _quanto.size():
				_quanto[i] = 0.0


static func _insieme(mesh: Mesh, per_corda: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = MAX * per_corda
	for i in range(mm.instance_count):
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(float(i / per_corda), float(i % per_corda) / per_corda, 1.0 / per_corda, fposmod(i * 0.618, 1.0)))
	return mm


func _process(dt: float) -> void:
	_t += dt
	var via: bool = not is_instance_valid(chi) or chi.morto or float(gioco.ora()) > fine or (finche_lancia and not gioco.lanci_nemici.has(chi.id))
	var capo := chi.petto() if is_instance_valid(chi) else global_position
	global_transform = Transform3D(Basis.IDENTITY, capo)
	var punti := PackedVector3Array()
	punti.resize(MAX)
	var resta := false
	_fuoco -= dt
	for i in MAX:
		var q: Variant = mete[i] if i < mete.size() else null
		var vive := not via
		if q is Vector3:
			punti[i] = (q as Vector3) + Vector3(0, 0.15, 0) - capo
			if vive and _fuoco <= 0.0:
				gioco.fx.fiamme(q, COLORI[2], 5, 0.35, 1.1 + 1.6 * _quanto[i], 0.5)
		elif is_instance_valid(q) and not (q as Entita).morto:
			punti[i] = (q as Entita).petto() - capo
		else:
			vive = false
			punti[i] = _m[0].get_shader_parameter("mete")[i] if _m[0].get_shader_parameter("mete") != null else Vector3.UP
		_quanto[i] = move_toward(_quanto[i], 1.0 if vive else 0.0, dt * (3.0 if vive else 4.0))
		resta = resta or _quanto[i] > 0.0
	if _fuoco <= 0.0:
		_fuoco = 0.28
	if via and not resta:
		queue_free()
		return
	for m in _m:
		m.set_shader_parameter("mete", punti)
		m.set_shader_parameter("quanto", _quanto)
		m.set_shader_parameter("tempo", _t)
