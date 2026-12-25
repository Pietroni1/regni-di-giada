class_name LibroImprese
extends Finestra
## Le imprese (tasto J), in tre pagine: i boss del mondo (dove sono, fra quanto si destano, che cosa lasciano), le imprese da
## compiere, i titoli da portare sopra il nome.

## L'emblema e il colore di ogni boss del mondo.
const VOLTI := {"colosso_ardente": ["brace", Color(1.0, 0.46, 0.20)], "madre_canne": ["tigre", Color(0.34, 0.86, 0.50)], "re_miraggio": ["tiranno", Color(0.98, 0.66, 0.30)],
		"colui_che_sedeva": ["eco", Color(0.66, 0.52, 0.98)], "dormiente_lago": ["giardino", Color(0.44, 0.82, 0.98)]}

var gioco
var alto                               # AltoLivello
var pagina := 0
var _voci: HBoxContainer
var _pagine: Array[Control] = []
var _conti: Array = []                 # [Label, id del boss]: i secondi che corrono
var _firma := ""
var _t := 0.0


func _init() -> void:
	super("imprese", "Imprese", "coppa", 860, "imprese")
	posto = Vector2(0.5, 0.35)


func costruisci() -> void:
	_voci = Stile.segmenti(["Boss del mondo", "Imprese", "Titoli"], 0, func(i: int) -> void:
		pagina = i
		_mostra())
	corpo.add_child(_voci)
	for i in range(3):
		var v := Stile.colonna(8)
		v.visible = i == 0
		corpo.add_child(v)
		_pagine.append(v)
	aperta.connect(func() -> void:
		Rete.manda({"t": "alto", "a": "imprese"})
		_firma = ""
		riempi())


func _mostra() -> void:
	for i in range(3):
		_pagine[i].visible = i == pagina
	scorri.scroll_vertical = 0


func riempi() -> void:
	if not visible:
		return
	var m: Dictionary = alto.ultime_imprese
	var vivi: Array = []
	for b in alto.boss_mondo:
		vivi.append("%s%d%d" % [b.id, int(b.vivo), int(b.hp)])
	var firma := JSON.stringify(m) + str(vivi)
	if firma == _firma:
		return
	_firma = firma
	var fatte: int = (m.get("l", []) as Array).filter(func(v) -> bool: return int(v.fatto) == 1).size()
	var svegli: int = alto.boss_mondo.filter(func(b) -> bool: return int(b.vivo) == 1).size()
	var miei: int = (m.get("titoli", []) as Array).size()
	(_voci.get_child(0) as Button).text = "Boss del mondo" + ("  ·  %d desto" % svegli if svegli == 1 else ("  ·  %d desti" % svegli if svegli > 1 else ""))
	(_voci.get_child(1) as Button).text = "Imprese  ·  %d di %d" % [fatte, (m.get("l", []) as Array).size()]
	(_voci.get_child(2) as Button).text = "Titoli" + ("  ·  %d" % miei if miei > 0 else "")
	_boss(m)
	_imprese(m)
	_titoli(m)


func _process(dt: float) -> void:
	_t -= dt
	if not visible or _t > 0.0:
		return
	_t = 0.5
	var ora := {}
	for b in alto.segni_boss():
		ora[b.id] = b
	for c in _conti:
		if is_instance_valid(c[0]) and ora.has(c[1]):
			(c[0] as Label).text = _quando(ora[c[1]].tra)


func _quando(ms: float) -> String:
	var t := AltoLivello.fra(ms)
	return t.left(1).to_upper() + t.substr(1)


# ------------------------------------------------------------------ i boss del mondo
func _boss(m: Dictionary) -> void:
	var v := _pagine[0]
	Finestre.svuota(v)
	_conti.clear()
	for b in alto.segni_boss():
		v.add_child(_un_boss(b, int(m.get("boss", {}).get(b.id, 0))))
	if alto.boss_mondo.is_empty():
		v.add_child(Stile.testo("Nessuna notizia dei grandi, per ora.", 17, Stile.TESTO_3, true))


