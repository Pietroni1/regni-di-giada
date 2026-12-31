class_name FinestraMestieri
extends Finestra
## I mestieri ({mestieri}): impararne fino a due, e lavorare. A sinistra le ricette, dal primo rango all'ultimo; a destra la cosa vera che gira sul suo palco, i materiali che servono e quelli che si
## hanno. Lo stato lo tiene raccolta.gd; qui si disegna e si chiede.

## Che cosa si vede accanto al nome di ogni mestiere.
const FACCE := {"erborista": "erba_brace", "battiferro": "lamina_tempra", "intagliatore": "gemma_giada_1", "conciatore": "cuoio_grezzo"}
const NOMI_VESTI := {"body": "Armatura", "head": "Copricapo", "feet": "Calzari"}

var raccolta: Raccolta
var gioco
var _schede: HBoxContainer
var _dentro: VBoxContainer
var _quale := ""                                 # il mestiere che si guarda; "" = impararne uno
var _ricetta := ""
var _scelta := ""
var _palco: Palco
var _sul_palco := ""
var _firma := ""
var _lontano: Label


func _init() -> void:
	super("mestieri", "Mestieri", "incudine", 880, "mestieri")
	posto = Vector2(0.5, 0.36)


func costruisci() -> void:
	_schede = Stile.riga(8)
	corpo.add_child(_schede)
	_dentro = Stile.colonna(10)
	corpo.add_child(_dentro)
	_palco = Palco.new(Vector2(330, 196))          # quanto è alto lo decide lo schermo (`aggiorna`): con l'interfaccia grande si stringe lui, non i pulsanti
	aperta.connect(func() -> void:
		_firma = ""
		_sul_palco = ""
		Rete.manda({"t": "mest", "a": "info"})
		aggiorna())
	tree_exiting.connect(func() -> void: if is_instance_valid(_palco) and not _palco.is_inside_tree(): _palco.free())


## Aprirla su un mestiere: se non lo si sa fare, dove si impara.
func di(k: String) -> void:
	_quale = k if raccolta.rango(k) > 0 else ""
	_ricetta = ""
	_firma = ""
	if not visible:
		apri()
	davanti()
	aggiorna()


func scegli(id: String, x := "") -> void:
	_ricetta = id
	_scelta = x
	_firma = ""
	aggiorna()


func _miei() -> Array:
	return (raccolta.stato.io as Dictionary).keys()


func _process(_dt: float) -> void:
	if visible and _lontano != null and is_instance_valid(_lontano) and _quale != "" and Engine.get_process_frames() % 20 == 0:
		if _lontano.visible == raccolta.maestro_vicino(_quale):
			_firma = ""
			aggiorna()


func aggiorna() -> void:
	if not visible or raccolta == null:
		return
	var miei := _miei()
	if _quale != "" and not _quale in miei:
		_quale = ""
	if _quale == "" and miei.size() >= int(Dati.gioco.MESTIERI.quanti):
		_quale = String(miei[0])
	if _quale == "" and _ricetta != "" and not miei.is_empty():
		_quale = String(Dati.gioco.MESTIERI.ricette[_ricetta].m)
	var firma := JSON.stringify([raccolta.stato.io, _quale, _ricetta, _scelta, gioco.inv.get("inv", []), gioco.io.get("tael"), gioco.io.get("lvl"), _quale != "" and raccolta.maestro_vicino(_quale)])
	if firma == _firma:
		return
	_firma = firma
	# le schede: i propri, e «Imparane uno»
	Finestre.svuota(_schede)
	for k: String in miei:
		_schede.add_child(_scheda(k, String(Dati.gioco.MESTIERI.mestieri[k].nome)))
	if miei.size() < int(Dati.gioco.MESTIERI.quanti):
		_schede.add_child(_scheda("", "Imparane uno" if miei.is_empty() else "Imparane un altro"))
	if _palco.get_parent() != null:
		_palco.get_parent().remove_child(_palco)
	_palco.custom_minimum_size.y = clampf(get_viewport_rect().size.y - 560.0, 112.0, 196.0)
	Finestre.svuota(_dentro)
	Finestre.svuota(piede)
	_lontano = null
	if _quale == "":
		_riempi_imparare()
	else:
		_riempi_mestiere()
	piede.visible = piede.get_child_count() > 0
	_sistema.call_deferred()


