class_name PrimiPassi
extends PanelContainer
## I primi passi di chi comincia da zero: una striscia sopra la barra, una cosa sola alla volta, detta quando serve, che se ne va appena la si è fatta. Solo per i personaggi nuovi (il server
## manda `pas`, i passi già fatti: uno per bit; gli altri hanno tutto fatto). La crocetta li chiude per sempre. Non ferma niente e non obbliga a niente.
## Un passo ha `pronto` (quando ha senso dirlo) e `fatto` (quando si è imparato); fra quelli pronti si dice il primo della lista.

const PASSI := [
	{"id": "cammina", "emblema": "avanti", "t": "{avanti} {sinistra} {indietro} {destra} per *camminare*. Col *tasto destro* del mouse premuto ti guardi attorno."},
	{"id": "maestro", "emblema": "bussola", "t": "La *freccia* accanto alla missione sa la strada. Seguila fino all'Eremita Shou, e *clicca* su di lui."},
	{"id": "bersaglio", "emblema": "colpo", "t": "*Clicca* un nemico, o premi {bersaglio}: diventa il tuo bersaglio.",
		"fantoccio": "I *fantocci* di paglia accanto alla porta non rispondono ai colpi: *cliccane* uno, o premi {bersaglio}, e provaci la mano."},
	{"id": "colpo", "emblema": "colpo", "t": "Tieni *premuto* <colpo>. Ti porta addosso al nemico, e colpisce finché non lasci."},
	{"id": "finale", "emblema": "lama", "t": "Ogni colpo ti lascia un segno sotto la vita. Quando ne hai almeno *tre* premi <finale>: è il *colpo finale*, e li usa tutti."},
	{"id": "area", "emblema": "colpo", "t": "Ne hai tre addosso: <area> li prende *tutti insieme*."},
	{"id": "spezza", "emblema": "voce", "t": "Hai imparato a *spezzare i lanci*. Se sopra un nemico si riempie una barra arancione, <interr> lo ferma prima che colpisca.", "letto": 9.0},
	{"id": "via", "emblema": "classe", "t": "È ora di scegliere una *Via*: tecniche sue, e un modo suo di combattere. Apri le Abilità, {abilita}."},
	{"id": "resto", "emblema": "aiuto", "t": "Adesso sai come si fa. Il resto lo trovi nell'aiuto, {aiuto}. *Buona strada.*", "letto": 8.0},
]
const TUTTI := (1 << 9) - 1
const DOPO := 1.1                             # quanto resta la spunta prima del passo dopo

var gioco
var fatti := TUTTI
var _ora := -1                                # quale si sta dicendo
var _testo: RichTextLabel
var _segno: Control
var _t := 0.0                                 # da quanto si legge
var _riposa := 0.0
var _spunta := 0.0
var _metri := 0.0
var _dove := Vector2.INF
var _usate := {}                              # posto della tecnica → quante volte
var _bene := false                            # un colpo finale con almeno tre segni


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := Stile.Targa.new(16, 9)
	s.alto = Color(0.07, 0.055, 0.045, 0.90)
	s.basso = Color(0.035, 0.028, 0.025, 0.93)
	s.filo = Color(Stile.ORO, 0.75)
	s.spesso = 1.4
	add_theme_stylebox_override("panel", s)
	var r := Stile.riga(13)
	add_child(r)
	_segno = Control.new()
	_segno.custom_minimum_size = Vector2(34, 34)
	_segno.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_segno.draw.connect(_disegna_segno)
	r.add_child(_segno)
	_testo = RichTextLabel.new()
	_testo.bbcode_enabled = true
	_testo.fit_content = true
	_testo.scroll_active = false
	_testo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_testo.custom_minimum_size.x = 470
	_testo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_testo.add_theme_font_size_override("normal_font_size", 18)
	_testo.add_theme_color_override("default_color", Stile.TESTO)
	r.add_child(_testo)
	var x := Finestra.Croce.new()
	x.tooltip_text = "Non mi servono: non mostrarli più"
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(func() -> void: _segna(TUTTI))
	r.add_child(x)


