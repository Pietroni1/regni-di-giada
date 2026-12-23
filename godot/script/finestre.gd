class_name Finestre
extends Control
## Finestre di gioco: Inventario (I), Personaggio (C), Abilità (K), negozio, fabbro e dialoghi dei PNG.
## Ogni azione è un messaggio al server (`use`, `mv`, `stat`, `skup`, `via`, `qb`, `buy`, `sell`, `up`): qui si mostra soltanto.


var gioco
var inventario: PanelContainer
var personaggio: PanelContainer
var abilita: PanelContainer
var negozio: PanelContainer
var fabbro: PanelContainer
var dialogo: PanelContainer
var caselle: Array = []          # caselle dell'inventario
var caselle_eq: Dictionary = {}  # spazio → casella dell'equipaggiamento
var tael: Label
var scelta := -1                 # casella dell'inventario selezionata
var tecnica_scelta := ""
var negozio_png := 0
var fabbro_png := 0
var _corpo_pg: VBoxContainer
var _corpo_ab: VBoxContainer
var _corpo_neg: VBoxContainer
var _testo_dialogo: Label
var _titolo_dialogo: Label
var _testo_fabbro: Label
var _riga_tasti_inv: HBoxContainer
var _firma_ab := ""
var _firma_pg := ""
var prove: PanelContainer
var scuderia: PanelContainer
var prove_png := 0
var scuderia_png := 0
var _testo_prove: Label
var _scelta_prove: VBoxContainer
var _testo_scuderia: Label
var _compra_cavallo: Button
var _addestra: Button
var menu: PanelContainer
var impostazioni: PanelContainer
var aiuto: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crea_inventario()
	_crea_personaggio()
	_crea_abilita()
	_crea_negozio()
	_crea_fabbro()
	_crea_dialogo()
	Rete.su("shop", _su_negozio)
	Rete.su("smith", func(m: Dictionary) -> void:
		fabbro_png = int(m.npc)
		fabbro.visible = true
		inventario.visible = true
		_testo_fabbro.text = "Scegli un oggetto nell'inventario, poi premi Potenzia.")
	Rete.su("smith_res", _su_fabbro)
	Rete.su("dialog", func(m: Dictionary) -> void:
		_titolo_dialogo.text = String(m.get("n", ""))
		_testo_dialogo.text = String(m.get("m", ""))
		dialogo.visible = true)
	_crea_prove()
	_crea_scuderia()
	_crea_menu()
	_crea_impostazioni()
	_crea_aiuto()
	Rete.su("stable", func(m: Dictionary) -> void:
		scuderia_png = int(m.npc)
		scuderia.visible = true
		aggiorna())
	Rete.su("trial", _su_prove)
	Rete.su("applied", func(m: Dictionary) -> void: gioco.hud.avvisa(String(m.get("m", ""))))


# ------------------------------------------------------------------ struttura comune
func _finestra(titolo: String, pos: Vector2, larga: float) -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Hud.stile(Color(0.07, 0.06, 0.06, 0.94), Hud.ORO.darkened(0.35), 8, 2))
	p.position = pos
	p.custom_minimum_size = Vector2(larga, 0)
	p.visible = false
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var testa := HBoxContainer.new()
	v.add_child(testa)
	var t := Label.new()
	Tasti.registra(t, titolo)   # il tasto fra parentesi segue le assegnazioni del giocatore
	t.add_theme_color_override("font_color", Hud.ORO)
	t.add_theme_font_size_override("font_size", 18)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	t.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
			p.position += ev.relative)
	testa.add_child(t)
	var x := Button.new()
	x.text = "✕"
	x.flat = true
	x.pressed.connect(func() -> void: p.visible = false)
	testa.add_child(x)
	return [p, v]


func _etichetta(genitore: Control, testo: String, colore := Color(0.9, 0.88, 0.82), misura := 14) -> Label:
	var l := Label.new()
	l.text = testo
	l.add_theme_color_override("font_color", colore)
	l.add_theme_font_size_override("font_size", misura)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	genitore.add_child(l)
	return l


func _bottone(genitore: Control, testo: String, azione: Callable) -> Button:
	var b := Button.new()
	b.text = testo
	b.pressed.connect(azione)
	genitore.add_child(b)
	return b


func apri_chiudi(quale: String) -> void:
	var f: PanelContainer = {"inventario": inventario, "personaggio": personaggio, "abilita": abilita, "menu": menu, "impostazioni": impostazioni, "aiuto": aiuto}[quale]
	f.visible = not f.visible
	Suoni.suona("clic", -12.0)
	aggiorna()


## Chiude tutto; restituisce true se c'era qualcosa di aperto.
func chiudi_tutto() -> bool:
	var aperta := false
	for f in [inventario, personaggio, abilita, negozio, fabbro, dialogo, prove, scuderia, menu, impostazioni, aiuto]:
		if f.visible:
			aperta = true
		f.visible = false
	if gioco != null and gioco.viaggi != null and gioco.viaggi.chiudi():
		aperta = true
	if gioco != null and gioco.mappa != null and gioco.mappa.chiudi():
		aperta = true
	if gioco != null and gioco.missioni != null and gioco.missioni.chiudi():
		aperta = true
	if gioco != null and gioco.altolivello != null and gioco.altolivello.chiudi():
		aperta = true
	if gioco != null and gioco.sociale != null and gioco.sociale.chiudi():
		aperta = true
	negozio_png = 0
	fabbro_png = 0
	return aperta


# ------------------------------------------------------------------ descrizioni
func testo_oggetto(s) -> String:
	if not (s is Dictionary) or not Dati.ITEMS.has(s.id):
		return ""
	var it: Dictionary = Dati.ITEMS[s.id]
	var ri := IconeOggetti.rarita(String(s.id), s)
	var righe: Array = []
	var nome := String(it.name)
	if int(s.get("up", 0)) > 0:
		nome += " +%d" % int(s.up)
	righe.append(nome)
	if it.has("atk") or it.has("def") or ri > 0:
		righe.append(IconeOggetti.nome_rarita(ri))
	var mio := _valori_oggetto(s)
	for k in ["atk", "matk", "def", "speed"]:
		if it.has(k):
			var base := int(it[k])
			var eff := int(mio.get(k, 0))
			righe.append("%s %d%s" % [NOMI_VALORE[k], eff, "" if eff == base else "  (base %d)" % base])
	if it.has("lvl"):
		righe.append("Livello richiesto %d" % int(it.lvl))
	righe.append_array(_confronto(s, it, mio))
	for b in s.get("b", []):
		var stat := ""
		var val := 0.0
		if b is Array and b.size() >= 2:
			stat = String(b[0])
			val = float(b[1])
		elif b is Dictionary:
			stat = String(b.get("s", b.get("stat", "")))
			val = float(b.get("v", 0))
		var bs: Dictionary = Dati.gioco.BONUS_STATS.get(stat, {})
		if not bs.is_empty():
			righe.append("%s +%s" % [bs.name, str(int(round(val))) if bs.get("flat", false) else (str(val).replace(".", ",") + "%")])
	if it.has("desc"):
		righe.append(String(it.desc))
	if it.has("price"):
		righe.append("Valore %d tael" % int(it.price))
	return "\n".join(righe)


