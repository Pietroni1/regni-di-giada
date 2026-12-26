class_name Servi
extends Node3D
## I tre scheletri del Negromante (Chiama i Servi). Il server non ne sa niente: per lui sono colpi a tempo (server/servi.js), qui diventano figure. Escono da terra,
## camminano accanto a chi li ha chiamati, a ogni colpo quello a cui tocca si getta sul bersaglio e lo colpisce, e alla fine si disfano.
##   Servi.chiama(fx, chi, quanti, secondi)      Servi.di(chi)      servi.colpisci(i, bersaglio) → fra quanti secondi il colpo arriva

const NOME := "servi"
const ARMI := ["sword", "scythe", "daggers"]
const PASSO := 7.5                    # metri al secondo quando corrono

var chi: Entita
var fx: Effetti
var resto := 18.0
var _loro: Array = []                 # { fig, m, dove, yaw, a (bersaglio), fino (fin quando sta addosso a lui), nato }
var _t := 0.0
var _finiti := false


static func di(e: Entita) -> Servi:
	return e.get_meta(NOME) if e != null and e.has_meta(NOME) and is_instance_valid(e.get_meta(NOME)) else null


static func chiama(dove: Effetti, da: Entita, quanti: int, secondi: float) -> void:
	congeda(da)
	if quanti <= 0:
		return
	var s := Servi.new()
	s.chi = da
	s.fx = dove
	s.resto = secondi
	dove.add_child(s)
	da.set_meta(NOME, s)
	for i in range(quanti):
		s._nasce(i, quanti)


static func congeda(e: Entita) -> void:
	var s := di(e)
	if s != null:
		s._fine()


## Uno scheletro d'uomo intero, armato: le ossa scolpite appese a quelle dell'eroe, che cammina e colpisce coi gesti di tutti.
static func scheletro(arma := "sword", grado := 1, m: ShaderMaterial = null, donna := false) -> Personaggio:
	var p := Personaggio.umano("base_donna" if donna else "base_uomo", {}, arma, grado)
	var sk := p.scheletro
	for n in sk.get_children():
		if n is MeshInstance3D:
			(n as MeshInstance3D).visible = false
	var mat := m if m != null else TecnicheMorte.osso_vivo(TecnicheMorte.VERDE, 3.2)
	var appendi := func(osso: String, forma: String, pos: Vector3, verso_su: Vector3, avanti: Vector3, scala: Vector3) -> void:
		var i := sk.find_bone(osso)
		if i < 0:
			return
		var ba := BoneAttachment3D.new()
		ba.bone_name = osso
		sk.add_child(ba)
		var su := verso_su.normalized()
		var av := (avanti - su * avanti.dot(su)).normalized()
		var tr := Transform3D(Basis(su.cross(av).normalized(), su, av), pos)
		var o := TecnicheMorte.pezzo(ba, forma, mat, sk.get_bone_global_rest(i).affine_inverse() * tr, scala)
		o.name = "osso_" + forma
	var dove := func(osso: String) -> Vector3:
		return sk.get_bone_global_rest(maxi(0, sk.find_bone(osso))).origin
	var testa: Vector3 = dove.call("head")
	var petto: Vector3 = dove.call("chest")
	var bacino: Vector3 = dove.call("hips")
	appendi.call("head", "teschio", testa + Vector3(0, 0.115, 0.035), Vector3.UP, Vector3.BACK, Vector3.ONE * 1.22)
	appendi.call("chest", "gabbia", petto + Vector3(0, 0.020, 0.01), Vector3.UP, Vector3.BACK, Vector3(1.24, 1.24, 1.15))
	appendi.call("hips", "bacino", bacino + Vector3(0, 0.03, 0.0), Vector3.UP, Vector3.BACK, Vector3.ONE * 1.30)
	for l in ["L", "R"]:
		for v: Array in [["upper_arm_", "forearm_", 1.05], ["forearm_", "hand_", 0.85], ["thigh_", "shin_", 1.45], ["shin_", "foot_", 1.20]]:
			var a: Vector3 = dove.call(v[0] + l)
			var b: Vector3 = dove.call(v[1] + l)
			appendi.call(v[0] + l, "osso", a, a - b, Vector3.BACK if absf((a - b).normalized().z) < 0.8 else Vector3.UP, Vector3(v[2], a.distance_to(b), v[2]))
		var polso: Vector3 = dove.call("hand_" + l)
		var gomito: Vector3 = dove.call("forearm_" + l)
		appendi.call("hand_" + l, "mano", polso, polso - gomito, Vector3.DOWN, Vector3(1.0 if l == "R" else -1.0, 1.0, 1.0) * 1.05)
		var cav: Vector3 = dove.call("foot_" + l)
		appendi.call("foot_" + l, "mano", Vector3(cav.x, 0.05, cav.z - 0.02), Vector3(0, -0.05, 1.0), Vector3.DOWN, Vector3(0.95 if l == "L" else -0.95, 1.35, 0.35))
	p.set_meta("osso", mat)
	return p