func _ready() -> void:
	set_process(false)                          # finché `comincia` non dice che serve


## `m`: il messaggio d'ingresso. Chi è già cresciuto non ne ha bisogno.
func comincia(m: Dictionary) -> void:
	fatti = int(m.get("pas", TUTTI)) & TUTTI
	set_process(fatti != TUTTI)


## Una mia tecnica è partita (gioco.gd).
func usata(sk: Dictionary) -> void:
	if fatti == TUTTI:
		return
	var p := "interr" if sk.get("interrupt", false) else String(sk.get("posto", ""))
	_usate[p] = int(_usate.get(p, 0)) + 1
	if p == "finale" and int(gioco.io.get("pts", 0)) >= 3:
		_bene = true


func _segna(bit: int) -> void:
	fatti |= bit
	Rete.manda({"t": "passi", "n": fatti})
	if bit == TUTTI:
		visible = false
		set_process(false)


func _pronto(id: String) -> bool:
	var io: Dictionary = gioco.io
	var lvl := int(io.get("lvl", 1))
	match id:
		"cammina": return true
		"maestro": return _ha_fatto("cammina") and _catena() == 0
		"bersaglio": return _catena() >= 1 and _vicini(26.0) > 0
		"colpo": return _ha_fatto("bersaglio") and _tasto("colpo") != ""
		"finale": return _ha_fatto("colpo") and _tasto("finale") != "" and int(io.get("pts", 0)) >= 2 and _vicini(20.0) > 0
		"area": return _ha_fatto("colpo") and _tasto("area") != "" and _vicini(6.0) >= 3
		"spezza": return _ha_fatto("colpo") and _tasto("interr") != "" and lvl >= 3
		"via": return lvl >= int(Dati.costanti.VIA_LEVEL) and io.get("via") == null
		"resto": return _ha_fatto("via")
	return false


func _fatto(id: String) -> bool:
	match id:
		"cammina": return _metri > 9.0
		"maestro": return _catena() >= 1
		"bersaglio": return gioco.bersaglio != null and gioco.ostile(gioco.bersaglio)
		"colpo": return int(_usate.get("colpo", 0)) >= 4
		"finale": return _bene
		"area": return int(_usate.get("area", 0)) >= 1
		"spezza": return int(_usate.get("interr", 0)) >= 1
		"via": return gioco.io.get("via") != null
	return false


func _ha_fatto(id: String) -> bool:
	for i in range(PASSI.size()):
		if String(PASSI[i].id) == id:
			return fatti & (1 << i) != 0
	return true


## A che punto è la storia: quante missioni della catena sono fatte.
func _catena() -> int:
	return int(gioco.missioni.stato.get("cat", 0)) if gioco.missioni != null else 0


## Quanti nemici ci sono entro `m` metri; `veri`: senza contare i fantocci d'addestramento.
func _vicini(m: float, veri := false) -> int:
	var n := 0
	for e: Entita in gioco.ents.values():
		if gioco.ostile(e) and Vector2(e.x - gioco.me.x, e.z - gioco.me.z).length() < m and not (veri and Dati.MOBS.get(String(e.info.get("ty", "")), {}).get("dummy", false)):
			n += 1
	return n


## Il tasto della barra che ha una tecnica di quel posto (colpo, area, finale, interr): "{barra_3}", o "" se non c'è.
func _tasto(posto: String) -> String:
	var qb: Array = gioco.barra()
	for i in range(qb.size()):
		if qb[i] is Dictionary and qb[i].get("k") == "s":
			var sk: Dictionary = Dati.SKILLS.get(String(qb[i].id), {})
			if (posto == "interr" and sk.get("interrupt", false)) or String(sk.get("posto", "")) == posto:
				return "{barra_%d}" % (i + 1) if int(gioco.io.get("lvl", 1)) >= int(sk.get("lvl", 1)) else ""
	return ""


