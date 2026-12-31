class_name BarraRapida
extends Control
## In basso al centro: cinque tasti, la gemma della Tecnica Suprema, altri cinque tasti; sotto, la striscia dell'esperienza;
## sopra, il lancio in corso. I tasti si riempiono trascinandoci sopra tecniche e oggetti, si svuotano col clic destro.

const LATO := 56.0
const PASSO := 62.0
const LARGA := 712.0
const MEZZO := 104.0                        # il posto della gemma

var gioco                                   # Gioco
var tasti: Array = []
var gemma: Gemma
var esperienza: Esperienza
var lancio: Pezzi.Barra


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -LARGA * 0.5
	offset_right = LARGA * 0.5
	offset_top = -82.0
	offset_bottom = 0.0
	for i in range(10):
		var t := Tasto.new()
		t.indice = i
		t.gioco = gioco
		t.position = Vector2(i * PASSO if i < 5 else LARGA - (10 - i) * PASSO + (PASSO - LATO), 2.0)
		t.size = Vector2(LATO, LATO)
		t.premuto.connect(func(n: int) -> void: gioco.usa_tasto(n))
		add_child(t)
		tasti.append(t)
	gemma = Gemma.new()
	gemma.gioco = gioco
	gemma.position = Vector2(LARGA * 0.5 - 50.0, -27.0)
	add_child(gemma)
	esperienza = Esperienza.new()
	esperienza.gioco = gioco
	esperienza.position = Vector2(0, LATO + 11.0)
	esperienza.size = Vector2(LARGA, 9)
	add_child(esperienza)
	lancio = Pezzi.Barra.new(Pezzi.LANCIO_MIO, 24, 16)
	lancio.bordo = Color(0.75, 0.88, 1.0, 0.8)
	lancio.position = Vector2(LARGA * 0.5 - 165.0, -64.0)
	lancio.size = Vector2(330, 24)
	lancio.visible = false
	add_child(lancio)


func _draw() -> void:
	# il vassoio: una tavola scura col filo d'oro che si apre attorno alla gemma
	var rid := get_canvas_item()
	var r := Rect2(-11, -6, LARGA + 22, LATO + 32)
	Stile.d_ombra(rid, r.grow(-6.0), 18.0, Color(0.0, 0.0, 0.02, 0.42))
	Stile.d_riempi(rid, Stile.d_smussi(r, 9.0), Color(0.060, 0.076, 0.18, 0.72), Color(0.020, 0.028, 0.078, 0.82))
	var c := LARGA * 0.5
	for v: float in [-1.0, 1.0]:
		var x0 := c + v * (MEZZO * 0.5 + 3.0)
		var x1 := c + v * (LARGA * 0.5 + 11.0)
		Stile.d_linea_sfumata(rid, PackedVector2Array([Vector2(x0, r.position.y + 1), Vector2(x1 - 9 * v, r.position.y + 1), Vector2(x1 - v, r.position.y + 10), Vector2(x1 - v, r.end.y - 10), Vector2(x1 - 9 * v, r.end.y - 1), Vector2(x0, r.end.y - 1)]),
				PackedColorArray([Color(Stile.ORO, 0.75), Color(Stile.ORO, 0.55), Color(Stile.ORO, 0.55), Color(Stile.ORO, 0.55), Color(Stile.ORO, 0.55), Color(Stile.ORO, 0.0)]), 1.3)


## Tegata si è presa la parola (incursione_tegata.gd): sui tasti restano solo i numeri, e quello che fanno lo si deve sapere.
static var muta := false
func ridisegna() -> void:
	for t: Tasto in tasti:
		t._disegno.queue_redraw()
		t._sopra.queue_redraw()


## I dieci tasti (a piedi quelli della classe, in sella quelli del destriero).
func imposta(voci: Array, io: Dictionary) -> void:
	for i in range(tasti.size()):
		(tasti[i] as Tasto).imposta(voci[i] if i < voci.size() else null, io)
	esperienza.metti(float(io.get("exp", 0)), maxf(1.0, float(io.get("need", 1))))


## Quanti ce ne sono nella borsa (pozioni e altri oggetti sulla barra).
func conta(borsa: Array) -> void:
	for t: Tasto in tasti:
		if t.ogg == "":
			continue
		var n := 0
		for s in borsa:
			if s is Dictionary and String(s.get("id", "")) == t.ogg:
				n += int(s.get("n", 1))
		t.quanti = n


