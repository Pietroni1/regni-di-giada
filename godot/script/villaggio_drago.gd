class_name VillaggioDrago
extends Villaggio
## L'Approdo delle Nebbie, scolpito (tools/effetti/villaggio_drago.py): le mura sono il drago, che dorme acciambellato attorno al pozzo, e la gente del fiume ci ha tirato su le case dentro.
## Una forma è un disegno solo: tutte le materie stanno nello shader dell'approdo, e la luce dei lumi è già scritta nei punti. Il drago respira (lo shader: due onde girano attorno al
## villaggio) e, se qualcuno gli passa davanti al muso, apre un occhio (`DragoDorme`).

const APPRODO := preload("res://shader/approdo.gdshader")
const FARO := preload("res://shader/approdo_faro.gdshader")
const ALONE := preload("res://shader/alone_lume.gdshader")
const TERRA := preload("res://shader/approdo_terra.gdshader")
const TERRA_ORLO := preload("res://shader/approdo_terra_orlo.gdshader")
# il corpo del drago: la luce che gli arriva addosso è quella delle perle, color d'acqua
const DRAGO: Array[String] = ["drago_testa", "drago_collo", "drago_giro_a", "drago_giro_b", "drago_arco", "drago_zampa", "drago_coda", "drago_palpebra", "drago_occhio", "drago_lanterna", "drago_corda"]
# quello che ci ha costruito la gente: lumi di casa, caldi
const PAESE: Array[String] = ["drago_garitta", "drago_casa_scriba", "drago_casa_pescatori", "drago_casa_maga", "drago_pagoda", "drago_sala", "drago_fucina", "drago_banco_armi", "drago_banco_erbe", "drago_ricciolo_a", "drago_ricciolo_b",
	"drago_filo", "drago_pesce", "drago_passo", "drago_passo_b", "drago_perlina", "drago_campana", "drago_altarino", "drago_desideri", "drago_mucchio_a", "drago_mucchio_b", "drago_mucchio_c",
	"drago_pino", "drago_offerte"]
# le case nell'ordine della pianta (a sinistra e a destra in fondo, a sinistra e a destra vicino alla porta): forma, 1 o -1 allo specchio, smalto del tetto (0 verde acqua, 1 blu del fiume,
# 2 verde delle canne). Quelle vicine alla porta rompono l'onda verso chi arriva
const CASE: Array[Array] = [["drago_casa_maga", 1.0, 1.0], ["drago_casa_scriba", -1.0, 0.0], ["drago_casa_scriba", 1.0, 2.0], ["drago_casa_pescatori", 1.0, 0.0]]
# gli altri edifici: forma, smalto, luce vera (energia e raggio: zero, niente)
const OPERE := {"pagoda": ["drago_pagoda", 0.0, 6.5, 12.0], "hall": ["drago_sala", 1.0, 0.0, 0.0], "forge": ["drago_fucina", 0.0, 9.0, 11.0]}
const PERLA := Color(0.30, 1.0, 0.86)
const LUME := Color(1.0, 0.72, 0.38)
const PASSO := TAU / 64.0
const LANTERNE: Array[Vector2] = [Vector2(4, 18), Vector2(-4, 18), Vector2(4, 28), Vector2(-4, 28), Vector2(14, -8), Vector2(-14, -8), Vector2(14, 8), Vector2(-14, 8)]      # le stesse di PERLE in approdo_terra.gdshaderinc
const FINE_COLLO := 0.6136          # dove il collo diventa la prima spira, e l'ultima la coda (tools/effetti/villaggio_drago.py: A_COLLO, SERPE)


var _case := 0
var _aloni: Array[Transform3D] = []


