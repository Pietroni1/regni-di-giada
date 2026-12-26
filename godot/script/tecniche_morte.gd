class_name TecnicheMorte
extends RefCounted
## Le tecniche del Mietitore e del Negromante. Niente luce astratta: cose. Tagli di sangue, la catena con la falce in cima, corvi, ossa che escono da terra
## (modelli/ossa.glb, tools/effetti/ossa.py), un cappuccio alto come una torre, uno scheletro che esce dal suolo fino alla cintola.
##   Mietitore   Falciata · Mulinello · Mietitura · Uncino · Balzo del Corvo · Decapitazione · Sudario di Ferro · Luna di Sangue · Patto di Sangue
##   Negromante  Dardo d'Osso · Teschio Urlante · Lancia d'Osso · Passo di Nebbia · Mano Sepolta · Fauci della Tomba · Chiama i Servi · Trasfusione · Gabbia d'Ossa
## Le due Supreme, le auree e i Risvegli stanno in fondo. `c` è il dizionario preparato da Effetti.tecnica.

const Forme := preload("res://script/forme_armi.gd")
const SU := Vector3.UP
const SANGUE := Color(0.95, 0.05, 0.04)
const SCURO := Color(0.34, 0.01, 0.015)
const VERDE := Color(0.50, 1.0, 0.25)
const AVORIO := Color(0.80, 0.72, 0.55)

const REGIE := ["falciata", "mulinello", "mietitura", "uncino", "decapitazione", "sudario", "luna_sangue", "patto_sangue",
		"dardo_osso", "teschio_urlante", "lancia_osso", "fauci_tomba", "mano_sepolta", "evoca_servi", "gabbia_ossa", "trasfusione"]


static func tecnica(fx: Effetti, c: Dictionary) -> void:
	match String((c.sk as Dictionary).id):
		"falciata": _falciata(fx, c)
		"mulinello": _mulinello(fx, c)
		"mietitura": _mietitura(fx, c)
		"uncino": _uncino(fx, c)
		"decapitazione": _decapitazione(fx, c)
		"sudario": _sudario(fx, c)
		"luna_sangue": _luna_sangue(fx, c)
		"patto_sangue": _patto(fx, c)
		"dardo_osso": _dardo(fx, c)
		"teschio_urlante": _teschio(fx, c)
		"lancia_osso": _lancia(fx, c)
		"fauci_tomba": _fauci(fx, c)
		"mano_sepolta": _mano_sepolta(fx, c)
		"evoca_servi": _evoca(fx, c)
		"gabbia_ossa": _gabbia(fx, c)
		"trasfusione": _trasfusione(fx, c)


# ====================================================================== attrezzi
## Un materiale d'osso tutto suo, da consumare (`vita`): quelli di Forme.mat_osso sono condivisi.
static func osso_vivo(fuoco := VERDE, arde := 2.4, spettro := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/osso.gdshader")
	m.set_shader_parameter("fuoco", fuoco)
	m.set_shader_parameter("arde", arde)
	m.set_shader_parameter("spettro", spettro)
	if spettro > 0.0:
		m.set_shader_parameter("osso", fuoco.darkened(0.55))
		m.set_shader_parameter("sporco", fuoco.darkened(0.88))
	return m


static func pezzo(gen: Node, nome: String, m: Material, tr := Transform3D.IDENTITY, scala := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Forme.osso_mesh(nome)
	mi.material_override = m
	mi.transform = Transform3D(tr.basis * Basis.from_scale(scala), tr.origin)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	gen.add_child(mi)
	return mi


## Dopo `resta` secondi l'osso si sbriciola e il nodo se ne va.
static func si_disfa(nodo: Node3D, m: ShaderMaterial, resta: float, in_quanto := 0.35) -> void:
	var t := nodo.create_tween()
	t.tween_interval(maxf(0.01, resta))
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("vita", v), 1.0, 0.0, in_quanto)
	t.tween_callback(nodo.queue_free)


static func _suolo(p: Vector3) -> Vector3:
	return Dati.suolo(p.x, p.z)


static func schizzo(fx: Effetti, p: Vector3, dir: Vector3, quante := 16, forza := 6.0, colore := SANGUE) -> void:
	fx.scintille(p, colore, quante, forza, 0.55, -17.0, 0.15)
	fx.scintille(p + dir * 0.3, SCURO.lerp(colore, 0.4), quante / 2, forza * 0.6, 0.7, -14.0, 0.22)


## Un taglio di sangue nell'aria: la mezzaluna larga e scura, e dentro il filo chiaro.
static func taglio(fx: Effetti, pos: Vector3, yaw: float, raggio: float, arco: float, durata: float, inclina := 0.0, chiaro := Color(1.0, 0.20, 0.10)) -> void:
	fx.taglio(pos, yaw, SCURO.lerp(SANGUE, 0.55), raggio, arco, durata * 1.3, inclina, 0.0)
	fx.taglio(pos + Vector3(0, 0.05, 0), yaw, chiaro, raggio * 0.86, arco * 0.8, durata * 0.8, inclina, 0.12)


## Il Teschio raccolto: un cranio piccolo di fumo rosso esce da chi è stato colpito e corre da chi l'ha colpito.
static func raccoglie(fx: Effetti, da: Vector3, chi: Entita, colore := SANGUE, scala := 2.1) -> void:
	if not Tecniche._vivo(chi):
		return
	var m := osso_vivo(colore, 3.6, 0.30)
	var n := Node3D.new()
	fx.add_child(n)
	n.global_position = da
	pezzo(n, "teschio_rado", m, Transform3D.IDENTITY, Vector3.ONE * scala)
	Tecniche.coda_luce(n, colore, colore.lightened(0.4), 0.9, 0.22, -0.05, 0.7)
	var lato := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	var t := n.create_tween()
	t.tween_method(func(k: float) -> void:
		if not Tecniche._vivo(chi):
			return
		var meta := chi.petto() + Vector3(0, 0.35, 0)
		var p := da.lerp(meta, k * k) + SU * sin(k * PI) * 1.5 + lato * sin(k * PI) * 0.8
		var d := p - n.global_position
		n.global_position = p
		if d.length() > 0.01:
			n.basis = Tecniche.base(d, SU), 0.0, 1.0, 0.62).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		if Tecniche._vivo(chi):
			fx.scintille(chi.petto(), colore, 6, 2.0, 0.35, 1.0, 0.13)
		n.queue_free())


