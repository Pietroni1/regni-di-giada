class_name Copia
extends Node3D
## L'immagine che una figura si lascia dietro: pelle, armatura, arma e destriero veri, fermi nella posa di quell'istante, fatti di luce o d'ombra.
## Le lasciano chi scatta e chi svanisce (Effetti.scia_di_se, Effetti.resta_indietro) e le ombre dell'Ombra (tecniche.gd).
##   Copia.lascia(fx, entita, corpo, orlo, {durata, scura, forza, via, dove, yaw, scivola})
##     dove, yaw   in un altro punto del mondo, girata da un'altra parte (senza: dove sta la figura adesso)
##     scivola     di quanto si sposta mentre vive · via: verso dove si sfilaccia svanendo (metri, nel mondo)
## Pesa come ridisegnare la figura una volta e mezza, senza ombre (meno di 40 mila triangoli): ce ne sono al più TANTE insieme.

const SH := preload("res://shader/fx_copia.gdshader")
const SH_FONDO := preload("res://shader/fx_copia_fondo.gdshader")
const TANTE := 14
const SALTA := ["ciglia", "occhi", "sopracciglia"]
static var vive := 0

var _m := ShaderMaterial.new()
var _fondo := ShaderMaterial.new()
var _di: Entita
var _opz: Dictionary
var _pose: Array = []          # [scheletro vero, scheletro della copia], da copiare quando la posa di questo fotogramma è pronta
var _via := Vector3.ZERO


static func lascia(fx: Node3D, di: Entita, corpo: Color, orlo: Color, opz := {}) -> void:
	if vive >= TANTE or not is_instance_valid(di) or di.corpo == null or di.corpo.scheletro == null or not di.is_visible_in_tree():
		return
	var n := Copia.new()
	n._di = di
	n._opz = opz
	n._via = opz.get("via", Vector3.ZERO)
	n._fondo.shader = SH_FONDO
	n._fondo.render_priority = -1
	n._fondo.next_pass = n._m
	n._m.shader = SH
	n._m.set_shader_parameter("colore", corpo)
	n._m.set_shader_parameter("orlo", orlo)
	n._m.set_shader_parameter("scura", float(opz.get("scura", 0.0)))
	n._m.set_shader_parameter("forza", float(opz.get("forza", 1.0)))
	fx.add_child(n)
	n._ritrai()


func _enter_tree() -> void:
	vive += 1


func _exit_tree() -> void:
	vive -= 1


## Prepara gli scheletri e i pezzi; la posa (con le dita sull'arma, i piedi dritti, le gambe in sella) si prende appena il motore l'ha finita.
func _ritrai() -> void:
	visible = false
	var veri: Array[Skeleton3D] = [_di.corpo.scheletro]
	if _di.cavallo is Destrieri.Destriero and (_di.cavallo as Destrieri.Destriero).scheletro != null:
		veri.append((_di.cavallo as Destrieri.Destriero).scheletro)
	for vero in veri:
		var s := Skeleton3D.new()
		for i in range(vero.get_bone_count()):
			s.add_bone(vero.get_bone_name(i))
		for i in range(vero.get_bone_count()):
			s.set_bone_parent(i, vero.get_bone_parent(i))
			s.set_bone_rest(i, vero.get_bone_rest(i))
		add_child(s)
		for x in vero.get_children():
			var mi := x as MeshInstance3D
			if mi == null or mi.mesh == null or mi.skin == null or mi.top_level or not mi.is_visible_in_tree() or String(mi.name) in SALTA:
				continue
			var g := _pezzo(mi.mesh, s)
			g.skin = mi.skin
			g.transform = mi.transform
			g.skeleton = NodePath("..")
		_pose.append([vero, s])
	# l'ultimo a dire «pronto» è chi vale: le armi appese alle ossa a quel punto si sono già spostate
	veri[0].skeleton_updated.connect(_ferma, CONNECT_ONE_SHOT)


func _ferma() -> void:
	if not is_inside_tree() or not is_instance_valid(_di) or not is_instance_valid(_di.corpo) or not _di.is_inside_tree():
		queue_free()
		return
	var sua := Transform3D(Basis(Vector3.UP, _di.rotation.y), _di.global_position)
	global_transform = Transform3D(Basis(Vector3.UP, float(_opz.get("yaw", _di.rotation.y))), _opz.get("dove", _di.global_position))
	for v in _pose:
		var vero: Skeleton3D = v[0]
		var s: Skeleton3D = v[1]
		s.transform = sua.affine_inverse() * vero.global_transform
		for i in range(vero.get_bone_count()):
			s.set_bone_pose(i, vero.get_bone_pose(i))
	for arma in _di.corpo.armi:
		if arma is Node3D and is_instance_valid(arma) and (arma as Node3D).is_visible_in_tree():
			var fusa := _fondi(arma)
			if fusa != null:
				_pezzo(fusa, self).transform = sua.affine_inverse() * (arma as Node3D).global_transform
	_vivi()


func _pezzo(mesh: Mesh, genitore: Node3D) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	g.mesh = mesh
	g.material_override = _fondo
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.lod_bias = 0.6
	genitore.add_child(g)
	return g


func _vivi() -> void:
	var durata := float(_opz.get("durata", 0.4))
	var scivola: Vector3 = _opz.get("scivola", Vector3.ZERO)
	# lo sfilaccio è nello spazio dei vertici: quello dello scheletro
	var dentro: Vector3 = ((_pose[0][1] as Skeleton3D).global_transform.basis.inverse()) * _via
	_m.set_shader_parameter("via", dentro)
	_fondo.set_shader_parameter("via", dentro)
	visible = true
	var t := create_tween().set_parallel()
	t.tween_method(_fase, 0.0, 1.0, durata)
	if scivola.length() > 0.01:
		t.tween_property(self, "global_position", global_position + scivola, durata).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.chain().tween_callback(queue_free)


func _fase(v: float) -> void:
	_m.set_shader_parameter("fase", v)
	_fondo.set_shader_parameter("fase", v)


## Un'arma sono decine di pezzetti: se ne fa uno solo, la prima volta che serve, e si tiene.
static func _fondi(arma: Node3D) -> ArrayMesh:
	if arma.has_meta("fusa"):
		return arma.get_meta("fusa")
	var st := SurfaceTool.new()
	var pezzi := arma.find_children("*", "MeshInstance3D", true, false)
	if arma is MeshInstance3D:
		pezzi.append(arma)
	var dentro := arma.global_transform.affine_inverse()
	var n := 0
	for x in pezzi:
		var mi := x as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.mesh is ImmediateMesh or mi.mesh is QuadMesh or mi.mesh is PlaneMesh:
			continue
		for i in range(mi.mesh.get_surface_count()):
			if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			st.append_from(mi.mesh, i, dentro * mi.global_transform)
			n += 1
	var m: ArrayMesh = st.commit() if n > 0 else null
	arma.set_meta("fusa", m)
	return m
