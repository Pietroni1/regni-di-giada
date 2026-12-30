class_name Sociale
extends Control
## Comodità sociali (server/sociale.js): scambio fra giocatori, deposito della Cassiera, amici e sussurri, clic sui nomi in
## chat, «Vendi comuni» nella bottega, pagina dei tasti. Qui si parla col server; le finestre stanno nei loro file:
## baratto.gd · deposito.gd · elenco_amici.gd · quantita.gd · pannello_tasti.gd.
## Qui non si decide nulla: si mostra lo stato che manda il server. Messaggi: `scambio`, `dep`, `amici`, `amico_on`.

var gioco
var scambio: Baratto
var deposito: Deposito
var amici: ElencoAmici
var quantita: Quantita
var tasti: PannelloTasti
var menu_nome: PopupMenu
var ultimo_sussurro := ""
var _st: Dictionary = {}               # ultimo stato dello scambio
var _dep: Array = []                   # 48 voci
var _dep_npc: int:
	get:
		return deposito.png if deposito != null else 0
var _amici: Array = []
var _amici_t := 0.0
var _nome_scelto := ""
var _bott_scambia: Button
var _bott_amico: Button
var _ogg_chat: Array = []              # oggetti collegati in chat (per la descrizione al passaggio del mouse)
var _tip_ogg: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_nome = PopupMenu.new()
	menu_nome.id_pressed.connect(_su_menu_nome)
	add_child(menu_nome)
	Rete.su("scambio", _su_scambio)
	Rete.su("dep", _su_deposito)
	Rete.su("amici", _su_amici)
	Rete.su("amico_on", func(_m: Dictionary) -> void: Suoni.suona("ui_conferma", -8.0))


## Da chiamare dopo che il gioco ha creato l'interfaccia: finestre, pulsanti aggiunti a quelle esistenti, nomi in chat.
func aggancia() -> void:
	var hud = gioco.hud
	var fin: Finestre = hud.finestre
	scambio = _finestra(Baratto.new())
	deposito = _finestra(Deposito.new())
	amici = _finestra(ElencoAmici.new())
	quantita = _finestra(Quantita.new())
	tasti = _finestra(PannelloTasti.new())
	amici.aperta.connect(func() -> void:
		_amici_t = 4.0
		Rete.manda({"t": "amici"})
		amici.riempi(_amici))
	# riquadro del bersaglio: Scambia e Amico accanto a «Invita nel gruppo»
	_bott_scambia = Stile.pulsante("Scambia", "Piccolo", func() -> void:
		if gioco.bersaglio != null:
			Rete.manda({"t": "scambio", "a": "chiedi", "id": gioco.bersaglio.id}))
	_bott_amico = Stile.pulsante("Amico", "Piccolo", func() -> void:
		if gioco.bersaglio != null:
			Rete.manda({"t": "amico", "a": "aggiungi", "n": gioco.bersaglio.nome}))
	for b: Button in [_bott_scambia, _bott_amico]:
		b.visible = false
		hud.quadro_b.pulsanti.add_child(b)
	# bottega: Vendi comuni
	var vendi := Pezzi.sicuro("Vendi comuni", "Piccolo", "Vendere tutto?", func() -> void:
		if fin.negozio_png != 0:
			Rete.manda({"t": "vendi_comuni", "npc": fin.negozio_png}))
	vendi.tooltip_text = "Vende insieme le armi e le armature comuni senza potenziamenti né gemme, e i trofei di caccia"
	fin.negozio.piede.add_child(vendi)
	# chat: nomi cliccabili, oggetti che si spiegano
	hud.chat.meta_clicked.connect(_su_nome_chat)
	hud.chat.meta_hover_started.connect(_su_ogg_sopra)
	hud.chat.meta_hover_ended.connect(_su_ogg_fuori)


func _finestra(f: Finestra) -> Finestra:
	f.set("sociale", self)
	return gioco.hud.finestre.aggiungi(f)


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null or amici == null:
		return
	var b = gioco.bersaglio
	_bott_scambia.visible = b != null and b.tipo == "p" and b != gioco.me
	_bott_amico.visible = _bott_scambia.visible
	if amici.visible:
		_amici_t -= dt
		if _amici_t <= 0.0:
			_amici_t = 4.0
			Rete.manda({"t": "amici"})
	# il deposito resta aperto solo vicino a chi lo custodisce
	if deposito.visible and deposito.png != 0:
		var e = gioco.ents.get(deposito.png)
		if e == null or Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() > 9.0:
			deposito.chiudi()


