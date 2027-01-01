class_name Edifici
## Edifici del villaggio costruiti da codice in stile orientale: tetti a falde concave con gli angoli rialzati,
## telaio di legno scuro, intonaco chiaro, basamento di pietra. Sono provvisori ma sostituibili uno a uno
## con modelli fatti in Blender (basta restituire un altro Node3D dalle stesse funzioni).

const INTONACO := Color(0.80, 0.74, 0.62)
const LEGNO := Color(0.20, 0.12, 0.08)
const PIETRA := Color(0.42, 0.40, 0.37)
const ORO := Color(0.85, 0.65, 0.22)
const BRONZO := Color(0.42, 0.28, 0.13)
const CARTA := Color(1.0, 0.78, 0.45)

static var _tetto_shader: Shader = preload("res://shader/tetto.gdshader")
static var _mat_cache: Dictionary = {}


static func mat(c: Color, ruvido := 0.85, metallo := 0.0, emissione := 0.0) -> StandardMaterial3D:
	var k := "%s|%s|%s|%s" % [c.to_html(), ruvido, metallo, emissione]
	if _mat_cache.has(k):
		return _mat_cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = ruvido
	m.metallic = metallo
	if emissione > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emissione
	_mat_cache[k] = m
	return m


## Materiali dipinti da codice (shader/intonaco, legno, pietra): un materiale per colore, riusato.
## Materiale che fa luce e segue l'ora: quasi spento di giorno, acceso dal tramonto (shader/lume.gdshader).
static var _lumi: Dictionary = {}
static func lume(c: Color, acceso := 2.0, spento := 0.2) -> ShaderMaterial:
	var k := "%s|%s|%s" % [c.to_html(), acceso, spento]
	if not _lumi.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/lume.gdshader")
		m.set_shader_parameter("colore", c)
		m.set_shader_parameter("acceso", acceso)
		m.set_shader_parameter("spento", spento)
		_lumi[k] = m
	return _lumi[k]


static func _dipinto(nome: String, c: Color) -> ShaderMaterial:
	var k := nome + c.to_html()
	if _mat_cache.has(k):
		return _mat_cache[k]
	var m := ShaderMaterial.new()
	m.shader = load("res://shader/%s.gdshader" % nome)
	m.set_shader_parameter("colore", c)
	_mat_cache[k] = m
	return m


static func intonaco(c: Color) -> ShaderMaterial:
	return _dipinto("intonaco", c)


static func legno(c: Color) -> ShaderMaterial:
	return _dipinto("legno", c)


static func pietra(c: Color) -> ShaderMaterial:
	return _dipinto("pietra", c)