func prepara() -> void:
	var qui := Vector2(radice.position.x, radice.position.z)
	var materie := {"approdo": {"shader": APPRODO, "centro": qui, "lume_forza": 2.3}, "approdo_drago": {"shader": APPRODO, "centro": qui, "lume_colore": Color(0.62, 0.96, 0.90)}}
	var di_che := {}
	for nome in DRAGO:
		di_che[nome] = "approdo_drago"
		di_che[nome + "_l"] = "approdo_drago"
	for nome in PAESE:
		di_che[nome] = "approdo"
		di_che[nome + "_l"] = "approdo"
	Scolpiti.unisci("villaggio_drago", di_che, materie)


## Dalla testa alla coda: il collo, una spira, l'arco sopra la porta di lato, quattro spire dietro, l'altro arco, l'ultima spira, la coda che si avvolge accanto alla porta grande.
func mura(_angoli: Array) -> bool:
	_metti(_testa(), Vector3(-10.77, 0, 38.42), 1.0996)
	_spira("drago_collo", -(0.3567 + FINE_COLLO) / 2.0)
	var porta_lato := PI / 2.0 - 3.5 * PASSO
	_spira("drago_giro_a", -(FINE_COLLO + porta_lato) / 2.0)
	_spira("drago_giro_b", (FINE_COLLO + porta_lato) / 2.0)
	var giro := (TAU - 2.0 * (PI / 2.0 + 3.5 * PASSO)) / 4.0
	for i in range(4):
		_spira("drago_giro_" + ["b", "a"][i % 2], PI + giro * (1.5 - i))
	if not await mondo.respira(0.3):
		return false
	for lato in [-1.0, 1.0]:
		_spira("drago_arco", lato * PI / 2.0)
		# i gomiti: due zampe per arco, una dentro e una fuori; davanti (verso la testa) quelle della porta di sinistra, dietro quelle di destra
		var a: float = lato * (PI / 2.0 - 9.8 / raggio)
		for fuori in [1.0, -1.0]:
			var z := forma("drago_zampa", 0.7, 0.0, 26.0)
			for s: Node3D in z.get_children():
				s.scale = Vector3(lato, 1, fuori)
			_metti(z, _sul_giro(a), a)
	_spira("drago_coda", 0.42)
	_metti(forma("drago_corda", 0.8, 0.0, 40.0), Vector3(-1.385, 4.48, 37.03))
	# le garitte, fra una spina e l'altra: (angolo, da che parte guarda, quanto pende)
	for g: Array in [[-FINE_COLLO, 0.35, 0.0], [FINE_COLLO, -0.25, 0.05], [PI, 0.12, -0.04], [-1.9144, -0.2, 0.05], [1.9144, 0.3, -0.05]]:
		var n := forma("drago_garitta", 0.7, 0.0, 26.0)
		_metti(n, _sul_giro(g[0]) + Vector3(0, 4.25, 0), g[0])
		for s: Node3D in n.get_children():
			s.rotation.z = g[2]
	return await mondo.respira(0.3)


func _spira(nome: String, a: float) -> void:
	_metti(forma(nome, 0.7, 0.0, 34.0), _sul_giro(a), a)


## La testa, e chi la tiene addormentata.
func _testa() -> Node3D:
	var g := forma("drago_testa", 0.8, 0.0, 36.0)
	var occhi := Scolpiti.punti("drago_testa", "occhi")
	if not occhi.is_empty() and Scolpiti.forma("drago_palpebra") != null:
		var d := DragoDorme.new()
		d.name = "Dorme"
		g.add_child(d)
		var p := Scolpiti.punti("drago_testa", "assi_occhio")
		d.metti(occhi, Basis(p[0], p[1], p[2]), Scolpiti.punti("drago_testa", "narici"))
	return g


