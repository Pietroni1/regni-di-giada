class_name AliLampo
extends Node3D
## Il lampo della Via è acceso (combattimento.gd): due ali fatte col segno di chi gioca — saette, cunei di roccia, artigli, lingue di fuoco, petali, stelle — si aprono ai lati delle
## spalle e restano finché non si preme il tasto. Lo incorniciano, non gli coprono la schiena: stanno sempre di qua e di là per chi guarda, da qualunque parte lo si guardi.

const LARGO := 0.62                      # dalla spalla alla prima figura

var gioco
var _lati: Array[MeshInstance3D] = []
var _tipo := ""
var _q := 0.0                             # quanto sono aperte
var _su := false
var _t := 0.0


func _init() -> void:
	top_level = true
	visible = false
	for i in range(2):
		var mi := MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale.x = -1.0 if i == 0 else 1.0
		mi.extra_cull_margin = 2.0
		add_child(mi)
		_lati.append(mi)


func accendi(su: bool, tipo: String) -> void:
	_su = su
	if su:
		_t = 0.0
		visible = true
		if tipo != _tipo:
			_tipo = tipo
			for mi in _lati:
				mi.mesh = Segni.mesh(tipo)
				mi.material_override = Segni.materiale(tipo, 5)
				mi.set_instance_shader_parameter(&"taglia", 1.12)
		if gioco != null and gioco.me != null:
			var col := Segni.vivo(tipo)
			for l: float in [-1.0, 1.0]:
				gioco.fx.bagliore(gioco.me.petto() + _di_lato() * l * 0.9 + Vector3(0, 0.3, 0), col, 1.5, 0.3)


func _di_lato() -> Vector3:
	var x: Vector3 = gioco.cam.global_basis.x if gioco != null and gioco.cam != null else Vector3.RIGHT
	return Vector3(x.x, 0, x.z).normalized()


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	_q = move_toward(_q, 1.0 if _su else 0.0, dt * (5.5 if _su else 7.0))
	if _q <= 0.0 and not _su:
		visible = false
		return
	if gioco == null or gioco.me == null:
		return
	var x := _di_lato()
	var me: Entita = gioco.me
	global_transform = Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), me.global_position + Vector3(0, me.alta() * 0.62, 0))
	# le figure escono una dopo l'altra, dal basso in su, e passano un poco la misura; poi battono piano
	var n := PackedFloat32Array([0, 0, 0, 0, 0])
	for i in range(5):
		var t := _t * 4.2 - i * 0.22
		var e := 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)
		n[i] = (e + 0.45 * maxf(0.0, sin(clampf(t, 0.0, 1.6) / 1.6 * PI)) * (1.0 - clampf(t - 0.9, 0.0, 1.0))) * _q
	for mi in _lati:
		mi.set_instance_shader_parameter(&"nati", Vector4(n[0], n[1], n[2], n[3]))
		mi.set_instance_shader_parameter(&"corpo", Vector4(n[4], 0.35 + 0.35 * sin(_t * 6.0), 0.0, LARGO))
