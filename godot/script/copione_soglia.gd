extends RefCounted
## I passi con cui un copione guida le schermate d'ingresso, per prove e filmati. Li usano la scena di prova senza server
## (`prova_soglia.gd`, --copione) e il gioco vero (`principale.gd`, --ingresso).
##   attendi N · foto nome · aspetta porta|scelta|creazione [secondi]   (finché la schermata è quella)
##   premi nome-o-testo   (il metadato `nome` del pulsante, oppure un pezzo di ciò che c'è scritto) · scrivi n testo   (campo n, da 0)
##   scheda nome · figura i · gira radianti · vicino 0-1 · gesto attacco|saluto · regno id · nascondi · mostra
## Senza class_name apposta: si prende con preload, così non serve rifare la memoria delle classi.


## Fa un passo; false se non è uno di questi (lo gestisce chi chiama).
static func passo(nodo: Node, soglia: Soglia, accesso: Accesso, cartella: String, cosa: String, resto: String) -> bool:
	match cosa:
		"attendi":
			await nodo.get_tree().create_timer(float(resto)).timeout
		"foto":
			await RenderingServer.frame_post_draw
			nodo.get_viewport().get_texture().get_image().save_png(cartella.path_join(resto + ".png"))
			print("foto: ", resto)
		"aspetta":
			var kv := resto.split(" ", false, 1)
			var fine := Time.get_ticks_msec() + int((float(kv[1]) if kv.size() > 1 else 60.0) * 1000.0)
			while is_instance_valid(accesso) and String(accesso.get("schermata")) != kv[0]:
				if Time.get_ticks_msec() > fine:
					printerr("copione: la schermata «%s» non è arrivata (c'è «%s»)" % [kv[0], accesso.get("schermata")])
					break
				await nodo.get_tree().process_frame
		"premi":
			var b := pulsante(accesso, resto.to_lower())
			if b == null:
				printerr("copione: nessun pulsante «%s»" % resto)
			else:
				if b.toggle_mode:
					b.button_pressed = true
				b.pressed.emit()
		"scrivi":
			var kv := resto.split(" ", false, 1)
			var campi := accesso.find_children("*", "LineEdit", true, false).filter(func(c: LineEdit) -> bool: return c.is_visible_in_tree())
			if int(kv[0]) < campi.size():
				var campo: LineEdit = campi[int(kv[0])]
				campo.text = kv[1] if kv.size() > 1 else ""
				campo.text_changed.emit(campo.text)
			else:
				printerr("copione: il campo %s non c'è" % kv[0])
		"scheda":
			if accesso.has_method("apri_scheda"):
				accesso.call("apri_scheda", resto)
		"figura":
			soglia.scegli(int(resto))
		"gira":
			soglia.gira(float(resto))
		"vicino":
			soglia.avvicina(float(resto) * 2.0 - 1.0)
		"gesto":
			soglia.gesto(resto)
		"regno":
			soglia.regno(resto)
		"nascondi", "mostra":
			accesso.visible = cosa == "mostra"
		_:
			return false
	return true


static func pulsante(da: Node, testo: String) -> BaseButton:
	var trovato: BaseButton = null
	for n in da.find_children("*", "BaseButton", true, false):
		var b := n as BaseButton
		if not b.is_visible_in_tree() or b.disabled:
			continue
		if String(b.get_meta("nome", "")).to_lower() == testo:
			return b
		var scritto := String(b.get("text")) if b is Button else ""
		if trovato == null and (scritto.to_lower().contains(testo) or b.tooltip_text.to_lower().contains(testo)):
			trovato = b
	return trovato
