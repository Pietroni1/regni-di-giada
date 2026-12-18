class_name Hud
extends CanvasLayer
## Interfaccia di gioco: riquadri del giocatore e del bersaglio, barra rapida, chat, targhette sopra le teste.

const ORO := Color(0.86, 0.72, 0.40)
const SFONDO := Color(0.06, 0.05, 0.05, 0.82)
const RUOLI := {"accumulo": Color(0.35, 0.80, 0.40), "medio": Color(0.90, 0.75, 0.30), "potente": Color(0.90, 0.28, 0.22), "interr": Color(0.40, 0.70, 1.0), "scatto": Color(0.75, 0.55, 1.0), "pot": Color(1.0, 0.62, 0.25), "aura": Color(1.0, 0.62, 0.25), "gen": Color(0.35, 0.80, 0.40), "pesante": Color(0.90, 0.28, 0.22), "risveglio": Color(1.0, 0.85, 0.3)}
const NOMI_RUOLO := {"accumulo": "Colpo base", "medio": "Scarico", "potente": "Colpo finale", "interr": "Interruzione", "scatto": "Scatto", "pot": "Potenziamento", "aura": "Aura", "gen": "Generatore", "pesante": "Scarico pesante", "risveglio": "Risveglio"}


## Ruolo di una tecnica per l'interfaccia (tacca colorata sotto il tasto, titolo nella finestra Abilità).
static func ruolo_di(sk: Dictionary) -> String:
	if sk.get("interrupt", false):
		return "interr"
	if sk.get("scatto", false):
		return "scatto"
	if sk.get("aura", false):
		return "aura"
	if sk.get("risveglio", false):
		return "risveglio"
	if sk.get("potenziamento", false):
		return "pot"
	# kit a generatore e scarichi (Ombra): chi spende risorsa per dare Punti genera, chi costa Punti scarica
	var ruolo := String(sk.get("ruolo", ""))
	if ruolo == "accumulo" and sk.has("cost") and sk.has("pts"):
		return "gen"
	if ruolo == "potente" and sk.has("ptsCost"):
		return "pesante"
	return ruolo

var gioco                       # Gioco (non tipizzato per evitare il riferimento circolare)
var radice: Control
var nome_io: Label
var vita: ProgressBar
var vita_txt: Label
var risorsa: ProgressBar
var risorsa_txt: Label
var punti: Label
var slancio: HBoxContainer
var serie: Label                # serie di uccisioni: «Serie ×N»
var suprema: ProgressBar
var suprema_txt: Label
var riq_bersaglio: PanelContainer
var nome_b: Label
var vita_b: ProgressBar
var vita_b_txt: Label
var postura_b: ProgressBar
var tasti: Array = []
var lancio: ProgressBar
var lancio_txt: Label
var chat: RichTextLabel
var scrivi: LineEdit
var avviso: Label
var zona: Label
var morte: PanelContainer
var targhette: Control
var finestre: Finestre
var minimappa: Control
var riq_gruppo: VBoxContainer
var riq_prova: PanelContainer
var txt_prova: Label
var riq_invito: PanelContainer
var txt_invito: Label
var bott_invita: Button
var _firma_gruppo := ""
var riq_effetti: HBoxContainer
var riq_effetti_b: HBoxContainer
var esperienza: ProgressBar
var esperienza_txt: Label
var bott_qui: Button
var bott_villaggio: Button
var bott_falo: Button                # rinascita al fuoco scelto (solo se il server la offre: messaggio `dead` con `falo`)
var _firma_effetti := ""
var _firma_effetti_b := ""
var lancio_b: ProgressBar
var lancio_b_txt: Label
var numeri: Array = []          # numeri di danno che salgono: {p: Vector3, t: String, c: Color, eta: float, g: float}
var _avviso_t := 0.0


static func stile(colore: Color, bordo := Color(0, 0, 0, 0), raggio := 4, spessore := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colore
	s.set_corner_radius_all(raggio)
	if bordo.a > 0.0:
		s.border_color = bordo
		s.set_border_width_all(spessore)
	s.set_content_margin_all(6)
	return s


func _barra(colore: Color, alta := 18) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, alta)
	b.add_theme_stylebox_override("background", stile(Color(0, 0, 0, 0.65), Color(0, 0, 0, 0.9), 3))
	b.add_theme_stylebox_override("fill", stile(colore, Color(0, 0, 0, 0), 3))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _scritta_su(b: ProgressBar) -> Label:
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	b.add_child(l)
	return l


