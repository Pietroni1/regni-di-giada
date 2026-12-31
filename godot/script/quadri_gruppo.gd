class_name QuadriGruppo
extends VBoxContainer
## I compagni di gruppo, a sinistra sotto il proprio riquadro: classe, nome, livello, vita e risorsa. Un clic li sceglie come
## bersaglio (le cure vanno a chi è scelto), il destro apre ciò che si può fare. Chi è disconnesso resta in grigio al suo posto.

var gioco                                     # Gioco
var _voci := {}                               # id → Compagno
var _firma := ""
var _lascia: Button
var _menu: PopupMenu
var _di := 0


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu = PopupMenu.new()
	_menu.id_pressed.connect(_scelta)
	add_child(_menu)


func aggiorna() -> void:
	var g: Dictionary = gioco.gruppo
	visible = not g.is_empty()
	if g.is_empty():
		if _firma != "":
			_svuota()
		return
	var firma := str(g.get("leader", 0))
	for m in g.get("members", []):
		firma += "|%d" % int(m.id)
	for a in g.get("off", []) if g.get("off") is Array else []:
		firma += "|" + String(a.n)
	if firma != _firma:
		_svuota()
		_firma = firma
		for m in g.get("members", []):
			if int(m.id) != gioco.mio_id:
				var c := Compagno.new()
				c.gioco = gioco
				c.capo = int(g.get("leader", 0)) == int(m.id)
				c.destro.connect(_apri_menu)
				add_child(c)
				_voci[int(m.id)] = c
		for a in g.get("off", []) if g.get("off") is Array else []:
			var c := Compagno.new()
			c.gioco = gioco
			c.assente = true
			add_child(c)
			c.metti(a)
		_lascia = Stile.pulsante("Lascia il gruppo", "Piccolo", func() -> void: Rete.manda({"t": "pleave"}))
		_lascia.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_lascia.modulate.a = 0.0
		add_child(_lascia)
	for m in g.get("members", []):
		if _voci.has(int(m.id)):
			(_voci[int(m.id)] as Compagno).metti(m)
	# «Lascia il gruppo» compare solo passandoci sopra: non serve quasi mai
	var sopra := get_global_rect().grow(6.0).has_point(get_global_mouse_position())
	_lascia.modulate.a = move_toward(_lascia.modulate.a, 1.0 if sopra else 0.0, 0.12)
	_lascia.mouse_filter = Control.MOUSE_FILTER_STOP if _lascia.modulate.a > 0.5 else Control.MOUSE_FILTER_IGNORE


func _svuota() -> void:
	for c in get_children():
		if c != _menu:
			remove_child(c)
			c.queue_free()
	_voci.clear()
	_firma = ""


func _apri_menu(id: int, nome: String) -> void:
	_di = id
	_menu.clear()
	_menu.add_item("Sussurra a " + nome, 0)
	_menu.add_item("Scambia", 1)
	_menu.add_item("Aggiungi agli amici", 2)
	if int(gioco.gruppo.get("leader", 0)) == gioco.mio_id:
		_menu.add_separator()
		_menu.add_item("Allontana dal gruppo", 3)
	_menu.set_meta("nome", nome)
	_menu.position = Vector2i(get_viewport().get_mouse_position())
	_menu.reset_size()
	_menu.popup()


func _scelta(cosa: int) -> void:
	var nome := String(_menu.get_meta("nome", ""))
	match cosa:
		0:
			gioco.hud.apri_chat()
			gioco.hud.scrivi.text = "/s %s " % nome
			gioco.hud.scrivi.caret_column = gioco.hud.scrivi.text.length()
		1: Rete.manda({"t": "scambio", "a": "chiedi", "id": _di})
		2: Rete.manda({"t": "amico", "a": "aggiungi", "n": nome})
		3: Rete.manda({"t": "pkick", "id": _di})


