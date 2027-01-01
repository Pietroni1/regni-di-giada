class_name Accesso
extends CanvasLayer
## Le schermate prima del gioco, sopra la scena della soglia (soglia.gd): la porta (accesso, registrazione, partita sul
## proprio computer), la scelta del personaggio e, in creazione.gd, la creazione e il cambio d'aspetto. Qui col server non
## si parla: si emettono i segnali, `principale.gd` fa il resto e richiama `scelta`, `avviso`, `in_attesa`, `chiudi`.
## Colori, cornici, pulsanti e campi sono di Stile, gli emblemi di Emblemi.
##
## Per le prove: `schermata` dice che cosa c'è a schermo, `apri_scheda(nome)` apre una parte (vedi lì) e i pulsanti
## principali hanno il metadato `nome`: entra, registra, gioca, nuovo, aspetto, elimina, crea, salva, indietro, caso.

signal accedi(server: String, utente: String, password: String, registra: bool)
signal solo                                       # partita sul proprio computer
signal gioca(id: int)
signal crea(dati: Dictionary)                     # {name, cls, kd, sex, asp}
signal cambia_aspetto(id: int, sex: String, asp: Dictionary)
signal elimina(id: int)
signal indietro                                   # si torna alla porta: chi ascolta chiude il collegamento

const COLONNA := 420.0                            # la colonna della porta…
const MARGINE := 56.0                             # …e quanto dista dal bordo
const ANELLO := 148.0                             # l'emblema sopra il titolo
const ELENCO := 446.0                             # larghezza del pannello dei personaggi: ci sta «Santuario delle Cento Campanelle»
const ANNULLA_DOPO := 4.0                         # secondi d'attesa prima di offrire «Annulla»

var soglia: Soglia = null                         # può mancare (prove automatiche): le schermate funzionano lo stesso
var schermata := ""                               # "porta" | "scelta" | "creazione" | "" (chiuso)
var personaggi: Array = []

var _radice: Control
var _scena: Control                               # raccoglie il mouse che non sta sopra un pannello
var _corpo: Control                               # la schermata di adesso
var _sopra: Control                               # finestrelle (impostazioni, conferme)
var _attesa: Control = null
var _attesa_testo: Label
var _attesa_annulla: Button
var _attesa_da := 0.0
var _fuoco_prima: Control = null                  # dove stava la tastiera prima dell'attesa o di una finestrella
var _fermi: Array = []                            # i comandi sotto una finestrella: finché è aperta la tastiera non ci arriva
var _svanisce: Tween

# porta
var _modo := ""                                   # "inizio" (solitaria o rete) | "entra" | "registra"
var _in_rete := false                             # l'ultima volta si è entrati in un server
var _utente := ""
var _pass := ""
var _server_aperto := false
var _modulo: PanelContainer
var _errore: Stile.Messaggio
var _c_utente: Stile.Campo = null
var _c_pass: Stile.Campo = null
var _c_server: Stile.Campo = null

# scelta
var _max := 4
var _i := 0
var _schede: Array[Stile.Carta] = []
var _targa: VBoxContainer = null
var _nomi: Array[Control] = []
var _sotto := -1                                  # figura sotto il puntatore
var _appena_nato := ""                            # nome del personaggio appena creato: alla scelta saluta con un gesto

# creazione
var _creazione: Creazione = null
var _bozza := {}                                  # la creazione lasciata a metà (cambio di schermata, collegamento caduto)
var _primo := false                               # account senza personaggi


func _ready() -> void:
	layer = 5
	_radice = _pieno(Control.new())
	_radice.theme = Stile.tema()
	add_child(_radice)
	_scena = _pieno(Control.new())
	_scena.mouse_filter = Control.MOUSE_FILTER_STOP
	_scena.gui_input.connect(_sulla_scena)
	_scena.mouse_exited.connect(func() -> void: _sotto = -1)
	_radice.add_child(_scena)
	_corpo = _pieno(Control.new())
	_radice.add_child(_corpo)
	_sopra = _pieno(Control.new())
	_radice.add_child(_sopra)
	_utente = Impostazioni.utente