func _ready() -> void:
	radice = Control.new()
	radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(radice)

	targhette = Control.new()
	targhette.set_anchors_preset(Control.PRESET_FULL_RECT)
	targhette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	targhette.draw.connect(_disegna_targhette)
	radice.add_child(targhette)

	finestre = Finestre.new()
	finestre.gioco = gioco
	radice.add_child(finestre)

	# --- minimappa
	minimappa = Control.new()
	minimappa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimappa.position = Vector2(-186, 64)
	minimappa.custom_minimum_size = Vector2(170, 170)
	minimappa.size = Vector2(170, 170)
	minimappa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimappa.draw.connect(_disegna_minimappa)
	radice.add_child(minimappa)

	# --- riquadro del giocatore
	var io := PanelContainer.new()
	io.add_theme_stylebox_override("panel", stile(SFONDO, ORO.darkened(0.4), 6))
	io.position = Vector2(16, 16)
	io.custom_minimum_size = Vector2(310, 0)
	radice.add_child(io)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	io.add_child(v)
	nome_io = Label.new()
	nome_io.add_theme_color_override("font_color", ORO)
	v.add_child(nome_io)
	vita = _barra(Color(0.72, 0.16, 0.14), 20)
	v.add_child(vita)
	vita_txt = _scritta_su(vita)
	risorsa = _barra(Color(0.3, 0.5, 0.9), 16)
	v.add_child(risorsa)
	risorsa_txt = _scritta_su(risorsa)
	var riga := HBoxContainer.new()
	v.add_child(riga)
	punti = Label.new()
	punti.add_theme_font_size_override("font_size", 18)
	riga.add_child(punti)
	var molla := Control.new()
	molla.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	riga.add_child(molla)
	serie = Label.new()
	serie.add_theme_font_size_override("font_size", 15)
	serie.add_theme_color_override("font_color", Color(1.0, 0.78, 0.3))
	serie.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	serie.add_theme_constant_override("outline_size", 4)
	serie.tooltip_text = "Serie di uccisioni: finché continui a uccidere corri più veloce, Slancio e Ira non calano e le ricariche degli scatti si accorciano"
	serie.mouse_filter = Control.MOUSE_FILTER_PASS
	serie.visible = false
	riga.add_child(serie)
	slancio = HBoxContainer.new()
	slancio.add_theme_constant_override("separation", 3)
	slancio.tooltip_text = "Slancio: ogni colpo a segno dà una tacca (più risorsa, rapidità e rigenerazione)"
	slancio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	riga.add_child(slancio)
	for i in range(int(Dati.gioco.SLANCIO.max)):
		var tacca := ColorRect.new()
		tacca.custom_minimum_size = Vector2(22, 7)
		slancio.add_child(tacca)
	suprema = _barra(Color(0.95, 0.75, 0.25), 12)
	suprema.max_value = 100
	v.add_child(suprema)
	suprema_txt = _scritta_su(suprema)
	suprema_txt.text = "Tecnica Suprema  [%s]" % Tasti.nome("suprema")
	riq_effetti = HBoxContainer.new()
	riq_effetti.add_theme_constant_override("separation", 3)
	riq_effetti.custom_minimum_size = Vector2(0, 30)
	v.add_child(riq_effetti)

	# --- gruppo (sotto il riquadro del giocatore)
	riq_gruppo = VBoxContainer.new()
	riq_gruppo.position = Vector2(16, 206)
	riq_gruppo.custom_minimum_size = Vector2(210, 0)
	riq_gruppo.add_theme_constant_override("separation", 4)
	radice.add_child(riq_gruppo)

	# --- Prova del Sigillo (sotto la minimappa)
	riq_prova = PanelContainer.new()
	riq_prova.add_theme_stylebox_override("panel", stile(SFONDO, ORO.darkened(0.4), 6))
	riq_prova.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	riq_prova.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	riq_prova.position = Vector2(-16, 246)
	riq_prova.custom_minimum_size = Vector2(250, 0)
	riq_prova.visible = false
	radice.add_child(riq_prova)
	var vp := VBoxContainer.new()
	riq_prova.add_child(vp)
	txt_prova = Label.new()
	txt_prova.add_theme_font_size_override("font_size", 13)
	vp.add_child(txt_prova)
	var esci := Button.new()
	esci.text = "Abbandona la Prova"
	esci.pressed.connect(func() -> void: Rete.manda({"t": "tleave"}))
	vp.add_child(esci)

	# --- invito al gruppo
	riq_invito = PanelContainer.new()
	riq_invito.add_theme_stylebox_override("panel", stile(SFONDO, ORO, 8, 2))
	riq_invito.set_anchors_preset(Control.PRESET_CENTER_TOP)
	riq_invito.grow_horizontal = Control.GROW_DIRECTION_BOTH
	riq_invito.position.y = 190
	riq_invito.visible = false
	radice.add_child(riq_invito)
	var vi := VBoxContainer.new()
	riq_invito.add_child(vi)
	txt_invito = Label.new()
	vi.add_child(txt_invito)
	var hi := HBoxContainer.new()
	vi.add_child(hi)
	for coppia in [["Accetta", true], ["Rifiuta", false]]:
		var b := Button.new()
		b.text = coppia[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var si: bool = coppia[1]
		b.pressed.connect(func() -> void:
			Rete.manda({"t": "preply", "ok": si})
			riq_invito.visible = false)
		hi.add_child(b)

	# --- riquadro del bersaglio
	riq_bersaglio = PanelContainer.new()
	riq_bersaglio.add_theme_stylebox_override("panel", stile(SFONDO, ORO.darkened(0.4), 6))
	riq_bersaglio.set_anchors_preset(Control.PRESET_CENTER_TOP)
	riq_bersaglio.custom_minimum_size = Vector2(340, 0)
	riq_bersaglio.position = Vector2(-170, 16)
	riq_bersaglio.visible = false
	radice.add_child(riq_bersaglio)
	var vb := VBoxContainer.new()
	riq_bersaglio.add_child(vb)
	nome_b = Label.new()
	nome_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(nome_b)
	vita_b = _barra(Color(0.72, 0.16, 0.14), 18)
	vb.add_child(vita_b)
	vita_b_txt = _scritta_su(vita_b)
	postura_b = _barra(Color(0.92, 0.82, 0.45), 8)
	postura_b.max_value = 100
	vb.add_child(postura_b)
	lancio_b = _barra(Color(0.95, 0.55, 0.15), 14)
	lancio_b.visible = false
	vb.add_child(lancio_b)
	lancio_b_txt = _scritta_su(lancio_b)
	riq_effetti_b = HBoxContainer.new()
	riq_effetti_b.add_theme_constant_override("separation", 3)
	riq_effetti_b.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(riq_effetti_b)
	bott_invita = Button.new()
	bott_invita.text = "Invita nel gruppo"
	bott_invita.pressed.connect(func() -> void:
		if gioco.bersaglio != null:
			Rete.manda({"t": "pinv", "id": gioco.bersaglio.id}))
	vb.add_child(bott_invita)

	# --- barra rapida
	var barra := HBoxContainer.new()
	barra.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	barra.grow_horizontal = Control.GROW_DIRECTION_BOTH
	barra.grow_vertical = Control.GROW_DIRECTION_BEGIN
	barra.position.y = -18
	barra.add_theme_constant_override("separation", 6)
	radice.add_child(barra)
	for i in range(10):
		var t := Tasto.new()
		t.indice = i
		t.premuto.connect(func(n: int) -> void: gioco.usa_tasto(n))
		barra.add_child(t)
		tasti.append(t)

	# --- esperienza (striscia sopra la barra rapida)
	esperienza = _barra(Color(0.55, 0.4, 0.85), 9)
	esperienza.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	esperienza.custom_minimum_size = Vector2(634, 9)
	esperienza.position = Vector2(-317, -92)
	radice.add_child(esperienza)
	esperienza_txt = _scritta_su(esperienza)
	esperienza_txt.add_theme_font_size_override("font_size", 9)

	# --- barra del lancio
	lancio = _barra(Color(0.55, 0.75, 0.95), 16)
	lancio.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	lancio.custom_minimum_size = Vector2(280, 16)
	lancio.position = Vector2(-140, -130)
	lancio.visible = false
	radice.add_child(lancio)
	lancio_txt = _scritta_su(lancio)

	# --- chat
	var riq_chat := VBoxContainer.new()
	riq_chat.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	riq_chat.grow_vertical = Control.GROW_DIRECTION_BEGIN
	riq_chat.position = Vector2(16, -16)
	riq_chat.custom_minimum_size = Vector2(440, 0)
	radice.add_child(riq_chat)
	chat = RichTextLabel.new()
	chat.bbcode_enabled = true
	chat.scroll_following = true
	chat.custom_minimum_size = Vector2(440, 170)
	chat.add_theme_stylebox_override("normal", stile(Color(0, 0, 0, 0.35), Color(0, 0, 0, 0), 4))
	chat.add_theme_font_size_override("normal_font_size", 13)
	chat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	riq_chat.add_child(chat)
	scrivi = LineEdit.new()
	scrivi.placeholder_text = "Invio per scrivere — /aiuto per i comandi"
	scrivi.max_length = 160
	scrivi.text_submitted.connect(_manda_chat)
	riq_chat.add_child(scrivi)

	# --- avvisi, zona, morte
	avviso = Label.new()
	avviso.set_anchors_preset(Control.PRESET_CENTER_TOP)
	avviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	avviso.position.y = 130
	avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avviso.add_theme_font_size_override("font_size", 22)
	avviso.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	avviso.add_theme_color_override("font_outline_color", Color.BLACK)
	avviso.add_theme_constant_override("outline_size", 6)
	radice.add_child(avviso)
	zona = Label.new()
	zona.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	zona.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	zona.position = Vector2(-16, 12)
	zona.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	zona.add_theme_color_override("font_outline_color", Color.BLACK)
	zona.add_theme_constant_override("outline_size", 5)
	radice.add_child(zona)
	morte = PanelContainer.new()
	morte.add_theme_stylebox_override("panel", stile(SFONDO, Color(0.7, 0.15, 0.1), 8, 2))
	morte.set_anchors_preset(Control.PRESET_CENTER)
	morte.grow_horizontal = Control.GROW_DIRECTION_BOTH
	morte.grow_vertical = Control.GROW_DIRECTION_BOTH
	morte.visible = false
	radice.add_child(morte)
	var vm := VBoxContainer.new()
	morte.add_child(vm)
	var lm := Label.new()
	lm.text = "Sei caduto in battaglia"
	lm.add_theme_font_size_override("font_size", 24)
	vm.add_child(lm)
	bott_qui = Button.new()
	bott_qui.pressed.connect(func() -> void: Rete.manda({"t": "respawn", "mode": "here"}))
	vm.add_child(bott_qui)
	bott_villaggio = Button.new()
	bott_villaggio.pressed.connect(func() -> void: Rete.manda({"t": "respawn", "mode": "town"}))
	vm.add_child(bott_villaggio)
	bott_falo = Button.new()
	bott_falo.pressed.connect(func() -> void: Rete.manda({"t": "respawn", "mode": "falo"}))
	bott_falo.visible = false
	vm.add_child(bott_falo)


func chat_attiva() -> bool:
	return scrivi.has_focus()


func apri_chat() -> void:
	scrivi.grab_focus()


func _manda_chat(testo: String) -> void:
	scrivi.text = ""
	scrivi.release_focus()
	if not testo.strip_edges().is_empty():
		Rete.manda({"t": "chat", "m": testo.strip_edges()})


func riga_chat(testo: String, colore := Color(0.9, 0.9, 0.85)) -> void:
	chat.append_text("[color=#%s]%s[/color]\n" % [colore.to_html(false), testo.replace("[", "[lb]")])


## Riga di chat con la piccola icona dell'oggetto davanti (bottino, ricompense).
func riga_chat_oggetto(testo: String, colore: Color, id: String, rar: int, up := 0) -> void:
	if id == "tael" or Dati.ITEMS.has(id):
		chat.add_image(IconeOggetti.texture(chat, id, rar, up, 20), 20, 20)
		chat.append_text(" ")
	riga_chat(testo, colore)


func invito(da: String) -> void:
	txt_invito.text = "%s ti invita nel suo gruppo" % da
	riq_invito.visible = true


func _aggiorna_gruppo() -> void:
	var g: Dictionary = gioco.gruppo
	var firma := JSON.stringify(g)
	if firma == _firma_gruppo:
		return
	_firma_gruppo = firma
	for c in riq_gruppo.get_children():
		c.queue_free()
	if g.is_empty():
		return
	riq_invito.visible = false
	for m in g.get("members", []):
		if int(m.id) == gioco.mio_id:
			continue
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", stile(SFONDO, ORO.darkened(0.5), 5))
		riq_gruppo.add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		p.add_child(v)
		var n := Label.new()
		n.text = "%s%s  ·  %d" % ["★ " if int(g.get("leader", 0)) == int(m.id) else "", m.n, int(m.lvl)]
		n.add_theme_font_size_override("font_size", 13)
		n.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5) if int(m.get("dead", 0)) == 1 else Color(0.9, 0.9, 0.85))
		v.add_child(n)
		var bv := _barra(Color(0.72, 0.16, 0.14), 10)
		bv.max_value = float(m.mhp)
		bv.value = float(m.hp)
		v.add_child(bv)
		var br := _barra(Dati.colore(Dati.RESOURCES.get(String(m.rt), {}).get("color", "#888888")), 6)
		br.max_value = maxf(1.0, float(m.rmax))
		br.value = float(m.res)
		v.add_child(br)
		var id := int(m.id)
		p.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and gioco.ents.has(id):
				gioco.bersaglio = gioco.ents[id])
	# compagni disconnessi da poco: il posto resta loro per qualche minuto
	for a in g.get("off", []):
		var pa := PanelContainer.new()
		pa.add_theme_stylebox_override("panel", stile(SFONDO, ORO.darkened(0.7), 5))
		riq_gruppo.add_child(pa)
		var na := Label.new()
		na.text = "%s  ·  %d  (disconnesso)" % [a.n, int(a.lvl)]
		na.add_theme_font_size_override("font_size", 12)
		na.add_theme_color_override("font_color", Color(0.55, 0.55, 0.55))
		pa.add_child(na)
	var lascia := Button.new()
	lascia.text = "Lascia il gruppo"
	lascia.pressed.connect(func() -> void: Rete.manda({"t": "pleave"}))
	riq_gruppo.add_child(lascia)


