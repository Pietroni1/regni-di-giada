class_name Tenda
extends MeshInstance3D
## Un telo teso fra quattro punti (verande, vele d'ombra): fa la pancia sotto il suo peso, gli orli rientrano fra un legaccio e l'altro, il vento lo gonfia
## (shader/tenda.gdshader). Ha uno script, perciò Edifici.fondi non lo fonde. Per i teli appesi in alto e liberi in basso c'è Drappo.

const FITTO := 14

static var _materia: ShaderMaterial


## I quattro angoli in giro (coordinate di `genitore`); `cala` = quanti metri scende in mezzo; `righe` = quante strisce del secondo colore.
static func crea(genitore: Node3D, a: Vector3, b: Vector3, c: Vector3, d: Vector3, colore: Color, riga := Color(0.72, 0.58, 0.36), cala := 0.5, righe := 0, logoro := 0.25, vista := 150.0) -> Tenda:
	if _materia == null:
		_materia = ShaderMaterial.new()
		_materia.shader = preload("res://shader/tenda.gdshader")
	var centro := (a + b + c + d) * 0.25
	var largo := (a.distance_to(b) + d.distance_to(c)) * 0.5
	var alto := (a.distance_to(d) + b.distance_to(c)) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(FITTO + 1):
		for i in range(FITTO + 1):
			var u := float(i) / FITTO
			var v := float(j) / FITTO
			var su := sin(PI * u)
			var sv := sin(PI * v)
			var uu := 0.5 + (u - 0.5) * (1.0 - 0.13 * sv)
			var vv := 0.5 + (v - 0.5) * (1.0 - 0.13 * su)
			var p := a.lerp(b, uu).lerp(d.lerp(c, uu), vv) - centro
			p.y -= cala * pow(su * sv, 0.75) + 0.10 * cala * (su + sv)
			p.y += 0.035 * sin(atan2(u - 0.5, v - 0.5) * 12.0) * (1.0 - su * sv)          # le pieghe che partono dai legacci
			st.set_uv(Vector2(u * largo, v * alto))
			st.set_uv2(Vector2(u, v))
			st.add_vertex(p)
	for j in range(FITTO):
		for i in range(FITTO):
			var k := j * (FITTO + 1) + i
			for q in [k, k + 1, k + FITTO + 2, k, k + FITTO + 2, k + FITTO + 1]:
				st.add_index(q)
	st.generate_normals()
	var t := Tenda.new()
	t.mesh = st.commit()
	t.material_override = _materia
	t.position = centro
	t.extra_cull_margin = 0.5
	t.visibility_range_end = vista
	var c1 := colore.srgb_to_linear()
	var c2 := riga.srgb_to_linear()
	t.set_instance_shader_parameter("colore", Vector3(c1.r, c1.g, c1.b))
	t.set_instance_shader_parameter("riga", Vector3(c2.r, c2.g, c2.b))
	t.set_instance_shader_parameter("vita", Vector4(righe, logoro, largo, alto))
	genitore.add_child(t)
	return t


## Un tappeto steso per terra: `dove` è il centro, `misura` largo × lungo (z). Ondulato appena, coi lembi che non stanno mai del tutto giù.
static func tappeto(genitore: Node3D, dove: Vector3, giro: float, misura: Vector2, campo := Color(0.40, 0.08, 0.06), scuro := Color(0.08, 0.10, 0.19), filo := Color(0.80, 0.62, 0.36), logoro := 0.45) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := maxi(6, roundi(misura.x / 0.16))
	var nz := maxi(6, roundi(misura.y / 0.16))
	var s := dove.x * 1.7 + dove.z * 0.9
	var alto := func(x: float, z: float) -> float:
		var orlo := minf(misura.x * 0.5 - absf(x), misura.y * 0.5 - absf(z))
		return 0.020 + 0.010 * sin(x * 5.1 + s) * sin(z * 3.7 + s * 0.6) + 0.030 * maxf(0.0, sin(x * 2.3 + z * 1.9 + s) - 0.72) * smoothstep(0.0, 0.3, orlo)
	for j in range(nz + 1):
		for i in range(nx + 1):
			var x := (float(i) / nx - 0.5) * misura.x
			var z := (float(j) / nz - 0.5) * misura.y
			var y: float = alto.call(x, z)
			st.set_color(Color(1, 1, 1) * (1.0 - clampf((0.024 - y) * 12.0, 0.0, 0.25)))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, y, z))
	for j in range(nz):
		for i in range(nx):
			var k := j * (nx + 1) + i
			for q in [k, k + 1, k + nx + 2, k, k + nx + 2, k + nx + 1]:
				st.add_index(q)
	st.generate_normals()
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/tappeto.gdshader")
	m.set_shader_parameter("campo", campo)
	m.set_shader_parameter("scuro", scuro)
	m.set_shader_parameter("filo", filo)
	m.set_shader_parameter("misura", misura)
	m.set_shader_parameter("logoro", logoro)
	var t := MeshInstance3D.new()
	t.mesh = st.commit()
	t.material_override = m
	t.position = dove
	t.rotation.y = giro
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.visibility_range_end = 70.0
	genitore.add_child(t)
	return t
