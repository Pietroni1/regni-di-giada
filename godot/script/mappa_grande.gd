class_name MappaGrande
extends Finestra
## La mappa (M). A sinistra la carta dipinta (tools/godot/mappe_dipinte.py): la rotella la ingrandisce, trascinandola si sposta,
## un clic destro ci mette il proprio segno. A destra le terre: i tre regni e i Sentieri Lontani. Dentro una Prova c'è la sua
## pianta, con le strade della settimana.
##   apri_chiudi()        tasto M                        mostra(punto)   apre sulla terra giusta, centrata lì (dal diario)
##   segno                Vector2 o null: lo mostrano anche la minimappa e il promemoria
## Missioni e boss si disegnano da sé sulla carta (missioni.gd e altolivello.gd → `disegna_mappa(veduta, etichette)`).

const MEZZO := 262.0                  # si mostra il mondo da −262 a +262 (oltre ci sono solo i monti di confine)
const FIANCO := 292.0                 # la colonna di destra

## I nomi delle zone: per ognuna i posti da provare, in metri; il primo libero vince.
const ZONE := [
	{"nome": "Altopiano delle Spade Spezzate", "liv": [17, 28], "dove": [[0, 46], [0, -32], [0, 76]]},
	{"nome": "Terre di Confine", "liv": [8, 18], "dove": [[0, 116], [30, 190]]},
	{"nome": "Terre di Confine", "liv": [8, 18], "dove": [[-118, -62], [-120, -112], [-150, -20]]},
	{"nome": "Terre di Confine", "liv": [8, 18], "dove": [[108, -92], [138, 8], [90, -60]]},
	{"nome": "Monti Nebbiosi", "liv": [], "dove": [[0, 246], [-60, 246], [60, 246]]},
]
const ANELLI := {"fenice": "Piana dei Ciliegi Rossi", "tigre": "Boschi del Sussurro", "drago": "Riva delle Gru"}
const POSTI_ANELLI := {"fenice": [[0, -118], [-72, -128], [78, -122]], "tigre": [[-112, 78], [-118, 142], [-168, 40]], "drago": [[104, 92], [118, 146], [168, 42]]}

## Il colore delle terre nelle schede.
const TINTE := {"": Color(0.66, 0.58, 0.36), "selva": Color(0.46, 0.58, 0.30), "distesa": Color(0.86, 0.46, 0.24), "vestigia": Color(0.60, 0.55, 0.50), "lago": Color(0.32, 0.58, 0.60), "arena": Color(0.80, 0.22, 0.20)}

var gioco
var segno: Variant = null             # Vector2 in metri
var veduta: Veduta
var _pianta: Control
var _fianco: VBoxContainer
var _bassa := false                          # poca altezza: schede strette e testi brevi
var _regni := true                    # dentro una Prova: si guardano i regni invece della pianta
var _schede := {}                     # id della terra → Terra
var _nota: Label
var _come: HBoxContainer
var _aiuto: Label
var _t := 0.0


func _init() -> void:
	super("mappa", "Mappa", "mappa", 980, "mappa")
	posto = Vector2(0.5, 0.4)


func costruisci() -> void:
	var due := Stile.riga(14)
	corpo.add_child(due)
	veduta = Veduta.new()
	veduta.mappa = self
	due.add_child(veduta)
	_pianta = Control.new()
	_pianta.visible = false
	_pianta.clip_contents = true
	_pianta.draw.connect(_disegna_pianta)
	due.add_child(_pianta)
	_fianco = Stile.colonna(7)
	_fianco.custom_minimum_size.x = FIANCO
	due.add_child(_fianco)
	aperta.connect(func() -> void:
		_regni = not _in_prova()
		_rifai()
		if _regni:
			scegli(qui()))


func apri_chiudi() -> void:
	inverti()


## Apre la mappa su un punto del mondo e lo indica per qualche secondo.
func mostra(p: Vector2) -> void:
	apri()
	davanti()
	_regni = true
	_rifai()
	scegli(Mappe.mappa_a(p.x, p.y))
	veduta.guarda(p, 2.3 if veduta.quale == "" else 1.7)


func _in_prova() -> bool:
	return gioco != null and gioco.cripta != null and gioco._dentro


## La terra in cui ci si trova ("" = i tre regni).
func qui() -> String:
	return Mappe.mappa_a(gioco.me.x, gioco.me.z) if gioco.me != null and not gioco._dentro else ""


## La carta prende tutta l'altezza che c'è: quadrata, più grande possibile.
func _sistema() -> void:
	if veduta != null:
		var a := _area()
		var lato := floorf(clampf(minf(a.size.y - 92.0, a.size.x - FIANCO - 74.0), 330.0, 820.0))
		for c: Control in [veduta, _pianta]:
			if c.custom_minimum_size.x != lato:
				c.custom_minimum_size = Vector2(lato, lato)
		larga = lato + 14.0 + FIANCO
		if (lato < 560.0) != _bassa:                 # schermo basso (o interfaccia ingrandita): la colonna si stringe
			_bassa = lato < 560.0
			if visible and gioco != null:
				var scelta: String = veduta.quale
				_rifai()
				if _regni:
					scegli(scelta)
	super()


