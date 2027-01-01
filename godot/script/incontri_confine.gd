class_name IncontriConfine
## I tre incontri prima del 30 (12, 19 e 23; dati in shared/incontri.js, regole in server/incontri.js, note/incontri.md), nel mondo aperto: il campo degli spaventapasseri, la fossa dei soldati, la tigre che
## cammina nelle orme di chi gioca. Le forme: tools/effetti/confine.py → modelli/confine.glb. I suoni: tools/suoni/confine.py.

## Le cinque stoffe degli spauracchi (rosso, bianco, sacco, indaco, china) e l'argilla dei visi, per lo shader dei villaggi.
const MATERIE := {
	"spauracchio": {"shader": preload("res://shader/borgo.gdshader"), "stoffa_0": Color(0.62, 0.085, 0.06), "stoffa_1": Color(0.88, 0.85, 0.78), "stoffa_2": Color(0.78, 0.67, 0.48), "stoffa_3": Color(0.13, 0.18, 0.34),
		"stoffa_4": Color(0.045, 0.040, 0.050), "paglia": Color(0.80, 0.62, 0.33), "paglia_scura": Color(0.45, 0.31, 0.16), "lacca": Color(0.47, 0.075, 0.07)},
	"viso": {"shader": preload("res://shader/borgo.gdshader"), "pietra": Color(0.74, 0.43, 0.29), "pietra_scura": Color(0.43, 0.22, 0.15), "muschio": 0.0},
}
const TINTE := [Color(0.30, 0.22, 0.15), Color(0.20, 0.21, 0.30), Color(0.34, 0.11, 0.09), Color(0.24, 0.26, 0.15), Color(0.17, 0.15, 0.19)]          # di chi era la giacca
const CAPO := 1.5                # quanto è più grande la testa di com'è scolpita: la faccia si deve leggere da una decina di metri


static func forme() -> void:
	var di := {"viso_1": "viso", "viso_2": "viso", "viso_3": "viso"}
	for n in ["croce", "veste", "cappello", "testa_0", "testa_1", "testa_2", "testa_3", "testa_4", "testa_5"]:
		di["spauracchio_" + n] = "spauracchio"
	for n in ["ceppo_pittore", "covone", "rastrelliera", "fascina", "campanello"]:
		di[n] = "spauracchio"
	Scolpiti.unisci("confine", di, MATERIE)


## Uno spauracchio del campo di miglio, con la faccia numero `k` (1 il nonno, 2 la zia, 3 il bambino, 4 lo zio, 5 la nonna). Guarda verso +z. La testa è un figlio suo: «testa».
static func spauracchio(k: int) -> Node3D:
	forme()
	var g := Node3D.new()
	Scolpiti.crea("spauracchio_croce", g, Vector3.ZERO, 0.0, 1.0, {}, 120.0)
	Scolpiti.crea("spauracchio_veste", g, Vector3.ZERO, 0.0, 1.0, {"stoffa_3": TINTE[(k - 1) % TINTE.size()]}, 120.0)
	var t := Node3D.new()
	t.name = "testa"
	t.position = Vector3(0, 1.985, 0.015)
	t.rotation = Vector3(0.05, 0, [0.0, 0.10, -0.08, 0.13, -0.05, 0.09][k])
	t.scale = Vector3.ONE * CAPO
	g.add_child(t)
	Scolpiti.crea("spauracchio_testa_%d" % k, t, Vector3.ZERO, 0.0, 1.0, {}, 120.0)
	if k == 1:
		var c := Scolpiti.crea("spauracchio_cappello", t, Vector3(0.0, 0.318, -0.030), 0.4, 0.80, {}, 120.0)
		c.rotation.x = -0.30          # calcato all'indietro: la faccia si deve vedere anche dall'alto
	return g


