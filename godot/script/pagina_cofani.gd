class_name PaginaCofani
extends VBoxContainer
## La pagina «I tre cofani» nella finestra del Custode Yun (custode.gd): i tre cofani veri (cofani.gd, `Vista`), sotto a ciascuno che cosa c'è dentro e quanti sigilli gli mancano, e il lunedì il
## pulsante per aprirne uno solo. Le regole sono del server (server/cofani.js); qui arriva `cof` dentro il messaggio `trial`: { k, p, fine, dentro: { ferro: {oggetti, tael}, lacca: pezzo, giada: pezzo } }.

const COLORI := {"ferro": Color(0.74, 0.79, 0.87), "lacca": Color(1.0, 0.52, 0.40), "giada": Color(0.52, 0.95, 0.70)}

var gioco
var png := 0
var _frase: Label
var _vista: Cofani.Vista
var _colonne: HBoxContainer
var _m := {}
var _in_scena := 0.0                          # finché dura l'apertura la pagina non cambia sotto gli occhi


func _init() -> void:
	add_theme_constant_override("separation", 8)
	_frase = Stile.testo("", 17, Stile.TESTO_2, true)
	add_child(_frase)
	var cornice := PanelContainer.new()
	cornice.theme_type_variation = "Riquadro"
	add_child(cornice)
	_vista = Cofani.Vista.new(Vector2(700, 226))
	cornice.add_child(_vista)
	_colonne = Stile.riga(10)
	add_child(_colonne)
	set_process(false)


func _process(dt: float) -> void:
	_in_scena -= dt
	if _in_scena <= 0.0:
		set_process(false)
		mostra(_m)


func mostra(m: Dictionary) -> void:
	_m = m
	if _in_scena > 0.0:
		return
	_vista.trio.stato(m, not is_visible_in_tree())
	_scrivi()


## La scena prende l'altezza che avanza: con l'interfaccia ingrandita si stringe lei, non i pulsanti.
func _misura() -> void:
	if gioco != null and gioco.hud != null:
		_vista.custom_minimum_size.y = clampf(gioco.hud.radice.size.y - 552.0, 120.0, 264.0)


func _scrivi() -> void:
	_misura()
	var si := Cofani.da_aprire(_m)
	var k: Array = _m.get("k", [])
	if si:
		_frase.text = "«Tre cofani, una mano sola.» Scegline uno: gli altri due si richiudono."
	elif k.is_empty():
		_frase.text = "Ogni Prova finita in tempo ci incolla un sigillo. Lunedì quelli completi si possono aprire: ne sceglierai uno solo."
	else:
		_frase.text = "I tuoi sigilli di questa settimana: %s. Si aprono %s." % ["  ".join(PackedStringArray(k.map(func(v) -> String: return "+%d" % int(v)))), fra_quanto(float(_m.get("fine", 0)))]
	Finestre.svuota(_colonne)
	for id: String in Cofani.ORDINE:
		_colonne.add_child(_colonna(id, si, _m.p if si else k))


## «fra 4 giorni», «domani», «fra 5 ore».
static func fra_quanto(ms: float) -> String:
	var ore := ms / 3600000.0
	if ore >= 47.0:
		return "fra %d giorni" % int(ceilf(ore / 24.0 - 0.02))
	if ore >= 24.0:
		return "domani"
	return "fra %d ore" % int(ceilf(ore)) if ore > 1.0 else "fra poco"


func _colonna(id: String, si: bool, k: Array) -> Control:
	var F: Dictionary = Dati.gioco.COFANI[id]
	var c: Color = COLORI[id]
	var kl := Cofani.vale(id, k)
	var p := PanelContainer.new()
	p.theme_type_variation = "Riquadro"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.x = 1.0
	var v := Stile.colonna(4)
	p.add_child(v)
	v.add_child(Stile.scritta(String(F.nome), 20, c if kl > 0 or not si else Stile.TESTO_3, true))
	var serve := int(F.n)
	var ho := mini(k.size(), serve)
	var tacche := Tacche.new(serve, ho, c, k)
	tacche.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(tacche)
	var D = (_m.get("dentro") if _m.get("dentro") is Dictionary else {}).get(id)
	if si and kl > 0 and D is Dictionary:
		v.add_child(_dentro(id, D))
		var b := Pezzi.sicuro("Apri questo", "", "Proprio questo?", func() -> void: Rete.manda({"t": "trial", "npc": png, "a": "cofano", "p": id}))          # se ne sceglie uno solo: si chiede conferma
		b.size_flags_vertical = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND
		v.add_child(b)
	else:
		var t := Stile.testo(String(F.che), 16, Stile.TESTO_2 if not si else Stile.TESTO_3, true)
		t.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(t)
		var riga := ""
		if si:
			riga = "Servivano %d sigilli" % serve
		elif kl > 0:
			riga = "Completo: vale +%d" % kl
		else:
			riga = "Una Prova in tempo" if serve == 1 else ("Ancora %d Prove in tempo" % (serve - ho) if serve - ho > 1 else "Ancora una Prova in tempo")
		v.add_child(Stile.testo(riga, 16, c if kl > 0 and not si else Stile.TESTO_3, true))
	return p


