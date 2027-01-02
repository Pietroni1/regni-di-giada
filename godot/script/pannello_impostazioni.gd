class_name PannelloImpostazioni
extends Finestra
## Le impostazioni in gioco: schermo a sinistra, suoni e comandi a destra. Tutto si vede e si sente subito, e si salva da sé.

const SCALE := [0.85, 1.0, 1.15, 1.3]

var gioco


func _init() -> void:
	super("impostazioni", "Impostazioni", "ingranaggio", 800, "impostazioni")
	posto = Vector2(0.5, 0.40)


func costruisci() -> void:
	var h := Stile.riga(26)
	corpo.add_child(h)
	var sx := Stile.colonna(9)
	var dx := Stile.colonna(9)
	for c: VBoxContainer in [sx, dx]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = 1.0
		h.add_child(c)
	sx.custom_minimum_size.x = 420
	sx.add_child(Pezzi.capitolo("Schermo"))
	_voce(sx, "Grafica", Stile.segmenti(["Bassa", "Media", "Alta"], Impostazioni.qualita, func(i: int) -> void:
		Impostazioni.qualita = i
		Impostazioni.qualita_scelta = true
		_salva()), "Finché non la scegli, scende da sé se il computer non ce la fa")
	_voce(sx, "Finestra", Stile.segmenti(["In finestra", "Schermo intero"], 1 if Impostazioni.schermo_intero else 0, func(i: int) -> void:
		Impostazioni.schermo_intero = i == 1
		_salva()), "Anche col tasto {schermo_intero}")
	_voce(sx, "Grandezza di scritte e riquadri", Stile.segmenti(["85%", "100%", "115%", "130%"], _vicina(Impostazioni.scala), func(i: int) -> void:
		Impostazioni.scala = SCALE[i]
		_salva()
		Impostazioni.scala_interfaccia(true)))
	_voce(sx, "Il cielo dei regni", Stile.segmenti(["Giorno e notte", "Sempre giorno", "Sempre notte"], [1, 2, 0][Impostazioni.stile], func(i: int) -> void:
		Impostazioni.stile = [2, 0, 1][i]
		_salva()
		gioco.cambia_stile()), "Giorno e notte: l'ora del mondo, uguale per tutti. Un giorno dura 48 minuti.")
	_voce(sx, "Sotto la minimappa", Stile.segmenti(["Ora e tempo", "Fotogrammi e linea"], 1 if Impostazioni.fps else 0, func(i: int) -> void:
		Impostazioni.fps = i == 1
		_salva()), "La linea: in quanti millesimi un comando va dal server e torna. Fino a cento non si sente.")
	_voce(sx, "Errori e fotogrammi a chi tiene il server", Stile.segmenti(["Manda", "Non mandare"], 0 if Impostazioni.racconta else 1, func(i: int) -> void:
		Impostazioni.racconta = i == 0
		_salva()), "Servono a riparare il gioco: che cosa si è rotto, e che scheda video hai. Nient'altro")
	dx.add_child(Pezzi.capitolo("Suoni"))
	_voce(dx, "Volume", _livello(Impostazioni.volume, 0.0, 1.0, func(x: float) -> void: Impostazioni.volume = x))
	_voce(dx, "Colpi e tecniche", _livello(Impostazioni.volume_effetti, 0.0, 1.0, func(x: float) -> void: Impostazioni.volume_effetti = x),
			"Anche passi, monete e pulsanti")
	_voce(dx, "Musica", _livello(Impostazioni.volume_musica, 0.0, 1.0, func(x: float) -> void: Impostazioni.volume_musica = x))
	_voce(dx, "Suoni dell'ambiente", _livello(Impostazioni.volume_ambiente, 0.0, 1.0, func(x: float) -> void: Impostazioni.volume_ambiente = x))
	dx.add_child(Stile.spazio(1))
	dx.add_child(Pezzi.capitolo("Comandi"))
	_voce(dx, "Velocità della visuale", _livello(Impostazioni.sensibilita, 0.3, 2.5, func(x: float) -> void: Impostazioni.sensibilita = x))
	_voce(dx, "Bottino che vola da te", Stile.segmenti(["Niente", "Cose comuni", "Tutto"], Impostazioni.bottino, func(i: int) -> void:
		Impostazioni.bottino = i
		_salva()), "Materiali, pozioni, gemme e pezzi comuni. Quello raro aspetta con la sua lanterna")
	_voce(dx, "Numeri dei danni", Stile.segmenti(["Mostra", "Nascondi"], 0 if Impostazioni.numeri_danno else 1, func(i: int) -> void:
		Impostazioni.numeri_danno = i == 0
		_salva()))
	_voce(dx, "Auree e bagliori degli altri", Stile.segmenti(["Di tutti", "Dei compagni", "Di nessuno"], Impostazioni.luci_altri, func(i: int) -> void:
		Impostazioni.luci_altri = i
		_salva()
		gioco.rifai_altri()), "I tuoi si scelgono nel Guardaroba")
	piede.add_child(Stile.pulsante("Tasti", "", func() -> void: gioco.sociale.apri_chiudi("tasti")))
	piede.add_child(Stile.molla())
	var fatto := Stile.pulsante("Fatto", "", chiudi)
	fatto.custom_minimum_size.x = 140
	piede.add_child(fatto)


static func _vicina(v: float) -> int:
	var m := 0
	for i in range(SCALE.size()):
		if absf(float(SCALE[i]) - v) < absf(float(SCALE[m]) - v):
			m = i
	return m


static func _voce(v: VBoxContainer, nome: String, c: Control, aiuto := "") -> void:
	var g := Stile.colonna(3)
	var l := Stile.una_riga(nome, 16, Color(0.86, 0.80, 0.64))
	g.add_child(l)
	g.add_child(c)
	if aiuto != "":
		c.tooltip_text = Tasti.sostituisci(aiuto)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.tooltip_text = Tasti.sostituisci(aiuto)
	v.add_child(g)


## Un cursore con la percentuale accanto (100% = il valore di partenza della sensibilità, il massimo del volume).
static func _livello(valore: float, da: float, a: float, su: Callable) -> HBoxContainer:
	var r := Stile.riga(12)
	var barra := HSlider.new()
	barra.min_value = da * 100.0
	barra.max_value = a * 100.0
	barra.step = 1.0
	barra.value = roundf(valore * 100.0)
	barra.custom_minimum_size.y = 30
	barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(barra)
	var quanto := Stile.una_riga("", 16, Stile.TESTO)
	quanto.custom_minimum_size.x = 50
	quanto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	quanto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(quanto)
	var scrivi := func(x: float) -> void: quanto.text = "%d%%" % int(x) if x > 0.0 else "muto"
	scrivi.call(barra.value)
	barra.value_changed.connect(func(x: float) -> void:
		su.call(x / 100.0)
		scrivi.call(x)
		_salva())
	barra.drag_ended.connect(func(_c: bool) -> void: Suoni.suona("ui_scelta"))
	return r


static func _salva() -> void:
	Impostazioni.applica()
	Impostazioni.salva()
