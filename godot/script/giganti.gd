class_name Giganti
extends RefCounted
## Come scorre la lotta con un boss, a vederla (le regole: server/giganti.js; il perché: note/combattimento.md).
##   soffio     chi esce da un segno a terra nell'ultimo istante: le schegge dello scoppio gli restano ferme a mezz'aria attorno, e vanno addosso al boss col colpo dopo (Schegge)
##   salta      il boss va altrove: un balzo, una carica, un miraggio
##   cede       la Postura si spezza: va in ginocchio (Personaggio.cede)
##   scala      il finale su un boss in ginocchio: gli si sale addosso, si colpisce in alto e si scende dall'altra parte

const TERRA := Color(0.20, 0.16, 0.11)
const VENE := {"lama": Color(1.0, 0.74, 0.30), "fulmine": Color(0.29, 0.49, 0.66), "montagna": Color(1.0, 0.55, 0.16), "ombra": Color(0.40, 0.23, 0.66), "arco": Color(0.29, 0.56, 0.66),
	"mietitore": Color(1.0, 0.30, 0.06), "salasso": Color(0.90, 0.05, 0.06), "negromante": Color(0.23, 0.66, 0.34)}


## Il colore di chi combatte: quello della sua Via, o della classe.
static func vene(s: Entita, via: String) -> Color:
	return VENE.get(via, VENE.get(String(s.info.get("cls", "")), VENE.lama))


# ====================================================================== per un soffio
static func soffio(fx: Effetti, s: Entita, ms: float, via: String) -> void:
	var c := vene(s, via)
	Schegge.metti(fx, s, ms, c)
	fx.bagliore(s.petto(), c, 1.5, 0.22)
	fx.scintille(s.global_position + Vector3(0, 0.4, 0), c, 14, 5.0, 0.5, 3.0, 0.12)


## Il colpo che le porta via: arrivano quando arriva lui, fra `fra` secondi.
static func parte(s: Entita, su: Entita, fra: float) -> void:
	var q := Schegge.di(s)
	if q != null:
		q.vai(su, fra)


