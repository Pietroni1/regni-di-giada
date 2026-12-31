class_name ElencoAmici
extends Finestra
## Gli amici (F): chi è in linea, dove e di che livello; un clic apre che cosa si può fare con lui.

var gioco
var sociale                                   # Sociale
var _campo: LineEdit
var _lista: VBoxContainer
var _quanti: Label
var _firma := "?"


func _init() -> void:
	super("amici", "Amici", "amici", 440, "amici")
	posto = Vector2(0.97, 0.30)


func costruisci() -> void:
	var h := Stile.riga(8)
	corpo.add_child(h)
	_campo = LineEdit.new()
	_campo.placeholder_text = "Nome del personaggio"
	_campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_campo.max_length = 16
	_campo.text_submitted.connect(func(_t: String) -> void: _aggiungi())
	h.add_child(_campo)
	h.add_child(Stile.pulsante("Aggiungi", "", _aggiungi))
	_lista = Stile.colonna(5)
	corpo.add_child(_lista)
	_quanti = Stile.una_riga("", 16, Stile.TESTO_3)
	piede.add_child(_quanti)
	piede.add_child(Stile.molla())
	piede.add_child(Stile.una_riga("Un clic su un amico per scrivergli o invitarlo", 15, Stile.TESTO_3))


func _aggiungi() -> void:
	var n := _campo.text.strip_edges()
	if n.is_empty():
		_campo.grab_focus()
		return
	Rete.manda({"t": "amico", "a": "aggiungi", "n": n})
	_campo.text = ""


func riempi(amici: Array) -> void:
	var firma := JSON.stringify(amici)
	if firma == _firma:
		return
	_firma = firma
	Finestre.svuota(_lista)
	if amici.is_empty():
		_lista.add_child(Stile.testo("Ancora nessuno. Scrivi un nome qui sopra, oppure seleziona un giocatore e premi «Amico».", 17, Stile.TESTO_2, true))
	var fila := amici.duplicate()
	fila.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a.get("on", 0)) != int(b.get("on", 0)):
			return int(a.get("on", 0)) > int(b.get("on", 0))
		return String(a.n).naturalnocasecmp_to(String(b.n)) < 0)
	var in_linea := 0
	for a: Dictionary in fila:
		in_linea += int(a.get("on", 0))
		_lista.add_child(_voce(a))
	_quanti.text = "%d in linea su %d" % [in_linea, amici.size()] if not amici.is_empty() else ""


func _voce(a: Dictionary) -> Control:
	var on := int(a.get("on", 0)) == 1
	var nome := String(a.n)
	var b := Stile.Carta.new(54.0, Stile.classe(String(a.get("cls", ""))) if on else Color(0.3, 0.33, 0.45))
	b.toggle_mode = false
	b.pressed.connect(func() -> void: sociale._menu_per(nome, true, b.get_screen_position() + Vector2(60, 50)))
	var t := Pezzi.Tondo.new(String(a.get("cls", "volto")) if String(a.get("cls", "")) != "" else "volto", 38.0, Stile.classe(String(a.get("cls", ""))))
	t.spento = not on
	b.dentro.add_child(t)
	var v := Stile.colonna(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.dentro.add_child(v)
	v.add_child(Stile.scritta(nome, 19, Stile.ORO_CHIARO if on else Stile.TESTO_3))
	var cosa := String(a.get("z", "")) if on else "Fuori dal mondo"
	v.add_child(Stile.una_riga(cosa, 15, Oggetti.MEGLIO if on else Stile.TESTO_3))
	if int(a.get("lvl", 0)) > 0:
		var l := Stile.scritta(str(int(a.lvl)), 21, Stile.TESTO if on else Stile.TESTO_3)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.tooltip_text = "Livello %d" % int(a.lvl)
		b.dentro.add_child(l)
	return b