## Una costola grande come un albero esce da terra, s'inarca, resta e si sbriciola. `verso`: dove piega la punta.
static func costola_esce(fx: Effetti, p: Vector3, alta: float, verso: Vector3, ritardo := 0.0, resta := 0.55, pende := 0.0, m: ShaderMaterial = null) -> void:
	if ritardo > 0.0:
		fx._dopo(ritardo, costola_esce.bind(fx, p, alta, verso, 0.0, resta, pende, m))
		return
	var mio := m if m != null else osso_vivo(VERDE, 0.0)
	var n := Node3D.new()
	fx.add_child(n)
	var av := Vector3(verso.x, 0, verso.z).normalized() if Vector2(verso.x, verso.z).length() > 0.05 else Vector3.FORWARD
	var su := (SU - av * pende).normalized()
	n.global_transform = Transform3D(Basis(su.cross(av - su * av.dot(su)).normalized(), su, (av - su * av.dot(su)).normalized()), p - su * alta * 1.1)
	pezzo(n, "costola", mio, Transform3D.IDENTITY, Vector3(alta * 0.95, alta, alta * 0.95))
	n.create_tween().tween_property(n, "global_position", p - su * alta * 0.08, 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fx.schegge(p + Vector3(0, 0.2, 0), 5, 4.5)
	if m == null:
		si_disfa(n, mio, 0.12 + resta)
	else:
		fx._dopo(0.12 + resta + 0.4, n.queue_free)


## Uno stormo che scoppia da un punto e vola via.
static func corvi_scoppiano(fx: Effetti, p: Vector3, quanti: int, verso := Vector3.ZERO, grandi := 0.6) -> void:
	for i in range(quanti):
		var a := TAU * i / quanti + randf() * 0.6
		var dir := (Vector3(cos(a), randf_range(0.25, 0.9), sin(a)) + verso).normalized()
		var u := MeshInstance3D.new()
		u.mesh = Corvi.forma("volo")
		var m := Corvi._materiale(Corvi.PENNE, 15.0, 0.85, false)
		m.set_shader_parameter("orbita", false)
		m.set_shader_parameter("fase_libera", randf())
		u.material_override = m
		u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fx.add_child(u)
		u.look_at_from_position(p, p - dir, SU)
		u.scale = Vector3.ONE * grandi * randf_range(0.8, 1.15)
		var t := u.create_tween()
		t.tween_property(u, "global_position", p + dir * randf_range(4.0, 7.0) + SU * randf_range(0.5, 2.5), randf_range(0.7, 1.05)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(u, "scale", Vector3.ONE * 0.05, 0.3).set_delay(0.6)
		t.tween_callback(u.queue_free)
	fx._pezzi(p, "", Color(0.05, 0.045, 0.055), quanti * 3, 1.1, Vector2(0.10, 0.26), false)


# ====================================================================== Mietitore
static func _falciata(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var g: int = c.g
	var qui: Vector3 = c.qui
	taglio(fx, qui + Vector3(0, 1.05, 0), da.r, 3.3 + 0.15 * g, 2.9, 0.26, randf_range(-0.10, 0.16))
	var p := Tecniche._petto(c)
	fx._dopo(0.05, schizzo.bind(fx, p, Tecniche._dir(c).cross(SU), 14 + 3 * g, 6.5))
	if Tecniche._vivo(c.su):
		fx._dopo(0.12, raccoglie.bind(fx, p, da))


static func _mulinello(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var R := float(c.raggio)
	taglio(fx, qui + Vector3(0, 1.0, 0), da.r + 0.8, R * 0.98, 5.6, 0.36, 0.05)
	fx._dopo(0.08, taglio.bind(fx, qui + Vector3(0, 1.35, 0), da.r + 2.4, R * 0.72, 5.0, 0.30, -0.07))
	fx._dopo(0.10, fx.polvere.bind(qui, R * 0.75, 16))
	for q: Entita in TecnicheDestriero._nemici(fx, da, qui, R, 7):
		fx._dopo(0.08, schizzo.bind(fx, q.petto(), (q.global_position - qui).normalized(), 9, 5.0))


static func _mietitura(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var g: int = c.g
	var qui: Vector3 = c.qui
	var dir := Tecniche._dir(c)
	var la := Tecniche._dove(c)
	taglio(fx, qui + Vector3(0, 1.5, 0), da.r, 3.9 + 0.2 * g, 2.5, 0.34, 1.05)
	fx._dopo(0.08, fx.lastre_linea.bind(qui + dir * 1.2, la + dir * 1.8, 5 + g, 0.8, SANGUE))
	fx._dopo(0.08, schizzo.bind(fx, la + Vector3(0, 1.2, 0), dir, 30, 9.0))
	fx._dopo(0.08, fx.scuoti.bind(0.4))
	if Tecniche._vivo(c.su):
		for i in range(3):
			fx._dopo(0.16 + 0.07 * i, raccoglie.bind(fx, la + Vector3(0, 1.0 + 0.3 * i, 0), da))


## La catena con la falce in cima: parte dalla mano, morde, e torna indietro portandosi dietro chi ha preso.
class CatenaLancio:
	extends Node3D
	const ANELLI := 34
	var chi: Entita
	var su: Entita
	var a := Vector3.ZERO
	var _t := 0.0
	var _maglie := MultiMesh.new()
	var _punta: Node3D

	func _ready() -> void:
		var anello := TorusMesh.new()
		anello.inner_radius = 0.045
		anello.outer_radius = 0.085
		anello.rings = 8
		anello.ring_segments = 5
		_maglie.transform_format = MultiMesh.TRANSFORM_3D
		_maglie.mesh = anello
		_maglie.instance_count = ANELLI
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _maglie
		mi.material_override = Forme.mat_arma("falce", 2, 0, Color(0.22, 0.20, 0.21), 0.45)
		mi.custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 12, 40))
		mi.top_level = true
		add_child(mi)
		_punta = Node3D.new()
		add_child(_punta)
		Forme.lama_curva(Forme.falce_curva(Vector2(0, 0), Vector2(0.20, 0.26), Vector2(0.62, 0.22), Vector2(0.80, -0.16), 0.17, 0.014, 5, 0.05, 20), Forme.mat_arma("falce", 2, 1, Color(0.42, 0.42, 0.45), 0.34), _punta)

	func _process(dt: float) -> void:
		_t += dt
		if not Tecniche._vivo(chi) or _t > 0.62:
			queue_free()
			return
		var mano := chi.corpo.da_dove() if chi.corpo != null else Vector3.INF
		if mano == Vector3.INF:
			mano = chi.petto()
		var meta := su.petto() if Tecniche._vivo(su) else a
		var k := clampf(_t / 0.11, 0.0, 1.0)
		if _t > 0.40:
			k = 1.0 - clampf((_t - 0.40) / 0.20, 0.0, 1.0)
		var cima := mano.lerp(meta, k)
		var d := cima - mano
		var lunga := maxf(d.length(), 0.05)
		var v := d / lunga
		var b := Tecniche.base(v, Vector3.UP)
		var tesa := smoothstep(0.0, 0.16, _t)
		for i in range(ANELLI):
			var u := (i + 0.5) / ANELLI
			var p := mano + d * u + Vector3.UP * (sin(u * PI) * -0.35 * (1.0 - tesa) + sin(u * 26.0 - _t * 60.0) * 0.10 * (1.0 - tesa))
			var giro := b * Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis(Vector3.RIGHT, PI * 0.5)
			_maglie.set_instance_transform(i, Transform3D(giro * Basis.from_scale(Vector3(1.0, 1.0, maxf(1.0, lunga / ANELLI / 0.12))), p))
		_punta.global_transform = Transform3D(Basis(b.y, b.z, b.x), cima)          # la lama guarda avanti


static func _uncino(fx: Effetti, c: Dictionary) -> void:
	var n := CatenaLancio.new()
	n.chi = c.da
	n.su = c.su
	n.a = Tecniche._petto(c)
	fx.add_child(n)
	var p := Tecniche._petto(c)
	fx._dopo(0.11, schizzo.bind(fx, p, Tecniche._dir(c), 16, 6.0))
	fx._dopo(0.11, fx.scintille.bind(p, Color(1.0, 0.75, 0.45), 12, 7.0, 0.3, -14.0, 0.11))
	if int((c.m as Dictionary).get("tira", 0)) == 1:
		var m: Dictionary = c.m
		var da := Dati.suolo(float(m.fx), float(m.fz))
		var al := Dati.suolo(float(m.tx), float(m.tz))
		for i in range(4):
			fx._dopo(0.14 + 0.05 * i, fx.polvere.bind(da.lerp(al, i / 3.0), 0.7, 7))


static func _decapitazione(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var g: int = c.g
	var qui: Vector3 = c.qui
	var la := Tecniche._dove(c)
	var dir := Tecniche._dir(c)
	var yaw := atan2(dir.x, dir.z)
	# una falce di sangue lunga cinque metri fa il giro col ferro vero
	var m := Tecniche.mat(SANGUE, Color(1.0, 0.55, 0.35), 0.55, 1.3, 3.0, 0.5)
	var perno := Node3D.new()
	fx.add_child(perno)
	perno.global_position = qui + Vector3(0, 1.75, 0)
	perno.rotation = Vector3(0.0, yaw - 1.7, 0.05)
	var f := Node3D.new()
	perno.add_child(f)
	Forme.falce(f, clampi(g + 1, 2, 4), 1.14)
	Tecniche.vesti(f, m)
	f.rotation = Vector3(PI * 0.5, 0, 0)               # l'asta (+Y) in avanti, il filo (+X) nel verso del giro
	f.scale = Vector3.ONE * (1.9 + 0.12 * g)
	f.position.z = 0.6
	perno.create_tween().tween_property(perno, "rotation:y", yaw + 1.9, 0.20).set_trans(Tween.TRANS_SINE)
	fx._anima(m, 0.40, perno)
	fx._dopo(0.05, taglio.bind(fx, qui + Vector3(0, 1.75, 0), da.r, 4.6 + 0.2 * g, 3.3, 0.34, 0.03))
	# il fiotto
	fx._dopo(0.12, func() -> void:
		schizzo(fx, la + Vector3(0, 1.9, 0), dir.cross(SU), 34 + 4 * g, 10.0)
		fx.scintille(la + Vector3(0, 1.9, 0), SANGUE, 22, 7.0, 0.7, -12.0, 0.2)
		fx.bagliore(la + Vector3(0, 1.7, 0), SANGUE, 3.0, 0.18)
		fx.scuoti(0.55))
	var t := osso_vivo(SANGUE, 3.4)
	fx._dopo(0.14, func() -> void:                      # la testa che vola via: un teschio che rotola nell'aria e si disfa
		var n := pezzo(fx, "teschio", t, Transform3D(Basis.IDENTITY, la + Vector3(0, 2.0, 0)), Vector3.ONE * 1.5)
		var via := la + dir * 1.6 + dir.cross(SU) * -1.9
		var tw := n.create_tween()
		tw.tween_method(func(k: float) -> void:
			n.global_position = (la + Vector3(0, 2.0, 0)).lerp(via + Vector3(0, 0.3, 0), k) + SU * sin(k * PI) * 1.9
			n.rotation = Vector3(-9.0 * k, 4.0 * k, 3.0 * k), 0.0, 1.0, 0.55)
		si_disfa(n, t, 0.62, 0.4))
	if Tecniche._vivo(c.su):
		for i in range(5):
			fx._dopo(0.22 + 0.06 * i, raccoglie.bind(fx, la + Vector3(0, 0.8 + 0.25 * i, 0), da))


## Un anello di catena che si stringe attorno a qualcuno.
class CatenaAttorno:
	extends MultiMeshInstance3D
	var chi: Node3D
	var alto := 1.0
	var r0 := 2.2
	var r1 := 0.62
	var verso := 1.0
	var pende := 0.15
	var dura := 1.2
	var _t := 0.0
	const N := 30

	func _ready() -> void:
		var anello := TorusMesh.new()
		anello.inner_radius = 0.040
		anello.outer_radius = 0.080
		anello.rings = 8
		anello.ring_segments = 5
		multimesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = anello
		multimesh.instance_count = N
		material_override = Forme.mat_arma("falce", 2, 0, Color(0.24, 0.22, 0.23), 0.45)
		custom_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))

	func _process(dt: float) -> void:
		_t += dt
		if _t > dura or not is_instance_valid(chi):
			queue_free()
			return
		global_position = chi.global_position + Vector3(0, alto, 0)
		var k := 1.0 - pow(1.0 - clampf(_t / 0.28, 0.0, 1.0), 3.0)
		var r := lerpf(r0, r1, k)
		var via := smoothstep(dura - 0.25, dura, _t)
		for i in range(N):
			var a := TAU * i / N + verso * (_t * 5.0 * (1.0 - k) + 0.6 * _t)
			var p := Vector3(cos(a) * r, sin(a * 2.0) * pende - via * 0.8, sin(a) * r)
			var b := Basis(Vector3(-sin(a), 0, cos(a)), Vector3.UP, Vector3(cos(a), 0, sin(a)))
			multimesh.set_instance_transform(i, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3(maxf(1.0, r * TAU / N / 0.12), 1, 1) * (1.0 - via)), p))


