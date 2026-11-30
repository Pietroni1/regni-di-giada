class_name Luoghi
extends RefCounted
## I luoghi del mondo aperto definiti in shared/luoghi.js (`Dati.gioco.LUOGHI`): qui si costruiscono da codice.
## Il terreno (piano), gli ostacoli e lo spazio libero da piante e branchi li decide il server; il client disegna.
## Presi dal genere degli spunti dell'autore (notte fiabesca), niente di copiato:
##   ponte     Passerella delle Lucciole: ponte di legno a schiena d'asino sull'acqua, pali, corde, lanterne;
##   giardino  Giardino della Fonte Lunare: terrazza lastricata, emiciclo di archi coperti d'edera, aiuole di fiori
##             viola, vasca con una colonna di luce azzurra;
##   torre     Torre del Guardiano Muto: torre tonda diroccata fra i pini, una finestra accesa, macerie;
##   cimitero  Campo dei Senza Nome: steccato, cancello con due lumi verdi, lapidi storte, un albero secco.
## Una sola luce vera per luogo (si spegne da lontano); il resto è emissione.

const PIETRA_N := Color(0.36, 0.36, 0.46)
const LEGNO_N := Color(0.2, 0.14, 0.11)


static func crea(mondo: Node3D) -> void:
	for l in Dati.gioco.get("LUOGHI", []):
		var n := Node3D.new()
		n.name = "Luogo_" + String(l.id)
		var y := float(l.piano.y) if l.has("piano") else 0.0
		n.position = Vector3(float(l.x), y, float(l.z))
		n.rotation.y = float(l.rot)
		mondo.add_child(n)
		var solidi := Node3D.new()           # ciò che si può fondere per materiale
		n.add_child(solidi)
		match String(l.tipo):
			"ponte": _ponte(n, solidi, l)
			"giardino": _giardino(n, solidi, l)
			"torre": _torre(n, solidi, l)
			"cimitero": _cimitero(n, solidi, l)
		Edifici.fondi(solidi, 260.0)


