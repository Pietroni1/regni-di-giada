class_name ViaOssa
extends RefCounted
## Le tecniche delle due Vie del Negromante (shared/vie.js): l'Ossario, che comanda i morti, e il Trapasso, che lega le anime.
##   Ossario    Punta d'Osso · Eruzione d'Ossa · Rialzatevi (gli scheletri sono in servi.gd) · le Fauci sono in tecniche_morte.gd
##   Trapasso   Filo d'Anime (il filo che resta è in segni_via.gd) · Rete d'Anime · Trasfusione sui compagni · Ponte dei Vivi · Il Traghettatore

const Forme := preload("res://script/forme_armi.gd")
const SU := Vector3.UP
const VERDE := Color(0.50, 1.0, 0.25)
const ANIMA := Color(0.36, 1.0, 0.58)
const AVORIO := Color(0.80, 0.72, 0.55)
const REGIE := ["punta_osso", "eruzione_ossa", "evoca_servi", "filo_anime", "rete_anime"]


static func tecnica(fx: Effetti, c: Dictionary) -> void:
	match String((c.sk as Dictionary).id):
		"punta_osso": _punta(fx, c)
		"eruzione_ossa": _eruzione(fx, c)
		"evoca_servi": _rialzatevi(fx, c)
		"filo_anime": _filo(fx, c)
		"rete_anime": _rete(fx, c)


# ====================================================================== Ossario
## Punta d'Osso: la scheggia vola, e sopra la preda si apre una mano di morto che la indica col dito finché gli scheletri non arrivano.
static func _punta(fx: Effetti, c: Dictionary) -> void:
	TecnicheMorte._dardo(fx, c)
	if not Tecniche._vivo(c.su):
		return
	var su: Entita = c.su
	var vecchia := su.get_node_or_null("indice")
	if vecchia != null:
		vecchia.name = "indice_via"
		vecchia.queue_free()
	var m := TecnicheMorte.osso_vivo(VERDE, 3.0)
	var n := Node3D.new()
	n.name = "indice"
	su.add_child(n)
	var k := clampf(su.alta() * 2.7, 4.8, 11.0)
	var alto := su.alta() + k * 0.27 + 0.15              # il polso; le dita guardano in giù
	n.position = Vector3(0, alto + 1.2, 0)
	n.scale = Vector3.ONE * 0.05
	var cam := fx.get_viewport().get_camera_3d()
	if cam != null:                                       # il palmo verso chi guarda, sennò si vede di taglio
		var via := cam.global_position - su.global_position
		n.rotation.y = atan2(via.x, via.z) - su.global_rotation.y
	var mano := TecnicheMorte.pezzo(n, "mano", m, Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO), Vector3.ONE * k)
	mano.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx._dopo(0.22, fx.fiamme.bind(su.global_position + Vector3(0, alto, 0), VERDE, 10, 0.4, 1.0, 0.5))
	var t := n.create_tween()
	t.tween_interval(0.22)
	t.tween_property(n, "scale", Vector3.ONE, 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "position:y", alto - 0.12 * su.alta(), 0.10).set_ease(Tween.EASE_IN)
	t.tween_property(n, "position:y", alto, 0.25)
	TecnicheMorte.si_disfa(n, m, 1.5, 0.35)