const NOMI_VALORE := {"atk": "Attacco", "matk": "Attacco magico", "def": "Difesa", "speed": "Velocità %"}


## Valori effettivi di un pezzo (potenziamento e rarità), come recalc nel server.
func _valori_oggetto(s) -> Dictionary:
	var out := {}
	if not (s is Dictionary) or not Dati.ITEMS.has(s.id):
		return out
	var it: Dictionary = Dati.ITEMS[s.id]
	var up := int(s.get("up", 0))
	var molt := float(Dati.gioco.RARITIES[clampi(int(s.get("r", 0)), 0, 4)].get("mult", 1.0))
	var arma := String(it.get("type", "")) == "weapon"
	for k in ["atk", "matk", "def"]:
		if it.has(k) and float(it[k]) > 0.0:
			var b := float(it[k])
			var v := roundf(b * (1.0 + 0.12 * up) + up * 2) if arma else roundf(b * (1.0 + 0.1 * up) + up)
			out[k] = v * molt
	if it.has("speed"):
		out["speed"] = float(it.speed)
	return out


## Confronto con il pezzo indossato nello stesso spazio: righe «▲ +12 attacco» (meglio) e «▼ -3 difesa» (peggio);
## «✕» se non si può indossare. Il tooltip delle caselle le colora (Casella._make_custom_tooltip).
func _confronto(s, it: Dictionary, mio: Dictionary) -> Array:
	var tipo := String(it.get("type", ""))
	if not (tipo in ["weapon", "body", "head", "feet"]) or gioco == null:
		return []
	var righe: Array = []
	var cls: Dictionary = Dati.CLASSES.get(gioco.classe, {})
	if tipo == "weapon" and not (cls.get("weapons", []) as Array).has(String(it.get("wt", ""))):
		righe.append("✕ La tua classe non può usare quest'arma")
		return righe
	if int(it.get("lvl", 1)) > int(gioco.io.get("lvl", 1)):
		righe.append("✕ Serve il livello %d" % int(it.lvl))
	var eq: Dictionary = gioco.inv.get("eq", {})
	var indossato = eq.get(tipo)
	if is_same(indossato, s):
		return righe
	if not (indossato is Dictionary):
		righe.append("▲ Non indossi nulla in questo spazio")
		return righe
	var suo := _valori_oggetto(indossato)
	var diff: Array = []
	for k in ["atk", "matk", "def", "speed"]:
		var d := roundi(float(mio.get(k, 0.0)) - float(suo.get(k, 0.0)))
		if d != 0:
			diff.append("%s %s%d %s" % ["▲" if d > 0 else "▼", "+" if d > 0 else "-", absi(d), String(NOMI_VALORE[k]).to_lower()])
	var nb := (s.get("b", []) as Array).size() - (indossato.get("b", []) as Array).size()
	if nb != 0:
		diff.append("%s %s%d bonus" % ["▲" if nb > 0 else "▼", "+" if nb > 0 else "-", absi(nb)])
	if diff.is_empty():
		righe.append("= Uguale a quello che indossi")
	else:
		righe.append("Rispetto a quello che indossi:")
		righe.append_array(diff)
	return righe


func testo_tecnica(sid: String, lvl: int) -> String:
	var sk: Dictionary = Dati.SKILLS[sid]
	var righe: Array = [String(sk.name) + ("  (livello %d — %s)" % [lvl, Effetti.nome_grado(lvl)] if lvl > 0 else "")]
	var ruolo := Hud.ruolo_di(sk)
	if Hud.NOMI_RUOLO.has(ruolo):
		righe.append(Hud.NOMI_RUOLO[ruolo])
	if sk.get("scatto", false):
		righe.append("Ogni uccisione ne accorcia la ricarica di %d s." % int(Dati.gioco.SERIE.scattoS))
	elif sk.get("aura", false):
		righe.append("Resta accesa finché non la spegni: premi di nuovo il tasto.")
	elif sk.get("potenziamento", false):
		righe.append("Ogni uccisione ne accorcia la ricarica di %d s." % int(Dati.gioco.SERIE.potS))
	if sk.get("finale", false):
		var C: Dictionary = Dati.gioco.COMBAT
		var cls: Dictionary = Dati.CLASSES.get(gioco.classe, {})
		righe.append("+%d%% per ogni punto di %s. Con la Risonanza colpisce ad area (%d%% a testa)." % [int(C.concPct), cls.get("pts", {}).get("name", "Concentrazione"), int(C.risPct)])
	righe.append(String(sk.get("desc", "")))
	var R: Dictionary = Dati.RESOURCES.get(String(gioco.io.get("rt", "")), {})
	if sk.has("cost"):
		righe.append("Costo: %d%s %s" % [int(sk.cost), "%" if String(gioco.io.get("rt", "")) == "mana" else "", R.get("name", "")])
	if sk.has("gen"):
		righe.append("Genera: %d %s" % [int(sk.gen), R.get("name", "")])
	if float(sk.get("cd", 0)) > 0.0:
		righe.append("Ricarica: %s s" % str(sk.cd))
	if float(sk.get("cast", 0)) > 0.0:
		righe.append("Tempo di lancio: %s s" % str(sk.cast))
	if lvl > 0 and lvl < 20:
		var prossimo := 5 if lvl < 5 else (10 if lvl < 10 else (15 if lvl < 15 else 20))
		righe.append("Al livello %d diventa %s: l'effetto si arricchisce." % [prossimo, Effetti.nome_grado(prossimo)])
	if sk.has("mult"):
		righe.append("Danni: %d%% dell'attacco" % int(round(Dati.valore(sk.mult, maxi(lvl, 1)) * 100.0)))
	return "\n".join(righe)


# ------------------------------------------------------------------ inventario
func _crea_inventario() -> void:
	var f := _finestra("Inventario  [{inventario}]", Vector2(760, 430), 0)
	inventario = f[0]
	var v: VBoxContainer = f[1]
	var griglia := GridContainer.new()
	griglia.columns = 9
	griglia.add_theme_constant_override("h_separation", 4)
	griglia.add_theme_constant_override("v_separation", 4)
	v.add_child(griglia)
	for i in range(int(Dati.costanti.INV_SIZE)):
		var c := Casella.new()
		c.indice = i
		c.finestre = self
		c.sinistro.connect(_clic_inventario)
		c.destro.connect(_destro_inventario)
		griglia.add_child(c)
		caselle.append(c)
	tael = _etichetta(v, "", Color(1.0, 0.85, 0.4))
	_etichetta(v, "Trascina per spostare, indossare o mettere nella barra. Clic destro: usa, indossa, fondi 3 gemme uguali, o vendi (col negozio aperto). Gemme e pergamene: trascinale su un'arma o un'armatura.", Color(0.65, 0.63, 0.58), 11)
	_riga_tasti_inv = HBoxContainer.new()
	v.add_child(_riga_tasti_inv)
	_etichetta(_riga_tasti_inv, "Nella barra:", Color(0.7, 0.68, 0.62), 12).autowrap_mode = TextServer.AUTOWRAP_OFF
	for i in range(10):
		var n := i
		var b := _bottone(_riga_tasti_inv, "", func() -> void:
			var s = _inv()[scelta] if scelta >= 0 else null
			if s is Dictionary:
				Rete.manda({"t": "qb", "i": n, "v": {"k": "i", "id": s.id}}))
		Tasti.registra(b, "{barra_%d}" % (i + 1))
		b.custom_minimum_size = Vector2(26, 0)
	_bottone(_riga_tasti_inv, "Getta", func() -> void:
		if scelta >= 0:
			Rete.manda({"t": "drop", "i": scelta})
			scelta = -1)


