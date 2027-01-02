extends Node
## I ritratti degli oggetti: fotografa uno per uno tutti gli oggetti del gioco (le stesse forme che cadono a terra, `OggettoTerra`) su fondo trasparente, e ne fa un foglio solo.
##   tools/banco/scena.sh foto_icone icone [--solo=id,id] [--lato=256]
##   tools/banco/scena.sh foto_icone pezzi --pezzi=1       i pezzi delle armature, per il Guardaroba («s:lama3» le spalle della Lama di terzo grado)
## Esce `<nome>.png` (celle in fila) e `<nome>.json` ({lato, colonne, celle: {id: numero}}). Le icone vere, col contorno e rimpicciolite, le fa da lì `tools/godot/icone_oggetti.py`.

const INSIEME := 6                       # quante finestre lavorano insieme
const ESPOSTE := 1.85                    # il ferro vecchio è scuro: nel gioco ci pensa la passata finale, qui la posa più lunga

var _arg := {}
var _lato := 256
var _finestre: Array[Dictionary] = []
const AURA_DA_VICINO := {"corvi": Rect2(-0.62, 0.58, 1.24, 1.24), "guerra": Rect2(-0.86, 0.12, 1.32, 1.32), "ombra": Rect2(-0.84, -0.10, 1.16, 1.16), "anime": Rect2(-0.03, 1.01, 1.01, 1.01), "maschere": Rect2(-1.14, 0.71, 1.06, 1.06), "fogli": Rect2(0.05, 0.43, 1.32, 1.32), "campane": Rect2(0.57, 0.68, 1.01, 1.01), "catene": Rect2(-1.47, 0.88, 1.16, 1.16), "lanterne": Rect2(-1.66, 0.68, 1.16, 1.16), "loto": Rect2(-1.20, -0.37, 2.61, 2.61)}          # all'istante 4 del giro
var _tenuti: Array[Shader] = []
var _sagoma := StandardMaterial3D.new()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	_lato = int(_arg.get("lato", "256"))
	_sagoma.albedo_color = Color(0.035, 0.030, 0.032)
	_sagoma.roughness = 0.9
	RenderingServer.global_shader_parameter_set("notte", 0.0)
	# le armi col ferro e l'osso che hanno nel gioco (Antico.RIFATTI); tutto il resto ha già i suoi materiali
	for s: String in ["arma.gdshader", "osso.gdshader"]:
		var vero: Shader = load("res://shader/" + s)
		vero.code = (load("res://shader/%s.gdshader" % Antico.RIFATTI[s]) as Shader).code
		_tenuti.append(vero)
	_giro.call_deferred()


func _finestra(cielo: Sky) -> Dictionary:
	var vp := SubViewport.new()
	vp.size = Vector2i(_lato, _lato)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	var am := Environment.new()
	am.background_mode = Environment.BG_CLEAR_COLOR
	am.sky = cielo                       # non si vede: è quello che i metalli e le gemme riflettono
	am.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	am.ambient_light_sky_contribution = 1.0
	am.ambient_light_energy = 0.62
	am.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	am.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	am.tonemap_white = 2.0
	we.environment = am
	vp.add_child(we)
	# la luce viene dall'alto a sinistra, come in tutte le icone; un filo freddo da dietro stacca la sagoma dal fondo
	for l in [[Vector3(-0.75, -0.62, 0.0), Color(1.0, 0.95, 0.86), 1.62, true], [Vector3(-0.35, 2.5, 0.0), Color(0.66, 0.80, 1.0), 1.5, false], [Vector3(0.15, 1.1, 0.0), Color(1.0, 0.86, 0.80), 0.45, false]]:
		var d := DirectionalLight3D.new()
		d.rotation = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = l[3]
		d.directional_shadow_max_distance = 8.0
		d.shadow_normal_bias = 0.6
		vp.add_child(d)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.05
	cam.far = 12.0
	vp.add_child(cam)
	cam.current = true
	return {"vp": vp, "cam": cam, "am": am, "cosa": null}