func _tempo(ms: float) -> String:
	var s := int(maxf(0.0, ms) / 1000.0)
	return "%d:%02d" % [s / 60, s % 60]


func _aggiorna_prova() -> void:
	var p: Dictionary = gioco.prova
	riq_prova.visible = not p.is_empty()
	if p.is_empty():
		return
	var righe: Array = ["%s +%d" % [Dati.gioco.DUNGEON.trial, int(p.get("kl", 2))]]
	if gioco.cripta != null and String(gioco.cripta.composta.variante.get("nome", "")) != "":
		righe.append("Questa settimana: %s" % String(gioco.cripta.composta.variante.nome))   # la strada chiusa o cambiata (M: mappa della Prova)
	if p.has("elapsed"):
		var fatto := int(p.get("done", 0)) == 1
		var trascorso: float = float(p.elapsed) + float(p.get("penalty", 0)) + (0.0 if fatto else gioco.ora() - float(p.get("ricevuto", gioco.ora())))
		righe.append("Tempo  %s / %s" % [_tempo(trascorso), _tempo(float(p.limit))])
		righe.append("Forze nemiche  %d%%" % int(minf(100.0, float(p.forces) / maxf(1.0, float(p.need)) * 100.0)))
		righe.append("%s  %s" % [String(p.get("bossName", "Custode")), "sconfitto" if int(p.get("bossDead", 0)) == 1 else "%d%%" % int(float(p.boss))])
		if int(p.get("tes", 0)) == 1:
			righe.append("Scrigno aperto: un premio in più")
		if String(p.get("rit", "")) != "":
			righe.append("Braciere del Ritorno acceso")
		if int(p.get("deaths", 0)) > 0:
			righe.append("Cadute  %d  (+%d s l'una)" % [int(p.deaths), int(Dati.gioco.DUNGEON.deathPenalty)])
		if fatto and p.get("result") is Dictionary:
			var r: Dictionary = p.result
			righe.append("")
			righe.append("Prova superata in tempo!" if r.get("inTime", false) else "Tempo scaduto.")
			righe.append("Sigillo: +%d → +%d" % [int(r.get("oldKl", 0)), int(r.get("newKl", 0))])
			righe.append("Si esce fra %s" % _tempo(float(p.get("closeIn", 0))))
	for a in p.get("affixes", []):
		var d: Dictionary = Dati.gioco.AFFIXES.get(String(a), {})
		if not d.is_empty():
			righe.append("%s  %s" % [d.glyph, d.name])
	txt_prova.text = "\n".join(PackedStringArray(righe))


