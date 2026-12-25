class_name MenuGioco
extends Finestra
## Il menu di Esc. Uscendo da una Prova non finita prima dice che cosa costa: serve un secondo clic.

var gioco
var fin                                       # Finestre
var _costo: Label
var _verso := ""


func _init() -> void:
	super("menu", "Regni di Giada", "ingranaggio", 330)
	posto = Vector2(0.5, 0.42)


func costruisci() -> void:
	corpo.add_theme_constant_override("separation", 7)
	_voce("Riprendi", "", "avanti", chiudi)
	_voce("Impostazioni", "impostazioni", "ingranaggio", func() -> void: _al_posto(fin.impostazioni))
	_voce("Tasti", "", "tastiera", func() -> void:
		chiudi()
		gioco.sociale.apri_chiudi("tasti"))
	_voce("Comandi e aiuto", "aiuto", "aiuto", func() -> void: _al_posto(fin.aiuto))
	_voce("Prova tutto", "prova_tutto", "bussola", func() -> void: _al_posto(fin.provatutto))
	var solo_gm := corpo.get_child(-1) as Control
	solo_gm.visible = false
	aperta.connect(func() -> void: solo_gm.visible = gioco.gm)
	corpo.add_child(Stile.Fregio.new(7.0, Color(Stile.ORO, 0.45)))
	_voce("Cambia personaggio", "", "volto", func() -> void: _lascia("personaggio"))
	_voce("Esci dal gioco", "", "esci", func() -> void: _lascia("gioco"))
	_costo = Stile.testo("", 16, Color(1.0, 0.76, 0.48), true)
	_costo.visible = false
	corpo.add_child(_costo)
	chiusa.connect(func() -> void:
		_costo.visible = false
		_verso = "")


func _voce(cosa: String, azione: String, emblema: String, su: Callable) -> void:
	var b := Stile.pulsante("", "Voce", su)
	b.custom_minimum_size.y = 44
	corpo.add_child(b)
	var h := Stile.riga(12)
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 12
	h.offset_right = -12
	b.add_child(h)
	var e := Emblemi.Vista.new(emblema, 24)
	e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(e)
	var l := Stile.scritta(cosa, 20, Stile.TESTO)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	if azione != "":
		var t := Stile.una_riga("", 15, Stile.TESTO_3)
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		Tasti.registra(t, "{%s}" % azione)
		h.add_child(t)


func _al_posto(f: Finestra) -> void:
	chiudi()
	f.apri()


func _lascia(dove: String) -> void:
	if gioco.cripta != null and int(gioco.prova.get("done", 0)) == 0 and _verso != dove:
		_verso = dove
		_costo.text = "La Prova continua senza di te: con questo personaggio puoi rientrarci entro 5 minuti. Premi ancora per uscire." \
				if (gioco.prova.get("chi", []) as Array).size() > 1 else "Sei nella Prova da solo: se esci si chiude e il Sigillo scende di uno. Premi ancora per uscire."
		_costo.visible = true
		return
	chiudi()
	if dove == "gioco":
		get_tree().quit()
		return
	var avvio := get_tree().current_scene
	if avvio != null and avvio.has_method("cambia_personaggio"):
		avvio.call_deferred("cambia_personaggio")
