class_name LagoSacro
extends Node3D
## Il Lago del Cielo Capovolto (shared/mappe.js, `terreno.forma: 'lago'`): lo specchio d'acqua che riflette il cielo,
## l'isola del santuario col grande albero, la sala e la campana, i portali rossi lungo le passerelle, le ninfee, i
## loti e le lanterne che galleggiano, le cascate ai bordi, le mani di pietra che escono dall'acqua.
## Le cose ferme stanno nel nodo «Santuario» (fuso per materiale da TerraLontana); questo nodo tiene l'acqua e ogni
## pochi fotogrammi le passa i colori del cielo di adesso (Tenebra.cielo_alto / cielo_basso).

const ROSSO := Color(0.72, 0.13, 0.09)
const ROSA := Color(1.0, 0.62, 0.82)

var _specchio: ShaderMaterial
var _conta := 0.0


static func crea(t: TerraLontana) -> void:
	var l := LagoSacro.new()
	l.name = "Lago"
	t.add_child(l)
	l._costruisci(t)


func _process(dt: float) -> void:
	_conta -= dt
	if _conta > 0.0 or _specchio == null:
		return
	_conta = 0.15
	_specchio.set_shader_parameter("alto", Tenebra.cielo_alto)
	_specchio.set_shader_parameter("basso", Tenebra.cielo_basso)
	_specchio.set_shader_parameter("stelle", Tenebra.cielo_stelle)
	_specchio.set_shader_parameter("fondo", Color(0.04, 0.34, 0.46).lerp(Color(0.02, 0.07, 0.2), Tenebra.buio))


static func _q(t: TerraLontana, lx: float, lz: float, su := 0.0) -> Vector3:
	return t._suolo(lx, lz) - t.origine + Vector3(0, su, 0)