## Riga di icone degli effetti: voci = [{ id, glifo, nome, desc, fine (ms), colore }]
func _riempi_effetti(riga: HBoxContainer, voci: Array, firma_vecchia: String) -> String:
	var firma := ""
	for v in voci:
		firma += String(v.id) + ","
	if firma != firma_vecchia:
		for c in riga.get_children():
			c.queue_free()
		for v in voci:
			var ic := Icona.new()
			ic.glifo = String(v.glifo)
			ic.icona = String(v.id) if Icone.ha(String(v.id)) else ""
			ic.colore = v.colore
			ic.tooltip_text = "%s\n%s" % [v.nome, v.desc] if not String(v.desc).is_empty() else String(v.nome)
			ic.set_meta("id", v.id)
			riga.add_child(ic)
	var ora := gioco.ora() as float
	var i := 0
	for c in riga.get_children():
		if c.is_queued_for_deletion():
			continue
		if i < voci.size():
			(c as Icona).secondi = maxf(0.0, (float(voci[i].fine) - ora) / 1000.0)
			c.queue_redraw()
		i += 1
	return firma


## La Suprema è una tecnica con ricarica: la barra si riempie col tempo (i colpi finali la accorciano) e mostra i secondi.
func _aggiorna_suprema() -> void:
	if suprema == null or not suprema.visible:
		return
	var io: Dictionary = gioco.io
	var manca := maxf(0.0, float(io.get("sums", 0)) - (float(gioco.ora()) - float(io.get("_su_t", gioco.ora())))) / 1000.0
	var tot := float(Dati.gioco.SUPREMA.get("cd", 30))
	suprema.value = 100.0 * clampf(1.0 - manca / tot, 0.0, 1.0)
	if manca <= 0.0:
		suprema_txt.text = "TECNICA SUPREMA PRONTA  [%s]" % Tasti.nome("suprema")
		suprema.modulate = Color(1, 1, 1).lerp(Color(1.5, 1.35, 0.9), 0.5 + 0.5 * sin(float(gioco.ora()) / 160.0))
	else:
		suprema_txt.text = "Tecnica Suprema  [%s]  %d s" % [Tasti.nome("suprema"), int(ceil(manca))]
		suprema.modulate = Color(1, 1, 1)


func _aggiorna_effetti() -> void:
	var ora := gioco.ora() as float
	# su di me: potenziamenti comunicati dal server con `me.buffs`
	var miei: Array = []
	var base := float(gioco.io.get("_t", ora))
	for b in gioco.io.get("buffs", []):
		var d: Dictionary = Dati.BUFFS.get(String(b.b), {})
		var fine := base + float(b.ms)
		if d.is_empty() or fine <= ora:
			continue
		miei.append({"id": b.b, "glifo": d.get("glyph", "?"), "nome": d.get("name", b.b), "desc": d.get("desc", ""), "fine": fine, "colore": Color(1.0, 0.85, 0.4) if d.get("proc", false) else Color(0.6, 0.9, 1.0)})
	_firma_effetti = _riempi_effetti(riq_effetti, miei, _firma_effetti)
	# sul bersaglio: quello che gli ho messo io (ferite, veleni, marchi), più stordimento e Squilibrio
	var suoi: Array = []
	if gioco.bersaglio != null and gioco.effetti_bersagli.has(gioco.bersaglio.id):
		var e: Dictionary = gioco.effetti_bersagli[gioco.bersaglio.id]
		for nome in e.keys():
			if float(e[nome]) <= ora:
				e.erase(nome)
				continue
			var voce := {"id": nome, "glifo": "?", "nome": nome, "desc": "", "fine": e[nome], "colore": Color(1.0, 0.5, 0.4)}
			if nome == "__stordito":
				voce.glifo = "眩"
				voce.nome = "Stordito"
				voce.colore = Color(1.0, 1.0, 0.5)
			elif nome == "__squilibrato":
				voce.glifo = "崩"
				voce.nome = "Squilibrato"
				voce.desc = "Stordito e subisce più danni da chiunque."
				voce.colore = Color(1.0, 0.85, 0.3)
			elif Dati.SKILLS.has(nome):
				voce.glifo = Dati.SKILLS[nome].get("glyph", "?")
				voce.nome = Dati.SKILLS[nome].name
				voce.colore = Dati.colore(Dati.SKILLS[nome].get("color", 0xff8060))
			elif Dati.BUFFS.has(nome):
				voce.glifo = Dati.BUFFS[nome].get("glyph", "?")
				voce.nome = Dati.BUFFS[nome].get("name", nome)
				voce.desc = Dati.BUFFS[nome].get("desc", "")
			suoi.append(voce)
	_firma_effetti_b = _riempi_effetti(riq_effetti_b, suoi, _firma_effetti_b)


func avvisa(testo: String, errore := false) -> void:
	if errore:
		Suoni.suona("errore", -12.0)
	avviso.text = testo
	avviso.add_theme_color_override("font_color", Color(1.0, 0.5, 0.4) if errore else Color(1.0, 0.9, 0.6))
	avviso.modulate.a = 1.0
	_avviso_t = 2.6


func numero(pos: Vector3, testo: String, colore: Color, grande := 1.0) -> void:
	if not Impostazioni.numeri_danno:
		return
	# i numeri recenti sullo stesso punto si scalano di lato, così non si coprono
	var vicini := 0
	for n in numeri:
		if n.eta < 0.5 and (n.p as Vector3).distance_to(pos) < 1.5:
			vicini += 1
	numeri.append({"p": pos, "t": testo, "c": colore, "eta": 0.0, "g": grande, "lato": (((vicini + 1) / 2) * (1 if vicini % 2 == 0 else -1)) * 46.0})


