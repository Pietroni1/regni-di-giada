class_name SaleEsattori
extends SaleAntiche
## Le tre arene degli Esattori (shared/incursioni.js, note/incursioni.md), coi mattoni dello stile antico: il palco dei Volti sospeso nel buio con la sua platea di maschere, l'isola dei Nomi in
## mezzo all'acqua nera e alle tavolette, la riva della Parola con le campane rotte, e il Foglio di Tegata: il contratto steso su un mare d'inchiostro. Il colosso non sta qui: è un'entità come le altre (figure_esattori.gd).
## Le misure del pavimento sono quelle del server; quello che c'è attorno non si calpesta.

const ARENE := ["omote", "nanashi", "kotoba", "tegata"]
## L'aria di ogni arena: fondo, nebbia, quanto è fitta, luce d'ambiente e quanta.
const ARIE := {
	"omote": [Color(0.016, 0.004, 0.004), Color(0.040, 0.010, 0.008), 0.0065, Color(0.70, 0.54, 0.52), 0.52],
	"nanashi": [Color(0.004, 0.010, 0.008), Color(0.012, 0.026, 0.020), 0.0070, Color(0.50, 0.62, 0.56), 0.50],
	"kotoba": [Color(0.020, 0.011, 0.006), Color(0.052, 0.028, 0.015), 0.0050, Color(0.68, 0.58, 0.50), 0.52],
	"tegata": [Color(0.007, 0.006, 0.010), Color(0.026, 0.017, 0.020), 0.0046, Color(0.66, 0.60, 0.60), 0.50],
}
static var foglio: ShaderMaterial = null      # il pavimento dell'ultima arena: ci scrive incursione.gd (impronte, sigilli, fuoco)
static var mani: ShaderMaterial = null             # le mani di chi ha firmato, attorno al Foglio (finale.gd le fa ritirare)
static var luci_di_scena: Array = []          # i nodi Lumi dell'arena in piedi: l'eclissi li spegne (incursione.gd)


static var sangue := false                    # la Firma di Sangue: la stessa arena, ma il buio è rosso (lo accende gioco.gd quando si entra)


static func aria(id: String) -> Environment:
	var q: Array = (ARIE[id] as Array).duplicate()
	if sangue:
		q[0] = Color(0.050, 0.003, 0.004)
		q[1] = Color(0.120, 0.008, 0.008)
		q[3] = (q[3] as Color).lerp(Color(0.95, 0.40, 0.36), 0.55)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = q[0]
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = q[3]
	e.ambient_light_energy = q[4]
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	e.fog_enabled = true
	e.fog_light_color = q[1]
	e.fog_density = q[2]
	e.fog_sky_affect = 1.0
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_bloom = 0.04
	e.glow_hdr_threshold = 1.0
	return e


func costruisci(c: Cripta) -> void:
	_rng.seed = 1997
	_lumi = Lumi.new()
	c.add_child(_lumi)
	luci_di_scena = [_lumi]
	match c.id_prova:
		"omote": _palco(c)
		"nanashi": _isola(c)
		"kotoba": _riva(c)
		"tegata": _foglio(c)
	for k: String in _muri:
		(_muri[k] as Mattoni).nodi(c._radice(k), Antico.materia(true), 0.0)
	for k: String in _terre:
		(_terre[k] as Mattoni).nodi(c._radice(k), Antico.materia(true), 0.0, false)
	_accendi(c, _fuochi, c)


