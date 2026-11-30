class_name Luoghi
extends RefCounted
## I luoghi del mondo aperto definiti in shared/luoghi.js (`Dati.gioco.LUOGHI`): qui si costruiscono da codice.
## Il terreno (piano), gli ostacoli e lo spazio libero da piante e branchi li decide il server; il client disegna.
## Presi dal genere degli spunti dell'autore (notte fiabesca), niente di copiato:
##   ponte     Passerella delle Lucciole: ponte di legno a schiena d'asino sull'acqua, pali, corde, lanterne;
##   giardino  Giardino della Fonte Lunare: terrazza lastricata, emiciclo di archi coperti d'edera, aiuole di fiori
##             viola, vasca con una colonna di luce azzurra;
##   torre     Torre del Guardiano Muto: torre tonda diroccata fra i pini, una finestra accesa, macerie;
##   cimitero  Campo dei Senza Nome: steccato, cancello con due lumi verdi, lapidi storte, un albero secco;
##   neve      Borgo dell'Aurora: sei case dal tetto carico di neve con le finestre accese, la piazzetta col Lume
##             dell'Aurora, la Torre della Vedetta con la lanterna azzurra, pini innevati, lampioni lungo il sentiero.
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
			"neve": _borgo_neve(n, solidi, l)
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


# ------------------------------------------------------------------ borgo sulla neve
const NEVE := Color(0.86, 0.91, 1.0)
const NEVE_OMBRA := Color(0.62, 0.72, 0.92)
const FINESTRA := Color(1.0, 0.70, 0.32)
const LUME_AURORA := Color(0.35, 0.85, 1.0)


## Quota del terreno in un punto locale del luogo, rispetto al suo piano (per ciò che sta sui pendii).
static func _quota(l: Dictionary, lx: float, lz: float) -> float:
	var c := cos(float(l.rot))
	var sn := sin(float(l.rot))
	return Dati.altezza_terreno(float(l.x) + lx * c + lz * sn, float(l.z) - lx * sn + lz * c) - float(l.piano.y)


static func _neve_mat() -> StandardMaterial3D:
	return Edifici.mat(NEVE, 0.92, 0.0, 0.12)


## Cumulo di neve: una calotta schiacciata.
static func _cumulo(g: Node3D, pos: Vector3, r: float, alto := 0.45) -> void:
	var mi := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = r
	sf.height = r * 2.0
	sf.radial_segments = 10
	sf.rings = 5
	mi.mesh = sf
	mi.material_override = _neve_mat()
	mi.position = pos
	mi.scale = Vector3(1.0, alto / r, 1.0)
	g.add_child(mi)


## Chiazza di luce sulla neve (un disco additivo): la luce delle finestre senza luci vere.
static func _chiazza(g: Node3D, pos: Vector3, r: float, c: Color, forza := 0.3) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(r * 2.0, r * 2.0)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(c.r, c.g, c.b, forza)
	m.albedo_texture = _disco()
	mi.material_override = m
	mi.rotation.x = -PI / 2.0
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)


static var _tex_disco: GradientTexture2D


static func _disco() -> GradientTexture2D:
	if _tex_disco == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		_tex_disco = GradientTexture2D.new()
		_tex_disco.gradient = gr
		_tex_disco.fill = GradientTexture2D.FILL_RADIAL
		_tex_disco.fill_from = Vector2(0.5, 0.5)
		_tex_disco.fill_to = Vector2(1.0, 0.5)
		_tex_disco.width = 64
		_tex_disco.height = 64
	return _tex_disco


