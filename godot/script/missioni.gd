class_name Missioni
extends Control
## Missioni (server/missioni.js). Qui arrivano i messaggi del server (`mis`, `mis_png`, `mis_ev`, `sblocchi`) e stanno i segni
## sul mondo: «!» e «?» sopra i PNG, l'obiettivo sulla minimappa e sulla mappa grande. Quello che si legge sta altrove:
##   promemoria.gd            le missioni aperte sotto la minimappa      diario.gd   il diario (tasto L)
##   colloquio_missioni.gd    chi affida e chi riceve                    momenti.gd  il passaggio di livello
## Non si decide nulla: si mostra lo stato che manda il server.
## Colori: l'oro è una missione da prendere o da fare, il verde una da riconsegnare.

const ORO := Color(1.0, 0.84, 0.44)
const VERDE := Color(0.52, 0.94, 0.56)

var gioco
var stato: Dictionary = {}         # ultimo messaggio `mis`
var elenco: Promemoria
var diario: Diario
var colloquio: ColloquioMissioni
var segni: Control                 # disegna «!» e «?» sopra i PNG (sotto i riquadri)
var _png_dialogo := 0
var _ultimo_dialogo: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	elenco = Promemoria.new()
	elenco.gioco = gioco
	elenco.missioni = self
	add_child(elenco)
	Rete.su("mis", _su_stato)
	Rete.su("mis_png", _su_dialogo)
	Rete.su("mis_ev", _su_evento)
	Rete.su("sblocchi", _su_sblocchi)


## Da chiamare dopo che il gioco ha creato l'interfaccia: finestre, segni sopra i PNG (subito sopra le targhette), minimappa.
func aggancia() -> void:
	diario = Diario.new()
	diario.missioni = self
	gioco.hud.finestre.aggiungi(diario)
	colloquio = ColloquioMissioni.new()
	colloquio.missioni = self
	gioco.hud.finestre.aggiungi(colloquio)
	segni = Control.new()
	segni.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	segni.mouse_filter = Control.MOUSE_FILTER_IGNORE
	segni.draw.connect(_disegna_segni)
	gioco.hud.radice.add_child(segni)
	gioco.hud.radice.move_child(segni, gioco.hud.targhette.get_index() + 1)
	gioco.hud.minimappa.draw.connect(_disegna_minimappa)


func apri_chiudi() -> void:
	diario.inverti()


## Chiude diario e dialogo; true se qualcosa era aperto.
func chiudi() -> bool:
	var era := diario.visible or colloquio.visible
	diario.chiudi()
	colloquio.chiudi()
	return era


## Le missioni aperte: prima la storia, poi gli incarichi del giorno.
func aperte() -> Array:
	var l: Array = (stato.get("a", []) as Array).duplicate()
	var storia := l.filter(func(v) -> bool: return int(v.get("g", 0)) == 0)
	return storia + l.filter(func(v) -> bool: return int(v.get("g", 0)) != 0)


# ------------------------------------------------------------------ messaggi del server
func _su_stato(m: Dictionary) -> void:
	stato = m
	elenco.aggiorna()
	if diario != null and diario.visible:
		diario.riempi()


func _su_dialogo(m: Dictionary) -> void:
	_png_dialogo = int(m.get("npc", 0))
	_ultimo_dialogo = m
	colloquio.mostra(m)


func _su_evento(m: Dictionary) -> void:
	var hud = gioco.hud
	var cosa := String(m.get("m", ""))
	match String(m.get("k", "")):
		"nuova":
			hud.avvisa(cosa)
			hud.riga_chat(cosa, ORO)
			if String(m.get("d", "")) != "":
				hud.riga_chat(String(m.d), Color(0.82, 0.8, 0.72))
			Suoni.suona("stelle", -7.0)
		"avanza":
			hud.momenti.passo(cosa)
			elenco.lampo(String(m.get("id", "")))
		"pronta":
			hud.avvisa(cosa)
			hud.riga_chat(cosa, VERDE)
			elenco.lampo(String(m.get("id", "")))
			Suoni.suona("bottino_grado2", -6.0)
		"fatta":
			hud.avvisa(cosa)
			hud.riga_chat(cosa, Hud.ORO)
			if String(m.get("d", "")) != "":
				hud.riga_chat(String(m.d), Color(0.86, 0.84, 0.76))
			Suoni.momento("momento_missione")
		"via":
			hud.riga_chat(cosa, Stile.TESTO_3)


func _su_sblocchi(m: Dictionary) -> void:
	var n := int(m.get("lvl", 1))
	var righe: Array = m.get("m", [])
	for t in righe:
		gioco.hud.riga_chat("Livello %d: %s" % [n, String(t)], Color(0.95, 0.85, 0.55))
	gioco.hud.momenti.livello(n, righe)