func _scheda(k: String, nome: String) -> Control:
	var b := Stile.Carta.new(46.0, Stile.ORO)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.button_pressed = k == _quale
	if k != "":
		b.dentro.add_child(IconeOggetti.Vista.new(String(FACCE[k]), 34.0))
	var l := Stile.scritta(nome, 19, Stile.ORO_CHIARO if k == _quale else Stile.TESTO_2)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.dentro.add_child(l)
	if k != "":
		b.dentro.add_child(Stile.molla())
		var r := Stile.una_riga(String(Dati.gioco.MESTIERI.ranghi[raccolta.rango(k) - 1][0]), 16, Stile.TESTO_3)
		r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.dentro.add_child(r)
	b.pressed.connect(func() -> void:
		_quale = k
		_ricetta = ""
		aggiorna())
	Stile.sonoro(b)
	return b


# ------------------------------------------------------------------ imparare
func _riempi_imparare() -> void:
	_dentro.add_child(Stile.testo("Due mestieri a testa. Si impara da chi lo fa già, nei villaggi; poi si raccoglie nel mondo e si lavora accanto al maestro. Quello che fai lo puoi usare, regalare o mettere al mercato.", 17, Stile.TESTO_2))
	var g := GridContainer.new()
	g.columns = 2
	for k in ["h_separation", "v_separation"]:
		g.add_theme_constant_override(k, 10)
	_dentro.add_child(g)
	for k: String in Dati.gioco.MESTIERI.mestieri:
		var d: Dictionary = Dati.gioco.MESTIERI.mestieri[k]
		var chi: Dictionary = Dati.gioco.NPC_ROLES[String(d.maestro)]
		var p := PanelContainer.new()
		p.theme_type_variation = "Riquadro"
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(p)
		var h := Stile.riga(12)
		p.add_child(h)
		var ico := IconeOggetti.Vista.new(String(FACCE[k]), 62.0)
		ico.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(ico)
		var v := Stile.colonna(4)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(v)
		v.add_child(Stile.scritta(String(d.nome), 22, Stile.ORO_CHIARO))
		v.add_child(Stile.testo(String(d.breve), 16, Stile.TESTO))
		v.add_child(Stile.testo(String(d.detto), 15, Stile.TESTO_3))
		var r := Stile.riga(8)
		v.add_child(r)
		if raccolta.rango(k) > 0:
			r.add_child(Stile.una_riga("Lo sai già fare", 16, Missioni.VERDE))
			continue
		if not raccolta.maestro_vicino(k):
			r.add_child(Stile.una_riga("Lo insegna %s, %s" % [chi.name, String(chi.title).to_lower()], 16, Stile.TESTO_2))
			continue
		var t := Pezzi.Tael.new(0, 17)
		t.metti(int(Dati.gioco.MESTIERI.impara), int(gioco.io.get("tael", 0)) >= int(Dati.gioco.MESTIERI.impara))
		r.add_child(t)
		r.add_child(Stile.molla())
		var b := Stile.pulsante("Impara", "", func() -> void: Rete.manda({"t": "mest", "a": "impara", "k": k}))
		b.disabled = int(gioco.io.get("tael", 0)) < int(Dati.gioco.MESTIERI.impara) or int(gioco.io.get("lvl", 1)) < int(Dati.gioco.MESTIERI.liv)
		if int(gioco.io.get("lvl", 1)) < int(Dati.gioco.MESTIERI.liv):
			b.text = "Dal livello %d" % int(Dati.gioco.MESTIERI.liv)
		r.add_child(b)