func _inv() -> Array:
	return gioco.inv.get("inv", [])


func _tipo(s) -> String:
	if s is Dictionary and Dati.ITEMS.has(s.id):
		return String(Dati.ITEMS[s.id].get("type", ""))
	return ""


func _e_equip(s) -> bool:
	return _tipo(s) in ["weapon", "body", "head", "feet"]


## Rilascio di un oggetto trascinato su una casella (dell'inventario o dell'equipaggiamento).
func rilascia(d: Dictionary, su: Casella) -> void:
	if d.has("da"):   # arriva dal deposito o da uno scambio (sociale.gd)
		gioco.sociale.da_altrove(d, su)
		return
	var inv := _inv()
	var da_eq := String(d.get("eq", ""))
	var portato = inv[int(d.i)] if da_eq.is_empty() and int(d.i) < inv.size() else null
	if not da_eq.is_empty():
		if su.spazio.is_empty():
			Rete.manda({"t": "mv", "a": {"k": "e", "i": da_eq}, "b": {"k": "i", "i": su.indice}})
	elif not su.spazio.is_empty():
		if _tipo(portato) in ["gem", "mod"]:
			Rete.manda({"t": "apply", "i": int(d.i), "tgt": {"k": "e", "i": su.spazio}})
		else:
			Rete.manda({"t": "mv", "a": {"k": "i", "i": int(d.i)}, "b": {"k": "e", "i": su.spazio}})
	elif int(d.i) != su.indice:
		var sotto = inv[su.indice] if su.indice < inv.size() else null
		if _tipo(portato) in ["gem", "mod"] and _e_equip(sotto):
			Rete.manda({"t": "apply", "i": int(d.i), "tgt": {"k": "i", "i": su.indice}})
		else:
			Rete.manda({"t": "mv", "a": {"k": "i", "i": int(d.i)}, "b": {"k": "i", "i": su.indice}})
	scelta = -1
	Suoni.suona("clic", -10.0)


func _clic_inventario(i: int) -> void:
	var inv := _inv()
	if Input.is_key_pressed(KEY_SHIFT) and gioco.sociale.link_inventario(i):   # Maiusc+clic: collegamento in chat
		return
	if scelta >= 0 and scelta != i:
		if _tipo(inv[scelta] if scelta < inv.size() else null) in ["gem", "mod"] and _e_equip(inv[i] if i < inv.size() else null):
			Rete.manda({"t": "apply", "i": scelta, "tgt": {"k": "i", "i": i}})
		else:
			Rete.manda({"t": "mv", "a": {"k": "i", "i": scelta}, "b": {"k": "i", "i": i}})
		scelta = -1
	elif i < inv.size() and inv[i] != null:
		scelta = i if scelta != i else -1
	aggiorna()


func _destro_inventario(i: int) -> void:
	var inv := _inv()
	if i >= inv.size() or inv[i] == null:
		return
	if gioco.sociale.destro_inventario(i):   # con uno scambio o il deposito aperti l'oggetto va lì
		scelta = -1
		return
	if negozio.visible and negozio_png != 0:
		Rete.manda({"t": "sell", "npc": negozio_png, "i": i})
		Suoni.suona("moneta", -8.0)
	elif _tipo(inv[i]) == "gem":
		Rete.manda({"t": "combine", "i": i})
	else:
		Rete.manda({"t": "use", "i": i})
	scelta = -1


# ------------------------------------------------------------------ personaggio
func _crea_personaggio() -> void:
	var f := _finestra("Personaggio  [{personaggio}]", Vector2(350, 110), 330)
	personaggio = f[0]
	var v: VBoxContainer = f[1]
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	v.add_child(riga)
	for spazio in Dati.gioco.EQUIP_SLOTS:
		var col := VBoxContainer.new()
		riga.add_child(col)
		var c := Casella.new()
		c.finestre = self
		c.spazio = String(spazio)
		var sp := String(spazio)
		c.sinistro.connect(func(_i: int) -> void: _togli(sp))
		c.destro.connect(func(_i: int) -> void: _togli(sp))
		col.add_child(c)
		col.custom_minimum_size = Vector2(70, 0)
		_etichetta(col, String(Dati.gioco.EQUIP_NAMES[spazio]), Color(0.65, 0.63, 0.58), 11).autowrap_mode = TextServer.AUTOWRAP_OFF
		caselle_eq[sp] = c
	_corpo_pg = VBoxContainer.new()
	v.add_child(_corpo_pg)


func _togli(spazio: String) -> void:
	var inv := _inv()
	for i in range(inv.size()):
		if inv[i] == null:
			Rete.manda({"t": "mv", "a": {"k": "e", "i": spazio}, "b": {"k": "i", "i": i}})
			return
	gioco.hud.avvisa("Inventario pieno", true)


func _riempi_personaggio() -> void:
	var io: Dictionary = gioco.io
	var firma := JSON.stringify([io.get("st"), io.get("sp"), io.get("atk"), io.get("matk"), io.get("def"), io.get("crit"), io.get("lvl"), io.get("exp"), io.get("mhp"), io.get("haste")])
	if firma == _firma_pg:
		return
	_firma_pg = firma
	for c in _corpo_pg.get_children():
		c.queue_free()
	var cls: Dictionary = Dati.CLASSES.get(gioco.classe, {})
	_etichetta(_corpo_pg, "%s  ·  %s  ·  livello %d" % [gioco.me.nome, cls.get("name", ""), int(io.get("lvl", 1))], Hud.ORO)
	_etichetta(_corpo_pg, "Esperienza %d / %d" % [int(io.get("exp", 0)), int(io.get("need", 1))], Color(0.75, 0.6, 1.0), 12)
	var liberi := int(io.get("sp", 0))
	_etichetta(_corpo_pg, "Punti da assegnare: %d" % liberi, Color(1.0, 0.85, 0.4) if liberi > 0 else Color(0.6, 0.6, 0.6), 13)
	var st: Dictionary = io.get("st", {})
	for s in ["vit", "str", "dex", "int"]:
		var riga := HBoxContainer.new()
		_corpo_pg.add_child(riga)
		var l := _etichetta(riga, "%s  %d" % [Dati.gioco.STAT_NAMES[s], int(st.get(s, 0))])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.tooltip_text = String(Dati.gioco.STAT_DESC[s])
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		if liberi > 0:
			var nome := String(s)
			_bottone(riga, "+", func() -> void: Rete.manda({"t": "stat", "s": nome})).custom_minimum_size = Vector2(30, 0)
	_corpo_pg.add_child(HSeparator.new())
	var righe := [
		["Vita", "%d" % int(io.get("mhp", 0))], ["Attacco", "%d" % int(io.get("atk", 0))], ["Attacco magico", "%d" % int(io.get("matk", 0))],
		["Difesa", "%d" % int(io.get("def", 0))], ["Critico", "%s%%" % str(io.get("crit", 0))], ["Evasione", "%s%%" % str(io.get("ev", 0))],
		["Rapidità", "%s%%" % str(io.get("haste", 0))], ["Danni", "+%s%%" % str(io.get("dmgPct", 0))], ["Velocità", "%s m/s" % str(io.get("spd", 0))],
	]
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	_corpo_pg.add_child(g)
	for r in righe:
		_etichetta(g, r[0], Color(0.7, 0.68, 0.62), 13).autowrap_mode = TextServer.AUTOWRAP_OFF
		_etichetta(g, r[1], Color(0.95, 0.93, 0.88), 13).autowrap_mode = TextServer.AUTOWRAP_OFF


