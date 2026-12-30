class_name Mercato
extends Finestra
## Il Mercato delle Lanterne (server/mercato.js, note/mercato.md): si apre da un banco qualunque o dalla Banditrice Nao. Tre pagine: i banchi di chi gioca, i forestieri di oggi (che vendono e
## cercano), e le tue cose: quello che hai in vendita e la cassa. Qui si mostra e si chiede: decide il server.

const TIPI := ["Tutto", "Armi", "Vesti", "Materiali"]
const SACCHETTO := 200                       # il numero con cui il server chiama i sacchetti di Tre Monete

var gioco
var fin                                       # Finestre
var png := 0
var stato := {}                               # ultimo messaggio `merc`
var _pagine: HBoxContainer
var _pagina := 0
var _banchi: VBoxContainer
var _forestieri: VBoxContainer
var _tue: VBoxContainer
var _cerca: LineEdit
var _tipo := 0
var _elenco: VBoxContainer
var _quale := ""                              # il forestiero che si sta guardando
var _palco: Palco
var _fo_dentro: VBoxContainer
var _vendo := -1                              # casella della borsa scelta per la vendita
var _vendo_s = null
var _posa: Sociale.CasellaS
var _posa_nome: Label
var _posa_dice: Label
var _quanti: LineEdit
var _prezzo: LineEdit
var _metti: Button
var _miei: VBoxContainer
var _cassa: VBoxContainer
var _saldo: Pezzi.Tael
var _nota: Label


func _init() -> void:
	super("mercato", "Mercato delle Lanterne", "moneta", 790)
	posto = Vector2(0.05, 0.40)


func costruisci() -> void:
	_pagine = Stile.segmenti(["I banchi", "I forestieri", "Le tue cose"], 0, vai_a)
	corpo.add_child(_pagine)
	_banchi = Stile.colonna(8)
	corpo.add_child(_banchi)
	var h := Stile.riga(10)
	_banchi.add_child(h)
	_cerca = LineEdit.new()
	_cerca.placeholder_text = "Cerca una cosa o un nome"
	_cerca.max_length = 30
	_cerca.clear_button_enabled = true
	_cerca.custom_minimum_size.x = 270
	_cerca.text_changed.connect(func(_t: String) -> void: _riempi_banchi())
	h.add_child(_cerca)
	var tipi := Stile.segmenti(TIPI, 0, func(i: int) -> void:
		_tipo = i
		_riempi_banchi())
	tipi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(tipi)
	_elenco = Stile.colonna(5)
	_banchi.add_child(_elenco)
	_forestieri = Stile.colonna(10)
	corpo.add_child(_forestieri)
	_tue = Stile.colonna(10)
	corpo.add_child(_tue)
	_fai_vendita()
	_saldo = Pezzi.Tael.new(0, 19, true)
	piede.add_child(_saldo)
	piede.add_child(Stile.molla())
	_nota = Stile.una_riga("", 16, Stile.TESTO_3)
	piede.add_child(_nota)
	Rete.su("merc", func(m: Dictionary) -> void: gioco.hud.finestre.servizio(m, "Al mercato", self, func() -> void: mostra(m)))
	Rete.su("mercok", _fatto)


func manda(m: Dictionary) -> void:
	m["t"] = "merc"
	m["npc"] = png
	Rete.manda(m)


## Il server ha mandato lo stato: se la finestra era chiusa si apre sulla pagina di chi si è cliccato.
func mostra(m: Dictionary) -> void:
	var nuova := not visible or png != int(m.npc)
	png = int(m.npc)
	stato = m
	if nuova:
		var chi := String(m.get("chi", ""))
		var suo := _forestiero(chi)
		_cerca.text = ""
		_vendo = -1
		if not suo.is_empty():
			_quale = chi
			_pagina = 1
		elif chi == String(gioco.me.nome):
			_pagina = 2
		elif chi != "":
			_cerca.text = chi
			_pagina = 0
		else:
			var e = gioco.ents.get(png)          # un banco vuoto: ci si può mettere le proprie cose
			_pagina = 2 if e != null and String(e.info.get("role", "")) == "banco" else 0
		apri()
		vai_a(_pagina)
		davanti()
	else:
		aggiorna()


