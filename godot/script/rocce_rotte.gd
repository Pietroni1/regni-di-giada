class_name RocceRotte
## La roccia dei colpi a terra (Montagna, Monaco, Supreme, boss): lastre alte dalla cima spezzata e sassi a spigoli vivi, al posto
## delle scatole lisce. Le forme si costruiscono una volta sola e si riusano; strati, spigoli chiari, terra alla base e
## vene accese li dipinge shader/lastra.gdshader.

const QUANTE := 7

static var _lastre: Array = []
static var _sassi: Array = []
static var _mat := {}


## Una lastra larga 1, alta 1, spessa 1 coi piedi nell'origine: la misura gliela dà chi la usa.
static func lastra(i: int) -> Mesh:
	if _lastre.is_empty():
		for v in range(QUANTE):
			_lastre.append(_fai_lastra(v))
	return _lastre[posmod(i, _lastre.size())]


## Un sasso rotto largo circa 1, centrato nell'origine.
static func sasso(i: int) -> Mesh:
	if _sassi.is_empty():
		for v in range(4):
			_sassi.append(_fai_sasso(v))
	return _sassi[posmod(i, _sassi.size())]


## `vene`: il colore che arde nelle crepe (nero = pietra spenta). `intera`: per le forme che non sono di questo file (magli, scaglie),
## che non hanno i colori dei vertici.
static func materiale(vene := Color.BLACK, intera := false, in_metri := false) -> ShaderMaterial:
	var k := vene.to_html(false) + ("i" if intera else "") + ("m" if in_metri else "")
	if not _mat.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/lastra.gdshader")
		m.set_shader_parameter("vene", vene)
		m.set_shader_parameter("spigoli", 0.0 if intera else 1.0)
		if in_metri:
			m.set_shader_parameter("misura", Vector3(1.0, 0.55, 1.0))
		_mat[k] = m
	return _mat[k]


static func _fai_lastra(v: int) -> ArrayMesh:
	var c := RandomNumberGenerator.new()
	c.seed = 71 + v * 137
	var n := func(q: float) -> float: return c.randf_range(-q, q)
	# il contorno, dal piede destro a quello sinistro: i fianchi hanno intacchi, la cima è rotta di traverso
	var pende: float = n.call(0.22)
	var orlo: Array[Vector2] = [Vector2(0.50, 0.0), Vector2(0.52 + n.call(0.05), 0.24 + n.call(0.05)), Vector2(0.43 + n.call(0.06), 0.45 + n.call(0.05)),
			Vector2(0.47 + n.call(0.06), 0.63 + n.call(0.05)), Vector2(0.33 + n.call(0.05), 0.80 + n.call(0.06) + pende * 0.5), Vector2(0.17 + n.call(0.05), 0.79 + n.call(0.05) + pende * 0.3),
			Vector2(0.04 + n.call(0.07), 1.0), Vector2(-0.12 + n.call(0.04), 0.86 + n.call(0.05) - pende * 0.3), Vector2(-0.25 + n.call(0.05), 0.90 + n.call(0.06) - pende * 0.5),
			Vector2(-0.41 + n.call(0.05), 0.66 + n.call(0.05)), Vector2(-0.45 + n.call(0.06), 0.43 + n.call(0.05)), Vector2(-0.53 + n.call(0.05), 0.20 + n.call(0.05)), Vector2(-0.50, 0.0)]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)                     # facce piane: è roccia scheggiata
	var cuore := Vector2(n.call(0.06), 0.44 + n.call(0.06))
	var fronte: Array[Vector3] = []
	var retro: Array[Vector3] = []
	var dentro: Array[Vector3] = []
	var dietro: Array[Vector3] = []
	for p in orlo:
		var sottile := 1.0 - 0.45 * p.y          # verso la cima si assottiglia
		fronte.append(Vector3(p.x, p.y, (0.24 + c.randf() * 0.14) * sottile))
		retro.append(Vector3(p.x + n.call(0.03), p.y - c.randf() * 0.04, -(0.24 + c.randf() * 0.14) * sottile))
		var q := cuore.lerp(p, 0.56 + n.call(0.12))
		dentro.append(Vector3(q.x, q.y, (0.40 + c.randf() * 0.14) * sottile))
		dietro.append(Vector3(q.x, q.y, -(0.40 + c.randf() * 0.14) * sottile))
	var mezzo := Vector3(cuore.x, cuore.y, 0.52)
	var mezzo_d := Vector3(cuore.x, cuore.y, -0.52)
	for i in range(orlo.size()):
		var j := (i + 1) % orlo.size()
		_quad(st, dentro[i], fronte[i], fronte[j], dentro[j], 0.25, 1.0)
		_tri(st, mezzo, dentro[i], dentro[j], 0.0, 0.25, 0.25)
		_quad(st, dietro[j], retro[j], retro[i], dietro[i], 0.25, 1.0)
		_tri(st, mezzo_d, dietro[j], dietro[i], 0.0, 0.25, 0.25)
		_quad(st, fronte[i], retro[i], retro[j], fronte[j], 1.0, 0.85)
	st.generate_normals()
	return st.commit()


static func _fai_sasso(v: int) -> ArrayMesh:
	var c := RandomNumberGenerator.new()
	c.seed = 900 + v * 53
	# una sfera a pochi spicchi con i vertici spostati: spigoli vivi, mai due uguali
	var giri := 7
	var fasce := 4
	var punti := []
	for y in range(fasce + 1):
		var riga: Array[Vector3] = []
		var a := PI * y / fasce
		for x in range(giri):
			var b := TAU * (x + 0.5 * (y % 2)) / giri
			var r := 0.5 * c.randf_range(0.72, 1.12)
			riga.append(Vector3(sin(a) * cos(b) * r, cos(a) * r * 0.8, sin(a) * sin(b) * r) if y > 0 and y < fasce else Vector3(0, cos(a) * 0.40, 0))
		punti.append(riga)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for y in range(fasce):
		for x in range(giri):
			var z := (x + 1) % giri
			var a: Vector3 = punti[y][x]
			var b: Vector3 = punti[y][z]
			var d: Vector3 = punti[y + 1][x]
			var e: Vector3 = punti[y + 1][z]
			if y > 0:
				_tri(st, a, b, d, 0.9, 0.9, 0.2)
			if y < fasce - 1:
				_tri(st, b, e, d, 0.9, 0.2, 0.2)
	st.generate_normals()
	return st.commit()


## Colore dei vertici: r = quanto si è sullo spigolo, g = altezza (la terra resta attaccata al piede).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ra: float, rb: float, rc: float) -> void:
	for v in [[a, ra], [c, rc], [b, rb]]:          # Godot vuole le facce in senso orario
		st.set_color(Color(v[1], clampf((v[0] as Vector3).y, 0.0, 1.0), 0.0))
		st.add_vertex(v[0])


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, dentro: float, fuori: float) -> void:
	_tri(st, a, b, c, dentro, fuori, fuori)
	_tri(st, a, c, d, dentro, fuori, dentro)