## Una casa di tronchi scuri su uno zoccolo di pietra, col tetto ricurvo carico di neve, il camino e le finestre
## accese. Il davanti (la porta) guarda +z. `luci`: il nodo che non si fonde (emissioni e chiazze).
static func _casa_neve(w: float, d: float, seme: int, luci: Node3D, base: Transform3D) -> Node3D:
	var g := Node3D.new()
	var tronchi := Edifici.legno(Color(0.24, 0.16, 0.12))
	var scuro := Edifici.legno(Color(0.14, 0.09, 0.07))
	var pietra := Edifici.pietra(PIETRA_N.darkened(0.1))
	var intonaco := Edifici.intonaco(Color(0.56, 0.52, 0.50))
	var H := 2.7 + 0.3 * float(seme % 2)
	Edifici.scatola(Vector3(w + 0.6, 0.6, d + 0.6), Vector3(0, 0.3, 0), pietra, g)
	Edifici.scatola(Vector3(w, H, d), Vector3(0, 0.6 + H * 0.5, 0), intonaco, g)
	# tronchi orizzontali fino a mezza altezza, montanti agli angoli, trave di gronda
	for k in range(4):
		Edifici.scatola(Vector3(w + 0.16, 0.3, d + 0.16), Vector3(0, 0.78 + k * 0.34, 0), tronchi if k % 2 == 0 else scuro, g)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Edifici.scatola(Vector3(0.34, H, 0.34), Vector3(sx * w * 0.5, 0.6 + H * 0.5, sz * d * 0.5), scuro, g)
	Edifici.scatola(Vector3(w + 0.3, 0.24, d + 0.3), Vector3(0, 0.6 + H - 0.12, 0), scuro, g)
	# il tetto vero che spunta sotto la neve, poi la coltre
	var gronda := Edifici.scatola(Vector3(w + 2.3, 0.16, d + 2.3), Vector3(0, 0.6 + H + 0.06, 0), scuro, g)
	gronda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var t := Edifici.tetto(w, d, 2.5 + 0.4 * float(seme % 3), 1.05, NEVE, 0.4)
	t.material_override = _neve_mat()
	t.position.y = 0.6 + H + 0.12
	g.add_child(t)
	# neve che sporge dalla gronda: quattro cordoli arrotondati
	for sz in [-1.0, 1.0]:
		var c1 := Edifici.cilindro(0.2, 0.2, w + 2.0, Vector3(0, 0.6 + H + 0.2, sz * (d * 0.5 + 1.02)), _neve_mat(), g, 7)
		c1.rotation.z = PI / 2.0
	for sx in [-1.0, 1.0]:
		var c2 := Edifici.cilindro(0.2, 0.2, d + 2.0, Vector3(sx * (w * 0.5 + 1.02), 0.6 + H + 0.2, 0), _neve_mat(), g, 7)
		c2.rotation.x = PI / 2.0
	# ghiaccioli sul davanti
	var ghiaccio := Edifici.mat(Color(0.75, 0.9, 1.0), 0.15, 0.0, 0.5)
	for k in range(int(w)):
		var lung := 0.25 + 0.3 * fposmod(float(k * 7 + seme) * 0.618, 1.0)
		Edifici.cilindro(0.035, 0.0, lung, Vector3(-w * 0.5 + 0.6 + float(k) * (w - 0.6) / w, 0.6 + H + 0.05 - lung * 0.5, d * 0.5 + 1.05), ghiaccio, g, 5)
	# camino di pietra col cappello di neve
	var cx := (w * 0.5 - 1.2) * (1.0 if seme % 2 == 0 else -1.0)
	Edifici.scatola(Vector3(0.8, 2.6, 0.8), Vector3(cx, 0.6 + H + 1.5, -d * 0.18), pietra, g)
	Edifici.scatola(Vector3(1.0, 0.22, 1.0), Vector3(cx, 0.6 + H + 2.9, -d * 0.18), _neve_mat(), g)
	# porta, lanterna accanto, gradino
	Edifici.scatola(Vector3(1.3, 2.0, 0.12), Vector3(0, 0.6 + 1.0, d * 0.5 + 0.07), Edifici.mat(Color(0.20, 0.12, 0.08), 0.7), g)
	Edifici.scatola(Vector3(1.6, 0.14, 0.2), Vector3(0, 0.6 + 2.1, d * 0.5 + 0.1), scuro, g)
	Edifici.scatola(Vector3(1.9, 0.3, 1.0), Vector3(0, 0.15, d * 0.5 + 0.75), pietra, g)
	# finestre accese: due davanti, una per fianco, una dietro
	var vetro := Edifici.mat(FINESTRA, 0.5, 0.0, 3.2)
	var finestre: Array = []
	for sx in [-1.0, 1.0]:
		finestre.append([Vector3(sx * (w * 0.5 - 1.25), 0.6 + H * 0.6, d * 0.5 + 0.05), 0.0])
		finestre.append([Vector3(sx * (w * 0.5 + 0.05), 0.6 + H * 0.6, 0.0), sx * PI / 2.0])
	finestre.append([Vector3(0, 0.6 + H * 0.6, -d * 0.5 - 0.05), PI])
	for f in finestre:
		var pos: Vector3 = f[0]
		var yaw: float = f[1]
		var b := Basis(Vector3.UP, yaw)
		var v := Edifici.scatola(Vector3(1.0, 0.95, 0.06), base * pos, vetro, luci)
		v.basis = base.basis * b
		var tel := Edifici.scatola(Vector3(1.2, 0.09, 0.1), pos + b * Vector3(0, 0.0, 0.02), scuro, g)
		tel.basis = b
		var tel2 := Edifici.scatola(Vector3(0.09, 1.1, 0.1), pos + b * Vector3(0, 0.0, 0.02), scuro, g)
		tel2.basis = b
		var dav := Edifici.scatola(Vector3(1.3, 0.12, 0.3), pos + b * Vector3(0, -0.58, 0.12), _neve_mat(), g)
		dav.basis = b
		# la chiazza calda sulla neve davanti alla finestra
		_chiazza(luci, base * (pos + b * Vector3(0, 0, 1.7)) * Vector3(1, 0, 1) + Vector3(0, base.origin.y + 0.06, 0), 2.1, FINESTRA, 0.32)
	var lan := Edifici.scatola(Vector3(0.24, 0.32, 0.24), base * Vector3(1.05, 0.6 + 1.75, d * 0.5 + 0.3), Edifici.mat(FINESTRA, 0.5, 0.0, 4.0), luci)
	lan.basis = base.basis
	Edifici.scatola(Vector3(0.06, 0.06, 0.4), Vector3(1.05, 0.6 + 1.98, d * 0.5 + 0.2), scuro, g)
	# cumuli contro i muri e una catasta di legna sotto la gronda
	_cumulo(g, Vector3(-w * 0.5 - 0.3, 0.0, d * 0.2), 1.1, 0.5)
	_cumulo(g, Vector3(w * 0.3, 0.0, -d * 0.5 - 0.4), 1.3, 0.55)
	var lato := -1.0 if seme % 2 == 0 else 1.0
	for i in range(3):
		for j in range(3 - i):
			var ceppo := Edifici.cilindro(0.15, 0.15, 1.1, Vector3(lato * (w * 0.5 + 0.55), 0.17 + i * 0.27, -d * 0.2 + (j + i * 0.5) * 0.32), tronchi, g, 6)
			ceppo.rotation.x = PI / 2.0
	Edifici.scatola(Vector3(0.5, 0.12, 1.3), Vector3(lato * (w * 0.5 + 0.55), 0.95, -d * 0.2 + 0.32), _neve_mat(), g)
	return g