func apri_chiudi(quale: String) -> void:
	match quale:
		"amici": amici.inverti()
		"tasti": tasti.inverti()


## Chiude le finestre sociali (lo scambio si annulla). true se qualcosa era aperto.
func chiudi() -> bool:
	var era := false
	for f: Finestra in [scambio, deposito, amici, tasti, quantita]:
		if f.visible:
			f.chiudi()
			era = true
	return era


## Che cosa fa il clic destro su un oggetto della borsa quando uno scambio o il deposito sono aperti ("" = niente di speciale).
func verbo_inventario() -> String:
	if scambio != null and scambio.visible:
		return "offrilo nello scambio"
	if deposito != null and deposito.visible and deposito.png != 0:
		return "mettilo nel deposito"
	return ""


## Chiede la quantità se la pila ne ha più di una, poi chiama azione(n).
func _chiedi_quantita(titolo: String, massimo: int, azione: Callable) -> void:
	if massimo <= 1:
		azione.call(1)
		return
	quantita.chiedi(titolo, massimo, azione)


# ------------------------------------------------------------------ trascinamento (dalle caselle di queste finestre)
## Rilascio di un oggetto trascinato su una casella di queste finestre (chiamato da CasellaS).
func rilascia_su(su: CasellaS, d: Dictionary) -> void:
	var da := String(d.get("da", ""))
	var inv: Array = gioco.inv.get("inv", [])
	if su.origine == "mio_scambio" and da == "" and String(d.get("eq", "")) == "":
		_offri_da_inventario(int(d.i))
	elif su.origine == "dep":
		if da == "" and String(d.get("eq", "")) == "":
			var s = inv[int(d.i)] if int(d.i) < inv.size() else null
			_chiedi_quantita("Quanti ne depositi?", int(s.get("n", 1)) if s is Dictionary else 1, func(n: int) -> void:
				Rete.manda({"t": "dep", "a": "metti", "npc": _dep_npc, "i": int(d.i), "n": n, "s": su.indice}))
		elif da == "dep" and int(d.i) != su.indice:
			Rete.manda({"t": "dep", "a": "sposta", "npc": _dep_npc, "da": int(d.i), "a2": su.indice})


func accetta(origine: String, d: Dictionary) -> bool:
	var da := String(d.get("da", ""))
	if origine == "mio_scambio":
		return da == "" and String(d.get("eq", "")) == "" and scambio.visible
	if origine == "dep":
		return deposito.visible and (da == "dep" or (da == "" and String(d.get("eq", "")) == ""))
	return false


## Un oggetto del deposito lasciato su una casella della borsa (da Finestre.rilascia).
func da_altrove(d: Dictionary, su) -> void:
	if String(d.get("da", "")) == "dep" and su.spazio.is_empty() and _dep_npc != 0:
		var s = _dep[int(d.i)] if int(d.i) < _dep.size() else null
		_chiedi_quantita("Quanti ne ritiri?", int(s.get("n", 1)) if s is Dictionary else 1, func(n: int) -> void:
			Rete.manda({"t": "dep", "a": "prendi", "npc": _dep_npc, "s": int(d.i), "n": n, "i": su.indice}))


## Clic destro su un oggetto della borsa (Finestre.destro_borsa): con scambio o deposito aperti lo sposta lì.
## true se ha gestito il clic.
func destro_inventario(i: int) -> bool:
	var inv: Array = gioco.inv.get("inv", [])
	if i >= inv.size() or not (inv[i] is Dictionary):
		return false
	if scambio.visible:
		_offri_da_inventario(i, true)
		return true
	if deposito.visible and _dep_npc != 0:
		Rete.manda({"t": "dep", "a": "metti", "npc": _dep_npc, "i": i})
		Suoni.suona("ui_scelta")
		return true
	return false


func _offri_da_inventario(i: int, tutto := false) -> void:
	var inv: Array = gioco.inv.get("inv", [])
	var s = inv[i] if i < inv.size() else null
	if not (s is Dictionary):
		return
	if tutto:
		Rete.manda({"t": "scambio", "a": "offri", "i": i, "n": int(s.get("n", 1))})
		return
	_chiedi_quantita("Quanti ne offri?", int(s.get("n", 1)), func(n: int) -> void:
		Rete.manda({"t": "scambio", "a": "offri", "i": i, "n": n}))