# ------------------------------------------------------------------ aggiornamento
func aggiorna_io(io: Dictionary, nome: String) -> void:
	if io.is_empty():
		return
	nome_io.text = "%s  ·  livello %d" % [nome, int(io.get("lvl", 1))]
	vita.max_value = float(io.get("mhp", 1))
	vita.value = float(io.get("hp", 0))
	vita_txt.text = "%d / %d" % [int(io.get("hp", 0)), int(io.get("mhp", 1))]
	if int(io.get("shield", 0)) > 0:
		vita_txt.text += "   (scudo %d)" % int(io.shield)
	esperienza.max_value = maxf(1.0, float(io.get("need", 1)))
	esperienza.value = float(io.get("exp", 0))
	esperienza_txt.text = "Esperienza %d%%" % int(float(io.get("exp", 0)) / maxf(1.0, float(io.get("need", 1))) * 100.0)
	var rt := String(io.get("rt", "ira"))
	var R: Dictionary = Dati.RESOURCES.get(rt, {})
	risorsa.max_value = float(io.get("rmax", 100))
	risorsa.value = float(io.get("res", 0))
	risorsa.add_theme_stylebox_override("fill", stile(Dati.colore(R.get("color", "#888888")), Color(0, 0, 0, 0), 3))
	risorsa_txt.text = "%s  %d / %d" % [R.get("name", ""), int(io.get("res", 0)), int(io.get("rmax", 100))]
	var cls: Dictionary = Dati.CLASSES.get(gioco.classe, {})
	if cls.has("pts") and not cls.has("marchi"):
		var n := int(io.get("pts", 0))
		var g := String(cls.pts.glyph)
		punti.text = g.repeat(n)
		if int(io.get("chain", 0)) > 0:
			punti.text += "   sequenza %d/3" % int(io.chain)
		punti.tooltip_text = String(cls.pts.name)
		punti.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if n >= int(Dati.costanti.PTS_MAX) else Color(0.9, 0.9, 0.9))
	else:
		punti.text = ""
	var sl := int(io.get("sl", 0))
	for i in range(slancio.get_child_count()):
		(slancio.get_child(i) as ColorRect).color = Color(1.0, 0.72, 0.25) if i < sl else Color(0, 0, 0, 0.6)
	_aggiorna_serie(io)
	suprema.visible = int(io.get("lvl", 1)) >= int(Dati.gioco.SUPREMA.lvl)
	morte.visible = int(io.get("dead", 0)) == 1
	var qb: Array = gioco.barra()
	for i in range(tasti.size()):
		(tasti[i] as Tasto).imposta(qb[i] if i < qb.size() else null, io)
	finestre.aggiorna()


## «Serie ×N  +X%»: sparisce quando la serie si spezza, sbiadisce negli ultimi due secondi.
func _aggiorna_serie(io: Dictionary) -> void:
	var n := int(io.get("se", 0))
	var resta: float = float(io.get("sems", 0)) - (float(gioco.ora()) - float(io.get("_se_t", gioco.ora())))
	if n <= 0 or resta <= 0.0:
		serie.visible = false
		return
	var S: Dictionary = Dati.gioco.SERIE
	serie.visible = true
	serie.text = "Serie ×%d  +%d%%   " % [n, mini(int(S.velMax), n * int(S.velPct))]
	serie.modulate.a = clampf(resta / 2000.0, 0.25, 1.0)


func _process(dt: float) -> void:
	if gioco == null:
		return
	if serie.visible:
		_aggiorna_serie(gioco.io)
	if _avviso_t > 0.0:
		_avviso_t -= dt
		avviso.modulate.a = clampf(_avviso_t / 0.6, 0.0, 1.0)
	# bersaglio
	var b: Entita = gioco.bersaglio
	riq_bersaglio.visible = b != null
	if b != null:
		nome_b.text = "%s  ·  livello %d" % [b.nome, b.lvl] if b.tipo != "n" else b.nome
		vita_b.max_value = b.mhp
		vita_b.value = b.hp
		vita_b_txt.text = "%d / %d" % [int(b.hp), int(b.mhp)]
		postura_b.visible = b.postura >= 0
		postura_b.value = 0 if b.squilibrato else b.postura
		if b.squilibrato:
			nome_b.text += "   — SQUILIBRATO —"
		# «Invita» solo per chi non è già un compagno, e solo se posso invitare (senza gruppo, o capogruppo con posto)
		var g: Dictionary = gioco.gruppo
		var posso: bool = g.is_empty() or (int(g.get("leader", 0)) == gioco.mio_id and g.get("members", []).size() < 5)
		bott_invita.visible = b.tipo == "p" and String(b.info.get("kd", "")) == gioco.regno and not gioco.compagno(b) and posso
		# lancio del bersaglio: la barra arancione dice quanto manca; l'Interruzione lo spezza
		var lb: Dictionary = gioco.lanci_nemici.get(b.id, {})
		if not lb.is_empty() and float(lb.fine) > gioco.ora():
			lancio_b.visible = true
			lancio_b.max_value = float(lb.durata)
			lancio_b.value = float(lb.durata) - (float(lb.fine) - gioco.ora())
			lancio_b_txt.text = String(lb.nome)
		else:
			lancio_b.visible = false
	_aggiorna_gruppo()
	_aggiorna_prova()
	_aggiorna_effetti()
	_aggiorna_suprema()
	if morte.visible:
		var da: float = (gioco.ora() - gioco.morto_da) / 1000.0
		bott_qui.disabled = da < 8.0
		bott_qui.text = "Rinasci qui con metà vita" if da >= 8.0 else "Rinasci qui (fra %d s)" % int(ceil(8.0 - da))
		bott_villaggio.disabled = da < 3.0
		bott_villaggio.text = ("Torna all'ingresso della Prova" if not gioco.prova.is_empty() else "Torna al villaggio") if da >= 3.0 else "Torna al villaggio (fra %d s)" % int(ceil(3.0 - da))
		bott_falo.visible = gioco.falo_morte != ""
		bott_falo.disabled = da < 3.0
		bott_falo.text = ("Rinasci al fuoco: %s" % gioco.falo_morte) if da >= 3.0 else "Rinasci al fuoco (fra %d s)" % int(ceil(3.0 - da))
		if Mappe.in_arena(gioco.me.x, gioco.me.z):
			# nell'arena si rinasce sempre a una porta, anche da soli dopo 5 secondi
			bott_qui.visible = false
			bott_villaggio.text = "Rinasci a una porta dell'arena" if da >= 3.0 else "Rinasci a una porta (fra %d s)" % int(ceil(3.0 - da))
		else:
			bott_qui.visible = true
	# ricariche; il tasto dell'Interruzione lampeggia se il bersaglio sta lanciando, quello del finale se c'è la Risonanza
	var ora := Time.get_ticks_msec()
	var sta_lanciando: bool = b != null and gioco.lanci_nemici.has(b.id) and float(gioco.lanci_nemici[b.id].fine) > ora
	var risonanza := false
	var risvegliato := false          # Risveglio acceso: i tasti dei colpi base brillano d'oro
	for bf in gioco.io.get("buffs", []):
		if Dati.BUFFS.get(String(bf.b), {}).has("risveglio"):
			risvegliato = true
		if String(bf.b) == "risonanza" or String(bf.b) == "occasione":
			risonanza = true      # il finale lampeggia: Risonanza (ad area) o Occasione (gratuito e pieno)
	# Ombra: al posto dei punti si vedono i Marchi incisi sul bersaglio
	if Dati.CLASSES.get(String(gioco.classe), {}).has("marchi"):
		var dtm := get_process_delta_time()
		for idm in gioco.marchi_miei.keys():
			gioco.marchi_miei[idm].resto = float(gioco.marchi_miei[idm].resto) - dtm
			if float(gioco.marchi_miei[idm].resto) <= 0.0:
				gioco.marchi_miei.erase(idm)
		var nm := int(gioco.marchi_miei.get(b.id, {}).get("n", 0)) if b != null else 0
		var testo_m := ""
		for i in range(5):
			testo_m += "✦" if i < nm else "·"
		if punti.text != testo_m:
			punti.text = testo_m
			punti.add_theme_color_override("font_color", Color(1.0, 0.25, 0.35) if nm >= 5 else Color(0.95, 0.6, 0.65))
	var con_flusso: bool = Dati.CLASSES.get(String(gioco.classe), {}).has("flusso")
	for t in tasti:
		var tt := t as Tasto
		tt.tempo(ora, gioco.ricariche, gioco.gcd_fine, gioco.gcd_durata)
		var acceso := (tt.ruolo == "interr" and sta_lanciando) or (tt.ruolo == "potente" and risonanza) or (tt.pts_costo > 0 and risonanza)
		if tt.esplode and b != null and int(gioco.marchi_miei.get(b.id, {}).get("n", 0)) >= 5:
			acceso = true
		if risvegliato != tt.risvegliato and tt.base:
			tt.risvegliato = risvegliato
			tt.queue_redraw()
		# Flusso: la tecnica appena usata è segnata (ripeterla spezza il Flusso)
		var rip: bool = con_flusso and not tt.ruolo.is_empty() and tt.voce is Dictionary and String(tt.voce.get("id", "")) == gioco.ultima_tecnica
		if acceso != tt.acceso or acceso or rip != tt.ripetuta:
			tt.acceso = acceso
			tt.ripetuta = rip
			tt.queue_redraw()
	# lancio
	if not gioco.lancio.is_empty():
		var l: Dictionary = gioco.lancio
		lancio.visible = true
		lancio.max_value = float(l.durata)
		lancio.value = float(l.durata) - maxf(0.0, float(l.fine) - ora)
		lancio_txt.text = String(l.nome)
		if ora >= float(l.fine):
			gioco.lancio = {}
	else:
		lancio.visible = false
	for i in range(numeri.size() - 1, -1, -1):
		numeri[i].eta += dt
		if numeri[i].eta > 1.1:
			numeri.remove_at(i)
	var che_ora: String = gioco.cielo.testo() if gioco.cielo != null else ""
	zona.text = "%s\n%s%d fps" % [gioco.nome_zona(), (che_ora + "\n") if che_ora != "" else "", Engine.get_frames_per_second()]
	targhette.queue_redraw()
	minimappa.queue_redraw()