# ------------------------------------------------------------------ dove andare
## Punti delle missioni aperte: [ { p: Vector2 (x, z del mondo), n: nome, ok: completa, ti: titolo, id } ]
func obiettivi() -> Array:
	var out: Array = []
	for v in aperte():
		var d = v.get("dove")
		if d is Dictionary:
			out.append({"p": Vector2(float(d.x), float(d.z)), "n": String(d.get("n", "")), "ok": int(v.get("ok", 0)) == 1, "ti": String(v.ti), "id": String(v.id)})
	return out


## Quanto manca a un punto, detto a parole: «120 m», o il nome della mappa se sta altrove.
func quanto_manca(p: Vector2) -> String:
	if gioco == null or gioco.me == null:
		return ""
	var qui := Mappe.mappa_a(gioco.me.x, gioco.me.z)
	var la := Mappe.mappa_a(p.x, p.y)
	if qui != la or gioco._dentro:
		return String(Mappe.definizioni()[la].nome) if la != "" else "Nei tre regni"
	var d: float = Dati.strada(Vector2(gioco.me.x, gioco.me.z), p)[0]
	return "%d m" % (int(d) if d < 100.0 else int(roundf(d / 5.0) * 5.0))


## Da che parte si va verso un punto di questa mappa: dritti, o alla porta del villaggio da cui si fa meno strada (la freccia puntava al muro).
func verso(p: Vector2) -> Vector2:
	var qui := Vector2(gioco.me.x, gioco.me.z)
	return (Dati.strada(qui, p)[1] as Vector2) - qui if Mappe.mappa_a(qui.x, qui.y) == "" and Mappe.mappa_a(p.x, p.y) == "" else p - qui


## L'articolo davanti a chi aspetta: «Torna dalla Scrivana Mei», «dal Fabbro Gao», «da Dama Lin». (Lo stesso in shared/missioni.js.)
const DA := {"Fabbro": "dal ", "Eremita": "dall'", "Guardia": "dalla ", "Custode": "dal ", "Viandante": "dalla ", "Araldo": "dall'", "Scrivana": "dalla ", "Cassiera": "dalla ", "Vecchio": "dal "}
static func da(nome: String) -> String:
	return " o ".join(PackedStringArray(Array(nome.split(" o ")).map(func(n: String) -> String: return String(DA.get(n.get_slice(" ", 0), "da ")) + n)))


## «La Viandante Lu», «L'Eremita Shou», «Dama Lin»: lo stesso, a inizio frase.
static func chi(nome: String) -> String:
	return String({"dal ": "Il ", "dalla ": "La ", "dall'": "L'"}.get(DA.get(nome.get_slice(" ", 0), ""), "")) + nome


## Il segno di una missione: un rombo pieno (la storia) o vuoto (gli incarichi).
static func rombo(ci: CanvasItem, c: Vector2, r: float, colore: Color, pieno := true) -> void:
	var rid := ci.get_canvas_item()
	Stile.d_riempi(rid, Stile.d_rombo(c, r + 2.4, r + 2.4), Color(0.01, 0.015, 0.05, 0.92), Color(0.01, 0.015, 0.05, 0.92))
	if pieno:
		Stile.d_riempi(rid, Stile.d_rombo(c, r, r), colore.lightened(0.5), colore.darkened(0.1))
	else:
		Stile.d_linea(rid, Stile.d_rombo(c, r - 0.6, r - 0.6), colore, 1.8, true)


func _disegna_minimappa() -> void:
	if gioco == null or gioco.me == null or gioco._dentro:
		return
	var mm: Control = gioco.hud.minimappa
	var r := mm.size.x * 0.5
	var c := Vector2(r, r)
	var io := Vector2(gioco.me.x, gioco.me.z)
	var qui := Mappe.mappa_a(io.x, io.y)
	for o in obiettivi():
		if Mappe.mappa_a(o.p.x, o.p.y) != qui:
			continue
		var rel: Vector2 = (o.p - io) * (r / Minimappa.METRI)
		var col: Color = VERDE if o.ok else ORO
		if rel.length() < r - 9.0:
			rombo(mm, c + rel, 5.2, col)
		else:                                          # più lontano: una punta sul bordo, nella sua direzione
			var d := verso(o.p).normalized()
			Minimappa.punta(mm, c + d * (r - 10.0), d, col)


