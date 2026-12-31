class_name FiguraViva
extends Control
## Una figura in tre dimensioni dentro una finestra: il proprio personaggio con quello che indossa, il destriero. Si gira
## trascinandola, la rotella avvicina, doppio clic la rimette dritta. Ha un piccolo mondo suo (luce, aria, nessun terreno) e
## si disegna soltanto mentre la si vede.
##   var f := FiguraViva.new(Vector2(260, 380), Stile.regno("fenice"))
##   f.metti(personaggio, 2.5, 1.18)        la figura, quanti metri inquadrare in altezza, a che quota guardare

var colore := Stile.ORO:               # l'alone dietro la figura (il regno, la classe)
	set(v):
		if v != colore:
			colore = v
			if _dal_basso != null:
				_dal_basso.light_color = v.lerp(Color.WHITE, 0.45)
			queue_redraw()
var figura: Node3D = null
var giro := 0.42                       # come sta voltata
var giro_base := 0.42
var vicino := 1.0                      # 1 = intera … 2,4 = il volto
var _vp: SubViewport
var _vista: TextureRect
var _sopra: Control
var _cam: Camera3D
var _alto := 2.6
var _mira := 1.2
var _testa := 2.05                     # dove guardare da vicino
var _presa := false
var _dal_basso: DirectionalLight3D


func _init(misura := Vector2(260, 380), c := Stile.ORO) -> void:
	custom_minimum_size = misura
	colore = c
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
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
	amb.ambient_light_color = Color(0.60, 0.68, 0.95)
	amb.ambient_light_energy = 0.70
	amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.tonemap_white = 1.7
	_cam = Camera3D.new()
	_cam.fov = 18.0
	_cam.near = 0.3
	_cam.far = 40.0
	_cam.environment = amb
	_vp.add_child(_cam)
	# luce calda di tre quarti, un filo freddo di taglio alle spalle, un poco del colore del regno dal basso
	for l in [[Vector3(-34, -38, 0), Color(1.0, 0.93, 0.80), 1.35], [Vector3(-18, 154, 0), Color(0.55, 0.72, 1.0), 1.25], [Vector3(34, 30, 0), c.lerp(Color.WHITE, 0.45), 0.22]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_color = l[1]
		s.light_energy = l[2]
		_vp.add_child(s)
		_dal_basso = s                       # l'ultima
	_vista = TextureRect.new()
	_vista.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vista)
	_sopra = Control.new()
	_sopra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sopra.draw.connect(_disegna_sopra)
	add_child(_sopra)
	resized.connect(_misura)
	visibility_changed.connect(_accendi)


func _ready() -> void:
	_vista.texture = _vp.get_texture()
	_misura()
	_accendi()


## Mostra una figura nuova (quella di prima se ne va). `testa` = a che quota guardare quando ci si avvicina.
func metti(f: Node3D, alto := 2.6, mira := 1.2, testa := 2.05) -> void:
	if figura != null and is_instance_valid(figura):
		figura.queue_free()
	figura = f
	_alto = alto
	_mira = mira
	_testa = testa
	if f != null:
		_vp.add_child(f)
		if f is Personaggio:
			(f as Personaggio).muovi(0.0, 0.1)
	_guarda()


func _accendi() -> void:
	if not is_inside_tree():
		return
	var si := is_visible_in_tree()
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED
	if figura != null and is_instance_valid(figura):
		figura.process_mode = Node.PROCESS_MODE_INHERIT if si else Node.PROCESS_MODE_DISABLED


func _misura() -> void:
	if not is_inside_tree() or size.x < 4.0:
		return
	# tanti punti quanti ne occupa davvero sullo schermo: l'interfaccia può essere ingrandita
	var q := clampf(get_viewport().get_final_transform().get_scale().x, 1.0, 2.5)
	_vp.size = Vector2i((size * q).ceil())
	_guarda()


func _guarda() -> void:
	if not is_inside_tree():
		return
	var t := clampf((vicino - 1.0) / 1.4, 0.0, 1.0)
	var alto := lerpf(_alto, _alto * 0.30, t)
	var y := lerpf(_mira, _testa, t)
	var da := Vector3(0, y + alto * 0.055, alto * 0.5 / tan(deg_to_rad(_cam.fov * 0.5)))
	_cam.transform = Transform3D(Basis.looking_at(Vector3(0, y, 0) - da), da)
	if figura != null and is_instance_valid(figura):
		figura.rotation.y = giro


func _process(dt: float) -> void:
	if figura is Personaggio and is_visible_in_tree():
		(figura as Personaggio).muovi(0.0, dt)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_presa = ev.pressed
			if ev.double_click:
				giro = giro_base
				vicino = 1.0
				_guarda()
			accept_event()
		elif ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			vicino = clampf(vicino + (0.14 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else -0.14), 1.0, 2.4)
			_guarda()
			accept_event()
	elif ev is InputEventMouseMotion and _presa:
		giro = wrapf(giro + ev.relative.x * 0.011, -PI, PI)
		_guarda()
		accept_event()


## Il fondo: notte che si schiarisce attorno alla figura, l'anello di luna, il cerchio su cui sta in piedi.
func _draw() -> void:
	var rid := get_canvas_item()
	var r := Rect2(Vector2.ZERO, size)
	Stile.d_riempi(rid, Stile.d_smussi(r, 9.0), Color(0.030, 0.042, 0.115, 0.95), Color(0.012, 0.017, 0.052, 0.95))
	var c := Vector2(size.x * 0.5, size.y * 0.40)
	var m := minf(size.x, size.y) * 0.5
	for i in range(9):
		draw_circle(c, m * (1.02 - i * 0.10), Color(colore.lerp(Color(0.62, 0.72, 1.0), 0.45), 0.026), true, -1.0, true)
	draw_arc(c, m * 0.80, 0.0, TAU, 72, Color(Stile.LUNA, 0.16), 1.4, true)
	for k in [[-0.35, 1.35], [1.75, 3.55], [3.95, 5.60]]:              # l'anello spezzato dei tre regni
		draw_arc(c, m * 0.88, k[0], k[1], 40, Color(colore.lerp(Stile.ORO, 0.35), 0.34), 2.4, true)
	Stile.d_stelle(rid, Rect2(4, 4, size.x - 8, size.y * 0.5), 26, 7)
	var p := Vector2(size.x * 0.5, size.y * 0.905)
	for i in range(3):
		var pts := PackedVector2Array()
		for j in range(49):
			pts.append(p + Vector2(cos(TAU * j / 48.0) * m * (0.94 - i * 0.16), sin(TAU * j / 48.0) * m * (0.170 - i * 0.030)))
		if i == 0:
			Stile.d_riempi(rid, pts.slice(0, 48), Color(colore, 0.16), Color(colore, 0.03))
		draw_polyline(pts, Color(colore.lerp(Stile.ORO_CHIARO, 0.4), 0.46 - 0.13 * i), 1.6 - 0.3 * i, true)


func _disegna_sopra() -> void:
	var rid := _sopra.get_canvas_item()
	var r := Rect2(Vector2.ZERO, size)
	Stile.d_linea(rid, Stile.d_smussi(r.grow(-0.7), 9.0), Color(Stile.ORO, 0.42), 1.3, true)
