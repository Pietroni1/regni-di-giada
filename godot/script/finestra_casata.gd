class_name FinestraCasata
extends Finestra
## La casata ({casata}). Chi non ne ha una, dalla Vecchia Ume, la fonda qui: nome, stemma e lo stendardo com'è, vero, che si muove. Chi ce l'ha trova due pagine: la gente (chi c'è, dove, la bacheca,
## lo stendardo che chiama) e quello che la fa crescere (gli impegni della settimana, i gradi). Lo stato lo tiene casata.gd; qui si disegna e si chiede.

var casata: Casata
var gioco
var _pagine: HBoxContainer
var _pagina := 0
var _nuova: VBoxContainer                       # fondarla, o ridisegnare lo stemma
var _senza: VBoxContainer                       # non se ne ha una e Ume non è qui
var _gente: VBoxContainer
var _cresce: VBoxContainer
var _ridisegna := false
var _detto: Label
var _firma := ""
var _nome: LineEdit
var _scelta: Array = [14, 0, 2, 4]
var _pezzi: Array = []                          # [quale dei quattro, valore, controllo]
var _mostra_telo: Vista
var _fa: Button
var _menu: PopupMenu
var _su_chi := ""
var _chiamare: Button


func _init() -> void:
	super("casata", "Casata", "regno", 820, "casata")
	posto = Vector2(0.5, 0.36)


func costruisci() -> void:
	_pagine = Stile.segmenti(["La casata", "Impegni e gradi"], 0, vai_a)
	corpo.add_child(_pagine)
	_nuova = Stile.colonna(10)
	corpo.add_child(_nuova)
	_fai_disegno()
	_senza = Stile.colonna(10)
	corpo.add_child(_senza)
	_senza.add_child(Stile.testo("Una casata è un nome in tanti: uno stemma, un forziere in comune, e uno stendardo che chiama gli altri dove sei.", 18, Stile.TESTO, true))
	_senza.add_child(Stile.testo("La si fonda dalla Vecchia Ume, davanti alla sala grande del villaggio (dal livello %d). Oppure aspetta che qualcuno ti inviti nella sua." % int(Dati.gioco.CASATA.liv), 17, Stile.TESTO_2, true))
	_gente = Stile.colonna(10)
	corpo.add_child(_gente)
	_cresce = Stile.colonna(8)
	corpo.add_child(_cresce)
	_menu = PopupMenu.new()
	_menu.id_pressed.connect(_su_menu)
	add_child(_menu)
	aperta.connect(func() -> void:
		_firma = ""
		_ridisegna = false
		_misure()
		aggiorna())


## Con l'interfaccia grande figure e stendardo si stringono: le tinte devono vedersi senza scorrere.
func _misure() -> void:
	var basso := get_viewport_rect().size.y < 760.0
	for p: Pezzo in _pezzi:
		var l := (39.0 if basso else 62.0) if p.quale < 2 else (28.0 if basso else 33.7)
		p.custom_minimum_size = Vector2(l, l)
	_mostra_telo.custom_minimum_size = Vector2(170, 290) if basso else Vector2(206, 372)
	_detto.visible = not basso


func vai_a(quale: int) -> void:
	_pagina = quale
	_ridisegna = false
	(_pagine.get_child(quale) as Button).button_pressed = true
	_firma = ""
	aggiorna()


func _process(_dt: float) -> void:
	if visible and _chiamare != null and is_instance_valid(_chiamare) and casata.ho():
		var manca := float(casata.stato.get("ad", 0)) - float(Time.get_ticks_msec() - _letto)
		_chiamare.disabled = manca > 0.0
		_chiamare.text = "Pianta lo stendardo" if manca <= 0.0 else "Stendardo fra %d:%02d" % [int(manca / 60000.0), int(manca / 1000.0) % 60]