func vai_a(quale: int) -> void:
	_pagina = quale
	(_pagine.get_child(quale) as Button).button_pressed = true
	if quale == 2 and gioco != null:
		gioco.hud.finestre.inventario.apri()          # per trascinarci le cose
		davanti()
		gioco.hud.finestre.aggiorna()
	aggiorna()


func _process(_dt: float) -> void:
	if not visible or png == 0 or gioco == null or gioco.me == null:
		return
	var e = gioco.ents.get(png)
	if e == null or Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() > 11.0:          # ci si è allontanati
		png = 0
		chiudi()


func aggiorna() -> void:
	if not visible or stato.is_empty():
		return
	_banchi.visible = _pagina == 0
	_forestieri.visible = _pagina == 1
	_tue.visible = _pagina == 2
	_saldo.metti(int(gioco.io.get("tael", 0)))
	var cassa: Dictionary = stato.io
	var aspetta := int(cassa.tael) > 0 or not (cassa.ogg as Array).is_empty()
	(_pagine.get_child(2) as Button).text = "Le tue cose  ◆" if aspetta else "Le tue cose"          # oro: c'è qualcosa da ritirare
	match _pagina:
		0:
			_nota.text = "Si vende da «Le tue cose»"
			_riempi_banchi()
		1:
			_nota.text = "Domani ne arrivano altri"
			_riempi_forestieri()
		2:
			_nota.text = "Gabella %s%% sul venduto%s" % [String.num(float(stato.gab), 1 if fmod(float(stato.gab), 1.0) > 0.0 else 0).replace(".", ","), ", metà grazie alla casata" if float(stato.gab) < float(Dati.gioco.MERCATO.gabella) else ""]
			_riempi_tue()
	_sistema.call_deferred()


# ------------------------------------------------------------------ i banchi
static func _genere(s: Dictionary) -> int:
	var t := Oggetti.tipo(s)
	return 1 if t == "weapon" else (2 if t in ["head", "body", "feet"] else 3)


func _riempi_banchi() -> void:
	Finestre.svuota(_elenco)
	var q := _cerca.text.strip_edges().to_lower()
	var l: Array = (stato.v as Array).filter(func(v: Dictionary) -> bool:
		if not Dati.ITEMS.has(String(v.it.id)) or (_tipo > 0 and _genere(v.it) != _tipo):
			return false
		return q == "" or Oggetti.nome(v.it).to_lower().contains(q) or String(v.n).to_lower().contains(q))
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ga := _genere(a.it)
		var gb := _genere(b.it)
		if ga != gb:
			return ga < gb
		var ua := Oggetti.impedimento(a.it) == ""          # quello che si può usare, prima
		var ub := Oggetti.impedimento(b.it) == ""
		if ua != ub:
			return ua
		if ga == 3 and String(a.it.id) != String(b.it.id):
			return Oggetti.nome(a.it) < Oggetti.nome(b.it)
		var la := int(Dati.ITEMS[String(a.it.id)].get("lvl", 0))
		var lb := int(Dati.ITEMS[String(b.it.id)].get("lvl", 0))
		return la > lb if ga < 3 and la != lb else float(a.p) < float(b.p))
	if l.is_empty():
		_elenco.add_child(Stile.testo("Nessuno vende niente, per ora. Il primo banco vuoto può essere il tuo: metti in vendita una cosa da «Le tue cose», e resta lì anche quando te ne vai."
				if (stato.v as Array).is_empty() else "Niente che somigli a questo.", 17, Stile.TESTO_2, true))
		return
	for v: Dictionary in l:
		_elenco.add_child(_merce(v))