static func _sudario(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	for i in range(3):
		var n := CatenaAttorno.new()
		n.chi = da
		n.alto = 0.65 + 0.55 * i
		n.r0 = 2.6 - 0.3 * i
		n.r1 = 0.62 - 0.05 * i
		n.verso = 1.0 if i % 2 == 0 else -1.0
		n.dura = 1.5
		fx.add_child(n)
	fx._dopo(0.26, fx.scintille.bind((c.qui as Vector3) + Vector3(0, 1.2, 0), Color(1.0, 0.8, 0.5), 26, 6.0, 0.4, -12.0, 0.12))
	fx._dopo(0.26, fx.lastre.bind(c.qui, 1.3, 7, 0.9, 0.9, Color.BLACK))
	fx._dopo(0.26, fx.polvere.bind(c.qui, 1.4, 14))
	fx._dopo(0.26, fx.scuoti.bind(0.25))


static func _luna_vola(fx: Effetti, da: Vector3, a: Vector3, larga: float, tempo: float) -> void:
	var m := Tecniche.mat(SANGUE, Color(1.0, 0.5, 0.35), 0.7, 1.5, 2.4, 0.55)
	var n := Node3D.new()
	fx.add_child(n)
	# la mezzaluna sta per terra (xz): la pancia avanti, le punte indietro
	var st: Array = []
	for i in range(23):
		var an := lerpf(-1.25, 1.25, i / 22.0)
		var w := cos(an * 1.18) * 0.30 * larga
		st.append([Vector2(sin(an), cos(an) - 1.0) * larga, w * 0.35, w * 0.65, 0.05 * larga * cos(an)])
	var l := Forme.lama_curva(st, m, n)
	l.rotation.x = PI * 0.5
	Tecniche.vesti(n, m)
	var dir := (a - da).normalized()
	n.global_transform = Transform3D(Basis(SU.cross(dir).normalized(), SU, dir), da)
	n.rotate_object_local(Vector3.BACK, 0.22)
	Tecniche.vola(n, a, tempo)
	fx._anima(m, tempo + 0.10, n)
	TecnicheDestriero._coda(fx, n, "", SANGUE, 26, 0.4, 0.5, 0.35 * larga, SCURO)


static func _luna_sangue(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var p := Tecniche._petto(c)
	var mano: Vector3 = c.mano
	var tempo := clampf(mano.distance_to(p) / 34.0, 0.08, 0.3)
	_luna_vola(fx, mano, p, 1.7 + 0.12 * g, tempo)
	fx._dopo(0.05, _luna_vola.bind(fx, mano + Vector3(0, 0.35, 0), p + Vector3(0, 0.2, 0), 1.1, tempo))
	taglio(fx, (c.qui as Vector3) + Vector3(0, 1.2, 0), (c.da as Entita).r, 3.0, 2.4, 0.26, -0.7)
	fx._dopo(tempo, func() -> void:
		schizzo(fx, p, Tecniche._dir(c), 34, 9.0)
		fx.bagliore(p, SANGUE, 3.0, 0.2)
		fx.scuoti(0.4))
	for i in range(4):
		fx._dopo(tempo + 0.08 + 0.05 * i, goccia_torna.bind(fx, p + Vector3(randf_range(-0.5, 0.5), 0.2 * i, 0), c.da, SANGUE))


## Il sangue versato che torna addosso a qualcuno: una goccia che fa un arco e si stende in un filo.
static func goccia_torna(fx: Effetti, da: Vector3, chi: Entita, colore: Color) -> void:
	if not Tecniche._vivo(chi):
		return
	var n := Node3D.new()
	fx.add_child(n)
	n.global_position = da
	var m := Tecniche.mat(colore, colore.lightened(0.45), 0.85, 1.4, 8.0)
	m.set_shader_parameter("fase", 0.3)
	var s := Forme.sfera(0.10, Vector3.ZERO, m, n, Vector3(1, 1.7, 1), 10)
	s.material_override = m
	Tecniche.coda_luce(n, colore, colore.lightened(0.5), 1.3, 0.16, 0.0, 1.0)
	var lato := Vector3(randf_range(-1.6, 1.6), randf_range(0.6, 1.8), randf_range(-1.6, 1.6))
	var t := n.create_tween()
	t.tween_method(func(k: float) -> void:
		if not Tecniche._vivo(chi):
			return
		var p := da.lerp(chi.petto(), k) + lato * sin(k * PI)
		var d := p - n.global_position
		if d.length() > 0.01:
			n.basis = Tecniche.base(d, SU)
		n.global_position = p, 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(n.queue_free)


static func _patto(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	fx.scintille(qui + Vector3(0, 1.4, 0), SANGUE, 18, 2.0, 0.5, -9.0, 0.16)
	for i in range(14):                                   # cade a terra, poi risale da tutto intorno
		var a := TAU * i / 14.0
		fx._dopo(0.30 + 0.05 * i, goccia_torna.bind(fx, Dati.suolo(qui.x + cos(a) * 1.7, qui.z + sin(a) * 1.7) + Vector3(0, 0.1, 0), da, SANGUE))
	fx._dopo(0.35, fx.spirale.bind(qui, SANGUE, 1.0, 2.6, 1.2, 2.5))
	fx._dopo(0.5, fx.bagliore.bind(qui + Vector3(0, 1.2, 0), SANGUE, 2.6, 0.5))


## Balzo del Corvo: lo stormo scoppia da dov'era, le ali gli si aprono addosso in volo, e dove cade la terra si spacca.
static func balzo(fx: Effetti, c: Dictionary) -> void:
	var pp: Array = fx._punti_scatto(c, false)
	var partenza: Vector3 = pp[0]
	var arrivo: Vector3 = pp[1]
	var da: Entita = c.da
	corvi_scoppiano(fx, partenza + Vector3(0, 1.0, 0), 7, (arrivo - partenza).normalized() * 0.5)
	fx.fumo(partenza + Vector3(0, 0.8, 0), Color(0.05, 0.03, 0.04), 12, 0.7, 0.8, 1.2, 0.6)
	var corpo: Node3D = da.corpo if da.corpo != null else da
	for sgn: float in [-1.0, 1.0]:                         # due corvi grandi quanto lui: le ali con cui salta
		var u := MeshInstance3D.new()
		u.mesh = Corvi.forma("volo")
		var m := Corvi._materiale(Corvi.PENNE, 16.0, 0.8, false)
		m.set_shader_parameter("orbita", false)
		m.set_shader_parameter("fase_libera", 0.5 if sgn > 0 else 0.0)
		u.material_override = m
		corpo.add_child(u)
		u.position = Vector3(0.45 * sgn, 1.55, -0.35)
		u.rotation = Vector3(-0.5, 0.5 * sgn, 0.0)
		u.scale = Vector3.ONE * 2.2
		var t := u.create_tween()
		t.tween_interval(0.30)
		t.tween_property(u, "scale", Vector3.ONE * 0.05, 0.16)
		t.tween_callback(u.queue_free)
	fx._dopo(0.26, func() -> void:
		var dir := (arrivo - partenza).normalized()
		fx.lastre(arrivo + dir * 1.0, 1.7, 9, 1.3, 0.9, SANGUE)
		fx.polvere(arrivo, 1.9, 16)
		fx.schegge(arrivo + Vector3(0, 0.3, 0), 9, 6.0)
		taglio(fx, arrivo + Vector3(0, 1.2, 0), atan2(dir.x, dir.z), 3.2, 2.3, 0.28, 1.2)
		corvi_scoppiano(fx, arrivo + Vector3(0, 1.2, 0), 4)
		fx.scuoti(0.5))


# ====================================================================== Negromante
## Un pezzo d'osso che vola e gira, col fuoco dietro. Rende quanto ci mette.
static func osso_vola(fx: Effetti, da: Vector3, a: Vector3, nome: String, scala: Vector3, velocita := 34.0, colore := VERDE, gira := 9.0) -> float:
	var m := osso_vivo(colore, 3.0)
	var n := Node3D.new()
	fx.add_child(n)
	var dir := (a - da).normalized()
	n.global_transform = Transform3D(Tecniche.base(dir, SU), da)
	var testa := nome.begins_with("teschio")
	var o := pezzo(n, nome, m, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) if testa else (Basis(Vector3.RIGHT, PI) if nome == "osso" else Basis.IDENTITY), Vector3(0, 0.5 * scala.y if nome == "osso" else -0.4 * scala.y if nome == "costola" else 0.0, 0)), scala)
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tempo := maxf(0.06, da.distance_to(a) / velocita)
	Tecniche.vola(n, a, tempo)
	if not testa:
		var b0 := n.basis
		n.create_tween().tween_method(func(k: float) -> void: n.basis = Basis(dir, k * gira) * b0, 0.0, 1.0, tempo)
	Tecniche.coda_luce(n, colore, colore.lightened(0.5), 2.6 * maxf(0.6, scala.y), 0.34 * maxf(0.7, scala.y), 0.0, 0.8)
	TecnicheDestriero._coda(fx, n, "", colore, 16, 0.35, 0.34, 0.1, colore.darkened(0.6))
	fx._dopo(tempo, n.queue_free)
	return tempo


## Quel che resta di un osso che si rompe: schegge vere che rimbalzano.
static func briciole(fx: Effetti, p: Vector3, quante := 5, forza := 4.0) -> void:
	for i in range(quante):
		var m := osso_vivo(VERDE, 0.0)
		var n := pezzo(fx, "osso" if i % 2 == 0 else "vertebra", m, Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU), p), Vector3(0.7, 0.24, 0.7) if i % 2 == 0 else Vector3.ONE * 0.8)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var via := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(0.5, 1.0) * forza * 0.4
		var suolo := Dati.suolo(p.x + via.x, p.z + via.z)
		var r0 := n.rotation
		var giro := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		var b := n.scale
		n.create_tween().tween_method(func(k: float) -> void:
			n.global_position = p.lerp(suolo + Vector3(0, 0.06, 0), k) + SU * sin(k * PI) * forza * 0.22
			n.rotation = r0 + giro * k
			n.scale = b, 0.0, 1.0, 0.5)
		si_disfa(n, m, 0.75, 0.3)