# ------------------------------------------------------------------ la colonna di destra
func _rifai() -> void:
	Finestre.svuota(_fianco)
	_schede.clear()
	var prova := _in_prova()
	titolo.text = "Mappa" if _regni else "La pianta della Prova"
	veduta.visible = _regni
	_pianta.visible = not _regni
	if prova:
		_fianco.add_child(Stile.segmenti(["La Prova", "I Regni"], 1 if _regni else 0, func(i: int) -> void:
			_regni = i == 1
			_rifai.call_deferred()
			if _regni:
				scegli.call_deferred("")))
	if not _regni:
		_strade()
		return
	var gruppo := ButtonGroup.new()
	for id: String in [""] + Mappe.definizioni().keys():
		var s := Terra.new(id, self, 50.0 if _bassa else 60.0)
		s.button_group = gruppo
		s.pressed.connect(scegli.bind(id))
		_schede[id] = s
		_fianco.add_child(s)
	_fianco.add_child(Stile.molla())
	var r := PanelContainer.new()
	r.theme_type_variation = "Riquadro"
	_fianco.add_child(r)
	var v := Stile.colonna(6)
	r.add_child(v)
	_nota = Stile.testo("", 15, Stile.TESTO_2)
	v.add_child(_nota)
	_come = Stile.riga(8)
	v.add_child(_come)
	_aiuto = Stile.testo("Rotella: ingrandisci  ·  trascina: sposta\nClic destro: metti o togli il tuo segno", 15, Stile.TESTO_3)
	_aiuto.visible = not _bassa
	_fianco.add_child(_aiuto)


## Mostra una terra sulla carta.
func scegli(id: String) -> void:
	if not _regni or not _schede.has(id):
		return
	veduta.terra(id)
	for k in _schede:
		_schede[k].set_pressed_no_signal(k == id)
	Finestre.svuota(_come)
	if id == "":
		_nota.text = "Tre regni attorno a un altopiano conteso. Più ci si allontana dai villaggi, più quello che si incontra è forte."
		_come.visible = false
		return
	var m: Dictionary = Mappe.definizioni()[id]
	_nota.text = String(m.breve if _bassa and m.has("breve") else m.desc)
	_come.visible = true
	var basso: bool = int(gioco.io.get("lvl", 1)) < int(m.minLvl)
	_come.add_child(Stile.una_riga("Ti ci porta la Viandante Lu", 15, Stile.TESTO))
	_come.add_child(Stile.molla())
	if basso:
		_come.add_child(Stile.una_riga("dal %d" % int(m.minLvl), 15, Stile.BRACE))
	elif int(m.get("prezzo", 0)) > 0:
		_come.add_child(Pezzi.Tael.new(int(m.prezzo), 15))
	else:
		_come.add_child(Stile.una_riga("gratis", 15, Missioni.VERDE))


