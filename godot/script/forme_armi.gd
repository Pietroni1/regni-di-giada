extends RefCounted
## Forme delle armi costruite da codice (nessun asset esterno, tutto originale): lame a sezione esagonale con filo
## e dorso, sagome estruse, tubi curvi, anelli. Ogni funzione riempie un nodo «presa» creato da Equip.impugna:
## origine = centro del pugno, +y = lato del pollice (verso la punta della lama), +z = lato delle dita (direzione
## di un pugno), +x = palmo nella mano destra e dorso della mano nella sinistra. Il filo delle lame sta verso -x.
## Ogni parte che deve accendersi con il potenziamento (lama, filo, incisioni) ha il metadato «accendi».

const ACCENDI := "accendi"

static var _mats: Dictionary = {}
static var _mesh: Dictionary = {}
static var _fuse: Dictionary = {}          # le armi già forgiate: vedi `_forgia`


# ------------------------------------------------------------------ materiali
static func acciaio(c: Color, ruvido := 0.3, vertici := false) -> StandardMaterial3D:
	var k := "a%s%s%s" % [c.to_html(), ruvido, vertici]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.5
	m.roughness = ruvido
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = vertici
	_mats[k] = m
	return m


static func opaco(c: Color, ruvido := 0.8) -> StandardMaterial3D:
	var k := "o%s%s" % [c.to_html(), ruvido]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvido
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[k] = m
	return m


## Parte luminosa (gemme, incisioni): emissione moderata, il bloom fa il resto.
static func luce(c: Color, en := 1.5) -> StandardMaterial3D:
	var k := "l%s%s" % [c.to_html(), en]
	if _mats.has(k):
		return _mats[k]
	var m := StandardMaterial3D.new()
	# un tizzone dietro un vetro vecchio, non una lampadina: con tutta la luce che chiedeva, la testa del bastone era un tondo bianco
	m.albedo_color = c.darkened(0.55)
	m.roughness = 0.55
	m.emission_enabled = true
	m.emission = Color.from_hsv(c.h, c.s, minf(c.v, 0.66))
	m.emission_energy_multiplier = 0.45 + 0.25 * minf(en, 3.0)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats[k] = m
	return m


## L'acciaio (e il legno) delle armi: shader/arma.gdshader. Dal grado 3 l'arma di notte si desta: per ogni tipo, il disegno
## che si accende, il colore che prende il metallo al buio e la luce dei segni.
const NOTTE := {
	"spada": [1, Color(0.10, 0.06, 0.05), Color(1.0, 0.45, 0.14)],
	"pugnale": [2, Color(0.085, 0.04, 0.085), Color(0.88, 0.15, 0.15)],
	"arco": [3, Color(0.09, 0.06, 0.05), Color(1.0, 0.55, 0.22)],
	"pugni": [4, Color(0.12, 0.05, 0.035), Color(1.0, 0.46, 0.10)],
	"bastone": [5, Color(0.05, 0.075, 0.04), Color(0.46, 0.72, 0.20)],
	"falce": [6, Color(0.10, 0.03, 0.035), Color(1.0, 0.20, 0.10)],
}

## parte: 0 metallo, 1 lama, 2 asta (un `tubo`). tratto: da dove a dove corrono i segni (metri); largo: larghezza della lama.
static func mat_arma(tipo: String, g: int, parte: int, colore: Color, ruvido := 0.3, tratto := Vector2(0.1, 1.0), largo := 0.12) -> ShaderMaterial:
	var k := "w%s%d%d%s%s%s%s" % [tipo, g, parte, colore.to_html(), ruvido, tratto, largo]
	if _mats.has(k):
		return _mats[k]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/arma.gdshader")
	var n: Array = NOTTE[tipo]
	m.set_shader_parameter("tinta", colore)
	m.set_shader_parameter("ruvido", ruvido)
	m.set_shader_parameter("metallo", 0.0 if parte == 2 else 0.5)
	m.set_shader_parameter("parte", parte)
	m.set_shader_parameter("motivo", n[0])
	m.set_shader_parameter("segni", (0.0 if g < 3 else (0.7 if g == 3 else 1.0)) * (0.35 if tipo == "arco" else 1.0))
	m.set_shader_parameter("scuro", n[1])
	m.set_shader_parameter("lume", n[2])
	m.set_shader_parameter("tratto", tratto)
	m.set_shader_parameter("largo", largo)
	_mats[k] = m
	return m


## La fasciatura di un'impugnatura: corda o cuoio a giri stretti; `rombi`: il nastro incrociato di un'elsa, con la pelle di razza che si vede nei rombi (il cilindro dev'essere sull'asse dell'arma).
static func fascia(c: Color, rombi := false) -> ShaderMaterial:
	var k := "f%s%s" % [c.to_html(), rombi]
	if not _mats.has(k):
		_mats[k] = _mat_semplice(4 if rombi else 3, c)
	return _mats[k]


## Un tizzone: occhi, gemme, perle. Una crosta nera che arde sotto, e prende il colore del potenziamento.
static func tizzone(c: Color) -> ShaderMaterial:
	var k := "t%s" % c.to_html()
	if not _mats.has(k):
		_mats[k] = _mat_semplice(5, Color(0.12, 0.10, 0.09))
		(_mats[k] as ShaderMaterial).set_shader_parameter("lume", c)
	return _mats[k]


## Il ferro, il bronzo, il legno e la lacca di chi non gioca (lance, falcioni, puntali): lo stesso materiale delle armi vere, steso dai tre lati. Con una tinta unita erano di plastica.
static func ferro(c: Color) -> ShaderMaterial:
	var k := "g0%s" % c.to_html()
	if not _mats.has(k):
		_mats[k] = _mat_semplice(0, c)
	return _mats[k]


static func legno(c: Color) -> ShaderMaterial:
	var k := "g6%s" % c.to_html()
	if not _mats.has(k):
		_mats[k] = _mat_semplice(6, c)
	return _mats[k]


