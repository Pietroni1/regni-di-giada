class_name Creazione
extends Control
## La creazione del personaggio e il cambio d'aspetto, sopra la scena della soglia. La apre accesso.gd (`Accesso.creazione`).
## A sinistra le schede (regno, classe, volto, capelli, pelle, segni), a destra che cosa si sta scegliendo e «Come sarai»
## (i cinque gradi dell'armatura da provare addosso), in basso il nome. Ogni scelta si vede subito sulla figura.
## Testi da Dati.gioco.PRESENTAZIONI, tabelle dell'aspetto da Dati.gioco.ASPETTO (vedi aspetto.gd).

signal pronta(dati: Dictionary)                              # {name, cls, kd, sex, asp}
signal salvata(id: int, sesso: String, asp: Dictionary)
signal abbandona

const SCHEDE := {"regno": "Regno", "classe": "Classe", "volto": "Volto", "capelli": "Capelli", "pelle": "Pelle", "segni": "Segni"}
const TITOLI := {"regno": "Il tuo regno", "classe": "La tua classe", "volto": "Il volto", "capelli": "I capelli", "pelle": "Carnagione e occhi", "segni": "Segni e trucco"}
const ASPETTO := ["volto", "capelli", "pelle", "segni"]
const GIRI := {"capelli": 0.55, "volto": 0.46}               # quanto è girata la figura nelle schede del viso (di tre quarti rende di più)
const TRUCCO := "Trascina per girare la figura, rotella per avvicinarti."
const LINGUE := 92.0                                         # larghezza delle linguette, del pannello e della colonna di destra
const SIN := 376.0
const DES := 460.0
const BORDO := 24.0

var soglia: Soglia = null
var personaggi: Array = []                                   # quelli che ci sono già (per suggerire il regno)
var primo := false                                           # il primo personaggio dell'account
var esistente := false                                       # si cambia l'aspetto a uno che c'è già
var info := {}                                               # cls, kd, sx, asp… come nelle voci di `chars`
var grado := 4
var toccato := false                                         # l'aspetto l'ha scelto chi gioca: cambiando classe si tiene
var scheda := ""

var _dado := RandomNumberGenerator.new()
var _ritratti: Ritratti
var _lingue := {}
var _titolo: HBoxContainer
var _cenno: Label
var _dentro: Stile.Scorri
var _pannello: PanelContainer
var _info: PanelContainer
var _info_s: Stile.Scorri
var _info_v: VBoxContainer
var _come: PanelContainer
var _gradi: Array[Button] = []
var _grado_nome: Label
var _viste := {}
var _nome: LineEdit = null
var _segno_nome: Control
var _fumetto: PanelContainer
var _fumetto_t: Label
var _fumetto_err := false
var _rifiutato := ""                                         # il nome che il server non ha voluto (già in uso)…
var _perche := ""                                            # …e che cosa si dice a chi lo riscrive
var _saluto: Control = null
var _consiglio: Control = null
var _quadri: Array = []                                      # riquadri coi ritratti della scheda aperta: [Quadro, vista, aspetto]
var _da_applicare := false
var _da_ritrarre := -1.0
var _trascina := false
var _vista := "figura"
var _col_copricapo := false
var _nuda := false                                           # la maschera è stata tolta per far vedere il viso


# ------------------------------------------------------------------ avvio
func inizia(da: Dictionary) -> void:
	_dado.randomize()
	esistente = da.has("id")
	info = da.duplicate(true)
	if not Dati.CLASSES.has(String(info.get("cls", ""))):
		info["cls"] = _classe_nuova()
	if not Dati.KINGDOMS.has(String(info.get("kd", ""))):
		info["kd"] = String(personaggi[0].get("kd", "")) if not personaggi.is_empty() else String(Dati.KINGDOMS.keys()[_dado.randi_range(0, Dati.KINGDOMS.size() - 1)])
	if not String(info.get("sx", "")) in ["m", "f"]:
		info["sx"] = "m" if _dado.randf() < 0.5 else "f"
	toccato = bool(info.get("toccato", esistente))
	if not (info.get("asp") is Dictionary) or (info.asp as Dictionary).is_empty():
		info["asp"] = Aspetto.di_classe(String(info.cls), _donna())
	if info.has("grado"):
		grado = int(info.grado)
	elif info.has("b"):
		grado = clampi(int((Dati.ITEMS.get(String(info.b), {}) as Dictionary).get("tier", 0)), 0, 4) if info.b != null else 0
	if not esistente:
		info.merge(Soglia.vesti(String(info.cls), grado), true)
	_ritratti = Ritratti.new()
	add_child(_ritratti)
	_costruisci()
	if soglia != null:
		soglia.giro(0.0)
		soglia.regno(String(info.kd))
		_vesti()
		soglia.posa("figura")
	resized.connect(_misure)
	for p in [_pannello, _info, _come]:
		p.minimum_size_changed.connect(_misure, CONNECT_DEFERRED)
	_misure()
	apri("volto" if esistente else "regno")


## La prima classe che chi gioca non ha ancora.
func _classe_nuova() -> String:
	for c in Dati.CLASSES:
		if not personaggi.any(func(p: Dictionary) -> bool: return String(p.get("cls", "")) == c):
			return c
	return String(Dati.CLASSES.keys()[0])


## Le scelte fatte finora, per riprenderle se si cambia schermata.
func bozza() -> Dictionary:
	var b := info.duplicate(true)
	b["grado"] = grado
	b["toccato"] = toccato
	b["nome"] = _nome.text if _nome != null else ""
	return b


func _donna() -> bool:
	return String(info.get("sx", "m")) == "f"


func _asp() -> Dictionary:
	return info.asp