# ------------------------------------------------------------------ attrezzi
static func materia_esa(shader: String, valori: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/%s.gdshader" % shader)
	m.set_shader_parameter("comparsa", 1.0)
	m.set_shader_parameter("quadro", 0.05)
	for k in valori:
		m.set_shader_parameter(k, valori[k])
	return m


## Tante volte una forma degli Esattori: [Transform3D], [Color] (i quattro numeri che legge lo shader).
static func tante(dove: Node3D, forma_: Mesh, m: Material, posti: Array, numeri: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = forma_
	mm.instance_count = posti.size()
	for i in range(posti.size()):
		mm.set_instance_transform(i, posti[i])
		mm.set_instance_custom_data(i, numeri[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dove.add_child(mi)
	return mi


static func maschere() -> ShaderMaterial:
	return materia_esa("esa_materia", {"tipo": 1, "a_tanti": true, "colore": Color(0.56, 0.51, 0.43), "colore_b": Color(0.27, 0.014, 0.012), "oro": Color(0.36, 0.23, 0.085), "terzo": Color(0.012, 0.010, 0.012),
			"acceso": Color(1.0, 0.36, 0.08), "forza": 0.8, "dentro": 2.0, "bordo_col": Color(1.0, 0.45, 0.25), "bordo": 0.30, "misura": 1.0, "chiaro": 0.05})


func _acqua_scura(c: Cripta, y: float, luce: float) -> void:
	var b := Mattoni.new()
	for i in range(-3, 3):
		for j in range(-3, 3):
			b.quadro(Vector3(i * 40.0, y, j * 40.0), Vector3(i * 40.0 + 40.0, y, j * 40.0), Vector3(i * 40.0 + 40.0, y, j * 40.0 + 40.0), Vector3(i * 40.0, y, j * 40.0 + 40.0), ACQUA)
	var m := Antico.acqua().duplicate() as ShaderMaterial
	m.set_shader_parameter("luce", luce)
	b.nodo(c, m, 0.0, false)


## Un fusto a otto facce coi suoi zoccoli.
func _colonna(m: Mattoni, p: Vector3, r: float, alta: float, strato: int) -> void:
	m.posa(p)
	m.tinta = Color.WHITE
	m.scatola(Vector3(0, 0.5, 0), Vector3(r * 2.7, 1.0, r * 2.7), ZOCCOLO)
	m.prisma(Vector3.ZERO, r * 1.12, r, 1.0, 1.7, ORO, 8)
	m.prisma(Vector3.ZERO, r, r * 0.92, 1.7, alta - 1.2, strato, 8, 2.0)
	m.prisma(Vector3.ZERO, r * 0.95, r * 1.35, alta - 1.2, alta, ORO, 8, 0.0, -1, true)


# ------------------------------------------------------------------ Omote: il palco
func _palco(c: Cripta) -> void:
	var b := _p("arena")
	var m := _m("arena")
	b.tinta = Color(1.0, 0.94, 0.88)
	_piastra(b, -20, -19, 20, 19, 0.0, ASSITO)
	b.tinta = Color(0.85, 0.85, 0.85)
	for z: float in [-19.0, 17.4]:                       # la greca lungo i due orli
		b.quadro(Vector3(-20, 0.008, z), Vector3(20, 0.008, z), Vector3(20, 0.008, z + 1.6), Vector3(-20, 0.008, z + 1.6), BORDO, PackedVector2Array([Vector2(-5, 0.05), Vector2(5, 0.05), Vector2(5, 0.455), Vector2(-5, 0.455)]))
	b.tinta = Color(0.95, 0.90, 0.86)
	_loto(b, Vector3(0, 0.012, 0), 7.0)
	# il corpo del palco: travi laccate, e giù il buio
	m.tinta = Color(0.9, 0.9, 0.9)
	m.posa(Vector3(0, -0.9, 0))
	m.scatola(Vector3.ZERO, Vector3(40.8, 1.7, 38.8), LACCA, "")
	for x in range(-18, 19, 6):
		for z: float in [-18.0, 18.0]:
			m.posa(Vector3(x, 0, z))
			m.scatola(Vector3(0, -7.5, 0), Vector3(1.0, 12.0, 1.0), TRAVE, "s")
	for z in range(-12, 13, 6):
		for x: float in [-19.0, 19.0]:
			m.posa(Vector3(x, 0, z))
			m.scatola(Vector3(0, -7.5, 0), Vector3(1.0, 12.0, 1.0), TRAVE, "s")
	# il boccascena: due colonne laccate col drago, l'architrave, le tende strappate
	for s: float in [-1.0, 1.0]:
		_colonna(m, Vector3(s * 23.0, -2.0, 20.0), 1.7, 31.0, FUSTO_L)
		m.tinta = Color(1.05, 0.95, 0.95)
		for k in range(9):
			var x := s * (24.8 + k * 1.25)
			var larga := 1.35
			var giu := -2.0 + 2.5 * absf(sin(k * 1.9)) + (3.0 if k % 4 == 2 else 0.0)
			var za := 20.5 + 0.55 * (k % 2)
			var zb := 20.5 + 0.55 * ((k + 1) % 2)
			m.posa(Vector3.ZERO)
			var x0 := x - larga * 0.5
			var u := k * 0.25
			m.quadro(Vector3(x0 + larga, 27.0, zb), Vector3(x0, 27.0, za), Vector3(x0, giu, za), Vector3(x0 + larga, giu + 0.6 * sin(k), zb), TELA, PackedVector2Array([Vector2(u + 0.25, 0), Vector2(u, 0), Vector2(u, 3.0), Vector2(u + 0.25, 3.0)]))
	m.tinta = Color.WHITE
	m.posa(Vector3(0, 28.4, 20.0))
	m.scatola(Vector3.ZERO, Vector3(56.0, 2.2, 2.6), LACCA, "")
	m.scatola(Vector3(0, 1.5, 0), Vector3(62.0, 0.9, 3.6), TRAVE, "")
	m.scatola(Vector3(0, -1.4, -0.2), Vector3(50.0, 0.7, 2.0), ORO, "")
	# la passerella da cui si entra
	m.posa(Vector3(0, 0, -34.0))
	m.scatola(Vector3(0, -0.45, 0), Vector3(6.0, 0.9, 30.0), ASSITO, "")
	for s: float in [-1.0, 1.0]:
		m.scatola(Vector3(s * 2.8, 0.75, 0), Vector3(0.22, 0.2, 30.0), LACCA, "")
		for k in range(7):
			m.scatola(Vector3(s * 2.8, 0.3, -14.0 + k * 4.6), Vector3(0.3, 1.5, 0.3), LACCA, "")
			_fuoco(Vector3(s * 2.8, 1.05, -48.0 + k * 4.6), 0.5)
	# le luci della ribalta: ceri tutto attorno, e le torce grandi agli angoli
	for i in range(17):
		var x := -19.2 + i * 2.4
		for z: float in [-18.7, 18.7]:
			if absf(x) < 3.4 and z < 0:
				continue
			m.posa(Vector3(x, 0, z))
			m.scatola(Vector3(0, 0.14, 0), Vector3(0.20, 0.28, 0.20), OSSO)
			_fuoco(Vector3(x, 0.26, z), 0.55)
	for i in range(15):
		for x: float in [-19.7, 19.7]:
			var z := -16.8 + i * 2.4
			m.posa(Vector3(x, 0, z))
			m.scatola(Vector3(0, 0.14, 0), Vector3(0.20, 0.28, 0.20), OSSO)
			_fuoco(Vector3(x, 0.26, z), 0.55)
	for x: float in [-18.3, 18.3]:
		for z: float in [-17.4, 17.4]:
			_braciere(m, Vector3(x, 0, z), 1.35, Color(1, 0.7, 0.4, 0.0), 1.5)
	for x: float in [-10.0, 0.0, 10.0]:
		_lumi.metti(Vector3(x, 3.2, 18.0), Color(1.0, 0.52, 0.30), 2.6, 15.0, 0.6)
		_lumi.metti(Vector3(x, 3.2, -16.0), Color(1.0, 0.62, 0.36), 1.8, 13.0, 0.6)
	_lumi.metti(Vector3(0, 11.0, 4.0), Color(1.0, 0.72, 0.52), 3.2, 30.0, 0.15)
	# la platea: maschere su pali, tutte girate verso il palco. Nessuna respira
	var posti := {}
	var numeri := {}
	for i in range(210):
		var lato := i % 3
		var p := Vector3.ZERO
		if lato == 2:
			p = Vector3(_rng.randf_range(-34, 34), 0, _rng.randf_range(-44, -25))
			if absf(p.x) < 5.0:
				p.x += 9.0 * signf(p.x + 0.01)
		else:
			p = Vector3((26.0 + _rng.randf() * 19.0) * (1.0 if lato == 0 else -1.0), 0, _rng.randf_range(-26, 16))
		p.y = -5.6 + 0.22 * (Vector2(p.x, p.z).length() - 24.0) + _rng.randf_range(-0.3, 0.5)
		var g := atan2(-p.x, 6.0 - p.z) + _rng.randf_range(-0.12, 0.12)
		var u := _rng.randi() % 5
		var misura := _rng.randf_range(1.0, 1.35)
		if not posti.has(u):
			posti[u] = []
			numeri[u] = []
		(posti[u] as Array).append(Transform3D(Basis(Vector3.UP, g).scaled(Vector3.ONE * misura), p + Vector3(0, 2.0, 0)))
		(numeri[u] as Array).append(Color(_rng.randf(), float(u), _rng.randf(), 0.0))
		m.gira(p, g)
		m.tinta = Color(0.5, 0.5, 0.5)
		m.scatola(Vector3(0, -0.4, -0.12), Vector3(0.14, 3.6, 0.14), TRAVE, "s")
		m.scatola(Vector3(0, 1.0, -0.1), Vector3(1.5 * misura, 1.0, 0.7), LACCA, "")
	var mat := maschere()
	for u in posti:
		tante(c, Esattori.forma("maschera_" + Esattori.MASCHERE[u]), mat, posti[u], numeri[u])
	for x: float in [-30.0, 30.0]:
		_lumi.metti(Vector3(x, 1.5, -6.0), Color(1.0, 0.30, 0.16), 2.4, 24.0, 0.8)
	_lumi.metti(Vector3(0, 1.0, -34.0), Color(1.0, 0.30, 0.16), 2.0, 24.0, 0.8)
	# i fili che scendono dal buio
	var filo := materia_esa("esa_filo", {"colore": Color(0.42, 0.012, 0.010), "forza": 0.42})
	var ci := CylinderMesh.new()
	ci.top_radius = 0.025
	ci.bottom_radius = 0.025
	ci.height = 40.0
	ci.radial_segments = 5
	ci.rings = 1
	var fili := []
	var nf := []
	for i in range(46):
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(21.5, 40.0)
		var p := Vector3(sin(a) * r, 0, cos(a) * r * 0.9)
		if absf(p.x) < 21.0 and absf(p.z) < 20.0:
			p.x = 22.0 * signf(p.x)
		fili.append(Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.05, 0.05), 0, _rng.randf_range(-0.05, 0.05))), p + Vector3(0, 19.0, 0)))
		nf.append(Color.WHITE)
	tante(c, ci, filo, fili, nf)
	_acqua_scura(c, -13.0, 0.05)