static func _dardo(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var p := Tecniche._petto(c)
	var mano: Vector3 = c.mano
	fx.fiamme(mano - Vector3(0, 0.3, 0), VERDE, 6, 0.16, 0.7, 0.3)
	var tempo := osso_vola(fx, mano, p, "costola", Vector3(0.75, 1.0 + 0.08 * g, 0.5))
	if g >= 2:
		var lato := SU.cross(Tecniche._dir(c)).normalized()
		for sgn: float in [-1.0, 1.0]:
			fx._dopo(0.05, osso_vola.bind(fx, mano + lato * sgn * 0.6 + Vector3(0, 0.35, 0), p, "costola", Vector3(0.4, 0.55, 0.3)))
	fx._dopo(tempo, func() -> void:
		briciole(fx, p, 4)
		fx.scintille(p, AVORIO, 12, 5.0, 0.4, -10.0, 0.12)
		fx.fiamme(p - Vector3(0, 0.6, 0), VERDE, 8, 0.4, 1.2, 0.35)
		if Tecniche._vivo(c.su):
			raccoglie(fx, p, c.da, VERDE, 1.2))


static func _teschio(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var la: Vector3 = c.la
	var R := float(c.raggio)
	var centro := la + Vector3(0, 1.3, 0)
	osso_vola(fx, c.mano, centro, "teschio_urlo", Vector3.ONE * (3.0 + 0.25 * g), maxf(18.0, (c.mano as Vector3).distance_to(centro) / 0.27))
	fx._dopo(0.29, func() -> void:
		fx.fiamme(la, VERDE, 36, R * 0.6, 3.0, 0.7)
		fx.bagliore(centro, VERDE, R * 0.9, 0.24)
		Tecniche.onda(fx, la + Vector3(0, 0.4, 0), SU, VERDE, Color(0.9, 1.0, 0.7), 0.6, R, 0.45, 0.05)
		briciole(fx, centro, 7, 6.0)
		for i in range(6 + g):                                # i teschi piccoli che schizzano via urlando
			var a := TAU * i / (6.0 + g) + randf() * 0.4
			osso_vola(fx, centro, Dati.suolo(la.x + cos(a) * R, la.z + sin(a) * R) + Vector3(0, randf_range(0.6, 1.8), 0), "teschio_rado", Vector3.ONE * 1.1, 15.0)
		fx.scuoti(0.35))


static func _lancia(fx: Effetti, c: Dictionary) -> void:
	var la := Tecniche._dove(c)
	var dir := Tecniche._dir(c)
	var g: int = c.g
	fx.lastre(la, 1.2, 6, 1.0, 0.9, VERDE)
	costola_esce(fx, la - dir * 0.9, 3.8 + 0.3 * g, dir, 0.05, 0.6, 0.15)
	for sgn: float in [-1.0, 1.0]:
		costola_esce(fx, la + dir.cross(SU) * sgn * 1.0 - dir * 0.3, 2.2 + 0.2 * g, dir.cross(SU) * -sgn, 0.10, 0.5, 0.05)
	fx._dopo(0.12, fx.scintille.bind(la + Vector3(0, 1.4, 0), AVORIO, 24, 8.0, 0.5, -12.0, 0.14))
	fx._dopo(0.06, fx.fiamme.bind(la, VERDE, 14, 0.8, 2.6, 0.5))
	fx._dopo(0.12, fx.scuoti.bind(0.45))


static func _fauci(fx: Effetti, c: Dictionary) -> void:
	var la := Tecniche._dove(c)
	var g: int = c.g
	var dir := Tecniche._dir(c)
	var lato := dir.cross(SU)
	fx.crepe(la, VERDE, 2.6, 1.8)
	fx.lastre(la, 2.3, 11, 1.1, 1.3, VERDE)
	fx.fiamme(la, VERDE, 26, 1.4, 2.8, 0.9)
	fx.lampo(la + Vector3(0, 1.0, 0), VERDE, 4.0, 9.0, 0.9)
	# le due file di zanne: nascono aperte e si chiudono di scatto
	var n := 5 + mini(g, 2)
	var m := osso_vivo(VERDE, 0.0)
	var bocca := Node3D.new()
	fx.add_child(bocca)
	bocca.global_position = la
	for sgn: float in [-1.0, 1.0]:
		for i in range(n):
			var u := (i + 0.5) / n * 2.0 - 1.0
			var via := (lato * sgn * sqrt(1.0 - u * u * 0.72) + dir * u * 1.05)
			var perno := Node3D.new()
			bocca.add_child(perno)
			var dentro := -(lato * sgn + dir * u * 0.45).normalized()
			perno.position = Dati.suolo(la.x + via.x * 1.75, la.z + via.z * 1.75) - la + Vector3(0, -3.2, 0)
			perno.basis = Basis(SU.cross(dentro).normalized(), SU, dentro)
			var alta := 2.7 + 0.2 * g - absf(u) * 0.8
			pezzo(perno, "costola", m, Transform3D(Basis(Vector3.RIGHT, -0.55), Vector3.ZERO), Vector3(alta * 0.95, alta, alta))
			var t := perno.create_tween()
			t.tween_property(perno, "position:y", Dati.suolo(la.x + via.x * 1.75, la.z + via.z * 1.75).y - la.y - 0.15, 0.10).set_ease(Tween.EASE_OUT)
			t.tween_interval(0.05)
			t.tween_method(func(k: float) -> void: perno.basis = Basis(SU.cross(dentro).normalized(), SU, dentro) * Basis(Vector3.RIGHT, k), 0.0, 1.02, 0.09).set_ease(Tween.EASE_IN)
	si_disfa(bocca, m, 0.95, 0.4)
	fx._dopo(0.25, func() -> void:
		briciole(fx, la + Vector3(0, 1.2, 0), 7, 6.0)
		fx.scintille(la + Vector3(0, 1.3, 0), AVORIO, 30, 9.0, 0.5, -12.0, 0.15)
		Tecniche.onda(fx, la + Vector3(0, 0.4, 0), SU, VERDE, Color(0.9, 1.0, 0.7), 0.6, 3.6, 0.4, 0.05)
		fx.scuoti(0.7)
		if Tecniche._vivo(c.su):
			for i in range(4):
				raccoglie(fx, la + Vector3(0, 0.8 + 0.3 * i, 0), c.da, VERDE, 1.3))


static func _mano_sepolta(fx: Effetti, c: Dictionary) -> void:
	var la := Tecniche._dove(c)
	var dir := Tecniche._dir(c)
	var m := osso_vivo(VERDE, 0.0)
	var n := Node3D.new()
	fx.add_child(n)
	# il palmo verso il bersaglio, alle sue spalle: le dita gli si chiudono davanti
	n.global_transform = Transform3D(Basis(SU.cross(-dir).normalized(), SU, -dir), la + dir * 0.9 - SU * 3.6)
	pezzo(n, "mano", m, Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3.ZERO), Vector3.ONE * 13.5)
	var t := n.create_tween()
	t.tween_property(n, "global_position", la + dir * 0.9 - SU * 0.1, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.06)
	t.tween_property(n, "rotation:x", 0.42, 0.10)
	fx.lastre(la + dir * 0.9, 1.1, 6, 0.9, 1.0, VERDE)
	fx.schegge(la + dir * 0.9 + Vector3(0, 0.2, 0), 8, 5.0)
	fx.fiamme(la, VERDE, 10, 0.7, 1.8, 0.5)
	si_disfa(n, m, 1.0, 0.4)
	fx._dopo(0.2, fx.scuoti.bind(0.3))


static func _evoca(fx: Effetti, c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	for i in range(3):
		var a := (c.da as Entita).r + PI + (i - 1) * 0.95
		var p := Dati.suolo(qui.x + sin(a) * 2.2, qui.z + cos(a) * 2.2)
		fx._dopo(0.10 * i, fx.crepe.bind(p, VERDE, 1.3, 1.6))
		fx._dopo(0.10 * i, fx.lastre.bind(p, 0.9, 6, 0.8, 1.2, VERDE))
		fx._dopo(0.10 * i, fx.fiamme.bind(p, VERDE, 16, 0.6, 2.4, 0.8))
	fx.bagliore(qui + Vector3(0, 1.4, 0), VERDE, 3.0, 0.4)
	fx.scuoti(0.4)


## Le costole che si chiudono attorno a chi viene protetto.
static func _gabbia(fx: Effetti, c: Dictionary) -> void:
	var chi: Entita = c.su if Tecniche._vivo(c.su) else c.da
	var m := osso_vivo(VERDE, 0.0, 0.0)
	var n := Node3D.new()
	chi.add_child(n)
	for i in range(8):
		var a := TAU * i / 8.0
		var fuori := Vector3(sin(a), 0, cos(a))
		var perno := Node3D.new()
		n.add_child(perno)
		perno.position = fuori * 1.05 - SU * 2.6
		perno.basis = Basis(SU.cross(-fuori).normalized(), SU, -fuori)
		pezzo(perno, "costola", m, Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3.ZERO), Vector3(1.9, 2.55, 2.3))
		var t := perno.create_tween()
		t.tween_interval(0.02 * i)
		t.tween_property(perno, "position:y", 0.0, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	n.create_tween().tween_property(n, "rotation:y", 0.5, 1.6)
	si_disfa(n, m, 1.45, 0.45)
	var p := chi.global_position
	fx.lastre(p, 1.2, 7, 0.6, 0.9, VERDE)
	fx._dopo(0.18, fx.scintille.bind(p + Vector3(0, 1.4, 0), VERDE, 22, 4.0, 0.7, 2.0, 0.14))
	fx._dopo(0.18, fx.bagliore.bind(p + Vector3(0, 1.3, 0), VERDE, 3.0, 0.35))


## La vita che passa da una parte all'altra: gocce rosse che partono dal Negromante (o dal nemico che sta colpendo) e arrivano verdi su chi è curato.
static func _trasfusione(fx: Effetti, c: Dictionary) -> void:
	var chi: Entita = c.su if Tecniche._vivo(c.su) else c.da
	var da: Entita = c.da
	var ris := int((c.m as Dictionary).get("ris", 0)) == 1
	var curati: Array = [chi]
	var g := fx.get_parent()
	if ris and g != null and "ents" in g:
		for q in (g.get("ents") as Dictionary).values():
			if q is Entita and q != chi and (q as Entita).tipo == "p" and String((q as Entita).info.get("kd", "")) == String(chi.info.get("kd", "")) \
					and (q as Entita).global_position.distance_to(chi.global_position) < 10.0 and curati.size() < 6:
				curati.append(q)
	for q: Entita in curati:
		var parte := (c.mano as Vector3) if q != da else (c.qui as Vector3) + Vector3(0, 0.2, 0)
		for i in range(7):
			fx._dopo(0.03 * i, goccia_torna.bind(fx, parte + Vector3(randf_range(-0.4, 0.4), 0.1 * i, randf_range(-0.4, 0.4)), q, SANGUE.lerp(VERDE, i / 6.0)))
		fx._dopo(0.42, func() -> void:
			if not Tecniche._vivo(q):
				return
			fx.spirale(q.global_position, VERDE, 0.9, 2.8, 1.0, 2.5)
			fx.colonna(q.global_position, VERDE.darkened(0.15), 0.8, 3.6, 0.8)
			fx.scintille(q.petto(), Color(0.9, 1.0, 0.7), 16, 3.0, 0.8, 2.0, 0.14)
			for i in range(3):                               # tre anime gli girano attorno salendo
				var m := osso_vivo(VERDE, 3.0, 0.9)
				var n := Tecniche.Orbita.new()
				n.giri = 4.0
				q.add_child(n)
				n.rotation.y = TAU * i / 3.0
				n.position.y = 0.5
				pezzo(n, "teschio_rado", m, Transform3D(Basis(SU, PI * 0.5), Vector3(0, 0, 0.95)), Vector3.ONE * 1.1).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.create_tween().tween_property(n, "position:y", 2.6, 1.1)
				si_disfa(n, m, 0.8, 0.35))


## Passo di Nebbia: dove stava resta un banco di nebbia coi volti dentro, dove arriva la nebbia si apre.
static func passo(fx: Effetti, c: Dictionary) -> void:
	var pp: Array = fx._punti_scatto(c, false)
	var grigio := Color(0.30, 0.36, 0.28)
	for k in range(2):
		var p: Vector3 = (pp[k] as Vector3) + Vector3(0, 0.9, 0)
		fx._dopo(0.05 * k, fx.fumo.bind(p, grigio, 18, 1.0, 1.3, 1.9, 0.5))
		fx._dopo(0.05 * k, fx.fiamme.bind(pp[k], VERDE, 12, 0.7, 1.6, 0.5))
		for i in range(3):
			var m := osso_vivo(VERDE, 3.0, 0.8)
			var a := TAU * i / 3.0 + k
			var via := Vector3(cos(a), randf_range(0.4, 1.0), sin(a))
			var n := pezzo(fx, "teschio_urlo", m, Transform3D(Basis.looking_at(-via, SU), p), Vector3.ONE * 1.5)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.create_tween().tween_property(n, "global_position", p + via * 1.7, 0.7).set_ease(Tween.EASE_OUT)
			si_disfa(n, m, 0.35, 0.35)


# ====================================================================== Risonanza e Risveglio
## Il colpo finale su tutti i nemici attorno al bersaglio: una figura del tema su ognuno.
static func risonanza_su(fx: Effetti, c: Dictionary, p: Vector3, k: int) -> void:
	match String(c.tema):
		"sangue":
			fx._dopo(0.05 * k, taglio.bind(fx, p + Vector3(0, 1.5, 0), randf() * TAU, 2.0, 2.6, 0.26, randf_range(-0.5, 0.5)))
			fx._dopo(0.05 * k + 0.05, schizzo.bind(fx, p + Vector3(0, 1.4, 0), SU, 16, 7.0))
			fx._dopo(0.05 * k + 0.12, raccoglie.bind(fx, p + Vector3(0, 1.4, 0), c.da))
		"salasso":
			fx._dopo(0.05 * k, _luna_vola.bind(fx, (c.la as Vector3) + Vector3(0, 1.3, 0), p + Vector3(0, 1.2, 0), 1.2, 0.13))
			fx._dopo(0.05 * k + 0.13, schizzo.bind(fx, p + Vector3(0, 1.2, 0), SU, 14, 6.0))
			fx._dopo(0.05 * k + 0.2, goccia_torna.bind(fx, p + Vector3(0, 1.2, 0), c.da, SANGUE))
		"ossa":
			var via := (p - (c.la as Vector3)).normalized()
			costola_esce(fx, p - via * 0.7, 2.8, via, 0.05 * k, 0.5, 0.1)
			costola_esce(fx, p + via * 0.7, 2.4, -via, 0.05 * k + 0.05, 0.45, 0.1)
			fx._dopo(0.05 * k + 0.08, fx.fiamme.bind(p, VERDE, 10, 0.6, 1.8, 0.5))


## Colpo base durante il Risveglio: quello che il secondo colpo ci mette in più.
static func potenziato(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var su: Entita = c.su
	var la: Vector3 = c.la
	var p := su.petto() if su != null else (c.qui as Vector3) + Vector3(0, 1.2, 0)
	if String(c.cls) == "mietitore":
		if c.area:
			fx._dopo(0.16, taglio.bind(fx, (c.qui as Vector3) + Vector3(0, 1.6, 0), da.r + PI, float(c.raggio) * 1.05, 5.8, 0.36, -0.12, Color(1.0, 0.36, 0.12)))
		else:
			fx._dopo(0.08, taglio.bind(fx, la + Vector3(0, 1.1, 0), da.r, 4.5, TAU * 0.93, 0.34, 0.06, Color(1.0, 0.36, 0.12)))
			fx._dopo(0.10, schizzo.bind(fx, p, SU, 26, 9.0))
			fx._dopo(0.10, fx.scuoti.bind(0.2))
	elif su != null:
		fx._dopo(0.12, osso_vola.bind(fx, (c.mano as Vector3) + Vector3(randf_range(-0.7, 0.7), 0.8, 0), p, "teschio_urlo", Vector3.ONE * 1.6, 30.0))
		fx._dopo(0.34, fx.fiamme.bind(p - Vector3(0, 0.7, 0), VERDE, 12, 0.6, 1.8, 0.4))
	else:
		fx._dopo(0.14, fx.fiamme.bind(la, VERDE, 26, float(c.raggio) * 0.7, 2.6, 0.6))


static func risveglio_accendi(fx: Effetti, c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	var petto := qui + Vector3(0, 1.2, 0)
	if String(c.cls) == "mietitore":
		Tecniche.onda(fx, petto, SU, SANGUE, Color(1.0, 0.5, 0.3), 0.5, 4.5, 0.5, 0.04)
		corvi_scoppiano(fx, petto, 12, Vector3.ZERO, 0.7)
		fx.lastre(qui, 2.6, 12, 1.2, 1.2, SANGUE)
		for i in range(4):
			fx._dopo(0.06 * i, taglio.bind(fx, petto + Vector3(0, 0.2 * i, 0), TAU * i / 4.0, 3.0 + 0.4 * i, 4.2, 0.4, randf_range(-0.5, 0.5)))
	else:
		Tecniche.onda(fx, petto, SU, VERDE, Color(0.9, 1.0, 0.7), 0.5, 4.5, 0.5, 0.04)
		for i in range(10):                                   # una corona di costole esce da terra e si apre
			var a := TAU * i / 10.0
			var via := Vector3(cos(a), 0, sin(a))
			costola_esce(fx, Dati.suolo(qui.x + via.x * 2.1, qui.z + via.z * 2.1), 2.3, via, 0.025 * i, 0.7, 0.1)
		fx.fiamme(qui, VERDE, 34, 1.6, 3.4, 0.9)
		for i in range(6):
			var a := TAU * i / 6.0
			osso_vola(fx, petto, petto + Vector3(cos(a) * 4.0, 2.4, sin(a) * 4.0), "teschio_urlo", Vector3.ONE * 1.5, 11.0)


## Il segno che resta addosso finché dura il Risveglio, sopra il nome o dietro le spalle (non copre chi gioca).
static func emblema(chi: Node3D, cls: String, durata: float) -> void:
	var n := Node3D.new()
	if cls == "mietitore":
		# la luna rossa, grande, dietro la testa
		n.position = Vector3(0, 2.55, 0)
		var luna := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.05
		s.height = 2.1
		s.radial_segments = 36
		s.rings = 18
		luna.mesh = s
		var m := ShaderMaterial.new()
		m.shader = preload("res://shader/luna_rossa.gdshader")
		luna.material_override = m
		luna.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var guarda := DietroLaTesta.new()
		guarda.add_child(luna)
		n.add_child(guarda)
		m.set_shader_parameter("c_e", 0.0)
		var t := n.create_tween()
		t.tween_method(func(v: float) -> void: m.set_shader_parameter("c_e", v), 0.0, 1.0, 0.5)
		t.tween_interval(maxf(0.1, durata - 0.9))
		t.tween_method(func(v: float) -> void: m.set_shader_parameter("c_e", v), 1.0, 0.0, 0.5)
		t.tween_callback(n.queue_free)
	else:
		# l'orologio dei morti: dodici teschi in cerchio sopra la testa, e due costole per lancette
		n.position = Vector3(0, Tecniche.SOPRA + 0.35, 0)
		var m := osso_vivo(VERDE, 3.2)
		var quadrante := Tecniche.VersoVisuale.new()
		n.add_child(quadrante)
		for i in range(12):
			var a := TAU * i / 12.0
			pezzo(quadrante, "teschio_rado", m, Transform3D(Basis.IDENTITY, Vector3(sin(a), cos(a), 0) * 0.86), Vector3.ONE * (1.05 if i % 3 == 0 else 0.72)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for k in range(2):
			var perno := Node3D.new()
			quadrante.add_child(perno)
			pezzo(perno, "costola", m, Transform3D(Basis(SU, PI * 0.5), Vector3(0, 0, 0.05 * k)), Vector3(0.5, 0.66 if k == 0 else 0.46, 0.4)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			perno.create_tween().tween_property(perno, "rotation:z", -TAU * (3.0 if k == 0 else 0.5), durata)
		n.scale = Vector3.ONE * 0.05
		n.create_tween().tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		si_disfa(n, m, maxf(0.2, durata - 0.4), 0.5)
	chi.add_child(n)


## Sta sempre dalla parte opposta della visuale: chi gioca la vede dietro il personaggio.
class DietroLaTesta:
	extends Node3D
	func _process(_dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		var su := get_parent() as Node3D
		if cam == null or su == null:
			return
		var via := su.global_position - cam.global_position
		via.y = 0.0
		global_position = su.global_position + via.normalized() * 1.5
		look_at(cam.global_position, Vector3.UP)


# ====================================================================== auree
static func aura(quale: String, c1: Color, radice: Node3D) -> void:
	if quale == "corvi":
		# cinque corvi che gli volano attorno, a quote diverse: il giro lo fa lo shader dello stormo
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = Corvi.forma("volo")
		mm.instance_count = 5
		for i in range(5):
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * [0.62, 0.5, 0.56, 0.46, 0.6][i]), Vector3(0, [1.0, 1.9, 1.45, 2.5, 0.7][i], 0)))
			mm.set_instance_custom_data(i, Color(i / 5.0, [1.35, 1.6, 1.25, 1.1, 1.7][i], [1.9, -1.6, 2.2, -2.0, 1.7][i], 0.10))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Corvi._materiale(Corvi.PENNE, 11.0, 0.7, false)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 4.0
		radice.add_child(mi)
		var piume := Equip.particelle(radice, 8, 0.12, 2.2, Color(0.06, 0.05, 0.07), Color(0.2, 0.02, 0.03), 0.9)
		piume.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		piume.emission_ring_axis = Vector3.UP
		piume.emission_ring_radius = 1.3
		piume.emission_ring_inner_radius = 0.6
		piume.emission_ring_height = 0.6
		piume.position.y = 2.0
		piume.gravity = Vector3(0, -0.7, 0)
	else:
		# le anime raccolte: quattro teschi di fumo che gli girano attorno e guardano dove vanno
		for k in range(2):
			var o := Tecniche.Orbita.new()
			o.position.y = 1.0 if k == 0 else 1.95
			o.giri = 1.1 if k == 0 else -0.8
			o.onda = 0.14
			radice.add_child(o)
			var m := osso_vivo(c1, 3.0, 0.7)
			for i in range(2):
				var a := TAU * i / 2.0 + k * 0.8
				var avanti := Vector3(cos(a), 0, -sin(a)) * (1.0 if k == 0 else -1.0)
				var perno := Node3D.new()
				perno.transform = Transform3D(Basis(SU.cross(avanti).normalized(), SU, avanti), Vector3(sin(a), 0, cos(a)) * (1.15 if k == 0 else 0.95))
				o.add_child(perno)
				pezzo(perno, "teschio_rado", m, Transform3D.IDENTITY, Vector3.ONE * 1.25).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				var coda := Node3D.new()
				coda.rotation.x = PI * 0.5
				perno.add_child(coda)
				Tecniche.coda_luce(coda, c1, c1.lightened(0.4), 1.1, 0.26, 0.0, 0.55)


# ====================================================================== Supreme
## La Grande Messe: oltre i nemici si alza un'altra figura uguale a chi l'ha chiamata, alta come una torre e fatta di sangue, e fa le stesse tre falciate.
static func grande_messe(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var sk: Dictionary = c.sk
	var R := float(sk.get("radius", 9.0))
	var ondate := int(sk.get("waves", 3))
	var passo := float(sk.get("waveGap", 0.55))
	var alto := 3.7
	var modello := {"cls": "mietitore", "sx": "m", "kd": da.info.get("kd", "fenice")}
	for v in [["b", "armatura_nubi"], ["h", "elmo_drago"], ["w", "falce_eclissi"]]:
		modello[v[0]] = v[1]
	var f := Entita.figura_giocatore(modello)
	var perno := Node3D.new()
	fx.add_child(perno)
	# sta in fondo, oltre i nemici, e guarda verso chi l'ha chiamata: alle spalle coprirebbe la visuale di chi gioca
	var avanti := Vector3(sin(da.r), 0, cos(da.r))
	var posto := Dati.suolo(qui.x + avanti.x * R * 0.95, qui.z + avanti.z * R * 0.95)
	perno.global_position = posto - SU * 1.2
	perno.rotation.y = da.r + PI
	perno.add_child(f)
	f.scale = Vector3.ONE * alto
	var corpo := ShaderMaterial.new()
	corpo.shader = Copia.SH
	corpo.set_shader_parameter("colore", Color(0.55, 0.02, 0.02))
	corpo.set_shader_parameter("orlo", Color(1.0, 0.28, 0.12))
	corpo.set_shader_parameter("scura", 0.55)
	corpo.set_shader_parameter("forza", 1.2)
	var fondo := ShaderMaterial.new()
	fondo.shader = Copia.SH_FONDO
	fondo.render_priority = -1
	fondo.next_pass = corpo
	for mi: MeshInstance3D in f.find_children("*", "MeshInstance3D", true, false):
		if mi.visible:
			mi.material_override = fondo
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vita := func(v: float) -> void:
		for m: ShaderMaterial in [corpo, fondo]:
			m.set_shader_parameter("fase", v)
	vita.call(0.0)
	fx._dopo(0.02, func() -> void:
		if is_instance_valid(f):
			f.tecnica("grande_messe", true))
	var dura := ondate * passo + 0.75
	var t := perno.create_tween()
	t.tween_property(perno, "global_position", perno.global_position + SU * 1.2, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_method(vita, 0.0, 0.30, 0.3)
	t.tween_interval(maxf(0.1, dura - 0.3))
	t.tween_method(vita, 0.30, 1.0, 0.45)
	t.tween_callback(perno.queue_free)
	corvi_scoppiano(fx, posto + Vector3(0, 5.0, 0), 16, SU * 0.4, 1.1)
	fx.lampo(qui + Vector3(0, 4, 0), SANGUE, 6.0, 18.0, dura)
	fx.fumo(posto + Vector3(0, 1.0, 0), Color(0.10, 0.01, 0.015), 26, 2.6, 1.6, 3.4, 1.6)
	fx.lastre(posto, 2.6, 10, 1.8, 1.4, SANGUE)
	for i in range(ondate):
		fx._dopo(0.02 + i * passo, func() -> void:
			if not is_inside(fx):
				return
			taglio(fx, qui + Vector3(0, 1.6 + 0.4 * i, 0), da.r + (0.0 if i != 1 else PI), R * 1.02, 4.8, 0.48, 0.05 * (i - 1))
			fx.taglio(qui + Vector3(0, 3.4, 0), da.r, SANGUE, R * 0.8, 4.0, 0.42, 0.16 * (1 - i), 0.1)
			fx.polvere(qui, R * 0.7, 26)
			fx.lastre(qui, R * 0.55, 10, 1.4, 0.9, SANGUE)
			fx.scuoti(0.85 if i < ondate - 1 else 1.2)
			for q: Entita in TecnicheDestriero._nemici(fx, da, qui, R, 8):
				schizzo(fx, q.petto(), SU, 18, 8.0)
				raccoglie(fx, q.petto(), da))


static func is_inside(n: Node) -> bool:
	return is_instance_valid(n) and n.is_inside_tree()


## Il Signore delle Ossa: uno scheletro alto trenta metri che esce da terra fino alla cintola davanti al bersaglio e cala i pugni, uno per ondata.
class Gigante:
	extends Node3D
	const SCALA := 11.0
	var ondate := 5
	var passo := 0.45
	var primo := 0.10
	var raggio := 8.0
	var fx: Effetti
	var _t := 0.0
	var _m: ShaderMaterial
	var _busto := Node3D.new()
	var _testa := Node3D.new()
	var _omero: Array = []
	var _avam: Array = []
	var _mano: Array = []
	var _battuti := 0

	func _ready() -> void:
		_m = TecnicheMorte.osso_vivo(TecnicheMorte.VERDE, 4.5)
		add_child(_busto)
		TecnicheMorte.pezzo(_busto, "gabbia", _m, Transform3D.IDENTITY, Vector3.ONE * SCALA)
		_busto.add_child(_testa)
		_testa.position = Vector3(0, 0.40, 0.02) * SCALA
		TecnicheMorte.pezzo(_testa, "teschio_urlo", _m, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.ZERO), Vector3.ONE * SCALA * 1.35)
		var l := OmniLight3D.new()
		l.light_color = TecnicheMorte.VERDE
		l.light_energy = 3.0
		l.omni_range = 16.0
		l.position = Vector3(0, 0.0, 0.5)
		_testa.add_child(l)
		for s in range(2):
			for q: Array in [[_omero, "osso", 2.3], [_avam, "osso", 1.9], [_mano, "mano", 1.35]]:
				var n := Node3D.new()
				add_child(n)
				TecnicheMorte.pezzo(n, q[1], _m, Transform3D.IDENTITY, Vector3(q[2], 1.0, q[2]) * (SCALA * 0.62 if q[1] == "osso" else SCALA * 1.7) if q[1] == "osso" else Vector3(-1.0 if s == 1 else 1.0, 1.0, 1.0) * SCALA * 1.75)
				if q[1] == "osso":
					(n.get_child(0) as Node3D).scale = Vector3(SCALA * 0.55, 1.0, SCALA * 0.55)
				q[0].append(n)

	## Dove sta il pugno s al tempo t: si alza, aspetta, cala a terra nell'istante dell'ondata.
	func _pugno(s: int, t: float) -> Vector3:
		var lato := 1.0 if s == 0 else -1.0
		var riposo := Vector3(lato * 3.6, 4.6, 3.2)
		var su := Vector3(lato * 2.6, 9.4, 2.4)
		var giu := Vector3(lato * 1.5, 0.5, 6.0)
		var dove := riposo
		for i in range(ondate):
			var tutti := i == ondate - 1
			if i % 2 != s and not tutti:
				continue
			var q := primo + i * passo
			if t < q - 0.34:
				break
			if t < q - 0.10:
				dove = riposo.lerp(su, smoothstep(q - 0.34, q - 0.10, t))
			elif t < q:
				dove = su.lerp(giu, pow((t - q + 0.10) / 0.10, 2.0))
			else:
				dove = giu.lerp(riposo, smoothstep(q + 0.22, q + 0.55, t))
		return dove

	func _process(dt: float) -> void:
		_t += dt
		var fine := primo + ondate * passo + 0.55
		if _t > fine + 0.9:
			queue_free()
			return
		var esce := 1.0 - pow(1.0 - clampf((_t + 0.05) / 0.34, 0.0, 1.0), 3.0)
		var torna := smoothstep(fine, fine + 0.8, _t)
		_m.set_shader_parameter("vita", 1.0 - torna * 0.9)
		var y := lerpf(-9.0, 3.0, esce) - torna * 9.0
		var dondola := Vector3(sin(_t * 5.0) * 0.12, 0, 0)
		_busto.position = Vector3(0, y, 0) + dondola
		_busto.rotation = Vector3(0.28 + 0.10 * sin(_t * 7.0), 0.10 * sin(_t * 3.0), 0)
		_testa.rotation = Vector3(-0.10 + 0.12 * sin(_t * 6.0), 0.16 * sin(_t * 2.2), 0.05 * sin(_t * 4.0))
		for s in range(2):
			var lato := 1.0 if s == 0 else -1.0
			var spalla := _busto.transform * (Vector3(lato * 0.185, 0.205, 0.0) * SCALA)
			var mano := _pugno(s, _t) + Vector3(0, minf(y - 3.0, 0.0), 0)
			var a := 3.7
			var b := 3.9
			var d := mano - spalla
			var l := clampf(d.length(), 0.5, a + b - 0.05)
			var v := d.normalized()
			mano = spalla + v * l
			var h := (a * a - b * b + l * l) / (2.0 * l)
			var alt := sqrt(maxf(0.0, a * a - h * h))
			var fuori := (Vector3(lato * 1.0, 0.35, -0.5) - v * Vector3(lato * 1.0, 0.35, -0.5).dot(v)).normalized()
			var gomito := spalla + v * h + fuori * alt
			_tendi(_omero[s], spalla, gomito)
			_tendi(_avam[s], gomito, mano)
			var giu := (mano - gomito).normalized()
			var palmo := (Vector3(0, -0.4, 1.0) - giu * Vector3(0, -0.4, 1.0).dot(giu)).normalized()
			(_mano[s] as Node3D).transform = Transform3D(Basis(giu.cross(palmo), giu, palmo), mano - giu * 0.3)
		while _battuti < ondate and _t >= primo + _battuti * passo:
			var s := _battuti % 2
			var tutti := _battuti == ondate - 1
			for k in range(2):
				if k == s or tutti:
					var p := to_global(Vector3(1.5 if k == 0 else -1.5, 0.0, 6.0))
					_batte(Dati.suolo(p.x, p.z), 1.5 if tutti else 1.0)
			_battuti += 1

	func _tendi(n: Node3D, da: Vector3, a: Vector3) -> void:
		var v := a - da
		var b := Tecniche.base(-v, Vector3.FORWARD)
		n.transform = Transform3D(b * Basis.from_scale(Vector3(1, v.length(), 1)), da)

	func _batte(p: Vector3, k: float) -> void:
		fx.lastre(p, 3.0 * k, 14, 2.2 * k, 1.1, TecnicheMorte.VERDE)
		fx.schegge(p + Vector3(0, 0.4, 0), 14, 9.0)
		fx.schianto_polvere(p, 3.2 * k)
		fx.fiamme(p, TecnicheMorte.VERDE, 24, 1.8 * k, 3.4 * k, 0.7)
		Tecniche.onda(fx, p + Vector3(0, 0.4, 0), Vector3.UP, TecnicheMorte.VERDE, Color(0.9, 1.0, 0.7), 0.8, raggio * 0.75 * k, 0.45, 0.05)
		TecnicheMorte.briciole(fx, p + Vector3(0, 0.8, 0), 5, 7.0)
		fx.scuoti(0.9 * k)


static func signore_ossa(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var la: Vector3 = c.la
	var dir := Tecniche._dir(c)
	var g := Gigante.new()
	g.fx = fx
	g.ondate = int(sk.get("waves", 5))
	g.passo = float(sk.get("waveGap", 0.45))
	g.primo = 0.27
	g.raggio = float(c.raggio)
	fx.add_child(g)
	# sta oltre il bersaglio e guarda verso chi l'ha chiamato: chi gioca lo vede in faccia
	g.global_position = Dati.suolo(la.x + dir.x * 6.0, la.z + dir.z * 6.0)
	g.rotation.y = atan2(-dir.x, -dir.z)
	fx.crepe(g.global_position, VERDE, 7.0, 2.6)
	fx.lastre(g.global_position, 5.0, 20, 3.2, 2.0, VERDE)
	fx.schianto_polvere(g.global_position, 6.0)
	fx.lampo(la + Vector3(0, 4, 0), VERDE, 6.0, 22.0, g.ondate * g.passo + 0.8)
	fx.scuoti(1.0)