# ------------------------------------------------------------------ l'impianto
func _costruisci() -> void:
	for v in [["sinistra", 0.80, 0.22], ["destra", 0.66, 0.20], ["basso", 0.50, 0.05]]:
		var o := Stile.Velatura.new(v[0], Color(0.020, 0.011, 0.009, v[1]), v[2])
		match v[0]:
			"sinistra":
				o.anchor_bottom = 1.0
				o.offset_right = 690.0
			"destra":
				o.anchor_left = 1.0
				o.anchor_right = 1.0
				o.anchor_bottom = 1.0
				o.offset_left = -640.0
			_:
				o.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
				o.offset_top = -170.0
		add_child(o)
	# linguette
	var l := Stile.colonna(6)
	l.position = Vector2(BORDO, BORDO)
	add_child(l)
	var gruppo := ButtonGroup.new()
	for s in SCHEDE:
		if esistente and not s in ASPETTO:
			continue
		var b := Linguetta.new(s, SCHEDE[s])
		b.button_group = gruppo
		b.pressed.connect(apri.bind(s))
		l.add_child(b)
		_lingue[s] = b
	var via := Linguetta.new("indietro", "Indietro", true)
	via.set_meta("nome", "indietro")
	via.pressed.connect(esci)
	via.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	via.offset_left = BORDO
	via.offset_right = BORDO + LINGUE
	via.offset_top = -BORDO - 78.0
	via.offset_bottom = -BORDO + 2.0
	add_child(via)
	# pannello di sinistra: alto quanto serve
	var sin := Stile.colonna(0)
	sin.anchor_bottom = 1.0
	sin.offset_left = BORDO + LINGUE + 6.0
	sin.offset_right = sin.offset_left + SIN
	sin.offset_top = BORDO
	sin.offset_bottom = -BORDO
	add_child(sin)
	_pannello = PanelContainer.new()
	_pannello.custom_minimum_size.y = l.get_combined_minimum_size().y
	sin.add_child(_pannello)
	var v := Stile.colonna(8)
	_pannello.add_child(v)
	_titolo = Stile.riga(8)
	v.add_child(_titolo)
	_cenno = Stile.testo("", 16, Stile.TESTO_2)
	v.add_child(_cenno)
	v.add_child(Stile.spazio(2))
	_dentro = Stile.Scorri.new(8)
	v.add_child(_dentro)
	# colonna di destra
	var des := Stile.colonna(5)
	des.anchor_left = 1.0
	des.anchor_right = 1.0
	des.anchor_bottom = 1.0
	des.offset_left = -BORDO - DES
	des.offset_right = -BORDO
	des.offset_top = BORDO
	des.offset_bottom = -BORDO
	add_child(des)
	_info = PanelContainer.new()
	des.add_child(_info)
	_info_s = Stile.Scorri.new(9)
	_info.add_child(_info_s)
	_info_v = _info_s.dentro
	des.add_child(Stile.molla())
	_come = PanelContainer.new()
	des.add_child(_come)
	_fai_come()
	_fai_barra()
	if primo:
		_fai_saluto()
	else:
		_fai_consiglio(1.0)
	Stile.appari(sin, Vector2.ZERO, 0.5, 0.15)
	Stile.appari(l, Vector2.ZERO, 0.5)
	Stile.appari(des, Vector2.ZERO, 0.5, 0.3)


## Misure che dipendono dalla finestra: quanto può essere alto il pannello, quanta scena resta libera.
func _misure() -> void:
	_dentro.entro(_pannello, size.y - BORDO * 2.0)
	_info_s.entro(_info, size.y - BORDO * 2.0 - 10.0 - _come.get_combined_minimum_size().y)
	if soglia != null and size.x > 0.0:
		soglia.margini((BORDO + LINGUE + 6.0 + SIN) / size.x, (BORDO + DES) / size.x)


## Una linguetta: emblema e nome, uno sotto l'altro.
class Linguetta:
	extends Button
	var id := ""
	var nome := ""
	var sciolta := false                                     # «Indietro»: senza cornice

	func _init(i: String, n: String, senza_cornice := false) -> void:
		id = i
		nome = n
		sciolta = senza_cornice
		tooltip_text = ""
		toggle_mode = not sciolta
		custom_minimum_size = Vector2(LINGUE, 80)
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		Stile.sonoro(self, "ui_indietro" if sciolta else "ui_scelta")

	func _draw() -> void:
		var ci := get_canvas_item()
		var r := Rect2(Vector2.ONE, size - Vector2(2, 2))
		var acceso := button_pressed and not sciolta
		var sopra := is_hovered()
		if not sciolta:
			var s := Stile.d_smussi(r, 7.0)
			if acceso:
				Stile.d_ombra(ci, r.grow(-2), 13.0, Color(ORO_T, 0.30))
				Stile.d_riempi(ci, s, Color(0.285, 0.170, 0.105, 0.97), Color(0.120, 0.070, 0.045, 0.98))
			else:
				Stile.d_riempi(ci, s, Color(0.165, 0.115, 0.080, 0.80 if sopra else 0.66), Color(0.070, 0.046, 0.032, 0.84))
			Stile.d_linea(ci, s, Stile.ORO_CHIARO.lerp(Stile.ORO, 0.4) if acceso else (Color(Stile.ORO, 0.75) if sopra else Color(Stile.FILO, 0.36)), 1.8 if acceso else 1.2, true)
			if acceso:                                       # la punta verso il pannello
				var m := Vector2(size.x + 1.0, size.y * 0.5)
				Stile.d_riempi(ci, Stile.d_rombo(m, 5.0, 5.0), Stile.ORO_CHIARO, Stile.ORO)
		if Stile.a_fuoco(self):
			Stile.d_linea(ci, Stile.d_smussi(r.grow(-3), 5.0), Color(Stile.GIADA_CHIARA, 0.85), 1.5, true)
		var spento := 0.0 if acceso or sopra or sciolta else 0.28
		var l := 38.0
		Emblemi.disegna(self, id, Rect2((size.x - l) * 0.5, 9, l, l), Emblemi.LUCE.darkened(spento), Emblemi.MEZZO.darkened(spento), Emblemi.BUIO.darkened(spento))
		draw_string(Stile.titoli(), Vector2(0, size.y - 12), nome, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Stile.ORO_CHIARO if acceso or sopra else Stile.TESTO_2)

	const ORO_T := Color(0.86, 0.72, 0.40)


## Un riquadro da scegliere col ritratto (o col nome, finché il ritratto non è pronto).
class Quadro:
	extends Button
	var ritratto: Texture2D = null
	var nome := ""

	func _init(n: String, misura := Vector2(80, 80)) -> void:
		nome = n
		tooltip_text = n
		toggle_mode = true
		custom_minimum_size = misura
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		Stile.sonoro(self, "ui_scelta")

	func mostra(t: Texture2D) -> void:
		ritratto = t
		queue_redraw()

	func _draw() -> void:
		var ci := get_canvas_item()
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var s := Stile.d_smussi(r, 6.0)
		if button_pressed:
			Stile.d_ombra(ci, r.grow(-1), 9.0, Color(Stile.ORO, 0.42))
		Stile.d_riempi(ci, s, Color(0.340, 0.165, 0.090) if button_pressed or is_hovered() else Color(0.190, 0.115, 0.075), Color(0.060, 0.034, 0.024))
		if ritratto != null:
			# riempie il riquadro: quello che avanza in altezza o in larghezza si taglia
			var t := ritratto.get_size()
			var parte := t * (r.size / maxf(r.size.x, r.size.y))
			draw_texture_rect_region(ritratto, r.grow(-1), Rect2((t - parte) * 0.5, parte))
		else:
			var f := get_theme_default_font()
			var pezzi := nome.split(" ")
			for i in range(pezzi.size()):
				draw_string(f, Vector2(3, size.y * 0.5 + 6 + (i - (pezzi.size() - 1) * 0.5) * 17), pezzi[i], HORIZONTAL_ALIGNMENT_CENTER, size.x - 6, 15, Stile.TESTO_2)
		var filo := Color(Stile.FILO, 0.42)
		if button_pressed:
			filo = Stile.ORO_CHIARO.lerp(Stile.ORO, 0.35)
		elif is_hovered():
			filo = Color(Stile.ORO, 0.85)
		Stile.d_linea(ci, s, filo, 2.0 if button_pressed else 1.3, true)
		if button_pressed:
			Stile.d_riempi(ci, Stile.d_rombo(Vector2(size.x * 0.5, r.end.y), 4.6, 4.6), Stile.ORO_CHIARO, Stile.ORO)
		if Stile.a_fuoco(self):
			Stile.d_linea(ci, Stile.d_smussi(r.grow(-3), 4.0), Color(Stile.GIADA_CHIARA, 0.9), 1.6, true)