# ------------------------------------------------------------------ mattoni
static func _luce(g: Node3D, pos: Vector3, colore: Color, energia: float, raggio: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = colore
	l.light_energy = energia
	l.omni_range = raggio
	l.distance_fade_enabled = true
	l.distance_fade_begin = 60.0
	l.distance_fade_length = 20.0
	l.position = pos
	g.add_child(l)


## Materiale che fa solo luce (fasci, aloni): additivo, senza ombreggiatura.
static func _alone(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m


## Fiori ed edera: cespi in un MultiMesh con lo shader dei funghi (colore per istanza, alfa 0 = non fa luce).
static func _cespi(g: Node3D, voci: Array) -> void:
	if voci.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = Tenebra.mesh_cespo()
	mm.instance_count = voci.size()
	for i in range(voci.size()):
		mm.set_instance_transform(i, voci[i][0])
		mm.set_instance_color(i, voci[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shader/tenebra_fungo.gdshader")
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)


static func _cespo(pos: Vector3, scala: Vector3, c: Color, luce := 0.0, yaw := 0.0) -> Array:
	return [Transform3D(Basis(Vector3.UP, yaw).scaled(scala), pos), Color(c.r, c.g, c.b, luce)]


static func _lume(g: Node3D, pos: Vector3, c: Color, lato := 0.3) -> void:
	Edifici.scatola(Vector3(lato, lato * 1.3, lato), pos, Edifici.mat(c, 0.6, 0.0, 4.0), g)


# ------------------------------------------------------------------ ponte
static func quota_ponte(p: Dictionary, lx: float) -> float:
	return float(p.y) + float(p.arco) * cos(PI * lx / float(p.lung))


static func _ponte(n: Node3D, s: Node3D, l: Dictionary) -> void:
	var p: Dictionary = l.ponte
	var lung := float(p.lung)
	var larg := float(p.larg)
	var legno := Edifici.legno(LEGNO_N)
	var scuro := Edifici.legno(LEGNO_N.darkened(0.35))
	# tavole
	var passo := 0.5
	var k := 0
	var x := -lung * 0.5 + passo * 0.5
	while x < lung * 0.5:
		var t := Edifici.scatola(Vector3(passo - 0.05, 0.09, larg + (0.12 if k % 3 == 0 else 0.0)), Vector3(x, quota_ponte(p, x) - 0.05, 0), legno if k % 2 == 0 else scuro, s)
		t.rotation.z = float(p.arco) * PI / lung * sin(PI * x / lung) * -1.0
		t.rotation.y = 0.03 * sin(float(k) * 1.7)
		x += passo
		k += 1
	# travi sotto e pali ai lati, con la corda
	for lato in [-1.0, 1.0]:
		Edifici.scatola(Vector3(lung, 0.16, 0.2), Vector3(0, float(p.y) - 0.1, lato * (larg * 0.5 - 0.35)), scuro, s)
		var prima := Vector3.ZERO
		var i := 0
		var px := -lung * 0.5 + 0.4
		while px <= lung * 0.5 - 0.3:
			var yq := quota_ponte(p, px)
			var alto := 1.25 + 0.18 * sin(float(i) * 2.3 + lato)
			var palo := Edifici.cilindro(0.11, 0.15, alto + 1.6, Vector3(px, yq + alto * 0.5 - 0.8, lato * (larg * 0.5 + 0.08)), scuro, s, 7)
			palo.rotation.z = 0.05 * sin(float(i) * 3.1)
			var cima := Vector3(px, yq + 0.95, lato * (larg * 0.5 + 0.08))
			if i > 0:
				var corda := Edifici.scatola(Vector3(prima.distance_to(cima), 0.045, 0.045), (prima + cima) * 0.5 - Vector3(0, 0.07, 0), scuro, s)
				corda.rotation.z = atan2(cima.y - prima.y, cima.x - prima.x)
			prima = cima
			i += 1
			px += 3.05
	# quattro lanterne alle estremità e una luce calda in mezzo
	for sx in [-1.0, 1.0]:
		for lato in [-1.0, 1.0]:
			var q := Vector3(sx * (lung * 0.5 - 0.4), quota_ponte(p, sx * (lung * 0.5 - 0.4)) + 1.55, lato * (larg * 0.5 + 0.08))
			_lume(n, q, Color(1.0, 0.7, 0.3), 0.26)
	_luce(n, Vector3(0, float(p.y) + 2.2, 0), Color(1.0, 0.7, 0.35), 1.6, 12.0)


# ------------------------------------------------------------------ giardino
static func _giardino(n: Node3D, s: Node3D, _l: Dictionary) -> void:
	var pietra := Edifici.pietra(PIETRA_N)
	var chiara := Edifici.pietra(PIETRA_N.lightened(0.2))
	Edifici.piazzale(15.2, Vector3.ZERO, s)
	# tre gradini bassi a ventaglio verso la vasca
	for g in range(3):
		Edifici.cilindro(5.6 - g * 1.0, 5.75 - g * 1.0, 0.12, Vector3(0, 0.1 + g * 0.12, 0), chiara if g % 2 == 0 else pietra, s, 28)
	# la vasca: bordo, acqua accesa, colonna di luce
	Edifici.cilindro(2.45, 2.6, 0.62, Vector3(0, 0.7, 0), pietra, s, 20)
	Edifici.cilindro(2.05, 2.05, 0.06, Vector3(0, 1.0, 0), Edifici.mat(Color(0.25, 0.6, 1.0), 0.2, 0.0, 2.6), n, 20)
	Edifici.cilindro(0.5, 0.75, 0.9, Vector3(0, 1.3, 0), chiara, s, 10)
	Edifici.cilindro(0.95, 0.5, 0.22, Vector3(0, 1.85, 0), chiara, s, 12)
	Edifici.cilindro(0.3, 0.75, 8.5, Vector3(0, 6.1, 0), _alone(Color(0.3, 0.55, 1.0, 0.55)), n, 12)
	Edifici.cilindro(0.75, 1.5, 6.0, Vector3(0, 4.9, 0), _alone(Color(0.2, 0.4, 1.0, 0.16)), n, 12)
	_luce(n, Vector3(0, 2.6, 0), Color(0.4, 0.65, 1.0), 3.2, 17.0)
	# l'emiciclo: sei pilastri e cinque archi, con l'edera sopra e un lume caldo su ogni pilastro
	var cespi: Array = []
	var edera := Color(0.12, 0.42, 0.16)
	var angoli := [-60.0, -36.0, -12.0, 12.0, 36.0, 60.0]
	var prima := Vector3.ZERO
	for i in range(angoli.size()):
		var a := deg_to_rad(float(angoli[i]))
		var c := Vector3(sin(a) * 12.5, 0, -cos(a) * 12.5)
		var pil := Edifici.scatola(Vector3(1.25, 4.4, 1.25), c + Vector3(0, 2.2, 0), pietra, s)
		pil.rotation.y = -a
		Edifici.scatola(Vector3(1.55, 0.3, 1.55), c + Vector3(0, 0.15, 0), chiara, s).rotation.y = -a
		Edifici.scatola(Vector3(1.5, 0.28, 1.5), c + Vector3(0, 4.3, 0), chiara, s).rotation.y = -a
		_lume(n, c + Vector3(-sin(a) * 0.75, 2.7, cos(a) * 0.75), Color(1.0, 0.62, 0.28), 0.24)
		cespi.append(_cespo(c + Vector3(0, 4.45, 0), Vector3(1.5, 1.1, 1.5), edera, 0.0, a))
		if i > 0:
			var mezzo := (prima + c) * 0.5
			var dir := c - prima
			var yaw := atan2(-dir.z, dir.x)
			# l'arco: architrave e due conci inclinati che lo arrotondano
			Edifici.scatola(Vector3(dir.length(), 0.75, 0.95), mezzo + Vector3(0, 4.85, 0), pietra, s).rotation.y = yaw
			for lato in [-1.0, 1.0]:
				var conc := Edifici.scatola(Vector3(1.5, 0.5, 0.9), mezzo + dir.normalized() * lato * (dir.length() * 0.5 - 1.15) + Vector3(0, 4.1, 0), pietra, s)
				conc.rotation.y = yaw
				conc.rotation.z = lato * -0.7
			# edera che ricade dall'architrave
			for k in range(4):
				var q := prima.lerp(c, 0.15 + 0.23 * k)
				cespi.append(_cespo(q + Vector3(0, 5.2 - 0.25 * (k % 2), 0), Vector3(1.9, 1.2 + 0.5 * (k % 2), 1.3), edera.lightened(0.06 * (k % 3)), 0.0, float(k)))
		prima = c
	# quattro aiuole di fiori viola e rosa con il cordolo di pietra
	var fiori: Array[Color] = [Color(0.62, 0.36, 1.0), Color(1.0, 0.42, 0.78), Color(0.5, 0.5, 1.0), Color(0.75, 0.4, 1.0)]
	var posti := [Vector3(-6.5, 0, 5), Vector3(6.5, 0, 5), Vector3(-8, 0, -3.5), Vector3(8, 0, -3.5)]
	for i in range(posti.size()):
		Edifici.cilindro(1.85, 1.95, 0.42, posti[i] + Vector3(0, 0.21, 0), chiara, s, 14)
		cespi.append(_cespo(posti[i] + Vector3(0, 0.35, 0), Vector3(1.75, 1.5, 1.75), fiori[i], 0.0, float(i) * 1.3))
		cespi.append(_cespo(posti[i] + Vector3(0.5, 0.5, -0.3), Vector3(0.9, 1.2, 0.9), fiori[(i + 1) % 4], 0.0, float(i)))
	# due lanterne di pietra all'ingresso
	for lato in [-1.0, 1.0]:
		var lan := Edifici.lanterna(false)
		lan.position = Vector3(lato * 4.5, 0, 13.0)
		n.add_child(lan)
	_cespi(n, cespi)


# ------------------------------------------------------------------ torre
static func _torre(n: Node3D, s: Node3D, _l: Dictionary) -> void:
	var pietra := Edifici.pietra(PIETRA_N.darkened(0.08))
	var chiara := Edifici.pietra(PIETRA_N.lightened(0.12))
	var conci := 14
	var r := 3.0
	var cespi: Array = []
	for i in range(conci):
		var a := TAU * float(i) / conci
		# il profilo diroccato: alto sul retro, sbrecciato davanti (la porta sta a i = 0)
		var alto := 5.2 + 5.0 * (0.5 - 0.5 * cos(a)) + 1.4 * sin(float(i) * 2.7)
		var c := Vector3(sin(a) * r, 0, cos(a) * r)
		var largo := TAU * r / conci + 0.12
		if i == 0:
			# la porta: due stipiti e l'architrave
			for lato in [-1.0, 1.0]:
				Edifici.scatola(Vector3(0.32, 2.6, 0.95), c + Vector3(lato * (largo * 0.5 - 0.16), 1.3, 0), pietra, s)
			Edifici.scatola(Vector3(largo, alto - 2.6, 0.95), c + Vector3(0, 2.6 + (alto - 2.6) * 0.5, 0), pietra, s)
			Edifici.scatola(Vector3(largo + 0.3, 0.3, 1.15), c + Vector3(0, 2.7, 0), chiara, s)
		else:
			var m := Edifici.scatola(Vector3(largo, alto, 0.95), c + Vector3(0, alto * 0.5, 0), pietra if i % 3 != 0 else chiara, s)
			m.rotation.y = a
			# un concio rotto in cima a qualche segmento
			if i % 2 == 0:
				var rot := Edifici.scatola(Vector3(largo * 0.55, 0.7, 0.9), c + Vector3(0, alto + 0.3, 0), pietra, s)
				rot.rotation.y = a + 0.2
				rot.rotation.z = 0.12
		if i in [4, 9]:
			# feritoie: una accesa, calda, in alto sul retro
			var fuori := Vector3(sin(a), 0, cos(a))
			Edifici.scatola(Vector3(0.5, 1.1, 0.12), c + fuori * 0.48 + Vector3(0, 4.6, 0), Edifici.mat(Color(1.0, 0.6, 0.22), 0.6, 0.0, 4.5) if i == 9 else Edifici.mat(Color(0.02, 0.02, 0.03), 1.0), n).rotation.y = a
		if i % 3 == 1:
			var f2 := Vector3(sin(a), 0, cos(a))
			cespi.append(_cespo(c + f2 * 0.4 + Vector3(0, 0.2 + 1.3 * (i % 2), 0), Vector3(1.3, 2.6, 0.7), Color(0.12, 0.4, 0.16), 0.0, a))
	# cornice a metà altezza, macerie attorno
	var cornice := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = r + 0.3
	tor.outer_radius = r + 0.75
	tor.rings = 20
	tor.ring_segments = 4
	cornice.mesh = tor
	cornice.material_override = chiara
	cornice.position = Vector3(0, 3.6, 0)
	cornice.scale = Vector3(1, 0.5, 1)
	s.add_child(cornice)
	for q in [[Vector3(4.6, 0.45, 2.2), 1.4, 0.4], [Vector3(-4.2, 0.4, 3.4), 1.2, 1.1], [Vector3(2.0, 0.35, 5.2), 1.0, 2.0]]:
		var b := Edifici.scatola(Vector3(float(q[1]), 0.85, float(q[1]) * 0.8), q[0], pietra, s)
		b.rotation = Vector3(0.18, float(q[2]), 0.12)
	_luce(n, Vector3(0, 4.2, 0), Color(1.0, 0.62, 0.3), 2.0, 13.0)
	_cespi(n, cespi)


# ------------------------------------------------------------------ cimitero
static func _cimitero(n: Node3D, s: Node3D, l: Dictionary) -> void:
	var pietra := Edifici.pietra(PIETRA_N.lightened(0.05))
	var legno := Edifici.legno(LEGNO_N.darkened(0.2))
	# steccato: pali storti e due correnti, dove il server ha messo gli ostacoli (il varco è il cancello)
	var pali: Array = []
	for u in l.urti:
		var p := Vector2(float(u.x), float(u.z))
		if absf(p.length() - 10.5) < 0.3:
			pali.append(p)
	for i in range(pali.size()):
		var p: Vector2 = pali[i]
		var palo := Edifici.cilindro(0.07, 0.1, 1.55 + 0.25 * sin(float(i) * 2.1), Vector3(p.x, 0.75, p.y), legno, s, 6)
		palo.rotation = Vector3(0.07 * sin(float(i) * 1.3), 0, 0.07 * cos(float(i) * 1.9))
		var q: Vector2 = pali[(i + 1) % pali.size()]
		if p.distance_to(q) < 3.0:
			for h in [0.55, 1.1]:
				var corr := Edifici.scatola(Vector3(p.distance_to(q), 0.07, 0.05), Vector3((p.x + q.x) * 0.5, h, (p.y + q.y) * 0.5), legno, s)
				corr.rotation.y = atan2(-(q.y - p.y), q.x - p.x)
	# il cancello: due pilastri di pietra con un lume verde ciascuno (il varco guarda −z locale)
	for lato in [-1.0, 1.0]:
		var c := Vector3(lato * 2.3, 0, -10.4)
		Edifici.scatola(Vector3(0.9, 2.5, 0.9), c + Vector3(0, 1.25, 0), pietra, s)
		Edifici.cilindro(0.0, 0.7, 0.55, c + Vector3(0, 2.78, 0), pietra, s, 4).rotation.y = PI / 4.0
		_lume(n, c + Vector3(0, 2.05, -0.5), Color(0.35, 1.0, 0.5), 0.26)
	# lapidi storte
	var k := 0
	for u in l.urti:
		if absf(float(u.r) - 0.5) > 0.01:
			continue
		var c := Vector3(float(u.x), 0, float(u.z))
		var alta := 0.9 + 0.35 * fposmod(float(k) * 0.618, 1.0)
		var lap := Node3D.new()
		lap.position = c
		lap.rotation = Vector3(0.1 * sin(float(k) * 2.3), 0.3 * sin(float(k) * 1.1), 0.12 * cos(float(k) * 1.7))
		s.add_child(lap)
		Edifici.scatola(Vector3(0.7, alta, 0.2), Vector3(0, alta * 0.5, 0), pietra, lap)
		if k % 3 != 2:
			var tondo := Edifici.cilindro(0.35, 0.35, 0.2, Vector3(0, alta, 0), pietra, lap, 12)
			tondo.rotation.x = PI / 2.0
		else:
			# una croce di pietra
			Edifici.scatola(Vector3(0.22, 0.6, 0.2), Vector3(0, alta + 0.3, 0), pietra, lap)
			Edifici.scatola(Vector3(0.75, 0.2, 0.2), Vector3(0, alta + 0.25, 0), pietra, lap)
		Edifici.scatola(Vector3(0.9, 0.12, 1.7), Vector3(0, 0.06, 0.95), Edifici.mat(Color(0.12, 0.1, 0.12), 1.0), lap)       # la terra smossa
		k += 1
	# l'albero secco al centro
	Edifici.cilindro(0.3, 0.55, 3.4, Vector3(0, 1.7, 0), legno, s, 8)
	for r in [[0.9, 0.5, 2.6], [-0.8, 2.4, 2.2], [0.6, 4.1, 2.0], [-0.5, 5.5, 1.5]]:
		var ramo := Edifici.cilindro(0.04, 0.16, float(r[2]), Vector3(0, 3.4, 0), legno, s, 6)
		ramo.rotation = Vector3(0, float(r[1]), float(r[0]))
		ramo.position += Basis.from_euler(ramo.rotation) * Vector3(0, float(r[2]) * 0.45, 0)
	# fuochi fatui e la luce verde
	for q in [Vector3(-3.5, 1.2, -2), Vector3(4, 1.6, 3), Vector3(-1, 2.2, 5)]:
		var f := MeshInstance3D.new()
		var sf := SphereMesh.new()
		sf.radius = 0.16
		sf.height = 0.32
		f.mesh = sf
		f.material_override = Edifici.mat(Color(0.4, 1.0, 0.6), 0.5, 0.0, 5.0)
		f.position = q
		n.add_child(f)
	_luce(n, Vector3(0, 2.4, 0), Color(0.4, 1.0, 0.6), 2.0, 15.0)