# ------------------------------------------------------------------ abilità
func _crea_abilita() -> void:
	var f := _finestra("Abilità  [{abilita}]", Vector2(350, 110), 520)
	abilita = f[0]
	var scorri := ScrollContainer.new()
	scorri.custom_minimum_size = Vector2(520, 520)
	(f[1] as VBoxContainer).add_child(scorri)
	_corpo_ab = VBoxContainer.new()
	_corpo_ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(_corpo_ab)
	var riga := HBoxContainer.new()
	(f[1] as VBoxContainer).add_child(riga)
	_etichetta(riga, "Trascina una tecnica sulla barra, oppure sceglila e premi:", Color(0.7, 0.68, 0.62), 12).autowrap_mode = TextServer.AUTOWRAP_OFF
	for i in range(10):
		var n := i
		_bottone(riga, str((i + 1) % 10), func() -> void:
			if not tecnica_scelta.is_empty():
				Rete.manda({"t": "qb", "i": n, "v": {"k": "s", "id": tecnica_scelta}})).custom_minimum_size = Vector2(28, 0)


func _riempi_abilita() -> void:
	var io: Dictionary = gioco.io
	var firma := JSON.stringify([io.get("sk"), io.get("kp"), io.get("via"), io.get("lvl"), tecnica_scelta])
	if firma == _firma_ab:
		return
	_firma_ab = firma
	for c in _corpo_ab.get_children():
		c.queue_free()
	var cls: Dictionary = Dati.CLASSES.get(gioco.classe, {})
	var via = io.get("via")
	var lvl := int(io.get("lvl", 1))
	var punti := int(io.get("kp", 0))
	_etichetta(_corpo_ab, "Punti abilità: %d" % punti, Color(1.0, 0.85, 0.4) if punti > 0 else Color(0.6, 0.6, 0.6))
	if via == null:
		if lvl >= int(Dati.costanti.VIA_LEVEL):
			_etichetta(_corpo_ab, "Scegli la tua Via (la scelta è definitiva):", Hud.ORO)
			for v in cls.get("vie", []):
				var d: Dictionary = Dati.VIE[v]
				var nome := String(v)
				_bottone(_corpo_ab, "%s — %s" % [d.name, d.role], func() -> void: Rete.manda({"t": "via", "v": nome})).tooltip_text = String(d.desc)
		else:
			_etichetta(_corpo_ab, "Al livello %d potrai scegliere una Via." % int(Dati.costanti.VIA_LEVEL), Color(0.7, 0.68, 0.62), 12)
	else:
		var d: Dictionary = Dati.VIE.get(String(via), {})
		_etichetta(_corpo_ab, "%s — %s" % [d.get("name", ""), d.get("role", "")], Hud.ORO)
		_etichetta(_corpo_ab, String(d.get("desc", "")), Color(0.75, 0.73, 0.68), 12)
	var lista: Array = []
	for sid in Dati.SKILLS:
		var sk: Dictionary = Dati.SKILLS[sid]
		if String(sk.get("cls", "")) != gioco.classe or sk.get("mount", false):
			continue
		if sk.has("via") and (via == null or String(sk.via) != String(via)):
			continue
		lista.append(sid)
	lista.sort_custom(func(a: String, b: String) -> bool: return int(Dati.SKILLS[a].get("lvl", 1)) < int(Dati.SKILLS[b].get("lvl", 1)))
	for sid in lista:
		var sk: Dictionary = Dati.SKILLS[sid]
		var imparata := lvl >= int(sk.get("lvl", 1))
		var liv := int(io.get("sk", {}).get(sid, 0))
		if imparata and liv < 1:
			liv = 1
		var riga := PanelContainer.new()
		riga.add_theme_stylebox_override("panel", Hud.stile(Color(0.2, 0.17, 0.1, 0.9) if sid == tecnica_scelta else Color(0, 0, 0, 0.35), Hud.ORO if sid == tecnica_scelta else Color(0, 0, 0, 0), 4))
		_corpo_ab.add_child(riga)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		riga.add_child(h)
		if Icone.ha(sid):
			var vista := Icone.Vista.new(sid, 40.0)
			vista.spento = not imparata
			vista.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			h.add_child(vista)
		else:
			var glifo := _etichetta(h, String(sk.get("glyph", "?")), Dati.colore(sk.get("color", 0xcccccc)) if imparata else Color(0.4, 0.4, 0.4), 26)
			glifo.autowrap_mode = TextServer.AUTOWRAP_OFF
			glifo.custom_minimum_size = Vector2(36, 0)
		var testo := VBoxContainer.new()
		testo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(testo)
		var ruolo := Hud.ruolo_di(sk)
		var titolo := String(sk.name)
		if sk.get("sup", false):
			titolo += "  ·  Tecnica Suprema"
		elif Hud.NOMI_RUOLO.has(ruolo):
			titolo += "  ·  " + Hud.NOMI_RUOLO[ruolo]
		_etichetta(testo, titolo, Hud.RUOLI.get(ruolo, Color(0.95, 0.93, 0.88)) if imparata else Color(0.5, 0.5, 0.5), 14)
		_etichetta(testo, String(sk.get("desc", "")) if imparata else "Si sblocca al livello %d" % int(sk.get("lvl", 1)), Color(0.72, 0.7, 0.65), 11)
		if imparata:
			_etichetta(h, "liv. %d\n%s" % [liv, Effetti.nome_grado(liv)], Effetti.ORO_PERFETTO if liv >= 20 else Color(0.8, 0.8, 0.75), 11).autowrap_mode = TextServer.AUTOWRAP_OFF
			var nome := String(sid)
			if punti > 0 and liv < int(Dati.gioco.SKILL_MAX_POINTS):
				_bottone(h, "+", func() -> void: Rete.manda({"t": "skup", "s": nome})).custom_minimum_size = Vector2(30, 0)
			riga.tooltip_text = testo_tecnica(sid, liv)
			var glifo_tr := String(sk.get("glyph", "?"))
			riga.set_drag_forwarding(func(_p: Vector2) -> Variant:
				if Icone.ha(nome):
					riga.set_drag_preview(Icone.Vista.new(nome, 44.0))
				else:
					var l := Label.new()
					l.text = glifo_tr
					l.add_theme_font_size_override("font_size", 28)
					riga.set_drag_preview(l)
				return {"tipo": "tec", "id": nome}, Callable(), Callable())
			riga.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					tecnica_scelta = nome
					aggiorna())