## Gli obiettivi sulla mappa grande: rombo, anello che respira e titolo. Due missioni nello stesso posto dividono il rombo.
func disegna_mappa(v: MappaGrande.Veduta, e: Pezzi.Etichette) -> void:
	var qui: Array = []                                # [punto, titoli, pronta]
	for o in obiettivi():
		var p = v.punto(o.p.x, o.p.y)
		if p == null:
			continue
		var c := qui.filter(func(q) -> bool: return (q[0] as Vector2).distance_to(p) < 14.0)
		if c.is_empty():
			qui.append([p, [o.ti], o.ok])
		else:
			c[0][1].append(o.ti)
			c[0][2] = c[0][2] or o.ok
	var bat := 2.0 * sin(Time.get_ticks_msec() * 0.004)
	for q in qui:
		e.tieni(q[0], 12.0)
	for q in qui:
		var col: Color = VERDE if q[2] else ORO
		v.draw_arc(q[0], 12.0 + bat, 0, TAU, 28, Color(0.01, 0.015, 0.05, 0.7), 4.4, true)
		v.draw_arc(q[0], 12.0 + bat, 0, TAU, 28, col, 2.0, true)
		rombo(v, q[0], 6.4, col)
		var righe: Array = []
		for t in q[1]:
			righe.append([String(t), 17, col.lightened(0.12), true])
		e.metti(v, q[0], righe, 15.0, true)


# ------------------------------------------------------------------ segni sopra i PNG
var posti_segni: Array = []             # [id di chi lo porta, riquadro]: i nomi degli altri non ci finiscono sotto (targhette.gd)
func _disegna_segni() -> void:
	posti_segni.clear()
	if gioco == null or gioco.cam == null or gioco.me == null:
		return
	var png: Dictionary = stato.get("png", {})
	if png.is_empty():
		return
	var cam: Camera3D = gioco.cam
	var t := Time.get_ticks_msec() * 0.003
	for v in gioco.ents.values():
		if not is_instance_valid(v):
			continue
		var e: Entita = v
		if e.tipo != "n":
			continue
		var kd := String(e.info.get("kd", ""))
		if kd != "" and kd != gioco.regno:
			continue
		var segno := String(png.get(String(e.info.get("role", "")), ""))
		if segno == "":
			continue
		var p3 := e.testa() + Vector3(0, 1.05 + 0.08 * sin(t + e.id), 0)
		var dist := p3.distance_to(cam.global_position)
		if dist > 70.0 or cam.is_position_behind(p3):
			continue
		var alto := clampf(44.0 - dist * 0.36, 20.0, 40.0)
		var piede := cam.unproject_position(p3) - Vector2(0, gioco.hud.targhette.alzata(e.id))          # se il nome è salito di una riga, il segno con lui
		posti_segni.append([e.id, Rect2(piede - Vector2(alto * 0.24, alto), Vector2(alto * 0.48, alto))])
		disegna_segno(segni, segno, piede, alto, clampf((70.0 - dist) / 8.0, 0.0, 1.0))


## «!» (c'è qualcosa per te) d'oro, «?» (ti aspetta) verde. `h` = altezza in punti; `p` = dove poggia.
static func disegna_segno(ci: CanvasItem, quale: String, p: Vector2, h: float, forza := 1.0) -> void:
	var rid := ci.get_canvas_item()
	var col := ORO if quale == "!" else VERDE
	var c := p - Vector2(0, h * 0.5)
	for k in range(4):
		ci.draw_circle(c, h * (0.95 - k * 0.17), Color(col, 0.055 * forza), true, -1.0, true)
	var u := h * 0.5
	var punto := p - Vector2(0, h * 0.11)
	var buio := Color(0.05, 0.025, 0.01, 0.95 * forza)
	var chiaro := Color(col.lightened(0.62), forza)
	var pieno := Color(col, forza)
	var fondo := Color(col.darkened(0.34), forza)
	if quale == "!":
		var goccia := PackedVector2Array()
		for q in [[0.0, -1.0], [0.34, -0.72], [0.27, -0.10], [0.0, 0.42], [-0.27, -0.10], [-0.34, -0.72]]:
			goccia.append(c + Vector2(q[0], q[1]) * u)
		var giro := PackedVector2Array(goccia)
		giro.append(goccia[0])
		ci.draw_polyline(giro, buio, maxf(4.0, h * 0.17), true)
		Stile.d_riempi(rid, goccia, chiaro, pieno.lerp(fondo, 0.35))
	else:
		var arco := PackedVector2Array()
		for i in range(15):                                # l'uncino, poi scende verso il punto
			arco.append(c + Vector2(0, -0.50 * u) + Vector2.from_angle(PI * 1.08 + PI * 1.30 * i / 14.0) * u * 0.42)
		arco.append(c + Vector2(0.02, 0.10) * u)
		arco.append(c + Vector2(0.0, 0.34) * u)
		ci.draw_polyline(arco, buio, h * 0.30, true)
		for q in [arco[0], arco[-1]]:
			ci.draw_circle(q, h * 0.15, buio, true, -1.0, true)
		ci.draw_polyline(arco, fondo, h * 0.165, true)
		for q in [arco[0], arco[-1]]:
			ci.draw_circle(q, h * 0.082, fondo, true, -1.0, true)
		ci.draw_polyline(arco, chiaro, h * 0.095, true)
	Stile.d_riempi(rid, Stile.d_rombo(punto, h * 0.125 + 2.6, h * 0.125 + 2.6), buio, buio)
	Stile.d_riempi(rid, Stile.d_rombo(punto, h * 0.125, h * 0.125), chiaro, pieno.lerp(fondo, 0.35))


