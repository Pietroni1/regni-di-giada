class_name Capi
extends RefCounted
## Le figure proprie dei boss: quello che si aggiunge sopra la ricetta di base (mostri.gd) perché ogni capo si
## riconosca dalla sagoma. Yan ha il cuore di fornace nel petto, le catene e i camini sulla schiena; il Re del Miraggio
## la corona alta, la maschera d'oro, il manto a strisce e i due anelli che gli girano attorno; la Madre delle Canne le
## canne cave che le crescono dalla schiena; Lian la falce di luna dietro il capo e la tiara di petali; il Generale Senza
## Volto la maschera liscia e la raggiera delle facce che ha preso ai suoi soldati; Shen, il Custode Insonne, il giogo
## con le lanterne e l'aureola di occhi che non si chiudono; il Giurato una fiamma fredda al posto della testa.
## Tutto è agganciato alle ossa (o ai perni delle figure fluttuanti): segue le animazioni senza conti in più.

const Forme := preload("res://script/forme_armi.gd")
const CHI := ["yan_fornace", "re_miraggio", "madre_canne", "dama_luna", "colui_che_sedeva", "generale", "custode_insonne", "giurato_caduto"]


static func vesti(p: Personaggio, ty: String) -> void:
	match ty:
		"yan_fornace": _yan(p)
		"re_miraggio": _re(p)
		"madre_canne": _madre(p)
		"dama_luna": _lian(p)
		"colui_che_sedeva": _sedeva(p)
		"generale": _generale(p)
		"custode_insonne": _insonne(p)
		"giurato_caduto": _giurato(p)


