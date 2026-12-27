class_name Cocci
extends Node3D
## La fine dei guerrieri vuoti (note/mostri.md): il corpo è un vaso, e quando muore va in pezzi. La mesh che li veste è già fatta di gusci, uno per osso
## (tools/effetti/terrecotte.py): qui si separano di nuovo, i più grandi anche in due, tre, quattro schegge, e ognuno cade per conto suo, con un peso, un rimbalzo e
## la brace dentro che si spegne. L'arma cade con loro. Costa solo mentre succede: un disegno per scheggia, per due secondi e mezzo.

const GRAVITA := 11.5
const SPEGNE := 1.5                       # in quanti secondi si spegne la brace
const FERMI := 1.9                        # dopo tanto non si muove più niente (i capi sono alti: dalla cima del trono si cade per più di un secondo)
## In quante schegge si spezza ogni guscio (gli altri restano interi); le dita vanno col palmo. Una figura può chiederne altre (Mostri.CAVI, voce `schegge`).
const SCHEGGE := {"chest": 5, "hips": 2, "thigh_L": 3, "thigh_R": 3, "head": 3, "upper_arm_L": 2, "upper_arm_R": 2, "shin_L": 2, "shin_R": 2}

## Di che cosa sono fatti: i suoni (`<nome>_rompe`, `<nome>_cade`), il colore della polvere, quanta.
const MATERIE := {
	"coccio": {"polvere": Color(0.62, 0.45, 0.36), "quanta": 1.0},
	"bronzo": {"polvere": Color(0.42, 0.42, 0.40), "quanta": 0.55},
	"arenaria": {"polvere": Color(0.86, 0.72, 0.50), "quanta": 1.5},
}

static var _fatti := {}                   # per ogni mesh, le schegge già separate: [[osso, centro a riposo, mesh, raggio], …]
static var _in_corso := {}                # per ogni mesh, [il lavoro che le separa in un altro filo, dove le mette]

var _pezzi: Array = []                    # [nodo, velocità, giro al secondo, raggio, quanto pesa: 1 la pietra, 0,2 la carta]
var _accesi: Array[MeshInstance3D] = []   # quelli con la brace dentro
var _scala := 1.0
var _t := 0.0
var _toni := 0
var _di := "coccio"
var _corpo: MeshInstance3D = null         # quello nascosto, e da dove vengono le armi: per ricomporlo
var _armi: Array = []
var _addosso: Array = []                  # quello che un capo portava addosso (capi.gd): [nodo, da chi pendeva, com'era messo, quanta luce faceva]
var _sul_terreno := false                 # nei banchi di prova si sta su un piano, non sul terreno del mondo


## Separa le schegge di una figura quando la si vede la prima volta, in un altro filo: sono venticinquemila triangoli, e farlo alla prima morte si sentirebbe.
static func prepara(m: ArrayMesh, pelle: Skin, sk: Skeleton3D, altre := {}) -> void:
	if _fatti.has(m) or _in_corso.has(m):
		return
	var a := m.surface_get_arrays(0)
	var nomi := PackedStringArray()
	for i in range(pelle.get_bind_count()):
		var nome := String(pelle.get_bind_name(i))
		nomi.append(nome if nome != "" else sk.get_bone_name(pelle.get_bind_bone(i)))
	var esce: Array = []
	_in_corso[m] = [WorkerThreadPool.add_task(_separa.bind(a, nomi, SCHEGGE.merged(altre, true), esce)), esce]


