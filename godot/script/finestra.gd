class_name Finestra
extends PanelContainer
## Una finestra del gioco: cornice, emblema e titolo, tasto che la apre, crocetta. Si trascina dalla testata e ricorda dov'era;
## un clic la porta davanti alle altre; Esc chiude l'ultima aperta (`Finestra.chiudi_ultima`, da gioco.gd).
##   var f := Finestra.new("inventario", "Inventario", "borsa", 520, "inventario")    id, titolo, emblema, larghezza, azione
##   f.corpo.add_child(…)            colonna che scorre soltanto se non ci sta
##   f.piede.add_child(…)            riga in fondo, sempre visibile (pulsanti, tael)
##   f.posto = Vector2(1, 0.5)       dove nasce: frazione dello spazio libero (0 0 = in alto a sinistra)
##   gioco.hud.finestre.add_child(f)  tutte le finestre stanno lì: l'ordine davanti/dietro è uno solo
##   f.apri() · f.chiudi() · f.inverti()   (anche `visible = …` fa lo stesso)

signal aperta
signal chiusa

const MARGINE := 10.0
const SOTTO := 104.0                  # la barra rapida resta sempre scoperta: ci si trascinano sopra tecniche e oggetti

static var pila: Array = []           # le finestre aperte, l'ultima è davanti

var id := ""
var posto := Vector2(0.5, 0.42)
var larga := 420.0
var testata: HBoxContainer
var titolo: Label
var scorri: Stile.Scorri
var corpo: VBoxContainer
var piede: HBoxContainer
var _spostata := false                # l'ha messa lì chi gioca
var _presa := false


func _init(chi := "", nome := "", emblema := "", largo := 420.0, azione := "") -> void:
	id = chi
	larga = largo
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	var c := Stile.Cornice.new(18.0)
	c.content_margin_top = 11.0
	add_theme_stylebox_override("panel", c)
	var v := Stile.colonna(8)
	add_child(v)
	testata = Stile.riga(10)
	testata.mouse_filter = Control.MOUSE_FILTER_STOP
	testata.custom_minimum_size = Vector2(0, 38)
	testata.gui_input.connect(_trascina)
	v.add_child(testata)
	if emblema != "":
		testata.add_child(Emblemi.Vista.new(emblema, 32))
	titolo = Stile.titolo(nome, 26)
	testata.add_child(titolo)
	testata.add_child(Stile.molla())
	if azione != "":
		var p := PanelContainer.new()
		var t := Stile.Targa.new(8, 1)
		t.smusso = 4.0
		t.filo = Color(Stile.ORO, 0.38)
		t.riflesso = 0.0
		p.add_theme_stylebox_override("panel", t)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var l := Stile.testo("", 15, Stile.TESTO_2)
		l.autowrap_mode = TextServer.AUTOWRAP_OFF
		p.add_child(l)
		Tasti.registra(l, "{%s}" % azione)
		testata.add_child(p)
	var x := Croce.new()
	x.pressed.connect(chiudi)
	testata.add_child(x)
	v.add_child(Stile.Fregio.new(9.0, Color(Stile.ORO, 0.8)))
	scorri = Stile.Scorri.new(8)
	scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo = scorri.dentro
	v.add_child(scorri)
	piede = Stile.riga(8)
	piede.visible = false
	piede.child_entered_tree.connect(func(_n: Node) -> void: piede.visible = true)
	v.add_child(piede)
	visibility_changed.connect(_vista)
	minimum_size_changed.connect(func() -> void:
		if visible:
			_sistema.call_deferred())


func apri() -> void:
	visible = true


func chiudi() -> void:
	visible = false


func inverti() -> void:
	visible = not visible


func _vista() -> void:
	pila = pila.filter(func(f) -> bool: return is_instance_valid(f) and f != self)
	if not is_inside_tree():
		return
	if visible:
		pila.append(self)
		davanti()
		_sistema()
		_sistema.call_deferred()              # le scritte che vanno a capo sanno quanto sono alte solo al fotogramma dopo
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.12)
		Suoni.suona("ui_scelta")
		aperta.emit()
	else:
		_presa = false
		Suoni.suona("ui_indietro")
		chiusa.emit()