## Minimappa: nord in alto, 60 metri di raggio; edifici, strade, creature e il proprio personaggio.
func _disegna_minimappa() -> void:
	if gioco == null or gioco.me == null:
		return
	var lato := minimappa.size.x
	var c := Vector2(lato, lato) * 0.5
	var scala := lato * 0.5 / 60.0
	minimappa.draw_circle(c, lato * 0.5, Color(0.08, 0.1, 0.07, 0.78))
	var io: Entita = gioco.me
	if gioco.cripta != null and gioco._dentro:
		# dentro una Prova la minimappa è la pianta intera: stanze, strade, porte, compagni (cripta.gd)
		gioco.cripta.disegna_pianta(minimappa, Rect2(Vector2(18, 6), Vector2(lato - 36, lato - 12)), Vector3(io.x, 0, io.z), io.r)
		minimappa.draw_arc(c, lato * 0.5 - 1.0, 0.0, TAU, 48, ORO.darkened(0.3), 2.0)
		return
	Mappe.disegna_minimappa(minimappa, io.x, io.z, c, scala, lato)   # confini e zone sicure delle mappe lontane
	var su := func(x: float, z: float) -> Vector2: return c + Vector2(x - io.x, z - io.z) * scala
	for s in Dati.gioco.strade:
		var a: Vector2 = su.call(float(s[0]), float(s[1]))
		var b: Vector2 = su.call(float(s[2]), float(s[3]))
		if a.distance_to(c) < lato * 0.5 and b.distance_to(c) < lato * 0.5:
			minimappa.draw_line(a, b, Color(0.55, 0.45, 0.3, 0.9), 3.0)
	for o in Dati.gioco.ostacoli:
		var p: Vector2 = su.call(float(o.x), float(o.z))
		if p.distance_to(c) > lato * 0.5 - 3.0:
			continue
		if o.t == "box":
			minimappa.draw_circle(p, maxf(float(o.hw), float(o.hd)) * scala, Color(0.5, 0.25, 0.2, 0.9))
		else:
			minimappa.draw_circle(p, 1.6, Color(0.6, 0.58, 0.52, 0.9))
	for e: Entita in gioco.ents.values():
		var p: Vector2 = su.call(e.x, e.z)
		if p.distance_to(c) > lato * 0.5 - 3.0 or e.tipo == "d":
			continue
		var col := Color(0.95, 0.35, 0.3) if e.tipo == "m" else (Color(0.5, 0.95, 0.5) if e.tipo == "n" else Color(0.5, 0.75, 1.0))
		if e.morto:
			col = Color(0.4, 0.4, 0.4)
		minimappa.draw_circle(p, 3.2 if e == gioco.bersaglio else 2.2, col)
	var dir := Vector2(sin(io.r), cos(io.r))
	var lat := Vector2(dir.y, -dir.x)
	minimappa.draw_colored_polygon(PackedVector2Array([c + dir * 7.0, c - dir * 4.0 + lat * 4.0, c - dir * 4.0 - lat * 4.0]), Color(1.0, 0.92, 0.6))
	minimappa.draw_arc(c, lato * 0.5 - 1.0, 0.0, TAU, 48, ORO.darkened(0.3), 2.0)


