class_name Minimappa
extends Control
## La minimappa: un disco della carta dipinta (tools/godot/mappe_dipinte.py) dentro un anello di giada, nord in alto, 60 metri di
## raggio. Attorno all'anello gira l'astro dell'ora (mezzogiorno in alto, mezzanotte in basso); sotto, dove si è, che ore sono e
## che tempo fa. Dentro una Prova mostra la sua pianta. Un clic apre la mappa grande.
## Chi vuole segnarci qualcosa si collega a `draw` e usa `size.x` (missioni.gd, altolivello.gd): scala = size.x / 2 / METRI.

const LATO := 176.0
const METRI := 60.0
const ANELLO := 13.0

static var _carte := {}                      # id ("" = i tre regni) → [Texture2D, Rect2 in metri]

var gioco                                    # Gioco
var _cornice: Control
var _scritte: Control
var _zona := ""
var _riga := ""
var _ora := -1.0
var _sopra := false
var zitta := false:                          # niente scritte sotto
	set(v):
		if v != zitta:
			zitta = v
			_scritte.visible = not v


## La carta dipinta di una mappa e il pezzo di mondo che copre.
static func carta(id: String) -> Array:
	if not _carte.has(id):
		var p := "res://texture/mappe/%s.webp" % (id if id != "" else "mondo")
		var t: Texture2D = load(p) if ResourceLoader.exists(p) else null
		var r: Rect2
		if id == "":
			var m := float(Dati.costanti.WORLD_HALF)
			r = Rect2(-m, -m, m * 2.0, m * 2.0)
		else:
			var g: Dictionary = Mappe.definizioni()[id].griglia
			var l := (int(g.lato) - 1) * float(g.passo)
			r = Rect2(float(g.x0), float(g.z0), l, l)
		_carte[id] = [t, r]
	return _carte[id]


func _init() -> void:
	custom_minimum_size = Vector2(LATO, LATO)
	size = Vector2(LATO, LATO)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tooltip_text = " "
	draw.connect(_disegna)                   # prima di chi si collega dopo: i suoi segni stanno sopra la carta
	_cornice = Control.new()
	_cornice.draw.connect(_disegna_cornice)
	_scritte = Control.new()
	_scritte.draw.connect(_disegna_scritte)
	for c: Control in [_cornice, _scritte]:
		c.size = size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	mouse_entered.connect(func() -> void:
		_sopra = true
		_cornice.queue_redraw())
	mouse_exited.connect(func() -> void:
		_sopra = false
		_cornice.queue_redraw())


func _has_point(p: Vector2) -> bool:
	return p.distance_to(size * 0.5) < size.x * 0.5 + ANELLO


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		if gioco != null and gioco.mappa != null:
			gioco.mappa.apri_chiudi()
		accept_event()


func _make_custom_tooltip(_t: String) -> Object:
	return Pezzi.descrizione("Mappa", Stile.ORO_CHIARO, ["Un clic apre la mappa grande."], null, 300.0, "tasto " + Tasti.nome("mappa"))


## Quanto è alto tutto (disco, anello, scritte): chi sta sotto parte da qui.
func fondo() -> float:
	if zitta:
		return size.y + ANELLO + 6.0
	return size.y + ANELLO + (52.0 if _riga != "" else 32.0) + (18.0 if _zona.contains(" — ") else 0.0)


var _disegnata := 0
static var tondo: GradientTexture2D = null
func aggiorna() -> void:
	if gioco == null or gioco.me == null:
		return
	var t := Time.get_ticks_msec()
	if t - _disegnata < 30:                       # trenta volte al secondo bastano
		return
	_disegnata = t
	queue_redraw()
	var z: String = gioco.nome_zona()
	var r: String = gioco.cielo.testo() if gioco.cielo != null else ""
	if Impostazioni.fps:
		r += ("  ·  " if r != "" else "") + "%d fps, %d ms" % [Engine.get_frames_per_second(), Rete.linea]
	elif Rete.linea > 250.0:                      # si sappia che è la linea, non il gioco
		r += ("  ·  " if r != "" else "") + "linea lenta"
	if z != _zona or r != _riga:
		_zona = z
		_riga = r
		_scritte.queue_redraw()
	var o: float = gioco.cielo.ora() if gioco.cielo != null else 12.0
	if absf(o - _ora) > 0.05:
		_ora = o
		_cornice.queue_redraw()