static func _pieno(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func _svuota(c: Node) -> void:
	for f in c.get_children():
		c.remove_child(f)
		f.queue_free()


## Prepara lo schermo per una schermata.
func _apri(nome: String) -> void:
	if _svanisce != null:
		_svanisce.kill()
		_svanisce = null
	if _creazione != null and not _creazione.esistente:
		_bozza = _creazione.bozza()
	_creazione = null
	_targa = null
	_schede.clear()
	_nomi.clear()
	_sotto = -1
	_chiudi_finestra()
	_svuota(_corpo)
	_radice.modulate.a = 1.0
	_scena.mouse_default_cursor_shape = Control.CURSOR_ARROW
	schermata = nome
	visible = true


## Toglie i pannelli (si sta entrando nel mondo).
func chiudi() -> void:
	in_attesa(false)
	_chiudi_finestra()
	schermata = ""
	if not visible or not is_inside_tree():
		visible = false
		return
	if _svanisce != null:
		return
	get_viewport().gui_release_focus()
	_svanisce = create_tween()
	_svanisce.tween_property(_radice, "modulate:a", 0.0, 0.45)
	_svanisce.tween_callback(func() -> void:
		visible = false
		_svanisce = null
		_creazione = null
		_targa = null
		_nomi.clear()
		_schede.clear()
		Ritratti.dimentica()
		_svuota(_corpo))


# ------------------------------------------------------------------ la porta
func porta() -> void:
	var ritorno := schermata == "scelta" or schermata == "creazione"
	_apri("porta")
	if _modo == "" or _modo == "registra" or ritorno:
		_modo = "inizio" if Solo.disponibile() and not _in_rete else "entra"
	if soglia != null:
		soglia.togli_modella()
		soglia.posa("porta")
		soglia.margini(0.30, 0.0)
	_fai_porta(true)


func _fai_porta(entrata := false) -> void:
	_svuota(_corpo)
	_c_utente = null
	_c_pass = null
	_c_server = null
	var velo := Stile.Velatura.new("sinistra", Color(0.020, 0.011, 0.009, 0.94), 0.26)
	velo.anchor_bottom = 1.0
	velo.offset_right = 860.0
	_corpo.add_child(velo)
	var col := Stile.colonna(0)
	col.anchor_bottom = 1.0
	col.offset_left = MARGINE
	col.offset_right = MARGINE + COLONNA
	col.offset_top = 18.0
	col.offset_bottom = -18.0
	_corpo.add_child(col)
	var testata := Stile.colonna(0)
	var anello := Emblemi.anello(ANELLO)
	testata.add_child(anello)
	testata.add_child(Stile.spazio(2))
	testata.add_child(Stile.titolo("Regni di Giada", 67, true))
	var motto := Impostazioni.motto if Impostazioni.motto != "" else String((Dati.gioco.get("PRESENTAZIONI", {}) as Dictionary).get("motto", ""))          # dopo il finale non è più lo stesso
	if motto != "":
		var m := Stile.scritta(motto, 20, Stile.LUNA, true)
		m.add_theme_constant_override("outline_size", 5)
		m.add_theme_color_override("font_outline_color", Color(0.020, 0.011, 0.009, 0.8))
		testata.add_child(m)
	_modulo = PanelContainer.new()
	var corpo := Stile.colonna(11)
	_modulo.add_child(corpo)
	_errore = Stile.Messaggio.new()
	corpo.add_child(_errore)
	match _modo:
		"inizio":
			_modulo_inizio(corpo)
		_:
			_modulo_accesso(corpo)
	col.add_child(Stile.molla(1.0))
	col.add_child(testata)
	col.add_child(Stile.spazio(20))
	col.add_child(_modulo)
	col.add_child(Stile.molla(1.0))
	var piede := Stile.riga(6)
	col.add_child(piede)
	piede.add_child(_servizio("ingranaggio", "Impostazioni", _apri_impostazioni))
	piede.add_child(Stile.molla())
	if not OS.has_feature("web"):
		piede.add_child(_servizio("esci", "Esci dal gioco", func() -> void: get_tree().quit()))
	# un modulo alto (registrazione, server aperto, errori) toglie posto all'emblema, non esce dallo schermo
	var stringi := func() -> void:
		var resta := _radice.size.y - 36.0 - (col.get_combined_minimum_size().y - anello.custom_minimum_size.y)
		var m := clampf(resta, 0.0, ANELLO)
		anello.custom_minimum_size = Vector2(m, m) if m > 56.0 else Vector2.ZERO
	col.minimum_size_changed.connect(stringi, CONNECT_DEFERRED)
	col.resized.connect(stringi, CONNECT_DEFERRED)
	if entrata:
		Stile.appari(testata, Vector2.ZERO, 0.7)
		Stile.appari(_modulo, Vector2.ZERO, 0.6, 0.25)


## Un comando secondario in fondo a una schermata: emblema e testo, senza cornice.
static func _servizio(emblema: String, testo: String, su: Callable, suono := "ui_scelta") -> Button:
	var b := Emblemi.Tasto.new(emblema, "", testo, "Testo", suono)
	b.pressed.connect(su)
	return b


## Partita sul proprio computer (se accanto al gioco c'è il server interno) oppure in rete.
func _modulo_inizio(v: VBoxContainer) -> void:
	var b := Stile.pulsante("Gioca", "Grande", func() -> void: solo.emit())
	b.custom_minimum_size.y = 68
	b.set_meta("nome", "gioca")
	v.add_child(b)
	v.add_child(Stile.testo("Sul tuo computer, senza Internet e senza account.", 16, Stile.TESTO_2, true))
	v.add_child(Stile.Fregio.new(18))
	var r := Stile.pulsante("Gioca in rete con gli amici", "", _cambia_modo.bind("entra"))
	r.set_meta("nome", "rete")
	r.custom_minimum_size.y = 48
	v.add_child(r)
	v.add_child(Stile.testo("Sul computer di chi ospita, col tuo account.", 16, Stile.TESTO_2, true))
	Stile.fuoco(b)


func _modulo_accesso(v: VBoxContainer) -> void:
	var nuovo := _modo == "registra"
	if nuovo:
		v.add_child(Stile.titolo("Un account nuovo", 27, true))
	elif Solo.disponibile():
		v.add_child(Stile.titolo("In rete con gli amici", 27, true))
	_c_utente = Stile.Campo.new("Account", false, "", "3-20 caratteri: lettere, numeri e _" if nuovo else "")
	_c_utente.riga.max_length = 20
	_c_utente.riga.text = _utente
	v.add_child(_c_utente)
	_c_pass = Stile.Campo.new("Password", true, "", "Almeno 4 caratteri. Non usarne una che usi già altrove." if nuovo else "")
	_c_pass.riga.max_length = 64
	_c_pass.riga.text = _pass
	v.add_child(_c_pass)
	_c_utente.invio.connect(func() -> void:
		if _c_pass.valore().is_empty():
			_c_pass.riga.grab_focus()
		else:
			_invia())
	_c_pass.invio.connect(_invia)
	v.add_child(Stile.spazio(1))
	var b := Stile.pulsante("Crea l'account" if nuovo else "Entra", "Grande", _invia)
	b.custom_minimum_size.y = 60
	b.set_meta("nome", "registra" if nuovo else "entra")
	v.add_child(b)
	var r := Stile.riga(0)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(r)
	r.add_child(_una_riga("Hai già un account?" if nuovo else "È la prima volta?", 16, Stile.TESTO_2))
	var c := Stile.pulsante("Entra" if nuovo else "Crea un account", "Testo", _cambia_modo.bind("entra" if nuovo else "registra"))
	c.add_theme_color_override("font_color", Stile.ORO_CHIARO)
	c.set_meta("nome", "accesso" if nuovo else "registra")
	r.add_child(c)
	if not OS.has_feature("web"):
		v.add_child(Stile.Fregio.new(10))
		_riga_server(v)
	if Solo.disponibile():
		var t := Stile.pulsante("Torna alla partita sul tuo computer", "Testo", _cambia_modo.bind("inizio"), "ui_indietro")
		t.set_meta("nome", "indietro")
		v.add_child(t)
	Stile.fuoco((_c_utente if _utente.is_empty() else _c_pass).riga)


## Il server sta su una riga sola; «cambia» apre il campo.
func _riga_server(v: VBoxContainer) -> void:
	if _server_aperto:
		_c_server = Stile.Campo.new("Server", false, "localhost:3000", "Chi ospita la partita scrive localhost:3000, gli altri l'indirizzo che dà chi ospita.")
		_c_server.riga.text = Impostazioni.server
		_c_server.invio.connect(_invia)
		_c_server.riga.text_changed.connect(func(t: String) -> void: Impostazioni.server = t.strip_edges())
		v.add_child(_c_server)
		return
	var r := Stile.riga(0)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(r)
	r.add_child(_una_riga("Server:", 16, Stile.TESTO_3))
	var dove := Impostazioni.server if Impostazioni.server.length() <= 30 else Impostazioni.server.left(29) + "…"
	r.add_child(Stile.spazio(0, 7))
	r.add_child(_una_riga((dove if dove != "" else "nessuno") + "  ·", 16, Stile.TESTO_2))
	var b := Stile.pulsante("cambia", "Testo", func() -> void:
		_apri_server())
	b.add_theme_font_size_override("font_size", 18)
	b.set_meta("nome", "server")
	r.add_child(b)


static func _una_riga(t: String, misura: int, colore: Color) -> Label:
	var l := Stile.testo(t, misura, colore)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _apri_server() -> void:
	_ricorda()
	_server_aperto = true
	_fai_porta()
	if _c_server != null:
		Stile.fuoco(_c_server.riga)
		_c_server.riga.select_all.call_deferred()


func _cambia_modo(nuovo: String) -> void:
	_ricorda()
	_modo = nuovo
	if nuovo == "registra" and _utente == Impostazioni.utente:
		_utente = ""                                  # quello dell'ultima volta esiste già: se ne sceglie un altro
		_pass = ""
	elif nuovo == "entra" and _utente == "":
		_utente = Impostazioni.utente
	_fai_porta()


func _ricorda() -> void:
	if _c_utente != null:
		_utente = _c_utente.valore().strip_edges()
		_pass = _c_pass.valore()


## Controlla i campi (quello che manca si dice subito, senza chiederlo al server) e chiede di entrare.
func _invia() -> void:
	_ricorda()
	_avviso_porta("", true)
	var nuovo := _modo == "registra"
	var manca: Stile.Campo = null
	if _c_server != null and _c_server.valore().strip_edges().is_empty():
		_c_server.errore("Manca l'indirizzo del server.")
		manca = _c_server
	if _pass.is_empty() or (nuovo and _pass.length() < 4):
		_c_pass.errore("Scrivi la password." if _pass.is_empty() else "Troppo corta: servono almeno 4 caratteri.")
		manca = _c_pass
	if _utente.is_empty():
		_c_utente.errore("Scegli un nome per l'account." if nuovo else "Scrivi il nome del tuo account.")
		manca = _c_utente
	elif nuovo and RegEx.create_from_string("^[A-Za-z0-9_]{3,20}$").search(_utente) == null:
		_c_utente.errore("Troppo corto: servono almeno 3 caratteri." if _utente.length() < 3 else "Solo lettere senza accenti, numeri e _")
		manca = _c_utente
	if manca != null:
		manca.riga.grab_focus()
		Suoni.suona("ui_nega")
		return
	_in_rete = true
	accedi.emit(Impostazioni.server if Impostazioni.server != "" else "localhost:3000", _utente, _pass, nuovo)


## Gli errori del server vanno accanto a ciò che riguardano; gli altri in testa al riquadro.
func _avviso_porta(testo: String, errore: bool) -> void:
	for c in [_c_utente, _c_pass, _c_server]:
		if c != null:
			c.errore("")
	_errore.metti("")
	if testo == "":
		return
	if errore:
		Suoni.suona("ui_nega")
	var t := testo.to_lower()
	if _c_pass != null and t.contains("password") and not t.begins_with("collegamento"):
		_c_pass.errore(testo + (". Se è la prima volta, crea un account." if t.ends_with("errati") else ""))
		Stile.fuoco(_c_pass.riga)
		_c_pass.riga.select_all.call_deferred()
	elif _c_utente != null and t.contains("account") and not t.begins_with("collegamento"):
		_c_utente.errore(testo + (": scegline un altro, o se è tuo entra." if t.ends_with("esiste già") else ""))
		Stile.fuoco(_c_utente.riga)
		_c_utente.riga.select_all.call_deferred()
	else:
		if t.contains("non risponde") and _modo != "inizio" and not _server_aperto and not OS.has_feature("web"):
			_apri_server()                    # l'indirizzo è la prima cosa da ricontrollare: lo si mostra
		_errore.metti(testo, errore)


# ------------------------------------------------------------------ la scelta
## `lista` = voci del messaggio `chars`; `scelto_id` quello da mettere avanti (0 = il primo).
func scelta(lista: Array, quanti_max := 4, scelto_id := 0) -> void:
	personaggi = lista
	_max = quanti_max
	if lista.is_empty():
		_primo = true
		creazione({})
		return
	_primo = false
	var gia := schermata == "scelta"
	_apri("scelta")
	_i = 0
	var nato := false
	for k in range(lista.size()):
		if int(lista[k].get("id", 0)) == scelto_id and not nato:
			_i = k
		if _appena_nato != "" and String(lista[k].get("name", "")) == _appena_nato:
			_i = k
			nato = true
	if soglia != null:
		soglia.togli_modella()
		soglia.schiera(lista, _i)
		soglia.posa("schiera", 0.0 if gia else 1.8)
		soglia.margini(0.295, 0.0)
	_fai_scelta(not gia)
	_appena_nato = ""
	if nato:
		_bozza = {}              # (se il server è caduto prima di farlo nascere, la bozza serve ancora)
		if soglia != null:
			get_tree().create_timer(1.6).timeout.connect(func() -> void:
				if schermata == "scelta" and soglia != null and is_instance_valid(soglia):
					soglia.gesto("saluto"))


func _fai_scelta(entrata: bool) -> void:
	var velo := Stile.Velatura.new("sinistra", Color(0.020, 0.011, 0.009, 0.80), 0.25)
	velo.anchor_bottom = 1.0
	velo.offset_right = 640.0
	_corpo.add_child(velo)
	var giu := Stile.Velatura.new("basso", Color(0.020, 0.011, 0.009, 0.62), 0.10)
	giu.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	giu.offset_top = -250.0
	_corpo.add_child(giu)
	# in alto a sinistra il segno del gioco
	var marca := Stile.riga(12)
	marca.position = Vector2(30, 22)
	marca.add_child(Emblemi.anello(62))
	marca.add_child(Stile.titolo("Regni di Giada", 35))
	_corpo.add_child(marca)
	# l'elenco, a metà altezza
	var colonna := Stile.colonna(0)
	colonna.anchor_bottom = 1.0
	colonna.offset_left = 24.0
	colonna.offset_right = 24.0 + ELENCO
	colonna.offset_top = 92.0
	colonna.offset_bottom = -64.0
	colonna.alignment = BoxContainer.ALIGNMENT_CENTER
	_corpo.add_child(colonna)
	var p := PanelContainer.new()
	colonna.add_child(p)
	var v := Stile.colonna(10)
	p.add_child(v)
	var capo := Stile.riga(8)
	capo.add_child(Stile.titolo("I tuoi personaggi", 29))
	capo.add_child(Stile.molla())
	capo.add_child(_una_riga("%d di %d" % [personaggi.size(), _max], 16, Stile.TESTO_2))
	v.add_child(capo)
	var elenco := Stile.Scorri.new(8)
	v.add_child(elenco)
	var gruppo := ButtonGroup.new()
	for k in range(personaggi.size()):
		var c := _scheda(personaggi[k])
		c.button_group = gruppo
		c.button_pressed = k == _i
		c.pressed.connect(_scegli.bind(k))
		c.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.double_click and ev.button_index == MOUSE_BUTTON_LEFT:
				_entra())
		elenco.dentro.add_child(c)
		_schede.append(c)
	if personaggi.size() < _max:
		var n := Stile.Carta.new(66, Stile.GIADA, true)
		n.dentro.alignment = BoxContainer.ALIGNMENT_CENTER
		n.dentro.add_child(Emblemi.Vista.new("piu", 24))
		n.dentro.add_child(Stile.scritta("Nuovo personaggio", 22, Stile.ORO_CHIARO))
		n.set_meta("nome", "nuovo")
		n.pressed.connect(func() -> void: creazione({}))
		elenco.dentro.add_child(n)
	else:
		v.add_child(Stile.testo("Per un personaggio nuovo eliminane uno.", 15, Stile.TESTO_3, true))
	var sotto := Stile.riga(10)
	v.add_child(sotto)
	var a := Stile.pulsante("Cambia aspetto", "", func() -> void: creazione(personaggi[_i]))
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.size_flags_stretch_ratio = 1.5
	a.set_meta("nome", "aspetto")
	sotto.add_child(a)
	var e := Stile.pulsante("Elimina", "", _chiedi_elimina)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.set_meta("nome", "elimina")
	sotto.add_child(e)
	elenco.entro(p, _radice.size.y - 92.0 - 64.0)
	p.minimum_size_changed.connect(func() -> void: elenco.entro(p, _radice.size.y - 92.0 - 64.0), CONNECT_DEFERRED)
	var piede := _piede()
	var via := _servizio("indietro", "Torna all'inizio" if Solo.disponibile() and not _in_rete else "Cambia account", _lascia_account, "ui_indietro")
	via.set_meta("nome", "indietro")
	piede.add_child(via)
	piede.add_child(_servizio("ingranaggio", "Impostazioni", _apri_impostazioni))
	_fai_targa()
	if entrata:
		Stile.appari(p, Vector2.ZERO, 0.5, 0.2)
		Stile.appari(marca, Vector2.ZERO, 0.5)