func aggiorna_lancio(ora: float) -> void:
	var l: Dictionary = gioco.lancio
	if l.is_empty():
		lancio.visible = false
		return
	var resta := float(l.fine) - ora
	if resta <= 0.0:               # finito: a toglierlo è il server (`castend`), o il tempo se la linea tarda
		lancio.visible = false
		if resta < -250.0:
			gioco.lancio = {}
		return
	lancio.destra = ("%.1f s" % (resta / 1000.0)).replace(".", ",")
	lancio.metti(1.0 - resta / maxf(1.0, float(l.durata)), String(l.nome), not lancio.visible)
	lancio.visible = true


# ------------------------------------------------------------------ un tasto
class Tasto:
	extends Control
	signal premuto(indice: int)

	var gioco
	var indice := 0
	var voce = null                # { k: "s"|"i", id }
	var glifo := ""
	var icona := ""                # id dell'icona disegnata (vuoto: si usa il glifo)
	var ogg := ""                  # id dell'oggetto sulla barra
	var quanti := -1:              # quanti ce ne sono nella borsa (−1: non è un oggetto)
		set(v):
			if v != quanti:
				quanti = v
				_disegno.queue_redraw()
				_sopra.queue_redraw()
	var nome := ""
	var ruolo := ""
	var liv := 1                   # livello della tecnica (o del destriero, per quelle a cavallo)
	var colore := Color(0.8, 0.8, 0.8)
	var pts_costo := 0             # Punti consumati: rombi sul tasto
	var esplode := false           # Esecuzione dell'Ombra: si accende con 5 Marchi sul bersaglio
	var tecnica := ""              # id della tecnica ("" = un oggetto, o niente)
	var finale := false            # il colpo finale: il tasto dice quanto è preparato
	var pronto := -1:              # … da 0 a 5 (mano.gd, `preparato`); −1: non lo dice
		set(v):
			if v != pronto:
				if v > pronto and pronto >= 0:
					_conta = 1.0
					set_process(true)
				pronto = v
				_sopra.queue_redraw()
	var lampo := false             # il lampo della Via l'ha acceso: gratis, e più forte
	var anima := false             # l'arma leggendaria impugnata cambia questa tecnica (anime.gd)
	var _arde := 0.0               # quanto arde (sale e scende in un attimo)
	var _conta := 0.0              # una tacca appena arrivata
	var base := false              # colpo base (cambia durante il Risveglio)
	var risvegliato := false       # Risveglio acceso: cornice d'oro
	var spento := false            # risorsa insufficiente o non imparata
	var acceso := false            # è il momento di premerlo
	var quota := 0.0               # 0..1 di ricarica rimasta
	var secondi := 0.0
	var _giu := false
	var _lampo := 0.0              # appena tornato pronto
	var _colpo := 0.0              # appena premuto
	var _disegno: Control          # l'icona sta per conto suo: è fatta di decine di forme e cambia di rado
	var _sopra: Control            # ricarica, cornice, tasto, segni

	func _init() -> void:
		custom_minimum_size = Vector2(LATO, LATO)
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = " "
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_disegno = Control.new()
		_disegno.draw.connect(_disegna_icona)
		_sopra = Control.new()
		_sopra.draw.connect(_disegna_sopra)
		for c: Control in [_disegno, _sopra]:
			c.set_anchors_preset(Control.PRESET_FULL_RECT)
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(c)
		mouse_entered.connect(_sopra.queue_redraw)
		mouse_exited.connect(_sopra.queue_redraw)
		set_process(false)

	func imposta(v, io: Dictionary) -> void:
		var prima := [icona, ogg, glifo, spento, ruolo, pts_costo, tecnica, anima]
		voce = v
		glifo = ""
		icona = ""
		ogg = ""
		nome = ""
		ruolo = ""
		spento = false
		esplode = false
		base = false
		pts_costo = 0
		tecnica = ""
		finale = false
		anima = false
		if v is Dictionary and v.get("k") == "s" and Dati.SKILLS.has(v.id):
			var sk: Dictionary = Dati.SKILLS[v.id]
			glifo = String(sk.get("glyph", "?"))
			icona = String(v.id) if Icone.ha(String(v.id)) else ""
			nome = String(sk.name)
			ruolo = Hud.ruolo_di(sk)
			colore = Dati.colore(sk.get("color", 0xcccccc))
			var costo := float(sk.get("cost", 0))
			var ho := float(io.get("res", 0))
			if String(io.get("rt", "")) == "mana":
				costo = float(io.get("rmax", 0)) * costo / 100.0
			spento = costo > ho + 0.5
			pts_costo = int(sk.get("ptsCost", 0))
			base = String(sk.get("ruolo", "")) == "accumulo" or sk.get("base", false)
			esplode = sk.has("esplode")
			tecnica = String(v.id)
			finale = sk.get("finale", false) and ruolo == "potente"
			anima = String(Anime.impugnata(gioco).get("tec", "")) == tecnica
			if pts_costo > int(io.get("pts", 0)):
				spento = spento or not io.get("buffs", []).any(func(bf) -> bool: return String(bf.b) == "occasione")
			liv = maxi(int(io.get("sk", {}).get(v.id, 0)), 1)
			if String(sk.get("type", "")) == "rialza" and int(io.get("pts", 0)) < 1:       # senza Ossa non si rialza nessuno
				spento = true
			TecnicheDestriero.imposta_tasto(self, sk, io)      # tecniche a cavallo: livello del destriero richiesto
		elif v is Dictionary and v.get("k") == "i" and Dati.ITEMS.has(v.id):
			var it: Dictionary = Dati.ITEMS[v.id]
			ogg = String(v.id)
			nome = String(it.name)
			colore = Color(0.85, 0.85, 0.8)
		if ogg == "":
			quanti = -1
		if prima != [icona, ogg, glifo, spento, ruolo, pts_costo, tecnica, anima]:
			_disegno.queue_redraw()
			_sopra.queue_redraw()

	func tempo(ora: int, ricariche: Dictionary, gcd_fine: float, gcd_durata: float) -> void:
		var q := 0.0
		var s := 0.0
		if voce is Dictionary and voce.get("k") == "s":
			var sk: Dictionary = Dati.SKILLS.get(voce.id, {})
			if ricariche.has(voce.id):
				var c: Dictionary = ricariche[voce.id]
				if float(c.fine) > ora:
					q = (float(c.fine) - ora) / maxf(1.0, float(c.durata))
					s = (float(c.fine) - ora) / 1000.0
			if not sk.get("offgcd", false) and gcd_fine > ora:
				var qg := (gcd_fine - ora) / maxf(1.0, gcd_durata)
				if qg > q:
					q = qg
					s = 0.0
		if absf(q - quota) > 0.008 or int(s * 10) != int(secondi * 10) or (q <= 0.0 and quota > 0.0):
			if q <= 0.0 and quota > 0.0 and secondi > 0.0:
				_lampo = 1.0
				set_process(true)
			quota = q
			secondi = s
			_sopra.queue_redraw()

	## Accende il tasto («adesso!»), lo segna risvegliato, o lo fa bruciare perché è arrivato il lampo; costa un ridisegno solo se cambia o se sta pulsando.
	func segnala(adesso: bool, risveglio: bool, dal_lampo := false) -> void:
		if adesso != acceso or risveglio != risvegliato or dal_lampo != lampo:
			acceso = adesso
			risvegliato = risveglio
			lampo = dal_lampo
			set_process(true)
			queue_redraw()
			_sopra.queue_redraw()

	func colpo() -> void:
		_colpo = 1.0
		set_process(true)

	func _process(dt: float) -> void:
		_lampo = maxf(0.0, _lampo - dt * 2.6)
		_colpo = maxf(0.0, _colpo - dt * 6.0)
		_conta = maxf(0.0, _conta - dt * 4.0)
		_arde = move_toward(_arde, 1.0 if lampo else 0.0, dt * 6.0)
		_disegno.scale = Vector2.ONE * (1.0 - 0.07 * _colpo + 0.10 * _arde)
		_disegno.pivot_offset = size * 0.5
		_sopra.queue_redraw()
		if acceso or _arde > 0.0 or (risvegliato and base):
			queue_redraw()
		elif _lampo <= 0.0 and _colpo <= 0.0 and _conta <= 0.0:
			set_process(false)

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			if ev.button_index == MOUSE_BUTTON_LEFT:
				# si attiva al rilascio, così tenendo premuto si può trascinare il tasto altrove
				if ev.pressed:
					_giu = true
				elif _giu:
					_giu = false
					if Rect2(Vector2.ZERO, size).has_point(ev.position):
						premuto.emit(indice)
				accept_event()
			elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed and voce != null:
				Rete.manda({"t": "qb", "i": indice, "v": null})
				accept_event()

	func _get_drag_data(_p: Vector2) -> Variant:
		_giu = false
		if not (voce is Dictionary):
			return null
		var v: Control
		if ogg != "":
			v = IconeOggetti.Vista.new(ogg, 48.0)
		elif icona != "":
			v = Icone.Vista.new(icona, 48.0)
		else:
			v = Stile.scritta(glifo, 30)
		set_drag_preview(v)
		return {"tipo": "tasto", "i": indice, "v": voce}

	func _can_drop_data(_p: Vector2, d: Variant) -> bool:
		return d is Dictionary and String(d.get("tipo", "")) in ["tasto", "tec", "ogg"]

	func _drop_data(_p: Vector2, d: Variant) -> void:
		match String(d.tipo):
			"tec":
				Rete.manda({"t": "qb", "i": indice, "v": {"k": "s", "id": d.id}})
			"ogg":
				Rete.manda({"t": "qb", "i": indice, "v": {"k": "i", "id": d.id}})
			"tasto":
				if int(d.i) != indice:
					Rete.manda({"t": "qb", "i": int(d.i), "v": voce})
					Rete.manda({"t": "qb", "i": indice, "v": d.v})
		Suoni.suona("ui_scelta")

	## La stessa descrizione che c'è nel libro delle tecniche e nella borsa.
	func _make_custom_tooltip(_t: String) -> Object:
		if BarraRapida.muta:
			return Pezzi.descrizione("———", Stile.ORO_CHIARO, ["La parola ce l'ha lui. Tu hai ancora la Via."])
		var tasto := Tasti.nome_barra(indice)
		if ogg != "":
			return Oggetti.scheda({"id": ogg, "n": maxi(quanti, 0)}, "Non ne hai più" if quanti == 0 else ("Tasto %s: usa" % tasto if tasto != "" else ""), false)
		if voce is Dictionary and voce.get("k") == "s":
			return LibroTecniche.scheda(String(voce.id), liv, gioco, tasto)
		return Pezzi.descrizione("Tasto libero", Stile.ORO_CHIARO, ["Trascinaci sopra una tecnica dal libro ({abilita}) o un oggetto dalla borsa ({inventario}).".format({"abilita": Tasti.nome("abilita"), "inventario": Tasti.nome("inventario")})], null, 300.0, "tasto " + tasto if tasto != "" else "")

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var rid := get_canvas_item()
		if _arde > 0.0:                        # il lampo: il tasto brucia del colore della Via, e una vampa gli sale dietro
			var q := _arde * (0.82 + 0.18 * sin(Time.get_ticks_msec() * 0.017))
			Stile.d_ombra(rid, Rect2(r.position + Vector2(-5, -16), r.size + Vector2(10, 18)), 30.0, Color(Mano.tinta(gioco.io.get("via")), 0.95 * q))
			Stile.d_ombra(rid, r.grow(3.0), 12.0, Color(1.0, 0.95, 0.82, 0.75 * q))
		elif acceso:
			var p := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.011)
			var cb: Color = Hud.RUOLI.get(ruolo, Color.WHITE)
			Stile.d_ombra(rid, r.grow(-3.0), 17.0, Color(cb.lerp(Color(1, 0.9, 0.6), 0.35), 0.45 + 0.45 * p))
		elif base and risvegliato:
			Stile.d_ombra(rid, r.grow(-3.0), 13.0, Color(1.0, 0.78, 0.30, 0.42 + 0.14 * sin(Time.get_ticks_msec() * 0.005)))
		Stile.d_riempi(rid, Stile.d_smussi(r, 6.0), Color(0.020, 0.028, 0.078, 0.96), Color(0.055, 0.070, 0.155, 0.96))

	func _disegna_icona() -> void:
		var q := Rect2(2.5, 2.5, size.x - 5.0, size.y - 5.0)
		if BarraRapida.muta and ogg == "" and (icona != "" or glifo != ""):          # inchiostro sulla carta, e nessuna parola
			_disegno.draw_rect(q, Color(0.52, 0.44, 0.31))
			var c := q.get_center()
			for k in range(5):
				var a := indice * 1.7 + k * 1.3
				_disegno.draw_circle(c + Vector2(cos(a), sin(a)) * (4.0 + k * 1.6), 9.0 + 4.0 * sin(indice * 2.1 + k * 3.7), Color(0.045, 0.034, 0.034), true, -1.0, true)
			return
		if ogg != "":
			IconeOggetti.disegna(_disegno, ogg, q, spento or quanti == 0)
		elif icona != "":
			Icone.disegna(_disegno, icona, q, spento)
		elif glifo != "":
			Pezzi.scrivi(_disegno, Vector2(size.x * 0.5, size.y * 0.5 + 11.0), glifo, 30, colore if not spento else colore.darkened(0.6), 0)
		else:                                  # libero: un rombo appena accennato
			var rid := _disegno.get_canvas_item()
			Stile.d_linea(rid, Stile.d_rombo(size * 0.5, 9.0, 9.0), Color(0.50, 0.58, 0.85, 0.20), 1.2, true)

	func _disegna_sopra() -> void:
		var ci := _sopra
		var rid := ci.get_canvas_item()
		var r := Rect2(Vector2.ZERO, size)
		var c := size * 0.5
		if quota > 0.0:
			var q := Rect2(3, 3, size.x - 6, size.y - 6)
			var sp := Pezzi.spicchio(q, quota)
			if sp.size() > 2 and quota < 0.999:
				ci.draw_colored_polygon(sp, Color(0.008, 0.012, 0.045, 0.70))
				ci.draw_line(c, sp[1], Color(1.0, 0.95, 0.82, 0.55), 1.4, true)
			else:
				ci.draw_rect(q, Color(0.008, 0.012, 0.045, 0.70))
			if secondi >= 1.0:
				Pezzi.scrivi(ci, Vector2(c.x, c.y + 8.5), Pezzi.durata(secondi), 24, Color(1.0, 0.97, 0.88), 0, Stile.titoli(), 6)
		if _lampo > 0.0:
			ci.draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(1.0, 0.98, 0.88, 0.55 * _lampo * _lampo))
		if _colpo > 0.0:
			ci.draw_rect(Rect2(3, 3, size.x - 6, size.y - 6), Color(1.0, 0.95, 0.75, 0.22 * _colpo))
		var sopra := get_global_rect().has_point(get_global_mouse_position()) and is_visible_in_tree()
		var orlo := Color(Stile.ORO, 0.62) if voce != null else Color(0.52, 0.60, 0.85, 0.30)
		if sopra:
			orlo = Stile.ORO_CHIARO
		if base and risvegliato:
			orlo = Color(1.0, 0.86, 0.42)
		if acceso:
			orlo = (Hud.RUOLI.get(ruolo, Color.WHITE) as Color).lerp(Color(1.0, 0.96, 0.80), 0.35 + 0.35 * sin(Time.get_ticks_msec() * 0.011))
		if _arde > 0.0:
			orlo = orlo.lerp(Mano.tinta(gioco.io.get("via")).lerp(Color(1.0, 0.98, 0.90), 0.55 + 0.35 * sin(Time.get_ticks_msec() * 0.017)), _arde)
		Pezzi.cornice_icona(ci, r, orlo, 6.0, maxf(2.6 if acceso else 1.6, 4.0 * _arde))
		if anima:                              # l'arma leggendaria la cambia: l'orlo è d'arancio, e in alto a destra c'è incastonata una brace
			var ar := Color(1.0, 0.52, 0.12)
			Stile.d_linea(rid, Stile.d_smussi(r.grow(-2.6), 5.5), Color(ar, 0.95), 2.0, true)
			var g := Vector2(size.x - 6.5, 6.5)
			Stile.d_ombra(rid, Rect2(g - Vector2(6, 6), Vector2(12, 12)), 9.0, Color(ar, 0.75))
			Stile.d_riempi(rid, Stile.d_rombo(g, 9.5, 11.0), Pezzi.BUIO, Pezzi.BUIO)
			Stile.d_riempi(rid, Stile.d_rombo(g, 7.2, 8.6), Color(1.0, 0.78, 0.36), Color(0.92, 0.26, 0.04))
			Stile.d_riempi(rid, Stile.d_rombo(g + Vector2(0, 1.4), 3.0, 4.4), Color(1.0, 0.98, 0.86), Color(1.0, 0.86, 0.50))
		if Hud.RUOLI.has(ruolo):               # che cosa fa: la pietra colorata sul bordo
			var g := Vector2(c.x, size.y - 1.5)
			var col: Color = Hud.RUOLI[ruolo]
			Stile.d_riempi(rid, Stile.d_rombo(g, 8.0, 6.5), Pezzi.BUIO, Pezzi.BUIO)
			Stile.d_riempi(rid, Stile.d_rombo(g, 6.0, 4.8), col.lightened(0.40), col.darkened(0.30))
		if finale and pronto >= 0:             # quanto è preparato: cinque tacche, del colore della Via; accese tutte, è ora
			var tinta := Mano.tinta(gioco.io.get("via"))
			for k in range(5):
				var nuova := _conta if k == pronto - 1 else 0.0
				var p := Vector2(c.x + (k - 2) * 10.5, size.y - 13.0)
				Stile.d_riempi(rid, Stile.d_rombo(p, 6.4 + 3.0 * nuova, 7.4 + 3.0 * nuova), Pezzi.BUIO, Pezzi.BUIO)
				if k < pronto:
					var f := tinta.lerp(Color(1.0, 0.98, 0.90), 0.30 + 0.6 * nuova) if not spento else Color(0.5, 0.45, 0.35)
					Stile.d_riempi(rid, Stile.d_rombo(p, 4.6 + 2.5 * nuova, 5.6 + 2.5 * nuova), f.lightened(0.35), f)
				else:
					Stile.d_riempi(rid, Stile.d_rombo(p, 4.0, 5.0), Color(0.30, 0.27, 0.24), Color(0.17, 0.15, 0.14))
		for k in range(pts_costo):             # costo in Punti: rombi in basso a destra
			var p := Vector2(size.x - 9.0 - k * 10.0, size.y - 13.0)
			Stile.d_riempi(rid, Stile.d_rombo(p, 5.0, 6.0), Pezzi.BUIO, Pezzi.BUIO)
			Stile.d_riempi(rid, Stile.d_rombo(p, 3.4, 4.4), Color(1.0, 0.9, 0.55) if not spento else Color(0.5, 0.45, 0.35), Color(0.9, 0.62, 0.2) if not spento else Color(0.4, 0.35, 0.3))
		if quanti >= 0:
			Pezzi.scrivi(ci, Vector2(size.x - 5.0, size.y - 6.0), str(quanti), 16, Color.WHITE if quanti > 0 else Stile.BRACE, 1)
		Pezzi.targa_tasto(ci, Vector2(-4, -6), Tasti.nome_barra(indice), 14, acceso)
		TecnicheDestriero.disegna_tasto(self, ci)