func _disegna() -> void:
	var c := size * 0.5
	var r := size.x * 0.5
	draw_circle(c, r, Color(0.066, 0.043, 0.035), true, -1.0, true)
	if gioco == null or gioco.me == null:
		return
	var io: Entita = gioco.me
	if gioco.cripta != null and gioco._dentro:
		gioco.cripta.disegna_pianta(self, Rect2(Vector2(20, 14), size - Vector2(40, 28)), Vector3(io.x, 0, io.z), io.r)
		return
	var id := Mappe.mappa_a(io.x, io.z)
	var q := carta(id)
	if q[0] != null:
		var rm: Rect2 = q[1]
		var qui := (Vector2(io.x, io.z) - rm.position) / rm.size
		var k := Vector2(METRI, METRI) / rm.size
		var pts := PackedVector2Array()
		var uv := PackedVector2Array()
		for i in range(48):
			var v := Vector2.from_angle(TAU * i / 48.0)
			pts.append(c + v * r)
			uv.append(qui + v * k)
		var notte: float = gioco.cielo.notte() if gioco.cielo != null and not gioco.cielo.in_prova() else 0.0
		draw_polygon(pts, PackedColorArray([Color(1.0, 0.97, 0.92).lerp(Color(0.52, 0.47, 0.48), notte * 0.62)]), uv, q[0])
	var scala := r / METRI
	Mappe.disegna_minimappa(self, io.x, io.z, c, scala, size.x)     # confini e zone sicure delle mappe lontane
	# dove guarda la visuale
	var guarda: float = gioco.yaw + PI
	var cono := PackedVector2Array([c])
	var tinte := PackedColorArray([Color(1.0, 0.96, 0.80, 0.34)])
	for i in range(9):
		var a := guarda - 0.52 + 1.04 * i / 8.0
		cono.append(c + Vector2(sin(a), cos(a)) * 46.0)
		tinte.append(Color(1.0, 0.96, 0.80, 0.0))
	draw_polygon(cono, tinte)
	# chi c'è attorno
	var ordine: Array = gioco.ents.values()
	if tondo == null:                          # un disco già pronto: cento cerchi calcolati a ogni disegno costavano un millisecondo
		var g := Gradient.new()
		g.offsets = [0.0, 0.80, 1.0]
		g.colors = [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]
		tondo = GradientTexture2D.new()
		tondo.gradient = g
		tondo.width = 32
		tondo.height = 32
		tondo.fill = GradientTexture2D.FILL_RADIAL
		tondo.fill_from = Vector2(0.5, 0.5)
		tondo.fill_to = Vector2(1.0, 0.5)
	if gioco.raccolta != null:          # quello che si sa raccogliere: rombi piccoli, sotto a chi c'è
		for s: Array in gioco.raccolta.segnati():
			var pn: Vector2 = c + ((s[0] as Vector2) - Vector2(io.x, io.z)) * scala
			if pn.distance_to(c) > r - 5.0:
				continue
			var m := 4.6 if s[2] else 3.4
			draw_colored_polygon(PackedVector2Array([pn + Vector2(0, -m - 1.6), pn + Vector2(m + 1.6, 0), pn + Vector2(0, m + 1.6), pn + Vector2(-m - 1.6, 0)]), Color(0.01, 0.015, 0.05, 0.85))
			draw_colored_polygon(PackedVector2Array([pn + Vector2(0, -m), pn + Vector2(m, 0), pn + Vector2(0, m), pn + Vector2(-m, 0)]), s[1])
	for e: Entita in ordine:
		if e.tipo == "d":
			continue
		var p := c + Vector2(e.x - io.x, e.z - io.z) * scala
		if p.distance_to(c) > r - 4.0:
			continue
		var mio: bool = e == gioco.bersaglio
		var col := Color(1.0, 0.33, 0.28)
		var g := 2.9
		match e.tipo:
			"n":
				col = Color(0.52, 0.96, 0.60)
				if String(e.info.get("role", "")) in Fuoco.RUOLI:
					col = Color(1.0, 0.66, 0.28)
			"p":
				col = Color(0.48, 0.92, 1.0) if gioco.compagno(e) else (Color(0.55, 0.72, 1.0) if not gioco.ostile(e) else Color(1.0, 0.33, 0.28))
				g = 3.8 if gioco.compagno(e) else 3.2
			"m":
				if e.postura >= 0:
					col = Color(1.0, 0.58, 0.20)
					g = 3.8
		if e.morto:
			col = Color(0.45, 0.46, 0.52)
			g = 2.2
		draw_texture_rect(tondo, Rect2(p - Vector2.ONE * (g + 2.2), Vector2.ONE * (g + 2.2) * 2.0), false, Color(0.01, 0.015, 0.05, 0.85))
		draw_texture_rect(tondo, Rect2(p - Vector2.ONE * (g + 0.6), Vector2.ONE * (g + 0.6) * 2.0), false, col)
		if mio:
			draw_arc(p, g + 3.4, 0.0, TAU, 20, Color(1, 1, 1, 0.95), 1.6, true)
	# il segno messo sulla mappa grande: la bandierina, o una punta sul bordo se è più lontano
	if gioco.mappa != null and gioco.mappa.segno != null and Mappe.mappa_a(gioco.mappa.segno.x, gioco.mappa.segno.y) == id:
		var rel: Vector2 = (gioco.mappa.segno - Vector2(io.x, io.z)) * scala
		if rel.length() < r - 12.0:
			MappaGrande.bandierina(self, c + rel, 0.62)
		else:
			punta(self, c + rel.normalized() * (r - 10.0), rel.normalized(), Color(0.62, 0.78, 1.0))
	freccia(self, c, io.r, 9.5)