## La testa che stavano dipingendo, infilata sul suo ceppo. Il figlio «testa» si volta da solo.
static func a_meta() -> Node3D:
	forme()
	var g := Node3D.new()
	Scolpiti.crea("ceppo_pittore", g, Vector3.ZERO, 0.0, 1.0, {}, 60.0)
	var t := Node3D.new()
	t.name = "testa"
	t.position = Vector3(0, 0.66, -0.03)
	t.scale = Vector3.ONE * CAPO
	g.add_child(t)
	Scolpiti.crea("spauracchio_testa_0", t, Vector3.ZERO, 0.0, 1.0, {}, 60.0)
	return g


static var _asta: ArrayMesh
## Una freccia, con la punta nell'origine e le penne verso +z.
static func freccia() -> ArrayMesh:
	if _asta != null:
		return _asta
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var legno := Color(0.34, 0.24, 0.14)
	for k in range(5):                       # l'asta, a cinque lati
		var a := TAU * k / 5.0
		var b := TAU * (k + 1) / 5.0
		var u := Vector3(cos(a), sin(a), 0) * 0.013
		var v := Vector3(cos(b), sin(b), 0) * 0.013
		for p in [u, v + Vector3(0, 0, 0.86), v, u, u + Vector3(0, 0, 0.86), v + Vector3(0, 0, 0.86)]:
			st.set_color(legno)
			st.set_normal((u + v).normalized())
			st.add_vertex(p)
	for k in range(3):                       # le penne
		var a := TAU * k / 3.0 + 0.3
		var n := Vector3(-sin(a), cos(a), 0)
		var fuori := Vector3(cos(a), sin(a), 0)
		for p in [Vector3(0, 0, 0.60), fuori * 0.062 + Vector3(0, 0, 0.68), fuori * 0.055 + Vector3(0, 0, 0.84), Vector3(0, 0, 0.60), fuori * 0.055 + Vector3(0, 0, 0.84), Vector3(0, 0, 0.84)]:
			st.set_color(Color(0.50, 0.11, 0.08) if k == 0 else Color(0.66, 0.62, 0.54))
			st.set_normal(n)
			st.add_vertex(p)
	_asta = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_asta.surface_set_material(0, m)
	return _asta


## Una scena fatta di tante cose pesanti: se ne mette una per fotogramma, sennò arrivandoci il gioco si ferma un istante.
class Scena:
	extends Incontri.Cosa
	var _opera: Array[Callable] = []

	func _process(dt: float) -> void:
		if not _opera.is_empty():
			(_opera.pop_front() as Callable).call()
		super(dt)

	## Tutto quello che manca, subito (è già cominciato, e serve adesso).
	func _finisci() -> void:
		while not _opera.is_empty():
			(_opera.pop_front() as Callable).call()

	func verso() -> float:
		return float(D.qui[2])


