extends MultiMeshInstance3D
## Il Corteo dei Perduti (Via del Trapasso, colpo base ad area): due file di morti incappucciati escono dalla terra da un lato, attraversano i nemici con la lanterna in mano e se ne
## vanno dall'altro. Dietro ognuno resta il filo a cui è legato: è quello che prende i vivi. Una figura sola, copiata; la strada, le vesti che strisciano e il dissolversi li fa lo
## shader (corteo.gdshader): un disegno per corteo.

const VELOCE := 11.5                # metri al secondo
static var _mesh: ArrayMesh = null
static var _materia: ShaderMaterial = null

var _t := 0.0
var _dura := 2.0
var _ferma := false


## `verso`: da che parte camminano; `raggio` della zona; `quanti` in tutto. Il primo arriva in mezzo dopo 0,4 secondi.
static func passa(fx: Node3D, la: Vector3, verso: Vector3, raggio: float, quanti: int, colore: Color) -> Node3D:
	var c: MultiMeshInstance3D = (load("res://script/corteo.gd") as GDScript).new()
	c._prepara(raggio, quanti, colore)
	fx.add_child(c)
	c.global_transform = Transform3D(Basis(Vector3.UP, atan2(verso.x, verso.z)), la)
	return c


func _prepara(raggio: float, quanti: int, colore: Color) -> void:
	if _mesh == null:
		_mesh = _perduto()
		_materia = ShaderMaterial.new()
		_materia.shader = load("res://shader/corteo.gdshader")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _mesh
	mm.instance_count = quanti
	var lunga := raggio * 0.85 + 0.5                    # da dove escono al centro, e dal centro a dove spariscono
	var file := 2 if quanti < 7 else 3
	for i in range(quanti):
		var riga := i / file
		var posto := i % file
		var x := ((posto - (file - 1) * 0.5) * (raggio * (0.92 if file == 2 else 0.66))) + randf_range(-0.18, 0.18)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)))
		mm.set_instance_custom_data(i, Color(riga * 0.13 + posto * 0.04 + randf_range(0.0, 0.04), lunga, randf(), randf_range(0.94, 1.12) * (1.16 if i == 0 else 1.0)))
	multimesh = mm
	material_override = _materia
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-raggio - 1.0, -0.5, -lunga - 1.0), Vector3(raggio * 2.0 + 2.0, 3.6, lunga * 2.0 + 2.0))
	set_instance_shader_parameter(&"colore", colore)
	set_instance_shader_parameter(&"tempo", 0.0)
	_dura = lunga * 2.0 / VELOCE + ceilf(float(quanti) / file) * 0.13 + 0.75


## Uno solo, fermo a metà strada: per il ritratto dell'icona.
static func fermo(colore: Color) -> Node3D:
	var c: MultiMeshInstance3D = (load("res://script/corteo.gd") as GDScript).new()
	c._prepara(5.0, 1, colore)
	c.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	c.multimesh.set_instance_custom_data(0, Color(0.0, 5.0, 0.50, 1.0))
	c.set_instance_shader_parameter(&"tempo", 5.0 / VELOCE)
	c._ferma = true               # set_process(false) qui non basta: Godot lo riaccende quando il nodo entra in scena
	return c


func _process(dt: float) -> void:
	if _ferma:
		return
	_t += dt
	set_instance_shader_parameter(&"tempo", _t)
	if _t > _dura:
		queue_free()


