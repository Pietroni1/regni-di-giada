class_name Quantita
extends Finestra
## «Quanti?»: un cursore, la cifra (che si può anche scrivere) e una risposta sola. Nasce accanto al puntatore.

var gioco
var _barra: HSlider
var _cifra: LineEdit
var _massimo: Label
var _azione := Callable()


func _init() -> void:
	super("quantita", "Quanti?", "", 300)


func costruisci() -> void:
	var h := Stile.riga(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	corpo.add_child(h)
	_cifra = LineEdit.new()
	_cifra.custom_minimum_size.x = 96
	_cifra.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cifra.max_length = 6
	_cifra.select_all_on_focus = true
	_cifra.add_theme_font_size_override("font_size", 24)
	_cifra.text_changed.connect(func(t: String) -> void:
		if t.is_valid_int():
			_barra.set_value_no_signal(clampi(int(t), 1, int(_barra.max_value))))
	_cifra.text_submitted.connect(func(_t: String) -> void: _ok())
	h.add_child(_cifra)
	_massimo = Stile.una_riga("", 18, Stile.TESTO_2)
	_massimo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(_massimo)
	_barra = HSlider.new()
	_barra.min_value = 1
	_barra.step = 1
	_barra.custom_minimum_size.y = 32
	_barra.value_changed.connect(func(x: float) -> void: _cifra.text = str(int(x)))
	corpo.add_child(_barra)
	piede.add_child(Stile.pulsante("Uno", "Piccolo", func() -> void: _barra.value = 1))
	piede.add_child(Stile.pulsante("Metà", "Piccolo", func() -> void: _barra.value = ceilf(_barra.max_value * 0.5)))
	piede.add_child(Stile.pulsante("Tutti", "Piccolo", func() -> void: _barra.value = _barra.max_value))
	piede.add_child(Stile.molla())
	piede.add_child(Stile.pulsante("Va bene", "", _ok, "ui_conferma"))


func chiedi(cosa: String, massimo: int, azione: Callable) -> void:
	titolo.text = cosa
	_azione = azione
	_barra.max_value = massimo
	_barra.set_value_no_signal(massimo)
	_cifra.text = str(massimo)
	_massimo.text = "su %d" % massimo
	_spostata = true                              # accanto al puntatore, non dov'era l'ultima volta
	position = get_viewport().get_mouse_position() - Vector2(170, 190)
	apri()
	davanti()


func _ok() -> void:
	var n := clampi(int(_cifra.text), 1, int(_barra.max_value))
	chiudi()
	if _azione.is_valid():
		_azione.call(n)