func edificio(b: Dictionary, w: float, d: float) -> Node3D:
	if String(b.kind) == "house":
		var c: Array = CASE[_case % CASE.size()]
		_case += 1
		if Scolpiti.forma(c[0]) != null:
			var g := forma(c[0], 0.7, 0.0, 28.0)
			tingi(g, &"tinta", c[2])
			for s: Node3D in g.get_children():
				s.scale.x = c[1]
			_lume(c[0], g, 2.7, 9.5, c[1], 1.25)
			_vapore(c[0], g, 0.34, Color(0.62, 0.95, 1.0), c[1])
			return g
	var o: Array = OPERE.get(String(b.kind), [""])
	if o[0] == "" or Scolpiti.forma(o[0]) == null:
		return super(b, w, d)
	var g := forma(o[0], 0.7, 0.0, 34.0 if String(b.kind) == "pagoda" else 28.0)
	tingi(g, &"tinta", o[1])
	if o[2] > 0.0:
		_lume(o[0], g, o[2], o[3])
	_vapore(o[0], g, 0.5, Color(0.40, 0.43, 0.49))
	for p in Scolpiti.punti(o[0], "perla"):
		tingi(g, &"perla_da", p.y - 3.6)
		g.add_child(_faro(p))
	return g


## Le armi in un barchino, le erbe nell'altro, tirati in secco sotto una vela.
func banco(ruolo: String) -> Node3D:
	var nome := "drago_banco_" + ruolo
	if Scolpiti.forma(nome) == null:
		return super(ruolo)
	var g := forma(nome, 0.8, 0.0, 22.0)
	_lume(nome, g, 5.0, 7.5)
	return g


## Il selciato è il fiume: ciottoli a onde che nascono dal pozzo e vanno a rompersi contro le case (tutto nello shader, su due veli piani: dentro le mura e la frangia fuori dalle porte, dove
## i sassi si diradano nella strada), con le creste di sasso bianco che escono da terra dove si passa di più.
func piazza(dove: Vector3) -> void:
	var dentro := SurfaceTool.new()
	var fuori := SurfaceTool.new()
	for st: SurfaceTool in [dentro, fuori]:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
	var bordo := func(i: int) -> Vector3: return Vector3(sin(TAU * i / 48.0), 0, cos(TAU * i / 48.0)) * 39.6
	for i in range(48):
		for q: Vector3 in [Vector3.ZERO, bordo.call(i + 1), bordo.call(i)]:
			dentro.add_vertex(q)
	for porta in [0.0, -PI / 2.0, PI / 2.0]:
		var giro := Basis(Vector3.UP, porta)
		for fascia: Array in [[dentro, 38.0, 42.6], [fuori, 42.6, 50.8]]:
			for q: Vector3 in [Vector3(-8.2, 0, fascia[1]), Vector3(8.2, 0, fascia[1]), Vector3(8.2, 0, fascia[2]), Vector3(-8.2, 0, fascia[1]), Vector3(8.2, 0, fascia[2]), Vector3(-8.2, 0, fascia[2])]:
				(fascia[0] as SurfaceTool).add_vertex(giro * q)
	var materie: Array[ShaderMaterial] = []
	for v: Array in [[dentro, TERRA], [fuori, TERRA_ORLO]]:
		var mat := ShaderMaterial.new()
		mat.shader = v[1]
		materie.append(mat)
		var m := MeshInstance3D.new()
		m.name = "Selciato" if materie.size() == 1 else "SelciatoFuori"
		m.mesh = (v[0] as SurfaceTool).commit()
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_metti(m, Vector3(0, 0.010, 0))
	# nelle pozze si specchia il cielo di adesso
	var ogni := Timer.new()
	ogni.wait_time = 0.6
	ogni.autostart = true
	ogni.timeout.connect(func() -> void:
		if not Tenebra.chi.is_finite() or Tenebra.chi.distance_to(radice.global_position) < 90.0:
			for mat in materie:
				Tenebra.copia_cielo(mat))
	radice.add_child(ogni)
	for nome: String in ["drago_ricciolo_a", "drago_ricciolo_b"]:
		_sparsi(nome, "creste", 60.0)
	# fuori dalla porta, lungo la strada: le ultime lastre consumate dai passi, e le perle piccole ai due bordi, che chi torna nella nebbia segue fin qui
	_sparsi("drago_passo", "passi", 90.0)
	_sparsi("drago_passo_b", "passi", 70.0)
	_sparsi("drago_perlina", "perline", 120.0)
	_metti(Edifici.centro_piazza(regno, accento), dove)