# ------------------------------------------------------------------ negozio, fabbro, dialoghi
func _crea_negozio() -> void:
	var f := _finestra("Mercante", Vector2(560, 150), 440)
	negozio = f[0]
	var scorri := ScrollContainer.new()
	scorri.custom_minimum_size = Vector2(440, 440)
	(f[1] as VBoxContainer).add_child(scorri)
	_corpo_neg = VBoxContainer.new()
	_corpo_neg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scorri.add_child(_corpo_neg)
	_etichetta(f[1], "Per vendere: clic destro su un oggetto dell'inventario.", Color(0.65, 0.63, 0.58), 11)


func _su_negozio(m: Dictionary) -> void:
	negozio_png = int(m.npc)
	for c in _corpo_neg.get_children():
		c.queue_free()
	for id in m.get("items", []):
		if not Dati.ITEMS.has(id):
			continue
		var it: Dictionary = Dati.ITEMS[id]
		var h := HBoxContainer.new()
		_corpo_neg.add_child(h)
		var ico := IconeOggetti.Vista.new(String(id), 40.0)
		ico.mouse_filter = Control.MOUSE_FILTER_STOP
		ico.tooltip_text = testo_oggetto({"id": id})
		h.add_child(ico)
		var n := _etichetta(h, String(it.name))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.tooltip_text = testo_oggetto({"id": id})
		n.mouse_filter = Control.MOUSE_FILTER_STOP
		_etichetta(h, "%d tael" % int(it.price), Color(1.0, 0.85, 0.4), 13).autowrap_mode = TextServer.AUTOWRAP_OFF
		var oggetto := String(id)
		_bottone(h, "Compra", func() -> void: Rete.manda({"t": "buy", "npc": negozio_png, "it": oggetto, "n": 1}))
		if it.get("stack", false):
			_bottone(h, "×10", func() -> void: Rete.manda({"t": "buy", "npc": negozio_png, "it": oggetto, "n": 10}))
	negozio.visible = true
	inventario.visible = true
	aggiorna()


func _crea_fabbro() -> void:
	var f := _finestra("Fabbro", Vector2(560, 150), 380)
	fabbro = f[0]
	_testo_fabbro = _etichetta(f[1], "")
	var h := HBoxContainer.new()
	(f[1] as VBoxContainer).add_child(h)
	_bottone(h, "Potenzia", func() -> void: _potenzia(false))
	_bottone(h, "Potenzia con Sigillo del Fabbro", func() -> void: _potenzia(true))
	_bottone(h, "Smonta", func() -> void:
		if scelta >= 0:
			Rete.manda({"t": "salvage", "npc": fabbro_png, "i": scelta}))


func _potenzia(sigillo: bool) -> void:
	if scelta < 0:
		gioco.hud.avvisa("Scegli prima un oggetto nell'inventario", true)
		return
	Rete.manda({"t": "up", "npc": fabbro_png, "i": scelta, "seal": sigillo})


func _su_fabbro(m: Dictionary) -> void:
	if int(m.get("salvaged", 0)) == 1:
		_testo_fabbro.text = "%s smontato." % m.get("name", "")
	elif m.get("destroyed", false):
		_testo_fabbro.text = "Il potenziamento è fallito: %s è andato distrutto." % m.get("name", "")
	elif m.get("ok", false):
		_testo_fabbro.text = "Riuscito! %s è ora +%d." % [m.get("name", ""), int(m.get("up", 0))]
	else:
		_testo_fabbro.text = "Fallito. %s resta +%d." % [m.get("name", ""), int(m.get("up", 0))]


func _descrivi_potenziamento() -> void:
	if not fabbro.visible or scelta < 0:
		return
	var s = _inv()[scelta] if scelta < _inv().size() else null
	if not (s is Dictionary) or not Dati.ITEMS.has(s.id):
		return
	var su := int(s.get("up", 0))
	var U: Dictionary = Dati.gioco.UPGRADE
	if su >= int(U.max):
		_testo_fabbro.text = "%s è già al massimo." % Dati.ITEMS[s.id].name
		return
	if not (Dati.ITEMS[s.id].has("atk") or Dati.ITEMS[s.id].has("def")):
		return
	_testo_fabbro.text = "%s +%d → +%d\nProbabilità %d%%  ·  costo %d tael" % [Dati.ITEMS[s.id].name, su, su + 1, int(U.chance[su]), int(U.cost[su])]


func _crea_dialogo() -> void:
	var f := _finestra("", Vector2(560, 560), 480)
	dialogo = f[0]
	_titolo_dialogo = ((f[1] as VBoxContainer).get_child(0) as HBoxContainer).get_child(0)
	_testo_dialogo = _etichetta(f[1], "")
	_testo_dialogo.custom_minimum_size = Vector2(460, 0)


# ------------------------------------------------------------------ Prove del Sigillo e scuderia
func _crea_prove() -> void:
	var f := _finestra("Prove del Sigillo", Vector2(560, 160), 470)
	prove = f[0]
	_testo_prove = _etichetta(f[1], "")
	_testo_prove.custom_minimum_size = Vector2(450, 0)
	var h := HBoxContainer.new()
	(f[1] as VBoxContainer).add_child(h)
	_bottone(h, "Ricevi un Sigillo", func() -> void: Rete.manda({"t": "trial", "npc": prove_png, "a": "key"}))
	# una riga per Prova (Cripta, Forgia...) con il suo pulsante: la riempie _su_prove
	_scelta_prove = VBoxContainer.new()
	_scelta_prove.add_theme_constant_override("separation", 6)
	(f[1] as VBoxContainer).add_child(_scelta_prove)