## Un grado dell'armatura: il ritratto del busto della propria classe con quell'armatura (finché non è pronto, l'icona del
## pezzo, o la figura per «senza armatura»).
class Grado:
	extends Button
	var pezzo := ""
	var donna := false
	var ritratto: Texture2D = null

	func _init(p: String, f: bool) -> void:
		pezzo = p
		donna = f
		toggle_mode = true
		custom_minimum_size = Vector2(66, 66)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for s in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		Stile.sonoro(self, "ui_scelta")

	func mostra(t: Texture2D) -> void:
		ritratto = t
		queue_redraw()

	func _draw() -> void:
		var ci := get_canvas_item()
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		var s := Stile.d_smussi(r, 6.0)
		if button_pressed:
			Stile.d_ombra(ci, r.grow(-1), 9.0, Color(Stile.ORO, 0.42))
		var chiaro := button_pressed or is_hovered()
		if ritratto != null:
			Stile.d_riempi(ci, s, Color(0.400, 0.180, 0.095) if chiaro else Color(0.225, 0.130, 0.082), Color(0.072, 0.038, 0.026))
		else:
			Stile.d_riempi(ci, s, Color(0.300, 0.150, 0.085) if chiaro else Color(0.165, 0.102, 0.068), Color(0.055, 0.032, 0.023))
		var l := minf(r.size.x, r.size.y) - 8.0
		var q := Rect2(r.get_center() - Vector2(l, l) * 0.5, Vector2(l, l))
		if ritratto != null:
			var t := ritratto.get_size()
			var parte := t * (r.size / maxf(r.size.x, r.size.y))
			draw_texture_rect_region(ritratto, r.grow(-1), Rect2((t - parte) * 0.5, parte))
		elif pezzo != "":
			IconeOggetti.disegna(self, pezzo, q)
		else:
			Emblemi.disegna(self, "donna" if donna else "uomo", q.grow(-3))
		Stile.d_linea(ci, s, Stile.ORO_CHIARO.lerp(Stile.ORO, 0.35) if button_pressed else (Color(Stile.ORO, 0.85) if is_hovered() else Color(Stile.FILO, 0.42)), 2.0 if button_pressed else 1.3, true)
		if button_pressed:
			Stile.d_riempi(ci, Stile.d_rombo(Vector2(size.x * 0.5, r.end.y), 4.6, 4.6), Stile.ORO_CHIARO, Stile.ORO)
		if Stile.a_fuoco(self):
			Stile.d_linea(ci, Stile.d_smussi(r.grow(-3), 4.0), Color(Stile.GIADA_CHIARA, 0.9), 1.6, true)


# ------------------------------------------------------------------ le schede
func apri(nome: String) -> void:
	if not SCHEDE.has(nome) or (esistente and not nome in ASPETTO):
		return
	var prima := scheda
	scheda = nome
	(_lingue[nome] as Button).button_pressed = true
	_riempi()
	_dentro.scroll_vertical = 0
	_fai_info()
	if soglia != null:
		var era_viso := prima in ASPETTO
		if nome in ASPETTO:
			_inquadra("volto")
			if nome == "capelli":
				soglia.avvicina(-0.30)
		elif era_viso or prima == "":
			_inquadra("figura")
	if prima != "":
		_togli_saluto()


## Il contenuto della scheda aperta (si rifà quando cambia tutto in un colpo: «A caso», uomo o donna).
func _riempi() -> void:
	_ritratti.svuota()
	_quadri.clear()
	for f in _titolo.get_children():
		_titolo.remove_child(f)
		f.queue_free()
	_titolo.add_child(Stile.titolo(TITOLI[scheda], 30))
	_cenno.text = String((_testi().get("schede", {}) as Dictionary).get(scheda, ""))
	if esistente:                                             # «potrai cambiarlo anche dopo»: lo si sta facendo
		_cenno.text = _primo_periodo(_cenno.text) if scheda == "volto" else _cenno.text
	_cenno.visible = _cenno.text != ""
	var v := _dentro.dentro
	for f in v.get_children():
		v.remove_child(f)
		f.queue_free()
	match scheda:
		"regno": _fai_regno(v)
		"classe": _fai_classe(v)
		"volto": _fai_volto(v)
		"capelli": _fai_capelli(v)
		"pelle": _fai_pelle(v)
		"segni": _fai_segni(v)


static func _testi() -> Dictionary:
	return Dati.gioco.get("PRESENTAZIONI", {})


## Il titolo di una parte della scheda e, a destra, il nome di ciò che è scelto.
func _sezione(v: VBoxContainer, nome: String, scelto := "") -> Label:
	var r := Stile.riga(8)
	r.add_child(Stile.scritta(nome, 20, Color(0.93, 0.82, 0.56)))
	r.add_child(Stile.molla())
	var l := Stile.testo(scelto, 16, Stile.TESTO)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.set_meta("scelto", scelto)
	r.add_child(l)
	v.add_child(r)
	return l


## Il nome della voce sotto il puntatore compare al posto di quello scelto.
static func _racconta(b: Button, nome: String, l: Label) -> void:
	b.mouse_entered.connect(func() -> void:
		l.text = nome
		l.add_theme_color_override("font_color", Stile.ORO_CHIARO))
	b.mouse_exited.connect(func() -> void:
		l.text = String(l.get_meta("scelto"))
		l.add_theme_color_override("font_color", Stile.TESTO))


static func _scelto(l: Label, nome: String) -> void:
	l.set_meta("scelto", nome)
	l.text = nome


## Una griglia di riquadri coi ritratti. `aspetto.call(i)` dà l'aspetto da ritrarre, `su.call(i)` fa la scelta.
func _griglia(v: VBoxContainer, titolo: String, nomi: Array, scelta: int, colonne: int, alta: float, vista: String, aspetto: Callable, su: Callable) -> void:
	var l := _sezione(v, titolo, String(nomi[scelta]) if scelta >= 0 and scelta < nomi.size() else "")
	var g := GridContainer.new()
	g.columns = colonne
	g.add_theme_constant_override("h_separation", 5)
	g.add_theme_constant_override("v_separation", 5)
	v.add_child(g)
	var gruppo := ButtonGroup.new()
	for i in range(nomi.size()):
		var q := Quadro.new(String(nomi[i]), Vector2(0, alta))
		q.button_group = gruppo
		q.button_pressed = i == scelta
		q.pressed.connect(func() -> void:
			_scelto(l, String(nomi[i]))
			su.call(i))
		_racconta(q, String(nomi[i]), l)
		g.add_child(q)
		if soglia != null:                                    # senza la scena (prove automatiche) restano i nomi
			_quadri.append([q, vista, aspetto.bind(i)])
	_da_ritrarre = 0.0