## Tante copie di una forma piccola posate per terra (sul terreno vero, anche fuori dalle mura) dove dice il .json: x, z, e il giro; per le perline il terzo numero è la misura.
func _sparsi(nome: String, quali: String, vista: float) -> void:
	var dove: Array[Transform3D] = []
	var dati := PackedColorArray()
	for p in Scolpiti.punti(nome, quali):
		var qui := radice.transform * Vector3(p.x, 0, p.y)
		var b := Basis(Vector3.UP, p.z) if quali != "perline" else Basis(Vector3.UP, p.x * 3.0) * p.z
		if absf(p.y) > 47.0:                 # la strada scende: ogni pietra segue la sua pendenza
			var su := Vector3(Dati.altezza(qui.x - 0.6, qui.z) - Dati.altezza(qui.x + 0.6, qui.z), 1.2, Dati.altezza(qui.x, qui.z - 0.6) - Dati.altezza(qui.x, qui.z + 0.6)).normalized()
			b = Basis(Quaternion(Vector3.UP, radice.basis.inverse() * su)) * b
		if quali == "passi":                 # mai due della stessa misura, e verso il fiume sempre più piccole
			var m := clampf(remap(p.y, 48.0, 74.0, 1.12, 0.80), 0.7, 1.15) * (0.70 + 0.62 * fposmod(p.z * 7.31, 1.0))
			b = b * Basis.from_scale(Vector3(m, 1.0, m * (0.86 + 0.28 * fposmod(p.z * 3.17, 1.0))))
		dove.append(Transform3D(b, Vector3(p.x, Dati.altezza(qui.x, qui.z) - radice.position.y + 0.008, p.y)))
		dati.append(Color(0, 0, 0, 0))
		if quali == "perline":
			_aloni.append(Transform3D(Basis.from_scale(Vector3.ONE * p.z * 1.15), dove[-1].origin + Vector3(0, 0.10, 0)))
	if Scolpiti.forma(nome) != null and not dove.is_empty():
		_metti(sciame(nome, dove, dati, 0.0, vista), Vector3.ZERO)


## Sopra la piazza nuota in tondo un banco di pesci di carta accesi, appesi a quattro fili tesi fra le creste dei tetti. Il filo e i pesci sono forme diverse e dondolano insieme (approdo.gdshader).
func fili() -> void:
	if Scolpiti.forma("drago_filo") == null or Scolpiti.forma("drago_pesce") == null:
		super()
		return
	var a := [Vector3(17.5, 7.05, 18.0), Vector3(17.5, 7.15, -7.0), Vector3(-17.4, 7.75, -11.0), Vector3(-17.5, 7.15, 18.0)]        # le creste, girando attorno al pozzo
	var dove: Array[Transform3D] = []
	var dati := PackedColorArray()
	for i in range(4):
		var da: Vector3 = a[i]
		var fino: Vector3 = a[(i + 1) % 4]
		var misura := da.distance_to(fino) / 29.0          # FILO in villaggio_drago.py
		var teso := Transform3D(Basis(Quaternion(Vector3.RIGHT, (fino - da).normalized())), (da + fino) / 2.0)
		var g := forma("drago_filo", 0.8, 0.0, 34.0)
		for s: GeometryInstance3D in g.get_children():
			s.scale = Vector3(misura, 1, 1)
			s.extra_cull_margin = 0.5
		tingi(g, &"dondola", 0.7)
		_metti(g, Vector3.ZERO)
		g.transform = teso
		var k := 0
		for p in Scolpiti.punti("drago_filo", "appesi"):
			k += 1
			var pesce := Transform3D(Basis(Vector3.UP, 0.25 * sin(k * 2.7 + i)) * p.z, Vector3(p.x * misura, p.y - 0.5 * p.z, 0))
			dove.append(teso * pesce)
			dati.append(Color(0, 0.5 - p.y / p.z, 0, 0))
	var pesci := sciame("drago_pesce", dove, dati)
	for m: GeometryInstance3D in pesci.get_children():
		m.set_instance_shader_parameter(&"dondola", 0.7)
		m.extra_cull_margin = 0.8
	_metti(pesci, Vector3.ZERO)


