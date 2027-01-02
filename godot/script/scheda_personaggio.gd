class_name SchedaPersonaggio
extends Finestra
## Il personaggio (C): la figura con quello che indossa, i quattro pezzi dell'equipaggiamento, attributi da far crescere e
## valori di combattimento.

const ATTRIBUTI := ["vit", "str", "dex", "int"]

var gioco
var fin                                       # Finestre
var caselle := {}                             # spazio → Casella
var figura: FiguraViva
var _testa: VBoxContainer
var _nome: Label
var _riga: Label
var _regno: Pezzi.Tondo
var _titolo: Label
var _esperienza: Pezzi.Barra
var _punti: Label
var _attributi := {}                          # stat → [valore, pulsante]
var _valori: GridContainer
var _guardaroba: Button
var _firma := ""
var _firma_figura := ""


func _init() -> void:
	super("personaggio", "Personaggio", "uomo", 700, "personaggio")
	posto = Vector2(0.10, 0.45)


func costruisci() -> void:
	var tutto := Stile.riga(18)
	corpo.add_child(tutto)
	# a sinistra la figura, coi pezzi ai lati
	var sx := Stile.riga(8)
	tutto.add_child(sx)
	var col := Stile.colonna(8)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	sx.add_child(col)
	for spazio in Dati.gioco.EQUIP_SLOTS:
		var sp := String(spazio)
		var b := Stile.colonna(1)
		var c := Casella.new(66)
		c.finestre = fin
		c.spazio = sp
		c.azione = func() -> String: return "Clic destro: togli"
		c.tooltip_text = "%s: trascina qui un pezzo dalla borsa" % String(Dati.gioco.EQUIP_NAMES[spazio])
		c.destro.connect(func(_i: int) -> void: fin.togli(sp))
		b.add_child(c)
		b.add_child(Stile.testo(String(Dati.gioco.EQUIP_NAMES[spazio]), 15, Stile.TESTO_3, true, 1))
		col.add_child(b)
		caselle[sp] = c
	figura = FiguraViva.new(Vector2(270, 366))
	figura.tooltip_text = "Trascina per girare la figura, la rotella avvicina"
	var sotto := Stile.colonna(8)
	sx.add_child(sotto)
	sotto.add_child(figura)
	_guardaroba = Stile.pulsante("Guardaroba", "", func() -> void: fin.guardaroba.inverti())
	_guardaroba.tooltip_text = "L'aspetto di ogni pezzo, le tinte, l'aura: i numeri restano quelli di ciò che indossi"
	sotto.add_child(_guardaroba)
	# a destra chi è e quanto vale
	_testa = Stile.colonna(4)
	_testa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_testa.custom_minimum_size.x = 310
	tutto.add_child(_testa)
	var riga_nome := Stile.riga(10)
	_testa.add_child(riga_nome)
	_nome = Stile.titolo("", 30)
	riga_nome.add_child(_nome)
	riga_nome.add_child(Stile.molla())
	_regno = Pezzi.Tondo.new("", 40.0)
	_regno.mouse_filter = Control.MOUSE_FILTER_STOP
	riga_nome.add_child(_regno)
	_titolo = Stile.una_riga("", 16, Stile.GIADA_CHIARA)
	_testa.add_child(_titolo)
	_riga = Stile.testo("", 16, Stile.TESTO_2)
	_testa.add_child(_riga)
	_esperienza = Pezzi.Barra.new(Pezzi.ESPERIENZA, 21, 15)
	_testa.add_child(_esperienza)
	_testa.add_child(Stile.spazio(4))
	var h := Pezzi.capitolo("Attributi")
	_testa.add_child(h)
	_punti = Stile.una_riga("", 16, Stile.ORO_CHIARO)
	h.add_child(_punti)
	for s in ATTRIBUTI:
		var st := String(s)
		var r := Stile.riga(10)
		r.mouse_filter = Control.MOUSE_FILTER_STOP
		r.custom_minimum_size.y = 32
		r.tooltip_text = String(Dati.gioco.STAT_DESC[s])
		var n := Stile.una_riga(String(Dati.gioco.STAT_NAMES[s]), 17, Stile.TESTO_2)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(n)
		var v := Stile.scritta("0", 21, Stile.TESTO)
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(v)
		var b := Stile.pulsante("+", "Piccolo", func() -> void: Rete.manda({"t": "stat", "s": st}))
		b.custom_minimum_size = Vector2(34, 30)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r.add_child(b)
		_testa.add_child(r)
		_attributi[st] = [v, b]
	_testa.add_child(Stile.spazio(4))
	_testa.add_child(Pezzi.capitolo("In combattimento"))
	_valori = GridContainer.new()
	_valori.columns = 2
	_valori.add_theme_constant_override("h_separation", 26)
	_valori.add_theme_constant_override("v_separation", 2)
	_testa.add_child(_valori)
	aperta.connect(func() -> void:
		_firma = ""
		aggiorna())


