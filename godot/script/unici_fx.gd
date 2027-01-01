class_name UniciFx
extends RefCounted
## I poteri dei pezzi unici, da vedere (messaggio `unico`; regole in server/unici.js). Ognuno è fatto con la cosa che è: la tenda del palco che crolla, la campana che suona,
## la tavoletta col nome, la faccia che vola via da chi è caduto. Figure in unici.gd.

const SU := Vector3.UP
const TINTA := Color(1.0, 0.30, 0.16)


## m: il messaggio; s chi porta il pezzo, d il nemico (possono mancare).
static func potere(fx: Effetti, m: Dictionary, s: Entita, d: Entita) -> void:
	var dove := Dati.suolo(float(m.x), float(m.z)) if m.has("x") else (d.global_position if d != null else (s.global_position if s != null else Vector3.ZERO))
	match String(m.get("u", "")):
		"prestito": _prestito(fx, s, dove, int(m.get("n", 1)), float(m.get("ms", 14000)))
		"due_facce": _due_facce(fx, s, d, String(m.get("a", "riso")) == "riso")
		"sipario": _sipario(fx, dove, float(m.get("m", 5.0)))
		"rintocco": _rintocco(fx, s, dove, float(m.get("m", 6.0)))
		"campana_muta": _campana(fx, s, dove, float(m.get("m", 6.0)))
		"pennello": _scrive(fx, d, float(m.get("ms", 9000)))
		"schizzo": _schizzo(fx, dove, float(m.get("m", 5.0)))
		"registro": _registro(fx, s)
		"mai_scritto": _cancellato(fx, s, dove)


## La stessa cosa per tanti usi: un nodo che vive `durata` secondi sotto gli effetti.
static func _nodo(fx: Effetti, dove: Vector3, durata: float) -> Node3D:
	var n := Node3D.new()
	fx.add_child(n)
	n.global_position = dove
	n.create_tween().tween_callback(n.queue_free).set_delay(durata)
	return n


# ------------------------------------------------------------------ Omote
## La faccia si stacca da chi è caduto, gira su sé stessa e va a mettersi dietro le spalle di chi l'ha ucciso.
static func _prestito(fx: Effetti, s: Entita, da: Vector3, n: int, ms: float) -> void:
	if not Tecniche._vivo(s):
		return
	var volo := _nodo(fx, da + SU * 1.4, 1.0)
	Unici.facce(volo, "spettro", [Unici._t(Vector3.ZERO, 0.80)], 1.0, true)
	fx.fumo(da + SU * 1.3, Color(0.10, 0.03, 0.03), 8, 0.4, 0.7, 0.8, 0.5)
	var chi := s
	var parte := volo.global_position
	var t := volo.create_tween()
	var suo: WeakRef = weakref(chi)          # (può sparire durante il volo: una funzione che tiene il nodo si lamenterebbe a ogni fotogramma)
	t.tween_method(func(k: float) -> void:
		var lui := suo.get_ref() as Entita
		if not Tecniche._vivo(lui):
			return
		var la := lui.global_position + SU * 2.3
		volo.global_position = parte.lerp(la, k) + SU * sin(k * PI) * 1.3
		volo.rotation = Vector3(0.0, k * TAU * 1.5, sin(k * 9.0) * 0.3)
		volo.scale = Vector3.ONE * lerpf(1.0, 0.45, k), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_callback(func() -> void:
		var lui := suo.get_ref() as Entita
		volo.queue_free()
		Facce.di_quante(lui, n, ms)
		if Tecniche._vivo(lui):
			fx.scintille(lui.global_position + SU * 2.2, TINTA, 8, 3.0, 0.3, -6.0, 0.10))


## Il colpo critico mostra una delle due facce: quella che ride a chi colpisce, quella che piange al nemico.
static func _due_facce(fx: Effetti, s: Entita, d: Entita, ride: bool) -> void:
	var chi := s if ride else d
	if not Tecniche._vivo(chi):
		return
	var alto := chi.alta() + 0.55 if not ride else 2.75
	var n := _nodo(fx, chi.global_position + SU * alto, 0.95)
	var cam := chi.get_viewport().get_camera_3d()
	if cam != null:
		var v := cam.global_position - n.global_position
		n.rotation.y = atan2(v.x, v.z)
	Unici.facce(n, "okina" if ride else "spettro", [Unici._t(Vector3.ZERO, 0.85 if ride else 0.95)], 1.0, true)
	n.scale = Vector3.ONE * 0.05
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3.ONE, 0.13).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if ride:
		for i in range(3):                                  # sobbalza, come chi ride
			t.tween_property(n, "position:y", n.position.y + 0.10, 0.07)
			t.tween_property(n, "position:y", n.position.y, 0.07)
		fx.petali(chi.petto(), Color(1.0, 0.80, 0.35), 12, 0.6, 0.8, 1.6, Vector2(0.10, 0.14), true)
	else:
		t.tween_property(n, "position:y", n.position.y - 0.22, 0.50).set_trans(Tween.TRANS_SINE)
		for k in range(4):
			fx._dopo(0.12 + 0.12 * k, fx.gocce.bind(chi.global_position + SU * (alto - 0.25), Color(0.75, 0.02, 0.03), 5))
	t.tween_property(n, "scale", Vector3(0.05, 1.1, 0.05), 0.16).set_ease(Tween.EASE_IN)


