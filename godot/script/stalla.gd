class_name Stalla
extends Finestra
## La scuderia: il destriero come è adesso (o il puledro che si può comprare), quanto manca al prossimo livello, che cosa
## indosserà crescendo e le sue quattro tecniche.

var gioco
var png := 0
var _figura: FiguraViva
var _nome: Label
var _sotto: Label
var _esperienza: Pezzi.Barra
var _testo: Label
var _tappe: HBoxContainer
var _tecniche: VBoxContainer
var _compra: Button
var _addestra: Button
var _prezzo: Pezzi.Tael
var _firma := ""
var _mostrato := -1


func _init() -> void:
	super("scuderia", "Scuderia", "cavallo", 720)
	posto = Vector2(0.5, 0.35)


func costruisci() -> void:
	var h := Stile.riga(16)
	corpo.add_child(h)
	_figura = FiguraViva.new(Vector2(340, 340))
	_figura.giro = 0.95
	_figura.giro_base = 0.95
	_figura.tooltip_text = "Trascina per girare il destriero, la rotella avvicina"
	h.add_child(_figura)
	var v := Stile.colonna(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	_nome = Stile.titolo("", 28)
	v.add_child(_nome)
	_sotto = Stile.testo("", 17, Stile.TESTO_2)
	v.add_child(_sotto)
	_esperienza = Pezzi.Barra.new(Pezzi.ESPERIENZA, 21, 15)
	v.add_child(_esperienza)
	_tappe = Stile.riga(6)
	v.add_child(_tappe)
	_testo = Stile.testo("", 16, Stile.TESTO_2)
	v.add_child(_testo)
	v.add_child(Pezzi.capitolo("In sella"))
	_tecniche = Stile.colonna(5)
	v.add_child(_tecniche)
	_prezzo = Pezzi.Tael.new(0, 20, true)
	piede.add_child(_prezzo)
	piede.add_child(Stile.molla())
	piede.add_child(Stile.pulsante("Impara il mestiere", "Piccolo", func() -> void: gioco.raccolta.finestra.di("conciatore")))
	_compra = Stile.pulsante("Compra il puledro", "Grande", func() -> void: Rete.manda({"t": "stable", "npc": png, "a": "buy"}))
	_addestra = Stile.pulsante("Addestra", "", func() -> void: Rete.manda({"t": "stable", "npc": png, "a": "train"}), "ui_conferma")
	piede.add_child(_compra)
	piede.add_child(_addestra)


func mostra(m: Dictionary) -> void:
	png = int(m.npc)
	_firma = ""
	apri()
	aggiorna()


func aggiorna() -> void:
	if not visible or gioco == null or gioco.io.is_empty():
		return
	var H: Dictionary = Dati.gioco.HORSE
	var c = gioco.io.get("horse")
	var tael := int(gioco.io.get("tael", 0))
	var firma := JSON.stringify([c, tael, gioco.io.get("lvl")])
	if firma == _firma:
		return
	_firma = firma
	var ho := c is Dictionary
	var lv := int(c.lvl) if ho else 1
	var passo := Destrieri.passo_di(lv)
	if _mostrato != passo:
		_mostrato = passo
		_figura.colore = Stile.classe(gioco.classe)
		var d := Destrieri.crea(gioco.classe, lv, Dati.stoffa_regno(gioco.regno))
		if d != null:
			_figura.metti(d, 3.15, 1.25, 1.85)
	_nome.text = String(Destrieri.NOMI_PASSI[passo - 1]) if ho else "Un puledro per te"
	_compra.visible = not ho
	_addestra.visible = ho and lv < int(H.maxLevel)
	_prezzo.visible = not ho or lv < int(H.maxLevel)
	_esperienza.visible = ho
	if not ho:
		var liv := int(gioco.io.get("lvl", 1))
		_sotto.text = "Dal livello %d. Corre più di te, cresce combattendo al tuo fianco e ha le sue tecniche." % int(H.minLevel)
		_testo.text = ""
		_prezzo.metti(int(H.price), tael >= int(H.price))
		_compra.disabled = liv < int(H.minLevel) or tael < int(H.price)
	else:
		_sotto.text = "Livello %d" % lv
		if lv < int(H.maxLevel):
			_esperienza.metti(float(c.exp) / maxf(1.0, float(c.need)), "%s / %s" % [Pezzi.migliaia(int(c.exp)), Pezzi.migliaia(int(c.need))], true)
			var costo := int(H.trainCost[lv])
			_addestra.text = "Addestra: +%d%%" % int(H.trainPct)
			_addestra.disabled = tael < costo
			_prezzo.metti(costo, tael >= costo)
		else:
			_esperienza.metti(1.0, "Al livello massimo", true)
		_testo.text = "Premi %s per salire o scendere." % Tasti.nome("cavalcatura")
	_testo.visible = _testo.text != ""
	# le quattro tappe della bardatura
	Finestre.svuota(_tappe)
	for i in range(Destrieri.PASSI.size()):
		var da := int(Destrieri.PASSI[i])
		var fatta := ho and lv >= da
		var p := PanelContainer.new()
		var t := Stile.Targa.new(9, 3)
		t.smusso = 5.0
		t.riflesso = 0.0
		t.filo = Color(Stile.ORO, 0.85) if fatta else Color(0.5, 0.58, 0.85, 0.30)
		if fatta:
			t.alto = Color(0.10, 0.34, 0.33)
			t.basso = Color(0.04, 0.17, 0.20)
		p.add_theme_stylebox_override("panel", t)
		p.tooltip_text = "Dal livello %d: %s, con una bardatura nuova%s" % [da, String(Destrieri.NOMI_PASSI[i]).to_lower(), " e la sua luce" if i == 3 else ""]
		p.add_child(Stile.una_riga("Liv. %d" % da, 15, Stile.ORO_CHIARO if fatta else Stile.TESTO_3))
		_tappe.add_child(p)
	# le tecniche a cavallo
	Finestre.svuota(_tecniche)
	for sid in Dati.gioco.MOUNT_SKILLS.get(gioco.classe, []):
		_tecniche.add_child(Tecnica.new(String(sid), lv if ho else 0, gioco))


class Tecnica:
	extends HBoxContainer
	var id := ""
	var liv := 0
	var gioco

	func _init(i: String, l: int, g) -> void:
		id = i
		liv = l
		gioco = g
		add_theme_constant_override("separation", 10)
		mouse_filter = Control.MOUSE_FILTER_STOP
		var sk: Dictionary = Dati.SKILLS[id]
		var si := liv >= int(sk.hlvl)
		var ic := Icone.Vista.new(id, 38.0)
		ic.spento = not si
		add_child(ic)
		var n := Stile.scritta(String(sk.name), 18, Stile.TESTO if si else Stile.TESTO_3)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(n)
		var d := Stile.una_riga("ricarica %d s" % int(sk.cd) if si else "livello %d" % int(sk.hlvl), 15, Stile.TESTO_2 if si else Stile.TESTO_3)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(d)

	func _get_tooltip(_p: Vector2) -> String:
		return " "

	func _make_custom_tooltip(_t: String) -> Object:
		return LibroTecniche.scheda(id, liv, gioco)