# ------------------------------------------------------------------ la gemma della Suprema
## La Tecnica Suprema non si carica: ha una ricarica, che i colpi finali accorciano. L'anello si chiude col tempo; piena,
## la gemma arde. Un clic (o il suo tasto) la lancia.
class Gemma:
	extends Control
	const R := 40.0
	var gioco
	var _manca := -1.0
	var _pronta := false
	var _chiusa := false                       # non ancora imparata
	var _sk := {}
	var _lampo := 0.0
	var _fondo: Control
	var _sopra: Control

	func _init() -> void:
		size = Vector2(100, 100)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tooltip_text = " "
		_fondo = Control.new()
		_fondo.draw.connect(_disegna_fondo)
		_sopra = Control.new()
		_sopra.draw.connect(_disegna_sopra)
		for c: Control in [_fondo, _sopra]:
			c.size = size
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(c)

	func _has_point(p: Vector2) -> bool:
		return p.distance_to(size * 0.5) < R + 8.0

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			gioco.usa_suprema()
			accept_event()

	func _process(dt: float) -> void:
		if gioco == null or gioco.io.is_empty():
			return
		if _sk.is_empty():
			for sid in Dati.SKILLS:
				if Dati.SKILLS[sid].get("sup", false) and String(Dati.SKILLS[sid].get("cls", "")) == gioco.classe:
					_sk = Dati.SKILLS[sid].duplicate()
					_sk["id"] = sid
			_fondo.queue_redraw()
		var io: Dictionary = gioco.io
		var chiusa := int(io.get("lvl", 1)) < int(Dati.gioco.SUPREMA.lvl)
		var ora: float = gioco.ora()
		var m := maxf(0.0, float(io.get("sums", 0)) - (ora - float(io.get("_su_t", ora)))) / 1000.0
		var pronta := m <= 0.0 and not chiusa
		if pronta and not _pronta and _manca > 0.0:
			_lampo = 1.0
			Suoni.suona("ui_conferma", -8.0)
		_lampo = maxf(0.0, _lampo - dt * 1.4)
		if pronta != _pronta or chiusa != _chiusa:
			_pronta = pronta
			_chiusa = chiusa
			_fondo.queue_redraw()
			_sopra.queue_redraw()
		if _pronta or _lampo > 0.0 or int(m * 20.0) != int(_manca * 20.0):
			_sopra.queue_redraw()
		_manca = m

	func _disegna_fondo() -> void:
		var c := size * 0.5
		var ci := _fondo
		var col := Stile.classe(gioco.classe if gioco != null else "lama")
		for k in range(4):
			ci.draw_circle(c, R + 15.0 - k * 3.0, Color(0, 0, 0.02, 0.17), true, -1.0, true)
		ci.draw_arc(c, R + 4.0, 0.0, TAU, 72, Color(0.012, 0.018, 0.055), 13.0, true)
		ci.draw_arc(c, R + 9.8, 0.0, TAU, 72, Stile.ORO_SCURO, 2.6, true)
		ci.draw_arc(c, R + 9.8, PI * 1.08, PI * 1.92, 36, Stile.ORO_CHIARO, 1.8, true)
		ci.draw_arc(c, R - 1.0, 0.0, TAU, 72, Color(Stile.ORO, 0.75), 1.5, true)
		# la pietra: un taglio a otto facce, chiaro in alto e scuro in basso
		var acceso := 1.0 if _pronta else (0.30 if _chiusa else 0.62)
		var n := 8
		for i in range(n):
			var a0 := TAU * (i + 0.5) / n - PI * 0.5
			var a1 := TAU * (i + 1.5) / n - PI * 0.5
			var lu := 0.5 - 0.5 * sin((a0 + a1) * 0.5)
			var base := col.lerp(Color(0.02, 0.03, 0.09), 0.72 - 0.42 * lu * acceso)
			var fuori := PackedVector2Array([c + Vector2.from_angle(a0) * (R - 2.0), c + Vector2.from_angle(a1) * (R - 2.0), c + Vector2.from_angle(a1) * R * 0.62, c + Vector2.from_angle(a0) * R * 0.62])
			ci.draw_polygon(fuori, PackedColorArray([base.darkened(0.25), base.darkened(0.25), base.lightened(0.10 * acceso), base.lightened(0.10 * acceso)]))
			ci.draw_line(fuori[0], fuori[3], Color(col.lightened(0.4), 0.30 * acceso), 1.0, true)
			ci.draw_line(fuori[3], fuori[2], Color(col.lightened(0.5), 0.40 * acceso), 1.2, true)
		var piano := PackedVector2Array()
		for i in range(n):
			piano.append(c + Vector2.from_angle(TAU * (i + 0.5) / n - PI * 0.5) * R * 0.62)
		Stile.d_riempi(ci.get_canvas_item(), piano, col.lerp(Color(0.05, 0.06, 0.16), 0.80 - 0.40 * acceso), col.lerp(Color(0.02, 0.03, 0.09), 0.90 - 0.18 * acceso))
		var l := 50.0
		var a := 1.0 if _pronta else (0.28 if _chiusa else 0.42)
		Emblemi.disegna(ci, gioco.classe if gioco != null else "lama", Rect2(c - Vector2(l, l) * 0.5, Vector2(l, l)), Color(Emblemi.LUCE, a), Color(Emblemi.MEZZO, a), Color(Emblemi.BUIO, a))

	func _disegna_sopra() -> void:
		var c := size * 0.5
		var ci := _sopra
		var tot := float(Dati.gioco.SUPREMA.get("cd", 30))
		var t := Time.get_ticks_msec() * 0.001
		if _chiusa:
			Pezzi.scrivi(ci, c + Vector2(0, 8), str(int(Dati.gioco.SUPREMA.lvl)), 22, Color(0.78, 0.82, 0.94), 0, Stile.titoli())
			return
		var q := clampf(1.0 - maxf(0.0, _manca) / tot, 0.0, 1.0)
		if _pronta:
			var p := 0.5 + 0.5 * sin(t * 5.0)
			var col := Stile.classe(gioco.classe).lerp(Color(1.0, 0.84, 0.45), 0.6)
			for k in range(3):
				ci.draw_arc(c, R + 6.0 + k * 3.5, 0.0, TAU, 64, Color(col, (0.30 - k * 0.09) * (0.65 + 0.35 * p)), 5.0, true)
			ci.draw_arc(c, R + 4.4, 0.0, TAU, 72, Color(1.0, 0.86, 0.46), 4.4, true)
			ci.draw_arc(c, R + 4.4, 0.0, TAU, 72, Color(1.0, 0.98, 0.86, 0.55 + 0.45 * p), 1.6, true)
			for i in range(8):                       # raggi che girano piano
				var a := t * 0.6 + TAU * i / 8.0
				var v := Vector2.from_angle(a)
				var lung := 9.0 + 4.0 * sin(t * 3.0 + i * 1.7)
				ci.draw_colored_polygon(PackedVector2Array([c + v.rotated(-0.055) * (R + 11.0), c + v * (R + 11.0 + lung), c + v.rotated(0.055) * (R + 11.0)]), Color(1.0, 0.88, 0.52, 0.75))
		else:
			ci.draw_arc(c, R + 4.4, -PI * 0.5, -PI * 0.5 + TAU * q, maxi(4, int(72 * q)), Color(1.0, 0.74, 0.30), 4.4, true)
			var punta := c + Vector2.from_angle(-PI * 0.5 + TAU * q) * (R + 4.4)
			ci.draw_circle(punta, 3.6, Color(1.0, 0.95, 0.78), true, -1.0, true)
			Pezzi.scrivi(ci, c + Vector2(0, 9.5), str(int(ceil(_manca))), 28, Color(1.0, 0.97, 0.88), 0, Stile.titoli(), 7)
		if _lampo > 0.0:
			ci.draw_circle(c, R, Color(1.0, 0.97, 0.82, 0.55 * _lampo), true, -1.0, true)
			ci.draw_arc(c, R + 8.0 + 34.0 * (1.0 - _lampo), 0.0, TAU, 64, Color(1.0, 0.90, 0.58, 0.8 * _lampo), 3.0, true)
		var chiave := Tasti.nome_breve_di("suprema")
		Pezzi.targa_tasto(ci, Vector2(c.x - R - 6.0, c.y - R - 3.0), chiave, 15, _pronta)          # in alto a sinistra, come sugli altri tasti

	func _make_custom_tooltip(_t: String) -> Object:
		var S: Dictionary = Dati.gioco.SUPREMA
		if _sk.is_empty():
			return null
		return Pezzi.descrizione(String(_sk.name), Stile.ORO_CHIARO, [String(_sk.get("desc", "")), ["Ricarica: %d s; ogni colpo finale la accorcia di %d s." % [int(S.cd), int(S.finaleS)], Stile.ORO] if not _chiusa else ["Si impara al livello %d." % int(S.lvl), Stile.BRACE]],
				Icone.Vista.new(String(_sk.id), 48.0) if Icone.ha(String(_sk.id)) else null, 340.0, "Tecnica Suprema   ·   tasto %s" % Tasti.nome("suprema"))


