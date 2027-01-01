class_name Servi
extends Node3D
## L'esercito della Via dell'Ossario. Il server non ne sa niente: per lui sono colpi a tempo (server/servi.js), qui diventano figure. Ognuno ha il suo posto, da
## 1 a 5: esce da terra, cammina accanto a chi l'ha chiamato, quando tocca a lui si getta sul bersaglio e lo colpisce; alla fine del suo tempo si disfa, o con le
## Fauci della Tomba balza addosso al bersaglio e scoppia.
##   Servi.messaggio(fx, chi, m)      Servi.di(chi)      servi.colpisci(i, bersaglio) → fra quanti secondi il colpo arriva

const NOME := "servi"
const ARMI := ["sword", "scythe", "daggers", "sword", "scythe"]
const PASSO := 7.5                    # metri al secondo quando corrono

var chi: Entita
var fx: Effetti
var _loro := {}                       # posto → { fig, m, dove, yaw, a (bersaglio), fino (fin quando sta addosso a lui), nato, i }
var _t := 0.0


static func di(e: Entita) -> Servi:
	return e.get_meta(NOME) if e != null and e.has_meta(NOME) and is_instance_valid(e.get_meta(NOME)) else null


## `su`: i posti in cui se ne rialza uno; `giu`: quelli che se ne vanno, e se c'è `su_di` ci vanno scoppiando addosso a `preda`; n = 0: tutti via.
static func messaggio(dove: Effetti, da: Entita, m: Dictionary, preda: Entita = null) -> void:
	var s := di(da)
	if m.has("su"):
		if s == null:
			s = Servi.new()
			s.chi = da
			s.fx = dove
			dove.add_child(s)
			da.set_meta(NOME, s)
		var k := 0
		for i in m.su:
			s._nasce(int(i), k)
			k += 1
	if s == null:
		return
	if m.has("giu"):
		var k := 0
		for i in m.giu:
			if preda != null:
				s._scoppia(int(i), preda, k, (m.giu as Array).size())
			else:
				s._cade(int(i))
			k += 1
	elif int(m.get("n", -1)) == 0:
		for i in s._loro.keys():
			s._cade(int(i))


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


## Dove sta in fila quello del posto i (da 1 a 5), quando non combatte: un arco dietro le spalle di chi li ha chiamati.
func _posto(i: int) -> Vector3:
	var a: float = chi.r + PI + [0.0, -0.75, 0.75, -1.45, 1.45][posmod(i - 1, 5)]
	var p := chi.global_position
	return Vector3(p.x + sin(a) * 2.4, 0, p.z + cos(a) * 2.4)


func _nasce(i: int, k: int) -> void:
	if _loro.has(i):
		_cade(i)
	var m := TecnicheMorte.osso_vivo(TecnicheMorte.VERDE, 3.2)
	var fig := scheletro(ARMI[posmod(i - 1, ARMI.size())], 1, m)
	fig.scale = Vector3.ONE * 0.96
	add_child(fig)
	var p := _posto(i)
	var qui := Dati.suolo(p.x, p.z)
	fig.global_position = qui - Vector3(0, 2.3, 0)
	fig.rotation.y = chi.r
	_loro[i] = {"fig": fig, "m": m, "dove": qui, "yaw": chi.r, "a": null, "fino": 0.0, "nato": -0.10 * k, "i": i}
	fx._dopo(0.10 * k, fx.crepe.bind(qui, TecnicheMorte.VERDE, 1.3, 1.6))
	fx._dopo(0.10 * k, fx.lastre.bind(qui, 0.8, 5, 0.7, 0.9, TecnicheMorte.VERDE))
	fx._dopo(0.10 * k, fx.fiamme.bind(qui, TecnicheMorte.VERDE, 12, 0.5, 2.2, 0.7))


## Il suo tempo è finito: si sbriciola dov'è.
func _cade(i: int) -> void:
	var v: Dictionary = _loro.get(i, {})
	_loro.erase(i)
	if v.is_empty() or not is_instance_valid(v.fig):
		return
	TecnicheMorte.briciole(fx, (v.dove as Vector3) + Vector3(0, 1.0, 0), 6, 3.5)
	_disfa(v, 0.02, 0.5)