## Le schegge di una figura, pronte da mostrare.
static func _schegge(m: ArrayMesh, pelle: Skin, sk: Skeleton3D) -> Array:
	if not _fatti.has(m):
		prepara(m, pelle, sk)
		WorkerThreadPool.wait_for_task_completion(int(_in_corso[m][0]))
		var fatte: Array = []
		for z: Array in _in_corso[m][1]:
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, z[2], [], {}, (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
			fatte.append([z[0], z[1], am, z[3]])
		_in_corso.erase(m)
		_fatti[m] = fatte
	return _fatti[m]


## Manda in pezzi la figura: nasconde il corpo e lascia al suo posto i cocci, spinti via da dove è arrivato il colpo.
static func rompi(p: Personaggio, da := Vector3.INF, forza := 1.0) -> Cocci:
	var sk := p.scheletro
	if sk == null or not p.is_inside_tree():
		return null
	var corpo := sk.get_node_or_null("personaggio") as MeshInstance3D
	if corpo == null or corpo.skin == null or not corpo.visible:
		return null
	var c := Cocci.new()
	c.name = "Cocci"
	c._di = p.cavo
	c._corpo = corpo
	p.add_child(c)
	c._scala = maxf(0.2, p.global_basis.get_scale().y)
	c._sul_terreno = absf(Dati.altezza(p.global_position.x, p.global_position.z) - p.global_position.y) < 0.35
	var via := Vector3.ZERO
	if da != Vector3.INF:
		via = p.global_basis.inverse() * (p.global_position - da)
		via.y = 0.0
		via = via.normalized() * forza
	var qui := c.global_transform.affine_inverse() * sk.global_transform
	var legami := {}
	for i in range(corpo.skin.get_bind_count()):
		var nome := String(corpo.skin.get_bind_name(i))
		var osso := sk.find_bone(nome) if nome != "" else corpo.skin.get_bind_bone(i)
		legami[sk.get_bone_name(osso)] = [osso, corpo.skin.get_bind_pose(i)]
	for z: Array in _schegge(corpo.mesh as ArrayMesh, corpo.skin, sk):
		var l: Array = legami[z[0]]
		var posa: Transform3D = qui * sk.get_bone_global_pose(int(l[0])) * (l[1] as Transform3D)
		var mi := MeshInstance3D.new()
		mi.mesh = z[2]
		mi.material_override = corpo.material_override
		for q in ["suo", "veste", "ferite"]:
			var v: Variant = corpo.get_instance_shader_parameter(q)
			if v != null:
				mi.set_instance_shader_parameter(q, v)
		mi.transform = posa * Transform3D(Basis.IDENTITY, z[1])
		if float(z[3]) < 0.09:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(mi)
		c._accesi.append(mi)
		c._lancia(mi, float(z[3]), via)
	corpo.visible = false
	for a in p.armi:
		var n := a as Node3D
		if is_instance_valid(n):
			var dove := c.global_transform.affine_inverse() * n.global_transform
			c._armi.append([n, n.get_parent(), n.transform])
			n.get_parent().remove_child(n)
			c.add_child(n)
			n.set_process(false)
			n.transform = dove
			for ferro in n.get_children():
				if ferro is MeshInstance3D:
					c._accesi.append(ferro)
			c._lancia(n, 0.05, via, 0.6)
	# quello che i capi hanno addosso (capi.gd): le cose cadono con gli altri pezzi, i fuochi e il fumo si spengono dove sono
	for osso in sk.get_children():
		if not osso is BoneAttachment3D:
			continue
		for n in osso.get_children():
			if not n is Node3D or not (n as Node3D).visible:
				continue
			var cosa := n as Node3D
			var dove := c.global_transform.affine_inverse() * cosa.global_transform
			c._addosso.append([cosa, osso, cosa.transform, (cosa as Light3D).light_energy if cosa is Light3D else 0.0])
			osso.remove_child(cosa)
			c.add_child(cosa)
			cosa.transform = dove
			if cosa is CPUParticles3D:
				(cosa as CPUParticles3D).emitting = false
			elif cosa is Light3D:
				c.create_tween().tween_property(cosa, "light_energy", 0.0, SPEGNE * 0.6)
			elif cosa.has_meta("svanisce"):                       # aloni, occhi, fiamme: non sono cose che cadono
				cosa.visible = false
			else:
				if cosa is MultiMeshInstance3D:
					c._spargi(cosa, via)
					continue
				if cosa is MeshInstance3D:
					c._accesi.append(cosa)
				c._lancia(cosa, 0.06, via, 0.7, float(cosa.get_meta("peso", 1.0)))
	c._sbuffo(via, corpo.material_override as ShaderMaterial)
	if int(p.get_meta("monete", 0)) > 0:
		c._monete(int(p.get_meta("monete")), via)
	return c


## Rimette insieme la figura (chi si rialza).
static func ricomponi(p: Personaggio) -> void:
	var c := p.get_node_or_null("Cocci") as Cocci
	if c == null:
		return
	for a: Array in c._armi:
		var n := a[0] as Node3D
		c.remove_child(n)
		(a[1] as Node).add_child(n)
		n.transform = a[2]
		n.set_process(true)
		for ferro in n.get_children():
			if ferro is MeshInstance3D:
				(ferro as MeshInstance3D).set_instance_shader_parameter("fuoco", 1.0)
	for a: Array in c._addosso:
		var n := a[0] as Node3D
		c.remove_child(n)
		(a[1] as Node).add_child(n)
		n.transform = a[2]
		n.visible = true
		if n is CPUParticles3D:
			(n as CPUParticles3D).emitting = true
		elif n is Light3D:
			(n as Light3D).light_energy = float(a[3])
		elif n is MeshInstance3D:
			(n as MeshInstance3D).set_instance_shader_parameter("fuoco", 1.0)
	c._corpo.visible = true
	c.name = "CocciVecchi"
	c.queue_free()


## La polvere chiusa dentro da secoli, che esce tutta insieme, e le faville della brace.
func _sbuffo(via: Vector3, m: ShaderMaterial) -> void:
	var di: Dictionary = MATERIE.get(_di, MATERIE.coccio)
	var tinta: Color = di.polvere
	if m != null and m.get_shader_parameter("polvere") != null:
		tinta = m.get_shader_parameter("polvere")
	var fumo := Equip.particelle(self, int(14 * float(di.quanta)) + 4, 0.95, 1.5, Color(tinta, 0.5), Color(tinta.darkened(0.15), 0.0), 0.5, true)
	fumo.position.y = 0.95
	Equip.fumo_basso(fumo, 0.95 * _scala)
	fumo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fumo.emission_box_extents = Vector3(0.32, 0.75, 0.26)
	fumo.direction = (via * 0.8 + Vector3.UP * 0.35).normalized()
	fumo.spread = 75.0
	fumo.initial_velocity_min = 0.3
	fumo.initial_velocity_max = 1.5
	fumo.damping_min = 1.2
	fumo.damping_max = 2.2
	fumo.gravity = Vector3(0, -0.35, 0)
	fumo.angle_min = -180.0
	fumo.angle_max = 180.0
	var brace := Color(1.0, 0.52, 0.16)
	if m != null and m.get_shader_parameter("brace") != null:
		brace = m.get_shader_parameter("brace")
	var faville := Equip.particelle(self, 26, 0.075, 1.35, Color(brace.lightened(0.25), 1.0), Color(brace, 0.0), 1.0)
	faville.position.y = 1.15
	faville.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	faville.emission_box_extents = Vector3(0.22, 0.6, 0.18)
	faville.direction = (via * 0.6 + Vector3.UP).normalized()
	faville.spread = 55.0
	faville.initial_velocity_min = 0.8
	faville.initial_velocity_max = 3.2
	faville.damping_min = 1.0
	faville.damping_max = 2.4
	faville.gravity = Vector3(0, 0.5, 0)
	for x: CPUParticles3D in [fumo, faville]:
		x.one_shot = true
		x.explosiveness = 0.92
		x.local_coords = true
		x.emitting = true


## L'Avaro: dalla giara rotta esce quello che ha tenuto da parte.
func _monete(quante: int, via: Vector3) -> void:
	var tondo := TorusMesh.new()
	tondo.inner_radius = 0.016
	tondo.outer_radius = 0.052
	tondo.rings = 14
	tondo.ring_segments = 4
	var oro := StandardMaterial3D.new()
	oro.albedo_color = Color(0.96, 0.70, 0.25)
	oro.metallic = 0.65
	oro.roughness = 0.32
	oro.emission_enabled = true
	oro.emission = Color(0.55, 0.32, 0.06)
	for i in range(quante):
		var m := MeshInstance3D.new()
		m.mesh = tondo
		m.material_override = oro
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.basis = Basis.from_euler(Vector3(randf_range(0, TAU), randf_range(0, TAU), 0)) * Basis.from_scale(Vector3(1, 0.34, 1))
		m.position = Vector3(randf_range(-0.22, 0.22), randf_range(1.35, 1.95), randf_range(-0.12, 0.26))
		add_child(m)
		_lancia(m, 0.03, via)
		_pezzi[-1][1] += Vector3(randf_range(-0.9, 0.9), randf_range(0.6, 2.6), randf_range(-0.9, 0.9)) / sqrt(_scala)
	for q in [0.30, 0.52, 0.70, 0.95]:
		get_tree().create_timer(q).timeout.connect(Suoni.qui.bind("moneta", global_position, -9.0, randf_range(0.85, 1.25), 0))


## Una fila di cose uguali disegnate in un colpo solo (i nastri scritti): qui si separano, e ognuna cade per conto suo.
func _spargi(m: MultiMeshInstance3D, via: Vector3) -> void:
	m.visible = false
	for i in range(m.multimesh.instance_count):
		var n := MeshInstance3D.new()
		n.mesh = m.multimesh.mesh
		n.material_override = m.material_override
		n.cast_shadow = m.cast_shadow
		n.transform = m.transform * m.multimesh.get_instance_transform(i)
		add_child(n)
		_lancia(n, 0.10, via, 0.45, float(m.get_meta("peso", 1.0)))


func _lancia(n: Node3D, raggio: float, via: Vector3, piano := 1.0, peso := 1.0) -> void:
	var o := n.position
	var fuori := Vector3(o.x, 0.0, o.z)
	fuori = (fuori.normalized() if fuori.length() > 0.05 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized())
	var alto := clampf(o.y / 2.0, 0.0, 1.2)
	var v := (fuori * randf_range(0.35, 1.25) + via * randf_range(0.5, 1.9) * alto + Vector3.UP * randf_range(-0.2, 1.7) * alto) * piano
	var g := Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)).normalized() * randf_range(1.5, 8.0) * piano
	_pezzi.append([n, v / sqrt(_scala), g / sqrt(_scala), raggio, peso])


