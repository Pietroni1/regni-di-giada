class_name Bottega
extends Finestra
## La bottega di un mercante: ogni oggetto col suo prezzo e, per armi e armature, quanto è meglio di quello che si indossa.
## Prima quello che si può usare; il resto si chiede con «Tutto». Si vende col clic destro sulla borsa, che si apre accanto.

var gioco
var fin                                       # Finestre
var png := 0
var vendi_comuni: Button                      # lo aggiunge sociale.gd
var _oggetti: Array = []
var _griglia: GridContainer
var _scelte: HBoxContainer
var _tutto := false
var _prezzi: Array = []                       # [Tael, prezzo, [pulsanti con la loro quantità]]
var _tael := -1
var _mestiere: Button                          # da Dama Lin: l'Erborista


func _init() -> void:
	super("negozio", "Bottega", "moneta", 630)
	posto = Vector2(0.06, 0.45)


func costruisci() -> void:
	_scelte = Stile.segmenti(["Adatti a te", "Tutto"], 0, func(i: int) -> void:
		_tutto = i == 1
		_riempi())
	corpo.add_child(_scelte)
	_griglia = GridContainer.new()
	_griglia.columns = 2
	for k in ["h_separation", "v_separation"]:
		_griglia.add_theme_constant_override(k, 8)
	corpo.add_child(_griglia)
	piede.add_child(Stile.una_riga("Per vendere: clic destro su un oggetto della borsa", 16, Stile.TESTO_3))
	piede.add_child(Stile.molla())
	_mestiere = Stile.pulsante("Impara il mestiere", "Piccolo", func() -> void: gioco.raccolta.finestra.di("erborista"))
	piede.add_child(_mestiere)


## Il mercante ha mostrato quello che ha.
func mostra(m: Dictionary) -> void:
	png = int(m.npc)
	var e = gioco.ents.get(png)
	var ruolo: Dictionary = Dati.gioco.NPC_ROLES.get(String(m.get("role", "")), {})
	_mestiere.visible = String(m.get("role", "")) == "erbe"
	titolo.text = String(e.nome) if e != null and String(e.nome) != "" else String(ruolo.get("name", "Bottega"))
	_oggetti = (m.get("items", []) as Array).filter(func(id) -> bool: return Dati.ITEMS.has(id))
	var con_pezzi := _oggetti.any(func(id) -> bool: return Oggetti.da_indossare({"id": id}))
	_scelte.visible = con_pezzi
	_tutto = not con_pezzi or (_scelte.get_child(1) as Button).button_pressed
	_riempi()
	apri()


func aggiorna() -> void:
	if not visible:
		return
	var t := int(gioco.io.get("tael", 0))
	if t == _tael:
		return
	_tael = t
	for q in _prezzi:
		(q[0] as Pezzi.Tael).metti(int(q[1]), t >= int(q[1]))
		for b in q[2]:
			(b[0] as Button).disabled = t < int(q[1]) * int(b[1])


func _riempi() -> void:
	Finestre.svuota(_griglia)
	_prezzi.clear()
	_tael = -1
	var pezzi := _oggetti.filter(func(id) -> bool:
		if _tutto:
			return true
		var s := {"id": id}
		return not Oggetti.da_indossare(s) or not Oggetti.impedimento(s).begins_with("La tua classe"))
	for id in pezzi:
		_griglia.add_child(_voce(String(id)))
	aggiorna()


func _voce(id: String) -> Control:
	var it: Dictionary = Dati.ITEMS[id]
	var s := {"id": id, "n": 1}
	var p := Voce.new()
	p.oggetto = s
	var h := Stile.riga(10)
	p.add_child(h)
	var ico := IconeOggetti.Vista.new(id, 54.0, Oggetti.rarita(s))
	ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(ico)
	var v := Stile.colonna(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var no := Oggetti.impedimento(s)
	var n := Stile.scritta(String(it.name).get_slice(" (", 0), 18, Stile.TESTO if no == "" else Stile.TESTO_3)
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(n)
	# sotto il nome: che cosa cambia rispetto a quello che si indossa, o che cosa fa
	var sotto := Stile.riga(8)
	v.add_child(sotto)
	if no != "":
		sotto.add_child(Stile.una_riga(no, 15, Oggetti.PEGGIO))
	elif Oggetti.da_indossare(s):
		var dif := Oggetti.differenze(s)
		var scritto := false
		for k in dif:
			var d := int(dif[k])
			if d != 0:
				sotto.add_child(Stile.una_riga("%s %d %s" % ["▲" if d > 0 else "▼", absi(d), String(Oggetti.VALORI[k]).to_lower()], 15, Oggetti.MEGLIO if d > 0 else Oggetti.PEGGIO))
				scritto = true
				break
		if not scritto:
			sotto.add_child(Stile.una_riga("Come quello che indossi", 15, Stile.TESTO_3))
	else:
		var breve := String(it.get("desc", "")).get_slice(". ", 0).trim_suffix(".").get_slice(" (", 0)
		if String(it.name).contains(" ("):            # «Infuso di Ginseng (piccolo)»: la misura sta con quello che fa
			breve = String(it.name).get_slice(" (", 1).trim_suffix(")").capitalize() + ": " + breve.trim_prefix("Ripristina ").trim_prefix("il ")
		var l := Stile.una_riga(breve, 15, Stile.TESTO_2)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sotto.add_child(l)
	var r := Stile.riga(5)
	v.add_child(r)
	var t := Pezzi.Tael.new(int(it.price), 17)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	var pulsanti: Array = []
	for q: int in ([1, 10] if it.get("stack", false) else [1]):
		var b := Stile.pulsante("Compra" if q == 1 else "×%d" % q, "Piccolo", func() -> void: Rete.manda({"t": "buy", "npc": png, "it": id, "n": q}), "moneta")
		b.add_theme_font_size_override("font_size", 16)
		r.add_child(b)
		pulsanti.append([b, q])
	_prezzi.append([t, int(it.price), pulsanti])
	return p


class Voce:
	extends PanelContainer
	var oggetto := {}

	func _init() -> void:
		theme_type_variation = "Riquadro"
		custom_minimum_size = Vector2(310, 84)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_force_pass_scroll_events = true

	func _get_tooltip(_p: Vector2) -> String:
		return " "

	func _make_custom_tooltip(_t: String) -> Object:
		return Oggetti.scheda(oggetto, "", false)