class Schegge:
	extends Node3D
	const NOME := "schegge_soffio"
	const QUANTE := 8
	const VOLO := 0.15
	var fx: Effetti
	var chi: Entita
	var colore := Color.WHITE
	var _t := 0.0
	var _fino := 5.0
	var _via := -1.0                       # quando partono
	var _su: Entita
	var _loro: Array[MeshInstance3D] = []
	var _da: Array[Vector3] = []
	var _seme: Array[float] = []
	var _grandi: Array[Vector3] = []

	static func di(e: Entita) -> Schegge:
		return e.get_node_or_null(NOME) as Schegge if e != null else null

	static func metti(da_fx: Effetti, e: Entita, ms: float, c: Color) -> void:
		var q := di(e)
		if q != null:
			q.name = "vecchie"
			q.queue_free()
		q = Schegge.new()
		q.name = NOME
		q.fx = da_fx
		q.chi = e
		q.colore = c
		q._fino = ms / 1000.0
		q.top_level = true
		e.add_child(q)
		q.global_transform = Transform3D.IDENTITY
		q._nascono()

	func _nascono() -> void:
		var qui := chi.global_position
		for i in range(QUANTE):
			var mi := MeshInstance3D.new()
			mi.mesh = RocceRotte.sasso(i)
			mi.material_override = RocceRotte.materiale(colore)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_instance_shader_parameter("acceso", 1.7)
			mi.set_instance_shader_parameter("seme", i * 0.31)
			var a := TAU * i / QUANTE + randf_range(-0.3, 0.3)
			_da.append(Dati.suolo(qui.x + cos(a) * 2.7, qui.z + sin(a) * 2.7) - Vector3(0, 0.2, 0))
			_seme.append(randf())
			var g: float = [0.62, 0.86, 0.72, 1.0, 0.94, 0.70, 0.90, 0.60][i % 8]
			_grandi.append(Vector3(0.44, 1.45, 0.33) * g)                # lunghe e a punta: pezzi della terra che si è aperta
			mi.scale = _grandi[i]
			mi.position = _da[i]
			add_child(mi)
			_loro.append(mi)

	## Dove sta la scheggia `i`: una corona aperta in basso, di faccia a chi guarda, le punte in fuori. Incornicia chi gioca e non lo copre. Torna [punto, verso della punta].
	func _posto(i: int) -> Array:
		var cam := get_viewport().get_camera_3d()
		var destra := cam.global_basis.x if cam != null else Vector3.RIGHT
		var a := lerpf(-1.95, 1.95, i / float(QUANTE - 1)) + 0.03 * sin(_t * 2.3 + i * 1.9)
		var fuori := destra * sin(a) + Vector3.UP * cos(a)
		return [chi.global_position + Vector3(0, 1.35, 0) + fuori * (1.72 + 0.06 * sin(_t * 3.1 + i * 2.4)), fuori]

	func vai(su: Entita, fra: float) -> void:
		if _via >= 0.0:
			return
		_su = su
		_via = _t + maxf(0.0, fra - VOLO)
		name = "schegge_partite"

	func _process(dt: float) -> void:
		_t += dt
		if not is_instance_valid(chi):
			queue_free()
			return
		if _via >= 0.0 and _t >= _via:
			_partono()
			return
		if _via < 0.0 and _t > _fino:
			_cadono()
			return
		for i in range(_loro.size()):
			var k := clampf((_t - 0.02 * i) / 0.30, 0.0, 1.0)
			var u := 1.0 + 2.0 * pow(k - 1.0, 3.0) + 1.0 * pow(k - 1.0, 2.0)            # salgono, passano un poco oltre e si fermano
			var posto := _posto(i)
			_loro[i].global_position = _da[i].lerp(posto[0], u)
			# arrivano rotolando, poi si fermano a mezz'aria con la punta in fuori
			var rotola := Basis.from_euler(Vector3(_t * 9.0 + i, i * 1.3, 0.0))
			_loro[i].global_basis = rotola.slerp(Tecniche.base(posto[1]), smoothstep(0.12, 0.42, _t)) * Basis.from_scale(_grandi[i])

	func _partono() -> void:
		set_process(false)
		var dove := _su.petto() if is_instance_valid(_su) else chi.petto() + Vector3(sin(chi.r), 0, cos(chi.r)) * 3.0
		for i in range(_loro.size()):
			var mi := _loro[i]
			var da := mi.global_position
			var a := dove + Vector3(randf_range(-0.7, 0.7), randf_range(-0.8, 0.9), randf_range(-0.7, 0.7))
			var verso := Tecniche.base((a - da).normalized()) * Basis.from_scale(_grandi[i] * Vector3(0.9, 1.5, 0.9))
			var t := create_tween()
			t.tween_interval(0.016 * i)
			t.tween_method(func(k: float) -> void:
				mi.global_position = da.lerp(a, k)
				mi.global_basis = verso, 0.0, 1.0, VOLO).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_callback(func() -> void:
				mi.visible = false
				if i % 2 == 0:
					fx.schegge(a, 4, 6.0)
				fx.scintille(a, colore, 6, 5.0, 0.35, -6.0, 0.12))
		var ultimo := create_tween()
		ultimo.tween_interval(VOLO + 0.016 * _loro.size() + 0.05)
		ultimo.tween_callback(func() -> void: fx.scuoti(0.22))
		ultimo.tween_callback(queue_free)

	## Nessun colpo in tempo: tornano sassi, e cadono.
	func _cadono() -> void:
		set_process(false)
		for mi in _loro:
			var giu := Dati.suolo(mi.global_position.x, mi.global_position.z)
			var t := create_tween()
			t.tween_property(mi, "global_position", giu, 0.34).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_property(mi, "global_position", giu - Vector3(0, 0.3, 0), 0.4)
		get_tree().create_timer(0.9).timeout.connect(queue_free)


# ====================================================================== il boss va altrove
## Si raccoglie: fra `ms` stacca, fra `tot` arriva col suo colpo. `come`: balzo, carica, miraggio.
static func prepara(e: Entita, ms: float, tot: float, come: String) -> void:
	if e.corpo == null:
		return
	e.corpo.carica_colpo(tot, come != "carica")
	var pietre := SegnoTerra.di(e.corpo)
	if pietre != null:
		pietre.carica(ms)
	if come == "balzo":
		# si schiaccia sulle gambe, e quando stacca si allunga
		var c := e.corpo
		var g := c.scale
		var t := c.create_tween()
		t.tween_interval(maxf(0.05, ms / 1000.0 - 0.42))
		t.tween_property(c, "scale", g * Vector3(1.05, 0.84, 1.05), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "scale", g * Vector3(0.96, 1.08, 0.96), 0.10)
		t.tween_property(c, "scale", g, 0.30)


static func salta(fx: Effetti, e: Entita, m: Dictionary, colore: Color) -> void:
	var da := Vector2(float(m.x), float(m.z))
	var dura := maxf(0.05, float(m.ms) / 1000.0)
	var qui := Dati.suolo(da.x, da.y)
	var la := Dati.suolo(float(m.tx), float(m.tz))
	e.bx = float(m.tx)
	e.bz = float(m.tz)
	e.x = e.bx
	e.z = e.bz
	match String(m.get("c", "")):
		"miraggio":
			_svanisce(fx, e, qui, colore)
			e.scatta(da, 0.34, 0.0, 0.10)
			fx._dopo(0.10, _svanisce.bind(fx, e, la, colore))
		"carica":
			e.scatta(da, dura, 0.15)
			var n := maxi(3, int(qui.distance_to(la) / 1.8))
			for i in range(n):
				var u := (i + 0.5) / n
				var p := Dati.suolo(lerpf(qui.x, la.x, u), lerpf(qui.z, la.z, u))
				var quando := dura * pow(u, 1.0 / 1.35)
				fx._dopo(quando, fx.schegge.bind(p + Vector3(0, 0.2, 0), 7, 8.0))
				fx._dopo(quando, fx.fumo.bind(p + Vector3(0, 0.6, 0), TERRA, 5, 1.0, 0.9, 2.0, 0.5))
			fx.scuoti(0.5)
		_:
			e.scatta(da, dura, float(m.get("h", 5.0)))
			fx.lastre(qui, 2.6, 8, 1.3, 0.7)
			fx.schegge(qui + Vector3(0, 0.3, 0), 24, 12.0)
			fx.fumo(qui + Vector3(0, 0.6, 0), TERRA, 12, 2.0, 1.1, 2.4, 0.6)
			fx.scuoti(0.7)


