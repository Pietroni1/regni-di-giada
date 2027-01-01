class_name LagoSacro
extends Node3D
## Il Lago del Cielo Capovolto (shared/mappe.js, `terreno.forma: 'lago'`): lo specchio d'acqua che riflette il cielo com'è (specchio.gdshader),
## l'isola del santuario col grande albero, la sala e la campana, i portali rossi lungo le passerelle, le ninfee, i loti e le lanterne che galleggiano,
## le cascate che scendono dalle pareti, le isole sospese a testa in giù, le mani di pietra che escono dall'acqua.
## Le cose ferme stanno nel nodo «Santuario» (fuso per materiale da TerraLontana); questo nodo tiene l'acqua, le passa a ogni istante il cielo di adesso
## (Tenebra.copia_cielo) e culla le isole.

const ROSSO := Color(0.72, 0.13, 0.09)
const ROSA := Color(0.72, 0.52, 0.44)

var _specchio: ShaderMaterial
var _conta := 0.0
var _t := 0.0
var _isole: Array = []          # [nodo, quota, fase]


static func crea(t: TerraLontana) -> void:
	var l := LagoSacro.new()
	l.name = "Lago"
	t.add_child(l)
	l._costruisci(t)


func _process(dt: float) -> void:
	_t += dt
	for i in _isole:
		(i[0] as Node3D).position.y = float(i[1]) + sin(_t * 0.23 + float(i[2])) * 0.7
		(i[0] as Node3D).rotation.z = sin(_t * 0.17 + float(i[2]) * 1.7) * 0.012
	if _specchio == null:
		return
	if Tenebra.volta != null:
		_specchio.set_shader_parameter("lampo", Tenebra.volta.get_shader_parameter("lampo"))
	_conta -= dt
	if _conta > 0.0:
		return
	_conta = 0.12
	Tenebra.copia_cielo(_specchio)
	_specchio.set_shader_parameter("intero", 1.0 if Impostazioni.qualita >= 1 else 0.0)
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
		"pietra": Edifici.pietra(Color(0.285, 0.268, 0.230)),
		"scura": Edifici.pietra(Color(0.195, 0.188, 0.168)),
		"lacca": Edifici.legno(ROSSO),
		"nero": Edifici.mat(Color(0.08, 0.07, 0.08), 0.6),
		"oro": Edifici.mat(Color(0.8, 0.62, 0.26), 0.4, 0.7),
		"corteccia": Edifici.legno(Color(0.32, 0.25, 0.22)),
		"corda": Edifici.mat(Color(0.78, 0.7, 0.5), 0.9),
		"carta": Edifici.mat(Color(0.95, 0.94, 0.9), 0.9),
		"lume": Edifici.lume(Color(1.0, 0.68, 0.34), 1.9, 0.25),       # (più forti diventavano bianche: la passata del Lago ha i lumi freddi)
		"lume_rosa": Edifici.lume(Color(1.0, 0.52, 0.26), 1.8, 0.2),
		"muschio": Edifici.mat(Color(0.2, 0.36, 0.18), 0.95),
	}
	var tetto := t._tema("tetto", Color(0.17, 0.23, 0.29))
	_isola(t, s, v, M, rng, tetto)
	_passerelle(t, s, v, M, rng, acqua)
	_ninfee(t, s, rng, acqua, R)
	_cascate(t, v, acqua)
	_isole_sospese(t, v)
	_mani(t, s, v, M, acqua)
	_specchio.set_shader_parameter("sagome", _sagome(t))
	_specchio.set_shader_parameter("anello", Vector4(t.origine.x + Arrivi.ANELLO.x, acqua, t.origine.z + Arrivi.ANELLO.y, Arrivi.ANELLO.z))
	# (niente banco di nebbia grande quanto il lago: visto di taglio per trecento metri sbiancava tutto. Ci pensano i
	# banchi bassi di Tenebra, BANCHI_MAPPE.)


