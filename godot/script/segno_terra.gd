class_name SegnoTerra
extends MultiMeshInstance3D
## Il segno di élite e capi: la terra gli si stacca da sotto i piedi. Schegge di pietra vere girano piano attorno alle gambe, accese da sotto del loro colore; più alte, più grosse e più fitte
## per i capi. Dice da lontano «questo è più forte» senza niente di piatto disegnato per terra. Quando prepara un colpo grosso le pietre salgono con lui e cadono di schianto insieme al colpo;
## in furia restano alte e corrono; quando muore cadono e basta.
## Un disegno per figura: i movimenti li fa lo shader (sasso_levato.gdshader), qui si tiene solo il conto del tempo.

const ELITE := 11
const CAPO := 30
const VISTA := 75.0
const SPIGOLO := 38.0           # quanto sono vivi gli spigoli delle schegge
const GIU := 0.5                # quanto restano per terra dopo lo schianto, in secondi

static var _sassi := {}                  # la pietra di sempre e quella leggera
static var _mat: ShaderMaterial
static var _insiemi := {}

var _t := 0.0                   # il tempo delle pietre: corre quando si prepara un colpo, si ferma quando sono per terra
var _su := 0.0                  # quanto sono sollevate (1 = come sempre)
var _v := 0.0                   # con che velocità cadono
var _luce := 1.0
var _resta := 0.0               # secondi che mancano al colpo che si prepara
var _dura := 1.0
var _a_terra := 0.0
var _furia := false
var _spento := false
var quanto := 1.0               # quanto stanno alte di solito: gli obelischi le alzano a mano a mano che li si ferisce


## `raggio`: quanto è largo il giro, in metri. `chi` può essere già scalato (gli umanoidi). `leggere`: pietre con un terzo dei triangoli, per chi ne ha già tanti addosso (gli obelischi).
static func metti(chi: Node3D, c: Color, raggio: float, capo: bool, leggere := false) -> SegnoTerra:
	var s := SegnoTerra.new()
	s.name = "SegnoElite"
	s.multimesh = _insieme(capo, leggere)
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shader/sasso_levato.gdshader")
	s.material_override = _mat
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# le pietre stanno dove le mette lo shader: la scatola va detta
	s.custom_aabb = AABB(Vector3(-1.3, -0.1, -1.3), Vector3(2.6, 2.3 if capo else 1.4, 2.6))
	s.visibility_range_end = VISTA
	s.scale = Vector3.ONE * raggio / maxf(0.01, chi.scale.x)
	s._t = randf() * 60.0
	s.set_instance_shader_parameter(&"colore", c)
	s._mostra()
	chi.add_child(s)
	return s


static func di(chi: Node) -> SegnoTerra:
	return chi.get_node_or_null("SegnoElite") as SegnoTerra if chi != null else null


## Comincia un colpo grosso, che arriva fra `ms` millesimi: le pietre salgono.
func carica(ms: float) -> void:
	_dura = maxf(ms / 1000.0, 0.2)
	_resta = _dura
	_a_terra = 0.0


## Interrotto: tornano giù senza schianto.
func smetti() -> void:
	_resta = 0.0


func furia(acceso := true) -> void:
	_furia = acceso


## Morto: cadono dove sono.
func spegni() -> void:
	_spento = true
	_v = 0.0


func accendi() -> void:
	_spento = false
	_a_terra = 0.0
	set_process(true)


func _process(dt: float) -> void:
	var base := (1.5 if _furia else 1.0) * quanto
	if _spento or _a_terra > 0.0:
		_v += 9.0 * dt
		_su = maxf(0.0, _su - _v * dt)
		_a_terra -= dt
		_luce = move_toward(_luce, 0.0 if _spento else 0.7, dt * 2.5)
		if _spento and _su <= 0.0 and _luce <= 0.0:
			set_process(false)
	elif _resta > 0.0:
		_resta -= dt
		var k := 1.0 - maxf(_resta, 0.0) / _dura
		_su = lerpf(_su, base + 1.9 * k * k, 1.0 - exp(-dt * 7.0))
		_luce = 1.0 + 1.8 * k
		_t += dt * (1.0 + 4.0 * k)
		if _resta <= 0.0:
			_a_terra = GIU
			_v = 5.0
	else:
		_su = lerpf(_su, base, 1.0 - exp(-dt * 1.7))
		_luce = lerpf(_luce, 1.6 if _furia else 1.0, 1.0 - exp(-dt * 2.0))
		_t += dt * (2.2 if _furia else 1.0)
	_mostra()


func _mostra() -> void:
	set_instance_shader_parameter(&"stato", Vector3(_t, _su, _luce))


## Le pietre di un giro: in `custom` angolo, altezza, distanza e seme; nel colore misura, schiacciamento e velocità del giro.
static func _insieme(capo: bool, leggere := false) -> MultiMesh:
	var chiave := int(capo) + 2 * int(leggere)
	if _insiemi.has(chiave):
		return _insiemi[chiave]
	if not _sassi.has(leggere):
		_sassi[leggere] = _scheggia(23, 9, 4) if leggere else _scheggia()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _sassi[leggere]
	var n := CAPO if capo else ELITE
	mm.instance_count = n
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 if capo else 5
	for i in range(n):
		var alto := pow(rng.randf(), 1.8) * (0.50 if capo else 0.34) + 0.02          # poche in alto, tante vicino a terra
		var grossa := i % 6 == 0
		var misura := rng.randf_range(0.060, 0.088) if grossa else rng.randf_range(0.018, 0.044)
		if grossa:
			alto *= 0.55                                                             # quelle grosse si alzano poco
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color((i + rng.randf_range(-0.42, 0.42)) / n, alto, rng.randf_range(0.66, 1.08) - alto * 0.25, rng.randf()))
		mm.set_instance_color(i, Color(misura * (1.0 if capo else 1.25), rng.randf_range(0.36, 0.85), rng.randf_range(0.10, 0.20) + alto * 0.35))
	_insiemi[chiave] = mm
	return mm


## Una scheggia di pietra: un solido fatto di tagli, con gli spigoli appena smussati (in UV.x quanto è vicino uno spigolo).
static func _scheggia(seme := 23, spicchi := 22, fasce := 11) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	var tagli: Array[Plane] = []
	for i in range(13):
		tagli.append(Plane(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized(), rng.randf_range(0.50, 1.0)))
	var palla := SphereMesh.new()
	palla.radius = 1.0
	palla.height = 2.0
	palla.radial_segments = spicchi
	palla.rings = fasce
	var a := palla.get_mesh_arrays()
	var vv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	for i in range(vv.size()):
		var d := vv[i].normalized()
		var somma := exp(-SPIGOLO * 1.15)
		var n := d * somma
		var forte := 0.0
		for t in tagli:
			var c := d.dot(t.normal)
			if c > 0.05:
				var w := exp(-SPIGOLO * t.d / c)
				somma += w
				n += t.normal * w
				forte = maxf(forte, w)
		vv[i] = d * (-log(somma) / SPIGOLO)
		nn[i] = n.normalized()
		uv[i] = Vector2(clampf((1.0 - forte / somma) * 1.7, 0.0, 1.0), 0.0)
	a[Mesh.ARRAY_VERTEX] = vv
	a[Mesh.ARRAY_NORMAL] = nn
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TANGENT] = null
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m