func _su_prove(m: Dictionary) -> void:
	prove_png = int(m.npc)
	var righe: Array = ["Corse a tempo da soli o in gruppo fino a 5: completale in tempo per far salire il Sigillo."]
	righe.append("Il tuo Sigillo: %s" % ("+%d" % int(m.key) if m.get("key") != null else "nessuno"))
	righe.append("Gruppo: %d%s" % [int(m.get("party", 1)), "" if m.get("leader", true) else "  (solo il capogruppo può aprire)"])
	righe.append("")
	righe.append("Modificatori della settimana (dal +3 il primo, dal +6 entrambi):")
	for a in m.get("week", []):
		var d: Dictionary = Dati.gioco.AFFIXES.get(String(a), {})
		if not d.is_empty():
			righe.append("%s  %s — %s" % [d.glyph, d.name, d.desc])
	_testo_prove.text = "\n".join(PackedStringArray(righe))
	for c in _scelta_prove.get_children():
		c.queue_free()
	var elenco: Array = m.get("prove", [{"id": "cripta", "n": Dati.gioco.DUNGEON.name, "min": Dati.gioco.DUNGEON.minLevel, "tl": Dati.gioco.DUNGEON.timeLimit, "best": m.get("best", 0), "desc": ""}])
	var lvl := int(gioco.io.get("lvl", 1)) if gioco != null else 1
	for pr in elenco:
		_scelta_prove.add_child(HSeparator.new())
		var t := _etichetta(_scelta_prove, "%s   ·   dal livello %d   ·   %d minuti" % [String(pr.n), int(pr.min), int(pr.tl) / 60])
		t.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
		if String(pr.get("desc", "")) != "":
			var dd := _etichetta(_scelta_prove, String(pr.desc))
			dd.custom_minimum_size = Vector2(450, 0)
			dd.add_theme_font_size_override("font_size", 12)
		if pr.get("pianta") is Dictionary and String(pr.pianta.get("nota", "")) != "":
			# la strada che cambia ogni settimana
			var vv := _etichetta(_scelta_prove, "Questa settimana — %s. %s" % [String(pr.pianta.nome), String(pr.pianta.nota)])
			vv.custom_minimum_size = Vector2(450, 0)
			vv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vv.add_theme_font_size_override("font_size", 12)
			vv.add_theme_color_override("font_color", Color(1.0, 0.68, 0.5))
		var riga := HBoxContainer.new()
		_scelta_prove.add_child(riga)
		var best := _etichetta(riga, "Migliore superata: %s" % ("+%d" % int(pr.best) if int(pr.get("best", 0)) > 0 else "—"))
		best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var id := String(pr.id)
		var b := _bottone(riga, "Apri" if lvl >= int(pr.min) else "Serve il livello %d" % int(pr.min), func() -> void:
			Rete.manda({"t": "trial", "npc": prove_png, "a": "open", "p": id})
			prove.visible = false)
		b.disabled = lvl < int(pr.min) or m.get("key") == null
	prove.visible = true


func _crea_scuderia() -> void:
	var f := _finestra("Scuderia", Vector2(560, 200), 400)
	scuderia = f[0]
	_testo_scuderia = _etichetta(f[1], "")
	_testo_scuderia.custom_minimum_size = Vector2(380, 0)
	var h := HBoxContainer.new()
	(f[1] as VBoxContainer).add_child(h)
	_compra_cavallo = _bottone(h, "Compra un Puledro", func() -> void: Rete.manda({"t": "stable", "npc": scuderia_png, "a": "buy"}))
	_addestra = _bottone(h, "Addestra", func() -> void: Rete.manda({"t": "stable", "npc": scuderia_png, "a": "train"}))


func _riempi_scuderia() -> void:
	var H: Dictionary = Dati.gioco.HORSE
	var c = gioco.io.get("horse")
	_compra_cavallo.visible = not (c is Dictionary)
	_addestra.visible = c is Dictionary
	if not (c is Dictionary):
		_testo_scuderia.text = "Un Puledro costa %d tael (dal livello %d).\nIn sella ti muovi più in fretta e usi le tecniche a cavallo della tua classe; il destriero cresce combattendo con te." % [int(H.price), int(H.minLevel)]
		TecnicheDestriero.elenco_scuderia(_testo_scuderia, gioco.classe, 0)
		_compra_cavallo.text = "Compra un Puledro (%d tael)" % int(H.price)
		return
	var lv := int(c.lvl)
	var grado := 3 if lv >= 20 else (2 if lv >= 10 else 1)
	var righe: Array = ["%s  ·  livello %d" % [H.names[grado], lv]]
	if lv < int(H.maxLevel):
		righe.append("Esperienza %d / %d" % [int(c.exp), int(c.need)])
		_addestra.text = "Addestra (%d tael, +%d%%)" % [int(H.trainCost[lv]), int(H.trainPct)]
	else:
		righe.append("Ha raggiunto il livello massimo.")
		_addestra.visible = false
	righe.append("Premi %s per salire in sella o scendere." % Tasti.nome("cavalcatura"))
	_testo_scuderia.text = "\n".join(PackedStringArray(righe))
	TecnicheDestriero.elenco_scuderia(_testo_scuderia, gioco.classe, lv)


# ------------------------------------------------------------------ menu, impostazioni, aiuto
func _crea_menu() -> void:
	var f := _finestra("Regni di Giada", Vector2(660, 250), 280)
	menu = f[0]
	_bottone(f[1], "Riprendi", func() -> void: menu.visible = false)
	Tasti.registra(_bottone(f[1], "", func() -> void:
		menu.visible = false
		impostazioni.visible = true), "Impostazioni  [{impostazioni}]")
	Tasti.registra(_bottone(f[1], "", func() -> void:
		menu.visible = false
		aiuto.visible = true), "Comandi e aiuto  [{aiuto}]")
	_bottone(f[1], "Cambia personaggio", _lascia_il_mondo.bind("personaggio"))
	_bottone(f[1], "Esci dal gioco", _lascia_il_mondo.bind("gioco"))
	_costo_uscita = Label.new()
	_costo_uscita.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_costo_uscita.custom_minimum_size.x = 250
	_costo_uscita.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42))
	_costo_uscita.visible = false
	(f[1] as Control).add_child(_costo_uscita)
	menu.visibility_changed.connect(func() -> void:
		if not menu.visible:
			_costo_uscita.visible = false
			_verso = "")


## «Cambia personaggio» o «Esci dal gioco». Da dentro una Prova non finita prima si dice che cosa costa: serve un secondo clic.
var _costo_uscita: Label = null
var _verso := ""
func _lascia_il_mondo(dove: String) -> void:
	if gioco.cripta != null and int(gioco.prova.get("done", 0)) == 0 and _verso != dove:
		_verso = dove
		_costo_uscita.text = "La Prova continua senza di te: con questo personaggio puoi rientrarci entro 5 minuti. Premi ancora per uscire." \
				if (gioco.prova.get("chi", []) as Array).size() > 1 else "Sei da solo nella Prova: uscendo si chiude e il sigillo scende di uno. Premi ancora per uscire."
		_costo_uscita.visible = true
		return
	menu.visible = false
	if dove == "gioco":
		get_tree().quit()
		return
	var avvio := get_tree().current_scene
	if avvio != null and avvio.has_method("cambia_personaggio"):
		avvio.call_deferred("cambia_personaggio")


