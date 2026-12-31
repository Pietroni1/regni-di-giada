class_name IncontriSelva
## I tre incontri della Selva (31-34; dati in shared/incontri.js, regole in server/incontri.js, note/incontri.md). Sono fatti di voci: chi si è perso nella nebbia e chi finge, quattro cappelli fra le
## canne, le canne cave che ripetono. Le voci si sentono da dove vengono e si leggono lì sopra; quelle fuori campo sul bordo, dalla parte giusta (`voce`, in incontri.gd). I suoni: tools/suoni/selva.py.

static var _cappello: Mesh = null
static var _mantello: Mesh = null
static var _bosco: Array = []


## Il cappello di paglia che hanno in testa i viandanti, da solo (il centro della falda è l'origine).
static func cappello(genitore: Node3D, dove: Vector3) -> Node3D:
	if _cappello == null:
		var r := (load("res://modelli/base_uomo.glb") as PackedScene).instantiate()
		for n in r.find_children("capo_cappello_paglia*", "MeshInstance3D", true, false):
			_cappello = (n as MeshInstance3D).mesh
		r.free()
	var g := Node3D.new()
	g.position = dove
	genitore.add_child(g)
	var mi := MeshInstance3D.new()
	mi.mesh = _cappello
	mi.position.y = -2.24
	mi.material_override = Edifici.mat(Color(0.74, 0.62, 0.38), 0.95, 0.0, 0.06)
	g.add_child(mi)
	return g


## Il mantello di paglia di chi aspetta sotto la pioggia: quattro balze di strisce, dalle spalle a terra. L'origine è ai piedi.
static func mantello(genitore: Node3D) -> Node3D:
	if _mantello == null:
		var dado := RandomNumberGenerator.new()
		dado.seed = 77
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for balza in range(5):
			var alto := 1.60 - balza * 0.27
			var stretto := 0.13 + balza * 0.060
			var quante := 24 + balza * 5
			for k in range(quante):
				var a := TAU * (k + dado.randf_range(-0.3, 0.3)) / quante
				var fuori := Vector3(sin(a), 0, cos(a))
				var lato := Vector3(cos(a), 0, -sin(a)) * dado.randf_range(0.035, 0.055)
				var su := fuori * stretto + Vector3(0, alto, 0)
				var giu := fuori * (stretto + dado.randf_range(0.10, 0.17)) + Vector3(0, alto - dado.randf_range(0.36, 0.52), 0)
				var c := Color(0.30, 0.25, 0.12).lerp(Color(0.15, 0.17, 0.08), dado.randf())
				for v in [[su - lato, c], [su + lato, c], [giu, c.darkened(0.55)]]:
					st.set_color(v[1])
					st.set_normal((fuori + Vector3(0, 0.35, 0)).normalized())
					st.add_vertex(v[0])
		_mantello = st.commit()
	var g := Node3D.new()
	genitore.add_child(g)
	Edifici.cilindro(0.10, 0.36, 1.45, Vector3(0, 0.80, 0), Edifici.mat(Color(0.03, 0.03, 0.02), 1.0), g, 12)
	var mi := MeshInstance3D.new()
	mi.mesh = _mantello
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	g.add_child(mi)
	return g


## [corteccia, chioma] dei bambù: le stesse del bosco (terra_lontana.gd, `_piante`).
static func bosco() -> Array:
	if _bosco.is_empty():
		var chioma := ShaderMaterial.new()
		chioma.shader = preload("res://shader/chioma.gdshader")
		var di_notte: Array = Tenebra.LUCI_MAPPE.get("selva", {}).get("chioma", [])
		if di_notte.size() == 3:
			chioma.set_shader_parameter("tinta_notte", di_notte[0])
			chioma.set_shader_parameter("forza_notte", float(di_notte[1]))
			chioma.set_shader_parameter("luce_notte", float(di_notte[2]))
		var corteccia := ShaderMaterial.new()
		corteccia.shader = preload("res://shader/corteccia.gdshader")
		_bosco = [corteccia, chioma]
	return _bosco


## Un mazzo di canne piantato in `dove` (nelle coordinate di `genitore`): si piega e si scuote tutto insieme. Il giro sta dentro, sennò si piegherebbe ognuno dalla sua parte.
static func canne(genitore: Node3D, dove: Vector3, giro: float, misura: float, specie := "bambu") -> Node3D:
	TerraLontana._carica_forme()
	var g := Node3D.new()
	g.position = dove
	g.scale = Vector3.ONE * misura
	genitore.add_child(g)
	for q in [["_tronco", 0], ["_chioma", 1]]:
		var mi := MeshInstance3D.new()
		mi.mesh = TerraLontana._forme.get(specie + q[0])
		mi.material_override = bosco()[q[1]]
		mi.rotation.y = giro
		g.add_child(mi)
	return g


## Chi capita in mezzo a un sasso o a un ceppo di canne fa un passo di lato: dove sono le piante il server non lo sa (e conta fino a 3,2 metri).
static func scansa(p: Vector3) -> Vector3:
	var piante: Dictionary = Dati.gioco.MAPPE.selva.vegetazione
	for q in [["roccia", 1.7], ["bambu", 0.9], ["pino", 0.7], ["acero", 0.7], ["cespuglio", 1.1]]:
		for e in piante.get(q[0], []):
			var v := Vector2(p.x - float(e[0]), p.z - float(e[2]))
			var r := float(q[1]) * float(e[3])
			if absf(v.x) < r and v.length() < r:
				v = (v.normalized() if v.length() > 0.01 else Vector2.RIGHT) * r
				p = Vector3(float(e[0]) + v.x, 0, float(e[2]) + v.y)
	return Dati.suolo(p.x, p.z)