# ------------------------------------------------------------------ l'isola del santuario
## Uno dei due leoni che guardano chi arriva (scolpiti: statue.glb): la sfera sotto la zampa dell'uno, il cucciolo sotto quella dell'altro.
func _leone(g: Node3D, M: Dictionary, specchiato: bool) -> void:
	Edifici.scatola(Vector3(2.0, 0.5, 2.7), Vector3(0, 0.25, 0), M.scura, g)
	Edifici.scatola(Vector3(1.7, 0.9, 2.4), Vector3(0, 0.95, 0), M.pietra, g)
	Edifici.scatola(Vector3(1.95, 0.18, 2.6), Vector3(0, 1.48, 0), M.scura, g)
	var marmo := {"colore": Color(0.50, 0.50, 0.49), "altro": Color(0.80, 0.60, 0.24), "altro_luce": Color(1.0, 0.76, 0.42), "forza_luce": 0.9, "muschio": 0.6, "colature": 0.7, "crepe": 0.4}
	Statue.crea("leone_cucciolo" if specchiato else "leone_sfera", marmo, g, Vector3(0, 1.57, 0.05), PI)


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
	# --- il grande albero (scolpito: tronco_sacro in rupi.glb): fusti attorcigliati, radici che camminano, un cavo che di notte fa luce, la corda dei voti
	# e la chioma in fiore, fatta di vere fronde di ciliegio in punta a ogni ramo
	var ab := _gruppo(s, _q(t, 0, 9))
	var scorza := {"colore": Color(0.40, 0.29, 0.24), "altro": Color(0.10, 0.06, 0.05), "altro_metallo": 0.0, "altro_luce": Color(1.0, 0.45, 0.25), "forza_luce": 0.10,
		"muschio": 0.55, "colature": 0.35, "crepe": 0.0}
	Rupi.una("tronco_sacro", Statue.materia(scorza), ab)
	TerraLontana._carica_forme()
	var chioma := ShaderMaterial.new()
	chioma.shader = preload("res://shader/chioma.gdshader")
	chioma.set_shader_parameter("tinta_notte", Color(1.0, 0.72, 0.90))
	chioma.set_shader_parameter("forza_notte", 0.22)
	chioma.set_shader_parameter("luce_notte", 0.30)
	var fronde: Array = []
	for cima in t.def.rupi.get("chioma", []):
		for j in range(2):
			var g := float(cima[3]) * rng.randf_range(1.0, 1.35) * (1.0 if j == 0 else 0.8)
			var o := Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-0.7, 0.9), rng.randf_range(-1.6, 1.6)) * (0.3 if j == 0 else 1.0)
			var tinta: Color = [Color(1, 1, 1), Color(1.06, 0.92, 1.0), Color(0.98, 0.84, 0.94), Color(1.04, 1.0, 1.02)][rng.randi() % 4]
			var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.22, 0.22))
			fronde.append([Transform3D(b.scaled(Vector3(g, g * 1.1, g)), ab.position + Vector3(float(cima[0]), float(cima[1]), float(cima[2])) + o - Vector3(0, 3.5 * g, 0)), tinta])
	Mondo.sciame(v, TerraLontana._forme.get("ciliegio_chioma"), chioma, fronde, true, 420.0)
	# la corda dei voti, tesa sopra il cavo, con le strisce di carta
	for k in range(2):
		var corda := MeshInstance3D.new()
		var giro := TorusMesh.new()
		giro.inner_radius = 2.12
		giro.outer_radius = 2.46
		giro.rings = 40
		giro.ring_segments = 8
		corda.mesh = giro
		corda.material_override = M.corda
		corda.position = Vector3(0.28, 4.95 + k * 0.17, -0.11)
		corda.rotation = Vector3(0.05 * (1 - 2 * k), 0, 0.04)
		ab.add_child(corda)
	for k in range(11):
		var a := TAU * k / 11.0
		Scenografia._senza_ombra(Edifici.scatola(Vector3(0.30, 0.95, 0.03), Vector3(0.28 + sin(a) * 2.46, 4.36, -0.11 + cos(a) * 2.46), M.carta, ab)).rotation.y = a
	for k in range(4):
		Luoghi._petali(v, ab.position + Vector3(rng.randf_range(-7, 7), 10.5, rng.randf_range(-7, 7)), ROSA)
	Luoghi._luce_notte(v, ab.position + Vector3(0, 7.4, 0), Color(1.0, 0.84, 0.70), 2.6, 26.0)
	# nel cavo, una lanternina appesa
	Scenografia._senza_ombra(Edifici.cilindro(0.17, 0.15, 0.34, Vector3(0.35, 2.75, -1.55), M.lume, ab, 8))
	Edifici.cilindro(0.20, 0.20, 0.05, Vector3(0.35, 2.94, -1.55), M.nero, ab, 8)
	Edifici.cilindro(0.18, 0.18, 0.05, Vector3(0.35, 2.56, -1.55), M.nero, ab, 8)
	Edifici.cilindro(0.012, 0.012, 1.0, Vector3(0.35, 3.45, -1.55), M.corda, ab, 4)
	Luoghi._luce_notte(v, ab.position + Vector3(0.35, 2.7, -2.3), Color(1.0, 0.82, 0.62), 1.7, 8.0)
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
		lan.rotation = Vector3(0.035 * sin(k * 5.1), a, 0.035 * cos(k * 3.7))
		s.add_child(lan)