## La fila dei comandi secondari in basso a sinistra.
func _piede() -> HBoxContainer:
	var r := Stile.riga(10)
	r.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	r.offset_left = 24.0
	r.offset_top = -58.0
	r.offset_bottom = -16.0
	_corpo.add_child(r)
	return r


## Un personaggio nell'elenco: emblema della classe, nome, classe e regno, dove si trova, da quanto non lo si gioca.
func _scheda(v: Dictionary) -> Stile.Carta:
	var kd := String(v.get("kd", ""))
	var cls := String(v.get("cls", ""))
	var c := Stile.Carta.new(114, Stile.regno(kd))
	c.dentro.add_child(Emblemi.Vista.new(cls, 72, Stile.classe(cls)))
	var t := Stile.colonna(-2)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.dentro.add_child(t)
	var nome := Stile.scritta(String(v.get("name", "")), 25, Stile.ORO_CHIARO)
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_child(nome)
	var r := Stile.riga(0)
	r.add_child(_una_riga(String(Dati.CLASSES.get(cls, {}).get("name", cls)) + "  ·  ", 16, Stile.TESTO))
	r.add_child(_una_riga(String(Dati.KINGDOMS.get(kd, {}).get("short", kd)), 16, Stile.regno(kd, true)))
	t.add_child(r)
	t.add_child(Stile.testo(String(v.get("zona", "")), 15, Stile.TESTO_2, false, 1))
	var quando := da_quando(float(v.get("ult", 0.0)))
	if quando == "" and int(v.get("lvl", 1)) <= 1:
		quando = "mai giocato"
	if quando != "":             # (di un personaggio di prima che lo si segnasse non lo si sa)
		t.add_child(Stile.testo(quando, 15, Stile.TESTO_3, false, 1))
	var l := Stile.colonna(-6)
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	l.custom_minimum_size.x = 46
	l.add_child(Stile.testo("livello", 15, Stile.TESTO_3, true, 0))
	l.add_child(Stile.scritta(str(int(v.get("lvl", 1))), 36, Stile.ORO_CHIARO, true))
	(l.get_child(0) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	c.dentro.add_child(l)
	return c


## Quanto tempo fa si è giocato (millisecondi dell'orologio), in parole.
static func da_quando(ms: float) -> String:
	if ms <= 0.0:
		return ""
	var s := Time.get_unix_time_from_system() - ms / 1000.0
	if s < 3600.0:
		return "giocato poco fa"
	if s < 86400.0:
		var ore := int(s / 3600.0)
		return "giocato un'ora fa" if ore == 1 else "giocato %d ore fa" % ore
	var giorni := int(s / 86400.0)
	if giorni == 1:
		return "giocato ieri"
	if giorni < 31:
		return "giocato %d giorni fa" % giorni
	if giorni < 366:
		var mesi := int(giorni / 30.4)
		return "giocato un mese fa" if mesi <= 1 else "giocato %d mesi fa" % mesi
	return "ti aspetta da molto tempo"


## Il nome e «Entra nel mondo» sotto la figura scelta, i nomi sopra le altre.
func _fai_targa() -> void:
	for n in _nomi:
		n.queue_free()
	_nomi.clear()
	for k in range(personaggi.size()):
		var v: Dictionary = personaggi[k]
		var c := PanelContainer.new()             # la luna dietro è chiarissima: i nomi vogliono un fondo loro
		c.add_theme_stylebox_override("panel", Stile.Cartiglio.new(46, 3))
		_colora_nome(c, false)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.custom_minimum_size.x = 190
		var q := Stile.colonna(-4)
		q.add_child(Stile.scritta(String(v.get("name", "")), 23, Stile.ORO_CHIARO, true))
		var l := _una_riga("livello %d" % int(v.get("lvl", 1)), 16, Stile.TESTO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		q.add_child(l)
		c.add_child(q)
		c.modulate.a = 0.0
		_corpo.add_child(c)
		_nomi.append(c)
	if _targa != null:
		_targa.queue_free()
	var v: Dictionary = personaggi[_i]
	var kd := String(v.get("kd", ""))
	_targa = Stile.colonna(6)
	_targa.custom_minimum_size.x = 380
	_corpo.add_child(_targa)
	var fascia := PanelContainer.new()
	fascia.add_theme_stylebox_override("panel", Stile.Cartiglio.new(26, 5))
	fascia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_targa.add_child(fascia)
	var t := Stile.colonna(-3)
	fascia.add_child(t)
	t.add_child(Stile.titolo(String(v.get("name", "")), 34, true))
	var r := Stile.riga(0)
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(_una_riga("%s di livello %d" % [String(Dati.CLASSES.get(v.get("cls", ""), {}).get("name", "")), int(v.get("lvl", 1))], 17, Stile.TESTO))
	r.add_child(_una_riga("  ·  ", 17, Stile.TESTO_3))
	r.add_child(_una_riga(String(Dati.KINGDOMS.get(kd, {}).get("short", "")), 17, Stile.regno(kd, true)))
	t.add_child(r)
	var titolo: Dictionary = (Dati.gioco.get("TITOLI", {}) as Dictionary).get(String(v.get("ti")) if v.get("ti") != null else "", {})
	if not titolo.is_empty():
		t.add_child(Stile.testo("«%s»" % String(titolo.get("nome", "")), 16, Dati.colore(titolo.get("colore", 0xdbb866)), true))
	var riga_b := Stile.riga(0)
	riga_b.alignment = BoxContainer.ALIGNMENT_CENTER
	_targa.add_child(riga_b)
	var b := Stile.pulsante("Entra nel mondo", "Grande", _entra)
	b.custom_minimum_size = Vector2(330, 58)
	b.set_meta("nome", "gioca")
	riga_b.add_child(b)
	Stile.fuoco(b)
	_metti_targhe(1.0)


## La targa e il pulsante stanno fermi al centro dello spazio libero (seguendo la figura scelta il pulsante scappava da sotto il
## dito); i nomi stanno sopra le altre figure.
func _metti_targhe(quanto: float) -> void:
	if _targa == null or not is_instance_valid(_targa):
		return
	var w := _radice.size.x
	var x := lerpf(ELENCO + 24.0, w, 0.5) - _targa.custom_minimum_size.x * 0.5
	var alta := _targa.get_combined_minimum_size().y
	var y := _radice.size.y - alta - 14.0
	_targa.position = Vector2(lerpf(_targa.position.x, x, quanto) if quanto < 1.0 and _targa.position != Vector2.ZERO else x, y)
	for k in range(_nomi.size()):
		var c := _nomi[k]
		if soglia == null or not is_instance_valid(soglia) or soglia.cam == null:
			c.visible = false
			continue
		var p := soglia.sopra(k)
		c.reset_size()
		c.position = p - Vector2(c.size.x * 0.5, c.size.y)
		c.modulate.a = move_toward(c.modulate.a, 0.0 if k == _i else 1.0, maxf(quanto, 0.0) * 0.6)
		var indicata := k == _sotto and k != _i       # sotto il puntatore il nome si accende e cresce: si può scegliere
		if indicata != bool(c.get_meta("indicata", false)):
			c.set_meta("indicata", indicata)
			_colora_nome(c, indicata)
		c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y)
		c.scale = c.scale.lerp(Vector2.ONE * (1.14 if indicata else 1.0), clampf(quanto * 1.6, 0.0, 1.0))


static func _colora_nome(c: Control, indicata: bool) -> void:
	var f := c.get_theme_stylebox("panel") as Stile.Cartiglio
	f.fondo = Color(0.235, 0.062, 0.030, 0.94) if indicata else Color(0.032, 0.018, 0.014, 0.80)
	f.filo = Stile.ORO_CHIARO if indicata else Color(Stile.ORO, 0.45)
	c.queue_redraw()


func _scegli(k: int) -> void:
	if k < 0 or k >= personaggi.size():
		return
	var cambia := k != _i
	_i = k
	if k < _schede.size():
		_schede[k].button_pressed = true
	if soglia != null:
		soglia.scegli(k)
	if cambia:
		var x := _targa.position if _targa != null else Vector2.ZERO
		_fai_targa()
		_targa.position = x
	elif _targa != null:
		Stile.fuoco(_pulsante("gioca"))


func _entra() -> void:
	if _attesa == null and _i < personaggi.size():
		gioca.emit(int(personaggi[_i].get("id", 0)))


func _pulsante(nome: String) -> Button:
	for n in _corpo.find_children("*", "Button", true, false):
		if String(n.get_meta("nome", "")) == nome:
			return n
	return null


func _lascia_account() -> void:
	_pass = ""
	indietro.emit()


## Eliminare non si può disfare: si conferma scrivendo il nome.
func _chiedi_elimina() -> void:
	var v: Dictionary = personaggi[_i]
	var nome := String(v.get("name", ""))
	var f := _finestra("Eliminare %s?" % nome, 480)
	var r := Stile.riga(16)
	r.add_child(Emblemi.Vista.new(String(v.get("cls", "")), 62, Stile.classe(String(v.get("cls", "")))))
	var d := Stile.testo("%s di livello %d. Sparirà per sempre, con l'equipaggiamento, la borsa e le missioni. Resta solo ciò che hai messo nel deposito." %
			[String(Dati.CLASSES.get(v.get("cls", ""), {}).get("name", "")), int(v.get("lvl", 1))], 17, Stile.TESTO_2)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(d)
	f.add_child(r)
	f.add_child(Stile.spazio(2))
	var c := Stile.Campo.new("Per confermare scrivi «%s»" % nome)
	f.add_child(c)
	f.add_child(Stile.spazio(2))
	var b := Stile.riga(10)
	f.add_child(b)
	var no := Stile.pulsante("Annulla", "", _chiudi_finestra, "ui_indietro")
	var si := Stile.pulsante("Elimina per sempre", "Pericolo")
	for q in [no, si]:
		q.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_child(q)
	si.disabled = true
	si.set_meta("nome", "conferma")
	var uguale := func() -> bool: return c.valore().strip_edges().to_lower() == nome.to_lower()
	c.riga.text_changed.connect(func(_t: String) -> void: si.disabled = not uguale.call())
	var via := func() -> void:
		if not uguale.call():
			c.errore("Il nome non corrisponde: scrivi «%s»." % nome)
			Suoni.suona("ui_nega")
			return
		_chiudi_finestra()
		in_attesa(true, "%s saluta la soglia…" % nome)
		elimina.emit(int(v.get("id", 0)))
	si.pressed.connect(via)
	c.invio.connect(via)
	Stile.fuoco(c.riga)


# ------------------------------------------------------------------ la creazione
## Un personaggio nuovo ({} oppure le scelte di partenza: cls, kd, sx, asp…) o, con una voce di `chars`, il suo aspetto.
func creazione(esistente := {}) -> void:
	_apri("creazione")
	_creazione = Creazione.new()
	_creazione.soglia = soglia
	_creazione.personaggi = personaggi
	_creazione.primo = _primo
	_pieno(_creazione)
	_corpo.add_child(_creazione)
	_creazione.inizia(_bozza if esistente.is_empty() and not _bozza.is_empty() else esistente)
	_creazione.pronta.connect(func(d: Dictionary) -> void:
		_appena_nato = String(d.name)
		in_attesa(true, "Nasce %s…" % String(d.name))
		crea.emit(d))
	_creazione.salvata.connect(func(id: int, sesso: String, asp: Dictionary) -> void:
		in_attesa(true, "Un momento…")
		cambia_aspetto.emit(id, sesso, asp))
	_creazione.abbandona.connect(_lascia_creazione)


func _lascia_creazione() -> void:
	if personaggi.is_empty():
		_lascia_account()
	else:
		scelta(personaggi, _max, int(personaggi[clampi(_i, 0, personaggi.size() - 1)].get("id", 0)))


## Apre una parte della schermata di adesso (banco di prova). Porta: registra, entra, inizio, server, impostazioni ·
## scelta: elimina, impostazioni · creazione: regno, classe, volto, capelli, pelle, segni.
func apri_scheda(nome: String) -> void:
	match nome:
		"impostazioni":
			_apri_impostazioni()
		"elimina":
			_chiedi_elimina()
		"server":
			_apri_server()
		"registra", "entra", "inizio":
			_cambia_modo(nome)
		_:
			if _creazione != null:
				_creazione.apri(nome)


# ------------------------------------------------------------------ avvisi e attesa
## Un messaggio per chi gioca, accanto a ciò che riguarda; "" lo toglie.
func avviso(testo: String, errore := true) -> void:
	match schermata:
		"porta":
			_avviso_porta(testo, errore)
		"creazione":
			if _creazione != null:
				if errore and testo != "":
					_appena_nato = ""
				_creazione.avviso(testo, errore)
		"scelta":
			_avviso_scelta(testo, errore)


func _avviso_scelta(testo: String, errore: bool) -> void:
	var vecchio := _corpo.get_node_or_null("Avviso")
	if vecchio != null:
		_corpo.remove_child(vecchio)
		vecchio.queue_free()
	if testo == "":
		return
	if errore:
		Suoni.suona("ui_nega")
	var c := CenterContainer.new()
	c.name = "Avviso"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_TOP_WIDE)
	c.offset_left = ELENCO + 48.0
	c.offset_top = 26.0
	_corpo.add_child(c)
	var m := Stile.Messaggio.new(testo, errore)
	m.custom_minimum_size.x = minf(560.0, 60.0 + testo.length() * 8.6)
	c.add_child(m)
	var t := m.create_tween()
	t.tween_interval(8.0)
	t.tween_property(m, "modulate:a", 0.0, 0.6)


