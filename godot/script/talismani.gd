class_name Talismani
## Talismani di carta che si levano in cerchio attorno a un punto: escono da terra, si aprono, girano piano, il loro segno si accende e poi bruciano dal basso. Stanno al posto dei cerchi di rune
## disegnati a terra (`Effetti.rune`): sono oggetti, si vedono da ogni lato. Un disegno solo: movimento, segni e fuoco li fa lo shader (talismano.gdshader).

static var _foglio: ArrayMesh


## `raggio` = quanto è largo il cerchio, `durata` = dalla prima comparsa all'ultima cenere.
static func leva(fx: Effetti, pos: Vector3, colore: Color, raggio: float, durata := 1.2) -> void:
	if _foglio == null:
		_foglio = _fai()
	var n := clampi(4 + int(raggio * 1.7), 6, 14)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _foglio
	mm.instance_count = n
	var seme := randf()
	for i in range(n):
		# la quota del suolo sotto ognuno: su un pendio escono tutti da terra
		var a := TAU * i / n
		var giu := Dati.altezza(pos.x + sin(a) * raggio * 0.8, pos.z + cos(a) * raggio * 0.8) - pos.y
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3.ZERO))
		mm.set_instance_custom_data(i, Color(fposmod(seme + i * 0.6180339, 1.0), float(i) / n, clampf(giu, -2.0, 2.0), randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/talismano.gdshader")
	m.set_shader_parameter("colore", colore)
	m.set_shader_parameter("raggio", raggio * 0.8)
	m.set_shader_parameter("misura", clampf(0.72 + raggio * 0.09, 0.8, 1.35))
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-raggio - 1.0, -2.5, -raggio - 1.0), Vector3(raggio * 2.0 + 2.0, 7.0, raggio * 2.0 + 2.0))
	mi.position = pos
	fx.add_child(mi)
	fx._anima(m, maxf(durata, 0.9) * 1.15, mi)


## Un foglio lungo e stretto, fitto in altezza perché si pieghi: UV.y = 0 in cima, 1 in fondo. L'origine è al centro.
static func _fai() -> ArrayMesh:
	const LARGO := 0.19
	const ALTO := 0.56
	const FILE := 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in range(FILE + 1):
		for i in range(4):
			st.set_uv(Vector2(i / 3.0, float(r) / FILE))
			st.set_normal(Vector3.BACK)
			st.add_vertex(Vector3((i / 3.0 - 0.5) * LARGO, (0.5 - float(r) / FILE) * ALTO, 0.0))
	for r in range(FILE):
		for i in range(3):
			var q := r * 4 + i
			for v: int in [q, q + 1, q + 4, q + 1, q + 5, q + 4]:
				st.add_index(v)
	return st.commit()