# ------------------------------------------------------------------ passerelle: portali rossi, lanterne, cordoli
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
					# sono lì da sempre: ognuno ha ceduto a modo suo, e qualcuno è scivolato verso l'acqua (il caso suo: quello di `rng` sposterebbe tutto il resto)
					var ceduto := absf(sin(q.x * 12.9898 + q.y * 78.233)) * 43758.5453
					ceduto -= floorf(ceduto)
					cb.scale = Vector3(1.0 + 0.35 * ceduto, 0.72 + 0.55 * fmod(ceduto * 7.3, 1.0), 0.62 + 0.42 * fmod(ceduto * 3.7, 1.0))
					cb.rotation += Vector3((fmod(ceduto * 5.1, 1.0) - 0.5) * 0.10, (fmod(ceduto * 11.0, 1.0) - 0.5) * 0.16, sx * (0.30 if ceduto > 0.84 else 0.04 * ceduto))
					if ceduto > 0.84:
						cb.position += Vector3(lato.x, 0.0, lato.y) * sx * 0.28 - Vector3(0, 0.10, 0)
			if principale and i % 4 == 1:
				# fino all'anello di luna niente portali, sennò dall'arrivo non lo si vedrebbe: boccioli accesi ai due lati; dopo, i portali fino all'isola
				if c.y > Arrivi.ANELLO.y + 9.0:
					Arrivi.portale(s, Vector3(c.x, y - 0.1, c.y), yaw)
				elif absf(c.y - Arrivi.ANELLO.y) > 4.0:
					for sx in [-1.0, 1.0]:
						Arrivi.bocciolo(s, Vector3(c.x + sx * 4.5, acqua - 0.45, c.y), c.y + sx, 2.2 if sx > 0.0 else 0.0)
			elif i % 5 == 2:
				var sx := -1.0 if (i / 5) % 2 == 0 else 1.0
				var q: Vector2 = c + lato * sx * 3.6
				var lan := Edifici.lanterna(false)
				lan.position = Vector3(q.x, y - 0.3, q.y)
				lan.rotation = Vector3(0.06 * sin(q.y * 1.7), yaw, 0.06 * cos(q.x * 2.3 + q.y))
				s.add_child(lan)
				if i % 10 == 2:
					Luoghi._luce_notte(v, Vector3(q.x, y + 1.5, q.y), Color(1.0, 0.78, 0.5), 2.0, 12.0)
			d += 3.2
			i += 1
		if not principale:
			# un portale a ogni capo delle passerelle minori
			var c0 := a + dir * 5.0
			Arrivi.portale(s, Vector3(c0.x, acqua + 0.05, c0.y), yaw, 0.86)
		k += 1


