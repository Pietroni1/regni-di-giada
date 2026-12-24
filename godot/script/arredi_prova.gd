class_name ArrediProva
extends RefCounted
## Gli arredi d'atmosfera delle Prove del Sigillo al chiuso (Cripta, Forgia): cose che raccontano chi è passato di lì
## e cose che si muovono. Tutto da codice sopra la pianta di cripta.gd, senza toccare dove si cammina: gli oggetti
## stanno addossati ai muri (fra il pilastro e la torcia di ogni campata) e sono bassi, il server non ne sa nulla.
##   · Cripta: mucchi d'ossa e teschi, candele accese a grappoli, macerie cadute dai muri, urne rotte, scheletri
##     seduti contro la parete, ragnatele fra pilastro e muro;
##   · Forgia: mucchi di scorie con le braci, rastrelliere di lame (una ancora rovente), barili di tempra, banchi con
##     martello e tenaglie, pile di lingotti, carbone;
##   · sopra ogni sala le costole della volta (archi a sesto acuto di pietra; travi di ferro con le catene nella
##     Forgia): prima sopra i muri c'era solo il nero. Si diradano vicino alla visuale, così non la coprono;
##   · pipistrelli che girano nelle sale grandi della Cripta, pulviscolo nell'aria (faville che salgono nella Forgia).
## Le parti ferme finiscono nella radice della loro stanza e si fondono col resto (Edifici.fondi).

static var _mat_tela: ShaderMaterial


static func arreda(c: Cripta) -> void:
	var stile := int(c._T.stile)
	if stile == 2:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.id_prova) * 31 + c.variante * 131 + 7
	for t in c._telai:
		_lungo_muro(c, t, rng)
	for s in c._stanze:
		c._chiave = String(s.id)
		c._usa_tema(s)
		if not c._sale.volta(c, s, rng):
			_volta(c, s, rng)
		c._segna()
	c._usa_tema({})
	c._chiave = "resto"
	if stile == 0:
		_pipistrelli(c, rng)
	_pulviscolo(c)


# ------------------------------------------------------------------ attrezzi
static func _gruppo(root: Node3D, pos: Vector3, yaw: float) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation.y = yaw
	root.add_child(g)
	return g