## Il ritratto è pronto: va nel suo riquadro, se c'è ancora. (Una funzione al volo che si porta dietro il riquadro fa scrivere un errore a Godot quando il riquadro non c'è più.)
static func _consegna(t: Texture2D, a_chi: WeakRef) -> void:
	var q = a_chi.get_ref()
	if q != null:
		q.mostra(t)


## Chiede i ritratti della scheda aperta (di nuovo, quando cambiano tinta o pelle).
func _ritrai() -> void:
	_ritratti.svuota()
	for q in _quadri:
		var riq: Quadro = q[0]
		_ritratti.chiedi(info, (q[2] as Callable).call(), q[1], _consegna.bind(weakref(riq)))
	if scheda == "pelle":
		_ritrai_gradi()


## Una fila di campioni di colore.
func _campioni(v: VBoxContainer, titolo: String, voci: Array, scelta: int, su: Callable, iride := false, misura := 44.0) -> void:
	var l := _sezione(v, titolo, String(voci[clampi(scelta, 0, voci.size() - 1)].nome))
	var g := HFlowContainer.new()
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 4)
	v.add_child(g)
	var gruppo := ButtonGroup.new()
	for i in range(voci.size()):
		var c := Stile.Campione.new(Dati.colore(int(voci[i].c)), String(voci[i].nome), misura, iride)
		c.button_group = gruppo
		c.button_pressed = i == scelta
		c.pressed.connect(func() -> void:
			_scelto(l, String(voci[i].nome))
			su.call(i))
		_racconta(c, String(voci[i].nome), l)
		g.add_child(c)


## Uomo o donna. Cambiando, dell'aspetto già scelto resta ciò che sta anche sull'altro corpo.
func _fai_sesso(v: VBoxContainer) -> void:
	var h := Stile.riga(6)
	var g := ButtonGroup.new()
	for s in [["m", "uomo", "Uomo"], ["f", "donna", "Donna"]]:
		var b := Emblemi.Tasto.new(s[1], "", s[2], "Voce", "ui_scelta")
		b.toggle_mode = true
		b.button_group = g
		b.button_pressed = String(info.sx) == s[0]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 44
		b.set_meta("nome", s[1])
		b.pressed.connect(_cambia_sesso.bind(s[0]))
		h.add_child(b)
	v.add_child(h)


func _fai_regno(v: VBoxContainer) -> void:
	var g := ButtonGroup.new()
	for id in Dati.KINGDOMS:
		var k: Dictionary = Dati.KINGDOMS[id]
		var c := Stile.Carta.new(116, Stile.regno(id))
		c.button_group = g
		c.button_pressed = id == String(info.kd)
		c.set_meta("nome", id)
		c.pressed.connect(_cambia_regno.bind(id))
		c.dentro.add_child(Emblemi.Vista.new(id, 86, Stile.regno(id)))
		var t := Stile.colonna(-1)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(Stile.testo(_regno_di(k)[0], 16, Stile.TESTO_2, false, 1))
		t.add_child(Stile.scritta(_regno_di(k)[1], 25, Stile.ORO_CHIARO))
		t.add_child(Stile.testo(String(k.get("villageName", "")), 16, Stile.regno(id, true), false, 1))
		c.dentro.add_child(t)
		v.add_child(c)


## «Regno della Fenice Vermiglia» → ["Regno della", "Fenice Vermiglia"].
static func _regno_di(k: Dictionary) -> Array:
	var n := String(k.get("name", ""))
	for p in ["Regno della ", "Regno del ", "Regno di "]:
		if n.begins_with(p):
			return [p.strip_edges(), n.trim_prefix(p)]
	return ["", n]


func _fai_classe(v: VBoxContainer) -> void:
	_fai_sesso(v)
	var g := ButtonGroup.new()
	for id in Dati.CLASSES:
		var k: Dictionary = Dati.CLASSES[id]
		var p: Dictionary = (_testi().get("classi", {}) as Dictionary).get(id, {})
		var c := Stile.Carta.new(94, Stile.classe(id))
		c.button_group = g
		c.button_pressed = id == String(info.cls)
		c.set_meta("nome", id)
		c.pressed.connect(_cambia_classe.bind(id))
		c.dentro.add_child(Emblemi.Vista.new(id, 70, Stile.classe(id)))
		var t := Stile.colonna(1)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_child(Stile.scritta(String(k.get("name", id)), 27, Stile.ORO_CHIARO))
		var ruolo := String(p.get("ruolo", ""))
		t.add_child(Stile.testo(ruolo if ruolo != "" else String(k.get("title", "")), 16, Stile.TESTO_2, false, 1))
		c.dentro.add_child(t)
		if int(p.get("passo", 0)) > 0:
			c.dentro.add_child(Passo.new(int(p.passo)))
		v.add_child(c)


## La difficoltà di una classe: tre rombi, accesi quanto serve.
class Passo:
	extends Control
	var quanto := 1

	func _init(q: int) -> void:
		quanto = q
		custom_minimum_size = Vector2(52, 18)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_PASS
		tooltip_text = "Difficoltà: %d su 3" % q

	func _draw() -> void:
		var ci := get_canvas_item()
		for i in range(3):
			var c := Vector2(9 + i * 17, size.y * 0.5)
			if i < quanto:
				Stile.d_riempi(ci, Stile.d_rombo(c, 7, 7), Stile.ORO_CHIARO, Stile.ORO)
			else:
				Stile.d_riempi(ci, Stile.d_rombo(c, 7, 7), Color(Stile.POZZO, 0.8), Color(Stile.POZZO, 0.8))
			Stile.d_linea(ci, Stile.d_rombo(c, 7, 7), Color(Stile.ORO, 0.9 if i < quanto else 0.45), 1.2, true)


func _fai_volto(v: VBoxContainer) -> void:
	if esistente:
		_fai_sesso(v)
	var pronti: Array = Aspetto.tabelle().get("volti", {}).get("f" if _donna() else "m", [])
	var qui := -1
	for i in range(pronti.size()):
		if _uguali(pronti[i].vis, _asp().get("vis", [])):
			qui = i
	var cursori: Array[Stile.Cursore] = []
	_griglia(v, "Volti pronti", pronti.map(func(p: Dictionary) -> String: return p.nome), qui, 3, 86.0, "volto",
			func(i: int) -> Dictionary: return _con("vis", (pronti[i].vis as Array).duplicate()),
			func(i: int) -> void:
				_asp()["vis"] = (pronti[i].vis as Array).duplicate()
				for k in range(cursori.size()):
					cursori[k].metti(int(_asp().vis[k]))
				_tocca())
	var riquadri := _quadri.duplicate()
	v.add_child(Stile.spazio(1))
	_sezione(v, "Ritocchi")
	var tratti: Array = Aspetto.tabelle().get("lineamenti", [])
	var vis: Array = _asp().get("vis", [])
	while vis.size() < tratti.size():
		vis.append(0)
	_asp()["vis"] = vis
	for i in range(tratti.size()):
		var t: Dictionary = tratti[i]
		var c := Stile.Cursore.new(String(t.nome), String(t.meno), String(t.piu), int(vis[i]))
		c.cambiato.connect(func(x: int) -> void:
			_asp().vis[i] = x
			for q in riquadri:                               # non è più uno dei volti pronti
				(q[0] as Button).set_pressed_no_signal(false)
				(q[0] as Button).queue_redraw()
			_tocca())
		v.add_child(c)
		cursori.append(c)


