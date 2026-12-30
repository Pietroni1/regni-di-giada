class_name ForziereCasata
extends Finestra
## Il forziere della casata, dalla Vecchia Ume: caselle in comune (crescono col grado), i tael, e il registro di chi ha messo e chi ha preso. Si trascina come il deposito; si chiude da sé
## allontanandosi (casata.gd).

var casata: Casata
var gioco
var slot: Array = []
var _griglia: GridContainer
var _caselle: Array = []
var _registro: RichTextLabel
var _tael: Pezzi.Tael
var _quanti: LineEdit
var _posti: Label
var _avviso: Label


func _init() -> void:
	super("forziere_casata", "Forziere della casata", "forziere", 760)
	posto = Vector2(0.06, 0.40)


func costruisci() -> void:
	var h := Stile.riga(14)
	corpo.add_child(h)
	var a := Stile.colonna(8)
	h.add_child(a)
	_griglia = GridContainer.new()
	_griglia.columns = 8
	for k in ["h_separation", "v_separation"]:
		_griglia.add_theme_constant_override(k, 5)
	a.add_child(_griglia)
	_avviso = Stile.testo("", 16, Stile.TESTO_3)
	a.add_child(_avviso)
	var b := PanelContainer.new()
	b.theme_type_variation = "Riquadro"
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b)
	var v := Stile.colonna(4)
	b.add_child(v)
	v.add_child(Pezzi.capitolo("Chi ha messo, chi ha preso", Stile.ORO, 17))
	_registro = RichTextLabel.new()
	_registro.bbcode_enabled = true
	_registro.scroll_following = false
	_registro.custom_minimum_size = Vector2(286, 250)
	_registro.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_registro.add_theme_font_size_override("normal_font_size", 15)
	_registro.add_theme_color_override("default_color", Stile.TESTO_2)
	v.add_child(_registro)
	_tael = Pezzi.Tael.new(0, 19, true)
	piede.add_child(_tael)
	_quanti = LineEdit.new()
	_quanti.placeholder_text = "Tael"
	_quanti.custom_minimum_size.x = 92
	_quanti.max_length = 9
	piede.add_child(_quanti)
	piede.add_child(Stile.pulsante("Versa", "Piccolo", func() -> void: _muovi("versa")))
	piede.add_child(Stile.pulsante("Preleva", "Piccolo", func() -> void: _muovi("preleva")))
	piede.add_child(Stile.molla())
	_posti = Stile.una_riga("", 16, Stile.TESTO_3)
	piede.add_child(_posti)
	piede.add_child(Stile.pulsante("Ordina", "Piccolo", func() -> void: casata.manda({"a": "ordina"})))
	piede.visible = true


func _muovi(che: String) -> void:
	var n := int(_quanti.text.replace(".", "").strip_edges())
	if n <= 0:
		_quanti.grab_focus()
		return
	casata.manda({"a": che, "n": n})
	_quanti.text = ""


func mostra(m: Dictionary) -> void:
	slot = m.get("slots", [])
	while _caselle.size() < slot.size():
		var c := Sociale.CasellaS.new()
		c.indice = _caselle.size()
		c.origine = "cas"
		c.proprietario = casata
		c.azione = func() -> String: return "Clic destro: prendilo"
		c.destro.connect(func(i: int) -> void:
			if i < slot.size() and slot[i] is Dictionary:
				casata.manda({"a": "prendi", "s": i})
				Suoni.suona("ui_scelta"))
		_griglia.add_child(c)
		_caselle.append(c)
	var pieni := 0
	for i in _caselle.size():
		var s = slot[i] if i < slot.size() else null
		(_caselle[i] as Control).visible = i < slot.size()
		(_caselle[i] as Casella).imposta(s)
		pieni += 1 if s is Dictionary else 0
	_posti.text = "%d / %d" % [pieni, slot.size()]
	_posti.add_theme_color_override("font_color", Oggetti.PEGGIO if pieni >= slot.size() else Stile.TESTO_3)
	_tael.metti(int(m.get("tes", 0)))
	_avviso.text = "" if int(m.get("puo", 1)) == 1 else "Il capo ha dato le chiavi agli anziani: tu puoi mettere, non prendere."
	if int(m.get("att", 0)) > 0:
		_avviso.text = "Ume tiene da parte altre cose: arrivano quando c'è posto."
	_avviso.visible = _avviso.text != ""
	var r := ""
	var reg: Array = m.get("reg", [])
	for i in range(reg.size() - 1, -1, -1):
		var v: Dictionary = reg[i]
		var mette := String(v.a) == "+"
		var cosa := ("%s tael" % Pezzi.migliaia(int(v.q))) if String(v.c) == "tael" else "%s%s%s" % [v.c, " +%d" % int(v.u) if v.has("u") else "", " ×%d" % int(v.q) if int(v.q) > 1 else ""]
		r += "[color=#8f8574]%s[/color]  [color=%s]%s[/color] %s [color=#e8dcc0]%s[/color]\n" % [quando(float(v.t)), "#8fd6a0" if mette else "#e0a070", v.n, "mette" if mette else "prende", cosa]
	_registro.text = r if r != "" else "Ancora niente."
	var nuova := not visible
	apri()
	if nuova:
		gioco.hud.finestre.inventario.apri()
		davanti()
		gioco.hud.finestre.aggiorna()


## «oggi 21:40», «ieri», «lun 28».
static func quando(ms: float) -> String:
	var fuso := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var t := int(ms / 1000.0) + fuso
	var adesso := int(Time.get_unix_time_from_system()) + fuso
	var d := Time.get_datetime_dict_from_unix_time(t)
	var giorni := adesso / 86400 - t / 86400
	if giorni <= 0:
		return "%02d:%02d" % [d.hour, d.minute]
	if giorni == 1:
		return "ieri"
	return "%s %d" % [["dom", "lun", "mar", "mer", "gio", "ven", "sab"][int(d.weekday)], d.day]