static func _mat_semplice(parte: int, c: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/arma.gdshader")
	m.set_shader_parameter("tinta", c)
	m.set_shader_parameter("ruvido", 0.9)
	m.set_shader_parameter("metallo", 0.0)
	m.set_shader_parameter("parte", parte)
	return m


## Una fiamma viva, dritta comunque si muova l'arma (alone_arma.gdshader, `affila` 0): larga e alta in metri, il piede nell'origine del nodo. Erano palle di luce verde.
static func fiamma(misura: Vector2, pos: Vector3, c: Color, gen: Node3D) -> MeshInstance3D:
	var k := "v%s" % c.to_html()
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/alone_arma.gdshader")
		m.set_shader_parameter("colore", c)
		m.set_shader_parameter("colore2", c)
		_mats[k] = m
	var q := QuadMesh.new()
	q.size = misura
	q.center_offset = Vector3(0, misura.y * 0.5, 0)
	var mi := _mi(q, _mats[k], gen, pos)
	mi.set_meta(ACCENDI, true)
	return mi


## La strada della lama principale, dal codolo alla punta: la seguono il fuoco e le faville di un'arma accesa (Equip.effetti_arma). La prima lama posata vince.
static func _strada(gen: Node3D, punti: PackedVector3Array) -> void:
	if not gen.has_meta("strada"):
		gen.set_meta("strada", punti)


# ------------------------------------------------------------------ mattoni
static func _mi(mesh: Mesh, m: Material, gen: Node3D, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gen.add_child(mi)
	return mi


static func cil(r_alto: float, r_basso: float, h: float, pos: Vector3, m: Material, gen: Node3D, rot := Vector3.ZERO, lati := 10) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r_alto
	c.bottom_radius = r_basso
	c.height = h
	c.radial_segments = lati
	c.rings = 1
	return _mi(c, m, gen, pos, rot)


static func scatola(dim: Vector3, pos: Vector3, m: Material, gen: Node3D, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = dim
	return _mi(b, m, gen, pos, rot)


static func sfera(r: float, pos: Vector3, m: Material, gen: Node3D, scala := Vector3.ONE, lati := 12) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = lati
	s.rings = maxi(4, lati / 2)
	var mi := _mi(s, m, gen, pos)
	mi.scale = scala
	return mi


## Anello (toro) nel piano XZ, ruotato da rot.
static func anello(r: float, sp: float, m: Material, gen: Node3D, pos: Vector3, rot := Vector3.ZERO, lati := 20) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = r - sp
	t.outer_radius = r + sp
	t.rings = lati
	t.ring_segments = 8
	return _mi(t, m, gen, pos, rot)


## Lama a stazioni [y, x_filo, x_dorso, spessore]: sezione a sei punti (filo, spigoli del dorso piatto, davanti e dietro),
## ombreggiatura piatta e colori dei vertici che schiariscono il filo.
static func lama(st: Array, m: Material, gen: Node3D) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var anelli: Array = []
	for r in st:
		var y: float = r[0]
		var xl: float = r[1]
		var xr: float = r[2]
		var h: float = r[3]
		var xa := lerpf(xl, xr, 0.36)
		var xb := lerpf(xl, xr, 0.64)
		anelli.append([Vector3(xl, y, 0), Vector3(xa, y, h), Vector3(xb, y, h), Vector3(xr, y, 0), Vector3(xb, y, -h), Vector3(xa, y, -h)])
	var col := [Color(1, 1, 1), Color(0.8, 0.8, 0.82), Color(0.8, 0.8, 0.82), Color(0.62, 0.62, 0.66), Color(0.8, 0.8, 0.82), Color(0.8, 0.8, 0.82)]
	var qua := [0.0, 0.36, 0.64, 1.0, 0.64, 0.36]               # a che punto della larghezza (per arma.gdshader), con i metri in y
	for k in range(anelli.size() - 1):
		var r0: Array = anelli[k]
		var r1: Array = anelli[k + 1]
		for j in range(6):
			var j2 := (j + 1) % 6
			for v in [[r0[j], j], [r0[j2], j2], [r1[j2], j2], [r0[j], j], [r1[j2], j2], [r1[j], j]]:
				s.set_color(col[v[1]])
				s.set_uv(Vector2(qua[v[1]], (v[0] as Vector3).y))
				s.add_vertex(v[0])
	s.generate_normals()
	var mi := _mi(s.commit(), m, gen)
	mi.set_meta(ACCENDI, true)
	var via := PackedVector3Array()
	for r in st:
		via.append(Vector3((float(r[1]) + float(r[2])) * 0.5, r[0], 0))
	_strada(gen, via)
	return mi


## Profilo di una lama: l'ultimo tratto si stringe in punta. denti = [[t, lunghezza_t, altezza]] sul dorso (uncini rivolti
## all'elsa); onda = ampiezza di un'ondulazione (lame serpentine); filo_denti = come denti ma sul filo.
static func profilo(y0: float, lunga: float, w0: float, w1: float, curva: float, h: float, punta := 0.14, denti := [], onda := 0.0, onde := 0.0, filo_denti := []) -> Array:
	var ys: Array = []
	var n := 14 if onda == 0.0 else 32
	for i in range(n + 1):
		ys.append(y0 + lunga * float(i) / n)
	for d in denti + filo_denti:
		ys.append(y0 + lunga * d[0] - 0.0004)
		ys.append(y0 + lunga * d[0])
		ys.append(y0 + lunga * (d[0] + d[1]))
	ys.sort()
	var out: Array = []
	for y in ys:
		var t := clampf((y - y0) / lunga, 0.0, 1.0)
		var w := lerpf(w0, w1, smoothstep(0.0, 1.0, t))
		var fp := clampf((t - (1.0 - punta)) / punta, 0.0, 1.0)
		w *= 1.0 - pow(fp, 1.6)
		var cx := curva * t * t + onda * sin(t * TAU * onde) * (1.0 - fp)
		var dorso := 0.0
		for d in denti:
			var u: float = (t - d[0]) / d[1]
			if u >= 0.0 and u < 1.0:
				dorso += d[2] * (1.0 - u)
		var filo := 0.0
		for d in filo_denti:
			var u: float = (t - d[0]) / d[1]
			if u >= 0.0 and u < 1.0:
				filo += d[2] * (1.0 - u)
		var hh := h * (1.0 - 0.4 * t) * (1.0 - pow(fp, 2.2))
		out.append([y, cx - w * 0.5 - filo, cx + w * 0.5 + dorso, hh])
	return out


## Sagoma estrusa: poligono nel piano xy, spessore lungo z (centrato).
static func estrudi(poly: PackedVector2Array, spess: float, m: Material, gen: Node3D, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var area := 0.0
	for i in range(poly.size()):
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		area += a.x * b.y - b.x * a.y
	if area < 0.0:
		poly.reverse()
	var tri := Geometry2D.triangulate_polygon(poly)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var z := spess * 0.5
	for i in range(0, tri.size(), 3):
		for k in range(3):
			var p := poly[tri[i + k]]
			s.add_vertex(Vector3(p.x, p.y, z))
		for k in [2, 1, 0]:
			var p := poly[tri[i + k]]
			s.add_vertex(Vector3(p.x, p.y, -z))
	for i in range(poly.size()):
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		for v in [Vector3(a.x, a.y, z), Vector3(a.x, a.y, -z), Vector3(b.x, b.y, -z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, -z), Vector3(b.x, b.y, z)]:
			s.add_vertex(v)
	s.generate_normals()
	return _mi(s.commit(), m, gen, pos, rot)


## Tubo curvo che segue una spezzata, con raggio variabile (rag = raggi nei punti); chiuso a un capo se il raggio lo permette.
static func tubo(pt: Array, rag: Array, m: Material, gen: Node3D, lati := 7, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := pt.size()
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anelli: Array = []
	var nor: Array = []
	var metri := PackedFloat32Array([0.0])          # lunghezza fino a ogni punto (UV.y; UV.x = giro)
	for i in range(1, n):
		metri.append(metri[i - 1] + (pt[i] as Vector3).distance_to(pt[i - 1]))
	var prec := Vector3.ZERO
	for i in range(n):
		var a: Vector3 = pt[maxi(i - 1, 0)]
		var b: Vector3 = pt[mini(i + 1, n - 1)]
		var t := (b - a).normalized()
		var nn: Vector3
		if i == 0:
			nn = t.cross(Vector3.FORWARD if absf(t.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
		else:
			nn = (prec - t * prec.dot(t)).normalized()
		prec = nn
		var bi := t.cross(nn)
		var r: Array = []
		var rn: Array = []
		for j in range(lati):
			var an := TAU * float(j) / lati
			var d := nn * cos(an) + bi * sin(an)
			rn.append(d)
			r.append((pt[i] as Vector3) + d * float(rag[i]))
		anelli.append(r)
		nor.append(rn)
	for i in range(n - 1):
		for j in range(lati):
			# in senso orario visto da fuori (è il dritto per Godot: al rovescio la luce arriva dal lato sbagliato)
			var q := [[i, j], [i + 1, j + 1], [i, j + 1], [i, j], [i + 1, j], [i + 1, j + 1]]
			for e in q:
				s.set_normal(nor[e[0]][e[1] % lati])
				s.set_uv(Vector2(float(e[1]) / lati, metri[e[0]]))
				s.set_uv2(Vector2(TAU * float(rag[e[0]]), 0.0))
				s.add_vertex(anelli[e[0]][e[1] % lati])
	for capo in [0, n - 1]:
		if float(rag[capo]) < 0.003:
			continue
		var cen: Vector3 = pt[capo]
		var verso := -1.0 if capo == 0 else 1.0
		var tt := ((pt[mini(capo + 1, n - 1)] as Vector3) - (pt[maxi(capo - 1, 0)] as Vector3)).normalized() * verso
		for j in range(lati):
			var j2 := (j + 1) % lati
			s.set_normal(tt)
			s.add_vertex(cen)
			if capo != 0:
				s.set_normal(tt)
				s.add_vertex(anelli[capo][j2])
				s.set_normal(tt)
				s.add_vertex(anelli[capo][j])
			else:
				s.set_normal(tt)
				s.add_vertex(anelli[capo][j])
				s.set_normal(tt)
				s.add_vertex(anelli[capo][j2])
	return _mi(s.commit(), m, gen, pos, rot)


## Foglia/penna allungata nel piano xy, dall'origine verso +x (poi ruotata da rot).
static func foglia(lung: float, larg: float, m: Material, gen: Node3D, pos := Vector3.ZERO, rot := Vector3.ZERO, spess := 0.012) -> MeshInstance3D:
	var p := PackedVector2Array([Vector2(0, -larg * 0.35), Vector2(lung * 0.4, -larg), Vector2(lung * 0.85, -larg * 0.45), Vector2(lung, 0), Vector2(lung * 0.55, larg * 0.55), Vector2(lung * 0.1, larg * 0.3)])
	return estrudi(p, spess, m, gen, pos, rot)


## Mezzaluna (arco fra due cerchi) centrata nell'origine, aperta verso +y se a0..a1 sta sotto l'orizzontale.
static func mezzaluna(re: float, ri: float, a0: float, a1: float, passi := 10) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(passi + 1):
		var a := deg_to_rad(lerpf(a0, a1, float(i) / passi))
		p.append(Vector2(cos(a), sin(a)) * re)
	for i in range(passi, -1, -1):
		var a := deg_to_rad(lerpf(a0, a1, float(i) / passi))
		var rr := ri
		p.append(Vector2(cos(a), sin(a)) * rr)
	return p


# ------------------------------------------------------------------ dai pezzi all'arma
## Un'arma è fatta di molti pezzi (la spada di grado 4 ne ha ventinove) e ogni pezzo in vista si disegna due volte, profondità e colore. La prima volta
## `fai` la costruisce su un banco e i pezzi dello stesso materiale si fondono; da lì in poi nasce già fusa. Restano distinti i pezzi che si accendono col
## potenziamento (ACCENDI) e, sotto un nodo loro, quelli che girano: `fai` rende quel nodo, oppure un valore qualsiasi (i punti d'incocco dell'arco).
static func _forgia(chiave: String, a: Node3D, fai: Callable) -> Variant:
	if not _fuse.has(chiave):
		var banco := Node3D.new()
		var reso: Variant = fai.call(banco)
		var gira: Node3D = reso if reso is Node3D else null
		var tutti := banco.find_children("*", "MeshInstance3D", true, false)
		var suoi: Array = []
		if gira != null:
			suoi = gira.find_children("*", "MeshInstance3D", true, false)
			if gira is MeshInstance3D:
				suoi.append(gira)
		var meta := {}
		for m in banco.get_meta_list():
			meta[m] = banco.get_meta(m)
		_fuse[chiave] = {"pezzi": fondi_pezzi(tutti.filter(func(n: Node) -> bool: return not n in suoi), banco), "meta": meta, "reso": null if gira != null else reso,
				"gira": gira.transform if gira != null else null, "girano": fondi_pezzi(suoi, gira) if gira != null else []}
		banco.free()
	var f: Dictionary = _fuse[chiave]
	_posa(f.pezzi, a)
	for m in f.meta:
		a.set_meta(m, f.meta[m])
	if f.gira == null:
		return f.reso
	var n := Node3D.new()
	n.transform = f.gira
	a.add_child(n)
	_posa(f.girano, n)
	return n


## Mette sotto `gen` i gruppi resi da `fondi_pezzi`. L'acciaio, il legno e l'osso (arma.gdshader) fanno ombra; fasciature, tizzoni, fiamme, fili e nappe no: si perdono nella loro.
static func _posa(gruppi: Array, gen: Node3D) -> void:
	for g: Dictionary in gruppi:
		var mi := _mi(g.mesh, g.mat, gen)
		if g.mat is ShaderMaterial and _fa_ombra(g.mat):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if g.accendi:
			mi.set_meta(ACCENDI, true)


static func _fa_ombra(m: ShaderMaterial) -> bool:
	var parte: Variant = m.get_shader_parameter("parte")
	return not m.shader.resource_path.ends_with("alone_arma.gdshader") and (parte == null or int(parte) < 3)


## Fonde sul posto dei pezzi fermi appena messi sotto `gen` (un collare di ciuffi, un turbante). Chi ne fa molti uguali ripesca la forma con la stessa chiave.
static func raduna(chiave: String, gen: Node3D, pezzi: Array) -> void:
	if not _fuse.has(chiave):
		_fuse[chiave] = fondi_pezzi(pezzi, gen)
	for n: Node in pezzi:
		gen.remove_child(n)
		n.free()
	for g: Dictionary in _fuse[chiave]:
		_mi(g.mesh, g.mat, gen).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Fonde delle mesh ferme, una per materiale, nelle coordinate di `rispetto`: [{ mesh, mat, accendi }]. Tiene normali, colori e tutte e due le UV.
static func fondi_pezzi(pezzi: Array, rispetto: Node3D) -> Array:
	var gruppi := {}
	for mi: MeshInstance3D in pezzi:
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var su: Node = mi
		while su != null and su != rispetto:
			t = (su as Node3D).transform * t
			su = su.get_parent()
		for si in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(si)
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var chiave := "%d %s" % [mat.get_instance_id() if mat != null else 0, mi.has_meta(ACCENDI)]
			var g: Dictionary = gruppi.get_or_add(chiave, {"mat": mat, "accendi": mi.has_meta(ACCENDI), "v": PackedVector3Array(), "n": PackedVector3Array(),
					"c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "i": PackedInt32Array()})
			var base: int = (g.v as PackedVector3Array).size()
			g.v.append_array(t * v)
			var norma := t.basis.inverse().transposed()
			for q: Vector3 in arr[Mesh.ARRAY_NORMAL]:
				g.n.append((norma * q).normalized())
			var c := PackedColorArray()
			if arr[Mesh.ARRAY_COLOR] != null:
				c = arr[Mesh.ARRAY_COLOR]
			else:
				c.resize(v.size())
				c.fill(Color.WHITE)
			g.c.append_array(c)
			for quale in [["uv", Mesh.ARRAY_TEX_UV], ["uv2", Mesh.ARRAY_TEX_UV2]]:
				var uv := PackedVector2Array()
				if arr[quale[1]] != null:
					uv = arr[quale[1]]
				else:
					uv.resize(v.size())
				g[quale[0]].append_array(uv)
			var indici: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			var rovescio := t.basis.determinant() < 0.0            # un pezzo specchiato ha i triangoli girati
			for k in range(0, indici.size(), 3):
				g.i.append(base + indici[k])
				g.i.append(base + indici[k + (2 if rovescio else 1)])
				g.i.append(base + indici[k + (1 if rovescio else 2)])
	var fatti: Array = []
	for g: Dictionary in gruppi.values():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g.v
		arr[Mesh.ARRAY_NORMAL] = g.n
		arr[Mesh.ARRAY_COLOR] = g.c
		arr[Mesh.ARRAY_TEX_UV] = g.uv
		arr[Mesh.ARRAY_TEX_UV2] = g.uv2
		arr[Mesh.ARRAY_INDEX] = g.i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		fatti.append({"mesh": m, "mat": g.mat, "accendi": g.accendi})
	return fatti


## Le due ghiere che chiudono una fasciatura, una per capo. (Gli anelli ogni quattro centimetri coprivano i rombi dell'elsa.)
static func _ghiere(y0: float, y1: float, r: float, m: Material, gen: Node3D) -> void:
	for y in [y0 + 0.010, y1 - 0.012]:
		cil(r * 1.14, r * 1.14, 0.022, Vector3(0, y, 0), m, gen)


# ------------------------------------------------------------------ ossa e lame storte
const OSSA := "res://modelli/ossa.glb"
static var _ossa: Dictionary = {}


## Una forma di tools/effetti/ossa.py: teschio, teschio_rado (per gli ornamenti), teschio_urlo, teschio_corvo, gabbia, bacino, osso, mano, costola, vertebra.
static func osso_mesh(nome: String) -> Mesh:
	if _ossa.is_empty():
		var s: Node = (load(OSSA) as PackedScene).instantiate()
		for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
			_ossa[String(mi.name)] = mi.mesh
		s.free()
	return _ossa.get(nome)


## Il materiale delle ossa. fuoco: il colore di ciò che arde nelle orbite.
static func mat_osso(fuoco: Color, arde := 2.4, tinta := Color(0.80, 0.72, 0.55)) -> ShaderMaterial:
	var k := "z%s%s%s" % [fuoco.to_html(), arde, tinta.to_html()]
	if _mats.has(k):
		return _mats[k]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/osso.gdshader")
	m.set_shader_parameter("fuoco", fuoco)
	m.set_shader_parameter("arde", arde)
	m.set_shader_parameter("osso", tinta)
	_mats[k] = m
	return m


static func ossa(nome: String, pos: Vector3, m: Material, gen: Node3D, scala := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := _mi(osso_mesh(nome), m, gen, pos, rot)
	mi.scale = scala
	return mi


## Una lama che segue una curva qualsiasi (falci, zanne): [punto (x, y), larghezza dalla parte del dorso, larghezza dalla parte del filo, spessore] per
## stazione. Il filo sta alla destra di chi la percorre dal codolo alla punta. Stesse coordinate di `lama` per arma.gdshader (u: 0 filo … 1 dorso, v: metri).
static func lama_curva(st: Array, m: Material, gen: Node3D) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_smooth_group(-1)
	var anelli: Array = []
	var metri := 0.0
	for i in range(st.size()):
		var p: Vector2 = st[i][0]
		var a: Vector2 = st[maxi(i - 1, 0)][0]
		var b: Vector2 = st[mini(i + 1, st.size() - 1)][0]
		var t := (b - a).normalized()
		var fuori := Vector2(-t.y, t.x)                    # il dorso
		if i > 0:
			metri += p.distance_to(st[i - 1][0])
		var dorso := p + fuori * float(st[i][1])
		var filo := p - fuori * float(st[i][2])
		var h: float = st[i][3]
		var xa := filo.lerp(dorso, 0.36)
		var xb := filo.lerp(dorso, 0.64)
		anelli.append([Vector3(filo.x, filo.y, 0), Vector3(xa.x, xa.y, h), Vector3(xb.x, xb.y, h), Vector3(dorso.x, dorso.y, 0), Vector3(xb.x, xb.y, -h), Vector3(xa.x, xa.y, -h), metri])
	var col := [Color(1, 1, 1), Color(0.8, 0.8, 0.82), Color(0.8, 0.8, 0.82), Color(0.62, 0.62, 0.66), Color(0.8, 0.8, 0.82), Color(0.8, 0.8, 0.82)]
	var qua := [0.0, 0.36, 0.64, 1.0, 0.64, 0.36]
	for k in range(anelli.size() - 1):
		var r0: Array = anelli[k]
		var r1: Array = anelli[k + 1]
		for j in range(6):
			var j2 := (j + 1) % 6
			for v in [[r0, j], [r1, j2], [r0, j2], [r0, j], [r1, j], [r1, j2]]:
				s.set_color(col[v[1]])
				s.set_uv(Vector2(qua[v[1]], v[0][6]))
				s.add_vertex(v[0][v[1]])
	s.generate_normals()
	var mi := _mi(s.commit(), m, gen)
	mi.set_meta(ACCENDI, true)
	var via := PackedVector3Array()
	for r in st:
		via.append(Vector3((r[0] as Vector2).x, (r[0] as Vector2).y, 0))
	_strada(gen, via)
	return mi


## Le stazioni di una falce: dal codolo, per tre punti di controllo, alla punta. larga: al terzo della lama; denti: tacche sul dorso.
static func falce_curva(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, larga: float, h: float, denti := 0, alti := 0.05, passi := 22) -> Array:
	var st: Array = []
	for i in range(passi + 1):
		var t := float(i) / passi
		var p := p0.bezier_interpolate(p1, p2, p3, t)
		var w := larga * (0.62 + 0.38 * smoothstep(0.0, 0.28, t)) * pow(1.0 - pow(t, 2.3), 0.72)
		var d := 0.0
		if denti > 0 and t > 0.10 and t < 0.80:
			var u := fposmod((t - 0.10) / 0.70 * denti, 1.0)
			d = alti * pow(1.0 - u, 1.4) * (1.0 - 0.4 * t)
		st.append([p, w * 0.42 + d, w * 0.58, h * (1.0 - 0.75 * t) + 0.0015])
	return st


static func _spunzone(da: Vector3, a: Vector3, r: float, m: Material, gen: Node3D, piega := Vector3.ZERO) -> MeshInstance3D:
	return tubo([da, da.lerp(a, 0.45) + piega * 0.7, da.lerp(a, 0.8) + piega * 0.6, a], [r, r * 0.74, r * 0.36, 0.0015], m, gen, 6)


## Un'asta storta di legno vecchio, coi nodi: da y0 a y1.
static func _asta(y0: float, y1: float, r: float, m: Material, gen: Node3D, storta := 0.018, nodi := 5) -> void:
	var pts: Array = []
	var rag: Array = []
	var n := 16
	for i in range(n + 1):
		var t := float(i) / n
		var y := lerpf(y0, y1, t)
		var via := smoothstep(0.12, 0.35, absf(y))              # dritta dove la si impugna
		pts.append(Vector3(sin(y * 4.3 + 0.7) * storta * via, y, cos(y * 3.1) * storta * 0.8 * via))
		rag.append(r * (1.0 + 0.26 * pow(maxf(sin(t * PI * nodi * 2.0), 0.0), 8.0) * via))
	tubo(pts, rag, m, gen, 9)


# ================================================================== SPADA (Lama)
## Gradi: 1 ferro largo e sbeccato · 2 mannaia di bronzo coi ganci sopra la guardia · 3 lama a fiamma, un teschio con le corna per guardia ·
## 4 la Lama che resta: un metro e sessanta, il dorso a sega, il teschio con gli occhi accesi e due mani d'osso che reggono il ferro.
static func spada(a: Node3D, g: int) -> void:
	if g >= Unici.UNICO:                    # il quinto grado: i pezzi unici degli Esattori
		Unici.spada(a)
		return
	_forgia("spada%d" % g, a, func(n: Node3D) -> Variant:
		_spada(n, g)
		return null)


static func _spada(a: Node3D, g: int) -> void:
	var lame := [Color(0.50, 0.50, 0.52), Color(0.60, 0.42, 0.22), Color(0.52, 0.60, 0.56), Color(0.50, 0.52, 0.58)]
	var mgu := mat_arma("spada", g, 0, [Color(0.20, 0.19, 0.20), Color(0.42, 0.27, 0.13), Color(0.24, 0.23, 0.25), Color(0.17, 0.15, 0.16)][g - 1], 0.45)
	var mgr := fascia([Color(0.30, 0.19, 0.11), Color(0.34, 0.12, 0.08), Color(0.17, 0.14, 0.13), Color(0.30, 0.06, 0.05)][g - 1], g >= 2)
	var fuoco := Color(1.0, 0.30, 0.08)
	var yg := 0.085
	var coda := -0.16 if g < 3 else -0.34
	cil(0.026, 0.028, yg - coda, Vector3(0, (yg + coda) * 0.5, 0), mgr, a, Vector3.ZERO, 8)
	_ghiere(coda, yg, 0.028, mgu, a)
	var lunga: float = [1.04, 1.18, 1.36, 1.56][g - 1]
	var w0: float = [0.095, 0.10, 0.10, 0.135][g - 1]
	var w1: float = [0.105, 0.165, 0.125, 0.200][g - 1]
	var h: float = [0.013, 0.015, 0.016, 0.020][g - 1]
	var denti: Array = []
	var filo: Array = []
	if g == 1:
		filo = [[0.34, 0.03, -0.016], [0.61, 0.04, -0.020]]          # le tacche di chi l'ha usata prima
	elif g == 2:
		denti = [[0.12, 0.10, 0.07], [0.78, 0.10, 0.05]]
		filo = [[0.12, 0.10, 0.05]]
	elif g == 4:
		for k in range(7):
			denti.append([0.14 + 0.095 * k, 0.088, 0.055 - 0.003 * k])
		filo = [[0.08, 0.09, 0.05]]
	var pf := profilo(yg - 0.01, lunga, w0, w1, [0.0, 0.05, 0.0, 0.05][g - 1], h, 0.20 if g != 2 else 0.12, denti, 0.030 if g == 3 else 0.0, 3.5 if g == 3 else 0.0, filo)
	lama(pf, mat_arma("spada", g, 1, lame[g - 1], 0.36, Vector2(yg + 0.18, yg + lunga * 0.82), (w0 + w1) * 0.5), a)
	match g:
		1:
			for s in [-1.0, 1.0]:                                     # la croce coi bracci che pendono
				tubo([Vector3(0, yg, 0), Vector3(s * 0.11, yg + 0.004, 0), Vector3(s * 0.185, yg - 0.03, 0)], [0.030, 0.024, 0.028], mgu, a, 6)
			sfera(0.040, Vector3(0, coda - 0.025, 0), mgu, a, Vector3(1, 0.8, 1), 8)
		2:
			for s in [-1.0, 1.0]:
				_spunzone(Vector3(0, yg, 0), Vector3(s * 0.20, yg + 0.17, 0), 0.030, mgu, a, Vector3(s * 0.05, -0.05, 0))
				_spunzone(Vector3(s * 0.02, yg, 0), Vector3(s * 0.12, yg - 0.11, 0), 0.020, mgu, a, Vector3(s * 0.03, 0, 0))
			sfera(0.046, Vector3(0, yg, 0), mgu, a, Vector3(1.0, 0.9, 1.0), 8)
			_spunzone(Vector3(0, coda, 0), Vector3(0, coda - 0.13, 0), 0.032, mgu, a)
		3:
			ossa("teschio_rado", Vector3(0, yg + 0.035, 0), mat_osso(fuoco, 1.6), a, Vector3.ONE * 0.62)
			for s in [-1.0, 1.0]:
				_spunzone(Vector3(s * 0.035, yg + 0.03, 0), Vector3(s * 0.19, yg + 0.27, 0), 0.030, mgu, a, Vector3(s * 0.085, -0.05, 0))
			sfera(0.034, Vector3(0, coda - 0.02, 0), mgu, a, Vector3.ONE, 8)
			_spunzone(Vector3(0, coda - 0.02, 0), Vector3(0, coda - 0.14, 0), 0.024, mgu, a)
		4:
			var mo := mat_osso(fuoco, 3.0)
			for lato in [0.0, PI]:                                     # un teschio per faccia
				ossa("teschio", Vector3(0, yg + 0.055, 0.012 if lato == 0.0 else -0.012), mo, a, Vector3.ONE * 0.74, Vector3(0, lato, 0))
			for s in [-1.0, 1.0]:
				ossa("mano", Vector3(s * 0.115, yg - 0.005, 0), mo, a, Vector3(s, 1, 1) * 1.05, Vector3(0, -s * 0.5, s * 0.32))
				_spunzone(Vector3(s * 0.03, yg + 0.0, 0), Vector3(s * 0.27, yg - 0.07, 0), 0.034, mgu, a, Vector3(s * 0.02, 0.05, 0))
			ossa("teschio_rado", Vector3(0, coda - 0.05, 0), mo, a, Vector3.ONE * 0.42)
	a.set_meta("lama", [Vector3(0, yg + 0.12, 0), Vector3(0, yg - 0.01 + lunga, 0)])
	a.set_meta("largo", 0.4 + 0.08 * g)


# ================================================================== PUGNALI (Ombra)
## Gradi: 1 una zanna fasciata · 2 acciaio nero, il dorso strappato · 3 una serpe che ingoia la sua lama · 4 artigli d'eclissi, il teschio sul pomo.
static func pugnale(a: Node3D, g: int, lato := 1.0) -> void:
	if g >= Unici.UNICO:
		Unici.pugnale(a, lato)
		return
	_forgia("pugnale%d" % g, a, func(n: Node3D) -> Variant:
		_pugnale(n, g)
		return null)


static func _pugnale(a: Node3D, g: int) -> void:
	var lame := [Color(0.80, 0.72, 0.55), Color(0.40, 0.40, 0.43), Color(0.42, 0.56, 0.38), Color(0.22, 0.18, 0.28)]
	var mgu := mat_arma("pugnale", g, 0, [Color(0.26, 0.20, 0.14), Color(0.20, 0.19, 0.21), Color(0.26, 0.30, 0.18), Color(0.20, 0.15, 0.20)][g - 1], 0.45)
	var mgr := fascia([Color(0.30, 0.18, 0.11), Color(0.17, 0.14, 0.13), Color(0.15, 0.18, 0.10), Color(0.27, 0.06, 0.08)][g - 1], g >= 2)
	var yg := 0.07
	var coda := -0.105
	cil(0.021, 0.022, yg - coda, Vector3(0, (yg + coda) * 0.5, 0), mgr, a, Vector3.ZERO, 8)
	_ghiere(coda, yg, 0.022, mgu, a)
	var lunga: float = [0.40, 0.48, 0.55, 0.62][g - 1]
	var cima := Vector2(-0.02, yg + lunga)
	if g == 1:
		ossa("costola", Vector3(0, yg - 0.02, 0), mat_osso(Color.BLACK, 0.0), a, Vector3(0.40, 0.44, 0.40), Vector3(0, PI / 2.0, 0))
		cil(0.030, 0.027, 0.045, Vector3(0, yg - 0.005, 0), mgu, a, Vector3.ZERO, 8)
	else:
		# il filo a -x: la curva sale dalla guardia e si piega in avanti
		var ml := mat_arma("pugnale", g, 1, lame[g - 1], 0.32, Vector2(0.05, lunga * 0.80), 0.09)
		if g == 3:
			lama(profilo(yg - 0.01, lunga, 0.066, 0.080, 0.0, 0.011, 0.22, [], 0.024, 2.5), ml, a)
		else:
			var st := falce_curva(Vector2(0.0, yg - 0.01), Vector2(0.055, yg + lunga * 0.36), Vector2(0.045, yg + lunga * 0.72), Vector2(-0.10 if g == 4 else -0.05, yg + lunga), 0.092 if g == 2 else 0.115, 0.012, 4 if g == 2 else 3, 0.034 if g == 2 else 0.045, 18)
			for r in st:                                             # `falce_curva` ha il filo a destra di chi sale: qui è a sinistra
				var w: float = r[1]
				r[1] = r[2]
				r[2] = w
			lama_curva(st, ml, a)
	match g:
		2:
			for s in [-1.0, 1.0]:
				_spunzone(Vector3(0, yg, 0), Vector3(s * 0.12, yg + (0.05 if s < 0 else -0.04), 0), 0.020, mgu, a)
			_spunzone(Vector3(0, coda, 0), Vector3(0, coda - 0.07, 0), 0.022, mgu, a)
		3:
			sfera(0.040, Vector3(0, yg + 0.010, 0), mgu, a, Vector3(1.55, 0.95, 1.1), 10)
			for s in [-1.0, 1.0]:
				sfera(0.012, Vector3(s * 0.034, yg + 0.030, 0.026), tizzone(Color(0.62, 0.86, 0.20)), a, Vector3.ONE, 6)
				sfera(0.012, Vector3(s * 0.034, yg + 0.030, -0.026), tizzone(Color(0.62, 0.86, 0.20)), a, Vector3.ONE, 6)
				_spunzone(Vector3(s * 0.045, yg + 0.02, 0), Vector3(s * 0.050, yg + 0.12, 0), 0.012, mat_osso(Color.BLACK, 0.0), a)
			tubo([Vector3(0, coda, 0), Vector3(0.03, coda - 0.04, 0), Vector3(0.0, coda - 0.075, 0.0), Vector3(-0.03, coda - 0.06, 0)], [0.022, 0.017, 0.012, 0.002], mgu, a, 6)
		4:
			ossa("teschio_rado", Vector3(0, coda - 0.045, 0), mat_osso(Color(1.0, 0.20, 0.35), 2.6), a, Vector3.ONE * 0.44, Vector3(0, 0, PI))
			for s in [-1.0, 1.0]:
				_spunzone(Vector3(0, yg, 0), Vector3(s * 0.13, yg + 0.10, 0), 0.022, mgu, a, Vector3(s * 0.03, -0.03, 0))
				_spunzone(Vector3(0, yg, 0), Vector3(s * 0.10, yg - 0.055, 0), 0.016, mgu, a)
	a.set_meta("lama", [Vector3(0, yg + 0.06, 0), Vector3(cima.x, cima.y, 0)])
	a.set_meta("largo", 0.28)


static func _osso() -> StandardMaterial3D:
	return opaco(Color(0.80, 0.72, 0.55), 0.6)


# ================================================================== ARCO (Ombra)
## Telaio: flettenti lungo y, punte verso -z (verso l'arciere), pancia verso +z. Gradi: 1 legno storto e pelle · 2 due costole legate · 3 costole lunghe, la testa
## di un corvo che guarda la freccia · 4 ferro nero, lame sui flettenti, il teschio al centro. Restituisce i punti d'incocco [alto, basso] per la corda.
static func arco(a: Node3D, g: int) -> Array:
	if g >= Unici.UNICO:
		return Unici.arco(a)
	return _forgia("arco%d" % g, a, func(n: Node3D) -> Variant: return _arco(n, g))


static func _arco(a: Node3D, g: int) -> Array:
	var mleg: Material = mat_arma("arco", g, 2, [Color(0.36, 0.25, 0.14), Color(0.70, 0.62, 0.46), Color(0.74, 0.68, 0.54), Color(0.20, 0.17, 0.19)][g - 1], 0.6, Vector2(0.05, 0.72))
	var mor := mat_arma("arco", g, 0, [Color(0.30, 0.22, 0.14), Color(0.72, 0.64, 0.48), Color(0.30, 0.27, 0.26), Color(0.24, 0.20, 0.22)][g - 1], 0.5)
	var mo := mat_osso([Color.BLACK, Color(1.0, 0.45, 0.1), Color(0.45, 0.95, 1.0), Color(1.0, 0.28, 0.12)][g - 1], [0.0, 1.4, 2.0, 2.8][g - 1])
	var L: float = [0.88, 0.96, 1.04, 1.12][g - 1]
	var c: float = [0.30, 0.34, 0.36, 0.38][g - 1]
	var rec: float = [0.05, 0.10, 0.14, 0.17][g - 1]
	var grosso: float = [0.026, 0.034, 0.036, 0.036][g - 1]
	var tips: Array = []
	for s in [1.0, -1.0]:
		var pts: Array = []
		var rag: Array = []
		for k in range(13):
			var t := float(k) / 12.0
			pts.append(Vector3(0, s * (0.07 + (L - 0.07) * t), -c * pow(t, 2.1) + rec * pow(smoothstep(0.66, 1.0, t), 1.5)))
			rag.append(lerpf(grosso, 0.012, t) * (1.0 + (0.30 * pow(absf(sin(t * 15.0)), 6.0) if g == 1 else 0.0)))
		tubo(pts, rag, mleg, a, 7).set_meta(ACCENDI, true)
		var tip: Vector3 = pts[12]
		tips.append(tip)
		_spunzone(tip, tip + Vector3(0, s * (0.06 + 0.03 * g), 0.04 + 0.05 * g), 0.013 + 0.002 * g, mor, a, Vector3(0, s * 0.02, -0.01))
		if g == 2:
			for t in [0.14, 0.30, 0.62]:                                 # le legature che tengono insieme le due costole
				var p0: Vector3 = pts[int(t * 12)]
				cil(grosso * 1.3, grosso * 1.3, 0.035, p0, fascia(Color(0.30, 0.17, 0.10)), a, Vector3(s * -0.5 * t, 0, 0), 8)
		if g >= 3:
			# spine (d'osso, poi di ferro) che escono dai flettenti in avanti, sempre più corte verso la punta
			for k in range(3 if g == 3 else 4):
				var p0: Vector3 = pts[2 + k * 2]
				var l := (0.17 if g == 3 else 0.24) * (1.0 - 0.17 * k)
				_spunzone(p0, p0 + Vector3(0, s * l * 0.62, l), 0.017, mo if g == 3 else mor, a, Vector3(0, s * -0.02, 0.02))
	cil(0.033, 0.033, 0.24, Vector3.ZERO, fascia(Color(0.20, 0.12, 0.08)), a, Vector3.ZERO, 8)
	_ghiere(-0.12, 0.12, 0.034, mor, a)
	if g == 2:
		ossa("vertebra", Vector3(0, 0.15, 0.03), mo, a, Vector3.ONE * 0.8, Vector3(-0.4, PI, 0))
		ossa("vertebra", Vector3(0, -0.15, 0.03), mo, a, Vector3.ONE * 0.8, Vector3(0.4, PI, 0))
	elif g == 3:
		ossa("teschio_corvo", Vector3(0, 0.155, 0.02), mo, a, Vector3.ONE * 0.62, Vector3(-0.35, 0, 0))
	elif g == 4:
		ossa("teschio", Vector3(0, 0.185, 0.045), mo, a, Vector3.ONE * 0.80, Vector3(-0.15, 0, 0))
		ossa("teschio_rado", Vector3(0, -0.175, 0.040), mo, a, Vector3.ONE * 0.56, Vector3(0.2, 0, 0))
	scatola(Vector3(0.016, 0.03, 0.03), Vector3(0.025, 0.07, 0.01), mor, a)          # poggiafrecce
	a.set_meta("lama", [Vector3(0, -L * 0.8, -c * 0.4), Vector3(0, L * 0.8, -c * 0.4)])
	a.set_meta("largo", 0.5)
	return tips


# ================================================================== PUGNI (novizi e pellegrini)
## Su ogni mano. Gradi: 1 bende di seta · 2 tirapugni e artigli di ferro · 3 guanti d'arme della Tigre Bianca con
## borchie e grossi artigli · 4 guanti del Sole con dischi dorati. lato: +1 destra, -1 sinistra.
static func pugni(a: Node3D, g: int, lato: float) -> void:
	_forgia("pugni%d%s" % [g, lato > 0.0], a, func(n: Node3D) -> Variant:
		_pugni(n, g, lato)
		return null)


static func _pugni(a: Node3D, g: int, lato: float) -> void:
	var seta := opaco([Color(0.9, 0.85, 0.75), Color(0.6, 0.6, 0.64), Color(0.9, 0.9, 0.92), Color(0.9, 0.7, 0.25)][g - 1], 0.7)
	var ferro := mat_arma("pugni", g, 0, [Color(0.55, 0.55, 0.58), Color(0.5, 0.5, 0.55), Color(0.82, 0.84, 0.88), Color(0.95, 0.75, 0.3)][g - 1])
	var scuro := mat_arma("pugni", g, 0, Color(0.16, 0.16, 0.2), 0.4)
	var osso: Material = _osso() if g < 3 else mat_arma("pugni", g, 0, Color(0.9, 0.86, 0.74), 0.45)
	var rosso := opaco(Color(0.6, 0.1, 0.1), 0.7)
	var sole := luce(Color(1.0, 0.75, 0.25), 1.5)
	var rz := Vector3(PI / 2, 0, 0)                       # cilindri lungo z (l'avambraccio)
	if g == 1:
		# bende: spire sul polso e sulla mano, con un nastro rosso e code
		for i in range(6):
			cil(0.058, 0.058, 0.03, Vector3(0, 0, -0.17 + i * 0.04), seta, a, rz, 12)
		cil(0.064, 0.064, 0.05, Vector3(0, 0, 0.005), seta, a, rz, 12)
		cil(0.066, 0.066, 0.012, Vector3(0, 0, -0.09), rosso, a, rz, 12)
		for k in range(2):
			scatola(Vector3(0.012, 0.012, 0.22), Vector3(-0.03 * lato + k * 0.025 * lato, -0.06 - k * 0.02, -0.28), rosso, a, Vector3(0.2, 0, 0))
	else:
		# bracciale sull'avambraccio
		cil(0.07, 0.065, 0.16, Vector3(0, 0, -0.2), ferro if g != 2 else scuro, a, rz, 12)
		cil(0.074, 0.074, 0.02, Vector3(0, 0, -0.28), ferro, a, rz, 12)
		cil(0.074, 0.074, 0.02, Vector3(0, 0, -0.12), ferro, a, rz, 12)
		# piastra sul dorso della mano
		scatola(Vector3(0.026, 0.1, 0.12), Vector3(-0.065 * lato, 0.0, -0.02), ferro if g != 2 else scuro, a)
		# fascia sulle nocche (davanti al pugno)
		scatola(Vector3(0.1, 0.12, 0.03), Vector3(0.0, 0.0, 0.055), ferro, a)
		for i in range(4):
			sfera(0.016, Vector3(lerpf(-0.04, 0.04, i / 3.0) * 0.0 - 0.0, lerpf(-0.045, 0.045, i / 3.0), 0.075), ferro, a)
	match g:
		2:
			# tre artigli di ferro dalle nocche, in avanti e leggermente curvi
			for i in range(3):
				var y := lerpf(-0.04, 0.04, i / 2.0)
				tubo([Vector3(0, y, 0.06), Vector3(-0.01 * lato, y, 0.14), Vector3(-0.03 * lato, y, 0.24), Vector3(-0.07 * lato, y, 0.31)], [0.013, 0.011, 0.008, 0.001], ferro, a, 6)
		3:
			# grandi artigli bianchi dalle nocche (4), borchie sul dorso e sulle fasce
			for i in range(4):
				var y := lerpf(-0.055, 0.055, i / 3.0)
				tubo([Vector3(0, y, 0.06), Vector3(-0.02 * lato, y, 0.17), Vector3(-0.05 * lato, y, 0.3), Vector3(-0.1 * lato, y, 0.4)], [0.017, 0.014, 0.009, 0.001], osso, a, 6)
			for i in range(3):
				for j in range(2):
					sfera(0.012, Vector3(-0.081 * lato, lerpf(-0.03, 0.03, j), lerpf(-0.07, 0.03, i / 2.0)), ferro, a)
			# strisce scure da tigre sul bracciale
			for i in range(3):
				cil(0.0725, 0.0725, 0.012, Vector3(0, 0, -0.17 - i * 0.035), scuro, a, rz, 12)
			# zanna sul dorso della mano
			cil(0.0, 0.025, 0.08, Vector3(-0.09 * lato, 0, 0.04), osso, a, Vector3(PI / 2, 0, 0), 6)
		4:
			# disco del sole sul dorso della mano, con raggi, e un secondo disco più piccolo sul bracciale
			var d := cil(0.1, 0.1, 0.022, Vector3(-0.095 * lato, 0, -0.03), ferro, a, Vector3(0, 0, PI / 2), 20)
			cil(0.06, 0.06, 0.03, Vector3(-0.098 * lato, 0, -0.03), sole, a, Vector3(0, 0, PI / 2), 16)
			for i in range(12):
				var an := i * TAU / 12.0
				var raggio := foglia(0.07, 0.014, ferro, a, Vector3(-0.1 * lato, 0, -0.03), Vector3(an, PI / 2 if lato > 0 else -PI / 2, 0))
			cil(0.045, 0.045, 0.02, Vector3(-0.088 * lato, 0, -0.16), ferro, a, Vector3(0, 0, PI / 2), 16)
			cil(0.026, 0.026, 0.024, Vector3(-0.092 * lato, 0, -0.16), sole, a, Vector3(0, 0, PI / 2), 12)
			# artigli dorati corti
			for i in range(4):
				var y := lerpf(-0.055, 0.055, i / 3.0)
				tubo([Vector3(0, y, 0.06), Vector3(-0.01 * lato, y, 0.15), Vector3(-0.035 * lato, y, 0.24)], [0.016, 0.012, 0.001], ferro, a, 6)
	a.set_meta("lama", [Vector3(0, 0, 0.08), Vector3(-0.05 * lato, 0, 0.3)])
	a.set_meta("largo", 0.3)


# ================================================================== BASTONE (Negromante)
## Poggiato a terra: l'origine è il pugno, il puntale sta a y = -base. Gradi: 1 una tibia legata a un ramo · 2 la spina dorsale di qualcuno, la candela sul cranio ·
## 3 il pastorale di ferro con la lanterna verde appesa e il teschio che la guarda · 4 tre teschi schiena contro schiena, le costole chiuse sopra, e in mezzo quello
## che hanno raccolto. Restituisce il nodo di ciò che si muove da solo (la fiamma).
static func bastone(a: Node3D, g: int, base := 1.0) -> Node3D:
	if g >= Unici.UNICO:
		return Unici.bastone(a, base)
	return _forgia("bastone%d %.3f" % [g, base], a, func(n: Node3D) -> Variant: return _bastone(n, g, base))


const VERDE := Color(0.50, 1.0, 0.30)
static func _bastone(a: Node3D, g: int, base := 1.0) -> Node3D:
	var alt: float = [2.15, 2.35, 2.62, 2.86][g - 1]
	var cima: float = alt - base
	var r: float = [0.024, 0.025, 0.026, 0.030][g - 1]
	var mleg := mat_arma("bastone", g, 2, [Color(0.30, 0.21, 0.13), Color(0.24, 0.16, 0.11), Color(0.17, 0.16, 0.17), Color(0.15, 0.13, 0.13)][g - 1], 0.6, Vector2(base + 0.12, alt - 0.16))
	var mor := mat_arma("bastone", g, 0, [Color(0.24, 0.20, 0.15), Color(0.32, 0.24, 0.14), Color(0.20, 0.20, 0.21), Color(0.20, 0.17, 0.16)][g - 1], 0.5)
	var mo := mat_osso(VERDE, [0.0, 1.4, 2.2, 3.2][g - 1])
	var corda := fascia(Color(0.32, 0.21, 0.13))
	_asta(-base + 0.05, cima - 0.05, r, mleg, a, 0.022 if g < 3 else 0.010, 5)
	cil(r * 1.45, r * 1.45, 0.24, Vector3.ZERO, corda, a, Vector3.ZERO, 8)
	_ghiere(-0.12, 0.12, r * 1.5, mor, a)
	_spunzone(Vector3(0, -base + 0.10, 0), Vector3(0, -base - 0.06, 0), r * 1.5, mor, a)
	var c := Vector3(0, cima, 0)
	var anim: Node3D = null
	match g:
		1:
			ossa("osso", c + Vector3(0.012, 0.16, 0.02), mo, a, Vector3(0.62, 0.52, 0.62), Vector3(0.04, 0.3, 0.10))
			ossa("teschio_corvo", c + Vector3(0, 0.17, 0.0), mo, a, Vector3.ONE * 0.62, Vector3(0.25, 0, 0))
			for y in [-0.24, -0.06, 0.05]:
				cil(r * 2.0, r * 2.0, 0.045, c + Vector3(0.004, y, 0.01), corda, a, Vector3(0.1, 0, 0.08), 8)
			for s in [-1.0, 1.0]:                                        # due ossicini che pendono dalla legatura
				cil(0.004, 0.004, 0.13, c + Vector3(s * 0.045, -0.12, 0.02), corda, a, Vector3(0, 0, s * 0.12), 4)
				ossa("osso", c + Vector3(s * 0.053, -0.18, 0.02), mo, a, Vector3(0.30, 0.13, 0.30))
		2:
			for i in range(8):                                           # la spina: vertebre infilate sull'asta, sempre più piccole
				ossa("vertebra", c + Vector3(0, -0.52 + i * 0.068, 0), mo, a, Vector3.ONE * (1.05 - 0.045 * i), Vector3(0, 0.22 * i, 0))
			ossa("teschio", c + Vector3(0, 0.12, 0.0), mo, a, Vector3.ONE * 0.98)
			cil(0.036, 0.046, 0.06, c + Vector3(0, 0.25, -0.02), opaco(Color(0.80, 0.74, 0.60), 0.7), a, Vector3.ZERO, 8)
			cil(0.024, 0.030, 0.09, c + Vector3(0.004, 0.31, -0.02), opaco(Color(0.80, 0.74, 0.60), 0.7), a, Vector3.ZERO, 8)
			anim = fiamma(Vector2(0.10, 0.20), c + Vector3(0.004, 0.345, -0.02), VERDE, a)
		3:
			# il pastorale: un gancio di ferro coi denti fuori, la lanterna che pende davanti
			var pts: Array = []
			var rag: Array = []
			for k in range(15):
				var an := lerpf(-0.5 * PI, 1.12 * PI, float(k) / 14.0)
				pts.append(c + Vector3(0, 0.30 + 0.25 * sin(an) * 1.06, 0.20 - 0.20 * cos(an + 0.0) * 1.0 - 0.0) + Vector3(0, 0, -0.20))
				rag.append(lerpf(0.032, 0.012, float(k) / 14.0))
			pts[0] = c + Vector3(0, -0.02, 0)
			for k in range(15):
				var t := float(k) / 14.0
				var an := lerpf(PI, -0.62 * PI, t)
				pts[k] = c + Vector3(0, 0.27 + sin(an) * 0.24 if t > 0.12 else lerpf(-0.03, 0.27, t / 0.12), 0.22 + cos(an) * 0.22)
			tubo(pts, rag, mor, a, 7)
			for k in [3, 5, 7, 9]:
				var p0: Vector3 = pts[k]
				var via := (p0 - (c + Vector3(0, 0.27, 0.22))).normalized()
				_spunzone(p0, p0 + via * 0.15, 0.018, mor, a)
			ossa("teschio", c + Vector3(0, 0.02, -0.005), mo, a, Vector3.ONE * 0.80, Vector3(-0.35, 0, 0))
			var ap: Vector3 = pts[14]
			cil(0.005, 0.005, 0.10, ap + Vector3(0, -0.05, 0), mor, a, Vector3.ZERO, 4)
			var l := ap + Vector3(0, -0.21, 0)
			for y in [0.10, -0.10]:
				cil(0.075 if y < 0 else 0.030, 0.085 if y < 0 else 0.090, 0.035, l + Vector3(0, y, 0), mor, a, Vector3.ZERO, 6)
			for k in range(6):
				var an := TAU * k / 6.0
				cil(0.007, 0.007, 0.19, l + Vector3(cos(an) * 0.074, 0, sin(an) * 0.074), mor, a, Vector3.ZERO, 4)
			anim = fiamma(Vector2(0.15, 0.215), l + Vector3(0, -0.095, 0), VERDE, a)
		4:
			for k in range(3):
				var an := TAU * k / 3.0
				ossa("teschio", c + Vector3(sin(an) * 0.075, 0.05, cos(an) * 0.075), mo, a, Vector3.ONE * 0.92, Vector3(0.12, an, 0))
				ossa("mano", c + Vector3(sin(an + PI / 3.0) * 0.07, -0.21, cos(an + PI / 3.0) * 0.07), mo, a, Vector3.ONE * 0.86, Vector3(0.18, an + PI / 3.0 + PI, 0))
			for k in range(6):
				var an := TAU * (k + 0.5) / 6.0
				ossa("costola", c + Vector3(sin(an) * 0.10, 0.14, cos(an) * 0.10), mo, a, Vector3(0.44, 0.52, 0.52), Vector3(0, an + PI, 0))
			for i in range(5):
				ossa("vertebra", c + Vector3(0, -0.62 + i * 0.075, 0), mo, a, Vector3.ONE * 0.95, Vector3(0, 0.3 * i, 0))
			var pivot := Node3D.new()
			pivot.position = c + Vector3(0, 0.24, 0)
			a.add_child(pivot)
			fiamma(Vector2(0.27, 0.42), Vector3(0, 0, 0), VERDE, pivot)
			for k in range(3):
				var an := TAU * k / 3.0
				sfera(0.016, Vector3(cos(an) * 0.13, 0.16 + sin(an * 2.0) * 0.06, sin(an) * 0.13), tizzone(VERDE), pivot, Vector3(1, 1.4, 1), 6).set_meta(ACCENDI, true)
			anim = pivot
	a.set_meta("lama", [Vector3(0, cima - 0.05, 0), Vector3(0, cima + 0.4, 0)])
	a.set_meta("largo", 0.6)
	return anim


# ================================================================== FALCE (Mietitore)
## L'origine è il pugno destro, il puntale a y = -base, il ferro in cima e il filo a +x (è da lì che i gesti tagliano). Gradi: 1 la fienaia, col manico storto e la
## maniglia · 2 quella del becchino: ferro nero, i denti sul dorso · 3 il becco di un corvo grande come un uomo: il suo cranio regge la lama · 4 l'Ultima Messe: due lame,
## le costole che stringono l'innesto e il teschio che guarda chi sta per essere mietuto.
static func falce(a: Node3D, g: int, base := 1.0) -> void:
	if g >= Unici.UNICO:
		Unici.falce(a, base)
		return
	_forgia("falce%d %.3f" % [g, base], a, func(n: Node3D) -> Variant:
		_falce(n, g, base)
		return null)


static func _falce(a: Node3D, g: int, base := 1.0) -> void:
	var cima: float = [1.36, 1.40, 1.42, 1.48][g - 1]
	var r: float = [0.024, 0.026, 0.027, 0.031][g - 1]
	var rosso := Color(1.0, 0.16, 0.10)
	var mleg := mat_arma("falce", g, 2, [Color(0.36, 0.25, 0.15), Color(0.22, 0.15, 0.10), Color(0.28, 0.24, 0.20), Color(0.13, 0.11, 0.12)][g - 1], 0.6, Vector2(base + 0.15, base + cima - 0.1))
	var mor := mat_arma("falce", g, 0, [Color(0.26, 0.24, 0.23), Color(0.18, 0.17, 0.18), Color(0.24, 0.22, 0.22), Color(0.17, 0.14, 0.15)][g - 1], 0.48)
	var mla := mat_arma("falce", g, 1, [Color(0.52, 0.51, 0.50), Color(0.40, 0.40, 0.43), Color(0.74, 0.69, 0.58), Color(0.38, 0.35, 0.39)][g - 1], 0.34, Vector2(0.10, [0.9, 1.05, 1.2, 1.45][g - 1]), [0.13, 0.17, 0.19, 0.24][g - 1])
	var mo := mat_osso(rosso, [0.0, 1.0, 2.2, 3.2][g - 1])
	var corda := fascia([Color(0.38, 0.27, 0.17), Color(0.27, 0.17, 0.11), Color(0.22, 0.17, 0.14), Color(0.32, 0.07, 0.06)][g - 1])
	_asta(-base + 0.04, cima, r, mleg, a, 0.024 if g < 3 else 0.014, 5)
	for y in [0.0, -0.52]:                                           # due fasciature: una per mano
		cil(r * 1.4, r * 1.4, 0.22, Vector3(0, y, 0), corda, a, Vector3.ZERO, 8)
	_spunzone(Vector3(0, -base + 0.10, 0), Vector3(0, -base - 0.08 - 0.02 * g, 0), r * 1.5, mor, a)
	var c := Vector2(0, cima)
	match g:
		1:
			lama_curva(falce_curva(c + Vector2(-0.03, 0.0), c + Vector2(0.30, 0.20), c + Vector2(0.68, 0.12), c + Vector2(0.92, -0.17), 0.13, 0.010), mla, a)
			cil(r * 1.9, r * 1.9, 0.13, Vector3(0, cima - 0.02, 0), mor, a, Vector3.ZERO, 8)
			tubo([Vector3(0, -0.40, 0), Vector3(0.09, -0.36, 0), Vector3(0.13, -0.30, 0)], [0.016, 0.016, 0.020], mleg, a, 6)      # la maniglia
			for y in [-0.10, -0.17]:
				cil(r * 1.6, r * 1.6, 0.03, Vector3(0, cima + y, 0), corda, a, Vector3.ZERO, 8)
		2:
			lama_curva(falce_curva(c + Vector2(-0.05, -0.01), c + Vector2(0.30, 0.30), c + Vector2(0.86, 0.22), c + Vector2(1.08, -0.30), 0.18, 0.013, 6, 0.060, 26), mla, a)
			cil(r * 2.1, r * 2.1, 0.18, Vector3(0, cima - 0.02, 0), mor, a, Vector3.ZERO, 8)
			_spunzone(Vector3(0, cima, 0), Vector3(-0.27, cima + 0.12, 0), 0.040, mor, a, Vector3(0.0, 0.05, 0))
			_spunzone(Vector3(0, cima + 0.02, 0), Vector3(-0.02, cima + 0.27, 0), 0.030, mor, a)
			for lato in [0.0, PI]:
				ossa("teschio_rado", Vector3(0, cima - 0.17, 0.018 if lato == 0.0 else -0.018), mo, a, Vector3.ONE * 0.52, Vector3(0, lato, 0))
			cil(r * 1.7, r * 1.7, 0.05, Vector3(0, cima - 0.28, 0), corda, a, Vector3.ZERO, 8)
		3:
			# il becco è la lama: il cranio sta in cima all'asta e guarda verso +x
			lama_curva(falce_curva(c + Vector2(0.08, 0.055), c + Vector2(0.48, 0.23), c + Vector2(0.98, 0.10), c + Vector2(1.22, -0.44), 0.20, 0.018, 0, 0.0, 26), mla, a)
			lama_curva(falce_curva(c + Vector2(0.08, -0.05), c + Vector2(0.34, 0.02), c + Vector2(0.58, -0.04), c + Vector2(0.72, -0.24), 0.080, 0.012), mla, a)
			ossa("teschio_corvo", Vector3(-0.02, cima + 0.03, 0), mo, a, Vector3(1.75, 1.75, 1.05), Vector3(0, PI / 2.0, 0))
			for k in range(5):                                          # il collare di penne nere
				var an := deg_to_rad(112.0 + 24.0 * k)
				for z in [-1.0, 1.0]:
					foglia(0.30 - 0.026 * k, 0.040, mor, a, Vector3(-0.05, cima + 0.02, z * 0.030), Vector3(z * 0.18, 0, an), 0.012)
			for i in range(3):
				ossa("vertebra", Vector3(0, cima - 0.14 - i * 0.075, 0), mo, a, Vector3.ONE * (1.0 - 0.08 * i), Vector3(0, PI / 2.0, 0))
		4:
			lama_curva(falce_curva(c + Vector2(-0.02, 0.04), c + Vector2(0.44, 0.46), c + Vector2(1.16, 0.34), c + Vector2(1.42, -0.46), 0.25, 0.018, 7, 0.085, 34), mla, a)
			lama_curva(falce_curva(c + Vector2(0.02, -0.03), c + Vector2(0.34, 0.16), c + Vector2(0.70, 0.10), c + Vector2(0.86, -0.20), 0.105, 0.012), mla, a)
			# la controlama, dietro: più corta e rivolta in su
			lama_curva(falce_curva(c + Vector2(0.0, 0.02), c + Vector2(-0.20, 0.04), c + Vector2(-0.42, 0.16), c + Vector2(-0.46, 0.46), 0.13, 0.014), mla, a)
			_spunzone(Vector3(0, cima, 0), Vector3(0.03, cima + 0.44, 0), 0.042, mor, a)
			for lato in [0.0, PI]:
				ossa("teschio", Vector3(0, cima - 0.02, 0.040 if lato == 0.0 else -0.040), mo, a, Vector3.ONE * 1.05, Vector3(0, lato, 0))
			for k in range(4):                                          # le costole che si chiudono sull'innesto
				for z in [-1.0, 1.0]:
					ossa("costola", Vector3(-0.02, cima - 0.16 - 0.055 * k, z * 0.02), mo, a, Vector3(0.42, 0.19, 0.42), Vector3(z * 1.25, 0.0 if z > 0 else PI, 0))
			for i in range(4):
				ossa("vertebra", Vector3(0, cima - 0.42 - i * 0.075, 0), mo, a, Vector3.ONE * (1.0 - 0.06 * i), Vector3(0, PI / 2.0, 0))
	a.set_meta("lama", [Vector3(0.05, cima, 0), Vector3([0.80, 0.94, 1.06, 1.24][g - 1], cima - 0.02, 0)])
	a.set_meta("largo", 0.7 + 0.08 * g)