## L'oggetto in posa: le armi di sbieco con la punta in alto a destra, il resto com'è posato a terra, di tre quarti.
func _posa(id: String) -> Dictionary:
	var it: Dictionary = Dati.ITEMS.get(id, {})
	var n := Node3D.new()
	var occhio := Vector2(0.0, -0.10)            # da che parte e quanto da sopra si guarda
	var quanto := 1.0
	var da := -INF                               # del bastone si vedono solo questi metri, dalla cima in giù
	var g := Unici.grado(it)
	if id.left(2) in ["n:", "k:"]:               # la cosa che gira in un'aura, da vicino; una corona, attorno a una sagoma scura
		var k := id.substr(2)
		var p := Entita.figura_giocatore({"cls": k if id.left(1) == "k" else "lama", "sx": "m", "kd": "fenice", "h": "elmo_60" if id.left(1) == "k" else null, "hu": 15, "gr": {"au": k}})
		n.add_child(p)
		if id.left(1) == "n":
			p.metti_aura("grido_guerra", false)
			var au: AuraVia = p.get_node("AuraClasse")          # sempre lo stesso istante del giro: il ritaglio è su una cosa sola
			au.set_process(false)
			au._t = 4.0
			au._segna()
			if au._corvi != null:                                # lo stormo va da sé: ne resta uno, fermo in mezzo
				var mm: MultiMesh = au._corvi.multimesh.duplicate()
				mm.visible_instance_count = 1
				mm.set_instance_transform(0, Transform3D(Basis(Vector3.RIGHT, 0.75).scaled(Vector3.ONE * 1.1), Vector3(0.10, 1.12, 0)))
				mm.set_instance_custom_data(0, Color(0.13, 0.001, 0.0001, 0.0))      # (ferma del tutto non saprebbe da che parte guardare)
				au._corvi.multimesh = mm
		var tieni_: Node = p.get_node("AuraClasse") if id.left(1) == "n" else p.find_child("Elmo", true, false)
		for mi: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false):
			if tieni_ != null and not tieni_.is_ancestor_of(mi):
				mi.material_override = _sagoma
				mi.visible = mi.visible and mi is MeshInstance3D and id.left(1) == "k"
		return {"nodo": n, "occhio": Vector2(0.0, -0.06), "quanto": 1.0, "da": 0.0, "fisso": AURA_DA_VICINO.get(k, Rect2(-1.62, -0.28, 3.24, 3.24)) if id.left(1) == "n" else Rect2(-0.80, 1.72, 1.60, 1.60)}
	elif id.substr(1, 1) == ":":                 # un pezzo d'armatura: mantelli e dorso da dietro
		n.add_child(Guardaroba.sciolto(id.left(1), id.substr(2).left(-1), int(id.right(1))))
		occhio = Vector2(PI - 0.45, -0.12) if id.left(1) in ["m", "d"] else Vector2(-0.42, -0.14)
	elif String(it.get("type", "")) == "weapon":
		var Forme := OggettoTerra.Forme
		match String(it.get("wt", "sword")):
			"daggers":
				for s in [-1.0, 1.0]:
					var p := Node3D.new()
					n.add_child(p)
					Forme.pugnale(p, g, s)
					_ingrossa(p, 0.004)
					p.rotation = Vector3(0, 0.3, 0)
					p.basis = Basis(Vector3.BACK, -s * 0.72) * p.basis
					p.position = Vector3(-s * 0.10, 0, s * 0.05)
			"bow":
				var p := Node3D.new()
				n.add_child(p)
				var punte: Array = Forme.arco(p, g)
				_ingrossa(p, 0.015)
				var a: Vector3 = punte[0]
				var b: Vector3 = punte[1]
				var corda := Forme.cil(0.008, 0.008, a.distance_to(b), (a + b) * 0.5, Forme.opaco(Color(0.95, 0.93, 0.85)), p)
				corda.basis = Basis(Quaternion(Vector3.UP, (a - b).normalized()))
				p.basis = Basis(Vector3.BACK, -0.72) * Basis(Vector3.UP, -PI / 2.0 + 0.25)
			"scythe":
				var p := Node3D.new()
				n.add_child(p)
				Forme.falce(p, g, 1.14)
				_ingrossa(p, 0.017)
				p.basis = Basis(Vector3.BACK, 0.30) * Basis(Vector3.UP, 0.25)
				da = 0.80
			"staff":
				var p := Node3D.new()
				n.add_child(p)
				Forme.bastone(p, g, 1.14)
				_ingrossa(p, 0.007)
				p.basis = Basis(Vector3.BACK, -0.72) * Basis(Vector3.UP, 0.3)
				da = 0.66 if g < Unici.UNICO else 1.05
			_:
				var p := Node3D.new()
				n.add_child(p)
				Forme.spada(p, g)
				_ingrossa(p, 0.012)
				p.basis = Basis(Vector3.BACK, -0.76) * Basis(Vector3.UP, 0.35) * Basis.from_scale(Vector3(1.45, 1.0, 1.45))          # più tozza del vero: lunga com'è sarebbe un filo
	else:
		var o := OggettoTerra.crea({"it": id, "n": 24 if id == "tael" else 1, "up": 0, "r": 0})
		o._fase = 0.86                       # sempre voltato di tre quarti verso chi guarda (a terra la voltata è a caso) …
		o._in_piedi = true                   # … e su un piano: il pendio qui non c'entra
		if o._lanterna != null:
			o._lanterna.free()
			o._lanterna = null
		if o._luce != null:
			o._luce.free()
			o._luce = null
		n.add_child(o)
		occhio = Vector2(-0.42, -0.30)
		if String(it.get("type", "")) == "potion":                # la fiasca piccola resta più piccola di quella grande
			quanto = {"p": 0.72, "m": 0.86}.get(id.get_slice("_", 1), 1.0)
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = null
		mi.visibility_range_end = 0.0
		mi.set_instance_shader_parameter("spinta", 0.0)            # niente luccichio in posa
		mi.set_instance_shader_parameter("fase", 0.37)
	return {"nodo": n, "occhio": occhio, "quanto": quanto, "da": da}


