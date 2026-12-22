class_name Capi
extends RefCounted
## Le figure proprie dei boss: quello che si aggiunge sopra la ricetta di base (mostri.gd) perché ogni capo si
## riconosca dalla sagoma. Yan ha il cuore di fornace nel petto, le catene e i camini sulla schiena; il Re del Miraggio
## la corona alta, la maschera d'oro, il manto a strisce e i due anelli che gli girano attorno; la Madre delle Canne le
## canne cave che le crescono dalla schiena; Lian la falce di luna dietro il capo e la tiara di petali.
## Tutto è agganciato alle ossa (o ai perni delle figure fluttuanti): segue le animazioni senza conti in più.

const Forme := preload("res://script/forme_armi.gd")
const CHI := ["yan_fornace", "re_miraggio", "madre_canne", "dama_luna", "colui_che_sedeva"]


static func vesti(p: Personaggio, ty: String) -> void:
	match ty:
		"yan_fornace": _yan(p)
		"re_miraggio": _re(p)
		"madre_canne": _madre(p)
		"dama_luna": _lian(p)
		"colui_che_sedeva": _sedeva(p)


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


static func _madre(p: Personaggio) -> void:
	if p.scheletro == null:
		return
	var canna := Forme.opaco(Color(0.36, 0.5, 0.22), 0.6)
	var nodo := Forme.opaco(Color(0.2, 0.3, 0.14), 0.7)
	var voce := Forme.luce(Color(0.6, 1.0, 0.55), 2.6)
	var foglia := Forme.opaco(Color(0.2, 0.46, 0.2), 0.8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var ossa := ["chest", "spine", "hips"]
	for oi in range(ossa.size()):
		var su := _su(p, ossa[oi])
		if su.is_empty():
			continue
		var ba: Node3D = su[0]
		var riposo: Transform3D = su[1]
		var inv := riposo.affine_inverse()
		# la schiena sta poco sopra l'osso; le canne salgono a ventaglio, più alte al centro del dorso
		for k in range(5):
			var lato := (k - 2.0) * 0.075
			var avanti := rng.randf_range(-0.1, 0.1)
			var alta := (0.6 if oi == 1 else 0.44) * rng.randf_range(0.7, 1.15) * (1.0 - absf(k - 2.0) * 0.12)
			var base := riposo.origin + Vector3(lato, 0.16, avanti)
			var dir := Vector3(lato * 1.6, 1.0, (0.25 if oi == 0 else (-0.3 if oi == 2 else 0.0)) + rng.randf_range(-0.12, 0.12)).normalized()
			var g := Node3D.new()
			g.transform = inv * Transform3D(Basis(Quaternion(Vector3.UP, dir)), base)
			ba.add_child(g)
			var r := rng.randf_range(0.032, 0.048)
			Mostri._cil(r * 0.9, r, alta, Vector3(0, alta * 0.5, 0), canna, g, Vector3.ZERO, 7)
			var y := 0.14
			while y < alta - 0.05:
				Mostri._cil(r * 1.15, r * 1.15, 0.016, Vector3(0, y, 0), nodo, g, Vector3.ZERO, 7)
				y += 0.17
			# la bocca della canna: è da lì che canta
			_senza_ombra(Mostri._cil(r * 0.7, r * 0.7, 0.012, Vector3(0, alta + 0.004, 0), voce, g, Vector3.ZERO, 7))
			if k % 2 == 0:
				for j in range(2):
					var f := Mostri._cil(0.0, 0.03, 0.2, Vector3(0.05 * (1 if j == 0 else -1), alta * (0.55 + j * 0.25), 0), foglia, g, Vector3(0, 0, (1.1 if j == 0 else -1.1)), 4)
					f.scale = Vector3(1.0, 1.0, 0.25)
	# una collana di canne corte sotto la gola
	var collo := _su(p, "neck")
	if not collo.is_empty():
		var inv: Transform3D = (collo[1] as Transform3D).affine_inverse()
		for k in range(7):
			var a := -1.2 + k * 0.4
			var g := Node3D.new()
			g.transform = inv * Transform3D(Basis(Quaternion(Vector3.UP, Vector3(sin(a) * 0.5, -1.0, 0.2).normalized())), (collo[1] as Transform3D).origin + Vector3(sin(a) * 0.14, -0.06 - cos(a) * 0.05, 0.02))
			(collo[0] as Node3D).add_child(g)
			Mostri._cil(0.014, 0.016, 0.12 + (k % 3) * 0.03, Vector3(0, 0.07, 0), canna, g, Vector3.ZERO, 6)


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
	Mostri._cil(0.24, 0.3, 0.08, Vector3(0, 0.33, -0.03), oro, petto, Vector3.ZERO, 10)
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
