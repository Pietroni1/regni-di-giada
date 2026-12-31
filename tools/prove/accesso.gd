extends Node
# Prova di comportamento delle schermate d'ingresso senza scena 3D (soglia = null): segnali, controlli, tastiera, suoni.
# Si lancia con tools/prove/accesso.sh (senza disegnare, mezzo minuto).
var a: Accesso
var eventi: Array = []
var bene := 0
var male := 0

func ok(cosa: String, vero: bool, dettaglio = "") -> void:
	if vero:
		bene += 1
		print("  ok   ", cosa)
	else:
		male += 1
		print("  NO   ", cosa, "   ", dettaglio)

func aspetta(n := 3) -> void:
	for i in range(n):
		await get_tree().process_frame

func premi(nome: String) -> bool:
	for n in a.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if b.is_visible_in_tree() and not b.disabled and String(b.get_meta("nome", "")) == nome:
			if b.toggle_mode:
				b.button_pressed = true
			b.pressed.emit()
			await aspetta()
			return true
	return false

func campi() -> Array:
	return a.find_children("*", "LineEdit", true, false).filter(func(c: LineEdit) -> bool: return c.is_visible_in_tree())

func scrivi(i: int, t: String) -> void:
	var c: LineEdit = campi()[i]
	c.text = t
	c.text_changed.emit(t)
	await aspetta()

func tasto(k: Key, maiusc := false) -> void:
	for giu in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.shift_pressed = maiusc
		e.pressed = giu
		get_tree().root.push_input(e)
		await aspetta(2)

func clic(p: Vector2, doppio := false) -> void:
	for giu in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = giu
		e.double_click = doppio and giu
		get_tree().root.push_input(e)
		await aspetta(2)

func fuoco() -> Control:
	return get_viewport().gui_get_focus_owner()

func nome_fuoco() -> String:
	var f := fuoco()
	if f == null:
		return "niente"
	return String(f.get_meta("nome", "")) if f.has_meta("nome") else (f.get_class() + ":" + (String(f.get("text")) if "text" in f else "") + ("/" + String(f.get_parent().get_class())))

func scritte() -> String:
	var s := ""
	for n in a.find_children("*", "Label", true, false):
		if (n as Label).is_visible_in_tree() and (n as Label).modulate.a > 0.05:
			s += (n as Label).text + " | "
	return s

func ultimo(g: String) -> Array:
	for i in range(eventi.size() - 1, -1, -1):
		if eventi[i][0] == g:
			return eventi[i]
	return []

func _ready() -> void:
	get_tree().root.size = Vector2i(1600, 900)
	a = Accesso.new()
	add_child(a)
	a.accedi.connect(func(s, u, p, r) -> void: eventi.append(["accedi", s, u, p, r]))
	a.solo.connect(func() -> void: eventi.append(["solo"]))
	a.gioca.connect(func(i) -> void: eventi.append(["gioca", i]))
	a.crea.connect(func(d) -> void: eventi.append(["crea", d]))
	a.cambia_aspetto.connect(func(i, s, x) -> void: eventi.append(["cambia_aspetto", i, s, x]))
	a.elimina.connect(func(i) -> void: eventi.append(["elimina", i]))
	a.indietro.connect(func() -> void: eventi.append(["indietro"]))
	await prova()
	print("ESITO: %d bene, %d no" % [bene, male])
	get_tree().quit()