## Pino carico di neve: tronco e quattro palchi di rami con la loro coltre.
static func _pino_neve(g: Node3D, pos: Vector3, sc: float, seme: int) -> void:
	var verde := Edifici.mat(Color(0.07, 0.2, 0.16), 0.95)
	var verde2 := Edifici.mat(Color(0.09, 0.26, 0.2), 0.95)
	var tronco := Edifici.legno(Color(0.16, 0.11, 0.09))
	var alto := 6.6 * sc
	Edifici.cilindro(0.12 * sc, 0.3 * sc, alto * 0.5, pos + Vector3(0, alto * 0.25 - 0.3, 0), tronco, g, 6)
	for k in range(4):
		var t := float(k) / 3.0
		var r := lerpf(2.3, 0.75, t) * sc
		var y := lerpf(1.6, 5.3, t) * sc
		var hh := lerpf(2.6, 1.7, t) * sc
		var cono := Edifici.cilindro(0.0, r, hh, pos + Vector3(0, y + hh * 0.5 - 0.6 * sc, 0), verde if (k + seme) % 2 == 0 else verde2, g, 8)
		cono.rotation.y = float(seme) * 0.7 + float(k) * 0.4
		# la neve: un cono più basso e un po' più stretto appoggiato sopra, spostato di lato
		var n2 := Edifici.cilindro(0.0, r * 0.82, hh * 0.72, pos + Vector3(0.08 * sc * sin(float(seme + k)), y + hh * 0.5 - 0.6 * sc + hh * 0.2, 0.08 * sc * cos(float(seme + k))), _neve_mat(), g, 8)
		n2.rotation.y = cono.rotation.y + 0.39