func _merce(v: Dictionary) -> Control:
	var s: Dictionary = v.it
	var n := int(s.get("n", 1))
	var p := Bottega.Voce.new()
	p.custom_minimum_size = Vector2(0, 58)
	p.oggetto = s
	var h := Stile.riga(12)
	p.add_child(h)
	h.add_child(PaginaCofani.Cosa.new(s, 42.0))
	var c := Stile.colonna(-1)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	var nome := Stile.scritta(Oggetti.nome(s) + (" ×%d" % n if n > 1 else ""), 18, Oggetti.colore(s) if Oggetti.da_indossare(s) else Stile.TESTO)
	nome.clip_text = true
	nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c.add_child(nome)
	var voci := [["Tuo" if int(v.get("mio", 0)) == 1 else "Da %s" % v.n, Stile.ORO if int(v.get("mio", 0)) == 1 else Stile.TESTO_3]]
	var no := Oggetti.impedimento(s)
	if no != "":
		voci.append([no, Oggetti.PEGGIO])
	elif Oggetti.da_indossare(s):
		var dif := Oggetti.differenze(s)
		for k in dif:
			var d := int(dif[k])
			if d != 0:
				voci.append(["%s %d %s" % ["▲" if d > 0 else "▼", absi(d), String(Oggetti.VALORI[k]).to_lower()], Oggetti.MEGLIO if d > 0 else Oggetti.PEGGIO])
				break
	c.add_child(Pezzi.puntini(voci, 15))
	var t := Pezzi.Tael.new(0, 17)
	t.dopo = "  l'uno" if n > 1 else ""
	t.metti(int(v.p), int(gioco.io.get("tael", 0)) >= int(v.p))
	h.add_child(t)
	if int(v.get("mio", 0)) == 1:
		h.add_child(Stile.pulsante("Riprendi", "Piccolo", func() -> void: manda({"a": "togli", "id": int(v.id)})))
		return p
	var b := Stile.pulsante("Compra", "Piccolo", func() -> void: _compra(v), "")
	b.disabled = int(gioco.io.get("tael", 0)) < int(v.p)
	h.add_child(b)
	return p


func _compra(v: Dictionary) -> void:
	var puo := mini(int(v.it.get("n", 1)), int(float(gioco.io.get("tael", 0)) / maxf(1.0, float(v.p))))
	gioco.sociale._chiedi_quantita("Quanti? %s tael l'uno" % Pezzi.migliaia(int(v.p)), puo, func(n: int) -> void: manda({"a": "compra", "id": int(v.id), "n": n, "p": int(v.p)}))


# ------------------------------------------------------------------ i forestieri
func _forestiero(id: String) -> Dictionary:
	for f: Dictionary in stato.get("foresti", []):
		if String(f.id) == id:
			return f
	return {}


func _riempi_forestieri() -> void:
	var tutti: Array = stato.foresti
	if tutti.is_empty():
		return
	if _forestiero(_quale).is_empty():
		_quale = String(tutti[0].id)
	if _fo_dentro == null:
		_fo_dentro = Stile.colonna(10)
		_forestieri.add_child(_fo_dentro)
	Finestre.svuota(_fo_dentro)
	var su := Stile.riga(8)
	_fo_dentro.add_child(su)
	for f: Dictionary in tutti:
		var c := Stile.Carta.new(62.0, Stile.ORO)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.button_pressed = String(f.id) == _quale
		c.dentro.add_child(Stemma.Vista.new(BancoMercato.INSEGNE.get(String(f.id), BancoMercato.DEL_MERCATO), 46.0))
		var n := Stile.scritta(String(f.n), 18, Stile.ORO_CHIARO if String(f.id) == _quale else Stile.TESTO_2)
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		c.dentro.add_child(n)
		c.pressed.connect(func() -> void:
			_quale = String(f.id)
			aggiorna())
		Stile.sonoro(c)
		su.add_child(c)
	var f := _forestiero(_quale)
	var ho_sacchetti := (f.vende as Array).any(func(v: Dictionary) -> bool: return int(v.i) >= SACCHETTO)
	_fo_dentro.add_child(Stile.testo(String(f.d), 18, Stile.TESTO, true))
	if ho_sacchetti:
		if _palco == null:
			_palco = Palco.new(Vector2(260, 178))
			_palco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			tree_exiting.connect(func() -> void: if is_instance_valid(_palco) and not _palco.is_inside_tree(): _palco.free())
		_fo_dentro.add_child(_palco)
	var due := Stile.riga(14)
	_fo_dentro.add_child(due)
	for lato in [["Vende", f.vende, _vende], ["Cerca", f.cerca, _vuole]]:
		var v := Stile.colonna(5)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_stretch_ratio = 1.15 if lato[0] == "Vende" else 1.0
		due.add_child(v)
		v.add_child(Pezzi.capitolo(lato[0], Stile.ORO, 18))
		for x: Dictionary in lato[1]:
			v.add_child((lato[2] as Callable).call(f, x))
		if (lato[1] as Array).is_empty():
			v.add_child(Stile.testo("Ha finito tutto. Torna domani.", 16, Stile.TESTO_3))