## Comandi fermi e un segno che gira finché non arriva la risposta. Dopo qualche secondo si può annullare.
func in_attesa(si: bool, testo := "") -> void:
	if not si:
		if _attesa != null:
			_radice.remove_child(_attesa)
			_attesa.queue_free()
			_attesa = null
			if _modulo != null and is_instance_valid(_modulo):
				_modulo.self_modulate.a = 1.0
				(_modulo.get_child(0) as Control).modulate.a = 1.0
			_rimetti_fuoco()
		return
	if _attesa != null:
		_attesa_testo.text = testo
		return
	_prendi_fuoco()
	_attesa_da = 0.0
	_attesa = _pieno(Control.new())
	_attesa.mouse_filter = Control.MOUSE_FILTER_STOP
	_radice.add_child(_attesa)
	var velo := ColorRect.new()
	velo.color = Color(0.020, 0.011, 0.009, 0.0 if schermata == "porta" else 0.34)
	_pieno(velo)
	_attesa.add_child(velo)
	var p := PanelContainer.new()
	p.name = "Riquadro"
	p.custom_minimum_size = Vector2(COLONNA, 168)
	_attesa.add_child(p)
	var v := Stile.colonna(12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var giro := Stile.Attesa.new(74)
	giro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(giro)
	_attesa_testo = Stile.scritta(testo, 24, Stile.ORO_CHIARO, true)
	v.add_child(_attesa_testo)
	_attesa_annulla = Stile.pulsante("Annulla" if schermata == "porta" else "Torna all'inizio", "Testo", func() -> void: indietro.emit(), "ui_indietro")
	_attesa_annulla.modulate.a = 0.0
	_attesa_annulla.disabled = true
	var posto := Control.new()                    # si apre quando serve: fino ad allora il riquadro non ha un vuoto in basso
	posto.visible = false
	posto.add_child(_attesa_annulla)
	_attesa_annulla.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	v.add_child(posto)
	_metti_attesa()


## L'attesa si allunga: si può smettere.
func _offri_annulla() -> void:
	_attesa_annulla.disabled = false
	var posto := _attesa_annulla.get_parent() as Control
	posto.visible = true
	var t := posto.create_tween()
	t.tween_property(posto, "custom_minimum_size:y", _attesa_annulla.get_combined_minimum_size().y, 0.25).set_trans(Tween.TRANS_SINE)
	t.tween_property(_attesa_annulla, "modulate:a", 1.0, 0.3)


## Sulla porta il riquadro d'attesa prende il posto del modulo; altrove sta in mezzo.
func _metti_attesa() -> void:
	var p := _attesa.get_node("Riquadro") as Control
	p.reset_size()
	if schermata == "porta" and _modulo != null and is_instance_valid(_modulo) and _modulo.is_inside_tree():
		p.custom_minimum_size = _modulo.size
		p.position = _modulo.global_position
		_modulo.self_modulate.a = 0.0             # al suo posto c'è il riquadro d'attesa, con la stessa cornice
		(_modulo.get_child(0) as Control).modulate.a = 0.0
	else:
		p.position = ((_radice.size - p.size) * 0.5).round()


func _process(dt: float) -> void:
	if not visible or _svanisce != null:
		return
	if schermata == "scelta":
		_metti_targhe(minf(1.0, dt * 7.0))
	if _attesa != null:
		_attesa_da += dt
		_metti_attesa()
		if _attesa_da > ANNULLA_DOPO and _attesa_annulla.disabled:
			_offri_annulla()


# ------------------------------------------------------------------ finestrelle
## Una finestra in mezzo allo schermo col resto velato. Si chiude con Esc o cliccando fuori.
func _finestra(titolo: String, larga: float) -> VBoxContainer:
	_chiudi_finestra()
	_prendi_fuoco()
	for c: Control in _corpo.find_children("*", "Control", true, false):
		if c.focus_mode != Control.FOCUS_NONE:
			c.set_meta("fuoco", c.focus_mode)
			c.focus_mode = Control.FOCUS_NONE
			_fermi.append(c)
	var velo := ColorRect.new()
	velo.color = Color(0.018, 0.010, 0.008, 0.62)
	_pieno(velo)
	velo.mouse_filter = Control.MOUSE_FILTER_STOP
	velo.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_chiudi_finestra())
	_sopra.add_child(velo)
	var c := CenterContainer.new()
	_pieno(c)
	_sopra.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = larga
	c.add_child(p)
	var v := Stile.colonna(12)
	p.add_child(v)
	v.add_child(Stile.titolo(titolo, 32, true))
	v.add_child(Stile.Fregio.new(12))
	Stile.appari(p, Vector2.ZERO, 0.18)
	return v