## Il sipario: la tenda tonda cade dall'alto attorno a chi è preso, tocca terra e si affloscia.
static func _sipario(fx: Effetti, dove: Vector3, raggio: float) -> void:
	var r := raggio * 0.46                                # attorno al bersaglio e basta: più larga passava davanti a chi gioca
	var n := _nodo(fx, dove, 1.5)
	var tenda := Unici.pezzo("tenda_giro", Unici.seta("sipario_giro", Color(0.42, 0.016, 0.013), Color(0.16, 0.007, 0.009), Vector2(48, 9), Vector2(24.0, 3.4), 0.05), n)
	tenda.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var alta := 2.7
	tenda.scale = Vector3(r * 0.45, alta, r * 0.45)
	tenda.position = SU * (alta + 5.5)
	# il cerchio che la regge, d'ottone: cade con lei
	var cerchio: MeshInstance3D = Unici._F().anello(1.0, 0.030, Unici._F().acciaio(Unici.OTTONE, 0.4), n, SU * (alta + 5.5), Vector3.ZERO, 48)
	cerchio.scale = Vector3(r * 0.45, 2.0, r * 0.45)
	var t := n.create_tween()
	t.tween_property(tenda, "position", SU * (alta + 0.05), 0.20).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(tenda, "scale", Vector3(r, alta, r), 0.20)
	t.parallel().tween_property(cerchio, "position", SU * (alta + 0.05), 0.20).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(cerchio, "scale", Vector3(r, 2.0, r), 0.20)
	t.tween_callback(func() -> void:
		fx.schianto_polvere(dove, raggio * 0.9)
		fx.scuoti(0.35)
		fx.lampo(dove + SU * 1.6, TINTA, 3.0, raggio * 2.0, 0.25))
	t.tween_interval(0.16)
	# crolla: il cerchio per primo, la stoffa dietro
	t.tween_property(cerchio, "position", SU * 0.06, 0.30).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(tenda, "position", SU * 0.30, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(tenda, "scale", Vector3(r * 1.10, 0.26, r * 1.10), 0.34).set_ease(Tween.EASE_IN)
	t.tween_callback(fx.polvere.bind(dove, raggio, 14))
	t.tween_interval(0.25)
	t.tween_property(tenda, "position", SU * -0.25, 0.30)
	t.parallel().tween_property(cerchio, "position", SU * -0.25, 0.30)


# ------------------------------------------------------------------ Kotoba
## Una campana di tempio appesa a niente, sopra la testa: dondola una volta e il suono si allarga in onde.
static func _suona(fx: Effetti, alto: Vector3, misura: float, dove: Vector3, raggio: float, tinta: Color) -> void:
	var n := _nodo(fx, alto + SU * misura, 1.25)
	var b := Node3D.new()
	n.add_child(b)
	var k := misura / 14.7
	Unici.pezzo("kotoba_campana", Unici._bronzo(), b, SU * -misura, Vector3.ZERO, Vector3.ONE * k)
	Unici.pezzo("corda_sacra", Unici._paglia(), b, SU * -misura, Vector3.ZERO, Vector3.ONE * k)
	n.scale = Vector3.ONE * 0.05
	var t := n.create_tween()
	t.tween_property(n, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var d := b.create_tween()
	b.rotation.z = -0.35
	for a: float in [0.42, -0.30, 0.18, -0.08]:
		d.tween_property(b, "rotation:z", a, 0.20).set_trans(Tween.TRANS_SINE)
	t.tween_interval(0.70)
	t.tween_property(n, "scale", Vector3(0.05, 1.3, 0.05), 0.18).set_ease(Tween.EASE_IN)
	for i in range(3):
		fx._dopo(0.12 + 0.13 * i, func() -> void:
			Tecniche.onda(fx, dove + SU * (0.5 + 0.35 * i), SU, tinta, Color(1.0, 0.86, 0.55), 0.6, raggio * (1.0 - 0.14 * i), 0.42, 0.055)
			if i == 0:
				fx.polvere(dove, raggio * 0.8, 12)
				fx.lampo(alto, tinta, 3.5, raggio * 1.8, 0.3)
				fx.scuoti(0.4))


static func _rintocco(fx: Effetti, s: Entita, dove: Vector3, raggio: float) -> void:
	_suona(fx, dove + SU * (2.9 if s != null else 2.2), 1.5, dove, raggio, Unici.BRACE)
	fx._dopo(0.12, fx.lastre.bind(dove, raggio * 0.72, 11, 0.95, 0.35, Unici.BRACE))


static func _campana(fx: Effetti, s: Entita, dove: Vector3, raggio: float) -> void:
	_suona(fx, dove + SU * 2.7, 1.1, dove, raggio, Color(0.46, 0.66, 0.52))
	if Tecniche._vivo(s):
		fx.scintille(s.petto(), Color(1.0, 0.80, 0.45), 16, 5.0, 0.4, -6.0, 0.12)


# ------------------------------------------------------------------ Nanashi
## Il nome scritto: una tavoletta da tomba col nome che arde, sopra la testa del nemico finché dura.
static func _scrive(fx: Effetti, d: Entita, ms: float) -> void:
	if not Tecniche._vivo(d):
		return
	Scritto.su(d, ms)
	var p := d.global_position + SU * (d.alta() + 0.5)
	fx.fumo(p, Color(0.012, 0.018, 0.014), 7, 0.35, 0.6, 0.55, 0.2)
	fx.scintille(p, Unici.INCHIOSTRO, 10, 3.0, 0.35, -5.0, 0.10)
	fx.gocce(p, Color(0.015, 0.03, 0.02), 10)


## È caduto mentre era scritto: la tavoletta si spezza e l'inchiostro schizza tutt'attorno.
static func _schizzo(fx: Effetti, dove: Vector3, raggio: float) -> void:
	var p := dove + SU * 0.8
	var nero := Color(0.012, 0.022, 0.016)
	fx.fumo(p, nero, 14, 0.6, 0.8, 1.3, 0.3)
	for i in range(10):
		var a := TAU * i / 10.0 + randf() * 0.4
		var via := Vector3(sin(a), 0, cos(a))
		var g := _nodo(fx, p, 0.7)
		var mi := MeshInstance3D.new()
		var sf := SphereMesh.new()
		sf.radius = 0.11 + 0.08 * randf()
		sf.height = sf.radius * 3.4
		sf.radial_segments = 8
		sf.rings = 5
		mi.mesh = sf
		mi.material_override = Unici._esa("setole", "esa_materia", {"tipo": 7, "quadro": 0.02, "colore": Color(0.030, 0.032, 0.030), "colore_b": Color(0.010, 0.012, 0.011), "bordo_col": Unici.INCHIOSTRO, "bordo": 0.55, "misura": 3.0, "grana": 1.0, "chiaro": 0.05})
		mi.basis = Basis(Quaternion(SU, via))
		g.add_child(mi)
		var fin := raggio * randf_range(0.45, 0.85)
		var t := g.create_tween()
		t.tween_method(func(k: float) -> void:
			g.global_position = p + via * fin * k + SU * (sin(k * PI) * 0.9 - 0.8 * k), 0.0, 1.0, 0.34)
		t.tween_callback(g.queue_free)
	fx.gocce(p, nero, 24)
	Tecniche.onda(fx, p, SU, Unici.INCHIOSTRO, nero, 0.4, raggio * 0.8, 0.35, 0.05)


## Il registro si chiude: la carta si srotola tutta attorno a chi lo tiene, gira una volta e si riavvolge.
static func _registro(fx: Effetti, s: Entita) -> void:
	if not Tecniche._vivo(s):
		return
	var n := Node3D.new()
	s.add_child(n)
	n.position = SU * 0.1
	var mi := MeshInstance3D.new()
	mi.mesh = Unici._nastro(2.05)
	mi.material_override = Unici._esa("rotolo", "esa_rotolo", {"acceso": Unici.INCHIOSTRO, "forza": 1.6, "largo": 2.0, "corre": 0.8, "colore": Color(0.62, 0.53, 0.36), "quadro": 0.09})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)
	var k := 1.0 / Unici.CARTA
	mi.scale = Vector3(k, k, k)
	var t := n.create_tween()
	t.tween_property(mi, "scale", Vector3(k * 6.0, k * 1.9, k * 6.0), 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_property(mi, "position", SU * -1.6, 0.24)
	t.tween_interval(0.35)
	t.tween_property(mi, "scale", Vector3(k * 0.6, k * 1.4, k * 0.6), 0.22).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)
	n.create_tween().tween_property(n, "rotation:y", TAU * 1.25, 0.85)
	fx.scintille(s.petto(), Unici.INCHIOSTRO, 12, 4.0, 0.4, -3.0, 0.11)


## Il suo nome non c'è: la tavoletta gli si para davanti, si spezza in due al posto suo, e l'inchiostro lo nasconde.
static func _cancellato(fx: Effetti, s: Entita, dove: Vector3) -> void:
	var nero := Color(0.010, 0.016, 0.012)
	fx.fumo(dove + SU * 1.0, nero, 26, 1.2, 1.8, 1.9, 0.5)
	fx.fumo(dove + SU * 0.3, nero, 18, 2.2, 1.6, 1.5, 0.2)
	Tecniche.onda(fx, dove + SU * 1.0, SU, Unici.INCHIOSTRO, nero, 0.5, 4.2, 0.5, 0.06)
	fx.lampo(dove + SU * 1.5, Unici.INCHIOSTRO, 4.0, 9.0, 0.4)
	var n := _nodo(fx, dove + SU * 3.1, 1.5)
	var cam := fx.get_viewport().get_camera_3d()
	if cam != null:
		var v := cam.global_position - n.global_position
		n.rotation.y = atan2(v.x, v.z)
	# due metà della stessa tavoletta, tagliate per il lungo
	for lato: float in [-1.0, 1.0]:
		var h := Node3D.new()
		n.add_child(h)
		var mm := Unici.tavolette(h, [Transform3D(Basis.from_scale(Vector3(1.35, 2.1, 3.0)), Vector3(lato * 0.18, 0, 0))], 0, 6.0)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var t := h.create_tween()
		t.tween_property(h, "position", Vector3(0, 0, 0.6), 0.10).from(Vector3(0, 1.4, 0.6)).set_ease(Tween.EASE_IN)
		t.tween_interval(0.12)
		t.tween_property(h, "position", Vector3(lato * 1.5, -1.9, 0.9), 0.62).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(h, "rotation", Vector3(0.6, 0.0, -lato * 1.9), 0.62)
	fx._dopo(0.22, fx.scintille.bind(dove + SU * 2.2, Unici.INCHIOSTRO, 24, 7.0, 0.5, -9.0, 0.14))
	fx._dopo(0.22, fx.scuoti.bind(0.5))
	if Tecniche._vivo(s):
		Copia.lascia(fx, s, Unici.INCHIOSTRO, Color(0.49, 0.66, 0.54), {"durata": 0.8})


# ------------------------------------------------------------------ quello che resta addosso
## Le facce prese in prestito: stanno in arco dietro le spalle, una per uccisione, e guardano chi gli sta dietro. Non coprono la schiena: la incorniciano.
class Facce:
	extends Node3D
	const NOME := "facce_prestito"
	var _loro: Array[Node3D] = []
	var _t := 0.0
	var _fine := 0

	static func di_quante(e: Entita, n: int, ms: float) -> void:
		if not Tecniche._vivo(e):
			return
		var f := e.get_node_or_null(NOME) as Facce
		if f == null:
			if n <= 0:
				return
			f = Facce.new()
			f.name = NOME
			e.add_child(f)
		f._fine = Gesti.ora() + int(ms)
		f._metti(n)

	func _metti(n: int) -> void:
		while _loro.size() < n:
			var i := _loro.size()
			var q := Node3D.new()
			add_child(q)
			Unici.facce(q, "spettro", [Unici._t(Vector3.ZERO, 0.32)], 0.85 + 0.05 * i, true)
			q.set_meta("nata", _t)
			_loro.append(q)

	func _process(dt: float) -> void:
		_t += dt
		var resta := float(_fine - Gesti.ora()) / 1000.0
		if resta <= 0.0 or (get_parent() as Entita).morto:
			queue_free()
			return
		var n := _loro.size()
		for i in range(n):
			var a := (i - (n - 1) / 2.0) * 0.52
			var q := _loro[i]
			var esce := 1.0 - pow(1.0 - clampf((_t - float(q.get_meta("nata"))) / 0.4, 0.0, 1.0), 3.0)
			q.position = Vector3(sin(a) * 0.98, 1.72 + cos(a) * 0.98 + 0.04 * sin(_t * 1.7 + i * 1.9), -0.42)
			q.rotation = Vector3(0.10, PI + 0.18 * sin(_t * 0.9 + i * 2.3), a * 0.8)
			q.scale = Vector3.ONE * esce * clampf(resta / 0.6, 0.0, 1.0)


## La tavoletta sopra la testa di chi è scritto.
class Scritto:
	extends Node3D
	const NOME := "nome_scritto"
	var _t := 0.0
	var _fine := 0

	static func su(e: Entita, ms: float) -> void:
		var v := e.get_node_or_null(NOME) as Scritto
		if v == null:
			v = Scritto.new()
			v.name = NOME
			e.add_child(v)
			v.position = SU * (e.alta() + 1.55)
			Unici.tavolette(v, [Transform3D(Basis.from_scale(Vector3(1.75, 1.15, 1.8)), Vector3.ZERO)], 0, 6.0)
			var l := OmniLight3D.new()
			l.light_color = Unici.INCHIOSTRO
			l.light_energy = 1.6
			l.omni_range = 3.0
			l.position = Vector3(0, -0.5, 0.5)
			v.add_child(l)
		v._fine = Gesti.ora() + int(ms)

	func _process(dt: float) -> void:
		_t += dt
		var resta := float(_fine - Gesti.ora()) / 1000.0
		var e := get_parent() as Entita
		if resta <= 0.0 or e == null or e.morto:
			queue_free()
			return
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			var v := cam.global_position - global_position
			global_rotation = Vector3(0, atan2(v.x, v.z), 0.06 * sin(_t * 2.2))
		scale = Vector3.ONE * minf(1.0, _t / 0.12) * clampf(resta / 0.4, 0.0, 1.0)