func aggiorna() -> void:
	if not visible or gioco == null or gioco.me == null:
		return
	var eq: Dictionary = gioco.inv.get("eq", {})
	for sp in caselle:
		(caselle[sp] as Casella).imposta(eq.get(sp))
	_rifai_figura()
	_guardaroba.text = "Guardaroba" if fin.guardaroba == null or fin.guardaroba.nuove.is_empty() else "Guardaroba  ·  nuovo"
	var io: Dictionary = gioco.io
	var titolo_mio: String = gioco.altolivello.titolo_mio() if gioco.altolivello != null else ""
	var firma := JSON.stringify([io.get("st"), io.get("sp"), io.get("atk"), io.get("matk"), io.get("def"), io.get("crit"), io.get("ev"), io.get("lvl"), io.get("exp"), io.get("mhp"), io.get("haste"), io.get("dmgPct"), io.get("spd"), io.get("via"), titolo_mio])
	if firma == _firma:
		return
	_firma = firma
	var cls: Dictionary = Dati.CLASSES.get(gioco.classe, {})
	_nome.text = String(gioco.me.nome)
	_titolo.text = titolo_mio
	_titolo.visible = titolo_mio != ""
	var via: Dictionary = Dati.VIE.get(String(io.get("via")), {}) if io.get("via") != null else {}
	_riga.text = "%s, livello %d%s" % [cls.get("name", ""), int(io.get("lvl", 1)), "\n" + String(via.name) if not via.is_empty() else ""]
	_regno.id = String(gioco.regno)
	_regno.colore = Stile.regno(gioco.regno)
	_regno.tooltip_text = String(Dati.KINGDOMS.get(gioco.regno, {}).get("name", ""))
	_regno.queue_redraw()
	var serve := maxi(1, int(io.get("need", 1)))
	_esperienza.metti(float(io.get("exp", 0)) / serve, "Esperienza  %s / %s" % [Pezzi.migliaia(int(io.get("exp", 0))), Pezzi.migliaia(serve)], true)
	var liberi := int(io.get("sp", 0))
	_punti.text = ("%d punti da dare" % liberi if liberi > 1 else "1 punto da dare") if liberi > 0 else ""
	var st: Dictionary = io.get("st", {})
	var primo := String(cls.get("primary", ""))
	for s in _attributi:
		(_attributi[s][0] as Label).text = str(int(st.get(s, 0)))
		(_attributi[s][0] as Label).add_theme_color_override("font_color", Stile.ORO_CHIARO if s == primo else Stile.TESTO)
		(_attributi[s][1] as Button).visible = liberi > 0
	Finestre.svuota(_valori)
	for r in [["Vita", Pezzi.migliaia(int(io.get("mhp", 0)))], ["Critico", _cento(io.get("crit", 0))], ["Attacco", str(int(io.get("atk", 0)))], ["Rapidità", _cento(io.get("haste", 0))],
			["Att. magico", str(int(io.get("matk", 0)))], ["Danni", "+" + _cento(io.get("dmgPct", 0))], ["Difesa", str(int(io.get("def", 0)))], ["Evasione", _cento(io.get("ev", 0))],
			["Velocità", String.num(float(io.get("spd", 0)), 1).replace(".", ",") + " m/s"]]:
		var d := Pezzi.dato(r[0], r[1], Stile.TESTO, 16)
		d.custom_minimum_size.x = 142
		_valori.add_child(d)


static func _cento(v) -> String:
	return String.num(float(v), 1).trim_suffix(".0").replace(".", ",") + "%"


## La figura si rifà solo quando cambia quello che si indossa (o il volto).
func _rifai_figura() -> void:
	var info: Dictionary = (gioco.me.info as Dictionary).duplicate(true)
	for k in ["au", "id", "x", "z", "r", "mt", "ml"]:
		info.erase(k)
	var eq: Dictionary = gioco.inv.get("eq", {})
	for c in [["weapon", "w"], ["body", "b"], ["head", "h"], ["feet", "f"]]:
		var s = eq.get(c[0])
		info[c[1]] = s.id if s is Dictionary else null
		if c[1] in ["w", "b", "h"]:
			info[c[1] + "u"] = int(s.get("up", 0)) if s is Dictionary else 0
			info[c[1] + "r"] = int(s.get("r", 0)) if s is Dictionary else 0
	var firma := JSON.stringify([info.get("w"), info.get("b"), info.get("h"), info.get("f"), info.get("wu"), info.get("wr"), info.get("bu"), info.get("br"), info.get("hu"), info.get("hr"), info.get("asp"), info.get("sx"), info.get("gr"), info.get("tn")])
	if firma == _firma_figura:
		return
	_firma_figura = firma
	figura.colore = Stile.regno(gioco.regno)
	figura.metti(Entita.figura_giocatore(info, false), 3.35, 1.40, 2.02)          # il posto per corna, tamburi e lune sopra la testa