func _chiudi_finestra() -> void:
	if _sopra != null and _sopra.get_child_count() > 0:
		_svuota(_sopra)
		for c in _fermi:
			if is_instance_valid(c):
				c.focus_mode = c.get_meta("fuoco")
		_fermi.clear()
		_rimetti_fuoco()


func _prendi_fuoco() -> void:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if f != null:
		_fuoco_prima = f
		f.release_focus()


func _rimetti_fuoco() -> void:
	if _fuoco_prima != null and is_instance_valid(_fuoco_prima) and _fuoco_prima.is_inside_tree() and _fuoco_prima.is_visible_in_tree():
		Stile.fuoco(_fuoco_prima)
	_fuoco_prima = null


func _apri_impostazioni() -> void:
	var v := _finestra("Impostazioni", 500)
	v.name = "Impostazioni"
	_voce(v, "Grafica", Stile.segmenti(["Bassa", "Media", "Alta"], Impostazioni.qualita, func(i: int) -> void:
		Impostazioni.qualita = i
		Impostazioni.qualita_scelta = true
		_salva_impostazioni()))
	if DisplayServer.get_name() != "headless":
		_voce(v, "Schermo", Stile.segmenti(["Finestra", "Intero"], 1 if Impostazioni.schermo_intero else 0, func(i: int) -> void:
			Impostazioni.schermo_intero = i == 1
			_salva_impostazioni()))
	_voce(v, "Il cielo dei regni", Stile.segmenti(["Giorno e notte", "Sempre giorno", "Sempre notte"], [1, 2, 0][Impostazioni.stile], func(i: int) -> void:
		Impostazioni.stile = [2, 0, 1][i]
		_salva_impostazioni()))
	_voce(v, "Volume", _livello("volume", Impostazioni.volume, func(x: float) -> void: Impostazioni.volume = x))
	_voce(v, "Colpi e tecniche", _livello("effetti", Impostazioni.volume_effetti, func(x: float) -> void: Impostazioni.volume_effetti = x))
	_voce(v, "Musica", _livello("musica", Impostazioni.volume_musica, func(x: float) -> void: Impostazioni.volume_musica = x))
	_voce(v, "Suoni dell'ambiente", _livello("ambiente", Impostazioni.volume_ambiente, func(x: float) -> void: Impostazioni.volume_ambiente = x))
	v.add_child(Stile.spazio(2))
	var b := Stile.riga(10)
	v.add_child(b)
	if not OS.has_feature("web"):
		b.add_child(_servizio("esci", "Esci dal gioco", func() -> void: get_tree().quit()))
	b.add_child(Stile.molla())
	var fatto := Stile.pulsante("Fatto", "", _chiudi_finestra)
	fatto.custom_minimum_size.x = 150
	b.add_child(fatto)
	Stile.fuoco(fatto)