# ------------------------------------------------------------------ un mestiere
func _riempi_mestiere() -> void:
	var R: Array = Dati.gioco.MESTIERI.ranghi
	var punti := int(raccolta.stato.io[_quale])
	var mio := raccolta.rango(_quale)
	var barra := Pezzi.Barra.new()
	barra.colore = Color(0.80, 0.56, 0.26)
	barra.custom_minimum_size = Vector2(0, 19)
	if mio < R.size():
		var da := float(R[mio - 1][1])
		barra.valore = clampf((punti - da) / (float(R[mio][1]) - da), 0.0, 1.0)
		barra.testo = "%s  ·  %d / %d per diventare %s" % [R[mio - 1][0], punti, int(R[mio][1]), R[mio][0]]
	else:
		barra.valore = 1.0
		barra.testo = String(R[mio - 1][0])
	_dentro.add_child(barra)
	var h := Stile.riga(14)
	_dentro.add_child(h)
	# le ricette, dal primo rango
	var sin_ := Stile.colonna(4)
	sin_.custom_minimum_size.x = 400
	h.add_child(sin_)
	var tutte: Dictionary = Dati.gioco.MESTIERI.ricette
	var mie := tutte.keys().filter(func(id: String) -> bool: return String(tutte[id].m) == _quale)
	mie.sort_custom(func(a: String, b: String) -> bool: return int(tutte[a].r) < int(tutte[b].r))
	if _ricetta == "" or String(tutte[_ricetta].m) != _quale:
		_ricetta = String(mie[0])
		_scelta = ""
	var fino := 0
	for id: String in mie:
		if int(tutte[id].r) != fino:
			fino = int(tutte[id].r)
			sin_.add_child(Pezzi.capitolo(String(R[fino - 1][0]), Stile.ORO if fino <= mio else Stile.TESTO_3, 16))
		sin_.add_child(_voce(id, fino <= mio))
	var des := Stile.colonna(8)
	des.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(des)
	sin_.add_child(Stile.testo(_dove_si_trova(), 15, Stile.TESTO_3))
	piede.add_child(Pezzi.sicuro("Dimentica", "Piccolo", "Perdi tutto: sicuro?", func() -> void: Rete.manda({"t": "mest", "a": "dimentica", "k": _quale})))
	piede.add_child(Stile.molla())
	_riempi_ricetta(des, mio)


func _dove_si_trova() -> String:
	var ho := raccolta.rango(_quale)
	if _quale == "conciatore":
		return "Il cuoio lo lasciano le bestie che abbatti: lupi, cinghiali, orsi, tigri, scimmie, serpi."
	var nomi: Array = Dati.gioco.MESTIERI.nodi[String(Dati.gioco.MESTIERI.mestieri[_quale].raccoglie)]
	return "Fuori dalle mura: %s." % ", ".join(PackedStringArray(nomi.slice(0, mini(ho, 3)).map(func(v: Array) -> String: return String(v[0]))))


## Come si chiama una ricetta.
static func nome_di(id: String) -> String:
	var R: Dictionary = Dati.gioco.MESTIERI.ricette[id]
	if R.get("misura") != null:
		return ("Arma" if String(R.misura) == "arma" else "Veste") + (" su misura" if int(R.fino) < 40 else (" di stella" if String(R.misura) == "arma" else " di scaglie"))
	if R.get("scelta") != null:
		return {"gemma": ["Gemma grezza", "Gemma lucida", "Gemma perfetta"][int(R.get("grado", 0))], "tinta": "Tinta per l'armatura", "gualdrappa": "Gualdrappa"}[String(R.scelta)]
	return String(Dati.ITEMS[String(R.da[0])].name)


static func scelte(id: String) -> Array:
	var R: Dictionary = Dati.gioco.MESTIERI.ricette[id]
	return Dati.gioco.MESTIERI.scelte[String(R.scelta)] if R.get("scelta") != null else []


## Quello che ne esce, da mostrare: per un pezzo su misura, il più alto che si può fare.
func esce(id: String, x: String) -> Dictionary:
	var R: Dictionary = Dati.gioco.MESTIERI.ricette[id]
	if R.get("misura") != null:
		var tetto := mini(int(R.fino), int(gioco.io.get("lvl", 1))) + 1
		var meglio := ""
		for k: String in Dati.ITEMS:
			var it: Dictionary = Dati.ITEMS[k]
			if it.get("unico", false) or it.get("boss", false) or int(it.get("lvl", 0)) > tetto or (String(it.get("type", "")) != "weapon" if String(R.misura) == "arma" else String(it.get("type", "")) != x):
				continue
			if String(R.misura) == "arma" and String(it.get("wt", "")) != x:
				continue
			if meglio == "" or int(it.lvl) > int(Dati.ITEMS[meglio].lvl):
				meglio = k
		return {"id": meglio, "r": 3} if meglio != "" else {}
	if R.get("scelta") != null:
		return {"id": "gemma_%s_%d" % [x, int(R.grado)] if String(R.scelta) == "gemma" else "%s_%s" % [R.scelta, x], "n": 1}
	return {"id": String(R.da[0]), "n": int(R.da[1])}