## La luce del faro: due lame che girano piano attorno alla perla, e il suo alone (tutto nello shader, un disegno).
func _faro(dove: Vector3) -> MultiMeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quadro := func(x0: float, x1: float, y0: float, y1: float) -> void:
		for v: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y0), Vector2(x1, y1), Vector2(x0, y1)]:
			st.add_vertex(Vector3(v.x, v.y, 0))
	for segno in [1.0, -1.0]:
		for i in range(10):
			for j in range(4):
				quadro.call(segno * 4.6 * i, segno * 4.6 * (i + 1), -1.0 + 0.5 * j, -0.5 + 0.5 * j)
	quadro.call(1999.0, 2001.0, -1.0, 1.0)
	var mm := MultiMesh.new()                       # una copia sola, ma non una MeshInstance3D: `Edifici.fondi` la fonderebbe col resto, e le lame girano attorno al loro centro
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D.IDENTITY)
	var m := MultiMeshInstance3D.new()
	m.name = "Faro"
	m.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = FARO
	m.material_override = mat
	m.custom_aabb = AABB(Vector3(-48, -4, -48), Vector3(96, 8, 96))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = dove
	return m


## Attorno alle perle accese (le lanterne, quelle della strada, la prima dell'altarino) un velo tondo di luce, come nella nebbia: un disegno solo per tutte.
func _veli() -> void:
	for l: Vector2 in LANTERNE:
		_aloni.append(Transform3D(Basis.from_scale(Vector3.ONE * 2.7), Vector3(l.x, 1.53, l.y)))
	_aloni.append(Transform3D(Basis.from_scale(Vector3.ONE * 2.2), Vector3(-8.32, 0.79, -24.58)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = QuadMesh.new()
	mm.instance_count = _aloni.size()
	for i in range(_aloni.size()):
		mm.set_instance_transform(i, _aloni[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = ALONE
	mat.set_shader_parameter(&"colore", Color(0.30, 0.95, 0.84))
	mat.set_shader_parameter(&"forza", 0.34)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.extra_cull_margin = 2.0
	_metti(m, Vector3.ZERO)


## La luce vera di un edificio: una sola (il primo punto annotato), le altre sono scritte nei punti. `specchio`: -1 se la forma è posata allo specchio.
func _lume(nome: String, g: Node3D, energia: float, lontano: float, specchio := 1.0, avanti := 0.0) -> void:
	var p := Scolpiti.punti(nome, "lumi")
	if not p.is_empty():
		Edifici.luce_notte(p[0] * Vector3(specchio, 1, 1) + Vector3(0, 0, avanti), LUME, energia, lontano, g)


## Quel che esce dai camini: dalla chiocciola della maga non fumo ma un filo di nebbia azzurra, dal tubo della fucina vapore chiaro.
func _vapore(nome: String, g: Node3D, taglia: float, tinta: Color, specchio := 1.0) -> void:
	for p in Scolpiti.punti(nome, "fumo"):
		var f: GPUParticles3D = Fuoco._fumo(taglia)
		f.amount = 14
		var sfuma := Gradient.new()
		sfuma.offsets = PackedFloat32Array([0.0, 0.14, 0.6, 1.0])
		sfuma.colors = PackedColorArray([Color(tinta, 0.0), Color(tinta, 0.34), Color(tinta, 0.17), Color(tinta, 0.0)])
		((f.process_material as ParticleProcessMaterial).color_ramp as GradientTexture1D).gradient = sfuma
		f.position = p * Vector3(specchio, 1, 1)
		g.add_child(f)


## Le porte sono il drago: il varco fra il muso e la coda, e le due spire inarcate. Qui niente.
func porta(_luce: float, _quale: int) -> Node3D:
	return null


## Le torri sono le garitte, e stanno in `mura`: sul dorso, dove una spira finisce e comincia l'altra.
func torre(_alta: float, _quale: int) -> Node3D:
	return null


## Una zampa che esce dal selciato, col palmo in su, e tiene una perla.
func lanterna(quale: int) -> Node3D:
	var g := forma("drago_lanterna", 0.8, 140.0, 18.0)
	for s in g.get_children():
		s.rotation.y = quale * 2.1
		s.scale = Vector3.ONE * 1.25
	Edifici.luce_notte(Vector3(0, 1.75, 0), PERLA, 5.0, 10.0, g)
	g.add_child(Edifici.falene(Vector3(0, 1.7, 0)))
	return g


## Ai piedi del drago, contro la pancia: le cose di chi vive di fiume. Tre mucchi, sempre diversi da quello accanto, lontani dalle porte.
func mucchi() -> void:
	var angoli := [0.62, -0.72, 0.98, -1.06, 2.02, -2.10, 2.42, -2.52, 2.86, -2.90]
	for i in range(angoli.size()):
		var a: float = angoli[i]
		_metti(forma("drago_mucchio_" + ["c", "a", "b"][i % 3], 0.7, 70.0, 20.0), Vector3(sin(a), 0, cos(a)) * 38.35, a + PI)


## La campana che non si suona, la conchiglia con la prima perla, il salice dei desideri: ognuno ha la sua luce.
func elemento(tipo: String) -> Node3D:
	var nome := "drago_" + tipo
	if Scolpiti.forma(nome) == null:
		return super(tipo)
	var g := forma(nome, 0.8, 0.0, 24.0)
	if tipo == "altarino":
		tingi(g, &"perla_da", -10.0)        # lì la luce è tutta della perla
	var p := Scolpiti.punti(nome, "lumi")
	if not p.is_empty():
		Edifici.luce_notte(p[0], PERLA if tipo == "altarino" else LUME, 1.5 if tipo == "altarino" else 2.6, 7.0, g)
	return g


## Niente stendardi: qui si parla piano. Al loro posto quello che è cresciuto addosso a chi dorme da tanto (due pini sul filo della schiena), quello che la gente gli porta la sera davanti
## al muso, e la nebbia bassa che dopo il tramonto entra dalla porta grande e si ferma attorno al faro.
func bandiere() -> void:
	for p: Array in [[2.528, 1.0, 0.0], [-2.528, 0.82, PI]]:
		var g := forma("drago_pino", 0.8, 0.0, 30.0)
		_metti(g, _sul_giro(p[0]) + Vector3(0, 4.20, 0), p[0] + p[2])
		for s: Node3D in g.get_children():
			s.scale = Vector3.ONE * float(p[1])
	if Scolpiti.forma("drago_offerte") != null:
		_metti(forma("drago_offerte", 1.0, 45.0), Vector3(-6.1, 0, 43.1), 0.815)
	_veli()
	Luoghi._nebbia(radice, Vector3(0, 0.7, 44), Vector3(44, 3.6, 30), 0.060, Color(0.58, 0.84, 0.90))
	Luoghi._nebbia(radice, Vector3(0, 1.0, -26), Vector3(46, 5.0, 26), 0.045, Color(0.58, 0.84, 0.90))


## Bianchi, acquamarina e lilla, come ninfee.
func tinte_fiori() -> Array[Color]:
	return [Color(0.55, 1.0, 0.90), Color(0.92, 0.96, 1.0), Color(0.78, 0.66, 1.0)]