# ------------------------------------------------------------------ Nanashi: l'isola
func _isola(c: Cripta) -> void:
	var b := _p("arena")
	var m := _m("arena")
	b.posa(Vector3.ZERO)
	var giri := 56
	for f: Array in [[6.5, 11.0, ARDESIA, 0.95], [11.0, 21.2, LASTRE, 0.86], [21.2, 23.0, BORDO, 0.9], [23.0, 27.4, ROTTE, 0.80]]:
		b.tinta = Color(f[3], f[3], f[3])
		for i in range(giri):
			var a0 := TAU * i / giri
			var a1 := TAU * (i + 1) / giri
			var v0 := Vector3(sin(a0), 0, cos(a0))
			var v1 := Vector3(sin(a1), 0, cos(a1))
			var uv := PackedVector2Array()
			if int(f[2]) == BORDO:                       # la greca gira con l'anello
				uv = PackedVector2Array([Vector2(i * 0.62, 0.05), Vector2(i * 0.62 + 0.62, 0.05), Vector2(i * 0.62 + 0.62, 0.455), Vector2(i * 0.62, 0.455)])
			b.quadro(v0 * float(f[0]), v1 * float(f[0]), v1 * float(f[1]), v0 * float(f[1]), int(f[2]), uv)
	# la sponda: conci che scendono nell'acqua
	m.tinta = Color(0.8, 0.8, 0.8)
	m.posa(Vector3.ZERO)
	for i in range(giri):
		var a0 := TAU * i / giri
		var a1 := TAU * (i + 1) / giri
		var v0 := Vector3(sin(a0), 0, cos(a0)) * 27.4
		var v1 := Vector3(sin(a1), 0, cos(a1)) * 27.4
		m.quadro(v0, v1, v1 + Vector3(0, -4.0, 0), v0 + Vector3(0, -4.0, 0), MURO, PackedVector2Array([Vector2(i * 0.77, 0), Vector2(i * 0.77 + 0.77, 0), Vector2(i * 0.77 + 0.77, 1), Vector2(i * 0.77, 1)]))
	# le lanterne di pietra, una sì e una no col fuoco verde delle anime
	for i in range(12):
		var a := TAU * (i + 0.5) / 12.0
		var p := Vector3(sin(a), 0, cos(a)) * 26.6
		var verde := i % 2 == 0
		m.tinta = Color(0.9, 0.9, 0.9)
		m.gira(p, a)
		m.scatola(Vector3(0, 0.25, 0), Vector3(1.2, 0.5, 1.2), ZOCCOLO)
		m.prisma(Vector3.ZERO, 0.30, 0.26, 0.5, 1.7, MURO, 6)
		m.scatola(Vector3(0, 1.85, 0), Vector3(1.15, 0.3, 1.15), MURO, "")
		for x: float in [-0.42, 0.42]:
			for z: float in [-0.42, 0.42]:
				m.scatola(Vector3(x, 2.35, z), Vector3(0.16, 0.8, 0.16), MURO)
		m.prisma(Vector3.ZERO, 1.05, 0.22, 2.75, 3.4, ZOCCOLO, 4, 0.0, -1, false)
		_fuoco(p + Vector3(0, 2.0, 0), 0.95, Color(0.24, 0.92, 0.38, 1.0) if verde else Color(1, 0.7, 0.4, 0.0))
		_lumi.metti(p * 0.97 + Vector3(0, 2.8, 0), Color(0.42, 1.0, 0.55) if verde else FUOCO, 2.3, 14.0, 0.7)
	_lumi.metti(Vector3(0, 9.0, 0), Color(0.70, 1.0, 0.78), 2.2, 30.0, 0.15)
	# le tavolette: centinaia, piantate nell'acqua, girate verso di lei
	var tav := Esattori.forma("tavoletta")
	var posti := []
	var numeri := []
	for i in range(620):
		var a := _rng.randf() * TAU
		var r := 30.5 + pow(_rng.randf(), 0.8) * 46.0
		if absf(sin(a) * r) < 4.0 and cos(a) < 0.0:
			continue
		var l := _rng.randf_range(2.6, 5.2) * (0.85 + (r - 30.0) * 0.012)
		posti.append(Transform3D((Basis(Vector3.UP, a + PI + _rng.randf_range(-0.25, 0.25)) * Basis.from_euler(Vector3(_rng.randf_range(-0.12, 0.12), 0, _rng.randf_range(-0.12, 0.12)))).scaled(Vector3(l * 1.25, l, l * 1.25)), Vector3(sin(a) * r, l - 1.9, cos(a) * r)))
		numeri.append(Color(_rng.randf(), _rng.randf(), _rng.randf(), 0.0))
	tante(c, tav, materia_esa("esa_tavolette", {"mosso": 0.0, "acceso": Color(0.40, 1.0, 0.50), "forza": 1.1}), posti, numeri)
	for i in range(40):
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(31.0, 66.0)
		_fuoco(Vector3(sin(a) * r, _rng.randf_range(-0.6, 2.5), cos(a) * r), _rng.randf_range(0.8, 2.0), Color(0.22, 0.90, 0.34, 1.0))
	# la passerella a pelo d'acqua e il portale piccolo da cui si arriva
	m.tinta = Color(0.85, 0.85, 0.85)
	m.posa(Vector3(0, 0, -47.0))
	m.scatola(Vector3(0, -0.5, 0), Vector3(5.0, 1.0, 40.0), ASSITO, "")
	var portale := MeshInstance3D.new()
	portale.mesh = Esattori.forma("portale")
	portale.material_override = materia_esa("esa_materia", {"tipo": 8, "chiaro": 0.10, "colore": Color(0.420, 0.062, 0.030), "colore_b": Color(0.150, 0.124, 0.104), "oro": Color(0.200, 0.150, 0.095), "terzo": Color(0.070, 0.062, 0.058), "bordo_col": Color(0.45, 0.80, 0.55), "bordo": 0.4, "grana": 1.4})
	portale.scale = Vector3.ONE * 0.155
	portale.position = Vector3(0, -0.6, -56.0)
	c.add_child(portale)
	_acqua_scura(c, -1.5, 0.16)


