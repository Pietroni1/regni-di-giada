class_name RegistroTre
extends Finestra
## Il Registro dei Tre: la finestra della Viandante Lu dove si firma contro un Esattore (server/incursioni.js, note/incursioni.md). Tre pagine, una per ognuno: chi è, che cosa si dà in pegno,
## le sue mosse, quante volte lo si è già battuto. La quarta, quella di Tegata (note/finale.md), compare dopo la prima vittoria e la apre chi li ha battuti tutti e tre. Chi firma per primo decide quando si parte; gli altri firmano dalla stessa Viandante.

var gioco
var png := 0
var _m := {}
var _pagina := "omote"
var _sangue := false                     # come si firma: con l'inchiostro, o col sangue (solo contro chi si è già battuto)
var _schede: HBoxContainer
var _dentro: VBoxContainer
var _firme: VBoxContainer


func _init() -> void:
	super("registro", "Il Registro dei Tre", "tiranno", 860)
	posto = Vector2(0.5, 0.26)


func costruisci() -> void:
	_schede = Stile.riga(10)
	corpo.add_child(_schede)
	_dentro = Stile.colonna(8)
	corpo.add_child(_dentro)
	_firme = Stile.colonna(6)          # fuori da ciò che scorre: chi ha uno schermo basso deve vedere dove si firma
	scorri.get_parent().add_child(_firme)


func mostra(m: Dictionary) -> void:
	_m = m
	png = int(m.npc)
	if String(m.aperta) != "":
		_pagina = String(m.aperta)
		_sangue = int(m.get("sangue", 0)) == 1
	if not visible:
		apri()
	_riempi()


func _manda(azione: String) -> void:
	Rete.manda({"t": "inc", "a": azione, "npc": png, "id": _pagina, "s": 1 if _sangue else 0})