# ------------------------------------------------------------------ ninfee, loti e lanterne che galleggiano
## Una foglia di ninfea: tonda, col taglio, le vene che partono dal gambo e l'orlo appena rialzato.
static func _foglia() -> ArrayMesh:
	var vert := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()          # lo dice ad antico_loto.gdshader: -1 foglia, e quanto si è verso l'orlo
	var ind := PackedInt32Array()
	const LATI := 26
	const GIRI := [0.0, 0.45, 0.88, 1.0]
	for j in range(GIRI.size()):
		for i in range(LATI + 1):
			var a := 0.16 + (TAU - 0.32) * i / LATI
			var r: float = GIRI[j] * 0.42 * (1.0 + 0.03 * sin(a * 5.0))
			var su: float = [0.0, 0.004, 0.006, 0.045 + 0.02 * sin(a * 7.0)][j]
			vert.append(Vector3(sin(a) * r, su, cos(a) * r))
			var vena := 1.0 if i % 3 == 0 else 0.84
			var c := Color(0.95, 1.0, 0.72).lerp(Color(0.72, 0.86, 0.62), GIRI[j]) * vena
			if j == 3:
				c = Color(1.9, 1.0, 0.62) if i % 5 != 2 else Color(0.5, 0.36, 0.3)          # l'orlo secco, color ruggine, mangiato qua e là
			col.append(Color(c.r, c.g, c.b, 0.0))
			uv.append(Vector2(-1.0, GIRI[j]))
	for j in range(GIRI.size() - 1):
		for i in range(LATI):
			var a := j * (LATI + 1) + i
			ind.append_array([a, a + LATI + 1, a + 1, a + 1, a + LATI + 1, a + LATI + 2])
	return _pelle(vert, col, ind, uv)


## Un fiore di loto aperto: tre giri di petali a cucchiaio, chiari alla base e rosa in punta, col cuore d'oro. Largo circa un metro.
static func _loto() -> ArrayMesh:
	var vert := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()          # di traverso al petalo, e lungo; il cuore ha x = 2
	var ind := PackedInt32Array()
	var g := 0
	for giro in [[9, 0.54, 1.20, 0.125], [8, 0.48, 0.86, 0.120], [6, 0.38, 0.48, 0.095]]:          # quanti, lunghi, quanto sono coricati, mezza larghezza
		for k in range(int(giro[0])):
			var a := TAU * (k + 0.5 * (g % 2)) / float(giro[0]) + 0.13 * sin(k * 2.7 + g)
			var fuori := Vector3(sin(a), 0, cos(a))
			var lato := Vector3(fuori.z, 0, -fuori.x)
			var p := fuori * 0.05 + Vector3(0, 0.05 + 0.02 * g, 0)
			var base := vert.size()
			for j in range(6):
				var t := j / 5.0
				var piega: float = giro[2] * (1.12 - 0.62 * t)                                # la spina torna su verso la punta
				var avanti := fuori * sin(piega) + Vector3.UP * cos(piega)
				var dentro := fuori * -cos(piega) + Vector3.UP * sin(piega)
				if j > 0:
					p += avanti * float(giro[1]) / 5.0
				var w: float = giro[3] * pow(sin(PI * clampf(0.10 + t * 0.90, 0.0, 1.0)), 0.7) * (1.0 if j < 5 else 0.0)
				for i in range(3):
					var u := i - 1.0
					vert.append(p + lato * u * w + dentro * absf(u) * w * 0.55)
					var c := Color(0.62, 0.55, 0.43).lerp(Color(0.42, 0.050, 0.045), smoothstep(0.35, 1.0, t))          # osso, con la punta rossa
					col.append(Color(c.r, c.g, c.b, 1.0 - 0.85 * t))
					uv.append(Vector2(i * 0.5, t))
			for j in range(5):
				for i in range(2):
					var q := base + j * 3 + i
					ind.append_array([q, q + 3, q + 1, q + 1, q + 3, q + 4])
		g += 1
	# il cuore
	var cuore := vert.size()
	vert.append(Vector3(0, 0.17, 0))
	col.append(Color(0.52, 0.34, 0.09, 1.0))
	uv.append(Vector2(2.0, 0.0))
	for i in range(9):
		var a := TAU * i / 9.0
		vert.append(Vector3(sin(a) * 0.075, 0.15, cos(a) * 0.075))
		col.append(Color(0.34, 0.19, 0.05, 1.0))
		uv.append(Vector2(2.0, 1.0))
	for i in range(9):
		ind.append_array([cuore, cuore + 1 + i, cuore + 1 + (i + 1) % 9])
	return _pelle(vert, col, ind, uv)