static func scatola(dim: Vector3, pos: Vector3, m: Material, genitore: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = dim
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	genitore.add_child(mi)
	return mi


static func cilindro(r_alto: float, r_basso: float, h: float, pos: Vector3, m: Material, genitore: Node3D, lati := 12) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = r_alto
	c.bottom_radius = r_basso
	c.height = h
	c.radial_segments = lati
	c.rings = 1
	mi.mesh = c
	mi.material_override = m
	mi.position = pos
	genitore.add_child(mi)
	return mi


## Tetto a padiglione con falde concave e angoli all'insù. w, d: pianta coperta; h: altezza del colmo.
## ornati: code ricurve alle estremità del colmo, punte e campanelle di bronzo agli angoli (case, pagode, porte, torri).
static func tetto(w: float, d: float, h: float, sporto: float, colore: Color, rialzo := 0.55, ornati := false) -> MeshInstance3D:
	var W := w + sporto * 2.0
	var D := d + sporto * 2.0
	var n := clampi(int(maxf(W, D) * 1.6), 8, 24)      # riquadri in proporzione: i tetti piccoli (mura) ne hanno bisogno di pochi
	var emax := minf(W, D) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(n + 1):
		for i in range(n + 1):
			var x := (float(i) / n - 0.5) * W
			var z := (float(j) / n - 0.5) * D
			var ex := W * 0.5 - absf(x)
			var ez := D * 0.5 - absf(z)
			var t := clampf(minf(ex, ez) / emax, 0.0, 1.0)
			var ang := pow(absf(x) / (W * 0.5), 4.0) * pow(absf(z) / (D * 0.5), 4.0)
			var y := h * pow(t, 1.55) + rialzo * ang + 0.12 * (1.0 - t) * (1.0 - t)
			var lungo := z if ex < ez else x
			st.set_uv(Vector2(lungo, (1.0 - t) * emax * 1.15))
			st.add_vertex(Vector3(x, y, z))
	for j in range(n):
		for i in range(n):
			var a := j * (n + 1) + i
			var b := a + 1
			var c := a + n + 1
			var dd := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(dd); st.add_index(c)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sm := ShaderMaterial.new()
	sm.shader = _tetto_shader
	sm.set_shader_parameter("colore", colore)
	mi.material_override = sm
	# colmo: trave lungo l'asse più lungo
	var lung := absf(W - D) + 0.6
	var colmo := Vector3(lung, 0.28, 0.34) if W >= D else Vector3(0.34, 0.28, lung)
	scatola(colmo, Vector3(0, h + 0.1, 0), mat(colore.darkened(0.45), 0.6), mi)
	if ornati:
		_ornati_tetto(mi, W, D, h, rialzo, lung, W >= D, colore)
	return mi


## Code del colmo (riccioli all'insù), fascia sul colmo, punte agli angoli e campanelle appese.
static func _ornati_tetto(t: Node3D, W: float, D: float, h: float, rialzo: float, lung: float, lungo_x: bool, colore: Color) -> void:
	var scuro := mat(colore.darkened(0.45), 0.6)
	var bronzo := mat(BRONZO, 0.45, 0.6)
	var asse := Vector3(1, 0, 0) if lungo_x else Vector3(0, 0, 1)
	var alto := clampf(minf(W, D) * 0.06, 0.25, 0.45)
	scatola(Vector3(lung, 0.1, 0.42) if lungo_x else Vector3(0.42, 0.1, lung), Vector3(0, h + 0.27, 0), mat(colore.lightened(0.15), 0.6), t)
	for s in ([-1.0, 1.0] if lung > 1.2 else []):      # i tetti quadrati (torri, pagode) hanno solo il pinnacolo
		var c: Vector3 = asse * (lung * 0.5 - 0.1) * s + Vector3(0, h + 0.2, 0)
		# ricciolo: tre blocchi sempre più inclinati verso l'esterno, come una coda che si arriccia
		for k in range(3):
			var b := scatola(Vector3(0.3, alto * (0.75 - k * 0.15), 0.3), c + asse * s * (k * 0.13) + Vector3(0, alto * (0.35 + k * 0.42), 0), scuro if k < 2 else bronzo, t)
			b.rotation = (Vector3(0, 0, -1) if lungo_x else Vector3(1, 0, 0)) * s * (0.25 + k * 0.45)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var ang := Vector3(sx * W * 0.5, rialzo + 0.12, sz * D * 0.5)
			var punta := cilindro(0.0, 0.05, 0.3, ang + Vector3(sx * 0.05, 0.1, sz * 0.05), bronzo, t, 5)
			punta.rotation = Vector3(sz * 0.7, 0, -sx * 0.7)
			cilindro(0.012, 0.012, 0.35, ang + Vector3(-sx * 0.25, -0.2, -sz * 0.25), scuro, t, 3)
			cilindro(0.07, 0.11, 0.18, ang + Vector3(-sx * 0.25, -0.44, -sz * 0.25), bronzo, t, 6)


## Casa: muri intonacati con telaio di legno, porta sul lato +z, tetto a coppi.
## accento (facoltativo): tendina sulla porta, insegna, lanterne di carta alla gronda e tetto ornato.
static func casa(w: float, d: float, tetto_col: Color, muro_h := 2.8, tetto_h := 2.4, accento := Color(0, 0, 0, 0)) -> Node3D:
	var g := Node3D.new()
	var travi := legno(LEGNO)
	scatola(Vector3(w + 0.7, 0.45, d + 0.7), Vector3(0, 0.22, 0), pietra(PIETRA), g)
	scatola(Vector3(w, muro_h, d), Vector3(0, 0.45 + muro_h * 0.5, 0), intonaco(INTONACO), g)
	# telaio: montanti agli angoli e a intervalli, travi in alto e a mezza altezza
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			scatola(Vector3(0.3, muro_h, 0.3), Vector3(sx * w * 0.5, 0.45 + muro_h * 0.5, sz * d * 0.5), travi, g)
	var nx := maxi(1, int(w / 2.4))
	for i in range(1, nx):
		var x := -w * 0.5 + w * i / nx
		for sz in [-1.0, 1.0]:
			scatola(Vector3(0.18, muro_h, 0.08), Vector3(x, 0.45 + muro_h * 0.5, sz * (d * 0.5 + 0.02)), travi, g)
	var nz := maxi(1, int(d / 2.4))
	for i in range(1, nz):
		var z := -d * 0.5 + d * i / nz
		for sx in [-1.0, 1.0]:
			scatola(Vector3(0.08, muro_h, 0.18), Vector3(sx * (w * 0.5 + 0.02), 0.45 + muro_h * 0.5, z), travi, g)
	for y in [0.45 + muro_h - 0.12, 0.45 + muro_h * 0.52]:
		scatola(Vector3(w + 0.12, 0.2, d + 0.12), Vector3(0, y, 0), travi, g)
	# porta scorrevole e finestre a grata
	scatola(Vector3(1.5, 2.1, 0.1), Vector3(0, 0.45 + 1.05, d * 0.5 + 0.06), mat(Color(0.30, 0.18, 0.10), 0.7), g)
	scatola(Vector3(0.06, 2.1, 0.12), Vector3(0, 0.45 + 1.05, d * 0.5 + 0.07), travi, g)
	var carta := lume(Color(1.0, 0.8, 0.5), 2.4, 0.3)        # le finestre si accendono al tramonto
	for sx in [-1.0, 1.0]:
		if w > 5.0:
			var fx: float = sx * (w * 0.5 - 1.3)
			scatola(Vector3(1.1, 0.9, 0.08), Vector3(fx, 0.45 + muro_h * 0.62, d * 0.5 + 0.05), carta, g)
			for k in range(-1, 2):
				scatola(Vector3(0.05, 0.9, 0.1), Vector3(fx + k * 0.3, 0.45 + muro_h * 0.62, d * 0.5 + 0.06), travi, g)
	var t := tetto(w, d, tetto_h, 1.25, tetto_col, 0.55, accento.a > 0.0)
	t.position.y = 0.45 + muro_h
	g.add_child(t)
	if accento.a > 0.0:
		# tendina divisa sopra la porta, insegna verticale accanto, lanterne di carta appese alla gronda
		var y_porta := 0.45 + 2.1
		for k in range(4):
			scatola(Vector3(0.36, 0.62, 0.03), Vector3(-0.57 + k * 0.38, y_porta - 0.25, d * 0.5 + 0.13), mat(accento.darkened(0.2), 0.9), g)
		scatola(Vector3(1.7, 0.08, 0.08), Vector3(0, y_porta + 0.08, d * 0.5 + 0.14), travi, g)
		insegna(Vector3(1.3, 0.45 + muro_h * 0.55, d * 0.5 + 0.08), accento, g)
		for sx in [-1.0, 1.0]:
			lanterna_carta(Vector3(sx * (w * 0.5 + 0.55), 0.45 + muro_h - 0.05, d * 0.5 + 0.75), CARTA, g, 0.8)
	return g


## Pagoda a tre piani con colonne laccate e pinnacolo dorato.
static func pagoda(lato: float, tetto_col: Color, accento: Color) -> Node3D:
	var g := Node3D.new()
	scatola(Vector3(lato + 2.4, 0.5, lato + 2.4), Vector3(0, 0.25, 0), pietra(PIETRA), g)
	scatola(Vector3(lato + 1.2, 0.35, lato + 1.2), Vector3(0, 0.67, 0), pietra(PIETRA.lightened(0.1)), g)
	var y := 0.85
	var lacca := mat(accento.darkened(0.15), 0.45)
	for piano in range(3):
		var l := lato * (1.0 - 0.24 * piano)
		var hm := 3.2 - 0.5 * piano
		scatola(Vector3(l * 0.86, hm, l * 0.86), Vector3(0, y + hm * 0.5, 0), intonaco(INTONACO), g)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				cilindro(0.2, 0.22, hm, Vector3(sx * l * 0.47, y + hm * 0.5, sz * l * 0.47), lacca, g, 10)
		scatola(Vector3(l + 0.1, 0.26, l + 0.1), Vector3(0, y + hm - 0.13, 0), lacca, g)
		for lato_k in range(4):
			var parete := Node3D.new()
			parete.rotation.y = lato_k * PI * 0.5
			parete.position.y = y
			g.add_child(parete)
			_parete_pagoda(parete, l, hm, piano, lato_k == 0, lacca)
		var sporto := 1.5 - 0.2 * piano
		var t := tetto(l, l, 1.5 if piano < 2 else 2.4, sporto, tetto_col, 0.8, true)
		t.position.y = y + hm
		g.add_child(t)
		if piano < 2:
			var e := l * 0.5 + sporto - 0.35
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					lanterna_carta(Vector3(sx * e, y + hm + 0.55, sz * e), CARTA, g, 0.9 - piano * 0.15)
		y += hm + (0.75 if piano < 2 else 2.4)
	cilindro(0.06, 0.16, 2.2, Vector3(0, y + 1.0, 0), mat(ORO, 0.3, 0.9), g, 8)
	for k in range(3):
		cilindro(0.3 - k * 0.07, 0.3 - k * 0.07, 0.07, Vector3(0, y + 0.5 + k * 0.45, 0), mat(ORO, 0.3, 0.9), g, 12)
	# stendardi lunghi ai lati del portone (appesi alla trave, dentro la pianta della pagoda)
	for sx in [-1.0, 1.0]:
		stendardo(Vector3(sx * lato * 0.3, 0.85 + 3.0, lato * 0.43 + 0.12), 2.2, accento, g)
	return g


## Una parete di pagoda, sul lato +Z: tre campate fra montanti laccati, zoccolo di tavole, finestre di carta a grata che di notte si accendono; al pianterreno
## davanti c'è la porta a due ante, ai piani alti la balaustra; sotto la gronda le mensole a incastro.
static func _parete_pagoda(g: Node3D, l: float, hm: float, piano: int, con_porta: bool, lacca: Material) -> void:
	var travi := legno(LEGNO)
	var carta := lume(Color(1.0, 0.68, 0.34), 1.25, 0.4)
	var z := l * 0.43
	var campata := l * 0.86 / 3.0
	for i in range(4):
		var x := -l * 0.43 + campata * i
		if i == 1 or i == 2:
			scatola(Vector3(0.2, hm, 0.16), Vector3(x, hm * 0.5, z + 0.05), lacca, g)
		# le mensole: tre pezzi incrociati, ognuno più largo di quello sotto
		scatola(Vector3(0.24, 0.15, 0.44), Vector3(x, hm - 0.50, z + 0.20), travi, g)
		scatola(Vector3(0.62, 0.13, 0.20), Vector3(x, hm - 0.37, z + 0.30), lacca, g)
		scatola(Vector3(0.24, 0.13, 0.78), Vector3(x, hm - 0.25, z + 0.36), travi, g)
	for i in range(3):
		var x := -l * 0.43 + campata * (i + 0.5)
		var largo := campata - 0.30
		if con_porta and piano == 0 and i == 1:
			for sx in [-1.0, 1.0]:
				var xa: float = x + sx * largo * 0.25
				scatola(Vector3(largo * 0.5 - 0.03, 2.35, 0.10), Vector3(xa, 1.18, z + 0.07), mat(Color(0.30, 0.10, 0.07), 0.55), g)
				for yy in [0.42, 1.12, 1.86]:
					scatola(Vector3(largo * 0.5 - 0.16, 0.05, 0.03), Vector3(xa, yy, z + 0.13), mat(ORO, 0.4, 0.8), g)
				cilindro(0.07, 0.07, 0.05, Vector3(x + sx * 0.12, 1.2, z + 0.14), mat(ORO, 0.35, 0.9), g, 10).rotation.x = PI * 0.5
			scatola(Vector3(largo + 0.1, 0.14, 0.2), Vector3(x, 2.43, z + 0.06), lacca, g)
			continue
		var zoccolo := hm * 0.26
		scatola(Vector3(largo, zoccolo, 0.08), Vector3(x, zoccolo * 0.5, z + 0.03), travi, g)
		scatola(Vector3(largo + 0.06, 0.09, 0.14), Vector3(x, zoccolo + 0.04, z + 0.05), lacca, g)
		var alta := hm - zoccolo - 0.78
		var cy := zoccolo + 0.09 + alta * 0.5
		scatola(Vector3(largo - 0.10, alta, 0.05), Vector3(x, cy, z + 0.02), carta, g)
		for k in range(1, 5):
			scatola(Vector3(0.045, alta, 0.05), Vector3(x + (k / 5.0 - 0.5) * largo, cy, z + 0.055), travi, g)
		for k in range(1, 4):
			scatola(Vector3(largo - 0.10, 0.045, 0.05), Vector3(x, cy + (k / 4.0 - 0.5) * alta, z + 0.055), travi, g)
		for sx in [-1.0, 1.0]:
			scatola(Vector3(0.09, alta + 0.06, 0.09), Vector3(x + sx * (largo * 0.5 - 0.02), cy, z + 0.05), travi, g)
	if piano > 0:
		# la balaustra attorno al piano
		var fuori := z + 0.46
		scatola(Vector3(l * 0.86 + 1.1, 0.10, 0.62), Vector3(0, 0.16, z + 0.28), travi, g)
		for yy in [0.42, 0.78]:
			scatola(Vector3(fuori * 2.0, 0.07, 0.07), Vector3(0, yy, fuori), lacca, g)
		for i in range(7):
			scatola(Vector3(0.08, 0.68, 0.08), Vector3((i / 6.0 - 0.5) * fuori * 2.0, 0.50, fuori), lacca, g)


## Fucina: casa bassa con camino e bagliore del fuoco.
static func fucina(w: float, d: float, tetto_col: Color, accento := Color(0, 0, 0, 0)) -> Node3D:
	var g := casa(w, d, tetto_col, 2.6, 2.0, accento)
	scatola(Vector3(1.1, 5.6, 1.1), Vector3(w * 0.5 - 1.0, 2.8, -d * 0.5 + 1.0), pietra(PIETRA.darkened(0.2)), g)
	scatola(Vector3(1.6, 0.9, 1.0), Vector3(-w * 0.5 + 1.6, 0.9, d * 0.5 + 1.2), mat(Color(0.12, 0.12, 0.13), 0.5, 0.6), g)   # incudine
	scatola(Vector3(1.2, 0.7, 1.2), Vector3(w * 0.5 - 1.2, 0.8, d * 0.5 + 1.2), mat(Color(1.0, 0.45, 0.1), 0.6, 0.0, 3.0), g)  # braci
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.55, 0.2)
	l.light_energy = 2.5
	l.omni_range = 9.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	l.distance_fade_length = 15.0
	l.position = Vector3(w * 0.5 - 1.2, 1.8, d * 0.5 + 1.4)
	g.add_child(l)
	return g


