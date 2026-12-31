class_name RiquadroChat
extends Control
## La chat in basso a sinistra: righe sul gioco senza riquadro, che svaniscono quando nessuno parla e tornano al primo
## messaggio nuovo, passandoci sopra col mouse o scrivendo. Il campo compare soltanto quando si scrive.

const LARGA := 432.0
const ALTA := 196.0
const VEGLIA := 14.0                          # secondi prima di svanire

var gioco                                     # Gioco
var testo: RichTextLabel
var scrivi: LineEdit
var _ombra: Control
var _fondo: Control
var _invito: Label
var _sveglia := VEGLIA
var _letti := 0
var _guarda := 0.0
var _pieno := 0.0                             # quanto si vede il fondo
var _riga := 23.0                             # quanto è alta una riga: si misura su quelle scritte
var _tolto := 0.0                             # quanto si accorcia in cima, per non finire sui compagni di gruppo (hud.gd)


func _init() -> void:
	custom_minimum_size = Vector2(LARGA, ALTA + 40.0)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# un'ombra che svanisce verso destra: le righe si leggono anche sul selciato al sole
	_ombra = Control.new()
	_ombra.position = Vector2(-24, -6)
	_ombra.size = Vector2(LARGA + 60, ALTA + 12)
	_ombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ombra.draw.connect(func() -> void:
		var rid := _ombra.get_canvas_item()
		var q := _ombra.size
		var buio := Color(0.006, 0.010, 0.036, 0.58)
		var meno := Color(buio, 0.40)
		var nulla := Color(buio, 0.0)
		var x := [0.0, q.x * 0.62, q.x]
		var y := [0.0, 26.0, q.y - 20.0, q.y]
		var pts := PackedVector2Array()
		var tinte := PackedColorArray()
		for j in range(4):
			for i in range(3):
				pts.append(Vector2(x[i], y[j]))
				tinte.append(nulla if i == 2 or j == 0 or j == 3 else (buio if i == 0 else meno))
		var idx := PackedInt32Array()
		for j in range(3):
			for i in range(2):
				var k := j * 3 + i
				idx.append_array([k, k + 1, k + 4, k, k + 4, k + 3])
		RenderingServer.canvas_item_add_triangle_array(rid, idx, pts, tinte))
	add_child(_ombra)
	_fondo = Control.new()
	_fondo.position = Vector2(-10, -8)
	_fondo.size = Vector2(LARGA + 20, ALTA + 14)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.draw.connect(func() -> void:
		var rid := _fondo.get_canvas_item()
		var r := Rect2(Vector2.ZERO, _fondo.size)
		Stile.d_riempi(rid, Stile.d_smussi(r, 8.0), Color(0.055, 0.070, 0.165, 0.62), Color(0.018, 0.025, 0.070, 0.80))
		Stile.d_linea(rid, Stile.d_smussi(r, 8.0), Color(Stile.ORO, 0.38), 1.1, true))
	_fondo.modulate.a = 0.0
	add_child(_fondo)
	testo = RichTextLabel.new()
	testo.bbcode_enabled = true
	testo.scroll_following = true
	testo.size = Vector2(LARGA, ALTA)
	testo.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	testo.add_theme_font_size_override("normal_font_size", 16)
	testo.add_theme_constant_override("outline_size", 5)
	testo.add_theme_constant_override("line_separation", 2)
	testo.add_theme_color_override("font_outline_color", Color(0.006, 0.010, 0.036, 0.92))
	testo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	testo.get_v_scroll_bar().modulate.a = 0.0
	add_child(testo)
	_invito = Pezzi.con_orlo(Stile.testo("", 15, Stile.TESTO_3, false, 1))
	_invito.position = Vector2(0, ALTA + 8.0)
	_invito.size = Vector2(LARGA, 22)
	add_child(_invito)
	Tasti.registra(_invito, "{chat} per scrivere")
	scrivi = LineEdit.new()
	scrivi.placeholder_text = "/s nome per sussurrare, /aiuto per i comandi"
	scrivi.max_length = 160
	scrivi.position = Vector2(-10, ALTA + 6.0)
	scrivi.size = Vector2(LARGA + 20, 36)
	scrivi.visible = false
	scrivi.focus_exited.connect(func() -> void:
		scrivi.visible = false
		_sveglia = VEGLIA * 0.5)
	add_child(scrivi)


