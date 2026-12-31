class_name Borsa
extends Finestra
## La borsa (I): le caselle, quello che si può fare con l'oggetto scelto, tael e spazio libero.
## Un clic sceglie (un secondo clic su un'altra casella sposta), il destro usa; si trascina dappertutto.

const COLONNE := 9

var gioco
var fin                                       # Finestre
var caselle: Array = []
var tael: Pezzi.Tael
var ordina: Button
var _posti: Label
var _striscia: PanelContainer
var _suggerimento: Label
var _riga: HBoxContainer
var _nome: Label
var _usa: Button
var _mostra: Button
var _getta: Button
var _tasti: HBoxContainer
var _firma := ""


func _init() -> void:
	super("inventario", "Borsa", "borsa", 508, "inventario")
	posto = Vector2(0.97, 0.62)


func costruisci() -> void:
	var g := GridContainer.new()
	g.columns = COLONNE
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 5)
	corpo.add_child(g)
	for i in range(int(Dati.costanti.INV_SIZE)):
		var c := Casella.new()
		c.indice = i
		c.finestre = fin
		c.sinistro.connect(fin.clic_borsa)
		c.destro.connect(fin.destro_borsa)
		c.azione = func() -> String: return fin.che_fa_il_destro(i)
		g.add_child(c)
		caselle.append(c)
	# l'oggetto scelto e che cosa farne
	_striscia = PanelContainer.new()
	_striscia.theme_type_variation = "Riquadro"
	_striscia.custom_minimum_size = Vector2(0, 126)
	corpo.add_child(_striscia)
	var v := Stile.colonna(7)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_striscia.add_child(v)
	_suggerimento = Stile.testo("Trascina per spostare, indossare o mettere nella barra. Il tasto destro usa, indossa o vende. Gemme e pergamene: lasciale cadere su un'arma o un'armatura.", 16, Stile.TESTO_3, true)
	v.add_child(_suggerimento)
	_nome = Stile.scritta("", 20)
	_nome.clip_text = true
	_nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(_nome)
	_riga = Stile.riga(8)
	v.add_child(_riga)
	_usa = Stile.pulsante("Usa", "Piccolo", func() -> void:
		if fin.scelta >= 0:
			fin.destro_borsa(fin.scelta))
	_mostra = Stile.pulsante("Mostra in chat", "Piccolo", func() -> void:
		if fin.scelta >= 0:
			gioco.sociale.link_inventario(fin.scelta))
	_getta = Pezzi.sicuro("Getta", "Piccolo", "Getta davvero", func() -> void:
		if fin.scelta >= 0:
			Rete.manda({"t": "drop", "i": fin.scelta})
			fin.scelta = -1)
	for b: Button in [_usa, _mostra, _getta]:
		_riga.add_child(b)
	_tasti = Stile.riga(4)
	v.add_child(_tasti)
	_tasti.add_child(Stile.una_riga("Nella barra:", 16, Stile.TESTO_2))
	for i in range(int(Dati.costanti.QB_SIZE)):
		var n := i
		var b := Stile.pulsante("", "Piccolo", func() -> void:
			var s = fin.oggetto(fin.scelta)
			if s != null:
				Rete.manda({"t": "qb", "i": n, "v": {"k": "i", "id": s.id}}))
		b.custom_minimum_size = Vector2(36, 32)
		Tasti.registra(b, "{barra_%d}" % (i + 1))
		_tasti.add_child(b)
	# in fondo
	tael = Pezzi.Tael.new(0, 19, true)
	piede.add_child(tael)
	piede.add_child(Stile.molla())
	_posti = Stile.una_riga("", 16, Stile.TESTO_3)
	piede.add_child(_posti)
	ordina = Stile.pulsante("Ordina", "Piccolo", func() -> void: Rete.manda({"t": "ordina"}))
	ordina.tooltip_text = "Raggruppa le pile e mette in fila armi, armature, pozioni, gemme e materiali."
	piede.add_child(ordina)
	aperta.connect(aggiorna)


func aggiorna() -> void:
	if not visible or gioco == null:
		return
	var inv: Array = gioco.inv.get("inv", [])
	var pieni := 0
	for i in range(caselle.size()):
		var s = inv[i] if i < inv.size() else null
		if s is Dictionary:
			pieni += 1
		(caselle[i] as Casella).imposta(s, i == fin.scelta)
	tael.metti(int(gioco.io.get("tael", 0)))
	_posti.text = "%d / %d" % [pieni, caselle.size()]
	_posti.add_theme_color_override("font_color", Oggetti.PEGGIO if pieni >= caselle.size() else Stile.TESTO_3)
	# il confronto con quello che si indossa cambia anche se la casella è la stessa
	var firma := JSON.stringify([gioco.inv.get("eq"), gioco.io.get("lvl")])
	if firma != _firma:
		_firma = firma
		for c: Casella in caselle:
			c.queue_redraw()
	var s = fin.oggetto(fin.scelta)
	_suggerimento.visible = s == null
	_riga.visible = s != null
	_nome.visible = s != null
	var nella_barra := s != null and Oggetti.tipo(s) in ["potion", "scroll"]
	_tasti.visible = nella_barra
	if s == null:
		return
	_nome.text = Oggetti.nome(s)
	_nome.add_theme_color_override("font_color", Oggetti.colore(s).lerp(Color.WHITE, 0.18))
	var fa: String = fin.che_fa_il_destro(fin.scelta)
	_usa.visible = fa != ""
	_usa.text = fa.trim_prefix("Clic destro: ").capitalize() if fa != "" else ""
	_usa.text = _usa.text.left(1) + _usa.text.substr(1).to_lower()
