class_name ViaSangue
extends RefCounted
## Le tecniche delle due Vie del Mietitore (shared/vie.js): la Messe, che taglia teste, e il Salasso, che combatte col proprio sangue.
##   Messe     Primo Taglio · Andana · Covone di Catene · le teste della Decapitazione (il giro di falce è in tecniche_morte.gd)
##   Salasso   Vena Aperta · Cerchio di Sangue · i colpi della Luna sui feriti · Patto di Sangue · Sete Rossa · Marea Rossa

const Forme := preload("res://script/forme_armi.gd")
const SH_ALI := preload("res://shader/fx_ali_sangue.gdshader")
const SU := Vector3.UP
const SANGUE := Color(0.95, 0.05, 0.04)
const SCURO := Color(0.34, 0.01, 0.015)
const VIVO := Color(1.0, 0.42, 0.30)
const REGIE := ["primo_taglio", "andana", "sudario", "vena_aperta", "cerchio_sangue", "patto_sangue"]


static func tecnica(fx: Effetti, c: Dictionary) -> void:
	match String((c.sk as Dictionary).id):
		"primo_taglio": _primo(fx, c)
		"andana": _andana(fx, c)
		"sudario": _covone(fx, c)
		"vena_aperta": _vena(fx, c)
		"cerchio_sangue": _cerchio(fx, c)
		"patto_sangue": _bevi(fx, c)