func _process(dt: float) -> void:
	if gioco == null or gioco.me == null or gioco.io.is_empty():
		return
	if int(gioco.io.get("lvl", 1)) >= 9:          # è già andato avanti da solo
		_segna(TUTTI)
		return
	var qui := Vector2(gioco.me.x, gioco.me.z)
	if _dove != Vector2.INF and _dove.distance_to(qui) < 4.0:
		_metri += _dove.distance_to(qui)
	_dove = qui
	if _spunta > 0.0:
		_spunta -= dt
		_segno.queue_redraw()
		if _spunta <= 0.0:
			_ora = -1
			_riposa = 0.35
		return
	_riposa -= dt
	# quelli imparati da soli non si dicono nemmeno
	for i in range(PASSI.size()):
		if i != _ora and fatti & (1 << i) == 0 and _fatto(String(PASSI[i].id)):
			_segna(1 << i)
	if _ora >= 0:
		_t += dt
		var p: Dictionary = PASSI[_ora]
		if _fatto(String(p.id)) or (p.has("letto") and _t > float(p.letto)):
			_segna(1 << _ora)
			_spunta = DOPO
			Suoni.suona("ui_conferma", -4.0)
			_segno.queue_redraw()
		elif _t > 3.0 and not _pronto(String(p.id)):          # non è più il momento (il branco è caduto, si è andati altrove)
			_ora = -1
	elif _riposa <= 0.0:
		for i in range(PASSI.size()):
			if fatti & (1 << i) == 0 and _pronto(String(PASSI[i].id)):
				_di(i)
				break
	var occupato: bool = int(gioco.io.get("dead", 0)) == 1 or not Finestra.pila.is_empty()
	var mostra := _ora >= 0 and not occupato
	if mostra != visible:
		visible = mostra
		if mostra:
			_posa()
	if visible:
		modulate.a = minf(1.0, modulate.a + dt * 5.0)


func _di(i: int) -> void:
	_ora = i
	_t = 0.0
	modulate.a = 0.0
	var t := String(PASSI[i].t)
	if PASSI[i].has("fantoccio") and _vicini(26.0, true) == 0:      # dentro le mura ci sono solo quelli di paglia
		t = String(PASSI[i].fantoccio)
	for posto in ["colpo", "area", "finale", "interr"]:
		t = t.replace("<%s>" % posto, _tasto(posto))
	var re := RegEx.create_from_string("\\*(.+?)\\*")
	t = re.sub(t, "[color=#ffe7b0]$1[/color]", true)
	re = RegEx.create_from_string("\\{([a-z_0-9]+)\\}")
	t = re.sub(t, "[bgcolor=#3a2a1cdd][color=#ffd98a] {$1} [/color][/bgcolor]", true)
	_testo.text = Tasti.sostituisci(t, true)
	_segno.queue_redraw()
	_posa()


## Sopra la barra, al centro, e sopra agli avvisi rossi («Nessun bersaglio»).
func _posa() -> void:
	reset_size()
	var s: Vector2 = gioco.hud.radice.size
	position = Vector2((s.x - size.x) * 0.5, s.y - 212.0 - size.y)
	_posa_dopo.call_deferred()


func _posa_dopo() -> void:                     # il testo che va a capo sa quant'è alto solo dopo
	if gioco != null and is_inside_tree():
		reset_size()
		var s: Vector2 = gioco.hud.radice.size
		position = Vector2((s.x - size.x) * 0.5, s.y - 212.0 - size.y)


func _disegna_segno() -> void:
	if _ora < 0:
		return
	if _spunta > 0.0:                           # fatto: la spunta si disegna da sola
		var k := clampf((DOPO - _spunta) / 0.22, 0.0, 1.0)
		var a := Vector2(7, 18)
		var b := Vector2(14, 26)
		var c := Vector2(28, 8)
		_segno.draw_line(a, a.lerp(b, minf(1.0, k * 2.0)), Missioni.VERDE, 4.0, true)
		if k > 0.5:
			_segno.draw_line(b, b.lerp(c, (k - 0.5) * 2.0), Missioni.VERDE, 4.0, true)
	else:
		Emblemi.disegna(_segno, String(PASSI[_ora].emblema), Rect2(0, 0, 34, 34))