## Un cursore da «muto» al 100%: `su` riceve il valore nuovo (0-1), che si sente e si salva subito.
static func _livello(nome: String, valore: float, su: Callable) -> HBoxContainer:
	var r := Stile.riga(14)
	var barra := HSlider.new()
	barra.set_meta("nome", nome)
	barra.max_value = 100
	barra.value = roundf(valore * 100.0)
	barra.custom_minimum_size.y = 34
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(barra)
	var quanto := _una_riga("", 17, Stile.TESTO)
	quanto.custom_minimum_size.x = 52
	quanto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(quanto)
	var scrivi := func(x: float) -> void: quanto.text = "%d%%" % int(x) if x > 0.0 else "muto"
	scrivi.call(barra.value)
	barra.value_changed.connect(func(x: float) -> void:
		su.call(x / 100.0)
		scrivi.call(x)
		_salva_impostazioni())
	barra.drag_ended.connect(func(_c: bool) -> void: Suoni.suona("ui_scelta"))
	return r


static func _voce(v: VBoxContainer, nome: String, c: Control) -> void:
	var g := Stile.colonna(5)
	g.add_child(Stile.testo(nome, 16, Color(0.86, 0.80, 0.64)))
	g.add_child(c)
	v.add_child(g)


static func _salva_impostazioni() -> void:
	Impostazioni.applica()
	Impostazioni.salva()


