class_name IncontriConfine
## I tre incontri prima del 30 (12, 19 e 23; dati in shared/incontri.js, regole in server/incontri.js, note/incontri.md), nel mondo aperto: il campo degli spaventapasseri, la fossa dei soldati, la tigre che
## cammina nelle orme di chi gioca. Le forme: tools/effetti/confine.py → modelli/confine.glb. I suoni: tools/suoni/confine.py.

## Le cinque stoffe degli spauracchi (rosso, bianco, sacco, indaco, china) e l'argilla dei visi, per lo shader dei villaggi.
const MATERIE := {
	"spauracchio": {"shader": preload("res://shader/borgo.gdshader"), "stoffa_0": Color(0.62, 0.085, 0.06), "stoffa_1": Color(0.88, 0.85, 0.78), "stoffa_2": Color(0.78, 0.67, 0.48), "stoffa_3": Color(0.19, 0.27, 0.50),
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

	## Finita, la scena resta com'è finché chi gioca è da quelle parti: un campo intero che sparisce davanti agli occhi, no.
	func finita(aperta: bool) -> bool:
		return super(aperta) and qui().distance_to(gioco.me.global_position) > 95.0


# ==================================================================== la faccia più vicina
class Bersagli:
	extends Scena
	const FUOCO := Color(1.0, 0.55, 0.18)
	var _s: Array = []           # gli spauracchi: { n, testa, lume, paglia, stato, gira, gira_a, gira_v, scossa, arde (da quanto), fuoco }
	var _arcieri: Array = []     # i loro numeri
	var _punte: Array[Fuoco] = []          # le punte accese, una per arco
	var _tende := 0              # fino a quando tengono la corda
	var _mira_ora := -2          # su chi: -3 un compagno, -2 nessuno, -1 chi gioca, da 0 in su uno spauracchio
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
		for e: Entita in _tutti():
			var q := _conta(e.global_position)
			if q.y > 1.5 and absf(q.x) < float(D.largo) + 3.0 and q.y - 0.6 > meglio:
				meglio = q.y - 0.6
				chi = -1 if e == gioco.me else -3          # (-3: un compagno)
		return chi

	## Chi gioca e i compagni di gruppo che si vedono: mirano a chiunque sia davanti.
	func _tutti() -> Array:
		var l := [gioco.me]
		for q in (gioco.gruppo as Dictionary).get("members", []):
			var e: Entita = gioco._ent(q.get("id"))
			if e != null and e != gioco.me and not e.morto:
				l.append(e)
		return l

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
		var fu := Fuoco.crea(0.25, "fuoco", true, 9.0, 3.2)          # più stretto della testa, e nasce da dentro: più largo se ne vede il fondo, tagliato dritto
		fu.position = Vector3(0, 0.22, 0)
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
		if _fine >= 0.0 and _mezza != null:          # alla fine: la testa a metà
			return _mezza.global_position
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
			var f := Fuoco.crea(0.13, "fuoco", false, 4.5, 1.1)
			add_child(f)
			_punte.append(f)
		for k in range(_punte.size()):
			var e: Entita = gioco._ent(_arcieri[k]) if tesi and k < _arcieri.size() else null
			_punte[k].visible = e != null and not e.morto
			if e != null and e.corpo != null:
				var davanti := Vector3(sin(e.r), 0, cos(e.r))
				_punte[k].global_position = e.global_position + davanti * 0.95 + Vector3(0, 1.46, 0) * e.corpo.scale.y
				_punte[k].scale = Vector3.ONE * clampf(gioco.cam.global_position.distance_to(_punte[k].global_position) / 16.0, 1.0, 3.2)          # da in fondo al campo devono restare punti di fuoco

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
	const BRACE := Color(1.0, 0.46, 0.14)
	const VISO_QUI := Vector3(0, 2.186, 0.074)          # dove sta la faccia, sulla figura ferma (capo_fossa.py: il mezzo dell'ovale)
	const VISO_MIS := 0.86
	var _statue := {}            # i → Entita, ferma al suo posto
	var _svegli := {}            # quelli svegliati per sbaglio: al loro posto c'è il mostro vero
	var _vero := -1
	var _g := 0
	var _coccio: Node3D          # il viso che si porta, accanto alla spalla
	var _lume: OmniLight3D
	var _fra := 0.6              # fra quanto batte
	var _da := 9.0               # da quanto ha battuto
	var _sul_panno: Array = []   # i visi ancora nel fagotto
	var _amici := {}             # i → { e, viso, meta (chi sta colpendo) }
	var _capo := 0
	var _cielo := -1.0
	var _teste: Array = []       # alla fine: [scheletro, collo, com'era]

	func _dove(i: int) -> Vector3:
		var per := int(D.file[0])
		var r := i / per
		return posto(D, [((i % per) - (per - 1) / 2.0) * float(D.passo) + (0.9 if r % 2 == 1 else 0.0), (r - (int(D.file[1]) - 1) / 2.0) * float(D.passo) + 2.0])

	func metti() -> void:
		IncontriConfine.forme()
		_g = int(inc._aperti.get(id, 0))
		_opera.append(_orlo)
		_opera.append(_fagotto)
		for i in range(int(D.file[0]) * int(D.file[1])):
			_opera.append(_statua.bind(i))

	func _statua(i: int) -> void:
		if _statue.has(i) or _amici.has(i):
			return
		_statue[i] = figura(String(D.sveglia), _dove(i), verso() + PI + 0.05 * sin(i * 2.7))
		get_tree().create_timer(0.4).timeout.connect(_gela.bind(i))          # fermata subito resta a braccia aperte, com'è nel modello

	## Chi manca dalla fila torna al suo posto (si ricomincia, o qualcuno se n'è andato a metà).
	func _rimetti(tranne: Array) -> void:
		for i in range(int(D.file[0]) * int(D.file[1])):
			if not _statue.has(i) and not _amici.has(i) and not tranne.any(func(v) -> bool: return int(v) == i):
				_opera.append(_statua.bind(i))

	func _gela(i: int) -> void:
		if _statue.has(i):
			ferma(_statue[i])

	## Attorno allo scavo: i picchetti con la corda e le strisce di carta, la scala, due lanterne. Da sud si scende a piedi.
	func _orlo() -> void:
		var corda := Edifici.mat(Color(0.52, 0.40, 0.22), 0.95)
		var legno := Edifici.mat(Color(0.26, 0.18, 0.11), 0.9)
		var S: Dictionary = {"da": [-9.4, -5.6], "a": [10.0, 9.8]}
		var giro := [[S.da[0] - 1.1, S.da[1] + 1.5], [S.da[0] - 1.1, 2.2], [S.da[0] - 1.1, S.a[1] + 1.1], [-3.0, S.a[1] + 1.1], [3.6, S.a[1] + 1.1], [S.a[0] + 1.1, S.a[1] + 1.1], [S.a[0] + 1.1, 2.2], [S.a[0] + 1.1, S.da[1] + 1.5]]
		var prima := Vector3.INF
		for q: Array in giro:
			var p := posto(D, q)
			Edifici.cilindro(0.045, 0.06, 1.5, p + Vector3(0, 0.55, 0), legno, self, 6).rotation.z = 0.06 * sin(p.x * 3.0)
			var su := p + Vector3(0, 1.16, 0)
			if prima != Vector3.INF:
				var punti := []
				for k in range(7):
					var t := k / 6.0
					punti.append(prima.lerp(su, t) - Vector3(0, 0.62 * 4.0 * t * (1.0 - t) * 0.5, 0))
				var mi := MeshInstance3D.new()
				mi.mesh = Esattori._tubo(punti, 0.022, 5)
				mi.material_override = corda
				add_child(mi)
				for k in [1, 3, 5]:          # le strisce di carta: qui non si scava più
					Drappo.crea(self, (punti[k] as Vector3) - Vector3(0, 0.02, 0), 0.10, 0.42, Color(0.80, 0.76, 0.66), 0.25, 0.0, atan2(su.x - prima.x, su.z - prima.z) + PI * 0.5, 60.0)
			prima = su
		for l in [-1.0, 1.0]:
			var p := posto(D, [0.3 + l * 4.3, S.da[1] - 0.4])
			Edifici.cilindro(0.05, 0.07, 2.3, p + Vector3(0, 1.0, 0), legno, self, 7)
			Edifici.cilindro(0.025, 0.03, 0.6, p + Vector3(0, 2.05, 0), legno, self, 5).rotation = Vector3(PI * 0.5, verso(), 0)
			Edifici.lanterna_carta(p + Vector3(sin(verso()), 0, cos(verso())) * 0.28 + Vector3(0, 1.62, 0), Color(1.0, 0.62, 0.28), self, 1.0)
			Edifici.luce_notte(p + Vector3(0, 1.7, 0) + Vector3(sin(verso()), 0, cos(verso())) * 0.5, Color(1.0, 0.80, 0.58), 1.5, 8.5, self)

	## I tre cocci che il fabbro ha trovato, sul panno in cui li si è portati fin qui.
	func _fagotto() -> void:
		var p := qui()
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 8
		var h := func(i: int, j: int) -> Vector3:
			var u := i / float(n) * 2.0 - 1.0
			var v := j / float(n) * 2.0 - 1.0
			var orlo := maxf(absf(u), absf(v))
			return Vector3(u * 0.86 + 0.05 * sin(v * 7.0), 0.045 + 0.05 * sin(u * 9.0 + v * 5.0) * orlo + 0.10 * pow(maxf(0.0, absf(u) + absf(v) - 1.35), 1.0), v * 0.62 + 0.04 * sin(u * 8.0))
		for i in range(n):
			for j in range(n):
				for q in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
					st.add_vertex(h.call(q[0], q[1]))
		st.generate_normals()
		var panno := MeshInstance3D.new()
		panno.mesh = st.commit()
		var m := Edifici.mat(Color(0.34, 0.075, 0.06), 0.95)
		m = m.duplicate()
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		panno.material_override = m
		panno.position = p
		panno.rotation.y = verso()
		add_child(panno)
		for k in range(_g, 3):
			var v := Scolpiti.crea("viso_%d" % (k + 1), panno, Vector3(-0.48 + 0.48 * k, 0.12, 0.05 * (k % 2)), 0.0, 1.0, {}, 60.0)
			v.rotation = Vector3(-PI * 0.5 + 0.10, 0.2 - 0.2 * k, 0)
			_sul_panno.append([k, v])

	func invito() -> String:
		if not vivo:
			return "Apri il fagotto"
		return "Rimetti il viso"

	func cartello() -> String:
		return String(D.nome) if not vivo else ""

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"fossa":
				vivo = true
				_finisci()
				_svegli.clear()
				_rimetti(m.get("fuori", []))
				for i in m.get("fuori", []):
					_sveglia(int(i), 0)
				for k in range((m.messi as Array).size()):
					_con_viso(int(m.messi[k]), k)
				if m.has("vero"):
					_nuovo(int(m.vero), int(m.g))
			"coccio":
				vivo = true
				_finisci()
				_nuovo(int(m.vero), int(m.g))
				if int(m.g) == 0:
					dico("Cerca il suo soldato: più sei vicino, più ha fretta.")
			"sveglia":
				var p := _dove(int(m.i))
				for q: Array in m.su:
					_sveglia(int(q[0]), int(q[1]))
				for i in _svegli.keys():          # troppi svegli: il server rimette gli altri al loro posto
					if not (m.fuori as Array).any(func(v) -> bool: return int(v) == int(i)):
						_svegli.erase(i)
						_opera.append(_statua.bind(int(i)))
				voce(p + Vector3(0, 2.9, 0), "Non è la mia.", "confine/soldato_3", 2.0, 0.78, 2.0, 27)
				_da = 0.0
				_fra = 1.6
				gioco.fx.scuoti(0.25)
			"torna":
				_torna(int(m.i), int(m.g), String(m.m))
			"arrivano":
				_capo = int(m.capo)
				get_tree().create_timer(0.25).timeout.connect(_arriva.bind(String(m.m)))
			"colpo":
				if _amici.has(int(m.i)):
					_amici[int(m.i)].meta = int(m.d)
					_amici[int(m.i)].colpisce = true
			"rinforzi":
				dico("Ne salgono altri, tutti col passo uguale.")
			"vinto":
				_vinto(m)
			"fine":
				if int(m.ok) == 0:
					_via_il_coccio()
					for i in _amici:
						(_amici[i].e as Entita).queue_free()
					_amici.clear()
					_svegli.clear()
					_cielo = -1.0
					_rimetti([])

	func _sveglia(i: int, _mostro: int) -> void:
		_svegli[i] = true
		if _statue.has(i):
			(_statue[i] as Entita).queue_free()
			_statue.erase(i)
			gioco.fx.polvere(_dove(i), 0.8, 12)
			Suoni.qui("creature/coccio_cade_%d" % (1 + i % 4), _dove(i), 0.0, 0.8, 2)

	## Un viso da riportare: si alza dal panno (o da dove si è) e resta accanto alla spalla.
	func _nuovo(vero: int, g: int) -> void:
		_vero = vero
		_g = g
		_via_il_coccio()
		_coccio = Node3D.new()
		add_child(_coccio)
		Scolpiti.crea("viso_%d" % (g % 3 + 1), _coccio, Vector3.ZERO, 0.0, 1.35, {}, 60.0)
		var dentro := MeshInstance3D.new()          # quello che batte, dietro gli occhi e la bocca
		var palla := SphereMesh.new()
		palla.radius = 0.105
		palla.height = 0.27
		palla.radial_segments = 12
		palla.rings = 6
		dentro.mesh = palla
		dentro.name = "dentro"
		dentro.material_override = Edifici.mat(BRACE, 1.0, 0.0, 2.2).duplicate()
		dentro.scale = Vector3(1.0, 1.0, 0.45)
		dentro.position.z = 0.0
		dentro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_coccio.add_child(dentro)
		_lume = OmniLight3D.new()
		_lume.light_color = Color(1.0, 0.74, 0.50)
		_lume.omni_range = 4.5
		_lume.light_energy = 0.0
		_lume.position = Vector3(0, 0, 0.35)
		_coccio.add_child(_lume)
		_coccio.global_position = gioco.me.global_position + Vector3(0, 1.2, 0)
		for q in _sul_panno:
			if int(q[0]) == g and is_instance_valid(q[1]):
				_coccio.global_position = (q[1] as Node3D).global_position
				(q[1] as Node3D).queue_free()
		_sul_panno = _sul_panno.filter(func(q: Array) -> bool: return int(q[0]) != g)
		_fra = 0.5

	func _via_il_coccio() -> void:
		if _coccio != null:
			_coccio.queue_free()
			_coccio = null

	## Il viso torna al suo posto: il soldato si sveglia, e dice chi era.
	func _torna(i: int, g: int, che: String) -> void:
		_finisci()
		var c := _coccio
		_coccio = null
		_vero = -1
		_g = g
		if not _statue.has(i):
			return
		var su := (_statue[i] as Entita).testa() - Vector3(0, 0.12, 0)
		if c != null:
			var tw := create_tween()
			tw.tween_property(c, "global_position", su, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
			tw.tween_callback(c.queue_free)
			tw.tween_callback(_si_sveglia.bind(i, g, che))
		else:
			_si_sveglia(i, g, che)

	func _si_sveglia(i: int, g: int, che: String) -> void:
		_con_viso(i, g - 1)
		var e := _amici[i].e as Entita
		var p := e.testa()
		gioco.fx.scintille(p, BRACE, 24, 3.5, 0.8, -3.0, 0.11)
		gioco.fx.lampo(p, Color(1.0, 0.76, 0.48), 4.5, 8.0, 0.5)
		gioco.fx.polvere(e.global_position, 0.8, 14)
		Suoni.qui("creature/coccio_cade_2", p, 2.0, 1.3, 3)
		voce(p + Vector3(0, 0.8, 0), che, "confine/soldato_%d" % clampi(g, 1, 3), 4.0, 1.0, 4.6 if g < 3 else 3.0, 24)          # (al terzo, dopo tre secondi e mezzo arriva il Capofila)
		e.br = atan2(gioco.me.x - e.x, gioco.me.z - e.z)

	## Un soldato col suo viso addosso, che si muove.
	func _con_viso(i: int, k: int) -> void:
		if _amici.has(i):
			return
		if not _statue.has(i):
			_statua(i)
		var e := _statue[i] as Entita
		_statue.erase(i)          # (se non è ancora gelata non gela più)
		e.set_process(true)
		if e.corpo == null:
			return
		e.corpo.process_mode = Node.PROCESS_MODE_INHERIT
		var osso := Mostri._osso(e.corpo, "head")
		var v := Scolpiti.crea("viso_%d" % (k % 3 + 1), osso, Vector3.ZERO, 0.0, 1.0, {}, 90.0)
		v.transform = Capi._riposo(e.corpo, "head") * Transform3D(Basis.from_scale(Vector3.ONE * VISO_MIS), VISO_QUI)
		_amici[i] = {"e": e, "viso": v, "meta": 0, "colpisce": false}

	func _arriva(che: String) -> void:
		var e: Entita = gioco._ent(_capo)
		var p := e.testa() if e != null else posto(D, [0, -float(D.da[0])]) + Vector3(0, 3.0, 0)
		voce(p + Vector3(0, 0.7, 0), che, "confine/capofila", 5.0, 1.0, 3.6, 32)
		gioco.fx.scuoti(0.4)
		Suoni.qui("creature/passo_gigante_2", p, 3.0, 0.8, 3)

	func _vinto(m: Dictionary) -> void:
		for i in m.giu:
			var e: Entita = gioco._ent(i)
			if e != null:
				gioco.fx.schianto_polvere(e.global_position, 1.0, true)
				Suoni.qui("creature/coccio_rompe_%d" % (1 + randi() % 3), e.global_position, 0.0, randf_range(0.85, 1.05), 2)
		_cielo = 0.0
		for i in _amici:
			_amici[i].meta = 0
			_amici[i].colpisce = false
			var e := _amici[i].e as Entita
			e.bx = e.x
			e.bz = e.z
			if e.corpo is Personaggio:
				(e.corpo as Personaggio).giu_la_guardia()          # chi è a metà di un fendente torna dritto: sennò alza la testa piegato in due
		_cosa_dice = String(m.m)

	var _cosa_dice := ""

	func dove_si_tocca() -> Vector3:
		if not vivo:
			return qui()
		if _coccio == null or _vero < 0:
			return Vector3.INF
		var i := _a_mano()
		return _dove(i) + Vector3(0, 1.0, 0) if i >= 0 else Vector3.INF

	func _a_mano() -> int:
		var meglio := 9.0
		var chi := -1
		for i in _statue:
			var d := Vector2(_dove(i).x - gioco.me.x, _dove(i).z - gioco.me.z).length()
			if d < meglio:
				meglio = d
				chi = int(i)
		return chi

	func a_portata() -> bool:
		if not vivo:
			return super()
		var p := dove_si_tocca()
		return p != Vector3.INF and Vector2(p.x - gioco.me.x, p.z - gioco.me.z).length() < float(D.mette)

	func tocca() -> bool:
		if not a_portata():
			return false
		manda({"a": "tocca", "i": _a_mano()} if vivo else {"a": "tocca"})
		return true

	func mira(bene: bool) -> Vector3:
		if _cielo >= 0.0 and bene and not _amici.is_empty():          # alla fine: quello che parla
			return (_amici.values()[_amici.size() - 1].e as Entita).global_position
		if _vero < 0:
			return Vector3.INF
		if bene:
			return _dove(_vero)
		for i in [2, 6, 5, 1, 9, 10, 0, 3, 4, 7, 8, 11]:          # (per le riprese: prima quelli in mezzo, dove non c'è niente davanti)
			if _statue.has(i) and i != _vero:
				return _dove(i)
		return Vector3.INF

	func passa(dt: float) -> void:
		_porta(dt)
		for i in _amici:
			_combatte(_amici[i], dt)
		for q in _sul_panno:
			if is_instance_valid(q[1]):          # anche quelli nel fagotto, piano
				(q[1] as Node3D).position.y = 0.12 + 0.012 * maxf(0.0, sin(_t * 2.1 + int(q[0]) * 1.3))
		if _cielo >= 0.0:
			_guardano_su(dt)

	## Il viso che si porta: sta accanto alla spalla, voltato verso chi guarda, e batte. Lontano un colpo ogni secondo e mezzo, davanti al suo tre al secondo.
	func _porta(dt: float) -> void:
		if _coccio == null or _vero < 0:
			return
		var cam: Camera3D = gioco.cam
		var lato := cam.global_basis.x
		lato.y = 0.0
		lato = lato.normalized()
		var dove: Vector3 = gioco.me.global_position + lato * 0.95 + Vector3(0, 1.95 + 0.05 * sin(_t * 1.7), 0)
		_coccio.global_position = _coccio.global_position.lerp(dove, 1.0 - exp(-dt * 7.0))
		var occhi := cam.global_position - _coccio.global_position
		_coccio.rotation.y = lerp_angle(_coccio.rotation.y, atan2(occhi.x, occhi.z), 1.0 - exp(-dt * 6.0))
		var d := Vector2(_dove(_vero).x - gioco.me.x, _dove(_vero).z - gioco.me.z).length()
		var lontano := clampf((d - 1.8) / 10.5, 0.0, 1.0)
		_fra -= dt
		_da += dt
		if _fra <= 0.0:
			_fra = lerpf(0.30, 1.45, pow(lontano, 0.8))
			_da = 0.0
			Suoni.qui("confine/cuore", _coccio.global_position, lerpf(4.0, -5.0, lontano), lerpf(1.14, 0.90, lontano), 2)
			if Incontri.traccia:
				print("  %.1f  batte a %.1f m, il prossimo fra %.2f" % [Gesti.ora() / 1000.0, d, _fra])
		var colpo := exp(-_da * 9.0) + 0.6 * exp(-absf(_da - 0.15) * 16.0)
		_coccio.scale = Vector3.ONE * (1.0 + 0.20 * colpo)
		_coccio.rotation.x = -0.05 + 0.10 * colpo * sin(_t * 60.0) * (1.0 - lontano)
		_lume.light_energy = lerpf(0.35, 0.7, 1.0 - lontano) + lerpf(1.3, 3.2, 1.0 - lontano) * colpo
		((_coccio.get_node("dentro") as MeshInstance3D).material_override as StandardMaterial3D).emission_energy_multiplier = 0.7 + lerpf(1.6, 3.4, 1.0 - lontano) * colpo

	## Chi ha riavuto la faccia combatte: va da chi il server dice, e colpisce.
	func _combatte(a: Dictionary, dt: float) -> void:
		var e := a.e as Entita
		if not is_instance_valid(e):
			return
		var t: Entita = gioco._ent(int(a.meta)) if int(a.meta) != 0 else null
		if t == null or t.morto:
			if _cielo < 0.9:          # a riposo guardano chi gioca; finito tutto si voltano verso chi guarda: fra un attimo alzano la testa, e va vista la faccia
				var v: Vector3 = ((gioco.cam if _cielo >= 0.0 else gioco.me) as Node3D).global_position - e.global_position
				if v.length() < 14.0:
					e.br = lerp_angle(e.br, atan2(v.x, v.z), 1.0 - exp(-dt * (6.0 if _cielo >= 0.0 else 3.0)))
			return
		var v := Vector2(t.x - e.bx, t.z - e.bz)
		e.br = atan2(v.x, v.y)
		if v.length() > 2.1:
			v = v.normalized() * minf(v.length() - 1.9, 7.5 * dt)
			e.bx += v.x
			e.bz += v.y
		elif bool(a.colpisce) and e.corpo != null:
			a.colpisce = false
			e.corpo.attacca()
			get_tree().create_timer(0.28).timeout.connect(_segno.bind(t))

	func _segno(t: Variant) -> void:
		if is_instance_valid(t):
			gioco.fx.scintille((t as Entita).petto(), BRACE, 9, 4.0, 0.4, -7.0, 0.09)
			Suoni.qui("lotta/su_pietra_%d" % (1 + randi() % 3), (t as Entita).petto(), -4.0, randf_range(0.9, 1.1))

	## Caduto il Capofila. Alzano la testa, uno dice la sua, e poi sono di nuovo terra; i tre visi restano lì, a guardare in su.
	func _guardano_su(dt: float) -> void:
		var prima := _cielo
		_cielo += dt
		if prima < 0.9 and _cielo >= 0.9:
			for i in _amici:
				var e := _amici[i].e as Entita
				if e.corpo == null or e.corpo.scheletro == null:
					continue
				ferma(e)
				_spiraglio(e.global_position)
				for osso: String in ["neck", "head"]:
					var o := e.corpo.scheletro.find_bone(osso)
					if o >= 0:
						_teste.append([e.corpo.scheletro, o, e.corpo.scheletro.get_bone_pose_rotation(o)])
		if _cielo >= 0.9 and _cielo < 4.6:
			var u := smoothstep(0.9, 2.3, _cielo)
			for q in _teste:
				if is_instance_valid(q[0]):
					(q[0] as Skeleton3D).set_bone_pose_rotation(q[1], (q[2] as Quaternion) * Quaternion(Vector3.RIGHT, -0.42 * u))
		if prima < 2.2 and _cielo >= 2.2 and not _amici.is_empty():
			var e := _amici.values()[_amici.size() - 1].e as Entita
			voce(e.testa() + Vector3(0, 0.9, 0), _cosa_dice, "confine/cielo", 5.0, 1.0, 3.2, 28)
		if prima < 4.6 and _cielo >= 4.6:
			_teste.clear()
			for i in _amici:
				var a: Dictionary = _amici[i]
				var e := a.e as Entita
				var v := a.viso as Node3D
				var da := v.global_position
				var era := v.global_basis.get_scale()
				v.reparent(self)
				v.scale = era
				var giu := e.global_position + Vector3(sin(e.r), 0, cos(e.r)) * 0.5
				giu = Dati.suolo(giu.x, giu.z) + Vector3(0, 0.07, 0)
				var tw := create_tween().set_parallel()
				tw.tween_property(v, "global_position", giu, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(v, "rotation", Vector3(-PI * 0.5 + 0.12, e.r, 0.0), 0.55)
				e.corpo.process_mode = Node.PROCESS_MODE_INHERIT
				Cocci.rompi(e.corpo, Vector3.INF, 0.3)
				Suoni.qui("creature/coccio_rompe_%d" % (1 + int(i) % 3), da, 0.0, 0.85, 2)
				gioco.fx.schianto_polvere(e.global_position, 0.9, true)
		if prima < 5.6 and _cielo >= 5.6:
			gioco.hud.momenti.zona("Tre facce che guardano in su", "Il resto è tornato terra")

	## Un po' di luce su ognuno: quella che stavano aspettando. Le nuvole si aprono sopra di loro quando alzano la testa; il raggio poi si perde, e sui tre visi per terra un chiarore resta.
	func _spiraglio(p: Vector3) -> void:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/sala_raggio.gdshader")
		m.set_shader_parameter("forza", 0.0)
		m.set_shader_parameter("piede", p.y)
		var raggio := MeshInstance3D.new()
		raggio.mesh = QuadMesh.new()
		raggio.material_override = m
		raggio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raggio.scale = Vector3(3.0, 30.0, 1.0)
		raggio.extra_cull_margin = 2.0          # (si volta da sé verso chi guarda)
		raggio.position = p + Vector3(0, 5.0, 0)          # un terzo sta sottoterra: in fondo il raggio si sfuma, e deve arrivare fino a loro
		add_child(raggio)
		var l := SpotLight3D.new()
		l.light_color = Color(0.92, 0.95, 1.0)
		l.light_energy = 0.0
		l.spot_range = 12.0
		l.spot_attenuation = 0.2
		l.spot_angle = 11.0
		l.spot_angle_attenuation = 0.8
		l.position = p + Vector3(0, 8.0, 0)
		l.rotation.x = -PI * 0.5
		add_child(l)
		var luce := create_tween()
		luce.tween_property(l, "light_energy", 6.0, 1.5).set_trans(Tween.TRANS_SINE)
		luce.tween_interval(6.0)
		luce.tween_property(l, "light_energy", 2.6, 4.0)
		var tw := create_tween()
		tw.tween_property(m, "shader_parameter/forza", 0.34, 1.5).set_trans(Tween.TRANS_SINE)
		tw.tween_interval(5.5)
		tw.tween_property(m, "shader_parameter/forza", 0.0, 4.5)
		tw.tween_callback(raggio.queue_free)


# ==================================================================== nelle tue orme
class Caccia:
	extends Scena
	const VIVA := Color(1.0, 0.42, 0.10)
	var _orme: MultiMesh         # le impronte di chi cammina, le ultime
	var _dove_orme: Array = []   # dove sono: [punto, verso]
	var _quante := 0
	var _ultima := {}            # numero di chi cammina → dov'era l'ultima impronta
	var _preda := 0              # a chi sta dietro
	var _passi := 0              # quanti ne ha già fatti in questa caccia
	var _detto := 0              # quali avvisi ha già dato
	var _partita := 13.0         # da quanto lontano è partita
	var _doppie: Array = []      # le impronte calpestate due volte: si rivedono alla fine
	var _laccio: Node3D
	var _tirato := -1.0
	var _tigre := 0
	var _funi: Array = []        # le corde che la tengono: [metà di sopra, da dove, campanello, picchetto, metà di sotto]
	var _tiene := 0.0            # per quanto la tengono
	var _luce: OmniLight3D
	var _pronto := 0             # quando se ne può posare un altro
	var _palo: Node3D
	var _fine := -1.0

	static var _piede: ArrayMesh
	static var _zampa: Array = []

	static func _macchie(l: Array, m: Material) -> ArrayMesh:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for q: Array in l:          # [x, z, mezza larghezza, mezza lunghezza, altezza]
			for i in range(12):
				var a0 := TAU * i / 12.0
				var a1 := TAU * (i + 1) / 12.0
				for v: Vector3 in [Vector3(q[0], q[4], q[1]), Vector3(q[0] + cos(a0) * q[2], q[4], q[1] + sin(a0) * q[3]), Vector3(q[0] + cos(a1) * q[2], q[4], q[1] + sin(a1) * q[3])]:
					st.set_normal(Vector3.UP)
					st.add_vertex(v)
		var mesh := st.commit()
		var mm := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0, mm)
		return mesh

	## Un piede, visto da sopra: sotto la terra nera viene su la cenere.
	static func piede() -> ArrayMesh:
		if _piede == null:
			_piede = _macchie([[0.0, 0.10, 0.085, 0.13, 0.0], [0.0, -0.12, 0.068, 0.075, 0.0]], Edifici.mat(Color(0.46, 0.43, 0.41), 1.0))          # (chiara: la terra lì è nera, e scure non le vedeva nessuno)
		return _piede

	## E la zampa che ci si posa sopra: il cuscinetto a tre lobi, quattro dita, quattro unghie. Un orlo bruciato, e dentro la brace: due strati, come le orme dell'altra strada (Incontri.Orme).
	static func zampa() -> Array:
		if _zampa.is_empty():
			var l := [[0.0, -0.045, 0.120, 0.095, 0.0], [-0.075, -0.095, 0.070, 0.065, 0.0], [0.075, -0.095, 0.070, 0.065, 0.0], [-0.150, 0.100, 0.042, 0.064, 0.0], [-0.056, 0.168, 0.045, 0.072, 0.0], [0.056, 0.168, 0.045, 0.072, 0.0],
				[0.150, 0.100, 0.042, 0.064, 0.0], [-0.166, 0.205, 0.010, 0.032, 0.0], [-0.062, 0.278, 0.010, 0.034, 0.0], [0.062, 0.278, 0.010, 0.034, 0.0], [0.166, 0.205, 0.010, 0.032, 0.0]]
			_zampa = [_macchie(l.map(func(q: Array) -> Array: return [q[0], q[1], q[2] + 0.022, q[3] + 0.022, 0.0]), Edifici.mat(Color(0.020, 0.014, 0.014), 1.0)),
				_macchie(l.map(func(q: Array) -> Array: return [q[0], q[1], q[2] * 0.86, q[3] * 0.86, 0.016]), Edifici.mat(Color(0.55, 0.10, 0.02), 1.0, 0.0, 1.0))]
		return _zampa

	func metti() -> void:
		IncontriConfine.forme()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = piede()
		mm.instance_count = 160
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 120))
		mi.position = qui()
		add_child(mi)
		_orme = mm
		_opera.append(_appesi)

	## Il palo della guardia, coi lacci appesi.
	func _appesi() -> void:
		var p := qui()
		_palo = Node3D.new()
		_palo.position = p
		add_child(_palo)
		var legno := Edifici.mat(Color(0.25, 0.17, 0.11), 0.9)
		Edifici.cilindro(0.055, 0.08, 2.5, Vector3(0, 1.0, 0), legno, _palo, 7).rotation.z = 0.05
		Edifici.cilindro(0.030, 0.036, 1.5, Vector3(0.02, 1.98, 0), legno, _palo, 6).rotation.z = PI * 0.5 - 0.06
		for k in range(3):
			var l := Node3D.new()
			l.position = Vector3(-0.52 + 0.52 * k, 1.97, 0.06)
			l.rotation = Vector3(0.10, 0.25 * (k - 1), 0.06 * (k - 1))
			_palo.add_child(l)
			var giro := []
			for j in range(17):
				var a := TAU * j / 16.0
				giro.append(Vector3(sin(a) * 0.17, -0.24 + cos(a) * 0.23, 0.02 * sin(a * 2.0)))
			_corda("appeso", giro, 0.017, l)
			Scolpiti.crea("campanello", l, Vector3(0, -0.46, 0), k * 0.9, 1.15, {}, 50.0)

	## Una corda rossa lungo quei punti. Le forme si fanno una volta sola (`nome`): il cappio per terra, quello appeso al palo, e il pezzo dritto di un metro (`_tesa`).
	func _corda(nome: String, punti: Array, r: float, dove: Node3D) -> MeshInstance3D:
		if not _ritorte.has(nome):
			_ritorte[nome] = _ritorta(punti, r)
		if _rossa == null:
			_rossa = StandardMaterial3D.new()
			_rossa.albedo_color = Color(0.72, 0.095, 0.07)
			_rossa.vertex_color_use_as_albedo = true
			_rossa.roughness = 0.95
			_rossa.emission_enabled = true          # un filo di luce sua: la sera una corda rossa è nera
			_rossa.emission = Color(0.72, 0.06, 0.04)
			_rossa.emission_energy_multiplier = 0.07
		var mi := MeshInstance3D.new()
		mi.mesh = _ritorte[nome]
		mi.material_override = _rossa
		dove.add_child(mi)
		return mi

	static var _ritorte := {}
	static var _rossa: StandardMaterial3D

	## Tre capi ritorti per davvero: una torsione solo dipinta, coi quadretti dello stile antico, si perdeva, e sembrava un tubo di plastica. Il colore dei vertici fa l'ombra fra un capo e l'altro.
	static func _ritorta(punti: Array, r: float) -> ArrayMesh:
		const LATI := 5
		var fin: Array[float] = [0.0]
		for i in range(1, punti.size()):
			fin.append(fin[i - 1] + (punti[i] as Vector3).distance_to(punti[i - 1]))
		var lunga: float = fin[fin.size() - 1]
		var anelli := maxi(3, int(lunga / (r * 1.5)))
		var giri := roundf(lunga / (r * 8.0))          # interi: in un cappio la fine incontra il principio
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for capo in range(3):
			var da := capo * (anelli + 1) * (LATI + 1)
			var i := 1
			for n in range(anelli + 1):
				var qui_lungo := lunga * n / anelli
				while i < punti.size() - 1 and fin[i] < qui_lungo:
					i += 1
				var p0: Vector3 = punti[i - 1]
				var v: Vector3 = ((punti[i] as Vector3) - p0).normalized()
				var p := p0 + v * (qui_lungo - fin[i - 1])
				var a := v.cross(Vector3(0.13, 0.21, 0.97)).normalized()
				var g := TAU * (giri * n / anelli + capo / 3.0)
				var fuori := a * cos(g) + v.cross(a) * sin(g)
				for k in range(LATI + 1):
					var h := TAU * k / LATI
					var d := fuori * cos(h) + v.cross(fuori) * sin(h)
					var ombra := lerpf(0.16, 1.0, smoothstep(-0.35, 0.75, cos(h)))          # scuro dove i capi si toccano
					st.set_normal(d)
					st.set_color(Color(ombra, ombra, ombra))
					st.add_vertex(p + fuori * r * 0.50 + d * r * 0.58)
			for n in range(anelli):
				for k in range(LATI):
					var o := da + n * (LATI + 1) + k
					for j: int in [o, o + LATI + 1, o + 1, o + 1, o + LATI + 1, o + LATI + 2]:
						st.add_index(j)
		return st.commit()

	## Un pezzo dritto di corda, da un punto all'altro: la forma è lunga un metro, e si stira.
	func _tesa(dove: Node3D) -> MeshInstance3D:
		return _corda("tesa", [Vector3.ZERO, Vector3.UP], 0.030, dove)

	static func _stendi(mi: MeshInstance3D, da: Vector3, a: Vector3) -> void:
		var v := a - da
		var x := v.cross(Vector3(0.13, 0.21, 0.97)).normalized()
		mi.transform = Transform3D(Basis(x, v, x.cross(v.normalized())), da)

	func invito() -> String:
		if not vivo:
			return String(D.tocca)
		return "Lascia il laccio" if _preda != 0 and Gesti.ora() >= _pronto and _laccio == null else ""

	func cartello() -> String:
		return String(D.nome) if not vivo else ""

	## Il laccio si posa dove si è: l'invito sta ai propri piedi, e solo quando c'è da usarlo.
	func dove_si_tocca() -> Vector3:
		if not vivo:
			return qui()
		return gioco.me.global_position - Vector3(0, 1.5, 0) if _preda != 0 else Vector3.INF

	func a_portata() -> bool:
		return super() if not vivo else _preda != 0

	func tocca() -> bool:
		if not vivo:
			return super()
		if Gesti.ora() < _pronto or qui().distance_to(gioco.me.global_position) > float(D.campo) or _tigre != 0 or _fine >= 0.0:
			return false
		manda({"a": "tocca"})
		return true

	func messaggio(m: Dictionary) -> void:
		match String(m.k):
			"lacci":
				vivo = true
				if _palo != null:
					_palo.visible = false
				dico("Cammina. Quando qualcuno ti cammina nelle orme, lascia il laccio lì dove sei.")
				Suoni.qui("confine/posa", gioco.me.global_position, 2.0, 1.0, 2)
			"segue":
				vivo = true
				_preda = int(m.chi)
				_passi = 0
				_detto = 0
			"orma":
				_calpesta(Vector3(float(m.x), 0, float(m.z)), float(m.d))
			"perde":
				_preda = 0
				dico("I passi si sono fermati quando si sono fermati i tuoi.")
			"fermo":
				dico("Chi sta fermo non lascia impronte. Cammina.")
			"fuori":
				dico("Fin qui non ti segue: torna dove la cenere è fresca.")
			"laccio":
				_posa(Vector3(float(m.x), 0, float(m.z)))
				if int(m.chi) == int(gioco.me.id):
					_pronto = Gesti.ora() + int(m.ms)
			"scatta":
				_scatta(m)
			"balzo":
				_preda = 0
				_tigre = int(m.d)
				var p := Dati.suolo(float(m.x), float(m.z))
				_cenere(p, 1.3)
				Suoni.qui("creature/tigre_attacca_%d" % (1 + randi() % 3), p, 6.0, 0.82, 3)
				gioco.fx.scuoti(0.7)
				if int(m.chi) == int(gioco.me.id):
					gioco.hud.avvisa("Era già lì", true)
			"sparisce":
				var p := Dati.suolo(float(m.x), float(m.z))
				_tigre = 0
				_cenere(p, 1.8)
				_strappa()
				Suoni.qui("creature/tigre_colpito_%d" % (1 + randi() % 3), p, 3.0, 0.8, 3)
				if m.has("n"):
					gioco.hud.momenti.passo("%d di %d" % [int(m.n), int(m.volte) if m.has("volte") else int(D.volte)])
			"presa":
				var morta: Entita = gioco._ent(_tigre)
				if morta != null and morta.corpo != null:          # cade dritta, non com'era mentre strattonava
					morta.corpo.rotation = Vector3.ZERO
					morta.corpo.position = Vector3.ZERO
				_preda = 0
				_tigre = 0
				_fine = 0.0
				_strappa()
			"fine":
				_preda = 0
				_tigre = 0
				_togli_laccio()
				_strappa()
				if int(m.ok) == 0 and _palo != null:
					_palo.visible = true
					_quante = 0
					_orme.visible_instance_count = 0
					_dove_orme.clear()

	func _cenere(p: Vector3, quanto: float) -> void:
		gioco.fx.petali(p + Vector3(0, 0.9, 0), Color(0.50, 0.47, 0.47), int(34 * quanto), 0.8, 1.8, 0.5, Vector2(0.06, 0.13))
		gioco.fx.fumo(p + Vector3(0, 0.6, 0), Color(0.34, 0.31, 0.32), int(9 * quanto), 0.7 * quanto, 1.2, 1.5, 0.7)
		gioco.fx.scintille(p + Vector3(0, 0.8, 0), VIVA, int(14 * quanto), 4.0, 0.8, -3.0, 0.09)

	## Una zampa sopra un'impronta: la più vicina fra quelle che si sono lasciate.
	func _calpesta(a: Vector3, manca: float) -> void:
		var chi: Entita = gioco._ent(_preda)
		var io := chi if chi != null else gioco.me as Entita
		var meglio := 1.4
		var dove := Dati.suolo(a.x, a.z)
		var giro := atan2(io.x - a.x, io.z - a.z)
		for q: Array in _dove_orme:
			var d := Vector2(q[0].x - a.x, q[0].z - a.z).length()
			if d < meglio:
				meglio = d
				dove = q[0]
				giro = q[1]
		_stampa(dove, giro, 3.2)
		_doppie.append([dove, giro])
		_passi += 1
		if _passi == 1:
			_partita = maxf(manca, 4.0)
		var vicina := clampf(1.0 - (manca - 1.5) / (_partita - 1.5), 0.0, 1.0)          # contando lungo le impronte: in curva, in linea d'aria è sempre lì
		Suoni.qui("creature/passo_gigante_%d" % (1 + _passi % 3), dove, lerpf(-7.0, 3.0, vicina), lerpf(1.25, 1.05, vicina), 2)
		gioco.fx.fumo(dove + Vector3(0, 0.15, 0), Color(0.30, 0.27, 0.28), 3, 0.25, 0.7, 0.7, 0.5)
		if _passi % 4 == 2:
			Suoni.qui("creature/tigre_avvisa_%d" % (1 + _passi % 3), dove + Vector3(0, 1.0, 0), lerpf(-12.0, -1.0, vicina), 0.72, 2)
		if io != gioco.me:
			return
		if (_detto == 0) or (_detto == 1 and vicina > 0.34) or (_detto == 2 and vicina > 0.66):
			_voci.clear()          # uno alla volta: viene sempre più vicino, e le scritte si coprivano
		if _detto == 0:
			_detto = 1
			voce(dove + Vector3(0, 1.5, 0), "Un passo di troppo.", "", 0.0, 1.0, 1.7, 25)
		elif _detto == 1 and vicina > 0.34:
			_detto = 2
			voce(dove + Vector3(0, 1.5, 0), "Nelle tue orme.", "", 0.0, 1.0, 1.5, 28)
		elif _detto == 2 and vicina > 0.66:
			_detto = 3
			voce(dove + Vector3(0, 1.5, 0), "È qui.", "creature/tigre_avvisa_1", 2.0, 0.66, 1.5, 36)

	## La zampa arriva accesa, e si raffredda: da bianca a rossa in un attimo, poi resta la bruciatura finché la cenere non la copre.
	func _stampa(dove: Vector3, giro: float, dura: float) -> void:
		var n := Node3D.new()
		n.position = dove + Vector3(0, 0.07, 0)
		n.rotation = Vector3(0, giro + randf_range(-0.12, 0.12), 0)
		n.scale = Vector3.ONE * randf_range(1.15, 1.35)
		add_child(n)
		var tw := create_tween()
		for k in range(2):
			var mi := MeshInstance3D.new()
			mi.mesh = zampa()[k]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.add_child(mi)
			if k == 1:
				var m := (mi.mesh as ArrayMesh).surface_get_material(0).duplicate() as StandardMaterial3D
				m.emission = Color(1.0, 0.40, 0.09)
				m.emission_energy_multiplier = 3.4
				mi.material_override = m
				tw.tween_property(m, "emission_energy_multiplier", 0.55, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(m, "emission", Color(0.85, 0.10, 0.02), 1.1)
				tw.tween_interval(maxf(0.05, dura - 2.3))
			tw.tween_property(mi, "transparency", 1.0, 1.2) if k == 0 else tw.parallel().tween_property(mi, "transparency", 1.0, 0.9)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.36)
		l.omni_range = 2.2
		l.light_energy = 1.3
		l.position = Vector3(0, 0.45, 0)
		n.add_child(l)
		create_tween().tween_property(l, "light_energy", 0.0, 0.7)
		tw.tween_callback(n.queue_free)

	## Il laccio aperto per terra, coi tre campanelli sull'orlo.
	func _posa(a: Vector3) -> void:
		_togli_laccio()
		var p := Dati.suolo(a.x, a.z)
		_laccio = Node3D.new()
		_laccio.position = p + Vector3(0, 0.06, 0)
		add_child(_laccio)
		var su := Node3D.new()
		su.name = "cappio"
		_laccio.add_child(su)
		var giro := []
		for j in range(25):
			var t := TAU * j / 24.0
			giro.append(Vector3(sin(t) * 0.66, 0.02 * sin(t * 5.0), cos(t) * 0.66))
		_corda("cappio", giro, 0.026, su)
		for k in range(3):
			var t := TAU * k / 3.0 + 0.4
			Scolpiti.crea("campanello", su, Vector3(sin(t) * 0.66, 0.16, cos(t) * 0.66), t, 1.2, {}, 50.0)
			var fuori := Vector3(sin(t), 0, cos(t)) * 1.25
			var terra := Dati.suolo(p.x + fuori.x, p.z + fuori.z) - _laccio.position
			Edifici.cilindro(0.03, 0.045, 0.5, terra + Vector3(0, 0.16, 0), Edifici.mat(Color(0.26, 0.18, 0.11), 0.9), _laccio, 6).rotation = Vector3(0.25 * cos(t), 0, -0.25 * sin(t))
			_stendi(_tesa(_laccio), terra + Vector3(0, 0.34, 0), Vector3(sin(t) * 0.66, 0.02, cos(t) * 0.66))
		su.scale = Vector3(0.2, 1, 0.2)
		create_tween().tween_property(su, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		gioco.fx.polvere(p, 0.6, 8)
		Suoni.qui("confine/posa", p, 4.0, 1.0, 2)

	func _togli_laccio() -> void:
		if is_instance_valid(_laccio):
			_laccio.queue_free()
		_laccio = null
		_tirato = -1.0

	## Ci ha messo la zampa: il cappio si chiude, le corde si tendono, e lei per un momento c'è.
	func _scatta(m: Dictionary) -> void:
		var p := Dati.suolo(float(m.x), float(m.z))
		_preda = 0
		_tigre = int(m.d)
		_togli_laccio()
		_strappa()
		for k in range(3):
			var t := TAU * k / 3.0 + 0.4
			var terra := Dati.suolo(p.x + sin(t) * 1.9, p.z + cos(t) * 1.9)
			var palo := Edifici.cilindro(0.035, 0.05, 0.6, terra + Vector3(0, 0.18, 0), Edifici.mat(Color(0.26, 0.18, 0.11), 0.9), self, 6)
			var c := Scolpiti.crea("campanello", self, terra + Vector3(0, 0.9, 0), t, 2.1, {}, 60.0)
			_funi.append([_tesa(self), terra + Vector3(0, 0.42, 0), c, palo, _tesa(self)])
		_tirato = 0.0
		_cenere(p, 1.0)
		Suoni.qui("confine/laccio", p + Vector3(0, 0.8, 0), 6.0, 1.0, 3)
		Suoni.qui("creature/tigre_colpito_1", p, 4.0, 0.75, 3)
		gioco.fx.lampo(p + Vector3(0, 1.2, 0), Color(1.0, 0.72, 0.45), 4.0, 9.0, 0.4)
		gioco.fx.scuoti(0.35)
		gioco.hud.momenti.passo("Presa: adesso!")
		_tiene = float(m.ms) / 1000.0
		_luce = OmniLight3D.new()
		_luce.light_color = Color(1.0, 0.80, 0.60)
		_luce.omni_range = 6.5
		_luce.light_energy = 2.2
		_luce.position = p + Vector3(0, 2.9, 0)
		add_child(_luce)

	func _strappa() -> void:
		if _luce != null:
			_luce.queue_free()
			_luce = null
		_tiene = 0.0
		for q: Array in _funi:
			for k in [0, 2, 3, 4]:
				if is_instance_valid(q[k]):
					(q[k] as Node).queue_free()
		_funi.clear()
		_tirato = -1.0

	func passa(dt: float) -> void:
		_cammina(gioco.me)
		if _preda != 0 and _preda != int(gioco.me.id):
			var altro: Entita = gioco._ent(_preda)
			if altro != null:
				_cammina(altro)
		if _tirato >= 0.0:
			_tirato += dt
			var t: Entita = gioco._ent(_tigre)
			var strappo := exp(-fmod(_tirato, 0.9) * 4.5)          # ogni tanto si butta contro le corde
			var presa := _tirato < _tiene and t != null and not t.morto
			if t != null and t.corpo != null:          # non si accascia come chi è stordito: sul terreno scuro spariva. Sta in piedi, e strattona
				t.in_ginocchio = presa
				var verso_dove := sin(floorf(_tirato / 0.9) * 2.4)
				t.corpo.rotation = Vector3(-0.30 * strappo, 0.22 * verso_dove * strappo, 0.20 * verso_dove * strappo + 0.03 * sin(_t * 31.0)) if presa else Vector3.ZERO
				t.corpo.position = Vector3(0.22 * verso_dove * strappo, 0.16 * strappo, 0.10 * strappo) if presa else Vector3.ZERO
			if _luce != null and not presa:
				_luce.light_energy = move_toward(_luce.light_energy, 0.0, dt * 3.0)
			if _tirato >= _tiene and not _funi.is_empty() and _tiene > 0.0:          # le corde cedono una dopo l'altra
				_strappa()
				_tirato = 0.0
			for q: Array in _funi:
				if t == null or not is_instance_valid(q[0]):
					continue
				var a := t.global_position + Vector3(0, 0.75 + 0.25 * strappo, 0) + ((q[1] as Vector3) - t.global_position).normalized() * 0.42
				var b := q[1] as Vector3
				var trema := 0.05 * sin(_t * 70.0 + b.x * 3.0) * (0.35 + 0.65 * strappo)
				var mezzo := a.lerp(b, 0.5) + Vector3(0, -0.05 + trema, 0)
				_stendi(q[0], a, mezzo)
				_stendi(q[4], mezzo, b)
				(q[2] as Node3D).position = mezzo - Vector3(0, 0.02, 0)
				(q[2] as Node3D).rotation = Vector3(trema * 9.0, 0, trema * 12.0)
		if _fine >= 0.0:
			var prima := _fine
			_fine += dt
			if prima < 1.8 and _fine >= 1.8:          # le impronte tornano tutte, e quelle calpestate si riaccendono
				gioco.hud.momenti.zona("Per terra ci sono solo le tue impronte", "Alcune sono state calpestate due volte")
				Suoni.qui("esattore_rintocco", gioco.me.global_position, -10.0, 0.85, 2)
			for k in range(_doppie.size()):
				var quando := 1.9 + 0.045 * k
				if prima < quando and _fine >= quando and k < 70:
					_stampa(_doppie[_doppie.size() - 1 - k][0], _doppie[_doppie.size() - 1 - k][1], 6.5)

	## (Per le riprese: dov'è lei, quando c'è.)
	func mira(bene: bool) -> Vector3:
		var t: Entita = gioco._ent(_tigre) if bene and _tigre != 0 else null
		return t.global_position if t != null else Vector3.INF

	## Un'impronta ogni passo, una di qua e una di là, dove si è stati.
	func _cammina(e: Entita) -> void:
		if _fine >= 0.0 or not vivo:
			return
		var p := Vector2(e.x, e.z)
		var u: Variant = _ultima.get(e.id)
		if u == null:
			_ultima[e.id] = p
			return
		var v := p - (u as Vector2)
		if v.length() < float(D.orma) or Vector2(p.x - qui().x, p.y - qui().z).length() > float(D.campo) + 2.0:
			return
		_ultima[e.id] = p
		if v.length() > 6.0:
			return
		v = v.normalized()
		_quante += 1
		var lato := Vector2(-v.y, v.x) * (0.15 if _quante % 2 == 0 else -0.15)
		var dove := Dati.suolo(p.x + lato.x, p.y + lato.y)
		var giro := atan2(v.x, v.y)
		_orme.set_instance_transform((_quante - 1) % _orme.instance_count, Transform3D(Basis(Vector3.UP, giro), dove - qui() + Vector3(0, 0.055, 0)))
		_orme.visible_instance_count = mini(_quante, _orme.instance_count)
		_dove_orme.append([dove, giro])
		if _dove_orme.size() > 120:
			_dove_orme.pop_front()