## Una riga: figura, nome (tutto: il prezzo sta sotto), prezzo e che cosa ne resta. Torna [la riga, dove mettere il pulsante].
func _riga_fo(s: Dictionary, nome: String, sotto: String, colore: Color, prezzo: int, bastano := true, dopo := "") -> Array:
	var p := Bottega.Voce.new()
	p.custom_minimum_size = Vector2(0, 60)
	p.oggetto = s
	var h := Stile.riga(10)
	p.add_child(h)
	h.add_child(PaginaCofani.Cosa.new(s, 42.0))
	var c := Stile.colonna(-1)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(c)
	var l := Stile.scritta(nome, 17, colore)
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c.add_child(l)
	var r := Stile.riga(8)
	c.add_child(r)
	var t := Pezzi.Tael.new(0, 16)
	t.dopo = dopo
	t.metti(prezzo, bastano)
	r.add_child(t)
	var che := Stile.una_riga(sotto, 15, Stile.TESTO_3)
	che.clip_text = true
	che.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	che.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(che)
	return [p, h]


func _vende(f: Dictionary, v: Dictionary) -> Control:
	var s: Dictionary = v.it
	var resta := int(v.r)
	var sotto := "Finito: torna domani" if resta <= 0 else ("Un pezzo solo" if int(v.i) >= 100 and int(v.i) < SACCHETTO else ("Ancora %d per te" % resta if int(v.i) >= SACCHETTO else "Ne ha ancora %d" % resta))
	var q := _riga_fo(s, Oggetti.nome(s), sotto, Oggetti.colore(s) if Oggetti.da_indossare(s) else Stile.TESTO, int(v.p), int(gioco.io.get("tael", 0)) >= int(v.p))
	var b := Stile.pulsante("Prendi" if int(v.i) < SACCHETTO else "Apri", "Piccolo", func() -> void: manda({"a": "prendi", "f": String(f.id), "i": int(v.i)}), "")
	b.disabled = resta <= 0 or int(gioco.io.get("tael", 0)) < int(v.p)
	q[1].add_child(b)
	return q[0]


func _vuole(f: Dictionary, c: Dictionary) -> Control:
	var ne_ho := _ne_ho(String(c.id))
	var vuole := int(c.q)
	var q := _riga_fo({"id": String(c.id), "n": 1}, String(Dati.ITEMS[String(c.id)].name), "Per oggi basta" if vuole <= 0 else "Ancora %d, ne hai %d" % [vuole, ne_ho], Stile.TESTO, int(c.p), true, " l'uno")
	var n := mini(vuole, ne_ho)
	var b := Stile.pulsante("Dai %d" % n if n > 1 else "Dai", "Piccolo", func() -> void: manda({"a": "dai", "f": String(f.id), "i": int(c.i)}), "")
	b.disabled = n <= 0
	q[1].add_child(b)
	return q[0]


func _ne_ho(id: String) -> int:
	var n := 0
	for s in gioco.inv.get("inv", []):
		if s is Dictionary and String(s.id) == id:
			n += int(s.get("n", 1))
	return n


