class_name Drappo
extends MeshInstance3D
## Un telo appeso che si muove al vento (shader/drappo.gdshader): stendardi di villaggi, torri e pagode, drappi laceri delle rovine.
## Tutti usano la stessa forma e lo stesso materiale: cambiano la scala e i valori dell'istanza. (Ha uno script, perciò Edifici.fondi non lo fonde: il vento
## si calcola dal bordo in alto del telo, e in una forma fusa quel bordo non c'è più.)

static var _telo: QuadMesh
static var _materia: ShaderMaterial


## `pos`: il centro del bordo in alto. La faccia guarda +z del genitore, `giro` la volta. `logoro` 0-1; `segno` 0 niente, 1 loto nel disco, 2 il trono a cinque lame, -1 uno straccio
## (senza nemmeno il gallone d'oro).
static func crea(genitore: Node3D, pos: Vector3, largo: float, alto: float, colore: Color, logoro := 0.0, segno := 1.0, giro := 0.0, vista := 170.0) -> Drappo:
	if _telo == null:
		_telo = QuadMesh.new()
		_telo.size = Vector2.ONE
		_telo.center_offset = Vector3(0, -0.5, 0)
		_telo.subdivide_width = 9
		_telo.subdivide_depth = 17
		_materia = ShaderMaterial.new()
		_materia.shader = preload("res://shader/drappo.gdshader")
	var d := Drappo.new()
	d.mesh = _telo
	d.material_override = _materia
	d.position = pos
	d.rotation.y = giro
	d.scale = Vector3(largo, alto, 1.0)
	d.extra_cull_margin = 0.8
	d.visibility_range_end = vista
	var c := colore.srgb_to_linear()
	d.set_instance_shader_parameter("colore", Vector3(c.r, c.g, c.b))
	d.set_instance_shader_parameter("logoro", logoro)
	d.set_instance_shader_parameter("segno", segno)
	genitore.add_child(d)
	return d