## Quanto può essere larga (hud.gd: fra il bordo e la barra rapida).
func larga(l: float) -> void:
	size = Vector2(l, ALTA + 40.0)
	_righe_intere()
	_invito.size.x = l
	scrivi.size.x = l + 20.0
	_fondo.size.x = l + 20.0
	_fondo.queue_redraw()
	_ombra.size.x = l + 60.0
	_ombra.queue_redraw()


## Da dove può cominciare, sullo schermo: sopra c'è qualcun altro. Tre righe le tiene comunque.
func comincia(da: float) -> void:
	var t := clampf(da - position.y, 0.0, ALTA - _riga * 3.0 - 1.0)
	if absf(t - _tolto) > 0.5:
		_tolto = t
		_righe_intere()


## Un numero intero di righe: quella in cima non si vede tagliata a metà.
func _righe_intere() -> void:
	var alte := floorf((ALTA - _tolto) / _riga) * _riga
	testo.size = Vector2(size.x, alte)
	testo.position.y = ALTA - alte
	_fondo.position.y = ALTA - alte - 8.0
	_fondo.size.y = alte + 14.0
	_fondo.queue_redraw()
	_ombra.position.y = ALTA - alte - 6.0
	_ombra.size.y = alte + 12.0
	_ombra.queue_redraw()


## Il posto occupato dalle righe che si vedono.
func scritto() -> Rect2:
	return Rect2(position + testo.position, Vector2(testo.size.x, minf(testo.get_content_height(), testo.size.y)))


func apri() -> void:
	scrivi.visible = true
	_sveglia = VEGLIA
	scrivi.grab_focus()


func attiva() -> bool:
	return scrivi.visible and scrivi.has_focus()


func chiudi() -> void:
	scrivi.release_focus()
	scrivi.visible = false


func _process(dt: float) -> void:
	# un messaggio nuovo la risveglia, da qualunque parte arrivi
	_guarda -= dt
	if _guarda <= 0.0:
		_guarda = 0.2
		var n := testo.get_total_character_count()
		if n != _letti:
			_letti = n
			_sveglia = VEGLIA
			if testo.get_line_count() > 1:
				var alta := testo.get_line_offset(1) - testo.get_line_offset(0)
				if alta > 8.0 and absf(alta - _riga) > 0.1:
					_riga = alta
					_righe_intere()
	var sopra := false
	var rett := testo.get_global_rect().grow(8.0)
	if rett.has_point(get_viewport().get_mouse_position()) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		sopra = Finestra.sopra(get_viewport().get_mouse_position()) == null
	var scrive := attiva()
	if sopra or scrive:
		_sveglia = maxf(_sveglia, 5.0)
	else:
		_sveglia -= dt
	var a := clampf(_sveglia / 1.6, 0.0, 1.0)
	testo.modulate.a = a
	_ombra.modulate.a = a
	_pieno = move_toward(_pieno, 1.0 if sopra or scrive else 0.0, dt * 5.0)
	_fondo.modulate.a = _pieno
	testo.get_v_scroll_bar().modulate.a = _pieno
	_invito.visible = not scrive and a > 0.01
	_invito.modulate.a = a * (0.55 + 0.45 * _pieno)
	# quando non si vede non deve fermare i clic diretti al mondo
	var filtro := Control.MOUSE_FILTER_STOP if sopra and a > 0.3 else Control.MOUSE_FILTER_IGNORE
	if testo.mouse_filter != filtro:
		testo.mouse_filter = filtro