func _un_boss(b: Dictionary, volte: int) -> Control:
	var d: Dictionary = Dati.gioco.BOSS_MONDO.get(b.id, {})
	var volto: Array = VOLTI.get(b.id, ["tiranno", Stile.ORO])
	var p := PanelContainer.new()
	var st := Stile.Riquadro.new(9.0)
	st.accento = Color(AltoLivello.ROSSO if b.vivo else volto[1], 0.30 if b.vivo else 0.12)
	if b.vivo:
		st.filo = Color(AltoLivello.ROSSO, 0.7)
	p.add_theme_stylebox_override("panel", st)
	var h := Stile.riga(14)
	p.add_child(h)
	h.add_child(Pezzi.Tondo.new(volto[0], 66.0, volto[1]))
	var v := Stile.colonna(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	v.add_child(Stile.scritta(String(b.n), 22, Stile.ORO_CHIARO))
	var zona := String(d.get("zona", "")).get_slice(" (", 0)
	var terra := Mappe.mappa_a(b.p.x, b.p.y)
	var mio := int(gioco.io.get("lvl", 1))
	v.add_child(Pezzi.puntini([["Livello %d" % int(b.liv), Stile.BRACE if mio < int(b.liv) - 6 else Stile.TESTO],
			[zona + (", " + String(Mappe.definizioni()[terra].nome) if terra != "" else ""), Stile.TESTO_2],
			["" if volte == 0 else ("abbattuto una volta" if volte == 1 else "abbattuto %d volte" % volte), Missioni.VERDE]]))
	v.add_child(Stile.testo_breve(String(d.get("desc", "")), 15, Stile.TESTO_3, 2, -1))
	# che cosa lascia: i pezzi che ha solo lui e il trofeo
	var bottino := Stile.colonna(3)
	bottino.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(bottino)
	var pezzi := Stile.riga(4)
	bottino.add_child(pezzi)
	for id in (d.get("pezzi", []) as Array) + [d.get("trofeo", "")]:
		if Dati.ITEMS.has(String(id)):
			var q := Cosa.new({"id": String(id), "r": 3} if Dati.ITEMS[String(id)].get("type", "") in Oggetti.DA_INDOSSARE else {"id": String(id)}, 40.0)
			pezzi.add_child(q)
	var fine := Stile.colonna(5)
	fine.custom_minimum_size.x = 112
	fine.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(fine)
	if b.vivo:
		fine.add_child(Stile.testo("È desto: %d%%" % int(b.hp), 17, Color(1.0, 0.62, 0.52), true, 1))
	else:
		var l := Stile.testo(_quando(b.tra), 16, Stile.TESTO, true, 1)
		_conti.append([l, b.id])
		fine.add_child(l)
	var dove: Vector2 = b.p
	fine.add_child(Stile.pulsante("Sulla mappa", "Piccolo", func() -> void: gioco.mappa.mostra(dove)))
	return p


## L'icona di un oggetto con la sua scheda al passaggio del mouse.
class Cosa:
	extends IconeOggetti.Vista
	var oggetto := {}

	func _init(s: Dictionary, lato: float) -> void:
		super(String(s.id), lato, Oggetti.rarita(s))
		oggetto = s
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_STOP
		tooltip_text = String(s.id)

	func _make_custom_tooltip(_t: String) -> Object:
		return Oggetti.scheda(oggetto, "", false)


# ------------------------------------------------------------------ le imprese
func _imprese(m: Dictionary) -> void:
	var v := _pagine[1]
	Finestre.svuota(v)
	var g := GridContainer.new()
	g.columns = 2
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 8)
	v.add_child(g)
	for i in m.get("l", []):
		g.add_child(_una_impresa(i))