# ------------------------------------------------------------------ le tue cose: vendere, e la cassa
func _fai_vendita() -> void:
	var b := PanelContainer.new()
	b.theme_type_variation = "Riquadro"
	_tue.add_child(b)
	var h := Stile.riga(14)
	b.add_child(h)
	_posa = Sociale.CasellaS.new()
	_posa.origine = "merc"
	_posa.proprietario = self
	_posa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_posa.destro.connect(func(_i: int) -> void: scegli(-1))
	h.add_child(_posa)
	var c := Stile.colonna(3)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(c)
	_posa_nome = Stile.scritta("", 18, Stile.TESTO)
	c.add_child(_posa_nome)
	_posa_dice = Stile.testo("", 15, Stile.TESTO_3)
	c.add_child(_posa_dice)
	var r := Stile.riga(8)
	c.add_child(r)
	for che in [["Quanti", 64], ["Tael l'uno", 118]]:
		r.add_child(Stile.una_riga(che[0], 16, Stile.TESTO_2))
		var e := LineEdit.new()
		e.max_length = 9
		e.custom_minimum_size.x = che[1]
		e.text_changed.connect(func(_t: String) -> void: _conti())
		e.text_submitted.connect(func(_t: String) -> void: _in_vendita())
		r.add_child(e)
		if che[0] == "Quanti":
			_quanti = e
		else:
			_prezzo = e
	r.add_child(Stile.molla())
	_metti = Stile.pulsante("Metti in vendita", "", _in_vendita)
	r.add_child(_metti)
	var due := Stile.riga(14)
	_tue.add_child(due)
	_miei = Stile.colonna(5)
	_miei.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_miei.size_flags_stretch_ratio = 1.5
	due.add_child(_miei)
	_cassa = Stile.colonna(5)
	_cassa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	due.add_child(_cassa)


## La casella della borsa da vendere (-1: nessuna).
func scegli(i: int) -> void:
	_vendo = i
	_vendo_s = null
	var inv: Array = gioco.inv.get("inv", [])
	if i >= 0 and i < inv.size() and inv[i] is Dictionary:
		var s: Dictionary = inv[i]
		if Oggetti.tipo(s) == "key":
			gioco.hud.avvisa("Questo non si vende")
			_vendo = -1
		else:
			_vendo_s = s.duplicate(true)
			_quanti.text = str(int(s.get("n", 1)))
			_prezzo.text = str(_consiglio(s))
			_prezzo.grab_focus()
			_prezzo.select_all()
	else:
		_vendo = -1
	_conti()


## Un prezzo da cui partire: l'ultimo a cui è andato, o due volte e mezzo quello che ne darebbe il mercante.
func _consiglio(s: Dictionary) -> int:
	var ultimo := int(stato.get("prezzi", {}).get(String(s.id), 0))
	if ultimo > 0:
		return ultimo
	var uno := s.duplicate()
	uno["n"] = 1
	return maxi(1, int(ceilf(Oggetti.ricavo(uno) * 2.5)))


func _cifre(e: LineEdit) -> int:
	return int(e.text.replace(".", "").replace(" ", ""))


func _conti() -> void:
	var s = _vendo_s
	_posa.imposta(s)
	_quanti.editable = s is Dictionary and int(s.get("n", 1)) > 1
	_prezzo.editable = s is Dictionary
	if not (s is Dictionary):
		_quanti.text = ""
		_prezzo.text = ""
		_posa_nome.text = "Che cosa vendi?"
		_posa_dice.text = "Trascina qui una cosa della borsa, o cliccala col destro."
		_metti.disabled = true
		return
	var n := clampi(_cifre(_quanti), 0, int(s.get("n", 1)))
	var p := _cifre(_prezzo)
	var uno: Dictionary = s.duplicate()
	uno["n"] = 1
	var ultimo := int(stato.get("prezzi", {}).get(String(s.id), 0))
	_posa_nome.text = Oggetti.nome(s)
	var netto := n * p - int(ceilf(n * p * float(stato.gab) / 100.0))
	_posa_dice.text = "Il mercante te ne darebbe %s%s.%s" % [Pezzi.migliaia(Oggetti.ricavo(uno)), "" if int(s.get("n", 1)) == 1 else " l'uno", (" L'ultimo è andato a %s." % Pezzi.migliaia(ultimo)) if ultimo > 0 else ""] + (" A te ne restano %s." % Pezzi.migliaia(netto) if netto > 0 else "")
	_metti.disabled = n <= 0 or p <= 0