func _process(dt: float) -> void:
	_t += dt
	var spento := clampf(1.0 - _t / SPEGNE, 0.0, 1.0)
	for m: MeshInstance3D in _accesi:
		m.set_instance_shader_parameter("fuoco", spento * spento)
	if _t > FERMI:
		return
	dt = minf(dt, 0.05)
	var qui := global_transform
	for z: Array in _pezzi:
		var n := z[0] as Node3D
		var v: Vector3 = z[1]
		if v == Vector3.INF:
			continue
		v.y -= GRAVITA / _scala * dt
		if float(z[4]) < 1.0:                                        # quello che è leggero lo tiene l'aria, e dondola
			v -= v * minf(1.0, dt * 1.1 / (float(z[4]) * _scala)) + Vector3(cos(_t * 5.0 + n.position.x * 7.0), 0.0, sin(_t * 4.1 + n.position.x * 9.0)) * dt * 0.8
		n.position += v * dt
		var g: Vector3 = z[2]
		if g.length() > 0.01:
			n.basis = Basis(g.normalized(), g.length() * dt) * n.basis
		var w := qui * n.position
		var suolo := (Dati.altezza(w.x, w.z) - qui.origin.y) / _scala if _sul_terreno else 0.0
		var r := float(z[3]) * 0.55
		if n.position.y < suolo + r:
			n.position.y = suolo + r
			if v.y < -0.9:
				if _toni < 5 and v.y < -2.0:
					_toni += 1
					Suoni.qui(_di + "_cade", w, -13.0 - 2.0 * _toni, randf_range(0.85, 1.35) / sqrt(_scala), 0)
				v = Vector3(v.x * 0.45, -v.y * randf_range(0.18, 0.34), v.z * 0.45)
				z[2] = Vector3(g.x, g.y, g.z) * -randf_range(0.2, 0.5)
			else:
				v = Vector3.INF                              # fermo
		z[1] = v


