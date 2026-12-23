class_name PannelloTasti
extends Finestra
## I tasti del gioco (tasti.gd). Ogni azione ha due caselle: tasto principale e alternativo. Clic su una casella, poi si preme
## il comando nuovo: un tasto, anche con Maiusc / Ctrl / Alt, oppure un tasto del mouse (centrale o laterali). Se era già di
## un'altra azione le viene tolto. Esc annulla, Backspace o clic destro svuotano la casella. Le scelte si salvano subito.

const GUIDA := "Clic su una casella, poi premi il tasto nuovo: anche con Maiusc, Ctrl o Alt, o un tasto laterale del mouse. Il clic destro la svuota."
const LARGA := 124.0

var gioco
var _avviso: Label
var _lista: VBoxContainer
var _in_attesa := ""           # «id:posto» della casella che aspetta un comando
var _bottoni: Dictionary = {}  # «id:posto» → Button


func _init() -> void:
	super("tasti", "Tasti", "tastiera", 600)
	posto = Vector2(0.5, 0.35)


func costruisci() -> void:
	_lista = Stile.colonna(4)
	corpo.add_child(_lista)
	_avviso = Stile.testo(GUIDA, 16, Stile.TESTO_2)
	_avviso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_avviso.custom_minimum_size = Vector2(0, 46)
	piede.add_child(_avviso)
	var ripr := Pezzi.sicuro("Tasti di partenza", "Piccolo", "Rimetterli tutti?", func() -> void:
		Tasti.ripristina()
		_salva()
		_avviso.text = "I tasti sono tornati quelli di partenza.")
	ripr.size_flags_vertical = Control.SIZE_SHRINK_END
	piede.add_child(ripr)
	aperta.connect(func() -> void:
		_avviso.text = GUIDA
		riempi())
	chiusa.connect(func() -> void: _in_attesa = "")


func riempi() -> void:
	if _lista == null:
		return
	Finestre.svuota(_lista)
	_bottoni.clear()
	var gruppo := ""
	for a in Tasti.AZIONI:
		if String(a[2]) != gruppo:
			gruppo = String(a[2])
			var rg := Pezzi.capitolo(gruppo)
			_lista.add_child(rg)
			for cosa in ["Tasto", "Altro tasto"]:
				var e := Stile.una_riga(cosa, 15, Stile.TESTO_3, true)
				e.custom_minimum_size.x = LARGA
				rg.add_child(e)
		var id := String(a[0])
		var riga := Stile.riga(10)
		_lista.add_child(riga)
		var n := Stile.una_riga(String(a[1]), 17, Stile.TESTO)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		riga.add_child(n)
		for q in range(2):
			var chiave := "%s:%d" % [id, q]
			var b := Stile.pulsante("", "Voce", func() -> void: _comincia(chiave))
			b.custom_minimum_size = Vector2(LARGA, 32)
			b.clip_text = true
			b.focus_mode = Control.FOCUS_NONE
			b.add_theme_font_size_override("font_size", 17)
			b.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
					_svuota(chiave))
			riga.add_child(b)
			_bottoni[chiave] = b
			_aggiorna(chiave)
	_mancanti()


func _id(chiave: String) -> String:
	return chiave.get_slice(":", 0)


func _quale(chiave: String) -> int:
	return int(chiave.get_slice(":", 1))


func _aggiorna(chiave: String) -> void:
	var b: Button = _bottoni.get(chiave)
	if b == null:
		return
	var id := _id(chiave)
	var q := _quale(chiave)
	var aspetta := _in_attesa == chiave
	b.text = "Premi un tasto" if aspetta else Tasti.nome_tasto(int(Tasti.codici(id)[q]))
	var vuoto := int(Tasti.codici(id)[q]) == KEY_NONE and not aspetta
	var c := Stile.GIADA_CHIARA if aspetta else (Color(1.0, 0.82, 0.42) if Tasti.cambiata(id, q) else (Color(0.5, 0.54, 0.70) if vuoto else Stile.TESTO))
	b.add_theme_color_override("font_color", c)
	b.add_theme_color_override("font_focus_color", c)


func _comincia(chiave: String) -> void:
	var prima := _in_attesa
	_in_attesa = chiave
	if prima != "":
		_aggiorna(prima)
	_aggiorna(chiave)
	_avviso.text = "Premi il tasto per «%s»%s. Esc lascia com'era, Backspace svuota." % [_nome_azione(_id(chiave)), " (il secondo)" if _quale(chiave) == 1 else ""]


func _svuota(chiave: String) -> void:
	_in_attesa = ""
	Tasti.togli(_id(chiave), _quale(chiave))
	_salva()
	_avviso.text = "«%s»: casella svuotata." % _nome_azione(_id(chiave))
	_mancanti()


## Avvisa se qualche azione è rimasta senza nessun tasto.
func _mancanti() -> void:
	var m := Tasti.senza_tasto()
	if not m.is_empty() and not _avviso.text.contains("Senza tasto"):
		_avviso.text += "\nSenza tasto: %s." % ", ".join(m)


func _nome_azione(id: String) -> String:
	for a in Tasti.AZIONI:
		if a[0] == id:
			return String(a[1])
	return id


func _salva() -> void:
	Tasti.aggiorna_testi()
	Impostazioni.salva()
	riempi()
	if gioco != null and gioco.hud != null:
		for t in gioco.hud.tasti:
			t.queue_redraw()


func _input(ev: InputEvent) -> void:
	if _in_attesa == "" or not visible:
		super(ev)
		return
	var premuto: bool = (ev is InputEventKey and ev.pressed and not ev.echo) or (ev is InputEventMouseButton and ev.pressed)
	if not premuto:
		return
	if ev is InputEventMouseButton and not Tasti.NOMI_TOPO.has(int(ev.button_index)):
		return                     # sinistro, destro e rotella restano del gioco (e servono a cliccare un'altra casella)
	get_viewport().set_input_as_handled()
	var chiave := _in_attesa
	var id := _id(chiave)
	if ev is InputEventKey and ev.physical_keycode == KEY_ESCAPE:
		_in_attesa = ""
		_aggiorna(chiave)
		_avviso.text = GUIDA
		return
	if ev is InputEventKey and ev.physical_keycode == KEY_BACKSPACE:
		_svuota(chiave)
		return
	var k := Tasti.comando_evento(ev)
	if k == KEY_NONE:
		return                     # Maiusc, Ctrl o Alt da soli: si aspetta il tasto che li segue
	_in_attesa = ""
	var persa := Tasti.assegna(id, _quale(chiave), k)
	if persa == "!":
		_avviso.text = "Quel tasto serve già a chiudere le finestre: scegline un altro."
		_aggiorna(chiave)
		return
	_salva()
	if persa != "":
		_avviso.text = "«%s» ora è %s, tolto a «%s»." % [_nome_azione(id), Tasti.nome_tasto(k), _nome_azione(persa)]
	else:
		_avviso.text = "«%s» ora è %s." % [_nome_azione(id), Tasti.nome_tasto(k)]
	_mancanti()
