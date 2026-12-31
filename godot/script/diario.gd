class_name Diario
extends Finestra
## Il diario (L): a sinistra la storia e gli incarichi del giorno, a destra la missione scelta con obiettivi, posto e premio.

var gioco
var missioni                           # Missioni
var scelta := ""                       # id della missione che si legge a destra
var _lista: VBoxContainer
var _foglio: VBoxContainer
var _cammino: Pezzi.Barra
var _abbandona: Button
var _firma := "?"
var _dove: Label
var _t := 0.0


func _init() -> void:
	super("diario", "Diario", "diario", 850, "diario")
	posto = Vector2(0.5, 0.35)


func costruisci() -> void:
	var due := Stile.riga(16)
	corpo.add_child(due)
	_lista = Stile.colonna(6)
	_lista.custom_minimum_size.x = 300
	due.add_child(_lista)
	var p := PanelContainer.new()
	p.theme_type_variation = "Riquadro"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.y = 430
	due.add_child(p)
	_foglio = Stile.colonna(9)
	p.add_child(_foglio)
	piede.add_child(Stile.una_riga("La storia", 17, Stile.TESTO_2))
	_cammino = Pezzi.Barra.new(Stile.ORO.darkened(0.12), 20, 15)
	_cammino.custom_minimum_size.x = 220
	_cammino.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	piede.add_child(_cammino)
	piede.add_child(Stile.molla())
	_abbandona = Pezzi.sicuro("Abbandona", "Piccolo", "Lasciarla davvero?", func() -> void: Rete.manda({"t": "mis", "a": "abbandona", "id": scelta}))
	piede.add_child(_abbandona)
	aperta.connect(riempi)


## Apre il diario su una missione (dal promemoria). Se è già lì, lo chiude.
func mostra_missione(id: String) -> void:
	if visible and scelta == id:
		chiudi()
		return
	scelta = id
	_firma = "?"
	if visible:
		riempi()
		davanti()
	else:
		apri()


func riempi() -> void:
	var s: Dictionary = missioni.stato
	var firma := JSON.stringify(s) + scelta
	if firma == _firma:
		return
	var aperte: Array = missioni.aperte()
	if not aperte.any(func(v) -> bool: return String(v.id) == scelta):
		scelta = String(aperte[0].id) if not aperte.is_empty() else ""
	_firma = JSON.stringify(s) + scelta
	Finestre.svuota(_lista)
	var cat := int(s.get("cat", 0))
	var tot := maxi(1, int(s.get("tot", 1)))
	_cammino.metti(float(cat) / tot, "%d di %d" % [mini(cat, tot), tot], true)
	_lista.add_child(Pezzi.capitolo("La storia"))
	var storia := aperte.filter(func(v) -> bool: return int(v.get("g", 0)) == 0)
	for v in storia:
		_lista.add_child(_scheda(v))
	var pross = s.get("pross")
	if storia.is_empty():
		if pross is Dictionary:
			_lista.add_child(_prossima(pross))
		else:
			_lista.add_child(Stile.testo("La storia, per ora, finisce qui.", 16, Stile.TESTO_3))
	_lista.add_child(Stile.spazio(4))
	var gg = s.get("gg")
	var testa := Pezzi.capitolo("Incarichi del giorno")
	if gg is Dictionary:
		testa.add_child(Stile.una_riga("%d di %d" % [int(gg.fatte), int(gg.tot)], 16, Missioni.VERDE if int(gg.fatte) >= int(gg.tot) else Stile.TESTO_2))
	_lista.add_child(testa)
	for v in aperte:
		if int(v.get("g", 0)) != 0:
			_lista.add_child(_scheda(v))
	if gg is Dictionary:
		if int(gg.get("libere", 0)) > 0:
			_lista.add_child(Stile.testo(("Un altro ti aspetta" if int(gg.libere) == 1 else "Altri %d ti aspettano" % int(gg.libere)) + " dalla Scrivana Mei, nei villaggi, o dalla Viandante Lu, nelle terre lontane.", 16, Stile.TESTO_3))
		elif int(gg.fatte) >= int(gg.tot):
			_lista.add_child(Stile.testo("Per oggi hai fatto tutto. Domani ce ne sono di nuovi.", 16, Stile.TESTO_3))
	_leggi(aperte.filter(func(v) -> bool: return String(v.id) == scelta))


func _scheda(v: Dictionary) -> Control:
	var ok := int(v.get("ok", 0)) == 1
	var storia := int(v.get("g", 0)) == 0
	var col: Color = Missioni.VERDE if ok else (Missioni.ORO if storia else Color(0.93, 0.86, 0.70))
	var c := Stile.Carta.new(56.0, Stile.ORO if storia else Stile.LUNA)
	c.button_pressed = String(v.id) == scelta
	c.pressed.connect(func() -> void:
		scelta = String(v.id)
		_firma = "?"
		riempi())
	var s := Control.new()
	s.custom_minimum_size = Vector2(16, 0)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void: Missioni.rombo(s, Vector2(8, s.size.y * 0.5), 6.0, col, storia))
	c.dentro.add_child(s)
	var t := Stile.colonna(-2)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.dentro.add_child(t)
	var n := Stile.scritta(String(v.ti), 18, Stile.ORO_CHIARO if storia else Stile.TESTO)
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_child(n)
	t.add_child(Stile.una_riga("Da riconsegnare" if ok else _conto(v), 15, col if ok else Stile.TESTO_2))
	return c