## Eruzione d'Ossa: la terra si gonfia e butta fuori costole, vertebre e teschi, dal centro verso l'orlo.
static func _eruzione(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var la: Vector3 = c.la
	var R := float(c.raggio)
	fx.crepe(la, VERDE, R * 0.95, 1.5)
	fx.fiamme(la, VERDE, 24, R * 0.5, 2.8, 0.7)
	fx.lastre(la, R * 0.55, 6, 0.9, 0.7, VERDE)
	for giro in range(2):
		var quante := 5 + 3 * giro + int(g / 2.0)
		for i in range(quante):
			var a := TAU * i / quante + giro * 0.5 + randf() * 0.3
			var fuori := Vector3(cos(a), 0, sin(a))
			var r := R * (0.30 + 0.46 * giro)
			TecnicheMorte.costola_esce(fx, Dati.suolo(la.x + fuori.x * r, la.z + fuori.z * r), randf_range(1.9, 2.7) - 0.4 * giro, fuori, 0.02 * i + 0.09 * giro, 0.42, -0.25 - 0.2 * giro)
	for i in range(3 + g):                                 # quello che schizza via
		var a := randf() * TAU
		var p := la + Vector3(0, 0.4, 0)
		fx._dopo(0.05 + 0.02 * i, TecnicheMorte.osso_vola.bind(fx, p, p + Vector3(cos(a) * 1.8, randf_range(3.0, 4.6), sin(a) * 1.8), "teschio_rado" if i % 2 == 0 else "vertebra", Vector3.ONE * 1.2, 15.0))
	fx._dopo(0.10, TecnicheMorte.briciole.bind(fx, la + Vector3(0, 0.8, 0), 7, 7.0))
	fx._dopo(0.05, fx.scuoti.bind(0.4))


## Rialzatevi: chi chiama batte il bastone a terra e il richiamo si allarga; gli scheletri li fa uscire servi.gd, uno per Osso.
static func _rialzatevi(fx: Effetti, c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	Tecniche.onda(fx, qui + Vector3(0, 0.3, 0), SU, VERDE, Color(0.9, 1.0, 0.7), 0.5, 3.6, 0.45, 0.05)
	fx.crepe(qui, VERDE, 2.6, 1.5)
	fx.fiamme(qui, VERDE, 16, 1.0, 2.2, 0.6)
	fx.bagliore(c.mano, VERDE, 2.4, 0.3)
	fx.scuoti(0.3)


# ====================================================================== Trapasso
## Filo d'Anime: un'anima parte dalla mano, gira attorno al nemico e tira il nodo.
static func _filo(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var p := Tecniche._petto(c)
	var mano: Vector3 = c.mano
	fx.fiamme(mano - Vector3(0, 0.3, 0), ANIMA, 6, 0.16, 0.7, 0.3)
	var tempo := TecnicheMorte.osso_vola(fx, mano, p, "teschio_urlo", Vector3.ONE * (1.7 + 0.12 * g), 34.0, ANIMA)
	fx._dopo(tempo, func() -> void:
		fx.scintille(p, ANIMA, 14, 5.0, 0.45, -4.0, 0.13)
		fx.bagliore(p, ANIMA, 2.0, 0.2)
		for i in range(2 + int(g / 2.0)):                    # il nodo che si stringe
			Tecniche.onda(fx, p + Vector3(0, 0.45 * (i - 1), 0), SU + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5)), ANIMA, Color.WHITE, 1.7, 0.35, 0.26 + 0.05 * i, 0.03)
		if Tecniche._vivo(c.su):
			TecnicheMorte.raccoglie(fx, p, c.da, ANIMA, 1.2))


## Rete d'Anime: una rete larga, coi teschi ai nodi, cade dall'alto e si stringe su quelli che prende.
static func _rete(fx: Effetti, c: Dictionary) -> void:
	var la: Vector3 = c.la
	var R := float(c.raggio)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.30, 1.0, 0.55, 0.85)
	var rete := Node3D.new()
	fx.add_child(rete)
	rete.global_position = la + SU * 7.5
	rete.rotation.y = randf() * TAU
	const RAGGI := 10
	const GIRI := 4
	var punto := func(i: int, k: int) -> Vector3:            # più alta in mezzo: una campana che cade
		var r := R * k / float(GIRI)
		var a := TAU * i / RAGGI
		return Vector3(cos(a) * r, 1.7 * (1.0 - pow(k / float(GIRI), 2.0)), sin(a) * r)
	var tratti: Array = []
	for i in range(RAGGI):
		for k in range(1, GIRI + 1):
			tratti.append([punto.call(i, k - 1), punto.call(i, k)])
			tratti.append([punto.call(i, k), punto.call(i + 1, k)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cm := CylinderMesh.new()
	cm.top_radius = 0.032
	cm.bottom_radius = 0.032
	cm.height = 1.0
	cm.radial_segments = 5
	cm.rings = 0
	mm.mesh = cm
	mm.instance_count = tratti.size()
	for i in range(tratti.size()):
		var a: Vector3 = tratti[i][0]
		var b: Vector3 = tratti[i][1]
		mm.set_instance_transform(i, Transform3D(Tecniche.base(b - a) * Basis.from_scale(Vector3(1, a.distance_to(b), 1)), (a + b) * 0.5))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rete.add_child(mi)
	var om := TecnicheMorte.osso_vivo(ANIMA, 3.2, 0.7)
	for i in range(0, RAGGI, 2):
		TecnicheMorte.pezzo(rete, "teschio_rado", om, Transform3D(Basis(SU, -TAU * i / RAGGI + PI * 0.5), punto.call(i, GIRI)), Vector3.ONE * 2.3).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rete.scale = Vector3(0.25, 1.0, 0.25)
	var t := rete.create_tween()
	t.tween_property(rete, "scale", Vector3.ONE, 0.16).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(rete, "global_position", la + SU * 0.3, 0.27).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(rete, "scale", Vector3(0.62, 0.7, 0.62), 0.22).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(m, "albedo_color:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	TecnicheMorte.si_disfa(rete, om, 0.45, 0.25)
	fx._dopo(0.27, func() -> void:
		Tecniche.onda(fx, la + Vector3(0, 0.4, 0), SU, ANIMA, Color(0.9, 1.0, 0.8), 0.6, R, 0.45, 0.05)
		fx.fiamme(la, ANIMA, 26, R * 0.6, 2.2, 0.6)
		fx.scuoti(0.3))


## Chi guarisce insieme al bersaglio della Trasfusione, dagli id del server.
static func curati(fx: Effetti, c: Dictionary) -> Array:
	var out: Array = []
	var g := fx.get_parent()
	if g == null or not "ents" in g:
		return out
	for id in (c.m as Dictionary).get("a", []):
		var q: Variant = (g.get("ents") as Dictionary).get(int(id))
		if q is Entita and Tecniche._vivo(q) and q != c.su:
			out.append(q)
	return out


# ====================================================================== Ponte dei Vivi
## Un ponte ad arco sopra la testa: assi di luce, due corde, e sette lumi che lo attraversano da una riva all'altra.
static func emblema_ponte(chi: Node3D, durata: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(0, 2.15, 0)
	chi.add_child(n)
	var dietro := TecnicheMorte.DietroLaTesta.new()
	n.add_child(dietro)
	var m := Tecniche.mat(ANIMA, Color(0.92, 1.0, 0.94), 0.8, 1.3, 3.0, 0.5)
	var arco := func(u: float, alto := 0.0) -> Vector3:
		var a := lerpf(-1.15, 1.15, u)
		return Vector3(sin(a) * 1.55, (cos(a) - 0.40) * 1.35 + alto, 0)
	const ASSI := 15
	for i in range(ASSI + 1):
		var u := i / float(ASSI)
		var p: Vector3 = arco.call(u)
		var q: Vector3 = arco.call(minf(1.0, u + 0.02)) - arco.call(maxf(0.0, u - 0.02))
		var asse := Forme.scatola(Vector3(0.15, 0.035, 0.34), p, m, dietro)
		asse.rotation.z = atan2(q.y, q.x)
		if i % 3 == 0:
			Forme.cil(0.018, 0.018, 0.34, p + Vector3(0, 0.17, 0), m, dietro, Vector3.ZERO, 5)
		if i < ASSI:                                        # la corda del parapetto
			var a: Vector3 = arco.call(u, 0.33)
			var b: Vector3 = arco.call((i + 1.0) / ASSI, 0.33)
			var c := Forme.cil(0.014, 0.014, a.distance_to(b), (a + b) * 0.5, m, dietro, Vector3.ZERO, 5)
			c.basis = Tecniche.base(b - a)
	Tecniche.vesti(dietro, m)
	var om := TecnicheMorte.osso_vivo(ANIMA, 3.4, 0.5)
	for i in range(4):
		var s := TecnicheMorte.pezzo(dietro, "teschio_rado", om, Transform3D.IDENTITY, Vector3.ONE * 0.95)
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var giro := s.create_tween().set_loops(maxi(1, int(durata / 3.2) + 1))
		giro.tween_method(func(k: float) -> void:
			var u := fposmod(k + i * 0.25, 1.0)
			s.position = arco.call(u, 0.20 + 0.03 * absf(sin(u * 40.0)))
			s.rotation = Vector3(0, PI * 0.5, 0)
			s.scale = Vector3.ONE * 0.95 * clampf(minf(u, 1.0 - u) * 9.0, 0.05, 1.0), 0.0, 1.0, 3.2)
	Tecniche.tieni(n, m, durata)


static func accendi_ponte(fx: Effetti, c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	var petto := qui + Vector3(0, 1.2, 0)
	Tecniche.onda(fx, petto, SU, ANIMA, Color.WHITE, 0.5, 5.0, 0.55, 0.04)
	fx.colonna(qui, ANIMA, 1.3, 10.0, 0.9)
	for i in range(8):
		var a := TAU * i / 8.0
		TecnicheMorte.osso_vola(fx, qui + Vector3(cos(a) * 3.4, 0.2, sin(a) * 3.4), petto + Vector3(cos(a) * 0.5, 1.6, sin(a) * 0.5), "teschio_urlo", Vector3.ONE * 1.4, 10.0, ANIMA)
	fx.fiamme(qui, ANIMA, 30, 1.2, 3.2, 0.9)


# ====================================================================== Il Traghettatore
## La barca dei morti: scafo d'ossa e di luce lungo quattordici metri, il traghettatore incappucciato a poppa col remo, la lanterna a prua. Passa di fianco
## a chi l'ha chiamata, da una parte all'altra del campo, e a ogni remata le anime si staccano dai nemici e vanno ai compagni.
class Barca:
	extends Node3D
	const LUNGA := 14.0
	const LARGA := 1.75
	var fx: Effetti
	var verso := Vector3.FORWARD
	var parte := Vector3.ZERO
	var arriva := Vector3.ZERO
	var remate := 5
	var passo := 0.6
	var _t := 0.0
	var _m: ShaderMaterial
	var _osso: ShaderMaterial
	var _corpo := Node3D.new()
	var _uomo: Personaggio
	var _remo := Node3D.new()
	var _date := 0
	var kd := "fenice"

	func _ready() -> void:
		_m = Tecniche.mat(ViaOssa.ANIMA.darkened(0.25), Color(0.80, 1.0, 0.85), 0.72, 1.15, 0.7, 0.5)
		_osso = TecnicheMorte.osso_vivo(ViaOssa.ANIMA, 3.0)
		add_child(_corpo)
		_scafo()
		# le coste: costole vere, da prua a poppa
		for i in range(9):
			var z := lerpf(-0.36, 0.36, i / 8.0) * LUNGA
			var w := _larga(z / LUNGA + 0.5)
			for s: float in [-1.0, 1.0]:
				var b := Basis(Vector3(0, 0, -s), Vector3(s * 0.55, 0.83, 0).normalized(), Vector3(-s * 0.83, 0.55, 0).normalized())
				TecnicheMorte.pezzo(_corpo, "costola", _osso, Transform3D(b, Vector3(s * w * 0.35, -0.35, z)), Vector3(1.6, 1.75, 1.6))
		# il teschio a prua, e la lanterna appesa a un'asta che si piega in avanti
		TecnicheMorte.pezzo(_corpo, "teschio_urlo", _osso, Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0, 2.35, LUNGA * 0.485)), Vector3.ONE * 4.6)
		var asta := Forme.cil(0.05, 0.07, 3.2, Vector3(0, 3.1, LUNGA * 0.36), _m, _corpo, Vector3(0.5, 0, 0), 6)
		asta.material_override = _m
		TecnicheMorte.pezzo(_corpo, "teschio_rado", TecnicheMorte.osso_vivo(Color(0.75, 1.0, 0.70), 7.0), Transform3D(Basis.IDENTITY, Vector3(0, 3.75, LUNGA * 0.47)), Vector3.ONE * 3.0)
		var l := OmniLight3D.new()
		l.light_color = Color(0.62, 1.0, 0.74)
		l.light_energy = 4.5
		l.omni_range = 17.0
		l.position = Vector3(0, 4.0, LUNGA * 0.44)
		_corpo.add_child(l)
		# il traghettatore
		_uomo = Entita.figura_giocatore({"cls": "negromante", "sx": "m", "kd": kd, "b": "armatura_nubi", "h": "elmo_drago"})
		_corpo.add_child(_uomo)
		_uomo.scale = Vector3.ONE * 1.75
		_uomo.position = Vector3(0, 0.75, -LUNGA * 0.30)
		var corpo := ShaderMaterial.new()
		corpo.shader = Copia.SH
		corpo.set_shader_parameter("colore", Color(0.10, 0.34, 0.24))
		corpo.set_shader_parameter("orlo", ViaOssa.ANIMA)
		corpo.set_shader_parameter("scura", 0.55)
		corpo.set_shader_parameter("forza", 1.2)
		corpo.set_shader_parameter("fase", 0.30)
		var fondo := ShaderMaterial.new()
		fondo.shader = Copia.SH_FONDO
		fondo.render_priority = -1
		fondo.next_pass = corpo
		fondo.set_shader_parameter("fase", 0.30)
		for mi: MeshInstance3D in _uomo.find_children("*", "MeshInstance3D", true, false):
			if mi.visible:
				mi.material_override = fondo
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# il remo
		_corpo.add_child(_remo)
		_remo.position = Vector3(0.9, 2.6, -LUNGA * 0.30)
		Forme.cil(0.055, 0.055, 6.2, Vector3(0, -1.5, 0), _m, _remo, Vector3.ZERO, 6)
		Forme.scatola(Vector3(0.09, 1.3, 0.46), Vector3(0, -4.5, 0), _m, _remo)
		Tecniche.vesti(_remo, _m)

	func _larga(u: float) -> float:
		return LARGA * pow(maxf(0.0, sin(clampf(u, 0.02, 0.98) * PI)), 0.55)

	func _scafo() -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		const FETTE := 26
		const LATI := 9
		var griglia: Array = []
		for i in range(FETTE + 1):
			var u := i / float(FETTE)
			var w := _larga(u)
			var alza := pow(absf(u - 0.5) * 2.0, 3.2)        # prua e poppa si alzano
			var fila: Array = []
			for k in range(LATI + 1):
				var a := lerpf(-1.35, 1.35, k / float(LATI))
				fila.append(Vector3(sin(a) * w, -cos(a) * 1.05 * (0.35 + 0.65 * w / LARGA) + 0.95 + alza * 1.9, (u - 0.5) * LUNGA))
			griglia.append(fila)
		for i in range(FETTE):
			for k in range(LATI):
				var a: Vector3 = griglia[i][k]
				var b: Vector3 = griglia[i][k + 1]
				var c: Vector3 = griglia[i + 1][k + 1]
				var d: Vector3 = griglia[i + 1][k]
				for v: Vector3 in [a, b, c, a, c, d, a, c, b, a, d, c]:
					st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.075, 0.105, 0.085)
		m.emission_enabled = true
		m.emission = Color(0.05, 0.30, 0.16)
		m.emission_energy_multiplier = 0.5
		m.roughness = 0.8
		m.rim_enabled = true
		m.rim = 1.0
		mi.material_override = m
		_corpo.add_child(mi)

	func _process(dt: float) -> void:
		_t += dt
		var tutto := 0.35 + passo * remate + 0.5
		var u := clampf(_t / tutto, 0.0, 1.0)
		var qui := parte.lerp(arriva, u)
		var suolo := Dati.suolo(qui.x, qui.z)
		var esce := smoothstep(0.0, 0.35, _t) * (1.0 - smoothstep(tutto - 0.1, tutto + 0.7, _t))
		var rema := fposmod((_t - 0.35) / passo, 1.0)
		global_position = Vector3(suolo.x, suolo.y + lerpf(-5.0, 0.35, esce) + 0.10 * sin(_t * 3.0), suolo.z)
		rotation = Vector3(0.03 * sin(_t * 2.4), atan2(verso.x, verso.z), 0.05 * sin(_t * 2.0))
		_remo.rotation = Vector3(-0.75 + 1.4 * smoothstep(0.0, 0.55, rema) - 1.4 * smoothstep(0.62, 1.0, rema), 0, 0.30)
		if _uomo != null:
			_uomo.muovi(0.0, dt)
			_uomo.rotation.x = 0.10 + 0.14 * sin(rema * TAU)
		if _t > 0.2 and _t < tutto and randf() < dt * 26.0:   # l'acqua che non c'è
			var lato := verso.cross(Vector3.UP) * randf_range(-2.3, 2.3) + verso * randf_range(-6.5, 6.0)
			var p := Dati.suolo(qui.x + lato.x, qui.z + lato.z)
			fx.fumo(p + Vector3(0, 0.4, 0), Color(0.10, 0.22, 0.16), 3, 0.7, 1.1, 1.7, 0.2)
		if _t > tutto + 0.75:
			queue_free()


static func traghettatore(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var R := float(sk.get("radius", 11.0))
	var remate := int(sk.get("waves", 5))
	var passo := float(sk.get("waveGap", 0.6))
	var avanti := Vector3(sin(da.r), 0, cos(da.r))
	var lato := avanti.cross(SU)
	var b := Barca.new()
	b.fx = fx
	b.verso = lato
	b.kd = String(da.info.get("kd", "fenice"))
	b.remate = remate
	b.passo = passo
	b.parte = qui + avanti * 6.5 - lato * R * 1.15          # passa oltre i nemici: chi gioca la vede di fianco, intera
	b.arriva = qui + avanti * 6.5 + lato * R * 1.05
	fx.add_child(b)
	b.global_position = b.parte - SU * 5.0
	fx.lampo(qui + avanti * 5.0 + SU * 4.0, ANIMA, 4.0, 24.0, remate * passo + 0.7)
	fx.fumo(qui + avanti * 6.0 + SU * 0.4, Color(0.10, 0.20, 0.15), 30, R * 0.7, 2.2, 3.4, 0.1)
	for i in range(remate):
		fx._dopo(0.05 + passo * i, func() -> void:
			if not Tecniche._vivo(da):
				return
			var p := da.global_position
			Tecniche.onda(fx, p + Vector3(0, 0.35, 0), SU, ANIMA, Color(0.9, 1.0, 0.85), 1.0, R, 0.5, 0.05)
			fx.scuoti(0.35)
			var amici: Array = [da]
			var g := fx.get_parent()
			if g != null and "ents" in g:
				for q in (g.get("ents") as Dictionary).values():
					if q is Entita and q != da and (q as Entita).tipo == "p" and not (q as Entita).morto and String((q as Entita).info.get("kd", "")) == String(da.info.get("kd", "")) and (q as Entita).global_position.distance_to(p) < 16.0 and amici.size() < 5:
						amici.append(q)
			var k := 0
			for q: Entita in TecnicheDestriero._nemici(fx, da, p, R, 6):
				fx.scintille(q.petto(), ANIMA, 8, 4.0, 0.4, 0.5, 0.13)
				TecnicheMorte.raccoglie(fx, q.petto(), amici[k % amici.size()], ANIMA, 1.35)
				k += 1
			for a: Entita in amici:
				fx.spirale(a.global_position, ANIMA, 0.8, 2.4, 0.7, 2.0))


## Un compagno riportato in piedi: una mano d'ossa enorme si apre da sotto e lo solleva alla luce.
static func riportato(fx: Effetti, chi: Entita) -> void:
	var p := chi.global_position
	var m := TecnicheMorte.osso_vivo(ANIMA, 2.0, 0.4)
	var n := Node3D.new()
	fx.add_child(n)
	n.global_position = p - SU * 3.0
	n.rotation.y = randf() * TAU
	TecnicheMorte.pezzo(n, "mano", m, Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3.ZERO), Vector3.ONE * 11.0)
	n.create_tween().tween_property(n, "global_position", p - SU * 0.7, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	TecnicheMorte.si_disfa(n, m, 1.1, 0.5)
	fx.colonna(p, ANIMA, 1.4, 11.0, 1.4)
	fx.spirale(p, ANIMA, 1.1, 3.6, 1.4, 3.0)
	fx.lampo(p + SU * 2.0, ANIMA, 6.0, 12.0, 0.8)