## Una punta sul bordo del disco: qualcosa sta da quella parte, più lontano.
static func punta(ci: CanvasItem, p: Vector2, v: Vector2, colore: Color) -> void:
	if v.is_zero_approx():                                      # si è proprio sul posto: nessuna direzione, e un triangolo senza lati è un errore
		return
	var n := Vector2(v.y, -v.x)
	for k in [[3.0, Color(0.01, 0.015, 0.05, 0.92)], [0.0, colore]]:
		var g: float = k[0]
		ci.draw_colored_polygon(PackedVector2Array([p + v * (7.0 + g * 1.4), p - v * (4.0 + g * 0.8) + n * (5.6 + g), p - v * (4.0 + g * 0.8) - n * (5.6 + g)]), k[1])


## La freccia di chi gioca: un cuneo d'oro col bordo scuro.
static func freccia(ci: CanvasItem, p: Vector2, rot: float, l := 9.0, colore := Color(1.0, 0.90, 0.48)) -> void:
	var d := Vector2(sin(rot), cos(rot))
	var n := Vector2(d.y, -d.x)
	var pts := PackedVector2Array([p + d * l, p - d * l * 0.72 + n * l * 0.68, p - d * l * 0.32, p - d * l * 0.72 - n * l * 0.68])
	var giro := PackedVector2Array(pts)
	giro.append(pts[0])
	ci.draw_polyline(giro, Color(0.01, 0.015, 0.05, 0.95), 4.6, true)
	ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[1], pts[2]]), colore)
	ci.draw_colored_polygon(PackedVector2Array([pts[0], pts[2], pts[3]]), colore.lightened(0.5))