## Le armi lunghe, rimpicciolite a cinquanta punti, diventano un filo: per il ritratto si ingrossano di `quanto` metri lungo le normali.
func _ingrossa(n: Node3D, quanto: float) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var prima := mi.mesh
		var m := ArrayMesh.new()
		for s in prima.get_surface_count():
			var a := prima.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var q: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var somma := {}                                     # i punti doppi si spostano insieme, sennò agli spigoli si apre una fessura
			for i in v.size():
				var k := Vector3i((v[i] * 4000.0).round())
				somma[k] = (somma.get(k, Vector3.ZERO) as Vector3) + q[i]
			for i in v.size():
				v[i] += (somma[Vector3i((v[i] * 4000.0).round())] as Vector3).normalized() * quanto
			a[Mesh.ARRAY_VERTEX] = v
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_material(s, prima.surface_get_material(s))
		mi.mesh = m


## Il riquadro dell'oggetto visto dalla camera (x e y sue), dagli spigoli dei riquadri di ogni pezzo.
func _riquadro(n: Node3D, verso: Basis, da: float) -> Rect2:
	var punti: Array[Vector3] = []
	var pezzi := n.find_children("*", "MeshInstance3D", true, false) + n.find_children("*", "MultiMeshInstance3D", true, false)      # (le facce e le tavolette dei pezzi unici)
	for mi: GeometryInstance3D in pezzi:
		if not mi.visible:
			continue
		var a := mi.get_aabb()
		for k in 8:
			punti.append(mi.global_transform * a.get_endpoint(k))
	if da > -INF:                            # solo la cima: quello che sta più giù di `da` metri si taglia
		var primo_ := n.get_child(0) as Node3D
		var asse := primo_.global_basis.y.normalized()
		var alto := -INF
		for p in punti:
			alto = maxf(alto, p.dot(asse))
		punti = punti.filter(func(p: Vector3) -> bool: return p.dot(asse) > alto - da)
		punti.append(primo_.global_position + asse * (alto - da - primo_.global_position.dot(asse)))
	var r := Rect2()
	for i in punti.size():
		var q := verso.inverse() * punti[i]
		r = Rect2(Vector2(q.x, q.y), Vector2.ZERO) if i == 0 else r.expand(Vector2(q.x, q.y))
	return r


func _inquadra(f: Dictionary, r: Rect2) -> void:
	var cam: Camera3D = f.cam
	var verso: Basis = f.verso
	var c := r.get_center()
	cam.size = maxf(r.size.x, r.size.y) / 0.90 / float(f.quanto)
	cam.global_transform = Transform3D(verso, verso * Vector3(c.x, c.y, 5.0))
	f.r = r