func _disfa(v: Dictionary, resta: float, in_quanto: float) -> void:
	var fig: Personaggio = v.fig
	for a in fig.armi:
		if a is Node3D:
			(a as Node3D).visible = false
	TecnicheMorte.si_disfa(fig, v.m, resta, in_quanto)


## Fauci della Tomba: salta addosso alla preda e lì va in pezzi, col fuoco che aveva dentro.
func _scoppia(i: int, preda: Entita, k: int, tutti: int) -> void:
	var v: Dictionary = _loro.get(i, {})
	_loro.erase(i)
	if v.is_empty() or not is_instance_valid(v.fig):
		return
	var fig: Personaggio = v.fig
	var da := fig.global_position
	var parte := 0.03 * k
	const VOLO := 0.20
	var t := fig.create_tween()
	t.tween_interval(maxf(0.01, parte))
	var suo: WeakRef = weakref(preda)          # (può sparire durante il volo: una funzione che tiene il nodo si lamenterebbe a ogni fotogramma)
	t.tween_method(func(u: float) -> void:
		var lui := suo.get_ref() as Entita
		var a := lui.global_position + Vector3(0, lui.alta() * 0.35, 0) if Tecniche._vivo(lui) else da
		fig.global_position = da.lerp(a, u) + Vector3.UP * sin(u * PI) * 2.2
		fig.rotation = Vector3(u * 1.3, atan2(a.x - da.x, a.z - da.z), 0), 0.0, 1.0, VOLO)
	t.tween_callback(func() -> void:
		var p := fig.global_position + Vector3(0, 0.8, 0)
		TecnicheMorte.briciole(fx, p, 7, 8.0)
		fx.fiamme(p - Vector3(0, 0.7, 0), TecnicheMorte.VERDE, 22, 1.0, 3.0, 0.6)
		fx.bagliore(p, TecnicheMorte.VERDE, 3.6, 0.22)
		fx.scintille(p, TecnicheMorte.AVORIO, 18, 9.0, 0.5, -12.0, 0.16)
		Tecniche.onda(fx, p, Vector3.UP + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)), TecnicheMorte.VERDE, Color(0.60, 0.66, 0.49), 0.4, 2.8, 0.32, 0.05)
		for q in range(3):
			var a := randf() * TAU
			TecnicheMorte.osso_vola(fx, p, p + Vector3(cos(a) * 3.0, randf_range(0.6, 2.4), sin(a) * 3.0), ["osso", "costola", "teschio_rado"][q], Vector3(0.8, 0.5, 0.8) if q == 0 else Vector3.ONE * 0.8, 17.0)
		fx.scuoti(0.35 + 0.08 * tutti)
		_disfa(v, 0.01, 0.12))


func quanti() -> int:
	return _loro.size()


func colpisci(i: int, bersaglio: Entita) -> float:
	if not _loro.has(i) or bersaglio == null:
		return 0.0
	var v: Dictionary = _loro[i]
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
	if not is_instance_valid(chi) or not chi.is_inside_tree():
		for i in _loro.keys():
			_cade(int(i))
		queue_free()
		return
	for v: Dictionary in _loro.values():
		var fig: Personaggio = v.fig
		if not is_instance_valid(fig):
			continue
		v.nato = float(v.nato) + dt
		var qui: Vector3 = v.dove
		var meta := qui
		var guarda: float = chi.r
		var b: Entita = v.a if is_instance_valid(v.a) else null
		var svelto := PASSO
		if b != null and _t < float(v.fino) and not b.morto:
			# addosso al bersaglio, ognuno da una parte sua
			var da_qui := Vector3(qui.x - b.global_position.x, 0, qui.z - b.global_position.z)
			var lato := (da_qui.normalized() if da_qui.length() > 0.1 else Vector3.BACK).rotated(Vector3.UP, (int(v.i) - 3) * 0.42)
			var posto := b.global_position + lato * (b.raggio + 1.35)
			meta = posto
			guarda = atan2(b.global_position.x - qui.x, b.global_position.z - qui.z)
			var salto: Array = v.get("balzo", [])
			if salto.size() == 2 and _t < float(salto[0]) + float(salto[1]) + 0.05:
				svelto = PASSO * 2.6
		else:
			# in fila dietro a chi li ha chiamati
			meta = _posto(int(v.i))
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