## «3 di 8», o «1 di 2 obiettivi» se sono più d'uno.
static func _conto(v: Dictionary) -> String:
	var ob: Array = v.get("ob", [])
	if ob.size() == 1:
		return "%d di %d" % [int(ob[0].p), int(ob[0].n)] if int(ob[0].n) > 1 else "Da fare"
	var fatti := ob.filter(func(o) -> bool: return int(o.p) >= int(o.n)).size()
	return "%d di %d obiettivi" % [fatti, ob.size()]


## La storia aspetta: chi ha la prossima missione, o a che livello riprende.
func _prossima(p: Dictionary) -> Control:
	var c := Stile.Carta.new(62.0, Stile.ORO, true)
	c.disabled = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Stile.colonna(-2)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	c.dentro.add_child(t)
	t.add_child(Stile.scritta(String(p.ti), 18, Stile.TESTO))
	var ora := int(p.get("ok", 0)) == 1
	t.add_child(Stile.una_riga("Parla con %s" % String(p.da) if ora else "Dal livello %d" % int(p.liv), 15, Missioni.ORO if ora else Stile.TESTO_3))
	return c


# ------------------------------------------------------------------ la missione scelta
func _leggi(quale: Array) -> void:
	Finestre.svuota(_foglio)
	_dove = null
	_abbandona.visible = not quale.is_empty()
	if quale.is_empty():
		_foglio.add_child(Stile.molla())
		_foglio.add_child(Stile.testo("Nessuna missione aperta. Chi ha qualcosa per te ha un segno d'oro sopra la testa.", 18, Stile.TESTO_2, true))
		_foglio.add_child(Stile.molla())
		return
	var v: Dictionary = quale[0]
	var ok := int(v.get("ok", 0)) == 1
	var storia := int(v.get("g", 0)) == 0
	_foglio.add_child(Stile.titolo(String(v.ti), 27))
	_foglio.add_child(Stile.una_riga("Dal livello %d" % int(v.get("liv", 1)) if storia else "Vale fino a mezzanotte", 15, Stile.TESTO_3))
	_foglio.add_child(Stile.testo(String(v.get("d", "")), 18, Stile.TESTO))
	_foglio.add_child(Stile.spazio(2))
	for o in v.get("ob", []):
		_foglio.add_child(obiettivo(o))
	_foglio.add_child(Stile.spazio(2))
	var d = v.get("dove")
	if d is Dictionary:
		var h := Stile.riga(10)
		_foglio.add_child(h)
		var e := Emblemi.Vista.new("bussola", 28)
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(e)
		_dove = Stile.testo("", 17, Missioni.VERDE if ok else Stile.TESTO_2)
		_dove.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_dove.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_dove.set_meta("p", Vector2(float(d.x), float(d.z)))
		_dove.set_meta("n", ("Torna " + Missioni.da(String(d.get("n", "")))) if ok else String(d.get("n", "")))
		h.add_child(_dove)
		h.add_child(Stile.pulsante("Sulla mappa", "Piccolo", func() -> void: gioco.mappa.mostra(Vector2(float(d.x), float(d.z)))))
		_aggiorna_dove()
	if not ok:
		_foglio.add_child(Stile.testo("Poi torna %s." % Missioni.da(String(v.get("a", ""))), 17, Stile.TESTO_2))
	_foglio.add_child(Stile.molla())
	_foglio.add_child(Pezzi.capitolo("Premio"))
	_foglio.add_child(Missioni.premi(v))


func _aggiorna_dove() -> void:
	if _dove != null:
		var t := "%s, %s" % [String(_dove.get_meta("n")), missioni.quanto_manca(_dove.get_meta("p"))]
		if _dove.text != t:
			_dove.text = t


func _process(dt: float) -> void:
	if not visible:
		return
	_t -= dt
	if _t <= 0.0:
		_t = 0.5
		_aggiorna_dove()


## Un obiettivo: il rombo (pieno se è fatto), che cosa, il conto e una barra sottile se si conta.
static func obiettivo(o: Dictionary) -> Control:
	var n := int(o.n)
	var p := int(o.get("p", 0))
	var fatto := p >= n
	var h := Stile.riga(10)
	var s := Control.new()
	s.custom_minimum_size = Vector2(18, 24)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.draw.connect(func() -> void: Missioni.rombo(s, Vector2(9, 12), 5.6, Missioni.VERDE if fatto else Stile.TESTO_2, fatto))
	h.add_child(s)
	var v := Stile.colonna(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var r := Stile.riga(10)
	v.add_child(r)
	var t := Stile.testo(String(o.t), 17, Missioni.VERDE if fatto else Stile.TESTO)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(t)
	if n > 1:
		r.add_child(Stile.una_riga("%d / %d" % [p, n], 17, Missioni.VERDE if fatto else Missioni.ORO))
		var b := Pezzi.Barra.new(Missioni.VERDE.darkened(0.25) if fatto else Stile.ORO.darkened(0.12), 7)
		b.metti(float(p) / n, "", true)
		v.add_child(b)
	return h
