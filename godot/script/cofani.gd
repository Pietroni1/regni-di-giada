class_name Cofani
extends Node3D
## I tre cofani del Custode Yun sui loro gradini, ferro lacca giada: ogni Prova finita in tempo incolla un foglio su tutti e tre, il lunedì quelli completi ardono e se ne apre uno solo
## (regole: server/cofani.js · dati: shared/cofani.js · uno solo: cofano.gd).
##   Cofani.accanto(yun, gioco)      quelli veri, nel villaggio, a fianco di Yun: ognuno vede i suoi
##   Cofani.Vista.new(misura)        gli stessi dentro la finestra di Yun, nel loro piccolo mondo
##   stato(m, subito)                m come il messaggio `cofani`: k i sigilli di questa settimana, p quelli dei cofani che si possono aprire (o null)
##   apri(quale, cose, a_chi)        si spalanca quello scelto e ne esce la cosa vera; gli altri due si richiudono

const ORDINE := ["ferro", "lacca", "giada"]
## Dove stanno rispetto a Yun (la sua destra è -x, il davanti +z) e come sono girati
const POSTO := Vector3(3.75, 0.0, -0.35)
const GIRATI := -0.30
const GRANDI := 1.32                        # nel villaggio, dalla visuale di chi gioca, a misura vera si perdevano

static var nel_mondo: Cofani = null

var cofani := {}
var _posti := {}
var _scena := false                         # se ne sta aprendo uno: quello che arriva intanto dal server aspetta la fine
var _poi := {}


static func accanto(yun: Entita, gioco: Node3D) -> void:
	if nel_mondo != null and is_instance_valid(nel_mondo):
		nel_mondo.queue_free()
	var c := Cofani.new()
	nel_mondo = c
	gioco.add_child(c)
	var qui := Transform3D(Basis(Vector3.UP, yun.rotation.y), yun.global_position) * Transform3D(Basis(Vector3.UP, GIRATI), POSTO)
	var p := qui.origin
	p.y = Dati.suolo(p.x, p.z).y
	c.global_transform = Transform3D(qui.basis.scaled(Vector3.ONE * GRANDI), p)
	for q: Cofano in c.cofani.values():
		q.forza = 1.15
	c.stato(gioco.cofani)
	yun.tree_exiting.connect(func() -> void:
		if is_instance_valid(c):
			c.queue_free())


func _init() -> void:
	var g := MeshInstance3D.new()
	g.mesh = Cofano.forma("gradini")
	g.material_override = Cofano.materia("gradini")
	g.scale = Vector3.ONE * Cofano.MISURA
	g.visibility_range_end = 60.0
	g.set_instance_shader_parameter("spinta", 0.0)
	add_child(g)
	var posti := Cofano.gradini()
	for i in ORDINE.size():
		var c := Cofano.new(ORDINE[i])
		c.position = Vector3(posti[i].x, posti[i].y, 0.0)
		add_child(c)
		cofani[ORDINE[i]] = c
		_posti[ORDINE[i]] = c.position


static func serve(quale: String) -> int:
	return int(Dati.gioco.COFANI[quale].n)


## Quanti fogli ha un cofano con questi sigilli.
static func fogli(quale: String, k: Array) -> int:
	return mini(k.size(), serve(quale))


## Il sigillo che decide quanto vale: 0 = non si apre.
static func vale(quale: String, k) -> int:
	return int(k[serve(quale) - 1]) if k is Array and (k as Array).size() >= serve(quale) else 0


static func da_aprire(m: Dictionary) -> bool:
	return m.get("p") is Array and not (m.p as Array).is_empty()


func stato(m: Dictionary, subito := true) -> void:
	if _scena:
		_poi = m
		return
	var si := da_aprire(m)
	var k: Array = m.p if si else m.get("k", [])
	for id: String in cofani:
		var c: Cofano = cofani[id]
		var pronto := si and vale(id, k) > 0
		c.sigilli(fogli(id, k), subito)
		c.pronto(pronto)


## Apre quello scelto. `cose`: quello che ne esce, come le voci del bottino a terra ({it, n, up, r, an}); `a_chi`: a chi vola addosso (null: svanisce). `vicino`: dentro la finestra, dove
## quello che esce viene verso chi guarda e si mette di traverso, grande. Torna quanto dura tutto.
func apri(quale: String, cose: Array, a_chi: Node3D = null, vicino := false) -> float:
	if not cofani.has(quale):
		return 0.0
	_scena = true
	_poi = {}
	var c: Cofano = cofani[quale]
	var fra := c.apri()
	for id: String in cofani:
		if id != quale:
			(cofani[id] as Cofano).richiudi(0.55 + 0.12 * ORDINE.find(id))
	var n := cose.size()
	for i in n:
		_esce(cose[i], quale, float(i) - 0.5 * float(n - 1), n, fra + 0.10 * i, a_chi, vicino)
	var fine := create_tween()
	fine.tween_interval(fra + 3.6 + 0.2 * n)
	fine.tween_callback(func() -> void:
		c.aperto = true
		c.richiudi(0.05))
	fine.tween_interval(0.5)
	fine.tween_callback(func() -> void:
		_scena = false
		if not _poi.is_empty():
			stato(_poi, false))
	return fra + 3.8 + 0.2 * n


