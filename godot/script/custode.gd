class_name CustodeProve
extends Finestra
## Il Custode delle Prove: il proprio Sigillo, i modificatori della settimana e le Prove fra cui scegliere, ognuna con la sua
## pianta, la strada chiusa di questa settimana, la migliore superata e chi è in testa all'albo. Nell'altra pagina i tre cofani
## (pagina_cofani.gd): se ce n'è uno da aprire la finestra si apre lì.

var gioco
var png := 0
var _testa: HBoxContainer
var _quadro: PanelContainer
var _elenco: VBoxContainer
var _pagine: HBoxContainer
var _cofani: PaginaCofani
var _pagina := 0


func _init() -> void:
	super("prove", "Prove del Sigillo", "sigillo", 740)
	posto = Vector2(0.5, 0.30)


func costruisci() -> void:
	_pagine = Stile.segmenti(["Le Prove", "I tre cofani"], 0, vai_a)
	corpo.add_child(_pagine)
	_quadro = PanelContainer.new()
	_quadro.theme_type_variation = "Riquadro"
	corpo.add_child(_quadro)
	_testa = Stile.riga(14)
	_quadro.add_child(_testa)
	_elenco = Stile.colonna(8)
	corpo.add_child(_elenco)
	_cofani = PaginaCofani.new()
	_cofani.gioco = gioco
	corpo.add_child(_cofani)
	vai_a(0)
	Rete.su("cofano", func(m: Dictionary) -> void:          # se n'è aperto uno: si vede qui e accanto a Yun
		if Cofani.nel_mondo != null and is_instance_valid(Cofani.nel_mondo):
			Cofani.nel_mondo.apri(String(m.q), PaginaCofani.cose_di(m, _cofani._m), gioco.me)
		vai_a(1)
		_cofani.apri(m))


func vai_a(quale: int) -> void:
	_pagina = quale
	(_pagine.get_child(quale) as Button).button_pressed = true
	_quadro.visible = quale == 0
	_elenco.visible = quale == 0
	_cofani.visible = quale == 1
	_sistema.call_deferred()