static func _uguali(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in range(a.size()):
		if int(a[i]) != int(b[i]):
			return false
	return true


## Una copia dell'aspetto di adesso con una voce diversa (per i ritratti).
func _con(voce: String, valore, altra := "", valore2 = null) -> Dictionary:
	var a := _asp().duplicate(true)
	a[voce] = valore
	if altra != "":
		a[altra] = valore2
	return a


func _fai_capelli(v: VBoxContainer) -> void:
	var stili := Aspetto.capelli_per(_donna())
	var qui := -1
	for i in range(stili.size()):
		if String(stili[i].id) == String(_asp().get("cap", "")):
			qui = i
	_griglia(v, "Acconciatura", stili.map(func(c: Dictionary) -> String: return c.nome), qui, 4, 84.0, "capelli",
			func(i: int) -> Dictionary: return _con("cap", stili[i].id),
			func(i: int) -> void: _metti("cap", stili[i].id))
	v.add_child(Stile.spazio(1))
	_campioni(v, "Tinta", Aspetto.tabelle().get("tinte", []), int(_asp().get("tin", 0)), func(i: int) -> void:
		_metti("tin", i)
		_da_ritrarre = 0.18)
	if not _donna():
		v.add_child(Stile.spazio(1))
		var barbe: Array = Aspetto.tabelle().get("barbe", [])
		_griglia(v, "Barba", barbe, int(_asp().get("bar", 0)), 4, 84.0, "barba",
				func(i: int) -> Dictionary: return _con("bar", i),
				func(i: int) -> void: _metti("bar", i))


func _fai_pelle(v: VBoxContainer) -> void:
	_campioni(v, "Carnagione", Aspetto.tabelle().get("pelli", []), int(_asp().get("pel", 0)), func(i: int) -> void: _metti("pel", i), false, 78.0)
	v.add_child(Stile.spazio(6))
	_campioni(v, "Occhi", Aspetto.tabelle().get("occhi", []), int(_asp().get("occ", 0)), func(i: int) -> void: _metti("occ", i), true, 62.0)


func _fai_segni(v: VBoxContainer) -> void:
	var t := Aspetto.tabelle()
	var segni: Array = t.get("segni", [])
	var tinte := Stile.colonna(8)
	var qui := int(_asp().get("seg", 0))
	_griglia(v, "Segni del volto", segni.map(func(s: Dictionary) -> String: return s.nome), qui, 3, 88.0, "segni",
			func(i: int) -> Dictionary: return _con("seg", i),
			func(i: int) -> void:
				_metti("seg", i)
				tinte.visible = bool(segni[i].get("tinta", false)))
	v.add_child(tinte)
	_campioni(tinte, "Colore del segno", t.get("tinteSegni", []), int(_asp().get("sti", 0)), func(i: int) -> void:
		_metti("sti", i)
		_da_ritrarre = 0.18)
	tinte.visible = qui < segni.size() and bool(segni[qui].get("tinta", false))
	v.add_child(Stile.spazio(1))
	var trucchi: Array = t.get("trucchi", [])
	_griglia(v, "Trucco", trucchi.map(func(s: Dictionary) -> String: return s.nome), int(_asp().get("tru", 0)), 3, 88.0, "segni",
			func(i: int) -> Dictionary: return _con("tru", i, "seg", 0),
			func(i: int) -> void: _metti("tru", i))


# ------------------------------------------------------------------ le scelte
func _metti(voce: String, valore) -> void:
	_asp()[voce] = valore
	_tocca()


func _tocca() -> void:
	toccato = true
	_da_applicare = true


func _cambia_regno(id: String) -> void:
	if id == String(info.kd):
		return
	info.kd = id
	if soglia != null:
		soglia.regno(id)
	_vesti()
	_fai_info()
	_ritrai_gradi()


func _cambia_classe(id: String) -> void:
	if id == String(info.cls):
		return
	info.cls = id
	if not toccato:
		info["asp"] = Aspetto.di_classe(id, _donna())
	info.merge(Soglia.vesti(id, grado), true)
	_nuda = _vista == "volto" and _copre()
	_vesti()
	_fai_info()
	_fai_come()
	if soglia != null:                                        # la classe si presenta col suo colpo
		get_tree().create_timer(0.45).timeout.connect(func() -> void:
			if is_instance_valid(self) and String(info.cls) == id and scheda == "classe":
				_colpo())


func _cambia_sesso(s: String) -> void:
	if s == String(info.sx):
		return
	info.sx = s
	var base := Aspetto.di_classe(String(info.cls), _donna())
	if toccato:
		var a := _asp()
		if not Aspetto.capelli_per(_donna()).any(func(c: Dictionary) -> bool: return String(c.id) == String(a.get("cap", ""))):
			a["cap"] = base.cap
		a["bar"] = 0
	else:
		info["asp"] = base
	_vesti()
	_fai_come()
	if scheda in ASPETTO:
		_riempi()
	else:
		_fai_info()


func _a_caso() -> void:
	info["asp"] = Aspetto.a_caso(_donna(), _dado)
	_tocca()
	if scheda in ASPETTO:
		var giu := _dentro.scroll_vertical
		_riempi()
		_dentro.set_deferred("scroll_vertical", giu)


## La figura come va mostrata: senza copricapo (nasconde i capelli) e, mentre si lavora sul viso, senza maschera.
func _vesti() -> void:
	if soglia == null:
		return
	var f := info.duplicate(true)
	if not (esistente and _col_copricapo):
		f["h"] = null
	if _nuda and String(info.cls) == "negromante":
		f["w"] = null
	elif _nuda:
		f.merge(Soglia.vesti(String(info.cls), 2), true)
	soglia.modella(f)
	_da_applicare = false


## Nel primo piano niente deve coprire il viso: né la mezza maschera dell'Ombra di quarto grado né il bastone del Mistico.
func _copre() -> bool:
	return String(info.cls) == "negromante" or (String(info.cls) == "ombra" and grado >= 4)


func _scopri_viso(si: bool) -> void:
	var voluto := si and _copre()
	if voluto != _nuda:
		_nuda = voluto
		_vesti()


func _colpo() -> void:
	if _vista == "volto":
		_inquadra("figura")
	if soglia != null:
		soglia.gesto("attacco")


## "volto" (primo piano), "figura" (intera) o "spalle" (intera, di schiena).
func _inquadra(v: String) -> void:
	_vista = v
	for k in _viste:
		(_viste[k] as Button).set_pressed_no_signal(k == v)
		(_viste[k] as Button).queue_redraw()
	if soglia == null:
		return
	var nuca := v == "spalle" and scheda == "capelli"         # un taglio si giudica da dietro, ma da vicino
	_scopri_viso(v == "volto" or nuca)
	soglia.posa("volto" if v == "volto" or nuca else "figura", 0.9)
	if nuca:
		soglia.avvicina(-0.30)
	soglia.giro({"spalle": PI, "volto": GIRI.get(scheda, 0.0)}.get(v, 0.0))


# ------------------------------------------------------------------ colonna di destra
func _fai_info() -> void:
	for f in _info_v.get_children():
		_info_v.remove_child(f)
		f.queue_free()
	_info.visible = scheda in ["regno", "classe"]
	if not _info.visible:
		return
	var c := Stile.Cornice.new()
	c.accento = Color(Stile.regno(String(info.kd)) if scheda == "regno" else Stile.classe(String(info.cls)), 0.26)
	_info.add_theme_stylebox_override("panel", c)
	if scheda == "regno":
		_info_regno(_info_v)
	else:
		_info_classe(_info_v)


func _testata(v: VBoxContainer, emblema: String, colore: Color, sopra: String, nome: String, motto: String, ruolo := "", passo := 0) -> void:
	var r := Stile.riga(16)
	r.add_child(Emblemi.Vista.new(emblema, 86, colore))
	var t := Stile.colonna(-2)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if sopra != "":
		t.add_child(Stile.testo(sopra, 16, Stile.TESTO_2, false, 1))
	t.add_child(Stile.titolo(nome, 35))
	if ruolo != "" or passo > 0:
		var q := Stile.riga(10)
		var l := Stile.testo(ruolo, 16, colore.lerp(Color.WHITE, 0.45), false, 1)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q.add_child(l)
		if passo > 0:
			var d := Stile.testo("Difficoltà", 15, Stile.TESTO_3)
			d.autowrap_mode = TextServer.AUTOWRAP_OFF
			q.add_child(d)
			q.add_child(Passo.new(passo))
		t.add_child(q)
	r.add_child(t)
	v.add_child(r)
	if motto != "":
		var m := Stile.testo(motto, 19, Stile.LUNA)
		m.add_theme_font_override("font", Stile.titoli())
		v.add_child(m)
	v.add_child(Stile.Fregio.new(12))


func _info_regno(v: VBoxContainer) -> void:
	var id := String(info.kd)
	var k: Dictionary = Dati.KINGDOMS[id]
	var p: Dictionary = (_testi().get("regni", {}) as Dictionary).get(id, {})
	var nome := _regno_di(k)
	_testata(v, id, Stile.regno(id), nome[0], nome[1], String(p.get("motto", "")))
	v.add_child(Stile.testo(_o(String(p.get("testo", "")), String(k.get("desc", ""))), 17, Stile.TESTO))
	v.add_child(Stile.spazio(2))
	_dato(v, "Si comincia da", String(k.get("villageName", "")), Stile.regno(id, true))
	var qui := personaggi.filter(func(c: Dictionary) -> bool: return String(c.get("kd", "")) == id).map(func(c: Dictionary) -> String: return String(c.name))
	if not qui.is_empty():
		_dato(v, "Qui hai già", ", ".join(qui), Stile.TESTO)


static func _o(a: String, b: String) -> String:
	return a if a != "" else b


static func _primo_periodo(t: String) -> String:
	return t.get_slice(". ", 0).trim_suffix(".") + "."


static func _dato(v: VBoxContainer, nome: String, valore: String, colore: Color) -> void:
	var r := Stile.riga(8)
	var n := Stile.testo(nome, 16, Stile.TESTO_3)
	n.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.add_child(n)
	var x := Stile.testo(valore, 17, colore)
	x.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(x)
	v.add_child(r)


func _info_classe(v: VBoxContainer) -> void:
	var id := String(info.cls)
	var k: Dictionary = Dati.CLASSES[id]
	var p: Dictionary = (_testi().get("classi", {}) as Dictionary).get(id, {})
	_testata(v, id, Stile.classe(id), String(k.get("title", "")), String(k.get("name", id)), String(p.get("motto", "")), String(p.get("ruolo", "")), int(p.get("passo", 0)))
	v.add_child(Stile.testo(_o(String(p.get("testo", "")), String(k.get("desc", ""))), 16, Stile.TESTO))
	var come: Array = p.get("come", [])
	if not come.is_empty():
		v.add_child(Stile.spazio(1))
		var c := Stile.colonna(4)
		v.add_child(c)
		for i in range(come.size()):
			var r := Stile.riga(9)
			r.add_child(Punto.new(Stile.classe(id)))
			var t := Stile.testo(String(come[i]), 15, Stile.TESTO_2)
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			r.add_child(t)
			c.add_child(r)
	# le due Vie, una accanto all'altra
	v.add_child(Stile.spazio(1))
	_sezione(v, "Al livello 5, una Via")
	var h := Stile.riga(8)
	v.add_child(h)
	for via in k.get("vie", []):
		var w: Dictionary = Dati.VIE.get(via, {})
		var q := PanelContainer.new()
		q.theme_type_variation = "Riquadro"
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		q.size_flags_stretch_ratio = 1.0
		q.custom_minimum_size.x = 100
		var s := Stile.colonna(2)
		q.add_child(s)
		s.add_child(Stile.scritta(String(w.get("name", via)).trim_prefix("Via "), 19, Stile.ORO_CHIARO))
		s.add_child(Stile.testo(String(w.get("role", "")), 15, Stile.GIADA_CHIARA, false, 1))
		s.add_child(Stile.testo(_o(String((_testi().get("vie", {}) as Dictionary).get(via, "")), _primo_periodo(String(w.get("desc", "")))), 15, Stile.TESTO_2))
		h.add_child(q)


## Il puntino di un elenco.
class Punto:
	extends Control
	var colore := Color.WHITE

	func _init(c: Color) -> void:
		colore = c
		custom_minimum_size = Vector2(12, 20)
		size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Stile.d_riempi(get_canvas_item(), Stile.d_rombo(Vector2(6, 11), 5, 5), colore.lightened(0.35), colore)


## «Come sarai»: i cinque gradi da provare, un colpo da vedere, le inquadrature.
func _fai_come() -> void:
	for f in _come.get_children():
		_come.remove_child(f)
		f.queue_free()
	_gradi.clear()
	_viste.clear()
	var v := Stile.colonna(10)
	_come.add_child(v)
	if not esistente:
		var r := Stile.riga(8)
		r.add_child(Stile.titolo("Come sarai", 25))
		r.add_child(Stile.molla())
		_grado_nome = Stile.testo("", 16, Stile.TESTO_2)
		_grado_nome.autowrap_mode = TextServer.AUTOWRAP_OFF
		_grado_nome.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(_grado_nome)
		v.add_child(r)
		var h := Stile.riga(6)
		v.add_child(h)
		var g := ButtonGroup.new()
		for i in range(5):
			var pezzo = Soglia.vesti(String(info.cls), i).get("b")
			var b := Grado.new(String(pezzo) if pezzo != null else "", _donna())
			b.button_group = g
			b.button_pressed = i == grado
			b.set_meta("nome", "grado%d" % i)
			b.pressed.connect(_cambia_grado.bind(i))
			b.mouse_entered.connect(func() -> void: _grado_nome.text = _nome_grado(i))
			b.mouse_exited.connect(func() -> void: _grado_nome.text = _nome_grado(grado))
			h.add_child(b)
			_gradi.append(b)
		_grado_nome.text = _nome_grado(grado)
		_ritrai_gradi()
	var q := Stile.riga(6)
	v.add_child(q)
	var colpo := Emblemi.Tasto.new("colpo", "", "Vedi un colpo", "Piccolo")
	colpo.set_meta("nome", "colpo")
	colpo.pressed.connect(_colpo)
	q.add_child(colpo)
	q.add_child(Stile.molla())
	var gv := ButtonGroup.new()
	for x in [["volto", "volto", "Primo piano"], ["figura", "donna" if _donna() else "uomo", "Figura intera"], ["spalle", "gira", "Di spalle: così ti vedrai giocando"]]:
		var b := Emblemi.Tasto.new(x[1], x[2], "", "Voce", "ui_scelta")
		b.toggle_mode = true
		b.button_group = gv
		b.button_pressed = x[0] == _vista
		b.custom_minimum_size = Vector2(50, 42)
		b.set_meta("nome", x[0])
		b.pressed.connect(_inquadra.bind(x[0]))
		q.add_child(b)
		_viste[x[0]] = b
	if esistente and info.get("h") != null:
		v.add_child(Stile.segmenti(["Senza copricapo", "Col copricapo"], 1 if _col_copricapo else 0, func(i: int) -> void:
			_col_copricapo = i == 1
			_vesti()))


## I busti dei cinque gradi: di nuovo quando cambiano classe, corpo, regno o pelle.
func _ritrai_gradi() -> void:
	if soglia == null or _gradi.is_empty():
		return
	_ritratti.svuota("busto")
	for i in range(_gradi.size()):
		var veste := info.duplicate()
		veste.merge(Soglia.vesti(String(info.cls), i), true)
		var b: Grado = _gradi[i]
		_ritratti.chiedi(veste, _asp(), "busto", _consegna.bind(weakref(b)))


func _nome_grado(i: int) -> String:
	var b = Soglia.vesti(String(info.cls), i).get("b")
	if b == null:
		return "Senza armatura"
	var o: Dictionary = Dati.ITEMS.get(String(b), {})
	return "%s · livello %d" % [String(o.get("name", "")), int(o.get("lvl", 1))]


func _cambia_grado(i: int) -> void:
	if i == grado and _vista != "volto":
		return
	grado = i
	_nuda = false
	info.merge(Soglia.vesti(String(info.cls), i), true)
	_grado_nome.text = _nome_grado(i)
	_vesti()
	if _vista == "volto":                                     # un'armatura si guarda intera
		_inquadra("figura")


# ------------------------------------------------------------------ in basso: nome, a caso, crea
func _fai_barra() -> void:
	var c := Stile.colonna(8)
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.anchor_right = 1.0
	c.offset_left = BORDO + LINGUE + 6.0 + SIN + 12.0
	c.offset_right = -BORDO - DES - 12.0
	c.offset_top = -260.0
	c.offset_bottom = -BORDO + 2.0
	c.alignment = BoxContainer.ALIGNMENT_END
	add_child(c)
	# il fumetto sopra il campo: consigli ed errori
	var centro := Stile.riga(0)
	centro.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(centro)
	_fumetto = PanelContainer.new()
	_fumetto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fumetto.modulate.a = 0.0
	centro.add_child(_fumetto)
	_fumetto_t = Stile.testo("", 16, Stile.TESTO, true)
	_fumetto_t.custom_minimum_size.x = 440
	_fumetto.add_child(_fumetto_t)
	var p := PanelContainer.new()
	var s := Stile.Cornice.new(13)
	s.stelle = 0
	s.tacca = 7.0
	s.angoli = false
	p.add_theme_stylebox_override("panel", s)
	c.add_child(p)
	var r := Stile.riga(10)
	p.add_child(r)
	var caso := Emblemi.Tasto.new("dado", "Un aspetto a caso", "A caso", "", "ui_dado")
	caso.set_meta("nome", "caso")
	caso.custom_minimum_size.y = 52
	caso.pressed.connect(_a_caso)
	r.add_child(caso)
	if esistente:
		var chi := Stile.colonna(-3)
		chi.alignment = BoxContainer.ALIGNMENT_CENTER
		chi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chi.add_child(Stile.scritta(String(info.get("name", "")), 25, Stile.ORO_CHIARO, true))
		chi.add_child(Stile.testo("%s di livello %d" % [String(Dati.CLASSES.get(info.cls, {}).get("name", "")), int(info.get("lvl", 1))], 15, Stile.TESTO_2, true, 1))
		r.add_child(chi)
	else:
		_nome = LineEdit.new()
		_nome.max_length = 16
		_nome.placeholder_text = "Il tuo nome"
		_nome.alignment = HORIZONTAL_ALIGNMENT_CENTER
		_nome.context_menu_enabled = false
		_nome.keep_editing_on_text_submit = true
		_nome.custom_minimum_size = Vector2(150, 52)
		_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_nome.add_theme_font_override("font", Stile.titoli())
		_nome.add_theme_font_size_override("font_size", 24)
		var largo := Stile._copia(Stile.tema().get_stylebox("normal", "LineEdit") as Stile.Targa)
		largo.content_margin_left = 34
		largo.content_margin_right = 34
		_nome.add_theme_stylebox_override("normal", largo)
		_nome.text = String(info.get("nome", ""))
		_nome.text_changed.connect(func(_t: String) -> void: _guarda_nome())
		_nome.text_submitted.connect(func(_t: String) -> void: _fine())
		_nome.focus_entered.connect(_guarda_nome)
		_nome.focus_exited.connect(func() -> void:
			if not _fumetto_err:
				_dici("", false))
		_segno_nome = Control.new()
		_segno_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_segno_nome.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		_segno_nome.offset_left = -34
		_segno_nome.draw.connect(_disegna_segno)
		_nome.add_child(_segno_nome)
		r.add_child(_nome)
	var b := Stile.pulsante("Salva" if esistente else "Crea", "Grande", _fine)
	b.custom_minimum_size = Vector2(172, 52)
	b.set_meta("nome", "salva" if esistente else "crea")
	r.add_child(b)


## Le regole del nome, le stesse del server (NAME_RE in server/index.js). "" = va bene.
static func controlla_nome(t: String) -> String:
	if t.is_empty():
		return "Manca il nome."
	if t.contains(" "):
		return "Niente spazi: un nome solo."
	if RegEx.create_from_string("^[A-Za-zÀ-ÖØ-öø-ÿ0-9_]+$").search(t) == null:
		return "Solo lettere (anche accentate), numeri e _"
	if RegEx.create_from_string("^[A-Za-zÀ-ÖØ-öø-ÿ]").search(t) == null:
		return "Deve cominciare con una lettera."
	if t.length() < 3:
		return "Ancora un po': servono almeno 3 caratteri."
	return ""


func _guarda_nome() -> void:
	var t := _nome.text
	var e := controlla_nome(t)
	_segno_nome.queue_redraw()
	if t.is_empty():
		_dici(_o(String((_testi().get("schede", {}) as Dictionary).get("nome", "")), "Da 3 a 16 caratteri, senza spazi."), false)
	elif t == _rifiutato:
		_dici(_perche, true)
	else:
		_dici(e, e != "" and not e.begins_with("Ancora"))         # finché si sta scrivendo, «troppo corto» non è un errore


func _disegna_segno() -> void:
	if _nome.text.is_empty():
		return
	var c := Vector2(15, _segno_nome.size.y * 0.5)
	if controlla_nome(_nome.text) == "" and _nome.text != _rifiutato:
		_segno_nome.draw_polyline(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(-2, 6), c + Vector2(8, -7)]), Stile.GIADA_CHIARA, 2.6, true)
	else:
		_segno_nome.draw_line(c + Vector2(0, -8), c + Vector2(0, 2), Stile.BRACE, 2.6, true)
		_segno_nome.draw_circle(c + Vector2(0, 7), 1.8, Stile.BRACE, true, -1.0, true)