## Lo stesso tasto del gioco (di base F11).
func _schermo_intero() -> void:
	Impostazioni.schermo_intero = not Impostazioni.schermo_intero
	_salva_impostazioni()
	if _sopra.find_child("Impostazioni", true, false) != null:
		_apri_impostazioni()                       # la finestra aperta mostra la scelta nuova


# ------------------------------------------------------------------ tastiera e mouse
func _input(ev: InputEvent) -> void:
	if not visible or schermata == "" or _svanisce != null:
		return
	Stile.guarda(ev, get_viewport())
	if ev is InputEventMouseMotion:
		if soglia != null and is_instance_valid(soglia):
			soglia.puntatore((ev as InputEventMouseMotion).position / _radice.size)
		return
	if not (ev is InputEventKey) or not ev.pressed:
		return
	var tasto := (ev as InputEventKey).keycode
	if (ev as InputEventKey).unicode == 0 and not ev.is_echo() and Tasti.azione_evento(ev) == "schermo_intero":
		_schermo_intero()
		get_viewport().set_input_as_handled()
		return
	if _attesa != null:                              # si aspetta: vale solo Esc, quando si può annullare
		if tasto == KEY_ESCAPE and not _attesa_annulla.disabled:
			indietro.emit()
		get_viewport().set_input_as_handled()
		return
	if ev.is_echo() and tasto in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		return
	if tasto == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_esc()
		return
	if _sopra.get_child_count() > 0:
		return
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit:
		return
	if schermata == "scelta":
		if tasto in [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN]:
			var passo := -1 if tasto in [KEY_LEFT, KEY_UP] else 1
			Suoni.suona("ui_scelta")
			_scegli(posmod(_i + passo, personaggi.size()))
			get_viewport().set_input_as_handled()
		elif tasto in [KEY_ENTER, KEY_KP_ENTER] and (f == null or f is Stile.Carta and f.toggle_mode):
			Suoni.suona("ui_conferma")
			_entra()
			get_viewport().set_input_as_handled()
	elif schermata == "creazione" and _creazione != null and _creazione.tasto(tasto):
		get_viewport().set_input_as_handled()