# ------------------------------------------------------------------ Kotoba: la riva
func _riva(c: Cripta) -> void:
	var b := _p("arena")
	var m := _m("arena")
	b.tinta = Color(0.86, 0.84, 0.82)
	_piastra(b, -24, -20, 24, 18, 0.0, LASTRE)
	b.tinta = Color(0.80, 0.78, 0.76)
	for i in range(16):
		var x := snappedf(_rng.randf_range(-22, 16), 2.0)
		var z := snappedf(_rng.randf_range(-18, 12), 2.0)
		_piastra(b, x, z, x + 6.0, z + 4.0, 0.004 + 0.0004 * i, ROTTE)
	b.tinta = Color(0.95, 0.92, 0.86)
	_loto(b, Vector3(0, 0.014, -2.0), 6.0)
	# la roccia sotto, a gradoni irregolari
	m.tinta = Color(0.72, 0.70, 0.68)
	m.posa(Vector3.ZERO)
	m.scatola(Vector3(0, -2.6, -1.0), Vector3(48.4, 5.2, 38.4), ALTO, "")
	for i in range(60):
		var a := _rng.randf() * TAU
		var p := Vector3(sin(a) * 27.0, 0, cos(a) * 22.0 - 1.0)
		if p.z > 17.0 and absf(p.x) < 22.0:
			continue
		var s := _rng.randf_range(1.6, 4.4)
		m.gira(p + Vector3(0, -1.6 - _rng.randf() * 1.6, 0), _rng.randf() * 3.0, Vector3(_rng.randf_range(-0.3, 0.3), 0, _rng.randf_range(-0.3, 0.3)))
		m.scatola(Vector3.ZERO, Vector3(s * 1.4, s, s), ALTO, "")
	# il parapetto rotto, le lanterne e i ceri a centinaia
	for s: float in [-1.0, 1.0]:
		for k in range(8):
			if (k * 5 + (1 if s > 0 else 0)) % 4 == 0:
				continue
			m.tinta = Color(0.9, 0.88, 0.86)
			m.posa(Vector3(s * 23.6, 0, -17.5 + k * 4.8))
			var h := _rng.randf_range(0.5, 1.1)
			m.scatola(Vector3(0, h * 0.5, 0), Vector3(0.7, h, 4.0), MURO)
			m.scatola(Vector3(0, h + 0.08, 0), Vector3(0.95, 0.16, 4.2), ZOCCOLO, "")
	for i in range(170):
		var lato := _rng.randi() % 3
		var p := Vector3(_rng.randf_range(20.5, 23.0) * (1.0 if lato == 0 else -1.0), 0, _rng.randf_range(-19, 17))
		if lato == 2:
			p = Vector3(_rng.randf_range(-22, 22), 0, _rng.randf_range(-19.6, -18.2))
			if absf(p.x) < 4.0:
				continue
		var h := _rng.randf_range(0.15, 0.7)
		m.posa(p)
		m.tinta = Color.WHITE
		m.scatola(Vector3(0, h * 0.5, 0), Vector3(0.18, h, 0.18), OSSO)
		_fuoco(p + Vector3(0, h - 0.04, 0), _rng.randf_range(0.42, 0.62))
	for p: Vector3 in [Vector3(-21.5, 0, 15.5), Vector3(21.5, 0, 15.5), Vector3(-21.5, 0, -17.5), Vector3(21.5, 0, -17.5)]:
		_braciere(m, p, 1.6, Color(1, 0.7, 0.4, 0.0), 1.7)
	for z: float in [-10.0, 0.0, 10.0]:
		for x: float in [-20.0, 20.0]:
			_lumi.metti(Vector3(x, 2.4, z), Color(1.0, 0.66, 0.38), 2.0, 14.0, 0.7)
	_lumi.metti(Vector3(0, 12.0, 2.0), Color(1.0, 0.80, 0.60), 3.4, 34.0, 0.12)
	_lumi.metti(Vector3(0, 5.0, 17.0), Color(1.0, 0.58, 0.30), 3.0, 22.0, 0.4)
	# le campane di chi c'è stato prima, cadute, e i pezzi del portale
	var bronzo := materia_esa("esa_materia", {"tipo": 3, "chiaro": 0.08, "colore": Color(0.170, 0.112, 0.058), "colore_b": Color(0.080, 0.130, 0.098), "oro": Color(0.50, 0.32, 0.12), "acceso": Color(1.0, 0.56, 0.20), "forza": 0.4, "bordo_col": Color(0.70, 0.58, 0.50), "bordo": 0.35, "grana": 1.4})
	for q: Array in [[Vector3(-31, -1.4, 6), Vector3(0.5, 0.4, 0.9), 0.62], [Vector3(32, -2.0, -4), Vector3(-0.3, 1.0, -1.2), 0.74], [Vector3(-34, -2.4, -14), Vector3(1.2, 0.2, 0.3), 0.55], [Vector3(28, -1.8, 20), Vector3(0.9, 0.0, 0.6), 0.45]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Esattori.forma("kotoba_campana")
		mi.material_override = bronzo
		mi.position = q[0]
		mi.rotation = q[1]
		mi.scale = Vector3.ONE * float(q[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(mi)
	m.tinta = Color(0.95, 0.90, 0.88)
	for q: Array in [[Vector3(-38, -0.5, -2), 0.5, 0.25, 26.0], [Vector3(40, 0.2, 8), -0.9, -0.18, 30.0], [Vector3(20, -2.0, -34), 1.3, 0.1, 22.0], [Vector3(-22, -2.2, -32), 2.0, -0.12, 18.0]]:
		m.gira(q[0], q[1], Vector3(float(q[2]), 0, 0))
		m.scatola(Vector3.ZERO, Vector3(3.0, 2.6, q[3]), LACCA, "")
		m.scatola(Vector3(0, 0, float(q[3]) * 0.5), Vector3(3.4, 3.0, 1.2), FERRO, "")
	# da dove si viene: gradini che escono dall'acqua
	for k in range(6):
		m.posa(Vector3(0, -0.35 - k * 0.42, -20.6 - k * 1.1))
		m.scatola(Vector3.ZERO, Vector3(9.0, 0.7, 1.4), LASTRE, "")
	_acqua_scura(c, -2.6, 0.14)


# ------------------------------------------------------------------ Tegata: il Foglio
## Le forme di tools/effetti/tegata.py: le mani, il pugno, il sigillo.
static var _forme_tegata := {}
static func forma_tegata(nome: String) -> Mesh:
	if _forme_tegata.is_empty():
		var scena: Node = (load("res://modelli/tegata.glb") as PackedScene).instantiate()
		for n in scena.find_children("*", "MeshInstance3D", true, false):
			_forme_tegata[String(n.name)] = (n as MeshInstance3D).mesh
		scena.free()
	return _forme_tegata.get(nome)


func _foglio(c: Cripta) -> void:
	var m := _m("arena")
	# la carta: un piano solo, fitto agli orli perché si arricci
	var pm := PlaneMesh.new()
	pm.size = Vector2(45.0, 45.0)
	pm.subdivide_width = 44
	pm.subdivide_depth = 44
	foglio = materia_esa("esa_foglio", {"scrittura": load("res://texture/antico/foglio.png")})
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = foglio
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(mi)
	# i due bastoni del rotolo, di legno laccato coi pomoli d'ottone
	var lacca := materia_esa("esa_materia", {"tipo": 8, "chiaro": 0.08, "colore": Color(0.320, 0.040, 0.024), "colore_b": Color(0.130, 0.100, 0.080), "oro": Color(0.42, 0.27, 0.10), "bordo_col": Color(1.0, 0.45, 0.25), "bordo": 0.4, "grana": 1.2, "quadro": 0.06})
	var ottone := materia_esa("esa_materia", {"tipo": 0, "chiaro": 0.08, "colore": Color(0.34, 0.22, 0.08), "colore_b": Color(0.13, 0.09, 0.04), "bordo_col": Color(1.0, 0.75, 0.45), "bordo": 0.5, "quadro": 0.06})
	for z: float in [-22.6, 22.9]:
		for q: Array in [[1.05, 46.0, 0.0, lacca], [1.42, 1.6, 23.6, ottone], [1.42, 1.6, -23.6, ottone], [0.80, 1.5, 25.1, lacca], [0.80, 1.5, -25.1, lacca], [1.10, 0.7, 26.1, ottone], [1.10, 0.7, -26.1, ottone]]:
			var ci := CylinderMesh.new()
			ci.top_radius = q[0]
			ci.bottom_radius = q[0]
			ci.height = q[1]
			ci.radial_segments = 14
			var b := MeshInstance3D.new()
			b.mesh = ci
			b.material_override = q[3]
			b.position = Vector3(q[2], -0.72, z)
			b.rotation_degrees = Vector3(0, 0, 90)
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			c.add_child(b)
	# le candele lungo i lati, su spuntoni di ferro che escono dall'inchiostro; ai quattro angoli i bracieri
	for s: float in [-1.0, 1.0]:
		for i in range(11):
			var z := -20.5 + i * 4.1
			var p := Vector3(s * (23.5 + 0.3 * sin(i * 2.3)), 0, z)
			var h := 0.7 + 0.5 * absf(sin(i * 1.7 + s))
			m.tinta = Color(0.8, 0.8, 0.8)
			m.posa(p)
			m.scatola(Vector3(0, h * 0.5 - 1.5, 0), Vector3(0.16, h + 3.0, 0.16), FERRO)
			m.scatola(Vector3(0, h + 0.05, 0), Vector3(0.85, 0.12, 0.85), FERRO, "")
			m.tinta = Color.WHITE
			for k: Vector2 in [Vector2(0, 0), Vector2(0.25, 0.2), Vector2(-0.24, 0.12), Vector2(0.05, -0.28)]:
				var a := 0.20 + 0.22 * absf(sin(i * 3.1 + k.x * 9.0))
				m.scatola(Vector3(k.x, h + 0.1 + a * 0.5, k.y), Vector3(0.15, a, 0.15), OSSO)
				_fuoco(p + Vector3(k.x, h + 0.06 + a, k.y), 0.46)
			if i % 2 == 0:
				_lumi.metti(p + Vector3(-s * 1.2, h + 1.3, 0), Color(1.0, 0.70, 0.42), 1.9, 12.0, 0.7)
	for p: Vector3 in [Vector3(-24.2, -0.4, 21.6), Vector3(24.2, -0.4, 21.6), Vector3(-24.2, -0.4, -21.6), Vector3(24.2, -0.4, -21.6)]:
		_braciere(m, p, 1.7, Color(1, 0.7, 0.4, 0.0), 1.7)
	_lumi.metti(Vector3(0, 13.0, 2.0), Color(1.0, 0.90, 0.76), 3.0, 36.0, 0.10)
	_lumi.metti(Vector3(0, 6.0, -12.0), Color(1.0, 0.84, 0.66), 2.2, 22.0, 0.2)
	# le mani: tutti quelli che hanno firmato, dalle due parti e in fondo, sempre più fitte
	var posti := []
	var numeri := []
	for i in range(330):
		var a := _rng.randf() * TAU
		var r := 29.0 + pow(_rng.randf(), 0.75) * 48.0
		var p := Vector3(sin(a) * r, 0, cos(a) * r)
		if absf(p.x) < 27.5 and absf(p.z) < 27.0:
			continue
		if p.z > 22.0 and absf(p.x) < 15.0 + (p.z - 22.0) * 0.5:          # davanti alla luna resta sgombro
			continue
		var g := _rng.randf_range(1.5, 3.1) * (0.85 + (r - 29.0) * 0.018)
		var verso := (Vector3(0, _rng.randf_range(1.6, 3.4), 0) - p.normalized() * _rng.randf_range(0.1, 0.9)).normalized()          # le dita in su, un poco verso il foglio
		var su := (-p.normalized() + Vector3(_rng.randf_range(-0.5, 0.5), 0, _rng.randf_range(-0.5, 0.5)))
		su = (su - verso * su.dot(verso)).normalized()
		posti.append(Transform3D(Basis(su.cross(verso) * (g if i % 2 == 0 else -g), su * g, verso * g), p + Vector3(0, -1.6 + g * _rng.randf_range(0.3, 1.0), 0)))
		numeri.append(Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	mani = materia_esa("esa_mani", {"tipo": 0, "quadro": 0.07})
	tante(c, forma_tegata("mano_affiora"), mani, posti, numeri)
	# le pile di contratti, come torri di una città
	var pile := []
	var np := []
	for q: Array in [[-37, 12, 5.0, 15.0], [-43, 21, 6.0, 24.0], [-34, 27, 4.4, 9.0], [36, 9, 5.4, 12.0], [42, 19, 6.4, 27.0], [33, 26, 4.6, 8.0], [-48, 3, 6.5, 18.0], [49, -2, 6.0, 21.0], [-39, -14, 5.0, 8.0], [40, -17, 5.6, 11.0], [-56, 32, 8.0, 38.0], [57, 34, 8.4, 42.0], [-30, -30, 4.6, 6.0], [31, -31, 5.0, 7.0]]:
		var h: float = q[3]
		var y := -2.0
		while y < h:                                             # a blocchi, ognuno un poco storto
			var alto := minf(_rng.randf_range(2.2, 4.8), h - y + 0.5)
			var largo: float = float(q[2]) * _rng.randf_range(0.90, 1.05)
			pile.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.22, 0.22) + float(q[0])) * Basis.from_scale(Vector3(largo, alto, largo * 1.35)), Vector3(float(q[0]) + _rng.randf_range(-0.35, 0.35), y + alto * 0.5, float(q[1]) + _rng.randf_range(-0.35, 0.35))))
			np.append(Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
			y += alto
		if h > 14.0:
			_fuoco(Vector3(q[0], h + 0.3, q[1]), 1.6)
			_lumi.metti(Vector3(float(q[0]) * 0.93, h * 0.6, float(q[1]) * 0.93), Color(1.0, 0.55, 0.30), 2.2, 20.0, 0.6)
	tante(c, BoxMesh.new(), materia_esa("esa_mani", {"tipo": 1, "quadro": 0.10}), pile, np)
	# i pennelli piantati come alberi, e tre sigilli affondati
	var legno := materia_esa("esa_materia", {"tipo": 0, "colore": Color(0.200, 0.120, 0.055), "colore_b": Color(0.090, 0.055, 0.032), "oro": Esattori.OTTONE, "terzo": Color(0.012, 0.012, 0.012), "acceso": Color(1.0, 0.2, 0.05), "bordo_col": Color(0.95, 0.40, 0.25), "bordo": 0.45, "chiaro": 0.06, "quadro": 0.10})
	for q: Array in [[Vector3(-30, 8, 18), Vector3(0.10, 0.4, 0.13), 5.2], [Vector3(31, 9, 16), Vector3(-0.07, 1.0, -0.15), 5.8], [Vector3(-34, 6, -6), Vector3(0.16, 2.0, -0.10), 4.4], [Vector3(35, 7, -8), Vector3(-0.12, 0.1, 0.17), 4.8]]:
		var b := MeshInstance3D.new()
		b.mesh = Esattori.forma("pennello")
		b.material_override = legno
		b.position = q[0]
		b.rotation = (q[1] as Vector3) + Vector3(PI, 0, 0)          # con la punta nell'inchiostro
		b.scale = Vector3.ONE * float(q[2])
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(b)
	for q: Array in [[Vector3(-33, -1.5, 4), Vector3(0.25, 0.6, -0.30), 0.62], [Vector3(34, -2.2, 1), Vector3(-0.5, 2.2, 0.25), 0.74], [Vector3(29, -1.8, -27), Vector3(0.2, 4.0, 0.4), 0.55]]:
		var b := MeshInstance3D.new()
		b.mesh = forma_tegata("timbro")
		b.material_override = materia_sigillo()
		b.position = q[0]
		b.rotation = q[1]
		b.scale = Vector3.ONE * float(q[2])
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.add_child(b)
	_acqua_scura(c, -1.9, 0.05)


static func materia_sigillo() -> ShaderMaterial:
	return materia_esa("esa_materia", {"tipo": 4, "chiaro": 0.12, "colore": Color(0.150, 0.170, 0.140), "colore_b": Color(0.260, 0.290, 0.230), "oro": Color(0.46, 0.016, 0.012), "acceso": Color(1.0, 0.22, 0.06), "forza": 0.5, "bordo_col": Color(0.80, 0.70, 0.62), "bordo": 0.45, "misura": 3.0, "grana": 0.9})