func prova() -> void:
	print("— caratteri del titolo")
	var f := Stile.titoli()
	var manca := ""
	for c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789àèéìòùÀÈÉÌÒÙ.,:;!?'’«»-–—_%()/+·…":
		if not f.has_char(c.unicode_at(0)):
			manca += c
	ok("il carattere dei titoli ha tutto", manca == "", "mancano: " + manca)
	print("— porta")
	Impostazioni.utente = ""
	a._utente = ""
	a.porta()
	await aspetta(4)
	ok("schermata = porta", a.schermata == "porta")
	ok("due campi (account, password)", campi().size() == 2, campi().size())
	ok("la tastiera parte dal primo campo vuoto", fuoco() == campi()[0], nome_fuoco())
	await premi("entra")
	ok("campi vuoti: nessun segnale", eventi.is_empty(), eventi)
	ok("si dice che manca l'account", scritte().contains("Scrivi il nome del tuo account"), scritte())
	await scrivi(0, "prova")
	await tasto(KEY_TAB)
	ok("Tab porta alla password", fuoco() == campi()[1], nome_fuoco())
	await scrivi(1, "segreta")
	campi()[1].grab_focus()
	await tasto(KEY_ENTER)
	ok("Invio nella password entra", ultimo("accedi").slice(2) == ["prova", "segreta", false], eventi)
	ok("il server predefinito c'è", String(ultimo("accedi")[1]) != "" if not ultimo("accedi").is_empty() else false)
	a.in_attesa(true, "Connessione…")
	await aspetta()
	eventi.clear()
	await tasto(KEY_ENTER)
	await tasto(KEY_ESCAPE)
	ok("in attesa la tastiera è ferma", eventi.is_empty(), eventi)
	a._attesa_da = 10.0
	await aspetta(4)
	await tasto(KEY_ESCAPE)
	ok("dopo un po' Esc annulla", ultimo("indietro") == ["indietro"], eventi)
	a.in_attesa(false)
	a.avviso("Account o password errati")
	await aspetta(4)
	ok("l'errore sta sotto la password", scritte().contains("Account o password errati"), "")
	ok("e la tastiera torna alla password", fuoco() == campi()[1], nome_fuoco())
	eventi.clear()
	await premi("registra")
	ok("modulo di registrazione", scritte().contains("Un account nuovo"), scritte())
	ok("quello che si era scritto resta", campi()[0].text == "prova" and campi()[1].text == "segreta", [campi()[0].text, campi()[1].text])
	await scrivi(0, "né")
	await scrivi(1, "abc")
	await premi("registra")
	ok("registrazione sbagliata: niente segnale", eventi.is_empty(), eventi)
	ok("password corta segnalata", scritte().contains("Troppo corta"), scritte())
	await scrivi(0, "nuovo_1")
	await scrivi(1, "abcd")
	await premi("registra")
	ok("registrazione giusta", ultimo("accedi").slice(2) == ["nuovo_1", "abcd", true], eventi)
	await tasto(KEY_ESCAPE)
	ok("Esc torna a «Entra»", not scritte().contains("Un account nuovo"), "")
	Impostazioni.utente = "di_sempre"
	await scrivi(0, "di_sempre")
	await premi("registra")
	ok("un account nuovo non parte dal nome di quello di sempre", campi()[0].text == "" and fuoco() == campi()[0], campi()[0].text)
	await premi("accesso")
	ok("tornando a «Entra» il nome di sempre c'è", campi()[0].text == "di_sempre" and fuoco() == campi()[1], campi()[0].text)
	Impostazioni.utente = ""
	await premi("server")
	ok("«cambia» apre il campo del server", campi().size() == 3, campi().size())
	await scrivi(2, "amico.esempio:3000")
	await scrivi(0, "prova"); await scrivi(1, "segreta")
	await premi("entra")
	ok("si entra nel server scritto", String(ultimo("accedi")[1]) == "amico.esempio:3000", eventi)
	await tasto(KEY_ESCAPE)
	ok("Esc richiude il server", campi().size() == 2, campi().size())
	await tasto(KEY_ESCAPE)
	ok("Esc senza nulla da chiudere apre le impostazioni", scritte().contains("Impostazioni") and a._sopra.get_child_count() > 0)
	var volumi := [Impostazioni.volume, Impostazioni.volume_effetti, Impostazioni.volume_musica, Impostazioni.volume_ambiente]
	var cursori := a._sopra.find_children("*", "HSlider", true, false)
	ok("quattro cursori: volume, colpi, musica, ambiente", cursori.map(func(c): return c.get_meta("nome")) == ["volume", "effetti", "musica", "ambiente"], cursori.map(func(c): return c.get_meta("nome")))
	ok("partono dai valori salvati", cursori.map(func(c): return c.value) == volumi.map(func(x): return roundf(x * 100.0)), volumi)
	(cursori[1] as HSlider).value = 55
	(cursori[2] as HSlider).value = 0
	(cursori[3] as HSlider).value = 35
	await aspetta(2)
	var adesso := [Impostazioni.volume, Impostazioni.volume_effetti, Impostazioni.volume_musica, Impostazioni.volume_ambiente]
	ok("ognuno muove il suo", adesso == [volumi[0], 0.55, 0.0, 0.35], adesso)
	ok("la percentuale accanto, «muto» a zero", scritte().contains("muto") and scritte().contains("35%"), scritte())
	var canale := AudioServer.get_bus_index("Musica")
	ok("a zero il canale della musica tace", canale >= 0 and AudioServer.is_bus_mute(canale), canale)
	var salvato := ConfigFile.new()
	salvato.load(Impostazioni.FILE)
	ok("si salva subito", salvato.get_value("audio", "musica", -1.0) == 0.0 and is_equal_approx(salvato.get_value("audio", "ambiente", -1.0), 0.35) and is_equal_approx(salvato.get_value("audio", "effetti", -1.0), 0.55), salvato.get_section_keys("audio"))
	for i in range(1, 4):
		(cursori[i] as HSlider).value = volumi[i] * 100.0
	Suoni._ultimo.clear()
	var fatto: Button = a._sopra.find_children("*", "Button", true, false).back()
	fatto.mouse_entered.emit()
	ok("il puntatore che passa sopra un pulsante si sente appena", Suoni._ultimo.keys() == ["ui_tocco"], Suoni._ultimo)
	Suoni._ultimo.clear()
	fatto.disabled = true
	fatto.mouse_entered.emit()
	ok("un pulsante spento tace", Suoni._ultimo.is_empty(), Suoni._ultimo)
	fatto.disabled = false
	var dentro := true
	var visti := {}
	for i in range(14):
		await tasto(KEY_TAB if i % 5 < 3 else [KEY_LEFT, KEY_DOWN][i % 2])
		dentro = dentro and fuoco() != null and a._sopra.is_ancestor_of(fuoco())
		visti[fuoco()] = true
	ok("e ci girano dentro davvero", visti.size() >= 6, visti.size())
	ok("con la finestra aperta Tab e frecce non escono da lì", dentro, nome_fuoco())
	await tasto(KEY_ESCAPE)
	ok("e un altro Esc le chiude", a._sopra.get_child_count() == 0, a._sopra.get_child_count())
	await aspetta(3)
	ok("e la tastiera torna al modulo", fuoco() != null and a._corpo.is_ancestor_of(fuoco()), nome_fuoco())
	var era := Impostazioni.schermo_intero
	await tasto(KEY_F11)
	ok("F11: schermo intero", Impostazioni.schermo_intero != era, era)
	await tasto(KEY_F11)
	ok("e di nuovo la finestra", Impostazioni.schermo_intero == era, era)
	a.avviso("Il server amico.esempio:3000 non risponde. È avviato?")
	await aspetta(4)
	ok("server spento: si apre da sé il campo dell'indirizzo", campi().size() == 3, campi().size())

	print("— partita sul proprio computer")
	Solo._cartella = "prova"
	a._modo = ""
	a._in_rete = false
	a._server_aperto = false
	a.porta()
	await aspetta(4)
	eventi.clear()
	await premi("gioca")
	ok("«Gioca» avvia la partita interna", ultimo("solo") == ["solo"], eventi)
	await premi("rete")
	ok("«in rete» apre i campi", campi().size() >= 2, campi().size())
	await tasto(KEY_ESCAPE)
	ok("Esc torna ai due pulsanti", campi().size() == 0, campi().size())
	Solo._cartella = ""

	print("— scelta")
	var finti := []
	for i in range(3):
		finti.append({"id": 11 + i, "name": ["Kaede", "Ombrina", "Lìn"][i], "cls": ["lama", "ombra", "negromante"][i], "kd": ["fenice", "tigre", "drago"][i], "sx": ["m", "f", "f"][i], "lvl": 5 + i,
				"asp": Aspetto.di_classe(["lama", "ombra", "negromante"][i], i > 0), "w": null, "b": null, "h": null, "f": null, "zona": "Borgo delle Braci", "ult": Time.get_unix_time_from_system() * 1000.0 - i * 90000000.0})
	eventi.clear()
	a.scelta(finti, 4, 12)
	await aspetta(5)
	ok("schermata = scelta", a.schermata == "scelta")
	ok("scelto quello richiesto", a._i == 1, a._i)
	ok("tastiera su «Entra nel mondo»", nome_fuoco() == "gioca", nome_fuoco())
	await tasto(KEY_ENTER)
	ok("Invio entra col personaggio scelto", ultimo("gioca") == ["gioca", 12], eventi)
	await tasto(KEY_RIGHT)
	ok("freccia destra: il successivo", a._i == 2, a._i)
	await tasto(KEY_RIGHT)
	ok("dopo l'ultimo si torna al primo", a._i == 0, a._i)
	await tasto(KEY_LEFT)
	ok("freccia sinistra: l'ultimo", a._i == 2, a._i)
	await premi("gioca")
	ok("«Entra nel mondo»", ultimo("gioca") == ["gioca", 13], eventi)
	var s: Control = a._schede[0]
	var c := s.get_global_rect().get_center()
	await clic(c)
	ok("clic sulla scheda sceglie", a._i == 0, a._i)
	await clic(c, true)
	ok("doppio clic entra", ultimo("gioca") == ["gioca", 11], eventi)
	eventi.clear()
	a.in_attesa(true, "Preparo il mondo…")
	await aspetta()
	await clic(c, true)
	await tasto(KEY_ENTER)
	ok("in attesa clic e Invio non fanno nulla", eventi.is_empty(), eventi)
	a.in_attesa(false)
	await aspetta(3)
	ok("poi la tastiera torna dov'era", fuoco() != null, nome_fuoco())
	print("    tempo: ", a.da_quando(Time.get_unix_time_from_system() * 1000.0 - 60000.0), " · ", a.da_quando(Time.get_unix_time_from_system() * 1000.0 - 7200000.0), " · ", a.da_quando(Time.get_unix_time_from_system() * 1000.0 - 90000000.0), " · ", a.da_quando(Time.get_unix_time_from_system() * 1000.0 - 86400000.0 * 12), " · ", a.da_quando(0.0))
	await premi("elimina")
	ok("eliminare: si chiede il nome", scritte().contains("Eliminare Kaede?"), scritte())
	ok("il pulsante è spento", not await premi("conferma"))
	await scrivi(campi().size() - 1, "Kaed")
	campi()[-1].grab_focus()
	await tasto(KEY_ENTER)
	ok("nome sbagliato: niente segnale", ultimo("elimina").is_empty(), eventi)
	await tasto(KEY_ESCAPE)
	ok("Esc rinuncia", a._sopra.get_child_count() == 0)
	await premi("elimina")
	await scrivi(campi().size() - 1, "kaede")
	ok("nome giusto (anche minuscolo): si può", await premi("conferma"))
	ok("segnale di eliminazione", ultimo("elimina") == ["elimina", 11], eventi)
	ok("e si aspetta il server", a._attesa != null)
	a.in_attesa(false)
	a.scelta(finti.slice(1), 4, 0)
	await aspetta(3)
	ok("dopo l'eliminazione resta la scelta con gli altri", a.schermata == "scelta" and a._schede.size() == 2, a._schede.size())

	print("— creazione")
	eventi.clear()
	await premi("nuovo")
	ok("schermata = creazione", a.schermata == "creazione")
	var k: Creazione = a._creazione
	ok("propone una classe non ancora usata", String(k.info.cls) in ["lama", "mietitore"], k.info.cls)
	ok("propone il regno degli altri", String(k.info.kd) == "tigre", k.info.kd)
	await premi("crea")
	ok("senza nome non si crea", eventi.is_empty() and scritte().contains("Manca il nome"), scritte())
	ok("e la tastiera va al nome", fuoco() == k._nome, nome_fuoco())
	for t in [["7lune", "Deve cominciare con una lettera"], ["Mu", "almeno 3"], ["due nomi", "Niente spazi"], ["Kàro!", "Solo lettere"]]:
		await scrivi(0, t[0])
		ok("nome «%s»: %s" % t, k._fumetto_t.text.contains(t[1]), k._fumetto_t.text)
	a.apri_scheda("classe")
	await aspetta()
	await premi("mietitore")
	ok("la classe cambia", String(k.info.cls) == "mietitore", k.info.cls)
	ok("e l'aspetto è quello di partenza della classe", k.info.asp == Aspetto.di_classe("mietitore", k._donna()), "")
	await premi("donna" if String(k.info.sx) == "m" else "uomo")
	var prima: String = k.info.sx
	a.apri_scheda("classe")
	await aspetta()
	await premi("donna")
	ok("donna", String(k.info.sx) == "f", k.info.sx)
	a.apri_scheda("capelli")
	await aspetta()
	var quadri := k.find_children("*", "Button", true, false).filter(func(b) -> bool: return b is Creazione.Quadro)
	ok("otto acconciature da donna, niente barba", quadri.size() == Aspetto.capelli_per(true).size(), quadri.size())
	quadri[3].button_pressed = true
	quadri[3].pressed.emit()
	await aspetta()
	var cap: String = k.info.asp.cap
	ok("la scelta entra nell'aspetto", cap == String(Aspetto.capelli_per(true)[3].id), cap)
	a.apri_scheda("classe")
	await aspetta()
	await premi("ombra")
	ok("cambiando classe l'aspetto scelto resta", String(k.info.asp.cap) == cap, k.info.asp.cap)
	await premi("uomo")
	ok("cambiando corpo resta solo ciò che sta sull'altro", Aspetto.capelli_per(false).any(func(x) -> bool: return x.id == k.info.asp.cap), k.info.asp.cap)
	a.apri_scheda("volto")
	await aspetta()
	var cur := k.find_children("*", "HSlider", true, false)
	ok("dodici cursori", cur.size() == 12, cur.size())
	(cur[2] as HSlider).value = 7
	await aspetta()
	ok("il cursore cambia il tratto", int(k.info.asp.vis[2]) == 7, k.info.asp.vis)
	await tasto(KEY_PAGEDOWN)
	get_viewport().gui_release_focus()
	await tasto(KEY_PAGEDOWN)
	ok("Pag giù cambia scheda", k.scheda in ["capelli", "pelle"], k.scheda)
	await scrivi(0, "Nerina")
	ok("nome buono: nessun messaggio", k._fumetto.modulate.a < 0.1, k._fumetto_t.text)
	await premi("indietro")
	ok("Indietro torna alla scelta", a.schermata == "scelta", a.schermata)
	await premi("nuovo")
	k = a._creazione
	ok("la bozza si riprende", String(k.info.cls) == "ombra" and k._nome.text == "Nerina" and int(k.info.asp.vis[2]) == 7, [k.info.cls, k._nome.text])
	k._nome.grab_focus()
	await tasto(KEY_ENTER)
	var d: Array = ultimo("crea")
	ok("Invio nel nome crea", not d.is_empty(), eventi)
	if not d.is_empty():
		print("    ", d[1])
		ok("dati completi", d[1].has_all(["name", "cls", "kd", "sex", "asp"]) and d[1].name == "Nerina" and d[1].asp.has_all(["cap", "tin", "pel", "occ", "bar", "seg", "sti", "tru", "vis"]) and (d[1].asp.vis as Array).size() == 12, d[1])
	ok("e si aspetta", a._attesa != null)
	a.in_attesa(false)
	a.avviso("Questo nome è già in uso")
	await aspetta(3)
	ok("errore del server vicino al nome", k._fumetto.modulate.a > 0.9 and k._fumetto_t.text.contains("già in uso"), k._fumetto_t.text)
	ok("con la tastiera sul nome", fuoco() == k._nome, nome_fuoco())
	await scrivi(0, "Nerinella")
	ok("un altro nome: il messaggio sparisce", k._fumetto.modulate.a < 0.1, k._fumetto_t.text)
	await premi("crea")
	a.porta()                                  # il server cade prima di farla nascere…
	await aspetta(3)
	a.scelta(finti, 4, 0)                      # …e rientrando nell'elenco non c'è
	await aspetta(3)
	await premi("nuovo")
	k = a._creazione
	ok("server caduto mentre nasceva: la bozza c'è ancora", k._nome.text == "Nerinella" and String(k.info.cls) == "ombra" and int(k.info.asp.vis[2]) == 7, [k._nome.text, k.info.cls])
	a.avviso("Questo nome è già in uso")
	await scrivi(0, "Altra")
	await scrivi(0, "Nerina")
	a.avviso("Questo nome è già in uso")
	await scrivi(0, "Altra")
	await scrivi(0, "Nerina")
	ok("riscrivendo quello rifiutato lo si ridice", k._fumetto.modulate.a > 0.9 and k._fumetto_t.text.contains("già in uso"), k._fumetto_t.text)
	await premi("crea")
	a.in_attesa(false)
	var nuovi := finti.duplicate()
	nuovi.append({"id": 14, "name": "Nerina", "cls": "ombra", "kd": "tigre", "sx": "m", "lvl": 1, "asp": k.info.asp, "w": null, "b": null, "h": null, "f": null, "zona": "Rocca dei Bambù", "ult": 0})
	a.scelta(nuovi, 4, 0)
	await aspetta(4)
	ok("dopo la creazione è scelto il nuovo nato", a._i == 3, a._i)
	ok("elenco pieno: niente posto libero", not await premi("nuovo"))
	print("— cambia aspetto")
	eventi.clear()
	await premi("aspetto")
	k = a._creazione
	ok("solo le schede dell'aspetto", k._lingue.keys() == ["volto", "capelli", "pelle", "segni"], k._lingue.keys())
	ok("nessun campo per il nome", campi().is_empty(), campi().size())
	var c0 := k.find_children("*", "HSlider", true, false)
	(c0[0] as HSlider).value = -5
	await aspetta()
	await premi("salva")
	d = ultimo("cambia_aspetto")
	ok("Salva manda id, corpo e aspetto", not d.is_empty() and d[1] == 14 and d[2] == "m" and int(d[3].vis[0]) == -5, d)
	a.in_attesa(false)
	a.scelta(nuovi, 4, 14)
	await aspetta(3)
	await premi("aspetto")
	await tasto(KEY_ESCAPE)
	ok("Esc lascia l'aspetto com'era", a.schermata == "scelta", a.schermata)
	print("— account vuoto")
	eventi.clear()
	a.scelta([], 4, 0)
	await aspetta(4)
	ok("diritti alla creazione col benvenuto", a.schermata == "creazione" and scritte().contains("Una storia nuova"), a.schermata)
	k = a._creazione
	a.apri_scheda("classe")
	await aspetta()
	k._inquadra("volto")
	await premi("negromante")
	ok("primo piano del Mistico: niente bastone davanti al viso", k._nuda, k._vista)
	await premi("lama")
	ok("passando alla Lama si rivede il grado scelto", not k._nuda, k.grado)
	await premi("indietro")
	ok("Indietro lascia l'account", ultimo("indietro") == ["indietro"], eventi)
	a.scelta(nuovi, 4, 14)
	await aspetta(3)
	eventi.clear()
	await premi("indietro")
	ok("«Cambia account»", ultimo("indietro") == ["indietro"], eventi)
	print("— l'indirizzo del server, come lo si copia")
	for caso: Array in [["localhost:3000", "localhost:3000"], [" http://localhost:4300 ", "localhost:4300"], ["http://192.168.1.5:3000/gioca/", "192.168.1.5:3000"],
			["  Su questo computer:   http://localhost:3000", "localhost:3000"], ["192.168.1.5", "192.168.1.5:3000"], ["HTTPS://Tunnel.example.com/", "https://Tunnel.example.com"],
			["ws://localhost:3000/ws", "localhost:3000"], ["wss://example.com:8443", "https://example.com:8443"], ["[::1]:4000", "[::1]:4000"], ["::1", "[::1]:3000"], ["", ""]]:
		ok("«%s»" % caso[0], Rete.pulisci_indirizzo(caso[0]) == caso[1], Rete.pulisci_indirizzo(caso[0]))
	# la linea misurata (Rete.giro): il valore di mezzo, e i conti che ci si fanno sopra (gli stessi di tools/prove/linea.mjs)
	Rete._misure.clear()
	for ms: float in [110.0, 120.0, 900.0, 118.0, 125.0]:
		Rete._misura(ms)
	ok("la linea è il valore di mezzo: un singhiozzo da solo non conta", Rete.giro == 120.0 and Rete.linea == 120.0, str(Rete.giro))
	ok("un avviso da due secondi si chiude un giro prima, più il margine", Rete.in_tempo(2000.0) == 2000.0 - 120.0 - Rete.MARGINE)
	ok("ma mai prima di metà", Rete.in_tempo(200.0) == 100.0)
	for i in range(7):
		Rete._misura(1500.0)
	ok("una linea pessima si dice com'è, e nei conti vale quattro decimi", Rete.linea == 1500.0 and Rete.giro == 400.0)
	Rete._misure.clear()
	Rete.giro = 0.0
	Rete.linea = 0.0
	ok("senza misura non cambia niente", Rete.in_tempo(2000.0) == 2000.0 and Rete.prima() == 0.0)
	# i fotogrammi (salute.gd): la grafica scende da sé solo se serve, e se nessuno l'ha scelta
	var com_era := [Impostazioni.qualita, Impostazioni.qualita_scelta]
	var gira := func(h: Salute, ms: float, secondi: float) -> void:
		for i in range(int(secondi * 1000.0 / ms)):
			h.senti(ms)
	var nuova := func(scelta: bool) -> Salute:
		Impostazioni.qualita = 2
		Impostazioni.qualita_scelta = scelta
		return Salute.new()
	var h: Salute = nuova.call(false)
	gira.call(h, 9.0, 60.0)
	ok("un computer veloce resta in Alta", Impostazioni.qualita == 2 and h.mezzo == 9.0 and h._da_dire == "")
	h.free()
	h = nuova.call(false)
	gira.call(h, 42.0, 15.0)
	ok("una finestra lenta sola non basta (può essere un momento)", Impostazioni.qualita == 2)
	gira.call(h, 42.0, 9.0)
	ok("due di fila: scende a Media, e ancora non dice niente", Impostazioni.qualita == 1 and h._da_dire == "")
	gira.call(h, 24.0, 15.0)
	ok("è servito: lo dice, coi numeri di prima e di dopo", h._da_dire.contains("Media") and h._da_dire.contains("24 fotogrammi") and h._da_dire.contains("a 42"), h._da_dire)
	gira.call(h, 24.0, 40.0)
	ok("e adesso che va bene sta lì", Impostazioni.qualita == 1)
	h.free()
	h = nuova.call(false)
	gira.call(h, 33.4, 24.0)
	var scesa := Impostazioni.qualita
	gira.call(h, 33.4, 60.0)
	ok("fermo a 30 per un altro motivo: prova, vede che non serve, e torna com'era", scesa == 1 and Impostazioni.qualita == 2 and h._da_dire == "")
	h.free()
	h = nuova.call(true)
	gira.call(h, 60.0, 80.0)
	ok("quella scelta a mano non si tocca", Impostazioni.qualita == 2)
	h.free()
	h = nuova.call(false)
	gira.call(h, 33.4, 24.0)
	Impostazioni.qualita = 0                       # mentre sta provando «Media», chi gioca apre le Impostazioni e sceglie «Bassa»
	Impostazioni.qualita_scelta = true
	gira.call(h, 33.4, 60.0)
	ok("e se la si sceglie mentre sta provando, resta quella scelta", Impostazioni.qualita == 0 and h._da_dire == "")
	h.free()
	Impostazioni.qualita = com_era[0]
	Impostazioni.qualita_scelta = com_era[1]
	Impostazioni.applica()
	Impostazioni.salva()
	var e := Salute.errori("Godot\nSCRIPT ERROR: Invalid call. Nonexistent function 'x' in base 'Nil'.\n   at: _su_fx (res://script/gioco.gd:12)\nERROR: altro\n   at: y\nSCRIPT ERROR: Invalid call. Nonexistent function 'x' in base 'Nil'.\n   at: _su_fx (res://script/gioco.gd:12)\nSCRIPT ERROR: tagliato")
	ok("gli errori di script si leggono dal registro, uguali insieme", e.size() == 2 and e.get("Invalid call. Nonexistent function 'x' in base 'Nil'. — _su_fx (gioco.gd:12)") == 2 and e.get("tagliato") == 1, str(e))
	a.chiudi()
	ok("chiuso: schermata vuota", a.schermata == "")
	await get_tree().create_timer(0.7).timeout
	ok("e niente a schermo", not a.visible and a._corpo.get_child_count() == 0)
	a.porta()
	await aspetta(3)
	ok("si può riaprire", a.visible and a.schermata == "porta")