func _in_vendita() -> void:
	if _metti.disabled or not (_vendo_s is Dictionary):
		return
	manda({"a": "vendi", "i": _vendo, "n": _cifre(_quanti), "p": _cifre(_prezzo)})
	_vendo = -1
	_vendo_s = null
	_conti()


func _riempi_tue() -> void:
	_conti()
	Finestre.svuota(_miei)
	Finestre.svuota(_cassa)
	var mie: Array = (stato.v as Array).filter(func(v: Dictionary) -> bool: return int(v.get("mio", 0)) == 1)
	_miei.add_child(Pezzi.capitolo("In vendita: %d su %d" % [mie.size(), int(stato.posti)], Stile.ORO, 18))
	for v: Dictionary in mie:
		var s: Dictionary = v.it
		var n := int(s.get("n", 1))
		var manca := float(Dati.gioco.MERCATO.giorni) * 86400000.0 - (Time.get_unix_time_from_system() * 1000.0 - float(v.da))
		var q := _riga_fo(s, Oggetti.nome(s) + (" ×%d" % n if n > 1 else ""), "Torna a te %s" % PaginaCofani.fra_quanto(manca), Oggetti.colore(s) if Oggetti.da_indossare(s) else Stile.TESTO, int(v.p), true, " l'uno" if n > 1 else "")
		q[1].add_child(Stile.pulsante("Riprendi", "Piccolo", func() -> void: manda({"a": "togli", "id": int(v.id)})))
		_miei.add_child(q[0])
	if mie.is_empty():
		_miei.add_child(Stile.testo("Niente. Quello che ci metti lo vedono nei tre regni, e resta qui anche quando te ne vai.", 16, Stile.TESTO_3))
	# la cassa
	var c: Dictionary = stato.io
	var ogg: Array = c.ogg
	_cassa.add_child(Pezzi.capitolo("La cassa", Stile.ORO, 18))
	if int(c.tael) > 0 or not ogg.is_empty():
		var h := Stile.riga(8)
		_cassa.add_child(h)
		if int(c.tael) > 0:
			h.add_child(Pezzi.Tael.new(int(c.tael), 21, true))
		for s: Dictionary in ogg.slice(0, 4):
			h.add_child(PaginaCofani.Cosa.new(s, 34.0))
		if ogg.size() > 4:
			h.add_child(Stile.una_riga("e altre %d" % (ogg.size() - 4), 15, Stile.TESTO_2))
		h.add_child(Stile.molla())
		h.add_child(Stile.pulsante("Ritira", "", func() -> void: manda({"a": "ritira"}), ""))
	else:
		_cassa.add_child(Stile.testo("Vuota. Quello che vendi arriva qui.", 16, Stile.TESTO_3))
	var note: Array = c.note
	for i in range(note.size() - 1, maxi(-1, note.size() - 7), -1):
		var x: Dictionary = note[i]
		var che := "%s%s" % [x.c, " ×%d" % int(x.q) if x.get("q") != null and int(x.q) > 1 else ""]
		_cassa.add_child(Stile.testo("%s  %s" % [ForziereCasata.quando(float(x.t)), ("%s: %s tael da %s" % [che, Pezzi.migliaia(int(x.p)), x.a]) if String(x.k) == "venduto" else "%s è tornato indietro" % che], 15, Stile.TESTO_2 if String(x.k) == "venduto" else Stile.TESTO_3))


# ------------------------------------------------------------------ trascinare dalla borsa (Sociale.CasellaS)
func accetta(_origine: String, d: Dictionary) -> bool:
	return String(d.get("eq", "")) == "" and String(d.get("da", "")) == ""


func rilascia_su(_su: Sociale.CasellaS, d: Dictionary) -> void:
	scegli(int(d.i))