## Il fumetto sopra la barra: un consiglio o un errore; "" lo fa sparire (il posto resta, così nulla si sposta).
func _dici(cosa: String, errore: bool) -> void:
	_fumetto_err = errore and cosa != ""
	if cosa != "":
		_fumetto_t.text = cosa
		_fumetto_t.add_theme_color_override("font_color", Stile.BRACE.lerp(Color.WHITE, 0.45) if errore else Stile.TESTO)
		var f := Stile.Riquadro.new(11)
		f.fondo = Color(0.24, 0.05, 0.08, 0.93) if errore else Color(Stile.NOTTE, 0.92)
		f.filo = Color(Stile.BRACE, 0.7) if errore else Color(Stile.ORO, 0.5)
		_fumetto.add_theme_stylebox_override("panel", f)
	_fumetto.modulate.a = 1.0 if cosa != "" else 0.0


## Il consiglio d'apertura se ne va da sé, o appena si muove la figura.
func _togli_trucco() -> void:
	_consiglio = _svanisce(_consiglio)


func _togli_saluto() -> void:
	if _saluto != null:
		_saluto = _svanisce(_saluto)
		_fai_consiglio(0.5)


func _svanisce(c: Control) -> Control:
	if c != null and is_instance_valid(c):
		var t := c.create_tween()
		t.tween_property(c, "modulate:a", 0.0, 0.5)
		t.tween_callback(c.queue_free)
	return null