# ------------------------------------------------------------------ premi
## Il premio di una missione a pezzi (`prd`: server/missioni.js, premioDati): le caselle degli oggetti, poi esperienza e tael.
static func premi(v: Dictionary, lato := 46.0) -> Control:
	var f := HFlowContainer.new()
	f.add_theme_constant_override("h_separation", 8)
	f.add_theme_constant_override("v_separation", 6)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for q in v.get("prd", []):
		match String(q.k):
			"ogg":
				var c := Casella.new(lato)
				c.ferma = true
				c.imposta(q.v)
				if int(q.get("forse", 0)) == 1:
					c.azione = func() -> String: return "I suoi bonus si scoprono accettando"
				f.add_child(c)
			"scrigno": f.add_child(Sorpresa.new("forziere", lato, "Uno scrigno", "Un pezzo per la tua classe, oppure materiali per il fabbro."))
			"destriero": f.add_child(Sorpresa.new("cavallo", lato, "Un Puledro", "La tua prima cavalcatura: cresce combattendo al tuo fianco."))
	for q in v.get("prd", []):
		match String(q.k):
			"exp": f.add_child(Quanto.new("exp", int(q.n), lato))
			"tael": f.add_child(Quanto.new("tael", int(q.n), lato))
	return f


## Una casella con un emblema: un premio che non è un oggetto della borsa.
class Sorpresa:
	extends Control
	var _id := ""
	var _nome := ""
	var _desc := ""

	func _init(id: String, lato: float, nome: String, desc: String) -> void:
		_id = id
		_nome = nome
		_desc = desc
		custom_minimum_size = Vector2(lato, lato)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var s := Stile.d_smussi(r.grow(-1.0), 5.0)
		Stile.d_riempi(get_canvas_item(), s, Color(0.20, 0.15, 0.06, 0.95), Color(0.07, 0.05, 0.03, 0.95))
		Emblemi.disegna(self, _id, r.grow(-size.x * 0.15))
		Stile.d_linea(get_canvas_item(), s, Stile.ORO, 1.6, true)

	func _get_tooltip(_p: Vector2) -> String:
		return _nome

	func _make_custom_tooltip(_t: String) -> Object:
		return Pezzi.descrizione(_nome, Stile.ORO_CHIARO, [_desc])


## Esperienza o tael: il segno e la cifra.
class Quanto:
	extends HBoxContainer

	func _init(cosa: String, n: int, lato: float) -> void:
		custom_minimum_size.y = lato
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", 5)
		if cosa == "tael":
			add_child(Pezzi.Tael.new(n, 18))
			return
		var s := Control.new()
		s.custom_minimum_size = Vector2(24, 24)
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.draw.connect(func() -> void:
			var pts := PackedVector2Array()
			for i in range(8):
				pts.append(Vector2(12, 12) + Vector2.from_angle(TAU * i / 8.0 - PI * 0.5) * (11.0 if i % 2 == 0 else 4.0))
			Stile.d_riempi(s.get_canvas_item(), pts, Color(0.86, 0.78, 1.0), Pezzi.ESPERIENZA))
		add_child(s)
		add_child(Stile.una_riga("%s esperienza" % Pezzi.migliaia(n), 17, Color(0.84, 0.77, 1.0)))


func _process(_dt: float) -> void:
	if gioco == null or gioco.me == null or colloquio == null:
		return
	segni.queue_redraw()
	# il dialogo si chiude se ci si allontana dal PNG
	if colloquio.visible and _png_dialogo != 0:
		var n = gioco.ents.get(_png_dialogo)
		if n == null or Vector2(n.x - gioco.me.x, n.z - gioco.me.z).length() > 10.0:
			colloquio.chiudi()