func _togli_offerta(k: int) -> void:
	Rete.manda({"t": "scambio", "a": "togli", "k": k})


func _destro_deposito(i: int) -> void:
	if i < _dep.size() and _dep[i] is Dictionary and _dep_npc != 0:
		Rete.manda({"t": "dep", "a": "prendi", "npc": _dep_npc, "s": i})
		Suoni.suona("ui_scelta")


# ------------------------------------------------------------------ messaggi del server
func _su_scambio(m: Dictionary) -> void:
	match String(m.get("a", "")):
		"richiesta":
			gioco.hud.momenti.chiedi("%s ti propone uno scambio" % m.n,
					func() -> void: Rete.manda({"t": "scambio", "a": "rispondi", "ok": true}),
					func() -> void: Rete.manda({"t": "scambio", "a": "rispondi", "ok": false}), 30.0, "scambio")
		"stato":
			_st = m
			gioco.hud.momenti.ritira("scambio")
			var nuova := not scambio.visible
			scambio.mostra(m)
			if nuova:
				gioco.hud.finestre.inventario.apri()
				scambio.davanti()
				gioco.hud.finestre.aggiorna()
		"fine":
			scambio.fine()
			quantita.chiudi()
			_st = {}
			gioco.hud.momenti.ritira("scambio")
			if int(m.get("ok", 0)) == 1:
				gioco.hud.avvisa("Scambio concluso")
				Suoni.suona("moneta", -6.0)
			elif String(m.get("m", "")) != "":
				gioco.hud.avvisa("Scambio annullato: " + String(m.m), true)


func _su_deposito(m: Dictionary) -> void:
	if String(m.get("a", "")) != "stato":
		return
	_dep = m.get("slots", [])
	var nuovo := not deposito.visible
	deposito.mostra(m)
	if nuovo:
		gioco.hud.finestre.inventario.apri()
		deposito.davanti()
		gioco.hud.finestre.aggiorna()


func _su_amici(m: Dictionary) -> void:
	_amici = m.get("list", [])
	if amici != null and amici.visible:
		amici.riempi(_amici)


# ------------------------------------------------------------------ nomi in chat e menu del nome
func riga_chat(m: Dictionary) -> void:
	var canali := {"say": Color(0.95, 0.95, 0.9), "shout": Color(1.0, 0.7, 0.4), "party": Color(0.5, 0.8, 1.0), "wh": Color(0.9, 0.6, 0.95), "casa": Casata.COLORE}
	var colore: Color = canali.get(String(m.get("ch", "say")), Color.WHITE)
	var nome := String(m.get("n", "?"))
	var testo := _con_oggetti(String(m.get("m", "")).replace("[", "[lb]"))
	var riga := ""
	if String(m.get("ch", "")) == "wh":
		if m.has("to"):
			riga = "A [url=%s]%s[/url]: %s" % [m.to, m.to, testo]
		else:
			riga = "[url=%s]%s[/url] ti sussurra: %s" % [nome, nome, testo]
			ultimo_sussurro = nome
	elif String(m.get("ch", "")) == "casa" and nome == "":          # è successo qualcosa alla casata
		riga = testo
	else:
		riga = "[url=%s]%s[/url]: %s" % [nome, nome, testo]
	gioco.hud.chat.append_text("[color=#%s]%s[/color]\n" % [colore.to_html(false), riga])


## Gli oggetti collegati in chat (⟦json⟧ dal server) diventano «[Nome]» colorato; il passaggio del mouse mostra la descrizione.
func _con_oggetti(testo: String) -> String:
	if not testo.contains("⟦"):
		return testo
	var out := ""
	var pos := 0
	var rx := RegEx.create_from_string("⟦([^⟧]*)⟧")
	for r in rx.search_all(testo):
		out += testo.substr(pos, r.get_start() - pos)
		pos = r.get_end()
		var j = JSON.parse_string(r.get_string(1).uri_decode())
		if j is Dictionary and Dati.ITEMS.has(String(j.get("id", ""))):
			_ogg_chat.append(j)
			var rar := IconeOggetti.rarita(String(j.id), j)
			var nome := String(Dati.ITEMS[j.id].name)
			if int(j.get("up", 0)) > 0:
				nome += " +%d" % int(j.up)
			out += "[url=ogg:%d][color=#%s][lb]%s[rb][/color][/url]" % [_ogg_chat.size() - 1, IconeOggetti.colore_rarita(rar).to_html(false), nome]
	return out + testo.substr(pos)