## Etichetta di un oggetto caduto. Vicino (entro 12 m), scelto come bersaglio o col puntatore sopra: compare il nome nel
## colore della rarità (le rarità alte si vedono un po' più da lontano).
func _etichetta_oggetto(e: Entita, cam: Camera3D, f: Font) -> bool:
	var p3 := e.global_position + Vector3(0, 0.62, 0)
	if cam.is_position_behind(p3):
		return false
	var p := cam.unproject_position(p3)
	var vicino := gioco.me != null and e.global_position.distance_to(gioco.me.global_position) < 12.0 + 4.0 * e.rarita
	var sopra := p.distance_to(get_viewport().get_mouse_position()) < 46.0
	if not (vicino or sopra or e == gioco.bersaglio):
		return false
	var misura := 11
	var larg := f.get_string_size(e.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
	var c := e.colore_nome.lightened(0.1)
	var fondo := Rect2(p + Vector2(-larg * 0.5 - 4, -misura - 1), Vector2(larg + 8, misura + 5))
	targhette.draw_rect(fondo, Color(0, 0, 0, 0.45))
	targhette.draw_string_outline(f, p + Vector2(-larg * 0.5, 0), e.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, 3, Color(0, 0, 0, 0.9))
	targhette.draw_string(f, p + Vector2(-larg * 0.5, 0), e.nome, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, c)
	return true


func _disegna_targhette() -> void:
	if gioco == null or gioco.cam == null:
		return
	var cam: Camera3D = gioco.cam
	var f := ThemeDB.fallback_font
	var tutti: Array = gioco.ents.values()
	if gioco.me != null:
		tutti.append(gioco.me)
	for e: Entita in tutti:
		if e.tipo == "d":
			# oggetti a terra: etichetta piccola nel colore della rarità, solo da vicino o col bersaglio/puntatore sopra
			_etichetta_oggetto(e, cam, f)
			continue
		var p3 := e.testa() + Vector3(0, 0.3, 0)
		var dist := p3.distance_to(cam.global_position)
		if dist > (45.0 if e != gioco.bersaglio else 90.0) or cam.is_position_behind(p3):
			continue
		var p := cam.unproject_position(p3)
		var col := Color(0.95, 0.95, 0.9)
		match e.tipo:
			"m": col = Color(1.0, 0.55, 0.45)
			"n": col = Color(0.6, 0.95, 0.6)
			"p": col = Dati.colore(Dati.KINGDOMS.get(String(e.info.get("kd", "")), {}).get("hex", 0xffffff)).lightened(0.35)
			"d": col = Color(0.95, 0.9, 0.6)
		var testo := e.nome
		if e.tipo == "m":
			testo = "%s  [%d]" % [e.nome, e.lvl]
		var misura := 14
		var larg := f.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
		targhette.draw_string_outline(f, p + Vector2(-larg * 0.5, 0), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, 4, Color(0, 0, 0, 0.9))
		targhette.draw_string(f, p + Vector2(-larg * 0.5, 0), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, col)
		if (e.tipo == "m" or (e.tipo == "p" and not e.io)) and (e.hp < e.mhp or e == gioco.bersaglio) and not e.morto:
			var w := 70.0
			var r := Rect2(p + Vector2(-w * 0.5, 5), Vector2(w, 6))
			targhette.draw_rect(r.grow(1), Color(0, 0, 0, 0.8))
			targhette.draw_rect(Rect2(r.position, Vector2(w * clampf(e.hp / e.mhp, 0, 1), 6)), Color(0.8, 0.18, 0.14))
			var le: Dictionary = gioco.lanci_nemici.get(e.id, {})
			if not le.is_empty() and float(le.fine) > gioco.ora():
				var rl := Rect2(p + Vector2(-w * 0.5, -24), Vector2(w, 5))
				targhette.draw_rect(rl.grow(1), Color(0, 0, 0, 0.85))
				targhette.draw_rect(Rect2(rl.position, Vector2(w * clampf(1.0 - (float(le.fine) - gioco.ora()) / maxf(1.0, float(le.durata)), 0, 1), 5)), Color(0.95, 0.55, 0.15))
			if e.postura >= 0:
				var r2 := Rect2(p + Vector2(-w * 0.5, 13), Vector2(w, 3))
				targhette.draw_rect(r2.grow(1), Color(0, 0, 0, 0.8))
				targhette.draw_rect(Rect2(r2.position, Vector2(w * (0.0 if e.squilibrato else e.postura / 100.0), 3)), Color(0.95, 0.85, 0.45))
	for n in numeri:
		var p3: Vector3 = n.p + Vector3(0, n.eta * 1.6, 0)
		if cam.is_position_behind(p3):
			continue
		var p := cam.unproject_position(p3) + Vector2(float(n.get("lato", 0.0)), 0.0)
		var misura := int(20.0 * float(n.g) * (1.0 + 0.5 * maxf(0.0, 0.15 - n.eta) / 0.15))
		var c: Color = n.c
		c.a = clampf((1.1 - n.eta) / 0.4, 0.0, 1.0)
		var larg := f.get_string_size(n.t, HORIZONTAL_ALIGNMENT_LEFT, -1, misura).x
		targhette.draw_string_outline(f, p + Vector2(-larg * 0.5, 0), n.t, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, 5, Color(0, 0, 0, c.a))
		targhette.draw_string(f, p + Vector2(-larg * 0.5, 0), n.t, HORIZONTAL_ALIGNMENT_LEFT, -1, misura, c)


# ------------------------------------------------------------------ tasto della barra rapida
class Tasto:
	extends Control
	signal premuto(indice: int)

	var indice := 0
	var voce = null                # { k: "s"|"i", id }
	var glifo := ""
	var icona := ""                # id dell'icona disegnata (vuoto: si usa il glifo)
	var ogg := ""                  # id dell'oggetto sulla barra: ne disegna l'icona
	var nome := ""
	var ruolo := ""
	var colore := Color(0.8, 0.8, 0.8)
	var pts_costo := 0             # Punti consumati (scarichi dell'Ombra): disegnati come rombi sul tasto
	var ripetuta := false          # è l'ultima tecnica usata: ripeterla spezza il Flusso
	var esplode := false           # Esecuzione dell'Ombra: lampeggia con 5 Marchi sul bersaglio
	var base := false              # colpo base (cambia durante il Risveglio)
	var risvegliato := false       # Risveglio acceso: cornice d'oro
	var spento := false            # risorsa insufficiente o non imparata
	var acceso := false            # lampeggia: è il momento di premerlo
	var quota := 0.0               # 0..1 di ricarica rimasta
	var secondi := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(58, 58)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func imposta(v, io: Dictionary) -> void:
		voce = v
		glifo = ""
		icona = ""
		ogg = ""
		nome = ""
		ruolo = ""
		spento = false
		esplode = false
		base = false
		pts_costo = 0
		tooltip_text = ""
		if v is Dictionary and v.get("k") == "s" and Dati.SKILLS.has(v.id):
			var sk: Dictionary = Dati.SKILLS[v.id]
			glifo = String(sk.get("glyph", "?"))
			icona = String(v.id) if Icone.ha(String(v.id)) else ""
			nome = String(sk.name)
			ruolo = Hud.ruolo_di(sk)
			colore = Dati.colore(sk.get("color", 0xcccccc))
			var costo := float(sk.get("cost", 0))
			var ho := float(io.get("res", 0))
			if String(io.get("rt", "")) == "mana":
				costo = float(io.get("rmax", 0)) * costo / 100.0
			spento = costo > ho + 0.5
			pts_costo = int(sk.get("ptsCost", 0))
			base = String(sk.get("ruolo", "")) == "accumulo" or sk.get("base", false)
			esplode = sk.has("esplode")
			if pts_costo > int(io.get("pts", 0)):
				var gratis := false
				for bf in io.get("buffs", []):
					if String(bf.b) == "occasione":
						gratis = true
				spento = spento or not gratis
			var nome_pts := String(Dati.CLASSES.get(String(sk.get("cls", "")), {}).get("pts", {}).get("name", "Punti"))
			tooltip_text = "%s%s\n%s%s%s" % [nome, ("  —  " + Hud.NOMI_RUOLO[ruolo]) if Hud.NOMI_RUOLO.has(ruolo) else "", sk.get("desc", ""), ("\nCosto: %d" % int(sk.cost)) if sk.has("cost") else "", ("\nCosto: %d %s" % [pts_costo, nome_pts]) if pts_costo > 0 else ""]
			TecnicheDestriero.imposta_tasto(self, sk, io)      # tecniche a cavallo: livello del destriero richiesto
		elif v is Dictionary and v.get("k") == "i" and Dati.ITEMS.has(v.id):
			var it: Dictionary = Dati.ITEMS[v.id]
			ogg = String(v.id)
			nome = String(it.name)
			colore = Color(0.85, 0.85, 0.8)
			tooltip_text = nome
		queue_redraw()

	func tempo(ora: int, ricariche: Dictionary, gcd_fine: float, gcd_durata: float) -> void:
		var q := 0.0
		var s := 0.0
		if voce is Dictionary and voce.get("k") == "s":
			var sk: Dictionary = Dati.SKILLS.get(voce.id, {})
			if ricariche.has(voce.id):
				var c: Dictionary = ricariche[voce.id]
				if float(c.fine) > ora:
					q = (float(c.fine) - ora) / maxf(1.0, float(c.durata))
					s = (float(c.fine) - ora) / 1000.0
			if not sk.get("offgcd", false) and gcd_fine > ora:
				var qg := (gcd_fine - ora) / maxf(1.0, gcd_durata)
				if qg > q:
					q = qg
					s = 0.0
		if absf(q - quota) > 0.005 or int(s * 10) != int(secondi * 10):
			quota = q
			secondi = s
			queue_redraw()

	var _giu := false

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				# si attiva al rilascio, così tenendo premuto si può trascinare il tasto altrove
				if ev.pressed:
					_giu = true
				elif _giu:
					_giu = false
					if Rect2(Vector2.ZERO, size).has_point(ev.position):
						premuto.emit(indice)
				accept_event()
			elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed and voce != null:
				Rete.manda({"t": "qb", "i": indice, "v": null})
				accept_event()

	func _get_drag_data(_p: Vector2) -> Variant:
		_giu = false
		if not (voce is Dictionary):
			return null
		if not ogg.is_empty():
			set_drag_preview(IconeOggetti.Vista.new(ogg, 44.0))
		elif not icona.is_empty():
			set_drag_preview(Icone.Vista.new(icona, 44.0))
		else:
			var l := Label.new()
			l.text = glifo
			l.add_theme_font_size_override("font_size", 28)
			set_drag_preview(l)
		return {"tipo": "tasto", "i": indice, "v": voce}

	func _can_drop_data(_p: Vector2, d: Variant) -> bool:
		return d is Dictionary and String(d.get("tipo", "")) in ["tasto", "tec", "ogg"]

	func _drop_data(_p: Vector2, d: Variant) -> void:
		match String(d.tipo):
			"tec":
				Rete.manda({"t": "qb", "i": indice, "v": {"k": "s", "id": d.id}})
			"ogg":
				Rete.manda({"t": "qb", "i": indice, "v": {"k": "i", "id": d.id}})
			"tasto":
				if int(d.i) != indice:
					Rete.manda({"t": "qb", "i": int(d.i), "v": voce})
					Rete.manda({"t": "qb", "i": indice, "v": d.v})
		Suoni.suona("clic", -10.0)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_style_box(Hud.stile(Color(0.08, 0.07, 0.06, 0.9), Hud.ORO.darkened(0.45), 5, 2), r)
		var f := ThemeDB.fallback_font
		if not ogg.is_empty():
			IconeOggetti.disegna(self, ogg, Rect2(3, 3, size.x - 6, size.y - 6), spento)
		elif not icona.is_empty():
			Icone.disegna(self, icona, Rect2(3, 3, size.x - 6, size.y - 6), spento)
		elif not glifo.is_empty():
			var c := colore if not spento else colore.darkened(0.6)
			var larg := f.get_string_size(glifo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			draw_string(f, Vector2((size.x - larg) * 0.5, 40), glifo, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, c)
		if quota > 0.0:
			draw_rect(Rect2(2, 2 + (size.y - 4) * (1.0 - quota), size.x - 4, (size.y - 4) * quota), Color(0, 0, 0, 0.62))
			if secondi >= 1.0:
				var t := str(int(ceil(secondi)))
				var lt := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
				draw_string_outline(f, Vector2((size.x - lt) * 0.5, 36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 4, Color.BLACK)
				draw_string(f, Vector2((size.x - lt) * 0.5, 36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
		if acceso:
			var p := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.012)
			var cb: Color = Hud.RUOLI.get(ruolo, Color.WHITE)
			draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(cb.r, cb.g, cb.b, p), false, 3.0)
			draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(cb.r, cb.g, cb.b, p * 0.18), true)
		if base and risvegliato:            # colpo base risvegliato: cornice e velo d'oro
			draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(1.0, 0.85, 0.3, 0.95), false, 3.0)
			draw_rect(Rect2(4, 4, size.x - 8, size.y - 8), Color(1.0, 0.75, 0.2, 0.2), true)
		for k in range(pts_costo):          # costo in Punti: rombi in basso a destra
			var cx := size.x - 9.0 - k * 9.0
			var cy := size.y - 13.0
			var rombo := PackedVector2Array([Vector2(cx, cy - 4.5), Vector2(cx + 4.0, cy), Vector2(cx, cy + 4.5), Vector2(cx - 4.0, cy)])
			draw_colored_polygon(rombo, Color(0, 0, 0, 0.9))
			draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 3.2), Vector2(cx + 2.8, cy), Vector2(cx, cy + 3.2), Vector2(cx - 2.8, cy)]), Color(1.0, 0.82, 0.3) if not spento else Color(0.5, 0.45, 0.35))
		if ripetuta and quota <= 0.0:       # appena usata: velo scuro e segno di ripetizione
			draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(0.05, 0.0, 0.1, 0.45))
			draw_arc(size * 0.5, 11.0, 0.6, TAU - 0.5, 14, Color(0.85, 0.7, 1.0, 0.9), 2.5)
			draw_colored_polygon(PackedVector2Array([size * 0.5 + Vector2(11, -9), size * 0.5 + Vector2(15, 0), size * 0.5 + Vector2(5, -1)]), Color(0.85, 0.7, 1.0, 0.9))
		draw_string_outline(f, Vector2(5, 14), Tasti.nome_barra(indice), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 4, Color(0, 0, 0, 0.9))
		draw_string(f, Vector2(5, 14), Tasti.nome_barra(indice), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.9, 0.9, 0.85))
		if Hud.RUOLI.has(ruolo):
			draw_rect(Rect2(8, size.y - 6, size.x - 16, 3), Hud.RUOLI[ruolo])
		TecnicheDestriero.disegna_tasto(self)


# ------------------------------------------------------------------ icona di un effetto attivo
class Icona:
	extends Control
	var glifo := "?"
	var icona := ""                # id dell'icona disegnata (vuoto: si usa il glifo)
	var colore := Color.WHITE
	var secondi := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(30, 30)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		draw_style_box(Hud.stile(Color(0.05, 0.05, 0.05, 0.9), colore.darkened(0.2), 4, 2), Rect2(Vector2.ZERO, size))
		var f := ThemeDB.fallback_font
		if not icona.is_empty():
			Icone.disegna(self, icona, Rect2(2, 2, size.x - 4, size.y - 4))
		else:
			var larg := f.get_string_size(glifo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			draw_string(f, Vector2((size.x - larg) * 0.5, 19), glifo, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, colore)
		if secondi > 0.0 and secondi < 36000.0:      # le auree non scadono: niente conto alla rovescia
			var t := str(int(ceil(secondi)))
			var lt := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string_outline(f, Vector2(size.x - lt - 2, size.y - 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, 3, Color.BLACK)
			draw_string(f, Vector2(size.x - lt - 2, size.y - 2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)