## Bancarella del mercato: banco, quattro pali e telo colorato.
static func bancarella(telo: Color, ruolo := "") -> Node3D:
	var g := Node3D.new()
	var travi := legno(Color(0.36, 0.24, 0.14))
	scatola(Vector3(4.0, 0.95, 1.4), Vector3(0, 0.48, 0), travi, g)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			scatola(Vector3(0.12, 2.9, 0.12), Vector3(sx * 1.95, 1.45, sz * 0.75), travi, g)
	var t := scatola(Vector3(4.6, 0.08, 2.4), Vector3(0, 2.95, 0.15), mat(telo, 0.9), g)
	t.rotation.x = 0.18
	# balza del telo con frangia a denti sul davanti
	scatola(Vector3(4.6, 0.32, 0.04), Vector3(0, 2.62, 1.32), mat(telo.darkened(0.25), 0.9), g)
	for k in range(9):
		scatola(Vector3(0.24, 0.16, 0.035), Vector3(-2.0 + k * 0.5, 2.4, 1.33), mat(telo.darkened(0.25), 0.9), g).rotation.z = PI / 4.0
	merci(ruolo, g)
	lanterna_carta(Vector3(1.85, 2.75, 1.15), CARTA, g, 0.7)
	# una lanterna sotto il telo: di notte i banchi erano sagome nere, con chi vende
	lanterna_carta(Vector3(-0.7, 2.86, -0.25), CARTA, g, 0.8)
	luce_notte(Vector3(-0.7, 2.25, -0.35), Color(1.0, 0.68, 0.36), 3.0, 6.5, g)
	return g


static func pozzo() -> Node3D:
	var g := Node3D.new()
	cilindro(1.25, 1.3, 0.95, Vector3(0, 0.47, 0), pietra(PIETRA), g, 14)
	cilindro(0.95, 0.95, 0.06, Vector3(0, 0.82, 0), mat(Color(0.05, 0.12, 0.16), 0.1), g, 14)
	for sx in [-1.0, 1.0]:
		scatola(Vector3(0.16, 2.6, 0.16), Vector3(sx * 1.15, 1.3, 0), legno(LEGNO), g)
	var t := tetto(2.2, 1.2, 0.7, 0.4, Color(0.25, 0.14, 0.1), 0.2)
	t.position.y = 2.6
	g.add_child(t)
	return g


## Luce vera di una lanterna: di giorno quasi spenta, di notte piena (gruppo `luci_notte`, tenebra.gd); si spegne da lontano,
## perché ogni luce accesa costa.
static func luce_notte(pos: Vector3, colore: Color, energia: float, raggio: float, genitore: Node3D) -> OmniLight3D:
	var l := OmniLight3D.new()
	# schiarita: i colori delle luci si leggono come quelli di una foto, e l'arancio di una lanterna in luce vera è quasi rosso
	# (sulla pelle di chi sta dietro un banco non restava altro). Il terreno il suo tepore lo riprende da sé (`di_lume`)
	l.light_color = colore.lerp(Color(1.0, 0.93, 0.82), 0.48)
	l.light_energy = energia
	l.omni_range = raggio
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	l.distance_fade_length = 15.0
	l.position = pos
	l.set_meta("energia", energia)
	l.add_to_group("luci_notte")
	genitore.add_child(l)
	return l


## La carta con la candela dietro (lanternina.gdshader), per le lanterne a quattro facce: un materiale per colore.
static func carta_accesa(c: Color) -> ShaderMaterial:
	var k := "carta|" + c.to_html()
	if not _lumi.has(k):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/lanternina.gdshader")
		m.set_shader_parameter("colore", c)
		_lumi[k] = m
	return _lumi[k]


## Lanterna di pietra con la fiamma accesa (con_luce: anche la luce vera, e le falene attorno): due gradini, il fusto, la gabbia con la carta dentro, il tettuccio largo e il pomo.
## (Era un cubo color crema fra due scatole.) Chi la posa può storcerla: sono lì da sempre.
static func lanterna(con_luce: bool) -> Node3D:
	var g := Node3D.new()
	var chiara := pietra(PIETRA.darkened(0.10))
	var scura := pietra(PIETRA.darkened(0.34))
	scatola(Vector3(0.80, 0.16, 0.80), Vector3(0, 0.06, 0), scura, g)
	scatola(Vector3(0.58, 0.16, 0.58), Vector3(0, 0.20, 0), chiara, g)
	cilindro(0.125, 0.175, 1.06, Vector3(0, 0.80, 0), chiara, g, 6)
	cilindro(0.175, 0.175, 0.09, Vector3(0, 0.84, 0), scura, g, 6)
	cilindro(0.36, 0.20, 0.13, Vector3(0, 1.385, 0), scura, g, 6)
	scatola(Vector3(0.60, 0.09, 0.60), Vector3(0, 1.49, 0), chiara, g)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			scatola(Vector3(0.085, 0.38, 0.085), Vector3(sx * 0.175, 1.72, sz * 0.175), scura, g)
	var carta := cilindro(0.215, 0.215, 0.36, Vector3(0, 1.72, 0), carta_accesa(Color(1.0, 0.66, 0.30)), g, 4)
	carta.rotation.y = PI / 4.0
	carta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scatola(Vector3(0.50, 0.07, 0.50), Vector3(0, 1.94, 0), scura, g)
	cilindro(0.20, 0.64, 0.24, Vector3(0, 2.09, 0), chiara, g, 4).rotation.y = PI / 4.0
	cilindro(0.66, 0.60, 0.06, Vector3(0, 1.985, 0), scura, g, 4).rotation.y = PI / 4.0
	cilindro(0.10, 0.17, 0.10, Vector3(0, 2.25, 0), scura, g, 6)
	cilindro(0.015, 0.105, 0.20, Vector3(0, 2.38, 0), chiara, g, 6)
	if con_luce:
		luce_notte(Vector3(0, 1.8, 0), Color(1.0, 0.66, 0.3), 3.2, 9.0, g)
		g.add_child(falene(Vector3(0, 1.85, 0)))
	return g


## Tratto di mura: pietra in basso, intonaco e copertura a coppi.
static func tratto_mura(larghezza: float, tetto_col: Color) -> Node3D:
	var g := Node3D.new()
	scatola(Vector3(larghezza, 1.8, 1.55), Vector3(0, 0.9, 0), pietra(PIETRA), g)
	scatola(Vector3(larghezza + 0.02, 0.14, 1.62), Vector3(0, 1.82, 0), pietra(PIETRA.darkened(0.2)), g)
	scatola(Vector3(larghezza, 2.7, 1.1), Vector3(0, 3.2, 0), intonaco(INTONACO.darkened(0.08)), g)
	scatola(Vector3(larghezza + 0.02, 0.2, 1.2), Vector3(0, 4.45, 0), legno(LEGNO), g)
	var t := tetto(larghezza + 0.1, 1.2, 0.6, 0.35, tetto_col, 0.0)
	t.position.y = 4.55
	g.add_child(t)
	return g


