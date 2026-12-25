class_name Fantoccio
extends Personaggio
## Il fantoccio d'addestramento (modelli/fantoccio.glb, tools/effetti/fantoccio.py): la caricatura del Generale Senza Volto fatta dalle reclute, con la faccia dipinta su un sacco e una pentola per elmo.
## Sono tre pezzi, uno sull'altro: il piede, il corpo che si piega sulla legatura di corda, la testa sul collo. A ogni colpo il corpo cede dalla parte opposta a chi l'ha dato e torna su oscillando, la testa
## arriva dopo e gira sul collo (tanti colpi di fila le fanno fare un giro intero), dal taglio vola la paglia. Da fermo non costa niente.

const SNODO := 0.6             # metri da terra: dove il palo si piega (come in fantoccio.py)
const COLLO := 1.0             # la testa, sopra lo snodo
const GRANDE := 1.1            # quanto è più grande di com'è scolpito: alla pari con chi lo colpisce
const MASSIMO := 0.42          # radianti: più giù di così la corda tiene
const MATERIE := {"fantoccio": {"shader": preload("res://shader/borgo.gdshader"), "stoffa_2": Color(0.80, 0.70, 0.52), "stoffa_4": Color(0.055, 0.05, 0.065), "paglia": Color(0.83, 0.64, 0.33),
	"paglia_scura": Color(0.47, 0.32, 0.16), "lacca": Color(0.47, 0.075, 0.07)}}

var _corpo: Node3D
var _testa: Node3D
var _piega := Vector2.ZERO     # radianti attorno a x e a z
var _piega_v := Vector2.ZERO
var _capo := Vector2.ZERO      # la testa rispetto al corpo
var _capo_v := Vector2.ZERO
var _torce := 0.0              # il corpo attorno al palo
var _torce_v := 0.0
var _volta := 0.0              # la testa attorno al collo: torna al multiplo di un giro più vicino
var _volta_v := 0.0
var _paglie: Array[GPUParticles3D] = []
var _tocca := 0


static func crea() -> Fantoccio:
	Scolpiti.unisci("fantoccio", {"fantoccio_piede": "fantoccio", "fantoccio_corpo": "fantoccio", "fantoccio_testa": "fantoccio"}, MATERIE)
	var f := Fantoccio.new()
	var su := Node3D.new()
	su.scale = Vector3.ONE * GRANDE
	f.add_child(su)
	Scolpiti.crea("fantoccio_piede", su, Vector3.ZERO, 0.0, 1.0, {}, 90.0)
	f._corpo = Scolpiti.crea("fantoccio_corpo", su, Vector3(0, SNODO, 0), 0.0, 1.0, {}, 90.0)
	f._testa = Scolpiti.crea("fantoccio_testa", f._corpo, Vector3(0, COLLO, 0), 0.0, 1.0, {}, 90.0)
	for i in range(2):
		f._paglie.append(_paglia(f._corpo))
	f.altezza = 2.55
	f.set_process(false)
	return f


## Un pugno di paglia che salta via: fili veri, che volano di punta e poi cadono.
static func _paglia(dove: Node3D) -> GPUParticles3D:
	var filo := QuadMesh.new()
	filo.size = Vector2(0.013, 0.15)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.83, 0.65, 0.34)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	filo.material = m
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.12
	pm.direction = Vector3(0, 0.55, 1)
	pm.spread = 48.0
	pm.initial_velocity_min = 1.2
	pm.initial_velocity_max = 3.8
	pm.gravity = Vector3(0, -6.5, 0)
	pm.damping_min = 0.8
	pm.damping_max = 2.4
	pm.scale_min = 0.5
	pm.scale_max = 1.15
	pm.particle_flag_align_y = true
	var p := GPUParticles3D.new()
	p.amount = 16
	p.lifetime = 1.0
	p.one_shot = true
	p.explosiveness = 0.94
	p.emitting = false
	p.process_material = pm
	p.draw_pass_1 = filo
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 5, 6))
	p.position = Vector3(0, 0.62, 0)
	dove.add_child(p)
	return p


func colpito() -> void:
	var via := Vector3.FORWARD                                   # da che parte lo spinge il colpo, nei suoi assi
	if colpito_da != Vector3.INF and is_inside_tree():
		var d := global_transform.basis.inverse() * (global_position - colpito_da)
		d.y = 0.0
		if d.length() > 0.05:
			via = d.normalized()
	_piega_v = (_piega_v + Vector2(via.z, -via.x) * randf_range(2.6, 3.4)).limit_length(4.6)
	_capo_v -= Vector2(via.z, -via.x) * 3.0
	var lato := 1.0 if randf() < 0.5 else -1.0
	_torce_v = clampf(_torce_v + lato * randf_range(0.8, 2.6), -4.0, 4.0)
	_volta_v = clampf(_volta_v + lato * randf_range(2.0, 6.5), -15.0, 15.0)
	var p := _paglie[_tocca % _paglie.size()]
	_tocca += 1
	p.rotation.y = atan2(-via.x, -via.z)                         # la paglia salta verso chi ha colpito
	p.restart()
	set_process(true)


func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	for i in range(2):                                           # due mezzi passi: la molla resta ferma anche a pochi fotogrammi
		var h := dt * 0.5
		_piega_v += (-_piega * 88.0 - _piega_v * 2.9) * h
		_piega += _piega_v * h
		if _piega.length() > MASSIMO:
			_piega = _piega.limit_length(MASSIMO)
			_piega_v *= 0.5
		_capo_v += (-_capo * 150.0 - _capo_v * 4.2 - _piega_v * 7.0) * h
		_capo = (_capo + _capo_v * h).limit_length(0.5)
		_torce_v += (-_torce * 34.0 - _torce_v * 2.6) * h
		_torce += _torce_v * h
		_volta_v += (-(_volta - roundf(_volta / TAU) * TAU) * 13.0 - _volta_v * 1.7) * h
		_volta += _volta_v * h
	_metti()
	if _piega.length() + _capo.length() + absf(_torce) + absf(wrapf(_volta, -PI, PI)) < 0.004 and _piega_v.length() + _capo_v.length() + absf(_torce_v) + absf(_volta_v) < 0.02:
		_piega = Vector2.ZERO
		_capo = Vector2.ZERO
		_torce = 0.0
		_volta = 0.0
		_metti()
		set_process(false)


func _metti() -> void:
	_corpo.basis = Basis.from_euler(Vector3(_piega.x, 0.0, _piega.y)) * Basis(Vector3.UP, _torce)
	_testa.basis = Basis.from_euler(Vector3(_capo.x, 0.0, _capo.y)) * Basis(Vector3.UP, _volta)