# ==================================================================== chi ti chiama per nome
class Richiami:
	extends Incontri.Cosa
	const SEDIE := 2.5           # a quanti metri dalla lanterna si fermano quelli riportati
	var _gancio: Node3D          # la lanterna, che sale lungo il palo
	var _filo: MeshInstance3D
	var _luce: OmniLight3D
	var _nebbia: FogMaterial
	var _buco: FogMaterial
	var _alta := 0.0
	var _alta_a := 0.0
	var _fitta := 0.0
	var _sbagli := 0
	var _giro := -1
	var _chi := {}               # i → { e, m, f, quando, suono, tono }
	var _attesi: Array = []      # chi deve ancora comparire: uno per fotogramma, che tutti insieme sono uno scatto (12 ms l'uno)
	var _tornano: Array = []     # [entità, dove va, arrivata]
	var _pile: Array = []        # [[le tre scimmie], da quanto]
	var _gia := 0                # quanti erano già stati riportati
	var _in_piu := -1.0          # la voce in più, quando ci sono tutti

	func metti() -> void:
		var p := qui()
		var legno := Edifici.mat(Color(0.30, 0.31, 0.15), 0.7)
		Edifici.cilindro(0.055, 0.08, 4.5, p + Vector3(0, 2.15, 0), legno, self, 8).rotation.z = 0.05
		var braccio := Edifici.cilindro(0.028, 0.036, 1.3, p + Vector3(0.44, 4.22, 0), legno, self, 6)
		braccio.rotation.z = PI * 0.5 + 0.16
		_gancio = Node3D.new()
		_gancio.position = p + Vector3(0.92, 1.95, 0)
		add_child(_gancio)
		Edifici.lanterna_carta(Vector3.ZERO, Color(1.0, 0.66, 0.30), _gancio, 1.35)
		_filo = Edifici.cilindro(0.008, 0.008, 1.0, Vector3.ZERO, Edifici.mat(Color(0.10, 0.07, 0.05)), self, 4)
		_luce = OmniLight3D.new()
		_luce.light_color = Color(1.0, 0.78, 0.55)
		_luce.omni_range = 8.0
		_luce.light_volumetric_fog_energy = 1.5
		_luce.position = Vector3(0, -0.5, 0)
		_gancio.add_child(_luce)
		for k in range(3):          # tre ceppi per sedersi, e i sassi che tengono su il palo
			var a := 0.9 + k * 2.1
			var q := p + Vector3(sin(a) * SEDIE, 0, cos(a) * SEDIE)
			Edifici.cilindro(0.24, 0.27, 0.42, Dati.suolo(q.x, q.z) + Vector3(0, 0.18, 0), Edifici.mat(Color(0.23, 0.16, 0.10), 0.9), self, 9)
		for k in range(6):
			var a := TAU * k / 6.0
			Edifici.scatola(Vector3(0.24, 0.16, 0.20), p + Vector3(sin(a) * 0.24, 0.05, cos(a) * 0.24), Edifici.mat(Color(0.26, 0.27, 0.25), 0.95), self).rotation = Vector3(a, a * 2.0, 0.3)
		_nebbia = _banco(p + Vector3(0, 2.2, 0), Vector3(74, 13, 74))
		_buco = _banco(p + Vector3(0, 1.5, 0), Vector3(15, 10, 15))

	func _banco(dove: Vector3, dim: Vector3) -> FogMaterial:
		var v := FogVolume.new()
		v.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		v.size = dim
		var m := FogMaterial.new()
		m.density = 0.0
		m.albedo = Color(0.62, 0.72, 0.68)
		m.emission = Color(0.012, 0.018, 0.016)
		m.edge_fade = 0.45
		m.height_falloff = 0.25
		v.material = m
		v.position = dove
		add_child(v)
		return m

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"lanterna":
				vivo = true
				_alta_a = 1.0
				Suoni.qui("fuoco", _gancio.global_position, -2.0, 1.3, 2)
				dico("Chi si è perso non sa come ti chiami.")
				_gia = int(m.g)                      # si riprende da metà: quelli già riportati sono lì
			"chiamano":
				vivo = true
				_alta_a = 1.0
				_sbagli = int(m.n)
				if int(m.g) == _giro:
					return
				_giro = int(m.g)
				_leva()
				_attesi = (m.su as Array).filter(func(c: Dictionary) -> bool: return not c.has("via"))
			"finto":
				_sbagli = int(m.n)
				var c: Dictionary = _chi.get(int(m.i), {})
				if c.is_empty():
					return
				_chi.erase(int(m.i))
				_sotto_il_mantello(c)
				_pile.append([m.su, 0.0])
				voce(c.testa + Vector3(0, 1.3, 0), "Ih! Ih! Ih!", "creature/scimmia_avvisa_%d" % (1 + randi() % 3), 2.0, 1.1, 1.6, 26)
				gioco.fx.scuoti(0.2)
			"vero":
				var c: Dictionary = _chi.get(int(m.i), {})
				_chi.erase(int(m.i))
				for i in _chi:          # le altre buttano il mantello e se la danno a gambe
					_sotto_il_mantello(_chi[i])
					Suoni.qui("creature/scimmia_colpito_%d" % (1 + int(i) % 3), _chi[i].testa, -4.0, 1.2)
				_chi.clear()
				if not c.is_empty():
					voce(c.testa, String(m.m), "selva/grazie", 0.0, {"perso_1": 0.96, "perso_2": 0.84, "perso_3": 1.42, "perso_4": 1.62}.get(String(c.chi), 1.0), 3.8)
					_tornano.append([c.e, _posto(int(m.g)), false])
					var spegne := create_tween()                     # l'alone resta nella nebbia
					spegne.tween_property(c.alone, "light_energy", 0.0, 0.8)
					spegne.tween_callback(c.alone.queue_free)
				if int(m.g) >= (D.veri as Array).size():
					_in_piu = 0.0
			"fine":
				if int(m.ok) == 0:
					_leva()
					_giro = -1
				_alta_a = 1.0 if int(m.ok) == 1 else 0.0

	func mira(bene: bool) -> Vector3:
		for i in _chi:
			if bool(_chi[i].f) != bene:
				return (_chi[i].e as Entita).global_position
		return Vector3.INF

	func _leva() -> void:
		_attesi.clear()
		for i in _chi:
			(_chi[i].e as Entita).queue_free()
		_chi.clear()

	## Dove si mette il g-esimo che torna: i primi tre ai ceppi, l'ultimo in mezzo.
	func _posto(g: int) -> Vector3:
		var a := 0.9 + (g - 1) * 2.1 * (1.0 if g < 4 else 0.5)
		return qui() + Vector3(sin(a), 0, cos(a)) * (SEDIE + 0.7)

	func _persona(chi: String, p: Vector3, n: int) -> Entita:
		var e := Entita.da_info({"id": -91000 - n, "k": "n", "role": "perso", "fo": chi, "x": p.x, "z": p.z, "r": atan2(qui().x - p.x, qui().z - p.z), "hp": 1, "mhp": 1})
		add_child(e)
		return e

	## Una figura nella nebbia, voltata verso la luce. Chi finge è un poco troppo alto, dondola, e di dietro gli esce la coda.
	func _chiama(c: Dictionary) -> void:
		var p := IncontriSelva.scansa(Vector3(float(c.x), 0, float(c.z)))
		var e := _persona(String(c.chi), p, 10 + int(c.i) + _giro * 10)
		var finta := c.has("f")
		var gia := -1                # di chi sono le parole che sta ripetendo
		for k in range((D.veri as Array).size()):
			if String(D.veri[k].dice) == String(c.m) or String(D.veri[k].grazie) == String(c.m):
				gia = k
		var grazie := gia >= 0 and String(D.veri[gia].grazie) == String(c.m)
		if finta and e.corpo != null:
			e.corpo.scale *= Vector3(1.0, 1.08, 1.0)
			var coda := MeshInstance3D.new()
			coda.mesh = Esattori._tubo([Vector3(0, 0.42, -0.12), Vector3(0.05, 0.22, -0.34), Vector3(0.16, 0.20, -0.62), Vector3(0.22, 0.42, -0.80), Vector3(0.12, 0.66, -0.84), Vector3(0.0, 0.70, -0.72)], 0.035, 7, 0.45)
			coda.material_override = Edifici.mat(Color(0.30, 0.19, 0.10), 0.95)
			e.add_child(coda)
		# dietro a ognuno la nebbia è un poco più chiara, e si accende quando parla: da lontano si vede una sagoma, vera o finta che sia
		var alone := OmniLight3D.new()
		alone.light_color = Color(0.70, 0.88, 0.92)
		alone.omni_range = 6.5
		alone.light_energy = 0.0
		alone.light_volumetric_fog_energy = 5.0
		alone.position = Vector3(0, 2.3, -1.9)
		e.add_child(alone)
		_chi[int(c.i)] = {"alone": alone, "detto": 99.0, "e": e, "chi": String(c.chi), "m": String(c.m), "f": finta, "quando": _t + 0.7 + int(c.i) * 1.25, "testa": p + Vector3(0, 2.35, 0),
			"suono": "selva/grazie" if grazie else ("selva/perso_%d" % (gia + 1) if gia >= 0 else "selva/finto_%d" % (1 + int(c.i) % 2)), "tono": randf_range(1.14, 1.24) if finta and gia >= 0 else randf_range(0.97, 1.03)}

	## Via il mantello: lo straccio vola, e dentro non c'era nessuno.
	func _sotto_il_mantello(c: Dictionary) -> void:
		var e := c.e as Entita
		var p := e.global_position
		gioco.fx.petali(p + Vector3(0, 1.3, 0), Color(0.24, 0.19, 0.12), 26, 0.7, 1.6, -0.9, Vector2(0.20, 0.34))
		gioco.fx.fumo(p + Vector3(0, 0.9, 0), Color(0.42, 0.46, 0.42), 9, 0.6, 1.0, 1.1, 0.5)
		Suoni.qui("selva/fronde", p, 0.0, 1.1, 2)
		e.queue_free()

	func passa(dt: float) -> void:
		if not _attesi.is_empty():
			_chiama(_attesi.pop_front())
		elif _tornano.size() < _gia:
			var g := _tornano.size() + 1
			_tornano.append([_persona(String(D.veri[g - 1].chi), _posto(g), g), _posto(g), true])
		_alta = lerpf(_alta, _alta_a, 1.0 - exp(-dt * 1.7))
		var guizzo := 1.0 + 0.10 * sin(_t * 9.0) + 0.06 * sin(_t * 23.0)
		if _in_piu > 2.6 and _in_piu < 4.6:                # la voce in più: la fiamma si fa piccola
			guizzo *= 0.35
		_gancio.position.y = qui().y + lerpf(1.95, 3.95, _alta) + 0.03 * sin(_t * 1.6)
		_gancio.rotation = Vector3(0.05 * sin(_t * 1.3), 0, 0.06 * sin(_t * 1.7))
		var cima := qui().y + 4.30
		_filo.position = Vector3(_gancio.position.x, (cima + _gancio.position.y) * 0.5, _gancio.position.z)
		_filo.scale.y = maxf(0.05, cima - _gancio.position.y)
		_luce.light_energy = lerpf(0.9, 4.4, _alta) * guizzo
		_luce.omni_range = lerpf(7.0, 19.0, _alta)
		var meta := (0.040 + 0.020 * mini(_sbagli, 3)) if vivo else 0.0
		_fitta = move_toward(_fitta, meta, dt * 0.03)
		_nebbia.density = _fitta
		_buco.density = -_fitta * 0.85
		for i in _chi:
			var c: Dictionary = _chi[i]
			var e := c.e as Entita
			if c.f and e.corpo != null:                    # tre scimmie una sull'altra non stanno mai del tutto ferme
				e.corpo.rotation.z = 0.045 * sin(_t * 3.1 + i * 2.0) + 0.02 * sin(_t * 7.3 + i)
			if _t >= float(c.quando):
				c.quando = _t + float(D.ogni) / 1000.0 + randf_range(-0.3, 0.5)
				voce(c.testa, c.m, c.suono, float({"selva/finto_1": 9.0, "selva/finto_2": 6.5}.get(c.suono, 4.0)), c.tono, 3.0)          # quelle finte cominciano piano: pareggiate, sennò si capisce dal volume chi mente
				c.detto = 0.0
			c.detto = float(c.detto) + dt
			(c.alone as OmniLight3D).light_energy = move_toward((c.alone as OmniLight3D).light_energy, 0.7 + 2.0 * exp(-float(c.detto) * 0.7), dt * 3.0)
		for q in _tornano:
			var e := q[0] as Entita
			if not is_instance_valid(e) or q[2]:
				continue
			var v := Vector2(q[1].x - e.bx, q[1].z - e.bz)
			if v.length() < 0.15:
				q[2] = true
				e.br = atan2(qui().x - e.x, qui().z - e.z)
				continue
			v = v.normalized() * minf(v.length(), 4.8 * dt)
			e.bx += v.x
			e.bz += v.y
			e.br = atan2(v.x, v.y)
		for i in range(_pile.size() - 1, -1, -1):           # una sull'altra per un attimo, e poi giù tutte e tre
			var pila: Array = _pile[i]
			pila[1] += dt
			var tutte := true
			for k in range((pila[0] as Array).size()):
				var e: Entita = gioco._ent(pila[0][k])
				if e != null and e.corpo != null:
					var alto := maxf(0.0, k * 0.92 - 7.0 * pow(maxf(0.0, float(pila[1]) - 0.35), 2.0) * 2.4)
					e.corpo.position.y = alto
					tutte = tutte and alto <= 0.0
			if tutte and float(pila[1]) > 0.6 or float(pila[1]) > 3.0:
				_pile.remove_at(i)
		if _in_piu >= 0.0:
			var prima := _in_piu
			_in_piu += dt
			if prima < 3.0 and _in_piu >= 3.0:              # ci sono tutti e quattro. E qualcuno, laggiù, dice ancora il nome di chi ascolta
				var a: float = gioco.yaw + PI + 0.5
				var laggiu := qui() + Vector3(sin(a) * 30.0, 2.2, cos(a) * 30.0)
				voce(laggiu, gioco.me.nome + ".", "esattore_voce", 3.0, 1.0, 3.2, 28)
				for q in _tornano:
					if is_instance_valid(q[0]):
						(q[0] as Entita).br = a