static func _pelle(vert: PackedVector3Array, col: PackedColorArray, ind: PackedInt32Array, uv: PackedVector2Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(vert.size()):
		st.set_color(col[i])
		st.set_uv(uv[i])
		st.add_vertex(vert[i])
	for i in ind:
		st.add_index(i)
	st.generate_normals()
	return st.commit()


## Il telaio di una lanterna galleggiante: la zattera, quattro stecche e le cornici (la carta è a parte: di notte si accende).
static func _telaio() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pezzi: Array = [[Vector3(0.50, 0.055, 0.50), Vector3(0, 0.02, 0)], [Vector3(0.36, 0.025, 0.36), Vector3(0, 0.06, 0)]]
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			pezzi.append([Vector3(0.032, 0.42, 0.032), Vector3(sx * 0.165, 0.27, sz * 0.165)])
	for y in [0.10, 0.47]:
		for sx in [-1.0, 1.0]:
			pezzi.append([Vector3(0.036, 0.036, 0.40), Vector3(sx * 0.165, y, 0)])
			pezzi.append([Vector3(0.40, 0.036, 0.036), Vector3(0, y, sx * 0.165)])
	for q in pezzi:
		var b := BoxMesh.new()
		b.size = q[0]
		st.append_from(b, 0, Transform3D(Basis.IDENTITY, q[1]))
	return st.commit()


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
					Color(0.060, 0.088, 0.036).lerp(Color(0.140, 0.145, 0.052), rng.randf())])
			if loti and j % 3 == 0:
				var col: Color = [Color(0.86, 0.76, 0.64), Color(0.72, 0.67, 0.58), Color(0.84, 0.54, 0.42)][rng.randi() % 3]
				fiori.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.55, 1.0)), pos + Vector3(0, 0.02, 0)), col])
		if fatti % 4 == 1:
			# una lanterna di carta che galleggia vicino al cespo
			var pos := Vector3(cx + rng.randf_range(-1.5, 1.5), acqua + 0.02, cz + rng.randf_range(-1.5, 1.5))
			lumi.append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU), pos), [Color(1.0, 0.72, 0.36), Color(1.0, 0.52, 0.24), Color(0.95, 0.80, 0.52)][rng.randi() % 3]])
	var petalo := ShaderMaterial.new()
	petalo.shader = preload("res://shader/loto.gdshader")
	var vivo := t.get_node("SantuarioVivo") as Node3D
	Mondo.sciame(vivo, _foglia(), petalo, foglie, false, 110.0)
	Mondo.sciame(vivo, _loto(), petalo, fiori, false, 110.0)
	# le lanterne galleggianti: la carta di notte si accende (un colore per materiale: tre sciami), il telaio è di legno
	var per_colore := {}
	var telai: Array = []
	for l in lumi:
		var chiave: Color = l[1]
		if not per_colore.has(chiave):
			per_colore[chiave] = []
		per_colore[chiave].append([l[0], Color.WHITE])
		telai.append([l[0], Color.WHITE])
	var carta := CylinderMesh.new()                       # quattro lati, un filo più stretta sotto
	carta.radial_segments = 4
	carta.rings = 1
	carta.top_radius = 0.222
	carta.bottom_radius = 0.196
	carta.height = 0.36
	for col in per_colore:
		Mondo.sciame(vivo, carta, Edifici.carta_accesa(col), _sposta(per_colore[col], Vector3(0, 0.28, 0), PI * 0.25), false, 220.0)          # di notte si vedono da una riva all'altra
	Mondo.sciame(vivo, _telaio(), Edifici.mat(Color(0.16, 0.10, 0.07), 0.8), telai, false, 110.0)


func _sposta(voci: Array, di: Vector3, giro := 0.0) -> Array:
	var out: Array = []
	for vv in voci:
		var tr: Transform3D = vv[0]
		tr.origin += di
		tr.basis = tr.basis * Basis(Vector3.UP, giro)
		out.append([tr, vv[1]])
	return out


# ------------------------------------------------------------------ le cascate, e le isole a testa in giù
const LABBRO := Vector3(0.0, 21.25, -1.15)       # dove l'acqua lascia la roccia nella forma `salto` (tools/effetti/rocce.py)

