class_name Comete
extends MeshInstance3D
## Le luci che girano attorno a chi porta un'armatura o un'arma molto potenziata: comete con la coda, stelle, fili di costellazione. Prima erano particelle che
## giravano su un perno e lasciavano dietro file di pallini sfocati: sei emettitori, sei perni e sei animazioni a figura. Ora è una mesh sola e la strada la fa lo
## shader (comete.gdshader): un disegno, nessun conto nel gioco.

const PASSI := 18
static var _fatte := {}
static var _mat: ShaderMaterial = null

var _st: SurfaceTool
var _lontano := 0.0


## Una cometa: `giri` al secondo (col segno), `coda` in giri, `larga` e `testa` in metri; `pende` inclina l'orbita; `sale` e `ogni`: quanti metri sale e in quanti secondi (lungo un'arma).
static func cometa(raggio: float, alto: float, giri: float, fase: float, coda := 0.22, larga := 0.026, testa := 0.085, pende := Vector2.ZERO, due := 0.0, sale := 0.0, ogni := 0.0) -> Array:
	return ["cometa", raggio, alto, giri, fase, coda, larga, testa, pende, due, sale, ogni]


## Una costellazione che gira piano: le stelle una dopo l'altra (fase, altezza, misura), unite da un filo; `chiusa` torna alla prima.
static func costellazione(raggio: float, giri: float, stelle: Array, chiusa := true, larga := 0.007) -> Array:
	return ["costellazione", raggio, giri, stelle, chiusa, larga]


static func crea(chiave: String, cose: Array, c1: Color, c2: Color, vista := 48.0) -> Comete:
	var n := Comete.new()
	n.name = "Comete"
	if not _fatte.has(chiave):
		_fatte[chiave] = n._mesh(cose)
	n.mesh = _fatte[chiave][0]
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shader/comete.gdshader")
	n.material_override = _mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = _fatte[chiave][1]                # i pezzi stanno dove li mette lo shader: la scatola va detta
	n.visibility_range_end = vista
	n.set_instance_shader_parameter(&"colore", c1)
	n.set_instance_shader_parameter(&"colore2", c2)
	return n


func _mesh(cose: Array) -> Array:
	_st = SurfaceTool.new()
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	_st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var basso := INF
	var alto := -INF
	var seme := 0.13
	for c: Array in cose:
		seme = fposmod(seme + 0.381966, 1.0)
		if c[0] == "cometa":
			var q: Vector2 = c[8]
			var piega := Color(q.x, q.y, c[10], c[11])
			var dati := Color(c[3], c[4], c[5], c[6])
			var dove := Vector2(c[1], c[2])
			for i in range(PASSI):
				_quadro(Vector2(i / float(PASSI), (i + 1) / float(PASSI)), Color(0.0, c[9], seme), dove, dati, piega)
			_stella(Color(0.5, c[9], seme), dove, Color(c[3], c[4], c[5], c[7]), piega)
			_misura(float(c[1]) + float(c[7]))
			var sporge: float = float(c[1]) * maxf(absf(q.x), absf(q.y)) + float(c[7])
			basso = minf(basso, float(c[2]) - sporge)
			alto = maxf(alto, float(c[2]) + float(c[10]) + sporge)
		else:
			var stelle: Array = c[3]
			for i in range(stelle.size()):
				var a: Array = stelle[i]
				_stella(Color(0.5, 0.5, fposmod(seme + i * 0.37, 1.0)), Vector2(c[1], a[1]), Color(c[2], a[0], 0.0, a[2]), Color(0, 0, 0, 0))
				basso = minf(basso, float(a[1]) - 0.2)
				alto = maxf(alto, float(a[1]) + 0.2)
				if i + 1 < stelle.size() or c[4]:
					var b: Array = stelle[(i + 1) % stelle.size()]
					_quadro(Vector2(0.0, 1.0), Color(1.0, 0.0, fposmod(seme + i * 0.29, 1.0)), Vector2(c[1], a[1]), Color(c[2], a[0], b[0], c[5]), Color(0, 0, b[1], 0))
			_misura(float(c[1]) + 0.2)
	var m := _st.commit()
	_st = null
	return [m, AABB(Vector3(-_lontano, basso, -_lontano), Vector3(_lontano * 2.0, alto - basso, _lontano * 2.0))]


func _misura(r: float) -> void:
	_lontano = maxf(_lontano, r)


func _vertice(uv: Vector2, col: Color, dove: Vector2, dati: Color, piega: Color) -> void:
	_st.set_uv(uv)
	_st.set_uv2(dove)
	_st.set_color(col)
	_st.set_custom(0, dati)
	_st.set_custom(1, piega)
	_st.add_vertex(Vector3(uv.x, uv.y, 0.0))


func _quadro(u: Vector2, col: Color, dove: Vector2, dati: Color, piega: Color) -> void:
	for v: Vector2 in [Vector2(u.x, -1), Vector2(u.y, -1), Vector2(u.y, 1), Vector2(u.x, -1), Vector2(u.y, 1), Vector2(u.x, 1)]:
		_vertice(v, col, dove, dati, piega)


func _stella(col: Color, dove: Vector2, dati: Color, piega: Color) -> void:
	for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		_vertice(v, col, dove, dati, piega)