## Clic destro su un oggetto della borsa con il mercato aperto: lo si sceglie da vendere. Vero se se n'è occupato.
func destro_inventario(i: int) -> bool:
	if not visible or not (gioco.inv.get("inv", [])[i] is Dictionary):
		return false
	if _pagina != 2:
		vai_a(2)
	scegli(i)
	Suoni.suona("ui_scelta")
	return true


# ------------------------------------------------------------------ un affare è fatto
func _fatto(m: Dictionary) -> void:
	var cosa := "%s%s" % [m.get("c", ""), " ×%d" % int(m.q) if m.get("q") != null and int(m.q) > 1 else ""]
	var riga := ""
	match String(m.k):
		"vendi": riga = "In vendita: %s, %s tael%s." % [cosa, Pezzi.migliaia(int(m.p)), " l'uno" if int(m.get("q", 1)) > 1 else ""]
		"compra": riga = "Preso al mercato: %s, %s tael." % [cosa, Pezzi.migliaia(int(m.p))]
		"dai": riga = "Venduto: %s, %s tael." % [cosa, Pezzi.migliaia(int(m.p))]
		"ritira": riga = "Dalla cassa: %s tael." % Pezzi.migliaia(int(m.tael))
		"sacchetto":
			if _palco != null and _palco.is_visible_in_tree():
				_palco.apri(m.s)
			riga = "Nel sacchetto: %s." % cosa
	if riga != "":
		gioco.hud.chat.append_text("[color=#e8c878]%s[/color]\n" % riga)
	Suoni.suona("ui_conferma" if String(m.k) == "vendi" else "moneta", -7.0)


## Dalle prove: `mercato pagina n` · `mercato cerca testo` · `mercato manda {json}` · `mercato scegli casella` · `mercato forestiero id`
func copione(p: PackedStringArray) -> void:
	match p[1] if p.size() > 1 else "":
		"pagina": vai_a(int(p[2]))
		"cerca":
			_cerca.text = " ".join(p.slice(2))
			_riempi_banchi()
		"manda":
			var m = JSON.parse_string(" ".join(p.slice(2)))
			if m is Dictionary:
				manda(m)
		"scegli": destro_inventario(int(p[2]))
		"forestiero":
			_quale = p[2]
			vai_a(1)