static func _gruppo(s: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	s.add_child(g)
	return g


func _costruisci(t: TerraLontana) -> void:
	var T: Dictionary = t.def.terreno
	var acqua := float(T.acqua)
	var R := float(t.def.raggio)
	# --- lo specchio
	var mi := MeshInstance3D.new()
	mi.name = "Specchio"
	var p := PlaneMesh.new()
	p.size = Vector2((R + 90.0) * 2.0, (R + 90.0) * 2.0)
	mi.mesh = p
	_specchio = ShaderMaterial.new()
	_specchio.shader = preload("res://shader/specchio.gdshader")
	var g: Dictionary = t.def.griglia
	Mondo.passa_quote(_specchio, Mappe.griglia(t.id), int(g.lato), Vector2(float(g.x0), float(g.z0)), float(g.passo))
	_specchio.render_priority = -10          # come l'acqua di Mondo._acqua
	mi.material_override = _specchio
	mi.position = t.origine + Vector3(0, acqua, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# --- le cose ferme
	var s := Node3D.new()
	s.name = "Santuario"
	s.position = t.origine
	t.add_child(s)
	var v := Node3D.new()
	v.name = "SantuarioVivo"
	v.position = t.origine
	t.add_child(v)
	var rng := RandomNumberGenerator.new()
	rng.seed = 94107
	var M := {
		"pietra": Edifici.pietra(Color(0.5, 0.5, 0.5)),
		"scura": Edifici.pietra(Color(0.3, 0.32, 0.34)),
		"lacca": Edifici.legno(ROSSO),
		"nero": Edifici.mat(Color(0.08, 0.07, 0.08), 0.6),
		"oro": Edifici.mat(Color(0.8, 0.62, 0.26), 0.4, 0.7),
		"corteccia": Edifici.legno(Color(0.32, 0.25, 0.22)),
		"corda": Edifici.mat(Color(0.78, 0.7, 0.5), 0.9),
		"carta": Edifici.mat(Color(0.95, 0.94, 0.9), 0.9),
		"lume": Edifici.lume(Color(1.0, 0.8, 0.5), 3.2, 0.25),
		"lume_rosa": Edifici.lume(ROSA, 2.6, 0.2),
		"muschio": Edifici.mat(Color(0.2, 0.36, 0.18), 0.95),
	}
	var tetto := t._tema("tetto", Color(0.17, 0.23, 0.29))
	_isola(t, s, v, M, rng, tetto)
	_passerelle(t, s, v, M, rng, acqua)
	_ninfee(t, s, rng, acqua, R)
	_cascate(t, s, v, M, rng, acqua, R)
	_mani(t, s, v, M, acqua)
	# (niente banco di nebbia grande quanto il lago: visto di taglio per trecento metri sbiancava tutto. Ci pensano i
	# banchi bassi di Tenebra, BANCHI_MAPPE.)


# ------------------------------------------------------------------ l'isola del santuario
func _leone(g: Node3D, M: Dictionary, specchiato: bool) -> void:
	var sx := -1.0 if specchiato else 1.0
	Edifici.scatola(Vector3(2.0, 0.5, 2.6), Vector3(0, 0.25, 0), M.scura, g)
	Edifici.scatola(Vector3(1.7, 0.9, 2.3), Vector3(0, 0.95, 0), M.pietra, g)
	Edifici.scatola(Vector3(1.9, 0.18, 2.5), Vector3(0, 1.48, 0), M.scura, g)
	# seduto: groppa, petto eretto, zampe davanti, testa con la criniera a riccioli
	Scenografia._sfera(0.62, Vector3(0, 2.0, 0.45), M.pietra, g, 0.9)
	Edifici.cilindro(0.42, 0.56, 1.1, Vector3(0, 2.35, -0.3), M.pietra, g, 8).rotation.x = -0.25
	for k in [-1.0, 1.0]:
		Edifici.cilindro(0.15, 0.19, 1.1, Vector3(k * 0.32, 2.1, -0.75), M.pietra, g, 6)
		Scenografia._sfera(0.2, Vector3(k * 0.32, 1.62, -0.85), M.pietra, g, 0.7)
	Scenografia._sfera(0.5, Vector3(0, 3.15, -0.55), M.pietra, g)
	for k in range(9):
		var a := TAU * k / 9.0
		Scenografia._sfera(0.2, Vector3(sin(a) * 0.48, 3.15 + cos(a) * 0.48, -0.42), M.scura, g)
	Edifici.scatola(Vector3(0.42, 0.3, 0.4), Vector3(0, 3.02, -1.0), M.pietra, g)             # il muso
	Scenografia._senza_ombra(Edifici.scatola(Vector3(0.1, 0.07, 0.05), Vector3(0.16, 3.26, -1.0), M.lume, g))
	Scenografia._senza_ombra(Edifici.scatola(Vector3(0.1, 0.07, 0.05), Vector3(-0.16, 3.26, -1.0), M.lume, g))
	# sotto la zampa la sfera (uno) o il cucciolo (l'altro)
	Scenografia._sfera(0.24, Vector3(sx * 0.34, 1.82, -1.0), M.oro if not specchiato else M.pietra, g)


func _isola(t: TerraLontana, s: Node3D, v: Node3D, M: Dictionary, rng: RandomNumberGenerator, tetto: Color) -> void:
	var c := _q(t, 0, 0)
	# il cordolo dell'isola: un giro di pietre, e i gradini verso la passerella
	for k in range(44):
		var a := TAU * k / 44.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.16:
			continue          # il varco dei gradini, a sud
		var b := Edifici.scatola(Vector3(3.8, 1.3, 1.0), c + Vector3(sin(a) * 26.6, -0.45, cos(a) * 26.6), M.pietra if k % 3 != 0 else M.scura, s)
		b.rotation.y = a
	for k in range(4):
		Edifici.scatola(Vector3(8.6, 0.32, 1.2), c + Vector3(0, -0.2 - k * 0.24, -25.6 - k * 1.1), M.pietra, s)
	# i due leoni di pietra ai lati dei gradini
	for sx in [-1.0, 1.0]:
		var g := _gruppo(s, _q(t, sx * 5.5, -22.0), 0.0)
		_leone(g, M, sx < 0.0)
	# --- il grande albero: tronco contorto, radici, la corda dei voti, la chioma in fiore che di notte fa luce
	var ab := _gruppo(s, _q(t, 0, 9))
	var punti := [Vector3(0, 0, 0), Vector3(0.5, 3.2, 0.2), Vector3(-0.3, 6.4, -0.3), Vector3(0.4, 9.4, 0.2)]
	var raggi := [2.7, 2.0, 1.6, 1.15]
	for k in range(3):
		Edifici._ramo(punti[k], punti[k + 1], raggi[k], raggi[k + 1], M.corteccia, ab)
	for k in range(7):
		var a := TAU * k / 7.0 + 0.3
		Edifici._ramo(Vector3(sin(a) * 1.6, 1.3, cos(a) * 1.6), Vector3(sin(a) * 5.2, -0.3, cos(a) * 5.2), 0.75, 0.28, M.corteccia, ab)
	var cime: Array = []
	for k in range(9):
		var a := TAU * k / 9.0 + rng.randf_range(-0.2, 0.2)
		var d := rng.randf_range(6.0, 10.5)
		var parte: Vector3 = punti[2 if k % 2 == 0 else 3]
		var meta := parte + Vector3(sin(a) * d * 0.5, rng.randf_range(1.5, 3.2), cos(a) * d * 0.5)
		var fine := parte + Vector3(sin(a) * d, rng.randf_range(2.6, 5.6), cos(a) * d)
		Edifici._ramo(parte, meta, 0.6, 0.4, M.corteccia, ab)
		Edifici._ramo(meta, fine, 0.4, 0.16, M.corteccia, ab)
		cime.append(meta)
		cime.append(fine)
	cime.append(punti[3] + Vector3(0, 2.4, 0))
	# la corda dei voti attorno al tronco, con le strisce di carta
	Edifici.cilindro(2.28, 2.36, 0.34, Vector3(0.22, 2.3, 0.1), M.corda, ab, 14)
	for k in range(10):
		var a := TAU * k / 10.0
		Scenografia._senza_ombra(Edifici.scatola(Vector3(0.26, 0.8, 0.03), Vector3(0.22 + sin(a) * 2.42, 1.75, 0.1 + cos(a) * 2.42), M.carta, ab)).rotation.y = a
	var chioma: Array = []
	for cima in cime:
		for j in range(7):
			var o := Vector3(rng.randf_range(-2.6, 2.6), rng.randf_range(-0.8, 1.6), rng.randf_range(-2.6, 2.6))
			var col: Color = [Color(1.0, 0.72, 0.86), Color(1.0, 0.86, 0.94), Color(0.98, 0.6, 0.8)][rng.randi() % 3]
			chioma.append(Luoghi._cespo(ab.position + (cima as Vector3) + o, Vector3.ONE * rng.randf_range(2.6, 4.4), col, 0.55, rng.randf() * TAU))
	Luoghi._cespi(v, chioma)
	for k in range(4):
		Luoghi._petali(v, ab.position + Vector3(rng.randf_range(-7, 7), 9.5, rng.randf_range(-7, 7)), ROSA)
	Luoghi._luce_notte(v, ab.position + Vector3(0, 8.0, 0), ROSA, 2.4, 26.0)
	# l'altare dei voti davanti all'albero: tavola di pietra, bruciatore, ceri
	var al := _gruppo(s, _q(t, 0, 2.6))
	Edifici.scatola(Vector3(3.0, 0.9, 1.2), Vector3(0, 0.45, 0), M.pietra, al)
	Edifici.scatola(Vector3(3.4, 0.16, 1.5), Vector3(0, 0.98, 0), M.scura, al)
	Edifici.cilindro(0.42, 0.3, 0.4, Vector3(0, 1.26, 0), M.oro, al, 10)
	for sx in [-1.0, 1.0]:
		for j in range(3):
			var hh := 0.25 + 0.1 * j
			Edifici.cilindro(0.04, 0.05, hh, Vector3(sx * (0.8 + j * 0.25), 1.06 + hh * 0.5, 0.1), M.carta, al, 5)
			Scenografia._senza_ombra(Edifici.cilindro(0.0, 0.035, 0.11, Vector3(sx * (0.8 + j * 0.25), 1.12 + hh, 0.1), M.lume, al, 4))
	# --- la sala del santuario e la campana (stessi edifici dei villaggi, coi colori della mappa)
	var sala := Edifici.pagoda(8.0, tetto, ROSSO)
	sala.position = _q(t, -15, 6)
	sala.rotation.y = PI * 0.5
	s.add_child(sala)
	var campana := Edifici.campana(tetto, ROSSO)
	campana.position = _q(t, 15, 4)
	campana.rotation.y = -PI * 0.5
	s.add_child(campana)
	# lanterne di pietra attorno allo spiazzo
	for k in range(8):
		var a := TAU * (k + 0.5) / 8.0
		if absf(wrapf(a - PI, -PI, PI)) < 0.45:
			continue
		var lan := Edifici.lanterna(k % 2 == 0)
		lan.position = _q(t, sin(a) * 22.5, cos(a) * 22.5)
		s.add_child(lan)


# ------------------------------------------------------------------ passerelle: portali rossi, lanterne, cordoli
func _portale(s: Node3D, pos: Vector3, yaw: float, M: Dictionary, alto := 5.0, largo := 4.6) -> void:
	var g := _gruppo(s, pos, yaw)
	for sx in [-1.0, 1.0]:
		Edifici.cilindro(0.3, 0.34, 0.5, Vector3(sx * largo * 0.5, 0.25, 0), M.scura, g, 8)
		Edifici.cilindro(0.2, 0.24, alto, Vector3(sx * largo * 0.5, alto * 0.5, 0), M.lacca, g, 8).rotation.z = -sx * 0.03
	Edifici.scatola(Vector3(largo + 0.7, 0.28, 0.3), Vector3(0, alto - 0.9, 0), M.lacca, g)
	Edifici.scatola(Vector3(largo + 1.9, 0.34, 0.42), Vector3(0, alto, 0), M.lacca, g)
	Edifici.scatola(Vector3(largo + 2.3, 0.16, 0.56), Vector3(0, alto + 0.25, 0), M.nero, g)
	for sx in [-1.0, 1.0]:
		# le punte del trave che salgono
		Edifici.scatola(Vector3(0.9, 0.16, 0.56), Vector3(sx * (largo * 0.5 + 1.45), alto + 0.36, 0), M.nero, g).rotation.z = sx * 0.3
	Edifici.scatola(Vector3(0.5, 0.75, 0.12), Vector3(0, alto - 0.42, 0), M.nero, g)
	Edifici.scatola(Vector3(0.34, 0.5, 0.14), Vector3(0, alto - 0.42, 0), M.oro, g)


func _passerelle(t: TerraLontana, s: Node3D, v: Node3D, M: Dictionary, rng: RandomNumberGenerator, acqua: float) -> void:
	var k := 0
	for ps in t.def.terreno.passerelle:
		var a := Vector2(float(ps[0]), float(ps[1]))
		var b := Vector2(float(ps[2]), float(ps[3]))
		var lung := a.distance_to(b)
		var dir := (b - a) / lung
		var lato := Vector2(dir.y, -dir.x)
		var yaw := atan2(dir.x, dir.y)
		var principale := k == 0
		var d := 6.0
		var i := 0
		while d < lung - 4.0:
			var c := a + dir * d
			var y := acqua + 0.12
			# cordoli bassi ai due lati
			for sx in [-1.0, 1.0]:
				if rng.randf() < 0.8:
					var q: Vector2 = c + lato * sx * 2.75
					var cb := Edifici.scatola(Vector3(0.42, 0.34, 2.6), Vector3(q.x, y + 0.02, q.y), M.pietra, s)
					cb.rotation.y = yaw
			if principale and i % 4 == 1:
				_portale(s, Vector3(c.x, y, c.y), yaw, M)
			elif i % 5 == 2:
				var sx := -1.0 if (i / 5) % 2 == 0 else 1.0
				var q: Vector2 = c + lato * sx * 3.6
				var lan := Edifici.lanterna(false)
				lan.position = Vector3(q.x, y - 0.3, q.y)
				s.add_child(lan)
				if i % 10 == 2:
					Luoghi._luce_notte(v, Vector3(q.x, y + 1.5, q.y), Color(1.0, 0.78, 0.5), 2.0, 12.0)
			d += 3.2
			i += 1
		if not principale:
			# un portale a ogni capo delle passerelle minori
			var c0 := a + dir * 5.0
			_portale(s, Vector3(c0.x, acqua + 0.12, c0.y), yaw, M, 4.2, 4.0)
		k += 1


# ------------------------------------------------------------------ ninfee, loti e lanterne che galleggiano
func _disco(lati: int, r: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, lati - 1):          # un disco con uno spicchio mancante
		for j in [0, i, i + 1]:
			var a: float = TAU * 0.92 * float(j) / lati
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(sin(a) * r, 0, cos(a) * r) if j > 0 else Vector3.ZERO)
	return st.commit()


func _sciame(g: Node3D, voci: Array, mesh: Mesh, m: Material) -> void:
	if voci.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = voci.size()
	for i in range(voci.size()):
		mm.set_instance_transform(i, voci[i][0])
		mm.set_instance_color(i, voci[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)


func _ninfee(t: TerraLontana, s: Node3D, rng: RandomNumberGenerator, acqua: float, R: float) -> void:
	var foglie: Array = []
	var fiori: Array = []
	var lumi: Array = []
	var fatti := 0
	var prove := 0
	while fatti < 130 and prove < 1500:
		prove += 1
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (R - 6.0)
		var cx := sin(a) * d
		var cz := cos(a) * d
		if t._suolo(cx, cz).y > acqua - 0.12:
			continue
		fatti += 1
		var loti := fatti % 3 == 0
		for j in range(rng.randi_range(5, 13)):
			var px := cx + rng.randf_range(-3.2, 3.2)
			var pz := cz + rng.randf_range(-3.2, 3.2)
			if t._suolo(px, pz).y > acqua - 0.08:
				continue
			var pos := Vector3(px, acqua + 0.025, pz)
			var sc := rng.randf_range(0.5, 1.2)
			foglie.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, 1, sc)), pos),
					Color(0.16, 0.42, 0.2).lerp(Color(0.34, 0.56, 0.22), rng.randf())])
			if loti and j % 3 == 0:
				var col: Color = [Color(1.0, 0.6, 0.8), Color(1.0, 0.9, 0.95), Color(0.75, 0.9, 1.0)][rng.randi() % 3]
				fiori.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.3, 0.5)), pos + Vector3(0, 0.02, 0)), Color(col.r, col.g, col.b, 0.5)])
		if fatti % 4 == 1:
			# una lanterna di carta che galleggia vicino al cespo
			var pos := Vector3(cx + rng.randf_range(-1.5, 1.5), acqua + 0.02, cz + rng.randf_range(-1.5, 1.5))
			lumi.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), pos), [Color(1.0, 0.8, 0.5), Color(1.0, 0.62, 0.78), Color(0.6, 0.9, 1.0)][rng.randi() % 3]])
	var mf := StandardMaterial3D.new()
	mf.vertex_color_use_as_albedo = true
	mf.roughness = 0.6
	mf.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sciame(t.get_node("SantuarioVivo"), foglie, _disco(9, 0.38), mf)
	var fiore := ShaderMaterial.new()
	fiore.shader = preload("res://shader/tenebra_fungo.gdshader")
	_sciame(t.get_node("SantuarioVivo"), fiori, Tenebra.mesh_cespo(), fiore)
	# le lanterne: un cubetto di carta che di notte si accende (lume.gdshader vuole un colore solo: tre sciami)
	var per_colore := {}
	for l in lumi:
		var chiave: Color = l[1]
		if not per_colore.has(chiave):
			per_colore[chiave] = []
		per_colore[chiave].append([l[0], Color.WHITE])
	var cubo := BoxMesh.new()
	cubo.size = Vector3(0.34, 0.4, 0.34)
	for col in per_colore:
		_sciame(t.get_node("SantuarioVivo"), _sposta(per_colore[col], Vector3(0, 0.2, 0)), cubo, Edifici.lume(col, 3.4, 0.35))