func _riempi() -> void:
	Finestre.svuota(_schede)
	for id: String in Dati.gioco.INCURSIONI:
		var d: Dictionary = Dati.gioco.INCURSIONI[id]
		if d.has("chiede") and int(_m.get("quarta", 0)) == 0:          # la pagina che non si vede ancora
			continue
		var b := Stile.pulsante("%s\n%s" % [d.chi, "" if int((_m.fatte[id] as Dictionary).n) == 0 else "chiuso %d volt%s" % [int(_m.fatte[id].n), "a" if int(_m.fatte[id].n) == 1 else "e"]], "Voce", func() -> void:
			_pagina = id
			_sangue = false
			_riempi())
		b.toggle_mode = true
		b.set_pressed_no_signal(id == _pagina)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 62
		b.disabled = String(_m.aperta) != "" and String(_m.aperta) != id
		_schede.add_child(b)
	Finestre.svuota(_dentro)
	var d: Dictionary = Dati.gioco.INCURSIONI[_pagina]
	var tinta: Color = Incursione.TINTA_SANGUE[0] if _sangue else Incursione.TINTE[_pagina][0]
	var p := PanelContainer.new()
	var st := Stile.Riquadro.new(14.0)
	st.accento = Color(tinta, 0.20)
	p.add_theme_stylebox_override("panel", st)
	_dentro.add_child(p)
	var h := Stile.riga(18)
	p.add_child(h)
	h.add_child(Ritratto.new(_pagina, tinta))
	var v := Stile.colonna(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(Stile.titolo("%s, %s" % [d.chi, d.soprannome], 30))
	v.add_child(Stile.testo("«%s»" % d.desc, 17, Stile.TESTO_2))
	v.add_child(Stile.spazio(2))
	var f: Dictionary = _m.fatte[_pagina]
	v.add_child(Stile.testo(String(Dati.gioco.INCURSIONE.sangue) if _sangue else "Firmando dai in pegno: %s. Se cadi, se lo tiene finché un compagno non lo riscatta." % d.pegno, 17, Color(1.0, 0.50, 0.42) if _sangue else Stile.ORO_CHIARO))
	var aperta := String(_m.aperta) != ""
	if (int(f.n) > 0 or _sangue) and d.has("sangue"):
		var come := Stile.segmenti(["Con l'inchiostro", "Col sangue"], 1 if _sangue else 0, func(i: int) -> void:
			_sangue = i == 1
			_riempi())
		if aperta:                                   # la pagina è aperta: si firma come ha firmato il primo
			come.modulate.a = 0.45
			come.process_mode = Node.PROCESS_MODE_DISABLED
			for b in come.find_children("*", "BaseButton", true, false):
				(b as BaseButton).disabled = true
		v.add_child(come)
	if _sangue:
		f = {"n": f.get("sn", 0), "tempo": f.get("stempo", 0), "oggi": f.get("soggi", 0)}
	var quando := "Non l'hai ancora battuto." if int(f.n) == 0 else "Il tuo tempo migliore: %d:%02d.%s" % [int(f.tempo) / 60, int(f.tempo) % 60, "  Oggi hai già preso il premio pieno." if int(f.oggi) == 1 else ""]
	v.add_child(Stile.testo("Livello %d, da soli o fino a %d. %s" % [int(d.liv), int(_m.max), quando], 16, Stile.TESTO_2))
	var griglia := GridContainer.new()
	griglia.columns = 2
	griglia.add_theme_constant_override("h_separation", 18)
	griglia.add_theme_constant_override("v_separation", 5)
	_dentro.add_child(griglia)
	for q in (d.sangue.mosse if _sangue else d.mosse):               # col sangue si dicono solo le novità: le altre chi firma le conosce già
		var c := Stile.colonna(0)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.custom_minimum_size.x = 390
		c.add_child(Stile.scritta(String(q[0]), 18, tinta.lerp(Stile.ORO_CHIARO, 0.55)))
		c.add_child(Stile.testo(String(q[1]), 15, Stile.TESTO))
		griglia.add_child(c)
	if _sangue:
		_dentro.add_child(Stile.testo("E tutte quelle di prima, una dietro l'altra. Sotto un quinto della vita comincia l'ultimo atto: «%s»." % d.sangue.fase.nome, 16, Stile.TESTO_2))
	Finestre.svuota(_firme)
	_firme.add_child(Stile.Fregio.new(12.0, Stile.ORO))
	var firme: Array = _m.firme
	var r := Stile.riga(10)
	_firme.add_child(r)
	var chi := Stile.testo("Nessuno ha ancora firmato." if firme.is_empty() else "Hanno firmato (%d): %s" % [firme.size(), ", ".join(firme.map(func(q) -> String: return "%s %d" % [q.n, int(q.lvl)]))], 17, Stile.TESTO)
	chi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(chi)
	if int(_m.mia) == 1:
		r.add_child(Stile.pulsante("Ritira la firma", "", func() -> void: _manda("ritira"), "ui_indietro"))
		if int(_m.capo) == 1:
			r.add_child(Stile.pulsante("Si comincia", "Grande", func() -> void:
				_manda("via")
				chiudi()))
		else:
			r.add_child(Stile.testo("Decide chi ha firmato per primo.", 16, Stile.TESTO_2))
	else:
		var b := Stile.pulsante("Firma", "Grande", func() -> void: _manda("firma"))
		b.disabled = int(gioco.io.get("lvl", 1)) < int(d.liv)
		r.add_child(b)
		if b.disabled:
			b.text = "Dal livello %d" % int(d.liv)
		elif d.has("chiede") and not aperta and int(_m.get("quarta", 0)) < 2:
			b.disabled = true
			b.text = "Prima gli altri tre"


## Il ritratto dell'Esattore: una fotografia della sua figura vera (texture/antico/ritratti.png, tre quadri affiancati), in cornice.
class Ritratto:
	extends Control
	static var _foto: Texture2D
	var _quale := 0
	var _tinta := Color.WHITE

	func _init(id: String, tinta: Color) -> void:
		_quale = SaleEsattori.ARENE.find(id)
		_tinta = tinta
		custom_minimum_size = Vector2(230, 230)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		if _foto == null and ResourceLoader.exists("res://texture/antico/ritratti.png"):
			_foto = load("res://texture/antico/ritratti.png")
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.02, 0.012, 0.01))
		if _foto != null:
			var l := _foto.get_height()
			draw_texture_rect_region(_foto, r.grow(-4), Rect2(_quale * l, 0, l, l))
		Stile.d_filo(get_canvas_item(), r.grow(-2), 8.0, Stile.ORO, 1.8, 0.7)
		Stile.d_angoli(get_canvas_item(), r.grow(-2), 9.0, _tinta.lerp(Stile.ORO, 0.4), 40.0)