func _voce(id: String, so: bool) -> Control:
	var x: Array = scelte(id)
	var s := esce(id, String(x[0]) if not x.is_empty() else "")
	var b := Stile.Carta.new(38.0, Stile.ORO)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.button_pressed = id == _ricetta
	if not s.is_empty():
		var ico := IconeOggetti.Vista.new(String(s.id), 28.0)
		ico.modulate.a = 1.0 if so else 0.4
		b.dentro.add_child(ico)
	var l := Stile.scritta(nome_di(id), 17, Stile.ORO_CHIARO if id == _ricetta else (Stile.TESTO if so else Stile.TESTO_3))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.dentro.add_child(l)
	var n := quante(id)
	if so and n > 0:
		b.dentro.add_child(Stile.molla())
		var q := Stile.una_riga("ne vengono %d" % n if n > 1 else "ne viene uno", 15, Missioni.VERDE)
		q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.dentro.add_child(q)
	b.pressed.connect(func() -> void:
		_ricetta = id
		_scelta = ""
		aggiorna())
	Stile.sonoro(b)
	return b


func ne_ho(id: String) -> int:
	var n := 0
	for s in gioco.inv.get("inv", []):
		if s is Dictionary and String(s.id) == id:
			n += int(s.get("n", 1))
	return n


static func _cento(v) -> String:
	return String.num(float(v), 1).trim_suffix(".0").replace(".", ",")


## Quante volte si può fare con quello che si ha.
func quante(id: String) -> int:
	var R: Dictionary = Dati.gioco.MESTIERI.ricette[id]
	var n := 999
	for i: Array in R.ing:
		n = mini(n, int(floorf(ne_ho(String(i[0])) / float(i[1]))))
	return mini(n, 1) if R.get("misura") != null else n


func _riempi_ricetta(v: VBoxContainer, mio: int) -> void:
	var R: Dictionary = Dati.gioco.MESTIERI.ricette[_ricetta]
	var x: Array = scelte(_ricetta)
	if not x.is_empty() and not _scelta in x:
		_scelta = String(x[0])
	var s := esce(_ricetta, _scelta)
	v.add_child(_palco)
	var chiave := "%s/%s" % [_ricetta, _scelta]
	if chiave != _sul_palco:
		_sul_palco = chiave
		_palco.posa(s if not s.is_empty() else null)
	var it: Dictionary = Dati.ITEMS.get(String(s.get("id", "")), {})
	var su_misura: bool = R.get("misura") != null
	v.add_child(Stile.scritta(String(it.get("name", "")) + (" ×%d" % int(s.n) if int(s.get("n", 1)) > 1 else ""), 21, Stile.ORO_CHIARO, true))
	if su_misura:
		var q: Array = Dati.gioco.MESTIERI.misura[clampi(mio, 2, 5)]
		v.add_child(Stile.testo("Col tuo nome sopra. Raro %s volte su cento, epico %s, leggendario %s." % [_cento(q[2]), _cento(q[3]), _cento(q[4])], 16, Stile.TESTO_2, true))
	else:
		v.add_child(Stile.testo(String(it.get("desc", "")), 16, Stile.TESTO_2, true))
	if not x.is_empty():
		var g := Stile.riga(5)
		g.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(g)
		for y: String in x:
			g.add_child(_gettone(y))
	for i: Array in R.ing:
		v.add_child(_materiale(String(i[0]), int(i[1])))
	# quanto costa e i pulsanti stanno nel piede: si vedono sempre, anche quando il resto scorre
	var r := piede
	var t := Pezzi.Tael.new(0, 18)
	t.metti(int(R.get("tael", 0)), int(gioco.io.get("tael", 0)) >= int(R.get("tael", 0)))
	r.add_child(t)
	var chi: Dictionary = Dati.gioco.NPC_ROLES[String(Dati.gioco.MESTIERI.mestieri[_quale].maestro)]
	_lontano = Stile.una_riga("Si lavora accanto a %s" % chi.name, 16, Stile.TESTO_3)
	_lontano.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(_lontano)
	_lontano.visible = not raccolta.maestro_vicino(_quale)
	if int(R.r) > mio:
		_lontano.visible = true
		_lontano.text = "Serve essere %s" % Dati.gioco.MESTIERI.ranghi[int(R.r) - 1][0]
	var puo: bool = not _lontano.visible and int(gioco.io.get("tael", 0)) >= int(R.get("tael", 0))
	var n := quante(_ricetta)
	if int(R.get("tael", 0)) > 0:
		n = mini(n, int(floorf(float(gioco.io.get("tael", 0)) / float(R.tael))))
	n = mini(n, 20)
	if not _lontano.visible:
		if n > 1:
			r.add_child(Stile.pulsante("Tutti: %d" % n, "", func() -> void: _fai(n), "martello" if _quale == "battiferro" else ""))
		var b := Stile.pulsante("Fallo", "Grande", func() -> void: _fai(1), "")
		b.disabled = not puo or n < 1
		r.add_child(b)