func _sposta(voci: Array, di: Vector3) -> Array:
	var out: Array = []
	for vv in voci:
		var tr: Transform3D = vv[0]
		tr.origin += di
		out.append([tr, vv[1]])
	return out


# ------------------------------------------------------------------ le cascate ai bordi
func _cascate(t: TerraLontana, s: Node3D, v: Node3D, M: Dictionary, rng: RandomNumberGenerator, acqua: float, R: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shader/cascata.gdshader")
	var roccia := ShaderMaterial.new()
	roccia.shader = preload("res://shader/roccia.gdshader")
	roccia.set_shader_parameter("tinta", Color(0.62, 0.64, 0.66))
	roccia.set_shader_parameter("muschio_forza", 0.9)
	for k in range(7):
		var a := 0.5 + TAU * k / 7.0 + rng.randf_range(-0.12, 0.12)
		var d := R + 20.0
		var alta := rng.randf_range(20.0, 30.0)
		var larga := rng.randf_range(5.0, 9.0)
		var c := Vector3(sin(a) * d, acqua, cos(a) * d)
		# la rupe: tre massi alti, e il salto d'acqua davanti a quello di mezzo
		for j in [-1, 0, 1]:
			var rupe := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = larga * rng.randf_range(0.7, 1.0)
			cm.bottom_radius = larga * rng.randf_range(1.3, 1.7)
			cm.height = alta + rng.randf_range(2.0, 12.0) - absf(j) * 6.0
			cm.radial_segments = 7
			cm.rings = 2
			rupe.mesh = cm
			rupe.material_override = roccia
			rupe.position = c + Vector3(cos(a) * j * larga * 1.5 + sin(a) * (larga * 0.9 + absf(j) * 2.0), cm.height * 0.5 - 4.0, -sin(a) * j * larga * 1.5 + cos(a) * (larga * 0.9 + absf(j) * 2.0))
			rupe.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf() * TAU, rng.randf_range(-0.06, 0.06))
			s.add_child(rupe)
		var salto := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(larga, alta)
		salto.mesh = q
		salto.material_override = mat
		salto.position = c + Vector3(-sin(a) * 1.5, alta * 0.5, -cos(a) * 1.5)
		salto.rotation.y = a + PI
		salto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		v.add_child(salto)
		# la nuvola d'acqua al piede
		var nube := GPUParticles3D.new()
		nube.amount = 26
		nube.lifetime = 4.5
		nube.preprocess = 4.5
		nube.position = c + Vector3(-sin(a) * 3.0, 1.0, -cos(a) * 3.0)
		nube.visibility_aabb = AABB(Vector3(-larga, -2, -larga), Vector3(larga * 2.0, 16, larga * 2.0))
		nube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(larga * 0.5, 0.5, 2.0)
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 50.0
		pm.initial_velocity_min = 0.6
		pm.initial_velocity_max = 1.8
		pm.gravity = Vector3(0, 0.15, 0)
		pm.scale_min = 3.0
		pm.scale_max = 6.5
		var cs := Curve.new()
		cs.add_point(Vector2(0, 0.3))
		cs.add_point(Vector2(0.4, 1.0))
		cs.add_point(Vector2(1, 1.3))
		var ct := CurveTexture.new()
		ct.curve = cs
		pm.scale_curve = ct
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 0.0))
		gr.add_point(0.25, Color(1, 1, 1, 0.22))
		gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = gr
		pm.color_ramp = gt
		nube.process_material = pm
		var qn := QuadMesh.new()
		var mn := StandardMaterial3D.new()
		mn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mn.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		mn.vertex_color_use_as_albedo = true
		mn.albedo_texture = Luoghi._disco()
		mn.albedo_color = Color(0.9, 0.95, 1.0)
		qn.material = mn
		nube.draw_pass_1 = qn
		v.add_child(nube)


