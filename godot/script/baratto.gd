class_name Baratto
extends Finestra
## Lo scambio fra due giocatori: due colonne uguali, la mia e la sua, con otto oggetti e i tael. Ogni modifica azzera le
## conferme: si chiude solo quando tutte e due sono verdi. Chiudere la finestra annulla lo scambio.

const CASELLE := 8

var gioco
var sociale                                   # Sociale
var stato: Dictionary = {}
var mie: Array = []
var sue: Array = []
var _suo_nome: Label
var _tael: LineEdit
var _suoi_tael: Pezzi.Tael
var _segno := {}                              # "mio" | "suo" → Label
var _conferma: Button


func _init() -> void:
	super("scambio", "Scambio", "baratto", 640)
	posto = Vector2(0.12, 0.35)


func costruisci() -> void:
	var due := Stile.riga(14)
	corpo.add_child(due)
	for lato in ["mio", "suo"]:
		var p := PanelContainer.new()
		p.theme_type_variation = "Riquadro"
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		due.add_child(p)
		var col := Stile.colonna(8)
		p.add_child(col)
		var n := Stile.scritta("Tu dai" if lato == "mio" else "", 20, Stile.ORO_CHIARO)
		col.add_child(n)
		var g := GridContainer.new()
		g.columns = 4
		for k in ["h_separation", "v_separation"]:
			g.add_theme_constant_override(k, 5)
		g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		col.add_child(g)
		for i in range(CASELLE):
			var c := Sociale.CasellaS.new()
			c.indice = i
			c.origine = lato + "_scambio"
			c.proprietario = sociale
			c.custom_minimum_size = Vector2(58, 58)
			g.add_child(c)
			if lato == "mio":
				c.sinistro.connect(sociale._togli_offerta)
				c.destro.connect(sociale._togli_offerta)
				c.azione = func() -> String: return "Clic: riprendilo"
				mie.append(c)
			else:
				c.ferma = true
				sue.append(c)
		var rt := Stile.riga(7)
		rt.custom_minimum_size.y = 40
		col.add_child(rt)
		if lato == "mio":
			var m := Emblemi.Vista.new("moneta", 25)
			m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			rt.add_child(m)
			_tael = LineEdit.new()
			_tael.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_tael.max_length = 10
			_tael.placeholder_text = "Quanti tael?"
			_tael.select_all_on_focus = true
			_tael.text_changed.connect(_solo_cifre)
			_tael.text_submitted.connect(func(_t: String) -> void: _tael.release_focus())
			_tael.focus_exited.connect(_manda_tael)
			rt.add_child(_tael)
		else:
			_suo_nome = n
			_suoi_tael = Pezzi.Tael.new(0, 20)
			rt.add_child(_suoi_tael)
		var s := Segno.new()
		col.add_child(s)
		_segno[lato] = s
	corpo.add_child(Stile.testo("Trascina gli oggetti dalla borsa, o clic destro. Se uno dei due cambia qualcosa, si riconferma.", 16, Stile.TESTO_3, true))
	piede.add_child(Stile.pulsante("Annulla", "", chiudi, "ui_indietro"))
	piede.add_child(Stile.molla())
	_conferma = Stile.pulsante("Conferma", "Grande", func() -> void: Rete.manda({"t": "scambio", "a": "conferma", "v": int(stato.get("v", 0))}))
	piede.add_child(_conferma)
	chiusa.connect(func() -> void:
		if not stato.is_empty():                  # l'ha chiusa chi gioca: lo scambio salta (gli oggetti tornano nelle borse)
			stato = {}
			Rete.manda({"t": "scambio", "a": "annulla"}))


func mostra(m: Dictionary) -> void:
	stato = m
	var con := String(m.get("con", "?"))
	titolo.text = "Scambio con %s" % con
	_suo_nome.text = "%s dà" % con
	var mio: Dictionary = m.get("mio", {})
	var suo: Dictionary = m.get("suo", {})
	for k in range(CASELLE):
		var a: Array = mio.get("o", [])
		var b: Array = suo.get("o", [])
		(mie[k] as Casella).imposta(a[k] if k < a.size() else null)
		(sue[k] as Casella).imposta(b[k] if k < b.size() else null)
	if not _tael.has_focus():
		_tael.text = str(int(mio.get("tael", 0))) if int(mio.get("tael", 0)) > 0 else ""
	_suoi_tael.metti(int(suo.get("tael", 0)))
	var io_si := int(mio.get("ok", 0)) == 1
	(_segno.mio as Segno).metti(io_si, "Hai confermato" if io_si else "Non hai ancora confermato")
	var lui_si := int(suo.get("ok", 0)) == 1
	(_segno.suo as Segno).metti(lui_si, "%s ha confermato" % con if lui_si else "%s non ha ancora confermato" % con)
	_conferma.disabled = io_si
	_conferma.text = "Si aspetta %s" % con if io_si else "Conferma"
	apri()


## Lo scambio è finito (concluso o saltato): si chiude senza annullarlo un'altra volta.
func fine() -> void:
	stato = {}
	_tael.text = ""
	chiudi()


func _solo_cifre(t: String) -> void:
	var o := ""
	for c in t:
		if c >= "0" and c <= "9":
			o += c
	if o != t:
		var q := _tael.caret_column
		_tael.text = o
		_tael.caret_column = maxi(0, q - 1)


func _manda_tael() -> void:
	if stato.is_empty():
		return
	var ho := int(gioco.io.get("tael", 0)) + int(stato.get("mio", {}).get("tael", 0))
	var n := clampi(int(_tael.text), 0, ho)
	_tael.text = str(n) if n > 0 else ""
	if n != int(stato.get("mio", {}).get("tael", 0)):
		Rete.manda({"t": "scambio", "a": "tael", "n": n})


## Confermato (rombo verde pieno) o no.
class Segno:
	extends HBoxContainer
	var _si := false
	var _l: Label
	var _q: Control

	func _init() -> void:
		add_theme_constant_override("separation", 8)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_q = Control.new()
		_q.custom_minimum_size = Vector2(16, 24)
		_q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_q.draw.connect(func() -> void:
			var p := Stile.d_rombo(Vector2(8, 13), 7, 7)
			if _si:
				Stile.d_riempi(_q.get_canvas_item(), p, Color(0.75, 1.0, 0.78), Color(0.22, 0.72, 0.38))
			Stile.d_linea(_q.get_canvas_item(), p, Oggetti.MEGLIO if _si else Stile.TESTO_3, 1.4, true))
		add_child(_q)
		_l = Stile.una_riga("", 16, Stile.TESTO_3)
		add_child(_l)

	func metti(si: bool, cosa: String) -> void:
		_si = si
		_l.text = cosa
		_l.add_theme_color_override("font_color", Oggetti.MEGLIO if si else Stile.TESTO_3)
		_q.queue_redraw()