func _fai(n: int) -> void:
	Rete.manda({"t": "mest", "a": "fai", "id": _ricetta, "n": n, "x": _scelta})


## Una scelta: la gemma, il colore, che pezzo.
func _gettone(y: String) -> Control:
	var R: Dictionary = Dati.gioco.MESTIERI.ricette[_ricetta]
	var s := esce(_ricetta, y)
	var b := Stile.Carta.new(42.0, Stile.ORO)
	b.custom_minimum_size = Vector2(46, 42)
	b.button_pressed = y == _scelta
	if not s.is_empty():
		b.dentro.add_child(IconeOggetti.Vista.new(String(s.id), 30.0))
	b.tooltip_text = String(NOMI_VESTI.get(y, Dati.gioco.WEAPON_TYPES.get(y, {}).get("name", ""))) if R.get("misura") != null else String(Dati.ITEMS.get(String(s.get("id", "")), {}).get("name", ""))
	b.pressed.connect(func() -> void:
		_scelta = y
		aggiorna())
	Stile.sonoro(b)
	return b


func _materiale(id: String, n: int) -> Control:
	var ho := ne_ho(id)
	var p := Bottega.Voce.new()
	p.custom_minimum_size = Vector2(0, 40)
	p.oggetto = {"id": id, "n": 1}
	var h := Stile.riga(10)
	p.add_child(h)
	h.add_child(IconeOggetti.Vista.new(id, 28.0))
	var l := Stile.una_riga(String(Dati.ITEMS[id].name), 17, Stile.TESTO)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(l)
	var q := Stile.scritta("%d / %d" % [ho, n], 17, Missioni.VERDE if ho >= n else Oggetti.PEGGIO)
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(q)
	return p


## Il server dice che è fatto: la cosa nasce sul palco.
func fatto(m: Dictionary) -> void:
	Suoni.suona({"erborista": "vortice", "battiferro": "martello", "intagliatore": "stelle", "conciatore": "su_legno"}.get(_quale, "ui_conferma"), -6.0)
	var s: Dictionary = m.s
	var cosa := "%s%s" % [m.c, " ×%d" % int(m.q) if int(m.get("q", 1)) > 1 else ""]
	gioco.hud.chat.append_text("[color=#%s]Fatto: %s[/color]\n" % [Raccolta.COLORE.to_html(false), cosa])
	if visible:
		_palco.nasce(s, IconeOggetti.nome_rarita(Oggetti.rarita(s)) if Oggetti.da_indossare(s) else ("Fatto" if int(m.get("q", 1)) == 1 else "Fatti: %d" % int(m.q)))          # il nome sta già scritto sotto