## Un lenzuolo d'acqua: corre per `prima` metri sul letto, passa il labbro e cade per `alto` metri staccandosi dalla parete (`sporge`), sempre più largo.
static func _lenzuolo(largo: float, alto: float, sporge: float, prima: float, allarga := 1.6) -> ArrayMesh:
	var vert := PackedVector3Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	const COL := 8
	const RIGHE := 22
	for j in range(RIGHE + 1):
		var q := clampf((float(j) - 2.0) / (RIGHE - 2.0), 0.0, 1.0)            # quanto è caduta (0-1)
		var y := -alto * q
		var z := -sporge * sqrt(q)
		if j < 2:
			z = prima * (1.0 - j * 0.5)
			y = 0.12
		for i in range(COL + 1):
			var u := float(i) / COL
			var x := (u - 0.5) * largo * lerpf(1.0, allarga, sqrt(q))
			vert.append(Vector3(x, y, z - (1.0 - pow(u * 2.0 - 1.0, 2.0)) * 0.55 * q))
			uv.append(Vector2(u, 0.004 * j if j < 2 else 0.01 + 0.99 * q))
	for j in range(RIGHE):
		for i in range(COL):
			var a := j * (COL + 1) + i
			ind.append_array([a, a + 1, a + COL + 1, a + 1, a + COL + 2, a + COL + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vert
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _acqua_che_cade(g: Node3D, dove: Vector3, giro: float, largo: float, alto: float, sporge: float, prima: float, allarga: float, svapora: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _lenzuolo(largo, alto, sporge, prima, allarga)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/cascata.gdshader")
	m.set_shader_parameter("lunga", alto)
	m.set_shader_parameter("larga", largo * allarga)
	m.set_shader_parameter("svapora", svapora)
	mi.material_override = m
	mi.position = dove
	mi.rotation.y = giro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)


## La nuvola che si alza dove l'acqua batte.
static func _nube(g: Node3D, dove: Vector3, largo: float, quanta := 26, forza := 0.22) -> void:
	var nube := GPUParticles3D.new()
	nube.amount = quanta
	nube.lifetime = 4.5
	nube.preprocess = 4.5
	nube.position = dove
	nube.visibility_aabb = AABB(Vector3(-largo * 2.0, -2, -largo * 2.0), Vector3(largo * 4.0, 16, largo * 4.0))
	nube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(largo * 0.5, 0.4, largo * 0.35)
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 50.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.8
	pm.gravity = Vector3(0, 0.15, 0)
	pm.scale_min = 2.4
	pm.scale_max = 5.0
	var cs := Curve.new()
	cs.add_point(Vector2(0, 0.3))
	cs.add_point(Vector2(0.4, 1.0))
	cs.add_point(Vector2(1, 1.3))
	var ct := CurveTexture.new()
	ct.curve = cs
	pm.scale_curve = ct
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.0))
	gr.add_point(0.25, Color(1, 1, 1, forza))
	gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	nube.process_material = pm
	var qn := QuadMesh.new()
	var mn := StandardMaterial3D.new()
	mn.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mn.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mn.billboard_keep_scale = true
	mn.vertex_color_use_as_albedo = true
	mn.albedo_texture = Luoghi._disco()
	mn.albedo_color = Color(0.9, 0.95, 1.0)
	qn.material = mn
	nube.draw_pass_1 = qn
	g.add_child(nube)


## Le cascate: le pareti (`salto`) le ha già messe Rupi, qui scende l'acqua.
func _cascate(t: TerraLontana, v: Node3D, acqua: float) -> void:
	for e in t.def.rupi.pezzi:
		if String(e[0]) != "salto":
			continue
		var g := _gruppo(v, Vector3(float(e[1]), float(e[2]), float(e[3])) - t.origine, float(e[4]))
		var m := float(e[5])
		var labbro := LABBRO * m
		var alto := g.position.y + labbro.y - acqua
		_acqua_che_cade(g, labbro, 0.0, 3.3 * m, alto + 0.2, 2.3 * m, 6.0 * m, 1.75, 0.0)
		_nube(g, Vector3(0, acqua - g.position.y + 0.6, labbro.z - 2.4 * m), 6.0 * m)
		# la luna che entra nell'ansa: senza, di notte le pareti erano nere. (niente riflesso: nell'acqua si vedeva la lampadina)
		var luna := Edifici.luce_notte(g.position + g.transform.basis * Vector3(0, 9.0, -13.0 * m), Color.WHITE, 3.4, 40.0, v)
		luna.light_color = Color(1.0, 0.98, 0.93)          # quasi bianca: il blu lo mette già la roccia della notte (azzurra diventava elettrica)
		luna.light_specular = 0.0
		luna.omni_attenuation = 0.8
		luna.distance_fade_begin = 110.0
		luna.distance_fade_length = 40.0