## Sabbia o petali: la figura si disfa in un turbine, e altrove il turbine la rimette insieme.
static func _svanisce(fx: Effetti, e: Entita, dove: Vector3, colore: Color) -> void:
	if not is_instance_valid(e):
		return
	var alto := e.alta() * e.scale.y
	for k in range(3):
		fx.fumo(dove + Vector3(0, alto * (0.18 + 0.28 * k), 0), colore.darkened(0.35), 9, 1.0 + 0.2 * k, 0.8, 1.9, 0.5)
	fx._pezzi(dove + Vector3(0, alto * 0.45, 0), "", colore, 30, 0.9, Vector2(0.08, 0.22), false)
	fx.scintille(dove + Vector3(0, alto * 0.4, 0), colore.lightened(0.3), 22, 7.0, 0.7, -2.0, 0.16)


# ====================================================================== la Postura che cede
static func cede(fx: Effetti, e: Entita, ms: float) -> void:
	if e.corpo == null or e.morto:
		return
	e.corpo.cede(ms)
	var c: Color = Color(1.0, 0.80, 0.34)
	var qui := e.global_position
	var grande := clampf(e.alta() * e.scale.y / 6.0, 0.35, 1.3)
	fx.scintille(e.petto(), c, 30, 7.0, 0.6)
	var pietre := SegnoTerra.di(e.corpo)
	if pietre != null:                           # le pietre che gli girano attorno vanno a terra con lui, e si rialzano quando si rialza
		pietre.spegni()
		var lui: WeakRef = weakref(e)              # (può sparire prima di rialzarsi: una funzione che tiene il nodo si lamenterebbe)
		var loro: WeakRef = weakref(pietre)
		e.get_tree().create_timer(ms / 1000.0).timeout.connect(func() -> void:
			var chi := lui.get_ref() as Entita
			var q := loro.get_ref() as SegnoTerra
			if chi != null and not chi.morto and q != null:
				q.accendi())
	# il ginocchio batte a terra: la terra si alza attorno
	fx._dopo(0.36, func() -> void:
		if not is_instance_valid(e):
			return
		fx.schianto_polvere(qui, 3.4 * grande)
		fx.schegge(qui + Vector3(0, 0.3, 0), int(10 + 16 * grande), 5.0 + 5.0 * grande)
		fx.lastre(qui, 2.4 * grande, int(4 + 4 * grande), 0.9 * grande + 0.2, ms / 1000.0 - 0.9, Color(1.0, 0.42, 0.08))
		fx.scuoti(0.4 + 0.5 * grande))


## Il finale su chi è in ginocchio: un arco fin sopra la sua testa, e giù dall'altra parte. `segno`: fra quanti secondi il gesto arriva.
static func scala(fx: Effetti, s: Entita, su: Entita, m: Dictionary, segno: float) -> void:
	var alto := clampf(su.alta() * su.scale.y * 0.62, 2.0, 5.6)
	var dura := clampf(segno / 0.55, 0.60, 1.0)
	s.scatta(Vector2(float(m.fx), float(m.fz)), dura, alto)
	su.petto_su(minf(alto * 0.92 + 0.6, su.alta() * su.scale.y * 0.8), dura + 0.5)
	var qui := Dati.suolo(float(m.fx), float(m.fz))
	var la := Dati.suolo(float(m.tx), float(m.tz))
	fx.schegge(qui + Vector3(0, 0.1, 0), 8, 6.0)
	fx.fumo(qui + Vector3(0, 0.3, 0), TERRA, 5, 0.5, 0.7, 1.0, 0.4)
	fx._dopo(segno, func() -> void:
		if is_instance_valid(su):              # i pezzi che gli saltano via piovono attorno
			fx.schegge(su.petto(), 22, 8.0)
			fx.scintille(su.petto(), Color(1.0, 0.82, 0.45), 26, 9.0, 0.6, -10.0, 0.16)
			fx.scuoti(0.55))
	fx._dopo(dura, func() -> void:
		fx.fumo(la + Vector3(0, 0.2, 0), TERRA, 7, 0.7, 0.7, 1.1, 0.3)
		fx.schegge(la + Vector3(0, 0.1, 0), 7, 4.5)
		fx.scuoti(0.25))