func _crea_impostazioni() -> void:
	var f := _finestra("Impostazioni  [{impostazioni}]", Vector2(620, 220), 380)
	impostazioni = f[0]
	var v: VBoxContainer = f[1]
	var intero := CheckButton.new()
	Tasti.registra(intero, "Schermo intero  [{schermo_intero}]")
	intero.button_pressed = Impostazioni.schermo_intero
	intero.toggled.connect(func(si: bool) -> void:
		Impostazioni.schermo_intero = si
		_salva_impostazioni())
	v.add_child(intero)
	var riga := HBoxContainer.new()
	v.add_child(riga)
	_etichetta(riga, "Qualità grafica").size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var q := OptionButton.new()
	for nome in ["Bassa", "Media", "Alta"]:
		q.add_item(nome)
	q.selected = Impostazioni.qualita
	q.item_selected.connect(func(i: int) -> void:
		Impostazioni.qualita = i
		_salva_impostazioni())
	riga.add_child(q)
	_cursore(v, "Volume", 0.0, 1.0, Impostazioni.volume, func(x: float) -> void:
		Impostazioni.volume = x
		_salva_impostazioni())
	_cursore(v, "Volume della musica", 0.0, 1.0, Impostazioni.volume_musica, func(x: float) -> void:
		Impostazioni.volume_musica = x
		_salva_impostazioni())
	_cursore(v, "Volume dell'ambiente", 0.0, 1.0, Impostazioni.volume_ambiente, func(x: float) -> void:
		Impostazioni.volume_ambiente = x
		_salva_impostazioni())
	_cursore(v, "Sensibilità della visuale", 0.3, 2.5, Impostazioni.sensibilita, func(x: float) -> void:
		Impostazioni.sensibilita = x
		_salva_impostazioni())
	var num := CheckButton.new()
	num.text = "Numeri di danno"
	num.button_pressed = Impostazioni.numeri_danno
	num.toggled.connect(func(si: bool) -> void:
		Impostazioni.numeri_danno = si
		_salva_impostazioni())
	v.add_child(num)
	# il cielo: di base segue l'ora del mondo (uguale per tutti); lo si può fermare sul giorno o sulla notte
	var rc := HBoxContainer.new()
	var ec := Label.new()
	ec.text = "Cielo"
	ec.custom_minimum_size = Vector2(110, 0)
	rc.add_child(ec)
	var st := OptionButton.new()
	st.add_item("Giorno e notte", 2)
	st.add_item("Sempre giorno", 0)
	st.add_item("Sempre notte", 1)
	st.tooltip_text = "Giorno e notte: l'ora del mondo, uguale per tutti (un giorno dura 48 minuti).\nSempre notte: la «notte incantata» fissa, con i completi scuri della prova di stile."
	st.select(st.get_item_index(Impostazioni.stile))
	st.item_selected.connect(func(i: int) -> void:
		Impostazioni.stile = st.get_item_id(i)
		_salva_impostazioni()
		gioco.cambia_stile())
	rc.add_child(st)
	v.add_child(rc)


func _cursore(genitore: Control, testo: String, minimo: float, massimo: float, valore: float, azione: Callable) -> void:
	var riga := HBoxContainer.new()
	genitore.add_child(riga)
	_etichetta(riga, testo).custom_minimum_size = Vector2(190, 0)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = massimo
	s.step = 0.05
	s.value = valore
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(azione)
	riga.add_child(s)


func _salva_impostazioni() -> void:
	Impostazioni.applica()
	Impostazioni.salva()


func _crea_aiuto() -> void:
	var f := _finestra("Comandi e aiuto  [{aiuto}]", Vector2(470, 40), 660)
	aiuto = f[0]
	var testo := """MOVIMENTO E VISUALE
{avanti}{sinistra}{indietro}{destra} (o frecce) o clic sul terreno: muoversi  ·  tasto destro trascinato, {ruota_sx} / {ruota_dx}: girare la visuale  ·  rotellina: zoom
{autocorsa} (o tasto centrale del mouse): corsa automatica, si ferma con avanti, indietro o Esc
TASTI: tutti i comandi si cambiano da Impostazioni → «Personalizza i tasti» (o dal menu Esc): due tasti per azione,
anche con Maiusc / Ctrl / Alt e con i tasti laterali del mouse.

COMBATTIMENTO
Clic su un nemico o {bersaglio} ({bersaglio_prec}: precedente; {attacca}: attacca il bersaglio): bersaglio e attacco automatico  ·  {barra_1}-{barra_10}: barra rapida  ·  {suprema}: Tecnica Suprema (dal livello 15)
Pochi tasti: due COLPI BASE (tacca verde) sempre premibili, un COLPO FINALE (rosso), un'INTERRUZIONE (azzurra),
uno SCATTO (viola), l'AURA di classe (si accende e resta accesa) e la mossa di Via. L'attacco automatico continua anche camminando.
Il colpo base singolo dà punti di Concentrazione: il finale fa più danni su un bersaglio per ogni punto.
Il colpo base ad area, se prende 3 o più nemici, accende la RISONANZA: il prossimo finale colpisce tutti (il tasto lampeggia).
OCCASIONE (il finale lampeggia): il prossimo finale è gratuito e a Concentrazione piena. Arriva a volte da un colpo base,
sempre da un'interruzione riuscita e ogni 5 uccisioni di fila.
OMBRA — assassino a Marchi: il Colpo Rapido incide Marchi sul nemico (schegge rosse che gli girano attorno, fino a 5; li
conti anche sotto la tua Energia). Il Passo d'Ombra ti porta alle sue spalle in AGGUATO: il colpo dopo incide un Marchio in
più, l'Esecuzione fa più male. L'ESECUZIONE fa esplodere tutti i Marchi insieme (+60% a Marchio: il tasto lampeggia a 5) e,
se il nemico cade, ti rende Energia e il Passo d'Ombra. Sui gruppi: Ventaglio o Danza per marchiare tutti, poi
un'Esecuzione li fa saltare a catena.
RISVEGLIO (livello 12, tacca d'oro, un minuto di ricarica): per 12 secondi i tuoi colpi base cambiano colore ed effetto
e colpiscono di più — la Lama colpisce due volte, l'Ombra genera gratis, il Pugno del Monaco esplode, il Mistico lancia
senza attesa e a coppie. I tasti dei colpi base si accendono d'oro finché dura.
CONTATORE DEI DANNI ({contatore}): danni al secondo e totali tuoi e di chi combatte vicino, con le tue tecniche più
pesanti. Clic: Scontro / Totale; clic destro: azzera.
Quando un nemico lancia (barra arancione) premi l'Interruzione: spezza il lancio e lo stordisce.
Ogni Via ha una MAESTRIA passiva che premia il suo stile: la trovi nella finestra Abilità.
Ogni colpo a segno dà una tacca di SLANCIO (fino a 5): più risorsa e rapidità finché continui a colpire.
SERIE: uccidi un nemico dopo l'altro (entro 7 s) e corri più veloce (fino a +24%), Slancio e Ira non calano,
ogni uccisione accorcia di 2 s la ricarica dello scatto; le auree di classe restano accese finché non le spegni.
Scatti: Carica (Lama), Passo d'Ombra o Ala di Vento (Ombra), Calcio Volante (Monaco), Passo di Luce (Mistico, verso dove guardi).
I lanci del Mistico (Dardo, Sfera) si fanno anche camminando.
Élite e boss hanno la POSTURA (barra gialla): i colpi finali la abbassano di più; a zero il nemico è Squilibrato, stordito e fragile.
La TECNICA SUPREMA ({suprema}) ha una ricarica di 30 secondi: ogni colpo finale la accorcia di 2.

IL CIELO
Il mondo ha il suo giorno e la sua notte, uguali per tutti (un giorno dura 48 minuti), e il tempo cambia zona per zona: pioggia e nebbia nelle Terre dei Regni, neve sull'Altopiano, vento di sabbia nella Distesa. L'ora e il tempo stanno sotto il nome della zona, in alto a destra; /ora e /meteo li scrivono in chat. Dalle Impostazioni puoi tenere sempre giorno o sempre notte.

I LUOGHI
Nel mondo aperto ci sono luoghi con qualcosa da fare (i nomi stanno sulla mappa). FUOCHI e BIVACCHI: restando accanto alle fiamme, fuori dal combattimento, vita e Mana tornano in fretta e dopo qualche secondo sei «Ben riposato» (più esperienza); clicca il fuoco per sceglierlo come punto di rinascita. SANTUARIO delle Cento Campanelle: un'offerta all'altare dà più tael e più bottino per mezz'ora. TEMPIO dei Giuramenti Infranti: accendi i tre bracieri prima che si spengano e affronta chi si desta. Chi cade perde i favori dei luoghi.

FINESTRE
{mappa}: mappa grande delle zone  ·  {diario}: diario delle missioni  ·  {imprese}: imprese, titoli e boss del mondo  ·  {inventario}: inventario  ·  {personaggio}: personaggio e punti statistica  ·  {abilita}: abilità e Via (dal livello 5)  ·  {amici}: amici  ·  {impostazioni}: impostazioni (lì puoi cambiare i tasti)  ·  Esc: chiude / menu
Trascina tecniche e pozioni sulla barra rapida; tasto destro su un tasto della barra per svuotarlo.
{interagisci}: raccoglie il bottino  ·  {cavalcatura}: sale o scende da cavallo  ·  {chat}: chat

MISSIONI
«!» sopra un abitante: ha una missione per te  ·  «?»: puoi consegnargliela (o devi parlargli). Le missioni aperte sono a destra,
sotto la minimappa; il punto dorato sulla minimappa e sulla mappa ({mappa}) indica dove andare. La Scrivana Mei, vicino all'arrivo del
villaggio, affida ogni giorno 3-4 incarichi adatti al tuo livello (nelle terre lontane: la Viandante Lu).

IN GIRO PER IL MONDO
Clic su un abitante del villaggio per parlargli: mercanti, fabbro (potenziamenti), maestro delle Vie,
stalliere (cavalcature dal livello 10), custode (Prove del Sigillo dal livello 20, da soli o in gruppo).
Per fare gruppo: clic su un giocatore del tuo regno e «Invita nel gruppo», oppure scrivi /invita nome.
Chat: !testo grida al regno  ·  #testo al gruppo  ·  /s nome testo (o @nome testo) sussurra, /r risponde.

AMICI, SCAMBI E DEPOSITO
Clic su un giocatore e «Scambia»: si aprono due colonne con gli oggetti e i tael; l'affare si chiude solo quando entrambi confermano (ogni modifica azzera le conferme).
La Cassiera Zhou, nei villaggi, custodisce 48 caselle per tutti i tuoi personaggi: trascina o clic destro. Nell'inventario il tasto «Ordina» mette tutto in fila;
Maiusc+clic su un oggetto dell'inventario lo mostra in chat; col mercante «Vendi comuni» cede in un colpo le armi e le armature comuni e i trofei di caccia. Gli amici ({amici}): /amico nome, avviso quando entrano."""
	var scorri := ScrollContainer.new()   # il testo è lungo: scorre invece di uscire dallo schermo
	scorri.custom_minimum_size = Vector2(660, 560)
	scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	f[1].add_child(scorri)
	var l := _etichetta(scorri, "", Color(0.88, 0.86, 0.8), 13)
	Tasti.registra(l, testo)
	l.custom_minimum_size = Vector2(640, 0)