static func _b(g: Node3D, dim: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = dim
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	g.add_child(mi)
	return mi


static func _c(g: Node3D, r_alto: float, r_basso: float, h: float, pos: Vector3, m: Material, lati := 6, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_alto
	cm.bottom_radius = r_basso
	cm.height = h
	cm.radial_segments = lati
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	g.add_child(mi)
	return mi


## Sfera a pochi triangoli (48): gli arredi sono centinaia e si guardano da qualche metro.
static func _s(g: Node3D, r: float, pos: Vector3, m: Material, schiaccia := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = r
	sf.height = r * 2.0 * schiaccia
	sf.radial_segments = 6
	sf.rings = 3
	mi.mesh = sf
	mi.material_override = m
	mi.position = pos
	g.add_child(mi)
	return mi


## Posizione di un punto del gruppo nelle coordinate della Prova (per fiamme e aloni, che stanno nei MultiMesh).
static func _fuori(g: Node3D, p: Vector3) -> Vector3:
	return g.transform * p


# ------------------------------------------------------------------ lungo i muri
static func _lungo_muro(c: Cripta, t: Dictionary, rng: RandomNumberGenerator) -> void:
	var L: float = t.lung
	if L < 6.0:
		return
	var st: Dictionary = t.stanza
	if st.is_empty():
		return
	c._usa_tema(st)
	c._chiave = String(st.get("id", "resto"))
	var root: Node3D = t.root
	var q := maxi(1, int(round(L / 7.0)))
	var passo_c := (L - 0.8) / q
	var stile := int(c._T.stile)
	var ala := String(st.get("ala", ""))
	var tipo := String(st.get("tipo", ""))
	for k in range(q):
		var centro := -L * 0.5 + 0.4 + passo_c * (k + 0.5)
		for lato in [-1.0, 1.0]:
			# fra la torcia (o la nicchia) al centro della campata e il pilastro
			var al: float = centro + lato * passo_c * rng.randf_range(0.24, 0.36)
			var dentro := rng.randf_range(0.5, 0.78)
			var p := c._pm(t, al, dentro, 0.0)
			if c._in_vuoto(Vector2(p.x, p.z)) or c._stanza_a(Vector2(p.x, p.z)).is_empty() or _vicino_a_ostacolo(c, p):
				continue
			var yaw := c._yaw_muro(t) + rng.randf_range(-0.35, 0.35)
			var caso := rng.randf()
			if c._sale.arredo(c, root, p, yaw, caso, ala, tipo, rng):
				continue
			if stile == 0:
				_arredo_cripta(c, root, p, yaw, caso, ala, tipo, rng)
			else:
				_arredo_forgia(c, root, p, yaw, caso, ala, tipo, rng)
		# ragnatele in alto, fra il pilastro e il muro (solo nella Cripta)
		if stile == 0 and rng.randf() < 0.42:
			var lato_r := -1.0 if rng.randf() < 0.5 else 1.0
			_ragnatela(c, t, root, centro + lato_r * (passo_c * 0.5 - 0.42), lato_r, rng)
	c._segna()


static func _vicino_a_ostacolo(c: Cripta, p: Vector3) -> bool:
	for o in c._ostacoli:
		if Vector2(float(o[0]), float(o[1])).distance_to(Vector2(p.x, p.z)) < float(o[2]) + 0.9:
			return true
	return false


static func _arredo_cripta(c: Cripta, root: Node3D, p: Vector3, yaw: float, caso: float, ala: String, tipo: String, rng: RandomNumberGenerator) -> void:
	# l'ossario (ovest) ha più ossa, la galleria delle lanterne (est) più candele, la via dei guardiani più macerie
	var ossa := 0.2
	var candele := 0.2
	var macerie := 0.16
	if ala == "ovest":
		ossa = 0.36
		candele = 0.12
	elif ala == "est":
		candele = 0.34
		ossa = 0.1
	elif ala == "centro":
		macerie = 0.3
		ossa = 0.1
	if tipo == "boss":
		candele = 0.4
		ossa = 0.25
		macerie = 0.05
	var g := _gruppo(root, p, yaw)
	if caso < ossa:
		_ossa(c, g, rng)
	elif caso < ossa + candele:
		_candele(c, g, rng)
	elif caso < ossa + candele + macerie:
		_macerie(c, g, rng)
	elif caso < ossa + candele + macerie + 0.08:
		_urna_rotta(c, g, rng)
	elif caso < ossa + candele + macerie + 0.15 and tipo != "boss":
		_scheletro(c, g, rng)
	else:
		g.free()


static func _arredo_forgia(c: Cripta, root: Node3D, p: Vector3, yaw: float, caso: float, ala: String, _tipo: String, rng: RandomNumberGenerator) -> void:
	var g := _gruppo(root, p, yaw)
	# la fonderia (ovest) è piena di scorie e carbone, la galleria dei mantici (est) di attrezzi e lame
	var scorie := 0.2
	var attrezzi := 0.3
	if ala == "ovest":
		scorie = 0.38
		attrezzi = 0.16
	elif ala == "est":
		scorie = 0.1
		attrezzi = 0.44
	if caso < scorie * 0.6:
		_scorie(c, g, rng)
	elif caso < scorie:
		_carbone(c, g, rng)
	elif caso < scorie + attrezzi * 0.35:
		_rastrelliera(c, g, rng)
	elif caso < scorie + attrezzi * 0.6:
		_banco(c, g, rng)
	elif caso < scorie + attrezzi * 0.8:
		_lingotti(c, g, rng)
	elif caso < scorie + attrezzi:
		_barile(c, g, rng)
	elif caso < scorie + attrezzi + 0.05:
		_scheletro(c, g, rng)
	else:
		g.free()


# ------------------------------------------------------------------ Cripta
static func _teschio(c: Cripta, g: Node3D, pos: Vector3, yaw: float, s := 1.0) -> void:
	var t := Node3D.new()
	t.position = pos
	t.rotation.y = yaw
	g.add_child(t)
	_s(t, 0.105 * s, Vector3(0, 0.1 * s, 0), c._mat.osso, 0.95)
	_b(t, Vector3(0.11, 0.07, 0.09) * s, Vector3(0, 0.035 * s, 0.06 * s), c._mat.osso)
	for lato in [-1.0, 1.0]:
		_b(t, Vector3(0.042, 0.04, 0.03) * s, Vector3(lato * 0.04 * s, 0.105 * s, 0.09 * s), c._mat.buio)      # le orbite


static func _ossa(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	for i in range(rng.randi_range(5, 9)):
		var lungo := rng.randf_range(0.26, 0.5)
		var pos := Vector3(rng.randf_range(-0.42, 0.42), rng.randf_range(0.03, 0.14), rng.randf_range(-0.2, 0.28))
		_c(g, 0.022, 0.026, lungo, pos, c._mat.osso, 4, Vector3(PI * 0.5 + rng.randf_range(-0.25, 0.25), rng.randf_range(0, TAU), 0))
	# qualche costola ricurva e i teschi
	for i in range(rng.randi_range(1, 3)):
		var pc := Vector3(rng.randf_range(-0.3, 0.3), 0.1, rng.randf_range(-0.12, 0.2))
		_c(g, 0.014, 0.014, 0.3, pc, c._mat.osso, 4, Vector3(rng.randf_range(0.5, 1.1), rng.randf_range(0, TAU), 0.4))
	for i in range(rng.randi_range(1, 3)):
		_teschio(c, g, Vector3(rng.randf_range(-0.36, 0.36), rng.randf_range(0.0, 0.1), rng.randf_range(-0.1, 0.3)), rng.randf_range(-1.2, 1.2), rng.randf_range(0.9, 1.1))


static func _candele(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	var cera := Edifici.mat(Color(0.78, 0.72, 0.58), 0.7)
	var col := Color(1.0, 0.72, 0.36)
	var centro := Vector3.ZERO
	var quante := rng.randi_range(4, 8)
	for i in range(quante):
		var alta := rng.randf_range(0.1, 0.42)
		var pos := Vector3(rng.randf_range(-0.36, 0.36), 0.0, rng.randf_range(-0.16, 0.3))
		_c(g, 0.03, 0.036, alta, pos + Vector3(0, alta * 0.5, 0), cera, 5)
		if rng.randf() < 0.8:
			c._fiamma(_fuori(g, pos + Vector3(0, alta, 0)), col, rng.randf_range(0.13, 0.2), 0.0)
		centro += pos
	_c(g, 0.34, 0.4, 0.02, centro / quante + Vector3(0, 0.01, 0), cera, 7)      # la cera colata sotto il grappolo
	c._alone(_fuori(g, centro / quante) + Vector3(0, 0.03, 0), col, 1.5, 0.34)
	if rng.randf() < 0.45:
		_teschio(c, g, Vector3(rng.randf_range(-0.2, 0.2), 0.0, 0.34), rng.randf_range(-0.5, 0.5))


static func _macerie(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	for i in range(rng.randi_range(3, 6)):
		var d := Vector3(rng.randf_range(0.22, 0.62), rng.randf_range(0.16, 0.38), rng.randf_range(0.2, 0.45))
		var pos := Vector3(rng.randf_range(-0.5, 0.5), d.y * 0.42, rng.randf_range(-0.2, 0.3))
		_b(g, d, pos, c._mat.muro, Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0, TAU), rng.randf_range(-0.3, 0.3)))
	for i in range(rng.randi_range(4, 8)):
		var k := rng.randf_range(0.05, 0.11)
		_b(g, Vector3(k, k * 0.7, k), Vector3(rng.randf_range(-0.7, 0.7), k * 0.3, rng.randf_range(-0.1, 0.55)), c._mat.muro, Vector3(0, rng.randf_range(0, TAU), 0))


static func _urna_rotta(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	var coccio := Edifici.mat(Color(0.34, 0.2, 0.13), 0.8)
	var scuro := Edifici.mat(Color(0.06, 0.04, 0.04), 1.0)
	# l'urna coricata, con la bocca verso la stanza
	var u := Node3D.new()
	u.position = Vector3(0, 0.26, 0.0)
	u.rotation = Vector3(PI * 0.5 - 0.12, rng.randf_range(-0.6, 0.6), 0)
	g.add_child(u)
	_c(u, 0.2, 0.28, 0.34, Vector3(0, 0.1, 0), coccio, 7)
	_c(u, 0.28, 0.17, 0.3, Vector3(0, -0.2, 0), coccio, 7)
	_c(u, 0.13, 0.2, 0.12, Vector3(0, 0.33, 0), coccio, 7)
	_c(u, 0.11, 0.11, 0.02, Vector3(0, 0.39, 0), scuro, 7)
	for i in range(rng.randi_range(3, 6)):
		_b(g, Vector3(rng.randf_range(0.08, 0.2), 0.02, rng.randf_range(0.06, 0.16)), Vector3(rng.randf_range(-0.5, 0.5), 0.015, rng.randf_range(0.2, 0.6)), coccio, Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0, TAU), 0))
	# la cenere che ne è uscita
	_c(g, 0.3, 0.36, 0.02, Vector3(rng.randf_range(-0.1, 0.1), 0.012, 0.5), Edifici.mat(Color(0.2, 0.19, 0.2), 1.0), 8)


## Uno scheletro seduto con la schiena al muro, la testa reclinata.
static func _scheletro(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	var o: Material = c._mat.osso
	var cade := rng.randf_range(-0.35, 0.35)
	_b(g, Vector3(0.3, 0.12, 0.2), Vector3(0, 0.1, -0.1), o)                                   # bacino
	_c(g, 0.03, 0.035, 0.5, Vector3(0, 0.38, -0.2), o, 5, Vector3(-0.28, 0, cade * 0.3))        # schiena
	_s(g, 0.17, Vector3(cade * 0.05, 0.5, -0.2), o, 1.05).scale = Vector3(1.0, 1.0, 0.7)       # costato
	_s(g, 0.12, Vector3(cade * 0.05, 0.5, -0.19), c._mat.buio, 1.0).scale = Vector3(0.9, 0.9, 0.62)
	_teschio(c, g, Vector3(cade * 0.16, 0.66, -0.16), cade * 1.2)
	for lato in [-1.0, 1.0]:
		_c(g, 0.028, 0.032, 0.46, Vector3(lato * 0.12, 0.08, 0.15), o, 5, Vector3(PI * 0.5, lato * 0.15, 0))                  # cosce
		_c(g, 0.024, 0.028, 0.44, Vector3(lato * (0.18 + rng.randf_range(0.0, 0.08)), 0.06, 0.58), o, 5, Vector3(PI * 0.5, lato * rng.randf_range(0.0, 0.5), 0))
		_c(g, 0.022, 0.026, 0.34, Vector3(lato * 0.24, 0.4, -0.14), o, 5, Vector3(0.1, 0, lato * 0.22))                       # braccia
		_c(g, 0.02, 0.022, 0.3, Vector3(lato * 0.3, 0.12, 0.0), o, 5, Vector3(1.1, lato * 0.3, 0))
	# quel che aveva con sé: una lama arrugginita o una ciotola
	if rng.randf() < 0.6:
		_b(g, Vector3(0.05, 0.02, 0.75), Vector3(0.42, 0.02, 0.2), Edifici.mat(Color(0.3, 0.22, 0.18), 0.7, 0.3), Vector3(0, rng.randf_range(-0.5, 0.5), 0))
	else:
		_c(g, 0.12, 0.07, 0.06, Vector3(-0.4, 0.03, 0.25), c._mat.bronzo, 8)


static func _ragnatela(c: Cripta, t: Dictionary, root: Node3D, al: float, lato: float, rng: RandomNumberGenerator) -> void:
	if _mat_tela == null:
		_mat_tela = ShaderMaterial.new()
		_mat_tela.shader = load("res://shader/ragnatela.gdshader")
	var grande := rng.randf_range(1.0, 1.7)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(grande, grande)
	mi.mesh = q
	mi.material_override = _mat_tela
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# l'angolo della tela (UV 0,0 = in alto a sinistra del quadrato) sta nell'incavo fra pilastro e fregio
	var alta := rng.randf_range(3.5, 4.25)
	mi.position = c._pm(t, al - lato * grande * 0.5, 0.2, alta - grande * 0.5)
	var yaw := c._yaw_muro(t)
	mi.rotation.y = yaw
	# visto da dentro la stanza l'angolo della tela sta a sinistra del quadrato: se il pilastro è dall'altra parte si specchia
	if lato * Vector2(cos(yaw), -sin(yaw)).dot(t.d) > 0.0:
		mi.scale.x = -1.0
	root.add_child(mi)


# ------------------------------------------------------------------ Forgia
static func _brace(c: Cripta) -> Material:
	return c._emissivo(Color(1.0, 0.36, 0.06), 2.6)


static func _scorie(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	var nero := Edifici.mat(Color(0.07, 0.06, 0.065), 0.95)
	for i in range(rng.randi_range(4, 6)):
		var r := rng.randf_range(0.16, 0.36)
		_s(g, r, Vector3(rng.randf_range(-0.5, 0.5), r * 0.45, rng.randf_range(-0.15, 0.35)), nero, rng.randf_range(0.55, 0.8))
	for i in range(rng.randi_range(3, 6)):
		var r2 := rng.randf_range(0.07, 0.14)
		_b(g, Vector3(r2, r2 * 0.7, r2), Vector3(rng.randf_range(-0.45, 0.45), rng.randf_range(0.05, 0.3), rng.randf_range(-0.1, 0.4)), _brace(c), Vector3(rng.randf(), rng.randf() * 3.0, rng.randf()))
	c._alone(_fuori(g, Vector3(0, 0.03, 0.15)), Color(1.0, 0.36, 0.06), 1.3, 0.3)


static func _carbone(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	var nero := Edifici.mat(Color(0.035, 0.035, 0.04), 0.9)
	for i in range(rng.randi_range(9, 13)):
		var k := rng.randf_range(0.12, 0.24)
		var a := rng.randf_range(0, TAU)
		var d := rng.randf_range(0.0, 0.48)
		_b(g, Vector3(k, k * 0.8, k), Vector3(cos(a) * d, k * 0.4 + (0.48 - d) * 0.5, sin(a) * d * 0.6 + 0.08), nero, Vector3(rng.randf_range(-0.5, 0.5), a, rng.randf_range(-0.5, 0.5)))
	# la pala piantata nel mucchio
	_c(g, 0.022, 0.022, 1.1, Vector3(0.3, 0.6, 0.1), c._mat.legno, 5, Vector3(0.25, 0, -0.3))
	_b(g, Vector3(0.22, 0.26, 0.03), Vector3(0.14, 0.14, 0.24), c._mat.ferro, Vector3(0.25, 0, -0.3))


static func _rastrelliera(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	var acciaio := Edifici.mat(Color(0.42, 0.43, 0.47), 0.35, 0.85)
	for lato in [-1.0, 1.0]:
		_b(g, Vector3(0.09, 1.5, 0.09), Vector3(lato * 0.7, 0.75, -0.18), c._mat.legno)
		_b(g, Vector3(0.09, 0.09, 0.5), Vector3(lato * 0.7, 0.05, 0.0), c._mat.legno)
	_b(g, Vector3(1.5, 0.08, 0.08), Vector3(0, 1.32, -0.18), c._mat.legno)
	_b(g, Vector3(1.5, 0.08, 0.08), Vector3(0, 0.3, -0.02), c._mat.legno)
	var calda := rng.randi_range(0, 4)
	for i in range(5):
		var x := -0.52 + i * 0.26
		var lunga := rng.randf_range(1.05, 1.4)
		var m: Material = _brace(c) if i == calda else acciaio
		_b(g, Vector3(0.075, lunga, 0.018), Vector3(x, lunga * 0.5 + 0.03, -0.1), m, Vector3(-0.13, 0, 0))
		_b(g, Vector3(0.03, 0.26, 0.03), Vector3(x, lunga + 0.14, -0.19), c._mat.ferro, Vector3(-0.13, 0, 0))      # il codolo, senza impugnatura
	if calda >= 0:
		c._alone(_fuori(g, Vector3(-0.52 + calda * 0.26, 0.03, 0.2)), Color(1.0, 0.4, 0.08), 0.9, 0.22)


static func _banco(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	_b(g, Vector3(1.6, 0.12, 0.62), Vector3(0, 0.84, -0.05), c._mat.legno)
	for lx in [-0.7, 0.7]:
		for lz in [-0.28, 0.2]:
			_b(g, Vector3(0.1, 0.8, 0.1), Vector3(lx, 0.4, lz), c._mat.legno)
	_b(g, Vector3(1.4, 0.06, 0.06), Vector3(0, 0.25, 0.2), c._mat.legno)
	# martello, tenaglie, un pezzo ancora caldo
	_b(g, Vector3(0.2, 0.1, 0.1), Vector3(-0.42, 0.95, -0.05), c._mat.ferro, Vector3(0, 0.5, 0))
	_c(g, 0.018, 0.018, 0.46, Vector3(-0.3, 0.93, 0.08), c._mat.legno, 5, Vector3(PI * 0.5, 0.5, 0))
	for k in [-0.03, 0.03]:
		_b(g, Vector3(0.02, 0.02, 0.52), Vector3(0.12 + float(k), 0.92, 0.0), c._mat.ferro, Vector3(0, -0.4 + float(k) * 3.0, 0))
	_b(g, Vector3(0.34, 0.06, 0.1), Vector3(0.5, 0.93, -0.1), _brace(c), Vector3(0, rng.randf_range(-0.4, 0.4), 0))
	c._aloni_su.append([Transform3D(Basis().scaled(Vector3(0.9, 0.9, 0.9)), _fuori(g, Vector3(0.5, 1.0, -0.1))), Color(1.0, 0.42, 0.1, 0.22)])


static func _lingotti(c: Cripta, g: Node3D, rng: RandomNumberGenerator) -> void:
	var ferro := Edifici.mat(Color(0.3, 0.3, 0.33), 0.45, 0.8)
	for piano in range(3):
		for i in range(3 - piano):
			var caldo := piano == 2 or (piano == 1 and rng.randf() < 0.4)
			var z := (i - (2 - piano) * 0.5) * 0.18 + 0.05
			_b(g, Vector3(0.42, 0.11, 0.15), Vector3(rng.randf_range(-0.03, 0.03), 0.06 + piano * 0.115, z), _brace(c) if caldo else ferro, Vector3(0, rng.randf_range(-0.07, 0.07), 0))
	c._alone(_fuori(g, Vector3(0, 0.03, 0.1)), Color(1.0, 0.4, 0.08), 0.9, 0.2)


static func _barile(c: Cripta, g: Node3D, _rng: RandomNumberGenerator) -> void:
	_c(g, 0.4, 0.36, 0.9, Vector3(0, 0.45, 0), c._mat.legno, 8)
	for y in [0.15, 0.45, 0.76]:
		_c(g, 0.415 - absf(float(y) - 0.45) * 0.09, 0.415 - absf(float(y) - 0.45) * 0.09, 0.05, Vector3(0, float(y), 0), c._mat.ferro, 8)
	_c(g, 0.36, 0.36, 0.02, Vector3(0, 0.86, 0), Edifici.mat(Color(0.03, 0.05, 0.07), 0.15, 0.2), 8)      # l'acqua di tempra, nera
	# le tenaglie appoggiate al bordo
	_b(g, Vector3(0.025, 0.9, 0.025), Vector3(0.3, 0.75, 0.2), c._mat.ferro, Vector3(0.3, 0, -0.35))
	_b(g, Vector3(0.025, 0.9, 0.025), Vector3(0.34, 0.75, 0.18), c._mat.ferro, Vector3(0.3, 0, -0.28))


# ------------------------------------------------------------------ la volta
static var _mat_costole := {}


## Pietra (o ferro) delle costole: si dirada vicino alla visuale, che sta in alto e altrimenti ne verrebbe coperta.
static func _mat_volta(c: Cripta, colore: Color, metallo: float) -> StandardMaterial3D:
	var k := "%s|%.2f" % [colore.to_html(), metallo]
	if not _mat_costole.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = colore
		m.roughness = 0.9 if metallo < 0.1 else 0.55
		m.metallic = metallo
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		m.distance_fade_min_distance = 2.5
		m.distance_fade_max_distance = 7.5
		_mat_costole[k] = m
	return _mat_costole[k]


static func _volta(c: Cripta, s: Dictionary, rng: RandomNumberGenerator) -> void:
	var tipo := String(s.tipo)
	if tipo in ["ponte", "passerella"]:
		return
	var r: Array = s.r
	var x1 := float(r[0])
	var z1 := float(r[1])
	var x2 := float(r[2])
	var z2 := float(r[3])
	var lx := x2 - x1
	var lz := z2 - z1
	var H: float = c._T.alt
	var root := c._radice(String(s.id))
	var lungo_x := lx >= lz                     # la sala è lunga in x: gli archi la attraversano in z
	var campata := lz if lungo_x else lx
	var lunga := lx if lungo_x else lz
	var quanti := maxi(1, int(round(lunga / 8.0)))
	var stile := int(c._T.stile)
	var muro: Color = c._tema_ala(s).get("muro", c._T.muro)
	for i in range(quanti):
		var lungo_pos := (x1 if lungo_x else z1) + (i + 0.5) * lunga / quanti
		var centro := (z1 + z2) * 0.5 if lungo_x else (x1 + x2) * 0.5
		if stile == 0:
			# arco a sesto acuto di pietra, dalla cima dei muri
			var m := _mat_volta(c, muro * 0.62, 0.0)
			var alza := clampf(campata * 0.2, 1.4, 3.6)
			var pezzi := 8
			for k in range(pezzi):
				var u0 := float(k) / pezzi
				var u1 := float(k + 1) / pezzi
				var a := _punto_arco(u0, campata, alza)
				var b := _punto_arco(u1, campata, alza)
				var mezzo := (a + b) * 0.5
				var seg := a.distance_to(b) + 0.06
				var ang := atan2(b.y - a.y, b.x - a.x)
				var pos := Vector3(lungo_pos, H + mezzo.y, centro + mezzo.x) if lungo_x else Vector3(centro + mezzo.x, H + mezzo.y, lungo_pos)
				var mi := _b(root, Vector3(seg, 0.5, 0.6), pos, m)
				if lungo_x:
					mi.rotation = Vector3(0, -PI * 0.5, 0)
					mi.rotate_object_local(Vector3(0, 0, 1), ang)
				else:
					mi.rotation = Vector3(0, 0, ang)
			# la chiave di volta, e ogni tanto una radice o una catena che pende dal colmo
			var colmo := Vector3(lungo_pos, H + alza, centro) if lungo_x else Vector3(centro, H + alza, lungo_pos)
			_b(root, Vector3(0.8, 0.7, 0.8), colmo, m)
			if rng.randf() < 0.5:
				var giu := rng.randf_range(1.5, 3.4)
				c._fili.append([Transform3D(Basis().scaled(Vector3(0.05, giu, 0.05)), colmo - Vector3(0, giu * 0.5 + 0.3, 0)), Color(0.16, 0.13, 0.12)])
		else:
			# trave di ferro con i tiranti, e la catena col gancio a metà
			var m2 := _mat_volta(c, Color(0.12, 0.11, 0.115), 0.5)
			var pos2 := Vector3(lungo_pos, H + 0.45, centro) if lungo_x else Vector3(centro, H + 0.45, lungo_pos)
			_b(root, Vector3(0.5, 0.6, campata + 0.6) if lungo_x else Vector3(campata + 0.6, 0.6, 0.5), pos2, m2)
			_b(root, Vector3(0.8, 0.12, campata + 0.6) if lungo_x else Vector3(campata + 0.6, 0.12, 0.8), pos2 + Vector3(0, 0.34, 0), m2)
			_b(root, Vector3(0.8, 0.12, campata + 0.6) if lungo_x else Vector3(campata + 0.6, 0.12, 0.8), pos2 - Vector3(0, 0.34, 0), m2)
			if campata >= 12.0 and rng.randf() < 0.6:
				var sposta := rng.randf_range(-campata * 0.3, campata * 0.3)
				var pg := pos2 + (Vector3(0, 0, sposta) if lungo_x else Vector3(sposta, 0, 0))
				var giu2 := rng.randf_range(2.2, 4.2)
				c._fili.append([Transform3D(Basis().scaled(Vector3(0.09, giu2, 0.09)), pg - Vector3(0, giu2 * 0.5 + 0.3, 0)), Color(0.4, 0.36, 0.34)])
				_c(root, 0.16, 0.02, 0.4, pg - Vector3(0, giu2 + 0.45, 0), m2, 6)


## Un punto dell'arco a sesto acuto: x lungo la campata (da −metà a +metà), y sopra l'imposta.
static func _punto_arco(u: float, campata: float, alza: float) -> Vector2:
	var x := (u - 0.5) * campata
	var k := 1.0 - absf(u - 0.5) * 2.0          # 0 all'imposta, 1 al colmo
	return Vector2(x, alza * pow(k, 0.62))


# ------------------------------------------------------------------ ciò che si muove
static func _pipistrelli(c: Cripta, rng: RandomNumberGenerator) -> void:
	var voci: Array = []
	for s in c._stanze:
		var r: Array = s.r
		var lx := float(r[2]) - float(r[0])
		var lz := float(r[3]) - float(r[1])
		if lx * lz < 420.0 or String(s.tipo) in ["ponte", "passerella"]:
			continue
		var centro := Vector3((float(r[0]) + float(r[2])) * 0.5, 0, (float(r[1]) + float(r[3])) * 0.5)
		var raggio_max := minf(lx, lz) * 0.5 - 2.5
		for i in range(rng.randi_range(5, 9)):
			var raggio := rng.randf_range(2.0, maxf(2.5, raggio_max))
			voci.append([centro + Vector3(rng.randf_range(-2, 2), rng.randf_range(5.2, 7.4), rng.randf_range(-2, 2)),
					Color(rng.randf(), raggio, (-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(0.7, 1.5) * (4.0 / raggio + 0.4), rng.randf_range(0.4, 1.1)), rng.randf_range(0.42, 0.6)])
	if voci.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Corvi.forma("pipistrello")
	mm.instance_count = voci.size()
	for i in range(voci.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(voci[i][2])), voci[i][0]))
		mm.set_instance_custom_data(i, voci[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.name = "Pipistrelli"
	mi.multimesh = mm
	mi.material_override = Corvi._materiale(Corvi.MEMBRANA, 17.0, 0.70, false)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 24.0
	c.add_child(mi)


## Il pulviscolo: granelli chiari che galleggiano nella Cripta, faville che salgono nella Forgia. Un solo sistema di
## particelle che segue la visuale (Cripta._process lo sposta).
static func _pulviscolo(c: Cripta) -> void:
	var fucina := int(c._T.stile) == 1
	var p := GPUParticles3D.new()
	p.name = "Pulviscolo"
	p.amount = 110 if fucina else 150
	p.lifetime = 5.5 if fucina else 9.0
	p.preprocess = p.lifetime
	p.local_coords = false
	p.visibility_aabb = AABB(Vector3(-30, -8, -30), Vector3(60, 24, 60))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(15, 0.6, 15) if fucina else Vector3(14, 2.6, 14)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 35.0 if fucina else 180.0
	pm.initial_velocity_min = 0.35 if fucina else 0.02
	pm.initial_velocity_max = 1.1 if fucina else 0.12
	pm.gravity = Vector3(0, 0.22, 0) if fucina else Vector3(0, -0.004, 0)
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	var sfuma := Gradient.new()
	if fucina:
		sfuma.set_color(0, Color(1.0, 0.75, 0.3, 0.0))
		sfuma.add_point(0.12, Color(1.0, 0.62, 0.2, 1.0))
		sfuma.add_point(0.6, Color(1.0, 0.3, 0.06, 0.8))
		sfuma.set_color(sfuma.get_point_count() - 1, Color(0.5, 0.08, 0.02, 0.0))
	else:
		sfuma.set_color(0, Color(0.8, 0.85, 1.0, 0.0))
		sfuma.add_point(0.3, Color(0.8, 0.85, 1.0, 0.55))
		sfuma.add_point(0.7, Color(0.75, 0.8, 1.0, 0.55))
		sfuma.set_color(sfuma.get_point_count() - 1, Color(0.8, 0.85, 1.0, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = sfuma
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.075, 0.075) if fucina else Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	var tondo := Gradient.new()
	tondo.set_color(0, Color(1, 1, 1, 1))
	tondo.set_color(1, Color(1, 1, 1, 0))
	var gt2 := GradientTexture2D.new()
	gt2.gradient = tondo
	gt2.fill = GradientTexture2D.FILL_RADIAL
	gt2.fill_from = Vector2(0.5, 0.5)
	gt2.fill_to = Vector2(1.0, 0.5)
	gt2.width = 32
	gt2.height = 32
	m.albedo_texture = gt2
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1, 1, 1, 1.0 if fucina else 0.7)
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(p)
	c._pulviscolo = p
	c._pulviscolo_y = 0.9 if fucina else 2.8