static func _lampione(g: Node3D, luci: Node3D, pos: Vector3, base: Transform3D, verso: float) -> void:
	var scuro := Edifici.legno(Color(0.14, 0.09, 0.07))
	Edifici.cilindro(0.07, 0.1, 3.0, pos + Vector3(0, 1.5, 0), scuro, g, 6)
	var braccio := Edifici.scatola(Vector3(0.9, 0.07, 0.07), pos + Vector3(cos(verso) * 0.35, 2.85, -sin(verso) * 0.35), scuro, g)
	braccio.rotation.y = verso
	Edifici.scatola(Vector3(0.3, 0.1, 0.3), pos + Vector3(0, 3.05, 0), _neve_mat(), g)
	var q := pos + Vector3(cos(verso) * 0.72, 2.5, -sin(verso) * 0.72)
	Edifici.scatola(Vector3(0.3, 0.08, 0.3), q + Vector3(0, 0.26, 0), scuro, g)
	var lume := Edifici.scatola(Vector3(0.26, 0.4, 0.26), base * q, Edifici.mat(FINESTRA, 0.5, 0.0, 4.5), luci)
	lume.basis = base.basis
	_chiazza(luci, base * Vector3(q.x, pos.y + 0.07, q.z), 2.6, FINESTRA, 0.3)