func _una_impresa(i: Dictionary) -> Control:
	var fatta := int(i.fatto) == 1
	var p := PanelContainer.new()
	var st := Stile.Riquadro.new(10.0)
	if fatta:
		st.accento = Color(Stile.ORO, 0.20)
		st.filo = Color(Stile.ORO, 0.45)
	p.add_theme_stylebox_override("panel", st)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var h := Stile.riga(12)
	p.add_child(h)
	var t := Pezzi.Tondo.new("coppa", 46.0, Stile.ORO)
	t.spento = not fatta
	h.add_child(t)
	var v := Stile.colonna(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var r := Stile.riga(8)
	v.add_child(r)
	var n := Stile.scritta(String(i.n), 19, Stile.ORO_CHIARO if fatta else Stile.TESTO)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(n)
	if fatta:
		r.add_child(Stile.una_riga("compiuta", 15, Missioni.VERDE))
	elif int(i.max) > 1:
		r.add_child(Stile.una_riga("%d di %d" % [int(i.v), int(i.max)], 15, Stile.TESTO_2))
	v.add_child(Stile.testo_breve(String(i.desc), 15, Stile.TESTO_2, 2, -1))
	if String(i.get("ti", "")) != "":
		var riga := Stile.riga(6)
		v.add_child(riga)
		riga.add_child(Stile.una_riga("Titolo:", 15, Stile.TESTO_3))
		riga.add_child(Stile.una_riga(nome_titolo(String(i.ti)), 15, colore_titolo(String(i.ti)) if fatta else colore_titolo(String(i.ti)).lerp(Stile.TESTO_3, 0.35)))
	return p


# ------------------------------------------------------------------ i titoli
static func nome_titolo(id: String) -> String:
	return String(Dati.gioco.get("TITOLI", {}).get(id, {}).get("nome", id))


static func colore_titolo(id: String) -> Color:
	return Color.html(String(Dati.gioco.get("TITOLI", {}).get(id, {}).get("colore", "#ffffff"))).lerp(Color.WHITE, 0.18)


func _titoli(m: Dictionary) -> void:
	var v := _pagine[2]
	Finestre.svuota(v)
	var miei: Array = m.get("titoli", [])
	var scelto := String(m.get("tit", ""))
	# come ti vedono gli altri
	var p := PanelContainer.new()
	p.theme_type_variation = "Riquadro"
	v.add_child(p)
	var q := Stile.colonna(0)
	p.add_child(q)
	if scelto != "":
		q.add_child(Stile.testo(nome_titolo(scelto), 17, colore_titolo(scelto), true))
	q.add_child(Stile.titolo(String(gioco.me.nome) if gioco.me != null else "", 26, true))
	q.add_child(Stile.testo("Così ti vedono gli altri." if scelto != "" else "Nessun titolo sopra il nome.", 15, Stile.TESTO_3, true))
	var g := GridContainer.new()
	g.columns = 3
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 8)
	v.add_child(g)
	g.add_child(_un_titolo("", scelto == "", true))
	for id in miei:
		g.add_child(_un_titolo(String(id), scelto == String(id), true))
	for id: String in Dati.gioco.get("TITOLI", {}):
		if not miei.has(id):
			g.add_child(_un_titolo(id, false, false))


func _un_titolo(id: String, scelto: bool, mio: bool) -> Control:
	var c := Stile.Carta.new(62.0, colore_titolo(id) if id != "" else Stile.LUNA, not mio)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size.x = 268
	c.button_pressed = scelto
	c.disabled = not mio
	if mio:
		c.pressed.connect(func() -> void: Rete.manda({"t": "alto", "a": "titolo", "id": id}))
	else:
		c.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var t := Stile.colonna(-1)
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.dentro.add_child(t)
	t.add_child(Stile.testo("Nessuno" if id == "" else nome_titolo(id), 17, Stile.TESTO if id == "" else (colore_titolo(id) if mio else colore_titolo(id).lerp(Stile.TESTO_3, 0.45)), false, 1))
	var sotto := "Solo il nome" if id == "" else ("Tuo" if not scelto else "Sopra il tuo nome")
	if not mio:
		sotto = "Dall'Araldo dell'Arena"
		if Dati.gioco.TITOLI[id].get("settimana", false):
			sotto = "A chi vince la stagione dell'Arena"
		for i: Dictionary in Dati.gioco.get("IMPRESE", []):
			if String(i.get("titolo", "")) == id:
				sotto = String(i.nome)
	t.add_child(Stile.testo(sotto, 15, Missioni.VERDE if scelto and id != "" else Stile.TESTO_3, false, 1))
	return c