var _letto := 0
func aggiorna() -> void:
	if not visible or casata == null:
		return
	var firma := JSON.stringify([casata.stato, casata.npc != 0, _pagina, _ridisegna])
	if firma == _firma:
		return
	_firma = firma
	_letto = Time.get_ticks_msec()
	var ho := casata.ho()
	var disegna := (not ho and casata.npc != 0) or (ho and _ridisegna and casata.npc != 0)
	_pagine.visible = ho and not disegna
	_nuova.visible = disegna
	_senza.visible = not ho and not disegna
	_gente.visible = ho and not disegna and _pagina == 0
	_cresce.visible = ho and not disegna and _pagina == 1
	titolo.text = "Casata" if not ho else String(casata.stato.n)
	Finestre.svuota(piede)
	_chiamare = null
	piede.visible = true
	if disegna:
		_nome.get_parent().visible = not ho
		if ho:
			_scelta = (casata.stato.s as Array).map(func(v) -> int: return int(v))
		_piede_disegno(ho)
		_ridipingi()
	elif ho:
		_riempi_gente() if _pagina == 0 else _riempi_crescita()
		_piede_gente()
	else:
		piede.visible = false
	_sistema.call_deferred()


# ------------------------------------------------------------------ fondarla: il disegno dello stemma
func _fai_disegno() -> void:
	_detto = Stile.testo("«Un nome solo si porta via in fretta. Uno in tanti, no: non saprebbero da chi cominciare. Scrivi.»", 17, Stile.TESTO_2, true)
	_nuova.add_child(_detto)
	var h := Stile.riga(16)
	_nuova.add_child(h)
	var q := PanelContainer.new()
	q.theme_type_variation = "Riquadro"
	h.add_child(q)
	_mostra_telo = Vista.new(Vector2(206, 372))
	q.add_child(_mostra_telo)
	var v := Stile.colonna(8)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := Stile.riga(10)
	v.add_child(n)
	n.add_child(Stile.una_riga("Il nome", 17, Stile.TESTO_2))
	_nome = LineEdit.new()
	_nome.placeholder_text = "Lame Storte, Tre Lanterne, Quelli del Pozzo…"
	_nome.max_length = int(Dati.gioco.CASATA.nome[1])
	_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nome.text_changed.connect(func(_t: String) -> void: _ridipingi())
	n.add_child(_nome)
	v.add_child(_fila("Figura", 0, Dati.gioco.CASATA.figure, 8, 62.0))
	v.add_child(_fila("Scudo", 1, Dati.gioco.CASATA.scudi, 8, 62.0))
	v.add_child(_fila("Il campo", 2, Dati.gioco.CASATA.tinte.map(func(t: Array) -> String: return t[0]), 14, 33.7))
	v.add_child(_fila("Il segno", 3, Dati.gioco.CASATA.tinte.map(func(t: Array) -> String: return t[0]), 14, 33.7))


func _fila(cosa: String, quale: int, nomi: Array, colonne: int, lato: float) -> Control:
	var v := Stile.colonna(3)
	v.add_child(Stile.una_riga(cosa, 16, Stile.TESTO_2))
	var g := GridContainer.new()
	g.columns = colonne
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 4)
	v.add_child(g)
	for i in nomi.size():
		var p := Pezzo.new()
		p.quale = quale
		p.valore = i
		p.custom_minimum_size = Vector2(lato, lato)
		p.tooltip_text = String(nomi[i])
		p.pressed.connect(func() -> void:
			_scelta[quale] = i
			if _scelta[2] == _scelta[3]:          # due volte la stessa tinta non si legge: l'altra si sposta
				_scelta[5 - quale] = (i + 1) % Dati.gioco.CASATA.tinte.size()
			_ridipingi())
		Stile.sonoro(p)
		g.add_child(p)
		_pezzi.append(p)
	return v


func scegli(s: Array, nome := "") -> void:
	_scelta = s
	if nome != "":
		_nome.text = nome
	_ridipingi()


func _ridipingi() -> void:
	for p: Pezzo in _pezzi:
		p.s = _scelta
		p.queue_redraw()
	_mostra_telo.metti({"s": _scelta, "g": 1 if not casata.ho() else int(casata.stato.g)})
	if _fa != null and is_instance_valid(_fa) and not casata.ho():
		_fa.disabled = _nome.text.strip_edges().length() < int(Dati.gioco.CASATA.nome[0])