## Porta del villaggio: due colonne laccate e un tetto sopra l'architrave.
static func porta(luce: float, tetto_col: Color, accento: Color) -> Node3D:
	var g := Node3D.new()
	var lacca := mat(accento.darkened(0.1), 0.45)
	var bronzo := mat(BRONZO, 0.4, 0.7)
	var oro := mat(ORO, 0.35, 0.8)
	for sx in [-1.0, 1.0]:
		cilindro(0.45, 0.5, 6.4, Vector3(sx * luce * 0.5, 3.2, 0), lacca, g, 12)
		scatola(Vector3(1.3, 0.5, 1.3), Vector3(sx * luce * 0.5, 0.25, 0), pietra(PIETRA), g)
		scatola(Vector3(1.05, 0.3, 1.05), Vector3(sx * luce * 0.5, 0.62, 0), pietra(PIETRA.lightened(0.1)), g)
		for y in [0.85, 4.35]:
			cilindro(0.53, 0.53, 0.16, Vector3(sx * luce * 0.5, y, 0), bronzo, g, 12)
	scatola(Vector3(luce + 2.6, 0.5, 0.6), Vector3(0, 5.6, 0), lacca, g)
	scatola(Vector3(luce + 2.7, 0.08, 0.66), Vector3(0, 5.88, 0), oro, g)
	scatola(Vector3(luce + 1.2, 0.36, 0.5), Vector3(0, 4.7, 0), lacca, g)
	# targa: cornice d'oro, fondo scuro, emblema a disco (nessuna scritta vera)
	scatola(Vector3(2.6, 1.0, 0.12), Vector3(0, 5.15, 0), oro, g)
	scatola(Vector3(2.4, 0.8, 0.16), Vector3(0, 5.15, 0), mat(Color(0.1, 0.08, 0.07), 0.6), g)
	for sz in [-1.0, 1.0]:
		var em := cilindro(0.28, 0.28, 0.03, Vector3(0, 5.15, sz * 0.09), oro, g, 12)
		em.rotation.x = PI / 2.0
		for sx in [-1.0, 1.0]:
			scatola(Vector3(0.5, 0.06, 0.03), Vector3(sx * 0.7, 5.15, sz * 0.09), oro, g)
	# mensole a grappolo sotto la gronda
	var nm := maxi(3, int(luce / 1.4))
	for k in range(nm + 1):
		var x := lerpf(-luce * 0.5 - 0.8, luce * 0.5 + 0.8, float(k) / nm)
		scatola(Vector3(0.3, 0.18, 0.75), Vector3(x, 6.0, 0), lacca, g)
		scatola(Vector3(0.42, 0.14, 0.95), Vector3(x, 6.2, 0), legno(LEGNO), g)
		scatola(Vector3(0.25, 0.12, 0.25), Vector3(x, 6.33, 0), oro, g)
	var t := tetto(luce + 2.0, 1.6, 1.3, 1.0, tetto_col, 0.7, true)
	t.position.y = 6.4
	g.add_child(t)
	# secondo tetto, più piccolo, sopra il centro
	if luce >= 5.0:
		scatola(Vector3(luce * 0.42, 0.9, 0.8), Vector3(0, 7.85, 0), lacca, g)
		scatola(Vector3(luce * 0.42 + 0.1, 0.12, 0.86), Vector3(0, 8.32, 0), oro, g)
		var t2 := tetto(luce * 0.42, 0.8, 0.8, 0.7, tetto_col, 0.5, true)
		t2.position.y = 8.3
		g.add_child(t2)
	return g


# ------------------------------------------------------------------ dettagli dei villaggi
## Lanterna di carta appesa: corpo bombato luminoso, coperchi di legno, nappa. pos = punto d'aggancio (in alto).
## Falene attorno a una luce: pochi puntini chiari che le girano intorno, solo di notte (gruppo «falene»: le accende
## tenebra.gd) e solo da vicino.
static var _mesh_falena: QuadMesh
static func falene(pos: Vector3) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 6
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.emitting = false
	p.position = pos
	p.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
	p.visibility_range_end = 38.0
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.55
	pm.direction = Vector3(1, 0.2, 0)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3.ZERO
	pm.radial_accel_min = -2.2          # tornano verso la luce: restano a girarle intorno
	pm.radial_accel_max = -1.2
	pm.tangential_accel_min = -1.0
	pm.tangential_accel_max = 1.0
	p.process_material = pm
	if _mesh_falena == null:
		_mesh_falena = QuadMesh.new()
		_mesh_falena.size = Vector2(0.085, 0.085)
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/falena.gdshader")
		_mesh_falena.material = m
	p.draw_pass_1 = _mesh_falena
	p.add_to_group("falene")
	return p


static func lanterna_carta(pos: Vector3, colore: Color, genitore: Node3D, scala := 1.0) -> void:
	var legno_s := mat(Color(0.14, 0.08, 0.05), 0.6)
	var corpo := MeshInstance3D.new()
	var sf := SphereMesh.new()
	sf.radius = 0.24 * scala
	sf.height = 0.56 * scala
	sf.radial_segments = 14          # (con otto lati da vicino si vedevano gli spigoli)
	sf.rings = 7
	corpo.mesh = sf
	corpo.material_override = lume(colore, 2.4, 0.3)
	corpo.position = pos + Vector3(0, -0.42 * scala, 0)
	corpo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	genitore.add_child(corpo)
	# coperchi e nappa non fanno ombra (materiali solo loro: la fusione non si divide)
	for pezzo in [cilindro(0.01, 0.01, 0.14 * scala, pos + Vector3(0, -0.07 * scala, 0), legno_s, genitore, 3),
			cilindro(0.11 * scala, 0.13 * scala, 0.06 * scala, pos + Vector3(0, -0.16 * scala, 0), legno_s, genitore, 6),
			cilindro(0.13 * scala, 0.11 * scala, 0.06 * scala, pos + Vector3(0, -0.69 * scala, 0), legno_s, genitore, 6),
			cilindro(0.025 * scala, 0.05 * scala, 0.22 * scala, pos + Vector3(0, -0.83 * scala, 0), mat(Color(0.7, 0.14, 0.08), 0.9), genitore, 4)]:
		pezzo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _corda: ShaderMaterial = null
## Filo teso fra due punti con lanterne appese (catenaria approssimata a tratti dritti).
## luci: quante luci vere sotto il filo, a distanze uguali (le lanterne di carta da sole non illuminano niente).
static func filo_lanterne(a: Vector3, b: Vector3, quante: int, colori: Array, genitore: Node3D, freccia := 0.6, luci := 0) -> void:
	if _corda == null:          # vicino alla visuale svanisce (shader/filo.gdshader)
		_corda = ShaderMaterial.new()
		_corda.shader = load("res://shader/filo.gdshader")
	var corda := _corda
	var tratti := 8
	var punto := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, freccia * 4.0 * t * (1.0 - t), 0)
	for k in range(tratti):
		var p0: Vector3 = punto.call(float(k) / tratti)
		var p1: Vector3 = punto.call(float(k + 1) / tratti)
		var seg := scatola(Vector3(0.045, 0.045, p0.distance_to(p1) + 0.02), Vector3.ZERO, corda, genitore)
		seg.transform = Transform3D(Basis.looking_at(p1 - p0, Vector3.UP), (p0 + p1) * 0.5)
	for k in range(quante):
		lanterna_carta(punto.call((k + 1.0) / (quante + 1.0)), colori[k % colori.size()], genitore, 0.75)
	for k in range(luci):
		luce_notte(punto.call((k + 0.5) / luci) - Vector3(0, 0.45, 0), Color(1.0, 0.66, 0.36), 2.6, 10.0, genitore)


## Insegna verticale di legno con pannello laccato e segni dorati (motivo astratto, non scrittura vera).
static func insegna(pos: Vector3, accento: Color, genitore: Node3D) -> void:
	scatola(Vector3(0.62, 1.5, 0.08), pos, legno(LEGNO), genitore)
	scatola(Vector3(0.48, 1.32, 0.04), pos + Vector3(0, 0, 0.045), mat(accento.darkened(0.35), 0.5), genitore)
	var oro := mat(ORO, 0.35, 0.8)
	for k in range(3):
		var y := 0.4 - k * 0.42
		scatola(Vector3(0.26, 0.05, 0.02), pos + Vector3(0, y + 0.08, 0.07), oro, genitore)
		scatola(Vector3(0.05, 0.22, 0.02), pos + Vector3(-0.05 + (k % 2) * 0.1, y - 0.02, 0.07), oro, genitore)
		scatola(Vector3(0.14, 0.04, 0.02), pos + Vector3(0.04, y - 0.1, 0.07), oro, genitore)


## Asta piantata a terra con un gonfalone lungo che si muove al vento (portali, arena, accampamenti): `pos` è il piede, `verso` da che parte pende.
static func gonfalone(pos: Vector3, alta: float, accento: Color, genitore: Node3D, largo := 1.05, lungo := 3.6, logoro := 0.08, segno := 1.0, verso := 1.0) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	genitore.add_child(g)
	var m := legno(LEGNO)
	var oro := mat(ORO, 0.35, 0.8)
	cilindro(0.055, 0.085, alta, Vector3(0, alta * 0.5, 0), m, g, 10)
	cilindro(0.16, 0.22, 0.3, Vector3(0, 0.12, 0), pietra(PIETRA), g, 10)
	cilindro(0.032, 0.032, largo + 0.3, Vector3(verso * (largo * 0.5 + 0.04), alta - 0.42, 0), m, g, 8).rotation.z = PI / 2.0
	cilindro(0.1, 0.1, 0.06, Vector3(0, alta, 0), oro, g, 12)
	cilindro(0.0, 0.07, 0.44, Vector3(0, alta + 0.24, 0), oro, g, 8)
	Drappo.crea(g, Vector3(verso * (largo * 0.5 + 0.10), alta - 0.44, 0), largo, lungo, accento, logoro, segno)
	return g


## Stendardo appeso a un'asta orizzontale (torri, pagode): telo nel colore del regno, bordo e disco d'oro, due code.
## La faccia guarda +z del genitore.
static func stendardo(pos: Vector3, alto: float, accento: Color, genitore: Node3D) -> void:
	var asta := cilindro(0.045, 0.045, 1.3, pos, legno(LEGNO), genitore, 8)
	asta.rotation.z = PI / 2.0
	var oro := mat(ORO, 0.35, 0.8)
	for sx in [-1.0, 1.0]:
		var pomo := MeshInstance3D.new()
		var sfera := SphereMesh.new()
		sfera.radius = 0.08
		sfera.height = 0.16
		sfera.radial_segments = 12
		sfera.rings = 6
		pomo.mesh = sfera
		pomo.material_override = oro
		pomo.position = pos + Vector3(sx * 0.68, 0, 0)
		genitore.add_child(pomo)
	Drappo.crea(genitore, pos + Vector3(0, -0.03, 0.02), 1.05, alto + 0.55, accento, 0.06, 1.0)


## Torre ottagonale di pietra e intonaco con tetto ornato (sta sopra un ostacolo delle mura: raggio ≤ 2 m).
static func torre(alto: float, tetto_col: Color, accento: Color) -> Node3D:
	var g := Node3D.new()
	var travi := legno(LEGNO)
	cilindro(1.95, 2.05, 2.4, Vector3(0, 1.2, 0), pietra(PIETRA), g, 8).rotation.y = PI / 8.0
	cilindro(1.7, 1.8, alto - 2.4, Vector3(0, 2.4 + (alto - 2.4) * 0.5, 0), intonaco(INTONACO.darkened(0.05)), g, 8).rotation.y = PI / 8.0
	cilindro(1.95, 1.95, 0.22, Vector3(0, alto - 0.1, 0), travi, g, 8).rotation.y = PI / 8.0
	cilindro(1.85, 1.85, 0.16, Vector3(0, 2.45, 0), travi, g, 8).rotation.y = PI / 8.0
	var carta := lume(Color(1.0, 0.8, 0.5), 2.2, 0.3)
	for k in range(4):
		var a := TAU * k / 4.0
		var fin := scatola(Vector3(0.5, 0.75, 0.06), Vector3(sin(a) * 1.66, alto - 1.3, cos(a) * 1.66), carta, g)
		fin.rotation.y = a
		var tr := scatola(Vector3(0.06, 0.75, 0.08), Vector3(sin(a) * 1.7, alto - 1.3, cos(a) * 1.7), travi, g)
		tr.rotation.y = a
	var t := tetto(3.0, 3.0, 1.7, 0.75, tetto_col, 0.6, true)
	t.position.y = alto
	g.add_child(t)
	cilindro(0.04, 0.12, 1.2, Vector3(0, alto + 2.3, 0), mat(ORO, 0.3, 0.9), g, 6)
	for k in range(2):
		cilindro(0.18 - k * 0.05, 0.18 - k * 0.05, 0.05, Vector3(0, alto + 2.05 + k * 0.3, 0), mat(ORO, 0.3, 0.9), g, 8)
	return g


## Cassa di legno con fascia scura (pos = centro della base).
static func cassa(pos: Vector3, lato: float, rot: float, genitore: Node3D) -> void:
	var c := scatola(Vector3(lato, lato * 0.8, lato), pos + Vector3(0, lato * 0.4, 0), legno(Color(0.42, 0.29, 0.16)), genitore)
	c.rotation.y = rot
	var b := scatola(Vector3(lato + 0.03, 0.06, lato + 0.03), pos + Vector3(0, lato * 0.62, 0), legno(LEGNO), genitore)
	b.rotation.y = rot


## Botte con due cerchi di ferro (pos = centro della base).
static func botte(pos: Vector3, genitore: Node3D) -> void:
	cilindro(0.38, 0.38, 0.95, pos + Vector3(0, 0.48, 0), legno(Color(0.4, 0.26, 0.14)), genitore, 10)
	cilindro(0.33, 0.33, 0.02, pos + Vector3(0, 0.96, 0), legno(LEGNO), genitore, 10)
	for y in [0.18, 0.78]:
		cilindro(0.395, 0.395, 0.07, pos + Vector3(0, y, 0), mat(Color(0.16, 0.14, 0.13), 0.5, 0.6), genitore, 10)


