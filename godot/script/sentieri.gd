class_name Sentieri
extends Finestra
## I Sentieri Lontani: le mete a cui porta la Viandante Lu, ognuna con la sua carta dipinta, i livelli, il prezzo e quanta gente
## c'è adesso. Da una terra lontana si torna anche al proprio villaggio.

var gioco
var png := 0
var _dati: Dictionary = {}             # ultimo messaggio `viaggio`
var _t := 0.0


func _init() -> void:
	super("viaggi", "Sentieri Lontani", "bussola", 780)
	posto = Vector2(0.5, 0.3)


func costruisci() -> void:
	aperta.connect(_riempi)


func metti(m: Dictionary) -> void:
	_dati = m
	png = int(m.get("npc", 0))
	if visible:
		_riempi()


func _riempi() -> void:
	Finestre.svuota(corpo)
	var qui := String(_dati.get("qui", ""))
	var defs := Mappe.definizioni()
	if qui != "" and defs.has(qui):
		var p := PanelContainer.new()
		var st := Stile.Riquadro.new(10.0)
		st.accento = Color(Stile.GIADA, 0.26)
		st.filo = Color(Stile.GIADA, 0.6)
		p.add_theme_stylebox_override("panel", st)
		corpo.add_child(p)
		var h := Stile.riga(12)
		p.add_child(h)
		h.add_child(Pezzi.Tondo.new(String(gioco.regno), 42.0, Stile.regno(String(gioco.regno))))
		var l := Stile.colonna(0)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(l)
		l.add_child(Stile.scritta(String(Dati.KINGDOMS.get(gioco.regno, {}).get("villageName", "Il tuo villaggio")), 20, Stile.ORO_CHIARO))
		l.add_child(Stile.testo("Adesso sei qui: %s." % String(defs[qui].nome), 15, Stile.TESTO_2))
		var b := Stile.pulsante("Torna a casa", "", func() -> void: _parti("torna", ""), "ui_conferma")
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	else:
		corpo.add_child(Stile.testo("«Oltre i monti ci sono terre dove chi è forte lo diventa di più. Dimmi dove vuoi andare.»", 16, Stile.TESTO_2, true))
	# la strada che porta dai Tre: la Viandante la conosce dalla missione n05
	var tre := PanelContainer.new()
	var stt := Stile.Riquadro.new(10.0)
	stt.accento = Color(0.72, 0.10, 0.06, 0.30)
	stt.filo = Color(0.86, 0.30, 0.16, 0.7)
	tre.add_theme_stylebox_override("panel", stt)
	corpo.add_child(tre)
	var ht := Stile.riga(14)
	tre.add_child(ht)
	var v := Stile.colonna(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ht.add_child(v)
	v.add_child(Stile.scritta("Il Registro dei Tre", 21, Stile.ORO_CHIARO))
	v.add_child(Stile.testo("«C'è anche una strada che porta da loro. Per farla bisogna firmare.»  Livello %d, da 1 a %d." % [int(Dati.gioco.INCURSIONE.liv), int(Dati.gioco.INCURSIONE.max)], 15, Stile.TESTO_2))
	var b := Stile.pulsante("Apri il Registro", "", func() -> void:
		Rete.manda({"t": "inc", "a": "apri", "npc": png})
		chiudi(), "ui_conferma")
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ht.add_child(b)
	for id: String in defs:
		if id != qui:
			corpo.add_child(_meta(id, defs[id]))


func _parti(azione: String, meta: String) -> void:
	Rete.manda({"t": "viaggio", "npc": png, "a": azione, "m": meta} if meta != "" else {"t": "viaggio", "npc": png, "a": azione})
	chiudi()


func _meta(id: String, d: Dictionary) -> Control:
	var lvl := int(gioco.io.get("lvl", 1))
	var tael := int(gioco.io.get("tael", _dati.get("tael", 0)))
	var basso := lvl < int(d.minLvl)
	var povero := tael < int(d.get("prezzo", 0))
	var gente := int((_dati.get("n", {}) as Dictionary).get(id, 0))
	var tinta: Color = MappaGrande.TINTE.get(id, Stile.ORO)
	var p := PanelContainer.new()
	var st := Stile.Riquadro.new(9.0)
	st.accento = Color(tinta, 0.20 if not basso else 0.06)
	p.add_theme_stylebox_override("panel", st)
	var h := Stile.riga(14)
	p.add_child(h)
	var veduta := Tondino.new(id, 78.0, tinta)
	veduta.modulate = Color(1, 1, 1) if not basso else Color(0.55, 0.58, 0.72)
	h.add_child(veduta)
	var v := Stile.colonna(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Stile.scritta(String(d.nome), 22, Stile.ORO_CHIARO if not basso else Stile.TESTO_3))
	v.add_child(Pezzi.puntini([["Livelli %d-%d" % [int(d.liv[0]), int(d.liv[1])] if d.get("liv") is Array else "Tutti contro tutti", Stile.TESTO],
			["nessuno, adesso" if gente == 0 else ("c'è una persona" if gente == 1 else "ci sono %d persone" % gente), Stile.TESTO_3 if gente == 0 else Missioni.VERDE]]))
	v.add_child(Stile.testo_breve(String(d.get("breve", d.desc)), 15, Stile.TESTO_2 if not basso else Stile.TESTO_3, 2, -1))
	var f := Stile.colonna(6)
	f.custom_minimum_size.x = 112
	f.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(f)
	if int(d.get("prezzo", 0)) > 0:
		var t := Pezzi.Tael.new(int(d.prezzo), 17)
		t.metti(int(d.prezzo), not povero)
		t.alignment = BoxContainer.ALIGNMENT_CENTER
		f.add_child(t)
	else:
		f.add_child(Stile.testo("gratis", 16, Missioni.VERDE, true, 1))
	var b := Stile.pulsante("Livello %d" % int(d.minLvl) if basso else "Parti", "" if not basso else "Piccolo", func() -> void: _parti("vai", id), "ui_conferma")
	b.disabled = basso or povero
	f.add_child(b)
	return p


func _process(dt: float) -> void:
	if not visible or png == 0:
		return
	_t -= dt
	if _t > 0.0:
		return
	_t = 0.5
	var n = gioco.ents.get(png)                    # allontanandosi da chi accompagna si chiude
	if n == null or Vector2(n.x - gioco.me.x, n.z - gioco.me.z).length() > 10.0:
		chiudi()


## Una terra vista dall'alto, in un tondo: la sua carta dipinta (la usano anche le schede della mappa grande).
class Tondino:
	extends Control
	var id := ""
	var tinta := Stile.ORO

	func _init(chi: String, lato: float, colore: Color) -> void:
		id = chi
		tinta = colore
		custom_minimum_size = Vector2(lato, lato)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y) - 1.0
		var q := Minimappa.carta(id)
		draw_circle(c, r + 1.0, Pezzi.BUIO, true, -1.0, true)
		if q[0] != null:
			var rm: Rect2 = q[1]
			var d: Dictionary = Mappe.definizioni().get(id, {})
			var centro := Vector2(float(d.get("cx", 0.0)), float(d.get("cz", 0.0)))
			var mezzo := float(d.get("raggio", 232.0)) * (1.04 if String(d.get("tipo", "")) != "arena" else 1.35)
			var pts := PackedVector2Array()
			var uv := PackedVector2Array()
			for i in range(48):
				var v := Vector2.from_angle(TAU * i / 48.0)
				pts.append(c + v * (r - 1.0))
				uv.append((centro + v * mezzo - rm.position) / rm.size)
			draw_polygon(pts, PackedColorArray([Color.WHITE]), uv, q[0])
		for k in range(3):                                          # l'ombra del bordo sulla carta
			draw_arc(c, r - 3.0 - k * 2.0, 0.0, TAU, 48, Color(0.01, 0.015, 0.06, 0.22 - k * 0.06), 3.0, true)
		draw_arc(c, r - 0.6, 0.0, TAU, 56, tinta.lerp(Stile.ORO_CHIARO, 0.35), 1.8, true)