## Le isole sospese sopra il lago: zolle di monte a testa in giù, coi pini in cima; da qualcuna cade un filo d'acqua che si scioglie prima di arrivare.
func _isole_sospese(t: TerraLontana, v: Node3D) -> void:
	var roccia := Rupi.materia(t.id, TerraLontana._materiali[t.id], {"passo": 7.0})
	TerraLontana._carica_forme()
	var scorza := ShaderMaterial.new()
	scorza.shader = preload("res://shader/corteccia.gdshader")
	var chioma := ShaderMaterial.new()
	chioma.shader = preload("res://shader/chioma.gdshader")
	chioma.set_shader_parameter("tinta_notte", Color(0.8, 0.8, 1.0))
	chioma.set_shader_parameter("luce_notte", 0.10)
	var uova: Array = []
	for i in t.def.rupi.get("isole", []):
		var misura := float(i.misura)
		var g := _gruppo(v, Vector3(float(i.x), float(i.y), float(i.z)) - t.origine, float(i.giro))
		Rupi.una("isola_sospesa", roccia, g, Vector3.ZERO, 0.0, misura)
		var k := 0
		for q in i.pini:
			var specie := "ciliegio" if k % 3 == 0 else "pino"
			for parte in ["tronco", "chioma"]:
				var mi := MeshInstance3D.new()
				mi.mesh = TerraLontana._forme.get("%s_%s" % [specie, parte])
				mi.material_override = scorza if parte == "tronco" else chioma
				mi.position = Vector3(float(q[0]), float(q[1]), float(q[2])) * misura
				mi.rotation.y = float(q[4])
				mi.scale = Vector3.ONE * float(q[3]) * misura
				g.add_child(mi)
			k += 1
		if int(i.filo) == 1:
			# il filo parte dall'orlo che guarda il centro del lago
			var verso := (g.transform.basis.inverse() * Vector3(-float(i.x) + t.origine.x, 0, -float(i.z) + t.origine.z)).normalized()
			var su := float(i.y) - float(t.def.terreno.acqua)
			_acqua_che_cade(g, verso * 6.6 * misura + Vector3(0, 0.35 * misura, 0), atan2(-verso.x, -verso.z), 1.5 * misura, su * 0.92, 1.4 * misura, 2.0 * misura, 1.7, 0.6)
		_isole.append([g, g.position.y, float(i.giro) * 2.3])
		uova.append(Vector4(float(i.x), float(i.y) - 5.6 * misura, float(i.z), 7.4 * misura))
	while uova.size() < 8:
		uova.append(Vector4.ZERO)
	_specchio.set_shader_parameter("isole", uova)