func _esce(cosa: Dictionary, quale: String, posto: float, n: int, fra: float, a_chi: Node3D, vicino: bool) -> void:
	var arma := String(Dati.ITEMS.get(String(cosa.it), {}).get("type", "")) == "weapon"
	var o := OggettoTerra.crea(cosa)
	o.visible = false
	add_child(o)
	if vicino and o._lanterna != null:
		o._lanterna.visible = false                  # la lanterna starebbe fuori dal quadro
	var qui: Vector3 = _posti[quale]
	var su := qui + (Vector3(posto * 0.52, 0.52, 0.42) if arma else Vector3(posto * 0.52, 1.0 + 0.12 * cos(posto * 1.5), 0.42))          # un'arma esce con la punta in giù
	var grande := 0.95 if arma or n > 1 else 1.25
	o.position = qui + Vector3(posto * 0.15, 0.42, 0.05)
	o.scale = Vector3.ONE * 0.12
	var t := o.create_tween()
	t.tween_interval(fra)
	t.tween_callback(func() -> void: o.visible = true)
	t.tween_property(o, "position", su, 0.60).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(o, "scale", Vector3.ONE * grande, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if vicino:
		var alto := maxf(o._alto, 0.2)          # una cosa sola riempie il quadro, quanto è alta non conta
		var k := 1.12 if arma else (1.45 if n > 1 else clampf(0.95 / alto, 0.6, 2.6))
		var la := Vector3(qui.x * 0.45 + 0.60 * posto, 1.30 if n > 1 else 1.50 - 0.5 * alto * k, 1.75)
		if arma:                                 # gira attorno alla punta
			la = Vector3(qui.x * 0.45 - 0.60, 1.42, 1.75)
		t.tween_property(o, "position", la, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		t.parallel().tween_property(o, "scale", Vector3.ONE * k, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		t.parallel().tween_property(o, "rotation", Vector3(0.0, 0.0, -1.22) if arma else Vector3(0.10, 0.35, 0.0), 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		t.tween_property(o, "rotation:y", 0.30 if arma else 0.95, 1.5)
	else:
		t.tween_property(o, "rotation:y", 0.7, 2.0)
	t.tween_callback(func() -> void:
		o.preso(a_chi if a_chi != null and is_instance_valid(a_chi) else null, get_parent() if a_chi != null else self)
		o.queue_free())


# ------------------------------------------------------------------ dentro la finestra di Yun
class Vista:
	extends Control
	var trio: Cofani
	var _vp: SubViewport
	var _tela: TextureRect
	var _cam: Camera3D

	func _init(misura := Vector2(690, 226)) -> void:
		custom_minimum_size = misura
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vp = SubViewport.new()
		_vp.own_world_3d = true
		_vp.transparent_bg = true
		_vp.msaa_3d = Viewport.MSAA_4X
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_vp.handle_input_locally = false
		add_child(_vp)
		var amb := Environment.new()
		amb.background_mode = Environment.BG_CLEAR_COLOR
		amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		amb.ambient_light_color = Color(0.70, 0.66, 0.70)
		amb.ambient_light_energy = 0.46
		amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		amb.tonemap_white = 1.7
		_cam = Camera3D.new()
		_cam.fov = 17.0
		_cam.near = 0.3
		_cam.far = 40.0
		_cam.environment = amb
		_vp.add_child(_cam)
		for l in [[Vector3(-42, -34, 0), Color(1.0, 0.88, 0.70), 1.18], [Vector3(-16, 150, 0), Color(0.62, 0.74, 1.0), 0.9]]:
			var s := DirectionalLight3D.new()
			s.rotation_degrees = l[0]
			s.light_color = l[1]
			s.light_energy = l[2]
			_vp.add_child(s)
		trio = Cofani.new()
		_vp.add_child(trio)
		_tela = TextureRect.new()
		_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
		_tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_tela)
		resized.connect(_misura)
		visibility_changed.connect(_accendi)

	func _ready() -> void:
		_tela.texture = _vp.get_texture()
		_misura()
		_accendi()

	func _misura() -> void:
		var s := size * clampf(get_global_transform_with_canvas().get_scale().x, 1.0, 2.0)
		_vp.size = Vector2i(maxi(int(s.x), 8), maxi(int(s.y), 8))
		_guarda()

	## La visuale. A riposo i tre gradini vanno da bordo a bordo: il centro di ognuno cade a un sesto, a metà e a cinque sesti. Quando se ne apre uno (`su` = 1) va verso di lui e
	## si alza, perché quello che esce sta sopra al coperchio.
	var _su := 0.0
	var _verso := 0.0
	func _guarda() -> void:
		var largo := lerpf(4.05, 4.7, _su)
		var lontano := largo / (2.0 * tan(deg_to_rad(_cam.fov) * 0.5) * size.x / maxf(size.y, 1.0))
		var mira := Vector3(_verso * 0.55 * _su, lerpf(0.72, 0.98, _su), 0)
		_cam.look_at_from_position(Vector3(mira.x * 0.6, mira.y + 0.83 + lontano * 0.13, lontano), mira)

	func apri(quale: String, cose: Array) -> float:
		var dura := trio.apri(quale, cose, null, true)
		_verso = (trio.cofani[quale] as Cofano).position.x
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			_su = k
			_guarda(), _su, 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		t.tween_interval(maxf(dura - 1.9, 0.1))
		t.tween_method(func(k: float) -> void:
			_su = k
			_guarda(), 1.0, 0.0, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		return dura

	func _accendi() -> void:
		_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