static func _senza_ombra(mi: MeshInstance3D) -> MeshInstance3D:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ------------------------------------------------------------------ Yan, il Cuore della Fornace
static func _yan(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var petto := Mostri._osso(p, "chest")
	var ferro := Forme.acciaio(Color(0.16, 0.15, 0.16), 0.55)
	var brace := Forme.luce(Color(1.0, 0.45, 0.08), 3.2)
	var giallo := Forme.luce(Color(1.0, 0.8, 0.3), 4.0)
	# il cuore: una bocca di fornace nel petto, con la grata davanti
	_senza_ombra(Mostri._sfera(0.1, Vector3(0, 0.1, 0.12), giallo, petto, Vector3(1.0, 1.0, 0.55)))
	var bocca := TorusMesh.new()
	bocca.inner_radius = 0.1
	bocca.outer_radius = 0.135
	bocca.rings = 14
	bocca.ring_segments = 6
	var mb := MeshInstance3D.new()
	mb.mesh = bocca
	mb.material_override = ferro
	mb.position = Vector3(0, 0.1, 0.15)
	mb.rotation.x = PI * 0.5
	petto.add_child(mb)
	for k in range(3):
		Mostri._cil(0.008, 0.008, 0.22, Vector3(-0.06 + k * 0.06, 0.1, 0.17), ferro, petto, Vector3.ZERO, 5)
	# due catene a croce sul busto
	for sx in [-1.0, 1.0]:
		for j in range(9):
			var t := j / 8.0
			var pos := Vector3(lerpf(sx * 0.2, -sx * 0.16, t), lerpf(0.3, -0.12, t), 0.14 - absf(t - 0.5) * 0.06)
			Mostri._sfera(0.022, pos, ferro, petto, Vector3(1.0, 1.4, 0.7))
	# la spalla destra: una lastra d'incudine, con le borchie
	Mostri._cil(0.13, 0.17, 0.09, Vector3(-0.27, 0.28, 0.0), ferro, petto, Vector3(0, 0, 0.35), 6)
	Mostri._cil(0.0, 0.06, 0.2, Vector3(-0.38, 0.32, 0.0), ferro, petto, Vector3(0, 0, 1.3), 5)
	# i camini sulla schiena: tre canne di ferro storte, con la bocca accesa
	for k in range(3):
		var x := -0.12 + k * 0.12
		var alto := 0.42 + (0.12 if k == 1 else 0.0)
		Mostri._cil(0.036, 0.046, alto, Vector3(x, 0.22 + alto * 0.5, -0.19), ferro, petto, Vector3(-0.22, 0, (k - 1) * -0.14), 7)
		_senza_ombra(Mostri._cil(0.03, 0.03, 0.03, Vector3(x + (k - 1) * 0.03, 0.24 + alto, -0.24), brace, petto, Vector3(-0.22, 0, 0), 7))
	# le braccia fasciate di ferro rovente
	for osso in ["forearm_L", "forearm_R"]:
		if p.scheletro.find_bone(osso) >= 0:
			var b := Mostri._osso(p, osso)
			for j in range(3):
				Mostri._cil(0.052, 0.056, 0.03, Vector3(0, 0.06 + j * 0.075, 0), ferro if j != 1 else brace, b, Vector3.ZERO, 8)


# ------------------------------------------------------------------ il Re del Miraggio Rosso
static func _re(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var t := Mostri._testa(p)
	var ba: Node3D = t[0]
	var centro: Vector3 = t[1]
	var r: float = t[2]
	var oro := Forme.acciaio(Color(0.9, 0.68, 0.26), 0.3)
	var rosso := Forme.luce(Color(1.0, 0.25, 0.1), 3.0)
	# la corona: una fascia e sette punte alte, la più alta davanti, con la pietra rossa
	Mostri._cil(r * 1.04, r * 1.08, 0.05, centro + Vector3(0, r * 0.62, 0), oro, ba, Vector3.ZERO, 12)
	for k in range(7):
		var a := TAU * k / 7.0
		var alta := 0.26 if k == 0 else (0.17 if k in [1, 6] else 0.11)
		Mostri._cil(0.0, 0.022, alta, centro + Vector3(sin(a) * r * 0.98, r * 0.62 + alta * 0.5, cos(a) * r * 0.98), oro, ba, Vector3(cos(a) * 0.18, 0, -sin(a) * 0.18), 4)
	_senza_ombra(Mostri._sfera(0.022, centro + Vector3(0, r * 0.66, r * 1.06), rosso, ba))
	# la maschera d'oro senza bocca: due fessure accese
	Mostri._sfera(r * 0.86, centro + Vector3(0, -0.012, r * 0.3), oro, ba, Vector3(0.82, 1.05, 0.78))
	for sx in [-1.0, 1.0]:
		_senza_ombra(Mostri._sfera(0.012, centro + Vector3(sx * 0.036, 0.01, r * 0.96), rosso, ba, Vector3(1.9, 0.5, 0.5)))
	# due lunghi pendenti dalla corona
	for sx in [-1.0, 1.0]:
		var pend := MeshInstance3D.new()
		pend.mesh = Mostri._striscia(0.035, 0.42)
		pend.material_override = Mostri._nastro(Color(0.62, 0.1, 0.06), Color(0.9, 0.68, 0.26), 0.05, 0.0, 0.0, 1.0)
		pend.position = centro + Vector3(sx * r * 1.02, r * 0.6, -0.01)
		ba.add_child(pend)
	# il manto: cinque strisce lunghe dalle spalle, e i due anelli del miraggio che gli girano attorno
	var petto := Mostri._osso(p, "chest")
	for k in range(5):
		var m := MeshInstance3D.new()
		m.mesh = Mostri._striscia(0.13, 1.25 - absf(k - 2.0) * 0.12)
		m.material_override = Mostri._nastro(Color(0.55, 0.12, 0.06) if k % 2 == 0 else Color(0.7, 0.36, 0.12), Color(0.9, 0.68, 0.26), 0.1, 0.0, 0.0, 1.0)
		m.position = Vector3(-0.26 + k * 0.13, 0.3, -0.17 - absf(k - 2.0) * 0.01)
		petto.add_child(m)
	Mostri._cil(0.2, 0.26, 0.07, Vector3(0, 0.3, -0.02), oro, petto, Vector3.ZERO, 10)          # il collare largo
	for k in range(2):
		var anello := TorusMesh.new()
		anello.inner_radius = 0.52 + k * 0.1
		anello.outer_radius = 0.535 + k * 0.1
		anello.rings = 40
		anello.ring_segments = 5
		var ma := MeshInstance3D.new()
		ma.mesh = anello
		ma.material_override = Forme.luce(Color(1.0, 0.72, 0.3), 1.6)
		ma.position = Vector3(0, 0.02 - k * 0.2, 0)
		ma.rotation = Vector3(0.35 - k * 0.6, 0, 0.25 + k * 0.3)
		_senza_ombra(ma)
		petto.add_child(ma)


# ------------------------------------------------------------------ la Madre delle Canne Cantanti
## Un pezzo dato nello spazio dello scheletro (y in alto) viene agganciato all'osso più adatto.
static func _su(p: Personaggio, osso: String) -> Array:
	# Godot rinomina le ossa degli scheletri dopo il primo dello stesso file (chest → chest_7…): si cerca anche così
	var i := p.scheletro.find_bone(osso)
	if i < 0:
		for b in range(p.scheletro.get_bone_count()):
			var nome := p.scheletro.get_bone_name(b)
			if nome.begins_with(osso + "_") and nome.substr(osso.length() + 1).is_valid_int():
				i = b
				break
	if i < 0:
		return []
	return [Mostri._osso(p, p.scheletro.get_bone_name(i)), p.scheletro.get_bone_global_rest(i)]


## Un ciuffo di foglie di canna: quattro lame lunghe, piegate a V, che escono dallo stesso nodo e ricadono col peso. Una mesh sola per tutti.
static func _ciuffo_foglie() -> Mesh:
	if Mostri._mesh.has("foglie_canna"):
		return Mostri._mesh["foglie_canna"]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f: Vector3 in [Vector3(0.0, 0.27, 0.75), Vector3(1.9, 0.21, 0.35), Vector3(3.4, 0.25, 0.95), Vector3(4.9, 0.18, 0.5)]:          # da che parte (radianti), lunga (metri), quanto sale prima di ricadere
		var fuori := Vector3(cos(f.x), 0, sin(f.x))
		var lato := Vector3(-sin(f.x), 0, cos(f.x))
		var righe := []
		for k in range(7):
			var u := k / 6.0
			var largo := 0.019 * sin(PI * pow(u, 0.62))
			var mezzo := fuori * (0.02 + f.y * u * (1.0 - 0.16 * u)) + Vector3.UP * f.y * (f.z * u - 1.05 * u * u)
			righe.append([mezzo - lato * largo + Vector3.UP * largo * 0.4, mezzo, mezzo + lato * largo + Vector3.UP * largo * 0.4])
		for k in range(6):
			for q in range(2):
				for v: Vector3 in [righe[k][q], righe[k + 1][q], righe[k + 1][q + 1], righe[k][q], righe[k + 1][q + 1], righe[k][q + 1]]:
					st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	Mostri._mesh["foglie_canna"] = m
	return m


## La bocca di una canna che canta: un foro buio, con la voce che fa luce in fondo. Un disco solo per tutte, coi colori nei vertici; `r` il raggio, `y` a che altezza.
static func _bocca_canna(r: float, y: float) -> MeshInstance3D:
	if not Mostri._mesh.has("bocca_canna"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var giri := [[0.0, Color(0.72, 1.0, 0.5)], [0.36, Color(0.3, 0.78, 0.26)], [0.74, Color(0.05, 0.15, 0.06)], [1.0, Color(0.02, 0.045, 0.02)]]
		for k in range(3):
			for j in range(10):
				for v: Vector2i in [Vector2i(k, j), Vector2i(k + 1, j), Vector2i(k + 1, j + 1), Vector2i(k, j), Vector2i(k + 1, j + 1), Vector2i(k, j + 1)]:
					st.set_color(giri[v.x][1])
					st.add_vertex(Vector3(cos(v.y * TAU / 10.0), 0, sin(v.y * TAU / 10.0)) * float(giri[v.x][0]))
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.albedo_color = Color(1.5, 1.5, 1.5)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		st.set_material(m)
		Mostri._mesh["bocca_canna"] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = Mostri._mesh["bocca_canna"]
	mi.position.y = y
	mi.scale = Vector3(r, 1.0, r)
	return _senza_ombra(mi)


static func _madre(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var canne := [Forme.opaco(Color(0.36, 0.5, 0.22), 0.6), Forme.opaco(Color(0.47, 0.51, 0.24), 0.6), Forme.opaco(Color(0.25, 0.41, 0.2), 0.6)]          # verdi, ingiallite, giovani
	var canna: Material = canne[0]
	var nodo := Forme.opaco(Color(0.2, 0.3, 0.14), 0.7)
	var foglie := [Forme.opaco(Color(0.2, 0.46, 0.2), 0.8), Forme.opaco(Color(0.36, 0.52, 0.2), 0.8)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var ossa := ["chest", "spine", "hips"]
	var pelle := [[0.105, 0.115, 0.085], [0.075, 0.095, 0.02], [0.125, 0.135, 0.12]]          # quanto sopra l'osso sta la schiena della tigre: in mezzo, sui muscoli, di lato
	for oi in range(ossa.size()):
		var su := _su(p, ossa[oi])
		if su.is_empty():
			continue
		var ba: Node3D = su[0]
		var riposo: Transform3D = su[1]
		var inv := riposo.affine_inverse()
		# le canne spuntano dalla schiena e salgono a ventaglio, più alte al centro del dorso
		for k in range(5):
			var lato := (k - 2.0) * 0.075
			var avanti := rng.randf_range(-0.1, 0.1)
			var alta := (0.6 if oi == 1 else 0.44) * rng.randf_range(0.7, 1.15) * (1.0 - absf(k - 2.0) * 0.12)
			var base := riposo.origin + Vector3(lato, pelle[oi][absi(k - 2)], avanti)
			var dir := Vector3(lato * 1.6, 1.0, (0.25 if oi == 0 else (-0.3 if oi == 2 else 0.0)) + rng.randf_range(-0.12, 0.12)).normalized()
			var g := Node3D.new()
			g.transform = inv * Transform3D(Basis(Quaternion(Vector3.UP, dir)), base)
			ba.add_child(g)
			var r := rng.randf_range(0.032, 0.048)
			Mostri._cil(r * 0.9, r, alta, Vector3(0, alta * 0.5, 0), canne[(k + oi) % 3], g, Vector3.ZERO, 9)
			var y := 0.14
			while y < alta - 0.05:
				Mostri._cil(r * 1.15, r * 1.15, 0.016, Vector3(0, y, 0), nodo, g, Vector3.ZERO, 7)
				y += 0.17
			# la bocca della canna: è da lì che canta
			g.add_child(_bocca_canna(r * 0.74, alta + 0.002))
			for j in range(2):          # le foglie escono dai nodi
				var f := MeshInstance3D.new()
				f.mesh = _ciuffo_foglie()
				f.material_override = foglie[(k + j) % 2]
				f.position.y = 0.14 + 0.17 * maxf(0.0, floorf((alta * (0.5 + j * 0.36) - 0.14) / 0.17))
				f.rotation.y = k * 2.1 + j * 1.3 + oi
				f.scale = Vector3.ONE * (1.0 - j * 0.22) * clampf(alta / 0.5, 0.75, 1.15)
				g.add_child(_senza_ombra(f))
	# una collana di canne corte sul petto, sotto la gola, infilate in un cordone
	var collo := _su(p, "neck")
	if not collo.is_empty():
		var inv: Transform3D = (collo[1] as Transform3D).affine_inverse()
		var fibra := Forme.opaco(Color(0.5, 0.38, 0.2), 0.8)
		var prima := Vector3.ZERO
		for k in range(9):
			var a := -1.6 + k * 0.4
			var capo := Vector3(sin(a) * 0.185, 0.84 - cos(a) * 0.075, 0.80 + cos(a) * 0.115)
			if k > 0:
				var filo := Node3D.new()
				filo.transform = inv * Transform3D(Basis(Quaternion(Vector3.UP, (capo - prima).normalized())), prima)
				(collo[0] as Node3D).add_child(filo)
				Mostri._cil(0.008, 0.008, prima.distance_to(capo), Vector3(0, prima.distance_to(capo) * 0.5, 0), fibra, filo, Vector3.ZERO, 5)
			prima = capo
			var g := Node3D.new()
			g.transform = inv * Transform3D(Basis(Quaternion(Vector3.UP, Vector3(sin(a) * 0.35, -1.0, 0.12 * cos(a)).normalized())), capo)
			(collo[0] as Node3D).add_child(g)
			var alta := 0.13 + (k % 3) * 0.035
			Mostri._cil(0.013, 0.016, alta, Vector3(0, alta * 0.5, 0), canna, g, Vector3.ZERO, 7)
			g.add_child(_bocca_canna(0.0105, alta + 0.001))


# ------------------------------------------------------------------ Lian, la Dama della Luna Sommersa
static func _lian(p: Personaggio) -> void:
	var capo: Node3D = p.get("cappuccio")
	if capo == null:
		return
	var luna := Forme.luce(Color(0.86, 0.88, 1.0), 2.8)
	var rosa := Forme.luce(Color(1.0, 0.7, 0.9), 1.8)
	# la falce di luna dietro il capo: un arco di tre quarti, più spesso al centro
	var falce := Node3D.new()
	falce.position = Vector3(0, 0.12, -0.16)
	capo.add_child(falce)
	for k in range(40):
		var a := -2.2 + 4.4 * k / 39.0
		var grosso := 0.02 + 0.055 * (1.0 - absf(a) / 2.2)
		var s := _senza_ombra(Mostri._sfera(grosso, Vector3(sin(a) * 0.4, -cos(a) * 0.4 + 0.05, 0), luna, falce, Vector3(1.6, 1.0, 0.4)))
		s.rotation.z = a
	# la tiara: cinque petali aperti sopra il cappuccio
	for k in range(5):
		var a := (k - 2.0) * 0.42
		var pet := Mostri._cil(0.0, 0.035, 0.2, Vector3(sin(a) * 0.11, 0.24 + cos(a) * 0.05, 0.05), rosa, capo, Vector3(-0.2, 0, -a * 0.9), 5)
		pet.scale = Vector3(1.0, 1.0, 0.35)
		_senza_ombra(pet)
	# due veli lunghi dalle spalle
	var corpo := capo.get_parent() as Node3D
	for sx in [-1.0, 1.0]:
		var velo := MeshInstance3D.new()
		velo.mesh = Mostri._striscia(0.2, 1.5)
		velo.material_override = Mostri._nastro(Color(0.55, 0.5, 0.9), Color(0.9, 0.88, 1.0), 0.16, 0.0, 0.6, 1.0)
		velo.position = Vector3(sx * 0.26, 1.5, -0.14)
		velo.rotation.z = sx * 0.12
		_senza_ombra(velo)
		corpo.add_child(velo)


# ------------------------------------------------------------------ Colui che Sedeva (Vestigia del Trono Vuoto)
## L'ultimo re: sopra l'armatura nera dell'armigero la corona di ferro con le punte spezzate, il manto cremisi a
## brandelli e, dietro le spalle, l'anello di pietra spezzato che sta anche dietro il suo trono.
static func _sedeva(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var t := Mostri._testa(p)
	var ba: Node3D = t[0]
	var centro: Vector3 = t[1]
	var r: float = t[2]
	var ferro := Forme.acciaio(Color(0.12, 0.11, 0.14), 0.45)
	var oro := Forme.acciaio(Color(0.62, 0.5, 0.26), 0.35)
	var viola := Forme.luce(Color(0.8, 0.6, 1.0), 3.0)
	# la corona: una fascia sull'elmo, nove punte di cui tre mozze, e la pietra accesa
	Mostri._cil(r * 1.3, r * 1.34, 0.05, centro + Vector3(0, r * 0.95, 0), oro, ba, Vector3.ZERO, 12)
	for k in range(9):
		var a := TAU * k / 9.0
		var alta := 0.06 if k in [2, 5, 7] else (0.24 if k == 0 else 0.16)
		Mostri._cil(0.0 if alta > 0.1 else 0.016, 0.024, alta, centro + Vector3(sin(a) * r * 1.24, r * 0.95 + alta * 0.5, cos(a) * r * 1.24), ferro, ba, Vector3(cos(a) * 0.2, 0, -sin(a) * 0.2), 4)
	_senza_ombra(Mostri._sfera(0.024, centro + Vector3(0, r * 1.0, r * 1.33), viola, ba))
	var petto := Mostri._osso(p, "chest")
	# il manto reale: sette strisce lunghe e lacere, cremisi con l'orlo d'oro
	for k in range(7):
		var m := MeshInstance3D.new()
		m.mesh = Mostri._striscia(0.12, 1.45 - absf(k - 3.0) * 0.14 - (0.3 if k in [1, 4] else 0.0))
		m.material_override = Mostri._nastro(Color(0.42, 0.07, 0.08) if k % 2 == 0 else Color(0.3, 0.05, 0.07), Color(0.62, 0.5, 0.26), 0.12, 0.0, 0.0, 1.0)
		m.position = Vector3(-0.36 + k * 0.12, 0.32, -0.2 - absf(k - 3.0) * 0.012)
		petto.add_child(m)
	Mostri._cil(0.24, 0.3, 0.08, Vector3(0, 0.33, -0.03), oro, petto, Vector3.ZERO, 28)
	# dentro la gorgiera un collo di panno scuro: del re non si vede la pelle
	Mostri._cil(0.125, 0.27, 0.26, Vector3(0, 0.37, -0.025), Mostri._stoffa(Color(0.07, 0.05, 0.08)), petto, Vector3.ZERO, 20)
	# l'anello spezzato: tre quarti di cerchio di pietra dietro le spalle, con le rune accese
	var pietra := Forme.opaco(Color(0.3, 0.29, 0.34), 0.9)
	var anello := Node3D.new()
	anello.position = Vector3(0, 0.38, -0.34)
	petto.add_child(anello)
	for k in range(26):
		var a := TAU * k / 26.0
		if a > 0.5 and a < 1.7:
			continue
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.14, 0.09, 0.07)
		b.mesh = bm
		b.material_override = pietra
		b.position = Vector3(sin(a) * 0.55, cos(a) * 0.55, 0)
		b.rotation.z = -a
		anello.add_child(b)
		if k % 3 == 0:
			var runa := _senza_ombra(Mostri._sfera(0.018, Vector3(sin(a) * 0.55, cos(a) * 0.55, 0.04), viola, anello, Vector3(1.2, 1.2, 0.4)))
			runa.rotation.z = -a


# ------------------------------------------------------------------ il Generale Senza Volto (Altopiano)
## Sotto l'elmo non c'è nessuno: una maschera liscia di porcellana, senza occhi né bocca, con una crepa che arde. Le facce
## le ha prese ai suoi: sette maschere d'argilla aperte a raggiera dietro il capo, ognuna con la sua ultima espressione.
static func _generale(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var t := Mostri._testa(p)
	var ba: Node3D = t[0]
	var centro: Vector3 = t[1]
	var r: float = t[2]
	var porcellana := Forme.opaco(Color(0.93, 0.89, 0.81), 0.42)
	var argilla := Forme.opaco(Color(0.60, 0.36, 0.24), 0.85)
	var scura := Forme.opaco(Color(0.44, 0.25, 0.17), 0.9)
	var brace := Forme.luce(Color(1.0, 0.40, 0.10), 3.0)
	var oro := Forme.acciaio(Color(0.86, 0.62, 0.24), 0.3)
	# il volto che non c'è, e la crepa che lo attraversa dalla fronte al mento
	var cv := centro + Vector3(0, -0.026, r * 0.60)
	var rv := Vector3(0.86, 1.16, 0.84) * r * 0.92
	Mostri._sfera(r * 0.92, cv, porcellana, ba, Vector3(0.86, 1.16, 0.84))
	var pt: Array = []
	var ra: Array = []
	for q: Vector2 in [Vector2(0.030, 0.100), Vector2(0.008, 0.070), Vector2(0.027, 0.044), Vector2(0.002, 0.014), Vector2(0.020, -0.014), Vector2(-0.012, -0.052), Vector2(0.0, -0.088)]:
		pt.append(cv + Vector3(q.x, q.y, rv.z * sqrt(maxf(0.0, 1.0 - pow(q.x / rv.x, 2.0) - pow(q.y / rv.y, 2.0)))))
		ra.append(0.0042 if ra.size() in [2, 3] else 0.0026)
	_senza_ombra(Forme.tubo(pt, ra, brace, ba, 5))
	_senza_ombra(Forme.tubo([pt[3], cv + Vector3(-0.030, 0.030, rv.z * 0.93), cv + Vector3(-0.052, 0.022, rv.z * 0.80)], [0.003, 0.0022, 0.001], brace, ba, 5))
	# sull'elmo una falce di luna d'oro, con le punte in su
	var pf: Array = []
	var rf: Array = []
	for k in range(17):
		var u := k / 16.0
		var giro := lerpf(PI * 0.86, PI * 2.14, u)
		pf.append(centro + Vector3(cos(giro) * 0.235, r * 2.55 + sin(giro) * 0.235, r * (1.34 - 0.55 * absf(u - 0.5) * 2.0)))
		rf.append(0.0015 + 0.036 * pow(sin(PI * u), 0.8))
	Forme.tubo(pf, rf, oro, ba, 8)
	# la raggiera delle facce: un cerchio di ferro e sette maschere legate
	var rag := Node3D.new()
	rag.position = centro + Vector3(0, 0.02, -r * 1.75)
	ba.add_child(rag)
	Mostri._anello(0.46, 0.011, Forme.acciaio(Color(0.2, 0.17, 0.15), 0.5), rag, Vector3(0, 0, -0.03), Vector3(PI * 0.5, 0, 0), 28)
	for k in range(7):
		var a := (k - 3.0) * 0.50
		var g := Node3D.new()
		g.position = Vector3(sin(a) * 0.50, cos(a) * 0.50, 0.0)
		g.rotation = Vector3(0.0, a * 0.16, -a * 0.34)           # appena inclinate: si devono leggere come facce
		g.scale = Vector3.ONE * 1.34
		rag.add_child(g)
		Mostri._sfera(0.092, Vector3.ZERO, argilla if k % 2 == 0 else scura, g, Vector3(0.80, 1.14, 0.46))
		# arcata e naso appena accennati
		Mostri._cil(0.006, 0.013, 0.05, Vector3(0, 0.004, 0.043), argilla if k % 2 == 0 else scura, g, Vector3(0.12, 0, 0), 5)
		var occhi: Vector3 = [Vector3(1.3, 0.5, 0.6), Vector3(1.0, 1.2, 0.6), Vector3(1.4, 0.35, 0.6), Vector3(1.1, 1.5, 0.6), Vector3(1.2, 0.8, 0.6), Vector3(1.5, 0.4, 0.6), Vector3(0.9, 1.3, 0.6)][k]
		var bocca: Vector3 = [Vector3(1.3, 1.6, 0.6), Vector3(1.8, 0.4, 0.6), Vector3(1.1, 2.0, 0.6), Vector3(1.5, 2.3, 0.6), Vector3(2.0, 0.6, 0.6), Vector3(1.0, 1.5, 0.6), Vector3(1.9, 0.5, 0.6)][k]
		for sx in [-1.0, 1.0]:
			var o := _senza_ombra(Mostri._sfera(0.0125, Vector3(sx * 0.031, 0.026, 0.0345), brace, g, occhi))
			o.rotation.z = sx * (0.35 if k in [0, 2, 5] else -0.25)
		_senza_ombra(Mostri._sfera(0.0125, Vector3(0, -0.047, 0.0335), brace, g, bocca))


# ------------------------------------------------------------------ Shen, il Custode Insonne (Cripta delle Mille Lanterne)
## Veglia da mille anni sulle lanterne della Cripta e se ne porta addosso una parte: un giogo di ferro sulle spalle da
## cui pendono, candele colate sugli spallacci, e dietro il capo l'aureola di occhi che non ha mai potuto chiudere.
static func _insonne(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var t := Mostri._testa(p)
	var ba: Node3D = t[0]
	var centro: Vector3 = t[1]
	var r: float = t[2]
	var petto := Mostri._osso(p, "chest")
	var ferro := Forme.acciaio(Color(0.15, 0.14, 0.18), 0.5)
	var bronzo := Forme.acciaio(Color(0.52, 0.42, 0.24), 0.38)
	var cera := Forme.opaco(Color(0.86, 0.80, 0.66), 0.6)
	# ---- l'aureola di occhi
	if not Mostri._mat.has("occhi:insonne"):
		var mo := ShaderMaterial.new()
		mo.shader = load("res://shader/occhio_insonne.gdshader")
		Mostri._mat["occhi:insonne"] = mo
	var au := Node3D.new()
	au.position = centro + Vector3(0, 0.05, -r * 1.7)
	ba.add_child(au)
	Mostri._anello(0.36, 0.012, bronzo, au, Vector3.ZERO, Vector3(PI * 0.5, 0, 0), 32)
	Mostri._anello(0.52, 0.007, bronzo, au, Vector3.ZERO, Vector3(PI * 0.5, 0, 0), 36)
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = 10
	for k in range(9):
		var a := (k - 4.0) * 0.56
		var grande := 0.135 if k == 4 else 0.100
		var b := Basis(Vector3(0, 0, 1), -a) * Basis.from_scale(Vector3(grande, grande, 1.0))
		mm.set_instance_transform(k, Transform3D(b, Vector3(sin(a) * 0.44, cos(a) * 0.44, 0.012)))
		# un raggio di bronzo fuori da ogni occhio
		Mostri._cil(0.0, 0.016, 0.13, Vector3(sin(a) * 0.60, cos(a) * 0.60, 0), bronzo, au, Vector3(0, 0, -a), 4)
	mm.set_instance_transform(9, Transform3D(Basis.from_scale(Vector3(0.001, 0.001, 0.001)), Vector3.ZERO))
	var occhi := MultiMeshInstance3D.new()
	occhi.multimesh = mm
	occhi.material_override = Mostri._mat["occhi:insonne"]
	occhi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	au.add_child(occhi)
	# il più grande, in mezzo al petto, dentro una cornice di bronzo
	var op := MeshInstance3D.new()
	op.mesh = q
	op.material_override = Mostri._mat["occhi:insonne"]
	op.scale = Vector3(0.175, 0.175, 1.0)
	op.position = Vector3(0, 0.115, 0.292)
	op.rotation.x = -0.10
	petto.add_child(_senza_ombra(op))
	Mostri._sfera(0.16, Vector3(0, 0.115, 0.222), bronzo, petto, Vector3(1.12, 0.76, 0.40))
	# una fascia di bronzo sulla fronte
	Mostri._cil(r * 1.03, r * 1.05, 0.034, centro + Vector3(0, r * 0.52, 0.0), bronzo, ba, Vector3(0.10, 0, 0), 16)
	# ---- il giogo e le lanterne appese
	Forme.tubo([Vector3(-0.92, 0.36, -0.20), Vector3(-0.62, 0.47, -0.19), Vector3(-0.22, 0.45, -0.20), Vector3(0.22, 0.45, -0.20), Vector3(0.62, 0.47, -0.19), Vector3(0.92, 0.36, -0.20)],
			[0.014, 0.024, 0.030, 0.030, 0.024, 0.014], ferro, petto, 7)
	var posti := [[-0.90, 0.36, 0.30, 0.17], [-0.70, 0.44, 0.52, 0.14], [-0.50, 0.46, 0.20, 0.12], [0.50, 0.46, 0.34, 0.13], [0.70, 0.44, 0.16, 0.12], [0.90, 0.36, 0.48, 0.18]]
	var cl := CylinderMesh.new()
	cl.top_radius = 0.5
	cl.bottom_radius = 0.5
	cl.height = 1.0
	cl.radial_segments = 12
	cl.rings = 7
	var ml := MultiMesh.new()
	ml.transform_format = MultiMesh.TRANSFORM_3D
	ml.use_colors = true
	ml.mesh = cl
	ml.instance_count = posti.size()
	if not Mostri._mat.has("lanterne:insonne"):
		var mz := ShaderMaterial.new()
		mz.shader = load("res://shader/prova_lanterna.gdshader")
		mz.set_shader_parameter("forza", 1.35)
		Mostri._mat["lanterne:insonne"] = mz
	for k in range(posti.size()):
		var x: float = posti[k][0]
		var y: float = posti[k][1]
		var giu: float = posti[k][2]
		var g: float = posti[k][3]
		Mostri._cil(0.005, 0.005, giu, Vector3(x, y - giu * 0.5, -0.20), ferro, petto, Vector3.ZERO, 4)
		var cen := Vector3(x, y - giu - g * 0.68, -0.20)
		Mostri._cil(g * 0.30, g * 0.42, 0.022, cen + Vector3(0, g * 0.68, 0), bronzo, petto, Vector3.ZERO, 8)
		Mostri._cil(g * 0.40, g * 0.26, 0.020, cen - Vector3(0, g * 0.68, 0), bronzo, petto, Vector3.ZERO, 8)
		Mostri._cil(0.004, 0.012, 0.09, cen - Vector3(0, g * 0.68 + 0.05, 0), Forme.opaco(Color(0.36, 0.12, 0.42), 0.9), petto, Vector3.ZERO, 5)
		ml.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(g * 1.12, g * 1.34, g * 1.12)), cen))
		ml.set_instance_color(k, Color(1.0, 0.56, 0.18) if k in [1, 4] else Color(0.55, 0.24, 1.0))
	var lan := MultiMeshInstance3D.new()
	lan.multimesh = ml
	lan.material_override = Mostri._mat["lanterne:insonne"]
	lan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	petto.add_child(lan)
	# ---- candele colate sulle spalle (nello shader della fiammella la larghezza è quella del quadrato, in metri veri)
	if not Mostri._mesh.has("insonne:fiammella"):
		var qf := QuadMesh.new()
		qf.size = Vector2(0.15, 0.17)
		Mostri._mesh["insonne:fiammella"] = qf
	for c in [[-0.30, 0.335, 0.02, 0.10], [-0.25, 0.35, -0.06, 0.07], [-0.35, 0.31, -0.05, 0.05], [0.29, 0.34, 0.0, 0.08], [0.34, 0.315, -0.06, 0.11]]:
		var alta: float = c[3]
		var pos := Vector3(c[0], c[1], c[2])
		Mostri._cil(0.020, 0.030, alta, pos + Vector3(0, alta * 0.5, 0), cera, petto, Vector3.ZERO, 7)
		var fi := MeshInstance3D.new()
		fi.mesh = Mostri._mesh["insonne:fiammella"]
		fi.material_override = Famiglie._fiamma("insonne", Color(0.80, 0.52, 1.0), 1.9)
		fi.position = pos + Vector3(0, alta + 0.075, 0)
		petto.add_child(_senza_ombra(fi))


# ------------------------------------------------------------------ il Giurato Senza Riposo (Tempio dei Giuramenti Infranti)
## È la statua del tempio, quella senza testa: dal collo mozzo esce la fiamma fredda del rito. Porta incatenata alla schiena
## la lastra su cui aveva giurato, spezzata, e sul petto il sigillo ancora acceso. (La testa è rimasta fra le colonne.)
class SenzaTesta:
	extends SkeletonModifier3D
	# la testa si ritira nel collo dopo ogni animazione (e con lei capelli, elmo e quant'altro le sta attaccato)
	func _process_modification() -> void:
		var sk := get_skeleton()
		var i := sk.find_bone("head") if sk != null else -1
		if i >= 0:
			sk.set_bone_pose_scale(i, Vector3.ONE * 0.001)


## Un tratto inciso sulla faccia della lastra (z = 4 cm) da `a` a `b`, in metri.
static func _tratto(lista: Array[Transform3D], a: Vector2, b: Vector2) -> void:
	var d := b - a
	var base := Basis(Vector3(d.x, d.y, 0.0), Vector3(-d.y, d.x, 0.0).normalized() * 0.0085, Vector3(0, 0, 0.012))
	lista.append(Transform3D(base, Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.042)))


static func _giurato(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var via := SenzaTesta.new()
	p.scheletro.add_child(via)
	var collo := Mostri._osso(p, "neck")
	var petto := Mostri._osso(p, "chest")
	var pietra := Forme.opaco(Color(0.27, 0.30, 0.36), 0.95)
	var chiara := Forme.opaco(Color(0.40, 0.43, 0.48), 0.95)
	var ferro := Forme.acciaio(Color(0.13, 0.14, 0.16), 0.6)
	var fredda := Color(0.30, 0.98, 0.80)
	var runa := Forme.luce(fredda, 2.4)
	# il collo mozzo: un moncone di pietra coi bordi rotti
	Mostri._cil(0.088, 0.108, 0.10, Vector3(0, 0.055, 0.0), pietra, collo, Vector3.ZERO, 9)
	for k in range(7):
		var a := TAU * k / 7.0 + 0.3
		var alta := 0.05 + 0.05 * float((k * 5) % 3)
		Mostri._cil(0.004, 0.030, alta, Vector3(sin(a) * 0.072, 0.10 + alta * 0.4, cos(a) * 0.072), chiara if k % 2 == 0 else pietra, collo, Vector3(cos(a) * 0.2, a, -sin(a) * 0.2), 4)
	_senza_ombra(Mostri._cil(0.070, 0.070, 0.012, Vector3(0, 0.108, 0), runa, collo, Vector3.ZERO, 9))
	# la fiamma al posto della testa: una lingua grande e due più piccole, storte
	for f in [[0.0, 0.50, 0.78, 1.04, 1.5], [-0.065, 0.33, 0.42, 0.60, 1.1], [0.07, 0.30, 0.38, 0.54, 1.1]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Famiglie._quadro()
		mi.material_override = Famiglie._fiamma("giurato%s" % f[4], fredda, f[4])
		mi.scale = Vector3(f[2], f[3], 1.0)
		mi.position = Vector3(f[0], 0.06 + f[1], 0.0)
		collo.add_child(_senza_ombra(mi))
	# il sigillo sul petto (lo stesso rombo della statua) e le catene che ci si incrociano sopra
	Forme.scatola(Vector3(0.15, 0.15, 0.035), Vector3(0, 0.12, 0.262), ferro, petto, Vector3(-0.10, 0, PI * 0.25))
	_senza_ombra(Forme.scatola(Vector3(0.10, 0.10, 0.037), Vector3(0, 0.12, 0.268), runa, petto, Vector3(-0.10, 0, PI * 0.25)))
	for sx in [-1.0, 1.0]:
		for j in range(13):
			var u := j / 12.0
			var x := lerpf(sx * 0.225, -sx * 0.20, u)
			var y := lerpf(0.33, -0.10, u)
			var z := 0.262 - pow(absf(x) / 0.225, 2.0) * 0.095 - 0.020 * u
			Mostri._anello(0.021, 0.0062, ferro, petto, Vector3(x, y, z), Vector3(PI * 0.5 if j % 2 == 0 else 0.25, 0.0, sx * 0.80), 8)
	# la lastra del giuramento sulla schiena, più larga di lui, con un angolo rotto e le righe incise che ardono fredde
	var la := Node3D.new()
	la.position = Vector3(0, 0.16, -0.30)
	la.rotation = Vector3(0.05, PI, 0.09)
	petto.add_child(la)
	var sag := PackedVector2Array([Vector2(-0.33, -0.52), Vector2(0.27, -0.56), Vector2(0.35, -0.30), Vector2(0.33, 0.30), Vector2(0.17, 0.36), Vector2(0.11, 0.52), Vector2(-0.10, 0.62), Vector2(-0.31, 0.50)])
	Forme.estrudi(sag, 0.085, pietra, la)
	# la scrittura è inventata: ogni segno un fusto con uno o due rami, e qualche punto (tutti i tratti in un disegno solo)
	var tratti: Array[Transform3D] = []
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	for j in range(7):
		var y := 0.41 - j * 0.125
		var x := -0.255
		while x < [-0.02, 0.17, 0.23, 0.03, 0.25, 0.17, -0.09][j]:
			var h := caso.randf_range(0.050, 0.076)
			_tratto(tratti, Vector2(x, y - h * 0.5), Vector2(x + caso.randf_range(-0.008, 0.008), y + h * 0.5))
			for r in range(caso.randi_range(1, 2)):
				var alto := y + caso.randf_range(-0.40, 0.42) * h
				_tratto(tratti, Vector2(x - caso.randf_range(0.0, 0.013), alto), Vector2(x + caso.randf_range(0.013, 0.028), alto + caso.randf_range(-0.020, 0.020)))
			if caso.randf() < 0.35:
				_tratto(tratti, Vector2(x + 0.020, y - 0.026), Vector2(x + 0.029, y - 0.026))
			x += caso.randf_range(0.048, 0.064)
	var scatolina := BoxMesh.new()
	scatolina.size = Vector3.ONE
	var ms := MultiMesh.new()
	ms.transform_format = MultiMesh.TRANSFORM_3D
	ms.mesh = scatolina
	ms.instance_count = tratti.size()
	for k in range(tratti.size()):
		ms.set_instance_transform(k, tratti[k])
	var scritta := MultiMeshInstance3D.new()
	scritta.multimesh = ms
	scritta.material_override = runa
	scritta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	la.add_child(scritta)
	# le catene che la reggono pendono spezzate dai fianchi
	for sx in [-1.0, 1.0]:
		for j in range(8):
			Mostri._anello(0.024, 0.007, ferro, petto, Vector3(sx * (0.30 + 0.012 * j), 0.02 - j * 0.052, -0.26), Vector3(PI * 0.5 if j % 2 == 0 else 0.0, 0.0, PI * 0.5), 8)