static func _borgo_neve(n: Node3D, s: Node3D, l: Dictionary) -> void:
	var pietra := Edifici.pietra(PIETRA_N)
	var chiara := Edifici.pietra(PIETRA_N.lightened(0.18))
	var scuro := Edifici.legno(Color(0.14, 0.09, 0.07))
	var id := Transform3D.IDENTITY
	# --- le case
	var k := 0
	for c in l.case:
		var y := _quota(l, float(c.x), float(c.z))
		var base := Transform3D(Basis(Vector3.UP, float(c.rot)), Vector3(float(c.x), y, float(c.z)))
		var casa := _casa_neve(float(c.w), float(c.d), k, n, base)
		casa.transform = base
		s.add_child(casa)
		k += 1
	# --- la piazzetta: basamento a gradini e il Lume dell'Aurora (un braciere di pietra con la fiamma azzurra)
	Edifici.cilindro(2.2, 2.4, 0.2, Vector3(0, 0.1, 0), chiara, s, 12)
	Edifici.cilindro(1.25, 1.4, 0.5, Vector3(0, 0.45, 0), pietra, s, 8)
	Edifici.cilindro(0.5, 0.75, 1.5, Vector3(0, 1.45, 0), chiara, s, 8)
	Edifici.cilindro(1.15, 0.55, 0.5, Vector3(0, 2.45, 0), pietra, s, 8)
	Edifici.cilindro(1.0, 1.0, 0.08, Vector3(0, 2.68, 0), Edifici.mat(LUME_AURORA, 0.3, 0.0, 3.5), n, 12)
	Edifici.cilindro(0.0, 0.62, 1.9, Vector3(0, 3.6, 0), _alone(Color(0.3, 0.9, 1.0, 0.7)), n, 8)
	Edifici.cilindro(0.0, 0.34, 2.7, Vector3(0, 3.95, 0), _alone(Color(0.7, 1.0, 1.0, 0.8)), n, 6)
	Edifici.cilindro(0.5, 1.2, 9.0, Vector3(0, 7.0, 0), _alone(Color(0.2, 0.7, 1.0, 0.1)), n, 10)
	_chiazza(n, Vector3(0, 0.08, 0), 8.0, LUME_AURORA, 0.34)
	_luce(n, Vector3(0, 3.4, 0), LUME_AURORA, 3.0, 18.0)
	for a in range(4):
		_cumulo(s, Vector3(sin(a * 1.57 + 0.6) * 2.5, 0.0, cos(a * 1.57 + 0.6) * 2.5), 0.9, 0.35)
	# --- la Torre della Vedetta sulla gobba
	var tq: Dictionary = l.torre
	var ty := _quota(l, float(tq.x), float(tq.z))
	var tp := Vector3(float(tq.x), ty, float(tq.z))
	Edifici.cilindro(3.1, 3.5, 1.0, tp + Vector3(0, 0.2, 0), pietra, s, 10)
	Edifici.cilindro(2.35, 2.75, 9.5, tp + Vector3(0, 5.4, 0), chiara, s, 10)
	for h in [3.2, 6.6]:
		Edifici.cilindro(2.75, 2.75, 0.3, tp + Vector3(0, float(h), 0), pietra, s, 10)
	Edifici.cilindro(3.3, 2.5, 0.7, tp + Vector3(0, 10.4, 0), pietra, s, 10)          # la mensola del ballatoio
	Edifici.cilindro(3.35, 3.35, 0.14, tp + Vector3(0, 10.85, 0), _neve_mat(), s, 10)
	for i in range(10):
		var a := TAU * float(i) / 10.0
		Edifici.scatola(Vector3(0.14, 0.9, 0.14), tp + Vector3(sin(a) * 3.15, 11.3, cos(a) * 3.15), scuro, s)
	var corrimano := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 3.08
	tor.outer_radius = 3.24
	tor.rings = 10
	tor.ring_segments = 4
	corrimano.mesh = tor
	corrimano.material_override = scuro
	corrimano.position = tp + Vector3(0, 11.75, 0)
	s.add_child(corrimano)
	# la stanza della lanterna: sei montanti, vetri accesi d'azzurro, tetto a cono con la neve
	Edifici.cilindro(1.75, 1.75, 2.3, tp + Vector3(0, 12.0, 0), Edifici.mat(LUME_AURORA, 0.4, 0.0, 2.6), n, 6)
	for i in range(6):
		var a2 := TAU * (float(i) + 0.5) / 6.0 + TAU / 12.0
		Edifici.scatola(Vector3(0.3, 2.4, 0.3), tp + Vector3(sin(a2) * 1.72, 12.0, cos(a2) * 1.72), scuro, s).rotation.y = a2
	Edifici.cilindro(2.2, 2.2, 0.2, tp + Vector3(0, 13.25, 0), scuro, s, 10)
	Edifici.cilindro(0.0, 2.55, 3.4, tp + Vector3(0, 15.05, 0), _neve_mat(), s, 10)
	Edifici.cilindro(0.0, 1.3, 2.0, tp + Vector3(0, 16.1, 0), Edifici.mat(NEVE_OMBRA, 0.9), s, 10)
	Edifici.cilindro(0.04, 0.06, 1.6, tp + Vector3(0, 17.4, 0), Edifici.mat(Color(0.7, 0.8, 0.9), 0.3, 0.8), s, 5)
	Edifici.cilindro(0.6, 2.2, 14.0, tp + Vector3(0, 21.0, 0), _alone(Color(0.25, 0.75, 1.0, 0.07)), n, 10)
	_luce(n, tp + Vector3(0, 12.2, 0), LUME_AURORA, 2.6, 22.0)
	# porta e finestrelle accese lungo il fusto (la porta guarda la piazzetta: +z)
	Edifici.scatola(Vector3(1.3, 2.2, 0.3), tp + Vector3(0, 1.75, 2.72), Edifici.mat(Color(0.18, 0.11, 0.08), 0.7), s)
	Edifici.scatola(Vector3(1.8, 0.3, 0.5), tp + Vector3(0, 3.0, 2.7), pietra, s)
	for q in [[0.5, 5.0], [2.4, 7.9], [-1.6, 4.4], [3.7, 5.6]]:
		var a3 := float(q[0])
		var fin := Edifici.scatola(Vector3(0.5, 0.95, 0.1), tp + Vector3(sin(a3) * 2.52, float(q[1]), cos(a3) * 2.52), Edifici.mat(FINESTRA, 0.5, 0.0, 3.4), n)
		fin.rotation.y = a3
	_chiazza(n, tp + Vector3(0, 0.75, 4.2), 2.6, FINESTRA, 0.28)
	# gradini di pietra lungo la salita
	for i in range(7):
		var t := float(i) / 6.0
		var px := lerpf(5.2, 2.0, t)
		var pz := lerpf(-13.5, -20.8, t)
		var g := Edifici.scatola(Vector3(2.2, 0.26, 0.9), Vector3(px, _quota(l, px, pz) + 0.05, pz), chiara if i % 2 == 0 else pietra, s)
		g.rotation.y = 0.42
	# --- il cancello: due pali, la traversa, un tettuccio di neve e due lanterne
	var cz := float(l.cancello.z)
	var cm := float(l.cancello.mezzo)
	var cy := _quota(l, 0.0, cz)
	for lato in [-1.0, 1.0]:
		Edifici.cilindro(0.26, 0.32, 5.0, Vector3(lato * cm, cy + 2.3, cz), scuro, s, 8)
		Edifici.scatola(Vector3(0.9, 0.5, 0.9), Vector3(lato * cm, cy + 0.2, cz), pietra, s)
		_lume(n, Vector3(lato * (cm - 0.55), cy + 3.2, cz + 0.1), FINESTRA, 0.28)
		Edifici.scatola(Vector3(0.06, 0.5, 0.06), Vector3(lato * (cm - 0.55), cy + 3.6, cz + 0.1), scuro, s)
		_cumulo(s, Vector3(lato * (cm + 0.9), cy, cz + 0.3), 1.2, 0.5)
	Edifici.scatola(Vector3(cm * 2.0 + 1.9, 0.34, 0.4), Vector3(0, cy + 4.3, cz), scuro, s)
	Edifici.scatola(Vector3(cm * 2.0 + 0.9, 0.26, 0.3), Vector3(0, cy + 3.75, cz), scuro, s)
	Edifici.scatola(Vector3(cm * 2.0 + 2.6, 0.2, 1.3), Vector3(0, cy + 4.62, cz), Edifici.legno(Color(0.2, 0.13, 0.1)), s)
	Edifici.scatola(Vector3(cm * 2.0 + 2.4, 0.26, 1.15), Vector3(0, cy + 4.84, cz), _neve_mat(), s)
	_chiazza(n, Vector3(0, cy + 0.07, cz + 0.4), 4.0, FINESTRA, 0.3)
	# --- lampioni lungo il sentiero (il braccio guarda il sentiero: verso x = 0 del tratto)
	for q in l.lampioni:
		var lx := float(q[0])
		var lz := float(q[1])
		_lampione(s, n, Vector3(lx, _quota(l, lx, lz), lz), id, 0.0 if lx < 0.0 else PI)
	# --- il banco dell'erborista
	var b: Dictionary = l.banco
	var banco := Edifici.bancarella(Color(0.22, 0.36, 0.52), "erbe")
	banco.position = Vector3(float(b.x), _quota(l, float(b.x), float(b.z)), float(b.z))
	banco.rotation.y = float(b.rot)
	s.add_child(banco)
	var telo_neve := Edifici.scatola(Vector3(4.4, 0.14, 2.2), Vector3(0, 3.05, 0.15), _neve_mat(), banco)
	telo_neve.rotation.x = 0.18
	# --- pini
	var i2 := 0
	for p in l.pini:
		var px2 := float(p.x)
		var pz2 := float(p.z)
		_pino_neve(s, Vector3(px2, _quota(l, px2, pz2), pz2), float(p.s), i2)
		i2 += 1
	# --- un pupazzo di neve, una slitta e qualche cumulo lungo il sentiero
	var pup := Vector3(8.5, 0.0, 22.0)
	for q in [[0.62, 0.5], [0.45, 1.3], [0.3, 1.95]]:
		_cumulo(s, pup + Vector3(0, float(q[1]), 0), float(q[0]), float(q[0]))
	for lato in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.06, 0.06, 0.02), pup + Vector3(lato * 0.1, 2.02, 0.28), Edifici.mat(Color(0.03, 0.03, 0.04), 0.5), s)
		var braccio := Edifici.cilindro(0.02, 0.03, 0.9, pup + Vector3(lato * 0.75, 1.45, 0), scuro, s, 4)
		braccio.rotation.z = lato * -1.1
	Edifici.cilindro(0.0, 0.05, 0.3, pup + Vector3(0, 1.95, 0.4), Edifici.mat(Color(1.0, 0.5, 0.15), 0.6), s, 5).rotation.x = PI / 2.0
	var slitta := Node3D.new()
	slitta.position = Vector3(-7.5, 0.0, 27.5)
	slitta.rotation.y = 0.5
	s.add_child(slitta)
	Edifici.scatola(Vector3(0.9, 0.08, 1.8), Vector3(0, 0.4, 0), scuro, slitta)
	for lato in [-1.0, 1.0]:
		Edifici.scatola(Vector3(0.07, 0.07, 2.1), Vector3(lato * 0.4, 0.08, 0.05), scuro, slitta)
		for z in [-0.6, 0.6]:
			Edifici.scatola(Vector3(0.06, 0.34, 0.06), Vector3(lato * 0.4, 0.24, float(z)), scuro, slitta)
	Edifici.scatola(Vector3(0.7, 0.36, 0.8), Vector3(0, 0.62, -0.3), Edifici.mat(Color(0.3, 0.2, 0.14), 0.8), slitta)
	for q in [[3.6, 30.0, 1.3], [-5.5, 16.0, 1.5], [6.5, 20.5, 1.1], [-8.5, 4.0, 1.2], [9.5, -6.5, 1.4], [-4.5, -22.0, 1.6], [12.0, 6.5, 1.0]]:
		_cumulo(s, Vector3(float(q[0]), _quota(l, float(q[0]), float(q[1])), float(q[1])), float(q[2]), 0.42)
	# due luci calde fra le case (le finestre fanno solo emissione)
	_luce(n, Vector3(-8.0, 2.6, 6.0), FINESTRA, 1.5, 15.0)
	_luce(n, Vector3(8.5, 2.6, -7.0), FINESTRA, 1.5, 15.0)