func _disegna_cornice() -> void:
	var ci := _cornice
	var rid := ci.get_canvas_item()
	var c := size * 0.5
	var r := size.x * 0.5
	for k in range(4):                         # l'ombra dell'anello sulla carta e quella attorno
		ci.draw_arc(c, r - 2.0 - k * 2.2, 0.0, TAU, 80, Color(0.0, 0.0, 0.03, 0.24 - k * 0.05), 3.0, true)
		ci.draw_arc(c, r + ANELLO + k * 2.0, 0.0, TAU, 80, Color(0.0, 0.0, 0.03, 0.20 - k * 0.045), 3.0, true)
	var m := r + ANELLO * 0.5
	ci.draw_arc(c, m, 0.0, TAU, 96, Color(0.012, 0.030, 0.050), ANELLO + 2.0, true)
	ci.draw_arc(c, m, 0.0, TAU, 96, Stile.GIADA_SCURA.lightened(0.05), ANELLO - 3.0, true)
	ci.draw_arc(c, m, PI * 1.02, PI * 1.98, 64, Color(Stile.GIADA, 0.62), ANELLO - 6.0, true)
	ci.draw_arc(c, m - 1.8, PI * 1.12, PI * 1.72, 48, Color(Stile.GIADA_CHIARA, 0.50), 2.0, true)
	var oro := Stile.ORO_CHIARO if _sopra else Stile.ORO
	ci.draw_arc(c, r + 0.6, 0.0, TAU, 96, oro, 1.7, true)
	ci.draw_arc(c, r + ANELLO, 0.0, TAU, 96, Color(oro, 0.9), 1.5, true)
	# le ore: dodici tacche, più lunghe ai quattro capi
	for i in range(24):
		var v := Vector2.from_angle(TAU * i / 24.0 - PI * 0.5)
		if i % 6 == 0:
			Stile.d_riempi(rid, Stile.d_rombo(c + v * m, 4.6, 4.6), Stile.ORO_CHIARO, Stile.ORO)
		elif i % 2 == 0:
			ci.draw_line(c + v * (m - 2.2), c + v * (m + 2.2), Color(Stile.ORO_CHIARO, 0.55), 1.2, true)
	# il nord
	var pn := c + Vector2(0, -r + 11.0)
	if not (gioco != null and gioco.cripta != null and gioco._dentro):      # nelle Prove la pianta è girata come si cammina
		Pezzi.scrivi(ci, pn + Vector2(0, 6), "N", 17, Color(1.0, 0.95, 0.82), 0, Stile.titoli(), 5)
	# l'astro dell'ora
	if _ora >= 0.0 and not (gioco != null and gioco.cripta != null and gioco._dentro):
		var a := TAU * (_ora - 12.0) / 24.0 - PI * 0.5
		var p := c + Vector2.from_angle(a) * m
		if _ora >= 5.6 and _ora < 19.4:
			for k in range(3):
				ci.draw_circle(p, 13.0 - k * 2.6, Color(1.0, 0.78, 0.30, 0.18), true, -1.0, true)
			ci.draw_circle(p, 7.4, Color(0.16, 0.09, 0.02), true, -1.0, true)
			ci.draw_circle(p, 6.2, Color(1.0, 0.80, 0.34), true, -1.0, true)
			ci.draw_circle(p - Vector2(1.4, 1.6), 2.6, Color(1.0, 0.97, 0.80), true, -1.0, true)
		else:
			for k in range(3):
				ci.draw_circle(p, 13.0 - k * 2.6, Color(0.62, 0.76, 1.0, 0.15), true, -1.0, true)
			ci.draw_circle(p, 7.8, Color(0.03, 0.05, 0.14), true, -1.0, true)
			var falce := PackedVector2Array()
			for i in range(13):
				falce.append(p + Vector2.from_angle(PI * 0.42 + PI * 1.16 * i / 12.0) * 6.6)
			for i in range(13):
				falce.append(p + Vector2(2.6, 0) + Vector2.from_angle(PI * 1.52 - PI * 1.04 * i / 12.0) * 5.4)
			ci.draw_colored_polygon(falce, Color(0.90, 0.94, 1.0))


func _disegna_scritte() -> void:
	if _zona == "":
		return
	var d := size.x + ANELLO                       # allineate a destra, col bordo dell'anello
	var y := size.y + ANELLO + 24.0
	var parti := _zona.split(" — ")
	Pezzi.scrivi(_scritte, Vector2(d, y), parti[0], 21, Stile.ORO_CHIARO, 1, Stile.titoli(), 6)
	if parti.size() > 1:
		y += 18.0
		Pezzi.scrivi(_scritte, Vector2(d, y), parti[1], 15, Color(0.62, 0.96, 0.72), 1)
	if _riga != "":
		Pezzi.scrivi(_scritte, Vector2(d, y + 20.0), _riga, 15, Stile.TESTO_2.lightened(0.25), 1)