## Che cosa c'è dentro, con la cosa vera e la sua scheda.
func _dentro(id: String, D: Dictionary) -> Control:
	if id == "ferro":
		var g := HFlowContainer.new()
		g.alignment = FlowContainer.ALIGNMENT_CENTER
		g.add_theme_constant_override("h_separation", 6)
		g.add_theme_constant_override("v_separation", 6)
		for o in D.oggetti:
			g.add_child(Cosa.new({"id": String(o[0]), "n": int(o[1])}, 40.0))
		g.add_child(Cosa.new({"id": "tael", "n": int(D.tael)}, 40.0))
		return g
	var h := Stile.riga(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(Cosa.new(D, 58.0))
	var v := Stile.colonna(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := Stile.testo(Oggetti.nome(D), 17, Oggetti.colore(D))
	v.add_child(n)
	if D.get("an") != null:
		v.add_child(Stile.testo(String(Dati.ITEMS[D.id].name), 15, Stile.TESTO_3))
	else:
		v.add_child(Stile.testo("Livello %d" % int(Dati.ITEMS[D.id].lvl), 15, Stile.TESTO_3))
	return h


## Il server ha detto sì: il cofano scelto si spalanca, qui e accanto a Yun.
func apri(m: Dictionary) -> void:
	var cose := cose_di(m, _m)
	_in_scena = _vista.apri(String(m.q), cose)
	set_process(true)
	_frase.text = String(Dati.gioco.COFANI[m.q].detto)
	for q in _colonne.get_children():
		for b in q.find_children("*", "Button", true, false):
			(b as Button).disabled = true


## Quello che esce da un cofano, come voci del bottino a terra.
static func cose_di(m: Dictionary, prima: Dictionary) -> Array:
	if m.get("s") is Dictionary:
		var s: Dictionary = (m.s as Dictionary).duplicate()
		s["it"] = s.id
		return [s]
	var out: Array = []
	var d = prima.get("dentro")
	if d is Dictionary and (d as Dictionary).get("ferro") is Dictionary:
		for o in d.ferro.oggetti:
			out.append({"it": String(o[0]), "n": int(o[1])})
	return out if not out.is_empty() else [{"it": "essenza_celeste", "n": 1}]


## I sigilli di un cofano: foglietti, pieni col numero della Prova o ancora da guadagnare.
class Tacche:
	extends Control
	var serve := 1
	var ho := 0
	var c := Color.WHITE
	var k: Array = []

	func _init(quanti: int, fatti: int, col: Color, sig: Array) -> void:
		serve = quanti
		ho = fatti
		c = col
		k = sig
		custom_minimum_size = Vector2(30.0 * serve - 4.0, 30.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var f := Stile.titoli()
		for i in serve:
			var r := Rect2(30.0 * i, 2.0, 26.0, 26.0)
			var pieno := i < ho
			var fondo := Color(0.80, 0.68, 0.42) if pieno else Color(0.02, 0.02, 0.04, 0.55)
			Stile.d_riempi(get_canvas_item(), Stile.d_smussi(r, 3.0), fondo.lightened(0.10) if pieno else fondo, fondo)
			Stile.d_linea(get_canvas_item(), Stile.d_smussi(r.grow(-0.5), 3.0), Color(0.55, 0.06, 0.04, 0.95) if pieno else Color(c, 0.35), 1.4 if pieno else 1.0, true)
			if pieno:
				var t := "+%d" % int(k[i])
				var l := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
				draw_string(f, Vector2(r.get_center().x - l * 0.5, r.position.y + 18.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.10, 0.04, 0.02))


## Un oggetto con la sua icona, la quantità e la scheda quando ci si passa sopra.
class Cosa:
	extends Control
	var s := {}

	func _init(voce: Dictionary, lato: float) -> void:
		s = voce
		custom_minimum_size = Vector2(lato, lato)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = "x"
		var v := IconeOggetti.Vista.new(String(s.id), lato)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(v)

	func _draw() -> void:
		if not Oggetti.da_indossare(s) and s.id != "tael":
			return
		if s.id != "tael":
			draw_rect(Rect2(Vector2.ZERO, size).grow(-0.5), Color(Oggetti.colore(s), 0.8), false, 1.5)

	func _ready() -> void:
		var n := int(s.get("n", 1))
		var up := int(s.get("up", 0))
		if n <= 1 and up <= 0:
			return
		var t := "+%d" % up if up > 0 else (str(n) if n < 10000 else "%dk" % int(n / 1000.0))
		var l := Stile.una_riga(t, 15, Color.WHITE)
		l.add_theme_constant_override("outline_size", 5)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
		l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		l.grow_vertical = Control.GROW_DIRECTION_BEGIN
		add_child(l)

	func _make_custom_tooltip(_c: String) -> Object:
		if s.id == "tael":
			return Pezzi.descrizione("%s tael" % Pezzi.migliaia(int(s.n)), Stile.ORO, [], null, 200.0)
		return Oggetti.scheda(s, "", false)