# ==================================================================== il Quattro
class Conta:
	extends Incontri.Cosa
	var _cespi: Array = []       # { n, cappello, fronte: [canne davanti], dove, da (l'ultima volta che si è scosso), forza }
	var _vuoto := -1             # il cappello che adesso ha in testa lui
	var _detti: Array = []       # chi ha già parlato in questa conta
	var _svela := -1.0

	func posto_cespo(i: int) -> Vector3:
		var a := float(D.giro) + i * PI * 0.5
		return Dati.suolo(qui().x + sin(a) * float(D.raggio), qui().z + cos(a) * float(D.raggio))

	func metti() -> void:
		var dado := RandomNumberGenerator.new()
		dado.seed = 432
		for i in range(4):
			var p := posto_cespo(i)
			var n := Node3D.new()
			n.position = p
			n.rotation.y = atan2(qui().x - p.x, qui().z - p.z)          # +z è verso chi sta in mezzo
			add_child(n)
			var dietro: Array[Node3D] = []
			var davanti: Array[Node3D] = []
			for q in [Vector3(-0.75, 0, -0.75), Vector3(0.1, 0, -1.05), Vector3(0.85, 0, -0.7), Vector3(-1.7, 0, -0.5), Vector3(1.7, 0, -0.55)]:
				dietro.append(IncontriSelva.canne(n, q + Vector3(dado.randf_range(-0.12, 0.12), 0, dado.randf_range(-0.12, 0.12)), dado.randf() * TAU, dado.randf_range(0.52, 0.74)))
			for x in [-1.22, 1.22]:
				davanti.append(IncontriSelva.canne(n, Vector3(x, 0, 0.1), dado.randf() * TAU, dado.randf_range(0.46, 0.56)))
			for x in [-0.72, 0.05, 0.76]:
				davanti.append(IncontriSelva.canne(n, Vector3(x, -0.05, 1.05 - 0.2 * absf(x)), dado.randf() * TAU, dado.randf_range(0.36, 0.44), "cespuglio"))
			# chi aspetta: un bastone, un mantello di paglia, una testa in ombra, un cappello. Da fuori sono quattro persone
			var chi := Node3D.new()
			chi.position = Vector3(0, 0, 0.45)
			n.add_child(chi)
			Edifici.cilindro(0.028, 0.034, 1.84, Vector3(0, 0.92, 0), Edifici.mat(Color(0.36, 0.38, 0.17), 0.7), chi, 6)
			var panni := IncontriSelva.mantello(chi)
			var testa := MeshInstance3D.new()
			var palla := SphereMesh.new()
			palla.radius = 0.13
			palla.height = 0.28
			testa.mesh = palla
			testa.material_override = Edifici.mat(Color(0.012, 0.012, 0.010), 1.0)
			testa.position = Vector3(0, 1.70, 0.02)
			chi.add_child(testa)
			_cespi.append({"n": n, "chi": chi, "panni": panni, "testa": testa, "cappello": IncontriSelva.cappello(chi, Vector3(0, 1.84, 0.02)), "davanti": davanti, "dietro": dietro, "dove": p, "da": 99.0, "forza": 0.0, "nod": 0.0})

	func mira(bene: bool) -> Vector3:
		if _detti.size() < 3:
			return Vector3.INF
		return posto_cespo(6 - int(_detti[0]) - int(_detti[1]) - int(_detti[2])) if bene else posto_cespo(int(_detti[1]))

	func _scuoti(i: int, forza: float) -> void:
		_cespi[i].da = 0.0
		_cespi[i].forza = forza
		var p: Vector3 = _cespi[i].dove
		gioco.fx.petali(p + Vector3(0, 2.4, 0), Color(0.24, 0.34, 0.10), int(14 * forza), 1.1, 2.4, -0.75, Vector2(0.07, 0.24))
		Suoni.qui("selva/fronde", p + Vector3(0, 1.5, 0), -3.0 + 4.0 * forza, randf_range(0.92, 1.08), 2)

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"zitti":
				vivo = true
				dico("Non canta più neanche un uccello.")
			"voce":
				vivo = true
				var i := int(m.i)
				_scuoti(i, 0.55)
				_cespi[i].nod = 1.0
				if int(m.n) == 1:
					_detti.clear()
				_detti.append(i)
				voce(_cespi[i].dove + Vector3(0, 2.45, 0), String(D.voci[int(m.n) - 1]), "selva/conta_%d" % int(m.n), 5.0, 1.0, 1.5, 32)
			"frusta":
				var i := int(m.i)
				_scuoti(i, 1.0)
				var c := (_cespi[i].davanti as Array)[0] as Node3D
				var tw := create_tween()                     # una canna tenuta piegata, e lasciata andare
				tw.tween_property(c, "rotation:x", 1.15, 0.07)
				tw.tween_property(c, "rotation:x", 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				Suoni.qui("lotta/fendente_2", _cespi[i].dove, 2.0, 1.3, 2)
				Suoni.qui("lotta/su_legno_2", _cespi[i].dove, 3.0, 1.1, 2)
				gioco.fx.scuoti(0.3)
			"preso":
				_esce(int(m.i))
				voce(_cespi[int(m.i)].dove + Vector3(0, 3.9, 0), "Quat…", "creature/uomo_colpito_2", 2.0, 0.9, 1.8, 28)
				_in_ginocchio([m.d], float(m.ms))
				get_tree().create_timer(0.2).timeout.connect(_in_ginocchio.bind([m.d], float(m.ms) - 200.0))          # l'entità arriva col messaggio dopo
				gioco.fx.schianto_polvere(_cespi[int(m.i)].dove, 1.4, true)
				gioco.fx.scuoti(0.35)
			"spalle":
				_esce(int(m.i))
				var p := Dati.suolo(float(m.x), float(m.z))
				voce(p + Vector3(0, 3.9, 0), "Quattro.", "selva/conta_3", 6.0, 0.72, 1.8, 34)
				gioco.fx.petali(p + Vector3(0, 1.4, 0), Color(0.22, 0.30, 0.10), 26, 0.8, 1.6, -0.6, Vector2(0.07, 0.24))
				Suoni.qui("lotta/pugnale_pianta_2", p, 3.0, 0.9, 3)
				gioco.fx.scuoti(0.6)
			"sparisce":
				var p := Dati.suolo(float(m.x), float(m.z))
				_giu.clear()
				if _vuoto >= 0:
					(_cespi[_vuoto].chi as Node3D).visible = true
					_scuoti(_vuoto, 0.7)
				_vuoto = -1
				gioco.fx.petali(p + Vector3(0, 1.1, 0), Color(0.24, 0.34, 0.11), 46, 0.9, 2.0, 0.25, Vector2(0.08, 0.26))
				gioco.fx.fumo(p + Vector3(0, 0.8, 0), Color(0.20, 0.25, 0.16), 8, 0.6, 0.9, 1.1, 0.7)
				Suoni.qui("lotta/ombra_passo_1", p, 0.0, 1.1, 2)
			"fine":
				if int(m.ok) == 1:
					_svela = 0.0
				elif _vuoto >= 0:
					(_cespi[_vuoto].chi as Node3D).visible = true
					_vuoto = -1

	func _esce(i: int) -> void:
		_vuoto = i
		_giu.clear()
		(_cespi[i].chi as Node3D).visible = false
		_scuoti(i, 1.3)

	func passa(dt: float) -> void:
		for c in _cespi:
			c.da += dt
			var q: float = c.forza * exp(-float(c.da) * 3.2)
			for l in [c.davanti, c.dietro]:
				for k in range((l as Array).size()):
					var n := l[k] as Node3D
					if _svela < 0.0 and n.rotation.x < 0.5:
						n.rotation.x = 0.10 * q * sin(c.da * 26.0 + k * 1.7) + 0.012 * sin(_t * 0.9 + k)
						n.rotation.z = 0.10 * q * cos(c.da * 23.0 + k * 2.1)
			c.nod = move_toward(float(c.nod), 0.0, dt * 1.6)
			var h := c.cappello as Node3D
			h.rotation = Vector3(0.12 + 0.30 * sin(float(c.nod) * PI) + 0.05 * q * sin(c.da * 30.0), 0, 0.03 * sin(_t * 1.1 + c.dove.x))
			(c.chi as Node3D).rotation = Vector3(0.13 * sin(float(c.nod) * PI), 0, 0.02 * sin(_t * 0.7 + c.dove.z))
		if _svela < 0.0:
			return
		# caduto lui, le canne si aprono da sole e i mantelli cadono: tre cappelli, appesi a tre canne
		var prima := _svela
		_svela += dt
		if prima < 1.2 and _svela >= 1.2:
			for i in range(4):
				if i != _vuoto:
					_scuoti(i, 0.8)
		if prima < 2.0 and _svela >= 2.0:
			for i in range(4):
				if i != _vuoto:
					(_cespi[i].testa as Node3D).visible = false
					var cade := create_tween().set_parallel()
					cade.tween_property(_cespi[i].panni, "scale", Vector3(1.5, 0.07, 1.5), 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
					gioco.fx.schianto_polvere((_cespi[i].chi as Node3D).global_position, 0.8, true)
		if prima < 2.4 and _svela >= 2.4:
			gioco.hud.momenti.zona("Dietro le canne non c'è nessuno", "Tre cappelli, appesi a tre canne")
			Suoni.qui("esattore_rintocco", qui(), -10.0, 0.8, 2)
		var u := smoothstep(1.2, 3.0, _svela)
		if prima < 1.8 and _svela >= 1.8:                    # un po' di luna su ognuno dei tre
			for i in range(4):
				if i != _vuoto:
					var l := OmniLight3D.new()
					l.light_color = Color(1.0, 0.96, 0.88)
					l.omni_range = 4.5
					l.light_energy = 0.0
					l.position = Vector3(0, 2.9, 1.4)
					(_cespi[i].n as Node3D).add_child(l)
					create_tween().tween_property(l, "light_energy", 0.95, 1.4)
		for i in range(4):
			for k in range((_cespi[i].davanti as Array).size()):
				var n := (_cespi[i].davanti as Array)[k] as Node3D
				n.rotation.z = (1.0 if n.position.x < 0.0 else -1.0) * 1.05 * u
				n.position.y = -0.4 * u


# ==================================================================== la prima voce
class Eco:
	extends Incontri.Cosa
	const ALTA := 2.7
	const LAGGIU := 12.0         # a quanti metri dall'ultima canna si volta la tigre
	var _giri := {}              # k → [ { n, bocca, brace (materia), rotta, da } ]
	var _k := -1
	var _prima := -1             # chi ha parlato per primo in questo giro
	var _fine := -1.0
	var _tigre: Entita
	var _impronte: Array = []
	var _dove_fine := Vector3.ZERO
	var _verso_fine := Vector3.FORWARD

	func centro(k: int) -> Vector3:
		return posto(D, D.strada[clampi(k, 0, (D.strada as Array).size() - 1)])

	func qui() -> Vector3:
		return centro(maxi(_k, 0)) if not D.is_empty() else Vector3.ZERO

	func posto_canna(k: int, i: int) -> Vector3:
		var a := float(D.giro) + k * 0.9 + float(i) / int(D.canne) * TAU
		var c := centro(k)
		return Dati.suolo(c.x + sin(a) * float(D.raggio), c.z + cos(a) * float(D.raggio))

	func metti() -> void:
		_giri[clampi(int(inc._aperti.get(id, 0)), 0, 4)] = []

	## Tutto il giro, subito: serve quando qualcuno parla e il giro non è ancora finito (se no ne nasce una per fotogramma, in `passa`).
	func _anello(k: int) -> Array:
		var l: Array = _giri.get_or_add(k, [])
		while l.size() < int(D.canne):
			_canna(k, l)
		return l

	## Una canna cava: grossa come una gamba, coi nodi, tagliata di sbieco in cima, e una bocca all'altezza di quella di una persona.
	func _canna(k: int, l: Array) -> void:
		var i := l.size()
		if i < int(D.canne):
			var p := posto_canna(k, i)
			var n := Node3D.new()
			n.position = p
			n.rotation.y = atan2(centro(k).x - p.x, centro(k).z - p.z)
			add_child(n)
			var h := ALTA + 0.35 * sin(i * 2.7 + k)
			var mi := MeshInstance3D.new()
			mi.mesh = _forma_canna(h, 0.235, i + k * 7)
			mi.material_override = _verde()
			n.add_child(mi)
			var brace := StandardMaterial3D.new()
			brace.albedo_color = Color(0.008, 0.012, 0.006)
			brace.emission_enabled = true
			brace.emission = Color(0.42, 0.95, 0.40)
			brace.emission_energy_multiplier = 0.0
			var bocca := MeshInstance3D.new()
			var s := SphereMesh.new()
			s.radius = 0.12
			s.height = 0.24
			s.radial_segments = 14
			s.rings = 7
			bocca.mesh = s
			bocca.scale = Vector3(0.85, 1.35, 0.35)
			bocca.position = Vector3(0, 1.52, 0.215)
			bocca.material_override = brace
			n.add_child(bocca)
			for q in range(3):          # foglie ai nodi
				IncontriSelva.canne(n, Vector3(0.18 * sin(q * 2.1), 0.02, -0.25), q * 2.0 + i, 0.34 + 0.05 * q, "cespuglio")
			l.append({"n": n, "bocca": bocca, "brace": brace, "rotta": false, "da": 99.0, "piega": 0.0, "piega_a": 0.0, "forma": mi})

	static var _pelle: StandardMaterial3D = null
	static func _verde() -> StandardMaterial3D:
		if _pelle == null:
			_pelle = StandardMaterial3D.new()
			_pelle.vertex_color_use_as_albedo = true
			_pelle.vertex_color_is_srgb = true
			_pelle.roughness = 0.42
			_pelle.cull_mode = BaseMaterial3D.CULL_DISABLED
		return _pelle

	static func _forma_canna(h: float, r: float, seme: int) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var giri := 16
		var righe := []              # [quota, raggio, colore, quanto è di sbieco]
		var y := -0.25
		var nodo := 0
		while y < h - 0.2:
			var c := Color(0.38, 0.49, 0.18).lerp(Color(0.55, 0.55, 0.24), fposmod(sin(seme * 12.7 + nodo * 3.1) * 43.7, 1.0) * 0.6)
			righe.append([y + 0.02, r * 1.10, c.darkened(0.45), 0.0])
			righe.append([y + 0.06, r * 0.99, c.lightened(0.10), 0.0])
			righe.append([minf(y + 0.50, h - 0.2), r * 0.96, c, 0.0])
			y += 0.54
			nodo += 1
		var bordo := Color(0.62, 0.56, 0.34)
		righe.append([h, r * 0.95, bordo, 0.30])
		righe.append([h - 0.01, r * 0.74, bordo.darkened(0.2), 0.30])
		righe.append([h - 0.9, r * 0.70, Color(0.012, 0.016, 0.008), 0.0])
		for i in range(righe.size() - 1):
			for k in range(giri):
				var q := []
				for v in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
					var w: Array = righe[v[0]]
					var a: float = TAU * v[1] / giri
					q.append([Vector3(sin(a) * w[1], w[0] - cos(a) * w[3], cos(a) * w[1]), w[2], Vector3(sin(a), 0.0, cos(a)) * (1.0 if i < righe.size() - 2 else -1.0)])
				for j in [0, 1, 2, 0, 2, 3]:
					st.set_color(q[j][1])
					st.set_normal(q[j][2])
					st.add_vertex(q[j][0])
		return st.commit()

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"anello":
				vivo = true
				_k = int(m.n)
				_prima = -1
				_giri.get_or_add(_k, [])
			"voce":
				vivo = true
				_k = int(m.n)
				_anello(_k)
				for i in m.get("r", []):
					_rompi(_giri[_k][int(i)], false)
				var c: Dictionary = _giri[_k][int(m.i)]
				var p: Vector3 = (c.bocca as Node3D).global_position
				var prima := int(m.e) == 0
				if prima:
					_prima = int(m.i)
				c.da = 0.0
				gioco.fx.fumo(p, Color(0.60, 0.72, 0.62), 5, 0.10, 1.1, 0.42, 0.5)
				voce(p + Vector3(0, 0.75, 0), String(m.m), ("selva/voce_%d" if prima else "selva/eco_%d") % (_k + 1), 5.0 if prima else 1.0, 1.0 if prima else 1.0 - 0.05 * int(m.e), 2.4)
			"spacca":
				_rompi(_anello(int(m.n))[int(m.i)], true)
			"giusta":
				var c: Dictionary = _anello(int(m.n))[int(m.i)]
				c.piega_a = 1.0
				var p: Vector3 = (c.n as Node3D).global_position
				gioco.fx.petali(p + Vector3(0, 2.0, 0), Color(0.62, 0.92, 0.46), 34, 0.9, 2.6, 0.12, Vector2(0.07, 0.20), true, Color(0.92, 1.0, 0.66))
				Suoni.qui("campanelle", p, -5.0, 1.15, 2)
				if int(m.n) + 1 >= (D.strada as Array).size():
					_in_fondo(int(m.i))
				else:                    # si piega, e indica dove andare
					var dopo := centro(int(m.n) + 1)
					(c.n as Node3D).rotation.y = atan2(dopo.x - p.x, dopo.z - p.z)

	func mira(bene: bool) -> Vector3:
		if _fine >= 0.0:                 # in fondo: dove si volta la tigre
			return _dove_fine + _verso_fine * LAGGIU
		if _prima < 0 or (_giri[_k] as Array).size() < int(D.canne):
			return Vector3.INF
		var i := _prima
		if not bene:
			for j in range(int(D.canne)):
				if j != _prima and not _giri[_k][j].rotta:
					i = j
		return posto_canna(_k, i)

	func _rompi(c: Dictionary, adesso: bool) -> void:
		if c.rotta:
			return
		c.rotta = true
		(c.bocca as Node3D).visible = false
		var n := c.n as Node3D
		for q in [-1.0, 1.0]:                        # si apre in due per il lungo
			var meta := (c.forma as MeshInstance3D).duplicate() as MeshInstance3D
			meta.scale = Vector3(0.52, 1.0, 0.95)
			meta.position.x = 0.10 * q
			n.add_child(meta)
			if adesso:
				create_tween().tween_property(meta, "rotation:z", -1.05 * q, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			else:
				meta.rotation.z = -1.05 * q
		(c.forma as Node3D).visible = false
		if adesso:
			var p := n.global_position
			Suoni.qui("selva/spacca", p, 5.0, 1.0, 3)
			gioco.fx.schegge(p + Vector3(0, 1.4, 0), 16, 6.0)
			gioco.fx.fumo(p + Vector3(0, 1.4, 0), Color(0.45, 0.80, 0.40), 12, 0.6, 1.3, 1.2, 0.7)
			gioco.fx.scuoti(0.35)

	## L'ultima. La canna si piega e dentro non c'è nessuno; per terra, una dopo l'altra, le impronte. In fondo qualcuno si volta.
	func _in_fondo(i: int) -> void:
		_fine = 0.0
		_dove_fine = posto_canna(_k, i)
		_verso_fine = _da_che_parte((_dove_fine - centro(_k)).normalized())

	## Da che parte se n'è andata: verso fuori, se da lì la si vede. Sotto il ciglio di un pendio o dietro un ceppo di canne non la vedrebbe nessuno.
	func _da_che_parte(fuori: Vector3) -> Vector3:
		var vicine: Array[Vector2] = []
		var piante: Dictionary = Dati.gioco.MAPPE.selva.vegetazione
		for specie in piante:
			for e in piante[specie]:
				if absf(float(e[0]) - _dove_fine.x) < 15.0 and absf(float(e[2]) - _dove_fine.z) < 15.0:
					vicine.append(Vector2(float(e[0]) - _dove_fine.x, float(e[2]) - _dove_fine.z))
		var meglio := fuori
		var voto := -INF
		for k in range(16):
			var giro := (1 if k % 2 == 0 else -1) * ceilf(k * 0.5) * TAU / 16.0
			var d := fuori.rotated(Vector3.UP, giro)
			var laggiu := Dati.altezza(_dove_fine.x + d.x * LAGGIU, _dove_fine.z + d.z * LAGGIU)
			var v := -0.8 * absf(giro) - 0.6 * maxf(0.0, _dove_fine.y - laggiu - 1.0)
			for s in range(1, int(LAGGIU)):                        # la terra in mezzo, contando dagli occhi di chi gioca al dorso della tigre
				v -= 3.0 * maxf(0.0, Dati.altezza(_dove_fine.x + d.x * s, _dove_fine.z + d.z * s) - lerpf(_dove_fine.y + 1.8, laggiu + 1.0, s / LAGGIU))
			for n in vicine:
				var avanti := n.dot(Vector2(d.x, d.z))
				if avanti > 1.0 and avanti < LAGGIU + 2.0 and absf(n.cross(Vector2(d.x, d.z))) < 1.4:
					v -= 0.9
			if v > voto:
				voto = v
				meglio = d
		return meglio

	## Un'impronta grande come un piatto: il cuscino e quattro dita, ancora calde.
	func _zampa(dove: Vector3, giro: float) -> MeshInstance3D:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q in [[Vector2(0, -0.05), Vector2(0.150, 0.120)], [Vector2(-0.155, 0.10), Vector2(0.046, 0.066)], [Vector2(-0.058, 0.175), Vector2(0.050, 0.074)], [Vector2(0.058, 0.175), Vector2(0.050, 0.074)], [Vector2(0.155, 0.10), Vector2(0.046, 0.066)]]:
			for k in range(14):
				var a := TAU * k / 14.0
				var b := TAU * (k + 1) / 14.0
				for v in [Vector2.ZERO, Vector2(sin(a), cos(a)), Vector2(sin(b), cos(b))]:
					var w: Vector2 = (q[0] as Vector2) + (v as Vector2) * (q[1] as Vector2)
					var g := w.rotated(-giro)
					var s := Dati.altezza(dove.x + g.x, dove.z + g.y) - dove.y
					st.set_normal(Vector3.UP)
					st.add_vertex(Vector3(g.x, s + 0.035, g.y))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.01, 0.03, 0.015)
		m.emission_enabled = true
		m.emission = Color(0.20, 1.0, 0.50)
		m.emission_energy_multiplier = 0.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = m
		mi.position = dove
		add_child(mi)
		return mi

	func passa(dt: float) -> void:
		for k in _giri:
			if (_giri[k] as Array).size() < int(D.canne):
				_canna(k, _giri[k])
			for c in _giri[k]:
				c.da += dt
				var q := exp(-float(c.da) * 2.0)
				(c.brace as StandardMaterial3D).emission_energy_multiplier = 0.05 + 1.6 * q + (0.9 * c.piega if c.piega > 0.0 else 0.0)
				c.piega = move_toward(float(c.piega), float(c.piega_a), dt * 0.8)
				var u := smoothstep(0.0, 1.0, float(c.piega))
				(c.n as Node3D).rotation.x = 0.50 * u + 0.018 * q * sin(c.da * 31.0)
				(c.n as Node3D).rotation.z = 0.014 * sin(_t * 0.8 + (c.n as Node3D).position.x)
		if _fine < 0.0:
			return
		var prima := _fine
		_fine += dt
		var passa_da := func(t: float) -> bool: return prima < t and _fine >= t
		if passa_da.call(0.9):
			dico("Dentro non c'è nessuno.")
		if _impronte.size() < 9 and _fine > 1.9 + _impronte.size() * 0.24:          # una dopo l'altra
			var n := _impronte.size()
			var lato := Vector3(_verso_fine.z, 0, -_verso_fine.x) * (0.27 if n % 2 == 0 else -0.27)
			var p := _dove_fine + _verso_fine * (0.9 + n * 0.95) + lato
			_impronte.append(_zampa(Dati.suolo(p.x, p.z), atan2(_verso_fine.x, _verso_fine.z)))
		for q in range(_impronte.size()):
			((_impronte[q] as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 0.25 + 1.5 * exp(-(_fine - 1.9 - q * 0.24) * 0.9)
		if passa_da.call(1.2):
			var t := _dove_fine + _verso_fine * LAGGIU
			_tigre = figura("tigre_smeraldo", Dati.suolo(t.x, t.z), atan2(-_verso_fine.x, -_verso_fine.z))
			_tigre.visible = false
		if passa_da.call(4.0):
			_tigre.visible = true
			Suoni.qui("creature/tigre_avvisa_2", _tigre.global_position, 0.0, 0.72, 3)
		if passa_da.call(5.4):
			gioco.hud.momenti.zona("Per terra ci sono impronte di tigre", "L'erba è ancora calda")
		if _fine > 6.4 and is_instance_valid(_tigre):          # si volta, e se ne va fra le canne
			var a := atan2(_verso_fine.x, _verso_fine.z) + 0.35
			_tigre.br = a
			_tigre.bx += sin(a) * 4.0 * dt
			_tigre.bz += cos(a) * 4.0 * dt
			if _fine > 11.0:
				_tigre.queue_free()