# ------------------------------------------------------------------ esperienza
class Esperienza:
	extends Control
	var gioco
	var _q := 0.0
	var _mostra := 0.0
	var _lampo := 0.0
	var _ho := 0.0
	var _serve := 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = " "
		set_process(false)

	func metti(ho: float, serve: float) -> void:
		var q := clampf(ho / serve, 0.0, 1.0)
		if ho != _ho and _serve > 1.0:
			_lampo = 1.0
			set_process(true)
		else:
			_mostra = q
		_ho = ho
		_serve = serve
		_q = q
		queue_redraw()

	func _process(dt: float) -> void:
		_lampo = maxf(0.0, _lampo - dt * 1.2)
		if _q < _mostra:                       # livello nuovo: si ricomincia
			_mostra = 0.0
		_mostra = move_toward(_mostra, _q, dt * maxf(0.02, absf(_q - _mostra) * 3.0))
		queue_redraw()
		if _lampo <= 0.0 and is_equal_approx(_mostra, _q):
			set_process(false)

	func _has_point(p: Vector2) -> bool:
		return Rect2(-4, -5, size.x + 8, size.y + 14).has_point(p)

	func _draw() -> void:
		var rid := get_canvas_item()
		var r := Rect2(Vector2.ZERO, size)
		var s := Stile.d_smussi(r, 4.0)
		Stile.d_riempi(rid, s, Color(0.012, 0.016, 0.05, 0.95), Color(0.05, 0.05, 0.13, 0.95))
		var x := r.size.x * _mostra
		var p := Pezzi.taglia(Stile.d_smussi(r.grow(-1.5), 3.0), x)
		if p.size() > 2:
			var piena := int(gioco.io.get("ferma", 0)) == 1          # al 64 aspetta la campana, al 65 è finita: d'oro
			var c := (Color(0.93, 0.66, 0.22) if piena else Pezzi.ESPERIENZA).lerp(Color(0.92, 0.86, 1.0), _lampo * 0.6)
			Stile.d_riempi(rid, p, c.lightened(0.25), c.darkened(0.35))
			draw_line(Vector2(x, 1.5), Vector2(x, r.size.y - 1.5), Color(1.0, 0.97, 1.0, 0.75), 1.6)
		for i in range(1, 10):
			var xt := r.size.x * i / 10.0
			draw_line(Vector2(xt, 1), Vector2(xt, r.size.y - 1), Color(0.0, 0.0, 0.03, 0.75), 2.0)
			draw_line(Vector2(xt, 1), Vector2(xt, r.size.y - 1), Color(Stile.ORO, 0.35), 0.8)
		Stile.d_linea(rid, s, Color(Stile.ORO, 0.50), 1.1, true)

	func _make_custom_tooltip(_t: String) -> Object:
		if int(gioco.io.get("lvl", 1)) >= int(Dati.gioco.ULTIMO.lvl):
			return Pezzi.descrizione("Esperienza", Stile.ORO_CHIARO, ["Sei in cima: livello %d." % int(Dati.gioco.ULTIMO.lvl), ["Da qui in poi quello che le missioni insegnano diventa tael.", Stile.TESTO_3]])
		if int(gioco.io.get("ferma", 0)) == 1:
			return Pezzi.descrizione("Esperienza", Stile.ORO_CHIARO, ["Barra piena.", [String(Dati.gioco.ULTIMO.piena), Stile.TESTO_3]])
		return Pezzi.descrizione("Esperienza", Color(0.80, 0.70, 1.0), ["%s su %s  (%d%%)" % [Pezzi.migliaia(int(_ho)), Pezzi.migliaia(int(_serve)), int(_ho / _serve * 100.0)], ["Al livello %d mancano %s punti." % [int(gioco.io.get("lvl", 1)) + 1, Pezzi.migliaia(int(_serve - _ho))], Stile.TESTO_3]])
