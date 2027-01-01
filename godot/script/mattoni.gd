class_name Mattoni
extends RefCounted
## Le stanze dello stile antico si tirano su a mattoni squadrati, come si faceva alla fine degli anni Novanta: scatole, prismi, archi a dieci tratti. Tutto quello che si aggiunge
## finisce in una mesh sola (`nodo`): una stanza intera è un disegno. Le texture stanno in uno strato per materia (UV2.x) e sono distese nel mondo, quattro metri l'una, così
## due pezzi accostati continuano lo stesso disegno. UV2.y a uno: il pezzo è grande e svanisce se copre la visuale (archi, travi, soffitti).
##
## `posa(o, n)` mette l'origine e il davanti: da lì in poi x va a destra (per chi guarda il pezzo), y in alto, z verso chi guarda.

var tinta := Color.WHITE              # rgb: quanto è chiara la materia; a: quanto fa luce ciò che fa luce
var grande := false
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _u := PackedVector2Array()
var _u2 := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()
var _t := Transform3D.IDENTITY


func posa(o: Vector3, n := Vector3.BACK) -> Mattoni:
	_t = Transform3D(Basis(Vector3.UP.cross(n), Vector3.UP, n), o)
	return self


func gira(o: Vector3, giro: float, piega := Vector3.ZERO) -> Mattoni:
	_t = Transform3D(Basis(Vector3.UP, giro) * Basis.from_euler(piega), o)
	return self


## Un quadrilatero, i vertici in senso orario per chi lo guarda. `uv` vuoto: disteso nel mondo, spostato di `sposta` metri.
func quadro(a: Vector3, b: Vector3, c: Vector3, d: Vector3, strato: int, uv := PackedVector2Array(), sposta := Vector2.ZERO) -> void:
	var p := [_t * a, _t * b, _t * c, _t * d]
	var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
	if n.length_squared() < 1e-10:
		n = (p[3] - p[0]).cross(p[2] - p[0])
	n = n.normalized()
	var k := _v.size()
	for j in range(4):
		var q: Vector3 = p[j]
		_v.append(q)
		_n.append(n)
		if uv.size() == 4:
			_u.append(uv[j])
		elif absf(n.y) > 0.75:
			_u.append(Vector2(q.x + sposta.x, q.z + sposta.y) * 0.25)
		else:
			var r := Vector3.UP.cross(n).normalized()
			_u.append(Vector2(q.dot(r) + sposta.x, -q.y + sposta.y) * 0.25)
		_u2.append(Vector2(strato, 1.0 if grande else 0.0))
		_c.append(tinta)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## Una faccia ritta verso chi guarda, da (x0, y0) a (x1, y1).
func faccia(x0: float, y0: float, x1: float, y1: float, z: float, strato: int, sposta := Vector2.ZERO) -> void:
	if x1 - x0 < 0.01 or y1 - y0 < 0.01:
		return
	quadro(Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z), strato, PackedVector2Array(), sposta)


## Come `faccia`, con la texture intera (o il pezzo `r`, in parti di texture) tesa dentro.
func quadretto(x0: float, y0: float, x1: float, y1: float, z: float, strato: int, r := Rect2(0, 0, 1, 1)) -> void:
	quadro(Vector3(x0, y1, z), Vector3(x1, y1, z), Vector3(x1, y0, z), Vector3(x0, y0, z), strato,
			PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]))


## Una scatola: centro, misure. `senza`: le facce che non si vedono («s» sotto, «t» sopra, «d» dietro).
func scatola(c: Vector3, m: Vector3, strato: int, senza := "s", sposta := Vector2.ZERO, sopra := -1) -> void:
	var a := c - m * 0.5
	var b := c + m * 0.5
	var vuoto := PackedVector2Array()
	quadro(Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, a.y, b.z), Vector3(a.x, a.y, b.z), strato, vuoto, sposta)
	quadro(Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(b.x, a.y, a.z), Vector3(b.x, a.y, b.z), strato, vuoto, sposta)
	quadro(Vector3(a.x, b.y, a.z), Vector3(a.x, b.y, b.z), Vector3(a.x, a.y, b.z), Vector3(a.x, a.y, a.z), strato, vuoto, sposta)
	if not senza.contains("d"):
		quadro(Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, a.y, a.z), Vector3(b.x, a.y, a.z), strato, vuoto, sposta)
	if not senza.contains("t"):
		quadro(Vector3(a.x, b.y, a.z), Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), Vector3(a.x, b.y, b.z), sopra if sopra >= 0 else strato)
	if not senza.contains("s"):
		quadro(Vector3(a.x, a.y, b.z), Vector3(b.x, a.y, b.z), Vector3(b.x, a.y, a.z), Vector3(a.x, a.y, a.z), strato)