func _nasce(i: int, quanti: int) -> void:
	var m := TecnicheMorte.osso_vivo(TecnicheMorte.VERDE, 3.2)
	var fig := scheletro(ARMI[i % ARMI.size()], 1, m)
	fig.scale = Vector3.ONE * 0.96
	add_child(fig)
	var a := chi.r + PI + (i - (quanti - 1) / 2.0) * 0.95
	var p := chi.global_position
	var qui := Dati.suolo(p.x + sin(a) * 2.2, p.z + cos(a) * 2.2)
	fig.global_position = qui - Vector3(0, 2.3, 0)
	fig.rotation.y = chi.r
	_loro.append({"fig": fig, "m": m, "dove": qui, "yaw": chi.r, "a": null, "fino": 0.0, "nato": -0.10 * i, "i": i})


func colpisci(i: int, bersaglio: Entita) -> float:
	if _loro.is_empty() or bersaglio == null:
		return 0.0
	var v: Dictionary = _loro[posmod(i, _loro.size())]
	v.a = bersaglio
	v.fino = _t + 1.5
	var fig: Personaggio = v.fig
	var lontano := Vector2(bersaglio.global_position.x - (v.dove as Vector3).x, bersaglio.global_position.z - (v.dove as Vector3).z).length() - bersaglio.raggio - 1.4
	var corsa := clampf(lontano / (PASSO * 2.6), 0.0, 0.38)      # si getta: l'ultimo tratto lo fa in un balzo
	v["balzo"] = [_t, corsa]
	var segno := fig.attacca()
	return maxf(segno, corsa)


func _process(dt: float) -> void:
	_t += dt
	resto -= dt
	if not is_instance_valid(chi) or not chi.is_inside_tree() or resto <= 0.0:
		_fine()
	var fuori := true
	for v: Dictionary in _loro:
		var fig: Personaggio = v.fig
		if not is_instance_valid(fig):
			continue
		fuori = false
		v.nato = float(v.nato) + dt
		var qui: Vector3 = v.dove
		if _finiti:
			continue
		var meta := qui
		var guarda: float = chi.r
		var b: Entita = v.a if is_instance_valid(v.a) else null
		var svelto := PASSO
		if b != null and _t < float(v.fino) and not b.morto:
			# addosso al bersaglio, ognuno da una parte sua
			var da_qui := Vector3(qui.x - b.global_position.x, 0, qui.z - b.global_position.z)
			var lato := (da_qui.normalized() if da_qui.length() > 0.1 else Vector3.BACK).rotated(Vector3.UP, (int(v.i) - 1) * 0.5)
			var posto := b.global_position + lato * (b.raggio + 1.35)
			meta = posto
			guarda = atan2(b.global_position.x - qui.x, b.global_position.z - qui.z)
			var salto: Array = v.get("balzo", [])
			if salto.size() == 2 and _t < float(salto[0]) + float(salto[1]) + 0.05:
				svelto = PASSO * 2.6
		else:
			# in fila dietro a chi li ha chiamati
			var a := chi.r + PI + (int(v.i) - 1) * 0.95
			var p := chi.global_position
			meta = Vector3(p.x + sin(a) * 2.3, 0, p.z + cos(a) * 2.3)
			if Vector2(meta.x - qui.x, meta.z - qui.z).length() > 30.0:
				qui = meta                    # chi li ha chiamati è passato da un'altra parte: escono da terra lì
				v.nato = 0.0
		var d := Vector2(meta.x - qui.x, meta.z - qui.z)
		var passo := 0.0
		if d.length() > 0.12 and float(v.nato) > 0.75:
			passo = minf(d.length() / maxf(dt, 0.001), svelto * clampf(d.length() / 1.2, 0.35, 1.0))
			var s := d.normalized() * minf(passo * dt, d.length())
			qui = Vector3(qui.x + s.x, 0, qui.z + s.y)
			if b == null or _t >= float(v.fino):
				guarda = atan2(d.x, d.y)
		var suolo := Dati.suolo(qui.x, qui.z)
		v.dove = suolo
		v.yaw = lerp_angle(float(v.yaw), guarda, 1.0 - exp(-dt * 10.0))
		var esce := clampf(float(v.nato) / 0.75, 0.0, 1.0)
		fig.global_position = suolo - Vector3(0, 2.3 * pow(1.0 - esce, 2.0), 0)
		fig.rotation.y = float(v.yaw) + sin(float(v.nato) * 30.0) * 0.06 * (1.0 - esce)
		fig.muovi(passo, dt)
	if fuori and _finiti:
		queue_free()


func _fine() -> void:
	if _finiti:
		return
	_finiti = true
	if is_instance_valid(chi) and chi.has_meta(NOME) and chi.get_meta(NOME) == self:
		chi.remove_meta(NOME)
	for v: Dictionary in _loro:
		var fig: Personaggio = v.fig
		if not is_instance_valid(fig):
			continue
		var m: ShaderMaterial = v.m
		TecnicheMorte.briciole(fx, (v.dove as Vector3) + Vector3(0, 1.0, 0), 6, 3.5)
		for a in fig.armi:
			if a is Node3D:
				(a as Node3D).visible = false
		TecnicheMorte.si_disfa(fig, m, 0.02, 0.5)