## Il perduto: la veste a pieghe che striscia dietro, il cappuccio vuoto col buio dentro, le maniche giunte sulla lanterna. Guarda verso +z, alto due metri. In UV2.x che cos'è:
## 0 veste, 1 il buio del cappuccio, 2 lanterna (di ferro), 3 la sua fiamma, 4 il filo che si tira dietro.
static func _perduto() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	const N := 26
	# altezza, quanto è avanti, mezza larghezza, mezzo spessore, quanto sono fonde le pieghe
	var righe := [[0.0, -0.34, 0.50, 0.58, 0.085], [0.16, -0.27, 0.45, 0.50, 0.075], [0.38, -0.17, 0.385, 0.40, 0.060], [0.66, -0.08, 0.325, 0.32, 0.046], [0.94, -0.02, 0.285, 0.255, 0.032],
		[1.18, 0.01, 0.285, 0.225, 0.020], [1.36, 0.01, 0.290, 0.190, 0.012], [1.47, 0.015, 0.225, 0.165, 0.008], [1.55, 0.035, 0.155, 0.150, 0.004], [1.64, 0.060, 0.158, 0.175, 0.004],
		[1.74, 0.066, 0.166, 0.192, 0.004], [1.84, 0.048, 0.158, 0.190, 0.005], [1.94, 0.005, 0.126, 0.158, 0.006], [2.03, -0.060, 0.080, 0.104, 0.006], [2.085, -0.145, 0.040, 0.052, 0.004], [2.07, -0.245, 0.005, 0.008, 0.0]]
	var punto := func(r: int, k: int) -> Vector3:
		var q: Array = righe[r]
		var a := TAU * (k % N) / N
		var piega: float = float(q[4]) * (0.65 * sin(a * 7.0 + 0.8 * sin(a * 2.0)) + 0.35 * sin(a * 13.0 + 1.1))
		var dentro := 0.0
		if r >= 9 and r <= 11:                           # il volto non c'è: il cappuccio rientra
			dentro = smoothstep(0.80, 0.94, cos(a)) * 0.62
		return Vector3(sin(a) * (float(q[2]) + piega), q[0], float(q[1]) + cos(a) * (float(q[3]) + piega) * (1.0 - dentro))
	for r in range(righe.size() - 1):
		for k in range(N):
			for v: Array in [[r, k], [r + 1, k + 1], [r, k + 1], [r, k], [r + 1, k], [r + 1, k + 1]]:
				var a := TAU * (int(v[1]) % N) / N
				var buio := 1.0 if int(v[0]) >= 9 and int(v[0]) <= 11 and cos(a) > 0.90 else 0.0
				st.set_uv(Vector2(float(int(v[1])) / N, righe[v[0]][0]))
				st.set_uv2(Vector2(buio, 0.0))
				st.add_vertex(punto.call(v[0], v[1]))
	# le maniche: larghe in fondo, si incontrano davanti al petto
	for s: float in [-1.0, 1.0]:
		var asse := [Vector3(s * 0.235, 1.34, 0.03), Vector3(s * 0.285, 1.17, 0.13), Vector3(s * 0.205, 1.06, 0.29), Vector3(s * 0.075, 1.07, 0.42)]
		var raggi := [0.085, 0.092, 0.108, 0.128]
		var giro := func(i: int, k: int) -> Vector3:
			var t: Vector3 = ((asse[mini(3, i + 1)] as Vector3) - (asse[maxi(0, i - 1)] as Vector3)).normalized()
			var x := t.cross(Vector3.UP).normalized()
			var y := x.cross(t)
			var a := TAU * k / 9.0
			var cala := 0.10 if i == 3 and sin(a) < -0.3 else 0.0       # il fondo della manica pende
			return (asse[i] as Vector3) + (x * cos(a) + y * sin(a)) * float(raggi[i]) - Vector3(0, cala, 0)
		for i in range(3):
			for k in range(9):
				for v: Array in [[i, k], [i, k + 1], [i + 1, k + 1], [i, k], [i + 1, k + 1], [i + 1, k]]:
					st.set_uv(Vector2(float(int(v[1])) / 9.0, 0.95 + 0.12 * int(v[0])))
					st.set_uv2(Vector2.ZERO)
					st.add_vertex(giro.call(v[0], v[1]))
	# la lanterna appesa alle mani: il manico, il cappello, sei stecche, la fiamma dentro
	var scatola := func(c: Vector3, m: Vector3, che: float) -> void:
		for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.BACK, Vector3.UP], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.RIGHT, Vector3.BACK], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT]]:
			for v: Array in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
				st.set_uv(Vector2(0.5, 0.5))
				st.set_uv2(Vector2(che, 0.0))
				st.add_vertex(c + ((f[0] as Vector3) + (f[1] as Vector3) * float(v[0]) + (f[2] as Vector3) * float(v[1])) * m)
	st.set_smooth_group(-1)
	scatola.call(Vector3(0, 0.985, 0.47), Vector3(0.008, 0.075, 0.008), 2.0)
	scatola.call(Vector3(0, 0.905, 0.47), Vector3(0.085, 0.012, 0.085), 2.0)
	scatola.call(Vector3(0, 0.690, 0.47), Vector3(0.078, 0.012, 0.078), 2.0)
	for i in range(4):
		scatola.call(Vector3([-0.066, 0.066, 0.066, -0.066][i], 0.80, 0.47 + [-0.066, -0.066, 0.066, 0.066][i]), Vector3(0.0075, 0.105, 0.0075), 2.0)
	scatola.call(Vector3(0, 0.795, 0.47), Vector3(0.050, 0.088, 0.050), 3.0)
	# il filo: un nastro; in UV.x quanto è lontano da chi lo tira
	for i in range(24):
		for v: Array in [[0, -1], [1, 1], [1, -1], [0, -1], [0, 1], [1, 1]]:
			st.set_uv(Vector2((i + float(v[0])) / 24.0, float(v[1])))
			st.set_uv2(Vector2(4.0, 0.0))
			st.add_vertex(Vector3(0, 1.0, -0.1 - (i + float(v[0])) * 0.05))
	st.generate_normals()
	return st.commit()