func _su_ogg_sopra(meta: Variant) -> void:
	_su_ogg_fuori(meta)
	var k := String(meta)
	if not k.begins_with("ogg:"):
		return
	var i := int(k.substr(4))
	if i < 0 or i >= _ogg_chat.size():
		return
	var j: Dictionary = _ogg_chat[i]
	var p := PanelContainer.new()
	p.theme = Stile.tema()
	p.add_theme_stylebox_override("panel", Stile.tema().get_stylebox("panel", "TooltipPanel"))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Oggetti.scheda(j))
	_tip_ogg = p
	gioco.hud.finestre.add_child(p)
	var mp := get_viewport().get_mouse_position()
	p.position = Vector2(mp.x + 16.0, maxf(8.0, mp.y - 220.0))
	(func() -> void:
		if is_instance_valid(p):
			p.position.y = maxf(8.0, mp.y - p.size.y - 14.0)).call_deferred()


func _su_ogg_fuori(_meta: Variant) -> void:
	if _tip_ogg != null and is_instance_valid(_tip_ogg):
		_tip_ogg.queue_free()
	_tip_ogg = null


## Maiusc+clic su un oggetto dell'inventario: lo scrive nella chat come collegamento («[[casella]]», il server lo allega).
func link_inventario(i: int) -> bool:
	var inv: Array = gioco.inv.get("inv", [])
	if i >= inv.size() or not (inv[i] is Dictionary):
		return false
	var hud = gioco.hud
	hud.scrivi.text += "[[%d]]" % i
	hud.apri_chat()
	hud.scrivi.caret_column = hud.scrivi.text.length()
	return true


func _su_nome_chat(meta: Variant) -> void:
	if String(meta).begins_with("ogg:"):
		return
	_menu_per(String(meta), false, get_viewport().get_mouse_position())


func _menu_per(nome: String, amico: bool, pos: Vector2) -> void:
	if gioco.me != null and nome == String(gioco.me.nome):
		return
	_nome_scelto = nome
	menu_nome.clear()
	menu_nome.add_separator(nome)
	menu_nome.add_item("Sussurra", 1)
	menu_nome.add_item("Invita nel gruppo", 2)
	menu_nome.add_item("Scambia", 3)
	if amico:
		menu_nome.add_item("Togli dagli amici", 4)
	else:
		menu_nome.add_item("Aggiungi agli amici", 5)
	if gioco.casata != null and gioco.casata.posso("invita"):
		menu_nome.add_item("Invita nella casata", 6)
	menu_nome.position = Vector2i(get_viewport().get_final_transform() * pos) if not get_viewport().gui_embed_subwindows else Vector2i(pos)
	menu_nome.popup()


func _su_menu_nome(id: int) -> void:
	match id:
		1:
			gioco.hud.scrivi.text = "/s %s " % _nome_scelto
			gioco.hud.apri_chat()
			gioco.hud.scrivi.caret_column = gioco.hud.scrivi.text.length()
		2: Rete.manda({"t": "pinv", "n": _nome_scelto})
		3: Rete.manda({"t": "scambio", "a": "chiedi", "n": _nome_scelto})
		4: Rete.manda({"t": "amico", "a": "rimuovi", "n": _nome_scelto})
		5: Rete.manda({"t": "amico", "a": "aggiungi", "n": _nome_scelto})
		6: gioco.casata.manda({"a": "invita", "n": _nome_scelto})