# ------------------------------------------------------------------ il palco di Tre Monete: il sacchetto vero, che si scuote, si apre e dà quello che dà
class Palco:
	extends Control
	const COLORI := ["d8cdb8", "2fbf4a", "2f7dff", "a040ff", "ff8412"]
	var _vp: SubViewport
	var _tela: TextureRect
	var _sacco: Node3D
	var _cosa: Node3D = null
	var _luce: OmniLight3D
	var _nome: Label
	var _corsa: Tween
	var _gira := 0.0
	var _alone: TextureRect

	func _init(misura: Vector2) -> void:
		custom_minimum_size = misura
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_vp = SubViewport.new()
		_vp.own_world_3d = true
		_vp.transparent_bg = true
		_vp.msaa_3d = Viewport.MSAA_4X
		_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_vp.handle_input_locally = false
		add_child(_vp)
		var amb := Environment.new()
		amb.background_mode = Environment.BG_CLEAR_COLOR
		amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		amb.ambient_light_color = Color(0.62, 0.58, 0.62)
		amb.ambient_light_energy = 0.8
		amb.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		amb.tonemap_white = 1.7
		var cam := Camera3D.new()
		cam.fov = 21.0
		cam.environment = amb
		_vp.add_child(cam)
		cam.look_at_from_position(Vector3(0.0, 0.86, 3.1), Vector3(0.0, 0.42, 0.0))
		var s := DirectionalLight3D.new()
		s.rotation_degrees = Vector3(-42, -28, 0)
		s.light_color = Color(1.0, 0.92, 0.80)
		s.light_energy = 1.3
		_vp.add_child(s)
		_luce = OmniLight3D.new()
		_luce.position = Vector3(0, 0.5, 0.75)
		_luce.omni_range = 3.0
		_luce.light_energy = 0.0
		_vp.add_child(_luce)
		_sacco = OggettoTerra.in_mostra({"id": "sacchetto_chiuso"})
		_sacco.scale = Vector3.ONE * 1.25
		_vp.add_child(_sacco)
		var luce := GradientTexture2D.new()          # l'alone del colore della rarità, dietro la cosa
		luce.gradient = Gradient.new()
		luce.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		luce.gradient.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.0)])
		luce.fill = GradientTexture2D.FILL_RADIAL
		luce.fill_from = Vector2(0.5, 0.5)
		luce.fill_to = Vector2(1.0, 0.5)
		_alone = TextureRect.new()
		_alone.texture = luce
		_alone.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_alone.offset_bottom = -14.0
		_alone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_alone.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_alone.modulate.a = 0.0
		add_child(_alone)
		_tela = TextureRect.new()
		_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
		_tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_tela)
		_nome = Pezzi.con_orlo(Stile.scritta("", 20, Stile.ORO_CHIARO, true), 6)
		_nome.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		_nome.offset_top = -30.0
		_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_nome)
		resized.connect(_misura)
		visibility_changed.connect(_accendi)

	func _ready() -> void:
		_tela.texture = _vp.get_texture()
		_misura()
		_accendi()

	func _misura() -> void:
		var s := size * clampf(get_global_transform_with_canvas().get_scale().x, 1.0, 2.0)
		_vp.size = Vector2i(maxi(int(s.x), 8), maxi(int(s.y), 8))

	func _accendi() -> void:
		_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

	func _process(dt: float) -> void:
		if _cosa != null and is_visible_in_tree():
			_gira += dt
			_cosa.rotation.y = _gira * 1.1

	## Il sacchetto si scuote, sbuffa, e quello che c'era dentro sale girando nella luce della sua rarità.
	func apri(s: Dictionary) -> void:
		if _corsa != null:
			_corsa.kill()
		if _cosa != null:
			_cosa.queue_free()
			_cosa = null
		var r := clampi(Oggetti.rarita(s), 0, 4)
		var c := Color(String(COLORI[r]))
		_nome.text = ""
		_sacco.visible = true
		_sacco.scale = Vector3.ONE * 1.25
		_sacco.rotation = Vector3.ZERO
		_luce.light_energy = 0.0
		_luce.light_color = c.lerp(Color.WHITE, 0.25)
		_alone.modulate = Color(c, 0.0)
		_corsa = create_tween()
		for k in 5 + r:          # più è raro e più si fa aspettare
			_corsa.tween_property(_sacco, "rotation:z", (0.11 + 0.02 * k) * (1.0 if k % 2 == 0 else -1.0), 0.055)
		_corsa.tween_property(_sacco, "scale", Vector3(1.62, 0.86, 1.62), 0.10).set_ease(Tween.EASE_IN)
		_corsa.parallel().tween_property(_luce, "light_energy", 1.2 + 1.4 * r, 0.12)
		_corsa.tween_callback(func() -> void:
			_sacco.visible = false
			_cosa = OggettoTerra.in_mostra(s)
			_gira = -0.5
			var alto := maxf(0.2, float(_cosa.get_meta("alto", 0.4)))
			_cosa.set_meta("k", clampf(0.86 / alto, 0.6, 2.2))
			_cosa.scale = Vector3.ONE * 0.05
			_vp.add_child(_cosa)
			_nome.text = Oggetti.nome(s)
			_nome.add_theme_color_override("font_color", Oggetti.colore(s))
			_nome.modulate.a = 0.0
			Suoni.momento("momento_vittoria") if r >= 4 else Suoni.suona("campanelle" if r >= 2 else "moneta", -5.0)
			var t := create_tween()
			t.tween_property(_cosa, "scale", Vector3.ONE * float(_cosa.get_meta("k")), 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			t.parallel().tween_property(_nome, "modulate:a", 1.0, 0.25)
			t.parallel().tween_property(_alone, "modulate:a", 0.35 + 0.16 * r, 0.12)
			t.tween_property(_alone, "modulate:a", 0.16 + 0.10 * r, 1.4)
			t.parallel().tween_property(_luce, "light_energy", 0.5 + 0.7 * r, 0.9))