func avviso(testo: String, errore := true) -> void:
	_dici(testo, errore)
	if testo != "" and errore:
		Suoni.suona("ui_nega")
		if _nome != null and testo.to_lower().contains("nome"):
			_rifiutato = _nome.text
			_nome.grab_focus()
			_nome.select_all()
			_segno_nome.queue_redraw()
			_perche = testo + (": provane un altro." if testo.ends_with("in uso") else "")
			_dici(_perche, true)


func _fine() -> void:
	if esistente:
		salvata.emit(int(info.id), String(info.sx), _asp().duplicate(true))
		return
	var n := _nome.text.strip_edges()
	var e := controlla_nome(n)
	if e != "":
		_nome.grab_focus()
		_dici(e, true)
		Suoni.suona("ui_nega")
		return
	pronta.emit({"name": n, "cls": String(info.cls), "kd": String(info.kd), "sex": String(info.sx), "asp": _asp().duplicate(true)})


func esci() -> void:
	abbandona.emit()


## Una fascia in alto, fra i due pannelli.
func _in_alto() -> CenterContainer:
	var c := CenterContainer.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.anchor_right = 1.0
	c.offset_left = BORDO + LINGUE + 6.0 + SIN + 12.0
	c.offset_right = -BORDO - DES - 12.0
	c.offset_top = BORDO
	add_child(c)
	return c