# ------------------------------------------------------------------ copione di prova (principale.gd, comando «sociale»)
## sociale apri amici|tasti|deposito · scambia nome · offri indice [n] · conferma · tael n · aspetta_scambio · aspetta_deposito
## · deposita indice [n] · ritira casella · aspetta_amici · tasto azione codice
func copione(p: PackedStringArray) -> void:
	match p[1]:
		"apri":
			if p[2] == "deposito":
				for e: Entita in gioco.ents.values():
					if e.tipo == "n" and String(e.info.get("role", "")) == "magazziniere":
						Rete.manda({"t": "npc", "id": e.id})
						break
			else:
				apri_chiudi(p[2])
		"vai":
			# vai ruolo: GM, si porta accanto al PNG di quel ruolo più vicino
			for e: Entita in gioco.ents.values():
				if e.tipo == "n" and String(e.info.get("role", "")) == p[2]:
					Rete.manda({"t": "chat", "m": "/tp %d %d" % [int(e.x) + 1, int(e.z) + 1]})
					break
		"scambia": Rete.manda({"t": "scambio", "a": "chiedi", "n": p[2]})
		"offri":
			Rete.manda({"t": "scambio", "a": "offri", "i": int(p[2]), "n": int(p[3]) if p.size() > 3 else 1})
		"conferma": Rete.manda({"t": "scambio", "a": "conferma", "v": int(_st.get("v", 0))})
		"tael": Rete.manda({"t": "scambio", "a": "tael", "n": int(p[2])})
		"aspetta_scambio":
			var scade := Time.get_ticks_msec() + 400000
			while Time.get_ticks_msec() < scade and not (scambio.visible and not _st.is_empty()):
				await get_tree().process_frame
			await get_tree().create_timer(0.3, true, false, true).timeout
		"aspetta_offerta":
			var scade4 := Time.get_ticks_msec() + 400000
			while Time.get_ticks_msec() < scade4 and (_st.get("mio", {}).get("o", []) as Array).is_empty():
				await get_tree().process_frame
			await get_tree().create_timer(0.3, true, false, true).timeout
		"aspetta_tael":
			var scade7 := Time.get_ticks_msec() + 400000
			while Time.get_ticks_msec() < scade7 and int(_st.get("mio", {}).get("tael", 0)) <= 0:
				await get_tree().process_frame
			await get_tree().create_timer(0.3, true, false, true).timeout
		"aspetta_conferma":
			var scade5 := Time.get_ticks_msec() + 400000
			while Time.get_ticks_msec() < scade5 and int(_st.get("mio", {}).get("ok", 0)) != 1:
				await get_tree().process_frame
			await get_tree().create_timer(0.3, true, false, true).timeout
		"aspetta_deposito_pieno":
			var scade6 := Time.get_ticks_msec() + 400000
			while Time.get_ticks_msec() < scade6 and _dep.filter(func(x) -> bool: return x != null).is_empty():
				await get_tree().process_frame
			await get_tree().create_timer(0.3, true, false, true).timeout
		"aspetta_deposito":
			var scade2 := Time.get_ticks_msec() + 400000
			while Time.get_ticks_msec() < scade2 and not deposito.visible:
				await get_tree().process_frame
			await get_tree().create_timer(0.3, true, false, true).timeout
		"deposita": Rete.manda({"t": "dep", "a": "metti", "npc": _dep_npc, "i": int(p[2]), "n": int(p[3]) if p.size() > 3 else 0})
		"ritira": Rete.manda({"t": "dep", "a": "prendi", "npc": _dep_npc, "s": int(p[2])})
		"amico": Rete.manda({"t": "amico", "a": "aggiungi", "n": p[2]})
		"aspetta_amici":
			var scade3 := Time.get_ticks_msec() + 400000
			while Time.get_ticks_msec() < scade3 and _amici.is_empty():
				await get_tree().process_frame
		"cattura":
			# sociale cattura azione [posto]: la casella aspetta un comando (poi `premi` o `mouse` nel copione)
			tasti._comincia("%s:%d" % [p[2], int(p[3]) if p.size() > 3 else 0])
		"ripristina_tasti":
			Tasti.ripristina()
			tasti._salva()
		"tasto":
			# sociale tasto azione codice [posto]   (posto 1 = alternativo)
			Tasti.assegna(p[2], int(p[4]) if p.size() > 4 else 0, int(p[3]))
			tasti._salva()


# ------------------------------------------------------------------ casella con origine
class CasellaS:
	extends Casella
	var origine := ""
	var proprietario

	func _get_drag_data(p: Vector2) -> Variant:
		var d = super._get_drag_data(p)
		if d is Dictionary:
			d["da"] = origine
		return d

	func _can_drop_data(_p: Vector2, d: Variant) -> bool:
		return d is Dictionary and String(d.get("tipo", "")) == "ogg" and proprietario != null and proprietario.accetta(origine, d)

	func _drop_data(_p: Vector2, d: Variant) -> void:
		if proprietario != null:
			proprietario.rilascia_su(self, d)