## Albero in vaso (pino potato a nuvole): vaso di ceramica, tronco piegato, tre cuscini di aghi.
static func albero_vaso(pos: Vector3, seme: int, genitore: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seme
	cilindro(0.5, 0.36, 0.55, pos + Vector3(0, 0.28, 0), mat(Color(0.18, 0.28, 0.32), 0.35), genitore, 10)
	cilindro(0.52, 0.52, 0.06, pos + Vector3(0, 0.55, 0), mat(Color(0.14, 0.2, 0.24), 0.35), genitore, 10)
	var tronco := cilindro(0.07, 0.12, 1.3, pos + Vector3(0.1, 1.15, 0), legno(Color(0.3, 0.2, 0.13)), genitore, 6)
	tronco.rotation.z = rng.randf_range(-0.35, 0.35)
	var aghi := mat(Color(0.17, 0.3, 0.12), 0.9)
	for k in range(3):
		var a := rng.randf() * TAU
		var c := MeshInstance3D.new()
		var sf := SphereMesh.new()
		sf.radius = 0.42 - k * 0.07
		sf.height = 0.38 - k * 0.05
		sf.radial_segments = 10
		sf.rings = 4
		c.mesh = sf
		c.material_override = aghi
		c.position = pos + Vector3(sin(a) * 0.35 * (1 - k * 0.4), 1.55 + k * 0.38, cos(a) * 0.35 * (1 - k * 0.4))
		c.scale = Vector3(1.4, 1.0, 1.2)
		genitore.add_child(c)


## Lastricato della piazza: disco di lastre chiare con cordolo scuro e raggi (sottile: si cammina sopra come sul terreno).
static func piazzale(raggio: float, pos: Vector3, genitore: Node3D) -> void:
	cilindro(raggio, raggio, 0.06, pos + Vector3(0, 0.02, 0), pietra(PIETRA.lightened(0.18)), genitore, 40)
	var scura := pietra(PIETRA.darkened(0.15))
	var anello := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = raggio - 0.45
	tor.outer_radius = raggio + 0.1
	tor.rings = 40
	tor.ring_segments = 4
	anello.mesh = tor
	anello.material_override = scura
	anello.position = pos + Vector3(0, 0.04, 0)
	anello.scale = Vector3(1, 0.22, 1)
	genitore.add_child(anello)
	for k in range(8):
		var a := TAU * k / 8.0
		var r := scatola(Vector3(0.35, 0.04, raggio - 1.9), pos + Vector3(sin(a), 0, cos(a)) * (raggio * 0.5 + 0.7) + Vector3(0, 0.06, 0), scura, genitore)
		r.rotation.y = a


## Elemento al centro della piazza, diverso per regno (sta dentro l'ostacolo del vecchio pozzo, raggio 1,3 m).
static func centro_piazza(regno: String, accento: Color) -> Node3D:
	var g := Node3D.new()
	var oro := mat(ORO, 0.3, 0.85)
	cilindro(1.25, 1.3, 0.5, Vector3(0, 0.25, 0), pietra(PIETRA.lightened(0.05)), g, 8).rotation.y = PI / 8.0
	cilindro(1.05, 1.15, 0.2, Vector3(0, 0.6, 0), pietra(PIETRA.darkened(0.1)), g, 8).rotation.y = PI / 8.0
	match regno:
		"fenice":
			# braciere sacro: tre fenici di bronzo spalla a spalla reggono la conca con le ali alzate (scolpite: statue.glb)
			Statue.crea("braciere_fenice", {"colore": BRONZO, "metallo": 1.0, "altro": ORO, "altro_metallo": 0.9, "altro_luce": Color(1.0, 0.55, 0.15), "forza_luce": 0.5, "verderame": 0.25, "muschio": 0.0, "colature": 0.3, "crepe": 0.0,
				"fiamma": Vector4(0, 1.75, 0, 1.75), "fiamma_colore": Color(1.0, 0.52, 0.18)}, g, Vector3(0, 0.7, 0))
			var braci := cilindro(0.78, 0.6, 0.1, Vector3(0, 2.08, 0), mat(Color(1.0, 0.42, 0.1), 0.6, 0.0, 4.0), g, 16)
			braci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# il fuoco del giuramento: vivo, come quello dei falò (fuoco.gd); la pozza di luce la fa la pietra della piazza
			var fuoco := Fuoco.crea(0.92, "fuoco", false, 17.0, 5.0)
			fuoco.position = Vector3(0, 2.12, 0)
			fuoco.chiazza.free()
			fuoco.chiazza = null
			fuoco.add_to_group("fuochi")          # si sente scoppiettare (ambiente_sonoro.gd)
			g.add_child(fuoco)
		"tigre":
			# la tigre che scende dal monte: pietra chiara, le strisce incise e scure (scolpita: statue.glb); ceri sulla rupe
			Statue.crea("tigre", {"colore": Color(0.52, 0.50, 0.46), "rupe": Color(0.31, 0.30, 0.32), "altro": Color(0.055, 0.055, 0.065), "altro_metallo": 0.0, "muschio": 0.45, "colature": 0.45, "crepe": 0.35}, g, Vector3(0, 0.62, 0))
			var occhio := SphereMesh.new()
			occhio.radius = 0.5
			occhio.height = 1.0
			occhio.radial_segments = 12
			occhio.rings = 6
			occhio.material = lume(Color(1.0, 0.72, 0.2), 5.0, 0.8)
			for q in [Vector3(-0.131, 2.931, 1.082), Vector3(0.109, 2.931, 1.039)]:
				var o := MeshInstance3D.new()
				o.mesh = occhio
				o.position = q
				o.scale = Vector3(0.062, 0.036, 0.05)
				o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				g.add_child(o)
			for q in [[-0.74, 0.60, 0.84, 0.2], [-0.58, 0.74, 0.82, 0.13], [0.0, 0.92, 0.77, 0.17], [0.60, 0.88, 0.82, 0.25], [0.76, 0.76, 0.83, 0.12]]:      # sul gradino basso della rupe
				candela(Vector3(float(q[0]), 0.62 + float(q[2]), float(q[1])), float(q[3]), g)
			luce_notte(Vector3(0, 2.6, 1.5), Color(1.0, 0.72, 0.38), 3.4, 10.0, g)
		_:
			# fontana del drago: vasca d'acqua, il drago di giada attorno alla rupe, la perla davanti al muso
			cilindro(0.98, 0.98, 0.04, Vector3(0, 0.72, 0), mat(Color(0.12, 0.3, 0.32), 0.05, 0.3), g, 16)
			var tinta := accento.lerp(Color(0.2, 0.55, 0.4), 0.5)
			var giada := mat(tinta.darkened(0.4), 0.35, 0.1)
			# il drago s'avvolge alla rupe che esce dalle onde (scolpito: statue.glb) e insegue la perla
			Statue.crea("fonte_drago", {"colore": tinta.darkened(0.08), "rupe": Color(0.30, 0.31, 0.35), "lucida": 0.9, "altro": ORO, "altro_metallo": 0.85, "muschio": 0.2, "colature": 0.35, "crepe": 0.12}, g, Vector3(0, 0.72, 0))
			var perla := MeshInstance3D.new()
			var sf := SphereMesh.new()
			sf.radius = 0.16
			sf.height = 0.32
			sf.radial_segments = 28
			sf.rings = 14
			perla.mesh = sf
			perla.material_override = lume(Color(0.62, 1.0, 0.86), 1.3, 0.30)
			perla.position = Vector3(0, 3.46, 1.50)
			g.add_child(perla)
			luce_notte(Vector3(0, 3.4, 1.6), Color(0.55, 1.0, 0.84), 3.0, 11.0, g)
			for k in range(4):
				var a := TAU * k / 4.0 + PI / 4.0
				var bocca := cilindro(0.06, 0.09, 0.2, Vector3(sin(a) * 1.15, 0.62, cos(a) * 1.15), giada, g, 6)
				bocca.rotation = Vector3(cos(a) * 1.2, 0, -sin(a) * 1.2)
	return g


## Merci sopra il banco di una bancarella (stanno dentro l'ostacolo del banco; coordinate della bancarella).
static func merci(ruolo: String, genitore: Node3D) -> void:
	var metallo := mat(Color(0.62, 0.64, 0.66), 0.3, 0.85)
	match ruolo:
		"armi":
			for k in range(3):
				var x := -1.3 + k * 1.3
				var rot := 0.5 - k * 0.5
				scatola(Vector3(0.06, 0.03, 1.0), Vector3(x, 1.0, 0.0), metallo, genitore).rotation.y = rot
				scatola(Vector3(0.25, 0.05, 0.06), Vector3(x + sin(rot) * 0.5, 1.02, cos(rot) * 0.5), mat(ORO, 0.35, 0.8), genitore).rotation.y = rot
			for sx in [-1.0, 1.0]:
				var scudo := cilindro(0.38, 0.38, 0.06, Vector3(sx * 1.55, 1.5, -0.62), legno(Color(0.5, 0.18, 0.12)), genitore, 12)
				scudo.rotation.x = PI / 2.0 - 0.15
				cilindro(0.12, 0.12, 0.08, Vector3(sx * 1.55, 1.5, -0.58), metallo, genitore, 8).rotation.x = PI / 2.0 - 0.15
			# rastrelliera con lance dietro il banco
			scatola(Vector3(1.4, 0.08, 0.08), Vector3(0, 1.8, -0.64), legno(LEGNO), genitore)
			for k in range(4):
				cilindro(0.025, 0.025, 1.9, Vector3(-0.5 + k * 0.33, 1.9, -0.6), legno(Color(0.36, 0.24, 0.14)), genitore, 4)
				cilindro(0.0, 0.05, 0.25, Vector3(-0.5 + k * 0.33, 2.95, -0.6), metallo, genitore, 4)
		_:
			var cesta := legno(Color(0.6, 0.45, 0.22))
			var tinte := [Color(0.25, 0.5, 0.18), Color(0.6, 0.15, 0.12), Color(0.82, 0.62, 0.2), Color(0.35, 0.55, 0.3)]
			for k in range(4):
				var x := -1.45 + k * 0.95
				cilindro(0.34, 0.26, 0.22, Vector3(x, 1.06, 0.15), cesta, genitore, 10)
				cilindro(0.3, 0.3, 0.06, Vector3(x, 1.18, 0.15), mat(tinte[k], 0.9), genitore, 10)
			for k in range(3):
				var x := -1.0 + k * 1.0
				cilindro(0.12, 0.16, 0.38, Vector3(x, 1.14, -0.42), mat(Color(0.62, 0.55, 0.42), 0.4), genitore, 8)
				cilindro(0.07, 0.07, 0.08, Vector3(x, 1.37, -0.42), mat(Color(0.3, 0.12, 0.08), 0.6), genitore, 6)
			# mazzi d'erbe appesi sotto il telo
			for k in range(5):
				var x := -1.6 + k * 0.8
				cilindro(0.008, 0.008, 0.3, Vector3(x, 2.62, 0.55), mat(Color(0.12, 0.08, 0.05), 0.9), genitore, 3)
				cilindro(0.11, 0.03, 0.35, Vector3(x, 2.32, 0.55), mat(tinte[k % 4].darkened(0.2), 0.9), genitore, 6)


# ------------------------------------------------------------------ fusione
## Firma di un materiale: due materiali con la stessa firma si disegnano insieme.
# ------------------------------------------------------------------ elementi nuovi dei villaggi
## Altarino degli antenati, campana del borgo, albero dei desideri (VILLAGE_LAYOUT.elementi). Il davanti è verso +z.
static func elemento(tipo: String, tetto_col: Color, accento: Color) -> Node3D:
	match tipo:
		"altarino": return altarino(tetto_col, accento)
		"campana": return campana(tetto_col, accento)
		"desideri": return albero_desideri(accento)
	return null


## Una candela: cera chiara e fiammella che si accende al tramonto.
static func candela(pos: Vector3, alta: float, genitore: Node3D) -> void:
	cilindro(0.035, 0.04, alta, pos + Vector3(0, alta * 0.5, 0), mat(Color(0.92, 0.88, 0.78), 0.7), genitore, 6).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cilindro(0.0, 0.028, 0.09, pos + Vector3(0, alta + 0.05, 0), lume(Color(1.0, 0.72, 0.3), 6.0, 1.2), genitore, 5).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Altarino degli antenati: gradini di pietra, una nicchia col suo tetto, la tavoletta, l'incenso, candele e offerte.
static func altarino(tetto_col: Color, accento: Color) -> Node3D:
	var g := Node3D.new()
	var sasso := pietra(PIETRA)
	var laccato := legno(Color(0.42, 0.08, 0.06))
	var oro := mat(Color(0.86, 0.68, 0.28), 0.35, 0.8)
	scatola(Vector3(2.4, 0.22, 1.9), Vector3(0, 0.11, 0), sasso, g)
	scatola(Vector3(1.9, 0.22, 1.4), Vector3(0, 0.33, -0.1), sasso, g)
	scatola(Vector3(1.5, 0.5, 0.9), Vector3(0, 0.69, -0.25), pietra(PIETRA.darkened(0.12)), g)
	# la nicchia: schienale, fianchi, tetto
	scatola(Vector3(1.3, 1.1, 0.08), Vector3(0, 1.49, -0.62), laccato, g)
	for sx in [-1.0, 1.0]:
		scatola(Vector3(0.1, 1.1, 0.62), Vector3(sx * 0.62, 1.49, -0.34), laccato, g)
		cilindro(0.05, 0.05, 1.1, Vector3(sx * 0.62, 1.49, -0.02), oro, g, 6)
	var t := tetto(1.5, 0.9, 0.55, 0.3, tetto_col, 0.22)
	t.position = Vector3(0, 2.04, -0.3)
	g.add_child(t)
	# la tavoletta degli antenati, col bordo d'oro e una fascia nel colore del regno
	scatola(Vector3(0.34, 0.72, 0.06), Vector3(0, 1.36, -0.5), mat(Color(0.1, 0.07, 0.06), 0.5), g)
	scatola(Vector3(0.38, 0.05, 0.07), Vector3(0, 1.74, -0.5), oro, g)
	scatola(Vector3(0.38, 0.05, 0.07), Vector3(0, 0.98, -0.5), oro, g)
	scatola(Vector3(0.1, 0.5, 0.065), Vector3(0, 1.36, -0.495), mat(accento, 0.6), g)
	# il braciere dell'incenso: tre bastoncini con la punta accesa
	cilindro(0.2, 0.13, 0.2, Vector3(0, 1.04, 0.0), mat(Color(0.5, 0.36, 0.16), 0.4, 0.7), g, 8)
	for k in range(3):
		var ba := cilindro(0.008, 0.008, 0.42, Vector3((k - 1) * 0.06, 1.33, 0.0), mat(Color(0.35, 0.2, 0.12), 0.8), g, 4)
		ba.rotation = Vector3(0.12 * (k - 1), 0, 0.14 * (k - 1))
		ba.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cilindro(0.012, 0.012, 0.03, Vector3((k - 1) * 0.085, 1.54, (k - 1) * -0.03), lume(Color(1.0, 0.45, 0.15), 7.0, 2.0), g, 4).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# candele sui gradini e sull'altare, offerte (arance e ciotole)
	var posti := [[-0.55, 0.94, 0.05, 0.22], [0.55, 0.94, 0.05, 0.26], [-0.38, 0.94, -0.3, 0.16], [0.38, 0.94, -0.3, 0.18],
			[-0.8, 0.44, 0.35, 0.2], [0.8, 0.44, 0.35, 0.16], [-0.5, 0.44, 0.45, 0.12], [0.5, 0.44, 0.45, 0.14], [-1.0, 0.22, 0.75, 0.18], [1.0, 0.22, 0.75, 0.2]]
	for p in posti:
		candela(Vector3(p[0], p[1], p[2]), p[3], g)
	for k in range(3):
		var arancia := MeshInstance3D.new()
		var sf := SphereMesh.new()
		sf.radius = 0.07
		sf.height = 0.13
		sf.radial_segments = 8
		sf.rings = 4
		arancia.mesh = sf
		arancia.material_override = mat(Color(0.95, 0.5, 0.1), 0.6)
		arancia.position = Vector3(-0.28 + (k % 2) * 0.13, 1.0 + (0.11 if k == 2 else 0.0), 0.28 - (0.06 if k == 2 else 0.0))
		g.add_child(arancia)
	cilindro(0.11, 0.07, 0.07, Vector3(0.3, 0.975, 0.28), mat(Color(0.85, 0.85, 0.8), 0.3), g, 8)
	# due lanterne di carta ai lati, su paletti
	for sx in [-1.0, 1.0]:
		cilindro(0.05, 0.06, 1.9, Vector3(sx * 1.0, 0.95, -0.55), laccato, g, 6)
		scatola(Vector3(0.5, 0.06, 0.06), Vector3(sx * 0.82, 1.86, -0.55), laccato, g)
		lanterna_carta(Vector3(sx * 0.62, 1.86, -0.55), CARTA, g, 0.7)
	luce_notte(Vector3(0, 1.3, 0.5), Color(1.0, 0.66, 0.34), 2.3, 7.0, g)
	return g


## La campana del borgo: quattro colonne laccate su un basamento, la tettoia, la campana di bronzo e il battente.
static func campana(tetto_col: Color, accento: Color) -> Node3D:
	var g := Node3D.new()
	var sasso := pietra(PIETRA)
	var laccato := legno(Color(0.5, 0.1, 0.07))
	var bronzo := mat(Color(0.36, 0.42, 0.3), 0.45, 0.75)
	var bronzo_chiaro := mat(Color(0.62, 0.5, 0.24), 0.4, 0.8)
	scatola(Vector3(3.4, 0.3, 3.4), Vector3(0, 0.15, 0), sasso, g)
	scatola(Vector3(2.9, 0.22, 2.9), Vector3(0, 0.41, 0), pietra(PIETRA.darkened(0.1)), g)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			cilindro(0.13, 0.15, 3.0, Vector3(sx * 1.15, 2.02, sz * 1.15), laccato, g, 8)
			scatola(Vector3(0.42, 0.14, 0.42), Vector3(sx * 1.15, 0.59, sz * 1.15), bronzo_chiaro, g)
	for z in [-1.15, 1.15]:
		scatola(Vector3(2.9, 0.2, 0.2), Vector3(0, 3.42, z), laccato, g)
	for x in [-1.15, 1.15]:
		scatola(Vector3(0.2, 0.2, 2.9), Vector3(x, 3.42, 0), laccato, g)
	scatola(Vector3(0.24, 0.24, 2.7), Vector3(0, 3.62, 0), laccato, g)         # la trave che regge la campana
	var t := tetto(3.0, 3.0, 1.25, 0.85, tetto_col, 0.5, true)
	t.position = Vector3(0, 3.52, 0)
	g.add_child(t)
	# la campana: corona, corpo svasato, labbro, fasce
	cilindro(0.1, 0.16, 0.22, Vector3(0, 3.38, 0), bronzo_chiaro, g, 8)
	cilindro(0.34, 0.5, 0.3, Vector3(0, 3.12, 0), bronzo, g, 14)
	cilindro(0.5, 0.56, 0.9, Vector3(0, 2.52, 0), bronzo, g, 14)
	cilindro(0.6, 0.62, 0.12, Vector3(0, 2.02, 0), bronzo_chiaro, g, 14)
	cilindro(0.515, 0.525, 0.07, Vector3(0, 2.86, 0), bronzo_chiaro, g, 14)
	cilindro(0.56, 0.565, 0.07, Vector3(0, 2.3, 0), mat(accento.darkened(0.15), 0.5, 0.3), g, 14)
	# il battente: un tronco appeso a due corde, pronto a colpire il fianco
	var tronco := cilindro(0.11, 0.11, 1.5, Vector3(1.35, 2.4, 0), legno(Color(0.36, 0.22, 0.12)), g, 8)
	tronco.rotation.z = PI / 2.0
	for dx in [0.85, 1.85]:
		var corda := cilindro(0.015, 0.015, 1.05, Vector3(dx, 2.94, 0), mat(Color(0.7, 0.6, 0.4), 0.9), g, 4)
		corda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scatola(Vector3(1.4, 0.12, 0.12), Vector3(1.35, 3.46, 0), laccato, g)
	# lanterne di carta alle colonne davanti e uno stendardo del regno dietro
	for sx in [-1.0, 1.0]:
		scatola(Vector3(0.06, 0.06, 0.5), Vector3(sx * 1.15, 3.05, 1.4), laccato, g)
		lanterna_carta(Vector3(sx * 1.15, 3.05, 1.6), CARTA, g, 0.8)
	luce_notte(Vector3(0, 2.9, 1.5), Color(1.0, 0.7, 0.4), 2.2, 8.0, g)
	return g


## L'albero dei desideri: un vecchio tronco spoglio in un'aiuola di pietra, carico di nastri rossi, strisce di carta coi
## voti e lumini che di notte si accendono.
static func albero_desideri(accento: Color) -> Node3D:
	var g := Node3D.new()
	var sasso := pietra(PIETRA)
	var scorza := legno(Color(0.2, 0.15, 0.13))
	cilindro(1.35, 1.45, 0.45, Vector3(0, 0.22, 0), sasso, g, 10)
	cilindro(1.15, 1.15, 0.08, Vector3(0, 0.46, 0), mat(Color(0.2, 0.16, 0.1), 0.95), g, 10)
	# tronco contorto a tre tratti e rami che si aprono
	var punti := [Vector3(0, 0.45, 0), Vector3(0.12, 1.5, 0.05), Vector3(-0.1, 2.5, -0.08), Vector3(0.05, 3.3, 0.04)]
	var raggi := [0.36, 0.28, 0.2, 0.13]
	for k in range(3):
		_ramo(punti[k], punti[k + 1], raggi[k], raggi[k + 1], scorza, g)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var nastro := mat(Color(0.78, 0.1, 0.08), 0.85)
	var carta := mat(Color(0.93, 0.89, 0.78), 0.9)
	var regno := mat(accento, 0.85)
	var lumi: Array[Color] = [Color(1.0, 0.72, 0.4), Color(1.0, 0.5, 0.65), Color(0.6, 0.85, 1.0)]
	for i in range(9):
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var da: Vector3 = punti[2 + (i % 2)] + Vector3(0, rng.randf_range(-0.5, 0.0), 0)
		var lung := rng.randf_range(1.5, 2.3)
		var meta := da + Vector3(cos(a) * lung * 0.55, lung * 0.45, sin(a) * lung * 0.55)
		var punta := meta + Vector3(cos(a + 0.3) * lung * 0.5, lung * 0.12, sin(a + 0.3) * lung * 0.5)
		_ramo(da, meta, 0.09, 0.06, scorza, g)
		_ramo(meta, punta, 0.06, 0.025, scorza, g)
		# appesi ai rami: nastri, strisce coi voti, lumini
		for j in range(5):
			var su := meta.lerp(punta, rng.randf()) if j % 2 == 0 else da.lerp(meta, rng.randf_range(0.4, 1.0))
			var lunga := rng.randf_range(0.35, 0.85)
			var m: Material = [nastro, carta, nastro, regno, carta][j]
			var st := scatola(Vector3(0.07, lunga, 0.012), su + Vector3(0, -lunga * 0.5 - 0.02, 0), m, g)
			st.rotation.y = rng.randf() * TAU
			st.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lp := meta.lerp(punta, 0.6) + Vector3(0, -0.45, 0)
		var filo := cilindro(0.006, 0.006, 0.4, lp + Vector3(0, 0.22, 0), mat(Color(0.1, 0.08, 0.06), 0.8), g, 3)
		filo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lumino := MeshInstance3D.new()
		var sf := SphereMesh.new()
		sf.radius = 0.085
		sf.height = 0.2
		sf.radial_segments = 8
		sf.rings = 3
		lumino.mesh = sf
		lumino.material_override = lume(lumi[i % 3], 4.5, 0.25)
		lumino.position = lp
		lumino.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(lumino)
	# nastri annodati attorno al tronco e candele sul bordo dell'aiuola
	cilindro(0.3, 0.33, 0.14, Vector3(0.08, 1.2, 0.03), nastro, g, 10)
	cilindro(0.25, 0.27, 0.1, Vector3(0.0, 1.9, 0.0), regno, g, 10)
	for k in range(7):
		var ca := TAU * k / 7.0 + 0.3
		candela(Vector3(cos(ca) * 1.22, 0.45, sin(ca) * 1.22), 0.12 + 0.08 * (k % 3), g)
	luce_notte(Vector3(0, 3.0, 0), Color(1.0, 0.62, 0.5), 2.5, 8.5, g)
	return g


## Un tratto di ramo fra due punti (cilindro rastremato).
static func _ramo(a: Vector3, b: Vector3, ra: float, rb: float, m: Material, genitore: Node3D) -> void:
	var d := b - a
	var c := cilindro(rb, ra, d.length(), (a + b) * 0.5, m, genitore, 7)
	var su := d.normalized()
	var asse := Vector3.UP.cross(su)
	if asse.length() > 0.0001:
		c.basis = Basis(asse.normalized(), Vector3.UP.angle_to(su))


## Un colore liscio e basta: né luce né trame. Una casa ne ha una ventina, diversi solo nella tinta: fusi in un materiale solo, col colore scritto nei vertici.
static func _piano(m: Material) -> bool:
	var b := m as StandardMaterial3D
	return b != null and not b.emission_enabled and b.albedo_texture == null and not b.normal_enabled and b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED \
			and b.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and b.cull_mode == BaseMaterial3D.CULL_BACK and b.billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED \
			and not b.rim_enabled and not b.clearcoat_enabled and not b.backlight_enabled and not b.vertex_color_use_as_albedo and b.next_pass == null \
			and maxf(b.albedo_color.r, maxf(b.albedo_color.g, b.albedo_color.b)) <= 1.0


static var _piani: Dictionary = {}
static func _materia_piana(m: StandardMaterial3D) -> StandardMaterial3D:
	var k := Vector2i(roundi(m.roughness * 8.0), roundi(m.metallic * 5.0))          # (la ruvidezza a ottavi: la differenza non si vede)
	if not _piani.has(k):
		var u := StandardMaterial3D.new()
		u.roughness = k.x / 8.0
		u.metallic = k.y / 5.0
		u.vertex_color_use_as_albedo = true
		u.vertex_color_is_srgb = true
		Antico.grana(u)
		_piani[k] = u
	return _piani[k]


static func _firma(m: Material) -> String:
	if _piano(m):
		return "piano|%d" % _materia_piana(m).get_instance_id()
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		var t := sm.shader.resource_path
		for u in sm.shader.get_shader_uniform_list():
			t += "|%s=%s" % [u.name, var_to_str(sm.get_shader_parameter(u.name))]
		return t
	if m is StandardMaterial3D:
		var b := m as StandardMaterial3D
		return "std|%s|%.2f|%.2f|%s|%.2f|%d|%d" % [b.albedo_color, b.roughness, b.metallic, b.emission if b.emission_enabled else Color.BLACK,
				b.emission_energy_multiplier, b.transparency, b.cull_mode]
	return str(m.get_instance_id()) if m != null else "nullo"


## I vertici di una mesh, per la fusione: [dati della superficie, scala da applicare]. Scatole, cilindri e sfere sono quasi
## tutti i pezzi del mondo e rileggerli uno a uno dalla scheda video costava più del resto della fusione: se ne tiene una
## copia di misura uno per forma e la si scala (stessi vertici, stesse normali, stesse coordinate).
static var _unitarie: Dictionary = {}
static func _dati_mesh(m: Mesh, si: int) -> Array:
	var scala := Vector3.ONE
	var chiave := ""
	if m is BoxMesh:
		if m.subdivide_width == 0 and m.subdivide_height == 0 and m.subdivide_depth == 0:
			scala = m.size
			chiave = "scatola"
	elif m is CylinderMesh:
		var r := maxf(m.top_radius, m.bottom_radius)
		if r > 0.0 and m.height > 0.0:
			scala = Vector3(r, m.height, r)
			chiave = "cilindro|%d|%d|%s|%s|%.7f|%.7f" % [m.radial_segments, m.rings, m.cap_top, m.cap_bottom, m.top_radius / r, m.bottom_radius / r]
	elif m is SphereMesh:
		if m.radius > 0.0 and m.height > 0.0 and not m.is_hemisphere:
			scala = Vector3(m.radius, m.height, m.radius)
			chiave = "sfera|%d|%d" % [m.radial_segments, m.rings]
	if chiave == "":
		return [m.surface_get_arrays(si), scala]
	if not _unitarie.has(chiave):
		var u := m.duplicate() as PrimitiveMesh
		if u is BoxMesh:
			u.size = Vector3.ONE
		elif u is CylinderMesh:
			u.top_radius = m.top_radius / scala.x
			u.bottom_radius = m.bottom_radius / scala.x
			u.height = 1.0
		elif u is SphereMesh:
			u.radius = 1.0
			u.height = 1.0
		_unitarie[chiave] = u.surface_get_arrays(0)
	return [_unitarie[chiave], scala]


## Fonde tutte le mesh ferme sotto «radice» in poche mesh, una per materiale (e per ombra sì/no): meno disegni.
## Restano fuori quelli trasparenti e ciò che non è fatto di triangoli; una mesh con figli si fonde e resta come nodo vuoto.
## vista: oltre questa distanza (metri) il gruppo non si disegna.
## respira (facoltativa, Mondo.respira): chiamata ogni tanto, perché un villaggio intero dura più di un fotogramma (allora
## si aspetta con `await`); se torna falso si smette e la radice resta a metà: chi l'ha chiamata la butta via.
static func fondi(radice: Node3D, vista := 0.0, respira := Callable()) -> void:
	var gruppi := {}
	var firme := {}                  # materiale → firma: pochi materiali per migliaia di pezzi
	var visti := 0
	for n in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		visti += 1
		if visti % 24 == 0 and respira.is_valid() and not await respira.call():
			return
		if mi.mesh == null or not mi.visible or mi.get_script() != null or mi.get_parent() is Fuoco:
			continue
		# trasformazione rispetto alla radice
		var rel := Transform3D.IDENTITY
		var p: Node = mi
		while p != null and p != radice:
			if p is Node3D:
				rel = (p as Node3D).transform * rel
			p = p.get_parent()
		var tolte := true
		for si in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.material_override if mi.material_override != null else mi.mesh.surface_get_material(si)
			if mat is BaseMaterial3D and (mat as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				tolte = false
				continue
			var dati := _dati_mesh(mi.mesh, si) if mat != null else [[], Vector3.ONE]
			var arr: Array = dati[0]
			if arr.is_empty() or arr[Mesh.ARRAY_VERTEX] == null:
				tolte = false
				continue
			if not firme.has(mat):
				firme[mat] = _firma(mat)
			var chiave := "%s#%d" % [firme[mat], mi.cast_shadow]
			var piano: bool = String(firme[mat]).begins_with("piano|")
			if not gruppi.has(chiave):
				gruppi[chiave] = {"mat": _materia_piana(mat) if piano else mat, "ombra": mi.cast_shadow, "v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(),
						"c": PackedColorArray(), "i": PackedInt32Array()}
			var g: Dictionary = gruppi[chiave]
			# (le normali di una scatola non dipendono dalle sue misure: così vanno bene anche quelle senza spessore)
			var base_t := rel.basis * Basis.from_scale(dati[1])
			var base_n := (rel.basis if mi.mesh is BoxMesh else base_t).inverse().transposed()
			var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var base: int = (g.v as PackedVector3Array).size()
			g.v.append_array(Transform3D(base_t, rel.origin) * vv)
			if arr[Mesh.ARRAY_NORMAL] != null:
				g.n.append_array(Transform3D(base_n, Vector3.ZERO) * (arr[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			else:
				var su := PackedVector3Array()
				su.resize(vv.size())
				su.fill(Vector3.UP)
				g.n.append_array(su)
			if arr[Mesh.ARRAY_TEX_UV] != null:
				g.uv.append_array(arr[Mesh.ARRAY_TEX_UV] as PackedVector2Array)
			else:
				# (non `(g.uv as PackedVector2Array).resize(…)`: allungava una copia, la mesh fusa veniva rifiutata intera e l'Arena restava senza gradinate)
				var senza := PackedVector2Array()
				senza.resize(vv.size())
				g.uv.append_array(senza)
			if piano:
				var tinta := PackedColorArray()
				tinta.resize(vv.size())
				tinta.fill(Color((mat as StandardMaterial3D).albedo_color, 1.0))
				g.c.append_array(tinta)
			if arr[Mesh.ARRAY_INDEX] != null:
				var ii := (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate()
				for k in range(ii.size()):
					ii[k] += base
				g.i.append_array(ii)
			else:
				g.i.append_array(PackedInt32Array(range(base, base + vv.size())))
		if tolte and mi.get_child_count() > 0:
			mi.mesh = null          # resta come nodo vuoto: i figli (colmo del tetto, telo dello stendardo) si fondono a parte
		elif tolte:
			mi.get_parent().remove_child(mi)
			mi.free()
	for chiave in gruppi:
		var g: Dictionary = gruppi[chiave]
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = g.v
		arr[Mesh.ARRAY_NORMAL] = g.n
		arr[Mesh.ARRAY_TEX_UV] = g.uv
		if not (g.c as PackedColorArray).is_empty():
			arr[Mesh.ARRAY_COLOR] = g.c
		arr[Mesh.ARRAY_INDEX] = g.i
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.name = "Fuso"
		mi.mesh = mesh
		mi.material_override = g.mat
		mi.cast_shadow = g.ombra
		if vista > 0.0:
			mi.visibility_range_end = vista
		radice.add_child(mi)