func _exit_tree() -> void:
	pila = pila.filter(func(f) -> bool: return is_instance_valid(f) and f != self)


## Porta la finestra davanti alle altre.
func davanti() -> void:
	if get_parent() != null and get_index() != get_parent().get_child_count() - 1:
		get_parent().move_child(self, -1)
	pila.erase(self)
	pila.append(self)


func _area() -> Rect2:
	var s := get_viewport_rect().size
	return Rect2(MARGINE, MARGINE, s.x - MARGINE * 2.0, s.y - MARGINE - SOTTO)


## Misura e posto: non più alta dello spazio libero (il resto scorre), mai fuori dallo schermo.
func _sistema() -> void:
	if not is_inside_tree() or not visible:
		return
	var a := _area()
	corpo.custom_minimum_size.x = minf(larga, a.size.x - 60.0)
	scorri.entro(self, a.size.y)
	reset_size()
	if not _spostata:
		var dove = Impostazioni.posti.get(id)
		if dove is Vector2:
			_spostata = true
			position = dove
		else:
			position = a.position + (a.size - size) * posto
	position = position.clamp(a.position, a.position + (a.size - size).max(Vector2.ZERO)).round()


func _trascina(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.double_click:                         # doppio clic sulla testata: torna al suo posto
			_spostata = false
			Impostazioni.posti.erase(id)
			Impostazioni.salva()
			_sistema()
		elif _presa and not ev.pressed and _spostata:
			Impostazioni.posti[id] = position
			Impostazioni.salva()
		_presa = ev.pressed and not ev.double_click
		accept_event()
	elif ev is InputEventMouseMotion and _presa:
		var a := _area()
		_spostata = true
		position = (position + ev.relative).clamp(a.position, a.position + (a.size - size).max(Vector2.ZERO)).round()
		accept_event()


## Un clic in qualunque punto della finestra la porta davanti (se lì sopra non ce n'è già un'altra).
func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and visible and not pila.is_empty() and pila.back() != self and sopra(ev.position) == self:
		davanti()


## La finestra che si vede in un punto dello schermo (la più davanti), o null.
static func sopra(p: Vector2) -> Finestra:
	for i in range(pila.size() - 1, -1, -1):
		var f = pila[i]
		if is_instance_valid(f) and f.visible and f.get_global_rect().has_point(p):
			return f
	return null


## Chiude l'ultima finestra aperta; true se ce n'era una (per Esc).
static func chiudi_ultima() -> bool:
	for i in range(pila.size() - 1, -1, -1):
		var f = pila[i]
		if is_instance_valid(f) and f.visible:
			f.chiudi()
			return true
	return false


## Chiude tutte le finestre; true se ce n'era qualcuna.
static func chiudi_tutte() -> bool:
	var c := false
	for f in pila.duplicate():
		if is_instance_valid(f) and f.visible:
			f.chiudi()
			c = true
	return c


## La crocetta: due tratti d'oro in un rombo che si accende.
class Croce:
	extends Button

	func _init(lato := 30.0) -> void:
		custom_minimum_size = Vector2(lato, lato)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		focus_mode = Control.FOCUS_NONE
		tooltip_text = "Chiudi  (Esc)"
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(func() -> void: Suoni.suona("ui_tocco"))

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y)
		var ci := get_canvas_item()
		var sopra := is_hovered()
		Stile.d_riempi(ci, Stile.d_rombo(c, r, r), Color(0.44, 0.13, 0.15) if sopra else Color(0.13, 0.17, 0.37, 0.9), Color(0.20, 0.045, 0.075) if sopra else Color(0.06, 0.08, 0.20, 0.9))
		Stile.d_linea(ci, Stile.d_rombo(c, r, r), Stile.ORO_CHIARO if sopra else Color(Stile.ORO, 0.7), 1.3, true)
		var k := r * 0.27
		for v: float in [-1.0, 1.0]:
			draw_line(c + Vector2(-k, -k * v), c + Vector2(k, k * v), Color.WHITE if sopra else Stile.ORO_CHIARO, 2.0, true)
