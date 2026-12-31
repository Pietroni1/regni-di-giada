class_name PaginaSegreti
extends VBoxContainer
## La pagina «Segreti» del libro delle tecniche (K): tre gradini, tre possibilità a testa, se ne tiene una (segreti.gd; server/segreti.js). Si cambia quando si vuole, purché non si stia combattendo.

const PER := {"branchi": Color(1.0, 0.60, 0.28), "duelli": Color(1.0, 0.36, 0.34), "difesa": Color(0.48, 0.74, 1.0), "mossa": Color(0.52, 0.95, 0.74), "gruppo": Color(0.76, 0.64, 1.0), "cura": Color(0.55, 1.0, 0.55)}
const CHE_COSA := ["I colpi di sempre", "Lo scatto, la presa, la pelle", "La tua mossa", "Il colpo finale"]

var gioco


func _init() -> void:
	add_theme_constant_override("separation", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func riempi(g) -> void:
	gioco = g
	Finestre.svuota(self)
	var io: Dictionary = gioco.io
	var lvl := int(io.get("lvl", 1))
	if io.get("via") == null:
		add_child(Stile.spazio(20))
		add_child(Stile.testo("I Segreti si aprono dal livello %d, a chi ha scelto una Via." % int(Segreti.gradini()[0]), 18, Stile.TESTO_2, true))
		add_child(Stile.spazio(20))
		return
	var liberi := Segreti.liberi(io, gioco.classe)
	var scelti := Segreti.scelti(io, gioco.classe)
	var ripreso := Segreti.ritrovato(io, gioco.classe)
	var sessanta := int(Dati.gioco.RITROVATO)
	if lvl >= sessanta:                  # in cima, da quando c'è: in fondo alla pagina non lo vedeva nessuno
		_riga_ritrovato(sessanta, lvl, ripreso)
	var k := 0
	for liv: int in Segreti.gradini():
		var aperto := lvl >= liv
		_testa(liv, CHE_COSA[mini(k, CHE_COSA.size() - 1)], aperto, "si apre al livello %d" % liv if not aperto else ("scegline uno" if liberi.has(liv) else ""))
		var fila := Stile.riga(9)
		add_child(fila)
		for s: Dictionary in Segreti.del_gradino(liv, gioco.classe, io.get("via")):
			var c := Carta.new()
			c.s = s
			c.pagina = self
			fila.add_child(c)
			c.ripreso = String(s.id) == ripreso
			c.riprendibile = Segreti.riprendibile(s, io, gioco.classe) and not c.ripreso
			c.prepara(aperto, scelti.has(String(s.id)), liberi.has(liv))
		k += 1
	if lvl < sessanta:
		_riga_ritrovato(sessanta, lvl, ripreso)


func _riga_ritrovato(sessanta: int, lvl: int, ripreso: String) -> void:
	_testa(sessanta, "Uno di quelli lasciati", lvl >= sessanta, "si apre al livello %d" % sessanta if lvl < sessanta else ("hai ripreso «%s»" % Segreti.tutti()[ripreso].nome if ripreso != "" else "riprendine uno, di qualunque gradino"))


## La riga di un gradino: il rombo col livello, che cosa cambia, e a destra a che punto si è.
func _testa(liv: int, titolo: String, aperto: bool, stato: String) -> void:
	var testa := Stile.riga(9)
	add_child(testa)
	var tondo := Control.new()
	tondo.custom_minimum_size = Vector2(38, 26)
	tondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tondo.draw.connect(_medaglia.bind(tondo, liv, aperto))
	testa.add_child(tondo)
	var t := Stile.scritta(titolo, 19, Stile.ORO_CHIARO if aperto else Stile.TESTO_3)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	testa.add_child(t)
	testa.add_child(Stile.molla())
	if stato != "":
		var l := Stile.una_riga(stato, 16, Stile.ORO_CHIARO if aperto else Stile.TESTO_3)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		testa.add_child(l)


static func _medaglia(ci: Control, liv: int, aperto: bool) -> void:
	var c := Vector2(19, 14)
	var o := Stile.ORO if aperto else Stile.TESTO_3
	var rid := ci.get_canvas_item()
	Stile.d_riempi(rid, Stile.d_rombo(c, 19.0, 14.0), Color(0.17, 0.21, 0.46) if aperto else Color(0.07, 0.09, 0.18), Color(0.035, 0.045, 0.13))
	Stile.d_linea(rid, Stile.d_rombo(c, 19.0, 14.0), o, 1.6, true)
	Pezzi.scrivi(ci, c + Vector2(0, 6), str(liv), 17, Stile.ORO_CHIARO if aperto else Stile.TESTO_3, 0, Stile.titoli())


static func scheda(s: Dictionary, g, scelto := false, aperto := true, ripreso := false) -> Control:
	var via = g.io.get("via") if g != null else null
	var sid := Segreti.icona(s, via)
	var righe: Array = [[String(s.desc), Stile.TESTO], ["«%s»" % s.detto, Stile.GIADA_CHIARA]]
	if not aperto:
		righe.append(["Si apre al livello %d." % int(s.liv), Stile.TESTO_3])
	elif scelto:
		righe.append(["È il tuo.", Stile.ORO])
	elif ripreso:
		righe.append(["È quello che hai ripreso: vale insieme agli altri.", Stile.GIADA_CHIARA])
	else:
		righe.append(["Un clic per tenerlo al posto dell'altro. Si cambia quando vuoi, ma non mentre combatti.", Stile.TESTO_3])
	return Pezzi.descrizione(String(s.nome), (PER[String(s.per)] as Color).lerp(Color.WHITE, 0.38), righe, Icone.Vista.new(sid, 56.0), 340.0,
		"%s  ·  %s" % [Dati.gioco.PER_SEGRETO[s.per], "vale sempre" if s.get("sempre", false) else Dati.SKILLS[sid].name])


# ------------------------------------------------------------------ una delle tre
class Carta:
	extends Button
	var s: Dictionary
	var pagina: PaginaSegreti
	var ripreso := false            # è quello ritrovato (dal 60)
	var riprendibile := false
	var _aperto := false
	var _scelto := false
	var _attende := false
	var _t := 0.0
	var _orlo: Control

	func _init() -> void:
		custom_minimum_size = Vector2(310, 100)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_mode = Control.FOCUS_NONE
		clip_contents = false

	func prepara(aperto: bool, scelto: bool, attende: bool) -> void:
		_aperto = aperto
		_scelto = scelto
		_attende = attende
		var col: Color = PaginaSegreti.PER[String(s.per)]
		var n := Stile.Targa.new(0, 0)
		n.alto = Color(0.15, 0.135, 0.20, 0.94) if scelto else (Color(0.085, 0.108, 0.255, 0.80) if aperto else Color(0.045, 0.058, 0.140, 0.70))
		n.basso = Color(0.085, 0.070, 0.115, 0.95) if scelto else (Color(0.042, 0.056, 0.150, 0.86) if aperto else Color(0.028, 0.036, 0.095, 0.75))
		n.filo = Stile.ORO_CHIARO if scelto else (Stile.GIADA_CHIARA if ripreso else Color(0.60, 0.68, 0.95, 0.30 if aperto else 0.16))
		n.spesso = 2.0 if scelto or ripreso else 1.2
		n.riflesso = 0.05 if scelto else 0.03
		n.accento = Color(col, 0.26 if scelto else (0.13 if aperto else 0.0))
		var h: Stile.Targa = Stile._copia(n)
		if aperto and not scelto:
			h.filo = Color(Stile.ORO, 0.9)
			h.riflesso = 0.09
		for k in ["normal", "disabled"]:
			add_theme_stylebox_override(k, n)
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		for k in ["hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(k, h)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if aperto and not scelto else Control.CURSOR_ARROW
		Stile.sonoro(self)
		pressed.connect(func() -> void:
			if _aperto and not _scelto:
				Rete.manda({"t": "segreto", "id": String(s.id)}))
		var m := MarginContainer.new()
		m.set_anchors_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for l in ["left", "right"]:
			m.add_theme_constant_override("margin_" + l, 10)
		for l in ["top", "bottom"]:
			m.add_theme_constant_override("margin_" + l, 6)
		add_child(m)
		var c := Stile.colonna(3)
		m.add_child(c)
		var r := Stile.riga(9)
		c.add_child(r)
		var ic := Icone.Vista.new(Segreti.icona(s, pagina.gioco.io.get("via")), 42.0)
		ic.spento = not aperto
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(ic)
		var d := Stile.colonna(-1)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.alignment = BoxContainer.ALIGNMENT_CENTER
		r.add_child(d)
		var nome := Stile.scritta(String(s.nome), 18, Stile.ORO_CHIARO if scelto else (Stile.GIADA_CHIARA if ripreso else (Stile.TESTO if aperto else Stile.TESTO_3)))
		nome.clip_text = true
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		d.add_child(nome)
		var g := Stile.riga(5)
		d.add_child(g)
		var p := Control.new()
		p.custom_minimum_size = Vector2(11, 14)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.draw.connect(func() -> void:
			Stile.d_riempi(p.get_canvas_item(), Stile.d_rombo(Vector2(5.5, 8), 5.0, 5.0), col.lightened(0.35) if _aperto else col.darkened(0.35), col.darkened(0.3) if _aperto else col.darkened(0.6)))
		g.add_child(p)
		g.add_child(Stile.una_riga(String(Dati.gioco.PER_SEGRETO[s.per]), 15, col.lerp(Color.WHITE, 0.35) if aperto else Stile.TESTO_3))
		var testo := Stile.testo(String(s.desc), 15, Stile.TESTO_2 if aperto else Stile.TESTO_3)
		testo.custom_minimum_size.x = 288
		testo.size_flags_vertical = Control.SIZE_EXPAND_FILL
		c.add_child(testo)
		_orlo = Control.new()                    # sopra a tutto: il sigillo di quello scelto, e il filo che respira finché c'è da scegliere
		_orlo.set_anchors_preset(Control.PRESET_FULL_RECT)
		_orlo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_orlo.draw.connect(_sopra)
		add_child(_orlo)
		if riprendibile:
			_riprendi()
		set_process(attende)
		# la carta è alta quanto serve al testo più lungo della fila
		c.resized.connect(func() -> void: custom_minimum_size.y = maxf(96.0, c.get_combined_minimum_size().y + 12.0))
		custom_minimum_size.y = maxf(96.0, c.get_combined_minimum_size().y + 12.0)

	## Il tasto piccolo in alto a destra: non al posto dell'altro del suo gradino, ma in più.
	func _riprendi() -> void:
		var b := Button.new()
		b.text = "riprendi"
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_color_override("font_color", Stile.GIADA_CHIARA)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		for q in [["normal", 0.10, 0.45], ["hover", 0.30, 0.95], ["pressed", 0.42, 1.0]]:
			var f := StyleBoxFlat.new()
			f.bg_color = Color(Stile.GIADA, q[1])
			f.border_color = Color(Stile.GIADA_CHIARA, q[2])
			f.set_border_width_all(1)
			f.set_corner_radius_all(3)
			f.content_margin_left = 7
			f.content_margin_right = 7
			f.content_margin_top = 0
			f.content_margin_bottom = 1
			b.add_theme_stylebox_override(q[0], f)
		b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		b.offset_right = -7
		b.offset_top = 6
		Stile.sonoro(b)
		b.pressed.connect(func() -> void: Rete.manda({"t": "segreto", "id": String(s.id), "rit": 1}))
		add_child(b)

	func _process(dt: float) -> void:
		_t += dt
		_orlo.queue_redraw()

	func _sopra() -> void:
		var rid := _orlo.get_canvas_item()
		if _attende:
			var a := 0.35 + 0.30 * sin(_t * 3.0)
			Stile.d_linea(rid, Stile.d_smussi(Rect2(Vector2.ONE, size - Vector2.ONE * 2.0), 6.0), Color(Stile.ORO_CHIARO, a), 1.6, true)
		if _scelto or ripreso:
			var c := Vector2(size.x - 17.0, 16.0)
			Stile.d_riempi(rid, Stile.d_rombo(c, 8.0, 8.0), Stile.ORO_CHIARO if _scelto else Stile.GIADA_CHIARA, Stile.ORO if _scelto else Stile.GIADA)
			Stile.d_riempi(rid, Stile.d_rombo(c, 3.6, 3.6), Color(0.55, 0.10, 0.08), Color(0.35, 0.03, 0.03))

	func _get_tooltip(_p: Vector2) -> String:
		return " "

	func _make_custom_tooltip(_x: String) -> Object:
		return PaginaSegreti.scheda(s, pagina.gioco, _scelto, _aperto, ripreso)