func _piede_disegno(ho: bool) -> void:
	var costo := int(Dati.gioco.CASATA.stemma if ho else Dati.gioco.CASATA.tael)
	piede.add_child(Stile.una_riga("Il nome non si cambia più; lo stemma sì." if not ho else "Lo vedranno cambiare tutti, anche in sella.", 16, Stile.TESTO_3))
	piede.add_child(Stile.molla())
	var t := Pezzi.Tael.new(costo, 18)
	t.metti(costo, int(gioco.io.get("tael", 0)) >= costo)
	piede.add_child(t)
	if ho:
		piede.add_child(Stile.pulsante("Lascia com'è", "Piccolo", func() -> void: vai_a(0)))
	_fa = Stile.pulsante("Firma il registro" if not ho else "Ridisegna", "Grande", func() -> void:
		casata.manda({"a": "fonda", "n": _nome.text, "s": _scelta} if not casata.ho() else {"a": "stemma", "s": _scelta})
		if casata.ho():
			vai_a(0))
	piede.add_child(_fa)


# ------------------------------------------------------------------ la gente
func _riempi_gente() -> void:
	Finestre.svuota(_gente)
	var s: Dictionary = casata.stato
	_gente.add_child(_testa(s))
	# la bacheca
	var b := PanelContainer.new()
	b.theme_type_variation = "Riquadro"
	_gente.add_child(b)
	var h := Stile.riga(10)
	b.add_child(h)
	var scritto := Stile.testo(String(s.b) if String(s.b) != "" else "La bacheca è vuota.", 17, Stile.TESTO if String(s.b) != "" else Stile.TESTO_3)
	scritto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(scritto)
	if casata.posso("bacheca"):
		var campo := LineEdit.new()
		campo.max_length = int(Dati.gioco.CASATA.bacheca)
		campo.text = String(s.b)
		campo.visible = false
		campo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		campo.text_submitted.connect(func(t: String) -> void: casata.manda({"a": "bacheca", "m": t}))
		h.add_child(campo)
		var scrivi := Stile.pulsante("Scrivi", "Piccolo")
		scrivi.pressed.connect(func() -> void:
			if campo.visible:
				casata.manda({"a": "bacheca", "m": campo.text})
				return
			campo.visible = true
			scritto.visible = false
			scrivi.text = "Appendi"
			campo.grab_focus()
			campo.caret_column = campo.text.length())
		h.add_child(scrivi)
	# chi c'è
	var in_linea := 0
	for m: Dictionary in s.m:
		in_linea += int(m.on)
	_gente.add_child(Pezzi.capitolo("%d in linea su %d" % [in_linea, (s.m as Array).size()], Stile.ORO, 18))
	var g := GridContainer.new()
	g.columns = 2
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 6)
	_gente.add_child(g)
	for m: Dictionary in s.m:
		g.add_child(_membro(m))