func _strade() -> void:
	var c = gioco.cripta
	var V: Dictionary = c.composta.variante
	_fianco.add_child(Stile.titolo(String(c.definizione.name), 22))
	if String(V.get("nome", "")) != "":
		_fianco.add_child(Stile.testo("Questa settimana: " + String(V.nome), 16, Color(1.0, 0.70, 0.52)))
		_fianco.add_child(Stile.testo(String(V.nota), 15, Stile.TESTO_2))
	_fianco.add_child(Pezzi.capitolo("Le strade"))
	for s: Dictionary in c.strade():
		var h := Stile.riga(9)
		_fianco.add_child(h)
		var q := Control.new()
		q.custom_minimum_size = Vector2(16, 22)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var col: Color = s.colore if s.aperta else (s.colore as Color).darkened(0.65)
		q.draw.connect(func() -> void: Missioni.rombo(q, Vector2(8, 12), 6.0, col))
		h.add_child(q)
		var v := Stile.colonna(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		var r := Stile.riga(8)
		v.add_child(r)
		var n := Stile.una_riga(String(s.nome), 16, Stile.TESTO if s.aperta else Stile.TESTO_3)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.clip_text = true
		r.add_child(n)
		r.add_child(Stile.una_riga("forze %d%%" % int(s.forze) if s.aperta else "chiusa", 15, Stile.ORO_CHIARO if s.aperta else Stile.BRACE))
		if String(s.nota) != "":
			v.add_child(Stile.testo(String(s.nota), 15, Stile.TESTO_3))
	_fianco.add_child(Stile.molla())


func _process(dt: float) -> void:
	# il segno sparisce quando ci si arriva
	if segno != null and gioco != null and gioco.me != null and not gioco._dentro and Vector2(gioco.me.x, gioco.me.z).distance_to(segno) < 5.0:
		segno = null
		_segno_cambiato()
	if not visible:
		return
	_t -= dt
	if _t <= 0.0:
		_t = 0.1
		if _regni:
			veduta.queue_redraw()
			for k in _schede:
				_schede[k].guarda()
		else:
			_pianta.queue_redraw()


func metti_segno(p: Variant) -> void:
	segno = p
	Suoni.suona("ui_scelta" if p != null else "ui_indietro")
	_segno_cambiato()


func _segno_cambiato() -> void:
	veduta.queue_redraw()
	if gioco.missioni != null:
		gioco.missioni.elenco.aggiorna()


func _disegna_pianta() -> void:
	var r := Rect2(Vector2.ZERO, _pianta.size)
	var rid := _pianta.get_canvas_item()
	Stile.d_riempi(rid, PackedVector2Array([r.position, Vector2(r.end.x, 0), r.end, Vector2(0, r.end.y)]), Color(0.090, 0.064, 0.046), Color(0.036, 0.026, 0.021))
	if _in_prova():
		gioco.cripta.disegna_pianta(_pianta, r.grow(-18.0), Vector3(gioco.me.x, 0, gioco.me.z), gioco.me.r, true, float(gioco.prova.get("forces", -1.0)))
	Pezzi.cornice_icona(_pianta, r, Color(Stile.ORO, 0.8), 9.0, 1.4)


## Punto della carta di un punto del mondo (null se è in un'altra terra o fuori).
func punto_mappa(x: float, z: float) -> Variant:
	return veduta.punto(x, z)


## Nome della zona nel mondo aperto, con gli stessi nomi di `zoneAt` nel server (la usa anche l'interfaccia: `Gioco.nome_zona`).
static func zona_mondo(x: float, z: float) -> String:
	var qui_v := Vector2(x, z)
	for kid: String in Dati.KINGDOMS:
		var v: Dictionary = Dati.KINGDOMS[kid].village
		if qui_v.distance_to(Vector2(float(v.x), float(v.z))) < float(Dati.costanti.SAFE_RADIUS):
			return String(Dati.KINGDOMS[kid].villageName)
	for l: Dictionary in Dati.gioco.get("LUOGHI", []):
		if qui_v.distance_to(Vector2(float(l.x), float(l.z))) < float(l.quiete):
			return String(l.nome)
	if maxf(absf(x), absf(z)) > 236.0:
		return "Monti Nebbiosi"
	var c: Dictionary = Dati.costanti.CENTER
	if qui_v.distance_to(Vector2(float(c.x), float(c.z))) < 95.0:
		return "Altopiano delle Spade Spezzate"
	for kid: String in Dati.KINGDOMS:
		var v: Dictionary = Dati.KINGDOMS[kid].village
		if qui_v.distance_to(Vector2(float(v.x), float(v.z))) < 125.0:
			return String(ANELLI.get(kid, ""))
	return "Terre di Confine"


## I livelli di una zona del mondo aperto, [] se non ne ha.
static func livelli_zona(nome: String) -> Array:
	if nome in ANELLI.values():
		return [1, 8]
	for z: Dictionary in ZONE:
		if z.nome == nome:
			return z.liv
	return []


# ------------------------------------------------------------------ una terra nella colonna
class Terra:
	extends Stile.Carta
	var id := ""
	var mappa: MappaGrande
	var _tondo: Control
	var _segni: Control
	var _stato := "?"
	var _missioni := 0
	var _pronte := 0
	var _boss := false
	var _qui := false

	func _init(chi: String, m: MappaGrande, alta := 60.0) -> void:
		super(alta, TINTE.get(chi, Stile.ORO))
		id = chi
		mappa = m
		dentro.add_theme_constant_override("separation", 11)
		var margini: MarginContainer = dentro.get_parent()
		margini.add_theme_constant_override("margin_left", 8)
		margini.add_theme_constant_override("margin_right", 10)
		margini.add_theme_constant_override("margin_top", 4)
		margini.add_theme_constant_override("margin_bottom", 4)
		_tondo = Sentieri.Tondino.new(chi, alta - 10.0, TINTE.get(chi, Stile.ORO))
		dentro.add_child(_tondo)
		var v := Stile.colonna(-1)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dentro.add_child(v)
		var d: Dictionary = Mappe.definizioni().get(chi, {})
		var n := Stile.scritta(String(d.get("nome", "I tre regni")), 18, Stile.ORO_CHIARO)
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(n)
		var chiusa: bool = not d.is_empty() and int(m.gioco.io.get("lvl", 1)) < int(d.minLvl)
		var sotto := "Livelli 1-28"
		if not d.is_empty():
			sotto = "Livelli %d-%d" % [int(d.liv[0]), int(d.liv[1])] if d.get("liv") is Array else "Duelli fra i regni"
			if chiusa:
				sotto = "Si apre al livello %d" % int(d.minLvl)
		var due := Stile.riga(6)
		v.add_child(due)
		due.add_child(Stile.una_riga(sotto, 15, Stile.BRACE if chiusa else Stile.TESTO_2))
		_segni = Control.new()                       # accanto ai livelli: sulla riga del nome lo accorciavano
		_segni.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_segni.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_segni.draw.connect(_disegna_segni)
		due.add_child(_segni)
		guarda()

	## Che cosa c'è lì adesso: io, missioni, un boss sveglio.
	func guarda() -> void:
		var g = mappa.gioco
		_missioni = 0
		_pronte = 0
		_boss = false
		_qui = not g._dentro and mappa.qui() == id
		if g.missioni != null:
			for o in g.missioni.obiettivi():
				if Mappe.mappa_a(o.p.x, o.p.y) == id:
					_missioni += 1
					_pronte += int(o.ok)
		if g.altolivello != null:
			for b in g.altolivello.segni_boss():
				if b.vivo and Mappe.mappa_a(b.p.x, b.p.y) == id:
					_boss = true
		var s := "%d %d %s %s" % [_missioni, _pronte, _boss, _qui]
		if s != _stato:
			_stato = s
			_segni.queue_redraw()

	func _disegna_segni() -> void:
		var x := _segni.size.x - 9.0
		var y := _segni.size.y * 0.5
		if _qui:
			Minimappa.freccia(_segni, Vector2(x, y), PI, 8.5)
			x -= 22.0
		if _boss:
			Pezzi.rango(_segni, Vector2(x, y), 7.5, 2, Color(0.95, 0.32, 0.26))
			x -= 22.0
		if _missioni > 0:
			Missioni.rombo(_segni, Vector2(x, y), 5.6, Missioni.VERDE if _pronte > 0 else Missioni.ORO)


# ------------------------------------------------------------------ la carta
class Veduta:
	extends Control
	const FITTO := 5.0                    # pixel per metro al massimo ingrandimento
	const VICINO := 2.9                   # da qui in poi si leggono i PNG dei villaggi
	var mappa: MappaGrande
	var quale := ""
	var zoom := 1.0
	var centro := Vector2.ZERO            # metri
	var _meta := 1.0                      # l'ingrandimento a cui si sta andando
	var _perno := Vector2.ZERO            # il punto dello schermo che resta fermo mentre si ingrandisce
	var _fermo := Vector2.ZERO            # …e i metri che ci stanno sotto
	var _preso := false
	var _cose: Array = []                 # ciò che ha una descrizione: [punto, raggio, Callable → Control]
	var _richiamo := Vector2.INF          # il punto indicato da `guarda`
	var _richiamo_t := 0.0

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_STOP
		var v := Stile.colonna(5)
		v.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		v.position = Vector2(-42, 10)
		add_child(v)
		for q in [["+", "Ingrandisci", func() -> void: ingrandisci(1.6, size * 0.5)], ["−", "Riduci", func() -> void: ingrandisci(1.0 / 1.6, size * 0.5)], ["", "Dove sono", torna_a_me]]:
			v.add_child(Comando.new(q[0], q[1], q[2]))

	func _notification(cosa: int) -> void:
		if cosa == NOTIFICATION_RESIZED:
			_limita()

	# ---- la terra che si guarda
	func terra(id: String) -> void:
		if id == quale and centro != Vector2.ZERO:
			return
		quale = id
		zoom = 1.0
		_meta = 1.0
		centro = mezzo()
		_richiamo = Vector2.INF
		queue_redraw()

	## Il centro della terra, in metri.
	func mezzo() -> Vector2:
		var d: Dictionary = Mappe.definizioni().get(quale, {})
		return Vector2(float(d.get("cx", 0.001)), float(d.get("cz", 0.001)))

	## Quanti metri dal centro al bordo della carta, senza ingrandire.
	func raggio() -> float:
		var d: Dictionary = Mappe.definizioni().get(quale, {})
		if d.is_empty():
			return MEZZO
		return float(d.distNicchia) + 26.0 if String(d.tipo) == "arena" else float(d.raggio) + 16.0

	func scala() -> float:
		return size.x * 0.5 / raggio() * zoom

	func su(x: float, z: float) -> Vector2:
		return size * 0.5 + (Vector2(x, z) - centro) * scala()

	func giu(p: Vector2) -> Vector2:
		return centro + (p - size * 0.5) / scala()

	## Come `su`, ma null se il punto sta in un'altra terra o fuori dalla carta.
	func punto(x: float, z: float) -> Variant:
		if Mappe.mappa_a(x, z) != quale or (quale == "" and maxf(absf(x), absf(z)) > MEZZO + 40.0):
			return null
		var p := su(x, z)
		return p if Rect2(Vector2.ZERO, size).grow(-4.0).has_point(p) else null

	func _limita() -> void:
		var r := raggio()
		var gioco_largo := maxf(0.0, r - r / zoom)
		var m := mezzo()
		centro = Vector2(clampf(centro.x, m.x - gioco_largo, m.x + gioco_largo), clampf(centro.y, m.y - gioco_largo, m.y + gioco_largo))

	func ingrandisci(k: float, p: Vector2) -> void:
		_meta = clampf(_meta * k, 1.0, maxf(1.0, FITTO / (size.x * 0.5 / raggio())))
		_perno = p
		_fermo = giu(p)

	func guarda(p: Vector2, quanto: float) -> void:
		zoom = clampf(quanto, 1.0, maxf(1.0, FITTO / maxf(0.01, size.x * 0.5 / raggio())))
		_meta = zoom
		centro = p
		_limita()
		_richiamo = p
		_richiamo_t = 0.0
		queue_redraw()

	func torna_a_me() -> void:
		var g = mappa.gioco
		if g._dentro:
			return
		mappa.scegli(mappa.qui())
		guarda(Vector2(g.me.x, g.me.z), maxf(zoom, 2.0))

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		if absf(_meta - zoom) > 0.002:
			zoom = lerpf(zoom, _meta, 1.0 - exp(-dt * 13.0))
			if absf(_meta - zoom) < 0.004:
				zoom = _meta
			centro = _fermo - (_perno - size * 0.5) / scala()
			_limita()
			queue_redraw()
		if _richiamo != Vector2.INF:
			_richiamo_t += dt
			queue_redraw()
			if _richiamo_t > 4.5:
				_richiamo = Vector2.INF

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			match ev.button_index:
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
					if ev.pressed:
						ingrandisci(1.28 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.28, ev.position)
				MOUSE_BUTTON_LEFT:
					_preso = ev.pressed
					if ev.double_click:
						ingrandisci(1.9, ev.position)
				MOUSE_BUTTON_RIGHT:
					if ev.pressed:
						var q := giu(ev.position)
						var mio: bool = mappa.segno != null and Mappe.mappa_a(mappa.segno.x, mappa.segno.y) == quale and su(mappa.segno.x, mappa.segno.y).distance_to(ev.position) < 16.0
						mappa.metti_segno(null if mio else q)
			accept_event()
		elif ev is InputEventMouseMotion:
			if _preso:
				centro -= ev.relative / scala()
				_meta = zoom
				_limita()
			queue_redraw()

	# ---- descrizioni
	func _sotto(p: Vector2) -> Array:
		for i in range(_cose.size() - 1, -1, -1):
			if (_cose[i][0] as Vector2).distance_to(p) < float(_cose[i][1]):
				return _cose[i]
		return []

	func _get_tooltip(p: Vector2) -> String:
		return "" if _preso or _sotto(p).is_empty() else str(_sotto(p)[0])

	func _make_custom_tooltip(_t: String) -> Object:
		var c := _sotto(get_local_mouse_position())
		return (c[2] as Callable).call() if not c.is_empty() else null

	## Quanto è lontano un punto, detto a parole.
	func lontano(p: Vector2) -> String:
		var g = mappa.gioco
		return "%s da qui" % g.missioni.quanto_manca(p) if g.missioni != null and not g._dentro and mappa.qui() == quale else ""

	# ---- disegno
	func _draw() -> void:
		var g = mappa.gioco
		if g == null or g.me == null:
			return
		var rid := get_canvas_item()
		var tutto := Rect2(Vector2.ZERO, size)
		var q := Minimappa.carta(quale)
		draw_rect(tutto, Color(0.066, 0.043, 0.035))                    # il tavolo su cui sta la carta: nero come i suoi orli bruciati
		if q[0] != null:
			var rm: Rect2 = q[1]
			var t: Texture2D = q[0]
			var a := (giu(Vector2.ZERO) - rm.position) / rm.size * t.get_size()
			var b := (giu(size) - rm.position) / rm.size * t.get_size()
			draw_texture_rect_region(t, tutto, Rect2(a, b - a))
		_cose.clear()
		var e := Pezzi.Etichette.new(tutto)
		e.tieni(Vector2(size.x - 25, 62), 58.0)                   # i comandi
		var qui: bool = not g._dentro and mappa.qui() == quale
		var icone := 11.5 + minf(4.5, (scala() - 1.2) * 1.8)
		# le cose che hanno un'icona tengono il loro posto prima che si scriva qualunque nome
		var luoghi: Array = _luoghi_di(quale)
		var da_vicino: bool = quale == "" and scala() > VICINO
		for l in luoghi:
			l["s"] = su(l.p.x, l.p.y)
			l["r"] = icone * float(l.get("peso", 1.0))
			if da_vicino and l.get("grosso", false):        # dentro un villaggio il nome sta sopra le mura: la piazza è di chi ci vive
				l["fuori"] = true
			elif tutto.has_point(l.s):
				e.tieni(l.s, l.r)
		if qui:
			e.tieni(su(g.me.x, g.me.z), 13.0)
		if quale == "":
			_confini(rid)
		else:
			_giro(rid)
		if g.missioni != null:
			g.missioni.disegna_mappa(self, e)
		if g.altolivello != null:
			g.altolivello.disegna_mappa(self, e)
		_scrivi_zone(e)
		for l in luoghi:
			if l.has("fuori"):
				_nome_villaggio(l, e)
			elif tutto.grow(30.0).has_point(l.s):
				_luogo(l, e)
		if da_vicino:
			_png(e)
		_gente(e, qui)
		_segno_mio(e)
		if qui:
			var p := su(g.me.x, g.me.z)
			var bat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.005)
			draw_arc(p, 15.0 + 4.0 * bat, 0.0, TAU, 32, Color(0.01, 0.015, 0.05, 0.55), 4.0, true)
			draw_arc(p, 15.0 + 4.0 * bat, 0.0, TAU, 32, Color(1.0, 0.94, 0.62, 0.95 - 0.45 * bat), 2.0, true)
			Minimappa.freccia(self, p, g.me.r, 12.0)
		if _richiamo != Vector2.INF:
			var p := su(_richiamo.x, _richiamo.y)
			for i in range(3):
				var f := fmod(_richiamo_t * 0.9 + i / 3.0, 1.0)
				draw_arc(p, 12.0 + 58.0 * f, 0.0, TAU, 40, Color(1.0, 0.92, 0.55, (1.0 - f) * clampf(4.5 - _richiamo_t, 0.0, 1.0)), 2.4, true)
		# il bordo in ombra, la zona sotto il puntatore, la cornice
		for k in range(5):
			draw_rect(tutto.grow(-3.0 - k * 6.0), Color(0.01, 0.015, 0.06, 0.20 - k * 0.035), false, 7.0)
		_sotto_il_dito(qui)
		Pezzi.cornice_icona(self, tutto, Color(Stile.ORO, 0.85), 9.0, 1.5)

	## Il colore di un livello per chi guarda: rosso se è troppo per lui, spento se ormai è poca cosa.
	func _tinta_livelli(liv: Array) -> Color:
		if liv.is_empty():
			return Stile.TESTO_2
		var io := int(mappa.gioco.io.get("lvl", 1))
		if io < int(liv[0]) - 2:
			return Color(1.0, 0.62, 0.52)
		return Color(0.80, 0.84, 0.96) if io > int(liv[1]) + 3 else Color(1.0, 0.90, 0.55)

	## I confini del mondo dei regni: l'altopiano e l'anello di caccia di ogni villaggio.
	func _confini(rid: RID) -> void:
		var c: Dictionary = Dati.costanti.CENTER
		_tratti(rid, su(float(c.x), float(c.z)), 95.0 * scala(), Color(1.0, 0.96, 0.82, 0.55))
		for kid: String in Dati.KINGDOMS:
			var v: Dictionary = Dati.KINGDOMS[kid].village
			_tratti(rid, su(float(v.x), float(v.z)), 125.0 * scala(), Color(Stile.regno(kid, true), 0.75))

	## Una mappa lontana: il confine e la zona sicura dell'arrivo.
	func _giro(rid: RID) -> void:
		var d: Dictionary = Mappe.definizioni()[quale]
		var c := su(float(d.cx), float(d.cz))
		_tratti(rid, c, float(d.raggio) * scala(), Color(1.0, 0.94, 0.78, 0.6))
		if String(d.tipo) != "arena":
			_tratti(rid, su(float(d.cx) + float(d.arrivo.x), float(d.cz) + float(d.arrivo.z)), float(d.sicuro) * scala(), Color(0.60, 1.0, 0.72, 0.8))
		else:
			for n in range(int(d.porte)):
				var a := Mappe.angolo_porta(n)
				_tratti(rid, su(float(d.cx) + sin(a) * float(d.distNicchia), float(d.cz) + cos(a) * float(d.distNicchia)), float(d.nicchia) * scala(), Color(0.60, 1.0, 0.72, 0.9))

	func _tratti(rid: RID, c: Vector2, r: float, col: Color) -> void:
		var n := clampi(int(r / 7.0), 12, 150)
		var area := Rect2(Vector2.ZERO, size).grow(20.0)
		for i in range(n):
			var a := c + Vector2.from_angle(TAU * i / n) * r
			if area.has_point(a):
				var b := c + Vector2.from_angle(TAU * (i + 0.5) / n) * r
				Stile.d_linea(rid, PackedVector2Array([a, b]), Color(0.03, 0.04, 0.10, col.a * 0.6), 3.4)
				Stile.d_linea(rid, PackedVector2Array([a, b]), col, 1.5)

	func _scrivi_zone(e: Pezzi.Etichette) -> void:
		if quale != "":
			return
		var tutte: Array = []
		for kid: String in ANELLI:
			tutte.append([ANELLI[kid], [1, 8], POSTI_ANELLI[kid]])
		for z: Dictionary in ZONE:
			tutte.append([z.nome, z.liv, z.dove])
		for z in tutte:
			var righe := [[z[0], 20, Stile.ORO_CHIARO, true]]
			if not (z[1] as Array).is_empty():
				righe.append(["livelli %d-%d" % [z[1][0], z[1][1]], 15, _tinta_livelli(z[1]), false])
			for d in z[2]:
				if e.metti(self, su(d[0], d[1]), righe):
					break

	## Ciò che sta fermo su una terra: [{ p, e: emblema, n: nome, nota, col, peso }], dal più importante.
	func _luoghi_di(id: String) -> Array:
		var out: Array = []
		if id == "":
			for kid: String in Dati.KINGDOMS:
				var k: Dictionary = Dati.KINGDOMS[kid]
				var mio: bool = kid == String(mappa.gioco.regno)
				out.append({"p": Vector2(float(k.village.x), float(k.village.z)), "e": "villaggio", "n": String(k.villageName), "col": Stile.regno(kid, true).lightened(0.30), "fondo": Stile.regno(kid), "peso": 1.4, "grosso": true,
						"nota": "Il tuo villaggio." if mio else String(k.name) + ".", "sotto": "il tuo villaggio" if mio else ""})
			for l: Dictionary in Dati.gioco.get("LUOGHI", []):
				out.append({"p": Vector2(float(l.x), float(l.z)), "e": "fuoco" if String(l.tipo) in ["bivacco", "fuoco"] else String(l.tipo), "n": String(l.nome), "nota": String(l.get("nota", "")), "col": Color(0.86, 0.92, 1.0),
						"fondo": Color(0.86, 0.42, 0.16) if String(l.tipo) in ["bivacco", "fuoco"] else Color(0.24, 0.32, 0.66), "peso": 0.92})
			return out
		var d: Dictionary = Mappe.definizioni()[id]
		var c := Vector2(float(d.cx), float(d.cz))
		if d.get("arrivo") is Dictionary:
			out.append({"p": c + Vector2(float(d.arrivo.x), float(d.arrivo.z)), "e": "bussola", "n": "Arrivo", "nota": "Zona sicura. La Viandante Lu ti riporta a casa.", "col": Color(0.66, 1.0, 0.76), "fondo": Color(0.16, 0.52, 0.34), "peso": 1.15})
		for o in d.get("obelischi", []):
			var m: Dictionary = Dati.gioco.MOBS.get(String(o[0]), {})
			out.append({"p": c + Vector2(float(o[1]), float(o[2])), "e": "obelisco", "n": String(m.get("name", "Obelisco")), "nota": "Abbattilo a colpi: chi lo difende arriva a ondate. Livello %d." % int(m.get("lvl", 1)), "col": Color(0.88, 0.78, 1.0), "fondo": Color(0.42, 0.24, 0.72)})
		return out

	func _luogo(l: Dictionary, e: Pezzi.Etichette) -> void:
		var p: Vector2 = l.s
		var r: float = l.r
		var fondo: Color = l.fondo
		draw_circle(p, r + 1.6, Color(0.01, 0.015, 0.05, 0.9), true, -1.0, true)
		draw_circle(p, r, fondo.darkened(0.55), true, -1.0, true)
		draw_circle(p - Vector2(0, r * 0.22), r * 0.72, Color(fondo, 0.35), true, -1.0, true)
		draw_arc(p, r - 0.4, 0.0, TAU, 36, Stile.ORO if not l.get("grosso", false) else Stile.ORO_CHIARO, 1.6, true)
		var g := r * 1.40
		Emblemi.disegna(self, l.e, Rect2(p - Vector2(g, g) * 0.5, Vector2(g, g)))
		var righe := [[l.n, 19 if l.get("grosso", false) else 16, l.col, l.get("grosso", false)]]
		if String(l.get("sotto", "")) != "" and scala() > 1.7:
			righe.append([l.sotto, 15, Stile.TESTO_2, false])
		e.metti(self, p, righe, r + 2.0)
		var punto_m: Vector2 = l.p
		_cose.append([p, r + 3.0, func() -> Control: return Pezzi.descrizione(l.n, l.col, [l.nota, [lontano(punto_m), Stile.TESTO_3]], Emblemi.Vista.new(l.e, 44))])

	## Da vicino: il nome del villaggio sopra le mura, o in alto sulla carta se lassù non ci sta.
	func _nome_villaggio(l: Dictionary, e: Pezzi.Etichette) -> void:
		var mura: float = float(Dati.costanti.get("WALL_RADIUS", 40.0)) * scala()
		var p: Vector2 = l.s
		if not Rect2(Vector2.ZERO, size).grow(mura * 0.6).has_point(p):
			return
		var q := Vector2(clampf(p.x, 130.0, size.x - 170.0), clampf(p.y - mura - 26.0, 30.0, size.y - 40.0))
		var righe := [[l.n, 24, l.col, true]]
		if String(l.get("sotto", "")) != "":
			righe.append([l.sotto, 15, Stile.TESTO_2.lightened(0.2), false])
		e.metti(self, q, righe, 0.0, true)

	## Da vicino, nei villaggi: chi c'è e dove (sono uguali in tutti e tre). Un segno d'oro o verde se ha una missione per te.
	func _png(e: Pezzi.Etichette) -> void:
		var segni: Dictionary = mappa.gioco.missioni.stato.get("png", {}) if mappa.gioco.missioni != null else {}
		var area := Rect2(Vector2.ZERO, size)
		for kid: String in Dati.KINGDOMS:
			var qui: Array = []                                  # [punto, ruolo]: prima si tengono i posti di tutti, poi si scrivono i nomi
			for n: Dictionary in Dati.gioco.VILLAGE_LAYOUT.npcs:
				var m := Dati.nel_villaggio(kid, float(n.x), float(n.z))
				var p := su(m.x, m.y)
				if not area.has_point(p):
					continue
				var segno_m := String(segni.get(String(n.role), "")) if kid == String(mappa.gioco.regno) else ""
				draw_circle(p, 5.0, Color(0.01, 0.015, 0.05, 0.9), true, -1.0, true)
				draw_circle(p, 3.6, Color(0.55, 0.98, 0.64), true, -1.0, true)
				e.tieni(p, 5.0)
				if segno_m != "":
					Missioni.disegna_segno(self, segno_m, p - Vector2(0, 7), 17.0)
					e.tieni(p - Vector2(0, 16), 8.0)
				qui.append([p, String(n.role)])
			var visti := {}
			for q in qui:
				var ruolo: String = q[1]
				var p: Vector2 = q[0]
				var voce: Dictionary = Dati.gioco.NPC_ROLES.get(ruolo, {})
				if not visti.has(ruolo):
					visti[ruolo] = true
					e.metti(self, p, [[String(voce.get("name", "")), 15, Color(0.80, 1.0, 0.84), false]], 6.0)
				_cose.append([p, 9.0, func() -> Control: return Pezzi.descrizione(String(voce.get("name", "")), Color(0.70, 1.0, 0.78), [String(voce.get("title", ""))])])

	## Chi il server ci fa vedere: mostri e PNG a puntini, i compagni col nome.
	func _gente(e: Pezzi.Etichette, qui: bool) -> void:
		if not qui:
			return
		var g = mappa.gioco
		var area := Rect2(Vector2.ZERO, size)
		for x: Entita in g.ents.values():
			if x == g.me or x.tipo == "d" or x.morto:
				continue
			var p := su(x.x, x.z)
			if not area.has_point(p):
				continue
			var col := Color(1.0, 0.33, 0.28)
			var r := 2.2
			if x.tipo == "n":
				if quale == "" and scala() > VICINO:
					continue
				col = Color(0.52, 0.96, 0.60)
			elif x.tipo == "p":
				var amico: bool = g.compagno(x)
				col = Color(0.48, 0.92, 1.0) if amico else (Color(0.55, 0.72, 1.0) if not g.ostile(x) else col)
				r = 5.0 if amico else 3.2
				if amico:
					e.metti(self, p, [[x.nome, 16, Color(0.66, 0.96, 1.0), false]], 7.0, true)
			draw_circle(p, r + 1.4, Color(0.01, 0.015, 0.05, 0.85), true, -1.0, true)
			draw_circle(p, r, col, true, -1.0, true)

	func _segno_mio(e: Pezzi.Etichette) -> void:
		if mappa.segno == null or Mappe.mappa_a(mappa.segno.x, mappa.segno.y) != quale:
			return
		var p := su(mappa.segno.x, mappa.segno.y)
		MappaGrande.bandierina(self, p, 1.0)
		e.metti(self, p - Vector2(0, 10), [["Il tuo segno", 15, Stile.LUNA, false]], 14.0)
		var dove: Vector2 = mappa.segno
		_cose.append([p - Vector2(0, 12), 14.0, func() -> Control: return Pezzi.descrizione("Il tuo segno", Stile.LUNA, ["Un clic destro lo toglie. Sparisce da sé quando ci arrivi.", [lontano(dove), Stile.TESTO_3]])])

	## In basso: la zona sotto il puntatore, i suoi livelli e quanto dista.
	func _sotto_il_dito(qui: bool) -> void:
		var p := get_local_mouse_position()
		if not Rect2(Vector2.ZERO, size).has_point(p) or not is_visible_in_tree():
			return
		var m := giu(p)
		var nome := ""
		var liv: Array = []
		if quale == "":
			if maxf(absf(m.x), absf(m.y)) > MEZZO:
				return
			nome = MappaGrande.zona_mondo(m.x, m.y)
			liv = MappaGrande.livelli_zona(nome)
		else:
			nome = Mappe.nome_zona(m.x, m.y).replace(" — ", ", ")
		var x := 14.0
		var y := size.y - 14.0
		x += Pezzi.scrivi(self, Vector2(x, y), nome, 18, Stile.ORO_CHIARO, -1, Stile.titoli(), 6) + 10.0
		if not liv.is_empty():
			x += Pezzi.scrivi(self, Vector2(x, y), "livelli %d-%d" % [liv[0], liv[1]], 15, _tinta_livelli(liv)) + 10.0
		if qui:
			Pezzi.scrivi(self, Vector2(x, y), "%d m" % int(m.distance_to(Vector2(mappa.gioco.me.x, mappa.gioco.me.z))), 15, Stile.TESTO_2.lightened(0.2))