func mostra(m: Dictionary) -> void:
	png = int(m.npc)
	_cofani.png = png
	if m.get("cof") is Dictionary:
		var si := Cofani.da_aprire(m.cof)
		(_pagine.get_child(1) as Button).text = "I tre cofani (da aprire)" if si else "I tre cofani"
		if not visible:
			vai_a(1 if si else 0)
		_cofani.mostra(m.cof)
	var chiave = m.get("key")
	var ho := chiave != null
	var liv := int(chiave) if ho else 0
	Finestre.svuota(_testa)
	var ico := IconeOggetti.Vista.new("sigillo_prova", 58.0)
	ico.spento = not ho
	ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_testa.add_child(ico)
	var v := Stile.colonna(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	_testa.add_child(v)
	v.add_child(Stile.scritta("Il tuo Sigillo: +%d" % liv if ho else "Non hai un Sigillo", 24, Stile.ORO_CHIARO if ho else Stile.TESTO))
	var quanti := int(m.get("party", 1))
	var gruppo := "Da soli o in gruppo, fino a cinque." if quanti <= 1 else "Siete in %d, si può arrivare a cinque." % quanti
	v.add_child(Stile.testo("Il Custode te ne affida uno: apre una Prova, e sale a ogni Prova finita in tempo." if not ho else gruppo + " Finite in tempo, il Sigillo sale.", 16, Stile.TESTO_2))
	if not m.get("leader", true):
		v.add_child(Stile.testo("Solo il capogruppo può aprire una Prova.", 16, Color(1.0, 0.75, 0.45)))
	if not ho:
		var b := Stile.pulsante("Ricevi un Sigillo", "", func() -> void: Rete.manda({"t": "trial", "npc": png, "a": "key"}), "ui_conferma")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = int(gioco.io.get("lvl", 1)) < int(m.get("minLevel", 20))
		_testa.add_child(b)
	# i modificatori della settimana: il primo dal +3, tutti e due dal +6
	var soglia := 3
	for a in m.get("week", []):
		var d: Dictionary = Dati.gioco.AFFIXES.get(String(a), {})
		if d.is_empty():
			continue
		var attivo := liv >= soglia
		var c := Stile.colonna(1)
		c.custom_minimum_size.x = 104
		c.alignment = BoxContainer.ALIGNMENT_CENTER
		c.mouse_filter = Control.MOUSE_FILTER_PASS
		_testa.add_child(c)
		var s := RiquadroProva.Segno.new(String(a), String(d.name), String(d.desc), Color(0.95, 0.42, 0.30))
		s.custom_minimum_size = Vector2(38, 38)
		s.spento = not attivo
		s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(s)
		c.add_child(Stile.testo(String(d.name), 15, Stile.TESTO if attivo else Stile.TESTO_3, true, 1))
		c.add_child(Stile.testo("dal +%d" % soglia, 15, Color(1.0, 0.62, 0.45) if attivo else Stile.TESTO_3, true, 1))
		soglia += 3
	# le Prove
	Finestre.svuota(_elenco)
	var lvl := int(gioco.io.get("lvl", 1))
	for pr in m.get("prove", []):
		_elenco.add_child(_prova(pr, lvl, ho, bool(m.get("leader", true))))
	apri()


func _prova(pr: Dictionary, lvl: int, ho: bool, capo: bool) -> Control:
	var id := String(pr.id)
	var aperta_a_me := lvl >= int(pr.min)
	var P: Dictionary = Dati.gioco.PIANTE.get(id, {})
	var p := PanelContainer.new()
	p.theme_type_variation = "Riquadro"
	var h := Stile.riga(14)
	p.add_child(h)
	var pianta := Pianta.new()
	pianta.dati = P
	pianta.variante = int(pr.get("pianta", {}).get("v", 0)) if pr.get("pianta") is Dictionary else 0
	pianta.spenta = not aperta_a_me
	h.add_child(pianta)
	var v := Stile.colonna(3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Stile.scritta(String(pr.n), 23, Stile.ORO_CHIARO if aperta_a_me else Stile.TESTO_3))
	var best := int(pr.get("best", 0))
	v.add_child(Stile.testo("Dal livello %d  ·  %d minuti  ·  %s" % [int(pr.min), int(pr.tl) / 60, "la tua migliore: +%d" % best if best > 0 else "mai superata"], 16, Stile.TESTO_2))
	if pr.get("albo") is Dictionary:          # la più alta di tutti, questa settimana (server/cofani.js)
		var t := int(pr.albo.t)
		v.add_child(Stile.testo("In testa questa settimana: +%d in %d:%02d, %s" % [int(pr.albo.kl), t / 60, t % 60, ", ".join(PackedStringArray(pr.albo.n))], 16, Stile.ORO_CHIARO))
	if pr.get("pianta") is Dictionary and String(pr.pianta.get("nota", "")) != "":
		v.add_child(Stile.testo("Questa settimana: %s" % _minuscola(String(pr.pianta.nota)), 16, Color(1.0, 0.76, 0.52)))
	if pr.get("pianta") is Dictionary and String(pr.pianta.get("capo", "")) != "":
		v.add_child(Stile.testo(String(pr.pianta.capo), 16, Color(0.80, 0.74, 1.0)))
	var strade := HFlowContainer.new()
	strade.add_theme_constant_override("h_separation", 14)
	strade.add_theme_constant_override("v_separation", 0)
	v.add_child(strade)
	for a in (pr.pianta.get("ali", []) if pr.get("pianta") is Dictionary else []):
		var c := Color.html(String(a.c))
		var r := Stile.riga(6)
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		r.tooltip_text = String(a.n) + ": " + String(a.nota)
		var q := Control.new()
		q.custom_minimum_size = Vector2(11, 20)
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		q.draw.connect(func() -> void: Stile.d_riempi(q.get_canvas_item(), Stile.d_rombo(Vector2(5.5, 11), 5, 5), c.lightened(0.3), c.darkened(0.2)))
		r.add_child(q)
		r.add_child(Stile.una_riga(String(a.n), 15, Stile.TESTO_2 if aperta_a_me else Stile.TESTO_3))
		strade.add_child(r)
	var b := Stile.pulsante("Apri" if aperta_a_me else "Livello %d" % int(pr.min), "", func() -> void:
		Rete.manda({"t": "trial", "npc": png, "a": "open", "p": id})
		chiudi(), "ui_conferma")
	b.disabled = not aperta_a_me or not ho or not capo
	b.custom_minimum_size.x = 112
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	return p


static func _minuscola(t: String) -> String:
	return t.left(1).to_lower() + t.substr(1)


## La pianta in piccolo: le stanze comuni in pietra, le strade nel loro colore, il boss rosso, il tesoro d'oro; quello che
## questa settimana è chiuso resta in ombra con una croce.
class Pianta:
	extends Control
	var dati := {}
	var variante := 0
	var spenta := false

	func _init() -> void:
		custom_minimum_size = Vector2(122, 138)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var stanze: Array = dati.get("stanze", [])
		if stanze.is_empty():
			return
		var rid := get_canvas_item()
		var foglio := Rect2(Vector2.ZERO, size)
		Stile.d_riempi(rid, Stile.d_smussi(foglio, 6.0), Color(0.012, 0.018, 0.055, 0.85), Color(0.030, 0.040, 0.110, 0.85))
		Stile.d_linea(rid, Stile.d_smussi(foglio.grow(-0.5), 6.0), Color(Stile.ORO, 0.30), 1.0, true)
		var b := Rect2(float(stanze[0].r[0]), float(stanze[0].r[1]), 0, 0)
		for s in stanze:
			b = b.expand(Vector2(s.r[0], s.r[1])).expand(Vector2(s.r[2], s.r[3]))
		var q := foglio.grow(-9.0)
		var k := minf(q.size.x / b.size.x, q.size.y / b.size.y)
		var o := q.position + (q.size - b.size * k) * 0.5
		var V: Dictionary = dati.varianti[variante] if variante < (dati.get("varianti", []) as Array).size() else {}
		var chiuse: Array = V.get("chiuse", []) + V.get("allagate", [])
		var su := func(r: Array) -> Rect2:       # il nord (il boss) in alto, come si entra
			return Rect2(o + Vector2(b.end.x - float(r[2]), b.end.y - float(r[3])) * k, Vector2(float(r[2]) - float(r[0]), float(r[3]) - float(r[1])) * k)
		for r in dati.get("vuoti", []):
			draw_rect(su.call(r), Color(0.16, 0.10, 0.30, 0.6) if not spenta else Color(0.1, 0.1, 0.16, 0.5))
		for s in stanze:
			draw_rect((su.call(s.r) as Rect2).grow(1.3), Color(0.0, 0.0, 0.03, 0.9))
		for s in stanze:
			var c := Color(0.42, 0.47, 0.66)
			var ala := String(s.get("ala", ""))
			if String(s.tipo) == "boss":
				c = Color(0.86, 0.22, 0.20)
			elif ala == "tesoro" or String(s.tipo) == "tesoro":
				c = Color(0.95, 0.76, 0.30)
			elif dati.ali.has(ala):
				c = Color.html(String(dati.ali[ala].colore)).darkened(0.12)
			var via: bool = chiuse.has(s.id)
			if spenta:
				c = Color(c.get_luminance() * 0.5, c.get_luminance() * 0.5, c.get_luminance() * 0.62)
			if via:
				c = c.darkened(0.72)
			var q2: Rect2 = su.call(s.r)
			draw_rect(q2, c)
			if via and minf(q2.size.x, q2.size.y) > 6.0:
				draw_line(q2.position, q2.end, Color(1.0, 0.55, 0.42, 0.9), 1.2, true)
				draw_line(Vector2(q2.end.x, q2.position.y), Vector2(q2.position.x, q2.end.y), Color(1.0, 0.55, 0.42, 0.9), 1.2, true)