## Un prisma (o un tronco di piramide) ritto: raggi sotto e sopra. `giri`: quante volte la texture gira attorno (0: distesa nel mondo).
func prisma(p: Vector3, r0: float, r1: float, y0: float, y1: float, strato: int, lati := 8, giri := 0.0, sopra := -1, sotto := false) -> void:
	for k in range(lati):
		var a := (k - 0.5) * TAU / lati
		var b := (k + 0.5) * TAU / lati
		var da := Vector3(sin(a), 0, cos(a))
		var fa := Vector3(sin(b), 0, cos(b))
		var uv := PackedVector2Array()
		if giri > 0.0:
			var u0 := giri * k / lati
			var u1 := giri * (k + 1) / lati
			uv = PackedVector2Array([Vector2(u0, -y1 * 0.25), Vector2(u1, -y1 * 0.25), Vector2(u1, -y0 * 0.25), Vector2(u0, -y0 * 0.25)])
		quadro(p + da * r1 + Vector3(0, y1, 0), p + fa * r1 + Vector3(0, y1, 0), p + fa * r0 + Vector3(0, y0, 0), p + da * r0 + Vector3(0, y0, 0), strato, uv)
		if sopra >= 0:
			quadro(p + Vector3(0, y1, 0), p + fa * r1 + Vector3(0, y1, 0), p + da * r1 + Vector3(0, y1, 0), p + Vector3(0, y1, 0), sopra)
		if sotto:
			quadro(p + Vector3(0, y0, 0), p + da * r0 + Vector3(0, y0, 0), p + fa * r0 + Vector3(0, y0, 0), p + Vector3(0, y0, 0), strato)


## Un muro con l'arco: apertura larga 2 w, che curva da `yi` a `yi + su`, piena fino ad `alto`; grossa da z1 (dietro) a z0 (davanti).
func arco(w: float, yi: float, su: float, alto: float, z0: float, z1: float, strato: int, sotto: int, passi := 10) -> void:
	for k in range(passi):
		var a := PI - PI * k / passi
		var b := PI - PI * (k + 1) / passi
		var x0 := cos(a) * w
		var x1 := cos(b) * w
		var ya := yi + sin(a) * su
		var yb := yi + sin(b) * su
		quadro(Vector3(x0, alto, z0), Vector3(x1, alto, z0), Vector3(x1, yb, z0), Vector3(x0, ya, z0), strato)
		quadro(Vector3(x1, alto, z1), Vector3(x0, alto, z1), Vector3(x0, ya, z1), Vector3(x1, yb, z1), strato)
		quadro(Vector3(x0, ya, z0), Vector3(x1, yb, z0), Vector3(x1, yb, z1), Vector3(x0, ya, z1), sotto)


## L'anello di conci attorno all'arco, che sporge di `z0 - z1`; `largo` il concio.
func anello(w: float, yi: float, su: float, largo: float, z0: float, z1: float, strato: int, passi := 11) -> void:
	for k in range(passi):
		var a := PI - PI * k / passi
		var b := PI - PI * (k + 1) / passi
		var fuori := largo + (0.14 if k % 2 == 0 else 0.0)                       # un concio sì e uno no sporge di più
		var pa := Vector3(cos(a) * w, yi + sin(a) * su, 0)
		var pb := Vector3(cos(b) * w, yi + sin(b) * su, 0)
		var qa := Vector3(cos(a) * (w + fuori), yi + sin(a) * (su + fuori), 0)
		var qb := Vector3(cos(b) * (w + fuori), yi + sin(b) * (su + fuori), 0)
		var f := Vector3(0, 0, z0)
		var d := Vector3(0, 0, z1)
		var u := fposmod(k * 0.37, 1.0)
		var uv := PackedVector2Array([Vector2(u, 0), Vector2(u + 0.22, 0), Vector2(u + 0.2, 0.14), Vector2(u + 0.02, 0.14)])
		quadro(qa + f, qb + f, pb + f, pa + f, strato, uv)
		quadro(qb + f, qa + f, qa + d, qb + d, strato, uv)
		quadro(pa + f, pb + f, pb + d, pa + d, strato, uv)
		quadro(qa + f, pa + f, pa + d, qa + d, strato, uv)
		quadro(pb + f, qb + f, qb + d, pb + d, strato, uv)


func vuoto() -> bool:
	return _i.is_empty()


## Tutto in una mesh, oppure divisa in riquadri di `lato` metri: quelli fuori vista non si disegnano, e nessuno prende la luce di tutte le torce della sala.
func nodi(genitore: Node3D, mat: Material, vista := 0.0, ombra := true, lato := 12.0) -> void:
	var case_ := {}
	for q in range(_v.size() / 4):
		var m := (_v[q * 4] + _v[q * 4 + 2]) * 0.5 - _n[q * 4] * 0.05
		var k := Vector2i(floori(m.x / lato), floori(m.z / lato))
		if not case_.has(k):
			case_[k] = Mattoni.new()
		var b: Mattoni = case_[k]
		var da := b._v.size()
		for j in range(q * 4, q * 4 + 4):
			b._v.append(_v[j])
			b._n.append(_n[j])
			b._u.append(_u[j])
			b._u2.append(_u2[j])
			b._c.append(_c[j])
		b._i.append_array([da, da + 1, da + 2, da, da + 2, da + 3])
	for k: Vector2i in case_:
		(case_[k] as Mattoni).nodo(genitore, mat, vista, ombra)


func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v
	a[Mesh.ARRAY_NORMAL] = _n
	if not _u.is_empty():                                                     # (chi fa solo ombra non ha texture)
		a[Mesh.ARRAY_TEX_UV] = _u
		a[Mesh.ARRAY_TEX_UV2] = _u2
		a[Mesh.ARRAY_COLOR] = _c
	a[Mesh.ARRAY_INDEX] = _i
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func nodo(genitore: Node3D, mat: Material, vista := 0.0, ombra := true) -> MeshInstance3D:
	if vuoto():
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = mesh()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if ombra else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = vista
	genitore.add_child(mi)
	return mi


## Quello che non si vede e fa ombra soltanto.
func sola_ombra(genitore: Node3D, mat: Material, vista := 0.0) -> MeshInstance3D:
	var mi := nodo(genitore, mat, vista)
	if mi != null:
		mi.name = "ombra"
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return mi