# ------------------------------------------------------------------ quello che dorme sotto l'acqua
## Una mano di pietra enorme che esce dal lago, il palmo in su: in una c'è una lanterna, sull'altra cresce un pino.
func _mani(t: TerraLontana, s: Node3D, v: Node3D, M: Dictionary, acqua: float) -> void:
	var posti := [[-112.0, -70.0, 0.8, true], [108.0, 78.0, -2.1, false], [-40.0, 132.0, 2.6, true]]
	for ps in posti:
		var g := _gruppo(s, Vector3(float(ps[0]), acqua - 1.2, float(ps[1])), float(ps[2]))
		g.rotation.x = 0.12
		# polso e palmo
		Edifici.cilindro(2.3, 2.7, 5.0, Vector3(0, 1.6, 0), M.pietra, g, 9)
		Edifici.scatola(Vector3(6.2, 1.5, 6.6), Vector3(0, 4.7, 0.6), M.pietra, g).rotation.x = -0.12
		Edifici.scatola(Vector3(6.4, 0.3, 6.8), Vector3(0, 3.95, 0.6), M.muschio, g).rotation.x = -0.12
		# quattro dita che si piegano verso l'alto e il pollice di lato
		for k in range(4):
			var x := -2.3 + k * 1.55
			var lung: float = [3.4, 4.2, 4.0, 3.0][k]
			Edifici._ramo(Vector3(x, 5.0, 3.6), Vector3(x, 6.6, 3.6 + lung * 0.55), 0.72, 0.62, M.pietra, g)
			Edifici._ramo(Vector3(x, 6.6, 3.6 + lung * 0.55), Vector3(x * 0.9, 8.8 + lung * 0.3, 3.4 + lung * 0.4), 0.62, 0.42, M.pietra, g)
		Edifici._ramo(Vector3(3.2, 4.8, 0.0), Vector3(5.2, 6.4, 1.0), 0.85, 0.7, M.pietra, g)
		Edifici._ramo(Vector3(5.2, 6.4, 1.0), Vector3(5.0, 8.6, 2.2), 0.7, 0.46, M.pietra, g)
		if bool(ps[3]):
			# la lanterna nel palmo
			Edifici.cilindro(0.7, 0.9, 0.4, Vector3(0, 5.7, 0.8), M.scura, g, 8)
			Scenografia._senza_ombra(Edifici.scatola(Vector3(1.0, 1.3, 1.0), Vector3(0, 6.55, 0.8), M.lume, g))
			Edifici.scatola(Vector3(1.6, 0.2, 1.6), Vector3(0, 7.3, 0.8), M.nero, g)
			Luoghi._luce_notte(v, g.position + Vector3(0, 7.2, 0.8), Color(1.0, 0.8, 0.5), 3.0, 22.0)
		else:
			Edifici.cilindro(0.16, 0.26, 2.6, Vector3(0.3, 6.6, 0.8), M.corteccia, g, 6).rotation.z = 0.2
			var ch: Array = []
			for j in range(5):
				ch.append(Luoghi._cespo(g.position + g.transform.basis * Vector3(0.6 + (j % 2) * 0.6 - 0.3, 7.8 + j * 0.3, 0.8 + (j % 3) * 0.4 - 0.4), Vector3.ONE * 1.6, Color(0.3, 0.6, 0.34), 0.0, j * 1.3))
			Luoghi._cespi(v, ch)