# ==================================================================== la faccia più vicina
class Bersagli:
	extends Scena
	const FUOCO := Color(1.0, 0.55, 0.18)
	var _s: Array = []           # gli spauracchi: { n, testa, lume, paglia, stato, gira, gira_a, gira_v, scossa, arde (da quanto), fuoco }
	var _arcieri: Array = []     # i loro numeri
	var _punte: Array[Fuoco] = []          # le punte accese, una per arco
	var _tende := 0              # fino a quando tengono la corda
	var _mira_ora := -2          # su chi: -2 nessuno, -1 chi gioca, da 0 in su uno spauracchio
	var _piantate: MultiMesh     # le frecce rimaste per terra
	var _quante := 0
	var _tiri := 0
	var _mezza: Node3D           # la testa lasciata a metà
	var _fine := -1.0
	var _sguardo := 0.0

	func _davanti(x: float, z: float) -> Vector3:
		return posto(D, [x, z])

	func metti() -> void:
		IncontriConfine.forme()
		for i in range((D.pali as Array).size()):
			_s.append({"n": null, "stato": 0, "gira": PI, "gira_a": PI, "gira_v": 0.0, "scossa": 0.0, "arde": -1.0, "fuoco": null})
			_opera.append(_pianta.bind(i))
		_opera.append(_campo)
		_opera.append(_rialzo)

	func _pianta(i: int) -> void:
		var q: Dictionary = _s[i]
		if q.n != null:
			(q.n as Node).queue_free()
		var n := IncontriConfine.spauracchio(i + 1)
		n.position = _davanti(D.pali[i][0], D.pali[i][1])
		n.scale = Vector3.ONE * 1.12
		add_child(n)
		q.n = n
		q.testa = n.get_node("testa")
		var l := OmniLight3D.new()          # quando gli mirano, la faccia si accende della luce delle punte
		l.light_color = Color(1.0, 0.80, 0.58)
		l.omni_range = 3.2
		l.light_energy = 0.0
		l.position = Vector3(0, 2.25, 1.25)
		n.add_child(l)
		q.lume = l
		q.paglia = Fantoccio._paglia(n)
		(q.paglia as Node3D).position = Vector3(0, 1.9, 0)
		n.rotation.y = verso() + float(q.gira)

	## Ai due lati, dove si passa: le rastrelliere col miglio che asciuga, e i covoni.
	func _campo() -> void:
		var dado := RandomNumberGenerator.new()
		dado.seed = 1207
		var rastrelli: Array[Transform3D] = []
		var mucchi: Array[Transform3D] = []
		for k in range(6):
			for lato in [-1.0, 1.0]:
				var z: float = 4.0 + k * 7.6 + dado.randf_range(-1.0, 1.0) + lato * 1.6
				var dove := _davanti(lato * dado.randf_range(8.0, 9.4), z)
				if (k + (0 if lato < 0.0 else 1)) % 2 == 0:
					rastrelli.append(Transform3D(Basis(Vector3.UP, verso() + PI * 0.5 + dado.randf_range(-0.16, 0.16)), dove))
				else:
					mucchi.append(Transform3D(Basis(Vector3.UP, dado.randf() * TAU).scaled(Vector3.ONE * dado.randf_range(0.82, 1.12)), dove))
					if dado.randf() < 0.6:
						var altro := _davanti(lato * dado.randf_range(6.6, 7.4), z + dado.randf_range(1.6, 2.4))
						mucchi.append(Transform3D(Basis(Vector3.UP, dado.randf() * TAU).scaled(Vector3.ONE * dado.randf_range(0.55, 0.72)), altro))
		Scolpiti.tante("rastrelliera", self, rastrelli, {}, 110.0)
		Scolpiti.tante("covone", self, mucchi, {}, 110.0)
		_piantate = MultiMesh.new()
		_piantate.transform_format = MultiMesh.TRANSFORM_3D
		_piantate.mesh = IncontriConfine.freccia()
		_piantate.instance_count = 60
		_piantate.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _piantate
		mi.visibility_range_end = 60.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-400, -50, -400), Vector3(800, 200, 800))
		add_child(mi)

	## Dove stanno loro: i fasci di bambù, il braciere a cui accendono le punte, e dietro, sul ceppo, quella che stavano dipingendo.
	func _rialzo() -> void:
		for k in range(4):
			var x := -3.15 + k * 2.1
			Scolpiti.crea("fascina", self, _davanti(x, float(D.fondo) - 1.5 - 0.3 * (k % 2)), verso() + PI, 1.0, {}, 110.0)
		var b := Fuoco.falo(0.6)
		b.position = _davanti(0.0, float(D.fondo) + 3.4)
		add_child(b)
		_mezza = IncontriConfine.a_meta()
		_mezza.position = _davanti(-3.4, float(D.fondo) + 5.6)
		_mezza.rotation.y = verso() + PI
		add_child(_mezza)
		Edifici.candela(Vector3(-0.13, 0.58, -0.16), 0.12, _mezza)

	func messaggio(m: Dictionary) -> void:
		_finisci()
		match String(m.k):
			"campo":
				_arcieri = m.su
				if not vivo:
					gioco.hud.momenti.zona("Il campo degli spaventapasseri", "Tirano alla faccia più vicina: voltagliene una")
				vivo = true
				for i in range(_s.size()):
					_stato(i, int(m.pali[i]))
			"girato":
				_gira(int(m.i))
			"tendono":
				vivo = true
				_tiri += 1
				_tende = Gesti.ora() + int(m.ms)
				_mira_ora = -2
				var la := _davanti(0, float(D.fondo))
				Suoni.qui("confine/tende", _verso_loro(11.0), 6.0, randf_range(0.94, 1.06), 3)
				if _tiri % 2 == 1:
					voce(la + Vector3(0, 3.4, 0), "Tendete.", "", 0.0, 1.0, 1.3, 24)
				for i in _arcieri:
					var e: Entita = gioco._ent(i)
					if e != null and e.corpo != null:
						e.corpo.carica_colpo(float(m.ms))
			"tirano":
				_raffica(m)
			"mischia":
				_tende = 0
				var e: Entita = gioco._ent(_arcieri[0]) if not _arcieri.is_empty() else null
				voce((e.testa() if e != null else _davanti(0, float(D.fondo))) + Vector3(0, 0.7, 0), "È qua sotto!", "creature/uomo_avvisa_1", 3.0, 1.05, 1.9, 26)
			"fine":
				_tende = 0
				if int(m.ok) == 1:
					_fine = 0.0

	## Un suono che viene da laggiù, ma non da cinquanta metri: lo si deve sentire correndo.
	func _verso_loro(quanto: float) -> Vector3:
		var v := _davanti(0, float(D.fondo)) - (gioco.me.global_position as Vector3)
		return gioco.me.global_position + v.limit_length(quanto) + Vector3(0, 1.5, 0)

	func _stato(i: int, st: int) -> void:
		var q: Dictionary = _s[i]
		if int(q.stato) == 2 and st < 2:
			q.arde = -1.0
			q.fuoco = null
			_pianta(i)
		q.stato = st
		q.gira_a = PI if st == 0 else 0.0
		if st == 2 and float(q.arde) < 0.0:
			_brucia(i, false)

	func _gira(i: int) -> void:
		var q: Dictionary = _s[i]
		if int(q.stato) != 0:
			return
		q.stato = 1
		q.gira_a = 0.0
		q.gira_v = -7.0
		(q.paglia as GPUParticles3D).restart()
		var p := (q.n as Node3D).global_position + Vector3(0, 1.4, 0)
		Suoni.qui("confine/tende", p, -4.0, 1.5, 2)
		Suoni.qui("lotta/su_legno_%d" % (1 + i % 3), p, 0.0, 0.8, 2)

	## La faccia più vicina a loro, adesso: lo stesso conto che fa il server quando la corda scatta.
	func _piu_vicina() -> int:
		var meglio := 1.5
		var chi := -2
		for i in range(_s.size()):
			if int(_s[i].stato) == 1 and float(D.pali[i][1]) > meglio:
				meglio = float(D.pali[i][1])
				chi = i
		var io := _conta(gioco.me.global_position)
		if io.y > 1.5 and absf(io.x) < float(D.largo) + 3.0 and io.y - 0.6 > meglio:
			chi = -1
		return chi

	## Dov'è un punto del mondo contando dal principio del campo: (di lato, in avanti).
	func _conta(p: Vector3) -> Vector2:
		var d := Vector2(p.x - float(D.qui[0]), p.z - float(D.qui[1]))
		var s := sin(verso())
		var c := cos(verso())
		return Vector2(d.x * c - d.y * s, d.x * s + d.y * c)

	func _raffica(m: Dictionary) -> void:
		_tende = 0
		var ms := float(m.ms)
		var addosso := not m.has("i")
		var chi: Entita = gioco._ent(m.chi) if addosso else null
		if addosso and chi == null:
			return
		var meta: Vector3 = chi.petto() if addosso else ((_s[int(m.i)].testa as Node3D).global_position + Vector3(0, 0.33, 0))
		for k in range(3):
			Suoni.qui("lotta/arco_%d" % (1 + k % 3), _verso_loro(13.0), 2.0 - k * 1.5, randf_range(0.86, 1.02), 3, k * 0.035)
		var n := 0
		for i in _arcieri:
			var e: Entita = gioco._ent(i)
			if e == null or e.morto:
				continue
			var da := e.petto() + Vector3(0, 0.35, 0) + Vector3(sin(e.r), 0, cos(e.r)) * 0.6
			var fra := n * 0.022
			var arriva: Variant = chi if addosso and n == 0 else meta + (Vector3(randf_range(-0.9, 0.9), -0.8, randf_range(-0.9, 0.9)) if addosso else Vector3(randf_range(-0.16, 0.16), randf_range(-0.14, 0.16), randf_range(-0.10, 0.10)))
			var lungo := da.distance_to(meta)
			get_tree().create_timer(fra).timeout.connect(_tira.bind(da, arriva, lungo / maxf(0.05, ms / 1000.0 - fra), addosso and n > 0))
			n += 1
		if addosso:
			if chi == gioco.me:
				get_tree().create_timer(ms / 1000.0).timeout.connect(_in_faccia)
		else:
			get_tree().create_timer(ms / 1000.0).timeout.connect(_brucia.bind(int(m.i), true))

	func _tira(da: Vector3, a: Variant, v: float, in_terra: bool) -> void:
		gioco.fx.dardo(da, a, FUOCO, v, "freccia", _resta.bind(da, a) if in_terra else Callable(), 1.25)

	## Quelle che mancano il bersaglio restano piantate lì.
	func _resta(da: Vector3, a: Vector3) -> void:
		if _piantate == null:
			return
		var giu := Dati.suolo(a.x, a.z)
		var via := (a - da).normalized()
		via = (via + Vector3(randf_range(-0.10, 0.10), -0.55, randf_range(-0.10, 0.10))).normalized()
		_piantate.set_instance_transform(_quante % _piantate.instance_count, Transform3D(Basis.looking_at(via, Vector3.UP), giu - via * 0.06))
		_quante += 1
		_piantate.visible_instance_count = mini(_quante, _piantate.instance_count)
		gioco.fx.scintille(giu + Vector3(0, 0.1, 0), FUOCO, 5, 2.5, 0.4, -6.0, 0.08)
		Suoni.qui("lotta/su_legno_%d" % (1 + _quante % 3), giu, -9.0, 1.5)

	func _in_faccia() -> void:
		gioco.fx.scuoti(0.55)
		gioco.fx.fiamme(gioco.me.petto(), FUOCO, 14, 0.5, 1.4, 0.5)
		gioco.fx.scintille(gioco.me.testa(), FUOCO, 18, 5.0, 0.6, -7.0, 0.11)
		Suoni.qui("lotta/fiamma_1", gioco.me.petto(), 0.0, 1.1, 2)

	## Cinque frecce in faccia: il cappello vola, la paglia prende fuoco, e dopo un po' la testa si stacca.
	func _brucia(i: int, adesso: bool) -> void:
		var q: Dictionary = _s[i]
		if float(q.arde) >= 0.0:
			return
		q.stato = 2
		q.arde = 0.0 if adesso else 99.0
		q.gira_a = 0.0
		var t := q.testa as Node3D
		if not adesso:
			t.visible = false
			return
		q.scossa = 1.0
		for k in range(5):
			var f := MeshInstance3D.new()
			f.mesh = IncontriConfine.freccia()
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var dove := Vector3(randf_range(-0.10, 0.10), 0.20 + randf_range(-0.07, 0.09), 0.10)
			f.transform = Transform3D(Basis.looking_at(Vector3(randf_range(-0.12, 0.12), randf_range(-0.16, 0.02), -1.0).normalized(), Vector3.UP).scaled(Vector3.ONE / IncontriConfine.CAPO), dove)
			t.add_child(f)
		for c in t.get_children():
			if String(c.name).begins_with("spauracchio_cappello"):
				(c as Node3D).reparent(self)
				var via := (c as Node3D).global_position + Vector3(sin(verso() + PI) * 3.2, 0, cos(verso() + PI) * 3.2) + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
				var tw := create_tween().set_parallel()
				tw.tween_property(c, "position", Dati.suolo(via.x, via.z) + Vector3(0, 0.08, 0), 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(c, "rotation", Vector3(-0.1, 9.0, 0.12), 1.1)
		var fu := Fuoco.crea(0.52, "fuoco", true, 9.0, 3.2)
		fu.position = Vector3(0, 0.10, 0)
		t.add_child(fu)
		fu.scale = Vector3.ONE * 0.2
		create_tween().tween_property(fu, "scale", Vector3.ONE, 0.7)
		q.fuoco = fu
		(q.paglia as GPUParticles3D).restart()
		var p := t.global_position + Vector3(0, 0.3, 0)
		gioco.fx.scintille(p, FUOCO, 26, 6.0, 0.8, -7.0, 0.12)
		gioco.fx.lampo(p, Color(1.0, 0.72, 0.40), 5.0, 9.0, 0.35)
		Suoni.qui("lotta/su_legno_2", p, 3.0, 0.9, 3)
		Suoni.qui("lotta/fiamma_2", p, 2.0, 0.9, 3)

	func dove_si_tocca() -> Vector3:
		if not vivo:
			return Vector3.INF
		var i := _a_mano()
		return (_s[i].n as Node3D).global_position + Vector3(0, 0.7, 0) if i >= 0 else Vector3.INF

	func _a_mano() -> int:
		var meglio := 12.0
		var chi := -1
		for i in range(_s.size()):
			if int(_s[i].stato) == 0 and _s[i].n != null:
				var d := Vector2((_s[i].n as Node3D).position.x - gioco.me.x, (_s[i].n as Node3D).position.z - gioco.me.z).length()
				if d < meglio:
					meglio = d
					chi = i
		return chi

	func a_portata() -> bool:
		var p := dove_si_tocca()
		return p != Vector3.INF and Vector2(p.x - gioco.me.x, p.z - gioco.me.z).length() < float(D.gira)

	func invito() -> String:
		return "Voltalo" if vivo else ""

	func cartello() -> String:
		return ""

	func tocca() -> bool:
		if not vivo or not a_portata():
			return false
		manda({"a": "tocca", "i": _a_mano()})
		return true

	func mira(_bene: bool) -> Vector3:
		var i := _a_mano()
		return (_s[i].n as Node3D).global_position if i >= 0 else Vector3.INF

	func passa(dt: float) -> void:
		var tesi := Gesti.ora() < _tende
		if tesi and vivo:
			var chi := _piu_vicina()
			if chi != _mira_ora:
				_mira_ora = chi
				if chi == -1:
					gioco.hud.avvisa("Mirano a te", true)
		_le_punte(tesi)
		for i in range(_s.size()):
			var q: Dictionary = _s[i]
			if q.n == null:
				continue
			for passo in range(2):                                   # la molla del palo: gira, va oltre, torna
				q.gira_v = float(q.gira_v) + (-(float(q.gira) - float(q.gira_a)) * 46.0 - float(q.gira_v) * 5.0) * dt * 0.5
				q.gira = float(q.gira) + float(q.gira_v) * dt * 0.5
			q.scossa = move_toward(float(q.scossa), 0.0, dt * 0.9)
			var mirato := tesi and _mira_ora == i
			var trema := float(q.scossa) * 0.30 * sin(_t * 34.0) + (0.035 * sin(_t * 47.0) if mirato else 0.0)
			(q.n as Node3D).rotation = Vector3(-0.10 * float(q.scossa) + 0.4 * trema, verso() + float(q.gira), 0.025 * sin(_t * 0.8 + i * 2.0) + trema)
			(q.lume as OmniLight3D).light_energy = move_toward((q.lume as OmniLight3D).light_energy, 2.6 if mirato else 0.0, dt * 7.0)
			if float(q.arde) >= 0.0 and float(q.arde) < 90.0:
				var prima := float(q.arde)
				q.arde = prima + dt
				if prima < 2.3 and float(q.arde) >= 2.3:
					_stacca(i)
				if prima < 9.0 and float(q.arde) >= 9.0 and is_instance_valid(q.fuoco):
					var tw := create_tween()
					tw.tween_property(q.fuoco, "scale", Vector3.ONE * 0.05, 1.5)
					tw.tween_callback((q.fuoco as Node).queue_free)
		if _mezza != null and gioco.me != null:
			_guarda(dt)

	## Le punte accese: si vedono da in fondo al campo, e dicono che la corda è tesa.
	func _le_punte(tesi: bool) -> void:
		while _punte.size() < _arcieri.size() and tesi:
			var f := Fuoco.crea(0.20, "fuoco", false, 4.5, 1.1)
			add_child(f)
			_punte.append(f)
		for k in range(_punte.size()):
			var e: Entita = gioco._ent(_arcieri[k]) if tesi and k < _arcieri.size() else null
			_punte[k].visible = e != null and not e.morto
			if e != null and e.corpo != null:
				var davanti := Vector3(sin(e.r), 0, cos(e.r))
				_punte[k].global_position = e.global_position + davanti * 0.95 + Vector3(0, 1.46, 0) * e.corpo.scale.y

	func _stacca(i: int) -> void:
		var t := _s[i].testa as Node3D
		var da := t.global_position
		t.reparent(self)
		var giu := Dati.suolo(da.x + randf_range(-0.9, 0.9), da.z + randf_range(-0.9, 0.9))
		var tw := create_tween()
		tw.tween_property(t, "position", giu + Vector3(0, 0.10, 0), 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(t, "rotation", t.rotation + Vector3(-1.3, 0.5, 0.9), 0.55)
		tw.tween_callback(_a_terra.bind(giu))

	func _a_terra(p: Vector3) -> void:
		gioco.fx.scintille(p + Vector3(0, 0.3, 0), FUOCO, 16, 3.5, 0.7, -6.0, 0.10)
		gioco.fx.fumo(p + Vector3(0, 0.4, 0), Color(0.10, 0.09, 0.09), 8, 0.4, 1.0, 1.4, 0.9)
		Suoni.qui("lotta/su_molle_1", p, 0.0, 0.8, 2)

	## La testa a metà non perde d'occhio chi passa.
	func _guarda(dt: float) -> void:
		var d := (gioco.me.global_position as Vector3) - _mezza.global_position
		if d.length() > 26.0:
			return
		var a := atan2(d.x, d.z) - _mezza.rotation.y
		_sguardo = lerp_angle(_sguardo, a, 1.0 - exp(-dt * 2.2))
		(_mezza.get_node("testa") as Node3D).rotation = Vector3(-0.06, _sguardo, 0.03 * sin(_t * 0.6))
		if _fine >= 0.0:
			var prima := _fine
			_fine += dt
			if prima < 1.4 and _fine >= 1.4:
				gioco.hud.momenti.zona("Il pennello è ancora bagnato", "Ne stavano facendo un'altra. Ha un occhio solo, e guarda te")
				Suoni.qui("esattore_rintocco", _mezza.global_position, -8.0, 1.25, 2)


# ==================================================================== il viso al suo posto
class Calore:
	extends Scena


# ==================================================================== nelle tue orme
class Caccia:
	extends Scena