func _testa(s: Dictionary) -> Control:
	var h := Stile.riga(16)
	h.add_child(Stemma.Vista.new(s.s, 104.0))
	var v := Stile.colonna(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var g := int(s.g)
	var gradi: Array = Dati.gioco.CASATA.gradi
	v.add_child(Stile.scritta("Grado %d" % g, 24, Stile.ORO_CHIARO))
	var barra := Pezzi.Barra.new()
	barra.colore = Color(0.86, 0.60, 0.24)
	barra.custom_minimum_size = Vector2(0, 20)
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if g < gradi.size():
		var da := float(gradi[g - 1].onori)
		var a := float(gradi[g].onori)
		barra.valore = clampf((float(s.on) - da) / (a - da), 0.0, 1.0)
		barra.testo = "%s / %s onori" % [Pezzi.migliaia(int(s.on)), Pezzi.migliaia(int(a))]
		v.add_child(barra)
		v.add_child(Stile.testo("Al grado %d: %s" % [g + 1, _minuscola(String(gradi[g].dice))], 16, Stile.TESTO_2))
	else:
		barra.valore = 1.0
		barra.testo = "%s onori" % Pezzi.migliaia(int(s.on))
		v.add_child(barra)
	return h


static func _minuscola(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


func _membro(m: Dictionary) -> Control:
	var on := int(m.on) == 1
	var io := String(m.n) == String(gioco.me.nome)
	var b := Stile.Carta.new(52.0, Stile.classe(String(m.cls)) if on else Color(0.3, 0.33, 0.45))
	b.toggle_mode = false
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 380
	if io:
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	else:
		b.pressed.connect(func() -> void: _apri_menu(m, b.get_screen_position() + Vector2(60, 48)))
	var t := Pezzi.Tondo.new(String(m.cls), 36.0, Stile.classe(String(m.cls)))
	t.spento = not on
	b.dentro.add_child(t)
	var v := Stile.colonna(-2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.dentro.add_child(v)
	v.add_child(Stile.scritta(String(m.n), 18, Stile.ORO_CHIARO if on else Stile.TESTO_3))
	var dove := String(m.get("z", "")) if on else ("Ultima volta: %s" % ForziereCasata.quando(float(m.v)) if float(m.get("v", 0)) > 0.0 else "Fuori dal mondo")
	v.add_child(Pezzi.puntini([[String(Dati.gioco.CASATA.ruoli[String(m.r)].nome), Stile.ORO if String(m.r) != "membro" else Stile.TESTO_2], [dove, Oggetti.MEGLIO if on else Stile.TESTO_3]], 15))
	var d := Stile.colonna(-3)
	d.alignment = BoxContainer.ALIGNMENT_CENTER
	b.dentro.add_child(d)
	var l := Stile.scritta(str(int(m.lvl)), 20, Stile.TESTO if on else Stile.TESTO_3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	d.add_child(l)
	var o := Stile.una_riga("%s onori" % Pezzi.migliaia(int(m.o)), 15, Stile.TESTO_3)
	o.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	d.add_child(o)
	return b


func _apri_menu(m: Dictionary, dove: Vector2) -> void:
	_su_chi = String(m.n)
	_menu.clear()
	_menu.add_separator(_su_chi)
	if int(m.on) == 1:
		_menu.add_item("Sussurra", 1)
		_menu.add_item("Invita nel gruppo", 2)
	var mio := casata.grado_ruolo(String(casata.stato.r))
	var suo := casata.grado_ruolo(String(m.r))
	if casata.posso("ruoli") and mio > suo:
		_menu.add_item("Fallo anziano" if String(m.r) == "membro" else "Riportalo membro", 3)
		_menu.add_item("Passagli il comando", 4)
	if casata.posso("manda") and mio > suo:
		_menu.add_separator()
		_menu.add_item("Mandalo via", 5)
	_menu.set_meta("ruolo", "anziano" if String(m.r) == "membro" else "membro")
	_menu.position = Vector2i(get_viewport().get_final_transform() * dove) if not get_viewport().gui_embed_subwindows else Vector2i(dove)
	_menu.popup()


func _su_menu(id: int) -> void:
	match id:
		1:
			gioco.hud.scrivi.text = "/s %s " % _su_chi
			gioco.hud.apri_chat()
			gioco.hud.scrivi.caret_column = gioco.hud.scrivi.text.length()
		2: Rete.manda({"t": "pinv", "n": _su_chi})
		3: casata.manda({"a": "ruolo", "n": _su_chi, "r": String(_menu.get_meta("ruolo"))})
		4: casata.manda({"a": "capo", "n": _su_chi})
		5: casata.manda({"a": "manda", "n": _su_chi})


func _piede_gente() -> void:
	if casata.posso("invita"):
		var campo := LineEdit.new()
		campo.placeholder_text = "Nome"
		campo.max_length = 16
		campo.custom_minimum_size.x = 130
		campo.text_submitted.connect(func(t: String) -> void: _invita(campo, t))
		piede.add_child(campo)
		piede.add_child(Stile.pulsante("Invita", "Piccolo", func() -> void: _invita(campo, campo.text)))
	if casata.npc != 0:
		piede.add_child(Stile.pulsante("Forziere", "Piccolo", func() -> void: casata.manda({"a": "forziere"})))
		if casata.posso("stemma"):
			piede.add_child(Stile.pulsante("Stemma", "Piccolo", func() -> void:
				_ridisegna = true
				_firma = ""
				aggiorna()))
	if casata.posso("chiavi"):
		var tutti := String(casata.stato.pr) != "anziani"
		var k := Stile.pulsante("Chiavi: tutti" if tutti else "Chiavi: anziani", "Piccolo", func() -> void: casata.manda({"a": "chiavi", "v": "anziani" if tutti else "tutti"}))
		k.tooltip_text = "Chi può prendere dal forziere. Metterci qualcosa lo possono sempre tutti."
		piede.add_child(k)
	piede.add_child(Stile.molla())
	var ultimo := (casata.stato.m as Array).size() == 1
	piede.add_child(Pezzi.sicuro("Sciogli" if ultimo else "Esci", "Piccolo", "Davvero?", func() -> void: casata.manda({"a": "esci"})))
	_chiamare = Stile.pulsante("Pianta lo stendardo", "", func() -> void: casata.manda({"a": "aduna"}))
	_chiamare.tooltip_text = "Lo pianti dove sei: gli altri in linea possono arrivare accanto a te."
	piede.add_child(_chiamare)


func _invita(campo: LineEdit, nome: String) -> void:
	if nome.strip_edges() == "":
		campo.grab_focus()
		return
	casata.manda({"a": "invita", "n": nome.strip_edges()})
	campo.text = ""


# ------------------------------------------------------------------ impegni e gradi
func _riempi_crescita() -> void:
	Finestre.svuota(_cresce)
	var s: Dictionary = casata.stato
	var imp: Dictionary = s.imp
	_cresce.add_child(Pezzi.capitolo("Gli impegni della settimana  ·  altri %s" % PaginaCofani.fra_quanto(float(imp.fine)), Stile.ORO, 18))
	for v: Dictionary in imp.l:
		_cresce.add_child(_impegno(v))
	var tutti := int(imp.tutti) == 1
	var P: Dictionary = Dati.gioco.CASATA.premi.tutti
	var h := Stile.riga(8)
	h.add_child(Stile.una_riga("Tutti e tre: nel forziere anche" if not tutti else "Tutti e tre: Ume ha messo nel forziere", 16, Missioni.VERDE if tutti else Stile.TESTO_2))
	for o: Array in P.oggetti:
		h.add_child(PaginaCofani.Cosa.new({"id": String(o[0]), "n": int(o[1])}, 34.0))
	h.add_child(Pezzi.Tael.new(int(P.tael), 16))
	_cresce.add_child(h)
	_cresce.add_child(Pezzi.capitolo("I gradi", Stile.ORO, 18))
	var g := int(s.g)
	var gradi: Array = Dati.gioco.CASATA.gradi
	for i in gradi.size():
		var r := Stile.riga(10)
		var c := Stile.ORO_CHIARO if i + 1 == g else (Stile.TESTO_2 if i + 1 < g else Stile.TESTO_3)
		var n := Stile.scritta(str(i + 1), 18, c, true)
		n.custom_minimum_size.x = 30
		r.add_child(n)
		var t := Stile.testo(String(gradi[i].dice), 16, c)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(t)
		var o := Stile.una_riga(Pezzi.migliaia(int(gradi[i].onori)) if i > 0 else "", 15, c)
		o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(o)
		_cresce.add_child(r)


func _impegno(v: Dictionary) -> Control:
	var fatto := int(v.v) >= int(v.n)
	var p := PanelContainer.new()
	p.theme_type_variation = "Riquadro"
	var h := Stile.riga(12)
	p.add_child(h)
	var c := Stile.colonna(4)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(c)
	c.add_child(Stile.testo(String(Dati.gioco.CASATA.impegni[String(v.k)]).replace("{n}", str(int(v.n))), 18, Missioni.VERDE if fatto else Stile.TESTO))
	var b := Pezzi.Barra.new()
	b.colore = Missioni.VERDE.darkened(0.25) if fatto else Color(0.78, 0.52, 0.24)
	b.custom_minimum_size = Vector2(0, 17)
	b.valore = clampf(float(v.v) / maxf(1.0, float(v.n)), 0.0, 1.0)
	b.testo = "Mantenuto" if fatto else ("%d / %d" % [int(v.v), int(v.n)] if String(v.k) != "sigillo" else ("La più alta: +%d" % int(v.v) if int(v.v) > 0 else "Ancora niente"))
	c.add_child(b)
	var P: Dictionary = Dati.gioco.CASATA.premi.uno
	for o: Array in P.oggetti:
		h.add_child(PaginaCofani.Cosa.new({"id": String(o[0]), "n": int(o[1])}, 36.0))
	h.add_child(Pezzi.Tael.new(int(P.tael), 16))
	return p


# ------------------------------------------------------------------ una scelta del disegno: una figura, uno scudo, una tinta
class Pezzo:
	extends Button
	var quale := 0
	var valore := 0
	var s: Array = [0, 0, 2, 4]

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		for k in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			add_theme_stylebox_override(k, StyleBoxEmpty.new())
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var mio := int(s[quale]) == valore
		if quale >= 2:
			draw_rect(r.grow(-2.0), Stemma.tinta(valore))
		else:
			draw_rect(r, Color(0.0, 0.0, 0.0, 0.34))
			var t: Array = s.duplicate()
			t[quale] = valore
			if quale == 0:
				draw_texture_rect_region(Stemma.TAVOLA, r.grow(-5.0), Stemma._cella(valore), Color(Stile.ORO_CHIARO, 1.0 if mio else 0.62))
			else:
				Stemma.disegna(self, r.grow(-4.0), t, 1.0 if mio else 0.75, false)
		if mio or is_hovered():
			draw_rect(r.grow(-0.5), Color(Stile.ORO_CHIARO, 1.0 if mio else 0.5), false, 2.0 if mio else 1.0)


# ------------------------------------------------------------------ lo stendardo vero, dentro la finestra
class Vista:
	extends Control
	var _vp: SubViewport
	var _tela: TextureRect
	var _v: Vessillo

	func _init(misura: Vector2) -> void:
		custom_minimum_size = misura
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vp = SubViewport.new()
		_vp.own_world_3d = true
		_vp.transparent_bg = true
		_vp.msaa_3d = Viewport.MSAA_4X
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_vp.handle_input_locally = false
		add_child(_vp)
		var amb := Environment.new()
		amb.background_mode = Environment.BG_CLEAR_COLOR
		amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		amb.ambient_light_color = Color(0.74, 0.70, 0.70)
		amb.ambient_light_energy = 0.75
		amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		amb.tonemap_white = 1.7
		var cam := Camera3D.new()
		cam.fov = 20.0
		cam.environment = amb
		_vp.add_child(cam)
		cam.look_at_from_position(Vector3(0.9, 2.90, 9.7), Vector3(0.0, 2.68, 0.0))
		for l in [[Vector3(-36, -30, 0), Color(1.0, 0.92, 0.80), 1.35], [Vector3(-14, 150, 0), Color(0.62, 0.74, 1.0), 0.9]]:
			var s := DirectionalLight3D.new()
			s.rotation_degrees = l[0]
			s.light_color = l[1]
			s.light_energy = l[2]
			_vp.add_child(s)
		_v = Vessillo.crea({"s": [0, 0, 2, 4], "g": 1}, "piantato")
		_vp.add_child(_v)
		_tela = TextureRect.new()
		_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
		_tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_tela)
		resized.connect(_misura)
		visibility_changed.connect(_accendi)

	func _ready() -> void:
		_tela.texture = _vp.get_texture()
		_misura()
		_accendi()

	func metti(c: Dictionary) -> void:
		_v.vesti(c)

	func _misura() -> void:
		var s := size * clampf(get_global_transform_with_canvas().get_scale().x, 1.0, 2.0)
		_vp.size = Vector2i(maxi(int(s.x), 8), maxi(int(s.y), 8))

	func _accendi() -> void:
		_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED
