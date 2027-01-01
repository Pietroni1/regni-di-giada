class_name ViaLama
extends RefCounted
## Le tecniche delle due Vie della Lama (shared/vie.js). `c` è il dizionario preparato da Effetti.tecnica.
##   Fulmine    Folgorata · Cerchio di Saette · Lama del Tuono (la spada che cade la fa Tecniche._lama_tuono) · Cavalcafulmine · Drago del Tuono
##   Montagna   Colpo di Roccia · Scossa · Frana · le pietre sbattute a terra con le Radici · Cuore di Pietra · La Montagna Cade
## Le pietre che girano attorno alla Lama della Montagna (una per punto) sono la classe Pietre, in fondo.

const SU := Vector3.UP
const AZZURRO := Color(0.25, 0.49, 0.66)
const BIANCO := Color(0.67, 0.76, 0.80)
const CUORE := Color(0.40, 0.56, 0.66)
const VIOLETTO := Color(0.44, 0.31, 0.66)
const BRACE := Color(1.0, 0.45, 0.15)
const REGIE := ["folgorata", "cerchio_saette", "cavalca_fulmine", "colpo_roccia", "scossa_monte", "frana"]


static func tecnica(fx: Effetti, c: Dictionary) -> void:
	match String((c.sk as Dictionary).id):
		"folgorata": _folgorata(fx, c)
		"cerchio_saette": _cerchio(fx, c)
		"cavalca_fulmine": _cavalca(fx, c)
		"colpo_roccia": _colpo_roccia(fx, c)
		"scossa_monte": _scossa(fx, c)
		"frana": _frana(fx, c)


## Gli altri nemici presi da una tecnica: il server ne manda gli id (`a`); al banco di prova si cercano attorno.
static func presi(fx: Effetti, c: Dictionary, raggio := 6.0, massimo := 5) -> Array:
	var out: Array = []
	var g := fx.get_parent()
	if (c.m as Dictionary).has("a"):
		if g != null and "ents" in g:
			for id in c.m.a:
				var q: Variant = (g.get("ents") as Dictionary).get(int(id))
				if q is Entita and Tecniche._vivo(q) and q != c.su:
					out.append(q)
		return out
	if g != null and g.has_method("_su_fx"):
		return out
	for q: Entita in TecnicheDestriero._nemici(fx, c.da, c.la, raggio, massimo + 1):
		if q != c.su:
			out.append(q)
	return out


# ====================================================================== il colpo che porta dal nemico
## La strada di un colpo che porta (`porta` in shared/data.js): chi segue il Fulmine la fa da folgore, la Montagna la solleva, gli altri tagliano l'aria. `co`: è arrivato di corsa, e ha tagliato
## chi stava in mezzo.
static func porta(fx: Effetti, s: Entita, via: String, m: Dictionary) -> void:
	var a := Dati.suolo(float(m.fx), float(m.fz))
	var b := Dati.suolo(float(m.tx), float(m.tz))
	var strada := b - a
	var lunga := strada.length()
	if lunga < 1.0:
		return
	var yaw := atan2(strada.x, strada.z)
	var corsa := int(m.get("co", 0)) == 1
	match via:
		"fulmine":
			folgore(fx, a + Vector3(0, 0.9, 0), b + Vector3(0, 1.2, 0), 1.5 if corsa else 0.9, 0.28)
			for i in range(int(lunga / 1.6)):                        # dove passa la terra resta accesa: scariche basse, una dopo l'altra
				var p := a.lerp(b, (i + 0.5) / maxf(1.0, int(lunga / 1.6)))
				fx._dopo(0.03 * i, fx.scintille.bind(p + Vector3(0, 0.15, 0), BIANCO, 6, 4.5, 0.34, -9.0, 0.11))
				fx._dopo(0.03 * i, TecnicheDestriero._arco_elettrico.bind(fx, p + Vector3(0, 0.08, 0), p + strada.normalized().rotated(SU, randf_range(-1.2, 1.2)) * 1.3 + Vector3(0, 0.1, 0), CUORE, AZZURRO, 0.30, 0.035, 0.5, 1))
		"montagna":
			for i in range(int(lunga / 1.5)):
				var p := a.lerp(b, (i + 0.6) / maxf(1.0, int(lunga / 1.5)))
				var lato := strada.normalized().rotated(SU, PI * 0.5) * (0.6 if i % 2 == 0 else -0.6)
				fx._dopo(0.035 * i, fx._lastra.bind(Dati.suolo(p.x + lato.x, p.z + lato.z), yaw + (0.6 if i % 2 == 0 else -0.6), 0.85, 0.55, deg_to_rad(-24.0), 0.30, 0.0, BRACE))
				fx._dopo(0.035 * i, fx.polvere.bind(p, 0.7, 5))
			fx._dopo(0.16, fx.scuoti.bind(0.18))
		_:
			fx.fumo(a + Vector3(0, 0.5, 0), Color(0.55, 0.52, 0.48), 5, 0.5, 0.5, 0.9, 0.3)
	if corsa:
		var mezzo := a.lerp(b, 0.6) + Vector3(0, 1.2, 0)
		var tinta := AZZURRO if via == "fulmine" else BRACE if via == "montagna" else Color(1.0, 0.88, 0.66)
		fx._dopo(0.08, fx.taglio.bind(mezzo, yaw, tinta, 2.4, 2.2, 0.24, randf_range(-0.6, 0.6)))
		if s != null and s.corpo != null:
			fx._dopo(0.05, fx.scintille.bind(mezzo, Color.WHITE.lerp(tinta, 0.4), 10, 8.0, 0.3, -10.0, 0.12))


## Le pietre della Frana tornano da chi le ha scagliate: rotolano a balzi, sempre più bassi, e lo seguono se si muove.
static func tornano(fx: Effetti, s: Entita, da: Vector3, n: int) -> void:
	for i in range(n):
		var mi := MeshInstance3D.new()
		mi.mesh = RocceRotte.sasso(i + 3)
		mi.material_override = RocceRotte.materiale(BRACE)
		mi.set_instance_shader_parameter("acceso", 1.2)
		mi.set_instance_shader_parameter("seme", randf())
		mi.scale = Vector3.ONE * randf_range(0.42, 0.55)
		fx.add_child(mi)
		var parte := da + Vector3(randf_range(-1.4, 1.4), 0.0, randf_range(-1.4, 1.4))
		mi.global_position = parte
		var chi: WeakRef = weakref(s)
		var storta := randf_range(-1.6, 1.6)
		var t := mi.create_tween()
		t.tween_interval(0.05 * i)
		t.tween_method(func(k: float) -> void:
			var e := chi.get_ref() as Entita
			var fin := e.global_position if e != null else parte
			var p := parte.lerp(fin, k) + (fin - parte).cross(SU).normalized() * storta * sin(k * PI)
			mi.global_position = Dati.suolo(p.x, p.z) + SU * (0.25 + absf(sin(k * PI * 3.0)) * 1.1 * (1.0 - k) + 1.1 * k * k)
			mi.rotate_x(0.35), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_callback(mi.queue_free)
	fx.schegge(da + Vector3(0, 0.3, 0), 6 + 2 * n, 5.0)
	fx._dopo(0.5, func() -> void:
		if is_instance_valid(s):
			fx.polvere(s.global_position, 1.2, 8)
			fx.scuoti(0.16))


## A Slancio pieno la corsa si vede: a ogni passo resta qualcosa per terra, del genere della Via. Lo vede solo chi corre (gli altri non sanno quanto Slancio ha).
static func passo_di_corsa(fx: Effetti, qui: Vector3, prima: Vector3, via: String) -> void:
	match via:
		"fulmine":
			TecnicheDestriero._arco_elettrico(fx, prima + Vector3(0, 0.12, 0), qui + Vector3(0, 0.12, 0), CUORE, AZZURRO, 0.34, 0.030, 0.45, 1)
			fx.scintille(qui + Vector3(0, 0.1, 0), BIANCO, 3, 2.5, 0.3, -7.0, 0.08)
		"montagna":
			fx.schegge(qui + Vector3(0, 0.1, 0), 2, 3.0)
			fx.polvere(qui, 0.45, 3)
		_:
			fx.polvere(qui, 0.4, 3)


# ====================================================================== Fulmine
## Un ramo di folgore da un punto all'altro: il tronco spesso, i rametti che si staccano, la scossa in fondo.
static func folgore(fx: Effetti, a: Vector3, b: Vector3, grossa := 1.0, durata := 0.26) -> void:
	TecnicheDestriero._arco_elettrico(fx, a, b, CUORE, AZZURRO, durata, 0.055 * grossa, 0.42, 2)
	TecnicheDestriero._arco_elettrico(fx, a, b, BIANCO, VIOLETTO, durata * 0.8, 0.03 * grossa, 0.95, 2)
	for i in range(2 + int(grossa)):
		var p := a.lerp(b, randf_range(0.2, 0.85))
		TecnicheDestriero._arco_elettrico(fx, p, p + Vector3(randf_range(-1, 1), randf_range(-0.6, 0.9), randf_range(-1, 1)) * 0.9 * grossa, BIANCO, AZZURRO, durata * 0.6, 0.022, 0.4, 1)
	fx.bagliore(b, AZZURRO, 1.5 * grossa, 0.16)
	fx.scintille(b, BIANCO, int(9 * grossa), 6.0, 0.32, -12.0, 0.12)


## Folgorata: la spada diventa una lingua di fulmine che trapassa il bersaglio; poi la folgore corre sugli altri carichi, uno dopo l'altro.
static func _folgorata(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var dir := Tecniche._dir(c)
	var p := Tecniche._petto(c)
	var mano: Vector3 = c.mano
	var m := Tecniche.mat(AZZURRO, BIANCO, 0.5, 2.0, 2.4, 0.5)
	var s := Tecniche.spadone(m, maxi(2, g), 2.9 + 0.2 * g, true)
	s.basis = Tecniche.base((-dir + SU * 0.12).normalized(), SU)
	Tecniche.nasce(fx, s, m, 0.34, mano + dir * 0.7)
	Tecniche.vola(s, p + dir * 1.3, 0.07)
	folgore(fx, mano, p + dir * 1.1, 1.2 + 0.12 * g)
	fx._dopo(0.05, fx.taglio.bind(p, atan2(dir.x, dir.z), AZZURRO, 2.0, 1.9, 0.2, randf_range(-1.2, 1.2)))
	fx._dopo(0.05, fx.scintille.bind(p, BIANCO, 14 + 3 * g, 9.0, 0.35, -16.0, 0.13))
	var da := p
	var k := 0
	for q: Entita in presi(fx, c):
		var a := q.petto()
		fx._dopo(0.08 + 0.05 * k, folgore.bind(fx, da, a, 1.0))
		da = a
		k += 1


## Cerchio di Saette: la spada fa il giro e dietro la punta, tutt'attorno, le saette saltano da terra una dopo l'altra.
static func _cerchio(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var R := float(c.raggio)
	var quante := 9 + g
	var alto := qui + Vector3(0, 1.25, 0)
	var prima := Vector3.INF
	TecnicheDestriero._mezzaluna(fx, alto, da.r, AZZURRO, R * 0.95, TAU, 0.34, 0.03, 0.9, 0.8)
	for i in range(quante + 1):
		var a := da.r + 0.5 - TAU * i / quante
		var bordo := Dati.suolo(qui.x + sin(a) * R * 0.86, qui.z + cos(a) * R * 0.86)
		var cima := bordo + Vector3(0, randf_range(2.2, 3.4), 0)
		var t := 0.26 * i / quante
		if i < quante:
			fx._dopo(t, TecnicheDestriero._arco_elettrico.bind(fx, bordo + Vector3(0, 0.05, 0), cima, CUORE, AZZURRO, 0.24, 0.05, 0.5, 2))
			fx._dopo(t, TecnicheDestriero._arco_elettrico.bind(fx, alto + Vector3(sin(a), 0.1, cos(a)) * 1.3, bordo + Vector3(0, 1.1, 0), BIANCO, VIOLETTO, 0.16, 0.035, 0.45, 1))
			fx._dopo(t, fx.scintille.bind(bordo + Vector3(0, 0.2, 0), BIANCO, 6, 5.0, 0.35, -12.0, 0.12))
		if prima != Vector3.INF:
			fx._dopo(t + 0.02, TecnicheDestriero._arco_elettrico.bind(fx, prima, cima, BIANCO, AZZURRO, 0.2, 0.03, 0.5, 1))
		prima = cima
	fx._dopo(0.10, fx.lampo.bind(alto, AZZURRO, 4.0, 10.0, 0.25))
	fx.scuoti(0.25)
	var k := 0
	for q: Entita in TecnicheDestriero._nemici(fx, da, qui, R, 6):
		fx._dopo(0.06 + 0.03 * k, folgore.bind(fx, alto, q.petto(), 0.8))
		k += 1


## Quello che la Lama del Tuono fa agli altri carichi: una saetta a testa nello stesso istante, e una spada più piccola piantata in ognuno.
static func tuono_sugli_altri(fx: Effetti, c: Dictionary) -> void:
	var altri := presi(fx, c, 9.0, 6)
	for q: Entita in altri:
		var p := q.global_position
		Tecniche.lama_cade(fx, p, AZZURRO, BIANCO, 2, 3.6, 0.05, 0.4, Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15)))
		fx._dopo(0.20, TecnicheDestriero._saetta_cielo.bind(fx, p, AZZURRO, 13.0, 2.2, 0.26, 8))
		fx._dopo(0.24, folgore.bind(fx, Tecniche._dove(c) + Vector3(0, 2.6, 0), q.petto(), 1.1, 0.3))
	if altri.size() >= 3:
		fx._dopo(0.2, fx.scuoti.bind(0.5))


## Cavalcafulmine: chi lo usa diventa la folgore. Una corda di luce lo tira da un nemico all'altro, a ogni fermata una sua immagine e uno scoppio.
static func _cavalca(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var punti: Array = []
	for q in (c.m as Dictionary).get("via", []):
		punti.append(Dati.suolo(float(q[0]), float(q[1])) + Vector3(0, 1.15, 0))
	if punti.size() < 2:                                   # al banco di prova: attorno al bersaglio
		punti = [(c.qui as Vector3) + Vector3(0, 1.15, 0)]
		for i in range(4):
			var a := TAU * i * 0.4 + 0.4
			punti.append(Dati.suolo(c.la.x + sin(a) * 2.6, c.la.z + cos(a) * 2.6) + Vector3(0, 1.15, 0))
	const PASSO := 0.085
	for i in range(punti.size() - 1):
		var a: Vector3 = punti[i]
		var b: Vector3 = punti[i + 1]
		var t := PASSO * i
		var yaw := atan2(b.x - a.x, b.z - a.z)
		fx._dopo(t, func() -> void:
			folgore(fx, a, b, 2.0, 0.34)
			TecnicheDestriero._arco_elettrico(fx, a + Vector3(0, 0.5, 0), b + Vector3(0, 0.3, 0), BIANCO, VIOLETTO, 0.4, 0.05, 0.8, 2)
			var mezzo := a.lerp(b, 0.5)
			Tecniche.onda(fx, mezzo, b - a, AZZURRO, BIANCO, 0.3, 1.9, 0.26, 0.05)
			fx.taglio(mezzo, yaw, BIANCO, 2.7, 2.6, 0.24, randf_range(-0.8, 0.8))
			fx.scintille(mezzo, BIANCO, 20, 9.0, 0.4, -12.0, 0.15)
			fx.lampo(mezzo, AZZURRO, 5.0, 9.0, 0.2)
			fx.scuoti(0.35))
		fx._dopo(t + 0.03, Copia.lascia.bind(fx, da, AZZURRO, Color.WHITE, {"dove": b - Vector3(0, 1.15, 0), "yaw": yaw, "durata": 0.42, "via": (a - b).normalized() * 0.8}))
	var ultimo: Vector3 = punti[-1]
	fx._dopo(PASSO * (punti.size() - 1) + 0.03, func() -> void:
		TecnicheDestriero._saetta_cielo(fx, ultimo - Vector3(0, 1.15, 0), BIANCO, 14.0, 3.6, 0.34, 14)
		fx.scuoti(0.5))


## Il drago del Risveglio è fatto di fulmine: mentre dura, archi che gli corrono dalle spalle a terra.
class Scariche:
	extends Node3D
	var _t := 0.0
	var fx: Node3D

	func _process(dt: float) -> void:
		_t -= dt
		if _t > 0.0 or fx == null or not is_instance_valid(fx):
			return
		_t = randf_range(0.10, 0.24)
		var a := randf() * TAU
		var p := global_position
		var s := Equip.Saette.new(Color(0.73, 0.77, 0.80), AZZURRO)
		s.a = p + Vector3(sin(a) * 0.5, randf_range(1.4, 2.6), cos(a) * 0.5)
		s.b = Dati.suolo(p.x + sin(a) * randf_range(0.9, 1.7), p.z + cos(a) * randf_range(0.9, 1.7))
		s.quante = 1
		s.ampiezza = 0.4
		s.spessore = 0.028
		fx.add_child(s)
		get_tree().create_timer(0.12).timeout.connect(s.queue_free)


# ====================================================================== Montagna
## Un sasso vero che vola da un punto all'altro girando, e dove arriva si spacca.
static func masso_vola(fx: Effetti, da: Vector3, a: Vector3, largo: float, tempo: float, alto := 0.8, piantato := true) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = RocceRotte.sasso(randi())
	mi.material_override = RocceRotte.materiale(BRACE)
	mi.set_instance_shader_parameter("acceso", 1.5)
	mi.set_instance_shader_parameter("seme", randf())
	mi.scale = Vector3.ONE * largo
	fx.add_child(mi)
	mi.global_position = da
	var r0 := Vector3(randf(), randf(), randf()) * TAU
	var giro := Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
	var t := mi.create_tween()
	t.tween_method(func(k: float) -> void:
		mi.global_position = da.lerp(a, k) + SU * sin(k * PI) * alto
		mi.rotation = r0 + giro * k * tempo, 0.0, 1.0, tempo).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void:
		fx.schegge(a, 9, 7.0)
		fx.polvere(a - Vector3(0, 0.6, 0), 0.9 * largo + 0.5, 8)
		fx.bagliore(a, BRACE, 1.4 * largo + 0.8, 0.16)
		fx.scuoti(0.16 + 0.12 * largo)
		if not piantato:
			mi.queue_free()
			return
		# il masso rotto resta un momento a terra, poi ci rientra
		var g := Dati.suolo(a.x + randf_range(-0.8, 0.8), a.z + randf_range(-0.8, 0.8))
		var u := mi.create_tween()
		u.tween_property(mi, "global_position", g + SU * largo * 0.2, 0.16).set_ease(Tween.EASE_IN)
		u.tween_interval(randf_range(0.7, 1.1))
		u.tween_property(mi, "global_position", g - SU * largo, 0.5).set_ease(Tween.EASE_IN)
		u.tween_callback(mi.queue_free))


## Colpo di Roccia: la spada scende e dove cade il suolo si apre; una lastra esce da sotto e spinge in su il nemico.
static func _colpo_roccia(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var la := Tecniche._dove(c)
	var dir := Tecniche._dir(c)
	var yaw := atan2(dir.x, dir.z)
	for i in range(3):
		var p := la + dir.rotated(SU, (i - 1) * 0.8) * (0.5 if i == 1 else 0.9)
		fx._dopo(0.03 * i, fx._lastra.bind(Dati.suolo(p.x, p.z), yaw + PI + (i - 1) * 0.5, (1.9 if i == 1 else 1.2) + 0.12 * g, 0.9, deg_to_rad(-16.0), 0.45, 0.0, c.c3))
	fx.crepe(la, c.c3, 1.7, 1.2)
	fx.schegge(la + Vector3(0, 0.3, 0), 12 + 2 * g, 7.5)
	fx.polvere(la, 1.3, 10)
	fx._dopo(0.03, fx.scuoti.bind(0.34))


## Scossa: la terra sussulta a onde, due giri di lastre basse che escono e rientrano.
static func _scossa(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var qui: Vector3 = c.qui
	var R := float(c.raggio)
	Tecniche.onda(fx, qui + Vector3(0, 0.3, 0), SU, c.colore, c.c3, 0.6, R, 0.45, 0.06)
	for k in range(2):
		var r := R * (0.5 + 0.42 * k)
		fx._dopo(0.09 * k, fx.lastre.bind(qui, r, 7 + 4 * k + g, 1.05 + 0.2 * k, 0.28, c.c3))
		fx._dopo(0.09 * k, fx.polvere.bind(qui, r, 14))
	fx.schegge(qui + Vector3(0, 0.3, 0), 14, 8.0)
	fx.crepe(qui, c.c3, R * 0.7, 1.6)
	fx.scuoti(0.5)


## Frana: le pietre che giravano attorno partono una dietro l'altra e si schiantano sul bersaglio. `n`: quante erano.
static func _frana(fx: Effetti, c: Dictionary) -> void:
	var g: int = c.g
	var da: Entita = c.da
	var la := Tecniche._dove(c)
	var p := Tecniche._petto(c)
	var dir := Tecniche._dir(c)
	var n := int((c.m as Dictionary).get("n", 5))
	var posti: Array = Pietre.posti(da)
	Pietre.di_quante(da, 0)
	if n <= 0:                                             # a mani vuote: un sasso solo, preso da terra
		masso_vola(fx, (c.qui as Vector3) + Vector3(0, 1.6, 0) + dir * 0.6, p, 0.5, 0.14, 0.3, false)
		return
	for i in range(n):
		var parte: Vector3 = posti[i] if i < posti.size() else (c.qui as Vector3) + Vector3(0, 1.6, 0) + dir.rotated(SU, TAU * i / n) * 1.3
		var dove := p + Vector3(randf_range(-0.7, 0.7), randf_range(-0.5, 0.4), randf_range(-0.7, 0.7)) * (0.4 if i == 0 else 1.0)
		fx._dopo(0.05 * i, masso_vola.bind(fx, parte, dove, 0.72 + 0.10 * n + 0.04 * g, 0.16, 0.7 + 0.35 * (i % 3)))
	var fine := 0.16 + 0.05 * (n - 1)
	fx._dopo(0.14, fx.crepe.bind(la, c.c3, 1.4 + 0.45 * n, 2.2))
	fx._dopo(fine, func() -> void:
		fx.lastre(la, 1.2 + 0.42 * n, 5 + 2 * n, 1.0 + 0.34 * n, 0.9, c.c3)
		fx.schegge(la + Vector3(0, 0.6, 0), 10 + 4 * n, 9.0)
		fx.schianto_polvere(la, 1.6 + 0.5 * n)
		Tecniche.onda(fx, la + Vector3(0, 0.3, 0), SU, c.c3, c.colore, 0.6, 1.8 + 0.6 * n, 0.4, 0.06)
		fx.scuoti(0.3 + 0.14 * n))


## Le Radici sbattono a terra le pietre: cadono tutte insieme in cerchio, e dove cadono la roccia sale.
static func sbatte(fx: Effetti, c: Dictionary) -> void:
	var da: Entita = c.da
	var qui: Vector3 = c.qui
	var n := int((c.m as Dictionary).get("n", 0))
	var posti: Array = Pietre.posti(da)
	Pietre.di_quante(da, 0)
	for i in range(n):
		var a := TAU * i / n + da.r
		var giu := Dati.suolo(qui.x + sin(a) * 3.4, qui.z + cos(a) * 3.4)
		var parte: Vector3 = posti[i] if i < posti.size() else qui + Vector3(sin(a) * 1.3, 1.7, cos(a) * 1.3)
		masso_vola(fx, parte, giu + Vector3(0, 0.3, 0), 1.0, 0.13, 1.6)
		fx._dopo(0.13, fx.lastre.bind(giu, 1.1, 5, 1.9, 1.0, c.c3))
	if n >= 3:
		fx._dopo(0.13, fx.scuoti.bind(0.3 + 0.12 * n))


## Una montagna: creste e spalle di pietra attorno a un nucleo, neve in cima, le crepe che ardono. Larga circa `misura` metri, i piedi nell'origine.
static func montagna(misura: float) -> Node3D:
	var n := Node3D.new()
	var roccia := RocceRotte.materiale(BRACE)
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 7
	var metti := func(mesh: Mesh, pos: Vector3, rot: Vector3, sc: Vector3) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = roccia
		mi.position = pos * misura
		mi.rotation = rot
		mi.scale = sc * misura
		mi.set_instance_shader_parameter("seme", sorte.randf())
		mi.set_instance_shader_parameter("acceso", 1.3)
		n.add_child(mi)
	metti.call(RocceRotte.sasso(0), Vector3(0, 0.26, 0), Vector3(0, 0.4, 0), Vector3(1.0, 0.72, 0.95))
	metti.call(RocceRotte.sasso(1), Vector3(0.22, 0.14, 0.2), Vector3(0.3, 1.4, 0), Vector3(0.62, 0.5, 0.6))
	metti.call(RocceRotte.sasso(2), Vector3(-0.27, 0.13, -0.1), Vector3(0, 2.2, 0.2), Vector3(0.6, 0.46, 0.64))
	for i in range(13):                                    # la cresta: la vetta in mezzo, le altre che scendono
		var u := i / 12.0
		var a := i * 2.4
		var r := 0.05 + 0.36 * sqrt(u)
		var alta := lerpf(1.18, 0.42, sqrt(u))
		metti.call(RocceRotte.lastra(i), Vector3(cos(a) * r, 0.22 - 0.10 * u, sin(a) * r), Vector3(sin(a) * r * 0.9, sorte.randf() * TAU, -cos(a) * r * 0.9), Vector3(0.40 - 0.08 * u, alta, 0.30 - 0.05 * u))
	return n


## La Montagna Cade: il cielo si copre, l'ombra si allarga sotto i nemici e una montagna intera ci cade sopra; rotola, ricade due volte e si sbriciola.
static func monte_cade(fx: Effetti, c: Dictionary) -> void:
	var sk: Dictionary = c.sk
	var la: Vector3 = c.la
	var R := float(sk.get("radius", 8.0))
	var onde := int(sk.get("waves", 3))
	var passo := float(sk.get("waveGap", 0.42))
	var primo := 0.30
	var dir := Tecniche._dir(c)
	var lato := dir.cross(SU)
	var monte := montagna(R * 0.92)
	fx.add_child(monte)
	monte.global_position = la + SU * 34.0 - dir * 5.0
	monte.rotation = Vector3(0.25, 0.6, -0.2)
	fx.fumo(la + SU * 13.0, Color(0.16, 0.14, 0.13), 26, R * 0.8, 1.6, 5.0, -0.6)
	fx.polvere(la, R * 0.6, 14)
	var fermate: Array = [la - SU * 0.5]
	for i in range(1, onde):
		var q := la + (lato * (1.0 if i % 2 == 1 else -1.0) + dir * 0.35 * i) * R * 0.24
		fermate.append(Dati.suolo(q.x, q.z) - SU * 0.7)
	var t := monte.create_tween()
	t.tween_property(monte, "global_position", fermate[0], primo).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.parallel().tween_property(monte, "rotation", Vector3(0.05, 0.9, 0.04), primo)
	for i in range(1, onde):
		var da: Vector3 = fermate[i - 1]
		var a: Vector3 = fermate[i]
		var r0 := Vector3(0.05 + 0.1 * i, 0.9 + 0.8 * (i - 1), 0.04)
		var verso := 1.0 if i % 2 == 1 else -1.0
		t.tween_method(func(k: float) -> void:
			monte.global_position = da.lerp(a, k) + SU * sin(k * PI) * 3.0
			monte.rotation = r0 + Vector3(0.12 * k, 0.8 * k, -0.42 * sin(k * PI) * verso), 0.0, 1.0, passo)
	t.tween_interval(0.28)
	t.tween_property(monte, "global_position", (fermate[-1] as Vector3) - SU * R * 1.3, 0.9).set_ease(Tween.EASE_IN)
	t.tween_callback(monte.queue_free)
	for i in range(onde):
		var p: Vector3 = (fermate[i] as Vector3) + SU * 0.6
		fx._dopo(primo + passo * i, func() -> void:
			var k := 1.0 if i == 0 else 0.7
			fx.lastre(p, R * 0.92, 18, 3.4 * k, 1.1, BRACE)
			fx.lastre(p, R * 0.55, 9, 2.2 * k, 0.8, BRACE)
			fx.crepe(p, BRACE, R * 0.95, 3.0)
			fx.schegge(p + Vector3(0, 0.8, 0), 30, 13.0)
			fx.schianto_polvere(p, R * 0.95)
			Tecniche.onda(fx, p + Vector3(0, 0.3, 0), SU, BRACE, Color(0.85, 0.62, 0.25), 1.2, R * 1.25, 0.5, 0.07)
			fx.lampo(p + SU * 3.0, BRACE, 6.0 * k, 20.0, 0.35)
			fx.scuoti(1.3 * k))
	fx._dopo(primo + passo * (onde - 1) + 0.3, fx.schegge.bind(la + SU * 3.0, 26, 9.0))
	Pietre.di_quante(c.da, 5)


## Cuore di Pietra, il segno addosso: cinque lastre che stanno in aria dietro le spalle, a ventaglio, con le vene accese.
static func emblema_monte(chi: Node3D, durata: float) -> void:
	var n := Node3D.new()
	n.position = Vector3(0, 0.75, -0.55)
	chi.add_child(n)
	for i in range(5):
		var ang := (i - 2) * 0.46
		var mi := MeshInstance3D.new()
		mi.mesh = RocceRotte.lastra(i * 2)
		mi.material_override = RocceRotte.materiale(BRACE)
		mi.set_instance_shader_parameter("acceso", 2.2)
		mi.set_instance_shader_parameter("seme", i * 0.21)
		var alta := 1.75 - 0.24 * absi(i - 2)
		var dove := Vector3(sin(ang) * 1.05, cos(ang) * 0.75 + 0.1, 0.10 * absi(i - 2))
		mi.position = dove - SU * 3.0
		mi.rotation = Vector3(0, 0, -ang * 0.95)
		mi.scale = Vector3(0.52, alta, 0.24)
		n.add_child(mi)
		var t := mi.create_tween()
		t.tween_interval(0.05 * i)
		t.tween_property(mi, "position", dove, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var b := mi.create_tween().set_loops(maxi(1, int(durata / 1.8)))
		b.tween_property(mi, "rotation:z", -ang * 0.95 + 0.05, 0.9).set_trans(Tween.TRANS_SINE)
		b.tween_property(mi, "rotation:z", -ang * 0.95 - 0.05, 0.9).set_trans(Tween.TRANS_SINE)
		var f := mi.create_tween()
		f.tween_interval(maxf(0.3, durata - 0.35))
		f.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.3).set_ease(Tween.EASE_IN)
	n.create_tween().tween_callback(n.queue_free).set_delay(durata + 0.1)


static func accendi_monte(fx: Effetti, c: Dictionary) -> void:
	var qui: Vector3 = c.qui
	for i in range(3):
		fx._dopo(0.08 * i, fx.lastre.bind(qui, 1.5 + 1.1 * i, 8 + 3 * i, 2.6 - 0.5 * i, 0.9, BRACE))
	fx.crepe(qui, BRACE, 4.5, 2.4)
	fx.schianto_polvere(qui, 3.4)
	fx.schegge(qui + Vector3(0, 0.6, 0), 24, 9.0)
	Tecniche.onda(fx, qui + Vector3(0, 0.3, 0), SU, BRACE, Color(0.85, 0.62, 0.25), 0.6, 5.0, 0.5, 0.06)
	fx.scuoti(0.6)


# ====================================================================== le pietre attorno
## Una pietra per punto, che gira attorno a chi le ha. Escono dal suolo, e quando si spendono partono da dove stanno (`posti`).
class Pietre:
	extends Node3D
	var _loro: Array[MeshInstance3D] = []
	var _t := 0.0
	const NOME := "pietre"

	static func di(e: Entita) -> Pietre:
		return e.get_node_or_null(NOME) as Pietre if Tecniche._vivo(e) else null

	static func di_quante(e: Entita, n: int) -> void:
		var p := di(e)
		if p == null:
			if n <= 0 or not Tecniche._vivo(e):
				return
			p = Pietre.new()
			p.name = NOME
			e.add_child(p)
		p._metti(n)

	static func posti(e: Entita) -> Array:
		var p := di(e)
		return p._loro.map(func(q: MeshInstance3D) -> Vector3: return q.global_position) if p != null else []

	func _metti(n: int) -> void:
		while _loro.size() > n:
			(_loro.pop_back() as MeshInstance3D).queue_free()
		while _loro.size() < n:
			var i := _loro.size()
			var mi := MeshInstance3D.new()
			mi.mesh = RocceRotte.sasso(i + 1)
			mi.material_override = RocceRotte.materiale(BRACE)
			mi.set_instance_shader_parameter("acceso", 0.9)
			mi.set_instance_shader_parameter("seme", i * 0.37)
			mi.set_meta("nata", _t)
			mi.scale = Vector3.ONE * [0.46, 0.40, 0.50, 0.38, 0.44][i % 5]
			mi.position = Vector3(0, -0.8, 0)
			add_child(mi)
			_loro.append(mi)

	func _process(dt: float) -> void:
		_t += dt
		global_rotation = Vector3.ZERO                  # non girano con chi le porta
		var n := _loro.size()
		for i in range(n):
			var mi := _loro[i]
			var a := TAU * i / 5.0 + _t * 0.85
			var alto: float = [1.05, 1.75, 0.70, 1.45, 2.05][i % 5] + sin(_t * 1.6 + i) * 0.08
			var esce := 1.0 - pow(1.0 - clampf((_t - float(mi.get_meta("nata"))) / 0.45, 0.0, 1.0), 3.0)
			mi.position = Vector3(sin(a) * 1.28, lerpf(-0.8, alto, esce), cos(a) * 1.28)
			mi.rotation = Vector3(_t * 0.5 + i, _t * 0.7, i * 1.3)
