class_name ColloquioMissioni
extends Finestra
## Chi affida e chi riceve missioni: il nome, che cosa dice, gli obiettivi, il premio, «Accetta» o «Consegna». Se ne ha più
## d'una si apre la prima e le altre stanno chiuse sotto il loro titolo. Chi ha anche un mestiere tiene in fondo il pulsante per
## la sua finestra (`poi`, vedi Finestre.servizio).

var gioco
var missioni                           # Missioni
var _mestiere: Label
var _aperta := ""
var _m: Dictionary = {}
var _poi := Callable()                 # la finestra del suo mestiere, che aspetta la fine del dialogo
var _risposto := false                 # accettato o consegnato: si aspetta che cosa dice il server


func _init() -> void:
	super("colloquio", "", "voce", 560)
	posto = Vector2(0.5, 0.45)


func costruisci() -> void:
	_mestiere = Stile.una_riga("", 16, Stile.TESTO_3)
	titolo.add_sibling(_mestiere)
	corpo.add_theme_constant_override("separation", 8)
	chiusa.connect(func() -> void:
		_poi = Callable()
		_risposto = false)


func mostra(m: Dictionary) -> void:
	_m = m
	if _risposto:                              # la risposta a ciò che si è appena accettato o consegnato
		_risposto = false
		if _tutte().is_empty():
			_avanti()
			return
	else:
		_poi = Callable()
		Finestre.svuota(piede)
		piede.visible = false
	var nome := String(m.get("n", "")).split(" — ")
	titolo.text = nome[0]
	_mestiere.text = nome[1] if nome.size() > 1 else ""
	var tutte := _tutte()
	if not tutte.any(func(q) -> bool: return String(q[0].id) == _aperta):
		_aperta = String(tutte[0][0].id) if not tutte.is_empty() else ""
	_riempi()
	if visible:
		davanti()
	else:
		apri()


## La finestra del suo mestiere, che si apre dopo.
func poi(invito: String, apri_la: Callable) -> void:
	_poi = apri_la
	Finestre.svuota(piede)
	piede.add_child(Stile.molla())
	piede.add_child(Stile.pulsante(invito, "", _avanti))


## Il dialogo è finito: si chiude, e se c'era una finestra che aspettava tocca a lei.
func _avanti() -> void:
	var f := _poi
	chiudi()
	if f.is_valid():
		f.call()


## Accetta o consegna. Il server risponde col dialogo aggiornato; se rifiuta (borsa piena) il dialogo resta com'è.
func rispondi(id_missione: String, consegna: bool) -> void:
	_risposto = visible
	Rete.manda({"t": "mis", "a": "consegna" if consegna else "accetta", "id": id_missione, "npc": missioni._png_dialogo})


## Prima le consegne, poi la storia, poi gli incarichi: [[voce, è una consegna]].
func _tutte() -> Array:
	var out: Array = []
	for v in _m.get("consegne", []):
		out.append([v, true])
	for g in [0, 1]:
		for v in _m.get("offerte", []):
			if int(v.get("g", 0)) == g:
				out.append([v, false])
	return out


func _riempi() -> void:
	Finestre.svuota(corpo)
	var tutte := _tutte()
	if tutte.is_empty():
		corpo.add_child(Stile.testo("«Per oggi non ho altro da chiederti. Torna domani: il regno ha sempre bisogno di qualcuno.»", 18, Stile.TESTO))
		return
	for q in tutte:
		if tutte.size() > 1:
			corpo.add_child(_testata_voce(q[0], q[1]))
		if String(q[0].id) == _aperta:
			corpo.add_child(_foglio(q[0], q[1], tutte.size() == 1))


func _testata_voce(v: Dictionary, consegna: bool) -> Control:
	var c := Stile.Carta.new(46.0, Missioni.VERDE if consegna else Missioni.ORO)
	c.button_pressed = String(v.id) == _aperta
	c.pressed.connect(func() -> void:
		_aperta = String(v.id)
		_riempi())
	c.dentro.add_child(_segno("?" if consegna else "!"))
	var n := Stile.scritta(String(v.ti), 19, Missioni.VERDE if consegna else Stile.ORO_CHIARO)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.dentro.add_child(n)
	c.dentro.add_child(Stile.una_riga("Da consegnare" if consegna else ("Incarico del giorno" if int(v.get("g", 0)) == 1 else "La storia"), 15, Stile.TESTO_3))
	return c


static func _segno(quale: String) -> Control:
	var s := Control.new()
	s.custom_minimum_size = Vector2(22, 32)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void: Missioni.disegna_segno(s, quale, Vector2(11, s.size.y * 0.5 + 12.0), 25.0))
	return s


func _foglio(v: Dictionary, consegna: bool, sola: bool) -> Control:
	var p := PanelContainer.new()
	p.theme_type_variation = "Riquadro"
	var c := Stile.colonna(9)
	p.add_child(c)
	if sola:
		var h := Stile.riga(12)
		c.add_child(h)
		h.add_child(_segno("?" if consegna else "!"))
		h.add_child(Stile.titolo(String(v.ti), 25))
		if int(v.get("g", 0)) == 1:
			h.add_child(Stile.molla())
			h.add_child(Stile.una_riga("Incarico del giorno", 15, Stile.TESTO_3))
	if consegna:
		var dice := String(v.get("f", ""))
		c.add_child(Stile.testo(dice if dice != "" else "Fatto tutto quello che ti era stato chiesto. Ecco quello che ti spetta.", 18, Stile.TESTO))
	else:
		c.add_child(Stile.testo(String(v.get("d", "")), 18, Stile.TESTO))
		for o in v.get("ob", []):
			c.add_child(_da_fare(o))
	c.add_child(Pezzi.capitolo("Premio"))
	c.add_child(Missioni.premi(v, 50.0))
	var b := Stile.pulsante("Consegna" if consegna else "Accetta", "Grande", rispondi.bind(String(v.id), consegna), "ui_conferma")
	b.custom_minimum_size.x = 170
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	c.add_child(b)
	return p


## Un obiettivo ancora da prendere: il rombo, che cosa, quanti.
static func _da_fare(o: Dictionary) -> Control:
	var h := Stile.riga(10)
	var s := Control.new()
	s.custom_minimum_size = Vector2(18, 22)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void: Missioni.rombo(s, Vector2(9, 11), 5.4, Missioni.ORO, false))
	h.add_child(s)
	var t := Stile.testo(String(o.t), 17, Stile.TESTO_2)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	if int(o.n) > 1:
		h.add_child(Stile.una_riga(str(int(o.n)), 18, Missioni.ORO))
	return h