## Separa i triangoli di una mesh: raccolti per osso, e nei gusci grandi per il seme più vicino (sporcato, sennò il taglio è dritto). Sta in un altro filo: tocca solo
## quello che riceve. In `esce`: [osso, centro a riposo, le liste della mesh, raggio].
static func _separa(a: Array, nomi: PackedStringArray, quante: Dictionary, esce: Array) -> void:
	var punti: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var norm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ossa: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var per := ossa.size() / punti.size()
	# a ogni osso i suoi punti: servono i confini, per spargere i semi
	var scatole := {}
	var di: Array = []                    # per ogni osso del legame, il guscio a cui va (le dita col palmo)
	for nome: String in nomi:
		di.append(("hand_" + nome.get_slice("_", 1)) if nome.begins_with("hand_") else nome)
	for i in range(punti.size()):
		var o: String = di[ossa[i * per]]
		scatole[o] = (scatole[o] as AABB).expand(punti[i]) if scatole.has(o) else AABB(punti[i], Vector3.ZERO)
	var semi := {}
	var dado := RandomNumberGenerator.new()
	dado.seed = 77
	for o: String in scatole:
		var b: AABB = scatole[o]
		var lista: Array = []
		for k in range(int(quante.get(o, 1))):
			lista.append(b.position + b.size * Vector3(dado.randf_range(0.1, 0.9), dado.randf_range(0.1, 0.9), dado.randf_range(0.1, 0.9)))
		semi[o] = lista
	var mucchi := {}
	for t in range(0, ind.size(), 3):
		var o: String = di[ossa[ind[t] * per]]
		var quale := 0
		var s: Array = semi[o]
		if s.size() > 1:
			var c := (punti[ind[t]] + punti[ind[t + 1]] + punti[ind[t + 2]]) / 3.0
			c += Vector3(sin(c.y * 71.0 + c.z * 40.0), sin(c.x * 67.0 + c.z * 31.0), sin(c.x * 47.0 + c.y * 59.0)) * 0.022
			var meglio := INF
			for k in range(s.size()):
				var d := c.distance_squared_to(s[k])
				if d < meglio:
					meglio = d
					quale = k
		var chiave := "%s|%d" % [o, quale]
		if not mucchi.has(chiave):
			mucchi[chiave] = []
		(mucchi[chiave] as Array).append(t)
	for chiave: String in mucchi:
		var tri := PackedInt32Array()
		for t: int in mucchi[chiave]:
			tri.append(ind[t])
			tri.append(ind[t + 1])
			tri.append(ind[t + 2])
		if tri.size() < 24:
			continue
		var nuovo := {}
		var P := PackedVector3Array()
		var N := PackedVector3Array()
		var C := PackedColorArray()
		var U := PackedVector2Array()
		var I := PackedInt32Array()
		for i in tri:
			if not nuovo.has(i):
				nuovo[i] = P.size()
				P.append(punti[i])
				N.append(norm[i])
				C.append(col[i])
				U.append(uv[i])
			I.append(nuovo[i])
		var sc := AABB(P[0], Vector3.ZERO)
		for q in P:
			sc = sc.expand(q)
		var centro := sc.get_center()
		var Q := PackedVector3Array()
		for q in P:
			Q.append(q - centro)
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = Q
		arr[Mesh.ARRAY_NORMAL] = N
		arr[Mesh.ARRAY_COLOR] = C
		arr[Mesh.ARRAY_TEX_UV] = U
		arr[Mesh.ARRAY_INDEX] = I
		arr[Mesh.ARRAY_CUSTOM0] = P.to_byte_array().to_float32_array()
		arr[Mesh.ARRAY_CUSTOM1] = N.to_byte_array().to_float32_array()
		esce.append([chiave.get_slice("|", 0), centro, arr, sc.size.length() * 0.5 * 0.6])