# ------------------------------------------------------------------ aggiornamento
func aggiorna() -> void:
	if gioco == null or gioco.me == null:
		return
	if inventario.visible:
		var inv := _inv()
		for i in range(caselle.size()):
			var c: Casella = caselle[i]
			c.imposta(inv[i] if i < inv.size() else null, i == scelta)
			c.tooltip_text = testo_oggetto(inv[i] if i < inv.size() else null)
		tael.text = "%d tael" % int(gioco.io.get("tael", 0))
		_descrivi_potenziamento()
	if personaggio.visible:
		var eq: Dictionary = gioco.inv.get("eq", {})
		for sp in caselle_eq:
			(caselle_eq[sp] as Casella).imposta(eq.get(sp), false)
			(caselle_eq[sp] as Casella).tooltip_text = testo_oggetto(eq.get(sp))
		_riempi_personaggio()
	if abilita.visible:
		_riempi_abilita()
	if scuderia.visible:
		_riempi_scuderia()


# ------------------------------------------------------------------ casella di un oggetto
class Casella:
	extends Control
	signal sinistro(indice: int)
	signal destro(indice: int)

	var indice := 0
	var voce = null
	var scelta := false
	var spazio := ""            # per le caselle dell'equipaggiamento: weapon, head, body, feet
	var finestre                # Finestre

	func _init() -> void:
		custom_minimum_size = Vector2(46, 46)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _get_drag_data(_p: Vector2) -> Variant:
		if not (voce is Dictionary) or not Dati.ITEMS.has(voce.id):
			return null
		set_drag_preview(IconeOggetti.Vista.new(String(voce.id), 44.0, IconeOggetti.rarita(String(voce.id), voce), int(voce.get("up", 0))))
		return {"tipo": "ogg", "i": indice, "id": voce.id, "eq": spazio}

	func _make_custom_tooltip(for_text: String) -> Object:
		if for_text.is_empty() or not (voce is Dictionary) or not Dati.ITEMS.has(voce.id):
			return null
		return IconeOggetti.tooltip(for_text, String(voce.id), IconeOggetti.rarita(String(voce.id), voce), int(voce.get("up", 0)))

	func _can_drop_data(_p: Vector2, d: Variant) -> bool:
		return d is Dictionary and String(d.get("tipo", "")) == "ogg"

	func _drop_data(_p: Vector2, d: Variant) -> void:
		if finestre != null:
			finestre.rilascia(d, self)

	func imposta(v, selezionata: bool) -> void:
		if v == voce and selezionata == scelta:
			return
		voce = v
		scelta = selezionata
		queue_redraw()

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				sinistro.emit(indice)
			elif ev.button_index == MOUSE_BUTTON_RIGHT:
				destro.emit(indice)
			accept_event()

	func _draw() -> void:
		var bordo := Color(0.35, 0.3, 0.2)
		var it: Dictionary = {}
		if voce is Dictionary and Dati.ITEMS.has(voce.id):
			it = Dati.ITEMS[voce.id]
		draw_style_box(Hud.stile(Color(0.1, 0.09, 0.08, 0.95), Color(1.0, 0.9, 0.5) if scelta else bordo, 4, 3 if scelta else 2), Rect2(Vector2.ZERO, size))
		if it.is_empty():
			return
		var f := ThemeDB.fallback_font
		# icona disegnata: fondo e cornice seguono la rarità, in alto a sinistra il potenziamento
		IconeOggetti.disegna(self, String(voce.id), Rect2(3, 3, size.x - 6, size.y - 6), false, IconeOggetti.rarita(String(voce.id), voce), int(voce.get("up", 0)))
		if scelta:
			draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color(1.0, 0.9, 0.5), false, 2.5)
		if int(voce.get("n", 1)) > 1:
			var t := str(int(voce.n))
			var lt := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string_outline(f, Vector2(size.x - lt - 4, size.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, 3, Color.BLACK)
			draw_string(f, Vector2(size.x - lt - 4, size.y - 4), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