class Compagno:
	extends Control
	signal destro(id: int, nome: String)
	var gioco
	var capo := false
	var assente := false
	var id := 0
	var _nome := ""
	var _cls := ""
	var _liv := 0
	var _giu := false                        # caduto
	var _vita: Pezzi.Barra
	var _ris: Pezzi.Barra
	var _scelto := false
	var _sopra := false

	func _init() -> void:
		custom_minimum_size = Vector2(252, 50)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_vita = Pezzi.Barra.new(Pezzi.VITA, 15, 15)
		_vita.position = Vector2(40, 21)
		_vita.size = Vector2(204, 15)
		add_child(_vita)
		_ris = Pezzi.Barra.new(Color(0.4, 0.5, 0.9), 8, 15)
		_ris.position = Vector2(46, 38)
		_ris.size = Vector2(178, 8)
		_ris.bordo = Color(Stile.ORO, 0.25)
		add_child(_ris)
		mouse_entered.connect(func() -> void:
			_sopra = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_sopra = false
			queue_redraw())

	func metti(m: Dictionary) -> void:
		id = int(m.get("id", 0))
		var giu := int(m.get("dead", 0)) == 1
		var scelto: bool = gioco.bersaglio != null and id != 0 and gioco.bersaglio.id == id
		if _nome != String(m.n) or _liv != int(m.lvl) or giu != _giu or scelto != _scelto:
			_nome = String(m.n)
			_cls = String(m.get("cls", "lama"))
			_liv = int(m.lvl)
			_giu = giu
			_scelto = scelto
			queue_redraw()
		_vita.visible = not assente
		_ris.visible = not assente
		if assente:
			return
		var q := float(m.hp) / maxf(1.0, float(m.mhp))
		_vita.colore = Pezzi.VITA_AMICA if q >= 0.5 else (Color(0.88, 0.62, 0.18) if q >= 0.25 else Pezzi.VITA)
		_vita.allarme = not giu and q < 0.25
		_vita.metti(q)
		_ris.colore = QuadroIo.colore_risorsa(String(m.get("rt", "")))
		_ris.metti(float(m.get("res", 0)) / maxf(1.0, float(m.get("rmax", 1))))

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and not assente:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				if gioco.ents.has(id):
					gioco.bersaglio = gioco.ents[id]
				else:
					gioco.hud.avvisa("%s è troppo lontano" % _nome, true)
				accept_event()
			elif ev.button_index == MOUSE_BUTTON_RIGHT:
				destro.emit(id, _nome)
				accept_event()

	func _draw() -> void:
		var rid := get_canvas_item()
		var r := Rect2(6, 0, size.x - 6, size.y)
		# una fascia scura che svanisce verso destra: si legge sulla neve senza sembrare una finestra
		var a := 0.62 if _sopra or _scelto else 0.46
		RenderingServer.canvas_item_add_triangle_array(rid, PackedInt32Array([0, 1, 2, 0, 2, 3]), PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([Color(0.02, 0.028, 0.08, a), Color(0.02, 0.028, 0.08, 0.0), Color(0.02, 0.028, 0.08, 0.0), Color(0.02, 0.028, 0.08, a)]))
		if _scelto:
			Stile.d_linea_sfumata(rid, PackedVector2Array([Vector2(24, 0.8), Vector2(size.x, 0.8)]), PackedColorArray([Stile.ORO_CHIARO, Color(Stile.ORO, 0.0)]), 1.6)
			Stile.d_linea_sfumata(rid, PackedVector2Array([Vector2(24, size.y - 0.8), Vector2(size.x, size.y - 0.8)]), PackedColorArray([Stile.ORO_CHIARO, Color(Stile.ORO, 0.0)]), 1.6)
		var c := Vector2(21, size.y * 0.5)
		var col := Stile.classe(_cls)
		var spento := _giu or assente
		draw_circle(c, 21.0, Pezzi.BUIO, true, -1.0, true)
		draw_circle(c, 18.6, col.darkened(0.62) if not spento else Color(0.10, 0.11, 0.16), true, -1.0, true)
		draw_circle(c - Vector2(0, 4), 11.5, Color(col if not spento else Color(0.4, 0.42, 0.5), 0.18), true, -1.0, true)
		var k := 0.42 if spento else 1.0
		Emblemi.disegna(self, _cls, Rect2(c - Vector2(13, 13), Vector2(26, 26)), Color(Emblemi.LUCE, k), Color(Emblemi.MEZZO, k), Color(Emblemi.BUIO, k))
		draw_arc(c, 19.2, 0.0, TAU, 44, (Stile.ORO_CHIARO if _scelto else col.lerp(Stile.ORO_CHIARO, 0.25)) if not spento else Color(0.45, 0.48, 0.58), 1.9, true)
		var y := 16.0 if not assente else 31.0
		var l := Pezzi.scrivi(self, Vector2(48, y), _nome, 16, Stile.TESTO if not spento else Color(0.66, 0.68, 0.76), -1)
		var dopo := 48.0 + l + 8.0
		if capo:                                 # il capogruppo porta la corona
			Pezzi.rango(self, Vector2(dopo + 6.0, y - 5.5), 7.0, 2, Stile.ORO)
			dopo += 20.0
		var nota := "a terra" if _giu else ("non in linea" if assente else "")
		Pezzi.scrivi(self, Vector2(dopo, y), nota if nota != "" else str(_liv), 15, Color(1.0, 0.55, 0.45) if _giu else Stile.TESTO_3, -1)