func _giro() -> void:
	var cielo := Sky.new()
	var pm := ProceduralSkyMaterial.new()
	pm.sky_top_color = Color(0.86, 0.92, 1.0)
	pm.sky_horizon_color = Color(0.50, 0.52, 0.60)
	pm.ground_horizon_color = Color(0.30, 0.27, 0.27)
	pm.ground_bottom_color = Color(0.10, 0.08, 0.09)
	pm.sun_angle_max = 0.0
	cielo.sky_material = pm
	cielo.radiance_size = Sky.RADIANCE_SIZE_128
	# chi si veste uguale (le armi dello stesso tipo e grado) usa la stessa cella
	var celle := {}
	var fila: Array[String] = []
	var chi := {}
	var tutti: Array = Dati.ITEMS.keys() + ["tael"]
	if _arg.has("pezzi"):
		tutti = []
		for l: String in Dati.gioco.GUARDAROBA.pezzi:
			for c: String in Dati.CLASSES:
				for g in range(1 if l == "e" else 0, 5):
					var n := Guardaroba.sciolto(l, c, g)
					if n != null:
						tutti.append("%s:%s%d" % [l, c, g])
						n.free()
		for a: String in Dati.gioco.GUARDAROBA.auree:
			if AuraVia.FORME.has(a):
				tutti.append("n:" + a)
		for c: String in Dati.gioco.GUARDAROBA.corone:
			tutti.append("k:" + c)
	if _arg.has("solo"):
		tutti = Array(String(_arg.solo).split(","))
	for id: String in tutti:
		var it: Dictionary = Dati.ITEMS.get(id, {})
		var chiave := "%s%d" % [it.get("wt", "sword"), Unici.grado(it)] if String(it.get("type", "")) == "weapon" else id
		if not chi.has(chiave):
			chi[chiave] = fila.size()
			fila.append(id)
		celle[id] = chi[chiave]
	var colonne := ceili(sqrt(fila.size() * 1.1))
	var foglio := Image.create_empty(colonne * _lato, ceili(float(fila.size()) / colonne) * _lato, false, Image.FORMAT_RGBA8)
	for i in INSIEME:
		_finestre.append(_finestra(cielo))
	# prima le armi, di notte: i segni incisi hanno la brace in fondo. Poi tutto il resto
	var giri: Array[Array] = []
	for armi: bool in [true, false]:
		var suoi := range(fila.size()).filter(func(k: int) -> bool: return (String(Dati.ITEMS.get(fila[k], {}).get("type", "")) == "weapon") == armi)
		for da in range(0, suoi.size(), INSIEME):
			giri.append([armi, suoi.slice(da, da + INSIEME)])
	for g in giri.size():
		var quali: Array = giri[g][1]
		var usate := quali.size()
		RenderingServer.global_shader_parameter_set("notte", 1.0 if giri[g][0] else 0.0)
		for i in usate:
			var f := _finestre[i]
			(f.am as Environment).tonemap_exposure = ESPOSTE if giri[g][0] or _arg.has("pezzi") else 1.0
			var p := _posa(fila[quali[i]])
			f.vp.add_child(p.nodo)
			f.cosa = p.nodo
			f.quanto = p.quanto
			f.taglia = p.da
			f.verso = Basis(Vector3.UP, (p.occhio as Vector2).x) * Basis(Vector3.RIGHT, (p.occhio as Vector2).y)
			_inquadra(f, p.fisso if p.has("fisso") else _riquadro(p.nodo, f.verso, p.da))
		for k in (6 if g == 0 or giri[g][0] != giri[g - 1][0] else 3):
			await RenderingServer.frame_post_draw
		# il riquadro degli spigoli è sempre un po' largo: si guarda dove l'oggetto è davvero e si stringe
		for i in usate:
			var f := _finestre[i]
			if float(f.taglia) > -INF:
				continue
			var im: Image = f.vp.get_texture().get_image()
			var u := im.get_used_rect()
			if u.size.x < 4 or u.size.y < 4:
				print("RITRATTO vuoto: ", fila[quali[i]])
				continue
			var cam: Camera3D = f.cam
			var m := cam.size / _lato
			var c := (f.r as Rect2).get_center()
			var su := Vector2(c.x - cam.size * 0.5, c.y + cam.size * 0.5)
			_inquadra(f, Rect2(su.x + u.position.x * m, su.y - (u.position.y + u.size.y) * m, u.size.x * m, u.size.y * m))
		for k in 3:
			await RenderingServer.frame_post_draw
		for i in usate:
			var f := _finestre[i]
			var im: Image = f.vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			var q: int = quali[i]
			foglio.blit_rect(im, Rect2i(0, 0, _lato, _lato), Vector2i(q % colonne, q / colonne) * _lato)
			(f.cosa as Node3D).queue_free()
	var dove := String(_arg.get("foto", "ritratti.png"))
	foglio.save_png(dove)
	var js := FileAccess.open(dove.get_basename() + ".json", FileAccess.WRITE)
	js.store_string(JSON.stringify({"lato": _lato, "colonne": colonne, "celle": celle}))
	js.close()
	print("RITRATTI ", fila.size(), " celle, ", celle.size(), " oggetti")
	get_tree().quit()