## Esc chiude la cosa più in alto; se non c'è nulla da chiudere apre le impostazioni.
func _esc() -> void:
	var apre := _sopra.get_child_count() == 0 and (schermata == "scelta" or schermata == "porta" and not _server_aperto and (_modo == "inizio" or _modo == "entra" and not Solo.disponibile()))
	Suoni.suona("ui_scelta" if apre else "ui_indietro")
	if apre:
		_apri_impostazioni()
		return
	if _sopra.get_child_count() > 0:
		_chiudi_finestra()
		return
	match schermata:
		"porta":
			if _server_aperto:
				_ricorda()
				_server_aperto = false
				_fai_porta()
			else:
				_cambia_modo("entra" if _modo == "registra" else "inizio")
		"creazione":
			if _creazione != null:
				_creazione.esci()


## Il mouse dove non ci sono pannelli: clic sulle figure nella scelta, giro e rotella nella creazione.
func _sulla_scena(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and schermata != "scelta":
		get_viewport().gui_release_focus()
	if soglia == null or not is_instance_valid(soglia):
		return
	if schermata == "creazione" and _creazione != null:
		_creazione.sulla_scena(ev)
		return
	if schermata != "scelta":
		return
	if ev is InputEventMouseMotion:
		_sotto = soglia.figura_a(ev.position)
		_scena.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _sotto >= 0 else Control.CURSOR_ARROW
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var k := soglia.figura_a(ev.position)
		if k < 0:
			return
		if ev.double_click and k == _i:
			Suoni.suona("ui_conferma")
			_entra()
		else:
			Suoni.suona("ui_scelta")
			_scegli(k)