## Il segno di chi gioca: una bandierina chiara, la punta dell'asta sul posto.
static func bandierina(ci: CanvasItem, p: Vector2, k: float) -> void:
	var asta := PackedVector2Array([p, p - Vector2(0, 25) * k])
	ci.draw_polyline(asta, Color(0.01, 0.015, 0.05, 0.95), 5.0 * k, true)
	var telo := PackedVector2Array([p + Vector2(0, -25) * k, p + Vector2(17, -21) * k, p + Vector2(11, -17) * k, p + Vector2(17, -12) * k, p + Vector2(0, -11) * k])
	var giro := PackedVector2Array(telo)
	giro.append(telo[0])
	ci.draw_polyline(giro, Color(0.01, 0.015, 0.05, 0.95), 4.0 * k, true)
	Stile.d_riempi(ci.get_canvas_item(), telo, Color(0.96, 0.98, 1.0), Color(0.46, 0.66, 1.0))
	ci.draw_polyline(asta, Stile.ORO_CHIARO, 2.2 * k, true)
	ci.draw_circle(p, 3.4 * k, Color(0.01, 0.015, 0.05, 0.95), true, -1.0, true)
	ci.draw_circle(p, 2.2 * k, Stile.LUNA, true, -1.0, true)


## I tre comandi della carta: più, meno, «dove sono».
class Comando:
	extends Button
	var _segno := ""

	func _init(s: String, detto: String, su: Callable) -> void:
		_segno = s
		custom_minimum_size = Vector2(32, 32)
		focus_mode = Control.FOCUS_NONE
		tooltip_text = detto
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			add_theme_stylebox_override(st, StyleBoxEmpty.new())
		Stile.sonoro(self, "ui_scelta")
		pressed.connect(su)

	func _draw() -> void:
		var rid := get_canvas_item()
		var sopra := is_hovered()
		var s := Stile.d_smussi(Rect2(Vector2.ZERO, size).grow(-1.0), 6.0)
		Stile.d_riempi(rid, s, Color(0.17, 0.215, 0.46, 0.96) if sopra else Color(0.080, 0.100, 0.235, 0.92), Color(0.055, 0.075, 0.20, 0.96) if sopra else Color(0.026, 0.035, 0.095, 0.94))
		Stile.d_linea(rid, s, Stile.ORO_CHIARO if sopra else Color(Stile.ORO, 0.75), 1.3, true)
		var c := size * 0.5
		var col := Color.WHITE if sopra else Stile.ORO_CHIARO
		if _segno == "":
			Minimappa.freccia(self, c + Vector2(0, 1), PI, 8.0)
			return
		draw_line(c - Vector2(7, 0), c + Vector2(7, 0), col, 2.4, true)
		if _segno == "+":
			draw_line(c - Vector2(0, 7), c + Vector2(0, 7), col, 2.4, true)
