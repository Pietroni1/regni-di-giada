extends Node3D
## Banco di prova di accesso, scelta e creazione del personaggio, senza server.
##   godot --path godot res://scene/soglia.tscn --fixed-fps 30 -- --schermata=porta|scelta|creazione [--foto=x.png]
##     [--quanti=4]          personaggi nell'elenco della scelta (0 = account vuoto)   [--scelto=1]
##     [--classe=ombra --sesso=f --regno=drago --grado=3 --asp={"cap":"coda"}]    la figura della creazione
##     [--scheda=volto]      apre quella scheda della creazione (nome deciso da accesso.gd, `Accesso.apri_scheda`)
##     [--posa=figura|volto|schiera|porta] [--giro=0.6] [--senza=1]   solo la scena, senza pannelli
##     [--varco=0.5]         la visuale a metà dell'attraversamento dell'anello
##     [--dopo=2.5]          secondi di gioco prima della foto
##     [--copione="attendi 2;scelta 1;attendi 1;premi Nuovo;scheda volto;foto x" --cartella=DIR]   passi in fila, per prove e
##                           filmati (con --write-movie); alla fine si chiude. I passi: `copione_soglia.gd` e, solo qui, `_passo`.
##     [--avviso=testo]      un messaggio d'errore      [--velo=0.4 --dove="Selva dei Mille Steli"]  il velo del caricamento a quel punto
##     [--schermata=velo --velo=0.7 "--copione=dove Selva dei Mille Steli;attendi 1.2;foto selva"]   il velo da solo, leggero
##     [--antico=0]          com'era prima dello stile antico (di suo è acceso, come nel gioco)
##     [--musica=1]          tema e ambiente della soglia, come nel gioco (di solito zitti: i filmati si girano a pezzi e la
##                           musica si mette sotto dopo averli uniti)

const Copione := preload("res://script/copione_soglia.gd")

var _arg := {}
var _t := 0.0
var soglia: Soglia
var accesso: Accesso
var velo: Velo


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var kv := a.substr(2).split("=", true, 1)
			_arg[kv[0]] = kv[1]
	Antico.modo = int(_arg.get("antico", "1"))                 # come principale.gd: l'ingresso si vede nello stile in cui si gioca
	Antico.traduci_tutti(Antico.acceso())
	if String(_arg.get("schermata", "")) == "velo":            # solo il velo, senza la scena (leggero)
		_velo_subito()
		_copione()
		return
	soglia = Soglia.crea()
	add_child(soglia)
	accesso = Accesso.new()
	accesso.soglia = soglia
	add_child(accesso)
	for g in ["accedi", "solo", "gioca", "crea", "cambia_aspetto", "elimina", "indietro"]:      # si vede nel registro che cosa chiederebbe al gioco
		_ascolta(g)
	if _arg.has("quanti") or String(_arg.get("schermata", "porta")) != "porta":
		soglia.schiera(finti(int(_arg.get("quanti", "4"))), int(_arg.get("scelto", "0")))
	var classe := String(_arg.get("classe", "lama"))
	var donna := String(_arg.get("sesso", "m")) == "f"
	match String(_arg.get("schermata", "porta")):
		"scelta":
			var l := finti(int(_arg.get("quanti", "4")))
			accesso.scelta(l, 4, int(l[int(_arg.get("scelto", "0"))].id) if not l.is_empty() else 0)
			soglia.posa("schiera" if not l.is_empty() else "figura", 0.0)      # senza personaggi si è già alla creazione
		"creazione":
			var info := {"cls": classe, "kd": String(_arg.get("regno", "fenice")), "sx": "f" if donna else "m", "asp": Aspetto.di_classe(classe, donna)}
			if _arg.has("asp"):
				(info.asp as Dictionary).merge(JSON.parse_string(String(_arg.asp)), true)
			info.merge(Soglia.vesti(classe, int(_arg.get("grado", "0"))))
			accesso.creazione(info)
			soglia.posa("figura", 0.0)
			if _arg.has("scheda") and accesso.has_method("apri_scheda"):
				accesso.call("apri_scheda", String(_arg.scheda))
		_:
			accesso.porta()
			soglia.posa("porta", 0.0)
	if _arg.has("posa"):
		if String(_arg.posa) in ["figura", "volto"] and soglia.modella_p == null:
			var info := {"cls": classe, "kd": String(_arg.get("regno", "fenice")), "sx": "f" if donna else "m", "asp": Aspetto.di_classe(classe, donna)}
			info.merge(Soglia.vesti(classe, int(_arg.get("grado", "0"))))
			soglia.modella(info)
		soglia.posa(String(_arg.posa), 0.0)
	if _arg.has("regno"):
		soglia.regno(String(_arg.regno))
	if _arg.has("giro"):
		soglia.giro(float(_arg.giro))
	if _arg.has("senza"):
		accesso.visible = false
		soglia.margini(0.0, 0.0)
	if _arg.has("avviso"):
		accesso.avviso(String(_arg.avviso))
	if _arg.has("velo"):
		_velo_subito()
	if _arg.has("musica"):
		Suoni.musica("tema_soglia", 4.0)
		Suoni.fondo("ambiente_soglia", 3.0)
	if _arg.has("copione"):
		_copione()


func _velo_subito() -> void:
	velo = Velo.new()
	velo.luogo = String(_arg.get("dove", ""))
	add_child(velo)
	velo.mostra(true)
	velo.avanza(float(_arg.get("velo", "0.7")), "I villaggi accendono le lanterne")