## Sangue vero, denso (shader/sangue.gdshader). misura: quanto è grande la forma, in metri.
static func liquido(misura: float, schiuma := 1.0, colore := SANGUE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shader/sangue.gdshader")
	m.set_shader_parameter("misura", misura)
	m.set_shader_parameter("schiuma", schiuma)
	m.set_shader_parameter("tinta", colore)
	return m


static func _mat(pieno := 0.8, forza := 1.35) -> ShaderMaterial:
	return Tecniche.mat(SANGUE, VIVO, pieno, forza, 2.6, 0.5)


# ====================================================================== Messe
## Primo Taglio: la falce passa rasoterra, all'altezza delle ginocchia; dietro il filo si alza una fila di schizzi, come spighe.
static func _primo(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var r := 3.3 + 0.15 * g
	TecnicheMorte.taglio(fx, qui + Vector3(0, 0.62, 0), da.r, r, 2.7, 0.28, randf_range(-0.05, 0.10))
	for i in range(7):
		var a := da.r + lerpf(-1.05, 1.05, i / 6.0)
		var p := Dati.suolo(qui.x + sin(a) * r * 0.82, qui.z + cos(a) * r * 0.82)
		fx._dopo(0.012 * i, _spiga.bind(fx, p, a, randf_range(0.7, 1.15)))
	var p := Tecniche._petto(c)
	fx._dopo(0.05, TecnicheMorte.schizzo.bind(fx, p, Tecniche._dir(c).cross(SU), 12 + 3 * g, 6.5))
	if Tecniche._vivo(c.su):
		fx._dopo(0.12, TecnicheMorte.raccoglie.bind(fx, p, da))


## Una lama sottile di sangue che si alza da terra e ricade.
static func _spiga(fx: Effetti, p: Vector3, yaw: float, alta: float) -> void:
	var m := liquido(alta, 0.0)
	var st: Array = []
	for i in range(9):
		var u := i / 8.0
		st.append([Vector2(sin(u * 1.3) * 0.42, u) * alta, 0.09 * (1.0 - u) * alta, 0.13 * (1.0 - u) * (0.4 + u) * alta, 0.05 * (1.0 - u)])
	var n := Node3D.new()
	fx.add_child(n)
	n.global_position = p - SU * 0.05
	n.rotation = Vector3(0, yaw + randf_range(-0.4, 0.4), randf_range(-0.25, 0.25))
	Forme.lama_curva(st, m, n)
	Tecniche.vesti(n, m)
	n.scale = Vector3(1, 0.05, 1)
	var t := n.create_tween()
	t.tween_property(n, "scale:y", 1.0, 0.09).set_ease(Tween.EASE_OUT)
	t.tween_property(n, "scale:y", 0.05, 0.22).set_ease(Tween.EASE_IN)
	fx._anima(m, 0.34, n)


## Andana: un giro largo e basso, come si falcia un campo. Le spighe di sangue si alzano una dopo l'altra dietro la lama, e i corvi scappano.
static func _andana(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var R := float(c.raggio)
	TecnicheMorte.taglio(fx, qui + Vector3(0, 0.55, 0), da.r + 0.8, R, 5.7, 0.40, 0.03)
	fx._dopo(0.10, TecnicheMorte.taglio.bind(fx, qui + Vector3(0, 0.95, 0), da.r + 2.4, R * 0.74, 5.0, 0.32, -0.05))
	for i in range(18):
		var a := da.r + 1.4 - TAU * i / 18.0
		var r := R * randf_range(0.62, 0.92)
		fx._dopo(0.014 * i, _spiga.bind(fx, Dati.suolo(qui.x + sin(a) * r, qui.z + cos(a) * r), a, randf_range(0.8, 1.5)))
	fx._dopo(0.10, fx.polvere.bind(qui, R * 0.8, 16))
	TecnicheMorte.corvi_scoppiano(fx, qui + Vector3(0, 0.6, 0), 3, SU * 0.3, 0.45)
	fx.scuoti(0.25)
	for q: Entita in TecnicheDestriero._nemici(fx, da, qui, R, 7):
		fx._dopo(0.09, TecnicheMorte.schizzo.bind(fx, q.petto(), (q.global_position - qui).normalized(), 9, 5.0))


## Le teste che la Decapitazione si è portata via: una per nemico, col suo fiotto; i teschi raccolti tornano a chi li ha tagliati.
static func teste(fx: Effetti, c: Dictionary) -> void:
	var m: Dictionary = c.m
	var chi: Array = []
	var parente := fx.get_parent()
	if m.has("a") and parente != null and "ents" in parente:
		for id in m.a:
			var q: Variant = (parente.get("ents") as Dictionary).get(int(id))
			if q is Entita and is_instance_valid(q):
				chi.append(q)
	elif not m.has("a") and (parente == null or not parente.has_method("_su_fx")) and Tecniche._vivo(c.su):
		chi = [c.su] + ViaLama.presi(fx, c, 4.0, 3)
	var k := 0
	for q: Entita in chi:
		fx._dopo(0.12 + 0.05 * k, _testa_vola.bind(fx, q.testa() - SU * 0.15, c.da, k))
		k += 1
	if k > 0:
		fx._dopo(0.12, fx.scuoti.bind(0.4 + 0.12 * k))


static func _testa_vola(fx: Effetti, p: Vector3, chi: Entita, k: int) -> void:
	fx.scintille(p, SANGUE, 26, 8.0, 0.8, -12.0, 0.2)
	fx.bagliore(p, SANGUE, 2.6, 0.18)
	for i in range(3):                                    # il fiotto dal collo
		fx._dopo(0.09 * i, fx.scintille.bind(p, SANGUE.darkened(0.15 * i), 12, 4.5, 0.6, -13.0, 0.17))
	for i in range(3):
		fx._dopo(0.18 + 0.07 * i + 0.03 * k, TecnicheMorte.raccoglie.bind(fx, p + SU * 0.2 * i, chi))
	if Anime.rotolano(chi):                               # con «Una Tira l'Altra» la testa rotola via per conto suo (anime.gd)
		return
	var m := TecnicheMorte.osso_vivo(SANGUE, 3.6)
	var n := TecnicheMorte.pezzo(fx, "teschio", m, Transform3D(Basis.IDENTITY, p), Vector3.ONE * 1.55)
	var a := randf() * TAU
	var via := Vector3(cos(a), 0, sin(a)) * randf_range(1.4, 2.6)
	var giu := Dati.suolo(p.x + via.x, p.z + via.z) + SU * 0.18
	var giro := Vector3(randf_range(-11, -7), randf_range(-5, 5), randf_range(-4, 4))
	n.create_tween().tween_method(func(u: float) -> void:
		n.global_position = p.lerp(giu, u) + SU * sin(u * PI) * 1.8
		n.rotation = giro * u, 0.0, 1.0, 0.6)
	TecnicheMorte.si_disfa(n, m, 0.75, 0.45)


## Covone di Catene: una catena per nemico parte in ogni direzione, lo prende e se lo porta ai piedi; poi si chiudono tutte attorno.
static func _covone(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var c2 := c.duplicate()
	c2["su"] = null
	var presi := ViaLama.presi(fx, c2, float((c.sk as Dictionary).get("raccoglie", 10.0)), 7)
	for q: Entita in presi:
		var n := TecnicheMorte.CatenaLancio.new()
		n.chi = da
		n.su = q
		n.a = q.petto()
		n.tinta = Color(0.62, 0.55, 0.52)
		n.grossa = 1.7
		fx.add_child(n)
		fx._dopo(0.10, TecnicheMorte.schizzo.bind(fx, q.petto(), SU, 10, 5.0))
		fx._dopo(0.10, fx.scintille.bind(q.petto(), Color(1.0, 0.75, 0.45), 9, 6.0, 0.3, -14.0, 0.11))
	for i in range(3):
		var n := TecnicheMorte.CatenaAttorno.new()
		n.chi = da
		n.alto = 0.45 + 0.55 * i
		n.r0 = 6.5 - 1.0 * i
		n.r1 = 1.9 - 0.45 * i
		n.verso = 1.0 if i % 2 == 0 else -1.0
		n.pende = 0.10
		n.tinta = Color(0.62, 0.55, 0.52)
		n.grossa = 1.5
		n.maglie = 84
		n.dura = 1.7
		fx._dopo(0.24, fx.add_child.bind(n))
	fx._dopo(0.48, fx.scintille.bind(qui + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.5), 30, 7.0, 0.4, -12.0, 0.12))
	fx._dopo(0.48, fx.polvere.bind(qui, 2.6, 20))
	fx._dopo(0.48, fx.scuoti.bind(0.4))


# ====================================================================== Salasso
## Vena Aperta: il palmo si apre sul filo, il sangue parte a frusta e prende il nemico; le ultime gocce restano a mezz'aria.
static func _vena(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var mano: Vector3 = c.mano
	var p := Tecniche._petto(c)
	var dir := Tecniche._dir(c)
	fx.scintille(mano, SANGUE, 14, 3.0, 0.5, -9.0, 0.17)
	var tempo := clampf(mano.distance_to(p) / 30.0, 0.07, 0.25)
	# la frusta: una falce sottile e lunga che gira mentre vola
	TecnicheMorte._luna_vola(fx, mano, p, 1.05 + 0.08 * g, tempo)
	TecnicheMorte.taglio(fx, (c.qui as Vector3) + Vector3(0, 1.15, 0), (c.da as Entita).r, 2.6, 2.2, 0.22, 0.75, VIVO)
	for i in range(5):
		fx._dopo(0.02 * i, _goccia_va.bind(fx, mano + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.3), 0), p + Vector3(randf_range(-0.4, 0.4), randf_range(-0.5, 0.5), 0), tempo + 0.05))
	fx._dopo(tempo, TecnicheMorte.schizzo.bind(fx, p, dir, 18 + 3 * g, 7.0))


static func _goccia_va(fx: Effetti, da: Vector3, a: Vector3, tempo: float) -> void:
	var m := liquido(0.30, 0.0)
	var n := Node3D.new()
	fx.add_child(n)
	n.global_transform = Transform3D(Tecniche.base(a - da), da)
	Forme.sfera(0.07, Vector3.ZERO, m, n, Vector3(1, 2.4, 1), 8).material_override = m
	Tecniche.vola(n, a, tempo)
	fx._dopo(tempo, n.queue_free)


## Una spina di sangue che esce da terra, storta come un rovo, e ricade.
static func spina(fx: Effetti, p: Vector3, asse: Vector3, alta: float, resta := 0.16) -> void:
	var m := liquido(alta, 0.0)
	var n := Node3D.new()
	fx.add_child(n)
	var su := asse.normalized()
	n.global_transform = Transform3D(Tecniche.base(su, Vector3(sin(p.x * 7.0), 0, cos(p.z * 5.0))), p - su * alta)
	var st: Array = []
	for i in range(11):
		var u := i / 10.0
		var w := (1.0 - u) * (0.115 + 0.03 * sin(u * 9.0)) * alta
		st.append([Vector2(sin(u * 2.0) * 0.16, u) * alta, w, w * 0.9, w * 0.9])
	Forme.lama_curva(st, m, n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t := n.create_tween()
	t.tween_property(n, "global_position", p - su * 0.1, 0.08).set_ease(Tween.EASE_OUT)
	t.tween_interval(resta)
	t.tween_property(n, "global_position", p - su * alta * 1.05, 0.2).set_ease(Tween.EASE_IN)
	t.tween_callback(n.queue_free)
	fx._dopo(0.06, fx.scintille.bind(p + SU * 0.2, SANGUE, 5, 4.0, 0.4, -12.0, 0.14))


## Cerchio di Sangue: il sangue fa il giro con la lama e, dove cade, la terra lo rende in spine.
static func _cerchio(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var g: int = c.g
	var R := float(c.raggio)
	TecnicheMorte.taglio(fx, qui + Vector3(0, 1.15, 0), da.r + 0.8, R * 0.95, 5.8, 0.36, 0.08, VIVO)
	var quante := 14 + g
	for i in range(quante):
		var a := da.r + 1.0 - TAU * i / quante
		var fuori := Vector3(sin(a), 0, cos(a))
		var p := Dati.suolo(qui.x + fuori.x * R * randf_range(0.62, 0.88), qui.z + fuori.z * R * randf_range(0.62, 0.88))
		fx._dopo(0.05 + 0.014 * i, spina.bind(fx, p, SU + fuori * randf_range(0.25, 0.6), randf_range(1.0, 1.9)))
	for q: Entita in TecnicheDestriero._nemici(fx, da, qui, R, 7):
		fx._dopo(0.08, TecnicheMorte.schizzo.bind(fx, q.petto(), SU, 11, 6.0))
	fx.scuoti(0.25)


## La Luna di Sangue si divide sui feriti attorno al bersaglio: una falce a testa, e il loro sangue torna indietro.
static func luna_sui_feriti(fx: Effetti, c: Dictionary) -> void:
	var p := Tecniche._petto(c)
	var tempo := clampf((c.mano as Vector3).distance_to(p) / 34.0, 0.08, 0.3)
	for q: Entita in ViaLama.presi(fx, c, 7.0, 5):
		var a := q.petto()
		var t2 := clampf(p.distance_to(a) / 30.0, 0.06, 0.24)
		fx._dopo(tempo, TecnicheMorte._luna_vola.bind(fx, p, a, 1.25, t2))
		fx._dopo(tempo + t2, TecnicheMorte.schizzo.bind(fx, a, SU, 18, 7.0))
		for i in range(3):
			fx._dopo(tempo + t2 + 0.05 * i, TecnicheMorte.goccia_torna.bind(fx, a, c.da, SANGUE))


## Patto di Sangue: da ogni ferito escono tre fiotti che si tendono fino a chi beve; quando arrivano gli si chiudono addosso.
static func _bevi(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var c2 := c.duplicate()
	c2["su"] = null
	var feriti := ViaLama.presi(fx, c2, 14.0, 6)
	if feriti.is_empty():
		TecnicheMorte._patto(fx, c)
		return
	for q: Entita in feriti:
		var p := q.petto()
		TecnicheMorte.schizzo(fx, p, SU, 20, 6.0)
		for i in range(12):
			fx._dopo(0.028 * i, TecnicheMorte.goccia_torna.bind(fx, p + Vector3(randf_range(-0.5, 0.5), randf_range(-0.6, 0.6), randf_range(-0.5, 0.5)), da, SANGUE.lerp(SCURO, 0.25 * (i % 3))))
	fx._dopo(0.50, func() -> void:
		if not Tecniche._vivo(da):
			return
		fx.bagliore(da.petto(), SANGUE, 3.4, 0.4)
		fx.spirale(da.global_position, SANGUE, 1.0, 2.8, 1.1, 2.5)
		Tecniche.onda(fx, da.petto(), SU, SANGUE, VIVO, 2.6, 0.5, 0.35, 0.05)
		for i in range(9):                                 # quello che avanza gli si rapprende addosso a scaglie
			var a := TAU * i / 9.0
			var m := _mat(0.9, 1.2)
			var n := Node3D.new()
			da.add_child(n)
			var st: Array = []
			for k in range(9):
				var u := lerpf(-1.0, 1.0, k / 8.0)
				st.append([Vector2(u * 0.30, u * u * 0.10), 0.10 * (1.0 - u * u), 0.13 * (1.0 - u * u), 0.02])
			Forme.lama_curva(st, m, n)
			Tecniche.vesti(n, m)
			n.position = Vector3(sin(a) * 1.7, 0.6 + 0.5 * (i % 3), cos(a) * 1.7)
			n.rotation = Vector3(0.2, a, randf_range(-0.5, 0.5))
			n.create_tween().tween_property(n, "position", Vector3(sin(a) * 0.55, 0.6 + 0.5 * (i % 3), cos(a) * 0.55), 0.18).set_ease(Tween.EASE_IN)
			fx._anima(m, 1.4, n))


# ====================================================================== Sete Rossa
## Finché dura, due ali di sangue aperte dietro le spalle, che battono piano e colano.
static func emblema_sete(chi: Node3D, durata: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(0, 1.55, -0.32)
	chi.add_child(n)
	for sgn: float in [-1.0, 1.0]:
		var perno := Tecniche.Battito.new()
		perno.ampio = 0.13 * sgn
		perno.position.x = 0.10 * sgn
		n.add_child(perno)
		var m := ShaderMaterial.new()
		m.shader = SH_ALI
		m.set_shader_parameter("colore", Color(0.85, 0.02, 0.05))
		m.set_shader_parameter("seme", 1.3 if sgn > 0.0 else 4.1)
		var q := QuadMesh.new()
		q.size = Vector2(1.15, 1.55) * 1.55                  # (METRI, nello shader)
		q.subdivide_width = 7
		q.center_offset = Vector3((1.15 * 0.5 - 0.05) * 1.55, 0, 0)
		var a := MeshInstance3D.new()
		a.mesh = q
		perno.add_child(a)
		Tecniche.vesti(a, m)
		a.scale = Vector3(0.05 * sgn, 1.0, 1.0)
		a.create_tween().tween_property(a, "scale", Vector3(sgn, 1.0, 1.0), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tieni_ala(a, m, durata)
		var g := Equip.particelle(perno, 9, 0.16, 0.8, Color(0.42, 0.015, 0.012), Color(0.16, 0.0, 0.0), 0.95)
		g.material_override = Afflizioni.mat_goccia()
		g.position = Vector3(sgn * 0.9, 0.1, 0)
		g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		g.emission_box_extents = Vector3(0.8, 0.2, 0.05)
		g.gravity = Vector3(0, -8, 0)
	var via := n.create_tween()
	via.tween_interval(maxf(0.4, durata) + 0.8)
	via.tween_callback(n.queue_free)


static func _tieni_ala(a: Node3D, m: ShaderMaterial, durata: float) -> void:
	var t := a.create_tween()
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.0, 0.25, 0.3)
	t.tween_interval(maxf(0.1, durata - 0.3))
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("fase", v), 0.25, 1.0, 0.8)


static func accendi_sete(fx: Effetti, c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	var petto := qui + Vector3(0, 1.2, 0)
	for i in range(16):
		var a := TAU * i / 16.0
		var fuori := Vector3(cos(a), 0, sin(a))
		fx._dopo(0.01 * i, spina.bind(fx, Dati.suolo(qui.x + fuori.x * 1.5, qui.z + fuori.z * 1.5), SU + fuori * 0.75, 2.6, 0.3))
	fx.scintille(petto, SANGUE, 50, 9.0, 0.8, -12.0, 0.2)
	Tecniche.onda(fx, petto, SU, SANGUE, VIVO, 0.5, 4.4, 0.5, 0.05)
	fx.scuoti(0.5)


# ====================================================================== Marea Rossa
## Un'onda di sangue più alta delle case si alza in cerchio attorno ai nemici e si richiude su di loro, una volta per ondata.
static func marea(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var da: Entita = c.da
	var la: Vector3 = c.la
	var R := float(sk.get("radius", 8.0))
	var onde := int(sk.get("waves", 4))
	var passo := float(sk.get("waveGap", 0.42))
	var primo := 0.34
	# quello che versa: dalle mani a terra, e la terra se lo beve
	for i in range(14):
		fx._dopo(0.012 * i, _goccia_va.bind(fx, (c.mano as Vector3) + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), Dati.suolo(la.x + randf_range(-R, R) * 0.7, la.z + randf_range(-R, R) * 0.7), 0.2))
	fx.lampo(la + SU * 5.0, SANGUE, 6.0, 24.0, primo + onde * passo + 0.4)
	fx.crepe(la, SANGUE, R * 0.95, primo + onde * passo + 0.8)
	# si alza dall'altra parte dei nemici e ai fianchi, mai fra loro e chi l'ha chiamata: in mezzo coprirebbe tutto
	var oltre := Tecniche._dir(c)
	var verso := atan2(oltre.z, oltre.x)
	for o in range(onde):
		var cade := primo + passo * o
		var quante := 12
		for i in range(quante):
			var u := lerpf(-1.0, 1.0, (i + 0.5 * (o % 2)) / (quante - 0.5))
			fx._dopo(maxf(0.0, cade - 0.34) + 0.05 * absf(u), _cresta.bind(fx, la, verso + u * 1.95, R, lerpf(7.6, 3.2, absf(u)) + randf_range(-0.5, 0.7), 0.34))
		fx._dopo(cade, func() -> void:
			fx.schianto_polvere(la, R * 0.5)
			Tecniche.onda(fx, la + Vector3(0, 0.4, 0), SU, SANGUE, VIVO, 0.8, R * 1.05, 0.42, 0.07)
			fx.scintille(la + SU * 1.2, SANGUE, 60, 12.0, 0.9, -13.0, 0.26)
			fx.scuoti(0.75 + 0.1 * o)
			var k := 0
			for q: Entita in TecnicheDestriero._nemici(fx, da, la, R, 7):
				spina(fx, q.global_position, SU + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), 2.9, 0.12)
				TecnicheMorte.schizzo(fx, q.petto(), SU, 14, 8.0)
				if k < 5:
					TecnicheMorte.goccia_torna(fx, q.petto(), da, SANGUE)
				k += 1)


## Una cresta dell'onda: esce da terra fuori dal cerchio, si alza inarcandosi e si schianta verso il centro.
static func _cresta(fx: Effetti, centro: Vector3, a: float, R: float, alta: float, tempo: float) -> void:
	var fuori := Vector3(cos(a), 0, sin(a))
	var m := liquido(alta)
	var st: Array = []
	for i in range(19):                                    # il profilo: sale dritta, in cima si arriccia in avanti
		var u := i / 18.0
		var an := u * u * 2.3
		var p := Vector2(sin(an) * u * 0.62, u * cos(an * 0.52)) * alta
		var w := alta * 0.155 * (1.0 - pow(u, 2.2)) + 0.03
		st.append([p, w * 0.8, w * 0.9, w * 1.25])
	var n := Node3D.new()
	fx.add_child(n)
	var p0 := Dati.suolo(centro.x + fuori.x * R * 0.98, centro.z + fuori.z * R * 0.98)
	n.global_position = p0 - SU * alta * 0.9
	n.rotation.y = -a + PI                                # +X della forma guarda il centro
	Forme.lama_curva(st, m, n)
	var t := n.create_tween()
	t.tween_property(n, "global_position", p0 - SU * 0.2, tempo * 0.62).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(n, "rotation:z", -1.25, tempo * 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(n, "global_position", p0 - fuori * R * 0.28 - SU * 0.2, tempo * 0.38).set_ease(Tween.EASE_IN)
	t.tween_property(n, "global_position", p0 - fuori * R * 0.34 - SU * 2.4, 0.22)
	fx._anima(m, tempo + 0.24, n)