## Quanto è alto quello che c'è in ogni punto della griglia (terra, rupi, alberi, la sala, i portali): serve al riflesso (specchio.gdshader).
func _sagome(t: TerraLontana) -> ImageTexture:
	var g: Dictionary = t.def.griglia
	var lato := int(g.lato)
	var passo := float(g.passo)
	var x0 := float(g.x0)
	var z0 := float(g.z0)
	var alti := Mappe.griglia(t.id).duplicate()
	# un tronco di cono: pieno fino a metà del raggio, poi scende
	var posa := func(x: float, z: float, r: float, cima: float) -> void:
		var i0 := maxi(0, int(floor((x - r - x0) / passo)))
		var i1 := mini(lato - 1, int(ceil((x + r - x0) / passo)))
		var j0 := maxi(0, int(floor((z - r - z0) / passo)))
		var j1 := mini(lato - 1, int(ceil((z + r - z0) / passo)))
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var d := Vector2(x0 + i * passo - x, z0 + j * passo - z).length() / r
				if d < 1.0:
					var k := j * lato + i
					alti[k] = maxf(alti[k], lerpf(alti[k], cima, smoothstep(1.0, 0.55, d)))
	for specie in t.def.vegetazione:
		if String(specie) in ["cespuglio", "roccia"]:
			continue
		for e in t.def.vegetazione[specie]:
			posa.call(float(e[0]), float(e[2]), 3.4 * float(e[3]), float(e[1]) + 5.4 * float(e[3]))
	for e in t.def.rupi.pezzi:
		var f: Array = SAGOME.get(String(e[0]), [10.0, 30.0])
		if String(e[0]) == "salto":
			var fuori := Vector3(sin(float(e[4])), 0, cos(float(e[4])))
			var di_lato := Vector3(fuori.z, 0, -fuori.x)
			for q in [[-10.4, 2.6, 30.0, 8.0], [10.2, 2.2, 27.0, 7.5], [0.0, 5.0, 22.0, 7.0], [-18.6, 5.6, 19.0, 6.5], [18.2, 5.2, 20.5, 6.5]]:
				var pp: Vector3 = Vector3(float(e[1]), 0, float(e[3])) + (di_lato * float(q[0]) + fuori * float(q[1])) * float(e[5])
				posa.call(pp.x, pp.z, float(q[3]) * float(e[5]), float(e[2]) + float(q[2]) * float(e[5]))
			continue
		posa.call(float(e[1]), float(e[3]), float(f[0]) * float(e[5]), float(e[2]) + float(f[1]) * float(e[5]))
	var acqua := float(t.def.terreno.acqua)
	for q in [[0.0, 9.0, 12.5, 17.0], [-15.0, 6.0, 7.0, 12.0], [15.0, 4.0, 4.5, 6.0], [-86.0, -64.0, 3.0, 5.5], [62.0, 86.0, 3.0, 6.5], [-40.0, 132.0, 3.0, 5.5]]:
		posa.call(t.origine.x + float(q[0]), t.origine.z + float(q[1]), float(q[2]), acqua + float(q[3]))
	return ImageTexture.create_from_image(Image.create_from_data(lato, lato, false, Image.FORMAT_RF, alti.to_byte_array()))

const SAGOME := {"stelo_ago": [8.0, 32.0], "stelo_doppio": [11.0, 36.0], "stelo_alto": [11.5, 44.0], "stelo_largo": [15.0, 26.0]}         # raggio e altezza a misura 1


# ------------------------------------------------------------------ quello che dorme sotto l'acqua
## Una mano di pietra enorme che esce dal lago, il palmo in su: in una c'è una lanterna, sull'altra cresce un pino.
func _mani(t: TerraLontana, s: Node3D, v: Node3D, M: Dictionary, acqua: float) -> void:
	var posti := [[-86.0, -64.0, 0.8, true], [62.0, 86.0, -2.1, false], [-40.0, 132.0, 2.6, true]]          # nell'acqua aperta; gli stessi in MAPPE.lago.urti
	for ps in posti:
		var g := _gruppo(s, Vector3(float(ps[0]), acqua - 1.2, float(ps[1])), float(ps[2]))
		g.rotation.x = 0.12
		# (scolpita: statue.glb; l'indice è spezzato, al polso ha una fascia incisa)
		Statue.crea("mano", {"colore": Color(0.42, 0.44, 0.45), "muschio": 1.0, "colature": 0.9, "crepe": 0.6}, g)
		if bool(ps[3]):
			# la lanterna nel palmo
			Edifici.cilindro(0.7, 0.9, 0.5, Vector3(0, 5.62, 0.8), M.scura, g, 8)
			Scenografia._senza_ombra(Edifici.scatola(Vector3(1.0, 1.3, 1.0), Vector3(0, 6.55, 0.8), M.lume, g))
			Edifici.scatola(Vector3(1.6, 0.2, 1.6), Vector3(0, 7.3, 0.8), M.nero, g)
			Luoghi._luce_notte(v, g.position + Vector3(0, 7.2, 0.8), Color(1.0, 0.8, 0.5), 3.0, 22.0)
		else:
			TerraLontana._carica_forme()
			var scorza := ShaderMaterial.new()
			scorza.shader = preload("res://shader/corteccia.gdshader")
			var aghi := ShaderMaterial.new()
			aghi.shader = preload("res://shader/chioma.gdshader")
			for parte in [["pino_tronco", scorza], ["pino_chioma", aghi]]:
				var mi := Rupi.new()                 # (con lo script: così non viene fusa e i suoi livelli di dettaglio restano)
				mi.mesh = TerraLontana._forme.get(parte[0])
				mi.material_override = parte[1]
				mi.position = Vector3(0.1, 5.3, 0.7)
				mi.rotation.y = 0.8
				mi.scale = Vector3.ONE * 0.62
				g.add_child(mi)