## Quattro personaggi finti, uno per classe, con aspetto ed equipaggiamento diversi (voci come nel messaggio `chars`).
static func finti(quanti: int) -> Array:
	var chi := [["Kaede", "lama", "fenice", "m", 52, 4, "Vestigia del Trono Vuoto"], ["Ombrina", "ombra", "tigre", "f", 37, 3, "Selva dei Mille Steli"],
			["Falco", "mietitore", "drago", "m", 21, 2, "Altopiano delle Spade Spezzate"], ["Ossana", "negromante", "fenice", "f", 6, 1, "Borgo delle Braci"]]
	var o := []
	for i in range(mini(quanti, chi.size())):
		var c: Array = chi[i]
		var v := {"id": i + 1, "name": c[0], "cls": c[1], "kd": c[2], "sx": c[3], "lvl": c[4], "asp": Aspetto.di_classe(c[1], c[3] == "f"),
				"via": null, "ti": null, "zona": c[6], "ult": 1.0 + (4 - i) * 1000.0, "wu": [12, 9, 7, 0][i], "wr": 2, "bu": [12, 9, 7, 0][i], "br": 2, "hu": 0, "hr": 0, "h": null, "f": null}
		v.merge(Soglia.vesti(c[1], c[5]))
		o.append(v)
	return o


func _ascolta(g: String) -> void:
	var quanti := 0
	for v in accesso.get_signal_list():
		if v.name == g:
			quanti = (v.args as Array).size()
	var su := func(a = null, b = null, x = null, d = null) -> void: print("segnale: ", g, " ", [a, b, x, d].slice(0, quanti))
	accesso.connect(g, su)


func _copione() -> void:
	for riga in String(_arg.copione).split(";"):
		var p := riga.strip_edges().split(" ", false, 1)
		if p.size() > 0:
			await _passo(p[0], p[1] if p.size() > 1 else "")
	_arg.erase("copione")
	_t = 99.0          # e adesso la foto di --foto, se c'è, poi si chiude
	if not _arg.has("foto"):
		get_tree().quit()


## I passi che valgono solo nella scena di prova: porta · scelta [quale] · creazione [{…}] · varca · velo 0.4 testo · dove luogo ·
## togli_velo
## · attesa [testo] (senza testo finisce) · avviso testo · solo (come se ci fosse il server interno)
## · tasto nome [maiusc] (Tab, Enter, Escape, Left…) · clic x y [doppio] · trascina x1 y1 x2 y2 · puntatore x y (misure 1600×900)
func _passo(cosa: String, resto: String) -> void:
	match cosa:
		"porta":
			accesso.porta()
		"scelta":
			var l := finti(int(_arg.get("quanti", "4")))
			accesso.scelta(l, 4, int(l[clampi(int(resto), 0, l.size() - 1)].id) if not l.is_empty() else 0)
		"creazione":
			accesso.creazione(JSON.parse_string(resto) if resto != "" else {})
		"varca":
			accesso.chiudi()
			soglia.varca()
			await soglia.varcata
		"velo":
			var kv := resto.split(" ", false, 1)
			if velo == null:
				velo = Velo.new()
				add_child(velo)
				velo.mostra()
			velo.avanza(float(kv[0]), kv[1] if kv.size() > 1 else "")
		"dove":
			velo.dove(resto)
		"togli_velo":
			if velo != null:
				velo.togli()
				velo = null
		"attesa":
			accesso.in_attesa(resto != "", resto)
		"avviso":
			accesso.avviso(resto)
		"solo":
			Solo._cartella = "prova"
			accesso._modo = ""
			accesso.porta()
		"tasto":
			var n := resto.split(" ", false)
			for giu in [true, false]:
				var k := InputEventKey.new()
				k.keycode = OS.find_keycode_from_string(n[0])
				k.physical_keycode = k.keycode
				k.shift_pressed = n.has("maiusc")
				k.pressed = giu
				Input.parse_input_event(k)
				await get_tree().process_frame
		"clic", "trascina", "puntatore":
			var n := resto.split_floats(" ", false)
			_mouse(cosa, n, resto.contains("doppio"))
			await get_tree().process_frame
		_:
			if not await Copione.passo(self, soglia, accesso, String(_arg.get("cartella", ".")), cosa, resto):
				printerr("copione: passo sconosciuto «%s»" % cosa)


func _mouse(cosa: String, n: PackedFloat64Array, doppio: bool) -> void:
	var t := get_viewport().get_screen_transform()              # dalle misure logiche ai punti della finestra
	var a := t * Vector2(n[0], n[1])
	var m := InputEventMouseMotion.new()
	m.position = a
	Input.parse_input_event(m)
	if cosa == "puntatore":
		return
	var b := InputEventMouseButton.new()
	b.button_index = MOUSE_BUTTON_LEFT
	b.position = a
	b.pressed = true
	b.double_click = doppio
	Input.parse_input_event(b)
	if cosa == "trascina":
		var f := t * Vector2(n[2], n[3])
		for i in range(1, 9):
			var q := InputEventMouseMotion.new()
			q.position = a.lerp(f, i / 8.0)
			q.relative = (f - a) / 8.0
			q.button_mask = MOUSE_BUTTON_MASK_LEFT
			Input.parse_input_event(q)
		a = f
	var s := b.duplicate() as InputEventMouseButton
	s.position = a
	s.pressed = false
	Input.parse_input_event(s)


func _process(dt: float) -> void:
	_t += dt
	if _arg.has("varco") and _t > 0.3 and soglia._varco < 0.0:
		soglia.varca()
	if _arg.has("varco") and soglia._varco >= float(_arg.varco):
		_t = 99.0
	if _arg.has("foto") and not _arg.has("copione") and _t >= float(_arg.get("dopo", "2.0")):
		var dove := String(_arg.foto)
		_arg.erase("foto")
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dove)
		print("foto: ", dove)
		get_tree().quit()