## Come si gira la figura: in alto (sopra la barra del nome le copriva i piedi), per pochi secondi.
func _fai_consiglio(dopo: float) -> void:
	_consiglio = _in_alto()
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fascia := Stile.Cartiglio.new(56, 5)
	fascia.sfuma = 0.2
	p.add_theme_stylebox_override("panel", fascia)
	var t := Stile.testo(TRUCCO, 16, Stile.TESTO, true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(t)
	_consiglio.add_child(p)
	Stile.appari(_consiglio, Vector2.ZERO, 0.6, dopo)
	get_tree().create_timer(dopo + 7.0).timeout.connect(_togli_trucco)


## Il benvenuto di chi non ha ancora nessuno: qualche secondo, o finché non si cambia scheda.
func _fai_saluto() -> void:
	var c := _in_alto()
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fascia := Stile.Cartiglio.new(70, 10)
	fascia.sfuma = 0.2                            # il testo è largo: svaniscono soltanto i margini
	p.add_theme_stylebox_override("panel", fascia)
	c.add_child(p)
	var v := Stile.colonna(0)
	p.add_child(v)
	v.add_child(Stile.titolo("Una storia nuova", 34, true))
	var t := Stile.testo("Scegli chi sarai. Regno, classe e nome restano per sempre, l'aspetto si cambia quando vuoi.", 16, Stile.TESTO, true)
	t.custom_minimum_size.x = 420
	v.add_child(t)
	_saluto = c
	Stile.appari(c, Vector2.ZERO, 0.8, 0.5)
	get_tree().create_timer(8.0).timeout.connect(_togli_saluto)


# ------------------------------------------------------------------ ogni fotogramma, tastiera, mouse
func _process(dt: float) -> void:
	if _da_applicare:
		_da_applicare = false
		if soglia != null:
			soglia.aspetto(info)
	if _da_ritrarre >= 0.0:
		_da_ritrarre -= dt
		if _da_ritrarre < 0.0:
			_ritrai()


## Tasti che valgono fuori dai campi (li passa accesso.gd). Vero se il tasto è servito.
func tasto(t: int) -> bool:
	if t != KEY_PAGEUP and t != KEY_PAGEDOWN:
		return false
	var l := _lingue.keys()
	Suoni.suona("ui_scelta")
	apri(l[posmod(l.find(scheda) + (1 if t == KEY_PAGEDOWN else -1), l.size())])
	return true


func sulla_scena(ev: InputEvent) -> void:
	if soglia == null:
		return
	if ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT:
				_trascina = ev.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if ev.pressed:
					soglia.avvicina(0.16)
			MOUSE_BUTTON_WHEEL_DOWN:
				if ev.pressed:
					soglia.avvicina(-0.16)
	elif ev is InputEventMouseMotion and _trascina:
		if ev.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT) == 0:
			_trascina = false
			return
		soglia.gira(ev.relative.x * 0.0085)
		_togli_trucco()
